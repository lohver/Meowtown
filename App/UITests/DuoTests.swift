import XCTest

/// The open iPhone Duo, simulated on an iPad in landscape with `-duoOpen`: the app is framed at the Duo's
/// open size with a fold down the middle. Checks STYLE.md: nothing tappable in the middle 48 points.
/// The tab bar is checked too: on the open Duo it sits in the right half, as on the board.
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

    /// The simulated Duo screen: the open Duo's size, centred in the window (see FoldReader).
    private var rootFrame: CGRect {
        let window = app.windows.firstMatch.frame
        let size = CGSize(width: min(window.width, 890), height: min(window.height, 626))
        return CGRect(x: window.midX - size.width / 2, y: window.midY - size.height / 2, width: size.width, height: size.height)
    }

    /// The fold strip in screen coordinates.
    private func foldStrip() -> CGRect {
        let frame = rootFrame
        return CGRect(x: frame.midX - 24, y: frame.minY, width: 48, height: frame.height)
    }

    /// Every visible, hittable control that touches the fold, by label.
    private func controlsOnTheFold() -> [String] {
        let strip = foldStrip()
        var found: [String] = []
        for type in [XCUIElement.ElementType.button, .switch, .slider, .stepper, .textField, .link] {
            for element in app.descendants(matching: type).allElementsBoundByIndex where element.exists && element.isHittable {
                let frame = element.frame
                if frame.isEmpty || !frame.intersects(rootFrame) { continue }
                if frame.intersects(strip) { found.append("\(element.label.isEmpty ? element.identifier : element.label) at \(Int(frame.minX))-\(Int(frame.maxX))") }
            }
        }
        return found
    }

    private func check(_ name: String) {
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 15))
        XCTAssertGreaterThan(app.windows.firstMatch.frame.width, app.windows.firstMatch.frame.height, "Held open, wide")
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
            try? Self.upright(shot.image).pngData()?.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        }
    }

    /// Screenshots come back in the screen's portrait pixels; draw them the way the user holds the Duo.
    private static func upright(_ image: UIImage) -> UIImage {
        guard let cg = image.cgImage, cg.height > cg.width else { return image }
        let rotated = UIImage(cgImage: cg, scale: image.scale, orientation: .left)
        let renderer = UIGraphicsImageRenderer(size: rotated.size, format: {
            let f = UIGraphicsImageRendererFormat(); f.scale = image.scale; return f }())
        return renderer.image { _ in rotated.draw(in: CGRect(origin: .zero, size: rotated.size)) }
    }

    // DUO-01
    func testDuo01_homeTwoRooms() {
        launch("-demoPlayer", "-demoHour", "9")
        check("home")
        let scenes = app.descendants(matching: .any).matching(identifier: "roomScene")
        XCTAssertGreaterThanOrEqual(scenes.count, 2, "Two rooms side by side")
        // Each room is framed in its own half, like the phone (Alvin): one on each side of the fold.
        let fold = foldStrip()
        XCTAssertLessThanOrEqual(scenes.element(boundBy: 0).frame.maxX, fold.minX + 1, "First room in the left half")
        XCTAssertGreaterThanOrEqual(scenes.element(boundBy: 1).frame.minX, fold.maxX - 1, "Second room in the right half")
        for name in ["Activity", "Me"] {
            let button = app.buttons[name]
            XCTAssertTrue(button.exists, "\(name) in the header")
            XCTAssertGreaterThan(button.frame.minX, fold.maxX, "\(name) sits top right")
        }
        for name in ["Decorate", "Cosy mode, full screen"] {
            XCTAssertTrue(app.buttons[name].exists, "\(name) on the room, as on the phone")
        }
    }

    // DUO-02
    func testDuo02_tapMochi() {
        launch("-demoPlayer", "-demoHour", "20", "-screen", "tapMochi")
        XCTAssertTrue(app.buttons["Treat"].waitForExistence(timeout: 15))
        check("tap-mochi")
        // As on the board (DuoM): the buttons on the left, what she says and the bond on the right.
        XCTAssertLessThan(app.buttons["Treat"].frame.maxX, foldStrip().minX, "Actions in the left half")
        let bond = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Bond with'")).firstMatch
        XCTAssertTrue(bond.exists)
        XCTAssertGreaterThan(bond.frame.minX, foldStrip().maxX, "The bond in the right half")
    }

    // DUO-03
    func testDuo03_town() {
        launch("-demoPlayer", "-screen", "town")
        XCTAssertTrue(app.buttons["Share"].waitForExistence(timeout: 15))
        check("town")
        let map = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Town map'")).firstMatch
        XCTAssertTrue(map.exists)
        XCTAssertTrue(map.frame.minX < foldStrip().minX && map.frame.maxX > foldStrip().maxX, "The map fills the screen across the fold")
        // As on the board (Duo5): the map uses the whole screen, with the cards floating over it.
        let root = rootFrame
        XCTAssertGreaterThan(map.frame.width, root.width * 0.95, "The map is full width")
        XCTAssertGreaterThan(map.frame.height, root.height * 0.9, "The map is full height")
        XCTAssertLessThan(app.buttons["Friends"].frame.maxX, foldStrip().minX, "Town buttons sit in the left half")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Next area'")).firstMatch.exists, "Next area card")
    }

    // DUO-04
    func testDuo04_newPlayerTown() {
        launch("-dayOne", "-screen", "town")
        check("town-day-one")
    }

    // DUO-06
    func testDuo06_friendsListAndDetail() {
        launch("-demoPlayer", "-screen", "friends")
        XCTAssertTrue(app.buttons["See Jamie's town"].waitForExistence(timeout: 15), "The first friend is shown beside the list")
        check("friends")
        // As on the board (DuoF): the friend's page beside the list, with Visit and Leave a gift.
        XCTAssertGreaterThan(app.buttons["Leave a gift"].frame.minX, foldStrip().maxX, "Leave a gift in the right half")
        XCTAssertTrue(app.staticTexts["Jamie and Pepper"].exists)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Sam'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["See Sam's town"].waitForExistence(timeout: 5))
    }

    // DUO-07
    func testDuo07_collectionGridAndDetail() {
        launch("-demoPlayer", "-screen", "collection")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Biscuit'")).firstMatch.waitForExistence(timeout: 15))
        check("collection")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Biscuit'")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'stray tuxedo'")).firstMatch.waitForExistence(timeout: 5),
                      "Biscuit's story shows beside the grid")
        // As on the board (Duo3): a compact grid, six to a row, and the first-met date on her page.
        let biscuit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Biscuit'")).firstMatch
        XCTAssertLessThan(biscuit.frame.width, (foldStrip().minX) / 5, "Six tiles to a row")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'First met'")).firstMatch.exists, "First met on her page")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'A gift for you'")).firstMatch.exists)
    }

    // DUO-08
    func testDuo08_activityListAndDetail() {
        launch("-demoPlayer", "-screen", "activity")
        XCTAssertTrue(app.navigationBars["Activity"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["From the bell"].exists, "The board's header: a small line above the pixel title")
        check("activity")
    }

    // DUO-09
    func testDuo09_me() {
        launch("-demoPlayer", "-screen", "me")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Settings'")).firstMatch.waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Goal met'")).firstMatch.exists, "This week beside the menu")
        check("me")
    }

    // DUO-10
    func testDuo10_houseAcrossBothHalves() {
        launch("-demoPlayer", "-demoHour", "9", "-screen", "house")
        XCTAssertTrue(app.buttons["Room"].waitForExistence(timeout: 15))
        check("house")
        // As on the board (DuoB): the house on the left, the selected room large on the right.
        // The home screen stays underneath, so look for a room scene in the right half among them all.
        let scenes = app.descendants(matching: .any).matching(identifier: "roomScene").allElementsBoundByIndex
        XCTAssertTrue(scenes.contains { $0.frame.minX > foldStrip().maxX }, "The room preview is in the right half")
        let bedroom = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Bedroom'")).firstMatch
        XCTAssertTrue(bedroom.exists)
        XCTAssertLessThan(bedroom.frame.maxX, foldStrip().minX, "The house is in the left half")
        bedroom.tap()
        XCTAssertTrue(app.buttons["Go to the bedroom"].waitForExistence(timeout: 3), "Tapping a room previews it first")
        app.buttons["Room"].tap()
        XCTAssertFalse(app.buttons["Room"].waitForExistence(timeout: 2), "Room goes back")
    }

    // DUO-11
    func testDuo11_dressUpAcrossBothHalves() {
        launch("-demoPlayer", "-screen", "dressUp")
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 15))
        check("dress-up")
        // As on the board (DuoC): your cat large on the left, the outfits on the right.
        XCTAssertGreaterThan(app.buttons["Head"].frame.minX, foldStrip().maxX, "Outfits in the right half")
    }

    // DUO-12
    func testDuo12_kitchenAsSidePanel() {
        launch("-demoPlayer", "-screen", "kitchen")
        XCTAssertTrue(app.buttons["Cook a seaweed roll"].waitForExistence(timeout: 15))
        check("kitchen")
        XCTAssertGreaterThan(app.buttons["Done"].frame.minX, foldStrip().maxX, "The panel's own Done sits in the panel")
        XCTAssertGreaterThan(app.buttons["Cook a seaweed roll"].frame.minX, foldStrip().maxX)
    }

    // DUO-13
    func testDuo13_tabsInTheRightHalf() {
        launch("-demoPlayer")
        let town = app.buttons["Town"]
        XCTAssertTrue(town.waitForExistence(timeout: 15))
        XCTAssertGreaterThan(app.buttons["Home"].frame.minX, foldStrip().maxX, "The tabs sit in the right half")
        town.tap()
        XCTAssertTrue(app.buttons["Share"].waitForExistence(timeout: 5))
        check("tabs")
    }

    // DUO-05: phone screens never mention the Duo.
    func testDuo05_phoneNeverSaysDuo() {
        launch("-demoPlayer")
        let duo = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Duo'"))
        XCTAssertEqual(duo.count, 0)
    }
}
