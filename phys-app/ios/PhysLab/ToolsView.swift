import SwiftUI

// MARK: - 公式库

/// 公式页：分类筛选 + 搜索 + 详情（表达式/含义/变量/适用条件）。
struct FormulasView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }

    @State private var category = "全部"
    @State private var query = ""

    private var filtered: [FormulaItem] {
        store.data.formulas.filter { f in
            (category == "全部" || f.category == category)
                && (query.isEmpty
                    || f.title.localizedCaseInsensitiveContains(query)
                    || f.expression.localizedCaseInsensitiveContains(query)
                    || f.tags.contains { $0.localizedCaseInsensitiveContains(query) })
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                CategoryChips(categories: store.formulaCategories,
                              selection: $category)
                Text("共 \(filtered.count) 条公式")
                    .font(.caption).foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                if filtered.isEmpty {
                    EmptyStateView(icon: "function", title: "没有符合条件的公式",
                                   message: "换个分类或关键词试试。")
                } else {
                    LazyVGrid(columns: PhysLayout.columns(regular: isRegular,
                                                          minimum: 360),
                              spacing: 12) {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { i, f in
                            NavigationLink(value: f) { FormulaRow(formula: f) }
                                .buttonStyle(PressableStyle())
                                .staggered(i)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
            .adaptivePage(regularMax: 1180, compactHorizontal: 0,
                          regularHorizontal: 8)
            .padding(.vertical, 12)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("公式库")
        .searchable(text: $query, prompt: "搜索公式，如：单摆、电动势")
    }
}

struct FormulaRow: View {
    var formula: FormulaItem
    @EnvironmentObject private var store: DataStore

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(formula.title)
                        .font(.headline).foregroundStyle(Color.primary).lineLimit(1)
                    if store.isFavorite(formula.favoriteKey) {
                        Image(systemName: "star.fill")
                            .font(.caption).foregroundStyle(Theme.amber)
                    }
                }
                PhysFormulaText(expression: formula.expression,
                                fontSize: 19)
                    .foregroundStyle(Theme.accent)
                HStack(spacing: 6) {
                    TagPill(text: formula.category,
                            color: Theme.categoryColor(formula.category))
                    if !formula.conditions.isEmpty {
                        TagPill(text: formula.conditions, color: Color.secondary)
                    }
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .physCard(padding: 14)
    }
}

struct FormulaDetailView: View {
    var formula: FormulaItem
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }


    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        TagPill(text: formula.category,
                                color: Theme.categoryColor(formula.category))
                        ForEach(formula.tags.prefix(3), id: \.self) { tag in
                            TagPill(text: tag, color: Theme.accent)
                        }
                    }
                    }
                    Text(formula.title).font(.title2.weight(.bold))
                }
                PhysFormulaText(expression: formula.expression,
                                fontSize: 30, weight: .bold)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 22)
                    .background(Theme.heroGradient,
                                in: RoundedRectangle(cornerRadius: Theme.corner,
                                                     style: .continuous))
                    .foregroundStyle(.white)
                if !formula.meaning.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "物理含义", color: Theme.accent)
                        PhysRichText(formula.meaning, fontSize: 17)
                    }
                    .physCard()
                }
                if !formula.variables.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "变量说明",
                                      color: Color(red: 0.05, green: 0.62, blue: 0.75))
                        ForEach(formula.variables, id: \.self) { v in
                            HStack(spacing: 10) {
                                Circle().fill(Theme.accent).frame(width: 7, height: 7)
                                PhysRichText(v, fontSize: 15)
                                Spacer(minLength: 0)
                            }
                        }
                    }
                    .physCard()
                }
                if !formula.conditions.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "适用条件", color: Theme.amber)
                        PhysRichText(formula.conditions, fontSize: 17)
                    }
                    .physCard()
                }
                PhysExampleSectionView(topic: formula.title)
            }
            .adaptivePage(regularMax: 980)
            .padding(.vertical, 16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(formula.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                FavoriteButton(isFavorite: store.isFavorite(formula.favoriteKey)) {
                    store.toggleFavorite(formula.favoriteKey)
                }
            }
        }
        .onAppear { store.markViewed(formula.favoriteKey) }
    }
}

// MARK: - 常数表

