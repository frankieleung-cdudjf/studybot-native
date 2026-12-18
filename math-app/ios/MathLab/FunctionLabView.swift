import SwiftUI

// MARK: - 函数实验室（math-data.json 数据驱动）
// families / propertiesTopics / derivativeTopics 分组展示，
// transforms / zeroTopics 独立列表+详情；数据未接入时回退硬编码模型。
// 详情：subtitle/core/formulas/pitfalls/examAsks 全量显示（公式走
// MathText 横杠排版），3D 按专题 id 走线B注册表专属场景（197 个全覆盖），
// 滑杆按 model.params 数据驱动（字典存储，超过 4 个互不覆盖）。

/// 专题 id → 目录经典场景 kind（注册表按 id 优先，未注册明说暂无专属）
func sceneKind(forTopicID id: String) -> ModelKind {
    sceneKind(forTopicID: id, modelKind: "")
}

/// 线B 注册表按 id 逐个专属（MathScenesB），kind 仅作目录模型回退；
/// 滑杆与实时读数按 model.params 数据驱动并与场景联动。
func sceneKind(forTopicID id: String, modelKind: String) -> ModelKind {
    switch id {
    case "fn-quadratic": return .quadratic
    case "fn-sinetype": return .sine
    case "fn-exp": return .exponential
    case "fn-log": return .logarithm
    case "fn-power": return .power
    case "fn-abs": return .absolute
    case "fn-sin", "fn-cos": return .unitCircle
    default:
        if id.hasPrefix("dv-") { return .derivative }
        switch modelKind {
        case "unitCircle", "unitCircleCurve": return .unitCircle
        case "normalCurve": return .normalCurve
        case "vector3d", "vector3D": return .vector3D
        default:
            return ModelKind(rawValue: modelKind) ?? .genericCurve
        }
    }
}

func topicIcon(forTopicID id: String) -> String {
    if id.hasPrefix("dv-") { return safeSymbolName("pencil.and.ruler", fallback: "pencil.and.outline") }
    if id.hasPrefix("tf-") { return "arrow.left.arrow.right" }
    if id.hasPrefix("zero-") { return "scope" }
    if id.hasPrefix("prop") { return "list.bullet.rectangle" }
    if id.hasPrefix("ineq-") { return "greaterthan.circle" }
    if id.hasPrefix("set-") || id.hasPrefix("logic-") {
        return "circle.grid.2x2"
    }
    if id.hasPrefix("complex-") || id.hasPrefix("cplx-") {
        return "number.circle"
    }
    if id.hasPrefix("line-") || id.hasPrefix("circle-")
        || id.hasPrefix("analytic-") || id.hasPrefix("plane-") {
        return "chart.xyaxis.line"
    }
    if id.hasPrefix("conic-") { return "oval" }
    if id.hasPrefix("solid-") || id.hasPrefix("tet-") { return "cube" }
    if id.hasPrefix("circ-") || id.hasPrefix("insc-") {
        return "circle.dashed"
    }
    if id.hasPrefix("coord-") || id.hasPrefix("rel-") {
        return "rotate.3d"
    }
    if id.hasPrefix("trig-") { return "triangle" }
    if id.hasPrefix("seq-") { return "list.number" }
    if id.hasPrefix("vec-") { return "arrow.up.right" }
    if id.hasPrefix("count-") || id.hasPrefix("prob-")
        || id.hasPrefix("stat-") { return "chart.bar" }
    return safeSymbolName("chart.line.uptrend.xyaxis", fallback: "chart.xyaxis.line")
}

/// 独立函数实验室页（首页「函数实验室」入口）
struct FunctionLabView: View {
    @State private var query = ""
    @Environment(\.horizontalSizeClass) private var hSizeClass

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CapsuleSearchField(placeholder: "搜函数专题：单调性、零点、切线放缩",
                                   text: $query)
                FunctionLabSections(query: query)
            }
            .padding(hSizeClass == .regular ? 24 : 16)
            .readableWidth(1240)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("函数实验室")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// 数据驱动分组列表（函数实验室页与模型页「函数」分类共用）
