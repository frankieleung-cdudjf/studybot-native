import SwiftUI
import SceneKit
import UIKit

// MARK: - DIY 实验台 + 宏观/微观双世界（可上手操作，不是看视频）
//
// 数据契约：Resources/diy-lab.json（集成线放入；缺失/损坏不崩，内置兜底生成）
//   {version, categories:[{id,name,icon,tagline,experimentCategory,diyTitle,diyIntro}],
//    experiments:{expId:{categoryId, micro:{title,equation,latticeLabel,
//      particles:[{id,label,role,colorHex,charge,fromLabel,toLabel,trajectory,note}]},
//      reveal:[{q,a}],
//      diy:{slots:[{id,label,options:[{id,label,correct,feedback}]}],
//           conditions:[{id,label,unit,min,max,defaultValue,step}],
//           successText,failHint}}}}
// trajectory: toCathode / toAnode / dissolve / precipitate / gasUp /
//             diffuse / electronWire / react
// 交互语言：大类 DIY 搭装置、选错给反馈不给答案、错误组合演出后果、
// 宏观烧杯 ↔ 微观晶格/离子世界一键推近切换、粒子带身份标签与轨迹拖尾、
// 「阴极？」式问题点一下才揭晓、电化学充/放电与断开导线一点就换。

// MARK: - 数据模型（容错解码：字段缺失/类型漂移用默认值，整表不崩）

private extension KeyedDecodingContainer {
    func diyString(_ key: Key) -> String {
        if let v = (try? decodeIfPresent(String.self, forKey: key)) ?? nil { return v }
        if let v = (try? decodeIfPresent(Int.self, forKey: key)) ?? nil { return String(v) }
        if let v = (try? decodeIfPresent(Double.self, forKey: key)) ?? nil {
            return v == v.rounded() ? String(Int(v)) : String(v)
        }
        return ""
    }
    func diyDouble(_ key: Key, fallback: Double = 0) -> Double {
        if let v = (try? decodeIfPresent(Double.self, forKey: key)) ?? nil { return v }
        if let s = (try? decodeIfPresent(String.self, forKey: key)) ?? nil,
           let v = Double(s) { return v }
        return fallback
    }
    func diyBool(_ key: Key) -> Bool {
        if let v = (try? decodeIfPresent(Bool.self, forKey: key)) ?? nil { return v }
        if let v = (try? decodeIfPresent(Int.self, forKey: key)) ?? nil { return v != 0 }
        return false
    }
}

struct DiyCategory: Identifiable, Hashable, Decodable {
    var id: String
    var name: String
    var icon: String
    var tagline: String
    /// 对应 chem-data experiments.category 原文
    var experimentCategory: String
    var diyTitle: String
    var diyIntro: String

    enum CodingKeys: String, CodingKey {
        case id, name, icon, tagline, experimentCategory, diyTitle, diyIntro
    }
    init(id: String, name: String, icon: String, tagline: String,
         experimentCategory: String, diyTitle: String, diyIntro: String) {
        self.id = id; self.name = name; self.icon = icon; self.tagline = tagline
        self.experimentCategory = experimentCategory
        self.diyTitle = diyTitle; self.diyIntro = diyIntro
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = c.diyString(.name)
        experimentCategory = c.diyString(.experimentCategory).isEmpty
            ? name : c.diyString(.experimentCategory)
        id = c.diyString(.id).isEmpty ? experimentCategory : c.diyString(.id)
        icon = chemSymbol(c.diyString(.icon).isEmpty ? "flask.fill" : c.diyString(.icon))
        tagline = c.diyString(.tagline)
        diyTitle = c.diyString(.diyTitle).isEmpty ? "\(name) DIY" : c.diyString(.diyTitle)
        diyIntro = c.diyString(.diyIntro)
    }
}

struct DiyParticle: Identifiable, Hashable, Decodable {
    var id: String
    var label: String          // 身份标签，如 Zn²⁺ / H⁺ / SO₄²⁻ / e⁻
    var role: String
    var colorHex: String
    var charge: String
    var fromLabel: String
    var toLabel: String
    var trajectory: String
    var note: String

    enum CodingKeys: String, CodingKey {
        case id, label, role, colorHex, charge, fromLabel, toLabel, trajectory, note
    }
    init(id: String, label: String, role: String = "", colorHex: String = "",
         charge: String = "", fromLabel: String = "", toLabel: String = "",
         trajectory: String = "diffuse", note: String = "") {
        self.id = id; self.label = label; self.role = role
        self.colorHex = colorHex; self.charge = charge
        self.fromLabel = fromLabel; self.toLabel = toLabel
        self.trajectory = trajectory; self.note = note
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        label = c.diyString(.label)
        id = c.diyString(.id).isEmpty ? label : c.diyString(.id)
        role = c.diyString(.role)
        colorHex = c.diyString(.colorHex)
        charge = c.diyString(.charge)
        fromLabel = c.diyString(.fromLabel)
        toLabel = c.diyString(.toLabel)
        trajectory = c.diyString(.trajectory).isEmpty
            ? "diffuse" : c.diyString(.trajectory)
        note = c.diyString(.note)
    }
    /// 颜色解析：#RRGGBB / RRGGBB / 空 → 按轨迹给默认色
    var uiColorValue: UIColor {
        let hex = colorHex.trimmingCharacters(in: CharacterSet(charactersIn: "# "))
        if let v = UInt32(hex, radix: 16), hex.count >= 6 {
            return uiColor(v)
        }
        switch trajectory {
        case "electronWire": return uiColor(Chem3D.amberHex)
        case "toCathode": return uiColor(0x38BDF8)
        case "toAnode": return uiColor(0xF87171)
        case "gasUp": return uiColor(0xA7F3D0)
        case "precipitate": return uiColor(0xFDE68A)
        case "dissolve": return uiColor(0x93C5FD)
        default: return uiColor(Chem3D.mintHex)
        }
    }
}

struct DiyMicro: Hashable, Decodable {
    var title: String
    var equation: String
    var latticeLabel: String
    var particles: [DiyParticle]

    enum CodingKeys: String, CodingKey { case title, equation, latticeLabel, particles }
    init(title: String, equation: String, latticeLabel: String,
         particles: [DiyParticle]) {
        self.title = title; self.equation = equation
        self.latticeLabel = latticeLabel; self.particles = particles
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = c.diyString(.title)
        equation = c.diyString(.equation)
        latticeLabel = c.diyString(.latticeLabel)
        particles = (try? c.decodeIfPresent([DiyParticle].self, forKey: .particles))
            ?? nil ?? []
    }
}

struct DiyReveal: Identifiable, Hashable, Decodable {
    var q: String
    var a: String
    var id: String { q }
    enum CodingKeys: String, CodingKey { case q, a, question, answer }
    init(q: String, a: String) { self.q = q; self.a = a }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        q = c.diyString(.q).isEmpty ? c.diyString(.question) : c.diyString(.q)
        a = c.diyString(.a).isEmpty ? c.diyString(.answer) : c.diyString(.a)
    }
}

struct DiyOption: Identifiable, Hashable, Decodable {
    var id: String
    var label: String
    var correct: Bool
    var feedback: String
    enum CodingKeys: String, CodingKey { case id, label, correct, feedback }
    init(id: String, label: String, correct: Bool, feedback: String) {
        self.id = id; self.label = label; self.correct = correct
        self.feedback = feedback
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        label = c.diyString(.label)
        id = c.diyString(.id).isEmpty ? label : c.diyString(.id)
        correct = c.diyBool(.correct)
        feedback = c.diyString(.feedback)
    }
}

struct DiySlot: Identifiable, Hashable, Decodable {
    var id: String
    var label: String
    var options: [DiyOption]
    enum CodingKeys: String, CodingKey { case id, label, options }
    init(id: String, label: String, options: [DiyOption]) {
        self.id = id; self.label = label; self.options = options
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        label = c.diyString(.label)
        id = c.diyString(.id).isEmpty ? label : c.diyString(.id)
        options = (try? c.decodeIfPresent([DiyOption].self, forKey: .options))
            ?? nil ?? []
    }
}

struct DiyCondition: Identifiable, Hashable, Decodable {
    var id: String
    var label: String
    var unit: String
    var min: Double
    var max: Double
    var defaultValue: Double
    var step: Double
    enum CodingKeys: String, CodingKey {
        case id, label, unit, min, max, defaultValue, step
        case defaultAlt = "default"
    }
    init(id: String, label: String, unit: String, min: Double, max: Double,
         defaultValue: Double, step: Double) {
        self.id = id; self.label = label; self.unit = unit
        self.min = min; self.max = max
        self.defaultValue = defaultValue; self.step = step
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        label = c.diyString(.label)
        id = c.diyString(.id).isEmpty ? label : c.diyString(.id)
        unit = c.diyString(.unit)
        min = c.diyDouble(.min)
        max = c.diyDouble(.max, fallback: 100)
        if max <= min { max = min + 1 }
        defaultValue = c.diyDouble(.defaultValue,
                                   fallback: c.diyDouble(.defaultAlt,
                                                         fallback: (min + max) / 2))
        defaultValue = Swift.min(Swift.max(defaultValue, min), max)
        step = c.diyDouble(.step)
    }
    var valueText: (Double) -> String {
        { v in
            let num = v == v.rounded() ? String(format: "%.0f", v)
                : String(format: "%.2f", v)
            return unit.isEmpty ? num : "\(num) \(unit)"
        }
    }
}

struct DiyBuild: Hashable, Decodable {
    var slots: [DiySlot]
    var conditions: [DiyCondition]
    var successText: String
    var failHint: String
    enum CodingKeys: String, CodingKey { case slots, conditions, successText, failHint }
    init(slots: [DiySlot], conditions: [DiyCondition],
         successText: String, failHint: String) {
        self.slots = slots; self.conditions = conditions
        self.successText = successText; self.failHint = failHint
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        slots = (try? c.decodeIfPresent([DiySlot].self, forKey: .slots)) ?? nil ?? []
        conditions = (try? c.decodeIfPresent([DiyCondition].self, forKey: .conditions))
            ?? nil ?? []
        successText = c.diyString(.successText)
        failHint = c.diyString(.failHint)
    }
}

struct DiyExperimentData: Hashable, Decodable {
    var categoryId: String
    var micro: DiyMicro?
    var reveal: [DiyReveal]
    var diy: DiyBuild?
    enum CodingKeys: String, CodingKey { case categoryId, micro, reveal, diy }
    init(categoryId: String = "", micro: DiyMicro? = nil,
         reveal: [DiyReveal] = [], diy: DiyBuild? = nil) {
        self.categoryId = categoryId; self.micro = micro
        self.reveal = reveal; self.diy = diy
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        categoryId = c.diyString(.categoryId)
        micro = (try? c.decodeIfPresent(DiyMicro.self, forKey: .micro)) ?? nil
        reveal = (try? c.decodeIfPresent([DiyReveal].self, forKey: .reveal))
            ?? nil ?? []
        diy = (try? c.decodeIfPresent(DiyBuild.self, forKey: .diy)) ?? nil
    }
}

struct DiyLabData: Decodable {
    var version: Int = 0
    var categories: [DiyCategory] = []
    var experiments: [String: DiyExperimentData] = [:]
    enum CodingKeys: String, CodingKey { case version, categories, experiments }
    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = Int(c.diyDouble(.version))
        categories = (try? c.decodeIfPresent([DiyCategory].self, forKey: .categories))
            ?? nil ?? []
        experiments = (try? c.decodeIfPresent(
            [String: DiyExperimentData].self, forKey: .experiments)) ?? nil ?? [:]
    }
}

// MARK: - 数据仓库（diy-lab.json 优先，缺失走内置兜底，永不崩）

enum DiyLabStore {
    /// 载入结果：nil = 文件缺失/损坏，UI 与生成器走内置兜底
    static let loaded: DiyLabData? = load()
    static var isUsingBundledData: Bool { loaded != nil }

    private static func load() -> DiyLabData? {
        for sub in [nil, "Resources"] as [String?] {
            if let url = Bundle.main.url(forResource: "diy-lab",
                                         withExtension: "json",
                                         subdirectory: sub),
               let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode(DiyLabData.self, from: data) {
                return decoded
            }
        }
        return nil
    }

    /// 七大类（数据文件有则用文件，缺失用内置；顺序固定与课本大类一致）
    static var categories: [DiyCategory] {
        if let cats = loaded?.categories, !cats.isEmpty { return cats }
        return fallbackCategories
    }

