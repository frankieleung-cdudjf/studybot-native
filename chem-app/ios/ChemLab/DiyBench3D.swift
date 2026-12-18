import SwiftUI
import SceneKit
import UIKit

// MARK: - DIY 实验台质感强化（任务 H，只针对 iOS IPA）
//
// 搭建阶段不再是「胶囊按钮选完才看 3D」：实验台常驻——耐酸碱台面、
// 通风橱/试剂架/水槽/窗光背景、槽位光圈垫、器材托盘（3D 迷你实物 +
// SwiftUI 可拖拽筹码）、拖放吸附落点阴影与触觉、选错真实后果演出、
// 条件滑杆联动火焰/液色/表针/液面、宏观台面 ↔ 微观舞台同质感。
// 覆盖口径与 scripts/diy_bench_audit.py 一一对应（改分类两处同步）：
// 7 大类 / 111 实验 / 381 槽位 / 1415 选项 / 268 条件全量适配，
// 无专属实物场景的实验为 0（每实验至少器材/试剂/电极/导线其一实物化，
// 操作顺序与安全类选项以流程卡实物呈现，不冒充仪器）。
// 性能：共享几何/材质（GeoCache/Chem3D 缓存）、背景与粒子按
// RenderSettings LOD/粒子档削减、离屏停渲染、dismantle 释放场景；
// 60fps 封顶与 MSAA≤2x 由 Chem3D.configure 硬钳制，降档在卡面明说。
// 外观：页面 chrome 随三档外观自适应，3D 台面恒为深色 CG 舞台
// （与既有 DiyStageCard 同标准），不锁全局暗色。

// MARK: - 分类器（选项实物化 / 条件联动 / 后果视觉）

enum DiyBenchItemKind: String {
    case apparatus   // 逐件建模仪器（ApparatusFactory，含 OBJ 手工模型）
    case reagent     // 试剂瓶（玻璃+液体弯月面+标签+滚花盖）
    case electrode   // 电极板（金属拉丝/石墨/塑料绝缘板）
    case wire        // 导线/盐桥/隔膜连接件
    case card        // 操作顺序/安全流程卡（站立铭牌，不冒充仪器）
    case generic     // 通用器材盒兜底（带标签，计数见审计脚本）
}

enum DiyBenchConditionKind: String {
    case temperature, concentration, voltage, ph, volume, time, spacing, generic
}

enum DiyBenchConsequence: String {
    case none        // 无明显现象（灰暗液体 + 铭牌）
    case colorChange // 变色/褪色/生锈色
    case precipitate // 沉淀/浑浊/析晶
    case bubbles     // 剧烈冒泡/气体逸出
    case smoke       // 冒烟/飞溅/倒吸等危险后果
}

enum DiyBenchClassifier {
    private static let apparatusKeys = [
        "滴定管", "容量瓶", "蒸馏烧瓶", "圆底烧瓶", "烧瓶", "锥形瓶", "冷凝管",
        "分液漏斗", "漏斗", "集气瓶", "干燥器", "试管", "U形管", "燃烧管",
        "吸收管", "量气管", "烧杯", "水槽", "层析缸", "酒精灯", "喷灯",
        "铁架台", "天平", "秒表", "计算器", "坩埚", "蒸发皿", "温度计",
        "密度计", "pH计", "电流表", "电压表", "量热计", "电解器", "演示器",
        "蓄电池", "发生器", "搅拌器", "滴管", "移液管", "量筒", "毛细管",
        "注射器", "电解槽", "电源", "充电器", "风扇", "水浴", "研钵",
        "镊子", "小刀", "玻璃棒", "搅拌棒", "坩埚钳", "砂纸", "泥三角",
        "沸石", "碎瓷片", "钴玻璃", "启普发生器", "试纸", "滤纸", "木条",
        "棉花", "纱布", "气球", "晶胞", "球棍", "模型", "导管", "洗气瓶",
        "平衡球", "蒸馏装置", "激光笔", "数据表", "资料", "图表", "卡片", "图像",
    ]
    private static let reagentKeys = [
        "盐酸", "硫酸", "硝酸", "氢氧化钠", "氢氧化钙", "石灰水", "食盐水",
        "氯化钠", "硫酸铜", "氯化铁", "醋酸", "硝酸银", "碳酸钠", "石蕊",
        "酚酞", "甲基橙", "蒸馏水", "溶液", "试剂", "乙醇", "乙酸", "氨水",
        "双氧水", "过氧化氢", "高锰酸钾", "碘", "溴", "淀粉", "氯水", "纯水",
        "葡萄糖", "蔗糖", "油脂", "植物油", "琼脂", "干燥剂", "催化剂",
        "大理石", "电石", "锌粒", "铝片", "镁条", "铁钉", "铜片", "锌片", "铁片",
    ]
    private static let electrodeKeys = [
        "电极", "锌片", "铜片", "铁片", "铜板", "粗铜", "纯铜", "石墨",
        "铂丝", "铁丝", "铜丝", "锌棒", "铜棒", "铁棒", "锌块", "铜块",
        "石墨块", "塑料片", "塑料板", "钛", "铁板", "多孔", "待镀",
        "阴极", "阳极", "负极", "正极",
    ]
    private static let wireKeys = [
        "导线", "盐桥", "连接", "接电源", "接正极", "接负极", "短接",
        "交换膜", "隔膜", "滤纸条",
    ]
    private static let cardSlotKeys = [
        "操作顺序", "安全", "后处理", "对照", "观察", "判断", "检验",
        "接法", "设置", "处理", "安排", "环境", "要求", "密度", "周期",
    ]
    private static let cardLabelKeys = [
        "→", "先", "后", "直接", "对着", "倒回", "倒入", "拿取", "闻",
        "加热到", "放置", "只做", "同时改变", "打磨", "久泡", "油污",
        "适中", "超大", "无电流",
    ]

    static func itemKind(slotLabel: String, optionLabel: String) -> DiyBenchItemKind {
        if slotLabel.contains("操作顺序") || slotLabel.contains("安全") {
            return .card
        }
        if electrodeKeys.contains(where: { optionLabel.contains($0) }),
           !optionLabel.contains("溶液"), !optionLabel.contains("入硫酸"),
           !optionLabel.contains("入槽"), optionLabel.count <= 12 {
            return .electrode
        }
        if wireKeys.contains(where: { optionLabel.contains($0) }),
           optionLabel.count <= 22 {
            return .wire
        }
        if apparatusKeys.contains(where: { optionLabel.contains($0) }) {
            return .apparatus
        }
        if reagentKeys.contains(where: { optionLabel.contains($0) }) {
            return .reagent
        }
        if cardSlotKeys.contains(where: { slotLabel.contains($0) })
            || cardLabelKeys.contains(where: { optionLabel.contains($0) })
            || optionLabel.count > 16 {
            return .card
        }
        return .generic
    }

    static func conditionKind(_ condition: DiyCondition) -> DiyBenchConditionKind {
        let label = condition.label, unit = condition.unit
        if label.contains("温度") || unit == "℃" { return .temperature }
        if label.contains("电压") || unit == "V" { return .voltage }
        if label.contains("酸碱") || unit == "pH" { return .ph }
        if label.contains("浓度") || unit.contains("mol") || unit == "%" {
            return .concentration
        }
        if label.contains("用量") || label.contains("体积") || unit == "mL" {
            return .volume
        }
        if label.contains("时间") || ["min", "d", "s"].contains(unit) {
            return .time
        }
        if label.contains("间距") || label.contains("长度") || unit == "cm" {
            return .spacing
        }
        // 长尾条件映射到最近联动件（268 条件全量有联动，generic=0）
        if label.contains("流量") || label.contains("质量") { return .volume }
        if label.contains("密度") { return .concentration }
        if label.contains("电阻") { return .voltage }
        return .generic
    }

    /// 后果分类：错误选项文案关键词优先，兜底用实验现象类型。
    /// 只在判定失败后演出，不在搭建中提前泄露对错（反馈文案沿用既有）。
    static func consequence(option: DiyOption,
                            config: ExperimentSceneConfig) -> DiyBenchConsequence {
        let text = option.label + option.feedback
        if ["冒烟", "烟雾", "燃烧", "爆炸", "飞溅", "喷出", "倒吸", "破裂", "炸裂"]
            .contains(where: { text.contains($0) }) { return .smoke }
        if ["气泡", "冒气", "气体逸出", "产生气体", "放出气体"]
            .contains(where: { text.contains($0) }) { return .bubbles }
        if ["沉淀", "浑浊", "析出", "晶体", "结晶"]
            .contains(where: { text.contains($0) }) { return .precipitate }
        if ["无明显", "不反应", "无反应", "没有现象", "无现象", "不通电",
            "无电流", "不导电", "绝缘"]
            .contains(where: { text.contains($0) }) { return .none }
        if ["变色", "颜色", "褪色", "变红", "变蓝", "变紫", "变黄", "变黑", "锈"]
            .contains(where: { text.contains($0) }) { return .colorChange }
        switch config.phenomenon {
        case "bubbles": return .bubbles
        case "precipitate", "crystals": return .precipitate
        case "smoke", "sparks", "flameColor": return .smoke
        default: return .colorChange
        }
    }

    /// 试剂液体色（瓶内液体 + 标签色带同源，常见试剂按真实观感）
    static func reagentHex(_ label: String) -> UInt32 {
        if label.contains("硫酸铜") { return 0x2563EB }
        if label.contains("氯化铁") { return 0xB45309 }
        if label.contains("高锰酸钾") { return 0x7C3AED }
        if label.contains("石蕊") { return 0x6D28D9 }
        if label.contains("酚酞") { return 0xF9A8D4 }
        if label.contains("甲基橙") { return 0xF97316 }
        if label.contains("碘") { return 0x92400E }
        if label.contains("溴") { return 0x9A3412 }
        if label.contains("氯水") { return 0xA3E635 }
        if label.contains("石灰水") || label.contains("氢氧化钙") { return 0xE7E5E4 }
        if label.contains("植物油") || label.contains("油脂") { return 0xFACC15 }
        if label.contains("浓硫酸") || label.contains("浓盐酸")
            || label.contains("浓硝酸") { return 0xFDE68A }
        if label.contains("氨水") { return 0xBAE6FD }
        if label.contains("乙醇") || label.contains("乙酸") { return 0xE0F2FE }
        return 0x7DD3FC
    }

