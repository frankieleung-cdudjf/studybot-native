import Foundation

// MARK: - 逐场景手工组装注册表（慢工线 A）
// 替代「主反应器 + 其余沿台面散布」：每个场景给出手工布局——主容器居中放大、
// 电极/仪器插进或悬于正确位置、导线/导管端点锚定到具体部件坐标（电极顶、
// 仪表端子、烧瓶支管口、洗气瓶长/短管口、集气瓶口内）、标签牌+引线锚点、
// 相机取景。电化学 12 条逐个登记（ElectroSpec 逐条手工参数 + 特殊场景专属
// 组装函数）；蒸馏/滴定/气体制备/加热/过滤萃取走重点模板组装规则（仪器真
// 连接）；其余实验走收紧的通用组装（按仪器角色归位，不散布）。
// 本文件只产出纯数据计划（SceneAssemblyPlan），渲染在 SceneControllers3D。

/// 单件仪器放置：位置/缩放（含非等比，如盐桥横向拉伸跨两烧杯）/朝向/显隐
struct AssemblyPlacement {
    var pos: Vec3
    var scale: Double = 1
    var scaleXYZ: Vec3? = nil          // nil 时等比 scale
    var yaw: Double = 0
    var pitch: Double = 0
    var roll: Double = 0
    var hidden: Bool = false           // 导线/导管本体由真连接线代替时隐藏
    var labelHidden: Bool = false
    var labelSide: Double = 0          // -1 左 / +1 右 / 0 自动（按 x 符号）
    var resolvedScaleXYZ: Vec3 { scaleXYZ ?? Vec3(x: scale, y: scale, z: scale) }
}

/// 真连接：端点锚定部件坐标，from/to 为锚点名（审计用，如「锌片顶→电流表黑端子」）
struct AssemblyConnection {
    enum Kind { case wireBlack, wireRed, glassTube, rubberTube, support, clampArm }
    var kind: Kind
    var points: [Vec3]
    var radius: Double = 0.035
    var from: String
    var to: String
}

/// 标签引线：标签牌位置 + 引线指向的部件锚点
struct AssemblyLabel {
    var compId: Int
    var anchor: Vec3
    var plate: Vec3
}

/// 克隆件：同一仪器需要两件而清单只列一件时（如电解氯化铜的第二根石墨电极、
/// 盐桥原电池的第二个烧杯），克隆已建根节点并按此放置（共享几何/材质）。
struct AssemblyClone {
    var sourceId: Int
    var placement: AssemblyPlacement
    var labelText: String? = nil
    var labelAnchor: Vec3? = nil
    var labelPlate: Vec3? = nil
}

/// 离子迁移区（溶液内）：中心/半跨/液面下高度带
struct AssemblyIonZone {
    var centerX: Double
    var halfSpan: Double
    var z: Double
    var baseY: Double
    var topY: Double
}

struct SceneAssemblyPlan {
    var templateKey: String = "generic"
    var handcrafted: Bool = false
    var placements: [Int: AssemblyPlacement] = [:]
    var clones: [AssemblyClone] = []
    var connections: [AssemblyConnection] = []
    var labels: [AssemblyLabel] = []
    var electronPath: [Vec3] = []      // 电子沿导线路径（空 = 无外电路）
    var gasPath: [Vec3] = []           // 气体沿导管路径
    var ionZones: [AssemblyIonZone] = []
    var cationLabel: String = "+"
    var anionLabel: String = "−"
    var cameraAzimuth: Double = 0.36
    var cameraElevation: Double = 0.30
    var cameraDistance: Double = 10.2
}

// MARK: - 部件锚点（局部坐标，源自 Apparatus3D 建模尺寸，乘放置缩放）

enum AssemblyAnchor {
    static let benchY = -1.45
    /// 电极顶接线柱（Apparatus3D.buildElectrode：板顶 1.945、接线球 2.18）
    static func electrodeTop(_ p: AssemblyPlacement) -> Vec3 {
        Vec3(x: p.pos.x, y: p.pos.y + 2.18 * p.scale, z: p.pos.z)
    }
    /// 仪表端子（buildMeter：黑左 -0.34 / 红右 -0.12，y 0.30，前面 z 0.46）
    static func meterBlack(_ p: AssemblyPlacement) -> Vec3 {
        Vec3(x: p.pos.x - 0.34 * p.scale, y: p.pos.y + 0.30 * p.scale,
             z: p.pos.z + 0.46 * p.scale)
    }
    static func meterRed(_ p: AssemblyPlacement) -> Vec3 {
        Vec3(x: p.pos.x - 0.12 * p.scale, y: p.pos.y + 0.30 * p.scale,
             z: p.pos.z + 0.46 * p.scale)
    }
    /// 电源端子（buildPower：红左 -0.36 / 黑右 -0.08，y 0.24，前面 z 0.58）
    static func powerRed(_ p: AssemblyPlacement) -> Vec3 {
        Vec3(x: p.pos.x - 0.36 * p.scale, y: p.pos.y + 0.24 * p.scale,
             z: p.pos.z + 0.58 * p.scale)
    }
    static func powerBlack(_ p: AssemblyPlacement) -> Vec3 {
        Vec3(x: p.pos.x - 0.08 * p.scale, y: p.pos.y + 0.24 * p.scale,
             z: p.pos.z + 0.58 * p.scale)
    }
    /// 容器口中心（局部高度按 OBJ/程序化建模）
    static func mouth(_ kind: ApparatusKind, _ p: AssemblyPlacement) -> Vec3 {
        let h: Double
        switch kind {
        case .beaker: h = 1.30
        case .conical: h = 1.54
        case .cell: h = 1.36
        case .testTube: h = 1.75
        case .gasJar: h = 1.60
        case .roundFlask: h = 2.10
        case .distillFlask: h = 2.10
        case .volumetric: h = 2.35
        case .bottle: h = 1.50
        case .meter: h = 1.18
        default: h = 1.40
        }
        return Vec3(x: p.pos.x, y: p.pos.y + h * p.scale, z: p.pos.z)
    }
    /// 蒸馏烧瓶支管口（OBJ 叠加支管末端 1.14, 0.78）
    static func distillSidearmTip(_ p: AssemblyPlacement) -> Vec3 {
        Vec3(x: p.pos.x + 1.14 * p.scale, y: p.pos.y + 0.78 * p.scale, z: p.pos.z)
    }
    /// 冷凝管上口/下口（中心 0.05,1.18，倾斜 0.98，半长 1.45）
    static func condenserUpper(_ p: AssemblyPlacement) -> Vec3 {
        Vec3(x: p.pos.x - 1.15 * p.scale, y: p.pos.y + 1.99 * p.scale, z: p.pos.z)
    }
    static func condenserLower(_ p: AssemblyPlacement) -> Vec3 {
        Vec3(x: p.pos.x + 1.25 * p.scale, y: p.pos.y + 0.37 * p.scale, z: p.pos.z)
    }
    /// 滴定管尖嘴（抬升后局部 y≈1.17，见 Apparatus3D 滴定管抬升）
    static func buretteTip(_ p: AssemblyPlacement) -> Vec3 {
        Vec3(x: p.pos.x + 0.02 * p.scale, y: p.pos.y + 1.17 * p.scale, z: p.pos.z)
    }
    /// 漏斗茎尖（抬升后：普通漏斗 0.90 / 分液漏斗 0.80）
    static func funnelTip(_ kind: ApparatusKind, _ p: AssemblyPlacement) -> Vec3 {
        let h = kind == .sepFunnel ? 0.80 : 0.90
        return Vec3(x: p.pos.x + 0.05 * p.scale, y: p.pos.y + h * p.scale, z: p.pos.z)
    }
    /// 洗气瓶长管进口（伸入液面下）/ 短管出口
    static func washInlet(_ p: AssemblyPlacement) -> Vec3 {
        Vec3(x: p.pos.x - 0.12 * p.scale, y: p.pos.y + 2.05 * p.scale, z: p.pos.z)
    }
    static func washOutlet(_ p: AssemblyPlacement) -> Vec3 {
        Vec3(x: p.pos.x + 0.55 * p.scale, y: p.pos.y + 2.02 * p.scale, z: p.pos.z)
    }
}

