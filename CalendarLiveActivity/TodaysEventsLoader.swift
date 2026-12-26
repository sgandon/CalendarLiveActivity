import EventKit
import Foundation

enum CalendarAccessStatus: Equatable {
    case notDetermined
    case denied
    case restricted
    case fullAccess
    case writeOnly

    var isReadable: Bool {
        self == .fullAccess
    }

    var displayName: String {
        switch self {
        case .notDetermined: return String(localized: "Not requested")
        case .denied: return String(localized: "Denied")
        case .restricted: return String(localized: "Restricted")
        case .fullAccess: return String(localized: "Granted")
        case .writeOnly: return String(localized: "Write only — full access needed")
        }
    }
}

enum TodaysEventsLoader {
    /// Live Activity content is limited to 4 KB, so the snapshot carries a
    /// bounded number of events. Hiding one lets the next move up.
    private static let maxStoredEvents = 20
    private static let store = EKEventStore()

    static var accessStatus: CalendarAccessStatus {
        let status = EKEventStore.authorizationStatus(for: .event)
        switch status {
        case .notDetermined:
            return .notDetermined
        case .denied:
            return .denied
        case .restricted:
            return .restricted
        case .fullAccess:
            return .fullAccess
        case .writeOnly:
            return .writeOnly
        @unknown default:
            return .denied
        }
    }

    @MainActor
    static func requestAccess() async -> Bool {
        do {
            let granted = try await store.requestFullAccessToEvents()
            return granted
        } catch {
            return false
        }
    }

    static func loadContentState(now: Date = Date()) throws -> EventActivityAttributes.ContentState {
        let hidden = HiddenEventsStore.hiddenIDs
        let all = try todaysEvents(now: now)
        let events = all.filter { !hidden.contains($0.id) }
        return EventActivityAttributes.ContentState(
            dayLabel: Self.dayLabelFormatter.string(from: now),
            events: Array(events.prefix(maxStoredEvents)),
            hiddenCount: all.count - events.count
        )
    }

    static func todaysEvents(now: Date = Date()) throws -> [EventActivityAttributes.EventItem] {
        guard accessStatus.isReadable else {
            throw LoaderError.noAccess
        }

        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: now)
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else {
            throw LoaderError.invalidDateRange
        }

        let predicate = store.predicateForEvents(
            withStart: startOfDay,
            end: endOfDay,
            calendars: nil
        )
        return deduplicated(
            store.events(matching: predicate)
                .sorted { $0.startDate < $1.startDate }
        )
        .map(makeItem)
    }

    private static func makeItem(_ event: EKEvent) -> EventActivityAttributes.EventItem {
        let time: String
        if event.isAllDay {
            time = String(localized: "All day")
        } else {
            time = timeFormatter.string(from: event.startDate)
        }

        let title = event.title?.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayTitle = (title?.isEmpty == false) ? title! : String(localized: "Untitled")
        return EventActivityAttributes.EventItem(
            id: fingerprint(for: event),
            time: time,
            title: displayTitle
        )
    }

    /// Drop an event only when another event has the same start time and the
    /// same description. Different calendars can share a start time.
    private static func deduplicated(_ events: [EKEvent]) -> [EKEvent] {
        var seen = Set<String>()
        return events.filter { event in
            seen.insert(fingerprint(for: event)).inserted
        }
    }

    private static func fingerprint(for event: EKEvent) -> String {
        let description = (event.title ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let start = event.startDate?.timeIntervalSince1970 ?? 0
        return "\(start)|\(description)"
    }

    private static let dayLabelFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("EEEdMMM")
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }()

    enum LoaderError: LocalizedError {
        case noAccess
        case invalidDateRange

        var errorDescription: String? {
            switch self {
            case .noAccess:
                return String(localized: "Calendar access is required to show today’s events.")
            case .invalidDateRange:
                return String(localized: "Could not determine today’s date range.")
            }
        }
    }
}
