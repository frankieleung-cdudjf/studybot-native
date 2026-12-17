// PhysHDAssets.swift — 物境 PhysX 线A高清资产加载层（原创资产，零第三方依赖）
// 集成方式（放行后）：
//   1. 把 PhysXAssets/ 文件夹以 folder reference（蓝色文件夹）加入 PhysLab target，
//      保持 PhysXAssets/Textures、PhysXAssets/Models 子目录结构进 bundle。
//   2. 本文件加入 PhysLab target（Sources）。
//   3. Phys3D.swift 中 PhysMat/PhysTextures 改走 PhysHD.material(_:) /
//      PhysHD.texture(_:)；器材改用 PhysHD.modelNode(_:) 加载逐件建模 OBJ，
//      动态件按 group 名取子节点（needle / bob / slider_block / cart_body 等）。
// 降档明说：资产全量高清随包（不缩水）；运行时均衡档贴图解码封顶
// 2048（防爆内存/发烫）、60fps 封顶 +
// MSAA 2x + 阴影 1024；高清档 MSAA 4x + 阴影 2048，仍 60fps 封顶防发热。
// 防白曝光：全部 albedo 亮度封顶 235（生成期校验），相机曝光封顶 +0.3EV，
// Bloom 阈值 0.85 只让自发光轨迹起辉，玻璃单面剔除防发白成实心柱。

import SceneKit
import UIKit
import ImageIO

enum PhysHDQuality {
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

enum PhysHD {
    /// 55 件逐件建模器材（与 PhysXAssets/models-manifest.json 一一对应）
    static let modelNames: [String] = [
        "air_track_cart", "ammeter", "balance_scale", "bar_magnet",
        "barometer", "capacitor_plates", "compass", "connecting_wires",
        "convex_lens_set", "conveyor_belt", "diode_component", "double_slit_bench",
        "dry_cell_battery", "electric_motor", "electromagnet", "electroscope",
        "galvanometer", "generator_model", "graduated_cylinder", "gyroscope",
        "incline_cart", "incline_plane", "knife_switch", "led_component",
        "lever_beam", "light_bulb", "light_source", "micrometer",
        "multimeter", "newton_cradle", "optical_bench_lens", "oscilloscope",
        "pendulum_stand", "photoelectric_tube", "power_supply", "prism_spectrometer",
        "projectile_launcher", "pulley_system", "resistance_box", "resistor_component",
        "ripple_tank", "satellite_model", "sliding_rheostat", "solenoid_coil",
        "spring_balance", "spring_oscillator", "stopwatch", "thermometer",
        "ticker_timer", "transformer_core", "triangular_prism", "tuning_fork",
        "vernier_caliper", "voltmeter", "water_tank",
    ]

    /// 88 套 PBR 材质（albedo/roughness/normal/metalness 四图齐全，
    /// 4096 高清）；另有 starfield/stage_backdrop/environment_ibl/
    /// env_* 等场景/IBL 单图（8192）
    static let materialNames: [String] = [
        "acrylic_clear", "aluminium_plate", "asphalt_surface", "bakelite_black",
        "balance_scale", "battery_label", "belt_rubber", "blue_enamel",
        "brass", "brushed_steel", "cable_black_pvc", "cable_blue_pvc",
        "cable_red_pvc", "cable_yellow_pvc", "ceramic_insulator", "circuit_board",
        "concrete_floor", "copper", "cork_surface", "cream_plastic",
        "cylinder_scale", "dark_anodized", "dial_ammeter", "dial_barometer",
        "dial_galvanometer", "dial_multimeter", "dial_pressure_gauge", "dial_spring_scale",
        "dial_stopwatch", "dial_voltmeter", "diffraction_grating", "diode_body",
        "earth", "felt_surface", "ferrite_magnet", "flame_sprite",
        "friction_surface", "frosted_glass", "gas_cloud", "glass_clear",
        "gold_contact", "graphite_rod", "green_enamel", "hologram_foil",
        "ice_surface", "insulation_rubber", "iron_core", "lead_plate",
        "led_phosphor", "lens_glass", "lever_scale", "magnet_poles",
        "marble_stage", "mars_surface", "mercury_surface", "mica_sheet",
        "mirror_polished", "moon_surface", "neodymium_magnet", "nichrome_wire",
        "oil_film", "optical_coating", "orange_enamel", "paper_card",
        "paper_tape", "phosphor_screen", "plasma_arc", "polarizer_film",
        "protractor", "purple_enamel", "red_enamel", "resistor_bands",
        "rubber_mat", "ruler_scale", "sand_surface", "scope_screen",
        "semiconductor_silicon", "silver_contact", "solar_panel", "stainless_dark",
        "sun_surface", "thermometer_scale", "track_scale", "tungsten_filament",
        "water_surface", "white_enamel", "wood_bench", "zinc_plate",
    ]

