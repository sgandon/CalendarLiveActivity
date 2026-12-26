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
        case .timeline: return String(localized: "The shape of your day, then its events")
        case .agenda: return String(localized: "Up to 4 events with start and end times")
        case .tiles: return String(localized: "Up to 6 colored tiles")
        }
    }

    /// These looks show the current time, so they need a new render when an
    /// event starts, even if past events stay visible.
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

    private static let hidesPastEventsKey = "hidesPastEvents"

    /// Whether every look leaves out the events that are over. Off by default.
    static var hidesPastEvents: Bool {
        get { DailySchedulePreferences.defaults.bool(forKey: hidesPastEventsKey) }
        set { DailySchedulePreferences.defaults.set(newValue, forKey: hidesPastEventsKey) }
    }
}
