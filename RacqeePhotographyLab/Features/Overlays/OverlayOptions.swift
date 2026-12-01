import SwiftUI
import UIKit

struct OverlayOptions: View {
    @Binding var configuration: OverlayConfiguration
    @Binding var activity: TennisActivityData
    let reset: () -> Void

    var body: some View {
        let template = configuration.template
        if template.category == .stats {
            Section("Edit Stats · Demo data") {
                demoNumber("Forehand detections", value: $activity.detectedForehands)
                demoNumber("Backhand detections", value: $activity.detectedBackhands)
                demoNumber("Average heart rate (BPM)", value: $activity.averageBPM)
                demoNumber("Duration (minutes)", value: $activity.durationMinutes)
                if template != .courtMap { demoNumber("Calories (kcal)", value: $activity.calories) }
                TextField("Session date (optional)", text: limited($activity.sessionDate, count: 28))
                Button("Fill demo values") {
                    let court = activity.court
                    let date = activity.sessionDate
                    activity = .sample
                    activity.court = court
                    activity.sessionDate = date
                }
                Button("Clear demo values") {
                    activity.detectedForehands = nil
                    activity.detectedBackhands = nil
                    activity.averageBPM = nil
                    activity.durationMinutes = nil
                    activity.calories = nil
                }
            }

            Section("Position and Scale") {
                Button("Reset Position and Scale") { configuration.placement = OverlayPlacement(template: template) }
                Text("Drag the selected group to move it. Pinch to resize it.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        } else if template != .none {
            Section("Typography") {
                TextField("Title", text: limited($configuration.typography.title, count: 80))
                TextField("Subtitle", text: limited($configuration.typography.subtitle, count: 80))
                TextField("Date (optional)", text: limited($configuration.typography.date, count: 28))
                TextField("Location (optional)", text: limited($configuration.typography.location, count: 48))
                Picker("Font", selection: $configuration.typography.font) {
                    ForEach(OverlayFont.allCases) { font in
                        Text(font.rawValue).font(.custom(font.postScriptName, size: 17)).tag(font)
                    }
                }
                LabeledContent("Title size", value: configuration.typography.titleSize.formatted(.percent))
                Slider(value: $configuration.typography.titleSize, in: 0.65...1.25, step: 0.05) { Text("Title size") }
                LabeledContent("Subtitle size", value: configuration.typography.subtitleSize.formatted(.percent))
                Slider(value: $configuration.typography.subtitleSize, in: 0.65...1.25, step: 0.05) { Text("Subtitle size") }
                Button("Reset Typography", action: reset)
            }
        }

        if template != .none {
            Section("Appearance") {
                Picker("Text color", selection: paletteChoice) {
                    ForEach(colors, id: \.name) { item in Text(item.name).tag(item.name) }
                    if template.category != .stats { Text("Custom").tag("Custom") }
                }
                if template.category != .stats {
                    ColorPicker("Custom color", selection: customColor, supportsOpacity: false)
                }
                Toggle("Text shadow", isOn: $configuration.shadow)
                Toggle("Show Branding", isOn: $configuration.showBrand)
                if template.category == .stats { Button("Reset Overlay", action: reset) }
            }
        }
    }

    private var colors: [(name: String, ink: OverlayInk)] {
        let base: [(String, OverlayInk)] = [("White", .white), ("Black", .black)]
        return configuration.template.category == .stats ? base
            : base + [("Warm Ivory", .ivory), ("Tennis Yellow", .yellow), ("Deep Green", .green)]
    }

    private var paletteChoice: Binding<String> {
        Binding(get: { colors.first { $0.ink == configuration.ink }?.name ?? "Custom" }, set: { name in
            if let ink = colors.first(where: { $0.name == name })?.ink { configuration.ink = ink }
        })
    }

    private var customColor: Binding<Color> {
        Binding(get: { Color(cgColor: configuration.ink.cgColor) }, set: { color in
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            var alpha: CGFloat = 1
            let uiColor = UIColor(color)
            if uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha) {
                configuration.ink = OverlayInk(red: min(1, max(0, red)), green: min(1, max(0, green)), blue: min(1, max(0, blue)))
            }
        })
    }

    private func limited(_ field: Binding<String>, count: Int) -> Binding<String> {
        Binding(get: { field.wrappedValue }, set: { field.wrappedValue = String($0.prefix(count)) })
    }

    private func demoNumber(_ label: String, value: Binding<Int?>) -> some View {
        LabeledContent(label) {
            TextField(label, text: Binding(
                get: { value.wrappedValue.map { String($0) } ?? "" },
                set: { value.wrappedValue = Int($0.filter { $0.isASCII && $0.isNumber }.prefix(4)) }
            ), prompt: Text("Optional"))
            .keyboardType(.numberPad)
            .multilineTextAlignment(.trailing)
        }
    }
}