    static let fallbackCategories: [DiyCategory] = [
        DiyCategory(id: "prep", name: "物质制备与提纯", icon: chemSymbol("flask.fill"),
                    tagline: "蒸馏 · 萃取 · 结晶，自己搭制备装置",
                    experimentCategory: "物质制备与提纯",
                    diyTitle: "制备工坊 DIY",
                    diyIntro: "选对发生装置与收集方式，把目标物质一步步做出来。"),
        DiyCategory(id: "principle", name: "反应原理", icon: chemSymbol("scale.3d"),
                    tagline: "速率 · 平衡 · 热效应，调条件看走向",
                    experimentCategory: "反应原理",
                    diyTitle: "原理实验室 DIY",
                    diyIntro: "改浓度、温度与压强，亲手把平衡推向你想要的方向。"),
        DiyCategory(id: "organic", name: "有机实验", icon: "leaf.fill",
                    tagline: "乙醇 · 乙酸 · 银镜，官能团的舞台",
                    experimentCategory: "有机实验",
                    diyTitle: "有机合成 DIY",
                    diyIntro: "选对试剂与条件，让官能团按你的设计转化。"),
        DiyCategory(id: "properties", name: "性质探究", icon: "magnifyingglass",
                    tagline: "酸碱 · 氧化还原，现象自己验证",
                    experimentCategory: "性质探究",
                    diyTitle: "性质探究 DIY",
                    diyIntro: "先预测现象，再选试剂验证——错了也会演出后果。"),
        DiyCategory(id: "identify", name: "检验鉴别", icon: "checkmark.shield.fill",
                    tagline: "离子检验 · 气体鉴别，一锤定音",
                    experimentCategory: "检验鉴别",
                    diyTitle: "鉴别台 DIY",
                    diyIntro: "选对检验试剂与顺序，别让干扰离子抢了戏。"),
        DiyCategory(id: "quantitative", name: "定量测定", icon: "ruler.fill",
                    tagline: "滴定 · 量热，数据自己测出来",
                    experimentCategory: "定量测定",
                    diyTitle: "定量测定 DIY",
                    diyIntro: "选对仪器与指示剂，把误差控制在你手里。"),
        DiyCategory(id: "electro", name: "电化学", icon: "bolt.fill",
                    tagline: "原电池 · 电解池，电子流向看得见",
                    experimentCategory: "电化学",
                    diyTitle: "电化学 DIY",
                    diyIntro: "搭电极、接导线、切充放电——谁先放电，点开才揭晓。"),
    ]

    static func data(for item: Experiment) -> DiyExperimentData? {
        loaded?.experiments[item.id]
    }

    /// 微观数据解析：diy-lab.json 有则用文件，缺失按模板/现象兜底生成
    static func resolvedMicro(for item: Experiment,
                              config: ExperimentSceneConfig,
                              equation: String) -> DiyMicro {
        if let micro = data(for: item)?.micro, !micro.particles.isEmpty {
            return micro
        }
        return DiyFallback.micro(for: item, config: config, equation: equation)
    }
    /// 点揭晓解析：文件优先，缺失兜底
    static func resolvedReveal(for item: Experiment,
                               config: ExperimentSceneConfig) -> [DiyReveal] {
        if let reveal = data(for: item)?.reveal, !reveal.isEmpty {
            return reveal
        }
        return DiyFallback.reveal(for: item, config: config)
    }

    /// 是否电化学实验（充/放电与导线开关适用）
    static func isElectro(_ item: Experiment, config: ExperimentSceneConfig) -> Bool {
        item.category == "电化学"
            || config.template == "galvanic" || config.template == "electrolysis"
    }
    /// 反接切换的叫法：蓄电池充/放电、电解正/反接、原电池放电/反接充电
    static func reverseLabels(for item: Experiment,
                              config: ExperimentSceneConfig) -> (normal: String, reversed: String) {
        if item.name.contains("蓄电池") || item.name.contains("充放电") {
            return ("放电", "充电")
        }
        if config.template == "electrolysis" { return ("正接", "反接") }
        return ("放电", "反接充电")
    }
}

// MARK: - 内置兜底生成（diy-lab.json 缺失/某实验缺条目时，111 实验全可玩）

enum DiyFallback {
    /// 确定性伪随机（同实验每次选项顺序一致，不随刷新跳动）
    private static func seededShuffle<T>(_ items: [T], seed: String) -> [T] {
        var state = seed.unicodeScalars.reduce(UInt64(1469598103934665603)) {
            ($0 ^ UInt64($1.value)) &* 1099511628211
        }
        var out = items
        guard out.count > 1 else { return out }
        for i in stride(from: out.count - 1, through: 1, by: -1) {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            let j = Int((state >> 33) % UInt64(i + 1))
            out.swapAt(i, j)
        }
        return out
    }

    /// 微观兜底：按模板/现象生成带身份粒子（电化学给真实离子身份）
    static func micro(for item: Experiment, config: ExperimentSceneConfig,
                      equation: String) -> DiyMicro {
        let particles: [DiyParticle]
        let lattice: String
        switch config.template {
        case "galvanic":
            lattice = "金属晶格 · 溶液离子"
            particles = [
                DiyParticle(id: "e", label: "e⁻", role: "电子", colorHex: "#F59E0B",
                            charge: "-1", fromLabel: "负极金属片", toLabel: "正极金属片",
                            trajectory: "electronWire",
                            note: "电子经外电路导线由负极流向正极"),
                DiyParticle(id: "cation", label: "阳离子", role: "溶液阳离子",
                            colorHex: "#38BDF8", charge: "+",
                            fromLabel: "溶液", toLabel: "正极表面",
                            trajectory: "toCathode",
                            note: "阳离子向正极迁移并得电子"),
                DiyParticle(id: "anion", label: "阴离子", role: "溶液阴离子",
                            colorHex: "#F87171", charge: "-",
                            fromLabel: "溶液", toLabel: "负极表面",
                            trajectory: "toAnode",
                            note: "阴离子向负极迁移，维持溶液电中性"),
                DiyParticle(id: "dissolve", label: "金属离子", role: "负极溶解",
                            colorHex: "#93C5FD", charge: "+",
                            fromLabel: "负极晶格", toLabel: "溶液",
                            trajectory: "dissolve",
                            note: "负极金属失电子，离子离开晶格进入溶液"),
            ]
        case "electrolysis":
            lattice = "电极表面 · 电解质溶液"
            particles = [
                DiyParticle(id: "e", label: "e⁻", role: "电子", colorHex: "#F59E0B",
                            charge: "-1", fromLabel: "电源负极", toLabel: "阴极",
                            trajectory: "electronWire",
                            note: "电源把电子泵向阴极"),
                DiyParticle(id: "cation", label: "阳离子", role: "溶液阳离子",
                            colorHex: "#38BDF8", charge: "+",
                            fromLabel: "溶液", toLabel: "阴极表面",
                            trajectory: "toCathode",
                            note: "阳离子移向阴极，得电子被还原"),
                DiyParticle(id: "anion", label: "阴离子", role: "溶液阴离子",
                            colorHex: "#F87171", charge: "-",
                            fromLabel: "溶液", toLabel: "阳极表面",
                            trajectory: "toAnode",
                            note: "阴离子移向阳极，失电子被氧化"),
            ]
        default:
            lattice = "固体表面晶格 · 溶液"
            var list = [
                DiyParticle(id: "reactant", label: "反应粒子", role: config.particleLabel,
                            colorHex: "#5EEAD4", fromLabel: "溶液", toLabel: "反应界面",
                            trajectory: "react",
                            note: config.particleLabel),
                DiyParticle(id: "diffuse", label: "溶剂分子", role: "溶剂",
                            colorHex: "#7DD3FC", fromLabel: "溶液", toLabel: "溶液",
                            trajectory: "diffuse",
                            note: "溶剂分子热运动，携带反应粒子扩散"),
            ]
            switch config.phenomenon {
            case "bubbles":
                list.append(DiyParticle(id: "gas", label: "气体分子", role: "生成气体",
                                        colorHex: "#A7F3D0", fromLabel: "反应界面",
                                        toLabel: "液面", trajectory: "gasUp",
                                        note: "气体分子聚集成气泡上升逸出"))
            case "precipitate", "crystals", "mirror":
                list.append(DiyParticle(id: "solid", label: "沉淀微粒", role: "生成固体",
                                        colorHex: "#FDE68A", fromLabel: "溶液",
                                        toLabel: "晶格表面", trajectory: "precipitate",
                                        note: "离子结合成难溶微粒，沉降并长大"))
            case "flameColor":
                list.append(DiyParticle(id: "flame", label: "激发态原子", role: "焰色",
                                        colorHex: "#FDBA74", fromLabel: "火焰",
                                        toLabel: "火焰", trajectory: "gasUp",
                                        note: "电子跃迁回基态时发光，呈特征焰色"))
            default:
                list.append(DiyParticle(id: "product", label: "生成粒子", role: "产物",
                                        colorHex: "#C4B5FD", fromLabel: "反应界面",
                                        toLabel: "溶液", trajectory: "dissolve",
                                        note: "产物粒子离开界面扩散到溶液中"))
            }
            particles = list
        }
        return DiyMicro(
            title: "\(item.name) · 微观世界",
            equation: equation.isEmpty ? config.particleLabel : equation,
            latticeLabel: lattice, particles: particles)
    }

    /// 点揭晓兜底：电化学问电极、其余问现象/原理（答案取实验数据，不编造）
    static func reveal(for item: Experiment,
                       config: ExperimentSceneConfig) -> [DiyReveal] {
        if DiyLabStore.isElectro(item, config: config) {
            let electrolysis = config.template == "electrolysis"
            return [
                DiyReveal(q: electrolysis ? "阴极？" : "负极？",
                           a: electrolysis
                               ? "与电源负极相连的电极是阴极，阳离子在这里得电子被还原。"
                               : "失电子、发生氧化反应的一极是负极，电子从这里经导线流出。"),
                DiyReveal(q: electrolysis ? "阳极？" : "正极？",
                           a: electrolysis
                               ? "与电源正极相连的电极是阳极，阴离子（或电极本身）在这里失电子被氧化。"
                               : "得电子、发生还原反应的一极是正极，电子经导线流入这里。"),
                DiyReveal(q: "谁先放电？",
                           a: "看放电顺序：阳离子氧化性越强越先在阴极得电子，阴离子还原性越强越先在阳极失电子；活泼金属阳极本身优先溶解。"),
            ]
        }
        var out: [DiyReveal] = []
        if !item.phenomena.isEmpty {
            out.append(DiyReveal(q: "会看到什么现象？", a: item.phenomena))
        }
        if !item.principle.isEmpty {
            out.append(DiyReveal(q: "原理一句话？", a: item.principle))
        }
        if let point = item.examPoints.first {
            out.append(DiyReveal(q: "高考最爱考哪一点？", a: point))
        }
        return out
    }

    /// DIY 搭建兜底：主装置 + 关键器材两槽（正确项取真实仪器清单，
    /// 干扰项给通用错误选择与反馈），条件取场景可调参数
    static func build(for item: Experiment,
                      config: ExperimentSceneConfig) -> DiyBuild {
        let names = item.apparatus.isEmpty ? ["烧杯", "试管", "酒精灯"] : item.apparatus
        let main = names.first ?? "烧杯"
        let key = names.dropFirst().first ?? "试管"
        let distractors = ["量筒（直接加热）", "容量瓶（作反应器）", "敞口蒸发皿（收集气体）",
                           "普通漏斗（代替分液漏斗）", "木塞（代替磨口塞）"]
            .filter { !$0.hasPrefix(main) && !$0.hasPrefix(key) }
        func slot(id: String, label: String, correct: String,
                  wrong: [String], seed: String) -> DiySlot {
            var options = [DiyOption(id: "\(id)-ok", label: correct, correct: true,
                                     feedback: "选对了，继续把装置搭完。")]
            for (i, w) in wrong.enumerated() {
                options.append(DiyOption(
                    id: "\(id)-w\(i)", label: w, correct: false,
                    feedback: "想想这个实验的目的与安全要求——它替代不了「\(label)」该起的作用。"))
            }
            return DiySlot(id: id, label: label,
                           options: seededShuffle(options, seed: seed))
        }
        let slots = [
            slot(id: "main", label: "主反应装置", correct: main,
                 wrong: Array(distractors.prefix(3)), seed: item.id + "main"),
            slot(id: "key", label: "关键器材", correct: key,
                 wrong: Array(distractors.dropFirst().prefix(3)), seed: item.id + "key"),
        ]
        let condition = DiyCondition(
            id: "param", label: config.paramName, unit: config.paramUnit,
            min: config.paramMin, max: config.paramMax,
            defaultValue: config.paramDefault,
            step: (config.paramMax - config.paramMin) / 50)
        return DiyBuild(
            slots: slots, conditions: [condition],
            successText: item.conclusion.isEmpty
                ? "装置搭建正确，反应按预期进行。" : item.conclusion,
            failHint: "装置有问题：对照实验目的检查主反应装置与关键器材，再重新开始。")
    }
}

// MARK: - 宏观 / 微观舞台（实验 3D 页与 DIY 页共用）

enum LabViewMode: String, CaseIterable {
    case macro, micro
    var label: String { self == .macro ? "宏观装置" : "微观世界" }
    var icon: String { self == .macro ? chemSymbol("flask.fill") : "atom" }
}

