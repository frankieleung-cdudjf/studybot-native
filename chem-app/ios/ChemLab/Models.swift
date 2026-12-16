import Foundation

// MARK: - 数据模型（与 chem-app/shared/chem-data.json 的 schema 一一对应）
//
// 解码采用容错策略：单个字段缺失/类型不符时用默认值兜底，
// 避免真数据里个别条目字段不全导致整表解码失败、白屏。

struct ChemData: Decodable {
    var compounds: [Compound] = []
    var experiments: [Experiment] = []
    var reactions: [Reaction] = []
    var formulas: [ChemFormula] = []
    var elements: [ElementItem] = []
    var knowledge: [KnowledgeChapter] = []
    /// 专题节（lane1 并行扩充，可能以 topics / specialTopics / topicSections /
    /// featuredTopics / specials 任一键名出现；缺失时为空，UI 用内置精选兜底）
    var topics: [ChemTopic] = []

    enum CodingKeys: String, CodingKey {
        case compounds, experiments, reactions, formulas, elements, knowledge
        case topics, specialTopics, topicSections, featuredTopics, specials
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        compounds = (try? c.decodeIfPresent([Compound].self, forKey: .compounds)) ?? nil ?? []
        experiments = (try? c.decodeIfPresent([Experiment].self, forKey: .experiments)) ?? nil ?? []
        reactions = (try? c.decodeIfPresent([Reaction].self, forKey: .reactions)) ?? nil ?? []
        formulas = (try? c.decodeIfPresent([ChemFormula].self, forKey: .formulas)) ?? nil ?? []
        elements = (try? c.decodeIfPresent([ElementItem].self, forKey: .elements)) ?? nil ?? []
        knowledge = (try? c.decodeIfPresent([KnowledgeChapter].self, forKey: .knowledge)) ?? nil ?? []
        var mergedTopics: [ChemTopic] = []
        for key in [CodingKeys.topics, .specialTopics, .topicSections, .featuredTopics, .specials] {
            if let list = (try? c.decodeIfPresent([ChemTopic].self, forKey: key)) ?? nil {
                for t in list where !mergedTopics.contains(where: { $0.id == t.id }) {
                    mergedTopics.append(t)
                }
            }
        }
        topics = mergedTopics
    }
}

private extension KeyedDecodingContainer {
    func string(_ key: Key) -> String {
        (try? decodeIfPresent(String.self, forKey: key)) ?? nil ?? ""
    }
    func strings(_ key: Key) -> [String] {
        (try? decodeIfPresent([String].self, forKey: key)) ?? nil ?? []
    }
    func double(_ key: Key) -> Double {
        if let v = (try? decodeIfPresent(Double.self, forKey: key)) ?? nil { return v }
        if let s = (try? decodeIfPresent(String.self, forKey: key)) ?? nil,
           let v = Double(s) { return v }
        return 0
    }
    func int(_ key: Key) -> Int {
        if let v = (try? decodeIfPresent(Int.self, forKey: key)) ?? nil { return v }
        if let v = (try? decodeIfPresent(Double.self, forKey: key)) ?? nil { return Int(v) }
        return 0
    }
    /// 文本字段容错：String 或 [String]（以「；」拼接）都可解
    func flexibleText(_ key: Key) -> String {
        if let v = (try? decodeIfPresent(String.self, forKey: key)) ?? nil,
           !v.trimmingCharacters(in: .whitespaces).isEmpty { return v }
        if let list = (try? decodeIfPresent([String].self, forKey: key)) ?? nil {
            return list.filter { !$0.isEmpty }.joined(separator: "；")
        }
        return ""
    }
    /// 多别名文本：按顺序取第一个非空
    func flexibleText(anyOf keys: [Key]) -> String {
        for k in keys {
            let v = flexibleText(k)
            if !v.isEmpty { return v }
        }
        return ""
    }
    /// 方程式列表容错：[String] 或 [{equation, condition, description/type/phenomenon}]
    func equationItems(anyOf keys: [Key]) -> [EquationItem] {
        for k in keys {
            if let list = (try? decodeIfPresent([EquationItem].self, forKey: k)) ?? nil,
               !list.isEmpty { return list }
            if let single = (try? decodeIfPresent(String.self, forKey: k)) ?? nil,
               !single.trimmingCharacters(in: .whitespaces).isEmpty {
                return [EquationItem(equation: single)]
            }
        }
        return []
    }
}

