import SwiftUI
import SceneKit
import UIKit

// MARK: - 3D / DIY / 例题 / 考场解析 接口层（集成线替换点）
//
// 本文件是骨架线与 3D 线、DIY 线、例题线之间的协议边界：
// - 实验/模型详情只调用 PhysSceneView(sceneKind:params:)，不关心内部实现；
// - 3D 线接入时替换 PhysSceneFactory.makeScene 的场景构建（真 3D PBR、
//   步骤自动化、宏观↔微观双视角），调用方零改动；
// - DIY 线替换 PhysDIYSectionView 的内部交互（选器材槽位/选错后果/纠错），
//   入参保持 (experimentTitle, apparatus)；
// - 例题线实现 PhysExampleProviding 按 exampleIds 取真相关例题，
//   替换 SampleExampleProvider，PhysExampleSectionView 判分/揭晓逻辑不变；
// - 考场解析线把 Experiment.examPoints 扩为结构化五段后，
//   替换 PhysExamAnalysisSectionView 的渲染，入参保持 points 数组。
// 当前实现不是空壳：SceneKit 真场景可旋转缩放、带动画与参数联动；
// DIY 可选器材并校验；例题可点选判分、提交后揭晓解析。

/// 3D 场景标识：与 phys-data.json 的 sceneKind 字段一一对应，未知值回退 generic。
enum PhysSceneKind: String, CaseIterable {
    case pendulum        // 单摆/振动
    case projectile      // 平抛/抛体
    case incline         // 斜面/连接体
    case circular        // 圆周运动
    case orbit           // 天体轨道
    case electricField   // 电场/点电荷
    case circuit         // 电路/电子流
    case magneticField   // 磁场/洛伦兹力
    case compositeField  // 复合场
    case wave            // 机械波/光波
    case generic         // 通用原子轨道

    init(rawOrGeneric raw: String) {
        self = PhysSceneKind(rawValue: raw) ?? .generic
    }

    var title: String {
        switch self {
        case .pendulum: return "单摆振动"
        case .projectile: return "抛体运动"
        case .incline: return "斜面运动"
        case .circular: return "圆周运动"
        case .orbit: return "天体轨道"
        case .electricField: return "电场分布"
        case .circuit: return "电路与电子流"
        case .magneticField: return "磁场中粒子运动"
        case .compositeField: return "复合场偏转"
        case .wave: return "波动传播"
        case .generic: return "微观结构"
        }
    }
}

/// 场景可调参数：详情页滑杆/开关绑定后传入，场景据此重建或调速。
struct PhysSceneParams: Equatable {
    /// 振幅/强度倍率 0.3...2.0
    var amplitude: Double = 1.0
    /// 动画速度倍率 0.2...2.5
    var speed: Double = 1.0
    /// 矢量（力/场强方向）开关
    var showVectors: Bool = true
    /// 微观视角（电子流/粒子层）与宏观视角切换，电学双层核心开关
    var microView: Bool = false
}

/// 场景工厂协议：3D 线实现此协议即可整体替换场景质量。
protocol PhysSceneProviding {
    func makeScene(kind: PhysSceneKind, params: PhysSceneParams) -> SCNScene
}

/// 3D 舞台视图：深色 CG 舞台恒定（不随外观洗白），可拖动旋转、双指缩放。
struct PhysSceneView: View {
    var sceneKind: PhysSceneKind
    var params: PhysSceneParams = PhysSceneParams()
    var height: CGFloat = 300

    init(sceneKind: PhysSceneKind, params: PhysSceneParams = PhysSceneParams(),
         height: CGFloat = 300) {
        self.sceneKind = sceneKind
        self.params = params
        self.height = height
    }

    /// 数据层字符串标识直达（详情页常用）
    init(sceneKind raw: String, params: PhysSceneParams = PhysSceneParams(),
         height: CGFloat = 300) {
        self.init(sceneKind: PhysSceneKind(rawOrGeneric: raw),
                  params: params, height: height)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            SceneKitStage(kind: sceneKind, params: params)
            HStack(spacing: 6) {
                Image(systemName: "rotate.3d")
                Text(sceneKind.title)
                if params.microView {
                    Text("微观视角")
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Theme.sky.opacity(0.35), in: Capsule())
                }
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(.ultraThinMaterial, in: Capsule())
            .padding(10)
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .stroke(Theme.cardStroke, lineWidth: 1))
        .accessibilityLabel("\(sceneKind.title)三维演示，可拖动旋转")
    }
}

/// SceneKit 桥接：kind/params 变化时重建场景（滑杆松手后由调用方提交参数）。
private struct SceneKitStage: UIViewRepresentable {
    var kind: PhysSceneKind
    var params: PhysSceneParams

    final class Coordinator {
        var lastKey = ""
    }
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.allowsCameraControl = true
        view.autoenablesDefaultLighting = false
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60   // 60fps 封顶防发烫（化境红线）
        view.backgroundColor = UIColor(red: 0.02, green: 0.05, blue: 0.13, alpha: 1)
        view.scene = PhysSceneFactory().makeScene(kind: kind, params: params)
        context.coordinator.lastKey = key
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        guard context.coordinator.lastKey != key else { return }
        context.coordinator.lastKey = key
        view.scene = PhysSceneFactory().makeScene(kind: kind, params: params)
    }

    private var key: String {
        "\(kind.rawValue)-\(params.amplitude)-\(params.speed)-\(params.showVectors)-\(params.microView)"
    }
}

