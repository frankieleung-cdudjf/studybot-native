import Foundation

// MARK: - math-data.json 数据层（函数实验室 + 必考点模型接入）
// 只声明界面要用的字段：functionLab.families / transforms /
// derivativeTopics / zeroTopics / propertiesTopics、
// mustKnowModels.groups[].topics 与 examples。
// 宽容解码原则（扩充数据合入后不许白屏/崩溃）：
//  - 未知键由合成解码自动忽略；kind 一律 String，未知 kind 不失败；
//  - propertiesTopics 等整组字段可缺失（Optional）；
//  - 数组用 LossyArray：单条损坏只跳过该条，不拖垮整包；
//  - 文件缺失/整包解码失败时 MathDataStore.loaded == nil，
//    界面回退现有硬编码 Catalog / ContentData。

/// 容错数组：逐条解码，失败的条目跳过。
struct LossyArray<Element: Decodable>: Decodable {
    var elements: [Element] = []
    init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        while !container.isAtEnd {
            if let element = try? container.decode(Element.self) {
                elements.append(element)
            } else {
                // 跳过损坏条目（用占位解码推进游标）
                _ = try? container.decode(SkipValue.self)
            }
        }
    }
    private struct SkipValue: Decodable {
        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if container.decodeNil() { return }
            if (try? container.decode(Bool.self)) != nil { return }
            if (try? container.decode(Double.self)) != nil { return }
            if (try? container.decode(String.self)) != nil { return }
            if (try? container.decode([SkipValue].self)) != nil { return }
            _ = try? container.decode([String: SkipValue].self)
        }
    }
}

/// 宽容字符串数组：[String] 原样；单个 String 包成一条；缺失/类型不符为空。
/// 新数据组（如 mustKnowModels）字段写法与旧组略有出入时不拖垮整包。
func decodeFlexStrings<K: CodingKey>(_ c: KeyedDecodingContainer<K>,
                                     _ key: K) -> [String] {
    if let list = (try? c.decodeIfPresent([String].self, forKey: key)) ?? nil {
        return list
    }
    if let single = (try? c.decodeIfPresent(String.self, forKey: key)) ?? nil,
       !single.isEmpty {
        return [single]
    }
    return []
}

/// 宽容字符串：String 原样；[String] 以空格拼接；缺失为空。
func decodeFlexString<K: CodingKey>(_ c: KeyedDecodingContainer<K>,
                                    _ key: K) -> String {
    if let single = (try? c.decodeIfPresent(String.self, forKey: key)) ?? nil {
        return single
    }
    if let list = (try? c.decodeIfPresent([String].self, forKey: key)) ?? nil {
        return list.joined(separator: " ")
    }
    return ""
}

struct FunctionParam: Decodable, Hashable {
    var name: String
    var min: Double
    var max: Double
    var step: Double
    var defaultValue: Double
    var meaning: String

    enum CodingKeys: String, CodingKey {
        case name, min, max, step, meaning
        case defaultValue = "default"
    }

    init(name: String, min: Double, max: Double, step: Double,
         defaultValue: Double, meaning: String) {
        self.name = name; self.min = min; self.max = max
        self.step = step; self.defaultValue = defaultValue
        self.meaning = meaning
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = (try? c.decodeIfPresent(String.self, forKey: .name)) ?? nil ?? "参数"
        min = (try? c.decodeIfPresent(Double.self, forKey: .min)) ?? nil ?? -3
        max = (try? c.decodeIfPresent(Double.self, forKey: .max)) ?? nil ?? 3
        step = (try? c.decodeIfPresent(Double.self, forKey: .step)) ?? nil ?? 0.1
        defaultValue = (try? c.decodeIfPresent(Double.self, forKey: .defaultValue)) ?? nil ?? 0
        meaning = (try? c.decodeIfPresent(String.self, forKey: .meaning)) ?? nil ?? ""
    }

    /// 滑杆安全范围：数据异常（min>=max / 非有限）时回退 -3...3，绝不崩溃
    var safeRange: ClosedRange<Double> {
        guard min.isFinite, max.isFinite, max > min else { return -3...3 }
        return min...max
    }
    var safeStep: Double {
        guard step.isFinite, step > 0 else { return 0.1 }
        return Swift.min(step, safeRange.upperBound - safeRange.lowerBound)
    }
    var safeDefault: Double {
        guard defaultValue.isFinite else { return safeRange.lowerBound }
        return Swift.min(Swift.max(defaultValue, safeRange.lowerBound),
                         safeRange.upperBound)
    }
    var label: String { meaning.isEmpty ? name : "\(name)（\(meaning)）" }
}

