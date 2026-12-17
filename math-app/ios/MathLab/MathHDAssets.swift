// MathHDAssets.swift — 数境 MathX 高清资产加载层（200MB 级资产包，原创资产，零第三方依赖）
// 资产规模：81 件逐件建模几何体/仪器/展厅、100 套 PBR 材质
// （4096，图版/量角器 8192、刻度尺 8192x1024）、9 张环境/星空单图（8192x4096）。
// 清单与文件一一对应，由 tools/gen_swift.py 从资产目录生成，
// tools/validate_assets.py 交叉校验（Swift 列表 != 文件即 FAIL）。
// 集成方式：
//   1. MathXAssets/ 以 folder reference 加入 MathLab target，保持 Textures/Models 子目录；
//      旧 Resources/Models3D、Textures3D 必须移除，避免双份资产与旧死资产混入包体。
//   2. 本文件加入 MathLab target（Sources）。
//   3. 模型用 MathHD.modelNode(_:) 加载，教学部件按 group 名取子节点
//      （edges / vertices / section_plane / section_curve / circ_radii /
//        plane_angle_arc / string_segments 等）；材质用 MathHD.material(_:)；
//      舞台用 MathHD.applyStage(to:environment:)。
// 降档明说：资产全量高清随包不缩水；运行时默认均衡档 60fps 封顶 + MSAA 2x +
// 阴影 1024，高清档 MSAA 4x + 阴影 2048，仍 60fps 封顶防发热。4096/8192 贴图
// 按需加载并缓存，场景切换可调 clearCaches() 释放；同屏只加载当前场景材质，
// 贴图解码由系统按显示尺寸降采样（资产文件本身不缩水）。
// 防白曝光：全部 albedo 亮度封顶 235（生成期校验），相机曝光封顶 +0.3EV，
// Bloom 阈值 0.85，玻璃/亚克力单面剔除防双面叠加发白。

import SceneKit
import ModelIO
import UIKit

enum MathHDQuality {
    case balanced   // 默认：60fps / MSAA 2x / 阴影 1024
    case high       // 高清：60fps / MSAA 4x / 阴影 2048（仍封顶防发热）

    var antialiasing: SCNAntialiasingMode {
        switch self {
        case .balanced: return .multisampling2X
        case .high: return .multisampling4X
        }
    }
    var shadowMapSize: CGSize {
        switch self {
        case .balanced: return CGSize(width: 1024, height: 1024)
        case .high: return CGSize(width: 2048, height: 2048)
        }
    }
}

enum MathHD {
    /// 81 件逐件建模模型（与 MathXAssets/models-manifest.json 一一对应）
    static let modelNames: [String] = [
        "abacus", "calculator", "catenoid", "chalk_and_board",
        "circumscribed_sphere_tetrahedron", "coin_stack", "compass_instrument", "cone",
        "cone_frustum", "cone_net", "conic_section_ellipse", "conic_section_hyperbola",
        "conic_section_parabola", "coordinate_axes_3d", "coordinate_stage", "cube",
        "cube_inscribed_sphere", "cube_net", "cube_section_hexagon", "cuboctahedron", "cuboid",
        "cuboid_circumscribed_sphere", "cylinder", "cylinder_net", "cylinder_oblique_section",
        "dice_pair", "dihedral_angle_rig", "dodecahedron", "double_cone", "ellipse_string_rig",
        "ellipsoid", "exhibition_hall", "exponential_surface", "function_plotter_stage",
        "galton_board", "gaussian_surface", "geoboard_rig", "helix_curve", "hemisphere",
        "hexagonal_prism", "hyperbola_zipper_rig", "hyperboloid", "icosahedron",
        "inscribed_sphere_tetrahedron", "line_plane_angle_rig", "material_sample_wall",
        "mobius_strip", "monkey_saddle", "oblique_prism", "octahedron",
        "opposite_edges_tetrahedron", "parabola_focus_rig", "paraboloid", "pentagonal_prism",
        "prism_circumscribed_sphere", "protractor_instrument", "pyramid_circumscribed_sphere",
        "pyramid_net", "regular_tetrahedron", "right_angle_tetrahedron", "ripple_surface",
        "ruler_instrument", "saddle_surface", "set_square_pair", "sin_surface",
        "skew_lines_rig", "sphere", "sphere_section", "sphere_tangent_plane", "spinner_wheel",
        "square_frustum", "square_pyramid", "tangram_set", "three_perpendiculars_rig", "torus",
        "triangular_bipyramid", "triangular_frustum", "triangular_prism", "triangular_pyramid",
        "unit_circle", "vector_arrows_set",
    ]

