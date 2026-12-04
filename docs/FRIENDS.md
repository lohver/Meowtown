# Friends: how it works under the hood (Stage 3)

## Rules this design keeps
- Only people you add can see or visit you. No strangers, no search, no public profiles.
- Steps and Health data never leave the phone. Friends see what your cat is doing, never step counts (unless the user turns on "Show my steps to friends", and even then only today's total as a rounded number).
- No rankings anywhere.
- Works offline: everything you do to a friend (visit, gift, note) is saved locally first and sent when online.

## CloudKit layout
- Container `iCloud.com.lohver.meowtown`. Each player owns one record zone, `Home`, in their private database.
- The `Home` zone is shared with friends through one `CKShare` (zone-wide share). Friends join as participants with read-write access so they can drop gifts and notes in.
- Records in your `Home` zone:
  - `Cat`: name, coat, sex wording, outfits worn, bond level name, personality. No steps.
  - `Status`: what your cat is doing now (at home in a room, out visiting a friend, asleep), seats free, quiet hours, updated time. Written by the owner only.
  - `House`: rooms built, furniture placed. For drawing your room when friends visit.
  - `Mail`: written by friends. Kind (visit, gift, note, group photo, cat wandered in), from (friend's user record name), find kind if a gift, note text (max 120 characters), created time. The owner reads it, moves it into local SwiftData (guest book, shelf, activity) and deletes it from CloudKit.
- Your friends' zones appear in your shared database. The app keeps a local copy of each friend's `Cat`, `Status` and `House` for offline drawing.

## Adding a friend
- Add a friend asks for your first name once (what friends call you), then creates the zone share and shows its URL as a link and a QR code. Anyone with the link can join, so it is shared with people you know; you can remove anyone at any time.
- Opening the link on a phone with Meowtown accepts the share (`userDidAcceptCloudKitShareWith`). Without the app, the App Clip shows the kitten and offers the download (later in Stage 3).
- Accepting shows "what friends can and can't see" before anything is shared back. Then the new friend shares their own zone back to you, so the friendship is two-way.

## Removing and blocking
- Remove: leave their share and remove them from yours. Block: the same, plus a local block list so a new invite from them is ignored. Their notes are deleted from the guest book. Nothing tells them.
- Things built together (projects, Stage 4) stay for both.

## Visits
- Your cat visits a friend when they have a free seat, it isn't their quiet hours (10 pm to 8 am by default) and "Mochi can wander" is on. Decided on your phone by `Visits.canArrive`, written as a `visit` mail and your own `Status` (out visiting).
- Your cat is always home when you open the app: a visit ends when you open Meowtown, with a souvenir.

## Testing without a second person
- `FriendsService` is a protocol. `CloudKitFriendsService` is used on a real device with iCloud. `DemoFriendsService` (simulator, screenshots, tests) has Jamie and Pepper, Sam and Kiwi, Priya and Oreo, Wei Ling and Tofu.
- CloudKit needs code signing, so CI builds never touch it. Device test: two Apple IDs, or Alvin plus one friend.

## Setup Alvin needs to do once
- In Xcode, Signing and Capabilities: turn on iCloud with CloudKit and the container above (Xcode creates it). Then deploy the schema to production before release.
