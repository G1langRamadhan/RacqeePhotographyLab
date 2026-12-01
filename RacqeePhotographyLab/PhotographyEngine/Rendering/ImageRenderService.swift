import CoreImage
import Foundation

actor ImageRenderService {
    static let shared = ImageRenderService()

    private struct PreviewSource {
        let requestAsset: PhotoAsset
        let url: URL
        let source: ImageNormalizer.Source
        var originals: [RenderMode: CGImage] = [:]
        var lookThumbnails: [SignatureLook: CGImage] = [:]
    }

    private lazy var engine = PhotographyEngine()
    private var previewSource: PreviewSource?

    func render(_ request: RenderRequest) throws -> RenderResult {
        try validate(request)

        if request.mode == .export {
            return try renderEdited(request, from: engine.open(request.asset, at: request.source))
        }

        var session = try previewSession(for: request.asset, at: request.source)
        let original = try session.originals[request.mode]
            ?? engine.render(session.source.image, adjustments: AdjustmentConfiguration(), mode: request.mode)
        session.originals[request.mode] = original
        previewSource = session
        return try renderEdited(request, from: session.source, original: original)
    }

    func renderOverlayPhoto(_ request: RenderRequest, needsMask: Bool) throws -> OverlayProcessedPhoto {
        try validate(request)
        let source = request.mode == .export
            ? try engine.open(request.asset, at: request.source)
            : try previewSession(for: request.asset, at: request.source).source
        let result = try renderEdited(request, from: source)
        let subject = request.mode == .export ? nil : try engine.overlaySubject(for: request.asset, source: source.image, needsMask: needsMask)
        return OverlayProcessedPhoto(result: result, subject: subject)
    }

    func renderStudioPhoto(_ request: RenderRequest, findSubject: Bool) throws -> StudioProcessedPhoto {
        try validate(request)
        let source = try engine.open(request.asset, at: request.source)
        let result = try renderEdited(request, from: source)
        let action = findSubject ? try engine.actionBounds(for: request.asset, source: source.image) : nil
        return StudioProcessedPhoto(result: result, actionBounds: action)
    }

    func lookThumbnail(for look: SignatureLook, asset: PhotoAsset, at url: URL) throws -> CGImage {
        try Task.checkCancellation()
        var session = try previewSession(for: asset, at: url)
        if let cached = session.lookThumbnails[look] { return cached }

        let image = try engine.render(session.source.image, adjustments: AdjustmentConfiguration(),
                                      look: LookConfiguration(lookID: look), mode: .lookThumbnail)
        try Task.checkCancellation()
        session.lookThumbnails[look] = image
        previewSource = session
        return image
    }

    private func validate(_ request: RenderRequest) throws {
        try Task.checkCancellation()
        guard request.edit.sourceAssetID == request.asset.id,
              request.edit.schemaVersion == EditConfiguration.currentSchemaVersion,
              request.edit.engineVersion == EditConfiguration.currentEngineVersion else {
            throw ProcessingError.configuration
        }
    }

    private func previewSession(for asset: PhotoAsset, at url: URL) throws -> PreviewSource {
        if let previewSource, previewSource.requestAsset == asset, previewSource.url == url {
            return previewSource
        }
        previewSource = nil
        let session = PreviewSource(requestAsset: asset, url: url, source: try engine.open(asset, at: url))
        previewSource = session
        return session
    }

    private func renderEdited(_ request: RenderRequest, from source: ImageNormalizer.Source,
                              original: CGImage? = nil) throws -> RenderResult {
        let plan = try engine.creativePlan(for: request, source: source.image)
        var enhancement = EnhancementResult(configuration: request.edit.enhancement,
                                            status: request.edit.enhancement.isEnabled ? .failed : .disabled)
        do {
            enhancement = try engine.resolveEnhancement(request, source: source.image)
            if enhancement.status == .applied {
                let input = try AutoEnhancementService.apply(enhancement, to: source.image)
                let (bitmap, creative) = try engine.render(input, request: request, plan: plan)
                try Task.checkCancellation()
                return RenderResult(requestID: request.id, image: bitmap, original: original, enhancement: enhancement,
                                    creative: creative, subjectDiagnostics: request.mode == .export ? nil : plan.diagnostics,
                                    warnings: source.warnings + enhancement.warnings)
            }
        } catch {
            try Task.checkCancellation()
            if request.frozenCreative?.effectStatus == .applied { throw error }
            enhancement.status = .failed
            enhancement.warnings.append("Auto Enhance was not applied. " + error.localizedDescription)
        }

        let bitmap: CGImage
        let creative: CreativeResolution
        if request.edit.adjustments.isNeutral, request.edit.look.isBypassed, plan.resolution.crop == nil,
           plan.resolution.effectStatus != .applied, let original {
            bitmap = original
            creative = plan.resolution
        } else {
            (bitmap, creative) = try engine.render(source.image, request: request, plan: plan)
        }
        try Task.checkCancellation()
        return RenderResult(requestID: request.id, image: bitmap, original: original, enhancement: enhancement,
                            creative: creative, subjectDiagnostics: request.mode == .export ? nil : plan.diagnostics,
                                    warnings: source.warnings + enhancement.warnings)
    }
}
