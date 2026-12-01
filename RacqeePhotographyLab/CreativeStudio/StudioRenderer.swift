import CoreGraphics
import Foundation

struct StudioProcessedPhoto: Sendable {
    let result: RenderResult
    let actionBounds: CGRect?
}

struct StudioPreview: Sendable {
    let request: StudioRequest
    let image: CGImage
    let photos: [StudioPhotoRecord]
    let warnings: [String]
    let skippedEffects: Bool
}

enum StudioError: LocalizedError {
    case selection, canvas, changed

    var errorDescription: String? {
        switch self {
        case .selection: "Choose a photograph for each template position."
        case .canvas: "The studio canvas could not be rendered."
        case .changed: "The export could not reproduce the studio preview. Refresh the preview and try again."
        }
    }
}

actor StudioRenderer {
    private struct CachedPhoto {
        let photo: StudioPhoto
        let findSubject: Bool
        let rendered: StudioProcessedPhoto
    }

    private let renderer = ImageRenderService.shared
    private var cache: [CachedPhoto] = []

    func preview(_ request: StudioRequest) async throws -> StudioPreview {
        try Task.checkCancellation()
        let config = request.configuration
        let layout = StudioLayout(configuration: config)
        let template = config.template
        try validateSelection(request, layout: layout)
        let drawer = try StudioCanvasDrawing(configuration: config, layout: layout, preview: true)
        var records: [StudioPhotoRecord] = []
        var warnings: [String] = []
        var hasSkippedEffect = false

        for (index, photo) in request.photos.enumerated() {
            try Task.checkCancellation()
            let findSubject = template.category == .photoGrid
            let rendered = try await previewPhoto(photo, findSubject: findSubject)
            let native = nativeSize(photo, crop: rendered.result.creative.crop)
            let cell = layout.photoCells[index]
            let fillsCell = findSubject || template == .noFrame
            let hint = subjectRegion(rendered.actionBounds, photo: photo, crop: rendered.result.creative.crop)
            let placement = fillsCell
                ? SmartComposition.coverCrop(in: native, aspect: cell.width / cell.height, action: hint, position: photo.position)
                : SourceCrop(x: 0, y: 0, width: Int(native.width), height: Int(native.height))
            let protectsSubject = findSubject && hint.map {
                placement.imageRect(sourceHeight: Int(native.height)).contains($0)
            } == true
            let record = StudioPhotoRecord(assetID: photo.asset.id, sourceChecksum: photo.asset.contentHash,
                                           edit: photo.edit, position: photo.position, enhancement: rendered.result.enhancement,
                                           creative: rendered.result.creative, placementCrop: placement,
                                           canvasCell: layout.photoRect(at: index, crop: placement, template: template).integral.pixelRect,
                                           subjectCentered: protectsSubject)
            records.append(record)
            try drawer.drawPhoto(rendered.result.image, native: native, record: record, index: index)
            let destination = layout.photoRect(at: index, crop: placement, template: template)
            let scale = max(destination.width / CGFloat(placement.width), destination.height / CGFloat(placement.height))
            if scale > 1.20 {
                warnings.append("\(template.slotTitle(at: index)) uses a \(Double(scale).formatted(.number.precision(.fractionLength(1))))× enlargement. A sharper source or less zoom will improve export quality.")
            }
            if findSubject && !protectsSubject {
                warnings.append(hint == nil
                                ? "\(template.slotTitle(at: index)) uses a centered crop. Vision could not find a clear player."
                                : "\(template.slotTitle(at: index)) may crop part of the player or action area.")
            }
            let creative = rendered.result.creative
            hasSkippedEffect = hasSkippedEffect || creative.effectStatus == .skipped
            let photoWarnings = rendered.result.warnings + [creative.compositionWarning, creative.effectWarning].compactMap { $0 }
            warnings += photoWarnings.map { "\(template.slotTitle(at: index)). " + $0 }
        }
        try Task.checkCancellation()
        return StudioPreview(request: request, image: try drawer.finish(), photos: records,
                             warnings: warnings, skippedEffects: hasSkippedEffect)
    }

    func renderExport(_ preview: StudioPreview) async throws -> CGImage {
        let request = preview.request
        let layout = StudioLayout(configuration: request.configuration)
        try validateSelection(request, layout: layout)
        guard preview.photos.count == request.photos.count else { throw StudioError.changed }
        let drawer = try StudioCanvasDrawing(configuration: request.configuration, layout: layout, preview: false)

        // Draw each native render directly into the canvas and release it before rendering the next photo.
        for (index, photo) in request.photos.enumerated() {
            try Task.checkCancellation()
            let record = preview.photos[index]
            guard record.assetID == photo.asset.id, record.sourceChecksum == photo.asset.contentHash,
                  record.edit == photo.edit else { throw StudioError.changed }
            let render = RenderRequest(asset: photo.asset, source: photo.source, edit: photo.edit, mode: .export,
                                       frozenEnhancement: record.enhancement, frozenCreative: record.creative)
            let result = try await renderer.renderStudioPhoto(render, findSubject: false).result
            let native = nativeSize(photo, crop: result.creative.crop)
            guard result.creative.crop == record.creative.crop,
                  result.creative.effectStatus == record.creative.effectStatus,
                  result.creative.protection == record.creative.protection,
                  result.enhancement.status == record.enhancement.status,
                  result.image.width == Int(native.width), result.image.height == Int(native.height) else {
                throw StudioError.changed
            }
            try drawer.drawPhoto(result.image, native: native, record: record, index: index)
        }
        try Task.checkCancellation()
        return try drawer.finish()
    }

    private func previewPhoto(_ photo: StudioPhoto, findSubject: Bool) async throws -> StudioProcessedPhoto {
        if let item = cache.first(where: {
            $0.photo.asset == photo.asset && $0.photo.source == photo.source &&
                $0.photo.edit == photo.edit && $0.findSubject == findSubject
        }) {
            return item.rendered
        }

        let request = RenderRequest(asset: photo.asset, source: photo.source, edit: photo.edit, mode: .highQualityPreview)
        let rendered = try await renderer.renderStudioPhoto(request, findSubject: findSubject)
        try Task.checkCancellation()
        if cache.count == 4 { cache.removeFirst() }
        cache.append(CachedPhoto(photo: photo, findSubject: findSubject, rendered: rendered))
        return rendered
    }

    private func validateSelection(_ request: StudioRequest, layout: StudioLayout) throws {
        guard request.photos.count == layout.photoCells.count,
              Set(request.photos.map(\.asset.id)).count == request.photos.count else { throw StudioError.selection }
    }

    private func nativeSize(_ photo: StudioPhoto, crop: SourceCrop?) -> CGSize {
        let size = photo.asset.displayDimensions
        return CGSize(width: crop?.width ?? size.width, height: crop?.height ?? size.height)
    }

    private func subjectRegion(_ bounds: CGRect?, photo: StudioPhoto, crop: SourceCrop?) -> CGRect? {
        guard let bounds else { return nil }
        let size = photo.asset.displayDimensions
        let frame = crop?.imageRect(sourceHeight: size.height) ?? CGRect(x: 0, y: 0, width: size.width, height: size.height)
        let overlap = frame.intersection(bounds)
        guard !overlap.isEmpty,
              overlap.width * overlap.height >= 0.5 * bounds.width * bounds.height else { return nil }
        return overlap.offsetBy(dx: -frame.minX, dy: -frame.minY)
    }

}

private extension CGRect {
    var pixelRect: SourceCrop {
        SourceCrop(x: Int(minX), y: Int(minY), width: Int(width), height: Int(height))
    }
}
