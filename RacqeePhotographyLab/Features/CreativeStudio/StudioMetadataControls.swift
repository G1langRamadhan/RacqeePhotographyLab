import SwiftUI

struct StudioCaptionControls: View {
    @Binding var caption: StudioCaption

    var body: some View {
        Section("Editorial details") {
            TextField("Session title", text: limited($caption.title))
            TextField("Court location", text: limited($caption.court))
            Toggle("Include session date", isOn: Binding(
                get: { caption.date != nil },
                set: { enabled in caption.date = enabled ? Date() : nil }
            ))
            if caption.date != nil {
                DatePicker("Session date", selection: Binding(get: { caption.date ?? Date() },
                                                             set: { date in caption.date = date }),
                           displayedComponents: .date)
            }
            Toggle("Racqee branding", isOn: $caption.showBrand)
        }
    }

    private func limited(_ value: Binding<String>) -> Binding<String> {
        Binding(get: { value.wrappedValue }, set: { value.wrappedValue = String($0.prefix(80)) })
    }
}

struct StudioActivityControls: View {
    @Binding var isEnabled: Bool
    @Binding var activity: DemoTennisActivity

    var body: some View {
        Section {
            Toggle("Include activity", isOn: $isEnabled)
            if isEnabled {
                input("Duration (minutes)", value: $activity.durationMinutes, limit: 999)
                input("Moments captured", value: $activity.capturedMoments, limit: 9_999)
                input("Detected forehands", value: $activity.detectedForehands, limit: 9_999)
                input("Detected backhands", value: $activity.detectedBackhands, limit: 9_999)
                Button("Fill demo values") { activity = .sample }
                if !activity.fields.isEmpty {
                    Button("Clear demo values") { activity = DemoTennisActivity() }
                }
            }
        } header: {
            Text("Activity · Demo data")
        } footer: {
            if isEnabled {
                Text("Blank fields stay hidden. Exports label these sample values as demo data.")
            }
        }
    }

    private func input(_ label: String, value: Binding<Int?>, limit: Int) -> some View {
        LabeledContent(label) {
            TextField(label, text: Binding(
                get: { value.wrappedValue.map { String($0) } ?? "" },
                set: { value.wrappedValue = Int($0.filter(\.isASCII).filter(\.isNumber).prefix(4)).map { min($0, limit) } }
            ), prompt: Text("Optional"))
            .keyboardType(.numberPad)
            .multilineTextAlignment(.trailing)
        }
    }
}
