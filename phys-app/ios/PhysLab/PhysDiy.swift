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
                .padding(16)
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
                                Text(exp.goal)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                            .frame(width: 200, alignment: .leading)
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
                .padding(.vertical, 8)
                .background(selected ? Color.accentColor
                                     : Color(.secondarySystemGroupedBackground),
                            in: Capsule())
                .foregroundStyle(selected ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
    }

    private var experimentList: some View {
        VStack(spacing: 10) {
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
                            Text(exp.goal)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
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
        data.categories.first { $0.id == id }?.icon ?? "flask.fill"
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
    @State private var stepIndex = 0
    @State private var stepPlaying = false
    @State private var stepTimer: Timer? = nil

    private var correctCount: Int {
        experiment.slots.filter { slot in
            guard let oid = selections[slot.id] else { return false }
            return slot.options.first { $0.id == oid }?.correct == true
        }.count
    }
    private var allCorrect: Bool {
        correctCount == experiment.slots.count && !experiment.slots.isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                titleBlock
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
                ForEach(experiment.slots) { slot in
                    slotCard(slot)
                }
                conditionsCard
                microCard
                if !steps.isEmpty { stepsCard }
                revealCard
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(experiment.title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            for cond in experiment.conditions where conditionValues[cond.id] == nil {
                conditionValues[cond.id] = cond.defaultValue
            }
        }
        .onDisappear { stopSteps() }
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
            Text(experiment.goal).font(.subheadline).foregroundStyle(.secondary)
            Label(experiment.principle, systemImage: "lightbulb.fill")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // 深蓝台面 SceneKit：槽位器材块 + 选错粒子后果（冒烟/火花）
    private var benchScene: some View {
        VStack(spacing: 8) {
            PhysBenchSceneView(
                slotStates: experiment.slots.map { slot in
                    if let oid = selections[slot.id],
                       let opt = slot.options.first(where: { $0.id == oid }) {
                        return opt.correct ? .correct : .wrong(opt.effect)
                    }
                    return .empty
                },
                microMode: microMode,
                consequenceTick: consequenceTick)
                .frame(height: 230)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            Picker("视角", selection: $microMode) {
                Text("宏观台面").tag(false)
                Text(experiment.microView.kind == "field" ? "场视角" : "微观视角")
                    .tag(true)
            }
            .pickerStyle(.segmented)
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
            Text("「\(option.label)」——\(option.consequence)")
                .font(.subheadline)
            if showHintSlotIds.contains(slot.id) {
                Text(option.correctionHint)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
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
            Text(experiment.successText).font(.subheadline)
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
            Text(slot.prompt)
                .font(.caption).foregroundStyle(.secondary)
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
                Text(selected.consequence)
                    .font(.caption).foregroundStyle(.green)
            }
        }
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
            ForEach(experiment.conditions) { cond in
                conditionRow(cond)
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
                Text(cond.readout.formulaText)
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text("\(cond.readout.label) \(format(readout)) \(cond.readout.unit)")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(Color.accentColor)
                    .contentTransition(.numericText())
            }
            Text(cond.readout.note)
                .font(.caption2).foregroundStyle(.tertiary)
        }
    }

    // MARK: 微观 / 场视角

    private var microCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(experiment.microView.title,
                  systemImage: experiment.microView.kind == "field"
                    ? "waveform.path" : "atom")
                .font(.headline)
            Text(experiment.microView.description)
                .font(.subheadline).foregroundStyle(.secondary)
            ForEach(experiment.microView.entities) { entity in
                HStack(alignment: .top, spacing: 10) {
                    Circle().fill(entity.color)
                        .frame(width: 12, height: 12)
                        .padding(.top, 3)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(entity.label) · \(entity.role)")
                            .font(.subheadline.bold())
                        Text(entity.note)
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(entity.trajectory)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.tertiary)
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

    // MARK: 步骤动画播放器（实验室自动化叙事，无手）

    private var stepsCard: some View {
        let step = steps[min(stepIndex, steps.count - 1)]
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("步骤动画", systemImage: "play.rectangle.fill")
                    .font(.headline)
                Spacer()
                Text("\(min(stepIndex + 1, steps.count))/\(steps.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: Double(min(stepIndex + 1, steps.count)),
                         total: Double(steps.count))
            Text(step.title).font(.subheadline.bold())
            Text(step.description).font(.subheadline)
            Label(step.cameraHint, systemImage: "video.fill")
                .font(.caption).foregroundStyle(.secondary)
            Label("自动化：\(automationName(step.automation)) · 动作 \(step.action)",
                  systemImage: "gearshape.2.fill")
                .font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Button {
                    stepIndex = max(stepIndex - 1, 0)
                    PhysHaptics.tap()
                } label: {
                    Label("上一步", systemImage: "backward.fill")
                }
                .disabled(stepIndex == 0)
                Button {
                    stepPlaying ? stopSteps() : playSteps()
                } label: {
                    Label(stepPlaying ? "暂停" : "自动播放",
                          systemImage: stepPlaying ? "pause.fill" : "play.fill")
                }
                .buttonStyle(.borderedProminent)
                Button {
                    stepIndex = min(stepIndex + 1, steps.count - 1)
                    PhysHaptics.tap()
                } label: {
                    Label("下一步", systemImage: "forward.fill")
                }
                .disabled(stepIndex >= steps.count - 1)
            }
            .font(.subheadline)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 16))
    }

    private func playSteps() {
        stopSteps()
        stepPlaying = true
        if stepIndex >= steps.count - 1 { stepIndex = 0 }
        stepTimer = Timer.scheduledTimer(withTimeInterval: 2.6, repeats: true) { _ in
            DispatchQueue.main.async {
                if stepIndex < steps.count - 1 {
                    withAnimation { stepIndex += 1 }
                    PhysHaptics.tap()
                } else {
                    stopSteps()
                }
            }
        }
    }

    private func stopSteps() {
        stepTimer?.invalidate()
        stepTimer = nil
        stepPlaying = false
    }

    private func automationName(_ raw: String) -> String {
        switch raw {
        case "roboticArm": return "机械臂夹具"
        case "hoverTool": return "悬浮工具"
        default: return "器材自演"
        }
    }

    // MARK: 点揭晓问题

    private var revealCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("点一下才揭晓", systemImage: "questionmark.circle.fill")
                .font(.headline)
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
                            Text(pair.element.q)
                                .font(.subheadline.bold())
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName: revealed.contains(pair.offset)
                                  ? "eye.fill" : "eye.slash.fill")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                    if revealed.contains(pair.offset) {
                        Text(pair.element.a)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .padding(10)
                .background(Color(.tertiarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 12))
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
        case "readingAnomaly": return "gauge.with.dots.needle.33percent"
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

// MARK: - SceneKit 深蓝台面

enum PhysSlotState: Equatable {
    case empty
    case correct
    case wrong(String)
}

struct PhysBenchSceneView: UIViewRepresentable {
    var slotStates: [PhysSlotState]
    var microMode: Bool
    var consequenceTick: Int

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.allowsCameraControl = true
        view.autoenablesDefaultLighting = true
        view.antialiasingMode = .multisampling4X
        view.backgroundColor = UIColor(red: 0.03, green: 0.08, blue: 0.20,
                                       alpha: 1)
        view.scene = buildScene()
        context.coordinator.lastSignature = signature
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        guard context.coordinator.lastSignature != signature else { return }
        context.coordinator.lastSignature = signature
        view.scene = buildScene()
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var lastSignature = ""
    }

    private var signature: String {
        slotStates.map { "\($0)" }.joined(separator: ",")
            + "|\(microMode)|\(consequenceTick)"
    }

    private func buildScene() -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = UIColor(red: 0.03, green: 0.08,
                                            blue: 0.20, alpha: 1)

        // 相机
        let camera = SCNCamera()
        camera.fieldOfView = 46
        let cameraNode = SCNNode()
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 4.6, 7.2)
        cameraNode.look(at: SCNVector3(0, 0.2, 0))
        scene.rootNode.addChildNode(cameraNode)

        // 主光 + 环境光（深蓝实验室氛围，不锁界面暗色）
        let key = SCNLight()
        key.type = .directional
        key.intensity = 900
        key.color = UIColor.white
        let keyNode = SCNNode()
        keyNode.light = key
        keyNode.position = SCNVector3(4, 8, 5)
        keyNode.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(keyNode)

        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.intensity = 320
        ambient.color = UIColor(red: 0.55, green: 0.70, blue: 1.0, alpha: 1)
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        // 深蓝台面
        let bench = SCNBox(width: 7.4, height: 0.28, length: 3.4,
                           chamferRadius: 0.08)
        bench.firstMaterial?.diffuse.contents =
            UIColor(red: 0.05, green: 0.16, blue: 0.38, alpha: 1)
        bench.firstMaterial?.metalness.contents = 0.25
        bench.firstMaterial?.roughness.contents = 0.45
        let benchNode = SCNNode(geometry: bench)
        benchNode.position = SCNVector3(0, -0.14, 0)
        scene.rootNode.addChildNode(benchNode)

        // 台面网格线（发光刻度感）
        for i in -3...3 {
            let line = SCNBox(width: 0.02, height: 0.012, length: 3.2,
                              chamferRadius: 0)
            line.firstMaterial?.diffuse.contents =
                UIColor(red: 0.25, green: 0.55, blue: 0.95, alpha: 1)
            line.firstMaterial?.emission.contents =
                UIColor(red: 0.10, green: 0.30, blue: 0.70, alpha: 1)
            let node = SCNNode(geometry: line)
            node.position = SCNVector3(Float(i), 0.006, 0)
            scene.rootNode.addChildNode(node)
        }

        // 槽位器材块：空=半透明框，正确=青绿发光，选错=红色+粒子后果
        let count = max(slotStates.count, 1)
        let spacing: Float = min(1.45, 6.4 / Float(count))
        let startX = -spacing * Float(count - 1) / 2
        for (index, state) in slotStates.enumerated() {
            let x = startX + spacing * Float(index)
            let node = apparatusNode(state: state, microMode: microMode)
            node.position = SCNVector3(x, 0, 0)
            scene.rootNode.addChildNode(node)
            if case .wrong(let effect) = state {
                let particles = consequenceParticles(effect: effect)
                particles.position = SCNVector3(x, 1.15, 0)
                scene.rootNode.addChildNode(particles)
            }
        }

        // 微观/场视角：漂浮粒子层 + 场线弧
        if microMode {
            for i in 0..<26 {
                let sphere = SCNSphere(radius: 0.055)
                let palette: [UIColor] = [
                    UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 1),
                    UIColor(red: 0.96, green: 0.62, blue: 0.04, alpha: 1),
                    UIColor(red: 0.20, green: 0.83, blue: 0.60, alpha: 1)
                ]
                sphere.firstMaterial?.diffuse.contents = palette[i % palette.count]
                sphere.firstMaterial?.emission.contents = palette[i % palette.count]
                let node = SCNNode(geometry: sphere)
                let angle = Double(i) * 2.39996
                node.position = SCNVector3(Float(cos(angle) * 2.6),
                                           Float(0.9 + 0.55 * sin(Double(i) * 1.7)),
                                           Float(sin(angle) * 1.15))
                let drift = CABasicAnimation(keyPath: "position.y")
                drift.fromValue = node.position.y - 0.12
                drift.toValue = node.position.y + 0.12
                drift.duration = 1.4 + Double(i % 5) * 0.22
                drift.autoreverses = true
                drift.repeatCount = .infinity
                node.addAnimation(drift, forKey: "drift")
                scene.rootNode.addChildNode(node)
            }
        }
        return scene
    }

    private func apparatusNode(state: PhysSlotState,
                               microMode: Bool) -> SCNNode {
        let group = SCNNode()
        let bodyColor: UIColor
        let emission: UIColor
        let alpha: CGFloat
        switch state {
        case .empty:
            bodyColor = UIColor(red: 0.35, green: 0.55, blue: 0.85, alpha: 1)
            emission = UIColor.black
            alpha = 0.35
        case .correct:
            bodyColor = UIColor(red: 0.10, green: 0.72, blue: 0.55, alpha: 1)
            emission = UIColor(red: 0.02, green: 0.35, blue: 0.25, alpha: 1)
            alpha = 1
        case .wrong:
            bodyColor = UIColor(red: 0.85, green: 0.25, blue: 0.22, alpha: 1)
            emission = UIColor(red: 0.45, green: 0.05, blue: 0.03, alpha: 1)
            alpha = 1
        }
        // 底座
        let base = SCNCylinder(radius: 0.34, height: 0.10)
        base.firstMaterial?.diffuse.contents = bodyColor
        base.firstMaterial?.transparency = alpha
        let baseNode = SCNNode(geometry: base)
        baseNode.position = SCNVector3(0, 0.05, 0)
        group.addChildNode(baseNode)
        // 器材主体（烧瓶式圆柱+球腔的抽象实验器材）
        let flask = SCNSphere(radius: 0.30)
        flask.firstMaterial?.diffuse.contents = bodyColor
        flask.firstMaterial?.emission.contents = emission
        flask.firstMaterial?.transparency = alpha
        flask.firstMaterial?.metalness.contents = 0.15
        flask.firstMaterial?.roughness.contents = 0.30
        let flaskNode = SCNNode(geometry: flask)
        flaskNode.position = SCNVector3(0, 0.42, 0)
        group.addChildNode(flaskNode)
        let neck = SCNCylinder(radius: 0.10, height: 0.42)
        neck.firstMaterial?.diffuse.contents = bodyColor
        neck.firstMaterial?.transparency = alpha
        let neckNode = SCNNode(geometry: neck)
        neckNode.position = SCNVector3(0, 0.86, 0)
        group.addChildNode(neckNode)
        if case .wrong = state {
            // 选错器材倾斜抖动
            group.eulerAngles.z = 0.10
            let shake = CABasicAnimation(keyPath: "eulerAngles.z")
            shake.fromValue = -0.08
            shake.toValue = 0.12
            shake.duration = 0.09
            shake.autoreverses = true
            shake.repeatCount = 6
            group.addAnimation(shake, forKey: "consequenceShake")
        }
        if microMode {
            group.opacity = 0.55
        }
        return group
    }

    /// 后果粒子：冒烟（灰）/ 短路火花（橙黄）/ 读数异常（青色闪烁）
    private func consequenceParticles(effect: String) -> SCNNode {
        let node = SCNNode()
        let system = SCNParticleSystem()
        system.birthRate = 90
        system.particleLifeSpan = 1.1
        system.particleSize = 0.09
        system.particleVelocity = 1.1
        system.particleVelocityVariation = 0.5
        system.spreadingAngle = 42
        system.emitterShape = SCNSphere(radius: 0.12)
        switch effect {
        case "spark", "shortCircuit":
            system.particleColor = UIColor(red: 1.0, green: 0.62,
                                           blue: 0.10, alpha: 1)
            system.particleVelocity = 2.2
            system.particleLifeSpan = 0.45
            system.birthRate = 160
        case "readingAnomaly", "blur", "dimLight":
            system.particleColor = UIColor(red: 0.35, green: 0.85,
                                           blue: 1.0, alpha: 0.9)
            system.particleVelocity = 0.55
        case "overflow", "splash":
            system.particleColor = UIColor(red: 0.30, green: 0.65,
                                           blue: 1.0, alpha: 0.9)
            system.particleVelocity = 1.5
        default: // smoke / heatGlow / shake / tilt / noMotion
            system.particleColor = UIColor(white: 0.55, alpha: 0.75)
            system.particleSize = 0.16
            system.particleVelocity = 0.75
        }
        node.addParticleSystem(system)
        return node
    }
}

#Preview {
    PhysDiyView()
}
