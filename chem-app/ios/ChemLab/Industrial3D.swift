import SwiftUI
import SceneKit
import UIKit

// MARK: - 工业反应 3D 全过程（复用真 3D 引擎 Chem3D / ParticleKit）
//
// 按 industrial.json / 内置主题的 steps 逐步生成：装置逐台弹簧升起
// （刚度-阻尼积分，带轻微过冲）、管路随之长出、进料粒子沿管流动、
// 当前装置粒子/火焰/结晶现象点亮、产物堆随步生成。模型内仅简标
// （装置名牌），仪器作用/操作/现象/产物/方程式在下方解析区。
// 播放/暂停/步进/调速/参数（温度·进料·压力）齐全；画质档联动
// RenderSettings（帧率/抗锯齿/粒子/阴影/发烫自动降档），目标 60fps。

struct IndustrialParams: Equatable {
    var temperature: Double = 0.55   // 0…1 归一化
    var feed: Double = 0.60
    var pressure: Double = 0.50
}

// MARK: 场景控制器

final class IndustrialSceneController: ChemSceneController {
    let theme: IndustrialTheme
    private struct Unit {
        var node: SCNNode
        var label: SCNNode?
        var glow: SCNNode
        var glowMaterial: SCNMaterial
        var emitters: [(SCNParticleSystem, CGFloat)] = []
        var liquid: SCNNode?
        var liquidBaseScaleY: Double = 1
        var fan: SCNNode?
        var product: SCNNode?
        var x: Double
        var kind: String = "reactor"
        var reveal: Double = 0
        var velocity: Double = 0
    }
    private struct Pipe {
        var node: SCNNode
        var valve: SCNNode?
        var baseScale: SCNVector3
        var from: Vec3
        var to: Vec3
        var reveal: Double = 0
        var velocity: Double = 0
    }
    private var units: [Unit] = []
    private var pipes: [Pipe] = []
    private var flowDots: [(node: SCNNode, pipe: Int, offset: Double)] = []

    private var progress: Double = 0
    private var playing = false
    private var params = IndustrialParams()
    private var showLabels = true
    private var follow = true
    private var worldTargetX: Double = 0

    private static let accents: [UInt32] = [
        0x14B8A6, 0xF59E0B, 0x38BDF8, 0xA78BFA, 0xFB7185, 0x4ADE80,
    ]

    init(theme: IndustrialTheme) {
        self.theme = theme
        super.init(worldOffsetY: 0.1, preset: .industrial)
        let n = max(theme.steps.count, 1)
        defaultAzimuth = 0.30
        defaultElevation = 0.30
        defaultDistance = min(max(8.6 + Double(n) * 0.95, 10.5), 15.5)
        build()
        placeDefaultCamera()
    }

    var stepCount: Int { max(theme.steps.count, 1) }
    var currentIndex: Int {
        min(max(Int(progress.rounded()), 0), stepCount - 1)
    }

    func apply(progress: Double, playing: Bool, params: IndustrialParams,
               showLabels: Bool, follow: Bool) {
        self.progress = min(max(progress, 0), Double(stepCount - 1))
        self.playing = playing
        self.params = params
        self.showLabels = showLabels
        self.follow = follow
        for i in units.indices {
            units[i].label?.isHidden = !showLabels
        }
        applyQuality()
    }

    /// 画质档联动：阴影开关（帧率/抗锯齿在 representable 层同步，
    /// 粒子出生率在 tick 中按 particleScale 实时缩放，发烫自动降档）
    func applyQuality() {
        stage.keyLight.light?.castsShadow =
            RenderSettings.shared.effectiveShadows
    }

    // MARK: 布景与装置生成

    private func spacing() -> Double {
        theme.steps.count <= 4 ? 2.25 : (theme.steps.count <= 5 ? 2.0 : 1.72)
    }
    private func unitX(_ i: Int) -> Double {
        (Double(i) - Double(max(theme.steps.count - 1, 0)) / 2) * spacing()
    }

    private func build() {
        let n = max(theme.steps.count, 1)
        let width = max(9.4, Double(n) * spacing() + 2.6)
        buildBackdrop(width: width)
        // 平台
        let benchMat = Chem3D.clone(Chem3D.material("bench"))
        for prop in [benchMat.diffuse, benchMat.normal,
                     benchMat.roughness, benchMat.metalness] {
            prop.contentsTransform = SCNMatrix4MakeScale(4, 2, 1)
        }
        world.addChildNode(NodeKit.node(
            GeoCache.box(width, 0.26, 4.8, chamfer: 0.04), benchMat,
            at: Vec3(x: 0, y: -1.58, z: 0)))
        let strip = NodeKit.node(
            GeoCache.box(width, 0.05, 0.05),
            Chem3D.clone(Chem3D.colorMaterial(Chem3D.amberHex, roughness: 0.4,
                                              emissive: 0.9)),
            at: Vec3(x: 0, y: -1.50, z: 2.41), castShadow: false)
        world.addChildNode(strip)
        let legMat = Chem3D.clone(Chem3D.material("cast_iron"))
        for sx in [-1.0, 1.0] {
            world.addChildNode(NodeKit.node(
                GeoCache.box(0.3, 1.4, 4.0), legMat,
                at: Vec3(x: sx * (width / 2 - 0.6), y: -2.4, z: 0)))
        }

        let steps = theme.steps.isEmpty
            ? [IndustrialStep(id: "empty", title: "工艺流程")] : theme.steps
        for (i, step) in steps.enumerated() {
            units.append(buildUnit(step: step, index: i))
        }
        // 装置间管路 + 阀门 + 进料流动粒子
        for i in 0..<(units.count - 1) {
            let z = i % 2 == 0 ? -0.12 : 0.22
            let from = Vec3(x: unitX(i) + 0.52, y: 0.72, z: z)
            let to = Vec3(x: unitX(i + 1) - 0.52, y: 0.72, z: z)
            let pipeMat = Chem3D.clone(Chem3D.material("brushed_steel"))
            let pipe = NodeKit.cylinderBetween(from, to, radius: 0.075,
                                               mat: pipeMat)
            pipe.opacity = 0
            world.addChildNode(pipe)
            let valveMat = Chem3D.clone(Chem3D.colorMaterial(
                Self.accents[i % Self.accents.count], roughness: 0.35,
                metalness: 0.4, emissive: 0.25))
            let valve = NodeKit.node(
                GeoCache.torus(ring: 0.16, pipe: 0.035, ringSeg: 36, pipeSeg: 10),
                valveMat, at: Vec3(x: (from.x + to.x) / 2, y: 0.98, z: z),
                castShadow: false)
            valve.eulerAngles = v3(.pi / 2, 0, 0)
            valve.scale = v3(0.001, 0.001, 0.001)
            world.addChildNode(valve)
            pipes.append(Pipe(node: pipe, valve: valve,
                              baseScale: pipe.scale, from: from, to: to))
            for d in 0..<5 {
                let dotMat = Chem3D.clone(Chem3D.colorMaterial(
                    Self.accents[(i + 1) % Self.accents.count],
                    roughness: 0.3, emissive: 0.85))
                let dot = NodeKit.node(GeoCache.sphere(radius: 0.055, segments: 18),
                                       dotMat, at: from, castShadow: false)
                dot.isHidden = true
                world.addChildNode(dot)
                flowDots.append((dot, i, Double(d) / 5))
            }
        }
    }