/// 3D 舞台卡：分段开关一键切换宏观装置 ↔ 微观晶格/离子世界，
/// 切换带推近缩放 + 淡入（微观相机另有 dolly 推近动画），不是硬切。
/// 钻进视角（慢工线 B）：左侧「钻进锌片/钻进铜片」按钮与电极标签芯片
/// 「锌片 钻进去›」可点（微观 3D 电极标签牌本身也可点），相机推近穿过
/// 玻璃落到电极表面；「返回宏观」反向拉回。与分段开关、全屏、快进/
/// 换一杯/重新开始（resetToken）互不冲突：过渡中禁用分段与按钮，
/// reset 取消钻进回全景。舞台恒为深色 CG 场景，页面 chrome 随外观。
struct DiyStageCard: View {
    var item: Experiment
    var config: ExperimentSceneConfig
    var micro: DiyMicro
    @Binding var mode: LabViewMode
    var progress: Double
    var activeIndex: Int = 0
    var showLabels: Bool = true
    var autoRotate: Bool = false
    var amount: Double = 15
    var paramValue: Double = 0
    var resetToken: Int = 0
    var isActive: Bool = true
    var electroReversed: Bool = false
    var wireConnected: Bool = true
    var microSpeed: Double = 1
    var height: CGFloat = 400
    @Environment(\.horizontalSizeClass) private var sizeClass
    /// iPad regular 舞台放大；compact 保持原高
    private var stageHeight: CGFloat {
        sizeClass == .regular ? max(height, 580) : height
    }
    /// 宏观模式底部右侧附加信息（如步骤指示）
    var stepText: String? = nil

    // 钻进状态（本卡持有，微观控制器执行相机路径并回报考阶段）
    @State private var diveTarget: DiveTarget? = nil
    @State private var divePhase: DivePhase = .idle
    @State private var pendingReturnToMacro = false

    private var divePlan: DivePlan {
        DiveResolver.plan(item: item, config: config, micro: micro)
    }
    private var isDiveTransitioning: Bool {
        divePhase == .divingIn || divePhase == .divingOut
    }
    private var divedInfo: DiveTargetInfo? {
        diveTarget.flatMap { divePlan.info(for: $0) }
    }

    private var modeBinding: Binding<LabViewMode> {
        Binding(get: { mode },
                set: { newValue in
                    // 已钻进时点「宏观装置」= 返回宏观（先拉回再切回，
                    // 不硬切）；过渡中分段禁用，不会走到这里
                    if newValue == .macro, divePhase == .dived {
                        returnToMacro()
                        return
                    }
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) {
                        mode = newValue
                    }
                })
    }

    /// 钻进某目标：宏观下点击自动切微观并推近穿玻璃；已钻进一极时
    /// 点击另一极横移钻进（相机抬高拉回再推入另一表面）
    private func dive(to target: DiveTarget) {
        guard !isDiveTransitioning, diveTarget != target else { return }
        pendingReturnToMacro = false
        divePhase = .divingIn
        diveTarget = target
        if mode == .macro {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) {
                mode = .micro
            }
        }
    }

    /// 返回宏观：相机反向拉回全景后切回宏观装置（阶段回调里完成切换）
    private func returnToMacro() {
        guard divePhase == .dived else { return }
        pendingReturnToMacro = true
        divePhase = .divingOut
        diveTarget = nil
    }

    /// 微观控制器阶段回调（主线程）：同步按钮/分段状态
    private func handleDivePhase(_ phase: DivePhase) {
        divePhase = phase
        if phase == .idle {
            diveTarget = nil
            if pendingReturnToMacro {
                pendingReturnToMacro = false
                withAnimation(.spring(response: 0.55,
                                      dampingFraction: 0.82)) {
                    mode = .macro
                }
            }
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            Picker("视角", selection: modeBinding) {
                ForEach(LabViewMode.allCases, id: \.self) { m in
                    Label(m.label, systemImage: m.icon).tag(m)
                }
            }
            .pickerStyle(.segmented)
            .disabled(isDiveTransitioning)
            .accessibilityLabel("宏观装置与微观世界切换")

            ZStack(alignment: .topLeading) {
                Group {
                    if mode == .macro {
                        ExperimentScene3DView(
                            item: item, config: config, progress: progress,
                            activeIndex: activeIndex, showLabels: showLabels,
                            autoRotate: autoRotate, amount: amount,
                            paramValue: paramValue, resetToken: resetToken,
                            isActive: isActive,
                            electroReversed: electroReversed,
                            wireConnected: wireConnected,
                            // DIY 选错(stageConfig 冒烟灰液)时步骤动画
                            // 呈现错误后果; 搭对播全过程(任务 I 接口)
                            animationOutcome:
                                config.phenomenon == "smoke"
                                && config.particleLabel.contains("装置异常")
                                ? .wrong(reason: "器材/试剂搭配错误")
                                : .correct)
                    } else {
                        MicroScene3DView(
                            micro: micro,
                            isElectro: DiyLabStore.isElectro(item, config: config),
                            electroReversed: electroReversed,
                            wireConnected: wireConnected,
                            speed: microSpeed, resetToken: resetToken,
                            isActive: isActive,
                            diveTarget: diveTarget,
                            divePlan: divePlan,
                            onDivePhaseChange: handleDivePhase,
                            onDiveLabelTap: { dive(to: $0) })
                    }
                }
                .frame(height: stageHeight)
                .id(mode)
                .transition(.opacity.combined(
                    with: .scale(scale: mode == .micro ? 1.12 : 0.94)))

                // 顶部横幅：宏观是实验名，微观是标题 + 方程式（条件置于等号上方由数据保证）
                VStack(alignment: .leading, spacing: 4) {
                    Text(bannerTitle)
                        .font(.headline).foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    if mode == .micro, !micro.equation.isEmpty {
                        ChemText(text: micro.equation, size: 16,
                                 weight: .semibold, color: Theme.mint)
                    } else {
                        Text("\(item.category) · \(item.apparatus.count) 件仪器逐件建模 · 拖动旋转 · 双指缩放")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.mint)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(14)
                .background(.black.opacity(0.38),
                            in: RoundedRectangle(cornerRadius: 14,
                                                 style: .continuous))
                .padding(10)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .allowsHitTesting(false)

                // 左侧钻进按钮列（参考视频布局）：电极标签芯片可点，
                // 已钻进时给出另一极 + 返回宏观；过渡中禁用防乱序
                VStack {
                    Spacer()
                    diveButtons
                    Spacer()
                }
                .padding(.leading, 10)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)

                // 底部一句话：宏观粒子说明 / 微观晶格与粒子解说
                VStack {
                    Spacer()
                    HStack(spacing: 8) {
                        Image(systemName: mode == .micro ? "atom" : "sparkles")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.amber)
                        Text(bottomNote)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.94))
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        if let stepText {
                            Text(stepText)
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(Theme.amber)
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(.black.opacity(0.38),
                                in: RoundedRectangle(cornerRadius: 12,
                                                     style: .continuous))
                    .padding(10)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .allowsHitTesting(false)
                }
            }
            .background(LinearGradient(
                colors: [Color(red: 0.01, green: 0.09, blue: 0.12),
                         Color(red: 0.02, green: 0.20, blue: 0.22)],
                startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 26,
                                             style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Theme.teal.opacity(0.35), lineWidth: 1))
        }
    }

    private var bannerTitle: String {
        if let info = divedInfo, divePhase == .dived || divePhase == .divingIn {
            return info.target == .reactor
                ? "\(info.name)内部 · 纳米视角"
                : "\(info.name)表面 · 纳米视角"
        }
        return mode == .macro ? item.name : micro.title
    }

    /// 左侧钻进按钮列：未钻进显示全部目标（钻进锌片/钻进铜片或
    /// 钻进主反应器）；已钻进显示另一极 + 返回宏观
    private var diveButtons: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(divePlan.infos.filter { $0.target != diveTarget },
                    id: \.target) { info in
                Button { dive(to: info.target) } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "scope")
                            .font(.caption.weight(.bold))
                        Text(info.chipTitle)
                            .font(.caption.weight(.bold))
                            .lineLimit(1)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 11)
                    .frame(minHeight: 44)
                    .background(.black.opacity(0.48), in: Capsule())
                    .overlay(Capsule().stroke(Theme.mint.opacity(0.55),
                                              lineWidth: 1))
                    .contentShape(Capsule())
                }
                .buttonStyle(PressableStyle(scale: 0.94))
                .disabled(isDiveTransitioning)
                .opacity(isDiveTransitioning ? 0.45 : 1)
                .accessibilityLabel(info.buttonTitle)
                .accessibilityHint("相机推近穿过玻璃，进入\(info.name)表面微观世界")
            }
            if divePhase == .dived {
                Button { returnToMacro() } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.caption.weight(.bold))
                        Text("返回宏观")
                            .font(.caption.weight(.bold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(.black.opacity(0.85))
                    .padding(.horizontal, 11)
                    .frame(minHeight: 44)
                    .background(Theme.mint, in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(PressableStyle(scale: 0.94))
                .accessibilityLabel("返回宏观装置")
                .accessibilityHint("相机拉回，回到宏观装置全景")
            }
            if isDiveTransitioning {
                Text(divePhase == .divingIn ? "钻进中…" : "返回中…")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Theme.mint)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(.black.opacity(0.48), in: Capsule())
                    .accessibilityLabel(divePhase == .divingIn
                                        ? "正在钻进微观世界" : "正在返回宏观")
            }
        }
    }

    private var bottomNote: String {
        if let info = divedInfo, divePhase == .dived {
            // 钻进解说与电路状态同步：反接角色互换、断线粒子冻结
            var note = info.caption
            if divePlan.isElectroDive {
                if !wireConnected {
                    note += " · 导线已断开，粒子冻结"
                } else if electroReversed {
                    note += " · 已反接/充电，流向反转"
                }
            }
            return note + " · 拖动环绕表面"
        }
        if mode == .macro { return config.particleLabel }
        let notes = micro.particles.map(\.note).filter { !$0.isEmpty }
        if let first = notes.first {
            return micro.latticeLabel.isEmpty ? first
                : "\(micro.latticeLabel) · \(first)"
        }
        return micro.latticeLabel.isEmpty ? config.particleLabel : micro.latticeLabel
    }
}

// MARK: - 点揭晓（问题胶囊点开才显示答案，未点不泄露）

struct RevealCardsView: View {
    var reveals: [DiyReveal]
    @State private var opened: Set<String> = []

    var body: some View {
        if !reveals.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label("先想一想，点一下揭晓", systemImage: "hand.tap.fill")
                    .font(.headline).foregroundStyle(Theme.teal)
                ForEach(reveals) { reveal in
                    let isOpen = opened.contains(reveal.id)
                    Button {
                        withAnimation(.spring(response: 0.45,
                                              dampingFraction: 0.8)) {
                            if isOpen { opened.remove(reveal.id) }
                            else { opened.insert(reveal.id) }
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                Image(systemName: isOpen
                                      ? "lightbulb.fill" : "questionmark.circle.fill")
                                    .foregroundStyle(isOpen ? Theme.amber : Theme.teal)
                                Text(reveal.q)
                                    .font(.body.weight(.bold))
                                    .foregroundStyle(.primary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 4)
                                Text(isOpen ? "收起" : "点一下揭晓")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Theme.teal)
                                Image(systemName: "chevron.down")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.secondary)
                                    .rotationEffect(.degrees(isOpen ? 180 : 0))
                            }
                            if isOpen {
                                ChemText(text: reveal.a, size: 16)
                                    .transition(.opacity.combined(
                                        with: .move(edge: .top)))
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(isOpen ? Theme.amber.opacity(0.12) : Theme.card,
                                    in: RoundedRectangle(cornerRadius: 16,
                                                         style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16,
                                                  style: .continuous)
                            .stroke(isOpen ? Theme.amber.opacity(0.5)
                                    : Theme.cardStroke, lineWidth: 1))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle(scale: 0.98))
                    .accessibilityLabel(isOpen ? "\(reveal.q) 已揭晓"
                                        : "\(reveal.q) 点一下揭晓答案")
                }
            }
            .chemCard()
        }
    }
}

// MARK: - 电化学控制（充/放电 · 断开/接通导线，一点就换）

struct ElectroControlsView: View {
    var item: Experiment
    var config: ExperimentSceneConfig
    @Binding var reversed: Bool
    @Binding var wireConnected: Bool

