import SwiftUI

/// 数境MathX —— 高中数学独立专项：函数 / 圆锥曲线 / 立体几何真 3D
/// 模型（参数滑杆实时变形）/ 考点地图 / 公式库 / 精选演练 / 收藏错题。
@main
struct MathLabApp: App {
    @StateObject private var store = DataStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(store.colorScheme)
        }
    }
}
