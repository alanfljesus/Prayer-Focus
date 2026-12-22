#!/bin/bash
# Verify the iOS device binary and all three extensions without signing.
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild -version
./Scripts/check-day.sh
xcodebuild -project PrayerFocus.xcodeproj -scheme PrayerFocus \
    -configuration Release -destination 'generic/platform=iOS' \
    -derivedDataPath "$PWD/build/DerivedData" CODE_SIGNING_ALLOWED=NO \
    CODE_SIGNING_REQUIRED=NO build
app=build/DerivedData/Build/Products/Release-iphoneos/PrayerFocus.app
test -x "$app/PrayerFocus"
for ext in Monitor Shield Action; do
    test -x "$app/PlugIns/$ext.appex/$ext"
    plutil -lint "$app/PlugIns/$ext.appex/Info.plist"
done
plutil -lint "$app/Info.plist" "$app/PrivacyInfo.xcprivacy"
echo "Built the unsigned iPhone app with its daily monitor, shield and action extensions."