    /// 背景架瓶降饱和: 向灰蓝混合55%, 保留色相身份但退后
    /// 不抢主体(品红/高饱和饰边修复); 台面放置的试剂瓶仍用
    /// reagentHex 原色, 身份可辨不受影响。
    static func backdropHex(_ label: String) -> UInt32 {
        let hex = reagentHex(label)
        func mix(_ shift: UInt32, _ target: UInt32) -> UInt32 {
            let a = (hex >> shift) & 0xFF, b = (target >> shift) & 0xFF
            return (a * 45 + b * 55) / 100
        }
        let t: UInt32 = 0x3D5560
        return (mix(16, t) << 16) | (mix(8, t) << 8) | mix(0, t)
    }

    /// 电极材质（锌/铜/铁/石墨/铂/塑料绝缘一眼可辨）
    static func electrodeMaterialName(_ label: String) -> String {
        if label.contains("铜") { return "copper" }
        if label.contains("锌") { return "zinc" }
        if label.contains("石墨") { return "graphite" }
        if label.contains("铂") { return "platinum" }
        if label.contains("铁") { return "iron" }
        if label.contains("塑料") { return "teal_plastic" }
        return "brushed_steel"
    }

    static func itemIcon(_ kind: DiyBenchItemKind) -> String {
        switch kind {
        case .apparatus: return chemSymbol("flask.fill")
        case .reagent: return "drop.fill"
        case .electrode: return "bolt.fill"
        case .wire: return "link"
        case .card: return chemSymbol("list.clipboard.fill")
        case .generic: return "shippingbox.fill"
        }
    }
}

/// 触觉反馈（放置轻震 / 判定成功失败 / 槽位切换），全 app 首处统一入口
enum DiyHaptics {
    static func place() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    static func hover() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}

// MARK: - 台面输入（SwiftUI → 控制器，值变化才重建对应部件）

struct DiyBenchInput: Equatable {
    /// slotId -> optionId（已放置）
    var placed: [String: String] = [:]
    var focusedSlotId: String? = nil
    /// 条件归一化 0...1，-1 = 本实验无此条件（对应联动件隐藏/静止）
    var temperature: Double = -1
    var concentration: Double = -1
    var voltage: Double = -1
    var ph: Double = -1
    var volume: Double = -1
    var time: Double = -1
    var spacing: Double = -1
    /// 后果演出（nil = 搭建中/成功，不演出）
    var consequence: DiyBenchConsequence? = nil
    /// 拖拽筹码悬停台面上方（槽位光圈放大提示吸附）
    var dragHover: Bool = false
}

// MARK: - DIY 实验台场景控制器

final class DiyBenchSceneController: ChemSceneController {
    private let item: Experiment
    private let config: ExperimentSceneConfig
    private let slots: [DiySlot]
    private let benchTopY = -1.45
    private let content = SCNNode()

    private var padRings: [String: SCNMaterial] = [:]
    private var padGhosts: [String: SCNNode] = [:]
    private var padPositions: [String: Vec3] = [:]
    private var placedNodes: [String: SCNNode] = [:]
    private var placedOptionIds: [String: String] = [:]
    private var dropAnimStart: [String: Double] = [:]
    private var trayNode: SCNNode?
    private var traySlotId: String?

    private var reactorLiquid: LiquidHandle?
    private var flame: FlameHandle?
    private var meterNeedle: SCNNode?
    private var meterPlate: SCNNode?
    private var meterPlateBucket = -1
    private var wireGlowMaterial: SCNMaterial?
    private var spacingPlates: [SCNNode] = []
    private var consequenceNode: SCNNode?
    private var consequenceSystems: [String: SCNParticleSystem] = [:]
    private var sedimentNode: SCNNode?
    private var nonePlate: SCNNode?
    private var timeRing: SCNNode?
    private var input = DiyBenchInput()
    private var phase = 0.0

    private let showMeter: Bool
    private let showFlame: Bool
    private var isHeating: Bool {
        showFlame
            || ["heating", "gasPrep", "distillation", "flame"]
                .contains(config.template)
    }
    private var isElectroBench: Bool {
        showMeter
            || ["galvanic", "electrolysis"].contains(config.template)
            || item.category == "电化学"
    }
    private var lod: Int { RenderSettings.shared.effectiveLOD }

    init(item: Experiment, config: ExperimentSceneConfig, slots: [DiySlot],
         showMeter: Bool = false, showFlame: Bool = false) {
        self.item = item
        self.config = config
        self.slots = slots
        self.showMeter = showMeter
        self.showFlame = showFlame
        super.init(worldOffsetY: 0.25,
                   preset: item.category == "电化学"
                       ? .electrochemistry : .bench)
        defaultAzimuth = 0.36
        defaultElevation = 0.34
        defaultDistance = 12.4
        defaultFocus = Vec3(x: 0, y: -0.25, z: 0)
        contentHalfWidth = 4.7
        contentHalfHeight = 2.2
        build()
        placeDefaultCamera()
    }

    // MARK: 布景总装

    private func build() {
        world.addChildNode(content)
        rotateNode = content
        buildBackdrop()
        buildBench()
        buildReactor()
        buildSlotPads()
        buildConsequenceFX()
    }

    private func node(_ geo: SCNGeometry, _ mat: SCNMaterial, at pos: Vec3,
                      parent: SCNNode? = nil, shadow: Bool = true) -> SCNNode {
        let n = NodeKit.node(geo, mat, at: pos, castShadow: shadow)
        (parent ?? content).addChildNode(n)
        return n
    }
    private func mat(_ name: String) -> SCNMaterial {
        Chem3D.clone(Chem3D.material(name))
    }
    private func colorMat(_ hex: UInt32, roughness: CGFloat = 0.45,
                          metalness: CGFloat = 0, alpha: CGFloat = 1,
                          emissive: CGFloat = 0) -> SCNMaterial {
        Chem3D.clone(Chem3D.colorMaterial(hex, roughness: roughness,
                                          metalness: metalness, alpha: alpha,
                                          emissive: emissive))
    }

