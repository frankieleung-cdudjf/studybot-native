import SwiftUI
import BackgroundTasks
import UserNotifications

final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound, .badge]
    }
}

@main
struct MailHubApp: App {
    private let notificationDelegate = NotificationDelegate()
    @StateObject private var store = MailStore()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        UNUserNotificationCenter.current().delegate = notificationDelegate
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
        Self.scheduleRefresh()
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: "com.tifen.mailhub.refresh",
            using: nil
        ) { task in
            guard let refreshTask = task as? BGAppRefreshTask else { return }
            Self.scheduleRefresh()
            let work = Task { @MainActor in
                let store = MailStore()
                await store.refreshAll()
                refreshTask.setTaskCompleted(success: true)
            }
            refreshTask.expirationHandler = { work.cancel() }
        }
    }

    static func scheduleRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: "com.tifen.mailhub.refresh")
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
        .onChange(of: scenePhase) { phase in
            if phase == .background {
                Self.scheduleRefresh()
                store.persist()
            } else if phase == .active {
                Task { await store.refreshAll() }
            }
        }
    }
}
