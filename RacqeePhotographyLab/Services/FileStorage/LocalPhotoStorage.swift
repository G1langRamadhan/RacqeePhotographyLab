import Foundation

actor LocalPhotoStorage {
    private struct Record: Codable {
        let schemaVersion: Int
        let asset: PhotoAsset
    }

    nonisolated let root: URL
    private let files: FileManager
    private var imports: URL { root.appendingPathComponent("Imports", isDirectory: true) }

    init(root: URL = URL.applicationSupportDirectory.appendingPathComponent("RacqeePhotographyLab", isDirectory: true),
         files: FileManager = .default) {
        self.files = files
        self.root = root
    }

    func register(file: URL, filename: String) throws -> PhotoAsset {
        try Task.checkCancellation()
        try files.createDirectory(at: imports, withIntermediateDirectories: true)
        let id = UUID().uuidString
        let destination = imports.appendingPathComponent(id, isDirectory: true)
        // The replacement directory is on the destination volume. Publish both files with one rename.
        let staging = try files.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: imports, create: true)
        defer { try? files.removeItem(at: staging) }
        let source = staging.appendingPathComponent("source")
        try files.copyItem(at: file, to: source)
        let asset = try PhotoImageReader.inspect(source, id: id, filename: filename, sourceType: .imported,
                                                 relativePath: "Imports/\(id)/source", importedAt: Date())
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(Record(schemaVersion: 1, asset: asset))
        try data.write(to: staging.appendingPathComponent("metadata.json"), options: .atomic)
        try Task.checkCancellation()
        try files.moveItem(at: staging, to: destination)
        return asset
    }

    func restore() -> PhotoLibraryResult {
        var result = PhotoLibraryResult()
        do {
            try files.createDirectory(at: imports, withIntermediateDirectories: true)
            let entries = try files.contentsOfDirectory(at: imports, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
            for directory in entries.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
                do {
                    let asset = try readRecord(in: directory)
                    result.assets.append(asset)
                } catch {
                    result.issues.append("Saved photo \(directory.lastPathComponent): \(error.localizedDescription)")
                }
            }
        } catch {
            result.issues.append("Could not open imported photos. \(error.localizedDescription)")
        }
        result.assets.sort { ($0.importedAt ?? .distantPast) > ($1.importedAt ?? .distantPast) }
        return result
    }

    private func readRecord(in directory: URL) throws -> PhotoAsset {
        let id = directory.lastPathComponent
        let data = try Data(contentsOf: directory.appendingPathComponent("metadata.json"))
        guard let record = try? JSONDecoder().decode(Record.self, from: data), record.schemaVersion == 1,
              UUID(uuidString: id) != nil, record.asset.id == id,
              record.asset.sourceType == .imported, let date = record.asset.importedAt,
              !record.asset.filename.isEmpty, record.asset.relativeFilePath == "Imports/\(id)/source"
        else { throw PhotoError.metadata }
        let saved = record.asset
        let actual = try PhotoImageReader.inspect(directory.appendingPathComponent("source"), id: id,
                                                  filename: saved.filename, sourceType: .imported,
                                                  relativePath: saved.relativeFilePath, importedAt: date)
        guard actual.contentHash == saved.contentHash else { throw PhotoError.integrity(saved.filename) }
        guard actual == saved else { throw PhotoError.metadata }
        return saved
    }
}
