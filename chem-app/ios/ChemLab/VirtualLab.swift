import SwiftUI

// MARK: - 虚拟实验模拟（8 个可交互模拟：参数滑杆 + 实时读数 + 步骤引导 + 粒子动画）

struct SimInfo: Identifiable {
    var id: String; var title: String; var subtitle: String; var icon: String; var gradientIndex: Int
}

enum VirtualLabCatalog {
    static let all: [SimInfo] = [
        SimInfo(id: "titration", title: "酸碱滴定曲线", subtitle: "强/弱酸 · pH 实时曲线 · 指示剂变色", icon: "chart.xyaxis.line", gradientIndex: 0),
        SimInfo(id: "equilibrium", title: "化学平衡移动", subtitle: "合成氨 · 温度/压强 · 勒夏特列", icon: "arrow.left.arrow.right", gradientIndex: 1),
        SimInfo(id: "galvanic", title: "原电池（锌铜）", subtitle: "电子/离子流 · 能斯特方程", icon: "bolt.fill", gradientIndex: 3),
        SimInfo(id: "electrolysis", title: "电解池", subtitle: "CuCl₂/食盐水/水 · 法拉第定律", icon: "battery.100percent.bolt", gradientIndex: 2),
        SimInfo(id: "gas", title: "气体收集", subtitle: "O₂/H₂/CO₂/Cl₂ · 收集方法选择", icon: "bubbles.and.sparkles.fill", gradientIndex: 5),
        SimInfo(id: "flame", title: "焰色试验", subtitle: "六种金属 · 钴玻璃 · 波长", icon: "flame.fill", gradientIndex: 4),
        SimInfo(id: "rate", title: "反应速率", subtitle: "温度/浓度/催化剂 · 产气曲线", icon: "gauge.with.needle.fill", gradientIndex: 1),
        SimInfo(id: "colloid", title: "胶体与丁达尔", subtitle: "激光光路 · 聚沉 · 粒径", icon: "light.beacon.max.fill", gradientIndex: 0),
    ]
}

