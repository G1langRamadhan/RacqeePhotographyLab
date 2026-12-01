import SwiftUI
import UIKit

struct ExportPreviewView: View {
    private enum Subject {
        case photo(RenderRequest)
        case studio(StudioPreview, StudioRenderer)
        case overlay(OverlayPreview, OverlayRenderer)
    }

    private let subject: Subject

    init(request: RenderRequest) { subject = .photo(request) }
    init(studio: StudioPreview, renderer: StudioRenderer) { subject = .studio(studio, renderer) }
    init(overlay: OverlayPreview, renderer: OverlayRenderer) { subject = .overlay(overlay, renderer) }

    @State private var overlayMode = OverlayExportMode.photo
    @State private var configuration = ExportConfiguration()
    @State private var result: ExportResult?
    @State private var generation: Task<Void, Never>?
    @State private var isSaving = false
    @State private var isSharing = false
    @State private var isSavingToFiles = false
    @State private var confirmSkippedEffect = false
    @State private var message: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Output") {
                    if case .overlay(let preview, _) = subject, preview.request.configuration.template != .none {
                        Picker("Export mode", selection: $overlayMode) {
                            ForEach(OverlayExportMode.allCases) { mode in Text(mode.rawValue).tag(mode) }
                        }
                        .disabled(generation != nil || isSaving)
                    }
                    if overlayMode == .transparent {
                        LabeledContent("Format", value: "PNG with alpha")
                    } else {
                        Picker("Format", selection: $configuration.format) {
                            ForEach(ExportFormat.allCases) { format in Text(format.rawValue).tag(format) }
                        }
                        .disabled(generation != nil || isSaving)
                    }
                    switch subject {
                    case .photo(let request): photoSettings(request)
                    case .studio(let studio, _):
                        let configuration = studio.request.configuration
                        let size = configuration.canvas.size
                        LabeledContent("Template", value: configuration.template.title)
                        LabeledContent("Resolution", value: "\(Int(size.width)) × \(Int(size.height))")
                        if !(configuration.activity?.fields.isEmpty ?? true) {
                            Text("Includes labeled demo activity data.").foregroundStyle(.secondary)
                        }
                    case .overlay(let preview, _):
                        let settings = preview.request.configuration
                        let size = preview.outputSize
                        LabeledContent("Template", value: settings.template.title)
                        LabeledContent("Resolution", value: "\(Int(size.width)) × \(Int(size.height))")
                        if settings.template.category == .depth, overlayMode == .transparent {
                            Text("The cutouts match this photograph and crop. Use this PNG over the same framing.")
                                .foregroundStyle(.secondary)
                        }
                        if preview.request.activity.showsDemoStatistics(in: settings.template) {
                            Text("Includes labeled demo activity data.").foregroundStyle(.secondary)
                        }
                    }
                    if generation != nil {
                        ProgressView("Rendering full-resolution export…")
                    } else if result == nil {
                        Button("Prepare export") {
                            if overlayMode == .photo && skippedEffectMessage != nil {
                                confirmSkippedEffect = true
                            } else {
                                prepare()
                            }
                        }
                    }
                }

                if case .photo(let request) = subject,
                   let enhancement = result?.enhancement ?? request.frozenEnhancement,
                   enhancement.configuration.isEnabled {
                    Section("Auto Enhance") {
                        EnhancementDiagnosticsView(result: enhancement)
                        if result == nil, enhancement.status == .failed {
                            Text("The export still uses your other edits.").foregroundStyle(.secondary)
                        }
                    }
                }

                if let result {
                    Section("Export preview") {
                        PhotoPreviewView(image: result.preview, label: "Encoded export")
                            .background {
                                if overlayMode == .transparent {
                                    LinearGradient(colors: [.gray.opacity(0.35), .gray.opacity(0.78)],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                                }
                            }
                        if overlayMode == .transparent {
                            Text("The preview background indicates transparent pixels.").font(.footnote)
                        }
                        ForEach(result.warnings.indices, id: \.self) { index in
                            Text(result.warnings[index]).foregroundStyle(.secondary)
                        }
                    }
                    Section {
                        if isSaving {
                            ProgressView("Saving to Photos…")
                        } else {
                            Button("Save to Photos") { save(result) }
                            if case .overlay = subject {
                                Button("Save to Files") { isSavingToFiles = true }
                            }
                            Button("Share…") { isSharing = true }
                        }
                    }
                }
            }
            .navigationTitle("Export")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }.disabled(isSaving)
                }
            }
        }
        .confirmationDialog("Export without this effect?", isPresented: $confirmSkippedEffect, titleVisibility: .visible) {
            Button("Prepare without effect", action: prepare)
        } message: {
            Text(skippedEffectMessage ?? "")
        }
        .interactiveDismissDisabled(isSaving)
        .onDisappear { generation?.cancel() }
        .onChange(of: configuration.format) { _, _ in result = nil }
        .onChange(of: overlayMode) { _, _ in result = nil }
        .sheet(isPresented: $isSharing) {
            if let result {
                ExportShareSheet(file: result.file) { completed, error in
                    isSharing = false
                    if let error { message = "Sharing failed. \(error)" }
                    if completed { dismiss() }
                }
            }
        }
        .sheet(isPresented: $isSavingToFiles) {
            if let result {
                ExportFilesPicker(file: result.file) { saved in
                    isSavingToFiles = false
                    if saved { message = "Saved to Files." }
                }
            }
        }
        .alert("Export", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK", role: .cancel) { message = nil }
        } message: {
            Text(message ?? "")
        }
    }

    @ViewBuilder
    private func photoSettings(_ request: RenderRequest) -> some View {
        let size = request.asset.displayDimensions
        let creative = request.frozenCreative
        LabeledContent("Resolution", value: "\(creative?.crop?.width ?? size.width) × \(creative?.crop?.height ?? size.height)")
        if creative?.crop != nil {
            LabeledContent("Composition", value: request.edit.creative.framing.rawValue + " · " + request.edit.creative.ratio.title)
        }
        if let warning = creative?.compositionWarning {
            Text(warning).foregroundStyle(.secondary)
        }
        if creative?.effectStatus == .applied {
            LabeledContent("Effect", value: request.edit.creative.effect.effect.title)
            if let protection = creative?.protection {
                LabeledContent("Subject protection", value: protection.title)
            }
        }
        if let warning = creative?.effectWarning {
            Text(warning).foregroundStyle(.secondary)
        }
        let look = request.edit.look
        LabeledContent("Signature Look", value: look.lookID.title)
        if look.lookID != .original {
            LabeledContent("Look intensity", value: look.intensity.formatted(.percent.precision(.fractionLength(0))))
        }
        DisclosureGroup("Adjustments") {
            let values = request.edit.adjustments
            if values.isNeutral { Text("All adjustments are neutral").foregroundStyle(.secondary) }
            ForEach(AdjustmentParameter.allCases, id: \.self) { parameter in
                if values[parameter] != parameter.neutral {
                    LabeledContent(parameter.title, value: parameter.formattedValue(values[parameter]))
                }
            }
        }
    }

    private var skippedEffectMessage: String? {
        switch subject {
        case .photo(let request):
            return request.frozenCreative?.effectStatus == .skipped ? request.frozenCreative?.effectWarning : nil
        case .overlay(let preview, _):
            return preview.creative.effectStatus == .skipped ? preview.creative.effectWarning : nil
        case .studio(let preview, _):
            guard preview.skippedEffects else { return nil }
            return preview.photos.compactMap { photo in
                photo.creative.effectStatus == .skipped ? photo.creative.effectWarning : nil
            }.joined(separator: "\n")
        }
    }

    private func prepare() {
        guard generation == nil else { return }
        let mode = overlayMode
        let settings = mode == .transparent ? ExportConfiguration(format: .png) : configuration
        generation = Task {
            defer { generation = nil }
            do {
                let output: ExportResult
                switch subject {
                case .photo(let request):
                    output = try await PhotoExportService.shared.prepare(request, configuration: settings)
                case .studio(let preview, let renderer):
                    output = try await PhotoExportService.shared.prepareStudio(preview, renderer: renderer, configuration: settings)
                case .overlay(let preview, let renderer):
                    output = try await PhotoExportService.shared.prepareOverlay(preview, renderer: renderer, mode: mode, configuration: settings)
                }
                try Task.checkCancellation()
                result = output
            } catch is CancellationError {
                return
            } catch {
                message = "Couldn’t prepare export. \(error.localizedDescription)"
            }
        }
    }

    private func save(_ result: ExportResult) {
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                try await PhotoExportService.shared.saveToPhotos(result.file)
                message = "Saved to Photos."
            } catch {
                message = "Couldn’t save to Photos. \(error.localizedDescription)"
            }
        }
    }
}

private struct ExportShareSheet: UIViewControllerRepresentable {
    let file: TemporaryExport
    let completion: @MainActor (Bool, String?) -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [file.url], applicationActivities: nil)
        controller.completionWithItemsHandler = { [file, completion] _, completed, _, error in
            let message = error?.localizedDescription
            Task { @MainActor in
                completion(completed, message)
                withExtendedLifetime(file) {}
            }
        }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}


private struct ExportFilesPicker: UIViewControllerRepresentable {
    let file: TemporaryExport
    let completion: (Bool) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(file: file, completion: completion) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forExporting: [file.url], asCopy: true)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        private let file: TemporaryExport
        private let completion: (Bool) -> Void

        init(file: TemporaryExport, completion: @escaping (Bool) -> Void) {
            self.file = file
            self.completion = completion
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            withExtendedLifetime(file) { completion(!urls.isEmpty) }
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { completion(false) }
    }
}
