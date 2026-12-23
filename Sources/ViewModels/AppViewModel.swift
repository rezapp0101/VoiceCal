import EventKit
import Foundation
import Observation

@MainActor
@Observable
final class AppViewModel {
    // Persistent State
    var items: [VoiceCalendarItem] = []
    var settings: AppSettings = AppSettings()

    // Active Voice & Review State
    var activeVoiceLanguage: VoiceLanguage = .persian
    var editableTranscript: String = ""
    var reviewDraft: ParsedVoiceDraft?
    var availableCalendars: [EKCalendar] = []
    var permissions: PermissionStatusSummary = PermissionStatusSummary()

    // UI Feedback
    var selectedTab: Int = 0
    var showSavedBanner: Bool = false
    var alertMessage: String?

    // Services
    let speechService = SpeechRecognizerService()
    private let calendarService = CalendarService()
    private let notificationService = NotificationService()
    private let store = LocalItemStore()

    var strings: AppStrings {
        AppStrings(language: settings.uiLanguage)
    }

    init() {
        self.settings = store.loadSettings()
        self.activeVoiceLanguage = settings.defaultVoiceLanguage
        self.items = store.loadItems()
    }

    func onAppear() async {
        await refreshPermissions()
        refreshCalendars()
    }

    func persistSettings() {
        store.saveSettings(settings)
    }

    func refreshPermissions() async {
        let notifGranted = await notificationService.checkAuthorizationStatus()
        permissions = PermissionStatusSummary(
            microphoneGranted: SpeechRecognizerService.isMicrophoneAuthorized,
            speechGranted: SpeechRecognizerService.isAuthorized,
            calendarGranted: calendarService.isAuthorized,
            notificationsGranted: notifGranted
        )
    }

    func requestAllPermissions() async {
        _ = await speechService.requestPermissions()
        _ = await calendarService.requestAccess()
        _ = await notificationService.requestAuthorization()
        await refreshPermissions()
        refreshCalendars()
    }

    func refreshCalendars() {
        availableCalendars = calendarService.writableCalendars()
    }

    // MARK: - Voice Recording & Parsing

    func toggleRecording() async {
        if speechService.isRecording {
            speechService.stopRecording()
            let captured = speechService.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
            if !captured.isEmpty {
                editableTranscript = captured
                parseCurrentTranscript()
            }
        } else {
            await speechService.startRecording(locale: activeVoiceLanguage)
            await refreshPermissions()
        }
    }

    func applyExamplePhrase(_ phrase: String, locale: VoiceLanguage) {
        activeVoiceLanguage = locale
        editableTranscript = phrase
        speechService.transcript = phrase
        parseCurrentTranscript()
    }

    func parseCurrentTranscript(referenceDate: Date = Date()) {
        let text = editableTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            reviewDraft = nil
            return
        }
        reviewDraft = VoiceNoteParser.parse(
            transcript: text,
            locale: activeVoiceLanguage,
            now: referenceDate
        )
    }

    func clearDraft() {
        if speechService.isRecording {
            speechService.stopRecording()
        }
        editableTranscript = ""
        speechService.transcript = ""
        reviewDraft = nil
    }

    func prepareDraftForDate(_ date: Date) {
        let gregorian = Calendar(identifier: .gregorian)
        var comps = gregorian.dateComponents([.year, .month, .day], from: date)
        comps.hour = 9
        comps.minute = 0
        let targetDate = gregorian.date(from: comps) ?? date

        reviewDraft = ParsedVoiceDraft(
            title: "",
            notes: "",
            eventDate: targetDate,
            hasExplicitDate: true,
            hasExplicitTime: false,
            isAllDay: false,
            reminderLeadMinutes: settings.defaultReminderLead.rawValue,
            voiceLocale: activeVoiceLanguage,
            originalTranscript: "",
            matchedSummary: []
        )
        selectedTab = 0
    }

    // MARK: - Save, Toggle & Delete

    func saveItem(
        title: String,
        notes: String,
        eventDate: Date,
        isAllDay: Bool,
        durationMinutes: Int,
        reminderLeadMinutes: Int,
        syncToCalendar: Bool,
        scheduleNotification: Bool,
        voiceLocale: VoiceLanguage,
        originalTranscript: String
    ) async -> Bool {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            alertMessage = strings.emptyTitleError
            return false
        }

        var item = VoiceCalendarItem(
            title: trimmedTitle,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            eventDate: eventDate,
            isAllDay: isAllDay,
            durationMinutes: durationMinutes,
            reminderLeadMinutes: reminderLeadMinutes,
            voiceLocale: voiceLocale.rawValue,
            originalTranscript: originalTranscript
        )

        // 1. Save to Apple Calendar if enabled
        if syncToCalendar {
            var hasCalAccess = calendarService.isAuthorized
            if !hasCalAccess {
                hasCalAccess = await calendarService.requestAccess()
                await refreshPermissions()
                refreshCalendars()
            }
            if hasCalAccess {
                do {
                    let eventId = try calendarService.saveEvent(
                        title: item.title,
                        notes: item.notes,
                        startDate: item.eventDate,
                        endDate: item.endDate,
                        isAllDay: item.isAllDay,
                        alarmLeadMinutes: item.reminderLeadMinutes,
                        calendarIdentifier: settings.preferredCalendarIdentifier
                    )
                    item.calendarEventIdentifier = eventId
                    item.savedToAppleCalendar = true
                } catch {
                    alertMessage = "Calendar save failed: \(error.localizedDescription)"
                }
            }
        }

        // 2. Schedule Local Notification reminder if enabled
        if scheduleNotification {
            var hasNotif = await notificationService.checkAuthorizationStatus()
            if !hasNotif {
                hasNotif = await notificationService.requestAuthorization()
                await refreshPermissions()
            }
            if hasNotif {
                do {
                    let notifId = try await notificationService.scheduleReminder(for: item)
                    item.notificationIdentifier = notifId
                } catch {
                    // Do not block saving if event is already in the past; simply keep it stored locally.
                    if item.eventDate > Date() {
                        alertMessage = "Notification could not be scheduled: \(error.localizedDescription)"
                    }
                }
            }
        }

        items.append(item)
        items.sort { $0.eventDate < $1.eventDate }
        store.saveItems(items)

        clearDraft()
        showSavedBanner = true
        Task {
            try? await Task.sleep(for: .seconds(2.8))
            showSavedBanner = false
        }
        return true
    }

    func toggleCompleted(_ item: VoiceCalendarItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[idx].isCompleted.toggle()
        store.saveItems(items)
    }

    func deleteItem(_ item: VoiceCalendarItem) {
        if let notifId = item.notificationIdentifier {
            notificationService.cancelReminder(identifier: notifId)
        }
        if let calId = item.calendarEventIdentifier {
            calendarService.deleteEvent(identifier: calId)
        }
        items.removeAll { $0.id == item.id }
        store.saveItems(items)
    }

    func items(on date: Date) -> [VoiceCalendarItem] {
        let gregorian = Calendar(identifier: .gregorian)
        return items.filter { gregorian.isDate($0.eventDate, inSameDayAs: date) }
    }
}
