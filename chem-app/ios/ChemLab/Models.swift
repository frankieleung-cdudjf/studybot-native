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

    enum CodingKeys: String, CodingKey {
        case compounds, experiments, reactions, formulas, elements, knowledge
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

    enum CodingKeys: String, CodingKey {
        case id, name, formula, english, category, molarMass
        case appearance, properties, uses, hazards, examPoints, relatedReactions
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

    enum CodingKeys: String, CodingKey {
        case id, name, category, level, purpose, principle, apparatus
        case steps, phenomena, conclusion, errors, safety, examPoints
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

    enum CodingKeys: String, CodingKey {
        case id, category, type, equation, condition, description, examPoints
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

    var id: Int { z }

    enum CodingKeys: String, CodingKey {
        case z, symbol, name, english, mass, group, period
        case category, electronConfig, properties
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
