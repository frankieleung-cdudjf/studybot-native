import SceneKit
import SwiftUI
import UIKit

// MARK: - 线B 场景专属化注册表（数境 MathX）
// 数据专题 197 个 id（函数66/圆锥13/立体51/三角数列向量概率15/必考点52）
// 逐个注册专属场景：每个 id 有自己的几何构造、关键标注、临界标记与
// 随滑杆联动的读数公式。禁止近似映射冒充：未注册 id 不画通用曲线，
// 由 MathSceneBuilder 明说「暂无专属场景」。目录 22 个经典模型保留
// MathScene3D.swift 的专属 kind 场景（同样逐个专属）。
// 向量只用坐标运算、数量积、投影（课本工具）。

struct SceneSpec {
    var build: (ModelParams, SceneOptions) -> SCNNode
    var readouts: (ModelParams) -> [String]
    /// 函数双视图：2D 图像同步采样函数（与 3D 场景同一定义）
    var plot: ((ModelParams) -> (Double) -> Double?)? = nil
}

enum MathScenesB {
    static let registry: [String: SceneSpec] = {
        var all: [String: SceneSpec] = [:]
        for dict in [functionSpecs, transformSpecs, derivativeSpecs, zeroPropertySpecs, conicSpecs, solidSpecs, sphereCoordSpecs, trigSeqProbSpecs, mustKnowSpecs, mustKnowSpecs2] {
            for (key, value) in dict { all[key] = value }
        }
        return all
    }()

    static func spec(id: String) -> SceneSpec? { registry[id] }
    static var registeredCount: Int { registry.count }
}

// MARK: - 场景助手

enum SB {
    static func label(_ text: String, _ p: Vec3, _ o: SceneOptions,
                      hex: UInt32 = Math3D.whiteHex) -> SCNNode {
        o.showLabels ? LabelKit.label(text, at: p, hex: hex) : SCNNode()
    }

    /// 数值读数标注（四开关「数值」控制；纯模型模式全关）
    static func value(_ text: String, _ p: Vec3, _ o: SceneOptions,
                      hex: UInt32 = Math3D.amberHex) -> SCNNode {
        o.showValues ? LabelKit.label(text, at: p, hex: hex, scale: 0.82) : SCNNode()
    }

    static func mark(_ p: Vec3, _ o: SceneOptions, name: String? = nil,
                     hex: UInt32 = Math3D.roseHex, radius: Double = 0.1) -> SCNNode {
        let root = SCNNode()
        root.addChildNode(NodeKit.sphere(at: p, radius: radius, hex: hex))
        if let name {
            root.addChildNode(label(name, p + Vec3(0.42, 0.32, 0), o, hex: hex))
        }
        return root
    }

    static func line(_ a: Vec3, _ b: Vec3, hex: UInt32 = Math3D.slateHex,
                     dashed: Bool = true, radius: Double = 0.022) -> SCNNode {
        NodeKit.tube(from: a, to: b, radius: radius, hex: hex, dashed: dashed)
    }

    /// 采样曲线（断点分段，超界截断）
    static func curve(xFrom: Double = -4.2, xTo: Double = 4.2, steps: Int = 160,
                      radius: Double = 0.045, hex: UInt32 = Math3D.cyanHex,
                      z: Double = 0, yCap: Double = 3.8,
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
            guard let y = f(x), y.isFinite, abs(y) <= yCap else { flush(); continue }
            if let last = run.last, abs(y - last.y) > 1.5 { flush() }
            run.append(Vec3(x, y, z))
        }
        flush()
        return root
    }

    /// 函数双视图：z=0 平面 2D 曲线（亮）+ 3D 曲面（同定义延拓）
    static func dualView(hex: UInt32 = Math3D.cyanHex,
                         surfaceHex: UInt32 = Math3D.indigoHex,
                         f: @escaping (Double) -> Double?) -> SCNNode {
        let root = SCNNode()
        root.addChildNode(curve(hex: hex, f: f))
        root.addChildNode(NodeKit.surface(xRange: -4...4, zRange: -2.1...2.1,
                                          steps: 34, hex: surfaceHex) { x, z in
            let y = f(x) ?? 0
            return min(max(y * cos(z * 0.55) * 0.6, -3.3), 3.3)
        })
        // 2D 视图平面边框（提示这是图像平面）
        root.addChildNode(line(Vec3(-4.3, -3.4, 0), Vec3(4.3, -3.4, 0),
                               hex: Math3D.slateHex, radius: 0.014))
        root.addChildNode(line(Vec3(-4.3, 3.4, 0), Vec3(4.3, 3.4, 0),
                               hex: Math3D.slateHex, radius: 0.014))
        return root
    }

    /// 切线（斜率跟随）
    static func tangent(x0: Double, f: (Double) -> Double,
                        slope: Double, hex: UInt32 = Math3D.amberHex) -> SCNNode {
        let y0 = f(x0)
        let dx = 1.6 / sqrt(1 + slope * slope)
        return NodeKit.tube(from: Vec3(x0 - dx, y0 - slope * dx, 0),
                            to: Vec3(x0 + dx, y0 + slope * dx, 0),
                            radius: 0.04, hex: hex)
    }

    /// 单调色带：x 轴下方色段（递增绿/递减红）
    static func monotoneBand(_ segments: [(Double, Double, Bool)]) -> SCNNode {
        let root = SCNNode()
        for (lo, hi, increasing) in segments {
            let hex = increasing ? Math3D.mintHex : Math3D.roseHex
            root.addChildNode(NodeKit.box(
                center: Vec3((lo + hi) / 2, -3.55, 0),
                size: Vec3(max(hi - lo, 0.05), 0.16, 0.3), hex: hex, alpha: 0.75))
        }
        return root
    }

    /// 柱状条（分布列/数列/直方图），values 已归一到高度
    static func bars(_ heights: [Double], hex: UInt32 = Math3D.cyanHex,
                     highlight: Int? = nil, xSpan: Double = 7.6) -> SCNNode {
        let root = SCNNode()
        guard !heights.isEmpty else { return root }
        let w = xSpan / Double(heights.count)
        for (i, h) in heights.enumerated() {
            let x = -xSpan / 2 + w * (Double(i) + 0.5)
            let height = max(h, 0.02)
            let color = (highlight == i) ? Math3D.amberHex : hex
            root.addChildNode(NodeKit.box(center: Vec3(x, -2.6 + height / 2, 0),
                                          size: Vec3(w * 0.68, height, w * 0.68),
                                          hex: color, alpha: 0.82))
        }
        root.addChildNode(line(Vec3(-xSpan / 2 - 0.3, -2.6, 0),
                               Vec3(xSpan / 2 + 0.3, -2.6, 0),
                               hex: Math3D.slateHex, dashed: false, radius: 0.025))
        return root
    }

    /// 散点列（数列点列/回归散点），points 为显示坐标
    static func dots(_ points: [Vec3], hex: UInt32 = Math3D.cyanHex,
                     connect: Bool = false) -> SCNNode {
        let root = SCNNode()
        for p in points {
            root.addChildNode(NodeKit.sphere(at: p, radius: 0.09, hex: hex))
        }
        if connect && points.count > 1 {
            root.addChildNode(NodeKit.polyline(points, radius: 0.02, hex: hex,
                                               emissive: 0.3))
        }
        return root
    }

    /// 平面三角形（顶点字母齐全），返回节点；坐标为显示坐标
    static func triangle(_ a: Vec3, _ b: Vec3, _ c: Vec3, _ o: SceneOptions,
                         names: [String] = ["A", "B", "C"],
                         hex: UInt32 = Math3D.cyanHex) -> SCNNode {
        let root = SCNNode()
        root.addChildNode(NodeKit.face([a, b, c], hex: hex, alpha: 0.22))
        for (p, q) in [(a, b), (b, c), (c, a)] {
            root.addChildNode(NodeKit.tube(from: p, to: q, radius: 0.035, hex: hex))
        }
        let centroid = (a + b + c) * (1.0 / 3.0)
        for (i, p) in [a, b, c].enumerated() {
            root.addChildNode(NodeKit.sphere(at: p, radius: 0.08, hex: Math3D.whiteHex))
            let outward = (p - centroid).normalized * 0.45
            root.addChildNode(label(names[i], p + outward, o))
        }
        return root
    }

    /// 多面体：面半透明 + 可见棱实线/隐藏棱虚线（按初始视角判定）+ 顶点字母齐全
    static func polyhedron(vertices: [Vec3], faces: [[Int]], names: [String],
                           _ o: SceneOptions, faceHex: UInt32 = Math3D.indigoHex,
                           hiddenEdges: Set<String>? = nil) -> SCNNode {
        let root = SCNNode()
        for face in faces {
            root.addChildNode(NodeKit.face(face.map { vertices[$0] }, hex: faceHex,
                                           alpha: 0.24))
        }
        var centroid = Vec3(0, 0, 0)
        for v in vertices { centroid = centroid + v }
        centroid = centroid * (1.0 / Double(max(vertices.count, 1)))
        var seen = Set<String>()
        for face in faces {
            for i in 0..<face.count {
                let a = face[i]
                let b = face[(i + 1) % face.count]
                let key = "\(min(a, b))-\(max(a, b))"
                if seen.contains(key) { continue }
                seen.insert(key)
                let mid = (vertices[a] + vertices[b]) * 0.5
                let towardCamera = (mid - centroid).x * 0.62
                    + (mid - centroid).y * 0.35 + (mid - centroid).z * 0.80
                let hidden = hiddenEdges?.contains(key) ?? (towardCamera < -0.55)
                root.addChildNode(NodeKit.tube(
                    from: vertices[a], to: vertices[b], radius: 0.035,
                    hex: hidden ? Math3D.slateHex : Math3D.cyanHex,
                    dashed: hidden, emissive: hidden ? 0.1 : 0.45))
            }
        }
        for (i, v) in vertices.enumerated() {
            root.addChildNode(NodeKit.sphere(at: v, radius: 0.07, hex: Math3D.whiteHex))
            if i < names.count {
                let outward = (v - centroid).normalized * 0.44
                root.addChildNode(label(names[i], v + outward + Vec3(0, 0.1, 0), o))
            }
        }
        return root
    }

    static func glassSphere(center: Vec3, radius: Double, hex: UInt32,
                            alpha: CGFloat = 0.18) -> SCNNode {
        let node = SCNNode(geometry: SCNSphere(radius: CGFloat(radius)))
        node.geometry?.materials = [Math3D.glassMaterial(hex, alpha: alpha)]
        node.position = center.scn
        return node
    }

    static func glassCone(center: Vec3, radius: Double, height: Double,
                          hex: UInt32, flipped: Bool = false,
                          alpha: CGFloat = 0.3) -> SCNNode {
        let node = SCNNode(geometry: SCNCone(topRadius: 0,
                                             bottomRadius: CGFloat(radius),
                                             height: CGFloat(height)))
        node.geometry?.materials = [Math3D.glassMaterial(hex, alpha: alpha)]
        node.position = center.scn
        if flipped { node.eulerAngles.x = Float.pi }
        return node
    }

    static func glassCylinder(center: Vec3, radius: Double, height: Double,
                              hex: UInt32, alpha: CGFloat = 0.32) -> SCNNode {
        let node = SCNNode(geometry: SCNCylinder(radius: CGFloat(radius),
                                                 height: CGFloat(height)))
        node.geometry?.materials = [Math3D.glassMaterial(hex, alpha: alpha)]
        node.position = center.scn
        return node
    }

    /// 圆环线（截面圆/轨迹圆），plane: 0=xy 1=xz 2=yz
    static func ring(center: Vec3, radius: Double, hex: UInt32,
                     plane: Int = 0, tubeRadius: Double = 0.03) -> SCNNode {
        var pts: [Vec3] = []
        for i in 0...90 {
            let t = Double(i) / 90 * 2 * Double.pi
            let c = radius * cos(t)
            let s = radius * sin(t)
            switch plane {
            case 1: pts.append(center + Vec3(c, 0, s))
            case 2: pts.append(center + Vec3(0, c, s))
            default: pts.append(center + Vec3(c, s, 0))
            }
        }
        return NodeKit.polyline(pts, radius: tubeRadius, hex: hex)
    }

    static func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double {
        min(max(v, lo), hi)
    }
}

