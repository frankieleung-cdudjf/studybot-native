import SceneKit
import UIKit

// MARK: - 步骤动画执行层（自动化演出 + 道具库 + 现象池）
//
// 引擎(StepAnimationEngine)每帧给出 StepAnimationFrame, 本层把它
// 落到场景: 器材自演/悬浮工具/小型机械臂/悬浮点火/全链自流转
// 沿关键帧位姿轨道运动(自起-抬升-倾斜-液柱-回正/悬浮吸液-移液-
// 逐滴/查灯芯-悬浮点火/自转搅拌/自振荡…), 现象用共享粒子
// 池在主反应器内生成(气泡上升破裂、沉淀沉降堆积、晶体生长、
// 变色扩散、分层、银镜、蒸汽、火花、冒烟), 液柱/液滴/读数牌/
// 标注引线同步。道具与粒子池全场景共享一份, 按画质预算分档;
// 离屏 release() 释放节点与池。相位由编排进度派生(phase 秒),
// 暂停即冻结、拖动即跳帧, 与播放器严格一致。

struct StepAnimationAnchors {
    var mainBase: Vec3        // 主反应器底座中心
    var mainMouth: Vec3       // 主反应器口
    var mainLiquidY: Double   // 主液面高度
    var mainRadius: Double
    var lampBase: Vec3?       // 酒精灯底座(无灯为 nil)
    var lampWick: Vec3?       // 灯芯位置
    var activeBase: Vec3      // 当前步演员器材位置
    var benchY: Double = -1.45
}

private enum StepPropKind: String {
    case pourTube, beaker, dropper, burette, rod, spatula, tweezers
    case match, thermometer, phPaper, platinumWire, funnel, gasTube
    case electrode, wireLead, modelBalls, spectrumCard, chartCard
    case laserPen, chromaStrip, crucibleTongs, balancePaper, none
}

final class StepAnimationChoreographer {
    let root = SCNNode()
    private let budget: StepAnimationBudget
    private let rig: StepAutomationRig
    private let actorGroup = SCNNode()     // 自动化 rig+道具同组运动
    private var contactShadow: SCNNode?    // 落点接触阴影(防悬浮漂移感)
    private var props: [StepPropKind: SCNNode] = [:]
    private var propLiquids: [StepPropKind: SCNNode] = [:]
    private var dropperBulb: SCNNode?
    private var matchFlame: SCNNode?
    private var streamNode: SCNNode?
    private var streamMaterial: SCNMaterial?
    private var droplets: [SCNNode] = []
    private var pool: [SCNNode] = []
    private var poolMaterial: SCNMaterial?
    private var layerUpper: SCNNode?
    private var layerLower: SCNNode?
    private var mirrorShell: SCNNode?
    private var beamNode: SCNNode?
    private var calloutPlate: SCNNode?
    private var calloutLeader: SCNNode?
    private var calloutText = ""
    private var readoutPlate: SCNNode?
    private var readoutText = ""
    private var lastAction: StepActionKind?

    init(budget: StepAnimationBudget = .current()) {
        self.budget = budget
        rig = StepAutomationRig(budget: budget)
        root.addChildNode(actorGroup)
        actorGroup.addChildNode(rig.root)
        buildPools()
        buildContactShadow()
    }

    /// 离屏释放: 节点/粒子池/道具全部摘除, 几何材质走全局缓存回收
    func release() {
        root.childNodes.forEach { $0.removeFromParentNode() }
        props.removeAll(); propLiquids.removeAll()
        droplets.removeAll(); pool.removeAll()
        streamNode = nil; calloutPlate = nil; readoutPlate = nil
        contactShadow = nil
    }

    /// 接触阴影: 柔和暗盘贴台面, 随演员高度缩放/淡出——器材自演
    /// 与悬浮工具的落点锚, 不用强光不加重曝光。
    private func buildContactShadow() {
        let mat = Chem3D.clone(Chem3D.colorMaterial(
            0x0B1220, roughness: 1, alpha: 0.30))
        mat.writesToDepthBuffer = false
        Chem3D.applyTransparentPolicy(mat)
        let disc = NodeKit.node(
            GeoCache.cylinder(radius: 0.55, height: 0.012, radial: 36),
            mat, at: Vec3(x: 0, y: -10, z: 0), castShadow: false)
        disc.isHidden = true
        root.addChildNode(disc)
        contactShadow = disc
    }

    // MARK: 共享池（液滴/现象粒子, 预算分档）

    private func buildPools() {
        let dropMat = Chem3D.liquidMaterial(0x7DD3FC, alpha: 0.8)
        for _ in 0..<budget.dropletPool {
            let d = NodeKit.node(
                GeoCache.sphere(radius: 0.045, segments: 18), dropMat,
                at: Vec3(x: 0, y: -10, z: 0), castShadow: false)
            d.isHidden = true
            d.renderingOrder = ChemRenderLayer.liquidSurface.rawValue
            root.addChildNode(d)
            droplets.append(d)
        }
        let mat = Chem3D.clone(Chem3D.colorMaterial(
            0xFFFFFF, roughness: 0.25, alpha: 0.75, emissive: 0.16))
        Chem3D.applyTransparentPolicy(mat)
        poolMaterial = mat
        for _ in 0..<budget.particlePool {
            let p = NodeKit.node(
                GeoCache.sphere(radius: 0.05, segments: 16), mat,
                at: Vec3(x: 0, y: -10, z: 0), castShadow: false)
            p.isHidden = true
            p.renderingOrder = ChemRenderLayer.phenomenon.rawValue
            root.addChildNode(p)
            pool.append(p)
        }
        // 液柱: 单位圆柱逐帧缩放定向(不重建几何)
        let sMat = Chem3D.liquidMaterial(0x7DD3FC, alpha: 0.75)
        streamMaterial = sMat
        let stream = NodeKit.node(
            GeoCache.cylinder(radius: 1, height: 1,
                              radial: budget.streamSegments),
            sMat, at: Vec3(x: 0, y: -10, z: 0), castShadow: false)
        stream.isHidden = true
        stream.renderingOrder = ChemRenderLayer.liquidSurface.rawValue
        root.addChildNode(stream)
        streamNode = stream
    }

    private func seed(_ i: Int, _ salt: Double) -> Double {
        let v = sin(Double(i) * 127.1 + salt * 311.7) * 43758.5453
        return v - floor(v)
    }

    // MARK: 道具库（懒建共享, 玻璃双壁回转/液体/刻度）

    private func glassMat() -> SCNMaterial {
        Chem3D.clone(Chem3D.material("glass"))
    }
    private func liquidNode(hex: UInt32, radius: Double,
                            height: Double) -> SCNNode {
        let n = NodeKit.node(
            GeoCache.cylinder(radius: radius, height: height, radial: 36),
            Chem3D.liquidMaterial(hex, alpha: 0.82),
            at: Vec3(x: 0, y: height / 2, z: 0), castShadow: false)
        n.renderingOrder = ChemRenderLayer.liquidVolume.rawValue
        return n
    }