    /// 背景实验室：瓷砖墙 + 窗光（含光束）+ 通风橱 + 双层试剂架。
    /// 全部压暗/雾化退后，景深层次不抢主体；瓶数按 LOD 削减。
    private func buildBackdrop() {
        let wallTex = LabelKit.texture(
            "diy-bench-wall", size: CGSize(width: 1024, height: 576)) { ctx, size in
            let colors = [uiColor(0x0C3842).cgColor, uiColor(0x04161C).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: colors, locations: [0, 1]) {
                ctx.drawLinearGradient(grad, start: .zero,
                                       end: CGPoint(x: 0, y: size.height),
                                       options: [])
            }
            // 实验室瓷砖缝 + 上部通风管线阴影带
            ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.055).cgColor)
            ctx.setLineWidth(1.4)
            for i in 0...16 {
                ctx.move(to: CGPoint(x: CGFloat(i) * 64, y: 0))
                ctx.addLine(to: CGPoint(x: CGFloat(i) * 64, y: size.height))
            }
            for i in 0...9 {
                ctx.move(to: CGPoint(x: 0, y: CGFloat(i) * 64))
                ctx.addLine(to: CGPoint(x: size.width, y: CGFloat(i) * 64))
            }
            ctx.strokePath()
            ctx.setFillColor(UIColor.black.withAlphaComponent(0.30).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: size.width, height: 54))
        }
        let wallMat = SCNMaterial()
        wallMat.lightingModel = .physicallyBased
        wallMat.diffuse.contents = wallTex
        wallMat.roughness.contents = 0.94
        node(GeoCache.plane(21, 11.5), wallMat,
             at: Vec3(x: 0, y: 1.5, z: -4.1), shadow: false)
        // 地面（低粗糙清漆，承接台面/窗光的弱反射感）
        let floorMat = colorMat(0x0A2A30, roughness: 0.38)
        floorMat.clearCoat.contents = 0.20
        floorMat.clearCoatRoughness.contents = 0.22
        let floor = node(GeoCache.plane(36, 24), floorMat,
                         at: Vec3(x: 0, y: -3.05, z: 2.5), shadow: false)
        floor.eulerAngles = v3(-.pi / 2, 0, 0)

        buildWindow()
        buildFumeHood()
        buildReagentShelf()
    }

    /// 左侧窗光：发光窗格 + 窗框 + 两束斜射光柱（解释主光方向）
    private func buildWindow() {
        let panelMat = colorMat(0x9FC4CE, roughness: 1, emissive: 0.36)
        node(GeoCache.plane(2.9, 3.9), panelMat,
             at: Vec3(x: -5.6, y: 2.0, z: -4.0), shadow: false)
        let frame = mat("cast_iron")
        for (size, pos) in [
            (Vec3(x: 3.06, y: 0.11, z: 0.07), Vec3(x: -5.6, y: 3.99, z: -3.97)),
            (Vec3(x: 3.06, y: 0.11, z: 0.07), Vec3(x: -5.6, y: 0.01, z: -3.97)),
            (Vec3(x: 0.11, y: 4.05, z: 0.07), Vec3(x: -7.08, y: 2.0, z: -3.97)),
            (Vec3(x: 0.11, y: 4.05, z: 0.07), Vec3(x: -4.12, y: 2.0, z: -3.97)),
            (Vec3(x: 0.07, y: 3.9, z: 0.06), Vec3(x: -5.6, y: 2.0, z: -3.97)),
            (Vec3(x: 2.9, y: 0.07, z: 0.06), Vec3(x: -5.6, y: 2.0, z: -3.97)),
        ] {
            node(GeoCache.box(size.x, size.y, size.z), frame, at: pos,
                 shadow: false)
        }
        // 光柱：加色混合半透明斜板，低功耗档（LOD0）不建，省填充率
        guard lod >= 1 else { return }
        let shaftMat = SCNMaterial()
        shaftMat.lightingModel = .constant
        shaftMat.diffuse.contents = uiColor(0xBFEFFF, alpha: 0.055)
        shaftMat.blendMode = .add
        shaftMat.writesToDepthBuffer = false
        shaftMat.isDoubleSided = true
        for (x, w) in [(-4.7, 1.5), (-3.4, 0.9)] {
            let shaft = node(GeoCache.plane(w, 7.5), shaftMat,
                             at: Vec3(x: x, y: 0.4, z: -1.9), shadow: false)
            shaft.eulerAngles = v3(0.5, 0.22, 0.62)
            shaft.renderingOrder = ChemRenderLayer.beam.rawValue
        }
    }

    /// 右后通风橱：柜体 + 玻璃移门（半开）+ 内腔辉光 + 顶部风管
    private func buildFumeHood() {
        let hood = SCNNode()
        hood.position = v3(4.55, benchTopY, -2.55)
        content.addChildNode(hood)
        let shell = mat("brushed_steel")
        let dark = colorMat(0x10262E, roughness: 0.8)
        // 内腔 + 侧壁/顶板/台面
        node(GeoCache.box(2.7, 3.1, 0.12), dark,
             at: Vec3(x: 0, y: 1.55, z: -0.72), parent: hood, shadow: false)
        for sx in [-1.0, 1.0] {
            node(GeoCache.box(0.14, 3.1, 1.55), shell,
                 at: Vec3(x: sx * 1.38, y: 1.55, z: 0), parent: hood,
                 shadow: false)
        }
        node(GeoCache.box(2.9, 0.16, 1.65), shell,
             at: Vec3(x: 0, y: 3.16, z: 0), parent: hood, shadow: false)
        node(GeoCache.box(2.9, 0.12, 1.65), mat("bench"),
             at: Vec3(x: 0, y: 0.06, z: 0), parent: hood, shadow: false)
        // 风管
        node(GeoCache.cylinder(radius: 0.34, height: 1.5, radial: 28), shell,
             at: Vec3(x: 0, y: 3.95, z: -0.25), parent: hood, shadow: false)
        // 内腔灯带 + 橱内两只试剂瓶剪影
        node(GeoCache.box(2.3, 0.05, 0.08),
             colorMat(0x9FC4CE, roughness: 1, emissive: 0.38),
             at: Vec3(x: 0, y: 2.96, z: 0.45), parent: hood, shadow: false)
        for (x, hex) in [(-0.65, UInt32(0x2E4A6B)), (0.15, UInt32(0x5C3D24)),
                         (0.8, UInt32(0x1E4D4A))] {
            let bottle = makeReagentBottle(label: "", hex: hex, scale: 0.78)
            bottle.position = v3(x, 0.12, -0.3)
            hood.addChildNode(bottle)
        }
        // 玻璃移门（半开：下沿抬高，拉手横杆）
        let sash = Chem3D.glassNode(
            geometry: GeoCache.plane(2.62, 1.55),
            at: Vec3(x: 0, y: 2.05, z: 0.78), name: "fume-hood-sash")
        hood.addChildNode(sash)
        node(GeoCache.cylinder(radius: 0.035, height: 2.62, radial: 16),
             shell, at: Vec3(x: 0, y: 1.30, z: 0.82), parent: hood,
             shadow: false).eulerAngles = v3(0, 0, .pi / 2)
        let tag = LabelKit.plateNode("通风橱", active: false, height: 0.24)
        tag.position = v3(0, 3.42, 0.85)
        hood.addChildNode(tag)
    }

    /// 后排双层试剂架：钢架 + 逐瓶玻璃/液体/标签/滚花盖（LOD 削瓶数）
    private func buildReagentShelf() {
        let shelf = SCNNode()
        shelf.position = v3(-1.15, 0, -3.05)
        content.addChildNode(shelf)
        let steel = mat("brushed_steel")
        for sx in [-2.6, 2.6] {
            node(GeoCache.box(0.09, 3.6, 0.09), steel,
                 at: Vec3(x: sx, y: 0.35, z: 0.32), parent: shelf,
                 shadow: false)
            node(GeoCache.box(0.09, 3.6, 0.09), steel,
                 at: Vec3(x: sx, y: 0.35, z: -0.32), parent: shelf,
                 shadow: false)
        }
        let labels = ["稀盐酸", "硫酸铜", "氢氧化钠", "酚酞", "硝酸银",
                      "乙醇", "氯化铁", "石灰水", "高锰酸钾", "蒸馏水",
                      "氨水", "碘液", "醋酸", "石蕊"]
        let perTier = lod == 0 ? 4 : (lod == 1 ? 6 : 7)
        for tier in 0..<2 {
            let y = 0.55 + Double(tier) * 1.55
            node(GeoCache.box(5.5, 0.08, 0.85, chamfer: 0.02), steel,
                 at: Vec3(x: 0, y: y, z: 0), parent: shelf, shadow: false)
            for i in 0..<perTier {
                let label = labels[(tier * 7 + i) % labels.count]
                let bottle = makeReagentBottle(
                    label: label,
                    hex: DiyBenchClassifier.backdropHex(label),
                    scale: 0.72 + Double((i + tier) % 3) * 0.13)
                bottle.position = v3(-2.25 + Double(i) * (4.5 / Double(max(perTier - 1, 1))),
                                     y + 0.04, 0)
                shelf.addChildNode(bottle)
            }
        }
    }

    /// 实验台：耐酸碱台面（bench 贴图 + 清漆反射 + 倒角）+ 前沿金属
    /// 包边与光带 + 柜体抽屉/拉手 + 左侧水槽与弯曲水龙头 + 托盘凹槽
    private func buildBench() {
        let benchMat = mat("bench")
        for prop in [benchMat.diffuse, benchMat.normal,
                     benchMat.roughness, benchMat.metalness] {
            prop.contentsTransform = SCNMatrix4MakeScale(4, 2, 1)
        }
        benchMat.roughness.contents = 0.58
        benchMat.clearCoat.contents = 0.25
        benchMat.clearCoatRoughness.contents = 0.16
        if let env = Chem3D.environmentImage {
            benchMat.reflective.contents = env
            benchMat.reflective.intensity = 0.15
        }
        node(GeoCache.box(10.4, 0.26, 5.6, chamfer: 0.06), benchMat,
             at: Vec3(x: 0, y: benchTopY - 0.13, z: 0.15))
        // 前沿包边（拉丝钢）+ 青绿光带
        node(GeoCache.box(10.4, 0.07, 0.07), mat("brushed_steel"),
             at: Vec3(x: 0, y: benchTopY - 0.05, z: 2.96), shadow: false)
        node(GeoCache.box(10.4, 0.04, 0.04),
             colorMat(Chem3D.tealHex, roughness: 0.4, emissive: 0.32),
             at: Vec3(x: 0, y: benchTopY - 0.16, z: 2.97), shadow: false)
        // 柜体 + 抽屉面 + 拉手
        let cabinet = colorMat(0x12333C, roughness: 0.62)
        node(GeoCache.box(9.9, 1.42, 4.9, chamfer: 0.03), cabinet,
             at: Vec3(x: 0, y: benchTopY - 0.97, z: 0.05))
        let drawerMat = colorMat(0x17414C, roughness: 0.5)
        let handleMat = mat("brushed_steel")
        for i in 0..<4 {
            let x = -3.68 + Double(i) * 2.45
            node(GeoCache.box(2.2, 0.58, 0.05, chamfer: 0.02), drawerMat,
                 at: Vec3(x: x, y: benchTopY - 0.62, z: 2.52), shadow: false)
            node(GeoCache.box(2.2, 0.58, 0.05, chamfer: 0.02), drawerMat,
                 at: Vec3(x: x, y: benchTopY - 1.28, z: 2.52), shadow: false)
            for y in [benchTopY - 0.62, benchTopY - 1.28] {
                let handle = node(
                    GeoCache.cylinder(radius: 0.028, height: 0.85, radial: 14),
                    handleMat, at: Vec3(x: x, y: y + 0.16, z: 2.60),
                    shadow: false)
                handle.eulerAngles = v3(0, 0, .pi / 2)
            }
        }
        buildSink()
        // 器材托盘凹槽（前沿）：浅盘 + 防滑垫，3D 迷你器材站其上
        let trayMat = mat("brushed_steel")
        node(GeoCache.box(8.6, 0.09, 1.15, chamfer: 0.03), trayMat,
             at: Vec3(x: 0, y: benchTopY + 0.045, z: 2.28))
        node(GeoCache.box(8.3, 0.03, 0.92, chamfer: 0.01),
             colorMat(0x0E2E36, roughness: 0.92),
             at: Vec3(x: 0, y: benchTopY + 0.10, z: 2.28), shadow: false)
        for sx in [-1.0, 1.0] {
            node(GeoCache.box(0.07, 0.22, 1.15), trayMat,
                 at: Vec3(x: sx * 4.27, y: benchTopY + 0.11, z: 2.28),
                 shadow: false)
        }
        let trayTag = LabelKit.plateNode("器材托盘 · 拖到台面槽位",
                                         active: true, height: 0.22)
        trayTag.position = v3(0, benchTopY + 0.30, 2.95)
        content.addChildNode(trayTag)
    }

    /// 左侧水槽：凹盆 + 排水口 + 鹅颈水龙头（弯曲管）+ 双把手
    private func buildSink() {
        let sink = SCNNode()
        sink.position = v3(-4.05, benchTopY, 0.55)
        content.addChildNode(sink)
        let steel = mat("brushed_steel")
        node(GeoCache.box(1.55, 0.07, 1.25, chamfer: 0.03), steel,
             at: Vec3(x: 0, y: 0.015, z: 0), parent: sink, shadow: false)
        node(GeoCache.box(1.32, 0.30, 1.02, chamfer: 0.05),
             colorMat(0x1B3038, roughness: 0.35, metalness: 0.7),
             at: Vec3(x: 0, y: -0.10, z: 0), parent: sink, shadow: false)
        node(GeoCache.cylinder(radius: 0.11, height: 0.03, radial: 24),
             colorMat(0x0A1A20, roughness: 0.4, metalness: 0.8),
             at: Vec3(x: 0, y: 0.055, z: 0), parent: sink, shadow: false)
        // 鹅颈龙头：立柱 + 弯曲出水管 + 起泡器
        node(GeoCache.cylinder(radius: 0.055, height: 0.62, radial: 20),
             steel, at: Vec3(x: 0, y: 0.31, z: -0.52), parent: sink)
        let neck = [Vec3(x: 0, y: 0.60, z: -0.52), Vec3(x: 0, y: 0.86, z: -0.50),
                    Vec3(x: 0, y: 0.94, z: -0.28), Vec3(x: 0, y: 0.86, z: -0.05),
                    Vec3(x: 0, y: 0.72, z: 0.02)]
        node(GeoCache.tube(points: neck, radius: 0.042, radial: 20), steel,
             at: Vec3(x: 0, y: 0, z: 0), parent: sink)
        node(GeoCache.cylinder(radius: 0.06, height: 0.10, radial: 20), steel,
             at: Vec3(x: 0, y: 0.66, z: 0.02), parent: sink, shadow: false)
        for sx in [-1.0, 1.0] {
            node(GeoCache.cylinder(radius: 0.045, height: 0.16, radial: 16),
                 steel, at: Vec3(x: sx * 0.42, y: 0.10, z: -0.52),
                 parent: sink, shadow: false)
            let lever = node(GeoCache.box(0.30, 0.035, 0.07, chamfer: 0.015),
                             sx < 0 ? colorMat(0x2563EB, roughness: 0.4)
                                    : colorMat(0xDC2626, roughness: 0.4),
                             at: Vec3(x: sx * 0.42, y: 0.20, z: -0.52),
                             parent: sink, shadow: false)
            lever.eulerAngles = v3(0, sx * 0.5, 0)
        }
    }

    // MARK: 试剂瓶（玻璃双壁 + 液体体积弯月面 + 纸标签 + 滚花盖）

    private func makeReagentBottle(label: String, hex: UInt32,
                                   scale: Double) -> SCNNode {
        let root = SCNNode()
        root.scale = v3(scale, scale, scale)
        // 瓶身双壁 lathe（外壁→瓶口 rim→内壁），玻璃两层近似
        let profile: [(Double, Double)] = [
            (0.001, 0.02), (0.30, 0.02), (0.345, 0.07), (0.345, 0.78),
            (0.30, 0.94), (0.165, 1.06), (0.165, 1.24), (0.195, 1.28),
            (0.195, 1.34), (0.150, 1.34), (0.150, 1.10), (0.27, 0.92),
            (0.315, 0.76), (0.315, 0.10), (0.001, 0.07),
        ]
        let glass = Chem3D.glassNode(
            geometry: GeoCache.lathe(profile: profile, segments: 56),
            at: Vec3(x: 0, y: 0, z: 0), name: "reagent-bottle")
        root.addChildNode(glass)
        // 瓶内液体（体积 + 凹弯月面，LiquidHandle 同仪器标准）
        let liquid = LiquidHandle(hex: hex, alpha: 0.72)
        liquid.configureLathe(
            interior: [(0.30, 0.09), (0.315, 0.30), (0.315, 0.76),
                       (0.27, 0.90)],
            maxLevel: 0.92)
        liquid.setFill(0.68, force: true)
        root.addChildNode(liquid.node)
        // 纸标签（名称 + 色带 + 危险菱形，贴图缓存按名复用）
        if !label.isEmpty {
            let tex = LabelKit.texture(
                "reagent-label|\(label)|\(hex)",
                size: CGSize(width: 256, height: 192)) { ctx, size in
                ctx.setFillColor(uiColor(0xF7F3E8).cgColor)
                ctx.fill(CGRect(origin: .zero, size: size))
                ctx.setFillColor(uiColor(hex).cgColor)
                ctx.fill(CGRect(x: 0, y: 0, width: size.width, height: 34))
                ctx.setStrokeColor(uiColor(0x334155).cgColor)
                ctx.setLineWidth(3)
                ctx.stroke(CGRect(x: 4, y: 4, width: size.width - 8,
                                  height: size.height - 8))
                let font = UIFont.systemFont(ofSize: 40, weight: .bold)
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font, .foregroundColor: uiColor(0x1E293B),
                ]
                let text = label as NSString
                let ts = text.size(withAttributes: attrs)
                text.draw(at: CGPoint(x: (size.width - ts.width) / 2, y: 58),
                          withAttributes: attrs)
                // 危险菱形
                ctx.saveGState()
                ctx.translateBy(x: size.width / 2, y: 152)
                ctx.rotate(by: .pi / 4)
                ctx.setFillColor(uiColor(0xDC2626).cgColor)
                ctx.fill(CGRect(x: -17, y: -17, width: 34, height: 34))
                ctx.setFillColor(UIColor.white.cgColor)
                ctx.fill(CGRect(x: -11, y: -11, width: 22, height: 22))
                ctx.restoreGState()
            }
            let labelMat = SCNMaterial()
            labelMat.lightingModel = .physicallyBased
            labelMat.diffuse.contents = tex
            labelMat.roughness.contents = 0.86
            let plate = NodeKit.node(GeoCache.plane(0.46, 0.345), labelMat,
                                     at: Vec3(x: 0, y: 0.45, z: 0.352),
                                     castShadow: false)
            plate.renderingOrder = ChemRenderLayer.liquidSurface.rawValue
            root.addChildNode(plate)
        }
        // 滚花瓶盖：盖体 + 两道环纹 + 12 条竖棱（共享几何）
        let capMat = mat("teal_plastic")
        let cap = NodeKit.node(
            GeoCache.cylinder(radius: 0.20, height: 0.17, radial: 36),
            capMat, at: Vec3(x: 0, y: 1.40, z: 0))
        root.addChildNode(cap)
        for dy in [-0.045, 0.045] {
            let ring = NodeKit.node(
                GeoCache.torus(ring: 0.20, pipe: 0.012, ringSeg: 36,
                               pipeSeg: 8),
                capMat, at: Vec3(x: 0, y: 1.40 + dy, z: 0),
                castShadow: false)
            ring.eulerAngles = v3(.pi / 2, 0, 0)
            root.addChildNode(ring)
        }
        if lod >= 1 {
            let ridgeGeo = GeoCache.box(0.018, 0.15, 0.018)
            for i in 0..<12 {
                let a = Double(i) / 12 * 2 * .pi
                let ridge = NodeKit.node(
                    ridgeGeo, capMat,
                    at: Vec3(x: cos(a) * 0.202, y: 1.40, z: sin(a) * 0.202),
                    castShadow: false)
                ridge.eulerAngles = v3(0, -a, 0)
                root.addChildNode(ridge)
            }
        }
        return root
    }

    // MARK: 中央反应器 + 条件联动件（火焰 / 电表 / 电极间距）

    private func buildReactor() {
        // 主反应容器取实验仪器清单首个容器类（与宏观舞台同源身份）
        let vesselKinds: [ApparatusKind] = [.beaker, .conical, .roundFlask,
                                            .distillFlask, .cell, .testTube,
                                            .gasJar, .volumetric]
        let names = item.apparatus.isEmpty ? ["烧杯"] : item.apparatus
        let mainName = names.first(where: {
            vesselKinds.contains(apparatusKind($0))
        }) ?? names[0]
        let lift = isHeating ? 0.62 : 0
        let comp = SceneComponent(
            id: 900, name: mainName, kind: apparatusKind(mainName),
            pos: Vec3(x: 0, y: benchTopY + lift, z: -0.62),
            scale: 1.32, isMain: true)
        let build = ApparatusFactory.build(comp, liquidHex: config.colorStart,
                                           heating: isHeating)
        content.addChildNode(build.root)
        reactorLiquid = build.liquids.first
        reactorLiquid?.setFill(0.55, force: true)
        // 时间条件联动环：绕反应器的进度光环（归一值驱动缩放/亮度）
        let ringMat = colorMat(Chem3D.amberHex, roughness: 0.35,
                               alpha: 0.8, emissive: 1.0)
        ringMat.blendMode = .add
        ringMat.writesToDepthBuffer = false
        let ring = node(GeoCache.torus(ring: 1.05, pipe: 0.025,
                                       ringSeg: 56, pipeSeg: 8),
                        ringMat,
                        at: Vec3(x: 0, y: benchTopY + lift + 0.10, z: -0.62),
                        shadow: false)
        ring.eulerAngles = v3(.pi / 2, 0, 0)
        ring.renderingOrder = ChemRenderLayer.selectionRing.rawValue
        ring.opacity = 0
        timeRing = ring
        let tag = LabelKit.plateNode(mainName, active: false, height: 0.26)
        tag.position = v3(0, benchTopY + lift + 2.05, -0.62)
        content.addChildNode(tag)

        if isHeating {
            // 三脚架 + 石棉网 + 酒精灯火焰（温度滑杆联动火力）
            let iron = mat("cast_iron")
            for i in 0..<3 {
                let a = Double(i) / 3 * 2 * .pi + 0.5
                let leg = NodeKit.cylinderBetween(
                    Vec3(x: cos(a) * 0.62, y: benchTopY, z: -0.62 + sin(a) * 0.62),
                    Vec3(x: cos(a) * 0.42, y: benchTopY + lift,
                         z: -0.62 + sin(a) * 0.42),
                    radius: 0.035, mat: iron)
                content.addChildNode(leg)
            }
            let gauze = node(GeoCache.cylinder(radius: 0.55, height: 0.03,
                                               radial: 36),
                             mat("brushed_steel"),
                             at: Vec3(x: 0, y: benchTopY + lift - 0.02, z: -0.62),
                             shadow: false)
            gauze.opacity = 0.85
            let lampComp = SceneComponent(
                id: 901, name: "酒精灯", kind: .lamp,
                pos: Vec3(x: 0, y: benchTopY, z: -0.62), scale: 0.72,
                isMain: false)
            let lamp = ApparatusFactory.build(lampComp,
                                              liquidHex: config.colorStart,
                                              heating: true)
            content.addChildNode(lamp.root)
            flame = lamp.flame
            if flame == nil {
                let handle = FlameHandle(scale: 0.55)
                handle.node.position = v3(0, benchTopY + 0.42, -0.62)
                content.addChildNode(handle.node)
                flame = handle
            }
            flame?.setIntensity(0.55)
        }

        if isElectroBench {
            buildMeter()
            // 反应器内双电极板（间距滑杆联动开合）
            for (i, name) in ["zinc", "copper"].enumerated() {
                let plate = node(GeoCache.box(0.07, 1.15, 0.62, chamfer: 0.02),
                                 mat(name),
                                 at: Vec3(x: i == 0 ? -0.42 : 0.42,
                                          y: benchTopY + 0.78, z: -0.62))
                spacingPlates.append(plate)
                let post = node(GeoCache.cylinder(radius: 0.035, height: 0.5,
                                                  radial: 16),
                                mat("brushed_steel"),
                                at: Vec3(x: 0, y: 0.78, z: 0), parent: plate,
                                shadow: false)
                _ = post
            }
            // 外电路导线（弯曲橡胶绝缘线 + 辉光芯，电压联动亮度）
            let glow = colorMat(Chem3D.amberHex, roughness: 0.4, emissive: 0.5)
            wireGlowMaterial = glow
            let path = [Vec3(x: -0.42, y: benchTopY + 2.0, z: -0.62),
                        Vec3(x: -0.9, y: benchTopY + 2.45, z: -1.15),
                        Vec3(x: 1.9, y: benchTopY + 2.5, z: -1.35),
                        Vec3(x: 2.95, y: benchTopY + 1.85, z: -1.25)]
            node(GeoCache.tube(points: path, radius: 0.032, radial: 16),
                 mat("rubber"), at: Vec3(x: 0, y: 0, z: 0), shadow: false)
            node(GeoCache.tube(points: path, radius: 0.016, radial: 12),
                 glow, at: Vec3(x: 0, y: 0.012, z: 0), shadow: false)
        }

        // 橡胶导管：反应器侧出 → 右侧洗气瓶（弯曲管 + 玻璃接头），
        // 气体制备/蒸馏类为功能管，其余为台面盘管道具
        let gasLike = ["gasPrep", "distillation", "heating"]
            .contains(config.template)
        if gasLike {
            let wash = makeReagentBottle(label: "洗气瓶", hex: 0xBAE6FD,
                                         scale: 0.92)
            wash.position = v3(2.55, benchTopY, -0.55)
            content.addChildNode(wash)
            let tubePath = [Vec3(x: 0.55, y: benchTopY + 1.55, z: -0.62),
                            Vec3(x: 1.25, y: benchTopY + 1.95, z: -0.70),
                            Vec3(x: 2.05, y: benchTopY + 1.80, z: -0.62),
                            Vec3(x: 2.55, y: benchTopY + 1.30, z: -0.55)]
            node(GeoCache.tube(points: tubePath, radius: 0.05, radial: 20),
                 mat("rubber"), at: Vec3(x: 0, y: 0, z: 0), shadow: false)
            for p in [tubePath[0], tubePath[3]] {
                node(GeoCache.cylinder(radius: 0.065, height: 0.22, radial: 18),
                     mat("glass"), at: p, shadow: false)
            }
        } else {
            // 盘绕橡胶管（台面右前道具，弯曲质感）
            var coil: [Vec3] = []
            for i in 0...40 {
                let t = Double(i) / 40
                let a = t * 4.4 * .pi
                coil.append(Vec3(x: 3.85 + cos(a) * 0.42,
                                 y: benchTopY + 0.055 + t * 0.05,
                                 z: 0.95 + sin(a) * 0.42))
            }
            node(GeoCache.tube(points: coil, radius: 0.045, radial: 16,
                               smooth: false),
                 mat("rubber"), at: Vec3(x: 0, y: 0, z: 0), shadow: false)
        }
    }

    /// 电表：表壳 + 自发光表盘 + 指针（电压滑杆联动）+ 数显铭牌
    private func buildMeter() {
        let meter = SCNNode()
        meter.position = v3(2.95, benchTopY, -1.30)
        meter.eulerAngles = v3(-0.10, -0.28, 0)
        content.addChildNode(meter)
        node(GeoCache.box(1.15, 1.35, 0.42, chamfer: 0.06),
             colorMat(0x1F2937, roughness: 0.42), at: Vec3(x: 0, y: 0.68, z: 0),
             parent: meter)
        let dialTex = LabelKit.texture(
            "diy-meter-dial", size: CGSize(width: 384, height: 384)) { ctx, size in
            ctx.setFillColor(uiColor(0xFFF7E0).cgColor)
            ctx.fillEllipse(in: CGRect(x: 8, y: 8, width: size.width - 16,
                                       height: size.height - 16))
            ctx.setStrokeColor(uiColor(0x334155).cgColor)
            for i in 0...10 {
                let a = CGFloat.pi * (0.78 - Double(i) / 10 * 0.56)
                let r1: CGFloat = 138, r2: CGFloat = i % 5 == 0 ? 108 : 122
                ctx.setLineWidth(i % 5 == 0 ? 6 : 3)
                ctx.move(to: CGPoint(x: 192 + cos(a) * r1, y: 192 - sin(a) * r1))
                ctx.addLine(to: CGPoint(x: 192 + cos(a) * r2,
                                        y: 192 - sin(a) * r2))
                ctx.strokePath()
            }
            let font = UIFont.systemFont(ofSize: 44, weight: .bold)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font, .foregroundColor: uiColor(0xB45309),
            ]
            ("V" as NSString).draw(at: CGPoint(x: 176, y: 238),
                                   withAttributes: attrs)
        }
        let dial = node(GeoCache.cylinder(radius: 0.44, height: 0.04,
                                          radial: 44),
                        Chem3D.displayMaterial(texture: dialTex),
                        at: Vec3(x: 0, y: 0.86, z: 0.22), parent: meter,
                        shadow: false)
        dial.eulerAngles = v3(.pi / 2, 0, 0)
        // 指针枢轴（旋转 z 由电压归一值驱动）
        let pivot = SCNNode()
        pivot.position = v3(0, 0.86, 0.27)
        meter.addChildNode(pivot)
        let needle = NodeKit.node(
            GeoCache.box(0.035, 0.38, 0.015, chamfer: 0.006),
            colorMat(0xDC2626, roughness: 0.35, emissive: 0.35),
            at: Vec3(x: 0, y: 0.15, z: 0), castShadow: false)
        pivot.addChildNode(needle)
        node(GeoCache.cylinder(radius: 0.055, height: 0.05, radial: 20),
             mat("brushed_steel"), at: Vec3(x: 0, y: 0.86, z: 0.28),
             parent: meter, shadow: false).eulerAngles = v3(.pi / 2, 0, 0)
        meterNeedle = pivot
        // 红黑接线柱
        for (x, hex) in [(-0.28, UInt32(0x111827)), (0.28, UInt32(0xDC2626))] {
            node(GeoCache.cylinder(radius: 0.075, height: 0.16, radial: 20),
                 colorMat(hex, roughness: 0.35),
                 at: Vec3(x: x, y: 0.18, z: 0.24), parent: meter,
                 shadow: false).eulerAngles = v3(.pi / 2, 0, 0)
        }
    }

    // MARK: 槽位垫（光圈 + 落点盘 + 幽灵轮廓 + 槽位铭牌）

    private func padLayout(count: Int) -> [Vec3] {
        switch count {
        case 1: return [Vec3(x: 0, y: benchTopY, z: 1.05)]
        case 2: return [Vec3(x: -1.85, y: benchTopY, z: 1.0),
                        Vec3(x: 1.85, y: benchTopY, z: 1.0)]
        case 3: return [Vec3(x: -2.95, y: benchTopY, z: 0.82),
                        Vec3(x: 0, y: benchTopY, z: 1.22),
                        Vec3(x: 2.95, y: benchTopY, z: 0.82)]
        case 4: return [Vec3(x: -3.35, y: benchTopY, z: 0.62),
                        Vec3(x: -1.18, y: benchTopY, z: 1.18),
                        Vec3(x: 1.18, y: benchTopY, z: 1.18),
                        Vec3(x: 3.35, y: benchTopY, z: 0.62)]
        default:
            return (0..<count).map { i in
                let t = count <= 1 ? 0.5 : Double(i) / Double(count - 1)
                return Vec3(x: -3.4 + t * 6.8, y: benchTopY,
                            z: 0.72 + sin(t * .pi) * 0.5)
            }
        }
    }

    private func buildSlotPads() {
        let positions = padLayout(count: slots.count)
        for (index, slot) in slots.enumerated() {
            let pos = positions[min(index, positions.count - 1)]
            padPositions[slot.id] = pos
            // 落点盘（拉丝钢圆盘 + 内圈刻线）
            node(GeoCache.cylinder(radius: 0.80, height: 0.045, radial: 48),
                 mat("brushed_steel"),
                 at: Vec3(x: pos.x, y: benchTopY + 0.023, z: pos.z),
                 shadow: false)
            let inner = node(GeoCache.torus(ring: 0.58, pipe: 0.012,
                                            ringSeg: 48, pipeSeg: 8),
                             colorMat(0x64748B, roughness: 0.4, metalness: 0.8),
                             at: Vec3(x: pos.x, y: benchTopY + 0.05, z: pos.z),
                             shadow: false)
            inner.eulerAngles = v3(.pi / 2, 0, 0)
            // 提示光圈（聚焦脉冲/已放置常亮/拖拽悬停放大，tick 驱动）
            let ringMat = colorMat(Chem3D.mintHex, roughness: 0.35,
                                   alpha: 0.85, emissive: 1.0)
            ringMat.blendMode = .add
            ringMat.writesToDepthBuffer = false
            let ring = node(GeoCache.torus(ring: 0.84, pipe: 0.028,
                                           ringSeg: 56, pipeSeg: 10),
                            ringMat,
                            at: Vec3(x: pos.x, y: benchTopY + 0.055, z: pos.z),
                            shadow: false)
            ring.eulerAngles = v3(.pi / 2, 0, 0)
            ring.renderingOrder = ChemRenderLayer.selectionRing.rawValue
            ring.name = "pad-ring-\(slot.id)"
            padRings[slot.id] = ringMat
            // 幽灵轮廓（空槽聚焦时提示「放这里」，半透明体积）
            let ghostMat = colorMat(Chem3D.mintHex, roughness: 0.6,
                                    alpha: 0.10, emissive: 0.25)
            ghostMat.blendMode = .add
            ghostMat.writesToDepthBuffer = false
            ghostMat.isDoubleSided = true
            let ghost = node(GeoCache.cylinder(radius: 0.42, height: 0.95,
                                               radial: 32),
                             ghostMat,
                             at: Vec3(x: pos.x, y: benchTopY + 0.53, z: pos.z),
                             shadow: false)
            ghost.renderingOrder = ChemRenderLayer.phenomenon.rawValue
            ghost.opacity = 0
            padGhosts[slot.id] = ghost
            // 槽位铭牌
            let tag = LabelKit.plateNode(slot.label, active: false,
                                         height: 0.23)
            tag.position = v3(pos.x, benchTopY + 0.20, pos.z + 0.92)
            content.addChildNode(tag)
        }
    }

    // MARK: 放置物实物化（仪器/试剂瓶/电极/导线/流程卡/器材盒）

    private func makePlacedItem(slot: DiySlot, option: DiyOption,
                                scale: Double) -> SCNNode {
        let kind = DiyBenchClassifier.itemKind(slotLabel: slot.label,
                                               optionLabel: option.label)
        let root = SCNNode()
        switch kind {
        case .apparatus:
            let comp = SceneComponent(
                id: 1000 + abs(option.id.hashValue % 500),
                name: option.label, kind: apparatusKind(option.label),
                pos: Vec3(x: 0, y: 0, z: 0), scale: scale, isMain: false)
            let build = ApparatusFactory.build(
                comp, liquidHex: DiyBenchClassifier.reagentHex(option.label),
                heating: false)
            root.addChildNode(build.root)
        case .reagent:
            let bottle = makeReagentBottle(
                label: option.label,
                hex: DiyBenchClassifier.reagentHex(option.label),
                scale: scale * 1.05)
            root.addChildNode(bottle)
        case .electrode:
            let plateMat = mat(DiyBenchClassifier
                .electrodeMaterialName(option.label))
            let plate = NodeKit.node(
                GeoCache.box(0.62, 1.25, 0.09, chamfer: 0.03), plateMat,
                at: Vec3(x: 0, y: 0.66, z: 0))
            plate.scale = v3(scale, scale, scale)
            root.addChildNode(plate)
            // 接线柱 + 绝缘柄
            let post = NodeKit.node(
                GeoCache.cylinder(radius: 0.055, height: 0.22, radial: 18),
                mat("brushed_steel"), at: Vec3(x: 0, y: 1.38, z: 0))
            post.scale = v3(scale, scale, scale)
            root.addChildNode(post)
            let grip = NodeKit.node(
                GeoCache.box(0.66, 0.16, 0.13, chamfer: 0.03),
                mat("rubber"), at: Vec3(x: 0, y: 1.22, z: 0),
                castShadow: false)
            grip.scale = v3(scale, scale, scale)
            root.addChildNode(grip)
        case .wire:
            // 导线圈 + 双鳄鱼夹 / 盐桥 U 管（按文案区分）
            if option.label.contains("盐桥") || option.label.contains("交换膜")
                || option.label.contains("隔膜") {
                let uPath = [Vec3(x: -0.45, y: 0.05, z: 0),
                             Vec3(x: -0.45, y: 0.85, z: 0),
                             Vec3(x: 0, y: 1.05, z: 0),
                             Vec3(x: 0.45, y: 0.85, z: 0),
                             Vec3(x: 0.45, y: 0.05, z: 0)]
                let tube = NodeKit.node(
                    GeoCache.tube(points: uPath, radius: 0.085, radial: 20),
                    mat("glass"), at: Vec3(x: 0, y: 0, z: 0),
                    castShadow: false)
                tube.scale = v3(scale, scale, scale)
                tube.renderingOrder = ChemRenderLayer.glassFront.rawValue
                root.addChildNode(tube)
                let gel = NodeKit.node(
                    GeoCache.tube(points: uPath, radius: 0.058, radial: 16),
                    mat("agar_gel"), at: Vec3(x: 0, y: 0, z: 0),
                    castShadow: false)
                gel.scale = v3(scale, scale, scale)
                gel.renderingOrder = ChemRenderLayer.liquidVolume.rawValue
                root.addChildNode(gel)
            } else {
                var coil: [Vec3] = []
                for i in 0...36 {
                    let t = Double(i) / 36
                    let a = t * 5 * .pi
                    coil.append(Vec3(x: cos(a) * 0.42,
                                     y: 0.07 + t * 0.34,
                                     z: sin(a) * 0.42))
                }
                let wire = NodeKit.node(
                    GeoCache.tube(points: coil, radius: 0.035, radial: 14,
                                  smooth: false),
                    colorMat(0xB91C1C, roughness: 0.55),
                    at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
                wire.scale = v3(scale, scale, scale)
                root.addChildNode(wire)
                for (x, hex) in [(-0.42, UInt32(0x111827)),
                                 (0.42, UInt32(0xDC2626))] {
                    let clip = NodeKit.node(
                        GeoCache.box(0.10, 0.30, 0.07, chamfer: 0.02),
                        colorMat(hex, roughness: 0.4),
                        at: Vec3(x: x, y: 0.55, z: 0), castShadow: false)
                    clip.scale = v3(scale, scale, scale)
                    clip.eulerAngles = v3(0, 0, x < 0 ? 0.35 : -0.35)
                    root.addChildNode(clip)
                }
            }
        case .card:
            // 流程卡：站立铭牌 + 支架（操作顺序/安全类不冒充仪器）
            let stand = NodeKit.node(
                GeoCache.box(0.95, 0.06, 0.42, chamfer: 0.02),
                mat("brushed_steel"), at: Vec3(x: 0, y: 0.03, z: 0))
            stand.scale = v3(scale, scale, scale)
            root.addChildNode(stand)
            let short = option.label.count > 14
                ? String(option.label.prefix(14)) + "…"
                : option.label
            let plate = LabelKit.plateNode(short, active: false, height: 0.52)
            plate.position = v3(0, 0.62 * scale, 0)
            plate.scale = v3(scale, scale, scale)
            root.addChildNode(plate)
            let post = NodeKit.node(
                GeoCache.cylinder(radius: 0.03, height: 0.5, radial: 12),
                mat("brushed_steel"), at: Vec3(x: 0, y: 0.28, z: -0.05),
                castShadow: false)
            post.scale = v3(scale, scale, scale)
            root.addChildNode(post)
        case .generic:
            let crate = NodeKit.node(
                GeoCache.box(0.95, 0.72, 0.72, chamfer: 0.04),
                mat("wood"), at: Vec3(x: 0, y: 0.36, z: 0))
            crate.scale = v3(scale, scale, scale)
            root.addChildNode(crate)
            let lid = NodeKit.node(
                GeoCache.box(1.0, 0.09, 0.77, chamfer: 0.03),
                mat("cast_iron"), at: Vec3(x: 0, y: 0.76, z: 0),
                castShadow: false)
            lid.scale = v3(scale, scale, scale)
            root.addChildNode(lid)
        }
        // 名称铭牌（长文案截断，全文在下方选项区）
        if kind != .card {
            let short = option.label.count > 12
                ? String(option.label.prefix(12)) + "…"
                : option.label
            let tag = LabelKit.plateNode(short, active: false, height: 0.21)
            tag.position = v3(0, 1.62 * scale + 0.12, 0)
            root.addChildNode(tag)
        }
        return root
    }

    /// 托盘迷你器材：聚焦槽位全部选项以小实物站上托盘（逐件质感）
    private func rebuildTray(focusedSlotId: String?) {
        guard traySlotId != focusedSlotId else { return }
        traySlotId = focusedSlotId
        trayNode?.removeFromParentNode()
        trayNode = nil
        guard let slot = slots.first(where: { $0.id == focusedSlotId })
        else { return }
        let tray = SCNNode()
        content.addChildNode(tray)
        trayNode = tray
        let count = slot.options.count
        for (i, option) in slot.options.enumerated() {
            let t = count <= 1 ? 0.5 : Double(i) / Double(count - 1)
            let mini = makePlacedItem(slot: slot, option: option, scale: 0.34)
            mini.position = v3(-3.1 + t * 6.2, benchTopY + 0.115, 2.28)
            tray.addChildNode(mini)
        }
    }

    // MARK: 后果演出（变色/沉淀/气泡/冒烟/无反应）

    private func buildConsequenceFX() {
        let host = SCNNode()
        host.position = v3(0, benchTopY + (isHeating ? 0.62 : 0), -0.62)
        host.renderingOrder = ChemRenderLayer.phenomenon.rawValue
        content.addChildNode(host)
        consequenceNode = host
        func makeSystem(_ key: String, configure: (inout ParticleKit.Spec) -> Void) {
            var spec = ParticleKit.Spec()
            configure(&spec)
            let system = ParticleKit.system(spec)
            system.birthRate = 0
            host.addParticleSystem(system)
            consequenceSystems[key] = system
        }
        makeSystem("bubbles") { spec in
            spec.birthRate = 130; spec.lifeSpan = 1.15
            spec.velocity = 1.15; spec.spreading = 16
            spec.size = 0.11; spec.sizeVariation = 0.05
            spec.color = uiColor(0xBAE6FD, alpha: 0.85)
            spec.image = ParticleKit.bubble()
            spec.emitterRadius = 0.42
        }
        makeSystem("smoke") { spec in
            spec.birthRate = 85; spec.lifeSpan = 2.4
            spec.velocity = 0.85; spec.spreading = 22
            spec.acceleration = SCNVector3(0.12, 0.35, 0)
            spec.size = 0.34; spec.sizeVariation = 0.16
            spec.color = uiColor(0x94A3B8, alpha: 0.42)
            spec.emitterRadius = 0.30
        }
        makeSystem("precipitate") { spec in
            spec.birthRate = 95; spec.lifeSpan = 1.7
            spec.velocity = 0.12
            spec.direction = SCNVector3(0, -1, 0)
            spec.acceleration = SCNVector3(0, -0.55, 0)
            spec.spreading = 30
            spec.size = 0.075; spec.sizeVariation = 0.035
            spec.color = uiColor(0xFDE68A, alpha: 0.95)
            spec.image = ParticleKit.crystal()
            spec.emitterRadius = 0.45
        }
        // 沉淀层（随后果生长的底部固体盘）
        let sediment = node(GeoCache.cylinder(radius: 0.52, height: 0.16,
                                              radial: 36),
                            colorMat(0xE8E4DA, roughness: 0.9),
                            at: Vec3(x: 0, y: 0.14, z: 0), parent: host,
                            shadow: false)
        sediment.scale = v3(1, 0.05, 1)
        sediment.opacity = 0
        sedimentNode = sediment
        let plate = LabelKit.plateNode("无明显现象", active: true, height: 0.30)
        plate.position = v3(0, 2.35, 0)
        plate.opacity = 0
        host.addChildNode(plate)
        nonePlate = plate
    }

    private func applyConsequence(_ consequence: DiyBenchConsequence?) {
        for (key, system) in consequenceSystems {
            let active = (key == "bubbles" && consequence == .bubbles)
                || (key == "smoke" && consequence == .smoke)
                || (key == "precipitate" && consequence == .precipitate)
            system.birthRate = active
                ? (key == "bubbles" ? 130 : key == "smoke" ? 85 : 95)
                    * CGFloat(RenderSettings.shared.particleScale)
                : 0
        }
        let showSediment = consequence == .precipitate
        sedimentNode?.opacity = showSediment ? 1 : 0
        if showSediment {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 1.6
            sedimentNode?.scale = v3(1, 1, 1)
            SCNTransaction.commit()
        } else {
            sedimentNode?.scale = v3(1, 0.05, 1)
        }
        nonePlate?.opacity = consequence == .some(.none) ? 1 : 0
        // 液体颜色后果：变色→浑浊紫灰，冒烟→焦灰，无反应→灰暗，
        // 气泡/沉淀保留原色由粒子讲故事；无后果恢复条件联动色
        switch consequence {
        case .some(.colorChange):
            reactorLiquid?.setColor(0x6B21A8, alpha: 0.72)
        case .some(.smoke): reactorLiquid?.setColor(0x475569, alpha: 0.78)
        case .some(.none): reactorLiquid?.setColor(0x64748B, alpha: 0.55)
        case .some(.bubbles), .some(.precipitate), .none:
            applyLiquidColor()
        }
    }

    /// 液体颜色 = 浓度深浅 × pH 色相（条件滑杆实时联动）
    private func applyLiquidColor() {
        guard input.consequence == nil
            || input.consequence == .bubbles
            || input.consequence == .precipitate else { return }
        var hex = config.colorStart
        if input.ph >= 0 {
            // pH 归一：酸红 → 中性紫 → 碱蓝（指示剂观感）
            hex = input.ph < 0.5
                ? lerpHex(0xDC2626, 0x7C3AED, input.ph * 2)
                : lerpHex(0x7C3AED, 0x2563EB, (input.ph - 0.5) * 2)
        }
        if input.concentration >= 0 {
            // 浓度越低越接近清水色，越高越饱和深
            hex = lerpHex(0xDBEAFE, hex, 0.25 + 0.75 * input.concentration)
        }
        reactorLiquid?.setColor(hex, alpha: 0.72)
    }

    // MARK: 输入应用（放置差分重建 + 条件联动 + 光圈状态）

    func apply(_ newInput: DiyBenchInput) {
        let old = input
        input = newInput
        // 放置差分：只重建变化的槽位，吸附落入动画由 tick 驱动
        for slot in slots {
            let newId = newInput.placed[slot.id]
            guard placedOptionIds[slot.id] != newId else { continue }
            placedNodes[slot.id]?.removeFromParentNode()
            placedNodes[slot.id] = nil
            placedOptionIds[slot.id] = newId
            if let newId,
               let option = slot.options.first(where: { $0.id == newId }),
               let pos = padPositions[slot.id] {
                let placed = makePlacedItem(slot: slot, option: option,
                                            scale: 0.66)
                placed.position = v3(pos.x, benchTopY + 0.05, pos.z)
                content.addChildNode(placed)
                placedNodes[slot.id] = placed
                dropAnimStart[slot.id] = phase
            }
        }
        rebuildTray(focusedSlotId: newInput.focusedSlotId)
        // 条件联动
        if newInput.temperature >= 0 {
            flame?.setIntensity(0.12 + 1.35 * newInput.temperature)
            stage.accentLight.light?.intensity =
                CGFloat(4 + 26 * newInput.temperature)
            stage.accentLight.light?.color =
                uiColor(lerpHex(0xFFD9A8, 0xFF7A1A, newInput.temperature))
        }
        if newInput.volume >= 0 {
            reactorLiquid?.setFill(0.22 + 0.68 * newInput.volume)
        }
        if newInput.concentration != old.concentration
            || newInput.ph != old.ph {
            applyLiquidColor()
        }
        if newInput.voltage >= 0 {
            // 表针 -52°…+52°，导线辉光随电压
            meterNeedle?.eulerAngles = v3(
                0, 0, (0.5 - newInput.voltage) * 1.82)
            wireGlowMaterial?.emission.intensity =
                CGFloat(0.08 + 1.15 * newInput.voltage)
            let bucket = Int((newInput.voltage * 20).rounded())
            if bucket != meterPlateBucket {
                meterPlateBucket = bucket
                meterPlate?.removeFromParentNode()
                let plate = LabelKit.plateNode(
                    "电压 \(Int((newInput.voltage * 100).rounded()))%",
                    active: true, height: 0.24)
                plate.position = v3(2.95, benchTopY + 1.72, -1.05)
                content.addChildNode(plate)
                meterPlate = plate
            }
        }
        if newInput.time >= 0 {
            timeRing?.opacity = CGFloat(0.25 + 0.75 * newInput.time)
            let s = 0.55 + 0.65 * newInput.time
            timeRing?.scale = v3(s, s, s)
        } else {
            timeRing?.opacity = 0
        }
        if newInput.spacing >= 0, spacingPlates.count == 2 {
            let half = 0.20 + 0.45 * newInput.spacing
            spacingPlates[0].position.x = Float(-half)
            spacingPlates[1].position.x = Float(half)
        }
        if newInput.consequence != old.consequence {
            applyConsequence(newInput.consequence)
        }
        // 光圈/幽灵状态
        for slot in slots {
            let focused = slot.id == newInput.focusedSlotId
            let filled = newInput.placed[slot.id] != nil
            if let ringMat = padRings[slot.id] {
                let hex: UInt32 = filled ? Chem3D.tealHex : Chem3D.mintHex
                ringMat.diffuse.contents = uiColor(hex, alpha: 0.85)
                ringMat.emission.contents = uiColor(hex)
                ringMat.emission.intensity = focused ? 1.5 : (filled ? 0.7 : 0.45)
            }
            padGhosts[slot.id]?.opacity = (focused && !filled) ? 1 : 0
        }
    }

    override func tick(time: Double, dt: Double) {
        phase += dt
        flame?.flicker(time: time, phase: 1.7)
        // 槽位光圈呼吸（聚焦更亮，拖拽悬停整体放大提示吸附）
        for slot in slots {
            guard let ring = content.childNode(
                withName: "pad-ring-\(slot.id)", recursively: false)
            else { continue }
            let focused = slot.id == input.focusedSlotId
            let base = focused ? 1.06 : 1.0
            let pulse = focused ? 0.045 * sin(phase * 4.2) : 0
            let hover = input.dragHover && focused ? 0.14 : 0
            let s = base + pulse + hover
            ring.scale = v3(s, s, s)
        }
        // 放置吸附动画：上方落入 + 落地回弹（0.45s，easeOut + 小过冲）
        for (slotId, start) in dropAnimStart {
            guard let placed = placedNodes[slotId],
                  let pos = padPositions[slotId] else { continue }
            let t = min(max((phase - start) / 0.45, 0), 1)
            let ease = 1 - pow(1 - t, 3)
            let bounce = t >= 1 ? 0 : sin(t * .pi) * 0.06 * (1 - t)
            placed.position = v3(pos.x,
                                 benchTopY + 0.05 + (1 - ease) * 1.15 - bounce,
                                 pos.z)
            let squash = t >= 1 ? 1 : 1 - 0.10 * sin(t * .pi * 2) * (1 - t)
            placed.scale = v3(1 + (1 - squash) * 0.5, squash, 1 + (1 - squash) * 0.5)
            if t >= 1 {
                placed.position = v3(pos.x, benchTopY + 0.05, pos.z)
                placed.scale = v3(1, 1, 1)
                dropAnimStart[slotId] = nil
            }
        }
    }
}

