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
        await activity.update(state.content)
    }

    /// Shows the details of an event in the visible activity, or the current
    /// list when the event is gone.
    static func showEvent(_ id: String) async {
        guard let activity = Activity<EventActivityAttributes>.activities.first else { return }
        if let state = try? TodaysEventsLoader.addingDetail(of: id, to: activity.content.state) {
            await activity.update(state.content)
        } else {
            await showList()
        }
    }

    static func showList() async {
        if (try? await refreshVisibleActivity()) != nil { return }
        guard let activity = Activity<EventActivityAttributes>.activities.first else { return }
        // The calendar cannot be read: keep the events that are there.
        let hidden = HiddenEventsStore.hiddenIDs
        var state = activity.content.state
        let countBefore = state.events.count
        state.events.removeAll { hidden.contains($0.id) }
        state.hiddenCount += countBefore - state.events.count
        state.detail = nil
        await activity.update(state.content)
    }

    /// Applies the saved look and options to the visible activity, if any.
    static func applyLook() async {
        // Which events fit depends on the look, so load them again.
        if (try? await refreshVisibleActivity()) != nil { return }
        for activity in Activity<EventActivityAttributes>.activities {
            var state = activity.content.state
            state.look = WidgetLook.selected
            state.hidesPastEvents = WidgetLook.hidesPastEvents
            await activity.update(state.content)
        }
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
