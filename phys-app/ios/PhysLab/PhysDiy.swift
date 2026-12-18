import SwiftUI
import SceneKit
import UIKit

// MARK: - 物境 PhysX · DIY 实验台 + 步骤动画
//
// 数据契约：Resources/phys-diy.json（集成线放入；缺失/损坏不崩，内置兜底）
//   {version, app, categories:[{id,name,icon,tagline,diyTitle,diyIntro}],
//    experiments:[{id,categoryId,title,featured,goal,principle,
//      slots:[{id,label,prompt,options:[{id,label,correct,consequence,
//              correctionHint,effect}]}],
//      conditions:[{id,label,unit,min,max,defaultValue,step,
//        readout:{label,unit,formulaType,params:{k,b},formulaText,note}}],
//      microView:{kind,title,description,
//        entities:[{id,label,role,colorHex,trajectory,note}]},
//      reveal:[{q,a}], successText, failHint}]}
// 步骤契约：Resources/phys-steps.json（可选；缺失则不显示步骤播放器）
//   {experiments:[{experimentId,experimentTopic,steps:[{title,action,
//     description,cameraHint,automation,duration,narration}]}]}
// 交互语言（对齐化境）：深蓝台面、器材卡片点选/拖拽吸附、选错真实后果
// 演出（冒烟/短路火花/读数异常/倾斜抖动）+ 纠错提示、调条件滑杆联动
// 读数、宏观台面 ↔ 微观/场视角一键切换、问题点一下才揭晓、步骤动画
// 实验室自动化叙事（夹具/支架/器材自演，无手）、触觉反馈、
// 外观跟随系统/浅色/深色三档（不锁暗色）。

// MARK: - 数据模型（容错解码）

struct PhysDiyCategory: Identifiable, Hashable, Decodable {
    var id: String
    var name: String
    var icon: String
    var tagline: String
    var diyTitle: String
    var diyIntro: String
}

struct PhysDiyOption: Identifiable, Hashable, Decodable {
    var id: String
    var label: String
    var correct: Bool
    var consequence: String
    var correctionHint: String
    var effect: String
}

struct PhysDiySlot: Identifiable, Hashable, Decodable {
    var id: String
    var label: String
    var prompt: String
    var options: [PhysDiyOption]
}

struct PhysDiyReadout: Hashable, Decodable {
    var label: String
    var unit: String
    var formulaType: String
    var params: [String: Double]
    var formulaText: String
    var note: String

    /// 与 phys-diy.json 生成端一致的公式求值（k、b 两参数族）
    func value(at x: Double) -> Double {
        let k = params["k"] ?? 0
        let b = params["b"] ?? 0
        switch formulaType {
        case "linear": return k * x + b
        case "inverse": return x == 0 ? .nan : k / x + b
        case "invSquare": return x == 0 ? .nan : k / (x * x) + b
        case "sqrt": return k * sqrt(max(x, 0)) + b
        case "square": return k * x * x + b
        case "sinDeg": return k * sin(x * .pi / 180) + b
        case "cosDeg": return k * cos(x * .pi / 180) + b
        case "cosHalfDeg": return k * cos(x * .pi / 360) + b
        case "tanDeg": return k * tan(x * .pi / 180) + b
        case "cosSquare":
            let c = cos(x * .pi / 180)
            return k * c * c + b
        case "rational": return (x + b) == 0 ? .nan : k * x / (x + b)
        case "expRise": return b == 0 ? .nan : k * (1 - exp(-x / b))
        case "expDecay": return b == 0 ? .nan : k * exp(-x / b)
        case "resonance":
            // k=固有频率，b=峰宽；峰值归一为 10
            let d = (x - k) / max(b, 0.0001)
            return 10.0 / (1 + d * d)
        default: return k * x + b
        }
    }
}

struct PhysDiyCondition: Identifiable, Hashable, Decodable {
    var id: String
    var label: String
    var unit: String
    var min: Double
    var max: Double
    var defaultValue: Double
    var step: Double
    var readout: PhysDiyReadout
}

struct PhysDiyEntity: Identifiable, Hashable, Decodable {
    var id: String
    var label: String
    var role: String
    var colorHex: String
    var trajectory: String
    var note: String

    var color: Color {
        let hex = colorHex.trimmingCharacters(in: CharacterSet(charactersIn: "# "))
        guard hex.count >= 6, let v = UInt32(hex, radix: 16) else { return .cyan }
        return Color(red: Double((v >> 16) & 0xFF) / 255,
                     green: Double((v >> 8) & 0xFF) / 255,
                     blue: Double(v & 0xFF) / 255)
    }
}

struct PhysDiyMicroView: Hashable, Decodable {
    var kind: String
    var title: String
    var description: String
    var entities: [PhysDiyEntity]
}

struct PhysDiyReveal: Hashable, Decodable {
    var q: String
    var a: String
}

struct PhysDiyExperiment: Identifiable, Hashable, Decodable {
    var id: String
    var categoryId: String
    var title: String
    var featured: Bool
    var goal: String
    var principle: String
    var slots: [PhysDiySlot]
    var conditions: [PhysDiyCondition]
    var microView: PhysDiyMicroView
    var reveal: [PhysDiyReveal]
    var successText: String
    var failHint: String
}

struct PhysDiyData: Decodable {
    var version: Int
    var categories: [PhysDiyCategory]
    var experiments: [PhysDiyExperiment]
}

struct PhysStep: Hashable, Decodable {
    var title: String
    var action: String
    var description: String
    var cameraHint: String
    var automation: String
    var duration: Double
    var narration: String
    /// 焦点器材（线C 3D 演出标签，v2 数据必填，旧数据可缺）
    var focus: String? = nil
}

struct PhysStepExperiment: Decodable {
    var experimentId: String
    var experimentTopic: String
    var steps: [PhysStep]
}

struct PhysStepsData: Decodable {
    var experiments: [PhysStepExperiment]
}

// MARK: - 数据加载（Resources 优先，缺失兜底不崩）

enum PhysDiyStore {
    static func load() -> PhysDiyData {
        if let url = Bundle.main.url(forResource: "phys-diy", withExtension: "json"),
           let raw = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(PhysDiyData.self, from: raw),
           !decoded.experiments.isEmpty {
            return decoded
        }
        return fallback
    }

    static func loadSteps() -> [String: [PhysStep]] {
        guard let url = Bundle.main.url(forResource: "phys-steps", withExtension: "json"),
              let raw = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(PhysStepsData.self, from: raw)
        else { return [:] }
        var map: [String: [PhysStep]] = [:]
        for item in decoded.experiments { map[item.experimentId] = item.steps }
        return map
    }

    /// 内置兜底：JSON 未入包时仍可完整体验一台重点实验
    static var fallback: PhysDiyData {
        let cat = PhysDiyCategory(
            id: "circuit", name: "电学电路", icon: "bolt.circle.fill",
            tagline: "交直流搭建台", diyTitle: "电路搭建 DIY",
            diyIntro: "亲手搭交直流电路，选错短路冒烟、电表打弯。")
        let slot = PhysDiySlot(
            id: "s1", label: "电源选择", prompt: "为「交直流电路搭建台」选择：电源选择",
            options: [
                PhysDiyOption(id: "o1", label: "低压交流电源", correct: true,
                              consequence: "正确：交流电动势正弦变化，安全低压。",
                              correctionHint: "", effect: "success"),
                PhysDiyOption(id: "o2", label: "直接接220V市电", correct: false,
                              consequence: "触电危险且烧器件，台面火花四溅。",
                              correctionHint: "纠错：改选「低压交流电源」——实验一律低压。",
                              effect: "spark"),
                PhysDiyOption(id: "o3", label: "干电池冒充交流", correct: false,
                              consequence: "电流方向恒定，看不到交变波形。",
                              correctionHint: "纠错：改选「低压交流电源」——交流方向周期性变化。",
                              effect: "noMotion")
            ])
        let cond = PhysDiyCondition(
            id: "c1", label: "交流峰值电压Um", unit: "V", min: 0, max: 20,
            defaultValue: 12, step: 1,
            readout: PhysDiyReadout(label: "有效值U", unit: "V",
                                    formulaType: "linear", params: ["k": 0.707, "b": 0],
                                    formulaText: "U=Um/√2", note: "峰值12V有效值约8.5V"))
        let exp = PhysDiyExperiment(
            id: "circ-acdc-build", categoryId: "circuit", title: "交直流电路搭建台",
            featured: true, goal: "同台搭建直流与交流电路，对比电动势与电流方向",
            principle: "直流方向恒定，交流方向周期性变化，有效值等效发热",
            slots: [slot], conditions: [cond],
            microView: PhysDiyMicroView(
                kind: "micro", title: "交直流电子运动对比",
                description: "直流电子单向漂移，交流电子往复振荡。",
                entities: [PhysDiyEntity(id: "e1", label: "交流电子", role: "载流子",
                                         colorHex: "#F59E0B", trajectory: "oscillate",
                                         note: "往复振荡")]),
            reveal: [PhysDiyReveal(q: "有效值的定义是什么？",
                                   a: "与交流发热等效的直流值，U=Um/√2。")],
            successText: "搭建成功：交直流电路搭建台。",
            failHint: "有槽位选错：看后果演出定位错误槽位。")
        return PhysDiyData(version: 1, categories: [cat], experiments: [exp])
    }
}

// MARK: - 外观三档（跟随系统 / 浅色 / 深色，不锁暗）

enum PhysAppearance: String, CaseIterable {
    case system, light, dark
    var title: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }
    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - 触觉

enum PhysHaptics {
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
    static func tap() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    static func snap() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.8)
    }
}

