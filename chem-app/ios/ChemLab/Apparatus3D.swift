import SwiftUI
import SceneKit
import UIKit

// MARK: - 仪器逐件建模（真 3D）
// 每件仪器/药品按 ApparatusKind 建模：双壁玻璃（外壁→ rim →内壁截面回转）、
// 液体体积 + 凹弯月面、刻度环、磨口塞、铁架台夹持、冷凝管内外管、滴定管活塞、
// 酒精灯火焰粒子、标签牌。几何回转 72 段，材质 PBR + 贴图（缺失回退纯色）。

// MARK: 液体（液面/颜色随进度动画）

final class LiquidHandle {
    let node = SCNNode()
    let material: SCNMaterial
    private var interior: [(Double, Double)] = []   // (半径, 高度) 自下而上
    private var maxLevel: Double = 1
    private var boxBase: (y: Double, w: Double, d: Double, maxH: Double)?
    private var lastFillQ = -1
    private(set) var fill: Double = 0.55

    init(hex: UInt32, alpha: CGFloat = 0.86) {
        material = Chem3D.liquidMaterial(hex, alpha: alpha)
        node.castsShadow = false
        node.renderingOrder = 6
    }
    /// 回转液体：interior 为容器内壁截面（半径,高度），maxLevel 为满液面高度
    func configureLathe(interior: [(Double, Double)], maxLevel: Double) {
        self.interior = interior
        self.maxLevel = maxLevel
        boxBase = nil
        // 液体体积着色器按容器真实内壁高度重嵌深度衰减常量
        // （仅配置时换串；逐帧 setFill 只换几何不重编译着色器）
        if let first = interior.first {
            ChemShaderKit.applyLiquid(material, baseY: first.1,
                                      topY: maxLevel)
        }
        lastFillQ = -1
        setFill(fill, force: true)
    }
    /// 盒体液体（电解槽等）
    func configureBox(baseY: Double, width: Double, depth: Double, maxHeight: Double) {
        boxBase = (baseY, width, depth, maxHeight)
        // 盒体液体几何为单位盒缩放，局部 Y 恒 -0.5…0.5
        ChemShaderKit.applyLiquid(material, baseY: -0.5, topY: 0.5)
        node.geometry = GeoCache.withMaterial(GeoCache.box(width, 1, depth, chamfer: 0.01),
                                              material)
        lastFillQ = -1
        setFill(fill, force: true)
    }
    func setColor(_ hex: UInt32, alpha: CGFloat? = nil) {
        // 白曝光修复: 原 diffuse alpha 与 transparency 双乘
        // (0.72²≈0.52)使变色后液体发灰发白、颜色身份丢失。
        // diffuse 只给颜色, 不透明度只由 transparency 一处
        // 决定并封顶0.68(与 liquidMaterial 一致)。
        material.diffuse.contents = uiColor(hex)
        material.emission.contents = uiColor(hex)
        if let alpha { material.transparency = min(max(alpha, 0), 0.68) }
    }
    func setFill(_ newFill: Double, force: Bool = false) {
        fill = min(max(newFill, 0.0), 1.0)
        let q = Int((fill * 60).rounded())
        if q == lastFillQ && !force { return }
        lastFillQ = q
        if let box = boxBase {
            let h = max(box.maxH * fill, 0.015)
            node.scale = v3(1, h, 1)
            node.position = v3(0, box.y + h / 2, 0)
            return
        }
        guard let first = interior.first else { return }
        let baseY = first.1
        let level = baseY + fill * (maxLevel - baseY)
        var profile: [(Double, Double)] = [(0.001, baseY), (first.0, baseY)]
        var rLevel = first.0
        for i in 1..<interior.count {
            let (r, y) = interior[i]
            if y < level {
                profile.append((r, y))
                rLevel = r
            } else {
                let (pr, py) = interior[i - 1]
                let t = (level - py) / max(y - py, 1e-9)
                rLevel = pr + (r - pr) * min(max(t, 0), 1)
                break
            }
            if i == interior.count - 1 { rLevel = r }
        }
        // 凹弯月面：边缘略高、中心略低
        profile.append((rLevel, level))
        profile.append((rLevel * 0.93, level + 0.020))
        profile.append((0.001, level - 0.012))
        node.geometry = GeoCache.withMaterial(
            GeoCache.lathe(profile: profile, segments: 72), material)
        node.scale = v3(1, 1, 1)
        node.position = v3(0, 0, 0)
    }
}

// MARK: 火焰（粒子 + 焰芯 + 点光源）

final class FlameHandle {
    let node = SCNNode()
    let outer: SCNParticleSystem
    let inner: SCNParticleSystem
    let core: SCNNode
    let coreMaterial: SCNMaterial
    let lightNode = SCNNode()
    private let baseOuter: CGFloat = 150
    private let baseInner: CGFloat = 110
    private(set) var intensity: Double = 1

    init(scale: Double) {
        let systems = ParticleKit.flame(scale: scale)
        outer = systems.outer
        inner = systems.inner
        node.addParticleSystem(outer)
        node.addParticleSystem(inner)
        coreMaterial = Chem3D.clone(Chem3D.colorMaterial(0xF97316, roughness: 1,
                                                         alpha: 0.5, emissive: 1.7))
        coreMaterial.blendMode = .add
        coreMaterial.transparency = 0.55
        coreMaterial.writesToDepthBuffer = false
        let profile: [(Double, Double)] = [(0.001, 0), (0.16, 0.02), (0.20, 0.22),
                                           (0.11, 0.55), (0.035, 0.88), (0.001, 1.05)]
        core = NodeKit.node(GeoCache.lathe(profile: profile, segments: 48),
                            coreMaterial, at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
        core.scale = v3(scale, scale, scale)
        core.renderingOrder = 18
        node.addChildNode(core)
        let light = SCNLight()
        light.type = .omni
        light.intensity = 26
        light.color = uiColor(0xFF9A3C)
        light.attenuationStartDistance = 0.4
        light.attenuationEndDistance = 7
        light.castsShadow = false
        lightNode.light = light
        lightNode.position = v3(0, 0.55 * scale, 0)
        node.addChildNode(lightNode)
    }
    func setIntensity(_ value: Double) {
        intensity = min(max(value, 0), 1.6)
        outer.birthRate = baseOuter * CGFloat(intensity)
        inner.birthRate = baseInner * CGFloat(intensity)
        core.isHidden = intensity < 0.03
        lightNode.light?.intensity = 26 * CGFloat(intensity)
    }
    func setTint(_ hex: UInt32?) {
        if let hex {
            outer.particleColor = uiColor(hex, alpha: 0.82)
            inner.particleColor = uiColor(hex, alpha: 0.95)
            coreMaterial.diffuse.contents = uiColor(hex, alpha: 0.5)
            coreMaterial.emission.contents = uiColor(hex)
            lightNode.light?.color = uiColor(hex)
        } else {
            outer.particleColor = uiColor(0xF97316, alpha: 0.80)
            inner.particleColor = uiColor(0xFDE68A, alpha: 0.92)
            coreMaterial.diffuse.contents = uiColor(0xF97316, alpha: 0.5)
            coreMaterial.emission.contents = uiColor(0xF97316)
            lightNode.light?.color = uiColor(0xFF9A3C)
        }
    }
    /// 焰芯抖动（渲染循环调用）
    func flicker(time: Double, phase: Double) {
        guard !core.isHidden else { return }
        let f = 1 + 0.045 * sin(time * 5.5 + phase) + 0.02 * sin(time * 9 + phase * 2)  // 火焰柔和摆动，不闪烁
        let s = core.scale.x
        core.scale = SCNVector3(s, s * Float(f), s)
        core.eulerAngles = v3(0.03 * sin(time * 7 + phase), 0, 0.05 * sin(time * 9 + phase))
        if intensity > 0.03 {
            lightNode.light?.intensity = 26 * CGFloat(intensity) * CGFloat(0.88 + 0.18 * f - 0.18)
        }
    }
}

// MARK: 单件仪器构建结果

final class ComponentBuild {
    let comp: SceneComponent
    let root = SCNNode()
    var materials: [(SCNMaterial, Double)] = []       // 步骤高亮（材质, 权重）
    var liquids: [LiquidHandle] = []
    var gasLiquid: LiquidHandle?
    var flame: FlameHandle?
    var height: Double = 1.6                          // 单位高度（标签定位）
    var mirrorMaterial: SCNMaterial?                  // 银镜镀层
    var sediment: SCNNode?                            // 沉淀/晶体层（随进度生长）
    var deposit: SCNNode?                             // 电极析出层
    var column: SCNNode?                              // 温度计液柱
    var drop: SCNNode?                                // 滴定液滴
    var dropBaseY: Double = 0.24                      // 液滴动画起始高度
    var particles: [(SCNParticleSystem, CGFloat, String)] = []  // 蒸汽/冷凝滴等
    init(comp: SceneComponent) {
        self.comp = comp
        root.position = v3(comp.pos)
        root.scale = v3(comp.scale, comp.scale, comp.scale)
        root.name = "comp-\(comp.id)"
    }
}

// MARK: 构建器

final class ApparatusBuilder {
    let build: ComponentBuild
    let liquidHex: UInt32
    let heating: Bool
    /// 手工组装场景（SceneAssembly）：电解槽只建槽体、冷凝管/漏斗不自带
    /// 接收容器、电源不垂落假导线——电极/接收瓶/真导线由组装计划提供。
    let assembled: Bool
    private var matCache: [String: SCNMaterial] = [:]

    init(comp: SceneComponent, liquidHex: UInt32, heating: Bool,
         assembled: Bool = false) {
        build = ComponentBuild(comp: comp)
        self.liquidHex = liquidHex
        self.heating = heating
        self.assembled = assembled
    }
    var comp: SceneComponent { build.comp }
    var name: String { comp.name }

    func mat(_ name: String, weight: Double = 1) -> SCNMaterial {
        if let m = matCache[name] { return m }
        let m = Chem3D.clone(Chem3D.material(name))
        matCache[name] = m
        build.materials.append((m, name == "glass" ? 0.22 : weight))
        return m
    }
    func color(_ hex: UInt32, roughness: CGFloat = 0.45, metalness: CGFloat = 0,
               alpha: CGFloat = 1, emissive: CGFloat = 0, weight: Double = 1) -> SCNMaterial {
        let key = "c\(hex)-\(roughness)-\(metalness)-\(alpha)-\(emissive)"
        if let m = matCache[key] { return m }
        let m = Chem3D.clone(Chem3D.colorMaterial(hex, roughness: roughness,
                                                  metalness: metalness, alpha: alpha,
                                                  emissive: emissive))
        matCache[key] = m
        build.materials.append((m, weight))
        return m
    }
    var glass: SCNMaterial { mat("glass") }
    var steel: SCNMaterial { mat("brushed_steel") }
    var iron: SCNMaterial { mat("cast_iron") }
    var ceramic: SCNMaterial { mat("ceramic") }
    var rubber: SCNMaterial { mat("rubber") }
    var cork: SCNMaterial { mat("cork") }
    var tealPlastic: SCNMaterial { mat("teal_plastic") }
    var paper: SCNMaterial { mat("paper_label") }
    var wood: SCNMaterial { mat("wood") }
    var copper: SCNMaterial { mat("copper") }
    var zinc: SCNMaterial { mat("zinc") }
    var tickMat: SCNMaterial {
        color(0xD7E3E8, roughness: 0.4, emissive: 0.10, weight: 0.4)
    }

    /// 接触阴影盘：径向渐变暗盘贴在台面，仪器「站稳」不漂浮
    func addContactShadow() {
        let tex = LabelKit.texture("contact-shadow", size: CGSize(width: 256, height: 256)) { ctx, _ in
            let colors = [UIColor.black.withAlphaComponent(0.66).cgColor,
                          UIColor.black.withAlphaComponent(0.34).cgColor,
                          UIColor.black.withAlphaComponent(0).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: colors, locations: [0.18, 0.55, 1]) {
                ctx.drawRadialGradient(grad, startCenter: CGPoint(x: 128, y: 128),
                                       startRadius: 0,
                                       endCenter: CGPoint(x: 128, y: 128),
                                       endRadius: 126, options: [])
            }
        }
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = tex
        m.blendMode = .alpha
        m.readsFromDepthBuffer = true
        m.writesToDepthBuffer = false
        // 双层接触阴影：外层宽柔晕 + 内层紧实暗核，仪器与台面
        // 的接触点压得住、不漂浮（与 shadow map 方向阴影叠加）
        let r = comp.isMain ? 1.12 : 0.86
        for (scale, y, alpha) in [(1.0, 0.010, 0.85), (0.62, 0.014, 1.0)] {
            let layerMat = Chem3D.clone(m)
            layerMat.transparency = CGFloat(alpha)
            let disc = NodeKit.node(
                GeoCache.plane(r * 2 * scale, r * 2 * scale), layerMat,
                at: Vec3(x: 0, y: y, z: 0), castShadow: false)
            disc.eulerAngles = v3(-.pi / 2, 0, 0)
            disc.renderingOrder = ChemRenderLayer.contactShadow.rawValue
            build.root.addChildNode(disc)
        }
    }

    @discardableResult
    func add(_ node: SCNNode, to parent: SCNNode? = nil) -> SCNNode {
        (parent ?? build.root).addChildNode(node)
        return node
    }
    @discardableResult
    func lathe(_ profile: [(Double, Double)], _ material: SCNMaterial,
               at pos: Vec3 = Vec3(x: 0, y: 0, z: 0), parent: SCNNode? = nil,
               shadow: Bool = true) -> SCNNode {
        add(NodeKit.node(GeoCache.lathe(profile: profile, segments: 72), material,
                         at: pos, castShadow: shadow), to: parent)
    }
    @discardableResult
    func box(_ size: Vec3, _ material: SCNMaterial, at pos: Vec3,
             parent: SCNNode? = nil, chamfer: Double = 0.02) -> SCNNode {
        add(NodeKit.node(GeoCache.box(size.x, size.y, size.z, chamfer: chamfer),
                         material, at: pos), to: parent)
    }
    @discardableResult
    func sphere(_ r: Double, _ material: SCNMaterial, at pos: Vec3,
                parent: SCNNode? = nil, segments: Int = 48) -> SCNNode {
        add(NodeKit.node(GeoCache.sphere(radius: r, segments: segments), material,
                         at: pos), to: parent)
    }
    @discardableResult
    func cyl(_ a: Vec3, _ b: Vec3, _ r: Double, _ material: SCNMaterial,
             parent: SCNNode? = nil) -> SCNNode {
        add(NodeKit.cylinderBetween(a, b, radius: r, mat: material), to: parent)
    }
    @discardableResult
    func tubePath(_ points: [Vec3], _ r: Double, _ material: SCNMaterial,
                  parent: SCNNode? = nil, smooth: Bool = true) -> SCNNode {
        let n = NodeKit.node(GeoCache.tube(points: points, radius: r, radial: 36,
                                           smooth: smooth),
                             material, at: Vec3(x: 0, y: 0, z: 0),
                             castShadow: material !== glass)
        return add(n, to: parent)
    }
    func graduations(radius: Double, y0: Double, y1: Double, count: Int,
                     parent: SCNNode? = nil, radiusAt: ((Double) -> Double)? = nil) {
        guard count > 0 else { return }
        for i in 0...count {
            let t = Double(i) / Double(count)
            let y = y0 + (y1 - y0) * t
            let r = radiusAt?(t) ?? radius
            add(NodeKit.graduationRing(radius: r, y: y, major: i % 5 == 0 || i == count,
                                       mat: tickMat), to: parent)
        }
    }
    @discardableResult
    func liquid(interior: [(Double, Double)], maxLevel: Double, hex: UInt32,
                alpha: CGFloat = 0.86, parent: SCNNode? = nil,
                fill: Double = 0.55) -> LiquidHandle {
        let handle = LiquidHandle(hex: hex, alpha: alpha)
        handle.configureLathe(interior: interior, maxLevel: maxLevel)
        handle.setFill(fill, force: true)
        add(handle.node, to: parent)
        build.liquids.append(handle)
        return handle
    }
    /// 试剂瓶标签（纸带 + 正反文字牌）
    func bottleLabel(radius: Double, y: Double, text: String, parent: SCNNode? = nil) {
        lathe([(radius, y - 0.20), (radius + 0.006, y - 0.20),
               (radius + 0.006, y + 0.20), (radius, y + 0.20)], paper, parent: parent)
        for side in [0.0, Double.pi] {
            let tex = LabelKit.texture("bottle|\(text)", size: CGSize(width: 300, height: 170)) { _, size in
                uiColor(0xF7F3E8).setFill()
                UIBezierPath(rect: CGRect(origin: .zero, size: size)).fill()
                uiColor(Chem3D.tealHex).setFill()
                UIBezierPath(rect: CGRect(x: 0, y: 0, width: size.width, height: 26)).fill()
                let font = UIFont.systemFont(ofSize: 44, weight: .bold)
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font, .foregroundColor: uiColor(0x12333B)]
                let ts = (text as NSString).size(withAttributes: attrs)
                let scale = min(1, (size.width - 24) / max(ts.width, 1))
                let f2 = UIFont.systemFont(ofSize: 44 * scale, weight: .bold)
                let a2: [NSAttributedString.Key: Any] = [
                    .font: f2, .foregroundColor: uiColor(0x12333B)]
                let ts2 = (text as NSString).size(withAttributes: a2)
                (text as NSString).draw(
                    at: CGPoint(x: (size.width - ts2.width) / 2,
                                y: 34 + (size.height - 44 - ts2.height) / 2),
                    withAttributes: a2)
            }
            let m = SCNMaterial()
            m.lightingModel = .physicallyBased
            m.diffuse.contents = tex
            m.roughness.contents = 0.85
            let w = min(radius * 1.55, 0.72)
            let plate = NodeKit.node(GeoCache.plane(w, w * 170 / 300), m,
                                     at: Vec3(x: sin(side) * (radius + 0.012), y: y,
                                              z: cos(side) * (radius + 0.012)),
                                     castShadow: false)
            plate.eulerAngles = v3(0, side, 0)
            add(plate, to: parent)
        }
    }
    func seeded(_ i: Int, _ salt: Double) -> Double {
        let v = sin(Double(i) * 127.1 + salt * 311.7) * 43758.5453
        return v - floor(v)
    }
}

