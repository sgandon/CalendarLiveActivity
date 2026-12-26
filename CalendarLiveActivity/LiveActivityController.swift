import ActivityKit
import Foundation

enum LiveActivityController {
    @discardableResult
    static func startTodaysCalendar() async throws -> Activity<EventActivityAttributes> {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            throw ControllerError.liveActivitiesDisabled
        }

        let state = try TodaysEventsLoader.loadContentState()
        return try await LiveActivityPresenter.present(state)
    }

    /// Reloads today's events into the visible activity. Does nothing if no
    /// activity is running.
    static func refreshVisibleActivity() async throws {
        guard let activity = Activity<EventActivityAttributes>.activities.first else {
            return
        }
        let state = try TodaysEventsLoader.loadContentState()
        await activity.update(ActivityContent(state: state, staleDate: nil))
    }

    enum ControllerError: LocalizedError {
        case liveActivitiesDisabled

        var errorDescription: String? {
            switch self {
            case .liveActivitiesDisabled:
                return String(localized: "Live Activities are disabled. Enable them in Settings.")
            }
        }
    }
}
