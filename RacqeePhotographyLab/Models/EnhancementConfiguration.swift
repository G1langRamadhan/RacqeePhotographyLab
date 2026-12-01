import Foundation

enum EnhancementAlgorithm: String, CaseIterable, Codable, Hashable, Sendable {
    case appleNative
    case racqeeControlled

    var title: String {
        switch self {
        case .appleNative: "Apple Native"
        case .racqeeControlled: "Racqee Controlled"
        }
    }

    var version: Int { 1 }
}

struct EnhancementConfiguration: Codable, Equatable, Sendable {
    let isEnabled: Bool
    let algorithm: EnhancementAlgorithm
    let algorithmVersion: Int

    init(isEnabled: Bool = false, algorithm: EnhancementAlgorithm = .appleNative) {
        self.isEnabled = isEnabled
        self.algorithm = algorithm
        self.algorithmVersion = algorithm.version
    }
}

struct EnhancementResult: Codable, Sendable {
    enum Status: String, Codable, Sendable { case disabled, applied, noChange, failed }

    let configuration: EnhancementConfiguration
    var status: Status
    var resolvedAdjustments: AdjustmentConfiguration?
    var nativeFilters: [NativeEnhancementFilter] = []
    var analysis: EnhancementStatistics?
    var nativeOSVersion: String?
    var warnings: [String] = []
}

struct NativeEnhancementFilter: Codable, Sendable {
    let name: String
    let parameters: [String: Parameter]

    // Scalars and vectors have different Core Image types even for a one-component vector.
    enum Parameter: Codable, Sendable {
        case scalar(Double)
        case vector([Double])
    }
}

struct EnhancementStatistics: Codable, Sendable {
    let width: Int
    let height: Int
    let opaqueSampleCount: Int
    let luminanceP10: Double
    let luminanceP50: Double
    let luminanceP90: Double
    let luminanceP99: Double
    let shadowFraction: Double
    let nearWhiteFraction: Double
    let clippedChannelFraction: Double
    let neutralCandidateFraction: Double
    let neutralRedBlueBias: Double?

    var contrastSpan: Double { luminanceP90 - luminanceP10 }
}
