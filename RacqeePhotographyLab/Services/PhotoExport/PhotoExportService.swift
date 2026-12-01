import Foundation
import ImageIO
import Photos
import UniformTypeIdentifiers

enum ExportFormat: String, Codable, CaseIterable, Identifiable, Sendable {
    case jpeg = "JPEG"
    case png = "PNG"

    var id: Self { self }
    var type: UTType { self == .jpeg ? .jpeg : .png }
    var fileExtension: String { self == .jpeg ? "jpg" : "png" }
}

struct ExportConfiguration: Codable, Sendable {
    var format: ExportFormat
    let jpegQuality: Double

    init(format: ExportFormat = .jpeg) {
        self.format = format
        jpegQuality = 0.95
    }
}

struct ExportDiagnostics: Codable, Sendable {
    let sourceAssetID: String
    let sourceChecksum: String
    let edit: EditConfiguration
    let enhancement: EnhancementResult?
    let lookParameters: LookParameters?
    let creative: CreativeResolution?
    let export: ExportConfiguration
    let outputFilename: String
    let pixelWidth: Int
    let pixelHeight: Int
    let durationSeconds: Double
    let warnings: [String]
}

/// The export preview, Photos operation and activity controller retain the file while using it.
final class TemporaryExport: Sendable {
    let url: URL
    private let directory: URL

    init(filename: String) throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        url = directory.appendingPathComponent(filename)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
    }

    deinit { try? FileManager.default.removeItem(at: directory) }
}

struct ExportResult: Sendable {
    let file: TemporaryExport
    let preview: CGImage
    let warnings: [String]
    let enhancement: EnhancementResult?
}

private struct StudioExportDiagnostics: Encodable {
    let schemaVersion: Int
    let templateVersion: Int
    let studio: StudioConfiguration
    let photos: [StudioPhotoRecord]
    let export: ExportConfiguration
    let outputFilename: String
    let pixelWidth: Int
    let pixelHeight: Int
    let durationSeconds: Double
    let warnings: [String]
}

private struct OverlayExportDiagnostics: Encodable {
    let schemaVersion: Int
    let templateVersion: Int
    let overlay: OverlayConfiguration
    let canvas: OverlayCanvas
    let cropPosition: StudioPosition
    let canvasCrop: SourceCrop
    let activity: TennisActivityData?
    let includesDemoStatistics: Bool
    let mapIncluded: Bool
    let sourceAssetID: String
    let sourceChecksum: String
    let edit: EditConfiguration
    let enhancement: EnhancementResult
    let creative: CreativeResolution
    let segmentation: SubjectProtection?
    let exportMode: OverlayExportMode
    let format: ExportFormat
    let outputFilename: String
    let pixelWidth: Int
    let pixelHeight: Int
    let durationSeconds: Double
    let warnings: [String]
}

enum ExportError: LocalizedError {
    case busy, encoding, invalidOutput, photosPermission, effectSkipped

    var errorDescription: String? {
        switch self {
        case .busy: "Another export is still running. Try again when it finishes."
        case .encoding: "The image file could not be written. Check available storage and try again."
        case .invalidOutput: "The encoded file did not match the expected resolution, orientation, or privacy settings."
        case .effectSkipped: "The creative effect was skipped. Confirm the fallback preview before exporting."
        case .photosPermission: "Allow Racqee Photography Lab to add photos in Settings, or use Share to save your export."
        }
    }
}

