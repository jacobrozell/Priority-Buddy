import XCTest

@MainActor
final class PriorityBuddyUITests: XCTestCase {
    private let shotDir = URL(fileURLWithPath: "/tmp/pb-qa", isDirectory: true)

    override func setUpWithError() throws {
        continueAfterFailure = false
        try FileManager.default.createDirectory(at: shotDir, withIntermediateDirectories: true)
    }

    func testOnboardingContinueAdvances() {
        let app = XCUIApplication()
        app.launchArguments = ["-reset-onboarding"]
        app.launch()
        let continueButton = app.buttons["Continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 8))
        save(app, name: "iphone-portrait-light-onboarding")
        continueButton.tap()
        XCTAssertTrue(app.staticTexts["How many on your shortlist?"].waitForExistence(timeout: 4))
        save(app, name: "iphone-portrait-light-slots")
        app.buttons["Back"].tap()
        XCTAssertTrue(app.staticTexts["Focus on a few things"].waitForExistence(timeout: 4))
    }

    func testSkipOnboardingOpensAnEmptyToday() {
        let app = XCUIApplication()
        app.launchArguments = ["-reset-onboarding"]
        app.launch()
        let skip = app.buttons["Skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 8))
        skip.tap()
        XCTAssertTrue(app.staticTexts["Nothing on your shortlist yet"].waitForExistence(timeout: 4))
    }

    func testShowIntroAgainKeepsTheShortlist() {
        let app = XCUIApplication()
        app.launchArguments = ["-seed-demo"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Hades II"].waitForExistence(timeout: 8))
        app.buttons["Settings"].tap()
        let replay = app.buttons["Show intro again"]
        XCTAssertTrue(replay.waitForExistence(timeout: 4))
        replay.tap()
        XCTAssertTrue(app.staticTexts["Focus on a few things"].waitForExistence(timeout: 4))
        app.buttons["Skip"].tap()
        XCTAssertTrue(app.staticTexts["Hades II"].waitForExistence(timeout: 4))
    }

    func testEditingAnItemSavesTheTitle() {
        let app = XCUIApplication()
        app.launchArguments = ["-seed-demo"]
        app.launch()
        let row = app.buttons["Balatro, Fun"]
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        row.tap()
        let titled = app.textFields["Title"]
        let valued = app.textFields["Balatro"]
        let field = titled.waitForExistence(timeout: 4) ? titled : valued
        XCTAssertTrue(field.waitForExistence(timeout: 4))
        field.tap()
        let existing = (field.value as? String) ?? "Balatro"
        let deletes = String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing.count)
        field.typeText(deletes + "Balatro Gold")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.buttons["Balatro Gold, Fun"].waitForExistence(timeout: 4))
    }

    func testSeededTodayLightDarkAndLandscape() {
        let app = XCUIApplication()
        app.launchArguments = ["-seed-demo"]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Today"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Hades II"].waitForExistence(timeout: 4))
        save(app, name: "iphone-portrait-light-today")

        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(1)
        save(app, name: "iphone-landscape-light-today")
        XCUIDevice.shared.orientation = .portrait
        sleep(1)

        app.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Appearance"].waitForExistence(timeout: 4))
        app.staticTexts["Appearance"].tap()
        XCTAssertTrue(app.buttons["Dark"].waitForExistence(timeout: 4))
        app.buttons["Dark"].tap()
        if app.buttons["Settings"].waitForExistence(timeout: 2) {
            app.buttons["Settings"].tap()
        }
        app.buttons["Done"].tap()
        sleep(1)
        save(app, name: "iphone-portrait-dark-today")
    }

    func testMarketingScreenshots() throws {
        let dir = URL(fileURLWithPath: "/tmp/pb-marketing", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        XCUIDevice.shared.orientation = .portrait
        captureMarketing(tab: "today", name: "01-today", ready: "Hades II", nudge: 0, dir: dir)
        captureMarketing(tab: "focus", name: "02-focus", ready: "Games", nudge: 0, dir: dir)
        captureMarketing(tab: "category", name: "03-category", ready: "Hades II", nudge: 0, dir: dir)
        captureMarketing(tab: "progress", name: "04-progress", ready: "Checked in", nudge: 0, dir: dir)
    }

    private func captureMarketing(tab: String, name: String, ready: String, nudge: CGFloat, dir: URL) {
        let app = XCUIApplication()
        app.launchArguments = ["-seed-demo", "-screenshot-tab", tab]
        app.launch()
        let match = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", ready)).firstMatch
        XCTAssertTrue(match.waitForExistence(timeout: 12))
        if nudge > 0, app.frame.width < 700 {
            nudgeUp(app, points: nudge)
        }
        sleep(1)
        let shot = XCUIScreen.main.screenshot()
        try? shot.pngRepresentation.write(to: dir.appendingPathComponent("\(name).png"))
    }

    private func nudgeUp(_ app: XCUIApplication, points: CGFloat) {
        let height = max(app.frame.height, 1)
        let delta = min(points / height, 0.2)
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72 - delta))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.45)
    }

    private func save(_ app: XCUIApplication, name: String) {
        let shot = XCUIScreen.main.screenshot()
        let url = shotDir.appendingPathComponent("\(name).png")
        try? shot.pngRepresentation.write(to: url)
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