    private func prop(_ kind: StepPropKind, colorHex: UInt32) -> SCNNode {
        if let hit = props[kind] { return hit }
        let g = SCNNode()
        let glass = glassMat()
        let steel = Chem3D.clone(Chem3D.material("brushed_steel"))
        switch kind {
        case .pourTube, .gasTube:
            // 双壁试管: 外壁->rim->内壁回转截面
            let profile: [(Double, Double)] = [
                (0.001, 0.02), (0.16, 0.02), (0.20, 0.10), (0.20, 1.05),
                (0.23, 1.08), (0.23, 1.14), (0.19, 1.14), (0.17, 1.05),
                (0.17, 0.14), (0.001, 0.10)]
            let tube = NodeKit.node(GeoCache.lathe(profile: profile, segments: 48),
                                    glass, at: Vec3(x: 0, y: 0, z: 0),
                                    castShadow: false)
            tube.renderingOrder = ChemRenderLayer.glassFront.rawValue
            g.addChildNode(tube)
            let liq = liquidNode(hex: colorHex, radius: 0.155, height: 0.62)
            liq.position = v3(0, 0.42, 0)
            g.addChildNode(liq)
            propLiquids[kind] = liq
            if kind == .gasTube {
                let cork = NodeKit.node(
                    GeoCache.cylinder(radius: 0.17, height: 0.16, radial: 32),
                    Chem3D.clone(Chem3D.material("cork")),
                    at: Vec3(x: 0, y: 1.16, z: 0))
                g.addChildNode(cork)
                let tubePath = NodeKit.node(
                    GeoCache.tube(points: [Vec3(x: 0, y: 1.2, z: 0),
                                           Vec3(x: 0.25, y: 1.45, z: 0),
                                           Vec3(x: 0.7, y: 1.45, z: 0),
                                           Vec3(x: 0.95, y: 1.1, z: 0)],
                                  radius: 0.045, radial: 20),
                    glass, at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
                g.addChildNode(tubePath)
            }
        case .beaker:
            let profile: [(Double, Double)] = [
                (0.001, 0.02), (0.34, 0.02), (0.38, 0.08), (0.38, 0.72),
                (0.41, 0.76), (0.41, 0.80), (0.36, 0.80), (0.34, 0.72),
                (0.34, 0.10), (0.001, 0.08)]
            let cup = NodeKit.node(GeoCache.lathe(profile: profile, segments: 48),
                                   glass, at: Vec3(x: 0, y: 0, z: 0),
                                   castShadow: false)
            cup.renderingOrder = ChemRenderLayer.glassFront.rawValue
            g.addChildNode(cup)
            // 烧杯嘴(倾倒导流口)
            let spout = NodeKit.node(
                GeoCache.cone(top: 0.05, bottom: 0.13, height: 0.16, radial: 24),
                glass, at: Vec3(x: -0.40, y: 0.78, z: 0), castShadow: false)
            spout.eulerAngles = v3(0, 0, 1.1)
            g.addChildNode(spout)
            let liq = liquidNode(hex: colorHex, radius: 0.325, height: 0.42)
            liq.position = v3(0, 0.30, 0)
            g.addChildNode(liq)
            propLiquids[kind] = liq
        case .dropper, .burette:
            let long = kind == .burette
            let tubeLen = long ? 1.5 : 0.85
            let tube = NodeKit.node(
                GeoCache.cylinder(radius: long ? 0.055 : 0.045,
                                  height: tubeLen, radial: 28),
                glass, at: Vec3(x: 0, y: tubeLen / 2, z: 0),
                castShadow: false)
            tube.renderingOrder = ChemRenderLayer.glassFront.rawValue
            g.addChildNode(tube)
            let tip = NodeKit.node(
                GeoCache.cone(top: 0.012, bottom: long ? 0.055 : 0.045,
                              height: 0.22, radial: 24),
                glass, at: Vec3(x: 0, y: -0.11, z: 0), castShadow: false)
            g.addChildNode(tip)
            let liq = liquidNode(hex: colorHex, radius: 0.036,
                                 height: tubeLen * 0.55)
            liq.position = v3(0, tubeLen * 0.30, 0)
            g.addChildNode(liq)
            propLiquids[kind] = liq
            if long {
                // 活塞 + 刻度环
                let piston = NodeKit.cylinderBetween(
                    Vec3(x: -0.14, y: 0.10, z: 0), Vec3(x: 0.14, y: 0.10, z: 0),
                    radius: 0.045,
                    mat: Chem3D.clone(Chem3D.material("teal_plastic")))
                g.addChildNode(piston)
                for i in 0...8 {
                    let ring = NodeKit.graduationRing(
                        radius: 0.058, y: 0.25 + Double(i) * 0.14,
                        major: i % 4 == 0,
                        mat: Chem3D.clone(Chem3D.colorMaterial(
                            0xFFFFFF, roughness: 0.4, emissive: 0.3)))
                    g.addChildNode(ring)
                }
            } else {
                let bulb = NodeKit.node(
                    GeoCache.sphere(radius: 0.13, segments: 32),
                    Chem3D.clone(Chem3D.material("rubber")),
                    at: Vec3(x: 0, y: tubeLen + 0.12, z: 0))
                bulb.scale = v3(0.85, 1.25, 0.85)
                g.addChildNode(bulb)
                dropperBulb = bulb
            }
        case .rod, .platinumWire:
            let rod = NodeKit.cylinderBetween(
                Vec3(x: 0, y: 0, z: 0), Vec3(x: 0, y: 1.25, z: 0),
                radius: kind == .rod ? 0.035 : 0.016,
                mat: kind == .rod ? glass : steel)
            g.addChildNode(rod)
            if kind == .platinumWire {
                let loop = NodeKit.node(
                    GeoCache.torus(ring: 0.09, pipe: 0.014,
                                   ringSeg: 32, pipeSeg: 8),
                    steel, at: Vec3(x: 0, y: -0.08, z: 0))
                g.addChildNode(loop)
                let handle = NodeKit.cylinderBetween(
                    Vec3(x: 0, y: 0.85, z: 0), Vec3(x: 0, y: 1.3, z: 0),
                    radius: 0.05,
                    mat: Chem3D.clone(Chem3D.material("wood")))
                g.addChildNode(handle)
            }
        case .spatula:
            let blade = NodeKit.node(
                GeoCache.box(0.16, 0.02, 0.34, chamfer: 0.008), steel,
                at: Vec3(x: 0, y: 0, z: -0.30))
            g.addChildNode(blade)
            let handle = NodeKit.cylinderBetween(
                Vec3(x: 0, y: 0, z: -0.13), Vec3(x: 0, y: 0.06, z: 0.42),
                radius: 0.032,
                mat: Chem3D.clone(Chem3D.material("wood")))
            g.addChildNode(handle)
            // 药匙上的固体粉末堆
            let pile = NodeKit.node(
                GeoCache.sphere(radius: 0.09, segments: 24),
                Chem3D.clone(Chem3D.colorMaterial(0xF8FAFC, roughness: 0.9)),
                at: Vec3(x: 0, y: 0.035, z: -0.32))
            pile.scale = v3(0.85, 0.45, 1.5)
            g.addChildNode(pile)
            propLiquids[kind] = pile
        case .tweezers, .crucibleTongs:
            let len = kind == .tweezers ? 0.85 : 1.15
            for sx in [-1.0, 1.0] {
                let arm = NodeKit.cylinderBetween(
                    Vec3(x: 0.035 * sx, y: len, z: 0),
                    Vec3(x: 0.10 * sx, y: 0, z: 0),
                    radius: 0.028, mat: steel)
                g.addChildNode(arm)
            }
            // 夹持的金属块/坩埚
            if kind == .tweezers {
                let chunk = NodeKit.node(
                    GeoCache.box(0.16, 0.13, 0.16, chamfer: 0.03),
                    Chem3D.clone(Chem3D.material("zinc")),
                    at: Vec3(x: 0, y: -0.08, z: 0))
                chunk.eulerAngles = v3(0.4, 0.6, 0.2)
                g.addChildNode(chunk)
            } else {
                let crucible = NodeKit.node(
                    GeoCache.lathe(profile: [(0.001, -0.34), (0.20, -0.34),
                                             (0.26, -0.05), (0.28, 0.02),
                                             (0.24, 0.02), (0.20, -0.28),
                                             (0.001, -0.28)], segments: 40),
                    Chem3D.clone(Chem3D.material("ceramic")),
                    at: Vec3(x: 0, y: 0, z: 0))
                g.addChildNode(crucible)
            }
        case .match:
            let stick = NodeKit.cylinderBetween(
                Vec3(x: 0, y: 0, z: 0), Vec3(x: 0, y: 0.62, z: 0),
                radius: 0.026,
                mat: Chem3D.clone(Chem3D.material("wood")))
            g.addChildNode(stick)
            let head = NodeKit.node(
                GeoCache.sphere(radius: 0.055, segments: 20),
                Chem3D.clone(Chem3D.colorMaterial(0x991B1B, roughness: 0.7)),
                at: Vec3(x: 0, y: 0.66, z: 0))
            head.scale = v3(0.85, 1.3, 0.85)
            g.addChildNode(head)
            // 火柴火焰: 焰芯回转体 + 加色辉光球
            let flameMat = Chem3D.clone(Chem3D.colorMaterial(
                0xF97316, roughness: 1, alpha: 0.55, emissive: 1.8))
            flameMat.blendMode = .add
            flameMat.writesToDepthBuffer = false
            let flame = NodeKit.node(
                GeoCache.lathe(profile: [(0.001, 0), (0.09, 0.03),
                                         (0.11, 0.16), (0.05, 0.34),
                                         (0.001, 0.46)], segments: 28),
                flameMat, at: Vec3(x: 0, y: 0.68, z: 0), castShadow: false)
            flame.renderingOrder = ChemRenderLayer.phenomenon.rawValue
            flame.isHidden = true
            g.addChildNode(flame)
            matchFlame = flame
        case .thermometer:
            let tube = NodeKit.node(
                GeoCache.cylinder(radius: 0.045, height: 1.35, radial: 24),
                glass, at: Vec3(x: 0, y: 0.675, z: 0), castShadow: false)
            g.addChildNode(tube)
            let bulb = NodeKit.node(
                GeoCache.sphere(radius: 0.085, segments: 24),
                Chem3D.clone(Chem3D.material("mercury_red")),
                at: Vec3(x: 0, y: 0.02, z: 0))
            g.addChildNode(bulb)
            let column = NodeKit.node(
                GeoCache.cylinder(radius: 0.018, height: 1, radial: 12),
                Chem3D.clone(Chem3D.material("mercury_red")),
                at: Vec3(x: 0, y: 0.4, z: 0), castShadow: false)
            g.addChildNode(column)
            propLiquids[kind] = column
            for i in 0...10 {
                g.addChildNode(NodeKit.graduationRing(
                    radius: 0.048, y: 0.18 + Double(i) * 0.11,
                    major: i % 5 == 0,
                    mat: Chem3D.clone(Chem3D.colorMaterial(
                        0xFFFFFF, roughness: 0.4, emissive: 0.3))))
            }
        case .phPaper:
            let strip = NodeKit.node(
                GeoCache.box(0.16, 0.85, 0.012, chamfer: 0.004),
                Chem3D.clone(Chem3D.material("paper_label")),
                at: Vec3(x: 0, y: 0.42, z: 0))
            g.addChildNode(strip)
            let patch = NodeKit.node(
                GeoCache.box(0.15, 0.30, 0.016, chamfer: 0.004),
                Chem3D.clone(Chem3D.colorMaterial(0xFDE68A, roughness: 0.85)),
                at: Vec3(x: 0, y: 0.16, z: 0), castShadow: false)
            g.addChildNode(patch)
            propLiquids[kind] = patch
            // 比色卡: 渐变色带牌
            let cardTex = LabelKit.texture("ph-card", size: CGSize(width: 320, height: 90)) { ctx, size in
                let colors = [0xDC2626, 0xF97316, 0xFACC15, 0x22C55E,
                              0x14B8A6, 0x2563EB, 0x7C3AED].map {
                    uiColor(UInt32($0)).cgColor
                } as CFArray
                if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                         colors: colors, locations: nil) {
                    ctx.drawLinearGradient(
                        grad, start: .zero,
                        end: CGPoint(x: size.width, y: 0), options: [])
                }
            }
            let cardMat = SCNMaterial()
            cardMat.lightingModel = .physicallyBased
            cardMat.diffuse.contents = cardTex
            cardMat.roughness.contents = 0.7
            let card = NodeKit.node(GeoCache.plane(0.95, 0.27), cardMat,
                                    at: Vec3(x: 0.62, y: 0.18, z: 0.05),
                                    castShadow: false)
            g.addChildNode(card)
        case .funnel:
            let cone = NodeKit.node(
                GeoCache.lathe(profile: [(0.05, 0), (0.05, 0.42),
                                         (0.42, 0.92), (0.45, 0.96),
                                         (0.40, 0.92), (0.08, 0.46),
                                         (0.035, 0.42), (0.035, 0.02)],
                               segments: 48),
                glass, at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
            cone.renderingOrder = ChemRenderLayer.glassFront.rawValue
            g.addChildNode(cone)
            // 滤纸(锥面, 湿润后半透)
            let paper = NodeKit.node(
                GeoCache.cone(top: 0.40, bottom: 0.05, height: 0.46, radial: 40),
                Chem3D.clone(Chem3D.colorMaterial(
                    0xF8FAFC, roughness: 0.92, alpha: 0.92)),
                at: Vec3(x: 0, y: 0.68, z: 0), castShadow: false)
            g.addChildNode(paper)
            let residue = NodeKit.node(
                GeoCache.sphere(radius: 0.20, segments: 28),
                Chem3D.clone(Chem3D.colorMaterial(0xA8A29E, roughness: 0.95)),
                at: Vec3(x: 0, y: 0.62, z: 0))
            residue.scale = v3(1.1, 0.32, 1.1)
            g.addChildNode(residue)
            propLiquids[kind] = residue
        case .electrode:
            for (i, hex) in [0x334155, 0xB45309].enumerated() {
                let plate = NodeKit.node(
                    GeoCache.box(0.30, 1.05, 0.05, chamfer: 0.015),
                    Chem3D.clone(Chem3D.colorMaterial(
                        UInt32(hex), roughness: 0.42, metalness: 0.65)),
                    at: Vec3(x: i == 0 ? -0.42 : 0.42, y: 0.52, z: 0))
                g.addChildNode(plate)
            }
        case .wireLead:
            let wire = NodeKit.node(
                GeoCache.tube(points: [Vec3(x: -0.55, y: 0, z: 0),
                                       Vec3(x: -0.2, y: 0.42, z: 0.1),
                                       Vec3(x: 0.25, y: 0.42, z: 0.1),
                                       Vec3(x: 0.55, y: 0, z: 0)],
                              radius: 0.032, radial: 16),
                Chem3D.clone(Chem3D.colorMaterial(0xB91C1C, roughness: 0.55)),
                at: Vec3(x: 0, y: 0, z: 0))
            g.addChildNode(wire)
            for sx in [-0.55, 0.55] {
                let clip = NodeKit.node(
                    GeoCache.box(0.09, 0.22, 0.05, chamfer: 0.012), steel,
                    at: Vec3(x: sx, y: -0.08, z: 0))
                g.addChildNode(clip)
            }
        case .modelBalls:
            let atoms: [(Vec3, UInt32, Double)] = [
                (Vec3(x: 0, y: 0.35, z: 0), 0x334155, 0.20),
                (Vec3(x: -0.42, y: 0.05, z: 0.18), 0xF8FAFC, 0.13),
                (Vec3(x: 0.42, y: 0.05, z: 0.18), 0xF8FAFC, 0.13),
                (Vec3(x: -0.20, y: 0.02, z: -0.38), 0xF8FAFC, 0.13),
                (Vec3(x: 0.20, y: 0.72, z: -0.30), 0xDC2626, 0.16),
            ]
            for (pos, hex, r) in atoms {
                g.addChildNode(NodeKit.node(
                    GeoCache.sphere(radius: r, segments: 36),
                    Chem3D.clone(Chem3D.colorMaterial(
                        hex, roughness: 0.32, emissive: 0.12)),
                    at: pos))
                if pos.x != 0 || pos.y != 0.35 {
                    g.addChildNode(NodeKit.cylinderBetween(
                        Vec3(x: 0, y: 0.35, z: 0), pos, radius: 0.045,
                        mat: steel))
                }
            }
        case .spectrumCard, .chartCard:
            let isSpectrum = kind == .spectrumCard
            let tex = LabelKit.texture(
                isSpectrum ? "spectrum-card" : "chart-card",
                size: CGSize(width: 512, height: 320)) { ctx, size in
                uiColor(0x0B2530).setFill()
                ctx.fill(CGRect(origin: .zero, size: size))
                ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.35).cgColor)
                ctx.setLineWidth(2)
                ctx.move(to: CGPoint(x: 46, y: 20))
                ctx.addLine(to: CGPoint(x: 46, y: size.height - 42))
                ctx.addLine(to: CGPoint(x: size.width - 24, y: size.height - 42))
                ctx.strokePath()
                ctx.setStrokeColor(uiColor(Chem3D.mintHex).cgColor)
                ctx.setLineWidth(4)
                ctx.setLineCap(.round)
                ctx.move(to: CGPoint(x: 46, y: size.height - 42))
                if isSpectrum {
                    let peaks: [(CGFloat, CGFloat)] = [
                        (110, 190), (185, 90), (255, 150), (340, 60), (430, 170)]
                    var x: CGFloat = 46
                    for (px, py) in peaks {
                        ctx.addLine(to: CGPoint(x: px - 16, y: size.height - 42))
                        ctx.addLine(to: CGPoint(x: px, y: py))
                        ctx.addLine(to: CGPoint(x: px + 16, y: size.height - 42))
                        x = px + 16
                    }
                    ctx.addLine(to: CGPoint(x: size.width - 24,
                                            y: size.height - 42))
                    _ = x
                } else {
                    for i in 0...24 {
                        let t = CGFloat(i) / 24
                        let y = size.height - 42
                            - 210 / (1 + CGFloat(exp(-(Double(t) - 0.52) * 11)))
                        ctx.addLine(to: CGPoint(
                            x: 46 + t * (size.width - 70), y: y))
                    }
                }
                ctx.strokePath()
            }
            let mat = SCNMaterial()
            mat.lightingModel = .physicallyBased
            mat.diffuse.contents = tex
            mat.emission.contents = tex
            mat.emission.intensity = 0.5
            mat.roughness.contents = 0.6
            let card = NodeKit.node(GeoCache.plane(1.45, 0.91), mat,
                                    at: Vec3(x: 0, y: 0.45, z: 0),
                                    castShadow: false)
            g.addChildNode(card)
            let frame = NodeKit.node(
                GeoCache.box(1.52, 0.98, 0.035, chamfer: 0.015),
                Chem3D.clone(Chem3D.material("cast_iron")),
                at: Vec3(x: 0, y: 0.45, z: -0.03))
            g.addChildNode(frame)
        case .laserPen:
            let body = NodeKit.cylinderBetween(
                Vec3(x: 0, y: 0, z: 0), Vec3(x: 0, y: 0.72, z: 0),
                radius: 0.065,
                mat: Chem3D.clone(Chem3D.material("cast_iron")))
            g.addChildNode(body)
            let tip = NodeKit.node(
                GeoCache.sphere(radius: 0.035, segments: 16),
                Chem3D.clone(Chem3D.colorMaterial(
                    0xEF4444, roughness: 0.3, emissive: 1.6)),
                at: Vec3(x: 0, y: -0.03, z: 0), castShadow: false)
            g.addChildNode(tip)
        case .chromaStrip:
            let jar = NodeKit.node(
                GeoCache.lathe(profile: [(0.001, 0.02), (0.34, 0.02),
                                         (0.38, 0.08), (0.38, 1.0),
                                         (0.41, 1.04), (0.36, 1.04),
                                         (0.34, 0.96), (0.34, 0.10),
                                         (0.001, 0.08)], segments: 44),
                glass, at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
            jar.renderingOrder = ChemRenderLayer.glassFront.rawValue
            g.addChildNode(jar)
            let strip = NodeKit.node(
                GeoCache.box(0.30, 0.95, 0.012, chamfer: 0.004),
                Chem3D.clone(Chem3D.material("paper_label")),
                at: Vec3(x: 0, y: 0.55, z: 0))
            g.addChildNode(strip)
            // 色素带: 黄绿/蓝绿/黄/橙黄四带
            for (i, hex) in [0x84CC16, 0x14B8A6, 0xFACC15, 0xF97316]
                .enumerated() {
                let band = NodeKit.node(
                    GeoCache.box(0.28, 0.07, 0.016, chamfer: 0.004),
                    Chem3D.clone(Chem3D.colorMaterial(
                        UInt32(hex), roughness: 0.8, emissive: 0.25)),
                    at: Vec3(x: 0, y: 0.30 + Double(i) * 0.17, z: 0),
                    castShadow: false)
                band.name = "chroma-band-\(i)"
                g.addChildNode(band)
            }
            let solvent = liquidNode(hex: 0xBAE6FD, radius: 0.325, height: 0.16)
            solvent.position = v3(0, 0.16, 0)
            g.addChildNode(solvent)
            propLiquids[kind] = solvent
        case .balancePaper:
            let paper = NodeKit.node(
                GeoCache.box(0.85, 0.015, 0.85, chamfer: 0.006),
                Chem3D.clone(Chem3D.material("paper_label")),
                at: Vec3(x: 0, y: 0, z: 0))
            g.addChildNode(paper)
            let pile = NodeKit.node(
                GeoCache.sphere(radius: 0.20, segments: 28),
                Chem3D.clone(Chem3D.colorMaterial(0xF8FAFC, roughness: 0.95)),
                at: Vec3(x: 0, y: 0.05, z: 0))
            pile.scale = v3(1.2, 0.42, 1.2)
            g.addChildNode(pile)
            propLiquids[kind] = pile
        case .none:
            break
        }
        g.isHidden = true
        actorGroup.addChildNode(g)
        props[kind] = g
        return g
    }

