# Game rules

These are the rules the code follows. Figures marked (tune) are starting values to adjust after testing.

## Steps

- Daily steps come from Apple Health (HealthKit). Read only: step count, and optionally walking distance and wheelchair pushes. Nothing is written back.
- Step data stays on the phone. It is never synced to iCloud, never shared with friends unless the user turns on "Show my step count", and never used for ads.
- Daily goal: set on day one from the average of the last two weeks (rounded to the nearest 500, minimum 3,000). Day one with no history: 5,000. The user can change it. Default after setup in the mock-ups: 7,000.
- Goal can count steps, or distance, or wheelchair pushes instead of steps.
- Rest days never punish. Streaks survive rest days (a streak counts days at goal; a day below goal pauses it, two in a row ends it) (tune).

## Finds

- Mochi heads out exploring at the first threshold and brings back finds at thresholds across the goal: by default 2,000 (fish), 5,000 (yarn) and the goal (a surprise). With "Spread finds across my goal" on, thresholds sit at 30%, 70% and 100% of the goal.
- Running steps (cadence above a running threshold, from HealthKit) count double towards finds, shown as "Zoomies". Not double for the goal.
- Find kinds: fish, yarn, leaf, flower, wood, stone, shell, twig, paper lantern, plus rare ones (golden bell). The surprise at the goal can be a rare find, an outfit, or a stray cat who follows Mochi home.
- Every find can be used: to build rooms, chip in to projects, cook treats or give to friends. The room shelf shows what you have now; when the last of a kind is used, it leaves the shelf (Alvin, 2026-12-06).

## Mochi

- One cat per player at launch. Name, sex (girl, boy, rather not say; wording follows the choice; neutral before choosing) and coat (ginger, calico, black, tuxedo) chosen on day one.
- Mochi moves between rooms in a gentle daily rhythm (kitchen in the morning, bedroom after lunch, living room in the evening). Home opens on whichever room she is in.
- Actions when you tap her: Pet (hold for a head rub, stroke to brush), Play (feather wand), Treat, Dress up, Photo.
- Play energy: up to 3 plays stored; every 1,000 steps refills one (tune).
- Bond is about care: up to three hearts a day, one each for a pet, a play and a treat. Walking isn't one of them (it already brings finds, land and play energy). Hearts never go away. Levels with friendly names at 7, 21, 45, 90, 150 and 240 hearts (level 4, best buddies, after about two weeks of full days; the top level after about three months). The bond card is a heart meter towards the next level; today's three hearts are slots at the end of the fill, marked with a hand, a feather and a fish, filled once earned. The Pet button's border fills as a ring while the cat purrs. Pet with the Pet button or by holding the room and stroking: a hand rubs the head, the cat closes their eyes, purrs ("prrr") and lots of hearts float up; the first pet of the day earns a heart. The Pet button mentions holding until you've tried it. When the cat is too sleepy to play, Play says how many steps until the next play instead of opening.
- Bond from before the hearts (points) carries over at the same level when the app updates.
- After the goal, walking further brings up to two bonus finds a day, one every extra 3,000 steps. They're the lighter finds (leaf, flower, twig, shell), so rooms and buildings keep their pace and a small goal feels just as complete.
- Rooms follow the clock: the window's sky, twinkling stars, a morning sunbeam with drifting dust, a made-up rainy afternoon now and then (never real weather), a passing bird, and touches in each room (kitchen steam, a dripping tap and bath bubbles, attic string lights, a flickering lantern).
- Your cat lives a realistic day in the room: asleep at night, long afternoon naps, loafing, meals at the food bowl and sips of water, batting a ball of yarn, the odd burst of zoomies. It only moves by walking.
- Keepsakes from rare cats are usable: outfits are worn from Dress up, everything else is placed in the living room from Decorate. Collection > Finds lists them.
- Play: one play is a 40-second session with a feather on a stick; the cat runs after it at a cat's pace and pounces when close: one hop, one tap of vibration, then a short rest. It only pounces again once the feather moves.
- Mochi is always home when you open the app, even if she was visiting a friend.

## Home