    var body: some View {
        let labels = DiyLabStore.reverseLabels(for: item, config: config)
        VStack(alignment: .leading, spacing: 10) {
            Label("电路控制", systemImage: "bolt.fill")
                .font(.headline).foregroundStyle(Theme.teal)
            ControlChipGrid {
                ControlChip(title: labels.normal, icon: "arrow.right.circle.fill",
                            isOn: !reversed) { reversed = false }
                ControlChip(title: labels.reversed,
                            icon: "arrow.left.circle.fill",
                            isOn: reversed) { reversed = true }
                ControlChip(title: wireConnected ? "导线已接通" : "接通导线",
                            icon: "link", isOn: wireConnected) {
                    wireConnected = true
                }
                ControlChip(title: wireConnected ? "断开导线" : "导线已断开",
                            icon: chemSymbol("link.badge.plus"), isOn: !wireConnected) {
                    wireConnected = false
                }
            }
            Text(statusText(labels: labels))
                .font(.footnote).foregroundStyle(.secondary).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .animation(.spring(response: 0.4, dampingFraction: 0.8),
                           value: wireConnected)
                .animation(.spring(response: 0.4, dampingFraction: 0.8),
                           value: reversed)
        }
        .chemCard()
    }

    private func statusText(labels: (normal: String, reversed: String)) -> String {
        if !wireConnected {
            return "导线已断开：外电路不通，电子停止流动，离子迁移随之停下——先想想为什么，再接通验证。"
        }
        if reversed {
            return "已切换为「\(labels.reversed)」：电子与离子流向全部反转，电极角色互换，切到微观世界看粒子掉头。"
        }
        return "「\(labels.normal)」进行中：电子沿导线发光流动，阳离子与阴离子分别向两极迁移。"
    }
}

// MARK: - DIY 实验台入口（七大类）

struct DiyLabHubView: View {
    @EnvironmentObject private var store: DataStore

    private func experiments(in category: DiyCategory) -> [Experiment] {
        store.data.experiments.filter { $0.category == category.experimentCategory }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("DIY 实验台").font(.title2.bold()).foregroundStyle(.white)
                    Text("不是看视频——选大类、自己搭装置、调条件、点开始反应；搭错了也会演出后果。宏观装置与微观离子世界一键切换，全部 \(store.data.experiments.count) 个实验可上手。")
                        .font(.footnote).foregroundStyle(.white.opacity(0.92))
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                    if !DiyLabStore.isUsingBundledData {
                        Text("DIY 搭建：装置、微观粒子与揭晓解析按实验自动生成。")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient,
                            in: RoundedRectangle(cornerRadius: 24,
                                                 style: .continuous))
                .shadow(color: Theme.teal.opacity(0.3), radius: 14, x: 0, y: 7)

                ForEach(Array(DiyLabStore.categories.enumerated()),
                        id: \.element.id) { index, category in
                    NavigationLink {
                        DiyCategoryView(category: category)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: category.icon)
                                .font(.title2).foregroundStyle(.white)
                                .frame(width: 56, height: 56)
                                .background(Theme.tileGradient(index),
                                            in: RoundedRectangle(
                                                cornerRadius: 17,
                                                style: .continuous))
                                .shadow(color: .black.opacity(0.15),
                                        radius: 8, x: 0, y: 4)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(category.diyTitle)
                                    .font(.headline).foregroundStyle(.primary)
                                Text(category.tagline.isEmpty
                                     ? category.diyIntro : category.tagline)
                                    .font(.footnote).foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                                TagChip(text: "\(experiments(in: category).count) 个实验可 DIY")
                            }
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.secondary)
                        }
                        .chemCard().contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle())
                    .staggered(index)
                }
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("DIY 实验台")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct DiyCategoryView: View {
    var category: DiyCategory
    @EnvironmentObject private var store: DataStore
    @State private var query = ""

    private var items: [Experiment] {
        store.data.experiments.filter {
            $0.category == category.experimentCategory
                && DataStore.matches(query, in: [$0.name, $0.purpose])
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(category.diyTitle)
                        .font(.title3.bold()).foregroundStyle(.white)
                    Text(category.diyIntro.isEmpty ? category.tagline
                         : category.diyIntro)
                        .font(.footnote).foregroundStyle(.white.opacity(0.92))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient,
                            in: RoundedRectangle(cornerRadius: 24,
                                                 style: .continuous))
                CapsuleSearchField(placeholder: "搜本类实验", text: $query)
                if items.isEmpty {
                    EmptyStateView(icon: chemSymbol("flask"), title: "没有匹配的实验",
                                   message: "换个关键词试试。")
                }
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    NavigationLink { DiyBuildView(item: item) } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "hammer.fill")
                                .font(.title3).foregroundStyle(.white)
                                .frame(width: 48, height: 48)
                                .background(Theme.tileGradient(index % 6),
                                            in: RoundedRectangle(
                                                cornerRadius: 14,
                                                style: .continuous))
                            VStack(alignment: .leading, spacing: 5) {
                                Text(item.name).font(.headline)
                                    .foregroundStyle(.primary)
                                    .fixedSize(horizontal: false, vertical: true)
                                HStack(spacing: 8) {
                                    TagChip(text: "自己搭装置")
                                    TagChip(text: "\(item.apparatus.count) 件仪器",
                                            tint: Color.blue)
                                    if item.category == "电化学" {
                                        TagChip(text: "充放电可切", tint: Theme.amber)
                                    }
                                }
                            }
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.secondary)
                        }
                        .chemCard().contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle())
                    .staggered(index)
                }
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(category.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - DIY 搭建页（选器材/试剂/电极 + 调条件 + 开始反应）

struct DiyBuildView: View {
    var item: Experiment
    @EnvironmentObject private var store: DataStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass

    private enum Phase { case building, running, failed }
    @State private var phase: Phase = .building
    @State private var selections: [String: String] = [:]   // slotId -> optionId
    @State private var conditionValues: [String: Double] = [:]
    @State private var mode: LabViewMode = .macro
    @State private var progress = 0.04
    @State private var playing = false
    @State private var fastForward = false
    @State private var resetToken = 0
    @State private var electroReversed = false
    @State private var wireConnected = true
    @State private var notice: String? = nil
    @State private var isActive = false
    /// DIY 实验台聚焦槽位（托盘/光圈/幽灵轮廓同源，任务 H）
    @State private var focusedSlotId: String? = nil

    /// 截图闸门预置态（仅 CI 启动参数传入）：building 已放一件 /
    /// failed 选错后果演出 / running 搭对运行；正式入口恒为 nil。
    init(item: Experiment, screenshotPreset: String? = nil) {
        self.item = item
        guard let preset = screenshotPreset else { return }
        let cfg = Experiment3DCatalog.configs[item.id]
            ?? ExperimentSceneConfig(
                template: "testTube", phenomenon: "colorChange",
                colorStart: 0x14B8A6, colorEnd: 0x0EA5E9,
                particleLabel: "反应粒子", paramName: "温度",
                paramUnit: "℃", paramMin: 20, paramMax: 100,
                paramDefault: 40)
        let slots: [DiySlot]
        if let diy = DiyLabStore.data(for: item)?.diy, !diy.slots.isEmpty {
            slots = diy.slots
        } else {
            slots = DiyFallback.build(for: item, config: cfg).slots
        }
        var picked: [String: String] = [:]
        switch preset {
        case "building":
            if let first = slots.first,
               let ok = first.options.first(where: { $0.correct }) {
                picked[first.id] = ok.id
            }
            _selections = State(initialValue: picked)
            _focusedSlotId = State(initialValue:
                slots.dropFirst().first?.id ?? slots.first?.id)
        case "failed":
            for (i, slot) in slots.enumerated() {
                let choice = i == 0
                    ? (slot.options.first(where: { !$0.correct })
                       ?? slot.options.first)
                    : (slot.options.first(where: { $0.correct })
                       ?? slot.options.first)
                if let choice { picked[slot.id] = choice.id }
            }
            _selections = State(initialValue: picked)
            _phase = State(initialValue: .failed)
            _focusedSlotId = State(initialValue: slots.first?.id)
        case "running":
            for slot in slots {
                if let ok = slot.options.first(where: { $0.correct })
                    ?? slot.options.first {
                    picked[slot.id] = ok.id
                }
            }
            _selections = State(initialValue: picked)
            _phase = State(initialValue: .running)
            _progress = State(initialValue: 0.45)
        default:
            break
        }
    }

    private var config: ExperimentSceneConfig {
        Experiment3DCatalog.configs[item.id] ?? ExperimentSceneConfig(
            template: "testTube", phenomenon: "colorChange",
            colorStart: 0x14B8A6, colorEnd: 0x0EA5E9,
            particleLabel: "反应粒子", paramName: "温度", paramUnit: "℃",
            paramMin: 20, paramMax: 100, paramDefault: 40)
    }
    private var data: DiyExperimentData? { DiyLabStore.data(for: item) }
    private var build: DiyBuild {
        if let diy = data?.diy, !diy.slots.isEmpty { return diy }
        return DiyFallback.build(for: item, config: config)
    }
    private var micro: DiyMicro {
        let equations = ExperimentEquationResolver.resolve(item, store: store)
        let equation = equations.ionic.first?.equation
            ?? equations.chemical.first?.equation ?? ""
        return DiyLabStore.resolvedMicro(for: item, config: config,
                                         equation: equation)
    }
    private var reveals: [DiyReveal] {
        DiyLabStore.resolvedReveal(for: item, config: config)
    }
    private var isElectro: Bool { DiyLabStore.isElectro(item, config: config) }
    private var allSelected: Bool {
        build.slots.allSatisfy { selections[$0.id] != nil }
    }
    private var wrongSlots: [DiySlot] {
        build.slots.filter { slot in
            guard let picked = selections[slot.id] else { return false }
            return slot.options.first(where: { $0.id == picked })?.correct != true
        }
    }
    /// 错误组合的演出配置：冒烟 + 灰暗液体，一眼看出「出事了」
    private var stageConfig: ExperimentSceneConfig {
        guard phase == .failed else { return config }
        var c = config
        c.phenomenon = "smoke"
        c.colorStart = 0x64748B
        c.colorEnd = 0x334155
        c.particleLabel = "装置异常：冒烟/无预期现象"
        return c
    }
    private var paramValue: Double {
        conditionValues.values.first ?? config.paramDefault
    }
    /// 实验台输入：放置状态 + 条件归一化联动（温度火焰/浓度液色/
    /// 电压表针/pH 色相/用量液面/间距电极开合）+ 失败后果演出。
    /// 后果只在判定失败后传入，搭建中不泄露对错。
    private var benchInput: DiyBenchInput {
        var value = DiyBenchInput()
        value.placed = selections
        value.focusedSlotId = focusedSlotId
        for condition in build.conditions {
            let raw = conditionValues[condition.id] ?? condition.defaultValue
            let norm = min(max((raw - condition.min)
                               / max(condition.max - condition.min, 1e-9), 0), 1)
            switch DiyBenchClassifier.conditionKind(condition) {
            case .temperature: value.temperature = norm
            case .concentration: value.concentration = norm
            case .voltage: value.voltage = norm
            case .ph: value.ph = norm
            case .volume: value.volume = norm
            case .time: value.time = norm
            case .spacing: value.spacing = norm
            case .generic: break
            }
        }
        if phase == .failed, let slot = wrongSlots.first,
           let picked = selections[slot.id],
           let option = slot.options.first(where: { $0.id == picked }) {
            value.consequence = DiyBenchClassifier.consequence(
                option: option, config: config)
        }
        return value
    }
    /// 统一放置入口：托盘拖放/轻点与下方选项区同源——写选择、触觉、
    /// 失败态改选回搭建、自动推进到下一个未填槽位
    private func selectOption(slot: DiySlot, option: DiyOption) {
        withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) {
            selections[slot.id] = option.id
            notice = nil
            if phase == .failed { phase = .building }
            if let next = build.slots.first(where: {
                selections[$0.id] == nil
            }) {
                focusedSlotId = next.id
            } else {
                focusedSlotId = slot.id
            }
        }
        DiyHaptics.place()
    }

    /// 舞台区（搭建实验台 / 运行舞台），宽窄布局共用同一实例逻辑
    @ViewBuilder
    private var stageSection: some View {
        if phase != .running {
            // 搭建/失败：实验台常驻（拖放搭建 + 条件联动 +
            // 失败后果演出）；成功运行切既有宏观/微观舞台
            DiyBenchCard(item: item, config: config,
                         slots: build.slots,
                         focusedSlotId: $focusedSlotId,
                         placed: selections, input: benchInput,
                         isActive: isActive && scenePhase == .active,
                         onPlace: selectOption)
        }
        if phase == .running {
            DiyStageCard(item: item, config: stageConfig, micro: micro,
                         mode: $mode, progress: progress,
                         amount: 15, paramValue: paramValue,
                         isActive: isActive && scenePhase == .active,
                         electroReversed: electroReversed,
                         wireConnected: wireConnected,
                         microSpeed: fastForward ? 3.2 : 1)
            stageControls
        }
    }

    var body: some View {
        GeometryReader { geo in
        ScrollView {
            LazyVStack(spacing: 14) {
                headerCard
                // iPad 横屏宽窗：舞台左侧放大，选器材/调条件/开始贴右侧；
                // 窄窗/竖屏/compact 保持原上下排。
                if sizeClass == .regular, geo.size.width >= 980 {
                    HStack(alignment: .top, spacing: 14) {
                        VStack(spacing: 14) { stageSection }
                            .frame(maxWidth: .infinity)
                        VStack(spacing: 14) {
                            slotsSection
                            conditionsSection
                            startButton
                        }
                        .frame(width: 420)
                    }
                } else {
                    stageSection
                }
                if phase != .building {
                    verdictCard
                }
                if isElectro {
                    ElectroControlsView(item: item, config: config,
                                        reversed: $electroReversed,
                                        wireConnected: $wireConnected)
                }
                if !(sizeClass == .regular && geo.size.width >= 980) {
                    slotsSection
                    conditionsSection
                    startButton
                }
                if phase != .building {
                    RevealCardsView(reveals: reveals)
                }
                DetailSection(title: "实验目的", icon: "target", text: item.purpose)
                DetailSection(title: "安全提示", icon: chemSymbol("shield.lefthalf.filled"),
                              text: item.safety)
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
            .animation(.spring(response: 0.5, dampingFraction: 0.85), value: phase)
        }
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("DIY 搭建")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            isActive = true
            if conditionValues.isEmpty {
                for condition in build.conditions {
                    conditionValues[condition.id] = condition.defaultValue
                }
            }
        }
        .onDisappear { isActive = false; playing = false }
        .task(id: playing) {
            guard playing else { return }
            var last = Date()
            while playing && !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 16_666_667)
                let now = Date()
                let dt = min(now.timeIntervalSince(last), 0.05)
                last = now
                guard playing else { break }
                let duration = fastForward ? 4.0 : 16.0
                progress = min(progress + dt / duration, 1)
                if progress >= 1 { playing = false }
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(item.name).font(.title3.bold()).foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            Text(item.purpose.isEmpty
                 ? "选对器材与试剂、调好条件，点「开始反应」亲手验证。"
                 : item.purpose)
                .font(.footnote).foregroundStyle(.white.opacity(0.92))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                TagChip(text: item.category, tint: .white)
                TagChip(text: "\(build.slots.count) 处要搭", tint: .white)
                TagChip(text: "\(build.conditions.count) 个条件可调", tint: .white)
            }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.heroGradient,
                    in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Theme.teal.opacity(0.3), radius: 14, x: 0, y: 7)
    }

    // MARK: 逐槽选择（选错给反馈、不直接给答案、可重选）

    private var slotsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("第一步 · 搭装置", systemImage: "hammer.fill")
                .font(.headline).foregroundStyle(Theme.teal)
            ForEach(build.slots) { slot in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Text(slot.label).font(.subheadline.weight(.bold))
                            .onTapGesture { focusedSlotId = slot.id }
                        if selections[slot.id] != nil {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.teal)
                                .font(.subheadline)
                        }
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 148),
                                                 spacing: 10)], spacing: 10) {
                        ForEach(slot.options) { option in
                            let selected = selections[slot.id] == option.id
                            Button {
                                selectOption(slot: slot, option: option)
                            } label: {
                                Text(option.label)
                                    .font(.subheadline.weight(
                                        selected ? .bold : .medium))
                                    .foregroundStyle(selected
                                                     ? Color.white : Color.primary)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity, minHeight: 48)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(selected
                                                ? AnyShapeStyle(Theme.heroGradient)
                                                : AnyShapeStyle(Theme.cardMuted),
                                                in: Capsule())
                                    .overlay(Capsule().stroke(
                                        selected ? Color.clear : Theme.cardStroke,
                                        lineWidth: 1))
                                    .contentShape(Capsule())
                            }
                            .buttonStyle(PressableStyle(scale: 0.95))
                            .accessibilityAddTraits(selected ? [.isSelected] : [])
                        }
                    }
                    if let picked = selections[slot.id],
                       let option = slot.options.first(where: { $0.id == picked }),
                       !option.feedback.isEmpty {
                        Label(option.feedback,
                              systemImage: option.correct
                                  ? "checkmark.circle" : "lightbulb")
                            .font(.footnote)
                            .foregroundStyle(option.correct
                                             ? Theme.teal : Theme.amber)
                            .fixedSize(horizontal: false, vertical: true)
                            .transition(.opacity.combined(
                                with: .move(edge: .top)))
                    }
                }
                .padding(14)
                .background(Theme.cardMuted.opacity(0.55),
                            in: RoundedRectangle(cornerRadius: 16,
                                                 style: .continuous))
            }
        }
        .chemCard()
    }

    private var conditionsSection: some View {
        Group {
            if !build.conditions.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Label("第二步 · 调条件", systemImage: "slider.horizontal.3")
                        .font(.headline).foregroundStyle(Theme.teal)
                    ForEach(build.conditions) { condition in
                        ParamSliderRow(
                            title: condition.label,
                            value: Binding(
                                get: { conditionValues[condition.id]
                                    ?? condition.defaultValue },
                                set: { conditionValues[condition.id] = $0 }),
                            range: condition.min...condition.max,
                            valueText: condition.valueText(
                                conditionValues[condition.id]
                                    ?? condition.defaultValue),
                            step: condition.step > 0 ? condition.step : nil)
                    }
                }
                .chemCard()
            }
        }
    }

    private var startButton: some View {
        VStack(spacing: 10) {
            if let notice {
                Label(notice, systemImage: "exclamationmark.circle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.amber)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button(action: startReaction) {
                Label(phase == .running ? "重新开始反应" : "开始反应",
                      systemImage: "play.fill")
                    .font(.headline).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Theme.heroGradient, in: Capsule())
                    .shadow(color: Theme.teal.opacity(0.35),
                            radius: 12, x: 0, y: 6)
            }
            .buttonStyle(PressableStyle(scale: 0.97))
            Text(allSelected
                 ? "搭错了也会演出后果——放心试，错了能重选。"
                 : "先把每一处都选好，再点开始反应。")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func startReaction() {
        guard allSelected else {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                notice = "还有 \(build.slots.count - selections.count) 处没选——装置没搭完，反应没法开始。"
            }
            return
        }
        notice = nil
        progress = 0.04
        resetToken += 1
        withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) {
            phase = wrongSlots.isEmpty ? .running : .failed
        }
        playing = phase == .running
        if phase == .running { DiyHaptics.success() }
        else { DiyHaptics.warning() }
    }

    // MARK: 判定与舞台控制

    private var verdictCard: some View {
        Group {
            if phase == .running {
                VStack(alignment: .leading, spacing: 8) {
                    Label("反应进行中", systemImage: "checkmark.seal.fill")
                        .font(.headline).foregroundStyle(Theme.teal)
                    ChemText(text: build.successText.isEmpty
                             ? "装置搭建正确，观察现象并切到微观世界看粒子。"
                             : build.successText, size: 16)
                    if !item.phenomena.isEmpty {
                        Text("预期现象：\(item.phenomena)")
                            .font(.footnote).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .chemCard()
            } else if phase == .failed {
                VStack(alignment: .leading, spacing: 8) {
                    Label("出事了——装置有问题", systemImage: "exclamationmark.triangle.fill")
                        .font(.headline).foregroundStyle(Theme.amber)
                    ChemText(text: build.failHint.isEmpty
                             ? "有 \(wrongSlots.count) 处搭错了，预期现象没有出现。"
                             : build.failHint, size: 16)
                    ForEach(wrongSlots) { slot in
                        if let picked = selections[slot.id],
                           let option = slot.options.first(
                               where: { $0.id == picked }),
                           !option.feedback.isEmpty {
                            Label("\(slot.label)：\(option.feedback)",
                                  systemImage: "wrench.and.screwdriver.fill")
                                .font(.footnote).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Text("改好上面标出的位置，再点「开始反应」重新试——这正是实验的常态。")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.teal)
                }
                .chemCard()
            }
        }
    }

    private var stageControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("反应进度 \(Int(progress * 100))%",
                      systemImage: chemSymbol("gauge.with.dots.needle.33percent"))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.teal)
                Spacer()
                if fastForward {
                    TagChip(text: "快进中", tint: Theme.amber)
                }
            }
            ProgressView(value: progress).tint(Theme.teal)
            ControlChipGrid {
                ControlChip(title: playing ? "暂停" : "继续反应",
                            icon: playing ? "pause.fill" : "play.fill",
                            isOn: playing) {
                    if !playing, progress >= 1 { progress = 0.04 }
                    playing.toggle()
                }
                ControlChip(title: "快进", icon: "forward.fill",
                            isOn: fastForward) {
                    fastForward.toggle()
                    if fastForward { playing = true }
                }
                ControlChip(title: "换一杯新的", icon: "arrow.counterclockwise") {
                    progress = 0.04
                    resetToken += 1
                    playing = phase == .running
                }
                ControlChip(title: "重新开始", icon: chemSymbol("trash.slash.fill")) {
                    selections = [:]
                    focusedSlotId = build.slots.first?.id
                    phase = .building
                    progress = 0.04
                    playing = false
                    fastForward = false
                    notice = nil
                    resetToken += 1
                }
            }
        }
        .chemCard()
    }
}

