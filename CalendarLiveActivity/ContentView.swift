import SwiftUI

struct ContentView: View {
    @State private var startTime = DailySchedulePreferences.startTimeDate
    @State private var calendarStatus = TodaysEventsLoader.accessStatus
    @State private var statusMessage: String?
    @State private var errorMessage: String?
    @State private var isStarting = false
    @State private var todaysEvents: [EventActivityAttributes.EventItem] = []
    @State private var hiddenIDs: Set<String> = []
    @State private var look = WidgetLook.selected
    @State private var selectedEvent: SelectedEvent?
    @Environment(\.scenePhase) private var scenePhase

    private static let todaysEventsID = "todaysEvents"

    /// Marketing version and build number, as TestFlight shows them: "1.0 (202612261941)".
    private static let appVersion: String = {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        return "\(version) (\(build))"
    }()

    /// Includes its Time of Day automation, which only iOS 27 and later can import.
    private static let sharedShortcutURL = URL(
        string: "https://www.icloud.com/shortcuts/b42376ffdc594ca385db023964e19c11"
    )!

    private static let automationGuideURL: URL = {
        let isFrench = Bundle.main.preferredLocalizations.first?.hasPrefix("fr") == true
        return URL(string: "https://sgandon.github.io/CalendarLiveActivity/" + (isFrench ? "fr/" : ""))!
    }()