struct FunctionModelInfo: Decodable, Hashable {
    var kind: String          // String 而非枚举：未知 kind 不解码失败
    var view: String
    var toggles: [String]
    var params: [FunctionParam]
    var readouts: [String]
    var animationSteps: [String]
    var figureStandard: String   // 配图规范（数据侧字段，解码保留不展示）

    enum CodingKeys: String, CodingKey {
        case kind, view, toggles, params, readouts, animationSteps
        case figureStandard
    }

    init(kind: String, view: String, toggles: [String],
         params: [FunctionParam], readouts: [String],
         animationSteps: [String], figureStandard: String) {
        self.kind = kind; self.view = view; self.toggles = toggles
        self.params = params; self.readouts = readouts
        self.animationSteps = animationSteps
        self.figureStandard = figureStandard
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        kind = (try? c.decodeIfPresent(String.self, forKey: .kind)) ?? nil ?? ""
        view = (try? c.decodeIfPresent(String.self, forKey: .view)) ?? nil ?? ""
        toggles = decodeFlexStrings(c, .toggles)
        params = ((try? c.decodeIfPresent(LossyArray<FunctionParam>.self,
                                          forKey: .params)) ?? nil)?.elements ?? []
        readouts = decodeFlexStrings(c, .readouts)
        animationSteps = decodeFlexStrings(c, .animationSteps)
        figureStandard = decodeFlexString(c, .figureStandard)
    }
}

struct FunctionDetail: Decodable, Hashable {
    var core: [String]
    var formulas: [String]
    var pitfalls: [String]
    var examAsks: [String]

    enum CodingKeys: String, CodingKey { case core, formulas, pitfalls, examAsks }

    init(core: [String], formulas: [String], pitfalls: [String],
         examAsks: [String]) {
        self.core = core; self.formulas = formulas
        self.pitfalls = pitfalls; self.examAsks = examAsks
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        core = decodeFlexStrings(c, .core)
        formulas = decodeFlexStrings(c, .formulas)
        pitfalls = decodeFlexStrings(c, .pitfalls)
        examAsks = decodeFlexStrings(c, .examAsks)
    }
}

/// families / propertiesTopics / derivativeTopics 共用结构
struct FunctionTopic: Decodable, Identifiable, Hashable {
    var id: String
    var title: String
    var subtitle: String
    var keywords: String
    var checkpointRefs: [Int]
    var model: FunctionModelInfo?
    var detail: FunctionDetail?

    enum CodingKeys: String, CodingKey {
        case id, title, subtitle, keywords, checkpointRefs, model, detail
        case recognition, formula, steps, example, pitfall, core, examAsk
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? nil ?? ""
        title = (try? c.decodeIfPresent(String.self, forKey: .title)) ?? nil ?? "未命名专题"
        let recognition = (try? c.decodeIfPresent(String.self,
                                                  forKey: .recognition)) ?? nil ?? ""
        let coreLines = decodeFlexStrings(c, .core)
        subtitle = (try? c.decodeIfPresent(String.self, forKey: .subtitle)) ?? nil
            ?? (recognition.isEmpty ? (coreLines.first ?? "") : recognition)
        keywords = decodeFlexString(c, .keywords)
        checkpointRefs = (try? c.decodeIfPresent([Int].self,
                                                 forKey: .checkpointRefs)) ?? nil
            ?? ((try? c.decodeIfPresent([String].self,
                                        forKey: .checkpointRefs)) ?? nil)?
                .compactMap { Int($0) } ?? []
        let decodedModel = (try? c.decodeIfPresent(FunctionModelInfo.self,
                                                   forKey: .model)) ?? nil
        let steps = decodeFlexStrings(c, .steps)
        if let decodedModel, !decodedModel.params.isEmpty {
            model = decodedModel
        } else {
            // 集成接线：circ/insc/coord/rel 共 29 专题数据无 params，
            // 给缩放滑杆 a（场景以 a 为缩放/进度，读数随之联动），
            // 不再是无滑杆的静态页。
            model = FunctionModelInfo(
                kind: decodedModel?.kind ?? id, view: decodedModel?.view ?? "",
                toggles: decodedModel?.toggles ?? [],
                params: [FunctionParam(name: "a", min: 0.6, max: 1.4,
                                       step: 0.05, defaultValue: 1,
                                       meaning: "几何体缩放")],
                readouts: decodedModel?.readouts ?? [],
                animationSteps: decodedModel?.animationSteps ?? steps,
                figureStandard: decodedModel?.figureStandard ?? "")
        }
        if let decodedDetail = (try? c.decodeIfPresent(FunctionDetail.self,
                                                       forKey: .detail)) ?? nil {
            detail = decodedDetail
        } else {
            let formula = (try? c.decodeIfPresent(String.self,
                                                  forKey: .formula)) ?? nil ?? ""
            let example = (try? c.decodeIfPresent(String.self,
                                                  forKey: .example)) ?? nil ?? ""
            let pitfall = (try? c.decodeIfPresent(String.self,
                                                  forKey: .pitfall)) ?? nil ?? ""
            let examAsk = (try? c.decodeIfPresent(String.self,
                                                  forKey: .examAsk)) ?? nil ?? ""
            var core = coreLines
            if !recognition.isEmpty { core.insert(recognition, at: 0) }
            core += steps
            if !example.isEmpty { core.append("例：" + example) }
            detail = core.isEmpty && formula.isEmpty ? nil : FunctionDetail(
                core: core,
                formulas: formula.isEmpty ? [] : [formula],
                pitfalls: pitfall.isEmpty ? [] : [pitfall],
                examAsks: examAsk.isEmpty ? [] : [examAsk])
        }
    }