struct FunctionLabSections: View {
    var query: String = ""
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }

    private func matches(_ title: String, _ subtitle: String,
                         _ keywords: String = "") -> Bool {
        return MathSearch.matches(title + " " + subtitle + " " + keywords,
                                  query: query)
    }

    private var families: [FunctionTopic] {
        MathDataStore.families.filter { matches($0.title, $0.subtitle, $0.keywords) }
    }
    private var properties: [FunctionTopic] {
        MathDataStore.propertiesTopics.filter {
            matches($0.title, $0.subtitle, $0.keywords)
        }
    }
    private var derivatives: [FunctionTopic] {
        MathDataStore.derivativeTopics.filter {
            matches($0.title, $0.subtitle, $0.keywords)
        }
    }
    private var transforms: [TransformTopic] {
        MathDataStore.transforms.filter { matches($0.title, $0.rule) }
    }
    private var zeros: [ZeroTopic] {
        MathDataStore.zeroTopics.filter {
            matches($0.title, $0.core.joined(separator: " "))
        }
    }
    private var isEmpty: Bool {
        families.isEmpty && properties.isEmpty && derivatives.isEmpty
            && transforms.isEmpty && zeros.isEmpty
    }

    var body: some View {
        if !MathDataStore.isLoaded {
            EmptyStateView(icon: "function", title: "函数专题暂时打不开",
                           message: "内容未能加载，先去模型实验室看立体模型。")
        } else if isEmpty {
            EmptyStateView(icon: "magnifyingglass", title: "没有找到专题",
                           message: "换个关键词试试，如「单调」「零点」「平移」。")
        } else {
            VStack(alignment: .leading, spacing: 20) {
                topicGroup(title: "函数族", subtitle: "图像 · 性质 · 参数滑杆",
                           topics: families, gradientBase: 0)
                topicGroup(title: "函数性质", subtitle: "定义域 · 单调 · 奇偶 · 周期",
                           topics: properties, gradientBase: 2)
                topicGroup(title: "导数专题", subtitle: "切线 · 单调 · 极值 · 构造",
                           topics: derivatives, gradientBase: 4)
                if !transforms.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(title: "图像变换",
                                     subtitle: "平移 · 伸缩 · 翻折 · 对称")
                        LazyVGrid(columns: adaptiveColumns(
                                      regular: isRegular, minimum: 360),
                                  spacing: 12) {
                        ForEach(Array(transforms.enumerated()), id: \.element.id) {
                            index, topic in
                            NavigationLink {
                                TransformTopicDetailView(topic: topic)
                            } label: {
                                TopicRow(icon: topicIcon(forTopicID: topic.id),
                                         gradientIndex: index + 1,
                                         title: topic.title,
                                         subtitle: MathDataStore.display(topic.rule),
                                         tag: "图像变换")
                            }
                            .buttonStyle(PressableStyle())
                        }
                        }
                    }
                }
                if !zeros.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(title: "零点与方程",
                                     subtitle: "零点个数 · 交点 · 函数模型")
                        LazyVGrid(columns: adaptiveColumns(
                                      regular: isRegular, minimum: 360),
                                  spacing: 12) {
                        ForEach(Array(zeros.enumerated()), id: \.element.id) {
                            index, topic in
                            NavigationLink {
                                ZeroTopicDetailView(topic: topic)
                            } label: {
                                TopicRow(icon: topicIcon(forTopicID: topic.id),
                                         gradientIndex: index + 3,
                                         title: topic.title,
                                         subtitle: topic.core.first.map {
                                             MathDataStore.display($0)
                                         } ?? topic.subtitle,
                                         tag: "零点与方程")
                            }
                            .buttonStyle(PressableStyle())
                        }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func topicGroup(title: String, subtitle: String,
                            topics: [FunctionTopic],
                            gradientBase: Int) -> some View {
        if !topics.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: title, subtitle: subtitle)
                LazyVGrid(columns: adaptiveColumns(
                              regular: isRegular, minimum: 360),
                          spacing: 12) {
                ForEach(Array(topics.enumerated()), id: \.element.id) { index, topic in
                    NavigationLink {
                        FunctionTopicDetailView(topic: topic)
                    } label: {
                        TopicRow(icon: topicIcon(forTopicID: topic.id),
                                 gradientIndex: gradientBase + index,
                                 title: topic.title,
                                 subtitle: MathDataStore.display(topic.subtitle),
                                 tag: title)
                    }
                    .buttonStyle(PressableStyle())
                }
                }
            }
        }
    }
}

