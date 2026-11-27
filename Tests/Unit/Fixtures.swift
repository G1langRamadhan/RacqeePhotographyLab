import Foundation
import ImageIO
import UniformTypeIdentifiers
import XCTest

class FileTestCase: XCTestCase {
    var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: directory)
    }

    func fixture(_ filename: String, type: UTType = .jpeg, orientation: Int? = nil, frames: Int = 1) throws -> URL {
        let url = directory.appendingPathComponent(filename)
        let context = try XCTUnwrap(CGContext(data: nil, width: 80, height: 48, bitsPerComponent: 8, bytesPerRow: 0,
                                               space: CGColorSpaceCreateDeviceRGB(),
                                               bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        for (index, components) in [[1,0,0],[0,1,0],[0,0,1],[1,1,1]].enumerated() {
            context.setFillColor(red: CGFloat(components[0]), green: CGFloat(components[1]), blue: CGFloat(components[2]), alpha: 1)
            context.fill(CGRect(x: index % 2 * 40, y: index / 2 * 24, width: 40, height: 24))
        }
        let image = try XCTUnwrap(context.makeImage())
        let dest = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, frames, nil))
        let options = orientation.map { [kCGImagePropertyOrientation: $0] as CFDictionary }
        for _ in 0..<frames { CGImageDestinationAddImage(dest, image, options) }
        XCTAssertTrue(CGImageDestinationFinalize(dest))
        return url
    }
}