// MARK: - 场景工厂（骨架实现：程序化 SceneKit 真场景，3D 线在此升级质感）

struct PhysSceneFactory: PhysSceneProviding {
    func makeScene(kind: PhysSceneKind, params: PhysSceneParams) -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = UIColor(red: 0.02, green: 0.05, blue: 0.13, alpha: 1)
        addStage(to: scene)
        switch kind {
        case .pendulum: buildPendulum(scene, params)
        case .projectile: buildProjectile(scene, params)
        case .incline: buildIncline(scene, params)
        case .circular: buildCircular(scene, params)
        case .orbit: buildOrbit(scene, params)
        case .electricField: buildElectricField(scene, params)
        case .circuit: buildCircuit(scene, params)
        case .magneticField: buildMagneticField(scene, params)
        case .compositeField: buildCompositeField(scene, params)
        case .wave: buildWave(scene, params)
        case .generic: buildGeneric(scene, params)
        }
        return scene
    }

    // MARK: 舞台与材质工具

    private func addStage(to scene: SCNScene) {
        let camera = SCNNode()
        camera.camera = SCNCamera()
        camera.camera?.fieldOfView = 42
        camera.position = SCNVector3(0, 2.6, 9.5)
        camera.look(at: SCNVector3(0, 0.2, 0))
        scene.rootNode.addChildNode(camera)

        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .directional
        key.light?.intensity = 900
        key.position = SCNVector3(4, 7, 6)
        key.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(key)

        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .ambient
        fill.light?.intensity = 320
        fill.light?.color = UIColor(red: 0.55, green: 0.70, blue: 1.0, alpha: 1)
        scene.rootNode.addChildNode(fill)

        // 台面圆盘（深蓝金属质感，接住光影、不白曝光）
        let disc = SCNNode(geometry: SCNCylinder(radius: 3.6, height: 0.14))
        disc.geometry?.firstMaterial = material(
            UIColor(red: 0.05, green: 0.13, blue: 0.30, alpha: 1),
            roughness: 0.35, metalness: 0.55)
        disc.position = SCNVector3(0, -2.25, 0)
        scene.rootNode.addChildNode(disc)
    }

    private func material(_ color: UIColor, roughness: CGFloat = 0.4,
                          metalness: CGFloat = 0.2,
                          emission: UIColor? = nil) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = color
        m.roughness.contents = roughness
        m.metalness.contents = metalness
        if let emission { m.emission.contents = emission }
        return m
    }

    private func ball(radius: CGFloat, color: UIColor,
                      emission: UIColor? = nil) -> SCNNode {
        let n = SCNNode(geometry: SCNSphere(radius: radius))
        n.geometry?.firstMaterial = material(color, roughness: 0.25,
                                             metalness: 0.35, emission: emission)
        return n
    }

    private func box(w: CGFloat, h: CGFloat, d: CGFloat, color: UIColor) -> SCNNode {
        let n = SCNNode(geometry: SCNBox(width: w, height: h, length: d,
                                         chamferRadius: 0.04))
        n.geometry?.firstMaterial = material(color, roughness: 0.45, metalness: 0.3)
        return n
    }

    /// 两点之间的圆柱杆（摆线/支架/导线）
    private func rod(from a: SCNVector3, to b: SCNVector3,
                     radius: CGFloat, color: UIColor) -> SCNNode {
        let dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z
        let len = sqrt(dx * dx + dy * dy + dz * dz)
        let n = SCNNode(geometry: SCNCylinder(radius: radius, height: CGFloat(len)))
        n.geometry?.firstMaterial = material(color, roughness: 0.35, metalness: 0.6)
        n.position = SCNVector3((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2)
        n.look(at: b, up: SCNVector3(0, 1, 0), localFront: SCNVector3(0, 1, 0))
        return n
    }

    /// 矢量箭头（力/场强方向）：杆 + 锥头
    private func arrow(from a: SCNVector3, direction: SCNVector3,
                       length: Float, color: UIColor) -> SCNNode {
        let group = SCNNode()
        let tip = SCNVector3(a.x + direction.x * length,
                             a.y + direction.y * length,
                             a.z + direction.z * length)
        group.addChildNode(rod(from: a, to: tip, radius: 0.035, color: color))
        let cone = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: 0.11, height: 0.32))
        cone.geometry?.firstMaterial = material(color, roughness: 0.3, metalness: 0.2,
                                                emission: color.withAlphaComponent(0.35))
        cone.position = tip
        cone.look(at: SCNVector3(tip.x + direction.x, tip.y + direction.y, tip.z + direction.z),
                  up: SCNVector3(0, 1, 0), localFront: SCNVector3(0, 1, 0))
        group.addChildNode(cone)
        return group
    }

    private var amber: UIColor { UIColor(red: 1.0, green: 0.66, blue: 0.18, alpha: 1) }
    private var sky: UIColor { UIColor(red: 0.30, green: 0.78, blue: 1.0, alpha: 1) }
    private var blue: UIColor { UIColor(red: 0.15, green: 0.45, blue: 1.0, alpha: 1) }
    private var red: UIColor { UIColor(red: 1.0, green: 0.35, blue: 0.35, alpha: 1) }
    private var green: UIColor { UIColor(red: 0.25, green: 0.90, blue: 0.55, alpha: 1) }
    private var steel: UIColor { UIColor(red: 0.72, green: 0.78, blue: 0.88, alpha: 1) }

    // MARK: 各场景

    private func buildPendulum(_ scene: SCNScene, _ p: PhysSceneParams) {
        let pivot = SCNNode()
        pivot.position = SCNVector3(0, 2.5, 0)
        scene.rootNode.addChildNode(pivot)
        // 支架
        scene.rootNode.addChildNode(rod(from: SCNVector3(-2.4, -2.1, 0),
                                        to: SCNVector3(-2.4, 2.6, 0), radius: 0.07, color: steel))
        scene.rootNode.addChildNode(rod(from: SCNVector3(-2.4, 2.6, 0),
                                        to: SCNVector3(0.6, 2.6, 0), radius: 0.07, color: steel))
        let length: Float = 3.4
        pivot.addChildNode(rod(from: SCNVector3(0, 0, 0),
                               to: SCNVector3(0, -length, 0), radius: 0.025, color: steel))
        let bob = ball(radius: 0.42, color: amber, emission: amber.withAlphaComponent(0.25))
        bob.position = SCNVector3(0, -length, 0)
        pivot.addChildNode(bob)
        if p.showVectors {
            pivot.addChildNode(arrow(from: SCNVector3(0, -length, 0),
                                     direction: SCNVector3(0, -1, 0),
                                     length: 0.9, color: red))          // 重力
            pivot.addChildNode(arrow(from: SCNVector3(0, -length, 0),
                                     direction: SCNVector3(0, 1, 0),
                                     length: 0.7, color: green))        // 拉力
        }
        let swing = CGFloat(0.55 * p.amplitude)
        let half = 1.1 / max(p.speed, 0.1)
        let forth = SCNAction.rotateBy(x: 0, y: 0, z: swing, duration: half)
        forth.timingMode = .easeInEaseOut
        let back = SCNAction.rotateBy(x: 0, y: 0, z: -2 * swing, duration: half * 2)
        back.timingMode = .easeInEaseOut
        let forth2 = SCNAction.rotateBy(x: 0, y: 0, z: swing, duration: half)
        forth2.timingMode = .easeInEaseOut
        pivot.runAction(.repeatForever(.sequence([forth, back, forth2])))
    }

    private func buildProjectile(_ scene: SCNScene, _ p: PhysSceneParams) {
        // 发射台 + 轨迹点 + 飞行小球
        let platform = box(w: 1.1, h: 1.6, d: 1.1, color: blue)
        platform.position = SCNVector3(-2.9, -1.3, 0)
        scene.rootNode.addChildNode(platform)
        let amp = Float(p.amplitude)
        for i in 0...16 {
            let t = Float(i) / 16
            let dot = ball(radius: 0.055, color: sky, emission: sky.withAlphaComponent(0.5))
            dot.position = SCNVector3(-2.9 + 5.8 * t, -0.45 + 2.6 * amp * t - 2.6 * amp * t * t, 0)
            scene.rootNode.addChildNode(dot)
        }
        let ballNode = ball(radius: 0.30, color: amber, emission: amber.withAlphaComponent(0.3))
        scene.rootNode.addChildNode(ballNode)
        let dur = 2.2 / max(p.speed, 0.1)
        let fly = SCNAction.customAction(duration: dur) { node, elapsed in
            let t = Float(elapsed) / Float(dur)
            node.position = SCNVector3(-2.9 + 5.8 * t,
                                       -0.45 + 2.6 * amp * t - 2.6 * amp * t * t, 0)
        }
        ballNode.runAction(.repeatForever(.sequence([fly, .wait(duration: 0.35)])))
        if p.showVectors {
            scene.rootNode.addChildNode(arrow(from: SCNVector3(-2.9, -0.45, 0),
                                              direction: SCNVector3(1, 0, 0),
                                              length: 1.2, color: green))   // v₀ 水平
            scene.rootNode.addChildNode(arrow(from: SCNVector3(0, 0.9, 0),
                                              direction: SCNVector3(0, -1, 0),
                                              length: 0.9, color: red))     // g 竖直
        }
    }

    private func buildIncline(_ scene: SCNScene, _ p: PhysSceneParams) {
        let wedge = box(w: 4.6, h: 0.28, d: 2.0, color: blue)
        wedge.position = SCNVector3(0, -0.7, 0)
        wedge.eulerAngles.z = -0.42
        scene.rootNode.addChildNode(wedge)
        let support = box(w: 0.3, h: 1.9, d: 1.8, color: steel)
        support.position = SCNVector3(-1.95, -1.2, 0)
        scene.rootNode.addChildNode(support)
        let block = box(w: 0.85, h: 0.85, d: 0.85, color: amber)
        scene.rootNode.addChildNode(block)
        let dur = 2.4 / max(p.speed, 0.1)
        let slide = SCNAction.customAction(duration: dur) { node, elapsed in
            let t = Float(elapsed) / Float(dur)
            let s = t * t                       // 匀加速下滑（位移∝t²）
            node.position = SCNVector3(-1.85 + 3.7 * s, 0.62 - 1.68 * s, 0)
            node.eulerAngles.z = -0.42
        }
        block.runAction(.repeatForever(.sequence([slide, .wait(duration: 0.4)])))
        if p.showVectors {
            scene.rootNode.addChildNode(arrow(from: SCNVector3(-1.0, 0.75, 0),
                                              direction: SCNVector3(0, -1, 0),
                                              length: 1.0, color: red))     // 重力
            scene.rootNode.addChildNode(arrow(from: SCNVector3(-1.0, 0.35, 0),
                                              direction: SCNVector3(-0.41, 0.91, 0),
                                              length: 0.85, color: green))  // 支持力
        }
    }

    private func buildCircular(_ scene: SCNScene, _ p: PhysSceneParams) {
        let ring = SCNNode(geometry: SCNTorus(ringRadius: 2.1, pipeRadius: 0.07))
        ring.geometry?.firstMaterial = material(steel, roughness: 0.3, metalness: 0.7)
        ring.position = SCNVector3(0, 0.1, 0)
        scene.rootNode.addChildNode(ring)
        let pivot = SCNNode()
        pivot.position = SCNVector3(0, 0.1, 0)
        scene.rootNode.addChildNode(pivot)
        let bob = ball(radius: 0.36, color: amber, emission: amber.withAlphaComponent(0.3))
        bob.position = SCNVector3(2.1, 0, 0)
        pivot.addChildNode(bob)
        pivot.addChildNode(rod(from: SCNVector3(0, 0, 0), to: SCNVector3(2.1, 0, 0),
                               radius: 0.03, color: steel))
        let spin = SCNAction.rotateBy(x: 0, y: 0, z: .pi * 2,
                                      duration: 2.6 / max(p.speed, 0.1))
        pivot.runAction(.repeatForever(spin))
        if p.showVectors {
            scene.rootNode.addChildNode(arrow(from: SCNVector3(2.1, 0.1, 0),
                                              direction: SCNVector3(0, 1, 0),
                                              length: 1.0, color: green))   // 切向速度
            scene.rootNode.addChildNode(arrow(from: SCNVector3(2.1, 0.1, 0),
                                              direction: SCNVector3(-1, 0, 0),
                                              length: 0.9, color: red))     // 向心力
        }
    }

    private func buildOrbit(_ scene: SCNScene, _ p: PhysSceneParams) {
        let center = ball(radius: 0.85, color: blue, emission: blue.withAlphaComponent(0.45))
        center.position = SCNVector3(0, 0, 0)
        scene.rootNode.addChildNode(center)
        // 两条轨道环（近地快、远地慢：高轨低速大周期）
        for (radius, period, color) in [(Float(1.9), 3.0, sky), (Float(3.0), 6.5, amber)] {
            let ring = SCNNode(geometry: SCNTorus(ringRadius: CGFloat(radius), pipeRadius: 0.025))
            ring.geometry?.firstMaterial = material(color, roughness: 0.4, metalness: 0.2,
                                                    emission: color.withAlphaComponent(0.4))
            ring.eulerAngles.x = .pi / 2 - 0.38
            scene.rootNode.addChildNode(ring)
            let pivot = SCNNode()
            pivot.eulerAngles.x = -0.38
            scene.rootNode.addChildNode(pivot)
            let sat = ball(radius: 0.24, color: color, emission: color.withAlphaComponent(0.4))
            sat.position = SCNVector3(radius, 0, 0)
            pivot.addChildNode(sat)
            let spin = SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0,
                                          duration: period / max(p.speed, 0.1))
            pivot.runAction(.repeatForever(spin))
        }
        if p.showVectors {
            scene.rootNode.addChildNode(arrow(from: SCNVector3(1.9, 0.35, 0),
                                              direction: SCNVector3(-1, -0.2, 0),
                                              length: 0.85, color: red))    // 万有引力指向地心
        }
    }

    private func buildElectricField(_ scene: SCNScene, _ p: PhysSceneParams) {
        let charge = ball(radius: 0.55, color: red, emission: red.withAlphaComponent(0.55))
        scene.rootNode.addChildNode(charge)
        // 电场线：径向箭头，疏密/长短表强弱
        if p.showVectors {
            for i in 0..<12 {
                let a = Float(i) / 12 * 2 * .pi
                let dir = SCNVector3(cos(a), sin(a), 0)
                let start = SCNVector3(dir.x * 0.85, dir.y * 0.85, 0)
                scene.rootNode.addChildNode(arrow(from: start, direction: dir,
                                                  length: Float(1.15 * p.amplitude),
                                                  color: sky))
            }
            for i in 0..<8 {
                let a = Float(i) / 8 * 2 * .pi + 0.39
                let dir = SCNVector3(cos(a) * 0.8, sin(a) * 0.8, 0.6)
                let start = SCNVector3(dir.x * 0.85, dir.y * 0.85, 0.5)
                scene.rootNode.addChildNode(arrow(from: start, direction: dir,
                                                  length: Float(0.8 * p.amplitude),
                                                  color: sky))
            }
        }
        // 试探电荷绕行，受力指向/背离场源电荷
        let pivot = SCNNode()
        scene.rootNode.addChildNode(pivot)
        let test = ball(radius: 0.26, color: amber, emission: amber.withAlphaComponent(0.4))
        test.position = SCNVector3(2.5, 0, 0)
        pivot.addChildNode(test)
        pivot.runAction(.repeatForever(.rotateBy(
            x: 0, y: 0, z: .pi * 2, duration: 5.0 / max(p.speed, 0.1))))
    }

    private func buildCircuit(_ scene: SCNScene, _ p: PhysSceneParams) {
        // 宏观层：电源 + 电阻 + 环形导线；微观层：电子流放大显形
        let wire = SCNNode(geometry: SCNTorus(ringRadius: 2.3, pipeRadius: p.microView ? 0.16 : 0.07))
        wire.geometry?.firstMaterial = material(
            p.microView ? sky.withAlphaComponent(0.35) : steel,
            roughness: 0.3, metalness: 0.7)
        wire.eulerAngles.x = .pi / 2 - 0.5
        scene.rootNode.addChildNode(wire)
        let battery = box(w: 0.9, h: 1.3, d: 0.7, color: red)
        battery.position = SCNVector3(-2.3, -0.9, 0.9)
        scene.rootNode.addChildNode(battery)
        let resistor = box(w: 1.4, h: 0.55, d: 0.55, color: amber)
        resistor.position = SCNVector3(2.3, -0.9, 0.9)
        scene.rootNode.addChildNode(resistor)
        // 电子（蓝）与电流方向（箭头）反向明示——电学双层要点
        let pivot = SCNNode()
        pivot.eulerAngles.x = -0.5
        scene.rootNode.addChildNode(pivot)
        let count = p.microView ? 26 : 14
        for i in 0..<count {
            let a = Float(i) / Float(count) * 2 * .pi
            let e = ball(radius: p.microView ? 0.15 : 0.10, color: sky,
                         emission: sky.withAlphaComponent(0.6))
            e.position = SCNVector3(2.3 * cos(a), 0, 2.3 * sin(a))
            pivot.addChildNode(e)
        }
        pivot.runAction(.repeatForever(.rotateBy(
            x: 0, y: .pi * 2, z: 0, duration: 6.0 / max(p.speed, 0.1))))
        if p.showVectors {
            scene.rootNode.addChildNode(arrow(from: SCNVector3(0, 1.55, -1.15),
                                              direction: SCNVector3(1, 0, 0),
                                              length: 1.1, color: amber))   // 电流方向
            scene.rootNode.addChildNode(arrow(from: SCNVector3(0, 1.05, -1.15),
                                              direction: SCNVector3(-1, 0, 0),
                                              length: 1.1, color: sky))     // 电子方向（反向）
        }
    }

    private func buildMagneticField(_ scene: SCNScene, _ p: PhysSceneParams) {
        // 磁感线竖直箭头阵列
        if p.showVectors {
            for x in [-2.2, -1.1, 0.0, 1.1, 2.2] as [Float] {
                for z in [-1.1, 0.0, 1.1] as [Float] {
                    scene.rootNode.addChildNode(arrow(
                        from: SCNVector3(x, -1.9, z), direction: SCNVector3(0, 1, 0),
                        length: 3.4, color: green.withAlphaComponent(0.85)))
                }
            }
        }
        // 带电粒子螺旋运动（斜入磁场）
        let particle = ball(radius: 0.28, color: amber, emission: amber.withAlphaComponent(0.45))
        scene.rootNode.addChildNode(particle)
        for i in 0...40 {
            let t = Float(i) / 40
            let a = t * 4 * .pi
            let dot = ball(radius: 0.045, color: amber, emission: amber.withAlphaComponent(0.5))
            dot.position = SCNVector3(1.35 * cos(a), -1.7 + 3.4 * t, 1.35 * sin(a))
            scene.rootNode.addChildNode(dot)
        }
        let dur = 3.2 / max(p.speed, 0.1)
        let helix = SCNAction.customAction(duration: dur) { node, elapsed in
            let t = Float(elapsed) / Float(dur)
            let a = t * 4 * .pi
            node.position = SCNVector3(1.35 * cos(a), -1.7 + 3.4 * t, 1.35 * sin(a))
        }
        particle.runAction(.repeatForever(.sequence([helix, .wait(duration: 0.3)])))
    }

    private func buildCompositeField(_ scene: SCNScene, _ p: PhysSceneParams) {
        // 电场（竖直箭头）+ 磁场（入纸面叉号以短杆示意）+ 粒子偏转轨迹
        if p.showVectors {
            for x in [-2.4, -1.2, 0.0, 1.2, 2.4] as [Float] {
                scene.rootNode.addChildNode(arrow(
                    from: SCNVector3(x, 1.9, -0.9), direction: SCNVector3(0, -1, 0),
                    length: 1.15, color: sky))
                scene.rootNode.addChildNode(rod(
                    from: SCNVector3(x - 0.14, -1.75, -0.9),
                    to: SCNVector3(x + 0.14, -1.47, -0.9), radius: 0.035, color: green))
                scene.rootNode.addChildNode(rod(
                    from: SCNVector3(x - 0.14, -1.47, -0.9),
                    to: SCNVector3(x + 0.14, -1.75, -0.9), radius: 0.035, color: green))
            }
        }
        let amp = Float(p.amplitude)
        for i in 0...24 {
            let t = Float(i) / 24
            let dot = ball(radius: 0.055, color: amber, emission: amber.withAlphaComponent(0.55))
            dot.position = SCNVector3(-2.9 + 5.8 * t,
                                      0.9 - 2.3 * amp * t * t, 0)
            scene.rootNode.addChildNode(dot)
        }
        let particle = ball(radius: 0.28, color: amber, emission: amber.withAlphaComponent(0.45))
        scene.rootNode.addChildNode(particle)
        let dur = 2.4 / max(p.speed, 0.1)
        let fly = SCNAction.customAction(duration: dur) { node, elapsed in
            let t = Float(elapsed) / Float(dur)
            node.position = SCNVector3(-2.9 + 5.8 * t, 0.9 - 2.3 * amp * t * t, 0)
        }
        particle.runAction(.repeatForever(.sequence([fly, .wait(duration: 0.35)])))
        if p.showVectors {
            scene.rootNode.addChildNode(arrow(from: SCNVector3(-2.9, 0.9, 0),
                                              direction: SCNVector3(1, 0, 0),
                                              length: 1.15, color: green))  // 入射速度
        }
    }

    private func buildWave(_ scene: SCNScene, _ p: PhysSceneParams) {
        // 质点列：各自在平衡位置振动（竖直），波形向前传播——质点不随波迁移
        let amp = Float(0.85 * p.amplitude)
        var nodes: [SCNNode] = []
        for i in 0..<25 {
            let x = -3.0 + Float(i) * 0.25
            let n = ball(radius: 0.13, color: i % 6 == 0 ? amber : sky,
                         emission: sky.withAlphaComponent(0.35))
            n.position = SCNVector3(x, 0, 0)
            scene.rootNode.addChildNode(n)
            nodes.append(n)
            // 平衡位置标记杆
            scene.rootNode.addChildNode(rod(from: SCNVector3(x, -1.5, 0),
                                            to: SCNVector3(x, -1.25, 0),
                                            radius: 0.02, color: steel))
        }
        let dur = 2.0 / max(p.speed, 0.1)
        for (i, n) in nodes.enumerated() {
            let phase = Float(i) * 0.52
            let vib = SCNAction.customAction(duration: dur) { node, elapsed in
                let t = Float(elapsed) / Float(dur)
                node.position.y = amp * sin(2 * .pi * t - phase)
            }
            n.runAction(.repeatForever(vib))
        }
        if p.showVectors {
            scene.rootNode.addChildNode(arrow(from: SCNVector3(-3.0, 1.55, 0),
                                              direction: SCNVector3(1, 0, 0),
                                              length: 1.6, color: green))   // 波传播方向
        }
    }

    private func buildGeneric(_ scene: SCNScene, _ p: PhysSceneParams) {
        let nucleus = ball(radius: 0.62, color: blue, emission: blue.withAlphaComponent(0.5))
        scene.rootNode.addChildNode(nucleus)
        for (tilt, period) in [(Float(0.5), 3.5), (Float(-0.9), 5.0), (Float(1.25), 4.2)] {
            let ring = SCNNode(geometry: SCNTorus(ringRadius: 2.2, pipeRadius: 0.028))
            ring.geometry?.firstMaterial = material(sky, roughness: 0.4, metalness: 0.2,
                                                    emission: sky.withAlphaComponent(0.45))
            ring.eulerAngles = SCNVector3(tilt, tilt * 0.7, 0)
            scene.rootNode.addChildNode(ring)
            let pivot = SCNNode()
            pivot.eulerAngles = SCNVector3(tilt, tilt * 0.7, 0)
            scene.rootNode.addChildNode(pivot)
            let e = ball(radius: 0.20, color: amber, emission: amber.withAlphaComponent(0.5))
            e.position = SCNVector3(2.2, 0, 0)
            pivot.addChildNode(e)
            pivot.runAction(.repeatForever(.rotateBy(
                x: 0, y: 0, z: .pi * 2, duration: period / max(p.speed, 0.1))))
        }
    }
}

