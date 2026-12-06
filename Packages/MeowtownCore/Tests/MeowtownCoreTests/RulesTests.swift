import XCTest
@testable import MeowtownCore

final class StepsTests: XCTestCase {
    func testSuggestedGoal() {
        XCTAssertEqual(DailyGoal.suggested(fromRecentDailyTotals: []).target, 5_000)
        XCTAssertEqual(DailyGoal.suggested(fromRecentDailyTotals: [6_300, 6_500]).target, 6_500)
        XCTAssertEqual(DailyGoal.suggested(fromRecentDailyTotals: [1_000, 1_200]).target, 3_000)
        XCTAssertEqual(DailyGoal.suggested(fromRecentDailyTotals: [0, 7_000]).target, 7_000)
    }

    func testDefaultFindSchedule() {
        let s = FindSchedule.make(goal: 7_000, spreadAcrossGoal: false)
        XCTAssertEqual(s.thresholds.map(\.steps), [2_000, 5_000, 7_000])
        XCTAssertEqual(s.crossed(from: 1_900, to: 5_100).map(\.reward), [.fish, .yarn])
        XCTAssertEqual(s.next(after: 5_000)?.steps, 7_000)
        XCTAssertNil(s.next(after: 7_000))
    }

    func testBonusFindsAfterTheGoal() {
        let s = FindSchedule.make(goal: 7_000, spreadAcrossGoal: false).withBonus(goal: 7_000, day: 2)
        XCTAssertEqual(s.thresholds.map(\.steps), [2_000, 5_000, 7_000], "The bar up to the goal is unchanged")
        XCTAssertEqual(s.bonus.map(\.steps), [10_000, 13_000])
        XCTAssertEqual(s.next(after: 7_000)?.steps, 10_000)
        XCTAssertNil(s.next(after: 13_000), "Two bonus finds a day at most")
        XCTAssertEqual(s.crossed(from: 6_000, to: 20_000).count, 3)
        for find in s.bonus { XCTAssertTrue(FindSchedule.bonusKinds.contains(find.reward ?? .wood), "Only light finds") }
        XCTAssertNotEqual(s.bonus.map(\.reward), FindSchedule.make(goal: 7_000, spreadAcrossGoal: false).withBonus(goal: 7_000, day: 3).bonus.map(\.reward))
    }

    func testSmallGoalSkipsLaterThresholds() {
        let s = FindSchedule.make(goal: 4_000, spreadAcrossGoal: false)
        XCTAssertEqual(s.thresholds.map(\.steps), [2_000, 4_000])
    }

    func testSpreadSchedule() {
        let s = FindSchedule.make(goal: 10_000, spreadAcrossGoal: true)
        XCTAssertEqual(s.thresholds.map(\.steps), [3_000, 7_000, 10_000])
    }

    func testZoomiesDoubleRunning() {
        XCTAssertEqual(findSteps(walking: 1_000, running: 500), 2_000)
    }
}

final class ShelfAndProjectTests: XCTestCase {
    func testEveryFindCanBeUsed() {
        var shelf = Shelf()
        shelf.add(.fish, count: 4)
        XCTAssertEqual(shelf.available(of: .fish), 4)
        XCTAssertFalse(shelf.use(.fish, count: 5))
        XCTAssertTrue(shelf.use(.fish, count: 4))
        XCTAssertEqual(shelf.count(of: .fish), 0)
    }

    func testChipInTakesOnlyWhatIsNeeded() {
        var shelf = Shelf()
        shelf.add(.fish, count: 5)
        var park = Project(id: "park", building: "Park", builders: ["alvin", "jamie"], needs: [.fish: 3])
        XCTAssertEqual(park.chipIn(by: "alvin", kind: .fish, count: 10, from: &shelf), 3)
        XCTAssertEqual(shelf.count(of: .fish), 2)
        XCTAssertTrue(park.isFinished)
        XCTAssertEqual(park.percentDone, 100)
        XCTAssertEqual(park.contributors, ["alvin"])
    }

