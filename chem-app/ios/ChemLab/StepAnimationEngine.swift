import Foundation
import SwiftUI

// MARK: - 实验步骤全可视化动画编排层（任务 I）
//
// 否决「圆弧在仪器上闪烁」式假动画, 亦不用操作者肢体演出(Victoria
// 2026-12-16 否决): 每一步都由
//   动作库(StepActionKind, 48 个可复用动作) + 现象(StepPhenomenonKind)
//   + 自动化演出(StepAutomationKind: 器材自演/悬浮工具/小型机械臂/
//     悬浮点火/全链自流转) + 时间轴关键帧/缓动
// 显式编排, 编排表 Resources/step-choreography.json 逐条覆盖
// 111 实验 / 327 步(生成器 scripts/gen_step_choreography.py, 可审计重跑)。
// 本文件是纯编排/时间轴层: 不建节点、不碰渲染; 场景执行在
// StepAnimationActions.swift(自动化演出+道具+现象池), 播放控制 UI 在
// StepAnimationPlayer.swift。DIY(H 线台面)通过 DiyAnimationRequest
// 接口复用: 搭建正确播全过程, 选错播错误后果(冒烟/无现象/灰液)。

// MARK: 动作库（48 个高考实验动作, 与编排表 action 字段一一对应）

enum StepActionKind: String, CaseIterable, Codable {
    case assembleCheck, weigh, measureVolume, pourTube, pourBeaker
    case dropperAdd, buretteTitrate, pipetteTransfer, addSolid, cutMetal
    case stir, shake, capInvertShake, igniteLamp, heatLamp, waterBath
    case evaporate, filter, distill, extractionShake, separateLayers
    case gasGenerate, gasWashDry, gasCollect, tailGasAbsorb, igniteTest
    case flameColor, electrolysis, galvanicConnect, connectWire
    case insertElectrode, precipitateForm, precipitateDissolve
    case colorObserve, phPaper, phMeter, thermometerRead, lightBeam
    case chromatography, crystallizeCool, grind, washRinse, dryCool
    case burnCombust, buildModel, spectrumRead, calcPlot, observeCompare

    /// 本动作的自动化演出方式(与编排表 automation 字段一一对应,
    /// audit 四方对账): 选型原则见 StepAutomationKind 注释。
    var automation: StepAutomationKind {
        switch self {
        case .pourTube, .pourBeaker, .measureVolume, .stir, .shake,
             .capInvertShake, .heatLamp, .waterBath, .evaporate,
             .precipitateForm, .precipitateDissolve, .colorObserve,
             .chromatography, .crystallizeCool, .washRinse,
             .observeCompare:
            return .selfActing
        case .weigh, .dropperAdd, .buretteTitrate, .pipetteTransfer,
             .addSolid, .filter, .extractionShake, .separateLayers,
             .flameColor, .phPaper, .phMeter, .thermometerRead,
             .lightBeam, .grind, .dryCool, .buildModel, .spectrumRead,
             .calcPlot:
            return .hoverTool
        case .assembleCheck, .cutMetal, .electrolysis, .galvanicConnect,
             .connectWire, .insertElectrode:
            return .roboticArm
        case .igniteLamp, .igniteTest, .burnCombust:
            return .hoverIgniter
        case .distill, .gasGenerate, .gasWashDry, .gasCollect,
             .tailGasAbsorb:
            return .selfFlow
        }
    }
    /// 是否产生液体转移（液柱/液滴 + 源降目标升）
    var transfersLiquid: Bool {
        [.pourTube, .pourBeaker, .dropperAdd, .buretteTitrate,
         .pipetteTransfer, .filter, .distill, .washRinse].contains(self)
    }
    var heats: Bool {
        [.igniteLamp, .heatLamp, .waterBath, .evaporate, .distill,
         .flameColor, .burnCombust].contains(self)
    }
    var gasChain: Bool {
        [.gasGenerate, .gasWashDry, .gasCollect, .tailGasAbsorb]
            .contains(self)
    }
    var electric: Bool {
        [.electrolysis, .galvanicConnect, .connectWire].contains(self)
    }
}

enum StepPhenomenonKind: String, CaseIterable, Codable {
    case bubbles, precipitate, dissolve, colorChange, colorFade
    case flameColor, tempRise, tempFall, gasColor, smoke, crystals
    case mirror, layers, turbidity, beam, deposit, electrodeDissolve
    case phShift, volumeRead, massRead, tempRead, spectrum
    case modelRotate, flame, sparks, steam, none
}