/// 试剂名称 → 液体颜色/透明度（瓶中液体与主反应液之外的着色）
func reagentColor(_ name: String, fallback: UInt32) -> (UInt32, CGFloat) {
    let table: [(String, UInt32, CGFloat)] = [
        ("高锰酸钾", 0x7C3AED, 0.92), ("硫酸铜", 0x2563EB, 0.88),
        ("氯化铜", 0x0E7490, 0.88), ("氯化铁", 0xD97706, 0.88),
        ("硫酸铁", 0xB45309, 0.88), ("溴", 0xEA580C, 0.90),
        ("碘", 0x92400E, 0.90), ("酚酞", 0xF9A8D4, 0.55),
        ("石蕊", 0xA855F7, 0.75), ("甲基橙", 0xF97316, 0.85),
        ("品红", 0xEC4899, 0.85), ("氢氧化铜", 0x38BDF8, 0.85),
        ("重铬酸钾", 0xF97316, 0.90), ("铬酸钾", 0xFACC15, 0.88),
        ("氯水", 0xA3E635, 0.60), ("氯化亚铁", 0xA7C4A0, 0.70),
        ("硫酸亚铁", 0xA7C4A0, 0.70), ("淀粉", 0xA8C8D8, 0.58),
        ("葡萄糖", 0xE3C98F, 0.60), ("乙醛", 0xA8C8D8, 0.54),
        ("银氨", 0xB4C4CC, 0.54), ("石灰水", 0xB4C4CC, 0.52),
        ("植物油", 0xFDE68A, 0.80), ("煤油", 0xFDE68A, 0.70),
        ("石油", 0x57534E, 0.92), ("液溴", 0x991B1B, 0.95),
        ("胶体", 0x92400E, 0.88), ("泥水", 0xA8A29E, 0.85),
        ("海水", 0x7DD3FC, 0.60), ("食盐水", 0x9CC8DC, 0.54),
        ("盐酸", 0x9CC8DC, 0.54), ("硫酸", 0x9CC8DC, 0.54),
        ("硝酸", 0xE3D29A, 0.54), ("氢氧化钠", 0x9CC8DC, 0.54),
        ("蒸馏水", 0x8FC3DC, 0.52), ("乙醇", 0x9CC8DC, 0.52),
        ("酒精", 0x9CC8DC, 0.52), ("水", 0x8FC3DC, 0.52),
    ]
    for (key, hex, alpha) in table where name.contains(key) { return (hex, alpha) }
    return (fallback, 0.82)
}

// MARK: - 各类仪器建模

extension ApparatusBuilder {
    func buildKind() {
        // OBJ 模型优先（20 件映射）；资产缺失/语义变体回退程序化建模
        if buildObjKind() { return }
        switch comp.kind {
        case .beaker, .gasJar: buildBeaker()
        case .testTube: buildTestTube()
        case .conical: buildConical()
        case .roundFlask, .distillFlask: buildFlask()
        case .volumetric: buildVolumetric()
        case .burette: buildBurette()
        case .funnel, .sepFunnel: buildFunnel()
        case .bottle: buildBottle()
        case .condenser: buildCondenser()
        case .lamp: buildLamp()
        case .stand: buildStand()
        case .balance: buildBalance()
        case .crucible: buildCrucible()
        case .dish: buildDish()
        case .thermometer: buildThermometer()
        case .meter: buildMeter()
        case .dropper: buildDropper()
        case .cell: buildCell()
        case .electrode: buildElectrode()
        case .power: buildPower()
        case .tube, .wire: buildTubeWire()
        case .waterBath: buildWaterBath()
        case .mortar: buildMortar()
        case .card: buildCard()
        case .modelBalls: buildModelBalls()
        case .tool: buildTool()
        case .solidPile: buildSolidPile()
        }
    }


    /// 语义变体不走 OBJ（程序化版有专属造型）：水槽/激光笔/秒表/量筒等
    var objExcluded: Bool {
        if assembled && comp.kind == .cell { return true }
        switch comp.kind {
        case .beaker: return name.contains("水槽") || name.contains("层析缸")
        case .lamp: return name.contains("激光") || name.contains("光源")
        case .balance: return name.contains("秒表") || name.contains("计算器")
        case .dropper: return name.contains("量筒") || name.contains("注射器")
            || name.contains("移液")
        default: return false
        }
    }

    /**
     OBJ 本体 + 程序化动态叠加：液体（液面/颜色动画）、火焰粒子、滴液、
     温度计液柱、银镜、沉淀、析出层、气体充填、支架/接收瓶与程序化版
     一致；液体尺寸按 OBJ 归一化后内腔估算（真实比例较程序化版更细长）。
     归一化：按包围盒高度缩放至 targetHeight，底面落 liftY（冷凝管以
     中心为枢轴倾斜）。材质逐件克隆并登记高亮。成功返回 true。
     */
    func buildObjKind() -> Bool {
        if objExcluded { return false }
        guard let spec = ObjCatalog.spec(comp.kind),
              let template = ObjModelStore.template(file: spec.file,
                                                    hideGroups: spec.hideGroups)
        else { return false }
        let amber = name.contains("棕") || name.contains("溴") || name.contains("碘")
            || name.contains("硝酸银") || name.contains("浓硝酸")
        let clearBottle = comp.kind == .bottle && !amber

        // 本体：clone 模板（共享几何），几何浅拷贝后换独立材质克隆
        let objNode = template.node.clone()
        var matByName: [String: SCNMaterial] = [:]
        objNode.enumerateChildNodes { node, _ in
            guard let geo = node.geometry else { return }
            let copy = (geo.copy() as? SCNGeometry) ?? geo
            copy.materials = geo.materials.map { placeholder in
                var matName = placeholder.name ?? "glass"
                if clearBottle, matName == "amber_glass" { matName = "glass" }
                if !ObjCatalog.knownMaterials.contains(matName) { matName = "glass" }
                if let existing = matByName[matName] { return existing }
                let m = Chem3D.clone(Chem3D.material(matName))
                matByName[matName] = m
                build.materials.append((m, matName == "glass" ? 0.22 : 1.0))
                return m
            }
            node.geometry = copy
            let names = copy.materials.compactMap { $0.name }
            if names.contains(where: { ["glass", "amber_glass", "frosted_glass"].contains($0) }) {
                node.castsShadow = false
                node.renderingOrder = 10
            } else if names.contains(where: { $0.hasPrefix("liquid_") || $0 == "mercury_red" }) {
                node.castsShadow = false
                node.renderingOrder = 6
            }
        }
        let scale = spec.targetHeight / template.heightM
        objNode.scale = v3(scale, scale, scale)
        let centerPivot = comp.kind == .condenser
        objNode.position = v3(0, centerPivot
            ? -(template.minY + template.maxY) / 2 * scale
            : -template.minY * scale, 0)
        let g = SCNNode()
        g.position = v3(spec.offsetX, spec.liftY, 0)
        g.eulerAngles = v3(0, 0, spec.tiltZ)
        g.addChildNode(objNode)
        add(g)
        build.height = spec.labelHeight

        let (mainHex, mainAlpha) = comp.isMain
            ? (liquidHex, CGFloat(0.86))
            : reagentColor(name, fallback: liquidHex)
        switch comp.kind {
        case .beaker:
            liquid(interior: [(0.48, 0.06), (0.48, 1.12)], maxLevel: 1.04,
                   hex: mainHex, alpha: mainAlpha, parent: g)
        case .gasJar:
            liquid(interior: [(0.33, 0.07), (0.33, 1.20)], maxLevel: 1.12,
                   hex: mainHex, alpha: mainAlpha, parent: g)
            let gas = LiquidHandle(hex: liquidHex, alpha: 0.34)
            gas.configureLathe(interior: [(0.32, 0.10), (0.32, 1.28)], maxLevel: 1.24)
            gas.setFill(0, force: true)
            gas.node.renderingOrder = 7
            add(gas.node, to: g)
            build.gasLiquid = gas
        case .testTube:
            let ring = add(NodeKit.node(GeoCache.torus(ring: 0.20, pipe: 0.055),
                                        wood, at: Vec3(x: 0, y: 0.10, z: 0)))
            ring.eulerAngles = v3(.pi / 2, 0, 0)
            cyl(Vec3(x: -0.20, y: 0, z: 0), Vec3(x: -0.20, y: 0.10, z: 0), 0.04, wood)
            cyl(Vec3(x: 0.20, y: 0, z: 0), Vec3(x: 0.20, y: 0.10, z: 0), 0.04, wood)
            liquid(interior: [(0.08, 0.10), (0.12, 0.24), (0.12, 1.45)],
                   maxLevel: 1.35, hex: mainHex, alpha: mainAlpha, parent: g)
            let mirror = Chem3D.clone(Chem3D.colorMaterial(0xF1F5F9, roughness: 0.12,
                                                           alpha: 0.9, emissive: 0.25))
            mirror.transparency = 0
            mirror.blendMode = .alpha
            let mirrorNode = lathe([(0.135, 0.30), (0.135, 1.30)], mirror,
                                   parent: g, shadow: false)
            mirrorNode.renderingOrder = 4
            build.mirrorMaterial = mirror
        case .conical:
            liquid(interior: [(0.38, 0.07), (0.40, 0.17), (0.27, 0.69), (0.19, 0.95)],
                   maxLevel: 0.87, hex: mainHex, alpha: mainAlpha, parent: g)
        case .roundFlask, .distillFlask:
            let ring = add(NodeKit.node(GeoCache.torus(ring: 0.44, pipe: 0.04),
                                        iron, at: Vec3(x: 0, y: 0.34, z: 0)))
            ring.eulerAngles = v3(.pi / 2, 0, 0)
            for i in 0..<3 {
                let a = Double(i) / 3 * 2 * .pi + 0.5
                cyl(Vec3(x: cos(a) * 0.44, y: 0.34, z: sin(a) * 0.44),
                    Vec3(x: cos(a) * 0.58, y: 0, z: sin(a) * 0.58), 0.035, iron)
            }
            liquid(interior: [(0.25, 0.12), (0.48, 0.32), (0.54, 0.62), (0.44, 0.92)],
                   maxLevel: 0.86, hex: mainHex, alpha: mainAlpha, parent: g)
            if comp.kind == .distillFlask {
                tubePath([Vec3(x: 0.18, y: 1.62, z: 0), Vec3(x: 0.70, y: 1.38, z: 0),
                          Vec3(x: 1.02, y: 0.95, z: 0), Vec3(x: 1.14, y: 0.68, z: 0)],
                         0.10, glass, parent: g)
                cyl(Vec3(x: 0, y: 1.52, z: 0), Vec3(x: 0, y: 2.58, z: 0), 0.042,
                    glass, parent: g)
                sphere(0.07, color(0xDC2626, roughness: 0.3, emissive: 0.25),
                       at: Vec3(x: 0, y: 1.50, z: 0), parent: g)
                cyl(Vec3(x: 0, y: 1.52, z: 0), Vec3(x: 0, y: 2.18, z: 0), 0.02,
                    color(0xDC2626, roughness: 0.35), parent: g)
            }
        case .volumetric:
            liquid(interior: [(0.33, 0.07), (0.45, 0.29), (0.46, 0.53),
                              (0.35, 0.83), (0.11, 1.09), (0.11, 1.85)],
                   maxLevel: 1.78, hex: liquidHex, alpha: 0.7, parent: g)
            bottleLabel(radius: 0.47, y: 0.48, text: "容量瓶", parent: g)
        case .burette:
            box(Vec3(x: 1.05, y: 0.10, z: 0.68), iron, at: Vec3(x: -0.10, y: 0.05, z: -0.30))
            cyl(Vec3(x: -0.42, y: 0.08, z: -0.30), Vec3(x: -0.42, y: 2.55, z: -0.30),
                0.05, steel)
            box(Vec3(x: 0.18, y: 0.18, z: 0.18), color(0xF59E0B, roughness: 0.5),
                at: Vec3(x: -0.42, y: 1.95, z: -0.30))
            cyl(Vec3(x: -0.42, y: 1.95, z: -0.30), Vec3(x: 0.02, y: 1.95, z: -0.05),
                0.04, steel)
            let clamp = add(NodeKit.node(GeoCache.torus(ring: 0.11, pipe: 0.032),
                                         steel, at: Vec3(x: 0, y: 1.95, z: 0)))
            clamp.eulerAngles = v3(.pi / 2, 0, 0)
            liquid(interior: [(0.030, 0.55), (0.050, 0.80), (0.050, 2.42)],
                   maxLevel: 2.35, hex: liquidHex, alpha: 0.8, parent: g, fill: 0.85)
            // 管体抬升：尖嘴悬于锥形瓶口上方（组装锚点 buretteTip y≈1.17）
            g.position = v3(spec.offsetX, spec.liftY + 0.82, 0)
            build.height = 4.02
            let drop = sphere(0.05, color(liquidHex, roughness: 0.1, alpha: 0.9,
                                          emissive: 0.2),
                              at: Vec3(x: 0, y: 1.06, z: 0))
            drop.scale = v3(0.8, 1.25, 0.8)
            build.drop = drop
            build.dropBaseY = 1.06
        case .funnel, .sepFunnel:
            ringStand(height: comp.kind == .sepFunnel ? 1.05 : 1.35)
            // 茎尖抬升至接收容器口内（组装锚点 funnelTip）
            g.position = v3(spec.offsetX,
                            spec.liftY + (comp.kind == .sepFunnel ? 0.55 : 0.35), 0)
            let recv = SCNNode(); if !assembled { add(recv) }
            lathe([(0.001, 0), (0.40, 0), (0.44, 0.05), (0.44, 0.72),
                   (0.47, 0.78), (0.38, 0.78), (0.38, 0.10), (0.001, 0.06)],
                  glass, parent: recv, shadow: false)
            liquid(interior: [(0.36, 0.07), (0.36, 0.66)], maxLevel: 0.60,
                   hex: liquidHex, alpha: 0.7, parent: recv, fill: 0.4)
            if comp.kind == .sepFunnel {
                liquid(interior: [(0.12, 0.63), (0.30, 0.87), (0.32, 1.11), (0.25, 1.35)],
                       maxLevel: 1.29, hex: liquidHex, alpha: 0.85, parent: g)
                let upper = LiquidHandle(hex: 0xFDE68A, alpha: 0.55)
                upper.configureLathe(interior: [(0.30, 1.11), (0.25, 1.35), (0.16, 1.55)],
                                     maxLevel: 1.50)
                upper.setFill(0.55, force: true)
                add(upper.node, to: g)
                build.liquids.append(upper)
            } else {
                lathe([(0.03, 0.83), (0.40, 1.39), (0.42, 1.42), (0.05, 0.87)],
                      paper, parent: g, shadow: false)
                let film = LiquidHandle(hex: liquidHex, alpha: 0.75)
                film.configureLathe(interior: [(0.05, 0.87), (0.22, 1.11), (0.33, 1.29)],
                                    maxLevel: 1.25)
                film.setFill(0.6, force: true)
                add(film.node, to: g)
                build.liquids.append(film)
            }
        case .bottle:
            liquid(interior: [(0.30, 0.07), (0.30, 0.86)], maxLevel: 0.80,
                   hex: mainHex, alpha: mainAlpha, parent: g)
            bottleLabel(radius: 0.345, y: 0.52, text: name, parent: g)
            if name.contains("洗气瓶") {
                tubePath([Vec3(x: -0.12, y: 2.10, z: 0), Vec3(x: -0.12, y: 0.28, z: 0)],
                         0.052, glass, parent: g, smooth: false)
                tubePath([Vec3(x: 0.14, y: 1.35, z: 0), Vec3(x: 0.14, y: 1.98, z: 0),
                          Vec3(x: 0.55, y: 2.05, z: 0)], 0.052, glass, parent: g)
                build.height = 2.45
            }
        case .condenser:
            box(Vec3(x: 1.0, y: 0.10, z: 0.66), iron, at: Vec3(x: -0.55, y: 0.05, z: -0.36))
            cyl(Vec3(x: -0.85, y: 0.08, z: -0.36), Vec3(x: -0.85, y: 2.15, z: -0.36),
                0.05, steel)
            cyl(Vec3(x: -0.85, y: 1.72, z: -0.36), Vec3(x: -0.30, y: 1.66, z: -0.05),
                0.04, steel)
            box(Vec3(x: 0.17, y: 0.17, z: 0.17), color(0xF59E0B, roughness: 0.5),
                at: Vec3(x: -0.85, y: 1.72, z: -0.36))
            var dripSpec = ParticleKit.Spec()
            dripSpec.birthRate = 26
            dripSpec.lifeSpan = 1.5
            dripSpec.velocity = 1.15
            dripSpec.velocityVariation = 0.3
            dripSpec.direction = SCNVector3(0, -1, 0)
            dripSpec.spreading = 6
            dripSpec.size = 0.055
            dripSpec.sizeVariation = 0.02
            dripSpec.color = uiColor(0xBAE6FD, alpha: 0.9)
            dripSpec.image = ParticleKit.bubble()
            dripSpec.emitterRadius = 0.07
            let drip = ParticleKit.system(dripSpec)
            let emitter = SCNNode()
            emitter.position = v3(0, 1.25, 0)
            emitter.addParticleSystem(drip)
            g.addChildNode(emitter)
            build.particles.append((drip, 26, "drip"))
            let recv = SCNNode(); recv.position = v3(1.05, 0, 0.10)
            if !assembled { add(recv) }
            lathe([(0.001, 0), (0.42, 0), (0.47, 0.05), (0.23, 0.66), (0.23, 0.92),
                   (0.26, 0.98), (0.18, 0.98), (0.18, 0.68), (0.40, 0.10), (0.001, 0.06)],
                  glass, parent: recv, shadow: false)
            liquid(interior: [(0.36, 0.07), (0.30, 0.40)], maxLevel: 0.36,
                   hex: liquidHex, alpha: 0.7, parent: recv, fill: 0.45)
        case .lamp:
            liquid(interior: [(0.31, 0.06), (0.33, 0.20), (0.26, 0.44)],
                   maxLevel: 0.42, hex: 0x38BDF8, alpha: 0.55, parent: g, fill: 0.75)
            let flame = FlameHandle(scale: name.contains("喷灯") ? 1.35 : 1.0)
            flame.node.position = v3(0, 1.04, 0)
            g.addChildNode(flame.node)
            flame.setIntensity(heating ? 1 : 0)
            build.flame = flame
        case .crucible:
            let ring = add(NodeKit.node(GeoCache.torus(ring: 0.34, pipe: 0.045),
                                        ceramic, at: Vec3(x: 0, y: 0.48, z: 0)))
            ring.eulerAngles = v3(.pi / 2, 0, 0)
            for i in 0..<3 {
                let a = Double(i) / 3 * 2 * .pi + 0.5
                cyl(Vec3(x: cos(a) * 0.34, y: 0.48, z: sin(a) * 0.34),
                    Vec3(x: cos(a) * 0.52, y: 0, z: sin(a) * 0.52), 0.035, iron)
            }
            lathe([(0.30, 0.08), (0.20, 0.18), (0.001, 0.24)],
                  color(liquidHex, roughness: 0.9), parent: g)
            if heating {
                let glow = sphere(0.30, color(0xF97316, roughness: 1, alpha: 0.4,
                                              emissive: 1.5),
                                  at: Vec3(x: 0, y: 0.32, z: 0), parent: g)
                glow.castsShadow = false
                glow.renderingOrder = 8
            }
        case .dish:
            liquid(interior: [(0.32, 0.06), (0.46, 0.18), (0.54, 0.28)],
                   maxLevel: 0.26, hex: liquidHex, alpha: 0.8, parent: g)
            let crystals = SCNNode(); add(crystals)
            for i in 0..<14 {
                let a = seeded(i, 3) * 2 * .pi
                let rr = seeded(i, 4) * 0.36
                let chunk = box(Vec3(x: 0.10, y: 0.07, z: 0.10),
                                color(liquidHex, roughness: 0.25, emissive: 0.18),
                                at: Vec3(x: cos(a) * rr, y: 0.13, z: sin(a) * rr),
                                parent: crystals)
                chunk.eulerAngles = v3(seeded(i, 5), seeded(i, 6) * 3, seeded(i, 7))
            }
            crystals.scale = v3(0.4, 0.4, 0.4)
            build.sediment = crystals
        case .thermometer:
            // 液柱包装节点：控制器按 scale.y/position 动画（与程序化版同约定）
            let column = SCNNode()
            let inner = NodeKit.cylinderBetween(Vec3(x: 0, y: 0, z: 0),
                                                Vec3(x: 0, y: 1, z: 0), radius: 0.022,
                                                mat: color(0xDC2626, roughness: 0.3,
                                                           emissive: 0.35))
            column.addChildNode(inner)
            column.position = v3(-0.02, 0.68, 0)
            add(column, to: g)
            build.column = column
            box(Vec3(x: 0.62, y: 0.08, z: 0.5), wood, at: Vec3(x: 0, y: 0.04, z: 0))
        case .dropper:
            liquid(interior: [(0.025, 0.18), (0.045, 0.55), (0.045, 1.20)],
                   maxLevel: 1.15, hex: liquidHex, alpha: 0.85, parent: g)
            let drop = sphere(0.05, color(liquidHex, roughness: 0.1, alpha: 0.9,
                                          emissive: 0.2),
                              at: Vec3(x: 0, y: -0.10, z: 0), parent: g)
            drop.scale = v3(0.8, 1.3, 0.8)
            build.drop = drop
        case .mortar:
            lathe([(0.36, 0.30), (0.24, 0.42), (0.001, 0.48)],
                  color(liquidHex, roughness: 0.95), parent: g)
        case .cell:
            let liquidHandle = LiquidHandle(hex: liquidHex, alpha: 0.78)
            liquidHandle.configureBox(baseY: 0.06, width: 0.94, depth: 0.94,
                                      maxHeight: 0.84)
            liquidHandle.setFill(0.72, force: true)
            add(liquidHandle.node, to: g)
            build.liquids.append(liquidHandle)
            let deposit = box(Vec3(x: 0.05, y: 0.70, z: 0.55),
                              color(0xD97706, roughness: 0.55, metalness: 0.85),
                              at: Vec3(x: 0.30, y: 0.48, z: 0), parent: g)
            deposit.scale = v3(1, 0.15, 1)
            build.deposit = deposit
        default:
            break // stand/balance：OBJ 本体即完整装置
        }
        return true
    }

