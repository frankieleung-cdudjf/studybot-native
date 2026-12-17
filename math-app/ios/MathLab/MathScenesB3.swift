import SceneKit
import SwiftUI
import UIKit

// MARK: - 线B 三角·数列·向量·概率 15 专属场景

extension MathScenesB {
    private static func binomialProbs(n: Int, p: Double) -> [Double] {
        var probs: [Double] = []
        var coeff = 1.0
        for k in 0...n {
            if k > 0 {
                coeff = coeff * Double(n - k + 1) / Double(k)
            }
            probs.append(coeff * pow(p, Double(k)) * pow(1 - p, Double(n - k)))
        }
        return probs
    }


    private static func trigTriangleBuild(_ p: ModelParams, _ o: SceneOptions) -> SCNNode {
        let root = SCNNode()
        let angleA: Double = SB.clamp(p.a, 12, 150) * Double.pi / 180
        let b: Double = SB.clamp(p.b, 1, 8) * 0.55
        let c: Double = SB.clamp(p.c, 1, 8) * 0.55
        let vertexA: Vec3 = Vec3(-2.2, -1.5, 0)
        let vertexB: Vec3 = vertexA + Vec3(c, 0, 0)
        let vertexC: Vec3 = vertexA + Vec3(b * cos(angleA), b * sin(angleA), 0)
        root.addChildNode(SB.triangle(vertexA, vertexB, vertexC, o))
        let sideA: Double = (vertexB - vertexC).length / 0.55
        let midBC: Vec3 = (vertexB + vertexC) * 0.5 + Vec3(0.6, 0.2, 0)
        root.addChildNode(SB.value("a\u{2248}\(fmt(sideA))", midBC, o))
        let midAB: Vec3 = (vertexA + vertexB) * 0.5 + Vec3(0, -0.55, 0)
        root.addChildNode(SB.label("\u{8FB9} c", midAB, o, hex: Math3D.cyanHex))
        let midAC: Vec3 = (vertexA + vertexC) * 0.5 + Vec3(-0.55, 0.2, 0)
        root.addChildNode(SB.label("\u{8FB9} b", midAC, o, hex: Math3D.cyanHex))
        return root
    }

    private static func trigTriangleReadouts(_ p: ModelParams) -> [String] {
        let angleA: Double = p.a * Double.pi / 180
        let sideA: Double = sqrt(p.b * p.b + p.c * p.c - 2 * p.b * p.c * cos(angleA))
        let area: Double = 0.5 * p.b * p.c * sin(angleA)
        return ["A = \(fmt(p.a))\u{00B0}\u{FF0C}b = \(fmt(p.b))\u{FF0C}c = \(fmt(p.c))",
                "\u{4F59}\u{5F26}\u{5B9A}\u{7406} a \u{2248} \(fmt(sideA))\u{FF0C}\u{9762}\u{79EF} S = \\frac{1}{2}bc\u{00B7}sinA \u{2248} \(fmt(area))"]
    }