// MARK: - 主入口

struct PhysDiyView: View {
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }
    @AppStorage("phys.appearance.mode") private var appearanceRaw = PhysAppearance.system.rawValue
    @State private var data = PhysDiyStore.load()
    @State private var stepsByExperiment = PhysDiyStore.loadSteps()
    @State private var selectedCategoryId: String? = nil

    private var appearance: PhysAppearance {
        PhysAppearance(rawValue: appearanceRaw) ?? .system
    }
    private var visibleExperiments: [PhysDiyExperiment] {
        guard let cid = selectedCategoryId else { return data.experiments }
        return data.experiments.filter { $0.categoryId == cid }
    }
    private var featured: [PhysDiyExperiment] {
        data.experiments.filter { $0.featured }
    }

    var body: some View {
        // 集成接线：由 App 各 Tab 的导航栈推入，不再自带 NavigationStack
        ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    appearancePicker
                    if selectedCategoryId == nil, !featured.isEmpty {
                        featuredStrip
                    }
                    categoryChips
                    experimentList
                }
                .adaptivePage(regularMax: 1180)
                .padding(.vertical, 16)
            }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("DIY 实验台")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(appearance.scheme)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("物境 PhysX · DIY 实验台")
                .font(.title2.bold())
            Text("选器材、调条件、选错看真实后果；宏观台面与微观/场视角一键切换。重点：电路交直流、复合场、单摆测g、波长测量。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("\(data.categories.count) 大类 · \(data.experiments.count) 实验 · \(data.experiments.reduce(0) { $0 + $1.slots.count }) 槽位 · \(data.experiments.reduce(0) { $0 + $1.slots.reduce(0) { $0 + $1.options.count } }) 选项")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var appearancePicker: some View {
        Picker("外观", selection: $appearanceRaw) {
            ForEach(PhysAppearance.allCases, id: \.rawValue) { item in
                Text(item.title).tag(item.rawValue)
            }
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: isRegular ? 560 : .infinity, minHeight: 44,
               alignment: .leading)
    }

    private var featuredStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("重点实验").font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(featured) { exp in
                        NavigationLink {
                            PhysDiyBenchView(experiment: exp,
                                             steps: stepsByExperiment[exp.id] ?? [])
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Label("重点", systemImage: "star.fill")
                                    .font(.caption.bold())
                                    .foregroundStyle(.orange)
                                Text(exp.title)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.primary)
                                    .multilineTextAlignment(.leading)
                                PhysRichText(exp.goal, fontSize: 12, color: .secondary, maxLines: 2)
                            }
                            .frame(width: isRegular ? 264 : 200,
                                   alignment: .leading)
                            .padding(12)
                            .background(Color(.secondarySystemGroupedBackground),
                                        in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(title: "全部", icon: "square.grid.2x2.fill",
                     selected: selectedCategoryId == nil) {
                    selectedCategoryId = nil
                }
                ForEach(data.categories) { cat in
                    chip(title: cat.name, icon: cat.icon,
                         selected: selectedCategoryId == cat.id) {
                        selectedCategoryId = cat.id
                    }
                }
            }
        }
    }

    private func chip(title: String, icon: String, selected: Bool,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(selected ? .bold : .regular))
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(selected ? Color.accentColor
                                     : Color(.secondarySystemGroupedBackground),
                            in: Capsule())
                .foregroundStyle(selected ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
    }

    private var experimentList: some View {
        LazyVGrid(columns: PhysLayout.columns(regular: isRegular, minimum: 380),
                  spacing: 12) {
            ForEach(visibleExperiments) { exp in
                NavigationLink {
                    PhysDiyBenchView(experiment: exp,
                                     steps: stepsByExperiment[exp.id] ?? [])
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: categoryIcon(exp.categoryId))
                            .font(.title3)
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(benchGradient, in: RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(exp.title)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                if exp.featured {
                                    Text("重点")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.orange.opacity(0.2), in: Capsule())
                                        .foregroundStyle(.orange)
                                }
                            }
                            PhysRichText(exp.goal, fontSize: 12, color: .secondary, maxLines: 2)
                            Text("\(exp.slots.count) 槽位 · \(exp.conditions.count) 条件滑杆 · \(exp.reveal.count) 揭晓问题")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.tertiary)
                    }
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func categoryIcon(_ id: String) -> String {
        data.categories.first { $0.id == id }?.icon ?? "testtube.2"
    }
}

var benchGradient: LinearGradient {
    LinearGradient(colors: [Color(red: 0.05, green: 0.16, blue: 0.38),
                            Color(red: 0.08, green: 0.35, blue: 0.65)],
                   startPoint: .topLeading, endPoint: .bottomTrailing)
}

// MARK: - 单实验 DIY 台面

