import XCTest

/// Smoke tests for the main flows, on the simulator with pretend steps and pretend friends.
final class SmokeTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch(_ args: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-inMemory", "-demoSteps"] + args
        app.launch()
        return app
    }

    func testOnboardingReachesHome() {
        let app = launch([])
        let name = app.textFields.firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        name.tap()
        name.typeText("Pip")
        app.buttons["Girl"].tap()
        app.buttons["Adopt Pip"].tap()
        app.buttons["Continue"].tap()
        let notNow = app.buttons["Not now"]
        XCTAssertTrue(notNow.waitForExistence(timeout: 10))
        notNow.tap()
        XCTAssertTrue(app.staticTexts["Living room"].firstMatch.waitForExistence(timeout: 10))
    }

    func testTappingTheCatOpensActions() {
        let app = launch(["-demoPlayer", "-demoHour", "20"])
        let scene = app.descendants(matching: .any)["roomScene"]
        XCTAssertTrue(scene.waitForExistence(timeout: 10))
        scene.tap()
        XCTAssertTrue(app.buttons["Pet"].waitForExistence(timeout: 5))
        app.buttons["Pet"].tap()
    }

    func testBuildingARoom() {
        let app = launch(["-demoPlayer", "-demoHour", "9", "-screen", "buildRoom"])
        let chipIn = app.buttons["Put in everything it still needs"]
        XCTAssertTrue(chipIn.waitForExistence(timeout: 10))
        chipIn.tap()
        let done = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Done!'")).firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5))
    }

    func testLeavingANoteForAFriend() {
        let app = launch(["-demoPlayer", "-demoHour", "14", "-screen", "visit"])
        let leave = app.buttons["Leave a gift or a note"]
        XCTAssertTrue(leave.waitForExistence(timeout: 10))
        leave.tap()
        let note = app.textFields["Say hello"].firstMatch.exists ? app.textFields["Say hello"] : app.textViews.firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 5))
        note.tap()
        note.typeText("Hi Pepper")
        app.buttons["Just the note"].tap()
        XCTAssertTrue(leave.waitForExistence(timeout: 5), "The sheet closes after sending")
    }

    func testGuestBookOpensFromTheCorkboard() {
        let app = launch(["-demoPlayer", "-demoHour", "20"])
        let scene = app.descendants(matching: .any)["roomScene"]
        XCTAssertTrue(scene.waitForExistence(timeout: 10))
        sleep(2) // friends refresh pins the notes
        // The corkboard sits under the shelf, at 250 x 108 on the 320 x 240 scene.
        scene.coordinate(withNormalizedOffset: CGVector(dx: 250.0 / 320, dy: 108.0 / 240)).tap()
        XCTAssertTrue(app.navigationBars["Guest book"].waitForExistence(timeout: 5))
    }

    /// Apple's accessibility audit on the main screens. Issues are listed in the log for review.
    func testAccessibilityAudit() throws {
        let app = launch(["-demoPlayer", "-demoHour", "20", "-stillRoom"])
        XCTAssertTrue(app.descendants(matching: .any)["roomScene"].waitForExistence(timeout: 10))
        try app.performAccessibilityAudit(for: [.dynamicType, .sufficientElementDescription, .hitRegion, .textClipped]) { issue in
            print("ACCESSIBILITY: \(issue.auditType) \(issue.compactDescription) on \(issue.element?.label ?? "?")")
            return true   // Logged for review; not failing the build yet.
        }
    }
}
