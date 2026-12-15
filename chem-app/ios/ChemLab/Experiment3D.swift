import SwiftUI

// MARK: - 全部实验真 3D 装置（SceneKit / PBR）
// 111 条实验逐条配置（Experiment3DCatalog）+ 按 chem-data.json 的 apparatus 逐件建模：
// 渲染层见 True3DEngine / Apparatus3D / SceneControllers3D（双壁玻璃、液体弯月面、
// 刻度环、活塞夹持、火焰与现象粒子、步骤高亮、自由视角）。本文件保留配置与页面 UI。

struct ExperimentSceneConfig {
    var template: String; var phenomenon: String
    var colorStart: UInt32; var colorEnd: UInt32
    var particleLabel: String
    var paramName: String; var paramUnit: String
    var paramMin: Double; var paramMax: Double; var paramDefault: Double
}

enum ApparatusKind: String {
    case beaker, testTube, conical, roundFlask, distillFlask, volumetric, burette
    case funnel, sepFunnel, gasJar, bottle, condenser, lamp, stand, balance
    case crucible, dish, thermometer, meter, dropper, cell, electrode, power
    case tube, waterBath, mortar, card, modelBalls, tool, solidPile, wire
}

func apparatusKind(_ name: String) -> ApparatusKind {
    let n = name
    if n.contains("滴定管") { return .burette }
    if n.contains("容量瓶") { return .volumetric }
    if n.contains("蒸馏烧瓶") || n.contains("蒸馏装置") { return .distillFlask }
    if n.contains("圆底烧瓶") || n.contains("烧瓶") { return .roundFlask }
    if n.contains("锥形瓶") { return .conical }
    if n.contains("冷凝管") { return .condenser }
    if n.contains("分液漏斗") { return .sepFunnel }
    if n.contains("漏斗") { return .funnel }
    if n.contains("集气瓶") || n.contains("干燥器") { return .gasJar }
    if n.contains("试管") || n.contains("U形管") || n.contains("燃烧管") || n.contains("吸收管") || n.contains("量气管") { return .testTube }
    if n.contains("烧杯") || n.contains("水槽") || n.contains("层析缸") { return .beaker }
    if n.contains("酒精灯") || n.contains("喷灯") || n.contains("光源") || n.contains("激光") { return .lamp }
    if n.contains("铁架台") { return .stand }
    if n.contains("天平") || n.contains("秒表") || n.contains("计算器") { return .balance }
    if n.contains("坩埚") { return .crucible }
    if n.contains("蒸发皿") { return .dish }
    if n.contains("温度计") || n.contains("密度计") { return .thermometer }
    if n.contains("pH计") || n.contains("电流表") || n.contains("电压表") || n.contains("量热计") || n.contains("电解器") || n.contains("演示器") || n.contains("蓄电池") || n.contains("发生器") || n.contains("搅拌器") { return .meter }
    if n.contains("滴管") || n.contains("移液管") || n.contains("量筒") || n.contains("毛细管") || n.contains("注射器") { return .dropper }
    if n.contains("电解槽") || n.contains("平衡球") || n.contains("平衡体系") { return .cell }
    if n.contains("电极") || n.contains("锌片") || n.contains("铜片") || n.contains("铁片") || n.contains("铜板") || n.contains("粗铜") || n.contains("铂丝") || n.contains("铁丝") || n.contains("铜丝") || n.contains("镁条") || n.contains("铁钉") { return .electrode }
    if n.contains("电源") || n.contains("充电器") || n.contains("风扇") { return .power }
    if n.contains("导管") || n.contains("导线") || n.contains("盐桥") { return .tube }
    if n.contains("水浴") || n.contains("热水") || n.contains("冰水") { return .waterBath }
    if n.contains("研钵") { return .mortar }
    if n.contains("资料") || n.contains("图表") || n.contains("流程图") || n.contains("数据") || n.contains("卡片") || n.contains("纸笔") || n.contains("谱图") || n.contains("比色卡") || n.contains("试纸") || n.contains("滤纸") || n.contains("纱布") || n.contains("棉花") { return .card }
    if n.contains("模型") || n.contains("球棍") || n.contains("气球") || n.contains("晶胞") { return .modelBalls }
    if n.contains("镊子") || n.contains("小刀") || n.contains("玻璃棒") || n.contains("搅拌棒") || n.contains("坩埚钳") || n.contains("砂纸") || n.contains("铅笔") || n.contains("木条") || n.contains("泥三角") || n.contains("沸石") || n.contains("碎瓷片") || n.contains("干燥剂") || n.contains("布条") || n.contains("钴玻璃") { return .tool }
    if n.contains("粉") || n.contains("固体") || n.contains("晶体") || n.contains("颗粒") || n.contains("锌粒") || n.contains("大理石") || n.contains("电石") || n.contains("海带") || n.contains("沙") || n.contains("样品") || n.contains("铝片") || n.contains("铜片") || n.contains("催化剂") || n.contains("沉淀") { return .solidPile }
    return .bottle
}