/// 一条方程式（化学 / 离子 / 电极），条件单独成字段，渲染时置于等号上方。
struct EquationItem: Identifiable, Hashable, Decodable {
    var equation: String
    var condition: String = ""
    var note: String = ""          // 现象 / 说明
    var kind: String = ""          // 化学方程式 / 离子方程式 / 电极反应 …
    var ionic: String = ""         // 对应离子方程式（适用时）
    var heat: String = ""          // 放热 / 吸热（数据标注时）
    var id: String { kind + "|" + equation + "|" + condition }

    init(equation: String, condition: String = "", note: String = "", kind: String = "") {
        self.equation = equation; self.condition = condition
        self.note = note; self.kind = kind
    }

    enum CodingKeys: String, CodingKey {
        case equation, condition, cond, note, kind, type, description, phenomenon, text, formula
        case ionic, heat
    }
    init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(),
           let s = try? single.decode(String.self) {
            equation = s; return
        }
        let c = try decoder.container(keyedBy: CodingKeys.self)
        equation = c.flexibleText(anyOf: [.equation, .text, .formula])
        condition = c.flexibleText(anyOf: [.condition, .cond])
        note = c.flexibleText(anyOf: [.note, .description, .phenomenon])
        kind = c.flexibleText(anyOf: [.kind, .type])
        ionic = c.flexibleText(.ionic)
        heat = c.flexibleText(.heat)
    }
}

/// 结构化物性（chem-data physical 字典：状态/颜色/气味/溶解性/熔沸点/密度）
struct PhysicalInfo: Hashable, Decodable {
    var state: String = ""
    var color: String = ""
    var odor: String = ""
    var solubility: String = ""
    var meltingPoint: String = ""
    var boilingPoint: String = ""
    var density: String = ""
    var notes: String = ""
    var isEmpty: Bool {
        [state, color, odor, solubility, meltingPoint, boilingPoint, density]
            .allSatisfy { $0.isEmpty }
    }
}

// MARK: 化合物

struct Compound: Identifiable, Hashable, Decodable {
    var id: String
    var name: String
    var formula: String
    var english: String
    var category: String
    var molarMass: Double
    var appearance: String
    var properties: String
    var uses: String
    var hazards: String
    var examPoints: [String]
    var relatedReactions: [String]
    // lane1 扩充字段（全部可选，缺失时 UI 用现有字段兜底分区展示）
    var physicalProperties: String = ""
    var chemicalProperties: String = ""
    var preparation: String = ""
    var testMethod: String = ""
    var safety: String = ""
    var commonReactions: [EquationItem] = []
    var ionicReactions: [EquationItem] = []
    /// 俗名/别名（数据可选；缺失时用 SubstanceAliases 内置俗名表兜底）
    var aliases: [String] = []
    // 单质扩充字段（任务E；全部可选，旧数据缺失时为空）
    var subgroup: String = ""              // 单质分组：碱金属/卤素单质/稀有气体…
    var allotropeIds: [String] = []        // 同素异形体互链（化合物 id）
    var storage: String = ""               // 保存方法
    var searchAliases: [String] = []       // 搜索别名（化学式/中文名/俗名）
    var reactionDetails: [EquationItem] = []  // 结构化反应圈（条件/离子式/吸放热）
    var physicalInfo: PhysicalInfo? = nil  // 结构化物性数据

