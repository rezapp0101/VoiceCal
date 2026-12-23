import SwiftUI

struct RecordView: View {
    @Bindable var viewModel: AppViewModel

    @State private var draftTitle: String = ""
    @State private var draftNotes: String = ""
    @State private var draftDate: Date = Date()
    @State private var draftAllDay: Bool = false
    @State private var draftLead: ReminderLeadTime = .fifteenMinutes
    @State private var draftDuration: Int = 60
    @State private var syncCalendar: Bool = true
    @State private var notifyMe: Bool = true
    @State private var isSaving: Bool = false

    private let persianExamples = [
        "فردا ساعت ۱۰ یادم بنداز برم دکتر",
        "پنجشنبه ساعت ۵ عصر جلسه با تیم",
        "۳ روز دیگه ساعت ۹ صبح قبض رو پرداخت کنم"
    ]

    private let germanExamples = [
        "Morgen um 14 Uhr Zahnarzt Termin",
        "Übermorgen halb 10 Meeting mit Alex",
        "Am 25. Dezember um 18 Uhr Familie anrufen"
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Header subtitle
                    Text(viewModel.strings.voiceSubtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)

                    // Voice Language Switcher
                    Picker("Voice Language", selection: $viewModel.activeVoiceLanguage) {
                        ForEach(VoiceLanguage.allCases) { lang in
                            Text("\(lang.flag) \(lang.shortLabel)").tag(lang)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 24)
                    .disabled(viewModel.speechService.isRecording)

                    // Hero Mic Button
                    micSection

                    // Live / Editable Transcript Card
                    transcriptCard

                    // Editable Parsed Draft Review Card
                    if let draft = viewModel.reviewDraft {
                        reviewCard(draft: draft)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }

                    // Example Chips
                    examplesSection
                }
                .padding(.vertical, 16)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(viewModel.strings.voiceTitle)
            .onChange(of: viewModel.speechService.transcript) { _, newValue in
                if viewModel.speechService.isRecording {
                    viewModel.editableTranscript = newValue
                }
            }
            .onAppear {
                if let draft = viewModel.reviewDraft {
                    syncDraftFields(from: draft)
                }
            }
            .onChange(of: viewModel.reviewDraft) { _, newDraft in
                if let newDraft {
                    syncDraftFields(from: newDraft)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: viewModel.reviewDraft != nil)
        }
    }

    private func syncDraftFields(from newDraft: ParsedVoiceDraft) {
        draftTitle = newDraft.title
        draftNotes = newDraft.notes
        draftDate = newDraft.eventDate
        draftAllDay = newDraft.isAllDay
        if let customLead = newDraft.reminderLeadMinutes,
           let matched = ReminderLeadTime.allCases.min(by: { abs($0.rawValue - customLead) < abs($1.rawValue - customLead) }) {
            draftLead = matched
        } else {
            draftLead = viewModel.settings.defaultReminderLead
        }
        draftDuration = viewModel.settings.defaultDurationMinutes
        syncCalendar = viewModel.settings.syncToAppleCalendar
        notifyMe = viewModel.settings.scheduleLocalNotification
    }

    // MARK: - Mic Button

    private var micSection: some View {
        let isRec = viewModel.speechService.isRecording
        let pulseScale = isRec ? (1.0 + CGFloat(viewModel.speechService.audioLevel) * 0.35) : 1.0

        return VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(isRec ? Color.red.opacity(0.18) : Color.accentColor.opacity(0.14))
                    .frame(width: 146, height: 146)
                    .scaleEffect(pulseScale)
                    .animation(.easeOut(duration: 0.12), value: pulseScale)

                Circle()
                    .fill(isRec ? Color.red.opacity(0.28) : Color.accentColor.opacity(0.22))
                    .frame(width: 118, height: 118)

                Button {
                    Task {
                        await viewModel.toggleRecording()
                    }
                } label: {
                    Image(systemName: isRec ? "stop.fill" : "mic.fill")
                        .font(.system(size: 38, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 92, height: 92)
                        .background(
                            isRec
                            ? LinearGradient(colors: [.red, .orange], startPoint: .topLeading, endPoint: .bottomTrailing)
                            : LinearGradient(colors: [Color.accentColor, Color.indigo], startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: Circle()
                        )
                        .shadow(color: (isRec ? Color.red : Color.accentColor).opacity(0.35), radius: 14, y: 6)
                }
                .accessibilityLabel(isRec ? viewModel.strings.tapToStop : viewModel.strings.tapToSpeak)
            }

            Text(isRec ? viewModel.strings.listening : viewModel.strings.tapToSpeak)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(isRec ? .red : .secondary)

            if let speechErr = viewModel.speechService.errorMessage {
                Text(speechErr)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            Text(viewModel.strings.onlineSpeechNote)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
        }
    }

    // MARK: - Transcript Card

    private var transcriptCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(viewModel.strings.liveTranscript, systemImage: "waveform")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if !viewModel.editableTranscript.isEmpty {
                    Button(viewModel.strings.clearText) {
                        viewModel.clearDraft()
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                }
            }

            TextField(
                viewModel.strings.manualTypePlaceholder,
                text: $viewModel.editableTranscript,
                axis: .vertical
            )
            .lineLimit(2...5)
            .textFieldStyle(.plain)
            .padding(12)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .environment(\.layoutDirection, viewModel.activeVoiceLanguage == .persian ? .rightToLeft : .leftToRight)

            HStack {
                Text(viewModel.strings.emptyTranscriptHint)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(2)
                Spacer()
                Button {
                    viewModel.parseCurrentTranscript()
                } label: {
                    Label(viewModel.strings.analyzeText, systemImage: "sparkles")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(viewModel.editableTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground).opacity(0.65), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(.separator.opacity(0.35), lineWidth: 0.5)
        )
        .padding(.horizontal, 16)
    }

    // MARK: - Review Card

    private func reviewCard(draft: ParsedVoiceDraft) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(viewModel.strings.reviewTitle, systemImage: "calendar.badge.plus")
                    .font(.headline)
                Spacer()
            }