struct ConstantsView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }

    @State private var query = ""

    private var filtered: [ConstantItem] {
        store.data.constants.filter {
            query.isEmpty
                || $0.name.localizedCaseInsensitiveContains(query)
                || $0.symbol.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("常用物理常数（高考常用近似值）")
                    .font(.caption).foregroundStyle(.secondary)
                if filtered.isEmpty {
                    EmptyStateView(icon: "number.square", title: "没有找到常数",
                                   message: "换个名称或符号试试。")
                } else {
                    LazyVGrid(columns: PhysLayout.columns(regular: isRegular,
                                                          minimum: 360),
                              spacing: 12) {
                    ForEach(Array(filtered.enumerated()), id: \.element.id) { i, c in
                        HStack(spacing: 14) {
                            Text(c.symbol)
                                .font(.title3.weight(.bold).monospaced())
                                .foregroundStyle(.white)
                                .frame(width: 56, height: 56)
                                .background(Theme.tileGradient(i),
                                            in: RoundedRectangle(cornerRadius: 16,
                                                                 style: .continuous))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(c.name).font(.headline)
                                Text("\(c.value) \(c.unit)")
                                    .font(.subheadline.monospaced())
                                    .foregroundStyle(Theme.accent)
                                if !c.note.isEmpty {
                                    PhysRichText(c.note, fontSize: 12, color: .secondary)
                                }
                            }
                            Spacer(minLength: 0)
                        }
                        .physCard(padding: 14)
                        .staggered(i)
                    }
                    }
                }
            }
            .adaptivePage(regularMax: 1180)
            .padding(.vertical, 16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("常数表")
        .searchable(text: $query, prompt: "搜索常数名称或符号")
    }
}

// MARK: - 计算工具（数据驱动小计算器，全部可算）

struct CalcInput: Identifiable {
    var id: String { label }
    var label: String
    var unit: String
    var defaultValue: Double
}

struct CalcOutput: Identifiable {
    var id: String { label }
    var label: String
    var value: Double
    var unit: String
}

struct CalcTool: Identifiable {
    var id: String
    var title: String
    var icon: String
    var group: String
    var note: String
    var inputs: [CalcInput]
    var compute: ([Double]) -> [CalcOutput]
}