    private static func trigSeqProbSpecsPart0() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["trig-unit-circle"] = SceneSpec(
            build: { p, o in unitCircleScene(angle: p.a, o: o, highlightSin: true) },
            readouts: { p in
                [AngleFormat.readout(name: "α", radians: p.a)
                    + "，sinα ≈ \(fmt(sin(p.a)))，cosα ≈ \(fmt(cos(p.a)))",
                 "符号：一全正、二正弦、三正切、四余弦"]
            })
        d["trig-identity"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let r = 2.1
                root.addChildNode(SB.ring(center: Vec3(-1.2, 0, 0), radius: r,
                                          hex: Math3D.cyanHex, tubeRadius: 0.04))
                let pointA = Vec3(-1.2 + r * cos(p.a), r * sin(p.a), 0)
                let pointB = Vec3(-1.2 + r * cos(p.a + p.b), r * sin(p.a + p.b), 0)
                root.addChildNode(NodeKit.tube(from: Vec3(-1.2, 0, 0), to: pointA,
                                               radius: 0.04, hex: Math3D.amberHex))
                root.addChildNode(NodeKit.tube(from: Vec3(-1.2, 0, 0), to: pointB,
                                               radius: 0.04, hex: Math3D.roseHex))
                root.addChildNode(SB.mark(pointA, o, name: "α", hex: Math3D.amberHex))
                root.addChildNode(SB.mark(pointB, o, name: "α+β", hex: Math3D.roseHex))
                root.addChildNode(SB.curve(xFrom: 1.6, xTo: 4.4, hex: Math3D.violetHex) {
                    sin($0 + p.b) * 1.5
                })
                root.addChildNode(SB.label("和角展开", Vec3(3.0, 2.5, 0), o,
                                           hex: Math3D.violetHex))
                return root
            },
            readouts: { p in
                [AngleFormat.readout(name: "α", radians: p.a) + "，" 
                    + AngleFormat.readout(name: "β", radians: p.b)
                    + "，sin(α+β) ≈ \(fmt(sin(p.a + p.b)))",
                 "sin(α+β) = sinαcosβ + cosαsinβ，余弦同理变号"]
            })
        d["trig-triangle-solve"] = SceneSpec(build: trigTriangleBuild,
                                             readouts: trigTriangleReadouts)
        d["seq-arithmetic"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.c.rounded(), 2, 20))
                var pts: [Vec3] = []
                var values: [Double] = []
                for k in 1...n {
                    values.append(p.a + Double(k - 1) * p.b)
                }
                let maxAbs = max(values.map { abs($0) }.max() ?? 1, 1)
                for (i, value) in values.enumerated() {
                    let x = -3.8 + 7.6 * Double(i) / Double(max(n - 1, 1))
                    pts.append(Vec3(x, value / maxAbs * 2.6, 0))
                }
                root.addChildNode(SB.dots(pts, hex: Math3D.cyanHex, connect: true))
                root.addChildNode(SB.label("点列在直线上", Vec3(0, 3.15, 0), o,
                                           hex: Math3D.cyanHex))
                if let last = pts.last {
                    root.addChildNode(SB.mark(last, o, name: "aₙ", hex: Math3D.amberHex))
                }
                return root
            },
            readouts: { p in
                let n = Int(SB.clamp(p.c.rounded(), 1, 20))
                let an = p.a + Double(n - 1) * p.b
                return ["a₁ = \(fmt(p.a))，d = \(fmt(p.b))，a\(n) = \(fmt(an))",
                        "Sₙ = \\frac{n(a₁+aₙ)}{2} = \(fmt(Double(n) * (p.a + an) / 2))"]
            })
        return d
    }
    private static func trigSeqProbSpecsPart1() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["seq-geometric"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.c.rounded(), 2, 15))
                var values: [Double] = []
                for k in 0..<n {
                    values.append(p.a * pow(p.b, Double(k)))
                }
                let maxAbs = max(values.map { abs($0) }.max() ?? 1, 1)
                var pts: [Vec3] = []
                for (i, value) in values.enumerated() {
                    let x = -3.8 + 7.6 * Double(i) / Double(max(n - 1, 1))
                    pts.append(Vec3(x, value / maxAbs * 2.7, 0))
                }
                root.addChildNode(SB.dots(pts, hex: Math3D.violetHex, connect: true))
                root.addChildNode(SB.label("点列在指数曲线上", Vec3(0, 3.15, 0), o,
                                           hex: Math3D.violetHex))
                return root
            },
            readouts: { p in
                let n = Int(SB.clamp(p.c.rounded(), 1, 15))
                let an = p.a * pow(p.b, Double(n - 1))
                return ["a₁ = \(fmt(p.a))，q = \(fmt(p.b))，a\(n) ≈ \(fmt(an))",
                        abs(p.b - 1) < 0.01 ? "q = 1：Sₙ = na₁"
                            : "Sₙ = \\frac{a₁(1−qⁿ)}{1−q} ≈ \(fmt(p.a * (1 - pow(p.b, Double(n))) / (1 - p.b)))"]
            })
        d["seq-sum-methods"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.a.rounded(), 2, 16))
                // 倒序相加：正序柱 + 倒序柱配对等高
                var heights: [Double] = []
                for k in 1...n {
                    heights.append(Double(k) / Double(n) * 2.2)
                }
                root.addChildNode(SB.bars(heights, hex: Math3D.cyanHex))
                var reversedHeights: [Double] = []
                for k in 1...n {
                    reversedHeights.append(Double(n + 1 - k) / Double(n) * 2.2)
                }
                let back = SB.bars(reversedHeights, hex: Math3D.roseHex)
                back.position = Vec3(0, 0, -1.5).scn
                root.addChildNode(back)
                root.addChildNode(SB.label("倒序相加配对", Vec3(0, 3.1, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                let n = Int(SB.clamp(p.a.rounded(), 1, 20))
                return ["n = \(n)，1 + 2 + … + n = \(n * (n + 1) / 2)",
                        "求和法：倒序相加、错位相减、裂项相消、分组求和"]
            })
        d["seq-recurrence"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.a.rounded(), 2, 16))
                var value = 1.0
                var values: [Double] = [value]
                for _ in 1..<n {
                    value = value * 1.35 + 0.6
                    values.append(value)
                }
                let maxValue = values.max() ?? 1
                var pts: [Vec3] = []
                for (i, item) in values.enumerated() {
                    let x = -3.8 + 7.6 * Double(i) / Double(max(n - 1, 1))
                    pts.append(Vec3(x, item / maxValue * 2.8 - 1.2, 0))
                }
                root.addChildNode(SB.dots(pts, hex: Math3D.mintHex, connect: true))
                root.addChildNode(SB.label("递推逐项生成", Vec3(0, 3.15, 0), o,
                                           hex: Math3D.mintHex))
                if let last = pts.last {
                    root.addChildNode(SB.mark(last, o, name: "aₙ", hex: Math3D.amberHex))
                }
                return root
            },
            readouts: { p in
                ["显示前 \(Int(SB.clamp(p.a.rounded(), 1, 20))) 项",
                 "递推构造：aₙ₊₁ = paₙ + q 化为等比，数学归纳法证通项"]
            })
        d["vec-plane"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let theta = SB.clamp(p.a, 0, 180) * Double.pi / 180
                let aEnd = Vec3(3.1, 0.5, 0)
                let bEnd = Vec3(2.7 * cos(theta), 2.7 * sin(theta) + 0.5, 0)
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0.5, 0), to: aEnd,
                                                hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0.5, 0), to: bEnd,
                                                hex: Math3D.amberHex))
                root.addChildNode(SB.label("a", aEnd + Vec3(0.4, 0.2, 0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(SB.label("b", bEnd + Vec3(0.4, 0.2, 0), o,
                                           hex: Math3D.amberHex))
                let sum = aEnd + bEnd - Vec3(0, 0.5, 0)
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0.5, 0), to: sum,
                                                hex: Math3D.roseHex, radius: 0.05))
                root.addChildNode(SB.label("a+b", sum + Vec3(0.5, 0.25, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.line(aEnd, sum, hex: Math3D.slateHex))
                root.addChildNode(SB.line(bEnd, sum, hex: Math3D.slateHex))
                root.addChildNode(SB.label("平行四边形法则", Vec3(0, -2.6, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                let theta = p.a * Double.pi / 180
                return ["夹角 " + AngleFormat.degreeReadout(name: "θ", degrees: p.a)
                        + "，a·b = |a||b|cosθ",
                        "投影长 = \\frac{a·b}{|b|}，\(p.a < 90 ? "锐角数量积为正" : (p.a > 90 ? "钝角数量积为负" : "垂直数量积为零"))"]
            })
        return d
    }
    private static func trigSeqProbSpecsPart2() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["vec-space"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let theta = SB.clamp(p.a, 0, 180) * Double.pi / 180
                let aEnd = Vec3(2.9, 0.7, 0.5)
                let bDir = Vec3(cos(theta), sin(theta) * 0.8, sin(theta) * 0.55).normalized
                let bEnd = bDir * 2.8
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0, 0), to: aEnd,
                                                hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0, 0), to: bEnd,
                                                hex: Math3D.amberHex))
                root.addChildNode(SB.label("a", aEnd + Vec3(0.4, 0.25, 0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(SB.label("b", bEnd + Vec3(0.4, 0.25, 0), o,
                                           hex: Math3D.amberHex))
                let projLen = aEnd.x * bDir.x + aEnd.y * bDir.y + aEnd.z * bDir.z
                let projPoint = bDir * projLen
                root.addChildNode(SB.line(aEnd, projPoint, hex: Math3D.roseHex))
                root.addChildNode(NodeKit.tube(from: Vec3(0, 0, 0), to: projPoint,
                                               radius: 0.07, hex: Math3D.mintHex,
                                               emissive: 0.6))
                root.addChildNode(SB.label("投影", projPoint + Vec3(0.55, -0.45, 0), o,
                                           hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                ["空间向量夹角 " + AngleFormat.degreeReadout(name: "θ", degrees: p.a),
                 "数量积坐标式 a·b = x₁x₂ + y₁y₂ + z₁z₂，只用点积与投影"]
            })
        d["prob-counting"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.a.rounded(), 2, 10))
                let m = Int(SB.clamp(p.b.rounded(), 1, Double(n)))
                // 树状图三层分支
                let levels = [1, 3, 6, 10]
                for (level, count) in levels.enumerated() {
                    for i in 0..<count {
                        let x = count == 1 ? 0
                            : -3.4 + 6.8 * Double(i) / Double(count - 1)
                        let y = 2.4 - Double(level) * 1.45
                        root.addChildNode(NodeKit.sphere(
                            at: Vec3(x, y, 0), radius: 0.13,
                            hex: level == 3 ? Math3D.amberHex : Math3D.cyanHex))
                        if level > 0 {
                            let parentCount = levels[level - 1]
                            let parentIndex = min(i * parentCount / count,
                                                  parentCount - 1)
                            let parentX = parentCount == 1 ? 0
                                : -3.4 + 6.8 * Double(parentIndex)
                                    / Double(parentCount - 1)
                            root.addChildNode(SB.line(
                                Vec3(parentX, y + 1.45, 0), Vec3(x, y, 0),
                                hex: Math3D.slateHex, radius: 0.018))
                        }
                    }
                }
                root.addChildNode(SB.label("树状图计数", Vec3(0, 3.25, 0), o,
                                           hex: Math3D.cyanHex))
                _ = (n, m)
                return root
            },
            readouts: { p in
                let n = Int(SB.clamp(p.a.rounded(), 1, 12))
                let m = Int(SB.clamp(p.b.rounded(), 0, Double(n)))
                var comb = 1.0
                if m > 0 {
                    for k in 1...m {
                        comb = comb * Double(n - k + 1) / Double(k)
                    }
                }
                return ["n = \(n)，m = \(m)，组合数 C(n,m) = \(fmt(comb))",
                        "有序排列、无序组合，先分类后分步"]
            })
        d["prob-classical"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let prob = SB.clamp(p.a, 0, 1)
                root.addChildNode(NodeKit.box(center: Vec3(-3.9 + 7.8 * prob / 2, 0, 0),
                                              size: Vec3(7.8 * prob, 2.6, 1.4),
                                              hex: Math3D.mintHex, alpha: 0.8))
                root.addChildNode(NodeKit.box(
                    center: Vec3(-3.9 + 7.8 * prob + 7.8 * (1 - prob) / 2, 0, 0),
                    size: Vec3(7.8 * (1 - prob), 2.6, 1.4),
                    hex: Math3D.slateHex, alpha: 0.45))
                root.addChildNode(SB.label("事件 A", Vec3(-3.9 + 7.8 * prob / 2, 1.8, 0),
                                           o, hex: Math3D.mintHex))
                root.addChildNode(SB.value("P=\(fmt(prob))", Vec3(0, -2.3, 0), o))
                return root
            },
            readouts: { p in
                ["P(A) = \(fmt(SB.clamp(p.a, 0, 1)))，P(对立) = \(fmt(1 - SB.clamp(p.a, 0, 1)))",
                 "古典概型 P = \\frac{有利结果数}{总结果数}"]
            })
        d["prob-distribution"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.a.rounded(), 2, 20))
                let probs = binomialProbs(n: n, p: SB.clamp(p.b, 0.01, 0.99))
                let maxProb = probs.max() ?? 1
                let heights = probs.map { $0 / maxProb * 4.6 }
                let meanIndex = Int((Double(n) * SB.clamp(p.b, 0, 1)).rounded())
                root.addChildNode(SB.bars(heights, hex: Math3D.cyanHex,
                                          highlight: meanIndex))
                root.addChildNode(SB.label("分布列柱状图", Vec3(0, 3.2, 0), o,
                                           hex: Math3D.cyanHex))
                return root
            },
            readouts: { p in
                let n = Int(SB.clamp(p.a.rounded(), 1, 20))
                return ["n = \(n)，p = \(fmt(p.b))，期望 E = np = \(fmt(Double(n) * p.b))",
                        "分布列概率之和为 1，期望是加权平均"]
            })
        return d
    }
    private static func trigSeqProbSpecsPart3() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["prob-binomial"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.a.rounded(), 2, 30))
                let prob = SB.clamp(p.b, 0.02, 0.98)
                let probs = binomialProbs(n: n, p: prob)
                let maxProb = probs.max() ?? 1
                let heights = probs.map { $0 / maxProb * 4.6 }
                root.addChildNode(SB.bars(heights, hex: Math3D.violetHex,
                                          highlight: Int((Double(n) * prob).rounded())))
                root.addChildNode(SB.label("二项分布 B(n,p)", Vec3(0, 3.2, 0), o,
                                           hex: Math3D.violetHex))
                return root
            },
            readouts: { p in
                let n = Int(SB.clamp(p.a.rounded(), 1, 30))
                return ["n = \(n)，p = \(fmt(p.b))，E = \(fmt(Double(n) * p.b))，D = \(fmt(Double(n) * p.b * (1 - p.b)))",
                        "二项放回独立，超几何不放回"]
            })
        d["prob-normal"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let mu = SB.clamp(p.a, -2.5, 2.5)
                let sigma = SB.clamp(p.b, 0.3, 2.4)
                let density: (Double) -> Double = { x in
                    let z = (x - mu) / sigma
                    return 2.7 / sigma * exp(-0.5 * z * z) - 1.4
                }
                root.addChildNode(SB.dualView(hex: Math3D.violetHex) { density($0) })
                for k in [-1.0, 0.0, 1.0] {
                    let x = mu + k * sigma
                    root.addChildNode(SB.line(Vec3(x, -1.4, 0), Vec3(x, density(x), 0),
                                              hex: k == 0 ? Math3D.amberHex
                                                          : Math3D.mintHex))
                }
                root.addChildNode(SB.label("μ", Vec3(mu, -1.95, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.label("μ±σ 约68%", Vec3(mu + sigma + 1.0, 0.4, 0),
                                           o, hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                ["μ = \(fmt(p.a))，σ = \(fmt(p.b))",
                 "P(μ-σ < X < μ+σ) ≈ 0.6827，2σ 约 0.9545，3σ 约 0.9973"]
            })
        d["prob-stats"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let width = SB.clamp(p.a, 2, 20)
                let bins = max(4, Int(40 / width))
                var heights: [Double] = []
                for i in 0..<bins {
                    let center = Double(i) - Double(bins - 1) / 2
                    heights.append(exp(-center * center / 6) * 4.4)
                }
                root.addChildNode(SB.bars(heights, hex: Math3D.mintHex))
                // 回归直线叠加
                root.addChildNode(NodeKit.tube(from: Vec3(-3.9, -1.9, 0.8),
                                               to: Vec3(3.9, 1.9, 0.8),
                                               radius: 0.04, hex: Math3D.roseHex))
                root.addChildNode(SB.label("直方图+回归线", Vec3(0, 3.2, 0), o,
                                           hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                ["组距 = \(fmt(p.a))，组数约 \(max(4, Int(40 / SB.clamp(p.a, 2, 20))))",
                 "频率分布直方图小矩形面积 = 频率，总面积为 1"]
            })
        return d
    }
    static let trigSeqProbSpecs: [String: SceneSpec] = trigSeqProbSpecsPart0().merging(trigSeqProbSpecsPart1()) { a, _ in a }.merging(trigSeqProbSpecsPart2()) { a, _ in a }.merging(trigSeqProbSpecsPart3()) { a, _ in a }
}

// MARK: - 必考点模型 52（不等式10/集合4/复数4/解析8/三角6/数列6/向量6/概率8）

extension MathScenesB {
    private static func mustKnowSpecsPart0() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["mk-ineq-amgm"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = SB.clamp(p.a, 0.3, 4.5)
                let b = SB.clamp(p.b, 0.3, 4.5)
                // 半圆：半径 (a+b)/2，半弦 √ab
                let radius = (a + b) / 2
                var arc: [Vec3] = []
                for i in 0...70 {
                    let t = Double(i) / 70 * Double.pi
                    arc.append(Vec3(radius * cos(t) - 0.4, radius * sin(t) - 1.5, 0))
                }
                root.addChildNode(NodeKit.polyline(arc, radius: 0.045,
                                                   hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.tube(from: Vec3(-radius - 0.4, -1.5, 0),
                                               to: Vec3(radius - 0.4, -1.5, 0),
                                               radius: 0.04, hex: Math3D.slateHex))
                let splitX = -radius - 0.4 + a
                let halfChord = sqrt(a * b)
                root.addChildNode(SB.line(Vec3(splitX, -1.5, 0),
                                          Vec3(splitX, -1.5 + halfChord, 0),
                                          hex: Math3D.roseHex, dashed: false,
                                          radius: 0.045))
                root.addChildNode(SB.label("\\sqrt{ab}", Vec3(splitX + 0.75, -1.5 + halfChord / 2, 0),
                                           o, hex: Math3D.roseHex))
                root.addChildNode(SB.label("半径 ½(a+b)", Vec3(-0.4, radius - 0.9, 0),
                                           o, hex: Math3D.cyanHex))
                if abs(a - b) < 0.15 {
                    root.addChildNode(SB.label("a=b 取等", Vec3(-0.4, -2.5, 0), o,
                                               hex: Math3D.amberHex))
                }
                return root
            },
            readouts: { p in
                ["a = \(fmt(p.a))，b = \(fmt(p.b))，\\frac{a+b}{2} = \(fmt((p.a + p.b) / 2)) ≥ \\sqrt{ab} = \(fmt(sqrt(max(p.a * p.b, 0))))",
                 "一正二定三相等，a = b 时取等"]
            })
        d["mk-ineq-one-substitution"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let x = SB.clamp(p.a, 0.08, 0.92)
                let y = 1 - x
                root.addChildNode(NodeKit.box(center: Vec3(-3.9 + 7.8 * x / 2, 0.4, 0),
                                              size: Vec3(7.8 * x, 2.0, 1.2),
                                              hex: Math3D.cyanHex, alpha: 0.8))
                root.addChildNode(NodeKit.box(
                    center: Vec3(-3.9 + 7.8 * x + 7.8 * y / 2, 0.4, 0),
                    size: Vec3(7.8 * y, 2.0, 1.2), hex: Math3D.amberHex, alpha: 0.8))
                root.addChildNode(SB.label("x", Vec3(-3.9 + 7.8 * x / 2, 1.95, 0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(SB.label("y", Vec3(-3.9 + 7.8 * x + 7.8 * y / 2, 1.95, 0),
                                           o, hex: Math3D.amberHex))
                root.addChildNode(SB.label("x + y = 1", Vec3(0, -1.7, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                let x = SB.clamp(p.a, 0.05, 0.95)
                return ["x = \(fmt(x))，y = \(fmt(1 - x))，x + y = 1",
                        "1 的代换：把 1 换成条件式再展开用基本不等式"]
            })
        d["mk-ineq-cauchy"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let theta = SB.clamp(p.a, 0, Double.pi)
                let scale = SB.clamp(p.b, 0.3, 2.2)
                let aEnd = Vec3(3.0, 0.4, 0)
                let bEnd = Vec3(2.6 * scale * cos(theta),
                                2.6 * scale * sin(theta) + 0.4, 0)
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0.4, 0), to: aEnd,
                                                hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0.4, 0), to: bEnd,
                                                hex: Math3D.amberHex))
                root.addChildNode(SB.label("a", aEnd + Vec3(0.4, 0.2, 0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(SB.label("b", bEnd + Vec3(0.4, 0.2, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.label("共线时取等", Vec3(0, -2.4, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                ["夹角 " + AngleFormat.readout(name: "θ", radians: p.a)
                    + "，伸缩 t = \(fmt(p.b))",
                 "柯西：(a·b)² ≤ |a|²|b|²，向量共线同向取等"]
            })
        d["mk-ineq-mean-chain"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = max(p.a, 0.05)
                let b = max(p.b, 0.05)
                let harmonic = 2 / (1 / a + 1 / b)
                let geometric = sqrt(a * b)
                let arithmetic = (a + b) / 2
                let quadratic = sqrt((a * a + b * b) / 2)
                let values = [harmonic, geometric, arithmetic, quadratic]
                let maxValue = max(values.max() ?? 1, 0.1)
                let heights = values.map { $0 / maxValue * 4.4 }
                root.addChildNode(SB.bars(heights, hex: Math3D.cyanHex, xSpan: 6.4))
                let names = ["调和", "几何", "算术", "平方"]
                for (i, name) in names.enumerated() {
                    let x = -3.2 + 6.4 * (Double(i) + 0.5) / 4
                    root.addChildNode(SB.label(name, Vec3(x, -3.25, 0), o,
                                               hex: Math3D.slateHex))
                }
                return root
            },
            readouts: { p in
                let a = max(p.a, 0.05)
                let b = max(p.b, 0.05)
                return ["调和 \(fmt(2 / (1 / a + 1 / b))) ≤ 几何 \(fmt(sqrt(a * b))) ≤ 算术 \(fmt((a + b) / 2)) ≤ 平方 \(fmt(sqrt((a * a + b * b) / 2)))",
                        "均值链 a = b 时四者相等"]
            })
        return d
    }
    private static func mustKnowSpecsPart1() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["mk-ineq-sugar"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let sugar = SB.clamp(p.a, 0.5, 8)
                let total = max(SB.clamp(p.b, 2, 18), sugar + 0.5)
                let added = SB.clamp(p.c, 0, 9)
                let before = sugar / total
                let after = (sugar + added) / (total + added)
                for (index, ratio) in [before, after].enumerated() {
                    let x = index == 0 ? -2.0 : 2.0
                    root.addChildNode(NodeKit.box(center: Vec3(x, -0.4, 0),
                                                  size: Vec3(2.2, 3.6, 1.4),
                                                  hex: Math3D.slateHex, alpha: 0.3))
                    let fillHeight = 3.6 * ratio
                    root.addChildNode(NodeKit.box(
                        center: Vec3(x, -2.2 + fillHeight / 2, 0),
                        size: Vec3(2.2, fillHeight, 1.45),
                        hex: Math3D.amberHex, alpha: 0.85))
                    root.addChildNode(SB.value("\(fmt(ratio * 100))%",
                                               Vec3(x, 1.95, 0), o))
                }
                root.addChildNode(SB.label("加糖前", Vec3(-2.0, -2.85, 0), o,
                                           hex: Math3D.slateHex))
                root.addChildNode(SB.label("加糖后更甜", Vec3(2.0, -2.85, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                let before = p.a / max(p.b, 0.1)
                let after = (p.a + p.c) / max(p.b + p.c, 0.1)
                return ["浓度 \(fmt(before * 100))% → \(fmt(after * 100))%",
                        "糖水不等式：b < a 时 \\frac{b}{a} < \\frac{b+m}{a+m}"]
            })
        d["mk-ineq-quadratic-always"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let k = abs(p.b) < 0.1 ? 0.1 : p.b * 0.4
                let f: (Double) -> Double = { k * $0 * $0 + p.a * 0.45 }
                root.addChildNode(SB.dualView { f($0) })
                root.addChildNode(SB.line(Vec3(-4.3, 0, 0), Vec3(4.3, 0, 0),
                                          hex: Math3D.roseHex, dashed: false,
                                          radius: 0.03))
                root.addChildNode(SB.mark(Vec3(0, p.a * 0.45, 0), o, name: "顶点",
                                          hex: Math3D.amberHex))
                let always = p.b > 0 && p.a > 0
                root.addChildNode(SB.label(always ? "恒正" : "不恒正",
                                           Vec3(0, 3.05, 0), o,
                                           hex: always ? Math3D.mintHex
                                                       : Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["二次项系数 k = \(fmt(p.b))，常数 a = \(fmt(p.a))",
                 "二次式恒正：k > 0 且判别式 Δ < 0"]
            },
            plot: { p in { x in p.b * x * x + p.a } })
        d["mk-ineq-abs"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let x = SB.clamp(p.a, -4.5, 4.5)
                let c = SB.clamp(p.b, 0, 7)
                root.addChildNode(NodeKit.tube(from: Vec3(-4.6, 0, 0),
                                                to: Vec3(4.6, 0, 0),
                                                radius: 0.04, hex: Math3D.slateHex))
                for tick in stride(from: -4.0, through: 4.0, by: 1.0) {
                    root.addChildNode(NodeKit.tube(from: Vec3(tick, -0.22, 0),
                                                   to: Vec3(tick, 0.22, 0),
                                                   radius: 0.025,
                                                   hex: Math3D.slateHex))
                }
                root.addChildNode(SB.mark(Vec3(-2, 0, 0), o, name: "-2",
                                          hex: Math3D.cyanHex))
                root.addChildNode(SB.mark(Vec3(1, 0, 0), o, name: "1",
                                          hex: Math3D.cyanHex))
                root.addChildNode(SB.mark(Vec3(x, 0.85, 0), o, name: "动点 x",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(x, 0.85, 0), Vec3(-2, 0, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(x, 0.85, 0), Vec3(1, 0, 0),
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.value("距离和=\(fmt(abs(x + 2) + abs(x - 1)))",
                                           Vec3(0, 2.4, 0), o))
                _ = c
                return root
            },
            readouts: { p in
                let sum = abs(p.a + 2) + abs(p.a - 1)
                return ["动点 x = \(fmt(p.a))，到 -2 与 1 距离和 = \(fmt(sum))",
                        "最小值是两点距离 3，中间段处处取等；右端常数 c = \(fmt(p.b))"]
            })
        d["mk-ineq-fractional"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = SB.clamp(p.a, -3.5, 3.5)
                let b = SB.clamp(p.b, -3.5, 3.5)
                root.addChildNode(SB.dualView { x in
                    abs(x - b) < 0.14 ? nil : (x - a) / (x - b) * 0.9
                })
                root.addChildNode(SB.mark(Vec3(a, 0, 0), o, name: "分子零点",
                                          hex: Math3D.mintHex))
                root.addChildNode(SB.line(Vec3(b, -3.2, 0), Vec3(b, 3.2, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("分母零点取不到", Vec3(b, 3.0, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["分子零点 \(fmt(p.a)) 可取，分母零点 \(fmt(p.b)) 不可取",
                 "分式不等式移项通分，化为整式乘积且分母不为零"]
            },
            plot: { p in { x in
                abs(x - p.b) < 0.05 ? nil : (x - p.a) / (x - p.b)
            } })
        return d
    }
    private static func mustKnowSpecsPart2() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["mk-ineq-linear-region"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let c = SB.clamp(p.a, -2, 7)
                // 可行域：x≥0,y≥0,x+y≤c 的三角形
                let scale = 0.62
                let tri = [Vec3(-2.6, -2.2, 0),
                           Vec3(-2.6 + max(c, 0.4) * scale, -2.2, 0),
                           Vec3(-2.6, -2.2 + max(c, 0.4) * scale, 0)]
                root.addChildNode(NodeKit.face(tri, hex: Math3D.mintHex, alpha: 0.35))
                for i in 0..<3 {
                    root.addChildNode(NodeKit.tube(from: tri[i],
                                                   to: tri[(i + 1) % 3],
                                                   radius: 0.04, hex: Math3D.mintHex))
                    root.addChildNode(SB.mark(tri[i], o, hex: Math3D.amberHex,
                                              radius: 0.09))
                }
                let k = SB.clamp(p.b, -2.5, 2.5)
                root.addChildNode(NodeKit.tube(
                    from: Vec3(-3.6, -k * -3.6 * 0.4, 0.3),
                    to: Vec3(3.6, -k * 3.6 * 0.4, 0.3),
                    radius: 0.035, hex: Math3D.roseHex))
                root.addChildNode(SB.label("目标线平移取最值", Vec3(0.6, 2.7, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.label("可行域", Vec3(-1.7, -1.4, 0), o,
                                           hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                ["约束右端 c = \(fmt(p.a))，目标系数 k = \(fmt(p.b))",
                 "线性规划最值在可行域顶点取得，目标线平移验证"]
            })
        d["mk-ineq-param"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = SB.clamp(p.a, -2.5, 3.5)
                let f: (Double) -> Double = { (a - 1) * $0 * $0 * 0.4 + $0 * 0.5 }
                root.addChildNode(SB.dualView { f($0) })
                root.addChildNode(SB.line(Vec3(-4.3, 0, 0), Vec3(4.3, 0, 0),
                                          hex: Math3D.roseHex, dashed: false,
                                          radius: 0.03))
                let kind = abs(a - 1) < 0.12 ? "退化为一次" : (a > 1 ? "开口向上" : "开口向下")
                root.addChildNode(SB.label(kind, Vec3(0, 3.05, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["参数 a = \(fmt(p.a))",
                 "含参分类：先二次项系数是否为零，再判别式，再根的大小"]
            },
            plot: { p in { x in (p.a - 1) * x * x + x } })
        d["mk-set-venn"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let overlap = SB.clamp(p.c / 20, 0, 1)
                let distance = 2.6 - overlap * 1.5
                for (x, hex) in [(-distance / 2, Math3D.cyanHex),
                                 (distance / 2, Math3D.roseHex)] {
                    root.addChildNode(SB.ring(center: Vec3(x, 0.2, 0), radius: 1.85,
                                              hex: hex, tubeRadius: 0.045))
                    let disc = SCNNode(geometry: SCNCylinder(radius: 1.85,
                                                             height: 0.06))
                    disc.geometry?.materials = [Math3D.glassMaterial(hex, alpha: 0.18)]
                    disc.position = Vec3(x, 0.2, -0.1).scn
                    disc.eulerAngles.x = Float.pi / 2
                    root.addChildNode(disc)
                }
                root.addChildNode(SB.label("A", Vec3(-distance / 2 - 1.1, 1.6, 0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(SB.label("B", Vec3(distance / 2 + 1.1, 1.6, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.value("交集 \(fmt(p.c))", Vec3(0, 0.2, 0.2), o))
                return root
            },
            readouts: { p in
                ["|A| = \(fmt(p.a))，|B| = \(fmt(p.b))，|A∩B| = \(fmt(p.c))",
                 "容斥 |A∪B| = \(fmt(p.a + p.b - p.c))"]
            })
        d["mk-set-sufficient"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let smallLeft = SB.clamp(p.a, -2, 3.5)
                let bigLeft = SB.clamp(p.b, -2.5, 3)
                root.addChildNode(NodeKit.tube(from: Vec3(-4.6, 0.9, 0),
                                                to: Vec3(4.6, 0.9, 0),
                                                radius: 0.035, hex: Math3D.slateHex))
                root.addChildNode(NodeKit.box(
                    center: Vec3((bigLeft + 4.4) / 2, 0.9, 0),
                    size: Vec3(4.4 - bigLeft, 0.42, 0.5),
                    hex: Math3D.cyanHex, alpha: 0.55))
                root.addChildNode(NodeKit.box(
                    center: Vec3((smallLeft + 4.4) / 2, -0.7, 0),
                    size: Vec3(max(4.4 - smallLeft, 0.1), 0.42, 0.5),
                    hex: Math3D.roseHex, alpha: 0.7))
                root.addChildNode(SB.label("大集合", Vec3(2.8, 1.65, 0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(SB.label("小集合", Vec3(2.8, -1.45, 0), o,
                                           hex: Math3D.roseHex))
                let sufficient = smallLeft >= bigLeft
                root.addChildNode(SB.label(sufficient ? "小⇒大：充分" : "小不含于大",
                                           Vec3(0, 2.7, 0), o,
                                           hex: sufficient ? Math3D.mintHex
                                                           : Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["小集合左端 \(fmt(p.a))，大集合左端 \(fmt(p.b))",
                 "小范围推出大范围：充分不必要；反之必要不充分"]
            })
        return d
    }
    private static func mustKnowSpecsPart3() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["mk-set-quantifier"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let c = SB.clamp(p.a, -2.5, 2.5)
                root.addChildNode(SB.dualView { $0 * $0 * 0.4 + c * 0.7 })
                root.addChildNode(SB.line(Vec3(-4.3, 0, 0), Vec3(4.3, 0, 0),
                                          hex: Math3D.roseHex, dashed: false,
                                          radius: 0.03))
                root.addChildNode(SB.mark(Vec3(0, c * 0.7, 0), o, name: "最小值",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.label(c > 0 ? "∀x, f(x)>0 为真" : "∃x, f(x)≤0",
                                           Vec3(0, 3.05, 0), o,
                                           hex: c > 0 ? Math3D.mintHex
                                                      : Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["常数 c = \(fmt(p.a))",
                 "全称否定变存在，存在否定变全称，结论同时否定"]
            },
            plot: { p in { x in x * x * 0.4 + p.a * 0.7 } })
        d["mk-set-param-endpoint"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = SB.clamp(p.a, -2, 4.5)
                root.addChildNode(NodeKit.tube(from: Vec3(-4.6, 0.8, 0),
                                                to: Vec3(4.6, 0.8, 0),
                                                radius: 0.035, hex: Math3D.slateHex))
                root.addChildNode(NodeKit.box(center: Vec3((-1 + 2.5) / 2, 0.8, 0),
                                              size: Vec3(3.5, 0.4, 0.5),
                                              hex: Math3D.cyanHex, alpha: 0.55))
                root.addChildNode(SB.label("固定集合 [-1, 2.5]", Vec3(0.75, 1.55, 0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.box(center: Vec3((a + 4.4) / 2, -0.8, 0),
                                              size: Vec3(max(4.4 - a, 0.1), 0.4, 0.5),
                                              hex: Math3D.roseHex, alpha: 0.65))
                root.addChildNode(SB.mark(Vec3(a, -0.8, 0), o, name: "端点 a",
                                          hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["含参端点 a = \(fmt(p.a))",
                 "端点问题：先空集讨论，再端点取等单独验算"]
            })
        d["mk-complex-plane-modulus"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let point = Vec3(SB.clamp(p.a, -4, 4) * 0.72,
                                 SB.clamp(p.b, -4, 4) * 0.72, 0)
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0, 0), to: point,
                                                hex: Math3D.violetHex, radius: 0.05))
                root.addChildNode(SB.mark(point, o, name: "z=a+bi",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(point, Vec3(point.x, 0, 0),
                                          hex: Math3D.slateHex))
                root.addChildNode(SB.line(point, Vec3(0, point.y, 0),
                                          hex: Math3D.slateHex))
                root.addChildNode(SB.label("实轴", Vec3(3.9, -0.5, 0), o,
                                           hex: Math3D.slateHex))
                root.addChildNode(SB.label("虚轴", Vec3(0.65, 3.4, 0), o,
                                           hex: Math3D.slateHex))
                root.addChildNode(SB.value("|z|=\(fmt(sqrt(p.a * p.a + p.b * p.b)))",
                                           Vec3(2.9, 2.8, 0), o))
                return root
            },
            readouts: { p in
                ["z = \(fmt(p.a)) + \(fmt(p.b))i，模 |z| = \(fmt(sqrt(p.a * p.a + p.b * p.b)))",
                 "复平面点 (a, b)，模是到原点距离"]
            })
        d["mk-complex-arithmetic"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let z1 = Vec3(SB.clamp(p.a, -3, 3) * 0.8, SB.clamp(p.b, -3, 3) * 0.8, 0)
                let z2 = Vec3(SB.clamp(p.c, -3, 3) * 0.8, 1.1, 0)
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0, 0), to: z1,
                                                hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0, 0), to: z2,
                                                hex: Math3D.amberHex))
                root.addChildNode(SB.mark(z1, o, name: "z₁", hex: Math3D.cyanHex))
                root.addChildNode(SB.mark(z2, o, name: "z₂", hex: Math3D.amberHex))
                let conjugate = Vec3(z1.x, -z1.y, 0)
                root.addChildNode(SB.mark(conjugate, o, name: "共轭 z̄₁",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(z1, conjugate, hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["z₁ = \(fmt(p.a)) + \(fmt(p.b))i，共轭 \(fmt(p.a)) - \(fmt(p.b))i",
                 "除法乘共轭实数化，z·z̄ = |z|²"]
            })
        return d
    }
    private static func mustKnowSpecsPart4() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["mk-complex-locus"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let r = SB.clamp(p.a, 0.6, 3.2)
                let centerX = SB.clamp(p.b, -3, 3) * 0.7
                root.addChildNode(SB.ring(center: Vec3(centerX, 0, 0), radius: r,
                                          hex: Math3D.violetHex, tubeRadius: 0.05))
                root.addChildNode(SB.mark(Vec3(centerX, 0, 0), o, name: "圆心",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.line(Vec3(-4.4, -2.9, 0), Vec3(4.4, -2.9, 0),
                                          hex: Math3D.mintHex, dashed: false,
                                          radius: 0.035))
                root.addChildNode(SB.label("|z−z₀|=r 是圆", Vec3(0, 3.15, 0), o,
                                           hex: Math3D.violetHex))
                root.addChildNode(SB.label("等距轨迹是中垂线", Vec3(0, -3.45, 0), o,
                                           hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                ["轨迹圆半径 r = \(fmt(p.a))，圆心实部 \(fmt(p.b))",
                 "|z − z₀| = r 圆；|z − z₁| = |z − z₂| 中垂线"]
            })
        d["mk-complex-equation"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let point = Vec3(SB.clamp(p.a, -3.5, 3.5) * 0.8,
                                 SB.clamp(p.b, -3.5, 3.5) * 0.8, 0)
                let conjugate = Vec3(point.x, -point.y, 0)
                root.addChildNode(SB.mark(point, o, name: "z", hex: Math3D.cyanHex))
                root.addChildNode(SB.mark(conjugate, o, name: "z̄",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(point, conjugate, hex: Math3D.slateHex))
                root.addChildNode(SB.ring(center: Vec3(0, 0, 0),
                                          radius: max(point.length, 0.4),
                                          hex: Math3D.slateHex, tubeRadius: 0.02))
                root.addChildNode(SB.label("设 z=a+bi 列方程组", Vec3(0, 3.15, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                ["z = \(fmt(p.a)) + \(fmt(p.b))i",
                 "复数方程设 a + bi，实部虚部分别相等列方程组"]
            })
        return d
    }
    static let mustKnowSpecs: [String: SceneSpec] = mustKnowSpecsPart0().merging(mustKnowSpecsPart1()) { a, _ in a }.merging(mustKnowSpecsPart2()) { a, _ in a }.merging(mustKnowSpecsPart3()) { a, _ in a }.merging(mustKnowSpecsPart4()) { a, _ in a }
}

// MARK: - 必考点续：解析8/三角6/数列6/向量6/概率8

extension MathScenesB {
    private static func mustKnowSpecs2Part0() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["mk-geo-slope"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let alpha = SB.clamp(p.a, 0.02, Double.pi - 0.02)
                let dir = Vec3(cos(alpha), sin(alpha), 0)
                root.addChildNode(NodeKit.tube(from: dir * -3.6, to: dir * 3.6,
                                               radius: 0.05, hex: Math3D.cyanHex))
                var arc: [Vec3] = []
                for i in 0...40 {
                    let t = alpha * Double(i) / 40
                    arc.append(Vec3(1.5 * cos(t), 1.5 * sin(t), 0))
                }
                root.addChildNode(NodeKit.polyline(arc, radius: 0.035,
                                                   hex: Math3D.amberHex))
                root.addChildNode(SB.label("倾斜角 α", Vec3(2.0, 0.65, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.value("k=\(abs(cos(alpha)) < 0.05 ? "不存在" : fmt(tan(alpha)))",
                                           Vec3(3.0, 2.9, 0), o))
                return root
            },
            readouts: { p in
                ["倾斜角 " + AngleFormat.readout(name: "α", radians: p.a),
                 abs(cos(p.a)) < 0.05 ? "α = 90° 斜率不存在"
                                      : "斜率 k = tanα ≈ \(fmt(tan(p.a)))"]
            })
        d["mk-geo-parallel-distance"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let k = SB.clamp(p.a, -2.5, 2.5)
                let c = SB.clamp(p.b, -3, 3)
                root.addChildNode(NodeKit.tube(
                    from: Vec3(-4.3, k * -4.3 * 0.45 + 1.1, 0),
                    to: Vec3(4.3, k * 4.3 * 0.45 + 1.1, 0),
                    radius: 0.045, hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.tube(
                    from: Vec3(-4.3, k * -4.3 * 0.45 + c * 0.45, 0),
                    to: Vec3(4.3, k * 4.3 * 0.45 + c * 0.45, 0),
                    radius: 0.045, hex: Math3D.roseHex))
                root.addChildNode(SB.label("l₁", Vec3(3.9, k * 4.3 * 0.45 + 1.55, 0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(SB.label("l₂ 平行", Vec3(3.9, k * 4.3 * 0.45 + c * 0.45 - 0.55, 0),
                                           o, hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(0, 1.1, 0), Vec3(0, c * 0.45, 0),
                                          hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                let distance = abs(1.1 / 0.45 - p.b) / sqrt(p.a * p.a + 1)
                return ["斜率 k = \(fmt(p.a))，平行线距离 ≈ \(fmt(distance))",
                        "平行 k 相等截距不等；垂直 k₁k₂ = -1"]
            })
        d["mk-geo-circle-chord-tangent"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let r = SB.clamp(p.b, 1, 3.1)
                let d = SB.clamp(p.a, 0, r * 0.95)
                let scaledD = d / max(p.b, 0.1) * r
                root.addChildNode(SB.ring(center: Vec3(0, 0, 0), radius: r,
                                          hex: Math3D.cyanHex, tubeRadius: 0.05))
                let half = sqrt(max(r * r - scaledD * scaledD, 0.01))
                root.addChildNode(NodeKit.tube(from: Vec3(-half, scaledD, 0),
                                               to: Vec3(half, scaledD, 0),
                                               radius: 0.05, hex: Math3D.roseHex))
                root.addChildNode(SB.mark(Vec3(0, 0, 0), o, name: "O",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.line(Vec3(0, 0, 0), Vec3(0, scaledD, 0),
                                          hex: Math3D.mintHex))
                root.addChildNode(SB.label("弦心距 d", Vec3(0.85, scaledD / 2, 0), o,
                                           hex: Math3D.mintHex))
                root.addChildNode(NodeKit.tube(from: Vec3(0, 0, 0),
                                               to: Vec3(half, scaledD, 0),
                                               radius: 0.03, hex: Math3D.amberHex))
                root.addChildNode(SB.label("r", Vec3(half / 2, scaledD / 2 + 0.4, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                let chord = p.a < p.b ? 2 * sqrt(p.b * p.b - p.a * p.a) : 0
                return ["弦心距 d = \(fmt(p.a))，半径 r = \(fmt(p.b))，弦长 ≈ \(fmt(chord))",
                        "半弦、弦心距、半径构成直角三角形"]
            })
        d["mk-geo-line-circle"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let r = SB.clamp(p.b, 0.8, 3.0)
                let d = SB.clamp(p.a, 0, 4.2) / max(p.b, 0.1) * r
                root.addChildNode(SB.ring(center: Vec3(0, 0, 0), radius: r,
                                          hex: Math3D.cyanHex, tubeRadius: 0.05))
                root.addChildNode(NodeKit.tube(from: Vec3(-4.4, d, 0),
                                               to: Vec3(4.4, d, 0),
                                               radius: 0.045, hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(0, 0, 0), Vec3(0, d, 0),
                                          hex: Math3D.mintHex))
                let rel = p.a < p.b - 0.02 ? "相交" : (p.a > p.b + 0.02 ? "相离" : "相切")
                root.addChildNode(SB.label(rel, Vec3(3.4, d + 0.55, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                let rel = p.a < p.b - 0.02 ? "相交（两交点）"
                    : (p.a > p.b + 0.02 ? "相离（无交点）" : "相切（一交点）")
                return ["圆心距 d = \(fmt(p.a))，半径 r = \(fmt(p.b))：\(rel)",
                        "几何法比 d 与 r，代数法看判别式"]
            })
        return d
    }
    private static func mustKnowSpecs2Part1() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["mk-geo-two-circles"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let smallR = SB.clamp(p.b, 0.5, 2.2)
                let bigR = SB.clamp(p.c, 0.7, 2.6)
                let d = SB.clamp(p.a, 0, 5.5) * 0.72
                root.addChildNode(SB.ring(center: Vec3(-d / 2, 0, 0), radius: smallR,
                                          hex: Math3D.cyanHex, tubeRadius: 0.05))
                root.addChildNode(SB.ring(center: Vec3(d / 2, 0, 0), radius: bigR,
                                          hex: Math3D.roseHex, tubeRadius: 0.05))
                root.addChildNode(SB.mark(Vec3(-d / 2, 0, 0), o, name: "O₁",
                                          hex: Math3D.cyanHex))
                root.addChildNode(SB.mark(Vec3(d / 2, 0, 0), o, name: "O₂",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(Vec3(-d / 2, 0, 0), Vec3(d / 2, 0, 0),
                                          hex: Math3D.amberHex, dashed: false,
                                          radius: 0.03))
                return root
            },
            readouts: { p in
                let sum = p.b + p.c
                let diff = abs(p.c - p.b)
                let rel = p.a > sum ? "外离" : (abs(p.a - sum) < 0.05 ? "外切"
                    : (p.a > diff ? "相交" : (abs(p.a - diff) < 0.05 ? "内切" : "内含")))
                return ["圆心距 d = \(fmt(p.a))，r = \(fmt(p.b))，R = \(fmt(p.c))：\(rel)",
                        "比较 d 与 R + r、|R − r|"]
            })
        d["mk-geo-symmetry-shortest"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let t = SB.clamp(p.a, -3.5, 3.5)
                root.addChildNode(NodeKit.tube(from: Vec3(-4.4, 0, 0),
                                               to: Vec3(4.4, 0, 0),
                                               radius: 0.05, hex: Math3D.slateHex))
                root.addChildNode(SB.label("镜面（直线）", Vec3(3.2, -0.55, 0), o,
                                           hex: Math3D.slateHex))
                let pointA = Vec3(-2.2, 1.9, 0)
                let pointB = Vec3(2.3, 1.5, 0)
                let mirrorA = Vec3(-2.2, -1.9, 0)
                root.addChildNode(SB.mark(pointA, o, name: "A", hex: Math3D.cyanHex))
                root.addChildNode(SB.mark(pointB, o, name: "B", hex: Math3D.roseHex))
                root.addChildNode(SB.mark(mirrorA, o, name: "A′ 对称点",
                                          hex: Math3D.cyanHex))
                root.addChildNode(SB.line(pointA, mirrorA, hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.tube(from: mirrorA, to: pointB,
                                               radius: 0.035, hex: Math3D.amberHex))
                let movePoint = Vec3(t, 0, 0)
                root.addChildNode(SB.mark(movePoint, o, name: "P", hex: Math3D.mintHex))
                root.addChildNode(NodeKit.tube(from: pointA, to: movePoint,
                                               radius: 0.04, hex: Math3D.mintHex))
                root.addChildNode(NodeKit.tube(from: movePoint, to: pointB,
                                               radius: 0.04, hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                ["动点位置 t = \(fmt(p.a))",
                 "对称化直：PA + PB 最小当 P 在 A′B 与直线交点处"]
            })
        d["mk-geo-locus-equation"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let a = SB.clamp(p.a, 0.4, 2.6)
                root.addChildNode(SB.curve(xFrom: -0.5, xTo: 4.2, hex: Math3D.mintHex) {
                    sqrt(2 * a * max($0 + 0.5, 0))
                })
                root.addChildNode(SB.curve(xFrom: -0.5, xTo: 4.2, hex: Math3D.mintHex) {
                    -sqrt(2 * a * max($0 + 0.5, 0))
                })
                root.addChildNode(SB.mark(Vec3(a / 2 - 0.5, 0, 0), o, name: "定点 F",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.line(Vec3(-a / 2 - 0.5, -3.3, 0),
                                          Vec3(-a / 2 - 0.5, 3.3, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("定直线", Vec3(-a / 2 - 1.2, 2.9, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.label("等距轨迹是抛物线", Vec3(1.6, 3.1, 0), o,
                                           hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                ["定点到定直线距离参数 a = \(fmt(p.a))",
                 "轨迹求法：建系、设点、列式、化简、验范围"]
            })
        d["mk-geo-fixed-midpoint"] = SceneSpec(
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
                let fixed = Vec3(1.0, 0, 0)
                root.addChildNode(NodeKit.tube(
                    from: Vec3(-4.2, k * (-4.2 - fixed.x) * 0.5, 0),
                    to: Vec3(4.2, k * (4.2 - fixed.x) * 0.5, 0),
                    radius: 0.045, hex: Math3D.amberHex))
                root.addChildNode(SB.mark(fixed, o, name: "定点", hex: Math3D.roseHex))
                root.addChildNode(SB.label("弦中点轨迹", Vec3(0, 3.05, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                ["含参直线斜率 k = \(fmt(p.a))",
                 "定点与弦中点：联立韦达，中点坐标消参"]
            })
        return d
    }
    private static func mustKnowSpecs2Part2() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["mk-trig-identity-reduction"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let amplitude = sqrt(p.a * p.a + p.b * p.b)
                root.addChildNode(SB.dualView(hex: Math3D.violetHex) {
                    p.a * sin($0) + p.b * cos($0) + p.c * 0.5
                })
                root.addChildNode(SB.line(Vec3(-4.3, amplitude + p.c * 0.5, 0),
                                          Vec3(4.3, amplitude + p.c * 0.5, 0),
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.value("R=\(fmt(amplitude))", Vec3(3.2, 3.0, 0), o))
                root.addChildNode(SB.label("辅助角合成一个正弦", Vec3(0, -3.1, 0), o,
                                           hex: Math3D.violetHex))
                return root
            },
            readouts: { p in
                let amplitude = sqrt(p.a * p.a + p.b * p.b)
                return ["a = \(fmt(p.a))，b = \(fmt(p.b))，振幅 R = \(fmt(amplitude))",
                        "a·sinx + b·cosx = R·sin(x + φ)，降幂先升角化一"]
            },
            plot: { p in { x in p.a * sin(x) + p.b * cos(x) + p.c } })
        d["mk-sine-graph-five-points"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let amplitude = SB.clamp(p.a, 0.3, 2.8)
                let omega = max(p.b, 0.1)
                let phi = p.c
                let f: (Double) -> Double = { amplitude * sin(omega * $0 + phi) }
                root.addChildNode(SB.dualView(hex: Math3D.violetHex) { f($0) })
                for k in 0..<5 {
                    let x = (Double(k) * Double.pi / 2 - phi) / omega
                    if abs(x) <= 4.2 {
                        root.addChildNode(SB.mark(Vec3(x, f(x), 0), o,
                                                  name: "\(k + 1)",
                                                  hex: Math3D.amberHex,
                                                  radius: 0.09))
                    }
                }
                root.addChildNode(SB.label("五点法", Vec3(0, 3.25, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["A = \(fmt(p.a))，ω = \(fmt(p.b))，φ = \(fmt(p.c))，周期 \(fmt(2 * Double.pi / max(p.b, 0.01)))",
                 "五点：零、峰、零、谷、零，整体代入求 φ"]
            },
            plot: { p in { x in p.a * sin(p.b * x + p.c) } })
        d["mk-side-angle-conversion"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let angleB = SB.clamp(p.b, 12, 140) * Double.pi / 180
                let angleC = SB.clamp(p.c, 12, 140) * Double.pi / 180
                let sideA = SB.clamp(p.a, 2, 10) * 0.55
                let vertexB = Vec3(-sideA / 2, -1.6, 0)
                let vertexC = Vec3(sideA / 2, -1.6, 0)
                let tanB = tan(angleB)
                let tanC = tan(angleC)
                var vertexA = Vec3(0, 1.6, 0)
                if abs(tanB + tanC) > 0.05 {
                    let x = (sideA / 2 * (tanC - tanB)) / (tanB + tanC)
                    let y = -1.6 + tanB * (x + sideA / 2)
                    vertexA = Vec3(SB.clamp(x, -3.5, 3.5),
                                   SB.clamp(y, -0.5, 3.2), 0)
                }
                root.addChildNode(SB.triangle(vertexA, vertexB, vertexC, o))
                root.addChildNode(SB.label("边 a", Vec3(0, -2.15, 0), o,
                                           hex: Math3D.cyanHex))
                return root
            },
            readouts: { p in
                let angleA = 180 - p.b - p.c
                return ["a = \(fmt(p.a))，"
                        + AngleFormat.degreeReadout(name: "B", degrees: p.b) + "，"
                        + AngleFormat.degreeReadout(name: "C", degrees: p.c) + "，"
                        + AngleFormat.degreeReadout(name: "A", degrees: angleA),
                        "边角互化：正弦定理边化角、余弦定理角化边"]
            })
        d["mk-median-angle-bisector"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let vertexA = Vec3(-2.4, 1.7, 0)
                let vertexB = Vec3(-2.8, -1.7, 0)
                let vertexC = Vec3(2.8, -1.7, 0)
                root.addChildNode(SB.triangle(vertexA, vertexB, vertexC, o))
                let midpoint = (vertexB + vertexC) * 0.5
                root.addChildNode(NodeKit.tube(from: vertexA, to: midpoint,
                                               radius: 0.045, hex: Math3D.amberHex))
                root.addChildNode(SB.mark(midpoint, o, name: "中点 M",
                                          hex: Math3D.amberHex))
                let bisectorFoot = vertexB + (vertexC - vertexB)
                    * (SB.clamp(p.b, 2, 9) / max(p.a + p.b, 0.1))
                root.addChildNode(NodeKit.tube(from: vertexA, to: bisectorFoot,
                                               radius: 0.04, hex: Math3D.roseHex))
                root.addChildNode(SB.label("中线", Vec3(-1.5, 0.2, 0), o,
                                           hex: Math3D.amberHex))
                root.addChildNode(SB.label("角平分线", Vec3(0.7, 0.2, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["b = \(fmt(p.a))，c = \(fmt(p.b))，a = \(fmt(p.c))",
                 "中线向量法或倍长；角平分线分对边成比例 c:b"]
            })
        return d
    }
    private static func mustKnowSpecs2Part3() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["mk-triangle-area-extremum"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let angleA = SB.clamp(p.a, 20, 140) * Double.pi / 180
                let sideA = SB.clamp(p.b, 2, 11) * 0.5
                let theta = SB.clamp(p.c, 8, 160) * Double.pi / 180
                let vertexB = Vec3(-sideA / 2, -1.7, 0)
                let vertexC = Vec3(sideA / 2, -1.7, 0)
                // A 在外接圆弧上移动（定角定边）
                let radius = sideA / (2 * sin(angleA))
                let centerY = -1.7 + radius * cos(angleA)
                let vertexA = Vec3(radius * cos(theta),
                                   centerY + radius * sin(theta) * 0.75, 0)
                var arc: [Vec3] = []
                for i in 0...60 {
                    let t = Double(i) / 60 * Double.pi
                    arc.append(Vec3(radius * cos(t),
                                    centerY + radius * sin(t) * 0.75, 0))
                }
                root.addChildNode(NodeKit.polyline(arc, radius: 0.025,
                                                   hex: Math3D.slateHex, emissive: 0.25))
                root.addChildNode(SB.triangle(vertexA, vertexB, vertexC, o))
                root.addChildNode(SB.label("定角定边·面积最值", Vec3(0, 3.25, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                [AngleFormat.degreeReadout(name: "A", degrees: p.a)
                    + "，a = \(fmt(p.b))，位置参数 "
                    + AngleFormat.degreeReadout(name: "θ", degrees: p.c),
                 "面积最值：余弦定理 + 基本不等式，b = c 时取等"]
            })
        d["mk-triangle-solutions-count"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let angleA = SB.clamp(p.a, 12, 140) * Double.pi / 180
                let sideB = SB.clamp(p.b, 2, 11) * 0.48
                let sideA = SB.clamp(p.c, 1, 12) * 0.48
                let vertexA = Vec3(-2.7, -1.6, 0)
                let vertexC = vertexA + Vec3(sideB * cos(angleA),
                                             sideB * sin(angleA), 0)
                root.addChildNode(NodeKit.tube(from: vertexA,
                                               to: vertexA + Vec3(6.2, 0, 0),
                                               radius: 0.04, hex: Math3D.slateHex))
                root.addChildNode(NodeKit.tube(from: vertexA, to: vertexC,
                                               radius: 0.045, hex: Math3D.cyanHex))
                root.addChildNode(SB.mark(vertexA, o, name: "A", hex: Math3D.whiteHex))
                root.addChildNode(SB.mark(vertexC, o, name: "C", hex: Math3D.cyanHex))
                root.addChildNode(SB.ring(center: vertexC, radius: sideA,
                                          hex: Math3D.roseHex, tubeRadius: 0.035))
                root.addChildNode(SB.label("圆与射线交点个数", Vec3(0.4, 3.1, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                let height = p.b * sin(p.a * Double.pi / 180)
                let count = p.c < height - 0.02 ? 0
                    : (abs(p.c - height) < 0.05 ? 1 : (p.c < p.b ? 2 : 1))
                return [AngleFormat.degreeReadout(name: "A", degrees: p.a)
                        + "，b = \(fmt(p.b))，a = \(fmt(p.c))，高 h ≈ \(fmt(height))",
                        "解的个数 \(count)：比较 a 与 h、b"]
            })
        d["mk-seq-recurrence-methods"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.c.rounded(), 2, 12))
                var value = 1.0
                var values: [Double] = [value]
                for _ in 1..<n {
                    value = p.a * value + p.b
                    values.append(value)
                }
                let maxAbs = max(values.map { abs($0) }.max() ?? 1, 1)
                let heights = values.map { abs($0) / maxAbs * 4.4 }
                root.addChildNode(SB.bars(heights, hex: Math3D.mintHex))
                root.addChildNode(SB.label("递推柱状生成", Vec3(0, 3.2, 0), o,
                                           hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                ["递推系数 p = \(fmt(p.a))，常数 q = \(fmt(p.b))，项数 \(Int(SB.clamp(p.c.rounded(), 1, 12)))",
                 "构造法：aₙ₊₁ + λ = p(aₙ + λ)，λ = \\frac{q}{p−1}"]
            })
        d["mk-seq-staggered-subtraction"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.b.rounded(), 2, 10))
                var heights: [Double] = []
                var shifted: [Double] = []
                for k in 1...n {
                    let term = (1 + Double(k - 1) * p.c) * pow(p.a, Double(k - 1))
                    heights.append(term)
                    shifted.append(term * p.a)
                }
                let maxValue = max((heights + shifted).max() ?? 1, 1)
                root.addChildNode(SB.bars(heights.map { $0 / maxValue * 4.2 },
                                          hex: Math3D.cyanHex))
                let back = SB.bars(shifted.map { $0 / maxValue * 4.2 },
                                   hex: Math3D.roseHex)
                back.position = Vec3(0.55, 0, -1.4).scn
                root.addChildNode(back)
                root.addChildNode(SB.label("S 与 qS 错位对齐", Vec3(0, 3.2, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["公比 q = \(fmt(p.a))，项数 \(Int(SB.clamp(p.b.rounded(), 1, 10)))，公差 d = \(fmt(p.c))",
                 "错位相减：S − qS 化为等比求和"]
            })
        return d
    }
    private static func mustKnowSpecs2Part4() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["mk-seq-telescoping"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.a.rounded(), 2, 14))
                let gap = max(Int(p.b.rounded()), 1)
                var heights: [Double] = []
                for k in 1...n {
                    heights.append(1.0 / Double(k * (k + gap)))
                }
                let maxValue = heights.max() ?? 1
                root.addChildNode(SB.bars(heights.map { $0 / maxValue * 4.2 },
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.label("裂项相消·中间抵消", Vec3(0, 3.2, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                let n = Int(SB.clamp(p.a.rounded(), 1, 15))
                let gap = max(p.b, 1)
                var sum = 0.0
                for k in 1...n {
                    sum += 1.0 / (Double(k) * (Double(k) + gap))
                }
                return ["n = \(n)，间隔 k = \(fmt(p.b))，和 ≈ \(fmt(sum))",
                        "裂项 \\frac{1}{n(n+k)} = \\frac{1}{k}(\\frac{1}{n} - \\frac{1}{n+k})"]
            })
        d["mk-seq-grouping-pairing"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.a.rounded(), 2, 18))
                var heights: [Double] = []
                for k in 1...n {
                    heights.append(Double(k) * p.b)
                }
                let maxValue = heights.max() ?? 1
                root.addChildNode(SB.bars(heights.map { $0 / maxValue * 4.2 },
                                          hex: Math3D.cyanHex))
                root.addChildNode(SB.label("分组并项配对", Vec3(0, 3.2, 0), o,
                                           hex: Math3D.cyanHex))
                return root
            },
            readouts: { p in
                ["项数 n = \(Int(SB.clamp(p.a.rounded(), 1, 20)))，公差 d = \(fmt(p.b))",
                 "分组求和拆等差等比；并项看相邻两项和是否成规律"]
            })
        d["mk-seq-monotonic-extremum"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.b.rounded(), 4, 20))
                let axis = SB.clamp(p.a, 1.5, 11)
                var pts: [Vec3] = []
                for k in 1...n {
                    let x = -3.8 + 7.6 * Double(k - 1) / Double(max(n - 1, 1))
                    let y = -(Double(k) - axis) * (Double(k) - axis) * 0.09 + 2.4
                    pts.append(Vec3(x, y, 0))
                }
                root.addChildNode(SB.dots(pts, hex: Math3D.roseHex, connect: true))
                let peakIndex = Int(axis.rounded()) - 1
                if peakIndex >= 0 && peakIndex < pts.count {
                    root.addChildNode(SB.mark(pts[peakIndex], o, name: "最大项",
                                              hex: Math3D.amberHex))
                }
                root.addChildNode(SB.label("二次型通项看对称轴", Vec3(0, 3.25, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["对称轴位置 t = \(fmt(p.a))，最大项在 n ≈ \(fmt(p.a.rounded()))",
                 "数列单调最值：作差或看通项函数对称轴（n 取整数）"]
            })
        d["mk-seq-scaling"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.a.rounded(), 2, 18))
                var partial = 0.0
                var bound = 0.0
                var pts: [Vec3] = []
                var boundPts: [Vec3] = []
                for k in 1...n {
                    partial += 1.0 / Double(k * k)
                    bound += k == 1 ? 1 : 1.0 / Double(k * (k - 1))
                    let x = -3.8 + 7.6 * Double(k - 1) / Double(max(n - 1, 1))
                    pts.append(Vec3(x, partial * 2.4 - 2.0, 0))
                    boundPts.append(Vec3(x, min(bound, 2.1) * 2.4 - 2.0, 0.4))
                }
                root.addChildNode(SB.dots(pts, hex: Math3D.cyanHex, connect: true))
                root.addChildNode(SB.dots(boundPts, hex: Math3D.roseHex, connect: true))
                root.addChildNode(SB.label("原和在放缩上界下方", Vec3(0, 3.2, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["项数 n = \(Int(SB.clamp(p.a.rounded(), 1, 20)))，起始项 m = \(fmt(p.b))",
                 "数列放缩：前几项保留，其余裂项放缩求上界"]
            })
        return d
    }
    private static func mustKnowSpecs2Part5() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["mk-vec-collinear-coeff"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let pointA = Vec3(-2.8, -1.4, 0)
                let pointB = Vec3(2.8, 1.2, 0)
                let t = SB.clamp(p.a, -0.4, 1.4)
                let pointP = pointA + (pointB - pointA) * t
                    + Vec3(0, (p.b - 0.6) * 1.6, 0)
                root.addChildNode(NodeKit.tube(from: pointA, to: pointB,
                                               radius: 0.04, hex: Math3D.slateHex))
                root.addChildNode(SB.mark(pointA, o, name: "A", hex: Math3D.cyanHex))
                root.addChildNode(SB.mark(pointB, o, name: "B", hex: Math3D.cyanHex))
                root.addChildNode(SB.mark(pointP, o, name: "P", hex: Math3D.roseHex))
                root.addChildNode(NodeKit.arrow(from: Vec3(0, -2.6, 0), to: pointP,
                                                hex: Math3D.amberHex))
                root.addChildNode(SB.label("系数和 = 1 共线", Vec3(0, 2.9, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["位置参数 t = \(fmt(p.a))，系数 x = \(fmt(p.b))",
                 "P 在直线 AB 上当且仅当 OP = x·OA + y·OB 且 x + y = 1"]
            })
        d["mk-vec-equal-sum-line"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let pointA = Vec3(-2.6, -1.8, 0)
                let pointB = Vec3(2.6, -1.8, 0)
                let k = SB.clamp(p.a, 0.1, 1.9)
                let t = SB.clamp(p.b, -0.4, 1.4)
                root.addChildNode(NodeKit.arrow(from: Vec3(0, -1.8, 0), to: pointA,
                                                hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.arrow(from: Vec3(0, -1.8, 0), to: pointB,
                                                hex: Math3D.amberHex))
                // 等和线：与 AB 平行的一族线
                for level in [0.5, 1.0, 1.5] {
                    let y = -1.8 + level * 1.7
                    let isCurrent = abs(level - k) < 0.3
                    root.addChildNode(NodeKit.tube(
                        from: Vec3(-3.4, y, 0), to: Vec3(3.4, y, 0),
                        radius: isCurrent ? 0.05 : 0.025,
                        hex: isCurrent ? Math3D.roseHex : Math3D.slateHex,
                        emissive: isCurrent ? 0.6 : 0.2))
                }
                let pointP = Vec3(-2.6 + 5.2 * t, -1.8 + k * 1.7, 0)
                root.addChildNode(SB.mark(pointP, o, name: "P", hex: Math3D.roseHex))
                root.addChildNode(SB.label("等和线", Vec3(3.0, -1.8 + k * 1.7 + 0.5, 0),
                                           o, hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["系数和 k = \(fmt(p.a))，位置 t = \(fmt(p.b))",
                 "等和线与 AB 平行，离原点越远系数和越大"]
            })
        d["mk-vec-polarization"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let theta = SB.clamp(p.a, 10, 170) * Double.pi / 180
                let r = SB.clamp(p.b, 1, 4.5) * 0.72
                let aEnd = Vec3(3.0, 0.3, 0)
                let bEnd = Vec3(r * cos(theta), r * sin(theta) + 0.3, 0)
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0.3, 0), to: aEnd,
                                                hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0.3, 0), to: bEnd,
                                                hex: Math3D.amberHex))
                root.addChildNode(SB.line(aEnd, bEnd, hex: Math3D.roseHex,
                                          dashed: false, radius: 0.035))
                root.addChildNode(SB.label("a-b", (aEnd + bEnd) * 0.5 + Vec3(0.5, 0.3, 0),
                                           o, hex: Math3D.roseHex))
                root.addChildNode(SB.label("极化恒等式", Vec3(0, -2.6, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                ["夹角 " + AngleFormat.degreeReadout(name: "θ", degrees: p.a)
                    + "，|b| = \(fmt(p.b))",
                 "a·b = \\frac{1}{4}(|a+b|² − |a−b|²)，数量积化模长"]
            })
        d["mk-vec-projection-dot"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let theta = SB.clamp(p.a, 0, 180) * Double.pi / 180
                let r = SB.clamp(p.b, 1, 5) * 0.68
                let bEnd = Vec3(3.2, -0.6, 0)
                let aEnd = Vec3(r * cos(theta), r * sin(theta) - 0.6, 0)
                root.addChildNode(NodeKit.arrow(from: Vec3(0, -0.6, 0), to: bEnd,
                                                hex: Math3D.amberHex))
                root.addChildNode(NodeKit.arrow(from: Vec3(0, -0.6, 0), to: aEnd,
                                                hex: Math3D.cyanHex))
                root.addChildNode(SB.label("a", aEnd + Vec3(0.4, 0.25, 0), o,
                                           hex: Math3D.cyanHex))
                root.addChildNode(SB.label("b", bEnd + Vec3(0.4, 0.1, 0), o,
                                           hex: Math3D.amberHex))
                let projX = r * cos(theta)
                root.addChildNode(SB.line(aEnd, Vec3(projX, -0.6, 0),
                                          hex: Math3D.roseHex))
                root.addChildNode(NodeKit.tube(from: Vec3(0, -0.6, 0),
                                               to: Vec3(projX, -0.6, 0),
                                               radius: 0.07, hex: Math3D.mintHex,
                                               emissive: 0.6))
                root.addChildNode(SB.label("投影", Vec3(projX / 2, -1.25, 0), o,
                                           hex: Math3D.mintHex))
                return root
            },
            readouts: { p in
                [AngleFormat.degreeReadout(name: "θ", degrees: p.a)
                    + "，|a| = \(fmt(p.b))，投影长 ≈ \(fmt(p.b * cos(p.a * Double.pi / 180)))",
                 "投影是数量可正可负，投影向量再乘单位向量"]
            })
        return d
    }
    private static func mustKnowSpecs2Part6() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["mk-vec-centroid-median"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let scaleX = SB.clamp(p.b, 0.5, 1.8)
                let vertexA = Vec3(-2.4 * scaleX, 1.9, 0)
                let vertexB = Vec3(-2.8 * scaleX, -1.7, 0)
                let vertexC = Vec3(2.8 * scaleX, -1.7, 0)
                root.addChildNode(SB.triangle(vertexA, vertexB, vertexC, o))
                let midpoint = (vertexB + vertexC) * 0.5
                root.addChildNode(NodeKit.tube(from: vertexA, to: midpoint,
                                               radius: 0.045, hex: Math3D.amberHex))
                let t = SB.clamp(p.a, 0, 1)
                let point = vertexA + (midpoint - vertexA) * t
                root.addChildNode(SB.mark(point, o,
                                          name: abs(t - 2.0 / 3.0) < 0.05
                                              ? "重心 G" : "P",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.label("中线", Vec3(-1.6, 0.1, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["位置参数 t = \(fmt(p.a))（重心处为 \\frac{2}{3}）",
                 "重心向量 OG = \\frac{1}{3}(OA + OB + OC)"]
            })
        d["mk-vec-angle-modulus-range"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let theta = SB.clamp(p.a, 5, 175) * Double.pi / 180
                let r = SB.clamp(p.b, 1, 5) * 0.66
                let aEnd = Vec3(3.0, 0.2, 0)
                let bEnd = Vec3(r * cos(theta), r * sin(theta) + 0.2, 0)
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0.2, 0), to: aEnd,
                                                hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.arrow(from: Vec3(0, 0.2, 0), to: bEnd,
                                                hex: Math3D.amberHex))
                root.addChildNode(SB.ring(center: Vec3(0, 0.2, 0), radius: r,
                                          hex: Math3D.slateHex, tubeRadius: 0.02))
                root.addChildNode(SB.label("模长范围看圆", Vec3(0, -2.7, 0), o,
                                           hex: Math3D.slateHex))
                return root
            },
            readouts: { p in
                [AngleFormat.degreeReadout(name: "θ", degrees: p.a)
                    + "，|b| = \(fmt(p.b))",
                 "夹角范围先看数量积符号，模长范围用三角不等式"]
            })
        d["mk-count-bundle-insert-partition"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.a.rounded(), 4, 8))
                for i in 0..<n {
                    let x = -3.5 + 7.0 * Double(i) / Double(max(n - 1, 1))
                    let isSpecial = i == 1 || i == n - 2
                    root.addChildNode(NodeKit.sphere(
                        at: Vec3(x, 0.6, 0), radius: 0.34,
                        hex: isSpecial ? Math3D.roseHex : Math3D.cyanHex))
                    if i < n - 1 {
                        let gapX = x + 7.0 / Double(max(n - 1, 1)) / 2
                        root.addChildNode(SB.mark(Vec3(gapX, -0.7, 0), o,
                                                  hex: Math3D.amberHex, radius: 0.1))
                    }
                }
                root.addChildNode(SB.label("捆绑相邻·插空不相邻·隔板分组",
                                           Vec3(0, 2.2, 0), o, hex: Math3D.slateHex))
                root.addChildNode(SB.label("空位", Vec3(0, -1.5, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["总人数 n = \(Int(SB.clamp(p.a.rounded(), 1, 8)))，不相邻 k = \(fmt(p.b))",
                 "相邻捆绑成一元，不相邻先排其余再插空，同物分组隔板"]
            })
        d["mk-binomial-term-coeff"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.a.rounded(), 2, 12))
                var coeffs: [Double] = []
                var coeff = 1.0
                for k in 0...n {
                    if k > 0 {
                        coeff = coeff * Double(n - k + 1) / Double(k)
                            * SB.clamp(p.b, 0.5, 3)
                    }
                    coeffs.append(coeff)
                }
                let maxCoeff = coeffs.max() ?? 1
                let maxIndex = coeffs.firstIndex(of: maxCoeff) ?? 0
                root.addChildNode(SB.bars(coeffs.map { $0 / maxCoeff * 4.5 },
                                          hex: Math3D.violetHex,
                                          highlight: maxIndex))
                root.addChildNode(SB.label("系数最大项", Vec3(0, 3.2, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["指数 n = \(Int(SB.clamp(p.a.rounded(), 1, 12)))，系数 c = \(fmt(p.b))",
                 "通项 T = C(n,k)(cx)ᵏ，系数与二项式系数别混"]
            })
        return d
    }
    private static func mustKnowSpecs2Part7() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["mk-conditional-total-bayes"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let probA = SB.clamp(p.a, 0.05, 0.95)
                // 概率树：根 -> A/非A -> 结果
                let rootPoint = Vec3(-3.6, 0, 0)
                let pointA = Vec3(-0.6, 1.7, 0)
                let pointNotA = Vec3(-0.6, -1.7, 0)
                root.addChildNode(SB.mark(rootPoint, o, name: "起点",
                                          hex: Math3D.whiteHex))
                root.addChildNode(SB.mark(pointA, o, name: "A", hex: Math3D.cyanHex))
                root.addChildNode(SB.mark(pointNotA, o, name: "非A",
                                          hex: Math3D.roseHex))
                root.addChildNode(SB.line(rootPoint, pointA, hex: Math3D.cyanHex,
                                          dashed: false, radius: 0.04))
                root.addChildNode(SB.line(rootPoint, pointNotA, hex: Math3D.roseHex,
                                          dashed: false, radius: 0.04))
                for (parent, hex) in [(pointA, Math3D.cyanHex),
                                      (pointNotA, Math3D.roseHex)] {
                    for dy in [0.85, -0.85] {
                        let leaf = Vec3(2.6, parent.y + dy, 0)
                        root.addChildNode(SB.line(parent, leaf, hex: hex,
                                                  dashed: false, radius: 0.03))
                        root.addChildNode(SB.mark(leaf, o,
                                                  name: dy > 0 ? "发生" : "不发生",
                                                  hex: hex, radius: 0.09))
                    }
                }
                root.addChildNode(SB.value("P(A)=\(fmt(probA))", Vec3(-2.1, 1.35, 0), o))
                return root
            },
            readouts: { p in
                let total = p.a * p.b + (1 - p.a) * p.c
                let posterior = total > 0 ? p.a * p.b / total : 0
                return ["P(A) = \(fmt(p.a))，全概率 ≈ \(fmt(total))",
                        "贝叶斯后验 P(A|发生) ≈ \(fmt(posterior))"]
            })
        d["mk-binomial-distribution"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let n = Int(SB.clamp(p.a.rounded(), 2, 20))
                let probs = binomialProbs(n: n, p: SB.clamp(p.b, 0.02, 0.98))
                let maxProb = probs.max() ?? 1
                root.addChildNode(SB.bars(probs.map { $0 / maxProb * 4.6 },
                                          hex: Math3D.cyanHex,
                                          highlight: Int((Double(n) * p.b).rounded())))
                root.addChildNode(SB.label("独立重复试验", Vec3(0, 3.2, 0), o,
                                           hex: Math3D.cyanHex))
                return root
            },
            readouts: { p in
                let n = Int(SB.clamp(p.a.rounded(), 1, 20))
                return ["n = \(n)，p = \(fmt(p.b))，E = \(fmt(Double(n) * p.b))，D = \(fmt(Double(n) * p.b * (1 - p.b)))",
                        "二项分布：独立重复、每次概率不变"]
            })
        d["mk-hypergeometric"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let total = Int(SB.clamp(p.a.rounded(), 6, 24))
                let bad = Int(SB.clamp(p.b.rounded(), 1, Double(total - 1)))
                for i in 0..<total {
                    let x = -3.6 + 7.2 * Double(i % 8) / 7
                    let y = 1.9 - Double(i / 8) * 1.5
                    root.addChildNode(NodeKit.sphere(
                        at: Vec3(x, y, 0), radius: 0.3,
                        hex: i < bad ? Math3D.roseHex : Math3D.cyanHex))
                }
                root.addChildNode(SB.label("不放回抽取", Vec3(0, 3.05, 0), o,
                                           hex: Math3D.roseHex))
                root.addChildNode(SB.value("抽 \(fmt(p.c)) 件", Vec3(0, -2.7, 0), o))
                return root
            },
            readouts: { p in
                ["总体 N = \(fmt(p.a))，次品 M = \(fmt(p.b))，抽 n = \(fmt(p.c))",
                 "超几何不放回，期望 E = n·\\frac{M}{N} = \(fmt(p.c * p.b / max(p.a, 1)))"]
            })
        d["mk-expectation-variance"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let probs = binomialProbs(n: 10, p: 0.4)
                let maxProb = probs.max() ?? 1
                root.addChildNode(SB.bars(probs.map { $0 / maxProb * 3.6 },
                                          hex: Math3D.slateHex, xSpan: 3.6))
                let transformed = SB.bars(probs.map { $0 / maxProb * 3.6 },
                                          hex: Math3D.amberHex, xSpan: 3.6)
                transformed.position = Vec3(2.2, 0.5, -0.8).scn
                transformed.scale = SCNVector3(Float(SB.clamp(abs(p.a), 0.4, 1.6)),
                                               1, 1)
                root.addChildNode(transformed)
                root.addChildNode(SB.label("Y = aX + b", Vec3(2.2, 3.1, 0), o,
                                           hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["a = \(fmt(p.a))，b = \(fmt(p.b))",
                 "E(aX + b) = aE(X) + b，D(aX + b) = a²D(X)"]
            })
        return d
    }
    private static func mustKnowSpecs2Part8() -> [String: SceneSpec] {
        var d: [String: SceneSpec] = [:]
        d["mk-normal-3sigma"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let sigma = SB.clamp(p.b / 15, 0.35, 1.8)
                let k = SB.clamp(p.c, 1, 3)
                let density: (Double) -> Double = { x in
                    let z = x / sigma
                    return 2.6 / sigma * exp(-0.5 * z * z) - 1.3
                }
                root.addChildNode(SB.dualView(hex: Math3D.violetHex) { density($0) })
                for sign in [-1.0, 1.0] {
                    let x = sign * k * sigma
                    root.addChildNode(SB.line(Vec3(x, -1.3, 0), Vec3(x, density(x), 0),
                                              hex: Math3D.amberHex))
                }
                let prob = k < 1.5 ? 0.6827 : (k < 2.5 ? 0.9545 : 0.9973)
                root.addChildNode(SB.label("μ±\(fmt(k))σ 约\(fmt(prob * 100))%",
                                           Vec3(0, 3.05, 0), o, hex: Math3D.amberHex))
                return root
            },
            readouts: { p in
                ["μ = \(fmt(p.a))，σ = \(fmt(p.b))，k = \(fmt(p.c))",
                 "3σ 原则：落在 μ±3σ 外概率约 0.27%"]
            })
        d["mk-regression-independence"] = SceneSpec(
            build: { p, o in
                let root = SCNNode()
                let slope = SB.clamp(p.a, -2, 2.5)
                let r = SB.clamp(p.b, -1, 1)
                var pts: [Vec3] = []
                for i in 0..<26 {
                    let x = -3.6 + 7.2 * Double(i) / 25
                    let noise = sin(Double(i) * 12.9898) * (1 - abs(r)) * 1.7
                    pts.append(Vec3(x, slope * x * 0.42 + noise, 0))
                }
                root.addChildNode(SB.dots(pts, hex: Math3D.cyanHex))
                root.addChildNode(NodeKit.tube(
                    from: Vec3(-4.1, slope * -4.1 * 0.42, 0.25),
                    to: Vec3(4.1, slope * 4.1 * 0.42, 0.25),
                    radius: 0.045, hex: Math3D.roseHex))
                root.addChildNode(SB.mark(Vec3(0, 0, 0.25), o, name: "样本中心",
                                          hex: Math3D.amberHex))
                root.addChildNode(SB.label("回归直线过样本中心", Vec3(0, 3.1, 0), o,
                                           hex: Math3D.roseHex))
                return root
            },
            readouts: { p in
                ["回归系数 b = \(fmt(p.a))，相关系数 r = \(fmt(p.b))",
                 "|r| 越接近 1 线性相关越强；独立性检验看卡方统计量"]
            })
        return d
    }
    static let mustKnowSpecs2: [String: SceneSpec] = mustKnowSpecs2Part0().merging(mustKnowSpecs2Part1()) { a, _ in a }.merging(mustKnowSpecs2Part2()) { a, _ in a }.merging(mustKnowSpecs2Part3()) { a, _ in a }.merging(mustKnowSpecs2Part4()) { a, _ in a }.merging(mustKnowSpecs2Part5()) { a, _ in a }.merging(mustKnowSpecs2Part6()) { a, _ in a }.merging(mustKnowSpecs2Part7()) { a, _ in a }.merging(mustKnowSpecs2Part8()) { a, _ in a }
}
