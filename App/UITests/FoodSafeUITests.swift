import XCTest

/// The UI flows of the shell and first run (TESTING §6): first launch, the
/// welcome, the starter picker with the bundled content's starters, to Home,
/// with the accessibility audit on each screen.
final class FoodSafeUITests: XCTestCase {
    @MainActor
    func testFirstRunToHome() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-FoodSafeUITest", "-FoodSafeKitchen", "empty"]
        app.launch()

        // S-01 Welcome: one button, no sign-in (A-01-3).
        let getStarted = app.buttons["s01.get-started"]
        XCTAssertTrue(getStarted.waitForExistence(timeout: 30))
        XCTAssertTrue(element("s01.wordmark", of: app).exists)
        XCTAssertEqual(app.buttons.count, 1)
        XCTAssertFalse(app.buttons["Sign In"].exists)
        try audit(app)
        add(screenshot(of: app, named: "S-01 Welcome"))
        getStarted.tap()

        // S-14 Starter: the 21 starters of the bundled content, two chosen.
        XCTAssertTrue(element("s14.title", of: app).waitForExistence(timeout: 10))
        try audit(app)
        let tiles = app.switches.matching(NSPredicate(format: "identifier BEGINSWITH %@", "s14.tile-"))
        XCTAssertEqual(tiles.count, 21)
        XCTAssertEqual(tapFirst(2, of: tiles), 2)
        let addButton = app.buttons["s14.add"]
        XCTAssertTrue(addButton.exists)
        XCTAssertEqual(addButton.label, "Add 2 items")
        add(screenshot(of: app, named: "S-14 Starter"))
        addButton.tap()

        // The tab shell on Home.
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 10))
        XCTAssertTrue(element("s02.title", of: app).waitForExistence(timeout: 10))
        XCTAssertTrue(app.tabBars.buttons["Inventory"].exists)
        XCTAssertTrue(app.tabBars.buttons["Recipes"].exists)
        try audit(app)
        add(screenshot(of: app, named: "Home tab shell"))
    }

    @MainActor
    func testDesignGallery() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-FoodSafeGallery"]
        app.launch()
        XCTAssertTrue(app.switches["Tilt"].waitForExistence(timeout: 10))
        add(screenshot(of: app, named: "Design gallery"))
    }

    /// Taps the first `count` elements that are on screen; returns how many it
    /// managed.
    @MainActor
    private func tapFirst(_ count: Int, of query: XCUIElementQuery) -> Int {
        var tapped = 0
        var index = 0
        while tapped < count, index < query.count {
            let element = query.element(boundBy: index)
            if element.exists, element.isHittable {
                element.tap()
                tapped += 1
            }
            index += 1
        }
        return tapped
    }

    /// The audit of ACCESSIBILITY §6: element description, hit region,
    /// contrast, clipped text, traits and Dynamic Type. Every issue is
    /// reported with its element and none is ignored.
    @MainActor
    private func audit(_ app: XCUIApplication) throws {
        let types: XCUIAccessibilityAuditType = [
            .contrast, .hitRegion, .sufficientElementDescription,
            .dynamicType, .textClipped, .trait,
        ]
        try app.performAccessibilityAudit(for: types) { issue in
            print("AUDIT \(issue.auditType) \(issue.compactDescription) :: \(issue.element?.debugDescription ?? "no element")")
            return false
        }
        // The Dynamic Type audit changes the text size and relaunches the app;
        // a tap sent during the last relaunch is lost. Let it settle.
        Thread.sleep(forTimeInterval: 2)
    }

    /// An element by identifier, whatever type SwiftUI gives it.
    @MainActor
    private func element(_ identifier: String, of app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    @MainActor
    private func screenshot(of app: XCUIApplication, named name: String) -> XCTAttachment {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        return shot
    }
}