// MARK: - 微观世界场景（晶格球阵 + 带身份标签粒子 + 定向轨迹拖尾）

final class MicroSceneController: ChemSceneController {
    private let micro: DiyMicro
    private let isElectro: Bool
    /// 钻进方案（具体电极名/角色/锂电池隔膜）；全屏等入口为通用方案
    private let divePlan: DivePlan
    private let content = SCNNode()
    private var wireMaterial: SCNMaterial?
    private var phase = 0.0
    private var reversed = false
    private var wireConnected = true
    private var speed = 1.0
    private var appliedResetToken: Int?
    private var didDolly = false
    // 钻进：玻璃/溶液节点（穿壁淡出）、已应用目标、表面解说牌
    private var glassNode: SCNNode?
    private var liquidNode: SCNNode?
    private var appliedDiveTarget: DiveTarget?
    private var captionNode: SCNNode?
    private var captionText = ""

    /// 钻进强调粒子：电极表面气泡/沉积/电子离开（全景隐藏，
    /// 钻进时随 visibility 淡入；侧别随反接翻转、断线随相位冻结）
    private enum AccentKind { case bubble, deposit, electron }
    private struct Accent {
        var kind: AccentKind
        var node: SCNNode
        var side: Double        // +1 右极 / -1 左极 / 0 反应器中央
        var seed: Double
        var offset: Double
    }
    private var accents: [Accent] = []

    private struct ParticleNode {
        var spec: DiyParticle
        var node: SCNNode
        var trail: [SCNNode]
        var seed: Double
        var offset: Double
    }
    private var particles: [ParticleNode] = []
    /// 溶剂分子背景层（任务 H：微观舞台纵深，共享几何/材质，tick 漂移）
    private var solventNodes: [(node: SCNNode, seed: Double, base: Vec3)] = []

    init(micro: DiyMicro, isElectro: Bool, divePlan: DivePlan? = nil) {
        self.micro = micro
        self.isElectro = isElectro
        self.divePlan = divePlan
            ?? DiveResolver.genericPlan(isElectro: isElectro, micro: micro)
        super.init(worldOffsetY: 0,
                   preset: isElectro ? .electrochemistry : .micro)
        defaultAzimuth = 0.20
        defaultElevation = 0.24
        defaultDistance = 10.4
        build()
        // 推近感：先在远处，首次 apply 时 dolly 到默认距离
        Chem3D.placeCamera(cameraNode, azimuth: defaultAzimuth,
                           elevation: defaultElevation, distance: 15.5)
    }

    func apply(reversed: Bool, wireConnected: Bool, speed: Double,
               resetToken: Int, diveTarget: DiveTarget? = nil) {
        let circuitChanged = self.reversed != reversed
            || self.wireConnected != wireConnected
        self.reversed = reversed
        self.wireConnected = wireConnected
        self.speed = speed
        // 导线电子发光（接通起辉/断开熄灭，与电子流向同状态）
        wireMaterial?.emission.intensity = wireConnected ? 0.62 : 0
        if circuitChanged { refreshCaption() }
        if !didDolly {
            didDolly = true
            // 宏观直接点钻进：不做全景 dolly，相机从远处一路推到表面
            if diveTarget == nil {
                Chem3D.placeCamera(cameraNode, azimuth: defaultAzimuth,
                                   elevation: defaultElevation,
                                   distance: defaultDistance, animated: true)
            }
        }
        if let applied = appliedResetToken, applied != resetToken {
            // 换一杯/重新开始/复位视角：取消钻进回全景，不留半截状态
            phase = 0
            if diveRig.phase != .idle {
                diveRig.cancel()
                appliedDiveTarget = nil
                restoreOverviewCamera(animated: true)
                notifyDivePhase()
            } else {
                Chem3D.placeCamera(cameraNode, azimuth: defaultAzimuth,
                                   elevation: defaultElevation,
                                   distance: defaultDistance, animated: true)
            }
        }
        appliedResetToken = resetToken
        applyDiveTarget(diveTarget)
    }

