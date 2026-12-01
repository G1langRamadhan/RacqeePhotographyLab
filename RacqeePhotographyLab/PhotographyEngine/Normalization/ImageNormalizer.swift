import CoreImage
import ImageIO

enum ImageNormalizer {
    struct Source {
        let image: CIImage
        let warnings: [String]
    }

    static func load(_ asset: PhotoAsset, at url: URL, fallbackColorSpace: CGColorSpace) throws -> Source {
        let source = try PhotoImageReader.open(url, filename: asset.filename)
        // Match the managed record before any pixels are processed.
        guard try PhotoImageReader.checksum(of: url) == asset.contentHash else {
            throw PhotoError.integrity(asset.filename)
        }
        let options = [
            kCGImageSourceShouldCache: false,
            kCGImageSourceDecodeRequest: kCGImageSourceDecodeToSDR
        ] as CFDictionary
        guard let pixels = CGImageSourceCreateImageAtIndex(source, 0, options),
              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete else {
            throw PhotoError.invalid(asset.filename)
        }
        guard pixels.width == asset.pixelWidth, pixels.height == asset.pixelHeight else {
            throw ProcessingError.geometry
        }

        var imageOptions: [CIImageOption: Any] = [.toneMapHDRtoSDR: true]
        var warnings: [String] = []
        if pixels.colorSpace == nil {
            imageOptions[.colorSpace] = fallbackColorSpace
            warnings.append("The decoder supplied no color space. The render uses sRGB for the input.")
        }
        if CGImageSourceCopyAuxiliaryDataInfoAtIndex(source, 0, kCGImageAuxiliaryDataTypeHDRGainMap) != nil {
            warnings.append("The source contains HDR information. The render uses the system SDR representation.")
        }

        // CGImageSourceCreateImageAtIndex supplies encoded pixel axes. Apply EXIF here only.
        let oriented = CIImage(cgImage: pixels, options: imageOptions)
            .oriented(forExifOrientation: Int32(asset.orientation ?? 1))
        let bounds = oriented.extent
        let expected = asset.displayDimensions
        guard bounds.width == CGFloat(expected.width), bounds.height == CGFloat(expected.height) else {
            throw ProcessingError.geometry
        }
        let normalized = oriented.transformed(by: CGAffineTransform(translationX: -bounds.minX, y: -bounds.minY))
        return Source(image: normalized, warnings: warnings)
    }
}
