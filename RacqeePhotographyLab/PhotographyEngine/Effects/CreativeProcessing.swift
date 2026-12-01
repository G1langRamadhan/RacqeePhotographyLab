import CoreImage

struct CreativeProcessing {
    struct Plan {
        var resolution: CreativeResolution
        var player: DetectedPlayer?
        var mask: CIImage?
        var diagnostics: SubjectDiagnostics?
    }

    private var analysis = SubjectAnalysis()
    private var effects = CreativeEffects()

    mutating func overlaySubject(for asset: PhotoAsset, source: CIImage, needsMask: Bool, context: CIContext,
                                 sRGB: CGColorSpace) throws -> SubjectAnalysis.Analysis {
        try analysis.analyze(asset, image: source, needsMask: needsMask, context: context, sRGB: sRGB)
    }

    mutating func actionBounds(for asset: PhotoAsset, source: CIImage, context: CIContext,
                               sRGB: CGColorSpace) throws -> CGRect? {
        try analysis.analyze(asset, image: source, needsMask: false, context: context, sRGB: sRGB).player?.actionBounds
    }

    mutating func plan(for request: RenderRequest, source: CIImage, context: CIContext, sRGB: CGColorSpace) throws -> Plan {
        let settings = request.edit.creative
        let effect = settings.effect
        let frozen = request.frozenCreative
        let needsEffect = effect.isActive && frozen?.effectStatus != .skipped
        let needsCrop = settings.framing != .original && frozen == nil
        let needsPlayer = needsCrop || (needsEffect && effect.effect.needsSubject)
        let wantsMask = needsEffect && effect.effect.needsMask && frozen?.protection != .softRegion
        var plan = Plan(resolution: frozen ?? CreativeResolution())
        if needsPlayer {
            let result = try analysis.analyze(request.asset, image: source, needsMask: wantsMask, context: context, sRGB: sRGB)
            plan.player = result.player
            plan.mask = result.mask
            plan.diagnostics = result.diagnostics
            plan.resolution.protection = result.protection
        }

        if needsCrop {
            if let player = plan.player, let crop = SmartComposition.crop(for: settings, source: source.extent, subject: player) {
                let fraction = Double(crop.width) * Double(crop.height) / Double(source.extent.width * source.extent.height)
                let warning = fraction < 0.35 || min(crop.width, crop.height) < 1080
                    ? "Tight crop retains \(fraction.formatted(.percent.precision(.fractionLength(0)))) of source pixels." : nil
                plan.resolution = CreativeResolution(crop: crop, compositionWarning: warning,
                                                     protection: plan.resolution.protection)
            } else {
                let reason = plan.player == nil ? plan.diagnostics?.detection
                    : "The selected ratio cannot fit the protected action at a useful resolution."
                plan.resolution = CreativeResolution(compositionWarning: "Original framing kept. " + (reason ?? "No safe crop was available."),
                                                     protection: plan.resolution.protection)
            }
        }

        guard needsEffect else { return plan }
        if effect.effect.needsSubject, plan.player == nil {
            return try skipped(plan, effect: effect.effect, frozen: frozen, reason: plan.diagnostics?.detection ?? "No player was selected.")
        }
        if effect.effect.needsMask {
            if frozen?.protection == .softRegion {
                plan.mask = nil
                plan.resolution.protection = .softRegion
            } else if plan.mask == nil {
                let reason = plan.diagnostics?.rejections.joined(separator: " ") ?? "No reliable player mask was available."
                if effect.effect == .motionTrail || frozen?.effectStatus == .applied {
                    return try skipped(plan, effect: effect.effect, frozen: frozen, reason: reason)
                }
                plan.resolution.protection = .softRegion
                plan.resolution.effectWarning = "Using approximate soft focus around the player and action area."
            }
            if let protection = frozen?.protection, plan.resolution.protection != protection {
                throw ProcessingError.creativeChanged("The subject mask no longer matches the preview.")
            }
        } else {
            plan.resolution.protection = nil
        }

        let seed = effect.effect == .filmGrain ? Int(request.asset.contentHash.prefix(7), radix: 16) ?? 0 : nil
        plan.resolution = CreativeResolution(crop: plan.resolution.crop, compositionWarning: plan.resolution.compositionWarning,
                                             effectStatus: .applied, effectWarning: plan.resolution.effectWarning,
                                             protection: plan.resolution.protection, grainSeed: frozen?.grainSeed ?? seed)
        return plan
    }

    private func skipped(_ plan: Plan, effect: CreativeEffect, frozen: CreativeResolution?, reason: String) throws -> Plan {
        if frozen?.effectStatus == .applied { throw ProcessingError.creativeChanged(reason) }
        var fallback = plan
        fallback.resolution.effectStatus = .skipped
        fallback.resolution.effectWarning = effect.title + " skipped. " + reason
        return fallback
    }

    mutating func apply(_ effect: EffectConfiguration, to image: CIImage, plan: Plan) throws -> CIImage {
        guard plan.resolution.effectStatus == .applied else { return image }
        return try effects.apply(effect, to: image, player: plan.player, mask: plan.mask, grainSeed: plan.resolution.grainSeed)
    }

    static func crop(_ image: CIImage, using crop: SourceCrop?) -> CIImage {
        guard let crop else { return image }
        let rect = crop.imageRect(sourceHeight: Int(image.extent.height))
        return image.cropped(to: rect)
            .transformed(by: CGAffineTransform(translationX: -rect.minX, y: -rect.minY))
    }
}
