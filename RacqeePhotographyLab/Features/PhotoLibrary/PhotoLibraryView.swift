import PhotosUI
import SwiftUI

struct PhotoLibraryView: View {
    @State private var model = PhotoLibraryViewModel()
    @State private var path: [PhotoAsset] = []
    @State private var selection: PhotosPickerItem?
    @State private var showingStudio = false

    var body: some View {
        NavigationStack(path: $path) {
            libraryList
            .navigationTitle("Photo Library")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Create") { showingStudio = true }
                        .disabled(model.studioPhotos.isEmpty)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    importButton
                }
            }
            .navigationDestination(for: PhotoAsset.self) { asset in
                PhotoDetailView(asset: asset, source: model.sourceURL(for: asset), cache: model.cache, library: model)
            }
            .sheet(isPresented: $showingStudio) { CreativeStudioView(library: model) }
            .task { await model.load() }
            .onChange(of: selection) { _, item in
                guard let item else { return }
                Task {
                    if let asset = await model.importPhoto(item) { path.append(asset) }
                    selection = nil
                }
            }
            .alert("Couldn’t import photo", isPresented: Binding(
                get: { model.importError != nil }, set: { if !$0 { model.importError = nil } }
            )) {
                Button("OK", role: .cancel) { model.importError = nil }
            } message: {
                Text(model.importError ?? "")
            }
        }
    }

    private var importButton: some View {
        PhotosPicker(selection: $selection, matching: .images, preferredItemEncoding: .current) {
            Label("Import photo", systemImage: "plus")
        }
        .accessibilityLabel("Import photo")
        .disabled(model.isLoading || model.isImporting)
    }

    private var libraryList: some View {
        List {
            if model.isLoading { ProgressView("Loading photos…") }
            Section("Benchmark Photos") {
                rows(model.benchmarks)
            }
            Section("Imported Photos") {
                if model.isImporting { ProgressView("Importing photo…") }
                if model.imported.isEmpty && !model.isLoading && !model.isImporting {
                    Text("No imported photos").foregroundStyle(.secondary)
                }
                rows(model.imported)
            }
            if !model.issues.isEmpty {
                Section("Library issues") {
                    ForEach(model.issues.indices, id: \.self) { index in Text(model.issues[index]) }
                    Button("Reload library") { Task { await model.load(force: true) } }
                        .disabled(model.isImporting || model.isLoading)
                }
            }
        }
    }

    private func rows(_ photos: [PhotoAsset]) -> some View {
        ForEach(photos) { asset in
            NavigationLink(value: asset) {
                HStack(spacing: 12) {
                    PhotoImageView(asset: asset, source: model.sourceURL(for: asset), size: .thumbnail, cache: model.cache)
                        .frame(width: 48, height: 56)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(asset.filename).lineLimit(2)
                        Text(asset.id).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
            }
            .accessibilityIdentifier(asset.id)
        }
    }
}
