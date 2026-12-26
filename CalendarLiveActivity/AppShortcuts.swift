import AppIntents

struct CalendarLiveActivityShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartTodaysCalendarIntent(),
            phrases: [
                "Start \(.applicationName) calendar",
                "Show today’s calendar with \(.applicationName)",
                "Start Today’s Calendar in \(.applicationName)"
            ],
            shortTitle: "Start Today’s Calendar",
            systemImageName: "calendar.badge.clock"
        )    }
}