    enum CodingKeys: String, CodingKey {
        case id, name, formula, english, category, molarMass
        case appearance, properties, uses, hazards, examPoints, relatedReactions
        case physicalProperties, physical, physicsProperties
        case chemicalProperties, chemical
        case preparation, prepare, synthesis, labPreparation
        case testMethod, detection, identification, test
        case safety, safetyNotes
        case commonReactions, reactions, reactionEquations, equations
        case ionicReactions, ionicEquations, ionic
        case aliases, commonNames, nicknames, alias
        case subgroup, allotropeIds, storage, searchAliases, reactionDetails
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = c.string(.name)
        formula = c.string(.formula)
        id = c.string(.id).isEmpty ? "\(formula)-\(name)" : c.string(.id)
        english = c.string(.english)
        category = c.string(.category)
        molarMass = c.double(.molarMass)
        appearance = c.string(.appearance)
        properties = c.string(.properties)
        uses = c.string(.uses)
        hazards = c.string(.hazards)
        examPoints = c.strings(.examPoints)
        relatedReactions = c.strings(.relatedReactions)
        physicalProperties = c.flexibleText(anyOf: [.physicalProperties, .physical, .physicsProperties])
        chemicalProperties = c.flexibleText(anyOf: [.chemicalProperties, .chemical])
        preparation = c.flexibleText(anyOf: [.preparation, .prepare, .synthesis, .labPreparation])
        testMethod = c.flexibleText(anyOf: [.testMethod, .detection, .identification, .test])
        safety = c.flexibleText(anyOf: [.safety, .safetyNotes])
        subgroup = c.string(.subgroup)
        allotropeIds = c.strings(.allotropeIds)
        storage = c.string(.storage)
        searchAliases = c.strings(.searchAliases)
        reactionDetails = (try? c.decodeIfPresent([EquationItem].self,
                                                  forKey: .reactionDetails)) ?? nil ?? []
        physicalInfo = (try? c.decodeIfPresent(PhysicalInfo.self, forKey: .physical)) ?? nil
        commonReactions = c.equationItems(anyOf: [.commonReactions, .reactions, .reactionEquations, .equations])
        ionicReactions = c.equationItems(anyOf: [.ionicReactions, .ionicEquations, .ionic])
        aliases = []
        for key in [CodingKeys.aliases, .commonNames, .nicknames, .alias] {
            if let list = (try? c.decodeIfPresent([String].self, forKey: key)) ?? nil,
               !list.isEmpty {
                aliases = list; break
            }
            let single = c.flexibleText(key)
            if !single.isEmpty {
                aliases = single.components(
                    separatedBy: CharacterSet(charactersIn: "、，,；;"))
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                break
            }
        }
    }
}

// MARK: 实验方法

struct Experiment: Identifiable, Hashable, Decodable {
    var id: String
    var name: String
    var category: String
    var level: Int
    var purpose: String
    var principle: String
    var apparatus: [String]
    var steps: [String]
    var phenomena: String
    var conclusion: String
    var errors: String
    var safety: String
    var examPoints: [String]
    // lane1 扩充字段（可选；缺失时 UI 用精选规则 + reactions 匹配兜底）
    var equations: [EquationItem] = []
    var ionicEquations: [EquationItem] = []

    enum CodingKeys: String, CodingKey {
        case id, name, category, level, purpose, principle, apparatus
        case steps, phenomena, conclusion, errors, safety, examPoints
        case equations, reactionEquations, equation, reactions
        case ionicEquations, ionicEquation, ionic
    }

    init(id: String, name: String, category: String, level: Int = 1,
         purpose: String = "", principle: String = "",
         apparatus: [String] = [], steps: [String] = [],
         phenomena: String = "", conclusion: String = "",
         errors: String = "", safety: String = "",
         examPoints: [String] = [],
         equations: [EquationItem] = [], ionicEquations: [EquationItem] = []) {
        self.id = id; self.name = name; self.category = category
        self.level = level; self.purpose = purpose; self.principle = principle
        self.apparatus = apparatus; self.steps = steps
        self.phenomena = phenomena; self.conclusion = conclusion
        self.errors = errors; self.safety = safety
        self.examPoints = examPoints
        self.equations = equations; self.ionicEquations = ionicEquations
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = c.string(.name)
        id = c.string(.id).isEmpty ? name : c.string(.id)
        category = c.string(.category)
        level = c.int(.level)
        purpose = c.string(.purpose)
        principle = c.string(.principle)
        apparatus = c.strings(.apparatus)
        steps = c.strings(.steps)
        phenomena = c.string(.phenomena)
        conclusion = c.string(.conclusion)
        errors = c.string(.errors)
        safety = c.string(.safety)
        examPoints = c.strings(.examPoints)
        equations = c.equationItems(anyOf: [.equations, .reactionEquations, .equation, .reactions])
        ionicEquations = c.equationItems(anyOf: [.ionicEquations, .ionicEquation, .ionic])
    }
}

