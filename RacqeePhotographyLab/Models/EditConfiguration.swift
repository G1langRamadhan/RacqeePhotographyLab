import Foundation

enum AdjustmentParameter: String, CaseIterable, CodingKey, Sendable {
    case exposure, brightness, contrast, highlights, shadows
    case saturation, vibrance, temperatureShift, tintShift
    case sharpness, vignette

    var title: String {
        switch self {
        case .temperatureShift: "Temperature"
        case .tintShift: "Tint"
        default: rawValue.capitalized
        }
    }

    var range: ClosedRange<Double> {
        switch self {
        case .exposure: -2...2
        case .brightness: -0.25...0.25
        case .contrast: 0.5...1.5
        case .highlights, .shadows, .vibrance: -1...1
        case .saturation: 0...2
        case .temperatureShift: -1500...1500
        case .tintShift: -50...50
        case .sharpness, .vignette: 0...1
        }
    }

    var neutral: Double {
        switch self {
        case .contrast, .saturation: 1
        default: 0
        }
    }
}

struct AdjustmentConfiguration: Codable, Equatable, Sendable {
    // Store active overrides in memory. The encoded configuration includes every logical value.
    private var overrides: [AdjustmentParameter: Double] = [:]

    init() {}

    var isNeutral: Bool { overrides.isEmpty }

    subscript(_ parameter: AdjustmentParameter) -> Double {
        get { overrides[parameter, default: parameter.neutral] }
        set {
            let range = parameter.range
            let value = newValue.isFinite ? min(range.upperBound, max(range.lowerBound, newValue)) : parameter.neutral
            overrides[parameter] = value == parameter.neutral ? nil : value
        }
    }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: AdjustmentParameter.self)
        for parameter in AdjustmentParameter.allCases {
            self[parameter] = try values.decodeIfPresent(Double.self, forKey: parameter) ?? parameter.neutral
        }
    }

    func encode(to encoder: any Encoder) throws {
        var values = encoder.container(keyedBy: AdjustmentParameter.self)
        for parameter in AdjustmentParameter.allCases {
            try values.encode(self[parameter], forKey: parameter)
        }
    }
}

struct EditConfiguration: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 6
    static let currentEngineVersion = "1.5"

    let schemaVersion: Int
    let engineVersion: String
    let sourceAssetID: String
    let adjustments: AdjustmentConfiguration
    let enhancement: EnhancementConfiguration
    let look: LookConfiguration
    let creative: CreativeConfiguration

    init(sourceAssetID: String, adjustments: AdjustmentConfiguration = AdjustmentConfiguration(),
         enhancement: EnhancementConfiguration = EnhancementConfiguration(), look: LookConfiguration = LookConfiguration(),
         creative: CreativeConfiguration = CreativeConfiguration()) {
        schemaVersion = Self.currentSchemaVersion
        engineVersion = Self.currentEngineVersion
        self.sourceAssetID = sourceAssetID
        self.adjustments = adjustments
        self.enhancement = enhancement
        self.look = look
        self.creative = creative
    }

    private enum CodingKeys: String, CodingKey { case schemaVersion, engineVersion, sourceAssetID, adjustments, enhancement, look, creative }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let schema = try values.decode(Int.self, forKey: .schemaVersion)
        let engine = try values.decode(String.self, forKey: .engineVersion)
        let id = try values.decode(String.self, forKey: .sourceAssetID)
        let saved = try values.decode(AdjustmentConfiguration.self, forKey: .adjustments)

        switch (schema, engine) {
        case (1, "1.0"):
            var migrated = AdjustmentConfiguration()
            migrated[.exposure] = saved[.exposure]
            self.init(sourceAssetID: id, adjustments: migrated)
        case (2, "1.1"):
            self.init(sourceAssetID: id, adjustments: saved)
        case (3, "1.2"), (4, "1.3"), (5, "1.4"), (Self.currentSchemaVersion, Self.currentEngineVersion):
            let enhancement = try values.decodeIfPresent(EnhancementConfiguration.self, forKey: .enhancement)
            let look = schema >= 4 ? try values.decodeIfPresent(LookConfiguration.self, forKey: .look) : nil
            let creative = schema >= 5 ? try values.decodeIfPresent(CreativeConfiguration.self, forKey: .creative) : nil
            self.init(sourceAssetID: id, adjustments: saved, enhancement: enhancement ?? EnhancementConfiguration(),
                      look: look ?? LookConfiguration(), creative: creative ?? CreativeConfiguration())
        default:
            throw DecodingError.dataCorruptedError(forKey: .schemaVersion, in: values,
                                                   debugDescription: "Unsupported edit schema or engine version.")
        }
    }
}
