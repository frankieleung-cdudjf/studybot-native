import SwiftUI

/// 底部 Tab：首页 / 化合物 / 实验 / 周期表 / 收藏。
/// Tab 栏与导航栏用毛玻璃材质（液态玻璃层次），内容区标准材质卡片。
/// navigationDestination 只在每个栈的根部注册一次，避免同一栈内重复注册。
struct RootView: View {
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { HomeView() }
                .tabItem { Label("首页", systemImage: "house.fill") }
                .tag(0)
            NavigationStack {
                CompoundsView()
                    .navigationDestination(for: Compound.self) {
                        CompoundDetailView(item: $0)
                    }
                    .navigationDestination(for: Experiment.self) {
                        ExperimentDetailView(item: $0)
                    }
                    .navigationDestination(for: Reaction.self) {
                        ReactionDetailView(item: $0)
                    }
            }
            .tabItem { Label("化合物", systemImage: "flask.fill") }
            .tag(1)
            NavigationStack {
                ExperimentsView()
                    .navigationDestination(for: Experiment.self) {
                        ExperimentDetailView(item: $0)
                    }
                    .navigationDestination(for: Compound.self) {
                        CompoundDetailView(item: $0)
                    }
                    .navigationDestination(for: Reaction.self) {
                        ReactionDetailView(item: $0)
                    }
            }
            .tabItem { Label("实验", systemImage: "testtube.2") }
            .tag(2)
            NavigationStack {
                PeriodicTableView()
                    .navigationDestination(for: Compound.self) {
                        CompoundDetailView(item: $0)
                    }
                    .navigationDestination(for: Experiment.self) {
                        ExperimentDetailView(item: $0)
                    }
                    .navigationDestination(for: Reaction.self) {
                        ReactionDetailView(item: $0)
                    }
            }
                .tabItem { Label("周期表", systemImage: "square.grid.3x3.fill") }
                .tag(3)
            NavigationStack {
                FavoritesView()
                    .navigationDestination(for: Compound.self) {
                        CompoundDetailView(item: $0)
                    }
                    .navigationDestination(for: Experiment.self) {
                        ExperimentDetailView(item: $0)
                    }
                    .navigationDestination(for: Reaction.self) {
                        ReactionDetailView(item: $0)
                    }
            }
            .tabItem { Label("收藏", systemImage: "star.fill") }
            .tag(4)
        }
        .tint(Theme.teal)
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: tab)
    }
}
