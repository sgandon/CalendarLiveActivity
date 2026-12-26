import SwiftUI

/// Lets the user choose the look of the Live Activity from previews.
struct WidgetLookView: View {
    @Binding var selection: WidgetLook
    @State private var hidesPastEvents = WidgetLook.hidesPastEvents

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 8) {
                    Toggle("Hide past events", isOn: $hidesPastEvents)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
                    Text("Applies to all looks. iOS may not refresh the widget after every event, so it can be out of date for a while. Opening the app refreshes it.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 16)
                }

                ForEach(WidgetLook.allCases) { look in
                    choice(look)
                }

                Text("Previews use sample events.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: 400)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Widget look")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: hidesPastEvents) { _, newValue in
            WidgetLook.hidesPastEvents = newValue
            Task { await LiveActivityController.applyLook() }
        }
    }

    private func choice(_ look: WidgetLook) -> some View {
        let isSelected = look == selection
        return Button {
            selection = look
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: look.name)
                            .font(.headline)
                            .foregroundStyle(Color.primary)
                        Text(verbatim: look.summary)
                            .font(.subheadline)
                            .foregroundStyle(Color.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer()
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
                }

                EventsView(state: Self.sample(look, hidesPastEvents: hidesPastEvents), now: Self.sampleNow, isPreview: true)
                    .background(EventsView.background)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .overlay {
                        RoundedRectangle(cornerRadius: 24)
                            .strokeBorder(Color.accentColor, lineWidth: isSelected ? 3 : 0)
                    }
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(look.name). \(look.summary)"))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: - Sample day

    private static var sampleNow: Date { time(10, 48) }

    private static func time(_ hour: Int, _ minute: Int = 0) -> Date {
        Calendar.current.startOfDay(for: Date()).addingTimeInterval(Double(hour * 60 + minute) * 60)
    }

    private static func sample(_ look: WidgetLook, hidesPastEvents: Bool) -> EventActivityAttributes.ContentState {
        func event(_ title: String, _ start: Date, _ end: Date, _ color: Int, allDay: Bool = false) -> EventItem {
            EventItem(id: title, title: title, start: start, end: end, isAllDay: allDay, color: color)
        }
        return EventActivityAttributes.ContentState(look: look, events: [
            event(String(localized: "Camille’s birthday"), time(0), time(24), 0x40C8E0, allDay: true),
            event(String(localized: "Team standup"), time(9), time(9, 15), 0x0A84FF),
            event(String(localized: "Design review"), time(11, 30), time(12, 30), 0xDA3CF0),
            event(String(localized: "Client call"), time(12), time(13), 0xFF9F0A),
            event(String(localized: "Lunch with Camille"), time(13), time(14), 0x30D158),
            event(String(localized: "Meeting with Alex"), time(15), time(15, 30), 0xFF375F),
            event(String(localized: "Dentist"), time(16, 30), time(17), 0xFF453A),
            event(String(localized: "Gym"), time(18), time(19), 0xFFD60A),
        ], hidesPastEvents: hidesPastEvents)
    }
}

#Preview {
    NavigationStack {
        WidgetLookView(selection: .constant(.list))
    }
}