// MARK: - 函数族 26（双视图：2D 曲线平面 + 3D 曲面同定义）

extension MathScenesB {
    private static func functionSpecsPart0() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["fn-linear"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double? = { p.a * $0 + p.b * 0.6 }
                root.addChildNode(SB.dualView(f: f))
                if abs(p.a) > 0.05 {
                    let zero = -p.b * 0.6 / p.a
                    if abs(zero) <= 4.2 {
                        root.addChildNode(SB.mark(Vec3(zero, 0, 0), o, name: "零点"))
                    }
                }
                root.addChildNode(SB.mark(Vec3(0, p.b * 0.6, 0), o, name: "(0,b)",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.value("k=\(fmt(p.a))", Vec3(3.2, 3.0, 0), o))
                return root
            },
            readouts: { p in
                ["斜率 k = \(fmt(p.a))，\(p.a > 0 ? "单调递增" : (p.a < 0 ? "单调递减" : "常数（非一次函数）"))",
                 "纵截距 b = \(fmt(p.b))",
                 abs(p.a) > 0.05 ? "零点 x₀ = \(fmt(-p.b / p.a))" : "k = 0 时无零点或无数零点"]
            },
            plot: { p in { x in p.a * x + p.b } })
        d["fn-quadratic"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = abs(p.a) < 0.08 ? 0.08 : p.a * 0.45
                let f: (Double) -> Double? = { a * $0 * $0 + p.b * 0.35 * $0 + p.c * 0.6 }
                root.addChildNode(SB.dualView(f: f))
                let vx = -p.b * 0.35 / (2 * a)
                let vy = (f(vx) ?? 0)
                root.addChildNode(SB.mark(Vec3(vx, vy, 0), o, name: "顶点",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.line(Vec3(vx, -3.4, 0), Vec3(vx, 3.4, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("对称轴", Vec3(vx + 0.75, 3.0, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                let a = abs(p.a) < 0.08 ? 0.08 : p.a
                let delta = p.b * p.b - 4 * a * p.c
                return ["顶点横坐标 x₀ = \(fmt(-p.b / (2 * a)))",
                        "判别式 Δ = \(fmt(delta))（\(delta > 0 ? "两零点" : (delta == 0 ? "一零点" : "无零点"))）",
                        p.a > 0 ? "开口向上，有最小值" : "开口向下，有最大值"]
            },
            plot: { p in { x in p.a * x * x + p.b * x + p.c } })
        d["fn-inverse"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let k = abs(p.a) < 0.1 ? 0.1 : p.a
                let f: (Double) -> Double? = { abs($0) < 0.12 ? nil : k / $0 }
                root.addChildNode(SB.dualView(hex: Math3D.mintHex, f: f))
                root.addChildNode(SB.line(Vec3(-4.3, 0, 0), Vec3(4.3, 0, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(0, -3.4, 0), Vec3(0, 3.4, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("渐近线", Vec3(3.4, 0.45, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.value("k=\(fmt(p.a))", Vec3(-3.4, 3.0, 0), o))
                return root
            },
            readouts: { p in
                ["比例系数 k = \(fmt(p.a))，图像在\(p.a > 0 ? "一、三" : "二、四")象限",
                 "定义域 x ≠ 0，值域 y ≠ 0",
                 "两轴都是渐近线，关于 y = x 与 y = -x 对称"]
            },
            plot: { p in { x in abs(x) < 0.05 ? nil : p.a / x } })
        d["fn-power"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double? = { x in
                    x <= 0.02 ? nil : pow(x, p.a) * 0.55 - 0.4
                }
                root.addChildNode(SB.dualView(hex: Math3D.roseHex, f: f))
                root.addChildNode(SB.mark(Vec3(1, 0.15, 0), o, name: "(1,1)",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.value("α=\(fmt(p.a))", Vec3(3.2, 3.0, 0), o))
                return root
            },
            readouts: { p in
                ["指数 α = \(fmt(p.a))，恒过 (1, 1)",
                 p.a > 0 ? "第一象限递增" : "第一象限递减",
                 p.a > 1 ? "下凸（增长越来越快）" : (p.a > 0 ? "上凸（增长越来越慢）" : "以两轴为渐近线")]
            },
            plot: { p in { x in x <= 0 ? nil : pow(x, p.a) } })
        return d
    }
    private static func functionSpecsPart1() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["fn-exp"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = max(p.a, 0.05)
                let base = abs(a - 1) < 0.05 ? 1.05 : a
                let f: (Double) -> Double? = { pow(base, $0) * 0.7 - 1.4 }
                root.addChildNode(SB.dualView(hex: Math3D.mintHex, f: f))
                root.addChildNode(SB.mark(Vec3(0, -0.7, 0), o, name: "(0,1)",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.line(Vec3(-4.3, -1.4, 0), Vec3(4.3, -1.4, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("渐近线 y=0", Vec3(-3.2, -1.0, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["底数 a = \(fmt(p.a))，\(p.a > 1 ? "单调递增" : "单调递减")",
                 "定义域 R，值域 (0, +∞)，恒过 (0, 1)"]
            },
            plot: { p in { x in pow(max(p.a, 0.05), x) } })
        d["fn-log"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = max(p.a, 0.05)
                let base = abs(a - 1) < 0.05 ? 1.05 : a
                let f: (Double) -> Double? = { x in
                    x <= 0.03 ? nil : log(x) / log(base)
                }
                root.addChildNode(SB.dualView(f: f))
                root.addChildNode(SB.curve(radius: 0.028, hex: Math3D.slateHex) {
                    pow(base, $0) * 0.7 - 0.7
                })
                root.addChildNode(SB.line(Vec3(-3.4, -3.4, 0), Vec3(3.6, 3.6, 0),
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.label("y=x", Vec3(3.2, 2.6, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.mark(Vec3(1, 0, 0), o, name: "(1,0)",
                                          hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["底数 a = \(fmt(p.a))，\(p.a > 1 ? "单调递增" : "单调递减")",
                 "定义域 x > 0，恒过 (1, 0)，与指数函数关于 y = x 对称"]
            },
            plot: { p in { x in
                let base = abs(p.a - 1) < 0.05 ? 1.05 : max(p.a, 0.05)
                return x <= 0 ? nil : log(x) / log(base)
            } })
        d["fn-sin"] = SceneSpec(
            build: { p, o in unitCircleScene(angle: p.a, o: o, highlightSin: true) },
            readouts: { p in
                [AngleFormat.readout(name: "θ", radians: p.a),
                 "sinθ ≈ \(fmt(sin(p.a)))，cosθ ≈ \(fmt(cos(p.a)))",
                 "纵坐标即正弦值，右侧曲线同步描点"]
            })
        d["fn-cos"] = SceneSpec(
            build: { p, o in unitCircleScene(angle: p.a, o: o, highlightSin: false) },
            readouts: { p in
                [AngleFormat.readout(name: "θ", radians: p.a),
                 "cosθ ≈ \(fmt(cos(p.a)))，sinθ ≈ \(fmt(sin(p.a)))",
                 "横坐标即余弦值，余弦曲线由正弦曲线左移得到"]
            })
        return d
    }
    private static func functionSpecsPart2() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["fn-tan"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double? = { x in
                    abs(cos(x)) < 0.1 ? nil : tan(x) * 0.8
                }
                root.addChildNode(SB.dualView(hex: Math3D.violetHex, f: f))
                for k in [-1.0, 0.0, 1.0] {
                    let x = Double.pi / 2 + k * Double.pi
                    root.addChildNode(SB.line(Vec3(x, -3.4, 0), Vec3(x, 3.4, 0),
                                              hex: Math3D.roseHex))
                }
                root.addChildNode(SB.label("渐近线", Vec3(2.2, 3.0, 0), o,
                                           hex: Math3D.roseHex))
                if abs(cos(p.a)) > 0.1 {
                    root.addChildNode(SB.mark(Vec3(p.a, tan(p.a) * 0.8, 0), o,
                                              name: "P", hex: Math3D.amberHex))
                }
                return root
            },
            readouts: { p in
                ["x = \(fmt(p.a))，tanx ≈ \(abs(cos(p.a)) < 0.05 ? "不存在" : fmt(tan(p.a)))",
                 "周期 π，定义域 x ≠ \\frac{π}{2} + kπ，值域 R"]
            },
            plot: { _ in { x in abs(cos(x)) < 0.05 ? nil : tan(x) } })
        d["fn-sinetype"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double? = { p.a * sin(p.b * $0 + p.c) }
                root.addChildNode(SB.dualView(hex: Math3D.violetHex, f: f))
                for sign in [1.0, -1.0] {
                    root.addChildNode(SB.line(Vec3(-4.3, sign * p.a, 0),
                                              Vec3(4.3, sign * p.a, 0),
                                              hex: Math3D.amberHex))
                }
                root.addChildNode(SB.value("A=\(fmt(p.a))", Vec3(-3.8, p.a + 0.45, 0), o))
                return root
            },
            readouts: { p in
                ["振幅 A = \(fmt(p.a))，周期 T = \\frac{2π}{ω} ≈ \(fmt(2 * Double.pi / max(p.b, 0.01)))",
                 AngleFormat.readout(name: "φ", radians: p.c)
                     + "，平移量 -\\frac{φ}{ω} ≈ \(fmt(-p.c / max(p.b, 0.01)))（不是 φ）"]
            },
            plot: { p in { x in p.a * sin(p.b * x + p.c) } })
        d["fn-abs"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double? = { abs($0 - p.a) * 0.9 - 1.2 }
                root.addChildNode(SB.dualView(hex: Math3D.amberHex, f: f))
                root.addChildNode(SB.curve(radius: 0.026, hex: Math3D.slateHex) {
                    ($0 - p.a) * 0.9 - 1.2
                })
                root.addChildNode(SB.mark(Vec3(p.a, -1.2, 0), o, name: "折点",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("下方翻折到上方", Vec3(2.4, 2.6, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                ["折点横坐标 x = \(fmt(p.a))",
                 "y = |f(x)|：x 轴下方部分翻到上方，零点不变"]
            },
            plot: { p in { x in abs(x - p.a) } })
        d["fn-piecewise"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double? = { x in
                    x < 0 ? x * 0.8 + 1.2 : -x * x * 0.35 + 2.2
                }
                root.addChildNode(SB.dualView(f: f))
                root.addChildNode(SB.line(Vec3(0, -3.4, 0), Vec3(0, 3.4, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("分段点 x=0", Vec3(1.1, 3.0, 0), o,
                                           hex: Math3D.roseHex))
                if let y = f(p.a) {
                    root.addChildNode(SB.mark(Vec3(p.a, y, 0), o, name: "P",
                                              hex: Math3D.amberHex))
                    root.addChildNode(SB.line(Vec3(p.a, -3.4, 0), Vec3(p.a, y, 0),
                                              hex: Math3D.amberHex))
                }
                return root
            },
            readouts: { p in
                let y = p.a < 0 ? p.a * 0.8 + 1.2 : -p.a * p.a * 0.35 + 2.2
                return ["x = \(fmt(p.a)) 落在\(p.a < 0 ? "左段" : "右段")，f(x) ≈ \(fmt(y))",
                        "分段函数先看自变量落在哪一段，再代入该段解析式"]
            },
            plot: { _ in { x in x < 0 ? x + 1 : -x * x + 2 } })
        return d
    }
    private static func functionSpecsPart3() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["fn-floor"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                for k in -3...3 {
                    let y = Double(k) * 0.75
                    root.addChildNode(NodeKit.tube(
                        from: Vec3(Double(k), y, 0), to: Vec3(Double(k) + 1, y, 0),
                        radius: 0.045, hex: Math3D.cyanHex))
                    root.addChildNode(SB.mark(Vec3(Double(k), y, 0), o,
                                              hex: Math3D.mintHex, radius: 0.09))
                    let hollow = SCNNode(geometry: SCNTorus(ringRadius: 0.11,
                                                            pipeRadius: 0.03))
                    hollow.geometry?.materials = [Math3D.material(Math3D.roseHex,
                                                                 emissive: 0.4)]
                    hollow.position = Vec3(Double(k) + 1, y, 0).scn
                    root.addChildNode(hollow)
                }
                let fx = floor(p.a)
                root.addChildNode(SB.mark(Vec3(p.a, fx * 0.75 + 0.55, 0), o,
                                          name: "P", hex: Math3D.amberHex))
                root.addChildNode(SB.label("实心取到·空心取不到", Vec3(0, 3.1, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                ["x = \(fmt(p.a))，[x] = \(fmt(floor(p.a)))（不超过 x 的最大整数）",
                 "阶梯图左端实心、右端空心"]
            },
            plot: { _ in { x in floor(x) } })
        d["fn-composite"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                // 内层 u = x²-2x，外层 y = log2(u+3) 示意链条
                let inner: (Double) -> Double? = { ($0 * $0 - 2 * $0) * 0.4 }
                let outer: (Double) -> Double? = { x in
                    let u = x * x - 2 * x
                    return u + 3 > 0.05 ? log(u + 3) / log(2) - 1.2 : nil
                }
                root.addChildNode(SB.curve(radius: 0.03, hex: Math3D.slateHex, f: inner))
                root.addChildNode(SB.dualView(f: outer))
                root.addChildNode(SB.label("内层 u", Vec3(-3.4, 2.6, 0), o,
                                           hex: Math3D.slateHex))
                root.addChildNode(SB.label("复合 y", Vec3(3.2, 2.6, 0), o,
                                           hex: Math3D.cyanHex))
                if let y = outer(p.a) {
                    root.addChildNode(SB.mark(Vec3(p.a, y, 0), o, name: "P",
                                              hex: Math3D.amberHex))
                }
                return root
            },
            readouts: { p in
                let u = p.a * p.a - 2 * p.a
                return ["x = \(fmt(p.a)) → 内层 u = \(fmt(u)) → 外层 y ≈ \(fmt(log(max(u + 3, 0.05)) / log(2)))",
                        "复合函数定义域：内层值域落入外层定义域，先内后外"]
            },
            plot: { _ in { x in
                let u = x * x - 2 * x
                return u + 3 > 0 ? log(u + 3) / log(2) : nil
            } })
        d["fn-constant"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double? = { _ in p.a * 0.8 }
                root.addChildNode(SB.dualView(hex: Math3D.slateHex, f: f))
                root.addChildNode(SB.value("y=\(fmt(p.a))", Vec3(3.2, p.a * 0.8 + 0.5, 0), o))
                root.addChildNode(SB.label("水平直线", Vec3(-3.2, p.a * 0.8 + 0.5, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                ["常数值 c = \(fmt(p.a))，值域 { \(fmt(p.a)) }",
                 "既是偶函数也是周期函数（任意正数都是周期）"]
            },
            plot: { p in { _ in p.a } })
        d["fn-cubic"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double? = { ($0 * $0 * $0 + p.a * $0 + p.b) * 0.42 }
                root.addChildNode(SB.dualView(f: f))
                if p.a < -0.05 {
                    let ex = sqrt(-p.a / 3)
                    for sign in [-1.0, 1.0] {
                        let x = sign * ex
                        if let y = f(x) {
                            root.addChildNode(SB.mark(Vec3(x, y, 0), o,
                                                      name: sign < 0 ? "极大" : "极小",
                                                      hex: Math3D.mintHex))
                        }
                    }
                }
                root.addChildNode(SB.value("a=\(fmt(p.a))", Vec3(3.2, 3.0, 0), o))
                return root
            },
            readouts: { p in
                [p.a < 0 ? "a < 0：有两个极值点 x = ±\(fmt(sqrt(-p.a / 3)))"
                         : "a ≥ 0：单调递增，无极值点",
                 "三次函数关于拐点中心对称，至多三个零点"]
            },
            plot: { p in { x in x * x * x + p.a * x + p.b } })
        return d
    }
    private static func functionSpecsPart4() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["fn-hook"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = max(p.a, 0.05)
                let f: (Double) -> Double? = { x in
                    abs(x) < 0.12 ? nil : (x + a / x) * 0.55
                }
                root.addChildNode(SB.dualView(hex: Math3D.roseHex, f: f))
                root.addChildNode(SB.curve(radius: 0.026, hex: Math3D.slateHex) { $0 * 0.55 })
                root.addChildNode(SB.label("渐近线 y=x", Vec3(3.0, 2.2, 0), o,
                                           hex: Math3D.slateHex))
                let ex = sqrt(a)
                root.addChildNode(SB.mark(Vec3(ex, 2 * ex * 0.55, 0), o, name: "极小",
                                          hex: Math3D.mintHex))
                root.addChildNode(SB.mark(Vec3(-ex, -2 * ex * 0.55, 0), o, name: "极大",
                                          hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                let a = max(p.a, 0.05)
                return ["极值点 x = ±√a = ±\(fmt(sqrt(a)))，极小值 2√a = \(fmt(2 * sqrt(a)))",
                        "奇函数，第一象限先减后增（对勾形状）"]
            },
            plot: { p in { x in abs(x) < 0.05 ? nil : x + max(p.a, 0.05) / x } })
        d["fn-rational"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double? = { x in
                    abs(x - p.c) < 0.12 ? nil : p.a * 0.6 + p.b / (x - p.c)
                }
                root.addChildNode(SB.dualView(f: f))
                root.addChildNode(SB.line(Vec3(-4.3, p.a * 0.6, 0), Vec3(4.3, p.a * 0.6, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(p.c, -3.4, 0), Vec3(p.c, 3.4, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("两条渐近线", Vec3(2.8, 3.0, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.mark(Vec3(p.c, p.a * 0.6, 0), o, name: "中心",
                                          hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["水平渐近线 y = \(fmt(p.a))，竖直渐近线 x = \(fmt(p.c))",
                 "图像关于点 (\(fmt(p.c)), \(fmt(p.a))) 中心对称"]
            },
            plot: { p in { x in abs(x - p.c) < 0.05 ? nil : p.a + p.b / (x - p.c) } })
        d["fn-radical"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double? = { x in
                    let inside = p.a * x + p.b
                    return inside < 0 ? nil : sqrt(inside) * 0.9 - 0.6
                }
                root.addChildNode(SB.dualView(hex: Math3D.mintHex, f: f))
                if abs(p.a) > 0.05 {
                    let endpoint = -p.b / p.a
                    if abs(endpoint) <= 4.2 {
                        root.addChildNode(SB.mark(Vec3(endpoint, -0.6, 0), o,
                                                  name: "端点", hex: Math3D.amberHex))
                    }
                }
                root.addChildNode(SB.label("被开方数 ≥ 0", Vec3(2.6, 2.8, 0), o,
                                           hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                [abs(p.a) > 0.05
                    ? "定义域端点 x = \(fmt(-p.b / p.a))，\(p.a > 0 ? "向右" : "向左")有定义"
                    : "a = 0 时退化为常数或无定义",
                 "值域 y ≥ 0，图像是抛物线的一半"]
            },
            plot: { p in { x in
                let inside = p.a * x + p.b
                return inside < 0 ? nil : sqrt(inside)
            } })
        d["fn-exp-composite"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double? = { x in
                    pow(2, x * x + p.a * x + p.b) * 0.35 - 1.6
                }
                root.addChildNode(SB.dualView(hex: Math3D.mintHex, f: f))
                let vx = -p.a / 2
                if let vy = f(vx) {
                    root.addChildNode(SB.mark(Vec3(vx, vy, 0), o, name: "最低点",
                                              hex: Math3D.amberHex))
                    root.addChildNode(SB.line(Vec3(vx, -3.4, 0), Vec3(vx, 3.4, 0),
                                              hex: Math3D.roseHex))
                }
                return root
            },
            readouts: { p in
                let minExp = p.b - p.a * p.a / 4
                return ["内层二次式在 x = \(fmt(-p.a / 2)) 取最小值 \(fmt(minExp))",
                        "外层指数递增，复合函数同增同减（同增异减）",
                        "值域下界 2^{\(fmt(minExp))} ≈ \(fmt(pow(2, minExp)))"]
            },
            plot: { p in { x in pow(2, x * x + p.a * x + p.b) } })
        return d
    }
    private static func functionSpecsPart5() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["fn-log-composite"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double? = { x in
                    let inside = x * x + p.a * x + p.b
                    return inside > 0.04 ? log(inside) / log(2) * 0.7 - 0.8 : nil
                }
                root.addChildNode(SB.dualView(f: f))
                let disc = p.a * p.a - 4 * p.b
                if disc > 0 {
                    for sign in [-1.0, 1.0] {
                        let x = (-p.a + sign * sqrt(disc)) / 2
                        if abs(x) <= 4.2 {
                            root.addChildNode(SB.line(Vec3(x, -3.4, 0), Vec3(x, 3.4, 0),
                                                      hex: Math3D.roseHex))
                        }
                    }
                    root.addChildNode(SB.label("真数=0 处无定义", Vec3(0, 3.05, 0), o,
                                               hex: Math3D.roseHex))
                }
                return root
            },
            readouts: { p in
                let disc = p.a * p.a - 4 * p.b
                return [disc > 0 ? "真数二次式两根之间无定义，图像断成两支"
                                 : "真数恒正，定义域为全体实数",
                        "先求真数 > 0，再套对数单调性"]
            },
            plot: { p in { x in
                let inside = x * x + p.a * x + p.b
                return inside > 0 ? log(inside) / log(2) : nil
            } })
        d["fn-quadratic-param"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = abs(p.a) < 0.08 ? 0.08 : p.a * 0.45
                let f: (Double) -> Double? = { a * $0 * $0 + p.b * 0.4 * $0 + p.c * 0.6 }
                root.addChildNode(SB.dualView(hex: Math3D.violetHex, f: f))
                let vx = -p.b * 0.4 / (2 * a)
                root.addChildNode(SB.line(Vec3(vx, -3.4, 0), Vec3(vx, 3.4, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("对称轴随参数移动", Vec3(0, 3.05, 0), o,
                                           hex: Math3D.roseHex))
                if abs(p.a) < 0.15 {
                    root.addChildNode(SB.label("a=0 退化为一次函数", Vec3(0, -3.0, 0), o,
                                               hex: Math3D.amberHex))
                }
                return root
            },
            readouts: { p in
                let a = abs(p.a) < 0.08 ? 0.08 : p.a
                return ["对称轴 x = \(fmt(-p.b / (2 * a)))，与区间位置关系决定最值",
                        "含参讨论顺序：先 a 符号，再对称轴与区间，再判别式"]
            },
            plot: { p in { x in p.a * x * x + p.b * x + p.c } })
        d["fn-abstract"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let base: (Double) -> Double = { sin($0) * 1.4 + $0 * 0.25 }
                root.addChildNode(SB.curve(radius: 0.028, hex: Math3D.slateHex) { base($0) })
                let k = max(p.b, 0.1)
                let f: (Double) -> Double? = { base(k * ($0 - p.a)) }
                root.addChildNode(SB.dualView(f: f))
                root.addChildNode(SB.label("原图 f(x)", Vec3(-3.4, 2.7, 0), o,
                                           hex: Math3D.slateHex))
                root.addChildNode(SB.label("f(k(x-h))", Vec3(2.8, 2.7, 0), o,
                                           hex: Math3D.cyanHex))
                return root
            },
            readouts: { p in
                ["括号内平移 h = \(fmt(p.a))，伸缩 k = \(fmt(p.b))",
                 "抽象函数先定定义域：括号内整体范围不变"]
            },
            plot: { p in { x in sin(max(p.b, 0.1) * (x - p.a)) * 1.4
                + max(p.b, 0.1) * (x - p.a) * 0.25 } })
        d["fn-inverse-function"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = max(p.a, 0.05)
                let base = abs(a - 1) < 0.05 ? 1.05 : a
                root.addChildNode(SB.curve(hex: Math3D.mintHex) { pow(base, $0) * 0.65 - 0.65 })
                root.addChildNode(SB.curve(hex: Math3D.cyanHex) { x in
                    x <= 0.03 ? nil : log(x) / log(base) * 0.9
                })
                root.addChildNode(SB.line(Vec3(-3.4, -3.4, 0), Vec3(3.6, 3.6, 0),
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.label("关于 y=x 对称", Vec3(2.6, 3.0, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["底数 a = \(fmt(p.a))，原函数与反函数定义域值域互换",
                 "交点若存在必在 y = x 上（同增时）"]
            },
            plot: { p in { x in pow(max(p.a, 0.05), x) } })
        return d
    }
    private static func functionSpecsPart6() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["fn-concavity"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double = { p.a * 0.5 * $0 * $0 - 0.8 }
                root.addChildNode(SB.dualView { f($0) })
                let t = SB.clamp(p.b, 0.1, 2.4)
                let left = Vec3(-t, f(-t), 0)
                let right = Vec3(t, f(t), 0)
                root.addChildNode(NodeKit.tube(from: left, to: right, radius: 0.035,
                                               hex: Math3D.amberHex))
                root.addChildNode(SB.mark(left, o, hex: Math3D.amberHex))
                root.addChildNode(SB.mark(right, o, hex: Math3D.amberHex))
                root.addChildNode(SB.mark(Vec3(0, f(0), 0), o, name: "中点函数值",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("割线中点", Vec3(0, (f(-t) + f(t)) / 2 + 0.5, 0),
                                           o, hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                [p.a > 0 ? "下凸：中点函数值 ≤ 两端平均值" : "上凸：中点函数值 ≥ 两端平均值",
                 "凹凸性即琴生不等式方向，割线在曲线\(p.a > 0 ? "上方" : "下方")"]
            },
            plot: { p in { x in p.a * x * x } })
        d["fn-iteration"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                root.addChildNode(SB.curve(hex: Math3D.cyanHex) { p.a * $0 + p.b * 0.6 })
                root.addChildNode(SB.line(Vec3(-3.6, -3.6, 0), Vec3(3.6, 3.6, 0),
                                          hex: Math3D.slateHex))
                root.addChildNode(SB.label("y=x", Vec3(3.2, 2.7, 0), o,
                                           hex: Math3D.slateHex))
                var x = SB.clamp(p.c, -3, 3)
                var pts: [Vec3] = [Vec3(x, x, 0)]
                for _ in 0..<7 {
                    let y = p.a * x + p.b * 0.6
                    pts.append(Vec3(x, y, 0))
                    pts.append(Vec3(y, y, 0))
                    x = SB.clamp(y, -3.6, 3.6)
                }
                root.addChildNode(NodeKit.polyline(pts, radius: 0.03,
                                                   hex: Math3D.amberHex))
                root.addChildNode(SB.mark(pts[0], o, name: "x₀", hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                [abs(p.a) < 1 ? "|a| < 1：迭代收敛到不动点" : "|a| ≥ 1：迭代发散或震荡",
                 abs(1 - p.a) > 0.05
                    ? "不动点 x = \(fmt(p.b / (1 - p.a)))"
                    : "a = 1 时无不动点或处处不动"]
            },
            plot: { p in { x in p.a * x + p.b } })
        return d
    }
    static let functionSpecs: [String: SceneSpec] = functionSpecsPart0().merging(functionSpecsPart1()) { a, _ in a }.merging(functionSpecsPart2()) { a, _ in a }.merging(functionSpecsPart3()) { a, _ in a }.merging(functionSpecsPart4()) { a, _ in a }.merging(functionSpecsPart5()) { a, _ in a }.merging(functionSpecsPart6()) { a, _ in a }

    /// 单位圆 + 同步正弦/余弦曲线（fn-sin / fn-cos 各自高亮不同函数线）
    static func unitCircleScene(angle: Double, o: SceneOptions,
                                highlightSin: Bool) -> SCNNode {
        let root = SCNNode()
        let r = 1.9
        root.addChildNode(SB.ring(center: Vec3(-1.9, 0, 0), radius: r,
                                  hex: Math3D.cyanHex, tubeRadius: 0.04))
        let point = Vec3(-1.9 + r * cos(angle), r * sin(angle), 0)
        root.addChildNode(NodeKit.tube(from: Vec3(-1.9, 0, 0), to: point,
                                       radius: 0.035, hex: Math3D.amberHex))
        root.addChildNode(SB.mark(point, o, name: "P", hex: Math3D.roseHex))
        root.addChildNode(NodeKit.tube(
            from: point, to: Vec3(point.x, 0, 0), radius: highlightSin ? 0.06 : 0.028,
            hex: Math3D.mintHex, dashed: !highlightSin,
            emissive: highlightSin ? 0.7 : 0.25))
        root.addChildNode(NodeKit.tube(
            from: Vec3(-1.9, 0, 0), to: Vec3(point.x, 0, 0),
            radius: highlightSin ? 0.028 : 0.06, hex: Math3D.violetHex,
            emissive: highlightSin ? 0.25 : 0.7))
        root.addChildNode(SB.label("sinθ", Vec3(point.x + 0.55, point.y / 2, 0), o,
                                   hex: Math3D.mintHex))
        root.addChildNode(SB.label("cosθ", Vec3((-1.9 + point.x) / 2, -0.5, 0), o,
                                   hex: Math3D.violetHex))
        // 右侧同步曲线与当前点
        let curveHex = highlightSin ? Math3D.mintHex : Math3D.violetHex
        root.addChildNode(SB.curve(xFrom: 0.6, xTo: 4.4, radius: 0.038,
                                   hex: curveHex) { x in
            let t = (x - 0.6) * 1.65
            return r * (highlightSin ? sin(t) : cos(t))
        })
        let wrapped = angle.truncatingRemainder(dividingBy: 2 * Double.pi)
        let cx = 0.6 + wrapped / 1.65
        let cy = r * (highlightSin ? sin(angle) : cos(angle))
        if cx <= 4.4 {
            root.addChildNode(SB.mark(Vec3(cx, cy, 0), o, hex: Math3D.roseHex))
            root.addChildNode(SB.line(point, Vec3(cx, cy, 0), hex: Math3D.roseHex))
        }
        root.addChildNode(SB.label(highlightSin ? "y=sinx" : "y=cosx",
                                   Vec3(3.6, 2.6, 0), o, hex: curveHex))
        return root
    }
}

// MARK: - 图像变换 10（进度滑杆 a：0 原图 → 1 变换后，中间态连续变形）

extension MathScenesB {
    private static func transformScene(o: SceneOptions, progress: Double,
                                       base: @escaping (Double) -> Double,
                                       moved: @escaping (Double) -> Double?,
                                       note: String) -> SCNNode {
        let root = SCNNode()
        let t = SB.clamp(progress, 0, 1)
        root.addChildNode(SB.curve(radius: 0.028, hex: Math3D.slateHex) { base($0) })
        root.addChildNode(SB.dualView { x in
            guard let target = moved(x) else { return nil }
            return base(x) * (1 - t) + target * t
        })
        root.addChildNode(SB.label("原图", Vec3(-3.6, 2.9, 0), o, hex: Math3D.slateHex))
        root.addChildNode(SB.label(note, Vec3(2.2, 2.9, 0), o, hex: Math3D.cyanHex))
        root.addChildNode(SB.value("进度 \(fmt(t))", Vec3(0, -3.15, 0), o))
        return root
    }

    private static func transformSpecsPart0() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["tf-shift"] = SceneSpec(
            build: { p, o in
                transformScene(o: o, progress: p.a,
                               base: { sin($0) * 1.5 },
                               moved: { sin($0 - 1.4) * 1.5 + 0.9 },
                               note: "右移+上移")
            },
            readouts: { p in
                ["进度 \(fmt(SB.clamp(p.a, 0, 1)))：y = f(x − h) + k",
                 "左加右减（括号内），上加下减（括号外）"]
            },
            plot: { p in { x in sin(x - 1.4 * SB.clamp(p.a, 0, 1))
                + 0.9 * SB.clamp(p.a, 0, 1) } })
        d["tf-stretch"] = SceneSpec(
            build: { p, o in
                let t = SB.clamp(p.a, 0, 1)
                return transformScene(o: o, progress: p.a,
                                      base: { sin($0) * 1.2 },
                                      moved: { sin($0 * (1 + t)) * 1.2 * (1 + 0.7 * t) },
                                      note: "横缩+纵伸")
            },
            readouts: { _ in
                ["y = A f(ωx)：A 纵向伸缩，ω 横向伸缩（ω > 1 横缩）",
                 "横向伸缩看周期 T = \\frac{2π}{ω}"]
            },
            plot: { p in { x in
                let t = SB.clamp(p.a, 0, 1)
                return sin(x * (1 + t)) * (1 + 0.7 * t)
            } })
        d["tf-fold-x"] = SceneSpec(
            build: { p, o in
                transformScene(o: o, progress: p.a,
                               base: { ($0 * $0) * 0.35 - 1.6 },
                               moved: { abs($0 * $0 * 0.35 - 1.6) },
                               note: "y=|f(x)| 上翻")
            },
            readouts: { _ in
                ["y = |f(x)|：x 轴下方部分翻折到上方，上方不变",
                 "零点不变，值域变为非负"]
            },
            plot: { p in { x in
                let t = SB.clamp(p.a, 0, 1)
                let y = x * x * 0.35 - 1.6
                return y * (1 - t) + abs(y) * t
            } })
        d["tf-fold-y"] = SceneSpec(
            build: { p, o in
                transformScene(o: o, progress: p.a,
                               base: { pow(2, $0) * 0.4 - 1.4 },
                               moved: { pow(2, abs($0)) * 0.4 - 1.4 },
                               note: "y=f(|x|) 左右对称")
            },
            readouts: { _ in
                ["y = f(|x|)：保留右半，左半由右半关于 y 轴对称得到",
                 "结果必为偶函数"]
            },
            plot: { p in { x in
                let t = SB.clamp(p.a, 0, 1)
                return pow(2, x * (1 - t) + abs(x) * t) * 0.4 - 1.4
            } })
        return d
    }
    private static func transformSpecsPart1() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["tf-symmetry"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let t = SB.clamp(p.a, 0, 1)
                root.addChildNode(SB.curve(radius: 0.028, hex: Math3D.slateHex) {
                    pow(2, $0) * 0.4 - 1.4
                })
                root.addChildNode(SB.dualView { x in
                    let aboutY = pow(2, -x) * 0.4 - 1.4
                    let aboutOrigin = -pow(2, -x) * 0.4 + 1.4
                    return aboutY * (1 - t) + aboutOrigin * t
                })
                root.addChildNode(SB.label(t < 0.5 ? "关于 y 轴：f(-x)" : "关于原点：-f(-x)",
                                           Vec3(1.8, 2.9, 0), o, hex: Math3D.cyanHex))
                return root
            },
            readouts: { p in
                [SB.clamp(p.a, 0, 1) < 0.5 ? "当前：关于 y 轴对称 y = f(-x)"
                                           : "当前：关于原点对称 y = -f(-x)",
                 "关于 x 轴对称是 y = -f(x)，三者别混"]
            },
            plot: { p in { x in
                let t = SB.clamp(p.a, 0, 1)
                return (pow(2, -x) * 0.4 - 1.4) * (1 - t)
                    + (-pow(2, -x) * 0.4 + 1.4) * t
            } })
        d["tf-periodic"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let t = SB.clamp(p.a, 0, 1)
                // 一个周期内的抛物线段向两侧延拓，延拓范围随进度扩大
                let span = 1.6 + t * 2.6
                root.addChildNode(SB.dualView { x in
                    if abs(x) > span { return nil }
                    let local = x - 3.2 * (x / 3.2).rounded()
                    return 1.5 - local * local * 0.55
                })
                root.addChildNode(SB.line(Vec3(-1.6, -3.2, 0), Vec3(-1.6, 3.2, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(1.6, -3.2, 0), Vec3(1.6, 3.2, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("一个周期 T", Vec3(0, 2.9, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["延拓进度 \(fmt(SB.clamp(p.a, 0, 1)))：f(x + T) = f(x)",
                 "先画一个周期，再左右平移复制"]
            },
            plot: { p in { x in
                let span = 1.6 + SB.clamp(p.a, 0, 1) * 2.6
                if abs(x) > span { return nil }
                let local = x - 3.2 * (x / 3.2).rounded()
                return 1.5 - local * local * 0.55
            } })
        d["tf-composite-order"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let t = SB.clamp(p.a, 0, 1)
                // 先平移后伸缩 vs 先伸缩后平移，两条结果曲线对照
                root.addChildNode(SB.curve(hex: Math3D.cyanHex) {
                    sin(2 * ($0 - 0.8 * t)) * 1.5
                })
                root.addChildNode(SB.curve(hex: Math3D.roseHex) {
                    sin(2 * $0 - 0.8 * t) * 1.5
                })
                root.addChildNode(SB.label("先移后缩", Vec3(-3.2, 2.5, 0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(SB.label("先缩后移", Vec3(2.6, 2.5, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.label("平移量不同！", Vec3(0, -3.0, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { _ in
                ["先平移后伸缩：平移量被 ω 放大、缩小",
                 "稳妥做法：始终把 ωx + φ 整体看，平移量 = -\\frac{φ}{ω}"]
            },
            plot: { p in { x in sin(2 * (x - 0.8 * SB.clamp(p.a, 0, 1))) } })
        d["tf-symmetry-center"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let h = -1.2 + 2.4 * SB.clamp(p.a, 0, 1)
                let f: (Double) -> Double = { pow($0 - h, 3) * 0.22 + 0.6 }
                root.addChildNode(SB.dualView { f($0) })
                root.addChildNode(SB.mark(Vec3(h, 0.6, 0), o, name: "对称中心",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(h, -3.2, 0), Vec3(h, 3.2, 0),
                                          hex: Math3D.roseHex))
                for dx in [1.1, 2.0] {
                    root.addChildNode(SB.mark(Vec3(h + dx, f(h + dx), 0), o,
                                              hex: Math3D.mintHex, radius: 0.08))
                    root.addChildNode(SB.mark(Vec3(h - dx, f(h - dx), 0), o,
                                              hex: Math3D.mintHex, radius: 0.08))
                }
                return root
            },
            readouts: { p in
                let h = -1.2 + 2.4 * SB.clamp(p.a, 0, 1)
                return ["对称中心 (\(fmt(h)), 0.6) 随进度移动",
                        "中心对称：f(h + x) + f(h − x) = 2k"]
            },
            plot: { p in { x in
                let h = -1.2 + 2.4 * SB.clamp(p.a, 0, 1)
                return pow(x - h, 3) * 0.22 + 0.6
            } })
        return d
    }
    private static func transformSpecsPart2() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["tf-stretch-period"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let omega = 0.6 + 2.2 * SB.clamp(p.a, 0, 1)
                root.addChildNode(SB.dualView(hex: Math3D.violetHex) {
                    sin(omega * $0) * 1.6
                })
                let period = 2 * Double.pi / omega
                root.addChildNode(SB.line(Vec3(-period / 2, -2.3, 0),
                                          Vec3(period / 2, -2.3, 0),
                                          hex: Math3D.amberHex, dashed: false,
                                          radius: 0.04))
                root.addChildNode(SB.value("T=\(fmt(period))", Vec3(0, -2.85, 0), o))
                root.addChildNode(SB.label("ω 越大周期越短", Vec3(0, 2.9, 0), o,
                                           hex: Math3D.violetHex))
                return root
            },
            readouts: { p in
                let omega = 0.6 + 2.2 * SB.clamp(p.a, 0, 1)
                return ["ω = \(fmt(omega))，周期 T = \\frac{2π}{ω} ≈ \(fmt(2 * Double.pi / omega))",
                        "横向伸缩与周期联动：ω 翻倍，T 减半"]
            },
            plot: { p in { x in sin((0.6 + 2.2 * SB.clamp(p.a, 0, 1)) * x) } })
        d["tf-abs-double-fold"] = SceneSpec(
            build: { p, o in
                transformScene(o: o, progress: p.a,
                               base: { ($0 * $0) * 0.3 - 1.8 },
                               moved: { abs(abs($0) * abs($0) * 0.3 - 1.8) },
                               note: "y=|f(|x|)| 双翻折")
            },
            readouts: { _ in
                ["双翻折：先左右对称（f(|x|)），再上下翻折（|·|）",
                 "结果关于 y 轴对称且值域非负"]
            },
            plot: { p in { x in
                let t = SB.clamp(p.a, 0, 1)
                let y = x * x * 0.3 - 1.8
                return y * (1 - t) + abs(y) * t
            } })
        return d
    }
    static let transformSpecs: [String: SceneSpec] = transformSpecsPart0().merging(transformSpecsPart1()) { a, _ in a }.merging(transformSpecsPart2()) { a, _ in a }
}

// MARK: - 导数专题 14（每专题自己的函数与临界结构）

extension MathScenesB {
    private static func derivativeSpecsPart0() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["dv-tangent"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double = { ($0 * $0 * $0 - 3 * $0) * 0.5 }
                root.addChildNode(SB.dualView { f($0) })
                let x0 = SB.clamp(p.a, -2.4, 2.4)
                let slope = (3 * x0 * x0 - 3) * 0.5
                root.addChildNode(SB.tangent(x0: x0, f: f, slope: slope))
                root.addChildNode(SB.mark(Vec3(x0, f(x0), 0), o, name: "切点",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.value("f′(x₀)=\(fmt(3 * x0 * x0 - 3))",
                                           Vec3(2.9, 3.0, 0), o))
                return root
            },
            readouts: { p in
                let slope = 3 * p.a * p.a - 3
                return ["切点横坐标 x₀ = \(fmt(p.a))，切线斜率 f′(x₀) = \(fmt(slope))",
                        slope > 0 ? "此处递增" : (slope < 0 ? "此处递减" : "此处为极值点"),
                        "「在点处切线」直接代导数；「过点切线」先设切点"]
            },
            plot: { _ in { x in x * x * x - 3 * x } })
        d["dv-monotone"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = SB.clamp(p.a, -2.5, 2.5)
                let f: (Double) -> Double = { ($0 * $0 * $0 / 3 - a * $0) * 0.55 }
                root.addChildNode(SB.dualView { f($0) })
                if a > 0.05 {
                    let r = sqrt(a)
                    root.addChildNode(SB.monotoneBand([(-4.2, -r, true),
                                                       (-r, r, false),
                                                       (r, 4.2, true)]))
                    root.addChildNode(SB.label("减区间", Vec3(0, -2.9, 0), o,
                                               hex: Math3D.roseHex))
                } else {
                    root.addChildNode(SB.monotoneBand([(-4.2, 4.2, true)]))
                    root.addChildNode(SB.label("全程递增", Vec3(0, -2.9, 0), o,
                                               hex: Math3D.mintHex))
                }
                return root
            },
            readouts: { p in
                [p.a > 0 ? "a > 0：f′ = x² − a 两根 ±\(fmt(sqrt(p.a)))，中间递减"
                         : "a ≤ 0：f′ ≥ 0 恒成立，全程递增",
                 "单调性由导数符号决定，色带与图像同步"]
            },
            plot: { p in { x in x * x * x / 3 - p.a * x } })
        d["dv-extremum"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = SB.clamp(p.a, -2, 2)
                let f: (Double) -> Double = { ($0 * $0 * $0 - 3 * $0 + a) * 0.45 }
                root.addChildNode(SB.dualView { f($0) })
                root.addChildNode(SB.mark(Vec3(-1, f(-1), 0), o, name: "极大值",
                                          hex: Math3D.mintHex))
                root.addChildNode(SB.mark(Vec3(1, f(1), 0), o, name: "极小值",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(-2.2, f(-1), 0), Vec3(2.2, f(-1), 0),
                                          hex: Math3D.mintHex))
                root.addChildNode(SB.line(Vec3(-2.2, f(1), 0), Vec3(2.2, f(1), 0),
                                          hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["极大值 f(-1) = \(fmt(2 + p.a))，极小值 f(1) = \(fmt(-2 + p.a))",
                 "极值是局部概念，最值要与端点比较"]
            },
            plot: { p in { x in x * x * x - 3 * x + p.a } })
        d["dv-hidden-zero"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = max(p.a, 0.05)
                // f(x)=lnx + a/x 型：导数零点解不出，设 x0 整体代入
                let f: (Double) -> Double? = { x in
                    x <= 0.05 ? nil : (log(x) + a / x) * 0.9 - 0.6
                }
                root.addChildNode(SB.dualView(f: f))
                let x0 = a
                if let y0 = f(x0) {
                    root.addChildNode(SB.mark(Vec3(min(x0, 4.0), y0, 0), o,
                                              name: "隐零点 x₀", hex: Math3D.roseHex))
                    root.addChildNode(SB.line(Vec3(min(x0, 4.0), -3.2, 0),
                                              Vec3(min(x0, 4.0), y0, 0),
                                              hex: Math3D.roseHex))
                }
                root.addChildNode(SB.label("设而不求·整体代入", Vec3(0, 3.05, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                let a = max(p.a, 0.05)
                return ["导数零点 x₀ = a = \(fmt(a))（由 f′(x₀) = 0 关系确定）",
                        "最小值 f(x₀) = ln a + 1 ≈ \(fmt(log(a) + 1))",
                        "隐零点：不解方程，用零点满足的关系化简"]
            },
            plot: { p in { x in x <= 0 ? nil : log(x) + max(p.a, 0.05) / x } })
        return d
    }
    private static func derivativeSpecsPart1() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["dv-tangent-scale"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                root.addChildNode(SB.dualView(hex: Math3D.mintHex) { exp($0) * 0.32 - 1.1 })
                root.addChildNode(SB.curve(hex: Math3D.amberHex) { ($0 + 1) * 0.32 - 1.1 })
                root.addChildNode(SB.mark(Vec3(0, -0.78, 0), o, name: "切点 (0,1)",
                                          hex: Math3D.roseHex))
                let x = SB.clamp(p.a, -2, 3)
                root.addChildNode(SB.line(Vec3(x, -3.2, 0), Vec3(x, exp(x) * 0.32 - 1.1, 0),
                                          hex: Math3D.slateHex))
                root.addChildNode(SB.label("eˣ ≥ x+1", Vec3(2.7, 2.7, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["x = \(fmt(p.a))：eˣ ≈ \(fmt(exp(p.a))) ≥ x + 1 = \(fmt(p.a + 1))",
                 "切线放缩：曲线在切线之上，等号在切点取得"]
            },
            plot: { _ in { x in exp(x) } })
        d["dv-construct"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = SB.clamp(p.a, -1.5, 2.5)
                // 构造 g(x)=f(x)-ax 型：原函数与构造函数的单调对照
                root.addChildNode(SB.curve(radius: 0.03, hex: Math3D.slateHex) {
                    log(max($0 + 2.2, 0.05)) * 1.1 - 0.8
                })
                root.addChildNode(SB.dualView { x in
                    log(max(x + 2.2, 0.05)) * 1.1 - 0.8 - a * x * 0.35
                })
                root.addChildNode(SB.label("原函数", Vec3(-3.3, 2.6, 0), o,
                                           hex: Math3D.slateHex))
                root.addChildNode(SB.label("构造 g(x)", Vec3(2.9, 2.6, 0), o,
                                           hex: Math3D.cyanHex))
                return root
            },
            readouts: { p in
                ["构造参数 a = \(fmt(p.a))：g(x) = f(x) − ax",
                 "构造目的：把不等式变成 g 的单调性问题"]
            },
            plot: { p in { x in log(max(x + 2.2, 0.05)) - p.a * x * 0.35 } })
        d["dv-param-monotone"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = SB.clamp(p.a, -2.5, 2.5)
                let f: (Double) -> Double = { ($0 * $0 * $0 / 3 - a * $0 * $0 / 2) * 0.4 }
                root.addChildNode(SB.dualView { f($0) })
                root.addChildNode(SB.mark(Vec3(0, 0, 0), o, name: "x=0",
                                          hex: Math3D.amberHex))
                if abs(a) > 0.08 {
                    root.addChildNode(SB.mark(Vec3(a, f(a), 0), o, name: "x=a",
                                              hex: Math3D.roseHex))
                }
                root.addChildNode(SB.label("两零点位置随 a 讨论", Vec3(0, 3.05, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                [p.a > 0 ? "a > 0：导数零点 0 与 a，中间递减"
                         : (p.a < 0 ? "a < 0：导数零点 a 与 0，中间递增"
                                    : "a = 0：导数恒非负，递增"),
                 "含参单调：先比较导数两零点大小再分区间"]
            },
            plot: { p in { x in x * x * x / 3 - p.a * x * x / 2 } })
        d["dv-extremum-shift"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = max(p.a, 0.05)
                let f: (Double) -> Double = { ($0 * $0 - 2 * a * log(max($0, 0.05))) * 0.45 }
                root.addChildNode(SB.curve(xFrom: 0.08, xTo: 4.2) { f($0) })
                root.addChildNode(NodeKit.surface(xRange: 0.1...4, zRange: -2...2,
                                                  steps: 30, hex: Math3D.indigoHex) { x, z in
                    min(max(f(x) * cos(z * 0.55) * 0.6, -3.3), 3.3)
                })
                let level = p.b
                root.addChildNode(SB.line(Vec3(0, level, 0), Vec3(4.3, level, 0),
                                          hex: Math3D.amberHex, dashed: false,
                                          radius: 0.03))
                root.addChildNode(SB.label("水平线 y=m", Vec3(3.4, level + 0.45, 0), o,
                                           hex: Math3D.amberHex))
                let x0 = sqrt(a)
                root.addChildNode(SB.mark(Vec3(x0, f(x0), 0), o, name: "极值点 x₀",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(x0, -3.2, 0), Vec3(x0, 3.2, 0),
                                          hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                let a = max(p.a, 0.05)
                return ["极值点 x₀ = √a = \(fmt(sqrt(a)))，水平线 m = \(fmt(p.b))",
                        "极值点偏移：两交点中点与 x₀ 不重合，用构造对称函数比较"]
            },
            plot: { p in { x in
                x <= 0 ? nil : x * x - 2 * max(p.a, 0.05) * log(x)
            } })
        return d
    }
    private static func derivativeSpecsPart2() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["dv-two-var"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let t = max(p.a, 0.05)
                // 换元 t=x2/x1 后单变量函数 φ(t)
                let phi: (Double) -> Double = { u in
                    u <= 0.05 ? 0 : (log(u) / (u - 1)) * 1.6 - 0.4
                }
                root.addChildNode(SB.curve(xFrom: 0.08, xTo: 4.6) { phi($0) })
                root.addChildNode(NodeKit.surface(xRange: 0.1...4.4, zRange: -2...2,
                                                  steps: 30, hex: Math3D.indigoHex) { x, z in
                    min(max(phi(x) * cos(z * 0.55) * 0.6, -3.3), 3.3)
                })
                let tx = min(t, 4.4)
                root.addChildNode(SB.mark(Vec3(tx, phi(tx), 0), o, name: "t",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(1, -3.2, 0), Vec3(1, 3.2, 0),
                                          hex: Math3D.slateHex))
                root.addChildNode(SB.label("t=1 为临界", Vec3(1.8, 2.9, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                ["两变量之比 t = \(fmt(p.a))",
                 "双变量化单变量：同除或换元 t = \\frac{x₂}{x₁} 后研究 φ(t)"]
            },
            plot: { _ in { u in u <= 0.05 || abs(u - 1) < 0.02 ? nil : log(u) / (u - 1) } })
        d["dv-common-tangent"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                root.addChildNode(SB.curve(hex: Math3D.cyanHex) { $0 * $0 * 0.32 - 1.5 })
                root.addChildNode(SB.curve(hex: Math3D.violetHex) {
                    -($0 - 1.6) * ($0 - 1.6) * 0.32 + 1.7
                })
                let m = SB.clamp(p.a, -2, 2)
                root.addChildNode(NodeKit.tube(
                    from: Vec3(-4.2, m * -4.2 * 0.45, 0),
                    to: Vec3(4.2, m * 4.2 * 0.45, 0),
                    radius: 0.04, hex: Math3D.amberHex))
                root.addChildNode(SB.label("公切线候选", Vec3(2.8, 2.9, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["切线斜率 m = \(fmt(p.a))",
                 "公切线：两曲线在各自切点处导数值相等且连线斜率相同"]
            },
            plot: { _ in { x in x * x * 0.32 - 1.5 } })
        d["dv-prove-ineq"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                root.addChildNode(SB.dualView(hex: Math3D.mintHex) { x in
                    x < -0.9 ? nil : (log(x + 1) - x / (x + 1)) * 1.7
                })
                root.addChildNode(SB.line(Vec3(-4.3, 0, 0), Vec3(4.3, 0, 0),
                                          hex: Math3D.roseHex, dashed: false, radius: 0.03))
                let x = SB.clamp(p.a, 0, 3)
                let y = (log(x + 1) - x / (x + 1)) * 1.7
                root.addChildNode(SB.mark(Vec3(x, y, 0), o, name: "P",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.label("差函数 ≥ 0", Vec3(2.7, 2.7, 0), o,
                                           hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                let x = max(p.a, 0)
                return ["x = \(fmt(x))：ln(1+x) ≈ \(fmt(log(x + 1))) ≥ \\frac{x}{1+x} ≈ \(fmt(x / (x + 1)))",
                        "导数证不等式：作差构造函数，证最小值非负"]
            },
            plot: { _ in { x in x <= -1 ? nil : log(x + 1) - x / (x + 1) } })
        d["dv-scale-sequence"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.a.rounded(), 1, 20))
                var partial = 0.0
                var pts: [Vec3] = []
                for k in 1...20 {
                    partial += 1.0 / Double(k * k)
                    let x = -3.9 + 7.8 * Double(k - 1) / 19
                    pts.append(Vec3(x, partial * 2.6 - 2.2, 0))
                }
                root.addChildNode(SB.dots(pts, hex: Math3D.cyanHex, connect: true))
                root.addChildNode(SB.line(Vec3(-4.3, 1.75 * 2.6 - 2.2, 0),
                                          Vec3(4.3, 1.75 * 2.6 - 2.2, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("放缩上界", Vec3(3.2, 1.75 * 2.6 - 1.75, 0), o,
                                           hex: Math3D.roseHex))
                if n >= 1 && n <= pts.count {
                    root.addChildNode(SB.mark(pts[n - 1], o, name: "Sₙ",
                                              hex: Math3D.amberHex))
                }
                return root
            },
            readouts: { p in
                let n = Int(SB.clamp(p.a.rounded(), 1, 20))
                var sum = 0.0
                for k in 1...max(n, 1) { sum += 1.0 / Double(k * k) }
                return ["n = \(n)，部分和 Sₙ ≈ \(fmt(sum))",
                        "裂项放缩：\\frac{1}{k²} < \\frac{1}{k(k−1)}，和有上界"]
            })
        return d
    }
    private static func derivativeSpecsPart3() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["dv-always-exists"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double = { ($0 * $0 * $0 - 3 * $0) * 0.42 }
                root.addChildNode(SB.dualView { f($0) })
                let level = SB.clamp(p.a, -2.5, 2.5) * 0.7
                root.addChildNode(SB.line(Vec3(-4.3, level, 0), Vec3(4.3, level, 0),
                                          hex: Math3D.amberHex, dashed: false,
                                          radius: 0.035))
                root.addChildNode(SB.label("y=a", Vec3(3.7, level + 0.45, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.mark(Vec3(-1, f(-1), 0), o, name: "极大",
                                          hex: Math3D.mintHex))
                root.addChildNode(SB.mark(Vec3(1, f(1), 0), o, name: "极小",
                                          hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                let level = p.a * 0.7
                let hi = 0.84
                let lo = -0.84
                let count = (level > hi || level < lo) ? 1
                    : ((level == hi || level == lo) ? 2 : 3)
                return ["水平线 a = \(fmt(p.a))，与曲线交点约 \(count) 个",
                        "恒成立看最小值，存在性看最大值，分离参数后读图"]
            },
            plot: { _ in { x in x * x * x - 3 * x } })
        d["dv-deriv-zero"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let shift = SB.clamp(p.a, -2.5, 2.5) * 0.55
                let f: (Double) -> Double = { ($0 * $0 * $0 - 3 * $0) * 0.42 + shift }
                root.addChildNode(SB.dualView { f($0) })
                root.addChildNode(SB.line(Vec3(-4.3, 0, 0), Vec3(4.3, 0, 0),
                                          hex: Math3D.roseHex, dashed: false, radius: 0.03))
                // 数值求零点标记
                var prevX = -3.0
                var prevY = f(prevX)
                for i in 1...120 {
                    let x = -3.0 + 6.0 * Double(i) / 120
                    let y = f(x)
                    if prevY == 0 || prevY * y < 0 {
                        root.addChildNode(SB.mark(Vec3(x, 0, 0), o, name: "零点",
                                                  hex: Math3D.amberHex, radius: 0.09))
                    }
                    prevX = x
                    prevY = y
                }
                _ = prevX
                return root
            },
            readouts: { p in
                let shift = p.a * 0.55
                let count = abs(shift) < 0.84 ? 3 : 1
                return ["平移量 a = \(fmt(p.a))，零点个数 \(count)",
                        "导数与零点综合：极值符号决定零点个数"]
            },
            plot: { p in { x in x * x * x - 3 * x + p.a } })
        return d
    }
    static let derivativeSpecs: [String: SceneSpec] = derivativeSpecsPart0().merging(derivativeSpecsPart1()) { a, _ in a }.merging(derivativeSpecsPart2()) { a, _ in a }.merging(derivativeSpecsPart3()) { a, _ in a }
}

// MARK: - 零点 8 + 函数性质 8

extension MathScenesB {
    private static func zeroPropertySpecsPart0() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["zero-count"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let level = (SB.clamp(p.a, 0, 1) - 0.5) * 2.4
                let f: (Double) -> Double = { ($0 * $0 * $0 - 3 * $0) * 0.42 }
                root.addChildNode(SB.dualView { f($0) + level })
                root.addChildNode(SB.line(Vec3(-4.3, 0, 0), Vec3(4.3, 0, 0),
                                          hex: Math3D.roseHex, dashed: false, radius: 0.03))
                root.addChildNode(SB.label("零点 = 与 x 轴交点", Vec3(0, 3.05, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                let level = (SB.clamp(p.a, 0, 1) - 0.5) * 2.4
                return ["上下平移 \(fmt(level))，零点个数 \(abs(level) < 0.84 ? 3 : 1)",
                        "方程 f(x) = 0 的根即函数零点"]
            },
            plot: { p in { x in
                x * x * x - 3 * x + (SB.clamp(p.a, 0, 1) - 0.5) * 5.7
            } })
        d["zero-intersect"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let k = (SB.clamp(p.a, 0, 1) - 0.5) * 3
                root.addChildNode(SB.curve(hex: Math3D.cyanHex) { $0 * $0 * 0.4 - 1.4 })
                root.addChildNode(SB.curve(hex: Math3D.roseHex) { k * $0 * 0.5 })
                root.addChildNode(SB.label("抛物线", Vec3(-3.4, 2.6, 0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(SB.label("直线 y=kx", Vec3(2.9, 2.6, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                let k = (SB.clamp(p.a, 0, 1) - 0.5) * 3
                let disc = k * k * 0.25 + 4 * 0.4 * 1.4
                return ["斜率 k ≈ \(fmt(k))，判别式 Δ ≈ \(fmt(disc)) > 0，两交点",
                        "交点个数问题转化为方程根个数，看判别式与临界相切"]
            },
            plot: { _ in { x in x * x * 0.4 - 1.4 } })
        d["zero-model"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let t = SB.clamp(p.a, 0, 1)
                // 指数增长 vs 线性增长模型对照
                root.addChildNode(SB.curve(xFrom: -1, xTo: 4.2, hex: Math3D.mintHex) {
                    pow(1.7, $0) * 0.35 - 1.6
                })
                root.addChildNode(SB.curve(xFrom: -1, xTo: 4.2, hex: Math3D.amberHex) {
                    $0 * (0.5 + t) - 1.2
                })
                root.addChildNode(SB.label("指数模型", Vec3(3.2, 2.7, 0), o,
                                           hex: Math3D.mintHex))
                root.addChildNode(SB.label("线性模型", Vec3(-0.6, 2.2, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { _ in
                ["函数模型：先选型（指数、对数、幂），再定参，最后检验",
                 "指数增长最终超过任何线性增长"]
            },
            plot: { _ in { x in pow(1.7, x) * 0.35 - 1.6 } })
        d["zero-bisection"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double = { ($0 * $0 * $0 + $0 - 1) * 0.55 }
                root.addChildNode(SB.dualView { f($0) })
                var lo = 0.0
                var hi = 1.6
                let steps = Int(SB.clamp(p.a, 0, 1) * 6)
                for i in 0..<6 {
                    let mid = (lo + hi) / 2
                    let alpha: CGFloat = i <= steps ? 0.85 : 0.25
                    root.addChildNode(NodeKit.box(
                        center: Vec3((lo + hi) / 2, -2.9 + Double(i) * 0.32, 0),
                        size: Vec3(max(hi - lo, 0.04), 0.2, 0.3),
                        hex: Math3D.amberHex, alpha: alpha))
                    if f(mid) * f(lo) <= 0 { hi = mid } else { lo = mid }
                }
                root.addChildNode(SB.mark(Vec3((lo + hi) / 2, 0, 0), o, name: "近似根",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("区间逐次减半", Vec3(0, 3.05, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                let steps = Int(SB.clamp(p.a, 0, 1) * 6)
                return ["已二分 \(steps) 次，区间长度变为原来的 \\frac{1}{\(Int(pow(2, Double(steps))))}",
                        "二分法前提：端点函数值异号"]
            },
            plot: { _ in { x in x * x * x + x - 1 } })
        return d
    }
    private static func zeroPropertySpecsPart1() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["zero-existence"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let shift = (SB.clamp(p.a, 0, 1) - 0.5) * 3
                let f: (Double) -> Double = { ($0 - 0.6) * 0.9 + shift * 0.5 }
                root.addChildNode(SB.dualView { f($0) })
                for x in [-2.0, 2.0] {
                    root.addChildNode(SB.mark(Vec3(x, f(x), 0), o,
                                              name: x < 0 ? "f(a)" : "f(b)",
                                              hex: Math3D.amberHex))
                    root.addChildNode(SB.line(Vec3(x, -3.2, 0), Vec3(x, f(x), 0),
                                              hex: Math3D.amberHex))
                }
                let product = f(-2) * f(2)
                root.addChildNode(SB.label(product < 0 ? "f(a)·f(b) < 0：必有零点"
                                                      : "同号：不能断定",
                                           Vec3(0, 3.05, 0), o,
                                           hex: product < 0 ? Math3D.mintHex
                                                            : Math3D.roseHex))
                return root
            },
            readouts: { p in
                let shift = (SB.clamp(p.a, 0, 1) - 0.5) * 3
                let fa = (-2.6) * 0.9 + shift * 0.5
                let fb = 1.4 * 0.9 + shift * 0.5
                return ["f(a) ≈ \(fmt(fa))，f(b) ≈ \(fmt(fb))",
                        fa * fb < 0 ? "异号且连续，区间内必有零点"
                                    : "同号时零点可能有也可能没有"]
            },
            plot: { p in { x in
                (x - 0.6) * 0.9 + (SB.clamp(p.a, 0, 1) - 0.5) * 1.5
            } })
        d["zero-param"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let level = (SB.clamp(p.a, 0, 1) - 0.5) * 3.4
                root.addChildNode(SB.dualView(hex: Math3D.violetHex) {
                    abs($0) * 0.85 - 1.5
                })
                root.addChildNode(SB.line(Vec3(-4.3, level, 0), Vec3(4.3, level, 0),
                                          hex: Math3D.amberHex, dashed: false,
                                          radius: 0.035))
                root.addChildNode(SB.label("y=a 分离参数", Vec3(2.8, level + 0.5, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.mark(Vec3(0, -1.5, 0), o, name: "临界",
                                          hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                let level = (SB.clamp(p.a, 0, 1) - 0.5) * 3.4
                let count = level < -1.5 ? 0 : (level == -1.5 ? 1 : 2)
                return ["参数 a 对应水平线高度 \(fmt(level))，交点 \(count) 个",
                        "含参零点：分离参数后数交点，临界值单独验"]
            },
            plot: { _ in { x in abs(x) * 0.85 - 1.5 } })
        d["zero-ineq"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double = { ($0 - 1) * ($0 + 2) * 0.32 }
                root.addChildNode(SB.dualView { f($0) })
                root.addChildNode(SB.monotoneBand([(-4.2, -2, true),
                                                   (-2, 1, false),
                                                   (1, 4.2, true)]))
                root.addChildNode(SB.label("f(x)>0", Vec3(-3.2, -2.9, 0), o,
                                           hex: Math3D.mintHex))
                root.addChildNode(SB.label("f(x)<0", Vec3(-0.5, -2.9, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.mark(Vec3(-2, 0, 0), o, name: "-2",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.mark(Vec3(1, 0, 0), o, name: "1",
                                          hex: Math3D.amberHex))
                _ = p
                return root
            },
            readouts: { _ in
                ["零点 -2 与 1 把数轴分三段，符号交替（穿根法）",
                 "函数不等式：先求零点，再按区间读符号"]
            },
            plot: { _ in { x in (x - 1) * (x + 2) * 0.32 } })
        d["zero-always-extremum"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let level = (SB.clamp(p.a, 0, 1) - 0.5) * 3
                let f: (Double) -> Double = { ($0 * $0) * 0.4 - 1.2 }
                root.addChildNode(SB.dualView { f($0) })
                root.addChildNode(SB.line(Vec3(-4.3, level, 0), Vec3(4.3, level, 0),
                                          hex: Math3D.amberHex, dashed: false,
                                          radius: 0.035))
                root.addChildNode(SB.mark(Vec3(0, -1.2, 0), o, name: "最小值",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label(level <= -1.2 ? "a ≤ 最小值：恒成立"
                                                        : "a > 最小值：不恒成立",
                                           Vec3(0, 3.05, 0), o,
                                           hex: level <= -1.2 ? Math3D.mintHex
                                                              : Math3D.roseHex))
                return root
            },
            readouts: { p in
                let level = (SB.clamp(p.a, 0, 1) - 0.5) * 3
                return ["a = \(fmt(level))，函数最小值 -1.2",
                        "恒成立 a ≤ f(x) 等价于 a ≤ 最小值；存在性看最大值"]
            },
            plot: { _ in { x in x * x * 0.4 - 1.2 } })
        return d
    }
    private static func zeroPropertySpecsPart2() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["prop-domain"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let left = SB.clamp(p.a, -3, 1)
                let right = SB.clamp(p.b + 2, left + 0.4, 4)
                root.addChildNode(SB.curve(xFrom: left, xTo: right, hex: Math3D.cyanHex) {
                    sqrt(max($0 - left, 0)) * 0.9 + log(max(right - $0, 0.05)) * 0.5
                })
                root.addChildNode(NodeKit.box(
                    center: Vec3((left + right) / 2, -2.9, 0),
                    size: Vec3(right - left, 0.22, 0.35),
                    hex: Math3D.mintHex, alpha: 0.8))
                root.addChildNode(SB.mark(Vec3(left, -2.9, 0), o, name: "左端点",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.mark(Vec3(right, -2.9, 0), o, name: "右端点",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("定义域区间", Vec3(0, 3.05, 0), o,
                                           hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                ["定义域约 [\(fmt(SB.clamp(p.a, -3, 1))), \(fmt(SB.clamp(p.b + 2, -2, 4))))",
                 "根式内非负、真数大于零、分母不为零，取交集"]
            },
            plot: { p in { x in
                let left = SB.clamp(p.a, -3, 1)
                let right = SB.clamp(p.b + 2, left + 0.4, 4)
                if x < left || x >= right { return nil }
                return sqrt(x - left) + log(right - x) * 0.5
            } })
        d["prop-range-extremum"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let right = SB.clamp(p.a, 1, 4.2)
                let a = abs(p.b) < 0.1 ? 0.1 : p.b * 0.4
                let f: (Double) -> Double = { a * ($0 - 1) * ($0 - 1) - 1.2 }
                root.addChildNode(SB.curve(xFrom: -2.5, xTo: right, hex: Math3D.cyanHex) {
                    f($0)
                })
                root.addChildNode(SB.curve(xFrom: right, xTo: 4.2, radius: 0.024,
                                           hex: Math3D.slateHex) { f($0) })
                root.addChildNode(SB.line(Vec3(right, -3.2, 0), Vec3(right, f(right), 0),
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.mark(Vec3(1, -1.2, 0), o, name: "顶点",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("闭区间上求值域", Vec3(0, 3.05, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                ["区间右端点 t = \(fmt(p.a))，顶点横坐标 1 \(p.a >= 1 ? "在区间内" : "在区间外")",
                 "值域：先看顶点是否在区间内，再比端点值"]
            },
            plot: { p in { x in
                x > SB.clamp(p.a, 1, 4.2) ? nil : p.b * 0.4 * (x - 1) * (x - 1) - 1.2
            } })
        d["prop-parity"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let f: (Double) -> Double = { $0 * $0 * $0 * 0.16 + p.a * $0 * $0 * 0.3 + p.b * 0.5 }
                root.addChildNode(SB.dualView { f($0) })
                root.addChildNode(SB.mark(Vec3(1.6, f(1.6), 0), o, name: "P",
                                          hex: Math3D.mintHex))
                root.addChildNode(SB.mark(Vec3(-1.6, f(-1.6), 0), o, name: "P′",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(1.6, f(1.6), 0), Vec3(-1.6, f(-1.6), 0),
                                          hex: Math3D.slateHex))
                let isOdd = abs(p.a) < 0.08 && abs(p.b) < 0.08
                root.addChildNode(SB.label(isOdd ? "关于原点对称：奇函数" : "对称被破坏",
                                           Vec3(0, 3.05, 0), o,
                                           hex: isOdd ? Math3D.mintHex : Math3D.roseHex))
                return root
            },
            readouts: { p in
                [abs(p.a) < 0.08 && abs(p.b) < 0.08
                    ? "a = b = 0：奇函数，f(-x) = -f(x)"
                    : "a、b 非零破坏奇性（偶次项与常数项）",
                 "判奇偶先看定义域是否关于原点对称"]
            },
            plot: { p in { x in x * x * x * 0.16 + p.a * x * x * 0.3 + p.b * 0.5 } })
        d["prop-period"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let w = max(p.a, 0.1)
                root.addChildNode(SB.dualView(hex: Math3D.violetHex) { sin(w * $0) * 1.6 })
                let period = 2 * Double.pi / w
                if period <= 8.4 {
                    root.addChildNode(SB.line(Vec3(-period / 2, -2.3, 0),
                                              Vec3(period / 2, -2.3, 0),
                                              hex: Math3D.amberHex, dashed: false,
                                              radius: 0.04))
                    root.addChildNode(SB.value("T=\(fmt(period))", Vec3(0, -2.85, 0), o))
                }
                return root
            },
            readouts: { p in
                ["角频率 ω = \(fmt(p.a))，周期 T = \\frac{2π}{ω} ≈ \(fmt(2 * Double.pi / max(p.a, 0.01)))",
                 "周期性：f(x + T) = f(x)，图像每 T 重复"]
            },
            plot: { p in { x in sin(max(p.a, 0.1) * x) } })
        return d
    }
    private static func zeroPropertySpecsPart3() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["prop-symmetry"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let h = SB.clamp(p.a, -2.5, 2.5)
                let k = SB.clamp(p.b, -2, 2) * 0.6
                let f: (Double) -> Double = { ($0 - h) * ($0 - h) * 0.4 + k - 1 }
                root.addChildNode(SB.dualView { f($0) })
                root.addChildNode(SB.line(Vec3(h, -3.2, 0), Vec3(h, 3.2, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("对称轴 x=h", Vec3(h + 0.9, 2.9, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.mark(Vec3(h, k - 1, 0), o, name: "顶点",
                                          hex: Math3D.amberHex))
                for dx in [1.2, 2.1] {
                    root.addChildNode(SB.mark(Vec3(h + dx, f(h + dx), 0), o,
                                              hex: Math3D.mintHex, radius: 0.08))
                    root.addChildNode(SB.mark(Vec3(h - dx, f(h - dx), 0), o,
                                              hex: Math3D.mintHex, radius: 0.08))
                }
                return root
            },
            readouts: { p in
                ["对称轴 x = \(fmt(p.a))，中心纵坐标 k = \(fmt(p.b))",
                 "轴对称 f(h + x) = f(h − x)；中心对称 f(h + x) + f(h − x) = 2k"]
            },
            plot: { p in { x in (x - p.a) * (x - p.a) * 0.4 + p.b * 0.6 - 1 } })
        d["prop-monotone-judge"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = SB.clamp(p.a, -2.5, 2.5)
                let f: (Double) -> Double = { ($0 * $0 * $0 / 3 + a * $0) * 0.45 }
                root.addChildNode(SB.dualView { f($0) })
                if a < -0.05 {
                    let r = sqrt(-a)
                    root.addChildNode(SB.monotoneBand([(-4.2, -r, true),
                                                       (-r, r, false),
                                                       (r, 4.2, true)]))
                } else {
                    root.addChildNode(SB.monotoneBand([(-4.2, 4.2, true)]))
                }
                root.addChildNode(SB.label(a < -0.05 ? "增—减—增" : "单调递增",
                                           Vec3(0, -2.9, 0), o, hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                [p.a < 0 ? "a < 0：先增后减再增" : "a ≥ 0：单调递增",
                 "判定单调：定义法作差、导数法看符号、复合看同增异减"]
            },
            plot: { p in { x in x * x * x / 3 + p.a * x } })
        d["prop-graph-recognition"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = SB.clamp(p.a, -2.5, 2.5)
                // 识图：奇偶/特殊值/渐近线三线索同图
                let f: (Double) -> Double? = { x in
                    abs(x) < 0.15 ? nil : (x + a) / x * 0.9
                }
                root.addChildNode(SB.dualView(f: f))
                root.addChildNode(SB.line(Vec3(-4.3, 0.9, 0), Vec3(4.3, 0.9, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.mark(Vec3(-a, 0, 0), o, name: "零点",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.label("看奇偶·特殊值·渐近线", Vec3(0, 3.05, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                ["参数 a = \(fmt(p.a))，零点 x = \(fmt(-p.a))，水平渐近线 y = 1",
                 "图像识别三步：定义域奇偶、特殊点、趋势渐近线"]
            },
            plot: { p in { x in abs(x) < 0.05 ? nil : (x + p.a) / x } })
        d["prop-new-definition"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = SB.clamp(p.a, -2.5, 2.5)
                // 新定义：f(x)=max{x, a-x} 型包络
                let f: (Double) -> Double = { max($0 * 0.7, (a - $0) * 0.7) - 0.4 }
                root.addChildNode(SB.curve(radius: 0.026, hex: Math3D.slateHex) {
                    $0 * 0.7 - 0.4
                })
                root.addChildNode(SB.curve(radius: 0.026, hex: Math3D.slateHex) {
                    (a - $0) * 0.7 - 0.4
                })
                root.addChildNode(SB.dualView(hex: Math3D.amberHex) { f($0) })
                root.addChildNode(SB.mark(Vec3(a / 2, f(a / 2), 0), o, name: "交点",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("新定义取较大者", Vec3(0, 3.05, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["参数 a = \(fmt(p.a))，两直线交点横坐标 \(fmt(p.a / 2))",
                 "新定义函数：先翻译定义，再分段画图"]
            },
            plot: { p in { x in max(x * 0.7, (p.a - x) * 0.7) - 0.4 } })
        return d
    }
    static let zeroPropertySpecs: [String: SceneSpec] = zeroPropertySpecsPart0().merging(zeroPropertySpecsPart1()) { a, _ in a }.merging(zeroPropertySpecsPart2()) { a, _ in a }.merging(zeroPropertySpecsPart3()) { a, _ in a }
}
