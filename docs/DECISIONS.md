# Decisions

Newest first.

- 2026-12-05: The cat catalogue is designed up front and lives in Core (docs/CATS.md): 9 rare, 1 regional, 15 neighbourhood cats, 25 in every region. The Collection count is worked out from it; your own cat and friends' cats are shown but not counted (Alvin: counts must come from what's designed, tested across the app). Names everyone sees work anywhere; local flavour only in the regional cat (Alvin: Kopi and similar names won't mean anything elsewhere). Kopi stays a Phase 3 community cat, named per partner region.
- 2026-12-05: Keepsakes don't reuse rewards earned another way. Changed from the first proposal: Biscuit's bandana (the bell collar comes with your kitten), Noodle bowl (the scarf is 50,000 steps), Tiara for Duchess (the crown is the 7-day streak). The rain hat is earned at 100,000 steps in all; it could never be earned before because rain was never measured.
- 2026-12-05: Each landmark's finds now turn up more often in the goal surprise once it's found, as its card promises. The goal surprise rule moved into Core.
- 2026-12-05: On the open Duo the app draws its own tab bar in the right half, as on the board, instead of the system tab bar centred across the fold (Alvin). The fold check now includes the tab bar.
- 2026-12-05: Rare cats come from safe, everyday walks only (Alvin): no rewards for walking in the rain, in bad weather or late at night. Drizzle (rainy walks) and the night-walk cat are dropped; the grey cat becomes Pebble, who lives on the hills. Launch set: Biscuit, Toast (morning walk), Noodle (big day), Sunday (weekend goal), Koi, Bamboo, Pebble and Jasmine (town landmarks), Duchess (cat parties) and a regional cat by the phone's region. Each leaves a keepsake earned only by walking. Each is a chance, certain within three qualifying walks. The rain hat moves to a 7-day streak.
- 2026-12-05: No location at launch. Regional flavour comes from the phone's region setting. An optional places album (a local cat when you open the app at a park, garden or waterfront; off by default, only while the app is open, nothing leaves the phone, kept apart from the main 40) is considered after launch. Reasons: "Always" location for walks with the app closed, safety at crowded spots, and fairness for people who can't reach them.
- 2026-12-05: Decorate no longer says "Decorations never take a cat's seat" (Alvin).
- 2026-12-05: The open iPhone Duo layouts are built on a fold value read once at the app's root. Apple's fold APIs (reservedRegions, onHingeChange, ArrangementView) need Xcode 27.1 and the CI runners only have Xcode 26, so until then the real Duo shows the phone layout and the open layouts are tested on an iPad simulator framed at the open Duo's size (890 by 626 points) with `-duoOpen`. Debug builds run on iPad for this; the App Store build stays iPhone only. A UI test checks that nothing tappable touches the middle 48 points on each open layout; the system tab bar is left to the system.
- 2026-12-05: Kitchen treats, as promised on the build screen: a fish biscuit (2 fish), seaweed roll (1 fish, 1 leaf) and flower cookie (1 flower, 1 twig), cooked from spares only once the kitchen is built. They go in a jar. Treat on your cat uses the jar first (a bit more bond than a plain fish), then a spare fish. A treat can be left for a friend in place of a find. Nothing paid can make treats.
- 2026-12-05: The town postcard shows friends' houses without names at launch. PRODUCT.md allows names when a friend agrees; that needs a setting on their side, so it's left for later rather than asking at launch.
- 2026-12-05: Friends see each other's towns as areas explored, never steps. Helping a friend explore only unlocks once your own town has no new land, so it never slows your own map. Your walks then go to one friend you pick, sent in whole areas; part-areas wait until the next one is complete. They keep what's uncovered.
- 2026-12-05: The room bar no longer says "1 of 3"; the dots show the position and the line says where your cat is (Alvin). VoiceOver still hears "Room 1 of 3".
- 2026-12-04: Furniture is earned by walking and goes in the living room at launch: window perch (+1 seat, a 5,000 step day), lantern (25k steps in all), fish tank (a 5-day streak), cat tree (+2 seats, 50k steps in all, as on the board). Decorating other rooms and room themes come later; the Room themes button stays hidden until the Shop exists in Phase 2.
- 2026-12-04: Rooms are built from finds, as on the board: a new player starts with the living room only (3 visitor seats). Costs agreed with Alvin, sized to the find rate in the rules (about a fish and a yarn most days, plus one surprise on goal days): kitchen 6 fish, 2 wood, 1 stone; bedroom 6 yarn, 3 wood, 2 flowers; bathroom 4 wood, 3 stone, 3 shells; attic 6 wood, 4 twigs, 3 leaves. Kitchen, bedroom and bathroom add 1 seat each, the attic 2. The board's numbers (kitchen 40 wood, 20 stone, 10 fish; bathroom 30 wood, 20 stone; attic 40 wood) would take months at that find rate. Only spare finds are used, chipped in over time.
- 2026-12-04: Guest book is in the launch (Alvin agreed). Notes from visits pin to a small corkboard on the living room wall, showing the latest few. Tapping it opens the guest book: every note with the friend's cat, date and any gift. Also reached from Me. A note can come with or without a gift. Notes are short and from friends only. You can delete any note; blocking a friend removes theirs. Built in Stage 3. On the board as section 7, screen 9; the corkboard is in every living room scene once friends have left notes.
- 2026-12-04: Phase 1 launches with three tabs (Home, Town, Collection). The Shop tab arrives with Phase 2 so there is no empty shop at launch.
- 2026-12-04: The app uses a light appearance only for now; the pixel scenes are designed for light. Dark mode can be revisited after launch.
- 2026-12-04: On the simulator and with `-demoSteps`, the app uses pretend steps so screens can be checked without a phone.

- 2026-12-04: Launch with the full free game (Phase 1). Shop and Club in Phase 2, community cats in Phase 3. Storage supports paid items from day one.
- 2026-12-04: The town grows in "neighbourhoods" (not chapters). Progress counts per neighbourhood.
- 2026-12-04: Club rule: more ways to enjoy, never more progress. Town size is never sold.
- 2026-12-04: "Mochi's view" (the cat's-eye view) is a Club perk; "Mochi cam" (pictures Mochi takes) is free.
- 2026-12-04: Shop uses straight prices, no virtual currency.
- 2026-12-04: Regional signature buildings; a finished project appears in every builder's town, including friends abroad.
- 2026-12-04: Phone screens never mention the Duo. Duo extras always have a phone equivalent or are pure extras.
- 2026-12-04: Developer account should be a company named after a studio, not the app. Name "Meowtown" is provisional until trademark and App Store checks.
- Earlier: Steps never leave the phone; no rankings; rooms are built by walking, never bought; kitten sex chosen by the player (girl, boy, rather not say).

## Known mismatches on the board

- Play energy: the phone shows 3 plays, the Duo play screen shows 4 bars. Code uses 3.
