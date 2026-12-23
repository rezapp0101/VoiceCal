import EventKit
import Foundation

final class CalendarService {
    private let eventStore = EKEventStore()

    var isAuthorized: Bool {
        let status = EKEventStore.authorizationStatus(for: .event)
        return status == .fullAccess || status == .writeOnly
    }

    func requestAccess() async -> Bool {
        do {
            return try await eventStore.requestFullAccessToEvents()
        } catch {
            return false
        }
    }

    func writableCalendars() -> [EKCalendar] {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else {
            return []
        }
        return eventStore
            .calendars(for: .event)
            .filter { $0.allowsContentModifications }
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    func saveEvent(
        title: String,
        notes: String,
        startDate: Date,
        endDate: Date,
        isAllDay: Bool,
        alarmLeadMinutes: Int,
        calendarIdentifier: String?
    ) throws -> String {
        let event = EKEvent(eventStore: eventStore)
        event.title = title
        event.notes = notes
        event.startDate = startDate
        event.endDate = isAllDay ? startDate : max(endDate, startDate.addingTimeInterval(900))
        event.isAllDay = isAllDay

        if let calendarIdentifier,
           let selected = eventStore.calendar(withIdentifier: calendarIdentifier),
           selected.allowsContentModifications {
            event.calendar = selected
        } else {
            event.calendar = eventStore.defaultCalendarForNewEvents
        }

        // Attach native Apple Calendar alarm matching reminder lead time
        let offset = TimeInterval(-max(0, alarmLeadMinutes) * 60)
        event.addAlarm(EKAlarm(relativeOffset: offset))

        try eventStore.save(event, span: .thisEvent, commit: true)
        return event.eventIdentifier ?? UUID().uuidString
    }

    func deleteEvent(identifier: String) {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else {
            return
        }
        if let event = eventStore.event(withIdentifier: identifier) {
            try? eventStore.remove(event, span: .thisEvent, commit: true)
        }
    }
}