    var params: [FunctionParam] { model?.params ?? [] }
    var isValid: Bool { !id.isEmpty }
}

/// transforms 条目（纯文本结构；扩充若带 detail/core 等字段一并兼容显示）
struct TransformTopic: Decodable, Identifiable, Hashable {
    var id: String
    var title: String
    var subtitle: String
    var rule: String
    var steps: [String]
    var pitfall: String
    var examAsk: String
    var detail: FunctionDetail?

    enum CodingKeys: String, CodingKey {
        case id, title, subtitle, rule, steps, pitfall, examAsk, detail
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? nil ?? ""
        title = (try? c.decodeIfPresent(String.self, forKey: .title)) ?? nil ?? "未命名变换"
        subtitle = (try? c.decodeIfPresent(String.self, forKey: .subtitle)) ?? nil ?? ""
        rule = (try? c.decodeIfPresent(String.self, forKey: .rule)) ?? nil ?? ""
        steps = (try? c.decodeIfPresent([String].self, forKey: .steps)) ?? nil ?? []
        pitfall = (try? c.decodeIfPresent(String.self, forKey: .pitfall)) ?? nil ?? ""
        examAsk = (try? c.decodeIfPresent(String.self, forKey: .examAsk)) ?? nil ?? ""
        detail = (try? c.decodeIfPresent(FunctionDetail.self, forKey: .detail)) ?? nil
    }

    var isValid: Bool { !id.isEmpty }
}

/// zeroTopics 条目（纯文本结构；同上兼容 detail）
struct ZeroTopic: Decodable, Identifiable, Hashable {
    var id: String
    var title: String
    var subtitle: String
    var core: [String]
    var pitfall: String
    var examAsk: String
    var detail: FunctionDetail?

    enum CodingKeys: String, CodingKey {
        case id, title, subtitle, core, pitfall, examAsk, detail
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? nil ?? ""
        title = (try? c.decodeIfPresent(String.self, forKey: .title)) ?? nil ?? "未命名专题"
        subtitle = (try? c.decodeIfPresent(String.self, forKey: .subtitle)) ?? nil ?? ""
        core = decodeFlexStrings(c, .core)
        pitfall = (try? c.decodeIfPresent(String.self, forKey: .pitfall)) ?? nil ?? ""
        examAsk = (try? c.decodeIfPresent(String.self, forKey: .examAsk)) ?? nil ?? ""
        detail = (try? c.decodeIfPresent(FunctionDetail.self, forKey: .detail)) ?? nil
    }

    var isValid: Bool { !id.isEmpty }
}

struct FunctionLabData: Decodable {
    var families: [FunctionTopic]
    var transforms: [TransformTopic]
    var derivativeTopics: [FunctionTopic]
    var zeroTopics: [ZeroTopic]
    var propertiesTopics: [FunctionTopic]   // 新增组，缺失时为空数组