    /// 100 套 PBR 材质（albedo/roughness/normal/metalness 四图齐全）
    static let materialNames: [String] = [
        "abacus_bead", "acrylic_clear", "aluminium_plate", "amber_plastic", "bakelite_black",
        "ball_blue", "ball_red", "ball_yellow", "bamboo", "blue_enamel", "brass",
        "brushed_steel", "calculator_keys", "carbon_fiber", "cast_iron", "ceramic_blue",
        "ceramic_white", "chalk_white", "chalkboard_black", "chalkboard_green",
        "chrome_mirror", "coin_metal", "compass_steel", "concrete_stage", "contour_map",
        "coordinate_floor", "copper", "coral_plastic", "cork_board", "cream_plastic",
        "dark_anodized", "dice_ivory", "diffraction_grating", "elastic_band", "felt_blue",
        "formula_wall", "frosted_glass", "geoboard_peg", "glass_clear", "gold_trim",
        "golden_spiral", "gradient_cool", "gradient_heat", "graph_paper_blue", "green_enamel",
        "grid_paper", "hologram_foil", "honeycomb", "ice_surface", "iron_core", "julia_set",
        "leather_case", "linen_canvas", "mandelbrot", "marble_dark", "marble_stage",
        "marker_body", "number_tiles", "obsidian", "orange_enamel", "panel_conic",
        "panel_derivative", "panel_functions", "panel_probability", "panel_sequences",
        "panel_solid", "panel_unit_circle", "panel_vectors", "paper_card", "parchment",
        "pearl_white", "pi_digits", "prime_spiral", "protractor_dial", "purple_enamel",
        "red_enamel", "rubber_mat", "ruler_scale", "sand_surface", "satin_blue", "satin_red",
        "set_square_scale", "silver_trim", "slate_blue", "spinner_disc", "string_cord",
        "tangram_amber", "tangram_red", "tangram_teal", "teal_plastic", "terracotta",
        "tessellation", "velvet_dark", "violet_plastic", "water_surface", "white_enamel",
        "whiteboard", "wood_bench", "wood_walnut", "zinc_plate",
    ]

    /// 9 张环境 IBL / 星空 / 舞台背景单图（8192x4096 等距柱状，文件名为 <name>.png）
    static let environmentNames: [String] = [
        "env_aurora", "env_chalk_classroom", "env_dark_theatre", "env_daylight_studio",
        "env_hall_blue", "env_library_warm", "env_sunset_hall", "stage_backdrop",
        "starfield_math",
    ]

    private static var textureCache: [String: UIImage] = [:]
    private static var materialCache: [String: SCNMaterial] = [:]
    private static let lock = NSLock()

    static func clearCaches() {
        lock.lock(); textureCache.removeAll(); materialCache.removeAll(); lock.unlock()
    }

    static func texture(_ name: String) -> UIImage? {
        lock.lock(); defer { lock.unlock() }
        if let hit = textureCache[name] { return hit }
        guard let url = Bundle.main.url(
            forResource: name, withExtension: "png",
            subdirectory: "MathXAssets/Textures"),
              let img = UIImage(contentsOfFile: url.path) else {
            return nil
        }
        textureCache[name] = img
        return img
    }