    // MARK: 动作 -> 道具映射(自动化方式见 StepActionKind.automation)

    private func propKind(for action: StepActionKind) -> StepPropKind {
        switch action {
        case .pourTube, .precipitateForm, .precipitateDissolve,
             .colorObserve, .observeCompare, .shake:
            return .pourTube
        case .pourBeaker, .capInvertShake, .washRinse, .crystallizeCool:
            return .beaker
        case .dropperAdd, .pipetteTransfer: return .dropper
        case .buretteTitrate: return .burette
        case .stir, .evaporate, .grind: return .rod
        case .weigh, .addSolid: return .spatula
        case .cutMetal, .insertElectrode: return .tweezers
        case .dryCool: return .crucibleTongs
        case .igniteLamp, .igniteTest, .burnCombust: return .match
        case .thermometerRead, .waterBath: return .thermometer
        case .phPaper, .phMeter: return .phPaper
        case .flameColor: return .platinumWire
        case .filter, .separateLayers, .extractionShake: return .funnel
        case .gasGenerate, .gasWashDry, .gasCollect, .tailGasAbsorb,
             .assembleCheck, .distill:
            return .gasTube
        case .electrolysis: return .electrode
        case .galvanicConnect, .connectWire: return .wireLead
        case .buildModel: return .modelBalls
        case .spectrumRead: return .spectrumCard
        case .calcPlot: return .chartCard
        case .lightBeam: return .laserPen
        case .chromatography: return .chromaStrip
        case .measureVolume: return .beaker
        case .heatLamp: return .none   // 酒精灯自燃加热, 无点火道具
        }
    }

