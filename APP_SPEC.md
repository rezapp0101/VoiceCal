# VoiceCal — App Specification (`APP_SPEC.md`)

## Overview
**VoiceCal** is a native iOS 17+ voice-first calendar note and reminder app built
in **SwiftUI**. Speak naturally in **Persian (`fa-IR`)** or **German (`de-DE`)**
to create a Gregorian (Miladi) calendar event and schedule a local iPhone
notification reminder — **100% offline parsing, zero external API keys required**.

## Identity & Target
- **App Display Name**: `VoiceCal`
- **Bundle Identifier**: `com.appbuilder.voicecal`
- **Minimum iOS Version**: `iOS 17.0`
- **Device Family**: iPhone (`TARGETED_DEVICE_FAMILY: "1"`)
- **Stack**: SwiftUI + `@Observable` (Observation) + XcodeGen (`project.yml`)
- **Build Target (No Mac)**: GitHub Actions `macos-latest` → unsigned `VoiceCal.ipa`

## Core MVP Features
1. **Voice Capture (`SpeechRecognizerService`)**: Live transcription using
   Apple's `SFSpeechRecognizer` with instant switching between **Persian
   (`fa-IR`)** and **German (`de-DE`)**. Gracefully checks
   `supportsOnDeviceRecognition` and handles permission states cleanly.
2. **Offline Bilingual Date/Time Parser (`VoiceNoteParser`)**: Zero-cost local
   NLP parser handling Persian digits (`۰-۹`), relative dates (`فردا`,
   `پس‌فردا`, `۳ روز دیگه`, `morgen`, `übermorgen`, `in 3 tagen`), weekdays,
   Gregorian months (German & Persian transliterated), numeric dates, times
   (`ساعت ۱۰ و نیم`, `۵ عصر`, `halb 10`, `viertel vor 10`, `14:30`), reminder
   lead times, and filler-phrase cleanup for crisp event titles.
3. **Apple Calendar Integration (`CalendarService`)**: Uses `EventKit`
   (`requestFullAccessToEvents()` on iOS 17+) to save `EKEvent` entries with
   `EKAlarm` directly into the user's selected Gregorian Apple Calendar and
   delete them cleanly if removed in-app.
4. **Local Notification Reminders (`NotificationService`)**: Schedules reliable
   `UNUserNotificationCenter` calendar alerts on the target date/time minus the
   chosen lead time (at time / 5m / 15m / 30m / 1h / 1d before).
5. **Bilingual UI (Persian RTL / English LTR)**: Switchable inside Settings,
   following System Light & Dark Mode with Apple-clean minimal aesthetics.

## Screens & Navigation (`TabView`)
1. **Voice (`RecordView`)**: Language switcher (`فارسی` / `Deutsch`), animated
   mic button, live transcript, tappable example phrases, editable review card,
   one-tap **Save & Remind**.
2. **Reminders (`EventsListView`)**: Searchable upcoming/past notes grouped by
   Today / Tomorrow / Upcoming / Past, swipe-to-delete, status badges, and `+`
   manual quick-add sheet.
3. **Calendar (`CalendarMonthView`)**: Native graphical Gregorian month picker,
   day event list, and quick voice-add prefilled with the selected day.
4. **Settings (`SettingsView`)**: UI language (`فارسی RTL` / `English LTR`),
   default voice language, default reminder alert, default duration, Apple
   Calendar sync & calendar selection, live permission status indicators, and
   voice phrasing guide.

## Data Model & Persistence
- `VoiceCalendarItem` (`Codable`, `Identifiable`, `Equatable`): stores `id`,
  `title`, `notes`, `eventDate`, `durationMinutes`, `reminderLeadMinutes`,
  `voiceLocale`, `originalTranscript`, `calendarEventIdentifier`,
  `notificationIdentifier`, `savedToAppleCalendar`, `isCompleted`, `createdAt`.
- Stored locally as atomic JSON in `Application Support/VoiceCal/items.json`
  (zero third-party DB dependencies, instant unit-testability).

## Required iOS Permissions (`Info.plist`)
- `NSMicrophoneUsageDescription`: Capture voice notes for calendar reminders.
- `NSSpeechRecognitionUsageDescription`: Convert spoken Persian/German audio to text.
- `NSCalendarsUsageDescription`: Save and manage voice notes in your calendar.
- `NSCalendarsFullAccessUsageDescription`: Create, view, and delete events in your Gregorian Apple Calendar (iOS 17+).
- `NSCalendarsWriteOnlyAccessUsageDescription`: Save new calendar events created from your voice notes.

## Verification Checklist
- [ ] Static verification via `verify_ios_project.py` passes with 0 errors.
- [ ] Unit tests cover Persian & German dates, times, digits, lead times, and title extraction.
- [ ] GitHub Actions `macos-latest` workflow compiles with `xcodegen` + `xcodebuild`, runs `VoiceCalTests`, and uploads `VoiceCal-unsigned-ipa`.
- [ ] Real-device verification on iPhone (mic, `fa-IR` / `de-DE` recognition, EventKit calendar write, notification delivery).
