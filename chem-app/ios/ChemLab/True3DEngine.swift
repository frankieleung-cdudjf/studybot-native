import SwiftUI
import SceneKit
import UIKit

// MARK: - 化境真 3D 引擎（SceneKit / PBR）
// 实验装置、分子/晶体、虚拟实验共用：
//  · SCNView + allowsCameraControl 自由视角/缩放，multisampling2X 抗锯齿（封顶，防发烫）
//  · SCNCamera wantsHDR + bloom/vignetting 色调映射，方向光 shadow map 阴影
//  · scene.lightingEnvironment IBL 环境光（Textures3D/environment_lab.png，缺失回退）
//  · PBR 材质（lightingModel = .physicallyBased）：albedo/normal/roughness/metalness
//    贴图约定 Resources/Textures3D/<name>_albedo.png 等，缺失时回退纯色参数不崩溃
//  · 回转体（lathe）72 段、管路沿路径扫掠、几何/材质/贴图缓存复用
//  · SCNParticleSystem 现象粒子（火焰/气泡/沉淀/火花/烟雾/光束…）

// MARK: 基础换算

func uiColor(_ hex: UInt32, alpha: CGFloat = 1) -> UIColor {
    UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}
func v3(_ x: Double, _ y: Double, _ z: Double) -> SCNVector3 {
    SCNVector3(Float(x), Float(y), Float(z))
}
func v3(_ p: Vec3) -> SCNVector3 { v3(p.x, p.y, p.z) }
extension Vec3 {
    init(_ v: SCNVector3) { self.init(x: Double(v.x), y: Double(v.y), z: Double(v.z)) }
    static func + (a: Vec3, b: SCNVector3) -> Vec3 { a + Vec3(b) }
}

enum Chem3D {
    static let amberHex: UInt32 = 0xF59E0B
    static let mintHex: UInt32 = 0x5EEAD4
    static let tealHex: UInt32 = 0x14B8A6
    static let deepHex: UInt32 = 0x06222A

    // MARK: 贴图加载（Bundle/Textures3D 文件夹引用，兼容平铺与 Resources 子目录）
    private static var imageCache: [String: UIImage?] = [:]
    static func textureImage(_ fileName: String) -> UIImage? {
        // 缓存键含降采样档位，切换画质后自动按新档位重建
        // 环境 IBL 豁免降采样至 2048：条形高光与暗场层次靠它，降到 1024 会糊
        let maxDim = fileName == "environment_lab.png"
            ? max(RenderSettings.shared.textureMaxDimension, 2048)
            : RenderSettings.shared.textureMaxDimension
        let key = "\(fileName)@\(Int(maxDim))"
        if let cached = imageCache[key] { return cached }
        let base = (fileName as NSString).deletingPathExtension
        let ext = (fileName as NSString).pathExtension
        var found: UIImage? = nil
        for sub in ["Textures3D", "Resources/Textures3D", nil] as [String?] {
            if let url = Bundle.main.url(forResource: base, withExtension: ext, subdirectory: sub),
               let img = UIImage(contentsOfFile: url.path) {
                found = img; break
            }
        }
        if found == nil { found = UIImage(named: fileName) }
        if let img = found { found = downsample(img, maxDimension: maxDim) }
        if imageCache.count > 64 { imageCache.removeAll() }
        imageCache[key] = found
        return found
    }

    /// 纹理降采样：长边超过档位上限时等比缩小，降显存与发热
    static func downsample(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height) * image.scale
        guard longest > maxDimension, longest > 0 else { return image }
        let ratio = maxDimension / longest
        let target = CGSize(width: max(size.width * ratio, 1),
                            height: max(size.height * ratio, 1))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    /// 释放全部模型/解析缓存（设置页手动、内存警告、切换画质时调用）
    static func clearAllCaches() {
        imageCache.removeAll()
        materialCache.removeAll()
        GeoCache.clear()
        LabelKit.clearCache()
        ObjModelStore.clearCache()
        EquationParser.clearParseCache()
    }
    static var environmentImage: UIImage? { textureImage("environment_lab.png") }

