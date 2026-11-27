import XCTest

@MainActor final class LibraryUITests: XCTestCase {
    func testLaunchAndOpenEveryBenchmark() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.navigationBars["Photo Library"].waitForExistence(timeout: 10))
        for index in 1...6 {
            let id = String(format: "RAC-BEN-%03d", index)
            let name = index <= 3 ? "Jessey 0\(index).jpg" : "Joy 0\(index - 3).jpg"
            let row = app.buttons[id]
            XCTAssertTrue(row.waitForExistence(timeout: 10), id)
            if !row.isHittable { app.swipeUp() }
            XCTAssertTrue(row.images["thumbnail-" + id].waitForExistence(timeout: 5))
            row.tap()
            XCTAssertTrue(app.navigationBars[name].waitForExistence(timeout: 5))
            let preview = app.images["originalPreview"]
            XCTAssertTrue(preview.waitForExistence(timeout: 10))
            XCTAssertEqual(preview.frame.width / preview.frame.height, 0.75, accuracy: 0.01)
            app.swipeUp()
            XCTAssertTrue(app.staticTexts["Display aspect ratio, 3:4"].exists)
            XCTAssertTrue(app.staticTexts["Source pixels, 4032 × 3024"].exists)
            XCTAssertTrue(app.staticTexts["SHA-256"].exists)
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
    }

    func testCancelPickerKeepsLibrary() {
        let app = XCUIApplication()
        app.launch()
        let first = app.buttons["RAC-BEN-001"]
        XCTAssertTrue(first.waitForExistence(timeout: 10))
        app.buttons["Import photo"].tap()
        let cancel = app.buttons["Cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 10))
        cancel.tap()
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        XCTAssertFalse(app.alerts.firstMatch.exists)
    }
}
