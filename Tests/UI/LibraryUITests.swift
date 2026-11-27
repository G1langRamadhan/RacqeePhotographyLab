import XCTest

final class LibraryUITests: XCTestCase {
    @MainActor func testLaunch() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.navigationBars["Photo Library"].waitForExistence(timeout: 10))
    }
}
