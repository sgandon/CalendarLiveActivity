import ActivityKit
import Foundation

struct EventActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var look: WidgetLook
        var events: [EventItem]
        var hiddenCount: Int
        /// Events left out of `events` to respect the Live Activity size limit.
        var omittedCount: Int
        /// Day timeline starts at the current hour.
        var timelineStartsNow: Bool

        init(
            look: WidgetLook,
            events: [EventItem],
            hiddenCount: Int = 0,
            omittedCount: Int = 0,
            timelineStartsNow: Bool = false
        ) {
            self.look = look
            self.events = events
            self.hiddenCount = hiddenCount
            self.omittedCount = omittedCount
            self.timelineStartsNow = timelineStartsNow
        }

        /// Tolerates content written by an older version of the app, so that a
        /// running activity can still be updated after an app update.
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            look = (try? container.decode(WidgetLook.self, forKey: .look)) ?? .list
            events = (try? container.decode([EventItem].self, forKey: .events)) ?? []
            hiddenCount = (try? container.decode(Int.self, forKey: .hiddenCount)) ?? 0
            omittedCount = (try? container.decode(Int.self, forKey: .omittedCount)) ?? 0
            timelineStartsNow = (try? container.decode(Bool.self, forKey: .timelineStartsNow)) ?? false
        }

        var totalCount: Int { events.count + omittedCount }

        var summaryLine: String {
            switch totalCount {
            case 0 where hiddenCount > 0: return String(localized: "All events hidden")
            case 0: return String(localized: "No events")
            default: return String(localized: "\(totalCount) events")
            }
        }

        /// The system renders the activity again at its stale date. Looks that
        /// depend on the time use it to move on when an event starts or ends.
        func staleDate(after now: Date = Date()) -> Date? {
            guard look.dependsOnCurrentTime else { return nil }
            return events
                .filter { !$0.isAllDay }
                .flatMap { [$0.start, $0.end] }
                .filter { $0 > now }
                .min()
        }

        var content: ActivityContent<ContentState> {
            ActivityContent(state: self, staleDate: staleDate())
        }
    }

    struct EventItem: Codable, Hashable, Identifiable {
        var id: String
        var title: String
        var start: Date
        var end: Date
        var isAllDay: Bool
        /// Calendar color as 0xRRGGBB.
        var color: Int

        /// Short keys: Live Activity content is limited to 4 KB.
        enum CodingKeys: String, CodingKey {
            case id = "i", title = "t", start = "s", end = "e", isAllDay = "a", color = "c"
        }

        var time: String {
            isAllDay ? String(localized: "All day") : Self.timeFormatter.string(from: start)
        }

        var endTime: String {
            Self.timeFormatter.string(from: end)
        }

        private static let timeFormatter: DateFormatter = {
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            formatter.dateStyle = .none
            return formatter
        }()

        func overlaps(_ other: EventItem) -> Bool {
            id != other.id && !isAllDay && !other.isAllDay && start < other.end && other.start < end
        }
    }

    /// Fixed label for this activity instance (e.g. "Today's calendar").
    var title: String
}

/// The scheme must match `CFBundleURLTypes` in the app's Info.plist.
enum DeepLink {
    static let scheme = "calendarliveactivity"
    static let todaysEvents = URL(string: "\(scheme)://today")!
}
