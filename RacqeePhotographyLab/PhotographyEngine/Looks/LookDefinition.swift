import Foundation

struct LookParameters: Codable, Sendable {
    struct ToneCurve: Codable, Sendable {
        // The corresponding input anchors are 0, 0.25, 0.5, 0.75 and 1.
        let black: Double
        let shadow: Double
        let midtone: Double
        let highlight: Double
        let white: Double
    }

    struct Monochrome: Codable, Sendable {
        let red: Double
        let green: Double
        let blue: Double
    }

    struct ColorPolynomial: Codable, Sendable {
        struct Channel: Codable, Sendable {
            // The constant term is zero in these looks.
            let linear: Double
            let squared: Double
            let cubed: Double
        }

        let red: Channel
        let green: Channel
        let blue: Channel
    }

    let adjustments: AdjustmentConfiguration
    let toneCurve: ToneCurve?
    let monochrome: Monochrome?
    let colorPolynomial: ColorPolynomial?

    init(adjustments: [AdjustmentParameter: Double], toneCurve: ToneCurve? = nil,
         monochrome: Monochrome? = nil, colorPolynomial: ColorPolynomial? = nil) {
        var values = AdjustmentConfiguration()
        for (parameter, value) in adjustments { values[parameter] = value }
        self.adjustments = values
        self.toneCurve = toneCurve
        self.monochrome = monochrome
        self.colorPolynomial = colorPolynomial
    }
}

// Experimental recipes. Preserve published versions when creating future revisions.
enum LookDefinition {
    private static let version1: [SignatureLook: LookParameters] = [
        .classic: LookParameters(adjustments: [
            .exposure: 0.11, .contrast: 1.025, .highlights: -0.12, .shadows: 0.12, .saturation: 1.02, .sharpness: 0.07
        ]),
        .cinema: LookParameters(
            adjustments: [.exposure: -0.10, .saturation: 0.83],
            toneCurve: .init(black: 0.007, shadow: 0.194, midtone: 0.456, highlight: 0.768, white: 0.973),
            colorPolynomial: .init(red: .init(linear: 0.87, squared: 0.25, cubed: -0.11),
                                   green: .init(linear: 1.05, squared: -0.06, cubed: 0.01),
                                   blue: .init(linear: 1.18, squared: -0.22, cubed: 0.025))
        ),
        .vintage: LookParameters(
            adjustments: [.saturation: 0.67, .temperatureShift: 440],
            toneCurve: .init(black: 0.063, shadow: 0.295, midtone: 0.525, highlight: 0.731, white: 0.931)
        ),
        .noir: LookParameters(
            adjustments: [.sharpness: 0.11],
            toneCurve: .init(black: 0.003, shadow: 0.177, midtone: 0.471, highlight: 0.805, white: 0.992),
            monochrome: .init(red: 0.36, green: 0.54, blue: 0.10)
        ),
        .summer: LookParameters(
            adjustments: [.exposure: 0.25, .saturation: 0.93, .vibrance: 0.22, .temperatureShift: 180],
            toneCurve: .init(black: 0.025, shadow: 0.326, midtone: 0.565, highlight: 0.79, white: 0.975)
        ),
        .impact: LookParameters(
            adjustments: [.exposure: 0.03, .saturation: 1.14, .vibrance: 0.14, .sharpness: 0.27],
            toneCurve: .init(black: 0.004, shadow: 0.183, midtone: 0.522, highlight: 0.817, white: 0.981)
        )
    ]

    static let currentVersion = 1

    static func resolve(_ configuration: LookConfiguration) throws -> LookParameters? {
        guard configuration.lookID != .original else { return nil }
        guard configuration.lookVersion == 1, let parameters = version1[configuration.lookID] else {
            throw ProcessingError.lookUnavailable
        }
        return parameters
    }
}
