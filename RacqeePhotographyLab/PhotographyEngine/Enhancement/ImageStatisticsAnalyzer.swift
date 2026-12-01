import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation

enum ImageStatisticsAnalyzer {
    private static let maximumLongEdge: CGFloat = 256
    private static let linearSRGB = (0...255).map { byte in
        let sRGB = Double(byte) / 255
        return sRGB <= 0.04045 ? sRGB / 12.92 : pow((sRGB + 0.055) / 1.055, 2.4)
    }

    static func analyze(_ source: CIImage, context: CIContext, sRGB: CGColorSpace) throws -> EnhancementStatistics {
        let extent = source.extent
        let scale = min(1, maximumLongEdge / max(extent.width, extent.height))
        let width = max(1, Int((extent.width * scale).rounded()))
        let height = max(1, Int((extent.height * scale).rounded()))
        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        let scaled: CIImage
        if scale < 1 {
            let downsample = CIFilter.lanczosScaleTransform()
            downsample.inputImage = source.clampedToExtent()
            downsample.scale = Float(scale)
            downsample.aspectRatio = 1
            guard let output = downsample.outputImage else { throw EnhancementError.analysis }
            scaled = output.cropped(to: bounds)
        } else {
            scaled = source
        }
        guard let sample = context.createCGImage(scaled, from: bounds, format: .RGBA8, colorSpace: sRGB),
              let bitmap = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                     bytesPerRow: width * 4, space: sRGB,
                                     bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue |
                                         CGImageAlphaInfo.premultipliedLast.rawValue),
              let data = bitmap.data else { throw EnhancementError.analysis }

        bitmap.setBlendMode(.copy)
        bitmap.draw(sample, in: bounds)
        let pixels = data.assumingMemoryBound(to: UInt8.self)
        var histogram = [Int](repeating: 0, count: 256)
        var count = 0
        var shadows = 0
        var nearWhite = 0
        var clipped = 0
        var regions = [NeutralRegion](repeating: NeutralRegion(), count: 4)

        for y in 0..<height {
            try Task.checkCancellation()
            for x in 0..<width {
                let offset = (y * width + x) * 4
                guard pixels[offset + 3] == 255 else { continue }
                let red = Int(pixels[offset])
                let green = Int(pixels[offset + 1])
                let blue = Int(pixels[offset + 2])
                let luminance = 0.2126 * linearSRGB[red] + 0.7152 * linearSRGB[green] + 0.0722 * linearSRGB[blue]
                histogram[Int(min(255, (luminance * 255).rounded()))] += 1
                count += 1
                if luminance < 0.035 { shadows += 1 }
                if luminance >= 0.95 { nearWhite += 1 }
                if max(red, green, blue) >= 254 { clipped += 1 }

                let region = (y * 2 / height) * 2 + x * 2 / width
                regions[region].record(red: red, green: green, blue: blue, luminance: luminance)
            }
        }
        // Fully transparent and near-empty samples have insufficient evidence for a correction.
        guard count >= 32 else { throw EnhancementError.insufficientSamples }

        let total = Double(count)
        return EnhancementStatistics(width: width, height: height, opaqueSampleCount: count,
                                     luminanceP10: percentile(0.10, histogram, count: count),
                                     luminanceP50: percentile(0.50, histogram, count: count),
                                     luminanceP90: percentile(0.90, histogram, count: count),
                                     luminanceP99: percentile(0.99, histogram, count: count),
                                     shadowFraction: Double(shadows) / total, nearWhiteFraction: Double(nearWhite) / total,
                                     clippedChannelFraction: Double(clipped) / total,
                                     neutralCandidateFraction: Double(regions.reduce(0) { $0 + $1.candidates }) / total,
                                     neutralRedBlueBias: agreedNeutralBias(regions))
    }

    private static func percentile(_ fraction: Double, _ histogram: [Int], count: Int) -> Double {
        let rank = Int(ceil(Double(count) * fraction))
        var runningCount = 0
        for (bin, frequency) in histogram.enumerated() {
            runningCount += frequency
            if runningCount >= rank { return Double(bin) / 255 }
        }
        return 1
    }

    private struct NeutralRegion {
        var count = 0
        var candidates = 0
        var redBlueSum = 0.0

        mutating func record(red: Int, green: Int, blue: Int, luminance: Double) {
            count += 1
            guard (0.10...0.65).contains(luminance),
                  max(red, green, blue) - min(red, green, blue) <= 25,
                  abs(Double(green) - Double(red + blue) / 2) <= 9 else { return }
            candidates += 1
            redBlueSum += Double(red - blue) / 255
        }
    }

    private static func agreedNeutralBias(_ regions: [NeutralRegion]) -> Double? {
        guard regions.allSatisfy({ region in
            region.candidates >= 12 && Double(region.candidates) >= Double(region.count) * 0.08
        }) else { return nil }

        let means = regions.map { $0.redBlueSum / Double($0.candidates) }
        guard let low = means.min(), let high = means.max(), high - low <= 0.025,
              low >= 0.015 || high <= -0.015 else { return nil }
        return means.reduce(0, +) / Double(means.count)
    }
}
