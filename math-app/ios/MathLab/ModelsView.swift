import SwiftUI

/// 模型总目录：胶囊分类筛选 + 搜索 + 卡片列表
struct ModelsView: View {
    var initialCategory: String = "全部"
    @State private var category: String
    @State private var query = ""
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }

    init(initialCategory: String = "全部") {
        self.initialCategory = initialCategory
        _category = State(initialValue: initialCategory)
    }

    private var filtered: [MathModel] {
        Catalog.search(query).filter { category == "全部" || $0.category == category }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CapsuleSearchField(placeholder: "搜模型：外接球、离心率、二面角", text: $query)
                StepDIYCompactEntry()
                ChipRow(options: Catalog.categories, selection: $category)
                if category == "全部" && query.isEmpty
                    && MathDataStore.mustKnowCount > 0 {
                    MustKnowEntryCard()
                }
                if !query.isEmpty {
                    MustKnowSearchHits(query: query)
                }
                if category == "全部" || category == "圆锥曲线"
                    || category == "立体几何" || category == "三角·向量·概率" {
                    ExtraTopicSections(query: query, category: category)
                }
                if category == "全部" && query.isEmpty {
                    ExpandEntryCard()
                    HDHallEntryCard()
                }
                if category == "函数" && MathDataStore.isLoaded {
                    // 函数实验室数据驱动：families/性质/导数分组 +
                    // 图像变换/零点入口（math-data.json）
                    FunctionLabSections(query: query)
                    SectionTitle(title: "经典立体模型",
                                 subtitle: "拖动滑杆，模型实时变形")
                    LazyVGrid(columns: adaptiveColumns(
                                  regular: isRegular, minimum: 360),
                              spacing: 12) {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { index, model in
                            NavigationLink(value: model) {
                                ModelCard(model: model,
                                          isFavorite: store.favoriteModels.contains(model.id))
                            }
                            .buttonStyle(PressableStyle())
                            .staggered(index)
                        }
                    }
                } else if filtered.isEmpty {
                    EmptyStateView(icon: "cube.transparent", title: "没有找到模型",
                                   message: "换个关键词试试，如「外接球」「正弦」「渐近线」。")
                } else {
                    LazyVGrid(columns: adaptiveColumns(
                                  regular: isRegular, minimum: 360),
                              spacing: 12) {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { index, model in
                            NavigationLink(value: model) {
                                ModelCard(model: model,
                                          isFavorite: store.favoriteModels.contains(model.id))
                            }
                            .buttonStyle(PressableStyle())
                            .staggered(index)
                        }
                    }
                }
            }
            .padding(isRegular ? 24 : 16)
            .readableWidth(1240)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("模型")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: category)
    }
}

struct ModelCard: View {
    var model: MathModel
    var isFavorite: Bool = false

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: model.icon)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(Theme.tileGradient(model.gradientIndex),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(model.title).font(.headline)
                    if isFavorite {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundStyle(Theme.amber)
                    }
                }
                Text(model.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                TagChip(text: model.category)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .mathCard(padding: 14)
    }
}

