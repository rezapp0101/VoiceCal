import SwiftUI
import UserNotifications

final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .list])
    }
}

@main
struct VoiceCalApp: App {
    @State private var viewModel = AppViewModel()
    private let notificationDelegate = NotificationDelegate()

    init() {
        UNUserNotificationCenter.current().delegate = notificationDelegate
    }

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .environment(\.layoutDirection, viewModel.settings.uiLanguage.isRTL ? .rightToLeft : .leftToRight)
                .environment(\.locale, Locale(identifier: viewModel.settings.uiLanguage.rawValue))
                .task {
                    await viewModel.onAppear()
                }
        }
    }
}
