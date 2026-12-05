# Seasonal events

Events give players a fresh reason to come back. Each one runs for a week or two and has festive finds, a visiting cat, and a keepsake to keep forever. The rules live in `MeowtownCore/Events.swift` and are tested in `EventTests`.

## Rules every event follows

- Everything is earned by walking. Nothing in an event can be bought, now or in Phase 2.
- One festive find per goal day, in order, until you have them all. The keepsake comes on a set goal day (usually the 7th), which must fit inside the event's dates.
- Missing an event costs nothing. What you found stays yours, and the event comes back next year so you can finish the set.
- No rankings and no competition. Events never ask for walking in the rain, in bad weather or late at night.
- Plain, friendly words, in sentence case. Event names are not shouted.
- Events never overlap, so Home shows at most one event card.

## How events reach players

- **Built in:** Lunar New Year 2027 ships inside the app, so the feature works offline and is never empty.
- **From CloudKit, with no app update:** every other event is a record in the public database of `iCloud.com.lohver.meowtown`. The app reads it each time it opens, saves a copy for offline use, and keeps the built-in events if CloudKit can't be reached.
- **Only new kinds of gameplay need an update.** An event in a newer format than the app understands (`GameEvent.format`) is skipped until the player updates, so nobody sees half an event.

### Publishing an event

1. Write the event as JSON in the `GameEvent` format: id, version, format, name, blurb, start and end (YYYY-MM-DD, in the player's own time zone), finds (each with a 16 x 16 pixel icon), visitor (a coat the game already has), keepsake and keepsakeAfter. Words go in as `{"en": "..."}` with other languages added as they come.
2. Check it: decode it in a test and assert `isValid` before publishing. Invalid events are dropped by the app anyway, but checking first avoids a silent no-show.
3. In the CloudKit Console, add a record of type `GameEvent` to the public database with the JSON in its `json` field (String). The first time, also make `recordName` queryable and deploy the schema to production.
4. To correct a published event, raise its `version`. The highest version wins.
5. Add a UAT case if the event brings anything new to the screen.

## Year one calendar (2027)

Roughly one event a month, starting just after the proposed launch (25 Jan 2027). Dates for events that follow the lunar calendar are marked to confirm before their content is made.

| Event | Dates | Finds | Visiting cat | Keepsake |
| --- | --- | --- | --- | --- |
| Lunar New Year (built in) | 1-20 Feb | Mandarin orange, red packet, plum blossom, little drum, lucky knot | Ang Ang, a lion-dance cat | Golden goat (Year of the Goat) |
| Garden week | 17-30 Apr | Seed packet, watering can, sprout, ladybird, garden gloves | Clover, who naps in flower pots | Little greenhouse |
| Thank-you week | 3-9 May | Thank-you card, ribbon, posy, teacup, paper heart | Posy, who delivers notes | Flower basket |
| Rainy-day cosy (stays indoors: no rain walking needed) | 7-20 Jun | Umbrella stand, raincoat, puddle boots, cocoa, paper boat | Drip, who watches the rain from the window | Window seat cushion |
| International Cat Day | 2-8 Aug (Cat Day is 8 Aug) | Toy mouse, feather wand, catnip, cardboard box, bell ball | Every neighbourhood cat says hello | Cat Day medal |
| Mid-Autumn | Mid-September, to confirm | Mooncake, rabbit lantern, osmanthus, pomelo, tea set | Luna, who loves the full moon | Moon lantern |
| Pumpkin patch (friendly, not spooky) | 24-31 Oct | Pumpkin, knitted scarf, acorn, apple, cosy blanket | Pip, in a pumpkin costume | Pumpkin bed |
| Winter lights | 10-31 Dec | Fairy lights, snow globe, gingerbread, mitten, star | Frost, a fluffy white visitor | Twinkly star |
| One year of Meowtown | Late January 2028, around the launch date | Party hat, cake, balloon, confetti, photo frame | Colin, the meownager | Anniversary rosette |

Lunar New Year returns in 2028 with new dates and the same items, so anyone who missed some can finish the set.

## Still to build

- Festive finds in the Collection, as a "Festival finds" section beside souvenirs.
- The visiting cat in the room on goal days during the event, as well as on the event card.
- Room themes for events (they come with the Shop's room themes in Phase 2, earned by walking, never sold).
- A notification when an event starts, within the daily notice limit.