// MARK: 反应方程式

struct Reaction: Identifiable, Hashable, Decodable {
    var id: String
    var category: String
    var type: String
    var equation: String
    var condition: String
    var description: String
    var examPoints: [String]
    var ionicEquation: String = ""
    var phenomenon: String = ""
    /// 焓变文本（如 "-571.6 kJ·mol⁻¹"）与吸放热标注，数据可选；
    /// 缺失时反应详情页用精选热化学数据/定性判断兜底，不编造数值。
    var deltaH: String = ""
    var heatType: String = ""

    init(id: String, category: String, type: String, equation: String,
         condition: String, description: String, examPoints: [String],
         ionicEquation: String = "", phenomenon: String = "",
         deltaH: String = "", heatType: String = "") {
        self.id = id; self.category = category; self.type = type
        self.equation = equation; self.condition = condition
        self.description = description; self.examPoints = examPoints
        self.ionicEquation = ionicEquation; self.phenomenon = phenomenon
        self.deltaH = deltaH; self.heatType = heatType
    }

    enum CodingKeys: String, CodingKey {
        case id, category, type, equation, condition, description, examPoints
        case ionicEquation, ionic, phenomenon, phenomena
        case deltaH, enthalpyChange, heat, heatType, exothermic
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        equation = c.string(.equation)
        id = c.string(.id).isEmpty ? equation : c.string(.id)
        category = c.string(.category)
        type = c.string(.type)
        condition = c.string(.condition)
        description = c.string(.description)
        examPoints = c.strings(.examPoints)
        ionicEquation = c.flexibleText(anyOf: [.ionicEquation, .ionic])
        phenomenon = c.flexibleText(anyOf: [.phenomenon, .phenomena])
        deltaH = c.flexibleText(anyOf: [.deltaH, .enthalpyChange, .heat])
        heatType = c.flexibleText(anyOf: [.heatType, .exothermic])
    }
}

// MARK: 计算公式

struct ChemFormula: Identifiable, Hashable, Decodable {
    var id: String
    var category: String
    var name: String
    var expression: String
    var variables: [String]
    var note: String
    var example: String

    enum CodingKeys: String, CodingKey {
        case id, category, name, expression, variables, note, example
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = c.string(.name)
        id = c.string(.id).isEmpty ? name : c.string(.id)
        category = c.string(.category)
        expression = c.string(.expression)
        variables = c.strings(.variables)
        note = c.string(.note)
        example = c.string(.example)
    }
}

// MARK: 元素

struct ElementItem: Identifiable, Hashable, Decodable {
    var z: Int
    var symbol: String
    var name: String
    var english: String
    var mass: Double
    var group: Int
    var period: Int
    var category: String
    var electronConfig: String
    var properties: String
    var valenceElectrons: Int = 0
    var valenceDistribution: String = ""
    var commonValence: String = ""
    var massText: String = ""        // 相对原子质量文本（如 [294]）
    var valenceConfig: String = ""   // 价电子排布，如 3d⁶4s²
    var shellConfig: String = ""     // 电子层，如 K2 L8 M14 N2

    var id: Int { z }

    enum CodingKeys: String, CodingKey {
        case z, symbol, name, english, mass, group, period
        case category, electronConfig, properties
        case valenceElectrons, valenceDistribution, electronShells, commonValence, valence
        case massText, valenceConfig, shellConfig
    }