/// 模型详情：上方真 3D（自由旋转/缩放）+ 参数滑杆实时变形与读数，
/// 下方详情区（公式/要点/易错点），文字不挤进模型里。
struct ModelDetailView: View {
    var model: MathModel
    @State private var params: ModelParams
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }

    init(model: MathModel) {
        self.model = model
        _params = State(initialValue: model.defaults)
    }

    private var descriptors: [ParamDescriptor] {
        model.paramSpecs.map {
            $0.descriptor(defaultValue: model.defaults[$0.key])
        }
    }

    var body: some View {
        // 舞台 + 参数 Dock 固定在滚动区外：调参时 3D 与实时读数
        // 始终可见，不再下滑调、上滑看；其余内容在下方滚动。
        GeometryReader { geo in
        VStack(spacing: 0) {
            ScenePanel(model: model, params: params,
                       fpsCap: min(store.fpsCap, 60),
                       highQuality: store.highQuality,
                       height: AdaptiveStage.height(
                           container: geo.size, regular: isRegular),
                       descriptors: descriptors,
                       paramBinding: { descriptor in
                           binding(for: descriptor)
                       },
                       onResetParams: { params = model.defaults },
                       readoutLines: MathSceneBuilder.readouts(
                           model: model, params: params),
                       showPlot: false,
                       compactDock: !isRegular
                           && geo.size.height < 720,
                       sideDock: AdaptiveStage.sideDock(
                           container: geo.size, regular: isRegular))
                .padding(.horizontal, isRegular ? 24 : 16)
                .padding(.top, 8)
                .padding(.bottom, 4)
                .readableWidth(1280)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // iPad regular：讲解紧跟舞台与 Dock 同屏可达，
                    // 不远距离滚动；compact 保持原顺序不变
                    if isRegular {
                        TeachingPanel(topicID: model.id, params: params,
                                      paramSpecs: model.paramSpecs)
                    }
                    ScenePlotSection(model: model, params: params)
                    MathHDPanel(topicID: model.id)
                    if !isRegular {
                        // 线C讲解层挂载：分步讲解/标注/推导，读当前参数联动
                        TeachingPanel(topicID: model.id, params: params,
                                      paramSpecs: model.paramSpecs)
                    }

                    // 实时读数（Dock 内已同步显示前两行，此处全量）
                    VStack(alignment: .leading, spacing: 8) {
                        Label("实时读数",
                              systemImage: safeSymbolName("gauge.with.dots.needle.50percent", fallback: "speedometer"))
                            .font(.headline)
                            .foregroundStyle(Theme.violet)
                        ForEach(MathSceneBuilder.readouts(
                                    model: model, params: params),
                                id: \.self) { line in
                            MathText(text: line, size: 16)
                        }
                    }
                    .mathCard()

                    DetailSection(title: "核心公式", icon: "function",
                                  text: model.formula)
                    BulletSection(title: "要点", icon: "lightbulb",
                                  items: model.points)
                    BulletSection(title: "易错提醒",
                                  icon: "exclamationmark.triangle",
                                  items: model.pitfalls)
                }
                .padding(isRegular ? 24 : 16)
                .readableWidth(1100)
            }
        }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(model.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                StarButton(isFavorite: store.favoriteModels.contains(model.id)) {
                    store.toggleModelFavorite(model.id)
                }
            }
        }
        .onAppear {
            store.markVisited(modelID: model.id)
        }
    }

    private func binding(for descriptor: ParamDescriptor) -> Binding<Double> {
        Binding(get: { params[descriptor.key] },
                set: { params[descriptor.key] = $0 })
    }

}

// MARK: - 必考点模型（mustKnowModels 数据驱动）
// 8 组约 52 个 topic：不等式 / 集合逻辑 / 复数 / 平面解析 /
// 三角解三角形 / 数列 / 向量 / 计数概率统计。
// 数据未合入时 count 为 0，入口与搜索命中自动隐藏，不留死入口。

/// 分组图标（按组名关键词，兜底通用图标）
func mustKnowIcon(forGroupTitle title: String) -> String {
    if title.contains("不等式") { return "greaterthan.circle" }
    if title.contains("集合") || title.contains("逻辑") {
        return "circle.grid.2x2"
    }
    if title.contains("复数") { return "number.circle" }
    if title.contains("解析") || title.contains("直线") || title.contains("圆") {
        return "chart.xyaxis.line"
    }
    if title.contains("三角") { return "triangle" }
    if title.contains("数列") { return "list.number" }
    if title.contains("向量") { return "arrow.up.right" }
    if title.contains("计数") || title.contains("概率")
        || title.contains("统计") { return "chart.bar" }
    return "target"
}

/// 模型 Tab 顶部入口卡（深色渐变胶囊风，与首页入口一致）
struct MustKnowEntryCard: View {
    var body: some View {
        NavigationLink {
            MustKnowView()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "target")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(.white.opacity(0.22),
                                in: RoundedRectangle(cornerRadius: 16,
                                                     style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text("必考点模型").font(.headline)
                        .foregroundStyle(.white)
                    Text("\(MathDataStore.mustKnowGroups.count) 组 · "
                         + "\(MathDataStore.mustKnowCount) 个模型 · "
                         + "参数滑杆实时读数")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(16)
            .background(Theme.heroGradient,
                        in: RoundedRectangle(cornerRadius: Theme.corner,
                                             style: .continuous))
            .shadow(color: Theme.violet.opacity(0.35), radius: 14, x: 0, y: 6)
        }
        .buttonStyle(PressableStyle())
    }
}

/// 模型 Tab 搜索命中（标题/关键词/分组名），直达 topic 详情
struct MustKnowSearchHits: View {
    var query: String
    @Environment(\.horizontalSizeClass) private var hSizeClass

