import XCTest
@testable import MeowtownCore

/// Checks the game's rules against each other, so a number, hint or promise on screen is always true:
/// every cat can be met, every count comes from the data, every reward can be earned, every recipe uses
/// finds you can get, and nothing rewards walking in unsafe conditions.
final class ConsistencyTests: XCTestCase {

    // MARK: Cats and the Collection count

    func testEveryCatIsUniqueAndNamed() {
        let ids = CatCatalogue.all.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count, "Cat ids are unique")
        XCTAssertFalse(ids.contains("you"), "Your own cat isn't in the catalogue")
        XCTAssertFalse(ids.contains { $0.hasPrefix("friend:") }, "Friends' cats aren't in the catalogue")
        for cat in CatCatalogue.all {
            XCTAssertFalse(cat.name.isEmpty || cat.hint.isEmpty || cat.story.isEmpty, cat.id)
        }
    }

    func testCollectionTotalIsTheSameEverywhere() {
        let sg = CatCatalogue.collectible(region: "SG").count
        let gb = CatCatalogue.collectible(region: "GB").count
        let none = CatCatalogue.collectible(region: nil).count
        XCTAssertEqual(sg, gb, "Every region can collect the same number of cats")
        XCTAssertEqual(sg, none)
        XCTAssertEqual(sg, CatCatalogue.rare.count + 1 + CatCatalogue.residents.count)
    }

    func testMetCountLeavesOutYourCatAndFriendsCats() {
        let met: Set<String> = ["you", "friend:jamie", "friend:sam", "biscuit", "duchess"]
        XCTAssertEqual(CatCatalogue.metCount(met, region: "SG"), 2)
        let everything = Set(CatCatalogue.all.map(\.id)).union(["you", "friend:a"])
        XCTAssertEqual(CatCatalogue.metCount(everything, region: "SG"), CatCatalogue.collectible(region: "SG").count,
                       "The met count can never pass the total")
    }

    func testEveryLandmarkHasExactlyOneCat() {
        let landmarkCats = CatCatalogue.rare.compactMap { cat -> String? in
            if case .landmark(let id) = cat.encounter { return id }
            return nil
        }
        XCTAssertEqual(Set(landmarkCats), Set(TownMap.landmarks.map(\.id)))
        XCTAssertEqual(landmarkCats.count, TownMap.landmarks.count)
    }

    func testEveryNeighbourhoodHasResidentsAndCanBeReached() {
        for place in CatNeighbourhood.allCases {
            XCTAssertFalse(CatCatalogue.residents.filter { $0.encounter == .resident(place) }.isEmpty, place.name)
            let areasNeeded = place.rawValue * TownMap.areasPerNeighbourhood
            let reachable = TownMap.startingTiles + areasNeeded * TownMap.tilesPerArea <= TownMap.size * TownMap.size
            XCTAssertTrue(reachable, "\(place.name) can be reached on the map")
        }
        let all = TownMap(areas: 60)
        XCTAssertEqual(EncounterRules.residentsInReach(of: all, met: []).count, CatCatalogue.residents.count,
                       "Every resident can be met once the town is explored")
    }

    func testEveryRareCatCanBeMet() {
        let generous = WalkDay(steps: 50_000, stepsBeforeMorningCutoff: 5_000, goal: 7_000, isWeekend: true, isFirstGoalDay: true)
        for cat in CatCatalogue.rare {
            switch cat.encounter {
            case .landmark(let id):
                XCTAssertTrue(TownMap.landmarks.contains { $0.id == id }, cat.id)
                let found = EncounterRules.landmarkCats(from: 0, to: 60 * TownMap.stepsPerArea).map(\.id)
                XCTAssertTrue(found.contains(cat.id), "\(cat.id) turns up when her landmark is uncovered")
            case .catParty:
                continue   // met at a party; see FriendRules
            default:
                XCTAssertTrue(EncounterRules.qualifies(cat.encounter, day: generous), "\(cat.id) can be met")
            }
        }
    }

    /// Found by Alvin's question about tapping unmet cats: the regional cat had no way to be met.
    func testRegionalCatCanBeMet() {
        for cat in CatCatalogue.regional {
            let early = WalkDay(steps: 9_000, stepsBeforeMorningCutoff: 0, goal: 7_000, isWeekend: false, isFirstGoalDay: false,
                                goalDaysSoFar: EncounterRules.regionalGoalDays - 1)
            var later = early
            later.goalDaysSoFar = EncounterRules.regionalGoalDays
            XCTAssertFalse(EncounterRules.qualifies(cat.encounter, day: early), "\(cat.id) waits for a week of goals")
            XCTAssertTrue(EncounterRules.qualifies(cat.encounter, day: later), "\(cat.id) can be met")
            var missed = later
            missed.steps = 6_000
            XCTAssertFalse(EncounterRules.qualifies(cat.encounter, day: missed), "only on a goal day")
        }
    }

    /// Biscuit's day happens once, so she must come that day.
    func testFirstGoalCatAlwaysComes() {
        let certain = EncounterRules.certainBy(.firstGoal)
        XCTAssertEqual(certain, 1)
        XCTAssertTrue(EncounterRules.turnsUp(missesSoFar: 0, certainBy: certain, roll: 0.99))
        XCTAssertEqual(EncounterRules.certainBy(.weekendGoal), EncounterRules.rareCertainBy)
        XCTAssertEqual(EncounterRules.certainBy(.resident(.homeMeadow)), EncounterRules.residentCertainBy)
    }

    // MARK: Looks

    func testNoTwoCatsLookAlike() {
        let cats = CatCatalogue.all
        XCTAssertEqual(Set(cats.map(\.look)).count, cats.count, "Every cat has her own look")
        let art = cats.map { CatArt.pixels($0.look) }
        for i in cats.indices {
            for j in cats.indices where j > i {
                let a = art[i], b = art[j]
                var different = cats[i].look.sizeFactor != cats[j].look.sizeFactor ? 40 : 0
                for y in 0..<max(a.count, b.count) {
                    for x in 0..<max(a.first?.count ?? 0, b.first?.count ?? 0) {
                        let pa = y < a.count && x < a[y].count ? a[y][x] : nil
                        let pb = y < b.count && x < b[y].count ? b[y][x] : nil
                        if pa != pb { different += 1 }
                    }
                }
                XCTAssertGreaterThanOrEqual(different, 12, "\(cats[i].name) and \(cats[j].name) look too alike")
            }
        }
    }

    func testRareCatsLookSpecial() {
        for cat in CatCatalogue.rare + CatCatalogue.regional {
            XCTAssertGreaterThanOrEqual(cat.look.features.count, 2, "\(cat.name) has at least two features")
        }
    }

    func testEveryLookDraws() {
        for cat in CatCatalogue.all {
            let art = CatArt.pixels(cat.look)
            XCTAssertFalse(art.isEmpty, cat.name)
            XCTAssertEqual(Set(art.map(\.count)).count, 1, "\(cat.name)'s rows are all the same width")
            XCTAssertGreaterThan(art.joined().compactMap { $0 }.count, 100, "\(cat.name) is drawn")
        }
    }

    // MARK: Town layout

    /// The space each thing takes on the map, in tiles, matching how the app draws it.
    private func houseArea(_ t: TownMap.Tile) -> (Double, Double, Double, Double) { (Double(t.x) - 0.6, Double(t.y) - 1.6, Double(t.x) + 1.6, Double(t.y) + 1.0) }
    private func buildingArea(_ t: TownMap.Tile) -> (Double, Double, Double, Double) { (Double(t.x) - 0.7, Double(t.y) - 0.6, Double(t.x) + 1.7, Double(t.y) + 1.4) }
    private func landmarkArea(_ t: TownMap.Tile) -> (Double, Double, Double, Double) { (Double(t.x) - 1, Double(t.y) - 1, Double(t.x) + 2, Double(t.y) + 2) }
    private func overlaps(_ a: (Double, Double, Double, Double), _ b: (Double, Double, Double, Double)) -> Bool {
        a.0 < b.2 && b.0 < a.2 && a.1 < b.3 && b.1 < a.3
    }

    func testNothingOnTheMapOverlapsOrSitsOnARoad() {
        var things: [(String, (Double, Double, Double, Double), Bool)] = [("your house", houseArea(TownMap.myHouseTile), true)]
        things += TownMap.friendSpots.enumerated().map { ("friend house \($0.offset)", houseArea($0.element), true) }
        things += BuildingKind.allCases.map { ($0.name, buildingArea($0.tile), true) }
        things += TownMap.landmarks.map { ($0.name, landmarkArea($0.tile), false) }
        let column = Double(TownMap.roadColumn), row = Double(TownMap.roadRow)
        let roads = [(column, 0.0, column + 1, Double(TownMap.size)), (0.0, row, Double(TownMap.size), row + 1)]
        for (i, a) in things.enumerated() {
            for b in things[(i + 1)...] { XCTAssertFalse(overlaps(a.1, b.1), "\(a.0) overlaps \(b.0)") }
            if a.2 { for r in roads { XCTAssertFalse(overlaps(a.1, r), "\(a.0) sits on a road") } }
            XCTAssertTrue(a.1.0 >= 0 && a.1.2 <= Double(TownMap.size), "\(a.0) is on the map")
        }
        XCTAssertTrue(TownMap.tilesInOrder.prefix(TownMap.startingTiles).contains(TownMap.myHouseTile), "Your house is open from day one")
    }

    // MARK: Safety

    func testNothingRewardsUnsafeConditions() {
        let unsafe = ["rain", "storm", "weather", "night", "dark", "late", "midnight"]
        var texts: [String] = CatCatalogue.all.flatMap { [$0.hint, $0.note, $0.story] }
        texts += CatCatalogue.all.compactMap(\.keepsake?.name)
        for text in texts {
            for word in unsafe {
                XCTAssertFalse(text.lowercased().contains(word), "\"\(text)\" mentions \(word)")
            }
        }
        // The morning cat needs a walk before 9am, never a late one.
        XCTAssertLessThanOrEqual(CatCatalogue.morningBefore, 9)
    }

    // MARK: Rewards

    func testKeepsakesAreUniqueAndDontClashWithOtherRewards() {
        let keepsakes = CatCatalogue.all.compactMap(\.keepsake)
        XCTAssertEqual(Set(keepsakes.map(\.id)).count, keepsakes.count, "Each keepsake belongs to one cat")
        XCTAssertEqual(Set(keepsakes.map(\.name)).count, keepsakes.count)
        // Keepsake outfits and furniture share their keepsake's id; everything else is earned another way.
        let otherRewards = Set(Outfit.allCases.filter { !$0.isKeepsake }.map(\.rawValue)
                               + Furniture.allCases.filter { !$0.isKeepsake }.map(\.rawValue) + FindKind.allCases.map(\.rawValue))
        for k in keepsakes {
            XCTAssertFalse(otherRewards.contains(k.id), "\(k.name) is already earned another way")
        }
        for rare in CatCatalogue.rare { XCTAssertNotNil(rare.keepsake, "\(rare.id) leaves a keepsake") }
    }

    func testEveryOutfitCanBeEarnedByWalking() {
        let walker = WalkingRecord(dailySteps: Array(repeating: 12_000, count: 30), bestStreak: 30, walkedInDecember: true)
        XCTAssertEqual(OutfitRules.earned(by: walker), Set(Outfit.allCases.filter { !$0.isKeepsake }))
    }

    func testEveryKeepsakeCanBeWornOrPlaced() {
        // Alvin: keepsakes from Sunday and Biscuit couldn't be found or used. Each is now an outfit or furniture.
        for entry in CatCatalogue.all {
            guard let k = entry.keepsake else { continue }
            let usable = Outfit(rawValue: k.id) != nil || Furniture(rawValue: k.id) != nil
            XCTAssertTrue(usable, "\(k.name) can be worn or placed")
        }
        let met = CatCatalogue.keepsakes(fromMet: ["biscuit", "sunday"])
        XCTAssertTrue(OutfitRules.earned(by: WalkingRecord(dailySteps: [], bestStreak: 0, walkedInDecember: false), keepsakes: met).contains(.bandana))
        XCTAssertTrue(FurnitureRules.earned(by: WalkingRecord(dailySteps: [], bestStreak: 0, walkedInDecember: false), keepsakes: met).contains(.picnicBlanket))
    }

    func testEveryFindCanBeFound() {
        var obtainable = Set<FindKind>()
        for threshold in FindSchedule.make(goal: 7_000, spreadAcrossGoal: true).thresholds { if let r = threshold.reward { obtainable.insert(r) } }
        for n in 0..<400 { obtainable.insert(SurpriseRules.surprise(number: n, offset: 3, found: TownMap.landmarks)) }
        obtainable.formUnion(Wander.souvenirs)
        XCTAssertEqual(obtainable, Set(FindKind.allCases), "Missing: \(Set(FindKind.allCases).subtracting(obtainable))")
    }

    func testLandmarkFindsReallyTurnUp() {
        func count(_ find: FindKind, found: [TownMap.Landmark]) -> Int {
            (0..<220).filter { SurpriseRules.surprise(number: $0, offset: 0, found: found) == find }.count
        }
        for place in TownMap.landmarks {
            for find in place.finds where find != .wood && find != .stone {
                XCTAssertGreaterThan(count(find, found: [place]), count(find, found: []),
                                     "\(place.name) makes \(find) more likely, as its card says")
            }
        }
    }

    func testSurprisesDontDependOnWhichDaysYouWalk() {
        // Every kind comes round within a couple of weeks of goal days, whatever the starting point.
        for offset in 0..<10 {
            let first = (0..<16).map { SurpriseRules.surprise(number: $0, offset: offset, found: []) }
            for kind in SurpriseRules.basePool { XCTAssertTrue(first.contains(kind), "\(kind) by the 16th surprise, offset \(offset)") }
        }
    }

    func testRecipesOnlyUseFindsYouCanGet() {
        var gettable = Set(SurpriseRules.basePool).union([.fish, .yarn, .lantern]).union(Wander.souvenirs)
        gettable.formUnion(TownMap.landmarks.flatMap(\.finds))
        for room in RoomKind.allCases {
            for (find, _) in RoomRecipes.recipe(for: room)?.needs ?? [:] { XCTAssertTrue(gettable.contains(find), "\(room) needs \(find)") }
        }
        for treat in Treat.allCases {
            for (find, _) in treat.recipe { XCTAssertTrue(gettable.contains(find), "\(treat) needs \(find)") }
        }
        for building in BuildingKind.allCases {
            for (find, _) in building.needs { XCTAssertTrue(gettable.contains(find), "\(building) needs \(find)") }
        }
    }

    // MARK: Costs

    func testBuildingsTakeAReasonableTime() {
        for building in BuildingKind.allCases {
            let builders = building.isLarge ? 1 + building.friendsNeeded.lowerBound : 2
            let days = FindRates.days(for: building.needs, builders: builders)
            let limit = building.isLarge ? 30.0 : 16.0
            XCTAssertLessThanOrEqual(days, limit, "\(building.name) takes about \(Int(days)) days with \(builders) builders")
            XCTAssertGreaterThanOrEqual(days, building.isLarge ? 14 : 4, "\(building.name) still feels like a project")
        }
    }

    // MARK: Encounter chances

    func testRareCatsAreCertainByTheThirdWalk() {
        XCTAssertFalse(EncounterRules.turnsUp(missesSoFar: 0, certainBy: 3, roll: 0.99))
        XCTAssertFalse(EncounterRules.turnsUp(missesSoFar: 1, certainBy: 3, roll: 0.99))
        XCTAssertTrue(EncounterRules.turnsUp(missesSoFar: 2, certainBy: 3, roll: 0.99))
        XCTAssertTrue(EncounterRules.turnsUp(missesSoFar: 0, certainBy: 3, roll: 0.1))
    }

    func testConditions() {
        let morning = WalkDay(steps: 3_000, stepsBeforeMorningCutoff: 1_200, goal: 7_000, isWeekend: false, isFirstGoalDay: false)
        XCTAssertTrue(EncounterRules.qualifies(.morningWalk(steps: 1_000), day: morning))
        XCTAssertFalse(EncounterRules.qualifies(.bigDay(multiple: 1.5), day: morning))
        XCTAssertFalse(EncounterRules.qualifies(.weekendGoal, day: morning))
        let bigSaturday = WalkDay(steps: 11_000, stepsBeforeMorningCutoff: 0, goal: 7_000, isWeekend: true, isFirstGoalDay: false)
        XCTAssertTrue(EncounterRules.qualifies(.bigDay(multiple: 1.5), day: bigSaturday))
        XCTAssertTrue(EncounterRules.qualifies(.weekendGoal, day: bigSaturday))
        XCTAssertFalse(EncounterRules.qualifies(.firstGoal, day: bigSaturday))
    }

    func testResidentsComeAsYouExploreFurther() {
        let start = TownMap(areas: 0)
        let near = EncounterRules.residentsInReach(of: start, met: [])
        XCTAssertTrue(near.allSatisfy { $0.encounter == .resident(.homeMeadow) })
        let later = TownMap(areas: TownMap.areasPerNeighbourhood)
        XCTAssertTrue(EncounterRules.residentsInReach(of: later, met: []).contains { $0.encounter == .resident(.riversideMarket) })
    }
}
