import SwiftUI
import BackgroundTasks
import UserNotifications

@main
struct MailHubApp: App {
    @StateObject private var store = MailStore()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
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