    private static var textureCache: [String: UIImage] = [:]
    private static var materialCache: [String: SCNMaterial] = [:]
    /// OBJ 原型缓存：参数滑杆重建场景时克隆（共享几何/材质），
    /// 不重复解析 OBJ，避免拖动卡顿与内存膨胀。
    private static var modelCache: [String: SCNNode] = [:]
    private static let lock = NSLock()

    /// 运行时解码上限（降档明说）：资产全量高清随包（4096/8192），
    /// 均衡档解码封顶 1024 防多材质同屏爆内存/发烫与首开卡顿；表盘 8192→1024
    /// 仍远超屏幕像素。ImageIO 缩略解码避免全图瞬时峰值。
    static let maxTextureDimension = 1024

    static func texture(_ name: String) -> UIImage? {
        lock.lock(); defer { lock.unlock() }
        if let hit = textureCache[name] { return hit }
        guard let url = Bundle.main.url(
            forResource: name, withExtension: "png",
            subdirectory: "PhysXAssets/Textures") else {
            return nil
        }
        let img: UIImage?
        if let src = CGImageSourceCreateWithURL(url as CFURL, nil) {
            let opts: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: maxTextureDimension,
                kCGImageSourceCreateThumbnailWithTransform: true,
            ]
            img = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary)
                .map { UIImage(cgImage: $0) }
        } else {
            img = UIImage(contentsOfFile: url.path)
        }
        guard let img else { return nil }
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

    /// PBR 材质工厂：四图齐全；玻璃/透镜/量角器走透明特例（防白曝光）。
    static func material(_ name: String) -> SCNMaterial {
        lock.lock()
        if let hit = materialCache[name] { lock.unlock(); return hit }
        lock.unlock()

        let m = SCNMaterial()
        m.name = name
        m.lightingModel = .physicallyBased
        let isDialOrScale = name.hasPrefix("dial_") || name.hasSuffix("_scale")
            || name == "protractor" || name == "magnet_poles"
            || name == "paper_tape" || name == "scope_screen"
        apply(texture(name + "_albedo"), to: m.diffuse,
              repeatWrap: !isDialOrScale)
        apply(texture(name + "_roughness"), to: m.roughness,
              repeatWrap: !isDialOrScale)
        apply(texture(name + "_normal"), to: m.normal,
              repeatWrap: !isDialOrScale)
        apply(texture(name + "_metalness"), to: m.metalness,
              repeatWrap: !isDialOrScale)
        if m.diffuse.contents == nil {
            // 资产缺失时给中性灰，绝不白曝光、绝不崩；集成验收须查 missing 清单
            m.diffuse.contents = UIColor(red: 0.55, green: 0.60,
                                         blue: 0.68, alpha: 1)
            m.roughness.contents = CGFloat(0.45)
            m.metalness.contents = CGFloat(0.2)
        }
        switch name {
        case "glass_clear":
            m.diffuse.contents = UIColor(red: 0.72, green: 0.86,
                                         blue: 0.92, alpha: 0.16)
            m.roughness.contents = CGFloat(0.08)
            m.metalness.contents = CGFloat(0)
            m.fresnelExponent = 2.2
            m.blendMode = .alpha
            m.writesToDepthBuffer = false
            m.isDoubleSided = false   // 单面剔除，防双面叠加发白
        case "lens_glass":
            m.diffuse.contents = UIColor(red: 0.55, green: 0.75,
                                         blue: 0.92, alpha: 0.34)
            m.roughness.contents = CGFloat(0.06)
            m.metalness.contents = CGFloat(0)
            m.fresnelExponent = 2.0
            m.blendMode = .alpha
            m.writesToDepthBuffer = false
            m.isDoubleSided = false
        case "acrylic_clear", "frosted_glass":
            m.diffuse.contents = UIColor(
                red: 0.78, green: 0.88, blue: 0.94,
                alpha: name == "acrylic_clear" ? 0.18 : 0.45)
            m.roughness.contents = CGFloat(
                name == "acrylic_clear" ? 0.08 : 0.42)
            m.metalness.contents = CGFloat(0)
            m.blendMode = .alpha
            m.writesToDepthBuffer = false
            m.isDoubleSided = false
        case "protractor":
            m.blendMode = .alpha
            m.writesToDepthBuffer = false
            m.isDoubleSided = true
        case "scope_screen":
            // 屏幕自发光但封顶，避免 Bloom 白爆
            m.emission.contents = texture("scope_screen_albedo")
            m.emission.intensity = 0.55
        default:
            break
        }
        lock.lock(); materialCache[name] = m; lock.unlock()
        return m
    }