// MARK: - 场景参数控制条（滑杆 + 矢量/微观开关，详情页共用）

struct PhysSceneControls: View {
    @Binding var params: PhysSceneParams
    /// 电学双层场景才显示微观视角开关
    var showMicroToggle: Bool = false
    @State private var draft = PhysSceneParams()

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Label("幅度", systemImage: "arrow.up.and.down")
                    .font(.caption).frame(width: 62, alignment: .leading)
                Slider(value: $draft.amplitude, in: 0.3...2.0) { editing in
                    if !editing { params = draft }
                }
                Text(String(format: "%.1f×", draft.amplitude))
                    .font(.caption.monospacedDigit()).frame(width: 38)
            }
            HStack(spacing: 10) {
                Label("速度", systemImage: "gauge.with.dots.needle.50percent")
                    .font(.caption).frame(width: 62, alignment: .leading)
                Slider(value: $draft.speed, in: 0.2...2.5) { editing in
                    if !editing { params = draft }
                }
                Text(String(format: "%.1f×", draft.speed))
                    .font(.caption.monospacedDigit()).frame(width: 38)
            }
            HStack(spacing: 16) {
                Toggle(isOn: Binding(get: { draft.showVectors },
                                     set: { draft.showVectors = $0; params = draft })) {
                    Label("矢量标注", systemImage: "arrow.up.right")
                        .font(.caption)
                }
                if showMicroToggle {
                    Toggle(isOn: Binding(get: { draft.microView },
                                         set: { draft.microView = $0; params = draft })) {
                        Label("微观视角", systemImage: "atom")
                            .font(.caption)
                    }
                }
            }
        }
        .padding(14)
        .background(Theme.cardMuted, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .onAppear { draft = params }
    }
}