    enum CodingKeys: String, CodingKey {
        case families, transforms, derivativeTopics, zeroTopics, propertiesTopics
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        families = (((try? c.decodeIfPresent(LossyArray<FunctionTopic>.self,
                                             forKey: .families)) ?? nil)?.elements ?? [])
            .filter { $0.isValid }
        transforms = (((try? c.decodeIfPresent(LossyArray<TransformTopic>.self,
                                               forKey: .transforms)) ?? nil)?.elements ?? [])
            .filter { $0.isValid }
        derivativeTopics = (((try? c.decodeIfPresent(LossyArray<FunctionTopic>.self,
                                                     forKey: .derivativeTopics)) ?? nil)?
            .elements ?? []).filter { $0.isValid }
        zeroTopics = (((try? c.decodeIfPresent(LossyArray<ZeroTopic>.self,
                                               forKey: .zeroTopics)) ?? nil)?.elements ?? [])
            .filter { $0.isValid }
        propertiesTopics = (((try? c.decodeIfPresent(LossyArray<FunctionTopic>.self,
                                                     forKey: .propertiesTopics)) ?? nil)?
            .elements ?? []).filter { $0.isValid }
    }

    var allTopics: [FunctionTopic] { families + propertiesTopics + derivativeTopics }
    var totalCount: Int {
        families.count + propertiesTopics.count + derivativeTopics.count
            + transforms.count + zeroTopics.count
    }
}

// MARK: - 必考点模型（mustKnowModels：8 组约 52 个 topic）
// topic 结构与 FunctionTopic 同构（id/title/subtitle/keywords/
// checkpointRefs/model/detail），直接复用其解码与详情页；
// 整组缺失时 groups 为空数组，界面不显示入口、绝不崩溃。

struct MustKnowGroup: Decodable, Identifiable, Hashable {
    var id: String
    var title: String
    var subtitle: String
    var topics: [FunctionTopic]

    enum CodingKeys: String, CodingKey { case id, title, subtitle, topics }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = (try? c.decodeIfPresent(String.self, forKey: .title)) ?? nil ?? ""
        subtitle = (try? c.decodeIfPresent(String.self,
                                           forKey: .subtitle)) ?? nil ?? ""
        let rawID = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? nil ?? ""
        id = rawID.isEmpty ? title : rawID
        var seenTopicIDs = Set<String>()
        topics = (((try? c.decodeIfPresent(LossyArray<FunctionTopic>.self,
                                           forKey: .topics)) ?? nil)?.elements
                  ?? []).filter {
                      $0.isValid && seenTopicIDs.insert($0.id).inserted
                  }
        if title.isEmpty { title = "必考点" }
        if id.isEmpty { id = title }
    }
}

struct MustKnowData: Decodable {
    var groups: [MustKnowGroup]

    enum CodingKeys: String, CodingKey { case groups }

    init(from decoder: Decoder) throws {
        // 标准形态 { groups: [...] }；容错裸数组 [...]；其余为空
        if let c = try? decoder.container(keyedBy: CodingKeys.self),
           let decoded = (try? c.decodeIfPresent(
               LossyArray<MustKnowGroup>.self, forKey: .groups)) ?? nil {
            groups = Self.sanitized(decoded.elements)
            return
        }
        groups = Self.sanitized(
            (try? LossyArray<MustKnowGroup>(from: decoder))?.elements ?? [])
    }

    /// 去空组 + 组 id 去重（防 ForEach identity 冲突）
    private static func sanitized(
        _ raw: [MustKnowGroup]) -> [MustKnowGroup] {
        var seen = Set<String>()
        return raw.filter {
            !$0.topics.isEmpty && seen.insert($0.id).inserted
        }
    }
}

/// 搜索命中：带所属分组名，列表行标签用
struct MustKnowHit: Identifiable {
    var groupTitle: String
    var topic: FunctionTopic
    var id: String { topic.id }
}

struct MathExample: Decodable, Identifiable, Hashable {
    var id: String
    var type: String
    var moduleRef: String
    var stem: String
    var options: [String]
    var answerIndex: Int
    var explanation: String
    var checkpointTags: [String] = []
    var figureSvg: String = ""
    var sourceKind: String = ""
    var answerIndices: [Int] = []

