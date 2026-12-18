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
            #if DEBUG
            // CI 截图路由（仅 Debug 构建）：-chemScreenshotPage <页>
            // -chemScreenshotZ <序数>，直达展厅各模式供 simctl 截图过闸门；
            // Release 包不含此代码，正式行为不受影响。
            if let page = Self.screenshotPage {
                ScreenshotRootView(page: page, z: Self.screenshotZ,
                                   landscape: Self.screenshotLandscape)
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

    private var rootView: some View {
        RootView()
            .environmentObject(store)
            .preferredColorScheme(
                AppearanceMode(rawValue: appearanceRaw)?.colorScheme)
    }

    #if DEBUG
    static var screenshotPage: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-chemScreenshotPage"),
              i + 1 < args.count else { return nil }
        return args[i + 1]
    }

    static var screenshotLandscape: Bool {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-chemScreenshotLandscape"),
              i + 1 < args.count else { return false }
        return args[i + 1] == "1"
    }

    static var screenshotZ: Int {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-chemScreenshotZ"),
              i + 1 < args.count, let z = Int(args[i + 1]) else { return 26 }
        return min(max(z, 1), 118)
    }
    #endif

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

#if DEBUG
/// CI 截图根视图（仅 Debug）：按启动参数直达关键页，见
/// chem-ios.yml 的 screenshots job。展厅页以独立导航栈呈现
/// （无底部 Tab 栏，与真机从周期表 Tab 推入的差别在闸门报告中明说）。
struct ScreenshotRootView: View {
    var page: String
    var z: Int
    var landscape: Bool = false
    @EnvironmentObject private var store: DataStore

    private func compound(_ id: String) -> Compound? {
        store.data.compounds.first { $0.id == id }
    }
    private func experiment(_ id: String) -> Experiment? {
        store.data.experiments.first { $0.id == id }
    }

    var body: some View {
        content
            .onAppear {
                // iPad 截图矩阵横屏组：请求横屏（regular 不强制方向，
                // 正式行为不受影响，仅 Debug 截图路由）；延迟重试，
                // 避开场景未激活时请求被忽略。
                let mask: UIInterfaceOrientationMask =
                    landscape ? .landscape : .portrait
                Orientation.request(mask)
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    Orientation.request(mask)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                    Orientation.request(mask)
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch page {
        // 任务K超级集成关键页：单质专区/新单质详情/例题判分/
        // DIY台面三态/步骤动画演中帧（均独立导航栈，无底部Tab，
        // 与真机推入差别在闸门报告明说）
        case "singles":
            NavigationStack {
                CompoundsView(initialCategory: "单质")
            }
        case "singles-transition":
            NavigationStack {
                CompoundsView(initialCategory: "单质",
                              initialSubgroup: "过渡金属")
            }
        case "single-li":
            NavigationStack {
                if let item = compound("cmp-0343") {
                    SubstanceCenterView(item: item)
                } else { CompoundsView(initialCategory: "单质") }
            }
        case "single-se":
            NavigationStack {
                if let item = compound("cmp-0374") {
                    SubstanceCenterView(item: item)
                } else { CompoundsView(initialCategory: "单质") }
            }
        case "example-judged":
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("物质例题 · 提交判分（铬）")
                            .font(.headline)
                        if let item = compound("cmp-0351"),
                           let q = QuestionStore.shared
                               .forSubstance(item).first {
                            QuestionCardView(
                                question: q,
                                presetSelected:
                                    ((q.answerIndex ?? 0) + 1)
                                    % max(q.options.count, 1),
                                presetRevealed: true)
                        } else {
                            Text("例题数据未载入")
                        }
                    }
                    .padding(16)
                }
                .pageBackground()
                .navigationTitle("例题判分")
                .navigationBarTitleDisplayMode(.inline)
            }
        case "diy-build", "diy-fail", "diy-success":
            NavigationStack {
                if let item = experiment("exp-0027") {
                    DiyBuildView(
                        item: item,
                        screenshotPreset: page == "diy-build"
                            ? "building"
                            : (page == "diy-fail" ? "failed" : "running"))
                } else { RootView() }
            }
        case "step-pour":
            NavigationStack {
                if let item = experiment("exp-0011") {
                    Experiment3DView(item: item, screenshotStep: 0)
                } else { RootView() }
            }
        case "step-ignite":
            NavigationStack {
                if let item = experiment("exp-0004") {
                    Experiment3DView(item: item, screenshotStep: 1)
                } else { RootView() }
            }
        case "step-drop":
            NavigationStack {
                if let item = experiment("exp-0010") {
                    Experiment3DView(item: item, screenshotStep: 1)
                } else { RootView() }
            }
        case "step-filter":
            NavigationStack {
                if let item = experiment("exp-0018") {
                    Experiment3DView(item: item, screenshotStep: 0)
                } else { RootView() }
            }
        case "structure-bond", "structure-electron", "structure-ionic":
            // 物质结构双视角闸门页：苯（离域键）键/共用电子两视角
            // + 氯化钠（离子晶体）共用电子视角，结构卡直达不滚动
            NavigationStack {
                ScrollView {
                    if let item = compound(page == "structure-ionic"
                                           ? "cmp-0102" : "cmp-0170") {
                        SubstanceStructureCard(
                            compound: item, expanded: true,
                            initialPerspective: page == "structure-bond"
                                ? .bonds : .electrons)
                        .padding(16)
                    } else { RootView() }
                }
                .pageBackground()
                .navigationTitle("物质结构")
                .navigationBarTitleDisplayMode(.inline)
            }
        case "gas-o2", "gas-co2":
            // 气体收集容器曝光闸门页（氧气/二氧化碳实验室制取）
            NavigationStack {
                if let item = experiment(page == "gas-o2"
                                         ? "exp-0058" : "exp-0059") {
                    Experiment3DView(item: item, screenshotStep: 1)
                } else { RootView() }
            }
        case "periodic":
            NavigationStack { PeriodicTableView() }
        case "hall-shell":
            NavigationStack { AtomHallView(initialZ: z, initialMode: .shell) }
        case "hall-cloud":
            NavigationStack { AtomHallView(initialZ: z, initialMode: .cloud) }
        case "hall-orbital-s":
            NavigationStack {
                AtomHallView(initialZ: z, initialMode: .orbital,
                             initialShape: .s)
            }
        case "hall-orbital-p":
            NavigationStack {
                AtomHallView(initialZ: z, initialMode: .orbital,
                             initialShape: .p)
            }
        case "hall-orbital-d":
            NavigationStack {
                AtomHallView(initialZ: z, initialMode: .orbital,
                             initialShape: .d)
            }
        case "hall-trend":
            NavigationStack { AtomHallView(initialZ: z, initialMode: .trend) }
        case "hall-skyline":
            NavigationStack {
                AtomHallView(initialZ: z, initialMode: .skyline)
            }
        case "tab-home":
            RootView(initialTab: 0)
        case "tab-compounds":
            RootView(initialTab: 1)
        case "tab-experiments":
            RootView(initialTab: 2)
        case "tab-periodic":
            RootView(initialTab: 3)
        case "tab-favorites":
            RootView(initialTab: 4)
        case "substance":
            NavigationStack {
                if let item = compound("cmp-0170") {
                    SubstanceCenterView(item: item)
                } else { RootView() }
            }
        default:
            RootView()
        }
    }
}
#endif
