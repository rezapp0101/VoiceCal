import SwiftUI

struct CalendarMonthView: View {
    @Bindable var viewModel: AppViewModel
    @State private var selectedDate: Date = Date()

    private var dayItems: [VoiceCalendarItem] {
        viewModel.items(on: selectedDate)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    DatePicker(
                        viewModel.strings.fieldDate,
                        selection: $selectedDate,
                        displayedComponents: [.date]
                    )
                    .datePickerStyle(.graphical)
                    .environment(\.calendar, Calendar(identifier: .gregorian))
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .padding(.horizontal, 16)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(selectedDate, style: .date)
                                .font(.headline)
                            Spacer()
                            Button {
                                viewModel.prepareDraftForDate(selectedDate)
                            } label: {
                                Label(viewModel.strings.addForThisDay, systemImage: "mic.badge.plus")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }

                        if dayItems.isEmpty {
                            Text(viewModel.strings.noEventsThisDay)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, 20)
                        } else {
                            ForEach(dayItems) { item in
                                ReminderRowView(
                                    item: item,
                                    strings: viewModel.strings,
                                    onToggle: { viewModel.toggleCompleted(item) }
                                )
                                Divider()
                            }
                        }
                    }
                    .padding(16)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .padding(.horizontal, 16)
                }
                .padding(.vertical, 12)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(viewModel.strings.calendarTitle)
        }
    }
}