    func testOutsidersCannotChipIn() {
        var shelf = Shelf()
        shelf.add(.leaf, count: 3)
        var park = Project(id: "park", building: "Park", builders: ["alvin"], needs: [.leaf: 2])
        XCTAssertEqual(park.chipIn(by: "stranger", kind: .leaf, count: 2, from: &shelf), 0)
        XCTAssertEqual(shelf.count(of: .leaf), 3)
    }
}

final class MochiTests: XCTestCase {
    func testBondNeverDrops() {
        var bond = Bond()
        bond.add(10)
        bond.add(-100)
        XCTAssertEqual(bond.points, 10)
        XCTAssertEqual(bond.level, 2)
    }

    func testBondLevelFour() {
        XCTAssertEqual(Bond(points: 50).levelName, "Best buddies")
        XCTAssertEqual(Bond(points: 90).level, 5)
    }

    func testPlayEnergyRefills() {
        var energy = PlayEnergy(plays: 0)
        energy.addSteps(2_500)
        XCTAssertEqual(energy.plays, 2)
        energy.addSteps(5_000)
        XCTAssertEqual(energy.plays, 3)
        XCTAssertTrue(energy.play())
        XCTAssertEqual(energy.plays, 2)
    }

    func testStreakSurvivesOneRestDay() {
        XCTAssertEqual(Streak.current(daysMetGoal: [true, true, false, true]), 3)
        XCTAssertEqual(Streak.current(daysMetGoal: [true, true, false, false, true]), 1)
    }

    func testDailyRhythm() {
        let all: [RoomKind] = [.livingRoom, .kitchen, .bedroom]
        XCTAssertEqual(DailyRhythm.room(atHour: 8, available: all), .kitchen)
        XCTAssertEqual(DailyRhythm.room(atHour: 14, available: all), .bedroom)
        XCTAssertEqual(DailyRhythm.room(atHour: 20, available: all), .livingRoom)
        XCTAssertEqual(DailyRhythm.room(atHour: 8, available: [.livingRoom]), .livingRoom)
    }

    func testWordingFollowsSex() {
        XCTAssertEqual(CatSex.girl.subject, "she")
        XCTAssertEqual(CatSex.ratherNotSay.possessive, "their")
    }
}

final class TownTests: XCTestCase {
    func testSeatsAndVisits() {
        var living = Room.startingHouse[0]
        XCTAssertEqual(living.guestSeats, 3)
        living.items.append(RoomItem(id: "perch", name: "Window perch", seats: 1))
        living.items.append(RoomItem(id: "lantern", name: "Lantern"))
        XCTAssertEqual(living.guestSeats, 4)
        XCTAssertTrue(Visits.canArrive(guestsNow: 3, seats: 4, hour: 15))
        XCTAssertFalse(Visits.canArrive(guestsNow: 4, seats: 4, hour: 15))
        XCTAssertFalse(Visits.canArrive(guestsNow: 0, seats: 4, hour: 23))
        XCTAssertTrue(Visits.isParty(guests: 3))
    }

    func testNeighbourhoodWalking() {
        var meadow = Neighbourhood(id: "meadow", name: "Home meadow", areas: [
            LandArea(id: "a", name: "Pond", stepsToClear: 2_000),
            LandArea(id: "b", name: "Bamboo grove", stepsToClear: 2_000),
        ])
        let result = meadow.walk(3_000)
        XCTAssertEqual(result.cleared, ["a"])
        XCTAssertEqual(result.leftover, 0)
        XCTAssertEqual(meadow.percentExplored, 75)
        XCTAssertEqual(meadow.nextArea?.stepsLeft, 1_000)
        let more = meadow.walk(1_500)
        XCTAssertEqual(more.leftover, 500)
        XCTAssertTrue(meadow.isComplete)
    }
}

final class SpriteTests: XCTestCase {
    func testGridsAreRectangular() {
        for grid in [SpriteGrids.sit, SpriteGrids.walk, SpriteGrids.sleep, SpriteGrids.head] {
            let widths = Set(grid.map(\.count))
            XCTAssertEqual(widths.count, 1)
        }
        XCTAssertEqual(SpriteGrids.sit.count, 16)
        XCTAssertEqual(SpriteGrids.sit[0].count, 17)
    }
}

