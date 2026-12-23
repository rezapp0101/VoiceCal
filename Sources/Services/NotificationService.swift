import Foundation
import UserNotifications

final class NotificationService {
    private let center = UNUserNotificationCenter.current()

    func checkAuthorizationStatus() async -> Bool {
        let settings = await center.notificationSettings()
        return settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
    }

    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func scheduleReminder(for item: VoiceCalendarItem) async throws -> String {
        let identifier = "voicecal.\(item.id.uuidString)"
        let content = UNMutableNotificationContent()
        content.title = item.title
        content.body = item.notes.isEmpty ? "Scheduled VoiceCal reminder" : item.notes
        content.sound = .default
        content.userInfo = ["itemId": item.id.uuidString]

        // Choose fire date (lead time before event, or 5 seconds ahead if event is imminent)
        let now = Date()
        let desiredFire = item.reminderFireDate
        let triggerDate: Date
        if desiredFire > now.addingTimeInterval(5) {
            triggerDate = desiredFire
        } else if item.eventDate > now.addingTimeInterval(5) {
            triggerDate = item.eventDate
        } else {
            throw NSError(
                domain: "VoiceCal.Notifications",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Reminder time is in the past."]
            )
        }

        let gregorian = Calendar(identifier: .gregorian)
        let components = gregorian.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: triggerDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        try await center.add(request)
        return identifier
    }

    func cancelReminder(identifier: String) {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
    }
}