    // MARK: PBR 材质库
    /// 命名材质模板（贴图缺失 → 纯色 + 物理参数回退）。返回的是缓存模板，
    /// 使用方须 copy() 后再改 emissive/transparency 等实例属性。
    private static var materialCache: [String: SCNMaterial] = [:]
    static func material(_ name: String) -> SCNMaterial {
        if let m = materialCache[name] { return m }
        // OBJ usemtl 变体：复用基础贴图集 + 颜色/透明度/粗糙度因子
        // （与 materials.mtl 的 Kd/d 一致；transparency 在 SceneKit 中
        // 1=不透明，与 MTL 的 d 同向）
        let variant: (base: String, tint: UInt32, opacity: CGFloat,
                      roughness: CGFloat)?
        switch name {
        case "frosted_glass": variant = ("glass", 0xF5FAFA, 0.48, 0.52)
        case "amber_glass":   variant = ("glass", 0x6B330B, 0.38, 0.14)
        case "liquid_blue":   variant = ("liquid", 0x1A57C7, 0.58, 0.16)
        case "liquid_amber":  variant = ("liquid", 0xB86B1A, 0.62, 0.16)
        case "lead_dioxide":  variant = ("lead_plate", 0x6B4D38, 1.0, 0.68)
        case "dark_marking":  variant = ("rubber", 0x8C8C94, 1.0, 0.72)
        case "mercury_red":   variant = ("glass", 0xC70D0B, 0.92, 0.20)
        default:              variant = nil
        }
        let texName = variant?.base ?? name
        let spec: (hex: UInt32, roughness: CGFloat, metalness: CGFloat, alpha: CGFloat)
        switch texName {
        case "bench":         spec = (0x173F46, 0.52, 0.0, 1)
        case "brushed_steel": spec = (0xB9C6D2, 0.34, 0.92, 1)
        case "cast_iron":     spec = (0x2C333A, 0.62, 0.78, 1)
        case "glass":         spec = (0xD9F2FF, 0.06, 0.0, 1)
        case "rubber":        spec = (0x23272D, 0.92, 0.0, 1)
        case "ceramic":       spec = (0xF4F6F8, 0.24, 0.0, 1)
        case "cork":          spec = (0xC69A68, 0.95, 0.0, 1)
        case "copper":        spec = (0xB87333, 0.30, 1.0, 1)
        case "zinc":          spec = (0x9AA7B4, 0.46, 0.90, 1)
        case "teal_plastic":  spec = (0x0F766E, 0.42, 0.0, 1)
        case "paper_label":   spec = (0xF7F3E8, 0.86, 0.0, 1)
        case "wood":          spec = (0x9A6B43, 0.72, 0.0, 1)
        case "liquid":        spec = (0xBFE3F2, 0.08, 0.0, 1)
        case "graphite":      spec = (0x2A2D33, 0.42, 0.65, 1)
        case "platinum":      spec = (0xD6DEE6, 0.16, 1.0, 1)
        case "iron":          spec = (0x6E7884, 0.38, 0.94, 1)
        case "lead_plate":    spec = (0x707882, 0.62, 0.68, 1)
        case "agar_gel":      spec = (0xE8D9B0, 0.35, 0.0, 1)
        default:              spec = (0x94A3B8, 0.5, 0.0, 1)
        }
        let m = SCNMaterial()
        m.name = name
        m.lightingModel = .physicallyBased
        if let albedo = textureImage("\(texName)_albedo.png") {
            m.diffuse.contents = albedo
        } else {
            m.diffuse.contents = uiColor(spec.hex, alpha: spec.alpha)
        }
        if let normal = textureImage("\(texName)_normal.png") {
            m.normal.contents = normal
            m.normal.intensity = 1.0
        }
        if let rough = textureImage("\(texName)_roughness.png") {
            m.roughness.contents = rough
        } else {
            m.roughness.contents = spec.roughness
        }
        if let metal = textureImage("\(texName)_metalness.png") {
            m.metalness.contents = metal
        } else {
            m.metalness.contents = spec.metalness
        }
        for prop in [m.diffuse, m.normal, m.roughness, m.metalness] {
            prop.wrapS = .repeat; prop.wrapT = .repeat
            prop.mipFilter = .linear
            prop.minificationFilter = .linear
            prop.magnificationFilter = .linear
        }
        if name == "liquid" || name == "agar_gel" {
            // 可染色液体/盐桥琼脂：半透明体积感 + 清漆表面高光
            m.transparency = name == "liquid" ? 0.55 : 0.72
            m.blendMode = .alpha
            m.isDoubleSided = true
            m.writesToDepthBuffer = false
            m.fresnelExponent = 1.8
            if let env = environmentImage {
                m.reflective.contents = env
                m.reflective.intensity = 0.8
            }
            m.clearCoat.contents = 1.0
            m.clearCoatRoughness.contents = 0.08
        }
        if name == "glass" {
            // 双壁玻璃：低粗糙 PBR + 透明度 + 环境反射近似折射/菲涅尔
            m.transparency = 0.16
            m.multiply.contents = uiColor(0xA8C4CE)
            m.blendMode = .alpha
            m.isDoubleSided = true
            m.writesToDepthBuffer = false
            m.fresnelExponent = 1.6
            if let env = environmentImage {
                m.reflective.contents = env
                m.reflective.intensity = 0.55
            }
            m.clearCoat.contents = 1.0
            m.clearCoatRoughness.contents = 0.06
        }
        if let variant {
            // 变体因子：multiply 着色（贴图之上）、不透明度、粗糙度标量
            m.multiply.contents = uiColor(variant.tint)
            m.roughness.contents = variant.roughness
            if variant.opacity < 1 {
                m.transparency = variant.opacity
                m.blendMode = .alpha
                m.isDoubleSided = true
                m.writesToDepthBuffer = false
                m.fresnelExponent = 2.0
                if let env = environmentImage {
                    m.reflective.contents = env
                    m.reflective.intensity = 0.75
                }
                m.clearCoat.contents = 0.9
                m.clearCoatRoughness.contents = 0.1
            }
        }
        if name == "ceramic" || name == "teal_plastic" {
            m.clearCoat.contents = 0.55
            m.clearCoatRoughness.contents = 0.28
        }
        // 金属极板/钢架 CG 质感：环境反射拉满，锌/铜/钢一眼可辨
        if ["copper", "zinc", "brushed_steel", "cast_iron"].contains(texName),
           let env = environmentImage {
            m.reflective.contents = env
            m.reflective.intensity = texName == "cast_iron" ? 0.4 : 0.7
        }
        materialCache[name] = m
        return m
    }