final class OutfitTests: XCTestCase {
    func testOutfitsEarnedByWalking() {
        let none = OutfitRules.earned(by: WalkingRecord(dailySteps: [3_000], bestStreak: 1, walkedInDecember: false))
        XCTAssertEqual(none, [.bellCollar])
        let lots = OutfitRules.earned(by: WalkingRecord(dailySteps: Array(repeating: 10_500, count: 10), bestStreak: 7, walkedInDecember: true))
        XCTAssertEqual(lots, Set(Outfit.allCases.filter { !$0.isKeepsake }))
    }

    func testOutfitPixelsSitOnTheGrid() {
        for outfit in Outfit.allCases {
            for p in outfit.pixels {
                XCTAssertTrue((0..<17).contains(p.x), "\(outfit) x \(p.x)")
                XCTAssertTrue((-4..<16).contains(p.y), "\(outfit) y \(p.y)")
            }
        }
    }

    func testDollhouseFitsItsGrid() {
        for r in SceneArt.dollhouse {
            XCTAssertLessThanOrEqual(r.x + r.w, SceneArt.width)
            XCTAssertLessThanOrEqual(r.y + r.h, SceneArt.dollhouseHeight)
        }
    }
}

final class DiaryTests: XCTestCase {
    func testQuietDay() {
        let lines = DiaryWriter.lines(for: .init(steps: 0, goal: 7_000, finds: []))
        XCTAssertEqual(lines.count, 1)
    }

    func testBusyDay() {
        let lines = DiaryWriter.lines(for: .init(steps: 7_240, goal: 7_000, finds: [.fish, .yarn], visitors: ["Pepper"]))
        XCTAssertTrue(lines[0].contains("a fish"))
        XCTAssertTrue(lines.contains { $0.contains("yarn") })
        XCTAssertTrue(lines.contains { $0.contains("Pepper") })
        XCTAssertTrue(lines.last?.contains("oal") == true)
    }

    func testArticles() {
        let lines = DiaryWriter.lines(for: .init(steps: 100, goal: 7_000, finds: [.goldenBell]))
        XCTAssertTrue(lines[0].contains("a golden bell"))
    }
}

final class NoticeTests: XCTestCase {
    func testCapIsRespected() {
        var budget = NoticeBudget(cap: 1)
        XCTAssertTrue(budget.allows(.find, hour: 10))
        budget.record(.find)
        XCTAssertFalse(budget.allows(.find, hour: 10))
        XCTAssertFalse(budget.allows(.eveningNudge, hour: 19))
    }

    func testOnlyOneEveningNudge() {
        var budget = NoticeBudget(cap: 5)
        budget.record(.eveningNudge)
        XCTAssertFalse(budget.allows(.eveningNudge, hour: 19))
        XCTAssertTrue(budget.allows(.find, hour: 19))
    }

    func testNothingOvernight() {
        let budget = NoticeBudget(cap: 5)
        XCTAssertFalse(budget.allows(.find, hour: 23))
        XCTAssertFalse(budget.allows(.find, hour: 3))
        XCTAssertTrue(budget.allows(.find, hour: 7))
        XCTAssertFalse(budget.allows(.find, hour: 22))
    }

    func testUnknownCapFallsBackToThree() {
        XCTAssertEqual(NoticeBudget(cap: 9).cap, 3)
    }

    func testEveningNudgeOnlyWhenClose() {
        XCTAssertTrue(EveningNudge.shouldNudge(steps: 5_000, goal: 7_000, hour: 19))
        XCTAssertFalse(EveningNudge.shouldNudge(steps: 3_000, goal: 7_000, hour: 19))
        XCTAssertFalse(EveningNudge.shouldNudge(steps: 7_000, goal: 7_000, hour: 19))
        XCTAssertFalse(EveningNudge.shouldNudge(steps: 6_000, goal: 7_000, hour: 15))
        XCTAssertFalse(EveningNudge.shouldNudge(steps: 6_000, goal: 7_000, hour: 21))
    }

    func testWakeAlarmClampsValues() {
        let alarm = WakeAlarm(isOn: true, hour: 30, minute: -5, weekdays: [0, 2, 9])
        XCTAssertEqual(alarm.hour, 23)
        XCTAssertEqual(alarm.minute, 0)
        XCTAssertEqual(alarm.weekdays, [2])
    }
}