/// 自动化演出方式(替代操作者肢体, Victoria 2026-12-16 指令)。选型按
/// 动作物理性质取最自然的一种, 逼真优先、不遮容器、不抢戏:
/// - selfActing 器材自演: 容器/棒/灯自身运动即可讲清(倾倒/振荡/
///   搅拌/加热/观察), 加任何操作者都多余且遮挡液面现象。
/// - hoverTool 悬浮工具: 工具本身是主角(滴管/药匙/温度计/铂丝/
///   漏斗/坩埚钳), 悬浮定位+微型稳定环, 逐滴/读数看得清。
/// - roboticArm 小型机械臂: 确需「操作者」夹持/压紧/接线/合闸
///   (接口压紧、镊子夹金属、电极插入、导线端子), 精致小臂自
///   右后侧伸入, 体积小、动作带加减速与微停顿。
/// - hoverIgniter 悬浮点火: 悬浮火柴/点火器走规范点燃顺序
///   (先查灯芯与酒精量再点燃), 火苗在灯芯处生长。
/// - selfFlow 全链自流转: 气体/蒸馏整链装置自流转, 气流/馏分
///   沿链呈现, 操作者只会挡住链路。
/// 明说: 以上均为替代演出, 不冒充真人操作。
enum StepAutomationKind: String, CaseIterable, Codable {
    case selfActing    // 器材自演
    case hoverTool     // 悬浮工具
    case roboticArm    // 小型机械臂
    case hoverIgniter  // 悬浮点火
    case selfFlow      // 全链自流转

    var label: String {
        switch self {
        case .selfActing: return "器材自演"
        case .hoverTool: return "悬浮工具"
        case .roboticArm: return "小型机械臂"
        case .hoverIgniter: return "悬浮点火"
        case .selfFlow: return "全链自流转"
        }
    }
    /// 是否需要演出 rig 出场(自演/自流转无操作者, 画面最干净)
    var showsRig: Bool {
        self == .hoverTool || self == .roboticArm || self == .hoverIgniter
    }
}

// MARK: 编排表模型（step-choreography.json）

struct StepChoreographyStep: Codable, Identifiable, Hashable {
    var index: Int
    var text: String
    var action: StepActionKind
    var actionName: String
    var secondary: [StepActionKind]
    var phenomenon: StepPhenomenonKind
    var phenomenonName: String
    var actor: String
    var automation: StepAutomationKind
    var duration: Double
    var caption: String
    var equationIndex: Int
    var id: Int { index }
    /// 本步动作序列: 次动作先行(如先点燃再加热), 主动作占后半程
    var sequence: [StepActionKind] { secondary + [action] }
}

struct StepChoreographyExperiment: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var category: String
    var template: String
    var scenePhenomenon: String
    var colorStart: UInt32
    var colorEnd: UInt32
    var paramName: String
    var paramUnit: String
    var paramMin: Double
    var paramMax: Double
    var paramDefault: Double
    var totalDuration: Double
    var steps: [StepChoreographyStep]

    /// 全局进度(0...1) -> (步号, 步内进度), 按各步时长加权累计
    func locate(progress: Double) -> (step: Int, stepProgress: Double) {
        guard !steps.isEmpty else { return (0, 0) }
        let total = max(totalDuration, 0.001)
        var t = min(max(progress, 0), 1) * total
        for (i, s) in steps.enumerated() {
            if t < s.duration || i == steps.count - 1 {
                return (i, min(max(t / max(s.duration, 0.001), 0), 1))
            }
            t -= s.duration
        }
        return (steps.count - 1, 1)
    }
    /// 跳步落点: 该步片段 at(0...1) 处的全局进度
    func progress(forStep step: Int, at fraction: Double = 0.02) -> Double {
        guard steps.indices.contains(step) else { return 0 }
        let before = steps[..<step].reduce(0) { $0 + $1.duration }
        return min(max((before + steps[step].duration * fraction)
                       / max(totalDuration, 0.001), 0), 1)
    }
}

struct StepActionLibraryEntry: Codable, Hashable {
    var id: String
    var name: String
    var duration: Double
    var automation: String
    var caption: String
    var usedSteps: Int
}