            if !draft.matchedSummary.isEmpty {
                HStack(spacing: 6) {
                    Text(viewModel.strings.detectedPrefix)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(draft.matchedSummary, id: \.self) { chip in
                                Text(chip)
                                    .font(.caption2.weight(.medium))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.accentColor.opacity(0.14), in: Capsule())
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                    }
                }
            }

            VStack(spacing: 10) {
                TextField(viewModel.strings.fieldTitle, text: $draftTitle)
                    .padding(10)
                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                TextField(viewModel.strings.fieldNotes, text: $draftNotes, axis: .vertical)
                    .lineLimit(2...4)
                    .padding(10)
                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Toggle(viewModel.strings.fieldAllDay, isOn: $draftAllDay)
                .font(.subheadline)

            DatePicker(
                viewModel.strings.fieldDate,
                selection: $draftDate,
                displayedComponents: draftAllDay ? [.date] : [.date, .hourAndMinute]
            )
            .environment(\.calendar, Calendar(identifier: .gregorian))
            .font(.subheadline)

            Picker(viewModel.strings.fieldReminder, selection: $draftLead) {
                ForEach(ReminderLeadTime.allCases) { lead in
                    Text(lead.label(for: viewModel.settings.uiLanguage)).tag(lead)
                }
            }
            .font(.subheadline)

            if !draftAllDay {
                Picker(viewModel.strings.fieldDuration, selection: $draftDuration) {
                    Text("15 \(viewModel.strings.minutesShort)").tag(15)
                    Text("30 \(viewModel.strings.minutesShort)").tag(30)
                    Text("60 \(viewModel.strings.minutesShort)").tag(60)
                    Text("90 \(viewModel.strings.minutesShort)").tag(90)
                }
                .font(.subheadline)
            }

            Divider()

            Toggle(viewModel.strings.fieldSyncCalendar, isOn: $syncCalendar)
                .font(.subheadline)
            Toggle(viewModel.strings.fieldNotifyMe, isOn: $notifyMe)
                .font(.subheadline)

            Button {
                Task {
                    isSaving = true
                    _ = await viewModel.saveItem(
                        title: draftTitle,
                        notes: draftNotes,
                        eventDate: draftDate,
                        isAllDay: draftAllDay,
                        durationMinutes: draftDuration,
                        reminderLeadMinutes: draftLead.rawValue,
                        syncToCalendar: syncCalendar,
                        scheduleNotification: notifyMe,
                        voiceLocale: draft.voiceLocale,
                        originalTranscript: draft.originalTranscript
                    )
                    isSaving = false
                }
            } label: {
                HStack {
                    if isSaving {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "checkmark.circle.fill")
                    }
                    Text(viewModel.strings.saveButton)
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isSaving)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
        .padding(.horizontal, 16)
    }

    // MARK: - Example Chips

    private var examplesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(viewModel.strings.tryExamples)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    let list = viewModel.activeVoiceLanguage == .persian ? persianExamples : germanExamples
                    ForEach(list, id: \.self) { phrase in
                        Button {
                            viewModel.applyExamplePhrase(phrase, locale: viewModel.activeVoiceLanguage)
                        } label: {
                            Text(phrase)
                                .font(.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                                .overlay(Capsule().strokeBorder(.separator.opacity(0.4), lineWidth: 0.5))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }
}