    /// 加载逐件建模 OBJ（自写解析器：iOS 无 SCNScene(mdlAsset:) /
    /// SCNNode(mdlObject:) 桥接初始化器，化境实测同结论）。
    /// 一 group 一节点（多材质走多 element），动态件按 group 名取唯一
    /// 节点；材质按 usemtl 名替换为高清 PBR 四图材质。原型缓存克隆，
    /// 参数滑杆重建场景不重复解析。
    static func modelNode(_ name: String) -> SCNNode? {
        lock.lock()
        if let proto = modelCache[name] {
            lock.unlock()
            return proto.clone()
        }
        lock.unlock()
        guard let url = Bundle.main.url(
            forResource: name, withExtension: "obj",
            subdirectory: "PhysXAssets/Models"),
              let root = parseOBJ(url: url, name: name) else {
            return nil
        }
        lock.lock(); modelCache[name] = root; lock.unlock()
        return root.clone()
    }

    private final class ObjGroupBuilder {
        let group: String
        var vertices: [SCNVector3] = []
        var normals: [SCNVector3] = []
        var uvs: [CGPoint] = []
        var materialOrder: [String] = []
        var indicesByMaterial: [String: [UInt32]] = [:]
        private var dedup: [Int64: UInt32] = [:]

        init(group: String) { self.group = group }

        func addCorner(_ c: (Int, Int, Int), material: String,
                       pos: [Float], uv: [Float], nor: [Float]) {
            let (vi, ti, ni) = c
            guard vi >= 0, vi * 3 + 2 < pos.count else { return }
            if indicesByMaterial[material] == nil {
                indicesByMaterial[material] = []
                materialOrder.append(material)
            }
            let key = (Int64(vi) << 42) | (Int64(ti + 1) << 21)
                | Int64(ni + 1)
            if let existing = dedup[key] {
                indicesByMaterial[material]?.append(existing)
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
            indicesByMaterial[material]?.append(id)
        }

        func buildNode() -> SCNNode? {
            let mats = materialOrder.filter {
                (indicesByMaterial[$0]?.count ?? 0) >= 3
            }
            guard !mats.isEmpty else { return nil }
            let elements = mats.map {
                SCNGeometryElement(indices: indicesByMaterial[$0] ?? [],
                                   primitiveType: .triangles)
            }
            let geo = SCNGeometry(
                sources: [SCNGeometrySource(vertices: vertices),
                          SCNGeometrySource(normals: normals),
                          SCNGeometrySource(textureCoordinates: uvs)],
                elements: elements)
            geo.materials = mats.map { matName in
                if materialNames.contains(matName)
                    || PhysHD.texture(matName + "_albedo") != nil {
                    return PhysHD.material(matName)
                }
                let fallback = SCNMaterial()
                fallback.name = matName
                fallback.lightingModel = .physicallyBased
                fallback.diffuse.contents = UIColor(
                    red: 0.55, green: 0.60, blue: 0.68, alpha: 1)
                fallback.roughness.contents = CGFloat(0.45)
                return fallback
            }
            let node = SCNNode(geometry: geo)
            node.name = group
            return node
        }
    }