    enum CodingKeys: String, CodingKey {
        case id, type, moduleRef, stem, options, answerIndex, explanation
        case checkpointTags, figureSvg, source, answerIndices
    }
    struct Source: Decodable {
        var kind: String = ""
        var year: Int?
        var province: String = ""
    }
    var sourceLabel: String = ""


    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? nil ?? ""
        type = (try? c.decodeIfPresent(String.self, forKey: .type)) ?? nil ?? "choice"
        moduleRef = (try? c.decodeIfPresent(String.self, forKey: .moduleRef)) ?? nil ?? ""
        stem = (try? c.decodeIfPresent(String.self, forKey: .stem)) ?? nil ?? ""
        options = (try? c.decodeIfPresent([String].self, forKey: .options)) ?? nil ?? []
        answerIndex = (try? c.decodeIfPresent(Int.self, forKey: .answerIndex)) ?? nil ?? -1
        explanation = (try? c.decodeIfPresent(String.self, forKey: .explanation)) ?? nil ?? ""
        checkpointTags = decodeFlexStrings(c, .checkpointTags)
        figureSvg = (try? c.decodeIfPresent(String.self, forKey: .figureSvg)) ?? nil ?? ""
        sourceKind = ((try? c.decodeIfPresent(Source.self, forKey: .source)) ?? nil)?.kind ?? ""
        if let src = (try? c.decodeIfPresent(Source.self, forKey: .source)) ?? nil {
            let parts = [src.kind,
                         src.year.map { String($0) } ?? "",
                         src.province].filter { !$0.isEmpty }
            sourceLabel = parts.joined(separator: " · ")
        }
        answerIndices = (try? c.decodeIfPresent([Int].self, forKey: .answerIndices)) ?? nil ?? []
        if answerIndices.isEmpty && answerIndex >= 0 {
            answerIndices = [answerIndex]
        }
    }

    /// 可安全点选判分的题：题干非空、选项>=2、答案下标在范围内
    var isUsableChoice: Bool {
        !id.isEmpty && !stem.isEmpty && options.count >= 2
            && !answerIndices.isEmpty
            && answerIndices.allSatisfy { $0 >= 0 && $0 < options.count }
    }
}

/// 集成接线：圆锥 13 / 立体 51 / 三角数列向量概率 15 共 79 专题
/// 与函数、必考点同用 FunctionTopic 宽容解码（29 个无 params 者
/// 在解码时补缩放滑杆），场景注册表按 id 专属渲染。
struct TopicGroupData: Decodable {
    var title: String
    var subtitle: String
    var topics: [FunctionTopic]
}

private struct MathDataRoot: Decodable {
    var functionLab: FunctionLabData?
    var mustKnowModels: MustKnowData?
    var examples: [MathExample]
    var topicGroups: [TopicGroupData]

    enum CodingKeys: String, CodingKey {
        case functionLab, mustKnowModels, examples
        case conicSections, solidGeometry, trigSeqVectorProb
    }
    enum ConicKeys: String, CodingKey { case doubleCone, curves, topics }
    enum SolidKeys: String, CodingKey {
        case solids, tetrahedronTypes, circumscribed, inscribed
        case coordinateMethods, relations
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        functionLab = (try? c.decodeIfPresent(FunctionLabData.self,
                                              forKey: .functionLab)) ?? nil
        mustKnowModels = (try? c.decodeIfPresent(MustKnowData.self,
                                                 forKey: .mustKnowModels)) ?? nil
        examples = ((try? c.decodeIfPresent(LossyArray<MathExample>.self,
                                            forKey: .examples)) ?? nil)?.elements ?? []
        var groups: [TopicGroupData] = []
        func topics<K: CodingKey>(_ box: KeyedDecodingContainer<K>,
                                  _ key: K) -> [FunctionTopic] {
            (((try? box.decodeIfPresent(LossyArray<FunctionTopic>.self,
                                        forKey: key)) ?? nil)?.elements ?? [])
                .filter { $0.isValid }
        }
        if let conic = try? c.nestedContainer(keyedBy: ConicKeys.self,
                                              forKey: .conicSections) {
            var list: [FunctionTopic] = []
            if let dc = (try? conic.decodeIfPresent(FunctionTopic.self,
                                                    forKey: .doubleCone)) ?? nil,
               dc.isValid { list.append(dc) }
            list += topics(conic, .curves) + topics(conic, .topics)
            groups.append(TopicGroupData(
                title: "圆锥曲线", subtitle: "双圆锥截面 · 曲线 · 焦点弦与定点定值",
                topics: list))
        }
        if let solid = try? c.nestedContainer(keyedBy: SolidKeys.self,
                                              forKey: .solidGeometry) {
            groups.append(TopicGroupData(
                title: "立体几何", subtitle: "几何体 · 三棱锥分型 · 外接球内切球",
                topics: topics(solid, .solids) + topics(solid, .tetrahedronTypes)))
            groups.append(TopicGroupData(
                title: "外接球与内切球", subtitle: "补形 · 球心定位 · 等体积法",
                topics: topics(solid, .circumscribed) + topics(solid, .inscribed)))
            groups.append(TopicGroupData(
                title: "空间向量与位置关系",
                subtitle: "建系 · 法向量列方程 · 线面位置关系",
                topics: topics(solid, .coordinateMethods) + topics(solid, .relations)))
        }
        let trig = topics(c, .trigSeqVectorProb)
        if !trig.isEmpty {
            groups.append(TopicGroupData(
                title: "三角 · 数列 · 向量 · 概率",
                subtitle: "单位圆 · 数列求和 · 分布与统计",
                topics: trig))
        }
        topicGroups = groups.filter { !$0.topics.isEmpty }
    }
}

