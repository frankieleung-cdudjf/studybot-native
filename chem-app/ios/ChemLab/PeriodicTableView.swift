import SwiftUI

// MARK: - 元素周期表（人教版课本排版 1:1 还原 + 横屏全屏 + 递变规律色阶）
//
// 排版：18 列族标头（IA、IIA、IIIB…VIIB、VIII、IB、IIB、IIIA…VIIA、0 族）
//      + 左侧周期标头（一至七周期）+ s / d / ds / p / f 分区带
//      + 镧系（57–71）、锕系（89–103）下方两行，57/89 位占位格与课本一致。
// 配色：主族 / 副族（过渡）/ 镧锕系分区配色，类金属描边示金属—非金属分界线。
// 横屏：默认竖屏（点 Tab 不自动旋转/全屏），点「横屏」按钮才横屏全屏，再点切回竖屏。
// 递变：金属性/非金属性、还原性/氧化性、原子半径、电负性、第一电离能
//      五种开关，色阶叠加 + 箭头方向说明 + 格内数值。点元素看详情。

enum PeriodicTrend: String, CaseIterable {
    case none = "分区配色"
    case metallic = "金属性/非金属性"
    case redox = "还原性/氧化性"
    case radius = "原子半径"
    case electronegativity = "电负性"
    case ionization = "第一电离能"

    var icon: String {
        switch self {
        case .none: return "square.grid.3x3.fill"
        case .metallic: return "hammer.fill"
        case .redox: return "arrow.left.arrow.right"
        case .radius: return "circle.dashed"
        case .electronegativity: return "bolt.fill"
        case .ionization: return "arrow.up.circle.fill"
        }
    }

    /// 箭头方向说明（同周期 →、同主族 ↓）
    var arrowNote: String {
        switch self {
        case .none:
            return "分区配色：主族（s/p 区）· 副族与过渡元素（d/ds 区）· 镧系锕系（f 区）；类金属描边为金属与非金属分界线。"
        case .metallic:
            return "同周期 → 金属性减弱、非金属性增强；同主族 ↓ 金属性增强、非金属性减弱。红色越深金属性越强，蓝色越深非金属性越强（稀有气体不计）。"
        case .redox:
            return "单质还原性：同周期 → 减弱，同主族 ↓ 增强（左下最强）；单质氧化性：同周期 → 增强，同主族 ↓ 减弱（右上 F₂ 最强）。"
        case .radius:
            return "同周期 → 原子半径减小（稀有气体除外）；同主族 ↓ 原子半径增大。格内为经验原子半径（pm），颜色越红半径越大。"
        case .electronegativity:
            return "同周期 → 电负性增大；同主族 ↓ 电负性减小。F 电负性最大（3.98），格内为鲍林电负性数值。"
        case .ionization:
            return "同周期 → 第一电离能总体增大（ⅡA>ⅢA、ⅤA>ⅥA 有反常）；同主族 ↓ 减小。格内数值单位 kJ·mol⁻¹，He 最大。"
        }
    }

    var scaleLabels: (low: String, high: String) {
        switch self {
        case .none: return ("", "")
        case .metallic: return ("非金属性强", "金属性强")
        case .redox: return ("氧化性强", "还原性强")
        case .radius: return ("半径小", "半径大")
        case .electronegativity: return ("电负性小", "电负性大")
        case .ionization: return ("电离能小", "电离能大")
        }
    }
}

/// 递变数据（鲍林电负性 / 第一电离能 kJ·mol⁻¹ / 经验原子半径 pm；0 = 无可靠数据）
enum PeriodicTrendData {
    static let electronegativity: [Double] = [
        2.20, 0, 0.98, 1.57, 2.04, 2.55, 3.04, 3.44, 3.98, 0,
        0.93, 1.31, 1.61, 1.90, 2.19, 2.58, 3.16, 0,
        0.82, 1.00, 1.36, 1.54, 1.63, 1.66, 1.55, 1.83, 1.88, 1.91, 1.90, 1.65,
        1.81, 2.01, 2.18, 2.55, 2.96, 3.00,
        0.82, 0.95, 1.22, 1.33, 1.60, 2.16, 1.90, 2.20, 2.28, 2.20, 1.93, 1.69,
        1.78, 1.96, 2.05, 2.10, 2.66, 2.60,
        0.79, 0.89, 1.10, 1.12, 1.13, 1.14, 1.17, 1.20, 1.20, 1.22, 1.23, 1.24,
        1.25, 1.25, 1.26, 1.27, 1.30, 1.30, 1.33, 1.50, 1.50, 1.90, 2.20, 2.28,
        2.36, 2.00, 1.62, 1.87, 2.02, 2.20, 2.00, 0,
        0.70, 0.90, 1.10, 1.30, 1.50, 1.38, 1.30, 1.30, 1.30, 1.30, 1.30, 1.30,
        1.30, 1.30, 1.30, 1.30, 1.50, 1.60, 1.60, 1.60, 1.60, 1.60, 1.60, 1.60,
        1.60, 1.60, 1.60, 1.60, 1.60, 1.60, 1.60, 0,
    ]
    static let ionization: [Double] = [
        1312, 2372, 520, 899, 801, 1086, 1402, 1314, 1681, 2081,
        496, 738, 578, 787, 1012, 1000, 1251, 1521,
        419, 590, 633, 659, 651, 653, 717, 762, 760, 737, 746, 906,
        579, 762, 947, 941, 1140, 1351,
        403, 550, 600, 640, 652, 684, 702, 710, 720, 804, 731, 868,
        558, 709, 834, 869, 1008, 1170,
        376, 503, 538, 534, 541, 546, 540, 545, 544, 565, 589, 581,
        597, 603, 611, 615, 619, 632, 760, 770, 791, 864, 870, 890,
        1007, 589, 716, 703, 812, 0, 0, 1037,
        380, 509, 499, 587, 568, 597, 605, 584, 619, 642, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0,
    ]
    static let radius: [Double] = [
        53, 31, 152, 112, 85, 70, 65, 60, 50, 38,
        186, 160, 143, 117, 110, 104, 99, 71,
        227, 197, 162, 147, 134, 128, 127, 126, 125, 124, 128, 134,
        135, 122, 119, 120, 114, 88,
        248, 215, 180, 160, 146, 139, 136, 134, 134, 137, 144, 151,
        167, 140, 141, 142, 133, 108,
        265, 222, 187, 182, 182, 181, 183, 180, 180, 177, 176, 176,
        176, 175, 174, 173, 176, 176, 159, 146, 139, 137, 135, 136,
        139, 144, 151, 170, 175, 160, 0, 120,
        0, 215, 195, 180, 180, 175, 175, 175, 175, 175, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0,
    ]