    /// 双壁烧杯/集气瓶/水槽/层析缸
    func buildBeaker() {
        let wide = name.contains("水槽") || name.contains("层析缸")
        let r: Double = wide ? 0.82 : 0.64
        let h: Double = wide ? 0.95 : 1.30
        let g = SCNNode(); add(g)
        lathe([(0.001, 0), (r - 0.08, 0), (r - 0.02, 0.05), (r, 0.14), (r, h - 0.06),
               (r + 0.045, h), (r - 0.055, h), (r - 0.06, h - 0.10), (r - 0.06, 0.12),
               (r - 0.12, 0.075), (0.001, 0.075)], glass, parent: g, shadow: false)
        let (hex, alpha) = comp.isMain ? (liquidHex, CGFloat(0.86))
                                       : reagentColor(name, fallback: liquidHex)
        liquid(interior: [(r - 0.085, 0.085), (r - 0.085, h - 0.12)],
               maxLevel: h - 0.18, hex: hex, alpha: alpha, parent: g)
        graduations(radius: r + 0.004, y0: 0.32, y1: h - 0.22, count: 5, parent: g)
        if comp.kind == .gasJar {
            // 磨口瓶口 + 毛玻璃盖片（斜搭）
            let rim = add(NodeKit.node(GeoCache.torus(ring: r - 0.01, pipe: 0.035),
                                       color(0xE8EEF2, roughness: 0.65, alpha: 0.85),
                                       at: Vec3(x: 0, y: h, z: 0)), to: g)
            rim.eulerAngles = v3(.pi / 2, 0, 0)
            let cover = box(Vec3(x: r * 2.25, y: 0.045, z: r * 2.25),
                            color(0xE2E8F0, roughness: 0.7, alpha: 0.8),
                            at: Vec3(x: r * 0.42, y: h + 0.07, z: 0), parent: g)
            cover.eulerAngles = v3(0, 0.3, 0.06)
            // 气体充填体积（气体收集进度）
            let gas = LiquidHandle(hex: liquidHex, alpha: 0.34)
            gas.configureLathe(interior: [(r - 0.09, 0.10), (r - 0.09, h - 0.10)],
                               maxLevel: h - 0.14)
            gas.setFill(0, force: true)
            gas.node.renderingOrder = 7
            add(gas.node, to: g)
            build.gasLiquid = gas
        }
        build.height = h + 0.15
    }

    func testTubeGroup(liquidHex hex: UInt32, alpha: CGFloat = 0.86) -> SCNNode {
        let g = SCNNode()
        var profile: [(Double, Double)] = []
        for i in 0...8 {  // 外壁圆底
            let t = Double(i) / 8 * .pi / 2
            profile.append((max(0.30 * sin(t), 0.001), 0.30 - 0.30 * cos(t)))
        }
        profile += [(0.30, 1.50), (0.345, 1.60), (0.27, 1.60), (0.25, 1.50), (0.25, 0.36)]
        for i in stride(from: 8, through: 0, by: -1) {  // 内壁圆底
            let t = Double(i) / 8 * .pi / 2
            profile.append((max(0.25 * sin(t), 0.001), 0.36 - 0.25 * cos(t)))
        }
        lathe(profile, glass, parent: g, shadow: false)
        liquid(interior: [(0.16, 0.16), (0.235, 0.38), (0.235, 1.42)],
               maxLevel: 1.30, hex: hex, alpha: alpha, parent: g)
        // 银镜镀层（银镜反应进度显现）
        let mirror = Chem3D.clone(Chem3D.colorMaterial(0xF1F5F9, roughness: 0.12,
                                                       metalness: 1.0, alpha: 0.9))
        mirror.transparency = 0
        mirror.blendMode = .alpha
        let mirrorNode = lathe([(0.245, 0.30), (0.245, 1.18)], mirror, parent: g, shadow: false)
        mirrorNode.renderingOrder = 4
        build.mirrorMaterial = mirror
        return g
    }

    func buildTestTube() {
        // 木质试管架 + 试管
        box(Vec3(x: 1.0, y: 0.09, z: 0.62), wood, at: Vec3(x: 0, y: 0.045, z: 0))
        box(Vec3(x: 1.0, y: 0.07, z: 0.62), wood, at: Vec3(x: 0, y: 0.62, z: 0))
        for sx in [-0.44, 0.44] {
            box(Vec3(x: 0.09, y: 0.62, z: 0.09), wood, at: Vec3(x: sx, y: 0.35, z: 0.24))
            box(Vec3(x: 0.09, y: 0.62, z: 0.09), wood, at: Vec3(x: sx, y: 0.35, z: -0.24))
        }
        let hole = add(NodeKit.node(GeoCache.torus(ring: 0.33, pipe: 0.028),
                                    color(0x6B4A2B, roughness: 0.85),
                                    at: Vec3(x: 0, y: 0.665, z: 0)))
        hole.eulerAngles = v3(.pi / 2, 0, 0)
        let (hex, alpha) = comp.isMain ? (liquidHex, CGFloat(0.86))
                                       : reagentColor(name, fallback: liquidHex)
        let tube = testTubeGroup(liquidHex: hex, alpha: alpha)
        tube.position = v3(0, 0.14, 0)
        add(tube)
        if name.contains("具支") {  // 支管
            tubePath([Vec3(x: 0.26, y: 1.42, z: 0), Vec3(x: 0.62, y: 1.30, z: 0),
                      Vec3(x: 0.78, y: 1.02, z: 0)], 0.065, glass)
        }
        build.height = 1.95
    }

    func buildConical() {
        let g = SCNNode(); add(g)
        lathe([(0.001, 0), (0.60, 0), (0.68, 0.06), (0.68, 0.14), (0.30, 1.08),
               (0.30, 1.46), (0.345, 1.54), (0.25, 1.54), (0.25, 1.10),
               (0.60, 0.16), (0.52, 0.08), (0.001, 0.08)], glass, parent: g, shadow: false)
        let (hex, alpha) = comp.isMain ? (liquidHex, CGFloat(0.86))
                                       : reagentColor(name, fallback: liquidHex)
        liquid(interior: [(0.56, 0.09), (0.58, 0.18), (0.40, 0.78), (0.26, 1.06)],
               maxLevel: 0.92, hex: hex, alpha: alpha, parent: g)
        graduations(radius: 0, y0: 0.28, y1: 0.86, count: 4, parent: g) { t in
            0.665 - t * 0.235
        }
        build.height = 1.72
    }

    func flaskGroup(distill: Bool) -> SCNNode {
        let g = SCNNode()
        var profile: [(Double, Double)] = []
        let cy = 0.72, rOut = 0.68
        let steps = 16
        for i in 0...steps {
            let t = Double(i) / Double(steps) * 2.78  // 0 → 约159°
            profile.append((max(rOut * sin(t), 0.001), cy - rOut * cos(t) + 0.04))
        }
        profile += [(0.24, 1.92), (0.285, 2.0), (0.20, 2.0), (0.19, 1.42)]
        let rIn = 0.615
        for i in stride(from: steps, through: 0, by: -1) {
            let t = Double(i) / Double(steps) * 2.78
            profile.append((max(rIn * sin(t), 0.001), cy - rIn * cos(t) + 0.10))
        }
        lathe(profile, glass, parent: g, shadow: false)
        let (hex, alpha) = comp.isMain ? (liquidHex, CGFloat(0.86))
                                       : reagentColor(name, fallback: liquidHex)
        liquid(interior: [(0.28, 0.18), (0.52, 0.38), (0.58, 0.66), (0.48, 0.98)],
               maxLevel: 0.95, hex: hex, alpha: alpha, parent: g)
        if distill {
            tubePath([Vec3(x: 0.20, y: 1.62, z: 0), Vec3(x: 0.72, y: 1.38, z: 0),
                      Vec3(x: 1.02, y: 0.98, z: 0)], 0.10, glass, parent: g)
            // 温度计穿过塞子（水银球在支管口）
            cyl(Vec3(x: 0, y: 1.55, z: 0), Vec3(x: 0, y: 2.62, z: 0), 0.045, glass, parent: g)
            sphere(0.075, color(0xDC2626, roughness: 0.3, emissive: 0.25),
                   at: Vec3(x: 0, y: 1.52, z: 0), parent: g)
            cyl(Vec3(x: 0, y: 1.55, z: 0), Vec3(x: 0, y: 2.25, z: 0), 0.02,
                color(0xDC2626, roughness: 0.35), parent: g)
        }
        // 磨口塞（软木）
        lathe([(0.16, 0), (0.20, 0.16), (0.27, 0.24), (0.27, 0.34), (0.001, 0.36)],
              cork, at: Vec3(x: 0, y: 1.86, z: 0), parent: g)
        return g
    }

