import SwiftUI

/// 化境ChemX —— 高中化学专项：化合物 / 实验 / 方程式 / 公式 /
/// 摩尔质量计算 / 元素周期表 / 知识点 / 收藏。
@main
struct ChemLabApp: App {
    @StateObject private var store = DataStore()
    /// 外观三档：跟随系统（默认）/ 浅色 / 深色，设置页可调并持久化
    @AppStorage(AppearanceMode.storageKey) private var appearanceRaw =
        AppearanceMode.system.rawValue

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(
                    AppearanceMode(rawValue: appearanceRaw)?.colorScheme)
        }
        // Mac Catalyst 窗口比例：默认 1280x860（约 3:2，宽窗一屏看全
        // 周期表/3D 详情），最小尺寸由 RootView 的 Catalyst frame 钳制；
        // iPhone 上 defaultSize 不生效、行为不变。
        .defaultSize(width: 1280, height: 860)
        .windowResizability(.contentMinSize)
        .commands {
            // Mac 菜单栏/快捷键：⌘1...⌘5 切 Tab（RootView 监听通知），
            // 外观三档与设置页同一 AppStorage，菜单里直接切换。
            CommandGroup(after: .toolbar) {
                Button("首页") { Self.selectTab(0) }
                    .keyboardShortcut("1", modifiers: .command)
                Button("化合物") { Self.selectTab(1) }
                    .keyboardShortcut("2", modifiers: .command)
                Button("实验") { Self.selectTab(2) }
                    .keyboardShortcut("3", modifiers: .command)
                Button("元素周期表") { Self.selectTab(3) }
                    .keyboardShortcut("4", modifiers: .command)
                Button("收藏") { Self.selectTab(4) }
                    .keyboardShortcut("5", modifiers: .command)
                Divider()
                appearanceButton(.system)
                appearanceButton(.light)
                appearanceButton(.dark)
            }
        }
    }

    private func appearanceButton(
        _ mode: AppearanceMode) -> Button<Label<Text, Image>> {
        Button {
            appearanceRaw = mode.rawValue
        } label: {
            Label(mode.label,
                  systemImage: appearanceRaw == mode.rawValue
                    ? "checkmark" : mode.icon)
        }
    }

    static let selectTabNotification =
        Notification.Name("chem.mac.selectTab")

    private static func selectTab(_ index: Int) {
        NotificationCenter.default.post(
            name: selectTabNotification, object: index)
    }
}