struct PhysDiyBenchView: View {
    let experiment: PhysDiyExperiment
    let steps: [PhysStep]
    /// 截图路由预设（CI 闸门）：预选一错 / 预选全对看台面演出
    var presetWrong: Bool = false
    var presetAllCorrect: Bool = false

    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }
    /// slotId -> optionId
    @State private var selections: [String: String] = [:]
    /// 最近一次选错的槽位（驱动后果演出）
    @State private var lastWrongSlotId: String? = nil
    @State private var lastWrongEffect: String = ""
    @State private var consequenceTick = 0
    @State private var showHintSlotIds: Set<String> = []
    @State private var conditionValues: [String: Double] = [:]
    @State private var microMode = false
    @State private var revealed: Set<Int> = []

    private var correctCount: Int {
        experiment.slots.filter { slot in
            guard let oid = selections[slot.id] else { return false }
            return slot.options.first { $0.id == oid }?.correct == true
        }.count
    }
    private var allCorrect: Bool {
        correctCount == experiment.slots.count && !experiment.slots.isEmpty
    }

    /// DIY 类别 → 步骤演出 3D 场景
    private var diySceneKind: String {
        switch experiment.categoryId {
        case "measure": return "uniformAccel"
        case "newton": return "incline"
        case "momentum": return "collision"
        case "circuit": return "circuit"
        case "electromagnet": return "compositeField"
        case "optics": return "interference"
        case "thermal": return "gas"
        case "wave": return "wave"
        default: return "circuit"
        }
    }

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                titleBlock
                    .id("diy-top")
                benchScene
                if let slotId = lastWrongSlotId,
                   let slot = experiment.slots.first(where: { $0.id == slotId }),
                   let oid = selections[slotId],
                   let option = slot.options.first(where: { $0.id == oid }),
                   !option.correct {
                    consequenceBanner(slot: slot, option: option)
                }
                if allCorrect { successBanner }
                progressBar
                LazyVGrid(columns: PhysLayout.columns(regular: isRegular,
                                                      minimum: 400),
                          spacing: 12) {
                ForEach(experiment.slots) { slot in
                    slotCard(slot)
                }
                }
                conditionsCard
                microCard
                PhysStepStageView(
                    experimentId: experiment.id,
                    title: experiment.title,
                    sceneKind: diySceneKind,
                    apparatus: experiment.slots.map { $0.label },
                    textSteps: steps.map { $0.title })
                revealCard
            }
            .adaptivePage(regularMax: 1180)
            .padding(.vertical, 16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(experiment.title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            for cond in experiment.conditions where conditionValues[cond.id] == nil {
                conditionValues[cond.id] = cond.defaultValue
            }
            if presetAllCorrect, selections.isEmpty {
                for slot in experiment.slots {
                    if let opt = slot.options.first(where: { $0.correct }) {
                        selections[slot.id] = opt.id
                    }
                }
            } else if presetWrong, selections.isEmpty,
                      let slot = experiment.slots.first,
                      let opt = slot.options.first(where: { !$0.correct }) {
                selections[slot.id] = opt.id
                lastWrongSlotId = slot.id
                lastWrongEffect = opt.effect
                consequenceTick += 1
            }
        }
        .onChange(of: consequenceTick) { _ in
            // 选错立刻滚回台面，后果演出在眼前发生（不藏在屏外）
            withAnimation(.easeInOut(duration: 0.45)) {
                proxy.scrollTo("diy-top", anchor: .top)
            }
        }
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(experiment.title).font(.title3.bold())
                if experiment.featured {
                    Text("重点实验")
                        .font(.caption.bold())
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.orange.opacity(0.2), in: Capsule())
                        .foregroundStyle(.orange)
                }
            }
            PhysRichText(experiment.goal, fontSize: 15, color: .secondary)
            Label(experiment.principle, systemImage: "lightbulb.fill")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // 深蓝台面 SceneKit：槽位器材块 + 选错粒子后果（冒烟/火花）
    private var benchScene: some View {
        VStack(spacing: 8) {
            PhysBenchSceneView(
                slots: experiment.slots.map { slot in
                    if let oid = selections[slot.id],
                       let opt = slot.options.first(where: { $0.id == oid }) {
                        return PhysBenchSlot(
                            label: slot.label, optionLabel: opt.label,
                            state: opt.correct
                                ? .correct : .wrong(opt.effect))
                    }
                    return PhysBenchSlot(label: slot.label,
                                         optionLabel: "", state: .empty)
                },
                microMode: microMode,
                microEntities: experiment.microView.entities.map {
                    ($0.label, $0.colorHex)
                },
                allCorrect: allCorrect,
                consequenceTick: consequenceTick)
                .frame(height: isRegular ? 500 : 300)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            Picker("视角", selection: $microMode) {
                Text("宏观台面").tag(false)
                Text(experiment.microView.kind == "field" ? "场视角" : "微观视角")
                    .tag(true)
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: isRegular ? 560 : .infinity, minHeight: 44,
                   alignment: .leading)
        }
    }

    private var progressBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("搭建进度").font(.subheadline.bold())
                Spacer()
                Text("\(correctCount)/\(experiment.slots.count) 槽位正确")
                    .font(.caption).foregroundStyle(.secondary)
            }
            ProgressView(value: Double(correctCount),
                         total: Double(max(experiment.slots.count, 1)))
                .tint(allCorrect ? .green : .accentColor)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 14))
    }

    private func consequenceBanner(slot: PhysDiySlot,
                                   option: PhysDiyOption) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("选错后果 · \(slot.label)",
                  systemImage: effectIcon(option.effect))
                .font(.headline)
                .foregroundStyle(.red)
            PhysRichText("「\(option.label)」——\(option.consequence)", fontSize: 15)
            Button {
                consequenceTick += 1
                PhysHaptics.tap()
            } label: {
                Label("在台面上重演后果", systemImage: "play.rectangle.fill")
                    .font(.subheadline.bold())
            }
            if showHintSlotIds.contains(slot.id) {
                PhysRichText(option.correctionHint, fontSize: 15, color: .secondary)
            } else {
                Button("看纠错提示") {
                    withAnimation { _ = showHintSlotIds.insert(slot.id) }
                    PhysHaptics.tap()
                }
                .font(.subheadline.bold())
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.red.opacity(0.10),
                    in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14)
            .stroke(Color.red.opacity(0.35), lineWidth: 1))
        .modifier(ShakeEffect(tick: consequenceTick,
                              active: ["spark", "shortCircuit", "shake"]
                                .contains(option.effect)))
    }

    private var successBanner: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("搭建成功", systemImage: "checkmark.seal.fill")
                .font(.headline).foregroundStyle(.green)
            PhysRichText(experiment.successText, fontSize: 15)
            Text("现在拖动下方条件滑杆，看读数如何联动；再切到微观/场视角看本质。")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.green.opacity(0.10),
                    in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: 槽位卡片（点选吸附 + 上拖吸附）

    private func slotCard(_ slot: PhysDiySlot) -> some View {
        let selectedId = selections[slot.id]
        let selected = slot.options.first { $0.id == selectedId }
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(slot.label).font(.headline)
                Spacer()
                if let selected {
                    Image(systemName: selected.correct
                          ? "checkmark.circle.fill" : "xmark.octagon.fill")
                        .foregroundStyle(selected.correct ? .green : .red)
                }
            }
            PhysRichText(slot.prompt, fontSize: 12, color: .secondary)
            Text("点选器材，或把器材卡上拖吸附到台面槽位。")
                .font(.caption2).foregroundStyle(.tertiary)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())],
                      spacing: 8) {
                ForEach(slot.options) { option in
                    optionCard(slot: slot, option: option,
                               isSelected: selectedId == option.id)
                }
            }
            if let selected, selected.correct {
                PhysRichText(selected.consequence, fontSize: 12, color: .green)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity,
               alignment: .topLeading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 16))
    }

    private func optionCard(slot: PhysDiySlot, option: PhysDiyOption,
                            isSelected: Bool) -> some View {
        PhysDraggableOptionCard(
            label: option.label,
            isSelected: isSelected,
            isCorrectSelection: isSelected && option.correct,
            isWrongSelection: isSelected && !option.correct,
            onSelect: { select(slot: slot, option: option) })
    }

    private func select(slot: PhysDiySlot, option: PhysDiyOption) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            selections[slot.id] = option.id
        }
        if option.correct {
            PhysHaptics.snap()
            if lastWrongSlotId == slot.id { lastWrongSlotId = nil }
            if correctCount == experiment.slots.count {
                PhysHaptics.success()
            }
        } else {
            PhysHaptics.error()
            lastWrongSlotId = slot.id
            lastWrongEffect = option.effect
            consequenceTick += 1
        }
    }

    // MARK: 条件滑杆联动读数

    private var conditionsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("调条件 · 联动读数", systemImage: "slider.horizontal.3")
                .font(.headline)
            LazyVGrid(columns: PhysLayout.columns(regular: isRegular,
                                                  minimum: 380),
                      spacing: 14) {
            ForEach(experiment.conditions) { cond in
                conditionRow(cond)
            }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 16))
    }

    private func conditionRow(_ cond: PhysDiyCondition) -> some View {
        let value = conditionValues[cond.id] ?? cond.defaultValue
        let readout = cond.readout.value(at: value)
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(cond.label).font(.subheadline.bold())
                Spacer()
                Text("\(format(value)) \(cond.unit)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(
                value: Binding(
                    get: { conditionValues[cond.id] ?? cond.defaultValue },
                    set: { conditionValues[cond.id] = $0 }),
                in: cond.min...cond.max,
                step: max(cond.step, 0.0001))
            HStack(alignment: .firstTextBaseline) {
                PhysRichText(cond.readout.formulaText, fontSize: 12, color: .secondary)
                Spacer()
                Text("\(cond.readout.label) \(format(readout)) \(cond.readout.unit)")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(Color.accentColor)
                    .contentTransition(.numericText())
            }
            PhysRichText(cond.readout.note, fontSize: 11, color: .secondary)
        }
    }

    // MARK: 微观 / 场视角

    private var microCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(experiment.microView.title,
                  systemImage: experiment.microView.kind == "field"
                    ? "waveform.path" : "atom")
                .font(.headline)
            PhysRichText(experiment.microView.description, fontSize: 15, color: .secondary)
            LazyVGrid(columns: PhysLayout.columns(regular: isRegular,
                                                  minimum: 360),
                      spacing: 10) {
            ForEach(experiment.microView.entities) { entity in
                HStack(alignment: .top, spacing: 10) {
                    Circle().fill(entity.color)
                        .frame(width: 12, height: 12)
                        .padding(.top, 3)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(entity.label) · \(entity.role)")
                            .font(.subheadline.bold())
                        PhysRichText(entity.note, fontSize: 12, color: .secondary)
                    }
                    Spacer()
                    PhysRichText(entity.trajectory, fontSize: 11, color: .secondary)
                }
            }
            }
            Button(microMode ? "切回宏观台面" : "推近到微观/场视角") {
                withAnimation { microMode.toggle() }
                PhysHaptics.tap()
            }
            .font(.subheadline.bold())
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: 点揭晓问题

    private var revealCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("点一下才揭晓", systemImage: "questionmark.circle.fill")
                .font(.headline)
            LazyVGrid(columns: PhysLayout.columns(regular: isRegular,
                                                  minimum: 400),
                      spacing: 10) {
            ForEach(Array(experiment.reveal.enumerated()), id: \.offset) { pair in
                VStack(alignment: .leading, spacing: 6) {
                    Button {
                        withAnimation {
                            if revealed.contains(pair.offset) {
                                revealed.remove(pair.offset)
                            } else {
                                revealed.insert(pair.offset)
                            }
                        }
                        PhysHaptics.tap()
                    } label: {
                        HStack {
                            PhysRichText(pair.element.q, fontSize: 15, weight: .bold)
                            Spacer()
                            Image(systemName: revealed.contains(pair.offset)
                                  ? "eye.fill" : "eye.slash.fill")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                    if revealed.contains(pair.offset) {
                        PhysRichText(pair.element.a, fontSize: 15, color: .secondary)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, maxHeight: .infinity,
                       alignment: .topLeading)
                .background(Color(.tertiarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 12))
            }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 16))
    }

    private func effectIcon(_ effect: String) -> String {
        switch effect {
        case "smoke", "heatGlow": return "smoke.fill"
        case "spark", "shortCircuit": return "bolt.trianglebadge.exclamationmark.fill"
        case "readingAnomaly": return "speedometer"
        case "noMotion": return "hand.raised.slash.fill"
        case "overflow", "splash": return "drop.triangle.fill"
        case "blur", "dimLight": return "eye.slash.fill"
        case "tilt": return "triangle.fill"
        case "shake": return "waveform.path.ecg"
        default: return "exclamationmark.triangle.fill"
        }
    }

    private func format(_ value: Double) -> String {
        if !value.isFinite { return "—" }
        if abs(value) >= 1000 || (abs(value) < 0.01 && value != 0) {
            return String(format: "%.3g", value)
        }
        if value == value.rounded() { return String(Int(value)) }
        return String(format: "%.3g", value)
    }
}

// MARK: - 可拖拽器材卡（上拖吸附 / 点选）

struct PhysDraggableOptionCard: View {
    let label: String
    let isSelected: Bool
    let isCorrectSelection: Bool
    let isWrongSelection: Bool
    let onSelect: () -> Void

    @State private var dragOffset: CGSize = .zero
    @State private var snapped = false

    var body: some View {
        Text(label)
            .font(.subheadline.weight(isSelected ? .bold : .regular))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(8)
            .background(background, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .stroke(border, lineWidth: isSelected ? 2 : 1))
            .scaleEffect(snapped ? 1.04 : 1.0)
            .offset(dragOffset)
            .zIndex(dragOffset == .zero ? 0 : 2)
            .shadow(color: .black.opacity(dragOffset == .zero ? 0 : 0.25),
                    radius: dragOffset == .zero ? 0 : 10, y: 6)
            .gesture(
                DragGesture(minimumDistance: 12)
                    .onChanged { value in dragOffset = value.translation }
                    .onEnded { value in
                        // 上拖超过阈值视为拖到台面槽位，吸附落位
                        if value.translation.height < -36 {
                            onSelect()
                            withAnimation(.spring(response: 0.3,
                                                  dampingFraction: 0.6)) {
                                snapped = true
                                dragOffset = .zero
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                withAnimation { snapped = false }
                            }
                        } else {
                            withAnimation(.spring(response: 0.35,
                                                  dampingFraction: 0.8)) {
                                dragOffset = .zero
                            }
                        }
                    })
            .onTapGesture { onSelect() }
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(label)
    }

