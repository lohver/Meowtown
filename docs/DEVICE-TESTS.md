# Device tests for Alvin

Things the iOS Simulator can't prove. Tick them on a real iPhone or iPhone Duo.

## Setup (first time, on your Mac)
- [ ] Clone the repo, install XcodeGen (`brew install xcodegen`), run `xcodegen generate`, open `Meowtown.xcodeproj`
- [ ] Set your team under Signing for each target (personal team is fine for testing)
- [ ] Turn on iCloud (CloudKit) and HealthKit capabilities if Xcode asks
- [ ] Run on your Duo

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
