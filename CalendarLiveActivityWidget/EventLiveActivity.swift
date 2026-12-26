import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct EventLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: EventActivityAttributes.self) { context in
            LockScreenLiveActivityView(context: context)
                .widgetURL(DeepLink.todaysEvents)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.state.dayLabel, systemImage: "calendar")
                        .font(.caption)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.summaryLine)
                        .font(.caption.weight(.semibold))
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.attributes.title)
                        .font(.headline)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    EventListView(
                        events: context.state.events,
                        hiddenCount: context.state.hiddenCount,
                        maxVisible: 3
                    )
                }
            } compactLeading: {
                Image(systemName: "calendar")
            } compactTrailing: {
                Text(context.state.summaryLine)
                    .font(.caption2)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
            } minimal: {
                Image(systemName: "calendar")
            }
            .widgetURL(DeepLink.todaysEvents)
        }
    }
}

private struct LockScreenLiveActivityView: View {
    let context: ActivityViewContext<EventActivityAttributes>

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(context.attributes.title, systemImage: "calendar")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(context.state.dayLabel)
                    .font(.caption.weight(.semibold))
            }

            Text(context.state.summaryLine)
                .font(.headline)

            EventListView(
                events: context.state.events,
                hiddenCount: context.state.hiddenCount,
                maxVisible: 4
            )
        }
        .padding()
        .activityBackgroundTint(.black.opacity(0.35))
        .activitySystemActionForegroundColor(.white)
    }
}

/// Live Activities are capped at roughly 160 pt tall, so only a few rows fit
/// once each one carries a hide button.
private struct EventListView: View {
    let events: [EventActivityAttributes.EventItem]
    let hiddenCount: Int
    let maxVisible: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if events.isEmpty {
                Text(hiddenCount > 0
                     ? LocalizedStringKey("Open the app to unhide events")
                     : LocalizedStringKey("Nothing scheduled today"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ForEach(events.prefix(maxVisible)) { event in
                HStack(spacing: 8) {
                    Text(verbatim: "\(event.time) \(event.title)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Button(intent: HideEventIntent(eventID: event.id)) {
                        Image(systemName: "eye.slash")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(width: 24, height: 18)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Hide \(event.title)")
                }
            }

            if events.count > maxVisible {
                Text("+\(events.count - maxVisible) more")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview("Lock Screen", as: .content, using: EventActivityAttributes(title: "Today's calendar")) {
    EventLiveActivity()
} contentStates: {
    EventActivityAttributes.ContentState(
        dayLabel: "Fri 18 Sep",
        events: [
            .init(id: "1", time: "09:00", title: "Team standup"),
            .init(id: "2", time: "11:30", title: "Design review"),
            .init(id: "3", time: "15:00", title: "1:1"),
        ],
        hiddenCount: 0
    )
}