// MARK: - SwiftUI 封装（离屏暂停、60 帧封顶由 Chem3D.configure 保证）

struct DiyBenchScene3DView: UIViewRepresentable {
    var item: Experiment
    var config: ExperimentSceneConfig
    var slots: [DiySlot]
    var input: DiyBenchInput
    var isActive: Bool = true

    final class Coordinator: NSObject {
        var controller: DiyBenchSceneController?
        var benchKey: String?
    }
    func makeCoordinator() -> Coordinator { Coordinator() }

    private var benchKey: String {
        item.id + "|" + slots.map(\.id).joined(separator: ",")
            + "|\(input.voltage >= 0)|\(input.temperature >= 0)"
    }
    private func makeController() -> DiyBenchSceneController {
        DiyBenchSceneController(item: item, config: config, slots: slots,
                                showMeter: input.voltage >= 0,
                                showFlame: input.temperature >= 0)
    }

    func makeUIView(context: Context) -> SCNView {
        let controller = makeController()
        context.coordinator.controller = controller
        context.coordinator.benchKey = benchKey
        let view = SCNView()
        Chem3D.configure(view, stage: controller.stage, interactive: true,
                         antialiasing: .multisampling2X)
        view.delegate = controller
        controller.apply(input)
        return view
    }
    func updateUIView(_ view: SCNView, context: Context) {
        if context.coordinator.controller == nil
            || context.coordinator.benchKey != benchKey {
            let controller = makeController()
            context.coordinator.controller = controller
            context.coordinator.benchKey = benchKey
            Chem3D.configure(view, stage: controller.stage,
                             interactive: true,
                             antialiasing: .multisampling2X)
            view.delegate = controller
        }
        context.coordinator.controller?.apply(input)
        // 离屏/切后台停渲染（防发热），回屏恢复
        view.isPlaying = isActive
        view.rendersContinuously = isActive
    }
    static func dismantleUIView(_ view: SCNView, coordinator: Coordinator) {
        view.isPlaying = false
        view.rendersContinuously = false
        view.delegate = nil
        view.scene = nil
        view.pointOfView = nil
        coordinator.controller = nil
        coordinator.benchKey = nil
    }
}