// MARK: - 组装计划构建器

final class AssemblyBuilder {
    let item: Experiment
    let config: ExperimentSceneConfig
    let comps: [SceneComponent]
    var plan = SceneAssemblyPlan()
    private var used: Set<Int> = []

    init(item: Experiment, config: ExperimentSceneConfig, comps: [SceneComponent]) {
        self.item = item; self.config = config; self.comps = comps
    }

    var main: SceneComponent { comps.first(where: { $0.isMain }) ?? comps[0] }
    func comp(_ kind: ApparatusKind) -> SceneComponent? {
        comps.first(where: { $0.kind == kind && !used.contains($0.id) })
    }
    func compsOf(_ kind: ApparatusKind) -> [SceneComponent] {
        comps.filter { $0.kind == kind }
    }
    func named(_ needle: String) -> SceneComponent? {
        comps.first(where: { $0.name.contains(needle) && !used.contains($0.id) })
    }
    @discardableResult
    func place(_ c: SceneComponent, _ p: AssemblyPlacement) -> AssemblyPlacement {
        plan.placements[c.id] = p
        used.insert(c.id)
        return p
    }
    func placed(_ c: SceneComponent) -> AssemblyPlacement? { plan.placements[c.id] }
    var unplaced: [SceneComponent] { comps.filter { !used.contains($0.id) } }

    /// 试剂/小件收紧排布：主装置两侧后排弧线，不散布台面、不遮挡主体
    func placeReagents(scale: Double = 0.72, spread: Double = 2.35) {
        let rest = unplaced
        for (i, c) in rest.enumerated() {
            if c.kind == .tube || c.kind == .wire {
                // 导线/导管本体由真连接代替，隐藏不冒充
                place(c, AssemblyPlacement(pos: Vec3(x: 0, y: AssemblyAnchor.benchY, z: -2.4),
                                           scale: 0.01, hidden: true, labelHidden: true))
                continue
            }
            let side: Double = i % 2 == 0 ? -1 : 1
            let rank = Double(i / 2)
            let x = side * (spread + rank * 0.55)
            let z = -0.85 - rank * 0.55
            let s = c.kind == .card || c.kind == .tool ? scale * 0.85 : scale
            place(c, AssemblyPlacement(
                pos: Vec3(x: x, y: AssemblyAnchor.benchY, z: z), scale: s,
                yaw: -side * 0.35))
        }
    }

    /// 仪表/电源后上方支架（立柱+横杆，仪表不悬空）
    func addMeterStand(_ p: AssemblyPlacement, name: String) {
        let z = p.pos.z
        let topY = p.pos.y + 0.08
        for sx in [-0.62, 0.62] {
            plan.connections.append(AssemblyConnection(
                kind: .support,
                points: [Vec3(x: p.pos.x + sx, y: AssemblyAnchor.benchY, z: z),
                         Vec3(x: p.pos.x + sx, y: topY, z: z)],
                radius: 0.045, from: "台面", to: "\(name)支架立柱"))
        }
        plan.connections.append(AssemblyConnection(
            kind: .support,
            points: [Vec3(x: p.pos.x - 0.62, y: topY, z: z),
                     Vec3(x: p.pos.x + 0.62, y: topY, z: z)],
            radius: 0.04, from: "\(name)支架横杆左", to: "\(name)支架横杆右"))
    }

    /// 导线：电极顶 → 仪表/电源端子（上拱绕行，不穿容器）
    func wire(from a: Vec3, to b: Vec3, red: Bool, fromName: String, toName: String) {
        let lift = max(a.y, b.y) + 0.42
        let mid1 = Vec3(x: a.x + (a.x < b.x ? -0.18 : 0.18), y: lift, z: (a.z + b.z) / 2 + 0.15)
        let mid2 = Vec3(x: b.x + (b.x < a.x ? -0.22 : 0.22), y: lift - 0.12, z: b.z + 0.28)
        plan.connections.append(AssemblyConnection(
            kind: red ? .wireRed : .wireBlack,
            points: [a, mid1, mid2, b], radius: 0.035,
            from: fromName, to: toName))
    }

    /// 玻璃导管：口到口（上拱，末端伸入目标容器口内）
    func glassTube(from a: Vec3, to b: Vec3, fromName: String, toName: String,
                   lift: Double = 0.45) {
        let topY = max(a.y, b.y) + lift
        let points = [a,
                      Vec3(x: a.x + 0.25, y: topY, z: a.z),
                      Vec3(x: b.x - 0.25, y: topY - 0.08, z: b.z),
                      b]
        plan.connections.append(AssemblyConnection(
            kind: .glassTube, points: points, radius: 0.065,
            from: fromName, to: toName))
        if plan.gasPath.isEmpty { plan.gasPath = points }
    }

    /// 全部放置完成后生成标签引线：牌在部件外侧上方，引线指向部件锚点，
    /// 同侧标签按高度错开，不堆在模型上。
    func finishLabels() {
        var sideCount: [Int: Int] = [:]
        for c in comps {
            guard let p = plan.placements[c.id], !p.hidden, !p.labelHidden else { continue }
            let anchor = labelAnchor(c, p)
            let side = p.labelSide != 0 ? p.labelSide : (anchor.x >= 0 ? 1.0 : -1.0)
            let key = side > 0 ? 1 : -1
            let rank = sideCount[key, default: 0]
            sideCount[key] = rank + 1
            let plate = Vec3(x: anchor.x + side * (0.85 + Double(rank % 2) * 0.35),
                             y: anchor.y + 0.42 + Double(rank) * 0.34,
                             z: anchor.z + 0.25)
            plan.labels.append(AssemblyLabel(compId: c.id, anchor: anchor, plate: plate))
        }
    }

    private func labelAnchor(_ c: SceneComponent, _ p: AssemblyPlacement) -> Vec3 {
        switch c.kind {
        case .electrode:
            return Vec3(x: p.pos.x, y: p.pos.y + 1.55 * p.scale, z: p.pos.z)
        case .meter, .power:
            return Vec3(x: p.pos.x, y: p.pos.y + 0.95 * p.scale, z: p.pos.z + 0.30 * p.scale)
        case .condenser:
            return Vec3(x: p.pos.x + 0.05 * p.scale, y: p.pos.y + 1.55 * p.scale, z: p.pos.z)
        case .burette, .funnel, .sepFunnel, .stand, .thermometer:
            return Vec3(x: p.pos.x, y: p.pos.y + 1.85 * p.scale, z: p.pos.z)
        case .lamp:
            return Vec3(x: p.pos.x, y: p.pos.y + 0.85 * p.scale, z: p.pos.z)
        default:
            let m = AssemblyAnchor.mouth(c.kind, p)
            return Vec3(x: m.x, y: m.y - 0.35 * p.scale, z: m.z + 0.30 * p.scale)
        }
    }
}

// MARK: - 电化学逐场景手工注册表（12 条逐个登记）

/// 单容器电化学手工参数：左右电极身份、离子身份、取景逐条给定，
/// 不靠仪器清单顺序猜（电极左右决定正负极/阴阳极身份，不可交换）。
struct ElectroSpec {
    var leftElectrode: String       // 左电极名匹配（清单中查找）
    var rightElectrode: String      // 右电极名匹配；与左相同 = 清单只列一件，需克隆
    var cation: String
    var anion: String
    var vesselScale: Double = 1.5
    var electrodeX: Double = 0.52
    var electrodeScale: Double = 0.95
    var cameraDistance: Double = 9.6
    var note: String
}