    var body: some View {
        let hits = MathDataStore.searchMustKnow(query)
        if !hits.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "必考点模型",
                             subtitle: "命中 \(hits.count) 个专题")
                LazyVGrid(columns: adaptiveColumns(
                              regular: hSizeClass == .regular,
                              minimum: 360),
                          spacing: 12) {
                ForEach(Array(hits.enumerated()), id: \.element.id) {
                    index, hit in
                    NavigationLink {
                        FunctionTopicDetailView(topic: hit.topic,
                                                tag: hit.groupTitle)
                    } label: {
                        TopicRow(icon: topicIcon(forTopicID: hit.topic.id),
                                 gradientIndex: index,
                                 title: hit.topic.title,
                                 subtitle: MathDataStore.display(
                                     hit.topic.subtitle),
                                 tag: "必考点 · \(hit.groupTitle)")
                    }
                    .buttonStyle(PressableStyle())
                    .staggered(index)
                }
                }
            }
        }
    }
}

/// 必考点模型页：胶囊搜索 + 8 组分组列表 → topic 详情
/// （滑杆 1-3 实时读数、core/formulas 横杠渲染、pitfalls、
/// examAsks、animationSteps、配套例题均在详情页）
struct MustKnowView: View {
    @State private var query = ""
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }

    private func matches(_ topic: FunctionTopic,
                         groupTitle: String) -> Bool {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        if q.isEmpty { return true }
        return topic.title.lowercased().contains(q)
            || topic.subtitle.contains(q)
            || topic.keywords.contains(q)
            || groupTitle.contains(q)
    }

    private var visibleGroups: [(group: MustKnowGroup,
                                  topics: [FunctionTopic])] {
        MathDataStore.mustKnowGroups.compactMap { group in
            let topics = group.topics.filter {
                matches($0, groupTitle: group.title)
            }
            return topics.isEmpty ? nil : (group: group, topics: topics)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                CapsuleSearchField(
                    placeholder: "搜必考点：基本不等式、复数、解三角形",
                    text: $query)
                if MathDataStore.mustKnowCount == 0 {
                    EmptyStateView(
                        icon: "target", title: "必考点模型暂时打不开",
                        message: "内容未能加载，先去模型实验室看立体模型。")
                } else if visibleGroups.isEmpty {
                    EmptyStateView(
                        icon: "magnifyingglass", title: "没有找到必考点",
                        message: "换个关键词试试，如「不等式」「复数」「数列」。")
                } else {
                    groupsSection
                }
            }
            .padding(isRegular ? 24 : 16)
            .readableWidth(1240)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("必考点模型")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.spring(response: 0.45, dampingFraction: 0.85),
                   value: query)
    }

    private var groupsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
                ForEach(Array(visibleGroups.enumerated()),
                        id: \.element.group.id) { groupIndex, entry in
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(
                            title: entry.group.title,
                            subtitle: entry.group.subtitle.isEmpty
                                ? "\(entry.topics.count) 个模型"
                                : entry.group.subtitle)
                        LazyVGrid(columns: adaptiveColumns(
                                      regular: isRegular, minimum: 360),
                                  spacing: 12) {
                        ForEach(Array(entry.topics.enumerated()),
                                id: \.element.id) { index, topic in
                            NavigationLink {
                                FunctionTopicDetailView(
                                    topic: topic,
                                    tag: entry.group.title)
                            } label: {
                                TopicRow(
                                    icon: mustKnowIcon(
                                        forGroupTitle: entry.group.title),
                                    gradientIndex: groupIndex + index,
                                    title: topic.title,
                                    subtitle: MathDataStore.display(
                                        topic.subtitle),
                                    tag: entry.group.title)
                            }
                            .buttonStyle(PressableStyle())
                            .staggered(index)
                        }
                        }
                    }
                }
        }
    }
}

