import SceneKit
import SwiftUI
import UIKit

// MARK: - 模型场景搭建（参数滑杆实时重建内容节点）
// 函数曲线画在 xy 平面并叠加 3D 曲面/旋转感；圆锥曲线画焦点/准线/
// 渐近线；立体几何隐藏棱虚线、顶点字母齐全、面半透明。

/// 四开关：标注 / 坐标系 / 数值 / 网格；全关即纯模型模式
struct SceneOptions: Equatable {
    var showLabels: Bool = true
    var showAxes: Bool = true
    var showValues: Bool = true
    var showGrid: Bool = true

    var isPure: Bool { !showLabels && !showAxes && !showValues && !showGrid }
}

enum MathSceneBuilder {
    /// 是否立体类场景（坐标轴缩小放角落，不遮挡主体）
    private static func isSolidScene(model: MathModel) -> Bool {
        let solidKinds: [ModelKind] = [.prism, .pyramid, .tetrahedron,
                                       .cylinderCone, .sphereCircum, .sphereIn,
                                       .dihedral, .conicSection]
        if solidKinds.contains(model.kind) { return true }
        let prefixes = ["solid-", "tet-", "circ-", "insc-", "coord-", "rel-",
                        "conic-double-cone"]
        return prefixes.contains { model.id.hasPrefix($0) }
    }

    static func build(model: MathModel, params p: ModelParams,
                      options: SceneOptions) -> SCNNode {
        let root = SCNNode()
        if options.showAxes {
            if isSolidScene(model: model) {
                let axes = NodeKit.axes(extent: 1.15, grid: false)
                axes.position = Vec3(-4.35, -2.95, -2.6).scn
                root.addChildNode(axes)
            } else {
                root.addChildNode(NodeKit.axes(grid: false))
            }
        }
        if options.showGrid {
            root.addChildNode(floorGrid())
        }
        // 线B 注册表优先：197 个数据专题逐个专属场景
        if let spec = MathScenesB.spec(id: model.id) {
            root.addChildNode(spec.build(p, options))
            return root
        }
        switch model.kind {
        case .quadratic: root.addChildNode(quadratic(p, options))
        case .sine: root.addChildNode(sine(p, options))
        case .exponential: root.addChildNode(exponential(p, options))
        case .logarithm: root.addChildNode(logarithm(p, options))
        case .power: root.addChildNode(power(p, options))
        case .absolute: root.addChildNode(absolute(p, options))
        case .derivative: root.addChildNode(derivative(p, options))
        case .conicSection: root.addChildNode(conicSection(p, options))
        case .circle: root.addChildNode(circle(p, options))
        case .ellipse: root.addChildNode(ellipse(p, options))
        case .hyperbola: root.addChildNode(hyperbola(p, options))
        case .parabola: root.addChildNode(parabola(p, options))
        case .prism: root.addChildNode(prism(p, options))
        case .pyramid: root.addChildNode(pyramid(p, options))
        case .tetrahedron: root.addChildNode(tetrahedron(p, options))
        case .cylinderCone: root.addChildNode(cylinderCone(p, options))
        case .sphereCircum: root.addChildNode(sphereCircum(p, options))
        case .sphereIn: root.addChildNode(sphereIn(p, options))
        case .dihedral: root.addChildNode(dihedral(p, options))
        case .unitCircle: root.addChildNode(unitCircle(p, options))
        case .vector3D: root.addChildNode(vector3D(p, options))
        case .normalCurve: root.addChildNode(normalCurve(p, options))
        case .genericCurve: root.addChildNode(noScenePlaceholder(model, options))
        }
        return root
    }

    /// 地面网格（四开关「网格」）
    private static func floorGrid() -> SCNNode {
        let root = SCNNode()
        var t = -6.0
        while t <= 6.01 {
            root.addChildNode(NodeKit.tube(from: Vec3(t, -2.98, -6),
                                           to: Vec3(t, -2.98, 6),
                                           radius: 0.009, hex: Math3D.slateHex,
                                           emissive: 0, alpha: 0.32))
            root.addChildNode(NodeKit.tube(from: Vec3(-6, -2.98, t),
                                           to: Vec3(6, -2.98, t),
                                           radius: 0.009, hex: Math3D.slateHex,
                                           emissive: 0, alpha: 0.32))
            t += 1.5
        }
        return root
    }

    /// 未注册 id 明说暂无专属场景，绝不画通用曲线冒充
    private static func noScenePlaceholder(_ model: MathModel,
                                           _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let frame = NodeKit.box(center: Vec3(0, 0, 0), size: Vec3(3.4, 3.4, 3.4),
                                hex: Math3D.slateHex, alpha: 0.12)
        root.addChildNode(frame)
        root.addChildNode(label("暂无立体演示", Vec3(0, 0.4, 0), o,
                                hex: Math3D.amberHex))
        root.addChildNode(label(model.title, Vec3(0, -0.45, 0), o,
                                hex: Math3D.slateHex))
        return root
    }

    // MARK: 通用采样曲线（断点自动分段）
    private static func curve(xFrom: Double, xTo: Double, steps: Int = 140,
                              radius: Double = 0.045, hex: UInt32,
                              f: (Double) -> Double?) -> SCNNode {
        let root = SCNNode()
        var run: [Vec3] = []
        func flush() {
            if run.count > 1 {
                root.addChildNode(NodeKit.polyline(run, radius: radius, hex: hex))
            }
            run = []
        }
        for i in 0...steps {
            let x = xFrom + (xTo - xFrom) * Double(i) / Double(steps)
            guard let y = f(x), y.isFinite, abs(y) <= 3.8 else { flush(); continue }
            if let last = run.last, abs(y - last.y) > 1.4 { flush() }
            run.append(Vec3(x, y, 0))
        }
        flush()
        return root
    }

    private static func label(_ text: String, _ p: Vec3, _ options: SceneOptions,
                              hex: UInt32 = Math3D.whiteHex) -> SCNNode {
        options.showLabels ? LabelKit.label(text, at: p, hex: hex) : SCNNode()
    }