// MARK: - DIY 实验台区（骨架实现：选器材校验；DIY 线在此扩槽位/后果/纠错）

struct PhysDIYSectionView: View {
    var experimentTitle: String
    var apparatus: [String]
    @State private var selected: Set<String> = []
    @State private var feedback: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "DIY 实验台", subtitle: "先选齐器材，再开始搭建", color: Theme.amber)
            Text("为「\(experimentTitle)」挑选实验器材，选错或漏选都会在校验时指出。")
                .font(.subheadline).foregroundStyle(.secondary)
            if apparatus.isEmpty {
                Text("本实验器材清单待补充，可先阅读下方步骤与原理。")
                    .font(.subheadline).foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 10)],
                          alignment: .leading, spacing: 10) {
                    ForEach(apparatus, id: \.self) { item in
                        let on = selected.contains(item)
                        Button {
                            if on { selected.remove(item) } else { selected.insert(item) }
                            feedback = nil
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(on ? Theme.accent : Color.secondary)
                                Text(item).font(.subheadline)
                                    .foregroundStyle(Color.primary)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 10).padding(.vertical, 9)
                            .background(on ? Theme.accent.opacity(0.14) : Theme.cardMuted,
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                HStack(spacing: 12) {
                    Button {
                        let missing = apparatus.filter { !selected.contains($0) }
                        feedback = missing.isEmpty
                            ? "器材齐全，可以按步骤开始搭建。注意量程与接线顺序。"
                            : "还缺：\(missing.joined(separator: "、"))。补齐后再开始。"
                    } label: {
                        Label("校验器材", systemImage: "checkmark.seal.fill")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                    Text("已选 \(selected.count)/\(apparatus.count)")
                        .font(.caption).foregroundStyle(.secondary)
                }
                if let feedback {
                    Text(feedback)
                        .font(.subheadline)
                        .foregroundStyle(feedback.hasPrefix("器材齐全") ? Color.green : Theme.amber)
                }
            }
        }
        .physCard()
    }
}