struct SceneComponent: Identifiable {
    var id: Int; var name: String; var kind: ApparatusKind; var pos: Vec3; var scale: Double
    var isMain: Bool
}

func buildSceneComponents(_ item: Experiment) -> [SceneComponent] {
    let names = item.apparatus.isEmpty ? ["烧杯", "试管", "酒精灯"] : item.apparatus
    let kinds = names.map(apparatusKind)
    let vesselKinds: [ApparatusKind] = [.beaker, .conical, .roundFlask, .distillFlask, .cell, .testTube, .gasJar, .volumetric]
    let mainIdx = kinds.firstIndex(where: { vesselKinds.contains($0) }) ?? 0
    // 电化学组装式布局（对标参考：装置居中、电极插进溶液、仪表在后上方、导线相连，
    // 其余试剂退到侧后方，不再沿台面散布）
    let isElectro = kinds.contains(.electrode)
        && (kinds.contains(.meter) || kinds.contains(.power) || kinds.contains(.cell))
    var comps: [SceneComponent] = []
    if isElectro {
        var electrodeSlot = 0, sideSlot = 0
        for (i, name) in names.enumerated() {
            switch kinds[i] {
            case _ where i == mainIdx:
                comps.append(.init(id: i, name: name, kind: kinds[i],
                                   pos: Vec3(x: 0, y: -1.45, z: 0.25), scale: 1.55, isMain: true))
            case .electrode:
                let x = electrodeSlot == 0 ? -0.58 : 0.58
                comps.append(.init(id: i, name: name, kind: kinds[i],
                                   pos: Vec3(x: x, y: -1.30, z: 0.25), scale: 1.02, isMain: false))
                electrodeSlot += 1
            case .meter, .power:
                comps.append(.init(id: i, name: name, kind: kinds[i],
                                   pos: Vec3(x: 0, y: -0.15, z: -1.55), scale: 1.05, isMain: false))
            case .tube, .wire:
                comps.append(.init(id: i, name: name, kind: kinds[i],
                                   pos: Vec3(x: 0, y: -1.45, z: -2.2), scale: 0.01, isMain: false))
            default:
                let x = sideSlot % 2 == 0 ? -2.55 : 2.55
                comps.append(.init(id: i, name: name, kind: kinds[i],
                                   pos: Vec3(x: x, y: -1.45, z: -0.75 - Double(sideSlot / 2) * 0.7),
                                   scale: 0.78, isMain: false))
                sideSlot += 1
            }
        }
        return comps
    }
    var slot = 0
    let others = max(names.count - 1, 1)
    for (i, name) in names.enumerated() {
        if i == mainIdx {
            comps.append(SceneComponent(id: i, name: name, kind: kinds[i],
                                        pos: Vec3(x: -0.35, y: -1.45, z: 0.2), scale: 1.42, isMain: true))
        } else {
            let t = others <= 1 ? 0.5 : Double(slot) / Double(others - 1)
            let x = -2.7 + t * 5.6
            let back = slot % 2 == 0
            let adjX = abs(x + 0.35) < 1.25 ? x + (x < -0.35 ? -1.25 : 1.25) : x
            comps.append(SceneComponent(id: i, name: name, kind: kinds[i],
                                        pos: Vec3(x: adjX, y: -1.45, z: back ? -1.05 : 0.85),
                                        scale: 0.76, isMain: false))
            slot += 1
        }
    }
    return comps
}

