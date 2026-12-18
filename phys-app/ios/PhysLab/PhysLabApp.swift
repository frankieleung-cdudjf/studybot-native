import SwiftUI

/// 物境PhysX —— 高中物理独立专项 App：
/// 首页（四大重点专区置顶）/ 实验 / 模型 / 考点 / 我的。
/// 与化境 ChemX 同水准：蓝底调区分，外观跟随系统/浅/深三档。
@main
struct PhysLabApp: App {
    @StateObject private var store = DataStore()
    /// 外观三档：跟随系统（默认）/ 浅色 / 深色，我的页可调并持久化
    @AppStorage(AppearanceMode.storageKey) private var appearanceRaw =
        AppearanceMode.system.rawValue

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            // CI 截图路由（仅 Debug 构建）：-physScreenshotPage <页>
            // 直达关键页供 simctl 截图过闸门；Release 包不含此代码。
            if let page = Self.screenshotPage {
                ScreenshotRootView(page: page)
                    .environmentObject(store)
                    .preferredColorScheme(
                        AppearanceMode(rawValue: appearanceRaw)?.colorScheme)
            } else {
                rootView
            }
            #else
            rootView
            #endif
        }
    }

    private var rootView: some View {
        RootView()
            .environmentObject(store)
            .preferredColorScheme(
                AppearanceMode(rawValue: appearanceRaw)?.colorScheme)
    }

    #if DEBUG
    static var screenshotPage: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-physScreenshotPage"),
              i + 1 < args.count else { return nil }
        return args[i + 1]
    }
    #endif
}

#if DEBUG
/// CI 截图根视图（仅 Debug）：按启动参数直达关键页，见 phys-ios.yml。
/// 详情页以独立导航栈呈现（无底部 Tab 栏，与真机推入的差别在报告中明说）。
struct ScreenshotRootView: View {
    var page: String
    @EnvironmentObject private var store: DataStore

    var body: some View {
        if page == "root" {
            // iPad 闸门：真实五 Tab 根视图（regular 侧边栏/compact 底部 Tab）
            RootView()
        } else {
        NavigationStack {
            content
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
        .tint(Theme.accent)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch page {
        case "home": HomeView()
        case "experiments": ExperimentsView()
        case "experiment-detail":
            if let e = store.data.experiments.first(where: {
                $0.title.contains("单摆")
            }) ?? store.data.experiments.first {
                ExperimentDetailView(experiment: e)
            } else { HomeView() }
        case "experiment-electric":
            if let e = store.data.experiments.first(where: {
                $0.title.contains("电动势")
            }) ?? store.data.experiments.first {
                ExperimentDetailView(experiment: e)
            } else { HomeView() }
        case "models": ModelsView()
        case "model-detail":
            if let m = store.data.models.first(where: {
                $0.sceneKind == "orbit" || $0.title.contains("卫星")
            }) ?? store.data.models.first {
                ModelDetailView(model: m)
            } else { HomeView() }
        case "topics": TopicsView()
        case "checkpoint-detail":
            if let cp = store.data.allCheckpoints.first {
                CheckpointDetailView(checkpoint: cp)
            } else { TopicsView() }
        case "mine": MineView()
        case "diy": PhysDiyView()
        case "step-pendulum", "step-emf", "step-wave":
            // 线C 步骤 3D 演出截图页：不同实验/不同步/不同机位
            let target: (String, Double) = page == "step-pendulum"
                ? ("exp-036", 0.62)
                : (page == "step-emf" ? ("exp-021", 0.30)
                                       : ("exp-043", 0.55))
            if let e = store.data.experiments.first(where: {
                $0.id == target.0
            }) ?? store.data.experiments.first {
                ScrollView {
                    PhysStepStageView(experimentId: e.id, title: e.title,
                                      sceneKind: e.sceneKind,
                                      apparatus: e.apparatus,
                                      textSteps: e.steps,
                                      initialFraction: target.1)
                        .adaptivePage(regularMax: 1180)
                        .padding(.vertical, 16)
                }
                .pageBackground()
                .navigationTitle(e.title)
                .navigationBarTitleDisplayMode(.inline)
            } else { HomeView() }
        case "diy-bench", "diy-bench-ok":
            // 线C DIY 台面截图页：选错后果演出 / 全部选对
            let diyData = PhysDiyStore.load()
            if let exp = diyData.experiments.first(where: {
                $0.id == "circ-acdc-build"
            }) ?? diyData.experiments.first {
                PhysDiyBenchView(
                    experiment: exp,
                    steps: PhysDiyStore.loadSteps()[exp.id] ?? [],
                    presetWrong: page == "diy-bench",
                    presetAllCorrect: page == "diy-bench-ok")
            } else { PhysDiyView() }
        case "examples":
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    PhysExampleSectionView(topic: "复合场")
                    PhysExamAnalysisSectionView(title: "复合场")
                }
                .adaptivePage(regularMax: 1180)
                .padding(.vertical, 16)
            }
            .pageBackground()
            .navigationTitle("例题与考场解析")
        case "search": GlobalSearchView()
        case "formulas": FormulasView()
        case "constants": ConstantsView()
        case "tools": CalculatorToolsView()
        case "zone-electric", "zone-composite", "zone-orbit", "zone-wave":
            if let zone = FocusZones.zone(String(page.dropFirst("zone-".count))) {
                FocusZoneDetailView(zone: zone)
            } else { HomeView() }
        case _ where page.hasPrefix("scene-"):
            // 线B 专属场景截图页：按 sceneKind 直达模型/实验详情
            let kind = String(page.dropFirst("scene-".count))
            if let m = store.data.models.first(where: { $0.sceneKind == kind }) {
                ModelDetailView(model: m)
            } else if let e = store.data.experiments.first(where: {
                $0.sceneKind == kind
            }) {
                ExperimentDetailView(experiment: e)
            } else { HomeView() }
        default: HomeView()
        }
    }
}
#endif