enum SceneAssembly {
    /// 电化学 12 条（chem-data.json category=电化学）逐个手工登记表。
    /// 特殊场景（盐桥双烧杯/腐蚀/电解水/燃料电池/铅酸/对比三电极/牺牲阳极）
    /// 在 electroPlan 内按 id 走专属组装，其余走 singleVesselElectro + 本表参数。
    static let electroSpecs: [String: ElectroSpec] = [
        "exp-0027": ElectroSpec(leftElectrode: "锌片", rightElectrode: "铜片",
                                cation: "H⁺", anion: "SO₄²⁻",
                                note: "锌铜稀硫酸：Zn 负极左、Cu 正极右，电流表后上方"),
        "exp-0028": ElectroSpec(leftElectrode: "锌片", rightElectrode: "铜片",
                                cation: "Cu²⁺", anion: "SO₄²⁻", cameraDistance: 10.8,
                                note: "盐桥双烧杯：左 Zn/ZnSO₄、右 Cu/CuSO₄，盐桥跨两杯"),
        "exp-0029": ElectroSpec(leftElectrode: "石墨电极", rightElectrode: "石墨电极",
                                cation: "Cu²⁺", anion: "Cl⁻",
                                note: "电解 CuCl₂：双石墨（克隆第二根），左阳极析 Cl₂"),
        "exp-0030": ElectroSpec(leftElectrode: "石墨电极", rightElectrode: "铁电极",
                                cation: "Na⁺", anion: "Cl⁻",
                                note: "电解饱和食盐水：石墨阳极左、铁阴极右"),
        "exp-0031": ElectroSpec(leftElectrode: "铜板", rightElectrode: "铁片",
                                cation: "Cu²⁺", anion: "SO₄²⁻",
                                note: "电镀铜：铜板阳极左、铁件阴极右"),
        "exp-0032": ElectroSpec(leftElectrode: "粗铜板", rightElectrode: "纯铜片",
                                cation: "Cu²⁺", anion: "SO₄²⁻",
                                note: "粗铜精炼：粗铜阳极左、纯铜阴极右"),
        "exp-0033": ElectroSpec(leftElectrode: "铁钉", rightElectrode: "铁钉",
                                cation: "Fe²⁺", anion: "OH⁻", cameraDistance: 10.4,
                                note: "金属腐蚀条件探究：试管+铁钉，无外电路"),
        "exp-0034": ElectroSpec(leftElectrode: "锌片", rightElectrode: "铁片",
                                cation: "Na⁺", anion: "Cl⁻",
                                note: "牺牲阳极：Zn 左 Fe 右，导线直连两电极（无仪表）"),
        "exp-0068": ElectroSpec(leftElectrode: "水电解器", rightElectrode: "水电解器",
                                cation: "H⁺", anion: "OH⁻", cameraDistance: 10.0,
                                note: "电解水：电解器居中，电源后上方双线接顶端子"),
        "exp-0100": ElectroSpec(leftElectrode: "粗铜", rightElectrode: "铁片",
                                cation: "Cu²⁺", anion: "SO₄²⁻", cameraDistance: 10.2,
                                note: "精炼与电镀对比：粗铜/铜板/铁片三电极同槽"),
        "exp-0101": ElectroSpec(leftElectrode: "燃料电池演示器", rightElectrode: "燃料电池演示器",
                                cation: "H⁺", anion: "OH⁻", cameraDistance: 10.6,
                                note: "燃料电池：演示器居中，氢/氧气源两侧导管接入"),
        "exp-0102": ElectroSpec(leftElectrode: "铅酸蓄电池", rightElectrode: "铅酸蓄电池",
                                cation: "H⁺", anion: "SO₄²⁻", cameraDistance: 10.4,
                                note: "铅酸蓄电池：电池居中，电压表/充电器后上方双路接线"),
    ]

    /// 入口：按实验 id / 模板产出组装计划（全部 111 条都有计划）
    static func plan(item: Experiment, config: ExperimentSceneConfig,
                     comps: [SceneComponent]) -> SceneAssemblyPlan {
        let b = AssemblyBuilder(item: item, config: config, comps: comps)
        if let spec = electroSpecs[item.id] {
            electroPlan(b, spec: spec)
        } else {
            switch config.template {
            case "distillation": distillationPlan(b)
            case "titration": titrationPlan(b)
            case "gasPrep": gasPrepPlan(b)
            case "heating", "flame": heatingPlan(b)
            case "separation", "extraction": separationPlan(b)
            case "galvanic", "electrolysis": genericElectroPlan(b)
            default: genericPlan(b)
            }
        }
        // 兜底：任何未放置仪器收紧排布，绝不散布/悬空
        if !b.unplaced.isEmpty { b.placeReagents() }
        b.finishLabels()
        return b.plan
    }

    // MARK: 电化学

    private static func electroPlan(_ b: AssemblyBuilder, spec: ElectroSpec) {
        b.plan.handcrafted = true
        b.plan.templateKey = "electro:\(b.item.id)"
        b.plan.cationLabel = spec.cation
        b.plan.anionLabel = spec.anion
        b.plan.cameraDistance = spec.cameraDistance
        b.plan.cameraAzimuth = 0.34
        b.plan.cameraElevation = 0.30
        switch b.item.id {
        case "exp-0028": saltBridgePlan(b, spec: spec)
        case "exp-0033": corrosionPlan(b, spec: spec)
        case "exp-0034": singleVesselElectro(b, spec: spec, directWire: true)
        case "exp-0068": waterElectrolysisPlan(b, spec: spec)
        case "exp-0100": tripleElectrodePlan(b, spec: spec)
        case "exp-0101": fuelCellPlan(b, spec: spec)
        case "exp-0102": leadAcidPlan(b, spec: spec)
        default: singleVesselElectro(b, spec: spec, directWire: false)
        }
    }

