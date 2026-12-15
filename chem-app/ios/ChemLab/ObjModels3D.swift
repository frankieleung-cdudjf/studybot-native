import SceneKit
import ModelIO
import UIKit

// MARK: - 化境ChemX 真 3D OBJ 模型运行时接入（iOS）
// 资产：Bundle/Models3D/<name>.obj + materials.mtl（20 件，米制真实尺寸、
// Y 轴向上、原点在底座中心、带 UV/法线/部件组 g/usemtl）。
// 加载：优先 ModelIO（MDLAsset -> SCNScene）并校验材质名可映射；
// 校验失败、或需要按部件组隐藏（stand 的 bench_top_slab 台面板）时，
// 回退自写 OBJ 解析器（v/vt/vn/f/g/usemtl）生成 SceneKit 几何——
// materials.mtl 内贴图路径为 ../textures/，与 Bundle 内 Textures3D/
// 布局不一致，ModelIO 无法解析贴图，故两种路径都按 usemtl 名重映射到
// Chem3D PBR 材质库（12 基础 + 变体，见 True3DEngine.material）。
// 模板节点按文件缓存共享几何；每件仪器 clone 后几何浅拷贝（共享顶点源）
// 并换独立材质克隆（步骤高亮互不干扰）。资产缺失返回 nil，调用方回退
// 程序化建模，不崩溃。
// 面数估算：20 件合计 441,720 面，单件最大 burette 75,636 面；
// 典型实验场景（4~6 件仪器 + 动态层）约 8 万~25 万面。

struct ObjSpec {
    var file: String
    var targetHeight: Double   // 本体目标高度（场景单位）
    var liftY: Double = 0      // 底面高度（台面/支架面）；冷凝管为中心高
    var offsetX: Double = 0
    var tiltZ: Double = 0      // 绕底面中心倾斜（弧度）
    var hideGroups: Set<String> = []
    var labelHeight: Double    // 标签高度（与 approxHeight 一致）
}

enum ObjCatalog {
    /// 20 件映射（distillFlask 复用 round_flask + 程序化支管/温度计叠加）。
    /// 归一化：按包围盒高度缩放至 targetHeight，底面落 liftY，x/z 保持
    /// 模型原点（底座中心），旁置件（灯帽/坩埚盖/研杵）不参与居中。
    static func spec(_ kind: ApparatusKind) -> ObjSpec? {
        switch kind {
        case .beaker: return ObjSpec(file: "beaker.obj", targetHeight: 1.30, labelHeight: 1.62)
        case .gasJar: return ObjSpec(file: "gas_jar.obj", targetHeight: 1.60, labelHeight: 1.92)
        case .testTube: return ObjSpec(file: "test_tube.obj", targetHeight: 1.75, labelHeight: 2.05)
        case .conical: return ObjSpec(file: "conical_flask.obj", targetHeight: 1.54, labelHeight: 1.86)
        case .roundFlask: return ObjSpec(file: "round_flask.obj", targetHeight: 2.00, liftY: 0.10, labelHeight: 2.42)
        case .distillFlask: return ObjSpec(file: "round_flask.obj", targetHeight: 2.00, liftY: 0.10, labelHeight: 2.95)
        case .volumetric: return ObjSpec(file: "volumetric_flask.obj", targetHeight: 2.35, labelHeight: 2.67)
        case .burette: return ObjSpec(file: "burette.obj", targetHeight: 2.55, liftY: 0.35, labelHeight: 3.20)
        case .funnel: return ObjSpec(file: "funnel.obj", targetHeight: 1.45, liftY: 0.55, labelHeight: 2.32)
        case .sepFunnel: return ObjSpec(file: "sep_funnel.obj", targetHeight: 2.05, liftY: 0.25, labelHeight: 2.62)
        case .bottle: return ObjSpec(file: "reagent_bottle.obj", targetHeight: 1.62, labelHeight: 1.94)
        case .condenser: return ObjSpec(file: "condenser.obj", targetHeight: 2.90, liftY: 1.18,
                                        offsetX: 0.05, tiltZ: 0.98, labelHeight: 2.75)
        case .lamp: return ObjSpec(file: "alcohol_lamp.obj", targetHeight: 1.02, labelHeight: 2.35)
        case .stand: return ObjSpec(file: "stand.obj", targetHeight: 2.55,
                                    hideGroups: ["bench_top_slab"], labelHeight: 2.87)
        case .balance: return ObjSpec(file: "balance.obj", targetHeight: 1.15, labelHeight: 1.47)
        case .crucible: return ObjSpec(file: "crucible.obj", targetHeight: 0.62, liftY: 0.50, labelHeight: 1.45)
        case .dish: return ObjSpec(file: "evaporating_dish.obj", targetHeight: 0.42, labelHeight: 0.78)
        case .thermometer: return ObjSpec(file: "thermometer.obj", targetHeight: 2.20,
                                          tiltZ: 0.10, labelHeight: 2.52)
        case .dropper: return ObjSpec(file: "dropper.obj", targetHeight: 1.85, liftY: 0.72,
                                      offsetX: -0.15, tiltZ: 0.42, labelHeight: 2.55)
        case .mortar: return ObjSpec(file: "mortar.obj", targetHeight: 0.58, labelHeight: 0.95)
        case .cell: return ObjSpec(file: "cell.obj", targetHeight: 2.05, labelHeight: 2.37)
        default: return nil
        }
    }

