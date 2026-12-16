import SwiftUI
import SceneKit
import UIKit

// MARK: - 场景控制器（实验 / 分子 / 虚拟实验共用真 3D 引擎）
// 保留现有 UI/数据/API：Experiment3DView、MoleculeDetailView、VirtualLab 模拟页
// 只把渲染层换成 SceneKit。离屏暂停渲染（isPlaying=false），几何/材质缓存复用。

class ChemSceneController: NSObject, SCNSceneRendererDelegate {
    let stage: Chem3D.Stage
    var world: SCNNode { stage.world }
    var cameraNode: SCNNode { stage.cameraNode }
    var defaultAzimuth = 0.42
    var defaultElevation = 0.34
    var defaultDistance = 11.5
    // 慢工线 C：原型预设 FOV/焦点/内容包围盒。宽高比自适应只调 FOV
    // 不抢相机位置：macOS 宽窗口收窄 FOV 保装置占比、竖屏手机放宽
    // FOV 防横向裁切，鼠标/触摸 orbit 位置不受窗口缩放打扰。
    var defaultFOV = 40.0
    var defaultFocus = Vec3(x: 0, y: 0, z: 0)
    var contentHalfWidth = 3.1
    var contentHalfHeight = 1.85
    private var lastAspect = 0.0
    var autoRotate = false
    var rotateNode: SCNNode?
    private var lastTime: Double = 0
    private var appliedZoom: Double?
    private var appliedResetToken: Int?
    // 钻进视角（慢工线 B）：相机路径状态机 + 当前 orbit 焦点。
    // 仅微观场景启用；其余控制器 rig 恒 idle，行为与此前完全一致。
    let diveRig = DiveCameraRig()
    private(set) var diveFocus = Vec3(x: 0, y: 0, z: 0)
    /// 钻进阶段变化回调（主线程派发，SwiftUI 层据此禁用/恢复手势）
    var onDivePhaseChanged: ((DivePhase) -> Void)?

    init(worldOffsetY: Double = 0.25,
         preset: ChemLightingPreset = .bench) {
        stage = Chem3D.makeStage(worldOffsetY: worldOffsetY, preset: preset)
        super.init()
        rotateNode = stage.world
    }
    func placeDefaultCamera() {
        placeCamera(azimuth: defaultAzimuth, elevation: defaultElevation,
                    distance: defaultDistance)
        cameraNode.camera?.fieldOfView = CGFloat(defaultFOV)
    }
    /// 球面放置 + 朝向预设焦点（装置重心不在原点时构图不偏）
    func placeCamera(azimuth: Double, elevation: Double, distance: Double,
                     animated: Bool = false) {
        let offset = Vec3(
            x: distance * cos(elevation) * sin(azimuth),
            y: distance * sin(elevation),
            z: distance * cos(elevation) * cos(azimuth))
        let apply = { [self] in
            cameraNode.position = v3(defaultFocus + offset)
            cameraNode.look(at: v3(defaultFocus))
        }
        if animated {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.55
            SCNTransaction.animationTimingFunction =
                CAMediaTimingFunction(name: .easeInEaseOut)
            apply()
            SCNTransaction.commit()
        } else { apply() }
    }
    /// 宽高比自适应 FOV：以 aspect 1.15 为构图基准，FOV 随宽高比
    /// 反向补偿并夹在 [30, 48]；同时按内容包围盒校验横向是否裁切，
    /// 裁切风险时再放宽。钻进过渡中不干预（FOV 呼吸归钻进状态机）。
    func adaptFOV(aspect: Double) {
        guard aspect > 0.2, abs(aspect - lastAspect) > 0.02,
              diveRig.phase == .idle else { return }
        lastAspect = aspect
        let base = tan(defaultFOV * .pi / 360)
        var fov = 2 * atan(base * sqrt(1.15 / aspect)) * 180 / .pi
        // 横向半视宽须容纳内容半宽（留 6% 边距）
        let needTan = contentHalfWidth * 1.06
            / max(defaultDistance * aspect, 0.1)
        let needFOV = 2 * atan(needTan) * 180 / .pi
        fov = min(max(max(fov, needFOV), 30), 48)
        cameraNode.camera?.fieldOfView = CGFloat(fov)
        // 窄窗口（竖屏手机）FOV 夹到上限仍裁横向时，只拉远不推近：
        // 保留当前 orbit 方位/俯角把全链/全装置收进画面；宽窗口
        // required 更小则不动相机，macOS 鼠标缩放不被抢。
        let required = contentHalfWidth * 1.06
            / max(tan(fov * .pi / 360) * aspect, 0.1)
        let rel = Vec3(cameraNode.position) - defaultFocus
        let current = max(rel.length, 0.001)
        if required > current * 1.03 {
            let azimuth = atan2(rel.x, rel.z)
            let elevation = asin(min(max(rel.y / current, -1), 1))
            placeCamera(azimuth: azimuth, elevation: elevation,
                        distance: min(required, defaultDistance * 1.6))
        }
    }
    // MARK: 钻进相机（推近穿玻璃 → 表面 orbit → 返回宏观）

    /// 当前相机位姿（钻进/返回的路径起点，含用户已拖动的视角）
    func currentDivePose() -> DivePose {
        DivePose(position: Vec3(cameraNode.position), focus: diveFocus)
    }
    /// 全景位姿（返回宏观的落点）
    func overviewDivePose() -> DivePose {
        let d = defaultDistance
        return DivePose(
            position: defaultFocus + Vec3(
                x: d * cos(defaultElevation) * sin(defaultAzimuth),
                y: d * sin(defaultElevation),
                z: d * cos(defaultElevation) * cos(defaultAzimuth)),
            focus: defaultFocus)
    }
    /// 应用钻进位姿：位置 + 朝向焦点 + 近裁面动态调整 + FOV 呼吸
    /// （过渡中段略放大营造推近速度感，落点恢复 40° 不晕）
    func applyDivePose(_ pose: DivePose) {
        diveFocus = pose.focus
        cameraNode.position = v3(pose.position)
        cameraNode.look(at: v3(pose.focus))
        if let camera = cameraNode.camera {
            let dist = (pose.position - pose.focus).length
            camera.zNear = DiveCameraRig.zNear(distance: dist)
            let breathe = diveRig.isTransitioning
                ? 6 * sin(.pi * diveRig.transitionProgress) : 0
            camera.fieldOfView = CGFloat(40 + breathe)
        }
    }
    /// 通知阶段变化（renderer 线程 → 主线程，SwiftUI 安全）
    func notifyDivePhase() {
        let phase = diveRig.phase
        let callback = onDivePhaseChanged
        DispatchQueue.main.async { callback?(phase) }
    }

    /// 缩放滑杆（值变化时才动相机，不与双指缩放打架）+ 复位视角
    func applyCamera(zoom: Double, resetToken: Int) {
        // 钻进中/已钻进时相机归钻进状态机与表面 orbit，不被滑杆抢走
        guard diveRig.phase == .idle else { return }
        if appliedResetToken != resetToken {
            let first = appliedResetToken == nil
            appliedResetToken = resetToken
            appliedZoom = zoom
            if !first {
                placeCamera(azimuth: defaultAzimuth,
                            elevation: defaultElevation,
                            distance: defaultDistance / max(zoom, 0.2),
                            animated: true)
                return
            }
        }
        if appliedZoom != zoom {
            appliedZoom = zoom
            let rel = Vec3(cameraNode.position) - defaultFocus
            let dist = max(rel.length, 0.001)
            let azimuth = atan2(rel.x, rel.z)
            let elevation = asin(min(max(rel.y / dist, -1), 1))
            placeCamera(azimuth: azimuth, elevation: elevation,
                        distance: defaultDistance / max(zoom, 0.2))
        }
    }
    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        let dt = lastTime == 0 ? 0 : min(time - lastTime, 0.1)
        lastTime = time
        if autoRotate, let node = rotateNode {
            node.eulerAngles.y += Float(dt * 0.45)
        }
        // 钻进过渡：状态机逐帧给位姿（easeInOut 贝塞尔路径），
        // 结束瞬间通知 SwiftUI 恢复手势并把 orbit 中心切到表面
        if diveRig.isTransitioning, let pose = diveRig.update(dt: dt) {
            applyDivePose(pose)
            if !diveRig.isTransitioning {
                notifyDivePhase()
                // 钻进 FOV 呼吸结束，恢复宽高比自适应 FOV
                let aspect = lastAspect
                lastAspect = 0
                adaptFOV(aspect: aspect)
            }
        }
        tick(time: time, dt: dt)
    }
    func tick(time: Double, dt: Double) {}
}