actor PhotoExportService {
    static let shared = PhotoExportService()

    private var isExporting = false

    func prepare(_ request: RenderRequest, configuration: ExportConfiguration) async throws -> ExportResult {
        guard !isExporting else { throw ExportError.busy }
        guard request.mode == .export else { throw ProcessingError.configuration }
        isExporting = true
        defer { isExporting = false }
        let start = ProcessInfo.processInfo.systemUptime
        let rendered = try await ImageRenderService.shared.render(request)
        try Task.checkCancellation()

        if rendered.creative.effectStatus == .skipped && request.frozenCreative?.effectStatus != .skipped {
            throw ExportError.effectSkipped
        }

        let exposure = String(format: "%+.2f", locale: Locale(identifier: "en_US_POSIX"), request.edit.adjustments[.exposure])
        let crop = rendered.creative.crop
        let requestedRatio = request.edit.creative.ratio
        let ratio = (crop == nil || requestedRatio == .original ? request.asset.aspectRatioLabel : requestedRatio.rawValue)
            .replacingOccurrences(of: ":", with: "x")
        let effect = rendered.creative.effectStatus == .applied ? "_" + request.edit.creative.effect.effect.rawValue : ""
        let look = request.edit.look
        let version = String(format: "%02d", look.lookVersion)
        let intensity = Int((look.intensity * 100).rounded())
        let lookSuffix = look.lookID == .original ? "" : "_\(look.lookID.rawValue)_v\(version)_I\(intensity)"
        let stem = "\(request.asset.id)\(lookSuffix)\(effect)_EV\(exposure)_\(ratio)_R\(UUID().uuidString)"
        let file = try TemporaryExport(filename: stem + "." + configuration.format.fileExtension)

        var warnings = rendered.warnings + [rendered.creative.compositionWarning, rendered.creative.effectWarning].compactMap { $0 }
        var image = rendered.image
        if configuration.format == .jpeg && mayContainAlpha(image, sourceFormat: request.asset.format) {
            image = try opaqueJPEGInput(image)
            warnings.append("JPEG uses a white background for any transparent pixels.")
        }

        let sourceDimensions = request.asset.displayDimensions
        let dimensions = (width: crop?.width ?? sourceDimensions.width, height: crop?.height ?? sourceDimensions.height)
        try encode(image, to: file.url, configuration: configuration)
        try validate(file.url, expectedWidth: dimensions.width, expectedHeight: dimensions.height, format: configuration.format)
        let preview = try PhotoImageReader.thumbnail(at: file.url, maxPixelSize: 1280)
        try Task.checkCancellation()

        let diagnostics = ExportDiagnostics(sourceAssetID: request.asset.id, sourceChecksum: request.asset.contentHash,
                                            edit: request.edit, enhancement: rendered.enhancement,
                                            lookParameters: try LookDefinition.resolve(look), creative: rendered.creative, export: configuration,
                                            outputFilename: file.url.lastPathComponent,
                                            pixelWidth: dimensions.width, pixelHeight: dimensions.height,
                                            durationSeconds: ProcessInfo.processInfo.systemUptime - start, warnings: warnings)
        if request.asset.sourceType == .benchmark {
            try saveExperiment(diagnostics, filename: stem + ".json")
        }
        return ExportResult(file: file, preview: preview, warnings: warnings, enhancement: rendered.enhancement)
    }

    func prepareStudio(_ preview: StudioPreview, renderer: StudioRenderer,
                       configuration: ExportConfiguration) async throws -> ExportResult {
        guard !isExporting else { throw ExportError.busy }
        isExporting = true
        defer { isExporting = false }
        let start = ProcessInfo.processInfo.systemUptime
        let image = try await renderer.renderExport(preview)
        try Task.checkCancellation()

        let studio = preview.request.configuration
        let ratio = studio.canvas.rawValue.replacingOccurrences(of: ":", with: "x")
        let size = studio.canvas.size
        let stem = "\(studio.template.rawValue)_\(ratio)_R\(UUID().uuidString)"
        let file = try TemporaryExport(filename: stem + "." + configuration.format.fileExtension)
        try encode(image, to: file.url, configuration: configuration)
        try validate(file.url, expectedWidth: Int(size.width), expectedHeight: Int(size.height), format: configuration.format)
        let thumbnail = try PhotoImageReader.thumbnail(at: file.url, maxPixelSize: 1280)
        try Task.checkCancellation()

        let diagnostics = StudioExportDiagnostics(schemaVersion: 1, templateVersion: 1, studio: studio, photos: preview.photos,
                                                  export: configuration, outputFilename: file.url.lastPathComponent,
                                                  pixelWidth: image.width, pixelHeight: image.height,
                                                  durationSeconds: ProcessInfo.processInfo.systemUptime - start,
                                                  warnings: preview.warnings)
        try saveExperiment(diagnostics, filename: stem + ".json")
        return ExportResult(file: file, preview: thumbnail, warnings: preview.warnings, enhancement: nil)
    }

    func prepareOverlay(_ preview: OverlayPreview, renderer: OverlayRenderer, mode: OverlayExportMode,
                        configuration: ExportConfiguration) async throws -> ExportResult {
        guard !isExporting else { throw ExportError.busy }
        guard mode == .photo || configuration.format == .png else { throw OverlayRenderError.unavailable }
        let request = preview.request
        if request.configuration.template == .courtMap, let court = request.activity.court, preview.map?.court != court {
            throw OverlayRenderError.unavailable
        }
        isExporting = true
        defer { isExporting = false }
        let start = ProcessInfo.processInfo.systemUptime
        let image = try await renderer.export(preview, mode: mode)
        try Task.checkCancellation()
        let size = preview.outputSize
        let variant = mode == .transparent ? "alpha" : "photo"
        let stem = "\(request.photo.asset.id)_\(request.configuration.template.rawValue)_\(variant)_R\(UUID().uuidString)"
        let file = try TemporaryExport(filename: stem + "." + configuration.format.fileExtension)
        let encoded = configuration.format == .jpeg ? try opaqueJPEGInput(image) : image
        try encode(encoded, to: file.url, configuration: configuration)
        try validate(file.url, expectedWidth: Int(size.width), expectedHeight: Int(size.height), format: configuration.format)
        if mode == .transparent {
            let source = try PhotoImageReader.open(file.url, filename: file.url.lastPathComponent)
            guard let metadata = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                  metadata[kCGImagePropertyHasAlpha] as? Bool == true else { throw ExportError.invalidOutput }
        }
        let thumbnail = try PhotoImageReader.thumbnail(at: file.url, maxPixelSize: 1280)
        try Task.checkCancellation()
        let diagnostics = OverlayExportDiagnostics(
            schemaVersion: 1, templateVersion: 1, overlay: request.configuration, canvas: request.canvas,
            cropPosition: request.cropPosition, canvasCrop: preview.crop,
            activity: request.configuration.template.category == .stats ? request.activity : nil,
            includesDemoStatistics: request.activity.showsDemoStatistics(in: request.configuration.template),
            mapIncluded: preview.map != nil, sourceAssetID: request.photo.asset.id, sourceChecksum: request.photo.asset.contentHash,
            edit: request.photo.edit, enhancement: preview.enhancement, creative: preview.creative,
            segmentation: request.configuration.template.category == .depth ? preview.subject?.protection : nil,
            exportMode: mode, format: configuration.format, outputFilename: file.url.lastPathComponent,
            pixelWidth: image.width, pixelHeight: image.height, durationSeconds: ProcessInfo.processInfo.systemUptime - start,
            warnings: preview.warnings
        )
        try saveExperiment(diagnostics, filename: stem + ".json")
        return ExportResult(file: file, preview: thumbnail, warnings: preview.warnings, enhancement: nil)
    }

    func saveToPhotos(_ file: TemporaryExport) async throws {
        let authorization = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        let status = authorization == .notDetermined
            ? await PHPhotoLibrary.requestAuthorization(for: .addOnly) : authorization
        guard status == .authorized || status == .limited else { throw ExportError.photosPermission }

        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .photo, fileURL: file.url, options: nil)
        }
    }

    private func encode(_ image: CGImage, to url: URL, configuration: ExportConfiguration) throws {
        guard let encoder = CGImageDestinationCreateWithURL(url as CFURL, configuration.format.type.identifier as CFString,
                                                           1, nil) else { throw ExportError.encoding }
        // The CGImage carries sRGB. No source metadata is passed to the destination.
        var properties: [CFString: Any] = [kCGImagePropertyOrientation: 1]
        if configuration.format == .jpeg { properties[kCGImageDestinationLossyCompressionQuality] = configuration.jpegQuality }
        CGImageDestinationAddImage(encoder, image, properties as CFDictionary)
        guard CGImageDestinationFinalize(encoder) else { throw ExportError.encoding }
    }

    private func validate(_ url: URL, expectedWidth: Int, expectedHeight: Int, format: ExportFormat) throws {
        let source = try PhotoImageReader.open(url, filename: url.lastPathComponent)
        guard CGImageSourceGetType(source) as String? == format.type.identifier,
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              properties[kCGImagePropertyPixelWidth] as? Int == expectedWidth,
              properties[kCGImagePropertyPixelHeight] as? Int == expectedHeight,
              (properties[kCGImagePropertyOrientation] as? Int ?? 1) == 1,
              properties[kCGImagePropertyGPSDictionary] == nil else { throw ExportError.invalidOutput }
    }

    private func mayContainAlpha(_ image: CGImage, sourceFormat: PhotoFormat) -> Bool {
        guard sourceFormat != .jpeg else { return false }
        switch image.alphaInfo {
        case .none, .noneSkipFirst, .noneSkipLast: return false
        default: return true
        }
    }

    private func opaqueJPEGInput(_ image: CGImage) throws -> CGImage {
        guard let space = image.colorSpace,
              let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { throw ExportError.encoding }
        let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        context.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
        context.fill(bounds)
        context.draw(image, in: bounds)
        guard let opaque = context.makeImage() else { throw ExportError.encoding }
        return opaque
    }

    private func saveExperiment(_ diagnostics: some Encodable, filename: String) throws {
        let directory = URL.applicationSupportDirectory
            .appendingPathComponent("RacqeePhotographyLab", isDirectory: true)
            .appendingPathComponent("Experiments", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(diagnostics).write(to: directory.appendingPathComponent(filename), options: .atomic)
    }
}