// MARK: - DIY 实验台卡（台面 3D + 槽位选择 + 器材托盘拖拽 + 降档明说）

struct DiyBenchCard: View {
    var item: Experiment
    var config: ExperimentSceneConfig
    var slots: [DiySlot]
    @Binding var focusedSlotId: String?
    var placed: [String: String]
    var input: DiyBenchInput
    var isActive: Bool = true
    /// 放置回调（父级写 selections + 触觉 + 自动推进聚焦槽位）
    var onPlace: (DiySlot, DiyOption) -> Void

    @ObservedObject private var renderSettings = RenderSettings.shared
    @State private var dragOffsets: [String: CGSize] = [:]
    @State private var dragHover = false
    @State private var hoverHapticFired = false

    @Environment(\.horizontalSizeClass) private var sizeClass
    private var benchHeight: CGFloat {
        sizeClass == .regular ? 540 : 372
    }

    private var focusedSlot: DiySlot? {
        slots.first(where: { $0.id == focusedSlotId }) ?? slots.first
    }
    private var sceneInput: DiyBenchInput {
        var value = input
        value.dragHover = dragHover
        value.focusedSlotId = focusedSlot?.id
        return value
    }

    var body: some View {
        VStack(spacing: 10) {
            benchScene
            slotSelector
            tray
            qualityNote
        }
        .onAppear {
            if focusedSlotId == nil { focusedSlotId = slots.first?.id }
        }
    }