struct TopicRow: View {
    var icon: String
    var gradientIndex: Int
    var title: String
    var subtitle: String
    var tag: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(Theme.tileGradient(gradientIndex),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                    .foregroundStyle(.primary)
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                TagChip(text: tag)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .mathCard(padding: 14)
    }
}

// MARK: - 专题详情（families / propertiesTopics / derivativeTopics）

struct FunctionTopicDetailView: View {
    var topic: FunctionTopic
    /// 所属分组标签（必考点模型传分组名，函数实验室为空不显示）
    var tag: String = ""
    @State private var values: [String: Double]
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }

    init(topic: FunctionTopic, tag: String = "") {
        self.topic = topic
        self.tag = tag
        var initial: [String: Double] = [:]
        for (index, param) in topic.params.enumerated() {
            initial[Self.key(index: index, param: param)] = param.safeDefault
        }
        _values = State(initialValue: initial)
    }

    private static func key(index: Int, param: FunctionParam) -> String {
        "\(index):\(param.name)"
    }

    /// 场景参数：全部命名参数进字典（不覆盖），前 4 个按顺序映射 a/b/c/d 槽位
    private var sceneParams: ModelParams {
        var dict: [String: Double] = [:]
        let slots = ["a", "b", "c", "d"]
        for (index, param) in topic.params.enumerated() {
            let value = values[Self.key(index: index, param: param)]
                ?? param.safeDefault
            dict[Self.key(index: index, param: param)] = value
            if index < slots.count {
                // 单位约定（整改线D根因修复）：JSON 参数原样进槽位，
                // 不做任何弧度/度数换算。fn-sin/fn-cos/trig-unit-circle
                // 的 θ/α 本就是弧度，线B场景 unitCircleScene(angle:)
                // 与读数也按弧度消费；旧代码在此把弧度乘 180/π 变成
                // 度数再喂给按弧度解读的场景，θ=π/4 时读数遂变成
                // 「44.98 rad」。目录经典 unit-circle 模型（度数制）
                // 不走此路径，其 paramSpecs 标签已标（度）。
                dict[slots[index]] = value
            }
        }
        if topic.params.isEmpty { dict = ["a": 1, "b": 0, "c": 0, "d": 0] }
        return ModelParams(values: dict)
    }

    private var sceneModel: MathModel {
        MathModel(
            id: topic.id, title: topic.title, subtitle: topic.subtitle,
            category: tag.isEmpty ? "函数" : tag,
            kind: sceneKind(forTopicID: topic.id,
                            modelKind: topic.model?.kind ?? ""),
            icon: topicIcon(forTopicID: topic.id), gradientIndex: 0,
            formula: topic.detail?.formulas.first ?? "",
            keywords: topic.keywords,
            points: topic.detail?.core ?? [],
            pitfalls: topic.detail?.pitfalls ?? [],
            defaults: sceneParams,
            paramSpecs: topic.params.enumerated().map { index, param in
                ParamSpec(key: Self.key(index: index, param: param),
                          label: param.label, range: param.safeRange,
                          step: param.safeStep)
            })
    }

    private var descriptors: [ParamDescriptor] {
        topic.params.enumerated().map { index, param in
            param.descriptor(key: Self.key(index: index, param: param))
        }
    }

    private var readoutLines: [String] {
        MathSceneBuilder.readouts(model: sceneModel, params: sceneParams)
    }

    private var relatedQuestions: [QuizQuestion] {
        MathDataStore.questions(forModuleRef: topic.id)
    }

    var body: some View {
        // 舞台 + 参数 Dock 固定在滚动区外：调参时 3D 与实时读数
        // 始终可见；副标题/详情/例题在下方滚动。
        GeometryReader { geo in
        VStack(spacing: 0) {
            ScenePanel(model: sceneModel, params: sceneParams,
                       fpsCap: min(store.fpsCap, 60),
                       highQuality: store.highQuality,
                       height: AdaptiveStage.height(
                           container: geo.size, regular: isRegular),
                       descriptors: descriptors,
                       paramBinding: { descriptor in
                           binding(for: descriptor)
                       },
                       onResetParams: {
                           for (index, param)
                               in topic.params.enumerated() {
                               values[Self.key(index: index,
                                               param: param)]
                                   = param.safeDefault
                           }
                       },
                       readoutLines: readoutLines,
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
                    if !tag.isEmpty {
                        TagChip(text: "必考点 · \(tag)")
                            .padding(.horizontal, 4)
                    }
                    if !topic.subtitle.isEmpty {
                        MathText(
                            text: MathDataStore.display(topic.subtitle),
                            size: 17, weight: .medium)
                            .padding(.horizontal, 4)
                    }
                    if isRegular {
                        TeachingPanel(topicID: topic.id,
                                      params: sceneParams,
                                      paramSpecs: sceneModel.paramSpecs)
                    }
                    ScenePlotSection(model: sceneModel,
                                     params: sceneParams)
                    MathHDPanel(topicID: topic.id)
                    if !isRegular {
                        // 线C讲解层挂载：分步讲解/标注/推导，读当前参数联动
                        TeachingPanel(topicID: topic.id,
                                      params: sceneParams,
                                      paramSpecs: sceneModel.paramSpecs)
                    }
                    readoutsSection
                    detailSections(detail: topic.detail,
                                   fallbackCore: [],
                                   fallbackPitfalls: [],
                                   fallbackExamAsks: [])

                    if let steps = topic.model?.animationSteps,
                       !steps.isEmpty {
                        BulletSection(
                            title: "演示步骤", icon: "play.circle",
                            items: steps.map {
                                MathDataStore.display($0)
                            })
                    }

                    if !relatedQuestions.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionTitle(
                                title: "配套例题",
                                subtitle: "点选作答，提交后才显示答案与解析")
                            ForEach(relatedQuestions) { question in
                                QuestionCard(question: question)
                            }
                        }
                    }
                }
                .padding(isRegular ? 24 : 16)
                .readableWidth(1100)
            }
        }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(topic.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var readoutsSection: some View {
        // 场景读数随滑杆实时变化；model.readouts 是关注量名称，
        // 合成一行提示，不冒充实时数值
        var lines = MathSceneBuilder.readouts(model: sceneModel,
                                              params: sceneParams)
        let watch = (topic.model?.readouts ?? [])
            .map { MathDataStore.display($0) }
            .filter { !$0.isEmpty }
        if !watch.isEmpty {
            lines.append("关注读数：" + watch.joined(separator: "、"))
        }
        return Group {
            if !lines.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("实时读数", systemImage: safeSymbolName("gauge.with.dots.needle.50percent", fallback: "speedometer"))
                        .font(.headline)
                        .foregroundStyle(Theme.violet)
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        MathText(text: line, size: 16)
                    }
                }
                .mathCard()
            }
        }
    }

    private func binding(for descriptor: ParamDescriptor)
        -> Binding<Double> {
        Binding(get: { values[descriptor.key]
                       ?? descriptor.defaultValue },
                set: { values[descriptor.key] = $0 })
    }

    /// 滑杆数值（教材规范）：弧度角用 π 倍数横杠分数，角度带 °，
    /// 其余数值照常；绝不显示 0.79 rad 这类小数弧度
    private static func paramValueText(param: FunctionParam,
                                       value: Double) -> String {
        let angleNames = ["α", "β", "θ", "φ"]
        if param.meaning.contains("弧度")
            || (angleNames.contains(param.name) && param.max <= 6.5
                && !param.meaning.contains("指数")
                && !param.meaning.contains("角频率")) {
            return fmtAngleRad(value)
        }
        if param.meaning.contains("（度）")
            || param.meaning.contains("度数") {
            return "\(fmt(value))°"
        }
        return fmt(value)
    }

    private func binding(index: Int, param: FunctionParam) -> Binding<Double> {
        let key = Self.key(index: index, param: param)
        return Binding(get: { values[key] ?? param.safeDefault },
                       set: { values[key] = $0 })
    }

}