    /// 单容器标杆组装（对标参考图）：容器居中放大、电极插进溶液左右分立、
    /// 仪表/电源在后上方有支架、红黑导线电极顶→端子、电子沿导线、离子在液内。
    private static func singleVesselElectro(_ b: AssemblyBuilder, spec: ElectroSpec,
                                            directWire: Bool) {
        let bench = AssemblyAnchor.benchY
        let vessel = b.main
        let vp = b.place(vessel, AssemblyPlacement(
            pos: Vec3(x: 0, y: bench, z: 0.25), scale: spec.vesselScale))
        // 左右电极按身份查找（不按清单顺序）
        guard let left = b.named(spec.leftElectrode) else { return }
        let lp = b.place(left, AssemblyPlacement(
            pos: Vec3(x: -spec.electrodeX, y: bench + 0.07, z: 0.25),
            scale: spec.electrodeScale, yaw: 0.18, labelSide: -1))
        var rp: AssemblyPlacement
        var rightName = spec.rightElectrode
        if let right = b.named(spec.rightElectrode), right.id != left.id {
            rp = b.place(right, AssemblyPlacement(
                pos: Vec3(x: spec.electrodeX, y: bench + 0.07, z: 0.25),
                scale: spec.electrodeScale, yaw: -0.18, labelSide: 1))
        } else {
            // 清单只列一件（如石墨电极）：克隆第二根到右侧
            rp = AssemblyPlacement(
                pos: Vec3(x: spec.electrodeX, y: bench + 0.07, z: 0.25),
                scale: spec.electrodeScale, yaw: -0.18, labelSide: 1)
            b.plan.clones.append(AssemblyClone(
                sourceId: left.id, placement: rp,
                labelText: spec.rightElectrode + "（右）",
                labelAnchor: Vec3(x: rp.pos.x, y: rp.pos.y + 1.55 * rp.scale, z: rp.pos.z),
                labelPlate: Vec3(x: rp.pos.x + 1.15, y: rp.pos.y + 2.15 * rp.scale,
                                 z: rp.pos.z + 0.25)))
            rightName = spec.rightElectrode + "（右）"
        }
        let leftTop = AssemblyAnchor.electrodeTop(lp)
        let rightTop = AssemblyAnchor.electrodeTop(rp)
        if directWire {
            // 牺牲阳极：导线直连 Zn 顶 → Fe 顶（电子 Zn→Fe）
            b.wire(from: leftTop, to: rightTop, red: false,
                   fromName: "\(spec.leftElectrode)顶", toName: "\(rightName)顶")
            b.plan.electronPath = [leftTop,
                                   Vec3(x: 0, y: leftTop.y + 0.55, z: 0.05),
                                   rightTop]
        } else if let meter = b.comp(.meter) {
            let mp = b.place(meter, AssemblyPlacement(
                pos: Vec3(x: 0, y: bench + 0.92, z: -1.78), scale: 1.08))
            b.addMeterStand(mp, name: meter.name)
            // 左电极（负极）→ 黑端子，右电极（正极）→ 红端子
            b.wire(from: leftTop, to: AssemblyAnchor.meterBlack(mp), red: false,
                   fromName: "\(spec.leftElectrode)顶（负极）", toName: "\(meter.name)黑端子")
            b.wire(from: AssemblyAnchor.meterRed(mp), to: rightTop, red: true,
                   fromName: "\(meter.name)红端子", toName: "\(rightName)顶（正极）")
            b.plan.electronPath = [leftTop, AssemblyAnchor.meterBlack(mp),
                                   AssemblyAnchor.meterRed(mp), rightTop]
        } else if let power = b.comp(.power) {
            let pp = b.place(power, AssemblyPlacement(
                pos: Vec3(x: 0, y: bench + 0.98, z: -1.82), scale: 1.12))
            b.addMeterStand(pp, name: power.name)
            // 左电极（阳极）→ 电源红端子（+），电源黑端子（−）→ 右电极（阴极）
            b.wire(from: leftTop, to: AssemblyAnchor.powerRed(pp), red: true,
                   fromName: "\(spec.leftElectrode)顶（阳极）", toName: "\(power.name)红端子(+)")
            b.wire(from: AssemblyAnchor.powerBlack(pp), to: rightTop, red: false,
                   fromName: "\(power.name)黑端子(−)", toName: "\(rightName)顶（阴极）")
            // 电子：阳极 → 电源(+) → 电源(−) → 阴极
            b.plan.electronPath = [leftTop, AssemblyAnchor.powerRed(pp),
                                   AssemblyAnchor.powerBlack(pp), rightTop]
        }
        // 离子区：容器液面下、两电极之间
        let mouth = AssemblyAnchor.mouth(vessel.kind, vp)
        b.plan.ionZones = [AssemblyIonZone(
            centerX: 0, halfSpan: spec.electrodeX - 0.08, z: 0.48,
            baseY: bench + 0.28, topY: mouth.y - 0.38)]
        b.placeReagents(scale: 0.68, spread: 2.45)
    }

    /// 盐桥原电池：双烧杯（克隆第二杯）+ 盐桥横跨两杯液面 + 电流表后上方
    private static func saltBridgePlan(_ b: AssemblyBuilder, spec: ElectroSpec) {
        let bench = AssemblyAnchor.benchY
        let beaker = b.main
        let bp = b.place(beaker, AssemblyPlacement(
            pos: Vec3(x: -1.08, y: bench, z: 0.25), scale: 1.38, labelSide: -1))
        // 右烧杯克隆（CuSO₄ 溶液杯）
        let rp = AssemblyPlacement(pos: Vec3(x: 1.08, y: bench, z: 0.25),
                                   scale: 1.38, labelSide: 1)
        b.plan.clones.append(AssemblyClone(
            sourceId: beaker.id, placement: rp, labelText: "烧杯（CuSO₄）",
            labelAnchor: Vec3(x: rp.pos.x, y: rp.pos.y + 1.45, z: rp.pos.z + 0.4),
            labelPlate: Vec3(x: rp.pos.x + 1.25, y: rp.pos.y + 2.25, z: rp.pos.z + 0.3)))
        _ = bp
        guard let zn = b.named("锌片"), let cu = b.named("铜片") else { return }
        let zp = b.place(zn, AssemblyPlacement(
            pos: Vec3(x: -1.28, y: bench + 0.07, z: 0.42), scale: 0.92,
            yaw: 0.18, labelSide: -1))
        let cp = b.place(cu, AssemblyPlacement(
            pos: Vec3(x: 1.28, y: bench + 0.07, z: 0.42), scale: 0.92,
            yaw: -0.18, labelSide: 1))
        // 盐桥：U 形管横向拉伸，两腿分别插入两杯液面下（z 偏后避开电极）
        if let bridge = b.named("盐桥") {
            b.place(bridge, AssemblyPlacement(
                pos: Vec3(x: 0, y: bench + 0.52, z: -0.08), scale: 1.0,
                scaleXYZ: Vec3(x: 1.72, y: 0.98, z: 1.0)))
        }
        if let meter = b.comp(.meter) {
            let mp = b.place(meter, AssemblyPlacement(
                pos: Vec3(x: 0, y: bench + 1.02, z: -1.85), scale: 1.08))
            b.addMeterStand(mp, name: meter.name)
            b.wire(from: AssemblyAnchor.electrodeTop(zp),
                   to: AssemblyAnchor.meterBlack(mp), red: false,
                   fromName: "锌片顶（负极）", toName: "\(meter.name)黑端子")
            b.wire(from: AssemblyAnchor.meterRed(mp),
                   to: AssemblyAnchor.electrodeTop(cp), red: true,
                   fromName: "\(meter.name)红端子", toName: "铜片顶（正极）")
            b.plan.electronPath = [AssemblyAnchor.electrodeTop(zp),
                                   AssemblyAnchor.meterBlack(mp),
                                   AssemblyAnchor.meterRed(mp),
                                   AssemblyAnchor.electrodeTop(cp)]
        }
        // 离子分别在两杯内迁移（不穿空气）
        b.plan.ionZones = [
            AssemblyIonZone(centerX: -1.08, halfSpan: 0.34, z: 0.55,
                            baseY: bench + 0.30, topY: bench + 1.25),
            AssemblyIonZone(centerX: 1.08, halfSpan: 0.34, z: 0.55,
                            baseY: bench + 0.30, topY: bench + 1.25),
        ]
        b.placeReagents(scale: 0.66, spread: 2.65)
    }

    /// 金属腐蚀条件探究：试管居中、铁钉斜插管内、试剂紧凑两侧（无外电路）
    private static func corrosionPlan(_ b: AssemblyBuilder, spec: ElectroSpec) {
        let bench = AssemblyAnchor.benchY
        let tube = b.main
        b.place(tube, AssemblyPlacement(
            pos: Vec3(x: -0.35, y: bench, z: 0.3), scale: 1.5, labelSide: -1))
        if let nail = b.named("铁钉") {
            // 铁钉模型横置，滚转近竖直后斜插试管口
            b.place(nail, AssemblyPlacement(
                pos: Vec3(x: -0.18, y: bench + 1.55, z: 0.42), scale: 1.15,
                roll: -1.25, labelSide: 1))
        }
        b.plan.ionZones = [AssemblyIonZone(
            centerX: -0.35, halfSpan: 0.16, z: 0.55,
            baseY: bench + 0.45, topY: bench + 1.55)]
        b.placeReagents(scale: 0.7, spread: 1.95)
    }

