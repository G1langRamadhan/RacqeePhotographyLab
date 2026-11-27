import ImageIO
import XCTest
@testable import RacqeePhotographyLab

final class BenchmarkTests: FileTestCase {
    func testCanonicalBundleInventoryAndSourceIntegrity() async throws {
        let result = await BenchmarkAssetLoader().load()
        XCTAssertEqual(result.issues, [])
        let names = ["Jessey 01", "Jessey 02", "Jessey 03", "Joy 01", "Joy 02", "Joy 03"]
        XCTAssertEqual(result.assets.map(\.filename), names.map { $0 + ".jpg" })
        XCTAssertEqual(result.assets.map(\.id), (1...6).map { String(format: "RAC-BEN-%03d", $0) })
        for asset in result.assets {
            XCTAssertEqual(asset.pixelWidth, 4032)
            XCTAssertEqual(asset.pixelHeight, 3024)
            XCTAssertEqual(asset.orientation, 6)
            XCTAssertEqual(asset.colorProfile, "Display P3")
            XCTAssertEqual(asset.format, .jpeg)
            XCTAssertEqual(asset.sourceType, .benchmark)
            XCTAssertNil(asset.importedAt)
            XCTAssertEqual(asset.aspectRatioLabel, "3:4")
            let url = Bundle.main.bundleURL.appendingPathComponent(asset.relativeFilePath)
            let image = try PhotoImageReader.thumbnail(at: url, maxPixelSize: 320)
            XCTAssertEqual(image.width, 240)
            XCTAssertEqual(image.height, 320)
            XCTAssertEqual(try PhotoImageReader.checksum(of: url), asset.contentHash)
            XCTAssertEqual(asset.fileSize, Int64(try Data(contentsOf: url).count))
        }
    }

    func testMissingAndChangedFilesLeaveOtherBenchmarksAvailable() async throws {
        let loader = BenchmarkAssetLoader()
        let copy = directory.appendingPathComponent("Benchmarks")
        try FileManager.default.copyItem(at: loader.directory, to: copy)
        try FileManager.default.removeItem(at: copy.appendingPathComponent("Joy 01.jpg"))
        let substitute = try fixture("other.jpg")
        try Data(contentsOf: substitute).write(to: copy.appendingPathComponent("Jessey 01.jpg"))
        let result = await BenchmarkAssetLoader(directory: copy).load()
        XCTAssertEqual(result.assets.count, 4)
        XCTAssertEqual(result.issues.count, 2)
        XCTAssertTrue(result.issues.contains { $0.contains("Joy 01.jpg") && $0.contains("missing") })
        XCTAssertTrue(result.issues.contains { $0.contains("Jessey 01.jpg") && $0.contains("checksum") })
    }

    func testManifestRejectsInvalidVersionDuplicatesAndUnsafeNames() throws {
        let url = directory.appendingPathComponent("manifest.json")
        let entry = ["id": "id", "filename": "photo.jpg", "sha256": String(repeating: "0", count: 64)]
        func rejects(_ version: Int, _ entries: [[String: String]]) throws {
            try JSONSerialization.data(withJSONObject: ["schemaVersion": version, "assets": entries]).write(to: url)
            XCTAssertThrowsError(try BenchmarkManifest.read(from: url))
        }
        try rejects(2, [entry])
        try rejects(1, [])
        try rejects(1, [entry, entry])
        try rejects(1, [entry.merging(["filename": "../photo.jpg"]) { _, new in new }])
        try rejects(1, [entry.merging(["sha256": "bad"]) { _, new in new }])
    }

    func testMissingManifestIsReported() async {
        let result = await BenchmarkAssetLoader(directory: directory).load()
        XCTAssertTrue(result.assets.isEmpty)
        XCTAssertTrue(result.issues.first?.contains("manifest") == true)
    }

    func testSHA256KnownVector() throws {
        let url = directory.appendingPathComponent("vector")
        try Data("abc".utf8).write(to: url)
        XCTAssertEqual(try PhotoImageReader.checksum(of: url), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    }

    func testAllEXIFOrientationsIncludingMirrors() throws {
        let source = try fixture("reference.jpg", orientation: 1)
        let reference = try corners(PhotoImageReader.thumbnail(at: source, maxPixelSize: 80))
        XCTAssertEqual(Set(reference).count, 4)
        let layouts = [[0,1,2,3], [1,0,3,2], [3,2,1,0], [2,3,0,1], [0,2,1,3], [2,0,3,1], [3,1,2,0], [1,3,0,2]]
        for orientation in 1...8 {
            let url = try fixture("tag-\(orientation).jpg", orientation: orientation)
            let asset = try PhotoImageReader.inspect(url, id: "test", filename: url.lastPathComponent, sourceType: .imported, relativePath: "test")
            XCTAssertEqual(asset.orientation, orientation)
            XCTAssertEqual(asset.aspectRatioLabel, orientation >= 5 ? "3:5" : "5:3")
            let image = try PhotoImageReader.thumbnail(at: url, maxPixelSize: 80)
            XCTAssertEqual(image.width, asset.displayDimensions.width)
            XCTAssertEqual(image.height, asset.displayDimensions.height)
            XCTAssertEqual(try corners(image), layouts[orientation - 1].map { reference[$0] }, "orientation \(orientation)")
        }
    }

    private func corners(_ image: CGImage) throws -> [Int] {
        try [(1,1), (3,1), (1,3), (3,3)].map { x, y in
            let crop = try XCTUnwrap(image.cropping(to: CGRect(x: image.width * x / 4, y: image.height * y / 4, width: 1, height: 1)))
            let ctx = try XCTUnwrap(CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
            ctx.draw(crop, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            let bytes = try XCTUnwrap(ctx.data).assumingMemoryBound(to: UInt8.self)
            return (bytes[0] > 128 ? 4 : 0) + (bytes[1] > 128 ? 2 : 0) + (bytes[2] > 128 ? 1 : 0)
        }
    }
}