struct VirtualLabView: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("虚拟实验模拟").font(.title3.bold()).foregroundStyle(.white)
                    Text("\(VirtualLabCatalog.all.count) 个可交互模拟 · 拖滑杆改参数，曲线/粒子/读数实时变化")
                        .font(.footnote).foregroundStyle(.white.opacity(0.9))
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(Array(VirtualLabCatalog.all.enumerated()), id: \.element.id) { index, sim in
                        NavigationLink { VirtualSimDetailView(sim: sim) } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                Image(systemName: sim.icon).font(.title2).foregroundStyle(.white)
                                    .frame(width: 54, height: 54)
                                    .background(Theme.tileGradient(sim.gradientIndex),
                                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                Text(sim.title).font(.headline).foregroundStyle(.primary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text(sim.subtitle).font(.footnote).foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, minHeight: 168, alignment: .topLeading)
                            .chemCard(padding: 14).contentShape(Rectangle())
                        }
                        .buttonStyle(PressableStyle(scale: 0.95))
                        .staggered(index)
                    }
                }
                NavigationLink { Experiment3DHubView() } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "cube.transparent.fill").font(.title).foregroundStyle(.white)
                            .frame(width: 56, height: 56)
                            .background(.white.opacity(0.22), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text("课本实验全量 3D 装置").font(.headline).foregroundStyle(.white)
                            Text("111 条实验逐条建模：自由视角、步骤动画、现象粒子")
                                .font(.footnote).foregroundStyle(.white.opacity(0.88))
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.white.opacity(0.85))
                    }
                    .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.tileGradient(2), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .contentShape(Rectangle())
                }.buttonStyle(PressableStyle(scale: 0.97))
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .navigationTitle("虚拟实验")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct VirtualSimDetailView: View {
    var sim: SimInfo
    var body: some View {
        Group {
            switch sim.id {
            case "titration": TitrationSimView()
            case "equilibrium": EquilibriumSimView()
            case "galvanic": GalvanicSimView()
            case "electrolysis": ElectrolysisSimView()
            case "gas": GasSimView()
            case "flame": FlameSimView()
            case "rate": RateSimView()
            default: ColloidSimView()
            }
        }
        .pageBackground()
        .navigationTitle(sim.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: 通用组件

struct SimScaffold<CanvasContent: View, Controls: View>: View {
    var title: String; var subtitle: String; var steps: [String]
    @ViewBuilder var canvas: () -> CanvasContent
    @ViewBuilder var controls: () -> Controls
    @State private var step = 0
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.title3.bold()).foregroundStyle(.white)
                    Text(subtitle).font(.footnote).foregroundStyle(.white.opacity(0.88))
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                canvas()
                    .frame(height: 320)
                    .background(LinearGradient(colors: [Color(red: 0.01, green: 0.09, blue: 0.12),
                                                        Color(red: 0.02, green: 0.20, blue: 0.22)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(Theme.teal.opacity(0.35), lineWidth: 1))
                    .clipped()
                VStack(alignment: .leading, spacing: 12) {
                    Label("参数调节 · 实时读数", systemImage: "slider.horizontal.3")
                        .font(.headline).foregroundStyle(Theme.teal)
                    controls()
                }.chemCard()
                VStack(alignment: .leading, spacing: 12) {
                    Label("步骤引导", systemImage: "list.number")
                        .font(.headline).foregroundStyle(Theme.teal)
                    ForEach(Array(steps.enumerated()), id: \.offset) { i, s in
                        Button {
                            withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) { step = i }
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                Text("\(i + 1)").font(.subheadline.bold()).foregroundStyle(.white)
                                    .frame(width: 28, height: 28)
                                    .background(i == step ? AnyShapeStyle(Theme.heroGradient)
                                                : AnyShapeStyle(Color.secondary.opacity(0.45)), in: Circle())
                                    .scaleEffect(i == step ? 1.15 : 1)
                                Text(s).font(.body.weight(i == step ? .semibold : .regular))
                                    .foregroundStyle(.primary).lineSpacing(4)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(10)
                            .background(i == step ? Theme.teal.opacity(0.12) : Color.clear,
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .contentShape(Rectangle())
                        }.buttonStyle(PressableStyle(scale: 0.98))
                    }
                }.chemCard()
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
    }
}

struct ParamSlider: View {
    var title: String; @Binding var value: Double
    var range: ClosedRange<Double>; var text: String
    var body: some View {
        HStack(spacing: 10) {
            Text(title).font(.subheadline.weight(.semibold)).frame(width: 112, alignment: .leading)
            Slider(value: $value, in: range).tint(Theme.teal)
            Text(text).font(.caption.monospacedDigit().weight(.bold))
                .frame(width: 88, alignment: .trailing)
        }
    }
}

struct ReadoutChips: View {
    var items: [(String, String)]
    var body: some View {
        HStack(spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                VStack(spacing: 3) {
                    Text(item.1).font(.subheadline.bold()).foregroundStyle(Theme.teal)
                        .lineLimit(1).minimumScaleFactor(0.7)
                    Text(item.0).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 10)
                .background(Theme.teal.opacity(0.10),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }
}

/// 画布小工具：烧杯/试管/气泡/粒子
enum SimDraw {
    static func beaker(_ ctx: inout GraphicsContext, center: CGPoint, w: Double, h: Double,
                       liquid: Color, fill: Double) {
        let cx = Double(center.x), cy = Double(center.y)
        var outline = Path()
        outline.move(to: CGPoint(x: cx - w / 2, y: cy - h / 2))
        outline.addLine(to: CGPoint(x: cx - w / 2 + 6, y: cy + h / 2))
        outline.addLine(to: CGPoint(x: cx + w / 2 - 6, y: cy + h / 2))
        outline.addLine(to: CGPoint(x: cx + w / 2, y: cy - h / 2))
        ctx.fill(outline, with: .color(Color.white.opacity(0.10)))
        let lh = h * fill
        ctx.fill(Path(CGRect(x: cx - w / 2 + 8, y: cy + h / 2 - lh,
                             width: w - 16, height: lh - 4)), with: .color(liquid.opacity(0.78)))
        ctx.stroke(outline, with: .color(Color.white.opacity(0.75)), lineWidth: 2.4)
        for i in 1...4 {
            let y = cy + h / 2 - h * Double(i) / 5
            var tick = Path(); tick.move(to: CGPoint(x: cx + w / 2 - 22, y: y))
            tick.addLine(to: CGPoint(x: cx + w / 2 - 8, y: y))
            ctx.stroke(tick, with: .color(.white.opacity(0.55)), lineWidth: 1.4)
        }
    }
    static func particles(_ ctx: inout GraphicsContext, center: CGPoint, w: Double, h: Double,
                          count: Int, time: Double, color: Color, rising: Bool = true, label: String? = nil) {
        let cx = Double(center.x), cy = Double(center.y)
        for i in 0..<count {
            let r1 = frac(sin(Double(i) * 127.1) * 43758.5)
            let r2 = frac(sin(Double(i) * 311.7) * 12543.2)
            let phase = frac(time * (0.18 + r2 * 0.25) + r1)
            let x = cx + (r1 - 0.5) * (w - 34) + sin(time * 2 + Double(i)) * 3
            let y = rising ? cy + h / 2 - 12 - phase * (h - 34)
                           : cy - h / 2 + 16 + phase * (h - 34)
            let r = 3 + r2 * 4.5
            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                     with: .color(color.opacity(0.9 - phase * 0.35)))
            if let label, i % 6 == 0 {
                ctx.draw(Text(label).font(.system(size: 9, weight: .bold)).foregroundStyle(.white),
                         at: CGPoint(x: x, y: y), anchor: .center)
            }
        }
    }
    static func frac(_ v: Double) -> Double { v - floor(v) }
    static func label(_ ctx: inout GraphicsContext, _ text: String, at pt: CGPoint,
                      color: Color = .white, size: Double = 12) {
        ctx.draw(Text(text).font(.system(size: size, weight: .bold)).foregroundStyle(color),
                 at: pt, anchor: .center)
    }
}

// MARK: 1 滴定曲线

struct TitrationSimView: View {
    @State private var weakAcid = false
    @State private var ca = 0.10; @State private var cb = 0.10; @State private var vb = 12.0
    private let va = 25.0
    private var vEq: Double { ca * va / cb }
    private func ph(at v: Double) -> Double {
        let na = ca * va / 1000, nb = cb * v / 1000, vol = (va + v) / 1000
        if !weakAcid {
            if abs(na - nb) < 1e-9 { return 7 }
            if na > nb { return -log10((na - nb) / vol) }
            return 14 + log10((nb - na) / vol)
        }
        let ka = 1.8e-5, pKa = 4.74
        if v < 0.01 { return -log10(sqrt(ka * ca)) }
        if v < vEq - 0.05 { return pKa + log10(nb / max(na - nb, 1e-9)) }
        if v <= vEq + 0.05 {
            let cSalt = na / vol
            return 7 + 0.5 * (pKa + log10(max(cSalt, 1e-9)))
        }
        return 14 + log10(max((nb - na) / vol, 1e-12))
    }
    var body: some View {
        SimScaffold(title: "酸碱滴定曲线",
                    subtitle: "25.00 mL 酸 + NaOH 滴定 · 酚酞指示剂 · 观察突跃范围",
                    steps: ["酸式/碱式滴定管润洗、装液、排气泡、调零读数。",
                            "锥形瓶中加 25.00 mL 待测酸与 2 滴酚酞，瓶下垫白纸。",
                            "左手控制活塞逐滴加入 NaOH，右手摇瓶，近终点半滴操作。",
                            "溶液由无色变为浅粉红且半分钟不褪色，记录终点体积，平行滴定 2~3 次。"]) {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    // 左：滴定装置
                    let bx = size.width * 0.24
                    ctx.fill(Path(CGRect(x: bx - 7, y: 26, width: 14, height: 150)),
                             with: .color(Color.white.opacity(0.16)))
                    ctx.fill(Path(CGRect(x: bx - 5, y: 26 + vb * 1.7, width: 10, height: 150 - vb * 1.7)),
                             with: .color(Theme.teal.opacity(0.75)))
                    ctx.stroke(Path(CGRect(x: bx - 7, y: 26, width: 14, height: 150)),
                               with: .color(.white.opacity(0.8)), lineWidth: 2)
                    for i in 0...10 {
                        var tick = Path()
                        tick.move(to: CGPoint(x: bx + 7, y: 26 + Double(i) * 15))
                        tick.addLine(to: CGPoint(x: bx + 15, y: 26 + Double(i) * 15))
                        ctx.stroke(tick, with: .color(.white.opacity(0.6)), lineWidth: 1.2)
                    }
                    var tip = Path(); tip.move(to: CGPoint(x: bx, y: 176)); tip.addLine(to: CGPoint(x: bx, y: 196))
                    ctx.stroke(tip, with: .color(.white.opacity(0.8)), lineWidth: 3)
                    let dropPhase = SimDraw.frac(t * 1.6)
                    ctx.fill(Path(ellipseIn: CGRect(x: bx - 3.5, y: 196 + dropPhase * 34,
                                                    width: 7, height: 10)),
                             with: .color(Theme.mint))
                    let flaskColor: Color = ph(at: vb) < 8.2 ? Color.white.opacity(0.25)
                        : (ph(at: vb) < 10 ? Color.pink.opacity(0.85) : Color.red.opacity(0.85))
                    var flask = Path()
                    flask.move(to: CGPoint(x: bx - 16, y: 228)); flask.addLine(to: CGPoint(x: bx - 58, y: 298))
                    flask.addLine(to: CGPoint(x: bx + 58, y: 298)); flask.addLine(to: CGPoint(x: bx + 16, y: 228))
                    ctx.fill(flask, with: .color(flaskColor))
                    ctx.stroke(flask, with: .color(.white.opacity(0.8)), lineWidth: 2.4)
                    SimDraw.label(&ctx, "NaOH \(String(format: "%.1f", vb)) mL", at: CGPoint(x: bx, y: 16), color: Theme.mint)
                    SimDraw.label(&ctx, weakAcid ? "CH₃COOH + 酚酞" : "HCl + 酚酞",
                                  at: CGPoint(x: bx, y: 312), size: 11)
                    // 右：pH 曲线
                    let ox = Double(size.width) * 0.48, oy = 36.0, cw = Double(size.width) * 0.46, ch = 238.0
                    var axes = Path()
                    axes.move(to: CGPoint(x: ox, y: oy)); axes.addLine(to: CGPoint(x: ox, y: oy + ch))
                    axes.addLine(to: CGPoint(x: ox + cw, y: oy + ch))
                    ctx.stroke(axes, with: .color(.white.opacity(0.65)), lineWidth: 1.6)
                    for phv in [0.0, 7.0, 14.0] {
                        let y = oy + ch - phv / 14 * ch
                        var grid = Path(); grid.move(to: CGPoint(x: ox, y: y)); grid.addLine(to: CGPoint(x: ox + cw, y: y))
                        ctx.stroke(grid, with: .color(.white.opacity(0.14)),
                                   style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        SimDraw.label(&ctx, "\(Int(phv))", at: CGPoint(x: ox - 14, y: y), size: 10)
                    }
                    var curve = Path()
                    for i in 0...120 {
                        let v = Double(i) / 120 * 50
                        let x = ox + v / 50 * cw
                        let y = oy + ch - min(max(ph(at: v), 0), 14) / 14 * ch
                        if i == 0 { curve.move(to: CGPoint(x: x, y: y)) } else { curve.addLine(to: CGPoint(x: x, y: y)) }
                    }
                    ctx.stroke(curve, with: .color(Theme.mint),
                               style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    let px = ox + vb / 50 * cw
                    let py = oy + ch - min(max(ph(at: vb), 0), 14) / 14 * ch
                    ctx.fill(Path(ellipseIn: CGRect(x: px - 6, y: py - 6, width: 12, height: 12)),
                             with: .color(Theme.amber))
                    ctx.stroke(Path(ellipseIn: CGRect(x: px - 10, y: py - 10, width: 20, height: 20)),
                               with: .color(Theme.amber.opacity(0.6)), lineWidth: 1.6)
                    SimDraw.label(&ctx, "pH = \(String(format: "%.2f", ph(at: vb)))",
                                  at: CGPoint(x: min(px + 44, ox + cw - 30), y: max(py - 18, 18)),
                                  color: Theme.amber)
                    SimDraw.label(&ctx, "V(NaOH)/mL →", at: CGPoint(x: ox + cw / 2, y: oy + ch + 20), size: 11)
                    SimDraw.label(&ctx, "等当点 \(String(format: "%.1f", vEq)) mL",
                                  at: CGPoint(x: ox + min(vEq, 50) / 50 * cw, y: oy + ch + 38),
                                  color: Theme.mint, size: 10)
                }
            }
        } controls: {
            Picker("酸的种类", selection: $weakAcid) {
                Text("强酸 HCl").tag(false); Text("弱酸 CH₃COOH").tag(true)
            }.pickerStyle(.segmented)
            ParamSlider(title: "酸浓度", value: $ca, range: 0.02...0.50,
                        text: String(format: "%.2f mol/L", ca))
            ParamSlider(title: "NaOH 浓度", value: $cb, range: 0.02...0.50,
                        text: String(format: "%.2f mol/L", cb))
            ParamSlider(title: "滴加体积", value: $vb, range: 0...50,
                        text: String(format: "%.1f mL", vb))
            ReadoutChips(items: [("当前 pH", String(format: "%.2f", ph(at: vb))),
                                 ("等当点体积", String(format: "%.1f mL", vEq)),
                                 ("酚酞颜色", ph(at: vb) < 8.2 ? "无色" : (ph(at: vb) < 10 ? "浅粉红" : "红色"))])
            Text(weakAcid ? "弱酸滴定：等当点 pH>7（盐水解），突跃范围小，选酚酞；半等当点 pH=pKa。"
                          : "强酸滴定：等当点 pH=7，突跃范围大，甲基橙/酚酞均可。")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }
}

// MARK: 2 平衡移动

struct EquilibriumSimView: View {
    @State private var temp = 450.0; @State private var pressure = 20.0
    private var conversion: Double {
        // 示意模型：放热反应升温转化率降；加压（气体分子数减小）转化率升
        let base = 0.62 - (temp - 350) / 350 * 0.42 + log10(max(pressure, 1)) / 2.3 * 0.30
        return min(max(base, 0.03), 0.92)
    }
    var body: some View {
        SimScaffold(title: "化学平衡移动",
                    subtitle: "N₂ + 3H₂ ⇌ 2NH₃（ΔH<0）· 勒夏特列原理",
                    steps: ["观察平衡时各组分粒子数与转化率。",
                            "升高温度：平衡向吸热方向（逆反应）移动，氨产率降低但速率加快。",
                            "增大压强：平衡向气体分子数减小方向（正反应）移动。",
                            "工业合成氨取 400~500 ℃、10~30 MPa 并及时分离氨，兼顾速率与产率。"]) {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    let center = CGPoint(x: size.width * 0.34, y: size.height * 0.52)
                    SimDraw.beaker(&ctx, center: center, w: 190, h: 230,
                                   liquid: Color.teal.opacity(0.35), fill: 0.92)
                    let nh3 = Int(conversion * 30)
                    SimDraw.particles(&ctx, center: center, w: 190, h: 230, count: nh3,
                                      time: t, color: Color.green, label: "NH₃")
                    SimDraw.particles(&ctx, center: CGPoint(x: center.x - 34, y: center.y), w: 110, h: 230,
                                      count: max(3, Int((1 - conversion) * 12)), time: t * 0.8,
                                      color: Color.blue, label: "N₂")
                    SimDraw.particles(&ctx, center: CGPoint(x: center.x + 40, y: center.y), w: 110, h: 230,
                                      count: max(6, Int((1 - conversion) * 26)), time: t * 1.25,
                                      color: Color.white, label: "H₂")
                    // 右侧组分柱
                    let items: [(String, Double, Color)] = [
                        ("NH₃", conversion, .green),
                        ("N₂", (1 - conversion) * 0.35, .blue),
                        ("H₂", (1 - conversion) * 0.85, .white),
                    ]
                    for (i, item) in items.enumerated() {
                        let x = size.width * 0.66 + Double(i) * size.width * 0.11
                        let h = 40 + item.1 * 180
                        ctx.fill(Path(roundedRect: CGRect(x: x - 20, y: 272 - h, width: 40, height: h),
                                      cornerRadius: 9), with: .color(item.2.opacity(0.85)))
                        SimDraw.label(&ctx, item.0, at: CGPoint(x: x, y: 292))
                        SimDraw.label(&ctx, "\(Int(item.1 * 100))%", at: CGPoint(x: x, y: 262 - h),
                                      color: Theme.mint, size: 11)
                    }
                    SimDraw.label(&ctx, "转化率 \(Int(conversion * 100))%",
                                  at: CGPoint(x: center.x, y: 24), color: Theme.amber, size: 15)
                }
            }
        } controls: {
            ParamSlider(title: "温度", value: $temp, range: 300...700,
                        text: String(format: "%.0f ℃", temp))
            ParamSlider(title: "压强", value: $pressure, range: 1...60,
                        text: String(format: "%.0f MPa", pressure))
            ReadoutChips(items: [("N₂ 转化率", "\(Int(conversion * 100))%"),
                                 ("升温影响", "逆向移动"),
                                 ("加压影响", "正向移动")])
            Text("催化剂只改变速率、不改变平衡位置与转化率——这是高考高频辨析点。")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }
}

// MARK: 3 原电池

struct GalvanicSimView: View {
    @State private var logZn = -1.0; @State private var logCu = -1.0; @State private var minutes = 10.0
    private var emf: Double { 1.10 - 0.059 / 2 * (logZn - logCu) }
    var body: some View {
        SimScaffold(title: "原电池（锌铜）",
                    subtitle: "Zn + Cu²⁺ = Zn²⁺ + Cu · 盐桥 · 能斯特方程",
                    steps: ["锌片（负极）失电子：Zn − 2e⁻ = Zn²⁺，锌片逐渐溶解。",
                            "电子经外电路流向铜片（正极）：Cu²⁺ + 2e⁻ = Cu，铜片增重。",
                            "盐桥中 K⁺ 移向正极区、NO₃⁻ 移向负极区，保持电中性。",
                            "改变离子浓度，观察电动势按能斯特方程变化。"]) {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    let left = CGPoint(x: size.width * 0.27, y: size.height * 0.62)
                    let right = CGPoint(x: size.width * 0.73, y: size.height * 0.62)
                    SimDraw.beaker(&ctx, center: left, w: 150, h: 170, liquid: Color.gray.opacity(0.5), fill: 0.78)
                    SimDraw.beaker(&ctx, center: right, w: 150, h: 170, liquid: Color.blue, fill: 0.78)
                    ctx.fill(Path(CGRect(x: left.x - 13, y: 92, width: 26, height: 168)),
                             with: .color(Color(white: 0.72)))
                    ctx.fill(Path(CGRect(x: right.x - 13, y: 92, width: 26, height: 168 + minutes * 0.7)),
                             with: .color(Color.orange.opacity(0.9)))
                    SimDraw.label(&ctx, "Zn 负极", at: CGPoint(x: left.x, y: 76))
                    SimDraw.label(&ctx, "Cu 正极", at: CGPoint(x: right.x, y: 76))
                    SimDraw.label(&ctx, "ZnSO₄", at: CGPoint(x: left.x, y: 296), size: 11)
                    SimDraw.label(&ctx, "CuSO₄", at: CGPoint(x: right.x, y: 296), size: 11)
                    // 盐桥
                    var bridge = Path()
                    bridge.move(to: CGPoint(x: left.x + 42, y: 150))
                    bridge.addQuadCurve(to: CGPoint(x: right.x - 42, y: 150),
                                        control: CGPoint(x: size.width / 2, y: 58))
                    ctx.stroke(bridge, with: .color(Color.pink.opacity(0.85)), lineWidth: 13)
                    SimDraw.label(&ctx, "盐桥 KCl", at: CGPoint(x: size.width / 2, y: 96), size: 11)
                    // 导线 + 电子
                    var wire = Path()
                    wire.move(to: CGPoint(x: left.x, y: 92))
                    wire.addLine(to: CGPoint(x: left.x, y: 42))
                    wire.addLine(to: CGPoint(x: right.x, y: 42))
                    wire.addLine(to: CGPoint(x: right.x, y: 92))
                    ctx.stroke(wire, with: .color(Theme.amber), lineWidth: 3)
                    for i in 0..<8 {
                        let ph = SimDraw.frac(t * 0.32 + Double(i) / 8)
                        let x = left.x + ph * (right.x - left.x)
                        ctx.fill(Path(ellipseIn: CGRect(x: x - 7, y: 35, width: 14, height: 14)),
                                 with: .color(Theme.amber))
                        SimDraw.label(&ctx, "e⁻", at: CGPoint(x: x, y: 42), color: .black, size: 8)
                    }
                    SimDraw.particles(&ctx, center: left, w: 150, h: 170, count: 14, time: t,
                                      color: Color.white, label: "Zn²⁺")
                    SimDraw.particles(&ctx, center: right, w: 150, h: 170, count: 14, time: t * 0.9,
                                      color: Color.blue, label: "Cu²⁺")
                    SimDraw.label(&ctx, "E = \(String(format: "%.3f", emf)) V",
                                  at: CGPoint(x: size.width / 2, y: 22), color: Theme.mint, size: 15)
                }
            }
        } controls: {
            ParamSlider(title: "lg c(Zn²⁺)", value: $logZn, range: -3...0,
                        text: String(format: "%.3f mol/L", pow(10, logZn)))
            ParamSlider(title: "lg c(Cu²⁺)", value: $logCu, range: -3...0,
                        text: String(format: "%.3f mol/L", pow(10, logCu)))
            ParamSlider(title: "工作时间", value: $minutes, range: 0...60,
                        text: String(format: "%.0f min", minutes))
            ReadoutChips(items: [("电动势 E", String(format: "%.3f V", emf)),
                                 ("负极", "Zn 溶解"),
                                 ("正极", "Cu 析出")])
        }
    }
}

// MARK: 4 电解池

struct ElectrolysisSimView: View {
    @State private var kind = 0 // 0 CuCl2 1 NaCl 2 H2O
    @State private var voltage = 6.0; @State private var minutes = 10.0
    private var current: Double { max(voltage - 1.2, 0) * 0.45 }
    private var charge: Double { current * minutes * 60 }
    private var productText: String {
        switch kind {
        case 0: return String(format: "Cu %.2f g · Cl₂ %.0f mL", charge / 96485 / 2 * 63.5, charge / 96485 / 2 * 22400)
        case 1: return String(format: "H₂ %.0f mL · Cl₂ %.0f mL", charge / 96485 / 2 * 22400, charge / 96485 / 2 * 22400)
        default: return String(format: "H₂ %.0f mL · O₂ %.0f mL", charge / 96485 / 2 * 22400, charge / 96485 / 4 * 22400)
        }
    }
    var body: some View {
        SimScaffold(title: "电解池",
                    subtitle: "惰性电极电解 · 放电顺序 · 法拉第定律",
                    steps: ["接通直流电源，阳离子移向阴极、阴离子移向阳极。",
                            "阴极得电子（还原），阳极失电子（氧化）——与原电池电极名称别混淆。",
                            "按放电顺序判断产物：阳极 S²⁻>I⁻>Br⁻>Cl⁻>OH⁻；阴极 Ag⁺>Cu²⁺>H⁺>Zn²⁺…",
                            "由 Q=It 与电子守恒计算析出量（法拉第定律）。"]) {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    let center = CGPoint(x: size.width / 2, y: size.height * 0.60)
                    let liquid: Color = kind == 0 ? .teal : (kind == 1 ? Color.white.opacity(0.4) : Color.blue.opacity(0.5))
                    SimDraw.beaker(&ctx, center: center, w: 280, h: 200, liquid: liquid, fill: 0.82)
                    let lx = Double(center.x) - 82, rx = Double(center.x) + 82
                    ctx.fill(Path(CGRect(x: lx - 11, y: 78, width: 22, height: 196)),
                             with: .color(Color(white: 0.35)))
                    ctx.fill(Path(CGRect(x: rx - 11, y: 78, width: 22, height: 196)),
                             with: .color(Color(white: 0.35)))
                    if kind == 0 {
                        ctx.fill(Path(CGRect(x: lx - 15, y: 170, width: 30, height: 104)),
                                 with: .color(Color.orange.opacity(0.9)))
                    }
                    SimDraw.label(&ctx, "阴极（−）", at: CGPoint(x: lx, y: 62))
                    SimDraw.label(&ctx, "阳极（+）", at: CGPoint(x: rx, y: 62))
                    SimDraw.label(&ctx, kind == 0 ? "Cu²⁺→Cu" : "H⁺→H₂↑",
                                  at: CGPoint(x: lx, y: 296), color: Theme.mint, size: 12)
                    SimDraw.label(&ctx, kind == 2 ? "OH⁻→O₂↑" : "Cl⁻→Cl₂↑",
                                  at: CGPoint(x: rx, y: 296), color: Theme.amber, size: 12)
                    var wire = Path()
                    wire.move(to: CGPoint(x: lx, y: 78)); wire.addLine(to: CGPoint(x: lx, y: 36))
                    wire.addLine(to: CGPoint(x: rx, y: 36)); wire.addLine(to: CGPoint(x: rx, y: 78))
                    ctx.stroke(wire, with: .color(Theme.amber), lineWidth: 3)
                    SimDraw.label(&ctx, "直流电源 \(String(format: "%.0f", voltage)) V",
                                  at: CGPoint(x: center.x, y: 22), color: Theme.mint)
                    // 离子迁移
                    for i in 0..<16 {
                        let ph = SimDraw.frac(t * 0.28 + Double(i) / 16)
                        let toLeft = i % 2 == 0
                        let x = toLeft ? rx - 30 - ph * (rx - lx - 60) : lx + 30 + ph * (rx - lx - 60)
                        let y = 150 + Double(i % 5) * 26
                        ctx.fill(Path(ellipseIn: CGRect(x: x - 9, y: y - 9, width: 18, height: 18)),
                                 with: .color(toLeft ? Color.blue.opacity(0.92) : Color.red.opacity(0.92)))
                        SimDraw.label(&ctx, toLeft ? "+" : "−", at: CGPoint(x: x, y: y), size: 12)
                    }
                    SimDraw.particles(&ctx, center: CGPoint(x: rx, y: center.y), w: 60, h: 190,
                                      count: kind == 0 ? 12 : 16, time: t,
                                      color: kind == 2 ? Color.white : Color.green)
                    if kind != 0 {
                        SimDraw.particles(&ctx, center: CGPoint(x: lx, y: center.y), w: 60, h: 190,
                                          count: 16, time: t * 1.1, color: Color.white)
                    }
                }
            }
        } controls: {
            Picker("电解质", selection: $kind) {
                Text("CuCl₂ 溶液").tag(0); Text("饱和食盐水").tag(1); Text("水（加 NaOH）").tag(2)
            }.pickerStyle(.segmented)
            ParamSlider(title: "电压", value: $voltage, range: 0...12,
                        text: String(format: "%.1f V", voltage))
            ParamSlider(title: "通电时间", value: $minutes, range: 0...60,
                        text: String(format: "%.0f min", minutes))
            ReadoutChips(items: [("电流（估算）", String(format: "%.2f A", current)),
                                 ("电荷量 Q", String(format: "%.0f C", charge)),
                                 ("转移电子", String(format: "%.3f mol", charge / 96485))])
            Text("产物（标准状况估算）：\(productText)").font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.teal)
        }
    }
}