    // MARK: 函数
    private static func quadratic(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let a = abs(p.a) < 0.08 ? (p.a < 0 ? -0.08 : 0.08) : p.a
        root.addChildNode(curve(xFrom: -3.6, xTo: 3.6, hex: Math3D.cyanHex) {
            a * $0 * $0 + p.b * $0 + p.c
        })
        // 旋转抛物面（3D 曲面感，半透明）
        let vx = -p.b / (2 * a)
        let vy = p.c - p.b * p.b / (4 * a)
        root.addChildNode(NodeKit.surface(xRange: -2.6...2.6, zRange: -2.6...2.6,
                                          steps: 30, hex: Math3D.indigoHex) { x, z in
            let r2 = (x - vx) * (x - vx) + z * z
            return min(max(a * r2 + vy, -3.4), 3.6)
        })
        root.addChildNode(NodeKit.sphere(at: Vec3(vx, vy, 0), radius: 0.11, hex: Math3D.amberHex))
        root.addChildNode(label("顶点", Vec3(vx + 0.55, vy + 0.3, 0), o, hex: Math3D.amberHex))
        root.addChildNode(NodeKit.tube(from: Vec3(vx, -3.2, 0), to: Vec3(vx, 3.4, 0),
                                       radius: 0.022, hex: Math3D.roseHex, dashed: true))
        root.addChildNode(label("对称轴", Vec3(vx + 0.7, 3.1, 0), o, hex: Math3D.roseHex))
        return root
    }

    private static func sine(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        root.addChildNode(curve(xFrom: -4.2, xTo: 4.2, hex: Math3D.violetHex) {
            p.a * sin(p.b * $0 + p.c)
        })
        // 振幅包络虚线
        for sign in [1.0, -1.0] {
            root.addChildNode(NodeKit.tube(from: Vec3(-4.2, sign * p.a, 0),
                                           to: Vec3(4.2, sign * p.a, 0),
                                           radius: 0.02, hex: Math3D.amberHex, dashed: true))
        }
        root.addChildNode(label("A", Vec3(-4.0, p.a + 0.35, 0), o, hex: Math3D.amberHex))
        // 波纹曲面
        root.addChildNode(NodeKit.surface(xRange: -4...4, zRange: -2.2...2.2,
                                          steps: 36, hex: Math3D.indigoHex) { x, z in
            p.a * 0.55 * sin(p.b * x + p.c) * cos(z * 0.7) - 0.2
        })
        return root
    }

    private static func exponential(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let a = max(p.a, 0.05)
        root.addChildNode(curve(xFrom: -4, xTo: 3.4, hex: Math3D.mintHex) { pow(a, $0) - 1.6 })
        root.addChildNode(NodeKit.sphere(at: Vec3(0, -0.6, 0), radius: 0.1, hex: Math3D.amberHex))
        root.addChildNode(label("(0,1)", Vec3(0.65, -0.35, 0), o, hex: Math3D.amberHex))
        root.addChildNode(NodeKit.tube(from: Vec3(-4.2, -1.6, 0), to: Vec3(4.2, -1.6, 0),
                                       radius: 0.02, hex: Math3D.roseHex, dashed: true))
        root.addChildNode(label("渐近线", Vec3(-3.4, -1.25, 0), o, hex: Math3D.roseHex))
        return root
    }

    private static func logarithm(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let a = max(p.a, 0.05)
        let base = abs(a - 1) < 0.06 ? 1.06 : a
        root.addChildNode(curve(xFrom: 0.04, xTo: 4.2, hex: Math3D.cyanHex) {
            log($0) / log(base)
        })
        // 互为反函数的指数曲线（淡）+ y=x 对称轴
        root.addChildNode(curve(xFrom: -3.4, xTo: 2.6, radius: 0.03, hex: Math3D.slateHex) {
            pow(base, $0)
        })
        root.addChildNode(NodeKit.tube(from: Vec3(-3.4, -3.4, 0), to: Vec3(3.6, 3.6, 0),
                                       radius: 0.02, hex: Math3D.amberHex, dashed: true))
        root.addChildNode(label("y=x", Vec3(3.1, 2.7, 0), o, hex: Math3D.amberHex))
        root.addChildNode(NodeKit.sphere(at: Vec3(1, 0, 0), radius: 0.1, hex: Math3D.amberHex))
        root.addChildNode(label("(1,0)", Vec3(1.55, 0.35, 0), o, hex: Math3D.amberHex))
        return root
    }

    private static func power(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        root.addChildNode(curve(xFrom: 0.02, xTo: 3.4, hex: Math3D.roseHex) { pow($0, p.a) - 0.4 })
        root.addChildNode(NodeKit.sphere(at: Vec3(1, 0.6, 0), radius: 0.1, hex: Math3D.amberHex))
        root.addChildNode(label("(1,1)", Vec3(1.6, 0.95, 0), o, hex: Math3D.amberHex))
        return root
    }

    private static func absolute(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        root.addChildNode(curve(xFrom: -4, xTo: 4, hex: Math3D.amberHex) {
            p.a * abs($0 - p.b) + p.c
        })
        root.addChildNode(NodeKit.sphere(at: Vec3(p.b, p.c, 0), radius: 0.11, hex: Math3D.roseHex))
        root.addChildNode(label("顶点", Vec3(p.b + 0.6, p.c + 0.35, 0), o, hex: Math3D.roseHex))
        return root
    }

    private static func derivative(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let f: (Double) -> Double = { ($0 * $0 * $0 - 3 * $0) * 0.55 }
        root.addChildNode(curve(xFrom: -2.5, xTo: 2.5, hex: Math3D.cyanHex, f: f))
        let x0 = p.a
        let y0 = f(x0)
        let slope = (3 * x0 * x0 - 3) * 0.55
        let dx = 1.5 / sqrt(1 + slope * slope)
        root.addChildNode(NodeKit.tube(from: Vec3(x0 - dx, y0 - slope * dx, 0),
                                       to: Vec3(x0 + dx, y0 + slope * dx, 0),
                                       radius: 0.04, hex: Math3D.amberHex))
        root.addChildNode(NodeKit.sphere(at: Vec3(x0, y0, 0), radius: 0.12, hex: Math3D.roseHex))
        root.addChildNode(label("切点", Vec3(x0 + 0.55, y0 + 0.4, 0), o, hex: Math3D.roseHex))
        for ex in [-1.0, 1.0] {
            root.addChildNode(NodeKit.sphere(at: Vec3(ex, f(ex), 0), radius: 0.08,
                                             hex: Math3D.mintHex))
        }
        root.addChildNode(label("极大", Vec3(-1.5, f(-1) + 0.4, 0), o, hex: Math3D.mintHex))
        root.addChildNode(label("极小", Vec3(1.5, f(1) - 0.45, 0), o, hex: Math3D.mintHex))
        return root
    }

