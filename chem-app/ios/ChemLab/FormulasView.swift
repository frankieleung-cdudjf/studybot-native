import SwiftUI

struct FormulasView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query = ""
    @State private var category = "全部"

    private var categories: [String] {
        DataStore.categories(
            of: store.data.formulas,
            preferred: ["物质的量与浓度", "溶液计算", "气体", "热化学", "化学速率与平衡", "电离水解与pH", "沉淀溶解", "电化学", "氧化还原计算", "有机计算", "晶体计算", "实验数据处理"],
            key: { $0.category })
    }

    private var filtered: [ChemFormula] {
        store.data.formulas.filter { item in
            (category == "全部" || item.category == category)
                && DataStore.matches(query, in: [item.name, item.expression,
                                                 item.category, item.note])
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                CapsuleSearchField(placeholder: "搜公式名称，如 物质的量浓度", text: $query)
                ChipRow(options: categories, selection: $category)
                Text("共 \(filtered.count) 条计算公式")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if filtered.isEmpty {
                    EmptyStateView(
                        icon: "function",
                        title: store.data.formulas.isEmpty ? "公式数据待载入" : "没有找到匹配的公式",
                        message: store.data.formulas.isEmpty
                            ? "数据文件就绪后，这里会列出全部计算公式。"
                            : "换个关键词或分类试试。")
                } else {
                    ForEach(Array(filtered.enumerated()), id: \.element.id) { index, item in
                        FormulaCard(item: item)
                            .staggered(index)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: filtered.map(\.id))
        }
        .pageBackground()
        .navigationTitle("计算公式")
    }
}

struct FormulaCard: View {
    @EnvironmentObject private var store: DataStore
    var item: ChemFormula

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.name)
                        .font(.headline)
                        .fixedSize(horizontal: false, vertical: true)
                    if !item.category.isEmpty { TagChip(text: item.category) }
                }
                Spacer(minLength: 4)
                StarButton(isFavorite: store.isFavFormula(item.id)) {
                    store.toggleFormula(item.id)
                }
            }

            Text(item.expression)
                .font(.title3.bold())
                .foregroundStyle(Theme.teal)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .padding(.horizontal, 10)
                .background(Theme.teal.opacity(0.10),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            if !item.variables.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(item.variables.enumerated()), id: \.offset) { _, variable in
                        HStack(alignment: .top, spacing: 8) {
                            Circle().fill(Theme.teal)
                                .frame(width: 6, height: 6)
                                .padding(.top, 7)
                            Text(variable)
                                .font(.subheadline)
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }

            if !item.note.isEmpty {
                Label(item.note, systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !item.example.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("例题").font(.caption.weight(.bold)).foregroundStyle(Theme.teal)
                    Text(item.example)
                        .font(.subheadline)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Theme.cardStroke.opacity(0.5),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .chemCard()
    }
}