    func buildFlask() {
        // 铁圈支架托住圆底烧瓶
        let ring = add(NodeKit.node(GeoCache.torus(ring: 0.44, pipe: 0.045), iron,
                                    at: Vec3(x: 0, y: 0.30, z: 0)))
        ring.eulerAngles = v3(.pi / 2, 0, 0)
        for i in 0..<3 {
            let a = Double(i) / 3 * 2 * .pi + 0.5
            cyl(Vec3(x: cos(a) * 0.44, y: 0.30, z: sin(a) * 0.44),
                Vec3(x: cos(a) * 0.58, y: 0.0, z: sin(a) * 0.58), 0.04, iron)
        }
        let flask = flaskGroup(distill: comp.kind == .distillFlask)
        flask.position = v3(0, 0.16, 0)
        add(flask)
        build.height = comp.kind == .distillFlask ? 2.95 : 2.45
    }

    func buildVolumetric() {
        let g = SCNNode(); add(g)
        lathe([(0.001, 0), (0.40, 0), (0.56, 0.16), (0.62, 0.48), (0.54, 0.86),
               (0.20, 1.10), (0.175, 1.18), (0.175, 2.02), (0.215, 2.10),
               (0.13, 2.10), (0.125, 1.20), (0.16, 1.08), (0.48, 0.84),
               (0.55, 0.50), (0.48, 0.20), (0.34, 0.08), (0.001, 0.08)],
              glass, parent: g, shadow: false)
        liquid(interior: [(0.36, 0.09), (0.52, 0.30), (0.54, 0.55), (0.44, 0.88),
                          (0.12, 1.14), (0.12, 1.95)],
               maxLevel: 1.92, hex: liquidHex, alpha: 0.7, parent: g)
        graduations(radius: 0.18, y0: 1.92, y1: 1.92, count: 1, parent: g)  // 定容标线
        lathe([(0.11, 0), (0.15, 0.14), (0.20, 0.20), (0.20, 0.30), (0.001, 0.32)],
              tealPlastic, at: Vec3(x: 0, y: 2.02, z: 0), parent: g)
        bottleLabel(radius: 0.60, y: 0.52, text: "容量瓶", parent: g)
        build.height = 2.55
    }

    func buildBurette() {
        // 铁架台 + 蝴蝶夹固定滴定管
        box(Vec3(x: 1.05, y: 0.10, z: 0.68), iron, at: Vec3(x: -0.1, y: 0.05, z: -0.30))
        cyl(Vec3(x: -0.42, y: 0.08, z: -0.30), Vec3(x: -0.42, y: 2.55, z: -0.30), 0.05, steel)
        box(Vec3(x: 0.18, y: 0.18, z: 0.18), color(0xF59E0B, roughness: 0.5),
            at: Vec3(x: -0.42, y: 1.95, z: -0.30))
        cyl(Vec3(x: -0.42, y: 1.95, z: -0.30), Vec3(x: 0.02, y: 1.95, z: -0.05), 0.04, steel)
        let clamp = add(NodeKit.node(GeoCache.torus(ring: 0.17, pipe: 0.035), steel,
                                     at: Vec3(x: 0.05, y: 1.95, z: 0)))
        clamp.eulerAngles = v3(.pi / 2, 0, 0)
        let g = SCNNode()
        g.position = v3(0.05, 0.85, 0)   // 管体抬升，尖嘴悬于瓶口上方
        add(g)
        lathe([(0.018, 0.30), (0.05, 0.52), (0.10, 0.66), (0.13, 0.78), (0.13, 2.28),
               (0.165, 2.36), (0.10, 2.36), (0.095, 0.82), (0.06, 0.62),
               (0.028, 0.44), (0.012, 0.34)], glass, parent: g, shadow: false)
        liquid(interior: [(0.05, 0.60), (0.09, 0.85), (0.09, 2.24)],
               maxLevel: 2.20, hex: liquidHex, alpha: 0.8, parent: g, fill: 0.85)
        graduations(radius: 0.134, y0: 0.95, y1: 2.22, count: 13, parent: g)
        // 活塞（酸式玻璃活塞 / 碱式橡胶管+玻璃珠）
        if name.contains("碱式") {
            cyl(Vec3(x: 0, y: 0.52, z: 0), Vec3(x: 0, y: 0.78, z: 0), 0.075, rubber, parent: g)
            sphere(0.085, glass, at: Vec3(x: 0, y: 0.65, z: 0), parent: g)
        } else {
            cyl(Vec3(x: -0.20, y: 0.72, z: 0), Vec3(x: 0.20, y: 0.72, z: 0), 0.085, glass, parent: g)
            box(Vec3(x: 0.30, y: 0.09, z: 0.13), tealPlastic,
                at: Vec3(x: 0.30, y: 0.72, z: 0), parent: g)
            sphere(0.07, tealPlastic, at: Vec3(x: -0.24, y: 0.72, z: 0), parent: g)
        }
        // 管口小漏斗（加液）
        lathe([(0.05, 0), (0.05, 0.12), (0.24, 0.34), (0.26, 0.38), (0.20, 0.36),
               (0.035, 0.16)], glass, at: Vec3(x: 0, y: 2.30, z: 0), parent: g, shadow: false)
        // 滴定液滴（动画下落）
        let drop = sphere(0.05, color(liquidHex, roughness: 0.1, alpha: 0.9, emissive: 0.2),
                          at: Vec3(x: 0, y: 0.24, z: 0), parent: g)
        drop.scale = v3(0.8, 1.25, 0.8)
        build.drop = drop
        build.dropBaseY = 1.09
        build.height = 3.80
    }

    func ringStand(height: Double) {
        box(Vec3(x: 1.0, y: 0.10, z: 0.66), iron, at: Vec3(x: -0.15, y: 0.05, z: -0.34))
        cyl(Vec3(x: -0.48, y: 0.08, z: -0.34), Vec3(x: -0.48, y: height + 0.55, z: -0.34),
            0.05, steel)
        box(Vec3(x: 0.17, y: 0.17, z: 0.17), color(0xF59E0B, roughness: 0.5),
            at: Vec3(x: -0.48, y: height, z: -0.34))
        cyl(Vec3(x: -0.48, y: height, z: -0.34), Vec3(x: -0.05, y: height, z: -0.06),
            0.04, steel)
        let ring = add(NodeKit.node(GeoCache.torus(ring: 0.40, pipe: 0.04), iron,
                                    at: Vec3(x: 0.05, y: height, z: 0)))
        ring.eulerAngles = v3(.pi / 2, 0, 0)
    }

    func buildFunnel() {
        if comp.kind == .sepFunnel {
            ringStand(height: 1.02)
            let g = SCNNode(); g.position = v3(0.05, 0.62, 0); add(g)
            var profile: [(Double, Double)] = [(0.045, 0.18), (0.05, 0.55), (0.16, 0.78)]
            for i in 0...12 {
                let t = Double(i) / 12 * 2.5
                profile.append((max(0.50 * sin(t), 0.16), 1.28 - 0.50 * cos(t)))
            }
            profile += [(0.17, 1.86), (0.21, 1.94), (0.13, 1.94), (0.125, 1.80)]
            for i in stride(from: 12, through: 0, by: -1) {
                let t = Double(i) / 12 * 2.5
                profile.append((max(0.44 * sin(t), 0.13), 1.28 - 0.44 * cos(t) + 0.04))
            }
            profile += [(0.10, 0.80), (0.035, 0.58), (0.03, 0.24)]
            lathe(profile, glass, parent: g, shadow: false)
            liquid(interior: [(0.14, 0.84), (0.40, 1.05), (0.45, 1.30), (0.38, 1.58)],
                   maxLevel: 1.52, hex: liquidHex, alpha: 0.85, parent: g)
            let upper = LiquidHandle(hex: 0xFDE68A, alpha: 0.55)
            upper.configureLathe(interior: [(0.40, 1.30), (0.38, 1.58), (0.24, 1.78)],
                                 maxLevel: 1.74)
            upper.setFill(0.55, force: true)
            add(upper.node, to: g)
            build.liquids.append(upper)
            cyl(Vec3(x: -0.18, y: 0.66, z: 0), Vec3(x: 0.18, y: 0.66, z: 0), 0.075, glass, parent: g)
            box(Vec3(x: 0.26, y: 0.08, z: 0.12), tealPlastic,
                at: Vec3(x: 0.27, y: 0.66, z: 0), parent: g)
            lathe([(0.11, 0), (0.14, 0.12), (0.19, 0.18), (0.001, 0.24)], cork,
                  at: Vec3(x: 0, y: 1.88, z: 0), parent: g)
            // 下方接收锥形瓶（组装场景由清单锥形瓶/烧杯充当，不重复）
            let recv = SCNNode(); recv.position = v3(0.05, 0, 0)
            if !assembled { add(recv) }
            lathe([(0.001, 0), (0.42, 0), (0.47, 0.05), (0.22, 0.62), (0.22, 0.84),
                   (0.25, 0.90), (0.18, 0.90), (0.18, 0.64), (0.40, 0.10), (0.001, 0.06)],
                  glass, parent: recv, shadow: false)
            build.height = 2.35
        } else {
            ringStand(height: 1.18)
            let g = SCNNode(); g.position = v3(0.05, 0.60, 0); add(g)
            lathe([(0.055, 0.30), (0.06, 0.95), (0.58, 1.62), (0.62, 1.68), (0.56, 1.66),
                   (0.045, 1.00), (0.04, 0.36)], glass, parent: g, shadow: false)
            // 滤纸锥（纸质贴图）
            lathe([(0.03, 1.02), (0.50, 1.60), (0.52, 1.63), (0.05, 1.06)], paper,
                  parent: g, shadow: false)
            let film = LiquidHandle(hex: liquidHex, alpha: 0.75)
            film.configureLathe(interior: [(0.06, 1.06), (0.30, 1.34), (0.44, 1.52)],
                                maxLevel: 1.48)
            film.setFill(0.6, force: true)
            add(film.node, to: g)
            build.liquids.append(film)
            let recv = SCNNode(); recv.position = v3(0.05, 0, 0)
            if !assembled { add(recv) }
            lathe([(0.001, 0), (0.40, 0), (0.44, 0.05), (0.44, 0.78), (0.47, 0.84),
                   (0.38, 0.84), (0.38, 0.10), (0.001, 0.06)], glass, parent: recv, shadow: false)
            liquid(interior: [(0.36, 0.07), (0.36, 0.72)], maxLevel: 0.66,
                   hex: liquidHex, alpha: 0.7, parent: recv, fill: 0.4)
            build.height = 1.95
        }
    }

    func buildBottle() {
        let amber = name.contains("溴") || name.contains("硝酸银") || name.contains("碘")
            || name.contains("浓硝酸")
        let g = SCNNode(); add(g)
        let bottleGlass: SCNMaterial
        if amber {
            bottleGlass = Chem3D.clone(Chem3D.material("glass"))
            bottleGlass.diffuse.contents = uiColor(0x92400E)
            bottleGlass.transparency = 0.42
            build.materials.append((bottleGlass, 0.22))
        } else {
            bottleGlass = glass
        }
        let wash = name.contains("洗气瓶")
        lathe([(0.001, 0), (0.38, 0), (0.44, 0.06), (0.45, 0.10), (0.45, 0.92),
               (0.38, 1.08), (0.20, 1.20), (0.20, 1.44), (0.24, 1.50), (0.16, 1.50),
               (0.155, 1.22), (0.34, 1.04), (0.39, 0.88), (0.39, 0.14), (0.001, 0.08)],
              bottleGlass, parent: g, shadow: false)
        let (hex, alpha) = reagentColor(name, fallback: liquidHex)
        liquid(interior: [(0.37, 0.09), (0.37, 0.88)], maxLevel: 0.84,
               hex: hex, alpha: alpha, parent: g)
        bottleLabel(radius: 0.452, y: 0.52, text: name, parent: g)
        if wash {  // 洗气瓶：长进短出导管
            tubePath([Vec3(x: -0.12, y: 2.05, z: 0), Vec3(x: -0.12, y: 0.28, z: 0)],
                     0.055, glass, parent: g, smooth: false)
            tubePath([Vec3(x: 0.14, y: 1.30, z: 0), Vec3(x: 0.14, y: 1.95, z: 0),
                      Vec3(x: 0.55, y: 2.02, z: 0)], 0.055, glass, parent: g)
            lathe([(0.15, 0), (0.19, 0.14), (0.22, 0.20)], rubber,
                  at: Vec3(x: 0, y: 1.42, z: 0), parent: g)
            build.height = 2.3
        } else {
            // 螺纹瓶盖（青塑）+ 防滑纹环
            lathe([(0.235, 0), (0.245, 0.05), (0.245, 0.20), (0.001, 0.23)],
                  tealPlastic, at: Vec3(x: 0, y: 1.44, z: 0), parent: g)
            for i in 0..<3 {
                let ring = add(NodeKit.node(GeoCache.torus(ring: 0.247, pipe: 0.012,
                                                           ringSeg: 48, pipeSeg: 8),
                                            tealPlastic,
                                            at: Vec3(x: 0, y: 1.50 + Double(i) * 0.055, z: 0)),
                               to: g)
                ring.eulerAngles = v3(.pi / 2, 0, 0)
            }
            build.height = 1.85
        }
    }

    func buildCondenser() {
        // 支架
        box(Vec3(x: 1.0, y: 0.10, z: 0.66), iron, at: Vec3(x: -0.55, y: 0.05, z: -0.36))
        cyl(Vec3(x: -0.85, y: 0.08, z: -0.36), Vec3(x: -0.85, y: 2.15, z: -0.36), 0.05, steel)
        cyl(Vec3(x: -0.85, y: 1.72, z: -0.36), Vec3(x: -0.30, y: 1.66, z: -0.05), 0.04, steel)
        box(Vec3(x: 0.17, y: 0.17, z: 0.17), color(0xF59E0B, roughness: 0.5),
            at: Vec3(x: -0.85, y: 1.72, z: -0.36))
        // 冷凝管本体：沿局部 Y 建模后倾斜（高进气、低出液）
        let g = SCNNode()
        g.position = v3(0.05, 1.18, 0)
        g.eulerAngles = v3(0, 0, 0.98)  // 局部 +Y 指向左上
        add(g)
        // 内管（蒸气通道）
        cyl(Vec3(x: 0, y: -1.45, z: 0), Vec3(x: 0, y: 1.45, z: 0), 0.115, glass, parent: g)
        // 外套管（冷却水夹套）
        cyl(Vec3(x: 0, y: -1.02, z: 0), Vec3(x: 0, y: 1.02, z: 0), 0.295, glass, parent: g)
        // 夹套冷却水（半透明蓝体积）
        let water = cyl(Vec3(x: 0, y: -0.98, z: 0), Vec3(x: 0, y: 0.98, z: 0), 0.265,
                        color(0x38BDF8, roughness: 0.08, alpha: 0.30), parent: g)
        water.castsShadow = false
        water.renderingOrder = 5
        for y in [-1.02, 1.02] {  // 夹套封口环
            let ring = add(NodeKit.node(GeoCache.torus(ring: 0.20, pipe: 0.085), glass,
                                        at: Vec3(x: 0, y: y, z: 0), castShadow: false), to: g)
            ring.eulerAngles = v3(.pi / 2, 0, 0)
        }
        for y in [-1.45, 1.45] {  // 磨口接口
            cyl(Vec3(x: 0, y: y - 0.09, z: 0), Vec3(x: 0, y: y + 0.09, z: 0), 0.15,
                color(0xE8EEF2, roughness: 0.6, alpha: 0.85), parent: g)
        }
        // 进水口（下端）/ 出水口（上端）+ 橡胶管
        cyl(Vec3(x: 0.24, y: -0.88, z: 0), Vec3(x: 0.52, y: -0.88, z: 0), 0.07, glass, parent: g)
        cyl(Vec3(x: -0.24, y: 0.88, z: 0), Vec3(x: -0.52, y: 0.88, z: 0), 0.07, glass, parent: g)
        tubePath([Vec3(x: 0.52, y: -0.88, z: 0), Vec3(x: 0.78, y: -1.05, z: 0.1),
                  Vec3(x: 0.85, y: -1.55, z: 0.15)], 0.075, rubber, parent: g)
        tubePath([Vec3(x: -0.52, y: 0.88, z: 0), Vec3(x: -0.80, y: 0.72, z: 0.1),
                  Vec3(x: -0.88, y: 0.25, z: 0.15)], 0.075, rubber, parent: g)
        // 内管冷凝液滴粒子（沿管向下）
        var spec = ParticleKit.Spec()
        spec.birthRate = 26
        spec.lifeSpan = 1.5
        spec.velocity = 1.15
        spec.velocityVariation = 0.3
        spec.direction = SCNVector3(0, -1, 0)
        spec.spreading = 6
        spec.size = 0.055
        spec.sizeVariation = 0.02
        spec.color = uiColor(0xBAE6FD, alpha: 0.9)
        spec.image = ParticleKit.bubble()
        spec.emitterRadius = 0.07
        let drip = ParticleKit.system(spec)
        let emitter = SCNNode()
        emitter.position = v3(0, 1.25, 0)
        emitter.addParticleSystem(drip)
        g.addChildNode(emitter)
        build.particles.append((drip, 26, "drip"))
        // 接收锥形瓶（右下；组装场景由清单锥形瓶充当，不重复）
        let recv = SCNNode(); recv.position = v3(1.05, 0, 0.1)
        if !assembled { add(recv) }
        lathe([(0.001, 0), (0.44, 0), (0.49, 0.06), (0.24, 0.70), (0.24, 0.95),
               (0.27, 1.01), (0.19, 1.01), (0.19, 0.72), (0.42, 0.12), (0.001, 0.07)],
              glass, parent: recv, shadow: false)
        liquid(interior: [(0.40, 0.08), (0.40, 0.16), (0.28, 0.55)], maxLevel: 0.5,
               hex: liquidHex, alpha: 0.7, parent: recv, fill: 0.45)
        build.height = 2.6
    }

