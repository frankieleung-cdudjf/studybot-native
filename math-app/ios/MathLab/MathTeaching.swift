import SwiftUI

// MARK: - 线C 模型分步讲解 / 标注 / 推导层
// 每个模型与专题详情页挂载 TeachingPanel：步骤条 + 上一步/下一步/
// 自动播放，当前步在讲解示意图上高亮对应元素（标注线 + 标签芯片），
// 每步讲清做什么、用什么定理、得到什么，推导链完整呈现。
// 内容数据化在 teaching-data.json（著录源 math-app/ios/teaching/，
// 审计 math-app/ios/teaching_audit.py 逐个计数 219 课时）。
// 参数联动：面板只读详情页当前 params 状态（与参数调节同一状态源），
// 讲解步骤的联动读数随参数实时变化；集成参数 Dock 时无需改本文件，
// Dock 改的仍是同一份 params。公式经 MathDataStore.display 净化后
// 交 MathText 横杠分数排版，根式全覆盖被开方数。
// 外观跟随系统深浅两档（颜色全部走主题与系统色，不锁暗），
// 标签字号随 Dynamic Type 缩放并封顶，按钮热区不小于 44pt。

struct TeachingStep: Decodable {
    var title: String
    var body: String
    var formula: String
    var highlight: [String]
    var live: String
}

struct TeachingLesson: Decodable {
    var diagram: String
    var steps: [TeachingStep]
}

struct TeachingShape: Decodable {
    var t: String
    var style: String?
    var x1: Double?
    var y1: Double?
    var x2: Double?
    var y2: Double?
    var cx: Double?
    var cy: Double?
    var r: Double?
    var rx: Double?
    var ry: Double?
    var x: Double?
    var y: Double?
    var w: Double?
    var h: Double?
    var a1: Double?
    var a2: Double?
    var pts: [[Double]]?
}

struct TeachingElement: Decodable, Identifiable {
    var id: String
    var label: String
    var lx: Double
    var ly: Double
    var align: String
    var leader: [Double]?
    var shapes: [TeachingShape]
}

private struct TeachingData: Decodable {
    var diagrams: [String: [TeachingElement]]
    var lessons: [String: TeachingLesson]
}

enum TeachingStore {
    private static let data: TeachingData? = {
        let url = Bundle.main.url(forResource: "teaching-data",
                                  withExtension: "json")
            ?? Bundle.main.url(forResource: "teaching-data",
                               withExtension: "json",
                               subdirectory: "Resources")
        guard let url, let raw = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(TeachingData.self,
                                                      from: raw)
        else { return nil }
        return decoded
    }()

    static func lesson(id: String) -> TeachingLesson? { data?.lessons[id] }
    static func elements(diagram: String) -> [TeachingElement] {
        data?.diagrams[diagram] ?? []
    }
    static var lessonCount: Int { data?.lessons.count ?? 0 }
}

/// 角度读数：度数加 π 分数（特殊角优先），不出现小数弧度
func teachingAngleText(degrees: Double) -> String {
    let deg = degrees.truncatingRemainder(dividingBy: 360)
    let shown = deg < 0 ? deg + 360 : deg
    var best: (num: Int, den: Int, err: Double)?
    for den in 1...6 {
        let num = Int((shown / 180 * Double(den)).rounded())
        guard num >= 0 else { continue }
        let err = abs(Double(num) / Double(den) * 180 - shown)
        if err < 0.51, best == nil || err < best!.err {
            best = (num, den, err)
        }
    }
    let degText = "\(fmt(shown))°"
    guard let best, best.num > 0 else { return degText }
    let g = gcd(best.num, best.den)
    let num = best.num / g, den = best.den / g
    let piPart = den == 1 ? (num == 1 ? "π" : "\(num)π")
        : (num == 1 ? "\\frac{π}{\(den)}" : "\\frac{\(num)π}{\(den)}")
    return "\(degText)（\(piPart)）"
}

private func gcd(_ a: Int, _ b: Int) -> Int {
    b == 0 ? a : gcd(b, a % b)
}

/// 分步讲解面板（详情页挂载点统一入口）
struct TeachingPanel: View {
    var topicID: String
    var params: ModelParams
    var paramSpecs: [ParamSpec] = []

    @State private var stepIndex = 0
    @State private var playing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var lesson: TeachingLesson? { TeachingStore.lesson(id: topicID) }

