import Foundation
import Observation
import PhotosUI
import SwiftUI

@MainActor @Observable
final class PhotoLibraryViewModel {
    private(set) var benchmarks: [PhotoAsset] = []
    private(set) var imported: [PhotoAsset] = []
    private(set) var issues: [String] = []
    private(set) var isLoading = true
    private(set) var isImporting = false
    var importError: String?

    let cache = PhotoImageCache()
    private let loader = BenchmarkAssetLoader()
    private let storage = LocalPhotoStorage()
    private var loaded = false

    func load(force: Bool = false) async {
        guard !loaded || (force && !isLoading && !isImporting) else { return }
        loaded = true
        isLoading = true
        async let bundled = loader.load()
        async let saved = storage.restore()
        let (benchmarkResult, importResult) = await (bundled, saved)
        benchmarks = benchmarkResult.assets
        imported = importResult.assets
        issues = benchmarkResult.issues + importResult.issues
        isLoading = false
    }

    func importPhoto(_ item: PhotosPickerItem) async -> PhotoAsset? {
        guard !isImporting, !isLoading else { return nil }
        isImporting = true
        defer { isImporting = false }
        do {
            let asset = try await PhotoImportService(storage: storage).importSelection(item)
            imported.insert(asset, at: 0)
            return asset
        } catch is CancellationError {
            return nil
        } catch {
            let failure = error as NSError
            if failure.domain == NSCocoaErrorDomain && failure.code == NSUserCancelledError { return nil }
            importError = PhotoImportService.message(for: error)
            return nil
        }
    }

    private var activeEdits: [String: EditConfiguration] = [:]

    var studioPhotos: [PhotoAsset] { benchmarks + imported }

    func studioEdit(for asset: PhotoAsset) -> EditConfiguration {
        activeEdits[asset.id] ?? EditConfiguration(sourceAssetID: asset.id)
    }

    func rememberStudioEdit(_ edit: EditConfiguration) {
        activeEdits[edit.sourceAssetID] = edit
    }

    func sourceURL(for asset: PhotoAsset) -> URL {
        let root = asset.sourceType == .benchmark ? Bundle.main.bundleURL : storage.root
        return root.appendingPathComponent(asset.relativeFilePath)
    }
}