struct StepChoreographyDocument: Codable {
    var version: Int
    var generatedBy: String
    var experimentCount: Int
    var stepCount: Int
    var actionLibrary: [StepActionLibraryEntry]
    var experiments: [StepChoreographyExperiment]
}

enum StepChoreographyStore {
    private static let document: StepChoreographyDocument? = {
        for sub in [nil, "Resources"] as [String?] {
            if let url = Bundle.main.url(forResource: "step-choreography",
                                         withExtension: "json",
                                         subdirectory: sub),
               let data = try? Data(contentsOf: url),
               let doc = try? JSONDecoder().decode(
                   StepChoreographyDocument.self, from: data) {
                return doc
            }
        }
        return nil
    }()
    private static let byID: [String: StepChoreographyExperiment] = {
        Dictionary(uniqueKeysWithValues:
            (document?.experiments ?? []).map { ($0.id, $0) })
    }()
    static var coveredExperiments: Int { byID.count }
    static var coveredSteps: Int {
        byID.values.reduce(0) { $0 + $1.steps.count }
    }

    /// 取编排; 资源缺失时按实验步骤合成观察步兜底(不白屏, 计数如实为 0 覆盖)
    static func choreography(for item: Experiment,
                             config: ExperimentSceneConfig)
        -> StepChoreographyExperiment {
        if let hit = byID[item.id], hit.steps.count == item.steps.count {
            return hit
        }
        let texts = item.steps.isEmpty
            ? ["观察装置", "进行反应", "记录现象"] : item.steps
        let steps = texts.enumerated().map { i, text in
            StepChoreographyStep(
                index: i, text: text, action: .observeCompare,
                actionName: "观察对比", secondary: [],
                phenomenon: .colorChange, phenomenonName: "溶液变色",
                actor: item.apparatus.first ?? "主反应器",
                automation: .selfActing, duration: 4.0,
                caption: "容器自移凑近观察位", equationIndex: -1)
        }
        return StepChoreographyExperiment(
            id: item.id, name: item.name, category: item.category,
            template: config.template, scenePhenomenon: config.phenomenon,
            colorStart: config.colorStart, colorEnd: config.colorEnd,
            paramName: config.paramName, paramUnit: config.paramUnit,
            paramMin: config.paramMin, paramMax: config.paramMax,
            paramDefault: config.paramDefault,
            totalDuration: steps.reduce(0) { $0 + $1.duration },
            steps: steps)
    }
}

// MARK: 缓动与关键帧轨道

enum StepEasing: String, Codable {
    case linear, easeIn, easeOut, easeInOut, spring, bezier

    func value(_ t: Double) -> Double {
        let t = min(max(t, 0), 1)
        switch self {
        case .linear: return t
        case .easeIn: return t * t * t
        case .easeOut: return 1 - pow(1 - t, 3)
        case .easeInOut:
            return t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2
        case .spring:
            // 欠阻尼弹簧解析解(ζ=0.72): 落位带轻微过冲回稳(重力感)
            let zeta = 0.72, omega = 9.0
            let wd = omega * sqrt(1 - zeta * zeta)
            let env = exp(-zeta * omega * t)
            return 1 - env * (cos(wd * t)
                              + zeta / sqrt(1 - zeta * zeta) * sin(wd * t))
        case .bezier:
            // 三次贝塞尔 (0.22, 0.9) (0.36, 1.0): 倾倒/移液的先快后稳
            let u = 1 - t
            return 3 * u * u * t * 0.9 + 3 * u * t * t * 1.0 + t * t * t
        }
    }
}

/// 单值关键帧轨道: (时刻 0...1, 值, 到达该帧的缓动)
struct StepTrack {
    var keys: [(time: Double, value: Double, easing: StepEasing)]
    func sample(_ t: Double) -> Double {
        guard let first = keys.first else { return 0 }
        if t <= first.time { return first.value }
        for i in 1..<keys.count {
            let a = keys[i - 1], b = keys[i]
            if t <= b.time {
                let f = (t - a.time) / max(b.time - a.time, 1e-9)
                return a.value + (b.value - a.value) * b.easing.value(f)
            }
        }
        return keys[keys.count - 1].value
    }
}

