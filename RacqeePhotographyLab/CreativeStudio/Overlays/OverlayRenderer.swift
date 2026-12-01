import CoreGraphics
import Foundation

struct OverlaySubject: Sendable {
    let player: CGRect?
    let action: CGRect?
    let mask: CGImage?
    let protection: SubjectProtection?
    let failure: String
}

struct OverlayProcessedPhoto: Sendable {
    let result: RenderResult
    let subject: OverlaySubject?
}

struct CourtSnapshot: Sendable {
    let court: OverlayCourt
    let image: CGImage
    let marker: CGPoint
}

struct OverlayPreview: Sendable {
    let request: OverlayRequest
    let image: CGImage
    let subject: OverlaySubject?
    let photoSize: CGSize
    let outputSize: CGSize
    let crop: SourceCrop
    let enhancement: EnhancementResult
    let creative: CreativeResolution
    let map: CourtSnapshot?
    let issue: String?
    let warnings: [String]
}

enum OverlayRenderError: LocalizedError {
    case unavailable, empty, changed, canvas

    var errorDescription: String? {
        switch self {
        case .unavailable: "Finish preparing the selected overlay before exporting."
        case .empty: "Add visible overlay content before exporting a transparent PNG."
        case .changed: "The export could not reproduce the edited photograph in the preview."
        case .canvas: "The overlay canvas could not be rendered."
        }
    }
}

