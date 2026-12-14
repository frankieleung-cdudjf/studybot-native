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
    var comps: [SceneComponent] = []
    var slot = 0
    let others = max(names.count - 1, 1)
    for (i, name) in names.enumerated() {
        if i == mainIdx {
            comps.append(SceneComponent(id: i, name: name, kind: kinds[i],
                                        pos: Vec3(x: -0.55, y: -1.45, z: 0.15), scale: 1.25, isMain: true))
        } else {
            // 其余仪器沿实验台弧线排布（后排略高、错开深度，避免遮挡主反应器）
            let t = others <= 1 ? 0.5 : Double(slot) / Double(others - 1)
            let x = -3.1 + t * 6.4
            let back = slot % 2 == 0
            let z = back ? -1.15 : 0.95
            let y = -1.45 + (back ? 0.12 : 0)
            // 主反应器附近留空
            let adjX = abs(x + 0.55) < 1.15 ? x + (x < -0.55 ? -1.15 : 1.15) : x
            comps.append(SceneComponent(id: i, name: name, kind: kinds[i],
                                        pos: Vec3(x: adjX, y: y, z: z), scale: 0.82, isMain: false))
            slot += 1
        }
    }
    return comps
}

// MARK: 单个实验 3D 页（步骤动画 + 参数 + 实时读数）

struct Experiment3DView: View {
    var item: Experiment
    @Environment(\.scenePhase) private var scenePhase
    @State private var resetToken = 0
    @State private var isActive = false
    @State private var step = 0
    @State private var playing = false
    @State private var progress = 0.15
    @State private var showLabels = true
    @State private var autoRotate = false
    @State private var param: Double = 0
    @State private var amount = 15.0
    @State private var speed = 1.0

