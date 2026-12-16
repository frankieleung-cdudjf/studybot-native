import SwiftUI
import SceneKit
import UIKit

// MARK: - 原子展厅真 3D 舞台（电子层 / 电子云 / 轨道形状）
//
// 2026-12-16 重做：上一版 SwiftUI Canvas 自绘小球堆被真机批评为
// 「上世纪 PPT 像素小球围成原子核」，本文件整体弃 Canvas，改
// SceneKit 真 3D 光泽质感（借参考视频的蓝色科技展厅标准，内容与
// 素材全部原创）：
//  · 原子核：质子/中子高光泽 PBR 球（清漆 clearCoat + 菲涅尔边缘
//    辉光着色器）紧密堆积，核内点光源 + 体积辉光壳 + 辉光精灵
//    形成内发光与景深层次；球数按画质档封顶抽样，标签明说
//    「抽样绘制 X/Y」，中子数由相对原子质量估算，标「约」。
//  · 电子层：管状几何发光轨道环（torus 双层：芯环强自发光触发
//    Bloom + 外层 additive 辉光环），电子为发光球带渐隐拖尾弧
//    （顶点色 alpha 渐变管），内层快、外层慢平滑绕行。
//  · 电子云：概率密度体积感——合并几何粒子云（八面体微粒单
//    draw call，additive 混合，点密 = 概率大）+ 每层菲涅尔半透
//    明壳层；按各层电子数分配点数，径向集中于该层特征半径。
//  · 轨道形状：参数化等值面式半透明光泽体积（s 球 / p 哑铃 /
//    d 四叶草，双色表波函数相位正负、明说非电荷）+ 内层体积
//    + 内部粒子流光（三组相位脉动）+ 坐标轴/节面/相位标签引线。
//  · 展厅：SCNFloor 真平面反射地面（按画质档开关/强度）、展台
//    光圈圆盘、背景光带与星尘、雾效、PBR + IBL + 单阴影图。
//    顶部光束是 additive 渐变贴图面片（非实体锥体）：2026-12-16
//    真机实测实体 SCNCone 双面+盖面叠加成不透明发光圆锥遮住主体
//    底部，已弃。相机为自研轨道手势（水平 360° 无钳制、俯仰
//    ±80°、惯性、捏合钳制、双击/按钮复位），弃 allowsCameraControl
//    orbitTurntable（俯仰受限、缩放无界、与页面滚动抢手势）。
//  · 性能：60fps 硬封顶（RenderSettings.effectiveFPS 再钳），
//    粒子/核球/反射/阴影/HDR 按画质档与发热自动降档，降档在
//    界面明说（AtomStageQuality.summary）；离屏停渲染，页面
//    销毁释放场景。外观三档不受影响：深蓝只是展厅卡片本身。

// MARK: 画质档位（粒子数 / 核球封顶 / 反射强度，降档明说）

struct AtomStageQuality {
    var tierName: String
    var cloudParticles: Int
    var orbitalParticles: Int
    var nucleonCap: Int
    var floorReflectivity: CGFloat
    var fps: Int
    var downgradeNotes: [String]

    static func current() -> AtomStageQuality {
        let rs = RenderSettings.shared
        let base: (cloud: Int, orbital: Int, nucleons: Int,
                   reflect: CGFloat, particleScale: Double)
        switch rs.quality {
        case .fine:     base = (4200, 2600, 168, 0.38, 1.0)
        case .balanced: base = (3000, 1900, 128, 0.30, 0.8)
        case .smooth:   base = (2000, 1300, 96, 0.18, 0.55)
        case .lowPower: base = (1100, 750, 64, 0.0, 0.35)
        }
        // particleScale 已含低功耗/发热削减：低于本档基准即再降档
        let factor = min(max(rs.particleScale / base.particleScale, 0.3), 1.0)
        var notes: [String] = []
        if factor < 0.99 {
            notes.append("设备发热或低功耗，粒子已削减至 \(Int((factor * 100).rounded()))%")
        }
        if base.reflect == 0 {
            notes.append("低功耗档关闭地面反射")
        }
        if !rs.effectiveShadows {
            notes.append("阴影已关闭（低功耗/发热/设置）")
        }
        if !rs.hdrEnabled {
            notes.append("HDR/Bloom 已关闭（低功耗/发热），辉光减弱")
        }
        if rs.effectiveFPS < 60 {
            notes.append("帧率封顶 \(rs.effectiveFPS)fps（防发热）")
        }
        return AtomStageQuality(
            tierName: rs.quality.rawValue,
            cloudParticles: Int(Double(base.cloud) * factor),
            orbitalParticles: Int(Double(base.orbital) * factor),
            nucleonCap: base.nucleons,
            floorReflectivity: base.reflect,
            fps: min(rs.effectiveFPS, 60),
            downgradeNotes: notes)
    }

    /// 舞台下方明说行：本档实际绘制量 + 抽样 + 降档原因。
    static func summary(mode: AtomHallMode, z: Int, mass: Double) -> String {
        let q = current()
        let protons = z
        let neutrons = max(0, Int(mass.rounded()) - z)
        let total = max(protons + neutrons, 1)
        let drawn = min(total, q.nucleonCap)
        var parts = ["画质「\(q.tierName)」· \(q.fps)fps 封顶"]
        switch mode {
        case .shell:
            parts.append("轨道环 \(AtomConfig.shells(z: z).count) 层 · 电子 \(z) 个全绘制")
        case .cloud:
            parts.append("概率粒子 \(q.cloudParticles) 点（点密 = 概率大）")
        case .orbital:
            parts.append("轨道内粒子 \(q.orbitalParticles) 点 · 等值面双层体积")
        case .trend, .skyline:
            break
        }
        if drawn < total {
            parts.append("原子核抽样绘制 \(drawn)/\(total) 球（质子 \(protons)·中子约 \(neutrons) 按比例）")
        } else {
            parts.append("原子核 \(total) 球全绘制（质子 \(protons)·中子约 \(neutrons)）")
        }
        if q.floorReflectivity > 0 {
            parts.append("地面反射开")
        }
        parts.append(contentsOf: q.downgradeNotes)
        return parts.joined(separator: " · ")
    }

    var signature: String {
        "\(tierName)-\(cloudParticles)-\(orbitalParticles)-\(nucleonCap)"
            + "-\(floorReflectivity)-\(fps)"
    }
}

// MARK: 配色（电子层逐层色，与旧版同色系延续识别）

enum AtomStagePalette {
    static let shellHex: [UInt32] = [
        0x73D9FF, 0x66F2BF, 0xA6E666, 0xFFD959,
        0xFFA659, 0xFF8099, 0xD999FF,
    ]
    static let protonHex: UInt32 = 0xE8402F
    static let neutronHex: UInt32 = 0x3E7BFA
    static let phasePositiveHex: UInt32 = 0x38BDF8   // 相位 +（天蓝）
    static let phaseNegativeHex: UInt32 = 0xFB7185   // 相位 −（玫红）
    static let hallCyanHex: UInt32 = 0x22D3EE
}

// MARK: 材质工厂（PBR 光泽 / 菲涅尔辉光 / additive 体积）

enum AtomStageMaterials {
    private static func fresnelShader(rimHex: UInt32, rimStrength: Double,
                                      alphaCenter: Double? = nil,
                                      alphaEdge: Double? = nil,
                                      stripStrength: Double = 0.35) -> String {
        let r = Double((rimHex >> 16) & 0xFF) / 255
        let g = Double((rimHex >> 8) & 0xFF) / 255
        let b = Double(rimHex & 0xFF) / 255
        var body = """
        #pragma body
        vec3 atomN = normalize(_surface.normal);
        vec3 atomV = normalize(_surface.view);
        float atomNdv = clamp(dot(atomN, atomV), 0.0, 1.0);
        float atomFres = pow(1.0 - atomNdv, 3.0);
        float atomFresSoft = pow(1.0 - atomNdv, 1.6);
        vec3 atomRefl = reflect(-atomV, atomN);
        float atomStrip = pow(clamp(dot(atomRefl,
            normalize(vec3(-0.45, 0.60, 0.66))), 0.0, 1.0), 36.0);
        _surface.emission.rgb += vec3(\(f(r)), \(f(g)), \(f(b)))
            * atomFres * \(f(rimStrength))
            + vec3(0.90, 0.97, 1.0) * atomStrip * \(f(stripStrength));
        """
        if let center = alphaCenter, let edge = alphaEdge {
            body += """

            _surface.diffuse.a = clamp(_surface.diffuse.a
                * mix(\(f(center)), \(f(edge)), atomFresSoft), 0.0, 1.0);
            """
        }
        return body
    }

    private static func f(_ v: Double) -> String {
        String(format: "%.4f", v)
    }

