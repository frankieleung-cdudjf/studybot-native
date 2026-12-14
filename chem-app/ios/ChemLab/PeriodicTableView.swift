import SwiftUI

struct PeriodicTableView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query = ""
    @State private var selected: ElementItem?
    @State private var legendFilter: String? = nil

    private let cellWidth: CGFloat = 52
    private let cellHeight: CGFloat = 62
    private let spacing: CGFloat = 5

    /// 显示坐标：主表行 1...7（周期），镧系行 9、锕系行 10，行 8 为间隔
    private func position(of e: ElementItem) -> (row: Int, col: Int) {
        if (57...71).contains(e.z) { return (9, e.z - 54) }   // La 在第 3 列
        if (89...103).contains(e.z) { return (10, e.z - 86) } // Ac 在第 3 列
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
        VStack(spacing: 12) {
            CapsuleSearchField(placeholder: "搜元素：符号 / 名称 / 原子序数", text: $query)
                .padding(.horizontal, 16)
                .padding(.top, 10)
            legend
            HStack {
                Text(query.isEmpty && legendFilter == nil
                     ? "共 \(store.elements.count) 种元素 · 横向滑动查看全表，点元素看详情"
                     : "高亮 \(matchCount) 种元素")
                    .font(.footnote).foregroundStyle(.secondary)
                Spacer()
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
            .padding(.horizontal, 16)
            ScrollView([.horizontal, .vertical], showsIndicators: true) {
                grid
                    .padding(16)
            }
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("元素周期表")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selected) { element in
            ElementDetailView(element: element)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private var legend: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(["碱金属", "碱土金属", "过渡金属", "贫金属", "类金属",
                         "非金属", "卤素", "稀有气体", "镧系", "锕系", "未知性质"], id: \.self) { name in
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                            legendFilter = legendFilter == name ? nil : name
                        }
                    } label: {
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Theme.elementColor(category: name))
                                .frame(width: 14, height: 14)
                            Text(name).font(.caption.weight(legendFilter == name ? .bold : .regular))
                                .foregroundStyle(legendFilter == name ? Theme.teal : .secondary)
                        }
                        .padding(.horizontal, 10)
                        .frame(minHeight: 44)
                        .background(legendFilter == name ? Theme.teal.opacity(0.14) : Color.clear,
                                    in: Capsule())
                        .contentShape(Capsule())
                    }
                    .buttonStyle(PressableStyle(scale: 0.93))
                    .accessibilityLabel("只高亮\(name)")
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var grid: some View {
        let map = byPosition
        return VStack(alignment: .leading, spacing: spacing) {
            ForEach(1...10, id: \.self) { row in
                if row == 8 {
                    HStack(spacing: spacing) {
                        Text("")
                            .frame(width: cellWidth * 2 + spacing)
                        Text("镧系 / 锕系")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .frame(height: 22)
                } else {
                    HStack(spacing: spacing) {
                        ForEach(1...18, id: \.self) { col in
                            if let element = map["\(row)-\(col)"] {
                                cell(element)
                            } else if (row == 6 || row == 7) && col == 3 {
                                placeholderCell(row: row)
                            } else {
                                Color.clear
                                    .frame(width: cellWidth, height: cellHeight)
                            }
                        }
                    }
                }
            }
        }
    }

    private func placeholderCell(row: Int) -> some View {
        Button {
            let targetZ = row == 6 ? 57 : 89
            withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) {
                selected = store.elements.first { $0.z == targetZ }
            }
        } label: {
        VStack(spacing: 2) {
            Text(row == 6 ? "57–71" : "89–103")
                .font(.caption2.bold())
            Text(row == 6 ? "镧系" : "锕系")
                .font(.caption2)
        }
        .foregroundStyle(.secondary)
        .frame(width: cellWidth, height: cellHeight)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
            .stroke(Theme.cardStroke, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
        .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.9))
        .accessibilityLabel(row == 6 ? "镧系元素，点开镧" : "锕系元素，点开锕")
    }

    private func cell(_ element: ElementItem) -> some View {
        let color = Theme.elementColor(category: element.category)
        return Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) {
                selected = element
            }
        } label: {
            VStack(spacing: 1) {
                Text("\(element.z)")
                    .font(.system(size: 9, weight: .semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(element.symbol)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                Text(element.name)
                    .font(.system(size: 10))
                    .lineLimit(1)
                Text(formatMass(element.mass))
                    .font(.system(size: 8))
                    .opacity(0.75)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(.white)
            .padding(4)
            .frame(width: cellWidth, height: cellHeight)
            .background(
                LinearGradient(colors: [color, color.opacity(0.72)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .opacity(isDimmed(element) ? 0.22 : 1)
            .scaleEffect(isDimmed(element) ? 0.94 : 1)
            .animation(.spring(response: 0.4, dampingFraction: 0.75), value: query)
        }
        .buttonStyle(PressableStyle(scale: 0.88))
        .accessibilityLabel("\(element.z) 号元素 \(element.name) \(element.symbol)")
    }
}

struct ElementDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: DataStore
    var element: ElementItem

    private var valenceText: String {
        if element.valenceElectrons > 0 { return "\(element.valenceElectrons) 个" }
        if (1...2).contains(element.group) || (13...18).contains(element.group) {
            let v = element.group <= 2 ? element.group : element.group - 10
            return "\(v) 个（主族最外层电子）"
        }
        return "过渡元素价电子含 (n−1)d 电子，见电子排布"
    }
    private var relatedCompounds: [Compound] {
        Array(store.data.compounds.filter { compound in
            // 按元素符号逐个解析化学式，避免 C 误匹配 Ca、Cl 等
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
                    infoCard.staggered(1)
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
                        .staggered(2)
                    }
                    DetailSection(title: "性质", icon: "sparkles",
                                  text: element.properties).staggered(3)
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
                    .staggered(4)
                    if !relatedCompounds.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("含该元素的化合物", systemImage: "flask")
                                .font(.headline).foregroundStyle(Theme.teal)
                            ForEach(relatedCompounds) { compound in
                                NavigationLink(value: compound) {
                                    HStack(spacing: 10) {
                                        Text(subscriptedFormula(compound.formula))
                                            .font(.headline).foregroundStyle(Theme.teal)
                                        Text(compound.name).font(.subheadline.weight(.semibold))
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
                        .staggered(5)
                    }
                }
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
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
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
                Text(element.name)
                    .font(.title.bold())
                if !element.english.isEmpty {
                    Text(element.english)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if !element.category.isEmpty {
                    TagChip(text: element.category, tint: color)
                }
                Text("相对原子质量 \(formatMass(element.mass))")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.teal)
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
            infoRow("周期", element.period > 0 ? "第 \(element.period) 周期" : "—")
            Divider()
            infoRow("族", groupText)
            Divider()
            infoRow("相对原子质量", formatMass(element.mass))
        }
        .chemCard()
    }

    private var groupText: String {
        if (57...71).contains(element.z) { return "镧系（第 3 族）" }
        if (89...103).contains(element.z) { return "锕系（第 3 族）" }
        return element.group > 0 ? "第 \(element.group) 族" : "—"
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