// MARK: 5 气体收集

struct GasSimView: View {
    @State private var gas = 0; @State private var rate = 30.0; @State private var seconds = 40.0
    private let gases = ["O₂", "H₂", "CO₂", "Cl₂"]
    private var volume: Double { min(rate * seconds / 60 * 22.4, 500) }
    private var method: String {
        switch gas {
        case 0: return "排水法 / 向上排空气法"
        case 1: return "排水法 / 向下排空气法"
        case 2: return "向上排空气法（不可排水）"
        default: return "向上排空气法 + NaOH 尾气吸收"
        }
    }
    var body: some View {
        SimScaffold(title: "气体收集",
                    subtitle: "按密度与溶解性选收集方法 · 验满与尾气处理",
                    steps: ["先查装置气密性，再装药品；固体加热时试管口略向下倾斜。",
                            "导管伸入集气瓶底部，排尽空气；排水法待气泡连续均匀再收集。",
                            "验满：O₂ 带火星木条、CO₂ 燃着木条、Cl₂ 湿润淀粉碘化钾试纸。",
                            "有毒气体（Cl₂、SO₂、H₂S）必须尾气吸收，防倒吸。"]) {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    let gen = CGPoint(x: size.width * 0.26, y: size.height * 0.62)
                    SimDraw.beaker(&ctx, center: gen, w: 150, h: 175,
                                   liquid: Color.teal.opacity(0.55), fill: 0.72)
                    SimDraw.particles(&ctx, center: gen, w: 150, h: 175,
                                      count: Int(rate / 2.2), time: t, color: Color.white)
                    SimDraw.label(&ctx, "发生装置", at: CGPoint(x: gen.x, y: 300), size: 11)
                    // 导管
                    var tube = Path()
                    tube.move(to: CGPoint(x: gen.x, y: gen.y - 92))
                    tube.addQuadCurve(to: CGPoint(x: size.width * 0.70, y: 128),
                                      control: CGPoint(x: size.width * 0.50, y: 52))
                    ctx.stroke(tube, with: .color(Color.white.opacity(0.75)), lineWidth: 7)
                    ctx.stroke(tube, with: .color(Theme.teal.opacity(0.55)), lineWidth: 3)
                    for i in 0..<8 {
                        let ph = SimDraw.frac(t * rate / 90 + Double(i) / 8)
                        let x = Double(gen.x) + ph * (Double(size.width) * 0.70 - Double(gen.x))
                        let y = (Double(gen.y) - 92) + (128 - (Double(gen.y) - 92)) * ph - sin(ph * .pi) * 42
                        ctx.fill(Path(ellipseIn: CGRect(x: x - 5, y: y - 5, width: 10, height: 10)),
                                 with: .color(gas == 3 ? Color.green : Theme.mint))
                    }
                    // 集气瓶
                    let jar = CGPoint(x: size.width * 0.74, y: size.height * 0.62)
                    let gasColor: Color = gas == 3 ? Color.green.opacity(0.75) : Theme.teal.opacity(0.45)
                    SimDraw.beaker(&ctx, center: jar, w: 150, h: 195, liquid: gasColor,
                                   fill: max(volume / 500, 0.04))
                    SimDraw.label(&ctx, "\(gases[gas]) \(Int(volume)) mL",
                                  at: CGPoint(x: jar.x, y: jar.y - 118), color: Theme.amber, size: 14)
                    SimDraw.label(&ctx, method, at: CGPoint(x: jar.x, y: 300), size: 11)
                    if volume >= 495 {
                        SimDraw.label(&ctx, "已集满 ✓", at: CGPoint(x: jar.x, y: jar.y),
                                      color: .white, size: 17)
                    }
                }
            }
        } controls: {
            Picker("气体", selection: $gas) {
                ForEach(Array(gases.enumerated()), id: \.offset) { i, g in Text(g).tag(i) }
            }.pickerStyle(.segmented)
            ParamSlider(title: "产气速率", value: $rate, range: 2...80,
                        text: String(format: "%.0f mmol/min", rate))
            ParamSlider(title: "收集时间", value: $seconds, range: 0...120,
                        text: String(format: "%.0f s", seconds))
            ReadoutChips(items: [("收集体积", "\(Int(volume)) mL"),
                                 ("收集方法", gas == 1 ? "向下排空气" : "向上排空气"),
                                 ("状态", volume >= 495 ? "已满" : "收集中")])
            Text(method).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.teal)
        }
    }
}

