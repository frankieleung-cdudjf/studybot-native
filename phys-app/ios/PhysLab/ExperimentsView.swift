import SwiftUI

/// 实验 Tab：分类筛选（力学/电学/电磁/光学/热学/波动/原子…）+ 搜索 + 列表。
struct ExperimentsView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }

    @State private var category = "全部"
    @State private var query = ""

    private var filtered: [Experiment] {
        store.data.experiments.filter { e in
            (category == "全部" || e.category == category)
                && (query.isEmpty
                    || e.title.localizedCaseInsensitiveContains(query)
                    || e.summary.localizedCaseInsensitiveContains(query)
                    || e.tags.contains { $0.localizedCaseInsensitiveContains(query) })
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                CategoryChips(categories: store.experimentCategories,
                              selection: $category)
                Text("共 \(filtered.count) 个实验")
                    .font(.caption).foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                if filtered.isEmpty {
                    EmptyStateView(icon: "testtube.2",
                                   title: "没有符合条件的实验",
                                   message: "换个分类或关键词试试。")
                } else {
                    LazyVGrid(columns: PhysLayout.columns(regular: isRegular,
                                                          minimum: 360),
                              spacing: 12) {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { i, e in
                            NavigationLink(value: e) {
                                ExperimentRow(experiment: e)
                            }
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
        .navigationTitle("实验")
        .searchable(text: $query, prompt: "搜索实验、器材、标签")
    }
}

/// 实验行卡片（列表/首页精选/收藏/搜索共用）
struct ExperimentRow: View {
    var experiment: Experiment
    @EnvironmentObject private var store: DataStore

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.categoryColor(experiment.category).gradient)
                    .frame(width: 56, height: 56)
                Image(systemName: Theme.categoryIcon(experiment.category))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(experiment.title)
                        .font(.headline)
                        .foregroundStyle(Color.primary)
                        .lineLimit(1)
                    if store.isFavorite(experiment.favoriteKey) {
                        Image(systemName: "star.fill")
                            .font(.caption).foregroundStyle(Theme.amber)
                    }
                }
                PhysRichText(experiment.summary, fontSize: 15, color: .secondary, maxLines: 2)
                HStack(spacing: 6) {
                    TagPill(text: experiment.category,
                            color: Theme.categoryColor(experiment.category))
                    if !experiment.difficulty.isEmpty {
                        TagPill(text: experiment.difficulty, color: Theme.amber)
                    }
                    if experiment.durationMinutes > 0 {
                        TagPill(text: "约 \(experiment.durationMinutes) 分钟",
                                color: Color.secondary)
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

/// 实验详情：3D 舞台（参数可调）→ 器材/步骤/现象/原理/误差 →
/// DIY 实验台 → 考场解析 → 例题。3D/DIY/例题走 Phys3DPlaceholder 接口。
struct ExperimentDetailView: View {
    var experiment: Experiment
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }


    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                PhysStageView(sceneKind: experiment.sceneKind,
                              title: experiment.title)
                LazyVGrid(columns: PhysLayout.columns(regular: isRegular, minimum: 420),
                          alignment: .leading, spacing: 12) {
                if !experiment.apparatus.isEmpty {
                    listCard(title: "实验器材", icon: "wrench.and.screwdriver.fill",
                             color: Theme.accent, items: experiment.apparatus,
                             numbered: false)
                }
                if !experiment.steps.isEmpty {
                    listCard(title: "实验步骤", icon: "list.number",
                             color: Color(red: 0.05, green: 0.62, blue: 0.75),
                             items: experiment.steps, numbered: true)
                }
                }
                PhysStepStageView(experimentId: experiment.id,
                                  title: experiment.title,
                                  sceneKind: experiment.sceneKind,
                                  apparatus: experiment.apparatus,
                                  textSteps: experiment.steps)
                LazyVGrid(columns: PhysLayout.columns(regular: isRegular, minimum: 420),
                          alignment: .leading, spacing: 12) {
                if !experiment.phenomena.isEmpty {
                    listCard(title: "现象观察", icon: "eye.fill",
                             color: Color(red: 0.15, green: 0.72, blue: 0.40),
                             items: experiment.phenomena, numbered: false)
                }
                if !experiment.principle.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "实验原理", color: Theme.accent)
                        PhysRichText(experiment.principle, fontSize: 17)
                    }
                    .physCard()
                }
                if !experiment.errors.isEmpty {
                    listCard(title: "误差分析", icon: "exclamationmark.triangle.fill",
                             color: Theme.amber, items: experiment.errors,
                             numbered: false)
                }
                }
                PhysDIYSectionView(experimentTitle: experiment.title,
                                   apparatus: experiment.apparatus)
                PhysExamAnalysisSectionView(title: experiment.title,
                                            points: experiment.examPoints)
                PhysExampleSectionView(topic: experiment.title + experiment.category,
                                       exampleIds: experiment.exampleIds)
            }
            .adaptivePage(regularMax: 1180)
            .padding(.vertical, 16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(experiment.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                FavoriteButton(isFavorite: store.isFavorite(experiment.favoriteKey)) {
                    store.toggleFavorite(experiment.favoriteKey)
                }
            }
        }
        .onAppear { store.markViewed(experiment.favoriteKey) }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                TagPill(text: experiment.category,
                        color: Theme.categoryColor(experiment.category))
                if !experiment.difficulty.isEmpty {
                    TagPill(text: experiment.difficulty, color: Theme.amber)
                }
                if experiment.durationMinutes > 0 {
                    TagPill(text: "约 \(experiment.durationMinutes) 分钟",
                            color: Color.secondary)
                }
                ForEach(experiment.tags.prefix(3), id: \.self) { tag in
                    TagPill(text: tag, color: Theme.accent)
                }
            }
            }
            Text(experiment.title).font(.title2.weight(.bold))
            if !experiment.summary.isEmpty {
                PhysRichText(experiment.summary, fontSize: 15, color: .secondary)
            }
        }
    }

    private func listCard(title: String, icon: String, color: Color,
                          items: [String], numbered: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: icon).foregroundStyle(color)
                Text(title).font(.headline)
            }
            ForEach(Array(items.enumerated()), id: \.offset) { i, item in
                HStack(alignment: .top, spacing: 10) {
                    if numbered {
                        Text("\(i + 1)")
                            .font(.caption.weight(.bold)).foregroundStyle(.white)
                            .frame(width: 22, height: 22)
                            .background(color, in: Circle())
                    } else {
                        Circle().fill(color).frame(width: 7, height: 7)
                            .padding(.top, 7)
                    }
                    PhysRichText(item, fontSize: 15)
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(maxWidth: .infinity,
               maxHeight: isRegular ? .infinity : nil,
               alignment: .topLeading)
        .physCard()
    }
}
