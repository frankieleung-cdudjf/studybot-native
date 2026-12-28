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
        // 必须先 register 再 submit：未注册就 submit 会抛 NSInternalInconsistencyException 启动闪退
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: "com.tifen.mailhub.refresh",
            using: nil
        ) { task in
            guard let refreshTask = task as? BGAppRefreshTask else { task.setTaskCompleted(success: false); return }
            Self.scheduleRefresh()
            let work = Task { @MainActor in
                let store = MailStore()
                await store.refreshAll(light: true)
                refreshTask.setTaskCompleted(success: !Task.isCancelled)
            }
            refreshTask.expirationHandler = { work.cancel() }
        }
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: "com.tifen.mailhub.processing",
            using: nil
        ) { task in
            guard let processingTask = task as? BGProcessingTask else { task.setTaskCompleted(success: false); return }
            Self.scheduleRefresh()
            let work = Task { @MainActor in
                let store = MailStore()
                await store.refreshAll(light: true)
                processingTask.setTaskCompleted(success: !Task.isCancelled)
            }
            processingTask.expirationHandler = { work.cancel() }
        }
        Self.scheduleRefresh()
    }

    static func scheduleRefresh() {
        // earliestBeginDate 只是最早可运行时间，实际由 iOS 按电量/使用习惯调度；
        // 设到最短并双任务并行提交，提高被系统放行的机会。
        let request = BGAppRefreshTaskRequest(identifier: "com.tifen.mailhub.refresh")
        request.earliestBeginDate = Date(timeIntervalSinceNow: 5 * 60)
        try? BGTaskScheduler.shared.submit(request)
        let processing = BGProcessingTaskRequest(identifier: "com.tifen.mailhub.processing")
        processing.requiresNetworkConnectivity = true
        processing.requiresExternalPower = false
        processing.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
        try? BGTaskScheduler.shared.submit(processing)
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
                Task { await store.refreshAll(light: true) }
            }
        }
    }
}
