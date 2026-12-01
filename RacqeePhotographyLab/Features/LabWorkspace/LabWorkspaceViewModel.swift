import CoreGraphics
import Foundation
import Observation

@MainActor @Observable
final class LabWorkspaceViewModel {
    let asset: PhotoAsset
    let source: URL
    private(set) var edit: EditConfiguration
    private(set) var request: RenderRequest
    private(set) var result: RenderResult?
    private(set) var isRendering = true
    private(set) var renderError: String?
    private(set) var lookThumbnails: [SignatureLook: CGImage] = [:]
    private(set) var lookThumbnailsNeedRetry = false

    private var isDragging = false
    private let renderer = ImageRenderService.shared

    init(asset: PhotoAsset, source: URL, initialEdit: EditConfiguration) {
        self.asset = asset
        self.source = source
        edit = initialEdit
        request = RenderRequest(asset: asset, source: source, edit: initialEdit, mode: .highQualityPreview)
    }

    func setValue(_ value: Double, for parameter: AdjustmentParameter) {
        var adjustments = edit.adjustments
        adjustments[parameter] = value
        apply(adjustments)
    }

    func setDragging(_ dragging: Bool) {
        isDragging = dragging
        if !dragging { schedule(.highQualityPreview) }
    }

    func reset(_ parameter: AdjustmentParameter) {
        setValue(parameter.neutral, for: parameter)
    }

    func resetAll() { apply(AdjustmentConfiguration()) }

    func setEnhancementEnabled(_ enabled: Bool) {
        apply(edit.adjustments, enhancement: EnhancementConfiguration(isEnabled: enabled, algorithm: edit.enhancement.algorithm))
    }

    func setEnhancementAlgorithm(_ algorithm: EnhancementAlgorithm) {
        apply(edit.adjustments, enhancement: EnhancementConfiguration(isEnabled: edit.enhancement.isEnabled, algorithm: algorithm))
    }

    func selectLook(_ look: SignatureLook) {
        guard look != edit.look.lookID else { return }
        apply(edit.adjustments, look: LookConfiguration(lookID: look, intensity: edit.look.intensity))
    }

    func setLookIntensity(_ intensity: Double) {
        apply(edit.adjustments, look: LookConfiguration(lookID: edit.look.lookID, lookVersion: edit.look.lookVersion,
                                                      intensity: intensity))
    }

    func loadLookThumbnails() async {
        lookThumbnailsNeedRetry = false
        for look in SignatureLook.allCases where lookThumbnails[look] == nil {
            do {
                let image = try await renderer.lookThumbnail(for: look, asset: asset, at: source)
                try Task.checkCancellation()
                lookThumbnails[look] = image
            } catch {
                guard !Task.isCancelled else { return }
                lookThumbnailsNeedRetry = true
            }
        }
    }

    func setFraming(_ framing: FramingStyle) {
        var creative = edit.creative
        creative.framing = framing
        creative.horizontalPosition = 0
        creative.verticalPosition = 0
        apply(edit.adjustments, creative: creative)
    }

    func setCropPosition(horizontal: Double? = nil, vertical: Double? = nil) {
        var creative = edit.creative
        if let horizontal { creative.horizontalPosition = horizontal }
        if let vertical { creative.verticalPosition = vertical }
        apply(edit.adjustments, creative: creative)
    }

    func setComposition(_ ratio: CompositionRatio) {
        var creative = edit.creative
        creative.ratio = ratio
        creative.horizontalPosition = 0
        creative.verticalPosition = 0
        apply(edit.adjustments, creative: creative)
    }

    func selectEffect(_ effect: CreativeEffect) {
        let previous = edit.creative.effect
        updateEffect(EffectConfiguration(effect: effect, intensity: previous.intensity, directionDegrees: previous.directionDegrees))
    }

    func setEffectIntensity(_ intensity: Double) {
        let previous = edit.creative.effect
        updateEffect(EffectConfiguration(effect: previous.effect, intensity: intensity, directionDegrees: previous.directionDegrees))
    }

    func setEffectDirection(_ direction: Double) {
        let previous = edit.creative.effect
        updateEffect(EffectConfiguration(effect: previous.effect, intensity: previous.intensity, directionDegrees: direction))
    }

    private func updateEffect(_ effect: EffectConfiguration) {
        var creative = edit.creative
        creative.effect = effect
        apply(edit.adjustments, creative: creative)
    }

    var canExport: Bool { result?.requestID == request.id }

    func exportRequest() -> RenderRequest? {
        guard let result, result.requestID == request.id else { return nil }
        return RenderRequest(asset: asset, source: source, edit: edit, mode: .export,
                             frozenEnhancement: result.enhancement, frozenCreative: result.creative)
    }

    func retryPreview() { schedule(.highQualityPreview) }

    private func apply(_ adjustments: AdjustmentConfiguration, enhancement: EnhancementConfiguration? = nil,
                       look: LookConfiguration? = nil, creative: CreativeConfiguration? = nil) {
        let enhancement = enhancement ?? edit.enhancement
        let look = look ?? edit.look
        let creative = creative ?? edit.creative
        guard adjustments != edit.adjustments || enhancement != edit.enhancement || look != edit.look ||
            creative != edit.creative else { return }
        edit = EditConfiguration(sourceAssetID: asset.id, adjustments: adjustments, enhancement: enhancement,
                                 look: look, creative: creative)
        schedule(isDragging ? .interactivePreview : .highQualityPreview)
    }

    private func schedule(_ mode: RenderMode) {
        request = RenderRequest(asset: asset, source: source, edit: edit, mode: mode)
        isRendering = true
        renderError = nil
    }

    func render(_ pending: RenderRequest) async {
        do {
            if pending.mode == .interactivePreview {
                try await Task.sleep(for: .milliseconds(80))
            }
            let output = try await renderer.render(pending)
            guard !Task.isCancelled, request.id == output.requestID else { return }
            result = output
            isRendering = false
        } catch {
            guard !Task.isCancelled, pending.id == request.id else { return }
            isRendering = false
            renderError = error.localizedDescription
        }
    }
}
