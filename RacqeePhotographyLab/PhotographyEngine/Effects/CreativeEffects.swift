import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation

struct CreativeEffects {
    private var grainTile: (seed: Int, image: CIImage)?

    private static let grainKernel = CIColorKernel(source: """
        kernel vec4 applyGrain(__sample photo, __sample noise, float strength) {
            vec4 color = unpremultiply(photo);
            float luminance = dot(color.rgb, vec3(0.2126, 0.7152, 0.0722));
            float weight = smoothstep(0.005, 0.20, luminance) * (1.0 - 0.65 * smoothstep(0.55, 1.0, luminance));
            float variation = (noise.r - 0.5) * weight * strength;
            return premultiply(vec4(color.rgb + vec3(variation), color.a));
        }
        """)

    mutating func apply(_ effect: EffectConfiguration, to image: CIImage, player: DetectedPlayer?,
                        mask: CIImage?, grainSeed: Int?) throws -> CIImage {
        let bounds = image.extent
        let shortEdge = min(bounds.width, bounds.height)
        let strength = effect.intensity
        let angle = effect.directionDegrees * .pi / 180

        switch effect.effect {
        case .none:
            return image
        case .spotlight:
            guard let player else { throw ProcessingError.render }
            return try spotlight(image, around: player.bounds, intensity: strength)
        case .filmGrain:
            guard let grainSeed else { throw ProcessingError.render }
            return try filmGrain(image, strength: strength, seed: grainSeed)
        case .depthBlur, .speedBlur:
            guard let player else { throw ProcessingError.render }
            let region = try ellipticalMask(around: player.actionBounds, in: bounds, innerRadius: 0.52,
                                            horizontalScale: 0.80, verticalScale: 0.73)
            let protected: CIImage
            if let mask {
                // Extend protection near the hands and racket while keeping the person matte well aligned.
                let subject = try feather(mask, expansion: shortEdge * 0.003, radius: shortEdge * 0.0018)
                let combine = CIFilter.maximumCompositing()
                combine.inputImage = subject
                combine.backgroundImage = region
                protected = try output(of: combine).cropped(to: bounds)
            } else {
                protected = region
            }
            let background: CIImage
            if effect.effect == .depthBlur {
                let blur = CIFilter.gaussianBlur()
                blur.inputImage = image.clampedToExtent()
                blur.radius = Float(shortEdge * 0.020 * strength)
                background = try output(of: blur)
            } else {
                let blur = CIFilter.motionBlur()
                blur.inputImage = image.clampedToExtent()
                blur.radius = Float(shortEdge * 0.073 * strength)
                blur.angle = Float(angle)
                background = try output(of: blur)
            }
            let softened = try blend(image, over: background.cropped(to: bounds), mask: protected)
            return try sourceAtop(softened, image).cropped(to: bounds)
        case .motionTrail:
            guard let player, let mask else { throw ProcessingError.render }
            return try motionTrail(image, player: player.bounds, mask: mask, strength: strength, angle: angle)
        }
    }

    private func spotlight(_ image: CIImage, around person: CGRect, intensity: Double) throws -> CIImage {
        let bounds = image.extent
        let mask = try ellipticalMask(around: person, in: bounds, innerRadius: 0.46,
                                      horizontalScale: 1.36, verticalScale: 0.94)
        // A gamma-space toe and midtone lift approximates +0.45 EV, with a shoulder at white.
        let gain = pow(2, 0.225 * intensity)
        let lift = CIFilter.toneCurve()
        lift.inputImage = image
        lift.point0 = .zero
        lift.point1 = CGPoint(x: 0.25, y: 0.25 * gain)
        lift.point2 = CGPoint(x: 0.50, y: 0.50 * gain)
        lift.point3 = CGPoint(x: 0.75, y: 0.75 + 0.050 * intensity)
        lift.point4 = CGPoint(x: 1, y: 1)
        let background = try exposed(image, ev: -1.24 * intensity)
        return try blend(output(of: lift), over: background, mask: mask).cropped(to: bounds)
    }

    private func ellipticalMask(around region: CGRect, in bounds: CGRect, innerRadius: Float,
                                horizontalScale: CGFloat, verticalScale: CGFloat) throws -> CIImage {
        let shortEdge = min(bounds.width, bounds.height)
        let radiusX = max(region.width * horizontalScale, shortEdge * 0.075)
        let radiusY = max(region.height * verticalScale, shortEdge * 0.075)
        let gradient = CIFilter.radialGradient()
        gradient.center = .zero
        gradient.radius0 = innerRadius
        gradient.radius1 = 1
        gradient.color0 = CIColor(red: 1, green: 1, blue: 1)
        gradient.color1 = CIColor(red: 0, green: 0, blue: 0)
        return try output(of: gradient)
            .transformed(by: CGAffineTransform(scaleX: radiusX, y: radiusY))
            .transformed(by: CGAffineTransform(translationX: region.midX, y: region.midY))
            .cropped(to: bounds)
    }

