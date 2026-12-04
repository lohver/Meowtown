import XCTest

/// The open iPhone Duo, simulated on an iPad in landscape with `-duoOpen`: the app is framed at the Duo's
/// open size with a fold down the middle. Checks STYLE.md: nothing tappable in the middle 48 points.
/// The system tab bar is left out of the check; on the Duo the system places it.
/// Screenshots go to the folder in DUO_SHOTS_DIR when it's set (CI pushes them to the screenshots branch).
final class DuoTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = true
        guard UIDevice.current.userInterfaceIdiom == .pad else {
            throw XCTSkip("The Duo is simulated on an iPad simulator")
        }
        XCUIDevice.shared.orientation = .landscapeLeft
    }

    private func launch(_ args: String...) {
        app = XCUIApplication()
        app.launchArguments = ["-inMemory", "-demoSteps", "-duoOpen"] + args
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
    }

    private var root: XCUIElement { app.descendants(matching: .any)["duoRoot"] }

    /// The fold strip in screen coordinates.
    private func foldStrip() -> CGRect {
        let frame = root.frame
        return CGRect(x: frame.midX - 24, y: frame.minY, width: 48, height: frame.height)
    }

    /// Every visible, hittable control that touches the fold, by label.
    private func controlsOnTheFold() -> [String] {
        let strip = foldStrip()
        let tabBar = app.tabBars.firstMatch.exists ? app.tabBars.firstMatch.frame : .null
        var found: [String] = []
        for type in [XCUIElement.ElementType.button, .switch, .slider, .stepper, .textField, .link] {
            for element in app.descendants(matching: type).allElementsBoundByIndex where element.exists && element.isHittable {
                let frame = element.frame
                if frame.isEmpty || frame.intersects(tabBar) || !frame.intersects(root.frame) { continue }
                if frame.intersects(strip) { found.append("\(element.label.isEmpty ? element.identifier : element.label) at \(Int(frame.minX))-\(Int(frame.maxX))") }
            }
        }
        return found
    }

    private func check(_ name: String) {
        XCTAssertTrue(root.waitForExistence(timeout: 15), "The simulated Duo should be on screen")
        sleep(1)
        save(name)
        let onFold = controlsOnTheFold()
        XCTAssertTrue(onFold.isEmpty, "\(name): tappable on the fold: \(onFold.joined(separator: ", "))")
    }

    private func save(_ name: String) {
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = "duo-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["DUO_SHOTS_DIR"], !dir.isEmpty {
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            try? shot.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        }
    }

    // DUO-01
    func testDuo01_homeTwoRooms() {
        launch("-demoPlayer", "-demoHour", "9")
        check("home")
        XCTAssertGreaterThanOrEqual(app.descendants(matching: .any).matching(identifier: "roomScene").count, 2,
                                    "Two rooms side by side")
    }

    // DUO-02
    func testDuo02_tapMochi() {
        launch("-demoPlayer", "-demoHour", "20", "-screen", "tapMochi")
        XCTAssertTrue(app.buttons["Treat"].waitForExistence(timeout: 15))
        check("tap-mochi")
    }

    // DUO-03
    func testDuo03_town() {
        launch("-demoPlayer", "-screen", "town")
        XCTAssertTrue(app.buttons["Share your town"].waitForExistence(timeout: 15))
        check("town")
    }

    // DUO-04
    func testDuo04_newPlayerTown() {
        launch("-dayOne", "-screen", "town")
        check("town-day-one")
    }

    // DUO-05: phone screens never mention the Duo.
    func testDuo05_phoneNeverSaysDuo() {
        launch("-demoPlayer")
        let duo = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Duo'"))
        XCTAssertEqual(duo.count, 0)
    }
}
