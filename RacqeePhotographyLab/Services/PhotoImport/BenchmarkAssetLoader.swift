import Foundation

struct BenchmarkManifest: Decodable {
    struct Entry: Decodable {
        let id: String
        let filename: String
        let sha256: String
    }
    let schemaVersion: Int
    let assets: [Entry]

    static func read(from url: URL) throws -> Self {
        guard let data = try? Data(contentsOf: url),
              let manifest = try? JSONDecoder().decode(Self.self, from: data),
              manifest.schemaVersion == 1, !manifest.assets.isEmpty,
              Set(manifest.assets.map(\.id)).count == manifest.assets.count,
              Set(manifest.assets.map(\.filename)).count == manifest.assets.count,
              manifest.assets.allSatisfy({ entry in
                  !entry.id.isEmpty && !entry.filename.isEmpty && entry.filename != "." && entry.filename != ".." &&
                  !entry.filename.contains("/") && entry.sha256.range(of: "^[0-9a-f]{64}$", options: .regularExpression) != nil
              })
        else { throw PhotoError.manifest }
        return manifest
    }
}

actor BenchmarkAssetLoader {
    nonisolated let directory: URL

    init(directory: URL = Bundle.main.bundleURL.appendingPathComponent("BenchmarkPhotos")) {
        self.directory = directory
    }

    func load() -> PhotoLibraryResult {
        var result = PhotoLibraryResult()
        do {
            let manifest = try BenchmarkManifest.read(from: directory.appendingPathComponent("manifest.json"))
            for entry in manifest.assets {
                do {
                    let url = directory.appendingPathComponent(entry.filename)
                    let asset = try PhotoImageReader.inspect(url, id: entry.id, filename: entry.filename,
                                                            sourceType: .benchmark, relativePath: "BenchmarkPhotos/" + entry.filename)
                    guard asset.contentHash == entry.sha256 else { throw PhotoError.integrity(entry.filename) }
                    result.assets.append(asset)
                } catch {
                    result.issues.append("\(entry.id) · \(error.localizedDescription)")
                }
            }
        } catch {
            result.issues.append(error.localizedDescription)
        }
        return result
    }
}
