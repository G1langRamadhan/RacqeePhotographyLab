import CoreImage
import CoreImage.CIFilterBuiltins

enum AdjustmentProcessor {
    static func apply(_ values: AdjustmentConfiguration, to source: CIImage) throws -> CIImage {
        var image = source
        let bounds = source.extent

        if values[.exposure] != 0 {
            let filter = CIFilter.exposureAdjust()
            filter.inputImage = image
            filter.ev = Float(values[.exposure])
            image = try output(of: filter)
        }

        let temperature = values[.temperatureShift]
        let tint = values[.tintShift]
        if temperature != 0 || tint != 0 {
            let filter = CIFilter.temperatureAndTint()
            filter.inputImage = image
            // Adapt from a relative source white point to the reference white point.
            filter.neutral = CIVector(x: 6500 + temperature, y: 0)
            filter.targetNeutral = CIVector(x: 6500, y: tint)
            image = try output(of: filter)
        }

        let highlights = values[.highlights]
        let shadows = values[.shadows]
        if highlights != 0 || shadows != 0 {
            let filter = CIFilter.toneCurve()
            filter.inputImage = image
            // Signed offsets lift or lower each tonal region while keeping the anchors ordered.
            filter.point0 = CGPoint(x: 0, y: 0)
            filter.point1 = CGPoint(x: 0.25, y: 0.25 + 0.1 * shadows)
            filter.point2 = CGPoint(x: 0.5, y: 0.5)
            filter.point3 = CGPoint(x: 0.75, y: 0.75 + 0.1 * highlights)
            filter.point4 = CGPoint(x: 1, y: 1)
            image = try output(of: filter)
        }

        if values[.brightness] != 0 || values[.contrast] != 1 {
            image = try colorControls(image, brightness: values[.brightness], contrast: values[.contrast])
        }

        if values[.saturation] != 1 {
            image = try colorControls(image, saturation: values[.saturation])
        }
        if values[.vibrance] != 0 {
            let filter = CIFilter.vibrance()
            filter.inputImage = image
            filter.amount = Float(values[.vibrance])
            image = try output(of: filter)
        }

        if values[.sharpness] != 0 {
            let filter = CIFilter.sharpenLuminance()
            filter.inputImage = image.clampedToExtent()
            filter.sharpness = Float(values[.sharpness])
            // Use a consistent fraction of native source size across preview and export.
            filter.radius = Float(min(8, max(1, max(bounds.width, bounds.height) / 1600)))
            image = try output(of: filter).cropped(to: bounds)
        }

        if values[.vignette] != 0 {
            let filter = CIFilter.vignette()
            filter.inputImage = image
            filter.radius = 1
            filter.intensity = Float(3 * values[.vignette])
            image = try output(of: filter)
        }

        return image.cropped(to: bounds)
    }

    private static func colorControls(_ image: CIImage, brightness: Double = 0, contrast: Double = 1,
                                      saturation: Double = 1) throws -> CIImage {
        let filter = CIFilter.colorControls()
        filter.inputImage = image
        filter.brightness = Float(brightness)
        filter.contrast = Float(contrast)
        filter.saturation = Float(saturation)
        return try output(of: filter)
    }

    private static func output(of filter: CIFilter) throws -> CIImage {
        guard let image = filter.outputImage else { throw ProcessingError.render }
        return image
    }
}