// MARK: 6 焰色试验

struct FlameSimView: View {
    @State private var element = 0; @State private var intensity = 0.8; @State private var cobalt = false
    private let data: [(String, UInt32, String, String)] = [
        ("钠 Na", 0xFACC15, "黄色", "589 nm"), ("钾 K", 0xC084FC, "紫色", "766 nm"),
        ("钙 Ca", 0xF97316, "砖红色", "622 nm"), ("铜 Cu", 0x22C55E, "绿色", "510 nm"),
        ("钡 Ba", 0xA3E635, "黄绿色", "553 nm"), ("锶 Sr", 0xEF4444, "洋红色", "606 nm"),
    ]
    var body: some View {
        SimScaffold(title: "焰色试验",
                    subtitle: "金属元素特征焰色 · 钾的紫色须透过蓝色钴玻璃",
                    steps: ["铂丝（或铁丝）蘸稀盐酸在火焰上灼烧至无色。",
                            "蘸取待测盐溶液，在酒精灯外焰灼烧，观察火焰颜色。",
                            "检验钾元素时透过蓝色钴玻璃滤去钠的黄光干扰。",
                            "每次检验后用稀盐酸洗净铂丝再灼烧。"]) {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    let cx = size.width / 2
                    // 酒精灯
                    ctx.fill(Path(roundedRect: CGRect(x: cx - 52, y: 252, width: 104, height: 52),
                                  cornerRadius: 18), with: .color(Color.blue.opacity(0.55)))
                    ctx.stroke(Path(roundedRect: CGRect(x: cx - 52, y: 252, width: 104, height: 52),
                                      cornerRadius: 18), with: .color(.white.opacity(0.7)), lineWidth: 2)
                    // 火焰三层（外焰/内焰/焰心）+ 焰色
                    let flick = 1 + 0.10 * sin(t * 10) + 0.05 * sin(t * 23)
                    let flameHex = (element == 1 && !cobalt) ? 0xFACC15 : data[element].1
                    for (w, h, alpha) in [(118.0, 205.0, 0.55), (76.0, 150.0, 0.8), (38.0, 88.0, 0.95)] {
                        var flame = Path()
                        flame.move(to: CGPoint(x: cx - w / 2, y: 254))
                        flame.addQuadCurve(to: CGPoint(x: cx + sin(t * 3) * 7, y: 254 - h * flick * (0.55 + intensity * 0.6)),
                                           control: CGPoint(x: cx - w / 2, y: 254 - h * 0.55))
                        flame.addQuadCurve(to: CGPoint(x: cx + w / 2, y: 254),
                                           control: CGPoint(x: cx + w / 2, y: 254 - h * 0.55))
                        flame.closeSubpath()
                        ctx.fill(flame, with: .color(hexColor(flameHex, opacity: alpha * (0.45 + intensity * 0.55))))
                    }
                    // 铂丝
                    var wire = Path()
                    wire.move(to: CGPoint(x: cx + 118, y: 118))
                    wire.addLine(to: CGPoint(x: cx + 14, y: 196))
                    ctx.stroke(wire, with: .color(Color(white: 0.85)), lineWidth: 3.4)
                    ctx.fill(Path(ellipseIn: CGRect(x: cx + 6, y: 190, width: 16, height: 16)),
                             with: .color(hexColor(data[element].1)))
                    if cobalt {
                        ctx.fill(Path(roundedRect: CGRect(x: 26, y: 44, width: 118, height: 150),
                                      cornerRadius: 16), with: .color(Color.blue.opacity(0.5)))
                        ctx.stroke(Path(roundedRect: CGRect(x: 26, y: 44, width: 118, height: 150),
                                          cornerRadius: 16), with: .color(Color.blue.opacity(0.9)), lineWidth: 2.4)
                        SimDraw.label(&ctx, "蓝色钴玻璃", at: CGPoint(x: 85, y: 214), size: 11)
                    }
                    SimDraw.label(&ctx, "\(data[element].0) · \(data[element].2)",
                                  at: CGPoint(x: cx, y: 26), color: hexColor(data[element].1), size: 17)
                    if element == 1 && !cobalt {
                        SimDraw.label(&ctx, "钠黄光干扰：请打开钴玻璃", at: CGPoint(x: cx, y: 50),
                                      color: Theme.amber, size: 12)
                    }
                }
            }
        } controls: {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(data.enumerated()), id: \.offset) { i, d in
                        Button {
                            withAnimation(.spring(response: 0.38, dampingFraction: 0.7)) { element = i }
                        } label: {
                            Text(d.0).font(.subheadline.weight(.bold))
                                .foregroundStyle(element == i ? Color.white : Color.primary)
                                .padding(.horizontal, 14).frame(minHeight: 44)
                                .background(element == i ? AnyShapeStyle(hexColor(d.1)) : AnyShapeStyle(Theme.card),
                                            in: Capsule())
                        }.buttonStyle(PressableStyle(scale: 0.92))
                    }
                }.padding(.vertical, 2)
            }
            ParamSlider(title: "火焰强度", value: $intensity, range: 0.15...1,
                        text: "\(Int(intensity * 100))%")
            Toggle("透过蓝色钴玻璃观察", isOn: $cobalt).tint(Theme.teal)
                .font(.subheadline.weight(.semibold))
            ReadoutChips(items: [("焰色", data[element].2),
                                 ("特征波长", data[element].3),
                                 ("观察方式", cobalt ? "钴玻璃" : "直接观察")])
        }
    }
}

