import SwiftUI

struct OverlayWorkspaceView: View {
    let library: PhotoLibraryViewModel
    @State private var photo: PhotoAsset
    @State private var category = OverlayCategory.stats
    @State private var config = OverlayConfiguration(template: .none)
    @State private var activity = TennisActivityData.sample
    @State private var canvas = OverlayCanvas.original
    @State private var crop = StudioPosition()
    @State private var renderer = OverlayRenderer()
    @State private var maps = MapSnapshotService()
    @State private var snapshot: CourtSnapshot?
    @State private var snapshotError: String?
    @State private var preview: OverlayPreview?
    @State private var export: OverlayPreview?
    @State private var chooser: Chooser?
    @State private var thumbnails: [OverlayTemplate: CGImage] = [:]
    @State private var shownThumbnails: OverlayThumbnailKey?
    @State private var previewError: String?
    @State private var retry = 0
    @State private var mapRetry = 0
    @State private var positionStart: OverlayPlacement?
    @State private var scaleStart: Double?
    @State private var isSelected = false

    init(library: PhotoLibraryViewModel, photo: PhotoAsset) {
        self.library = library
        _photo = State(initialValue: photo)
    }

    private var activePhoto: StudioPhoto {
        StudioPhoto(asset: photo, source: library.sourceURL(for: photo), edit: library.studioEdit(for: photo),
                    position: StudioPosition())
    }

    private var request: OverlayRequest {
        OverlayRequest(photo: activePhoto, canvas: canvas, cropPosition: crop, configuration: config, activity: activity)
    }

    private var currentCourt: OverlayCourt? { config.template == .courtMap ? activity.court : nil }
    private var currentMap: CourtSnapshot? {
        guard let court = currentCourt, snapshot?.court == court else { return nil }
        return snapshot
    }

