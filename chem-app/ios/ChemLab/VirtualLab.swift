import SwiftUI

// MARK: - 虚拟实验模拟（8 个可交互模拟：装置类 5 个为 SceneKit 真 3D，滴定/平衡/速率为数据曲线图）

struct SimInfo: Identifiable {
    var id: String; var title: String; var subtitle: String; var icon: String; var gradientIndex: Int
}

enum VirtualLabCatalog {
    static let all: [SimInfo] = [
        SimInfo(id: "titration", title: "酸碱滴定曲线", subtitle: "强/弱酸 · pH 实时曲线 · 指示剂变色", icon: chemSymbol("chart.xyaxis.line"), gradientIndex: 0),
        SimInfo(id: "equilibrium", title: "化学平衡移动", subtitle: "合成氨 · 温度/压强 · 勒夏特列", icon: "arrow.left.arrow.right", gradientIndex: 1),
        SimInfo(id: "galvanic", title: "原电池（锌铜）", subtitle: "电子/离子流 · 能斯特方程", icon: "bolt.fill", gradientIndex: 3),
        SimInfo(id: "electrolysis", title: "电解池", subtitle: "CuCl₂/食盐水/水 · 法拉第定律", icon: chemSymbol("battery.100percent.bolt"), gradientIndex: 2),
        SimInfo(id: "gas", title: "气体收集", subtitle: "O₂/H₂/CO₂/Cl₂ · 收集方法选择", icon: chemSymbol("bubbles.and.sparkles.fill"), gradientIndex: 5),
        SimInfo(id: "flame", title: "焰色试验", subtitle: "六种金属 · 钴玻璃 · 波长", icon: "flame.fill", gradientIndex: 4),
        SimInfo(id: "rate", title: "反应速率", subtitle: "温度/浓度/催化剂 · 产气曲线", icon: "gauge.with.needle.fill", gradientIndex: 1),
        SimInfo(id: "colloid", title: "胶体与丁达尔", subtitle: "激光光路 · 聚沉 · 粒径", icon: chemSymbol("light.beacon.max.fill"), gradientIndex: 0),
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
                        Image(systemName: chemSymbol("cube.transparent.fill")).font(.title).foregroundStyle(.white)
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
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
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
    var title: String; var subtitle: String
    var equations: [EquationItem] = []
    var phenomenon: String = ""
    var steps: [String]
    @ViewBuilder var canvas: () -> CanvasContent
    @ViewBuilder var controls: () -> Controls
    @State private var step = 0
    @State private var fullscreen = false
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.title3.bold()).foregroundStyle(.white)
                    Text(subtitle).font(.footnote).foregroundStyle(.white.opacity(0.88))
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                ZStack(alignment: .topTrailing) {
                    canvas()
                    Button { fullscreen = true } label: {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(.black.opacity(0.4), in: Circle())
                            .contentShape(Circle())
                    }
                    .accessibilityLabel("全屏横屏演示")
                    .padding(10)
                }
                    .frame(height: 320)
                    .background(LinearGradient(colors: [Color(red: 0.01, green: 0.09, blue: 0.12),
                                                        Color(red: 0.02, green: 0.20, blue: 0.22)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(Theme.teal.opacity(0.35), lineWidth: 1))
                    .clipped()
                // 图示下方：完整方程式 + 离子/电极方程式 + 现象对应
                EquationListSection(title: "反应方程式", items: equations,
                                    emptyNote: equations.isEmpty && !phenomenon.isEmpty
                                        ? phenomenon : nil)
                if !equations.isEmpty && !phenomenon.isEmpty {
                    DetailSection(title: "现象对应", icon: "eye", text: phenomenon)
                }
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
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .bottomTabClearance()
        .fullScreenCover(isPresented: $fullscreen) {
            ZStack(alignment: .topTrailing) {
                Color.black.ignoresSafeArea()
                canvas().ignoresSafeArea()
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(.white)
                    Text("步骤 \(step + 1)/\(steps.count)：\(steps[min(step, steps.count - 1)])")
                        .font(.subheadline).foregroundStyle(Theme.mint)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(14)
                .background(.black.opacity(0.45),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .allowsHitTesting(false)
                Button { fullscreen = false } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title).foregroundStyle(.white)
                        .frame(width: 52, height: 52).contentShape(Circle())
                }
                .accessibilityLabel("退出全屏")
                .padding()
            }
            .onAppear { Orientation.request(.landscape) }
            .onDisappear { Orientation.request(.portrait) }
        }
    }
}