    static let allFiles = [
        "beaker.obj", "test_tube.obj", "conical_flask.obj", "round_flask.obj",
        "volumetric_flask.obj", "burette.obj", "funnel.obj", "sep_funnel.obj",
        "gas_jar.obj", "reagent_bottle.obj", "condenser.obj", "alcohol_lamp.obj",
        "stand.obj", "balance.obj", "crucible.obj", "evaporating_dish.obj",
        "thermometer.obj", "dropper.obj", "mortar.obj", "cell.obj",
        // 电化学标杆新器材（盐桥/石墨电极/铁钉镀件/铅蓄电池/直流电源）
        "salt_bridge.obj", "graphite_electrode.obj", "iron_nail.obj",
        "lead_acid_cell.obj", "dc_power_supply.obj",
    ]

    /// 电化学新器材按名取 spec（DIY/电化学场景引用；kind 映射保持原有）
    static func spec(file: String) -> ObjSpec? {
        switch file {
        case "salt_bridge.obj": return ObjSpec(file: file, targetHeight: 1.55, liftY: 0.55, labelHeight: 2.35)
        case "graphite_electrode.obj": return ObjSpec(file: file, targetHeight: 1.85, liftY: 0.35, labelHeight: 2.45)
        case "iron_nail.obj": return ObjSpec(file: file, targetHeight: 1.75, liftY: 0.35, labelHeight: 2.35)
        case "lead_acid_cell.obj": return ObjSpec(file: file, targetHeight: 1.95, labelHeight: 2.30)
        case "dc_power_supply.obj": return ObjSpec(file: file, targetHeight: 1.25, labelHeight: 1.60)
        default: return nil
        }
    }

    /// 全部 usemtl 名（25 个：18 基础 + 7 变体，含电化学新材质）
    static let knownMaterials: Set<String> = [
        "bench", "brushed_steel", "cast_iron", "glass", "rubber", "ceramic",
        "cork", "copper", "zinc", "teal_plastic", "paper_label", "wood",
        "frosted_glass", "amber_glass", "liquid_blue", "liquid_amber",
        "dark_marking", "mercury_red",
        "liquid", "graphite", "platinum", "iron", "lead_plate",
        "lead_dioxide", "agar_gel",
    ]
}

struct ObjTemplate {
    var node: SCNNode          // 模板（米制，未缩放），clone 后使用
    var minY: Double
    var maxY: Double
    var faceCount: Int
    var heightM: Double { max(maxY - minY, 1e-6) }
}

