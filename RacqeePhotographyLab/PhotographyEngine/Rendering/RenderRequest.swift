import CoreGraphics
import Foundation

enum RenderMode: Hashable, Sendable {
    case lookThumbnail
    case interactivePreview
    case highQualityPreview
    case export

    var maximumLongEdge: CGFloat? {
        switch self {
        case .lookThumbnail: 144
        case .interactivePreview: 1280
        case .highQualityPreview: 2048
        case .export: nil
        }
    }
}

struct RenderRequest: Sendable {
    let id = UUID()
    let asset: PhotoAsset
    let source: URL
    let edit: EditConfiguration
    let mode: RenderMode
    let frozenEnhancement: EnhancementResult?
    let frozenCreative: CreativeResolution?

    init(asset: PhotoAsset, source: URL, edit: EditConfiguration, mode: RenderMode,
         frozenEnhancement: EnhancementResult? = nil, frozenCreative: CreativeResolution? = nil) {
        self.asset = asset
        self.source = source
        self.edit = edit
        self.mode = mode
        self.frozenEnhancement = frozenEnhancement
        self.frozenCreative = frozenCreative
    }
}

struct RenderResult: Sendable {
    let requestID: UUID
    let image: CGImage
    let original: CGImage?
    let enhancement: EnhancementResult
    let creative: CreativeResolution
    let subjectDiagnostics: SubjectDiagnostics?
    let warnings: [String]
}

enum ProcessingError: LocalizedError {
    case configuration, geometry, lookUnavailable, render
    case creativeChanged(String)

    var errorDescription: String? {
        switch self {
        case .configuration: "The edit configuration does not match this photograph or engine version."
        case .geometry: "The image dimensions do not match the managed source."
        case .lookUnavailable: "This Signature Look version is unavailable."
        case .creativeChanged(let reason): "The export could not match the creative preview. " + reason
        case .render: "The image could not be rendered. Try again with the current settings."
        }
    }
}
