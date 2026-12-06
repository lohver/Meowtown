# Plan

Alvin tests on device on Tuesday 8 December 2026. Until then everything is built and checked on CI (iOS Simulator). Items that need a real device are listed in `DEVICE-TESTS.md`.

## Phase 1: Launch (free, full game)

### Stage 1: Foundations
- [x] Repo docs, CI on GitHub Actions (macOS), XcodeGen project
- [x] `MeowtownCore` package: steps, goal, finds, streaks, bond, play energy, seats, fog and neighbourhoods, projects, with unit tests
- [x] App shell: tabs (Shop joins in Phase 2), header with bell and avatar, design tokens, Pixelify Sans
- [x] HealthKit step reading, background delivery, permission flow
- [x] Local persistence (SwiftData), item ownership with a source (earned, gift, purchase)

### Stage 2: Mochi at home
- [x] Pixel sprite engine (sprites as text grids, coats, outfits, idle blinking and sleepy z's; Reduce Motion keeps them still)
- [x] Onboarding: Colin, name, sex, coat, Health explainer, notification explainer, day-one welcome and first goal
- [x] Room view, room bar, house view, Mochi's daily rhythm
- [x] Walk card, finds, shelf, souvenirs, rest days, Zoomies, goal reached, no steps, souvenir and cat detail
- [x] Tap Mochi: pet, play, treat, dress up, photo with Mochi
- [x] Build rooms from finds (house plots, build screen, bathroom and attic scenes)
- [x] Decorate with earned furniture (living room; room themes come with the Shop in Phase 2)
- [x] Collection, diary, Mochi cam, history, goal settings, Me, privacy, settings, delete account
- [x] Cosy mode
- [x] Widgets, Lock Screen, Live Activity and Dynamic Island, notifications (finds, evening nudge, daily cap, quiet overnight), wake-up alarm (AlarmKit, iOS 26)
- [ ] Visit notifications (with friends, Stage 3)

- [x] Goal by distance or wheelchair pushes: read from Health; pushes count like steps (found in UAT)

### Stage 3: Friends
- [ ] CloudKit sync and friend links, invite link and App Clip
- [ ] Visits, seats, cat parties, rare visitors, gifts, group photos
- [x] Kitchen treats: cook treats from finds to give as gifts (board R2, UAT-50)
- [ ] Guest book: corkboard on the living room wall (board V9; add the corkboard pixels from gen35 to SceneArt, shown once the first note arrives), guest book list (also from Me), notes with or without a gift, delete, removed on block
- [ ] Activity, friend profiles, friend options, block
- [x] Today's postcard: share or save (board 07). Sending to a friend in-app and the town postcard (X5) come with the town
- [x] Town postcard (X5) (UAT-49)

### Stage 4: Town
- [x] Town map, clouds, neighbourhoods, new land (map from total steps explored; four landmarks in Home meadow)
- [x] Projects, chip in, openings, hawker centre (each builder keeps a copy; chip-ins go to every builder)
- [x] Friend's town, help a friend explore (UAT-47, 48)

### Stage 4b: Rare cats and keepsakes (agreed 2026-12-05)
- [x] Encounter rules in Core: conditions, a chance per qualifying walk, certain within three, one try a day, one new cat a day at most; EncounterTests
- [ ] Biscuit, Toast, Noodle, Sunday, the four landmark cats, Duchess at cat parties, the regional cat
- [ ] Keepsakes: shown in the Collection and on the met moment. Still to do: drawing them so outfits can be worn and decorations placed (collar bell, sun hat, striped scarf, picnic blanket, fish cushion, bamboo plant, smooth stone, flower crown, party crown); rain hat moves to a 7-day streak
- [x] Catalogue designed in Core with consistency tests (docs/CATS.md), Collection count from it, landmark cats met on uncovering
- [x] Walk-based encounters (Toast, Noodle, Sunday, residents, the regional cat): morning steps from Health, chance with a guarantee, per-cat miss counts
- [x] Collection hints match the rules; a "met" moment card (board C5) and notification within the notice budget (UAT-62)
- [ ] UAT cases for each encounter and keepsake

### Stage 4c: Seasonal events (agreed 2026-12-06)
- [x] Event rules in Core: dates, one festive find per goal day, keepsake on a set goal day, items kept across years, invalid or newer-format events dropped; EventTests
- [x] Event content from CloudKit's public database with no app update, saved for offline use; Lunar New Year 2027 built in as the fallback
- [x] Event card on Home (UAT-59)
- [x] Year one calendar (docs/EVENTS.md)
- [x] The whole first year built in (10 events, tools/gen_events.py), never overlapping
- [x] Festival finds in the Collection (UAT-60); the visiting cat in the room on goal days; one notification when an event starts

### Stage 5: Duo and polish
- [ ] Open Duo layouts (two rooms, list and detail, side panels). Done: home with two rooms, tap Mochi, town, friends, collection and activity as list and detail Me, and sheets on Home as side panels: house, dress up, kitchen, decorate, play, photo, postcard (DUO-01 to 12). Next: visiting side by side, project chip-in panel, onboarding. Done since: diary as a book, Cosy mode seated split, columns that follow the real fold
- Apple's iPhone Duo APIs (iOS 27.1, Xcode 27.1): `GeometryProxy.reservedRegions(kind: .division)` gives the fold, `onHingeChange` gives closed, partly open or fully open plus the angle, and `ArrangementView` splits primary and secondary views around the fold. Layouts use these, with a fallback for older Xcode so the build never depends on them.
- [ ] Duo screenshots: the CI runner (Xcode 26.6) has no iPhone Duo simulator, so render each Duo layout at the open-screen size with the fold marked (ImageRenderer in tests) and push them with the screenshots
- [ ] Postures: seated (room above the crease, Cosy mode split) and book (diary spread) done; standing, split view, Mochi in the fold, stepping out to do
- [ ] Dynamic Type, VoiceOver, empty and error states, offline
- [ ] App Store page text and screenshots
- [x] Signing with team H543HM5M5K, universal invite links on meowtown.app/join, TestFlight workflow (docs/TESTFLIGHT.md)
- [x] Device feedback rounds 1 to 4 on TestFlight (DECISIONS 2026-12-06)
- [ ] First TestFlight build on two phones (needs the API key secrets, the app record and the CloudKit production schema)

## Phase 2: Money
Shop, Meowtown Club, real cat portraits. Prices set after seeing retention.

Ideas to consider in Phase 2 (not committed):
- Cat plushies. Start with your own cat in her coat and favourite outfit; anyone can order their own cat, Club members get early access, a discount or the rare cats they've met. Physical goods are paid outside in-app purchase (Apple Pay or web checkout, App Review Guideline 3.1.3(e)). Needs a plush maker, shipping and returns, toy safety certification and privacy handling for addresses. Check interest first with a simple "Would you like a plush of your cat?" button after launch. Could tie in with the Phase 3 cat charity.

## Phase 3: Community cats
Charity partner, community goal, community and adoptable cat visitors.

## How screens are checked

Every CI run takes screenshots on the simulator (`scripts/screenshots.sh`) and pushes them to the `screenshots` branch. Fetch with `git fetch origin +refs/heads/screenshots:refs/remotes/origin/screenshots` and compare with the board.
