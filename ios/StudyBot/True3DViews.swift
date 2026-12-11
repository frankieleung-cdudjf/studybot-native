import SwiftUI
import SceneKit

// MARK: - v9.3 Lane D 真 3D（SceneKit，原生系统框架，无外部库）
//
// 渲染标准对照演示空间 zhen-3dmo-xing-xiao-guo-yan-shi（Three.js 样板）：
// 深色舞台、轨道旋转 + 缩放、标注钉在零件上、参数即时驱动画面、实时读数 + 现象 + 方程式。
// 本文件把同一标准搬进原生 SceneKit：SCNView 自带轨道相机（allowsCameraControl），
// 材质用 MeshStandard 系（SCNMaterial：漫反射 + 粗糙度 + 金属度 + 透明玻璃），
// 标注用 SCNText 钉在节点上，轨迹/半径/球心全部由参数实时算出。
// engine == "scenekit" 的模型走这里；旧 172 条（engine 为空）继续走 2D Canvas，不受影响。
// 地理 16 个模型不在真 3D 范围内（用户 2026-12-11 修正：地理保留 2D）。

// MARK: - 纯函数（读数与场景共用；公式与 Android True3DMath / 校验脚本一致）

enum True3D {
    static let protonQ = 1.602e-19   // C
    static let protonM = 1.673e-27   // kg
    static let g = 9.8

    /// 质子回旋半径（cm）：r = mv/qB，v 以 ×10⁵ m/s 计
    static func protonRadiusCm(v5: Double, B: Double) -> Double {
        guard B > 0 else { return 0 }
        return 100 * protonM * (v5 * 1e5) / (protonQ * B)
    }

    /// 质子回旋周期（ns）：T = 2πm/qB
    static func protonPeriodNs(B: Double) -> Double {
        guard B > 0 else { return 0 }
        return 2 * Double.pi * protonM / (protonQ * B) * 1e9
    }

    /// 复合场轨迹：洛伦兹力 + 电场力，Boris 算法数值积分（带电粒子模拟的标准算法，
    /// 能量守恒、无人工螺旋；720 步回旋半径误差 <1%）。B 沿 +z，E 沿 +x。
    /// 返回场景坐标点列与每点速度（m/s）。叠加电场后导引中心沿 E×B 方向漂移
    ///（E 沿 +x、B 沿 +z 时漂移沿 −y，与电场方向垂直——不是沿电场方向）。
    static func fieldTrajectory(x0: Double, y0: Double, thetaDeg: Double,
                                v5: Double, B: Double, E: Double,
                                steps: Int = 720) -> (points: [SCNVector3], speeds: [Double]) {
        let v = v5 * 1e5
        let theta = thetaDeg * Double.pi / 180
        var px = 0.0, py = 0.0
        var vx = v * cos(theta), vy = v * sin(theta)
        let omega = protonQ * B / protonM
        let period = 2 * Double.pi / max(omega, 1e-12)
        let dt = 2 * period / Double(steps)
        // 场景比例：真实半径 r 对应场景半径（与演示空间一致的截断区间）
        let rReal = protonM * v / (protonQ * B)
        let rScene = min(max(0.34 * v5 / B, 0.8), 2.5)
        let k = rScene / max(rReal, 1e-12)
        // Boris：t = tan(ω·dt/2) 沿 z，s = 2t/(1+t²)
        let t = tan(omega * dt / 2)
        let s = 2 * t / (1 + t * t)
        let qmdt2 = (protonQ / protonM) * (dt / 2)
        var points: [SCNVector3] = []
        var speeds: [Double] = []
        for _ in 0..<steps {
            points.append(SCNVector3(Float(x0 + px * k), Float(y0 + py * k), 0))
            speeds.append(hypot(vx, vy))
            // v⁻ = v + (qE/m)(dt/2)，E 沿 x
            let vmx = vx + qmdt2 * E, vmy = vy
            // v′ = v⁻ + v⁻ × t（t 沿 z）
            let vpx = vmx + vmy * t, vpy = vmy - vmx * t
            // v⁺ = v⁻ + v′ × s
            vx = vmx + vpy * s + qmdt2 * E
            vy = vmy - vpx * s
            px += vx * dt
            py += vy * dt
        }
        return (points, speeds)
    }

    /// 长方体：外接球半径；仅正方体有内切球
    static func cuboidSphere(a: Double, b: Double, c: Double) -> (R: Double, rIn: Double?) {
        let R = 0.5 * sqrt(a * a + b * b + c * c)
        let rIn = (a == b && b == c) ? a / 2 : nil
        return (R, rIn)
    }

    /// 正四面体：R = a√6/4，r = a√6/12，球心在底面中心上方 h/4
    static func tetraSphere(a: Double) -> (R: Double, rIn: Double, h: Double) {
        (a * sqrt(6) / 4, a * sqrt(6) / 12, a * sqrt(2.0 / 3.0))
    }

    /// 圆柱（shape 0）/ 圆锥（shape 1）：外接球半径与内切球半径（nil = 不存在）
    static func cylConeSphere(shape: Double, r: Double, h: Double) -> (R: Double, rIn: Double?) {
        if shape < 0.5 {
            let R = sqrt(r * r + (h / 2) * (h / 2))
            let rIn = abs(h - 2 * r) < 0.05 ? r : nil
            return (R, rIn)
        }
        let R = (r * r + h * h) / (2 * h)
        let rIn = r * h / (r + sqrt(r * r + h * h))
        return (R, rIn)
    }

    /// 圆台 / 正四棱台（R、r 为上下底外接圆半径）：球心距下底 x，外接球半径，内切球半径
    static func frustumSphere(R: Double, r: Double, h: Double) -> (x: Double, Rs: Double, rIn: Double?) {
        let x = (r * r - R * R + h * h) / (2 * h)
        let Rs = sqrt(R * R + x * x)
        let slant = sqrt((R - r) * (R - r) + h * h)
        let rIn = abs(slant - (R + r)) < 0.05 ? h / 2 : nil
        return (x, Rs, rIn)
    }