    /// 电解水：电解器居中放大、电源后上方、双线接电解器顶端子
    private static func waterElectrolysisPlan(_ b: AssemblyBuilder, spec: ElectroSpec) {
        let bench = AssemblyAnchor.benchY
        let device = b.main
        let dp = b.place(device, AssemblyPlacement(
            pos: Vec3(x: -0.25, y: bench, z: 0.25), scale: 1.55))
        // 电解器顶左右端子（模型顶面 ±0.35）
        let leftTerm = Vec3(x: dp.pos.x - 0.54, y: dp.pos.y + 1.86, z: dp.pos.z)
        let rightTerm = Vec3(x: dp.pos.x + 0.54, y: dp.pos.y + 1.86, z: dp.pos.z)
        if let power = b.comp(.power) {
            let pp = b.place(power, AssemblyPlacement(
                pos: Vec3(x: 0.55, y: bench + 1.0, z: -1.85), scale: 1.12))
            b.addMeterStand(pp, name: power.name)
            b.wire(from: AssemblyAnchor.powerRed(pp), to: leftTerm, red: true,
                   fromName: "\(power.name)红端子(+)", toName: "水电解器左端子（阳极）")
            b.wire(from: AssemblyAnchor.powerBlack(pp), to: rightTerm, red: false,
                   fromName: "\(power.name)黑端子(−)", toName: "水电解器右端子（阴极）")
            b.plan.electronPath = [leftTerm, AssemblyAnchor.powerRed(pp),
                                   AssemblyAnchor.powerBlack(pp), rightTerm]
        }
        b.plan.ionZones = [AssemblyIonZone(
            centerX: dp.pos.x, halfSpan: 0.42, z: 0.55,
            baseY: bench + 0.35, topY: bench + 1.35)]
        b.placeReagents(scale: 0.7, spread: 2.3)
    }

    /// 精炼与电镀对比：粗铜（左阳极）/铜板（中）/铁片（右阴极）三电极同槽
    private static func tripleElectrodePlan(_ b: AssemblyBuilder, spec: ElectroSpec) {
        let bench = AssemblyAnchor.benchY
        let cell = b.main
        b.place(cell, AssemblyPlacement(
            pos: Vec3(x: 0, y: bench, z: 0.25), scale: 1.55))
        var tops: [String: Vec3] = [:]
        for (name, x, side) in [("粗铜", -0.62, -1.0), ("铜板", 0.0, -1.0),
                                ("铁片", 0.62, 1.0)] {
            if let e = b.named(name) {
                let p = b.place(e, AssemblyPlacement(
                    pos: Vec3(x: x, y: bench + 0.07, z: 0.25), scale: 0.9,
                    yaw: x == 0 ? 0 : (x < 0 ? 0.15 : -0.15), labelSide: side))
                tops[name] = AssemblyAnchor.electrodeTop(p)
            }
        }
        if let power = b.comp(.power), let left = tops["粗铜"], let right = tops["铁片"] {
            let pp = b.place(power, AssemblyPlacement(
                pos: Vec3(x: 0, y: bench + 1.02, z: -1.85), scale: 1.12))
            b.addMeterStand(pp, name: power.name)
            b.wire(from: left, to: AssemblyAnchor.powerRed(pp), red: true,
                   fromName: "粗铜顶（阳极）", toName: "\(power.name)红端子(+)")
            b.wire(from: AssemblyAnchor.powerBlack(pp), to: right, red: false,
                   fromName: "\(power.name)黑端子(−)", toName: "铁片顶（阴极）")
            b.plan.electronPath = [left, AssemblyAnchor.powerRed(pp),
                                   AssemblyAnchor.powerBlack(pp), right]
        }
        b.plan.ionZones = [AssemblyIonZone(
            centerX: 0, halfSpan: 0.52, z: 0.5,
            baseY: bench + 0.3, topY: bench + 1.35)]
        b.placeReagents(scale: 0.68, spread: 2.5)
    }

    /// 燃料电池：演示器居中、氢/氧气源两侧导管接入演示器侧口、
    /// 电压表后上方、小风扇前右，导线演示器端子→电压表/风扇
    private static func fuelCellPlan(_ b: AssemblyBuilder, spec: ElectroSpec) {
        let bench = AssemblyAnchor.benchY
        let device = b.main
        let dp = b.place(device, AssemblyPlacement(
            pos: Vec3(x: 0, y: bench, z: 0.15), scale: 1.6))
        let leftTerm = Vec3(x: dp.pos.x - 0.56, y: dp.pos.y + 1.92, z: dp.pos.z)
        let rightTerm = Vec3(x: dp.pos.x + 0.56, y: dp.pos.y + 1.92, z: dp.pos.z)
        // 气源瓶两侧，导管瓶口 → 演示器侧口
        if let h2 = b.named("氢气") {
            let p = b.place(h2, AssemblyPlacement(
                pos: Vec3(x: -2.15, y: bench, z: -0.35), scale: 0.95, labelSide: -1))
            b.glassTube(from: AssemblyAnchor.mouth(.bottle, p),
                        to: Vec3(x: dp.pos.x - 0.82, y: dp.pos.y + 0.95, z: dp.pos.z),
                        fromName: "氢气源瓶口", toName: "燃料电池演示器氢气入口", lift: 0.3)
        }
        if let o2 = b.named("氧气") {
            let p = b.place(o2, AssemblyPlacement(
                pos: Vec3(x: 2.15, y: bench, z: -0.35), scale: 0.95, labelSide: 1))
            b.glassTube(from: AssemblyAnchor.mouth(.bottle, p),
                        to: Vec3(x: dp.pos.x + 0.82, y: dp.pos.y + 0.95, z: dp.pos.z),
                        fromName: "氧气源瓶口", toName: "燃料电池演示器氧气入口", lift: 0.3)
            b.plan.gasPath = []
        }
        if let meter = b.named("电压表") {
            let mp = b.place(meter, AssemblyPlacement(
                pos: Vec3(x: -0.85, y: bench + 1.05, z: -1.9), scale: 1.05))
            b.addMeterStand(mp, name: meter.name)
            b.wire(from: leftTerm, to: AssemblyAnchor.meterBlack(mp), red: false,
                   fromName: "演示器负极端子", toName: "电压表黑端子")
            b.wire(from: AssemblyAnchor.meterRed(mp), to: rightTerm, red: true,
                   fromName: "电压表红端子", toName: "演示器正极端子")
            b.plan.electronPath = [leftTerm, AssemblyAnchor.meterBlack(mp),
                                   AssemblyAnchor.meterRed(mp), rightTerm]
        }
        if let fan = b.named("风扇") {
            let fp = b.place(fan, AssemblyPlacement(
                pos: Vec3(x: 1.85, y: bench, z: 1.0), scale: 0.95, yaw: -0.4))
            b.wire(from: rightTerm,
                   to: Vec3(x: fp.pos.x - 0.3, y: fp.pos.y + 0.75, z: fp.pos.z),
                   red: true, fromName: "演示器正极端子", toName: "小风扇接线端")
            b.wire(from: Vec3(x: fp.pos.x - 0.05, y: fp.pos.y + 0.6, z: fp.pos.z),
                   to: leftTerm, red: false,
                   fromName: "小风扇接线端", toName: "演示器负极端子")
        }
        b.plan.ionZones = [AssemblyIonZone(
            centerX: 0, halfSpan: 0.4, z: 0.5,
            baseY: bench + 0.4, topY: bench + 1.4)]
        b.placeReagents(scale: 0.68, spread: 2.9)
    }

