import ActivityKit
import SwiftUI
import WidgetKit

struct EventLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: EventActivityAttributes.self) { context in
            EventsView(state: context.state)
                .activityBackgroundTint(EventsView.background.opacity(0.72))
                .activitySystemActionForegroundColor(.white)
                .widgetURL(DeepLink.todaysEvents)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "calendar")
                        .font(.caption)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.summaryLine)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    EventsView(state: context.state, isCompact: true)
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