/// 步骤演出 + DIY 搭建台紧凑入口（线C，模型页一行双按钮）
struct StepDIYCompactEntry: View {
    var body: some View {
        HStack(spacing: 12) {
            NavigationLink {
                StepPerformanceListView()
            } label: {
                entryLabel(icon: "play.rectangle.on.rectangle.fill",
                           title: "步骤演出",
                           subtitle: "\(StepCatalog.all.count) 场 · 可暂停拖进度",
                           gradientIndex: 1)
            }
            .buttonStyle(PressableStyle())
            NavigationLink {
                DIYBenchListView()
            } label: {
                entryLabel(icon: "wrench.and.screwdriver.fill",
                           title: "DIY 搭建台",
                           subtitle: "\(DIYCatalog.all.count) 任务 · 选错看后果",
                           gradientIndex: 3)
            }
            .buttonStyle(PressableStyle())
        }
    }

    private func entryLabel(icon: String, title: String, subtitle: String,
                            gradientIndex: Int) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(Theme.tileGradient(gradientIndex),
                            in: RoundedRectangle(cornerRadius: 12,
                                                 style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card,
                    in: RoundedRectangle(cornerRadius: 16,
                                         style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(Theme.cardStroke, lineWidth: 1))
    }
}

/// 高清展厅入口（线A 81 件逐件建模）
struct HDHallEntryCard: View {
    var body: some View {
        NavigationLink {
            MathHDHallView()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "building.columns.fill")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(.white.opacity(0.22),
                                in: RoundedRectangle(cornerRadius: 16,
                                                     style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text("高清展厅").font(.headline).foregroundStyle(.white)
                    Text("\(MathHD.modelNames.count) 件立体模型 · \(MathHD.materialNames.count) 套材质 · \(MathHD.environmentNames.count) 套环境")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(16)
            .background(Theme.heroGradient,
                        in: RoundedRectangle(cornerRadius: Theme.corner,
                                             style: .continuous))
        }
        .buttonStyle(PressableStyle())
    }
}

/// 圆锥/立体/三角数列向量概率 79 专题分组（集成接线，专属场景+滑杆）
struct ExtraTopicSections: View {
    var query: String
    var category: String
    @Environment(\.horizontalSizeClass) private var hSizeClass

    private func groupVisible(_ title: String) -> Bool {
        switch category {
        case "全部": return true
        case "圆锥曲线": return title == "圆锥曲线"
        case "立体几何":
            return ["立体几何", "外接球与内切球", "空间向量与位置关系"]
                .contains(title)
        case "三角·向量·概率": return title.hasPrefix("三角")
        default: return false
        }
    }

    private func matches(_ topic: FunctionTopic) -> Bool {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        if q.isEmpty { return true }
        return topic.title.lowercased().contains(q)
            || topic.subtitle.contains(q) || topic.keywords.contains(q)
            || topic.id.contains(q)
    }

    var body: some View {
        ForEach(Array(MathDataStore.topicGroups.enumerated()),
                id: \.offset) { groupIndex, group in
            let topics = group.topics.filter { matches($0) }
            if groupVisible(group.title) && !topics.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(title: group.title,
                                 subtitle: "\(topics.count) 个专题 · \(group.subtitle)")
                    LazyVGrid(columns: adaptiveColumns(
                                  regular: hSizeClass == .regular,
                                  minimum: 360),
                              spacing: 12) {
                    ForEach(Array(topics.enumerated()), id: \.element.id) {
                        index, topic in
                        NavigationLink {
                            FunctionTopicDetailView(topic: topic,
                                                    tag: group.title)
                        } label: {
                            TopicRow(
                                icon: topicIcon(forTopicID: topic.id),
                                gradientIndex: groupIndex + index,
                                title: topic.title,
                                subtitle: MathDataStore.display(
                                    topic.subtitle),
                                tag: group.title)
                        }
                        .buttonStyle(PressableStyle())
                    }
                    }
                }
            }
        }
    }
}
