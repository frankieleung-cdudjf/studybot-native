import SwiftUI

/// 底部五 Tab：首页 / 模型 / 考点 / 题库 / 我的。
/// Tab 栏与导航栏毛玻璃材质（液态玻璃层次），内容区标准材质卡片；
/// navigationDestination 只在每个栈根部注册一次，避免重复注册。
struct RootView: View {
    @State private var tab = 0
    // 线C讲解层截图入口：仅启动参数 -mathxTeaching <模型id> 触发
    // （CI 模拟器截图回读用），正常使用不出现。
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
            .tabItem { Label("题库", systemImage: "pencil.and.list.clipboard") }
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
                }
                .pageBackground()
                .navigationTitle("分步讲解")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
        .onAppear {
            let args = ProcessInfo.processInfo.arguments
            if let i = args.firstIndex(of: "-mathxTeaching"),
               i + 1 < args.count {
                teachingDemoID = args[i + 1]
            }
        }
        .tint(Theme.violet)
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: tab)
    }
}

