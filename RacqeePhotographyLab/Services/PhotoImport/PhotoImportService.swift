import CoreTransferable
import Foundation
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// Owns a local copy after the provider's transfer callback returns.
final class DeliveredPhoto: Transferable, Sendable {
    let url: URL
    private let directory: URL

    init(copying file: URL) throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        url = directory.appendingPathComponent(file.lastPathComponent)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        do {
            try Task.checkCancellation()
            try FileManager.default.copyItem(at: file, to: url)
        } catch {
            try? FileManager.default.removeItem(at: directory)
            throw error
        }
    }

    deinit { try? FileManager.default.removeItem(at: directory) }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .image) { received in
            try DeliveredPhoto(copying: received.file)
        }
    }
}

struct PhotoImportService: Sendable {
    let storage: LocalPhotoStorage

    func importSelection(_ item: PhotosPickerItem) async throws -> PhotoAsset {
        guard let delivery = try await item.loadTransferable(type: DeliveredPhoto.self) else {
            throw PhotoError.unavailable
        }
        try Task.checkCancellation()
        // Retain the owner across the actor hop and through the copy.
        defer { withExtendedLifetime(delivery) {} }
        return try await storage.register(file: delivery.url, filename: delivery.url.lastPathComponent)
    }

    static func message(for error: Error) -> String {
        var cause: NSError? = error as NSError
        while let current = cause {
            if (current.domain == NSCocoaErrorDomain && current.code == NSFileWriteOutOfSpaceError) ||
                (current.domain == NSPOSIXErrorDomain && current.code == Int(ENOSPC)) {
                return PhotoError.storageFull.localizedDescription
            }
            cause = current.userInfo[NSUnderlyingErrorKey] as? NSError
        }
        return error.localizedDescription
    }
}