    var body: some View {
        let key = PreviewKey(request: request, mapReady: currentMap != nil, retry: retry)
        let thumbKey = OverlayThumbnailKey(photo: activePhoto, canvas: canvas, cropPosition: crop, category: category)
        let mapKey = MapKey(court: currentCourt, retry: mapRetry)
        VStack(spacing: 0) {
            previewPanel(key.request)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
            List {
                templatePicker(thumbKey)
                photoControls
                if config.template == .courtMap { mapControls }
                OverlayOptions(configuration: $config, activity: $activity) { reset() }
            }
        }
        .navigationTitle("Overlays")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Export") { export = preview }
                    .disabled(!canExport(key.request))
            }
        }
        .task(id: key) { await updatePreview(key.request, map: currentMap) }
        .task(id: thumbKey, priority: .utility) { await updateThumbnails(thumbKey) }
        .task(id: mapKey) { await updateMap(mapKey.court) }
        .sheet(item: $chooser) { selection in
            switch selection {
            case .photo:
                StudioPhotoChooser(library: library, unavailable: []) { asset in
                    photo = asset
                    crop = StudioPosition()
                    chooser = nil
                }
            case .court:
                CourtSelectionView(court: activity.court) { activity.court = $0 }
            }
        }
        .sheet(isPresented: Binding(get: { export != nil }, set: { if !$0 { export = nil } })) {
            if let export { ExportPreviewView(overlay: export, renderer: renderer) }
        }
    }

    private func canExport(_ request: OverlayRequest) -> Bool {
        guard let preview, preview.request == request, preview.issue == nil else { return false }
        return currentCourt == nil || (currentMap != nil && preview.map?.court == currentCourt)
    }

    private func previewPanel(_ request: OverlayRequest) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            GeometryReader { reader in
                let canvasSize = canvas.size(for: photo)
                let factor = min(reader.size.width / canvasSize.width, reader.size.height / canvasSize.height)
                let size = CGSize(width: canvasSize.width * factor, height: canvasSize.height * factor)
                if let preview, preview.request.photo.asset == photo, preview.request.canvas == canvas {
                    ZStack(alignment: .topLeading) {
                        Image(decorative: preview.image, scale: 1)
                            .resizable()
                            .frame(width: size.width, height: size.height)
                            .accessibilityLabel("Photography overlay preview")
                        if config.template.category == .stats {
                            statsSelection(canvasSize: canvasSize, viewSize: size)
                        }
                    }
                    .frame(width: reader.size.width, height: reader.size.height)
                } else {
                    ProgressView("Rendering photograph…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(height: 260)
            if let issue = preview?.issue, preview?.request == request {
                Label(issue, systemImage: "exclamationmark.triangle").font(.caption).lineLimit(4)
            } else if let previewError {
                Text(previewError).font(.caption)
                Button("Retry preview") { retry += 1 }
            } else if preview?.request != request || (currentMap != nil && preview?.map == nil) {
                ProgressView("Updating preview…").font(.caption)
            }

            if let preview, preview.request == request, !preview.warnings.isEmpty {
                DisclosureGroup("Framing and render notes") {
                    ForEach(preview.warnings.indices, id: \.self) { index in Text(preview.warnings[index]).font(.caption) }
                }
                .font(.caption)
            }
        }
    }

    private func statsSelection(canvasSize: CGSize, viewSize: CGSize) -> some View {
        let rect = OverlayGeometry.statsFrame(template: config.template, placement: config.placement,
                                              size: canvasSize, story: canvas == .story)
        return Rectangle()
            .fill(.clear)
            .overlay {
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(isSelected ? Color.accentColor : .white.opacity(0.7),
                                  style: StrokeStyle(lineWidth: isSelected ? 2 : 1, dash: [5, 4]))
            }
            .contentShape(Rectangle())
            .frame(width: rect.width * viewSize.width, height: rect.height * viewSize.height)
            .onTapGesture { isSelected.toggle() }
            .gesture(DragGesture(minimumDistance: 3)
                .onChanged { event in
                    guard viewSize.width > 0, viewSize.height > 0 else { return }
                    isSelected = true
                    if positionStart == nil {
                        var initial = config.placement
                        initial.x = rect.midX
                        initial.y = rect.midY
                        positionStart = initial
                    }
                    if let start = positionStart {
                        config.placement.x = start.x + event.translation.width / viewSize.width
                        config.placement.y = start.y + event.translation.height / viewSize.height
                        clampPosition(canvasSize)
                    }
                }
                .onEnded { _ in positionStart = nil })
            .simultaneousGesture(MagnifyGesture()
                .onChanged { event in
                    isSelected = true
                    if scaleStart == nil { scaleStart = config.placement.scale }
                    if let start = scaleStart {
                        config.placement.scale = min(1.55, max(0.52, start * event.magnification))
                        clampPosition(canvasSize)
                    }
                }
                .onEnded { _ in scaleStart = nil })
            .offset(x: rect.minX * viewSize.width, y: rect.minY * viewSize.height)
            .accessibilityLabel("Position and scale the statistics overlay")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: config.placement.scale = min(1.55, config.placement.scale + 0.1)
                case .decrement: config.placement.scale = max(0.52, config.placement.scale - 0.1)
                @unknown default: return
                }
                clampPosition(canvasSize)
            }
    }

    private func clampPosition(_ size: CGSize) {
        let rectangle = OverlayGeometry.statsFrame(template: config.template, placement: config.placement,
                                                   size: size, story: canvas == .story)
        config.placement.x = rectangle.midX
        config.placement.y = rectangle.midY
    }

    private func templatePicker(_ key: OverlayThumbnailKey) -> some View {
        Section {
            Picker("Collection", selection: $category) {
                ForEach(OverlayCategory.allCases) { choice in Text(choice.rawValue).tag(choice) }
            }
            .pickerStyle(.segmented)
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(OverlayTemplate.allCases.filter { $0.category == category || $0 == .none }) { template in
                        templateButton(template, image: shownThumbnails == key ? thumbnails[template] : nil)
                    }
                }
                .padding(.vertical, 3)
            }
            .scrollIndicators(.hidden)
        }
    }

    private func templateButton(_ template: OverlayTemplate, image: CGImage?) -> some View {
        Button {
            if config.template != template {
                config = OverlayConfiguration(template: template)
                isSelected = template.category == .stats
            }
        } label: {
            VStack(spacing: 5) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7).fill(.quaternary)
                    if let image {
                        Image(decorative: image, scale: 1).resizable().scaledToFit()
                    } else {
                        Image(systemName: "photo").foregroundStyle(.secondary)
                    }
                }
                .frame(width: 80, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 7))
                .overlay {
                    if config.template == template { RoundedRectangle(cornerRadius: 7).strokeBorder(Color.accentColor, lineWidth: 2) }
                }
                Text(template.title).font(.caption2).multilineTextAlignment(.center).frame(width: 80)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(config.template == template ? .isSelected : [])
    }

    private var photoControls: some View {
        Section("Photograph") {
            Button { chooser = .photo } label: { LabeledContent("Choose Photo", value: photo.filename) }
            Picker("Canvas", selection: $canvas) {
                ForEach(OverlayCanvas.allCases) { canvas in Text(canvas.rawValue).tag(canvas) }
            }
            if let preview, preview.request == request {
                LabeledContent("Output resolution", value: "\(Int(preview.outputSize.width)) × \(Int(preview.outputSize.height))")
            }
            DisclosureGroup("Reposition crop") {
                Slider(value: $crop.panX, in: -1...1, step: 0.05) { Text("Horizontal") }
                    .accessibilityLabel("Horizontal crop position")
                Slider(value: $crop.panY, in: -1...1, step: 0.05) { Text("Vertical") }
                    .accessibilityLabel("Vertical crop position")
                Slider(value: $crop.zoom, in: 1...2, step: 0.05) { Text("Zoom") }
                    .accessibilityLabel("Photo zoom")
                Button("Reset Crop Position") { crop = StudioPosition() }
            }
        }
    }

    private var mapControls: some View {
        Section("Court Map") {
            Button(activity.court == nil ? "Select Court" : "Change Court") { chooser = .court }
            if let court = activity.court {
                LabeledContent("Location", value: court.name.isEmpty ? "Selected map pin" : court.name)
                Button("Remove Court") { activity.court = nil }
                if let snapshotError {
                    Text(snapshotError).font(.footnote)
                    Button("Retry Map") { mapRetry += 1 }
                } else if currentMap == nil {
                    ProgressView("Loading Apple Maps snapshot…")
                }
            } else {
                Text("Select a court to add a map. The current overlay shows statistics only.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private func reset() {
        config = OverlayConfiguration(template: config.template)
    }

    private func updatePreview(_ request: OverlayRequest, map: CourtSnapshot?) async {
        previewError = nil
        do {
            try await Task.sleep(for: .milliseconds(45))
            let output = try await renderer.preview(request, map: map)
            try Task.checkCancellation()
            preview = output
        } catch {
            if !Task.isCancelled { previewError = error.localizedDescription }
        }
    }

    private func updateThumbnails(_ key: OverlayThumbnailKey) async {
        do {
            try await Task.sleep(for: .milliseconds(180))
            let images = try await renderer.thumbnails(key)
            try Task.checkCancellation()
            shownThumbnails = key
            thumbnails = images
        } catch { /* The full preview reports source errors and depth availability. */ }
    }

    private func updateMap(_ court: OverlayCourt?) async {
        snapshotError = nil
        guard let court else {
            snapshot = nil
            return
        }
        do {
            let result = try await maps.snapshot(for: court)
            try Task.checkCancellation()
            snapshot = result
        } catch {
            if !Task.isCancelled { snapshotError = "The Apple Maps snapshot could not load. Retry or remove this location." }
        }
    }

    private enum Chooser: String, Identifiable {
        case photo, court
        var id: Self { self }
    }

    private struct PreviewKey: Equatable {
        let request: OverlayRequest
        let mapReady: Bool
        let retry: Int
    }

    private struct MapKey: Equatable {
        let court: OverlayCourt?
        let retry: Int
    }
}
