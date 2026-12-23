import Foundation

struct AppStrings {
    let language: AppUILanguage

    private var isFA: Bool { language == .persian }

    // Tabs
    var tabVoice: String { isFA ? "صدا" : "Voice" }
    var tabReminders: String { isFA ? "یادآوری‌ها" : "Reminders" }
    var tabCalendar: String { isFA ? "تقویم" : "Calendar" }
    var tabSettings: String { isFA ? "تنظیمات" : "Settings" }

    // Voice screen
    var voiceTitle: String { isFA ? "ثبت با صدا" : "Voice Capture" }
    var voiceSubtitle: String {
        isFA ? "بگو کی، کجا و چه کاری را در تقویم ثبت و یادآوری کنم" : "Speak naturally to schedule a calendar note and reminder"
    }
    var tapToSpeak: String { isFA ? "برای صحبت ضربه بزن" : "Tap to speak" }
    var listening: String { isFA ? "در حال گوش دادن..." : "Listening..." }
    var tapToStop: String { isFA ? "برای توقف ضربه بزن" : "Tap to stop" }
    var liveTranscript: String { isFA ? "متن شنیده‌شده" : "Transcript" }
    var emptyTranscriptHint: String {
        isFA ? "مثلاً: «فردا ساعت ۱۰ یادم بنداز برم دکتر» یا «Morgen um 14 Uhr Zahnarzt»"
             : "e.g. \"فردا ساعت ۱۰ برم دکتر\" or \"Morgen um 14 Uhr Zahnarzt\""
    }
    var tryExamples: String { isFA ? "نمونه سریع (برای تست بدون میکروفون)" : "Quick examples" }
    var clearText: String { isFA ? "پاک کردن" : "Clear" }
    var analyzeText: String { isFA ? "تحلیل متن" : "Parse" }
    var reviewTitle: String { isFA ? "بررسی و ویرایش قبل از ذخیره" : "Review before saving" }
    var fieldTitle: String { isFA ? "عنوان یادداشت" : "Title" }
    var fieldNotes: String { isFA ? "توضیحات بیشتر (اختیاری)" : "Notes (optional)" }
    var fieldDate: String { isFA ? "تاریخ (میلادی)" : "Date (Gregorian)" }
    var fieldTime: String { isFA ? "ساعت" : "Time" }
    var fieldAllDay: String { isFA ? "تمام روز" : "All day" }
    var fieldReminder: String { isFA ? "زمان یادآوری" : "Reminder alert" }
    var fieldDuration: String { isFA ? "مدت رویداد" : "Duration" }
    var fieldSyncCalendar: String { isFA ? "ثبت در Apple Calendar" : "Save to Apple Calendar" }
    var fieldNotifyMe: String { isFA ? "ارسال نوتیفیکیشن یادآوری" : "Schedule local notification" }
    var saveButton: String { isFA ? "ذخیره در تقویم و یادآوری" : "Save & Remind" }
    var detectedPrefix: String { isFA ? "تشخیص داده‌شده:" : "Detected:" }
    var savedSuccessTitle: String { isFA ? "ذخیره شد!" : "Saved!" }
    var savedSuccessBody: String {
        isFA ? "یادداشت شما با موفقیت ثبت و یادآوری آن تنظیم شد." : "Your note has been saved and its reminder is scheduled."
    }
    var onDeviceBadge: String { isFA ? "تشخیص روی دستگاه" : "On-device" }
    var onlineSpeechNote: String {
        isFA ? "ممکن است اپل برای تشخیص فارسی از سرور خود استفاده کند؛ اما تحلیل تاریخ و ساعت ۱۰۰٪ آفلاین است."
             : "Apple Speech may use servers for Persian recognition; date & time parsing is 100% offline."
    }
    var manualTypePlaceholder: String {
        isFA ? "یا متن را اینجا بنویس و تحلیل بزن..." : "Or type a phrase here and tap Parse..."
    }

    // Reminders list
    var remindersTitle: String { isFA ? "یادآوری‌ها" : "Reminders" }
    var searchPlaceholder: String { isFA ? "جستجو در یادداشت‌ها..." : "Search reminders..." }
    var emptyListTitle: String { isFA ? "هنوز یادآوری ثبت نشده" : "No reminders yet" }
    var emptyListSubtitle: String {
        isFA ? "از تب «صدا» صحبت کن یا دکمه + را بزن تا اولین یادداشت را بسازی."
             : "Use the Voice tab or tap + to create your first note."
    }
    var sectionToday: String { isFA ? "امروز" : "Today" }
    var sectionTomorrow: String { isFA ? "فردا" : "Tomorrow" }
    var sectionUpcoming: String { isFA ? "آینده" : "Upcoming" }
    var sectionPast: String { isFA ? "گذشته" : "Past" }
    var syncedAppleCal: String { isFA ? "در تقویم اپل" : "Apple Calendar" }
    var newManualNote: String { isFA ? "یادداشت جدید" : "New Note" }
    var cancel: String { isFA ? "انصراف" : "Cancel" }
    var delete: String { isFA ? "حذف" : "Delete" }

    // Calendar screen
    var calendarTitle: String { isFA ? "تقویم میلادی" : "Calendar" }
    var noEventsThisDay: String { isFA ? "برای این روز یادداشتی ثبت نشده" : "No notes scheduled for this day" }
    var addForThisDay: String { isFA ? "افزودن یادداشت برای این روز" : "Add note for this day" }

    // Settings screen
    var settingsTitle: String { isFA ? "تنظیمات" : "Settings" }
    var sectionLanguage: String { isFA ? "زبان و گفتار" : "Language & Speech" }
    var uiLanguageLabel: String { isFA ? "زبان برنامه" : "App Language" }
    var voiceLanguageLabel: String { isFA ? "زبان پیش‌فرض صدا" : "Default Voice Language" }
    var sectionDefaults: String { isFA ? "پیش‌فرض‌ها" : "Defaults" }
    var targetCalendarLabel: String { isFA ? "تقویم مقصد در آیفون" : "Target Apple Calendar" }
    var defaultCalendarOption: String { isFA ? "تقویم پیش‌فرض سیستم" : "System Default" }
    var sectionPermissions: String { isFA ? "مجوزهای آیفون" : "iOS Permissions" }
    var permMic: String { isFA ? "میکروفون" : "Microphone" }
    var permSpeech: String { isFA ? "تشخیص گفتار" : "Speech Recognition" }
    var permCalendar: String { isFA ? "تقویم اپل" : "Apple Calendar" }
    var permNotifications: String { isFA ? "نوتیفیکیشن‌ها" : "Notifications" }
    var granted: String { isFA ? "فعال" : "Allowed" }
    var notGranted: String { isFA ? "نیاز به مجوز" : "Not allowed" }
    var requestPermissionsBtn: String { isFA ? "درخواست مجوزها" : "Request Permissions" }
    var openSettingsBtn: String { isFA ? "باز کردن تنظیمات آیفون" : "Open iOS Settings" }
    var sectionTips: String { isFA ? "راهنمای جمله‌های صوتی" : "Voice Phrasing Guide" }
    var tipPersianHeader: String { isFA ? "نمونه‌های فارسی" : "Persian examples" }
    var tipGermanHeader: String { isFA ? "نمونه‌های آلمانی" : "German examples" }
    var minutesShort: String { isFA ? "دقیقه" : "min" }
    var ok: String { isFA ? "باشه" : "OK" }
    var errorTitle: String { isFA ? "خطا" : "Error" }
    var emptyTitleError: String { isFA ? "لطفاً یک عنوان برای یادداشت وارد کن." : "Please enter a title for the note." }
}