    private func buildBackdrop(width: Double) {
        let wallTex = LabelKit.texture("industrial-wall",
                                       size: CGSize(width: 1024, height: 576)) { ctx, size in
            let colors = [uiColor(0x0B2E35).cgColor,
                          uiColor(0x04161C).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: colors, locations: [0, 1]) {
                ctx.drawLinearGradient(grad, start: .zero,
                                       end: CGPoint(x: 0, y: size.height),
                                       options: [])
            }
            ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.05).cgColor)
            ctx.setLineWidth(1.5)
            for i in 0...16 {
                ctx.move(to: CGPoint(x: CGFloat(i) * 64, y: 0))
                ctx.addLine(to: CGPoint(x: CGFloat(i) * 64, y: size.height))
            }
            for i in 0...9 {
                ctx.move(to: CGPoint(x: 0, y: CGFloat(i) * 64))
                ctx.addLine(to: CGPoint(x: size.width, y: CGFloat(i) * 64))
            }
            ctx.strokePath()
        }
        let wallMat = SCNMaterial()
        wallMat.lightingModel = .physicallyBased
        wallMat.diffuse.contents = wallTex
        wallMat.roughness.contents = 0.95
        world.addChildNode(NodeKit.node(
            GeoCache.plane(max(width + 7, 18), 10.5), wallMat,
            at: Vec3(x: 0, y: 1.5, z: -3.9), castShadow: false))
        let floor = NodeKit.node(
            GeoCache.plane(36, 22),
            Chem3D.clone(Chem3D.colorMaterial(0x0A2A30, roughness: 0.92)),
            at: Vec3(x: 0, y: -3.05, z: 2), castShadow: false)
        floor.eulerAngles = v3(-.pi / 2, 0, 0)
        world.addChildNode(floor)
        // 背景烟囱剪影（纵深，不抢主体）
        let chimneyMat = Chem3D.clone(Chem3D.material("cast_iron"))
        for (cx, h) in [(-width / 2 - 0.6, 4.6), (width / 2 + 0.4, 3.8),
                        (width / 4, 3.2)] {
            world.addChildNode(NodeKit.node(
                GeoCache.cylinder(radius: 0.34, height: h, radial: 36),
                chimneyMat, at: Vec3(x: cx, y: -1.45 + h / 2, z: -3.1),
                castShadow: false))
            let band = NodeKit.node(
                GeoCache.torus(ring: 0.36, pipe: 0.05, ringSeg: 36, pipeSeg: 8),
                Chem3D.clone(Chem3D.colorMaterial(0xDC2626, roughness: 0.6)),
                at: Vec3(x: cx, y: -1.45 + h - 0.35, z: -3.1),
                castShadow: false)
            band.eulerAngles = v3(.pi / 2, 0, 0)
            world.addChildNode(band)
        }
    }

    private func normalizedKind(_ step: IndustrialStep) -> String {
        let text = (step.apparatusKind + step.apparatus + step.title)
            .lowercased()
        if text.contains("electro") || text.contains("电解") { return "electrolyzer" }
        if text.contains("furnace") || text.contains("炉") || text.contains("窑") {
            return "furnace"
        }
        if text.contains("filter") || text.contains("过滤") { return "filter" }
        if text.contains("crystal") || text.contains("结晶") { return "crystallizer" }
        if text.contains("compress") || text.contains("压缩") { return "compressor" }
        if text.contains("separat") || text.contains("分离") { return "separator" }
        if text.contains("membrane") || text.contains("膜") { return "membrane" }
        if text.contains("absorb") || text.contains("吸收") { return "absorber" }
        if text.contains("tank") || text.contains("罐") || text.contains("池") {
            return "tank"
        }
        if text.contains("tower") || text.contains("塔") { return "tower" }
        if text.contains("reactor") || text.contains("釜") || text.contains("器") {
            return "reactor"
        }
        return "reactor"
    }

    private func buildUnit(step: IndustrialStep, index: Int) -> Unit {
        let x = unitX(index)
        let z = index % 2 == 0 ? -0.12 : 0.22
        let accent = Self.accents[index % Self.accents.count]
        let group = SCNNode()
        group.position = v3(x, -1.45, z)
        group.scale = v3(0.001, 0.001, 0.001)
        group.opacity = 0
        world.addChildNode(group)

        let steel = Chem3D.clone(Chem3D.material("brushed_steel"))
        let iron = Chem3D.clone(Chem3D.material("cast_iron"))
        let accentMat = Chem3D.clone(Chem3D.colorMaterial(
            accent, roughness: 0.35, metalness: 0.35, emissive: 0.18))
        // 基座
        group.addChildNode(NodeKit.node(
            GeoCache.cylinder(radius: 0.72, height: 0.16, radial: 48), iron,
            at: Vec3(x: 0, y: 0.08, z: 0)))
        let baseRing = NodeKit.node(
            GeoCache.torus(ring: 0.72, pipe: 0.035, ringSeg: 56, pipeSeg: 10),
            accentMat, at: Vec3(x: 0, y: 0.17, z: 0), castShadow: false)
        baseRing.eulerAngles = v3(.pi / 2, 0, 0)
        group.addChildNode(baseRing)

        var liquid: SCNNode?
        var fan: SCNNode?
        let kind = normalizedKind(step)
        switch kind {
        case "tower", "absorber":
            // 高塔：筒体 + 分层塔板环 + 锥顶 + 玻璃视窗液位
            group.addChildNode(NodeKit.node(
                GeoCache.cylinder(radius: 0.46, height: 2.5, radial: 56), steel,
                at: Vec3(x: 0, y: 1.41, z: 0)))
            for i in 0..<4 {
                let ring = NodeKit.node(
                    GeoCache.torus(ring: 0.47, pipe: 0.035, ringSeg: 48, pipeSeg: 10),
                    accentMat, at: Vec3(x: 0, y: 0.62 + Double(i) * 0.52, z: 0),
                    castShadow: false)
                ring.eulerAngles = v3(.pi / 2, 0, 0)
                group.addChildNode(ring)
            }
            group.addChildNode(NodeKit.node(
                GeoCache.cone(top: 0.14, bottom: 0.46, height: 0.5, radial: 48),
                iron, at: Vec3(x: 0, y: 2.91, z: 0)))
            let liq = NodeKit.node(
                GeoCache.cylinder(radius: 0.40, height: 1.0, radial: 40),
                Chem3D.liquidMaterial(accent, alpha: 0.55),
                at: Vec3(x: 0, y: 0.66, z: 0), castShadow: false)
            group.addChildNode(liq); liquid = liq
        case "furnace":
            // 炉体：耐火砖筒 + 炉口火焰窗 + 烟囱
            let brick = Chem3D.clone(Chem3D.material("ceramic"))
            brick.diffuse.contents = uiColor(0x9A5B3C)
            group.addChildNode(NodeKit.node(
                GeoCache.lathe(profile: [(0.62, 0), (0.66, 0.25), (0.58, 1.5),
                                         (0.40, 2.15), (0.34, 2.45)],
                               segments: 56),
                brick, at: Vec3(x: 0, y: 0.16, z: 0)))
            let mouth = NodeKit.node(
                GeoCache.cylinder(radius: 0.30, height: 0.10, radial: 40),
                Chem3D.clone(Chem3D.colorMaterial(0xF97316, roughness: 0.5,
                                                  emissive: 1.0)),
                at: Vec3(x: 0, y: 0.78, z: 0.56), castShadow: false)
            mouth.eulerAngles = v3(.pi / 2, 0, 0)
            group.addChildNode(mouth)
            group.addChildNode(NodeKit.node(
                GeoCache.cylinder(radius: 0.16, height: 0.85, radial: 36), iron,
                at: Vec3(x: 0, y: 2.95, z: 0)))
            let liq = NodeKit.node(
                GeoCache.cylinder(radius: 0.44, height: 0.5, radial: 36),
                Chem3D.liquidMaterial(0xF97316, alpha: 0.8),
                at: Vec3(x: 0, y: 0.42, z: 0), castShadow: false)
            group.addChildNode(liq); liquid = liq
        case "electrolyzer", "membrane":
            // 电解槽：槽体 + 双电极板 + 离子膜 + 电源盒
            group.addChildNode(NodeKit.node(
                GeoCache.box(1.25, 1.15, 0.85, chamfer: 0.06),
                Chem3D.clone(Chem3D.material("glass")),
                at: Vec3(x: 0, y: 0.74, z: 0)))
            let liq = NodeKit.node(
                GeoCache.box(1.13, 0.82, 0.74, chamfer: 0.04),
                Chem3D.liquidMaterial(accent, alpha: 0.5),
                at: Vec3(x: 0, y: 0.58, z: 0), castShadow: false)
            group.addChildNode(liq); liquid = liq
            for (ex, hex) in [(-0.38, UInt32(0xDC2626)), (0.38, UInt32(0x2563EB))] {
                group.addChildNode(NodeKit.node(
                    GeoCache.box(0.10, 1.35, 0.55, chamfer: 0.02),
                    Chem3D.clone(Chem3D.colorMaterial(hex, roughness: 0.35,
                                                      metalness: 0.6)),
                    at: Vec3(x: ex, y: 0.95, z: 0)))
            }
            group.addChildNode(NodeKit.node(
                GeoCache.box(0.045, 1.2, 0.68, chamfer: 0.01),
                Chem3D.clone(Chem3D.colorMaterial(0xFDE68A, roughness: 0.4,
                                                  alpha: 0.85, emissive: 0.3)),
                at: Vec3(x: 0, y: 0.85, z: 0), castShadow: false))
            group.addChildNode(NodeKit.node(
                GeoCache.box(0.62, 0.42, 0.4, chamfer: 0.05),
                Chem3D.clone(Chem3D.material("teal_plastic")),
                at: Vec3(x: 0, y: 1.95, z: -0.1)))
            for ex in [-0.38, 0.38] {
                group.addChildNode(NodeKit.cylinderBetween(
                    Vec3(x: ex, y: 1.62, z: 0), Vec3(x: ex * 0.5, y: 1.78, z: -0.1),
                    radius: 0.028,
                    mat: Chem3D.clone(Chem3D.material("copper"))))
            }
        case "filter":
            // 过滤机：漏斗锥 + 滤饼 + 滤液罐
            group.addChildNode(NodeKit.node(
                GeoCache.cone(top: 0.62, bottom: 0.16, height: 0.85, radial: 48),
                steel, at: Vec3(x: 0, y: 1.75, z: 0)))
            group.addChildNode(NodeKit.node(
                GeoCache.cylinder(radius: 0.52, height: 0.16, radial: 40),
                Chem3D.clone(Chem3D.colorMaterial(0xF8FAFC, roughness: 0.9)),
                at: Vec3(x: 0, y: 2.05, z: 0), castShadow: false))
            group.addChildNode(NodeKit.node(
                GeoCache.cylinder(radius: 0.42, height: 0.95, radial: 44),
                Chem3D.clone(Chem3D.material("glass")),
                at: Vec3(x: 0, y: 0.64, z: 0)))
            let liq = NodeKit.node(
                GeoCache.cylinder(radius: 0.36, height: 0.62, radial: 36),
                Chem3D.liquidMaterial(accent, alpha: 0.6),
                at: Vec3(x: 0, y: 0.48, z: 0), castShadow: false)
            group.addChildNode(liq); liquid = liq
            for sx in [-0.5, 0.5] {
                group.addChildNode(NodeKit.cylinderBetween(
                    Vec3(x: sx, y: 0.16, z: 0), Vec3(x: sx * 0.55, y: 1.55, z: 0),
                    radius: 0.045, mat: iron))
            }
        case "crystallizer":
            // 结晶器：釜体 + 搅拌桨（旋转）+ 晶体堆
            group.addChildNode(NodeKit.node(
                GeoCache.lathe(profile: [(0.30, 0), (0.58, 0.22), (0.62, 1.15),
                                         (0.50, 1.55), (0.52, 1.72)],
                               segments: 52),
                steel, at: Vec3(x: 0, y: 0.16, z: 0)))
            let liq = NodeKit.node(
                GeoCache.cylinder(radius: 0.52, height: 0.8, radial: 40),
                Chem3D.liquidMaterial(accent, alpha: 0.55),
                at: Vec3(x: 0, y: 0.72, z: 0), castShadow: false)
            group.addChildNode(liq); liquid = liq
            let stirrer = SCNNode()
            stirrer.position = v3(0, 1.95, 0)
            stirrer.addChildNode(NodeKit.cylinderBetween(
                Vec3(x: 0, y: 0.35, z: 0), Vec3(x: 0, y: -0.95, z: 0),
                radius: 0.04, mat: iron))
            for a in [0.0, Double.pi / 2] {
                let blade = NodeKit.node(
                    GeoCache.box(0.85, 0.16, 0.05, chamfer: 0.02), accentMat,
                    at: Vec3(x: 0, y: -0.85, z: 0), castShadow: false)
                blade.eulerAngles = v3(0, a, 0)
                stirrer.addChildNode(blade)
            }
            group.addChildNode(stirrer); fan = stirrer
            group.addChildNode(NodeKit.node(
                GeoCache.box(0.5, 0.34, 0.5, chamfer: 0.05),
                Chem3D.clone(Chem3D.material("teal_plastic")),
                at: Vec3(x: 0, y: 2.35, z: 0)))
        case "compressor":
            // 压缩机：卧式罐 + 叶轮风扇（旋转）+ 电机
            let tank = NodeKit.node(
                GeoCache.capsule(radius: 0.52, height: 1.55), steel,
                at: Vec3(x: 0, y: 0.95, z: 0))
            tank.eulerAngles = v3(0, 0, .pi / 2)
            group.addChildNode(tank)
            let wheel = SCNNode()
            wheel.position = v3(0, 0.95, 0.56)
            wheel.addChildNode(NodeKit.node(
                GeoCache.torus(ring: 0.42, pipe: 0.05, ringSeg: 44, pipeSeg: 10),
                iron, at: Vec3(x: 0, y: 0, z: 0), castShadow: false))
            for i in 0..<3 {
                let blade = NodeKit.node(
                    GeoCache.box(0.14, 0.78, 0.04, chamfer: 0.02), accentMat,
                    at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
                blade.eulerAngles = v3(0, 0, Double(i) * .pi / 3)
                wheel.addChildNode(blade)
            }
            group.addChildNode(wheel); fan = wheel
            group.addChildNode(NodeKit.node(
                GeoCache.box(0.7, 0.55, 0.6, chamfer: 0.05),
                Chem3D.clone(Chem3D.material("teal_plastic")),
                at: Vec3(x: 0, y: 0.45, z: -0.15)))
        case "separator":
            // 分离器：立式罐 + 液位 + 出口双管
            group.addChildNode(NodeKit.node(
                GeoCache.capsule(radius: 0.5, height: 1.9), steel,
                at: Vec3(x: 0, y: 1.25, z: 0)))
            let liq = NodeKit.node(
                GeoCache.cylinder(radius: 0.43, height: 0.75, radial: 40),
                Chem3D.liquidMaterial(accent, alpha: 0.65),
                at: Vec3(x: 0, y: 0.62, z: 0), castShadow: false)
            group.addChildNode(liq); liquid = liq
            for sx in [-0.28, 0.28] {
                group.addChildNode(NodeKit.cylinderBetween(
                    Vec3(x: sx, y: 2.05, z: 0), Vec3(x: sx * 1.7, y: 2.45, z: 0),
                    radius: 0.06, mat: iron))
            }
        case "tank":
            // 储罐/沉淀池：宽罐 + 液面 + 搅拌
            group.addChildNode(NodeKit.node(
                GeoCache.cylinder(radius: 0.68, height: 1.5, radial: 52),
                Chem3D.clone(Chem3D.material("glass")),
                at: Vec3(x: 0, y: 0.91, z: 0)))
            let liq = NodeKit.node(
                GeoCache.cylinder(radius: 0.61, height: 1.0, radial: 44),
                Chem3D.liquidMaterial(accent, alpha: 0.55),
                at: Vec3(x: 0, y: 0.68, z: 0), castShadow: false)
            group.addChildNode(liq); liquid = liq
            let ring = NodeKit.node(
                GeoCache.torus(ring: 0.68, pipe: 0.04, ringSeg: 52, pipeSeg: 10),
                accentMat, at: Vec3(x: 0, y: 1.66, z: 0), castShadow: false)
            ring.eulerAngles = v3(.pi / 2, 0, 0)
            group.addChildNode(ring)
        default: // reactor 反应釜
            group.addChildNode(NodeKit.node(
                GeoCache.lathe(profile: [(0.34, 0), (0.60, 0.28), (0.62, 1.35),
                                         (0.46, 1.85), (0.30, 2.05), (0.30, 2.25)],
                               segments: 52),
                steel, at: Vec3(x: 0, y: 0.16, z: 0)))
            let liq = NodeKit.node(
                GeoCache.cylinder(radius: 0.52, height: 0.9, radial: 40),
                Chem3D.liquidMaterial(accent, alpha: 0.55),
                at: Vec3(x: 0, y: 0.78, z: 0), castShadow: false)
            group.addChildNode(liq); liquid = liq
            for i in 0..<3 {
                let ring = NodeKit.node(
                    GeoCache.torus(ring: 0.63, pipe: 0.03, ringSeg: 48, pipeSeg: 8),
                    accentMat, at: Vec3(x: 0, y: 0.62 + Double(i) * 0.42, z: 0),
                    castShadow: false)
                ring.eulerAngles = v3(.pi / 2, 0, 0)
                group.addChildNode(ring)
            }
            group.addChildNode(NodeKit.node(
                GeoCache.sphere(radius: 0.17, segments: 28),
                Chem3D.clone(Chem3D.material("copper")),
                at: Vec3(x: 0, y: 2.52, z: 0)))
        }

        // 进料口（左上斜管，粒子由此入；文字标注在下方解析区）
        group.addChildNode(NodeKit.cylinderBetween(
            Vec3(x: -0.78, y: 2.35, z: 0), Vec3(x: -0.30, y: 1.95, z: 0),
            radius: 0.065, mat: iron))
        group.addChildNode(NodeKit.node(
            GeoCache.cone(top: 0.20, bottom: 0.07, height: 0.28, radial: 32),
            accentMat, at: Vec3(x: -0.86, y: 2.52, z: 0), castShadow: false))

        // 产物堆（右前，随步生成长大）
        let product = SCNNode()
        product.position = v3(0.62, 0.16, 0.52)
        product.addChildNode(NodeKit.node(
            GeoCache.cone(top: 0.02, bottom: 0.30, height: 0.34, radial: 36),
            Chem3D.clone(Chem3D.colorMaterial(accent, roughness: 0.85)),
            at: Vec3(x: 0, y: 0.17, z: 0), castShadow: false))
        for (px, pz) in [(-0.18, 0.12), (0.16, 0.14), (0.02, -0.16)] {
            product.addChildNode(NodeKit.node(
                GeoCache.sphere(radius: 0.09, segments: 20),
                Chem3D.clone(Chem3D.colorMaterial(0xF8FAFC, roughness: 0.6)),
                at: Vec3(x: px, y: 0.07, z: pz), castShadow: false))
        }
        product.scale = v3(0.001, 0.001, 0.001)
        group.addChildNode(product)

        // 当前步辉光环（基座）
        let glowMat = Chem3D.clone(Chem3D.colorMaterial(
            Chem3D.amberHex, roughness: 0.4, emissive: 1.0))
        glowMat.transparency = 0
        let glow = NodeKit.node(
            GeoCache.torus(ring: 0.86, pipe: 0.045, ringSeg: 56, pipeSeg: 10),
            glowMat, at: Vec3(x: 0, y: 0.10, z: 0), castShadow: false)
        glow.eulerAngles = v3(.pi / 2, 0, 0)
        group.addChildNode(glow)

        // 简标名牌（仅装置名，不堆文字）
        let labelText = step.apparatus.isEmpty ? step.title : step.apparatus
        let label = LabelKit.plateNode("\(index + 1) \(labelText)",
                                       active: false, height: 0.34)
        label.position = v3(0, 3.35, 0)
        group.addChildNode(label)

        // 现象粒子（按 step.particle）
        var emitters: [(SCNParticleSystem, CGFloat)] = []
        let emitterNode = SCNNode()
        emitterNode.position = v3(0, kind == "furnace" ? 0.95 : 2.15, 0.25)
        group.addChildNode(emitterNode)
        switch step.particle {
        case "flame":
            let flame = ParticleKit.flame(scale: 1.15)
            emitterNode.addParticleSystem(flame.outer)
            emitterNode.addParticleSystem(flame.inner)
            emitters = [(flame.outer, 150), (flame.inner, 110)]
            emitterNode.position = v3(0, 0.55, 0.35)
        case "bubbles":
            var spec = ParticleKit.Spec()
            spec.birthRate = 46; spec.lifeSpan = 1.5; spec.velocity = 0.85
            spec.size = 0.11; spec.image = ParticleKit.bubble()
            spec.color = uiColor(0xBAE6FD, alpha: 0.9)
            spec.emitterRadius = 0.34
            let ps = ParticleKit.system(spec)
            emitterNode.addParticleSystem(ps); emitters = [(ps, 46)]
            emitterNode.position = v3(0, 0.55, 0)
        case "crystals", "precipitate":
            var spec = ParticleKit.Spec()
            spec.birthRate = 34; spec.lifeSpan = 1.9; spec.velocity = 0.42
            spec.direction = SCNVector3(0, -1, 0); spec.spreading = 24
            spec.size = 0.10; spec.image = ParticleKit.crystal()
            spec.color = uiColor(0xFFFFFF, alpha: 0.95)
            spec.emitterRadius = 0.36
            let ps = ParticleKit.system(spec)
            emitterNode.addParticleSystem(ps); emitters = [(ps, 34)]
            emitterNode.position = v3(0, 1.85, 0)
        case "sparks":
            var spec = ParticleKit.Spec()
            spec.birthRate = 60; spec.lifeSpan = 0.8; spec.velocity = 1.25
            spec.spreading = 55; spec.size = 0.09
            spec.image = ParticleKit.spark()
            spec.color = uiColor(0xFDBA74, alpha: 0.95)
            spec.blend = .additive; spec.emitterRadius = 0.28
            spec.acceleration = SCNVector3(0, -1.4, 0)
            let ps = ParticleKit.system(spec)
            emitterNode.addParticleSystem(ps); emitters = [(ps, 60)]
            emitterNode.position = v3(0, 1.15, 0.3)
        case "mist":
            var spec = ParticleKit.Spec()
            spec.birthRate = 30; spec.lifeSpan = 2.4; spec.velocity = 0.5
            spec.spreading = 30; spec.size = 0.30
            spec.color = uiColor(0xE2E8F0, alpha: 0.35)
            spec.emitterRadius = 0.30
            let ps = ParticleKit.system(spec)
            emitterNode.addParticleSystem(ps); emitters = [(ps, 30)]
        default: // flow
            var spec = ParticleKit.Spec()
            spec.birthRate = 36; spec.lifeSpan = 1.7; spec.velocity = 0.75
            spec.size = 0.09; spec.color = uiColor(accent, alpha: 0.9)
            spec.blend = .additive; spec.emitterRadius = 0.32
            let ps = ParticleKit.system(spec)
            emitterNode.addParticleSystem(ps); emitters = [(ps, 36)]
            emitterNode.position = v3(0, 1.45, 0.3)
        }

        return Unit(node: group, label: label, glow: glow,
                    glowMaterial: glowMat, emitters: emitters,
                    liquid: liquid, fan: fan, product: product, x: x,
                    kind: kind)
    }

    // MARK: 动画 tick（弹簧生成 / 粒子 / 流动 / 跟随镜头）

    /// 临界阻尼附近的弹簧积分：丝滑升起 + 轻微过冲，60fps 下稳定
    private func spring(_ value: inout Double, _ velocity: inout Double,
                        target: Double, dt: Double) {
        let stiffness = 72.0
        let damping = 13.5
        let steps = max(1, Int(dt / 0.008))
        let h = dt / Double(steps)
        for _ in 0..<steps {
            let force = stiffness * (target - value) - damping * velocity
            velocity += force * h
            value += velocity * h
        }
        if abs(target - value) < 0.0005, abs(velocity) < 0.001 {
            value = target; velocity = 0
        }
    }

    override func tick(time: Double, dt: Double) {
        guard dt > 0 else { return }
        let particleScale = RenderSettings.shared.particleScale
        let current = currentIndex
        for i in units.indices {
            let target = min(max(progress - Double(i) + 1, 0), 1)
            var reveal = units[i].reveal
            var velocity = units[i].velocity
            spring(&reveal, &velocity, target: target, dt: dt)
            units[i].reveal = reveal
            units[i].velocity = velocity
            let r = units[i].reveal
            let clamped = min(max(r, 0), 1.08)
            let scale = max(0.001, 0.25 + 0.75 * clamped)
            units[i].node.scale = v3(scale, scale, scale)
            units[i].node.opacity = CGFloat(min(max(r, 0), 1))
            units[i].node.position.y = Float(-1.45 - (1 - min(max(r, 0), 1)) * 0.55)
            units[i].node.isHidden = r < 0.01
            // 当前步恒定辉光（无圆环脉冲/闪烁），随生成进度平滑淡入
            let isCurrent = i == current && r > 0.55
            let glowAlpha = isCurrent ? 0.42 * min(max((r - 0.55) / 0.45, 0), 1) : 0
            units[i].glowMaterial.transparency = CGFloat(glowAlpha)
            units[i].glow.scale = v3(1, 1, 1)
            // 液位随进料量变化
            if let liquid = units[i].liquid {
                let level = 0.45 + 0.75 * params.feed
                liquid.scale = v3(1, level, 1)
            }
            // 搅拌/叶轮旋转随进料与播放状态
            if let fan = units[i].fan, r > 0.4 {
                let speed = (playing ? 2.6 : 0.7) * (0.4 + params.feed)
                if units[i].kind == "compressor" {
                    fan.eulerAngles.z += Float(dt * speed * 1.8)
                } else {
                    fan.eulerAngles.y += Float(dt * speed)
                }
            }
            // 产物堆随当前步推进长大
            if let product = units[i].product {
                let grown = i < current ? 1.0
                    : (i == current ? 0.35 + 0.65 * min(max(progress
                        - Double(i) + 0.5, 0), 1) : 0.001)
                let ps = max(0.001, grown * min(max(r, 0), 1))
                product.scale = v3(ps, ps, ps)
            }
            // 现象粒子：当前步最强，已完成步弱维持，未生成步关闭；
            // 温度/进料/压力调制强度，画质档与发烫自动缩放
            let intensity: Double
            if r < 0.55 {
                intensity = 0
            } else if i == current {
                intensity = (playing ? 1.0 : 0.72)
                    * (0.45 + 0.75 * params.temperature)
                    * (0.5 + 0.8 * params.feed)
                    * (0.8 + 0.4 * params.pressure)
            } else if i < current {
                intensity = 0.30 * (0.5 + params.feed)
            } else {
                intensity = 0
            }
            for (system, base) in units[i].emitters {
                system.birthRate = base * CGFloat(particleScale * intensity)
            }
        }
        // 管路随下游装置生成而长出
        for i in pipes.indices {
            let target = min(max(progress - Double(i), 0), 1)
            var reveal = pipes[i].reveal
            var velocity = pipes[i].velocity
            spring(&reveal, &velocity, target: target, dt: dt)
            pipes[i].reveal = reveal
            pipes[i].velocity = velocity
            let r = min(max(pipes[i].reveal, 0), 1)
            pipes[i].node.opacity = CGFloat(r)
            pipes[i].node.scale = SCNVector3(
                pipes[i].baseScale.x * Float(max(r, 0.001)),
                pipes[i].baseScale.y,
                pipes[i].baseScale.z * Float(max(r, 0.001)))
            pipes[i].node.isHidden = r < 0.02
            if let valve = pipes[i].valve {
                let vs = max(0.001, r)
                valve.scale = v3(vs, vs, vs)
                valve.eulerAngles.y += Float(dt * (playing ? 0.8 : 0.15))
            }
        }
        // 进料粒子沿管流动（数量按画质档削减）
        let visibleRatio = min(max(particleScale, 0.2), 1)
        for (index, dot) in flowDots.enumerated() {
            let pipe = pipes[dot.pipe]
            let allowed = Double(index % 5) / 5 < visibleRatio
            let active = pipe.reveal > 0.55 && allowed
                && params.feed > 0.03
            dot.node.isHidden = !active
            guard active else { continue }
            let speed = (playing ? 0.34 : 0.14) * (0.4 + 1.1 * params.feed)
            let t = (time * speed + dot.offset)
                .truncatingRemainder(dividingBy: 1)
            let pos = pipe.from + (pipe.to - pipe.from) * t
            dot.node.position = v3(pos.x, pos.y + 0.05 * sin(t * .pi), pos.z)
            let s = 0.8 + 0.5 * params.pressure
            dot.node.scale = v3(s, s, s)
        }
        // 跟随镜头：世界平滑滑动使当前装置居中（不与手势旋转冲突）
        let targetX = follow && !units.isEmpty
            ? -units[current].x * 0.52 : 0
        worldTargetX += (targetX - worldTargetX) * min(1, dt * 3.2)
        world.position.x = Float(worldTargetX)
    }
}