// MARK: - 考场解析区（骨架实现：要点编号渲染；解析线扩五段结构后替换渲染）

struct PhysExamAnalysisSectionView: View {
    var title: String
    var points: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "考场解析", subtitle: "这个实验在考场上怎么问、怎么答",
                          color: Color(red: 0.85, green: 0.35, blue: 0.90))
            let shown = points.isEmpty
                ? ["实验原理与公式推导：先写原理式，再代入数据，注意单位与有效数字。",
                   "误差分析：区分系统误差与偶然误差，指出减小误差的具体操作。",
                   "图像处理：斜率、截距的物理意义是高频得分点。"]
                : points
            ForEach(Array(shown.enumerated()), id: \.offset) { i, point in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(i + 1)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(Color(red: 0.85, green: 0.35, blue: 0.90), in: Circle())
                    Text(point).font(.subheadline)
                    Spacer(minLength: 0)
                }
            }
        }
        .physCard()
    }
}

// MARK: - 例题区（骨架实现：原创样本例题点选判分；例题线按 id 供题替换）

struct PhysExample: Identifiable, Hashable {
    var id: String
    var stem: String
    var options: [String]
    var answerIndex: Int
    var analysis: String
}

/// 例题供给协议：例题线实现后按 exampleIds 返回真相关例题。
protocol PhysExampleProviding {
    func examples(for ids: [String], topic: String) -> [PhysExample]
}

