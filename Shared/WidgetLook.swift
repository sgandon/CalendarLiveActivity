import Foundation

/// The designs the user can choose for the Live Activity.
enum WidgetLook: String, Codable, CaseIterable, Identifiable {
    case list, nextUp, timeline, agenda, tiles

    var id: String { rawValue }

    var name: String {
        switch self {
        case .list: return String(localized: "Clean list")
        case .nextUp: return String(localized: "Next up")
        case .timeline: return String(localized: "Day timeline")
        case .agenda: return String(localized: "Agenda")
        case .tiles: return String(localized: "Tiles")
        }
    }

    var summary: String {
        switch self {
        case .list: return String(localized: "Up to 5 events in large text")
        case .nextUp: return String(localized: "The next event with a countdown, then what follows")
        case .timeline: return String(localized: "The shape of your day, then upcoming events")
        case .agenda: return String(localized: "Up to 4 events with start and end times")
        case .tiles: return String(localized: "Up to 6 colored tiles")
        }
    }

    /// These looks depend on the current time, so they need a new render when
    /// an event starts or ends.
    var dependsOnCurrentTime: Bool {
        self == .nextUp || self == .timeline
    }

    private static let key = "widgetLook"

    static var selected: WidgetLook {
        get {
            DailySchedulePreferences.defaults.string(forKey: key).flatMap(WidgetLook.init) ?? .list
        }
        set {
            DailySchedulePreferences.defaults.set(newValue.rawValue, forKey: key)
        }
    }

    private static let timelineStartsNowKey = "timelineStartsNow"

    /// Whether Day timeline starts at the current hour instead of showing the
    /// whole day. On by default.
    static var timelineStartsNow: Bool {
        get { DailySchedulePreferences.defaults.object(forKey: timelineStartsNowKey) as? Bool ?? true }
        set { DailySchedulePreferences.defaults.set(newValue, forKey: timelineStartsNowKey) }
    }
}