    /// 小球 + 光滑圆槽：共同速度、最大高度、是否冲出槽口
    static func grooveReadouts(v0: Double, m: Double, M: Double, Rg: Double)
        -> (V1: Double, hMax: Double, leavesGroove: Bool) {
        let V1 = m * v0 / (m + M)
        let hMax = v0 * v0 / (2 * g) * M / (m + M)
        return (V1, hMax, hMax >= Rg)
    }

    /// 有丝分裂：时期 →（染色体数，染色单体数，DNA 含量）
    static func mitosisReadouts(phase: Int) -> (chromosomes: Int, chromatids: Int, dna: String) {
        switch phase {
        case 0: return (46, 92, "2C→4C")
        case 1: return (46, 92, "4C")
        case 2: return (46, 92, "4C")
        case 3: return (92, 0, "4C")
        default: return (46, 46, "2C（每子细胞）")
        }
    }
}

// MARK: - 场景搭建小工具

private func mat(_ color: UIColor, roughness: CGFloat = 0.4, metalness: CGFloat = 0.1,
                 alpha: CGFloat = 1) -> SCNMaterial {
    let m = SCNMaterial()
    m.diffuse.contents = color
    m.roughness.contents = roughness
    m.metalness.contents = metalness
    m.transparency = alpha
    return m
}

private func sphereNode(r: CGFloat, color: UIColor, alpha: CGFloat = 1) -> SCNNode {
    let n = SCNNode(geometry: SCNSphere(radius: r))
    n.geometry?.firstMaterial = mat(color, alpha: alpha)
    return n
}

private func cylinderNode(r: CGFloat, h: CGFloat, color: UIColor, alpha: CGFloat = 1) -> SCNNode {
    let n = SCNNode(geometry: SCNCylinder(radius: r, height: h))
    n.geometry?.firstMaterial = mat(color, roughness: 0.35, alpha: alpha)
    return n
}

private func boxNode(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat, color: UIColor,
                     alpha: CGFloat = 1) -> SCNNode {
    let n = SCNNode(geometry: SCNBox(width: x, height: y, length: z, chamferRadius: 0))
    n.geometry?.firstMaterial = mat(color, alpha: alpha)
    return n
}

/// 把 +Y 轴旋转到 dir 方向的四元数（圆柱 / 圆锥的轴线就是 Y 轴）
private func quatFromY(to dir: SCNVector3) -> SCNQuaternion {
    let len = sqrt(dir.x * dir.x + dir.y * dir.y + dir.z * dir.z)
    guard len > 1e-9 else { return SCNQuaternion(0, 0, 0, 1) }
    let d = SCNVector3(dir.x / len, dir.y / len, dir.z / len)
    let dot = d.y // (0,1,0)·d
    if dot > 0.9999 { return SCNQuaternion(0, 0, 0, 1) }
    if dot < -0.9999 { return SCNQuaternion(1, 0, 0, Float.pi) }
    // 旋转轴 = Y × d = (d.z, 0, −d.x)
    let ax = SCNVector3(d.z, 0, -d.x)
    let angle = acos(max(-1, min(1, dot)))
    let s = sin(angle / 2)
    let alen = sqrt(ax.x * ax.x + ax.z * ax.z)
    return SCNQuaternion(ax.x / alen * s, 0, ax.z / alen * s, cos(angle / 2))
}

/// 两点之间的细圆柱（棱 / 纺锤丝 / 轴线）；edge=true 时记为“立体棱”，供虚实切换
private func rodNode(from a: SCNVector3, to b: SCNVector3, r: CGFloat,
                     color: UIColor, alpha: CGFloat = 1, edge: Bool = false) -> SCNNode {
    let dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z
    let len = sqrt(dx * dx + dy * dy + dz * dz)
    let n = cylinderNode(r: r, h: CGFloat(len), color: color, alpha: alpha)
    n.position = SCNVector3((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2)
    n.orientation = quatFromY(to: SCNVector3(dx, dy, dz))
    if edge { n.name = "edge" }
    return n
}

/// 折线（轨迹 / 坐标轴）：SCNGeometry .line
private func lineNode(points: [SCNVector3], color: UIColor) -> SCNNode {
    guard points.count >= 2 else { return SCNNode() }
    let src = SCNGeometrySource(vertices: points)
    var idx: [UInt32] = []
    for i in 0..<(points.count - 1) { idx += [UInt32(i), UInt32(i + 1)] }
    let el = SCNGeometryElement(indices: idx, primitiveType: .line)
    let geo = SCNGeometry(sources: [src], elements: [el])
    geo.firstMaterial = mat(color, roughness: 0.2)
    geo.firstMaterial?.lightingModel = .constant
    return SCNNode(geometry: geo)
}

/// 钉在零件上的文字标注（演示空间 CSS2D 标注的 SceneKit 对应物）
private func labelNode(_ text: String, size: CGFloat = 0.16,
                       color: UIColor = .white) -> SCNNode {
    let t = SCNText(string: text, extrusionDepth: 0.01)
    t.font = UIFont.boldSystemFont(ofSize: size)
    t.firstMaterial = mat(color, roughness: 0.3)
    t.firstMaterial?.lightingModel = .constant
    let n = SCNNode(geometry: t)
    n.scale = SCNVector3(1, 1, 1)
    return n
}

private func arrowNode(from a: SCNVector3, to b: SCNVector3, color: UIColor) -> SCNNode {
    let g = SCNNode()
    g.addChildNode(rodNode(from: a, to: b, r: 0.03, color: color))
    let dir = SCNVector3(b.x - a.x, b.y - a.y, b.z - a.z)
    let len = sqrt(dir.x * dir.x + dir.y * dir.y + dir.z * dir.z)
    let cone = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: 0.09, height: 0.28))
    cone.geometry?.firstMaterial = mat(color)
    cone.position = SCNVector3(b.x - dir.x / len * 0.14, b.y - dir.y / len * 0.14,
                               b.z - dir.z / len * 0.14)
    cone.orientation = quatFromY(to: dir)
    g.addChildNode(cone)
    return g
}

