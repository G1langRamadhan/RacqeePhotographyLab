import SwiftUI

struct CreativeControls: View {
    let model: LabWorkspaceViewModel

    var body: some View {
        composition

        Section("Effects") {
            let effect = model.edit.creative.effect
            Picker("Effect", selection: Binding(
                get: { model.edit.creative.effect.effect },
                set: { option in model.selectEffect(option) }
            )) {
                ForEach(CreativeEffect.allCases, id: \.self) { option in Text(option.title).tag(option) }
            }

            if effect.effect != .none {
                let intensity = effect.intensity.formatted(.percent.precision(.fractionLength(0)))
                LabeledContent("Intensity", value: intensity)
                Slider(value: Binding(
                    get: { model.edit.creative.effect.intensity },
                    set: { value in model.setEffectIntensity(value) }
                ), in: 0...1, step: 0.01, onEditingChanged: { editing in model.setDragging(editing) }) {
                    Text("Effect intensity")
                }
                .accessibilityValue(intensity)

                if effect.effect == .speedBlur || effect.effect == .motionTrail {
                    let direction = "\(Int(effect.directionDegrees.rounded()))°"
                    LabeledContent("Direction", value: direction)
                    Slider(value: Binding(
                        get: { model.edit.creative.effect.directionDegrees },
                        set: { angle in model.setEffectDirection(angle) }
                    ), in: -180...180, step: 5, onEditingChanged: { editing in model.setDragging(editing) }) {
                        Text("Effect direction")
                    }
                    .accessibilityValue(direction)
                }

                if effect.effect == .depthBlur {
                    Text("Simulated background blur using person segmentation.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if model.canExport, let creative = model.result?.creative {
                    if let protection = creative.protection, creative.effectStatus == .applied {
                        LabeledContent("Subject protection", value: protection.title)
                    }
                    if let warning = creative.effectWarning {
                        Text(warning).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
        }

        if model.canExport, let diagnostics = model.result?.subjectDiagnostics {
            Section {
                DisclosureGroup("Subject mask diagnostics") {
                    Text(diagnostics.detection)
                    if let player = diagnostics.selectedPlayer {
                        LabeledContent("Selected player", value: "\(player.width) × \(player.height) at \(player.x), \(player.y)")
                    }
                    if let coverage = diagnostics.coverage {
                        LabeledContent("Mask coverage", value: coverage.formatted(.percent.precision(.fractionLength(1))))
                    }
                    if let image = diagnostics.maskPreview {
                        PhotoPreviewView(image: image, label: diagnostics.maskSource ?? "Subject mask", maxHeight: 180)
                        Text(diagnostics.maskSource ?? "Subject mask").font(.caption)
                    }
                    ForEach(diagnostics.rejections.indices, id: \.self) { index in
                        Text(diagnostics.rejections[index]).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var composition: some View {
        Section("Composition") {
            Picker("Framing", selection: Binding(
                get: { model.edit.creative.framing },
                set: { framing in model.setFraming(framing) }
            )) {
                ForEach(FramingStyle.allCases, id: \.self) { framing in Text(framing.rawValue).tag(framing) }
            }

            if model.edit.creative.framing != .original {
                Picker("Aspect ratio", selection: Binding(
                    get: { model.edit.creative.ratio },
                    set: { ratio in model.setComposition(ratio) }
                )) {
                    ForEach(CompositionRatio.allCases, id: \.self) { ratio in Text(ratio.title).tag(ratio) }
                }

                if model.canExport, let creative = model.result?.creative {
                    let source = model.asset.displayDimensions
                    LabeledContent("Output resolution",
                                   value: "\(creative.crop?.width ?? source.width) × \(creative.crop?.height ?? source.height)")
                    if let warning = creative.compositionWarning {
                        Text(warning).font(.footnote).foregroundStyle(.secondary)
                    }
                }

                if model.result?.creative.crop != nil {
                    DisclosureGroup("Reposition crop") {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Horizontal").font(.caption)
                            Slider(value: Binding(
                                get: { model.edit.creative.horizontalPosition },
                                set: { position in model.setCropPosition(horizontal: position) }
                            ), in: -1...1, step: 0.05, onEditingChanged: { editing in model.setDragging(editing) }) {
                                Text("Horizontal position")
                            }
                            Text("Vertical").font(.caption)
                            Slider(value: Binding(
                                get: { model.edit.creative.verticalPosition },
                                set: { position in model.setCropPosition(vertical: position) }
                            ), in: -1...1, step: 0.05, onEditingChanged: { editing in model.setDragging(editing) }) {
                                Text("Vertical position")
                            }
                        }
                    }
                }
                Button("Original / No Crop") { model.setFraming(.original) }
            }
        }
    }
}