    /// 核子光泽球：清漆 + 低粗糙 + 自发光 + 菲涅尔边缘辉光。
    /// 不透明写深度，球间真实遮挡形成景深层次。
    static func nucleon(hex: UInt32, emissionHex: UInt32) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = uiColor(hex)
        m.roughness.contents = 0.16
        m.metalness.contents = 0.05
        m.clearCoat.contents = 1.0
        m.clearCoatRoughness.contents = 0.08
        m.emission.contents = uiColor(emissionHex)
        m.emission.intensity = 0.34
        m.fresnelExponent = 1.6
        Chem3D.applyOpaquePolicy(m)
        if RenderSettings.shared.shaderEffectsEnabled {
            m.shaderModifiers = [.surface: fresnelShader(
                rimHex: emissionHex, rimStrength: 0.85)]
        }
        return m
    }

    /// 发光芯（电子 / 轨道环芯 / 展台光圈）：强自发光越过 Bloom
    /// 阈值起辉，PBR 本体保留高光形状。
    static func glowCore(hex: UInt32, intensity: CGFloat) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = uiColor(hex)
        m.roughness.contents = 0.22
        m.metalness.contents = 0.10
        m.clearCoat.contents = 0.8
        m.clearCoatRoughness.contents = 0.12
        m.emission.contents = uiColor(hex)
        m.emission.intensity = intensity
        Chem3D.applyOpaquePolicy(m)
        return m
    }

    /// additive 辉光层（环外辉光 / 核体积光晕 / 电子云壳层）：
    /// 菲涅尔整形 alpha——中心透、边缘亮，叠出体积感；
    /// 读深度不写深度，被核球等不透明物正确遮挡。
    static func volumeGlow(hex: UInt32, alpha: CGFloat,
                           rimStrength: Double = 0.9,
                           doubleSided: Bool = true) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        // alpha 必须烘进 diffuse：shader 整形 diffuse.a 时 transparency
        // 不参与，若 diffuse 不透明，additive 层会糊成实心（截图关实测）。
        m.diffuse.contents = uiColor(hex, alpha: alpha)
        m.roughness.contents = 0.4
        m.metalness.contents = 0.0
        m.emission.contents = uiColor(hex)
        // 根因修复（2026-12-16 圆锥遮挡）：additive 混合下 emission
        // 不乘 diffuse.a，旧版固定 0.16 + 着色器 rim/strip 全强度，
        // alpha 0.026 的光锥照样糊成不透明发光实体。emission 与
        // 着色器辉光一律按 alpha 缩放，淡层必须真淡。
        m.emission.intensity = min(alpha * 1.1, 0.30)
        m.transparency = 1
        m.blendMode = .add
        m.readsFromDepthBuffer = true
        m.writesToDepthBuffer = false
        m.isDoubleSided = doubleSided
        if !doubleSided { m.cullMode = .back }
        if RenderSettings.shared.shaderEffectsEnabled {
            m.shaderModifiers = [.surface: fresnelShader(
                rimHex: hex,
                rimStrength: rimStrength * Double(alpha) * 3,
                alphaCenter: 0.18, alphaEdge: 1.0,
                stripStrength: min(Double(alpha) * 1.2, 0.30))]
        }
        return m
    }

    /// 顶点色粒子（电子云 / 轨道内流光 / 星尘 / 电子拖尾）：
    /// constant 不受光照，顶点色即颜色与 alpha，additive 叠加辉光。
    static func vertexGlow(alpha: CGFloat = 1,
                           doubleSided: Bool = false) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = UIColor.white
        m.transparency = alpha
        m.blendMode = .add
        m.readsFromDepthBuffer = true
        m.writesToDepthBuffer = false
        m.isDoubleSided = doubleSided
        if !doubleSided { m.cullMode = .back }
        return m
    }

    /// 轨道等值面：半透明光泽体积，双面 + 菲涅尔边缘增亮，
    /// 顶点色表相位（diffuse 白，颜色来自顶点色）。
    static func isosurface(alpha: CGFloat) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = UIColor(white: 1, alpha: alpha)
        m.roughness.contents = 0.12
        m.metalness.contents = 0.0
        m.clearCoat.contents = 1.0
        m.clearCoatRoughness.contents = 0.06
        m.transparency = 1
        m.blendMode = .alpha
        m.readsFromDepthBuffer = true
        m.writesToDepthBuffer = false
        m.isDoubleSided = true
        if RenderSettings.shared.shaderEffectsEnabled {
            m.shaderModifiers = [.surface: """
            #pragma body
            vec3 atomN = normalize(_surface.normal);
            vec3 atomV = normalize(_surface.view);
            float atomNdv = clamp(abs(dot(atomN, atomV)), 0.0, 1.0);
            float atomFres = pow(1.0 - atomNdv, 2.2);
            _surface.emission.rgb += _surface.diffuse.rgb
                * (0.05 + atomFres * 0.38);
            _surface.diffuse.a = clamp(_surface.diffuse.a
                * mix(0.35, 1.0, atomFres), 0.0, 1.0);
            """]
        } else {
            m.emission.contents = UIColor.white
            m.emission.intensity = 0.12
        }
        return m
    }

    /// 节面薄片：极淡半透明，提示概率为零的平面。
    static func nodalPlane() -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = uiColor(0xBAE6FD)
        m.transparency = 0.10
        m.blendMode = .alpha
        m.readsFromDepthBuffer = true
        m.writesToDepthBuffer = false
        m.isDoubleSided = true
        return m
    }

    /// 辉光精灵（核光晕 / 地面光池）：染色径向渐变贴图 additive。
    /// constant 光照只认 diffuse，颜色必须烘进贴图（缓存复用）。
    static func haloSprite(hex: UInt32, alpha: CGFloat) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = LabelKit.texture(
            "atom-halo-\(hex)", size: CGSize(width: 128, height: 128)) { ctx, _ in
            let colors = [uiColor(hex).cgColor,
                          uiColor(hex, alpha: 0).cgColor] as CFArray
            if let grad = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors, locations: [0, 1]) {
                ctx.drawRadialGradient(grad, startCenter: CGPoint(x: 64, y: 64),
                                       startRadius: 0,
                                       endCenter: CGPoint(x: 64, y: 64),
                                       endRadius: 64, options: [])
            }
        }
        m.transparency = alpha
        m.blendMode = .add
        m.readsFromDepthBuffer = true
        m.writesToDepthBuffer = false
        m.isDoubleSided = true
        return m
    }
}

// MARK: 几何构建（合并粒子 / 拖尾弧管 / 参数化等值面）

enum AtomStageGeometry {
    /// 顶点色源（SCNGeometrySource 无 colors: 便捷构造，走 data 构造：
    /// semantic .color，RGBA 四分量 Float）。
    static func colorSource(_ colors: [SCNVector4]) -> SCNGeometrySource {
        var floats: [Float] = []
        floats.reserveCapacity(colors.count * 4)
        for c in colors { floats.append(contentsOf: [c.x, c.y, c.z, c.w]) }
        let data = floats.withUnsafeBufferPointer { Data(buffer: $0) }
        return SCNGeometrySource(
            data: data, semantic: .color, vectorCount: colors.count,
            usesFloatComponents: true, componentsPerVector: 4,
            bytesPerComponent: MemoryLayout<Float>.size,
            dataOffset: 0, dataStride: MemoryLayout<Float>.size * 4)
    }

    /// 合并八面体微粒：每粒 6 顶点 8 面，单几何单 draw call。
    /// points: (位置, 半径, 颜色 RGBA)。additive 下读作辉光尘点，
    /// 透视自动近大远小，景深层次真实。
    static func particleCloud(
        _ points: [(pos: Vec3, radius: Double, color: SCNVector4)]
    ) -> SCNGeometry {
        var vertices: [SCNVector3] = []
        var normals: [SCNVector3] = []
        var colors: [SCNVector4] = []
        var indices: [UInt32] = []
        vertices.reserveCapacity(points.count * 6)
        normals.reserveCapacity(points.count * 6)
        colors.reserveCapacity(points.count * 6)
        indices.reserveCapacity(points.count * 24)
        let dirs: [Vec3] = [Vec3(x: 1, y: 0, z: 0), Vec3(x: -1, y: 0, z: 0),
                            Vec3(x: 0, y: 1, z: 0), Vec3(x: 0, y: -1, z: 0),
                            Vec3(x: 0, y: 0, z: 1), Vec3(x: 0, y: 0, z: -1)]
        let faces: [[UInt32]] = [[2, 4, 0], [2, 0, 5], [2, 5, 1], [2, 1, 4],
                                 [3, 0, 4], [3, 5, 0], [3, 1, 5], [3, 4, 1]]
        for (index, point) in points.enumerated() {
            let base = UInt32(index * 6)
            for dir in dirs {
                vertices.append(v3(point.pos + dir * point.radius))
                normals.append(v3(dir))
                colors.append(point.color)
            }
            for face in faces {
                indices.append(contentsOf: face.map { base + $0 })
            }
        }
        return SCNGeometry(
            sources: [SCNGeometrySource(vertices: vertices),
                      SCNGeometrySource(normals: normals),
                      colorSource(colors)],
            elements: [SCNGeometryElement(indices: indices,
                                          primitiveType: .triangles)])
    }

