#!/bin/bash
# Launch the native app on a new disposable simulator. No Apple account or data.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
xcrun simctl list devices available -j > build/simulators.json
device=$(python3 - <<'PY'
import json
devices = json.load(open("build/simulators.json"))["devices"]
for key in sorted(devices,reverse=True):
    if "SimRuntime.iOS-" not in key:
        continue
    phones = [d for d in devices[key] if d["name"].startswith("iPhone")]
    if phones:
        phones.sort(key=lambda d: (d["name"] not in ("iPhone 17","iPhone 16","iPhone 15"),len(d["name"])))
        print(phones[0]["udid"])
        break
else:
    raise SystemExit("No iPhone Simulator runtime installed")
PY
)
xcrun simctl bootstatus "$device" -b > build/boot.log &
boot=$!
xcodebuild -quiet -project PrayerFocus.xcodeproj -scheme PrayerFocus \
    -configuration Debug -destination "platform=iOS Simulator,id=$device" \
    -derivedDataPath "$PWD/build/SimDerived" CODE_SIGNING_ALLOWED=NO \
    CODE_SIGNING_REQUIRED=NO build
wait "$boot"
app=build/SimDerived/Build/Products/Debug-iphonesimulator/PrayerFocus.app
bundle=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")
xcrun simctl install "$device" "$app"
xcrun simctl launch "$device" "$bundle"
sleep 8
xcrun simctl spawn "$device" launchctl list | grep -F "$bundle"
xcrun simctl io "$device" screenshot build/Prayer-Focus.png