final class RoomTests: XCTestCase {
    func testEveryRoomButTheLivingRoomHasARecipe() {
        for kind in RoomKind.allCases where kind != .livingRoom {
            XCTAssertNotNil(RoomRecipes.recipe(for: kind), "\(kind) needs a recipe")
        }
        XCTAssertNil(RoomRecipes.recipe(for: .livingRoom))
    }

    func testChipInUsesEveryFind() {
        var shelf = Shelf()
        shelf.add(.fish, count: 3)
        shelf.add(.yarn, count: 1)
        var build = RoomBuild(kind: .kitchen)
        let used = build.chipIn(from: &shelf)
        XCTAssertEqual(used[.fish], 3)
        XCTAssertEqual(used[.yarn], 1)
        XCTAssertEqual(shelf.count(of: .fish), 0)
        XCTAssertFalse(build.isComplete)
        XCTAssertEqual(build.stillNeeded(.fish), 1)
    }

    func testChipInTheAmountsYouChoose() {
        var shelf = Shelf()
        shelf.add(.fish, count: 3)
        shelf.add(.yarn, count: 5)
        var build = RoomBuild(kind: .kitchen)
        let used = build.chipIn([.fish: 1, .yarn: 9], from: &shelf)
        XCTAssertEqual(used[.fish], 1)
        XCTAssertEqual(used[.yarn], 2, "Never more than the room still needs")
        XCTAssertEqual(shelf.count(of: .fish), 2)
        XCTAssertEqual(build.stillNeeded(.fish), 3)
    }

    func testChipInNeverOverfills() {
        var shelf = Shelf()
        shelf.add(.fish, count: 20)
        shelf.add(.yarn, count: 5)
        var build = RoomBuild(kind: .kitchen)
        build.chipIn(from: &shelf)
        XCTAssertTrue(build.isComplete)
        XCTAssertEqual(build.progress, 1)
        XCTAssertEqual(shelf.count(of: .fish), 16)
        XCTAssertEqual(shelf.count(of: .yarn), 3)
    }

    func testSeats() {
        XCTAssertEqual(RoomRecipes.guestSeats(for: .livingRoom), 3)
        XCTAssertEqual(RoomRecipes.guestSeats(for: .attic), 2)
    }
}

final class FurnitureTests: XCTestCase {
    func testFurnitureIsEarnedByWalking() {
        let new = WalkingRecord(dailySteps: [1_200], bestStreak: 0, walkedInDecember: false)
        XCTAssertTrue(FurnitureRules.earned(by: new).isEmpty)
        let busy = WalkingRecord(dailySteps: Array(repeating: 10_000, count: 6), bestStreak: 6, walkedInDecember: false)
        XCTAssertEqual(FurnitureRules.earned(by: busy), Set(Furniture.allCases.filter { !$0.isKeepsake }))
    }

    func testSeats() {
        XCTAssertEqual(Furniture.windowPerch.seats, 1)
        XCTAssertEqual(Furniture.catTree.seats, 2)
        XCTAssertFalse(Furniture.lantern.isCatFurniture)
    }

    func testArtFitsTheRoom() {
        for item in Furniture.allCases {
            for r in item.pixels {
                XCTAssertTrue(r.x >= 0 && r.y >= 0 && r.x + r.w <= 320 && r.y + r.h <= 240, "\(item) art leaves the room")
            }
        }
    }
}

final class FriendTests: XCTestCase {
    private func friend(guests: Int = 0, seats: Int = 3, quiet: Bool = true) -> Friend {
        Friend(id: "jamie", name: "Jamie", catName: "Pepper", coat: .black, personality: .shy,
               status: CatStatus(activity: .atHome, guests: guests, seats: seats, quietHours: quiet))
    }

    func testNotesAreShortAndTidy() {
        let long = String(repeating: "a", count: 200)
        XCTAssertEqual(Mail(kind: .note, fromFriendID: "x", note: long).note?.count, Mail.maxNoteLength)
        XCTAssertEqual(Mail(kind: .note, fromFriendID: "x", note: "  hi\nthere ").note, "hi there")
        XCTAssertNil(Mail(kind: .gift, fromFriendID: "x", find: .fish, note: "   ").note)
    }