/// 实验台布景：台面（bench 贴图）+ 背景墙 + 试剂架 + 窗光板 + 地面
func addLabSet(to world: SCNNode, benchWidth: Double = 9.2) {
    // 背景墙（渐变 + 网格贴图）
    let wallTex = LabelKit.texture("lab-wall", size: CGSize(width: 1024, height: 576)) { ctx, size in
        let colors = [uiColor(0x0A3038).cgColor, uiColor(0x04161C).cgColor] as CFArray
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: colors, locations: [0, 1]) {
            ctx.drawLinearGradient(grad, start: .zero,
                                   end: CGPoint(x: 0, y: size.height), options: [])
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
    let wall = NodeKit.node(GeoCache.plane(19, 10.5), wallMat,
                            at: Vec3(x: 0, y: 1.4, z: -3.6), castShadow: false)
    world.addChildNode(wall)
    // 窗光板（解释主光方向）
    let panelMat = Chem3D.clone(Chem3D.colorMaterial(0x9FC4CE, roughness: 1, emissive: 0.32))
    let panel = NodeKit.node(GeoCache.plane(2.7, 3.6), panelMat,
                             at: Vec3(x: -5.1, y: 1.9, z: -3.5), castShadow: false)
    world.addChildNode(panel)
    let frameMat = Chem3D.clone(Chem3D.material("cast_iron"))
    for (size, pos) in [(Vec3(x: 2.86, y: 0.10, z: 0.06), Vec3(x: -5.1, y: 3.74, z: -3.48)),
                        (Vec3(x: 2.86, y: 0.10, z: 0.06), Vec3(x: -5.1, y: 0.06, z: -3.48)),
                        (Vec3(x: 0.10, y: 3.76, z: 0.06), Vec3(x: -6.48, y: 1.9, z: -3.48)),
                        (Vec3(x: 0.10, y: 3.76, z: 0.06), Vec3(x: -3.72, y: 1.9, z: -3.48)),
                        (Vec3(x: 0.06, y: 3.6, z: 0.05), Vec3(x: -5.1, y: 1.9, z: -3.48))] {
        world.addChildNode(NodeKit.node(GeoCache.box(size.x, size.y, size.z),
                                        frameMat, at: pos, castShadow: false))
    }
    // 地面
    let floor = NodeKit.node(GeoCache.plane(34, 22),
                             Chem3D.clone(Chem3D.colorMaterial(0x07202A, roughness: 0.92)),
                             at: Vec3(x: 0, y: -1.72, z: 2), castShadow: false)
    floor.eulerAngles = v3(-.pi / 2, 0, 0)
    world.addChildNode(floor)
    // 实验台
    let benchMat = Chem3D.clone(Chem3D.material("bench"))
    for prop in [benchMat.diffuse, benchMat.normal, benchMat.roughness, benchMat.metalness] {
        prop.contentsTransform = SCNMatrix4MakeScale(4, 2, 1)
    }
    world.addChildNode(NodeKit.node(
        GeoCache.box(benchWidth, 0.26, 5.0, chamfer: 0.04), benchMat,
        at: Vec3(x: 0, y: -1.58, z: 0)))
    let stripMat = Chem3D.clone(Chem3D.colorMaterial(Chem3D.tealHex, roughness: 0.4,
                                                     emissive: 0.32))
    world.addChildNode(NodeKit.node(
        GeoCache.box(benchWidth, 0.045, 0.045), stripMat,
        at: Vec3(x: 0, y: -1.50, z: 2.51), castShadow: false))
    let legMat = Chem3D.clone(Chem3D.material("cast_iron"))
    for sx in [-1.0, 1.0] {
        world.addChildNode(NodeKit.node(
            GeoCache.box(0.28, 1.5, 4.2), legMat,
            at: Vec3(x: sx * (benchWidth / 2 - 0.5), y: -2.42, z: 0)))
    }
    // 背景试剂架（纵深）
    let shelfMat = Chem3D.clone(Chem3D.material("brushed_steel"))
    world.addChildNode(NodeKit.node(GeoCache.box(7.6, 0.09, 0.85), shelfMat,
                                    at: Vec3(x: 0.9, y: 1.78, z: -2.95), castShadow: false))
    let bottleProfile: [(Double, Double)] = [(0.001, 0), (0.30, 0), (0.34, 0.06),
                                             (0.34, 0.72), (0.16, 0.92), (0.16, 1.12),
                                             (0.19, 1.18)]
    // 白曝光/品红饰边修复: 原架瓶高饱和原色(含0xEC4899品红、
    // 0x7C3AED紫)以0.45透明玻璃整瓶发色, 背景抢戏且成饰边。
    // 改低饱和深色调、透明度0.32, 只留纵深剪影。
    let tints: [UInt32] = [0x2E4A6B, 0x5C3D24, 0x1E4D4A, 0x443A63, 0x6B4E22, 0x2E5A6E, 0x5E3A4A]
    for i in 0..<7 {
        let tint = Chem3D.clone(Chem3D.material("glass"))
        tint.diffuse.contents = uiColor(tints[i])
        tint.transparency = 0.32
        let bottle = NodeKit.node(GeoCache.lathe(profile: bottleProfile, segments: 36),
                                  tint, at: Vec3(x: -2.2 + Double(i) * 1.05, y: 1.83, z: -2.95),
                                  castShadow: false)
        let s = 0.85 + Double(i % 3) * 0.16
        bottle.scale = v3(s, s, s)
        world.addChildNode(bottle)
        let cap = NodeKit.node(GeoCache.cylinder(radius: 0.17, height: 0.14, radial: 24),
                               Chem3D.clone(Chem3D.material("teal_plastic")),
                               at: Vec3(x: -2.2 + Double(i) * 1.05, y: 1.83 + 1.22 * s, z: -2.95),
                               castShadow: false)
        cap.scale = v3(s, s, s)
        world.addChildNode(cap)
    }
}

// MARK: - 实验场景控制器

final class ExperimentSceneController: ChemSceneController {
    let item: Experiment
    let config: ExperimentSceneConfig
    private let content = SCNNode()
    private var builds: [ComponentBuild] = []
    private var labels: [(SCNNode, Int, String)] = []
    private var highlightWeights: [Double] = []   // 仪器高亮权重（平滑交叉淡化，无圆环）
    private var flowParticles: [SCNNode] = []     // 物料流粒子（当前仪器→主反应器）
    private var phenomenonSystems: [(SCNParticleSystem, CGFloat)] = []
    private var phenomenonColorSystems: [SCNParticleSystem] = []
    private var electrons: [SCNNode] = []
    private var ions: [(SCNNode, Bool, Double, Double)] = []
    private var wireMaterial: SCNMaterial?
    private var wireMaterials: [SCNMaterial] = []
    private var labelLeaderNodes: [SCNNode] = []
    /// 逐场景手工组装计划（SceneAssembly 注册表）：布局/真连接/标签引线/取景
    private var assembly = SceneAssemblyPlan()
    private var electronPathPoints: [Vec3] = []
    /// 电化学相位：断开导线冻结、充/放电（反接）反向，粒子流向随之反转/停止
    private var electroPhase = 0.0
    private var electroReversed = false
    private var wireConnected = true
    private var gasMolecules: [SCNNode] = []
    private var gasPath: [Vec3] = []
    // 慢工线 C 动画状态：指针弹簧 / 阴极附着气泡 / 气泡区 / 基准缩放
    private var needlePivot: SCNNode?
    private var needleAngle = Double.pi / 2   // 零位（指向左）
    private var needleVelocity = 0.0
    private var needleTarget = Double.pi / 2
    private var cathodeBubbles: [(node: SCNNode, seed: Double,
                                   home: Vec3)] = []
    private var bubbleZoneSystems: [(SCNParticleSystem, CGFloat)] = []
    private var baseScales: [Int: Vec3] = [:]
    private var electronHalos: [SCNNode] = []
    private var beamNode: SCNNode?
    private var sparkLight: SCNNode?
    private var progress = 0.15
    private var activeIndex = -1
    private var amount = 15.0
    // 步骤全可视化动画编排(任务 I): 自动化演出+道具+现象池执行层与当前帧;
    // 帧由进度/参数/DIY 结果纯函数求得, 拖动/暂停/重播严格一致
    private var choreographer: StepAnimationChoreographer?
    private var choreography: StepChoreographyExperiment?
    private var choreoFrame: StepAnimationFrame?
    private var choreoParams = StepAnimationParameters()
    private var showLabelsState = true
    private var heating: Bool {
        config.template == "heating" || config.template == "distillation"
            || config.template == "flame"
            || item.apparatus.contains(where: { $0.contains("酒精灯") || $0.contains("喷灯") })
    }
    private var mainBuild: ComponentBuild? { builds.first(where: { $0.comp.isMain }) }

    init(item: Experiment, config: ExperimentSceneConfig) {
        self.item = item
        self.config = config
        // 逐场景调光：按模板/分类/是否加热选光照预设（数据表在
        // ChemLightingPreset.forExperiment，电化学/气体/加热/
        // 滴定/分离/平衡各一套三点光+辉光+雾效+Bloom）
        let heatingScene = config.template == "heating"
            || config.template == "distillation"
            || config.template == "flame"
            || item.apparatus.contains(where: {
                $0.contains("酒精灯") || $0.contains("喷灯") })
        super.init(worldOffsetY: 0.25,
                   preset: .forExperiment(template: config.template,
                                          category: item.category,
                                          heating: heatingScene))
        defaultAzimuth = 0.42
        defaultElevation = 0.34
        defaultDistance = 11.6
        build()
        placeDefaultCamera()
    }

    private func build() {
        addLabSet(to: world)
        world.addChildNode(content)
        rotateNode = content
        var comps = buildSceneComponents(item)
        // 手工组装计划覆盖散布布局：位置/缩放/朝向逐件按注册表
        assembly = SceneAssembly.plan(item: item, config: config, comps: comps)
        defaultAzimuth = assembly.cameraAzimuth
        defaultElevation = assembly.cameraElevation
        defaultDistance = assembly.cameraDistance
        defaultFOV = assembly.cameraFOV
        defaultFocus = assembly.cameraFocus
        contentHalfWidth = assembly.contentHalfWidth
        contentHalfHeight = assembly.contentHalfHeight
        for i in comps.indices {
            if let p = assembly.placements[comps[i].id] {
                comps[i].pos = p.pos
                comps[i].scale = p.scale
            }
        }
        let liquidHex = lerpHex(config.colorStart, config.colorEnd, progress)
        for comp in comps {
            let b = ApparatusFactory.build(
                comp, liquidHex: comp.isMain ? liquidHex : config.colorStart,
                heating: heating, assembled: true)
            if let p = assembly.placements[comp.id] {
                let xyz = p.resolvedScaleXYZ
                b.root.scale = v3(xyz.x, xyz.y, xyz.z)
                baseScales[comp.id] = xyz
                b.root.eulerAngles = v3(p.pitch, p.yaw, p.roll)
                b.root.isHidden = p.hidden
            }
            content.addChildNode(b.root)
            builds.append(b)
        }
        // 克隆件（第二根石墨电极 / 盐桥第二烧杯）：共享几何材质，独立放置
        for clone in assembly.clones {
            guard let src = builds.first(where: { $0.comp.id == clone.sourceId })
            else { continue }
            let node = src.root.clone()
            let p = clone.placement
            node.position = v3(p.pos)
            let xyz = p.resolvedScaleXYZ
            node.scale = v3(xyz.x, xyz.y, xyz.z)
            node.eulerAngles = v3(p.pitch, p.yaw, p.roll)
            node.isHidden = p.hidden
            content.addChildNode(node)
            if let text = clone.labelText, let anchor = clone.labelAnchor,
               let plate = clone.labelPlate {
                addLabelPlate(text: text, compId: clone.sourceId,
                              anchor: anchor, plate: plate)
            }
        }
        // 标签牌 + 细引线指向部件锚点（不堆在模型上）
        for label in assembly.labels {
            guard let comp = comps.first(where: { $0.id == label.compId })
            else { continue }
            let text = assembly.placements[comp.id]?.labelText ?? comp.name
            addLabelPlate(text: text, compId: comp.id,
                          anchor: label.anchor, plate: label.plate)
        }
        // 考点标注牌（长进短出/正负极/尾气吸收，与标签同显隐）
        for callout in assembly.callouts {
            addLabelPlate(text: callout.text, compId: -1,
                          anchor: callout.anchor, plate: callout.plate)
        }
        // 无高亮圆环/圆弧：当前仪器只靠材质辉光平滑淡入淡出指示
        highlightWeights = Array(repeating: 0, count: builds.count)
        for b in builds {
            for (mat, _) in b.materials {
                mat.emission.contents = uiColor(Chem3D.amberHex)
                mat.emission.intensity = 0
            }
        }
        // 物料流粒子：一条龙演化时物料由当前仪器连续流向主反应器
        for _ in 0..<16 {
            let s = NodeKit.node(GeoCache.sphere(radius: 0.055, segments: 20),
                                 Chem3D.clone(Chem3D.colorMaterial(
                                    config.colorEnd, roughness: 0.3, emissive: 0.85)),
                                 at: Vec3(x: 0, y: -10, z: 0), castShadow: false)
            s.isHidden = true
            content.addChildNode(s)
            flowParticles.append(s)
        }
        buildConnections(comps: comps)
        if !assembly.anim.customPhenomenon { buildPhenomenon() }
        buildBubbleZones()
        buildNeedle()
        buildCathodeBubbles()
        buildElectroFlow()
        // 步骤动画编排层入场: 器材自演/悬浮工具/小型机械臂逐步演出(共享池/预算分档)
        choreography = StepChoreographyStore.choreography(
            for: item, config: config)
        let choreo = StepAnimationChoreographer()
        content.addChildNode(choreo.root)
        choreographer = choreo
    }

    /// 标签牌 + 引线（细线 + 锚点小球），显隐随 showLabels
    private func addLabelPlate(text: String, compId: Int,
                               anchor: Vec3, plate: Vec3) {
        let label = LabelKit.plateNode(text, active: false, height: 0.26)
        label.position = v3(plate)
        content.addChildNode(label)
        labels.append((label, compId, text))
        let leaderMat = Chem3D.clone(Chem3D.colorMaterial(
            Chem3D.mintHex, roughness: 0.5, alpha: 0.75, emissive: 0.55))
        leaderMat.writesToDepthBuffer = false
        let leader = NodeKit.cylinderBetween(anchor, plate, radius: 0.011,
                                             mat: leaderMat, radial: 10)
        leader.castsShadow = false
        leader.renderingOrder = 38
        content.addChildNode(leader)
        labelLeaderNodes.append(leader)
        let dot = NodeKit.node(GeoCache.sphere(radius: 0.032, segments: 16),
                               leaderMat, at: anchor, castShadow: false)
        dot.renderingOrder = 38
        content.addChildNode(dot)
        labelLeaderNodes.append(dot)
    }

    /// 真连接渲染：导线/导管/支架端点全部来自组装计划锚点，不悬空不散布
    private func buildConnections(comps: [SceneComponent]) {
        for conn in assembly.connections {
            let mat: SCNMaterial
            let radial: Int
            switch conn.kind {
            case .wireBlack:
                mat = Chem3D.clone(Chem3D.colorMaterial(0x1F2937, roughness: 0.55))
                mat.emission.contents = uiColor(Chem3D.amberHex)
                mat.emission.intensity = 0.18
                wireMaterials.append(mat)
                if wireMaterial == nil { wireMaterial = mat }
                radial = 20
            case .wireRed:
                mat = Chem3D.clone(Chem3D.colorMaterial(0xB91C1C, roughness: 0.55))
                mat.emission.contents = uiColor(Chem3D.amberHex)
                mat.emission.intensity = 0.18
                wireMaterials.append(mat)
                if wireMaterial == nil { wireMaterial = mat }
                radial = 20
            case .glassTube:
                mat = Chem3D.clone(Chem3D.material("glass"))
                radial = 28
            case .rubberTube:
                mat = Chem3D.clone(Chem3D.material("rubber"))
                radial = 24
            case .support, .clampArm:
                mat = Chem3D.clone(Chem3D.material("cast_iron"))
                radial = 16
            }
            if conn.kind == .support || conn.kind == .clampArm {
                for i in 0..<(conn.points.count - 1) {
                    content.addChildNode(NodeKit.cylinderBetween(
                        conn.points[i], conn.points[i + 1],
                        radius: conn.radius, mat: mat, radial: radial))
                }
            } else {
                let node = NodeKit.node(
                    GeoCache.tube(points: conn.points, radius: conn.radius,
                                  radial: radial),
                    mat, at: Vec3(x: 0, y: 0, z: 0),
                    castShadow: conn.kind != .glassTube)
                if conn.kind == .glassTube { node.renderingOrder = 10 }
                content.addChildNode(node)
            }
        }
        // 气体分子沿导管真路径流动
        if assembly.gasPath.count > 2 {
            gasPath = GeoCache.catmullRom(assembly.gasPath, perSegment: 16)
            for _ in 0..<assembly.anim.gasCount {
                let s = NodeKit.node(GeoCache.sphere(radius: 0.075, segments: 24),
                                     Chem3D.clone(Chem3D.colorMaterial(
                                        config.colorEnd, roughness: 0.3, emissive: 0.7)),
                                     at: assembly.gasPath[0], castShadow: false)
                content.addChildNode(s)
                gasMolecules.append(s)
            }
        }
    }

    private func buildPhenomenon() {
        guard let main = mainBuild else { return }
        let c = main.comp
        let center = Vec3(x: c.pos.x, y: c.pos.y + 0.62 * c.scale, z: c.pos.z)
        func emitter(at pos: Vec3, _ spec: ParticleKit.Spec, colored: Bool = false) {
            let system = ParticleKit.system(spec)
            let node = SCNNode()
            node.position = v3(pos)
            node.addParticleSystem(system)
            content.addChildNode(node)
            phenomenonSystems.append((system, spec.birthRate))
            if colored { phenomenonColorSystems.append(system) }
        }
        var spec = ParticleKit.Spec()
        switch config.phenomenon {
        case "bubbles":
            spec.birthRate = 85; spec.lifeSpan = 1.25; spec.velocity = 0.85
            spec.velocityVariation = 0.35; spec.spreading = 14
            spec.acceleration = SCNVector3(0, 0.55, 0)
            spec.size = 0.085; spec.sizeVariation = 0.045
            spec.color = UIColor.white.withAlphaComponent(0.9)
            spec.image = ParticleKit.bubble(); spec.emitterRadius = 0.42 * c.scale
            emitter(at: Vec3(x: center.x, y: c.pos.y + 0.28 * c.scale, z: center.z), spec)
        case "precipitate":
            spec.birthRate = 70; spec.lifeSpan = 1.7; spec.velocity = 0.12
            spec.direction = SCNVector3(0, -1, 0); spec.spreading = 30
            spec.acceleration = SCNVector3(0, -0.55, 0)
            spec.size = 0.07; spec.sizeVariation = 0.035
            spec.color = uiColor(config.colorEnd, alpha: 0.95)
            spec.emitterRadius = 0.45 * c.scale
            emitter(at: Vec3(x: center.x, y: c.pos.y + 1.05 * c.scale, z: center.z), spec, colored: true)
        case "crystals":
            spec.birthRate = 42; spec.lifeSpan = 2.2; spec.velocity = 0.10
            spec.direction = SCNVector3(0, -1, 0); spec.spreading = 36
            spec.acceleration = SCNVector3(0, -0.28, 0)
            spec.size = 0.085; spec.sizeVariation = 0.04
            spec.color = uiColor(config.colorEnd, alpha: 0.95)
            spec.image = ParticleKit.crystal(); spec.blend = .additive
            spec.angularVelocity = 70; spec.emitterRadius = 0.45 * c.scale
            emitter(at: Vec3(x: center.x, y: c.pos.y + 0.95 * c.scale, z: center.z), spec, colored: true)
        case "sparks":
            spec.birthRate = 130; spec.lifeSpan = 0.95; spec.velocity = 2.1
            spec.velocityVariation = 0.8; spec.spreading = 62
            spec.acceleration = SCNVector3(0, -3.4, 0)
            spec.size = 0.075; spec.sizeVariation = 0.03
            spec.color = uiColor(0xFFB020, alpha: 0.98)
            spec.image = ParticleKit.spark(); spec.blend = .additive
            spec.emitterRadius = 0.22 * c.scale
            emitter(at: Vec3(x: center.x, y: c.pos.y + 0.95 * c.scale, z: center.z), spec)
            let light = SCNLight()
            light.type = .omni; light.intensity = 18
            light.color = uiColor(0xFF9A3C)
            light.attenuationStartDistance = 0.4; light.attenuationEndDistance = 7
            let node = SCNNode()
            node.light = light
            node.position = v3(center.x, c.pos.y + 1.1 * c.scale, center.z)
            content.addChildNode(node)
            sparkLight = node
        case "smoke":
            spec.birthRate = 34; spec.lifeSpan = 2.8; spec.velocity = 0.75
            spec.velocityVariation = 0.25; spec.spreading = 20
            spec.acceleration = SCNVector3(0.12, 0.35, 0)
            spec.size = 0.34; spec.sizeVariation = 0.16
            spec.color = UIColor.white.withAlphaComponent(0.22)
            spec.emitterRadius = 0.34 * c.scale
            emitter(at: Vec3(x: center.x, y: c.pos.y + 1.35 * c.scale, z: center.z), spec)
        case "mirror":
            spec.birthRate = 36; spec.lifeSpan = 2.4; spec.velocity = 0.06
            spec.spreading = 90; spec.size = 0.06; spec.sizeVariation = 0.03
            spec.color = uiColor(0xF1F5F9, alpha: 0.95)
            spec.image = ParticleKit.spark(); spec.blend = .additive
            spec.emitterRadius = 0.40 * c.scale
            emitter(at: center, spec)
        case "layers":
            for hex in [config.colorStart, config.colorEnd] {
                var s = ParticleKit.Spec()
                s.birthRate = 34; s.lifeSpan = 2.6; s.velocity = 0.10
                s.spreading = 80; s.size = 0.075; s.sizeVariation = 0.03
                s.color = uiColor(hex, alpha: 0.92); s.emitterRadius = 0.42 * c.scale
                emitter(at: Vec3(x: center.x,
                                 y: c.pos.y + (hex == config.colorStart ? 0.42 : 0.95) * c.scale,
                                 z: center.z), s)
            }
        case "flameColor":
            spec.birthRate = 120; spec.lifeSpan = 0.85; spec.velocity = 1.5
            spec.velocityVariation = 0.4; spec.spreading = 16
            spec.acceleration = SCNVector3(0, 0.8, 0)
            spec.size = 0.24; spec.sizeVariation = 0.10
            spec.color = uiColor(config.colorEnd, alpha: 0.85)
            spec.blend = .additive; spec.emitterRadius = 0.26 * c.scale
            emitter(at: Vec3(x: center.x, y: c.pos.y + 1.15 * c.scale, z: center.z), spec, colored: true)
        case "beam":
            spec.birthRate = 90; spec.lifeSpan = 1.5; spec.velocity = 2.4
            spec.velocityVariation = 0.15
            spec.direction = SCNVector3(1, 0, 0); spec.spreading = 5
            spec.size = 0.05; spec.sizeVariation = 0.02
            spec.color = uiColor(0xEF4444, alpha: 0.95)
            spec.blend = .additive; spec.emitterRadius = 0.10
            emitter(at: Vec3(x: center.x - 1.9, y: center.y + 0.25, z: center.z), spec)
            let beamMat = Chem3D.clone(Chem3D.colorMaterial(0xEF4444, roughness: 1,
                                                            alpha: 0.30, emissive: 1.4))
            beamMat.blendMode = .add
            beamMat.writesToDepthBuffer = false
            let beam = NodeKit.cylinderBetween(
                Vec3(x: center.x - 2.1, y: center.y + 0.25, z: center.z),
                Vec3(x: center.x + 1.9, y: center.y + 0.18, z: center.z),
                radius: 0.055, mat: beamMat)
            beam.castsShadow = false
            beam.renderingOrder = 16
            content.addChildNode(beam)
            beamNode = beam
        default:  // colorChange 等：反应粒子旋涡扩散
            spec.birthRate = 62; spec.lifeSpan = 2.0; spec.velocity = 0.22
            spec.spreading = 95; spec.size = 0.08; spec.sizeVariation = 0.04
            spec.color = uiColor(liquidHexNow, alpha: 0.95)
            spec.emitterRadius = 0.44 * c.scale
            emitter(at: center, spec, colored: true)
        }
    }
    private var liquidHexNow: UInt32 { lerpHex(config.colorStart, config.colorEnd, progress) }

    /// 气泡区粒子：长管口/发生器/尾气瓶内生成→加速上升→液面破裂
    /// （寿命=上升高/平均速度，粒子恰在液面消失，不穿出液面）
    private func buildBubbleZones() {
        for zone in assembly.bubbleZones {
            var spec = ParticleKit.Spec()
            spec.birthRate = CGFloat(zone.rate)
            spec.velocity = 0.55
            spec.velocityVariation = 0.22
            spec.acceleration = SCNVector3(0, 0.85, 0)
            // 匀加速上升距离 riseHeight 的时间解（v0=0.55, a=0.85）
            let v0 = 0.55, a = 0.85
            spec.lifeSpan = CGFloat((sqrt(v0 * v0 + 2 * a * zone.riseHeight)
                                     - v0) / a)
            spec.spreading = 16
            spec.size = CGFloat(zone.size)
            spec.sizeVariation = CGFloat(zone.size * 0.55)
            spec.color = UIColor.white.withAlphaComponent(0.92)
            spec.image = ParticleKit.bubble()
            spec.emitterRadius = zone.radius
            let system = ParticleKit.system(spec)
            let node = SCNNode()
            node.position = v3(zone.center)
            node.addParticleSystem(system)
            content.addChildNode(node)
            bubbleZoneSystems.append((system, CGFloat(zone.rate)))
        }
    }

    /// 指针表真指针：表盘贴图烘焙指针由重绘表盘面覆盖（同刻度无指针，
    /// 动画层叠加不动模型资产），指针节点绕表盘中心弹簧偏转。
    /// 表盘面局部坐标源自 Apparatus3D.buildMeter：面心 (0,0.86,0.34)
    /// 尺寸 0.78×0.50，贴图中心 (170,180.4)/340×220 → 枢轴 (0,0.70)。
    private func buildNeedle() {
        guard let meterId = assembly.anim.needleMeterId,
              let meter = builds.first(where: { $0.comp.id == meterId }),
              !meter.comp.name.contains("pH") else { return }
        let tex = LabelKit.texture("meter-dial-clean", size: CGSize(width: 340, height: 220)) { _, size in
            uiColor(0xE0F7FA).setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size),
                         cornerRadius: 18).fill()
            let center = CGPoint(x: size.width / 2, y: size.height * 0.82)
            for i in 0...10 {
                let a = Double.pi * (1 - Double(i) / 10)
                let r1: CGFloat = 118, r2: CGFloat = i % 5 == 0 ? 92 : 104
                let path = UIBezierPath()
                path.move(to: CGPoint(x: center.x + CGFloat(cos(a)) * r1,
                                      y: center.y - CGFloat(sin(a)) * r1))
                path.addLine(to: CGPoint(x: center.x + CGFloat(cos(a)) * r2,
                                         y: center.y - CGFloat(sin(a)) * r2))
                uiColor(0x334155).setStroke()
                path.lineWidth = i % 5 == 0 ? 5 : 3
                path.stroke()
            }
        }
        let faceMat = SCNMaterial()
        faceMat.lightingModel = .physicallyBased
        faceMat.diffuse.contents = tex
        faceMat.roughness.contents = 0.22
        faceMat.emission.contents = tex
        faceMat.emission.intensity = 0.45
        let face = NodeKit.node(GeoCache.plane(0.78, 0.50), faceMat,
                                at: Vec3(x: 0, y: 0.86, z: 0.346),
                                castShadow: false)
        meter.root.addChildNode(face)
        // 指针：枢轴节点 + 针体（指向 +Y，rotation.z=π/2 为零位左偏）
        let pivot = SCNNode()
        pivot.position = v3(0, 0.70, 0.362)
        pivot.eulerAngles = v3(0, 0, needleAngle)
        let needleMat = Chem3D.clone(Chem3D.colorMaterial(
            0xDC2626, roughness: 0.4, emissive: 0.35))
        let needle = NodeKit.node(
            GeoCache.box(0.022, 0.30, 0.012, chamfer: 0.004), needleMat,
            at: Vec3(x: 0, y: 0.115, z: 0), castShadow: false)
        pivot.addChildNode(needle)
        let tail = NodeKit.node(
            GeoCache.box(0.030, 0.075, 0.012, chamfer: 0.004), needleMat,
            at: Vec3(x: 0, y: -0.038, z: 0), castShadow: false)
        pivot.addChildNode(tail)
        let hub = NodeKit.node(
            GeoCache.cylinder(radius: 0.035, height: 0.025, radial: 28),
            Chem3D.clone(Chem3D.colorMaterial(0x083344, roughness: 0.4)),
            at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
        hub.eulerAngles = v3(.pi / 2, 0, 0)
        pivot.addChildNode(hub)
        meter.root.addChildNode(pivot)
        needlePivot = pivot
    }

    /// 正极/阴极表面附着气泡：贴板面出生→附着长大（微颤）→脱离
    /// 上升至液面破裂消失，周期错相（种子确定性分布，不随机跳变）
    private func buildCathodeBubbles() {
        guard let zone = assembly.anim.cathodeBubbles else { return }
        let mat = Chem3D.clone(Chem3D.colorMaterial(
            0xF8FAFC, roughness: 0.08, alpha: 0.55, emissive: 0.25))
        mat.blendMode = .alpha
        mat.writesToDepthBuffer = false
        for i in 0..<26 {
            let fx = Double((i * 37) % 17) / 16 - 0.5
            let fy = Double((i * 53) % 19) / 18
            let home = Vec3(x: zone.center.x + fx * zone.radius * 1.5,
                            y: zone.center.y + fy * zone.riseHeight * 0.55,
                            z: zone.center.z + 0.035)
            let node = NodeKit.node(
                GeoCache.sphere(radius: zone.size, segments: 20), mat,
                at: home, castShadow: false)
            node.renderingOrder = 8
            content.addChildNode(node)
            cathodeBubbles.append((node, Double(i) / 26, home))
        }
    }

    /// 电子沿真导线路径、离子在溶液区内带身份标签迁移（组装计划驱动；
    /// 无外电路的场景如金属腐蚀不画电子流）
    private func buildElectroFlow() {
        if assembly.electronPath.count > 1 {
            electronPathPoints = GeoCache.catmullRom(assembly.electronPath,
                                                     perSegment: 20)
            for _ in 0..<assembly.anim.electronCount {
                let group = SCNNode()
                let ball = NodeKit.node(GeoCache.sphere(radius: 0.085, segments: 28),
                                        Chem3D.clone(Chem3D.colorMaterial(
                                            Chem3D.amberHex, roughness: 0.3, emissive: 1.5)),
                                        at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
                group.addChildNode(ball)
                // 发光晕：加色透明球随脉冲呼吸，电子在导线上可读不刺眼
                let haloMat = Chem3D.clone(Chem3D.colorMaterial(
                    Chem3D.amberHex, roughness: 1, alpha: 0.20, emissive: 1.3))
                haloMat.blendMode = .add
                haloMat.writesToDepthBuffer = false
                let halo = NodeKit.node(GeoCache.sphere(radius: 0.17, segments: 20),
                                        haloMat, at: Vec3(x: 0, y: 0, z: 0),
                                        castShadow: false)
                halo.renderingOrder = 14
                group.addChildNode(halo)
                electronHalos.append(halo)
                let tag = LabelKit.plateNode("e⁻", active: true, height: 0.16)
                tag.position = v3(0, 0.17, 0)
                group.addChildNode(tag)
                group.position = v3(assembly.electronPath[0])
                content.addChildNode(group)
                electrons.append(group)
            }
        }
        guard !assembly.ionZones.isEmpty else { return }
        for i in 0..<12 {
            let cation = i % 2 == 0
            let group = SCNNode()
            let ball = NodeKit.node(GeoCache.sphere(radius: 0.105, segments: 28),
                                    Chem3D.clone(Chem3D.colorMaterial(
                                        cation ? 0x2563EB : 0xDC2626,
                                        roughness: 0.3, emissive: 0.45)),
                                    at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
            group.addChildNode(ball)
            let tag = LabelKit.plateNode(
                cation ? assembly.cationLabel : assembly.anionLabel,
                active: false, height: 0.15)
            tag.position = v3(0, 0.19, 0)
            group.addChildNode(tag)
            content.addChildNode(group)
            // (节点, 是否阳离子, 相位偏移, 高度层 0..1)
            ions.append((group, cation, Double(i) / 12,
                         Double(i % 4) / 3))
        }
    }

    // MARK: 状态应用（SwiftUI updateUIView， 主线程）
    func apply(progress: Double, activeIndex: Int, showLabels: Bool,
               amount: Double, paramValue: Double,
               electroReversed: Bool = false, wireConnected: Bool = true,
               animationOutcome: StepAnimationOutcome = .correct) {
        self.progress = progress
        self.amount = amount
        self.showLabelsState = showLabels
        choreoParams = StepAnimationParameters.make(
            config: config, paramValue: paramValue, amount: amount)
        if let choreography {
            choreoFrame = StepAnimationEngine.frame(
                choreography: choreography, progress: progress,
                parameters: choreoParams, outcome: animationOutcome)
        }
        self.electroReversed = electroReversed
        self.wireConnected = wireConnected
        for mat in wireMaterials {
            // 导线电子发光：接通时琥珀辉光越过 Bloom 阈值，
            // 断开即熄（与电子粒子冻结/反向同一状态机）
            mat.emission.intensity = wireConnected ? 0.62 : 0.0
        }
        // 指针目标：接通按进度偏转、断开回零、反接反偏（弹簧在 tick
        // 积分出过冲回摆）；气泡区出生率随进度/接通状态
        if needlePivot != nil {
            let deflection = wireConnected
                ? (0.18 + 0.62 * progress) * (electroReversed ? -0.55 : 1)
                : 0
            needleTarget = Double.pi / 2 - deflection * Double.pi * 0.92
        }
        for (system, base) in bubbleZoneSystems {
            system.birthRate = base * CGFloat(
                progress < 0.03 ? 0 : 0.35 + 0.85 * progress)
        }
        let liquidHex = choreoFrame.map {
            lerpHex(config.colorStart, config.colorEnd, $0.colorT)
        } ?? liquidHexNow
        for b in builds {
            let isMain = b.comp.isMain
            if let liquid = b.liquids.first {
                if let range = assembly.anim.fillOverrides[b.comp.id] {
                    // 标杆液面：发生器下降/除杂恒定/尾气上升/原电池微降
                    liquid.setFill(range.from
                                   + (range.to - range.from) * progress)
                    if isMain { liquid.setColor(liquidHex) }
                } else if isMain {
                    liquid.setColor(liquidHex)
                    if b.comp.kind == .burette {
                        liquid.setFill(0.88 - 0.58 * progress)
                    } else if config.template == "titration" {
                        liquid.setFill(0.42 + 0.38 * progress)
                    } else {
                        liquid.setFill(0.35 + 0.50 * progress
                                       + (choreoFrame?.liquidTransfer ?? 0)
                                       * 0.06)
                    }
                }
            }
            if let gas = b.gasLiquid {
                gas.setColor(config.colorEnd)
                gas.setFill(config.template == "gasPrep" ? progress : 0.25 * progress)
            }
            if let mirror = b.mirrorMaterial {
                mirror.transparency = config.phenomenon == "mirror"
                    ? CGFloat(0.15 + 0.75 * progress) : 0
            }
            if let sediment = b.sediment {
                let s = 0.35 + 0.85 * progress
                sediment.scale = v3(s, s, s)
            }
            if let deposit = b.deposit {
                deposit.scale = v3(1, 0.15 + 0.85 * progress, 1)
            }
            if b.comp.id == assembly.anim.anodeThinningId,
               let base = baseScales[b.comp.id] {
                // 锌片溶解变薄：厚度方向随进度缩减（板面不变，浸入段
                // 视觉上被啃薄），断开导线后停在当前厚度
                let thin = 1 - assembly.anim.anodeThinAmount * progress
                b.root.scale = v3(base.x, base.y, base.z * thin)
            }
            if let column = b.column {
                let top = 0.55 + 1.25 * progress
                column.scale = v3(1, max(top - 0.18, 0.1) / 1.0, 1)
                column.position = v3(-0.02, 0.18 + (top - 0.18) / 2, 0)
            }
            if let flame = b.flame {
                let on = heating && progress > 0.04
                let gate = choreoFrame?.flameGate ?? 1
                flame.setIntensity(on
                    ? (0.55 + 0.65 * progress) * max(gate, 0.001) : 0)
                flame.setTint(config.phenomenon == "flameColor" ? config.colorEnd : nil)
            }
            for (system, base, tag) in b.particles {
                switch tag {
                case "steam": system.birthRate = heating ? base * CGFloat(0.3 + progress) : 0
                case "drip": system.birthRate = base * CGFloat(0.25 + 0.95 * progress)
                default: system.birthRate = base
                }
            }
        }
        let intensity = (0.25 + 0.75 * progress) * (0.6 + amount / 30)
            * (choreoFrame.map { 0.25 + 0.75 * $0.phenomenonIntensity } ?? 1)
        for (system, base) in phenomenonSystems {
            system.birthRate = base * CGFloat(min(max(intensity, 0.05), 1.8))
        }
        for system in phenomenonColorSystems {
            system.particleColor = uiColor(
                config.phenomenon == "precipitate" || config.phenomenon == "crystals"
                    ? config.colorEnd : liquidHex, alpha: 0.95)
        }
        if let beam = beamNode {
            beam.opacity = CGFloat(0.35 + 0.65 * progress)
        }
        // 标签显隐 + 步骤高亮切换
        for (label, _, _) in labels { label.isHidden = !showLabels }
        for node in labelLeaderNodes { node.isHidden = !showLabels }
        if activeIndex != self.activeIndex {
            self.activeIndex = activeIndex
            for (label, id, name) in labels {
                if let geo = label.geometry {
                    geo.materials = [LabelKit.plateMaterial(name, active: id == activeIndex)]
                }
            }
        }
    }

    /// 编排锚点: 主器口/液面/酒精灯芯/当前器材, 由组装后 builds 派生
    private func stepAnchors() -> StepAnimationAnchors {
        let main = mainBuild
        let mainPos = main?.comp.pos ?? Vec3(x: 0, y: -1.45, z: 0.2)
        let mainScale = main?.comp.scale ?? 1.4
        // height 为标签高(本体高约 height-0.32), 器口据此估算
        let mainHeight = max((main?.height ?? 1.6) - 0.32, 0.6) * mainScale
        let lamp = builds.first(where: { $0.comp.kind == .lamp })
        let active = builds.indices.contains(activeIndex)
            ? builds[activeIndex] : main
        return StepAnimationAnchors(
            mainBase: mainPos,
            mainMouth: Vec3(x: mainPos.x, y: mainPos.y + mainHeight,
                            z: mainPos.z),
            mainLiquidY: mainPos.y + mainHeight * 0.55,
            mainRadius: 0.55 * mainScale,
            lampBase: lamp?.comp.pos,
            lampWick: lamp.map {
                Vec3(x: $0.comp.pos.x,
                     y: $0.comp.pos.y + 1.05 * $0.comp.scale,
                     z: $0.comp.pos.z)
            },
            activeBase: active?.comp.pos ?? mainPos,
            benchY: -1.45)
    }
    /// 离屏释放编排层节点与粒子池(dismantle 调用)
    func releaseChoreographer() {
        choreographer?.release()
        choreographer = nil
        choreoFrame = nil
    }

    override func tick(time: Double, dt: Double) {
        // 仪器高亮平滑交叉淡化（恒定辉光，不脉冲、不闪烁、无圆环）
        if highlightWeights.count == builds.count {
            let k = min(1, dt * 5)
            for i in builds.indices {
                let target = i == activeIndex ? 1.0 : 0.0
                highlightWeights[i] += (target - highlightWeights[i]) * k
                for (mat, weight) in builds[i].materials {
                    mat.emission.intensity = CGFloat(0.30 * highlightWeights[i] * weight)
                }
            }
        }
        // 物料一条龙：粒子由当前仪器连续流向主反应器（无弧线轨迹绘制）
        if let main = mainBuild, builds.indices.contains(activeIndex) {
            let from = builds[activeIndex].comp
            let to = main.comp
            let assembledIn = [.electrode, .meter, .power, .tube, .wire]
                .contains(from.kind)
            let flowing = from.id != to.id && !assembledIn
                && progress > 0.02 && progress < 0.99
            let a = Vec3(x: from.pos.x, y: from.pos.y + 1.55 * from.scale, z: from.pos.z)
            let b = Vec3(x: to.pos.x, y: to.pos.y + 1.85 * to.scale, z: to.pos.z)
            let mid = Vec3(x: (a.x + b.x) / 2, y: max(a.y, b.y) + 0.55, z: (a.z + b.z) / 2)
            for (i, node) in flowParticles.enumerated() {
                node.isHidden = !flowing
                guard flowing else { continue }
                let t = (time * 0.38 + Double(i) / Double(flowParticles.count))
                    .truncatingRemainder(dividingBy: 1)
                let u = 1 - t
                node.position = v3(u * u * a.x + 2 * u * t * mid.x + t * t * b.x,
                                   u * u * a.y + 2 * u * t * mid.y + t * t * b.y,
                                   u * u * a.z + 2 * u * t * mid.z + t * t * b.z)
                let s = 0.55 + 0.65 * sin(t * .pi)
                node.scale = v3(s, s, s)
                node.opacity = CGFloat(sin(t * .pi))
            }
        }
        for b in builds {
            b.flame?.flicker(time: time, phase: Double(b.comp.id) * 1.7)
            if let drop = b.drop {
                let phase = (time * 0.65 + Double(b.comp.id) * 0.37)
                    .truncatingRemainder(dividingBy: 1)
                drop.position.y = Float(b.dropBaseY - phase * 0.42)
                let s = 0.7 + 0.5 * sin(phase * .pi)
                drop.scale = v3(0.8 * s, 1.25 * s, 0.8 * s)
                drop.isHidden = progress < 0.03
            }
            if let liquid = b.liquids.first, b.comp.isMain {
                liquid.node.eulerAngles = v3(0.008 * sin(time * 2.1), 0,
                                             0.008 * cos(time * 1.7))
            }
        }
        if let light = sparkLight?.light {
            light.intensity = CGFloat(10 + 22 * progress * (0.88 + 0.12 * sin(time * 3.1)))
        }
        // 电子沿真导线路径、离子在溶液区内向两极迁移：
        // 相位驱动——断开冻结、充/放电（反接）反向，身份不变
        if wireConnected {
            electroPhase += dt * (electroReversed ? -1 : 1)
        }
        if electronPathPoints.count > 1 {
            // 电子速度取原型/标杆参数，随进度加快（电流感），断开冻结
            let speed = assembly.anim.electronSpeed * (0.65 + 0.7 * progress)
            for (i, e) in electrons.enumerated() {
                e.isHidden = !wireConnected
                var t = (electroPhase * speed + Double(i) / Double(electrons.count))
                    .truncatingRemainder(dividingBy: 1)
                if t < 0 { t += 1 }
                let idx = min(Int(t * Double(electronPathPoints.count - 1)),
                              electronPathPoints.count - 1)
                e.position = v3(electronPathPoints[idx])
                let pulse = wireConnected ? 1.0 + 0.14 * sin(time * 6 + Double(i)) : 1.0
                e.scale = v3(pulse, pulse, pulse)
                if electronHalos.indices.contains(i) {
                    let halo = 0.85 + 0.35 * sin(time * 4.2 + Double(i) * 1.3)
                    electronHalos[i].scale = v3(halo, halo, halo)
                    electronHalos[i].opacity = wireConnected ? 0.85 : 0
                }
            }
        }
        // 指针弹簧物理：欠阻尼二阶系统（k=42, c=7.4, ζ≈0.57），
        // 接通/断开/反接时过冲约一成后回摆停稳，另加微小电流颤动
        if let pivot = needlePivot, dt > 0 {
            let steps = 3
            let h = dt / Double(steps)
            for _ in 0..<steps {
                let accel = 42 * (needleTarget - needleAngle)
                    - 7.4 * needleVelocity
                needleVelocity += accel * h
                needleAngle += needleVelocity * h
            }
            let tremor = wireConnected ? 0.004 * sin(time * 23) : 0
            pivot.eulerAngles = v3(0, 0, needleAngle + tremor)
        }
        // 阴极附着气泡周期：0–0.62 附着长大微颤，0.62–1 脱离加速
        // 上升到液面并缩小破裂；断开/未开始时静止贴附不生长
        if let zone = assembly.anim.cathodeBubbles {
            let surfaceY = zone.center.y + zone.riseHeight
            for bubble in cathodeBubbles {
                let cycle = wireConnected && progress > 0.03
                    ? (time * (0.16 + 0.20 * progress) + bubble.seed)
                        .truncatingRemainder(dividingBy: 1)
                    : bubble.seed * 0.5
                if cycle < 0.62 {
                    let grow = 0.30 + 0.85 * (cycle / 0.62)
                    bubble.node.position = v3(
                        bubble.home.x + 0.006 * sin(time * 9 + bubble.seed * 40),
                        bubble.home.y, bubble.home.z)
                    bubble.node.scale = v3(grow, grow * 0.92, grow)
                    bubble.node.opacity = 0.95
                } else {
                    let rise = (cycle - 0.62) / 0.38
                    let y = bubble.home.y
                        + (surfaceY - bubble.home.y) * rise * rise
                    let shrink = 1.15 * (1 - 0.75 * max(rise - 0.8, 0) / 0.2)
                    bubble.node.position = v3(
                        bubble.home.x + 0.03 * sin(rise * 9 + bubble.seed * 30),
                        y, bubble.home.z + 0.02 * rise)
                    bubble.node.scale = v3(shrink, shrink, shrink)
                    bubble.node.opacity = CGFloat(0.95 * (1 - rise * 0.55))
                }
                bubble.node.isHidden = progress < 0.02
            }
        }
        if !assembly.ionZones.isEmpty {
            for (i, ion) in ions.enumerated() {
                let (node, cation, offset, level) = ion
                let zone = assembly.ionZones[i % assembly.ionZones.count]
                var t = (electroPhase * assembly.anim.ionSpeed + offset)
                    .truncatingRemainder(dividingBy: 1)
                if t < 0 { t += 1 }
                // 阳离子向右极（阴极/正极）、阴离子向左极迁移
                let x = zone.centerX + (cation
                    ? (-zone.halfSpan + t * 2 * zone.halfSpan)
                    : (zone.halfSpan - t * 2 * zone.halfSpan))
                let y = zone.baseY + level * max(zone.topY - zone.baseY, 0.1)
                node.position = v3(x, y, zone.z)
                node.opacity = wireConnected ? 1 : 0.45
            }
        }
        // 步骤动画编排帧落地: 自动化演出+道具+现象池(相位由进度派生, 暂停冻结)
        if let choreographer, let choreography, let frame = choreoFrame,
           choreography.steps.indices.contains(frame.stepIndex) {
            choreographer.apply(
                frame: frame, step: choreography.steps[frame.stepIndex],
                anchors: stepAnchors(), params: choreoParams,
                colorStart: config.colorStart, colorEnd: config.colorEnd,
                phase: progress * choreography.totalDuration,
                time: time, dt: dt, showLabels: showLabelsState)
        }
        // 气体分子沿导管
        if gasPath.count > 2 {
            let speed = assembly.anim.gasSpeed * (0.6 + 0.8 * progress)
            for (i, molecule) in gasMolecules.enumerated() {
                let t = (time * speed + Double(i) / Double(gasMolecules.count))
                    .truncatingRemainder(dividingBy: 1)
                let idx = min(Int(t * Double(gasPath.count - 1)), gasPath.count - 1)
                molecule.position = v3(gasPath[idx])
                let pulse = 0.85 + 0.30 * sin(time * 5 + Double(i) * 1.7)
                molecule.scale = v3(pulse, pulse, pulse)
                molecule.isHidden = progress < 0.03
            }
        }
    }
}

// MARK: - 分子 / 晶体场景控制器

final class MoleculeSceneController: ChemSceneController {
    let model: MoleculeModel
    private let group = SCNNode()
    private var atomSpheres: [SCNNode] = []
    private var atomMaterials: [SCNMaterial] = []
    private var atomLabels: [SCNNode] = []
    private var bondNodes: [(SCNNode, Double)] = []   // (节点, 键长)
    private var bondGroup = SCNNode()
    private var selectionRing: SCNNode!
    private var mode: MoleculeRenderMode = .ballStick
    private var selected: Int?

    init(model: MoleculeModel) {
        self.model = model
        super.init(worldOffsetY: 0, preset: .molecule)
        let extent = max(model.atoms.map { $0.pos.length }.max() ?? 1, 0.8)
        defaultAzimuth = 0.7
        defaultElevation = 0.42
        defaultDistance = extent * 3.35 + 2.1
        rotateNode = group
        build(extent: extent)
        placeDefaultCamera()
    }

    private func atomRadius(_ el: String, mode: MoleculeRenderMode) -> Double {
        let base = ElementStyle.radius(el)
        switch mode {
        case .ballStick: return base * 0.62
        case .spaceFill: return base * 1.52
        case .stick: return 0.15 + base * 0.06
        }
    }
    private func bondRadius(_ mode: MoleculeRenderMode) -> Double {
        mode == .stick ? 0.125 : 0.082
    }

    private func build(extent: Double) {
        // 展示台面：低矮哑光深色圆台（无发光光环，避免青色弧线与地面球体观感）
        let groundY = -(extent + 1.05)
        let discMat = Chem3D.clone(Chem3D.colorMaterial(0x10262B, roughness: 0.95))
        let disc = NodeKit.node(GeoCache.cylinder(radius: extent + 0.85, height: 0.07, radial: 72),
                                discMat, at: Vec3(x: 0, y: groundY, z: 0), castShadow: false)
        world.addChildNode(disc)
        world.addChildNode(group)
        // 晶胞棱边
        if model.isCrystal {
            let ex = (model.atoms.map { abs($0.x) }.max() ?? 1) + 0.14
            let ey = (model.atoms.map { abs($0.y) }.max() ?? 1) + 0.14
            let ez = (model.atoms.map { abs($0.z) }.max() ?? 1) + 0.14
            let corners = [Vec3(x: -ex, y: -ey, z: -ez), Vec3(x: ex, y: -ey, z: -ez),
                           Vec3(x: ex, y: ey, z: -ez), Vec3(x: -ex, y: ey, z: -ez),
                           Vec3(x: -ex, y: -ey, z: ez), Vec3(x: ex, y: -ey, z: ez),
                           Vec3(x: ex, y: ey, z: ez), Vec3(x: -ex, y: ey, z: ez)]
            let edges = [(0, 1), (1, 2), (2, 3), (3, 0), (4, 5), (5, 6), (6, 7), (7, 4),
                         (0, 4), (1, 5), (2, 6), (3, 7)]
            let edgeMat = Chem3D.clone(Chem3D.colorMaterial(0x7DD3CE, roughness: 0.6,
                                                            alpha: 0.55, emissive: 0.12))
            edgeMat.blendMode = .alpha
            for (a, b) in edges {
                let edge = NodeKit.cylinderBetween(corners[a], corners[b],
                                                   radius: 0.02, mat: edgeMat, radial: 16)
                edge.castsShadow = false
                group.addChildNode(edge)
            }
        }
        // 化学键（半键着色：每半段用所属原子颜色；双/三键平行偏移）
        group.addChildNode(bondGroup)
        var bondMats: [String: SCNMaterial] = [:]
        func bondMat(_ el: String) -> SCNMaterial {
            if let m = bondMats[el] { return m }
            let m = Chem3D.clone(Chem3D.colorMaterial(ElementStyle.hex(el),
                                                      roughness: 0.34, metalness: 0.25))
            bondMats[el] = m
            return m
        }
        for bond in model.bonds {
            guard model.atoms.indices.contains(bond.a),
                  model.atoms.indices.contains(bond.b) else { continue }
            let a = model.atoms[bond.a], b = model.atoms[bond.b]
            let pa = a.pos, pb = b.pos
            let axis = (pb - pa).normalized
            let ref = abs(axis.y) > 0.9 ? Vec3(x: 1, y: 0, z: 0) : Vec3(x: 0, y: 1, z: 0)
            let perp = axis.cross(ref).normalized
            let offsets: [Double] = bond.order == 1 ? [0]
                : (bond.order == 2 ? [-0.11, 0.11] : [-0.15, 0, 0.15])
            let mid = (pa + pb) * 0.5
            for off in offsets {
                let shift = perp * off
                for (from, to, el) in [(pa + shift, mid + shift, a.el),
                                       (mid + shift, pb + shift, b.el)] {
                    let node = NodeKit.cylinderBetween(from, to,
                                                       radius: bondRadius(mode),
                                                       mat: bondMat(el), radial: 36)
                    bondGroup.addChildNode(node)
                    bondNodes.append((node, (to - from).length))
                }
            }
        }
        // 原子球（PBR + 清漆高光；金属元素高金属度）
        let metals: Set<String> = ["Na", "Cs", "Ca", "Zn", "Cu", "Fe", "Mg", "Si"]
        for (i, atom) in model.atoms.enumerated() {
            let mat = Chem3D.clone(Chem3D.colorMaterial(
                ElementStyle.hex(atom.el), roughness: 0.30,
                metalness: metals.contains(atom.el) ? 0.88 : 0.05))
            mat.clearCoat.contents = 0.65
            mat.clearCoatRoughness.contents = 0.22
            mat.emission.contents = uiColor(ElementStyle.hex(atom.el))
            mat.emission.intensity = 0.05
            let r = atomRadius(atom.el, mode: mode)
            let sphere = NodeKit.node(GeoCache.unitSphere(), mat, at: atom.pos,
                                      name: "atom-\(i)")
            sphere.scale = v3(r, r, r)
            group.addChildNode(sphere)
            atomSpheres.append(sphere)
            atomMaterials.append(mat)
            let label = LabelKit.plateNode(atom.el, active: false, height: 0.24)
            label.position = v3(atom.x, atom.y + r + 0.20, atom.z)
            label.name = "atomlabel-\(i)"
            group.addChildNode(label)
            atomLabels.append(label)
        }
        // 选中光环
        let ringMat = Chem3D.clone(Chem3D.colorMaterial(Chem3D.amberHex, roughness: 0.4,
                                                        alpha: 0.95, emissive: 1.3))
        ringMat.blendMode = .alpha
        ringMat.writesToDepthBuffer = false
        selectionRing = NodeKit.node(GeoCache.torus(ring: 1, pipe: 0.045), ringMat,
                                     at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
        selectionRing.constraints = [SCNBillboardConstraint()]
        selectionRing.renderingOrder = 32
        selectionRing.isHidden = true
        group.addChildNode(selectionRing)
    }

    func apply(mode: MoleculeRenderMode, showLabels: Bool, showBonds: Bool,
               selected: Int?) {
        if mode != self.mode {
            self.mode = mode
            for (i, atom) in model.atoms.enumerated() {
                let r = atomRadius(atom.el, mode: mode)
                atomSpheres[i].runAction(.scale(to: CGFloat(r), duration: 0.45))
                let target = v3(atom.x, atom.y + r + 0.20, atom.z)
                atomLabels[i].runAction(.move(to: target, duration: 0.45))
            }
            for (node, len) in bondNodes {
                let r = bondRadius(mode)
                node.scale = v3(r, len, r)
            }
        }
        bondGroup.isHidden = !showBonds || mode == .spaceFill
        for label in atomLabels { label.isHidden = !showLabels }
        if selected != self.selected {
            self.selected = selected
            for (i, mat) in atomMaterials.enumerated() {
                if i == selected {
                    mat.emission.contents = uiColor(Chem3D.amberHex)
                    mat.emission.intensity = 0.55
                } else {
                    mat.emission.contents = uiColor(ElementStyle.hex(model.atoms[i].el))
                    mat.emission.intensity = 0.05
                }
            }
            // 选中只靠原子辉光（上方 emission），不画圆环/圆弧
            selectionRing.isHidden = true
        }
    }

    override func tick(time: Double, dt: Double) {
        // 无圆环脉冲：选中辉光恒定，不闪烁
    }

    /// 点选原子（hitTest 真 3D 球体）
    func pickAtom(at point: CGPoint, in view: SCNView) -> Int? {
        let hits = view.hitTest(point, options: [
            SCNHitTestOption.rootNode: group,
            SCNHitTestOption.ignoreHiddenNodes: true,
        ])
        for hit in hits {
            var node: SCNNode? = hit.node
            while let n = node {
                if let name = n.name, name.hasPrefix("atom-"),
                   let idx = Int(name.dropFirst(5)) {
                    return idx
                }
                node = n.parent
            }
        }
        return nil
    }
}

// MARK: - 虚拟实验场景（共用仪器工厂的专用布景）

enum VirtualSceneKind: String {
    case galvanic, electrolysis, gas, flame, colloid
}
struct VirtualSceneParams: Equatable {
    var progress: Double = 0.4
    var intensity: Double = 0.7
    var colorHex: UInt32 = 0x14B8A6
    var secondaryHex: UInt32 = 0x0EA5E9
    var flag: Bool = false
    var value: Double = 0
}

final class VirtualSceneController: ChemSceneController {
    let kind: VirtualSceneKind
    private let content = SCNNode()
    private var builds: [ComponentBuild] = []
    private var electrons: [SCNNode] = []
    private var ions: [(SCNNode, Bool, Double, Double)] = []
    private var gasMolecules: [SCNNode] = []
    private var gasPath: [Vec3] = []
    private var beamNode: SCNNode?
    private var beamMaterial: SCNMaterial?
    private var depositNode: SCNNode?
    private var sedimentNode: SCNNode?
    private var bubbleSystems: [(SCNParticleSystem, CGFloat)] = []
    private var params = VirtualSceneParams()
    private var labels: [SCNNode] = []

    init(kind: VirtualSceneKind, params: VirtualSceneParams) {
        self.kind = kind
        self.params = params
        // 虚拟实验逐原型调光：原电池/电解=电化学、气体=气体、
        // 焰色=加热、胶体=分离（丁达尔光束靠轮廓光衬）
        let preset: ChemLightingPreset
        switch kind {
        case .galvanic, .electrolysis: preset = .electrochemistry
        case .gas: preset = .gas
        case .flame: preset = .heating
        case .colloid: preset = .separation
        }
        super.init(worldOffsetY: 0.30, preset: preset)
        defaultAzimuth = 0.38
        defaultElevation = 0.32
        defaultDistance = 9.4
        addLabSet(to: world, benchWidth: 8.4)
        world.addChildNode(content)
        rotateNode = content
        switch kind {
        case .galvanic: buildGalvanic()
        case .electrolysis: buildElectrolysis()
        case .gas: buildGas()
        case .flame: buildFlame()
        case .colloid: buildColloid()
        }
        placeDefaultCamera()
        apply(params)
    }

    private func addComp(id: Int, name: String, kind: ApparatusKind,
                         x: Double, z: Double = 0.1, scale: Double = 1.3,
                         isMain: Bool = false, liquidHex: UInt32,
                         heating: Bool = false, label: Bool = true) -> ComponentBuild {
        let comp = SceneComponent(id: id, name: name, kind: kind,
                                  pos: Vec3(x: x, y: -1.45, z: z), scale: scale,
                                  isMain: isMain)
        let b = ApparatusFactory.build(comp, liquidHex: liquidHex, heating: heating)
        content.addChildNode(b.root)
        builds.append(b)
        if label {
            let node = LabelKit.plateNode(name, active: false, height: 0.30)
            node.position = v3(x, -1.45 + (b.height + 0.34) * scale, z)
            content.addChildNode(node)
            labels.append(node)
        }
        return b
    }
    private func addLabel(_ text: String, at pos: Vec3, active: Bool = false) {
        let node = LabelKit.plateNode(text, active: active, height: 0.28)
        node.position = v3(pos)
        content.addChildNode(node)
        labels.append(node)
    }
    private func bubbles(at pos: Vec3, rate: CGFloat, radius: Double,
                         hex: UInt32 = 0xFFFFFF) {
        var spec = ParticleKit.Spec()
        spec.birthRate = rate; spec.lifeSpan = 1.2; spec.velocity = 0.9
        spec.velocityVariation = 0.35; spec.spreading = 14
        spec.acceleration = SCNVector3(0, 0.6, 0)
        spec.size = 0.085; spec.sizeVariation = 0.045
        spec.color = uiColor(hex, alpha: 0.9)
        spec.image = ParticleKit.bubble(); spec.emitterRadius = radius
        let system = ParticleKit.system(spec)
        let node = SCNNode()
        node.position = v3(pos)
        node.addParticleSystem(system)
        content.addChildNode(node)
        bubbleSystems.append((system, rate))
    }
    private func electronFlow(count: Int = 9) {
        for _ in 0..<count {
            let group = SCNNode()
            group.addChildNode(NodeKit.node(
                GeoCache.sphere(radius: 0.085, segments: 28),
                Chem3D.clone(Chem3D.colorMaterial(Chem3D.amberHex, roughness: 0.3,
                                                  emissive: 1.5)),
                at: Vec3(x: 0, y: 0, z: 0), castShadow: false))
            let tag = LabelKit.plateNode("e⁻", active: true, height: 0.16)
            tag.position = v3(0, 0.17, 0)
            group.addChildNode(tag)
            content.addChildNode(group)
            electrons.append(group)
        }
    }
    private func ionFlow(centerX: Double, baseY: Double, span: Double) {
        for i in 0..<12 {
            let toLeft = i % 2 == 0
            let group = SCNNode()
            group.addChildNode(NodeKit.node(
                GeoCache.sphere(radius: 0.105, segments: 28),
                Chem3D.clone(Chem3D.colorMaterial(toLeft ? 0x2563EB : 0xDC2626,
                                                  roughness: 0.3, emissive: 0.45)),
                at: Vec3(x: 0, y: 0, z: 0), castShadow: false))
            let tag = LabelKit.plateNode(toLeft ? "+" : "−", active: false, height: 0.15)
            tag.position = v3(0, 0.19, 0)
            group.addChildNode(tag)
            content.addChildNode(group)
            ions.append((group, toLeft, Double(i) / 12, 0.35 + Double(i % 4) * 0.26))
        }
        _ = centerX; _ = baseY; _ = span
    }

    private func buildGalvanic() {
        let left = addComp(id: 0, name: "ZnSO₄ 溶液", kind: .beaker, x: -1.75,
                           scale: 1.32, isMain: true, liquidHex: 0xCBD5E1)
        let right = addComp(id: 1, name: "CuSO₄ 溶液", kind: .beaker, x: 1.75,
                            scale: 1.32, liquidHex: 0x2563EB)
        left.liquids.first?.setFill(0.78, force: true)
        right.liquids.first?.setFill(0.78, force: true)
        // 锌片 / 铜片
        let zincMat = Chem3D.clone(Chem3D.material("zinc"))
        let copperMat = Chem3D.clone(Chem3D.material("copper"))
        content.addChildNode(NodeKit.node(GeoCache.box(0.16, 2.05, 0.72), zincMat,
                                        at: Vec3(x: -1.75, y: -0.05, z: 0.1)))
        content.addChildNode(NodeKit.node(GeoCache.box(0.16, 2.05, 0.72), copperMat,
                                        at: Vec3(x: 1.75, y: -0.05, z: 0.1)))
        let deposit = NodeKit.node(GeoCache.box(0.06, 1.25, 0.66),
                                   Chem3D.clone(Chem3D.colorMaterial(
                                       0xD97706, roughness: 0.55, metalness: 0.85)),
                                   at: Vec3(x: 1.64, y: -0.55, z: 0.1))
        deposit.scale = v3(1, 0.2, 1)
        content.addChildNode(deposit)
        depositNode = deposit
        addLabel("Zn 负极", at: Vec3(x: -1.75, y: 1.28, z: 0.1), active: true)
        addLabel("Cu 正极", at: Vec3(x: 1.75, y: 1.28, z: 0.1), active: true)
        // 盐桥
        let glassMat = Chem3D.clone(Chem3D.material("glass"))
        let bridge = [Vec3(x: -1.15, y: -0.75, z: -0.25), Vec3(x: -1.15, y: 0.95, z: -0.25),
                      Vec3(x: 0, y: 1.25, z: -0.25), Vec3(x: 1.15, y: 0.95, z: -0.25),
                      Vec3(x: 1.15, y: -0.75, z: -0.25)]
        content.addChildNode(NodeKit.node(GeoCache.tube(points: bridge, radius: 0.11, radial: 36),
                                        glassMat, at: Vec3(x: 0, y: 0, z: 0), castShadow: false))
        content.addChildNode(NodeKit.node(GeoCache.tube(points: bridge, radius: 0.082, radial: 28),
                                        Chem3D.clone(Chem3D.colorMaterial(
                                            0xF9A8D4, roughness: 0.35, alpha: 0.9)),
                                        at: Vec3(x: 0, y: 0, z: 0), castShadow: false))
        addLabel("盐桥 KCl", at: Vec3(x: 0, y: 1.62, z: -0.25))
        // 外电路导线 + 电流表
        let wire = [Vec3(x: -1.75, y: 1.0, z: 0.1), Vec3(x: -1.75, y: 1.85, z: 0.1),
                    Vec3(x: 1.75, y: 1.85, z: 0.1), Vec3(x: 1.75, y: 1.0, z: 0.1)]
        content.addChildNode(NodeKit.node(GeoCache.tube(points: wire, radius: 0.038, radial: 24),
                                        copperMat, at: Vec3(x: 0, y: 0, z: 0)))
        gasPath = GeoCache.catmullRom(wire, perSegment: 18)
        electronFlow()
        bubbles(at: Vec3(x: -1.75, y: -1.05, z: 0.35), rate: 26, radius: 0.45, hex: 0xE2E8F0)
        bubbles(at: Vec3(x: 1.75, y: -1.05, z: 0.35), rate: 26, radius: 0.45, hex: 0x60A5FA)
    }

    private func buildElectrolysis() {
        let cell = addComp(id: 0, name: "电解槽", kind: .cell, x: -0.55,
                           scale: 1.42, isMain: true, liquidHex: params.colorHex)
        cell.liquids.first?.setFill(0.74, force: true)
        let power = addComp(id: 1, name: "直流电源", kind: .power, x: 2.35, z: -0.55,
                            scale: 1.15, liquidHex: params.colorHex)
        _ = power
        let wireMat = Chem3D.clone(Chem3D.material("copper"))
        let leftTop = Vec3(x: -0.55 - 0.64, y: 1.22, z: 0.1)
        let rightTop = Vec3(x: -0.55 + 0.64, y: 1.22, z: 0.1)
        content.addChildNode(NodeKit.node(GeoCache.tube(
            points: [leftTop, Vec3(x: -1.6, y: 2.0, z: -0.1), Vec3(x: 1.4, y: 2.05, z: -0.4),
                     Vec3(x: 2.0, y: 0.95, z: -0.35)], radius: 0.038, radial: 24),
            wireMat, at: Vec3(x: 0, y: 0, z: 0)))
        content.addChildNode(NodeKit.node(GeoCache.tube(
            points: [rightTop, Vec3(x: 0.7, y: 1.95, z: -0.15), Vec3(x: 2.3, y: 1.15, z: -0.4)],
            radius: 0.038, radial: 24),
            Chem3D.clone(Chem3D.colorMaterial(0xDC2626, roughness: 0.8)),
            at: Vec3(x: 0, y: 0, z: 0)))
        addLabel("阴极（−）", at: Vec3(x: leftTop.x, y: 1.62, z: 0.1), active: true)
        addLabel("阳极（+）", at: Vec3(x: rightTop.x, y: 1.62, z: 0.1), active: true)
        bubbles(at: Vec3(x: leftTop.x, y: -0.95, z: 0.35), rate: 55, radius: 0.30)
        bubbles(at: Vec3(x: rightTop.x, y: -0.95, z: 0.35), rate: 55, radius: 0.30,
                hex: params.value == 0 ? 0xA3E635 : 0xFFFFFF)
        ionFlow(centerX: -0.55, baseY: -1.45, span: 0.64)
        depositNode = cell.deposit
    }

    private func buildGas() {
        let flask = addComp(id: 0, name: "发生装置", kind: .conical, x: -1.95,
                            scale: 1.38, isMain: true, liquidHex: 0x14B8A6)
        flask.liquids.first?.setFill(0.72, force: true)
        let jar = addComp(id: 1, name: "集气瓶", kind: .gasJar, x: 1.85,
                          scale: 1.38, liquidHex: params.colorHex)
        jar.liquids.first?.setFill(0.06, force: true)
        let glassMat = Chem3D.clone(Chem3D.material("glass"))
        let path = [Vec3(x: -1.95, y: 0.85, z: 0.1), Vec3(x: -0.6, y: 1.75, z: 0.05),
                    Vec3(x: 0.9, y: 1.65, z: 0.05), Vec3(x: 1.85, y: 0.55, z: 0.1)]
        content.addChildNode(NodeKit.node(GeoCache.tube(points: path, radius: 0.075, radial: 36),
                                        glassMat, at: Vec3(x: 0, y: 0, z: 0), castShadow: false))
        gasPath = GeoCache.catmullRom(path, perSegment: 18)
        for _ in 0..<9 {
            let s = NodeKit.node(GeoCache.sphere(radius: 0.08, segments: 24),
                                 Chem3D.clone(Chem3D.colorMaterial(
                                     params.colorHex, roughness: 0.3, emissive: 0.7)),
                                 at: path[0], castShadow: false)
            content.addChildNode(s)
            gasMolecules.append(s)
        }
        bubbles(at: Vec3(x: -1.95, y: -1.05, z: 0.35), rate: 70, radius: 0.5)
    }

    private func buildFlame() {
        let lamp = addComp(id: 0, name: "酒精灯", kind: .lamp, x: -0.35,
                           scale: 1.65, isMain: true, liquidHex: 0x38BDF8,
                           heating: true)
        lamp.flame?.setTint(params.colorHex)
        // 铂丝蘸盐斜伸入外焰
        let steelMat = Chem3D.clone(Chem3D.material("brushed_steel"))
        content.addChildNode(NodeKit.cylinderBetween(
            Vec3(x: 1.85, y: 1.15, z: 0.35), Vec3(x: 0.05, y: 0.62, z: 0.12),
            radius: 0.028, mat: steelMat))
        let bead = NodeKit.node(GeoCache.sphere(radius: 0.11, segments: 32),
                                Chem3D.clone(Chem3D.colorMaterial(
                                    params.colorHex, roughness: 0.3, emissive: 1.1)),
                                at: Vec3(x: 0.0, y: 0.60, z: 0.12), castShadow: false)
        content.addChildNode(bead)
        let loop = NodeKit.node(GeoCache.torus(ring: 0.13, pipe: 0.028), steelMat,
                                at: Vec3(x: -0.08, y: 0.58, z: 0.12))
        loop.eulerAngles = v3(0.5, 0.3, 0)
        content.addChildNode(loop)
        content.addChildNode(NodeKit.cylinderBetween(
            Vec3(x: 1.85, y: 1.15, z: 0.35), Vec3(x: 2.45, y: 1.38, z: 0.45),
            radius: 0.07, mat: Chem3D.clone(Chem3D.material("wood"))))
        addLabel("铂丝", at: Vec3(x: 1.55, y: 1.55, z: 0.35))
        if params.flag {
            let plate = NodeKit.node(GeoCache.box(1.15, 1.45, 0.05, chamfer: 0.03),
                                     Chem3D.clone(Chem3D.colorMaterial(
                                         0x1D4ED8, roughness: 0.08, alpha: 0.5)),
                                     at: Vec3(x: -2.35, y: 0.35, z: 0.85), castShadow: false)
            plate.eulerAngles = v3(-0.08, 0.35, 0)
            content.addChildNode(plate)
            addLabel("蓝色钴玻璃", at: Vec3(x: -2.35, y: 1.45, z: 0.85), active: true)
        }
        _ = addComp(id: 1, name: "待测盐溶液", kind: .bottle, x: 2.55, z: -0.55,
                    scale: 1.05, liquidHex: params.colorHex)
    }

    private func buildColloid() {
        let beaker = addComp(id: 0, name: "Fe(OH)₃ 胶体", kind: .beaker, x: 0.55,
                             scale: 1.62, isMain: true, liquidHex: 0x92400E)
        beaker.liquids.first?.setFill(0.84, force: true)
        beaker.liquids.first?.setColor(0x92400E, alpha: 0.72)
        _ = addComp(id: 1, name: "激光笔", kind: .lamp, x: -2.35, z: 0.1,
                    scale: 1.25, liquidHex: 0xEF4444, label: true)
        // 激光光束（丁达尔通路）
        beamMaterial = Chem3D.clone(Chem3D.colorMaterial(0xEF4444, roughness: 1,
                                                         alpha: 0.4, emissive: 1.5))
        beamMaterial?.blendMode = .add
        beamMaterial?.writesToDepthBuffer = false
        let beam = NodeKit.cylinderBetween(Vec3(x: -1.38, y: -0.72, z: 0.1),
                                           Vec3(x: 2.35, y: -0.80, z: 0.1),
                                           radius: 0.06, mat: beamMaterial!)
        beam.castsShadow = false
        beam.renderingOrder = 16
        content.addChildNode(beam)
        beamNode = beam
        // 胶粒布朗运动
        var spec = ParticleKit.Spec()
        spec.birthRate = 46; spec.lifeSpan = 3.2; spec.velocity = 0.14
        spec.velocityVariation = 0.10; spec.spreading = 180
        spec.size = 0.075; spec.sizeVariation = 0.03
        spec.color = uiColor(0xF59E0B, alpha: 0.92)
        spec.emitterRadius = 0.78
        let system = ParticleKit.system(spec)
        let node = SCNNode()
        node.position = v3(0.55, -0.55, 0.1)
        node.addParticleSystem(system)
        content.addChildNode(node)
        bubbleSystems.append((system, 46))
        // 聚沉沉淀层
        let sediment = NodeKit.node(GeoCache.cylinder(radius: 0.88, height: 0.30, radial: 56),
                                    Chem3D.clone(Chem3D.colorMaterial(
                                        0x78350F, roughness: 0.95)),
                                    at: Vec3(x: 0.55, y: -1.28, z: 0.1))
        sediment.scale = v3(1, 0.05, 1)
        content.addChildNode(sediment)
        sedimentNode = sediment
    }

    func apply(_ newParams: VirtualSceneParams) {
        params = newParams
        switch kind {
        case .galvanic:
            if builds.count > 1 {
                builds[1].liquids.first?.setColor(
                    lerpHex(0x2563EB, 0x93C5FD, params.progress), alpha: 0.88)
            }
            depositNode?.scale = v3(1, 0.2 + 0.8 * params.progress, 1)
            for (system, base) in bubbleSystems {
                system.birthRate = base * CGFloat(0.4 + params.intensity)
            }
        case .electrolysis:
            for (system, base) in bubbleSystems {
                system.birthRate = base * CGFloat(params.intensity * 1.6)
            }
            if let cell = builds.first {
                cell.liquids.first?.setColor(params.colorHex, alpha: 0.78)
                if let deposit = cell.deposit {
                    deposit.scale = v3(1, params.value == 0
                                       ? 0.15 + 0.85 * params.progress : 0.05, 1)
                }
            }
        case .gas:
            if builds.count > 1, let gas = builds[1].gasLiquid {
                gas.setColor(params.colorHex)
                gas.setFill(params.progress)
            }
            for (system, base) in bubbleSystems {
                system.birthRate = base * CGFloat(0.25 + params.intensity * 1.5)
            }
        case .flame:
            if let flame = builds.first?.flame {
                flame.setIntensity(0.35 + params.intensity * 1.15)
                flame.setTint(params.colorHex)
            }
        case .colloid:
            beamNode?.isHidden = !params.flag
            beamNode?.opacity = CGFloat(0.15 + 0.85 * params.intensity)
            sedimentNode?.scale = v3(1, 0.05 + 0.95 * params.progress, 1)
            if let beaker = builds.first {
                beaker.liquids.first?.setColor(0x92400E,
                                               alpha: CGFloat(0.72 - 0.38 * params.progress))
            }
            for (system, base) in bubbleSystems {
                system.birthRate = base * CGFloat(1.1 - 0.8 * params.progress)
                system.particleSize = CGFloat(0.045 + params.value / 1600)
            }
        }
    }

    override func tick(time: Double, dt: Double) {
        for b in builds {
            b.flame?.flicker(time: time, phase: Double(b.comp.id) * 2.3)
        }
        // 电子沿外电路
        if gasPath.count > 2, !electrons.isEmpty {
            for (i, e) in electrons.enumerated() {
                let t = (time * 0.34 + Double(i) / Double(electrons.count))
                    .truncatingRemainder(dividingBy: 1)
                let idx = min(Int(t * Double(gasPath.count - 1)), gasPath.count - 1)
                e.position = v3(gasPath[idx])
            }
        }
        // 气体分子沿导管
        if gasPath.count > 2, !gasMolecules.isEmpty {
            for (i, molecule) in gasMolecules.enumerated() {
                let t = (time * (0.16 + params.intensity * 0.35)
                         + Double(i) / Double(gasMolecules.count))
                    .truncatingRemainder(dividingBy: 1)
                let idx = min(Int(t * Double(gasPath.count - 1)), gasPath.count - 1)
                molecule.position = v3(gasPath[idx])
            }
        }
        // 离子迁移（电解池）
        for (node, toLeft, offset, level) in ions {
            let t = (time * 0.26 + offset).truncatingRemainder(dividingBy: 1)
            let x = -0.55 + (toLeft ? (0.55 - t * 1.1) : (-0.55 + t * 1.1))
            node.position = v3(x, -1.45 + level * 1.42, 0.42)
        }
        if let beam = beamNode, !beam.isHidden {
            beam.opacity = CGFloat((0.15 + 0.85 * params.intensity)
                                   * (0.92 + 0.08 * sin(time * 9)))
        }
    }
}

// MARK: - SwiftUI 封装（SCNView + allowsCameraControl + 离屏暂停）

final class ChemViewCoordinator: NSObject {
    var experiment: ExperimentSceneController?
    var molecule: MoleculeSceneController?
    var virtual: VirtualSceneController?
    var virtualID: String?
    var onSelectAtom: ((Int?) -> Void)?
    weak var sceneView: SCNView?

    @objc func handleTap(_ gesture: UITapGestureRecognizer) {
        guard let view = sceneView, let controller = molecule else { return }
        let point = gesture.location(in: view)
        if let idx = controller.pickAtom(at: point, in: view) {
            onSelectAtom?(idx)
        }
    }
}

private func makeSceneView(controller: ChemSceneController, interactive: Bool,
                           antialiasing: SCNAntialiasingMode = .multisampling2X) -> SCNView {
    let view = SCNView()
    Chem3D.configure(view, stage: controller.stage, interactive: interactive,
                     antialiasing: antialiasing)
    view.delegate = controller
    return view
}
private func attach(_ view: SCNView, controller: ChemSceneController, interactive: Bool,
                    antialiasing: SCNAntialiasingMode = .multisampling2X) {
    Chem3D.configure(view, stage: controller.stage, interactive: interactive,
                     antialiasing: antialiasing)
    view.delegate = controller
}
private func setPlaying(_ view: SCNView, active: Bool, continuous: Bool = true) {
    view.isPlaying = active
    view.rendersContinuously = active && continuous
}

/// 实验真 3D 场景（入口签名与原 ExperimentSceneCanvas 对应参数保持一致语义）
struct ExperimentScene3DView: UIViewRepresentable {
    var item: Experiment
    var config: ExperimentSceneConfig
    var progress: Double
    var activeIndex: Int
    var showLabels: Bool
    var autoRotate: Bool
    var amount: Double
    var paramValue: Double
    var resetToken: Int
    var isActive: Bool
    /// 电化学：充/放电（反接）与导线通断，默认放电/正接 + 接通
    var electroReversed: Bool = false
    var wireConnected: Bool = true
    /// DIY 搭建结果: 选错时步骤动画呈现错误后果(冒烟/无预期现象)
    var animationOutcome: StepAnimationOutcome = .correct

    func makeCoordinator() -> ChemViewCoordinator { ChemViewCoordinator() }

    func makeUIView(context: Context) -> SCNView {
        let controller = ExperimentSceneController(item: item, config: config)
        context.coordinator.experiment = controller
        let view = makeSceneView(controller: controller, interactive: true)
        context.coordinator.sceneView = view
        return view
    }
    func updateUIView(_ view: SCNView, context: Context) {
        var controller = context.coordinator.experiment
        if controller == nil || controller?.item.id != item.id {
            controller = ExperimentSceneController(item: item, config: config)
            context.coordinator.experiment = controller
            attach(view, controller: controller!, interactive: true)
        }
        guard let controller else { return }
        controller.autoRotate = autoRotate
        controller.apply(progress: progress, activeIndex: activeIndex,
                         showLabels: showLabels, amount: amount, paramValue: paramValue,
                         electroReversed: electroReversed,
                         wireConnected: wireConnected,
                         animationOutcome: animationOutcome)
        controller.applyCamera(zoom: 1, resetToken: resetToken)
        // 窗口宽高比自适应（iPhone 竖屏 / iPad / macOS 宽窗口同构图；
        // 鼠标拖动 orbit 由 allowsCameraControl orbitTurntable 提供）
        if view.bounds.height > 1 {
            controller.adaptFOV(aspect: Double(view.bounds.width
                                               / view.bounds.height))
        }
        setPlaying(view, active: isActive)
    }
    static func dismantleUIView(_ view: SCNView, coordinator: ChemViewCoordinator) {
        view.isPlaying = false
        view.rendersContinuously = false
        view.delegate = nil
        view.scene = nil
        view.pointOfView = nil
        coordinator.experiment?.releaseChoreographer()
        coordinator.experiment = nil
        coordinator.sceneView = nil
    }
}

/// 分子/晶体真 3D 场景（详情交互 + 网格缩略图共用，缩略图静态渲染省电）
struct MoleculeScene3DView: UIViewRepresentable {
    var model: MoleculeModel
    var mode: MoleculeRenderMode
    var showLabels: Bool
    var showBonds: Bool
    var selected: Int?
    var autoRotate: Bool
    var zoom: Double
    var resetToken: Int
    var isActive: Bool
    var interactive: Bool = true
    var onSelectAtom: ((Int?) -> Void)? = nil

    func makeCoordinator() -> ChemViewCoordinator { ChemViewCoordinator() }

    func makeUIView(context: Context) -> SCNView {
        let controller = MoleculeSceneController(model: model)
        context.coordinator.molecule = controller
        context.coordinator.onSelectAtom = onSelectAtom
        let view = makeSceneView(controller: controller, interactive: interactive,
                                 antialiasing: interactive ? .multisampling2X
                                                           : .multisampling2X)
        context.coordinator.sceneView = view
        if interactive {
            let tap = UITapGestureRecognizer(target: context.coordinator,
                                             action: #selector(ChemViewCoordinator.handleTap(_:)))
            tap.cancelsTouchesInView = false
            view.addGestureRecognizer(tap)
        }
        return view
    }
    func updateUIView(_ view: SCNView, context: Context) {
        context.coordinator.onSelectAtom = onSelectAtom
        var controller = context.coordinator.molecule
        if controller == nil || controller?.model.id != model.id {
            controller = MoleculeSceneController(model: model)
            context.coordinator.molecule = controller
            attach(view, controller: controller!, interactive: interactive,
                   antialiasing: interactive ? .multisampling2X : .multisampling2X)
        }
        guard let controller else { return }
        controller.autoRotate = autoRotate && interactive
        controller.apply(mode: mode, showLabels: showLabels, showBonds: showBonds,
                         selected: selected)
        controller.applyCamera(zoom: zoom, resetToken: resetToken)
        if interactive {
            setPlaying(view, active: isActive)
        } else {
            // 缩略图：渲染一帧后停住（不连续渲染，29 个模型网格不吃 GPU）
            view.rendersContinuously = false
            view.isPlaying = true
            view.setNeedsDisplay()
        }
    }
    static func dismantleUIView(_ view: SCNView, coordinator: ChemViewCoordinator) {
        view.isPlaying = false
        view.rendersContinuously = false
        view.delegate = nil
        view.scene = nil
        view.pointOfView = nil
        coordinator.molecule = nil
        coordinator.onSelectAtom = nil
        coordinator.sceneView = nil
    }
}

/// 虚拟实验真 3D 场景（id 变化时重建布景，参数连续变化只更新状态；离屏/后台暂停）
struct VirtualScene3DView: View {
    var sceneID: String
    var kind: VirtualSceneKind
    var params: VirtualSceneParams
    @Environment(\.scenePhase) private var scenePhase
    @State private var isActive = false
    var body: some View {
        VirtualScene3DRepresentable(sceneID: sceneID, kind: kind, params: params,
                                    isActive: isActive && scenePhase == .active)
            .onAppear { isActive = true }
            .onDisappear { isActive = false }
    }
}

private struct VirtualScene3DRepresentable: UIViewRepresentable {
    var sceneID: String
    var kind: VirtualSceneKind
    var params: VirtualSceneParams
    var isActive: Bool = true

    func makeCoordinator() -> ChemViewCoordinator { ChemViewCoordinator() }

    func makeUIView(context: Context) -> SCNView {
        let controller = VirtualSceneController(kind: kind, params: params)
        context.coordinator.virtual = controller
        context.coordinator.virtualID = sceneID
        let view = makeSceneView(controller: controller, interactive: true)
        context.coordinator.sceneView = view
        return view
    }
    func updateUIView(_ view: SCNView, context: Context) {
        var controller = context.coordinator.virtual
        if controller == nil || context.coordinator.virtualID != sceneID {
            controller = VirtualSceneController(kind: kind, params: params)
            context.coordinator.virtual = controller
            context.coordinator.virtualID = sceneID
            attach(view, controller: controller!, interactive: true)
        }
        guard let controller else { return }
        controller.apply(params)
        setPlaying(view, active: isActive)
    }
    static func dismantleUIView(_ view: SCNView, coordinator: ChemViewCoordinator) {
        view.isPlaying = false
        view.rendersContinuously = false
        view.delegate = nil
        view.scene = nil
        view.pointOfView = nil
        coordinator.virtual = nil
        coordinator.virtualID = nil
        coordinator.sceneView = nil
    }
}