    func buildLamp() {
        let laser = name.contains("激光") || name.contains("光源")
        if laser {
            // 激光笔：金属笔身 + 发射头（光束由现象层绘制）
            let g = SCNNode(); g.position = v3(0, 0.55, 0); add(g)
            cyl(Vec3(x: -0.75, y: 0, z: 0), Vec3(x: 0.45, y: 0, z: 0), 0.14, iron, parent: g)
            cyl(Vec3(x: 0.45, y: 0, z: 0), Vec3(x: 0.72, y: 0, z: 0), 0.10, steel, parent: g)
            sphere(0.055, color(0xEF4444, roughness: 0.2, emissive: 1.6),
                   at: Vec3(x: 0.74, y: 0, z: 0), parent: g)
            box(Vec3(x: 0.22, y: 0.07, z: 0.10), tealPlastic,
                at: Vec3(x: -0.1, y: 0.15, z: 0), parent: g)
            box(Vec3(x: 0.9, y: 0.08, z: 0.5), iron, at: Vec3(x: 0, y: 0.04, z: 0))
            cyl(Vec3(x: -0.2, y: 0.08, z: 0), Vec3(x: -0.2, y: 0.48, z: 0), 0.045, steel)
            build.height = 1.0
            return
        }
        let g = SCNNode(); add(g)
        let lampGlass = Chem3D.clone(Chem3D.material("glass"))
        lampGlass.diffuse.contents = uiColor(name.contains("喷灯") ? 0xF59E0B : 0x7DD3FC)
        lampGlass.transparency = 0.34
        build.materials.append((lampGlass, 0.22))
        lathe([(0.001, 0), (0.42, 0), (0.50, 0.08), (0.52, 0.22), (0.40, 0.58),
               (0.22, 0.72), (0.20, 0.86), (0.24, 0.92), (0.16, 0.92), (0.15, 0.74),
               (0.34, 0.56), (0.44, 0.24), (0.42, 0.10), (0.001, 0.07)],
              lampGlass, parent: g, shadow: false)
        liquid(interior: [(0.40, 0.08), (0.44, 0.24), (0.36, 0.52)], maxLevel: 0.5,
               hex: 0x38BDF8, alpha: 0.55, parent: g, fill: 0.75)
        let collar = add(NodeKit.node(GeoCache.torus(ring: 0.20, pipe: 0.045), steel,
                                      at: Vec3(x: 0, y: 0.90, z: 0)), to: g)
        collar.eulerAngles = v3(.pi / 2, 0, 0)
        cyl(Vec3(x: 0, y: 0.84, z: 0), Vec3(x: 0, y: 1.04, z: 0), 0.065,
            color(0x334155, roughness: 0.95), parent: g)  // 灯芯
        // 灯帽（放在一旁）
        lathe([(0.24, 0), (0.26, 0.05), (0.20, 0.30), (0.001, 0.34)], tealPlastic,
              at: Vec3(x: 0.72, y: 0, z: 0.28), parent: g)
        let flame = FlameHandle(scale: name.contains("喷灯") ? 1.35 : 1.0)
        flame.node.position = v3(0, 1.02, 0)
        g.addChildNode(flame.node)
        flame.setIntensity(heating ? 1 : 0)
        build.flame = flame
        build.height = 2.35
    }
}

extension ApparatusBuilder {
    func buildStand() {
        box(Vec3(x: 1.2, y: 0.12, z: 0.78), iron, at: Vec3(x: 0, y: 0.06, z: 0))
        box(Vec3(x: 1.05, y: 0.05, z: 0.64), color(0x39434C, roughness: 0.55, metalness: 0.7),
            at: Vec3(x: 0, y: 0.145, z: 0))
        cyl(Vec3(x: -0.45, y: 0.10, z: -0.18), Vec3(x: -0.45, y: 2.45, z: -0.18), 0.055, steel)
        sphere(0.075, steel, at: Vec3(x: -0.45, y: 2.48, z: -0.18))
        // 十字夹 + 试管夹（夹持试管，斜置加热姿态）
        box(Vec3(x: 0.20, y: 0.20, z: 0.20), color(0xF59E0B, roughness: 0.5),
            at: Vec3(x: -0.45, y: 1.80, z: -0.18))
        cyl(Vec3(x: -0.45, y: 1.80, z: -0.18), Vec3(x: 0.28, y: 1.80, z: 0.02), 0.042, steel)
        cyl(Vec3(x: -0.62, y: 1.80, z: -0.18), Vec3(x: -0.45, y: 1.80, z: -0.18), 0.035, steel)
        box(Vec3(x: 0.07, y: 0.30, z: 0.07), tealPlastic, at: Vec3(x: -0.66, y: 1.80, z: -0.18))
        let jawA = box(Vec3(x: 0.34, y: 0.09, z: 0.16), steel, at: Vec3(x: 0.42, y: 1.86, z: 0.16))
        jawA.eulerAngles = v3(0, 0.5, 0)
        let jawB = box(Vec3(x: 0.34, y: 0.09, z: 0.16), steel, at: Vec3(x: 0.42, y: 1.86, z: -0.14))
        jawB.eulerAngles = v3(0, -0.5, 0)
        cyl(Vec3(x: 0.28, y: 1.80, z: 0.02), Vec3(x: 0.42, y: 1.86, z: 0.02), 0.04, steel)
        let tube = testTubeGroup(liquidHex: liquidHex)
        tube.position = v3(0.52, 0.62, 0.02)
        tube.eulerAngles = v3(0, 0, -0.10)
        add(tube)
        // 铁圈（下层）
        box(Vec3(x: 0.17, y: 0.17, z: 0.17), color(0xF59E0B, roughness: 0.5),
            at: Vec3(x: -0.45, y: 0.95, z: -0.18))
        cyl(Vec3(x: -0.45, y: 0.95, z: -0.18), Vec3(x: 0.05, y: 0.95, z: -0.02), 0.04, steel)
        let ring = add(NodeKit.node(GeoCache.torus(ring: 0.42, pipe: 0.04), iron,
                                    at: Vec3(x: 0.28, y: 0.95, z: 0.02)))
        ring.eulerAngles = v3(.pi / 2, 0, 0)
        build.height = 2.75
    }

