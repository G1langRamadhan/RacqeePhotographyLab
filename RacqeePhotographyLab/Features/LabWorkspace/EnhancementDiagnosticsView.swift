import SwiftUI

struct EnhancementDiagnosticsView: View {
    let result: EnhancementResult

    var body: some View {
        LabeledContent("Status", value: status)
        if result.configuration.isEnabled {
            DisclosureGroup("Enhancement details") {
                LabeledContent("Algorithm", value: result.configuration.algorithm.title)
                LabeledContent("Version", value: result.configuration.algorithmVersion.formatted())
                if let analysis = result.analysis {
                    LabeledContent("Analysis sample", value: "\(analysis.width) × \(analysis.height)")
                    LabeledContent("Median luminance", value: percent(analysis.luminanceP50))
                    LabeledContent("Shadow pixels", value: percent(analysis.shadowFraction))
                    LabeledContent("Near-white pixels", value: percent(analysis.nearWhiteFraction))
                    LabeledContent("Pixels with clipped channels", value: percent(analysis.clippedChannelFraction))
                    LabeledContent("Contrast span", value: percent(analysis.contrastSpan))
                    LabeledContent("Neutral color bias", value: analysis.neutralRedBlueBias.map(percent) ?? "Low confidence")
                }
                if let adjustments = result.resolvedAdjustments {
                    ForEach(AdjustmentParameter.allCases, id: \.self) { parameter in
                        if adjustments[parameter] != parameter.neutral {
                            LabeledContent(parameter.title, value: adjustmentValue(adjustments[parameter], for: parameter))
                        }
                    }
                }
                ForEach(result.nativeFilters.indices, id: \.self) { index in
                    let filter = result.nativeFilters[index]
                    Text(filter.name).font(.subheadline.weight(.semibold))
                    ForEach(filter.parameters.keys.sorted(), id: \.self) { key in
                        if let parameter = filter.parameters[key] {
                            LabeledContent(key, value: nativeValue(parameter))
                                .font(.caption)
                        }
                    }
                }
            }
        }
    }

    private var status: String {
        switch result.status {
        case .disabled: "Off"
        case .applied: "Applied"
        case .noChange: "No change recommended"
        case .failed: "Failed · other edits preserved"
        }
    }

    private func percent(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(1)))
    }

    private func adjustmentValue(_ value: Double, for parameter: AdjustmentParameter) -> String {
        switch parameter {
        case .exposure, .temperatureShift, .tintShift: parameter.formattedValue(value)
        default: value.formatted(.number.precision(.fractionLength(3)))
        }
    }

    private func nativeValue(_ parameter: NativeEnhancementFilter.Parameter) -> String {
        let precision = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0...4))
        switch parameter {
        case .scalar(let value): return value.formatted(precision)
        case .vector(let values): return values.map { $0.formatted(precision) }.joined(separator: ", ")
        }
    }
}