    var body: some View {
        if let lesson, !lesson.steps.isEmpty {
            let index = min(stepIndex, lesson.steps.count - 1)
            let step = lesson.steps[index]
            VStack(alignment: .leading, spacing: 14) {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        teachingHeaderTitle
                        Spacer()
                        teachingStepChip(index: index,
                                         count: lesson.steps.count)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        teachingHeaderTitle
                        teachingStepChip(index: index,
                                         count: lesson.steps.count)
                    }
                }

                TeachingDiagramView(
                    elements: TeachingStore.elements(diagram: lesson.diagram),
                    highlight: Set(step.highlight))
                    .frame(height: 300)
                    .background(Theme.background.opacity(0.55),
                                in: RoundedRectangle(cornerRadius: 16,
                                                     style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16,
                                              style: .continuous)
                        .stroke(Theme.cardStroke, lineWidth: 1))
                    .accessibilityLabel("讲解示意图，当前高亮："
                        + TeachingStore.elements(diagram: lesson.diagram)
                            .filter { step.highlight.contains($0.id) }
                            .map(\.label).joined(separator: "、"))

                stepBar(count: lesson.steps.count, index: index)

                VStack(alignment: .leading, spacing: 8) {
                    Text(step.title)
                        .font(.title3.weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)
                    MathText(text: MathDataStore.display(step.body), size: 17)
                    if !step.formula.isEmpty {
                        MathText(text: MathDataStore.display(step.formula),
                                 size: 17, weight: .semibold,
                                 color: Theme.violet)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.violet.opacity(0.10),
                                        in: RoundedRectangle(
                                            cornerRadius: 12,
                                            style: .continuous))
                    }
                    let live = liveText(step.live)
                    if !live.isEmpty {
                        Label {
                            MathText(text: MathDataStore.display(live),
                                     size: 15, color: Theme.cyan)
                        } icon: {
                            Image(systemName: safeSymbolName("gauge.with.dots.needle.50percent", fallback: "speedometer"))
                                .foregroundStyle(Theme.cyan)
                        }
                    }
                }
                .id(index)
                .transition(.opacity)

                if !paramSpecs.isEmpty {
                    paramChips
                }

