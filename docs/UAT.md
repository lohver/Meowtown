# User acceptance tests

Each case is a person using the app, start to finish. Automated cases run as UI tests on the simulator
(`App/UITests/UATTests.swift`, test name in brackets). Device-only cases are in DEVICE-TESTS.md.

How they run:
- Every push: unit tests, store tests and the smoke tests (`SmokeTests.swift`).
- The full UAT suite: push main to the `uat` branch (or run the UAT workflow by hand), at each milestone and before Alvin tests on device. It takes about 20 minutes of macOS time, so it isn't run on every push.

When a case fails, the fix goes in the app (or the test, if the test was wrong), and the case number goes in the commit message.

## Getting started
- UAT-01 New player adopts a kitten: name, girl, coat, Health explainer, notifications "Not now", lands on Home in the living room. [testUAT01_adoptAKitten]
- UAT-02 Adopt stays off until girl, boy or rather not say is chosen. [testUAT02_adoptNeedsAChoice]
- UAT-03 Leaving the name empty gives the kitten the name Mochi. [testUAT03_emptyNameBecomesMochi]
- UAT-04 Day one: Colin's welcome, "Your only room so far", no room arrows. [testUAT04_dayOne]

## A day at home
- UAT-05 Move between rooms with the arrows; the title follows. [testUAT05_moveBetweenRooms]
- UAT-06 Tap the cat: Pet, Play, Treat, Dress up and Photo appear; Pet shows a purr. [testUAT06_petTheCat]
- UAT-07 Play: open the play screen and finish with Done playing. [testUAT07_play]
- UAT-08 Treat gives a treat from the jar first, then a fish, and says which. [testUAT08_treat]
- UAT-09 Dress up: put on an earned outfit, then take it off. [testUAT09_dressUp]
- UAT-10 House: open it and go into the kitchen. [testUAT10_houseToKitchen]
- UAT-11 Build the bathroom by chipping in finds; it becomes a room you can enter. [testUAT11_buildARoom]
- UAT-12 Decorate: put the lantern out, then away. [testUAT12_decorate]
- UAT-39 Decorate: choose mint walls for your living room; friends see them when they visit. [testUAT39_wallpaper]
- UAT-13 Cosy mode opens full screen and closes with Done. [testUAT13_cosyMode]
- UAT-14 No steps by late morning: the help card and Open the Health app button. [testUAT14_noSteps]
- UAT-15 Zoomies, goal reached and rest day show their cards. [testUAT15_dayStates]

- UAT-41 Goal reached: make today's postcard with steps, distance and finds; share it or save the image. [testUAT41_postcard]

## Town
- UAT-42 The town map shows the neighbourhood and how much is explored, the steps to the next area, and friends' houses; zoom in and out. [testUAT42_townMap]
- UAT-43 A walk uncovers new land: "New land found!" with the place and its finds; Explore it closes it. [testUAT43_newLand]
- UAT-44 Town on day one: just your house, and a welcome with Add a friend. [testUAT44_townDayOne]