// MARK: - SwiftUI 封装（离屏暂停 + 画质帧率/抗锯齿同步）

private final class IndustrialViewCoordinator: NSObject {
    var controller: IndustrialSceneController?
    var themeID: String?
}

private struct IndustrialScene3DView: UIViewRepresentable {
    var theme: IndustrialTheme
    var progress: Double
    var playing: Bool
    var params: IndustrialParams
    var showLabels: Bool
    var follow: Bool
    var autoRotate: Bool
    var resetToken: Int
    var isActive: Bool

    func makeCoordinator() -> IndustrialViewCoordinator {
        IndustrialViewCoordinator()
    }
    func makeUIView(context: Context) -> SCNView {
        let controller = IndustrialSceneController(theme: theme)
        context.coordinator.controller = controller
        context.coordinator.themeID = theme.id
        let view = SCNView()
        Chem3D.configure(view, stage: controller.stage, interactive: true)
        view.delegate = controller
        return view
    }
    func updateUIView(_ view: SCNView, context: Context) {
        var controller = context.coordinator.controller
        if controller == nil || context.coordinator.themeID != theme.id {
            controller = IndustrialSceneController(theme: theme)
            context.coordinator.controller = controller
            context.coordinator.themeID = theme.id
            Chem3D.configure(view, stage: controller!.stage, interactive: true)
            view.delegate = controller
        }
        guard let controller else { return }
        controller.autoRotate = autoRotate
        controller.apply(progress: progress, playing: playing, params: params,
                         showLabels: showLabels, follow: follow)
        controller.applyCamera(zoom: 1, resetToken: resetToken)
        // 画质档联动防发烫：帧率上限 + 抗锯齿随档位/温度实时同步
        // 红线硬封顶：60fps / MSAA ≤2x（与 Chem3D.configure 一致）
        view.preferredFramesPerSecond = min(
            RenderSettings.shared.effectiveFPS, 60)
        view.antialiasingMode = RenderSettings.shared.antialiasingCap >= 2
            ? .multisampling2X : .none
        view.isPlaying = isActive
        view.rendersContinuously = isActive
    }
    static func dismantleUIView(_ view: SCNView,
                                coordinator: IndustrialViewCoordinator) {
        view.isPlaying = false
        view.rendersContinuously = false
        view.delegate = nil
        view.scene = nil
        view.pointOfView = nil
        coordinator.controller = nil
    }
}