    /// 纯色 PBR 材质模板（按参数缓存，使用方 copy 后改实例属性）
    static func colorMaterial(_ hex: UInt32, roughness: CGFloat = 0.45,
                              metalness: CGFloat = 0.0, alpha: CGFloat = 1,
                              emissive: CGFloat = 0) -> SCNMaterial {
        let key = "c\(hex)-\(roughness)-\(metalness)-\(alpha)-\(emissive)"
        if let m = materialCache[key] { return m }
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = uiColor(hex, alpha: alpha)
        m.roughness.contents = roughness
        m.metalness.contents = metalness
        if alpha < 1 { m.blendMode = .alpha }
        if emissive > 0 {
            m.emission.contents = uiColor(hex)
            m.emission.intensity = emissive
        }
        if metalness > 0.5, let env = environmentImage {
            m.reflective.contents = env
            m.reflective.intensity = 0.6
        }
        materialCache[key] = m
        return m
    }

    /// 液体材质（每件仪器独立实例：颜色/液面随进度动画）
    static func liquidMaterial(_ hex: UInt32, alpha: CGFloat = 0.46) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = uiColor(hex, alpha: alpha)
        m.roughness.contents = 0.05
        m.metalness.contents = 0.0
        m.transparency = alpha
        m.blendMode = .alpha
        m.emission.contents = uiColor(hex)
        m.emission.intensity = 0.04
        // 液体体积感：清漆液面高光 + 环境反射，半透明里仍有厚度
        m.clearCoat.contents = 1.0
        m.clearCoatRoughness.contents = 0.05
        m.fresnelExponent = 1.8
        if let env = environmentImage {
            m.reflective.contents = env
            m.reflective.intensity = 0.65
        }
        return m
    }

    static func clone(_ m: SCNMaterial) -> SCNMaterial {
        (m.copy() as? SCNMaterial) ?? m
    }

    // MARK: 场景骨架（相机 / 灯光 / 阴影 / IBL / HDR）
    struct Stage {
        var scene: SCNScene
        var world: SCNNode          // 内容根（兴趣中心对齐原点，供 orbit 旋转）
        var cameraNode: SCNNode
        var keyLight: SCNNode
    }

    /// 舞台背景贴图：纵向深海渐变 + 中央青绿辉光 + 底部暗角，营造景深
    static func stageBackgroundTexture(hex: UInt32) -> UIImage {
        LabelKit.texture("stage-bg-\(hex)", size: CGSize(width: 512, height: 512)) { ctx, size in
            let colors = [uiColor(0x0B3642).cgColor, uiColor(hex).cgColor,
                          uiColor(0x02090D).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: colors, locations: [0, 0.55, 1]) {
                ctx.drawLinearGradient(grad, start: .zero,
                                       end: CGPoint(x: 0, y: size.height),
                                       options: [])
            }
            let glow = [UIColor(red: 0.10, green: 0.85, blue: 0.70, alpha: 0.30).cgColor,
                        UIColor(red: 0.10, green: 0.85, blue: 0.70, alpha: 0).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: glow, locations: [0, 1]) {
                ctx.drawRadialGradient(
                    grad,
                    startCenter: CGPoint(x: size.width * 0.5, y: size.height * 0.42),
                    startRadius: 0,
                    endCenter: CGPoint(x: size.width * 0.5, y: size.height * 0.42),
                    endRadius: size.width * 0.62, options: [])
            }
        }
    }

    static func makeStage(worldOffsetY: Double = 0.25,
                          backgroundHex: UInt32 = deepHex) -> Stage {
        let scene = SCNScene()
        if let env = environmentImage {
            scene.lightingEnvironment.contents = env
            scene.lightingEnvironment.intensity = 0.78
        }
        // CG 舞台背景：深海渐变 + 中央辉光（景深感），IBL 只负责照明反射
        scene.background.contents = stageBackgroundTexture(hex: backgroundHex)
        scene.fogColor = uiColor(0x04161C)
        scene.fogStartDistance = 15
        scene.fogEndDistance = 32
        scene.fogDensityExponent = 1.4
        let world = SCNNode()
        world.position = v3(0, worldOffsetY, 0)
        scene.rootNode.addChildNode(world)

        // 相机：HDR + bloom + 暗角（tonemapping 近似）
        let camera = SCNCamera()
        camera.fieldOfView = 40
        camera.zNear = 0.1
        camera.zFar = 80
        camera.wantsHDR = RenderSettings.shared.hdrEnabled
        camera.exposureOffset = -0.08
        camera.minimumExposure = -0.6
        camera.maximumExposure = 1.4
        camera.bloomIntensity = RenderSettings.shared.hdrEnabled ? 0.26 : 0
        camera.bloomThreshold = 0.75
        camera.bloomBlurRadius = 7
        camera.vignettingIntensity = 0.34
        camera.vignettingPower = 0.55
        let cameraNode = SCNNode()
        cameraNode.camera = camera
        cameraNode.position = v3(4.4, 3.4, 10.4)
        cameraNode.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(cameraNode)

        // 主光：方向光 + shadow map
        let key = SCNLight()
        key.type = .directional
        key.intensity = 1120
        key.color = uiColor(0xFFF2E0)
        key.castsShadow = RenderSettings.shared.effectiveShadows
        key.shadowMode = .deferred
        let shadowSize = RenderSettings.shared.shadowMapSize
        key.shadowMapSize = CGSize(width: shadowSize, height: shadowSize)
        key.shadowRadius = 6
        key.shadowBias = 0.004
        key.shadowSampleCount = 8  // 封顶 8 采样，柔和靠半径不靠采样堆
        key.shadowColor = UIColor(white: 0, alpha: 0.5)
        key.orthographicScale = 6.0
        key.zNear = 1
        key.zFar = 40
        let keyNode = SCNNode()
        keyNode.light = key
        keyNode.position = v3(6.5, 9.5, 6.0)
        keyNode.look(at: SCNVector3(0, -0.4, 0))
        scene.rootNode.addChildNode(keyNode)

        // 补光（冷色，无阴影）+ 轮廓光
        let fill = SCNLight()
        fill.type = .directional
        fill.intensity = 290
        fill.color = uiColor(0xBFE8FF)
        let fillNode = SCNNode()
        fillNode.light = fill
        fillNode.position = v3(-7, 3.5, 4.5)
        fillNode.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(fillNode)

        let rim = SCNLight()
        rim.type = .directional
        rim.intensity = 520
        rim.color = uiColor(0x9FF5E2)
        let rimNode = SCNNode()
        rimNode.light = rim
        rimNode.position = v3(-2.5, 5.5, -8)
        rimNode.look(at: SCNVector3(0, 0.4, 0))
        scene.rootNode.addChildNode(rimNode)

        // 无环境图时用弱环境光兜底，避免 PBR 全黑
        if environmentImage == nil {
            let amb = SCNLight()
            amb.type = .ambient
            amb.intensity = 260
            amb.color = uiColor(0xCFE8EC)
            let ambNode = SCNNode()
            ambNode.light = amb
            scene.rootNode.addChildNode(ambNode)
        }
        return Stage(scene: scene, world: world, cameraNode: cameraNode, keyLight: keyNode)
    }

    static func configure(_ view: SCNView, stage: Stage, interactive: Bool,
                          antialiasing: SCNAntialiasingMode = .multisampling2X) {
        view.scene = stage.scene
        view.pointOfView = stage.cameraNode
        view.allowsCameraControl = interactive
        view.autoenablesDefaultLighting = false
        let aaCap = RenderSettings.shared.antialiasingCap
        view.antialiasingMode = aaCap >= 4 ? antialiasing
            : (aaCap >= 2 ? .multisampling2X : .none)
        view.isJitteringEnabled = false
        view.backgroundColor = uiColor(deepHex)
        view.preferredFramesPerSecond = min(RenderSettings.shared.effectiveFPS, 60)
        view.showsStatistics = false
        if interactive {
            view.defaultCameraController.interactionMode = .orbitTurntable
            view.defaultCameraController.inertiaEnabled = true
        }
    }

    /// 球面坐标放置相机并朝向原点（初始视角/复位/缩放滑杆）
    static func placeCamera(_ node: SCNNode, azimuth: Double, elevation: Double,
                            distance: Double, animated: Bool = false) {
        let x = distance * cos(elevation) * sin(azimuth)
        let y = distance * sin(elevation)
        let z = distance * cos(elevation) * cos(azimuth)
        let apply = {
            node.position = v3(x, y, z)
            node.look(at: SCNVector3(0, 0, 0))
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
}

// MARK: - 几何缓存与构建器

enum GeoCache {
    private static var cache: [String: SCNGeometry] = [:]
    static func clear() { cache.removeAll() }
    /// LOD：按画质档缩放几何段数（低档大幅减面，防发烫）
    static func lodSegments(_ base: Int, minimum: Int = 10) -> Int {
        max(minimum, Int((Double(base) * RenderSettings.shared.segmentScale)
            .rounded()))
    }
    static func get(_ key: String, _ make: () -> SCNGeometry) -> SCNGeometry {
        if let g = cache[key] { return g }
        let g = make()
        if cache.count > 512 { cache.removeAll() }
        cache[key] = g
        return g
    }
    /// 共享几何 + 独立材质：浅拷贝几何（共享顶点源）后挂材质
    static func withMaterial(_ geo: SCNGeometry, _ mat: SCNMaterial) -> SCNGeometry {
        let g = (geo.copy() as? SCNGeometry) ?? geo
        g.materials = [mat]
        return g
    }

    static func sphere(radius: Double, segments: Int = 48) -> SCNGeometry {
        let seg = lodSegments(segments)
        return get("sph\(radius)-\(seg)") {
            let s = SCNSphere(radius: CGFloat(radius))
            s.segmentCount = seg
            s.isGeodesic = false
            return s
        }
    }
    static func unitSphere(segments: Int = 56) -> SCNGeometry { sphere(radius: 1, segments: segments) }
    static func cylinder(radius: Double, height: Double, radial: Int = 72) -> SCNGeometry {
        let seg = lodSegments(radial)
        return get("cyl\(radius)-\(height)-\(seg)") {
            let c = SCNCylinder(radius: CGFloat(radius), height: CGFloat(height))
            c.radialSegmentCount = seg
            c.heightSegmentCount = 1
            return c
        }
    }
    static func cone(top: Double, bottom: Double, height: Double, radial: Int = 72) -> SCNGeometry {
        let seg = lodSegments(radial)
        return get("cone\(top)-\(bottom)-\(height)-\(seg)") {
            let c = SCNCone(topRadius: CGFloat(top), bottomRadius: CGFloat(bottom),
                            height: CGFloat(height))
            c.radialSegmentCount = seg
            c.heightSegmentCount = 1
            return c
        }
    }
    static func box(_ w: Double, _ h: Double, _ d: Double, chamfer: Double = 0.02) -> SCNGeometry {
        let ch = min(chamfer, min(w, min(h, d)) * 0.22)
        return get("box\(w)-\(h)-\(d)-\(ch)") {
            let b = SCNBox(width: CGFloat(w), height: CGFloat(h), length: CGFloat(d),
                           chamferRadius: CGFloat(ch))
            b.widthSegmentCount = 1; b.heightSegmentCount = 1; b.lengthSegmentCount = 1
            return b
        }
    }
    static func torus(ring: Double, pipe: Double, ringSeg: Int = 72, pipeSeg: Int = 20) -> SCNGeometry {
        let rSeg = lodSegments(ringSeg), pSeg = lodSegments(pipeSeg, minimum: 6)
        return get("tor\(ring)-\(pipe)-\(rSeg)-\(pSeg)") {
            let t = SCNTorus(ringRadius: CGFloat(ring), pipeRadius: CGFloat(pipe))
            t.ringSegmentCount = rSeg
            t.pipeSegmentCount = pSeg
            return t
        }
    }
    static func capsule(radius: Double, height: Double) -> SCNGeometry {
        let seg = lodSegments(48)
        return get("cap\(radius)-\(height)-\(seg)") {
            let c = SCNCapsule(capRadius: CGFloat(radius), height: CGFloat(height))
            c.radialSegmentCount = seg
            c.heightSegmentCount = lodSegments(12, minimum: 4)
            c.capSegmentCount = lodSegments(24, minimum: 8)
            return c
        }
    }
    static func plane(_ w: Double, _ h: Double) -> SCNGeometry {
        get("pln\(w)-\(h)") { SCNPlane(width: CGFloat(w), height: CGFloat(h)) }
    }

    /// 回转体：profile 为 (半径, 高度) 截面折线（按截面环绕方向给出，
    /// 法线取 (dy, -dr) 使外壁/内壁/底面朝向正确），默认 72 段。
    static func lathe(profile: [(Double, Double)], segments: Int = 72) -> SCNGeometry {
        let segments = lodSegments(segments, minimum: 16)
        let key = "lat\(segments)|" + profile.map { "\($0.0),\($0.1)" }.joined(separator: ";")
        return get(key) {
            let n = profile.count
            // 截面法线（相邻段平均）
            var profNormals: [(Double, Double)] = []
            for i in 0..<n {
                var nx = 0.0, ny = 0.0
                if i > 0 {
                    let dr = profile[i].0 - profile[i - 1].0
                    let dy = profile[i].1 - profile[i - 1].1
                    let l = max(hypot(dr, dy), 1e-9); nx += dy / l; ny += -dr / l
                }
                if i < n - 1 {
                    let dr = profile[i + 1].0 - profile[i].0
                    let dy = profile[i + 1].1 - profile[i].1
                    let l = max(hypot(dr, dy), 1e-9); nx += dy / l; ny += -dr / l
                }
                let l = max(hypot(nx, ny), 1e-9)
                profNormals.append((nx / l, ny / l))
            }
            var vCoord: [Double] = [0]
            var total = 0.0
            for i in 1..<n {
                total += hypot(profile[i].0 - profile[i - 1].0, profile[i].1 - profile[i - 1].1)
                vCoord.append(total)
            }
            let vScale = total > 1e-9 ? 1.0 / total : 1
            var vertices: [SCNVector3] = []
            var normals: [SCNVector3] = []
            var uvs: [CGPoint] = []
            vertices.reserveCapacity((segments + 1) * n)
            for s in 0...segments {
                let a = Double(s) / Double(segments) * 2 * .pi
                let ca = cos(a), sa = sin(a)
                for i in 0..<n {
                    let (r, y) = profile[i]
                    vertices.append(v3(r * ca, y, r * sa))
                    let (nr, ny) = profNormals[i]
                    normals.append(v3(nr * ca, ny, nr * sa))
                    uvs.append(CGPoint(x: CGFloat(Double(s) / Double(segments) * 4),
                                       y: CGFloat(vCoord[i] * vScale * 2)))
                }
            }
            var indices: [UInt32] = []
            indices.reserveCapacity(segments * (n - 1) * 6)
            for s in 0..<segments {
                for i in 0..<(n - 1) {
                    let a = UInt32(s * n + i), b = UInt32((s + 1) * n + i)
                    let c = UInt32(s * n + i + 1), d = UInt32((s + 1) * n + i + 1)
                    indices.append(contentsOf: [a, c, b, b, c, d])
                }
            }
            let geo = SCNGeometry(
                sources: [SCNGeometrySource(vertices: vertices),
                          SCNGeometrySource(normals: normals),
                          SCNGeometrySource(textureCoordinates: uvs)],
                elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
            return geo
        }
    }

    /// 沿折线路径扫掠圆管（平行移动标架，Catmull-Rom 平滑可选）
    static func tube(points: [Vec3], radius: Double, radial: Int = 36,
                     smooth: Bool = true) -> SCNGeometry {
        let radial = lodSegments(radial, minimum: 10)
        let key = "tub\(radius)-\(radial)-\(smooth)|" +
            points.map { "\($0.x),\($0.y),\($0.z)" }.joined(separator: ";")
        return get(key) {
            let path = smooth && points.count > 2 ? catmullRom(points, perSegment: 10) : points
            let m = path.count
            var tangents: [Vec3] = []
            for i in 0..<m {
                let a = path[max(i - 1, 0)], b = path[min(i + 1, m - 1)]
                tangents.append((b - a).normalized)
            }
            var normal = abs(tangents[0].y) > 0.9 ? Vec3(x: 1, y: 0, z: 0) : Vec3(x: 0, y: 1, z: 0)
            normal = (normal - tangents[0] * normal.dot(tangents[0])).normalized
            var vertices: [SCNVector3] = []
            var normals: [SCNVector3] = []
            var uvs: [CGPoint] = []
            for i in 0..<m {
                let t = tangents[i]
                normal = (normal - t * normal.dot(t)).normalized
                let binormal = t.cross(normal).normalized
                for s in 0...radial {
                    let a = Double(s) / Double(radial) * 2 * .pi
                    let dir = normal * cos(a) + binormal * sin(a)
                    vertices.append(v3(path[i] + dir * radius))
                    normals.append(v3(dir))
                    uvs.append(CGPoint(x: CGFloat(Double(s) / Double(radial) * 2),
                                       y: CGFloat(Double(i) / Double(max(m - 1, 1)) * 3)))
                }
            }
            var indices: [UInt32] = []
            let ring = radial + 1
            for i in 0..<(m - 1) {
                for s in 0..<radial {
                    let a = UInt32(i * ring + s), b = UInt32(i * ring + s + 1)
                    let c = UInt32((i + 1) * ring + s), d = UInt32((i + 1) * ring + s + 1)
                    indices.append(contentsOf: [a, c, b, b, c, d])
                }
            }
            return SCNGeometry(
                sources: [SCNGeometrySource(vertices: vertices),
                          SCNGeometrySource(normals: normals),
                          SCNGeometrySource(textureCoordinates: uvs)],
                elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
        }
    }

    static func catmullRom(_ pts: [Vec3], perSegment: Int) -> [Vec3] {
        guard pts.count > 2 else { return pts }
        var out: [Vec3] = []
        for i in 0..<(pts.count - 1) {
            let p0 = pts[max(i - 1, 0)], p1 = pts[i], p2 = pts[i + 1]
            let p3 = pts[min(i + 2, pts.count - 1)]
            for j in 0..<perSegment {
                let t = Double(j) / Double(perSegment)
                let t2 = t * t, t3 = t2 * t
                func f(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
                    0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t2
                           + (-a + 3 * b - 3 * c + d) * t3)
                }
                out.append(Vec3(x: f(p0.x, p1.x, p2.x, p3.x),
                                y: f(p0.y, p1.y, p2.y, p3.y),
                                z: f(p0.z, p1.z, p2.z, p3.z)))
            }
        }
        out.append(pts[pts.count - 1])
        return out
    }
}

// MARK: - 节点构建小工具

enum NodeKit {
    static func node(_ geo: SCNGeometry, _ mat: SCNMaterial, at pos: Vec3,
                     name: String? = nil, castShadow: Bool = true) -> SCNNode {
        let n = SCNNode(geometry: GeoCache.withMaterial(geo, mat))
        n.position = v3(pos)
        n.name = name
        n.castsShadow = castShadow
        return n
    }
    /// 两点间圆柱（单位圆柱缩放 + 四元数定向）
    static func cylinderBetween(_ a: Vec3, _ b: Vec3, radius: Double,
                                mat: SCNMaterial, radial: Int = 48) -> SCNNode {
        let dir = b - a
        let len = max(dir.length, 1e-6)
        let n = node(GeoCache.cylinder(radius: 1, height: 1, radial: radial), mat,
                     at: (a + b) * 0.5)
        n.scale = v3(radius, len, radius)
        n.orientation = quaternion(from: Vec3(x: 0, y: 1, z: 0), to: dir.normalized)
        return n
    }
    static func quaternion(from: Vec3, to: Vec3) -> SCNQuaternion {
        let d = min(max(from.dot(to), -1), 1)
        if d > 0.99999 { return SCNQuaternion(0, 0, 0, 1) }
        if d < -0.99999 {
            let axis = abs(from.x) < 0.9 ? Vec3(x: 1, y: 0, z: 0) : Vec3(x: 0, y: 0, z: 1)
            let a = from.cross(axis).normalized
            return SCNQuaternion(Float(a.x), Float(a.y), Float(a.z), 0)
        }
        let axis = from.cross(to).normalized
        let half = acos(d) / 2
        let s = sin(half)
        return SCNQuaternion(Float(axis.x * s), Float(axis.y * s), Float(axis.z * s),
                             Float(cos(half)))
    }
    /// 刻度环（长刻度更粗更亮）
    static func graduationRing(radius: Double, y: Double, major: Bool,
                               mat: SCNMaterial) -> SCNNode {
        let ring = node(GeoCache.torus(ring: radius, pipe: major ? 0.011 : 0.007,
                                       ringSeg: 72, pipeSeg: 8),
                        mat, at: Vec3(x: 0, y: y, z: 0), castShadow: false)
        ring.eulerAngles = v3(.pi / 2, 0, 0)
        return ring
    }
}

// MARK: - 文字贴图 / 标签牌

enum LabelKit {
    private static var cache: [String: (UIImage, Double)] = [:]
    static func clearCache() { cache.removeAll() }

    /// 渲染圆角标签牌贴图，返回 (图片, 宽高比)
    static func plate(_ text: String, active: Bool) -> (UIImage, Double) {
        let key = "plate|\(text)|\(active)"
        if let hit = cache[key] { return hit }
        let font = UIFont.systemFont(ofSize: 34, weight: .bold)
        let attrs: [NSAttributedString.Key: Any] = [.font: font]
        let textSize = (text as NSString).size(withAttributes: attrs)
        let w = ceil(textSize.width) + 44, h: CGFloat = 62
        let img = render(CGSize(width: w, height: h)) { _ in
            let rect = CGRect(x: 2, y: 2, width: w - 4, height: h - 4)
            let path = UIBezierPath(roundedRect: rect, cornerRadius: 18)
            uiColor(active ? 0x3A2A08 : 0x04222A, alpha: 0.86).setFill()
            path.fill()
            (active ? uiColor(Chem3D.amberHex) : uiColor(Chem3D.mintHex, alpha: 0.75)).setStroke()
            path.lineWidth = active ? 3.4 : 2.2
            path.stroke()
            let drawAttrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: active ? uiColor(0xFFE1A8) : UIColor.white,
            ]
            let ts = (text as NSString).size(withAttributes: drawAttrs)
            (text as NSString).draw(at: CGPoint(x: (w - ts.width) / 2, y: (h - ts.height) / 2),
                                    withAttributes: drawAttrs)
        }
        let result = (img, Double(w / h))
        if cache.count > 256 { cache.removeAll() }
        cache[key] = result
        return result
    }

    /// 通用贴图渲染（缓存）
    static func texture(_ key: String, size: CGSize,
                        draw: @escaping (CGContext, CGSize) -> Void) -> UIImage {
        if let hit = cache[key] { return hit.0 }
        let img = render(size, draw: draw)
        cache[key] = (img, Double(size.width / size.height))
        return img
    }
    static func render(_ size: CGSize,
                       draw: @escaping (CGContext) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            draw(ctx.cgContext)
        }
    }
    static func render(_ size: CGSize,
                       draw: @escaping (CGContext, CGSize) -> Void) -> UIImage {
        render(size) { draw($0, size) }
    }

    /// 朝向相机的标签牌节点（billboard）
    static func plateNode(_ text: String, active: Bool, height: Double = 0.30) -> SCNNode {
        let (img, aspect) = plate(text, active: active)
        let w = min(height * aspect, 2.1)
        let h = w / aspect
        let mat = SCNMaterial()
        mat.lightingModel = .constant
        mat.diffuse.contents = img
        mat.transparency = 0.96
        mat.blendMode = .alpha
        mat.isDoubleSided = true
        mat.writesToDepthBuffer = false
        let n = NodeKit.node(GeoCache.plane(w, h), mat, at: Vec3(x: 0, y: 0, z: 0),
                             castShadow: false)
        n.constraints = [SCNBillboardConstraint()]
        n.renderingOrder = 40
        return n
    }
    static func plateMaterial(_ text: String, active: Bool) -> SCNMaterial {
        let (img, _) = plate(text, active: active)
        let mat = SCNMaterial()
        mat.lightingModel = .constant
        mat.diffuse.contents = img
        mat.transparency = 0.96
        mat.blendMode = .alpha
        mat.isDoubleSided = true
        mat.writesToDepthBuffer = false
        return mat
    }
}

