import SwiftUI

struct CompoundsView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query: String
    @State private var category: String
    @State private var subgroup: String = "全部单质"

    /// 单质专区分组顺序（与 chem-data subgroup 字段一致）
    private static let subgroupOrder = ["碱金属", "碱土金属", "过渡金属", "主族金属",
                                        "类金属", "非金属气体", "卤素单质",
                                        "非金属固体", "稀有气体"]
    private var subgroups: [String] {
        let present = Set(store.data.compounds
            .filter { $0.category == "单质" }.map(\.subgroup))
        return ["全部单质"] + Self.subgroupOrder.filter { present.contains($0) }
    }

    init(initialQuery: String = "", initialCategory: String = "全部",
         initialSubgroup: String = "全部单质") {
        _query = State(initialValue: initialQuery)
        _category = State(initialValue: initialCategory)
        _subgroup = State(initialValue: initialSubgroup)
    }

    private var categories: [String] {
        DataStore.categories(
            of: store.data.compounds,
            preferred: ["单质", "氧化物", "无机酸", "无机碱", "无机盐", "有机物",
                        "酸", "碱", "盐", "烃", "烃的衍生物"],
            key: { $0.category })
    }

    private var filtered: [Compound] {
        // 有关键词时按化学式/中文名/俗名相关性排序（与首页搜索同一套排名）
        let base: [Compound]
        if !query.trimmingCharacters(in: .whitespaces).isEmpty {
            base = SubstanceSearch.search(query, in: store.data.compounds, limit: 400)
                .map(\.compound)
                .filter { category == "全部" || $0.category == category }
        } else {
            base = store.data.compounds.filter {
                category == "全部" || $0.category == category
            }
        }
        guard category == "单质", subgroup != "全部单质" else { return base }
        return base.filter { $0.subgroup == subgroup }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                CapsuleSearchField(placeholder: "搜化学式 / 中文名 / 俗名，如 H2SO4、硫酸、纯碱", text: $query)
                ChipRow(options: categories, selection: $category)
                if category == "单质" {
                    ChipRow(options: subgroups, selection: $subgroup)
                }
                HStack {
                    Text(query.isEmpty && category == "全部"
                         ? "共 \(filtered.count) 种化合物"
                         : "找到 \(filtered.count) 种化合物")
                        .font(.footnote).foregroundStyle(.secondary)
                    Spacer()
                    if !query.isEmpty || category != "全部" || subgroup != "全部单质" {
                        Button("清除筛选") {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                query = ""; category = "全部"; subgroup = "全部单质"
                            }
                        }
                        .font(.footnote.weight(.bold)).foregroundStyle(Theme.teal)
                        .frame(minHeight: 44)
                    }
                }

                if filtered.isEmpty {
                    EmptyStateView(
                        icon: chemSymbol("flask"),
                        title: store.data.compounds.isEmpty ? "化合物数据待载入" : "没有找到匹配的化合物",
                        message: store.data.compounds.isEmpty
                            ? "数据文件就绪后，这里会列出全部化合物。"
                            : "换个关键词或分类试试：化学式用普通写法（如 Na2CO3），也可搜俗名（如 纯碱、小苏打）。")
                } else {
                    LazyVGrid(columns: AdaptiveColumns.card, spacing: 14) {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { index, item in
                            NavigationLink(value: item) {
                                CompoundRow(item: item)
                            }
                            .buttonStyle(PressableStyle())
                            .staggered(index)
                        }
                    }
                }
            }
            .readableContentWidth()
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: filtered.map(\.id))
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("化合物 · 物质中心")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct CompoundRow: View {
    @EnvironmentObject private var store: DataStore
    var item: Compound

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(subscriptedFormula(item.formula))
                    .font(.title3.bold())
                    .foregroundStyle(Theme.teal)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(item.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                if let alias = SubstanceAliases.aliases(for: item).first {
                    Text("俗名 \(alias)")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.orange)
                        .fixedSize(horizontal: false, vertical: true)
                } else if !item.english.isEmpty {
                    Text(item.english)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 6) {
                if !item.subgroup.isEmpty {
                    TagChip(text: item.subgroup)
                } else if !item.category.isEmpty { TagChip(text: item.category) }
                if item.molarMass > 0 {
                    Text("\(formatMass(item.molarMass)) g/mol")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1).minimumScaleFactor(0.5)
                }
            }
            StarButton(isFavorite: store.isFavCompound(item.id)) {
                store.toggleCompound(item.id)
            }
        }
        .chemCard()
        .frame(maxHeight: .infinity, alignment: .top)
        .contentShape(Rectangle())
    }
}

/// 化合物详情 = 物质中心页（性质 + 全部反应分组 + 例题）。
/// 保留旧类型名，使周期表/收藏/首页等既有导航入口自动升级为物质中心。
struct CompoundDetailView: View {
    var item: Compound
    var body: some View {
        SubstanceCenterView(item: item)
    }
}