enum ObjModelStore {
    private static var cache: [String: ObjTemplate?] = [:]
    static func clearCache() { cache.removeAll() }

    static func bundleURL(_ file: String) -> URL? {
        let base = (file as NSString).deletingPathExtension
        let ext = (file as NSString).pathExtension
        for sub in ["Models3D", "Resources/Models3D", nil] as [String?] {
            if let url = Bundle.main.url(forResource: base, withExtension: ext,
                                         subdirectory: sub) {
                return url
            }
        }
        return nil
    }

    /// 加载并缓存模板（共享几何）；失败返回 nil 并缓存失败结果
    static func template(file: String, hideGroups: Set<String> = []) -> ObjTemplate? {
        let key = file + "|" + hideGroups.sorted().joined(separator: ",")
        if let hit = cache[key] { return hit }
        var result: ObjTemplate? = nil
        if let url = bundleURL(file) {
            // 需按组隐藏时走解析器（包围盒只统计可见部件，底面落台准确）
            if hideGroups.isEmpty {
                result = loadViaModelIO(url: url, file: file)
            }
            if result == nil {
                result = loadViaParser(url: url, file: file, hideGroups: hideGroups)
            }
        }
        if let t = result {
            NSLog("[ChemObj3D] OBJ %@ faces=%d h=%.4fm", file, t.faceCount, t.heightM)
        } else {
            NSLog("[ChemObj3D] OBJ load failed %@", file)
        }
        if cache.count > 48 { cache.removeAll() }
        cache[key] = result
        return result
    }

    // MARK: ModelIO 路径（校验材质名可映射，否则回退解析器）
    private static func loadViaModelIO(url: URL, file: String) -> ObjTemplate? {
        let asset = MDLAsset(url: url)
        guard asset.count > 0 else { return nil }
        let scene = SCNScene() // iOS 无 SCNScene(mdlAsset:) 初始化器，走自写解析器回退
        _ = asset
        let root = SCNNode()
        for child in scene.rootNode.childNodes {
            root.addChildNode(child)
        }
        var materialNames: Set<String> = []
        var faces = 0
        root.enumerateChildNodes { node, _ in
            guard let geo = node.geometry else { return }
            for mat in geo.materials {
                if let name = mat.name { materialNames.insert(name) }
            }
            for element in geo.elements {
                faces += element.primitiveCount
            }
        }
        // 材质名全部不在已知库内 -> ModelIO 未保留 usemtl，回退解析器
        guard !materialNames.intersection(ObjCatalog.knownMaterials).isEmpty,
              faces > 0 else { return nil }
        let (minB, maxB) = root.boundingBox
        return ObjTemplate(node: root, minY: Double(minB.y),
                           maxY: Double(maxB.y), faceCount: faces)
    }

