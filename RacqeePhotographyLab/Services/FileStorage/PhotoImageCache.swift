import Foundation
import ImageIO
import UniformTypeIdentifiers

actor PhotoImageCache {
    enum Size: Int { case thumbnail = 192, preview = 1600 }

    private let directory: URL

    init(directory: URL = URL.cachesDirectory.appendingPathComponent("PhotoPreviews-v1", isDirectory: true)) {
        self.directory = directory
    }

    func image(for asset: PhotoAsset, at source: URL, size: Size) throws -> CGImage {
        try Task.checkCancellation()
        guard FileManager.default.isReadableFile(atPath: source.path) else { throw PhotoError.missing(asset.filename) }
        let url = directory.appendingPathComponent("\(asset.contentHash)-\(size.rawValue).png")
        if let cached = cachedSource(url),
           let image = CGImageSourceCreateImageAtIndex(cached, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary),
           CGImageSourceGetStatusAtIndex(cached, 0) == .statusComplete {
            return image
        }
        let image = try PhotoImageReader.thumbnail(at: source, maxPixelSize: size.rawValue)
        try Task.checkCancellation()
        // Cache writes are optional. Preserve alpha and the image color space in the derived PNG.
        if let data = CFDataCreateMutable(nil, 0),
           let encoder = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) {
            CGImageDestinationAddImage(encoder, image, nil)
            if CGImageDestinationFinalize(encoder) {
                try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                try? (data as Data).write(to: url, options: .atomic)
            }
        }
        return image
    }

    private func cachedSource(_ url: URL) -> CGImageSource? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return CGImageSourceCreateWithURL(url as CFURL, nil)
    }
}
