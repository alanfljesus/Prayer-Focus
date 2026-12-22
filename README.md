# Prayer Focus for iPhone

A native SwiftUI app for iOS 16 and later. Choose apps in Apple’s Screen Time picker. When you open a selected app, iOS displays a prayer reminder until you confirm prayer. Your daily streak and a closing Bible verse appear after you pray. No account, server, analytics or database.

## Build status

The project includes an unsigned Xcode build check. An unsigned build cannot be installed on an iPhone. To test blocking on a device, the app and its extensions need Apple provisioning. There is no public TestFlight invitation yet.

## How the app works

- **Choose apps** asks for individual Screen Time authorization. You decide which apps, categories and websites to shield. Prayer Focus stores the selection as opaque tokens.
- **Begin prayer** offers an optional prayer prompt. You can turn prompts off in Settings. Leaving the session keeps the shield in place.
- **I’ve prayed** saves today’s local date once, clears the shield and shows the current streak with a verse from the King James Version.
- A Device Activity monitor checks the date at the next daily interval. iOS may defer callbacks until the device is in use. Opening Prayer Focus also checks the date.
- On iOS 26.5 and later with a compatible SDK, the shield button can open Prayer Focus. On earlier versions close the blocked app and open Prayer Focus manually.
- You can stop blocking in Prayer Focus settings or revoke access in iPhone Settings. This is a voluntary focus aid.

## Development

Run `./Scripts/check-day.sh` with Swift to check calendar and unlock behavior. On a Mac with Xcode 26 or later, `./Scripts/build-ios.sh` builds the unsigned app for iPhone and verifies that the monitor, shield configuration and shield action extensions are embedded.

For device builds, register a unique base bundle ID, its three child identifiers and a matching App Group. Use `Signing.local.xcconfig` to override `PRAYER_BUNDLE_ID` and set `DEVELOPMENT_TEAM`. Enable Family Controls and the shared App Group on all four targets. Keep signing material out of source control.

Screen Time enforcement must be tested on a real iPhone. Select one app and leave another unselected. Before prayer only the first should show the shield. Cancel a prayer and check again. After confirmation both should open normally. Check again the following day and after revoking access.
