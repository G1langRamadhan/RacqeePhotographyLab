import CoreImage
import CoreImage.CIFilterBuiltins

struct PhotographyEngine {
    // These are system-defined color spaces present on all supported iOS versions.
    private static let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!
    private let context = CIContext(options: [
        .workingColorSpace: CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!,
        .outputColorSpace: sRGB,
        .cacheIntermediates: false
    ])

    private var autoEnhancement = AutoEnhancementService()
    private var creative = CreativeProcessing()

    mutating func resolveEnhancement(_ request: RenderRequest, source: CIImage) throws -> EnhancementResult {
        if let frozen = request.frozenEnhancement {
            guard frozen.configuration == request.edit.enhancement else { throw EnhancementError.recipe }
            return frozen
        }
        return try autoEnhancement.resolve(request.edit.enhancement, source: source, checksum: request.asset.contentHash,
                                           context: context, sRGB: Self.sRGB)
    }

    func open(_ asset: PhotoAsset, at url: URL) throws -> ImageNormalizer.Source {
        try ImageNormalizer.load(asset, at: url, fallbackColorSpace: Self.sRGB)
    }

    func render(_ source: CIImage, adjustments: AdjustmentConfiguration, look: LookConfiguration = LookConfiguration(),
                mode: RenderMode) throws -> CGImage {
        try rasterize(grade(source, adjustments: adjustments, look: look), mode: mode)
    }

    mutating func overlaySubject(for asset: PhotoAsset, source: CIImage, needsMask: Bool) throws -> OverlaySubject {
        let analysis = try creative.overlaySubject(for: asset, source: source, needsMask: needsMask,
                                                   context: context, sRGB: Self.sRGB)
        var bitmap: CGImage?
        if needsMask, let mask = analysis.mask {
            let bounds = source.extent
            let scale = min(1, 1536 / max(bounds.width, bounds.height))
            let feather = CIFilter.gaussianBlur()
            feather.inputImage = mask.clampedToExtent()
            feather.radius = Float(max(0.65, min(bounds.width, bounds.height) * 0.00075))
            if let softened = feather.outputImage {
                let matte = CIFilter.colorMatrix()
                matte.inputImage = softened.cropped(to: bounds)
                let zero = CIVector(x: 0, y: 0, z: 0, w: 0)
                matte.rVector = zero
                matte.gVector = zero
                matte.bVector = zero
                matte.aVector = CIVector(x: 1, y: 0, z: 0, w: 0)
                matte.biasVector = zero
                if let alpha = matte.outputImage {
                    let downsampled = alpha.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
                    bitmap = context.createCGImage(downsampled, from: downsampled.extent.integral, format: .RGBA8, colorSpace: Self.sRGB)
                }
            }
        }
        let failure = analysis.diagnostics.rejections.isEmpty
            ? (analysis.player == nil ? analysis.diagnostics.detection : "A usable player mask could not be rendered.")
            : analysis.diagnostics.rejections.joined(separator: " ")
        return OverlaySubject(player: analysis.player?.bounds, action: analysis.player?.actionBounds, mask: bitmap,
                              protection: bitmap == nil ? nil : analysis.protection, failure: failure)
    }

    mutating func actionBounds(for asset: PhotoAsset, source: CIImage) throws -> CGRect? {
        try creative.actionBounds(for: asset, source: source, context: context, sRGB: Self.sRGB)
    }

    mutating func creativePlan(for request: RenderRequest, source: CIImage) throws -> CreativeProcessing.Plan {
        try creative.plan(for: request, source: source, context: context, sRGB: Self.sRGB)
    }

    mutating func render(_ source: CIImage, request: RenderRequest, plan: CreativeProcessing.Plan) throws -> (CGImage, CreativeResolution) {
        let graded = try grade(source, adjustments: request.edit.adjustments, look: request.edit.look)
        let crop = plan.resolution.crop
        var resolution = plan.resolution
        if resolution.effectStatus == .applied {
            do {
                let styled = try creative.apply(request.edit.creative.effect, to: graded, plan: plan)
                return (try rasterize(CreativeProcessing.crop(styled, using: crop), mode: request.mode), resolution)
            } catch {
                try Task.checkCancellation()
                if request.frozenCreative?.effectStatus == .applied { throw error }
                resolution.effectStatus = .skipped
                resolution.effectWarning = request.edit.creative.effect.effect.title + " skipped. " + error.localizedDescription
            }
        }
        return (try rasterize(CreativeProcessing.crop(graded, using: crop), mode: request.mode), resolution)
    }

    private func grade(_ source: CIImage, adjustments: AdjustmentConfiguration, look: LookConfiguration) throws -> CIImage {
        let adjusted = adjustments.isNeutral ? source : try AdjustmentProcessor.apply(adjustments, to: source)
        guard !look.isBypassed, let parameters = try LookDefinition.resolve(look) else { return adjusted }
        return try LookProcessor.apply(parameters, intensity: look.intensity, to: adjusted)
    }

    private func rasterize(_ adjusted: CIImage, mode: RenderMode) throws -> CGImage {
        // Resolve geometry and effects in source coordinates before resizing a preview.
        var image = adjusted
        var bounds = adjusted.extent
        let longEdge = max(bounds.width, bounds.height)
        if let limit = mode.maximumLongEdge, longEdge > limit {
            let scale = limit / longEdge
            let resized = adjusted.clampedToExtent().transformed(by: CGAffineTransform(scaleX: scale, y: scale))
            bounds = CGRect(x: 0, y: 0, width: max(1, (bounds.width * scale).rounded()),
                            height: max(1, (bounds.height * scale).rounded()))
            image = resized.cropped(to: bounds)
        }

        try Task.checkCancellation()
        guard let bitmap = context.createCGImage(image, from: bounds, format: .RGBA8, colorSpace: Self.sRGB) else {
            throw ProcessingError.render
        }
        return bitmap
    }
}
