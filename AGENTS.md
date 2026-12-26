# AGENTS.md

## Localization

The app ships in English (source language) and French (`fr`). Keep the two in sync.

- Every user-facing string added or changed in English must get its French translation in the same change.
- Strings live in String Catalogs:
  - `Shared/Localizable.xcstrings`: app, widget, and App Intents text (used by both targets).
  - `CalendarLiveActivity/InfoPlist.xcstrings`: permission prompts from `Info.plist`.
  - `CalendarLiveActivity/AppShortcuts.xcstrings`: Siri / Shortcuts phrases.
- The catalog key is the English text. When you change English wording in code, rename the key and update the French value; remove keys that are no longer used.
- Counts use plural variations (`one` / `other`) in both languages.
- Text stored in a `String` before display is not localized automatically: use `String(localized:)`. Use `Text(verbatim:)` for data such as event titles.
- New catalog files must be added to the Resources phase of the right targets in `CalendarLiveActivity.xcodeproj`.
