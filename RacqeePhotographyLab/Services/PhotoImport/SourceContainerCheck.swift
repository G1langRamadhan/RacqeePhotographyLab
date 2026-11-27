import Darwin
import Foundation
import zlib

/// Image I/O can return partial pixels and a complete status for a truncated file.
enum SourceContainerCheck {
    static func validate(_ url: URL, format: PhotoFormat, filename: String) throws {
        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        let complete = data.withUnsafeBytes { bytes in
            switch format {
            case .jpeg: completeJPEG(bytes)
            case .png: completePNG(bytes)
            case .heic: completeHEIC(bytes)
            }
        }
        guard complete else { throw PhotoError.invalid(filename) }
    }

    private static func completeJPEG(_ bytes: UnsafeRawBufferPointer) -> Bool {
        guard bytes.count >= 4, bytes[0] == 0xff, bytes[1] == 0xd8, let base = bytes.baseAddress else { return false }
        var offset = 2
        var inScan = false
        while offset < bytes.count {
            if inScan {
                // Skip entropy-coded bytes. Embedded JPEGs in APP segments must not count as the source's end.
                guard let marker = memchr(base + offset, 0xff, bytes.count - offset) else { return false }
                offset = UnsafeRawPointer(marker) - base
            }
            guard bytes[offset] == 0xff else { return false }
            while offset < bytes.count && bytes[offset] == 0xff { offset += 1 }
            guard offset < bytes.count else { return false }
            let marker = bytes[offset]
            offset += 1
            switch marker {
            case 0xd9: return true
            case 0x00, 0xd0...0xd7:
                guard inScan else { return false }
            case 0x01: continue
            default:
                guard bytes.count - offset >= 2 else { return false }
                let length = Int(bytes.loadUnaligned(fromByteOffset: offset, as: UInt16.self).bigEndian)
                guard length >= 2, length <= bytes.count - offset else { return false }
                offset += length
                inScan = marker == 0xda
            }
        }
        return false
    }

    private static func completePNG(_ bytes: UnsafeRawBufferPointer) -> Bool {
        guard bytes.count >= 8, let base = bytes.baseAddress else { return false }
        var offset = 8 // Image I/O has already identified the PNG signature.
        while bytes.count - offset >= 12 {
            let length = Int(bytes.loadUnaligned(fromByteOffset: offset, as: UInt32.self).bigEndian)
            guard length <= bytes.count - offset - 12 else { return false }
            let type = bytes.loadUnaligned(fromByteOffset: offset + 4, as: UInt32.self).bigEndian
            let storedCRC = bytes.loadUnaligned(fromByteOffset: offset + 8 + length, as: UInt32.self).bigEndian
            let chunk = (base + offset + 4).assumingMemoryBound(to: UInt8.self)
            guard crc32_z(0, chunk, length + 4) == storedCRC else { return false }
            if type == 0x49454e44 { return length == 0 } // IEND
            offset += length + 12
        }
        return false
    }

    private static func completeHEIC(_ bytes: UnsafeRawBufferPointer) -> Bool {
        var offset = 0
        while bytes.count - offset >= 8 {
            let remaining = bytes.count - offset
            let size = bytes.loadUnaligned(fromByteOffset: offset, as: UInt32.self).bigEndian
            switch size {
            case 0: return true // A final ISO base media box may extend to EOF.
            case 1:
                guard remaining >= 16 else { return false }
                let extended = bytes.loadUnaligned(fromByteOffset: offset + 8, as: UInt64.self).bigEndian
                guard extended >= 16, extended <= UInt64(remaining) else { return false }
                offset += Int(extended)
            default:
                guard size >= 8, Int(size) <= remaining else { return false }
                offset += Int(size)
            }
        }
        return offset > 0 && offset == bytes.count
    }
}