    func testAnyFindCanBeAGift() {
        var shelf = Shelf()
        XCTAssertFalse(FriendRules.canGift(.fish, from: shelf))
        shelf.add(.fish)
        XCTAssertTrue(FriendRules.canGift(.fish, from: shelf))
    }

    func testVisitsNeedASeatAndDaytime() {
        XCTAssertTrue(FriendRules.canVisit(friend(), hour: 14))
        XCTAssertFalse(FriendRules.canVisit(friend(guests: 3, seats: 3), hour: 14))
        XCTAssertFalse(FriendRules.canVisit(friend(), hour: 23))
        XCTAssertTrue(FriendRules.canVisit(friend(quiet: false), hour: 23))
    }

    func testCorkboardShowsNewestThree() {
        let base = Date(timeIntervalSince1970: 0)
        let notes = (0..<5).map { Mail(kind: .note, fromFriendID: "f\($0)", note: "n\($0)", created: base.addingTimeInterval(Double($0))) }
        XCTAssertEqual(FriendRules.corkboard(notes).map(\.note), ["n4", "n3", "n2"])
    }

    func testBlockingRemovesTheirMail() {
        let mail = [Mail(kind: .note, fromFriendID: "sam", note: "hi"), Mail(kind: .note, fromFriendID: "jamie", note: "yo")]
        XCTAssertEqual(FriendRules.afterBlocking("sam", mail: mail).map(\.fromFriendID), ["jamie"])
    }

    func testSharedStepsAreRounded() {
        XCTAssertEqual(FriendRules.roundedSteps(5_180), 5_200)
        XCTAssertEqual(Friend(id: "a", name: "A", catName: "B", coat: .grey, personality: .curious,
                              status: CatStatus(activity: .asleep), stepsShared: 7_249).stepsShared, 7_200)
    }

    func testShyCatsLikeASlowBlinkFirst() {
        XCTAssertEqual(Personality.shy.likesFirst, .slowBlink)
    }
}

final class WallStyleTests: XCTestCase {
    func testRepaintsOnlyTheWalls() {
        let painted = WallStyle.blue.paint(SceneArt.livingRoomDay)
        XCTAssertEqual(painted.count, SceneArt.livingRoomDay.count)
        XCTAssertFalse(painted.contains { $0.rgb == 0xF6E3C6 })
        XCTAssertEqual(WallStyle.cream.paint(SceneArt.livingRoomDay), SceneArt.livingRoomDay)
    }
}

final class WanderTests: XCTestCase {
    func testOnlyWandersWhenAllowedAndAwayLongEnough() {
        XCTAssertNil(Wander.trip(hoursAway: 8, allowed: false, friendIDs: ["sam"], seed: 3))
        XCTAssertNil(Wander.trip(hoursAway: 2, allowed: true, friendIDs: ["sam"], seed: 3))
        XCTAssertNil(Wander.trip(hoursAway: 8, allowed: true, friendIDs: [], seed: 3))
        XCTAssertEqual(Wander.trip(hoursAway: 8, allowed: true, friendIDs: ["sam"], seed: 3)?.friendID, "sam")
    }

    func testSameReturnSameTrip() {
        let a = Wander.trip(hoursAway: 9, allowed: true, friendIDs: ["a", "b", "c"], seed: 12345)
        let b = Wander.trip(hoursAway: 9, allowed: true, friendIDs: ["c", "b", "a"], seed: 12345)
        XCTAssertEqual(a?.friendID, b?.friendID)
        XCTAssertEqual(a?.souvenir, b?.souvenir)
    }
}

final class GoalMeasureTests: XCTestCase {
    func testDistanceGoalsUseMetres() {
        let goal = DailyGoal(target: 5_000, measure: .distance)
        XCTAssertEqual(goal.progress(steps: 9_000, metres: 2_500), 0.5)
        XCTAssertTrue(goal.isReached(steps: 0, metres: 5_200))
    }

    func testStepAndPushGoalsCountTogether() {
        let goal = DailyGoal(target: 6_000, measure: .wheelchairPushes)
        XCTAssertEqual(goal.progress(steps: 3_000, metres: 0), 0.5)
    }
}