                controls(count: lesson.steps.count, index: index)
            }
            .mathCard()
            .task(id: playing) {
                guard playing else { return }
                while playing && stepIndex < lesson.steps.count - 1 {
                    try? await Task.sleep(nanoseconds: 3_200_000_000)
                    if Task.isCancelled || !playing { break }
                    withAnimation(.spring(response: 0.45,
                                          dampingFraction: 0.85)) {
                        stepIndex += 1
                    }
                }
                playing = false
            }
            .onDisappear { playing = false }
        }
    }

    private var teachingHeaderTitle: some View {
        Label("分步讲解", systemImage: "list.number")
            .font(.headline)
            .foregroundStyle(Theme.violet)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    private func teachingStepChip(index: Int, count: Int) -> some View {
        Text("第 \(index + 1) / \(count) 步")
            .font(.subheadline.monospacedDigit().weight(.semibold))
            .foregroundStyle(Theme.cyan)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
            .background(Theme.cyan.opacity(0.14), in: Capsule())
    }

    private func stepBar(count: Int, index: Int) -> some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Button {
                    playing = false
                    withAnimation(.spring(response: 0.4,
                                          dampingFraction: 0.85)) {
                        stepIndex = i
                    }
                } label: {
                    Capsule()
                        .fill(i <= index ? AnyShapeStyle(Theme.heroGradient)
                                         : AnyShapeStyle(Theme.cardStroke))
                        .frame(height: 8)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("第 \(i + 1) 步")
            }
        }
    }

    private var paramChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(paramSpecs) { spec in
                    Text("\(spec.label) = \(fmt(params[spec.key]))")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Theme.cyan)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Theme.cyan.opacity(0.12), in: Capsule())
                }
            }
        }
    }

    private func controls(count: Int, index: Int) -> some View {
        HStack(spacing: 12) {
            Button {
                playing = false
                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                    stepIndex = max(0, index - 1)
                }
            } label: {
                Label("上一步", systemImage: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(PressableStyle())
            .background(Theme.violet.opacity(index == 0 ? 0.05 : 0.12),
                        in: Capsule())
            .foregroundStyle(index == 0 ? Color.secondary : Theme.violet)
            .disabled(index == 0)

            if !reduceMotion {
                Button {
                    if playing {
                        playing = false
                    } else {
                        if index >= count - 1 { stepIndex = 0 }
                        playing = true
                    }
                } label: {
                    Label(playing ? "暂停" : "自动播放",
                          systemImage: playing ? "pause.fill" : "play.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(PressableStyle())
                .background(Theme.heroGradient, in: Capsule())
                .foregroundStyle(.white)
            }

            Button {
                playing = false
                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                    stepIndex = min(count - 1, index + 1)
                }
            } label: {
                Label(index >= count - 1 ? "已完成" : "下一步",
                      systemImage: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(PressableStyle())
            .background(Theme.violet.opacity(index >= count - 1 ? 0.05 : 0.12),
                        in: Capsule())
            .foregroundStyle(index >= count - 1 ? Color.secondary
                                                : Theme.violet)
            .disabled(index >= count - 1)
        }
    }

    /// 联动读数：{a}{b}{c}{d} 替换为当前参数值；
    /// 单位圆角度同时给出 π 分数，不出现小数弧度。
    private func liveText(_ template: String) -> String {
        guard !template.isEmpty else { return "" }
        var text = template
        for key in ["a", "b", "c", "d"] {
            let value: String
            if key == "a", topicID == "unit-circle"
                || topicID == "trig-unit-circle" {
                value = teachingAngleText(degrees: params[key])
            } else {
                value = fmt(params[key])
            }
            text = text.replacingOccurrences(of: "{\(key)}", with: value)
        }
        return text
    }
}

/// 讲解示意图：等比缩放居中（圆不变形），虚实线分明，
/// 当前步元素高亮（粗线 + 强调色标签芯片），其余元素弱化但可读。
/// 标签锚点在数据中一次定死并经审计重叠校验，不重叠不错位。
struct TeachingDiagramView: View {
    var elements: [TeachingElement]
    var highlight: Set<String>
    @ScaledMetric(relativeTo: .footnote) private var labelScale: CGFloat = 1
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            let ox = (size.width - side) / 2
            let oy = (size.height - side) / 2
            func pt(_ x: Double, _ y: Double) -> CGPoint {
                CGPoint(x: ox + CGFloat(x) * side,
                        y: oy + CGFloat(1 - y) * side)
            }
            let fontSize = min(13 * labelScale, 17)
            // 先画非高亮，再画高亮，保证高亮元素与标签在最上层
            for pass in 0...1 {
                for element in elements {
                    let hot = highlight.contains(element.id)
                    guard (pass == 1) == hot else { continue }
                    draw(element: element, hot: hot, context: &context,
                         pt: pt, side: side, fontSize: fontSize)
                }
            }
        }
    }

    private func draw(element: TeachingElement, hot: Bool,
                      context: inout GraphicsContext,
                      pt: (Double, Double) -> CGPoint,
                      side: CGFloat, fontSize: CGFloat) {
        let stroke = hot ? Theme.amber
            : (colorScheme == .dark
               ? Color.white.opacity(0.72) : Color.black.opacity(0.62))
        let width: CGFloat = hot ? 3.2 : 1.6
        for shape in element.shapes {
            draw(shape: shape, hot: hot, stroke: stroke, width: width,
                 context: &context, pt: pt, side: side)
        }
        if let leader = element.leader, leader.count == 2 {
            var path = Path()
            path.move(to: pt(element.lx, element.ly))
            path.addLine(to: pt(leader[0], leader[1]))
            context.stroke(path, with: .color(stroke.opacity(0.65)),
                           lineWidth: 1)
        }
        // 标签芯片：底色保证深浅两档都可读，高亮用强调色底白字
        let text = Text(element.label)
            .font(.system(size: fontSize,
                          weight: hot ? .bold : .medium))
            .foregroundColor(hot ? Color.white : Color.primary) // iOS16: Text.foregroundStyle 为 17+
        let resolved = context.resolve(text)
        let textSize = resolved.measure(in: CGSize(width: side,
                                                   height: side))
        let center = pt(element.lx, element.ly)
        let chip = CGRect(x: center.x - textSize.width / 2 - 6,
                          y: center.y - textSize.height / 2 - 3,
                          width: textSize.width + 12,
                          height: textSize.height + 6)
        let chipPath = Path(roundedRect: chip, cornerRadius: 8)
        context.fill(chipPath,
                     with: .color(hot ? Theme.violet
                                  : (colorScheme == .dark
                                     ? Color(red: 0.10, green: 0.11,
                                             blue: 0.24).opacity(0.92)
                                     : Color.white.opacity(0.92))))
        context.stroke(chipPath,
                       with: .color(hot ? Theme.amber
                                    : Theme.cardStroke),
                       lineWidth: hot ? 1.6 : 1)
        context.draw(resolved, at: center, anchor: .center)
    }

    private func draw(shape: TeachingShape, hot: Bool, stroke: Color,
                      width: CGFloat, context: inout GraphicsContext,
                      pt: (Double, Double) -> CGPoint, side: CGFloat) {
        let style = shape.style ?? "solid"
        let lineWidth = style == "thin" ? max(width - 0.6, 1) : width
        let dash: [CGFloat] = style == "dashed" ? [6, 4] : []
        let strokeStyle = StrokeStyle(lineWidth: lineWidth, dash: dash)
        let color = style == "thin" && !hot ? stroke.opacity(0.75) : stroke

        func strokePath(_ path: Path) {
            context.stroke(path, with: .color(color), style: strokeStyle)
        }
        func fillPath(_ path: Path) {
            context.fill(path, with: .color(Theme.violet
                .opacity(hot ? 0.34 : 0.16)))
            context.stroke(path, with: .color(color),
                           style: StrokeStyle(lineWidth: 1.2, dash: dash))
        }

        switch shape.t {
        case "line", "arrow":
            guard let x1 = shape.x1, let y1 = shape.y1,
                  let x2 = shape.x2, let y2 = shape.y2 else { return }
            var path = Path()
            path.move(to: pt(x1, y1))
            path.addLine(to: pt(x2, y2))
            strokePath(path)
            if shape.t == "arrow" {
                let angle = atan2(y2 - y1, x2 - x1)
                for offset in [2.75, -2.75] {
                    var head = Path()
                    head.move(to: pt(x2, y2))
                    head.addLine(to: pt(x2 + 0.035 * cos(angle + offset),
                                        y2 + 0.035 * sin(angle + offset)))
                    strokePath(head)
                }
            }
        case "circle":
            guard let cx = shape.cx, let cy = shape.cy,
                  let r = shape.r else { return }
            let c = pt(cx, cy)
            let rect = CGRect(x: c.x - CGFloat(r) * side,
                              y: c.y - CGFloat(r) * side,
                              width: CGFloat(r) * side * 2,
                              height: CGFloat(r) * side * 2)
            if style == "fill" { fillPath(Path(ellipseIn: rect)) }
            else { strokePath(Path(ellipseIn: rect)) }
        case "ellipse":
            guard let cx = shape.cx, let cy = shape.cy,
                  let rx = shape.rx, let ry = shape.ry else { return }
            let c = pt(cx, cy)
            let rect = CGRect(x: c.x - CGFloat(rx) * side,
                              y: c.y - CGFloat(ry) * side,
                              width: CGFloat(rx) * side * 2,
                              height: CGFloat(ry) * side * 2)
            if style == "fill" { fillPath(Path(ellipseIn: rect)) }
            else { strokePath(Path(ellipseIn: rect)) }
        case "rect":
            guard let x = shape.x, let y = shape.y,
                  let w = shape.w, let h = shape.h else { return }
            let topLeft = pt(x, y + h)
            let rect = CGRect(x: topLeft.x, y: topLeft.y,
                              width: CGFloat(w) * side,
                              height: CGFloat(h) * side)
            if style == "fill" { fillPath(Path(rect)) }
            else { strokePath(Path(rect)) }
        case "poly", "curve":
            guard let pts = shape.pts, pts.count >= 2 else { return }
            var path = Path()
            path.move(to: pt(pts[0][0], pts[0][1]))
            for p in pts.dropFirst() { path.addLine(to: pt(p[0], p[1])) }
            if shape.t == "poly" {
                path.closeSubpath()
                if style == "fill" { fillPath(path) } else { strokePath(path) }
            } else {
                strokePath(path)
            }
        case "arc":
            guard let cx = shape.cx, let cy = shape.cy, let r = shape.r,
                  let a1 = shape.a1, let a2 = shape.a2 else { return }
            var path = Path()
            let steps = 24
            for i in 0...steps {
                let deg = a1 + (a2 - a1) * Double(i) / Double(steps)
                let rad = deg * Double.pi / 180
                let p = pt(cx + r * cos(rad), cy + r * sin(rad))
                if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
            }
            strokePath(path)
        case "point":
            guard let x = shape.x, let y = shape.y else { return }
            let c = pt(x, y)
            let rect = CGRect(x: c.x - 4.5, y: c.y - 4.5,
                              width: 9, height: 9)
            context.fill(Path(ellipseIn: rect), with: .color(stroke))
        default:
            break
        }
    }
}