    static func value(_ table: [Double], z: Int) -> Double? {
        guard z >= 1, z <= table.count else { return nil }
        let v = table[z - 1]
        return v > 0 ? v : nil
    }

    /// 金属性评分 0…1（1 金属性最强，0 非金属性最强；稀有气体返回 nil）
    static func metallicScore(_ e: ElementItem) -> Double? {
        if e.category.contains("稀有") || e.group == 18 { return nil }
        if (57...71).contains(e.z) || (89...103).contains(e.z) { return 0.82 }
        let group = e.group >= 1 && e.group <= 18
            ? e.group : BuiltinElements.group(forZ: e.z)
        let period = e.period >= 1 && e.period <= 7
            ? e.period : BuiltinElements.period(forZ: e.z)
        // 同周期左→右减弱、同主族上→下增强的定性评分
        var score = 0.30 + Double(period - 1) * 0.11 - Double(group - 1) * 0.055
        if e.category.contains("碱金属") { score += 0.18 }
        if e.category.contains("卤素") { score -= 0.22 }
        if e.category.contains("非金属") { score -= 0.15 }
        if e.category.contains("类金属") { score = 0.50 }
        if e.z == 1 { score = 0.18 }
        return min(max(score, 0.02), 0.98)
    }

    /// 还原性评分 0…1（1 还原性最强，0 氧化性最强）
    static func redoxScore(_ e: ElementItem) -> Double? {
        if e.category.contains("稀有") || e.group == 18 { return nil }
        if e.z == 9 { return 0.01 }                    // F₂ 氧化性最强
        if e.z == 55 || e.z == 87 { return 0.99 }      // Cs / Fr 还原性最强
        guard let metallic = metallicScore(e) else { return nil }
        // 非金属氧化性随电负性增强，金属还原性随金属性增强
        if metallic < 0.5, let en = value(electronegativity, z: e.z) {
            return min(max(0.55 - (en - 2.0) * 0.28, 0.03), 0.55)
        }
        return metallic
    }
}

struct PeriodicTableView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var query = ""
    @State private var selected: ElementItem?
    @State private var legendFilter: String? = nil
    @State private var trend: PeriodicTrend = .none
    @State private var panelExpanded = false
    @State private var isLandscape = false   // 默认竖屏，用户点按钮才横屏
    @State private var zoom: CGFloat = 1

    private let spacing: CGFloat = 3

    #if targetEnvironment(macCatalyst)
    private static let tableHint = "宽窗适宽全表"
    #else
    private static let tableHint = "点「横屏」看全表"
    #endif

    // MARK: 课本坐标（族列 1…18，镧锕系下方两行）

    private func position(of e: ElementItem) -> (row: Int, col: Int) {
        if (57...71).contains(e.z) { return (9, e.z - 54) }
        if (89...103).contains(e.z) { return (10, e.z - 86) }
        let group = e.group >= 1 && e.group <= 18
            ? e.group : BuiltinElements.group(forZ: e.z)
        let period = e.period >= 1 && e.period <= 7
            ? e.period : BuiltinElements.period(forZ: e.z)
        return (period, group)
    }

    private var byPosition: [String: ElementItem] {
        var map: [String: ElementItem] = [:]
        for e in store.elements {
            let p = position(of: e)
            map["\(p.row)-\(p.col)"] = e
        }
        return map
    }

    private func isDimmed(_ e: ElementItem) -> Bool {
        let searchDim = !query.isEmpty && !DataStore.matches(
            query, in: [e.symbol, e.name, e.english, "\(e.z)"])
        let legendDim = legendFilter.map { filter in
            !(e.category == filter || e.category.hasPrefix(filter))
        } ?? false
        return searchDim || legendDim
    }
    private var matchCount: Int {
        store.elements.filter { !isDimmed($0) }.count
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottomTrailing) {
                VStack(spacing: 0) {
                    if panelExpanded { controlPanel }
                    if trend != .none { trendBanner }
                    ScrollView([.horizontal, .vertical], showsIndicators: true) {
                        table(width: geo.size.width, height: geo.size.height)
                            .padding(10)
                            // 表格字号封顶：AX 大字体不撑爆标头/占位格
                            // （元素格本就是按格宽定字号）
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            // 内容小于视口时靠上排，不垂直居中留大片空白
                            .frame(minWidth: geo.size.width,
                                   minHeight: geo.size.height,
                                   alignment: .topLeading)
                    }
                }
                floatingButtons
            }
        }
        .pageBackground()
        .navigationTitle("元素周期表")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(isLandscape ? .hidden : .visible, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 4) {
                    Button {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                            panelExpanded.toggle()
                        }
                    } label: {
                        Label(panelExpanded ? "收起功能" : "功能",
                              systemImage: panelExpanded
                                ? "chevron.up.circle.fill" : "slider.horizontal.3")
                            .frame(minHeight: 44)
                    }
                    .accessibilityLabel(panelExpanded ? "收起功能按钮" : "展开功能按钮")