    /// 钻进目标变化 → 启动推近/横移/返回路径（过渡中重复调用无副作用）
    private func applyDiveTarget(_ target: DiveTarget?) {
        guard target != appliedDiveTarget else { return }
        appliedDiveTarget = target
        if let target {
            let crossSide = diveRig.phase == .dived
            diveRig.start(to: target, from: currentDivePose(),
                          duration: crossSide ? 1.6 : 1.9)
            refreshCaption()
        } else if diveRig.phase == .dived || diveRig.phase == .divingIn {
            diveRig.startReturn(from: currentDivePose(),
                                to: overviewDivePose(), duration: 1.7)
        }
        notifyDivePhase()
    }

    private func restoreOverviewCamera(animated: Bool) {
        glassNode?.opacity = 1
        liquidNode?.opacity = 1
        captionNode?.opacity = 0
        cameraNode.camera?.zNear = 0.1
        cameraNode.camera?.fieldOfView = 40
        Chem3D.placeCamera(cameraNode, azimuth: defaultAzimuth,
                           elevation: defaultElevation,
                           distance: defaultDistance, animated: animated)
    }

    /// 表面解说牌：目标/反接/断线变化时重建文案（与按钮同源身份）
    private func refreshCaption() {
        guard let target = appliedDiveTarget ?? diveRig.target,
              let info = divePlan.info(for: target) else { return }
        var text = info.caption
        if divePlan.isElectroDive {
            if !wireConnected { text += " · 导线断开" }
            else if reversed { text += " · 反接/充电中" }
        }
        guard text != captionText else { return }
        captionText = text
        captionNode?.removeFromParentNode()
        let plate = LabelKit.plateNode(text, active: true, height: 0.30)
        plate.position = v3(target == .leftElectrode ? -1.30
                            : target == .rightElectrode ? 1.30 : 0,
                            1.66, 0.85)
        plate.opacity = 0
        content.addChildNode(plate)
        captionNode = plate
    }

    // MARK: 布景

    private func build() {
        world.addChildNode(content)
        rotateNode = content

        // 背景墙（渐变 + 中央辉光）与地面辉光盘：景深舞台
        let wallTex = LabelKit.texture("micro-wall",
                                       size: CGSize(width: 512, height: 288)) { ctx, size in
            let colors = [uiColor(0x0A3038).cgColor, uiColor(0x02090D).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: colors, locations: [0, 1]) {
                ctx.drawLinearGradient(grad, start: .zero,
                                       end: CGPoint(x: 0, y: size.height),
                                       options: [])
            }
            let glow = [UIColor(red: 0.10, green: 0.85, blue: 0.70, alpha: 0.34).cgColor,
                        UIColor(red: 0.10, green: 0.85, blue: 0.70, alpha: 0).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: glow, locations: [0, 1]) {
                ctx.drawRadialGradient(
                    grad,
                    startCenter: CGPoint(x: size.width / 2, y: size.height * 0.45),
                    startRadius: 0,
                    endCenter: CGPoint(x: size.width / 2, y: size.height * 0.45),
                    endRadius: size.width * 0.55, options: [])
            }
        }
        let wallMat = SCNMaterial()
        wallMat.lightingModel = .constant
        wallMat.diffuse.contents = wallTex
        let wall = NodeKit.node(GeoCache.plane(17, 9.5), wallMat,
                                at: Vec3(x: 0, y: 0.6, z: -3.4),
                                castShadow: false)
        content.addChildNode(wall)

        // 接触阴影 + 发光平台环
        let shadowTex = LabelKit.texture("contact-shadow",
                                         size: CGSize(width: 256, height: 256)) { ctx, _ in
            let colors = [UIColor.black.withAlphaComponent(0.55).cgColor,
                          UIColor.black.withAlphaComponent(0).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: colors, locations: [0.25, 1]) {
                ctx.drawRadialGradient(grad, startCenter: CGPoint(x: 128, y: 128),
                                       startRadius: 0,
                                       endCenter: CGPoint(x: 128, y: 128),
                                       endRadius: 126, options: [])
            }
        }
        let shadowMat = SCNMaterial()
        shadowMat.lightingModel = .constant
        shadowMat.diffuse.contents = shadowTex
        shadowMat.blendMode = .alpha
        shadowMat.writesToDepthBuffer = false
        let shadow = NodeKit.node(GeoCache.plane(7.6, 7.6), shadowMat,
                                  at: Vec3(x: 0, y: -1.78, z: 0),
                                  castShadow: false)
        shadow.eulerAngles = v3(-.pi / 2, 0, 0)
        shadow.renderingOrder = 1
        content.addChildNode(shadow)
        let ring = NodeKit.node(
            GeoCache.torus(ring: 3.15, pipe: 0.035, ringSeg: 72, pipeSeg: 10),
            Chem3D.clone(Chem3D.colorMaterial(Chem3D.tealHex, roughness: 0.4,
                                              emissive: 1.1)),
            at: Vec3(x: 0, y: -1.74, z: 0), castShadow: false)
        ring.eulerAngles = v3(.pi / 2, 0, 0)
        content.addChildNode(ring)

        // 溶液体积（半透明 + 液面高光）与玻璃外壁
        let liquidMat = Chem3D.liquidMaterial(0x0E7490, alpha: 0.30)
        let liquid = NodeKit.node(
            GeoCache.cylinder(radius: 2.42, height: 2.75, radial: 56), liquidMat,
            at: Vec3(x: 0, y: -0.18, z: 0), castShadow: false)
        liquid.renderingOrder = 4
        content.addChildNode(liquid)
        liquidNode = liquid
        // 液面弯月面高光环 + 表面盘（与宏观液体同标准，钻进时随溶液淡出）
        let meniscus = NodeKit.node(
            GeoCache.torus(ring: 2.38, pipe: 0.035, ringSeg: 64, pipeSeg: 10),
            Chem3D.clone(Chem3D.colorMaterial(0xA5F3FC, roughness: 0.15,
                                              alpha: 0.55, emissive: 0.5)),
            at: Vec3(x: 0, y: 1.20, z: 0), castShadow: false)
        meniscus.eulerAngles = v3(.pi / 2, 0, 0)
        meniscus.renderingOrder = ChemRenderLayer.liquidSurface.rawValue
        content.addChildNode(meniscus)
        // 玻璃双壁两层近似（后壁排粒子前/前壁排液体后，真透视叠加；
        // 钻进穿壁淡出作用于父节点 opacity，子层同步）
        let glass = Chem3D.glassNode(
            geometry: GeoCache.lathe(
                profile: [(0.001, -1.58), (2.48, -1.58), (2.62, -1.42),
                          (2.62, 1.52), (2.74, 1.66), (2.46, 1.66),
                          (2.46, -1.36), (0.001, -1.48)], segments: 64),
            at: Vec3(x: 0, y: 0, z: 0), name: "micro-glass")
        content.addChildNode(glass)
        glassNode = glass
        buildSolventAndGuides()

        buildPlates()
        if isElectro { buildWire() }
        if divePlan.isLithium { buildSeparator() }
        buildParticles()
        buildAccents()
    }

    /// 两侧金属/固体极板 + 表面晶格球阵（共享几何/材质，防卡顿）
    private func buildPlates() {
        let leftMat = Chem3D.clone(Chem3D.material(isElectro ? "zinc" : "brushed_steel"))
        let rightMat = Chem3D.clone(Chem3D.material(isElectro ? "copper" : "brushed_steel"))
        for (x, mat) in [(-2.05, leftMat), (2.05, rightMat)] {
            let plate = NodeKit.node(
                GeoCache.box(0.34, 3.05, 1.72, chamfer: 0.04), mat,
                at: Vec3(x: x, y: 0, z: 0))
            content.addChildNode(plate)
            // 极板高光边（CG 描边感）
            let edge = NodeKit.node(
                GeoCache.box(0.05, 3.05, 0.05),
                Chem3D.clone(Chem3D.colorMaterial(Chem3D.mintHex, roughness: 0.3,
                                                  emissive: 0.8)),
                at: Vec3(x: x + (x < 0 ? 0.19 : -0.19), y: 0, z: 0.86),
                castShadow: false)
            content.addChildNode(edge)
        }
        // 晶格球阵：内侧表面 8×4×2 层，同一几何实例化复用
        let atomGeo = GeoCache.sphere(radius: 0.155, segments: 20)
        let leftAtomMat = Chem3D.clone(Chem3D.colorMaterial(
            isElectro ? 0x9AA7B4 : 0x7DD3FC, roughness: 0.30, metalness: 0.9))
        let rightAtomMat = Chem3D.clone(Chem3D.colorMaterial(
            isElectro ? 0xD97706 : 0xF0ABFC, roughness: 0.30, metalness: 0.9))
        for side in [-1.0, 1.0] {
            for layer in 0..<2 {
                for row in 0..<8 {
                    for col in 0..<4 {
                        let x = side * (1.80 + Double(layer) * 0.30)
                        let y = -1.26 + Double(row) * 0.36
                            + (layer == 1 ? 0.18 : 0)
                        let z = -0.54 + Double(col) * 0.36
                            + (layer == 1 ? 0.18 : 0)
                        let atom = NodeKit.node(
                            atomGeo, side < 0 ? leftAtomMat : rightAtomMat,
                            at: Vec3(x: x, y: y, z: z), castShadow: false)
                        content.addChildNode(atom)
                    }
                }
            }
        }
        // 晶格键（任务 H）：前层原子间细杆连接，金属晶格结构可读；
        // LOD0 不建（省绘制），共享圆柱几何 + 同材质
        if RenderSettings.shared.effectiveLOD >= 1 {
            let bondMat = Chem3D.clone(Chem3D.colorMaterial(
                0x94A3B8, roughness: 0.35, metalness: 0.85, alpha: 0.75))
            for side in [-1.0, 1.0] {
                let x = side * 1.80
                for row in 0..<8 {
                    for col in 0..<4 {
                        let y = -1.26 + Double(row) * 0.36
                        let z = -0.54 + Double(col) * 0.36
                        if row < 7 {
                            content.addChildNode(NodeKit.cylinderBetween(
                                Vec3(x: x, y: y, z: z),
                                Vec3(x: x, y: y + 0.36, z: z),
                                radius: 0.032, mat: bondMat, radial: 10))
                        }
                        if col < 3 {
                            content.addChildNode(NodeKit.cylinderBetween(
                                Vec3(x: x, y: y, z: z),
                                Vec3(x: x, y: y, z: z + 0.36),
                                radius: 0.032, mat: bondMat, radial: 10))
                        }
                    }
                }
            }
        }
        // 极板/界面标签（取粒子 from/to 身份，不泄露揭晓答案）
        let leftLabel = micro.particles.first(
            where: { $0.trajectory == "dissolve" || $0.trajectory == "electronWire" })?
            .fromLabel ?? (isElectro ? "左侧电极" : "固体表面")
        let rightLabel = micro.particles.first(
            where: { $0.trajectory == "toCathode" })?.toLabel
            ?? (isElectro ? "右侧电极" : "反应界面")
        for (x, text) in [(-2.05, leftLabel), (2.05, rightLabel)]
        where !text.isEmpty {
            let plate = LabelKit.plateNode(text, active: false, height: 0.34)
            plate.position = v3(x, 1.92, 0)
            // 钻进可点标签标识（SwiftUI 层投影判定点按区域）
            plate.name = x < 0 ? "dive-leftElectrode" : "dive-rightElectrode"
            content.addChildNode(plate)
        }
        if !micro.latticeLabel.isEmpty {
            let plate = LabelKit.plateNode(micro.latticeLabel, active: true,
                                           height: 0.30)
            plate.position = v3(0, -2.02, 0.4)
            content.addChildNode(plate)
        }
    }

    /// 外电路导线（发光电流通道，断开时熄灭）
    private func buildWire() {
        let mat = Chem3D.clone(Chem3D.material("copper"))
        mat.emission.contents = uiColor(Chem3D.amberHex)
        mat.emission.intensity = 0.45
        wireMaterial = mat
        let path = [Vec3(x: -2.05, y: 1.52, z: 0), Vec3(x: -2.05, y: 2.38, z: 0),
                    Vec3(x: 0, y: 2.78, z: 0),
                    Vec3(x: 2.05, y: 2.38, z: 0), Vec3(x: 2.05, y: 1.52, z: 0)]
        content.addChildNode(NodeKit.node(
            GeoCache.tube(points: path, radius: 0.045, radial: 20), mat,
            at: Vec3(x: 0, y: 0, z: 0), castShadow: false))
        for x in [-2.05, 2.05] {
            let post = NodeKit.node(
                GeoCache.cylinder(radius: 0.09, height: 0.30, radial: 20),
                Chem3D.clone(Chem3D.material("brushed_steel")),
                at: Vec3(x: x, y: 1.62, z: 0), castShadow: false)
            content.addChildNode(post)
        }
    }