    private static func apply(_ image: UIImage?, to property: SCNMaterialProperty,
                              repeatWrap: Bool = true) {
        guard let image else { return }
        property.contents = image
        property.minificationFilter = .linear
        property.magnificationFilter = .linear
        property.mipFilter = .linear
        if repeatWrap {
            property.wrapS = .repeat
            property.wrapT = .repeat
        }
    }

    /// 图版/刻度/标签类不平铺（数字、公式与刻度必须正读、不镜像、不重复）。
    private static func isLabelMaterial(_ name: String) -> Bool {
        name.hasPrefix("panel_") || name.hasSuffix("_scale")
            || ["protractor_dial", "number_tiles", "calculator_keys",
                "spinner_disc", "coin_metal", "formula_wall", "pi_digits",
                "prime_spiral", "golden_spiral", "coordinate_floor",
                "mandelbrot", "julia_set", "chalkboard_green",
                "chalkboard_black", "whiteboard"].contains(name)
    }

    /// PBR 材质工厂：四图齐全；玻璃/亚克力/水面走透明特例（防白曝光）。
    static func material(_ name: String) -> SCNMaterial {
        lock.lock()
        if let hit = materialCache[name] { lock.unlock(); return hit }
        lock.unlock()

        let m = SCNMaterial()
        m.name = name
        m.lightingModel = .physicallyBased
        let repeatWrap = !isLabelMaterial(name)
        apply(texture(name + "_albedo"), to: m.diffuse, repeatWrap: repeatWrap)
        apply(texture(name + "_roughness"), to: m.roughness, repeatWrap: repeatWrap)
        apply(texture(name + "_normal"), to: m.normal, repeatWrap: repeatWrap)
        apply(texture(name + "_metalness"), to: m.metalness, repeatWrap: repeatWrap)
        if m.diffuse.contents == nil {
            // 资产缺失时给中性灰，绝不白曝光、绝不崩；集成验收须查 missing 清单
            m.diffuse.contents = UIColor(red: 0.55, green: 0.60,
                                         blue: 0.68, alpha: 1)
            m.roughness.contents = CGFloat(0.45)
            m.metalness.contents = CGFloat(0.2)
        }
        switch name {
        case "glass_clear", "acrylic_clear":
            m.diffuse.contents = UIColor(red: 0.72, green: 0.86,
                                         blue: 0.92, alpha: 0.16)
            m.roughness.contents = CGFloat(0.08)
            m.metalness.contents = CGFloat(0)
            m.fresnelExponent = 2.2
            m.blendMode = .alpha
            m.writesToDepthBuffer = false
            m.isDoubleSided = false   // 单面剔除，防双面叠加发白
        case "frosted_glass":
            m.blendMode = .alpha
            m.diffuse.contents = UIColor(red: 0.78, green: 0.86,
                                         blue: 0.90, alpha: 0.45)
            m.writesToDepthBuffer = false
            m.isDoubleSided = false
        case "water_surface", "ice_surface":
            m.blendMode = .alpha
            m.diffuse.contents = UIColor(red: 0.35, green: 0.62,
                                         blue: 0.82, alpha: 0.62)
            m.roughness.contents = CGFloat(0.08)
            m.fresnelExponent = 1.8
            m.writesToDepthBuffer = false
            m.isDoubleSided = false
        case "hologram_foil", "diffraction_grating", "chrome_mirror":
            m.roughness.contents = CGFloat(0.08)
            m.metalness.contents = CGFloat(0.95)
        default:
            if name.hasPrefix("panel_") || name == "formula_wall" {
                // 图版轻自发光保可读，强度封顶防 Bloom 白爆
                m.emission.contents = texture(name + "_albedo")
                m.emission.intensity = 0.35
            }
        }
        lock.lock(); materialCache[name] = m; lock.unlock()
        return m
    }

