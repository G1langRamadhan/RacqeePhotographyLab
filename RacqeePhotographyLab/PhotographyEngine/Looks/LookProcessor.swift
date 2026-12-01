import CoreImage
import CoreImage.CIFilterBuiltins

enum LookProcessor {
    static func apply(_ parameters: LookParameters, intensity: Double, to source: CIImage) throws -> CIImage {
        var styled = source
        if let weights = parameters.monochrome {
            let filter = CIFilter.colorMatrix()
            let luma = CIVector(x: weights.red, y: weights.green, z: weights.blue, w: 0)
            filter.inputImage = styled
            filter.rVector = luma
            filter.gVector = luma
            filter.bVector = luma
            filter.aVector = CIVector(x: 0, y: 0, z: 0, w: 1)
            filter.biasVector = CIVector(x: 0, y: 0, z: 0, w: 0)
            styled = try output(of: filter)
        }

        if !parameters.adjustments.isNeutral {
            styled = try AdjustmentProcessor.apply(parameters.adjustments, to: styled)
        }
        if let curve = parameters.toneCurve {
            let filter = CIFilter.toneCurve()
            filter.inputImage = styled
            filter.point0 = CGPoint(x: 0, y: curve.black)
            filter.point1 = CGPoint(x: 0.25, y: curve.shadow)
            filter.point2 = CGPoint(x: 0.50, y: curve.midtone)
            filter.point3 = CGPoint(x: 0.75, y: curve.highlight)
            filter.point4 = CGPoint(x: 1, y: curve.white)
            styled = try output(of: filter)
        }
        if let polynomial = parameters.colorPolynomial {
            let filter = CIFilter.colorPolynomial()
            filter.inputImage = styled
            filter.redCoefficients = coefficients(polynomial.red)
            filter.greenCoefficients = coefficients(polynomial.green)
            filter.blueCoefficients = coefficients(polynomial.blue)
            filter.alphaCoefficients = CIVector(x: 0, y: 1, z: 0, w: 0)
            styled = try output(of: filter)
        }

        let extent = source.extent
        styled = styled.cropped(to: extent)
        guard intensity < 1 else { return styled }
        let blend = CIFilter.dissolveTransition()
        blend.inputImage = source
        blend.targetImage = styled
        blend.time = Float(intensity)
        return try output(of: blend).cropped(to: extent)
    }

    private static func coefficients(_ channel: LookParameters.ColorPolynomial.Channel) -> CIVector {
        CIVector(x: 0, y: channel.linear, z: channel.squared, w: channel.cubed)
    }

    private static func output(of filter: CIFilter) throws -> CIImage {
        guard let image = filter.outputImage else { throw ProcessingError.render }
        return image
    }
}