- UAT-45 Projects: see what's being built with whom; open the park and chip in finds. [testUAT45_projects]
- UAT-46 Start a project: pick the fountain, choose a friend, start it; it appears under Building now. [testUAT46_startAProject]
- UAT-53 Friend page, as on the board (Q12): Jamie and Pepper, friends since when, built together, then Visit, Leave a gift (opens the gift sheet) and See Jamie's town. [testUAT53_friendPage]
- UAT-54 Friends, as on the board (V1): "N friends" above the title, the latest visit or gift at the top, Visit beside a cat at home (Join at a cat party), and Add a friend as an outlined button. Visit Jamie opens Jamie's room. [testUAT54_friendsListAsOnTheBoard]
- UAT-55 Town, as on the board (M1): your name on the town ("Alvin's Meowtown"), Share as a small round button beside Friends and Projects, and the shared building under the map with its progress and what it still needs. [testUAT55_townProjectAndShare]
- UAT-56 Home walk card, as on the board (02): the bar marks each find, for example 2k fish, 5k yarn and the surprise at the goal. [testUAT56_homeWalkMilestones]
- UAT-57 Collection, as on the board (C1): each cat sits on a peach square, unmet cats are a warm flat silhouette, and a met rare cat's tile says what she left you ("Left a bandana"). [testUAT57_collectionKeepsakeLine]
- UAT-58 Me, as on the board (N2): your initial with your cat, your name, then three tiles for friends, buildings and cats met. [testUAT58_meAsOnTheBoard]
- UAT-59 Seasonal event: on a goal day during Lunar New Year (pretend date 6 Feb 2027), Home shows the Lunar New Year card with days left, the first festive find (Mandarin orange) in colour and the rest as silhouettes, how many more goal days earn the golden goat, and Ang Ang the visiting cat. Outside the event dates there is no card. [testUAT59_seasonalEvent]
- UAT-60 Festival finds: on the same pretend day, Collection > Souvenirs shows Festival finds under the souvenirs, with Lunar New Year's mandarin orange by name and the rest as silhouettes named "???" (read as "Not found yet"). [testUAT60_festivalFinds]
- UAT-61 Event keepsake: on the 7th goal day of Lunar New Year (pretend date 7 Feb 2027 with six goal days before it), the keepsake moment opens: the golden goat bobbing with twinkles, "The golden goat is yours", how many goal days it took, and what's left to find. After Done, the event card says the goat is yours to keep. [testUAT61_eventKeepsake]
- UAT-63 Hold the room to pet: your cat purrs ("prrr") with hearts, without opening the actions. [testUAT63_holdToPet]
- UAT-64 Play: a feather on a stick; drag it and the cat stalks, wiggles and pounces. [testUAT64_playWithAFeatherOnAStick]
- UAT-65 Cosy mode: a tap shows just Done, with no instructions and no dimming switch, and Done tucks itself away after a few seconds. Dimming only happens on the charger after 5 minutes untouched (checked on a device, DEVICE-TESTS). [testUAT65_cosyModeDimsAtNight]
- UAT-66 No spares: a souvenir's page shows how many you have and never mentions spares. [testUAT66_everyFindCanBeUsed]
- UAT-67 Add a friend sits under the friends list, its outline whole. [testUAT67_addAFriendBelowTheList]
- UAT-68 Bond is three hearts a day: tapping your cat shows the bond card: the level and a heart meter to the next level, with today's three slots at the end of the fill (a hand for a pet, a feather for a play, a fish for a treat), outlined until earned and filled after. No heart counts in words. Pet once: "Purrrr. A heart for today's pet." with "You can also hold the room and stroke." under it, and the pet heart fills. [testUAT68_bondIsThreeHeartsADay]
- UAT-69 Building a room: minus and plus beside each find choose how many to add, and the bar shows them lighter before you add; "Add to the bathroom" adds them, "Add all I can" adds everything it can. No "Put in" or "You have" lines, and no buttons when there's nothing on your shelf it can use. [testUAT69_chooseWhatToAddToARoom]
- UAT-70 Keepsakes: Collection > Finds lists the keepsakes your cats left (Biscuit's bandana, the tiara) with where to use them; outfits can be worn from Dress up, and things like Sunday's picnic blanket placed from Decorate. [testUAT70_keepsakesCanBeUsed]
- UAT-62 Meet a cat on a walk: with 1,500 steps before 9am, Toast joins the walk. The moment shows the cat with a little hop, "Your morning walk", "Toast joined your walk", why ("Only comes out for early walkers") and the keepsake left (Sun hat). After Done, Toast is in the Collection. [testUAT62_meetToastOnAMorningWalk]
- UAT-47 Friend's town: from a friend's page, see their town and how much is explored. No help offer while your own town has new land. [testUAT47_friendsTown]
- UAT-48 Help a friend explore: with your town fully explored, choose to help Jamie; the page says your cat is helping and offers Stop helping. [testUAT48_helpAFriendExplore]
- UAT-49 Town postcard: from Town, Share your town shows the explored land with a cloud edge and a caption; no friend is named; Share postcard is there. [testUAT49_townPostcard]
- UAT-50 Kitchen treats: in the kitchen, cook a seaweed roll from finds; it goes in the jar. Treats can be given to your cat with Treat or left for a friend. [testUAT50_kitchenTreats]

## Collection
- UAT-16 Cats: open a cat you've met and read their story. [testUAT16_catDetail]
- UAT-51 Collection: one layout. A plain line says how many cats you've met (5 in the demo, 20 more to find), then rare cats, your regional cat, neighbourhood cats by neighbourhood, then friends' cats, marked as not part of your collection. No counts in headings. [testUAT51_collectionCount]
- UAT-52 Collection: tap a cat you haven't met (Toast). Her page says "Not met yet", shows her outline and exactly how to meet her (1,000 steps before 9am), and says she leaves a surprise keepsake. Her name and keepsake stay hidden. [testUAT52_unmetCatDetail]
- UAT-17 Souvenirs: open the fish and see where it was found. [testUAT17_souvenirDetail]

## Me and settings
- UAT-18 Diary and history open from Me. [testUAT18_diaryAndHistory]
- UAT-19 Change the daily goal; Me shows the new goal. [testUAT19_changeGoal]
- UAT-38 Switch the daily goal to distance; it's shown in km. Wheelchair pushes count like steps for finds and goals. [testUAT38_distanceGoal]
- UAT-20 Notifications: choose at most 1 a day. [testUAT20_notificationCap]
- UAT-21 Wake-up alarm shows the time and days. [testUAT21_wakeAlarm]
- UAT-22 Delete account: the button stays off until "delete" is typed; afterwards onboarding starts again. [testUAT22_deleteAccount]
- UAT-23 Help answers "Why aren't my steps showing?". [testUAT23_help]

## Friends
- UAT-24 Friends list shows Jamie, Sam, Priya and Wei Ling. [testUAT24_friendsList]
- UAT-25 Visit Jamie: a shy cat wants a slow blink first. [testUAT25_visitAShyCat]
- UAT-40 Group photo at Jamie's: both cats in a polaroid, saved to Photos; Jamie hears you took one. [testUAT40_groupPhoto]
- UAT-26 Leave a fish and a note for Pepper. [testUAT26_leaveAGift]
- UAT-27 Leave just a note. [testUAT27_justANote]
- UAT-28 Guest book from Me lists the notes; swipe to delete one. [testUAT28_guestBook]
- UAT-29 The bell opens Activity with gifts and notes. [testUAT29_activity]
- UAT-30 Add a friend shows the invite link and QR code (the demo player already has a name). [testUAT30_addAFriend]
- UAT-30b Add a friend with no name set: you are asked what friends should call you first, and Continue works once you type it. [testUAT30b_addAFriendAsksForYourName]
- UAT-31 Block Sam: he leaves the list. [testUAT31_block]
- UAT-34 A friend's cat visiting you shows in the room with Say hello. [testUAT34_visitorAtHome]
- UAT-36 Coming back after hours away: your cat is home with a souvenir from a friend's house; Put it on the shelf closes the card. [testUAT36_welcomeHome]
- UAT-37 Visiting Sam while Kiwi is out: an empty room, no cat actions, and you can still leave a gift. [testUAT37_friendsCatIsOut]
- UAT-35 Visiting Jamie shows her own room (blue walls), with Pepper and your cat. [testUAT35_friendsHaveTheirOwnRoom]

## Accessibility
- UAT-32 Apple's accessibility audit on Home, Collection and Me. [testUAT32_accessibilityAudit]
- UAT-33 Home at the largest text size: nothing important is cut off. [testUAT33_largestText]

## Found by the first run (28 of 33 passed)
- UAT-16 No cat in the collection could ever be met: nothing added cats. Fixed: friends' cats join when you add the friend, and Biscuit follows you home on your first goal day (as on the board). Drizzle, Duchess and Kopi arrive with rain, cat parties and community cats.
- UAT-30 The QR code was invisible to VoiceOver. Fixed: it's labelled now.
- UAT-01, 03, 04 The welcome card is read as one card, so the test now looks for it as a card (test fix).
- Accessibility audit: cat hints in Collection were cut off at large text sizes, rows in Me cut off their values, and the walk card's progress bar was a tiny separate element. Fixed: hints wrap, Me rows stack at large sizes, the walk card reads as one.

## Found by the Intel run (35 of 37 passed)
- UAT-01, 03 A new player who had already walked that day got finds straight away, which hid Colin's welcome: it only showed with an empty shelf. Fixed: the welcome shows all of adoption day, with wording for a shelf that already has something on it.
- Accessibility: the Say hello button was smaller than 44 points. Fixed. The audit now fails the build for missing labels, small tap areas, cut-off text and wrong traits.

## Found while writing these
- Goal settings offered Distance and Wheelchair pushes, but the app only read steps from Health. Fixed: distance and wheelchair pushes are read too; pushes count like steps for finds, and a distance goal shows in km.
- The picture button on every screen showed the letter A for everyone. Fixed: your initial once you've given your name, otherwise your cat's face.
- Two help texts gave different paths to the Health settings. Fixed: both say the same now.
- First device test (Alvin): petting gave little feedback and the bond rose almost instantly; in play the cat stuck to the finger and the phone buzzed nonstop. Fixed: each pet shows a purr with hearts in the room and only 5 pets a day grow the bond; the cat chases at its own pace and pounces once at a time.
- Second device round (Alvin, 18 points): see DECISIONS 2026-12-06. Spares removed; idle behaviours; pet by holding the room; treat and play animations; feather on a stick; Duo columns follow the real fold; seated and book postures; Cosy mode fills the screen and dims at night; walk bar dots; Add a friend below the list; iCloud error codes shown; Lock Screen shows when it last updated.
- Sixth device round (Alvin, 6 points): no hand when petting; varied hellos; the cat plans a realistic day (long naps, meals, water, play, zoomies) and only moves by walking; keepsakes usable and listed (UAT-70); one celebration sheet at a time, so "Put it on the shelf" always closes; pinch to zoom removed.
- Fifth device round (Alvin, 12 points): see DECISIONS 2026-12-06. Bond carried over from before the hearts; hearts are pet, play and treat; heart meter; bigger pet hearts and a hint that holding works; Play says how many steps to the next play; cosy mode rests only on the charger when untouched; room building uses minus and plus; smoother pinch; the widget hears about walks in the background; instant photo review.
- Fourth device round (Alvin, 9 points): see DECISIONS 2026-12-06. Lying and sitting cats the same size; new lying face; thoughts stay inside the room; the hand strokes the head; no play when too sleepy; bond is three hearts a day (UAT-68); photo review after the shutter; widgets show the decorated room and when they last updated.

## iPhone Duo, open (simulated)
Run by `DuoTests` on an iPad simulator in landscape with `-duoOpen`: the app is framed at the open Duo's size (890 by 626 points) with the fold down the middle. Every case also checks that nothing tappable touches the middle 48 points. Screens without an open layout yet are added as their layouts land. The real fold is read once the CI runners have Xcode 27.1.
- DUO-01 Home, as on the board (Duo1): two neighbouring rooms joined edge to edge across the whole width; Decorate, Cosy mode, Activity and Me in the header on the right; room bar and walk on the left, visitors and tips on the right. [testDuo01_homeTwoRooms]
- DUO-02 Tap Mochi, as on the board (DuoM): pet, play, treat, dress up and photo on the left; what Mochi says and the bond on the right. [testDuo02_tapMochi]
- DUO-03 Town, as on the board (Duo5): the map fills the whole screen and crosses the fold. The town name, Friends, Projects and Share float in the left half; projects, the next area and zoom float in the right half. Nothing tappable on the fold. [testDuo03_town]
- DUO-04 Town on day one: the welcome card and Add a friend stay on one side. [testDuo04_newPlayerTown]
- DUO-05 No screen says Duo. [testDuo05_phoneNeverSaysDuo]
- DUO-06 Friends, as on the board (DuoF): the list on the left; the selected friend's page on the right with their cat at home, built together, Visit, Leave a gift and See their town. Picking Sam shows Sam. [testDuo06_friendsListAndDetail]
- DUO-07 Collection, as on the board (Duo3): a compact grid six to a row on the left; the selected cat's page on the right with a big portrait, her name, story, when you first met, how to meet her and her gift. [testDuo07_collectionGridAndDetail]
- DUO-08 Activity: what happened on one side, the selected moment on the other. [testDuo08_activityListAndDetail]
- DUO-09 Me, as on the board (DuoG): your name, how long you've had your cat, this week and three counts (friends, buildings, cats met) on the left; the full menu on the right. [testDuo09_me]
- DUO-10 House, as on the board (DuoB): the whole screen, with the house on the left and the selected room large on the right. Tapping a room previews it; Go to the bedroom takes you there; Room goes back. Other bottom sheets on Home become side panels. [testDuo10_houseAcrossBothHalves]
- DUO-11 Dress up, as on the board (DuoC): your cat large on the left, the outfits on the right. [testDuo11_dressUpAcrossBothHalves]
- DUO-12 Kitchen as a side panel beside the room. [testDuo12_kitchenAsSidePanel]
- DUO-13 Tabs: on the open Duo the tab bar sits in the right half with icons and names side by side, never across the fold; tapping Town opens the town. [testDuo13_tabsInTheRightHalf]