    private var config: ExperimentSceneConfig {
        Experiment3DCatalog.configs[item.id] ?? ExperimentSceneConfig(
            template: "testTube", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9,
            particleLabel: "反应粒子", paramName: "温度", paramUnit: "℃",
            paramMin: 20, paramMax: 100, paramDefault: 40)
    }
    private var steps: [String] { item.steps.isEmpty ? ["观察装置", "进行反应", "记录现象"] : item.steps }
    private var activeIndex: Int {
        let n = max(item.apparatus.count, 1)
        return min(n - 1, step * n / max(steps.count, 1))
    }
    private var relativeRate: Double {
        let tempFactor = config.paramUnit == "℃" ? pow(2.0, (param - 25) / 10) : 1 + param
        return tempFactor * (0.5 + amount / 20)
    }
    private var templateReadout: (String, String) {
        switch config.template {
        case "titration":
            let ph = param < 20 ? 1.5 + param / 20 * 4 : (param < 21 ? 7.0 : 9 + (param - 21) / 19 * 3.5)
            return ("溶液 pH（估算）", String(format: "%.2f", ph))
        case "galvanic": return ("电动势 E（估算）", String(format: "%.2f V", 0.76 + 0.35 * progress))
        case "electrolysis": return ("析出量（相对）", String(format: "%.2f g", param * progress * amount / 10))
        case "gasPrep": return ("收集气体（估算）", String(format: "%.0f mL", 280 * progress * (0.5 + amount / 30)))
        case "equilibrium": return ("平衡移动", progress < 0.4 ? "正向进行中" : (progress < 0.85 ? "接近平衡" : "已达新平衡"))
        case "rate": return ("相对速率", String(format: "%.1f×", relativeRate))
        case "calorimetry": return ("温度变化 ΔT", String(format: "%.1f ℃", progress * amount * 0.42))
        case "flame": return ("焰色", item.phenomena.isEmpty ? "观察火焰颜色" : "见现象说明")
        default: return ("反应进度", "\(Int(progress * 100))%")
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                ZStack(alignment: .topLeading) {
                    ExperimentScene3DView(item: item, config: config,
                                          progress: progress, activeIndex: activeIndex,
                                          showLabels: showLabels, autoRotate: autoRotate,
                                          amount: amount, paramValue: param,
                                          resetToken: resetToken,
                                          isActive: isActive && scenePhase == .active)
                        .frame(height: 400)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.name).font(.headline).foregroundStyle(.white)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("\(item.category) · 真 3D 装置（\(item.apparatus.count) 件仪器/药品逐件建模）· 拖动旋转 · 双指缩放")
                            .font(.caption.weight(.semibold)).foregroundStyle(Theme.mint)
                    }.padding(14).allowsHitTesting(false)
                    VStack {
                        Spacer()
                        HStack {
                            Label(config.particleLabel, systemImage: "atom")
                                .font(.caption2.weight(.bold)).foregroundStyle(.white.opacity(0.9))
                            Spacer()
                            Text("步骤 \(step + 1)/\(steps.count)")
                                .font(.caption2.weight(.bold)).foregroundStyle(Theme.amber)
                        }.padding(12).allowsHitTesting(false)
                    }
                }
                .background(LinearGradient(colors: [Color(red: 0.01, green: 0.09, blue: 0.12),
                                                    Color(red: 0.02, green: 0.20, blue: 0.22)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Theme.teal.opacity(0.35), lineWidth: 1))

                // 步骤引导
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("步骤引导", systemImage: "list.number")
                            .font(.headline).foregroundStyle(Theme.teal)
                        Spacer()
                        Button {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { playing.toggle() }
                        } label: {
                            Label(playing ? "暂停动画" : "播放步骤动画",
                                  systemImage: playing ? "pause.fill" : "play.fill")
                                .font(.caption.weight(.bold)).foregroundStyle(.white)
                                .padding(.horizontal, 14).frame(minHeight: 44)
                                .background(Theme.heroGradient, in: Capsule())
                        }.buttonStyle(PressableStyle(scale: 0.93))
                    }
                    Text("\(step + 1). \(steps[min(step, steps.count - 1)])")
                        .font(.body.weight(.semibold)).lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                        .transition(.opacity)
                    HStack(spacing: 10) {
                        stepButton("上一步", "chevron.left") {
                            step = max(0, step - 1); syncProgress()
                        }
                        Slider(value: Binding(get: { Double(step) },
                                              set: { step = Int($0.rounded()); syncProgress() }),
                               in: 0...Double(max(steps.count - 1, 1)), step: 1).tint(Theme.teal)
                        stepButton("下一步", "chevron.right") {
                            step = min(steps.count - 1, step + 1); syncProgress()
                        }
                    }
                    ProgressView(value: progress).tint(Theme.teal)
                }.chemCard()

                // 参数与读数
                VStack(alignment: .leading, spacing: 12) {
                    Label("参数调节 · 实时读数", systemImage: "slider.horizontal.3")
                        .font(.headline).foregroundStyle(Theme.teal)
                    sliderRow(config.paramName, value: $param,
                              range: config.paramMin...config.paramMax,
                              text: String(format: "%.1f %@", param, config.paramUnit))
                    sliderRow("试剂用量 / 浓度", value: $amount, range: 1...30,
                              text: String(format: "%.0f mL·相对", amount))
                    sliderRow("动画速度", value: $speed, range: 0.3...2.5,
                              text: String(format: "%.1f×", speed))
                    HStack(spacing: 10) {
                        readoutChip(templateReadout.0, templateReadout.1)
                        readoutChip("相对速率", String(format: "%.1f×", relativeRate))
                        readoutChip("反应进度", "\(Int(progress * 100))%")
                    }
                    HStack(spacing: 10) {
                        toggleChip("仪器标注", $showLabels)
                        toggleChip("自动旋转", $autoRotate)
                        Button {
                            resetToken += 1
                        } label: {
                            Text("复位视角").font(.caption.weight(.bold))
                                .padding(.horizontal, 12).frame(minHeight: 44)
                                .background(Theme.card, in: Capsule())
                                .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: 1))
                        }.buttonStyle(PressableStyle(scale: 0.92))
                    }
                }.chemCard()

                DetailSection(title: "实验现象（粒子/颜色标注对应）", icon: "eye", text: item.phenomena)
                DetailSection(title: "实验原理", icon: "lightbulb", text: item.principle)
                BulletSection(title: "高考考点", icon: "target", items: item.examPoints)
                DetailSection(title: "安全提示", icon: "shield.lefthalf.filled", text: item.safety)
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: step)
        }
        .pageBackground()
        .navigationTitle("3D 虚拟实验")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if param == 0 { param = config.paramDefault }
            isActive = true
        }
        .onDisappear { isActive = false }
        .task(id: playing) {
            guard playing else { return }
            while playing && !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 90_000_000)
                progress += 0.012 * speed
                if progress >= 1 {
                    progress = 1
                    if step < steps.count - 1 {
                        step += 1
                        progress = Double(step) / Double(max(steps.count, 1))
                    } else { playing = false }
                }
            }
        }
    }

    private func syncProgress() {
        progress = steps.count <= 1 ? 0.6 : 0.12 + 0.83 * Double(step) / Double(steps.count - 1)
    }
    private func stepButton(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { action() }
        } label: {
            Label(title, systemImage: icon).font(.caption.weight(.bold))
                .padding(.horizontal, 10).frame(minHeight: 44)
                .background(Theme.teal.opacity(0.14), in: Capsule())
        }.buttonStyle(PressableStyle(scale: 0.92))
    }
    private func sliderRow(_ title: String, value: Binding<Double>,
                           range: ClosedRange<Double>, text: String) -> some View {
        HStack(spacing: 10) {
            Text(title).font(.subheadline.weight(.semibold)).frame(width: 108, alignment: .leading)
            Slider(value: value, in: range).tint(Theme.teal)
            Text(text).font(.caption.monospacedDigit().weight(.bold))
                .frame(width: 86, alignment: .trailing)
        }
    }
    private func readoutChip(_ k: String, _ v: String) -> some View {
        VStack(spacing: 3) {
            Text(v).font(.subheadline.bold()).foregroundStyle(Theme.teal).lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(k).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 10)
        .background(Theme.teal.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
    private func toggleChip(_ title: String, _ binding: Binding<Bool>) -> some View {
        Button {
            withAnimation(.spring(response: 0.38, dampingFraction: 0.7)) { binding.wrappedValue.toggle() }
        } label: {
            Text(title).font(.caption.weight(.bold))
                .foregroundStyle(binding.wrappedValue ? Color.white : Color.primary)
                .padding(.horizontal, 12).frame(minHeight: 44)
                .background(binding.wrappedValue ? AnyShapeStyle(Theme.heroGradient) : AnyShapeStyle(Theme.card),
                            in: Capsule())
                .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: 1))
        }.buttonStyle(PressableStyle(scale: 0.92))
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