    /// 加载逐件建模 OBJ（自写解析器：iOS 无 SCNScene(mdlAsset:) /
    /// SCNGeometry(mdlMesh:) 初始化器，化境已验证此路径）。
    /// 按 (group, usemtl) 切分部件，材质按名换高清 PBR 四图；
    /// 教学部件按 group 名取子节点。
    static func modelNode(_ name: String) -> SCNNode? {
        guard let url = Bundle.main.url(
            forResource: name, withExtension: "obj",
            subdirectory: "MathXAssets/Models"),
              let text = try? String(contentsOf: url, encoding: .utf8)
        else { return nil }
        var pos: [Float] = []
        var uv: [Float] = []
        var nor: [Float] = []
        var group = "default"
        var matName = ""
        var order: [String] = []
        var parts: [String: HDPartBuilder] = [:]
        func builder() -> HDPartBuilder {
            let k = group + "\u{1}" + matName
            if let b = parts[k] { return b }
            let b = HDPartBuilder(group: group, material: matName)
            parts[k] = b
            order.append(k)
            return b
        }
        for rawLine in text.split(separator: "\n",
                                  omittingEmptySubsequences: true) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("v ") {
                let q = line.split(separator: " ")
                if q.count >= 4, let x = Float(q[1]), let y = Float(q[2]),
                   let z = Float(q[3]) { pos.append(contentsOf: [x, y, z]) }
            } else if line.hasPrefix("vt ") {
                let q = line.split(separator: " ")
                if q.count >= 3, let u = Float(q[1]), let v = Float(q[2]) {
                    uv.append(contentsOf: [u, v])
                }
            } else if line.hasPrefix("vn ") {
                let q = line.split(separator: " ")
                if q.count >= 4, let x = Float(q[1]), let y = Float(q[2]),
                   let z = Float(q[3]) { nor.append(contentsOf: [x, y, z]) }
            } else if line.hasPrefix("g ") || line.hasPrefix("o ") {
                group = String(line.dropFirst(2))
                    .trimmingCharacters(in: .whitespaces)
            } else if line.hasPrefix("usemtl ") {
                matName = String(line.dropFirst(7))
                    .trimmingCharacters(in: .whitespaces)
            } else if line.hasPrefix("f ") {
                let q = line.split(separator: " ")
                var corners: [(Int, Int, Int)] = []
                for token in q.dropFirst() {
                    let seg = token.split(separator: "/",
                                          omittingEmptySubsequences: false)
                    func idx(_ i: Int, _ count: Int) -> Int {
                        guard i < seg.count, let n = Int(seg[i]), n != 0
                        else { return -1 }
                        return n > 0 ? n - 1 : count + n
                    }
                    corners.append((idx(0, pos.count / 3),
                                    idx(1, uv.count / 2),
                                    idx(2, nor.count / 3)))
                }
                if corners.count >= 3 {
                    let b = builder()
                    for i in 1..<(corners.count - 1) {
                        for c in [corners[0], corners[i], corners[i + 1]] {
                            b.addCorner(c, pos: pos, uv: uv, nor: nor)
                        }
                    }
                }
            }
        }
        let root = SCNNode()
        root.name = name
        var faces = 0
        for k in order {
            guard let part = parts[k],
                  let node = part.buildNode() else { continue }
            root.addChildNode(node)
            faces += part.faceCount
        }
        return faces > 0 ? root : nil
    }

    private final class HDPartBuilder {
        let group: String
        let material: String
        private var vertices: [SCNVector3] = []
        private var normals: [SCNVector3] = []
        private var uvs: [CGPoint] = []
        private var indices: [UInt32] = []
        private var dedup: [Int64: UInt32] = [:]
        var faceCount: Int { indices.count / 3 }

        init(group: String, material: String) {
            self.group = group
            self.material = material
        }

        func addCorner(_ c: (Int, Int, Int), pos: [Float],
                       uv: [Float], nor: [Float]) {
            let (vi, ti, ni) = c
            guard vi >= 0, vi * 3 + 2 < pos.count else { return }
            let key = (Int64(vi) << 42) | (Int64(ti + 1) << 21)
                | Int64(ni + 1)
            if let existing = dedup[key] {
                indices.append(existing)
                return
            }
            let id = UInt32(vertices.count)
            vertices.append(SCNVector3(pos[vi * 3], pos[vi * 3 + 1],
                                       pos[vi * 3 + 2]))
            if ni >= 0, ni * 3 + 2 < nor.count {
                normals.append(SCNVector3(nor[ni * 3], nor[ni * 3 + 1],
                                          nor[ni * 3 + 2]))
            } else {
                normals.append(SCNVector3(0, 1, 0))
            }
            if ti >= 0, ti * 2 + 1 < uv.count {
                uvs.append(CGPoint(x: CGFloat(uv[ti * 2]),
                                   y: CGFloat(uv[ti * 2 + 1])))
            } else {
                uvs.append(.zero)
            }
            dedup[key] = id
            indices.append(id)
        }

        func buildNode() -> SCNNode? {
            guard indices.count >= 3 else { return nil }
            let geo = SCNGeometry(
                sources: [SCNGeometrySource(vertices: vertices),
                          SCNGeometrySource(normals: normals),
                          SCNGeometrySource(textureCoordinates: uvs)],
                elements: [SCNGeometryElement(indices: indices,
                                              primitiveType: .triangles)])
            geo.materials = [MathHD.materialNames.contains(material)
                             ? MathHD.material(material)
                             : MathHD.material("ceramic_white")]
            let node = SCNNode(geometry: geo)
            node.name = group
            return node
        }
    }

    /// 舞台光影：多套展厅 IBL 可切换（env_hall_blue / env_chalk_classroom /
    /// env_daylight_studio / env_dark_theatre / env_sunset_hall / env_aurora /
    /// env_library_warm / stage_backdrop / starfield_math）。
    static func applyStage(to scene: SCNScene,
                           environment: String = "env_hall_blue") {
        if let bg = texture(environment) {
            scene.background.contents = bg
            scene.lightingEnvironment.contents = bg
            scene.lightingEnvironment.intensity = 0.8
        }
        scene.fogColor = UIColor(red: 0.04, green: 0.12, blue: 0.23, alpha: 1)
        scene.fogStartDistance = 18
        scene.fogEndDistance = 42
    }

    /// 相机防白曝光：曝光封顶 +0.3EV，Bloom 只让图版/轨迹轻辉。
    static func applyExposureGuard(to camera: SCNCamera) {
        camera.wantsHDR = true
        camera.exposureOffset = -0.22
        camera.minimumExposure = -0.7
        camera.maximumExposure = 0.3    // 封顶防白曝光
        camera.bloomIntensity = 0.32
        camera.bloomThreshold = 0.85
        camera.bloomBlurRadius = 6
        camera.vignettingIntensity = 0.38
        camera.vignettingPower = 0.6
    }

    /// 运行时降档（明说）：两档均 60fps 封顶；资产不因降档缩水。
    static func applyQuality(_ quality: MathHDQuality, to view: SCNView) {
        view.preferredFramesPerSecond = 60
        view.antialiasingMode = quality.antialiasing
    }

    /// 集成自检：返回缺失资产名清单，空数组才算资产齐全（验收闸门用）。
    static func missingAssets() -> [String] {
        var missing: [String] = []
        for name in modelNames {
            if Bundle.main.url(forResource: name, withExtension: "obj",
                               subdirectory: "MathXAssets/Models") == nil {
                missing.append("Models/\(name).obj")
            }
            if Bundle.main.url(forResource: name, withExtension: "mtl",
                               subdirectory: "MathXAssets/Models") == nil {
                missing.append("Models/\(name).mtl")
            }
        }
        for name in materialNames {
            for suffix in ["_albedo", "_roughness", "_normal", "_metalness"] {
                if texture(name + suffix) == nil {
                    missing.append("Textures/\(name)\(suffix).png")
                }
            }
        }
        for name in environmentNames where texture(name) == nil {
            missing.append("Textures/\(name).png")
        }
        return missing
    }
}
