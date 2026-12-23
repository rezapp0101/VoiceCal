import SwiftUI

struct EventsListView: View {
    @Bindable var viewModel: AppViewModel
    @State private var searchText: String = ""
    @State private var showAddSheet: Bool = false

    private var filteredItems: [VoiceCalendarItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return viewModel.items }
        return viewModel.items.filter {
            $0.title.lowercased().contains(query) || $0.notes.lowercased().contains(query)
        }
    }

    private var groupedSections: [(title: String, items: [VoiceCalendarItem])] {
        let cal = Calendar(identifier: .gregorian)
        let now = Date()
        let startToday = cal.startOfDay(for: now)

        var today: [VoiceCalendarItem] = []
        var tomorrow: [VoiceCalendarItem] = []
        var upcoming: [VoiceCalendarItem] = []
        var past: [VoiceCalendarItem] = []

        for item in filteredItems {
            if cal.isDateInToday(item.eventDate) {
                today.append(item)
            } else if cal.isDateInTomorrow(item.eventDate) {
                tomorrow.append(item)
            } else if item.eventDate >= startToday {
                upcoming.append(item)
            } else {
                past.append(item)
            }
        }

        var result: [(String, [VoiceCalendarItem])] = []
        if !today.isEmpty { result.append((viewModel.strings.sectionToday, today)) }
        if !tomorrow.isEmpty { result.append((viewModel.strings.sectionTomorrow, tomorrow)) }
        if !upcoming.isEmpty { result.append((viewModel.strings.sectionUpcoming, upcoming)) }
        if !past.isEmpty { result.append((viewModel.strings.sectionPast, past.reversed())) }
        return result
    }

    var body: some View {
        NavigationStack {
            Group {
                if groupedSections.isEmpty {
                    ContentUnavailableView(
                        viewModel.strings.emptyListTitle,
                        systemImage: "bell.badge",
                        description: Text(viewModel.strings.emptyListSubtitle)
                    )
                } else {
                    List {
                        ForEach(groupedSections, id: \.title) { section in
                            Section(section.title) {
                                ForEach(section.items) { item in
                                    ReminderRowView(
                                        item: item,
                                        strings: viewModel.strings,
                                        onToggle: { viewModel.toggleCompleted(item) }
                                    )
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            viewModel.deleteItem(item)
                                        } label: {
                                            Label(viewModel.strings.delete, systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle(viewModel.strings.remindersTitle)
            .searchable(text: $searchText, prompt: viewModel.strings.searchPlaceholder)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                ManualAddSheet(viewModel: viewModel)
            }
        }
    }
}

struct ReminderRowView: View {
    let item: VoiceCalendarItem
    let strings: AppStrings
    let onToggle: () -> Void

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .gregorian)
        df.dateStyle = .medium
        df.timeStyle = .short
        return df
    }()

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(item.isCompleted ? .green : .secondary)
            }
            .buttonStyle(.plain)
            .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.body.weight(.medium))
                    .strikethrough(item.isCompleted)
                    .foregroundStyle(item.isCompleted ? .secondary : .primary)

                Text(Self.dateFormatter.string(from: item.eventDate))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if !item.notes.isEmpty && item.notes != item.title {
                    Text(item.notes)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(2)
                }

                HStack(spacing: 8) {
                    if item.savedToAppleCalendar {
                        Label(strings.syncedAppleCal, systemImage: "calendar")
                            .font(.caption2)
                            .foregroundStyle(Color.accentColor)
                    }
                    if item.notificationIdentifier != nil {
                        Label("Alert", systemImage: "bell.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                    Text(item.voiceLocale == VoiceLanguage.german.rawValue ? "🇩🇪" : "🇮🇷")
                        .font(.caption2)
                }
                .padding(.top, 2)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct ManualAddSheet: View {
    @Bindable var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var date: Date = Date().addingTimeInterval(3600)
    @State private var isAllDay: Bool = false
    @State private var lead: ReminderLeadTime = .fifteenMinutes
    @State private var syncCal: Bool = true
    @State private var notify: Bool = true

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(viewModel.strings.fieldTitle, text: $title)
                    TextField(viewModel.strings.fieldNotes, text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
                Section {
                    Toggle(viewModel.strings.fieldAllDay, isOn: $isAllDay)
                    DatePicker(
                        viewModel.strings.fieldDate,
                        selection: $date,
                        displayedComponents: isAllDay ? [.date] : [.date, .hourAndMinute]
                    )
                    .environment(\.calendar, Calendar(identifier: .gregorian))
                    Picker(viewModel.strings.fieldReminder, selection: $lead) {
                        ForEach(ReminderLeadTime.allCases) { item in
                            Text(item.label(for: viewModel.settings.uiLanguage)).tag(item)
                        }
                    }
                }
                Section {
                    Toggle(viewModel.strings.fieldSyncCalendar, isOn: $syncCal)
                    Toggle(viewModel.strings.fieldNotifyMe, isOn: $notify)
                }
            }
            .navigationTitle(viewModel.strings.newManualNote)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(viewModel.strings.cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(viewModel.strings.saveButton) {
                        Task {
                            let ok = await viewModel.saveItem(
                                title: title,
                                notes: notes,
                                eventDate: date,
                                isAllDay: isAllDay,
                                durationMinutes: viewModel.settings.defaultDurationMinutes,
                                reminderLeadMinutes: lead.rawValue,
                                syncToCalendar: syncCal,
                                scheduleNotification: notify,
                                voiceLocale: viewModel.activeVoiceLanguage,
                                originalTranscript: title
                            )
                            if ok { dismiss() }
                        }
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                lead = viewModel.settings.defaultReminderLead
                syncCal = viewModel.settings.syncToAppleCalendar
                notify = viewModel.settings.scheduleLocalNotification
            }
        }
    }
}