    private var formattedStartTime: String {
        startTime.formatted(date: .omitted, time: .shortened)
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                Form {
                    if calendarStatus.isReadable {
                        Section {
                            if todaysEvents.isEmpty {
                                Text("Nothing scheduled today")
                                    .foregroundStyle(.secondary)
                            }
                            ForEach(todaysEvents) { event in
                                eventRow(event)
                            }
                            if !hiddenIDs.isEmpty {
                                Button("Unhide all") {
                                    Task { await unhideAll() }
                                }
                            }
                        } header: {
                            Text("Today's events")
                                .id(Self.todaysEventsID)
                        } footer: {
                            Text("Dimmed events are hidden from the Live Activity. Hidden events reset every day.")
                        }
                    }

                    Section {
                        NavigationLink {
                            WidgetLookView(selection: $look)
                        } label: {
                            LabeledContent("Widget look", value: look.name)
                        }
                    }

                    Section {
                        LabeledContent("Access", value: calendarStatus.displayName)

                        if !calendarStatus.isReadable {
                            Button("Request Calendar Access") {
                                Task {
                                    let granted = await TodaysEventsLoader.requestAccess()
                                    calendarStatus = TodaysEventsLoader.accessStatus
                                    reloadEvents()
                                    if !granted {
                                        errorMessage = String(localized: "Calendar access was not granted.")
                                    } else {
                                        errorMessage = nil
                                    }
                                }
                            }
                        }
                    } header: {
                        Text("Calendar")
                    } footer: {
                        Text("Events from all calendars for today are included in the Live Activity snapshot.")
                    }

                    Section {
                        Button {
                            Task { await startNow() }
                        } label: {
                            if isStarting {
                                ProgressView()
                            } else {
                                Text("Start now")
                            }
                        }
                        .disabled(isStarting || !calendarStatus.isReadable)

                        if let statusMessage {
                            Text(statusMessage)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        if let errorMessage {
                            Text(errorMessage)
                                .font(.footnote)
                                .foregroundStyle(.red)
                        }
                    } header: {
                        Text("Test")
                    } footer: {
                        Text("Starts the same Live Activity path as the Shortcuts action, using today’s events.")
                    }

                    Section {
                        DatePicker(
                            "Daily start time",
                            selection: $startTime,
                            displayedComponents: .hourAndMinute
                        )
                        .onChange(of: startTime) { _, newValue in
                            DailySchedulePreferences.startTimeDate = newValue
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            if #available(iOS 27, *) {
                                checklistRow("1", "Tap Add the shortcut, then confirm in Shortcuts")
                                checklistRow("2", "Touch and hold Start Today’s Calendar, then tap Edit (twice if you see Describe a shortcut)")
                                checklistRow("3", "Set the time to \(formattedStartTime)")
                                checklistRow("4", "Tap the arrow next to the time and turn on Enabled")
                                checklistRow("5", "Tap the play button once, then tap Allow if asked")
                            } else {
                                checklistRow("1", "Open Shortcuts → Automation → New → Time of Day")
                                checklistRow("2", "Set the time to \(formattedStartTime)")
                                checklistRow("3", "Add action: Start Today’s Calendar")
                                checklistRow("4", "Turn off Ask Before Running / choose Run Immediately")
                            }
                        }
                        .padding(.vertical, 4)

                        if #available(iOS 27, *) {
                            Link("Add the shortcut", destination: Self.sharedShortcutURL)
                        }

                        Button("Open Shortcuts") {
                            openShortcuts()
                        }

                        Link("Step-by-step guide", destination: Self.automationGuideURL)

                        Text("Works in Low Power Mode. No network required. The app cannot create the automation for you.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } header: {
                        Text("Set up Shortcuts")
                    }

                    Section {
                        LabeledContent("Version", value: Self.appVersion)
                            .textSelection(.enabled)
                    }
                }
                .navigationTitle("Calendar Live Activity")
                .onAppear {
                    startTime = DailySchedulePreferences.startTimeDate
                    calendarStatus = TodaysEventsLoader.accessStatus
                    reloadEvents()
                }
                .onChange(of: look) { _, newLook in
                    WidgetLook.selected = newLook
                    Task { await LiveActivityController.applyLook() }
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        calendarStatus = TodaysEventsLoader.accessStatus
                        reloadEvents()
                        Task { try? await LiveActivityController.refreshVisibleActivity() }
                    }
                }
                .onOpenURL { url in
                    reloadEvents()
                    if let id = DeepLink.eventID(from: url), showEvent(id) { return }
                    if let id = DeepLink.mapEventID(from: url),
                       let event = TodaysEventsLoader.calendarEvent(id: id) {
                        Task { await EventLocation.open(event) }
                        return
                    }
                    selectedEvent = nil
                    withAnimation {
                        proxy.scrollTo(Self.todaysEventsID, anchor: .top)
                    }
                }
                .sheet(item: $selectedEvent, onDismiss: {
                    // The event may have been edited or deleted.
                    Task { await refreshLiveActivity() }
                }) { selected in
                    EventDetailView(event: selected.event)
                        .ignoresSafeArea()
                }
            }
        }
    }

    private func eventRow(_ event: EventActivityAttributes.EventItem) -> some View {
        let isHidden = hiddenIDs.contains(event.id)
        return HStack {
            Button {
                if !showEvent(event.id) { reloadEvents() }
            } label: {
                Text(verbatim: "\(event.time) \(event.title)")
                    .lineLimit(1)
                    .foregroundStyle(isHidden ? .secondary : .primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if isHidden {
                Button {
                    Task { await unhide(event) }
                } label: {
                    Image(systemName: "eye")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Unhide \(event.title)")
            }
        }
    }

    /// Returns false when the event is no longer in the calendar.
    private func showEvent(_ id: String) -> Bool {
        guard let event = TodaysEventsLoader.calendarEvent(id: id) else { return false }
        selectedEvent = SelectedEvent(id: id, event: event)
        return true
    }

    private func reloadEvents() {
        todaysEvents = (try? TodaysEventsLoader.todaysEvents()) ?? []
        hiddenIDs = HiddenEventsStore.hiddenIDs
    }

    @MainActor
    private func unhide(_ event: EventActivityAttributes.EventItem) async {
        HiddenEventsStore.unhide(event.id)
        await refreshLiveActivity()
    }

    @MainActor
    private func unhideAll() async {
        HiddenEventsStore.reset()
        await refreshLiveActivity()
    }

    @MainActor
    private func refreshLiveActivity() async {
        reloadEvents()
        do {
            try await LiveActivityController.refreshVisibleActivity()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func checklistRow(_ number: String, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(verbatim: number)
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
                .frame(width: 16, alignment: .trailing)
            Text(text)
                .font(.subheadline)
        }
    }

    private func openShortcuts() {
        guard let url = URL(string: "shortcuts://") else { return }
        UIApplication.shared.open(url)
    }

    @MainActor
    private func startNow() async {
        isStarting = true
        errorMessage = nil
        statusMessage = nil
        defer { isStarting = false }

        do {
            _ = try await LiveActivityController.startTodaysCalendar()
            statusMessage = String(localized: "Live Activity started. Lock the phone to view it.")
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    ContentView()
}