    // MARK: 圆锥曲线
    private static func conicSection(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        // 双圆锥（上下两锥，半透明玻璃 + 母线）
        for sign in [1.0, -1.0] {
            let cone = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: 2.1,
                                                 height: 3.1))
            cone.geometry?.materials = [Math3D.glassMaterial(Math3D.indigoHex, alpha: 0.20)]
            cone.position = Vec3(0, sign * 1.55, 0).scn
            if sign < 0 { cone.eulerAngles.x = .pi }
            root.addChildNode(cone)
            for k in 0..<8 {
                let t = Double(k) * .pi / 4
                root.addChildNode(NodeKit.tube(
                    from: Vec3(0, 0, 0),
                    to: Vec3(2.1 * cos(t), sign * 3.1, 2.1 * sin(t)),
                    radius: 0.014, hex: Math3D.cyanHex, emissive: 0.25, alpha: 0.6))
            }
        }
        root.addChildNode(NodeKit.tube(from: Vec3(0, -3.5, 0), to: Vec3(0, 3.5, 0),
                                       radius: 0.025, hex: Math3D.slateHex, dashed: true))
        root.addChildNode(label("轴", Vec3(0.45, 3.45, 0), o, hex: Math3D.slateHex))
        // 截平面（倾角滑杆）+ 截线（随倾角在圆/椭圆/抛物线/双曲线间连续变化）
        let tilt = p.a * .pi / 180
        let planeNode = SCNNode()
        planeNode.position = Vec3(0, 1.15, 0).scn
        planeNode.eulerAngles.z = Float(tilt)
        let plane = NodeKit.box(center: Vec3(0, 0, 0), size: Vec3(5.6, 0.05, 4.4),
                                hex: Math3D.amberHex, alpha: 0.18)
        planeNode.addChildNode(plane)
        let e = min(sin(tilt) / sin(56 * .pi / 180), 1.9) // 母线倾角约 56° 为临界
        var pts: [Vec3] = []
        if e < 0.98 {
            let aE = 1.35 / max(1 - e * e * 0.55, 0.35)
            let bE = aE * sqrt(max(1 - e * e, 0.04))
            for i in 0...90 {
                let t = Double(i) / 90 * 2 * .pi
                pts.append(Vec3(aE * cos(t), 0.06, bE * sin(t)))
            }
            planeNode.addChildNode(NodeKit.polyline(pts, radius: 0.05, hex: Math3D.roseHex))
        } else if e < 1.06 {
            for i in 0...70 {
                let z = -2.4 + 4.8 * Double(i) / 70
                pts.append(Vec3(0.42 * z * z - 1.1, 0.06, z))
            }
            planeNode.addChildNode(NodeKit.polyline(pts, radius: 0.05, hex: Math3D.roseHex))
        } else {
            for branch in [1.0, -1.0] {
                var branchPts: [Vec3] = []
                for i in 0...60 {
                    let z = -2.3 + 4.6 * Double(i) / 60
                    let x = branch * 0.85 * sqrt(1 + (z / 1.15) * (z / 1.15))
                    branchPts.append(Vec3(x, 0.06, z))
                }
                planeNode.addChildNode(NodeKit.polyline(branchPts, radius: 0.05,
                                                        hex: Math3D.roseHex))
            }
        }
        root.addChildNode(planeNode)
        let name = e < 0.12 ? "圆 e=0" : (e < 0.98 ? "椭圆 0<e<1"
                    : (e < 1.06 ? "抛物线 e=1" : "双曲线 e>1"))
        root.addChildNode(label(name, Vec3(0, 3.85, 0), o, hex: Math3D.roseHex))
        return root
    }

    private static func circle(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let center = Vec3(p.a, p.b, 0)
        var pts: [Vec3] = []
        for i in 0...100 {
            let t = Double(i) / 100 * 2 * .pi
            pts.append(Vec3(p.a + p.c * cos(t), p.b + p.c * sin(t), 0))
        }
        root.addChildNode(NodeKit.polyline(pts, radius: 0.05, hex: Math3D.cyanHex))
        root.addChildNode(NodeKit.sphere(at: center, radius: 0.1, hex: Math3D.amberHex))
        root.addChildNode(label("圆心", Vec3(p.a + 0.6, p.b + 0.3, 0), o, hex: Math3D.amberHex))
        let rim = Vec3(p.a + p.c * cos(0.7), p.b + p.c * sin(0.7), 0)
        root.addChildNode(NodeKit.tube(from: center, to: rim, radius: 0.03, hex: Math3D.amberHex))
        root.addChildNode(label("r", ((center + rim) * 0.5) + Vec3(0.25, 0.25, 0), o,
                                hex: Math3D.amberHex))
        // 直线 y = 0.5x + d 与弦
        root.addChildNode(NodeKit.tube(from: Vec3(-4.2, -2.1 + p.d, 0),
                                       to: Vec3(4.2, 2.1 + p.d, 0),
                                       radius: 0.035, hex: Math3D.roseHex))
        return root
    }

    private static func ellipse(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let a = max(p.a, p.b + 0.15)
        let b = min(p.b, a - 0.1)
        let c = sqrt(max(a * a - b * b, 0))
        var pts: [Vec3] = []
        for i in 0...110 {
            let t = Double(i) / 110 * 2 * .pi
            pts.append(Vec3(a * cos(t), b * sin(t), 0))
        }
        root.addChildNode(NodeKit.polyline(pts, radius: 0.05, hex: Math3D.violetHex))
        for sign in [1.0, -1.0] {
            root.addChildNode(NodeKit.sphere(at: Vec3(sign * c, 0, 0), radius: 0.1,
                                             hex: Math3D.amberHex))
            root.addChildNode(label(sign > 0 ? "F₂" : "F₁",
                                    Vec3(sign * c, -0.45, 0), o, hex: Math3D.amberHex))
        }
        // 两钉一线：曲线上一点到两焦点连线
        let t = 0.85
        let point = Vec3(a * cos(t), b * sin(t), 0)
        root.addChildNode(NodeKit.sphere(at: point, radius: 0.1, hex: Math3D.roseHex))
        root.addChildNode(label("P", point + Vec3(0.35, 0.3, 0), o, hex: Math3D.roseHex))
        root.addChildNode(NodeKit.tube(from: Vec3(-c, 0, 0), to: point,
                                       radius: 0.028, hex: Math3D.mintHex))
        root.addChildNode(NodeKit.tube(from: Vec3(c, 0, 0), to: point,
                                       radius: 0.028, hex: Math3D.mintHex))
        return root
    }

    private static func hyperbola(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let a = p.a, b = p.b
        let c = sqrt(a * a + b * b)
        for branch in [1.0, -1.0] {
            var pts: [Vec3] = []
            for i in 0...80 {
                let y = -3.2 + 6.4 * Double(i) / 80
                let x = branch * a * sqrt(1 + (y / b) * (y / b))
                if abs(x) <= 4.3 { pts.append(Vec3(x, y, 0)) }
            }
            root.addChildNode(NodeKit.polyline(pts, radius: 0.05, hex: Math3D.roseHex))
        }
        for sign in [1.0, -1.0] {
            root.addChildNode(NodeKit.tube(
                from: Vec3(-4.2, sign * (b / a) * -4.2, 0),
                to: Vec3(4.2, sign * (b / a) * 4.2, 0),
                radius: 0.022, hex: Math3D.slateHex, dashed: true))
            root.addChildNode(NodeKit.sphere(at: Vec3(sign * c, 0, 0), radius: 0.1,
                                             hex: Math3D.amberHex))
            root.addChildNode(label(sign > 0 ? "F₂" : "F₁",
                                    Vec3(sign * c, -0.45, 0), o, hex: Math3D.amberHex))
        }
        root.addChildNode(label("渐近线", Vec3(3.3, (b / a) * 3.3 + 0.35, 0), o,
                                hex: Math3D.slateHex))
        return root
    }

    private static func parabola(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let pp = max(p.a, 0.1)
        root.addChildNode(curve(xFrom: 0, xTo: 4.2, hex: Math3D.mintHex) { x in
            sqrt(2 * pp * x)
        })
        root.addChildNode(curve(xFrom: 0, xTo: 4.2, hex: Math3D.mintHex) { x in
            -sqrt(2 * pp * x)
        })
        root.addChildNode(NodeKit.sphere(at: Vec3(pp / 2, 0, 0), radius: 0.1,
                                         hex: Math3D.amberHex))
        root.addChildNode(label("焦点 F", Vec3(pp / 2 + 0.4, -0.45, 0), o, hex: Math3D.amberHex))
        root.addChildNode(NodeKit.tube(from: Vec3(-pp / 2, -3.4, 0),
                                       to: Vec3(-pp / 2, 3.4, 0),
                                       radius: 0.025, hex: Math3D.roseHex, dashed: true))
        root.addChildNode(label("准线", Vec3(-pp / 2 - 0.55, 3.0, 0), o, hex: Math3D.roseHex))
        // 等距演示点
        let x0 = 2.2
        let y0 = sqrt(2 * pp * x0)
        let point = Vec3(x0, y0, 0)
        root.addChildNode(NodeKit.sphere(at: point, radius: 0.1, hex: Math3D.violetHex))
        root.addChildNode(NodeKit.tube(from: point, to: Vec3(pp / 2, 0, 0),
                                       radius: 0.028, hex: Math3D.violetHex))
        root.addChildNode(NodeKit.tube(from: point, to: Vec3(-pp / 2, y0, 0),
                                       radius: 0.028, hex: Math3D.violetHex, dashed: true))
        root.addChildNode(label("P", point + Vec3(0.35, 0.3, 0), o, hex: Math3D.violetHex))
        return root
    }

    // MARK: 立体几何
    /// 多面体：面半透明 + 棱（隐藏棱虚线）+ 顶点字母
    private static func polyhedron(vertices: [Vec3], faces: [[Int]],
                                   edges: [(Int, Int, Bool)],
                                   names: [String], o: SceneOptions,
                                   faceHex: UInt32 = Math3D.indigoHex) -> SCNNode {
        let root = SCNNode()
        for face in faces {
            root.addChildNode(NodeKit.face(face.map { vertices[$0] }, hex: faceHex,
                                           alpha: 0.26))
        }
        for (i, j, hidden) in edges {
            root.addChildNode(NodeKit.tube(from: vertices[i], to: vertices[j],
                                           radius: 0.035,
                                           hex: hidden ? Math3D.slateHex : Math3D.cyanHex,
                                           dashed: hidden,
                                           emissive: hidden ? 0.1 : 0.45))
        }
        for (i, v) in vertices.enumerated() {
            root.addChildNode(NodeKit.sphere(at: v, radius: 0.07, hex: Math3D.whiteHex))
            if i < names.count {
                let outward = (v - Vec3(0, 0, 0)).normalized * 0.42
                root.addChildNode(label(names[i], v + outward + Vec3(0, 0.12, 0), o))
            }
        }
        return root
    }

    private static func prism(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        // 直三棱柱 ABC-A₁B₁C₁，底面直角三角形
        let x = p.a / 2, z = p.b / 2, h = p.c / 2
        let v = [Vec3(-x, -h, -z), Vec3(x, -h, -z), Vec3(-x, -h, z),
                 Vec3(-x, h, -z), Vec3(x, h, -z), Vec3(-x, h, z)]
        return polyhedron(
            vertices: v,
            faces: [[0, 1, 2], [3, 5, 4], [0, 3, 4, 1], [1, 4, 5, 2], [2, 5, 3, 0]],
            edges: [(0, 1, false), (1, 2, false), (2, 0, true),
                    (3, 4, false), (4, 5, false), (5, 3, false),
                    (0, 3, true), (1, 4, false), (2, 5, false)],
            names: ["A", "B", "C", "A₁", "B₁", "C₁"], o: o)
    }

    private static func pyramid(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let s = p.a / 2, h = p.b / 2
        let v = [Vec3(-s, -h, -s), Vec3(s, -h, -s), Vec3(s, -h, s), Vec3(-s, -h, s),
                 Vec3(0, h, 0)]
        let root = polyhedron(
            vertices: v,
            faces: [[0, 1, 2, 3], [0, 4, 1], [1, 4, 2], [2, 4, 3], [3, 4, 0]],
            edges: [(0, 1, false), (1, 2, false), (2, 3, false), (3, 0, true),
                    (0, 4, true), (1, 4, false), (2, 4, false), (3, 4, false)],
            names: ["A", "B", "C", "D", "P"], o: o, faceHex: Math3D.violetHex)
        // 高与斜高
        root.addChildNode(NodeKit.tube(from: Vec3(0, h, 0), to: Vec3(0, -h, 0),
                                       radius: 0.028, hex: Math3D.amberHex, dashed: true))
        root.addChildNode(label("高 h", Vec3(0.55, 0, 0), o, hex: Math3D.amberHex))
        root.addChildNode(NodeKit.tube(from: Vec3(0, h, 0), to: Vec3(0, -h, s),
                                       radius: 0.028, hex: Math3D.mintHex))
        root.addChildNode(label("斜高", Vec3(0.5, 0.1, s * 0.55), o, hex: Math3D.mintHex))
        return root
    }

    private static func tetrahedron(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        // 墙角模型：P 处三条棱两两垂直
        let origin = Vec3(-p.a / 2, -p.c / 2, -p.b / 2)
        let v = [origin,
                 origin + Vec3(p.a, 0, 0),
                 origin + Vec3(0, 0, p.b),
                 origin + Vec3(0, p.c, 0)]
        let root = polyhedron(
            vertices: v,
            faces: [[0, 1, 2], [0, 3, 1], [0, 2, 3], [1, 3, 2]],
            edges: [(0, 1, false), (0, 2, true), (0, 3, true),
                    (1, 2, false), (1, 3, false), (2, 3, false)],
            names: ["P", "A", "B", "C"], o: o, faceHex: Math3D.roseHex)
        // 补形长方体虚线框
        let far = origin + Vec3(p.a, p.c, p.b)
        let corners = [origin + Vec3(p.a, p.c, 0), origin + Vec3(p.a, 0, p.b),
                       origin + Vec3(0, p.c, p.b)]
        for corner in corners {
            root.addChildNode(NodeKit.tube(from: corner, to: far, radius: 0.02,
                                           hex: Math3D.slateHex, dashed: true, emissive: 0.1))
        }
        root.addChildNode(label("补形", far + Vec3(0.4, 0.35, 0), o, hex: Math3D.slateHex))
        return root
    }

    private static func cylinderCone(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let r = p.a, h = p.b
        // 左：圆柱；中：圆锥；右：球（同半径同高对照）
        let cyl = SCNNode(geometry: SCNCylinder(radius: CGFloat(r * 0.72),
                                                height: CGFloat(h)))
        cyl.geometry?.materials = [Math3D.glassMaterial(Math3D.cyanHex, alpha: 0.4)]
        cyl.position = Vec3(-2.5, 0, 0).scn
        root.addChildNode(cyl)
        root.addChildNode(label("圆柱", Vec3(-2.5, -h / 2 - 0.55, 0), o, hex: Math3D.cyanHex))

        let cone = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: CGFloat(r * 0.72),
                                             height: CGFloat(h)))
        cone.geometry?.materials = [Math3D.glassMaterial(Math3D.violetHex, alpha: 0.42)]
        cone.position = Vec3(0, 0, 0).scn
        root.addChildNode(cone)
        root.addChildNode(NodeKit.tube(from: Vec3(0, h / 2, 0), to: Vec3(r * 0.72, -h / 2, 0),
                                       radius: 0.03, hex: Math3D.amberHex))
        root.addChildNode(label("母线 l", Vec3(r * 0.5 + 0.55, 0.2, 0), o, hex: Math3D.amberHex))
        root.addChildNode(label("圆锥", Vec3(0, -h / 2 - 0.55, 0), o, hex: Math3D.violetHex))

        let ball = SCNNode(geometry: SCNSphere(radius: CGFloat(r * 0.72)))
        ball.geometry?.materials = [Math3D.glassMaterial(Math3D.roseHex, alpha: 0.38)]
        ball.position = Vec3(2.5, 0, 0).scn
        root.addChildNode(ball)
        root.addChildNode(label("球", Vec3(2.5, -h / 2 - 0.55, 0), o, hex: Math3D.roseHex))
        return root
    }

    private static func sphereCircum(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let x = p.a / 2, y = p.c / 2, z = p.b / 2
        let radius = sqrt(x * x + y * y + z * z)
        let ball = SCNNode(geometry: SCNSphere(radius: CGFloat(radius)))
        ball.geometry?.materials = [Math3D.glassMaterial(Math3D.cyanHex, alpha: 0.16)]
        root.addChildNode(ball)
        // 内接长方体
        var v: [Vec3] = []
        for sx in [-1.0, 1.0] {
            for sy in [-1.0, 1.0] {
                for sz in [-1.0, 1.0] { v.append(Vec3(sx * x, sy * y, sz * z)) }
            }
        }
        // v 索引：sx 外层、sy 中层、sz 内层
        let edges: [(Int, Int, Bool)] = [
            (0, 1, true), (0, 2, true), (0, 4, true), (1, 3, false), (1, 5, false),
            (2, 3, false), (2, 6, true), (3, 7, false), (4, 5, false), (4, 6, false),
            (5, 7, false), (6, 7, false),
        ]
        for (i, j, hidden) in edges {
            root.addChildNode(NodeKit.tube(from: v[i], to: v[j], radius: 0.032,
                                           hex: hidden ? Math3D.slateHex : Math3D.amberHex,
                                           dashed: hidden, emissive: 0.4))
        }
        for vertex in v {
            root.addChildNode(NodeKit.sphere(at: vertex, radius: 0.07, hex: Math3D.whiteHex))
        }
        // 体对角线 = 直径
        root.addChildNode(NodeKit.tube(from: v[0], to: v[7], radius: 0.03,
                                       hex: Math3D.roseHex))
        root.addChildNode(NodeKit.sphere(at: Vec3(0, 0, 0), radius: 0.1, hex: Math3D.roseHex))
        root.addChildNode(label("球心 O", Vec3(0.75, 0.35, 0), o, hex: Math3D.roseHex))
        root.addChildNode(label("体对角线=2R", Vec3(0, -radius - 0.5, 0), o,
                                hex: Math3D.roseHex))
        return root
    }

    private static func sphereIn(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        // 正四棱锥 + 内切球（球心在高线上，与底面及侧面相切）
        let s = p.a / 2, h = p.b
        let baseY = -h / 2
        let v = [Vec3(-s, baseY, -s), Vec3(s, baseY, -s), Vec3(s, baseY, s),
                 Vec3(-s, baseY, s), Vec3(0, baseY + h, 0)]
        let root = polyhedron(
            vertices: v,
            faces: [[0, 1, 2, 3], [0, 4, 1], [1, 4, 2], [2, 4, 3], [3, 4, 0]],
            edges: [(0, 1, false), (1, 2, false), (2, 3, false), (3, 0, true),
                    (0, 4, true), (1, 4, false), (2, 4, false), (3, 4, false)],
            names: ["A", "B", "C", "D", "P"], o: o, faceHex: Math3D.mintHex)
        // 内切球半径：r = (底边心距 * h) / (斜高 + 底边心距) 的等体积结果
        let slant = sqrt(h * h + s * s)
        let r = s * h / (slant + s)
        let center = Vec3(0, baseY + r, 0)
        let ball = SCNNode(geometry: SCNSphere(radius: CGFloat(r)))
        ball.geometry?.materials = [Math3D.glassMaterial(Math3D.amberHex, alpha: 0.5)]
        ball.position = center.scn
        root.addChildNode(ball)
        root.addChildNode(NodeKit.sphere(at: center, radius: 0.08, hex: Math3D.roseHex))
        root.addChildNode(NodeKit.tube(from: center, to: Vec3(0, baseY, 0),
                                       radius: 0.028, hex: Math3D.roseHex, dashed: true))
        root.addChildNode(label("r", Vec3(0.45, baseY + r / 2, 0), o, hex: Math3D.roseHex))
        root.addChildNode(label("切点", Vec3(0.7, baseY + 0.1, 0), o, hex: Math3D.amberHex))
        return root
    }

    private static func dihedral(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        // 长方体一角建系 + 对角面 + 法向量
        let x = p.a, z = p.b, y = p.c
        let origin = Vec3(-x / 2, -y / 2, -z / 2)
        let v = [origin, origin + Vec3(x, 0, 0), origin + Vec3(x, 0, z),
                 origin + Vec3(0, 0, z), origin + Vec3(0, y, 0),
                 origin + Vec3(x, y, 0), origin + Vec3(x, y, z), origin + Vec3(0, y, z)]
        let root = polyhedron(
            vertices: v, faces: [],
            edges: [(0, 1, false), (1, 2, false), (2, 3, false), (3, 0, true),
                    (4, 5, false), (5, 6, false), (6, 7, false), (7, 4, false),
                    (0, 4, true), (1, 5, false), (2, 6, false), (3, 7, false)],
            names: ["O", "A", "B", "C", "D", "E", "F", "G"], o: o)
        // 对角面 O-E-F-C 高亮
        root.addChildNode(NodeKit.face([v[0], v[5], v[6], v[3]], hex: Math3D.violetHex,
                                       alpha: 0.34))
        // 建系坐标轴（原点 O 处）
        root.addChildNode(NodeKit.arrow(from: v[0], to: v[0] + Vec3(x + 0.7, 0, 0),
                                        hex: Math3D.cyanHex, radius: 0.03))
        root.addChildNode(NodeKit.arrow(from: v[0], to: v[0] + Vec3(0, 0, z + 0.7),
                                        hex: Math3D.amberHex, radius: 0.03))
        root.addChildNode(NodeKit.arrow(from: v[0], to: v[0] + Vec3(0, y + 0.7, 0),
                                        hex: Math3D.roseHex, radius: 0.03))
        root.addChildNode(label("x", v[0] + Vec3(x + 1.0, 0, 0), o, hex: Math3D.cyanHex))
        root.addChildNode(label("y", v[0] + Vec3(0, 0, z + 1.0), o, hex: Math3D.amberHex))
        root.addChildNode(label("z", v[0] + Vec3(0, y + 1.0, 0), o, hex: Math3D.roseHex))
        // 法向量（对角面法向方向示意）
        let center = (v[0] + v[6]) * 0.5
        let n = perpendicular(v[5] - v[0], v[3] - v[0]).normalized
        root.addChildNode(NodeKit.arrow(from: center, to: center + n * 1.7,
                                        hex: Math3D.mintHex, radius: 0.04))
        root.addChildNode(label("n", center + n * 1.95, o, hex: Math3D.mintHex))
        return root
    }

    // MARK: 三角·向量·概率
    private static func unitCircle(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let r = 2.0
        var pts: [Vec3] = []
        for i in 0...100 {
            let t = Double(i) / 100 * 2 * .pi
            pts.append(Vec3(r * cos(t), r * sin(t), 0))
        }
        root.addChildNode(NodeKit.polyline(pts, radius: 0.04, hex: Math3D.cyanHex))
        let t = p.a * .pi / 180
        let point = Vec3(r * cos(t), r * sin(t), 0)
        root.addChildNode(NodeKit.tube(from: Vec3(0, 0, 0), to: point,
                                       radius: 0.035, hex: Math3D.amberHex))
        root.addChildNode(NodeKit.sphere(at: point, radius: 0.11, hex: Math3D.roseHex))
        root.addChildNode(label("P(cosα, sinα)", point + Vec3(0.9, 0.35, 0), o,
                                hex: Math3D.roseHex))
        // 正弦线 / 余弦线
        root.addChildNode(NodeKit.tube(from: point, to: Vec3(point.x, 0, 0),
                                       radius: 0.03, hex: Math3D.mintHex, dashed: true))
        root.addChildNode(label("sinα", Vec3(point.x + 0.55, point.y / 2, 0), o,
                                hex: Math3D.mintHex))
        root.addChildNode(NodeKit.tube(from: Vec3(0, 0, 0), to: Vec3(point.x, 0, 0),
                                       radius: 0.045, hex: Math3D.violetHex))
        root.addChildNode(label("cosα", Vec3(point.x / 2, -0.45, 0), o,
                                hex: Math3D.violetHex))
        // 右侧同步正弦曲线
        root.addChildNode(curve(xFrom: 2.7, xTo: 4.6, radius: 0.035, hex: Math3D.roseHex) {
            r * sin(($0 - 2.7) * 2.2)
        })
        return root
    }

    private static func vector3D(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let theta = p.c * .pi / 180
        let aEnd = Vec3(p.a, 0.6, 0.4)
        let bDir = Vec3(cos(theta), sin(theta) * 0.85, sin(theta) * 0.5).normalized
        let bEnd = bDir * p.b
        root.addChildNode(NodeKit.arrow(from: Vec3(0, 0, 0), to: aEnd, hex: Math3D.cyanHex))
        root.addChildNode(NodeKit.arrow(from: Vec3(0, 0, 0), to: bEnd, hex: Math3D.amberHex))
        root.addChildNode(label("a", aEnd + Vec3(0.35, 0.25, 0), o, hex: Math3D.cyanHex))
        root.addChildNode(label("b", bEnd + Vec3(0.35, 0.25, 0), o, hex: Math3D.amberHex))
        // a 在 b 方向上的投影
        let projLen = (aEnd.x * bDir.x + aEnd.y * bDir.y + aEnd.z * bDir.z)
        let projPoint = bDir * projLen
        root.addChildNode(NodeKit.tube(from: aEnd, to: projPoint, radius: 0.025,
                                       hex: Math3D.roseHex, dashed: true))
        root.addChildNode(NodeKit.tube(from: Vec3(0, 0, 0), to: projPoint,
                                       radius: 0.07, hex: Math3D.mintHex, emissive: 0.6))
        root.addChildNode(label("投影", projPoint + Vec3(0.5, -0.4, 0), o,
                                hex: Math3D.mintHex))
        return root
    }

    private static func normalCurve(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let mu = p.a, sigma = max(p.b, 0.15)
        let density: (Double) -> Double = { x in
            let z = (x - mu) / sigma
            return 2.6 / sigma * exp(-0.5 * z * z)
        }
        root.addChildNode(curve(xFrom: -4.2, xTo: 4.2, hex: Math3D.violetHex, f: density))
        root.addChildNode(NodeKit.surface(xRange: -4...4, zRange: -1.8...1.8,
                                          steps: 36, hex: Math3D.indigoHex) { x, z in
            density(x) * cos(z * 0.55) * 0.55
        })
        root.addChildNode(NodeKit.tube(from: Vec3(mu, 0, 0), to: Vec3(mu, density(mu), 0),
                                       radius: 0.025, hex: Math3D.amberHex, dashed: true))
        root.addChildNode(label("μ", Vec3(mu, -0.5, 0), o, hex: Math3D.amberHex))
        for k in [-1.0, 1.0] {
            let x = mu + k * sigma
            root.addChildNode(NodeKit.tube(from: Vec3(x, 0, 0), to: Vec3(x, density(x), 0),
                                           radius: 0.02, hex: Math3D.mintHex, dashed: true))
        }
        root.addChildNode(label("μ±σ 约68%", Vec3(mu + sigma + 0.9, 0.7, 0), o,
                                hex: Math3D.mintHex))
        return root
    }


    // MARK: 实时读数
    static func readouts(model: MathModel, params p: ModelParams) -> [String] {
        if let spec = MathScenesB.spec(id: model.id) {
            return spec.readouts(p)
        }
        switch model.kind {
        case .quadratic:
            let a = abs(p.a) < 0.08 ? 0.08 : p.a
            let vx = -p.b / (2 * a)
            let vy = p.c - p.b * p.b / (4 * a)
            let delta = p.b * p.b - 4 * a * p.c
            return ["顶点 (\(fmt(vx)), \(fmt(vy)))",
                    "对称轴 x = \(fmt(vx))",
                    "Δ = \(fmt(delta))（\(delta > 0 ? "两零点" : (delta == 0 ? "一零点" : "无零点"))）",
                    p.a > 0 ? "开口向上" : "开口向下"]
        case .sine:
            return ["振幅 A = \(fmt(p.a))",
                    "周期 T = \\frac{2π}{ω} ≈ \(fmt(2 * .pi / max(p.b, 0.01)))",
                    AngleFormat.readout(name: "φ", radians: p.c)
                        + "，平移量 -\\frac{φ}{ω} ≈ \(fmt(-p.c / max(p.b, 0.01)))"]
        case .exponential:
            return ["底数 a = \(fmt(p.a))", p.a > 1 ? "单调递增" : "单调递减",
                    "恒过 (0, 1)，渐近线 y = 0"]
        case .logarithm:
            return ["底数 a = \(fmt(p.a))", p.a > 1 ? "单调递增" : "单调递减",
                    "恒过 (1, 0)，定义域 x > 0"]
        case .power:
            return ["指数 α = \(fmt(p.a))", "恒过 (1, 1)",
                    p.a > 0 ? "第一象限递增" : "第一象限递减"]
        case .absolute:
            return ["顶点 (\(fmt(p.b)), \(fmt(p.c)))",
                    "值域 [\(fmt(p.c)), +∞)"]
        case .derivative:
            let slope = 3 * p.a * p.a - 3
            return ["切点横坐标 x₀ = \(fmt(p.a))",
                    "切线斜率 f′(x₀) = \(fmt(slope))",
                    slope > 0 ? "此处递增" : (slope < 0 ? "此处递减" : "此处为极值点")]
        case .conicSection:
            let e = min(sin(p.a * .pi / 180) / sin(56 * .pi / 180), 1.9)
            let name = e < 0.12 ? "圆" : (e < 0.98 ? "椭圆" : (e < 1.06 ? "抛物线" : "双曲线"))
            return ["截面倾角 " + AngleFormat.degreeReadout(name: "θ", degrees: p.a),
                    "截线：\(name)", "离心率 e ≈ \(fmt(e))"]
        case .circle:
            let dist = abs(0.5 * p.a - p.b + p.d) / sqrt(1.25)
            let rel = dist < p.c - 0.02 ? "相交（两交点）"
                : (dist > p.c + 0.02 ? "相离（无交点）" : "相切（一交点）")
            let chord = dist < p.c ? 2 * sqrt(p.c * p.c - dist * dist) : 0
            return ["圆心 (\(fmt(p.a)), \(fmt(p.b)))，半径 r = \(fmt(p.c))",
                    "圆心到直线距离 d ≈ \(fmt(dist))", "位置关系：\(rel)",
                    "弦长 ≈ \(fmt(chord))"]
        case .ellipse:
            let a = max(p.a, p.b + 0.15), b = min(p.b, a - 0.1)
            let c = sqrt(max(a * a - b * b, 0))
            return ["a = \(fmt(a))，b = \(fmt(b))，c = \(fmt(c))",
                    "离心率 e = \\frac{c}{a} ≈ \(fmt(c / a))",
                    "焦点 (±\(fmt(c)), 0)，长轴长 \(fmt(2 * a))"]
        case .hyperbola:
            let c = sqrt(p.a * p.a + p.b * p.b)
            return ["a = \(fmt(p.a))，b = \(fmt(p.b))，c = \(fmt(c))",
                    "离心率 e ≈ \(fmt(c / p.a))（> 1）",
                    "渐近线斜率 ±\(fmt(p.b / p.a))"]
        case .parabola:
            return ["p = \(fmt(p.a))", "焦点 (\(fmt(p.a / 2)), 0)",
                    "准线 x = \(fmt(-p.a / 2))", "通径长 2p = \(fmt(2 * p.a))"]
        case .prism:
            let base = p.a * p.b / 2
            return ["底面积 \(fmt(base))", "体积 V = \(fmt(base * p.c))",
                    "高 h = \(fmt(p.c))"]
        case .pyramid:
            return ["底面积 \(fmt(p.a * p.a))",
                    "体积 V = \\frac{1}{3}S_{底}h ≈ \(fmt(p.a * p.a * p.b / 3))",
                    "斜高 ≈ \(fmt(sqrt(p.b * p.b + p.a * p.a / 4)))"]
        case .tetrahedron:
            let diag = sqrt(p.a * p.a + p.b * p.b + p.c * p.c)
            return ["墙角三棱两两垂直", "补形体对角线 ≈ \(fmt(diag))",
                    "外接球半径 R ≈ \(fmt(diag / 2))"]
        case .cylinderCone:
            return ["圆柱 V = πr²h ≈ \(fmt(.pi * p.a * p.a * p.b))",
                    "圆锥 V = \\frac{1}{3}πr²h ≈ \(fmt(.pi * p.a * p.a * p.b / 3))",
                    "母线 l ≈ \(fmt(sqrt(p.a * p.a + p.b * p.b)))"]
        case .sphereCircum:
            let diag = sqrt(p.a * p.a + p.b * p.b + p.c * p.c)
            return ["体对角线 ≈ \(fmt(diag))", "外接球半径 R ≈ \(fmt(diag / 2))",
                    "球表面积 ≈ \(fmt(4 * .pi * diag * diag / 4))"]
        case .sphereIn:
            let s = p.a / 2
            let slant = sqrt(p.b * p.b + s * s)
            let r = s * p.b / (slant + s)
            return ["内切球半径 r ≈ \(fmt(r))", "斜高 ≈ \(fmt(slant))",
                    "等体积法 r = \\frac{3V}{S_{表}}"]
        case .dihedral:
            return ["建系：O 为原点，三轴沿棱", "法向量由 n·a = 0、n·b = 0 解出",
                    "点面距离 d = \\frac{|AP·n|}{|n|}"]
        case .unitCircle:
            let t = p.a * .pi / 180
            return [AngleFormat.degreeReadout(name: "α", degrees: p.a),
                    "sinα ≈ \(fmt(sin(t)))",
                    "cosα ≈ \(fmt(cos(t)))",
                    abs(cos(t)) < 0.01 ? "tanα 不存在" : "tanα ≈ \(fmt(tan(t)))"]
        case .vector3D:
            let dot = p.a * p.b * cos(p.c * .pi / 180)
            return ["|a| = \(fmt(p.a))，|b| = \(fmt(p.b))，夹角 "
                        + AngleFormat.degreeReadout(name: "θ", degrees: p.c),
                    "a·b ≈ \(fmt(dot))",
                    "投影长 \\frac{a·b}{|b|} ≈ \(fmt(dot / max(p.b, 0.01)))"]
        case .normalCurve:
            return ["μ = \(fmt(p.a))，σ = \(fmt(p.b))",
                    "P(μ-σ < X < μ+σ) ≈ 0.6827",
                    p.b < 0.8 ? "σ 小：曲线瘦高" : "σ 大：曲线矮胖"]
        case .genericCurve:
            var lines = model.paramSpecs.map { "\($0.label) = \(fmt(p[$0.key]))" }
            if lines.isEmpty { lines = ["拖动滑杆观察曲线变化"] }
            lines.append("这个专题暂时没有立体演示，先看下方讲解与例题")
            return lines
        }
    }
}

