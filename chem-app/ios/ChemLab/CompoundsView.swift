import SwiftUI

struct CompoundsView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query: String
    @State private var category: String

    init(initialQuery: String = "", initialCategory: String = "全部") {
        _query = State(initialValue: initialQuery)
        _category = State(initialValue: initialCategory)
    }

    private var categories: [String] {
        DataStore.categories(
            of: store.data.compounds,
            preferred: ["单质", "氧化物", "无机酸", "无机碱", "无机盐", "有机物",
                        "酸", "碱", "盐", "烃", "烃的衍生物"],
            key: { $0.category })
    }

    private var filtered: [Compound] {
        store.data.compounds.filter { item in
            (category == "全部" || item.category == category)
                && DataStore.matches(query, in: [item.name, item.formula, item.english, item.category])
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                CapsuleSearchField(placeholder: "搜名称 / 分子式 / 英文，如 硫酸、H2SO4", text: $query)
                ChipRow(options: categories, selection: $category)
                Text("共 \(filtered.count) 种化合物")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if filtered.isEmpty {
                    EmptyStateView(
                        icon: "flask",
                        title: store.data.compounds.isEmpty ? "化合物数据待载入" : "没有找到匹配的化合物",
                        message: store.data.compounds.isEmpty
                            ? "数据文件就绪后，这里会列出全部化合物。"
                            : "换个关键词或分类试试，分子式用普通写法即可，如 Na2CO3。")
                } else {
                    ForEach(Array(filtered.enumerated()), id: \.element.id) { index, item in
                        NavigationLink(value: item) {
                            CompoundRow(item: item)
                        }
                        .buttonStyle(PressableStyle())
                        .staggered(index)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: filtered.map(\.id))
        }
        .pageBackground()
        .navigationTitle("化合物查询")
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
                if !item.english.isEmpty {
                    Text(item.english)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 6) {
                if !item.category.isEmpty { TagChip(text: item.category) }
                if item.molarMass > 0 {
                    Text("\(formatMass(item.molarMass)) g/mol")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
            StarButton(isFavorite: store.isFavCompound(item.id)) {
                store.toggleCompound(item.id)
            }
        }
        .chemCard()
        .contentShape(Rectangle())
    }
}

struct CompoundDetailView: View {
    @EnvironmentObject private var store: DataStore
    var item: Compound

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                hero.staggered(0)
                DetailSection(title: "外观", icon: "eye", text: item.appearance).staggered(1)
                DetailSection(title: "性质", icon: "atom", text: item.properties).staggered(2)
                DetailSection(title: "用途", icon: "wrench.and.screwdriver", text: item.uses).staggered(3)
                DetailSection(title: "危害与防护", icon: "exclamationmark.triangle", text: item.hazards).staggered(4)
                BulletSection(title: "高考要点", icon: "target", items: item.examPoints).staggered(5)
                BulletSection(title: "相关反应", icon: "arrow.left.arrow.right",
                              items: item.relatedReactions, subscriptFormulas: true).staggered(6)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                StarButton(isFavorite: store.isFavCompound(item.id)) {
                    store.toggleCompound(item.id)
                }
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Text(subscriptedFormula(item.formula))
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                Spacer()
                Image(systemName: "flask.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(.white.opacity(0.35))
            }
            Text(item.name)
                .font(.title2.bold())
                .foregroundStyle(.white)
            if !item.english.isEmpty {
                Text(item.english)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
            }
            HStack(spacing: 8) {
                if !item.category.isEmpty {
                    Text(item.category)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.deepTeal)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(.white.opacity(0.92), in: Capsule())
                }
                if item.molarMass > 0 {
                    Text("摩尔质量 \(formatMass(item.molarMass)) g/mol")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(.white.opacity(0.22), in: Capsule())
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.heroGradient,
                    in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: Theme.teal.opacity(0.35), radius: 16, x: 0, y: 8)
    }
}
