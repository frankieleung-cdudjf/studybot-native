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
//  · 真透视分层 ChemRenderLayer：不透明(写深度) → 玻璃后壁 → 溶液内身份
//    离子球 → 液体体积 → 液面 → 玻璃前壁 → 标签牌；透明层一律
//    readsFromDepthBuffer=true / writesToDepthBuffer=false，液体/玻璃单面
//    剔除（cullMode）避免双面叠加发白成实心柱、遮死溶液内粒子
//  · 身份离子球 Chem3D.ionField：固定离子配色 + 标签牌 + 定向拖尾 +
//    轨迹相位驱动（暂停/冻结/反向），场景级预算按画质/发热自动削减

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

/// 真透视渲染分层（renderingOrder 统一常量，全引擎/各场景共用）。
///
/// 绘制顺序即透视叠加顺序（小 → 大）：
/// 不透明电极/仪器(0，写深度) → 接触阴影(1) → 玻璃后壁(2) →
/// 离子拖尾(3) → 溶液内身份离子球(4，不透明写深度) → 液体体积(6) →
/// 液面/气相(7) → 现象辉光(8) → 玻璃前壁(10) → 光束(16) →
/// 选中环(32) → 标签牌(40)。
///
/// 数值刻意与既有场景硬编码兼容（液体 4/6、气相 7、辉光 8、玻璃
/// 10/12、光束 16、选中环 32、标签 40），旧场景不改也大体成立；
/// 新代码一律用本常量，勿再写裸数字。5、9 为预留间隔。
///
/// 深度策略（统一，勿单点发明）：
///  · 不透明层（电极/仪器/离子球本体）：reads=true、writes=true，
///    靠深度缓冲互相遮挡，离子球在电极后会被正确挡住。
///  · 一切透明层（玻璃/液体/液面/拖尾/标签/辉光）：blendMode=.alpha、
///    reads=true、writes=false——只被不透明物遮挡，彼此靠
///    renderingOrder 决定叠加先后，绝不互相写深度把后面的层剔掉。
///  · 玻璃/液体单面剔除（isDoubleSided=false + cullMode=.back 只画
///    正面）：双面透明会让前后壁各叠一层 alpha，液体发白成实心柱、
///    粒子被糊死。双壁 lathe 截面（外壁→rim→内壁）单节点 cull .back
///    恰好只剩「外壁前半 + 内壁后半」= 前壁+后壁两层；需要后壁严格
///    排在粒子/液体之前时用 Chem3D.glassNode 两层近似（后壁子节点
///    cull .front 只画背面、order=glassBack，前壁 cull .back、
///    order=glassFront），单壁闭合几何（圆柱/球/OBJ 瓶体）此近似
///    精确，双壁 lathe 则四层叠加（玻璃 alpha 低，可接受）。
enum ChemRenderLayer: Int {
    case opaque = 0          // 电极/仪器/台面等不透明物
    case contactShadow = 1   // 地面接触阴影贴图
    case glassBack = 2       // 玻璃后壁（两层近似的后层）
    case ionTrail = 3        // 身份离子定向拖尾残影
    case ion = 4             // 溶液内身份离子球本体（不透明）
    case liquidVolume = 6    // 液体体积
    case liquidSurface = 7   // 液面高光层 / 气相体积
    case phenomenon = 8      // 火焰/辉光等现象粒子宿主节点
    case glassFront = 10     // 玻璃前壁（单节点玻璃也用此层）
    case beam = 16           // 光束/激光
    case selectionRing = 32  // 选中高亮环
    case label = 40          // 身份/仪器标签牌（最上层，保证可读）

    /// 把分层写到节点（宿主节点与几何节点同值即可，子节点各自生效）
    func apply(to node: SCNNode) { node.renderingOrder = rawValue }
}

enum Chem3D {
    static let amberHex: UInt32 = 0xF59E0B
    static let mintHex: UInt32 = 0x5EEAD4
    static let tealHex: UInt32 = 0x14B8A6
    static let deepHex: UInt32 = 0x06222A

    /// 透明层统一深度策略：alpha 混合、读深度、不写深度。
    /// doubleSided 仅标签牌/薄片类需要；玻璃/液体保持单面防叠白。
    static func applyTransparentPolicy(_ m: SCNMaterial,
                                       doubleSided: Bool = false) {
        m.blendMode = .alpha
        m.readsFromDepthBuffer = true
        m.writesToDepthBuffer = false
        m.isDoubleSided = doubleSided
        if !doubleSided { m.cullMode = .back }
    }

    /// 不透明层统一深度策略：读+写深度（电极/仪器/离子球本体）。
    static func applyOpaquePolicy(_ m: SCNMaterial) {
        m.blendMode = .alpha
        m.transparency = 1
        m.readsFromDepthBuffer = true
        m.writesToDepthBuffer = true
        m.isDoubleSided = false
        m.cullMode = .back
    }