    /// 电子拖尾弧管：环平面（XY）内自角度 0 向后扫 arc 弧度，
    /// 管径与顶点 alpha 同步渐细渐隐（additive 读作流光尾迹）。
    static func trailArc(radius: Double, arc: Double,
                         tubeRadius: Double, hex: UInt32) -> SCNGeometry {
        let segments = 26
        let radial = 8
        let r = Float((hex >> 16) & 0xFF) / 255
        let g = Float((hex >> 8) & 0xFF) / 255
        let b = Float(hex & 0xFF) / 255
        var vertices: [SCNVector3] = []
        var normals: [SCNVector3] = []
        var colors: [SCNVector4] = []
        var indices: [UInt32] = []
        for i in 0...segments {
            let t = Double(i) / Double(segments)   // 0 头 → 1 尾
            let a = -arc * t
            let center = Vec3(x: radius * cos(a), y: radius * sin(a), z: 0)
            let radialDir = Vec3(x: cos(a), y: sin(a), z: 0)
            let tube = tubeRadius * (1 - t * 0.82)
            let alpha = Float(pow(1 - t, 1.7)) * 0.85
            for s in 0...radial {
                let phi = Double(s) / Double(radial) * 2 * .pi
                let dir = radialDir * cos(phi) + Vec3(x: 0, y: 0, z: 1) * sin(phi)
                vertices.append(v3(center + dir * tube))
                normals.append(v3(dir))
                colors.append(SCNVector4(r, g, b, alpha))
            }
        }
        let ring = radial + 1
        for i in 0..<segments {
            for s in 0..<radial {
                let a = UInt32(i * ring + s), b2 = UInt32(i * ring + s + 1)
                let c = UInt32((i + 1) * ring + s)
                let d = UInt32((i + 1) * ring + s + 1)
                indices.append(contentsOf: [a, c, b2, b2, c, d])
            }
        }
        return SCNGeometry(
            sources: [SCNGeometrySource(vertices: vertices),
                      SCNGeometrySource(normals: normals),
                      colorSource(colors)],
            elements: [SCNGeometryElement(indices: indices,
                                          primitiveType: .triangles)])
    }

    /// 参数化等值面：position(u,v) 给点，color(u,v) 给相位色，
    /// 法线数值微分。u∈[0,1] 纬向、v∈[0,1] 经向（经向首尾相接）。
    static func parametricSurface(
        nu: Int, nv: Int,
        position: (Double, Double) -> Vec3,
        color: (Double, Double) -> SCNVector4
    ) -> SCNGeometry {
        var vertices: [SCNVector3] = []
        var normals: [SCNVector3] = []
        var colors: [SCNVector4] = []
        var indices: [UInt32] = []
        vertices.reserveCapacity((nu + 1) * (nv + 1))
        let eps = 0.004
        for i in 0...nu {
            let u = Double(i) / Double(nu)
            for j in 0...nv {
                let v = Double(j) / Double(nv)
                let p = position(u, v)
                let pu = position(min(u + eps, 1), v)
                    - position(max(u - eps, 0), v)
                let pv = position(u, v + eps) - position(u, v - eps)
                var n = pu.cross(pv)
                if n.length < 1e-9 { n = p }
                vertices.append(v3(p))
                normals.append(v3(n.normalized))
                colors.append(color(u, v))
            }
        }
        let ring = nv + 1
        for i in 0..<nu {
            for j in 0..<nv {
                let a = UInt32(i * ring + j), b = UInt32(i * ring + j + 1)
                let c = UInt32((i + 1) * ring + j)
                let d = UInt32((i + 1) * ring + j + 1)
                indices.append(contentsOf: [a, c, b, b, c, d])
            }
        }
        return SCNGeometry(
            sources: [SCNGeometrySource(vertices: vertices),
                      SCNGeometrySource(normals: normals),
                      colorSource(colors)],
            elements: [SCNGeometryElement(indices: indices,
                                          primitiveType: .triangles)])
    }
}

// MARK: - 舞台控制器（场景搭建 + 逐帧动画 + 交互状态）