    /// 铅酸蓄电池：电池居中、电压表后左上/充电器后右上双路接电池顶端子、
    /// 密度计前右（测电解液密度）
    private static func leadAcidPlan(_ b: AssemblyBuilder, spec: ElectroSpec) {
        let bench = AssemblyAnchor.benchY
        let battery = b.main
        let bp = b.place(battery, AssemblyPlacement(
            pos: Vec3(x: -0.3, y: bench, z: 0.25), scale: 1.6))
        // 蓄电池顶端子（buildMeter 蓄电池：红左 -0.38 / 黑右 +0.38，y 1.38）
        let posTerm = Vec3(x: bp.pos.x - 0.61, y: bp.pos.y + 2.21, z: bp.pos.z)
        let negTerm = Vec3(x: bp.pos.x + 0.61, y: bp.pos.y + 2.21, z: bp.pos.z)
        if let meter = b.named("电压表") {
            let mp = b.place(meter, AssemblyPlacement(
                pos: Vec3(x: -1.55, y: bench + 1.15, z: -1.9), scale: 1.05))
            b.addMeterStand(mp, name: meter.name)
            b.wire(from: negTerm, to: AssemblyAnchor.meterBlack(mp), red: false,
                   fromName: "蓄电池负极柱", toName: "电压表黑端子")
            b.wire(from: AssemblyAnchor.meterRed(mp), to: posTerm, red: true,
                   fromName: "电压表红端子", toName: "蓄电池正极柱")
            b.plan.electronPath = [negTerm, AssemblyAnchor.meterBlack(mp),
                                   AssemblyAnchor.meterRed(mp), posTerm]
        }
        if let charger = b.comp(.power) {
            let pp = b.place(charger, AssemblyPlacement(
                pos: Vec3(x: 1.35, y: bench + 1.05, z: -1.9), scale: 1.1))
            b.addMeterStand(pp, name: charger.name)
            b.wire(from: AssemblyAnchor.powerRed(pp), to: posTerm, red: true,
                   fromName: "\(charger.name)红端子(+)", toName: "蓄电池正极柱")
            b.wire(from: AssemblyAnchor.powerBlack(pp), to: negTerm, red: false,
                   fromName: "\(charger.name)黑端子(−)", toName: "蓄电池负极柱")
        }
        if let hydro = b.comp(.thermometer) {
            b.place(hydro, AssemblyPlacement(
                pos: Vec3(x: 1.95, y: bench, z: 0.75), scale: 0.95, labelSide: 1))
        }
        b.plan.ionZones = [AssemblyIonZone(
            centerX: bp.pos.x, halfSpan: 0.45, z: 0.55,
            baseY: bench + 0.4, topY: bench + 1.5)]
        b.placeReagents(scale: 0.68, spread: 2.9)
    }

    /// 非电化学类但模板为 galvanic/electrolysis（如胶体电泳、弱电解质电离）：
    /// 有电极+电源则按单容器电化学组装，否则收紧通用组装且无电子流。
    private static func genericElectroPlan(_ b: AssemblyBuilder) {
        b.plan.templateKey = "electro-generic"
        let electrodes = b.compsOf(.electrode)
        let hasSource = b.comp(.power) != nil || b.comp(.meter) != nil
        if !electrodes.isEmpty && hasSource {
            let spec = ElectroSpec(
                leftElectrode: electrodes[0].name,
                rightElectrode: electrodes.count > 1 ? electrodes[1].name : electrodes[0].name,
                cation: "+", anion: "−", note: "通用电化学组装")
            singleVesselElectro(b, spec: spec, directWire: false)
        } else {
            genericPlan(b)
        }
    }
}

// MARK: - 重点模板组装规则（仪器真连接）

extension SceneAssembly {
    /// 蒸馏：蒸馏烧瓶左上（酒精灯正下方加热）→ 支管口斜接冷凝管上口 →
    /// 冷凝管下口悬于接收锥形瓶口上方；铁架台在烧瓶后夹持瓶颈。
    private static func distillationPlan(_ b: AssemblyBuilder) {
        b.plan.templateKey = "distillation"
        b.plan.cameraDistance = 10.6
        let bench = AssemblyAnchor.benchY
        let flask = b.main
        let hasLamp = b.comp(.lamp) != nil
        let flaskY = hasLamp ? bench + 0.88 : bench + 0.35
        let fp = b.place(flask, AssemblyPlacement(
            pos: Vec3(x: -1.7, y: flaskY, z: 0.1), scale: 1.12, labelSide: -1))
        if let lamp = b.comp(.lamp) {
            b.place(lamp, AssemblyPlacement(
                pos: Vec3(x: -1.7, y: bench, z: 0.1), scale: 0.92, labelSide: -1))
        }
        if let stand = b.comp(.stand) {
            let sp = b.place(stand, AssemblyPlacement(
                pos: Vec3(x: -2.45, y: bench, z: -0.55), scale: 1.05, labelSide: -1))
            // 夹持臂：铁架台立柱 → 蒸馏烧瓶颈
            b.plan.connections.append(AssemblyConnection(
                kind: .clampArm,
                points: [Vec3(x: sp.pos.x + 0.35, y: flaskY + 1.85, z: sp.pos.z + 0.25),
                         Vec3(x: fp.pos.x - 0.1, y: flaskY + 1.95, z: fp.pos.z)],
                radius: 0.04, from: "铁架台夹持臂", to: "蒸馏烧瓶颈"))
        }
        if let condenser = b.comp(.condenser) {
            // 冷凝管站台面（自带支架），上口对准支管口，短橡胶管真连接
            let tip = AssemblyAnchor.distillSidearmTip(fp)
            let cs = 0.92
            let cx = tip.x - (-1.15 * cs) + 0.12
            let cp = b.place(condenser, AssemblyPlacement(
                pos: Vec3(x: cx, y: bench, z: 0.1), scale: cs, labelSide: 1))
            let upper = AssemblyAnchor.condenserUpper(cp)
            b.plan.connections.append(AssemblyConnection(
                kind: .rubberTube, points: [tip, upper], radius: 0.085,
                from: "蒸馏烧瓶支管口", to: "冷凝管上口（磨口连接）"))
            b.plan.gasPath = [Vec3(x: fp.pos.x, y: flaskY + 1.7, z: 0.1), tip, upper,
                              AssemblyAnchor.condenserLower(cp)]
            // 接收锥形瓶：瓶口正对冷凝管下口
            if let recv = b.comp(.conical) ?? b.comp(.beaker) {
                let lower = AssemblyAnchor.condenserLower(cp)
                b.place(recv, AssemblyPlacement(
                    pos: Vec3(x: lower.x, y: bench, z: 0.1), scale: 0.95,
                    labelSide: 1))
            }
        }
        if let thermo = b.comp(.thermometer) {
            // 温度计斜插烧瓶颈（水银球在支管口水平，模型内已有内置温度计，
            // 清单温度计置于烧瓶左前作备用读数，不与内置重叠）
            b.place(thermo, AssemblyPlacement(
                pos: Vec3(x: -2.95, y: bench, z: 0.85), scale: 0.85,
                roll: 0.12, labelSide: -1))
        }
        b.placeReagents(scale: 0.68, spread: 3.0)
    }

