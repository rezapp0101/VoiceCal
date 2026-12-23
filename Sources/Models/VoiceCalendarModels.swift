import Foundation

enum VoiceLanguage: String, CaseIterable, Identifiable, Codable {
    case persian = "fa-IR"
    case german = "de-DE"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .persian: return "فارسی"
        case .german: return "Deutsch"
        }
    }

    var flag: String {
        switch self {
        case .persian: return "🇮🇷"
        case .german: return "🇩🇪"
        }
    }
}

enum AppUILanguage: String, CaseIterable, Identifiable, Codable {
    case persian = "fa"
    case english = "en"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .persian: return "فارسی (RTL)"
        case .english: return "English (LTR)"
        }
    }

    var isRTL: Bool {
        self == .persian
    }
}

enum ReminderLeadTime: Int, CaseIterable, Identifiable, Codable {
    case atTime = 0
    case fiveMinutes = 5
    case fifteenMinutes = 15
    case thirtyMinutes = 30
    case oneHour = 60
    case oneDay = 1440

    var id: Int { rawValue }

    func label(for uiLanguage: AppUILanguage) -> String {
        switch uiLanguage {
        case .persian:
            switch self {
            case .atTime: return "دقیقاً همان موقع"
            case .fiveMinutes: return "۵ دقیقه قبل"
            case .fifteenMinutes: return "۱۵ دقیقه قبل"
            case .thirtyMinutes: return "۳۰ دقیقه قبل"
            case .oneHour: return "۱ ساعت قبل"
            case .oneDay: return "۱ روز قبل"
            }
        case .english:
            switch self {
            case .atTime: return "At event time"
            case .fiveMinutes: return "5 minutes before"
            case .fifteenMinutes: return "15 minutes before"
            case .thirtyMinutes: return "30 minutes before"
            case .oneHour: return "1 hour before"
            case .oneDay: return "1 day before"
            }
        }
    }
}

struct VoiceCalendarItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var notes: String
    var eventDate: Date
    var isAllDay: Bool = false
    var durationMinutes: Int = 60
    var reminderLeadMinutes: Int = 15
    var voiceLocale: String = VoiceLanguage.persian.rawValue
    var originalTranscript: String = ""
    var calendarEventIdentifier: String?
    var notificationIdentifier: String?
    var savedToAppleCalendar: Bool = false
    var isCompleted: Bool = false
    var createdAt: Date = Date()

    var reminderFireDate: Date {
        eventDate.addingTimeInterval(TimeInterval(-reminderLeadMinutes * 60))
    }

    var endDate: Date {
        eventDate.addingTimeInterval(TimeInterval(max(15, durationMinutes) * 60))
    }
}

struct ParsedVoiceDraft: Equatable {
    var title: String
    var notes: String
    var eventDate: Date
    var hasExplicitDate: Bool
    var hasExplicitTime: Bool
    var isAllDay: Bool
    var reminderLeadMinutes: Int?
    var voiceLocale: VoiceLanguage
    var originalTranscript: String
    var matchedSummary: [String]
}

struct PermissionStatusSummary: Equatable {
    var microphoneGranted: Bool = false
    var speechGranted: Bool = false
    var calendarGranted: Bool = false
    var notificationsGranted: Bool = false
}

struct AppSettings: Codable, Equatable {
    var uiLanguage: AppUILanguage = .persian
    var defaultVoiceLanguage: VoiceLanguage = .persian
    var defaultReminderLead: ReminderLeadTime = .fifteenMinutes
    var defaultDurationMinutes: Int = 60
    var syncToAppleCalendar: Bool = true
    var scheduleLocalNotification: Bool = true
    var preferredCalendarIdentifier: String?
}