enum CalcTools {
    static let all: [CalcTool] = [
        CalcTool(id: "pendulum", title: "单摆周期", icon: "metronome.fill",
                 group: "波动与振动", note: "T=2π√(L/g)，摆角小于 5° 时成立。",
                 inputs: [CalcInput(label: "摆长 L", unit: "m", defaultValue: 1.0),
                          CalcInput(label: "重力加速度 g", unit: "m/s²", defaultValue: 9.8)]) { v in
            let t = 2 * .pi * sqrt(max(v[0], 0) / max(v[1], 0.01))
            return [CalcOutput(label: "周期 T", value: t, unit: "s"),
                    CalcOutput(label: "频率 f", value: t > 0 ? 1 / t : 0, unit: "Hz")]
        },
        CalcTool(id: "wave", title: "波速与波长", icon: "waveform.path.ecg",
                 group: "波动与振动", note: "v=λf，波速由介质决定、频率由波源决定。",
                 inputs: [CalcInput(label: "波长 λ", unit: "m", defaultValue: 0.5),
                          CalcInput(label: "频率 f", unit: "Hz", defaultValue: 20)]) { v in
            [CalcOutput(label: "波速 v", value: v[0] * v[1], unit: "m/s"),
             CalcOutput(label: "周期 T", value: v[1] != 0 ? 1 / v[1] : 0, unit: "s")]
        },
        CalcTool(id: "freefall", title: "自由落体", icon: "arrow.down.to.line",
                 group: "运动学", note: "h=½gt²，落地速度 v=gt（不计空气阻力）。",
                 inputs: [CalcInput(label: "下落高度 h", unit: "m", defaultValue: 20),
                          CalcInput(label: "重力加速度 g", unit: "m/s²", defaultValue: 10)]) { v in
            let t = sqrt(2 * max(v[0], 0) / max(v[1], 0.01))
            return [CalcOutput(label: "下落时间 t", value: t, unit: "s"),
                    CalcOutput(label: "落地速度 v", value: v[1] * t, unit: "m/s")]
        },
        CalcTool(id: "uniform", title: "匀变速直线运动", icon: "speedometer",
                 group: "运动学", note: "v=v₀+at，x=v₀t+½at²。",
                 inputs: [CalcInput(label: "初速度 v₀", unit: "m/s", defaultValue: 5),
                          CalcInput(label: "加速度 a", unit: "m/s²", defaultValue: 2),
                          CalcInput(label: "时间 t", unit: "s", defaultValue: 3)]) { v in
            [CalcOutput(label: "末速度 v", value: v[0] + v[1] * v[2], unit: "m/s"),
             CalcOutput(label: "位移 x", value: v[0] * v[2] + 0.5 * v[1] * v[2] * v[2], unit: "m")]
        },
        CalcTool(id: "projectile", title: "平抛运动", icon: "arrow.up.right.circle.fill",
                 group: "运动学", note: "水平匀速、竖直自由落体，t=√(2h/g)。",
                 inputs: [CalcInput(label: "初速度 v₀", unit: "m/s", defaultValue: 10),
                          CalcInput(label: "抛出高度 h", unit: "m", defaultValue: 20),
                          CalcInput(label: "重力加速度 g", unit: "m/s²", defaultValue: 10)]) { v in
            let t = sqrt(2 * max(v[1], 0) / max(v[2], 0.01))
            return [CalcOutput(label: "飞行时间 t", value: t, unit: "s"),
                    CalcOutput(label: "水平射程 x", value: v[0] * t, unit: "m"),
                    CalcOutput(label: "落地竖直速度", value: v[2] * t, unit: "m/s")]
        },
        CalcTool(id: "tape", title: "纸带加速度", icon: "ruler.fill",
                 group: "运动学", note: "逐差法思想：a=Δx/T²，Δx 为相邻计数点位移差。",
                 inputs: [CalcInput(label: "位移差 Δx", unit: "cm", defaultValue: 1.6),
                          CalcInput(label: "计数点时间间隔 T", unit: "s", defaultValue: 0.1)]) { v in
            [CalcOutput(label: "加速度 a",
                        value: v[1] != 0 ? (v[0] / 100) / (v[1] * v[1]) : 0, unit: "m/s²")]
        },
        CalcTool(id: "circular", title: "圆周运动", icon: "arrow.triangle.2.circlepath",
                 group: "圆周与天体", note: "ω=v/r，F=mv²/r。",
                 inputs: [CalcInput(label: "半径 r", unit: "m", defaultValue: 2),
                          CalcInput(label: "线速度 v", unit: "m/s", defaultValue: 4),
                          CalcInput(label: "质量 m", unit: "kg", defaultValue: 1)]) { v in
            let w = v[0] != 0 ? v[1] / v[0] : 0
            return [CalcOutput(label: "角速度 ω", value: w, unit: "rad/s"),
                    CalcOutput(label: "周期 T", value: w != 0 ? 2 * .pi / w : 0, unit: "s"),
                    CalcOutput(label: "向心力 F", value: v[0] != 0 ? v[2] * v[1] * v[1] / v[0] : 0, unit: "N")]
        },
        CalcTool(id: "satellite", title: "卫星轨道参数", icon: "globe.asia.australia.fill",
                 group: "圆周与天体", note: "用黄金代换 GM=gR²，r 以地球半径倍数输入。",
                 inputs: [CalcInput(label: "轨道半径（地球半径倍数）", unit: "R", defaultValue: 1),
                          CalcInput(label: "地面重力加速度 g", unit: "m/s²", defaultValue: 9.8)]) { v in
            let earthR = 6.4e6
            let r = max(v[0], 0.1) * earthR
            let gm = v[1] * earthR * earthR
            let speed = sqrt(gm / r)
            return [CalcOutput(label: "环绕速度 v", value: speed / 1000, unit: "km/s"),
                    CalcOutput(label: "周期 T", value: 2 * .pi * r / speed / 60, unit: "min"),
                    CalcOutput(label: "向心加速度 a", value: gm / (r * r), unit: "m/s²")]
        },
        CalcTool(id: "ohm", title: "欧姆定律与电功率", icon: "bolt.fill",
                 group: "电学", note: "I=U/R，P=UI（纯电阻）。",
                 inputs: [CalcInput(label: "电压 U", unit: "V", defaultValue: 6),
                          CalcInput(label: "电阻 R", unit: "Ω", defaultValue: 12)]) { v in
            let i = v[1] != 0 ? v[0] / v[1] : 0
            return [CalcOutput(label: "电流 I", value: i, unit: "A"),
                    CalcOutput(label: "电功率 P", value: v[0] * i, unit: "W")]
        },
        CalcTool(id: "closed", title: "闭合电路与输出功率", icon: "battery.100",
                 group: "电学", note: "I=E/(R+r)，R=r 时输出功率最大。",
                 inputs: [CalcInput(label: "电动势 E", unit: "V", defaultValue: 6),
                          CalcInput(label: "内阻 r", unit: "Ω", defaultValue: 1),
                          CalcInput(label: "外电阻 R", unit: "Ω", defaultValue: 5)]) { v in
            let i = (v[2] + v[1]) != 0 ? v[0] / (v[2] + v[1]) : 0
            let u = i * v[2]
            return [CalcOutput(label: "电流 I", value: i, unit: "A"),
                    CalcOutput(label: "路端电压 U", value: u, unit: "V"),
                    CalcOutput(label: "输出功率 P", value: u * i, unit: "W"),
                    CalcOutput(label: "电源效率", value: v[0] != 0 ? u / v[0] * 100 : 0, unit: "%")]
        },
        CalcTool(id: "ac", title: "交流电有效值", icon: "waveform",
                 group: "电学", note: "正弦交流电 E=E_m/√2，ω=2πf。",
                 inputs: [CalcInput(label: "最大值 E_m", unit: "V", defaultValue: 311),
                          CalcInput(label: "角频率 ω", unit: "rad/s", defaultValue: 314)]) { v in
            [CalcOutput(label: "有效值 E", value: v[0] / sqrt(2), unit: "V"),
             CalcOutput(label: "频率 f", value: v[1] / (2 * .pi), unit: "Hz"),
             CalcOutput(label: "周期 T", value: v[1] != 0 ? 2 * .pi / v[1] : 0, unit: "s")]
        },
        CalcTool(id: "transformer", title: "理想变压器", icon: "arrow.left.arrow.right.square.fill",
                 group: "电学", note: "U₁/U₂=n₁/n₂，输入功率等于输出功率。",
                 inputs: [CalcInput(label: "原线圈匝数 n₁", unit: "匝", defaultValue: 1100),
                          CalcInput(label: "副线圈匝数 n₂", unit: "匝", defaultValue: 220),
                          CalcInput(label: "原线圈电压 U₁", unit: "V", defaultValue: 220)]) { v in
            [CalcOutput(label: "副线圈电压 U₂",
                        value: v[0] != 0 ? v[2] * v[1] / v[0] : 0, unit: "V")]
        },
        CalcTool(id: "lorentz", title: "洛伦兹力圆周半径", icon: "atom",
                 group: "电磁场", note: "r=mv/(qB)，分别按质子与电子计算。",
                 inputs: [CalcInput(label: "磁感应强度 B", unit: "T", defaultValue: 0.5),
                          CalcInput(label: "速度 v", unit: "10⁶ m/s", defaultValue: 1.0)]) { v in
            let speed = v[1] * 1e6
            let b = max(v[0], 0.001)
            let proton = 1.67e-27 * speed / (1.6e-19 * b)
            let electron = 9.11e-31 * speed / (1.6e-19 * b)
            return [CalcOutput(label: "质子半径", value: proton, unit: "m"),
                    CalcOutput(label: "电子半径", value: electron * 1000, unit: "mm"),
                    CalcOutput(label: "质子周期", value: 2 * .pi * 1.67e-27 / (1.6e-19 * b) * 1e6, unit: "μs")]
        },
        CalcTool(id: "efield-accel", title: "电场加速电子", icon: "bolt.horizontal.fill",
                 group: "电磁场", note: "eU=½mv²，电子由静止加速（不计相对论效应）。",
                 inputs: [CalcInput(label: "加速电压 U", unit: "V", defaultValue: 1000)]) { v in
            let speed = sqrt(2 * 1.6e-19 * max(v[0], 0) / 9.11e-31)
            return [CalcOutput(label: "末速度 v", value: speed / 1e6, unit: "10⁶ m/s"),
                    CalcOutput(label: "动能", value: v[0], unit: "eV")]
        },
        CalcTool(id: "collision", title: "完全非弹性碰撞", icon: "arrow.left.arrow.right.circle.fill",
                 group: "动量与能量", note: "动量守恒求共速，动能损失最大。",
                 inputs: [CalcInput(label: "质量 m₁", unit: "kg", defaultValue: 1),
                          CalcInput(label: "速度 v₁", unit: "m/s", defaultValue: 6),
                          CalcInput(label: "质量 m₂", unit: "kg", defaultValue: 2),
                          CalcInput(label: "速度 v₂", unit: "m/s", defaultValue: 0)]) { v in
            let total = v[0] + v[2]
            let common = total != 0 ? (v[0] * v[1] + v[2] * v[3]) / total : 0
            let loss = 0.5 * v[0] * v[1] * v[1] + 0.5 * v[2] * v[3] * v[3]
                - 0.5 * total * common * common
            return [CalcOutput(label: "共同速度", value: common, unit: "m/s"),
                    CalcOutput(label: "动能损失", value: loss, unit: "J")]
        },
        CalcTool(id: "photon", title: "光子能量", icon: "sun.max.fill",
                 group: "近代物理", note: "E=hν=hc/λ，波长以纳米输入。",
                 inputs: [CalcInput(label: "波长 λ", unit: "nm", defaultValue: 550)]) { v in
            let ev = v[0] != 0 ? 1240 / v[0] : 0
            return [CalcOutput(label: "光子能量", value: ev, unit: "eV"),
                    CalcOutput(label: "频率 ν", value: v[0] != 0 ? 3e17 / v[0] / 1e14 : 0, unit: "10¹⁴ Hz")]
        },
    ]