// MARK: 单个实验 3D 页（步骤动画 + 参数 + 实时读数）

struct Experiment3DView: View {
    var item: Experiment
    /// 反应 3D 场景等合成实验的配置覆盖（nil 时用 111 实验目录配置）
    var configOverride: ExperimentSceneConfig? = nil
    @EnvironmentObject private var store: DataStore
    @Environment(\.scenePhase) private var scenePhase
    @State private var resetToken = 0
    @State private var isActive = false
    @State private var step = 0
    @State private var playing = false
    @State private var progress = 0.06
    @State private var showLabels = true
    @State private var autoRotate = false
    @State private var param: Double = 0
    @State private var amount = 15.0
    @State private var speed = 1.0
    @State private var fullscreen = false
    @State private var labMode: LabViewMode = .macro
    @State private var electroReversed = false
    @State private var wireConnected = true
    @State private var fastForward = false

    private var config: ExperimentSceneConfig {
        configOverride ?? Experiment3DCatalog.configs[item.id] ?? ExperimentSceneConfig(
            template: "testTube", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9,
            particleLabel: "反应粒子", paramName: "温度", paramUnit: "℃",
            paramMin: 20, paramMax: 100, paramDefault: 40)
    }
    private var steps: [String] { item.steps.isEmpty ? ["观察装置", "进行反应", "记录现象"] : item.steps }
    private var activeIndex: Int {
        let n = max(item.apparatus.count, 1)
        return min(n - 1, step * n / max(steps.count, 1))
    }
    private var activeApparatus: String {
        item.apparatus.indices.contains(activeIndex) ? item.apparatus[activeIndex] : "主反应器"
    }
    /// 主参数是否已是「用量/浓度」类——是则第二滑杆改控制反应进程，杜绝同名重复
    private var paramIsAmountLike: Bool {
        ["用量", "浓度", "体积", "质量", "滴加"].contains { config.paramName.contains($0) }
    }
    private var paramNorm: Double {
        let span = max(config.paramMax - config.paramMin, 0.0001)
        return min(max((param - config.paramMin) / span, 0), 1)
    }
    private var relativeRate: Double {
        let tempFactor = config.paramUnit == "℃"
            ? pow(2.0, (param - 25) / 10)
            : 0.55 + 1.15 * paramNorm
        return tempFactor * (0.55 + amount / 30)
    }
    private var templateReadout: (String, String) {
        switch config.template {
        case "titration":
            let ph = param < 20 ? 1.5 + param / 20 * 4 : (param < 21 ? 7.0 : 9 + (param - 21) / 19 * 3.5)
            return ("溶液 pH（估算）", String(format: "%.2f", ph))
        case "galvanic":
            return ("电动势 E（估算）", String(format: "%.2f V", 0.76 + 0.35 * progress * (0.7 + 0.3 * paramNorm)))
        case "electrolysis":
            return ("析出量（相对）", String(format: "%.2f g", param * progress * amount / 100))
        case "gasPrep":
            return ("收集气体（估算）", String(format: "%.0f mL", 280 * progress * (0.5 + amount / 30)))
        case "equilibrium":
            return ("平衡状态", progress < 0.4 ? "正向进行中" : (progress < 0.85 ? "接近平衡" : "已达新平衡"))
        case "rate":
            return ("相对速率", String(format: "%.1f×", relativeRate))
        case "calorimetry":
            return ("温度变化 ΔT", String(format: "%.1f ℃", progress * amount * 0.42))
        case "flame":
            return ("焰色观察", "见现象说明")
        default:
            return ("现象强度", "\(Int(min(progress * (0.6 + 0.4 * paramNorm), 1) * 100))%")
        }
    }
    /// 读数去重：同名只出现一次（ReadoutGrid 内部再兜底去重）
    private var readouts: [(String, String)] {
        [templateReadout,
         ("相对速率", String(format: "%.1f×", relativeRate)),
         ("反应进度", "\(Int(progress * 100))%"),
         ("当前仪器", activeApparatus)]
    }
    private var equations: ExperimentEquations {
        ExperimentEquationResolver.resolve(item, store: store)
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                sceneCard
                if DiyLabStore.isElectro(item, config: config) {
                    ElectroControlsView(item: item, config: config,
                                        reversed: $electroReversed,
                                        wireConnected: $wireConnected)
                }
                RevealCardsView(reveals: DiyLabStore.resolvedReveal(
                    for: item, config: config))
                // 3D 下方全过程详情解析区：模型内仅仪器简标，仪器作用/
                // 操作/现象/产物/方程式与考场视角 examAngles 在下方分步卡
                // （实验 3D 与反应 3D 场景共用，与 3D 当前步同步、点卡跳步）
                processAnalysisSection
                // 图示下方：完整方程式 + 离子方程式 + 现象对应
                EquationListSection(title: "反应方程式", items: equations.chemical,
                                    emptyNote: equations.physicalNote)
                EquationListSection(title: "离子 / 电极方程式", icon: "plusminus.circle",
                                    items: equations.ionic)
                stepsCard
                parameterCard
                DetailSection(title: "实验现象（与方程式对应）", icon: "eye", text: item.phenomena)
                DetailSection(title: "实验原理", icon: "lightbulb", text: item.principle)
                BulletSection(title: "高考考点", icon: "target", items: item.examPoints)
                DetailSection(title: "安全提示", icon: "shield.lefthalf.filled", text: item.safety)
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: step)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("3D 虚拟实验")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if param == 0 { param = config.paramDefault }
            isActive = true
        }
        .onDisappear { isActive = false }
        .fullScreenCover(isPresented: $fullscreen) { fullscreenView }
        .task(id: playing) {
            // 一条龙连续时间轴：60fps 按真实 dt 推进，progress 全程单调连续，
            // 步骤由进度派生，液体/粒子/产物随之丝滑演化，绝不跳步回退。
            guard playing else { return }
            var last = Date()
            while playing && !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 16_666_667)
                let now = Date()
                let dt = min(now.timeIntervalSince(last), 0.05)
                last = now
                guard playing else { break }
                let duration = Double(max(steps.count, 1)) * 3.2
                    / (fastForward ? 4 : 1)
                progress = min(progress + dt * speed / duration, 1)
                step = min(steps.count - 1,
                           Int(progress * Double(max(steps.count, 1))))
                if progress >= 1 { playing = false }
            }
        }
    }

    private var processAnalysisSection: some View {
        let analysis = ProcessAnalysisFactory.forExperiment(
            item, equations: equations)
        return ProcessAnalysisSection(
            steps: analysis.steps, examAngles: analysis.angles,
            currentStep: step,
            onSelectStep: { index in
                playing = false
                withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
                    step = index
                    syncProgress()
                }
            })
    }

    private var sceneCard: some View {
        DiyStageCard(
            item: item, config: config,
            micro: DiyLabStore.resolvedMicro(
                for: item, config: config,
                equation: equations.ionic.first?.equation
                    ?? equations.chemical.first?.equation ?? ""),
            mode: $labMode, progress: progress, activeIndex: activeIndex,
            showLabels: showLabels, autoRotate: autoRotate,
            amount: amount, paramValue: param,
            resetToken: resetToken,
            isActive: isActive && scenePhase == .active && !fullscreen,
            electroReversed: electroReversed, wireConnected: wireConnected,
            microSpeed: speed * (fastForward ? 3.2 : 1),
            stepText: "步骤 \(step + 1)/\(steps.count) · \(activeApparatus)")
    }

    private var stepsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("步骤引导（与 3D 高亮同步）", systemImage: "list.number")
                    .font(.headline).foregroundStyle(Theme.teal)
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        if !playing, progress >= 1 {
                            step = 0; progress = 0
                        }
                        playing.toggle()
                    }
                } label: {
                    Label(playing ? "暂停" : "播放动画",
                          systemImage: playing ? "pause.fill" : "play.fill")
                        .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                        .padding(.horizontal, 16).frame(minHeight: 48)
                        .background(Theme.heroGradient, in: Capsule())
                }.buttonStyle(PressableStyle(scale: 0.93))
            }
            ForEach(Array(steps.enumerated()), id: \.offset) { i, text in
                Button {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
                        step = i; syncProgress()
                    }
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Text("\(i + 1)").font(.subheadline.bold()).foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                            .background(i == step ? AnyShapeStyle(Theme.heroGradient)
                                        : AnyShapeStyle(Color.secondary.opacity(0.45)), in: Circle())
                            .scaleEffect(i == step ? 1.12 : 1)
                        Text(text)
                            .font(.body.weight(i == step ? .semibold : .regular))
                            .foregroundStyle(.primary).lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(10)
                    .frame(minHeight: 52)
                    .background(i == step ? Theme.teal.opacity(0.13) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(i == step ? Theme.teal.opacity(0.45) : Color.clear, lineWidth: 1))
                    .contentShape(Rectangle())
                }.buttonStyle(PressableStyle(scale: 0.98))
            }
            HStack(spacing: 10) {
                ControlChip(title: "上一步", icon: "chevron.left") {
                    step = max(0, step - 1); syncProgress()
                }
                ControlChip(title: "下一步", icon: "chevron.right") {
                    step = min(steps.count - 1, step + 1); syncProgress()
                }
            }
            ProgressView(value: progress).tint(Theme.teal)
                .accessibilityLabel("反应进度 \(Int(progress * 100))%")
        }.chemCard()
    }

    private var parameterCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("参数调节 · 实时读数", systemImage: "slider.horizontal.3")
                .font(.headline).foregroundStyle(Theme.teal)
            ParamSliderRow(title: config.paramName, value: $param,
                           range: config.paramMin...config.paramMax,
                           valueText: String(format: "%.1f %@", param, config.paramUnit))
            if paramIsAmountLike {
                // 主参数已是试剂用量/浓度：第二滑杆控制反应进程，不再同名重复
                ParamSliderRow(title: "反应进程", value: progressBinding,
                               range: 0...100,
                               valueText: "\(Int(progress * 100))%")
            } else {
                ParamSliderRow(title: "试剂用量", value: $amount, range: 1...30,
                               valueText: String(format: "%.0f mL", amount))
            }
            ParamSliderRow(title: "动画速度", value: $speed, range: 0.3...2.5,
                           valueText: String(format: "%.1f×", speed))
            ReadoutGrid(items: readouts)
            ControlChipGrid {
                ControlChip(title: "仪器标注", icon: "textformat", isOn: showLabels) {
                    showLabels.toggle()
                }
                ControlChip(title: "自动旋转", icon: "arrow.triangle.2.circlepath",
                            isOn: autoRotate) { autoRotate.toggle() }
                ControlChip(title: "复位视角", icon: "scope") { resetToken += 1 }
                ControlChip(title: "全屏横屏", icon: "arrow.up.left.and.arrow.down.right") {
                    fullscreen = true
                }
                ControlChip(title: "快进", icon: "forward.fill",
                            isOn: fastForward) {
                    fastForward.toggle()
                    if fastForward { playing = true }
                }
                ControlChip(title: "换一杯新的", icon: "arrow.counterclockwise") {
                    step = 0
                    progress = 0.04
                    resetToken += 1
                    playing = true
                }
            }
        }.chemCard()
    }

    private var progressBinding: Binding<Double> {
        Binding(get: { progress * 100 },
                set: { progress = min(max($0 / 100, 0), 1) })
    }

    private var fullscreenView: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            Group {
                if labMode == .macro {
                    ExperimentScene3DView(
                        item: item, config: config, progress: progress,
                        activeIndex: activeIndex, showLabels: showLabels,
                        autoRotate: autoRotate, amount: amount,
                        paramValue: param, resetToken: resetToken,
                        isActive: scenePhase == .active,
                        electroReversed: electroReversed,
                        wireConnected: wireConnected)
                } else {
                    MicroScene3DView(
                        micro: DiyLabStore.resolvedMicro(
                            for: item, config: config,
                            equation: equations.ionic.first?.equation
                                ?? equations.chemical.first?.equation ?? ""),
                        isElectro: DiyLabStore.isElectro(item, config: config),
                        electroReversed: electroReversed,
                        wireConnected: wireConnected,
                        speed: speed * (fastForward ? 3.2 : 1),
                        resetToken: resetToken,
                        isActive: scenePhase == .active)
                }
            }
            .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name).font(.headline).foregroundStyle(.white)
                Text("步骤 \(step + 1)/\(steps.count)：\(steps[min(step, steps.count - 1)])")
                    .font(.subheadline).foregroundStyle(Theme.mint)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .background(.black.opacity(0.45),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .allowsHitTesting(false)
            Button {
                fullscreen = false
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title).foregroundStyle(.white)
                    .frame(width: 52, height: 52).contentShape(Circle())
            }
            .accessibilityLabel("退出全屏")
            .padding()
        }
        .onAppear { Orientation.request(.landscape) }
        .onDisappear { Orientation.request(.portrait) }
    }

    private func syncProgress() {
        // 跳步落到该步片段中段，播放时从此处连续往下演（一条龙不回退）
        progress = (Double(step) + 0.35) / Double(max(steps.count, 1))
    }
}