/// core/formulas/pitfalls/examAsks 四段（公式横杠排版，文本先净化）
@ViewBuilder
func detailSections(detail: FunctionDetail?,
                    fallbackCore: [String],
                    fallbackPitfalls: [String],
                    fallbackExamAsks: [String]) -> some View {
    let core = (detail?.core ?? []) + fallbackCore
    let formulas = detail?.formulas ?? []
    let pitfalls = (detail?.pitfalls ?? []) + fallbackPitfalls
    let examAsks = (detail?.examAsks ?? []) + fallbackExamAsks
    if !core.isEmpty {
        BulletSection(title: "核心结论", icon: "lightbulb",
                      items: core.map { MathDataStore.display($0) })
    }
    if !formulas.isEmpty {
        VStack(alignment: .leading, spacing: 10) {
            Label("核心公式", systemImage: "function")
                .font(.headline)
                .foregroundStyle(Theme.violet)
            ForEach(Array(formulas.enumerated()), id: \.offset) { _, formula in
                MathText(text: MathDataStore.display(formula), size: 17)
            }
        }
        .mathCard()
    }
    if !pitfalls.isEmpty {
        BulletSection(title: "易错提醒", icon: "exclamationmark.triangle",
                      items: pitfalls.map { MathDataStore.display($0) })
    }
    if !examAsks.isEmpty {
        BulletSection(title: "高考怎么考", icon: "target",
                      items: examAsks.map { MathDataStore.display($0) })
    }
}