    static var groups: [String] {
        var seen: [String] = []
        for t in all where !seen.contains(t.group) { seen.append(t.group) }
        return seen
    }
}

struct CalculatorToolsView: View {
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(CalcTools.groups, id: \.self) { group in
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: group)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: isRegular ? 190 : 150,
                                                               maximum: isRegular ? 280 : 220),
                                                     spacing: 12)],
                                  spacing: 12) {
                            ForEach(CalcTools.all.filter { $0.group == group }) { tool in
                                NavigationLink { CalcToolDetailView(tool: tool) } label: {
                                    VStack(spacing: 8) {
                                        Image(systemName: tool.icon)
                                            .font(.title2)
                                            .foregroundStyle(Theme.accent)
                                        Text(tool.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(Color.primary)
                                            .multilineTextAlignment(.center)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(Theme.card,
                                                in: RoundedRectangle(cornerRadius: 16,
                                                                     style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 16,
                                                              style: .continuous)
                                        .stroke(Theme.cardStroke, lineWidth: 1))
                                }
                                .buttonStyle(PressableStyle())
                            }
                        }
                    }
                }
            }
            .adaptivePage(regularMax: 1180)
            .padding(.vertical, 16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("计算工具")
    }
}

struct CalcToolDetailView: View {
    var tool: CalcTool
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }

    @State private var texts: [String] = []

    private var values: [Double] {
        tool.inputs.enumerated().map { i, input in
            i < texts.count ? (Double(texts[i]) ?? input.defaultValue)
                : input.defaultValue
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    Image(systemName: tool.icon)
                        .font(.largeTitle).foregroundStyle(Theme.accent)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(tool.title).font(.title2.weight(.bold))
                        PhysRichText(tool.note, fontSize: 15, color: .secondary)
                    }
                }
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "输入参数")
                    ForEach(Array(tool.inputs.enumerated()), id: \.offset) { i, input in
                        HStack(spacing: 10) {
                            Text(input.label)
                                .font(.subheadline)
                                .frame(width: 150, alignment: .leading)
                            TextField("", text: binding(i))
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .padding(.horizontal, 12)
                                .frame(minHeight: 44)
                                .background(Theme.cardMuted,
                                            in: RoundedRectangle(cornerRadius: 10,
                                                                 style: .continuous))
                            Text(input.unit)
                                .font(.caption).foregroundStyle(.secondary)
                                .frame(width: 64, alignment: .leading)
                        }
                    }
                }
                .physCard()
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "计算结果",
                                  color: Color(red: 0.15, green: 0.72, blue: 0.40))
                    ForEach(tool.compute(values)) { output in
                        HStack {
                            Text(output.label).font(.subheadline)
                            Spacer()
                            Text("\(format(output.value)) \(output.unit)")
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(Theme.accent)
                        }
                    }
                }
                .physCard()
            }
            .adaptivePage(regularMax: 860)
            .padding(.vertical, 16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(tool.title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if texts.isEmpty {
                texts = tool.inputs.map { trim($0.defaultValue) }
            }
        }
    }

    private func binding(_ i: Int) -> Binding<String> {
        Binding(get: { i < texts.count ? texts[i] : "" },
                set: { newValue in
                    while texts.count <= i { texts.append("") }
                    texts[i] = newValue
                })
    }

    private func trim(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(v)
    }

    private func format(_ v: Double) -> String {
        if v == 0 { return "0" }
        if abs(v) >= 10000 || abs(v) < 0.001 {
            return String(format: "%.3g", v)
        }
        return String(format: "%.4g", v)
    }
}