// MARK: - SceneKit 视图

struct True3DSceneView: UIViewRepresentable {
    var model: DemoModel
    @Binding var params: [String: Double]
    var progress: Double
    var playing: Bool

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.allowsCameraControl = true
        view.autoenablesDefaultLighting = false
        view.backgroundColor = UIColor(red: 0.06, green: 0.11, blue: 0.14, alpha: 1) // 演示空间舞台色 #101c24
        view.scene = SCNScene()
        view.delegate = context.coordinator
        // 灯光：主光 + 环境光 + 青色轮廓光（与演示空间三光源一致）
        let key = SCNLight(); key.type = .directional; key.intensity = 900
        let keyNode = SCNNode(); keyNode.light = key
        keyNode.position = SCNVector3(6, 9, 5); keyNode.look(at: SCNVector3Zero)
        view.scene?.rootNode.addChildNode(keyNode)
        let amb = SCNLight(); amb.type = .ambient; amb.intensity = 350
        let ambNode = SCNNode(); ambNode.light = amb
        view.scene?.rootNode.addChildNode(ambNode)
        let rim = SCNLight(); rim.type = .directional; rim.intensity = 350
        rim.color = UIColor(red: 0.5, green: 0.83, blue: 0.87, alpha: 1)
        let rimNode = SCNNode(); rimNode.light = rim
        rimNode.position = SCNVector3(-7, 4, -6); rimNode.look(at: SCNVector3Zero)
        view.scene?.rootNode.addChildNode(rimNode)
        // 相机
        let cam = SCNNode(); cam.camera = SCNCamera()
        cam.camera?.fieldOfView = 42
        cam.position = SCNVector3(5.4, 3.6, 7.2)
        cam.look(at: SCNVector3(0, 0.7, 0))
        view.scene?.rootNode.addChildNode(cam)
        view.pointOfView = cam
        context.coordinator.cameraNode = cam
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        guard let scene = view.scene else { return }
        context.coordinator.content?.removeFromParentNode()
        context.coordinator.edgeNodes = []
        let (content, center) = buildContent()
        context.coordinator.content = content
        context.coordinator.solidCenter = center
        scene.rootNode.addChildNode(content)
        // 注册立体棱（name == "edge"）：Coordinator 每帧按相机位置切换虚实
        content.enumerateChildNodes { node, _ in
            if node.name == "edge" {
                context.coordinator.edgeNodes.append((node: node, mid: node.position))
            }
        }
    }

    private func p(_ k: String, _ def: Double) -> Double { params[k] ?? def }

    private func buildContent() -> (SCNNode, SCNVector3) {
        switch model.data.scene ?? "" {
        case "field3d": return (buildField(), SCNVector3(0, 0.7, 0))
        case "sphere3d": return buildSphere()
        case "reaction3d": return (buildReaction(), SCNVector3(0, 1.5, 0))
        case "mitosis3d": return (buildMitosis(), SCNVector3(0, 0, 0))
        case "groove3d": return (buildGroove(), SCNVector3(0, 0.7, 0))
        default: return (SCNNode(), SCNVector3(0, 0.7, 0))
        }
    }

    // ---- 复合场：坐标系 + B/E 矢量 + 数值积分轨迹 + 运动粒子 ----
    private func buildField() -> SCNNode {
        let g = SCNNode()
        let x0 = p("x0", 0), y0 = p("y0", 0), theta = p("theta", 90)
        let v5 = p("v", 4), B = p("B", 0.6), E = p("E", 0)
        // 坐标轴
        g.addChildNode(lineNode(points: [SCNVector3(-4, 0, 0), SCNVector3(4, 0, 0)],
                                color: .lightGray))
        g.addChildNode(lineNode(points: [SCNVector3(0, -4, 0), SCNVector3(0, 4, 0)],
                                color: .lightGray))
        let lx = labelNode("x"); lx.position = SCNVector3(4.2, 0, 0); g.addChildNode(lx)
        let ly = labelNode("y"); ly.position = SCNVector3(0, 4.2, 0); g.addChildNode(ly)
        let lz = labelNode("z · B"); lz.position = SCNVector3(0, 0, 4.2); g.addChildNode(lz)
        // B 沿 +z（蓝色箭头阵列），E 沿 +x（红色箭头，仅 E≠0）
        for i in -2...2 {
            g.addChildNode(arrowNode(from: SCNVector3(Float(i), -2.5, -1.5),
                                     to: SCNVector3(Float(i), -2.5, 0.5),
                                     color: UIColor(red: 0.41, green: 0.78, blue: 0.84, alpha: 1)))
        }
        if abs(E) > 1 {
            let dir: Float = E > 0 ? 1 : -1
            g.addChildNode(arrowNode(from: SCNVector3(-3 * dir, 2.5, 0),
                                     to: SCNVector3(-1 * dir, 2.5, 0), color: .systemRed))
            let le = labelNode("E"); le.position = SCNVector3(-3.4 * dir, 2.5, 0)
            g.addChildNode(le)
        }
        // 轨迹（实时数值积分）
        let traj = True3D.fieldTrajectory(x0: x0, y0: y0, thetaDeg: theta, v5: v5, B: B, E: E)
        g.addChildNode(lineNode(points: traj.points,
                                color: UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)))
        // 入射点标记 + 当前位置粒子（进程驱动）
        let start = sphereNode(r: 0.09, color: .white)
        start.position = SCNVector3(Float(x0), Float(y0), 0)
        g.addChildNode(start)
        let ls = labelNode("入射点"); ls.position = SCNVector3(Float(x0) + 0.15, Float(y0) + 0.15, 0)
        g.addChildNode(ls)
        let idx = min(max(Int(progress * Double(max(traj.points.count - 1, 0))), 0),
                      max(traj.points.count - 1, 0))
        if !traj.points.isEmpty {
            let ball = sphereNode(r: 0.14, color: UIColor(red: 1, green: 0.36, blue: 0.36, alpha: 1))
            ball.position = traj.points[idx]
            g.addChildNode(ball)
        }
        return g
    }

    // ---- 球类：立体 + 外接/内切球（半透明）+ 顶点字母 + 球心 ----
    // 读数用真实尺寸（True3D 纯函数）；场景里的立体按 k 缩放，外接/内切球半径同步乘 k。
    private func buildSphere() -> (SCNNode, SCNVector3) {
        let g = SCNNode()
        let shape = model.data.shape ?? ""
        let solidColor = UIColor(red: 0.11, green: 0.60, blue: 0.67, alpha: 1)
        let glassColor = UIColor(red: 0.62, green: 0.84, blue: 0.91, alpha: 1)
        var R = 0.0, rIn: Double? = nil, center = SCNVector3(0, 0, 0), k: CGFloat = 0.9
        switch shape {
        case "cuboid":
            let a = p("a", 3), b = p("b", 2), c = p("c", 4)
            center = cuboid(a: a, b: b, c: c, color: solidColor, parent: g)
            R = True3D.cuboidSphere(a: a, b: b, c: c).R
            rIn = True3D.cuboidSphere(a: a, b: b, c: c).rIn
            k = 0.9
        case "tetra":
            let a = p("a", 2)
            let t = tetra(a: a, color: solidColor, parent: g)
            center = t.center; R = t.R; rIn = t.rIn
            k = 1.1
        case "cylcone":
            let sh = p("shape", 0), r = p("r", 1), h = p("h", 3)
            center = cylCone(shape: sh, r: r, h: h, color: solidColor, parent: g)
            R = True3D.cylConeSphere(shape: sh, r: r, h: h).R
            rIn = True3D.cylConeSphere(shape: sh, r: r, h: h).rIn
            k = 0.9
        default: // frustum
            let sh = p("shape", 0), Rb = p("R", 2), rt = p("r", 1), h = p("h", 3)
            let f = frustum(shape: sh, R: Rb, r: rt, h: h, color: solidColor, parent: g)
            center = f.center; R = f.Rs; rIn = f.rIn
            k = 0.9
        }
        // 外接球（半透明）+ 球心 O
        let outer = sphereNode(r: CGFloat(R) * k, color: glassColor, alpha: 0.22)
        outer.position = center
        g.addChildNode(outer)
        let o = sphereNode(r: 0.06, color: .white); o.position = center; g.addChildNode(o)
        let lo = labelNode("O 球心 R=\(String(format: "%.2f", R))")
        lo.position = SCNVector3(center.x + 0.15, center.y + 0.15, center.z)
        g.addChildNode(lo)
        if let ri = rIn {
            let inner = sphereNode(r: CGFloat(ri) * k,
                                   color: UIColor(red: 1, green: 0.55, blue: 0.2, alpha: 1),
                                   alpha: 0.35)
            inner.position = center
            g.addChildNode(inner)
            let li = labelNode("内切 r=\(String(format: "%.2f", ri))")
            li.position = SCNVector3(center.x + 0.15, center.y - 0.35, center.z)
            g.addChildNode(li)
        }
        return (g, center)
    }

    /// 长方体：返回体心；顶点字母 A–H，棱用细杆（虚实由 Coordinator 每帧按相机判定）
    private func cuboid(a: Double, b: Double, c: Double, color: UIColor,
                        parent: SCNNode) -> SCNVector3 {
        let s: CGFloat = 0.9 // 场景缩放
        let box = boxNode(CGFloat(a) * s, CGFloat(c) * s, CGFloat(b) * s, color: color, alpha: 0.85)
        box.position = SCNVector3(0, CGFloat(c) * s / 2, 0)
        parent.addChildNode(box)
        let hx = Float(a) * Float(s) / 2, hz = Float(b) * Float(s) / 2, hy = Float(c) * Float(s)
        let verts: [(SCNVector3, String)] = [
            (SCNVector3(-hx, 0, -hz), "A"), (SCNVector3(hx, 0, -hz), "B"),
            (SCNVector3(hx, 0, hz), "C"), (SCNVector3(-hx, 0, hz), "D"),
            (SCNVector3(-hx, hy, -hz), "E"), (SCNVector3(hx, hy, -hz), "F"),
            (SCNVector3(hx, hy, hz), "G"), (SCNVector3(-hx, hy, hz), "H")]
        for (v, name) in verts {
            let l = labelNode(name); l.position = SCNVector3(v.x * 1.12, v.y + 0.12, v.z * 1.12)
            parent.addChildNode(l)
        }
        let edges: [(Int, Int)] = [(0, 1), (1, 2), (2, 3), (3, 0), (4, 5), (5, 6), (6, 7), (7, 4),
                                    (0, 4), (1, 5), (2, 6), (3, 7)]
        for (i, j) in edges {
            parent.addChildNode(rodNode(from: verts[i].0, to: verts[j].0, r: 0.02,
                                        color: .white, edge: true))
        }
        return SCNVector3(0, hy / 2, 0)
    }

    /// 正四面体：底面中心在原点，顶点在上方；返回（球心，R，r）
    private func tetra(a: Double, color: UIColor, parent: SCNNode)
        -> (center: SCNVector3, R: Double, rIn: Double) {
        let s = True3D.tetraSphere(a: a)
        let h = s.h, scale: CGFloat = 1.1
        // 底面为边长 a 的等边三角形，外接圆半径 a/√3；顶点在底面中心正上方 h 处
        let rb = a / sqrt(3)
        let A = SCNVector3(0, Float(h) * Float(scale), 0)
        let B = SCNVector3(Float(rb * scale), 0, 0)
        let C = SCNVector3(Float(-rb * scale / 2), 0, Float(rb * scale * sqrt(3) / 2))
        let D = SCNVector3(Float(-rb * scale / 2), 0, Float(-rb * scale * sqrt(3) / 2))
        let verts: [(SCNVector3, String)] = [(A, "A"), (B, "B"), (C, "C"), (D, "D")]
        for (i, j) in [(0, 1), (0, 2), (0, 3), (1, 2), (2, 3), (3, 1)] {
            parent.addChildNode(rodNode(from: verts[i].0, to: verts[j].0, r: 0.02,
                                        color: .white, edge: true))
        }
        for (v, name) in verts {
            let l = labelNode(name)
            l.position = SCNVector3(v.x * 1.15, v.y + 0.12, v.z * 1.15)
            parent.addChildNode(l)
        }
        // 底面填充（半透明，便于看清立体）
        let base = SCNNode(geometry: SCNPlane(width: CGFloat(rb * 2 * scale),
                                              height: CGFloat(rb * 2 * scale)))
        base.geometry?.firstMaterial = mat(color, alpha: 0.12)
        base.position = SCNVector3(0, 0.01, 0)
        base.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        parent.addChildNode(base)
        // 球心在底面中心上方 h/4
        let center = SCNVector3(0, Float(h / 4) * Float(scale), 0)
        return (center, s.R, s.rIn)
    }

    /// 圆柱 / 圆锥：返回轴线中点（圆柱）或球心所在轴线点
    private func cylCone(shape: Double, r: Double, h: Double, color: UIColor,
                         parent: SCNNode) -> SCNVector3 {
        let s: CGFloat = 0.9
        let y0: CGFloat = 0, y1 = CGFloat(h) * s
        if shape < 0.5 {
            let cyl = cylinderNode(r: CGFloat(r) * s, h: CGFloat(h) * s, color: color, alpha: 0.85)
            cyl.position = SCNVector3(0, (y0 + y1) / 2, 0)
            parent.addChildNode(cyl)
            let lo = labelNode("O"); lo.position = SCNVector3(CGFloat(r) * s + 0.2, (y0 + y1) / 2, 0)
            parent.addChildNode(lo)
            return SCNVector3(0, (y0 + y1) / 2, 0)
        }
        let cone = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: CGFloat(r) * s,
                                             height: CGFloat(h) * s))
        cone.geometry?.firstMaterial = mat(color, alpha: 0.85)
        cone.position = SCNVector3(0, (y0 + y1) / 2, 0)
        parent.addChildNode(cone)
        let R = True3D.cylConeSphere(shape: 1, r: r, h: h).R
        // 圆锥外接球心在轴线上，距底面 (h − R) 处
        let cy = CGFloat(h - R) * s
        let lo = labelNode("O"); lo.position = SCNVector3(CGFloat(r) * s + 0.2, cy, 0)
        parent.addChildNode(lo)
        return SCNVector3(0, cy, 0)
    }

    /// 圆台 / 正四棱台：返回（球心，Rs，rIn）
    private func frustum(shape: Double, R: Double, r: Double, h: Double, color: UIColor,
                         parent: SCNNode) -> (center: SCNVector3, Rs: Double, rIn: Double?) {
        let s: CGFloat = 0.9
        let f = True3D.frustumSphere(R: R, r: r, h: h)
        let y0: CGFloat = 0, y1 = CGFloat(h) * s
        if shape < 0.5 {
            // 圆台：上下底圆柱 + 侧面用圆锥台（SCNCylinder 支持 topRadius/bottomRadius）
            let body = SCNNode(geometry: SCNCylinder(topRadius: CGFloat(r) * s,
                                                     bottomRadius: CGFloat(R) * s,
                                                     height: CGFloat(h) * s))
            body.geometry?.firstMaterial = mat(color, alpha: 0.85)
            body.position = SCNVector3(0, (y0 + y1) / 2, 0)
            parent.addChildNode(body)
        } else {
            // 正四棱台：底面外接圆半径 R → 边长 R√2；用 4 个梯形面示意（底面框 + 棱）
            let aBot = CGFloat(R * sqrt(2)) * s, aTop = CGFloat(r * sqrt(2)) * s
            let hb = aBot / 2, ht = aTop / 2
            let bot: [(SCNVector3, String)] = [
                (SCNVector3(-hb, 0, -hb), "A"), (SCNVector3(hb, 0, -hb), "B"),
                (SCNVector3(hb, 0, hb), "C"), (SCNVector3(-hb, 0, hb), "D")]
            let top: [(SCNVector3, String)] = [
                (SCNVector3(-ht, y1, -ht), "A₁"), (SCNVector3(ht, y1, -ht), "B₁"),
                (SCNVector3(ht, y1, ht), "C₁"), (SCNVector3(-ht, y1, ht), "D₁")]
            for (i, j) in [(0, 1), (1, 2), (2, 3), (3, 0)] {
                parent.addChildNode(rodNode(from: bot[i].0, to: bot[j].0, r: 0.02, color: .white, edge: true))
                parent.addChildNode(rodNode(from: top[i].0, to: top[j].0, r: 0.02, color: .white, edge: true))
            }
            for i in 0..<4 {
                parent.addChildNode(rodNode(from: bot[i].0, to: top[i].0, r: 0.02, color: .white, edge: true))
            }
            for (v, name) in bot + top {
                let l = labelNode(name)
                l.position = SCNVector3(v.x * 1.12, v.y + 0.12, v.z * 1.12)
                parent.addChildNode(l)
            }
        }
        let center = SCNVector3(0, CGFloat(f.x) * s, 0)
        return (center, f.Rs, f.rIn)
    }

    // ---- 化学反应：通用装置（反应器 + 液体 + 气泡 + 试剂标注），进程驱动 ----
    private func buildReaction() -> SCNNode {
        let g = SCNNode()
        let prog = p("prog", 50) / 100
        // 反应器主体（玻璃：半透明）+ 液体（颜色按反应区分）
        let liquidColor: UIColor
        switch model.id {
        case "chem-rxn-haber-3d": liquidColor = UIColor(red: 0.2, green: 0.55, blue: 0.85, alpha: 1)
        case "chem-rxn-sulfuric-3d": liquidColor = UIColor(red: 0.85, green: 0.6, blue: 0.15, alpha: 1)
        case "chem-rxn-chloralkali-3d": liquidColor = UIColor(red: 0.15, green: 0.75, blue: 0.55, alpha: 1)
        case "chem-rxn-iron-3d": liquidColor = UIColor(red: 0.85, green: 0.3, blue: 0.15, alpha: 1)
        case "chem-rxn-ammonia-3d": liquidColor = UIColor(red: 0.6, green: 0.75, blue: 0.9, alpha: 1)
        default: liquidColor = UIColor(red: 0.5, green: 0.7, blue: 0.95, alpha: 1)
        }
        let glass = cylinderNode(r: 1.1, h: 3.0, color: .white, alpha: 0.14)
        glass.position = SCNVector3(0, 1.5, 0)
        g.addChildNode(glass)
        // 液面随进程上升（产物量示意）
        let liquidH = 0.6 + 1.6 * CGFloat(prog)
        let liquid = cylinderNode(r: 1.0, h: liquidH, color: liquidColor, alpha: 0.8)
        liquid.position = SCNVector3(0, liquidH / 2, 0)
        g.addChildNode(liquid)
        // 气泡：数量随进程增加，高度不超过液面
        let bubbleCount = Int(prog * 12)
        for i in 0..<bubbleCount {
            let ang = Double(i) * 2.4
            let bub = sphereNode(r: 0.07, color: .white, alpha: 0.75)
            bub.position = SCNVector3(Float(0.7 * cos(ang)),
                                      Float(min(0.4 + Double(i) * 0.18, Double(liquidH) - 0.15)),
                                      Float(0.7 * sin(ang)))
            g.addChildNode(bub)
        }
        // 顶部冷凝管 / 导管示意
        g.addChildNode(rodNode(from: SCNVector3(0, 3.0, 0), to: SCNVector3(1.6, 3.6, 0),
                               r: 0.06, color: .lightGray))
        // 标注：装置 + 试剂
        if let app = model.data.apparatus {
            let la = labelNode(app); la.position = SCNVector3(-1.6, 3.4, 0); g.addChildNode(la)
        }
        if let reagents = model.data.reagents {
            for (i, r) in reagents.prefix(3).enumerated() {
                let l = labelNode(r); l.position = SCNVector3(1.4, Float(2.2 - Double(i) * 0.5), 0)
                g.addChildNode(l)
            }
        }
        let lp = labelNode("进程 \(Int(prog * 100))%")
        lp.position = SCNVector3(-1.6, 0.4, 0)
        g.addChildNode(lp)
        return g
    }

    // ---- 有丝分裂：6 条示意染色体（实际 46 条见读数），按时期排布 ----
    private func buildMitosis() -> SCNNode {
        let g = SCNNode()
        let phase = Int(p("phase", 2))
        let prog = p("prog", 50) / 100
        // 细胞轮廓（半透明球）+ 两极
        let cell = sphereNode(r: 2.2, color: UIColor(red: 0.4, green: 0.7, blue: 0.9, alpha: 1),
                              alpha: 0.10)
        g.addChildNode(cell)
        let poleL = sphereNode(r: 0.12, color: .systemYellow)
        poleL.position = SCNVector3(-1.9, 0, 0); g.addChildNode(poleL)
        let poleR = sphereNode(r: 0.12, color: .systemYellow)
        poleR.position = SCNVector3(1.9, 0, 0); g.addChildNode(poleR)
        // 6 条示意染色体（X 形：两根短杆交叉），按时期排布
        let n = 6
        for i in 0..<n {
            let ang = Double(i) / Double(n) * 2 * Double.pi
            var pos: SCNVector3
            switch phase {
            case 0: // 间期：散在核内（染色质态，示意为小点）
                pos = SCNVector3(Float(0.9 * cos(ang)), Float(0.7 * sin(ang * 1.7)), Float(0.5 * sin(ang)))
            case 1: // 前期：凝缩，散在
                pos = SCNVector3(Float(1.2 * cos(ang)), Float(1.0 * sin(ang)), Float(0.6 * sin(ang * 2)))
            case 2: // 中期：着丝粒排赤道板（x=0 平面）
                pos = SCNVector3(0, Float(1.1 * sin(ang)), Float(1.1 * cos(ang)))
            case 3: // 后期：两组移向两极（进程驱动分离程度）
                let side: Float = i % 2 == 0 ? -1 : 1
                pos = SCNVector3(side * Float(0.3 + 1.2 * prog),
                                 Float(1.0 * sin(ang)), Float(1.0 * cos(ang)))
            default: // 末期：两簇在两极附近
                let side: Float = i % 2 == 0 ? -1 : 1
                pos = SCNVector3(side * 1.5, Float(0.5 * sin(ang)), Float(0.5 * cos(ang)))
            }
            let chrom = chromosomeNode(color: phase == 3
                ? UIColor(red: 1, green: 0.45, blue: 0.35, alpha: 1)
                : UIColor(red: 0.75, green: 0.45, blue: 0.95, alpha: 1))
            chrom.position = pos
            g.addChildNode(chrom)
            // 纺锤丝（两极 → 染色体），中期以后可见
            if phase >= 1 {
                g.addChildNode(rodNode(from: SCNVector3(-1.9, 0, 0), to: pos, r: 0.012,
                                       color: .lightGray, alpha: 0.6))
                g.addChildNode(rodNode(from: SCNVector3(1.9, 0, 0), to: pos, r: 0.012,
                                       color: .lightGray, alpha: 0.6))
            }
        }
        let phases = ["间期", "前期", "中期", "后期", "末期"]
        let lp = labelNode(phases[min(max(phase, 0), 4)])
        lp.position = SCNVector3(0, 2.6, 0)
        g.addChildNode(lp)
        return g
    }

    /// 一条 X 形染色体（两根交叉短杆）
    private func chromosomeNode(color: UIColor) -> SCNNode {
        let g = SCNNode()
        g.addChildNode(rodNode(from: SCNVector3(-0.16, -0.16, 0), to: SCNVector3(0.16, 0.16, 0),
                               r: 0.045, color: color))
        g.addChildNode(rodNode(from: SCNVector3(-0.16, 0.16, 0), to: SCNVector3(0.16, -0.16, 0),
                               r: 0.045, color: color))
        return g
    }

    // ---- 小球 + 光滑圆槽：圆弧槽 + 小球（进程驱动上下）+ 槽体反冲 ----
    private func buildGroove() -> SCNNode {
        let g = SCNNode()
        let v0 = p("v0", 5), m = p("m", 1), M = p("M", 2), Rg = p("Rg", 1)
        let ro = True3D.grooveReadouts(v0: v0, m: m, M: M, Rg: Rg)
        let prog = p("prog", 50) / 100
        let s: CGFloat = 1.2
        // 地面
        let ground = boxNode(7, 0.12, 2.4, color: UIColor(red: 0.14, green: 0.18, blue: 0.21, alpha: 1))
        ground.position = SCNVector3(0, -0.06, 0)
        g.addChildNode(ground)
        // 圆槽：四分之一圆弧轨道（圆心在 (0, Rg·s)，从槽底到槽口 90°）
        // SCNTorus 只有整圆，做不出四分之一弧，故用沿弧线排布的小球串表示轨道。
        let recoil = Float(-0.4 * (m / (m + M)) * sin(Double.pi * prog))
        for i in 0...24 {
            let a = Double(i) / 24 * Double.pi / 2
            let bead = sphereNode(r: 0.06,
                                  color: UIColor(red: 0.11, green: 0.60, blue: 0.67, alpha: 1))
            bead.position = SCNVector3(recoil + Float(Rg * s) * Float(sin(a)),
                                       Float(Rg * s) * Float(1 - cos(a)) + 0.06, 0)
            g.addChildNode(bead)
        }
        // 小球：沿圆弧上下，θ = θmax·sin(π·进程)
        let thetaMax = ro.leavesGroove ? Double.pi / 2 : acos(max(-1, min(1, 1 - ro.hMax / Rg)))
        let theta = thetaMax * sin(Double.pi * prog)
        let ballR: CGFloat = 0.22
        let bx = recoil + Float(Rg * s) * Float(sin(theta))
        let by = Float(Rg * s) * Float(1 - cos(theta)) + Float(ballR)
        let ball = sphereNode(r: ballR, color: UIColor(red: 1, green: 0.36, blue: 0.36, alpha: 1))
        ball.position = SCNVector3(bx, by, 0)
        g.addChildNode(ball)
        let lb = labelNode("小球 m=\(String(format: "%.1f", m))kg")
        lb.position = SCNVector3(bx + 0.3, by + 0.3, 0)
        g.addChildNode(lb)
        let lg = labelNode("圆槽 M=\(String(format: "%.1f", M))kg  h_max=\(String(format: "%.2f", ro.hMax))m")
        lg.position = SCNVector3(-2.6, CGFloat(Rg) * s + 0.6, 0)
        g.addChildNode(lg)
        if ro.leavesGroove {
            let lw = labelNode("⚠ h_max ≥ 槽半径，小球会冲出槽口")
            lw.position = SCNVector3(-2.6, CGFloat(Rg) * s + 0.2, 0)
            g.addChildNode(lw)
        }
        return g
    }

    // MARK: - Coordinator（每帧按相机位置切换棱的虚实）

    class Coordinator: NSObject, SCNSceneRendererDelegate {
        var content: SCNNode?
        var cameraNode: SCNNode?
        /// （棱节点，棱中点相对立体中心的位置）：虚实判定用
        var edgeNodes: [(node: SCNNode, mid: SCNVector3)] = []
        var solidCenter = SCNVector3(0, 0.7, 0)

        func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
            // 远离相机的棱（被立体遮挡的一侧）变暗变淡，近侧棱保持亮色；
            // SceneKit 无课本式虚线，此处以明暗区分虚实（已知差异，见报告）。
            guard let cam = cameraNode else { return }
            let camPos = cam.position
            for (node, mid) in edgeNodes {
                let dx = mid.x - solidCenter.x, dy = mid.y - solidCenter.y, dz = mid.z - solidCenter.z
                let cx = camPos.x - solidCenter.x, cy = camPos.y - solidCenter.y,
                    cz = camPos.z - solidCenter.z
                let facing = dx * cx + dy * cy + dz * cz > 0
                node.geometry?.firstMaterial?.diffuse.contents =
                    facing ? UIColor.white : UIColor(white: 1, alpha: 0.35)
                node.geometry?.firstMaterial?.transparency = facing ? 1 : 0.45
            }
        }
    }
}

