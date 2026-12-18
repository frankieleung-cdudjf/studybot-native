import SwiftUI

/// 首页：品牌渐变头 + 胶囊搜索直达 + 六宫格入口 + 弱项横滑 + 公式速查
struct HomeView: View {
    @State private var query = ""
    @EnvironmentObject private var store: DataStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var hSizeClass
    /// AX 大字体（AX1–AX5）下改纵向排布，防 hero/宫格横向溢出截断
    private var isAccessibilitySize: Bool { dynamicTypeSize.isAccessibilitySize }
    /// iPad regular 宽度（分屏窄窗自动回落 compact 原布局）
    private var isRegular: Bool { hSizeClass == .regular }

    private var searchResults: [MathModel] {
        query.trimmingCharacters(in: .whitespaces).isEmpty
            ? [] : Catalog.search(query)
    }

    private var topicResults: [FunctionTopic] {
        MathDataStore.searchTopics(query)
    }

    private var mustKnowResults: [MustKnowHit] {
        MathDataStore.searchMustKnow(query)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                hero
                CapsuleSearchField(placeholder: "搜考点、公式、模型：外接球、基本不等式…",
                                   text: $query)
                if !searchResults.isEmpty || !topicResults.isEmpty
                    || !mustKnowResults.isEmpty {
                    searchSection
                } else {
                    grid
                    weakSpots
                    continueLearning
                    formulaStrip
                }
            }
            .padding(isRegular ? 24 : 16)
            .readableWidth(1240)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("数境MathX")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var searchSection: some View {
                LazyVGrid(columns: adaptiveColumns(
                              regular: isRegular, minimum: 340,
                              spacing: 10),
                          spacing: 10) {
                    ForEach(Array(topicResults.enumerated()),
                            id: \.element.id) { index, topic in
                        NavigationLink {
                            FunctionTopicDetailView(topic: topic)
                        } label: {
                            TopicRow(icon: topicIcon(forTopicID: topic.id),
                                     gradientIndex: index,
                                     title: topic.title,
                                     subtitle: MathDataStore.display(topic.subtitle),
                                     tag: "函数实验室")
                        }
                        .buttonStyle(PressableStyle())
                    }
                    ForEach(Array(mustKnowResults.enumerated()),
                            id: \.element.id) { index, hit in
                        NavigationLink {
                            FunctionTopicDetailView(topic: hit.topic,
                                                    tag: hit.groupTitle)
                        } label: {
                            TopicRow(icon: topicIcon(
                                         forTopicID: hit.topic.id),
                                     gradientIndex: index + 2,
                                     title: hit.topic.title,
                                     subtitle: MathDataStore.display(
                                         hit.topic.subtitle),
                                     tag: "必考点 · \(hit.groupTitle)")
                        }
                        .buttonStyle(PressableStyle())
                    }
                    ForEach(searchResults) { model in
                        NavigationLink(value: model) {
                            ModelCard(model: model,
                                      isFavorite: store.favoriteModels.contains(model.id))
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 8) {
            // AX3 等大字体：图标与标题改纵向堆叠，标题/副题允许换行
            // 完整显示，不横向挤压截断（线A整改）
            let layout = isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                : AnyLayout(HStackLayout(spacing: 10))
            layout {
                Image(systemName: "function")
                    // 图标定尺寸：AX 大字体下 .title 会溢出 52pt 底框
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(.white.opacity(0.22),
                                in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("数境MathX").font(.title2.bold()).foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("高中数学 · 看 · 调 · 悟")
                        .font(.subheadline).foregroundStyle(.white.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Text("今天先攻：外接球补形法——拖动滑杆看球心与半径怎么变。")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.95))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.heroGradient,
                    in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Theme.violet.opacity(0.35), radius: 16, x: 0, y: 8)
    }

    private var grid: some View {
        let entries: [(String, String, String, Int)] = [
            ("函数实验室", safeSymbolName("chart.line.uptrend.xyaxis", fallback: "chart.xyaxis.line"), "函数", 0),
            ("圆锥曲线", "cone", "圆锥曲线", 1),
            ("立体几何", "cube", "立体几何", 2),
            ("三角·向量·概率", "ruler", "三角·向量·概率", 3),
        ]
        return VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "模型实验室", subtitle: "立体模型 · 拖动滑杆实时变形")
            LazyVGrid(columns: isAccessibilitySize
                        ? [GridItem(.flexible())]
                        : adaptiveColumns(
                            regular: isRegular, minimum: 240,
                            compact: [GridItem(.flexible()),
                                      GridItem(.flexible())]),
                      spacing: 12) {
                ForEach(Array(entries.enumerated()), id: \.offset) { index, entry in
                    NavigationLink {
                        if entry.2 == "函数" && MathDataStore.isLoaded {
                            FunctionLabView()
                        } else {
                            ModelsView(initialCategory: entry.2)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            Image(systemName: entry.1)
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(.white)
                            Text(entry.0)
                                .font(.headline)
                                .foregroundStyle(.white)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(entry.2 == "函数" && MathDataStore.isLoaded
                             ? "\(MathDataStore.lab?.totalCount ?? 0) 个专题"
                             : "\(Catalog.models.filter { $0.category == entry.2 }.count) 个模型")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.85))
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.tileGradient(entry.3),
                                    in: RoundedRectangle(cornerRadius: Theme.corner,
                                                         style: .continuous))
                    }
                    .buttonStyle(PressableStyle())
                    .staggered(index)
                }
            }
            let entryLayout = isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: 12))
                : AnyLayout(HStackLayout(spacing: 12))
            entryLayout {
                NavigationLink {
                    CheckpointsView()
                } label: {
                    entryCard(icon: "map", title: "考点地图", gradient: 4)
                }
                .buttonStyle(PressableStyle())
                NavigationLink {
                    QuestionsView()
                } label: {
                    entryCard(icon: safeSymbolName("pencil.and.list.clipboard", fallback: "square.and.pencil"), title: "精选演练", gradient: 5)
                }
                .buttonStyle(PressableStyle())
            }
            if MathDataStore.mustKnowCount > 0 {
                MustKnowEntryCard()
            }
            NavigationLink {
                MindMapHomeView()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "point.3.connected.trianglepath.dotted")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.violet)
                        .frame(width: 40, height: 40)
                        .background(Theme.violet.opacity(0.12),
                                    in: RoundedRectangle(cornerRadius: 12,
                                                         style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("思维导图").font(.headline)
                        Text("按章 / 节 / 考点生成大括号图与树状图，可导出 PDF / 图片")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card,
                            in: RoundedRectangle(cornerRadius: Theme.corner,
                                                 style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Theme.corner,
                                          style: .continuous)
                    .stroke(Theme.cardStroke, lineWidth: 1))
            }
            .buttonStyle(PressableStyle())
        }
    }

    private func entryCard(icon: String, title: String, gradient: Int) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).font(.title3.weight(.semibold))
            Text(title).font(.headline)
        }
        .foregroundStyle(.white)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tileGradient(gradient),
                    in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
    }

    private var weakSpots: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "高频弱项", subtitle: "立体几何优先，直达专题模型")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Catalog.weakSpotIDs, id: \.self) { id in
                        if let model = Catalog.model(id: id) {
                            NavigationLink(value: model) {
                                VStack(alignment: .leading, spacing: 8) {
                                    Image(systemName: model.icon)
                                        .font(.title3.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .frame(width: 44, height: 44)
                                        .background(Theme.tileGradient(model.gradientIndex),
                                                    in: RoundedRectangle(cornerRadius: 13,
                                                                         style: .continuous))
                                    Text(model.title).font(.subheadline.weight(.semibold))
                                    Text(model.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(isAccessibilitySize ? 4 : 2)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(14)
                                .frame(width: isAccessibilitySize ? 210
                                       : (isRegular ? 200 : 150),
                                       alignment: .leading)
                                .background(Theme.card,
                                            in: RoundedRectangle(cornerRadius: Theme.corner,
                                                                 style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: Theme.corner,
                                                          style: .continuous)
                                    .stroke(Theme.cardStroke, lineWidth: 1))
                            }
                            .buttonStyle(PressableStyle())
                        }
                    }
                }
                .padding(.vertical, 2)
            }
            .scrollClipDisabledCompat()
        }
    }

    @ViewBuilder
    private var continueLearning: some View {
        if let model = Catalog.model(id: store.lastModelID) {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "继续学习")
                NavigationLink(value: model) {
                    ModelCard(model: model,
                              isFavorite: store.favoriteModels.contains(model.id))
                }
                .buttonStyle(PressableStyle())
            }
        }
    }

    private var formulaStrip: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "公式速查", subtitle: "横杠分数 · 手写式排版")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(ContentData.formulas.prefix(6)) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.name).font(.subheadline.weight(.semibold))
                            MathText(text: item.formula, size: 15)
                        }
                        .padding(14)
                        .frame(width: isAccessibilitySize ? 290
                               : (isRegular ? 290 : 230),
                               alignment: .leading)
                        .background(Theme.card,
                                    in: RoundedRectangle(cornerRadius: Theme.corner,
                                                         style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: Theme.corner,
                                                  style: .continuous)
                            .stroke(Theme.cardStroke, lineWidth: 1))
                    }
                }
                .padding(.vertical, 2)
            }
            .scrollClipDisabledCompat()
        }
    }
}
