import SwiftUI

struct ContentView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $viewModel.selectedTab) {
                RecordView(viewModel: viewModel)
                    .tabItem {
                        Label(viewModel.strings.tabVoice, systemImage: "mic.fill")
                    }
                    .tag(0)

                EventsListView(viewModel: viewModel)
                    .tabItem {
                        Label(viewModel.strings.tabReminders, systemImage: "checklist")
                    }
                    .tag(1)

                CalendarMonthView(viewModel: viewModel)
                    .tabItem {
                        Label(viewModel.strings.tabCalendar, systemImage: "calendar")
                    }
                    .tag(2)

                SettingsView(viewModel: viewModel)
                    .tabItem {
                        Label(viewModel.strings.tabSettings, systemImage: "gearshape.fill")
                    }
                    .tag(3)
            }

            if viewModel.showSavedBanner {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(viewModel.strings.savedSuccessTitle)
                            .font(.subheadline.weight(.semibold))
                        Text(viewModel.strings.savedSuccessBody)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(.separator.opacity(0.4), lineWidth: 0.5)
                )
                .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: viewModel.showSavedBanner)
        .alert(
            viewModel.strings.errorTitle,
            isPresented: Binding(
                get: { viewModel.alertMessage != nil },
                set: { if !$0 { viewModel.alertMessage = nil } }
            ),
            actions: {
                Button(viewModel.strings.ok, role: .cancel) {
                    viewModel.alertMessage = nil
                }
            },
            message: {
                Text(viewModel.alertMessage ?? "")
            }
        )
    }
}