    /// 锂电池隔膜：两极之间半透膜，Li⁺ 穿膜来回（充放电反向由
    /// toCathode 粒子相位反转实现），电子只能走外电路
    private func buildSeparator() {
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = uiColor(0xE2E8F0, alpha: 0.35)
        mat.roughness.contents = 0.6
        mat.blendMode = .alpha
        mat.writesToDepthBuffer = false
        mat.isDoubleSided = true
        let membrane = NodeKit.node(GeoCache.plane(3.1, 2.9), mat,
                                    at: Vec3(x: 0, y: -0.1, z: 0),
                                    castShadow: false)
        membrane.eulerAngles = v3(0, .pi / 2, 0)
        membrane.renderingOrder = 6
        content.addChildNode(membrane)
        let tag = LabelKit.plateNode("隔膜 · Li⁺ 穿过", active: true,
                                     height: 0.26)
        tag.position = v3(0, 1.72, 0)
        content.addChildNode(tag)
    }

    /// 钻进强调粒子布景：身份取自微观粒子规格——
    /// gasUp 规格 → 其生成侧表面气泡（如铜片表面 H₂↑、阳极 Cl₂↑）；
    /// precipitate 规格 → 其沉积侧表面长大原子层（如阴极 Cu 沉积）；
    /// 电化学另加氧化极表面电子沿极板上行至接线柱（接导线方向）。
    /// 全部共享几何/材质、总数 ≤ 40，全景 opacity=0 不占画面。
    private func buildAccents() {
        func side(of text: String) -> Double {
            if text.contains("阴极") || text.contains("正极")
                || text.contains("铜") || text.contains("铁片") { return 1 }
            if text.contains("阳极") || text.contains("负极")
                || text.contains("锌") { return -1 }
            return divePlan.isElectroDive ? 1 : 0
        }
        let bubbleGeo = GeoCache.sphere(radius: 0.085, segments: 18)
        let bubbleMat = SCNMaterial()
        bubbleMat.lightingModel = .physicallyBased
        bubbleMat.diffuse.contents = uiColor(0xBAE6FD, alpha: 0.45)
        bubbleMat.roughness.contents = 0.1
        bubbleMat.blendMode = .alpha
        bubbleMat.writesToDepthBuffer = false
        for spec in micro.particles where spec.trajectory == "gasUp" {
            let specSide = side(of: spec.fromLabel + spec.toLabel)
            for copy in 0..<9 {
                let node = NodeKit.node(bubbleGeo, bubbleMat,
                                        at: Vec3(x: 0, y: 0, z: 0),
                                        castShadow: false)
                node.opacity = 0
                node.renderingOrder = 21
                if copy == 0, !spec.label.isEmpty {
                    let tag = LabelKit.plateNode("\(spec.label)↑",
                                                 active: true, height: 0.19)
                    tag.position = v3(0, 0.24, 0)
                    node.addChildNode(tag)
                }
                content.addChildNode(node)
                accents.append(Accent(kind: .bubble, node: node,
                                      side: specSide,
                                      seed: Double(copy * 7 + 3) * 0.618,
                                      offset: Double(copy) / 9))
            }
        }
        let depositGeo = GeoCache.sphere(radius: 0.13, segments: 20)
        for spec in micro.particles where spec.trajectory == "precipitate" {
            let both = spec.fromLabel.contains("两极")
                || spec.toLabel.contains("两极")
            let sides: [Double] = both ? [-1, 1]
                : [side(of: spec.fromLabel + spec.toLabel)]
            let mat = SCNMaterial()
            mat.lightingModel = .physicallyBased
            mat.diffuse.contents = spec.uiColorValue
            mat.roughness.contents = 0.3
            mat.metalness.contents = 0.7
            mat.emission.contents = spec.uiColorValue
            mat.emission.intensity = 0.35
            for specSide in sides {
                for copy in 0..<10 {
                    let node = NodeKit.node(depositGeo, mat,
                                            at: Vec3(x: 0, y: 0, z: 0),
                                            castShadow: false)
                    node.opacity = 0
                    node.renderingOrder = 21
                    if copy == 0, !spec.label.isEmpty {
                        let tag = LabelKit.plateNode(spec.label,
                                                     active: false,
                                                     height: 0.19)
                        tag.position = v3(0, 0.26, 0)
                        node.addChildNode(tag)
                    }
                    content.addChildNode(node)
                    accents.append(Accent(kind: .deposit, node: node,
                                          side: specSide,
                                          seed: Double(copy * 11 + 5) * 0.618,
                                          offset: Double(copy) / 10))
                }
            }
        }
        if divePlan.isElectroDive {
            let electronGeo = GeoCache.sphere(radius: 0.09, segments: 18)
            let mat = SCNMaterial()
            mat.lightingModel = .physicallyBased
            mat.diffuse.contents = uiColor(Chem3D.amberHex)
            mat.emission.contents = uiColor(Chem3D.amberHex)
            mat.emission.intensity = 1.2
            mat.roughness.contents = 0.25
            for copy in 0..<6 {
                let node = NodeKit.node(electronGeo, mat,
                                        at: Vec3(x: 0, y: 0, z: 0),
                                        castShadow: false)
                node.opacity = 0
                node.renderingOrder = 21
                if copy == 0 {
                    let tag = LabelKit.plateNode("e⁻", active: true,
                                                 height: 0.19)
                    tag.position = v3(0, 0.24, 0)
                    node.addChildNode(tag)
                }
                content.addChildNode(node)
                // side=-1 表示正常时氧化极（左）；反接时 tick 翻到右极
                accents.append(Accent(kind: .electron, node: node, side: -1,
                                      seed: Double(copy * 13 + 1) * 0.618,
                                      offset: Double(copy) / 6))
            }
        }
    }