// MARK: - transforms / zeroTopics 详情


/// 变换/零点专题：舞台+进度 Dock 固定，内容区滚动（同详情页标准）。
/// 进度参数同样支持数值输入（0.65 / 2/3 / 65%）与快捷键。
struct ProgressSceneSection<Content: View>: View {
    var topicID: String
    var title: String
    @ViewBuilder var content: () -> Content
    @State private var progress = 0.65
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }

    private var sceneModel: MathModel {
        MathModel(id: topicID, title: title, subtitle: "", category: "函数",
                  kind: .genericCurve, icon: "function", gradientIndex: 0,
                  formula: "", keywords: "", points: [], pitfalls: [],
                  defaults: ModelParams(a: progress),
                  paramSpecs: [ParamSpec(key: "a", label: "演示进度",
                                         range: 0...1, step: 0.01)])
    }

    private var descriptor: ParamDescriptor {
        ParamDescriptor(key: "a", label: "演示进度", range: 0...1,
                        step: 0.01, defaultValue: 0.65, unit: .plain)
    }

    var body: some View {
        GeometryReader { geo in
        VStack(spacing: 0) {
            ScenePanel(
                model: sceneModel,
                params: ModelParams(a: progress, b: 0, c: 0, d: 0),
                fpsCap: min(store.fpsCap, 60),
                highQuality: store.highQuality,
                height: AdaptiveStage.height(
                    container: geo.size, regular: isRegular),
                descriptors: [descriptor],
                paramBinding: { _ in $progress },
                onResetParams: { progress = 0.65 },
                readoutLines: MathSceneBuilder.readouts(
                    model: sceneModel,
                    params: ModelParams(a: progress, b: 0, c: 0, d: 0)),
                showPlot: false,
                compactDock: !isRegular && geo.size.height < 720,
                sideDock: AdaptiveStage.sideDock(
                    container: geo.size, regular: isRegular))
                .padding(.horizontal, isRegular ? 24 : 16)
                .padding(.top, 8)
                .padding(.bottom, 4)
                .readableWidth(1280)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ScenePlotSection(
                        model: sceneModel,
                        params: ModelParams(a: progress, b: 0, c: 0, d: 0))
                    VStack(alignment: .leading, spacing: 8) {
                        Label("实时读数",
                              systemImage: safeSymbolName("gauge.with.dots.needle.50percent", fallback: "speedometer"))
                            .font(.headline)
                            .foregroundStyle(Theme.violet)
                        ForEach(MathSceneBuilder.readouts(
                                    model: sceneModel,
                                    params: ModelParams(
                                        a: progress, b: 0, c: 0, d: 0)),
                                id: \.self) { line in
                            MathText(text: line, size: 16)
                        }
                    }
                    .mathCard()
                    // 线C讲解层挂载：变换/零点专题，读演示进度联动
                    TeachingPanel(topicID: topicID,
                                  params: ModelParams(a: progress),
                                  paramSpecs: [ParamSpec(key: "a", label: "演示进度",
                                                         range: 0...1, step: 0.01)])
                    content()
                }
                .padding(isRegular ? 24 : 16)
                .readableWidth(1100)
            }
        }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }
}