    private var background: Color {
        if isCorrectSelection { return Color.green.opacity(0.16) }
        if isWrongSelection { return Color.red.opacity(0.14) }
        if isSelected { return Color.accentColor.opacity(0.14) }
        return Color(.tertiarySystemGroupedBackground)
    }
    private var border: Color {
        if isCorrectSelection { return .green }
        if isWrongSelection { return .red }
        if isSelected { return .accentColor }
        return Color(.separator)
    }
}

// MARK: - 后果抖动动画

struct ShakeEffect: ViewModifier {
    var tick: Int
    var active: Bool
    @State private var offset: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .offset(x: offset)
            .onChange(of: tick) { _ in
                guard active else { return }
                let frames: [CGFloat] = [-8, 7, -5, 4, -2, 0]
                for (i, value) in frames.enumerated() {
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + Double(i) * 0.05) {
                        withAnimation(.easeInOut(duration: 0.05)) {
                            offset = value
                        }
                    }
                }
            }
    }
}

// MARK: - DIY 台面 3D（线C 质感升级）
//
// v1 台面是抽象烧瓶块+粒子。线C：与主舞台同款深蓝展台/PBR/发光收边，
// 每槽位按器材关键词建可辨认剪影（电源/电表/电阻/线圈/磁铁/弹簧/
// 透镜/计时器/天平/容器/活塞…），选错后果逐 effect 在台面演出：
// 短路电弧火花冒烟、电表指针乱跳、无运动红叉、倾斜抖动、液体溢出、
// 曲线画错等；选对绿环脉冲。标签 billboard 正读（P4），自研轨道
// 相机 yaw 360° 无钳制（P5），60fps 封顶防发烫。

enum PhysSlotState: Equatable {
    case empty
    case correct
    case wrong(String)
}

struct PhysBenchSlot: Equatable {
    var label: String
    var optionLabel: String
    var state: PhysSlotState
}

struct PhysBenchSceneView: UIViewRepresentable {
    var slots: [PhysBenchSlot]
    var microMode: Bool
    var microEntities: [(String, String)] = []
    var allCorrect: Bool = false
    var consequenceTick: Int

    func makeCoordinator() -> PhysBenchCoordinator {
        PhysBenchCoordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.delegate = context.coordinator
        view.rendersContinuously = true
        // 线A高清档：60fps 封顶 + MSAA 4X（DIY 台面近景，防发烫明说）
        PhysHD.applyQuality(.high, to: view)
        view.autoenablesDefaultLighting = false
        view.allowsCameraControl = false     // 自研相机，yaw 无钳制
        view.backgroundColor = physColor(0x071426)
        context.coordinator.attach(view)
        context.coordinator.apply(self, force: true)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        context.coordinator.apply(self, force: false)
    }

    var signature: String {
        slots.map { "\($0.label)|\($0.optionLabel)|\($0.state)" }
            .joined(separator: ",")
            + "|\(microMode)|\(allCorrect)|\(consequenceTick)"
    }
}