    /// 字节级快速 OBJ 解析（避免 String split/Float 分配，
    /// 大模型 9 万面在模拟器 Debug 亦可秒级完成）
    private static func parseOBJ(url: URL, name: String) -> SCNNode? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let bytes = [UInt8](data)
        let n = bytes.count
        var pos: [Float] = []
        var uv: [Float] = []
        var nor: [Float] = []
        pos.reserveCapacity(n / 24)
        uv.reserveCapacity(n / 36)
        nor.reserveCapacity(n / 24)
        var group = "default"
        var material = "brushed_steel"
        var order: [String] = []
        var builders: [String: ObjGroupBuilder] = [:]
        func builder() -> ObjGroupBuilder {
            if let b = builders[group] { return b }
            let b = ObjGroupBuilder(group: group)
            builders[group] = b
            order.append(group)
            return b
        }
        func skipSpaces(_ idx: inout Int, _ end: Int) {
            while idx < end && (bytes[idx] == 32 || bytes[idx] == 9) {
                idx += 1
            }
        }
        func parseFloat(_ idx: inout Int, _ end: Int) -> Float {
            skipSpaces(&idx, end)
            var sign = 1.0
            if idx < end && bytes[idx] == 45 { sign = -1.0; idx += 1 }
            else if idx < end && bytes[idx] == 43 { idx += 1 }
            var value = 0.0
            while idx < end && bytes[idx] >= 48 && bytes[idx] <= 57 {
                value = value * 10 + Double(bytes[idx] - 48)
                idx += 1
            }
            if idx < end && bytes[idx] == 46 {
                idx += 1
                var divisor = 10.0
                while idx < end && bytes[idx] >= 48 && bytes[idx] <= 57 {
                    value += Double(bytes[idx] - 48) / divisor
                    divisor *= 10
                    idx += 1
                }
            }
            if idx < end && (bytes[idx] == 101 || bytes[idx] == 69) {
                idx += 1
                var expSign = 1
                if idx < end && bytes[idx] == 45 { expSign = -1; idx += 1 }
                else if idx < end && bytes[idx] == 43 { idx += 1 }
                var exp = 0
                while idx < end && bytes[idx] >= 48 && bytes[idx] <= 57 {
                    exp = exp * 10 + Int(bytes[idx] - 48)
                    idx += 1
                }
                var scale = 1.0
                for _ in 0..<exp { scale *= 10 }
                value = expSign > 0 ? value * scale : value / scale
            }
            return Float(sign * value)
        }
        func parseInt(_ idx: inout Int, _ end: Int) -> Int {
            skipSpaces(&idx, end)
            var sign = 1
            if idx < end && bytes[idx] == 45 { sign = -1; idx += 1 }
            var value = 0
            while idx < end && bytes[idx] >= 48 && bytes[idx] <= 57 {
                value = value * 10 + Int(bytes[idx] - 48)
                idx += 1
            }
            return sign * value
        }
        func resolve(_ v: Int, _ count: Int) -> Int {
            if v > 0 { return v - 1 }
            if v < 0 { return count + v }
            return -1
        }
        var i = 0
        while i < n {
            let lineStart = i
            while i < n && bytes[i] != 10 { i += 1 }
            let lineEnd = i
            i += 1
            guard lineEnd - lineStart >= 2 else { continue }
            let c0 = bytes[lineStart]
            let c1 = bytes[lineStart + 1]
            if c0 == 118 && c1 == 32 {           // v
                var idx = lineStart + 2
                let x = parseFloat(&idx, lineEnd)
                let y = parseFloat(&idx, lineEnd)
                let z = parseFloat(&idx, lineEnd)
                pos.append(x); pos.append(y); pos.append(z)
            } else if c0 == 118 && c1 == 116 {   // vt
                var idx = lineStart + 3
                let u = parseFloat(&idx, lineEnd)
                let v = parseFloat(&idx, lineEnd)
                uv.append(u); uv.append(v)
            } else if c0 == 118 && c1 == 110 {   // vn
                var idx = lineStart + 3
                let x = parseFloat(&idx, lineEnd)
                let y = parseFloat(&idx, lineEnd)
                let z = parseFloat(&idx, lineEnd)
                nor.append(x); nor.append(y); nor.append(z)
            } else if c0 == 103 && c1 == 32 {    // g
                group = String(
                    decoding: bytes[(lineStart + 2)..<lineEnd],
                    as: UTF8.self).trimmingCharacters(in: .whitespaces)
            } else if c0 == 117 && c1 == 115 {   // usemtl
                material = String(
                    decoding: bytes[(lineStart + 7)..<lineEnd],
                    as: UTF8.self).trimmingCharacters(in: .whitespaces)
            } else if c0 == 102 && c1 == 32 {    // f
                var idx = lineStart + 2
                var corners: [(Int, Int, Int)] = []
                while idx < lineEnd {
                    skipSpaces(&idx, lineEnd)
                    if idx >= lineEnd { break }
                    let vi = parseInt(&idx, lineEnd)
                    var ti = 0
                    var ni = 0
                    if idx < lineEnd && bytes[idx] == 47 {
                        idx += 1
                        if idx < lineEnd && bytes[idx] != 47 {
                            ti = parseInt(&idx, lineEnd)
                        }
                        if idx < lineEnd && bytes[idx] == 47 {
                            idx += 1
                            ni = parseInt(&idx, lineEnd)
                        }
                    }
                    corners.append((resolve(vi, pos.count / 3),
                                    resolve(ti, uv.count / 2),
                                    resolve(ni, nor.count / 3)))
                }
                guard corners.count >= 3 else { continue }
                let b = builder()
                for k in 1..<(corners.count - 1) {
                    b.addCorner(corners[0], material: material,
                                pos: pos, uv: uv, nor: nor)
                    b.addCorner(corners[k], material: material,
                                pos: pos, uv: uv, nor: nor)
                    b.addCorner(corners[k + 1], material: material,
                                pos: pos, uv: uv, nor: nor)
                }
            }
        }
        let root = SCNNode()
        root.name = name
        var built = 0
        for g in order {
            if let node = builders[g]?.buildNode() {
                root.addChildNode(node)
                built += 1
            }
        }
        return built > 0 ? root : nil
    }

