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
    }
}