final class PhysBenchCoordinator: NSObject,
    SCNSceneRendererDelegate, UIGestureRecognizerDelegate {
    private var scene = SCNScene()
    private var content = SCNNode()
    private var cameraNode = SCNNode()
    private var ticks: [(Double, Double) -> Void] = []
    private var lastSignature = ""
    private var startWall: TimeInterval = 0
    private var consequenceStart: TimeInterval = 0
    private var lastTick = -1

    private var yaw = 0.42
    private var pitch = 0.44
    private var distance = 9.3
    private var target = SCNVector3(0, -0.75, 0)
    private var yawVel = 0.0
    private var pitchVel = 0.0
    private var dragging = false

    func attach(_ view: SCNView) {
        buildStage()
        view.scene = scene
        view.pointOfView = cameraNode
        let pan = UIPanGestureRecognizer(
            target: self, action: #selector(handlePan(_:)))
        pan.maximumNumberOfTouches = 1
        view.addGestureRecognizer(pan)
        let pinch = UIPinchGestureRecognizer(
            target: self, action: #selector(handlePinch(_:)))
        pinch.delegate = self
        view.addGestureRecognizer(pinch)
        let tap = UITapGestureRecognizer(
            target: self, action: #selector(handleDoubleTap(_:)))
        tap.numberOfTapsRequired = 2
        view.addGestureRecognizer(tap)
        placeCamera()
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool { true }

    func apply(_ cfg: PhysBenchSceneView, force: Bool) {
        if cfg.consequenceTick != lastTick {
            lastTick = cfg.consequenceTick
            consequenceStart = 0   // 下一帧起算后果演出时钟
        }
        guard force || cfg.signature != lastSignature else { return }
        lastSignature = cfg.signature
        for child in content.childNodes { child.removeFromParentNode() }
        let builder = PhysBuilder(values: [:], micro: cfg.microMode)
        PhysBenchBuilder.build(cfg, builder)
        content.addChildNode(builder.root)
        ticks = builder.ticks
    }

    func renderer(_ renderer: SCNSceneRenderer,
                  updateAtTime time: TimeInterval) {
        if startWall == 0 { startWall = time }
        if consequenceStart == 0 { consequenceStart = time }
        let t = time - startWall
        let ct = time - consequenceStart
        for tick in ticks { tick(t, ct) }
        if !dragging && (abs(yawVel) > 0.001 || abs(pitchVel) > 0.001) {
            yaw += yawVel * 0.016
            pitch = physClamp(pitch + pitchVel * 0.016, -1.396, 1.396)
            yawVel *= 0.94
            pitchVel *= 0.94
            placeCamera()
        }
    }

    @objc private func handlePan(_ gr: UIPanGestureRecognizer) {
        let t = gr.translation(in: gr.view)
        let v = gr.velocity(in: gr.view)
        switch gr.state {
        case .began:
            dragging = true
            yawVel = 0; pitchVel = 0
        case .changed:
            yaw -= Double(t.x) * 0.006
            pitch = physClamp(pitch + Double(t.y) * 0.006, -1.396, 1.396)
            placeCamera()
        case .ended, .cancelled:
            dragging = false
            yawVel = -Double(v.x) * 0.006
            pitchVel = Double(v.y) * 0.006
        default: break
        }
        gr.setTranslation(.zero, in: gr.view)
    }

    @objc private func handlePinch(_ gr: UIPinchGestureRecognizer) {
        if gr.state == .changed {
            distance = physClamp(distance / Double(gr.scale), 5.0, 18)
            placeCamera()
        }
        gr.scale = 1
    }

    @objc private func handleDoubleTap(_ gr: UITapGestureRecognizer) {
        yaw = 0.42; pitch = 0.44; distance = 9.3
        target = SCNVector3(0, -0.75, 0)
        placeCamera()
    }

    private func placeCamera() {
        let cp = cos(pitch)
        cameraNode.position = SCNVector3(
            target.x + Float(distance * cp * sin(yaw)),
            target.y + Float(distance * sin(pitch)),
            target.z + Float(distance * cp * cos(yaw)))
        cameraNode.look(at: target)
    }

    private func buildStage() {
        // 线A舞台：高清展厅背景 + IBL（缺失回退程序纹理）
        if PhysHD.texture("stage_backdrop_albedo") != nil {
            PhysHD.applyStage(to: scene)
        } else {
            scene.background.contents = PhysTextures.stageBackground
            scene.lightingEnvironment.contents = PhysTextures.environment
            scene.lightingEnvironment.intensity = 0.8
            scene.fogColor = physColor(0x0A1E3A)
            scene.fogStartDistance = 18
            scene.fogEndDistance = 42
        }

        let camera = SCNCamera()
        camera.fieldOfView = 40
        camera.zNear = 0.1
        camera.zFar = 90
        PhysHD.applyExposureGuard(to: camera)
        cameraNode.camera = camera
        scene.rootNode.addChildNode(cameraNode)

        addLight(type: .ambient, intensity: 250, hex: 0xBFD9F2,
                 pos: SCNVector3(0, 6, 0), shadow: false)
        addLight(type: .directional, intensity: 1150, hex: 0xFFF1DE,
                 pos: SCNVector3(5, 8, 6), shadow: true)
        addLight(type: .directional, intensity: 360, hex: 0x9FC8FF,
                 pos: SCNVector3(-6, 3, 4), shadow: false)
        addLight(type: .directional, intensity: 680, hex: 0x7FE7FF,
                 pos: SCNVector3(-4, 6, -6), shadow: false)

        let floor = SCNFloor()
        floor.reflectivity = 0.22
        floor.reflectionFalloffStart = 0
        floor.reflectionFalloffEnd = 6
        let floorMat = PhysMat.hd("dark_anodized")
            ?? PhysMat.pbr(0x0B1D38, roughness: 0.32, metalness: 0.25)
        floor.firstMaterial = floorMat
        let floorNode = SCNNode(geometry: floor)
        floorNode.position = SCNVector3(0, -2.22, 0)
        scene.rootNode.addChildNode(floorNode)

        let stage = SCNNode()
        let topGeo = SCNBox(width: 10, height: 0.38, length: 6.8,
                            chamferRadius: 0.09)
        topGeo.firstMaterial = PhysMat.pbr(
            0x16345E, roughness: 0.36, metalness: 0.38)
        let top = SCNNode(geometry: topGeo)
        top.position = SCNVector3(0, -2.03, 0)
        stage.addChildNode(top)
        let skirtGeo = SCNBox(width: 10.5, height: 0.22, length: 7.3,
                              chamferRadius: 0.08)
        skirtGeo.firstMaterial = PhysMat.pbr(
            0x0C2142, roughness: 0.45, metalness: 0.45)
        let skirt = SCNNode(geometry: skirtGeo)
        skirt.position = SCNVector3(0, -2.28, 0)
        stage.addChildNode(skirt)
        let trimMat = PhysMat.glow(0x22D3EE, alpha: 0.9)
        for (w, l, x, z) in [(10.02, 0.05, 0.0, 3.41),
                             (10.02, 0.05, 0.0, -3.41),
                             (0.05, 6.82, 5.01, 0.0),
                             (0.05, 6.82, -5.01, 0.0)] {
            let bar = SCNNode(geometry: SCNBox(
                width: CGFloat(w), height: 0.045,
                length: CGFloat(l), chamferRadius: 0.02))
            bar.geometry?.firstMaterial = trimMat
            bar.position = SCNVector3(Float(x), -1.86, Float(z))
            stage.addChildNode(bar)
        }
        let gridMat = PhysMat.glow(0x2E6FB8, alpha: 0.35)
        for i in -4...4 {
            let line = SCNNode(geometry: SCNBox(
                width: 0.018, height: 0.012, length: 6.4,
                chamferRadius: 0))
            line.geometry?.firstMaterial = gridMat
            line.position = SCNVector3(Float(i), -1.835, 0)
            stage.addChildNode(line)
        }
        for i in -3...3 {
            let line = SCNNode(geometry: SCNBox(
                width: 9.6, height: 0.012, length: 0.018,
                chamferRadius: 0))
            line.geometry?.firstMaterial = gridMat
            line.position = SCNVector3(0, -1.835, Float(i))
            stage.addChildNode(line)
        }
        let halo = SCNNode(geometry: SCNPlane(width: 15, height: 15))
        let haloMat = SCNMaterial()
        haloMat.lightingModel = .constant
        haloMat.diffuse.contents = PhysTextures.radialGlow
        haloMat.blendMode = .add
        haloMat.writesToDepthBuffer = false
        haloMat.isDoubleSided = true
        halo.geometry?.firstMaterial = haloMat
        halo.position = SCNVector3(0, 0.6, -7.5)
        halo.renderingOrder = -10
        stage.addChildNode(halo)
        scene.rootNode.addChildNode(stage)
        scene.rootNode.addChildNode(content)
    }

    private func addLight(type: SCNLight.LightType, intensity: CGFloat,
                          hex: UInt32, pos: SCNVector3, shadow: Bool) {
        let light = SCNLight()
        light.type = type
        light.intensity = intensity
        light.color = physColor(hex)
        if shadow {
            light.castsShadow = true
            light.shadowMode = .deferred
            light.shadowMapSize = CGSize(width: 1024, height: 1024)
            light.shadowRadius = 4
            light.shadowBias = 0.004
            light.shadowSampleCount = 8
            light.shadowColor = UIColor(white: 0, alpha: 0.42)
            light.orthographicScale = 7.5
            light.zNear = 1
            light.zFar = 40
        }
        let node = SCNNode()
        node.light = light
        node.position = pos
        if type == .directional {
            node.look(at: SCNVector3(0, -0.4, 0))
        }
        scene.rootNode.addChildNode(node)
    }
}

// MARK: - 台面建造：器材剪影 + 后果演出

enum PhysBenchBuilder {
    static func build(_ cfg: PhysBenchSceneView, _ b: PhysBuilder) {
        let count = max(cfg.slots.count, 1)
        let spacing = min(1.85, 8.6 / Double(count))
        let startX = -spacing * Double(count - 1) / 2
        for (index, slot) in cfg.slots.enumerated() {
            let x = startX + spacing * Double(index)
            buildSlot(slot, at: pv(x, -1.84, 0.55), b)
        }
        if cfg.allCorrect {
            b.lab("搭建成功", at: pv(0, 1.85, 0), hex: 0x51CF66, scale: 1.25)
            // 成功光环扫过台面
            let sweep = b.torus(1.2, 0.04, PhysMat.glow(0x51CF66, alpha: 0.8),
                                at: pv(0, -1.78, 0.55),
                                rot: pv(Double.pi / 2, 0, 0))
            b.tick { t, _ in
                let phase = (t * 0.45).truncatingRemainder(dividingBy: 1)
                let s = Float(0.6 + phase * 2.6)
                sweep.scale = SCNVector3(s, s, 1)
                sweep.opacity = CGFloat(1 - phase)
            }
        }
        if cfg.microMode {
            buildMicro(cfg, b)
        }
    }

    private static func buildSlot(_ slot: PhysBenchSlot,
                                  at base: SCNVector3, _ b: PhysBuilder) {
        let kind = apparatusKind(slot.label + slot.optionLabel)
        let group = SCNNode()
        group.position = base
        b.add(group)
        // 槽位底座环（状态色）
        let ringHex: UInt32
        switch slot.state {
        case .empty: ringHex = 0x4DABF7
        case .correct: ringHex = 0x51CF66
        case .wrong: ringHex = 0xFF6B6B
        }
        let ring = b.torus(0.72, 0.035,
                           PhysMat.glow(ringHex,
                                        alpha: slot.state == .empty
                                            ? 0.4 : 0.95),
                           at: pv(0, 0.03, 0), rot: pv(Double.pi / 2, 0, 0),
                           to: group)
        let apparatus = buildApparatus(kind, b, to: group, base: base)
        apparatus.scale = SCNVector3(1.12, 1.12, 1.12)
        if slot.state == .empty {
            apparatus.opacity = 0.38
        }
        b.lab(slot.label, at: pvAdd(base, pv(0, 0.12, 1.12)),
              hex: 0xE8F4FF, scale: 0.98)
        switch slot.state {
        case .empty:
            b.lab("待选", at: pvAdd(base, pv(0, 1.55, 0)),
                  hex: 0xA5D8FF, scale: 0.95)
            b.tick { t, _ in
                let s = Float(1 + 0.05 * sin(t * 2.4))
                ring.scale = SCNVector3(s, s, 1)
            }
        case .correct:
            b.lab("✓ 正确", at: pvAdd(base, pv(0, 1.62, 0)),
                  hex: 0x51CF66, scale: 1.05)
            b.tick { t, ct in
                let pop = 1.12 * (ct < 0.45
                    ? 1 + 0.16 * sin(ct / 0.45 * Double.pi) : 1)
                apparatus.scale = SCNVector3(Float(pop), Float(pop),
                                             Float(pop))
                let s = Float(1 + 0.06 * sin(t * 3))
                ring.scale = SCNVector3(s, s, 1)
            }
        case .wrong(let effect):
            b.lab("✗ " + effectName(effect),
                  at: pvAdd(base, pv(0, 1.68, 0)),
                  hex: 0xFF6B6B, scale: 1.05)
            consequence(effect, group: group, apparatus: apparatus,
                        base: base, b)
        }
    }

    static func effectName(_ effect: String) -> String {
        switch effect {
        case "spark": return "火花四溅"
        case "shortCircuit": return "短路烧毁"
        case "smoke": return "冒烟过热"
        case "heatGlow": return "发热发红"
        case "readingAnomaly": return "读数乱跳"
        case "noMotion": return "纹丝不动"
        case "blur": return "模糊不清"
        case "dimLight": return "光线昏暗"
        case "tilt": return "倾斜失稳"
        case "shake": return "剧烈抖动"
        case "overflow": return "液体溢出"
        case "splash": return "液体飞溅"
        case "curve": return "曲线画错"
        default: return "后果演出"
        }
    }

    // MARK: 后果演出（ct=后果时钟秒，确定性循环）

    private static func consequence(_ effect: String, group: SCNNode,
                                    apparatus: SCNNode,
                                    base: SCNVector3, _ b: PhysBuilder) {
        switch effect {
        case "spark", "shortCircuit":
            // 电弧三态闪烁 + 火花 + 冒烟 + 抖动 + 红闪光
            var arcs: [SCNNode] = []
            for variant in 0..<3 {
                let arc = SCNNode()
                var pts: [SCNVector3] = []
                for i in 0...6 {
                    let f = Double(i) / 6
                    let jitter = sin(Double(variant * 7 + i * 3)) * 0.16
                    pts.append(pv(-0.45 + f * 0.9,
                                  0.95 + sin(f * Double.pi) * 0.35 + jitter,
                                  jitter * 0.6))
                }
                b.tube(pts, r: 0.028, PhysMat.glow(0xFFE066), to: arc,
                       joints: false)
                group.addChildNode(arc)
                arcs.append(arc)
            }
            var sparks: [SCNNode] = []
            for _ in 0..<22 {
                sparks.append(b.sphere(0.032, PhysMat.glow(0xFF922B),
                                       at: pv(0, 1.0, 0), to: group))
            }
            var smokes: [SCNNode] = []
            for _ in 0..<8 {
                smokes.append(b.sphere(
                    0.13, PhysMat.glow(0x868E96, alpha: 0.4),
                    at: pv(0, 1.1, 0), to: group))
            }
            let flash = SCNLight()
            flash.type = .omni
            flash.color = physColor(0xFF922B)
            flash.attenuationStartDistance = 0.3
            flash.attenuationEndDistance = 4.5
            let flashNode = SCNNode()
            flashNode.light = flash
            flashNode.position = pv(0, 1.2, 0.4)
            group.addChildNode(flashNode)
            b.tick { t, ct in
                let burst = ct < 2.6 ? 1.0 : 0.55
                for (i, arc) in arcs.enumerated() {
                    arc.isHidden = Int(t * 14) % 3 != i
                    arc.opacity = CGFloat(burst)
                }
                for (i, spark) in sparks.enumerated() {
                    let seed = Double(i) * 2.39996
                    let life = (ct * 1.6 + Double(i) / 22)
                        .truncatingRemainder(dividingBy: 1)
                    spark.position = pv(cos(seed) * 0.85 * life,
                                        1.0 + life * 0.9 - life * life * 1.1,
                                        sin(seed) * 0.7 * life)
                    let s = Float((1 - life) * burst)
                    spark.scale = SCNVector3(s, s, s)
                }
                for (i, smoke) in smokes.enumerated() {
                    let life = (ct * 0.4 + Double(i) / 8)
                        .truncatingRemainder(dividingBy: 1)
                    smoke.position = pv(sin(Double(i) * 2.1) * 0.2 * life,
                                        1.05 + life * 1.5, 0)
                    let s = Float(0.6 + life * 1.8)
                    smoke.scale = SCNVector3(s, s, s)
                    smoke.opacity = CGFloat((1 - life) * 0.5 * burst)
                }
                apparatus.position.x = Float(sin(t * 55) * 0.018 * burst)
                flash.intensity = CGFloat(
                    (Int(t * 14) % 3 == 0 ? 900 : 120) * burst)
            }
        case "smoke", "heatGlow":
            let heatMat = PhysMat.glowUnique(0xFF6B35)
            heatMat.emission.intensity = 0.1
            _ = b.sphere(0.30, heatMat, at: pv(0, 0.62, 0), to: group)
            var smokes: [SCNNode] = []
            for _ in 0..<10 {
                smokes.append(b.sphere(
                    0.14, PhysMat.glow(0x868E96, alpha: 0.45),
                    at: pv(0, 1.0, 0), to: group))
            }
            b.tick { t, ct in
                let ramp = min(ct / 1.6, 1)
                heatMat.emission.intensity = CGFloat(0.1 + ramp * 1.7
                    + 0.25 * sin(t * 6))
                for (i, smoke) in smokes.enumerated() {
                    let life = (ct * 0.45 + Double(i) / 10)
                        .truncatingRemainder(dividingBy: 1)
                    smoke.position = pv(sin(Double(i) * 1.7 + t) * 0.16,
                                        0.95 + life * 1.6, 0)
                    let s = Float(0.5 + life * 2.0)
                    smoke.scale = SCNVector3(s, s, s)
                    smoke.opacity = CGFloat((1 - life) * 0.55 * ramp)
                }
                apparatus.eulerAngles.z = Float(sin(t * 9) * 0.02 * ramp)
            }
        case "readingAnomaly":
            // 指针乱跳表 + 数字乱跳标签脉冲
            let needle = b.gauge(at: pvAdd(base, pv(0, 1.05, 0.55)),
                                 radius: 0.42, unit: "?", label: "读数")
            b.tick { t, _ in
                needle.eulerAngles.z = Float(
                    sin(t * 11) * 0.9 + sin(t * 23.7) * 0.55)
                apparatus.position.y = Float(abs(sin(t * 7)) * 0.03)
            }
        case "noMotion":
            // 红叉脉冲 + 虚线幽灵轨迹（本该动却不动）
            let cross = SCNNode()
            cross.position = pv(0, 0.85, 0.45)
            for angle in [0.7, -0.7] {
                _ = b.box(0.95, 0.11, 0.05, PhysMat.glow(0xFF6B6B),
                          at: pv(0, 0, 0), rot: pv(0, 0, angle), to: cross)
            }
            group.addChildNode(cross)
            b.dashed(from: pvAdd(base, pv(-0.8, 0.35, 0.9)),
                     to: pvAdd(base, pv(0.8, 0.35, 0.9)),
                     PhysMat.glow(0xA5D8FF, alpha: 0.7), r: 0.02)
            apparatus.opacity = 0.55
            b.tick { t, _ in
                let s = Float(1 + 0.14 * sin(t * 4.5))
                cross.scale = SCNVector3(s, s, 1)
            }
        case "blur", "dimLight":
            // 昏暗光锥 + 模糊光斑
            let coneGeo = SCNCone(topRadius: 0.12, bottomRadius: 0.75,
                                  height: 1.6)
            coneGeo.radialSegmentCount = 32
            coneGeo.firstMaterial = PhysMat.glow(0xFFE066, alpha: 0.10)
            let cone = SCNNode(geometry: coneGeo)
            cone.position = pv(0, 1.15, 0)
            group.addChildNode(cone)
            let spot = b.sphere(0.42, PhysMat.glow(0xFFE066, alpha: 0.28),
                                at: pv(0, 0.45, 0.3), to: group)
            spot.scale = SCNVector3(1.3, 0.55, 1)
            b.tick { t, _ in
                cone.opacity = CGFloat(0.5 + 0.3 * sin(t * 3.2))
                let s = Float(1.25 + 0.12 * sin(t * 2.1))
                spot.scale = SCNVector3(s, 0.55, 1)
            }
        case "tilt":
            b.tick { t, ct in
                let fall = min(ct / 0.7, 1)
                let eased = fall * fall * (3 - 2 * fall)
                apparatus.eulerAngles.z = Float(
                    eased * 0.34 + sin(t * 8) * 0.015)
                apparatus.position.x = Float(eased * 0.22)
            }
        case "shake":
            b.tick { t, ct in
                let amp = ct < 2.2 ? 0.05 : 0.022
                apparatus.position.x = Float(sin(t * 47) * amp)
                apparatus.position.z = Float(cos(t * 39) * amp)
                apparatus.eulerAngles.z = Float(sin(t * 43) * 0.05)
            }
        case "overflow", "splash":
            let liquid = b.cyl(0.40, 1, PhysMat.glow(0x4DABF7, alpha: 0.85),
                               at: pv(0, 0.2, 0), to: group)
            var drops: [SCNNode] = []
            for _ in 0..<16 {
                drops.append(b.sphere(0.045, PhysMat.glow(0x74C0FC),
                                      at: pv(0, 0.9, 0), to: group))
            }
            b.tick { _, ct in
                let rise = min(ct / 1.4, 1)
                let h = 0.25 + rise * 0.75
                liquid.scale = SCNVector3(1, Float(h), 1)
                liquid.position.y = Float(h / 2)
                for (i, drop) in drops.enumerated() {
                    let seed = Double(i) * 2.39996
                    let life = (ct * 1.1 + Double(i) / 16)
                        .truncatingRemainder(dividingBy: 1)
                    let on = rise > 0.75
                    drop.isHidden = !on
                    drop.position = pv(cos(seed) * (0.35 + life * 0.55),
                                       0.95 + life * 0.5 - life * life * 1.2,
                                       sin(seed) * (0.35 + life * 0.55))
                }
            }
        case "curve":
            // 小面板画出错误曲线（该升反降）+ 红叉
            let panel = SCNNode()
            panel.position = pv(0, 1.05, 0.35)
            _ = b.box(1.15, 0.85, 0.06,
                      PhysMat.pbr(0x0D2247, roughness: 0.3, metalness: 0.4),
                      at: pv(0, 0, -0.03), chamfer: 0.03, to: panel)
            var pts: [SCNVector3] = []
            for i in 0...12 {
                let f = Double(i) / 12
                pts.append(pv(-0.45 + f * 0.9, 0.28 - f * 0.55, 0.04))
            }
            b.tube(pts, r: 0.028, PhysMat.glow(0xFF6B6B), to: panel,
                   joints: false)
            group.addChildNode(panel)
            b.tick { t, _ in
                panel.eulerAngles.z = Float(sin(t * 5) * 0.04)
            }
        default:
            b.tick { t, _ in
                apparatus.eulerAngles.z = Float(sin(t * 10) * 0.04)
            }
        }
    }

    // MARK: 微观/场视角（粒子带身份标签）

    private static func buildMicro(_ cfg: PhysBenchSceneView,
                                   _ b: PhysBuilder) {
        let entities = cfg.microEntities.isEmpty
            ? [("电子", "#F59E0B"), ("离子", "#38BDF8")]
            : cfg.microEntities
        var nodes: [SCNNode] = []
        for i in 0..<24 {
            let entity = entities[i % entities.count]
            let hex = UInt32(entity.1.trimmingCharacters(
                in: CharacterSet(charactersIn: "# ")), radix: 16)
                ?? 0x38BDF8
            let node = b.sphere(0.075, PhysMat.glow(hex),
                                at: pv(0, 0.6, 0))
            nodes.append(node)
            if i < entities.count {
                b.lab(entity.0, at: pv(-2.6 + Double(i) * 1.7, 1.7, -0.6),
                      hex: hex, scale: 0.85)
            }
        }
        // 场线弧
        for i in 0..<5 {
            let x = -2.4 + Double(i) * 1.2
            b.tube(b.arcPoints(center: pv(x, -0.4, -1.1), radius: 1.15,
                               from: 0.15, to: Double.pi - 0.15, steps: 20),
                   r: 0.018, PhysMat.glow(0x22D3EE, alpha: 0.55),
                   joints: false)
        }
        b.tick { t, _ in
            for (i, node) in nodes.enumerated() {
                let seed = Double(i) * 2.39996
                let orbit = t * (0.5 + Double(i % 5) * 0.12) + seed
                node.position = pv(cos(orbit) * (1.4 + Double(i % 4) * 0.55),
                                   0.45 + 0.55 * sin(t * 1.7 + seed),
                                   sin(orbit) * 1.15 - 0.3)
            }
        }
    }

    // MARK: 器材剪影（关键词映射）

    enum ApparatusKind {
        case power, meter, resistor, capacitor, coil, magnet, ball,
             spring, incline, optics, timer, balance, vessel, piston,
             sensor, waveString, instrument
    }

    static func apparatusKind(_ text: String) -> ApparatusKind {
        let rules: [([String], ApparatusKind)] = [
            (["电源", "电池", "发电机", "起电机"], .power),
            (["电表", "电流表", "电压表", "欧姆", "毫伏", "微电流",
              "静电计", "验电器", "电量"], .meter),
            (["电阻", "滑变", "滑动变阻", "电位器"], .resistor),
            (["电容"], .capacitor),
            (["线圈", "电感", "螺线管", "变压器", "铁芯", "绕组"], .coil),
            (["磁铁", "磁场", "磁针", "蹄形"], .magnet),
            (["弹簧", "橡皮筋", "测力计"], .spring),
            (["小球", "钢球", "摆球", "重锤", "滑块", "小车", "物块"], .ball),
            (["斜面", "木板", "导轨", "轨道", "斜槽", "传送带"], .incline),
            (["透镜", "玻璃", "棱镜", "双缝", "光屏", "光源", "激光",
              "偏振", "光纤", "单缝", "分光"], .optics),
            (["计时", "秒表", "光电门", "纸带", "频闪"], .timer),
            (["天平", "砝码", "钩码", "称量"], .balance),
            (["量筒", "烧杯", "水槽", "液体", "油膜", "溶液", "水浴",
              "毛细", "肥皂"], .vessel),
            (["活塞", "气缸", "注射器", "气体", "烧瓶"], .piston),
            (["传感器", "热敏", "光敏", "温度计", "探针"], .sensor),
            (["绳", "弦", "波", "振子", "扬声器", "蜂鸣"], .waveString),
        ]
        for (words, kind) in rules where words.contains(where: text.contains) {
            return kind
        }
        return .instrument
    }

    private static func buildApparatus(_ kind: ApparatusKind,
                                       _ b: PhysBuilder,
                                       to group: SCNNode,
                                       base: SCNVector3) -> SCNNode {
        let g = SCNNode()
        group.addChildNode(g)
        _ = b.box(0.95, 0.09, 0.72, PhysMat.darkMetal, at: pv(0, 0.045, 0),
                  chamfer: 0.03, to: g)
        switch kind {
        case .power:
            _ = b.box(0.78, 0.58, 0.55,
                      PhysMat.pbr(0x2B4A73, roughness: 0.35, metalness: 0.4),
                      at: pv(0, 0.38, 0), chamfer: 0.05, to: g)
            _ = b.cyl(0.07, 0.2, PhysMat.redPlastic, at: pv(-0.2, 0.76, 0),
                      to: g)
            _ = b.cyl(0.07, 0.2, PhysMat.rubber, at: pv(0.2, 0.76, 0),
                      to: g)
            _ = b.sphere(0.055, PhysMat.glow(0x51CF66), at: pv(0, 0.5, 0.29),
                         to: g)
            _ = b.box(0.4, 0.2, 0.03, PhysMat.glow(0x22D3EE, alpha: 0.85),
                      at: pv(0, 0.34, 0.29), to: g)
        case .meter:
            _ = b.box(0.72, 0.72, 0.4, PhysMat.whitePlastic,
                      at: pv(0, 0.45, 0), chamfer: 0.06, to: g)
            _ = b.cyl(0.27, 0.04, PhysMat.pbr(0xF8F9FA, roughness: 0.3),
                      at: pv(0, 0.55, 0.21), rot: pv(Double.pi / 2, 0, 0),
                      to: g)
            for i in 0...6 {
                let a = Double.pi * 0.75 - Double(i) / 6 * Double.pi * 1.5
                _ = b.rod(from: pv(0.19 * cos(a), 0.55 + 0.19 * sin(a), 0.24),
                          to: pv(0.24 * cos(a), 0.55 + 0.24 * sin(a), 0.24),
                          r: 0.01, PhysMat.rubber, to: g)
            }
            let needle = SCNNode()
            needle.position = pv(0, 0.55, 0.25)
            _ = b.box(0.03, 0.24, 0.02, PhysMat.redPlastic,
                      at: pv(0, 0.09, 0), to: needle)
            g.addChildNode(needle)
            b.tick { t, _ in
                needle.eulerAngles.z = Float(
                    -0.5 + 0.35 * sin(t * 1.8))
            }
            _ = b.cyl(0.06, 0.14, PhysMat.redPlastic, at: pv(-0.18, 0.16, 0.22),
                      rot: pv(Double.pi / 2, 0, 0), to: g)
            _ = b.cyl(0.06, 0.14, PhysMat.rubber, at: pv(0.18, 0.16, 0.22),
                      rot: pv(Double.pi / 2, 0, 0), to: g)
        case .resistor:
            _ = b.cyl(0.16, 0.72, PhysMat.pbr(0xD9A441, roughness: 0.4),
                      at: pv(0, 0.42, 0), rot: pv(0, 0, Double.pi / 2), to: g)
            for (i, hex) in [UInt32(0xFF6B6B), 0x9775FA, 0xFFD43B]
                .enumerated() {
                _ = b.torus(0.165, 0.028, PhysMat.pbr(hex, roughness: 0.4),
                            at: pv(-0.18 + Double(i) * 0.18, 0.42, 0),
                            rot: pv(0, Double.pi / 2, 0), to: g)
            }
            _ = b.rod(from: pv(-0.62, 0.42, 0), to: pv(-0.36, 0.42, 0),
                      r: 0.025, PhysMat.steel, to: g)
            _ = b.rod(from: pv(0.36, 0.42, 0), to: pv(0.62, 0.42, 0),
                      r: 0.025, PhysMat.steel, to: g)
            _ = b.box(0.12, 0.34, 0.12, PhysMat.darkMetal,
                      at: pv(-0.3, 0.2, 0), to: g)
            _ = b.box(0.12, 0.34, 0.12, PhysMat.darkMetal,
                      at: pv(0.3, 0.2, 0), to: g)
        case .capacitor:
            for dx in [-0.16, 0.16] {
                _ = b.box(0.06, 0.85, 0.7, PhysMat.brushed(0xC7D2DE),
                          at: pv(dx, 0.55, 0), chamfer: 0.02, to: g)
            }
            _ = b.box(0.2, 0.7, 0.6, PhysMat.glow(0x9775FA, alpha: 0.35),
                      at: pv(0, 0.55, 0), to: g)
            _ = b.cyl(0.04, 0.3, PhysMat.copper, at: pv(-0.16, 1.1, 0),
                      to: g)
            _ = b.cyl(0.04, 0.3, PhysMat.copper, at: pv(0.16, 1.1, 0),
                      to: g)
        case .coil:
            _ = b.cyl(0.17, 0.95, PhysMat.darkMetal, at: pv(0, 0.5, 0),
                      rot: pv(0, 0, Double.pi / 2), to: g)
            b.tube(b.helixX(from: -0.42, to: 0.42, y: 0.5, z: 0,
                            radius: 0.24, turns: 7),
                   r: 0.04, PhysMat.copper, to: g, joints: false)
            _ = b.box(0.12, 0.42, 0.12, PhysMat.darkMetal,
                      at: pv(-0.38, 0.21, 0), to: g)
            _ = b.box(0.12, 0.42, 0.12, PhysMat.darkMetal,
                      at: pv(0.38, 0.21, 0), to: g)
        case .magnet:
            _ = b.box(0.22, 0.85, 0.34, PhysMat.redPlastic,
                      at: pv(-0.3, 0.52, 0), chamfer: 0.03, to: g)
            _ = b.box(0.22, 0.85, 0.34, PhysMat.bluePlastic,
                      at: pv(0.3, 0.52, 0), chamfer: 0.03, to: g)
            _ = b.box(0.82, 0.24, 0.34, PhysMat.darkMetal,
                      at: pv(0, 1.02, 0), chamfer: 0.03, to: g)
            b.lab("N", at: pvAdd(base, pv(-0.3, 0.35, 0.3)), hex: 0xFF6B6B, scale: 0.7)
            b.lab("S", at: pvAdd(base, pv(0.3, 0.35, 0.3)), hex: 0x4DABF7, scale: 0.7)
        case .ball:
            _ = b.cyl(0.035, 1.0, PhysMat.steel, at: pv(-0.32, 0.55, 0),
                      to: g)
            _ = b.rod(from: pv(-0.32, 1.05, 0), to: pv(0.15, 1.05, 0),
                      r: 0.028, PhysMat.steel, to: g)
            let ball = b.sphere(0.27, PhysMat.brushed(0x8ECAE6),
                                at: pv(0.15, 0.42, 0), to: g)
            let rope = b.rod(from: pv(0.15, 1.05, 0), to: pv(0.15, 0.69, 0),
                             r: 0.016, PhysMat.whitePlastic, to: g)
            b.tick { t, _ in
                let swing = 0.32 * sin(t * 2.2)
                let pos = pv(0.15 + 0.63 * sin(swing),
                             1.05 - 0.63 * cos(swing), 0)
                ball.position = pos
                b.setRod(rope, from: pv(0.15, 1.05, 0),
                         to: pvAdd(pos, pv(0, 0.27, 0)), r: 0.016)
            }
        case .spring:
            _ = b.box(0.8, 0.09, 0.12, PhysMat.darkMetal, at: pv(0, 1.12, 0),
                      to: g)
            _ = b.cyl(0.035, 1.1, PhysMat.steel, at: pv(-0.36, 0.6, 0),
                      to: g)
            var pts: [SCNVector3] = []
            for i in 0...60 {
                let f = Double(i) / 60
                let a = f * 8 * 2 * Double.pi
                pts.append(pv(0.16 * cos(a), 1.08 - f * 0.62,
                              0.16 * sin(a)))
            }
            let helix = SCNNode()
            b.tube(pts, r: 0.028, PhysMat.steel, to: helix, joints: false)
            g.addChildNode(helix)
            let mass = b.cyl(0.2, 0.3, PhysMat.brushed(0xFFA94D),
                             at: pv(0, 0.3, 0), to: g)
            b.tick { t, _ in
                let stretch = 1 + 0.14 * sin(t * 3.4)
                helix.scale = SCNVector3(1, Float(stretch), 1)
                helix.position.y = Float(1.08 * (1 - stretch))
                mass.position.y = Float(0.46 - 0.62 * stretch + 0.16)
            }
        case .incline:
            let board = b.box(1.25, 0.09, 0.62, PhysMat.wood(),
                              at: pv(0, 0.42, 0), rot: pv(0, 0, -0.42),
                              chamfer: 0.02, to: g)
            _ = board
            _ = b.box(0.12, 0.62, 0.5, PhysMat.darkMetal,
                      at: pv(-0.5, 0.36, 0), to: g)
            let cart = b.box(0.4, 0.26, 0.42, PhysMat.brushed(0x4DABF7),
                             at: pv(-0.35, 0.78, 0), rot: pv(0, 0, -0.42),
                             chamfer: 0.04, to: g)
            b.tick { t, _ in
                let phase = (t * 0.32).truncatingRemainder(dividingBy: 1)
                let s = phase < 0.7 ? phase / 0.7 : 1
                let eased = s * s
                cart.position = pv(-0.35 + eased * 0.85,
                                   0.78 - eased * 0.38, 0)
            }
        case .optics:
            _ = b.cyl(0.035, 0.75, PhysMat.steel, at: pv(0, 0.45, 0),
                      to: g)
            _ = b.torus(0.36, 0.045, PhysMat.brass, at: pv(0, 0.88, 0),
                        to: g)
            _ = b.cyl(0.34, 0.05, PhysMat.glass(0xBFE6F5, alpha: 0.30),
                      at: pv(0, 0.88, 0), rot: pv(Double.pi / 2, 0, 0),
                      to: g)
            let beam = b.cone(0.30, 0.03, 0.85,
                              PhysMat.glow(0xFFE066, alpha: 0.35),
                              at: pv(0, 0.88, 0.55),
                              rot: pv(-Double.pi / 2, 0, 0), to: g)
            b.tick { t, _ in
                beam.opacity = CGFloat(0.7 + 0.3 * sin(t * 4))
            }
        case .timer:
            _ = b.box(0.72, 0.55, 0.5,
                      PhysMat.pbr(0x2B4A73, roughness: 0.35, metalness: 0.4),
                      at: pv(0, 0.37, 0), chamfer: 0.05, to: g)
            _ = b.box(0.5, 0.26, 0.03, PhysMat.glow(0x22D3EE, alpha: 0.9),
                      at: pv(0, 0.45, 0.26), to: g)
            let tape = b.box(0.85, 0.02, 0.3, PhysMat.whitePlastic,
                             at: pv(0.55, 0.14, 0.35), rot: pv(0, -0.35, 0),
                             to: g)
            for i in 0..<7 {
                _ = b.sphere(0.028, PhysMat.rubber,
                             at: pv(0.25 + Double(i) * 0.11
                                    + Double(i * i) * 0.012,
                                    0.16, 0.35 - Double(i) * 0.04), to: g)
            }
            _ = tape
            b.tick { t, _ in
                tape.position.x = Float(0.55 + 0.05 * sin(t * 2.6))
            }
        case .balance:
            _ = b.cyl(0.04, 0.95, PhysMat.brass, at: pv(0, 0.55, 0), to: g)
            let beam = SCNNode()
            beam.position = pv(0, 1.02, 0)
            _ = b.box(1.35, 0.05, 0.07, PhysMat.brass, at: pv(0, 0, 0),
                      to: beam)
            g.addChildNode(beam)
            for dx in [-0.62, 0.62] {
                _ = b.rod(from: pv(dx, 1.0, 0), to: pv(dx, 0.62, 0),
                          r: 0.014, PhysMat.steel, to: g)
                _ = b.cyl(0.26, 0.045, PhysMat.brushed(0xC7D2DE),
                          at: pv(dx, 0.6, 0), to: g)
            }
            _ = b.cyl(0.11, 0.18, PhysMat.darkMetal, at: pv(-0.62, 0.72, 0),
                      to: g)
            _ = b.sphere(0.15, PhysMat.brushed(0xE599F7),
                         at: pv(0.62, 0.78, 0), to: g)
            b.tick { t, _ in
                beam.eulerAngles.z = Float(0.05 * sin(t * 2.8))
            }
        case .vessel:
            _ = b.cyl(0.34, 0.9, PhysMat.glass(0xBFE6F5, alpha: 0.20),
                      at: pv(0, 0.55, 0), to: g)
            let liquid = b.cyl(0.30, 0.55,
                               PhysMat.glow(0x4DABF7, alpha: 0.75),
                               at: pv(0, 0.38, 0), to: g)
            for i in 0..<5 {
                _ = b.box(0.16, 0.02, 0.02, PhysMat.whitePlastic,
                          at: pv(0.3, 0.3 + Double(i) * 0.16, 0.12), to: g)
            }
            b.tick { t, _ in
                liquid.position.y = Float(0.38 + 0.015 * sin(t * 3.1))
            }
        case .piston:
            _ = b.cyl(0.36, 0.95, PhysMat.glass(0xBFE6F5, alpha: 0.20),
                      at: pv(0, 0.58, 0), to: g)
            let piston = b.cyl(0.33, 0.14, PhysMat.darkMetal,
                               at: pv(0, 0.85, 0), to: g)
            let rodNode = b.cyl(0.045, 0.55, PhysMat.steel,
                                at: pv(0, 1.18, 0), to: g)
            var molecules: [SCNNode] = []
            for _ in 0..<12 {
                molecules.append(b.sphere(
                    0.05, PhysMat.glow(0xFFD43B), at: pv(0, 0.4, 0), to: g))
            }
            b.tick { t, _ in
                let y = 0.85 + 0.22 * sin(t * 1.9)
                piston.position.y = Float(y)
                rodNode.position.y = Float(y + 0.33)
                for (i, m) in molecules.enumerated() {
                    let seed = Double(i) * 2.39996
                    m.position = pv(cos(seed + t * 2.4) * 0.22,
                                    0.25 + abs(sin(seed + t * 3.1))
                                        * max(y - 0.35, 0.1),
                                    sin(seed + t * 2.4) * 0.22)
                }
            }
        case .sensor:
            _ = b.box(0.62, 0.78, 0.42,
                      PhysMat.pbr(0x2B4A73, roughness: 0.35, metalness: 0.4),
                      at: pv(0, 0.48, 0), chamfer: 0.05, to: g)
            _ = b.box(0.44, 0.3, 0.03, PhysMat.glow(0x51CF66, alpha: 0.9),
                      at: pv(0, 0.62, 0.22), to: g)
            let probe = b.cyl(0.035, 0.7, PhysMat.steel,
                              at: pv(0.42, 0.75, 0), rot: pv(0, 0, -0.5),
                              to: g)
            _ = b.sphere(0.07, PhysMat.glow(0xFF6B6B),
                         at: pv(0.59, 1.05, 0), to: g)
            _ = probe
            b.tick { t, _ in
                g.position.y = Float(0.01 * sin(t * 2.2))
            }
        case .waveString:
            _ = b.box(0.1, 0.8, 0.1, PhysMat.darkMetal, at: pv(-0.55, 0.45, 0),
                      to: g)
            _ = b.box(0.1, 0.8, 0.1, PhysMat.darkMetal, at: pv(0.55, 0.45, 0),
                      to: g)
            var dots: [SCNNode] = []
            for i in 0..<17 {
                dots.append(b.sphere(0.04, PhysMat.glow(0x22D3EE),
                                     at: pv(-0.55 + Double(i) * 0.069,
                                            0.85, 0), to: g))
            }
            _ = b.sphere(0.09, PhysMat.glow(0xFFD43B), at: pv(0, 0.85, 0),
                         to: g)
            b.tick { t, _ in
                for (i, dot) in dots.enumerated() {
                    let x = -0.55 + Double(i) * 0.069
                    dot.position.y = Float(
                        0.85 + 0.30 * sin(Double(i) / 16 * Double.pi)
                            * sin(t * 5.2))
                    dot.position.x = Float(x)
                }
            }
        case .instrument:
            _ = b.box(0.75, 0.62, 0.55,
                      PhysMat.pbr(0x2B4A73, roughness: 0.35, metalness: 0.4),
                      at: pv(0, 0.4, 0), chamfer: 0.05, to: g)
            _ = b.cyl(0.17, 0.04, PhysMat.whitePlastic,
                      at: pv(-0.16, 0.5, 0.29), rot: pv(Double.pi / 2, 0, 0),
                      to: g)
            _ = b.cyl(0.09, 0.12, PhysMat.brass, at: pv(0.2, 0.42, 0.3),
                      rot: pv(Double.pi / 2, 0, 0), to: g)
            _ = b.sphere(0.05, PhysMat.glow(0x51CF66), at: pv(0.2, 0.62, 0.29),
                         to: g)
        }
        return g
    }
}

// iOS 16 等价回落：#Preview 宏需 iOS 17 部署目标，改 PreviewProvider
struct PhysDiyView_Previews: PreviewProvider {
    static var previews: some View { PhysDiyView() }
}
