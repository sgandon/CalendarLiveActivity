import CryptoKit
import EventKit
import Foundation
import UIKit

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
    /// Leaves room for the activity's own fields within the 4 KB.
    private static let maxStateSize = 3_500
    private static let maxTitleLength = 60
    private static let maxLocationLength = 100
    /// More than the detail view can show.
    private static let maxNotesLength = 320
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
        var state = EventActivityAttributes.ContentState(
            look: WidgetLook.selected,
            events: events,
            hiddenCount: all.count - events.count,
            hidesPastEvents: WidgetLook.hidesPastEvents
        )
        while try state.events.count > maxStoredEvents
            || JSONEncoder().encode(state).count > maxStateSize {
            // Past events go first when they are hidden anyway, or listed last
            // as in Next up. Hidden ones are not counted as "more".
            if state.hidesPastEvents || state.look == .nextUp,
               let past = state.events.firstIndex(where: { $0.isPast(at: now) }) {
                state.events.remove(at: past)
                if !state.hidesPastEvents { state.omittedCount += 1 }
            } else {
                state.events.removeLast()
                state.omittedCount += 1
            }
        }
        return state
    }

    /// `state` with the details of one of its events. Returns nil when the event
    /// is no longer in the calendar.
    static func addingDetail(
        of id: String,
        to state: EventActivityAttributes.ContentState
    ) throws -> EventActivityAttributes.ContentState? {
        guard let event = calendarEvent(id: id) else { return nil }
        var state = state
        state.detail = EventActivityAttributes.EventDetail(
            id: id,
            location: singleLine(event.location, maxLength: maxLocationLength),
            notes: singleLine(event.notes, maxLength: maxNotesLength)
        )
        // Going back to the list loads the events again.
        while try JSONEncoder().encode(state).count > maxStateSize,
              let last = state.events.lastIndex(where: { $0.id != id }) {
            state.events.remove(at: last)
            state.omittedCount += 1
        }
        return state
    }

    /// Notes often come with HTML tags, separator lines and blank lines, which
    /// would waste the little room there is.
    private static func singleLine(_ text: String?, maxLength: Int) -> String? {
        guard let text else { return nil }
        let result = text
            .replacingOccurrences(of: "</?[a-zA-Z][^>]*>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "[-_=*~]{4,}", with: " ", options: .regularExpression)
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
        return result.isEmpty ? nil : String(result.prefix(maxLength))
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

    /// Finds the calendar event behind an `EventItem.id`. The Live Activity can
    /// still be visible after midnight, so yesterday is searched too. Returns
    /// nil when the event was deleted, renamed or moved.
    static func calendarEvent(id: String, now: Date = Date()) -> EKEvent? {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        guard accessStatus.isReadable,
              let start = calendar.date(byAdding: .day, value: -1, to: today),
              let end = calendar.date(byAdding: .day, value: 1, to: today) else {
            return nil
        }
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        return store.events(matching: predicate).first { fingerprint(for: $0) == id }
    }

    private static func makeItem(_ event: EKEvent) -> EventActivityAttributes.EventItem {
        let title = event.title?.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayTitle = (title?.isEmpty == false) ? title! : String(localized: "Untitled")
        return EventActivityAttributes.EventItem(
            id: fingerprint(for: event),
            title: String(displayTitle.prefix(maxTitleLength)),
            start: event.startDate,
            end: event.endDate,
            isAllDay: event.isAllDay,
            color: rgb(event.calendar?.cgColor)
        )
    }

    private static func rgb(_ color: CGColor?) -> Int {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0
        UIColor(cgColor: color ?? UIColor.systemBlue.cgColor)
            .getRed(&red, green: &green, blue: &blue, alpha: nil)
        return [red, green, blue].reduce(0) { result, channel in
            result << 8 | Int((min(max(channel, 0), 1) * 255).rounded())
        }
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
        // Hashed to keep the Live Activity content small.
        return SHA256.hash(data: Data("\(start)|\(description)".utf8))
            .prefix(8)
            .map { String(format: "%02x", $0) }
            .joined()
    }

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