// MARK: - 真 3D 实时读数面板（与场景用同一套纯函数）

struct True3DReadoutView: View {
    var model: DemoModel
    var params: [String: Double]
    var progress: Double

    private func p(_ k: String, _ def: Double) -> Double { params[k] ?? def }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(readouts, id: \.self) { line in
                Text(line).font(.subheadline.monospacedDigit())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var readouts: [String] {
        switch model.data.scene ?? "" {
        case "field3d":
            let v5 = p("v", 4), B = p("B", 0.6), E = p("E", 0)
            let traj = True3D.fieldTrajectory(x0: p("x0", 0), y0: p("y0", 0),
                                              thetaDeg: p("theta", 90), v5: v5, B: B, E: E)
            let idx = min(max(Int(progress * Double(max(traj.points.count - 1, 0))), 0),
                          max(traj.points.count - 1, 0))
            let pos = traj.points.isEmpty ? SCNVector3(0, 0, 0) : traj.points[idx]
            let spd = traj.speeds.isEmpty ? 0 : traj.speeds[idx]
            return [
                "回旋半径 r = \(String(format: "%.2f", True3D.protonRadiusCm(v5: v5, B: B))) cm",
                "回旋周期 T = \(String(format: "%.0f", True3D.protonPeriodNs(B: B))) ns",
                "当前位置 (x, y) = (\(String(format: "%.2f", pos.x)), \(String(format: "%.2f", pos.y)))",
                "瞬时速率 v = \(String(format: "%.2f", spd / 1e5)) ×10⁵ m/s　电场 E = \(String(format: "%.0f", E)) V/m",
            ]
        case "sphere3d":
            switch model.data.shape ?? "" {
            case "cuboid":
                let (R, rIn) = True3D.cuboidSphere(a: p("a", 3), b: p("b", 2), c: p("c", 4))
                return ["外接球 R = \(String(format: "%.2f", R))（球心：体对角线中点）",
                        rIn.map { "内切球 r = \(String(format: "%.2f", $0))" }
                            ?? "内切球：无（仅正方体有内切球）"]
            case "tetra":
                let t = True3D.tetraSphere(a: p("a", 2))
                return ["外接球 R = \(String(format: "%.2f", t.R))　内切球 r = \(String(format: "%.2f", t.rIn))",
                        "R : r = 3 : 1　球心在底面中心上方 h/4 = \(String(format: "%.2f", t.h / 4)) 处"]
            case "cylcone":
                let (R, rIn) = True3D.cylConeSphere(shape: p("shape", 0), r: p("r", 1), h: p("h", 3))
                return ["外接球 R = \(String(format: "%.2f", R))",
                        rIn.map { "内切球 r = \(String(format: "%.2f", $0))" }
                            ?? "内切球：无（圆柱须 h = 2r）"]
            default:
                let f = True3D.frustumSphere(R: p("R", 2), r: p("r", 1), h: p("h", 3))
                return ["外接球 R = \(String(format: "%.2f", f.Rs))　球心距下底 x = \(String(format: "%.2f", f.x))",
                        f.rIn.map { "内切球 r = \(String(format: "%.2f", $0))（母线 l = R+r 时存在）" }
                            ?? "内切球：无（须母线 l = R+r）"]
            }
        case "groove3d":
            let ro = True3D.grooveReadouts(v0: p("v0", 5), m: p("m", 1), M: p("M", 2), Rg: p("Rg", 1))
            return ["共同速度 V₁ = \(String(format: "%.2f", ro.V1)) m/s　系统动量 p = \(String(format: "%.2f", p("m", 1) * p("v0", 5))) kg·m/s",
                    "最大高度 h_max = \(String(format: "%.2f", ro.hMax)) m（槽半径 \(String(format: "%.2f", p("Rg", 1))) m）"
                        + (ro.leavesGroove ? "　⚠ 小球冲出槽口" : "")]
        case "mitosis3d":
            let m = True3D.mitosisReadouts(phase: Int(p("phase", 2)))
            return ["染色体 \(m.chromosomes) 条　染色单体 \(m.chromatids) 条　DNA \(m.dna)",
                    "时期：第 \(Int(p("phase", 2)) + 1) 期 / 共 5 期"]
        default: // reaction3d：参数回显 + 进程
            guard !model.params.isEmpty else { return [] }
            return ["当前：\(model.params.map { "\($0.label)：\(String(format: "%g", p($0.k, $0.def)))" }.joined(separator: "　"))"]
        }
    }
}

// MARK: - 复合场数值输入（入射点 / 方向 / 速度 / 场强可直接输数字，与滑杆同步）

struct True3DFieldNumberFields: View {
    @Binding var params: [String: Double]
    @State private var texts: [String: String] = [:]

    private let keys: [(String, String)] = [
        ("x0", "入射点 x₀"), ("y0", "入射点 y₀"), ("theta", "方向角 θ°"),
        ("v", "速率 v（×10⁵ m/s）"), ("B", "磁感应强度 B（T）"), ("E", "电场 E（V/m）"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("数值输入（与上方滑杆同步）").font(.subheadline.bold())
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(keys, id: \.0) { key, label in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(label).font(.caption).foregroundStyle(.secondary)
                        TextField(label, text: Binding(
                            get: { texts[key] ?? String(format: "%g", params[key] ?? 0) },
                            set: { new in
                                texts[key] = new
                                if let v = Double(new) { params[key] = v }
                            }
                        ))
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)
                        .frame(minHeight: 44)
                    }
                }
            }
        }
        .onAppear {
            for (key, _) in keys { texts[key] = String(format: "%g", params[key] ?? 0) }
        }
        .onChange(of: params) { _, newParams in
            // 只同步“文本解析值 ≠ 新参数值”的格子，避免打断正在输入的数字（如 "1."）
            for (key, _) in keys {
                if Double(texts[key] ?? "") != newParams[key] {
                    texts[key] = String(format: "%g", newParams[key] ?? 0)
                }
            }
        }
    }
}