// MARK: - SwiftUI 封装（参数变化重建内容、离屏暂停）

struct MathScene3DView: UIViewRepresentable {
    var model: MathModel
    var params: ModelParams
    var options: SceneOptions
    var fpsCap: Int = 60
    var highQuality: Bool = true
    var resetToken: Int = 0

    final class Coordinator {
        var stage: Math3D.Stage?
        var lastKey: String = ""
        var lastResetToken: Int = 0
        var initialCameraTransform: SCNMatrix4?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        let stage = Math3D.makeStage()
        context.coordinator.stage = stage
        Math3D.configure(view, stage: stage, interactive: true,
                         fpsCap: fpsCap, highQuality: highQuality)
        context.coordinator.initialCameraTransform = stage.cameraNode.transform
        rebuild(context: context)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        view.preferredFramesPerSecond = min(fpsCap, 60)
        if resetToken != context.coordinator.lastResetToken {
            context.coordinator.lastResetToken = resetToken
            if let stage = context.coordinator.stage,
               let transform = context.coordinator.initialCameraTransform {
                stage.cameraNode.transform = transform
            }
        }
        rebuild(context: context)
    }

    private func rebuild(context: Context) {
        guard let stage = context.coordinator.stage else { return }
        let paramKey = params.values.keys.sorted()
            .map { "\($0)=\(params.values[$0] ?? 0)" }.joined(separator: ",")
        let key = "\(model.id)|\(paramKey)"
            + "|\(options.showLabels)|\(options.showAxes)"
            + "|\(options.showValues)|\(options.showGrid)"
        guard key != context.coordinator.lastKey else { return }
        context.coordinator.lastKey = key
        let fresh = MathSceneBuilder.build(model: model, params: params, options: options)
        stage.content.childNodes.forEach { $0.removeFromParentNode() }
        stage.content.addChildNode(fresh)
    }

    static func dismantleUIView(_ view: SCNView, coordinator: Coordinator) {
        view.isPlaying = false
        view.scene = nil
        coordinator.stage = nil
    }
}