/// 位姿关键帧: 位置/欧拉角/缩放/钳口闭合/不透明度同轨插值
struct StepPose {
    var position: Vec3
    var euler: Vec3 = Vec3(x: 0, y: 0, z: 0)
    var scale: Double = 1
    var clampClose: Double = 0.5  // 机械臂钳口/稳定环闭合量
    var opacity: Double = 1
    static func lerp(_ a: StepPose, _ b: StepPose, _ t: Double) -> StepPose {
        func m(_ x: Double, _ y: Double) -> Double { x + (y - x) * t }
        return StepPose(
            position: Vec3(x: m(a.position.x, b.position.x),
                           y: m(a.position.y, b.position.y),
                           z: m(a.position.z, b.position.z)),
            euler: Vec3(x: m(a.euler.x, b.euler.x),
                        y: m(a.euler.y, b.euler.y),
                        z: m(a.euler.z, b.euler.z)),
            scale: m(a.scale, b.scale), clampClose: m(a.clampClose, b.clampClose),
            opacity: m(a.opacity, b.opacity))
    }
}

struct StepPoseTrack {
    var keys: [(time: Double, pose: StepPose, easing: StepEasing)]
    func sample(_ t: Double) -> StepPose {
        guard let first = keys.first else {
            return StepPose(position: Vec3(x: 0, y: -10, z: 0), opacity: 0)
        }
        if t <= first.time { return first.pose }
        for i in 1..<keys.count {
            let a = keys[i - 1], b = keys[i]
            if t <= b.time {
                let f = (t - a.time) / max(b.time - a.time, 1e-9)
                return StepPose.lerp(a.pose, b.pose, b.easing.value(f))
            }
        }
        return keys[keys.count - 1].pose
    }
}

// MARK: 参数联动（浓度/温度/电压/用量 -> 动画结果真实变化）

struct StepAnimationParameters: Hashable {
    var concentration: Double = 0.5   // 0...1 归一浓度
    var temperatureC: Double = 25
    var voltage: Double = 6
    var amountML: Double = 15

    /// 由实验主参数(config)+用量滑杆派生: 主参数是什么就驱动什么,
    /// 其余量取化学上合理的耦合(加热升温、浓度提速、电压提析出)。
    static func make(config: ExperimentSceneConfig,
                     paramValue: Double, amount: Double)
        -> StepAnimationParameters {
        var p = StepAnimationParameters(amountML: amount)
        let span = max(config.paramMax - config.paramMin, 0.0001)
        let norm = min(max((paramValue - config.paramMin) / span, 0), 1)
        if config.paramUnit == "℃" || config.paramName.contains("温度") {
            p.temperatureC = paramValue
            p.concentration = 0.35 + 0.4 * min(amount / 30, 1)
        } else if config.paramUnit == "V" || config.paramName.contains("电压") {
            p.voltage = paramValue
            p.concentration = 0.3 + 0.5 * norm
        } else if config.paramName.contains("浓度") {
            p.concentration = norm
            p.temperatureC = 25 + 35 * norm
        } else {
            p.concentration = 0.25 + 0.65 * norm
            p.temperatureC = 25 + 45 * norm
        }
        return p
    }

    /// 相对反应速率: 温度每升 10℃ 约翻倍(范特霍夫粗估) × 浓度因子
    var rateFactor: Double {
        pow(2.0, (temperatureC - 25) / 10) * (0.45 + 1.1 * concentration)
    }
    /// 气泡/气体出生率倍率(封顶防粒子爆炸)
    var bubbleFactor: Double { min(max(rateFactor, 0.25), 3.2) }
    /// 颜色深度: 浓度越高显色越深(0.35...1)
    var colorDepth: Double { 0.35 + 0.65 * concentration }
    /// 电极析出速率倍率(电压驱动, 低于分解电压近乎停滞)
    var depositFactor: Double {
        voltage < 1.2 ? 0.05 : min(0.25 + voltage / 6, 2.4)
    }
    /// 温度计目标读数: 环境 + 加热贡献(动作层按加热步再叠加)
    var thermometerTarget: Double { temperatureC }
}

// MARK: DIY 接口（H 线台面复用: 正确播全过程 / 选错播错误后果）

enum StepAnimationOutcome: Hashable {
    case correct
    case wrong(reason: String)   // 如「洗气瓶长短管接反」
}

struct DiyAnimationRequest: Hashable {
    var experimentID: String
    var outcome: StepAnimationOutcome
    var parameters: StepAnimationParameters
}

// MARK: 单帧编排结果（动作层/播放器共用）

