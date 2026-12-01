import CoreImage
import CoreVideo
import Foundation
import Vision

struct DetectedPlayer {
    let bounds: CGRect
    let actionBounds: CGRect
    let confidence: Float
    let candidateCount: Int
    let posePoints: Int
}

struct SubjectDiagnostics: Sendable {
    let detection: String
    var selectedPlayer: SourceCrop?
    var coverage: Double?
    var maskPreview: CGImage?
    var maskSource: String?
    var rejections: [String] = []
}

private enum PlayerDetectionError: LocalizedError {
    case noPlayer, ambiguous(Int)

    var errorDescription: String? {
        switch self {
        case .noPlayer: "Vision found no sufficiently confident full-body detection."
        case .ambiguous(let count): "Vision found \(count) plausible players with no clear primary subject."
        }
    }
}

/// The serial renderer reuses the upright analysis image, detection and accepted or rejected masks.
struct SubjectAnalysis {
    struct Analysis {
        var player: DetectedPlayer?
        var mask: CIImage?
        var protection: SubjectProtection?
        var diagnostics: SubjectDiagnostics
    }

    private struct Session {
        let checksum: String
        let orientation: Int?
        let sourceBounds: CGRect
        let input: CGImage
        var analysis: Analysis
        var triedSegmentation = false
    }

    private var session: Session?

    mutating func analyze(_ asset: PhotoAsset, image: CIImage, needsMask: Bool, context: CIContext,
                          sRGB: CGColorSpace) throws -> Analysis {
        try Task.checkCancellation()
        let extent = image.extent
        var current: Session
        if let session, session.checksum == asset.contentHash, session.orientation == asset.orientation,
           session.sourceBounds == extent {
            current = session
        } else {
            let scale = min(1, 1536 / max(extent.width, extent.height))
            let size = CGRect(x: 0, y: 0, width: max(1, (extent.width * scale).rounded()),
                              height: max(1, (extent.height * scale).rounded()))
            let input = image.clampedToExtent().transformed(by: CGAffineTransform(scaleX: scale, y: scale))
            guard let bitmap = context.createCGImage(input, from: size, format: .RGBA8, colorSpace: sRGB) else {
                return Analysis(diagnostics: SubjectDiagnostics(detection: "The upright analysis image could not be rendered."))
            }

            let analysis: Analysis
            do {
                let player = try Self.detect(in: bitmap, sourceBounds: extent)
                let rect = player.bounds.integral
                let selected = SourceCrop(x: Int(rect.minX), y: Int(extent.height - rect.maxY),
                                          width: Int(rect.width), height: Int(rect.height))
                let details = "Player selected · \(Int((player.confidence * 100).rounded()))% confidence · "
                    + "\(player.candidateCount) candidate(s) · \(player.posePoints) landmarks"
                analysis = Analysis(player: player, diagnostics: SubjectDiagnostics(detection: details, selectedPlayer: selected))
            } catch {
                analysis = Analysis(diagnostics: SubjectDiagnostics(detection: Self.describe(error)))
            }
            current = Session(checksum: asset.contentHash, orientation: asset.orientation, sourceBounds: extent,
                              input: bitmap, analysis: analysis)
        }

        if needsMask, let player = current.analysis.player, !current.triedSegmentation {
            current.triedSegmentation = true
            try Self.segment(image: current.input, sourceBounds: extent, player: player, context: context,
                             into: &current.analysis)
        }
        try Task.checkCancellation()
        session = current
        return current.analysis
    }

