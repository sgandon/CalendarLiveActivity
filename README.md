# CalendarLiveActivity

Native Swift iOS app that shows **today’s calendar events** as an ActivityKit **Live Activity** on the Lock Screen (and Dynamic Island). A one-time **Shortcuts Time of Day** automation starts it daily—no server required.

The Live Activity comes in five looks (Clean list, Next up, Day timeline, Agenda, Tiles), chosen in the app under **Widget look**. **Hide past events**, off by default, leaves out the events that are over in every look. Without a server, iOS refreshes the widget once at the next event start or end, then whenever the app is opened.

## Requirements

- macOS with **Xcode 15+**
- iOS **17+** (physical iPhone recommended for Lock Screen / Dynamic Island)
- Calendar access + Live Activities enabled on the device

## Project layout

```
CalendarLiveActivity/          Settings UI, EventKit, LiveActivityIntent, start helper
CalendarLiveActivityWidget/    Live Activity Lock Screen + Dynamic Island UI
Shared/                        Activity attributes + daily schedule preferences (App Group)
project.yml                    XcodeGen definition (regenerate the .xcodeproj)
```

## Open & run

1. Open the project:
   ```bash
   open CalendarLiveActivity.xcodeproj
   ```
2. Select the **CalendarLiveActivity** scheme and an iPhone destination.
3. Set your **Team** under Signing & Capabilities for the app and widget (App Groups must be enabled for both).
4. Press **Run** (⌘R).
5. Grant calendar access, set start time + duration, tap **Start now**, then lock the phone to preview.

Regenerate after editing `project.yml`:

```bash
xcodegen generate
```

## Release to TestFlight

One-time setup:

1. Sign in to your Apple Developer account in **Xcode → Settings → Accounts**.
2. Open the project and check **Signing & Capabilities** for both targets: Xcode registers the bundle IDs and App Group with Apple.
3. Create the app in [App Store Connect](https://appstoreconnect.apple.com/apps) with the bundle ID `com.sgandon.CalendarLiveActivity`.
4. In **Xcode → Settings → Accounts → Manage Certificates…**, click **+ → Apple Distribution**.
5. In App Store Connect, under **Users and Access → Integrations → App Store Connect API**, create a team key with the **App Manager** role. Move the downloaded `AuthKey_….p8` to `~/.appstoreconnect/private_keys/` and save the Issuer ID in `~/.appstoreconnect/issuer_id`. Never commit either one.

Then, for each release:

```bash
./scripts/testflight.sh
```

The script needs Xcode 27 or later in `/Applications/Xcode.app`. If yours is elsewhere, set `DEVELOPER_DIR` to its `Contents/Developer` folder.

Build numbers are set automatically from the date and time. To change the version, edit `MARKETING_VERSION` for both targets in `project.yml` and run `xcodegen generate`.

## Daily automation (Shortcuts)

Step-by-step guide for users: [English](https://sgandon.github.io/CalendarLiveActivity/) · [Français](https://sgandon.github.io/CalendarLiveActivity/fr/). The pages live in `docs/` and are served by GitHub Pages. The steps below are for iOS 26 and earlier; the guide also covers iOS 27.

In the app, set your preferred **daily start time** and **duration**, then:

1. Open **Shortcuts → Automation → Time of Day**
2. Set the time to match the app (shown in Settings)
3. Add action **Start Today’s Calendar**
4. Turn off **Ask Before Running** / use **Run Immediately**

The intent loads events from **all calendars for today**, starts a Live Activity, and keeps it visible for your chosen duration (no mid-session updates). Works with Low Power Mode; no network required.

## How it fits together

| Piece | Role |
| --- | --- |
| `DailySchedulePreferences` | Start time + duration in App Group defaults |
| `TodaysEventsLoader` | EventKit snapshot of today’s events |
| `LiveActivityController` | `request` then `end` with `.after(duration)` dismissal |
| `StartTodaysCalendarIntent` | `LiveActivityIntent` for Shortcuts / Siri |
| `EventLiveActivity` | Lock Screen + Dynamic Island UI |