    /// 滴定：滴定管悬于锥形瓶/烧杯口正上方（尖嘴对瓶口中心），
    /// 第二支滴定管/移液管侧后，pH 计探头入液（导线连主机）。
    private static func titrationPlan(_ b: AssemblyBuilder) {
        b.plan.templateKey = "titration"
        b.plan.cameraDistance = 10.0
        let bench = AssemblyAnchor.benchY
        // 接收容器：锥形瓶优先，其次烧杯（main 可能就是滴定管）
        let receiver = b.comp(.conical) ?? b.comp(.beaker) ?? b.main
        let rp = b.place(receiver, AssemblyPlacement(
            pos: Vec3(x: 0.15, y: bench, z: 0.45), scale: 1.05, labelSide: 1))
        let mouth = AssemblyAnchor.mouth(receiver.kind, rp)
        if let burette = b.comp(.burette) {
            // 滴定管自带铁架台站台面，尖嘴对准瓶口中心上方
            let bs = 1.02
            let bp = b.place(burette, AssemblyPlacement(
                pos: Vec3(x: mouth.x - 0.02 * bs, y: bench, z: mouth.z),
                scale: bs, labelSide: -1))
            _ = AssemblyAnchor.buretteTip(bp)   // 尖嘴锚点（滴液落入瓶口）
        }
        if let second = b.comp(.burette) {
            b.place(second, AssemblyPlacement(
                pos: Vec3(x: -2.3, y: bench, z: -0.55), scale: 0.92, labelSide: -1))
        }
        if let meter = b.comp(.meter) {
            let mp = b.place(meter, AssemblyPlacement(
                pos: Vec3(x: 2.15, y: bench + 0.55, z: -1.15), scale: 1.0,
                yaw: -0.3, labelSide: 1))
            b.addMeterStand(mp, name: meter.name)
            // pH 电极探头线：主机端子 → 接收容器液面
            b.wire(from: AssemblyAnchor.meterBlack(mp),
                   to: Vec3(x: mouth.x + 0.28, y: mouth.y - 0.25, z: mouth.z),
                   red: false, fromName: "\(meter.name)探头端子",
                   toName: "\(receiver.name)液面（探头浸入）")
        }
        if let bath = b.comp(.waterBath) {
            b.place(bath, AssemblyPlacement(
                pos: Vec3(x: 0.15, y: bench - 0.02, z: 0.45), scale: 1.25,
                labelHidden: false, labelSide: 1))
            // 水浴托住锥形瓶：瓶体抬入水浴（覆盖先前放置）
            b.place(receiver, AssemblyPlacement(
                pos: Vec3(x: 0.15, y: bench + 0.42, z: 0.45), scale: 1.0,
                labelSide: 1))
        }
        b.placeReagents(scale: 0.68, spread: 2.55)
    }

    /// 气体制备：发生器左（分液漏斗插颈/酒精灯正下方）→ 导管 → 洗气瓶
    /// 长进短出 → 导管伸入集气瓶口内；无洗气瓶时发生器直连收集瓶。
    private static func gasPrepPlan(_ b: AssemblyBuilder) {
        b.plan.templateKey = "gasPrep"
        b.plan.cameraDistance = 10.8
        let bench = AssemblyAnchor.benchY
        let generator = b.main
        let hasLamp = b.comp(.lamp) != nil
        let genY = hasLamp && generator.kind != .conical ? bench + 0.82 : bench
        let gp = b.place(generator, AssemblyPlacement(
            pos: Vec3(x: -1.85, y: genY, z: 0.1),
            scale: generator.kind == .testTube ? 1.35 : 1.18, labelSide: -1))
        if let lamp = b.comp(.lamp) {
            b.place(lamp, AssemblyPlacement(
                pos: Vec3(x: -1.85, y: bench, z: 0.1), scale: 0.9, labelSide: -1))
        }
        // 分液/长颈漏斗：茎尖插入发生器颈口
        if let funnel = b.comp(.sepFunnel) ?? b.comp(.funnel) {
            let mouth = AssemblyAnchor.mouth(generator.kind, gp)
            let fs = 0.95
            let tipLocal = funnel.kind == .sepFunnel ? 0.80 : 0.90
            b.place(funnel, AssemblyPlacement(
                pos: Vec3(x: mouth.x - 0.05 * fs,
                          y: mouth.y - tipLocal * fs + 0.18, z: mouth.z),
                scale: fs, labelSide: -1))
        }
        if let thermo = b.comp(.thermometer) {
            let mouth = AssemblyAnchor.mouth(generator.kind, gp)
            b.place(thermo, AssemblyPlacement(
                pos: Vec3(x: mouth.x + 0.34, y: mouth.y - 0.55, z: mouth.z),
                scale: 0.8, roll: -0.14, labelSide: -1))
        }
        let genMouth = AssemblyAnchor.mouth(generator.kind, gp)
        let genOutlet = Vec3(x: genMouth.x + 0.30, y: genMouth.y - 0.12, z: genMouth.z)
        // 洗气瓶（长进短出）→ 集气瓶/接收瓶
        let wash = b.compsOf(.bottle).first(where: { $0.name.contains("洗气瓶") })
        let jar = b.comp(.gasJar)
        var lastOutlet = genOutlet
        var lastName = "\(generator.name)口"
        if let wash {
            let wp = b.place(wash, AssemblyPlacement(
                pos: Vec3(x: 0.15, y: bench, z: 0.05), scale: 1.02))
            b.glassTube(from: lastOutlet, to: AssemblyAnchor.washInlet(wp),
                        fromName: lastName, toName: "洗气瓶长管进口（伸入液面下）")
            lastOutlet = AssemblyAnchor.washOutlet(wp)
            lastName = "洗气瓶短管出口"
        }
        if let jar {
            let jp = b.place(jar, AssemblyPlacement(
                pos: Vec3(x: 2.05, y: bench, z: 0.25), scale: 1.12, labelSide: 1))
            let jarMouth = AssemblyAnchor.mouth(.gasJar, jp)
            // 导管末端伸入集气瓶口内（排气/排水收集姿态）
            b.glassTube(from: lastOutlet,
                        to: Vec3(x: jarMouth.x, y: jarMouth.y - 0.55, z: jarMouth.z),
                        fromName: lastName, toName: "集气瓶口内")
        } else if let recv = b.comp(.conical) ?? b.comp(.beaker) {
            let rp = b.place(recv, AssemblyPlacement(
                pos: Vec3(x: 2.05, y: bench, z: 0.25), scale: 1.05, labelSide: 1))
            let m = AssemblyAnchor.mouth(recv.kind, rp)
            b.glassTube(from: lastOutlet,
                        to: Vec3(x: m.x, y: m.y - 0.3, z: m.z),
                        fromName: lastName, toName: "\(recv.name)口内")
        }
        // 水槽（排水法）：集气瓶置于水槽旁前
        if let trough = b.compsOf(.beaker).first(where: { $0.name.contains("水槽") }) {
            b.place(trough, AssemblyPlacement(
                pos: Vec3(x: 2.05, y: bench, z: 1.35), scale: 1.05, labelSide: 1))
        }
        b.placeReagents(scale: 0.66, spread: 3.05)
    }

    /// 加热/焰色：主容器抬高、酒精灯正下方外焰加热；试管斜置，
    /// 铂丝/铜丝斜伸入火焰，坩埚在泥三角上。
    private static func heatingPlan(_ b: AssemblyBuilder) {
        b.plan.templateKey = "heating"
        b.plan.cameraDistance = 9.8
        let bench = AssemblyAnchor.benchY
        let vessel = b.main
        let hasLamp = b.comp(.lamp) != nil
        let vy = hasLamp ? bench + 0.92 : bench
        let vp = b.place(vessel, AssemblyPlacement(
            pos: Vec3(x: -0.3, y: vy, z: 0.2),
            scale: vessel.kind == .testTube ? 1.3 : 1.35,
            roll: vessel.kind == .testTube ? -0.16 : 0, labelSide: -1))
        if let lamp = b.comp(.lamp) {
            b.place(lamp, AssemblyPlacement(
                pos: Vec3(x: -0.3, y: bench, z: 0.2), scale: 0.95, labelSide: -1))
        }
        // 丝/条类斜伸入火焰或容器口
        for e in b.compsOf(.electrode) {
            b.place(e, AssemblyPlacement(
                pos: Vec3(x: 0.85, y: vy + 0.55, z: 0.45), scale: 0.9,
                roll: 0.85, labelSide: 1))
        }
        if let bath = b.comp(.waterBath) {
            b.place(bath, AssemblyPlacement(
                pos: Vec3(x: 1.75, y: bench, z: 0.35), scale: 1.1, labelSide: 1))
        }
        _ = vp
        b.placeReagents(scale: 0.68, spread: 2.5)
    }