    private mutating func filmGrain(_ image: CIImage, strength: Double, seed: Int) throws -> CIImage {
        let tile: CIImage
        if let grainTile, grainTile.seed == seed {
            tile = grainTile.image
        } else {
            let size = 768
            var state = UInt64(seed) + 1
            var bytes = [UInt8](repeating: 255, count: size * size * 4)
            for row in 0..<size {
                try Task.checkCancellation()
                for column in 0..<size {
                    state = state &* 6364136223846793005 &+ 1442695040888963407
                    let level = UInt8((Int((state >> 56) & 255) * 3 + Int((state >> 40) & 255)) / 4)
                    let offset = (row * size + column) * 4
                    bytes[offset] = level
                    bytes[offset + 1] = level
                    bytes[offset + 2] = level
                }
            }
            tile = CIImage(bitmapData: Data(bytes), bytesPerRow: size * 4, size: CGSize(width: size, height: size),
                           format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.linearSRGB))
            grainTile = (seed, tile)
        }

        let bounds = image.extent
        // Use one source-relative scale before preview sizing or crop, and keep the tile origin fixed.
        let cell = max(1.5, max(bounds.width, bounds.height) / 540)
        let repeatTile = CIFilter.affineTile()
        repeatTile.inputImage = tile
        repeatTile.transform = CGAffineTransform(scaleX: cell, y: cell)
        let noise = try output(of: repeatTile).cropped(to: bounds)
        guard let grain = Self.grainKernel?.apply(extent: bounds, arguments: [image, noise, 0.34 * strength]) else {
            throw ProcessingError.render
        }
        return grain
    }

    private func motionTrail(_ image: CIImage, player: CGRect, mask: CIImage,
                             strength: Double, angle: Double) throws -> CIImage {
        let bounds = image.extent
        let shortEdge = min(bounds.width, bounds.height)
        let softness = shortEdge * 0.0014
        let silhouette = try feather(mask, expansion: 0, radius: softness)
        let cutout = try blend(image, over: CIImage(color: .clear).cropped(to: bounds), mask: silhouette)
        let distance = min(shortEdge * 0.105, player.height * 0.60) * (0.65 + 0.35 * strength)
        let dx = -cos(angle) * distance
        let dy = -sin(angle) * distance
        var layered = image
        for (offset, opacity) in [(1.00, 0.21), (0.57, 0.43)] {
            let ghost = try withOpacity(cutout.transformed(by: CGAffineTransform(translationX: dx * offset, y: dy * offset)),
                                        opacity * strength)
            layered = ghost.composited(over: layered).cropped(to: bounds)
        }
        let protected = try blend(image, over: layered, mask: silhouette)
        return try sourceAtop(protected, image).cropped(to: bounds)
    }

    private func feather(_ mask: CIImage, expansion: CGFloat, radius: CGFloat) throws -> CIImage {
        let bounds = mask.extent
        var image = mask.clampedToExtent()
        if expansion > 0 {
            let dilate = CIFilter.morphologyMaximum()
            dilate.inputImage = image
            dilate.radius = Float(expansion)
            image = try output(of: dilate)
        }
        let blur = CIFilter.gaussianBlur()
        blur.inputImage = image
        blur.radius = Float(radius)
        return try output(of: blur).cropped(to: bounds)
    }

    private func exposed(_ image: CIImage, ev: Double) throws -> CIImage {
        let filter = CIFilter.exposureAdjust()
        filter.inputImage = image
        filter.ev = Float(ev)
        return try output(of: filter)
    }

    private func withOpacity(_ image: CIImage, _ opacity: Double) throws -> CIImage {
        let filter = CIFilter.colorMatrix()
        filter.inputImage = image
        filter.aVector = CIVector(x: 0, y: 0, z: 0, w: opacity)
        return try output(of: filter)
    }

    private func blend(_ foreground: CIImage, over background: CIImage, mask: CIImage) throws -> CIImage {
        let filter = CIFilter.blendWithMask()
        filter.inputImage = foreground
        filter.backgroundImage = background
        filter.maskImage = mask
        return try output(of: filter)
    }

    private func sourceAtop(_ image: CIImage, _ background: CIImage) throws -> CIImage {
        let filter = CIFilter.sourceAtopCompositing()
        filter.inputImage = image
        filter.backgroundImage = background
        return try output(of: filter)
    }

    private func output(of filter: CIFilter) throws -> CIImage {
        guard let image = filter.outputImage else { throw ProcessingError.render }
        return image
    }
}
