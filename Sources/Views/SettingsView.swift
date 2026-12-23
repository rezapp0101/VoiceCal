import EventKit
import SwiftUI
import UIKit

struct SettingsView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        NavigationStack {
            Form {
                // Language & Speech
                Section(viewModel.strings.sectionLanguage) {
                    Picker(viewModel.strings.uiLanguageLabel, selection: $viewModel.settings.uiLanguage) {
                        ForEach(AppUILanguage.allCases) { lang in
                            Text(lang.displayName).tag(lang)
                        }
                    }

                    Picker(viewModel.strings.voiceLanguageLabel, selection: $viewModel.settings.defaultVoiceLanguage) {
                        ForEach(VoiceLanguage.allCases) { lang in
                            Text("\(lang.flag) \(lang.shortLabel)").tag(lang)
                        }
                    }
                }

                // Defaults
                Section(viewModel.strings.sectionDefaults) {
                    Picker(viewModel.strings.fieldReminder, selection: $viewModel.settings.defaultReminderLead) {
                        ForEach(ReminderLeadTime.allCases) { lead in
                            Text(lead.label(for: viewModel.settings.uiLanguage)).tag(lead)
                        }
                    }

                    Picker(viewModel.strings.fieldDuration, selection: $viewModel.settings.defaultDurationMinutes) {
                        Text("15 \(viewModel.strings.minutesShort)").tag(15)
                        Text("30 \(viewModel.strings.minutesShort)").tag(30)
                        Text("60 \(viewModel.strings.minutesShort)").tag(60)
                        Text("90 \(viewModel.strings.minutesShort)").tag(90)
                    }

                    Toggle(viewModel.strings.fieldSyncCalendar, isOn: $viewModel.settings.syncToAppleCalendar)
                    Toggle(viewModel.strings.fieldNotifyMe, isOn: $viewModel.settings.scheduleLocalNotification)

                    if !viewModel.availableCalendars.isEmpty {
                        Picker(viewModel.strings.targetCalendarLabel, selection: $viewModel.settings.preferredCalendarIdentifier) {
                            Text(viewModel.strings.defaultCalendarOption).tag(String?.none)
                            ForEach(viewModel.availableCalendars, id: \.calendarIdentifier) { cal in
                                Text(cal.title).tag(String?.some(cal.calendarIdentifier))
                            }
                        }
                    }
                }

                // Permissions
                Section(viewModel.strings.sectionPermissions) {
                    permissionRow(viewModel.strings.permMic, granted: viewModel.permissions.microphoneGranted, icon: "mic.fill")
                    permissionRow(viewModel.strings.permSpeech, granted: viewModel.permissions.speechGranted, icon: "waveform")
                    permissionRow(viewModel.strings.permCalendar, granted: viewModel.permissions.calendarGranted, icon: "calendar")
                    permissionRow(viewModel.strings.permNotifications, granted: viewModel.permissions.notificationsGranted, icon: "bell.fill")

                    Button(viewModel.strings.requestPermissionsBtn) {
                        Task {
                            await viewModel.requestAllPermissions()
                        }
                    }

                    Button(viewModel.strings.openSettingsBtn) {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }

                // Phrasing Guide
                Section(viewModel.strings.sectionTips) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(viewModel.strings.tipPersianHeader)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text("• فردا ساعت ۱۰ و نیم یادم بنداز برم دکتر")
                        Text("• پس‌فردا ساعت ۵ عصر خرید خونه")
                        Text("• ۲۵ دسامبر ساعت ۹ شب تماس با مامان")
                        Text("• ۳ روز دیگه ۳۰ دقیقه قبل جلسه مهم")
                    }
                    .font(.caption)
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(viewModel.strings.tipGermanHeader)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text("• Morgen um 14 Uhr Zahnarzt Termin")
                        Text("• Übermorgen halb 10 Meeting")
                        Text("• Donnerstag viertel vor 11 Anruf")
                        Text("• In 3 Tagen 15 Minuten vorher Rechnung zahlen")
                    }
                    .font(.caption)
                    .padding(.vertical, 4)
                }

                Section {
                    HStack {
                        Text("VoiceCal")
                            .fontWeight(.medium)
                        Spacer()
                        Text("v1.0.0")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(viewModel.strings.settingsTitle)
            .onChange(of: viewModel.settings) { _, _ in
                viewModel.persistSettings()
            }
            .onChange(of: viewModel.settings.defaultVoiceLanguage) { _, newLang in
                viewModel.activeVoiceLanguage = newLang
            }
        }
    }

    private func permissionRow(_ label: String, granted: Bool, icon: String) -> some View {
        HStack {
            Label(label, systemImage: icon)
            Spacer()
            Text(granted ? viewModel.strings.granted : viewModel.strings.notGranted)
                .font(.caption.weight(.semibold))
                .foregroundStyle(granted ? .green : .orange)
        }
    }
}
