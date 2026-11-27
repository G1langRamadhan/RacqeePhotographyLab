import XCTest

@MainActor final class PickerImportUITests: XCTestCase {
    func testImportThreeFormatsRepeatAndRelaunch() throws {
        // The opt-in keeps ordinary test runs independent of a person's Photos library.
        try XCTSkipUnless(ProcessInfo.processInfo.environment["RACQEE_PICKER_FIXTURES"] == "1",
                          "Seed the three synthetic picker fixtures and use the README test command.")
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        var ids: [String] = []
        for (day, format) in [(1, "JPEG"), (2, "PNG"), (3, "HEIC"), (1, "JPEG")] {
            XCTAssertTrue(app.buttons["RAC-BEN-001"].waitForExistence(timeout: 10))
            app.buttons["Import photo"].tap()
            let date = ".*(0?\(day) January 2020|January 0?\(day),? 2020).*"
            let sample = app.images.matching(NSPredicate(format: "label MATCHES[c] %@", date)).firstMatch
            XCTAssertTrue(sample.waitForExistence(timeout: 10), "January \(day) fixture")
            sample.tap()
            XCTAssertTrue(app.images["originalPreview"].waitForExistence(timeout: 20), "Imported \(format) preview")
            app.swipeUp()
            XCTAssertTrue(app.staticTexts["Format, " + format].exists)
            let field = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Asset ID, ")).firstMatch
            let id = String(field.label.dropFirst("Asset ID, ".count))
            XCTAssertNotNil(UUID(uuidString: id))
            XCTAssertFalse(ids.contains(id))
            ids.append(id)
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["RAC-BEN-001"].waitForExistence(timeout: 10))
        app.swipeUp()
        for id in ids {
            XCTAssertTrue(app.buttons[id].exists, id)
        }
        app.buttons[ids[0]].tap()
        XCTAssertTrue(app.images["originalPreview"].waitForExistence(timeout: 10))
    }
}