- The house starts with the living room. The kitchen, bedroom, bathroom and attic are built with finds, never bought. Costs follow habit formation: a first room in the first week and the whole house around day 66 for a regular walker (DECISIONS.md).
- Each room has seats for visiting cats. Cat furniture adds seats; decorations never take a seat. Starting living room: Mochi plus 3 guests.
- Decorate: furniture earned by walking goes in the living room or is put away. Room themes come with the Shop (Phase 2).

## Friends and visits

- Friends are added by invite link (App Clip), code or QR. Only added friends can visit. Never strangers.
- Friends' cats visit when there is a free seat. Mochi wanders to friends while you're away (setting). Quiet hours: no visits 10 pm to 8 am (setting).
- Three or more guests make a cat party. A party can bring a rare visitor (Duchess) within the hour; everyone present gets her in their collection.
- You can visit a friend's room, interact with their cat (slow blink, head rub, play together, treat), leave a gift (a find plus a note) or just a note, and take a group photo. Notes pin to a corkboard on the living room wall and are kept in the guest book.
- Blocking a friend removes their house from your town quietly. Things built together stay for both.

## Town

- The Town tab is a map that grows out from your house. Friends' houses sit around yours, closest friends nearest.
- Clouds cover unexplored land. Walking clears it: each area needs a step amount (about 2,000-2,500) (tune).
- The town grows in neighbourhoods. The first is Home meadow. Progress counts per neighbourhood. When one is fully explored, a road opens to the next (Riverside market). Nothing resets.
- When there is no new land for you, Mochi can help a friend explore: your steps clear their clouds and they keep what she uncovers.
- Projects: buildings built with chosen friends using finds. Small projects take a few days; large ones (the hawker centre) take weeks with 4-8 friends. Projects never fail or expire. Friends see "Alvin chipped in", never how much. A finished building appears in every builder's town, including friends abroad.
- Regional signature buildings: Singapore gets the hawker centre at launch.

## Collection

- Cats you've met and your finds. The total comes from the catalogue (docs/CATS.md): 25 at launch, the same in every region. Your own cat and friends' cats are shown but not counted. Undiscovered entries show a hint of how to find them. Rare cats have conditions, all from safe, everyday walking. The full list, how to meet each cat and her keepsake are in docs/CATS.md.
- A rare cat from a walk is a chance on each walk that meets her condition, and certain by the third. Landmark cats come when you uncover the place. Hints say what to do ("Likes early mornings"), never weather or time of night.
- Never reward walking in the rain, in bad weather or late at night. The rain hat is earned at 100,000 steps in all.
- Neighbourhood cats are met now and then on ordinary walks. Keepsakes are earned by meeting the cat only, never sold.
- Each town landmark makes its own finds turn up more often in the goal surprise, as its card says.

## Memories

- Mochi's diary: one entry per day, a few lines in Mochi's words, the day's steps and finds, and the day's Mochi cam pictures.
- Mochi cam: pictures Mochi takes herself at moments that matter (a find, a visitor, new land). Free for everyone.
- Postcards and the town postcard can be shared. Friends' names are hidden unless that friend agrees.

## Notifications

- At most 3 a day by default (choice of 1, 3 or 5). One evening nudge if close to the goal, never more.
- Optional wake-up alarm (AlarmKit), Stop and Snooze only.

## Cosy mode

- Full-screen ambient view of the house. Protects the screen (slow pixel shift, lower frame rate) and keeps the screen on only while charging. Dimming is only for power and the screen's life: on the charger, after 5 minutes untouched it rests dark, and a touch wakes it. No dimming by the clock. A tap shows just Done, which hides again after 4 seconds.

## Seasonal events

- An event runs for a week or two around a festival or season, one at a time. Home shows its card while it's on: days left, what you've found, and the keepsake still to earn.
- Each goal day during the event brings the next festive find. The keepsake comes on the 7th goal day of the event.
- Everything in an event is earned by walking; nothing can be bought. What you find is yours to keep, and the event comes back next year so you can finish the set.
- Events never ask for walking in the rain, in bad weather or late at night, and have no rankings.
- The calendar and how to publish an event are in docs/EVENTS.md.

## Later phases (not at launch)

- Phase 2: Shop (looks only, straight prices, no virtual currency), Meowtown Club (monthly looks, town styles, Mochi's view, second cat sooner, Cosy mode extras, unlimited memories), real cat portraits.
- Phase 3: community cats goal, community cat visitors, adoptable cats, charity share of Club revenue.
