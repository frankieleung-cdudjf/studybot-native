import SwiftUI

struct PeriodicTableView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query = ""
    @State private var selected: ElementItem?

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
        !query.isEmpty && !DataStore.matches(
            query, in: [e.symbol, e.name, e.english, "\(e.z)"])
    }

    var body: some View {
        VStack(spacing: 12) {
            CapsuleSearchField(placeholder: "搜元素：符号 / 名称 / 原子序数", text: $query)
                .padding(.horizontal, 16)
                .padding(.top, 10)
            legend
            ScrollView([.horizontal, .vertical], showsIndicators: true) {
                grid
                    .padding(16)
            }
        }
        .pageBackground()
        .navigationTitle("元素周期表")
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
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Theme.elementColor(category: name))
                            .frame(width: 14, height: 14)
                        Text(name).font(.caption).foregroundStyle(.secondary)
                    }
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
    var element: ElementItem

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
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .pageBackground()
            .navigationTitle("元素详情")
            .navigationBarTitleDisplayMode(.inline)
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
