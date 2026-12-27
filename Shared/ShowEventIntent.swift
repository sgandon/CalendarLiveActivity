import ActivityKit
import AppIntents
import Foundation

/// Replaces the list of the Live Activity with the details of one event.
struct ShowEventIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Show Event"
    static var description = IntentDescription("Shows an event’s details in today’s calendar Live Activity.")
    static var isDiscoverable = false

    @Parameter(title: "Event ID")
    var eventID: String

    init() {}

    init(eventID: String) {
        self.eventID = eventID
    }

    func perform() async throws -> some IntentResult {
        // The system runs this in the app's process. The widget only needs the
        // type to build its buttons.
        #if !WIDGET_EXTENSION
        await LiveActivityController.showEvent(eventID)
        #endif
        return .result()
    }
}

/// Goes back from the details of an event to the list.
struct ShowTodaysEventsIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Show Today’s Events"
    static var description = IntentDescription("Goes back to the list in today’s calendar Live Activity.")
    static var isDiscoverable = false

    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        await LiveActivityController.showList()
        #endif
        return .result()
    }
}
