import SwiftUI

struct ReactionsView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query: String
    init(initialQuery: String = "") { _query = State(initialValue: initialQuery) }
    @State private var scope = "全部"      // 全部 / 无机 / 有机
    @State private var category = "全部"
    @State private var type = "全部"

    /// 有机反应归「有机」，其余分类归「无机」
    private func inScope(_ item: Reaction) -> Bool {
        switch scope {
        case "有机": return item.category.contains("有机")
        case "无机": return !item.category.contains("有机")
        default: return true
        }
    }

    private var categories: [String] {
        DataStore.categories(of: store.data.reactions.filter(inScope),
                             preferred: ["金属及其化合物", "非金属及其化合物",
                                         "酸碱盐与离子反应", "氧化还原", "电化学",
                                         "气体制备与检验", "工业流程", "有机反应"],
                             key: { $0.category })
    }

    private var types: [String] {
        let pool = store.data.reactions.filter {
            inScope($0) && (category == "全部" || $0.category == category)
        }
        return DataStore.categories(
            of: pool,
            preferred: ["化合", "分解", "置换", "复分解", "氧化还原", "中和",
                        "水解", "取代", "加成", "消去", "酯化", "加聚", "缩聚",
                        "燃烧", "电极反应", "电解"],
            key: { $0.type })
    }

    private var filtered: [Reaction] {
        store.data.reactions.filter { item in
            inScope(item)
                && (category == "全部" || item.category == category)
                && (type == "全部" || item.type == type)
                && DataStore.matches(query, in: [item.equation, item.description,
                                                 item.type, item.category, item.condition])
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                CapsuleSearchField(placeholder: "搜方程式 / 物质，如 Fe、酯化", text: $query)
                ChipRow(options: ["全部", "无机", "有机"], selection: $scope)
                ChipRow(options: categories, selection: $category)
                ChipRow(options: types, selection: $type)
                HStack {
                    Text("共 \(filtered.count) 条方程式 · 条件在等号上方")
                        .font(.footnote).foregroundStyle(.secondary)
                    Spacer()
                    if !query.isEmpty || scope != "全部" || category != "全部" || type != "全部" {
                        Button("清除筛选") {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                query = ""; scope = "全部"; category = "全部"; type = "全部"
                            }
                        }
                        .font(.footnote.weight(.bold)).foregroundStyle(Theme.teal)
                        .frame(minHeight: 44)
                    }
                }

                if filtered.isEmpty {
                    EmptyStateView(
                        icon: "arrow.left.arrow.right",
                        title: store.data.reactions.isEmpty ? "方程式数据待载入" : "没有找到匹配的方程式",
                        message: store.data.reactions.isEmpty
                            ? "数据文件就绪后，这里会列出全部反应方程式。"
                            : "换个关键词或筛选条件试试。")
                } else {
                    ForEach(Array(filtered.enumerated()), id: \.element.id) { index, item in
                        ReactionCard(item: item)
                            .staggered(index)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: filtered.map(\.id))
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("反应方程式")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: scope) { _, _ in
            if !categories.contains(category) { category = "全部" }
            if !types.contains(type) { type = "全部" }
        }
        .onChange(of: category) { _, _ in
            if !types.contains(type) { type = "全部" }
        }
    }
}

struct ReactionCard: View {
    @EnvironmentObject private var store: DataStore
    var item: Reaction

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                EquationText(item: EquationItem(equation: item.equation,
                                                condition: item.condition),
                             fontSize: 19)
                Spacer(minLength: 4)
                StarButton(isFavorite: store.isFavReaction(item.id)) {
                    store.toggleReaction(item.id)
                }
            }
            if !item.ionicEquation.isEmpty {
                HStack(spacing: 8) {
                    TagChip(text: "离子方程式")
                    EquationText(item: EquationItem(equation: item.ionicEquation),
                                 fontSize: 16)
                }
            }
            HStack(spacing: 8) {
                if !item.category.isEmpty { TagChip(text: item.category) }
                if !item.type.isEmpty {
                    TagChip(text: item.type,
                            tint: Color(red: 0.55, green: 0.30, blue: 0.95))
                }
            }
            if !item.description.isEmpty || !item.phenomenon.isEmpty {
                Text(item.phenomenon.isEmpty ? item.description : item.phenomenon)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !item.examPoints.isEmpty {
                Divider()
                ForEach(Array(item.examPoints.enumerated()), id: \.offset) { _, point in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "target")
                            .font(.caption)
                            .foregroundStyle(Theme.teal)
                            .padding(.top, 3)
                        Text(point)
                            .font(.footnote)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .chemCard()
    }
}