// MARK: - 播放器（3D + 控制 + 下方全过程解析区）

struct IndustrialPlayerView: View {
    var theme: IndustrialTheme
    /// 父级可用宽度（iPad 横屏宽窗并排判定；0=上下排）
    var availableWidth: CGFloat = 0
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    @ObservedObject private var render = RenderSettings.shared
    @State private var progress: Double = 0
    @State private var playing = false
    @State private var speed: Double = 1
    @State private var params = IndustrialParams()
    @State private var showLabels = true
    @State private var follow = true
    @State private var autoRotate = false
    @State private var resetToken = 0
    @State private var isActive = false
    @State private var fullscreen = false

    private var steps: [IndustrialStep] { theme.steps }
    private var currentIndex: Int {
        min(max(Int(progress.rounded()), 0), max(steps.count - 1, 0))
    }
    private var currentStep: IndustrialStep? {
        steps.indices.contains(currentIndex) ? steps[currentIndex] : nil
    }
    private var relativeRate: Double {
        (0.45 + 1.3 * params.temperature) * (0.55 + 0.9 * params.feed)
            * (0.8 + 0.45 * params.pressure)
    }

    var body: some View {
        // iPad 横屏宽窗：舞台+控制左侧，解析贴右侧；其余保持上下排
        Group {
        if sizeClass == .regular, availableWidth >= 980 {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 14) {
                    sceneCard
                    controlCard
                }
                .frame(maxWidth: .infinity)
                analysisSection.frame(width: 420)
            }
        } else {
            VStack(alignment: .leading, spacing: 14) {
                sceneCard
                controlCard
                analysisSection
            }
        }
        }
        .onAppear { isActive = true }
        .onDisappear { isActive = false; playing = false }
        .fullScreenCover(isPresented: $fullscreen) { fullscreenView }
        .task(id: playing) {
            guard playing else { return }
            var last = Date()
            while playing && !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 16_666_667)
                let now = Date()
                let dt = min(now.timeIntervalSince(last), 0.05)
                last = now
                guard playing else { break }
                progress += dt * speed / 2.8
                if progress >= Double(max(steps.count - 1, 0)) {
                    progress = Double(max(steps.count - 1, 0))
                    playing = false
                }
            }
        }
    }

    /// 3D 下方/右侧全过程详情解析区（仪器作用/操作/现象/产物/方程式
    /// + examAngles 考场视角），与 3D 当前步同步、点卡跳步
    private var analysisSection: some View {
            ProcessAnalysisSection(
                steps: steps.map(\.analysis),
                examAngles: theme.resolvedExamAngles,
                currentStep: currentIndex,
                onSelectStep: { index in
                    playing = false
                    withAnimation(.spring(response: 0.55,
                                          dampingFraction: 0.82)) {
                        progress = Double(index)
                    }
                })
    }

    private var sceneCard: some View {
        ZStack(alignment: .topLeading) {
            IndustrialScene3DView(
                theme: theme, progress: progress, playing: playing,
                params: params, showLabels: showLabels, follow: follow,
                autoRotate: autoRotate, resetToken: resetToken,
                isActive: isActive && scenePhase == .active && !fullscreen)
                .frame(height: sizeClass == .regular ? 580 : 392)
            VStack(alignment: .leading, spacing: 4) {
                Text("\(theme.title) · 3D 全过程")
                    .font(.headline).foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Text("装置逐步生成 · 拖动旋转 · 双指缩放 · 模型内仅简标")
                    .font(.caption.weight(.semibold)).foregroundStyle(Theme.mint)
            }
            .padding(14)
            .background(.black.opacity(0.35),
                        in: RoundedRectangle(cornerRadius: 14,
                                             style: .continuous))
            .padding(10)
            .allowsHitTesting(false)
            VStack {
                Spacer()
                HStack(spacing: 8) {
                    if let step = currentStep {
                        Text("步骤 \(currentIndex + 1)/\(steps.count) · \(step.title)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.amber)
                            .lineLimit(1).minimumScaleFactor(0.75)
                    }
                    Spacer(minLength: 4)
                    Text("\(render.quality.rawValue)画质 · 目标 \(render.effectiveFPS)fps")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(1)
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(.black.opacity(0.35),
                            in: RoundedRectangle(cornerRadius: 12,
                                                 style: .continuous))
                .padding(10)
                .allowsHitTesting(false)
            }
        }
        .background(LinearGradient(
            colors: [Color(red: 0.01, green: 0.09, blue: 0.12),
                     Color(red: 0.05, green: 0.16, blue: 0.14)],
            startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
            .stroke(Theme.teal.opacity(0.35), lineWidth: 1))
        .animation(.spring(response: 0.45, dampingFraction: 0.85),
                   value: currentIndex)
    }

    private var controlCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            // 步进进度（可拖动 scrub，装置弹簧跟随）
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Label("全过程进度", systemImage: "play.rectangle.fill")
                        .font(.headline).foregroundStyle(Theme.teal)
                    Spacer()
                    Text(steps.isEmpty ? "—"
                         : "第 \(currentIndex + 1) / \(steps.count) 步")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.secondary)
                }
                if steps.count > 1 {
                    Slider(value: $progress,
                           in: 0...Double(steps.count - 1),
                           onEditingChanged: { editing in
                               // 手动拖动时暂停自动播放，避免打架
                               if editing { playing = false }
                           })
                        .tint(Theme.teal)
                        .frame(minHeight: 36)
                        .accessibilityLabel("全过程进度")
                    HStack {
                        ForEach(Array(steps.enumerated()), id: \.element.id) { i, _ in
                            Circle()
                                .fill(i <= currentIndex
                                      ? Theme.teal : Color.secondary.opacity(0.3))
                                .frame(width: i == currentIndex ? 11 : 8,
                                       height: i == currentIndex ? 11 : 8)
                                .scaleEffect(i == currentIndex ? 1.15 : 1)
                            if i < steps.count - 1 { Spacer() }
                        }
                    }
                    .animation(.spring(response: 0.4, dampingFraction: 0.7),
                               value: currentIndex)
                }
            }
            // 播放控制
            HStack(spacing: 10) {
                Button {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
                        if !playing,
                           progress >= Double(max(steps.count - 1, 0)) {
                            progress = 0
                        }
                        playing.toggle()
                    }
                } label: {
                    Label(playing ? "暂停" : "播放全过程",
                          systemImage: playing ? "pause.fill" : "play.fill")
                        .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Theme.heroGradient, in: Capsule())
                }
                .buttonStyle(PressableStyle(scale: 0.96))
                .accessibilityLabel(playing ? "暂停播放" : "播放全过程")
            }
            ControlChipGrid {
                ControlChip(title: "上一步", icon: "chevron.left") {
                    playing = false
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) {
                        progress = Double(max(currentIndex - 1, 0))
                    }
                }
                ControlChip(title: "下一步", icon: "chevron.right") {
                    playing = false
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) {
                        progress = Double(min(currentIndex + 1,
                                              max(steps.count - 1, 0)))
                    }
                }
                ControlChip(title: "从头生成", icon: "arrow.counterclockwise") {
                    playing = false
                    withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) {
                        progress = 0
                    }
                }
                ControlChip(title: "全屏横屏",
                            icon: "arrow.up.left.and.arrow.down.right") {
                    fullscreen = true
                }
            }
            // 调速
            VStack(alignment: .leading, spacing: 6) {
                Text("播放速度").font(.subheadline.weight(.semibold))
                Picker("播放速度", selection: $speed) {
                    Text("0.5×").tag(0.5)
                    Text("1×").tag(1.0)
                    Text("1.5×").tag(1.5)
                    Text("2×").tag(2.0)
                }
                .pickerStyle(.segmented)
                .frame(minHeight: 44)
            }
            // 参数调节（实时驱动粒子/液位/流动/辉光）
            ParamSliderRow(title: "温度（反应强度）",
                           value: $params.temperature, range: 0...1,
                           valueText: "\(Int(params.temperature * 100))%")
            ParamSliderRow(title: "进料量（液位与流动）",
                           value: $params.feed, range: 0...1,
                           valueText: "\(Int(params.feed * 100))%")
            ParamSliderRow(title: "压力（平衡与密度）",
                           value: $params.pressure, range: 0...1,
                           valueText: "\(Int(params.pressure * 100))%")
            ReadoutGrid(items: [
                ("相对速率估算", String(format: "%.1f×", relativeRate)),
                ("当前装置", currentStep?.apparatus.isEmpty == false
                    ? currentStep!.apparatus : (currentStep?.title ?? "—")),
                ("画质 / 目标帧率", "\(render.quality.rawValue) · \(render.effectiveFPS)fps"),
                ("粒子负载", "\(Int(render.particleScale * 100))%"),
            ])
            if !render.thermalNote.isEmpty {
                Label(render.thermalNote, systemImage: chemSymbol("thermometer.sun.fill"))
                    .font(.footnote.weight(.semibold)).foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            // 显示与画质
            ControlChipGrid {
                ControlChip(title: "装置简标", icon: "textformat",
                            isOn: showLabels) { showLabels.toggle() }
                ControlChip(title: "镜头跟随", icon: "video.fill",
                            isOn: follow) { follow.toggle() }
                ControlChip(title: "自动旋转",
                            icon: "arrow.triangle.2.circlepath",
                            isOn: autoRotate) { autoRotate.toggle() }
                ControlChip(title: "复位视角", icon: "scope") {
                    resetToken += 1
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("画质档（防发烫联动）")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(render.quality.note)
                        .font(.caption).foregroundStyle(.secondary)
                        .lineLimit(1).minimumScaleFactor(0.75)
                }
                Picker("画质档", selection: $render.quality) {
                    ForEach(RenderQuality.allCases, id: \.self) { quality in
                        Text(quality.rawValue).tag(quality)
                    }
                }
                .pickerStyle(.segmented)
                .frame(minHeight: 44)
            }
        }
        .chemCard()
    }

    private var fullscreenView: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            IndustrialScene3DView(
                theme: theme, progress: progress, playing: playing,
                params: params, showLabels: showLabels, follow: follow,
                autoRotate: autoRotate, resetToken: resetToken,
                isActive: scenePhase == .active)
                .ignoresSafeArea()
            VStack {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(theme.title).font(.headline).foregroundStyle(.white)
                        if let step = currentStep {
                            Text("步骤 \(currentIndex + 1)/\(steps.count)：\(step.title)")
                                .font(.subheadline).foregroundStyle(Theme.mint)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(14)
                    .background(.black.opacity(0.45),
                                in: RoundedRectangle(cornerRadius: 14,
                                                     style: .continuous))
                    Spacer()
                    Button {
                        fullscreen = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title).foregroundStyle(.white)
                            .frame(width: 52, height: 52)
                            .contentShape(Circle())
                    }
                    .accessibilityLabel("退出全屏")
                }
                Spacer()
                HStack(spacing: 12) {
                    fullscreenButton(icon: "chevron.left", label: "上一步") {
                        playing = false
                        progress = Double(max(currentIndex - 1, 0))
                    }
                    fullscreenButton(
                        icon: playing ? "pause.fill" : "play.fill",
                        label: playing ? "暂停" : "播放") {
                        if !playing,
                           progress >= Double(max(steps.count - 1, 0)) {
                            progress = 0
                        }
                        playing.toggle()
                    }
                    fullscreenButton(icon: "chevron.right", label: "下一步") {
                        playing = false
                        progress = Double(min(currentIndex + 1,
                                              max(steps.count - 1, 0)))
                    }
                }
                .padding(.bottom, 18)
            }
            .padding()
        }
        .onAppear { Orientation.request(.landscape) }
        .onDisappear { Orientation.request(.portrait) }
    }

    private func fullscreenButton(icon: String, label: String,
                                  action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title3.weight(.bold)).foregroundStyle(.white)
                .frame(width: 58, height: 58)
                .background(.black.opacity(0.45), in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.35), lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(PressableStyle(scale: 0.92))
        .accessibilityLabel(label)
    }
}
