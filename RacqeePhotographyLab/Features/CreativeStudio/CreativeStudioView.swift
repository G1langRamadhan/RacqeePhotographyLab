import SwiftUI

struct CreativeStudioView: View {
    let library: PhotoLibraryViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var configuration: StudioConfiguration
    @State private var featuredPhoto: PhotoAsset?
    @State private var grid: [GridSlot]
    @State private var demo = DemoTennisActivity()
    @State private var showActivity = true
    @State private var selection: PhotoSelection?
    @State private var preview: StudioPreview?
    @State private var export: StudioPreview?
    @State private var renderer = StudioRenderer()
    @State private var error: String?
    @State private var retry = 0

    init(library: PhotoLibraryViewModel, photo: PhotoAsset? = nil) {
        self.library = library
        let choices = library.studioPhotos.filter { $0.id != photo?.id }
        let photos = photo.map { [$0] + choices } ?? choices
        _featuredPhoto = State(initialValue: photos.first)
        _grid = State(initialValue: (0..<4).map { index in
            GridSlot(photo: photos.indices.contains(index) ? photos[index] : nil)
        })
        _configuration = State(initialValue: StudioConfiguration(template: photo == nil ? .courtStory : .gallery))
    }

    private var template: StudioTemplate { configuration.template }
    private var request: StudioRequest? {
        let photos: [StudioPhoto]
        if template.category == .photoGrid {
            photos = grid.prefix(template.photoCount).compactMap { slot in
                slot.photo.map { studioPhoto($0, position: slot.position) }
            }
        } else {
            photos = featuredPhoto.map { [studioPhoto($0)] } ?? []
        }
        guard photos.count == template.photoCount, Set(photos.map(\.asset.id)).count == photos.count else { return nil }
        var settings = configuration
        if template.category != .frames && showActivity && !demo.fields.isEmpty {
            settings.activity = demo
        }
        if template == .noFrame { settings.caption = StudioCaption(showBrand: false) }
        if template.category != .photoGrid { settings.sharedLook = nil }
        return StudioRequest(configuration: settings, photos: photos)
    }

