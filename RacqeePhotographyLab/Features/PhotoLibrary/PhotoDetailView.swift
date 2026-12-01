import SwiftUI

struct PhotoDetailView: View {
    let asset: PhotoAsset
    let source: URL
    let cache: PhotoImageCache
    let library: PhotoLibraryViewModel

    var body: some View {
        List {
            Section {
                Color.clear
                    .aspectRatio(CGFloat(asset.displayDimensions.width) / CGFloat(asset.displayDimensions.height), contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: 560)
                    .overlay { PhotoImageView(asset: asset, source: source, size: .preview, cache: cache) }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }
            Section("Source") {
                LabeledContent("Filename", value: asset.filename)
                LabeledContent("Asset ID", value: asset.id)
                LabeledContent("Source", value: asset.sourceType == .benchmark ? "Benchmark" : "Imported")
                LabeledContent("Format", value: asset.format.rawValue)
                LabeledContent("Source pixels", value: "\(asset.pixelWidth) × \(asset.pixelHeight)")
                LabeledContent("Display aspect ratio", value: asset.aspectRatioLabel)
                LabeledContent("EXIF orientation", value: asset.orientation.map(String.init) ?? "Not recorded")
                LabeledContent("Color profile", value: asset.colorProfile ?? "Not recorded")
                if let date = asset.importedAt {
                    LabeledContent("Imported", value: date.formatted(date: .abbreviated, time: .standard))
                }
            }
            Section("Source integrity") {
                LabeledContent("File size", value: "\(asset.fileSize.formatted()) bytes")
                VStack(alignment: .leading, spacing: 6) {
                    Text("SHA-256")
                    Text(asset.contentHash).font(.caption.monospaced()).textSelection(.enabled)
                }
            }
        }
        .navigationTitle(asset.filename)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            NavigationLink("Open Lab") {
                LabWorkspaceView(asset: asset, source: source, library: library)
            }
        }
    }
}

struct PhotoImageView: View {
    let asset: PhotoAsset
    let source: URL
    let size: PhotoImageCache.Size
    let cache: PhotoImageCache

    @State private var image: CGImage?
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            if let image {
                Image(image, scale: 1, orientation: .up, label: Text("Original photograph"))
                    .resizable().scaledToFit()
                    .accessibilityIdentifier(size == .preview ? "originalPreview" : "thumbnail-" + asset.id)
            } else if let errorMessage {
                if size == .preview {
                    ContentUnavailableView("Preview unavailable", systemImage: "photo", description: Text(errorMessage))
                } else {
                    Image(systemName: "exclamationmark.triangle")
                }
            } else {
                ProgressView()
            }
        }
        .task(id: asset.id) {
            image = nil
            errorMessage = nil
            do {
                let result = try await cache.image(for: asset, at: source, size: size)
                try Task.checkCancellation()
                image = result
            } catch {
                if !Task.isCancelled { errorMessage = error.localizedDescription }
            }
        }
    }
}