final class AtomStageController: NSObject, SCNSceneRendererDelegate,
                                 UIGestureRecognizerDelegate {
    let stage: Chem3D.Stage
    private var world: SCNNode { stage.world }
    private var cameraNode: SCNNode { stage.cameraNode }

    // 当前搭建参数（变化才重建，避免 SwiftUI 刷新反复建场景）
    private var builtKey = ""
    private var showLabels = true
    private var paused = false
    private var appliedResetToken: Int?
    private var lastAspect = 0.0

    // 动画状态（renderer 线程读写，rebuild 时 rebuilding 拦截）
    private var rebuilding = false
    private var lastTime: Double = 0
    private var animTime: Double = 0
    private var electrons: [(node: SCNNode, trail: SCNNode, radius: Double,
                             speed: Double, phase: Double)] = []
    private var nucleusGroup: SCNNode?
    private var nucleusHalo: SCNNode?
    private var nucleusLight: SCNLight?
    private let nucleusBaseLight: CGFloat = 9
    private var floorGeometry: SCNFloor?
    private var lightShaft: SCNNode?
    private var hallFadeNodes: [SCNNode] = []  // 俯仰转到水平面以下时淡出地面/展台，不遮主体
    private var cloudGroup: SCNNode?
    private var orbitalGroup: SCNNode?
    private var pulseMaterials: [(mat: SCNMaterial, base: CGFloat,
                                  phase: Double, depth: CGFloat)] = []
    private var labelNodes: [SCNNode] = []
    private var atomGroup: SCNNode?

    private static let atomCenterY = 0.45
    private static let floorY = -2.45
    private static let homeYaw = 0.50
    private static let homePitch = 0.30
    private static let focus = Vec3(x: 0, y: 0.30, z: 0)
    // 自研轨道相机：水平 360° 无钳制，俯仰 ±80°（1.40rad，距极点
    // 10° 余量，look(at:) 不翻转/不万向锁），距离钳制防钻进主体
    // 或飞出画面；homeDistance 按宽高比自适应保证旋转全程不裁切。
    private static let pitchRange = (-1.40, 1.40)
    private static let distanceRange = (4.2, 15.0)
    private var yaw = homeYaw
    private var pitch = homePitch
    private var distance = 9.4
    private var homeDistance = 9.4
    private var yawVelocity: Double = 0
    private var pitchVelocity: Double = 0
    private var isDragging = false
    private var lastPanTranslation: CGPoint = .zero
    private var lastPinchScale: CGFloat = 1
    private weak var scnView: SCNView?
    private var panRecognizer: UIPanGestureRecognizer?
    private var scrollLinked = false
    private var hasLaidOut = false

    override init() {
        // 蓝色科技展厅光照预设（原创调光：冷蓝主光 + 青色轮廓 +
        // 强 Bloom 只让自发光起辉 + 雾效拉纵深，阴影图封顶 1024）
        let preset = ChemLightingPreset(
            keyIntensity: 1150, keyHex: 0xEAF4FF,
            keyPosition: Vec3(x: 6, y: 9, z: 6),
            fillIntensity: 260, fillHex: 0x7FB8FF,
            fillPosition: Vec3(x: -7, y: 3.5, z: 4.5),
            rimIntensity: 900, rimHex: 0x35D6FF,
            rimPosition: Vec3(x: -2.5, y: 5.5, z: -8),
            accentIntensity: 14, accentHex: 0x66CCFF,
            accentPosition: Vec3(x: 0, y: 0.6, z: 2.4),
            iblIntensity: 0.62, backgroundHex: 0x04101F,
            glowHex: 0x1E90FF, glowAlpha: 0.38, glowCenterY: 0.42,
            fogHex: 0x030B16, fogStart: 12, fogEnd: 30, fogExponent: 1.6,
            exposureOffset: -0.12, bloomIntensity: 0.42,
            bloomThreshold: 0.72, bloomBlurRadius: 10,
            vignetteIntensity: 0.44, vignettePower: 0.62,
            shadowRadius: 7, shadowAlpha: 0.50, shadowOrthoScale: 5.2)
        stage = Chem3D.makeStage(worldOffsetY: 0, preset: preset)
        super.init()
        stage.scene.background.contents = Self.hallBackgroundTexture()
        buildHall()
        applyCamera(animated: false)
    }

    /// 深蓝展厅背景：纵向渐变 + 中央辉光 + 底部暗角（原创绘制）。
    private static func hallBackgroundTexture() -> UIImage {
        LabelKit.texture("atom-hall-bg", size: CGSize(width: 512, height: 512)) { ctx, size in
            let colors = [uiColor(0x0A2A52).cgColor,
                          uiColor(0x04101F).cgColor,
                          uiColor(0x01040A).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: colors,
                                     locations: [0, 0.55, 1]) {
                ctx.drawLinearGradient(grad, start: .zero,
                                       end: CGPoint(x: 0, y: size.height),
                                       options: [])
            }
            let glow = [uiColor(0x1E90FF, alpha: 0.40).cgColor,
                        uiColor(0x1E90FF, alpha: 0).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: glow, locations: [0, 1]) {
                let center = CGPoint(x: size.width * 0.5,
                                     y: size.height * 0.42)
                ctx.drawRadialGradient(grad, startCenter: center,
                                       startRadius: 0, endCenter: center,
                                       endRadius: size.width * 0.62,
                                       options: [])
            }
        }
    }

    // MARK: 展厅布景（反射地面 / 光圈展台 / 背景光带 / 星尘 / 光锥）

    private func buildHall() {
        let quality = AtomStageQuality.current()
        // 真平面反射地面（SCNFloor）：反射率按画质档，低功耗关闭
        let floor = SCNFloor()
        floor.reflectivity = quality.floorReflectivity
        floor.reflectionFalloffStart = 1.0
        floor.reflectionFalloffEnd = 9.0
        floor.reflectionCategoryBitMask = 1
        let floorMat = SCNMaterial()
        floorMat.lightingModel = .physicallyBased
        floorMat.diffuse.contents = uiColor(0x06182E)
        floorMat.roughness.contents = 0.32
        floorMat.metalness.contents = 0.55
        floor.materials = [floorMat]
        floorGeometry = floor
        let floorNode = SCNNode(geometry: floor)
        floorNode.position = v3(0, Self.floorY, 0)
        floorNode.castsShadow = false
        world.addChildNode(floorNode)
        hallFadeNodes.append(floorNode)

        // 展台圆盘：深色金属台面（承接原子阴影）+ 三道发光光圈
        // 台面提亮+略收半径：旧版深色大圆盘在低角度读作黑椭圆盖住
        // 轨道环底部（2026-12-16 真机截图），原子中心亦已抬高留隙
        let podiumMat = Chem3D.clone(Chem3D.colorMaterial(
            0x14335E, roughness: 0.34, metalness: 0.62))
        let podium = NodeKit.node(
            GeoCache.cylinder(radius: 2.75, height: 0.12, radial: 72),
            podiumMat, at: Vec3(x: 0, y: Self.floorY + 0.06, z: 0),
            castShadow: false)
        world.addChildNode(podium)
        hallFadeNodes.append(podium)
        let ringSpecs: [(radius: Double, pipe: Double, intensity: CGFloat)] = [
            (1.10, 0.018, 1.9), (1.90, 0.014, 1.2), (2.70, 0.022, 2.3),
        ]
        for spec in ringSpecs {
            let mat = AtomStageMaterials.glowCore(
                hex: AtomStagePalette.hallCyanHex, intensity: spec.intensity)
            let ring = NodeKit.node(
                GeoCache.torus(ring: spec.radius, pipe: spec.pipe,
                               ringSeg: 96, pipeSeg: 10),
                mat, at: Vec3(x: 0, y: Self.floorY + 0.13, z: 0),
                castShadow: false)
            ring.eulerAngles = v3(.pi / 2, 0, 0)   // torus 躺平为地面光圈
            world.addChildNode(ring)
            hallFadeNodes.append(ring)
            pulseMaterials.append((mat, spec.intensity, spec.radius, 0.18))
        }
        // 地面光池：原子正下方柔和蓝辉光（反射之外的氛围补光）
        let pool = NodeKit.node(
            GeoCache.plane(5.6, 5.6),
            AtomStageMaterials.haloSprite(hex: 0x1E90FF, alpha: 0.15),
            at: Vec3(x: 0, y: Self.floorY + 0.14, z: 0), castShadow: false)
        pool.eulerAngles = v3(-.pi / 2, 0, 0)
        pool.renderingOrder = ChemRenderLayer.phenomenon.rawValue
        world.addChildNode(pool)
        hallFadeNodes.append(pool)

        // 背景光带：弧形竖光柱 + 双层大光环，雾效压出纵深
        let stripMat = AtomStageMaterials.glowCore(
            hex: 0x1D6FD1, intensity: 0.85)
        for i in 0..<9 {
            let a = Double(i - 4) * 0.30
            let height = 3.4 + Double((i * 37) % 5) * 0.55
            let strip = NodeKit.node(
                GeoCache.box(0.10, height, 0.06, chamfer: 0.02),
                stripMat,
                at: Vec3(x: sin(a) * 9.6, y: height / 2 + Self.floorY,
                         z: -cos(a) * 9.6),
                castShadow: false)
            strip.eulerAngles = v3(0, a, 0)
            world.addChildNode(strip)
        }
        for (radius, tilt, alpha) in [(4.7, 0.22, 0.35), (5.8, -0.14, 0.20)] {
            let haloMat = AtomStageMaterials.volumeGlow(
                hex: AtomStagePalette.hallCyanHex,
                alpha: CGFloat(alpha), rimStrength: 0.5,
                doubleSided: false)
            let halo = NodeKit.node(
                GeoCache.torus(ring: radius, pipe: 0.020,
                               ringSeg: 96, pipeSeg: 8),
                haloMat, at: Vec3(x: 0, y: Self.atomCenterY, z: -1.2),
                castShadow: false)
            halo.eulerAngles = v3(.pi / 2 + tilt, 0, tilt * 0.6)
            halo.renderingOrder = ChemRenderLayer.beam.rawValue
            world.addChildNode(halo)
        }

        // 星尘：合并粒子单 draw call，静态不逐帧更新
        var rng = AtomRNG(seed: 20261216)
        var dust: [(pos: Vec3, radius: Double, color: SCNVector4)] = []
        let dustCount = quality.cloudParticles > 1500 ? 260 : 140
        for _ in 0..<dustCount {
            let theta = rng.next() * 2 * .pi
            let y = rng.next() * 7.5 - 2.2
            let radius = 6.5 + rng.next() * 4.5
            let alpha = Float(0.10 + rng.next() * 0.30)
            dust.append((Vec3(x: cos(theta) * radius, y: y,
                              z: sin(theta) * radius - 1.5),
                         0.020 + rng.next() * 0.030,
                         SCNVector4(0.65, 0.85, 1.0, alpha)))
        }
        let dustNode = SCNNode(geometry: AtomStageGeometry.particleCloud(dust))
        dustNode.geometry?.materials = [AtomStageMaterials.vertexGlow()]
        dustNode.castsShadow = false
        dustNode.renderingOrder = ChemRenderLayer.phenomenon.rawValue
        world.addChildNode(dustNode)

        // 展厅光束：additive 渐变贴图面片（梯形光柱、上下左右全
        // 渐隐、绕 Y 轴朝向相机），不是实体几何——旧 SCNCone 双面
        // 侧壁+上下盖面在 additive 下叠成不透明发光圆锥+底部黑椭
        // 圆，盖住原子核与轨道环下半（2026-12-16 真机否决）。
        // 面片只加光不遮挡：读深度不写深度，主体永远在其前可见；
        // 低功耗档隐藏，界面已明说降档。
        do {
            let shaftMat = SCNMaterial()
            shaftMat.lightingModel = .constant
            shaftMat.diffuse.contents = Self.lightShaftTexture()
            shaftMat.transparency = 0.55
            shaftMat.blendMode = .add
            shaftMat.readsFromDepthBuffer = true
            shaftMat.writesToDepthBuffer = false
            shaftMat.isDoubleSided = true
            let shaft = NodeKit.node(
                GeoCache.plane(5.6, 6.4), shaftMat,
                at: Vec3(x: 0, y: 0.85, z: 0), castShadow: false)
            let billboard = SCNBillboardConstraint()
            billboard.freeAxes = .Y   // 只绕竖轴转，光柱永远竖直
            shaft.constraints = [billboard]
            shaft.renderingOrder = ChemRenderLayer.beam.rawValue
            shaft.categoryBitMask = 2   // 不进地面反射
            shaft.isHidden = quality.floorReflectivity == 0
            world.addChildNode(shaft)
            lightShaft = shaft
        }
    }

    // MARK: 相机（自研轨道手势：360° 水平 / ±80° 俯仰 / 惯性）

    /// 顶部光束渐变贴图：梯形光柱（上窄下宽），纵向向下渐隐至
    /// 0（底部不形成任何轮廓），横向两边渐隐；additive 只加光。
    private static func lightShaftTexture() -> UIImage {
        LabelKit.texture("atom-light-shaft",
                         size: CGSize(width: 256, height: 512)) { ctx, size in
            let path = CGMutablePath()
            path.move(to: CGPoint(x: size.width * 0.41, y: 0))
            path.addLine(to: CGPoint(x: size.width * 0.59, y: 0))
            path.addLine(to: CGPoint(x: size.width * 0.98,
                                     y: size.height))
            path.addLine(to: CGPoint(x: size.width * 0.02,
                                     y: size.height))
            path.closeSubpath()
            ctx.addPath(path)
            ctx.clip()
            let vertical = [uiColor(0xBFE9FF, alpha: 0.34).cgColor,
                            uiColor(0x7DD3FC, alpha: 0.10).cgColor,
                            uiColor(0x7DD3FC, alpha: 0).cgColor] as CFArray
            if let grad = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: vertical, locations: [0, 0.55, 1]) {
                ctx.drawLinearGradient(
                    grad, start: .zero,
                    end: CGPoint(x: 0, y: size.height), options: [])
            }
            // 横向 destination-in 渐隐：光柱两边无硬轮廓线
            ctx.setBlendMode(.destinationIn)
            let horizontal = [uiColor(0xFFFFFF, alpha: 0).cgColor,
                              uiColor(0xFFFFFF, alpha: 1).cgColor,
                              uiColor(0xFFFFFF, alpha: 1).cgColor,
                              uiColor(0xFFFFFF, alpha: 0).cgColor] as CFArray
            if let grad = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: horizontal, locations: [0, 0.30, 0.70, 1]) {
                ctx.drawLinearGradient(
                    grad, start: .zero,
                    end: CGPoint(x: size.width, y: 0), options: [])
            }
        }
    }

    private func applyCamera(animated: Bool) {
        let offset = Vec3(
            x: distance * cos(pitch) * sin(yaw),
            y: distance * sin(pitch),
            z: distance * cos(pitch) * cos(yaw))
        // 俯仰转到水平面以下时地面/展台淡出：否则无限地面与台面
        // 会整片遮住主体（旧版俯仰被钳在水平面以上的原因之一）
        let hallOpacity = CGFloat(min(max((pitch + 0.12) / 0.35, 0), 1))
        let apply = { [self] in
            cameraNode.position = v3(Self.focus + offset)
            cameraNode.look(at: v3(Self.focus))
            for node in hallFadeNodes { node.opacity = hallOpacity }
            lightShaft?.opacity = 0.35 + 0.65 * hallOpacity
        }
        if animated {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.55
            SCNTransaction.animationTimingFunction =
                CAMediaTimingFunction(name: .easeInEaseOut)
            apply()
            SCNTransaction.commit()
        } else {
            apply()
        }
    }

    private func resetCamera() {
        yaw = Self.homeYaw
        pitch = Self.homePitch
        distance = homeDistance
        yawVelocity = 0
        pitchVelocity = 0
        applyCamera(animated: true)
    }

    /// 窗口宽高比自适应 FOV + 适配距离：包围球半径 3.15（含标签）
    /// 在当前 FOV/宽高比下完整入画，旋转到任意角度不裁切；用户
    /// 已捏合缩放时不抢距离，只更新复位用的 homeDistance。
    func adaptFOV(aspect: Double) {
        guard aspect > 0.2, abs(aspect - lastAspect) > 0.02 else { return }
        lastAspect = aspect
        let base = tan(40.0 * .pi / 360)
        let fov = 2 * atan(base * sqrt(1.0 / aspect)) * 180 / .pi
        let clampedFOV = min(max(fov, 34), 50)
        cameraNode.camera?.fieldOfView = CGFloat(clampedFOV)
        let vHalf = clampedFOV * .pi / 360
        let hHalf = atan(tan(vHalf) * aspect)
        let fit = 3.15 / sin(min(vHalf, hHalf))
        let oldHome = homeDistance
        homeDistance = min(max(fit, 8.6), 12.5)
        if !hasLaidOut || abs(distance - oldHome) < 0.01 {
            distance = homeDistance
            applyCamera(animated: false)
        }
        hasLaidOut = true
    }

    // MARK: 手势（舞台区优先、左缘 28pt 让系统返回、滚动避让）

    func installGestures(on view: SCNView) {
        scnView = view
        let pan = UIPanGestureRecognizer(
            target: self, action: #selector(handlePan(_:)))
        pan.delegate = self
        pan.maximumNumberOfTouches = 1
        view.addGestureRecognizer(pan)
        panRecognizer = pan
        let pinch = UIPinchGestureRecognizer(
            target: self, action: #selector(handlePinch(_:)))
        pinch.delegate = self
        view.addGestureRecognizer(pinch)
        let doubleTap = UITapGestureRecognizer(
            target: self, action: #selector(handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        doubleTap.delegate = self
        view.addGestureRecognizer(doubleTap)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldReceive touch: UITouch) -> Bool {
        guard let view = scnView else { return true }
        return touch.location(in: view).x >= 28
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
        let kinds = [gestureRecognizer, other]
        return kinds.contains { $0 is UIPinchGestureRecognizer }
            && kinds.contains { $0 is UIPanGestureRecognizer }
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let view = scnView else { return }
        switch gesture.state {
        case .began:
            isDragging = true
            yawVelocity = 0
            pitchVelocity = 0
            lastPanTranslation = .zero
        case .changed:
            let translation = gesture.translation(in: view)
            let dx = Double(translation.x - lastPanTranslation.x)
            let dy = Double(translation.y - lastPanTranslation.y)
            lastPanTranslation = translation
            yaw -= dx * 0.0075            // 水平 360° 无钳制
            pitch = min(max(pitch + dy * 0.0055,
                            Self.pitchRange.0), Self.pitchRange.1)
            let velocity = gesture.velocity(in: view)
            yawVelocity = -Double(velocity.x) * 0.0075
            pitchVelocity = Double(velocity.y) * 0.0055
            applyCamera(animated: false)
        case .ended, .cancelled, .failed:
            isDragging = false
        default:
            break
        }
    }

    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        switch gesture.state {
        case .began:
            lastPinchScale = 1
        case .changed:
            let factor = Double(gesture.scale
                                / max(lastPinchScale, 0.01))
            lastPinchScale = gesture.scale
            distance = min(max(distance / factor,
                               Self.distanceRange.0),
                           Self.distanceRange.1)
            applyCamera(animated: false)
        default:
            break
        }
    }

    @objc private func handleDoubleTap(
        _ gesture: UITapGestureRecognizer) {
        resetCamera()
    }

    /// 页面 ScrollView 滚动等舞台拖动失败后才生效：舞台区拖动
    /// 旋转时页面不跟着滚，舞台外滚动不受影响。
    func linkScrollIfNeeded(view: SCNView) {
        guard !scrollLinked, let pan = panRecognizer else { return }
        var ancestor: UIView? = view.superview
        while let current = ancestor {
            if let scroll = current as? UIScrollView {
                scroll.panGestureRecognizer.require(toFail: pan)
                scrollLinked = true
                return
            }
            ancestor = current.superview
        }
    }

    // MARK: 外部状态应用（SwiftUI updateUIView 调用）

    func apply(z: Int, mass: Double, mode: AtomHallMode,
               shape: AtomOrbitalShape, showLabels: Bool,
               paused: Bool, resetToken: Int) {
        self.paused = paused
        if appliedResetToken != resetToken {
            let first = appliedResetToken == nil
            appliedResetToken = resetToken
            if !first { resetCamera() }
        }
        // 地面反射/光锥随画质档热更新（与界面明说行一致）
        let quality = AtomStageQuality.current()
        floorGeometry?.reflectivity = quality.floorReflectivity
        lightShaft?.isHidden = quality.floorReflectivity == 0
        let key = "\(z)-\(mode.rawValue)-\(shape.rawValue)"
            + "-\(quality.signature)"
        if key != builtKey {
            builtKey = key
            rebuild(z: z, mass: mass, mode: mode, shape: shape)
        }
        if self.showLabels != showLabels {
            self.showLabels = showLabels
            for node in labelNodes { node.isHidden = !showLabels }
        }
    }

    func teardown() {
        if let view = scnView {
            for recognizer in view.gestureRecognizers ?? [] {
                view.removeGestureRecognizer(recognizer)
            }
        }
        scnView = nil
        rebuilding = true
        electrons.removeAll()
        pulseMaterials.removeAll()
        labelNodes.removeAll()
        atomGroup?.removeFromParentNode()
        atomGroup = nil
        nucleusGroup = nil
        cloudGroup = nil
        orbitalGroup = nil
    }

    // MARK: 原子重建（元素 / 模式 / 轨道形状 / 画质变化时）

    private func rebuild(z: Int, mass: Double, mode: AtomHallMode,
                         shape: AtomOrbitalShape) {
        rebuilding = true
        electrons.removeAll()
        labelNodes.removeAll()
        // 展厅光圈脉动材质保留（pulseMaterials 前 3 项为光圈）
        pulseMaterials = Array(pulseMaterials.prefix(3))
        atomGroup?.removeFromParentNode()
        let group = SCNNode()
        group.position = v3(0, Self.atomCenterY, 0)
        world.addChildNode(group)
        atomGroup = group
        nucleusGroup = nil
        cloudGroup = nil
        orbitalGroup = nil

        switch mode {
        case .shell:
            buildShellModel(group: group, z: z, mass: mass)
        case .cloud:
            buildElectronCloud(group: group, z: z, mass: mass)
        case .orbital:
            buildOrbital(group: group, z: z, mass: mass, shape: shape)
        case .trend, .skyline:
            break
        }
        for node in labelNodes { node.isHidden = !showLabels }
        rebuilding = false
        lastTime = 0
    }

    /// 各电子层半径：内层不贴核、外层不超展台（最大 2.30）。
    private func layerRadius(layer: Int, layerCount: Int) -> Double {
        0.62 + 1.68 * Double(layer + 1) / Double(layerCount + 1)
    }

    // MARK: 原子核（光泽 PBR 球紧密堆积 + 内发光 + 体积光晕）

    /// clusterRadius 为核簇外半径；返回标签锚点（核表面右上）。
    @discardableResult
    private func buildNucleus(group: SCNNode, z: Int, mass: Double,
                              clusterRadius: Double,
                              label: Bool = true) -> Vec3 {
        let quality = AtomStageQuality.current()
        let protons = z
        let neutrons = max(0, Int(mass.rounded()) - z)
        let total = max(protons + neutrons, 1)
        let drawn = min(total, quality.nucleonCap)
        let drawnProtons = total <= drawn
            ? protons
            : max(1, Int((Double(drawn) * Double(protons)
                          / Double(total)).rounded()))

        let nucleus = SCNNode()
        group.addChildNode(nucleus)
        nucleusGroup = nucleus

        // 球径由堆积体积反推：球数越多球越小，簇外半径恒定，
        // 轻元素单球饱满、重元素密堆积，轻微重叠读作强相互作用束缚
        let ballRadius = drawn == 1
            ? clusterRadius * 0.72
            : clusterRadius * pow(0.66 / Double(drawn), 1.0 / 3.0) * 1.18
        let protonGeo = GeoCache.withMaterial(
            GeoCache.sphere(radius: 1, segments: 36),
            AtomStageMaterials.nucleon(hex: AtomStagePalette.protonHex,
                                       emissionHex: 0xFF5A3C))
        let neutronGeo = GeoCache.withMaterial(
            GeoCache.sphere(radius: 1, segments: 36),
            AtomStageMaterials.nucleon(hex: AtomStagePalette.neutronHex,
                                       emissionHex: 0x4D9FFF))
        // 质子/中子交错排布（确定性哈希打散，不分区分块）
        var kinds = [Bool](repeating: true, count: drawnProtons)
            + [Bool](repeating: false, count: max(drawn - drawnProtons, 0))
        var rng = AtomRNG(seed: UInt64(z) &* 7919 &+ 13)
        if kinds.count > 1 {
            for i in stride(from: kinds.count - 1, through: 1, by: -1) {
                let j = Int(rng.next() * Double(i + 1)) % (i + 1)
                kinds.swapAt(i, j)
            }
        }
        for i in 0..<drawn {
            // 三维斐波那契螺旋：半径按体积均匀、方向黄金角打散，
            // 球簇内部也有球，旋转时景深层次真实
            let t = (Double(i) + 0.5) / Double(drawn)
            let phi = acos(1 - 2 * t)
            let theta = Double(i) * 2.399963
            let rr = drawn == 1
                ? 0
                : (clusterRadius - ballRadius * 0.55) * pow(t, 1.0 / 3.0)
            let pos = Vec3(x: rr * sin(phi) * cos(theta),
                           y: rr * cos(phi),
                           z: rr * sin(phi) * sin(theta))
            let ball = SCNNode(geometry: kinds[i] ? protonGeo : neutronGeo)
            ball.position = v3(pos)
            ball.scale = v3(ballRadius, ballRadius, ballRadius)
            ball.castsShadow = true
            nucleus.addChildNode(ball)
        }

        // 内发光：核内点光源照亮球间缝隙与近旁轨道
        let light = SCNLight()
        light.type = .omni
        light.color = uiColor(0xFFB37A)
        light.intensity = nucleusBaseLight
        light.attenuationStartDistance = 0.2
        light.attenuationEndDistance = 4.5
        light.castsShadow = false
        let lightNode = SCNNode()
        lightNode.light = light
        lightNode.categoryBitMask = 2
        group.addChildNode(lightNode)
        nucleusLight = light

        // 体积光晕壳 + 辉光精灵：核外一层暖色光晕，呼吸脉动
        let haloShell = NodeKit.node(
            GeoCache.sphere(radius: clusterRadius * 1.28, segments: 40),
            AtomStageMaterials.volumeGlow(hex: 0xFF8A50, alpha: 0.09,
                                          rimStrength: 0.7),
            at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
        haloShell.renderingOrder = ChemRenderLayer.phenomenon.rawValue
        haloShell.categoryBitMask = 2
        group.addChildNode(haloShell)
        let halo = NodeKit.node(
            GeoCache.plane(clusterRadius * 4.6, clusterRadius * 4.6),
            AtomStageMaterials.haloSprite(hex: 0xFF9A5C, alpha: 0.24),
            at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
        halo.constraints = [SCNBillboardConstraint()]
        halo.renderingOrder = ChemRenderLayer.phenomenon.rawValue
        halo.categoryBitMask = 2
        group.addChildNode(halo)
        nucleusHalo = halo

        if label {
            let sampled = drawn < total
                ? "（抽样 \(drawn)/\(total) 球）" : ""
            addLabel(group: group,
                     anchor: Vec3(x: clusterRadius * 0.62,
                                  y: clusterRadius * 0.62, z: 0),
                     labelPos: Vec3(x: clusterRadius + 1.05,
                                    y: clusterRadius + 0.62, z: 0),
                     text: "原子核 质子\(protons)·中子约\(neutrons)\(sampled)",
                     active: true)
        }
        return Vec3(x: clusterRadius, y: clusterRadius, z: 0)
    }

    /// 标签引线：锚点小球 + 细线 + 朝向相机的标签牌，
    /// 标签一律外移不遮挡主体；category 2 不进地面反射。
    private func addLabel(group: SCNNode, anchor: Vec3, labelPos: Vec3,
                          text: String, active: Bool = false,
                          height: Double = 0.27) {
        let lineMat = AtomStageMaterials.glowCore(hex: 0xBAE6FD,
                                                  intensity: 0.7)
        lineMat.transparency = 0.55
        lineMat.blendMode = .alpha
        lineMat.writesToDepthBuffer = false
        let line = NodeKit.cylinderBetween(anchor, labelPos, radius: 0.008,
                                           mat: lineMat, radial: 8)
        line.castsShadow = false
        line.renderingOrder = ChemRenderLayer.label.rawValue
        line.categoryBitMask = 2
        group.addChildNode(line)
        let dot = NodeKit.node(
            GeoCache.sphere(radius: 0.028, segments: 16),
            AtomStageMaterials.glowCore(hex: 0xE0F2FE, intensity: 1.4),
            at: anchor, castShadow: false)
        dot.renderingOrder = ChemRenderLayer.label.rawValue
        dot.categoryBitMask = 2
        group.addChildNode(dot)
        let plate = LabelKit.plateNode(text, active: active, height: height)
        plate.position = v3(labelPos)
        plate.categoryBitMask = 2
        group.addChildNode(plate)
        labelNodes.append(contentsOf: [line, dot, plate])
    }

    // MARK: 电子层模型（发光管状轨道环 + 电子拖尾绕行）

    private func buildShellModel(group: SCNNode, z: Int, mass: Double) {
        let shells = AtomConfig.shells(z: z)
        let layerCount = max(shells.count, 1)
        buildNucleus(group: group, z: z, mass: mass, clusterRadius: 0.46)

        for (layer, count) in shells.enumerated() {
            let radius = layerRadius(layer: layer, layerCount: layerCount)
            let hex = AtomStagePalette.shellHex[min(layer, 6)]
            // 每层环面三维错开倾斜，整体读作立体原子而非同心圆
            let ringNode = SCNNode()
            ringNode.eulerAngles = v3(0.38 + Double(layer) * 0.40,
                                      Double(layer) * 0.30,
                                      Double(layer) * 0.55)
            group.addChildNode(ringNode)

            // 芯环：管状几何强自发光；外辉光环 additive 包一层光晕
            let core = NodeKit.node(
                GeoCache.torus(ring: radius, pipe: 0.016,
                               ringSeg: 128, pipeSeg: 12),
                AtomStageMaterials.glowCore(hex: hex, intensity: 1.55),
                at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
            ringNode.addChildNode(core)
            let glow = NodeKit.node(
                GeoCache.torus(ring: radius, pipe: 0.052,
                               ringSeg: 96, pipeSeg: 10),
                AtomStageMaterials.volumeGlow(hex: hex, alpha: 0.15,
                                              rimStrength: 0.45,
                                              doubleSided: false),
                at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
            glow.renderingOrder = ChemRenderLayer.phenomenon.rawValue
            glow.categoryBitMask = 2
            ringNode.addChildNode(glow)

            // 电子：发光球 + 渐隐拖尾弧（同层共享拖尾几何）
            let electronGeo = GeoCache.withMaterial(
                GeoCache.sphere(radius: 0.055, segments: 24),
                AtomStageMaterials.glowCore(hex: hex, intensity: 2.3))
            let arc = min(1.15, 2 * .pi / Double(max(count, 1)) * 0.85)
            let trailGeo = AtomStageGeometry.trailArc(
                radius: radius, arc: arc, tubeRadius: 0.030, hex: hex)
            trailGeo.materials = [AtomStageMaterials.vertexGlow(doubleSided: true)]
            let speed = 1.85 / pow(Double(layer + 1), 0.8)  // 内层绕行更快
            for i in 0..<count {
                let phase = Double(i) / Double(max(count, 1)) * 2 * .pi
                    + Double(layer) * 0.7
                let electron = SCNNode(geometry: electronGeo)
                electron.castsShadow = true
                ringNode.addChildNode(electron)
                let trail = SCNNode(geometry: trailGeo)
                trail.castsShadow = false
                trail.renderingOrder = ChemRenderLayer.phenomenon.rawValue
                trail.categoryBitMask = 2
                ringNode.addChildNode(trail)
                electrons.append((electron, trail, radius, speed, phase))
            }

            // 层标签：锚点取环面 +x 点变换到原子空间，标签外移
            let anchorLocal = SCNVector3(Float(radius), 0, 0)
            let anchorWorld = ringNode.convertPosition(anchorLocal,
                                                       to: group)
            let anchor = Vec3(anchorWorld)
            let outward = anchor.length > 0.01
                ? anchor.normalized : Vec3(x: 1, y: 0, z: 0)
            let name = AtomConfig.shellNames[min(layer, 6)]
            addLabel(group: group, anchor: anchor,
                     labelPos: anchor + outward * 0.42
                        + Vec3(x: 0.10, y: 0.30 - Double(layer) * 0.07, z: 0),
                     text: "\(name)层 \(count)e⁻", height: 0.24)
        }
    }

    // MARK: 电子云（概率密度粒子体积 + 菲涅尔壳层）

    private func buildElectronCloud(group: SCNNode, z: Int, mass: Double) {
        let shells = AtomConfig.shells(z: z)
        let layerCount = max(shells.count, 1)
        let totalElectrons = max(shells.reduce(0, +), 1)
        let budget = AtomStageQuality.current().cloudParticles

        let cloud = SCNNode()
        group.addChildNode(cloud)
        cloudGroup = cloud

        var rng = AtomRNG(seed: UInt64(z) &* 104729 &+ 7)
        var points: [(pos: Vec3, radius: Double, color: SCNVector4)] = []
        points.reserveCapacity(budget + shells.count * 40)
        for (layer, count) in shells.enumerated() {
            let hex = AtomStagePalette.shellHex[min(layer, 6)]
            let cr = Float((hex >> 16) & 0xFF) / 255
            let cg = Float((hex >> 8) & 0xFF) / 255
            let cb = Float(hex & 0xFF) / 255
            let layerR = layerRadius(layer: layer, layerCount: layerCount)
            let share = max(40, budget * count / totalElectrons)
            for _ in 0..<share {
                // 径向高斯集中于特征半径（概率峰），非均匀撒球：
                // 点最密处即电子出现概率最大处
                let gauss = (rng.next() + rng.next() + rng.next()) / 3
                let r = layerR * min(max(0.30 + gauss * 1.05, 0.16), 1.28)
                let cosTheta = rng.next() * 2 - 1
                let sinTheta = sqrt(max(0, 1 - cosTheta * cosTheta))
                let phi = rng.next() * 2 * .pi
                let density = exp(-pow((r / layerR - 0.82) / 0.34, 2))
                let alpha = Float(0.05 + 0.30 * density * rng.next())
                points.append((
                    Vec3(x: r * sinTheta * cos(phi),
                         y: r * cosTheta,
                         z: r * sinTheta * sin(phi)),
                    0.016 + 0.020 * density,
                    SCNVector4(cr, cg, cb, alpha)))
            }
            // 每层菲涅尔半透明壳：概率分布的体积轮廓
            let shellMat = AtomStageMaterials.volumeGlow(
                hex: hex, alpha: 0.035, rimStrength: 0.5)
            let shell = NodeKit.node(
                GeoCache.sphere(radius: layerR * 1.04, segments: 48),
                shellMat, at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
            shell.renderingOrder = ChemRenderLayer.liquidVolume.rawValue
            shell.categoryBitMask = 2
            cloud.addChildNode(shell)
            pulseMaterials.append((shellMat, 0.035, Double(layer) * 1.3, 0.018))
        }
        let cloudNode = SCNNode(
            geometry: AtomStageGeometry.particleCloud(points))
        cloudNode.geometry?.materials = [AtomStageMaterials.vertexGlow()]
        cloudNode.castsShadow = false
        cloudNode.renderingOrder = ChemRenderLayer.phenomenon.rawValue
        cloud.addChildNode(cloudNode)

        buildNucleus(group: group, z: z, mass: mass, clusterRadius: 0.36)
        addLabel(group: group,
                 anchor: Vec3(x: 1.35, y: 1.05, z: 0),
                 labelPos: Vec3(x: 2.05, y: 1.55, z: 0),
                 text: "点密 = 出现概率大", height: 0.25)
    }

    // MARK: 轨道形状（等值面光泽体积 + 内部粒子流光 + 节面/坐标轴）

    /// 轨道角向密度 |ψ|² 形状函数与相位符号（方向单位向量入参）。
    private func orbitalDensity(shape: AtomOrbitalShape,
                                dir: Vec3) -> (density: Double,
                                               positive: Bool) {
        switch shape {
        case .s:
            return (1, true)
        case .p:
            // p 轨道沿 y 轴哑铃：密度 ∝ cos²θ，节面为 xz 平面
            return (dir.y * dir.y, dir.y >= 0)
        case .d:
            // d 轨道四叶草在 xy 平面：密度 ∝ sin⁴θz·sin²2φ，
            // 四瓣位于 x/y 轴之间，相邻瓣相位相反
            let sinThetaZ2 = max(0, 1 - dir.z * dir.z)
            let sin2phi = 2 * dir.x * dir.y
                / max(sinThetaZ2, 1e-9)
            let density = sinThetaZ2 * sinThetaZ2
                * min(sin2phi * sin2phi, 1)
            return (density, (dir.x * dir.y) >= 0)
        }
    }

    /// 等值面半径（方向 → 表面距离），与粒子采样共用同一形状函数，
    /// 保证粒子不出界、轮廓与密度一致。
    private func orbitalSurfaceRadius(shape: AtomOrbitalShape,
                                      dir: Vec3) -> Double {
        let (density, _) = orbitalDensity(shape: shape, dir: dir)
        switch shape {
        case .s: return 1.80
        case .p: return 2.05 * pow(density, 0.31)
        case .d: return 2.15 * pow(density, 0.21)
        }
    }

    private func buildOrbital(group: SCNNode, z: Int, mass: Double,
                              shape: AtomOrbitalShape) {
        let orbital = SCNNode()
        group.addChildNode(orbital)
        orbitalGroup = orbital
        let quality = AtomStageQuality.current()
        let segScale = RenderSettings.shared.segmentScale
        let nu = max(36, Int(72 * segScale))
        let nv = max(48, Int(96 * segScale))

        let posHex = AtomStagePalette.phasePositiveHex
        let negHex = AtomStagePalette.phaseNegativeHex
        func phaseColor(positive: Bool, alpha: Float) -> SCNVector4 {
            let hex = positive ? posHex : negHex
            return SCNVector4(Float((hex >> 16) & 0xFF) / 255,
                              Float((hex >> 8) & 0xFF) / 255,
                              Float(hex & 0xFF) / 255, alpha)
        }
        // 参数化方向：u 纬向（自 +z 极轴），v 经向（xy 平面方位角）
        func direction(_ u: Double, _ v: Double) -> Vec3 {
            let theta = u * .pi
            let phi = v * 2 * .pi
            return Vec3(x: sin(theta) * cos(phi),
                        y: sin(theta) * sin(phi),
                        z: cos(theta))
        }
        // p 轨道哑铃沿 y 轴：方向先绕 x 轴转 90°（极轴 z→y）
        func shapedDirection(_ u: Double, _ v: Double) -> Vec3 {
            let d = direction(u, v)
            if shape == .p {
                return Vec3(x: d.x, y: d.z, z: -d.y)
            }
            return d
        }
        let surfaceGeo = AtomStageGeometry.parametricSurface(
            nu: nu, nv: nv,
            position: { u, v in
                let dir = shapedDirection(u, v)
                return dir * self.orbitalSurfaceRadius(shape: shape,
                                                       dir: dir)
            },
            color: { u, v in
                let dir = shapedDirection(u, v)
                let (_, positive) = self.orbitalDensity(shape: shape,
                                                        dir: dir)
                return phaseColor(positive: positive, alpha: 1)
            })
        // 双层体积：外等值面 + 内缩 0.70 层，叠出厚度与内发光
        for (scale, alpha) in [(1.0, 0.24), (0.70, 0.14)] {  // 双面双层叠加，旧值糊住核与内层粒子
            let mat = AtomStageMaterials.isosurface(alpha: CGFloat(alpha))
            let node = SCNNode(geometry: GeoCache.withMaterial(surfaceGeo,
                                                               mat))
            node.scale = v3(scale, scale, scale)
            node.castsShadow = false
            node.renderingOrder = ChemRenderLayer.glassFront.rawValue
            orbital.addChildNode(node)
            pulseMaterials.append((mat, CGFloat(alpha),
                                   scale * 2.1, 0.035))
        }

        // 内部粒子流光：拒绝采样 |ψ|² 密度，三组相位脉动
        var rng = AtomRNG(seed: UInt64(shape.rawValue.count) &* 31
                          &+ UInt64(z))
        let target = quality.orbitalParticles
        var groups: [[(pos: Vec3, radius: Double, color: SCNVector4)]] =
            [[], [], []]
        var attempts = 0
        var placed = 0
        while placed < target && attempts < target * 16 {
            attempts += 1
            let cosTheta = rng.next() * 2 - 1
            let sinTheta = sqrt(max(0, 1 - cosTheta * cosTheta))
            let phi = rng.next() * 2 * .pi
            let dir = Vec3(x: sinTheta * cos(phi),
                           y: cosTheta,
                           z: sinTheta * sin(phi))
            let (density, positive) = orbitalDensity(shape: shape, dir: dir)
            if rng.next() > density { continue }
            let surfaceR = orbitalSurfaceRadius(shape: shape, dir: dir)
            let r = surfaceR * (0.22 + 0.73 * pow(rng.next(), 0.7))
            let alpha = Float(0.16 + 0.60 * density * rng.next())
            groups[placed % 3].append((
                dir * r, 0.015 + 0.022 * density,
                phaseColor(positive: positive, alpha: alpha)))
            placed += 1
        }
        for (index, points) in groups.enumerated() where !points.isEmpty {
            let mat = AtomStageMaterials.vertexGlow(alpha: 0.85)
            let node = SCNNode(
                geometry: AtomStageGeometry.particleCloud(points))
            node.geometry?.materials = [mat]
            node.castsShadow = false
            node.renderingOrder = ChemRenderLayer.phenomenon.rawValue
            orbital.addChildNode(node)
            pulseMaterials.append((mat, 0.85, Double(index) * 2.09, 0.30))
        }

        buildAxesAndNodalPlanes(orbital: orbital, shape: shape)
        // 核在轨道中心（示意缩小，标签与文案明说）
        buildNucleus(group: group, z: z, mass: mass,
                     clusterRadius: 0.17, label: false)
        addLabel(group: orbital,
                 anchor: Vec3(x: 0.14, y: 0.14, z: 0),
                 labelPos: Vec3(x: 1.55, y: -1.95, z: 0),
                 text: "原子核（示意缩小）", height: 0.24)
        // 相位标签：双色 = 波函数相位正负，不是电荷
        switch shape {
        case .s:
            addLabel(group: orbital,
                     anchor: Vec3(x: 1.27, y: 1.27, z: 0),
                     labelPos: Vec3(x: 2.15, y: 1.85, z: 0),
                     text: "s 球形 · 相位相同（+）", height: 0.25)
        case .p:
            addLabel(group: orbital,
                     anchor: Vec3(x: 0, y: 2.05, z: 0),
                     labelPos: Vec3(x: 1.35, y: 2.35, z: 0),
                     text: "相位 +", height: 0.25)
            addLabel(group: orbital,
                     anchor: Vec3(x: 0, y: -2.05, z: 0),
                     labelPos: Vec3(x: 1.35, y: -2.35, z: 0),
                     text: "相位 −", height: 0.25)
            addLabel(group: orbital,
                     anchor: Vec3(x: 1.45, y: 0, z: 0),
                     labelPos: Vec3(x: 2.25, y: 0.42, z: 0),
                     text: "节面（概率为零）", height: 0.24)
        case .d:
            let lobe = 2.15 / sqrt(2.0)
            addLabel(group: orbital,
                     anchor: Vec3(x: lobe, y: lobe, z: 0),
                     labelPos: Vec3(x: 2.30, y: 2.05, z: 0),
                     text: "相位 +", height: 0.25)
            addLabel(group: orbital,
                     anchor: Vec3(x: -lobe, y: lobe, z: 0),
                     labelPos: Vec3(x: -2.30, y: 2.05, z: 0),
                     text: "相位 −", height: 0.25)
            addLabel(group: orbital,
                     anchor: Vec3(x: 0, y: 1.45, z: 0),
                     labelPos: Vec3(x: 0.55, y: 2.30, z: 0),
                     text: "节面（概率为零）", height: 0.24)
        }
    }

    /// 坐标轴（细杆 + 箭头 + 轴名牌）与节面薄片，随轨道组旋转。
    private func buildAxesAndNodalPlanes(orbital: SCNNode,
                                         shape: AtomOrbitalShape) {
        let axisMat = AtomStageMaterials.glowCore(hex: 0x94A3B8,
                                                  intensity: 0.55)
        axisMat.transparency = 0.75
        axisMat.blendMode = .alpha
        axisMat.writesToDepthBuffer = false
        let axes: [(dir: Vec3, name: String)] = [
            (Vec3(x: 1, y: 0, z: 0), "x"),
            (Vec3(x: 0, y: 1, z: 0), "y"),
            (Vec3(x: 0, y: 0, z: 1), "z"),
        ]
        for axis in axes {
            let rod = NodeKit.cylinderBetween(axis.dir * -2.32,
                                              axis.dir * 2.32,
                                              radius: 0.011, mat: axisMat,
                                              radial: 10)
            rod.castsShadow = false
            rod.renderingOrder = ChemRenderLayer.beam.rawValue
            rod.categoryBitMask = 2
            orbital.addChildNode(rod)
            let tip = NodeKit.node(
                GeoCache.cone(top: 0, bottom: 0.055, height: 0.20,
                              radial: 16),
                axisMat, at: axis.dir * 2.42, castShadow: false)
            tip.orientation = NodeKit.quaternion(
                from: Vec3(x: 0, y: 1, z: 0), to: axis.dir)
            tip.renderingOrder = ChemRenderLayer.beam.rawValue
            tip.categoryBitMask = 2
            orbital.addChildNode(tip)
            let plate = LabelKit.plateNode(axis.name, active: false,
                                           height: 0.22)
            plate.position = v3(axis.dir * 2.66)
            plate.categoryBitMask = 2
            orbital.addChildNode(plate)
            labelNodes.append(plate)
        }
        // 节面：p 一张（xz 平面），d 两张（xz / yz 平面），s 无
        let planes: [(euler: Vec3, radius: Double)] = {
            switch shape {
            case .s: return []
            case .p: return [(Vec3(x: 0, y: 0, z: 0), 1.55)]
            case .d: return [(Vec3(x: 0, y: 0, z: 0), 1.55),
                             (Vec3(x: 0, y: 0, z: .pi / 2), 1.55)]
            }
        }()
        for plane in planes {
            let disc = NodeKit.node(
                GeoCache.cylinder(radius: plane.radius, height: 0.006,
                                  radial: 64),
                AtomStageMaterials.nodalPlane(),
                at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
            disc.eulerAngles = v3(plane.euler.x, plane.euler.y,
                                  plane.euler.z)
            disc.renderingOrder = ChemRenderLayer.liquidSurface.rawValue
            disc.categoryBitMask = 2
            orbital.addChildNode(disc)
        }
    }

    // MARK: 逐帧动画（暂停冻结 animTime，相机仍可 orbit）

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        guard !rebuilding else { return }
        let dt = lastTime == 0 ? 0 : min(time - lastTime, 0.05)
        lastTime = time
        if !paused { animTime += dt }
        let t = animTime
        // 相机惯性：松手后指数阻尼滑行，俯仰到 ±80° 软停不跳变
        if !isDragging,
           abs(yawVelocity) > 0.02 || abs(pitchVelocity) > 0.02 {
            yaw += yawVelocity * dt
            pitch = min(max(pitch + pitchVelocity * dt,
                            Self.pitchRange.0), Self.pitchRange.1)
            let damping = pow(0.08, dt)
            yawVelocity *= damping
            pitchVelocity *= damping
            applyCamera(animated: false)
        }

        // 电子绕行 + 拖尾跟随（环平面 XY，角度绕 z 轴）
        for electron in electrons {
            let a = t * electron.speed + electron.phase
            electron.node.position = v3(electron.radius * cos(a),
                                        electron.radius * sin(a), 0)
            electron.trail.eulerAngles = v3(0, 0, a)
        }
        // 原子核缓慢自转 + 呼吸辉光（内发光脉动）
        nucleusGroup?.eulerAngles = v3(sin(t * 0.22) * 0.18, t * 0.30, 0)
        let breathe = 0.5 + 0.5 * sin(t * 2.1)
        if let halo = nucleusHalo {
            let s = 1 + breathe * 0.07
            halo.scale = v3(s, s, s)
        }
        nucleusLight?.intensity = nucleusBaseLight
            * CGFloat(0.88 + breathe * 0.30)
        // 电子云 / 轨道整体缓慢旋转，概率体积有流动感
        cloudGroup?.eulerAngles.y = Float(t * 0.07)
        orbitalGroup?.eulerAngles.y = Float(t * 0.12)
        // 脉动材质：展台光圈 / 云壳层 / 等值面 / 粒子流光相位
        for pulse in pulseMaterials {
            let wave = 0.5 + 0.5 * sin(t * 1.7 + pulse.phase)
            if pulse.base > 1 {
                // 发光强度脉动（光圈）
                pulse.mat.emission.intensity = pulse.base
                    * (1 - pulse.depth + pulse.depth * CGFloat(wave) * 2)
            } else {
                // alpha 已烘进 diffuse，transparency 只做 ± 脉动乘子
                pulse.mat.transparency = min(max(
                    0.85 + pulse.depth * CGFloat(wave - 0.5) * 4,
                    0.55), 1)
            }
        }
    }
}

// MARK: - SwiftUI 封装（SCNView + orbit 惯性 + 离屏释放）

struct AtomStage3DView: UIViewRepresentable {
    var z: Int
    var mass: Double
    var mode: AtomHallMode
    var shape: AtomOrbitalShape
    var showLabels: Bool
    var paused: Bool
    var isActive: Bool
    var resetToken: Int

    final class Coordinator {
        var controller: AtomStageController?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> SCNView {
        let controller = AtomStageController()
        context.coordinator.controller = controller
        let view = SCNView()
        Chem3D.configure(view, stage: controller.stage, interactive: true)
        view.delegate = controller
        // 自研轨道手势接管：关系统相机控制（orbitTurntable 俯仰
        // 受限、缩放无界、与页面滚动抢手势，2026-12-16 真机反馈
        // 「很多角度扭不过来」），水平 360°/俯仰 ±80°/惯性/复位
        view.allowsCameraControl = false
        controller.installGestures(on: view)
        view.backgroundColor = uiColor(0x04101F)
        view.preferredFramesPerSecond =
            min(RenderSettings.shared.effectiveFPS, 60)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        guard let controller = context.coordinator.controller else { return }
        controller.linkScrollIfNeeded(view: view)
        controller.apply(z: z, mass: mass, mode: mode, shape: shape,
                         showLabels: showLabels, paused: paused,
                         resetToken: resetToken)
        if view.bounds.height > 1 {
            controller.adaptFOV(aspect: Double(view.bounds.width
                                               / view.bounds.height))
        }
        // 离屏/进后台停渲染防发热，回屏恢复
        view.isPlaying = isActive
        view.rendersContinuously = isActive
        view.preferredFramesPerSecond =
            min(RenderSettings.shared.effectiveFPS, 60)
    }

    static func dismantleUIView(_ view: SCNView,
                                coordinator: Coordinator) {
        view.isPlaying = false
        view.rendersContinuously = false
        view.delegate = nil
        view.scene = nil
        view.pointOfView = nil
        coordinator.controller?.teardown()
        coordinator.controller = nil
    }
}