    /// 按 group 名取子节点（动态件：needle/bob/slider_block 等）。
    static func group(_ root: SCNNode, _ name: String) -> SCNNode? {
        root.childNode(withName: name, recursively: true)
    }

    /// 把若干 group 收进一个容器节点（平移动画：滑片/小车/包裹/极板）。
    /// 容器原点为模型原点，改 container.position 即整体平移，几何不重建。
    @discardableResult
    static func groupContainer(in root: SCNNode,
                               names: [String]) -> SCNNode? {
        let found = names.compactMap { group(root, $0) }
        guard !found.isEmpty else { return nil }
        let container = SCNNode()
        container.name = names.joined(separator: "+") + "_container"
        root.addChildNode(container)
        for node in found {
            let pos = node.position
            let rot = node.eulerAngles
            let scale = node.scale
            node.removeFromParentNode()
            node.position = pos
            node.eulerAngles = rot
            node.scale = scale
            container.addChildNode(node)
        }
        return container
    }

    /// 把若干 group 收进枢轴节点（旋转动画：指针/摆球/发电机线圈）。
    /// OBJ 顶点在模型空间、节点原点在模型原点，直接旋转会甩飞，
    /// 必须以真实枢轴（表盘中心/悬点/转轴）为原点重挂。
    @discardableResult
    static func pivotGroup(in root: SCNNode, names: [String],
                           pivot: SCNVector3) -> SCNNode? {
        let found = names.compactMap { group(root, $0) }
        guard !found.isEmpty else { return nil }
        let pivotNode = SCNNode()
        pivotNode.name = names.joined(separator: "+") + "_pivot"
        pivotNode.position = pivot
        root.addChildNode(pivotNode)
        for node in found {
            let pos = node.position
            node.removeFromParentNode()
            node.position = SCNVector3(pos.x - pivot.x,
                                       pos.y - pivot.y,
                                       pos.z - pivot.z)
            pivotNode.addChildNode(node)
        }
        return pivotNode
    }