/// 骨架样本供给：按主题关键词匹配原创例题，保证每个详情页都有可做例题。
struct SampleExampleProvider: PhysExampleProviding {
    func examples(for ids: [String], topic: String) -> [PhysExample] {
        let bank: [(keys: [String], example: PhysExample)] = [
            (["单摆", "振动", "波"],
             PhysExample(id: "sample-q-pendulum",
                         stem: "单摆摆长增大为原来的 4 倍（摆角仍小于 5°），周期变为原来的几倍？",
                         options: ["2 倍", "4 倍", "1/2 倍", "不变"],
                         answerIndex: 0,
                         analysis: "T=2π√(L/g)，T 与 √L 成正比，L 变 4 倍则 T 变 2 倍。周期与摆球质量、振幅无关。")),
            (["电动势", "内阻", "电路", "电阻", "伏安", "变压器", "交流"],
             PhysExample(id: "sample-q-circuit",
                         stem: "电源电动势 E=6V、内阻 r=1Ω，外电阻 R=5Ω 时路端电压为多少？",
                         options: ["6V", "5V", "1V", "0V"],
                         answerIndex: 1,
                         analysis: "I=E/(R+r)=1A，路端电压 U=IR=5V，也可由 U=E−Ir=6−1=5V。内阻分压 1V。")),
            (["电场", "电势", "磁场", "洛伦兹", "复合场", "电磁感应", "导体棒"],
             PhysExample(id: "sample-q-field",
                         stem: "带电粒子垂直射入匀强磁场做匀速圆周运动，速度增大为原来的 2 倍时，轨道半径与周期如何变化？",
                         options: ["半径 2 倍、周期不变", "半径不变、周期 2 倍",
                                   "半径 2 倍、周期 2 倍", "半径不变、周期不变"],
                         answerIndex: 0,
                         analysis: "r=mv/(qB) 与 v 成正比；T=2πm/(qB) 与 v 无关。洛伦兹力永不做功，速率不变。")),
            (["天体", "圆周", "万有引力", "卫星"],
             PhysExample(id: "sample-q-orbit",
                         stem: "两颗人造卫星绕地球做圆周运动，轨道半径之比为 4∶1，则周期之比为多少？",
                         options: ["8∶1", "4∶1", "2∶1", "16∶1"],
                         answerIndex: 0,
                         analysis: "开普勒第三定律 r³/T² 为常量，T∝r^(3/2)，半径比 4∶1 则周期比 8∶1。高轨低速大周期。")),
            (["平抛", "抛体", "匀变速", "自由落体"],
             PhysExample(id: "sample-q-projectile",
                         stem: "平抛运动中，任意时刻速度方向与水平方向夹角 θ、位移方向与水平方向夹角 α 的关系是？",
                         options: ["tanθ = 2tanα", "tanθ = tanα",
                                   "tanθ = ½tanα", "θ = 2α"],
                         answerIndex: 0,
                         analysis: "tanθ=gt/v₀，tanα=gt/(2v₀)，故 tanθ=2tanα。注意是正切值两倍，不是角度两倍。")),
        ]
        for entry in bank where entry.keys.contains(where: { topic.contains($0) }) {
            return [entry.example]
        }
        return [PhysExample(id: "sample-q-energy",
                            stem: "物体从高处自由下落（不计空气阻力），下落过程中机械能如何变化？",
                            options: ["保持不变", "不断减小", "不断增大", "先减小后增大"],
                            answerIndex: 0,
                            analysis: "只有重力做功，动能与重力势能相互转化，总机械能守恒。")]
    }
}

