# Meowtown

A cosy pixel-art cat game for iPhone and iPhone Duo, powered by walking. Your steps send your kitten (Mochi in the mock-ups) out exploring; she brings back finds, friends' cats visit, and you build a town together.

Owner: Alvin (product owner, tests on his iPhone Duo). Claude builds, Alvin decides and tests.

## Read first

- `docs/PLAN.md` - phases, stages and what is done. Update it as work lands.
- `docs/PRODUCT.md` - the rules of the game. The code must follow these.
- `docs/SCREENS.md` - every screen on the design board, as captions. The board itself: https://claude.ai/artifact/UKWJN8YMdhJ631HDSp2W5Z
- `docs/STYLE.md` - pixel art and UI rules.
- `docs/DECISIONS.md` - decisions made, newest first. Add to it, never silently reverse one.
- `docs/DEVICE-TESTS.md` - what Alvin checks on a real device.

## How to build

There is no Mac in the cloud session. Everything compiles on GitHub Actions macOS runners.

- `Packages/MeowtownCore` - pure Swift game rules, no UI. `swift test` runs on macOS CI.
- `project.yml` - XcodeGen spec. CI runs `xcodegen generate`, then builds and tests for the iOS Simulator.
- CI minutes on a private repo are limited (macOS minutes count 10x). Batch changes; don't push for every small edit.

## Rules for working here

- Plain, friendly language in the app. Sentence case. No all-caps labels, no letter-spacing, no middle dots, no pill badges, no shouty caps. Hyphens, not en dashes.
- Steps and health data never leave the phone. Friends see what Mochi does, never step counts, unless the user turns that on. No rankings.
- Looks are for sale (Phase 2); progress never is. Nothing paid adds steps, finds, land or speed.
- Every feature that is Duo-only must have a plainer phone version or be a pure extra. Phone screens never mention the Duo.
- On the open Duo, nothing tappable sits on the fold (the middle 48 points). Scrolling content may cross it.
- Minimum touch target 44 points. Support Dynamic Type and VoiceOver.
- Keep `Packages/MeowtownCore` free of UIKit/SwiftUI so the rules stay testable.
- Paid items and charity features are Phase 2 and 3. Build storage so they can be added without migrations (item ownership has a source: earned, gift, purchase).
