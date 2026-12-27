import ActivityKit
import AppIntents
import Foundation

struct HideEventIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Hide Event"
    static var description = IntentDescription("Hides an event from today’s calendar Live Activity.")
    static var isDiscoverable = false

    @Parameter(title: "Event ID")
    var eventID: String

    init() {}

    init(eventID: String) {
        self.eventID = eventID
    }

    func perform() async throws -> some IntentResult {
        HiddenEventsStore.hide(eventID)

        #if !WIDGET_EXTENSION
        // The detail view may have left events out to make room.
        if Activity<EventActivityAttributes>.activities.first?.content.state.detail != nil {
            await LiveActivityController.showList()
            return .result()
        }
        #endif

        guard let activity = Activity<EventActivityAttributes>.activities.first else {
            return .result()
        }
        var state = activity.content.state
        let countBefore = state.events.count
        state.events.removeAll { $0.id == eventID }
        state.hiddenCount += countBefore - state.events.count
        await activity.update(state.content)
        return .result()
    }
}

/// Event IDs hidden from the Live Activity. The list only applies to the day
/// it was created on and is cleared automatically the next day.
enum HiddenEventsStore {
    private enum Key {
        static let ids = "hiddenEventIDs"
        static let day = "hiddenEventsDay"
    }

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: DailySchedulePreferences.appGroupID) ?? .standard
    }

    static var hiddenIDs: Set<String> {
        guard defaults.string(forKey: Key.day) == todayKey else { return [] }
        return Set(defaults.stringArray(forKey: Key.ids) ?? [])
    }

    static func hide(_ id: String) {
        var ids = hiddenIDs
        ids.insert(id)
        defaults.set(Array(ids), forKey: Key.ids)
        defaults.set(todayKey, forKey: Key.day)
    }

    static func unhide(_ id: String) {
        var ids = hiddenIDs
        ids.remove(id)
        defaults.set(Array(ids), forKey: Key.ids)
        defaults.set(todayKey, forKey: Key.day)
    }

    static func reset() {
        defaults.removeObject(forKey: Key.ids)
        defaults.removeObject(forKey: Key.day)
    }

    private static var todayKey: String {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        return "\(components.year ?? 0)-\(components.month ?? 0)-\(components.day ?? 0)"
    }
}

enum LiveActivityPresenter {
    static var activityTitle: String { String(localized: "Today's calendar") }

    /// The activity is left running so it can be updated in place. The system
    /// ends it after its own maximum duration.
    @discardableResult
    static func present(
        _ state: EventActivityAttributes.ContentState
    ) async throws -> Activity<EventActivityAttributes> {
        for existing in Activity<EventActivityAttributes>.activities {
            await existing.end(nil, dismissalPolicy: .immediate)
        }

        return try Activity.request(
            attributes: EventActivityAttributes(title: activityTitle),
            content: state.content,
            pushType: nil
        )
    }
}