    var body: some View {
        let current = request
        NavigationStack {
            List {
                previewSection(current)
                templateControls
                photoControls

                if template != .noFrame {
                    StudioCaptionControls(caption: $configuration.caption)
                    if template.category != .frames {
                        StudioActivityControls(isEnabled: $showActivity, activity: $demo)
                    }
                }
            }
            .navigationTitle("Creative Studio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    Button("Export") {
                        if let preview, preview.request == current { export = preview }
                    }
                    .disabled(current == nil || preview?.request != current)
                }
            }
            .task(id: PreviewKey(request: current, retry: retry)) { await updatePreview(current) }
            .sheet(item: $selection) { target in
                StudioPhotoChooser(library: library, unavailable: usedPhotos(excluding: target.slot)) { photo in
                    if let slot = target.slot {
                        if let hidden = grid.indices.dropFirst(template.photoCount).first(where: { grid[$0].photo?.id == photo.id }) {
                            grid[hidden] = GridSlot()
                        }
                        grid[slot] = GridSlot(photo: photo)
                    } else {
                        featuredPhoto = photo
                    }
                    selection = nil
                }
            }
            .sheet(isPresented: Binding(get: { export != nil }, set: { if !$0 { export = nil } })) {
                if let export { ExportPreviewView(studio: export, renderer: renderer) }
            }
        }
    }

    private func previewSection(_ current: StudioRequest?) -> some View {
        Section {
            if let preview, current != nil {
                PhotoPreviewView(image: preview.image, label: "Studio composition", maxHeight: 355)
                    .overlay(alignment: .bottomTrailing) {
                        if preview.request != current && error == nil {
                            ProgressView().padding(9).background(.regularMaterial, in: Circle())
                                .accessibilityLabel("Updating composition")
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 10, trailing: 4))

                if let error, preview.request != current {
                    Text(error)
                    Button("Retry preview") { retry += 1 }
                } else if !preview.warnings.isEmpty {
                    DisclosureGroup("Crop and quality notes (\(preview.warnings.count))") {
                        ForEach(preview.warnings.indices, id: \.self) { index in
                            Text(preview.warnings[index]).font(.footnote)
                        }
                    }
                }
            } else if current == nil {
                Text("Choose \(template.photoCount) \(template.photoCount == 1 ? "photo" : "photos") for this template.")
                    .foregroundStyle(.secondary)
            } else if let error {
                Text(error)
                Button("Retry preview") { retry += 1 }
            } else {
                ProgressView("Rendering composition…")
                    .frame(minHeight: 120)
            }
        }
    }

    private var templateControls: some View {
        Section {
            if let featuredPhoto {
                NavigationLink("Overlays") { OverlayWorkspaceView(library: library, photo: featuredPhoto) }
            }
            Picker("Create", selection: Binding(
                get: { template.category },
                set: { category in selectTemplate(category.defaultTemplate) }
            )) {
                ForEach(StudioCategory.allCases) { category in Text(category.rawValue).tag(category) }
            }
            .pickerStyle(.segmented)

            Picker("Template", selection: Binding(
                get: { template },
                set: { value in selectTemplate(value) }
            )) {
                ForEach(StudioTemplate.allCases.filter { $0.category == template.category }) { option in
                    Text(option.title).tag(option)
                }
            }
            Picker("Canvas", selection: $configuration.canvas) {
                ForEach(StudioCanvas.allCases) { canvas in Text(canvas.title).tag(canvas) }
            }
            if template != .noFrame {
                Picker("Palette", selection: $configuration.palette) {
                    ForEach(StudioPalette.allCases) { palette in Text(palette.rawValue).tag(palette) }
                }
            }
            if template == .film {
                Toggle("Film markings", isOn: $configuration.showFilmMarkings)
            }
            if template.category == .photoGrid {
                Picker("Shared Signature Look", selection: $configuration.sharedLook) {
                    Text("Use each photo’s edit").tag(Optional<SignatureLook>.none)
                    ForEach(SignatureLook.allCases, id: \.self) { look in
                        Text(look.title).tag(Optional(look))
                    }
                }
            }
        }
    }

    private var photoControls: some View {
        Section("Photos") {
            if template.category == .photoGrid {
                ForEach(0..<template.photoCount, id: \.self) { index in
                    gridSlot(at: index)
                }
            } else {
                Button { selection = PhotoSelection(slot: nil) } label: {
                    photoRow("Photograph", asset: featuredPhoto)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func gridSlot(at index: Int) -> some View {
        DisclosureGroup {
            Button(grid[index].photo == nil ? "Choose photo" : "Replace photo") {
                selection = PhotoSelection(slot: index)
            }
            if grid[index].photo != nil {
                Menu("Swap position") {
                    ForEach(0..<template.photoCount, id: \.self) { other in
                        if other != index && grid[other].photo != nil {
                            Button(template.slotTitle(at: other)) { grid.swapAt(index, other) }
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Zoom \(grid[index].position.zoom.formatted(.number.precision(.fractionLength(2))))×")
                    Slider(value: $grid[index].position.zoom, in: 1...2, step: 0.05) { Text("Zoom") }
                    Text("Horizontal position")
                    Slider(value: $grid[index].position.panX, in: -1...1, step: 0.05) { Text("Horizontal position") }
                    Text("Vertical position")
                    Slider(value: $grid[index].position.panY, in: -1...1, step: 0.05) { Text("Vertical position") }
                    Button("Reset positioning") { grid[index].position = StudioPosition() }
                        .disabled(grid[index].position == StudioPosition())
                }
                .font(.caption)
            }
        } label: {
            photoRow(template.slotTitle(at: index), asset: grid[index].photo)
        }
    }

    private func photoRow(_ label: String, asset: PhotoAsset?) -> some View {
        HStack(spacing: 10) {
            if let asset {
                PhotoImageView(asset: asset, source: library.sourceURL(for: asset), size: .thumbnail, cache: library.cache)
                    .frame(width: 40, height: 45)
                    .accessibilityHidden(true)
                    .id(asset.id)
            } else {
                Image(systemName: "photo.badge.plus").frame(width: 40, height: 45)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(label)
                Text(asset?.filename ?? "Choose photo").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func selectTemplate(_ template: StudioTemplate) {
        configuration.template = template
        if template == .contactSheet, grid[3].photo == nil {
            let used = Set(grid.compactMap { $0.photo?.id })
            grid[3] = GridSlot(photo: library.studioPhotos.first { !used.contains($0.id) })
        }
        if template == .film || template == .activityEditorial { configuration.palette = .dark }
        else { configuration.palette = .light }
    }

    private func studioPhoto(_ photo: PhotoAsset, position: StudioPosition = StudioPosition()) -> StudioPhoto {
        let active = library.studioEdit(for: photo)
        let edit: EditConfiguration
        if template.category == .photoGrid, let look = configuration.sharedLook {
            edit = EditConfiguration(sourceAssetID: active.sourceAssetID, adjustments: active.adjustments,
                                     enhancement: active.enhancement, look: LookConfiguration(lookID: look),
                                     creative: active.creative)
        } else {
            edit = active
        }
        return StudioPhoto(asset: photo, source: library.sourceURL(for: photo), edit: edit, position: position)
    }

    private func usedPhotos(excluding slot: Int?) -> Set<String> {
        guard let slot else { return [] }
        return Set(grid.prefix(template.photoCount).enumerated().compactMap { index, value in
            index == slot ? nil : value.photo?.id
        })
    }

    private func updatePreview(_ request: StudioRequest?) async {
        error = nil
        guard let request else { return }
        do {
            try await Task.sleep(for: .milliseconds(120))
            let rendered = try await renderer.preview(request)
            try Task.checkCancellation()
            preview = rendered
        } catch is CancellationError {
            return
        } catch {
            if !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    private struct GridSlot {
        var photo: PhotoAsset?
        var position = StudioPosition()
    }

    private struct PhotoSelection: Identifiable {
        let slot: Int?
        var id: Int { slot ?? -1 }
    }

    private struct PreviewKey: Equatable {
        let request: StudioRequest?
        let retry: Int
    }
}

struct StudioPhotoChooser: View {
    let library: PhotoLibraryViewModel
    let unavailable: Set<String>
    let select: (PhotoAsset) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if library.studioPhotos.allSatisfy({ unavailable.contains($0.id) }) {
                    ContentUnavailableView("No more photos", systemImage: "photo.on.rectangle")
                }
                rows("Benchmark Photos", assets: library.benchmarks)
                rows("Imported Photos", assets: library.imported)
            }
            .navigationTitle("Choose Photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Cancel") { dismiss() } }
        }
    }

    private func rows(_ title: String, assets: [PhotoAsset]) -> some View {
        let choices = assets.filter { !unavailable.contains($0.id) }
        return Section(title) {
            ForEach(choices) { photo in
                Button { select(photo) } label: {
                    HStack(spacing: 10) {
                        PhotoImageView(asset: photo, source: library.sourceURL(for: photo), size: .thumbnail, cache: library.cache)
                            .frame(width: 42, height: 48)
                            .accessibilityHidden(true)
                        Text(photo.filename)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}