// MARK: 7 反应速率

struct RateSimView: View {
    @State private var temp = 25.0; @State private var conc = 1.0; @State private var catalyst = false
    private var k: Double {
        pow(2.0, (temp - 25) / 10) * conc * (catalyst ? 3.2 : 1) * 0.018
    }
    private func volume(at t: Double) -> Double { 500 * (1 - exp(-k * t)) }
    var body: some View {
        SimScaffold(title: "反应速率",
                    subtitle: "Zn + H₂SO₄ 产气曲线 · 温度/浓度/催化剂",
                    steps: ["相同锌粒分别加入不同浓度硫酸，记录气体体积随时间变化。",
                            "曲线斜率即瞬时速率；温度每升高 10 ℃，速率约增大 2~4 倍。",
                            "增大浓度、增大接触面积、使用催化剂均加快反应。",
                            "注意：改变浓度不改变最终产气总量（锌量相同时）。"]) {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    let flask = CGPoint(x: size.width * 0.24, y: size.height * 0.60)
                    SimDraw.beaker(&ctx, center: flask, w: 150, h: 185,
                                   liquid: Color.teal.opacity(0.55), fill: 0.74)
                    SimDraw.particles(&ctx, center: flask, w: 150, h: 185,
                                      count: min(Int(k * 900) + 4, 42), time: t, color: Color.white)
                    SimDraw.label(&ctx, "Zn + H₂SO₄", at: CGPoint(x: flask.x, y: 302), size: 11)
                    // 曲线
                    let ox = size.width * 0.47, oy = 34.0, cw = size.width * 0.46, ch = 232.0
                    var axes = Path()
                    axes.move(to: CGPoint(x: ox, y: oy)); axes.addLine(to: CGPoint(x: ox, y: oy + ch))
                    axes.addLine(to: CGPoint(x: ox + cw, y: oy + ch))
                    ctx.stroke(axes, with: .color(.white.opacity(0.65)), lineWidth: 1.6)
                    var curve = Path()
                    for i in 0...100 {
                        let tt = Double(i) / 100 * 180
                        let x = ox + tt / 180 * cw
                        let y = oy + ch - volume(at: tt) / 520 * ch
                        if i == 0 { curve.move(to: CGPoint(x: x, y: y)) } else { curve.addLine(to: CGPoint(x: x, y: y)) }
                    }
                    ctx.stroke(curve, with: .color(Theme.mint),
                               style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    // 切线（瞬时速率）
                    let t0 = 30.0
                    let slope = 500 * k * exp(-k * t0)
                    let px = ox + t0 / 180 * cw, py = oy + ch - volume(at: t0) / 520 * ch
                    var tangent = Path()
                    tangent.move(to: CGPoint(x: px - 34, y: py + slope * 34 / 180 * cw / (520 / ch) * 0.14))
                    tangent.addLine(to: CGPoint(x: px + 34, y: py - slope * 34 / 180 * cw / (520 / ch) * 0.14))
                    ctx.stroke(tangent, with: .color(Theme.amber),
                               style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                    ctx.fill(Path(ellipseIn: CGRect(x: px - 5, y: py - 5, width: 10, height: 10)),
                             with: .color(Theme.amber))
                    SimDraw.label(&ctx, "切线斜率=瞬时速率", at: CGPoint(x: ox + cw * 0.62, y: 52),
                                  color: Theme.amber, size: 11)
                    SimDraw.label(&ctx, "V(H₂)/mL", at: CGPoint(x: ox + 30, y: 20), size: 11)
                    SimDraw.label(&ctx, "t/s →", at: CGPoint(x: ox + cw / 2, y: oy + ch + 22), size: 11)
                }
            }
        } controls: {
            ParamSlider(title: "温度", value: $temp, range: 5...80,
                        text: String(format: "%.0f ℃", temp))
            ParamSlider(title: "硫酸浓度", value: $conc, range: 0.2...3,
                        text: String(format: "%.1f mol/L", conc))
            Toggle("加入催化剂（CuSO₄ 溶液）", isOn: $catalyst).tint(Theme.teal)
                .font(.subheadline.weight(.semibold))
            ReadoutChips(items: [("初始速率", String(format: "%.1f mL/s", 500 * k)),
                                 ("60 s 产气", "\(Int(volume(at: 60))) mL"),
                                 ("相对速率", String(format: "%.1f×", k / 0.018))])
        }
    }
}

