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
