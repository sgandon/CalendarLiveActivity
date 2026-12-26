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
                // The insets keep both corners clear of the island's curve.
                DynamicIslandExpandedRegion(.leading) {
                    LogoMark()
                        .padding(.leading, 12)
                        .padding(.top, 3)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.summaryLine)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .padding(.trailing, 12)
                        .padding(.top, 3)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    EventsView(state: context.state, isCompact: true)
                }
            } compactLeading: {
                LogoMark()
            } compactTrailing: {
                Text(context.state.summaryLine)
                    .font(.caption2)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
            } minimal: {
                LogoMark()
            }
            .widgetURL(DeepLink.todaysEvents)
        }
    }
}

/// The three event rows of the app icon, simplified to stay readable at the
/// size of the Dynamic Island.
private struct LogoMark: View {
    private static let rows: [(color: Color, width: CGFloat)] = [
        (Color(red: 0.12, green: 0.56, blue: 1), 13),
        (Color(red: 0.24, green: 0.76, blue: 0.46), 10),
        (Color(red: 0.6, green: 0.39, blue: 0.97), 8),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Self.rows, id: \.width) { row in
                HStack(spacing: 2) {
                    Circle()
                        .fill(row.color)
                        .frame(width: 4, height: 4)
                    Capsule()
                        .fill(row.color.opacity(0.65))
                        .frame(width: row.width, height: 4)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Today's calendar")
    }
}