/// 参数滑杆（统一清晰版式：标题/数值一行，滑杆整行）
struct ParamSlider: View {
    var title: String; @Binding var value: Double
    var range: ClosedRange<Double>; var text: String
    var body: some View {
        ParamSliderRow(title: title, value: $value, range: range, valueText: text)
    }
}

/// 实时读数（同名去重 + 自适应网格）
struct ReadoutChips: View {
    var items: [(String, String)]
    var body: some View { ReadoutGrid(items: items) }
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
                ctx.draw(Text(label).font(.system(size: 9, weight: .bold)).foregroundColor(.white),
                         at: CGPoint(x: x, y: y), anchor: .center)
            }
        }
    }
    static func frac(_ v: Double) -> Double { v - floor(v) }
    static func label(_ ctx: inout GraphicsContext, _ text: String, at pt: CGPoint,
                      color: Color = .white, size: Double = 12) {
        ctx.draw(Text(text).font(.system(size: size, weight: .bold)).foregroundColor(color),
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
                    equations: weakAcid
                        ? [EquationItem(equation: "CH₃COOH + NaOH = CH₃COONa + H₂O", note: "酚酞由无色变浅粉红且半分钟不褪色", kind: "化学方程式"),
                           EquationItem(equation: "CH₃COOH + OH⁻ = CH₃COO⁻ + H₂O", kind: "离子方程式")]
                        : [EquationItem(equation: "HCl + NaOH = NaCl + H₂O", note: "酚酞由无色变浅粉红且半分钟不褪色", kind: "化学方程式"),
                           EquationItem(equation: "H⁺ + OH⁻ = H₂O", kind: "离子方程式")],
                    phenomenon: "滴加 NaOH 时 pH 缓慢上升，化学计量点附近出现突跃；弱酸滴定突跃范围较小、计量点 pH > 7。",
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
                    equations: [EquationItem(equation: "N₂ + 3H₂ ⇌ 2NH₃", condition: "高温高压催化剂", note: "正反应放热、气体体积减小", kind: "化学方程式")],
                    phenomenon: "升温平衡逆向移动、N₂ 转化率降低；加压平衡正向移动、转化率升高；催化剂只加快到达平衡，不改变转化率。",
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
                    equations: [EquationItem(equation: "Zn + CuSO₄ = ZnSO₄ + Cu", note: "锌片溶解，铜片析出红色铜，电流表偏转", kind: "化学方程式"),
                                EquationItem(equation: "Zn - 2e⁻ = Zn²⁺", note: "负极（氧化）", kind: "电极反应"),
                                EquationItem(equation: "Cu²⁺ + 2e⁻ = Cu", note: "正极（还原）", kind: "电极反应"),
                                EquationItem(equation: "Zn + Cu²⁺ = Zn²⁺ + Cu", kind: "离子方程式")],
                    phenomenon: "电子经导线由锌极流向铜极，盐桥中阳离子移向正极区、阴离子移向负极区，保持电荷平衡。",
                    steps: ["锌片（负极）失电子：Zn − 2e⁻ = Zn²⁺，锌片逐渐溶解。",
                            "电子经外电路流向铜片（正极）：Cu²⁺ + 2e⁻ = Cu，铜片增重。",
                            "盐桥中 K⁺ 移向正极区、NO₃⁻ 移向负极区，保持电中性。",
                            "改变离子浓度，观察电动势按能斯特方程变化。"]) {
            ZStack(alignment: .top) {
                VirtualScene3DView(sceneID: "galvanic", kind: .galvanic,
                                   params: VirtualSceneParams(
                                       progress: min(minutes / 60, 1),
                                       intensity: min(max(emf, 0), 1.4)))
                Text("E = \(String(format: "%.3f", emf)) V · 真 3D（拖动旋转）")
                    .font(.subheadline.bold()).foregroundStyle(Theme.mint)
                    .padding(.top, 10).allowsHitTesting(false)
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
                    equations: kind == 0
                        ? [EquationItem(equation: "CuCl₂ = Cu + Cl₂↑", condition: "通电", note: "阴极红色铜，阳极黄绿色气体", kind: "化学方程式"),
                           EquationItem(equation: "Cu²⁺ + 2e⁻ = Cu", note: "阴极", kind: "电极反应"),
                           EquationItem(equation: "2Cl⁻ - 2e⁻ = Cl₂↑", note: "阳极", kind: "电极反应")]
                        : (kind == 1
                           ? [EquationItem(equation: "2NaCl + 2H₂O = 2NaOH + H₂↑ + Cl₂↑", condition: "通电", note: "阴极区酚酞变红，阳极黄绿色气体", kind: "化学方程式"),
                              EquationItem(equation: "2H⁺ + 2e⁻ = H₂↑", note: "阴极", kind: "电极反应"),
                              EquationItem(equation: "2Cl⁻ - 2e⁻ = Cl₂↑", note: "阳极", kind: "电极反应")]
                           : [EquationItem(equation: "2H₂O = 2H₂↑ + O₂↑", condition: "通电", note: "阴极与阳极气体体积比约 2∶1", kind: "化学方程式"),
                              EquationItem(equation: "2H⁺ + 2e⁻ = H₂↑", note: "阴极", kind: "电极反应"),
                              EquationItem(equation: "4OH⁻ - 4e⁻ = O₂↑ + 2H₂O", note: "阳极", kind: "电极反应")]),
                    phenomenon: "阳离子移向阴极得电子（还原），阴离子移向阳极失电子（氧化）；析出量由电荷量 Q = It 与电子守恒决定。",
                    steps: ["接通直流电源，阳离子移向阴极、阴离子移向阳极。",
                            "阴极得电子（还原），阳极失电子（氧化）——与原电池电极名称别混淆。",
                            "按放电顺序判断产物：阳极 S²⁻>I⁻>Br⁻>Cl⁻>OH⁻；阴极 Ag⁺>Cu²⁺>H⁺>Zn²⁺…",
                            "由 Q=It 与电子守恒计算析出量（法拉第定律）。"]) {
            ZStack(alignment: .top) {
                VirtualScene3DView(sceneID: "electrolysis-\(kind)", kind: .electrolysis,
                                   params: VirtualSceneParams(
                                       progress: min(minutes / 60, 1),
                                       intensity: voltage / 12,
                                       colorHex: kind == 0 ? 0x0E7490 : (kind == 1 ? 0xE0F2FE : 0x38BDF8),
                                       value: Double(kind)))
                Text("直流电源 \(String(format: "%.0f", voltage)) V · 真 3D（拖动旋转）")
                    .font(.subheadline.bold()).foregroundStyle(Theme.mint)
                    .padding(.top, 10).allowsHitTesting(false)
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
                    equations: gas == 0
                        ? [EquationItem(equation: "2H₂O₂ = 2H₂O + O₂↑", condition: "催化剂", note: "带火星木条复燃验满", kind: "化学方程式")]
                        : (gas == 1
                           ? [EquationItem(equation: "Zn + H₂SO₄ = ZnSO₄ + H₂↑", note: "点燃前须验纯", kind: "化学方程式"),
                              EquationItem(equation: "Zn + 2H⁺ = Zn²⁺ + H₂↑", kind: "离子方程式")]
                           : (gas == 2
                              ? [EquationItem(equation: "CaCO₃ + 2HCl = CaCl₂ + H₂O + CO₂↑", note: "澄清石灰水变浑浊", kind: "化学方程式"),
                                 EquationItem(equation: "CaCO₃ + 2H⁺ = Ca²⁺ + H₂O + CO₂↑", kind: "离子方程式")]
                              : [EquationItem(equation: "MnO₂ + 4HCl(浓) = MnCl₂ + Cl₂↑ + 2H₂O", condition: "加热", note: "黄绿色气体，尾气用 NaOH 吸收", kind: "化学方程式"),
                                 EquationItem(equation: "MnO₂ + 4H⁺ + 2Cl⁻ = Mn²⁺ + Cl₂↑ + 2H₂O", condition: "加热", kind: "离子方程式")])),
                    phenomenon: "密度比空气大且不与空气反应的气体用向上排空气法；难溶于水的气体可用排水法；有毒气体必须尾气吸收。",
                    steps: ["先查装置气密性，再装药品；固体加热时试管口略向下倾斜。",
                            "导管伸入集气瓶底部，排尽空气；排水法待气泡连续均匀再收集。",
                            "验满：O₂ 带火星木条、CO₂ 燃着木条、Cl₂ 湿润淀粉碘化钾试纸。",
                            "有毒气体（Cl₂、SO₂、H₂S）必须尾气吸收，防倒吸。"]) {
            ZStack(alignment: .top) {
                VirtualScene3DView(sceneID: "gas-\(gas)", kind: .gas,
                                   params: VirtualSceneParams(
                                       progress: volume / 500,
                                       intensity: rate / 80,
                                       colorHex: gas == 3 ? 0x22C55E : 0x5EEAD4))
                VStack(spacing: 3) {
                    Text("\(gases[gas]) \(Int(volume)) mL\(volume >= 495 ? " · 已集满 ✓" : "")")
                        .font(.subheadline.bold()).foregroundStyle(Theme.amber)
                    Text(method).font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                }.padding(.top, 10).allowsHitTesting(false)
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
                    equations: [],
                    phenomenon: "焰色试验是物理变化（金属元素电子跃迁发光），无化学方程式：钠黄色、钾紫色（透过蓝色钴玻璃）、钙砖红色、铜绿色。",
                    steps: ["铂丝（或铁丝）蘸稀盐酸在火焰上灼烧至无色。",
                            "蘸取待测盐溶液，在酒精灯外焰灼烧，观察火焰颜色。",
                            "检验钾元素时透过蓝色钴玻璃滤去钠的黄光干扰。",
                            "每次检验后用稀盐酸洗净铂丝再灼烧。"]) {
            ZStack(alignment: .top) {
                VirtualScene3DView(sceneID: "flame-\(element)-\(cobalt)", kind: .flame,
                                   params: VirtualSceneParams(
                                       intensity: intensity,
                                       colorHex: (element == 1 && !cobalt) ? 0xFACC15 : data[element].1,
                                       flag: cobalt))
                VStack(spacing: 3) {
                    Text("\(data[element].0) · \(data[element].2)")
                        .font(.headline).foregroundStyle(hexColor(data[element].1))
                    if element == 1 && !cobalt {
                        Text("钠黄光干扰：请打开钴玻璃")
                            .font(.caption.weight(.bold)).foregroundStyle(Theme.amber)
                    }
                }.padding(.top, 10).allowsHitTesting(false)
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
                    equations: [EquationItem(equation: "Zn + H₂SO₄ = ZnSO₄ + H₂↑", note: "锌粒表面产生气泡，曲线斜率即速率", kind: "化学方程式"),
                                EquationItem(equation: "Zn + 2H⁺ = Zn²⁺ + H₂↑", kind: "离子方程式")],
                    phenomenon: "温度越高、硫酸浓度越大，产气曲线越陡；加入 CuSO₄ 形成原电池加快反应；气体总量由锌与酸的量决定。",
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
                    equations: [EquationItem(equation: "FeCl₃ + 3H₂O = Fe(OH)₃(胶体) + 3HCl", condition: "加热", note: "红褐色胶体，激光照射出现光亮通路", kind: "化学方程式"),
                                EquationItem(equation: "Fe³⁺ + 3H₂O = Fe(OH)₃(胶体) + 3H⁺", condition: "加热", kind: "离子方程式")],
                    phenomenon: "胶粒直径 1~100 nm 产生丁达尔效应；加入电解质中和胶粒电荷发生聚沉；溶液无丁达尔效应，浊液不透光。",
                    steps: ["向沸水中逐滴加入饱和 FeCl₃ 溶液，继续煮沸至红褐色，制得 Fe(OH)₃ 胶体。",
                            "激光笔照射：胶体出现光亮通路（丁达尔效应），溶液无此现象。",
                            "加入电解质中和胶粒电荷，胶体聚沉产生沉淀。",
                            "胶粒带电可电泳；渗析可提纯胶体（半透膜）。"]) {
            ZStack(alignment: .top) {
                VirtualScene3DView(sceneID: "colloid", kind: .colloid,
                                   params: VirtualSceneParams(
                                       progress: min(electrolyte / 10, 1),
                                       intensity: beamBrightness,
                                       flag: laser,
                                       value: particleSize))
                VStack(spacing: 3) {
                    Text(systemType).font(.headline).foregroundStyle(Theme.amber)
                    Text(beamBrightness > 0.35 ? "丁达尔效应明显 ✓" : "光路不明显")
                        .font(.caption.weight(.bold)).foregroundStyle(Theme.mint)
                }.padding(.top, 10).allowsHitTesting(false)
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
