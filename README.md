# CalendarLiveActivity

Native Swift iOS app that shows **today’s calendar events** as an ActivityKit **Live Activity** on the Lock Screen (and Dynamic Island). A one-time **Shortcuts Time of Day** automation starts it daily—no server required.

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

## Daily automation (Shortcuts)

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