// MARK: - 加载入口（失败回退硬编码，绝不崩溃）

enum MathDataStore {
    private struct Loaded {
        var lab: FunctionLabData?
        var mustKnowGroups: [MustKnowGroup]
        var examples: [MathExample]
        var topicGroups: [TopicGroupData]
    }

    private static let loaded: Loaded? = load()

    private static func load() -> Loaded? {
        let url = Bundle.main.url(forResource: "math-data", withExtension: "json")
            ?? Bundle.main.url(forResource: "math-data", withExtension: "json",
                               subdirectory: "Resources")
        guard let url, let data = try? Data(contentsOf: url),
              let root = try? JSONDecoder().decode(MathDataRoot.self, from: data)
        else { return nil }
        return Loaded(lab: root.functionLab,
                      mustKnowGroups: root.mustKnowModels?.groups ?? [],
                      examples: root.examples,
                      topicGroups: root.topicGroups)
    }

    /// 数据包是否成功接入（false 时界面走硬编码回退）
    static var isLoaded: Bool { loaded?.lab != nil }
    static var lab: FunctionLabData? { loaded?.lab }
    static var families: [FunctionTopic] { lab?.families ?? [] }
    static var propertiesTopics: [FunctionTopic] { lab?.propertiesTopics ?? [] }
    static var derivativeTopics: [FunctionTopic] { lab?.derivativeTopics ?? [] }
    static var transforms: [TransformTopic] { lab?.transforms ?? [] }
    static var zeroTopics: [ZeroTopic] { lab?.zeroTopics ?? [] }

    /// 必考点模型分组（数据未合入时为空数组，入口自动隐藏）
    static var mustKnowGroups: [MustKnowGroup] { loaded?.mustKnowGroups ?? [] }
    static var mustKnowTopics: [FunctionTopic] {
        mustKnowGroups.flatMap { $0.topics }
    }
    static var mustKnowCount: Int { mustKnowTopics.count }
    /// 圆锥/立体/三角数列向量概率 79 专题分组（集成接线）
    static var topicGroups: [TopicGroupData] { loaded?.topicGroups ?? [] }
    static var extraTopics: [FunctionTopic] {
        topicGroups.flatMap { $0.topics }
    }
    static var extraTopicCount: Int { extraTopics.count }
    static var examples: [MathExample] {
        (loaded?.examples ?? []).filter { $0.isUsableChoice }
    }

    static func topic(id: String) -> FunctionTopic? {
        lab?.allTopics.first { $0.id == id }
            ?? mustKnowTopics.first { $0.id == id }
            ?? extraTopics.first { $0.id == id }
    }

