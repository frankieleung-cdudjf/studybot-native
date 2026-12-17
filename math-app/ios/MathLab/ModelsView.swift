import SwiftUI

/// 模型总目录：胶囊分类筛选 + 搜索 + 卡片列表
struct ModelsView: View {
    var initialCategory: String = "全部"
    @State private var category: String
    @State private var query = ""
    @EnvironmentObject private var store: DataStore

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
                CapsuleSearchField(placeholder: "搜模型：外接球 / 离心率 / 二面角", text: $query)
                StepDIYCompactEntry()
                ChipRow(options: Catalog.categories, selection: $category)
                if category == "全部" && query.isEmpty
                    && MathDataStore.mustKnowCount > 0 {
                    MustKnowEntryCard()
                }
                if !query.isEmpty {
                    MustKnowSearchHits(query: query)
                }
                if category == "函数" && MathDataStore.isLoaded {
                    // 函数实验室数据驱动：families/性质/导数分组 +
                    // 图像变换/零点入口（math-data.json）
                    FunctionLabSections(query: query)
                    SectionTitle(title: "经典 3D 模型",
                                 subtitle: "专属场景 · 参数滑杆实时变形")
                    LazyVStack(spacing: 12) {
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
                    LazyVStack(spacing: 12) {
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
            .padding(16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("模型")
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
    @State private var showLabels: Bool
    @State private var showAxes: Bool
    @EnvironmentObject private var store: DataStore

    init(model: MathModel) {
        self.model = model
        _params = State(initialValue: model.defaults)
        _showLabels = State(initialValue: true)
        _showAxes = State(initialValue: true)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // 3D 模型区
                ZStack(alignment: .topTrailing) {
                    MathScene3DView(
                        model: model, params: params,
                        options: SceneOptions(showLabels: showLabels, showAxes: showAxes),
                        fpsCap: store.fpsCap, highQuality: store.highQuality)
                        .frame(height: 380)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.corner,
                                                    style: .continuous))
                    VStack(spacing: 8) {
                        toggleChip(icon: "textformat", title: "标注", isOn: $showLabels)
                        toggleChip(icon: "rotate.3d", title: "坐标", isOn: $showAxes)
                    }
                    .padding(12)
                }
                .overlay(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .stroke(Theme.cardStroke, lineWidth: 1))
                Text("拖动旋转 · 双指缩放 · 滑杆实时变形")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                // 参数滑杆
                VStack(alignment: .leading, spacing: 14) {
                    Label("参数调节", systemImage: "slider.horizontal.3")
                        .font(.headline)
                        .foregroundStyle(Theme.violet)
                    ForEach(model.paramSpecs) { spec in
                        VStack(spacing: 4) {
                            HStack {
                                Text(spec.label).font(.subheadline.weight(.medium))
                                Spacer()
                                Text(fmt(params[spec.key]))
                                    .font(.subheadline.monospacedDigit().weight(.semibold))
                                    .foregroundStyle(Theme.cyan)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 3)
                                    .background(Theme.cyan.opacity(0.14), in: Capsule())
                            }
                            Slider(value: binding(for: spec),
                                   in: spec.range, step: spec.step)
                                .tint(Theme.violet)
                        }
                    }
                    Button {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                            params = model.defaults
                        }
                    } label: {
                        Label("恢复默认参数", systemImage: "arrow.counterclockwise")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(PressableStyle())
                    .background(Theme.violet.opacity(0.12), in: Capsule())
                    .foregroundStyle(Theme.violet)
                }
                .mathCard()

                // 实时读数
                VStack(alignment: .leading, spacing: 8) {
                    Label("实时读数", systemImage: "gauge.with.dots.needle.50percent")
                        .font(.headline)
                        .foregroundStyle(Theme.violet)
                    ForEach(MathSceneBuilder.readouts(model: model, params: params),
                            id: \.self) { line in
                        MathText(text: line, size: 16)
                    }
                }
                .mathCard()

                DetailSection(title: "核心公式", icon: "function", text: model.formula)
                BulletSection(title: "要点", icon: "lightbulb", items: model.points)
                BulletSection(title: "易错提醒", icon: "exclamationmark.triangle",
                              items: model.pitfalls)
            }
            .padding(16)
        }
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
            showLabels = store.showLabels
            showAxes = store.showAxes
            store.markVisited(modelID: model.id)
        }
    }

    private func binding(for spec: ParamSpec) -> Binding<Double> {
        Binding(get: { params[spec.key] },
                set: { params[spec.key] = $0 })
    }

    private func toggleChip(icon: String, title: String,
                            isOn: Binding<Bool>) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                isOn.wrappedValue.toggle()
            }
        } label: {
            Label(title, systemImage: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isOn.wrappedValue ? Color.white : Color.primary)
                .padding(.horizontal, 12)
                .frame(minHeight: 36)
                .background {
                    if isOn.wrappedValue {
                        Capsule().fill(Theme.heroGradient)
                    } else {
                        Capsule().fill(.ultraThinMaterial)
                    }
                }
        }
        .buttonStyle(PressableStyle(scale: 0.92))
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

    var body: some View {
        let hits = MathDataStore.searchMustKnow(query)
        if !hits.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "必考点模型",
                             subtitle: "命中 \(hits.count) 个专题")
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

/// 必考点模型页：胶囊搜索 + 8 组分组列表 → topic 详情
/// （滑杆 1-3 实时读数、core/formulas 横杠渲染、pitfalls、
/// examAsks、animationSteps、配套例题均在详情页）
struct MustKnowView: View {
    @State private var query = ""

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
                    placeholder: "搜必考点：基本不等式 / 复数 / 解三角形",
                    text: $query)
                if MathDataStore.mustKnowCount == 0 {
                    EmptyStateView(
                        icon: "target", title: "必考点模型待接入",
                        message: "math-data.json 的 mustKnowModels 合入后，"
                            + "这里按组显示全部必考点模型。")
                } else if visibleGroups.isEmpty {
                    EmptyStateView(
                        icon: "magnifyingglass", title: "没有找到必考点",
                        message: "换个关键词试试，如「不等式」「复数」「数列」。")
                } else {
                    ForEach(Array(visibleGroups.enumerated()),
                            id: \.element.group.id) { groupIndex, entry in
                        VStack(alignment: .leading, spacing: 12) {
                            SectionTitle(
                                title: entry.group.title,
                                subtitle: entry.group.subtitle.isEmpty
                                    ? "\(entry.topics.count) 个模型"
                                    : entry.group.subtitle)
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
            .padding(16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("必考点模型")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.spring(response: 0.45, dampingFraction: 0.85),
                   value: query)
    }
}

/// 步骤演出 + DIY 搭建台紧凑入口（模型页一行双按钮，不占首页大片）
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
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.bold)).foregroundStyle(.primary)
                Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(Theme.cardStroke, lineWidth: 1))
    }
}
