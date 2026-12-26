import ActivityKit
import Foundation

struct EventActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var dayLabel: String
        var events: [EventItem]
        var hiddenCount: Int

        var summaryLine: String {
            switch events.count {
            case 0 where hiddenCount > 0: return String(localized: "All events hidden")
            case 0: return String(localized: "No events")
            default: return String(localized: "\(events.count) events")
            }
        }
    }

    struct EventItem: Codable, Hashable, Identifiable {
        var id: String
        var time: String
        var title: String
    }

    /// Fixed label for this activity instance (e.g. "Today's calendar").
    var title: String
}

/// The scheme must match `CFBundleURLTypes` in the app's Info.plist.
enum DeepLink {
    static let scheme = "calendarliveactivity"
    static let todaysEvents = URL(string: "\(scheme)://today")!
}
