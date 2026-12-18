import SwiftUI

/// 底部 Tab：首页 / 化合物 / 实验 / 周期表 / 收藏。
/// Tab 栏与导航栏用毛玻璃材质（液态玻璃层次），内容区标准材质卡片。
/// navigationDestination 只在每个栈的根部注册一次，避免同一栈内重复注册。
struct RootView: View {
    @State private var tab: Int

    init(initialTab: Int = 0) {
        _tab = State(initialValue: min(max(initialTab, 0), 4))
    }

    var body: some View {
        #if targetEnvironment(macCatalyst)
        // Mac 窗口最小尺寸：保证周期表 18 列与 3D 详情不被压扁；
        // 配合 WindowGroup defaultSize 1280x860 / contentMinSize。
        tabContent.frame(minWidth: 960, minHeight: 640)
        #else
        tabContent
        #endif
    }

    private var tabContent: some View {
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
            .tabItem { Label("化合物", systemImage: chemSymbol("flask.fill")) }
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
        // iPadOS：regular 侧边栏、compact 底部 Tab（分屏/台前调度窄窗
        // 自动回落紧凑布局）；iPhone 保持底部 Tab 原样。
        .chemSidebarAdaptableTabStyle()
        .tint(Theme.teal)
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        // Mac 菜单 ⌘1...⌘5 切 Tab（ChemLabApp.commands 发通知）
        .onReceive(NotificationCenter.default.publisher(
            for: ChemLabApp.selectTabNotification)) { note in
            if let index = note.object as? Int,
               (0...4).contains(index) {
                tab = index
            }
        }
    }
}
