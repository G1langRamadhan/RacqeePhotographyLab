import Foundation

enum SignatureLook: String, CaseIterable, Codable, Hashable, Sendable {
    case original = "LOOK-000"
    case classic = "LOOK-001"
    case cinema = "LOOK-002"
    case vintage = "LOOK-003"
    case noir = "LOOK-004"
    case summer = "LOOK-005"
    case impact = "LOOK-006"

    var title: String {
        switch self {
        case .original: "Original"
        case .classic: "Classic"
        case .cinema: "Cinema"
        case .vintage: "Vintage"
        case .noir: "Noir"
        case .summer: "Summer"
        case .impact: "Impact"
        }
    }
}

struct LookConfiguration: Codable, Equatable, Sendable {
    let lookID: SignatureLook
    let lookVersion: Int
    let intensity: Double

    init(lookID: SignatureLook = .original, lookVersion: Int? = nil, intensity: Double = 1) {
        self.lookID = lookID
        self.lookVersion = lookVersion ?? LookDefinition.currentVersion
        self.intensity = intensity.isFinite ? min(1, max(0, intensity)) : 1
    }

    var isBypassed: Bool { lookID == .original || intensity == 0 }

    private enum CodingKeys: String, CodingKey { case lookID, lookVersion, intensity }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(lookID: try values.decode(SignatureLook.self, forKey: .lookID),
                  lookVersion: try values.decode(Int.self, forKey: .lookVersion),
                  intensity: try values.decode(Double.self, forKey: .intensity))
    }
}
