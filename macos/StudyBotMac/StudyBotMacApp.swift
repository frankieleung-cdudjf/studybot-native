// StudyBot Mac — 原生 SwiftUI macOS 14+ 入口

import SwiftUI

@main
struct StudyBotMacApp: App {
    @StateObject private var store = DataStore()
    @AppStorage("mac.appearance") private var appearance = "system"

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(appearance == "dark" ? .dark
                                      : appearance == "light" ? .light : nil)
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
        .defaultSize(width: 1240, height: 800)

        Settings {
            SettingsView()
                .environmentObject(store)
                .frame(width: 560, height: 520)
                .preferredColorScheme(appearance == "dark" ? .dark
                                      : appearance == "light" ? .light : nil)
        }
    }
}
