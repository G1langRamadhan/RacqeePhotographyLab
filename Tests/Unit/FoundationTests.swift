import XCTest
@testable import RacqeePhotographyLab

final class FoundationTests: XCTestCase {
    func testHostedInIndependentApp() {
        XCTAssertEqual(Bundle.main.bundleIdentifier, "com.example.RacqeePhotographyLab")
        XCTAssertNotNil(Bundle.main.executableURL)
    }
}
