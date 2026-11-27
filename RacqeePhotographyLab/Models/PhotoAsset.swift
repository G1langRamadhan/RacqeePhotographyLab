import Foundation

enum PhotoSourceType: String, Codable, Sendable {
    case benchmark
    case imported
}

enum PhotoFormat: String, Codable, Sendable {
    case jpeg = "JPEG"
    case png = "PNG"
    case heic = "HEIC"
}

struct PhotoAsset: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let filename: String
    let sourceType: PhotoSourceType
    let relativeFilePath: String
    let pixelWidth: Int
    let pixelHeight: Int
    let format: PhotoFormat
    let orientation: Int?
    let colorProfile: String?
    let fileSize: Int64
    let contentHash: String
    let importedAt: Date?

    var displayDimensions: (width: Int, height: Int) {
        if let orientation, (5...8).contains(orientation) {
            return (pixelHeight, pixelWidth)
        }
        return (pixelWidth, pixelHeight)
    }

    var aspectRatioLabel: String {
        let (width, height) = displayDimensions
        var a = width
        var b = height
        while b > 0 { (a, b) = (b, a % b) }
        return "\(width / a):\(height / a)"
    }
}

struct PhotoLibraryResult: Sendable {
    var assets: [PhotoAsset] = []
    var issues: [String] = []
}

enum PhotoError: LocalizedError {
    case missing(String), invalid(String), unsupported, animated, integrity(String), manifest, metadata, unavailable, storageFull

    var errorDescription: String? {
        switch self {
        case .missing(let filename): "The source file “\(filename)” is missing or unreadable."
        case .invalid(let filename): "“\(filename)” could not be decoded as a complete photograph."
        case .unsupported: "Choose a JPEG, PNG or supported HEIC photograph."
        case .animated: "Choose a single still photograph. This file contains multiple images."
        case .integrity(let filename): "The source for “\(filename)” differs from its recorded checksum."
        case .manifest: "The benchmark manifest is missing or invalid. Restore the bundled resources and try again."
        case .metadata: "The saved photo record is damaged or uses an unsupported version."
        case .unavailable: "Photos could not deliver the selected file. Open it in Photos and try again."
        case .storageFull: "There is insufficient storage to import this photograph. Free some space and try again."
        }
    }
}