struct PhysExampleSectionView: View {
    var topic: String
    var exampleIds: [String] = []
    var provider: PhysExampleProviding = SampleExampleProvider()
    @State private var picked: [String: Int] = [:]
    @State private var revealed: Set<String> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "例题练一练", subtitle: "点选作答，提交后揭晓解析",
                          color: Color(red: 0.15, green: 0.72, blue: 0.40))
            ForEach(provider.examples(for: exampleIds, topic: topic)) { q in
                VStack(alignment: .leading, spacing: 10) {
                    Text(q.stem).font(.subheadline.weight(.medium))
                    ForEach(Array(q.options.enumerated()), id: \.offset) { i, option in
                        optionRow(q: q, index: i, text: option)
                    }
                    if revealed.contains(q.id) {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: picked[q.id] == q.answerIndex
                                  ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundStyle(picked[q.id] == q.answerIndex ? Color.green : Color.red)
                            Text(q.analysis).font(.subheadline)
                        }
                        .padding(12)
                        .background(Theme.cardMuted,
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    } else {
                        Button {
                            revealed.insert(q.id)
                        } label: {
                            Label("提交并看解析", systemImage: "paperplane.fill")
                                .font(.subheadline.weight(.semibold))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.accent)
                        .disabled(picked[q.id] == nil)
                    }
                }
            }
        }
        .physCard()
    }

    private func optionRow(q: PhysExample, index: Int, text: String) -> some View {
        let isPicked = picked[q.id] == index
        let isAnswer = revealed.contains(q.id) && index == q.answerIndex
        return Button {
            if !revealed.contains(q.id) { picked[q.id] = index }
        } label: {
            HStack(spacing: 10) {
                Text(["A", "B", "C", "D", "E"][min(index, 4)])
                    .font(.caption.weight(.bold))
                    .foregroundStyle(isPicked || isAnswer ? Color.white : Theme.accent)
                    .frame(width: 24, height: 24)
                    .background(isAnswer ? Color.green
                                : (isPicked ? Theme.accent : Theme.accent.opacity(0.14)),
                                in: Circle())
                Text(text).font(.subheadline).foregroundStyle(Color.primary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12).padding(.vertical, 9)
            .background(Theme.cardMuted,
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