// MARK: 全部实验 3D 入口（覆盖计数）

struct Experiment3DHubView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query = ""
    @State private var category = "全部"
    private var categories: [String] {
        DataStore.categories(of: store.data.experiments,
                             preferred: ["物质制备与提纯", "性质探究", "检验鉴别", "定量测定", "反应原理", "电化学", "有机实验"],
                             key: { $0.category })
    }
    private var filtered: [Experiment] {
        store.data.experiments.filter {
            (category == "全部" || $0.category == category)
                && DataStore.matches(query, in: [$0.name, $0.category, $0.purpose])
        }
    }
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("课本实验全量 3D 装置").font(.title3.bold()).foregroundStyle(.white)
                    Text("已覆盖 \(Experiment3DCatalog.coveredCount) / \(store.data.experiments.count) 条实验 · 每条按仪器清单逐件建模，自由视角 + 步骤动画 + 现象粒子 + 参数可调")
                        .font(.footnote).foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                CapsuleSearchField(placeholder: "搜实验，如 蒸馏 / 原电池 / 银镜", text: $query)
                ChipRow(options: categories, selection: $category)
                ForEach(Array(filtered.enumerated()), id: \.element.id) { index, item in
                    NavigationLink { Experiment3DView(item: item) } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "cube.transparent.fill")
                                .font(.title3).foregroundStyle(.white)
                                .frame(width: 48, height: 48)
                                .background(Theme.tileGradient(index % 6),
                                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            VStack(alignment: .leading, spacing: 5) {
                                Text(item.name).font(.headline).foregroundStyle(.primary)
                                    .fixedSize(horizontal: false, vertical: true)
                                HStack(spacing: 8) {
                                    TagChip(text: item.category)
                                    TagChip(text: "\(item.apparatus.count) 件仪器", tint: Color.blue)
                                    TagChip(text: "\(item.steps.count) 步动画", tint: Color.orange)
                                }
                            }
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.right").foregroundStyle(.secondary)
                        }
                        .chemCard().contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle())
                    .staggered(index)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("实验 3D 全量")
        .navigationBarTitleDisplayMode(.inline)
    }
}
// 111 条实验逐条 3D 场景配置：模板/现象/颜色/粒子/可调参数（与 chem-data.json 的 apparatus/steps 联动建模）
enum Experiment3DCatalog {
    static let configs: [String: ExperimentSceneConfig] = [
        "exp-0001": ExperimentSceneConfig(template: "separation", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0002": ExperimentSceneConfig(template: "separation", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0003": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0xDC2626, colorEnd: 0xF59E0B, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0004": ExperimentSceneConfig(template: "heating", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0xEAB308, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0005": ExperimentSceneConfig(template: "flame", phenomenon: "flameColor", colorStart: 0x2563EB, colorEnd: 0x9333EA, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0006": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x84CC16, colorEnd: 0x84CC16, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0007": ExperimentSceneConfig(template: "gasPrep", phenomenon: "colorChange", colorStart: 0x84CC16, colorEnd: 0xF59E0B, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0008": ExperimentSceneConfig(template: "testTube", phenomenon: "bubbles", colorStart: 0x84CC16, colorEnd: 0x0EA5E9, particleLabel: "气体分子聚集成气泡", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0009": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x334155, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0010": ExperimentSceneConfig(template: "gasPrep", phenomenon: "precipitate", colorStart: 0x16A34A, colorEnd: 0x16A34A, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0011": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x84CC16, colorEnd: 0xF59E0B, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0012": ExperimentSceneConfig(template: "testTube", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子聚集成气泡", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0013": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0014": ExperimentSceneConfig(template: "heating", phenomenon: "sparks", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0015": ExperimentSceneConfig(template: "heating", phenomenon: "precipitate", colorStart: 0xDC2626, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0016": ExperimentSceneConfig(template: "extraction", phenomenon: "colorChange", colorStart: 0x92400E, colorEnd: 0x9333EA, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0017": ExperimentSceneConfig(template: "distillation", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0018": ExperimentSceneConfig(template: "separation", phenomenon: "crystals", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0019": ExperimentSceneConfig(template: "separation", phenomenon: "crystals", colorStart: 0x14B8A6, colorEnd: 0x2563EB, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0020": ExperimentSceneConfig(template: "calorimetry", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0021": ExperimentSceneConfig(template: "titration", phenomenon: "colorChange", colorStart: 0xDC2626, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "滴加体积", paramUnit: "mL", paramMin: 0, paramMax: 40, paramDefault: 20),
        "exp-0022": ExperimentSceneConfig(template: "rate", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子聚集成气泡", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0023": ExperimentSceneConfig(template: "rate", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0024": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0xF97316, colorEnd: 0xF59E0B, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0025": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0x92400E, colorEnd: 0x0EA5E9, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0026": ExperimentSceneConfig(template: "equilibrium", phenomenon: "precipitate", colorStart: 0xDC2626, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0027": ExperimentSceneConfig(template: "galvanic", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "e⁻ 电子流 · 阳离子/阴离子迁移", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0028": ExperimentSceneConfig(template: "galvanic", phenomenon: "crystals", colorStart: 0x2563EB, colorEnd: 0x0EA5E9, particleLabel: "e⁻ 电子流 · 阳离子/阴离子迁移", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0029": ExperimentSceneConfig(template: "electrolysis", phenomenon: "bubbles", colorStart: 0x92400E, colorEnd: 0x84CC16, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0030": ExperimentSceneConfig(template: "electrolysis", phenomenon: "bubbles", colorStart: 0xDC2626, colorEnd: 0x84CC16, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0031": ExperimentSceneConfig(template: "electrolysis", phenomenon: "colorChange", colorStart: 0x2563EB, colorEnd: 0x0EA5E9, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0032": ExperimentSceneConfig(template: "electrolysis", phenomenon: "crystals", colorStart: 0x2563EB, colorEnd: 0x0EA5E9, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0033": ExperimentSceneConfig(template: "galvanic", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "e⁻ 电子流 · 阳离子/阴离子迁移", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0034": ExperimentSceneConfig(template: "galvanic", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x2563EB, particleLabel: "e⁻ 电子流 · 阳离子/阴离子迁移", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0035": ExperimentSceneConfig(template: "electrolysis", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0036": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0037": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0xDC2626, colorEnd: 0x0EA5E9, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0038": ExperimentSceneConfig(template: "equilibrium", phenomenon: "precipitate", colorStart: 0x92400E, colorEnd: 0xEAB308, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0039": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0xDC2626, colorEnd: 0xDC2626, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0040": ExperimentSceneConfig(template: "heating", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0041": ExperimentSceneConfig(template: "gasPrep", phenomenon: "layers", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0042": ExperimentSceneConfig(template: "gasPrep", phenomenon: "mirror", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0043": ExperimentSceneConfig(template: "heating", phenomenon: "precipitate", colorStart: 0x2563EB, colorEnd: 0x2563EB, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0044": ExperimentSceneConfig(template: "equilibrium", phenomenon: "mirror", colorStart: 0x92400E, colorEnd: 0x92400E, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0045": ExperimentSceneConfig(template: "heating", phenomenon: "precipitate", colorStart: 0x2563EB, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0046": ExperimentSceneConfig(template: "heating", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0xEAB308, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0047": ExperimentSceneConfig(template: "heating", phenomenon: "crystals", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0048": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x92400E, colorEnd: 0xF59E0B, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0049": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0xEAB308, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0050": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x9333EA, colorEnd: 0x9333EA, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0051": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x9333EA, colorEnd: 0x9333EA, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0052": ExperimentSceneConfig(template: "distillation", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0053": ExperimentSceneConfig(template: "equilibrium", phenomenon: "precipitate", colorStart: 0x9333EA, colorEnd: 0x9333EA, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0054": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0xDC2626, colorEnd: 0x9333EA, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0055": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x334155, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0056": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0057": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0xDC2626, colorEnd: 0xF59E0B, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0058": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0059": ExperimentSceneConfig(template: "gasPrep", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0060": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x2563EB, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0061": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0062": ExperimentSceneConfig(template: "gasPrep", phenomenon: "colorChange", colorStart: 0x92400E, colorEnd: 0x9333EA, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0063": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x92400E, colorEnd: 0xDC2626, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0064": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0xDC2626, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0065": ExperimentSceneConfig(template: "gasPrep", phenomenon: "precipitate", colorStart: 0x2563EB, colorEnd: 0x2563EB, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0066": ExperimentSceneConfig(template: "colloid", phenomenon: "beam", colorStart: 0x2563EB, colorEnd: 0x0EA5E9, particleLabel: "胶粒（1~100 nm）散射光线", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0067": ExperimentSceneConfig(template: "electrolysis", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0068": ExperimentSceneConfig(template: "electrolysis", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0069": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0xDC2626, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0070": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0071": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0072": ExperimentSceneConfig(template: "heating", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子聚集成气泡", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0073": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0074": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0x9333EA, colorEnd: 0xEC4899, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0075": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x9333EA, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0076": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x9333EA, colorEnd: 0xDC2626, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0077": ExperimentSceneConfig(template: "testTube", phenomenon: "mirror", colorStart: 0x92400E, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0078": ExperimentSceneConfig(template: "ph", phenomenon: "colorChange", colorStart: 0xF97316, colorEnd: 0xF59E0B, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0079": ExperimentSceneConfig(template: "ph", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0080": ExperimentSceneConfig(template: "titration", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "滴加体积", paramUnit: "mL", paramMin: 0, paramMax: 40, paramDefault: 20),
        "exp-0081": ExperimentSceneConfig(template: "titration", phenomenon: "colorChange", colorStart: 0x9333EA, colorEnd: 0xF59E0B, particleLabel: "反应粒子碰撞与转化", paramName: "滴加体积", paramUnit: "mL", paramMin: 0, paramMax: 40, paramDefault: 20),
        "exp-0082": ExperimentSceneConfig(template: "titration", phenomenon: "colorChange", colorStart: 0x92400E, colorEnd: 0x2563EB, particleLabel: "反应粒子碰撞与转化", paramName: "滴加体积", paramUnit: "mL", paramMin: 0, paramMax: 40, paramDefault: 20),
        "exp-0083": ExperimentSceneConfig(template: "titration", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "滴加体积", paramUnit: "mL", paramMin: 0, paramMax: 40, paramDefault: 20),
        "exp-0084": ExperimentSceneConfig(template: "calorimetry", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0085": ExperimentSceneConfig(template: "calorimetry", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0086": ExperimentSceneConfig(template: "calorimetry", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0087": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0088": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0089": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0090": ExperimentSceneConfig(template: "equilibrium", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0091": ExperimentSceneConfig(template: "model", phenomenon: "crystals", colorStart: 0x2563EB, colorEnd: 0x2563EB, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0092": ExperimentSceneConfig(template: "separation", phenomenon: "crystals", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0093": ExperimentSceneConfig(template: "chromatography", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0xF97316, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0094": ExperimentSceneConfig(template: "distillation", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0095": ExperimentSceneConfig(template: "gasPrep", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0096": ExperimentSceneConfig(template: "extraction", phenomenon: "colorChange", colorStart: 0x92400E, colorEnd: 0x9333EA, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0097": ExperimentSceneConfig(template: "gasPrep", phenomenon: "crystals", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0098": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0099": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0100": ExperimentSceneConfig(template: "electrolysis", phenomenon: "bubbles", colorStart: 0x2563EB, colorEnd: 0x0EA5E9, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0101": ExperimentSceneConfig(template: "galvanic", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "e⁻ 电子流 · 阳离子/阴离子迁移", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0102": ExperimentSceneConfig(template: "electrolysis", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0103": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x334155, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0104": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0105": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0106": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0107": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0108": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0109": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0110": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0111": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x2563EB, colorEnd: 0xF59E0B, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
    ]
    static var coveredCount: Int { configs.count }
}