    /// 过滤/萃取/蒸发：漏斗架于烧杯口上方（茎尖入杯口）、
    /// 蒸发皿在酒精灯正上方、容量瓶居中滴管悬口、铁架台后夹持。
    private static func separationPlan(_ b: AssemblyBuilder) {
        b.plan.templateKey = "separation"
        b.plan.cameraDistance = 10.2
        let bench = AssemblyAnchor.benchY
        let funnel = b.comp(.sepFunnel) ?? b.comp(.funnel)
        let beaker = b.comp(.beaker)
        if let funnel, let beaker {
            // 接收烧杯居中，漏斗茎尖伸入杯口（漏斗自带铁圈架站台面）
            let bp = b.place(beaker, AssemblyPlacement(
                pos: Vec3(x: -0.55, y: bench, z: 0.35), scale: 1.12, labelSide: -1))
            let mouth = AssemblyAnchor.mouth(.beaker, bp)
            b.place(funnel, AssemblyPlacement(
                pos: Vec3(x: mouth.x - 0.05, y: bench, z: mouth.z),
                scale: 1.05, labelSide: -1))
        } else if let funnel {
            b.place(funnel, AssemblyPlacement(
                pos: Vec3(x: -0.55, y: bench, z: 0.3), scale: 1.1, labelSide: -1))
        }
        // 蒸发皿 + 酒精灯正下方
        if let dish = b.comp(.dish) {
            let hasLamp = b.comp(.lamp) != nil
            b.place(dish, AssemblyPlacement(
                pos: Vec3(x: 1.55, y: hasLamp ? bench + 0.95 : bench, z: 0.3),
                scale: 1.25, labelSide: 1))
            if let lamp = b.comp(.lamp) {
                b.place(lamp, AssemblyPlacement(
                    pos: Vec3(x: 1.55, y: bench, z: 0.3), scale: 0.92, labelSide: 1))
            }
        }
        // 容量瓶居中 + 胶头滴管悬于瓶口上方（定容）
        if let volumetric = b.comp(.volumetric) {
            let vp = b.place(volumetric, AssemblyPlacement(
                pos: Vec3(x: 0.35, y: bench, z: 0.3), scale: 1.18))
            if let dropper = b.comp(.dropper) {
                let mouth = AssemblyAnchor.mouth(.volumetric, vp)
                b.place(dropper, AssemblyPlacement(
                    pos: Vec3(x: mouth.x + 0.3, y: mouth.y - 0.35, z: mouth.z),
                    scale: 0.85, roll: 0.3, labelSide: 1))
            }
        }
        if let stand = b.comp(.stand) {
            b.place(stand, AssemblyPlacement(
                pos: Vec3(x: -2.15, y: bench, z: -0.7), scale: 1.0, labelSide: -1))
        }
        if let balance = b.comp(.balance) {
            b.place(balance, AssemblyPlacement(
                pos: Vec3(x: 2.55, y: bench, z: -0.75), scale: 0.95, labelSide: 1))
        }
        // 主容器未放置时居中
        if b.placed(b.main) == nil {
            b.place(b.main, AssemblyPlacement(
                pos: Vec3(x: 0, y: bench, z: 0.25), scale: 1.4))
        }
        b.placeReagents(scale: 0.68, spread: 2.7)
    }

    /// 收紧通用组装：主容器居中放大；滴管悬口、温度计入液、漏斗架口、
    /// 酒精灯在正下方、水浴托容器、仪表后上方、试剂两侧后排紧凑。
    private static func genericPlan(_ b: AssemblyBuilder) {
        b.plan.templateKey = "generic"
        b.plan.cameraDistance = 10.0
        let bench = AssemblyAnchor.benchY
        let vessel = b.main
        let lamp = b.comp(.lamp)
        let bath = b.comp(.waterBath)
        var vy = bench
        if let lamp, vessel.kind != .lamp,
           !lamp.name.contains("激光"), !lamp.name.contains("光源") {
            vy = bench + 0.88
        }
        if bath != nil { vy = bench + 0.45 }
        let vp = b.place(vessel, AssemblyPlacement(
            pos: Vec3(x: -0.25, y: vy, z: 0.25),
            scale: vessel.kind == .testTube ? 1.38 : 1.45, labelSide: -1))
        let mouth = AssemblyAnchor.mouth(vessel.kind, vp)
        if let lamp, vessel.kind != .lamp {
            if lamp.name.contains("激光") || lamp.name.contains("光源") {
                // 光源左侧照射主容器（丁达尔/光照分解），不垫在容器下
                b.place(lamp, AssemblyPlacement(
                    pos: Vec3(x: -2.35, y: bench, z: 0.3), scale: 1.05,
                    labelSide: -1))
            } else {
                b.place(lamp, AssemblyPlacement(
                    pos: Vec3(x: -0.25, y: bench, z: 0.25), scale: 0.92,
                    labelSide: -1))
            }
        }
        if let bath {
            b.place(bath, AssemblyPlacement(
                pos: Vec3(x: -0.25, y: bench, z: 0.25), scale: 1.3, labelSide: -1))
        }
        if let funnel = b.comp(.sepFunnel) ?? b.comp(.funnel) {
            b.place(funnel, AssemblyPlacement(
                pos: Vec3(x: mouth.x - 0.05, y: bench, z: mouth.z),
                scale: 1.0, labelSide: -1))
        }
        if let burette = b.comp(.burette) {
            b.place(burette, AssemblyPlacement(
                pos: Vec3(x: mouth.x - 0.02, y: bench, z: mouth.z),
                scale: 1.0, labelSide: -1))
        }
        if let dropper = b.comp(.dropper) {
            b.place(dropper, AssemblyPlacement(
                pos: Vec3(x: mouth.x + 0.42, y: mouth.y - 0.3, z: mouth.z + 0.15),
                scale: 0.85, roll: 0.32, labelSide: 1))
        }
        if let thermo = b.comp(.thermometer) {
            b.place(thermo, AssemblyPlacement(
                pos: Vec3(x: mouth.x - 0.38, y: mouth.y - 0.75, z: mouth.z),
                scale: 0.82, roll: 0.16, labelSide: -1))
        }
        if let meter = b.comp(.meter) {
            let mp = b.place(meter, AssemblyPlacement(
                pos: Vec3(x: 1.95, y: bench + 0.85, z: -1.55), scale: 1.02,
                yaw: -0.28, labelSide: 1))
            b.addMeterStand(mp, name: meter.name)
            if meter.name.contains("pH") {
                b.wire(from: AssemblyAnchor.meterBlack(mp),
                       to: Vec3(x: mouth.x + 0.3, y: mouth.y - 0.3, z: mouth.z),
                       red: false, fromName: "\(meter.name)探头端子",
                       toName: "\(vessel.name)液面（探头浸入）")
            }
        }
        if let power = b.comp(.power) {
            let pp = b.place(power, AssemblyPlacement(
                pos: Vec3(x: 2.1, y: bench + 0.85, z: -1.6), scale: 1.05,
                yaw: -0.28, labelSide: 1))
            b.addMeterStand(pp, name: power.name)
        }
        if let stand = b.comp(.stand) {
            b.place(stand, AssemblyPlacement(
                pos: Vec3(x: -2.0, y: bench, z: -0.75), scale: 1.0, labelSide: -1))
        }
        if let balance = b.comp(.balance) {
            b.place(balance, AssemblyPlacement(
                pos: Vec3(x: 2.5, y: bench, z: -0.6), scale: 0.95, labelSide: 1))
        }
        b.placeReagents(scale: 0.7, spread: 2.45)
    }
}
