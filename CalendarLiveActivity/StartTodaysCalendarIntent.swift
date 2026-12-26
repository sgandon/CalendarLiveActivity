import AppIntents
import ActivityKit

struct StartTodaysCalendarIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Start Today’s Calendar"
    static var description = IntentDescription(
        "Shows today’s calendar events as a Lock Screen Live Activity."
    )

    func perform() async throws -> some IntentResult {
        _ = try await LiveActivityController.startTodaysCalendar()
        return .result()
    }
}