struct StepAnimationFrame: Hashable {
    var stepIndex: Int
    var stepProgress: Double          // 步内 0...1
    var subAction: StepActionKind     // 当前子动作(次动作或主动作)
    var subProgress: Double           // 子动作内 0...1
    var phenomenon: StepPhenomenonKind
    var phenomenonIntensity: Double   // 0...1.6 现象强度(参数联动后)
    var flameGate: Double             // 0 未点燃 / 1 燃烧中(点燃步内渐入)
    var gasFlowGate: Double           // 气体链流动门
    var liquidTransfer: Double        // 本步液体转移量 0...1(液面联动)
    var colorT: Double                // 主液颜色插值位置
    var outcome: StepAnimationOutcome
    var caption: String               // 当前动作解说(模型下方显示, 不堆模型内)

    var isWrong: Bool {
        if case .wrong = outcome { return true }
        return false
    }
}

enum StepAnimationEngine {
    /// 由全局进度+参数+结果求一帧编排。纯函数: 拖动进度/单步/重播
    /// 都只是换 progress 输入, 画面严格由帧决定, 无隐藏状态漂移。
    static func frame(choreography: StepChoreographyExperiment,
                      progress: Double,
                      parameters: StepAnimationParameters,
                      outcome: StepAnimationOutcome = .correct)
        -> StepAnimationFrame {
        let (stepIdx, stepP) = choreography.locate(progress: progress)
        guard choreography.steps.indices.contains(stepIdx) else {
            return StepAnimationFrame(
                stepIndex: 0, stepProgress: 0, subAction: .observeCompare,
                subProgress: 0, phenomenon: .none, phenomenonIntensity: 0,
                flameGate: 0, gasFlowGate: 0, liquidTransfer: 0, colorT: 0,
                outcome: outcome, caption: "")
        }
        let step = choreography.steps[stepIdx]
        // 子动作切片: 次动作各占 18%, 主动作占剩余(>=46%)
        let seq = step.sequence
        let subShare = seq.count > 1 ? 0.18 : 0
        var subAction = step.action
        var subP = stepP
        var cursor = 0.0
        for (i, act) in seq.enumerated() {
            let share = i == seq.count - 1
                ? 1 - subShare * Double(seq.count - 1) : subShare
            if stepP < cursor + share || i == seq.count - 1 {
                subAction = act
                subP = min(max((stepP - cursor) / max(share, 0.001), 0), 1)
                break
            }
            cursor += share
        }
        let wrong: Bool = { if case .wrong = outcome { return true }
                            return false }()
        // 现象强度: 步内先渐入后保持, 参数(速率/浓度/电压)真实调制;
        // 选错时预期现象不出现(强度压到近零, 改冒烟由动作层呈现)
        let ramp = StepEasing.easeInOut.value(min(stepP * 1.6, 1))
        var intensity = ramp * (0.45 + 0.55 * parameters.colorDepth)
        if step.phenomenon == .bubbles || subAction.gasChain {
            intensity *= min(parameters.bubbleFactor, 1.6)
        }
        if subAction.electric {
            intensity *= min(parameters.depositFactor, 1.5)
        }
        if wrong { intensity *= 0.06 }
        // 火焰门: 点燃步内 55% 处悬浮火柴凑近灯芯后渐入; 加热类步保持;
        // 其余步若本实验有酒精灯且已过点燃步, 保持小火(由场景层决定显隐)
        var flame = 0.0
        if subAction == .igniteLamp {
            flame = StepEasing.easeOut.value(
                min(max((subP - 0.55) / 0.3, 0), 1))
        } else if subAction.heats || step.action.heats {
            flame = 0.65 + 0.35 * ramp
        }
        // 已点燃后后续步保持燃烧(酒精灯不会因切步熄灭), 除非本步是冷却
        let heatedBefore = choreography.steps[..<stepIdx].contains {
            $0.action.heats || $0.secondary.contains { $0.heats }
        }
        if heatedBefore && step.action != .dryCool {
            flame = max(flame, 0.55)
        }
        if wrong { flame *= 0.35 }
        let gasStarted = choreography.steps[...stepIdx].contains {
            $0.action.gasChain
        }
        let gasGate = gasStarted
            ? (0.35 + 0.65 * ramp) * (wrong ? 0.15 : 1) : 0
        let transfer = subAction.transfersLiquid
            ? StepEasing.easeInOut.value(
                min(max((subP - 0.35) / 0.5, 0), 1)) : 0
        // 主液颜色: 全程进度为主, 本步现象再推一格(变色步更明显)
        let colorT = min(max(progress * 0.85
                             + (step.phenomenon == .colorChange
                                ? 0.15 * ramp : 0), 0), 1)
        let caption: String
        if wrong, case .wrong(let reason) = outcome {
            caption = "装置异常：\(reason)，预期现象没有出现"
        } else if subAction != step.action {
            caption = "\(step.actionName) · 准备中"
        } else {
            caption = step.caption
        }
        return StepAnimationFrame(
            stepIndex: stepIdx, stepProgress: stepP,
            subAction: subAction, subProgress: subP,
            phenomenon: wrong ? .smoke : step.phenomenon,
            phenomenonIntensity: min(intensity, 1.6),
            flameGate: flame, gasFlowGate: gasGate,
            liquidTransfer: transfer, colorT: colorT,
            outcome: outcome, caption: caption)
    }