    private var benchScene: some View {
        ZStack(alignment: .topLeading) {
            DiyBenchScene3DView(item: item, config: config, slots: slots,
                                input: sceneInput, isActive: isActive)
                .frame(height: benchHeight)
            VStack(alignment: .leading, spacing: 4) {
                Text("DIY 实验台 · \(item.name)")
                    .font(.headline).foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(item.category) · 把托盘器材拖到发光槽位 · 拖动台面旋转 · 双指缩放")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.mint)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .background(.black.opacity(0.38),
                        in: RoundedRectangle(cornerRadius: 14,
                                             style: .continuous))
            .padding(10)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .allowsHitTesting(false)
            if dragHover {
                VStack {
                    Spacer()
                    Label("松手吸附到「\(focusedSlot?.label ?? "")」槽位",
                          systemImage: "scope")
                        .font(.caption.weight(.bold)).foregroundStyle(.white)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Theme.teal.opacity(0.88), in: Capsule())
                        .padding(.bottom, 12)
                }
                .frame(maxWidth: .infinity)
                .allowsHitTesting(false)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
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
        .accessibilityLabel("DIY 实验台三维场景，\(slots.count) 个槽位，已放置 \(placed.count) 处")
    }

    private var slotSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(slots) { slot in
                    let focused = slot.id == focusedSlot?.id
                    let filled = placed[slot.id] != nil
                    Button {
                        withAnimation(.spring(response: 0.38,
                                              dampingFraction: 0.78)) {
                            focusedSlotId = slot.id
                        }
                        DiyHaptics.hover()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: filled
                                  ? "checkmark.circle.fill" : "circle.dashed")
                                .font(.caption.weight(.bold))
                            Text(slot.label).font(.caption.weight(.bold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(focused ? Color.white : Color.primary)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(focused
                                    ? AnyShapeStyle(Theme.heroGradient)
                                    : AnyShapeStyle(Theme.cardMuted),
                                    in: Capsule())
                        .overlay(Capsule().stroke(
                            focused ? Color.clear : Theme.cardStroke,
                            lineWidth: 1))
                        .contentShape(Capsule())
                    }
                    .buttonStyle(PressableStyle(scale: 0.95))
                    .accessibilityAddTraits(focused ? [.isSelected] : [])
                }
            }
            .padding(.horizontal, 2)
        }
    }

    /// 器材托盘：聚焦槽位选项筹码，可拖到台面（跟手+悬停高亮+吸附）
    /// 或轻点直接放置（无障碍与大字体下不强迫拖拽）
    private var tray: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "tray.full.fill")
                    .font(.caption.weight(.bold)).foregroundStyle(Theme.teal)
                Text("器材托盘 · \(focusedSlot?.label ?? "")")
                    .font(.subheadline.weight(.bold))
                Spacer(minLength: 4)
                Text("拖到台面或轻点放置")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if let slot = focusedSlot {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 148),
                                             spacing: 10)], spacing: 10) {
                    ForEach(slot.options) { option in
                        trayChip(slot: slot, option: option)
                    }
                }
            }
        }
        .padding(12)
        .background(Theme.cardMuted.opacity(0.55),
                    in: RoundedRectangle(cornerRadius: 16,
                                         style: .continuous))
    }

    private func trayChip(slot: DiySlot, option: DiyOption) -> some View {
        let selected = placed[slot.id] == option.id
        let kind = DiyBenchClassifier.itemKind(slotLabel: slot.label,
                                               optionLabel: option.label)
        let offset = dragOffsets[option.id] ?? .zero
        return HStack(spacing: 8) {
            Image(systemName: DiyBenchClassifier.itemIcon(kind))
                .font(.body.weight(.semibold))
                .foregroundStyle(selected ? Color.white : Theme.teal)
                .frame(width: 30, height: 30)
                .background(selected ? Color.white.opacity(0.22)
                                     : Theme.teal.opacity(0.14),
                            in: RoundedRectangle(cornerRadius: 9,
                                                 style: .continuous))
            Text(option.label)
                .font(.subheadline.weight(selected ? .bold : .medium))
                .foregroundStyle(selected ? Color.white : Color.primary)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            if selected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.white)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .background(selected ? AnyShapeStyle(Theme.heroGradient)
                             : AnyShapeStyle(Theme.card),
                    in: RoundedRectangle(cornerRadius: 14,
                                         style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .stroke(selected ? Color.clear : Theme.cardStroke, lineWidth: 1))
        .shadow(color: .black.opacity(offset == .zero ? 0.06 : 0.28),
                radius: offset == .zero ? 4 : 14,
                x: 0, y: offset == .zero ? 2 : 10)
        .scaleEffect(offset == .zero ? 1 : 1.06)
        .offset(offset)
        .zIndex(offset == .zero ? 0 : 10)
        .contentShape(Rectangle())
        // 高优先级拖拽：筹码是拖放手柄，不与页面滚动抢手势；
        // 小位移松手 = 轻点放置（无障碍另有 accessibilityAction）
        .highPriorityGesture(
            DragGesture(minimumDistance: 2)
                .onChanged { value in
                    dragOffsets[option.id] = value.translation
                    // 筹码上移进入台面区（托盘在台面下方约 460pt 处，
                    // 上拖超过 150pt 即视为悬停台面）→ 光圈放大吸附提示
                    let hovering = value.translation.height < -150
                    if hovering != dragHover {
                        withAnimation(.spring(response: 0.35,
                                              dampingFraction: 0.8)) {
                            dragHover = hovering
                        }
                        if hovering && !hoverHapticFired {
                            DiyHaptics.hover()
                            hoverHapticFired = true
                        }
                    }
                }
                .onEnded { value in
                    let droppedOnBench = value.translation.height < -150
                    withAnimation(.spring(response: 0.45,
                                          dampingFraction: 0.72)) {
                        dragOffsets[option.id] = .zero
                        dragHover = false
                    }
                    hoverHapticFired = false
                    let tapped = abs(value.translation.width) < 10
                        && abs(value.translation.height) < 10
                    if droppedOnBench || tapped { onPlace(slot, option) }
                }
        )
        .accessibilityLabel("\(option.label)\(selected ? "，已放置" : "")")
        .accessibilityHint("轻点放置到\(slot.label)槽位，或拖到实验台面")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .accessibilityAction { onPlace(slot, option) }
    }

    /// 画质/降档明说：档位、帧率、纹理上限、发热降档如实展示，不静默缩水
    private var qualityNote: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Image(systemName: chemSymbol("gauge.with.dots.needle.50percent"))
                    .font(.caption.weight(.bold)).foregroundStyle(Theme.teal)
                Text("画质「\(renderSettings.quality.rawValue)」· \(renderSettings.effectiveFPS) 帧封顶 · 纹理上限 \(Int(renderSettings.textureMaxDimension)) · LOD \(renderSettings.effectiveLOD)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !renderSettings.thermalNote.isEmpty {
                Label(renderSettings.thermalNote,
                      systemImage: chemSymbol("thermometer.sun.fill"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.amber)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