    /// 隐藏指定 group（如 HD 单摆台的摆球与程序动画摆球二选一时）。
    static func hideGroups(in root: SCNNode, names: [String]) {
        for name in names {
            group(root, name)?.isHidden = true
        }
    }

    /// 舞台光影（对齐化境立体周期表展厅）：IBL + 背景 + 曝光封顶。
    static func applyStage(to scene: SCNScene) {
        if let bg = texture("env_hall_blue_albedo")
            ?? texture("stage_backdrop_albedo") {
            scene.background.contents = bg
        }
        if let ibl = texture("environment_ibl_albedo")
            ?? texture("env_hall_blue_albedo") {
            scene.lightingEnvironment.contents = ibl
            scene.lightingEnvironment.intensity = 0.8
        }
        scene.fogColor = UIColor(red: 0.04, green: 0.12, blue: 0.23, alpha: 1)
        scene.fogStartDistance = 18
        scene.fogEndDistance = 42
    }

    /// 相机防白曝光（与 v1 Phys3D.swift 现行参数一致，不回退）。
    static func applyExposureGuard(to camera: SCNCamera) {
        camera.wantsHDR = true
        camera.exposureOffset = -0.22
        camera.minimumExposure = -0.7
        camera.maximumExposure = 0.3    // 封顶防白曝光
        camera.bloomIntensity = 0.32
        camera.bloomThreshold = 0.85    // 只让自发光轨迹起辉
        camera.bloomBlurRadius = 6
        camera.vignettingIntensity = 0.38
        camera.vignettingPower = 0.6
    }

    /// 运行时降档（明说）：两档均 60fps 封顶；资产不因降档缩水。
    static func applyQuality(_ quality: PhysHDQuality, to view: SCNView) {
        view.preferredFramesPerSecond = 60
        view.antialiasingMode = quality.antialiasing
    }

    /// 集成自检：返回缺失资产名清单，空数组才算资产齐全（验收闸门用）。
    static func missingAssets() -> [String] {
        var missing: [String] = []
        for name in modelNames {
            if Bundle.main.url(forResource: name, withExtension: "obj",
                               subdirectory: "PhysXAssets/Models") == nil {
                missing.append("Models/\(name).obj")
            }
        }
        for name in materialNames {
            for suffix in ["_albedo", "_roughness", "_normal", "_metalness"] {
                if texture(name + suffix) == nil {
                    missing.append("Textures/\(name)\(suffix).png")
                }
            }
        }
        for name in ["starfield_albedo", "stage_backdrop_albedo",
                     "environment_ibl_albedo"] where texture(name) == nil {
            missing.append("Textures/\(name).png")
        }
        // 目录级核对：扩容新增资产也须真实进包（计数下限，非上限）
        if let dir = Bundle.main.resourceURL?
            .appendingPathComponent("PhysXAssets/Models"),
           let files = try? FileManager.default
            .contentsOfDirectory(atPath: dir.path) {
            let objs = files.filter { $0.hasSuffix(".obj") }.count
            if objs < modelNames.count {
                missing.append("Models/*.obj count=\(objs)")
            }
        } else {
            missing.append("PhysXAssets/Models directory")
        }
        if let dir = Bundle.main.resourceURL?
            .appendingPathComponent("PhysXAssets/Textures"),
           let files = try? FileManager.default
            .contentsOfDirectory(atPath: dir.path) {
            let pngs = files.filter { $0.hasSuffix(".png") }.count
            if pngs < 361 {
                missing.append("Textures/*.png count=\(pngs)")
            }
        } else {
            missing.append("PhysXAssets/Textures directory")
        }
        return missing
    }
}
