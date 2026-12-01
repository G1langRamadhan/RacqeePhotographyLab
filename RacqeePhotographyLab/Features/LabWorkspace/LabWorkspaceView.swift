import SwiftUI

struct LabWorkspaceView: View {
    let library: PhotoLibraryViewModel
    @State private var showingStudio = false
    @State private var model: LabWorkspaceViewModel
    @State private var export: RenderRequest?
    @State private var thumbnailRetry = 0

    init(asset: PhotoAsset, source: URL, library: PhotoLibraryViewModel) {
        self.library = library
        _model = State(initialValue: LabWorkspaceViewModel(asset: asset, source: source,
                                                          initialEdit: library.studioEdit(for: asset)))
    }

    var body: some View {
        let request = model.request
        GeometryReader { geometry in
            let isLandscape = geometry.size.width > geometry.size.height && geometry.size.width >= 620
            if isLandscape {
                HStack(spacing: 0) {
                    preview(maxHeight: max(100, geometry.size.height - 110))
                        .frame(width: geometry.size.width * 0.45)
                    controls
                }
            } else {
                VStack(spacing: 0) {
                    preview(maxHeight: max(100, min(250, geometry.size.height * 0.35)))
                    controls
                }
            }
        }
        .navigationTitle("Lab Workspace")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Create") {
                library.rememberStudioEdit(model.edit)
                showingStudio = true
            }
            Button("Export") {
                export = model.exportRequest()
            }
            .disabled(!model.canExport)
        }
        .onChange(of: model.edit) { _, edit in library.rememberStudioEdit(edit) }
        .sheet(isPresented: $showingStudio) { CreativeStudioView(library: library, photo: model.asset) }
        .task(id: request.id) { await model.render(request) }
        .sheet(isPresented: Binding(get: { export != nil }, set: { if !$0 { export = nil } })) {
            if let export {
                ExportPreviewView(request: export)
            }
        }
    }

    private func preview(maxHeight: CGFloat) -> some View {
        VStack(spacing: 6) {
            if let result = model.result, let original = result.original {
                ComparisonView(original: original, processed: result.image, maxHeight: maxHeight)
            }

            if let error = model.renderError {
                Label(error, systemImage: "exclamationmark.triangle")
                Button("Retry preview") { model.retryPreview() }
            } else if model.isRendering {
                ProgressView(model.result == nil ? "Rendering preview…" : "Updating preview…")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private var controls: some View {
        List {
            CreativeControls(model: model)
            signatureLooks
            enhancementControls
            section("Light", parameters: [.exposure, .brightness, .contrast, .highlights, .shadows])
            section("Color", parameters: [.saturation, .vibrance, .temperatureShift, .tintShift])
            section("Detail", parameters: [.sharpness, .vignette])

            Button("Reset All Adjustments") { model.resetAll() }
                .disabled(model.edit.adjustments.isNeutral)

            Section("Resolution") {
                let source = model.asset.displayDimensions
                LabeledContent("Source", value: "\(source.width) × \(source.height)")
                if let result = model.result {
                    LabeledContent("Preview", value: "\(result.image.width) × \(result.image.height)")
                    ForEach(result.warnings.filter { !result.enhancement.warnings.contains($0) }, id: \.self) {
                        Text($0).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var signatureLooks: some View {
        Section("Signature Looks · Experimental") {
            SignatureLookPicker(selection: model.edit.look.lookID, thumbnails: model.lookThumbnails) { look in
                model.selectLook(look)
            }
            .task(id: thumbnailRetry, priority: .utility) { await model.loadLookThumbnails() }

            if model.lookThumbnailsNeedRetry {
                Button("Retry missing thumbnails") { thumbnailRetry += 1 }
            }

            VStack(spacing: 5) {
                let value = model.edit.look.intensity.formatted(.percent.precision(.fractionLength(0)))
                LabeledContent("Intensity", value: value)
                    .monospacedDigit()
                Slider(value: Binding(
                    get: { model.edit.look.intensity },
                    set: { intensity in model.setLookIntensity(intensity) }
                ), in: 0...1, step: 0.01, onEditingChanged: { editing in model.setDragging(editing) }) {
                    Text("Look intensity")
                }
                .accessibilityValue(value)
            }
            .disabled(model.edit.look.lookID == .original)
        }
    }

    private var enhancementControls: some View {
        Section {
            Toggle("Auto Enhance", isOn: Binding(
                get: { model.edit.enhancement.isEnabled },
                set: { enabled in model.setEnhancementEnabled(enabled) }
            ))
            if model.edit.enhancement.isEnabled {
                Picker("Algorithm", selection: Binding(
                    get: { model.edit.enhancement.algorithm },
                    set: { algorithm in model.setEnhancementAlgorithm(algorithm) }
                )) {
                    ForEach(EnhancementAlgorithm.allCases, id: \.self) { algorithm in
                        Text(algorithm.title).tag(algorithm)
                    }
                }

                if let result = model.result, model.canExport {
                    EnhancementDiagnosticsView(result: result.enhancement)
                    ForEach(result.enhancement.warnings.indices, id: \.self) { index in
                        Text(result.enhancement.warnings[index]).foregroundStyle(.secondary)
                    }
                    if result.enhancement.status == .failed {
                        Button("Retry Auto Enhance") { model.retryPreview() }
                    }
                } else if model.isRendering {
                    ProgressView("Preparing enhancement…")
                } else if model.renderError != nil {
                    LabeledContent("Status", value: "Preview unavailable")
                }
            }
        }
    }

    private func section(_ title: String, parameters: [AdjustmentParameter]) -> some View {
        Section(title) {
            ForEach(parameters, id: \.self) { parameter in
                AdjustmentSlider(parameter: parameter, value: Binding(
                    get: { model.edit.adjustments[parameter] },
                    set: { value in model.setValue(value, for: parameter) }
                ), onEditingChanged: { editing in model.setDragging(editing) },
                   reset: { model.reset(parameter) })
            }
        }
    }
}

private struct AdjustmentSlider: View {
    let parameter: AdjustmentParameter
    @Binding var value: Double
    let onEditingChanged: (Bool) -> Void
    let reset: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                LabeledContent(parameter.title, value: parameter.formattedValue(value))
                    .monospacedDigit()
                Button("Reset", action: reset)
                    .buttonStyle(.borderless)
                    .disabled(value == parameter.neutral)
                    .accessibilityLabel("Reset \(parameter.title)")
            }
            Slider(value: $value, in: parameter.range, step: step, onEditingChanged: onEditingChanged) {
                Text(parameter.title)
            }
            .accessibilityValue(parameter.formattedValue(value))
        }
    }

    private var step: Double {
        switch parameter {
        case .temperatureShift: 10
        case .tintShift: 1
        default: 0.01
        }
    }
}

extension AdjustmentParameter {
    func formattedValue(_ value: Double) -> String {
        switch self {
        case .exposure: String(format: "%+.2f EV", value)
        case .temperatureShift: String(format: "%+.0f K", value)
        case .tintShift: String(format: "%+.0f", value)
        default: value.formatted(.number.precision(.fractionLength(2)))
        }
    }
}

private struct ComparisonView: View {
    private enum Mode: String, CaseIterable { case original = "Original", processed = "Processed", sideBySide = "Side by side" }

    let original: CGImage
    let processed: CGImage
    let maxHeight: CGFloat
    @State private var mode = Mode.processed
    @GestureState private var showingOriginal = false

    var body: some View {
        Picker("Comparison", selection: $mode) {
            ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)

        if mode == .sideBySide {
            HStack(spacing: 8) {
                VStack {
                    PhotoPreviewView(image: original, label: "Original", maxHeight: maxHeight)
                    Text("Original").font(.caption)
                }
                VStack {
                    PhotoPreviewView(image: processed, label: "Processed", maxHeight: maxHeight)
                    Text("Processed").font(.caption)
                }
            }
        } else {
            let useOriginal = mode == .original || showingOriginal
            PhotoPreviewView(image: useOriginal ? original : processed, label: useOriginal ? "Original" : "Processed",
                             maxHeight: maxHeight)
            if mode == .processed {
                Text("Hold to view original")
                    .font(.subheadline)
                    .frame(minHeight: 44)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0).updating($showingOriginal) { _, value, _ in value = true })
                    .accessibilityHidden(true)
            }
        }
    }
}

struct PhotoPreviewView: View {
    let image: CGImage
    let label: String
    var maxHeight: CGFloat = 430

    var body: some View {
        Color.clear
            .aspectRatio(CGFloat(image.width) / CGFloat(image.height), contentMode: .fit)
            .frame(maxWidth: .infinity, maxHeight: maxHeight)
            .overlay {
                Image(image, scale: 1, orientation: .up, label: Text(label))
                    .resizable()
                    .scaledToFit()
            }
    }
}
