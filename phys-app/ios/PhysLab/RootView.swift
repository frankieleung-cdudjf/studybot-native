import SwiftUI

/// 底部五 Tab：首页 / 实验 / 模型 / 考点 / 我的。
/// Tab 栏与导航栏用毛玻璃材质（液态玻璃层次），内容区标准材质卡片。
/// navigationDestination 只在每个栈的根部注册一次，避免同一栈内重复注册。
struct RootView: View {
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            stack { HomeView() }
                .tabItem { Label("首页", systemImage: "house.fill") }
                .tag(0)
            stack { ExperimentsView() }
                .tabItem { Label("实验", systemImage: "flask.fill") }
                .tag(1)
            stack { ModelsView() }
                .tabItem { Label("模型", systemImage: "cube.transparent.fill") }
                .tag(2)
            stack { TopicsView() }
                .tabItem { Label("考点", systemImage: "target") }
                .tag(3)
            stack { MineView() }
                .tabItem { Label("我的", systemImage: "person.crop.circle.fill") }
                .tag(4)
        }
        .tint(Theme.accent)
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }

    /// 每栈统一注册详情目的地（实验/模型/考点/公式跨 Tab 互跳）
    private func stack<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        NavigationStack {
            content()
                .navigationDestination(for: Experiment.self) {
                    ExperimentDetailView(experiment: $0)
                }
                .navigationDestination(for: PhysModel.self) {
                    ModelDetailView(model: $0)
                }
                .navigationDestination(for: Checkpoint.self) {
                    CheckpointDetailView(checkpoint: $0)
                }
                .navigationDestination(for: FormulaItem.self) {
                    FormulaDetailView(formula: $0)
                }
        }
    }
}