#if !targetEnvironment(macCatalyst)
                    if sizeClass != .regular {
                    Button { toggleLandscape() } label: {
                        Label(isLandscape ? "竖屏" : "横屏",
                              systemImage: isLandscape
                                ? "rectangle.portrait"
                                : "rectangle.landscape.rotate")
                            .font(.subheadline.weight(.bold))
                            .frame(minHeight: 44)
                    }
                    .accessibilityLabel(isLandscape ? "切回竖屏" : "横屏观看周期表")
                    }
                    #endif
                }
            }
        }
        // compact（iPhone）：默认竖屏，进入不自动旋转，离开恢复竖屏；
        // regular（iPad 全屏/分屏宽窗）：尊重当前方向，点 Tab 不强制
        // 旋转，横竖屏都适宽完整显示（用户纠正过强制横屏）。
        .onAppear {
            if sizeClass != .regular, !isLandscape {
                Orientation.request(.portrait)
            }
        }
        .onDisappear {
            isLandscape = false
            if sizeClass != .regular {
                Orientation.request(.portrait)
            }
        }
        .sheet(item: $selected) { element in
            ElementDetailView(element: element)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                // iPad sheet 合理尺寸不裁切（compact 无效、保持原样）
                .chemPresentationPageSizing()
        }
    }

    private func toggleLandscape() {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
            isLandscape.toggle()
        }
        Orientation.request(isLandscape ? .landscape : .portrait)
    }

    // MARK: 可折叠功能面板

    private var controlPanel: some View {
        VStack(spacing: 10) {
            NavigationLink {
                AtomHallView(initialZ: selected?.z ?? 26)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "atom").font(.title3.weight(.bold))
                    VStack(alignment: .leading, spacing: 1) {
                        Text("原子结构展厅").font(.headline)
                        Text("电子层 · 电子云 · 轨道形状 · 周期律 · 立体周期表")
                            .font(.caption).opacity(0.85)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption.weight(.bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .frame(minHeight: 56)
                .background(Theme.heroGradient,
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.98))
            .accessibilityLabel("打开原子结构展厅")
            CapsuleSearchField(placeholder: "搜元素：符号 / 名称 / 原子序数", text: $query)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(PeriodicTrend.allCases, id: \.self) { mode in
                        Button {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.78)) {
                                trend = mode
                            }
                        } label: {
                            Label(mode.rawValue, systemImage: mode.icon)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(trend == mode ? Color.white : Color.primary)
                                .padding(.horizontal, 14)
                                .frame(minHeight: 44)
                                .background(trend == mode
                                            ? AnyShapeStyle(Theme.heroGradient)
                                            : AnyShapeStyle(Theme.card), in: Capsule())
                                .overlay(Capsule().stroke(
                                    trend == mode ? Color.clear : Theme.cardStroke,
                                    lineWidth: 1))
                        }
                        .buttonStyle(PressableStyle(scale: 0.94))
                        .accessibilityAddTraits(trend == mode ? [.isSelected] : [])
                    }
                }
                .padding(.horizontal, 2)
            }
            .chemScrollClipDisabled()
            legendRow
            HStack(spacing: 12) {
                Label("缩放", systemImage: "magnifyingglass")
                    .font(.subheadline.weight(.semibold))
                Slider(value: $zoom, in: 0.75...2.2)
                Button("适宽") {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        zoom = 1
                    }
                }
                .font(.subheadline.weight(.bold)).foregroundStyle(Theme.teal)
                .frame(minWidth: 52, minHeight: 44)
                Text(query.isEmpty && legendFilter == nil
                     ? "\(store.elements.count) 种元素 · \(Self.tableHint)，点元素看详情"
                     : "高亮 \(matchCount) 种元素")
                    .font(.footnote).foregroundStyle(.secondary)
                    .lineLimit(1)
                if legendFilter != nil || !query.isEmpty {
                    Button("清除筛选") {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            legendFilter = nil; query = ""
                        }
                    }
                    .font(.footnote.weight(.bold)).foregroundStyle(Theme.teal)
                    .frame(minHeight: 44)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private var legendRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(["碱金属", "碱土金属", "过渡金属", "贫金属", "类金属",
                         "非金属", "卤素", "稀有气体", "镧系", "锕系", "未知性质"],
                        id: \.self) { name in
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                            legendFilter = legendFilter == name ? nil : name
                        }
                    } label: {
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(zoneColor(category: name, group: 0, z: 0))
                                .frame(width: 14, height: 14)
                                .overlay(RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color.black.opacity(0.18), lineWidth: 0.5))
                            Text(name)
                                .font(.caption.weight(legendFilter == name ? .bold : .regular))
                                .foregroundStyle(legendFilter == name ? Theme.teal : .secondary)
                        }
                        .padding(.horizontal, 10)
                        .frame(minHeight: 44)
                        .background(legendFilter == name
                                    ? Theme.teal.opacity(0.14) : Color.clear,
                                    in: Capsule())
                        .contentShape(Capsule())
                    }
                    .buttonStyle(PressableStyle(scale: 0.93))
                    .accessibilityLabel("只高亮\(name)")
                }
            }
            .padding(.horizontal, 2)
        }
        .chemScrollClipDisabled()
    }

    private var floatingButtons: some View {
        HStack(spacing: 10) {
            NavigationLink {
                AtomHallView(initialZ: selected?.z ?? 26)
            } label: {
                Label("原子展厅", systemImage: "atom")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 48)
                    .background(Color(red: 0.10, green: 0.22, blue: 0.48), in: Capsule())
                    .shadow(color: .black.opacity(0.25), radius: 10, x: 0, y: 4)
            }
            .buttonStyle(PressableStyle(scale: 0.94))
            .accessibilityLabel("打开原子结构展厅")
            #if !targetEnvironment(macCatalyst)
            if sizeClass != .regular {
            Button { toggleLandscape() } label: {
                Label(isLandscape ? "竖屏" : "横屏",
                      systemImage: isLandscape
                        ? "rectangle.portrait" : "rectangle.landscape.rotate")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 48)
                    .background(Theme.deepTeal, in: Capsule())
                    .shadow(color: .black.opacity(0.25), radius: 10, x: 0, y: 4)
            }
            .buttonStyle(PressableStyle(scale: 0.94))
            .accessibilityLabel(isLandscape ? "切回竖屏" : "横屏观看周期表")
            }
            #endif
        Button {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                panelExpanded.toggle()
            }
        } label: {
            Label(panelExpanded ? "收起" : (trend == .none ? "功能" : trend.rawValue),
                  systemImage: panelExpanded ? "chevron.down" : "slider.horizontal.3")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
                .background(Theme.heroGradient, in: Capsule())
                .shadow(color: .black.opacity(0.25), radius: 10, x: 0, y: 4)
        }
        .buttonStyle(PressableStyle(scale: 0.94))
        .accessibilityLabel(panelExpanded ? "收起功能按钮" : "展开功能按钮")
        }
        .padding(16)
        .padding(.bottom, isLandscape ? 0 : 8)
    }

    // MARK: 递变箭头说明条 + 色阶图例

    private var trendBanner: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.right").foregroundStyle(Theme.teal)
                Text(trend.arrowNote)
                    .font(.footnote.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        trend = .none
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("关闭递变叠加")
            }
            HStack(spacing: 8) {
                Text(trend.scaleLabels.low).font(.caption2.weight(.bold))
                LinearGradient(colors: [trendColor(0), trendColor(0.25),
                                        trendColor(0.5), trendColor(0.75),
                                        trendColor(1)],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(height: 10)
                    .clipShape(Capsule())
                Text(trend.scaleLabels.high).font(.caption2.weight(.bold))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    // MARK: 课本表格（族标头 + 周期标头 + 分区带 + 元素格）

    private func table(width: CGFloat, height: CGFloat) -> some View {
        // 适宽精确扣除：滚动区 padding 20 + 卡片 padding 16 + 标头 + 18 道间距，
        // 杜绝横屏时整表宽于屏幕、左右裁切错位。竖屏格宽保底 34 可横滑，
        // 横屏再按高度封顶，整表一屏看全。
        let headerW: CGFloat = 34
        let fitByWidth = (width - 36 - headerW - spacing * 18) / 18
        let isWide = width > height
        let fitByHeight = (height - 150) / (10 * 1.18 + 2)
        var fitCell = isWide ? min(fitByWidth, max(fitByHeight, 24))
                             : max(fitByWidth, 34)
        if sizeClass == .regular {
            // iPad：横竖屏都按可用宽度精确适宽，18 列完整不裁切
            // （侧边栏/分屏占宽时格宽随之缩小但整表一屏可见，
            // 仍可缩放滑杆放大横滑）；大屏封顶 64 不拉成巨块。
            fitCell = min(fitByWidth, 64)
        }
        #if targetEnvironment(macCatalyst)
        // Mac 宽窗：格宽封顶 76，超宽屏不把元素格拉成巨块，
        // 整表居左适宽、余下留白；窄窗仍可横滑（保底 34 不变）。
        fitCell = min(fitCell, 76)
        #endif
        let cellW = fitCell * zoom
        let cellH = cellW * 1.18
        let map = byPosition
        return VStack(alignment: .leading, spacing: spacing) {
            zoneBandRow(headerW: headerW, cellW: cellW)
            groupHeaderRow(headerW: headerW, cellW: cellW)
            ForEach(1...7, id: \.self) { row in
                HStack(spacing: spacing) {
                    periodHeader(row, width: headerW, height: cellH)
                    ForEach(1...18, id: \.self) { col in
                        if let element = map["\(row)-\(col)"] {
                            cell(element, width: cellW, height: cellH)
                        } else if (row == 6 || row == 7) && col == 3 {
                            placeholderCell(row: row, width: cellW, height: cellH)
                        } else {
                            Color.clear.frame(width: cellW, height: cellH)
                        }
                    }
                }
            }
            HStack(spacing: spacing) {
                Text("f区").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                    .frame(width: headerW, height: 20)
                Text("镧系与锕系（f 区元素，属副族第 ⅢB 族）")
                    .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            }
            ForEach(9...10, id: \.self) { row in
                HStack(spacing: spacing) {
                    Text(row == 9 ? "镧系" : "锕系")
                        .font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                        .frame(width: headerW, height: cellH)
                    ForEach(1...18, id: \.self) { col in
                        if let element = map["\(row)-\(col)"] {
                            cell(element, width: cellW, height: cellH)
                        } else {
                            Color.clear.frame(width: cellW, height: cellH)
                        }
                    }
                }
            }
            Text("注：族标头按人教版课本（主族 A、副族 B、Ⅷ 族、0 族）；57–71 镧系、89–103 锕系在下方单列。类金属格描边连成金属与非金属分界线。")
                .font(.caption2).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: headerW + cellW * 18 + spacing * 18, alignment: .leading)
        }
        .padding(8)
        .background(Theme.card,
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(Theme.cardStroke, lineWidth: 1))
    }

    /// 分区带：s 区（1–2 列）d 区（3–10）ds 区（11–12）p 区（13–18）
    private func zoneBandRow(headerW: CGFloat, cellW: CGFloat) -> some View {
        HStack(spacing: spacing) {
            Text("分区").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                .frame(width: headerW, height: 20)
            zoneBand("s 区 · 主族", cols: 2, cellW: cellW,
                     color: Color(red: 0.96, green: 0.62, blue: 0.62))
            zoneBand("d 区 · 副族/过渡", cols: 8, cellW: cellW,
                     color: Color(red: 0.45, green: 0.65, blue: 0.95))
            zoneBand("ds 区", cols: 2, cellW: cellW,
                     color: Color(red: 0.35, green: 0.78, blue: 0.82))
            zoneBand("p 区 · 主族", cols: 6, cellW: cellW,
                     color: Color(red: 0.98, green: 0.80, blue: 0.35))
        }
    }

    private func zoneBand(_ title: String, cols: Int, cellW: CGFloat,
                          color: Color) -> some View {
        Text(title)
            .font(.caption2.weight(.bold))
            .foregroundStyle(Color.black.opacity(0.72))
            .lineLimit(1).minimumScaleFactor(0.7)
            .frame(width: cellW * CGFloat(cols) + spacing * CGFloat(cols - 1),
                   height: 20)
            .background(color.opacity(0.55),
                        in: RoundedRectangle(cornerRadius: 5, style: .continuous))
    }

    private func groupHeaderRow(headerW: CGFloat, cellW: CGFloat) -> some View {
        HStack(spacing: spacing) {
            Text("族→\n周期↓").font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(width: headerW, height: 30)
            ForEach(1...18, id: \.self) { col in
                VStack(spacing: 0) {
                    Text(groupLabel(col))
                        .font(.system(size: max(9, cellW * 0.26), weight: .bold))
                        .lineLimit(1).minimumScaleFactor(0.6)
                    Text("\(col)").font(.system(size: 8))
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(.primary)
                .frame(width: cellW, height: 30)
                .background(Theme.background.opacity(0.75),
                            in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            }
        }
    }

    private func periodHeader(_ row: Int, width: CGFloat, height: CGFloat) -> some View {
        let numerals = ["一", "二", "三", "四", "五", "六", "七"]
        return VStack(spacing: 1) {
            Text(numerals[row - 1])
                .font(.subheadline.weight(.bold))
            Text("周期").font(.system(size: 8)).foregroundStyle(.secondary)
            Text("\(row)").font(.caption2).foregroundStyle(.secondary)
        }
        .frame(width: width, height: height)
        .background(Theme.background.opacity(0.75),
                    in: RoundedRectangle(cornerRadius: 5, style: .continuous))
    }

    static func groupLabel(_ col: Int) -> String {
        switch col {
        case 1: return "ⅠA"
        case 2: return "ⅡA"
        case 3: return "ⅢB"
        case 4: return "ⅣB"
        case 5: return "ⅤB"
        case 6: return "ⅥB"
        case 7: return "ⅦB"
        case 8, 9, 10: return "Ⅷ"
        case 11: return "ⅠB"
        case 12: return "ⅡB"
        case 13: return "ⅢA"
        case 14: return "ⅣA"
        case 15: return "ⅤA"
        case 16: return "ⅥA"
        case 17: return "ⅦA"
        case 18: return "0"
        default: return "\(col)"
        }
    }
    private func groupLabel(_ col: Int) -> String { Self.groupLabel(col) }

    private func placeholderCell(row: Int, width: CGFloat, height: CGFloat) -> some View {
        Button {
            let targetZ = row == 6 ? 57 : 89
            withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) {
                selected = store.elements.first { $0.z == targetZ }
            }
        } label: {
            VStack(spacing: 2) {
                Text(row == 6 ? "57–71" : "89–103")
                    .font(.caption2.bold()).lineLimit(1).minimumScaleFactor(0.7)
                Text(row == 6 ? "镧系" : "锕系").font(.caption2)
                Text("ⅢB").font(.system(size: 8)).foregroundStyle(.secondary)
            }
            .foregroundStyle(Color.black.opacity(0.75))
            .frame(width: width, height: height)
            .background(row == 6
                        ? Color(red: 0.94, green: 0.78, blue: 0.92)
                        : Color(red: 0.90, green: 0.70, blue: 0.88),
                        in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(Color.black.opacity(0.35),
                        style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.9))
        .accessibilityLabel(row == 6 ? "镧系元素，点开镧" : "锕系元素，点开锕")
    }

    // MARK: 元素格（课本式：序数 / 符号 / 名称 / 相对原子质量或递变数值）

    private func cell(_ element: ElementItem, width: CGFloat, height: CGFloat) -> some View {
        let fill = cellFill(element)
        let dimmed = isDimmed(element)
        return Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) {
                selected = element
            }
        } label: {
            VStack(spacing: 0) {
                Text("\(element.z)")
                    .font(.system(size: max(7, width * 0.20), weight: .semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(element.symbol)
                    .font(.system(size: max(12, width * 0.42), weight: .bold,
                                  design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text(element.name)
                    .font(.system(size: max(8, width * 0.24)))
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text(cellFooter(element))
                    .font(.system(size: max(6, width * 0.17), weight: .semibold))
                    .opacity(0.82)
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
            .foregroundStyle(cellTextColor(element))
            .padding(.horizontal, 3)
            .padding(.vertical, 2)
            .frame(width: width, height: height)
            .background(fill, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(element.category.contains("类金属")
                        ? Color.black.opacity(0.85) : Color.black.opacity(0.16),
                        lineWidth: element.category.contains("类金属") ? 1.8 : 0.6))
            .opacity(dimmed ? 0.18 : 1)
            .scaleEffect(dimmed ? 0.94 : 1)
            .animation(.spring(response: 0.4, dampingFraction: 0.75), value: query)
            .animation(.spring(response: 0.4, dampingFraction: 0.75), value: trend)
        }
        .buttonStyle(PressableStyle(scale: 0.88))
        .accessibilityLabel("\(element.z) 号元素 \(element.name) \(element.symbol)，\(cellFooter(element))")
    }

    private func cellFooter(_ e: ElementItem) -> String {
        switch trend {
        case .none:
            return formatMass(e.mass)
        case .metallic:
            guard let s = PeriodicTrendData.metallicScore(e) else { return "稀有气体" }
            return s >= 0.72 ? "金属性强" : (s <= 0.28 ? "非金属性强" : "金属性中")
        case .redox:
            guard let s = PeriodicTrendData.redoxScore(e) else { return "稀有气体" }
            return s >= 0.72 ? "还原性强" : (s <= 0.28 ? "氧化性强" : "氧化还原中")
        case .radius:
            return PeriodicTrendData.value(PeriodicTrendData.radius, z: e.z)
                .map { "\(Int($0)) pm" } ?? "—"
        case .electronegativity:
            return PeriodicTrendData.value(PeriodicTrendData.electronegativity, z: e.z)
                .map { String(format: "%.2f", $0) } ?? "—"
        case .ionization:
            return PeriodicTrendData.value(PeriodicTrendData.ionization, z: e.z)
                .map { "\(Int($0))" } ?? "—"
        }
    }

    /// 递变归一化值 0…1（nil = 无数据/不适用，格子灰显）
    private func trendValue(_ e: ElementItem) -> Double? {
        switch trend {
        case .none: return nil
        case .metallic: return PeriodicTrendData.metallicScore(e)
        case .redox: return PeriodicTrendData.redoxScore(e)
        case .radius:
            return PeriodicTrendData.value(PeriodicTrendData.radius, z: e.z)
                .map { min(max(($0 - 30) / 240, 0), 1) }
        case .electronegativity:
            return PeriodicTrendData.value(PeriodicTrendData.electronegativity, z: e.z)
                .map { min(max(($0 - 0.7) / 3.3, 0), 1) }
        case .ionization:
            return PeriodicTrendData.value(PeriodicTrendData.ionization, z: e.z)
                .map { min(max(($0 - 350) / 2000, 0), 1) }
        }
    }

    private func trendColor(_ t: Double) -> Color {
        // 蓝 → 青 → 黄 → 橙 → 红 色阶
        Color(hue: 0.62 * (1 - min(max(t, 0), 1)),
              saturation: 0.78, brightness: 0.94)
    }

    private func cellFill(_ e: ElementItem) -> Color {
        if trend != .none {
            guard let t = trendValue(e) else {
                return Color.gray.opacity(0.35)
            }
            return trendColor(t)
        }
        let group = e.group >= 1 && e.group <= 18
            ? e.group : BuiltinElements.group(forZ: e.z)
        return zoneColor(category: e.category, group: group, z: e.z)
    }

    private func cellTextColor(_ e: ElementItem) -> Color {
        if trend != .none, let t = trendValue(e) {
            return (t > 0.82 || t < 0.12) ? .white : Color.black.opacity(0.85)
        }
        return Color.black.opacity(0.85)
    }

    /// 分区配色（课本浅色格 + 深色字）：主族 / 副族过渡 / 镧锕系
    private func zoneColor(category: String, group: Int, z: Int) -> Color {
        if z == 1 { return Color(red: 0.86, green: 0.94, blue: 0.80) }       // 氢
        if category.contains("镧系") || (57...71).contains(z) {
            return Color(red: 0.94, green: 0.78, blue: 0.92)
        }
        if category.contains("锕系") || (89...103).contains(z) {
            return Color(red: 0.90, green: 0.70, blue: 0.88)
        }
        if category.contains("碱金属") { return Color(red: 0.98, green: 0.72, blue: 0.74) }
        if category.contains("碱土") { return Color(red: 0.99, green: 0.82, blue: 0.58) }
        if category.contains("卤素") { return Color(red: 0.62, green: 0.90, blue: 0.62) }
        if category.contains("稀有") { return Color(red: 0.78, green: 0.74, blue: 0.96) }
        if category.contains("类金属") { return Color(red: 0.82, green: 0.92, blue: 0.58) }
        if category.contains("非金属") { return Color(red: 0.99, green: 0.93, blue: 0.58) }
        if category.contains("贫金属") || category.contains("主族金属") {
            return Color(red: 0.72, green: 0.84, blue: 0.90)
        }
        if category.contains("未知") { return Color(red: 0.85, green: 0.85, blue: 0.87) }
        // 副族 / 过渡元素：蓝色系，ds 区（ⅠB/ⅡB）偏青
        if group == 11 || group == 12 {
            return Color(red: 0.58, green: 0.86, blue: 0.88)
        }
        return Color(red: 0.62, green: 0.78, blue: 0.98)
    }
}

// MARK: - 元素详情（点元素进入）

struct ElementDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: DataStore
    var element: ElementItem

    private var group: Int {
        element.group >= 1 && element.group <= 18
            ? element.group : BuiltinElements.group(forZ: element.z)
    }
    private var period: Int {
        element.period >= 1 && element.period <= 7
            ? element.period : BuiltinElements.period(forZ: element.z)
    }
    private var zoneText: String {
        if (57...71).contains(element.z) { return "f 区 · 镧系（副族 ⅢB）" }
        if (89...103).contains(element.z) { return "f 区 · 锕系（副族 ⅢB）" }
        switch group {
        case 1, 2: return "s 区 · 主族"
        case 3...10: return "d 区 · 副族（过渡元素）"
        case 11, 12: return "ds 区 · 副族"
        default: return "p 区 · 主族"
        }
    }
    private var valenceText: String {
        if element.valenceElectrons > 0 { return "\(element.valenceElectrons) 个" }
        if (1...2).contains(group) || (13...18).contains(group) {
            let v = group <= 2 ? group : group - 10
            return "\(v) 个（主族最外层电子）"
        }
        return "过渡元素价电子含 (n−1)d 电子，见电子排布"
    }
    private var relatedCompounds: [Compound] {
        Array(store.data.compounds.filter { compound in
            let chars = Array(FormulaParser.normalize(compound.formula))
            var symbols: [String] = []
            var i = 0
            while i < chars.count {
                if chars[i].isUppercase {
                    var sym = String(chars[i])
                    if i + 1 < chars.count, chars[i + 1].isLowercase {
                        sym.append(chars[i + 1]); i += 1
                    }
                    symbols.append(sym)
                }
                i += 1
            }
            return symbols.contains(element.symbol)
        }.prefix(5))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    hero.staggered(0)
                    NavigationLink {
                        AtomHallView(initialZ: element.z)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "atom").font(.title3.weight(.bold))
                            VStack(alignment: .leading, spacing: 1) {
                                Text("在原子结构展厅打开\(element.name)")
                                    .font(.headline)
                                Text("电子层绕行 · 电子云 · 轨道形状 · 立体周期表")
                                    .font(.caption).opacity(0.85)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 56)
                        .background(Theme.heroGradient,
                                    in: RoundedRectangle(cornerRadius: 16,
                                                         style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle(scale: 0.98))
                    .accessibilityLabel("在原子结构展厅打开\(element.name)")
                    infoCard.staggered(1)
                    trendCard.staggered(2)
                    if !element.electronConfig.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("电子排布", systemImage: "atom")
                                .font(.headline)
                                .foregroundStyle(Theme.teal)
                            Text(element.electronConfig)
                                .font(.title3.weight(.semibold))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .chemCard()
                        .staggered(3)
                    }
                    DetailSection(title: "性质", icon: "sparkles",
                                  text: element.properties).staggered(4)
                    VStack(alignment: .leading, spacing: 0) {
                        Label("价电子", systemImage: "atom")
                            .font(.headline).foregroundStyle(Theme.teal)
                            .padding(.bottom, 8)
                        InfoRow(label: "价电子数", value: valenceText)
                        if !element.valenceDistribution.isEmpty {
                            Divider()
                            InfoRow(label: "价电子分布", value: element.valenceDistribution)
                        }
                        if !element.commonValence.isEmpty {
                            Divider()
                            InfoRow(label: "常见化合价", value: element.commonValence)
                        }
                    }
                    .chemCard()
                    .staggered(5)
                    if !relatedCompounds.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("含该元素的化合物（点开进物质中心）",
                                  systemImage: chemSymbol("flask"))
                                .font(.headline).foregroundStyle(Theme.teal)
                            ForEach(relatedCompounds) { compound in
                                NavigationLink(value: compound) {
                                    HStack(spacing: 10) {
                                        Text(subscriptedFormula(compound.formula))
                                            .font(.headline).foregroundStyle(Theme.teal)
                                        Text(compound.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(.secondary)
                                    }
                                    .frame(minHeight: 48).contentShape(Rectangle())
                                }.buttonStyle(PressableStyle(scale: 0.98))
                            }
                        }
                        .chemCard()
                        .staggered(6)
                    }
                }
                .readableContentWidth()
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .pageBackground()
            .bottomTabClearance()
            .navigationTitle("元素详情")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Compound.self) {
                CompoundDetailView(item: $0)
            }
            .navigationDestination(for: Experiment.self) {
                ExperimentDetailView(item: $0)
            }
            .navigationDestination(for: Reaction.self) {
                ReactionDetailView(item: $0)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                        .frame(minWidth: 44, minHeight: 44)
                }
            }
        }
    }

    private var hero: some View {
        let color = Theme.elementColor(category: element.category)
        return HStack(spacing: 18) {
            VStack(spacing: 2) {
                Text("\(element.z)")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(element.symbol)
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                Text(element.name)
                    .font(.headline)
            }
            .foregroundStyle(.white)
            .padding(14)
            .frame(width: 116, height: 132)
            .background(
                LinearGradient(colors: [color, color.opacity(0.7)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: color.opacity(0.4), radius: 14, x: 0, y: 7)

            VStack(alignment: .leading, spacing: 8) {
                Text(element.name).font(.title.bold())
                if !element.english.isEmpty {
                    Text(element.english)
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                HStack(spacing: 6) {
                    if !element.category.isEmpty {
                        TagChip(text: element.category, tint: color)
                    }
                    TagChip(text: zoneText)
                }
                Text("第 \(period) 周期 · \(PeriodicTableView.groupLabel(group)) 族")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.teal)
                Text("相对原子质量 \(formatMass(element.mass))")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .chemCard()
    }

    private var infoCard: some View {
        VStack(spacing: 0) {
            infoRow("原子序数", "\(element.z)")
            Divider()
            infoRow("元素符号", element.symbol)
            Divider()
            infoRow("周期", "第 \(period) 周期")
            Divider()
            infoRow("族", groupText)
            Divider()
            infoRow("分区", zoneText)
            Divider()
            infoRow("相对原子质量", formatMass(element.mass))
        }
        .chemCard()
    }

    /// 递变数值（与周期表色阶叠加同一套数据）
    private var trendCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Label("递变规律数值", systemImage: "chart.line.uptrend.xyaxis")
                .font(.headline).foregroundStyle(Theme.teal)
                .padding(.bottom, 8)
            InfoRow(label: "电负性（鲍林）",
                    value: PeriodicTrendData.value(
                        PeriodicTrendData.electronegativity, z: element.z)
                        .map { String(format: "%.2f", $0) } ?? "—")
            Divider()
            InfoRow(label: "第一电离能",
                    value: PeriodicTrendData.value(
                        PeriodicTrendData.ionization, z: element.z)
                        .map { "\(Int($0)) kJ·mol⁻¹" } ?? "—")
            Divider()
            InfoRow(label: "原子半径（经验值）",
                    value: PeriodicTrendData.value(
                        PeriodicTrendData.radius, z: element.z)
                        .map { "\(Int($0)) pm" } ?? "—")
            Divider()
            InfoRow(label: "金属性 / 非金属性",
                    value: metallicText)
            Divider()
            InfoRow(label: "单质还原性 / 氧化性",
                    value: redoxText)
            Text("同周期从左到右：金属性、还原性、原子半径总体减小，非金属性、氧化性、电负性、第一电离能总体增大；同主族从上到下规律相反。")
                .font(.footnote).foregroundStyle(.secondary).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
        }
        .chemCard()
    }

    private var metallicText: String {
        guard let s = PeriodicTrendData.metallicScore(element) else {
            return "稀有气体，化学性质稳定"
        }
        if s >= 0.72 { return "金属性强" }
        if s <= 0.28 { return "非金属性强" }
        return element.category.contains("类金属")
            ? "类金属（兼具金属性与非金属性）" : "金属性中等"
    }
    private var redoxText: String {
        guard let s = PeriodicTrendData.redoxScore(element) else {
            return "稀有气体，单质难被氧化/还原"
        }
        if s >= 0.72 { return "还原性强" }
        if s <= 0.28 { return "氧化性强" }
        return "氧化性与还原性均中等"
    }

    private var groupText: String {
        if (57...71).contains(element.z) { return "镧系（副族 ⅢB）" }
        if (89...103).contains(element.z) { return "锕系（副族 ⅢB）" }
        return "\(PeriodicTableView.groupLabel(group)) 族（第 \(group) 列）"
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value).fontWeight(.semibold)
        }
        .font(.body)
        .frame(minHeight: 44)
    }
}
