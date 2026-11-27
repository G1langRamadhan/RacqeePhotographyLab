import Foundation
import ImageIO
import UniformTypeIdentifiers
import XCTest
@testable import RacqeePhotographyLab

final class ImportTests: FileTestCase {
    private var root: URL { directory.appendingPathComponent("Application Support") }

    func testThreeDeliveredFormatsSurviveNewStorageInstance() async throws {
        let storage = LocalPhotoStorage(root: root)
        let fixtures: [(String, String, PhotoFormat, Int)] = [
            ("LabSample1", "jpg", .jpeg, 180), ("LabSample2", "png", .png, 240), ("LabSample3", "heic", .heic, 300)
        ]
        var expected: [PhotoAsset] = []
        for (name, ext, format, width) in fixtures {
            let source = try XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: ext))
            let bytes = try Data(contentsOf: source)
            let asset = try await storage.register(file: source, filename: source.lastPathComponent)
            XCTAssertEqual(asset.format, format)
            XCTAssertEqual(asset.pixelWidth, width)
            XCTAssertEqual(asset.pixelHeight, 120)
            XCTAssertNotNil(asset.importedAt)
            XCTAssertEqual(asset.sourceType, .imported)
            XCTAssertNotNil(UUID(uuidString: asset.id))
            XCTAssertEqual(asset.relativeFilePath, "Imports/\(asset.id)/source")
            XCTAssertEqual(try Data(contentsOf: root.appendingPathComponent(asset.relativeFilePath)), bytes)
            XCTAssertEqual(try PhotoImageReader.checksum(of: source), asset.contentHash)
            expected.append(asset)
        }
        let restored = await LocalPhotoStorage(root: root).restore()
        XCTAssertEqual(restored.assets, expected.reversed())
        XCTAssertEqual(restored.issues, [])
    }

    func testConcurrentSameNameImportsHaveIndependentIDsAndBytes() async throws {
        let storage = LocalPhotoStorage(root: root)
        let one = try fixture("a.jpg")
        let two = try fixture("b.png", type: .png)
        async let first = storage.register(file: one, filename: "same.jpg")
        async let second = storage.register(file: two, filename: "same.jpg")
        let (a, b) = try await (first, second)
        XCTAssertNotEqual(a.id, b.id)
        XCTAssertNotEqual(a.relativeFilePath, b.relativeFilePath)
        XCTAssertEqual(a.filename, b.filename)
        XCTAssertEqual(b.format, .png)
        let restored = await storage.restore()
        XCTAssertEqual(Set(restored.assets), [a, b])
    }

    func testCorruptRecordsAreIsolatedAndPreserved() async throws {
        let storage = LocalPhotoStorage(root: root)
        let source = try fixture("image.jpg")
        let good = try await storage.register(file: source, filename: "good.jpg")
        for mode in ["json", "version", "path", "metadata", "missing", "tampered"] {
            let item = try await storage.register(file: source, filename: mode + ".jpg")
            let file = root.appendingPathComponent(item.relativeFilePath)
            let record = file.deletingLastPathComponent().appendingPathComponent("metadata.json")
            switch mode {
            case "json": try Data("broken".utf8).write(to: record)
            case "missing": try FileManager.default.removeItem(at: file)
            case "tampered": try Data(contentsOf: fixture("replacement.png", type: .png)).write(to: file)
            default:
                var json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: record)) as? [String: Any])
                if mode == "version" { json["schemaVersion"] = 20 }
                else {
                    var asset = try XCTUnwrap(json["asset"] as? [String: Any])
                    if mode == "path" { asset["relativeFilePath"] = "../good.jpg" }
                    else { asset["pixelWidth"] = -1 }
                    json["asset"] = asset
                }
                try JSONSerialization.data(withJSONObject: json).write(to: record)
            }
        }
        let restored = await LocalPhotoStorage(root: root).restore()
        XCTAssertEqual(restored.assets, [good])
        XCTAssertEqual(restored.issues.count, 6)
        XCTAssertTrue(restored.issues.contains { $0.contains("checksum") })
        XCTAssertTrue(restored.issues.contains { $0.contains("missing.jpg") })
        let entries = try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent("Imports").path)
        XCTAssertEqual(entries.count, 7)
        let fresh = try await storage.register(file: source, filename: "new.jpg")
        let refreshed = await storage.restore()
        XCTAssertEqual(Set(refreshed.assets), [good, fresh])
    }

    func testInvalidTruncatedUnsupportedAndAnimatedInputsLeaveNoRecords() async throws {
        let storage = LocalPhotoStorage(root: root)
        let junk = directory.appendingPathComponent("junk.heic")
        try Data("not a photo".utf8).write(to: junk)
        let truncated = try fixture("truncated.jpg")
        let bytes = try Data(contentsOf: truncated)
        try bytes.prefix(bytes.count / 2).write(to: truncated)
        let unsupported = try fixture("still.tiff", type: .tiff)
        let animated = try fixture("multi.png", type: .png, frames: 2)
        for source in [junk, truncated, unsupported, animated] {
            do {
                _ = try await storage.register(file: source, filename: source.lastPathComponent)
                XCTFail("Unexpected import of \(source.lastPathComponent)")
            } catch {
                XCTAssertFalse(error.localizedDescription.isEmpty)
            }
        }
        let restored = await storage.restore()
        XCTAssertTrue(restored.assets.isEmpty)
        XCTAssertTrue(restored.issues.isEmpty)
    }

    func testTruncatedPixelDataInEachSupportedFormatIsRejected() async throws {
        let store = LocalPhotoStorage(root: root)
        for (name, ext) in [("LabSample1", "jpg"), ("LabSample2", "png"), ("LabSample3", "heic")] {
            let fixture = try XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: ext))
            let bytes = try Data(contentsOf: fixture)
            let url = directory.appendingPathComponent(fixture.lastPathComponent)
            try bytes.prefix(bytes.count * 3 / 4).write(to: url)
            do {
                _ = try await store.register(file: url, filename: url.lastPathComponent)
                XCTFail("Incomplete pixel data accepted for \(ext)")
            } catch {
                XCTAssertFalse(error.localizedDescription.isEmpty)
            }
        }
        let result = await store.restore()
        XCTAssertTrue(result.assets.isEmpty)
    }

    func testTransferCopyOutlivesProviderURLAndCleansUp() async throws {
        let provider = try fixture("provider.png", type: .png)
        let bytes = try Data(contentsOf: provider)
        var delivery: DeliveredPhoto? = try DeliveredPhoto(copying: provider)
        let local = try XCTUnwrap(delivery?.url)
        try FileManager.default.removeItem(at: provider)
        let asset = try await LocalPhotoStorage(root: root).register(file: local, filename: local.lastPathComponent)
        delivery = nil
        XCTAssertFalse(FileManager.default.fileExists(atPath: local.path))
        XCTAssertEqual(try Data(contentsOf: root.appendingPathComponent(asset.relativeFilePath)), bytes)
    }

    func testOutOfSpaceAtCommitLeavesExistingRecordAndReportsRecovery() async throws {
        final class FullDisk: FileManager, @unchecked Sendable {
            override func moveItem(at srcURL: URL, to dstURL: URL) throws {
                throw NSError(domain: NSCocoaErrorDomain, code: NSFileWriteUnknownError,
                              userInfo: [NSUnderlyingErrorKey: NSError(domain: NSPOSIXErrorDomain, code: Int(ENOSPC))])
            }
        }
        let url = try fixture("file.jpg")
        let store = LocalPhotoStorage(root: root)
        let existing = try await store.register(file: url, filename: "existing.jpg")
        do {
            _ = try await LocalPhotoStorage(root: root, files: FullDisk()).register(file: url, filename: "failed.jpg")
            XCTFail("Expected storage failure")
        } catch {
            XCTAssertEqual(PhotoImportService.message(for: error), PhotoError.storageFull.localizedDescription)
        }
        let restored = await store.restore()
        XCTAssertEqual(restored.assets, [existing])
        XCTAssertTrue(restored.issues.isEmpty)
    }

    func testCancelledRegistrationLeavesNoPhoto() async throws {
        let url = try fixture("cancelled.jpg")
        let storage = LocalPhotoStorage(root: root)
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await storage.register(file: url, filename: "cancelled.jpg")
        }
        do {
            _ = try await task.value
            XCTFail("Expected cancellation")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
        let result = await storage.restore()
        XCTAssertTrue(result.assets.isEmpty)
    }

    func testDisposableCacheRebuildsWithoutChangingSource() async throws {
        let source = try fixture("portrait.jpg", orientation: 6)
        let asset = try PhotoImageReader.inspect(source, id: "fixture", filename: "portrait.jpg", sourceType: .imported, relativePath: "source")
        let directory = self.directory.appendingPathComponent("Caches")
        let cache = PhotoImageCache(directory: directory)
        let preview = try await cache.image(for: asset, at: source, size: .preview)
        XCTAssertEqual(preview.width, 48)
        XCTAssertEqual(preview.height, 80)
        let derivative = try XCTUnwrap(FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil).first)
        try Data("broken cache".utf8).write(to: derivative)
        let rebuilt = try await cache.image(for: asset, at: source, size: .preview)
        XCTAssertEqual(rebuilt.width, 48)
        let warm = try await cache.image(for: asset, at: source, size: .preview)
        XCTAssertEqual(warm.height, 80)
        try FileManager.default.removeItem(at: directory)
        _ = try await cache.image(for: asset, at: source, size: .thumbnail)
        XCTAssertEqual(try PhotoImageReader.checksum(of: source), asset.contentHash)
    }
}
