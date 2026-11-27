import CryptoKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

enum PhotoImageReader {
    static func checksum(of url: URL) throws -> String {
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        var hash = SHA256()
        while let block = try file.read(upToCount: 256 * 1024), !block.isEmpty {
            try Task.checkCancellation()
            hash.update(data: block)
        }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }

    static func inspect(_ url: URL, id: String, filename: String, sourceType: PhotoSourceType,
                        relativePath: String, importedAt: Date? = nil) throws -> PhotoAsset {
        let source = try open(url, filename: filename)
        let format: PhotoFormat
        switch CGImageSourceGetType(source) as String? {
        case UTType.jpeg.identifier: format = .jpeg
        case UTType.png.identifier: format = .png
        case UTType.heic.identifier: format = .heic
        default: throw PhotoError.unsupported
        }
        let count = CGImageSourceGetCount(source)
        guard count > 0 else { throw PhotoError.invalid(filename) }
        guard count == 1 else { throw PhotoError.animated }
        guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int, width > 0,
              let height = properties[kCGImagePropertyPixelHeight] as? Int, height > 0
        else { throw PhotoError.invalid(filename) }
        let orientation = properties[kCGImagePropertyOrientation] as? Int
        if let orientation, !(1...8).contains(orientation) { throw PhotoError.invalid(filename) }

        try SourceContainerCheck.validate(url, format: format, filename: filename)
        // Force pixel decoding. A readable header alone does not establish a valid import.
        _ = try thumbnail(source, maxPixelSize: 96, filename: filename)
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        guard let byteCount = attributes[.size] as? NSNumber else { throw PhotoError.missing(filename) }
        return PhotoAsset(id: id, filename: filename, sourceType: sourceType, relativeFilePath: relativePath,
                          pixelWidth: width, pixelHeight: height, format: format, orientation: orientation,
                          colorProfile: properties[kCGImagePropertyProfileName] as? String,
                          fileSize: byteCount.int64Value, contentHash: try checksum(of: url), importedAt: importedAt)
    }

    static func thumbnail(at url: URL, maxPixelSize: Int) throws -> CGImage {
        let source = try open(url, filename: url.lastPathComponent)
        return try thumbnail(source, maxPixelSize: maxPixelSize, filename: url.lastPathComponent)
    }

    private static func open(_ url: URL, filename: String) throws -> CGImageSource {
        guard FileManager.default.isReadableFile(atPath: url.path) else { throw PhotoError.missing(filename) }
        let options = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, options) else { throw PhotoError.invalid(filename) }
        return source
    }

    private static func thumbnail(_ source: CGImageSource, maxPixelSize: Int, filename: String) throws -> CGImage {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete
        else { throw PhotoError.invalid(filename) }
        return image
    }
}
