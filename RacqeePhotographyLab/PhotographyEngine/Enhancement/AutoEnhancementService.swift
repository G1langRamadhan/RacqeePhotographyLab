import CoreImage
import Foundation

struct AutoEnhancementService {
    // Apple can suggest filters outside this tonal and color subset, including face balance.
    private static let nativeAllowlist: Set<String> = [
        "CIHighlightShadowAdjust", "CIToneCurve", "CIVibrance"
    ]

    private struct CacheKey: Hashable {
        let checksum: String
        let algorithm: EnhancementAlgorithm
        let version: Int
    }

    // Cache recipes only, with a bounded count. Native filter instances never leave a render.
    private var cache: [CacheKey: EnhancementResult] = [:]

    mutating func resolve(_ configuration: EnhancementConfiguration, source: CIImage, checksum: String,
                          context: CIContext, sRGB: CGColorSpace) throws -> EnhancementResult {
        guard configuration.isEnabled else { return EnhancementResult(configuration: configuration, status: .disabled) }
        guard configuration.algorithmVersion == configuration.algorithm.version else { throw EnhancementError.version }
        let key = CacheKey(checksum: checksum, algorithm: configuration.algorithm, version: configuration.algorithmVersion)
        if let result = cache[key] { return result }

        let result: EnhancementResult
        switch configuration.algorithm {
        case .appleNative:
            result = Self.resolveNative(configuration, source: source)
        case .racqeeControlled:
            let statistics = try ImageStatisticsAnalyzer.analyze(source, context: context, sRGB: sRGB)
            let adjustments = Self.controlledAdjustments(for: statistics)
            result = EnhancementResult(configuration: configuration, status: adjustments.isNeutral ? .noChange : .applied,
                                       resolvedAdjustments: adjustments, analysis: statistics)
        }

        try Task.checkCancellation()
        if cache.count >= 16 { cache.removeAll(keepingCapacity: true) }
        cache[key] = result
        return result
    }

    static func apply(_ result: EnhancementResult, to source: CIImage) throws -> CIImage {
        guard result.status == .applied else { return source }
        switch result.configuration.algorithm {
        case .racqeeControlled:
            guard let adjustments = result.resolvedAdjustments else { throw EnhancementError.recipe }
            return try AdjustmentProcessor.apply(adjustments, to: source)
        case .appleNative:
            var image = source
            for recipe in result.nativeFilters {
                try Task.checkCancellation()
                guard nativeAllowlist.contains(recipe.name), let filter = CIFilter(name: recipe.name),
                      filter.inputKeys.contains(kCIInputImageKey) else { throw EnhancementError.recipe }
                filter.setDefaults()
                for (key, parameter) in recipe.parameters {
                    guard key != kCIInputImageKey, filter.inputKeys.contains(key) else { throw EnhancementError.recipe }
                    filter.setValue(try parameter.filterInput(), forKey: key)
                }
                filter.setValue(image, forKey: kCIInputImageKey)
                guard let output = filter.outputImage, output.extent == source.extent else {
                    throw EnhancementError.nativeFilter(recipe.name)
                }
                image = output
            }
            return image
        }
    }

    private static func resolveNative(_ configuration: EnhancementConfiguration, source: CIImage) -> EnhancementResult {
        let filters = source.autoAdjustmentFilters(options: [
            .enhance: true, .crop: false, .level: false, .redEye: false,
            .features: [CIFeature](),
            CIImageAutoAdjustmentOption(rawValue: CIDetectorImageOrientation): 1
        ])
        var result = EnhancementResult(configuration: configuration, status: .noChange,
                                       nativeOSVersion: ProcessInfo.processInfo.operatingSystemVersionString)
        for filter in filters {
            guard nativeAllowlist.contains(filter.name), let parameters = nativeParameters(for: filter) else {
                result.warnings.append("Skipped Apple filter \(filter.name).")
                continue
            }
            result.nativeFilters.append(NativeEnhancementFilter(name: filter.name, parameters: parameters))
        }
        if !result.nativeFilters.isEmpty { result.status = .applied }
        return result
    }

    private static func nativeParameters(for filter: CIFilter) -> [String: NativeEnhancementFilter.Parameter]? {
        var parameters: [String: NativeEnhancementFilter.Parameter] = [:]
        for key in filter.inputKeys where key != kCIInputImageKey {
            guard let input = filter.value(forKey: key) else { continue }
            switch input {
            case let number as NSNumber where number.doubleValue.isFinite:
                parameters[key] = .scalar(number.doubleValue)
            case let vector as CIVector where (1...4).contains(vector.count):
                let components = (0..<vector.count).map { Double(vector.value(at: $0)) }
                guard components.allSatisfy(\.isFinite) else { return nil }
                parameters[key] = .vector(components)
            default:
                return nil
            }
        }
        return parameters
    }

    private static func controlledAdjustments(for analysis: EnhancementStatistics) -> AdjustmentConfiguration {
        var adjustments = AdjustmentConfiguration()
        var exposure = min(0.30, max(-0.30, 0.32 * log2(0.18 / max(0.015, analysis.luminanceP50))))
        if exposure > 0 {
            let headroom = max(0, log2(0.96 / max(0.01, analysis.luminanceP99)))
            exposure = min(exposure, headroom)
            if analysis.nearWhiteFraction >= 0.005 || analysis.clippedChannelFraction >= 0.025 {
                exposure = min(exposure, 0.10)
            }
        }
        if abs(exposure) >= 0.04 { adjustments[.exposure] = exposure }

        if analysis.luminanceP10 < 0.06 {
            adjustments[.shadows] = min(0.24, max(0, (analysis.shadowFraction - 0.12) * 0.85))
        }
        adjustments[.highlights] = -min(0.24, max(0, (analysis.luminanceP90 - 0.67) * 0.65
                                                       + analysis.nearWhiteFraction * 0.70))

        if analysis.luminanceP10 >= 0.015 && analysis.luminanceP99 <= 0.87 && analysis.clippedChannelFraction < 0.025 {
            adjustments[.contrast] = 1 + min(0.06, max(0, (0.34 - analysis.contrastSpan) * 0.25))
        }
        if let bias = analysis.neutralRedBlueBias {
            adjustments[.temperatureShift] = min(180, max(-180, -3000 * bias))
        }
        return adjustments
    }
}

private extension NativeEnhancementFilter.Parameter {
    func filterInput() throws -> Any {
        switch self {
        case .scalar(let value):
            guard value.isFinite else { throw EnhancementError.recipe }
            return NSNumber(value: value)
        case .vector(let components):
            guard (1...4).contains(components.count), components.allSatisfy(\.isFinite) else {
                throw EnhancementError.recipe
            }
            let values = components.map { CGFloat($0) }
            return try values.withUnsafeBufferPointer { buffer in
                guard let base = buffer.baseAddress else { throw EnhancementError.recipe }
                return CIVector(values: base, count: buffer.count)
            }
        }
    }
}

enum EnhancementError: LocalizedError {
    case analysis, insufficientSamples, version, recipe, nativeFilter(String)

    var errorDescription: String? {
        switch self {
        case .analysis: "The source statistics could not be read."
        case .insufficientSamples: "Too few opaque pixels were available for a reliable correction."
        case .version: "The saved Auto Enhance algorithm version is unavailable."
        case .recipe: "The saved enhancement settings could not be applied."
        case .nativeFilter(let name): "Apple filter \(name) could not render within the original frame."
        }
    }
}
