import SwiftUI

/// 模型 Tab：物理模型分类筛选 + 搜索 + 列表（斜面/圆周/天体/电场/复合场…）。
struct ModelsView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }

    @State private var category = "全部"
    @State private var query = ""

    private var filtered: [PhysModel] {
        store.data.models.filter { m in
            (category == "全部" || m.category == category)
                && (query.isEmpty
                    || m.title.localizedCaseInsensitiveContains(query)
                    || m.summary.localizedCaseInsensitiveContains(query)
                    || m.tags.contains { $0.localizedCaseInsensitiveContains(query) })
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                CategoryChips(categories: store.modelCategories,
                              selection: $category)
                Text("共 \(filtered.count) 个模型")
                    .font(.caption).foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                if filtered.isEmpty {
                    EmptyStateView(icon: "cube.transparent",
                                   title: "没有符合条件的模型",
                                   message: "换个分类或关键词试试。")
                } else {
                    LazyVGrid(columns: PhysLayout.columns(regular: isRegular,
                                                          minimum: 360),
                              spacing: 12) {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { i, m in
                            NavigationLink(value: m) { ModelRow(model: m) }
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
        .navigationTitle("模型")
        .searchable(text: $query, prompt: "搜索模型、公式、标签")
    }
}

/// 模型行卡片（列表/首页精选/收藏/搜索共用）
struct ModelRow: View {
    var model: PhysModel
    @EnvironmentObject private var store: DataStore

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.categoryColor(model.category).gradient)
                    .frame(width: 56, height: 56)
                Image(systemName: "cube.transparent.fill")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(model.title)
                        .font(.headline)
                        .foregroundStyle(Color.primary)
                        .lineLimit(1)
                    if store.isFavorite(model.favoriteKey) {
                        Image(systemName: "star.fill")
                            .font(.caption).foregroundStyle(Theme.amber)
                    }
                }
                PhysRichText(model.summary, fontSize: 15, color: .secondary, maxLines: 2)
                HStack(spacing: 6) {
                    TagPill(text: model.category,
                            color: Theme.categoryColor(model.category))
                    if let first = model.formulas.first {
                        TagPill(text: first, color: Theme.accent)
                    }
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .physCard(padding: 14)
    }
}

/// 模型详情：3D 舞台（参数联动）→ 原理 → 核心公式 → 要点 → 易错 → 例题。
struct ModelDetailView: View {
    var model: PhysModel
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }


    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        TagPill(text: model.category,
                                color: Theme.categoryColor(model.category))
                        ForEach(model.tags.prefix(3), id: \.self) { tag in
                            TagPill(text: tag, color: Theme.accent)
                        }
                    }
                    }
                    Text(model.title).font(.title2.weight(.bold))
                    if !model.summary.isEmpty {
                        PhysRichText(model.summary, fontSize: 15, color: .secondary)
                    }
                }
                PhysStageView(sceneKind: model.sceneKind, title: model.title)
                if !model.principle.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "模型原理", color: Theme.accent)
                        PhysRichText(model.principle, fontSize: 17)
                    }
                    .physCard()
                }
                if !model.formulas.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "核心公式",
                                      color: Color(red: 0.05, green: 0.62, blue: 0.75))
                        LazyVGrid(columns: PhysLayout.columns(regular: isRegular,
                                                              minimum: 320),
                                  spacing: 10) {
                        ForEach(model.formulas, id: \.self) { f in
                            PhysFormulaText(expression: f, fontSize: 19)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Theme.cardMuted,
                                            in: RoundedRectangle(cornerRadius: 12,
                                                                 style: .continuous))
                        }
                        }
                    }
                    .physCard()
                }
                if !model.keyPoints.isEmpty {
                    bulletCard(title: "要点拆解", icon: "key.fill",
                               color: Color(red: 0.15, green: 0.72, blue: 0.40),
                               items: model.keyPoints)
                }
                if !model.pitfalls.isEmpty {
                    bulletCard(title: "易错提醒", icon: "exclamationmark.triangle.fill",
                               color: Theme.amber, items: model.pitfalls)
                }
                PhysExamAnalysisSectionView(title: model.title)
                PhysExampleSectionView(topic: model.title + model.category,
                                       exampleIds: model.exampleIds)
            }
            .adaptivePage(regularMax: 1180)
            .padding(.vertical, 16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(model.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                FavoriteButton(isFavorite: store.isFavorite(model.favoriteKey)) {
                    store.toggleFavorite(model.favoriteKey)
                }
            }
        }
        .onAppear { store.markViewed(model.favoriteKey) }
    }

    private func bulletCard(title: String, icon: String, color: Color,
                            items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: icon).foregroundStyle(color)
                Text(title).font(.headline)
            }
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(alignment: .top, spacing: 10) {
                    Circle().fill(color).frame(width: 7, height: 7).padding(.top, 7)
                    PhysRichText(item, fontSize: 15)
                    Spacer(minLength: 0)
                }
            }
        }
        .physCard()
    }
}
