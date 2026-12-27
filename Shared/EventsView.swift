import AppIntents
import SwiftUI

typealias EventItem = EventActivityAttributes.EventItem

/// Draws today's events in the chosen look. Used by the Live Activity and by
/// the previews of the look picker, so both always match.
///
/// Live Activities are capped at 160 pt tall, so font sizes and row counts are
/// fixed to stay below it.
struct EventsView: View {
    let state: EventActivityAttributes.ContentState
    var now = Date()
    /// Fewer rows, for the expanded Dynamic Island.
    var isCompact = false
    /// Shows fixed times and inert hide buttons.
    var isPreview = false

    private static let dimmed = Color.white.opacity(0.6)
    private static let overlapColor = Color(red: 1, green: 0.72, blue: 0.3)

    static let background = Color(red: 0.07, green: 0.08, blue: 0.13)

    var body: some View {
        Group {
            if let detail = state.detail, let event = state.detailEvent {
                detailView(event, detail)
            } else if state.events.isEmpty {
                Text(state.hiddenCount > 0
                     ? LocalizedStringKey("Open the app to unhide events")
                     : LocalizedStringKey("Nothing scheduled today"))
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Self.dimmed)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(isCompact ? 0 : 16)
            } else if events.isEmpty {
                noMoreEvents
                    .padding(isCompact ? 0 : 16)
            } else {
                switch state.look {
                case .list: list
                case .nextUp: nextUp
                case .timeline: timeline
                case .agenda: agenda
                case .tiles: tiles
                }
            }
        }
        .foregroundStyle(.white)
        // Keeps the corners clear of the Dynamic Island's curve.
        .padding(isCompact ? [.horizontal, .bottom] : [], 6)
    }

    // MARK: - Looks

    private var list: some View {
        let rows = Array(events.prefix(isCompact ? 4 : 5))
        return Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: isCompact ? 6 : 8) {
            ForEach(rows) { event in
                GridRow {
                    eventButton(event, vertical: isCompact ? 3 : 4, leading: edge, trailing: 24) {
                        startTime(event, size: 15, weight: .medium, color: Self.dimmed)
                    }
                    bar(event, height: 18)
                    titleCell(event, size: 16, weight: .medium, more: event == rows.last ? totalCount - rows.count : 0, rowPitch: isCompact ? 25 : 27)
                }
                .frame(height: 19)
            }
        }
        .padding(.horizontal, isCompact ? 0 : 16)
        .padding(.vertical, isCompact ? 0 : 14)
    }

    private var agenda: some View {
        let rows = Array(events.prefix(isCompact ? 3 : 4))
        return Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 6) {
            ForEach(rows) { event in
                GridRow {
                    eventButton(event, vertical: 3, leading: edge, trailing: 24) {
                        VStack(alignment: .trailing, spacing: 0) {
                            startTime(event, size: 13, weight: .semibold, color: .white)
                            if !event.isAllDay {
                                Text(verbatim: event.endTime)
                                    .font(.system(size: 11).monospacedDigit())
                                    .foregroundStyle(Self.dimmed)
                                    .fixedSize()
                            }
                        }
                    }
                    .gridColumnAlignment(.trailing)
                    bar(event, height: 28)
                    titleCell(event, size: 16, weight: .semibold, more: event == rows.last ? totalCount - rows.count : 0, rowPitch: 35)
                }
                .frame(height: 29)
            }
        }
        .padding(.horizontal, isCompact ? 0 : 16)
        .padding(.vertical, isCompact ? 0 : 12)
    }

    private var nextUp: some View {
        let upcoming = self.upcoming
        let allDay = events.filter(\.isAllDay)
        // Past events come last: this look is about what is next.
        let past = events.filter { $0.isPast(at: now) }
        let others = upcoming.dropFirst() + past
        let following = Array(others.prefix(isCompact ? 1 : 2))
        let more = others.count - following.count + state.omittedCount
        let rest = allDay + past
        return VStack(alignment: .leading, spacing: 9) {
            if let next = upcoming.first {
                HStack(spacing: 12) {
                    bar(next, height: 58)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            countdown(to: next)
                                .font(.system(size: 11, weight: .bold).monospacedDigit())
                                .foregroundStyle(next.lightTint)
                            Spacer(minLength: 0)
                            if let event = allDay.first {
                                dot(event, size: 6)
                                Text(verbatim: event.title)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Self.dimmed)
                                    .lineLimit(1)
                                if allDay.count > 1 {
                                    Text(verbatim: "+\(allDay.count - 1)")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Self.dimmed)
                                }
                            }
                        }
                        HStack {
                            // Covers the bar and the lines above and below.
                            eventButton(next, vertical: 16, leading: 16 + edge) {
                                Text(verbatim: next.title)
                                    .font(.system(size: 21, weight: .bold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            hideButton(next, height: 58)
                        }
                        .frame(height: 25)
                        HStack(spacing: 6) {
                            Text(verbatim: "\(next.time) – \(next.endTime)")
                                .font(.system(size: 13).monospacedDigit())
                                .foregroundStyle(Self.dimmed)
                            if overlaps(next) {
                                Text("Overlap")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Self.overlapColor)
                            }
                        }
                    }
                }
                if !following.isEmpty {
                    Rectangle()
                        .fill(.white.opacity(0.15))
                        .frame(height: 0.5)
                    smallRows(following, size: 13, spacing: 4, more: more)
                }
            } else {
                noMoreEvents
                smallRows(Array(rest.prefix(3)), size: 14, spacing: 5, more: max(0, rest.count - 3) + state.omittedCount)
            }
        }
        .padding(.horizontal, isCompact ? 0 : 16)
        .padding(.vertical, isCompact ? 0 : 13)
    }

    private var timeline: some View {
        let candidates = events.filter { !$0.isAllDay } + events.filter(\.isAllDay)
        let rows = Array(candidates.prefix(isCompact ? 2 : 4))
        return VStack(alignment: .leading, spacing: 8) {
            DayTimeline(events: events, now: now, startsNow: state.hidesPastEvents, isPreview: isPreview)
            smallRows(rows, size: 14, spacing: 3, more: candidates.count - rows.count + state.omittedCount)
        }
        .padding(.horizontal, isCompact ? 0 : 16)
        .padding(.vertical, isCompact ? 0 : 9)
    }

    private var tiles: some View {
        let capacity = isCompact ? 4 : 6
        let fits = totalCount <= capacity
        let shown = Array(events.prefix(fits ? capacity : capacity - 1))
        return VStack(spacing: 6) {
            ForEach(Array(stride(from: 0, to: shown.count, by: 2)), id: \.self) { index in
                HStack(spacing: 6) {
                    tile(shown[index])
                    if index + 1 < shown.count {
                        tile(shown[index + 1])
                    } else if !fits {
                        Text("+\(totalCount - shown.count) more")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.85))
                            .frame(maxWidth: .infinity)
                            .frame(height: 41)
                            .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
        }
        .padding(isCompact ? 0 : 11)
    }

    private func tile(_ event: EventItem) -> some View {
        HStack(spacing: 0) {
            eventButton(event, leading: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 4) {
                        Text(verbatim: event.time)
                            .font(.system(size: 12, weight: .bold).monospacedDigit())
                            .foregroundStyle(event.lightTint)
                            .lineLimit(1)
                        if overlaps(event) {
                            Text("Overlap")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Self.overlapColor)
                                .lineLimit(1)
                        }
                    }
                    Text(verbatim: event.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
            hideButton(event, height: 41, trailing: 4)
        }
        .padding(.leading, 10)
        .padding(.trailing, 4)
        .frame(maxWidth: .infinity)
        .frame(height: 41)
        .background(event.tint.opacity(0.32), in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Detail

    /// One event in place of the list. The buttons set the height, and the
    /// notes get as many lines as the rest of the text leaves free.
    private func detailView(_ event: EventItem, _ detail: EventActivityAttributes.EventDetail) -> some View {
        let height: CGFloat = isCompact ? 98 : 136
        return HStack(spacing: 12) {
            // Stays clear of the Dynamic Island's curve.
            bar(event, height: isCompact ? height - 16 : height)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: event.title)
                    .font(.system(size: 17, weight: .bold))
                    .lineLimit(2)
                    .layoutPriority(3)
                Text(verbatim: event.isAllDay ? event.time : "\(event.time) – \(event.endTime)")
                    .font(.system(size: 13).monospacedDigit())
                    .foregroundStyle(Self.dimmed)
                    .lineLimit(1)
                    .layoutPriority(2)
                if let location = detail.location {
                    locationLink(event, location)
                        .layoutPriority(1)
                }
                if let notes = detail.notes {
                    Text(verbatim: notes)
                        .font(.system(size: 12))
                        .foregroundStyle(Self.dimmed)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            VStack(spacing: 0) {
                Button(intent: ShowTodaysEventsIntent()) {
                    detailButtonLabel("chevron.left", height: height / 3)
                }
                .accessibilityLabel("Back")
                Button(intent: HideEventIntent(eventID: event.id)) {
                    detailButtonLabel("eye.slash", height: height / 3)
                }
                .accessibilityLabel("Hide \(event.title)")
                Link(destination: DeepLink.event(event.id)) {
                    detailButtonLabel("info.circle", height: height / 3)
                }
                .accessibilityLabel("Details")
            }
            .buttonStyle(.plain)
            .padding(.trailing, -edge)
        }
        .frame(height: height)
        .padding(.horizontal, edge)
        .padding(.vertical, isCompact ? 0 : 12)
    }

    /// The tap area covers the gaps and reaches the edge of the widget.
    private func detailButtonLabel(_ symbol: String, height: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 48, height: height - 5)
            .background(.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 13))
            .frame(height: height)
            .padding(.trailing, edge)
            .contentShape(Rectangle())
    }

    private func locationLink(_ event: EventItem, _ location: String) -> some View {
        Link(destination: DeepLink.map(event.id)) {
            HStack(spacing: 4) {
                Image(systemName: location.lowercased().hasPrefix("http") ? "link" : "mappin")
                    .font(.system(size: 11, weight: .semibold))
                Text(verbatim: location)
                    .font(.system(size: 13, weight: .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(event.lightTint)
            .padding(.vertical, 7)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, -7)
        .accessibilityHint(location.lowercased().hasPrefix("http") ? Text(verbatim: "") : Text("Opens the map app"))
    }

    // MARK: - Parts

    private var events: [EventItem] { state.visibleEvents(at: now) }

    /// Space between the content and the edge of the widget.
    private var edge: CGFloat { isCompact ? 0 : 16 }

    private var totalCount: Int { events.count + state.omittedCount }

    /// Timed events that are not over yet.
    private var upcoming: [EventItem] {
        events.filter { !$0.isAllDay && !$0.isPast(at: now) }
    }

    private func overlaps(_ event: EventItem) -> Bool {
        events.contains { $0.overlaps(event) }
    }

    private var noMoreEvents: some View {
        Group {
            if state.omittedCount > 0 {
                Text("+\(state.omittedCount) more")
            } else {
                Text("No more events today")
            }
        }
        .font(.system(size: 15, weight: .medium))
        .foregroundStyle(Self.dimmed)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func countdown(to event: EventItem) -> some View {
        if event.start <= now {
            Text("NOW")
        } else {
            HStack(spacing: 4) {
                Text("NEXT IN")
                    .fixedSize()
                if isPreview {
                    Text(verbatim: "42:00")
                } else {
                    // A timer takes all the width it is offered.
                    Text(timerInterval: now...event.start, countsDown: true)
                        .multilineTextAlignment(.leading)
                        .frame(width: 58, alignment: .leading)
                }
            }
        }
    }

    private func smallRows(_ events: [EventItem], size: CGFloat, spacing: CGFloat, more: Int) -> some View {
        VStack(spacing: spacing) {
            ForEach(events) { event in
                HStack(spacing: 8) {
                    dot(event, size: 7)
                    eventButton(event, vertical: spacing / 2, leading: 15 + edge, trailing: 8) {
                        startTime(event, size: size, weight: .regular, color: Self.dimmed, marksOverlap: false)
                    }
                    titleCell(event, size: size, weight: .medium, more: event == events.last ? more : 0, rowPitch: 18 + spacing)
                }
                .frame(height: 18)
            }
        }
    }

    private func startTime(
        _ event: EventItem,
        size: CGFloat,
        weight: Font.Weight,
        color: Color,
        marksOverlap: Bool = true
    ) -> some View {
        let isOverlapping = overlaps(event)
        return Group {
            if event.isAllDay {
                // Shorter than "All day" in some languages, to fit the column.
                Text("All-day")
                    .font(.system(size: min(size, 12), weight: .semibold))
            } else {
                Text(verbatim: event.time)
                    .font(.system(size: size, weight: weight).monospacedDigit())
            }
        }
        .foregroundStyle(marksOverlap && isOverlapping ? Self.overlapColor : color)
        .fixedSize()
        .accessibilityHint(isOverlapping ? Text("Overlap") : Text(verbatim: ""))
    }

    private func titleCell(_ event: EventItem, size: CGFloat, weight: Font.Weight, more: Int, rowPitch: CGFloat) -> some View {
        HStack(spacing: 8) {
            eventButton(event, height: rowPitch) {
                Text(verbatim: event.title)
                    .font(.system(size: size, weight: weight))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if more > 0 {
                Text("+\(more) more")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .fixedSize()
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(.white.opacity(0.16), in: Capsule())
            }
            hideButton(event, height: rowPitch)
        }
    }

    private func bar(_ event: EventItem, height: CGFloat) -> some View {
        Capsule()
            .fill(event.tint)
            .frame(width: 4, height: height)
    }

    private func dot(_ event: EventItem, size: CGFloat) -> some View {
        Circle()
            .fill(event.tint)
            .frame(width: size, height: size)
    }

    /// Shows the event's details in place of the list. The tap area extends past the label by the
    /// given lengths, or fills `height`, without taking room in the layout.
    @ViewBuilder
    private func eventButton<Label: View>(
        _ event: EventItem,
        vertical: CGFloat = 0,
        leading: CGFloat = 0,
        trailing: CGFloat = 0,
        height: CGFloat? = nil,
        @ViewBuilder label: () -> Label
    ) -> some View {
        if isPreview {
            label()
        } else {
            let insets = EdgeInsets(top: vertical, leading: leading, bottom: vertical, trailing: trailing)
            let button = Button(intent: ShowEventIntent(eventID: event.id)) {
                label()
                    .padding(insets)
                    .frame(height: height)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(EdgeInsets(top: -vertical, leading: -leading, bottom: -vertical, trailing: -trailing))
            if height == nil {
                button
            } else {
                button.frame(height: 18)
            }
        }
    }

    /// The tap area is much larger than the icon: it covers the full row height
    /// (`height`) and reaches the edge of the widget. A tap that misses it opens
    /// the app, which asks to unlock the phone.
    @ViewBuilder
    private func hideButton(_ event: EventItem, height: CGFloat, trailing: CGFloat? = nil) -> some View {
        let leading: CGFloat = 18
        let trailing = trailing ?? (isCompact ? 0 : 16)
        let icon = Image(systemName: "eye.slash")
            .font(.system(size: 12))
            .foregroundStyle(.white.opacity(0.4))
            .frame(width: 26)
        if isPreview {
            icon
        } else {
            Button(intent: HideEventIntent(eventID: event.id)) {
                icon
                    .padding(.leading, leading)
                    .padding(.trailing, trailing)
                    .frame(height: height)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Hide \(event.title)")
            // Takes no more room in the layout than the icon.
            .padding(.leading, -leading)
            .padding(.trailing, -trailing)
            .frame(height: 18)
        }
    }
}

/// The day as a horizontal track, with one block per event. Overlapping events
/// are stacked. The part of the day that is over is either lighter, or left out
/// when the track starts at the current hour.
private struct DayTimeline: View {
    let events: [EventItem]
    let now: Date
    let startsNow: Bool
    let isPreview: Bool

    private static let trackHeight: CGFloat = 30

    private struct Block: Identifiable {
        let event: EventItem
        let lane: Int
        var laneCount = 1
        var id: String { event.id }
    }

    var body: some View {
        let hours = hourRange
        let day = Calendar.current.startOfDay(for: now)
        let start = day.addingTimeInterval(Double(hours.lowerBound) * 3600)
        let end = day.addingTimeInterval(Double(hours.upperBound) * 3600)

        GeometryReader { geometry in
            let width = geometry.size.width
            let position = { (date: Date) -> CGFloat in
                let fraction = date.timeIntervalSince(start) / end.timeIntervalSince(start)
                return width * min(max(fraction, 0), 1)
            }

            ZStack(alignment: .topLeading) {
                ZStack(alignment: .topLeading) {
                    Color.white.opacity(0.1)
                    if !startsNow {
                        elapsed(from: start, to: end, width: position(now))
                    }
                }
                .frame(width: width, height: Self.trackHeight)
                .clipShape(RoundedRectangle(cornerRadius: 7))

                if let allDay = events.first(where: \.isAllDay) {
                    Capsule()
                        .fill(allDay.tint)
                        .frame(width: max(0, width - 8), height: 3)
                        .offset(x: 4, y: 3)
                }

                ForEach(blocks) { block in
                    let x = position(block.event.start)
                    let height = (19 - CGFloat(block.laneCount - 1)) / CGFloat(block.laneCount)
                    RoundedRectangle(cornerRadius: min(3, height / 2))
                        .fill(block.event.tint)
                        .frame(width: max(6, position(block.event.end) - x - 1), height: height)
                        .offset(x: min(x, width - 6), y: 8 + CGFloat(block.lane) * (height + 1))
                }

                nowLine(from: start, to: end, position: position(now))

                ForEach(hourMarks(in: hours), id: \.self) { hour in
                    Text(verbatim: "\(hour)")
                        .font(.system(size: 10).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.6))
                        .fixedSize()
                        .frame(width: 20)
                        .offset(
                            x: max(-4, position(day.addingTimeInterval(Double(hour) * 3600)) - 10),
                            y: Self.trackHeight + 3
                        )
                }
            }
        }
        .frame(height: Self.trackHeight + 15)
        .accessibilityHidden(true)
    }

    /// A timer-driven progress view keeps moving without an update.
    @ViewBuilder
    private func elapsed(from start: Date, to end: Date, width: CGFloat) -> some View {
        if isPreview {
            Color.white.opacity(0.16)
                .frame(width: width)
        } else {
            progress(from: start, to: end)
                .tint(.white.opacity(0.16))
        }
    }

    private func progress(from start: Date, to end: Date) -> some View {
        ProgressView(timerInterval: start...end, countsDown: false) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .progressViewStyle(.linear)
        .scaleEffect(x: 1, y: 12, anchor: .center)
        .frame(height: Self.trackHeight)
    }

    /// Dotted line at the current time. The Live Activity is rarely drawn
    /// again, so the line is the edge of a timer-driven progress view: what is
    /// left of it once a slightly shifted copy is cut out.
    @ViewBuilder
    private func nowLine(from start: Date, to end: Date, position: CGFloat) -> some View {
        let lineWidth: CGFloat = 2
        let dots = VStack(spacing: 2) {
            ForEach(0..<6, id: \.self) { _ in
                Rectangle().frame(height: 3)
            }
        }
        .frame(height: Self.trackHeight)
        if now < end {
            if isPreview {
                dots
                    .foregroundStyle(.white)
                    .frame(width: lineWidth)
                    .offset(x: position - lineWidth)
            } else {
                ZStack {
                    Color.black
                    progress(from: start, to: end)
                        .tint(.white)
                    progress(from: start, to: end)
                        .tint(.black)
                        .offset(x: -lineWidth)
                }
                .compositingGroup()
                // Darkens the gray that the system draws right of the progress.
                .brightness(-0.3)
                .contrast(5)
                .luminanceToAlpha()
                .colorInvert()
                .frame(height: Self.trackHeight)
                .clipped()
                .mask(dots)
            }
        }
    }

    /// 8:00 to 19:00, extended when an event falls outside. When the track
    /// starts now, the current hour to the end of the last event, with at least
    /// four hours when the day allows it.
    private var hourRange: ClosedRange<Int> {
        let timed = events.filter { !$0.isAllDay }
        let day = Calendar.current.startOfDay(for: now)
        let starts = timed.map { Int($0.start.timeIntervalSince(day) / 3600) }
        let ends = timed.map { Int(($0.end.timeIntervalSince(day) / 3600).rounded(.up)) }
        if startsNow {
            let hour = min(23, Int(now.timeIntervalSince(day) / 3600))
            return hour...min(24, max(hour + 4, ends.max() ?? 0))
        }
        return max(0, min(8, starts.min() ?? 8))...min(24, max(19, ends.max() ?? 19))
    }

    private func hourMarks(in hours: ClosedRange<Int>) -> [Int] {
        let length = hours.upperBound - hours.lowerBound
        let step = length > 15 ? 4 : length > 8 ? 3 : length > 5 ? 2 : 1
        return hours.filter { hour in
            if hour == hours.lowerBound { return startsNow }
            return hour < hours.upperBound
                && (startsNow ? hour - hours.lowerBound : hour) % step == 0
        }
    }

    private var blocks: [Block] {
        var result: [Block] = []
        var group: [Block] = []
        var laneEnds: [Date] = []

        func closeGroup() {
            result += group.map { Block(event: $0.event, lane: $0.lane, laneCount: laneEnds.count) }
            group = []
            laneEnds = []
        }

        for event in events where !event.isAllDay {
            if let groupEnd = laneEnds.max(), event.start >= groupEnd {
                closeGroup()
            }
            if let free = laneEnds.firstIndex(where: { $0 <= event.start }) {
                laneEnds[free] = event.end
                group.append(Block(event: event, lane: free))
            } else {
                laneEnds.append(event.end)
                group.append(Block(event: event, lane: laneEnds.count - 1))
            }
        }
        closeGroup()
        return result
    }
}

private extension EventItem {
    var tint: Color { color(mixedWithWhite: 0) }

    /// Readable as text on a dark background.
    var lightTint: Color { color(mixedWithWhite: 0.5) }

    private func color(mixedWithWhite amount: Double) -> Color {
        func channel(_ shift: Int) -> Double {
            let value = Double((color >> shift) & 0xFF) / 255
            return value + (1 - value) * amount
        }
        return Color(red: channel(16), green: channel(8), blue: channel(0))
    }
}
