import SceneKit
import SwiftUI
import UIKit

// MARK: - 线B 圆锥曲线 13 专属场景
// 双圆锥截面：θ 为截平面与轴夹角，α 为半顶角，离心率 e = cosθ / cosα
// （θ = 90° 圆，α < θ < 90° 椭圆，θ = α 抛物线临界，θ < α 双曲线）。

extension MathScenesB {
    private static func conicSpecsPart0() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["conic-double-cone"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let theta = SB.clamp(p.a, 2, 90) * Double.pi / 180
                let alpha = SB.clamp(p.b, 12, 55) * Double.pi / 180
                let height = 3.1
                let radius = height * tan(alpha)
                for sign in [1.0, -1.0] {
                    root.addChildNode(SB.glassCone(
                        center: Vec3(0, sign * height / 2, 0), radius: radius,
                        height: height, hex: Math3D.indigoHex,
                        flipped: sign < 0, alpha: 0.2))
                    for k in 0..<10 {
                        let t = Double(k) * Double.pi / 5
                        root.addChildNode(NodeKit.tube(
                            from: Vec3(0, 0, 0),
                            to: Vec3(radius * cos(t), sign * height, radius * sin(t)),
                            radius: 0.013, hex: Math3D.cyanHex, emissive: 0.25,
                            alpha: 0.55))
                    }
                }
                root.addChildNode(SB.line(Vec3(0, -3.6, 0), Vec3(0, 3.6, 0),
                                          hex: Math3D.slateHex, radius: 0.025))
                root.addChildNode(SB.label("轴", Vec3(0.45, 3.5, 0), o,
                                           hex: Math3D.slateHex))
                root.addChildNode(SB.mark(Vec3(0, 0, 0), o, name: "顶点",
                                          hex: Math3D.whiteHex, radius: 0.09))
                // 截平面：与轴夹角 θ，绕 z 轴倾斜 (90°-θ)
                let tilt = Double.pi / 2 - theta
                let planeNode = SCNNode()
                planeNode.position = Vec3(0, 1.25, 0).scn
                planeNode.eulerAngles.z = Float(tilt)
                planeNode.addChildNode(NodeKit.box(
                    center: Vec3(0, 0, 0), size: Vec3(6.2, 0.05, 4.6),
                    hex: Math3D.amberHex, alpha: 0.16))
                let e = cos(theta) / cos(alpha)
                var pts: [Vec3] = []
                if e < 0.985 {
                    let aE = 1.25 / max(1 - e * e * 0.6, 0.3)
                    let bE = aE * sqrt(max(1 - e * e, 0.03))
                    for i in 0...100 {
                        let t = Double(i) / 100 * 2 * Double.pi
                        pts.append(Vec3(aE * cos(t), 0.07, bE * sin(t)))
                    }
                    planeNode.addChildNode(NodeKit.polyline(pts, radius: 0.05,
                                                            hex: Math3D.roseHex))
                    planeNode.addChildNode(NodeKit.face(pts, hex: Math3D.roseHex,
                                                        alpha: 0.2))
                } else if e < 1.04 {
                    for i in 0...80 {
                        let z = -2.5 + 5.0 * Double(i) / 80
                        pts.append(Vec3(0.4 * z * z - 1.15, 0.07, z))
                    }
                    planeNode.addChildNode(NodeKit.polyline(pts, radius: 0.05,
                                                            hex: Math3D.roseHex))
                } else {
                    for branch in [1.0, -1.0] {
                        var branchPts: [Vec3] = []
                        for i in 0...70 {
                            let z = -2.4 + 4.8 * Double(i) / 70
                            let x = branch * 0.8 * sqrt(1 + (z / 1.1) * (z / 1.1))
                            branchPts.append(Vec3(x, 0.07, z))
                        }
                        planeNode.addChildNode(NodeKit.polyline(
                            branchPts, radius: 0.05, hex: Math3D.roseHex))
                    }
                }
                root.addChildNode(planeNode)
                let name = e < 0.06 ? "圆 e=0" : (e < 0.985 ? "椭圆 0<e<1"
                    : (e < 1.04 ? "抛物线 e=1（临界）" : "双曲线 e>1"))
                root.addChildNode(SB.label(name, Vec3(0, 4.05, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.value("e=\(fmt(e))", Vec3(3.1, 3.2, 0), o))
                root.addChildNode(SB.value("θ=\(fmt(p.a))° α=\(fmt(p.b))°",
                                           Vec3(-3.1, 3.2, 0), o))
                return root
            },
            readouts: { p in
                let theta = SB.clamp(p.a, 2, 90) * Double.pi / 180
                let alpha = SB.clamp(p.b, 12, 55) * Double.pi / 180
                let e = cos(theta) / cos(alpha)
                let name = e < 0.06 ? "圆" : (e < 0.985 ? "椭圆"
                    : (e < 1.04 ? "抛物线（截面与母线平行，临界）" : "双曲线"))
                return ["截面与轴夹角 " + AngleFormat.degreeReadout(name: "θ", degrees: p.a)
                        + "，半顶角 " + AngleFormat.degreeReadout(name: "α", degrees: p.b),
                        "截线：\(name)，离心率 e = \\frac{cosθ}{cosα} ≈ \(fmt(e))",
                        "θ = α 是抛物线临界，θ 更小截到双锥成双曲线"]
            })
        d["conic-circle"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let r = SB.clamp(p.a, 0.5, 3.2)
                let d = SB.clamp(p.b, 0, 4.2)
                root.addChildNode(SB.ring(center: Vec3(0, 0, 0), radius: r,
                                          hex: Math3D.cyanHex, tubeRadius: 0.05))
                root.addChildNode(SB.mark(Vec3(0, 0, 0), o, name: "圆心 O",
                                          hex: Math3D.amberHex))
                root.addChildNode(NodeKit.tube(from: Vec3(0, 0, 0),
                                                to: Vec3(r * 0.7, r * 0.71, 0),
                                                radius: 0.03, hex: Math3D.amberHex))
                root.addChildNode(SB.label("r", Vec3(r * 0.45, r * 0.45, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(NodeKit.tube(from: Vec3(-4.3, d - 1.2, 0),
                                                to: Vec3(4.3, d - 1.2, 0),
                                                radius: 0.04, hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(0, 0, 0), Vec3(0, d - 1.2, 0),
                                          hex: Math3D.mintHex))
                root.addChildNode(SB.label("d", Vec3(0.45, (d - 1.2) / 2, 0), o,
                                           hex: Math3D.mintHex))
                if d < r {
                    let half = sqrt(r * r - d * d)
                    root.addChildNode(SB.mark(Vec3(-half, d - 1.2, 0), o, name: "A",
                                              hex: Math3D.roseHex))
                    root.addChildNode(SB.mark(Vec3(half, d - 1.2, 0), o, name: "B",
                                              hex: Math3D.roseHex))
                }
                return root
            },
            readouts: { p in
                let rel = p.b < p.a - 0.02 ? "相交（两交点）"
                    : (p.b > p.a + 0.02 ? "相离（无交点）" : "相切（一交点）")
                let chord = p.b < p.a ? 2 * sqrt(p.a * p.a - p.b * p.b) : 0
                return ["半径 r = \(fmt(p.a))，圆心到直线距离 d = \(fmt(p.b))",
                        "位置关系：\(rel)，弦长 ≈ \(fmt(chord))"]
            })
        d["conic-ellipse"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = SB.clamp(p.a, 1.2, 3.8)
                let e = SB.clamp(p.b, 0, 0.95)
                let c = a * e
                let b = sqrt(max(a * a - c * c, 0.05))
                var pts: [Vec3] = []
                for i in 0...120 {
                    let t = Double(i) / 120 * 2 * Double.pi
                    pts.append(Vec3(a * cos(t), b * sin(t), 0))
                }
                root.addChildNode(NodeKit.polyline(pts, radius: 0.05,
                                                   hex: Math3D.violetHex))
                for sign in [-1.0, 1.0] {
                    root.addChildNode(SB.mark(Vec3(sign * c, 0, 0), o,
                                              name: sign < 0 ? "F₁" : "F₂",
                                              hex: Math3D.amberHex))
                }
                let t = 0.85
                let point = Vec3(a * cos(t), b * sin(t), 0)
                root.addChildNode(SB.mark(point, o, name: "P", hex: Math3D.roseHex))
                root.addChildNode(NodeKit.tube(from: Vec3(-c, 0, 0), to: point,
                                               radius: 0.028, hex: Math3D.mintHex))
                root.addChildNode(NodeKit.tube(from: Vec3(c, 0, 0), to: point,
                                               radius: 0.028, hex: Math3D.mintHex))
                root.addChildNode(SB.value("e=\(fmt(e))", Vec3(3.3, 2.9, 0), o))
                return root
            },
            readouts: { p in
                let a = p.a
                let c = a * SB.clamp(p.b, 0, 0.95)
                let b = sqrt(max(a * a - c * c, 0))
                return ["a = \(fmt(a))，c = \(fmt(c))，b = \(fmt(b))，e = \(fmt(p.b))",
                        "|PF₁| + |PF₂| = 2a = \(fmt(2 * a))（两钉一线）",
                        "e 越接近 1 越扁，越接近 0 越圆"]
            })
        d["conic-hyperbola"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = SB.clamp(p.a, 0.5, 2.6)
                let e = SB.clamp(p.b, 1.02, 2.6)
                let c = a * e
                let b = sqrt(max(c * c - a * a, 0.05))
                for branch in [-1.0, 1.0] {
                    var pts: [Vec3] = []
                    for i in 0...90 {
                        let y = -3.2 + 6.4 * Double(i) / 90
                        let x = branch * a * sqrt(1 + (y / b) * (y / b))
                        if abs(x) <= 4.3 { pts.append(Vec3(x, y, 0)) }
                    }
                    root.addChildNode(NodeKit.polyline(pts, radius: 0.05,
                                                       hex: Math3D.roseHex))
                    root.addChildNode(SB.mark(Vec3(branch * a, 0, 0), o,
                                              name: branch < 0 ? "A₁" : "A₂",
                                              hex: Math3D.whiteHex, radius: 0.08))
                }
                for sign in [-1.0, 1.0] {
                    root.addChildNode(SB.line(
                        Vec3(-4.2, sign * (b / a) * -4.2, 0),
                        Vec3(4.2, sign * (b / a) * 4.2, 0), hex: Math3D.slateHex))
                    root.addChildNode(SB.mark(Vec3(sign * c, 0, 0), o,
                                              name: sign < 0 ? "F₁" : "F₂",
                                              hex: Math3D.amberHex))
                }
                root.addChildNode(SB.label("渐近线", Vec3(3.3, (b / a) * 3.3 + 0.4, 0),
                                           o, hex: Math3D.slateHex))
                root.addChildNode(SB.value("e=\(fmt(e))", Vec3(-3.4, 2.9, 0), o))
                return root
            },
            readouts: { p in
                let c = p.a * p.b
                let b = sqrt(max(c * c - p.a * p.a, 0))
                return ["a = \(fmt(p.a))，c = \(fmt(c))，b = \(fmt(b))，e = \(fmt(p.b)) > 1",
                        "||PF₁| - |PF₂|| = 2a，渐近线斜率 ±\(fmt(b / max(p.a, 0.01)))"]
            })
        return d
    }
    private static func conicSpecsPart1() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["conic-parabola"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let pp = SB.clamp(p.a, 0.3, 3.2)
                root.addChildNode(SB.curve(xFrom: 0, xTo: 4.2, hex: Math3D.mintHex) {
                    sqrt(2 * pp * $0)
                })
                root.addChildNode(SB.curve(xFrom: 0, xTo: 4.2, hex: Math3D.mintHex) {
                    -sqrt(2 * pp * $0)
                })
                root.addChildNode(SB.mark(Vec3(pp / 2, 0, 0), o, name: "焦点 F",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.line(Vec3(-pp / 2, -3.4, 0), Vec3(-pp / 2, 3.4, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("准线", Vec3(-pp / 2 - 0.6, 3.0, 0), o,
                                           hex: Math3D.roseHex))
                let x0 = 2.3
                let y0 = sqrt(2 * pp * x0)
                let point = Vec3(x0, y0, 0)
                root.addChildNode(SB.mark(point, o, name: "P", hex: Math3D.violetHex))
                root.addChildNode(NodeKit.tube(from: point, to: Vec3(pp / 2, 0, 0),
                                               radius: 0.028, hex: Math3D.violetHex))
                root.addChildNode(SB.line(point, Vec3(-pp / 2, y0, 0),
                                          hex: Math3D.violetHex))
                root.addChildNode(SB.label("等距", Vec3(1.2, y0 + 0.45, 0), o,
                                           hex: Math3D.violetHex))
                return root
            },
            readouts: { p in
                ["p = \(fmt(p.a))，焦点 (\(fmt(p.a / 2)), 0)，准线 x = \(fmt(-p.a / 2))",
                 "焦半径 |PF| = x₀ + \\frac{p}{2}，通径长 2p = \(fmt(2 * p.a))"]
            })
        d["conic-line"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = 3.0
                let b = 1.9
                var pts: [Vec3] = []
                for i in 0...110 {
                    let t = Double(i) / 110 * 2 * Double.pi
                    pts.append(Vec3(a * cos(t), b * sin(t), 0))
                }
                root.addChildNode(NodeKit.polyline(pts, radius: 0.045,
                                                   hex: Math3D.violetHex))
                let k = SB.clamp(p.a, -2.5, 2.5)
                let m = SB.clamp(p.b, -3, 3)
                root.addChildNode(NodeKit.tube(
                    from: Vec3(-4.3, k * -4.3 + m, 0), to: Vec3(4.3, k * 4.3 + m, 0),
                    radius: 0.04, hex: Math3D.amberHex))
                // 联立判别式
                let qa = b * b + a * a * k * k
                let qb = 2 * a * a * k * m
                let qc = a * a * (m * m - b * b)
                let disc = qb * qb - 4 * qa * qc
                if disc > 0 {
                    for sign in [-1.0, 1.0] {
                        let x = (-qb + sign * sqrt(disc)) / (2 * qa)
                        root.addChildNode(SB.mark(Vec3(x, k * x + m, 0), o,
                                                  name: sign < 0 ? "A" : "B",
                                                  hex: Math3D.roseHex))
                    }
                }
                root.addChildNode(SB.value("Δ\(disc > 0 ? ">0" : (disc == 0 ? "=0" : "<0"))",
                                           Vec3(3.3, 3.0, 0), o))
                return root
            },
            readouts: { p in
                let a = 3.0
                let b = 1.9
                let qa = b * b + a * a * p.a * p.a
                let qb = 2 * a * a * p.a * p.b
                let qc = a * a * (p.b * p.b - b * b)
                let disc = qb * qb - 4 * qa * qc
                let chord = disc > 0
                    ? sqrt(1 + p.a * p.a) * sqrt(disc) / qa : 0
                return ["直线斜率 k = \(fmt(p.a))，截距 m = \(fmt(p.b))",
                        "判别式 Δ ≈ \(fmt(disc))（\(disc > 0 ? "相交" : (disc == 0 ? "相切" : "相离"))），弦长 ≈ \(fmt(chord))"]
            })
        d["conic-midchord"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = 3.2
                let b = 2.0
                var pts: [Vec3] = []
                for i in 0...110 {
                    let t = Double(i) / 110 * 2 * Double.pi
                    pts.append(Vec3(a * cos(t), b * sin(t), 0))
                }
                root.addChildNode(NodeKit.polyline(pts, radius: 0.045,
                                                   hex: Math3D.violetHex))
                let x0 = SB.clamp(p.a, -2.2, 2.2)
                let y0 = SB.clamp(p.b, -1.5, 1.5)
                // 点差法：弦斜率 k = -b²x0/(a²y0)
                let k = abs(y0) < 0.12 ? 6.0 : -b * b * x0 / (a * a * y0)
                root.addChildNode(NodeKit.tube(
                    from: Vec3(x0 - 2.2, y0 - 2.2 * k, 0),
                    to: Vec3(x0 + 2.2, y0 + 2.2 * k, 0),
                    radius: 0.04, hex: Math3D.amberHex))
                root.addChildNode(SB.mark(Vec3(x0, y0, 0), o, name: "中点 M",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(0, 0, 0), Vec3(x0, y0, 0),
                                          hex: Math3D.mintHex))
                root.addChildNode(SB.label("OM 与弦斜率之积定值", Vec3(0, 3.05, 0), o,
                                           hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                let k = abs(p.b) < 0.12 ? Double.infinity
                    : -4 * p.a / (10.24 * p.b)
                return ["中点 M(\(fmt(p.a)), \(fmt(p.b)))",
                        k.isFinite ? "点差法得弦斜率 k ≈ \(fmt(k))"
                                   : "中点在 x 轴上，弦垂直于 x 轴",
                        "k弦 · kOM = -\\frac{b²}{a²}（定值）"]
            })
        d["conic-fixed-point"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                var pts: [Vec3] = []
                for i in 0...110 {
                    let t = Double(i) / 110 * 2 * Double.pi
                    pts.append(Vec3(3.1 * cos(t), 1.9 * sin(t), 0))
                }
                root.addChildNode(NodeKit.polyline(pts, radius: 0.045,
                                                   hex: Math3D.violetHex))
                let fixed = Vec3(1.0, 0.5, 0)
                for lambda in [-1.6, -0.7, 0.0, 0.8, 1.7] {
                    let isCurrent = abs(lambda - SB.clamp(p.a, -2, 2)) < 0.45
                    root.addChildNode(NodeKit.tube(
                        from: Vec3(-4.2, fixed.y + lambda * (-4.2 - fixed.x) * 0.45, 0),
                        to: Vec3(4.2, fixed.y + lambda * (4.2 - fixed.x) * 0.45, 0),
                        radius: isCurrent ? 0.045 : 0.022,
                        hex: isCurrent ? Math3D.amberHex : Math3D.slateHex,
                        emissive: isCurrent ? 0.6 : 0.2, alpha: isCurrent ? 1 : 0.55))
                }
                root.addChildNode(SB.mark(fixed, o, name: "定点", hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["直线系参数 λ = \(fmt(p.a))，所有直线过同一定点",
                 "定点问题：把方程整理成 λ·f(x,y) + g(x,y) = 0，解 f = g = 0"]
            })
        return d
    }
    private static func conicSpecsPart2() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["conic-fixed-value"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                root.addChildNode(SB.curve(xFrom: 0, xTo: 4.2, hex: Math3D.mintHex) {
                    sqrt(4 * $0)
                })
                root.addChildNode(SB.curve(xFrom: 0, xTo: 4.2, hex: Math3D.mintHex) {
                    -sqrt(4 * $0)
                })
                let k = abs(p.a) < 0.15 ? 0.15 : SB.clamp(p.a, -2.5, 2.5)
                // 过焦点 (1,0) 的弦
                root.addChildNode(NodeKit.tube(
                    from: Vec3(1 - 2.6, -2.6 * k, 0), to: Vec3(1 + 2.6, 2.6 * k, 0),
                    radius: 0.04, hex: Math3D.amberHex))
                root.addChildNode(SB.mark(Vec3(1, 0, 0), o, name: "焦点 F",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("斜率变·定值不变", Vec3(0, 3.05, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["弦斜率 k = \(fmt(p.a))",
                 "定值问题：设而不求，韦达定理整体代入后参数消去"]
            })
        d["conic-area"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                var pts: [Vec3] = []
                for i in 0...110 {
                    let t = Double(i) / 110 * 2 * Double.pi
                    pts.append(Vec3(3.1 * cos(t), 1.9 * sin(t), 0))
                }
                root.addChildNode(NodeKit.polyline(pts, radius: 0.045,
                                                   hex: Math3D.violetHex))
                let k = SB.clamp(p.a, -2.5, 2.5)
                let m = 0.8
                root.addChildNode(NodeKit.tube(
                    from: Vec3(-4.2, k * -4.2 + m, 0), to: Vec3(4.2, k * 4.2 + m, 0),
                    radius: 0.04, hex: Math3D.amberHex))
                let qa = 1.9 * 1.9 + 3.1 * 3.1 * k * k
                let qb = 2 * 3.1 * 3.1 * k * m
                let qc = 3.1 * 3.1 * (m * m - 1.9 * 1.9)
                let disc = qb * qb - 4 * qa * qc
                if disc > 0 {
                    let x1 = (-qb - sqrt(disc)) / (2 * qa)
                    let x2 = (-qb + sqrt(disc)) / (2 * qa)
                    let pa = Vec3(x1, k * x1 + m, 0)
                    let pb = Vec3(x2, k * x2 + m, 0)
                    root.addChildNode(NodeKit.face([Vec3(0, 0, 0), pa, pb],
                                                   hex: Math3D.amberHex, alpha: 0.3))
                    root.addChildNode(SB.mark(pa, o, name: "A", hex: Math3D.roseHex))
                    root.addChildNode(SB.mark(pb, o, name: "B", hex: Math3D.roseHex))
                }
                root.addChildNode(SB.mark(Vec3(0, 0, 0), o, name: "O",
                                          hex: Math3D.whiteHex))
                return root
            },
            readouts: { p in
                ["弦斜率 k = \(fmt(p.a))，三角形 OAB 面积随 k 变化",
                 "面积最值：S = \\frac{1}{2}·弦长·点到直线距离，化为单变量求最值"]
            })
        d["conic-locus"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let t = p.a
                // 动点轨迹：椭圆参数方程描点
                var pts: [Vec3] = []
                for i in 0...110 {
                    let u = Double(i) / 110 * 2 * Double.pi
                    pts.append(Vec3(3.0 * cos(u), 1.8 * sin(u), 0))
                }
                root.addChildNode(NodeKit.polyline(pts, radius: 0.03,
                                                   hex: Math3D.slateHex, emissive: 0.25))
                let wrapped = t.truncatingRemainder(dividingBy: 2 * Double.pi)
                let steps = Int(wrapped / (2 * Double.pi) * 40)
                var trail: [Vec3] = []
                for i in 0...max(steps, 1) {
                    let u = wrapped * Double(i) / Double(max(steps, 1))
                    trail.append(Vec3(3.0 * cos(u), 1.8 * sin(u), 0))
                }
                root.addChildNode(NodeKit.polyline(trail, radius: 0.05,
                                                   hex: Math3D.roseHex))
                root.addChildNode(SB.mark(Vec3(3.0 * cos(t), 1.8 * sin(t), 0), o,
                                          name: "动点 P", hex: Math3D.amberHex))
                root.addChildNode(SB.label("轨迹逐步描出", Vec3(0, 3.05, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["动点参数 t = \(fmt(p.a))，P(\(fmt(3 * cos(p.a))), \(fmt(1.8 * sin(p.a))))",
                 "轨迹方程：直接法、定义法、相关点法、参数法，消参得方程"]
            })
        d["conic-eccentricity"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let e = SB.clamp(p.a, 0.02, 2.6)
                let a = 2.2
                if e < 1 {
                    let c = a * e
                    let b = sqrt(max(a * a - c * c, 0.04))
                    var pts: [Vec3] = []
                    for i in 0...110 {
                        let t = Double(i) / 110 * 2 * Double.pi
                        pts.append(Vec3(a * cos(t), b * sin(t), 0))
                    }
                    root.addChildNode(NodeKit.polyline(pts, radius: 0.05,
                                                       hex: Math3D.violetHex))
                    for sign in [-1.0, 1.0] {
                        root.addChildNode(SB.mark(Vec3(sign * c, 0, 0), o,
                                                  hex: Math3D.amberHex))
                    }
                } else if e > 1.03 {
                    let c = a * e
                    let b = sqrt(max(c * c - a * a, 0.04))
                    for branch in [-1.0, 1.0] {
                        var pts: [Vec3] = []
                        for i in 0...80 {
                            let y = -3.1 + 6.2 * Double(i) / 80
                            let x = branch * a * sqrt(1 + (y / b) * (y / b))
                            if abs(x) <= 4.3 { pts.append(Vec3(x, y, 0)) }
                        }
                        root.addChildNode(NodeKit.polyline(pts, radius: 0.05,
                                                           hex: Math3D.roseHex))
                    }
                } else {
                    root.addChildNode(SB.curve(xFrom: -1.2, xTo: 4.2,
                                               hex: Math3D.mintHex) { sqrt(3.2 * ($0 + 1.2)) })
                    root.addChildNode(SB.curve(xFrom: -1.2, xTo: 4.2,
                                               hex: Math3D.mintHex) { -sqrt(3.2 * ($0 + 1.2)) })
                }
                let name = e < 0.98 ? "椭圆" : (e > 1.03 ? "双曲线" : "抛物线（临界）")
                root.addChildNode(SB.label("\(name) e=\(fmt(e))", Vec3(0, 3.25, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["离心率 e = \(fmt(p.a))：\(p.a < 1 ? "椭圆" : (p.a > 1 ? "双曲线" : "抛物线"))",
                 "统一定义：到焦点与到准线距离之比为 e"]
            })
        return d
    }
    private static func conicSpecsPart3() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["conic-focal"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                root.addChildNode(SB.curve(xFrom: 0, xTo: 4.2, hex: Math3D.mintHex) {
                    sqrt(4 * $0)
                })
                root.addChildNode(SB.curve(xFrom: 0, xTo: 4.2, hex: Math3D.mintHex) {
                    -sqrt(4 * $0)
                })
                let k = abs(p.a) < 0.18 ? 0.18 : SB.clamp(p.a, -2.5, 2.5)
                // 过焦点 (1,0)：联立 y=k(x-1), y²=4x
                let qa = k * k
                let qb = -2 * k * k - 4
                let qc = k * k
                let disc = qb * qb - 4 * qa * qc
                if disc > 0 {
                    var ends: [Vec3] = []
                    for sign in [-1.0, 1.0] {
                        let x = (-qb + sign * sqrt(disc)) / (2 * qa)
                        let point = Vec3(x, k * (x - 1), 0)
                        ends.append(point)
                        root.addChildNode(SB.mark(point, o,
                                                  name: sign < 0 ? "A" : "B",
                                                  hex: Math3D.roseHex))
                    }
                    root.addChildNode(NodeKit.tube(from: ends[0], to: ends[1],
                                                   radius: 0.04, hex: Math3D.amberHex))
                }
                root.addChildNode(SB.mark(Vec3(1, 0, 0), o, name: "焦点 F",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.line(Vec3(-1, -3.4, 0), Vec3(-1, 3.4, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("准线", Vec3(-1.65, 3.0, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                let k = abs(p.a) < 0.18 ? 0.18 : p.a
                return ["焦点弦斜率 k = \(fmt(p.a))，弦长 |AB| = x₁ + x₂ + p ≈ \(fmt(2 + 4 / (k * k) + 2))",
                        "焦半径 |AF| = x₁ + \\frac{p}{2}，焦点弦长公式省联立"]
            })
        return d
    }
    static let conicSpecs: [String: SceneSpec] = conicSpecsPart0().merging(conicSpecsPart1()) { a, _ in a }.merging(conicSpecsPart2()) { a, _ in a }.merging(conicSpecsPart3()) { a, _ in a }
}

// MARK: - 立体几何：几何体 10 + 三棱锥 12 型
// 隐藏棱虚线、可见棱实线、顶点字母齐全（SB.polyhedron）。

extension MathScenesB {
    private static func tetraScene(vertices: [Vec3], names: [String],
                                   o: SceneOptions, faceHex: UInt32,
                                   extras: (SCNNode) -> Void = { _ in }) -> SCNNode {
        let root = SB.polyhedron(
            vertices: vertices,
            faces: [[0, 1, 2], [0, 3, 1], [0, 2, 3], [1, 3, 2]],
            names: names, o, faceHex: faceHex)
        extras(root)
        return root
    }

    private static func solidSpecsPart0() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["solid-prism"] = SceneSpec(
            build: { p, o in
                let h = SB.clamp(p.a, 0.8, 3.4)
                let s = SB.clamp(p.b, 0.8, 3.2)
                let v = [Vec3(-s / 2, -h / 2, -s / 2), Vec3(s / 2, -h / 2, -s / 2),
                         Vec3(-s / 2, -h / 2, s / 2), Vec3(-s / 2, h / 2, -s / 2),
                         Vec3(s / 2, h / 2, -s / 2), Vec3(-s / 2, h / 2, s / 2)]
                let root = SB.polyhedron(
                    vertices: v,
                    faces: [[0, 1, 2], [3, 5, 4], [0, 3, 4, 1], [1, 4, 5, 2],
                            [2, 5, 3, 0]],
                    names: ["A", "B", "C", "A₁", "B₁", "C₁"], o)
                root.addChildNode(SB.value("h=\(fmt(p.a))", Vec3(s / 2 + 0.9, 0, 0), o))
                return root
            },
            readouts: { p in
                ["直三棱柱：高 h = \(fmt(p.a))，底边 \(fmt(p.b))",
                 "体积 V = S_{底}·h，侧棱垂直底面、侧面为矩形"]
            })
        d["solid-pyramid"] = SceneSpec(
            build: { p, o in
                let h = SB.clamp(p.a, 0.8, 3.4)
                let s = SB.clamp(p.b, 0.9, 3.4) / 2
                let v = [Vec3(-s, -h / 2, -s), Vec3(s, -h / 2, -s),
                         Vec3(s, -h / 2, s), Vec3(-s, -h / 2, s), Vec3(0, h / 2, 0)]
                let root = SB.polyhedron(
                    vertices: v,
                    faces: [[0, 1, 2, 3], [0, 4, 1], [1, 4, 2], [2, 4, 3], [3, 4, 0]],
                    names: ["A", "B", "C", "D", "P"], o, faceHex: Math3D.violetHex)
                root.addChildNode(SB.line(Vec3(0, h / 2, 0), Vec3(0, -h / 2, 0),
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.label("高", Vec3(0.5, 0, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(NodeKit.tube(from: Vec3(0, h / 2, 0),
                                                to: Vec3(0, -h / 2, s),
                                                radius: 0.028, hex: Math3D.mintHex))
                root.addChildNode(SB.label("斜高", Vec3(0.55, 0, s * 0.6), o,
                                           hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                ["正四棱锥：高 h = \(fmt(p.a))，底边 \(fmt(p.b))",
                 "体积 V = \\frac{1}{3}S_{底}h，斜高与高、边心距成直角三角形"]
            })
        d["solid-frustum"] = SceneSpec(
            build: { p, o in
                let h = SB.clamp(p.a, 0.8, 3.2)
                let s = 1.7
                let t = 0.95
                let v = [Vec3(-s, -h / 2, -s), Vec3(s, -h / 2, -s),
                         Vec3(s, -h / 2, s), Vec3(-s, -h / 2, s),
                         Vec3(-t, h / 2, -t), Vec3(t, h / 2, -t),
                         Vec3(t, h / 2, t), Vec3(-t, h / 2, t)]
                let root = SB.polyhedron(
                    vertices: v,
                    faces: [[0, 1, 2, 3], [4, 7, 6, 5], [0, 4, 5, 1], [1, 5, 6, 2],
                            [2, 6, 7, 3], [3, 7, 4, 0]],
                    names: ["A", "B", "C", "D", "A₁", "B₁", "C₁", "D₁"], o,
                    faceHex: Math3D.mintHex)
                root.addChildNode(SB.line(Vec3(0, h / 2 + 1.1, 0), Vec3(0, -h / 2, 0),
                                          hex: Math3D.slateHex))
                root.addChildNode(SB.label("补成棱锥", Vec3(0.9, h / 2 + 0.9, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                ["棱台高 h = \(fmt(p.a))，上下底面相似",
                 "体积 V = \\frac{1}{3}h(S上 + S下 + \\sqrt{S上S下})，还原成棱锥是常用法"]
            })
        d["solid-cylinder"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let r = SB.clamp(p.a, 0.6, 2.2)
                let h = SB.clamp(p.b, 0.8, 3.6)
                root.addChildNode(SB.glassCylinder(center: Vec3(0, 0, 0), radius: r,
                                                   height: h, hex: Math3D.cyanHex))
                root.addChildNode(SB.ring(center: Vec3(0, h / 2, 0), radius: r,
                                          hex: Math3D.cyanHex, plane: 1))
                root.addChildNode(SB.ring(center: Vec3(0, -h / 2, 0), radius: r,
                                          hex: Math3D.cyanHex, plane: 1))
                root.addChildNode(SB.line(Vec3(0, -h / 2 - 0.4, 0),
                                          Vec3(0, h / 2 + 0.4, 0), hex: Math3D.slateHex))
                root.addChildNode(SB.label("轴", Vec3(0.45, h / 2 + 0.35, 0), o,
                                           hex: Math3D.slateHex))
                root.addChildNode(NodeKit.tube(from: Vec3(0, h / 2, 0),
                                                to: Vec3(r, h / 2, 0),
                                                radius: 0.03, hex: Math3D.amberHex))
                root.addChildNode(SB.label("r", Vec3(r / 2, h / 2 + 0.4, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(NodeKit.face(
                    [Vec3(-r, -h / 2, 0), Vec3(r, -h / 2, 0), Vec3(r, h / 2, 0),
                     Vec3(-r, h / 2, 0)], hex: Math3D.amberHex, alpha: 0.18))
                root.addChildNode(SB.label("轴截面", Vec3(0, 0, 0.3), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["半径 r = \(fmt(p.a))，高 h = \(fmt(p.b))",
                 "体积 V = πr²h ≈ \(fmt(Double.pi * p.a * p.a * p.b))，侧面积 2πrh"]
            })
        return d
    }
    private static func solidSpecsPart1() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["solid-cone"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let r = SB.clamp(p.a, 0.6, 2.2)
                let h = SB.clamp(p.b, 0.8, 3.6)
                root.addChildNode(SB.glassCone(center: Vec3(0, 0, 0), radius: r,
                                               height: h, hex: Math3D.violetHex))
                root.addChildNode(SB.ring(center: Vec3(0, -h / 2, 0), radius: r,
                                          hex: Math3D.violetHex, plane: 1))
                root.addChildNode(SB.mark(Vec3(0, h / 2, 0), o, name: "顶点 P",
                                          hex: Math3D.whiteHex))
                root.addChildNode(NodeKit.tube(from: Vec3(0, h / 2, 0),
                                                to: Vec3(r, -h / 2, 0),
                                                radius: 0.032, hex: Math3D.amberHex))
                root.addChildNode(SB.label("母线 l", Vec3(r * 0.62, 0.1, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.line(Vec3(0, h / 2, 0), Vec3(0, -h / 2, 0),
                                          hex: Math3D.slateHex))
                root.addChildNode(NodeKit.face(
                    [Vec3(0, h / 2, 0), Vec3(-r, -h / 2, 0), Vec3(r, -h / 2, 0)],
                    hex: Math3D.amberHex, alpha: 0.18))
                return root
            },
            readouts: { p in
                let l = sqrt(p.a * p.a + p.b * p.b)
                return ["半径 r = \(fmt(p.a))，高 h = \(fmt(p.b))，母线 l ≈ \(fmt(l))",
                        "体积 V = \\frac{1}{3}πr²h，侧面积 πrl（用母线不用高）"]
            })
        d["solid-cone-frustum"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let bigR = SB.clamp(p.a, 0.9, 2.4)
                let smallR = SB.clamp(p.b, 0.4, bigR - 0.25)
                let h = SB.clamp(p.c, 0.8, 3.2)
                let node = SCNNode(geometry: SCNCone(topRadius: CGFloat(smallR),
                                                     bottomRadius: CGFloat(bigR),
                                                     height: CGFloat(h)))
                node.geometry?.materials = [Math3D.glassMaterial(Math3D.mintHex,
                                                                 alpha: 0.34)]
                root.addChildNode(node)
                root.addChildNode(SB.ring(center: Vec3(0, h / 2, 0), radius: smallR,
                                          hex: Math3D.mintHex, plane: 1))
                root.addChildNode(SB.ring(center: Vec3(0, -h / 2, 0), radius: bigR,
                                          hex: Math3D.mintHex, plane: 1))
                root.addChildNode(NodeKit.tube(from: Vec3(smallR, h / 2, 0),
                                                to: Vec3(bigR, -h / 2, 0),
                                                radius: 0.032, hex: Math3D.amberHex))
                root.addChildNode(SB.label("母线", Vec3(bigR * 0.75, 0.1, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.line(Vec3(0, -h / 2 - 0.4, 0),
                                          Vec3(0, h / 2 + 0.4, 0), hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                ["下底 R = \(fmt(p.a))，上底 r = \(fmt(p.b))，高 h = \(fmt(p.c))",
                 "圆台还原成圆锥，上下底半径比等于高之比"]
            })
        d["solid-sphere"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let radius = SB.clamp(p.a, 0.8, 2.6)
                let d = SB.clamp(p.b, 0, radius * 0.95)
                root.addChildNode(SB.glassSphere(center: Vec3(0, 0, 0),
                                                 radius: radius, hex: Math3D.cyanHex,
                                                 alpha: 0.16))
                let sectionR = sqrt(max(radius * radius - d * d, 0.01))
                root.addChildNode(SB.ring(center: Vec3(0, d, 0), radius: sectionR,
                                          hex: Math3D.roseHex, plane: 1,
                                          tubeRadius: 0.04))
                root.addChildNode(NodeKit.face(
                    (0...40).map { i in
                        let t = Double(i) / 40 * 2 * Double.pi
                        return Vec3(sectionR * cos(t), d, sectionR * sin(t))
                    }, hex: Math3D.roseHex, alpha: 0.22))
                root.addChildNode(SB.mark(Vec3(0, 0, 0), o, name: "球心 O",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.line(Vec3(0, 0, 0), Vec3(0, d, 0),
                                          hex: Math3D.mintHex))
                root.addChildNode(SB.label("d", Vec3(0.45, d / 2, 0), o,
                                           hex: Math3D.mintHex))
                root.addChildNode(NodeKit.tube(from: Vec3(0, 0, 0),
                                                to: Vec3(sectionR, d, 0),
                                                radius: 0.03, hex: Math3D.amberHex))
                root.addChildNode(SB.label("R", Vec3(sectionR / 2, d / 2 + 0.35, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                let sectionR = sqrt(max(p.a * p.a - p.b * p.b, 0))
                return ["球半径 R = \(fmt(p.a))，截面距 d = \(fmt(p.b))",
                        "截面圆半径 r = \\sqrt{R²−d²} ≈ \(fmt(sectionR))",
                        "表面积 4πR²，体积 \\frac{4}{3}πR³"]
            })
        d["solid-composite"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let s = SB.clamp(p.a, 0.9, 2.6)
                // 下圆柱 + 上半球组合体
                root.addChildNode(SB.glassCylinder(center: Vec3(0, -0.8, 0),
                                                   radius: s * 0.75, height: 1.9,
                                                   hex: Math3D.cyanHex))
                let dome = SCNNode(geometry: SCNSphere(radius: CGFloat(s * 0.75)))
                dome.geometry?.materials = [Math3D.glassMaterial(Math3D.roseHex,
                                                                 alpha: 0.34)]
                dome.position = Vec3(0, 0.15, 0).scn
                dome.scale = SCNVector3(1, 0.72, 1)
                root.addChildNode(dome)
                root.addChildNode(SB.ring(center: Vec3(0, 0.15, 0), radius: s * 0.75,
                                          hex: Math3D.amberHex, plane: 1,
                                          tubeRadius: 0.04))
                root.addChildNode(SB.label("拼接面", Vec3(s * 0.75 + 0.7, 0.15, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.label("半球", Vec3(0, 0.15 + s * 0.62, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.label("圆柱", Vec3(0, -1.1, 0), o,
                                           hex: Math3D.cyanHex))
                return root
            },
            readouts: { p in
                ["特征边长 a = \(fmt(p.a))，组合体 = 圆柱 + 半球",
                 "组合体表面积注意拼接面不算，体积直接相加"]
            })
        return d
    }
    private static func solidSpecsPart2() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["solid-section"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let t = SB.clamp(p.a, 0, 1)
                let s = 1.6
                let v = [Vec3(-s, -s, -s), Vec3(s, -s, -s), Vec3(s, -s, s),
                         Vec3(-s, -s, s), Vec3(-s, s, -s), Vec3(s, s, -s),
                         Vec3(s, s, s), Vec3(-s, s, s)]
                root.addChildNode(SB.polyhedron(
                    vertices: v,
                    faces: [[0, 1, 2, 3], [4, 7, 6, 5], [0, 4, 5, 1], [1, 5, 6, 2],
                            [2, 6, 7, 3], [3, 7, 4, 0]],
                    names: ["A", "B", "C", "D", "A₁", "B₁", "C₁", "D₁"], o,
                    faceHex: Math3D.indigoHex))
                // 截平面随 t 上升倾斜，截面多边形高亮
                let y = -s + 2 * s * t
                let section = [Vec3(-s, y - 0.5, -s), Vec3(s, y + 0.5, -s),
                               Vec3(s, y + 0.5, s), Vec3(-s, y - 0.5, s)]
                root.addChildNode(NodeKit.face(section, hex: Math3D.roseHex,
                                               alpha: 0.42))
                for i in 0..<4 {
                    root.addChildNode(NodeKit.tube(
                        from: section[i], to: section[(i + 1) % 4],
                        radius: 0.045, hex: Math3D.roseHex))
                }
                root.addChildNode(SB.label("截面", Vec3(0, y + 0.85, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.value("t=\(fmt(t))", Vec3(2.9, 2.6, 0), o))
                return root
            },
            readouts: { p in
                ["切割位置比例 t = \(fmt(SB.clamp(p.a, 0, 1)))",
                 "截面形状由截平面与各面的交线围成，平行面交线平行"]
            })
        d["solid-unfold"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let r = 1.25
                let h = 2.9
                root.addChildNode(SB.glassCylinder(center: Vec3(-2.1, 0, 0),
                                                   radius: r, height: h,
                                                   hex: Math3D.cyanHex, alpha: 0.28))
                let theta = SB.clamp(p.a, 0, 360) * Double.pi / 180
                let start = Vec3(-2.1 + r, -h / 2 + 0.35, 0)
                let end = Vec3(-2.1 + r * cos(theta), h / 2 - 0.35, r * sin(theta))
                root.addChildNode(SB.mark(start, o, name: "A", hex: Math3D.roseHex))
                root.addChildNode(SB.mark(end, o, name: "B", hex: Math3D.amberHex))
                // 右侧展开图矩形 + 直线最短路径
                let rect = [Vec3(0.7, -h / 2, 0), Vec3(3.9, -h / 2, 0),
                            Vec3(3.9, h / 2, 0), Vec3(0.7, h / 2, 0)]
                root.addChildNode(NodeKit.face(rect, hex: Math3D.indigoHex, alpha: 0.22))
                for i in 0..<4 {
                    root.addChildNode(NodeKit.tube(from: rect[i],
                                                   to: rect[(i + 1) % 4],
                                                   radius: 0.03, hex: Math3D.cyanHex))
                }
                let frac = SB.clamp(p.a, 0, 360) / 360
                let a2 = Vec3(0.85, -h / 2 + 0.35, 0.05)
                let b2 = Vec3(0.85 + 2.9 * frac, h / 2 - 0.35, 0.05)
                root.addChildNode(NodeKit.tube(from: a2, to: b2, radius: 0.045,
                                               hex: Math3D.roseHex))
                root.addChildNode(SB.mark(a2, o, name: "A′", hex: Math3D.roseHex))
                root.addChildNode(SB.mark(b2, o, name: "B′", hex: Math3D.amberHex))
                root.addChildNode(SB.label("展开后拉直", Vec3(2.3, h / 2 + 0.55, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["两点绕轴夹角 " + AngleFormat.degreeReadout(name: "θ", degrees: p.a),
                 "表面最短路径：展开成平面后两点连线段"]
            })

        // MARK: 三棱锥 12 型
        d["tet-regular"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.8, 3) * 0.72
                let v = [Vec3(1, 1, 1), Vec3(1, -1, -1), Vec3(-1, 1, -1),
                         Vec3(-1, -1, 1)].map { $0 * s }
                let root = tetraScene(vertices: v, names: ["A", "B", "C", "D"], o: o,
                                      faceHex: Math3D.roseHex)
                root.addChildNode(SB.glassSphere(center: Vec3(0, 0, 0),
                                                 radius: s * sqrt(3),
                                                 hex: Math3D.cyanHex, alpha: 0.1))
                root.addChildNode(SB.mark(Vec3(0, 0, 0), o, name: "球心 O",
                                          hex: Math3D.amberHex, radius: 0.08))
                return root
            },
            readouts: { p in
                ["正四面体棱长 a = \(fmt(p.a))，六条棱全相等",
                 "高 = \\frac{√6}{3}a，外接球 R = \\frac{√6}{4}a，内切球 r = \\frac{√6}{12}a"]
            })
        d["tet-regular-pyramid"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.8, 3) * 0.8
                let base = (0..<3).map { i -> Vec3 in
                    let t = Double(i) * 2 * Double.pi / 3 + Double.pi / 2
                    return Vec3(s * cos(t), -0.85, s * sin(t))
                }
                let v = base + [Vec3(0, 1.55, 0)]
                let root = tetraScene(vertices: v, names: ["A", "B", "C", "P"], o: o,
                                      faceHex: Math3D.violetHex)
                root.addChildNode(SB.line(Vec3(0, 1.55, 0), Vec3(0, -0.85, 0),
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.mark(Vec3(0, -0.85, 0), o, name: "底面中心",
                                          hex: Math3D.amberHex, radius: 0.08))
                root.addChildNode(SB.label("顶点投影在底面中心", Vec3(0, 2.35, 0), o,
                                           hex: Math3D.violetHex))
                return root
            },
            readouts: { p in
                ["正三棱锥特征边长 a = \(fmt(p.a))",
                 "底面正三角形，侧棱相等，顶点投影为底面中心"]
            })
        return d
    }
    private static func solidSpecsPart3() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["tet-corner"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.8, 3) * 0.78
                let origin = Vec3(-s * 0.7, -s * 0.7, -s * 0.7)
                let v = [origin, origin + Vec3(s * 1.5, 0, 0),
                         origin + Vec3(0, 0, s * 1.25), origin + Vec3(0, s * 1.4, 0)]
                let root = tetraScene(vertices: v, names: ["P", "A", "B", "C"], o: o,
                                      faceHex: Math3D.roseHex)
                let far = origin + Vec3(s * 1.5, s * 1.4, s * 1.25)
                for corner in [origin + Vec3(s * 1.5, s * 1.4, 0),
                               origin + Vec3(s * 1.5, 0, s * 1.25),
                               origin + Vec3(0, s * 1.4, s * 1.25)] {
                    root.addChildNode(SB.line(corner, far, hex: Math3D.slateHex,
                                              radius: 0.02))
                }
                root.addChildNode(SB.label("补成长方体", far + Vec3(0.3, 0.4, 0), o,
                                           hex: Math3D.slateHex))
                root.addChildNode(SB.label("PA⊥PB⊥PC", Vec3(0, -2.35, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["墙角模型特征边长 a = \(fmt(p.a))，三侧棱两两垂直",
                 "补成长方体，体对角线即外接球直径 2R"]
            })
        d["tet-opposite-equal"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.8, 3) * 0.62
                let v = [Vec3(-1.4, -1, -0.8), Vec3(1.4, 1, -0.8),
                         Vec3(1.4, -1, 0.8), Vec3(-1.4, 1, 0.8)].map { $0 * s }
                let root = tetraScene(vertices: v, names: ["A", "B", "C", "D"], o: o,
                                      faceHex: Math3D.mintHex)
                // 长方体虚线框
                var corners: [Vec3] = []
                for sx in [-1.4, 1.4] {
                    for sy in [-1.0, 1.0] {
                        for sz in [-0.8, 0.8] { corners.append(Vec3(sx, sy, sz) * s) }
                    }
                }
                for i in 0..<8 {
                    for j in (i + 1)..<8 {
                        let diff = corners[i] - corners[j]
                        let axes = [abs(diff.x) > 0.01, abs(diff.y) > 0.01,
                                    abs(diff.z) > 0.01].filter { $0 }.count
                        if axes == 1 {
                            root.addChildNode(SB.line(corners[i], corners[j],
                                                      hex: Math3D.slateHex,
                                                      radius: 0.016))
                        }
                    }
                }
                root.addChildNode(SB.label("对棱是长方体面对角线", Vec3(0, 2.2, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                ["对棱相等型特征边长 a = \(fmt(p.a))",
                 "补成长方体，三组对棱为面对角线，外接球同长方体"]
            })
        d["tet-opposite-perp"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.8, 3) * 0.66
                let v = [Vec3(-1.3, -0.8, -0.8), Vec3(1.3, -0.8, -0.8),
                         Vec3(0, 1.1, -0.8), Vec3(0, -0.35, 1.3)].map { $0 * s }
                let root = tetraScene(vertices: v, names: ["A", "B", "C", "D"], o: o,
                                      faceHex: Math3D.amberHex)
                root.addChildNode(SB.label("三组对棱分别垂直", Vec3(0, 2.15, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.mark(Vec3(0, -0.2, 0), o, name: "垂心",
                                          hex: Math3D.roseHex, radius: 0.08))
                return root
            },
            readouts: { p in
                ["三组对棱分别垂直，特征边长 a = \(fmt(p.a))",
                 "四面体为垂心四面体，高线交于一点"]
            })
        d["tet-side-perp-base"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.8, 3) * 0.75
                let v = [Vec3(-1.3, -1, -0.7), Vec3(1.5, -1, -0.5),
                         Vec3(0.2, -1, 1.3), Vec3(-1.3, 1.5, -0.7)].map { $0 * s }
                let root = tetraScene(vertices: v, names: ["A", "B", "C", "P"], o: o,
                                      faceHex: Math3D.cyanHex)
                root.addChildNode(SB.label("PA⊥底面", Vec3(-1.9, 0.6, 0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(SB.mark(Vec3(-1.3 * s, -1 * s, -0.7 * s), o,
                                          name: "垂足", hex: Math3D.amberHex,
                                          radius: 0.08))
                return root
            },
            readouts: { p in
                ["侧棱垂直底面型，特征边长 a = \(fmt(p.a))",
                 "PA 为高，体积 = \\frac{1}{3}S_{底}·PA，可补直三棱柱求外接球"]
            })
        return d
    }
    private static func solidSpecsPart4() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["tet-right-base"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.8, 3) * 0.75
                let v = [Vec3(-1.4, -1, -0.8), Vec3(1.5, -1, -0.8),
                         Vec3(-1.4, -1, 1.2), Vec3(-1.4, 1.5, -0.8)].map { $0 * s }
                let root = tetraScene(vertices: v, names: ["A", "B", "C", "P"], o: o,
                                      faceHex: Math3D.roseHex)
                root.addChildNode(SB.label("鳄鱼模型：底面直角+侧棱垂底",
                                           Vec3(0, 2.25, 0), o, hex: Math3D.roseHex))
                root.addChildNode(SB.mark(Vec3(0.05 * s, 0.25 * s, 0.2 * s), o,
                                          name: "球心", hex: Math3D.amberHex,
                                          radius: 0.09))
                return root
            },
            readouts: { p in
                ["鳄鱼模型特征边长 a = \(fmt(p.a))",
                 "补成长方体，外接球半径为体对角线之半"]
            })
        d["tet-isosceles"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.8, 3) * 0.78
                let v = [Vec3(-1.5, -1, -0.6), Vec3(1.5, -1, -0.6),
                         Vec3(0, -1, 1.4), Vec3(0, 1.6, 0.1)].map { $0 * s }
                let root = tetraScene(vertices: v, names: ["A", "B", "C", "P"], o: o,
                                      faceHex: Math3D.violetHex)
                root.addChildNode(SB.line(Vec3(0, 1.6 * s, 0.1 * s),
                                          Vec3(0, -1 * s, 0.1 * s),
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.label("等腰三棱锥", Vec3(0, 2.3, 0), o,
                                           hex: Math3D.violetHex))
                return root
            },
            readouts: { p in
                ["等腰三棱锥特征边长 a = \(fmt(p.a))",
                 "侧面为等腰三角形，对称面是解题入口"]
            })
        d["tet-faces-perp"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.8, 3) * 0.72
                let origin = Vec3(-s, -s, -s)
                let v = [origin, origin + Vec3(2.6 * s, 0, 0),
                         origin + Vec3(0, 0, 2.3 * s), origin + Vec3(0, 2.5 * s, 0)]
                let root = tetraScene(vertices: v, names: ["P", "A", "B", "C"], o: o,
                                      faceHex: Math3D.mintHex)
                root.addChildNode(NodeKit.face([v[0], v[1], v[3]],
                                               hex: Math3D.roseHex, alpha: 0.4))
                root.addChildNode(NodeKit.face([v[0], v[2], v[3]],
                                               hex: Math3D.amberHex, alpha: 0.4))
                root.addChildNode(NodeKit.face([v[0], v[1], v[2]],
                                               hex: Math3D.cyanHex, alpha: 0.4))
                root.addChildNode(SB.label("三侧面两两垂直", Vec3(0, 2.35, 0), o,
                                           hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                ["侧面两两垂直型，特征边长 a = \(fmt(p.a))",
                 "等价于墙角模型，三条侧棱两两垂直"]
            })
        d["tet-equal-side"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.8, 3) * 0.8
                let base = [Vec3(-1.5, -1, -0.7), Vec3(1.4, -1, -0.9),
                            Vec3(0.3, -1, 1.4)].map { $0 * s }
                let v = base + [Vec3(0, 1.6 * s, -0.05 * s)]
                let root = tetraScene(vertices: v, names: ["A", "B", "C", "P"], o: o,
                                      faceHex: Math3D.cyanHex)
                root.addChildNode(SB.ring(center: Vec3(0, -1 * s, -0.05 * s),
                                          radius: 1.35 * s, hex: Math3D.amberHex,
                                          plane: 1, tubeRadius: 0.022))
                root.addChildNode(SB.label("PA=PB=PC·投影为外心", Vec3(0, 2.35, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.line(Vec3(0, 1.6 * s, -0.05 * s),
                                          Vec3(0, -1 * s, -0.05 * s),
                                          hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["侧棱相等型，特征边长 a = \(fmt(p.a))",
                 "顶点投影是底面外心，球心在高线上定位"]
            })
        return d
    }
    private static func solidSpecsPart5() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["tet-midline"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.8, 3) * 0.7
                let v = [Vec3(-1.5, -1, -0.7), Vec3(1.5, -1, -0.4),
                         Vec3(0.4, -1, 1.4), Vec3(-0.5, 1.6, 0.2)].map { $0 * s }
                let root = tetraScene(vertices: v, names: ["A", "B", "C", "P"], o: o,
                                      faceHex: Math3D.amberHex)
                let midAB = (v[0] + v[1]) * 0.5
                let midPC = (v[3] + v[2]) * 0.5
                root.addChildNode(NodeKit.tube(from: midAB, to: midPC, radius: 0.05,
                                               hex: Math3D.roseHex))
                root.addChildNode(SB.mark(midAB, o, name: "M", hex: Math3D.roseHex))
                root.addChildNode(SB.mark(midPC, o, name: "N", hex: Math3D.roseHex))
                root.addChildNode(SB.label("对棱中点连线", Vec3(0, 2.35, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["对棱中点连线型，特征边长 a = \(fmt(p.a))",
                 "三条对棱中点连线交于一点且互相平分"]
            })
        d["tet-prism-cut"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.8, 3) * 0.72
                let base = [Vec3(-1.4, -1.2, -0.8), Vec3(1.5, -1.2, -0.8),
                            Vec3(-1.4, -1.2, 1.1)].map { $0 * s }
                let top = base.map { $0 + Vec3(0, 2.5 * s, 0) }
                let root = SCNNode()
                root.addChildNode(SB.polyhedron(
                    vertices: base + top,
                    faces: [[0, 1, 2], [3, 5, 4], [0, 3, 4, 1], [1, 4, 5, 2],
                            [2, 5, 3, 0]],
                    names: ["A", "B", "C", "A₁", "B₁", "C₁"], o,
                    faceHex: Math3D.slateHex))
                let tet = [base[0], base[1], base[2], top[0]]
                root.addChildNode(tetraScene(vertices: tet,
                                             names: ["A", "B", "C", "A₁"], o: o,
                                             faceHex: Math3D.roseHex))
                root.addChildNode(SB.label("直三棱柱截得", Vec3(0, 2.5, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["直三棱柱截得型，特征边长 a = \(fmt(p.a))",
                 "外接球与直三棱柱相同，球心在上下底面外心连线中点"]
            })
        return d
    }
    static let solidSpecs: [String: SceneSpec] = solidSpecsPart0().merging(solidSpecsPart1()) { a, _ in a }.merging(solidSpecsPart2()) { a, _ in a }.merging(solidSpecsPart3()) { a, _ in a }.merging(solidSpecsPart4()) { a, _ in a }.merging(solidSpecsPart5()) { a, _ in a }
}

// MARK: - 外接球 8 型 + 内切球 6 型 + 建系 9 + 线面关系 6
// 无参数专题以 a 为缩放/进度滑杆（集成接线时给滑杆即可联动）。

extension MathScenesB {
    private static func cuboidScene(size: Vec3, o: SceneOptions,
                                    names: [String] = ["A", "B", "C", "D",
                                                       "A₁", "B₁", "C₁", "D₁"],
                                    faceHex: UInt32 = Math3D.indigoHex) -> SCNNode {
        let x = size.x / 2
        let y = size.y / 2
        let z = size.z / 2
        let v = [Vec3(-x, -y, -z), Vec3(x, -y, -z), Vec3(x, -y, z), Vec3(-x, -y, z),
                 Vec3(-x, y, -z), Vec3(x, y, -z), Vec3(x, y, z), Vec3(-x, y, z)]
        return SB.polyhedron(
            vertices: v,
            faces: [[0, 1, 2, 3], [4, 7, 6, 5], [0, 4, 5, 1], [1, 5, 6, 2],
                    [2, 6, 7, 3], [3, 7, 4, 0]],
            names: names, o, faceHex: faceHex)
    }

    private static func sphereCoordSpecsPart0() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["circ-cuboid"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.6, 1.4)
                let size = Vec3(3.2 * s, 2.4 * s, 2.6 * s)
                let root = cuboidScene(size: size, o: o)
                let radius = sqrt(size.x * size.x + size.y * size.y
                                  + size.z * size.z) / 2
                root.addChildNode(SB.glassSphere(center: Vec3(0, 0, 0),
                                                 radius: radius, hex: Math3D.cyanHex,
                                                 alpha: 0.13))
                root.addChildNode(NodeKit.tube(
                    from: Vec3(-size.x / 2, -size.y / 2, -size.z / 2),
                    to: Vec3(size.x / 2, size.y / 2, size.z / 2),
                    radius: 0.032, hex: Math3D.roseHex))
                root.addChildNode(SB.mark(Vec3(0, 0, 0), o, name: "球心 O",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("体对角线 = 2R", Vec3(0, -radius - 0.55, 0),
                                           o, hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                let s = SB.clamp(p.a, 0.6, 1.4)
                let diag = sqrt(pow(3.2 * s, 2) + pow(2.4 * s, 2) + pow(2.6 * s, 2))
                return ["长方体型：体对角线 ≈ \(fmt(diag))，外接球 R ≈ \(fmt(diag / 2))",
                        "球心是长方体中心，到八个顶点等距"]
            })
        d["circ-prism"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.6, 1.35)
                let base = [Vec3(-1.5, -1.25, -0.8), Vec3(1.5, -1.25, -0.8),
                            Vec3(0, -1.25, 1.35)].map { $0 * s }
                let top = base.map { $0 + Vec3(0, 2.5 * s, 0) }
                let root = SB.polyhedron(
                    vertices: base + top,
                    faces: [[0, 1, 2], [3, 5, 4], [0, 3, 4, 1], [1, 4, 5, 2],
                            [2, 5, 3, 0]],
                    names: ["A", "B", "C", "A₁", "B₁", "C₁"], o)
                let center = Vec3(0, 0, -0.08 * s)
                root.addChildNode(SB.glassSphere(center: center, radius: 1.95 * s,
                                                 hex: Math3D.cyanHex, alpha: 0.12))
                root.addChildNode(SB.mark(center, o, name: "球心 O",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(0, -1.25 * s, -0.08 * s),
                                          Vec3(0, 1.25 * s, -0.08 * s),
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.label("球心在外心连线中点", Vec3(0, 2.6, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { _ in
                ["直三棱柱型：R² = r底² + (\\frac{h}{2})²",
                 "球心在上下底面外心连线的中点"]
            })
        d["circ-regular-pyramid"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.6, 1.35)
                let base = [Vec3(-1.5, -1.3, -1.5), Vec3(1.5, -1.3, -1.5),
                            Vec3(1.5, -1.3, 1.5), Vec3(-1.5, -1.3, 1.5)].map { $0 * s }
                let apex = Vec3(0, 1.7 * s, 0)
                let root = SB.polyhedron(
                    vertices: base + [apex],
                    faces: [[0, 1, 2, 3], [0, 4, 1], [1, 4, 2], [2, 4, 3], [3, 4, 0]],
                    names: ["A", "B", "C", "D", "P"], o, faceHex: Math3D.violetHex)
                let center = Vec3(0, -0.15 * s, 0)
                root.addChildNode(SB.glassSphere(center: center, radius: 1.85 * s,
                                                 hex: Math3D.cyanHex, alpha: 0.12))
                root.addChildNode(SB.line(apex, Vec3(0, -1.3 * s, 0),
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.mark(center, o, name: "球心 O",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("球心在高线上滑动定位", Vec3(0, 2.75, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { _ in
                ["正棱锥型：设球心在高线上，列 R² = r底² + (h − R)²",
                 "球心定位法：到顶点与底面顶点等距列方程"]
            })
        d["circ-corner"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.6, 1.35)
                let origin = Vec3(-1.2, -1.1, -1.0) * s
                let v = [origin, origin + Vec3(2.6, 0, 0) * s,
                         origin + Vec3(0, 0, 2.2) * s, origin + Vec3(0, 2.4, 0) * s]
                let root = tetraScene(vertices: v, names: ["P", "A", "B", "C"], o: o,
                                      faceHex: Math3D.roseHex)
                let center = origin + Vec3(1.3, 1.2, 1.1) * s
                let radius = sqrt(1.3 * 1.3 + 1.2 * 1.2 + 1.1 * 1.1) * s
                root.addChildNode(SB.glassSphere(center: center, radius: radius,
                                                 hex: Math3D.cyanHex, alpha: 0.12))
                root.addChildNode(SB.mark(center, o, name: "球心 O",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("墙角补形求外接球", Vec3(0, 2.6, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { _ in
                ["墙角型：2R = \\sqrt{a² + b² + c²}（补形体对角线）",
                 "三侧棱两两垂直是补形信号"]
            })
        return d
    }
    private static func sphereCoordSpecsPart1() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["circ-opposite-equal"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.6, 1.35)
                let v = [Vec3(-1.4, -1, -0.8), Vec3(1.4, 1, -0.8),
                         Vec3(1.4, -1, 0.8), Vec3(-1.4, 1, 0.8)].map { $0 * s }
                let root = tetraScene(vertices: v, names: ["A", "B", "C", "D"], o: o,
                                      faceHex: Math3D.mintHex)
                let radius = sqrt(1.4 * 1.4 + 1 + 0.64) * s
                root.addChildNode(SB.glassSphere(center: Vec3(0, 0, 0),
                                                 radius: radius, hex: Math3D.cyanHex,
                                                 alpha: 0.12))
                root.addChildNode(SB.mark(Vec3(0, 0, 0), o, name: "球心 O",
                                          hex: Math3D.roseHex))
                return root
            },
            readouts: { _ in
                ["对棱相等型：补长方体，外接球同长方体",
                 "由对棱长反解长方体长宽高"]
            })
        d["circ-center-locate"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.6, 1.35)
                let base = [Vec3(-1.6, -1.3, -0.7), Vec3(1.6, -1.3, -0.7),
                            Vec3(0.2, -1.3, 1.4)].map { $0 * s }
                let apex = Vec3(0.1, 1.7, 0) * s
                let root = tetraScene(vertices: base + [apex],
                                      names: ["A", "B", "C", "P"], o: o,
                                      faceHex: Math3D.cyanHex)
                root.addChildNode(SB.ring(center: Vec3(0, -1.3 * s, 0.05 * s),
                                          radius: 1.45 * s, hex: Math3D.amberHex,
                                          plane: 1, tubeRadius: 0.02))
                root.addChildNode(SB.line(Vec3(0, -1.3 * s, 0.05 * s),
                                          Vec3(0, 1.9 * s, 0.05 * s),
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.mark(Vec3(0, 0.1 * s, 0.05 * s), o,
                                          name: "球心 O", hex: Math3D.roseHex))
                root.addChildNode(SB.label("外心垂线找球心", Vec3(0, 2.7, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { _ in
                ["球心定位法：球心在底面外心的垂线上",
                 "设球心位置参数，到各顶点等距列方程"]
            })
        d["circ-section"] = SceneSpec(
            build: { p, o in
                let radius = 2.3 * SB.clamp(p.a, 0.6, 1.3)
                let d = radius * 0.45
                let root = SCNNode()
                root.addChildNode(SB.glassSphere(center: Vec3(0, 0, 0),
                                                 radius: radius, hex: Math3D.cyanHex,
                                                 alpha: 0.14))
                let sectionR = sqrt(radius * radius - d * d)
                root.addChildNode(SB.ring(center: Vec3(0, d, 0), radius: sectionR,
                                          hex: Math3D.roseHex, plane: 1,
                                          tubeRadius: 0.04))
                root.addChildNode(SB.mark(Vec3(0, 0, 0), o, name: "O",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.mark(Vec3(0, d, 0), o, name: "O′",
                                          hex: Math3D.roseHex, radius: 0.08))
                root.addChildNode(NodeKit.tube(from: Vec3(0, 0, 0),
                                                to: Vec3(sectionR, d, 0),
                                                radius: 0.032, hex: Math3D.amberHex))
                root.addChildNode(SB.label("r² + d² = R²", Vec3(0, -radius - 0.55, 0),
                                           o, hex: Math3D.amberHex))
                return root
            },
            readouts: { _ in
                ["球的截面型：截面圆半径 r、球心距 d、球半径 R 勾股关系",
                 "已知截面圆与距离反求 R"]
            })
        d["circ-cone-cylinder"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.6, 1.3)
                let root = SCNNode()
                root.addChildNode(SB.glassCone(center: Vec3(-2.0, 0, 0),
                                               radius: 1.25 * s, height: 2.9 * s,
                                               hex: Math3D.violetHex, alpha: 0.3))
                root.addChildNode(SB.glassSphere(center: Vec3(-2.0, -0.25 * s, 0),
                                                 radius: 1.55 * s, hex: Math3D.cyanHex,
                                                 alpha: 0.12))
                root.addChildNode(SB.label("圆锥外接球", Vec3(-2.0, 2.25, 0), o,
                                           hex: Math3D.violetHex))
                root.addChildNode(SB.glassCylinder(center: Vec3(2.0, 0, 0),
                                                   radius: 1.15 * s, height: 2.6 * s,
                                                   hex: Math3D.mintHex, alpha: 0.3))
                root.addChildNode(SB.glassSphere(center: Vec3(2.0, 0, 0),
                                                 radius: 1.72 * s, hex: Math3D.cyanHex,
                                                 alpha: 0.12))
                root.addChildNode(SB.label("圆柱外接球", Vec3(2.0, 2.25, 0), o,
                                           hex: Math3D.mintHex))
                return root
            },
            readouts: { _ in
                ["圆锥、圆柱型：球心在轴线上，轴截面里定位",
                 "圆柱 R² = r² + (\\frac{h}{2})²"]
            })
        return d
    }
    private static func sphereCoordSpecsPart2() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["insc-volume"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.6, 1.35)
                let v = [Vec3(-1.5, -1.2, -0.9), Vec3(1.5, -1.2, -0.9),
                         Vec3(0.2, -1.2, 1.4), Vec3(0, 1.7, 0.1)].map { $0 * s }
                let root = tetraScene(vertices: v, names: ["A", "B", "C", "P"], o: o,
                                      faceHex: Math3D.mintHex)
                let center = Vec3(0.05, -0.45, 0.1) * s
                root.addChildNode(SB.glassSphere(center: center, radius: 0.75 * s,
                                                 hex: Math3D.amberHex, alpha: 0.42))
                for vertex in v {
                    root.addChildNode(SB.line(center, vertex, hex: Math3D.roseHex,
                                              radius: 0.02))
                }
                root.addChildNode(SB.mark(center, o, name: "球心 O",
                                          hex: Math3D.roseHex, radius: 0.08))
                root.addChildNode(SB.label("连球心分割体积", Vec3(0, 2.6, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { _ in
                ["等体积法：V = \\frac{1}{3}r·S_{表}，r = \\frac{3V}{S_{表}}",
                 "球心到各面距离都等于 r"]
            })
        d["insc-regular-tetra"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.6, 1.35) * 0.85
                let v = [Vec3(1, 1, 1), Vec3(1, -1, -1), Vec3(-1, 1, -1),
                         Vec3(-1, -1, 1)].map { $0 * s }
                let root = tetraScene(vertices: v, names: ["A", "B", "C", "D"], o: o,
                                      faceHex: Math3D.mintHex)
                root.addChildNode(SB.glassSphere(center: Vec3(0, 0, 0),
                                                 radius: s * sqrt(3) / 3,
                                                 hex: Math3D.amberHex, alpha: 0.45))
                root.addChildNode(SB.glassSphere(center: Vec3(0, 0, 0),
                                                 radius: s * sqrt(3),
                                                 hex: Math3D.cyanHex, alpha: 0.08))
                root.addChildNode(SB.label("R = 3r", Vec3(0, 2.5, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { _ in
                ["正四面体内切球 r = \\frac{√6}{12}a，外接球 R = 3r",
                 "球心即重心，到面与到顶点距离比 1:3"]
            })
        d["insc-regular-pyramid"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.6, 1.35)
                let base = [Vec3(-1.5, -1.35, -1.5), Vec3(1.5, -1.35, -1.5),
                            Vec3(1.5, -1.35, 1.5), Vec3(-1.5, -1.35, 1.5)].map { $0 * s }
                let apex = Vec3(0, 1.65 * s, 0)
                let root = SB.polyhedron(
                    vertices: base + [apex],
                    faces: [[0, 1, 2, 3], [0, 4, 1], [1, 4, 2], [2, 4, 3], [3, 4, 0]],
                    names: ["A", "B", "C", "D", "P"], o, faceHex: Math3D.mintHex)
                let center = Vec3(0, -0.55 * s, 0)
                root.addChildNode(SB.glassSphere(center: center, radius: 0.8 * s,
                                                 hex: Math3D.amberHex, alpha: 0.42))
                root.addChildNode(SB.line(center, Vec3(0, -1.35 * s, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("切点", Vec3(0.7, -1.25 * s, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { _ in
                ["正棱锥内切球：轴截面三角形内切圆半径即 r",
                 "或用等体积法 r = \\frac{3V}{S_{表}}"]
            })
        d["insc-cone"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.6, 1.35)
                let root = SCNNode()
                root.addChildNode(SB.glassCone(center: Vec3(0, 0.15 * s, 0),
                                               radius: 1.55 * s, height: 3.1 * s,
                                               hex: Math3D.violetHex, alpha: 0.26))
                root.addChildNode(SB.glassSphere(center: Vec3(0, -0.55 * s, 0),
                                                 radius: 0.85 * s, hex: Math3D.amberHex,
                                                 alpha: 0.45))
                root.addChildNode(NodeKit.face(
                    [Vec3(0, 1.7 * s, 0), Vec3(-1.55 * s, -1.4 * s, 0),
                     Vec3(1.55 * s, -1.4 * s, 0)], hex: Math3D.amberHex, alpha: 0.16))
                root.addChildNode(SB.label("轴截面内切圆", Vec3(0, 2.55, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { _ in
                ["圆锥内切球：轴截面等腰三角形内切圆半径",
                 "r = \\frac{r底·h}{l + r底}（等面积法）"]
            })
        return d
    }
    private static func sphereCoordSpecsPart3() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["insc-cylinder"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.6, 1.35)
                let root = SCNNode()
                root.addChildNode(SB.glassCylinder(center: Vec3(0, 0, 0),
                                                   radius: 1.35 * s, height: 2.7 * s,
                                                   hex: Math3D.mintHex, alpha: 0.26))
                root.addChildNode(SB.glassSphere(center: Vec3(0, 0, 0),
                                                 radius: 1.35 * s, hex: Math3D.amberHex,
                                                 alpha: 0.4))
                root.addChildNode(SB.label("h = 2r 时才有内切球", Vec3(0, 2.45, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { _ in
                ["圆柱内切球条件：高等于底面直径 h = 2r",
                 "此时内切球半径即底面半径"]
            })
        d["insc-cuboid"] = SceneSpec(
            build: { p, o in
                let s = SB.clamp(p.a, 0.6, 1.3)
                let root = cuboidScene(size: Vec3(3.4 * s, 2.0 * s, 2.5 * s), o: o,
                                       faceHex: Math3D.roseHex)
                root.addChildNode(SB.glassSphere(center: Vec3(0, 0, 0),
                                                 radius: 1.0 * s, hex: Math3D.amberHex,
                                                 alpha: 0.35))
                root.addChildNode(SB.label("球与上下底相切却碰不到侧面",
                                           Vec3(0, 2.35, 0), o, hex: Math3D.roseHex))
                return root
            },
            readouts: { _ in
                ["一般长方体没有内切球：三组对面距离须全相等",
                 "只有正方体有内切球，r = \\frac{a}{2}"]
            })

        // MARK: 建系 9
        d["coord-build"] = SceneSpec(
            build: { p, o in
                let root = cuboidScene(size: Vec3(3.2, 2.5, 2.6), o: o)
                let origin = Vec3(-1.6, -1.25, -1.3)
                root.addChildNode(NodeKit.arrow(from: origin,
                                                to: origin + Vec3(4.0, 0, 0),
                                                hex: Math3D.cyanHex, radius: 0.035))
                root.addChildNode(NodeKit.arrow(from: origin,
                                                to: origin + Vec3(0, 0, 3.4),
                                                hex: Math3D.amberHex, radius: 0.035))
                root.addChildNode(NodeKit.arrow(from: origin,
                                                to: origin + Vec3(0, 3.3, 0),
                                                hex: Math3D.roseHex, radius: 0.035))
                root.addChildNode(SB.label("x", origin + Vec3(4.35, 0, 0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(SB.label("y", origin + Vec3(0, 0, 3.75), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.label("z", origin + Vec3(0, 3.65, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.mark(origin, o, name: "原点 O",
                                          hex: Math3D.whiteHex))
                _ = p
                return root
            },
            readouts: { _ in
                ["建系三原则：原点选垂足、轴沿棱、坐标好写",
                 "先找三条两两垂直的线再建系"]
            })
        d["coord-points"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                root.addChildNode(NodeKit.axes())
                let point = Vec3(2.2, 1.6, 1.4)
                root.addChildNode(SB.mark(point, o, name: "P(2,3,1) 型",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(point, Vec3(point.x, 0, point.z),
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.line(Vec3(point.x, 0, point.z),
                                          Vec3(point.x, 0, 0), hex: Math3D.amberHex))
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0, 0), to: point,
                                                hex: Math3D.cyanHex))
                root.addChildNode(SB.label("向量 OP", Vec3(1.2, 1.15, 0.7), o,
                                           hex: Math3D.cyanHex))
                _ = p
                return root
            },
            readouts: { _ in
                ["点坐标逐个写，向量坐标 = 终点减起点",
                 "坐标写错全盘皆错，逐点核对"]
            })
        return d
    }
    private static func sphereCoordSpecsPart4() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["coord-normal"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = Vec3(-1.9, -1.1, -0.9)
                let b = Vec3(1.9, -1.1, -0.4)
                let c = Vec3(0.7, -0.2, 1.7)
                let d = Vec3(-1.1, 0.7, 1.2)
                root.addChildNode(NodeKit.face([a, b, c, d], hex: Math3D.violetHex,
                                               alpha: 0.32))
                for (u, v) in [(a, b), (b, c), (c, d), (d, a)] {
                    root.addChildNode(NodeKit.tube(from: u, to: v, radius: 0.032,
                                                   hex: Math3D.violetHex))
                }
                root.addChildNode(SB.mark(a, o, name: "A", hex: Math3D.whiteHex,
                                          radius: 0.08))
                root.addChildNode(SB.mark(b, o, name: "B", hex: Math3D.whiteHex,
                                          radius: 0.08))
                let center = (a + b + c + d) * 0.25
                let normal = perpendicular(b - a, d - a).normalized
                root.addChildNode(NodeKit.arrow(from: center,
                                                to: center + normal * 2.0,
                                                hex: Math3D.mintHex, radius: 0.045))
                root.addChildNode(SB.label("n=(x,y,z)", center + normal * 2.4, o,
                                           hex: Math3D.mintHex))
                root.addChildNode(SB.label("n·a=0，n·b=0 列方程组", Vec3(0, 2.9, 0), o,
                                           hex: Math3D.mintHex))
                _ = p
                return root
            },
            readouts: { _ in
                ["法向量设 n = (x, y, z)，由 n·a = 0、n·b = 0 列方程组",
                 "只用数量积，取一组方便的整数解"]
            })
        d["coord-line-plane-angle"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                root.addChildNode(NodeKit.face(
                    [Vec3(-2.6, -1.3, -1.8), Vec3(2.6, -1.3, -1.8),
                     Vec3(2.6, -1.3, 1.8), Vec3(-2.6, -1.3, 1.8)],
                    hex: Math3D.indigoHex, alpha: 0.3))
                let foot = Vec3(-1.4, -1.3, 0)
                let top = Vec3(1.3, 1.5, 0.4)
                root.addChildNode(NodeKit.tube(from: foot, to: top, radius: 0.045,
                                               hex: Math3D.cyanHex))
                root.addChildNode(SB.line(top, Vec3(top.x, -1.3, top.z),
                                          hex: Math3D.roseHex))
                root.addChildNode(NodeKit.tube(from: foot,
                                                to: Vec3(top.x, -1.3, top.z),
                                                radius: 0.035, hex: Math3D.amberHex))
                root.addChildNode(SB.label("投影", Vec3(0, -1.75, 0.4), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.label("线面角 θ", Vec3(-0.4, -0.55, 0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.arrow(from: Vec3(2.2, -1.3, 1.4),
                                                to: Vec3(2.2, 0.9, 1.4),
                                                hex: Math3D.mintHex, radius: 0.04))
                root.addChildNode(SB.label("n", Vec3(2.2, 1.25, 1.4), o,
                                           hex: Math3D.mintHex))
                _ = p
                return root
            },
            readouts: { _ in
                ["线面角是线与投影的角，sinθ = \\frac{|方向向量·n|}{|方向向量||n|}",
                 "投影法：先找垂足再连投影"]
            })
        d["coord-dihedral"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let edgeA = Vec3(-2.4, -0.6, 0)
                let edgeB = Vec3(2.4, -0.6, 0)
                root.addChildNode(NodeKit.face(
                    [edgeA, edgeB, Vec3(2.4, -0.6, 2.2), Vec3(-2.4, -0.6, 2.2)],
                    hex: Math3D.indigoHex, alpha: 0.3))
                let tilt = 0.65 + 0.5 * SB.clamp(p.a, 0, 1)
                let up = Vec3(0, sin(tilt) * 2.2, -cos(tilt) * 2.2)
                root.addChildNode(NodeKit.face(
                    [edgeA, edgeB, edgeB + up, edgeA + up],
                    hex: Math3D.violetHex, alpha: 0.32))
                root.addChildNode(NodeKit.tube(from: edgeA, to: edgeB, radius: 0.05,
                                               hex: Math3D.amberHex))
                root.addChildNode(SB.label("棱", Vec3(0, -1.05, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.label("二面角", Vec3(0, 1.9, 0), o,
                                           hex: Math3D.violetHex))
                return root
            },
            readouts: { p in
                ["二面角进度 \(fmt(SB.clamp(p.a, 0, 1)))，余弦由两法向量夹角求",
                 "符号结合图形判断锐钝，不能只看法向量夹角"]
            })
        d["coord-point-plane-dist"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                root.addChildNode(NodeKit.face(
                    [Vec3(-2.6, -1.2, -1.8), Vec3(2.6, -1.2, -1.8),
                     Vec3(2.6, -1.2, 1.8), Vec3(-2.6, -1.2, 1.8)],
                    hex: Math3D.indigoHex, alpha: 0.3))
                let point = Vec3(0.8, 1.7, 0.5)
                root.addChildNode(SB.mark(point, o, name: "P", hex: Math3D.roseHex))
                root.addChildNode(SB.line(point, Vec3(point.x, -1.2, point.z),
                                          hex: Math3D.roseHex, dashed: false,
                                          radius: 0.04))
                root.addChildNode(SB.label("距离 d", Vec3(point.x + 0.65, 0.2, point.z),
                                           o, hex: Math3D.roseHex))
                root.addChildNode(SB.mark(Vec3(-1.6, -1.2, 0.9), o, name: "A",
                                          hex: Math3D.whiteHex, radius: 0.08))
                root.addChildNode(SB.line(Vec3(-1.6, -1.2, 0.9), point,
                                          hex: Math3D.slateHex))
                root.addChildNode(NodeKit.arrow(from: Vec3(2.1, -1.2, 1.3),
                                                to: Vec3(2.1, 1.0, 1.3),
                                                hex: Math3D.mintHex, radius: 0.04))
                root.addChildNode(SB.label("n", Vec3(2.1, 1.35, 1.3), o,
                                           hex: Math3D.mintHex))
                _ = p
                return root
            },
            readouts: { _ in
                ["点面距离 d = \\frac{|AP·n|}{|n|}（投影法）",
                 "A 为平面内任意一点，n 为法向量"]
            })
        return d
    }
    private static func sphereCoordSpecsPart5() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["coord-point-line-dist"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let lineA = Vec3(-2.8, -0.9, -0.6)
                let lineB = Vec3(2.8, 0.7, 0.8)
                root.addChildNode(NodeKit.tube(from: lineA, to: lineB, radius: 0.045,
                                               hex: Math3D.cyanHex))
                root.addChildNode(SB.label("直线 l", Vec3(2.9, 1.05, 0.8), o,
                                           hex: Math3D.cyanHex))
                let point = Vec3(0.4, 1.9, -0.9)
                root.addChildNode(SB.mark(point, o, name: "P", hex: Math3D.roseHex))
                let dir = (lineB - lineA).normalized
                let ap = point - lineA
                let proj = dir * (ap.x * dir.x + ap.y * dir.y + ap.z * dir.z)
                let foot = lineA + proj
                root.addChildNode(SB.line(point, foot, hex: Math3D.roseHex,
                                          dashed: false, radius: 0.04))
                root.addChildNode(SB.mark(foot, o, name: "垂足 H",
                                          hex: Math3D.amberHex, radius: 0.09))
                root.addChildNode(SB.label("d", ((point + foot) * 0.5) + Vec3(0.5, 0.2, 0),
                                           o, hex: Math3D.roseHex))
                _ = p
                return root
            },
            readouts: { _ in
                ["点线距离只用投影：d = \\sqrt{|AP|² − (AP·e)²}，e 为单位方向向量",
                 "先投影再勾股，课本工具足够"]
            })
        d["coord-skew"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a1 = Vec3(-2.7, -1.2, -1.0)
                let a2 = Vec3(2.7, -1.2, -1.0)
                let b1 = Vec3(-0.9, 1.5, -2.4)
                let b2 = Vec3(-0.9, 1.5, 2.4)
                root.addChildNode(NodeKit.tube(from: a1, to: a2, radius: 0.05,
                                               hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.tube(from: b1, to: b2, radius: 0.05,
                                               hex: Math3D.roseHex))
                root.addChildNode(SB.label("直线 a", Vec3(2.9, -1.2, -1.0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(SB.label("直线 b", Vec3(-0.9, 1.95, 2.4), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(-0.9, -1.2, -1.0), Vec3(-0.9, 1.5, -1.0),
                                          hex: Math3D.amberHex, dashed: false,
                                          radius: 0.04))
                root.addChildNode(SB.label("公垂线段", Vec3(0.15, 0.15, -1.0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(NodeKit.face(
                    [Vec3(-2.7, 1.5, -2.4), Vec3(2.7, 1.5, -2.4),
                     Vec3(2.7, 1.5, 2.4), Vec3(-2.7, 1.5, 2.4)],
                    hex: Math3D.slateHex, alpha: 0.14))
                _ = p
                return root
            },
            readouts: { _ in
                ["异面直线夹角由方向向量数量积求",
                 "异面距离转化法：过一条线作平行于另一条的平面，化为点面距离"]
            })
        d["coord-vs-geometry"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                // 左：几何法找垂线作平面角；右：建系坐标
                let leftBase = [Vec3(-3.4, -1.3, -0.9), Vec3(-0.7, -1.3, -0.9),
                                Vec3(-0.7, -1.3, 0.9), Vec3(-3.4, -1.3, 0.9)]
                root.addChildNode(NodeKit.face(leftBase, hex: Math3D.indigoHex,
                                               alpha: 0.3))
                root.addChildNode(NodeKit.tube(from: Vec3(-3.4, -1.3, -0.9),
                                                to: Vec3(-3.4, 1.2, -0.9),
                                                radius: 0.045, hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.tube(from: Vec3(-3.4, 1.2, -0.9),
                                                to: Vec3(-0.7, -1.3, 0.9),
                                                radius: 0.04, hex: Math3D.roseHex))
                root.addChildNode(SB.label("几何法：找垂线", Vec3(-2.05, 2.15, 0), o,
                                           hex: Math3D.cyanHex))
                let origin = Vec3(0.9, -1.3, -0.9)
                root.addChildNode(NodeKit.arrow(from: origin,
                                                to: origin + Vec3(2.6, 0, 0),
                                                hex: Math3D.cyanHex, radius: 0.035))
                root.addChildNode(NodeKit.arrow(from: origin,
                                                to: origin + Vec3(0, 0, 2.2),
                                                hex: Math3D.amberHex, radius: 0.035))
                root.addChildNode(NodeKit.arrow(from: origin,
                                                to: origin + Vec3(0, 2.7, 0),
                                                hex: Math3D.roseHex, radius: 0.035))
                root.addChildNode(SB.label("建系法：坐标+法向量", Vec3(2.2, 2.15, 0), o,
                                           hex: Math3D.amberHex))
                _ = p
                return root
            },
            readouts: { _ in
                ["同题对照：有现成垂线用几何法，坐标好写用建系法",
                 "二面角几何法作平面角，建系法用法向量"]
            })

        // MARK: 线面关系 6
        d["rel-line-line"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let t = SB.clamp(p.a, 0, 1)
                root.addChildNode(NodeKit.tube(from: Vec3(-3.2, -1.4, 0),
                                                to: Vec3(3.2, -1.4, 0),
                                                radius: 0.045, hex: Math3D.cyanHex))
                // 第二条线随进度从平行转到异面
                let dir = Vec3(cos(t * 0.9), t * 0.55, sin(t * 0.9)).normalized
                let center = Vec3(0, 0.9, 0)
                root.addChildNode(NodeKit.tube(from: center - dir * 3.0,
                                                to: center + dir * 3.0,
                                                radius: 0.045, hex: Math3D.roseHex))
                root.addChildNode(SB.label(t < 0.25 ? "平行" : (t < 0.7 ? "相交趋势" : "异面"),
                                           Vec3(0, 2.6, 0), o, hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["进度 \(fmt(SB.clamp(p.a, 0, 1)))：空间两直线平行、相交、异面三种",
                 "异面：不同在任何一个平面内"]
            })
        return d
    }
    private static func sphereCoordSpecsPart6() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["rel-line-plane-parallel"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                root.addChildNode(NodeKit.face(
                    [Vec3(-2.9, -1.2, -1.9), Vec3(2.9, -1.2, -1.9),
                     Vec3(2.9, -1.2, 1.9), Vec3(-2.9, -1.2, 1.9)],
                    hex: Math3D.indigoHex, alpha: 0.3))
                root.addChildNode(NodeKit.tube(from: Vec3(-2.4, -1.2, 0.9),
                                                to: Vec3(2.4, -1.2, 0.9),
                                                radius: 0.04, hex: Math3D.mintHex))
                root.addChildNode(SB.label("面内线 b", Vec3(2.6, -0.75, 0.9), o,
                                           hex: Math3D.mintHex))
                root.addChildNode(NodeKit.tube(from: Vec3(-2.4, 1.1, 0.9),
                                                to: Vec3(2.4, 1.1, 0.9),
                                                radius: 0.05, hex: Math3D.cyanHex))
                root.addChildNode(SB.label("面外线 a ∥ b", Vec3(0, 1.65, 0.9), o,
                                           hex: Math3D.cyanHex))
                _ = p
                return root
            },
            readouts: { _ in
                ["线面平行判定：面外线平行于面内线",
                 "证明写清：a 在面外、b 在面内、a ∥ b"]
            })
        d["rel-plane-plane-parallel"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let gap = 1.2 + SB.clamp(p.a, 0, 1) * 1.6
                for (y, hex) in [(-gap / 2, Math3D.indigoHex), (gap / 2, Math3D.violetHex)] {
                    root.addChildNode(NodeKit.face(
                        [Vec3(-2.8, y, -1.8), Vec3(2.8, y, -1.8),
                         Vec3(2.8, y, 1.8), Vec3(-2.8, y, 1.8)],
                        hex: hex, alpha: 0.3))
                }
                root.addChildNode(NodeKit.tube(from: Vec3(-1.8, gap / 2, 0),
                                                to: Vec3(1.8, gap / 2, 0),
                                                radius: 0.04, hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.tube(from: Vec3(0, gap / 2, -1.4),
                                                to: Vec3(0, gap / 2, 1.4),
                                                radius: 0.04, hex: Math3D.roseHex))
                root.addChildNode(SB.label("两条相交线分别平行", Vec3(0, gap / 2 + 0.65, 0),
                                           o, hex: Math3D.cyanHex))
                return root
            },
            readouts: { _ in
                ["面面平行判定：一面内两条相交线都平行于另一面",
                 "性质：两平行面被第三面所截，交线平行"]
            })
        d["rel-line-plane-perp"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                root.addChildNode(NodeKit.face(
                    [Vec3(-2.9, -1.3, -1.9), Vec3(2.9, -1.3, -1.9),
                     Vec3(2.9, -1.3, 1.9), Vec3(-2.9, -1.3, 1.9)],
                    hex: Math3D.indigoHex, alpha: 0.3))
                root.addChildNode(NodeKit.tube(from: Vec3(0, -1.3, 0),
                                                to: Vec3(0, 2.1, 0),
                                                radius: 0.055, hex: Math3D.roseHex))
                root.addChildNode(SB.label("垂线 l", Vec3(0.65, 1.9, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(NodeKit.tube(from: Vec3(-2.2, -1.3, 0.8),
                                                to: Vec3(2.2, -1.3, 0.8),
                                                radius: 0.038, hex: Math3D.mintHex))
                root.addChildNode(NodeKit.tube(from: Vec3(-1.6, -1.3, -1.4),
                                                to: Vec3(1.6, -1.3, 1.4),
                                                radius: 0.038, hex: Math3D.amberHex))
                root.addChildNode(SB.label("面内两条相交线", Vec3(0, -1.95, 0), o,
                                           hex: Math3D.mintHex))
                _ = p
                return root
            },
            readouts: { _ in
                ["线面垂直判定：线垂直于面内两条相交线",
                 "性质：垂直于同一平面的两直线平行"]
            })
        d["rel-plane-plane-perp"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                root.addChildNode(NodeKit.face(
                    [Vec3(-2.9, -1.3, -1.9), Vec3(2.9, -1.3, -1.9),
                     Vec3(2.9, -1.3, 1.9), Vec3(-2.9, -1.3, 1.9)],
                    hex: Math3D.indigoHex, alpha: 0.3))
                root.addChildNode(NodeKit.face(
                    [Vec3(-1.2, -1.3, -1.9), Vec3(-1.2, 2.0, -1.9),
                     Vec3(-1.2, 2.0, 1.9), Vec3(-1.2, -1.3, 1.9)],
                    hex: Math3D.violetHex, alpha: 0.32))
                root.addChildNode(NodeKit.tube(from: Vec3(-1.2, -1.3, -1.9),
                                                to: Vec3(-1.2, -1.3, 1.9),
                                                radius: 0.05, hex: Math3D.amberHex))
                root.addChildNode(SB.label("交线", Vec3(-1.2, -1.95, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(NodeKit.tube(from: Vec3(-1.2, -1.3, 0.6),
                                                to: Vec3(-1.2, 1.4, 0.6),
                                                radius: 0.045, hex: Math3D.roseHex))
                root.addChildNode(SB.label("面内垂线⊥另一面", Vec3(0.6, 1.9, 0.6), o,
                                           hex: Math3D.roseHex))
                _ = p
                return root
            },
            readouts: { _ in
                ["面面垂直判定：一面过另一面的垂线",
                 "性质：面内垂直于交线的线垂直于另一面"]
            })
        return d
    }
    private static func sphereCoordSpecsPart7() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["rel-angle-dist"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                root.addChildNode(NodeKit.face(
                    [Vec3(-2.9, -1.4, -1.9), Vec3(2.9, -1.4, -1.9),
                     Vec3(2.9, -1.4, 1.9), Vec3(-2.9, -1.4, 1.9)],
                    hex: Math3D.indigoHex, alpha: 0.28))
                root.addChildNode(NodeKit.tube(from: Vec3(-2.2, -1.4, -0.8),
                                                to: Vec3(1.4, 1.6, 0.6),
                                                radius: 0.045, hex: Math3D.cyanHex))
                root.addChildNode(SB.label("线面角", Vec3(-1.9, 0.4, -0.8), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.face(
                    [Vec3(1.2, -1.4, -1.9), Vec3(1.2, 1.8, -1.9),
                     Vec3(1.2, 1.8, 1.9), Vec3(1.2, -1.4, 1.9)],
                    hex: Math3D.violetHex, alpha: 0.28))
                root.addChildNode(SB.label("二面角", Vec3(1.9, 2.15, 0), o,
                                           hex: Math3D.violetHex))
                root.addChildNode(SB.mark(Vec3(-0.6, 1.9, -1.2), o, name: "P",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(-0.6, 1.9, -1.2), Vec3(-0.6, -1.4, -1.2),
                                          hex: Math3D.roseHex, dashed: false,
                                          radius: 0.038))
                root.addChildNode(SB.label("点面距", Vec3(-0.05, 0.2, -1.2), o,
                                           hex: Math3D.roseHex))
                _ = p
                return root
            },
            readouts: { _ in
                ["空间角：异面角、线面角、二面角；距离：点面、线面、面面",
                 "统一入口：方向向量与法向量的数量积"]
            })
        return d
    }
    static let sphereCoordSpecs: [String: SceneSpec] = sphereCoordSpecsPart0().merging(sphereCoordSpecsPart1()) { a, _ in a }.merging(sphereCoordSpecsPart2()) { a, _ in a }.merging(sphereCoordSpecsPart3()) { a, _ in a }.merging(sphereCoordSpecsPart4()) { a, _ in a }.merging(sphereCoordSpecsPart5()) { a, _ in a }.merging(sphereCoordSpecsPart6()) { a, _ in a }.merging(sphereCoordSpecsPart7()) { a, _ in a }
}