    /// DIY 入口: H 线台面传 request+progress 即得帧(与实验页同引擎)
    static func frame(request: DiyAnimationRequest,
                      choreography: StepChoreographyExperiment,
                      progress: Double) -> StepAnimationFrame {
        frame(choreography: choreography, progress: progress,
              parameters: request.parameters, outcome: request.outcome)
    }
}

// MARK: 性能预算（粒子池分档, 降档明说不悄悄缩水）

struct StepAnimationBudget: Hashable {
    var particlePool: Int      // 现象粒子池(气泡/沉淀/晶体共用上限)
    var dropletPool: Int       // 液滴池
    var automationSegments: Int  // 机械臂/稳定环几何段数基准
    var streamSegments: Int    // 液柱管段数
    var fpsCap: Int            // 硬上限 60
    var note: String           // 当前档位说明(播放器明示)

    static func current() -> StepAnimationBudget {
        let render = RenderSettings.shared
        let scale = render.particleScale
        let fps = min(render.effectiveFPS, 60)
        let tier: String
        switch render.quality {
        case .fine: tier = "精细档"
        case .balanced: tier = "均衡档"
        case .smooth: tier = "流畅档"
        case .lowPower: tier = "低功耗档"
        }
        let thermal = render.thermalNote.isEmpty
            ? "" : "（\(render.thermalNote)）"
        return StepAnimationBudget(
            particlePool: max(36, Int(160 * scale)),
            dropletPool: max(10, Int(36 * scale)),
            automationSegments: render.effectiveLOD >= 2 ? 40
                : (render.effectiveLOD == 1 ? 28 : 18),
            streamSegments: render.effectiveLOD >= 1 ? 20 : 12,
            fpsCap: fps,
            note: "\(tier) · \(fps)fps 封顶 · 动画粒子 \(Int(scale * 100))%\(thermal)")
    }
}

// MARK: 播放器状态机（供 DIY/全屏复用; 实验页以绑定方式接入同一语义）

final class StepAnimationPlayer: ObservableObject {
    @Published var progress: Double = 0
    @Published var playing = false
    @Published var speed: Double = 1
    let choreography: StepChoreographyExperiment

    init(choreography: StepChoreographyExperiment) {
        self.choreography = choreography
    }
    var stepIndex: Int { choreography.locate(progress: progress).step }
    func play() {
        if progress >= 1 { progress = 0 }
        playing = true
    }
    func pause() { playing = false }
    func toggle() { playing ? pause() : play() }
    func replay() { progress = 0; playing = true }
    func seek(_ value: Double) {
        progress = min(max(value, 0), 1)
    }
    func stepForward() {
        playing = false
        let next = min(stepIndex + 1, choreography.steps.count - 1)
        progress = choreography.progress(forStep: next, at: 0.35)
    }
    func stepBackward() {
        playing = false
        let prev = max(stepIndex - 1, 0)
        progress = choreography.progress(forStep: prev, at: 0.35)
    }
    func jump(toStep step: Int) {
        playing = false
        progress = choreography.progress(forStep: step, at: 0.35)
    }
    /// 渲染/计时循环调用: dt 秒 -> 进度(总时长为编排表真实秒数)
    func tick(dt: Double) {
        guard playing else { return }
        progress = min(progress + dt * speed
                       / max(choreography.totalDuration, 0.001), 1)
        if progress >= 1 { playing = false }
    }
}