// MARK: - 粒子系统工厂

enum ParticleKit {
    private static var dotImage: UIImage?
    private static var bubbleImage: UIImage?
    private static var sparkImage: UIImage?
    private static var crystalImage: UIImage?

    static func softDot() -> UIImage {
        if let i = dotImage { return i }
        let img = LabelKit.render(CGSize(width: 64, height: 64)) { ctx, size in
            let colors = [UIColor.white.cgColor,
                          UIColor.white.withAlphaComponent(0).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: colors, locations: [0, 1]) {
                ctx.drawRadialGradient(grad, startCenter: CGPoint(x: 32, y: 32),
                                       startRadius: 0,
                                       endCenter: CGPoint(x: 32, y: 32), endRadius: 32,
                                       options: [])
            }
            _ = size
        }
        dotImage = img
        return img
    }
    static func bubble() -> UIImage {
        if let i = bubbleImage { return i }
        let img = LabelKit.render(CGSize(width: 64, height: 64)) { ctx, _ in
            ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.95).cgColor)
            ctx.setLineWidth(4)
            ctx.strokeEllipse(in: CGRect(x: 6, y: 6, width: 52, height: 52))
            ctx.setFillColor(UIColor.white.withAlphaComponent(0.9).cgColor)
            ctx.fillEllipse(in: CGRect(x: 16, y: 13, width: 13, height: 9))
            ctx.setFillColor(UIColor.white.withAlphaComponent(0.16).cgColor)
            ctx.fillEllipse(in: CGRect(x: 8, y: 8, width: 48, height: 48))
        }
        bubbleImage = img
        return img
    }
    static func spark() -> UIImage {
        if let i = sparkImage { return i }
        let img = LabelKit.render(CGSize(width: 64, height: 64)) { ctx, _ in
            ctx.setStrokeColor(UIColor.white.cgColor)
            ctx.setLineCap(.round)
            for (w, a) in [(7.0, 0.35), (3.0, 1.0)] as [(CGFloat, CGFloat)] {
                ctx.setLineWidth(w)
                ctx.setStrokeColor(UIColor.white.withAlphaComponent(a).cgColor)
                ctx.move(to: CGPoint(x: 32, y: 4)); ctx.addLine(to: CGPoint(x: 32, y: 60))
                ctx.move(to: CGPoint(x: 4, y: 32)); ctx.addLine(to: CGPoint(x: 60, y: 32))
                ctx.strokePath()
            }
        }
        sparkImage = img
        return img
    }
    static func crystal() -> UIImage {
        if let i = crystalImage { return i }
        let img = LabelKit.render(CGSize(width: 64, height: 64)) { ctx, _ in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 32, y: 4)); p.addLine(to: CGPoint(x: 54, y: 32))
            p.addLine(to: CGPoint(x: 32, y: 60)); p.addLine(to: CGPoint(x: 10, y: 32))
            p.closeSubpath()
            ctx.addPath(p)
            ctx.setFillColor(UIColor.white.withAlphaComponent(0.92).cgColor)
            ctx.fillPath()
            ctx.move(to: CGPoint(x: 32, y: 4)); ctx.addLine(to: CGPoint(x: 32, y: 60))
            ctx.move(to: CGPoint(x: 10, y: 32)); ctx.addLine(to: CGPoint(x: 54, y: 32))
            ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.65).cgColor)
            ctx.setLineWidth(2.4)
            ctx.strokePath()
        }
        crystalImage = img
        return img
    }

    struct Spec {
        var birthRate: CGFloat = 40
        var lifeSpan: CGFloat = 1.6
        var velocity: CGFloat = 0.7
        var velocityVariation: CGFloat = 0.25
        var direction: SCNVector3 = SCNVector3(0, 1, 0)
        var spreading: CGFloat = 18
        var acceleration: SCNVector3 = SCNVector3(0, 0, 0)
        var damping: CGFloat = 0.1
        var size: CGFloat = 0.09
        var sizeVariation: CGFloat = 0.04
        var color: UIColor = .white
        var colorVariation: SCNVector4 = SCNVector4(0, 0, 0, 0.25)
        var image: UIImage? = nil
        var blend: SCNParticleBlendMode = .alpha
        var emitterRadius: Double = 0.3
        var angularVelocity: CGFloat = 0
    }

    static func system(_ spec: Spec) -> SCNParticleSystem {
        let ps = SCNParticleSystem()
        ps.birthRate = spec.birthRate * CGFloat(RenderSettings.shared.particleScale)
        ps.particleLifeSpan = spec.lifeSpan
        ps.particleLifeSpanVariation = spec.lifeSpan * 0.45
        ps.particleVelocity = spec.velocity
        ps.particleVelocityVariation = spec.velocityVariation
        ps.emittingDirection = spec.direction
        ps.spreadingAngle = spec.spreading
        ps.acceleration = spec.acceleration
        ps.dampingFactor = spec.damping
        ps.particleSize = spec.size
        ps.particleSizeVariation = spec.sizeVariation
        ps.particleColor = spec.color
        ps.particleColorVariation = spec.colorVariation
        ps.particleImage = spec.image ?? softDot()
        ps.blendMode = spec.blend
        ps.isAffectedByGravity = false
        ps.isLightingEnabled = false
        ps.particleAngularVelocity = spec.angularVelocity
        ps.particleAngleVariation = 180
        if spec.emitterRadius > 0.001 {
            ps.emitterShape = GeoCache.sphere(radius: spec.emitterRadius, segments: 16)
            ps.birthLocation = .volume
        }
        ps.warmupDuration = TimeInterval(spec.lifeSpan)
        return ps
    }

    /// 酒精灯火焰：外焰粒子 + 内焰粒子（颜色可被焰色试验覆盖）
    static func flame(scale: Double, tintHex: UInt32? = nil)
        -> (outer: SCNParticleSystem, inner: SCNParticleSystem) {
        var outer = Spec()
        outer.birthRate = 150
        outer.lifeSpan = 0.62
        outer.velocity = CGFloat(1.55 * scale)
        outer.velocityVariation = 0.35
        outer.spreading = 13
        outer.acceleration = SCNVector3(0, Float(0.7 * scale), 0)
        outer.size = CGFloat(0.30 * scale)
        outer.sizeVariation = CGFloat(0.11 * scale)
        outer.color = tintHex.map { uiColor($0, alpha: 0.82) } ?? uiColor(0xF97316, alpha: 0.80)
        outer.colorVariation = SCNVector4(0.06, 0.10, 0.02, 0.3)
        outer.blend = .additive
        outer.emitterRadius = 0.10 * scale
        var inner = Spec()
        inner.birthRate = 110
        inner.lifeSpan = 0.42
        inner.velocity = CGFloat(1.15 * scale)
        inner.velocityVariation = 0.22
        inner.spreading = 9
        inner.acceleration = SCNVector3(0, Float(0.5 * scale), 0)
        inner.size = CGFloat(0.17 * scale)
        inner.sizeVariation = CGFloat(0.06 * scale)
        inner.color = tintHex.map { uiColor($0, alpha: 0.95) } ?? uiColor(0xFDE68A, alpha: 0.92)
        inner.colorVariation = SCNVector4(0.04, 0.06, 0.10, 0.25)
        inner.blend = .additive
        inner.emitterRadius = 0.055 * scale
        return (system(outer), system(inner))
    }
}
