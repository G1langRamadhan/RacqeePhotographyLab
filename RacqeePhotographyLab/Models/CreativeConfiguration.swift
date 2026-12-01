import CoreGraphics
import Foundation

enum CompositionRatio: String, CaseIterable, Codable, Sendable {
    case original = "Original"
    case square = "1:1"
    case classicPortrait = "3:4"
    case feedPortrait = "4:5"
    case vertical = "9:16"

    var title: String { self == .original ? "Original ratio" : rawValue }

    var units: (width: Int, height: Int)? {
        switch self {
        case .original: nil
        case .square: (1, 1)
        case .classicPortrait: (3, 4)
        case .feedPortrait: (4, 5)
        case .vertical: (9, 16)
        }
    }
}

enum FramingStyle: String, CaseIterable, Codable, Sendable {
    case original = "Original / No Crop"
    case wide = "Wide"
    case balanced = "Balanced"
    case closeUp = "Close-up"
}

enum CreativeEffect: String, CaseIterable, Codable, Sendable {
    case none = "EFFECT-000"
    case spotlight = "EFFECT-001"
    case filmGrain = "EFFECT-002"
    case depthBlur = "EFFECT-003"
    case speedBlur = "EFFECT-004"
    case motionTrail = "EFFECT-005"

    var title: String {
        switch self {
        case .none: "None"
        case .spotlight: "Spotlight"
        case .filmGrain: "Film Grain"
        case .depthBlur: "Depth Blur"
        case .speedBlur: "Speed Blur"
        case .motionTrail: "Motion Trail (Simulated)"
        }
    }

    var needsSubject: Bool { self != .none && self != .filmGrain }
    var needsMask: Bool { self == .depthBlur || self == .speedBlur || self == .motionTrail }
}

struct EffectConfiguration: Codable, Equatable, Sendable {
    let effect: CreativeEffect
    let intensity: Double
    let directionDegrees: Double

    init(effect: CreativeEffect = .none, intensity: Double = 0.45, directionDegrees: Double = 0) {
        self.effect = effect
        self.intensity = intensity.isFinite ? min(1, max(0, intensity)) : 0.45
        self.directionDegrees = directionDegrees.isFinite ? directionDegrees.truncatingRemainder(dividingBy: 360) : 0
    }

    var isActive: Bool { effect != .none && intensity > 0 }

    private enum CodingKeys: String, CodingKey { case effect, intensity, directionDegrees }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(effect: try values.decode(CreativeEffect.self, forKey: .effect),
                  intensity: try values.decode(Double.self, forKey: .intensity),
                  directionDegrees: try values.decodeIfPresent(Double.self, forKey: .directionDegrees) ?? 0)
    }
}

struct CreativeConfiguration: Codable, Equatable, Sendable {
    var framing: FramingStyle = .original
    var ratio: CompositionRatio = .original
    var horizontalPosition: Double = 0
    var verticalPosition: Double = 0
    var effect = EffectConfiguration()

    init() {}

    private enum CodingKeys: String, CodingKey { case framing, ratio, horizontalPosition, verticalPosition, effect }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        ratio = try values.decodeIfPresent(CompositionRatio.self, forKey: .ratio) ?? .original
        framing = try values.decodeIfPresent(FramingStyle.self, forKey: .framing) ?? (ratio == .original ? .original : .balanced)
        horizontalPosition = Self.clamped(try values.decodeIfPresent(Double.self, forKey: .horizontalPosition) ?? 0)
        verticalPosition = Self.clamped(try values.decodeIfPresent(Double.self, forKey: .verticalPosition) ?? 0)
        effect = try values.decodeIfPresent(EffectConfiguration.self, forKey: .effect) ?? EffectConfiguration()
    }

    private static func clamped(_ value: Double) -> Double {
        value.isFinite ? min(1, max(-1, value)) : 0
    }
}

enum SubjectProtection: String, Codable, Sendable {
    case instanceMask, semanticMask, softRegion

    var title: String {
        switch self {
        case .instanceMask: "Person-instance mask"
        case .semanticMask: "Semantic person mask"
        case .softRegion: "Approximate soft focus"
        }
    }
}

/// Integer coordinates measured from the top left of the normalized source.
struct SourceCrop: Codable, Equatable, Sendable {
    let x: Int
    let y: Int
    let width: Int
    let height: Int

    func imageRect(sourceHeight: Int) -> CGRect {
        CGRect(x: x, y: sourceHeight - y - height, width: width, height: height)
    }
}

struct CreativeResolution: Codable, Sendable {
    enum EffectStatus: String, Codable, Sendable { case bypassed, applied, skipped }

    static let currentVersion = 2
    let version: Int
    let crop: SourceCrop?
    let compositionWarning: String?
    var effectStatus: EffectStatus
    var effectWarning: String?
    var protection: SubjectProtection?
    let grainSeed: Int?

    init(crop: SourceCrop? = nil, compositionWarning: String? = nil, effectStatus: EffectStatus = .bypassed,
         effectWarning: String? = nil, protection: SubjectProtection? = nil, grainSeed: Int? = nil) {
        self.version = Self.currentVersion
        self.crop = crop
        self.compositionWarning = compositionWarning
        self.effectStatus = effectStatus
        self.effectWarning = effectWarning
        self.protection = protection
        self.grainSeed = grainSeed
    }
}