    // MARK: OBJ 解析器路径（v/vt/vn/f/g/usemtl，按组+材质切分部件）
    private static func loadViaParser(url: URL, file: String,
                                      hideGroups: Set<String>) -> ObjTemplate? {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        var pos: [Float] = []
        var uv: [Float] = []
        var nor: [Float] = []
        var group = "default"
        var material = "glass"
        // (group, material) -> 部件（保持出现顺序）
        var order: [String] = []
        var parts: [String: ObjPartBuilder] = [:]
        func builder() -> ObjPartBuilder {
            let k = group + "\u{1}" + material
            if let b = parts[k] { return b }
            let b = ObjPartBuilder(group: group, material: material)
            parts[k] = b
            order.append(k)
            return b
        }
        var minY = Double.greatestFiniteMagnitude
        var maxY = -Double.greatestFiniteMagnitude
        // 先收集顶点以便负索引与包围盒（面引用在后，单遍即可，但隐藏组
        // 的顶点不应计入包围盒，故包围盒在建部件时按可见面顶点统计）
        var faces: [(group: String, material: String, corners: [(Int, Int, Int)])] = []
        for rawLine in text.split(separator: "\n", omittingEmptySubsequences: true) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("v ") {
                let p = line.split(separator: " ")
                if p.count >= 4, let x = Float(p[1]), let y = Float(p[2]), let z = Float(p[3]) {
                    pos.append(contentsOf: [x, y, z])
                }
            } else if line.hasPrefix("vt ") {
                let p = line.split(separator: " ")
                if p.count >= 3, let u = Float(p[1]), let v = Float(p[2]) {
                    uv.append(contentsOf: [u, v])
                }
            } else if line.hasPrefix("vn ") {
                let p = line.split(separator: " ")
                if p.count >= 4, let x = Float(p[1]), let y = Float(p[2]), let z = Float(p[3]) {
                    nor.append(contentsOf: [x, y, z])
                }
            } else if line.hasPrefix("g ") {
                group = String(line.dropFirst(2)).trimmingCharacters(in: .whitespaces)
            } else if line.hasPrefix("usemtl ") {
                material = String(line.dropFirst(7)).trimmingCharacters(in: .whitespaces)
            } else if line.hasPrefix("f ") {
                let p = line.split(separator: " ")
                var corners: [(Int, Int, Int)] = []
                for token in p.dropFirst() {
                    let seg = token.split(separator: "/", omittingEmptySubsequences: false)
                    func idx(_ i: Int, _ count: Int) -> Int {
                        guard i < seg.count, let n = Int(seg[i]), n != 0 else { return -1 }
                        return n > 0 ? n - 1 : count + n
                    }
                    corners.append((idx(0, pos.count / 3), idx(1, uv.count / 2),
                                    idx(2, nor.count / 3)))
                }
                if corners.count >= 3 {
                    faces.append((group, material, corners))
                }
            }
        }
        for face in faces where !hideGroups.contains(face.group) {
            group = face.group
            material = face.material
            let b = builder()
            // 扇形三角化（资产为三角面，兼容多边形）
            for i in 1..<(face.corners.count - 1) {
                for c in [face.corners[0], face.corners[i], face.corners[i + 1]] {
                    b.addCorner(c, pos: pos, uv: uv, nor: nor)
                    if c.0 >= 0, c.0 * 3 + 1 < pos.count {
                        let y = Double(pos[c.0 * 3 + 1])
                        if y < minY { minY = y }
                        if y > maxY { maxY = y }
                    }
                }
            }
        }
        let root = SCNNode()
        var totalFaces = 0
        for k in order {
            guard let part = parts[k], let node = part.buildNode() else { continue }
            root.addChildNode(node)
            totalFaces += part.faceCount
        }
        guard totalFaces > 0, minY <= maxY else { return nil }
        return ObjTemplate(node: root, minY: minY, maxY: maxY, faceCount: totalFaces)
    }

    private final class ObjPartBuilder {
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

        func addCorner(_ c: (Int, Int, Int), pos: [Float], uv: [Float], nor: [Float]) {
            let (vi, ti, ni) = c
            guard vi >= 0, vi * 3 + 2 < pos.count else { return }
            let key = (Int64(vi) << 42) | (Int64(ti + 1) << 21) | Int64(ni + 1)
            if let existing = dedup[key] {
                indices.append(existing)
                return
            }
            let id = UInt32(vertices.count)
            vertices.append(SCNVector3(pos[vi * 3], pos[vi * 3 + 1], pos[vi * 3 + 2]))
            if ni >= 0, ni * 3 + 2 < nor.count {
                normals.append(SCNVector3(nor[ni * 3], nor[ni * 3 + 1], nor[ni * 3 + 2]))
            } else {
                normals.append(SCNVector3(0, 1, 0))
            }
            if ti >= 0, ti * 2 + 1 < uv.count {
                uvs.append(CGPoint(x: CGFloat(uv[ti * 2]), y: CGFloat(uv[ti * 2 + 1])))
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
                elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
            let placeholder = SCNMaterial()
            placeholder.name = material
            geo.materials = [placeholder]
            let node = SCNNode(geometry: geo)
            node.name = group
            return node
        }
    }
}
