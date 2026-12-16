import SceneKit
import UIKit

// MARK: - 自动化演出 rig（小型机械臂 / 悬浮稳定环, 无操作者肢体）
//
// Victoria 2026-12-16 指令: 去掉大手, 自动化另想办法, 逼真质感
// 重中之重。本 rig 只在确需「操作者」的动作出场
// (StepAutomationKind.roboticArm / .hoverTool / .hoverIgniter);
// 器材自演与全链自流转不出场, 容器内现象零遮挡。
//
// - 小型机械臂: 台面基座(倒角圆盘+滚花环) + 双连杆(拉丝钢/
//   石墨铸铁 PBR, 质感对齐立体周期表金属键帽) + 球铰关节 +
//   双钳口垫。体积约为旧演出主体的 1/3, 自右后侧伸入, 不挡
//   主反应器液面; 钳口闭合量由编排帧驱动(夹持渐入/释放渐开),
//   关节弹簧插值带加减速与微停顿, 像真实台面自动化设备。
// - 悬浮稳定环: 工具悬浮定位时的微型稳定环(金属环+三片小翼+
//   低亮状态珠), 只标示「悬浮就位」, 不抢戏、不发白光。
// 明说: 这是替代演出, 不冒充真人操作。局部坐标: rig 原点为
// 工具夹持/悬浮中心, 机械臂向 +X/+Z(右后)伸出画面。

final class StepAutomationRig {
    let root = SCNNode()
    private let armGroup = SCNNode()
    private let collarGroup = SCNNode()
    private var jawPads: [SCNNode] = []
    private var statusBead: SCNNode?
    private var currentClamp: Double = 0.4
    private var targetClamp: Double = 0.4
    private var basePosition = Vec3(x: 0, y: 0, z: 0)
    private(set) var mode: StepAutomationKind = .selfActing

    init(budget: StepAnimationBudget) {
        build(budget: budget)
        applyClamp()
        root.isHidden = true
    }

    // MARK: 材质（PBR 金属, 低自发光防白曝光）

    private func steel() -> SCNMaterial {
        Chem3D.clone(Chem3D.material("brushed_steel"))
    }
    private func graphite() -> SCNMaterial {
        Chem3D.clone(Chem3D.material("cast_iron"))
    }
    private func accent() -> SCNMaterial {
        // 薄荷状态珠: 自发光压到 0.25, 只作就位指示不照亮容器
        Chem3D.clone(Chem3D.colorMaterial(
            Chem3D.mintHex, roughness: 0.35, emissive: 0.25))
    }
    private func padMaterial() -> SCNMaterial {
        Chem3D.clone(Chem3D.material("rubber"))
    }

    // MARK: 建模