actor OverlayRenderer {
    private var cachedPhoto: StudioPhoto?
    private var cachedRender: OverlayProcessedPhoto?
    private var cachedMaskAttempt = false
    private var thumbnailsKey: OverlayThumbnailKey?
    private var thumbnailCache: [OverlayTemplate: CGImage] = [:]

    func preview(_ request: OverlayRequest, map: CourtSnapshot?) async throws -> OverlayPreview {
        let processed = try await photo(for: request.photo, needsMask: request.configuration.template.category == .depth)
        try Task.checkCancellation()
        return try compose(request, processed: processed, map: map)
    }

    func thumbnails(_ key: OverlayThumbnailKey) async throws -> [OverlayTemplate: CGImage] {
        if thumbnailsKey == key { return thumbnailCache }
        let processed = try await photo(for: key.photo, needsMask: key.category == .depth)
        var results: [OverlayTemplate: CGImage] = [:]
        for template in OverlayTemplate.allCases where template.category == key.category || template == .none {
            try Task.checkCancellation()
            let request = OverlayRequest(photo: key.photo, canvas: key.canvas, cropPosition: key.cropPosition,
                                         configuration: OverlayConfiguration(template: template), activity: .sample)
            let preview = try compose(request, processed: processed, map: nil, maximum: 230)
            if preview.issue == nil { results[template] = preview.image }
        }
        thumbnailsKey = key
        thumbnailCache = results
        return results
    }

    func export(_ preview: OverlayPreview, mode: OverlayExportMode) async throws -> CGImage {
        guard preview.issue == nil else { throw OverlayRenderError.unavailable }
        let input = preview.request.photo
        let photo: CGImage?
        if mode == .photo {
            let request = RenderRequest(asset: input.asset, source: input.source, edit: input.edit, mode: .export,
                                        frozenEnhancement: preview.enhancement, frozenCreative: preview.creative)
            let result = try await ImageRenderService.shared.renderOverlayPhoto(request, needsMask: false).result
            guard result.enhancement.status == preview.enhancement.status,
                  result.creative.crop == preview.creative.crop,
                  result.creative.effectStatus == preview.creative.effectStatus,
                  result.creative.protection == preview.creative.protection,
                  result.image.width == Int(preview.photoSize.width),
                  result.image.height == Int(preview.photoSize.height) else { throw OverlayRenderError.changed }
            photo = result.image
        } else {
            guard hasOverlay(in: preview) else { throw OverlayRenderError.empty }
            try Task.checkCancellation()
            // Verify the managed original before exporting a composition tied to its crop and mask.
            guard try PhotoImageReader.checksum(of: input.source) == input.asset.contentHash else {
                throw PhotoError.integrity(input.asset.filename)
            }
            photo = nil
        }
        try Task.checkCancellation()
        let geometry = OverlayGeometry(request: preview.request, native: preview.photoSize, photoCrop: preview.creative.crop,
                                       canvasCrop: preview.crop)
        let drawing = try OverlayDrawing(request: preview.request, geometry: geometry, outputSize: preview.outputSize, maximum: nil)
        return try drawing.render(photo: photo, subject: preview.subject, map: preview.map, includeOverlay: true)
    }

    private func hasOverlay(in preview: OverlayPreview) -> Bool {
        let request = preview.request
        let configuration = request.configuration
        switch configuration.template.category {
        case .none: return false
        case .stats:
            let activity = request.activity
            let showsCalories = configuration.template != .courtMap && activity.calories != nil
            return configuration.showBrand || preview.map != nil || showsCalories ||
                !activity.sessionDate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                [activity.detectedForehands, activity.detectedBackhands, activity.averageBPM, activity.durationMinutes].contains { $0 != nil }
        case .headline, .depth:
            let type = configuration.typography
            return configuration.showBrand || [type.title, type.subtitle, type.metadata].contains {
                !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
        }
    }

    private func photo(for photo: StudioPhoto, needsMask: Bool) async throws -> OverlayProcessedPhoto {
        if cachedPhoto == photo, let cachedRender, !needsMask || cachedMaskAttempt { return cachedRender }
        let request = RenderRequest(asset: photo.asset, source: photo.source, edit: photo.edit, mode: .highQualityPreview)
        let result = try await ImageRenderService.shared.renderOverlayPhoto(request, needsMask: needsMask)
        try Task.checkCancellation()
        cachedPhoto = photo
        cachedRender = result
        cachedMaskAttempt = needsMask
        return result
    }

    private func compose(_ request: OverlayRequest, processed: OverlayProcessedPhoto, map: CourtSnapshot?,
                         maximum: CGFloat = 1080) throws -> OverlayPreview {
        let render = processed.result
        let display = request.photo.asset.displayDimensions
        let native = CGSize(width: render.creative.crop?.width ?? display.width, height: render.creative.crop?.height ?? display.height)
        let sourceFrame = render.creative.crop?.imageRect(sourceHeight: display.height)
            ?? CGRect(x: 0, y: 0, width: display.width, height: display.height)
        let action = processed.subject?.action?.intersection(sourceFrame)
        let hint = action.flatMap { $0.isEmpty ? nil : $0.offsetBy(dx: -sourceFrame.minX, dy: -sourceFrame.minY) }
        let size = request.canvas.size(for: request.photo.asset)
        let crop = SmartComposition.coverCrop(in: native, aspect: size.width / size.height, action: hint, position: request.cropPosition)
        let geometry = OverlayGeometry(request: request, native: native, photoCrop: render.creative.crop, canvasCrop: crop)
        let depth = request.configuration.template.category == .depth
        let issue: String?
        if depth, processed.subject?.mask == nil {
            issue = "Depth Typography is unavailable for this photo. " + (processed.subject?.failure ?? "No reliable player mask was found.")
        } else if depth, let player = processed.subject?.player,
                  geometry.project(player).intersection(geometry.bounds).isEmpty {
            issue = "Depth Typography is unavailable with this crop. The player is outside the canvas."
        } else {
            issue = nil
        }

        var warnings = render.warnings + [render.creative.compositionWarning, render.creative.effectWarning].compactMap { $0 }
        let output = request.canvas.limitedSize(nominal: size, crop: crop)
        if output != size {
            warnings.append("Export resolution reduced to \(Int(output.width)) × \(Int(output.height)) to limit enlargement from this crop.")
        }
        if request.configuration.template.category == .headline, let player = processed.subject?.player,
           !geometry.project(player).intersection(geometry.typographyBox(depth: false)).isEmpty {
            warnings.append("The fixed headline may overlap the player. Try a smaller title or reposition the photo.")
        }
        let drawing = try OverlayDrawing(request: request, geometry: geometry, outputSize: output, maximum: maximum)
        let image = try drawing.render(photo: render.image, subject: processed.subject, map: map,
                                       includeOverlay: issue == nil)
        return OverlayPreview(request: request, image: image, subject: processed.subject, photoSize: native, outputSize: output, crop: crop,
                              enhancement: render.enhancement, creative: render.creative, map: map, issue: issue, warnings: warnings)
    }
}

struct OverlayThumbnailKey: Equatable, Sendable {
    let photo: StudioPhoto
    let canvas: OverlayCanvas
    let cropPosition: StudioPosition
    let category: OverlayCategory
}

/// Canvas geometry uses top-left coordinates, including the transform from the upright Vision mask.
struct OverlayGeometry {
    let bounds: CGRect
    let photoRect: CGRect
    let fullSourceRect: CGRect
    let zoom: CGFloat
    let safe: CGRect

    init(request: OverlayRequest, native: CGSize, photoCrop: SourceCrop?, canvasCrop: SourceCrop) {
        let size = request.canvas.size(for: request.photo.asset)
        bounds = CGRect(origin: .zero, size: size)
        zoom = max(size.width / CGFloat(canvasCrop.width), size.height / CGFloat(canvasCrop.height))
        let deltaX = (size.width - CGFloat(canvasCrop.width) * zoom) / 2 - CGFloat(canvasCrop.x) * zoom
        let deltaY = (size.height - CGFloat(canvasCrop.height) * zoom) / 2 - CGFloat(canvasCrop.y) * zoom
        photoRect = CGRect(x: deltaX, y: deltaY, width: native.width * zoom, height: native.height * zoom)
        let display = request.photo.asset.displayDimensions
        fullSourceRect = CGRect(x: photoRect.minX - CGFloat(photoCrop?.x ?? 0) * zoom,
                                y: photoRect.minY - CGFloat(photoCrop?.y ?? 0) * zoom,
                                width: CGFloat(display.width) * zoom, height: CGFloat(display.height) * zoom)
        safe = bounds.insetBy(dx: size.width * 0.065, dy: size.height * (request.canvas == .story ? 0.106 : 0.045))
    }

    func project(_ vision: CGRect) -> CGRect {
        let height = fullSourceRect.height / zoom
        return CGRect(x: fullSourceRect.minX + vision.minX * zoom, y: fullSourceRect.minY + (height - vision.maxY) * zoom,
                      width: vision.width * zoom, height: vision.height * zoom)
    }

    func typographyBox(depth: Bool) -> CGRect {
        let height = min(bounds.width * 0.35, bounds.height * 0.36)
        return CGRect(x: safe.minX, y: depth ? bounds.midY - height / 2 : safe.minY, width: safe.width, height: height)
    }

    static func statsFrame(template: OverlayTemplate, placement: OverlayPlacement, size: CGSize, story: Bool) -> CGRect {
        let aspect = size.width / size.height
        let proportions: CGSize
        switch template {
        case .courtMap: proportions = CGSize(width: 0.80, height: 0.27)
        case .sessionFive: proportions = CGSize(width: 0.72, height: 0.178)
        default: proportions = CGSize(width: 0.35, height: 0.47)
        }
        let outer = CGRect(x: 0.055, y: story ? 0.10 : 0.045, width: 0.89, height: story ? 0.80 : 0.91)
        let scale = min(1.55, max(0.52, placement.scale), outer.width / proportions.width,
                        outer.height / (proportions.height * aspect))
        let width = proportions.width * scale
        let height = proportions.height * scale * aspect
        let x = min(outer.maxX - width / 2, max(outer.minX + width / 2, placement.x))
        let y = min(outer.maxY - height / 2, max(outer.minY + height / 2, placement.y))
        return CGRect(x: x - width / 2, y: y - height / 2, width: width, height: height)
    }
}
