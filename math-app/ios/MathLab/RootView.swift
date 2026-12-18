import SwiftUI

/// 五 Tab：首页 / 模型 / 考点 / 题库 / 我的。
/// iPad 适配（2026-12-18）：iOS 18+ sidebarAdaptable——regular 宽度
/// iOS 16/17 回落普通底部 Tab（adaptiveTabStyleCompat，2026-12-19）。
/// （iPad 全屏/宽分屏）显示可收起侧边栏，compact（手机与
/// iPad 窄分屏）保持底部 Tab 与液态玻璃动画原样。
/// Tab 栏与导航栏毛玻璃材质（液态玻璃层次），内容区标准材质卡片；
/// navigationDestination 只在每个栈根部注册一次，避免重复注册。
struct RootView: View {
    @State private var tab = 0
    /// CI 截图演示：-mindmap-demo 打开导图主页，
    /// -mindmap-canvas-demo 直接打开示例导图画布（模拟器代理）
    @State private var demoMindMapHome =
        ProcessInfo.processInfo.arguments.contains("-mindmap-demo")
    @State private var demoMindMapCanvas =
        ProcessInfo.processInfo.arguments.contains("-mindmap-canvas-demo")
    @State private var demoLayout: MMLayoutKind = .brace
    @State private var demoCollapsed: Set<String> = []
    // 线C讲解层截图入口：仅启动参数 -mathxTeaching <模型id> 触发
    @State private var teachingDemoID: String?

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                HomeView()
                    .navigationDestination(for: MathModel.self) {
                        ModelDetailView(model: $0)
                    }
                    .navigationDestination(for: ContentSubPoint.self) {
                        CheckpointDetailView(checkpoint: $0)
                    }
            }
            .tabItem { Label("首页", systemImage: "house.fill") }
            .tag(0)

            NavigationStack {
                ModelsView()
                    .navigationDestination(for: MathModel.self) {
                        ModelDetailView(model: $0)
                    }
                    .navigationDestination(for: ContentSubPoint.self) {
                        CheckpointDetailView(checkpoint: $0)
                    }
            }
            .tabItem { Label("模型", systemImage: "cube.transparent") }
            .tag(1)

            NavigationStack {
                CheckpointsView()
                    .navigationDestination(for: MathModel.self) {
                        ModelDetailView(model: $0)
                    }
                    .navigationDestination(for: ContentSubPoint.self) {
                        CheckpointDetailView(checkpoint: $0)
                    }
            }
            .tabItem { Label("考点", systemImage: "map.fill") }
            .tag(2)

            NavigationStack {
                QuestionsView()
                    .navigationDestination(for: MathModel.self) {
                        ModelDetailView(model: $0)
                    }
                    .navigationDestination(for: ContentSubPoint.self) {
                        CheckpointDetailView(checkpoint: $0)
                    }
            }
            .tabItem { Label("题库", systemImage: safeSymbolName("pencil.and.list.clipboard", fallback: "square.and.pencil")) }
            .tag(3)

            NavigationStack {
                ProfileView()
                    .navigationDestination(for: MathModel.self) {
                        ModelDetailView(model: $0)
                    }
                    .navigationDestination(for: ContentSubPoint.self) {
                        CheckpointDetailView(checkpoint: $0)
                    }
            }
            .tabItem { Label("我的", systemImage: "person.crop.circle.fill") }
            .tag(4)
        }
        .fullScreenCover(isPresented: $demoMindMapHome) {
            NavigationStack { MindMapHomeView() }
        }
        .fullScreenCover(isPresented: $demoMindMapCanvas) {
            NavigationStack {
                MindMapViewer(root: MindMapSample.root(),
                              layoutKind: $demoLayout,
                              collapsed: $demoCollapsed)
            }
        }
        .sheet(isPresented: Binding(
            get: { teachingDemoID != nil },
            set: { if !$0 { teachingDemoID = nil } })) {
            NavigationStack {
                ScrollView {
                    TeachingPanel(
                        topicID: teachingDemoID ?? "unit-circle",
                        params: Catalog.model(
                            id: teachingDemoID ?? "")?.defaults
                            ?? ModelParams(a: 50),
                        paramSpecs: Catalog.model(
                            id: teachingDemoID ?? "")?.paramSpecs ?? [])
                        .padding(16)
                        .readableWidth(920)
                }
                .pageBackground()
                .bottomTabClearance()
                .navigationTitle("分步讲解")
                .navigationBarTitleDisplayMode(.inline)
            }
            .pagePresentationCompat()
        }
        .onAppear {
            let args = ProcessInfo.processInfo.arguments
            if let i = args.firstIndex(of: "-mathxTeaching"),
               i + 1 < args.count {
                teachingDemoID = args[i + 1]
            }
        }
        .adaptiveTabStyleCompat()
        .tint(Theme.violet)
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: tab)
        // 外接键盘 ⌘1–⌘5 切 Tab（iPad 键盘快捷键，隐藏按钮承载）
        .background {
            Group {
                Button("") { tab = 0 }
                    .keyboardShortcut("1", modifiers: .command)
                Button("") { tab = 1 }
                    .keyboardShortcut("2", modifiers: .command)
                Button("") { tab = 2 }
                    .keyboardShortcut("3", modifiers: .command)
                Button("") { tab = 3 }
                    .keyboardShortcut("4", modifiers: .command)
                Button("") { tab = 4 }
                    .keyboardShortcut("5", modifiers: .command)
            }
            .opacity(0)
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
        }
    }
}