final class TownMapTests: XCTestCase {
    func testPostcardCropsToExploredLand() {
        let start = TownMap(exploreSteps: 0).exploredSquare
        XCTAssertLessThanOrEqual(start.side, 7, "36 starting tiles make a small rounded patch around home")
        XCTAssertTrue(TownMap.tilesInOrder.prefix(TownMap.startingTiles).contains(TownMap.homeTile))
        let all = TownMap(areas: 60).exploredSquare
        XCTAssertEqual(all.x, 0); XCTAssertEqual(all.y, 0); XCTAssertEqual(all.side, TownMap.size)
        let some = TownMap(areas: 10)
        let sq = some.exploredSquare
        for t in TownMap.tilesInOrder.prefix(some.uncoveredCount) {
            XCTAssertTrue((sq.x..<sq.x + sq.side).contains(t.x) && (sq.y..<sq.y + sq.side).contains(t.y))
        }
    }

    func testFriendsTownIsSharedInAreas() {
        XCTAssertEqual(TownMap(areas: 3), TownMap(exploreSteps: 3 * TownMap.stepsPerArea))
        XCTAssertEqual(TownMap(areas: -2).areasCleared, 0)
    }

    func testHelpingSendsWholeAreasOnly() {
        let help = TownMap.helpToSend(steps: 2 * TownMap.stepsPerArea + 400)
        XCTAssertEqual(help.areas, 2)
        XCTAssertEqual(help.leftover, 400)
        XCTAssertEqual(TownMap.helpToSend(steps: -5).areas, 0)
    }

    func testHomeIsUncoveredFromDayOne() {
        let map = TownMap(exploreSteps: 0)
        XCTAssertTrue(map.isUncovered(TownMap.homeTile))
        XCTAssertFalse(map.isUncovered(TownMap.Tile(0, 0)))
        XCTAssertEqual(map.uncoveredCount, TownMap.startingTiles)
    }

    func testWalkingClearsAnAreaAtATime() {
        XCTAssertEqual(TownMap(exploreSteps: 2_299).areasCleared, 0)
        XCTAssertEqual(TownMap(exploreSteps: 2_300).areasCleared, 1)
        XCTAssertEqual(TownMap(exploreSteps: 2_300).uncoveredCount, TownMap.startingTiles + TownMap.tilesPerArea)
        XCTAssertEqual(TownMap(exploreSteps: 1_000).stepsToNextArea, 1_300)
    }

    func testCloudEdgeHasNoIslandsOrHoles() {
        for areas in [3, 6, 12, 20, 30] {
            let map = TownMap(areas: areas)
            for y in 0..<TownMap.size {
                for x in 0..<TownMap.size {
                    let neighbours = [(1, 0), (-1, 0), (0, 1), (0, -1)].filter { !map.isCloud(x + $0.0, y + $0.1) }.count
                    if !map.isCloud(x, y) { XCTAssertGreaterThan(neighbours, 0, "Land at \(x),\(y) is cut off at \(areas) areas") }
                    else if x > 0, y > 0, x < TownMap.size - 1, y < TownMap.size - 1 {
                        XCTAssertLessThan(neighbours, 4, "A cloud hole at \(x),\(y) at \(areas) areas")
                    }
                }
            }
        }
    }

    func testCloudsClearOutwards() {
        let first = TownMap.tilesInOrder.first
        let center = Double(TownMap.size - 1) / 2
        XCTAssertNotNil(first)
        if let first { XCTAssertLessThanOrEqual(abs(Double(first.x) - center), 1) }
        XCTAssertEqual(first, TownMap.homeTile, "Home is always the first tile")
        // Friends' houses sit on land that's open from the start or soon after.
        let early = Set(TownMap.tilesInOrder.prefix(TownMap.startingTiles + 3 * TownMap.tilesPerArea))
        for i in 0..<4 { XCTAssertTrue(early.contains(TownMap.houseTile(forFriendAt: i)), "Friend house \(i)") }
        XCTAssertEqual(Set(TownMap.tilesInOrder).count, TownMap.size * TownMap.size)
    }