    /// 玻璃两层近似节点：同一几何拆后壁/前壁两子节点，分别排在
    /// 粒子+液体之前/之后，实现真透视叠加（后壁 → 粒子 → 液体 →
    /// 前壁）。materialName 可传 glass/amber_glass/frosted_glass。
    /// 返回父节点（order=opaque 仅作容器，子节点各带分层）。
    static func glassNode(geometry: SCNGeometry, at pos: Vec3,
                          materialName: String = "glass",
                          name: String? = nil) -> SCNNode {
        let parent = SCNNode()
        parent.position = v3(pos)
        parent.name = name
        // 后壁：只画背面（远离相机的那层壁），排在粒子/液体之前。
        // 着色器换后壁档：更冷更暗、中心更透、边缘弱辉光（双层壁
        // 纵深靠前后壁明暗/色温差拉开，不靠加厚 alpha 糊成实心）
        let backMat = clone(material(materialName))
        applyTransparentPolicy(backMat)
        backMat.cullMode = .front
        ChemShaderKit.applyGlass(backMat, variant: materialName, wall: .back)
        let back = NodeKit.node(geometry, backMat,
                                at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
        ChemRenderLayer.glassBack.apply(to: back)
        parent.addChildNode(back)
        // 前壁：只画正面，排在液体/液面之后，菲涅尔高光罩在最外层
        let frontMat = clone(material(materialName))
        applyTransparentPolicy(frontMat)
        frontMat.cullMode = .back
        ChemShaderKit.applyGlass(frontMat, variant: materialName, wall: .front)
        let front = NodeKit.node(geometry, frontMat,
                                 at: Vec3(x: 0, y: 0, z: 0), castShadow: false)
        ChemRenderLayer.glassFront.apply(to: front)
        parent.addChildNode(front)
        return parent
    }

    // MARK: 贴图加载（Bundle/Textures3D 文件夹引用，兼容平铺与 Resources 子目录）
    private static var imageCache: [String: UIImage?] = [:]
    static func textureImage(_ fileName: String) -> UIImage? {
        // 缓存键含降采样档位，切换画质后自动按新档位重建
        // 环境 IBL 豁免：条形高光与暗场层次靠它。均衡档保 2048、精细档
        // 4096x2048 环境图吃满 4096；低功耗/发烫封顶同样作用于环境图
        // （见 RenderSettings.environmentTextureMaxDimension），不豁免发热。
        let maxDim = fileName == "environment_lab.png"
            ? RenderSettings.shared.environmentTextureMaxDimension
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
        case "frosted_glass": variant = ("glass", 0x8FA8B0, 0.30, 0.52)
        case "amber_glass":   variant = ("glass", 0x6B330B, 0.32, 0.30)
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
        // 金属类材质品红修复（2026-12-16 截图闸门实测：拉丝钢/
        // 铸铁/锌/铜整面品红，含架体/槽位盘/电极）：金属通道贴图
        // （灰度 metalness/roughness/normal 图）+ 拉丝着色器组合
        // 在 SceneKit 渲染为品红。金属改标量 PBR（spec 粗糙度/
        // 金属度）+ albedo 贴图保身份，停用拉丝着色器（见下）。
        let metalTex = ["brushed_steel", "cast_iron", "copper", "zinc",
                        "platinum", "iron", "lead_plate", "graphite"]
            .contains(texName)
        if !metalTex, let normal = textureImage("\(texName)_normal.png") {
            m.normal.contents = normal
            m.normal.intensity = 1.0
        }
        if !metalTex, let rough = textureImage("\(texName)_roughness.png") {
            m.roughness.contents = rough
        } else {
            m.roughness.contents = spec.roughness
        }
        if !metalTex, let metal = textureImage("\(texName)_metalness.png") {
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
        if name == "liquid" {
            // 命名液体同液体体积着色器（深度衰减/液面高光环/弯月面），
            // 高度范围未知时用 0…1.6 近似，逐件液体走 liquidMaterial
            // + LiquidHandle.configure 时按真实内壁高度重嵌常量
            ChemShaderKit.applyLiquid(m, baseY: 0, topY: 1.6)
        }
        if name == "liquid" || name == "agar_gel" {
            // 可染色液体/盐桥琼脂：半透明体积感 + 清漆表面高光。
            // 单面剔除（原双面）：双面时前后壁各叠一层 alpha，
            // 0.55 叠成 ~0.80 发白实心柱且糊死溶液内粒子；单面后
            // 液体层（liquidVolume）只给粒子罩一层溶液色，粒子可见。
            // 白曝光修复(2026-12-16真机): liquid_albedo 均值
            // (238,248,253) 近纯白 + roughness图均值0.06镜面,
            // 原 reflective0.8+clearCoat1.0 叠成白柱。改中明度
            // 青灰 diffuse、粗糙度标量0.24、反射/清漆压到
            // skyline 档以下, 液体靠自身颜色而非白高光成立。
            m.diffuse.contents = uiColor(name == "liquid" ? 0x7FB6C9 : 0xC9B98A)
            m.roughness.contents = 0.24
            m.normal.intensity = 0.25
            m.transparency = name == "liquid" ? 0.55 : 0.66
            applyTransparentPolicy(m)
            m.fresnelExponent = 2.4
            if let env = environmentImage {
                m.reflective.contents = env
                m.reflective.intensity = 0.15
            }
            m.clearCoat.contents = 0.35
            m.clearCoatRoughness.contents = 0.20
        }
        if name == "glass" {
            // 玻璃：低粗糙 PBR + 低透明度 + 环境反射近似折射/菲涅尔。
            // 单面剔除（原双面）：双壁 lathe 单节点 cull .back 只剩
            // 外壁前半+内壁后半两层，不再四层叠白；需后壁严格排在
            // 粒子/液体前时用 glassNode 两层近似。宿主节点 order
            // 应为 ChemRenderLayer.glassFront。
            // 基础透明度 0.20 配合着色器 alpha 整形：中心有效
            // alpha≈0.08（近乎全透、看清溶液内粒子），边缘
            // ≈0.48（轮廓/壁厚读得出来），不再整面一层均匀灰雾
            // 白曝光修复: glass_albedo 均值(247,251,253)近纯白
            // 且 roughness 图均值0.047 镜面——diffuse 被三点光
            // 打满 + reflective0.55 + clearCoat1.0 + 着色器
            // emission(不随alpha衰减)四层叠白, 容器内液体/
            // 气泡被白纱吞掉。玻璃 diffuse 改中明度蓝灰(只
            // 提供微弱壁色), 粗糙度标量0.18弃镜面图, 法线
            // 0.35, 反射0.18/清漆0.35(对齐 skyline reflective
            // 0.45 以下), 中心有效alpha≈0.14*0.5=0.07 真透明,
            // 边缘≈0.31 只勾轮廓。
            m.diffuse.contents = uiColor(0x6E93A3)
            m.roughness.contents = 0.18
            m.normal.intensity = 0.35
            m.transparency = 0.14
            applyTransparentPolicy(m)
            m.fresnelExponent = 2.6
            ChemShaderKit.applyGlass(m, variant: "glass", wall: .front)
            if let env = environmentImage {
                m.reflective.contents = env
                m.reflective.intensity = 0.18
            }
            m.clearCoat.contents = 0.35
            m.clearCoatRoughness.contents = 0.18
        }
        if let variant {
            // 变体因子：multiply 着色（贴图之上）、不透明度、粗糙度标量
            m.multiply.contents = uiColor(variant.tint)
            m.roughness.contents = variant.roughness
            if variant.opacity < 1 {
                // 变体透明层（磨砂/棕色玻璃、蓝/琥珀液体、汞柱）同
                // 统一策略：单面剔除防双面叠白、读深度不写深度。
                // 例外 mercury_red(0.92) 近不透明：写深度，让其后的
                // 液面/玻璃前壁被正确遮挡（宿主 order=liquidVolume）。
                m.transparency = variant.opacity
                applyTransparentPolicy(m)
                if variant.opacity >= 0.9 { m.writesToDepthBuffer = true }
                m.fresnelExponent = 2.6
                // 变体同白曝光修复: 玻璃变体 diffuse 不用近白
                // albedo(乘色后仍被打满), 改中明度壁色; 液体
                // 变体保留乘色身份但弃镜面粗糙图。
                if variant.base == "glass" {
                    m.diffuse.contents = uiColor(name == "amber_glass"
                        ? 0x8A5A28 : 0x7E9AA4)
                    m.roughness.contents = max(variant.roughness, 0.28)
                    m.normal.intensity = 0.3
                } else if variant.base == "liquid" {
                    m.roughness.contents = 0.24
                    m.normal.intensity = 0.25
                }
                if let env = environmentImage {
                    m.reflective.contents = env
                    m.reflective.intensity = 0.18
                }
                m.clearCoat.contents = 0.35
                m.clearCoatRoughness.contents = 0.18
                if variant.base == "glass" {
                    ChemShaderKit.applyGlass(m, variant: name, wall: .front)
                } else if variant.base == "liquid" {
                    ChemShaderKit.applyLiquid(m, baseY: 0, topY: 1.6)
                }
            } else {
                // 不透明变体（lead_dioxide/dark_marking）：写深度
                applyOpaquePolicy(m)
            }
        }
        if name == "bench" {
            // 台面发青过曝修复: roughness 图均值0.38 偏镜面,
            // 标量0.62 哑光 + 乘色压暗, 台面退后不抢容器。
            m.roughness.contents = 0.62
            m.multiply.contents = uiColor(0x93A7AC)
        }
        if name == "ceramic" {
            // ceramic_albedo 均值(241,242,240)近白, 乘色压到
            // 中明度防坩埚/蒸发皿裁切成白团。
            m.multiply.contents = uiColor(0xAEB9BC)
            m.roughness.contents = 0.42
        }
        if name == "ceramic" || name == "teal_plastic" {
            m.clearCoat.contents = 0.30
            m.clearCoatRoughness.contents = 0.28
        }
        // 金属极板/钢架 CG 质感：环境反射拉满，锌/铜/钢一眼可辨
        if ["copper", "zinc", "brushed_steel", "cast_iron"].contains(texName),
           let env = environmentImage {
            m.reflective.contents = env
            m.reflective.intensity = texName == "cast_iron" ? 0.4 : 0.7
        }
        if ["platinum", "iron", "lead_plate"].contains(texName),
           let env = environmentImage {
            m.reflective.contents = env
            m.reflective.intensity = texName == "platinum" ? 0.85 : 0.6
        }
        // 拉丝各向异性感高光（着色器）：电极板/棒/钢架竖向细纹 +
        // 拉长条形高光，石墨弱档（哑光层状感）、铸铁最弱
        switch texName {
        case "copper", "zinc", "brushed_steel", "platinum", "iron":
            ChemShaderKit.applyBrushedMetal(m, strength: 1.0)
        case "lead_plate", "graphite":
            ChemShaderKit.applyBrushedMetal(m, strength: 0.55)
        case "cast_iron":
            ChemShaderKit.applyBrushedMetal(m, strength: 0.35)
        default:
            break
        }
        if m.transparency >= 1 {
            // 其余命名材质（电极/仪器/台面）为不透明层：显式写深度，
            // 保证溶液内离子球/液体被电极正确遮挡（不靠默认值默契）
            m.readsFromDepthBuffer = true
            m.writesToDepthBuffer = true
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
        if alpha < 1 {
            // 半透明纯色同透明层策略：读深度不写深度，避免把其后
            // 绘制的液体/玻璃/标签错误剔掉（原默认写深度是隐患）
            applyTransparentPolicy(m)
        } else {
            m.readsFromDepthBuffer = true
            m.writesToDepthBuffer = true
        }
        if emissive > 0 {
            m.emission.contents = uiColor(hex)
            m.emission.intensity = emissive
        }
        if metalness > 0.5, let env = environmentImage {
            m.reflective.contents = env
            m.reflective.intensity = 0.6
        }
        // 纯色金属（镁条/电极件等）同拉丝高光；镜面级低粗糙
        // （银镜 roughness 0.12）豁免，避免细纹把镜面打毛
        if metalness >= 0.85, roughness >= 0.18 {
            ChemShaderKit.applyBrushedMetal(m, strength: 0.9)
        }
        materialCache[key] = m
        return m
    }

    /// 液体材质（每件仪器独立实例：颜色/液面随进度动画）。
    /// 宿主节点 order 应为 ChemRenderLayer.liquidVolume（液面高光
    /// 层用 liquidSurface），排在离子球之后、玻璃前壁之前。
    ///
    /// alpha 语义：沿用旧调用方的不透明度（主液体常传 0.86），但
    /// 实际 transparency 封顶 0.62——旧实现 diffuse alpha 与
    /// transparency 双乘（0.86²≈0.74）且默认双面，前后壁叠加后
    /// 复合不透明度 ~0.93，液体发白成实心柱、溶液内粒子全被糊死。
    /// 现改为单面剔除 + diffuse 不带 alpha（避免双乘）+ 封顶，
    /// 粒子（order ion=4）只被罩一层溶液色，身份仍可辨；低 alpha
    /// 调用（微观溶液 0.30、气相 0.34）原样保留不放大。
    /// 注：LiquidHandle.setColor 会重设 diffuse alpha 与 transparency，
    /// 其复合值 alpha²（0.72→0.52、0.78→0.61）仍在可见区间内。
    static func liquidMaterial(_ hex: UInt32, alpha: CGFloat = 0.86) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = uiColor(hex)
        // 白曝光修复: 原 roughness0.05+clearCoat1.0+reflective
        // 0.45 把任何液体(尤其近无色试剂)打成白镜面, 液面/
        // 气泡/沉淀全被吞。粗糙0.24、清漆0.35、反射0.15;
        // emission 抬到0.10 只保液体自身颜色在暗场可辨
        // (彩色自发光, 不是白光), alpha 封顶0.68 让颜色
        // 本体成立、仍透得出气泡与离子。
        m.roughness.contents = 0.24
        m.metalness.contents = 0.0
        m.transparency = min(max(alpha, 0), 0.68)
        applyTransparentPolicy(m)
        m.emission.contents = uiColor(hex)
        m.emission.intensity = 0.10
        // 液体体积感：清漆液面高光 + 环境反射（强度下调防发白），
        // 半透明里仍有厚度
        m.clearCoat.contents = 0.35
        m.clearCoatRoughness.contents = 0.20
        m.fresnelExponent = 2.4
        if let env = environmentImage {
            m.reflective.contents = env
            m.reflective.intensity = 0.15
        }
        // 体积感着色器：深度衰减（深处更暗更饱和）+ 液面高光环
        // + 弯月面亮带。默认高度 0…1.6，LiquidHandle.configure
        // 时按容器真实内壁重嵌（只在配置时换串，不逐帧重编译）
        ChemShaderKit.applyLiquid(m, baseY: 0, topY: 1.6)
        return m
    }

    /// 表盘/数显自发光材质：贴图同时作 diffuse 与 emission，
    /// 暖色背光 + 中心辉光/边缘压暗（着色器）+ 玻璃盖清漆，
    /// 暗场里表盘自己发光可读，亮部刚好越过 Bloom 阈值起辉
    static func displayMaterial(texture: UIImage,
                                emissionIntensity: CGFloat = 0.85,
                                warm: Bool = true) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = texture
        m.roughness.contents = 0.22
        m.metalness.contents = 0
        m.emission.contents = texture
        m.emission.intensity = emissionIntensity
        m.clearCoat.contents = 1.0
        m.clearCoatRoughness.contents = 0.08
        m.readsFromDepthBuffer = true
        m.writesToDepthBuffer = true
        ChemShaderKit.applyDisplay(m, warm: warm)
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
        var fillLight: SCNNode
        var rimLight: SCNNode
        var accentLight: SCNNode    // 场景点光（火焰暖光/电子辉光等）
        var preset: ChemLightingPreset
    }

    /// 舞台背景贴图：纵向深海渐变 + 中央微辉光 + 底部暗角，营造景深。
    /// 辉光色/强度/中心高按场景预设（电化学偏青、加热偏橙……），
    /// 512² 一次生成缓存复用，macOS 大屏拉伸为平滑渐变不崩不糊边。
    static func stageBackgroundTexture(_ preset: ChemLightingPreset) -> UIImage {
        let key = "stage-bg-\(preset.backgroundHex)-\(preset.glowHex)"
            + "-\(preset.glowAlpha)-\(preset.glowCenterY)"
        return LabelKit.texture(key, size: CGSize(width: 512, height: 512)) { ctx, size in
            let colors = [uiColor(0x0B3642).cgColor,
                          uiColor(preset.backgroundHex).cgColor,
                          uiColor(0x02090D).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: colors, locations: [0, 0.55, 1]) {
                ctx.drawLinearGradient(grad, start: .zero,
                                       end: CGPoint(x: 0, y: size.height),
                                       options: [])
            }
            let glowColor = uiColor(preset.glowHex)
            let glow = [glowColor.withAlphaComponent(preset.glowAlpha).cgColor,
                        glowColor.withAlphaComponent(0).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: glow, locations: [0, 1]) {
                let center = CGPoint(x: size.width * 0.5,
                                     y: size.height * preset.glowCenterY)
                ctx.drawRadialGradient(grad, startCenter: center, startRadius: 0,
                                       endCenter: center,
                                       endRadius: size.width * 0.62, options: [])
            }
        }
    }

    /// 逐场景调光入口：preset 决定三点光/点光/IBL/背景辉光/雾效/
    /// 曝光/Bloom/暗角/阴影全部参数（数据表见 ChemLightingPreset）。
    /// 红线不变：阴影图 ≤1024、采样 ≤8、HDR/Bloom 随发热/低功耗
    /// 降档关闭、帧率与 MSAA 在 configure 里封顶 60fps/2x。
    /// 全部为 SceneKit 跨端 API（iOS/macOS Catalyst 同源同参数），
    /// 雾效/辉光按世界距离而非屏幕像素，大屏窗口不放大不崩。
    static func makeStage(worldOffsetY: Double = 0.25,
                          preset: ChemLightingPreset = .bench) -> Stage {
        let p = preset
        let scene = SCNScene()
        if let env = environmentImage {
            scene.lightingEnvironment.contents = env
            scene.lightingEnvironment.intensity = p.iblIntensity
        }
        // CG 舞台背景：深海渐变 + 中央微辉光（景深感），IBL 只负责照明反射
        scene.background.contents = stageBackgroundTexture(p)
        scene.fogColor = uiColor(p.fogHex)
        scene.fogStartDistance = p.fogStart
        scene.fogEndDistance = p.fogEnd
        scene.fogDensityExponent = p.fogExponent
        let world = SCNNode()
        world.position = v3(0, worldOffsetY, 0)
        scene.rootNode.addChildNode(world)

        // 相机：HDR + Bloom + 暗角 + 曝光（色调映射近似）。
        // Bloom 阈值抬到只让自发光（电子/火焰/表盘/导线）起辉，
        // 玻璃高光不糊成白雾；曝光略压保暗场舞台层次
        let camera = SCNCamera()
        camera.fieldOfView = 40
        camera.zNear = 0.1
        camera.zFar = 80
        camera.wantsHDR = RenderSettings.shared.hdrEnabled
        camera.exposureOffset = p.exposureOffset
        camera.minimumExposure = -0.7
        // 白曝光修复: HDR 自动曝光上限原+1.2EV, 暗场舞台被
        // 自动抬亮裁切高光(skyline 深色 albedo 不显, 玻璃/
        // 液体直接白团)。封顶+0.35EV, 曝光只由预设决定。
        camera.maximumExposure = 0.35
        camera.bloomIntensity = RenderSettings.shared.hdrEnabled
            ? p.bloomIntensity : 0
        camera.bloomThreshold = p.bloomThreshold
        camera.bloomBlurRadius = p.bloomBlurRadius
        camera.vignettingIntensity = p.vignetteIntensity
        camera.vignettingPower = p.vignettePower
        let cameraNode = SCNNode()
        cameraNode.camera = camera
        cameraNode.position = v3(4.4, 3.4, 10.4)
        cameraNode.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(cameraNode)

        // 主光：暖白方向光 + shadow map（唯一投影光，防多阴影发热）
        let key = SCNLight()
        key.type = .directional
        key.intensity = p.keyIntensity
        key.color = uiColor(p.keyHex)
        key.castsShadow = RenderSettings.shared.effectiveShadows
        key.shadowMode = .deferred
        let shadowSize = min(RenderSettings.shared.shadowMapSize, 1024)
        key.shadowMapSize = CGSize(width: shadowSize, height: shadowSize)
        key.shadowRadius = p.shadowRadius
        key.shadowBias = 0.004
        key.shadowSampleCount = 8  // 封顶 8 采样，柔和靠半径不靠采样堆
        key.shadowColor = UIColor(white: 0, alpha: p.shadowAlpha)
        key.orthographicScale = p.shadowOrthoScale
        key.zNear = 1
        key.zFar = 40
        let keyNode = SCNNode()
        keyNode.light = key
        keyNode.position = v3(p.keyPosition)
        keyNode.look(at: SCNVector3(0, -0.4, 0))
        scene.rootNode.addChildNode(keyNode)

        // 补光（冷色，无阴影，压暗保暗场）+ 轮廓光（勾玻璃/电极边）
        let fill = SCNLight()
        fill.type = .directional
        fill.intensity = p.fillIntensity
        fill.color = uiColor(p.fillHex)
        let fillNode = SCNNode()
        fillNode.light = fill
        fillNode.position = v3(p.fillPosition)
        fillNode.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(fillNode)

        let rim = SCNLight()
        rim.type = .directional
        rim.intensity = p.rimIntensity
        rim.color = uiColor(p.rimHex)
        let rimNode = SCNNode()
        rimNode.light = rim
        rimNode.position = v3(p.rimPosition)
        rimNode.look(at: SCNVector3(0, 0.4, 0))
        scene.rootNode.addChildNode(rimNode)

        // 场景点光（无阴影）：加热火焰暖光 / 电化学电子辉光 /
        // 台面微反弹。衰减封顶 8.5 世界单位，不照亮背景墙抢戏
        let accent = SCNLight()
        accent.type = .omni
        accent.intensity = p.accentIntensity
        accent.color = uiColor(p.accentHex)
        accent.attenuationStartDistance = 0.5
        accent.attenuationEndDistance = 8.5
        accent.castsShadow = false
        let accentNode = SCNNode()
        accentNode.light = accent
        accentNode.position = v3(p.accentPosition)
        scene.rootNode.addChildNode(accentNode)

        // 无环境图时用弱环境光兜底，避免 PBR 全黑
        if environmentImage == nil {
            let amb = SCNLight()
            amb.type = .ambient
            amb.intensity = 220
            amb.color = uiColor(0xCFE8EC)
            let ambNode = SCNNode()
            ambNode.light = amb
            scene.rootNode.addChildNode(ambNode)
        }
        return Stage(scene: scene, world: world, cameraNode: cameraNode,
                     keyLight: keyNode, fillLight: fillNode,
                     rimLight: rimNode, accentLight: accentNode, preset: p)
    }

    static func configure(_ view: SCNView, stage: Stage, interactive: Bool,
                          antialiasing: SCNAntialiasingMode = .multisampling2X) {
        view.scene = stage.scene
        view.pointOfView = stage.cameraNode
        // 鼠标 orbit（Mac Catalyst）：allowsCameraControl 在 Mac 上即
        // 鼠标拖拽旋转 / 滚轮缩放 / Option 拖拽平移，与触摸同一入口；
        // orbitTurntable + inertia 两端一致，帧率/MSAA 红线见下方钳制。
        view.allowsCameraControl = interactive
        view.autoenablesDefaultLighting = false
        // 红线硬封顶：MSAA ≤2x（调用方传 4x 也压回 2x）、60fps
        let aaCap = RenderSettings.shared.antialiasingCap
        _ = antialiasing
        view.antialiasingMode = aaCap >= 2 ? .multisampling2X : .none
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

// MARK: - 定制着色器（慢工线 B：逐场景调光 + 材质/着色器）
//
// 全部走 SCNMaterial.shaderModifiers（SceneKit 跨端 API，iOS 与
// macOS Catalyst 同源同效果，无 iOS 专有 API）。设计约束：
//  · 常量直接嵌进着色器字符串，不用 #pragma arguments uniform——
//    材质模板被 clone() 大量复制，嵌常量保证副本参数不丢、不回零
//    （uniform 值经 KVC 存储，复制语义不可靠，丢了玻璃会全透消失）。
//  · 只用 .geometry（传局部坐标/法线 varying）与 .surface
//    （改 diffuse/emission/roughness）两个入口，变量均为 SceneKit
//    文档化字段（_geometry.position/normal、_surface.normal/view/
//    diffuse/emission/roughness/diffuseTexcoord）。
//  · 每像素只做少量 pow/sin，无纹理采样新增、无循环，60fps 预算内；
//    设备 critical 发烫时 RenderSettings.shaderEffectsEnabled=false，
//    新建材质不再挂着色器（画质切换/发烫恢复后清缓存重建）。
//  · 不改渲染分层与深度策略：玻璃/液体仍单面剔除、读深度不写深度，
//    着色器只整形颜色与 alpha，透视叠加顺序不变。

enum ChemShaderKit {
    private static var enabled: Bool {
        RenderSettings.shared.shaderEffectsEnabled
    }
    /// 常量格式化：固定小数点，保证 GLSL 字面量合法（1 → "1.0000"）
    private static func f(_ v: Double) -> String {
        String(format: "%.4f", v)
    }
    private static func vec3(_ hex: UInt32, scale: Double = 1) -> String {
        let r = Double((hex >> 16) & 0xFF) / 255 * scale
        let g = Double((hex >> 8) & 0xFF) / 255 * scale
        let b = Double(hex & 0xFF) / 255 * scale
        return "vec3(\(f(r)), \(f(g)), \(f(b)))"
    }

    // MARK: 玻璃（Fresnel 边缘高光 / 双层壁 / 环境条形反射 / 透射近似）

    enum GlassWall { case front, back }

    /// 玻璃着色器。variant: glass / frosted_glass / amber_glass /
    /// mercury_red（汞柱近不透明，只给弱边缘不整形 alpha）。
    /// wall: 前壁亮而锐、后壁冷而暗——双层壁纵深靠明暗色温差，
    /// 中心 alpha 低（透射感：看清溶液内离子）、边缘 alpha 高
    /// （壁厚/轮廓），另加两条假摄影棚柔光箱条形反射模拟环境。
    static func applyGlass(_ m: SCNMaterial, variant: String,
                           wall: GlassWall) {
        guard enabled else { return }
        // (边缘辉光强度, 中心 alpha 系数, 边缘 alpha 系数,
        //  条形反射强度, 边缘色, 厚壁染色)
        let spec: (rim: Double, center: Double, edge: Double,
                   strip: Double, rimHex: UInt32, tintHex: UInt32)
        switch (variant, wall) {
        case ("frosted_glass", .front):
            spec = (0.10, 0.88, 1.45, 0.05, 0xB9D6DE, 0x8FA8B0)
        case ("frosted_glass", .back):
            spec = (0.06, 0.80, 1.25, 0.03, 0x9FC2CC, 0x7E9AA4)
        case ("amber_glass", .front):
            spec = (0.20, 0.55, 2.10, 0.12, 0xD9A55E, 0x8A4A12)
        case ("amber_glass", .back):
            spec = (0.12, 0.45, 1.70, 0.07, 0xB98548, 0x6B330B)
        case ("mercury_red", _):
            spec = (0.10, 1.00, 1.00, 0.12, 0xFF9A8A, 0xC70D0B)
        case (_, .back):
            spec = (0.12, 0.40, 1.90, 0.07, 0x7FB2C4, 0x5E8291)
        default:  // glass 前壁
            spec = (0.22, 0.50, 2.20, 0.14, 0x9CC8D8, 0x7FA8B8)
        }
        let surface = """
        #pragma body
        vec3 chemN = normalize(_surface.normal);
        vec3 chemV = normalize(_surface.view);
        float chemNdv = clamp(dot(chemN, chemV), 0.0, 1.0);
        float chemFres = pow(1.0 - chemNdv, 3.0);
        float chemFresSoft = pow(1.0 - chemNdv, 1.6);
        vec3 chemRefl = reflect(-chemV, chemN);
        float chemStrip = pow(clamp(dot(chemRefl,
            normalize(vec3(-0.45, 0.55, 0.70))), 0.0, 1.0), 24.0);
        float chemStrip2 = pow(clamp(dot(chemRefl,
            normalize(vec3(0.65, 0.25, 0.55))), 0.0, 1.0), 48.0);
        _surface.emission.rgb += \(vec3(spec.rimHex)) * chemFres
            * \(f(spec.rim))
            + vec3(0.85, 0.97, 1.0)
            * (chemStrip * \(f(spec.strip))
               + chemStrip2 * \(f(spec.strip * 0.6)));
        _surface.diffuse.rgb = mix(_surface.diffuse.rgb,
            \(vec3(spec.tintHex)), chemFresSoft * 0.35);
        _surface.diffuse.a = clamp(_surface.diffuse.a
            * mix(\(f(spec.center)), \(f(spec.edge)), chemFresSoft),
            0.0, 1.0);
        _surface.roughness = clamp(_surface.roughness
            + chemFres * 0.04, 0.02, 1.0);
        """
        m.shaderModifiers = [.surface: surface]
    }

    // MARK: 液体体积感（深度衰减 / 液面高光环 / 弯月面）

    /// 液体着色器。baseY/topY 为容器内壁底/满液面局部高度，
    /// 嵌常量（LiquidHandle.configure 时按真实内壁重挂，逐帧
    /// setFill 不换串不重编译）。深度衰减：深处更暗、更饱和、
    /// 略更不透明；液面（法线朝上）给 Fresnel 高光环；弯月面
    /// 倾斜带给亮带，模拟表面张力爬壁的反光圈。
    static func applyLiquid(_ m: SCNMaterial, baseY: Double, topY: Double) {
        guard enabled else { return }
        let span = max(topY - baseY, 0.05)
        let geometry = """
        #pragma declaration
        varying float chemLocalY;
        varying vec3 chemLocalNormal;
        #pragma body
        chemLocalY = _geometry.position.y;
        chemLocalNormal = _geometry.normal;
        """
        let surface = """
        #pragma declaration
        varying float chemLocalY;
        varying vec3 chemLocalNormal;
        #pragma body
        float chemH = clamp((chemLocalY - \(f(baseY))) / \(f(span)),
                            0.0, 1.0);
        vec3 chemBase = _surface.diffuse.rgb;
        float chemLuma = dot(chemBase, vec3(0.299, 0.587, 0.114));
        vec3 chemDeep = mix(vec3(chemLuma), chemBase, 1.55) * 0.60;
        vec3 chemShallow = mix(vec3(chemLuma), chemBase, 1.18) * 0.92;
        _surface.diffuse.rgb = mix(chemDeep, chemShallow,
                                   pow(chemH, 0.75));
        _surface.diffuse.a = clamp(_surface.diffuse.a
            * mix(1.12, 0.94, chemH), 0.0, 1.0);
        vec3 chemN = normalize(_surface.normal);
        vec3 chemV = normalize(_surface.view);
        float chemFres = pow(1.0 - clamp(dot(chemN, chemV), 0.0, 1.0),
                             2.4);
        float chemUp = clamp(normalize(chemLocalNormal).y, 0.0, 1.0);
        float chemSurface = smoothstep(0.82, 0.97, chemUp);
        float chemMeniscus = smoothstep(0.22, 0.60, chemUp)
            * (1.0 - smoothstep(0.82, 0.97, chemUp))
            * smoothstep(0.55, 0.92, chemH);
        _surface.emission.rgb += chemBase
            * (chemSurface * (0.08 + chemFres * 0.25)
               + chemMeniscus * 0.30)
            + vec3(0.75, 0.85, 0.90)
            * (chemSurface * chemFres * 0.10
               + chemMeniscus * chemFres * 0.08);
        _surface.roughness = clamp(_surface.roughness
            - chemSurface * 0.03, 0.02, 1.0);
        """
        m.shaderModifiers = [.geometry: geometry, .surface: surface]
    }

    // MARK: 金属电极（拉丝 / 各向异性感条形高光）

    /// 拉丝金属着色器：沿局部 X 的细密竖纹调制粗糙度与高光，
    /// 条形反射被细纹打碎拉长，近似各向异性（SceneKit PBR 无
    /// 原生 anisotropy 通道）；边缘 Fresnel 用本体色回亮，
    /// 铜/锌/钢在暗场里靠高光形状而非仅靠颜色区分。
    static func applyBrushedMetal(_ m: SCNMaterial, strength: Double) {
        // 停用：与金属通道贴图组合渲染品红（见 material() 注），
        // 金属质感改由标量 PBR + 环境反射承担，不再挂着色器
        return
        let geometry = """
        #pragma declaration
        varying vec3 chemLocalPos;
        #pragma body
        chemLocalPos = _geometry.position.xyz;
        """
        let surface = """
        #pragma declaration
        varying vec3 chemLocalPos;
        #pragma body
        float chemGrain = sin(chemLocalPos.x * 190.0
            + sin(chemLocalPos.y * 7.0) * 1.6) * 0.5 + 0.5;
        float chemGrain2 = sin(chemLocalPos.x * 47.0
            + chemLocalPos.y * 3.0) * 0.5 + 0.5;
        _surface.roughness = clamp(_surface.roughness
            + (chemGrain - 0.5) * \(f(0.13 * strength))
            + (chemGrain2 - 0.5) * \(f(0.07 * strength)),
            0.05, 1.0);
        vec3 chemN = normalize(_surface.normal);
        vec3 chemV = normalize(_surface.view);
        float chemFres = pow(1.0 - clamp(dot(chemN, chemV), 0.0, 1.0),
                             3.0);
        vec3 chemRefl = reflect(-chemV, chemN);
        float chemStrip = pow(clamp(dot(chemRefl,
            normalize(vec3(-0.40, 0.62, 0.68))), 0.0, 1.0), 18.0);
        _surface.emission.rgb += _surface.diffuse.rgb
            * (chemFres * \(f(0.20 * strength))
               + chemStrip * \(f(0.34 * strength))
               * (0.55 + chemGrain * 0.65));
        """
        m.shaderModifiers = [.geometry: geometry, .surface: surface]
    }

    // MARK: 表盘 / 数显自发光

    /// 表盘背光着色器：中心暖辉光、边缘压暗（LCD/表盘玻璃罩
    /// 的光衰减），配合 emission 贴图与清漆盖，暗场可读且
    /// 亮部越过 Bloom 阈值。warm=false 时为冷色数显（天平/pH）。
    static func applyDisplay(_ m: SCNMaterial, warm: Bool) {
        guard enabled else { return }
        let glow = warm ? "vec3(1.0, 0.72, 0.42)" : "vec3(0.45, 0.95, 0.90)"
        let surface = """
        #pragma body
        vec2 chemUV = _surface.diffuseTexcoord - vec2(0.5);
        float chemCenter = clamp(1.0 - dot(chemUV, chemUV) * 2.6,
                                 0.0, 1.0);
        _surface.emission.rgb *= 0.82 + chemCenter * 0.38;
        _surface.emission.rgb += \(glow) * chemCenter * 0.055;
        _surface.diffuse.rgb *= 0.90 + chemCenter * 0.16;
        """
        m.shaderModifiers = [.surface: surface]
    }
}

// MARK: - 逐场景光照预设（调光数据表）
//
// 暗场舞台基调：暖主光（右上）+ 冷补光（左前，压暗）+ 青绿轮廓光
// （后方勾边）+ 场景点光 + 低 IBL + 中央微辉光背景 + 雾效景深。
// 每原型一套：电化学（青冷+电子辉光）、气体（补光抬高看气泡）、
// 加热（暖橙点光+Bloom 强）、滴定（亮而中性保读数）、分离/萃取、
// 速率/平衡/量热、分子晶体（小场景近雾）、微观钻进、工业（宽幅
// 阴影覆盖+远雾）。数值即调光结论，改光只改本表不散落各场景。

struct ChemLightingPreset {
    var keyIntensity: CGFloat
    var keyHex: UInt32
    var keyPosition: Vec3
    var fillIntensity: CGFloat
    var fillHex: UInt32
    var fillPosition: Vec3
    var rimIntensity: CGFloat
    var rimHex: UInt32
    var rimPosition: Vec3
    var accentIntensity: CGFloat
    var accentHex: UInt32
    var accentPosition: Vec3
    var iblIntensity: CGFloat
    var backgroundHex: UInt32
    var glowHex: UInt32
    var glowAlpha: CGFloat
    var glowCenterY: CGFloat
    var fogHex: UInt32
    var fogStart: CGFloat
    var fogEnd: CGFloat
    var fogExponent: CGFloat
    var exposureOffset: CGFloat
    var bloomIntensity: CGFloat
    var bloomThreshold: CGFloat
    var bloomBlurRadius: CGFloat
    var vignetteIntensity: CGFloat
    var vignettePower: CGFloat
    var shadowRadius: CGFloat
    var shadowAlpha: CGFloat
    var shadowOrthoScale: CGFloat

    /// 通用实验台（默认）：暗场三点光基准档
    static let bench = ChemLightingPreset(
        keyIntensity: 1050, keyHex: 0xFFF1DC,
        keyPosition: Vec3(x: 6.5, y: 9.5, z: 6.0),
        fillIntensity: 139, fillHex: 0xBFE8FF,
        fillPosition: Vec3(x: -7, y: 3.5, z: 4.5),
        rimIntensity: 475, rimHex: 0x9FF5E2,
        rimPosition: Vec3(x: -2.5, y: 5.5, z: -8),
        accentIntensity: 6, accentHex: 0xFFD9A8,
        accentPosition: Vec3(x: 0, y: 0.6, z: 2.2),
        iblIntensity: 0.37, backgroundHex: 0x06222A,
        glowHex: 0x1AD9B2, glowAlpha: 0.18, glowCenterY: 0.42,
        fogHex: 0x04161C, fogStart: 13, fogEnd: 30, fogExponent: 1.6,
        exposureOffset: -0.28, bloomIntensity: 0.20,
        bloomThreshold: 0.86, bloomBlurRadius: 6,
        vignetteIntensity: 0.42, vignettePower: 0.62,
        shadowRadius: 7, shadowAlpha: 0.55, shadowOrthoScale: 6.0)

    /// 电化学：冷青舞台，表盘暖光与电子辉光成对比，轮廓光最强
    /// 勾电极板边，点光模拟外电路辉光
    static let electrochemistry = ChemLightingPreset(
        keyIntensity: 991, keyHex: 0xFFF4E2,
        keyPosition: Vec3(x: 6.0, y: 9.0, z: 6.5),
        fillIntensity: 112, fillHex: 0xA8DCFF,
        fillPosition: Vec3(x: -7, y: 3.0, z: 4.5),
        rimIntensity: 590, rimHex: 0x7DF0DC,
        rimPosition: Vec3(x: -3.0, y: 6.0, z: -8),
        accentIntensity: 15, accentHex: 0xFFB84D,
        accentPosition: Vec3(x: 0, y: 1.0, z: 1.8),
        iblIntensity: 0.33, backgroundHex: 0x052028,
        glowHex: 0x14C8DC, glowAlpha: 0.20, glowCenterY: 0.40,
        fogHex: 0x03141A, fogStart: 13, fogEnd: 29, fogExponent: 1.7,
        exposureOffset: -0.31, bloomIntensity: 0.24,
        bloomThreshold: 0.86, bloomBlurRadius: 6,
        vignetteIntensity: 0.46, vignettePower: 0.66,
        shadowRadius: 7, shadowAlpha: 0.58, shadowOrthoScale: 6.0)

    /// 气体制备/收集：补光与 IBL 抬高，气泡与导管内气体分子
    /// 在暗部也读得清，辉光偏绿呼应气体氛围
    static let gas = ChemLightingPreset(
        keyIntensity: 1025, keyHex: 0xFFF6E4,
        keyPosition: Vec3(x: 6.5, y: 9.5, z: 6.0),
        fillIntensity: 225, fillHex: 0xCFF2E4,
        fillPosition: Vec3(x: -7, y: 4.0, z: 5.0),
        rimIntensity: 518, rimHex: 0xA8F5C8,
        rimPosition: Vec3(x: -2.5, y: 5.5, z: -8),
        accentIntensity: 8, accentHex: 0xD8FFD0,
        accentPosition: Vec3(x: 0, y: 1.2, z: 2.0),
        iblIntensity: 0.42, backgroundHex: 0x06241E,
        glowHex: 0x2AD98A, glowAlpha: 0.18, glowCenterY: 0.42,
        fogHex: 0x041A14, fogStart: 13.5, fogEnd: 31, fogExponent: 1.5,
        exposureOffset: -0.23, bloomIntensity: 0.19,
        bloomThreshold: 0.88, bloomBlurRadius: 6,
        vignetteIntensity: 0.38, vignettePower: 0.58,
        shadowRadius: 7, shadowAlpha: 0.52, shadowOrthoScale: 6.0)

    /// 加热/焰色：主光压暗转暖，橙色点光贴台面模拟火焰照亮
    /// 器壁，Bloom 阈值最低让火焰/焰芯起辉，暗角最重聚光
    static let heating = ChemLightingPreset(
        keyIntensity: 857, keyHex: 0xFFE8C8,
        keyPosition: Vec3(x: 6.5, y: 9.0, z: 6.0),
        fillIntensity: 98, fillHex: 0xB8D8F0,
        fillPosition: Vec3(x: -7, y: 3.5, z: 4.5),
        rimIntensity: 403, rimHex: 0xFFD9A8,
        rimPosition: Vec3(x: -2.5, y: 5.0, z: -8),
        accentIntensity: 30, accentHex: 0xFF9A3C,
        accentPosition: Vec3(x: 0, y: -0.4, z: 1.6),
        iblIntensity: 0.29, backgroundHex: 0x1E1408,
        glowHex: 0xF59E0B, glowAlpha: 0.19, glowCenterY: 0.48,
        fogHex: 0x140E06, fogStart: 12.5, fogEnd: 28, fogExponent: 1.7,
        exposureOffset: -0.33, bloomIntensity: 0.24,
        bloomThreshold: 0.86, bloomBlurRadius: 6,
        vignetteIntensity: 0.50, vignettePower: 0.70,
        shadowRadius: 8, shadowAlpha: 0.60, shadowOrthoScale: 6.0)

    /// 滴定/定量：全场最亮最中性，刻度与弯月面读数优先，
    /// Bloom/暗角压到最低不干扰终点变色判断
    static let titration = ChemLightingPreset(
        keyIntensity: 1159, keyHex: 0xFFFBF2,
        keyPosition: Vec3(x: 6.0, y: 10.0, z: 6.5),
        fillIntensity: 285, fillHex: 0xD8F0FF,
        fillPosition: Vec3(x: -7, y: 4.5, z: 5.5),
        rimIntensity: 374, rimHex: 0xB8F0E4,
        rimPosition: Vec3(x: -2.5, y: 5.5, z: -8),
        accentIntensity: 8, accentHex: 0xFFF2D8,
        accentPosition: Vec3(x: 0, y: 1.4, z: 2.4),
        iblIntensity: 0.49, backgroundHex: 0x0A2A30,
        glowHex: 0x3AD9C8, glowAlpha: 0.14, glowCenterY: 0.42,
        fogHex: 0x06202A, fogStart: 14.5, fogEnd: 33, fogExponent: 1.4,
        exposureOffset: -0.13, bloomIntensity: 0.11,
        bloomThreshold: 0.92, bloomBlurRadius: 6,
        vignetteIntensity: 0.28, vignettePower: 0.50,
        shadowRadius: 6, shadowAlpha: 0.48, shadowOrthoScale: 6.0)

    /// 分离/萃取/蒸馏/胶体：青绿轮廓突出分层界面与冷凝管
    static let separation = ChemLightingPreset(
        keyIntensity: 1008, keyHex: 0xFFF2DE,
        keyPosition: Vec3(x: 6.5, y: 9.5, z: 6.0),
        fillIntensity: 165, fillHex: 0xBFE8FF,
        fillPosition: Vec3(x: -7, y: 3.5, z: 4.5),
        rimIntensity: 562, rimHex: 0x6EE7D8,
        rimPosition: Vec3(x: -3.0, y: 6.0, z: -8),
        accentIntensity: 9, accentHex: 0xA8F0DC,
        accentPosition: Vec3(x: 0, y: 0.8, z: 2.0),
        iblIntensity: 0.37, backgroundHex: 0x06222A,
        glowHex: 0x14B8A6, glowAlpha: 0.19, glowCenterY: 0.42,
        fogHex: 0x04161C, fogStart: 13, fogEnd: 30, fogExponent: 1.6,
        exposureOffset: -0.27, bloomIntensity: 0.19,
        bloomThreshold: 0.87, bloomBlurRadius: 6,
        vignetteIntensity: 0.42, vignettePower: 0.62,
        shadowRadius: 7, shadowAlpha: 0.55, shadowOrthoScale: 6.0)

    /// 速率/平衡/量热：琥珀与青对比，温度/颜色变化读数优先
    static let equilibrium = ChemLightingPreset(
        keyIntensity: 1016, keyHex: 0xFFF0D8,
        keyPosition: Vec3(x: 6.5, y: 9.5, z: 6.0),
        fillIntensity: 158, fillHex: 0xC4E4FF,
        fillPosition: Vec3(x: -7, y: 3.5, z: 4.5),
        rimIntensity: 490, rimHex: 0xFFC98A,
        rimPosition: Vec3(x: -2.5, y: 5.5, z: -8),
        accentIntensity: 12, accentHex: 0xFFB84D,
        accentPosition: Vec3(x: 0, y: 0.8, z: 2.0),
        iblIntensity: 0.35, backgroundHex: 0x14202A,
        glowHex: 0xF59E0B, glowAlpha: 0.16, glowCenterY: 0.44,
        fogHex: 0x0A161E, fogStart: 13, fogEnd: 30, fogExponent: 1.6,
        exposureOffset: -0.27, bloomIntensity: 0.20,
        bloomThreshold: 0.86, bloomBlurRadius: 6,
        vignetteIntensity: 0.42, vignettePower: 0.62,
        shadowRadius: 7, shadowAlpha: 0.55, shadowOrthoScale: 6.0)

    /// 分子/晶体：小场景近距离，雾效拉近只压背景，阴影覆盖
    /// 收小换精度（仍 ≤1024），轮廓光勾球棍/晶胞棱边
    static let molecule = ChemLightingPreset(
        keyIntensity: 1092, keyHex: 0xFFF4E4,
        keyPosition: Vec3(x: 5.0, y: 7.5, z: 5.5),
        fillIntensity: 180, fillHex: 0xBFE8FF,
        fillPosition: Vec3(x: -6, y: 3.0, z: 4.5),
        rimIntensity: 547, rimHex: 0x9FF5E2,
        rimPosition: Vec3(x: -2.0, y: 4.5, z: -7),
        accentIntensity: 5, accentHex: 0xFFE1A8,
        accentPosition: Vec3(x: 0, y: 0.5, z: 2.0),
        iblIntensity: 0.41, backgroundHex: 0x05202A,
        glowHex: 0x1AD9B2, glowAlpha: 0.22, glowCenterY: 0.44,
        fogHex: 0x03141A, fogStart: 9, fogEnd: 22, fogExponent: 1.8,
        exposureOffset: -0.25, bloomIntensity: 0.19,
        bloomThreshold: 0.88, bloomBlurRadius: 6,
        vignetteIntensity: 0.46, vignettePower: 0.66,
        shadowRadius: 6, shadowAlpha: 0.55, shadowOrthoScale: 3.6)

    /// 微观钻进：身份离子/电极表面特写，点光贴近溶液区，
    /// Bloom 让离子标签与电子辉光起晕，雾只压远景玻璃
    static let micro = ChemLightingPreset(
        keyIntensity: 974, keyHex: 0xFFF2DE,
        keyPosition: Vec3(x: 6.0, y: 9.0, z: 6.5),
        fillIntensity: 150, fillHex: 0xA8DCFF,
        fillPosition: Vec3(x: -7, y: 3.5, z: 4.5),
        rimIntensity: 576, rimHex: 0x7DF0DC,
        rimPosition: Vec3(x: -3.0, y: 6.0, z: -8),
        accentIntensity: 13, accentHex: 0x6EE7D8,
        accentPosition: Vec3(x: 0, y: 0.6, z: 2.0),
        iblIntensity: 0.34, backgroundHex: 0x052028,
        glowHex: 0x14C8DC, glowAlpha: 0.20, glowCenterY: 0.42,
        fogHex: 0x03141A, fogStart: 12, fogEnd: 28, fogExponent: 1.7,
        exposureOffset: -0.29, bloomIntensity: 0.24,
        bloomThreshold: 0.86, bloomBlurRadius: 6,
        vignetteIntensity: 0.46, vignettePower: 0.66,
        shadowRadius: 7, shadowAlpha: 0.58, shadowOrthoScale: 5.2)

    /// 工业全过程：宽幅流水线，阴影覆盖放宽（图仍 1024），
    /// 雾效拉远让远端装置渐隐出纵深，相机横移不穿雾墙
    static let industrial = ChemLightingPreset(
        keyIntensity: 1042, keyHex: 0xFFF1DC,
        keyPosition: Vec3(x: 7.0, y: 10.0, z: 6.5),
        fillIntensity: 172, fillHex: 0xBFE8FF,
        fillPosition: Vec3(x: -8, y: 4.0, z: 5.0),
        rimIntensity: 504, rimHex: 0x9FF5E2,
        rimPosition: Vec3(x: -3.0, y: 6.0, z: -9),
        accentIntensity: 10, accentHex: 0xFFD9A8,
        accentPosition: Vec3(x: 0, y: 1.6, z: 2.6),
        iblIntensity: 0.35, backgroundHex: 0x06222A,
        glowHex: 0x1AD9B2, glowAlpha: 0.17, glowCenterY: 0.40,
        fogHex: 0x04161C, fogStart: 16, fogEnd: 38, fogExponent: 1.5,
        exposureOffset: -0.27, bloomIntensity: 0.20,
        bloomThreshold: 0.86, bloomBlurRadius: 6,
        vignetteIntensity: 0.40, vignettePower: 0.60,
        shadowRadius: 7, shadowAlpha: 0.55, shadowOrthoScale: 9.0)

    /// 实验模板/分类 → 预设（逐场景调光分发，唯一映射处）
    static func forExperiment(template: String, category: String,
                              heating: Bool) -> ChemLightingPreset {
        if category.contains("电化学") { return .electrochemistry }
        switch template {
        case "gasPrep": return .gas
        case "heating", "flame": return .heating
        case "titration", "calorimetry": return .titration
        case "separation", "extraction", "distillation":
            return .separation
        case "rate", "equilibrium": return .equilibrium
        default: return heating ? .heating : .bench
        }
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
        // 标签牌透明层策略：双面（billboard 薄片）、读深度（被电极
        // 等不透明物正确遮挡）、不写深度；order=label 最上层，
        // 罩在玻璃前壁之上保证身份可读
        Chem3D.applyTransparentPolicy(mat, doubleSided: true)
        let n = NodeKit.node(GeoCache.plane(w, h), mat, at: Vec3(x: 0, y: 0, z: 0),
                             castShadow: false)
        n.constraints = [SCNBillboardConstraint()]
        ChemRenderLayer.label.apply(to: n)
        return n
    }
    static func plateMaterial(_ text: String, active: Bool) -> SCNMaterial {
        let (img, _) = plate(text, active: active)
        let mat = SCNMaterial()
        mat.lightingModel = .constant
        mat.diffuse.contents = img
        mat.transparency = 0.96
        Chem3D.applyTransparentPolicy(mat, doubleSided: true)
        return mat
    }
}

// MARK: - 粒子系统工厂
// 现象粒子（火焰/气泡/沉淀…）走 SCNParticleSystem，出生率已按
// RenderSettings.particleScale 缩放；宿主节点 order 应为
// ChemRenderLayer.phenomenon（溶液内气泡可用 liquidSurface）。
// 身份离子球不用本工厂（无身份/拖尾/定向轨迹），见文件末尾 ionField。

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

// MARK: - 身份离子球系统（溶液内定向迁移 / 微观世界共用）
//
// 参考标准：暗场 + 玻璃真透视 + 溶液内带身份标签的离子球定向迁移。
// 与 ParticleKit 的区别：每颗球有固定身份配色、标签牌、定向拖尾与
// 化学语义轨迹（向阴极/向阳极/溶解/沉淀/气体上升/扩散/电子沿导线/
// 反应汇聚），相位驱动，支持暂停/冻结/反向（充放电反接整体掉头）。
//
// 用法：
//   let field = Chem3D.ionField(
//       specs: [IonSpec(label: "Zn²⁺", count: 10, trajectory: .dissolve),
//               IonSpec(label: "SO₄²⁻", count: 10, trajectory: .toAnode),
//               IonSpec(label: "e⁻", count: 9, trajectory: .electronWire)],
//       region: IonRegion(center: Vec3(x: 0, y: 0, z: 0),
//                         halfExtents: Vec3(x: 1.65, y: 1.15, z: 0.8)))
//   world.addChildNode(field.node)
//   // 场景 tick 里：field.update(dt: dt)；或 field.startAutoDrive()
//   // 反接：field.setReversed(true)；冻结讲解：field.freeze()
//
// 坐标约定：region 局部坐标，阴极在 +x 侧、阳极在 -x 侧（与既有
// 微观场景 toCathode 左→右一致）；电子导线在 region 上方弧线。
// 宏观烧杯内使用时传 radiusScale ≈ 0.3~0.4 缩小球径。

/// 离子轨迹类型（rawValue 与 diy-lab.json 的 trajectory 字符串一致，
/// 既有数据可直接 IonTrajectory(raw:) 映射）
enum IonTrajectory: String, CaseIterable {
    case toCathode     // 阳离子向阴极（-x → +x）
    case toAnode       // 阴离子向阳极（+x → -x）
    case dissolve      // 负极溶解：自阳极表面脱离扩散入溶液
    case precipitate   // 沉淀：自上而下沉降汇聚
    case gasUp         // 气体上升：自下而上、体积胀大
    case diffuse       // 扩散/溶剂分子无规则游走
    case electronWire  // 电子沿外电路导线弧线迁移
    case react         // 反应汇聚：两侧粒子向中心相遇

    /// 容错解析：数据层字符串/中文别名 → 轨迹，未知回退 diffuse
    init(raw: String) {
        switch raw {
        case "toCathode", "cathode", "向阴极": self = .toCathode
        case "toAnode", "anode", "向阳极": self = .toAnode
        case "dissolve", "溶解": self = .dissolve
        case "precipitate", "沉淀": self = .precipitate
        case "gasUp", "gas", "气体上升": self = .gasUp
        case "electronWire", "electron", "电子导线": self = .electronWire
        case "react", "反应": self = .react
        default: self = .diffuse
        }
    }

    /// 相位速率（每秒走完整条轨迹的比例，沿用既有微观场景手感）
    var speedFactor: Double {
        switch self {
        case .electronWire: return 0.17
        case .toCathode, .toAnode: return 0.115
        case .gasUp: return 0.15
        case .diffuse: return 0.075
        case .dissolve, .precipitate, .react: return 0.10
        }
    }
    /// 端点淡入淡出（溶解/沉降/产气/反应不硬跳）
    var needsEndpointFade: Bool {
        switch self {
        case .dissolve, .precipitate, .gasUp, .react: return true
        case .toCathode, .toAnode, .diffuse, .electronWire: return false
        }
    }
}

/// 离子身份（固定配色/球径/发光，全 App 一致，学生靠颜色认离子）
struct IonIdentity {
    var hex: UInt32
    var radius: Double       // 基准球径（微观场景尺度，宏观靠 radiusScale 缩）
    var emission: CGFloat    // 自发光强度（暗场中身份可辨；电子最亮）
    var metalness: CGFloat
    var isElectron: Bool
    var isWater: Bool        // H2O 红白双球简化
}

/// 一种离子的投放规格
struct IonSpec {
    var label: String                 // 身份标签，如 Zn²⁺ / SO₄²⁻ / e⁻
    var count: Int                    // 请求颗数（超预算按比例削减）
    var trajectory: IonTrajectory
    var colorHex: UInt32? = nil       // 覆盖固定配色（数据层 colorHex 优先时传）
    var radius: Double? = nil         // 覆盖基准球径
    var labeledCount: Int = 3         // 带身份标签牌的颗数（每种前 N 个）
    var speed: Double = 1             // 本种粒子速率倍率

    init(label: String, count: Int = 8, trajectory: IonTrajectory = .diffuse,
         colorHex: UInt32? = nil, radius: Double? = nil,
         labeledCount: Int = 3, speed: Double = 1) {
        self.label = label
        self.count = count
        self.trajectory = trajectory
        self.colorHex = colorHex
        self.radius = radius
        self.labeledCount = labeledCount
        self.speed = speed
    }
    /// 数据层便捷构造：trajectory 字符串 + "#F59E0B" 式颜色串
    init(label: String, count: Int = 8, trajectoryRaw: String,
         colorHexString: String? = nil, labeledCount: Int = 3) {
        self.init(label: label, count: count,
                  trajectory: IonTrajectory(raw: trajectoryRaw),
                  colorHex: colorHexString.flatMap(Chem3D.parseHexColor),
                  labeledCount: labeledCount)
    }
}

/// 离子活动区域（溶液体积的包围盒，局部坐标；node 置于 center）
struct IonRegion {
    var center: Vec3
    var halfExtents: Vec3             // (半宽 x, 半高 y, 半深 z)
    var wireLift: Double? = nil       // 电子导线弧高（默认半高×0.55）

    init(center: Vec3, halfExtents: Vec3, wireLift: Double? = nil) {
        self.center = center
        self.halfExtents = halfExtents
        self.wireLift = wireLift
    }
    init(center: Vec3, halfWidth: Double, halfHeight: Double,
         halfDepth: Double, wireLift: Double? = nil) {
        self.init(center: center,
                  halfExtents: Vec3(x: halfWidth, y: halfHeight, z: halfDepth),
                  wireLift: wireLift)
    }
}

extension Chem3D {
    /// "#F59E0B" / "F59E0B" → 0xF59E0B（数据层颜色串解析）
    static func parseHexColor(_ raw: String) -> UInt32? {
        let s = raw.trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: "#", with: "")
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        return v
    }

    /// 标签归一化：Unicode 上下标/电荷 → 平文键
    /// （Zn²⁺→Zn2+、SO₄²⁻→SO42-、e⁻→e-、SO4^2-→SO42-、[Cu(NH3)4]2+ 去括号）
    static func normalizedIonLabel(_ label: String) -> String {
        var out = ""
        for ch in label {
            switch ch {
            case "⁰", "₀": out.append("0")
            case "¹", "₁": out.append("1")
            case "²", "₂": out.append("2")
            case "³", "₃": out.append("3")
            case "⁴", "₄": out.append("4")
            case "⁵", "₅": out.append("5")
            case "⁶", "₆": out.append("6")
            case "⁷", "₇": out.append("7")
            case "⁸", "₈": out.append("8")
            case "⁹", "₉": out.append("9")
            case "⁺": out.append("+")
            case "⁻", "−", "–": out.append("-")
            case " ", "^", "[", "]", "(", ")", "·": continue
            default: out.append(ch)
            }
        }
        return out
    }

    /// 固定离子身份表（颜色全 App 锁定，勿随场景漂移）：
    /// H+红 OH-蓝紫 SO4²-紫 Cu2+蓝 Zn2+灰蓝 Cl-绿 Na+/K+紫 NO3-橙
    /// Ag+银 Fe2+浅绿 Fe3+棕黄 e-琥珀发光 CO3²-天蓝 MnO4-紫红
    /// Cr2O7²-橙 S2-黄 I-深紫 Br-棕 …未知标签按哈希取调色板（确定性）。
    static func ionIdentity(forLabel label: String) -> IonIdentity {
        // (hex, 半径, emission, metalness)
        let table: [String: (UInt32, Double, CGFloat, CGFloat)] = [
            "H+": (0xEF4444, 0.11, 0.50, 0), "OH-": (0x6366F1, 0.14, 0.45, 0),
            "SO42-": (0xA855F7, 0.19, 0.40, 0), "Cu2+": (0x2563EB, 0.15, 0.45, 0),
            "Zn2+": (0x7C93AD, 0.15, 0.40, 0.25), "Cl-": (0x22C55E, 0.17, 0.40, 0),
            "Na+": (0x8B5CF6, 0.14, 0.40, 0), "K+": (0xA78BFA, 0.16, 0.40, 0),
            "NO3-": (0xF97316, 0.18, 0.40, 0), "Ag+": (0xE5E7EB, 0.15, 0.35, 0.85),
            "Fe2+": (0x86EFAC, 0.15, 0.40, 0), "Fe3+": (0xB45309, 0.15, 0.40, 0),
            "CO32-": (0x38BDF8, 0.19, 0.40, 0), "HCO3-": (0x7DD3FC, 0.18, 0.40, 0),
            "Ba2+": (0xA3E635, 0.17, 0.40, 0), "Ca2+": (0xF1F5F9, 0.16, 0.35, 0),
            "Al3+": (0xC0C8D4, 0.13, 0.35, 0.30), "NH4+": (0xFACC15, 0.17, 0.40, 0),
            "MnO4-": (0xD946EF, 0.19, 0.50, 0), "Cr2O72-": (0xEA580C, 0.20, 0.45, 0),
            "S2-": (0xFDE047, 0.17, 0.40, 0), "I-": (0x6D28D9, 0.19, 0.40, 0),
            "Br-": (0x92400E, 0.18, 0.40, 0), "Mg2+": (0xE2E8F0, 0.14, 0.35, 0),
            "Pb2+": (0x94A3B8, 0.17, 0.35, 0.30), "Cr3+": (0x16A34A, 0.14, 0.40, 0),
            "Ni2+": (0x34D399, 0.14, 0.40, 0), "Co2+": (0xF472B6, 0.14, 0.40, 0),
            "Sn2+": (0xA8A29E, 0.16, 0.35, 0.30), "Hg2+": (0xD4D4D8, 0.16, 0.35, 0.40),
            "F-": (0xA7F3D0, 0.13, 0.40, 0), "O2-": (0xF87171, 0.14, 0.40, 0),
            "SO32-": (0xC084FC, 0.18, 0.40, 0), "HSO4-": (0xB794F6, 0.18, 0.40, 0),
            "PO43-": (0xFB923C, 0.19, 0.40, 0), "CH3COO-": (0xFBBF24, 0.19, 0.40, 0),
            "C2O42-": (0x2DD4BF, 0.19, 0.40, 0), "SCN-": (0xF43F5E, 0.18, 0.40, 0),
            "H2O": (0xEF4444, 0.15, 0.35, 0), "H2": (0xF8FAFC, 0.12, 0.35, 0),
            "O2": (0xF87171, 0.13, 0.40, 0), "CO2": (0x94A3B8, 0.15, 0.35, 0),
            "NH3": (0x60A5FA, 0.15, 0.40, 0), "Cl2": (0xA3E635, 0.15, 0.40, 0),
            "Br2": (0x7C2D12, 0.16, 0.40, 0), "I2": (0x581C87, 0.17, 0.40, 0),
            "SO2": (0xFDE68A, 0.16, 0.40, 0), "NO2": (0xB45309, 0.15, 0.40, 0),
            "H2S": (0xFDE047, 0.15, 0.40, 0), "CH4": (0xE7E5E4, 0.15, 0.35, 0),
            "CO": (0xD6D3D1, 0.14, 0.35, 0), "NO": (0x93C5FD, 0.14, 0.40, 0),
            "H2O2": (0xFBCFE8, 0.15, 0.40, 0),
            "阳离子": (0xF59E0B, 0.15, 0.45, 0), "阴离子": (0x38BDF8, 0.16, 0.45, 0),
            "金属离子": (0x7C93AD, 0.15, 0.40, 0.25),
        ]
        let key = normalizedIonLabel(label)
        if key == "e-" || key == "电子" {
            return IonIdentity(hex: amberHex, radius: 0.09, emission: 1.25,
                               metalness: 0, isElectron: true, isWater: false)
        }
        if let hit = table[key] {
            return IonIdentity(hex: hit.0, radius: hit.1, emission: hit.2,
                               metalness: hit.3, isElectron: false,
                               isWater: key == "H2O")
        }
        // 未知身份：确定性哈希调色板（同标签永远同色，不随机漂移）
        let palette: [UInt32] = [0x38BDF8, 0xF59E0B, 0x34D399, 0xF472B6,
                                 0xA78BFA, 0xFB923C, 0x2DD4BF, 0xFACC15]
        let hash = key.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return IonIdentity(hex: palette[abs(hash) % palette.count], radius: 0.15,
                           emission: 0.40, metalness: 0,
                           isElectron: false, isWater: false)
    }

    /// 身份离子球 PBR 材质（同种共享一实例）：高光 + 清漆 + 轻微
    /// 自发光；不透明写深度（order=ion），被电极正确遮挡、罩在
    /// 玻璃后壁之上、被液体层罩一层溶液色后仍可辨。
    static func ionMaterial(_ identity: IonIdentity,
                            colorOverride: UInt32? = nil) -> SCNMaterial {
        let hex = colorOverride ?? identity.hex
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = uiColor(hex)
        m.roughness.contents = 0.18
        m.metalness.contents = identity.metalness
        m.emission.contents = uiColor(hex)
        m.emission.intensity = identity.emission
        m.clearCoat.contents = 1.0
        m.clearCoatRoughness.contents = 0.08
        if identity.metalness > 0.5, let env = environmentImage {
            m.reflective.contents = env
            m.reflective.intensity = 0.7
        }
        applyOpaquePolicy(m)
        return m
    }

    /// 场景级离子预算上限（颗）：96 × particleScale（已含画质档/
    /// 低功耗/发热降档），下限 12 保身份可读。
    /// 参考：精细 96 / 均衡 77 / 流畅 53 / 低功耗 34 /
    /// 均衡+发烫serious 46 / 均衡+critical 31 / 低功耗+critical 13。
    static var ionBudgetCap: Int {
        max(12, Int((96 * RenderSettings.shared.particleScale).rounded()))
    }
    /// 每颗拖尾残影数：常态 4 级渐隐，降档 2 级，极限 1 级
    static var ionTrailCount: Int {
        let s = RenderSettings.shared.particleScale
        return s >= 0.5 ? 4 : (s >= 0.3 ? 2 : 1)
    }
    /// 全场标签牌上限（防标签糊成一片；每种默认前 3 个带牌）
    static var ionLabelCap: Int { 24 }
}

/// 身份离子场控制句柄：持有节点树，相位驱动全部粒子。
/// 场景 tick 调用 update(dt:)；或 startAutoDrive() 自驱动。
/// 暂停/冻结/反向（充放电反接）/变速均只改相位推进，不重建节点。
final class IonFieldHandle {
    let node = SCNNode()
    let region: IonRegion
    private(set) var requestedCount = 0   // 调用方请求总颗数
    private(set) var particleCount = 0    // 预算削减后实际颗数
    private(set) var budgetCap = 0        // 本次生效预算上限
    private(set) var labelCount = 0       // 实际标签牌数
    private(set) var phase: Double = 0    // 全局相位（秒等效量）
    private(set) var isPaused = false
    private(set) var isReversed = false   // 反接：全部流向掉头
    var speed: Double = 1                 // 全局速率倍率

    private struct Particle {
        var spec: IonSpec
        var node: SCNNode
        var trail: [SCNNode]
        var seed: Double
        var offset: Double
    }
    private var particles: [Particle] = []
    private var autoDriving = false
    private var lastElapsed: CGFloat = 0

    init(specs: [IonSpec], region: IonRegion, radiusScale: Double = 1,
         labelHeight: Double? = nil, budgetCap: Int? = nil) {
        self.region = region
        node.position = v3(region.center)
        node.name = "ionField"
        let cap = max(1, budgetCap ?? Chem3D.ionBudgetCap)
        self.budgetCap = cap
        requestedCount = specs.reduce(0) { $0 + max($1.count, 0) }
        let counts = Self.distributedCounts(
            requested: specs.map { max($0.count, 0) }, cap: cap)
        let trailCount = Chem3D.ionTrailCount
        var labelsLeft = Chem3D.ionLabelCap
        for (specIndex, spec) in specs.enumerated() {
            let count = counts[specIndex]
            guard count > 0 else { continue }
            let identity = Chem3D.ionIdentity(forLabel: spec.label)
            let radius = (spec.radius ?? identity.radius) * radiusScale
            let geo = GeoCache.sphere(radius: radius, segments: 28)
            let mat = Chem3D.ionMaterial(identity, colorOverride: spec.colorHex)
            // 拖尾材质：constant 常亮 + 透明层策略（读深度不写深度），
            // 渐隐靠每级残影 node.opacity
            let trailMat = SCNMaterial()
            trailMat.lightingModel = .constant
            trailMat.diffuse.contents = uiColor(spec.colorHex ?? identity.hex)
            Chem3D.applyTransparentPolicy(trailMat)
            for copy in 0..<count {
                let seed = Double(specIndex * 17 + copy * 7 + 3) * 0.618
                let ball = NodeKit.node(geo, mat, at: Vec3(x: 0, y: 0, z: 0),
                                        castShadow: false)
                ChemRenderLayer.ion.apply(to: ball)
                if identity.isWater {
                    // H2O 红白双球简化：红氧球 + 白氢帽
                    let capNode = NodeKit.node(
                        GeoCache.sphere(radius: radius * 0.55, segments: 20),
                        Chem3D.ionMaterial(IonIdentity(
                            hex: 0xF8FAFC, radius: radius * 0.55,
                            emission: 0.30, metalness: 0,
                            isElectron: false, isWater: false)),
                        at: Vec3(x: radius * 0.62, y: radius * 0.62, z: 0),
                        castShadow: false)
                    ChemRenderLayer.ion.apply(to: capNode)
                    ball.addChildNode(capNode)
                }
                if copy < spec.labeledCount, labelsLeft > 0,
                   !spec.label.isEmpty {
                    labelsLeft -= 1
                    labelCount += 1
                    let h = labelHeight ?? max(radius * 1.35, 0.13)
                    let tag = LabelKit.plateNode(
                        spec.label, active: identity.isElectron, height: h)
                    tag.position = v3(0, radius + h * 0.62, 0)
                    ball.addChildNode(tag)
                }
                node.addChildNode(ball)
                var trail: [SCNNode] = []
                for k in 0..<trailCount {
                    let ghost = NodeKit.node(geo, trailMat,
                                             at: Vec3(x: 0, y: 0, z: 0),
                                             castShadow: false)
                    let s = 0.78 - Double(k) * 0.16
                    ghost.scale = v3(s, s, s)
                    ghost.opacity = CGFloat(0.34 - Double(k) * 0.08)
                    ChemRenderLayer.ionTrail.apply(to: ghost)
                    node.addChildNode(ghost)
                    trail.append(ghost)
                }
                particles.append(Particle(
                    spec: spec, node: ball, trail: trail, seed: seed,
                    offset: Double(copy) / Double(count)
                        + Double(specIndex) * 0.13))
            }
        }
        particleCount = particles.count
        layout()
    }

    /// 超预算按比例削减：每种至少保留 1 颗（种类数 ≤ 上限时），
    /// 余数按小数部分大者优先补齐，总数严格 ≤ cap。
    static func distributedCounts(requested: [Int], cap: Int) -> [Int] {
        let total = requested.reduce(0, +)
        guard total > cap, total > 0 else { return requested }
        let exact = requested.map { Double($0) * Double(cap) / Double(total) }
        var counts = exact.map { Int($0.rounded(.down)) }
        let active = requested.filter { $0 > 0 }.count
        if active <= cap {
            for i in counts.indices where requested[i] > 0 && counts[i] == 0 {
                counts[i] = 1
            }
        }
        // 先削超额（从颗数最多者削，保住每种至少 1 颗）
        while counts.reduce(0, +) > cap {
            guard let i = counts.indices.max(by: { counts[$0] < counts[$1] }),
                  counts[i] > 1 else { break }
            counts[i] -= 1
        }
        // 再补余数（小数部分大者优先）
        let order = counts.indices.sorted {
            (exact[$0] - Double(counts[$0])) > (exact[$1] - Double(counts[$1]))
        }
        var cursor = 0
        while counts.reduce(0, +) < cap, !order.isEmpty {
            counts[order[cursor % order.count]] += 1
            cursor += 1
        }
        return counts
    }

    // MARK: 驱动与控制

    /// 场景 tick 调用（dt 秒）。暂停时只刷新布局不推进相位。
    func update(dt: Double) {
        if !isPaused {
            phase += dt * speed * (isReversed ? -1 : 1)
        }
        layout()
    }
    func setPaused(_ paused: Bool) {
        isPaused = paused
        layout()
    }
    /// 冻结讲解：暂停并（可选）跳到指定相位定格
    func freeze(atPhase frozenPhase: Double? = nil) {
        if let frozenPhase { phase = frozenPhase }
        isPaused = true
        layout()
    }
    func resume() { isPaused = false }
    /// 充放电反接：全部轨迹流向整体掉头（相位反向推进）
    func setReversed(_ reversed: Bool) { isReversed = reversed }

    /// 自驱动（无场景 tick 时用）：SCNAction 每帧回调推进相位。
    /// 节点离屏/场景暂停时动作随之暂停；与手动 update 二选一。
    func startAutoDrive() {
        guard !autoDriving else { return }
        autoDriving = true
        lastElapsed = 0
        let action = SCNAction.customAction(duration: 3600) { [weak self] _, elapsed in
            guard let self else { return }
            let dt = Double(elapsed - self.lastElapsed)
            self.lastElapsed = elapsed
            if dt > 0, dt < 0.25 { self.update(dt: dt) }
        }
        node.runAction(action, forKey: "ionAutoDrive")
    }
    func stopAutoDrive() {
        node.removeAction(forKey: "ionAutoDrive")
        autoDriving = false
    }

    // MARK: 轨迹（t ∈ [0,1) 循环，region 局部坐标）

    private func fract(_ v: Double) -> Double {
        let f = v.truncatingRemainder(dividingBy: 1)
        return f < 0 ? f + 1 : f
    }
    private func lane(_ seed: Double, _ salt: Double) -> Double {
        fract(seed * salt) * 2 - 1   // -1...1 确定性车道
    }

    private func position(spec: IonSpec, t: Double, seed: Double) -> Vec3 {
        let hx = max(region.halfExtents.x, 0.05)
        let hy = max(region.halfExtents.y, 0.05)
        let hz = max(region.halfExtents.z, 0.05)
        let laneY = lane(seed, 7.13) * hy * 0.82
        let laneZ = lane(seed, 3.71) * hz * 0.85
        let laneX = lane(seed, 5.37) * hx * 0.82
        let bob = hy * 0.07 * sin(t * 12 + seed * 6)
        switch spec.trajectory {
        case .toCathode:
            return Vec3(x: -hx + 2 * hx * t, y: laneY + bob,
                        z: laneZ * (1 - 0.35 * t))
        case .toAnode:
            return Vec3(x: hx - 2 * hx * t, y: laneY + bob,
                        z: laneZ * (1 - 0.35 * t))
        case .dissolve:
            let e = 1 - (1 - t) * (1 - t)
            return Vec3(x: -hx + (hx * 1.25 + laneX * 0.3) * e,
                        y: laneY * (1 - 0.35 * e) + bob * e,
                        z: laneZ * (0.7 + 0.3 * e))
        case .precipitate:
            let e = t * t * (3 - 2 * t)
            return Vec3(x: laneX * (1 - 0.25 * e),
                        y: hy - 2 * hy * e, z: laneZ * (1 - 0.25 * e))
        case .gasUp:
            return Vec3(x: laneX * 0.8 + hx * 0.08 * sin(t * 18 + seed * 9),
                        y: -hy + 2 * hy * t, z: laneZ)
        case .electronWire:
            let lift = region.wireLift ?? hy * 0.55
            return Vec3(x: -hx + 2 * hx * t,
                        y: hy + lift * sin(.pi * t), z: laneZ * 0.15)
        case .react:
            let side = lane(seed, 9.17) >= 0 ? 1.0 : -1.0
            let e = t * t * (3 - 2 * t)
            return Vec3(x: side * hx * (1 - e), y: laneY * (1 - 0.6 * e) + bob,
                        z: laneZ * (1 - e))
        case .diffuse:
            let a = 2 * Double.pi * (t + fract(seed))
            return Vec3(x: hx * 0.85 * sin(a),
                        y: hy * 0.72 * sin(a * 2 + seed),
                        z: hz * 0.85 * cos(a))
        }
    }

    private func layout() {
        let running = !isPaused
        for particle in particles {
            let rate = particle.spec.trajectory.speedFactor
                * particle.spec.speed
            let t = fract(phase * rate + particle.offset)
            particle.node.position = v3(position(spec: particle.spec, t: t,
                                                 seed: particle.seed))
            let fade = min(max(sin(.pi * min(max(t, 0.02), 0.98)), 0.15), 1)
            let needsFade = particle.spec.trajectory.needsEndpointFade
            particle.node.opacity = CGFloat(needsFade ? fade : 1)
            if particle.spec.trajectory == .gasUp {
                let s = 0.65 + 0.65 * t
                particle.node.scale = v3(s, s, s)
            } else if particle.spec.trajectory == .react {
                let s = 1 + 0.35 * sin(.pi * t)
                particle.node.scale = v3(s, s, s)
            }
            for (k, ghost) in particle.trail.enumerated() {
                let gt = fract(t - Double(k + 1) * 0.032)
                ghost.position = v3(position(spec: particle.spec, t: gt,
                                             seed: particle.seed))
                ghost.opacity = CGFloat((0.34 - Double(k) * 0.08)
                                        * (needsFade ? fade : 1)
                                        * (running ? 1 : 0.35))
            }
        }
    }
}

extension Chem3D {
    /// 构建身份离子场：返回控制句柄，handle.node 加入场景后
    /// tick 调 handle.update(dt:) 或 handle.startAutoDrive()。
    /// 颗数超场景预算（ionBudgetCap）时按比例削减、每种至少 1 颗；
    /// budgetCap 仅供特殊场景显式覆盖（仍建议不超 ionBudgetCap）。
    static func ionField(specs: [IonSpec], region: IonRegion,
                         radiusScale: Double = 1,
                         labelHeight: Double? = nil,
                         budgetCap: Int? = nil) -> IonFieldHandle {
        IonFieldHandle(specs: specs, region: region,
                       radiusScale: radiusScale, labelHeight: labelHeight,
                       budgetCap: budgetCap)
    }
}
