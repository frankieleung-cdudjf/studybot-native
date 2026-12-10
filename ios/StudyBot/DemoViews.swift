// StudyBot v9 — 图形演示：100 个数据模型 + 4 个内置模型（正弦/平抛/弹性碰撞/原电池）。
// 点一行在该行下方内联展开详情（紧贴该行，不跳页面底部）。
// 函数图用 Swift Charts（含零点/极值标注、渐近线断开）；其余用 SwiftUI Canvas 动态画布，
// 通用渲染器 + 参数滑杆，绝不只显示静态小球。

import SwiftUI
import Charts

struct DemosView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query = ""
    @State private var subjectFilter = "全部"
    @State private var gradeFilter = "全部"
    @State private var expandedId: String?

    var subjects: [String] {
        ["全部"] + store.subjectOrder.map { store.subjectName($0) }
    }

    var grades: [String] {
        var g = ["全部"]
        g += Array(Set(store.demos.compactMap { $0.grade })).sorted()
        return g
    }

    var filtered: [DemoModel] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return store.demos.filter { m in
            if subjectFilter != "全部" && store.subjectName(m.subject) != subjectFilter { return false }
            if gradeFilter != "全部" && m.grade != gradeFilter { return false }
            guard !q.isEmpty else { return true }
            return m.name.contains(q) || (m.kw ?? "").contains(q) || (m.desc ?? "").contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    TextField("搜索模型，例如：正弦、平抛、原电池", text: $query)
                        .textFieldStyle(.roundedBorder)
                        .frame(minHeight: 44)
                    HStack(spacing: 8) {
                        Picker("学科", selection: $subjectFilter) {
                            ForEach(subjects, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        Picker("年级", selection: $gradeFilter) {
                            ForEach(grades, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        Spacer()
                        Text("\(filtered.count) 个模型").font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .padding()
                List {
                    if filtered.isEmpty {
                        EmptyStateView(text: "没有找到相关模型", systemImage: "waveform.path.ecg")
                    }
                    ForEach(filtered) { model in
                        VStack(alignment: .leading, spacing: 0) {
                            Button {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                    expandedId = (expandedId == model.id) ? nil : model.id
                                }
                            } label: {
                                HStack(alignment: .top, spacing: 10) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(model.name).font(.headline)
                                        Text("\(store.subjectName(model.subject)) · \(model.grade ?? "") · \(model.kind)")
                                            .font(.caption).foregroundStyle(.secondary)
                                        if let desc = model.desc {
                                            Text(desc).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                                        }
                                    }
                                    Spacer()
                                    Image(systemName: expandedId == model.id ? "chevron.up" : "chevron.down")
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 8)
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if expandedId == model.id {
                                DemoDetailView(model: model)
                                    .padding(.bottom, 12)
                            }
                        }
                        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("图形演示")
        }
    }
}

// MARK: - 模型详情（参数滑杆 + 动态画布 + 读数）

struct DemoDetailView: View {
    var model: DemoModel
    @State private var params: [String: Double] = [:]
    @State private var phase: Double = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let formula = model.formula {
                Text(formula)
                    .font(.system(.subheadline, design: .monospaced))
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.blue.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            if let point = model.point {
                Text(point).font(.footnote).foregroundStyle(.secondary)
            }
            // 参数滑杆
            ForEach(model.params, id: \.k) { p in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(p.label).font(.subheadline)
                        Spacer()
                        Text(formatNumber(params[p.k] ?? p.def)).font(.subheadline.monospacedDigit())
                    }
                    Slider(value: Binding(
                        get: { params[p.k] ?? p.def },
                        set: { params[p.k] = $0 }
                    ), in: p.min...p.max, step: p.step)
                    .frame(minHeight: 44)
                }
            }
            // 按 kind 分发渲染器
            DemoCanvasView(model: model, params: currentParams, phase: $phase)
                .frame(maxWidth: .infinity)
            // 阶段型模型（diagram）的阶段说明
            if let phases = model.data.phases, !phases.isEmpty {
                let idx = min(max(Int(phase), 0), phases.count - 1)
                Text("当前：\(phases[idx])").font(.subheadline)
                if let readout = model.data.readout {
                    Text(readout.replacingOccurrences(of: "{{phaseName}}", with: phases[idx]))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onAppear {
            var initial: [String: Double] = [:]
            for p in model.params { initial[p.k] = p.def }
            params = initial
            phase = Double(model.params.first(where: { $0.k == "phase" })?.def ?? 0)
        }
    }

    private var currentParams: [String: Double] {
        var out: [String: Double] = [:]
        for p in model.params { out[p.k] = params[p.k] ?? p.def }
        // 函数表达式用小写参数名（A/w/p/k 等按表达式原样）
        return out
    }
}

struct DemoCanvasView: View {
    var model: DemoModel
    var params: [String: Double]
    @Binding var phase: Double

    var body: some View {
        Group {
            switch model.kind {
            case "func":
                FunctionChartView(model: model, params: params)
            case "conic":
                ConicCanvasView(model: model, params: params)
            case "solid":
                SolidCanvasView(model: model, params: params)
            case "vector":
                VectorCanvasView(model: model, params: params)
            case "chart":
                ChartCanvasView(model: model, params: params)
            case "diagram":
                PhaseCanvasView(model: model, phase: $phase)
            case "mol", "reaction":
                MoleculeCanvasView(model: model, params: params)
            case "phys", "sim":
                PhysSimView(model: model, params: params)
            default:
                GenericCanvasView(model: model, params: params)
            }
        }
    }
}

// MARK: - 函数图（Swift Charts：零点 / 极值标注，渐近线断开）

struct FunctionChartView: View {
    var model: DemoModel
    var params: [String: Double]

    /// 表达式参数名映射：JSON 参数 k 为 A/w/p/k 等，表达式直接用这些名。
    var exprParams: [String: Double] {
        var out: [String: Double] = [:]
        for p in model.params { out[p.k] = params[p.k] ?? p.def }
        // 兼容 a/b/c/d 小写名
        for key in ["a", "b", "c", "d"] {
            if out[key] == nil, let v = params[key] { out[key] = v }
        }
        return out
    }

    var body: some View {
        let expr = model.data.expr ?? "x"
        let segments = sampleFunction(expr: expr, params: exprParams)
        let features = functionFeatures(segments: segments)
        VStack(alignment: .leading, spacing: 8) {
            Chart {
                RuleMark(y: .value("0", 0)).foregroundStyle(Color.secondary.opacity(0.5))
                RuleMark(x: .value("0", 0)).foregroundStyle(Color.secondary.opacity(0.5))
ForEach(segments.indices, id: \.self) { idx in
ForEach(segments[idx]) { pt in
LineMark(x: .value("x", pt.x), y: .value("y", pt.y))
.interpolationMethod(.catmullRom)
}
}
                ForEach(features.zeros, id: \.self) { z in
                    PointMark(x: .value("零点", z), y: .value("y", 0))
                        .foregroundStyle(.green)
                        .symbolSize(60)
                }
ForEach(features.extrema) { e in
                    PointMark(x: .value("极值", e.x), y: .value("y", e.y))
                        .foregroundStyle(.orange)
                        .symbolSize(60)
                }
            }
            .chartXScale(domain: -10...10)
            .chartYScale(domain: -12...12)
            .chartXAxisLabel("x")
            .chartYAxisLabel("y")
            .frame(height: 240)
            Text("零点：\(features.zeros.map { formatNumber($0) }.joined(separator: "、").isEmpty ? "—" : features.zeros.map { formatNumber($0) }.joined(separator: "、"))")
                .font(.footnote).foregroundStyle(.secondary)
            Text("极值点：\(features.extrema.map { "(\(formatNumber($0.x)), \(formatNumber($0.y)))" }.joined(separator: "、").isEmpty ? "—" : features.extrema.map { "(\(formatNumber($0.x)), \(formatNumber($0.y)))" }.joined(separator: "、"))")
                .font(.footnote).foregroundStyle(.secondary)
            Text("绿色点为零点，橙色点为极值点；渐近线处曲线自动断开（虚线为坐标轴）。")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }
}

// MARK: - 圆锥曲线 / 立体几何 / 向量 / 统计图（Canvas）

struct ConicCanvasView: View {
    var model: DemoModel
    var params: [String: Double]

    var body: some View {
        let p = params["p"] ?? 1
        let r = params["r"] ?? 3
        let d = params["d"] ?? 1
        let k = params["k"] ?? 1
        VStack(alignment: .leading, spacing: 6) {
            Canvas { ctx, size in
                drawAxes(&ctx, size: size)
                let cx = size.width / 2, cy = size.height / 2
                let scale: CGFloat = 22
                if model.data.type == "parabola" {
                    var path = Path()
                    var started = false
                    for i in 0...120 {
                        let t = -6.0 + Double(i) * 0.1
                        // y² = 2px（向右开口示意；向下/向左由参数方向近似）
                        let y = t
                        let x = (t * t) / (2 * max(p, 0.1))
                        let pt = CGPoint(x: cx + CGFloat(x) * scale, y: cy - CGFloat(y) * scale)
                        if !started { path.move(to: pt); started = true } else { path.addLine(to: pt) }
                    }
                    ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                    ctx.draw(Text("y² = 2px，p = \(formatNumber(p))").font(.caption), at: CGPoint(x: cx, y: 16))
                    ctx.draw(Text("焦点 (p/2, 0)").font(.caption), at: CGPoint(x: cx + CGFloat(p / 2) * scale, y: cy + 16))
                } else {
                    // 圆 + 直线位置关系 / 弦长 / 切线
                    let circle = Path(ellipseIn: CGRect(x: cx - CGFloat(r) * scale, y: cy - CGFloat(r) * scale,
                                                        width: CGFloat(r) * 2 * scale, height: CGFloat(r) * 2 * scale))
                    ctx.stroke(circle, with: .color(.blue), lineWidth: 2)
                    let lineY = cy - CGFloat(d) * scale
                    var line = Path()
                    line.move(to: CGPoint(x: 8, y: lineY))
                    line.addLine(to: CGPoint(x: size.width - 8, y: lineY))
                    ctx.stroke(line, with: .color(.red), style: StrokeStyle(dash: [6, 4]), lineWidth: 1.5)
                    ctx.draw(Text("圆心 O").font(.caption), at: CGPoint(x: cx + 6, y: cy + 14))
                    ctx.draw(Text("d = \(formatNumber(d))，r = \(formatNumber(r))").font(.caption), at: CGPoint(x: cx, y: 16))
                    let relation = abs(d) < r ? "相交" : abs(d) == r ? "相切" : "相离"
                    ctx.draw(Text("直线与圆：\(relation)").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                    if abs(d) < r {
                        let half = sqrt(max(r * r - d * d, 0))
                        let chord = 2 * half
                        ctx.draw(Text("弦长 l = 2√(r²−d²) = \(formatNumber(chord))").font(.caption),
                                 at: CGPoint(x: cx, y: size.height - 28))
                        _ = k
                    }
                }
            }
            .frame(height: 220)
            Text(model.data.note ?? "拖动滑杆，观察图形随参数变化。")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }
}

struct SolidCanvasView: View {
    var model: DemoModel
    var params: [String: Double]

    var body: some View {
        let shape = model.data.shape ?? ""
        VStack(alignment: .leading, spacing: 6) {
            Canvas { ctx, size in
                let cx = size.width / 2, cy = size.height / 2
                let r = CGFloat(params["r"] ?? 2)
                let h = CGFloat(params["h"] ?? 4)
                let a = CGFloat(params["a"] ?? 3)
                let scale: CGFloat = 16
                ctx.draw(Text(shapeLabel(shape)).font(.caption), at: CGPoint(x: cx, y: 16))
                switch shape {
                case "sphere":
                    let circle = Path(ellipseIn: CGRect(x: cx - r * scale, y: cy - r * scale, width: r * 2 * scale, height: r * 2 * scale))
                    ctx.stroke(circle, with: .color(.blue), lineWidth: 2)
                    let eq = Path(ellipseIn: CGRect(x: cx - r * scale, y: cy - r * scale * 0.35, width: r * 2 * scale, height: r * 2 * scale * 0.35))
                    ctx.stroke(eq, with: .color(.blue), style: StrokeStyle(dash: [5, 4]), lineWidth: 1.5)
                    ctx.draw(Text("球：r = \(formatNumber(Double(params["r"] ?? 2)))，V = 4/3πr³").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "cone":
                    var path = Path()
                    path.move(to: CGPoint(x: cx - r * scale, y: cy + h * scale / 2))
                    path.addLine(to: CGPoint(x: cx, y: cy - h * scale / 2))
                    path.addLine(to: CGPoint(x: cx + r * scale, y: cy + h * scale / 2))
                    ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                    let base = Path(ellipseIn: CGRect(x: cx - r * scale, y: cy + h * scale / 2 - 8, width: r * 2 * scale, height: 16))
                    ctx.stroke(base, with: .color(.blue), lineWidth: 1.5)
                    ctx.draw(Text("圆锥：r = \(formatNumber(Double(r)))，h = \(formatNumber(Double(h)))").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "cylinder":
                    var path = Path()
                    path.move(to: CGPoint(x: cx - r * scale, y: cy - h * scale / 2))
                    path.addLine(to: CGPoint(x: cx - r * scale, y: cy + h * scale / 2))
                    path.move(to: CGPoint(x: cx + r * scale, y: cy - h * scale / 2))
                    path.addLine(to: CGPoint(x: cx + r * scale, y: cy + h * scale / 2))
                    ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                    for yOff in [-h * scale / 2, h * scale / 2] {
                        let e = Path(ellipseIn: CGRect(x: cx - r * scale, y: cy + yOff - 7, width: r * 2 * scale, height: 14))
                        ctx.stroke(e, with: .color(.blue), lineWidth: 1.5)
                    }
                    ctx.draw(Text("圆柱：r = \(formatNumber(Double(r)))，h = \(formatNumber(Double(h)))").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "tetra":
                    // 正四面体：实线三边 + 虚线隐藏棱，顶点字母齐全
                    let top = CGPoint(x: cx, y: cy - 60)
                    let bl = CGPoint(x: cx - 55, y: cy + 40)
                    let br = CGPoint(x: cx + 55, y: cy + 40)
                    let inner = CGPoint(x: cx + 8, y: cy + 8)
                    var solid = Path()
                    solid.move(to: top); solid.addLine(to: bl); solid.addLine(to: br); solid.addLine(to: top)
                    ctx.stroke(solid, with: .color(.blue), lineWidth: 2)
                    var hidden = Path()
                    hidden.move(to: inner); hidden.addLine(to: bl)
                    hidden.move(to: inner); hidden.addLine(to: br)
                    hidden.move(to: inner); hidden.addLine(to: top)
                    ctx.stroke(hidden, with: .color(.gray), style: StrokeStyle(dash: [5, 4]), lineWidth: 1.5)
                    for (label, pt) in [("A", top), ("B", bl), ("C", br), ("D", inner)] {
                        ctx.draw(Text(label).font(.caption.bold()), at: CGPoint(x: pt.x, y: pt.y - 12))
                    }
                    ctx.draw(Text("正四面体：棱长 a = \(formatNumber(Double(a)))（虚线为隐藏棱）").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "octa":
                    let top = CGPoint(x: cx, y: cy - 60)
                    let bottom = CGPoint(x: cx, y: cy + 60)
                    let left = CGPoint(x: cx - 55, y: cy)
                    let right = CGPoint(x: cx + 55, y: cy)
                    var path = Path()
                    for (p1, p2) in [(top, left), (top, right), (bottom, left), (bottom, right), (left, right)] {
                        path.move(to: p1); path.addLine(to: p2)
                    }
                    ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                    var hidden = Path()
                    hidden.move(to: top); hidden.addLine(to: bottom)
                    ctx.stroke(hidden, with: .color(.gray), style: StrokeStyle(dash: [5, 4]), lineWidth: 1.5)
                    ctx.draw(Text("正八面体：棱长 a = \(formatNumber(Double(a)))").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "frustum":
                    var path = Path()
                    path.move(to: CGPoint(x: cx - r * scale, y: cy + h * scale / 2))
                    path.addLine(to: CGPoint(x: cx + r * scale, y: cy + h * scale / 2))
                    path.addLine(to: CGPoint(x: cx + CGFloat(params["R"] ?? 4) * scale / 2, y: cy - h * scale / 2))
                    path.addLine(to: CGPoint(x: cx - CGFloat(params["R"] ?? 4) * scale / 2, y: cy - h * scale / 2))
                    path.closeSubpath()
                    ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                    ctx.draw(Text("圆台：上底 r，下底 R，高 h").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                default:
                    // cube-section 等：画正方体线框 + 截面（虚线隐藏棱）
                    let s: CGFloat = 70
                    let o = CGPoint(x: cx - s / 2, y: cy - s / 2)
                    var front = Path(rect: CGRect(origin: o, size: CGSize(width: s, height: s)))
                    ctx.stroke(front, with: .color(.blue), lineWidth: 2)
                    var back = Path(rect: CGRect(x: o.x + 26, y: o.y - 26, width: s, height: s))
                    ctx.stroke(back, with: .color(.blue), style: StrokeStyle(dash: [5, 4]), lineWidth: 1.5)
                    var conn = Path()
                    conn.move(to: CGPoint(x: o.x, y: o.y)); conn.addLine(to: CGPoint(x: o.x + 26, y: o.y - 26))
                    conn.move(to: CGPoint(x: o.x + s, y: o.y)); conn.addLine(to: CGPoint(x: o.x + s + 26, y: o.y - 26))
                    conn.move(to: CGPoint(x: o.x, y: o.y + s)); conn.addLine(to: CGPoint(x: o.x + 26, y: o.y + s - 26))
                    conn.move(to: CGPoint(x: o.x + s, y: o.y + s)); conn.addLine(to: CGPoint(x: o.x + s + 26, y: o.y + s - 26))
                    ctx.stroke(conn, with: .color(.blue), lineWidth: 1.5)
                    ctx.draw(Text("正方体截面示意（虚线为隐藏棱）").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                }
            }
            .frame(height: 220)
        }
    }

    private func shapeLabel(_ shape: String) -> String {
        ["cone": "圆锥", "cylinder": "圆柱", "sphere": "球", "tetra": "正四面体",
         "octa": "正八面体", "frustum": "圆台", "cube-section": "正方体截面"][shape] ?? shape
    }
}

struct VectorCanvasView: View {
    var model: DemoModel
    var params: [String: Double]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Canvas { ctx, size in
                drawAxes(&ctx, size: size)
                let cx = size.width / 2, cy = size.height / 2
                let scale: CGFloat = 18
                let type = model.data.type ?? ""
                if type == "proj" {
                    let ax = CGFloat(params["ax"] ?? 3), ay = CGFloat(params["ay"] ?? 2)
                    let bx = CGFloat(params["bx"] ?? 4), by = CGFloat(params["by"] ?? 0)
                    let aEnd = CGPoint(x: cx + ax * scale, y: cy - ay * scale)
                    let bEnd = CGPoint(x: cx + bx * scale, y: cy - by * scale)
                    drawArrow(&ctx, from: CGPoint(x: cx, y: cy), to: aEnd, color: .blue)
                    drawArrow(&ctx, from: CGPoint(x: cx, y: cy), to: bEnd, color: .red)
                    // 投影：a 在 b 方向上的投影（虚线）
                    let dot = Double(ax * bx + ay * by)
                    let bLen2 = Double(bx * bx + by * by)
                    let t = bLen2 > 0 ? dot / bLen2 : 0
                    let projEnd = CGPoint(x: cx + bx * CGFloat(t) * scale, y: cy - by * CGFloat(t) * scale)
                    var dashed = Path()
                    dashed.move(to: aEnd); dashed.addLine(to: projEnd)
                    ctx.stroke(dashed, with: .color(.gray), style: StrokeStyle(dash: [5, 4]), lineWidth: 1.5)
                    ctx.draw(Text("a").font(.caption.bold()), at: CGPoint(x: aEnd.x + 10, y: aEnd.y - 8))
                    ctx.draw(Text("b").font(.caption.bold()), at: CGPoint(x: bEnd.x + 10, y: bEnd.y + 8))
                    ctx.draw(Text("a 在 b 上的投影 = \(formatNumber(t * sqrt(bLen2)))").font(.caption),
                             at: CGPoint(x: cx, y: size.height - 12))
                } else if type == "decomp" {
                    let x = CGFloat(params["x"] ?? 2), y = CGFloat(params["y"] ?? 1)
                    let origin = CGPoint(x: cx - 60, y: cy + 40)
                    let e1 = CGPoint(x: origin.x + 70, y: origin.y)
                    let e2 = CGPoint(x: origin.x + 30, y: origin.y - 60)
                    let end = CGPoint(x: origin.x + x * 25 + y * 15, y: origin.y - y * 30)
                    drawArrow(&ctx, from: origin, to: e1, color: .gray)
                    drawArrow(&ctx, from: origin, to: e2, color: .gray)
                    drawArrow(&ctx, from: origin, to: end, color: .blue)
                    ctx.draw(Text("分解：a = x·e₁ + y·e₂").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                } else {
                    let x1 = CGFloat(params["x1"] ?? 0), y1 = CGFloat(params["y1"] ?? 0)
                    let x2 = CGFloat(params["x2"] ?? 3), y2 = CGFloat(params["y2"] ?? 2)
                    let p1 = CGPoint(x: cx + x1 * scale, y: cy - y1 * scale)
                    let p2 = CGPoint(x: cx + x2 * scale, y: cy - y2 * scale)
                    drawArrow(&ctx, from: p1, to: p2, color: .blue)
                    ctx.draw(Text("A(\(formatNumber(Double(x1))), \(formatNumber(Double(y1))))").font(.caption),
                             at: CGPoint(x: p1.x, y: p1.y + 16))
                    ctx.draw(Text("B(\(formatNumber(Double(x2))), \(formatNumber(Double(y2))))").font(.caption),
                             at: CGPoint(x: p2.x, y: p2.y - 14))
                    let dx = Double(x2 - x1), dy = Double(y2 - y1)
                    ctx.draw(Text("AB = (\(formatNumber(dx)), \(formatNumber(dy)))，|AB| = \(formatNumber(sqrt(dx * dx + dy * dy)))").font(.caption),
                             at: CGPoint(x: cx, y: size.height - 12))
                }
            }
            .frame(height: 220)
        }
    }
}

struct ChartCanvasView: View {
    var model: DemoModel
    var params: [String: Double]

    var body: some View {
        let type = model.data.type ?? ""
        VStack(alignment: .leading, spacing: 6) {
            Canvas { ctx, size in
                drawAxes(&ctx, size: size)
                let cx = size.width / 2, cy = size.height / 2
                if type == "normal" {
                    let mu = params["mu"] ?? 0, sigma = max(params["sigma"] ?? 1, 0.1)
                    var path = Path()
                    for i in 0...120 {
                        let x = -4.0 + Double(i) * (8.0 / 120.0)
                        let y = exp(-pow(x - mu, 2) / (2 * sigma * sigma)) / (sigma * sqrt(2 * Double.pi))
                        let pt = CGPoint(x: cx + CGFloat(x) * 26, y: cy - CGFloat(y) * 260)
                        if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                    }
                    ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                    ctx.draw(Text("正态分布 N(μ=\(formatNumber(mu)), σ=\(formatNumber(sigma)))").font(.caption),
                             at: CGPoint(x: cx, y: 16))
                } else if type == "binomial" {
                    let n = Int(params["n"] ?? 5), p = params["p"] ?? 0.5
                    let barW: CGFloat = 18
                    for k in 0...n {
                        let prob = binomialCoeff(n, k) * pow(p, Double(k)) * pow(1 - p, Double(n - k))
                        let h = CGFloat(prob) * 220
                        let x = cx - CGFloat(n) * (barW + 6) / 2 + CGFloat(k) * (barW + 6)
                        ctx.fill(Path(CGRect(x: x, y: cy - h, width: barW, height: h)), with: .color(.blue))
                        ctx.draw(Text("k=\(k)").font(.caption), at: CGPoint(x: x + barW / 2, y: cy + 14))
                    }
                    ctx.draw(Text("二项分布 B(n=\(n), p=\(formatNumber(p)))").font(.caption), at: CGPoint(x: cx, y: 16))
                } else if type == "sum" {
                    let a1 = params["a1"] ?? 1, q = params["q"] ?? 0.5
                    let n = Int(params["n"] ?? 5)
                    let barW: CGFloat = 20
                    var total: Double = 0
                    for i in 0..<n {
                        let term = a1 * pow(q, Double(i))
                        total += term
                        let h = CGFloat(term) * 40
                        let x = cx - CGFloat(n) * (barW + 8) / 2 + CGFloat(i) * (barW + 8)
                        ctx.fill(Path(CGRect(x: x, y: cy - h, width: barW, height: max(h, 2))), with: .color(.blue))
                    }
                    ctx.draw(Text("等比数列前 \(n) 项和 S = \(formatNumber(total))").font(.caption), at: CGPoint(x: cx, y: 16))
                } else {
                    // 频率分布直方图
                    let w = params["w"] ?? 1, n = Int(params["n"] ?? 5)
                    let barW: CGFloat = 22
                    for i in 0..<n {
                        let freq = 0.08 + 0.05 * abs(sin(Double(i) * 1.7 + w))
                        let h = CGFloat(freq) * 500
                        let x = cx - CGFloat(n) * (barW + 6) / 2 + CGFloat(i) * (barW + 6)
                        ctx.fill(Path(CGRect(x: x, y: cy - h, width: barW, height: h)), with: .color(.blue))
                    }
                    ctx.draw(Text("频率分布直方图（组距 w=\(formatNumber(w))，\(n) 组）").font(.caption), at: CGPoint(x: cx, y: 16))
                }
            }
            .frame(height: 220)
        }
    }

private func binomialCoeff(_ n: Int, _ k: Int) -> Double {
guard k >= 0 && k <= n else { return 0 }
if k == 0 { return 1 }
var r: Double = 1
for i in 1...k {
r = r * Double(n - k + i) / Double(i)
}
return r
}
}

struct PhaseCanvasView: View {
    var model: DemoModel
    @Binding var phase: Double

    var body: some View {
        let phases = model.data.phases ?? []
        VStack(alignment: .leading, spacing: 10) {
            if phases.isEmpty {
                Text("本模型暂无阶段数据。").foregroundStyle(.secondary)
            } else {
                Slider(value: $phase, in: 0...Double(phases.count - 1), step: 1)
                    .frame(minHeight: 44)
                ForEach(phases.indices, id: \.self) { idx in
let text = phases[idx]
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: idx == Int(phase) ? "arrow.right.circle.fill" : "circle")
                            .foregroundStyle(idx == Int(phase) ? .blue : .secondary)
                        Text("阶段 \(idx + 1)：\(text)")
                            .font(idx == Int(phase) ? .subheadline.bold() : .subheadline)
                            .foregroundStyle(idx == Int(phase) ? .primary : .secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}

struct MoleculeCanvasView: View {
    var model: DemoModel
    var params: [String: Double]
    @State private var rotation: Double = 0
    @State private var progress: Double = 0

    var body: some View {
        let atoms = model.data.atoms ?? []
        let bonds = model.data.bonds ?? []
        VStack(alignment: .leading, spacing: 8) {
            Canvas { ctx, size in
                let cx = size.width / 2, cy = size.height / 2
                let scale: CGFloat = 34
                let angle = rotation * Double.pi / 180
                func projected(_ atom: [JSONScalar]) -> CGPoint {
                    guard atom.count >= 3 else { return CGPoint(x: cx, y: cy) }
                    let x = atom[1].doubleValue, y = atom[2].doubleValue
                    let rx = x * cos(angle) - y * sin(angle)
                    let ry = x * sin(angle) + y * cos(angle)
                    return CGPoint(x: cx + CGFloat(rx) * scale, y: cy - CGFloat(ry) * scale)
                }
                for bond in bonds where bond.count == 2 {
                    guard bond[0] < atoms.count, bond[1] < atoms.count else { continue }
                    var path = Path()
                    path.move(to: projected(atoms[bond[0]]))
                    path.addLine(to: projected(atoms[bond[1]]))
                    ctx.stroke(path, with: .color(.secondary), lineWidth: 2)
                }
                for atom in atoms {
                    guard let symbol = atom.first?.stringValue, atom.count >= 5 else { continue }
                    let pt = projected(atom)
                    let r = CGFloat(atom[4].doubleValue) * scale
                    ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)),
                             with: .color(atomColor(symbol)))
                    ctx.draw(Text(symbol).font(.caption.bold()).foregroundStyle(.white), at: pt)
                }
            }
            .frame(height: 200)
            HStack {
                Text("旋转").font(.subheadline)
                Slider(value: $rotation, in: 0...360, step: 5).frame(minHeight: 44)
                Text("\(Int(rotation))°").font(.subheadline.monospacedDigit())
            }
            if model.kind == "reaction" {
                HStack {
                    Text("反应进程").font(.subheadline)
                    Slider(value: $progress, in: 0...1, step: 0.05).frame(minHeight: 44)
                    Text("\(Int(progress * 100))%").font(.subheadline.monospacedDigit())
                }
                if let phenomenon = model.data.phenomenon, progress > 0.3 {
                    Text("现象：\(phenomenon)").font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func atomColor(_ symbol: String) -> Color {
        switch symbol {
        case "H": return .gray
        case "O": return .red
        case "C": return .black
        case "N": return .blue
        case "Cl": return .green
        case "Zn", "Cu", "Al", "Ca": return .orange
        case "S": return .yellow
        default: return .purple
        }
    }
}

// MARK: - 通用动态画布（其余模型：参数驱动的粒子动画 + 读数，拒绝静态小球）

struct GenericCanvasView: View {
    var model: DemoModel
    var params: [String: Double]

    var body: some View {
        let speed = abs(params.values.first ?? 1)
        VStack(alignment: .leading, spacing: 6) {
            TimelineView(.animation) { timeline in
                Canvas { ctx, size in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    let count = 12
                    for i in 0..<count {
                        let phase = Double(i) / Double(count)
                        let x = (phase + t * 0.05 * max(speed, 0.2)).truncatingRemainder(dividingBy: 1.0) * size.width
                        let y = size.height / 2 + sin(t * 2 + Double(i)) * 30
                        let r: CGFloat = 5 + CGFloat(i % 3) * 2
                        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                                 with: .color(.blue.opacity(0.35 + 0.05 * Double(i % 5))))
                    }
                    ctx.draw(Text("动态演示：参数变化会改变粒子速度与振幅").font(.caption),
                             at: CGPoint(x: size.width / 2, y: size.height - 12))
                }
            }
            .frame(height: 160)
            Text(readoutText).font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var readoutText: String {
        let parts = params.map { "\($0.key) = \(formatNumber($0.value))" }.sorted().joined(separator: " · ")
        return parts.isEmpty ? "拖动上方滑杆，观察动态效果。" : "当前参数：\(parts)"
    }
}

// MARK: - Canvas 绘图辅助

func drawAxes(_ ctx: inout GraphicsContext, size: CGSize) {
    var h = Path()
    h.move(to: CGPoint(x: 8, y: size.height / 2))
    h.addLine(to: CGPoint(x: size.width - 8, y: size.height / 2))
    var v = Path()
    v.move(to: CGPoint(x: size.width / 2, y: 8))
    v.addLine(to: CGPoint(x: size.width / 2, y: size.height - 8))
    ctx.stroke(h, with: .color(.secondary.opacity(0.6)), lineWidth: 1)
    ctx.stroke(v, with: .color(.secondary.opacity(0.6)), lineWidth: 1)
}

func drawArrow(_ ctx: inout GraphicsContext, from: CGPoint, to: CGPoint, color: Color) {
    var line = Path()
    line.move(to: from)
    line.addLine(to: to)
    ctx.stroke(line, with: .color(color), lineWidth: 2)
    let angle = atan2(to.y - from.y, to.x - from.x)
    let head: CGFloat = 8
    var headPath = Path()
    headPath.move(to: to)
    headPath.addLine(to: CGPoint(x: to.x - head * cos(angle - 0.45), y: to.y - head * sin(angle - 0.45)))
    headPath.move(to: to)
    headPath.addLine(to: CGPoint(x: to.x - head * cos(angle + 0.45), y: to.y - head * sin(angle + 0.45)))
    ctx.stroke(headPath, with: .color(color), lineWidth: 2)
}