struct TransformTopicDetailView: View {
    var topic: TransformTopic

    var body: some View {
        ProgressSceneSection(topicID: topic.id, title: topic.title) {
            if !topic.subtitle.isEmpty {
                MathText(text: MathDataStore.display(topic.subtitle),
                         size: 17, weight: .medium)
                    .padding(.horizontal, 4)
            }
            DetailSection(title: "变换规律",
                          icon: "arrow.left.arrow.right",
                          text: MathDataStore.display(topic.rule))
            if !topic.steps.isEmpty {
                BulletSection(title: "操作步骤", icon: "list.number",
                              items: topic.steps.map {
                                  MathDataStore.display($0)
                              })
            }
            detailSections(
                detail: topic.detail, fallbackCore: [],
                fallbackPitfalls: topic.pitfall.isEmpty
                    ? [] : [topic.pitfall],
                fallbackExamAsks: topic.examAsk.isEmpty
                    ? [] : [topic.examAsk])
            relatedExamples(moduleRef: topic.id)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(topic.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ZeroTopicDetailView: View {
    var topic: ZeroTopic

    var body: some View {
        ProgressSceneSection(topicID: topic.id, title: topic.title) {
            if !topic.subtitle.isEmpty {
                MathText(text: MathDataStore.display(topic.subtitle),
                         size: 17, weight: .medium)
                    .padding(.horizontal, 4)
            }
            detailSections(
                detail: topic.detail, fallbackCore: topic.core,
                fallbackPitfalls: topic.pitfall.isEmpty
                    ? [] : [topic.pitfall],
                fallbackExamAsks: topic.examAsk.isEmpty
                    ? [] : [topic.examAsk])
            relatedExamples(moduleRef: topic.id)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(topic.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

@ViewBuilder
func relatedExamples(moduleRef: String) -> some View {
    let questions = MathDataStore.questions(forModuleRef: moduleRef)
    if !questions.isEmpty {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "配套例题",
                         subtitle: "点选作答，提交后才显示答案与解析")
            ForEach(questions) { question in
                QuestionCard(question: question)
            }
        }
    }
}
