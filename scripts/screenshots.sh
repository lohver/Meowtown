#!/bin/bash
# Takes screenshots of key screens on the simulator for visual checks. Used by CI.
# Usage: scripts/screenshots.sh <simulator-udid> [output-folder]
set -uo pipefail
UDID="$1"
BUNDLE=com.lohver.meowtown
OUT="${2:-Screenshots}"
mkdir -p "$OUT"
APP=$(find ~/Library/Developer/Xcode/DerivedData -path "*Debug-iphonesimulator/Meowtown.app" -maxdepth 6 | head -1)
if [ -z "$APP" ]; then echo "App not found"; exit 1; fi
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b
xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 || true
xcrun simctl install "$UDID" "$APP"

shot() {
  local name="$1"; shift
  xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
  xcrun simctl launch "$UDID" "$BUNDLE" -inMemory -demoSteps "$@" >/dev/null
  sleep 6
  xcrun simctl io "$UDID" screenshot "$OUT/$name.png" >/dev/null && echo "Saved $name"
}

shot onboarding
shot onboarding-notifications -screen notifyOnboarding
shot day-one -dayOne -demoHour 9
shot home-morning -demoPlayer -demoHour 9
shot home-afternoon -demoPlayer -demoHour 14
shot home-evening -demoPlayer -demoHour 20
shot house -demoPlayer -demoHour 9 -screen house
shot build-room -demoPlayer -demoHour 9 -screen buildRoom
shot decorate -demoPlayer -demoHour 20 -screen decorate
shot tap-mochi -demoPlayer -demoHour 20 -screen tapMochi
shot dress-up -demoPlayer -screen dressUp
shot collection -demoPlayer -screen collection
shot diary -demoPlayer -screen diary
shot me -demoPlayer -screen me
shot cosy -demoPlayer -demoHour 20 -screen cosy
shot town -demoPlayer -screen town
shot new-land -demoPlayer -screen town -newLand
shot friend-town -demoPlayer -screen friendTown -allExplored
shot town-postcard -demoPlayer -screen townPostcard
shot kitchen -demoPlayer -screen kitchen
shot widgets -demoPlayer -demoHour 14 -screen widgets
shot notification-settings -demoPlayer -screen notificationSettings
shot wake-alarm -demoPlayer -screen wakeAlarm
shot state-no-steps -dayOne -noSteps -demoHour 13
shot state-zoomies -demoPlayer -zoomies -demoHour 9
shot state-goal-reached -demoPlayer -goalReached -demoHour 20
shot state-rest-day -demoPlayer -restDay -demoHour 19
shot home-corkboard -demoPlayer -demoHour 20
shot guest-book -demoPlayer -demoHour 20 -screen guestBook
shot activity -demoPlayer -screen activity
shot friends -demoPlayer -screen friends
shot visit -demoPlayer -demoHour 14 -screen visit
shot postcard -demoPlayer -goalReached -demoHour 20 -screen postcard
shot decorate-walls -demoPlayer -demoHour 20 -screen decorate