    init(z: Int, symbol: String, name: String, english: String, mass: Double,
         group: Int, period: Int, category: String,
         electronConfig: String, properties: String) {
        self.z = z; self.symbol = symbol; self.name = name; self.english = english
        self.mass = mass; self.group = group; self.period = period
        self.category = category; self.electronConfig = electronConfig
        self.properties = properties
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        z = c.int(.z)
        symbol = c.string(.symbol)
        name = c.string(.name)
        english = c.string(.english)
        mass = c.double(.mass)
        group = c.int(.group)
        period = c.int(.period)
        category = c.string(.category)
        electronConfig = c.string(.electronConfig)
        properties = c.string(.properties)
        valenceElectrons = c.int(.valenceElectrons)
        valenceDistribution = c.flexibleText(anyOf: [.valenceDistribution, .electronShells])
        commonValence = c.flexibleText(anyOf: [.commonValence, .valence])
        massText = c.string(.massText)
        valenceConfig = c.string(.valenceConfig)
        shellConfig = c.string(.shellConfig)
    }
}

// MARK: 知识点（册 → 章 → 考点）

struct KnowledgeChapter: Identifiable, Hashable, Decodable {
    var book: String
    var chapter: String
    var points: [KnowledgePoint]

    var id: String { "\(book)|\(chapter)" }

    enum CodingKeys: String, CodingKey { case book, chapter, points }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        book = c.string(.book)
        chapter = c.string(.chapter)
        points = (try? c.decodeIfPresent([KnowledgePoint].self, forKey: .points)) ?? nil ?? []
    }
}

struct KnowledgePoint: Identifiable, Hashable, Decodable {
    var name: String
    var summary: String
    var keyPoints: [String]

    var id: String { name }

    enum CodingKeys: String, CodingKey { case name, summary, keyPoints }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = c.string(.name)
        summary = c.string(.summary)
        keyPoints = c.strings(.keyPoints)
    }
}

// MARK: 专题（lane1 新数据节通用渲染；字段全部容错）

struct ChemTopic: Identifiable, Hashable, Decodable {
    var id: String
    var title: String
    var subtitle: String = ""
    var icon: String = ""
    var summary: String = ""
    var points: [String] = []
    var sections: [ChemTopicSection] = []
    var equations: [EquationItem] = []

    enum CodingKeys: String, CodingKey {
        case id, title, name, subtitle, icon, summary, description
        case points, keyPoints, sections, chapters, equations, reactions
    }
    init(id: String, title: String, subtitle: String = "", icon: String = "",
         summary: String = "", points: [String] = [],
         sections: [ChemTopicSection] = [], equations: [EquationItem] = []) {
        self.id = id; self.title = title; self.subtitle = subtitle
        self.icon = icon; self.summary = summary; self.points = points
        self.sections = sections; self.equations = equations
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = c.flexibleText(anyOf: [.title, .name])
        let rawID = c.flexibleText(.id)
        id = rawID.isEmpty ? title : rawID
        subtitle = c.flexibleText(.subtitle)
        icon = c.flexibleText(.icon)
        summary = c.flexibleText(anyOf: [.summary, .description])
        points = c.strings(.points).isEmpty ? c.strings(.keyPoints) : c.strings(.points)
        sections = (try? c.decodeIfPresent([ChemTopicSection].self, forKey: .sections)) ?? nil
            ?? (try? c.decodeIfPresent([ChemTopicSection].self, forKey: .chapters)) ?? nil ?? []
        equations = c.equationItems(anyOf: [.equations, .reactions])
    }
}

struct ChemTopicSection: Identifiable, Hashable, Decodable {
    var title: String
    var body: String = ""
    var points: [String] = []
    var equations: [EquationItem] = []
    var id: String { title + "|" + String(body.prefix(24)) }

    enum CodingKeys: String, CodingKey {
        case title, name, body, text, summary, content, points, keyPoints, equations, reactions
    }
    init(title: String, body: String = "", points: [String] = [],
         equations: [EquationItem] = []) {
        self.title = title; self.body = body; self.points = points; self.equations = equations
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = c.flexibleText(anyOf: [.title, .name])
        body = c.flexibleText(anyOf: [.body, .text, .summary, .content])
        points = c.strings(.points).isEmpty ? c.strings(.keyPoints) : c.strings(.points)
        equations = c.equationItems(anyOf: [.equations, .reactions])
    }
}