    // MARK: 位姿轨道（碰撞回避: 入场走高位通道, 倾倒以瓶口为枢轴）

    private struct Actuation {
        var groupPose: StepPose
        var rigLocal: Vec3
        var rigEuler: Vec3
        var tilt: Double = 0   // 容器倾角(液面反倾用)
        var streamFrom: Vec3?
        var streamTo: Vec3?
        var dripFrom: Vec3?
        var dripTo: Vec3?
        var readout: String?
    }

    private func actuation(action: StepActionKind, t: Double,
                           anchors a: StepAnimationAnchors,
                           params: StepAnimationParameters,
                           phase: Double) -> Actuation {
        let mouth = a.mainMouth
        let front = 0.85   // 演员器材在装置前方通道, 不穿仪器不遮液面
        // 入场带微停顿: 快到位(16%)->短暂停稳->落位, 像真实
        // 自动化设备加减速, 不是匀速滑入更不是瞬移
        let enter = StepTrack(keys: [
            (0, 0, .linear), (0.16, 0.93, .easeOut),
            (0.20, 0.965, .linear), (0.26, 1, .spring),
            (1, 1, .linear)]).sample(t)
        let exit = StepEasing.easeInOut.value(
            min(max((t - 0.90) / 0.10, 0), 1))
        let lift = sin(min(max(t, 0), 1) * .pi)
        func pose(_ pos: Vec3, euler: Vec3 = Vec3(x: 0, y: 0, z: 0),
                  scale: Double = 1) -> StepPose {
            // 入场: 自右前高位滑入; 退场: 向右前撤离(连续现象留在装置内)
            let inPos = Vec3(x: pos.x + (1 - enter) * 2.6,
                             y: pos.y + (1 - enter) * 0.9,
                             z: pos.z + (1 - enter) * 0.8)
            let outPos = Vec3(x: inPos.x + exit * 2.4,
                              y: inPos.y + exit * 0.7,
                              z: inPos.z + exit * 0.7)
            return StepPose(position: outPos, euler: euler, scale: scale,
                            opacity: 1 - exit * 0.85)
        }
        switch action {
        case .pourTube, .precipitateForm, .precipitateDissolve,
             .colorObserve, .observeCompare, .shake, .pourBeaker,
             .washRinse, .measureVolume, .crystallizeCool:
            // 试管/烧杯自起: 抬升 -> 口对主器口上方 -> 倾斜成股 -> 回正
            let isBeaker = [.pourBeaker, .washRinse, .measureVolume,
                            .crystallizeCool].contains(action)
            let observeOnly = action == .observeCompare
                || action == .colorObserve || action == .crystallizeCool
            let tiltMax = observeOnly ? 0.35 : (isBeaker ? 1.55 : 1.85)
            let tilt = tiltMax * StepTrack(keys: [
                (0, 0, .linear), (0.30, 0.06, .easeInOut),
                (0.48, 1, .bezier), (0.78, 1, .linear),
                (0.92, 0, .easeInOut), (1, 0, .linear)]).sample(t)
            let shakeWiggle = action == .shake
                ? 0.16 * sin(phase * 14) * lift : 0
            let base = Vec3(x: mouth.x + 0.95, y: mouth.y - 0.55 + lift * 0.35,
                            z: mouth.z + front * 0.55)
            let p = pose(base, euler: Vec3(x: shakeWiggle, y: 0, z: tilt))
            // 瓶口世界位置(绕组原点 z 旋): 液柱自口唇落入主器口
            let lipLocal = Vec3(x: isBeaker ? -0.40 : -0.10,
                                y: isBeaker ? 0.80 : 1.14, z: 0)
            let lip = Vec3(
                x: p.position.x + lipLocal.x * cos(tilt)
                    - lipLocal.y * sin(tilt),
                y: p.position.y + lipLocal.x * sin(tilt)
                    + lipLocal.y * cos(tilt),
                z: p.position.z)
            let pouring = tilt > tiltMax * 0.55 && !observeOnly
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.34, y: 0.28, z: 0.42),
                rigEuler: Vec3(x: 0.25, y: -0.35, z: 0.15),
                tilt: tilt,
                streamFrom: pouring ? lip : nil,
                streamTo: pouring
                    ? Vec3(x: mouth.x, y: a.mainLiquidY + 0.05, z: mouth.z)
                    : nil,
                dripFrom: nil, dripTo: nil,
                readout: action == .measureVolume
                    ? String(format: "%.1f mL", 18 + 32 * t) : nil)
        case .dropperAdd, .pipetteTransfer, .buretteTitrate:
            // 滴管悬浮: 吸液(胶头自挤压) -> 移至口上方 -> 逐滴下落
            let hover = Vec3(x: mouth.x + 0.12, y: mouth.y + 0.55,
                             z: mouth.z + front * 0.35)
            let sway = 0.05 * sin(phase * 2.2)
            let p = pose(Vec3(x: hover.x + sway, y: hover.y, z: hover.z),
                         euler: Vec3(x: 0.10, y: 0, z: 0.06 * sin(phase * 1.8)))
            let tip = Vec3(x: p.position.x, y: p.position.y - 0.24,
                           z: p.position.z)
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.30, y: action == .buretteTitrate ? 0.30 : 0.95,
                                z: 0.40),
                rigEuler: Vec3(x: 0.35, y: -0.4, z: 0.1),
                streamFrom: nil, streamTo: nil,
                dripFrom: tip,
                dripTo: Vec3(x: mouth.x, y: a.mainLiquidY + 0.04, z: mouth.z),
                readout: action == .buretteTitrate
                    ? String(format: "滴定 %.1f mL", 4 + 16 * t) : nil)
        case .heatLamp:
            // 酒精灯自燃加热: 无点火道具, 火焰在灯芯处由火焰门
            // 驱动; 演员组停在灯侧上方供标注锚点, 不遮容器
            let target = a.lampWick ?? mouth
            let p = pose(Vec3(x: target.x + 0.55, y: target.y + 0.35,
                              z: target.z + front * 0.6),
                         euler: Vec3(x: 0, y: 0, z: 0))
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.3, y: 0.2, z: 0.4),
                rigEuler: Vec3(x: 0.3, y: -0.3, z: 0.1),
                streamFrom: nil, streamTo: nil, dripFrom: nil,
                dripTo: nil,
                readout: "外焰加热 · 熄灯用灯帽盖灭")
        case .igniteLamp, .igniteTest, .burnCombust:
            // 悬浮点火规范顺序: 先悬停查灯芯/酒精量 -> 悬浮火柴
            // 侧方划擦 -> 火焰生成 -> 凑近灯芯/瓶口 -> 点燃撤离
            let target = a.lampWick ?? Vec3(x: mouth.x, y: mouth.y + 0.25,
                                            z: mouth.z)
            let strike = StepTrack(keys: [
                (0, 0, .linear), (0.30, 1, .easeIn),
                (0.42, 0.55, .easeOut), (1, 0.55, .linear)]).sample(t)
            let approach = StepEasing.easeInOut.value(
                min(max((t - 0.42) / 0.25, 0), 1))
            let pos = Vec3(
                x: target.x + 0.85 - approach * 0.62 + strike * 0.18,
                y: target.y - 0.55 + approach * 0.30,
                z: target.z + front * 0.75 - approach * 0.35)
            let p = pose(pos, euler: Vec3(x: 0.5, y: 0, z: 0.85))
            let readout: String?
            if action == .igniteLamp {
                readout = t < 0.30 ? "查灯芯 · 酒精量 ¼～⅔"
                    : (t < 0.55 ? "悬浮火柴划燃" : "凑近灯芯点燃")
            } else {
                readout = nil
            }
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.26, y: 0.10, z: 0.38),
                rigEuler: Vec3(x: 0.4, y: -0.3, z: 0.2),
                streamFrom: nil, streamTo: nil, dripFrom: nil, dripTo: nil,
                readout: readout)
        case .flameColor:
            // 铂丝蘸液后入外焰: 在灯焰上方小幅画圈, 焰色由场景火焰呈现
            let target = a.lampWick ?? mouth
            let circle = 0.14 * lift
            let pos = Vec3(x: target.x + circle * cos(phase * 3),
                           y: target.y + 0.55 + circle * sin(phase * 3),
                           z: target.z + front * 0.45)
            let p = pose(pos, euler: Vec3(x: 0.9, y: 0, z: 0.5))
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.30, y: 0.55, z: 0.40),
                rigEuler: Vec3(x: 0.4, y: -0.35, z: 0.1),
                streamFrom: nil, streamTo: nil, dripFrom: nil, dripTo: nil,
                readout: nil)
        case .stir, .evaporate, .grind:
            // 玻璃棒自转入液圆周搅拌不碰壁; 蒸发/研磨同轨幅度不同
            let r = min(a.mainRadius * 0.45, 0.34)
            let ang = phase * (action == .grind ? 5.5 : 3.6)
            let pos = Vec3(x: mouth.x + r * cos(ang),
                           y: a.mainLiquidY - 0.15,
                           z: mouth.z + r * sin(ang) * 0.7 + front * 0.18)
            let p = pose(pos, euler: Vec3(x: 0.32 * sin(ang), y: 0,
                                          z: 0.32 * cos(ang)))
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.28, y: 0.95, z: 0.42),
                rigEuler: Vec3(x: 0.45, y: -0.4, z: 0.15),
                streamFrom: nil, streamTo: nil, dripFrom: nil, dripTo: nil,
                readout: nil)
        case .capInvertShake:
            let pos = Vec3(x: mouth.x + 0.4, y: mouth.y + 0.15,
                           z: mouth.z + front * 0.7)
            let flip = StepTrack(keys: [
                (0, 0, .linear), (0.3, 2.9, .easeInOut),
                (0.55, 3.14, .spring), (0.8, 0.2, .easeInOut),
                (1, 0, .linear)]).sample(t)
            let p = pose(pos, euler: Vec3(x: flip, y: 0,
                                          z: 0.12 * sin(phase * 10) * lift))
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.42, y: 0.75, z: 0.45),
                rigEuler: Vec3(x: 0.3, y: -0.35, z: 0.1),
                streamFrom: nil, streamTo: nil, dripFrom: nil, dripTo: nil,
                readout: nil)
        case .filter, .separateLayers, .extractionShake:
            // 漏斗悬浮定位于接收器口, 滤液自流逐滴落下; 分液/萃取自摇
            let wiggle = action == .filter ? 0 : 0.22 * sin(phase * 9) * lift
            let pos = Vec3(x: mouth.x, y: mouth.y + 0.30,
                           z: mouth.z + front * 0.30)
            let p = pose(pos, euler: Vec3(x: wiggle, y: 0, z: wiggle * 0.6))
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.48, y: 0.72, z: 0.42),
                rigEuler: Vec3(x: 0.3, y: -0.4, z: 0.1),
                streamFrom: nil, streamTo: nil,
                dripFrom: Vec3(x: p.position.x, y: p.position.y - 0.05,
                               z: p.position.z),
                dripTo: Vec3(x: mouth.x, y: a.mainLiquidY + 0.04, z: mouth.z),
                readout: nil)
        case .distill, .gasGenerate, .gasWashDry, .gasCollect,
             .tailGasAbsorb, .assembleCheck:
            // 气体链全链自流转: 气流由现象池沿链呈现, 无操作者遮挡;
            // 蒸馏另在接收端逐滴馏分
            let pos = Vec3(x: a.activeBase.x + 0.55,
                           y: a.activeBase.y + 1.15,
                           z: a.activeBase.z + front * 0.65)
            let press = 0.06 * sin(min(t * 3, 1) * .pi)
            let p = pose(Vec3(x: pos.x, y: pos.y - press, z: pos.z),
                         euler: Vec3(x: 0.15, y: -0.2, z: 0.35))
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.30, y: 0.45, z: 0.42),
                rigEuler: Vec3(x: 0.35, y: -0.35, z: 0.15),
                streamFrom: nil, streamTo: nil,
                dripFrom: action == .distill
                    ? Vec3(x: mouth.x, y: mouth.y + 0.55, z: mouth.z) : nil,
                dripTo: action == .distill
                    ? Vec3(x: mouth.x, y: a.mainLiquidY + 0.04, z: mouth.z)
                    : nil,
                readout: action == .distill
                    ? String(format: "馏分 %.0f ℃",
                             78 + 22 * params.concentration) : nil)
        case .electrolysis, .galvanicConnect, .connectWire:
            // 合闸/接线: 小型机械臂拨开关/接端子后撤离, 两极现象持续
            let pos = Vec3(x: a.activeBase.x + 0.9,
                           y: a.activeBase.y + 1.35,
                           z: a.activeBase.z + front * 0.8)
            let flick = StepTrack(keys: [
                (0, 0, .linear), (0.35, 0, .linear),
                (0.48, 1, .spring), (1, 1, .linear)]).sample(t)
            let p = pose(Vec3(x: pos.x, y: pos.y - flick * 0.16, z: pos.z),
                         euler: Vec3(x: 0.2, y: -0.3, z: 0.1))
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.34, y: 0.30, z: 0.44),
                rigEuler: Vec3(x: 0.4, y: -0.35, z: 0.1),
                streamFrom: nil, streamTo: nil, dripFrom: nil, dripTo: nil,
                readout: String(format: "%.1f V · %.2f A",
                                params.voltage,
                                params.voltage * params.depositFactor * 0.22))
        case .insertElectrode, .cutMetal:
            // 机械臂镊子夹金属片斜插入液面下, 释放后撤离
            let pos = Vec3(x: mouth.x + 0.25, y: mouth.y + 0.45 - lift * 0.1,
                           z: mouth.z + front * 0.45)
            let dip = StepTrack(keys: [
                (0, 0.35, .linear), (0.45, 0, .easeInOut),
                (0.8, 0, .linear), (1, 0.3, .easeOut)]).sample(t)
            let p = pose(Vec3(x: pos.x, y: pos.y + dip, z: pos.z),
                         euler: Vec3(x: 0.25, y: 0, z: 0.30))
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.28, y: 0.72, z: 0.40),
                rigEuler: Vec3(x: 0.4, y: -0.35, z: 0.15),
                streamFrom: nil, streamTo: nil, dripFrom: nil, dripTo: nil,
                readout: nil)
        case .weigh, .addSolid:
            // 悬浮药匙取样 -> 移至器口/称量纸 -> 轻抖落料
            let target = action == .weigh
                ? Vec3(x: a.activeBase.x, y: a.benchY + 0.85,
                       z: a.activeBase.z + front * 0.5)
                : Vec3(x: mouth.x + 0.15, y: mouth.y + 0.42,
                       z: mouth.z + front * 0.4)
            let jitter = t > 0.5 && t < 0.8 ? 0.05 * sin(phase * 26) : 0
            let p = pose(Vec3(x: target.x, y: target.y + jitter, z: target.z),
                         euler: Vec3(x: 0.55, y: 0, z: -0.35))
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.22, y: 0.18, z: 0.48),
                rigEuler: Vec3(x: 0.5, y: -0.3, z: 0.1),
                streamFrom: nil, streamTo: nil, dripFrom: nil, dripTo: nil,
                readout: action == .weigh
                    ? String(format: "%.2f g",
                             5.85 * min((t * 20).rounded() / 20 * 1.6, 1))
                    : nil)
        case .thermometerRead, .waterBath, .phPaper, .phMeter:
            // 温度计球部浸液不触壁 / 试纸点样后凑近比色卡
            let isPaper = action == .phPaper || action == .phMeter
            let pos = Vec3(x: mouth.x + 0.30,
                           y: a.mainLiquidY + 0.12,
                           z: mouth.z + front * 0.42)
            let p = pose(pos, euler: Vec3(x: 0.30, y: 0, z: 0.22))
            let readout: String
            if isPaper {
                let ph = 1 + 12 * params.concentration
                readout = String(format: "pH %.1f", ph)
            } else {
                let temp = 20 + (params.thermometerTarget - 20)
                    * StepEasing.easeOut.value(min(t * 1.5, 1))
                readout = String(format: "%.0f ℃", temp)
            }
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.30, y: 0.85, z: 0.42),
                rigEuler: Vec3(x: 0.42, y: -0.38, z: 0.12),
                streamFrom: nil, streamTo: nil, dripFrom: nil, dripTo: nil,
                readout: readout)
        case .lightBeam:
            // 激光笔横照主器, 光束穿液显丁达尔通路
            let pos = Vec3(x: a.mainBase.x - a.mainRadius - 1.15,
                           y: a.mainLiquidY + 0.18,
                           z: a.mainBase.z + front * 0.35)
            let p = pose(pos, euler: Vec3(x: 0, y: 0, z: 1.45))
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.30, y: 0.42, z: 0.42),
                rigEuler: Vec3(x: 0.35, y: -0.35, z: 0.1),
                streamFrom: nil, streamTo: nil, dripFrom: nil, dripTo: nil,
                readout: nil)
        case .chromatography:
            let pos = Vec3(x: mouth.x + 0.2, y: a.benchY + 0.05,
                           z: mouth.z + front * 0.75)
            let p = pose(pos, euler: Vec3(x: 0, y: -0.25, z: 0))
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.55, y: 0.85, z: 0.45),
                rigEuler: Vec3(x: 0.4, y: -0.35, z: 0.1),
                streamFrom: nil, streamTo: nil, dripFrom: nil, dripTo: nil,
                readout: nil)
        case .buildModel, .spectrumRead, .calcPlot:
            // 模型/谱图/图表立于台面自演, 悬浮指示沿峰/曲线点读, 模型缓转
            let pos = Vec3(x: mouth.x + 0.35, y: a.benchY + 0.10,
                           z: mouth.z + front * 0.85)
            let spin = action == .buildModel ? phase * 0.55 : -0.18
            let p = pose(pos, euler: Vec3(x: 0, y: spin, z: 0))
            let readout: String?
            switch action {
            case .spectrumRead:
                readout = String(format: "δ %.0f ppm", 1.2 + 8.4 * t)
            case .calcPlot:
                readout = String(format: "进度 %.0f%%", t * 100)
            default:
                readout = nil
            }
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.75, y: 0.55, z: 0.50),
                rigEuler: Vec3(x: 0.45, y: -0.4, z: 0.1),
                streamFrom: nil, streamTo: nil, dripFrom: nil, dripTo: nil,
                readout: readout)
        case .dryCool:
            let pos = Vec3(x: a.activeBase.x + 0.5,
                           y: a.benchY + 1.05,
                           z: a.activeBase.z + front * 0.6)
            let p = pose(pos, euler: Vec3(x: 0.15, y: 0, z: 0.2))
            return Actuation(
                groupPose: p,
                rigLocal: Vec3(x: 0.30, y: 0.95, z: 0.42),
                rigEuler: Vec3(x: 0.4, y: -0.35, z: 0.12),
                streamFrom: nil, streamTo: nil, dripFrom: nil, dripTo: nil,
                readout: nil)
        }
    }

    // MARK: 每帧应用（控制器 tick 调用）

    func apply(frame: StepAnimationFrame, step: StepChoreographyStep,
               anchors: StepAnimationAnchors,
               params: StepAnimationParameters,
               colorStart: UInt32, colorEnd: UInt32,
               phase: Double, time: Double, dt: Double,
               showLabels: Bool) {
        let action = frame.subAction
        let t = frame.subProgress
        let kind = propKind(for: action)
        let colorHex = lerpHex(colorStart, colorEnd, frame.colorT)
        // 道具切换: 只显当前道具, 其余隐藏(共享库不重建)
        for (k, node) in props { node.isHidden = k != kind }
        let propNode = prop(kind, colorHex: colorHex)
        propNode.isHidden = false
        if let liq = propLiquids[kind],
           [.pourTube, .beaker, .dropper, .burette].contains(kind) {
            // 源容器液面随转移下降; 滴管吸液段先升后降
            let fill = action == .dropperAdd && t < 0.3
                ? 0.35 + 0.65 * (t / 0.3)
                : max(1 - frame.liquidTransfer * 0.85, 0.12)
            liq.scale = v3(1, fill, 1)
            if let mat = liq.geometry?.materials.first {
                mat.diffuse.contents = uiColor(colorHex)
                mat.emission.contents = uiColor(colorHex)
            }
        }
        // 胶头挤压: 吸液捏扁, 滴加逐滴微捏
        if let bulb = dropperBulb, kind == .dropper {
            let squeeze = t < 0.3
                ? sin(t / 0.3 * .pi) * 0.45
                : 0.18 * max(sin(phase * 6), 0)
            bulb.scale = v3(0.85 * (1 + squeeze * 0.5),
                             1.25 * (1 - squeeze), 0.85 * (1 + squeeze * 0.5))
        }
        // 火柴火焰: 划擦后(42%)生成摇曳, 点燃目标后渐熄
        if let flame = matchFlame {
            let on = [.igniteLamp, .igniteTest, .burnCombust]
                .contains(action) && t > 0.40 && t < 0.96
            flame.isHidden = !on
            if on {
                let grow = StepEasing.easeOut.value(
                    min(max((t - 0.40) / 0.12, 0), 1))
                let flicker = 1 + 0.10 * sin(time * 11) + 0.05 * sin(time * 23)
                flame.scale = v3(grow, grow * flicker, grow)
                flame.eulerAngles = v3(0.06 * sin(time * 9), 0,
                                       0.08 * sin(time * 7))
            }
        }
        // 温度计液柱随读数升降; pH 试纸显色随酸碱
        if kind == .thermometer, let column = propLiquids[kind] {
            let h = 0.15 + 0.95 * min(max(
                (params.thermometerTarget - 15) / 90, 0), 1)
                * StepEasing.easeOut.value(min(t * 1.5, 1))
            column.scale = v3(1, h, 1)
            column.position = v3(0, 0.08 + h / 2, 0)
        }
        if kind == .phPaper, let patch = propLiquids[kind],
           let mat = patch.geometry?.materials.first {
            let phT = params.concentration
            let hex = phT < 0.35 ? UInt32(0xF97316)
                : (phT < 0.6 ? UInt32(0x22C55E) : UInt32(0x2563EB))
            mat.diffuse.contents = uiColor(
                lerpHex(0xFDE68A, hex, StepEasing.easeInOut.value(t)))
        }

        let act = actuation(action: action, t: t, anchors: anchors,
                            params: params, phase: phase)
        actorGroup.position = v3(act.groupPose.position)
        actorGroup.eulerAngles = v3(act.groupPose.euler)
        actorGroup.scale = v3(act.groupPose.scale, act.groupPose.scale,
                              act.groupPose.scale)
        actorGroup.opacity = CGFloat(act.groupPose.opacity)
        // 自动化 rig 对位道具夹持/悬浮中心; 钳口闭合渐入,
        // 退场张开。自演/自流转 rig 隐藏, 容器现象零遮挡。
        // rig 整体右后偏移, 体积小不挡主反应器液面。
        rig.root.position = v3(act.rigLocal.x + 0.18, act.rigLocal.y,
                               act.rigLocal.z + 0.10)
        rig.root.eulerAngles = v3(act.rigEuler)
        let clamp = StepTrack(keys: [
            (0, 0.25, .linear), (0.22, 1, .easeInOut),
            (0.88, 1, .linear), (1, 0.35, .easeOut)]).sample(t)
        rig.setMode(action.automation, clamp: clamp)
        rig.rememberBasePosition()
        rig.update(dt: max(dt, 0.001), time: time)
        if lastAction != action {
            rig.snapToTarget()
            lastAction = action
        }
        // 源液面反倾: 容器倾倒时液面趋水平(重力感), 不是整块
        // 液体跟着容器刚性翻转
        if let liq = propLiquids[kind],
           [.pourTube, .beaker].contains(kind) {
            liq.eulerAngles = v3(0, 0, -act.tilt * 0.55)
            liq.position = v3(sin(act.tilt) * 0.07,
                              Double(liq.position.y), 0)
        }
        // 落点接触阴影: 贴台面, 高度越高越淡越大
        if let shadow = contactShadow {
            let h = max(act.groupPose.position.y - anchors.benchY, 0.1)
            let s = min(0.7 + h * 0.22, 1.5)
            shadow.position = v3(act.groupPose.position.x,
                                 anchors.benchY + 0.02,
                                 act.groupPose.position.z)
            shadow.scale = v3(s, 1, s)
            shadow.opacity = CGFloat(max(0.55 - h * 0.14, 0.12)
                                     * act.groupPose.opacity)
            shadow.isHidden = act.groupPose.opacity < 0.05
        }

        updateStream(from: act.streamFrom, to: act.streamTo,
                     transfer: frame.liquidTransfer, colorHex: colorHex)
        updateDroplets(from: act.dripFrom, to: act.dripTo, phase: phase,
                       params: params, colorHex: colorHex,
                       active: t > 0.30 && t < 0.94)
        updatePhenomenon(frame: frame, anchors: anchors, params: params,
                         colorHex: colorHex, phase: phase, time: time)
        updateCallout(step: step, frame: frame, anchors: anchors,
                      showLabels: showLabels)
        updateReadout(text: act.readout, anchors: anchors)
    }

    // MARK: 液柱 / 液滴

    private func placeCylinder(_ node: SCNNode, from a: Vec3, to b: Vec3,
                               radius: Double) {
        let dir = b - a
        let len = max(dir.length, 1e-6)
        node.position = v3((a + b) * 0.5)
        node.scale = v3(radius, len, radius)
        node.orientation = NodeKit.quaternion(
            from: Vec3(x: 0, y: 1, z: 0), to: dir.normalized)
    }

    private func updateStream(from: Vec3?, to: Vec3?, transfer: Double,
                              colorHex: UInt32) {
        guard let stream = streamNode, let from, let to,
              transfer > 0.04 else {
            streamNode?.isHidden = true
            return
        }
        stream.isHidden = false
        // 液柱先细后粗再收细(成股), 落点微扩散由现象池承接
        let radius = 0.018 + 0.030 * sin(min(transfer, 1) * .pi)
        placeCylinder(stream, from: from, to: to, radius: radius)
        streamMaterial?.diffuse.contents = uiColor(colorHex)
        streamMaterial?.emission.contents = uiColor(colorHex)
    }

    private func updateDroplets(from: Vec3?, to: Vec3?, phase: Double,
                                params: StepAnimationParameters,
                                colorHex: UInt32, active: Bool) {
        guard let from, let to, active else {
            droplets.forEach { $0.isHidden = true }
            return
        }
        // 逐滴: 每滴在尖嘴长大 -> 脱离自由下落(加速) -> 入液消失;
        // 浓度越高滴速越快(参数联动), 相位由编排进度派生可拖动
        let rate = 1.6 + 2.2 * params.concentration
        for (i, drop) in droplets.enumerated() {
            let cycle = (phase * rate + Double(i) * 0.618)
                .truncatingRemainder(dividingBy: 1)
            if cycle < 0.45 {
                let grow = 0.45 + 0.75 * (cycle / 0.45)
                drop.position = v3(from.x, from.y - 0.03 * grow, from.z)
                drop.scale = v3(grow * 0.8, grow * 1.25, grow * 0.8)
                drop.isHidden = false
            } else {
                let fall = (cycle - 0.45) / 0.55
                let y = from.y + (to.y - from.y) * fall * fall
                drop.position = v3(from.x + (to.x - from.x) * fall, y,
                                   from.z + (to.z - from.z) * fall)
                let stretch = 1 + fall * 0.7
                drop.scale = v3(0.95, 1.25 * stretch, 0.95)
                drop.isHidden = fall > 0.98
            }
            if let mat = drop.geometry?.materials.first {
                mat.diffuse.contents = uiColor(colorHex)
            }
        }
    }

    // MARK: 现象池（主反应器内生成, 与方程式现象对应）

    private func updatePhenomenon(frame: StepAnimationFrame,
                                  anchors a: StepAnimationAnchors,
                                  params: StepAnimationParameters,
                                  colorHex: UInt32, phase: Double,
                                  time: Double) {
        let kind = frame.phenomenon
        let intensity = frame.phenomenonIntensity
        let center = a.mainBase
        let r = max(a.mainRadius * 0.72, 0.22)
        let baseY = a.mainBase.y + 0.18
        let topY = max(a.mainLiquidY, baseY + 0.4)
        if let mat = poolMaterial {
            let hex: UInt32
            switch kind {
            case .bubbles, .steam: hex = 0xF8FAFC
            case .smoke: hex = 0x94A3B8
            case .sparks, .flame, .flameColor: hex = 0xFFB020
            case .precipitate, .crystals, .turbidity: hex = colorHex
            case .deposit: hex = 0xD97706
            case .beam: hex = 0xEF4444
            default: hex = colorHex
            }
            // 现象自发光压低(配合曝光修复线): 容器内气泡/沉淀/
            // 变色靠本体色与透光看清, 不靠发光糊成白曝光
            mat.diffuse.contents = uiColor(hex, alpha: 0.78)
            mat.emission.contents = uiColor(hex)
            mat.emission.intensity = kind == .sparks || kind == .flame
                ? 0.85 : 0.16
        }
        // 分层/银镜专用壳体(懒建, 与池互斥显隐)
        updateShells(kind: kind, anchors: a, intensity: intensity,
                     colorHex: colorHex, phase: phase)
        guard intensity > 0.03, kind != .none, kind != .layers,
              kind != .mirror else {
            pool.forEach { $0.isHidden = true }
            return
        }
        let activeCount = Int(Double(pool.count)
                              * min(intensity, 1.25) / 1.25)
        for (i, p) in pool.enumerated() {
            guard i < activeCount else { p.isHidden = true; continue }
            let s1 = seed(i, 1), s2 = seed(i, 2), s3 = seed(i, 3)
            let ang = s1 * 2 * .pi
            let rad = r * sqrt(s2)
            var pos = Vec3(x: center.x + rad * cos(ang), y: baseY,
                           z: center.z + rad * sin(ang) * 0.8)
            var scale = 0.7 + s3 * 0.8
            var opacity = 0.9
            switch kind {
            case .bubbles:
                let cycle = (phase * (0.35 + 0.4 * params.bubbleFactor)
                             + s3).truncatingRemainder(dividingBy: 1)
                pos.y = baseY + (topY - baseY) * cycle * cycle
                pos.x += 0.03 * sin(phase * 7 + s1 * 40)
                scale *= 0.5 + cycle * 0.9
                opacity = 0.95 * (1 - max(cycle - 0.85, 0) / 0.15 * 0.7)
            case .precipitate, .turbidity:
                // 云团扩散后沉降: 落点层高按种子堆积, 强度决定沉积厚度
                let settle = min(phase * 0.25 + s3, 1)
                let layerY = baseY + s2 * 0.30 * intensity
                pos.y = topY - (topY - layerY)
                    * StepEasing.easeIn.value(settle)
                pos.x += 0.05 * sin(phase * 2 + s1 * 30) * (1 - settle)
                scale *= 0.8
            case .crystals:
                // 器壁/底部晶体生长: 位置固定, 尺度随步进度长大
                pos.y = baseY + s2 * 0.22
                scale *= 0.25 + 1.15 * min(frame.stepProgress * 1.4, 1)
                p.eulerAngles = v3(s1 * 3, phase * 0.4 + s2 * 3, s3 * 3)
            case .colorChange, .colorFade, .dissolve, .phShift:
                // 变色扩散旋涡: 自落点向外螺旋扩散
                let cycle = (phase * 0.22 + s3)
                    .truncatingRemainder(dividingBy: 1)
                let rr = r * cycle
                pos = Vec3(x: center.x + rr * cos(ang + phase * 1.5),
                           y: baseY + (topY - baseY) * (0.25 + 0.6 * s2),
                           z: center.z + rr * sin(ang + phase * 1.5) * 0.8)
                scale *= 1.15
                opacity = kind == .colorFade
                    ? 0.85 * (1 - frame.stepProgress) + 0.1
                    : 0.55 + 0.4 * cycle
            case .gasColor:
                pos.y = topY + 0.15 + s2 * 0.85
                scale *= 1.5
                opacity = 0.35 + 0.5 * intensity
            case .smoke, .steam:
                let cycle = (phase * 0.30 + s3)
                    .truncatingRemainder(dividingBy: 1)
                pos.y = a.mainMouth.y + cycle * 1.5
                pos.x += cycle * 0.45 + 0.10 * sin(phase * 3 + s1 * 20)
                scale *= 1.2 + cycle * 2.6
                opacity = (kind == .smoke ? 0.55 : 0.38) * (1 - cycle)
            case .sparks:
                let cycle = (phase * 0.9 + s3)
                    .truncatingRemainder(dividingBy: 1)
                let vx = cos(ang) * (0.5 + s2), vz = sin(ang) * (0.5 + s2)
                pos = Vec3(x: center.x + vx * cycle * 1.4,
                           y: a.mainMouth.y + cycle * 1.7
                               - cycle * cycle * 1.9,
                           z: center.z + vz * cycle * 1.4)
                scale *= 0.55
                opacity = 1 - cycle * 0.7
            case .flame, .flameColor:
                let origin = a.lampWick ?? a.mainMouth
                let cycle = (phase * 1.4 + s3)
                    .truncatingRemainder(dividingBy: 1)
                pos = Vec3(x: origin.x + (s1 - 0.5) * 0.22 * (1 - cycle),
                           y: origin.y + 0.12 + cycle * 0.85,
                           z: origin.z + (s2 - 0.5) * 0.22 * (1 - cycle))
                scale *= 1.25 * (1 - cycle * 0.55)
                opacity = 0.85 * (1 - cycle)
            case .deposit, .electrodeDissolve:
                // 两极表面析出/溶解: 贴电极面生长
                let sideX = i % 2 == 0 ? -0.42 : 0.42
                pos = Vec3(x: center.x + sideX + (s1 - 0.5) * 0.16,
                           y: baseY + s2 * (topY - baseY),
                           z: center.z + 0.10)
                scale *= 0.35 + 0.85 * frame.stepProgress
                    * min(params.depositFactor, 1.4)
            case .beam:
                // 丁达尔: 光路上的散射亮点
                let fx = s1 * 2 - 1
                pos = Vec3(x: center.x + fx * r * 1.5,
                           y: a.mainLiquidY + 0.18 + (s2 - 0.5) * 0.10,
                           z: center.z + (s3 - 0.5) * 0.12)
                scale *= 0.5
                opacity = 0.9
            case .tempRise, .tempFall, .tempRead, .volumeRead,
                 .massRead, .spectrum, .modelRotate:
                // 读数类: 主器上方微光点阵提示(数值在读数牌/下方解析)
                pos.y = topY + 0.25 + 0.12 * sin(phase * 4 + s1 * 20)
                scale *= 0.42
                opacity = 0.65
            case .layers, .mirror, .none:
                p.isHidden = true
                continue
            }
            p.position = v3(pos)
            p.scale = v3(scale, scale, scale)
            p.opacity = CGFloat(min(max(opacity, 0), 1))
            p.isHidden = false
        }
        _ = time
    }

    private func updateShells(kind: StepPhenomenonKind,
                              anchors a: StepAnimationAnchors,
                              intensity: Double, colorHex: UInt32,
                              phase: Double) {
        // 分层: 上下两相液层界面随进度清晰; 银镜: 内壁镜面壳渐亮
        if kind == .layers {
            if layerUpper == nil {
                let upper = liquidShell(hex: colorHex)
                let lower = liquidShell(hex: lerpHex(colorHex, 0x1E3A8A, 0.55))
                root.addChildNode(upper)
                root.addChildNode(lower)
                layerUpper = upper
                layerLower = lower
            }
            let r = max(a.mainRadius * 0.80, 0.26)
            let midY = (a.mainBase.y + a.mainLiquidY) / 2
            layerLower?.isHidden = false
            layerUpper?.isHidden = false
            layerLower?.position = v3(a.mainBase.x,
                                      (a.mainBase.y + 0.15 + midY) / 2,
                                      a.mainBase.z)
            layerLower?.scale = v3(r, max(midY - a.mainBase.y - 0.15, 0.05), r)
            layerUpper?.position = v3(a.mainBase.x,
                                      (midY + a.mainLiquidY) / 2, a.mainBase.z)
            layerUpper?.scale = v3(r, max(a.mainLiquidY - midY, 0.05), r)
            layerUpper?.opacity = CGFloat(0.35 + 0.6 * intensity)
            layerLower?.opacity = CGFloat(0.35 + 0.6 * intensity)
        } else {
            layerUpper?.isHidden = true
            layerLower?.isHidden = true
        }
        if kind == .mirror {
            if mirrorShell == nil {
                let mat = Chem3D.clone(Chem3D.colorMaterial(
                    0xF1F5F9, roughness: 0.08, metalness: 0.92,
                    alpha: 0.85, emissive: 0.35))
                Chem3D.applyTransparentPolicy(mat)
                let shell = NodeKit.node(
                    GeoCache.cylinder(radius: 1, height: 1, radial: 44),
                    mat, at: Vec3(x: 0, y: -10, z: 0), castShadow: false)
                shell.renderingOrder = ChemRenderLayer.liquidSurface.rawValue
                root.addChildNode(shell)
                mirrorShell = shell
            }
            let r = max(a.mainRadius * 0.84, 0.28)
            let h = max(a.mainLiquidY - a.mainBase.y, 0.4)
            mirrorShell?.isHidden = false
            mirrorShell?.position = v3(a.mainBase.x,
                                       a.mainBase.y + h / 2, a.mainBase.z)
            mirrorShell?.scale = v3(r, h, r)
            mirrorShell?.opacity = CGFloat(min(0.15 + 0.8 * intensity, 0.95))
        } else {
            mirrorShell?.isHidden = true
        }
        // 激光束
        if kind == .beam {
            if beamNode == nil {
                let mat = Chem3D.clone(Chem3D.colorMaterial(
                    0xEF4444, roughness: 1, alpha: 0.32, emissive: 1.5))
                mat.blendMode = .add
                mat.writesToDepthBuffer = false
                let beam = NodeKit.node(
                    GeoCache.cylinder(radius: 1, height: 1, radial: 16),
                    mat, at: Vec3(x: 0, y: -10, z: 0), castShadow: false)
                beam.renderingOrder = ChemRenderLayer.beam.rawValue
                root.addChildNode(beam)
                beamNode = beam
            }
            beamNode?.isHidden = false
            let from = Vec3(x: a.mainBase.x - a.mainRadius - 1.15,
                            y: a.mainLiquidY + 0.18, z: a.mainBase.z + 0.30)
            let to = Vec3(x: a.mainBase.x + a.mainRadius + 0.7,
                          y: a.mainLiquidY + 0.10, z: a.mainBase.z + 0.05)
            if let beam = beamNode {
                placeCylinder(beam, from: from, to: to, radius: 0.035)
                beam.opacity = CGFloat(0.45 + 0.5 * intensity)
            }
        } else {
            beamNode?.isHidden = true
        }
        _ = phase
    }

    private func liquidShell(hex: UInt32) -> SCNNode {
        let node = NodeKit.node(
            GeoCache.cylinder(radius: 1, height: 1, radial: 44),
            Chem3D.liquidMaterial(hex, alpha: 0.8),
            at: Vec3(x: 0, y: -10, z: 0), castShadow: false)
        node.renderingOrder = ChemRenderLayer.liquidVolume.rawValue
        node.isHidden = true
        return node
    }

    // MARK: 标注引线 / 读数牌（模型内只留短标, 详情在模型下方）

    private func updateCallout(step: StepChoreographyStep,
                               frame: StepAnimationFrame,
                               anchors a: StepAnimationAnchors,
                               showLabels: Bool) {
        guard showLabels else {
            calloutPlate?.isHidden = true
            calloutLeader?.isHidden = true
            return
        }
        let text = frame.isWrong ? "装置异常" : step.actionName
        if calloutPlate == nil || calloutText != text {
            calloutPlate?.removeFromParentNode()
            calloutLeader?.removeFromParentNode()
            let plate = LabelKit.plateNode(text, active: frame.isWrong,
                                           height: 0.24)
            root.addChildNode(plate)
            calloutPlate = plate
            let leaderMat = Chem3D.clone(Chem3D.colorMaterial(
                Chem3D.mintHex, roughness: 0.5, alpha: 0.75, emissive: 0.30))
            leaderMat.writesToDepthBuffer = false
            let leader = NodeKit.node(
                GeoCache.cylinder(radius: 1, height: 1, radial: 8),
                leaderMat, at: Vec3(x: 0, y: -10, z: 0), castShadow: false)
            leader.renderingOrder = 38
            root.addChildNode(leader)
            calloutLeader = leader
            calloutText = text
        }
        let anchor = Vec3(actorGroup.position)
        let platePos = Vec3(x: anchor.x + 0.55, y: anchor.y + 1.55,
                            z: anchor.z + 0.35)
        calloutPlate?.position = v3(platePos)
        calloutPlate?.isHidden = false
        if let leader = calloutLeader {
            leader.isHidden = false
            placeCylinder(leader,
                          from: Vec3(x: anchor.x, y: anchor.y + 0.55,
                                     z: anchor.z),
                          to: platePos, radius: 0.010)
        }
        _ = a
    }

    private func updateReadout(text: String?, anchors a: StepAnimationAnchors) {
        guard let text else {
            readoutPlate?.isHidden = true
            return
        }
        // 量化文本避免逐帧重绘贴图(读数变化到 0.1 才换牌)
        if readoutPlate == nil || readoutText != text {
            readoutPlate?.removeFromParentNode()
            let plate = LabelKit.plateNode(text, active: true, height: 0.26)
            root.addChildNode(plate)
            readoutPlate = plate
            readoutText = text
        }
        readoutPlate?.position = v3(a.mainMouth.x + 1.05,
                                    a.mainMouth.y + 0.95,
                                    a.mainMouth.z + 0.55)
        readoutPlate?.isHidden = false
    }
}