    private static func detect(in image: CGImage, sourceBounds: CGRect) throws -> DetectedPlayer {
        let handler = VNImageRequestHandler(cgImage: image, orientation: .up, options: [:])
        let people = VNDetectHumanRectanglesRequest()
        people.revision = VNDetectHumanRectanglesRequestRevision2
        people.upperBodyOnly = false
        try handler.perform([people])
        let candidates = (people.results ?? []).filter {
            $0.confidence >= 0.35 && $0.boundingBox.height >= 0.038 && $0.boundingBox.width >= 0.012
        }.map { observation in
            let box = observation.boundingBox
            let distance = hypot(box.midX - 0.5, box.midY - 0.43)
            let score = 0.70 * CGFloat(observation.confidence) + 0.22 * (1 - distance)
                + 0.08 * min(1, box.height / 0.35)
            return (box: box, confidence: observation.confidence, score: score)
        }.sorted { $0.score > $1.score }
        guard let first = candidates.first, first.confidence >= 0.52 else { throw PlayerDetectionError.noPlayer }
        if candidates.count > 1, first.score - candidates[1].score < 0.09 {
            throw PlayerDetectionError.ambiguous(candidates.count)
        }

        var bounds = first.box
        var posePoints = 0
        var swingSide = 0
        let pose = VNDetectHumanBodyPoseRequest()
        pose.revision = VNDetectHumanBodyPoseRequestRevision1
        if (try? handler.perform([pose])) != nil {
            for observation in pose.results ?? [] {
                guard let points = try? observation.recognizedPoints(.all),
                      let root = points[.root], root.confidence >= 0.35, first.box.contains(root.location) else { continue }
                let limit = first.box.insetBy(dx: -first.box.width * 0.60, dy: -first.box.height * 0.22)
                for point in points.values where point.confidence >= 0.40 && limit.contains(point.location) {
                    bounds = bounds.union(CGRect(x: point.x, y: point.y, width: 0.0001, height: 0.0001))
                    posePoints += 1
                }
                let wrists = [points[.leftWrist], points[.rightWrist]].compactMap { $0 }
                    .filter { $0.confidence >= 0.45 && limit.contains($0.location) }
                if let hand = wrists.max(by: { abs($0.x - root.x) < abs($1.x - root.x) }),
                   abs(hand.x - root.x) >= first.box.width * 0.38 {
                    swingSide = hand.x > root.x ? 1 : -1
                }
                break
            }
        }

        let pixels = bounds.applying(CGAffineTransform(scaleX: sourceBounds.width, y: sourceBounds.height))
            .intersection(sourceBounds)
        guard !pixels.isEmpty else { throw PlayerDetectionError.noPlayer }
        let side = max(pixels.width * 0.24, pixels.height * 0.15)
        let extra = pixels.height * 0.18
        let left = side + (swingSide == 1 ? 0 : extra)
        let right = side + (swingSide == -1 ? 0 : extra)
        let action = CGRect(x: pixels.minX - left, y: pixels.minY - pixels.height * 0.12,
                            width: pixels.width + left + right, height: pixels.height * 1.34).intersection(sourceBounds)
        return DetectedPlayer(bounds: pixels, actionBounds: action, confidence: first.confidence,
                              candidateCount: candidates.count, posePoints: posePoints)
    }

    private struct Candidate {
        let mask: CIImage
        let coverage: Double
        let score: Double
        let rejection: String?
    }

    private static func segment(image: CGImage, sourceBounds: CGRect, player: DetectedPlayer,
                                context: CIContext, into analysis: inout Analysis) throws {
        let handler = VNImageRequestHandler(cgImage: image, orientation: .up, options: [:])
        let instance = VNGeneratePersonInstanceMaskRequest()
        instance.revision = VNGeneratePersonInstanceMaskRequestRevision1

        do {
            try handler.perform([instance])
            if let observation = instance.results?.first, (1...4).contains(observation.allInstances.count) {
                var accepted: [Candidate] = []
                var bestRejected: Candidate?
                for id in observation.allInstances {
                    try Task.checkCancellation()
                    do {
                        let buffer = try observation.generateScaledMaskForImage(forInstances: IndexSet(integer: id), from: handler)
                        let candidate = inspect(buffer, frame: sourceBounds, sourceBounds: sourceBounds,
                                                player: player, context: context, semantic: false)
                        if let rejection = candidate.rejection {
                            analysis.diagnostics.rejections.append("Instance \(id). " + rejection)
                            if candidate.score > (bestRejected?.score ?? -1) { bestRejected = candidate }
                        } else {
                            accepted.append(candidate)
                        }
                    } catch {
                        try Task.checkCancellation()
                        analysis.diagnostics.rejections.append("Instance \(id). " + describe(error))
                    }
                }
                accepted.sort { $0.score > $1.score }
                if let best = accepted.first {
                    show(best, label: "Person-instance mask", bounds: sourceBounds, context: context, in: &analysis)
                    if accepted.count == 1 || best.score - accepted[1].score >= 0.12 {
                        analysis.mask = best.mask
                        analysis.protection = .instanceMask
                        return
                    }
                    analysis.diagnostics.rejections.append("Instance masks overlap the player with similar scores.")
                } else if let bestRejected {
                    show(bestRejected, label: "Rejected instance mask", bounds: sourceBounds, context: context, in: &analysis)
                }
            } else {
                let count = instance.results?.first?.allInstances.count ?? 0
                analysis.diagnostics.rejections.append("Instance segmentation returned \(count) masks. Expected 1–4.")
            }
        } catch {
            try Task.checkCancellation()
            analysis.diagnostics.rejections.append("Instance segmentation. " + describe(error))
        }

        guard player.candidateCount == 1 else {
            analysis.diagnostics.rejections.append("Semantic segmentation was skipped because multiple players were detected.")
            return
        }

        do {
            // Run semantic segmentation on a padded player region so small players occupy more of the input.
            let region = player.actionBounds.insetBy(dx: -player.bounds.height * 0.24, dy: -player.bounds.height * 0.24)
                .intersection(sourceBounds)
            let sx = CGFloat(image.width) / sourceBounds.width
            let sy = CGFloat(image.height) / sourceBounds.height
            let pixels = CGRect(x: region.minX * sx, y: (sourceBounds.height - region.maxY) * sy,
                                width: region.width * sx, height: region.height * sy).integral
                .intersection(CGRect(x: 0, y: 0, width: image.width, height: image.height))
            guard let crop = image.cropping(to: pixels) else {
                analysis.diagnostics.rejections.append("Semantic segmentation could not prepare the player region.")
                return
            }
            let frame = CGRect(x: pixels.minX / sx, y: sourceBounds.height - pixels.maxY / sy,
                               width: pixels.width / sx, height: pixels.height / sy)
            let semantic = VNGeneratePersonSegmentationRequest()
            semantic.qualityLevel = .accurate
            semantic.outputPixelFormat = kCVPixelFormatType_OneComponent8
            try VNImageRequestHandler(cgImage: crop, orientation: .up, options: [:]).perform([semantic])
            guard let buffer = semantic.results?.first?.pixelBuffer else {
                analysis.diagnostics.rejections.append("Semantic segmentation returned no mask.")
                return
            }
            let candidate = inspect(buffer, frame: frame, sourceBounds: sourceBounds, player: player,
                                    context: context, semantic: true)
            if let rejection = candidate.rejection {
                show(candidate, label: "Rejected semantic mask", bounds: sourceBounds, context: context, in: &analysis)
                analysis.diagnostics.rejections.append("Semantic mask. " + rejection)
            } else {
                show(candidate, label: "Semantic person mask", bounds: sourceBounds, context: context, in: &analysis)
                analysis.mask = candidate.mask
                analysis.protection = .semanticMask
            }
        } catch {
            try Task.checkCancellation()
            analysis.diagnostics.rejections.append("Semantic segmentation. " + describe(error))
        }
    }