    /// 溶剂分子背景 + 轨迹引导线（任务 H 微观质感同步）：
    /// 溶剂小球半透明漂移填充溶液体积感（数量随粒子档），
    /// 向阴极/阳极/导线轨迹给 faint 引导管，流向一眼可读。
    private func buildSolventAndGuides() {
        let count = max(10, Int(36 * RenderSettings.shared.particleScale))
        let geo = GeoCache.sphere(radius: 0.085, segments: 14)
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = uiColor(0x7DD3FC, alpha: 0.38)
        mat.roughness.contents = 0.15
        mat.blendMode = .alpha
        mat.writesToDepthBuffer = false
        mat.emission.contents = uiColor(0x38BDF8)
        mat.emission.intensity = 0.22
        for i in 0..<count {
            let seed = Double(i * 13 + 7) * 0.618
            let base = Vec3(x: lane(seed, 5.37) * 1.85,
                            y: lane(seed, 7.13) * 1.25,
                            z: lane(seed, 3.71) * 1.55)
            let node = NodeKit.node(geo, mat, at: base, castShadow: false)
            node.renderingOrder = ChemRenderLayer.ionTrail.rawValue
            content.addChildNode(node)
            solventNodes.append((node: node, seed: seed, base: base))
        }
        // 轨迹引导线（仅定向轨迹，静态 faint 管不逐帧更新）
        let guideMat = SCNMaterial()
        guideMat.lightingModel = .constant
        guideMat.diffuse.contents = uiColor(Chem3D.mintHex, alpha: 0.16)
        guideMat.blendMode = .add
        guideMat.writesToDepthBuffer = false
        let trajectories = Set(micro.particles.map(\.trajectory))
        if trajectories.contains("toCathode")
            || trajectories.contains("toAnode") {
            for y in [-0.72, 0.0, 0.72] {
                let guide = NodeKit.node(
                    GeoCache.tube(points: [Vec3(x: -1.55, y: y, z: 0),
                                           Vec3(x: 0, y: y + 0.12, z: 0),
                                           Vec3(x: 1.55, y: y, z: 0)],
                                  radius: 0.014, radial: 8),
                    guideMat, at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
                guide.renderingOrder = ChemRenderLayer.ionTrail.rawValue
                content.addChildNode(guide)
            }
        }
        if trajectories.contains("electronWire") {
            var arc: [Vec3] = []
            for i in 0...16 {
                let t = Double(i) / 16
                arc.append(Vec3(x: -2.05 + 4.10 * t,
                                y: 1.56 + 1.22 * sin(.pi * t), z: 0))
            }
            let guide = NodeKit.node(
                GeoCache.tube(points: arc, radius: 0.02, radial: 8,
                              smooth: false),
                guideMat, at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
            guide.renderingOrder = ChemRenderLayer.ionTrail.rawValue
            content.addChildNode(guide)
        }
    }

    private func buildParticles() {
        let specs = Array(micro.particles.prefix(6))
        for (specIndex, spec) in specs.enumerated() {
            let isElectron = spec.trajectory == "electronWire"
            let count = isElectron ? 9 : 6
            let radius = isElectron ? 0.105 : 0.175
            let geo = GeoCache.sphere(radius: radius, segments: 24)
            let baseColor = spec.uiColorValue
            for copy in 0..<count {
                let seed = Double(specIndex * 17 + copy * 7 + 3) * 0.618
                let mat = SCNMaterial()
                mat.lightingModel = .physicallyBased
                mat.diffuse.contents = baseColor
                mat.roughness.contents = 0.22
                mat.emission.contents = baseColor
                mat.emission.intensity = isElectron ? 1.15 : 0.75
                let node = NodeKit.node(geo, mat, at: Vec3(x: 0, y: 0, z: 0),
                                        castShadow: false)
                node.renderingOrder = 20
                // 粒子光晕（加色 billboard 软点，身份色辉光不糊本体）
                let haloMat = SCNMaterial()
                haloMat.lightingModel = .constant
                haloMat.diffuse.contents = ParticleKit.softDot()
                haloMat.multiply.contents = baseColor
                haloMat.blendMode = .add
                haloMat.writesToDepthBuffer = false
                haloMat.isDoubleSided = true
                let halo = NodeKit.node(
                    GeoCache.plane(radius * 4.6, radius * 4.6), haloMat,
                    at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
                halo.constraints = [SCNBillboardConstraint()]
                halo.renderingOrder = ChemRenderLayer.phenomenon.rawValue
                halo.opacity = isElectron ? 0.55 : 0.34
                node.addChildNode(halo)
                // 身份标签：每种粒子前 3 个带标签牌，身份一目了然不糊成一片
                if copy < 3, !spec.label.isEmpty {
                    let tag = LabelKit.plateNode(spec.label, active: isElectron,
                                                 height: 0.21)
                    tag.position = v3(0, radius + 0.20, 0)
                    node.addChildNode(tag)
                }
                content.addChildNode(node)
                // 轨迹拖尾：4 个渐隐残影沿路径回溯
                var trail: [SCNNode] = []
                for k in 0..<4 {
                    let trailMat = SCNMaterial()
                    trailMat.lightingModel = .constant
                    trailMat.diffuse.contents = baseColor
                    trailMat.blendMode = .alpha
                    trailMat.writesToDepthBuffer = false
                    let ghost = NodeKit.node(geo, trailMat,
                                             at: Vec3(x: 0, y: 0, z: 0),
                                             castShadow: false)
                    let s = 0.78 - Double(k) * 0.16
                    ghost.scale = v3(s, s, s)
                    ghost.opacity = CGFloat(0.34 - Double(k) * 0.08)
                    ghost.renderingOrder = 19
                    content.addChildNode(ghost)
                    trail.append(ghost)
                }
                particles.append(ParticleNode(
                    spec: spec, node: node, trail: trail, seed: seed,
                    offset: Double(copy) / Double(count)
                        + Double(specIndex) * 0.13))
            }
        }
    }

    // MARK: 轨迹（t ∈ [0,1) 循环；反接时相位反向，流向整体掉头）

    private func fract(_ v: Double) -> Double {
        let f = v.truncatingRemainder(dividingBy: 1)
        return f < 0 ? f + 1 : f
    }
    private func lane(_ seed: Double, _ salt: Double) -> Double {
        fract(seed * salt) * 2 - 1   // -1...1
    }

    private func position(spec: DiyParticle, t: Double, seed: Double) -> Vec3 {
        let laneY = lane(seed, 7.13) * 1.05
        let laneZ = lane(seed, 3.71) * 0.78
        let laneX = lane(seed, 5.37) * 1.35
        let bob = 0.10 * sin(t * 12 + seed * 6)
        switch spec.trajectory {
        case "toCathode":
            return Vec3(x: -1.55 + 3.30 * t, y: laneY + bob,
                        z: laneZ * (1 - 0.35 * t))
        case "toAnode":
            return Vec3(x: 1.55 - 3.30 * t, y: laneY + bob,
                        z: laneZ * (1 - 0.35 * t))
        case "dissolve":
            let e = 1 - (1 - t) * (1 - t)
            return Vec3(x: -1.78 + (1.55 + laneX * 0.4) * e,
                        y: laneY * (1 - 0.35 * e) + bob * e,
                        z: laneZ * 0.7 + laneZ * 0.3 * e)
        case "precipitate":
            let e = t * t * (3 - 2 * t)
            return Vec3(x: laneX * (1 - 0.25 * e),
                        y: 1.25 - 2.58 * e, z: laneZ * (1 - 0.25 * e))
        case "gasUp":
            return Vec3(x: laneX * 0.8 + 0.16 * sin(t * 18 + seed * 9),
                        y: -1.32 + 2.95 * t, z: laneZ)
        case "electronWire":
            return Vec3(x: -2.05 + 4.10 * t,
                        y: 1.56 + 1.22 * sin(.pi * t), z: 0)
        case "react":
            let side = lane(seed, 9.17) >= 0 ? 1.0 : -1.0
            let e = t * t * (3 - 2 * t)
            return Vec3(x: side * 1.65 * (1 - e), y: laneY * (1 - 0.6 * e) + bob,
                        z: laneZ * (1 - e))
        default:  // diffuse
            let a = 2 * Double.pi * (t + fract(seed))
            return Vec3(x: 1.25 * sin(a), y: 0.85 * sin(a * 2 + seed),
                        z: 0.72 * cos(a))
        }
    }

    private func speedFactor(_ trajectory: String) -> Double {
        switch trajectory {
        case "electronWire": return 0.17
        case "toCathode", "toAnode": return 0.115
        case "gasUp": return 0.15
        case "diffuse": return 0.075
        default: return 0.10
        }
    }

    override func tick(time: Double, dt: Double) {
        let running = !isElectro || wireConnected
        if running {
            phase += dt * speed * (isElectro && reversed ? -1 : 1)
        }
        // 溶剂分子布朗漂移（与主粒子同 phase，断线冻结/反接不影响热运动幅度）
        for solvent in solventNodes {
            let t = phase * 0.35 + solvent.seed * 6.28
            solvent.node.position = v3(
                solvent.base.x + 0.09 * sin(t * 1.7),
                solvent.base.y + 0.07 * sin(t * 2.3 + 1.3),
                solvent.base.z + 0.09 * cos(t * 1.9))
        }
        for particle in particles {
            let rate = speedFactor(particle.spec.trajectory)
            let t = fract(phase * rate + particle.offset)
            let pos = position(spec: particle.spec, t: t, seed: particle.seed)
            particle.node.position = v3(pos)
            // 端点淡入淡出（溶解/沉降/产气不硬跳）
            let fade = min(max(sin(.pi * min(max(t, 0.02), 0.98)), 0.15), 1)
            let needsFade = ["dissolve", "precipitate", "gasUp", "react"]
                .contains(particle.spec.trajectory)
            particle.node.opacity = CGFloat(needsFade ? fade : 1)
            if particle.spec.trajectory == "gasUp" {
                let s = 0.65 + 0.65 * t
                particle.node.scale = v3(s, s, s)
            } else if particle.spec.trajectory == "react" {
                let s = 1 + 0.35 * sin(.pi * t)
                particle.node.scale = v3(s, s, s)
            }
            for (k, ghost) in particle.trail.enumerated() {
                let gt = fract(t - Double(k + 1) * 0.032)
                ghost.position = v3(position(spec: particle.spec, t: gt,
                                             seed: particle.seed))
                ghost.opacity = CGFloat((0.34 - Double(k) * 0.08)
                                        * (needsFade ? fade : 1)
                                        * (running ? 1 : 0.35))
            }
        }
        tickDiveAccents(running: running)
    }

    /// 钻进每帧：玻璃/溶液按相机半径淡出（穿壁不切面）、解说牌与
    /// 强调粒子随 visibility 淡入。强调粒子与主粒子共用 phase：
    /// 反接相位反向 + 侧别翻转（气泡/沉积/电子换到另一极表面），
    /// 断开导线 phase 冻结（粒子停在表面，不假装继续反应）。
    private func tickDiveAccents(running: Bool) {
        let cam = cameraNode.position
        let radius = sqrt(Double(cam.x * cam.x + cam.z * cam.z))
        if diveRig.phase != .idle {
            glassNode?.opacity = CGFloat(
                DiveCameraRig.glassFade(horizontalRadius: radius))
            liquidNode?.opacity = CGFloat(
                DiveCameraRig.liquidFade(horizontalRadius: radius))
            // 已钻进自由 orbit 时近裁面随距离动态调整，贴近晶格不切
            if diveRig.phase == .dived, let camera = cameraNode.camera {
                let dist = (Vec3(cam) - diveFocus).length
                camera.zNear = DiveCameraRig.zNear(distance: dist)
            }
        }
        let vis = diveRig.visibility
        captionNode?.opacity = CGFloat(vis)
        guard vis > 0.01 || !accents.isEmpty else { return }
        let flip = (isElectro && reversed) ? -1.0 : 1.0
        for accent in accents {
            let side = accent.side * flip
            let laneY = lane(accent.seed, 7.13)
            let laneZ = lane(accent.seed, 3.71)
            switch accent.kind {
            case .bubble:
                // 表面成泡 → 长大 → 沿极板上升逸出
                let t = fract(phase * 0.14 + accent.offset)
                let x = side == 0 ? lane(accent.seed, 5.37) * 1.1
                    : side * 1.56
                accent.node.position = v3(
                    x + 0.07 * sin(t * 16 + accent.seed * 9),
                    -1.28 + 2.62 * t, laneZ * 0.62)
                let s = 0.5 + 0.95 * t
                accent.node.scale = v3(s, s, s)
                accent.node.opacity = CGFloat(
                    vis * min(max(sin(.pi * min(max(t, 0.02), 0.98)), 0.12), 1)
                        * (running ? 1 : 0.4))
            case .deposit:
                // 离子到达表面 → 原子层长大 → 周期溶解重演
                let t = fract(phase * 0.07 + accent.offset)
                let grow = t * t * (3 - 2 * t)
                let x = side == 0 ? lane(accent.seed, 5.37) * 1.2
                    : side * 1.68
                accent.node.position = v3(x, laneY * 1.05, laneZ * 0.58)
                let s = 0.25 + 1.0 * grow
                accent.node.scale = v3(s, s, s)
                accent.node.opacity = CGFloat(
                    vis * (t > 0.92 ? (1 - t) / 0.08 : 1)
                        * (running ? 1 : 0.55))
            case .electron:
                // 电子自氧化极表面沿极板上行至接线柱（导线方向离开）
                let t = fract(phase * 0.20 + accent.offset)
                accent.node.position = v3(side * 1.96,
                                          -1.30 + 2.88 * t, 0.60)
                accent.node.opacity = CGFloat(
                    vis * min(max(sin(.pi * min(max(t, 0.02), 0.98)), 0.15), 1)
                        * (running ? 1 : 0.25))
            }
        }
    }
}

/// 微观世界 SwiftUI 封装（离屏暂停、60 帧封顶由 Chem3D.configure 保证）
/// 钻进：过渡中接管手势（allowsCameraControl=false），结束后恢复自由
/// 视角且 orbit 中心切到电极表面焦点；3D 电极标签牌可点钻进。
/// dive 参数全有默认值，全屏等旧入口签名不变、行为不变。
struct MicroScene3DView: UIViewRepresentable {
    var micro: DiyMicro
    var isElectro: Bool
    var electroReversed: Bool = false
    var wireConnected: Bool = true
    var speed: Double = 1
    var resetToken: Int = 0
    var isActive: Bool = true
    var diveTarget: DiveTarget? = nil
    var divePlan: DivePlan? = nil
    var onDivePhaseChange: ((DivePhase) -> Void)? = nil
    var onDiveLabelTap: ((DiveTarget) -> Void)? = nil

    final class Coordinator: NSObject {
        var controller: MicroSceneController?
        var microKey: String?
        weak var sceneView: SCNView?
        var appliedPhase: DivePhase?
        var onDiveLabelTap: ((DiveTarget) -> Void)?
        var diveTargets: [DiveTarget] = []

        /// 点按 3D 电极标签牌钻进：投影标签世界坐标到屏幕，
        /// 落在 76pt 内即命中（拖动 orbit 不触发 tap，不打架）
        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let view = sceneView,
                  controller?.diveRig.isTransitioning != true else { return }
            let point = gesture.location(in: view)
            for target in diveTargets {
                guard let label = target.labelPosition else { continue }
                let projected = view.projectPoint(v3(label))
                guard projected.z > 0, projected.z < 1 else { continue }
                let dx = Double(projected.x) - Double(point.x)
                let dy = Double(projected.y) - Double(point.y)
                if dx * dx + dy * dy < 76 * 76 {
                    onDiveLabelTap?(target)
                    return
                }
            }
        }
    }
    func makeCoordinator() -> Coordinator { Coordinator() }

    private var microKey: String {
        micro.title + "|" + micro.particles.map(\.id).joined(separator: ",")
    }

    func makeUIView(context: Context) -> SCNView {
        let controller = MicroSceneController(micro: micro,
                                              isElectro: isElectro,
                                              divePlan: divePlan)
        context.coordinator.controller = controller
        context.coordinator.microKey = microKey
        let view = SCNView()
        Chem3D.configure(view, stage: controller.stage, interactive: true,
                         antialiasing: .multisampling2X)
        view.delegate = controller
        context.coordinator.sceneView = view
        let tap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleTap(_:)))
        view.addGestureRecognizer(tap)
        wireDiveCallback(controller: controller, view: view,
                         coordinator: context.coordinator)
        return view
    }
    func updateUIView(_ view: SCNView, context: Context) {
        var controller = context.coordinator.controller
        if controller == nil || context.coordinator.microKey != microKey {
            controller = MicroSceneController(micro: micro,
                                              isElectro: isElectro,
                                              divePlan: divePlan)
            context.coordinator.controller = controller
            context.coordinator.microKey = microKey
            context.coordinator.appliedPhase = nil
            Chem3D.configure(view, stage: controller!.stage, interactive: true,
                             antialiasing: .multisampling2X)
            view.delegate = controller
            wireDiveCallback(controller: controller!, view: view,
                             coordinator: context.coordinator)
        }
        guard let controller else { return }
        context.coordinator.onDiveLabelTap = onDiveLabelTap
        context.coordinator.diveTargets = (divePlan?.infos ?? [])
            .map(\.target)
        controller.apply(reversed: electroReversed,
                         wireConnected: wireConnected, speed: speed,
                         resetToken: resetToken, diveTarget: diveTarget)
        Self.applyDiveCameraControl(view: view, controller: controller,
                                    coordinator: context.coordinator)
        view.isPlaying = isActive
        view.rendersContinuously = isActive
    }

    /// 阶段变化（过渡结束在 renderer 线程触发）→ 主线程恢复/禁用手势
    /// 并回调 SwiftUI 同步按钮状态；弱引用避免控制器↔协调器循环
    private func wireDiveCallback(controller: MicroSceneController,
                                  view: SCNView,
                                  coordinator: Coordinator) {
        let phaseCallback = onDivePhaseChange
        controller.onDivePhaseChanged = { [weak coordinator, weak view] phase in
            if let view, let controller = coordinator?.controller {
                MicroScene3DView.applyDiveCameraControl(
                    view: view, controller: controller,
                    coordinator: coordinator)
            }
            phaseCallback?(phase)
        }
    }

    /// 手势接管与 orbit 中心：过渡中禁用相机控制；已钻进 orbit 绕
    /// 表面焦点（距离 1.2...8 防穿板/丢失）；全景恢复原点与宽距离
    private static func applyDiveCameraControl(view: SCNView,
                                        controller: MicroSceneController,
                                        coordinator: Coordinator?) {
        let phase = controller.diveRig.phase
        view.allowsCameraControl = !controller.diveRig.isTransitioning
        guard coordinator?.appliedPhase != phase else { return }
        coordinator?.appliedPhase = phase
        let focus = phase == .dived
            ? (controller.diveRig.target?.focus ?? Vec3(x: 0, y: 0, z: 0))
            : Vec3(x: 0, y: 0, z: 0)
        view.defaultCameraController.target = v3(focus)
        // SCNCameraController 无 minimumDistance/maximumDistance
        // （CI 首编译实测）；距离钳制靠钻进落点与 orbit 中心，
        // 不再调用不存在的 API。
    }

    static func dismantleUIView(_ view: SCNView, coordinator: Coordinator) {
        // 离开页面释放场景：取消钻进过渡、断回调、停渲染
        coordinator.controller?.diveRig.cancel()
        coordinator.controller?.onDivePhaseChanged = nil
        view.isPlaying = false
        view.rendersContinuously = false
        view.delegate = nil
        view.scene = nil
        view.pointOfView = nil
        coordinator.controller = nil
        coordinator.sceneView = nil
        coordinator.onDiveLabelTap = nil
    }
}