    func buildBalance() {
        if name.contains("秒表") || name.contains("计算器") {
            let g = SCNNode(); g.eulerAngles = v3(-0.5, 0.3, 0)
            g.position = v3(0, 0.42, 0); add(g)
            box(Vec3(x: 0.72, y: 1.05, z: 0.10), tealPlastic, at: Vec3(x: 0, y: 0, z: 0), parent: g)
            let tex = LabelKit.texture("calc|\(name)", size: CGSize(width: 260, height: 380)) { _, size in
                uiColor(0x0B2E35).setFill()
                UIBezierPath(rect: CGRect(origin: .zero, size: size)).fill()
                uiColor(0xA5F3FC).setFill()
                UIBezierPath(roundedRect: CGRect(x: 22, y: 24, width: size.width - 44, height: 76),
                             cornerRadius: 12).fill()
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.monospacedDigitSystemFont(ofSize: 46, weight: .bold),
                    .foregroundColor: uiColor(0x083344)]
                let text = self.name.contains("秒表") ? "00:42.6" : "0.1000"
                let ts = (text as NSString).size(withAttributes: attrs)
                (text as NSString).draw(at: CGPoint(x: size.width - 36 - ts.width, y: 40),
                                        withAttributes: attrs)
                for row in 0..<4 {
                    for col in 0..<4 {
                        uiColor(0x155E63).setFill()
                        UIBezierPath(roundedRect: CGRect(x: 24 + CGFloat(col) * 56,
                                                         y: 128 + CGFloat(row) * 58,
                                                         width: 46, height: 46),
                                     cornerRadius: 10).fill()
                    }
                }
            }
            let m = SCNMaterial(); m.lightingModel = .physicallyBased
            m.diffuse.contents = tex; m.roughness.contents = 0.4
            m.emission.contents = tex; m.emission.intensity = 0.35
            add(NodeKit.node(GeoCache.plane(0.64, 0.94), m, at: Vec3(x: 0, y: 0, z: 0.056),
                             castShadow: false), to: g)
            build.height = 1.35
            return
        }
        box(Vec3(x: 1.35, y: 0.42, z: 1.0), ceramic, at: Vec3(x: 0, y: 0.24, z: 0), chamfer: 0.06)
        box(Vec3(x: 1.35, y: 0.10, z: 1.0), tealPlastic, at: Vec3(x: 0, y: 0.50, z: 0), chamfer: 0.04)
        lathe([(0.001, 0), (0.34, 0), (0.42, 0.05), (0.44, 0.10), (0.40, 0.11),
               (0.001, 0.06)], steel, at: Vec3(x: -0.30, y: 0.56, z: 0))
        // 称量纸 + 样品
        lathe([(0.001, 0), (0.30, 0.01), (0.34, 0.05)], paper, at: Vec3(x: -0.30, y: 0.66, z: 0))
        lathe([(0.20, 0), (0.12, 0.10), (0.001, 0.16)], color(liquidHex, roughness: 0.9),
              at: Vec3(x: -0.30, y: 0.68, z: 0))
        let tex = LabelKit.texture("balance", size: CGSize(width: 320, height: 130)) { _, size in
            uiColor(0x04222A).setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 16).fill()
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedDigitSystemFont(ofSize: 64, weight: .bold),
                .foregroundColor: uiColor(0x5EEAD4)]
            let text = "12.340 g"
            let ts = (text as NSString).size(withAttributes: attrs)
            (text as NSString).draw(at: CGPoint(x: (size.width - ts.width) / 2,
                                                y: (size.height - ts.height) / 2),
                                    withAttributes: attrs)
        }
        let m = Chem3D.displayMaterial(texture: tex,
                                       emissionIntensity: 1.0,
                                       warm: false)
        let screen = add(NodeKit.node(GeoCache.plane(0.52, 0.21), m,
                                      at: Vec3(x: 0.36, y: 0.30, z: 0.505), castShadow: false))
        screen.eulerAngles = v3(-0.12, 0, 0)
        for i in 0..<3 {
            cyl(Vec3(x: 0.18 + Double(i) * 0.18, y: 0.13, z: 0.48),
                Vec3(x: 0.18 + Double(i) * 0.18, y: 0.13, z: 0.55), 0.045, tealPlastic)
        }
        for sx in [-0.55, 0.55] {
            cyl(Vec3(x: sx, y: 0, z: 0.38), Vec3(x: sx, y: 0.06, z: 0.38), 0.06, rubber)
            cyl(Vec3(x: sx, y: 0, z: -0.38), Vec3(x: sx, y: 0.06, z: -0.38), 0.06, rubber)
        }
        build.height = 1.15
    }

    func buildCrucible() {
        // 三脚架 + 泥三角 + 坩埚（盖斜搭）
        let ring = add(NodeKit.node(GeoCache.torus(ring: 0.46, pipe: 0.045), iron,
                                    at: Vec3(x: 0, y: 0.52, z: 0)))
        ring.eulerAngles = v3(.pi / 2, 0, 0)
        for i in 0..<3 {
            let a = Double(i) / 3 * 2 * .pi + 0.4
            cyl(Vec3(x: cos(a) * 0.46, y: 0.52, z: sin(a) * 0.46),
                Vec3(x: cos(a) * 0.62, y: 0, z: sin(a) * 0.62), 0.042, iron)
            cyl(Vec3(x: cos(a) * 0.30, y: 0.56, z: sin(a) * 0.30),
                Vec3(x: cos(a + 2.1) * 0.30, y: 0.56, z: sin(a + 2.1) * 0.30), 0.05, ceramic)
        }
        let g = SCNNode(); g.position = v3(0, 0.50, 0); add(g)
        lathe([(0.001, 0), (0.30, 0), (0.36, 0.06), (0.48, 0.52), (0.52, 0.60),
               (0.45, 0.60), (0.40, 0.16), (0.26, 0.08), (0.001, 0.08)], ceramic, parent: g)
        lathe([(0.34, 0), (0.24, 0.10), (0.001, 0.16)], color(liquidHex, roughness: 0.9),
              at: Vec3(x: 0, y: 0.10, z: 0), parent: g)
        if heating {
            let glow = sphere(0.34, color(0xF97316, roughness: 1, alpha: 0.4, emissive: 1.5),
                              at: Vec3(x: 0, y: 0.30, z: 0), parent: g)
            glow.castsShadow = false
            glow.renderingOrder = 8
        }
        let lid = lathe([(0.001, 0.16), (0.30, 0.12), (0.52, 0.02), (0.54, 0), (0.46, -0.03)],
                        ceramic, at: Vec3(x: 0.38, y: 0.66, z: 0.12), parent: g)
        lid.eulerAngles = v3(0.15, 0, -0.38)
        sphere(0.07, ceramic, at: Vec3(x: 0.30, y: 0.82, z: 0.12), parent: g)
        build.height = 1.55
    }

    func buildDish() {
        lathe([(0.001, 0), (0.40, 0), (0.46, 0.04), (0.74, 0.34), (0.78, 0.40),
               (0.70, 0.40), (0.42, 0.12), (0.001, 0.08)], ceramic)
        liquid(interior: [(0.38, 0.09), (0.52, 0.20), (0.64, 0.32)], maxLevel: 0.30,
               hex: liquidHex, alpha: 0.8)
        let crystals = SCNNode(); add(crystals)
        for i in 0..<14 {
            let a = seeded(i, 3) * 2 * .pi
            let rr = seeded(i, 4) * 0.42
            let chunk = box(Vec3(x: 0.10, y: 0.07, z: 0.10),
                            color(liquidHex, roughness: 0.25, emissive: 0.18),
                            at: Vec3(x: cos(a) * rr, y: 0.13, z: sin(a) * rr), parent: crystals)
            chunk.eulerAngles = v3(seeded(i, 5), seeded(i, 6) * 3, seeded(i, 7))
        }
        crystals.scale = v3(0.4, 0.4, 0.4)
        build.sediment = crystals
        build.height = 0.75
    }

    func buildThermometer() {
        let g = SCNNode(); g.eulerAngles = v3(0, 0, 0.10); g.position = v3(0, 0.06, 0); add(g)
        // 刻度背板（纸质贴图：刻度线 + 数字）
        let tex = LabelKit.texture("thermo-scale", size: CGSize(width: 150, height: 640)) { ctx, size in
            uiColor(0xF7F3E8).setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 18).fill()
            for i in 0...20 {
                let y = 40 + CGFloat(i) * 28
                let major = i % 5 == 0
                uiColor(0x334155).setFill()
                UIBezierPath(rect: CGRect(x: major ? 18 : 44, y: y,
                                          width: major ? 52 : 26, height: 3.4)).fill()
                if major {
                    let attrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.systemFont(ofSize: 30, weight: .bold),
                        .foregroundColor: uiColor(0x334155)]
                    let text = "\(100 - i * 5)"
                    (text as NSString).draw(at: CGPoint(x: 82, y: y - 16), withAttributes: attrs)
                }
            }
            _ = ctx
        }
        let m = SCNMaterial(); m.lightingModel = .physicallyBased
        m.diffuse.contents = tex; m.roughness.contents = 0.85
        box(Vec3(x: 0.34, y: 2.05, z: 0.045), paper, at: Vec3(x: 0, y: 1.08, z: -0.09), parent: g)
        add(NodeKit.node(GeoCache.plane(0.32, 1.95), m, at: Vec3(x: 0, y: 1.08, z: -0.062),
                         castShadow: false), to: g)
        cyl(Vec3(x: -0.02, y: 0.18, z: 0), Vec3(x: -0.02, y: 2.02, z: 0), 0.062, glass, parent: g)
        sphere(0.115, color(0xDC2626, roughness: 0.25, emissive: 0.3),
               at: Vec3(x: -0.02, y: 0.16, z: 0), parent: g)
        let column = cyl(Vec3(x: -0.02, y: 0.18, z: 0), Vec3(x: -0.02, y: 1.18, z: 0), 0.028,
                         color(0xDC2626, roughness: 0.3, emissive: 0.35), parent: g)
        build.column = column
        let ring = add(NodeKit.node(GeoCache.torus(ring: 0.09, pipe: 0.02), steel,
                                    at: Vec3(x: -0.02, y: 2.10, z: 0)), to: g)
        ring.eulerAngles = v3(0, 0, 0)
        box(Vec3(x: 0.62, y: 0.08, z: 0.5), wood, at: Vec3(x: 0, y: 0.04, z: 0))
        build.height = 2.45
    }

    func buildMeter() {
        if name.contains("量热计") {
            // 保温杯量热计：外壳 + 盖 + 搅拌棒 + 温度计
            lathe([(0.001, 0), (0.55, 0), (0.62, 0.08), (0.62, 1.05), (0.58, 1.12),
                   (0.52, 1.05), (0.52, 0.16), (0.001, 0.12)], tealPlastic)
            liquid(interior: [(0.50, 0.14), (0.50, 0.98)], maxLevel: 0.92,
                   hex: liquidHex, alpha: 0.8)
            lathe([(0.001, 0.10), (0.45, 0.08), (0.62, 0.0), (0.62, -0.06)], ceramic,
                  at: Vec3(x: 0, y: 1.14, z: 0))
            cyl(Vec3(x: -0.22, y: 0.35, z: 0), Vec3(x: -0.22, y: 1.75, z: 0), 0.04, glass)
            sphere(0.07, color(0xDC2626, roughness: 0.3), at: Vec3(x: -0.22, y: 0.32, z: 0))
            tubePath([Vec3(x: 0.25, y: 1.65, z: 0), Vec3(x: 0.25, y: 0.45, z: 0),
                      Vec3(x: 0.25, y: 0.30, z: 0.18)], 0.035, steel)
            let handle = add(NodeKit.node(GeoCache.torus(ring: 0.11, pipe: 0.028), steel,
                                          at: Vec3(x: 0.25, y: 1.72, z: 0)))
            handle.eulerAngles = v3(0, .pi / 2, 0)
            build.height = 2.05
            return
        }
        if name.contains("发生器") || name.contains("启普") {
            lathe([(0.001, 0), (0.42, 0), (0.50, 0.10), (0.50, 0.55), (0.30, 0.80),
                   (0.30, 1.05), (0.48, 1.25), (0.50, 1.55), (0.34, 1.85), (0.20, 1.95),
                   (0.20, 2.15), (0.24, 2.22)], glass, shadow: false)
            liquid(interior: [(0.44, 0.08), (0.44, 0.50), (0.28, 0.78)], maxLevel: 0.72,
                   hex: liquidHex, alpha: 0.8)
            tubePath([Vec3(x: 0.20, y: 2.05, z: 0), Vec3(x: 0.68, y: 2.12, z: 0),
                      Vec3(x: 0.85, y: 1.75, z: 0)], 0.06, glass)
            cyl(Vec3(x: -0.55, y: 1.55, z: 0), Vec3(x: -0.20, y: 1.55, z: 0), 0.07, tealPlastic)
            build.height = 2.5
            return
        }
        if name.contains("蓄电池") {
            let shell = box(Vec3(x: 1.15, y: 1.0, z: 0.72),
                            color(0x334155, roughness: 0.35, alpha: 0.55),
                            at: Vec3(x: 0, y: 0.55, z: 0), chamfer: 0.05)
            shell.castsShadow = false
            for i in 0..<5 {
                box(Vec3(x: 0.10, y: 0.78, z: 0.56),
                    i % 2 == 0 ? color(0x475569, roughness: 0.6, metalness: 0.6)
                               : color(0x92400E, roughness: 0.6, metalness: 0.5),
                    at: Vec3(x: -0.40 + Double(i) * 0.20, y: 0.52, z: 0))
            }
            box(Vec3(x: 1.2, y: 0.12, z: 0.78), iron, at: Vec3(x: 0, y: 1.10, z: 0))
            cyl(Vec3(x: -0.38, y: 1.16, z: 0), Vec3(x: -0.38, y: 1.38, z: 0), 0.09,
                color(0xDC2626, roughness: 0.4))
            cyl(Vec3(x: 0.38, y: 1.16, z: 0), Vec3(x: 0.38, y: 1.38, z: 0), 0.09, iron)
            build.height = 1.65
            return
        }
        // 通用仪表：pH计/电流表/电压表/演示器/密度计
        if name.contains("密度计") {
            cyl(Vec3(x: 0, y: 0.55, z: 0), Vec3(x: 0, y: 1.95, z: 0), 0.055, glass)
            sphere(0.17, glass, at: Vec3(x: 0, y: 0.38, z: 0))
            sphere(0.10, color(0x334155, roughness: 0.5, metalness: 0.7),
                   at: Vec3(x: 0, y: 0.26, z: 0))
            graduations(radius: 0.06, y0: 0.8, y1: 1.8, count: 8)
            lathe([(0.001, 0), (0.30, 0), (0.34, 0.05), (0.34, 0.55), (0.37, 0.60),
                   (0.30, 0.60), (0.30, 0.10), (0.001, 0.06)], glass, shadow: false)
            liquid(interior: [(0.28, 0.07), (0.28, 0.54)], maxLevel: 0.5,
                   hex: liquidHex, alpha: 0.75)
            build.height = 2.2
            return
        }
        box(Vec3(x: 1.08, y: 1.12, z: 0.66), color(0x164E63, roughness: 0.42),
            at: Vec3(x: 0, y: 0.62, z: 0), chamfer: 0.07)
        let isPH = name.contains("pH")
        let tex = LabelKit.texture("meter|\(name)", size: CGSize(width: 340, height: 220)) { _, size in
            uiColor(0xE0F7FA).setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 18).fill()
            if isPH {
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.monospacedDigitSystemFont(ofSize: 96, weight: .bold),
                    .foregroundColor: uiColor(0x083344)]
                let text = "7.00"
                let ts = (text as NSString).size(withAttributes: attrs)
                (text as NSString).draw(at: CGPoint(x: (size.width - ts.width) / 2, y: 42),
                                        withAttributes: attrs)
                let a2: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 34, weight: .bold),
                    .foregroundColor: uiColor(0x0F766E)]
                ("pH" as NSString).draw(at: CGPoint(x: 28, y: 160), withAttributes: a2)
            } else {
                // 指针表盘
                let center = CGPoint(x: size.width / 2, y: size.height * 0.82)
                for i in 0...10 {
                    let a = Double.pi * (1 - Double(i) / 10)
                    let r1: CGFloat = 118, r2: CGFloat = i % 5 == 0 ? 92 : 104
                    let p1 = CGPoint(x: center.x + CGFloat(cos(a)) * r1, y: center.y - CGFloat(sin(a)) * r1)
                    let p2 = CGPoint(x: center.x + CGFloat(cos(a)) * r2, y: center.y - CGFloat(sin(a)) * r2)
                    let path = UIBezierPath()
                    path.move(to: p1); path.addLine(to: p2)
                    uiColor(0x334155).setStroke()
                    path.lineWidth = i % 5 == 0 ? 5 : 3
                    path.stroke()
                }
                let needleA = Double.pi * 0.32
                let needle = UIBezierPath()
                needle.move(to: center)
                needle.addLine(to: CGPoint(x: center.x + CGFloat(cos(needleA)) * 108,
                                           y: center.y - CGFloat(sin(needleA)) * 108))
                uiColor(0xDC2626).setStroke()
                needle.lineWidth = 6
                needle.stroke()
                uiColor(0x083344).setFill()
                UIBezierPath(ovalIn: CGRect(x: center.x - 13, y: center.y - 13,
                                            width: 26, height: 26)).fill()
            }
        }
        // 表盘暖光自发光：指针表盘暖背光 / pH 数显冷背光，
        // 暗场可读 + 玻璃盖清漆反光（displayMaterial 统一）
        let m = Chem3D.displayMaterial(
            texture: tex, emissionIntensity: isPH ? 0.95 : 0.85,
            warm: !isPH)
        add(NodeKit.node(GeoCache.plane(0.78, 0.50), m, at: Vec3(x: 0, y: 0.86, z: 0.34),
                         castShadow: false))
        cyl(Vec3(x: 0.32, y: 0.34, z: 0.33), Vec3(x: 0.32, y: 0.34, z: 0.46), 0.11, iron)
        box(Vec3(x: 0.05, y: 0.16, z: 0.03), color(0xF59E0B, roughness: 0.5),
            at: Vec3(x: 0.32, y: 0.40, z: 0.47))
        // 端子：黑左（负极）/ 红右（正极），与组装导线锚点一致不交叉
        cyl(Vec3(x: -0.34, y: 0.30, z: 0.33), Vec3(x: -0.34, y: 0.30, z: 0.46), 0.07, iron)
        cyl(Vec3(x: -0.12, y: 0.30, z: 0.33), Vec3(x: -0.12, y: 0.30, z: 0.46), 0.07,
            color(0xDC2626, roughness: 0.4))
        if isPH {  // pH 电极探头 + 线缆
            tubePath([Vec3(x: -0.34, y: 0.30, z: 0.46), Vec3(x: -0.75, y: 0.55, z: 0.55),
                      Vec3(x: -0.82, y: 1.05, z: 0.35)], 0.032, rubber)
            cyl(Vec3(x: -0.82, y: 1.05, z: 0.35), Vec3(x: -0.82, y: 0.45, z: 0.35), 0.055, glass)
            sphere(0.075, color(0xA5F3FC, roughness: 0.15, alpha: 0.8),
                   at: Vec3(x: -0.82, y: 0.42, z: 0.35))
        }
        build.height = 1.5
    }

    func buildDropper() {
        if name.contains("量筒") {
            lathe([(0.001, 0), (0.34, 0), (0.38, 0.05), (0.30, 0.16), (0.30, 1.72),
                   (0.34, 1.80), (0.25, 1.80), (0.25, 0.22), (0.001, 0.14)],
                  glass, shadow: false)
            liquid(interior: [(0.23, 0.16), (0.23, 1.66)], maxLevel: 1.58,
                   hex: liquidHex, alpha: 0.75)
            graduations(radius: 0.305, y0: 0.35, y1: 1.62, count: 12)
            build.height = 2.05
            return
        }
        if name.contains("注射器") {
            let g = SCNNode(); g.eulerAngles = v3(0, 0, -0.35); g.position = v3(0, 0.55, 0); add(g)
            cyl(Vec3(x: -0.15, y: 0, z: 0), Vec3(x: 0.85, y: 0, z: 0), 0.17, glass, parent: g)
            cyl(Vec3(x: 0.05, y: 0, z: 0), Vec3(x: 0.80, y: 0, z: 0), 0.145,
                color(liquidHex, roughness: 0.1, alpha: 0.8), parent: g)
            cyl(Vec3(x: -0.85, y: 0, z: 0), Vec3(x: -0.12, y: 0, z: 0), 0.055, steel, parent: g)
            cyl(Vec3(x: -0.95, y: 0, z: 0), Vec3(x: -0.82, y: 0, z: 0), 0.20, tealPlastic, parent: g)
            cyl(Vec3(x: -0.15, y: 0, z: 0), Vec3(x: -0.05, y: 0, z: 0), 0.155, rubber, parent: g)
            box(Vec3(x: 0.06, y: 0.52, z: 0.30), tealPlastic, at: Vec3(x: 0.88, y: 0, z: 0), parent: g)
            cyl(Vec3(x: 0.92, y: 0, z: 0), Vec3(x: 1.45, y: 0, z: 0), 0.018, steel, parent: g)
            build.height = 1.5
            return
        }
        if name.contains("移液管") {
            cyl(Vec3(x: 0, y: 0.25, z: 0), Vec3(x: 0, y: 2.15, z: 0), 0.055, glass)
            sphere(0.19, glass, at: Vec3(x: 0, y: 1.25, z: 0))
            liquid(interior: [(0.04, 0.30), (0.04, 0.95), (0.15, 1.15), (0.15, 1.38),
                              (0.04, 1.60)], maxLevel: 1.95, hex: liquidHex, alpha: 0.8)
            graduations(radius: 0.06, y0: 1.75, y1: 2.05, count: 3)
            box(Vec3(x: 0.55, y: 0.08, z: 0.45), wood, at: Vec3(x: 0, y: 0.04, z: 0))
            build.height = 2.45
            return
        }
        // 胶头滴管（斜置于试剂瓶口上方）
        let g = SCNNode(); g.eulerAngles = v3(0, 0, 0.42); g.position = v3(-0.15, 0.75, 0); add(g)
        lathe([(0.012, 0), (0.045, 0.30), (0.075, 0.55), (0.075, 1.25), (0.09, 1.32)],
              glass, parent: g, shadow: false)
        liquid(interior: [(0.03, 0.10), (0.055, 0.60), (0.055, 1.20)], maxLevel: 1.15,
               hex: liquidHex, alpha: 0.85, parent: g)
        let bulb = sphere(0.20, color(0xDC2626, roughness: 0.85),
                          at: Vec3(x: 0, y: 1.52, z: 0), parent: g)
        bulb.scale = v3(1, 1.25, 1)
        let drop = sphere(0.05, color(liquidHex, roughness: 0.1, alpha: 0.9, emissive: 0.2),
                          at: Vec3(x: 0, y: -0.10, z: 0), parent: g)
        drop.scale = v3(0.8, 1.3, 0.8)
        build.drop = drop
        build.height = 2.1
    }

    func buildCell() {
        let g = SCNNode(); add(g)
        let shell = box(Vec3(x: 1.55, y: 1.30, z: 1.0), glass, at: Vec3(x: 0, y: 0.68, z: 0),
                        parent: g, chamfer: 0.03)
        shell.castsShadow = false
        shell.renderingOrder = 10
        let liquidHandle = LiquidHandle(hex: liquidHex, alpha: 0.78)
        liquidHandle.configureBox(baseY: 0.07, width: 1.40, depth: 0.86, maxHeight: 1.05)
        liquidHandle.setFill(0.72, force: true)
        add(liquidHandle.node, to: g)
        build.liquids.append(liquidHandle)
        // 槽口边框
        for (size, pos) in [(Vec3(x: 1.62, y: 0.07, z: 0.10), Vec3(x: 0, y: 1.36, z: 0.47)),
                            (Vec3(x: 1.62, y: 0.07, z: 0.10), Vec3(x: 0, y: 1.36, z: -0.47)),
                            (Vec3(x: 0.10, y: 0.07, z: 1.04), Vec3(x: 0.78, y: 1.36, z: 0)),
                            (Vec3(x: 0.10, y: 0.07, z: 1.04), Vec3(x: -0.78, y: 1.36, z: 0))] {
            box(size, tealPlastic, at: pos, parent: g)
        }
        // 两极板 + 接线柱 + 析出层（组装场景电极由清单电极件插槽，不内置）
        if assembled {
            let deposit = box(Vec3(x: 0.05, y: 0.85, z: 0.60),
                              color(0xD97706, roughness: 0.55, metalness: 0.85),
                              at: Vec3(x: 0.355, y: 0.55, z: 0), parent: g)
            deposit.scale = v3(1, 0.15, 1)
            build.deposit = deposit
            build.height = 1.65
            return
        }
        let leftMat = name.contains("平衡") ? steel : zinc
        box(Vec3(x: 0.13, y: 1.45, z: 0.66), leftMat, at: Vec3(x: -0.45, y: 0.95, z: 0), parent: g)
        box(Vec3(x: 0.13, y: 1.45, z: 0.66), copper, at: Vec3(x: 0.45, y: 0.95, z: 0), parent: g)
        let deposit = box(Vec3(x: 0.05, y: 0.85, z: 0.60),
                          color(0xD97706, roughness: 0.55, metalness: 0.85),
                          at: Vec3(x: 0.355, y: 0.55, z: 0), parent: g)
        deposit.scale = v3(1, 0.15, 1)
        build.deposit = deposit
        cyl(Vec3(x: -0.45, y: 1.68, z: 0), Vec3(x: -0.45, y: 1.88, z: 0), 0.07,
            color(0x2563EB, roughness: 0.4), parent: g)
        cyl(Vec3(x: 0.45, y: 1.68, z: 0), Vec3(x: 0.45, y: 1.88, z: 0), 0.07,
            color(0xDC2626, roughness: 0.4), parent: g)
        // 盐桥 U 形管（琼脂凝胶粉色）
        tubePath([Vec3(x: -0.45, y: 0.55, z: -0.28), Vec3(x: -0.45, y: 1.85, z: -0.28),
                  Vec3(x: 0, y: 2.05, z: -0.28), Vec3(x: 0.45, y: 1.85, z: -0.28),
                  Vec3(x: 0.45, y: 0.55, z: -0.28)], 0.085, glass, parent: g)
        tubePath([Vec3(x: -0.45, y: 0.62, z: -0.28), Vec3(x: -0.45, y: 1.82, z: -0.28),
                  Vec3(x: 0, y: 2.0, z: -0.28), Vec3(x: 0.45, y: 1.82, z: -0.28),
                  Vec3(x: 0.45, y: 0.62, z: -0.28)], 0.062,
                 color(0xF9A8D4, roughness: 0.35, alpha: 0.85), parent: g)
        build.height = 2.35
    }

    func buildElectrode() {
        if name.contains("丝") {
            tubePath([Vec3(x: -0.55, y: 0.25, z: 0), Vec3(x: -0.1, y: 0.85, z: 0),
                      Vec3(x: 0.45, y: 1.25, z: 0)], 0.028, steel)
            let loop = add(NodeKit.node(GeoCache.torus(ring: 0.11, pipe: 0.026), steel,
                                        at: Vec3(x: 0.55, y: 1.32, z: 0)))
            loop.eulerAngles = v3(0.4, 0.3, 0)
            cyl(Vec3(x: -0.85, y: 0.10, z: 0), Vec3(x: -0.55, y: 0.25, z: 0), 0.07, wood)
            build.height = 1.7
            return
        }
        if name.contains("钉") {
            cyl(Vec3(x: -0.5, y: 0.45, z: 0), Vec3(x: 0.45, y: 0.45, z: 0), 0.055, iron)
            cyl(Vec3(x: -0.58, y: 0.45, z: 0), Vec3(x: -0.48, y: 0.45, z: 0), 0.13, iron)
            let tip = add(NodeKit.node(GeoCache.cone(top: 0.001, bottom: 0.055, height: 0.30),
                                       iron, at: Vec3(x: 0.60, y: 0.45, z: 0)))
            tip.eulerAngles = v3(0, 0, -Double.pi / 2)
            build.height = 1.0
            return
        }
        // 电极板本体（插入主反应器溶液，不再自带小烧杯造成套娃）；
        // 几何与组装锚点一致：板底 0.095 / 板顶 1.945 / 接线球 2.18
        let plateMat: SCNMaterial = name.contains("铜") ? copper
            : name.contains("锌") ? zinc
            : name.contains("石墨") ? color(0x27272A, roughness: 0.55, metalness: 0.3)
            : name.contains("镁") ? color(0xD6DEE6, roughness: 0.35, metalness: 0.9)
            : iron
        // 电极拉丝高光保底：命名金属已挂着色器，石墨（弱档）/
        // 镁条在此补挂，保证所有电极板/棒都有各向异性感条纹
        if name.contains("石墨") {
            ChemShaderKit.applyBrushedMetal(plateMat, strength: 0.55)
        } else if name.contains("镁") {
            ChemShaderKit.applyBrushedMetal(plateMat, strength: 0.9)
        }
        if name.contains("石墨") {
            // 石墨电极：圆棒 + 铜套环 + 接线柱
            cyl(Vec3(x: 0, y: 0.10, z: 0), Vec3(x: 0, y: 1.95, z: 0), 0.11, plateMat)
            cyl(Vec3(x: 0, y: 1.72, z: 0), Vec3(x: 0, y: 1.95, z: 0), 0.145, copper)
        } else {
            let plate = box(Vec3(x: 0.46, y: 1.85, z: 0.08), plateMat,
                            at: Vec3(x: 0, y: 1.02, z: 0), chamfer: 0.015)
            plate.eulerAngles = v3(0, 0.18, 0)
            if name.contains("粗铜") {
                // 粗铜表面粗糙阳极泥斑
                for i in 0..<7 {
                    let spot = sphere(0.055, color(0x57534E, roughness: 0.95),
                                      at: Vec3(x: -0.16 + seeded(i, 11) * 0.32,
                                               y: 0.35 + seeded(i, 12) * 1.2,
                                               z: 0.055))
                    spot.scale = v3(1, 1, 0.45)
                }
            }
        }
        box(Vec3(x: 0.16, y: 0.22, z: 0.16), iron, at: Vec3(x: 0, y: 2.02, z: 0))
        sphere(0.065, color(0xDC2626, roughness: 0.4), at: Vec3(x: 0, y: 2.18, z: 0))
        build.height = 2.35
    }

    func buildPower() {
        box(Vec3(x: 1.25, y: 0.92, z: 0.82), color(0x1F2937, roughness: 0.45),
            at: Vec3(x: 0, y: 0.50, z: 0), chamfer: 0.06)
        box(Vec3(x: 1.10, y: 0.72, z: 0.04), color(0x164E63, roughness: 0.4),
            at: Vec3(x: 0, y: 0.52, z: 0.42))
        let tex = LabelKit.texture("power", size: CGSize(width: 320, height: 150)) { _, size in
            uiColor(0x04222A).setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 14).fill()
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedDigitSystemFont(ofSize: 62, weight: .bold),
                .foregroundColor: uiColor(0xF59E0B)]
            let text = "6.0 V"
            let ts = (text as NSString).size(withAttributes: attrs)
            (text as NSString).draw(at: CGPoint(x: (size.width - ts.width) / 2, y: 18),
                                    withAttributes: attrs)
            let a2: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 30, weight: .semibold),
                .foregroundColor: uiColor(0x5EEAD4)]
            ("直流电源 DC" as NSString).draw(at: CGPoint(x: 24, y: 102), withAttributes: a2)
        }
        let m = Chem3D.displayMaterial(texture: tex,
                                       emissionIntensity: 1.05,
                                       warm: true)
        add(NodeKit.node(GeoCache.plane(0.62, 0.29), m, at: Vec3(x: -0.16, y: 0.66, z: 0.45),
                         castShadow: false))
        cyl(Vec3(x: 0.38, y: 0.66, z: 0.44), Vec3(x: 0.38, y: 0.66, z: 0.58), 0.11, iron)
        sphere(0.045, color(0x22C55E, roughness: 0.3, emissive: 1.4),
               at: Vec3(x: 0.38, y: 0.90, z: 0.45))
        cyl(Vec3(x: -0.36, y: 0.24, z: 0.44), Vec3(x: -0.36, y: 0.24, z: 0.58), 0.075,
            color(0xDC2626, roughness: 0.4))
        cyl(Vec3(x: -0.08, y: 0.24, z: 0.44), Vec3(x: -0.08, y: 0.24, z: 0.58), 0.075, iron)
        // 导线由组装计划真连接（电极顶→电源端子），不垂落假导线
        build.height = 1.3
    }

    func buildTubeWire() {
        if name.contains("盐桥") {
            tubePath([Vec3(x: -0.55, y: 0.15, z: 0), Vec3(x: -0.55, y: 1.45, z: 0),
                      Vec3(x: 0, y: 1.72, z: 0), Vec3(x: 0.55, y: 1.45, z: 0),
                      Vec3(x: 0.55, y: 0.15, z: 0)], 0.10, glass)
            tubePath([Vec3(x: -0.55, y: 0.22, z: 0), Vec3(x: -0.55, y: 1.42, z: 0),
                      Vec3(x: 0, y: 1.66, z: 0), Vec3(x: 0.55, y: 1.42, z: 0),
                      Vec3(x: 0.55, y: 0.22, z: 0)], 0.072,
                     color(0xF9A8D4, roughness: 0.35, alpha: 0.9))
            sphere(0.10, color(0xF8FAFC, roughness: 0.95), at: Vec3(x: -0.55, y: 0.16, z: 0))
            sphere(0.10, color(0xF8FAFC, roughness: 0.95), at: Vec3(x: 0.55, y: 0.16, z: 0))
            build.height = 2.05
            return
        }
        if name.contains("导线") {
            tubePath([Vec3(x: -0.80, y: 0.15, z: 0.25), Vec3(x: -0.35, y: 0.95, z: 0.1),
                      Vec3(x: 0.35, y: 1.05, z: -0.05), Vec3(x: 0.80, y: 0.35, z: -0.2)],
                     0.04, color(0xDC2626, roughness: 0.8))
            tubePath([Vec3(x: -0.80, y: 0.12, z: -0.25), Vec3(x: -0.30, y: 0.75, z: -0.15),
                      Vec3(x: 0.40, y: 0.85, z: 0.1), Vec3(x: 0.80, y: 0.18, z: 0.25)],
                     0.04, rubber)
            for (pos, hex) in [(Vec3(x: -0.85, y: 0.15, z: 0.25), UInt32(0xDC2626)),
                               (Vec3(x: 0.85, y: 0.35, z: -0.2), UInt32(0xDC2626)),
                               (Vec3(x: -0.85, y: 0.12, z: -0.25), UInt32(0x1F2937)),
                               (Vec3(x: 0.85, y: 0.18, z: 0.25), UInt32(0x1F2937))] {
                let clip = box(Vec3(x: 0.26, y: 0.09, z: 0.12),
                               color(hex, roughness: 0.55), at: pos)
                clip.eulerAngles = v3(0, seeded(Int(pos.x * 10) + 20, 2) * 1.2, 0.2)
            }
            build.height = 1.4
            return
        }
        // 玻璃导管（弯管 + 橡胶连接段）
        tubePath([Vec3(x: -0.75, y: 0.25, z: 0), Vec3(x: -0.45, y: 1.05, z: 0),
                  Vec3(x: 0.30, y: 1.20, z: 0), Vec3(x: 0.72, y: 0.45, z: 0)],
                 0.075, glass)
        tubePath([Vec3(x: -0.18, y: 1.16, z: 0), Vec3(x: 0.12, y: 1.20, z: 0)],
                 0.095, rubber, smooth: false)
        build.height = 1.55
    }

    func buildWaterBath() {
        lathe([(0.001, 0), (0.72, 0), (0.80, 0.08), (0.82, 0.16), (0.82, 0.88),
               (0.87, 0.95), (0.76, 0.95), (0.75, 0.20), (0.001, 0.14)], steel)
        liquid(interior: [(0.73, 0.16), (0.73, 0.88)], maxLevel: 0.84,
               hex: name.contains("冰") ? 0xBAE6FD : 0x38BDF8, alpha: 0.55)
        // 内置锥形瓶
        let inner = SCNNode(); inner.position = v3(0, 0.30, 0); add(inner)
        lathe([(0.001, 0), (0.44, 0), (0.48, 0.05), (0.22, 0.72), (0.22, 1.0),
               (0.25, 1.06), (0.18, 1.06), (0.18, 0.74), (0.40, 0.12), (0.001, 0.06)],
              glass, parent: inner, shadow: false)
        liquid(interior: [(0.38, 0.07), (0.38, 0.14), (0.27, 0.52)], maxLevel: 0.48,
               hex: liquidHex, alpha: 0.85, parent: inner)
        for sx in [-1.0, 1.0] {
            let handle = add(NodeKit.node(GeoCache.torus(ring: 0.20, pipe: 0.04), steel,
                                          at: Vec3(x: sx * 0.88, y: 0.72, z: 0)))
            handle.eulerAngles = v3(0, .pi / 2, 0)
        }
        if name.contains("冰") {
            for i in 0..<8 {
                let a = seeded(i, 8) * 2 * .pi
                let cube = box(Vec3(x: 0.16, y: 0.13, z: 0.16),
                               color(0xE0F2FE, roughness: 0.15, alpha: 0.85),
                               at: Vec3(x: cos(a) * 0.58, y: 0.80, z: sin(a) * 0.58))
                cube.eulerAngles = v3(seeded(i, 9), seeded(i, 10) * 3, 0)
            }
        }
        // 水蒸气粒子
        var spec = ParticleKit.Spec()
        spec.birthRate = 22
        spec.lifeSpan = 2.0
        spec.velocity = 0.55
        spec.velocityVariation = 0.2
        spec.spreading = 16
        spec.size = 0.30
        spec.sizeVariation = 0.14
        spec.color = UIColor.white.withAlphaComponent(0.20)
        spec.emitterRadius = 0.55
        let steam = ParticleKit.system(spec)
        let emitter = SCNNode()
        emitter.position = v3(0, 0.95, 0)
        emitter.addParticleSystem(steam)
        add(emitter)
        build.particles.append((steam, 22, "steam"))
        build.height = 1.75
    }

    func buildMortar() {
        lathe([(0.001, 0), (0.42, 0), (0.50, 0.06), (0.70, 0.44), (0.74, 0.54),
               (0.66, 0.54), (0.46, 0.20), (0.001, 0.14)], ceramic)
        lathe([(0.40, 0), (0.28, 0.08), (0.001, 0.13)], color(liquidHex, roughness: 0.95),
              at: Vec3(x: 0, y: 0.15, z: 0))
        let pestle = add(NodeKit.node(GeoCache.capsule(radius: 0.11, height: 0.95),
                                      ceramic, at: Vec3(x: 0.38, y: 0.62, z: 0.1)))
        pestle.eulerAngles = v3(0.2, 0, -0.85)
        build.height = 1.15
    }

    func buildCard() {
        if name.contains("试纸") {
            lathe([(0.001, 0), (0.42, 0), (0.55, 0.10), (0.58, 0.16), (0.50, 0.16),
                   (0.001, 0.06)], ceramic)
            for i in 0..<3 {
                let strip = box(Vec3(x: 0.16, y: 0.025, z: 0.85), paper,
                                at: Vec3(x: -0.18 + Double(i) * 0.18, y: 0.14, z: 0))
                strip.eulerAngles = v3(0, Double(i - 1) * 0.35, 0)
                let tip = box(Vec3(x: 0.16, y: 0.03, z: 0.30),
                              color([0xEF4444, 0x2563EB, 0xA855F7][i], roughness: 0.8),
                              at: Vec3(x: -0.18 + Double(i) * 0.18, y: 0.15, z: 0.26))
                tip.eulerAngles = v3(0, Double(i - 1) * 0.35, 0)
            }
            build.height = 0.55
            return
        }
        if name.contains("滤纸") {
            lathe([(0.04, 0.55), (0.52, 1.25), (0.55, 1.29), (0.08, 0.60)], paper, shadow: false)
            cyl(Vec3(x: 0, y: 0.05, z: 0), Vec3(x: 0, y: 0.60, z: 0), 0.05, glass)
            build.height = 1.55
            return
        }
        if name.contains("棉花") {
            for i in 0..<9 {
                let a = seeded(i, 11) * 2 * .pi
                let rr = seeded(i, 12) * 0.38
                let puff = sphere(0.20 + seeded(i, 13) * 0.10,
                                  color(0xFFFFFF, roughness: 1),
                                  at: Vec3(x: cos(a) * rr, y: 0.20 + seeded(i, 14) * 0.22,
                                           z: sin(a) * rr))
                puff.scale = v3(1, 0.78, 1)
            }
            build.height = 0.85
            return
        }
        if name.contains("纱布") || name.contains("布条") {
            let tex = LabelKit.texture("gauze", size: CGSize(width: 256, height: 256)) { ctx, size in
                uiColor(0xF8FAFC).setFill()
                UIBezierPath(rect: CGRect(origin: .zero, size: size)).fill()
                uiColor(0xCBD5E1).setStroke()
                for i in 0...16 {
                    let p = UIBezierPath()
                    p.move(to: CGPoint(x: CGFloat(i) * 16, y: 0))
                    p.addLine(to: CGPoint(x: CGFloat(i) * 16, y: size.height))
                    p.lineWidth = 2; p.stroke()
                    let q = UIBezierPath()
                    q.move(to: CGPoint(x: 0, y: CGFloat(i) * 16))
                    q.addLine(to: CGPoint(x: size.width, y: CGFloat(i) * 16))
                    q.lineWidth = 2; q.stroke()
                }
                _ = ctx
            }
            let m = SCNMaterial(); m.lightingModel = .physicallyBased
            m.diffuse.contents = tex; m.roughness.contents = 0.95
            m.isDoubleSided = true
            let cloth = add(NodeKit.node(GeoCache.plane(1.05, 0.85), m,
                                         at: Vec3(x: 0, y: 0.55, z: 0), castShadow: false))
            cloth.eulerAngles = v3(-0.35, 0.25, 0.08)
            build.height = 1.15
            return
        }
        // 资料卡/图表（画架 + 印刷贴图）
        let tex = LabelKit.texture("card|\(name)", size: CGSize(width: 420, height: 540)) { _, size in
            uiColor(0xF7F3E8).setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 20).fill()
            uiColor(Chem3D.tealHex).setFill()
            UIBezierPath(rect: CGRect(x: 0, y: 0, width: size.width, height: 84)).fill()
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 40, weight: .bold),
                .foregroundColor: UIColor.white]
            let ts = (self.name as NSString).size(withAttributes: titleAttrs)
            let scale = min(1, (size.width - 36) / max(ts.width, 1))
            let f = UIFont.systemFont(ofSize: 40 * scale, weight: .bold)
            let a2: [NSAttributedString.Key: Any] = [.font: f, .foregroundColor: UIColor.white]
            let ts2 = (self.name as NSString).size(withAttributes: a2)
            (self.name as NSString).draw(at: CGPoint(x: (size.width - ts2.width) / 2,
                                                y: (84 - ts2.height) / 2),
                                    withAttributes: a2)
            // 图表柱 + 文本行
            let bars: [CGFloat] = [0.45, 0.72, 0.58, 0.9, 0.66]
            for (i, v) in bars.enumerated() {
                uiColor(i == 3 ? Chem3D.amberHex : Chem3D.tealHex).setFill()
                let h = v * 190
                UIBezierPath(roundedRect: CGRect(x: 48 + CGFloat(i) * 68, y: 330 - h,
                                                 width: 46, height: h),
                             cornerRadius: 8).fill()
            }
            uiColor(0x94A3B8).setFill()
            UIBezierPath(rect: CGRect(x: 36, y: 330, width: size.width - 72, height: 4)).fill()
            for i in 0..<4 {
                uiColor(0xCBD5E1).setFill()
                UIBezierPath(roundedRect: CGRect(x: 44, y: 368 + CGFloat(i) * 40,
                                                 width: size.width - 88 - CGFloat(i % 2) * 70,
                                                 height: 18), cornerRadius: 9).fill()
            }
        }
        let m = SCNMaterial(); m.lightingModel = .physicallyBased
        m.diffuse.contents = tex; m.roughness.contents = 0.85
        let card = add(NodeKit.node(GeoCache.box(0.98, 1.30, 0.04, chamfer: 0.015),
                                    paper, at: Vec3(x: 0, y: 0.85, z: 0)))
        card.eulerAngles = v3(-0.10, 0.15, 0)
        let face = add(NodeKit.node(GeoCache.plane(0.94, 1.26), m,
                                    at: Vec3(x: 0.012, y: 0.85, z: 0.028), castShadow: false))
        face.eulerAngles = v3(-0.10, 0.15, 0)
        cyl(Vec3(x: -0.38, y: 0, z: -0.18), Vec3(x: -0.30, y: 0.55, z: -0.05), 0.035, wood)
        cyl(Vec3(x: 0.38, y: 0, z: -0.18), Vec3(x: 0.30, y: 0.55, z: -0.05), 0.035, wood)
        box(Vec3(x: 0.95, y: 0.07, z: 0.30), wood, at: Vec3(x: 0, y: 0.18, z: 0.02))
        build.height = 1.75
    }

    func buildModelBalls() {
        if name.contains("气球") {
            let balloon = sphere(0.58, color(liquidHex, roughness: 0.35),
                                 at: Vec3(x: 0, y: 1.05, z: 0))
            balloon.scale = v3(0.92, 1.12, 0.92)
            let knot = add(NodeKit.node(GeoCache.cone(top: 0.02, bottom: 0.10, height: 0.16),
                                        color(liquidHex, roughness: 0.5),
                                        at: Vec3(x: 0, y: 0.34, z: 0)))
            knot.eulerAngles = v3(.pi, 0, 0)
            tubePath([Vec3(x: 0, y: 0.28, z: 0), Vec3(x: 0.18, y: 0.05, z: 0.1),
                      Vec3(x: 0.05, y: -0.25, z: 0)], 0.016,
                     color(0xE2E8F0, roughness: 0.9))
            build.height = 1.95
            return
        }
        if name.contains("晶胞") {
            let e = 0.62
            let corners = [Vec3(x: -e, y: 0.15, z: -e), Vec3(x: e, y: 0.15, z: -e),
                           Vec3(x: e, y: 0.15, z: e), Vec3(x: -e, y: 0.15, z: e),
                           Vec3(x: -e, y: 1.39, z: -e), Vec3(x: e, y: 1.39, z: -e),
                           Vec3(x: e, y: 1.39, z: e), Vec3(x: -e, y: 1.39, z: e)]
            let edges = [(0, 1), (1, 2), (2, 3), (3, 0), (4, 5), (5, 6), (6, 7), (7, 4),
                         (0, 4), (1, 5), (2, 6), (3, 7)]
            for (a, b) in edges {
                cyl(corners[a], corners[b], 0.028,
                    color(Chem3D.mintHex, roughness: 0.4, emissive: 0.35))
            }
            for (i, c) in corners.enumerated() {
                sphere(0.20, color(i % 2 == 0 ? 0xA855F7 : 0x22C55E, roughness: 0.3),
                       at: c)
            }
            sphere(0.24, color(0x22C55E, roughness: 0.3), at: Vec3(x: 0, y: 0.77, z: 0))
            for c in corners {
                cyl(Vec3(x: 0, y: 0.77, z: 0), c, 0.022, steel)
            }
            build.height = 1.85
            return
        }
        // 球棍模型（甲烷式）
        let center = Vec3(x: 0, y: 0.85, z: 0)
        sphere(0.34, color(0x334155, roughness: 0.3), at: center)
        let dirs = [Vec3(x: 0.62, y: 0.62, z: 0.62), Vec3(x: 0.62, y: -0.62, z: -0.62),
                    Vec3(x: -0.62, y: 0.62, z: -0.62), Vec3(x: -0.62, y: -0.62, z: 0.62)]
        for d in dirs {
            let p = center + d
            cyl(center, p, 0.055, steel)
            sphere(0.22, color(0xF8FAFC, roughness: 0.35), at: p)
        }
        cyl(Vec3(x: 0, y: 0, z: 0), Vec3(x: 0, y: 0.45, z: 0), 0.05, iron)
        lathe([(0.001, 0), (0.42, 0), (0.46, 0.06), (0.001, 0.09)], iron)
        build.height = 1.85
    }

    func buildTool() {
        if name.contains("玻璃棒") || name.contains("搅拌棒") {
            lathe([(0.001, 0), (0.36, 0), (0.40, 0.05), (0.40, 0.72), (0.43, 0.78),
                   (0.34, 0.78), (0.34, 0.10), (0.001, 0.06)], glass, shadow: false)
            liquid(interior: [(0.32, 0.07), (0.32, 0.68)], maxLevel: 0.62,
                   hex: liquidHex, alpha: 0.8)
            cyl(Vec3(x: -0.12, y: 0.18, z: 0), Vec3(x: 0.55, y: 1.55, z: 0.1), 0.045, glass)
            sphere(0.055, glass, at: Vec3(x: 0.55, y: 1.55, z: 0.1))
            build.height = 1.85
            return
        }
        if name.contains("镊子") {
            for s in [-1.0, 1.0] {
                let arm = box(Vec3(x: 0.13, y: 1.25, z: 0.045), steel,
                              at: Vec3(x: s * 0.14, y: 0.72, z: 0))
                arm.eulerAngles = v3(0, 0, s * 0.16)
                let tip = box(Vec3(x: 0.09, y: 0.30, z: 0.04), steel,
                              at: Vec3(x: s * 0.045, y: 0.16, z: 0))
                tip.eulerAngles = v3(0, 0, s * 0.05)
            }
            box(Vec3(x: 0.34, y: 0.16, z: 0.09), steel, at: Vec3(x: 0, y: 1.38, z: 0))
            build.height = 1.7
            return
        }
        if name.contains("小刀") {
            let blade = box(Vec3(x: 0.95, y: 0.20, z: 0.035), steel,
                            at: Vec3(x: 0.42, y: 0.42, z: 0))
            blade.eulerAngles = v3(0, 0, 0.18)
            let edge = box(Vec3(x: 0.95, y: 0.05, z: 0.02),
                           color(0xE8EEF2, roughness: 0.15, metalness: 1),
                           at: Vec3(x: 0.44, y: 0.325, z: 0))
            edge.eulerAngles = v3(0, 0, 0.18)
            let handle = add(NodeKit.node(GeoCache.capsule(radius: 0.11, height: 0.85),
                                          wood, at: Vec3(x: -0.55, y: 0.30, z: 0)))
            handle.eulerAngles = v3(0, 0, 1.35)
            build.height = 0.95
            return
        }
        if name.contains("坩埚钳") {
            for s in [-1.0, 1.0] {
                tubePath([Vec3(x: s * 0.30, y: 0.05, z: 0), Vec3(x: s * 0.10, y: 0.85, z: 0),
                          Vec3(x: s * 0.30, y: 1.55, z: 0)], 0.045, iron)
                let jaw = box(Vec3(x: 0.20, y: 0.34, z: 0.06), iron,
                              at: Vec3(x: s * 0.34, y: 1.68, z: 0))
                jaw.eulerAngles = v3(0, 0, -s * 0.35)
            }
            sphere(0.085, steel, at: Vec3(x: 0, y: 0.88, z: 0))
            build.height = 2.05
            return
        }
        if name.contains("泥三角") {
            for i in 0..<3 {
                let a = Double(i) / 3 * 2 * .pi
                let b = Double(i + 1) / 3 * 2 * .pi
                cyl(Vec3(x: cos(a) * 0.52, y: 0.45, z: sin(a) * 0.52),
                    Vec3(x: cos(b) * 0.52, y: 0.45, z: sin(b) * 0.52), 0.07, ceramic)
                cyl(Vec3(x: cos(a) * 0.52, y: 0.45, z: sin(a) * 0.52),
                    Vec3(x: cos(a) * 0.66, y: 0.0, z: sin(a) * 0.66), 0.035, iron)
            }
            build.height = 0.8
            return
        }
        if name.contains("钴玻璃") {
            let plate = box(Vec3(x: 0.85, y: 1.05, z: 0.05),
                            color(0x1D4ED8, roughness: 0.08, alpha: 0.55),
                            at: Vec3(x: 0, y: 0.72, z: 0))
            plate.eulerAngles = v3(-0.12, 0.2, 0)
            plate.castsShadow = false
            box(Vec3(x: 0.95, y: 0.09, z: 0.09), iron, at: Vec3(x: 0, y: 0.20, z: 0.02))
            cyl(Vec3(x: 0, y: 0, z: 0), Vec3(x: 0, y: 0.22, z: 0), 0.045, iron)
            build.height = 1.55
            return
        }
        if name.contains("铅笔") {
            let body = cyl(Vec3(x: -0.65, y: 0.35, z: 0), Vec3(x: 0.45, y: 0.85, z: 0), 0.075,
                           color(0xF59E0B, roughness: 0.6))
            _ = body
            let tip = add(NodeKit.node(GeoCache.cone(top: 0.001, bottom: 0.075, height: 0.30),
                                       wood, at: Vec3(x: 0.57, y: 0.90, z: 0)))
            tip.eulerAngles = v3(0, 0, -1.13)
            sphere(0.035, color(0x1F2937, roughness: 0.5), at: Vec3(x: 0.70, y: 0.96, z: 0))
            build.height = 1.25
            return
        }
        if name.contains("砂纸") || name.contains("木条") || name.contains("布条") {
            let hex: UInt32 = name.contains("砂纸") ? 0x92400E
                : name.contains("木条") ? 0xC69A68 : liquidHex
            let strip = box(Vec3(x: 0.30, y: 1.25, z: 0.04),
                            color(hex, roughness: 0.95), at: Vec3(x: 0, y: 0.68, z: 0))
            strip.eulerAngles = v3(-0.18, 0.3, 0.12)
            build.height = 1.5
            return
        }
        // 沸石/碎瓷片/干燥剂等小颗粒（表面皿盛放）
        lathe([(0.001, 0), (0.40, 0), (0.58, 0.16), (0.62, 0.22), (0.54, 0.22),
               (0.001, 0.08)], glass, shadow: false)
        for i in 0..<12 {
            let a = seeded(i, 15) * 2 * .pi
            let rr = seeded(i, 16) * 0.34
            let chunk = box(Vec3(x: 0.13, y: 0.09, z: 0.13),
                            color(0xE7E5E4, roughness: 0.9),
                            at: Vec3(x: cos(a) * rr, y: 0.16, z: sin(a) * rr))
            chunk.eulerAngles = v3(seeded(i, 17), seeded(i, 18) * 3, seeded(i, 19))
        }
        build.height = 0.6
    }

    func buildSolidPile() {
        lathe([(0.001, 0), (0.48, 0), (0.66, 0.14), (0.70, 0.20), (0.62, 0.20),
               (0.001, 0.07)], glass, shadow: false)
        let hex: UInt32
        let rough: CGFloat
        let metal: CGFloat
        if name.contains("锌") { hex = 0x9AA7B4; rough = 0.45; metal = 0.9 }
        else if name.contains("大理石") || name.contains("碳酸钙") { hex = 0xF1F5F9; rough = 0.8; metal = 0 }
        else if name.contains("海带") { hex = 0x365314; rough = 0.9; metal = 0 }
        else if name.contains("铝") { hex = 0xD6DEE6; rough = 0.35; metal = 0.9 }
        else if name.contains("铜") { hex = 0xB87333; rough = 0.35; metal = 1 }
        else if name.contains("铁") { hex = 0x475569; rough = 0.55; metal = 0.85 }
        else if name.contains("晶体") { hex = liquidHex; rough = 0.2; metal = 0 }
        else { hex = liquidHex; rough = 0.92; metal = 0 }
        let mat = color(hex, roughness: rough, metalness: metal,
                        emissive: name.contains("晶体") ? 0.15 : 0)
        if name.contains("片") && !name.contains("碎") {
            for i in 0..<4 {
                let plate = box(Vec3(x: 0.72, y: 0.045, z: 0.52), mat,
                                at: Vec3(x: seeded(i, 20) * 0.14 - 0.07,
                                         y: 0.16 + Double(i) * 0.055,
                                         z: seeded(i, 21) * 0.14 - 0.07))
                plate.eulerAngles = v3(0, seeded(i, 22) * 0.9 - 0.45, 0)
            }
            build.height = 0.65
            return
        }
        lathe([(0.55, 0.10), (0.42, 0.32), (0.20, 0.55), (0.001, 0.66)], mat)
        for i in 0..<16 {
            let a = seeded(i, 23) * 2 * .pi
            let rr = 0.18 + seeded(i, 24) * 0.40
            let chunk = box(Vec3(x: 0.14, y: 0.11, z: 0.14), mat,
                            at: Vec3(x: cos(a) * rr, y: 0.18 + seeded(i, 25) * 0.22,
                                     z: sin(a) * rr))
            chunk.eulerAngles = v3(seeded(i, 26) * 2, seeded(i, 27) * 3, seeded(i, 28))
        }
        build.height = 1.0
    }
}

/// 工厂入口：按组件配置构建单件仪器
enum ApparatusFactory {
    static func build(_ comp: SceneComponent, liquidHex: UInt32,
                      heating: Bool, assembled: Bool = false) -> ComponentBuild {
        let builder = ApparatusBuilder(comp: comp, liquidHex: liquidHex,
                                       heating: heating, assembled: assembled)
        builder.buildKind()
        // 抬升/插入溶液的组装件不贴台面接触阴影（避免悬空暗盘）
        if !assembled || (comp.pos.y <= -1.25 && comp.kind != .electrode) {
            builder.addContactShadow()
        }
        return builder.build
    }
    /// 仪器单位高度（标签定位用）：OBJ 仪器取 ObjCatalog，其余程序化估高
    static func approxHeight(_ kind: ApparatusKind) -> Double {
        if let spec = ObjCatalog.spec(kind) { return spec.labelHeight }
        switch kind {
        case .electrode: return 2.1
        case .waterBath: return 1.75
        case .modelBalls: return 1.85
        case .card: return 1.75
        case .meter: return 1.5
        case .power: return 1.3
        case .tube, .wire: return 1.55
        case .tool: return 1.7
        case .solidPile: return 1.0
        default: return 1.75
        }
    }
}