    private func build(budget: StepAnimationBudget) {
        let seg = budget.automationSegments
        root.addChildNode(armGroup)
        root.addChildNode(collarGroup)

        // —— 小型机械臂 ——
        // 基座: 倒角圆盘 + 滚花环 + 立柱, 落在右后侧台面方向
        let basePos = Vec3(x: 0.92, y: -0.78, z: 0.58)
        let baseDisc = NodeKit.node(
            GeoCache.cylinder(radius: 0.30, height: 0.09, radial: seg),
            graphite(), at: basePos)
        armGroup.addChildNode(baseDisc)
        let knurl = NodeKit.node(
            GeoCache.torus(ring: 0.30, pipe: 0.028,
                           ringSeg: seg, pipeSeg: 10),
            steel(), at: Vec3(x: basePos.x, y: basePos.y + 0.05,
                              z: basePos.z))
        knurl.eulerAngles = v3(.pi / 2, 0, 0)
        armGroup.addChildNode(knurl)
        let columnTop = Vec3(x: 0.88, y: -0.28, z: 0.54)
        armGroup.addChildNode(NodeKit.cylinderBetween(
            Vec3(x: basePos.x, y: basePos.y + 0.04, z: basePos.z),
            columnTop, radius: 0.085, mat: steel()))
        // 肩铰 -> 上臂 -> 肘铰 -> 前臂 -> 腕铰 -> 钳口
        let shoulder = columnTop
        let elbow = Vec3(x: 0.52, y: 0.10, z: 0.34)
        let wrist = Vec3(x: 0.14, y: 0.06, z: 0.12)
        armGroup.addChildNode(NodeKit.cylinderBetween(
            shoulder, elbow, radius: 0.068, mat: steel()))
        armGroup.addChildNode(NodeKit.cylinderBetween(
            elbow, wrist, radius: 0.052, mat: steel()))
        // 连杆加强筋(细杆平行偏移, 机械感不臃肿)
        armGroup.addChildNode(NodeKit.cylinderBetween(
            Vec3(x: shoulder.x, y: shoulder.y + 0.09, z: shoulder.z),
            Vec3(x: elbow.x, y: elbow.y + 0.09, z: elbow.z),
            radius: 0.022, mat: graphite()))
        for (pos, r) in [(shoulder, 0.105), (elbow, 0.090), (wrist, 0.072)] {
            let joint = NodeKit.node(
                GeoCache.sphere(radius: r, segments: seg),
                graphite(), at: pos)
            armGroup.addChildNode(joint)
            let ring = NodeKit.node(
                GeoCache.torus(ring: r * 1.02, pipe: 0.016,
                               ringSeg: seg, pipeSeg: 8),
                steel(), at: pos, castShadow: false)
            ring.eulerAngles = v3(0.6, 0.4, 0)
            armGroup.addChildNode(ring)
        }
        // 腕部工具法兰 + 双钳口垫(夹持点在 rig 原点附近)
        let flange = NodeKit.node(
            GeoCache.cylinder(radius: 0.085, height: 0.07, radial: seg),
            graphite(), at: Vec3(x: 0.07, y: 0.04, z: 0.06))
        flange.eulerAngles = v3(0.9, 0, 0.9)
        armGroup.addChildNode(flange)
        for side in [-1.0, 1.0] {
            let jaw = SCNNode()
            jaw.position = v3(0, 0.02, 0.15 * side)
            let armBar = NodeKit.node(
                GeoCache.box(0.20, 0.035, 0.045, chamfer: 0.012),
                steel(), at: Vec3(x: 0.06, y: 0.02, z: 0))
            jaw.addChildNode(armBar)
            let pad = NodeKit.node(
                GeoCache.box(0.16, 0.10, 0.028, chamfer: 0.010),
                padMaterial(), at: Vec3(x: -0.05, y: 0, z: -0.02 * side))
            jaw.addChildNode(pad)
            armGroup.addChildNode(jaw)
            jawPads.append(jaw)
        }
        // 状态珠(基座顶, 低亮)
        let bead = NodeKit.node(
            GeoCache.sphere(radius: 0.032, segments: 18),
            accent(), at: Vec3(x: basePos.x - 0.18, y: basePos.y + 0.09,
                               z: basePos.z + 0.10), castShadow: false)
        armGroup.addChildNode(bead)
        statusBead = bead

        // —— 悬浮稳定环 ——
        let ring = NodeKit.node(
            GeoCache.torus(ring: 0.17, pipe: 0.026,
                           ringSeg: seg, pipeSeg: 10),
            steel(), at: Vec3(x: 0, y: 0.02, z: 0))
        ring.eulerAngles = v3(.pi / 2, 0, 0)
        collarGroup.addChildNode(ring)
        let inner = NodeKit.node(
            GeoCache.torus(ring: 0.145, pipe: 0.012,
                           ringSeg: seg, pipeSeg: 8),
            graphite(), at: Vec3(x: 0, y: -0.035, z: 0),
            castShadow: false)
        inner.eulerAngles = v3(.pi / 2, 0, 0)
        collarGroup.addChildNode(inner)
        for i in 0..<3 {
            let ang = Double(i) * 2 * .pi / 3 + 0.5
            let fin = NodeKit.node(
                GeoCache.box(0.05, 0.11, 0.018, chamfer: 0.006),
                graphite(),
                at: Vec3(x: 0.21 * cos(ang), y: -0.02, z: 0.21 * sin(ang)),
                castShadow: false)
            fin.eulerAngles = v3(0, -ang, 0.35)
            collarGroup.addChildNode(fin)
        }
        let collarBead = NodeKit.node(
            GeoCache.sphere(radius: 0.026, segments: 16),
            accent(), at: Vec3(x: 0.17, y: 0.05, z: 0),
            castShadow: false)
        collarGroup.addChildNode(collarBead)
    }

    // MARK: 驱动

    /// 设定演出方式与钳口闭合量(0 张开 1 夹紧); 自演/自流转隐藏。
    func setMode(_ mode: StepAutomationKind, clamp: Double) {
        self.mode = mode
        targetClamp = min(max(clamp, 0), 1)
        root.isHidden = !mode.showsRig
        armGroup.isHidden = mode != .roboticArm
        collarGroup.isHidden = !(mode == .hoverTool
                                 || mode == .hoverIgniter)
    }
    func rememberBasePosition() { basePosition = Vec3(root.position) }

    /// 渲染循环: 钳口弹簧趋近 + 极小稳定微动(悬浮感, 幅度 4mm 级,
    /// 不晃容器不抢戏); 暂停时 dt=0 由调用方冻结。
    func update(dt: Double, time: Double) {
        let k = min(1, dt * 7.5)
        currentClamp += (targetClamp - currentClamp) * k
        applyClamp()
        let sway = mode == .roboticArm ? 0.002 : 0.004
        root.position = v3(basePosition.x + sway * sin(time * 1.9),
                           basePosition.y + sway * sin(time * 2.6 + 1),
                           basePosition.z)
        if let bead = statusBead {
            let pulse = 0.92 + 0.08 * sin(time * 3.2)
            bead.scale = v3(pulse, pulse, pulse)
        }
    }
    /// 立即落位(拖动进度跳帧与帧严格一致, 不等弹簧)
    func snapToTarget() {
        currentClamp = targetClamp
        applyClamp()
    }

    private func applyClamp() {
        // 双钳口垫随闭合量收拢, 止于工具外壁外侧防穿模
        let gap = 0.155 - 0.085 * currentClamp
        for (i, jaw) in jawPads.enumerated() {
            let side: Double = i == 0 ? -1 : 1
            jaw.position = v3(0, 0.02, gap * side)
        }
        // 稳定环随闭合量微收(悬浮工具就位锁定感)
        let s = 1.06 - 0.06 * currentClamp
        collarGroup.scale = v3(s, 1, s)
    }
}