// MARK: 8 胶体

struct ColloidSimView: View {
    @State private var particleSize = 40.0; @State private var electrolyte = 0.0
    @State private var laser = true
    private var beamBrightness: Double {
        let sizeFactor = particleSize < 1 ? 0.05 : (particleSize > 100 ? 0.25 : min(particleSize / 60, 1))
        return laser ? sizeFactor * max(1 - electrolyte / 12, 0.05) : 0
    }
    private var systemType: String {
        particleSize < 1 ? "溶液（<1 nm）" : (particleSize <= 100 ? "胶体（1~100 nm）" : "浊液（>100 nm）")
    }
    var body: some View {
        SimScaffold(title: "胶体与丁达尔效应",
                    subtitle: "Fe(OH)₃ 胶体 · 激光光路 · 电解质聚沉",
                    steps: ["向沸水中逐滴加入饱和 FeCl₃ 溶液，继续煮沸至红褐色，制得 Fe(OH)₃ 胶体。",
                            "激光笔照射：胶体出现光亮通路（丁达尔效应），溶液无此现象。",
                            "加入电解质中和胶粒电荷，胶体聚沉产生沉淀。",
                            "胶粒带电可电泳；渗析可提纯胶体（半透膜）。"]) {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    let center = CGPoint(x: size.width * 0.56, y: size.height * 0.56)
                    SimDraw.beaker(&ctx, center: center, w: 215, h: 225,
                                   liquid: Color.brown.opacity(0.75), fill: 0.86)
                    SimDraw.label(&ctx, "Fe(OH)₃ 胶体", at: CGPoint(x: center.x, y: 302), size: 12)
                    // 激光笔
                    ctx.fill(Path(roundedRect: CGRect(x: 18, y: center.y - 13, width: 74, height: 26),
                                  cornerRadius: 9), with: .color(Color(white: 0.25)))
                    SimDraw.label(&ctx, "激光", at: CGPoint(x: 55, y: center.y), size: 11)
                    if laser {
                        var beam = Path()
                        beam.move(to: CGPoint(x: 92, y: center.y))
                        beam.addLine(to: CGPoint(x: center.x + 150, y: center.y - 6))
                        ctx.stroke(beam, with: .color(Color.red.opacity(0.22 + beamBrightness * 0.4)),
                                   lineWidth: 15)
                        ctx.stroke(beam, with: .color(Color.red.opacity(0.35 + beamBrightness * 0.65)),
                                   lineWidth: 3.2)
                    }
                    // 胶粒布朗运动 + 聚沉
                    let settle = min(electrolyte / 10, 1)
                    for i in 0..<30 {
                        let r1 = SimDraw.frac(sin(Double(i) * 127.1) * 43758.5)
                        let r2 = SimDraw.frac(sin(Double(i) * 311.7) * 12543.2)
                        let x = center.x + (r1 - 0.5) * 175 + sin(t * 1.7 + Double(i) * 2.1) * (5 - settle * 4)
                        let y0 = center.y - 82 + r2 * 160 + cos(t * 1.3 + Double(i)) * 4
                        let y = y0 + settle * (center.y + 92 - y0) * 0.82
                        let r = 2.5 + min(particleSize, 120) / 22 + settle * 3
                        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                                 with: .color(Color.orange.opacity(0.92)))
                    }
                    SimDraw.label(&ctx, systemType, at: CGPoint(x: center.x, y: 26),
                                  color: Theme.amber, size: 15)
                    SimDraw.label(&ctx, beamBrightness > 0.35 ? "丁达尔效应明显 ✓" : "光路不明显",
                                  at: CGPoint(x: center.x, y: 50), color: Theme.mint, size: 12)
                }
            }
        } controls: {
            ParamSlider(title: "分散质粒径", value: $particleSize, range: 0.2...180,
                        text: String(format: "%.0f nm", particleSize))
            ParamSlider(title: "电解质加入量", value: $electrolyte, range: 0...12,
                        text: String(format: "%.1f mL", electrolyte))
            Toggle("激光笔照射", isOn: $laser).tint(Theme.teal)
                .font(.subheadline.weight(.semibold))
            ReadoutChips(items: [("分散系", systemType),
                                 ("光路亮度", "\(Int(beamBrightness * 100))%"),
                                 ("状态", electrolyte > 7 ? "已聚沉" : "稳定胶体")])
        }
    }
}