    func testNeighbourhoodsFollowOnAndNeverReset() {
        XCTAssertEqual(TownMap(exploreSteps: 0).neighbourhood.name, "Home meadow")
        let next = TownMap(exploreSteps: TownMap.stepsPerArea * TownMap.areasPerNeighbourhood)
        XCTAssertEqual(next.neighbourhood.name, "Riverside market")
        XCTAssertTrue(next.isUncovered(TownMap.homeTile))
    }

    func testLandmarksAreFoundOnce() {
        let all = (0..<60).flatMap { TownMap.newlyFound(from: $0 * 2_300, to: ($0 + 1) * 2_300) }
        XCTAssertEqual(Set(all.map(\.id)).count, all.count, "Each landmark is found exactly once")
        XCTAssertEqual(all.count, TownMap.landmarks.count)
    }
}

final class ProjectTests: XCTestCase {
    func testSmallProjectsNeedAFriendLargeNeedFour() {
        XCTAssertNil(BuildingKind.park.makeProject(id: "p", starter: "me", friends: []))
        XCTAssertNotNil(BuildingKind.park.makeProject(id: "p", starter: "me", friends: ["jamie"]))
        XCTAssertNil(BuildingKind.hawkerCentre.makeProject(id: "h", starter: "me", friends: ["a", "b", "c"]))
        XCTAssertNotNil(BuildingKind.hawkerCentre.makeProject(id: "h", starter: "me", friends: ["a", "b", "c", "d"]))
    }

    func testChipInsFromFriendsNeverOverfill() {
        guard var park = BuildingKind.park.makeProject(id: "p", starter: "me", friends: ["jamie"]) else { return XCTFail() }
        XCTAssertEqual(park.record(by: "jamie", kind: .fish, count: 50), 8)
        XCTAssertEqual(park.record(by: "stranger", kind: .leaf, count: 5), 0, "Only builders can chip in")
        XCTAssertEqual(park.stillNeeded(.fish), 0)
        XCTAssertTrue(park.contributors.contains("jamie"))
    }

    func testFinishing() {
        guard var cafe = BuildingKind.cafe.makeProject(id: "c", starter: "me", friends: ["sam"]) else { return XCTFail() }
        cafe.record(by: "sam", kind: .fish, count: 12)
        XCTAssertFalse(cafe.isFinished)
        cafe.record(by: "me", kind: .yarn, count: 12)
        XCTAssertTrue(cafe.isFinished)
        XCTAssertEqual(cafe.percentDone, 100)
    }
}

final class TreatTests: XCTestCase {
    func testCookingUsesFinds() {
        var shelf = Shelf()
        shelf.add(.fish, count: 1)
        XCTAssertFalse(Treat.fishBiscuit.cook(from: &shelf), "Needs two fish")
        XCTAssertEqual(shelf.count(of: .fish), 1)
        shelf.add(.fish)
        XCTAssertTrue(Treat.fishBiscuit.cook(from: &shelf))
        XCTAssertEqual(shelf.count(of: .fish), 0)
    }

    func testMixedRecipe() {
        var shelf = Shelf()
        shelf.add(.fish, count: 2)
        XCTAssertFalse(Treat.seaweedRoll.canCook(from: shelf))
        shelf.add(.leaf)
        XCTAssertTrue(Treat.seaweedRoll.cook(from: &shelf))
        XCTAssertEqual(shelf.count(of: .fish), 1); XCTAssertEqual(shelf.count(of: .leaf), 0)
    }

    func testJar() {
        var jar = TreatJar()
        XCTAssertNil(jar.first)
        XCTAssertFalse(jar.take(.fishBiscuit))
        jar.add(.seaweedRoll); jar.add(.seaweedRoll); jar.add(.fishBiscuit)
        XCTAssertEqual(jar.first, .seaweedRoll)
        XCTAssertTrue(jar.take(.seaweedRoll))
        XCTAssertEqual(jar.total, 2)
    }

    func testOldMailWithoutATreatStillReads() throws {
        let json = #"{"id":"a","kind":"gift","fromFriendID":"jamie","find":"fish","created":0}"#
        let mail = try JSONDecoder().decode(Mail.self, from: Data(json.utf8))
        XCTAssertNil(mail.treat)
    }
}