    private static func inspect(_ buffer: CVPixelBuffer, frame: CGRect, sourceBounds: CGRect, player: DetectedPlayer,
                                context: CIContext, semantic: Bool) -> Candidate {
        let input = CIImage(cvPixelBuffer: buffer, options: [.colorSpace: NSNull()])
        let aligned = input.transformed(by: CGAffineTransform(scaleX: frame.width / input.extent.width,
                                                              y: frame.height / input.extent.height))
            .transformed(by: CGAffineTransform(translationX: frame.minX, y: frame.minY))
        let full = aligned.composited(over: CIImage(color: .black).cropped(to: sourceBounds)).cropped(to: sourceBounds)
        let transform = CGAffineTransform(scaleX: 192 / sourceBounds.width, y: 192 / sourceBounds.height)
        let sample = full.transformed(by: transform)
        // Sample regions in Core Image coordinates. Coverage never depends on bitmap row direction.
        let sampledSource = CGRect(x: 0, y: 0, width: 192, height: 192)
        let body = player.bounds.applying(transform).integral.intersection(sampledSource)
        let action = player.actionBounds.applying(transform).integral.intersection(sampledSource)
        let total = foregroundCount(in: sampledSource, from: sample, context: context)
        let coverage = Double(total) / (192 * 192)
        let inBody = foregroundCount(in: body, from: sample, context: context)
        let inAction = foregroundCount(in: action, from: sample, context: context)
        let bodyDensity = Double(inBody) / Double(body.width * body.height)
        let bodyShare = Double(inBody) / Double(max(1, total))
        let actionShare = Double(inAction) / Double(max(1, total))
        let summary = "Foreground \(percentage(coverage)) · in player \(percentage(bodyShare)) · in action area \(percentage(actionShare))."
        let minimumActionShare = semantic ? 0.76 : 0.58
        let rejection: String?
        if total < 10 || coverage > 0.72 {
            rejection = "Foreground coverage is outside the useful range. " + summary
        } else if bodyDensity < 0.09 || bodyShare < 0.36 || actionShare < minimumActionShare {
            rejection = "Foreground is too sparse in the selected player or spills beyond the action area. " + summary
        } else {
            rejection = nil
        }
        return Candidate(mask: full, coverage: coverage, score: 0.65 * bodyShare + 0.35 * min(1, bodyDensity),
                         rejection: rejection)
    }

    private static func foregroundCount(in bounds: CGRect, from image: CIImage, context: CIContext) -> Int {
        guard !bounds.isEmpty else { return 0 }
        let width = Int(bounds.width)
        var bytes = [UInt8](repeating: 0, count: width * Int(bounds.height) * 4)
        bytes.withUnsafeMutableBytes { buffer in
            if let base = buffer.baseAddress {
                context.render(image, toBitmap: base, rowBytes: width * 4, bounds: bounds, format: .RGBA8, colorSpace: nil)
            }
        }
        return stride(from: 0, to: bytes.count, by: 4).reduce(0) { $0 + (bytes[$1] >= 128 ? 1 : 0) }
    }

    private static func show(_ candidate: Candidate, label: String, bounds: CGRect, context: CIContext,
                             in analysis: inout Analysis) {
        let scale = 216 / max(bounds.width, bounds.height)
        let preview = candidate.mask.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        analysis.diagnostics.maskPreview = context.createCGImage(preview, from: preview.extent.integral)
        analysis.diagnostics.coverage = candidate.coverage
        analysis.diagnostics.maskSource = label
    }

    private static func percentage(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(1)))
    }

    private static func describe(_ error: Error) -> String {
        if error is PlayerDetectionError { return error.localizedDescription }
        let error = error as NSError
        return "\(error.localizedDescription) (\(error.domain) \(error.code))."
    }
}
