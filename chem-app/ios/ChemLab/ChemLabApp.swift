import SwiftUI

/// 化境ChemX —— 高中化学专项：化合物 / 实验 / 方程式 / 公式 /
/// 摩尔质量计算 / 元素周期表 / 知识点 / 收藏。
@main
struct ChemLabApp: App {
    @StateObject private var store = DataStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                // 全 App 锁定深色：与系统浅色/深色无关，杜绝浅色洗白与深浅不一致
                .preferredColorScheme(.dark)
        }
    }
}