    static func searchTopics(_ query: String) -> [FunctionTopic] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return [] }
        return ((lab?.allTopics ?? []) + extraTopics).filter {
            MathSearch.matches($0.title + " " + $0.subtitle + " "
                               + $0.keywords, query: q)
        }
    }

    /// 必考点模型搜索：标题 / 副标题 / 关键词 / 分组名均可命中
    static func searchMustKnow(_ query: String) -> [MustKnowHit] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return [] }
        return mustKnowGroups.flatMap { group in
            group.topics
                .filter {
                    MathSearch.matches($0.title + " " + $0.subtitle + " "
                                       + $0.keywords + " " + group.title,
                                       query: q)
                }
                .map { MustKnowHit(groupTitle: group.title, topic: $0) }
        }
    }

    /// 例题转题库题型；数据为空时回退硬编码精选题
    static var questions: [QuizQuestion] {
        let converted = examples.map { example in
            QuizQuestion(
                id: example.id,
                category: example.checkpointTags.first ?? category(forModuleRef: example.moduleRef),
                stem: display(example.stem),
                options: example.options.map { display($0) },
                answerIndex: example.answerIndex,
                explanation: display(example.explanation),
                moduleTitle: topic(id: example.moduleRef)?.title
                    ?? MathContentStore.subPoint(id: example.moduleRef)?.moduleName ?? "",
                figureSvg: example.figureSvg,
                sourceKind: example.sourceKind,
                sourceLabel: example.sourceLabel,
                answerIndices: example.answerIndices,
                searchText: example.stem + " "
                    + example.checkpointTags.joined(separator: " ") + " "
                    + (MathContentStore.subPoint(id: example.moduleRef)
                        .map { $0.moduleName + " " + $0.keywords } ?? ""))
        }
        return converted.isEmpty ? ContentData.questions : converted
    }

    /// 考点详情练习题按 id 取题（缓存，避免逐卡重转全题库）
    static let questionsById: [String: QuizQuestion] =
        Dictionary(questions.map { ($0.id, $0) },
                   uniquingKeysWith: { first, _ in first })

    static func questions(forModuleRef ref: String) -> [QuizQuestion] {
        let refs = exampleModuleRef
        return questions.filter { refs[$0.id] == ref }
    }

    private static var exampleModuleRef: [String: String] {
        Dictionary(examples.map { ($0.id, $0.moduleRef) },
                   uniquingKeysWith: { first, _ in first })
    }

    static func category(forModuleRef ref: String) -> String {
        if ref.hasPrefix("fn-") { return "函数" }
        if ref.hasPrefix("dv-") { return "导数" }
        if ref.hasPrefix("tf-") { return "函数变换" }
        if ref.hasPrefix("zero-") { return "零点与方程" }
        if ref.hasPrefix("prop") { return "函数性质" }
        if ref.hasPrefix("conic-") { return "圆锥曲线" }
        if ref.hasPrefix("tet-") || ref.hasPrefix("solid-")
            || ref.hasPrefix("circ-") || ref.hasPrefix("insc-")
            || ref.hasPrefix("coord-") { return "立体几何" }
        if ref.hasPrefix("trig-") { return "三角" }
        if ref.hasPrefix("vec-") { return "向量" }
        if ref.hasPrefix("seq-") { return "数列" }
        if ref.hasPrefix("prob-") { return "概率" }
        if ref.hasPrefix("calc-") { return "基础运算" }
        if ref.hasPrefix("ineq-") { return "不等式" }
        if ref.hasPrefix("set-") || ref.hasPrefix("logic-") {
            return "集合与逻辑"
        }
        if ref.hasPrefix("complex-") || ref.hasPrefix("cplx-") {
            return "复数"
        }
        if ref.hasPrefix("line-") || ref.hasPrefix("circle-")
            || ref.hasPrefix("analytic-") || ref.hasPrefix("plane-") {
            return "平面解析几何"
        }
        if ref.hasPrefix("count-") { return "计数原理" }
        if ref.hasPrefix("stat-") { return "统计" }
        if ref.hasPrefix("mk-") { return "必考点" }
        if ref.hasPrefix("cp-") || ref.hasPrefix("checkpoint-") { return "考点例题" }
        return "综合"
    }

    // MARK: 公式文本安全显示
    /// 数据文本交给 MathText 做教材规范排版（横杠分数、根号全覆盖、
    /// 上下标、向量箭头、希腊字母）；集成线B×E：E 的 sanitize
    /// 全量净化 LaTeX 残留，B 的全角不等号与导数撇号规范叠加，
    /// 保证 $ 乱码永不外露、根号横线覆盖被开方数。
    static func display(_ raw: String) -> String {
        sanitize(Array(raw))
            .replacingOccurrences(of: "＜", with: "<")
            .replacingOccurrences(of: "＞", with: ">")
            .replacingOccurrences(of: "f'", with: "f′")
            .replacingOccurrences(of: "y'", with: "y′")
    }

    private static let commandMap: [String: String] = [
        "ne": "≠", "neq": "≠", "le": "≤", "leq": "≤", "ge": "≥", "geq": "≥",
        "pi": "π", "alpha": "α", "beta": "β", "omega": "ω", "varphi": "φ",
        "phi": "φ", "theta": "θ", "Delta": "Δ", "delta": "δ",
        "sin": "sin", "cos": "cos", "tan": "tan", "log": "log", "ln": "ln",
        "cdot": "·", "times": "·", "pm": "±", "mp": "∓",
        "infty": "∞", "Rightarrow": "⇒", "rightarrow": "→", "to": "→",
        "sum": "Σ", "in": "∈", "notin": "∉", "cup": "∪", "cap": "∩",
        "subset": "⊂", "subseteq": "⊆", "perp": "⊥", "parallel": "∥",
        "angle": "∠", "triangle": "△", "approx": "≈", "equiv": "≡",
        "left": "", "right": "", "displaystyle": "", "quad": " ",
        "qquad": "  ", "limits": "", "iff": "⇔", "forall": "∀",
        "exists": "∃", "min": "min", "max": "max",
        "emptyset": "∅", "varnothing": "∅", "mid": "|",
        "overline": "", "bar": "", "vec": "", "hat": "", "widehat": "",
        "sqrt": "√", "log2": "log₂",
    ]

    private static func sanitize(_ chars: [Character]) -> String {
        var out = ""
        var i = 0
        while i < chars.count {
            let ch = chars[i]
            if ch == "$" { i += 1; continue }  // $ 残留永不外露
            if ch == "\\" {
                // \frac{..}{..} 保留给 MathText（组内继续净化）
                if match(chars, i, "\\frac{") || match(chars, i, "\\dfrac{") {
                    out += "\\frac{"
                    i += match(chars, i, "\\dfrac{") ? 7 : 6
                    let (num, afterNum) = readGroup(chars, i)
                    out += sanitize(num) + "}{"
                    i = afterNum
                    if i < chars.count, chars[i] == "{" {
                        let (den, afterDen) = readGroup(chars, i + 1)
                        out += sanitize(den)
                        i = afterDen
                    }
                    out += "}"
                    continue
                }
                if match(chars, i, "\\sqrt{") {
                    let (inner, after) = readGroup(chars, i + 6)
                    out += "\\sqrt{" + sanitize(inner) + "}"
                    i = after
                    continue
                }
                // 向量箭头/上横线保留给 MathText 渲染（线B记号）
                var preserved = false
                for cmd in ["overrightarrow", "vec", "overline"]
                where match(chars, i, "\\" + cmd + "{") {
                    let (inner, after) = readGroup(
                        chars, i + cmd.count + 2)
                    out += "\\" + cmd + "{" + sanitize(inner) + "}"
                    i = after
                    preserved = true
                    break
                }
                if preserved { continue }
                if match(chars, i, "\\text{") {
                    let (inner, after) = readGroup(chars, i + 6)
                    out += sanitize(inner)
                    i = after
                    continue
                }
                if match(chars, i, "\\begin{") || match(chars, i, "\\end{") {
                    let start = match(chars, i, "\\begin{") ? i + 7 : i + 5
                    let (_, after) = readGroup(chars, start)
                    i = after
                    continue
                }
                // 普通命令 \word
                var j = i + 1
                var word = ""
                while j < chars.count, chars[j].isLetter {
                    word.append(chars[j]); j += 1
                }
                if word.isEmpty {
                    // "\ "、"\\" 等：转空格
                    out += " "
                    i = min(j + 1, chars.count)
                } else {
                    out += commandMap[word] ?? word
                    i = j
                }
                continue
            }
            if ch == "^" || ch == "_" {
                // x^{..} / x_{..}：去掉花括号保留内容；单字上标原样保留
                if i + 1 < chars.count, chars[i + 1] == "{" {
                    let (inner, after) = readGroup(chars, i + 2)
                    out.append(ch)
                    out += sanitize(inner)
                    i = after
                    continue
                }
                out.append(ch); i += 1; continue
            }
            if ch == "{" {
                // 集合记号 {1，2}、{x | p(x)} 须上屏：转全宽花括号；
                // 空组/单符号组是公式残余分组，剥离不显示。
                let (inner, after) = readGroup(chars, i + 1)
                let innerText = String(inner)
                if innerText.isEmpty || innerText.count == 1
                    && "+-−".contains(innerText) {
                    i = after; continue
                }
                out += "｛" + sanitize(inner) + "｝"
                i = after; continue
            }
            if ch == "}" {
                i += 1; continue   // 残余右花括号不显示
            }
            out.append(ch); i += 1
        }
        return out
    }

    private static func match(_ chars: [Character], _ i: Int, _ pat: String) -> Bool {
        let p = Array(pat)
        guard i + p.count <= chars.count else { return false }
        for k in 0..<p.count where chars[i + k] != p[k] { return false }
        return true
    }

    /// 从 start（"{" 之后）读到配对 "}"，返回组内字符与 "}" 之后下标
    private static func readGroup(_ chars: [Character],
                                  _ start: Int) -> ([Character], Int) {
        var depth = 1
        var i = start
        var inner: [Character] = []
        while i < chars.count {
            let ch = chars[i]
            if ch == "{" { depth += 1 }
            if ch == "}" {
                depth -= 1
                if depth == 0 { return (inner, i + 1) }
            }
            inner.append(ch)
            i += 1
        }
        return (inner, i)
    }
}
