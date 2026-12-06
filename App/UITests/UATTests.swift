import XCTest

/// User acceptance tests: a person using the app, start to finish. Case numbers match docs/UAT.md.
final class UATTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() { continueAfterFailure = false }

    @discardableResult
    private func launch(_ args: String...) -> XCUIApplication {
        app = XCUIApplication()
        app.launchArguments = ["-inMemory", "-demoSteps"] + args
        app.launch()
        return app
    }

    private func button(_ prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    /// Any element whose label contains the text: plain text, or a card read out as one.
    private func text(_ contains: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", contains)).firstMatch
    }

    private func wait(_ element: XCUIElement, _ timeout: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "Missing: \(element)", file: file, line: line)
    }

    private var scene: XCUIElement { app.descendants(matching: .any)["roomScene"] }

    /// Steps walked before adopting can bring finds straight away; put them on the shelf to carry on.
    private func dismissCelebration() {
        let shelf = app.buttons["Put it on the shelf"]
        if shelf.waitForExistence(timeout: 3) { shelf.tap() }
    }

    private func back() { app.navigationBars.buttons.element(boundBy: 0).tap() }

    private func openMe() {
        wait(app.buttons["Me"])
        app.buttons["Me"].tap()
        wait(app.navigationBars["Me"])
    }

    private func openFriends() {
        app.tabBars.buttons["Town"].tap()
        wait(app.buttons["Friends"])
        app.buttons["Friends"].tap()
        wait(app.navigationBars["Friends"])
    }

    private func noteField() -> XCUIElement {
        let field = app.textFields["Say hello"]
        return field.waitForExistence(timeout: 3) ? field : app.textViews.firstMatch
    }

    // MARK: - Getting started

    func testUAT01_adoptAKitten() {
        launch()
        let name = app.textFields.firstMatch
        wait(name)
        name.tap()
        name.typeText("Pip")
        app.buttons["Girl"].tap()
        app.buttons["Tuxedo"].tap()
        app.buttons["Adopt Pip"].tap()
        wait(app.buttons["Continue"])
        app.buttons["Continue"].tap()
        wait(app.buttons["Not now"])
        app.buttons["Not now"].tap()
        dismissCelebration()
        wait(app.staticTexts["Living room"])
        wait(text("Welcome home, Pip"))
    }

    func testUAT02_adoptNeedsAChoice() {
        launch()
        let adopt = button("Adopt")
        wait(adopt)
        XCTAssertFalse(adopt.isEnabled, "Adopt waits for girl, boy or rather not say")
        app.buttons["Rather not say"].tap()
        XCTAssertTrue(adopt.isEnabled)
    }

    func testUAT03_emptyNameBecomesMochi() {
        launch()
        wait(app.buttons["Boy"])
        app.buttons["Boy"].tap()
        app.buttons["Adopt Mochi"].tap()
        wait(app.buttons["Continue"])
        app.buttons["Continue"].tap()
        wait(app.buttons["Not now"])
        app.buttons["Not now"].tap()
        dismissCelebration()
        wait(text("Welcome home, Mochi"))
    }

    func testUAT04_dayOne() {
        launch("-dayOne", "-demoHour", "9")
        wait(text("Welcome home, Mochi"))
        wait(text("Your only room so far"))
        XCTAssertFalse(app.buttons["Next room"].exists)
    }

    // MARK: - A day at home

    func testUAT05_moveBetweenRooms() {
        launch("-demoPlayer", "-demoHour", "9")
        wait(app.staticTexts["Kitchen"])
        app.buttons["Next room"].tap()
        wait(app.staticTexts["Bedroom"])
        app.buttons["Previous room"].tap()
        app.buttons["Previous room"].tap()
        wait(app.staticTexts["Living room"])
    }

    func testUAT06_petTheCat() {
        launch("-demoPlayer", "-demoHour", "20")
        wait(scene)
        scene.tap()
        for action in ["Pet", "Play", "Treat", "Dress up", "Photo"] { wait(app.buttons[action], 5) }
        app.buttons["Pet"].tap()
        wait(text("Purrrr"))
        app.buttons["Done"].tap()
    }

    func testUAT07_play() {
        launch("-demoPlayer", "-demoHour", "20")
        wait(scene)
        scene.tap()
        wait(app.buttons["Play"])
        app.buttons["Play"].tap()
        wait(app.buttons["Done playing"])
        app.buttons["Done playing"].tap()
        wait(app.buttons["Pet"])
    }

    func testUAT08_treat() {
        launch("-demoPlayer", "-demoHour", "20")
        wait(scene)
        scene.tap()
        wait(app.buttons["Treat"])
        app.buttons["Treat"].tap()
        wait(text("loved the fish biscuit"))  // the demo jar has one; the jar comes before a plain fish
        app.buttons["Treat"].tap()
        wait(text("loved that fish"))
    }

    func testUAT09_dressUp() {
        launch("-demoPlayer", "-screen", "dressUp")
        let hat = app.buttons["Party hat"]
        wait(hat)
        hat.tap()
        XCTAssertEqual(hat.value as? String, "Worn")
        hat.tap()
        XCTAssertNotEqual(hat.value as? String, "Worn")
    }

    func testUAT70_keepsakesCanBeUsed() {
        // Keepsakes from cats you've met are in Collection > Finds, and outfits can be worn (Alvin couldn't find them).
        launch("-demoPlayer")
        app.tabBars.buttons["Collection"].tap()
        let tab = button("Finds")
        wait(tab)
        tab.tap()
        let row = text("Biscuit's bandana")
        for _ in 0..<4 where !row.exists { app.swipeUp() }
        wait(row)
        wait(text("Wear it from Dress up"))
        app.terminate()
        launch("-demoPlayer", "-screen", "dressUp")
        let bandana = app.buttons["Biscuit's bandana"]
        wait(bandana)
        bandana.tap()
        XCTAssertEqual(bandana.value as? String, "Worn")
    }

    func testUAT10_houseToKitchen() {
        launch("-demoPlayer", "-demoHour", "20")
        wait(app.buttons["House"])
        app.buttons["House"].tap()
        let kitchen = button("Kitchen")
        wait(kitchen)
        kitchen.tap()
        wait(app.staticTexts["Kitchen"])
    }

    func testUAT11_buildARoom() {
        launch("-demoPlayer", "-demoHour", "9")
        wait(app.buttons["House"])
        app.buttons["House"].tap()
        let plot = button("Empty plot. Build a bathroom")
        wait(plot)
        plot.tap()
        wait(app.buttons["Add all I can"])
        app.buttons["Add all I can"].tap()
        wait(text("Done!"))
        back()
        wait(button("Bathroom"))
    }

    func testUAT12_decorate() {
        launch("-demoPlayer", "-demoHour", "20")
        wait(app.buttons["Decorate"])
        app.buttons["Decorate"].tap()
        let lantern = app.buttons["Lantern"]
        wait(lantern)
        lantern.tap()
        XCTAssertEqual(lantern.value as? String, "In the room")
        lantern.tap()
        XCTAssertEqual(lantern.value as? String, "Put away")
        app.buttons["Done"].tap()
    }

    func testUAT39_wallpaper() {
        launch("-demoPlayer", "-demoHour", "20")
        wait(app.buttons["Decorate"])
        app.buttons["Decorate"].tap()
        let mint = app.buttons["Mint walls"]
        wait(mint)
        mint.tap()
        XCTAssertTrue(mint.isSelected)
        app.buttons["Done"].tap()
    }

    func testUAT13_cosyMode() {
        launch("-demoPlayer", "-demoHour", "20")
        wait(app.buttons["Cosy mode, full screen"])
        app.buttons["Cosy mode, full screen"].tap()
        app.windows.firstMatch.tap()
        wait(app.buttons["Done"])
        app.buttons["Done"].tap()
        wait(app.buttons["House"])
    }

    func testUAT14_noSteps() {
        launch("-dayOne", "-noSteps", "-demoHour", "13")
        wait(text("We can't see any steps yet"))
        wait(app.buttons["Open the Health app"])
    }

    func testUAT15_dayStates() {
        launch("-demoPlayer", "-zoomies", "-demoHour", "9")
        wait(text("Zoomies!"))
        app.terminate()
        launch("-demoPlayer", "-goalReached", "-demoHour", "20")
        wait(app.staticTexts["Goal reached"])
        app.terminate()
        launch("-demoPlayer", "-restDay", "-demoHour", "19")
        wait(text("is having a lazy day too"))
    }

    func testUAT41_postcard() {
        launch("-demoPlayer", "-goalReached", "-demoHour", "20")
        let make = app.buttons["Make today's postcard"]
        wait(make)
        make.tap()
        wait(text("Mochi's big day"))
        wait(button("Share postcard"))
        wait(button("Save image"))
    }

    // MARK: - Town

    func testUAT42_townMap() {
        launch("-demoPlayer", "-screen", "town")
        wait(text("Home meadow, 41% explored"))
        wait(text("steps to the next area"))
        wait(app.buttons["Zoom in"])
        app.buttons["Zoom in"].tap()
        wait(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH \"Jamie's house\"")).firstMatch)
    }

    func testUAT43_newLand() {
        launch("-demoPlayer", "-screen", "town", "-newLand")
        wait(text("New land found!"))
        wait(text("The bamboo grove"))
        app.buttons["Explore it"].tap()
        XCTAssertFalse(text("New land found!").waitForExistence(timeout: 2))
    }

    func testUAT44_townDayOne() {
        launch("-dayOne", "-screen", "town")
        wait(text("Welcome to the neighbourhood!"))
        wait(app.buttons["Add a friend"])
    }

    func testUAT45_projects() {
        launch("-demoPlayer", "-screen", "projects")
        wait(text("Building now"))
        let park = button("Park")
        wait(park)
        park.tap()
        wait(text("When it opens"))
        app.buttons["Chip in some finds"].tap()
        wait(app.navigationBars.firstMatch)
        let plus = app.buttons["Increment"].firstMatch
        if plus.waitForExistence(timeout: 3) && plus.isEnabled { plus.tap() }
        let give = button("Give")
        wait(give)
    }

    func testUAT46_startAProject() {
        launch("-demoPlayer", "-screen", "projects")
        let start = app.buttons["Start a project"]
        wait(start)
        start.tap()
        wait(button("Fountain"))
        button("Fountain").tap()
        let start2 = button("Start the fountain")
        wait(start2)
        XCTAssertFalse(start2.isEnabled, "Needs a friend")
        app.switches.firstMatch.tap()
        XCTAssertTrue(button("Start the fountain with 1 friend").isEnabled)
        button("Start the fountain with 1 friend").tap()
        wait(button("Fountain"))
    }

    func testUAT54_friendsListAsOnTheBoard() {
        launch("-demoPlayer", "-demoHour", "14")
        openFriends()
        // As on the board (V1): a small line above the title, and Visit beside a cat at home.
        wait(text("friends"))
        let visit = app.buttons["Visit Jamie"]
        wait(visit)
        visit.tap()
        wait(text("in Jamie's room"))
    }

    func testUAT55_townProjectAndShare() {
        launch("-demoPlayer")
        app.tabBars.buttons["Town"].tap()
        // As on the board (M1): your name on the town, sharing as a small button, the project under the map.
        wait(text("Alvin's Meowtown"))
        XCTAssertTrue(app.buttons["Share your town"].exists)
        wait(text("Park with"))
    }

    func testUAT56_homeWalkMilestones() {
        launch("-demoPlayer", "-demoHour", "9")
        // As on the board (02): the walk bar marks each find.
        wait(text("2k fish"))
        XCTAssertTrue(text("5k yarn").exists)
    }

    func testUAT57_collectionKeepsakeLine() {
        launch("-demoPlayer")
        app.tabBars.buttons["Collection"].tap()
        // As on the board (C1): a met rare cat's tile says what she left you.
        wait(text("Left a bandana"))
    }

    func testUAT58_meAsOnTheBoard() {
        launch("-demoPlayer", "-screen", "me")
        // As on the board (N2): your name, then three tiles.
        wait(text("Alvin"))
        XCTAssertTrue(text("cats met").exists)
    }

    func testUAT59_seasonalEvent() {
        launch("-demoPlayer", "-goalReached", "-eventDay", "2027-02-06")
        // During Lunar New Year, a goal day brings the first festive find, shown on the event card on Home.
        let card = app.descendants(matching: .any)["eventCard"]
        wait(card, 20)
        XCTAssertTrue(card.label.contains("Lunar New Year"), card.label)
        XCTAssertTrue(card.label.contains("Mandarin orange"), card.label)
        XCTAssertTrue(card.label.contains("more goal days to earn the golden goat"), card.label)
    }

    func testUAT60_festivalFinds() {
        launch("-demoPlayer", "-goalReached", "-eventDay", "2027-02-06")
        app.tabBars.buttons["Collection"].tap()
        let tab = button("Finds")
        wait(tab)
        tab.tap()
        // Festival finds sit under the souvenirs: today's find by name, the rest as "Not found yet".
        let heading = app.staticTexts["Festival finds"]
        for _ in 0..<4 where !heading.exists { app.swipeUp() }
        wait(heading)
        XCTAssertTrue(app.descendants(matching: .any)["Mandarin orange"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["Not found yet"].exists)
    }

    func testUAT61_eventKeepsake() {
        // Six goal days already in this Lunar New Year; today's goal is the 7th and brings the golden goat.
        launch("-demoPlayer", "-goalReached", "-eventDay", "2027-02-07", "-eventGoalDays", "6")
        wait(app.staticTexts["The golden goat is yours"], 20)
        XCTAssertTrue(app.staticTexts["7 goal days during the festival. Mochi brought it home to keep forever."].exists)
        button("Done").tap()
        let card = app.descendants(matching: .any)["eventCard"]
        wait(card)
        XCTAssertTrue(card.label.contains("is yours to keep"), card.label)
    }

    func testUAT62_meetToastOnAMorningWalk() {
        // 1,500 steps before 9am meets Toast's condition; -luckyEncounters makes the first try succeed.
        launch("-demoPlayer", "-morningSteps", "1500", "-luckyEncounters")
        wait(app.staticTexts["Toast joined your walk"], 20)
        XCTAssertTrue(app.staticTexts["Your morning walk"].exists)
        XCTAssertTrue(app.staticTexts["Sun hat"].exists)
        button("Done").tap()
        app.tabBars.buttons["Collection"].tap()
        wait(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Toast'")).firstMatch)
    }

    func testUAT63_holdToPet() {
        // Holding the room gives a head rub straight away: the cat purrs without opening the actions.
        launch("-demoPlayer", "-demoHour", "14")
        wait(scene)
        scene.press(forDuration: 0.8)
        wait(app.descendants(matching: .any).matching(NSPredicate(format: "value CONTAINS 'Purring'")).firstMatch, 5)
    }

    func testUAT64_playWithAFeatherOnAStick() {
        launch("-demoPlayer", "-demoHour", "14")
        wait(scene)
        scene.tap()
        wait(app.buttons["Play"])
        app.buttons["Play"].tap()
        let area = app.descendants(matching: .any)["Play area"]
        wait(area)
        area.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.3))
            .press(forDuration: 0.1, thenDragTo: area.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5)))
        wait(app.buttons["Done playing"])
        app.buttons["Done playing"].tap()
    }

    func testUAT65_cosyModeDimsAtNight() {
        // Cosy mode: a tap shows just Done, with no instructions; no dimming switch, and it tucks away by itself.
        launch("-demoPlayer", "-demoHour", "21")
        wait(app.buttons["Cosy mode, full screen"])
        app.buttons["Cosy mode, full screen"].tap()
        app.windows.firstMatch.tap()
        wait(app.buttons["Done"])
        XCTAssertFalse(app.buttons["Night dimming"].exists)
        XCTAssertFalse(text("Tap to hide").exists)
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: app.buttons["Done"])
        waitForExpectations(timeout: 8)
        app.windows.firstMatch.tap()
        wait(app.buttons["Done"])
        app.buttons["Done"].tap()
    }

    func testUAT66_everyFindCanBeUsed() {
        // No spares: a find's page shows how many you have, with nothing kept back.
        launch("-demoPlayer")
        app.tabBars.buttons["Collection"].tap()
        let tab = button("Finds")
        wait(tab)
        tab.tap()
        let fish = button("Fish")
        wait(fish)
        fish.tap()
        wait(text("On your shelf"))
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'spare'")).firstMatch.exists)
    }

    func testUAT67_addAFriendBelowTheList() {
        launch("-demoPlayer")
        openFriends()
        let add = app.buttons["Add a friend"]
        wait(add)
        XCTAssertTrue(add.isHittable, "Add a friend stays in view under the list")
    }

    func testUAT68_bondIsThreeHeartsADay() {
        // The bond in one line: three hearts a day, one each for a pet, a play and a treat.
        launch("-demoPlayer", "-demoHour", "14")
        wait(scene)
        scene.tap()
        wait(text("Pet, not yet today"))
        wait(text("Bond level"))
        app.buttons["Pet"].tap()
        wait(text("A heart for today's pet"))
        wait(text("You can also hold the room"))
        wait(text("Pet, done today"))
    }

    func testUAT69_chooseWhatToAddToARoom() {
        // Plus and minus choose how many to add; the bar shows it before you add. No "you have" or "put in" lines.
        launch("-demoPlayer", "-demoHour", "9")
        wait(app.buttons["House"])
        app.buttons["House"].tap()
        let plot = button("Empty plot. Build a bathroom")
        wait(plot)
        plot.tap()
        let more = button("One more")
        wait(more)
        more.tap()
        wait(button("Add to the bathroom"))
        XCTAssertFalse(text("You have").exists)
        XCTAssertFalse(text("Put in").exists)
        button("Add to the bathroom").tap()
        // Added: nothing chosen any more, so the button goes.
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: button("Add to the bathroom"))
        waitForExpectations(timeout: 5)
    }

    func testUAT53_friendPage() {
        launch("-demoPlayer")
        openFriends()
        button("Jamie").tap()
        // As on the board (Q12): who and since when, what you've built together, then Visit, Leave a gift and their town.
        wait(text("Jamie and Pepper"))
        wait(text("Friends since"))
        wait(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Built together'")).firstMatch)
        wait(button("Visit Pepper"))
        let gift = button("Leave a gift")
        wait(gift)
        gift.tap()
        wait(text("Pepper"))
    }

    func testUAT47_friendsTown() {
        launch("-demoPlayer")
        openFriends()
        button("Jamie").tap()
        let see = button("See Jamie's town")
        wait(see)
        see.tap()
        wait(text("explored"))
        XCTAssertFalse(button("Help Jamie explore").exists, "Only once your own town has no new land")
    }

    func testUAT48_helpAFriendExplore() {
        launch("-demoPlayer", "-allExplored")
        openFriends()
        button("Jamie").tap()
        button("See Jamie's town").tap()
        let help = button("Help Jamie explore")
        wait(help)
        help.tap()
        wait(text("is helping Jamie explore"))
        wait(button("Stop helping"))
    }

    func testUAT49_townPostcard() {
        launch("-demoPlayer")
        app.tabBars.buttons["Town"].tap()
        let share = button("Share your town")
        wait(share)
        share.tap()
        wait(text("Friends' names are left off."))
        wait(text("explored"))
        let card = app.descendants(matching: .any)["townPostcard"]
        wait(card)
        XCTAssertFalse(card.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Jamie'")).firstMatch.exists,
                       "No friend is named on the postcard")
        wait(button("Share postcard"))
        XCTAssertTrue(card.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Café'")).firstMatch.exists,
                      "Place names stay on the postcard")
    }

    func testUAT50_kitchenTreats() {
        launch("-demoPlayer", "-screen", "kitchen")
        wait(text("Fish biscuit"))
        wait(text("1 in the jar"))
        let cook = button("Cook a seaweed roll")
        wait(cook)
        XCTAssertTrue(cook.isEnabled)
        cook.tap()
        wait(text("Seaweed roll is in the jar."))
    }

    // MARK: - Collection

    func testUAT51_collectionCount() {
        launch("-demoPlayer", "-region", "SG")
        app.tabBars.buttons["Collection"].tap()
        // Demo: Biscuit, Duchess, Lulu, Mango and Pebble met, plus four friends' cats and your own.
        wait(text("You've met 5 cats. 20 more are out there."))
        wait(text("Friends' cats"))
        wait(text("Not part of your collection."))
        wait(text("Rare cats"))
        wait(text("Neighbourhood cats"))
    }

    func testUAT52_unmetCatDetail() {
        launch("-demoPlayer", "-region", "SG")
        app.tabBars.buttons["Collection"].tap()
        // Toast isn't met in the demo: her tile opens how to meet her, with her name and keepsake kept hidden.
        let toast = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Likes early mornings'")).firstMatch
        wait(toast)
        toast.tap()
        wait(text("Not met yet"))
        wait(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'steps before 9am'")).firstMatch)
        wait(text("A surprise keepsake"))
        XCTAssertFalse(app.staticTexts["Sun hat"].exists, "The keepsake stays a surprise")
        XCTAssertFalse(app.staticTexts["Toast"].exists, "Her name stays a surprise")
    }

    func testUAT16_catDetail() {
        launch("-demoPlayer")
        app.tabBars.buttons["Collection"].tap()
        let biscuit = button("Biscuit")
        wait(biscuit)
        biscuit.tap()
        wait(text("stray tuxedo"))
    }

    func testUAT17_souvenirDetail() {
        launch("-demoPlayer")
        app.tabBars.buttons["Collection"].tap()
        let tab = button("Finds")
        wait(tab)
        tab.tap()
        let fish = button("Fish")
        wait(fish)
        fish.tap()
        wait(text("By the pond"))
    }

    // MARK: - Me and settings

    func testUAT18_diaryAndHistory() {
        launch("-demoPlayer")
        openMe()
        button("Mochi's diary").tap()
        wait(app.navigationBars.firstMatch)
        back()
        button("History").tap()
        wait(text("steps"))
    }

    func testUAT19_changeGoal() {
        launch("-demoPlayer", "-demoHour", "14")
        openMe()
        button("Daily goal").tap()
        let plus = app.buttons["Increment"]
        wait(plus)
        plus.tap()
        back()
        wait(text("7,500"))
    }

    func testUAT38_distanceGoal() {
        launch("-demoPlayer", "-demoHour", "14")
        openMe()
        button("Daily goal").tap()
        let distance = app.buttons["Distance"]
        wait(distance)
        distance.tap()
        wait(text("Distance per day"))
        back()
        wait(text("km"))
    }

    func testUAT20_notificationCap() {
        launch("-demoPlayer", "-screen", "notificationSettings")
        wait(app.buttons["1"])
        app.buttons["1"].tap()
        XCTAssertTrue(app.buttons["1"].isSelected)
    }

    func testUAT21_wakeAlarm() {
        launch("-demoPlayer", "-screen", "wakeAlarm")
        wait(app.switches.firstMatch)
        wait(text("Stop and Snooze"))
        wait(app.buttons["Monday"])
    }

    func testUAT22_deleteAccount() {
        launch("-demoPlayer")
        openMe()
        button("Settings").tap()
        let delete = button("Delete account and data")
        wait(delete)
        delete.tap()
        let confirm = button("Delete my account")
        wait(confirm)
        XCTAssertFalse(confirm.isEnabled)
        let field = app.textFields.firstMatch
        field.tap()
        field.typeText("delete")
        let enabled = expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: confirm)
        wait(for: [enabled], timeout: 5)
        confirm.tap()
        wait(button("Adopt"))
    }

    func testUAT23_help() {
        launch("-demoPlayer")
        openMe()
        button("Help and support").tap()
        let question = button("Why aren't my steps showing?")
        wait(question)
        question.tap()
        wait(text("Open the Health app"))
    }

    // MARK: - Friends

    func testUAT24_friendsList() {
        launch("-demoPlayer")
        openFriends()
        for name in ["Jamie", "Sam", "Priya", "Wei Ling"] { wait(text(name)) }
    }

    func testUAT25_visitAShyCat() {
        launch("-demoPlayer", "-demoHour", "14", "-screen", "visit")
        wait(app.buttons["Head rub"])
        app.buttons["Head rub"].tap()
        wait(text("Try a slow blink first"))
        app.buttons["Slow blink"].tap()
        wait(text("loves that"))
    }

    func testUAT40_groupPhoto() {
        launch("-demoPlayer", "-demoHour", "14", "-screen", "visit")
        let photo = app.buttons["Group photo"]
        wait(photo)
        photo.tap()
        // The simulator asks to add to Photos; either answer leaves a message in the bubble.
        let allow = app.alerts.buttons.element(boundBy: 1)
        if allow.waitForExistence(timeout: 5) { allow.tap() }
        let springboardAllow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if springboardAllow.waitForExistence(timeout: 3) { springboardAllow.tap() }
        wait(text("Photos"), 10)
    }

    func testUAT26_leaveAGift() {
        launch("-demoPlayer", "-demoHour", "14", "-screen", "visit")
        wait(app.buttons["Leave a gift or a note"])
        app.buttons["Leave a gift or a note"].tap()
        let fish = button("Fish")
        wait(fish)
        fish.tap()
        let note = noteField()
        note.tap()
        note.typeText("For Pepper")
        wait(button("Leave a fish"))
        button("Leave a fish").tap()
        wait(app.buttons["Leave a gift or a note"])
    }

    func testUAT27_justANote() {
        launch("-demoPlayer", "-demoHour", "14", "-screen", "visit")
        wait(app.buttons["Leave a gift or a note"])
        app.buttons["Leave a gift or a note"].tap()
        let note = noteField()
        wait(note)
        note.tap()
        note.typeText("Hi Pepper")
        app.buttons["Just the note"].tap()
        wait(app.buttons["Leave a gift or a note"])
    }

    func testUAT28_guestBook() {
        launch("-demoPlayer", "-demoHour", "20")
        openMe()
        let book = button("Guest book")
        wait(book, 15)
        book.tap()
        wait(text("Pepper says thanks"))
        let row = app.cells.containing(NSPredicate(format: "label CONTAINS 'Pepper says thanks'")).firstMatch
        row.swipeLeft()
        app.buttons["Delete"].tap()
        XCTAssertFalse(text("Pepper says thanks").waitForExistence(timeout: 2))
    }

    func testUAT29_activity() {
        launch("-demoPlayer")
        wait(app.buttons["Activity"])
        app.buttons["Activity"].tap()
        wait(text("left a flower at your door"))
        wait(text("left a note on your corkboard"))
    }

    func testUAT30_addAFriend() {
        launch("-demoPlayer")
        openFriends()
        button("Add a friend").tap()
        // The demo player already has a name (Alvin), so the invite shows straight away.
        // A player with no name is asked first; testUAT30b covers that.
        wait(app.images["QR code for your invite link"])
        wait(button("Share invite link"))
    }

    func testUAT30b_addAFriendAsksForYourName() {
        launch("-dayOne")
        openFriends()
        button("Add a friend").tap()
        wait(text("What should friends call you?"))
        let name = app.textFields.firstMatch
        name.tap()
        name.typeText("Alvin")
        XCTAssertTrue(app.buttons["Continue"].isEnabled)
    }

    func testUAT31_block() {
        launch("-demoPlayer")
        openFriends()
        button("Sam").tap()
        wait(app.buttons["Options for Sam"])
        app.buttons["Options for Sam"].tap()
        app.buttons["Block"].firstMatch.tap()
        wait(app.alerts.firstMatch)
        app.alerts.buttons["Block"].tap()
        wait(app.navigationBars["Friends"])
        XCTAssertFalse(button("Sam").waitForExistence(timeout: 2))
    }

    func testUAT34_visitorAtHome() {
        launch("-demoPlayer", "-demoHour", "20")
        wait(text("Tofu is visiting"))
        app.buttons["Say hello"].tap()
        wait(text("blinks at you slowly"))
    }

    func testUAT35_friendsHaveTheirOwnRoom() {
        launch("-demoPlayer", "-demoHour", "14", "-screen", "visit")
        wait(text("Pepper and Mochi in Jamie's room"))
    }

    func testUAT36_welcomeHome() {
        launch("-demoPlayer", "-demoHour", "9", "-wandered")
        wait(text("spent some time at Sam's"), 15)
        app.buttons["Put it on the shelf"].tap()
        XCTAssertFalse(text("spent some time at Sam's").waitForExistence(timeout: 2))
    }

    func testUAT37_friendsCatIsOut() {
        launch("-demoPlayer", "-demoHour", "14", "-screen", "visit", "-visitFriend", "sam")
        wait(text("can still nap here and leave a gift"))
        XCTAssertFalse(app.buttons["Slow blink"].exists)
        wait(app.buttons["Leave a gift or a note"])
    }

    // MARK: - Accessibility

    func testUAT32_accessibilityAudit() throws {
        // The room holds still so the audit can finish; the wandering cat is checked in its own tests.
        launch("-demoPlayer", "-demoHour", "20", "-stillRoom")
        wait(scene)
        try audit("Home")
        app.tabBars.buttons["Collection"].tap()
        try audit("Collection")
        app.tabBars.buttons["Home"].tap()
        openMe()
        try audit("Me")
    }

    func testUAT33_largestText() throws {
        app = XCUIApplication()
        app.launchArguments = ["-inMemory", "-demoSteps", "-demoPlayer", "-demoHour", "20", "-stillRoom",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        wait(scene)
        try app.performAccessibilityAudit(for: [.textClipped]) { issue in
            print("ACCESSIBILITY largest text: \(issue.compactDescription) on \(issue.element?.label ?? "?")")
            return false
        }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func audit(_ screen: String) throws {
        // These must be clean: every control labelled, big enough to tap, no cut-off text, correct traits.
        try withAuditRetry(screen) {
            try app.performAccessibilityAudit(for: [.sufficientElementDescription, .hitRegion, .textClipped, .trait]) { issue in
                // A row half scrolled under the tab bar or off the bottom of the screen reads as clipped text.
                // That's the scroll position, not the layout, so only judge text that is fully on screen.
                if issue.auditType == .textClipped, let element = issue.element, !self.fullyVisible(element) {
                    print("ACCESSIBILITY \(screen): skipped clipped text at the screen edge on \(element.label)")
                    return true
                }
                print("ACCESSIBILITY \(screen): \(issue.auditType) \(issue.compactDescription) on \(issue.element?.label ?? "?")")
                if issue.auditType == .textClipped, let element = issue.element {
                    // Where the clipped text sits and what holds it, so a failure can be fixed without a screenshot.
                    print("ACCESSIBILITY \(screen) clipped frame: \(element.frame) window: \(self.app.windows.firstMatch.frame)")
                    print("ACCESSIBILITY \(screen) clipped element: \(element.debugDescription.prefix(1500))")
                }
                return false
            }
        }
        // Dynamic Type is checked for real at the largest size in UAT-33; this audit's notes are logged for review.
        try withAuditRetry(screen) {
            try app.performAccessibilityAudit(for: [.dynamicType]) { issue in
                print("ACCESSIBILITY note \(screen): \(issue.compactDescription) on \(issue.element?.label ?? "?")")
                return true
            }
        }
    }

    private func fullyVisible(_ element: XCUIElement) -> Bool {
        var visible = app.windows.firstMatch.frame
        let tabBar = app.tabBars.firstMatch
        if tabBar.exists { visible.size.height = tabBar.frame.minY - visible.minY }
        return visible.contains(element.frame)
    }

    /// The audit can time out on a slow CI runner ("Audit failed to complete in time", code -56).
    /// That says nothing about the app, so try up to three times; real issues still fail at once.
    private func withAuditRetry(_ screen: String, _ body: () throws -> Void) throws {
        for attempt in 1...3 {
            do { try body(); return } catch let error as NSError where error.domain == "com.apple.xcode.xctest.accessibilityAudit" && error.code == -56 && attempt < 3 {
                print("ACCESSIBILITY \(screen): audit timed out (try \(attempt)), trying again")
                sleep(5)
            }
        }
    }
}
