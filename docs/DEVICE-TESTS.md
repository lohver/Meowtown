# Device tests for Alvin

Things the iOS Simulator can't prove. Tick them on a real iPhone or iPhone Duo.

## Setup (first time, on your Mac)
- [ ] Clone the repo, install XcodeGen (`brew install xcodegen`), run `xcodegen generate`, open `Meowtown.xcodeproj`
- [ ] Set your team under Signing for each target. Friends need the paid Apple Developer Program: a free personal team can't sign iCloud or push, so with a free team remove the iCloud and Push Notifications capabilities first, and friends show as not available yet
- [ ] Run on your Duo

## Friends between two phones (paid account, or TestFlight)
Two iPhones signed in to two different iCloud accounts.
- [ ] Phone A: Friends > Add a friend > share the link. Phone B taps it with Meowtown closed: Meowtown opens and A appears in Friends
- [ ] The same with Meowtown already open on phone B
- [ ] B visits A and leaves a gift with a note. Within a minute or so, A gets a notification (app closed) or sees it in Activity (app open); the note appears in A's guest book
- [ ] A's cat shows on B's Friends list with what it's doing, and never A's step count unless A turned that on
- [ ] Start a project together and chip in from both phones: both see the same progress
- [ ] Turn on flight mode on A, leave a note for B, turn it off: the note arrives
- [ ] B blocks A: A disappears from B's list, A's notes leave B's guest book, and nothing new from A arrives
- [ ] Delete account on A: B no longer sees A after a refresh

## Seasonal events
- [ ] In Xcode, Product > Scheme > Edit Scheme > Run > Arguments, add `-eventDay 2027-02-06` and run (Debug builds only; it pretends today is in Lunar New Year without touching your phone's clock or Health). Before your goal: the Lunar New Year card shows what's to come. After your goal: a festive find, Ang Ang sits in the living room, and Collection > Souvenirs shows Festival finds. Remove the argument afterwards

## Steps
- [ ] First launch: Colin's welcome, naming, coat choice, then the Health explainer and Apple's prompt
- [ ] Choosing Don't Allow in the Health prompt still lets you in, and the app explains how to turn steps on later
- [ ] Health permission prompt appears after our explainer
- [ ] Today's steps match the Health app within a minute or two
- [ ] Steps keep updating with the app closed (walk, then check the widget and Live Activity)
- [ ] Finds arrive at the right thresholds

## Feel
- [ ] Tap Mochi opens the action bar; Pet gives a soft purr you can feel
- [ ] Play: dragging the feather feels responsive and Mochi chases it
- [ ] Photo with Mochi: camera opens, Mochi can be dragged and pinched, the saved photo has Mochi in the same place
- [ ] Cosy mode keeps the screen on only while charging
- [ ] Mochi's animations feel smooth, pixels look crisp at every size
- [ ] Head rub and play gestures feel natural
- [ ] Text is readable at your usual text size, and at the largest

## iPhone Duo
- [ ] Opening the Duo moves the room onto the big screen without restarting
- [ ] Nothing important sits on the fold
- [ ] Folded positions are detected (seated, book, standing)

## Widgets, Live Activity, notifications and alarm
- Add the small and medium widgets and the Lock Screen widgets. They show today's steps and the next find, and update within about 30 minutes of walking.
- Walk with the app closed: the walk appears on the Lock Screen and in the Dynamic Island, and ends when you reach your goal. Settings > Walk on the Lock Screen turns it off.
- With the app closed, walk past 2,000 steps: a notification says what your cat found. Never more than your daily cap, and nothing between 10 pm and 7 am.
- In the evening (6 to 9 pm), at 70% or more of your goal, one "Nearly there" nudge.
- Set the wake-up alarm a few minutes ahead. It rings on silent, with Stop and Snooze. Snooze shows the sleeping cat for 9 minutes.
- Delete account: the alarm is cancelled and the widgets go back to their empty state.

## Friends (needs two Apple IDs, or Alvin plus one friend)
- Before the first device build: in Xcode, Signing and Capabilities, check iCloud shows CloudKit with the container iCloud.com.lohver.meowtown (Xcode creates it on first build).
- Town > Friends > Add a friend: enter your first name, then share the link. On the second phone, tap the link: Meowtown opens and the friend appears in Friends after a moment.
- Visit the friend, leave a spare find and a note. On their phone, pull to refresh Friends or reopen the app: the find is on the shelf, the note is on the corkboard and in the guest book.
- Block the friend: their notes go from the guest book, and they leave your friends list.
- Turn on airplane mode and leave a note: it says nothing went wrong, and sends when you're back online.

## Distance and wheelchair pushes
- Me > Daily goal > Distance: Home shows km, and the bar fills with distance walked.
- With wheelchair pushes in Health (an Apple Watch set to wheelchair use), pushes add to the day and bring finds like steps.
- The Health permission sheet lists steps, wheelchair pushes, walking and running distance, wheelchair distance and running speed.

## Round 5 checks (build after 124)
- Bond: after updating, your bond level is what it was before build 122, plus any hearts since.
- Cosy mode on the charger: untouched for 5 minutes it goes dark; a touch wakes it. Off the charger it never dims; the phone locks as usual.
- Widget: walk without opening the app, unlock the phone after an hour or so; the widget's steps and "Updated" time move on.
- Photo: the review appears the moment you press the shutter; front camera photos match the preview (mirrored).
- Town: pinch in and out over a house; it stays under your fingers.
