import XCTest

/// The smoke test of card T-00: the app launches, shows its one line of text,
/// and leaves a screenshot as an artifact for the owner.
final class FoodSafeUITests: XCTestCase {
    @MainActor
    func testScaffoldAppears() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["FoodSafe"].waitForExistence(timeout: 10))
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "T-00 scaffold"
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    func testDesignGallery() {
        let app = XCUIApplication()
        app.launchArguments = ["-FoodSafeGallery"]
        app.launch()
        XCTAssertTrue(app.switches["Tilt"].waitForExistence(timeout: 10))
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Design gallery"
        shot.lifetime = .keepAlways
        add(shot)
    }
}
