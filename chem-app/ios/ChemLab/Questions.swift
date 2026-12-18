import SwiftUI
import WebKit

// MARK: - 例题系统（物质真相关例题 substance-examples.json + 内置精选兜底）
//
// 物质详情页例题只按 substanceIds 精确指派（真相关：题干核心考查该物质），
// 不再用类别标签/通用精选冒充定向题。每题带来源标记：题库题带题号
// （sourceRef），原创题 source 标注“原创题”；题图题带 figureSVG 图随题走。
// 数据由 chem-app/tools/build_substance_examples.py 生成；
// 文件缺失或解出 0 题时，使用下方内置精选例题兜底，界面如实标注来源。

struct ChemQuestion: Identifiable, Hashable {
    var id: String
    var kind: String                 // 选择题 / 解答题
    var stem: String
    var options: [String] = []
    var answer: String = ""
    var answerIndex: Int? = nil      // 选择题正确选项下标（0 起），未知为 nil
    var analysis: String = ""
    var steps: [String] = []         // 解答题分步解答
    var substances: [String] = []    // 关联物质（中文名 / 化学式 / 俗名）
    var reactions: [String] = []     // 关联反应（方程式文本或反应 id）
    var checkpoints: [String] = []   // 关联考点名
    var tags: [String] = []
    var difficulty: Int = 0          // 1…5，0 为未标注
    var source: String = ""
    var substanceId: String = ""     // 主指派物质 id（真相关）
    var substanceIds: [String] = []  // 全部真相关物质 id
    var sourceType: String = ""      // 题库 / 原创
    var sourceRef: String = ""       // 题库题号（原创为空）
    var pitfalls: String = ""        // 易错点（提交后揭晓）
    var figureSVG: String = ""       // 题图 SVG（图随题走，无图为空）

    var isChoice: Bool { !options.isEmpty }

    init(id: String, kind: String, stem: String, options: [String] = [],
         answer: String = "", answerIndex: Int? = nil, analysis: String = "",
         steps: [String] = [], substances: [String] = [], reactions: [String] = [],
         checkpoints: [String] = [], tags: [String] = [],
         difficulty: Int = 0, source: String = "") {
        self.id = id; self.kind = kind; self.stem = stem; self.options = options
        self.answer = answer; self.answerIndex = answerIndex
        self.analysis = analysis; self.steps = steps
        self.substances = substances; self.reactions = reactions
        self.checkpoints = checkpoints; self.tags = tags
        self.difficulty = difficulty; self.source = source
    }

    /// 题图是否随题入包（无图不伪造，缺图题在生成阶段已跳过）
    var hasFigure: Bool { figureSVG.contains("<svg") }
}

private extension KeyedDecodingContainer {
    func qText(_ key: Key) -> String {
        if let v = (try? decodeIfPresent(String.self, forKey: key)) ?? nil { return v }
        if let v = (try? decodeIfPresent(Double.self, forKey: key)) ?? nil {
            return v == v.rounded() ? String(Int(v)) : String(v)
        }
        if let list = (try? decodeIfPresent([String].self, forKey: key)) ?? nil {
            return list.filter { !$0.isEmpty }.joined(separator: "；")
        }
        return ""
    }
    func qText(anyOf keys: [Key]) -> String {
        for k in keys {
            let v = qText(k).trimmingCharacters(in: .whitespacesAndNewlines)
            if !v.isEmpty { return v }
        }
        return ""
    }
    func qList(_ key: Key) -> [String] {
        if let list = (try? decodeIfPresent([String].self, forKey: key)) ?? nil {
            return list.map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
        }
        let single = qText(key)
        if single.isEmpty { return [] }
        return single.components(separatedBy: CharacterSet(charactersIn: "、，,；;|"))
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }
    func qList(anyOf keys: [Key]) -> [String] {
        for k in keys {
            let v = qList(k)
            if !v.isEmpty { return v }
        }
        return []
    }
    func qInt(anyOf keys: [Key]) -> Int {
        for k in keys {
            if let v = (try? decodeIfPresent(Int.self, forKey: k)) ?? nil { return v }
            if let v = (try? decodeIfPresent(Double.self, forKey: k)) ?? nil { return Int(v) }
            let s = qText(k)
            if let v = Int(s) { return v }
            // "★★★" / "3星" 一类写法
            let stars = s.filter { $0 == "★" }.count
            if stars > 0 { return stars }
        }
        return -1   // 缺失哨兵：避免 answerIndex 缺失误判为 A

    }
}

private struct QuestionOptionItem: Decodable {
    var label: String = ""
    var text: String = ""
    enum CodingKeys: String, CodingKey { case label, key, text, content, value }
    init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(),
           let s = try? single.decode(String.self) {
            text = s; return
        }
        let c = try decoder.container(keyedBy: CodingKeys.self)
        label = c.qText(anyOf: [.label, .key])
        text = c.qText(anyOf: [.text, .content, .value])
    }
}

extension ChemQuestion: Decodable {
    enum CodingKeys: String, CodingKey {
        case id, kind, type, questionType, stem, question, title, content
        case options, choices, answer, correctAnswer, correct, answerIndex
        case analysis, explanation, parse, steps, solution, solutions
        case substances, compounds, relatedSubstances, substance
        case reactions, equations, relatedReactions, reaction
        case checkpoints, knowledgePoints, points, checkpoint
        case tags, keywords, difficulty, level, source, origin
        case substanceId, substanceIds, sourceType, sourceRef, pitfalls, figureSVG
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        stem = c.qText(anyOf: [.stem, .question, .title, .content])
        let rawID = c.qText(.id)
        id = rawID.isEmpty ? "q-" + String(abs(stem.hashValue)) : rawID

        // 选项：[String] / [{label,text}] / {A:…,B:…}
        var opts: [String] = []
        for key in [CodingKeys.options, .choices] where opts.isEmpty {
            if let list = (try? c.decodeIfPresent([String].self, forKey: key)) ?? nil {
                opts = list
            } else if let items = (try? c.decodeIfPresent([QuestionOptionItem].self, forKey: key)) ?? nil {
                opts = items.sorted { $0.label < $1.label }.map(\.text)
            } else if let dict = (try? c.decodeIfPresent([String: String].self, forKey: key)) ?? nil {
                opts = dict.sorted { $0.key < $1.key }.map(\.value)
            }
        }
        options = opts.map(Self.stripOptionLabel).filter { !$0.isEmpty }

        answer = c.qText(anyOf: [.answer, .correctAnswer, .correct])
        let explicitIndex = c.qInt(anyOf: [.answerIndex])
        answerIndex = Self.deriveAnswerIndex(answer: answer, options: options,
                                             explicit: explicitIndex)
        analysis = c.qText(anyOf: [.analysis, .explanation, .parse])
        steps = c.qList(anyOf: [.steps, .solution, .solutions])
        if steps.isEmpty, analysis.contains("\n") {
            steps = analysis.components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
        }
        substances = c.qList(anyOf: [.substances, .compounds, .relatedSubstances, .substance])
        reactions = c.qList(anyOf: [.reactions, .equations, .relatedReactions, .reaction])
        checkpoints = c.qList(anyOf: [.checkpoints, .knowledgePoints, .points, .checkpoint])
        tags = c.qList(anyOf: [.tags, .keywords])
        difficulty = min(max(c.qInt(anyOf: [.difficulty, .level]), 0), 5)
        source = c.qText(anyOf: [.source, .origin])
        substanceId = c.qText(.substanceId)
        substanceIds = c.qList(.substanceIds)
        if substanceIds.isEmpty, !substanceId.isEmpty { substanceIds = [substanceId] }
        sourceType = c.qText(.sourceType)
        sourceRef = c.qText(.sourceRef)
        pitfalls = c.qText(.pitfalls)
        figureSVG = c.qText(.figureSVG)

        let rawKind = c.qText(anyOf: [.kind, .type, .questionType])
        if !options.isEmpty || rawKind.contains("选择") {
            kind = "选择题"
        } else {
            kind = "解答题"
        }
    }

    /// 去掉选项自带的 "A." / "A、" 前缀，界面统一加字母徽标
    static func stripOptionLabel(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespaces)
        if s.count >= 2, let first = s.first, ("A"..."H").contains(first) {
            let second = s[s.index(after: s.startIndex)]
            if ".、．:：)）".contains(second) {
                s = String(s.dropFirst(2)).trimmingCharacters(in: .whitespaces)
            }
        }
        return s
    }

    static func deriveAnswerIndex(answer: String, options: [String],
                                  explicit: Int) -> Int? {
        guard !options.isEmpty else { return nil }
        if explicit >= 0, explicit < options.count { return explicit }
        let a = answer.trimmingCharacters(in: .whitespaces)
        if let first = a.first, ("A"..."H").contains(first) {
            let idx = Int(first.unicodeScalars.first!.value) - 65
            let rest = String(a.dropFirst()).trimmingCharacters(in: .whitespaces)
            if idx < options.count,
               rest.isEmpty || ".、．:：)）".contains(rest.first ?? " ") {
                return idx
            }
        }
        if let idx = options.firstIndex(where: {
            $0 == a || stripOptionLabel(a) == $0
        }) { return idx }
        return nil
    }
}

private struct ChemQuestionsFile: Decodable {
    var questions: [ChemQuestion] = []
    enum CodingKeys: String, CodingKey {
        case questions, items, data, chemQuestions, list
    }
    init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(),
           let list = try? single.decode([ChemQuestion].self) {
            questions = list; return
        }
        let c = try decoder.container(keyedBy: CodingKeys.self)
        for key in [CodingKeys.questions, .items, .data, .chemQuestions, .list] {
            if let list = (try? c.decodeIfPresent([ChemQuestion].self, forKey: key)) ?? nil,
               !list.isEmpty {
                questions = list; return
            }
        }
    }
}

// MARK: - 题库加载与匹配

final class QuestionStore {
    static let shared = QuestionStore()

    let questions: [ChemQuestion]
    /// true 表示题库文件缺失/为空，正在用内置精选例题兜底
    let isBuiltin: Bool
    private let blobs: [String]
    private var checkpointCountCache: [String: Int] = [:]

    private init() {
        // 物质真相关例题（题库精选 + 原创题）；文件缺失/解码失败才用内置精选兜底。
        var loaded: [ChemQuestion] = []
        if let url = Bundle.main.url(forResource: "substance-examples",
                                     withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let file = try? JSONDecoder().decode(ChemQuestionsFile.self, from: data) {
            loaded = file.questions.filter { !$0.stem.isEmpty }
        }
        if loaded.isEmpty {
            questions = BuiltinQuestions.all
            isBuiltin = true
        } else {
            questions = loaded
            isBuiltin = false
        }
        var blobList: [String] = []
        blobList.reserveCapacity(questions.count)
        for q in questions {
            var fields: [String] = [q.stem, q.answer, q.analysis, q.kind]
            fields.append(contentsOf: q.options)
            fields.append(contentsOf: q.steps)
            fields.append(contentsOf: q.substances)
            fields.append(contentsOf: q.reactions)
            fields.append(contentsOf: q.checkpoints)
            fields.append(contentsOf: q.tags)
            fields.append(contentsOf: [q.source, q.sourceType, q.pitfalls])
            blobList.append(fields.joined(separator: " ").lowercased())
        }
        blobs = blobList
    }

    var choiceCount: Int { questions.filter { $0.kind == "选择题" }.count }
    var solutionCount: Int { questions.filter { $0.kind == "解答题" }.count }

    var bankCount: Int { questions.filter { $0.sourceType == "题库" }.count }
    var originalCount: Int { questions.filter { $0.sourceType == "原创" }.count }

    var sourceNote: String {
        if isBuiltin {
            return "内置精选例题 \(questions.count) 道（选择 \(choiceCount) · 解答 \(solutionCount)）"
        }
        return "物质真相关例题 \(questions.count) 道（题库精选 \(bankCount) · 原创题 \(originalCount)）"
    }

    private func ranked(_ score: (ChemQuestion, String) -> Int,
                        limit: Int) -> [ChemQuestion] {
        var scored: [(Int, Int, ChemQuestion)] = []
        for (i, q) in questions.enumerated() {
            let s = score(q, blobs[i])
            if s > 0 { scored.append((s, i, q)) }
        }
        scored.sort { $0.0 != $1.0 ? $0.0 > $1.0 : $0.1 < $1.1 }
        // 有强匹配时丢弃仅靠类别标签蹭到的弱匹配，避免张冠李戴
        if let best = scored.first?.0, best >= 30 {
            scored = scored.filter { $0.0 >= 20 }
        }
        return Array(scored.prefix(limit).map(\.2))
    }

    /// 按物质匹配（真相关硬规则）：只返回 substanceIds 精确指派给该物质的题，
    /// 不用类别标签、题干提及或通用精选冒充。aliases 参数保留兼容旧调用。
    func forSubstance(_ compound: Compound, aliases: [String] = [],
                      limit: Int = 6) -> [ChemQuestion] {
        Array(questions.filter { $0.substanceIds.contains(compound.id) }
            .prefix(limit))
    }

    /// 按反应匹配：关联反应字段 > 方程式物种 > 反应类型/类别标签
    func forReaction(_ reaction: Reaction, limit: Int = 6) -> [ChemQuestion] {
        let equation = EquationResolver.normalized(reaction.equation)
        let species = EquationResolver.species(in: reaction.equation)
        return ranked({ q, blob in
            var s = 0
            let refs = q.reactions.map { EquationResolver.normalized($0) }
            if refs.contains(equation) || refs.contains(reaction.id.lowercased()) {
                s += 100
            }
            let subs = Set(q.substances.map { EquationResolver.normalized($0) })
            s += species.intersection(subs).count * 40
            if species.contains(where: { $0.count >= 2 && blob.contains($0) }) { s += 20 }
            if !reaction.type.isEmpty,
               q.tags.contains(where: { $0.contains(reaction.type) }) { s += 5 }
            if !reaction.category.isEmpty,
               q.tags.contains(where: { $0.contains(reaction.category) }) { s += 5 }
            return s
        }, limit: limit)
    }

    /// 考点关键词词表：从考点名/章名中抽取可匹配的化学关键词
    static let checkpointKeywords: [String] = [
        "物质的量", "摩尔质量", "气体摩尔体积", "物质的量浓度", "阿伏伽德罗",
        "氧化还原", "还原剂", "氧化剂", "电子转移", "离子反应", "离子方程式",
        "电解质", "非电解质", "胶体", "丁达尔", "焰色", "萃取", "蒸馏", "过滤",
        "钠", "碳酸钠", "碳酸氢钠", "过氧化钠", "氯气", "次氯酸", "漂白",
        "铁", "氯化铁", "氢氧化铁", "铝", "氧化铝", "氢氧化铝", "两性",
        "硫", "二氧化硫", "硫酸", "氮", "氨", "铵盐", "硝酸", "硅", "二氧化硅",
        "周期律", "周期表", "原子结构", "电子排布", "电负性", "电离能",
        "化学键", "离子键", "共价键", "金属键", "氢键", "范德华力", "极性",
        "杂化", "价层电子对", "分子结构", "晶体", "晶胞", "配位", "配合物",
        "焓变", "盖斯定律", "热化学", "熵", "吉布斯", "自发",
        "反应速率", "活化能", "催化剂", "化学平衡", "勒夏特列", "平衡常数",
        "转化率", "电离平衡", "弱电解质", "水的电离", "ph", "酸碱中和滴定",
        "滴定", "指示剂", "盐类水解", "水解", "沉淀溶解平衡", "ksp", "溶度积",
        "原电池", "电解池", "电解", "燃料电池", "金属腐蚀", "牺牲阳极",
        "有机", "官能团", "同分异构", "烷烃", "烯烃", "炔烃", "苯", "芳香",
        "卤代烃", "乙醇", "醇", "酚", "醛", "羧酸", "乙酸", "酯", "酯化",
        "糖类", "葡萄糖", "淀粉", "纤维素", "油脂", "蛋白质", "氨基酸",
        "高分子", "加聚", "缩聚", "取代", "加成", "消去", "银镜",
        "守恒", "差量", "极值", "关系式", "图像", "流程", "制备", "检验",
        "鉴别", "除杂", "分离", "提纯", "配制", "误差分析",
    ]

    private func checkpointScore(name: String, chapter: String,
                                 q: ChemQuestion, blob: String) -> Int {
        var s = 0
        if q.checkpoints.contains(name) { s += 100 }
        let haystack = (name + " " + chapter).lowercased()
        for kw in Self.checkpointKeywords where haystack.contains(kw) {
            if q.checkpoints.contains(where: { $0.lowercased().contains(kw) })
                || q.tags.contains(where: { $0.lowercased().contains(kw) }) {
                s += 30
            } else if blob.contains(kw) {
                s += 10
            }
        }
        return s
    }

    /// 按考点匹配（372 考点入口共用）；无直接匹配时返回空，界面再给通用推荐
    func forCheckpoint(name: String, chapter: String = "",
                       limit: Int = 8) -> [ChemQuestion] {
        ranked({ q, blob in
            checkpointScore(name: name, chapter: chapter, q: q, blob: blob)
        }, limit: limit)
    }

    func checkpointCount(name: String, chapter: String = "") -> Int {
        let key = chapter + "|" + name
        if let cached = checkpointCountCache[key] { return cached }
        var count = 0
        for (i, q) in questions.enumerated()
        where checkpointScore(name: name, chapter: chapter, q: q, blob: blobs[i]) > 0 {
            count += 1
        }
        checkpointCountCache[key] = count
        return count
    }

    /// 通用精选推荐（考点暂无直接匹配时的兜底，界面如实标注）
    func general(limit: Int = 4) -> [ChemQuestion] {
        Array(questions.prefix(limit))
    }

    func search(_ query: String, kind: String = "全部") -> [ChemQuestion] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        return questions.enumerated().compactMap { i, item in
            guard kind == "全部" || item.kind == kind else { return nil }
            guard q.isEmpty || blobs[i].contains(q)
                || DataStore.matches(query, in: [item.stem] + item.tags) else { return nil }
            return item
        }
    }
}

// MARK: - 内置精选例题（题库文件缺失时兜底，均为原创题）

enum BuiltinQuestions {
    private static func choice(_ id: String, _ stem: String, _ options: [String],
                               _ answerIndex: Int, _ analysis: String,
                               substances: [String] = [], tags: [String] = [],
                               checkpoints: [String] = [], difficulty: Int = 2) -> ChemQuestion {
        ChemQuestion(id: id, kind: "选择题", stem: stem, options: options,
                     answer: ["A", "B", "C", "D"][answerIndex],
                     answerIndex: answerIndex, analysis: analysis,
                     substances: substances, checkpoints: checkpoints,
                     tags: tags, difficulty: difficulty, source: "内置精选")
    }
    private static func solve(_ id: String, _ stem: String, _ steps: [String],
                              _ answer: String, substances: [String] = [],
                              tags: [String] = [], checkpoints: [String] = [],
                              difficulty: Int = 3) -> ChemQuestion {
        ChemQuestion(id: id, kind: "解答题", stem: stem, answer: answer,
                     analysis: steps.joined(separator: "\n"), steps: steps,
                     substances: substances, checkpoints: checkpoints,
                     tags: tags, difficulty: difficulty, source: "内置精选")
    }

    static let all: [ChemQuestion] = [
        choice("builtin-c01",
               "下列物质中，俗名是「纯碱」、其水溶液呈碱性的是",
               ["NaHCO₃", "Na₂CO₃", "NaOH", "Ca(OH)₂"], 1,
               "Na₂CO₃ 俗名纯碱（苏打），是盐，CO₃²⁻ 水解使溶液呈碱性；NaHCO₃ 俗名小苏打，NaOH 俗名烧碱，Ca(OH)₂ 俗名熟石灰。",
               substances: ["碳酸钠", "Na2CO3", "纯碱"], tags: ["钠", "碳酸钠", "俗名", "无机盐"],
               checkpoints: ["碳酸钠与碳酸氢钠"]),
        choice("builtin-c02",
               "加热 NaHCO₃ 固体，充分反应后剩余的固体是",
               ["Na₂O", "NaOH", "Na₂CO₃", "NaHCO₃"], 2,
               "2NaHCO₃ △= Na₂CO₃ + CO₂↑ + H₂O，剩余固体为 Na₂CO₃；这是除去 Na₂CO₃ 固体中 NaHCO₃ 杂质的方法。",
               substances: ["碳酸氢钠", "NaHCO3", "小苏打"], tags: ["钠", "碳酸氢钠", "热稳定性"],
               checkpoints: ["碳酸钠与碳酸氢钠"]),
        choice("builtin-c03",
               "向某溶液中滴加 KSCN 溶液，溶液变为血红色，说明溶液中含有",
               ["Fe²⁺", "Fe³⁺", "Cu²⁺", "Na⁺"], 1,
               "Fe³⁺ 与 SCN⁻ 结合生成血红色的 Fe(SCN)₃，这是检验 Fe³⁺ 的特征反应；Fe²⁺ 需先氧化为 Fe³⁺ 才显色。",
               substances: ["氯化铁", "FeCl3", "硫氰化钾"], tags: ["铁", "检验", "氯化铁"],
               checkpoints: ["铁盐与亚铁盐的检验"]),
        choice("builtin-c04",
               "氯气能使湿润的有色布条褪色，起漂白作用的物质是",
               ["Cl₂", "HCl", "HClO", "Cl⁻"], 2,
               "Cl₂ 与水反应 Cl₂ + H₂O ⇌ HCl + HClO，次氯酸 HClO 具有强氧化性，能漂白有色物质；干燥氯气无漂白性。",
               substances: ["氯气", "Cl2", "次氯酸"], tags: ["氯气", "漂白", "次氯酸"],
               checkpoints: ["氯气的性质"]),
        choice("builtin-c05",
               "SO₂ 使品红溶液褪色后加热，溶液又恢复红色。这一现象说明 SO₂ 的漂白",
               ["是强氧化漂白，不可逆", "生成不稳定无色物质，可逆",
                "是吸附作用", "与氯气漂白原理相同"], 1,
               "SO₂ 与有色物质结合生成不稳定的无色物质，加热分解恢复原色，属可逆漂白；氯气（HClO）为氧化漂白，不可逆。",
               substances: ["二氧化硫", "SO2"], tags: ["二氧化硫", "漂白", "硫"],
               checkpoints: ["二氧化硫的性质"]),
        choice("builtin-c06",
               "干燥氨气应选用的干燥剂是",
               ["浓硫酸", "无水氯化钙", "碱石灰", "五氧化二磷"], 2,
               "NH₃ 是碱性气体，不能用酸性干燥剂（浓硫酸、P₂O₅）；CaCl₂ 会与 NH₃ 结合生成 CaCl₂·8NH₃；应选碱石灰。",
               substances: ["氨气", "NH3"], tags: ["氨", "干燥", "氮"],
               checkpoints: ["氨的性质与制备"]),
        choice("builtin-c07",
               "铜与浓硫酸加热反应，下列说法正确的是",
               ["生成 H₂，体现硫酸的酸性", "生成 SO₂，浓硫酸只体现强氧化性",
                "生成 SO₂，浓硫酸既体现强氧化性又体现酸性", "铜与稀硫酸也能发生同样反应"], 2,
               "Cu + 2H₂SO₄(浓) △= CuSO₄ + SO₂↑ + 2H₂O：一个 H₂SO₄ 被还原为 SO₂（强氧化性），另一个生成 CuSO₄（酸性）；铜不与稀硫酸反应。",
               substances: ["硫酸", "H2SO4", "铜"], tags: ["硫酸", "强氧化性", "硫"],
               checkpoints: ["浓硫酸的性质"]),
        choice("builtin-c08",
               "下列关于铝及其化合物的说法正确的是",
               ["Al 与 NaOH 溶液反应生成 H₂", "Al₂O₃ 只与酸反应不与碱反应",
                "Al(OH)₃ 是强碱", "铝在空气中因被腐蚀而不能使用"], 0,
               "2Al + 2NaOH + 2H₂O = 2NaAlO₂ + 3H₂↑；Al₂O₃、Al(OH)₃ 都是两性化合物；铝表面致密氧化膜起保护作用。",
               substances: ["铝", "Al", "氧化铝", "氢氧化铝"], tags: ["铝", "两性", "氧化铝"],
               checkpoints: ["铝及其化合物的两性"]),
        choice("builtin-c09",
               "合成氨反应 N₂ + 3H₂ ⇌ 2NH₃（放热），下列措施能使平衡正向移动的是",
               ["升高温度", "减小压强", "增大压强", "加入催化剂"], 2,
               "正反应气体分子数减小（4→2），增大压强平衡正向移动；放热反应升温平衡逆向移动；催化剂不改变平衡位置。",
               substances: ["氨气", "NH3", "氮气"], tags: ["化学平衡", "勒夏特列", "氨"],
               checkpoints: ["化学平衡的移动"]),
        choice("builtin-c10",
               "锌—铜原电池（稀硫酸为电解质溶液）工作时，下列说法正确的是",
               ["铜是负极，被氧化", "电子由铜经导线流向锌",
                "锌是负极，发生氧化反应", "溶液中 H⁺ 向锌极移动"], 2,
               "活泼金属锌作负极：Zn − 2e⁻ = Zn²⁺（氧化）；电子经导线由锌流向铜，H⁺ 在铜极得电子生成 H₂，阳离子向正极移动。",
               substances: ["锌", "铜", "硫酸"], tags: ["原电池", "电化学"],
               checkpoints: ["原电池的工作原理"]),
        choice("builtin-c11",
               "常温下 0.01 mol·L⁻¹ 盐酸的 pH 为",
               ["1", "2", "12", "0.01"], 1,
               "盐酸完全电离，c(H⁺) = 0.01 mol·L⁻¹ = 10⁻² mol·L⁻¹，pH = −lg c(H⁺) = 2。",
               substances: ["盐酸", "HCl"], tags: ["ph", "酸碱", "浓度"],
               checkpoints: ["溶液的酸碱性与pH"]),
        choice("builtin-c12",
               "向 AgCl 饱和溶液中加入少量 NaCl 固体，下列说法正确的是",
               ["AgCl 溶解度增大", "AgCl 溶解度减小",
                "Ksp(AgCl) 增大", "Ksp(AgCl) 减小"], 1,
               "加入 Cl⁻ 使沉淀溶解平衡 AgCl(s) ⇌ Ag⁺ + Cl⁻ 逆向移动，溶解度减小（同离子效应）；Ksp 只与温度有关，不变。",
               substances: ["氯化银", "AgCl", "氯化钠"], tags: ["沉淀溶解平衡", "ksp", "溶度积"],
               checkpoints: ["沉淀溶解平衡"]),
        choice("builtin-c13",
               "乙醇在铜作催化剂、加热条件下被氧气氧化，生成的有机物是",
               ["乙酸", "乙醛", "乙烯", "乙酸乙酯"], 1,
               "2CH₃CH₂OH + O₂（Cu，△）= 2CH₃CHO + 2H₂O，乙醇催化氧化生成乙醛；继续氧化可得乙酸。",
               substances: ["乙醇", "C2H6O", "乙醛"], tags: ["乙醇", "醇", "有机", "氧化"],
               checkpoints: ["乙醇的性质"]),
        choice("builtin-c14",
               "下列关于苯的说法正确的是",
               ["能使溴水因化学反应褪色", "能使酸性 KMnO₄ 溶液褪色",
                "与液溴在 FeBr₃ 催化下发生取代反应", "分子中含有碳碳双键"], 2,
               "苯环为大 π 键，无碳碳双键，不能使溴水、酸性 KMnO₄ 褪色（溴水褪色是萃取）；与液溴在 FeBr₃ 催化下取代生成溴苯。",
               substances: ["苯", "C6H6"], tags: ["苯", "芳香", "有机", "取代"],
               checkpoints: ["苯的结构与性质"]),
        choice("builtin-c15",
               "检验葡萄糖溶液可用",
               ["碘水", "新制氢氧化铜悬浊液加热", "石蕊试液", "氯化钡溶液"], 1,
               "葡萄糖含醛基，与新制 Cu(OH)₂ 悬浊液加热生成砖红色 Cu₂O 沉淀；碘水检验淀粉。",
               substances: ["葡萄糖", "C6H12O6"], tags: ["糖类", "葡萄糖", "检验", "醛"],
               checkpoints: ["糖类的性质"]),
        choice("builtin-c16",
               "Na、Mg、Al 三种元素，下列递变规律正确的是",
               ["原子半径依次增大", "金属性依次增强",
                "最高价氧化物对应水化物的碱性依次减弱", "单质与水反应越来越剧烈"], 2,
               "同周期从左到右原子半径减小、金属性减弱：NaOH 强碱、Mg(OH)₂ 中强碱、Al(OH)₃ 两性，碱性依次减弱。",
               substances: ["钠", "镁", "铝"], tags: ["周期律", "周期表", "金属性"],
               checkpoints: ["元素周期律"]),
        choice("builtin-c17",
               "下列各组离子在溶液中能大量共存的是",
               ["H⁺、CO₃²⁻、Na⁺", "Fe³⁺、I⁻、K⁺",
                "Na⁺、K⁺、NO₃⁻、SO₄²⁻", "Ba²⁺、SO₄²⁻、Cl⁻"], 2,
               "H⁺ 与 CO₃²⁻ 生成 CO₂；Fe³⁺ 氧化 I⁻；Ba²⁺ 与 SO₄²⁻ 生成 BaSO₄ 沉淀；C 组离子互不反应，能大量共存。",
               substances: [], tags: ["离子反应", "离子共存"],
               checkpoints: ["离子反应与离子共存"]),
        choice("builtin-c18",
               "5.85 g NaCl 的物质的量及所含 Na⁺ 数目（Nᴀ 为阿伏伽德罗常数的值）为",
               ["0.1 mol，0.1Nᴀ", "1 mol，Nᴀ", "0.1 mol，0.2Nᴀ", "0.01 mol，0.01Nᴀ"], 0,
               "n(NaCl) = 5.85 g ÷ 58.5 g·mol⁻¹ = 0.1 mol，1 mol NaCl 含 1 mol Na⁺，故 Na⁺ 数目为 0.1Nᴀ。",
               substances: ["氯化钠", "NaCl"], tags: ["物质的量", "摩尔质量", "阿伏伽德罗"],
               checkpoints: ["物质的量与摩尔质量"]),
        choice("builtin-c19",
               "实验室制乙酸乙酯时，饱和 Na₂CO₃ 溶液的作用不包括",
               ["吸收乙醇", "中和乙酸", "降低乙酸乙酯的溶解度", "作催化剂"], 3,
               "饱和 Na₂CO₃ 吸收挥发的乙醇、中和乙酸、降低乙酸乙酯溶解度便于分层；催化剂是浓硫酸。",
               substances: ["乙酸乙酯", "乙酸", "乙醇", "碳酸钠"], tags: ["酯化", "酯", "有机", "制备"],
               checkpoints: ["乙酸乙酯的制备"]),
        choice("builtin-c20",
               "电解饱和食盐水时，阳极产生的气体是",
               ["H₂", "O₂", "Cl₂", "HCl"], 2,
               "阳极 Cl⁻ 放电：2Cl⁻ − 2e⁻ = Cl₂↑；阴极 H⁺ 放电生成 H₂，溶液中生成 NaOH（氯碱工业）。",
               substances: ["氯化钠", "氯气", "氢氧化钠"], tags: ["电解", "电解池", "氯气"],
               checkpoints: ["电解原理"]),

        solve("builtin-s01",
              "7.8 g Na₂O₂ 与足量 CO₂ 充分反应。写出化学方程式，并计算生成 O₂ 在标准状况下的体积。",
              ["方程式：2Na₂O₂ + 2CO₂ = 2Na₂CO₃ + O₂。",
               "n(Na₂O₂) = 7.8 g ÷ 78 g·mol⁻¹ = 0.1 mol。",
               "由系数比 2 : 1 得 n(O₂) = 0.05 mol。",
               "标准状况下 V(O₂) = 0.05 mol × 22.4 L·mol⁻¹ = 1.12 L。"],
              "生成 O₂ 0.05 mol，标准状况下体积 1.12 L。",
              substances: ["过氧化钠", "Na2O2", "二氧化碳"], tags: ["钠", "过氧化钠", "物质的量", "气体摩尔体积"],
              checkpoints: ["过氧化钠的性质"]),
        solve("builtin-s02",
              "5.6 g 铁粉与足量稀硫酸充分反应。写出化学方程式与离子方程式，计算生成 H₂ 在标准状况下的体积。",
              ["化学方程式：Fe + H₂SO₄ = FeSO₄ + H₂↑；离子方程式：Fe + 2H⁺ = Fe²⁺ + H₂↑。",
               "n(Fe) = 5.6 g ÷ 56 g·mol⁻¹ = 0.1 mol。",
               "由系数比 1 : 1 得 n(H₂) = 0.1 mol。",
               "V(H₂) = 0.1 mol × 22.4 L·mol⁻¹ = 2.24 L。"],
              "生成 H₂ 0.1 mol，标准状况下体积 2.24 L。",
              substances: ["铁", "Fe", "硫酸"], tags: ["铁", "离子方程式", "物质的量"],
              checkpoints: ["铁的性质"]),
        solve("builtin-s03",
              "用 0.1000 mol·L⁻¹ NaOH 标准溶液滴定 25.00 mL 盐酸，终点时消耗 NaOH 溶液 20.00 mL。计算盐酸的物质的量浓度。",
              ["反应：HCl + NaOH = NaCl + H₂O，系数比 1 : 1。",
               "n(NaOH) = 0.1000 mol·L⁻¹ × 0.02000 L = 0.002000 mol。",
               "n(HCl) = n(NaOH) = 0.002000 mol。",
               "c(HCl) = 0.002000 mol ÷ 0.02500 L = 0.08000 mol·L⁻¹。"],
              "盐酸浓度为 0.08000 mol·L⁻¹。",
              substances: ["盐酸", "氢氧化钠"], tags: ["滴定", "酸碱中和滴定", "浓度"],
              checkpoints: ["酸碱中和滴定"]),
        solve("builtin-s04",
              "在恒容密闭容器中充入 1 mol N₂ 和 3 mol H₂ 发生合成氨反应，达到平衡时生成 0.4 mol NH₃。计算 N₂ 的转化率。",
              ["方程式：N₂ + 3H₂ ⇌ 2NH₃。",
               "生成 0.4 mol NH₃，消耗 N₂ 为 0.2 mol（系数比 1 : 2）。",
               "转化率 = 消耗量 ÷ 起始量 = 0.2 mol ÷ 1 mol = 20%。"],
              "N₂ 的转化率为 20%（H₂ 转化率同为 20%）。",
              substances: ["氨气", "氮气", "氢气"], tags: ["化学平衡", "转化率", "氨"],
              checkpoints: ["化学平衡的计算"]),
        solve("builtin-s05",
              "铝热反应可用于焊接钢轨。写出 Al 与 Fe₂O₃ 反应的化学方程式，并指出氧化剂与还原剂。",
              ["方程式：2Al + Fe₂O₃（高温）= Al₂O₃ + 2Fe。",
               "Al 化合价 0 → +3，被氧化，Al 是还原剂。",
               "Fe 化合价 +3 → 0，被还原，Fe₂O₃ 是氧化剂。"],
              "氧化剂 Fe₂O₃，还原剂 Al；系数比 Al : Fe₂O₃ : Al₂O₃ : Fe = 2 : 1 : 1 : 2。",
              substances: ["铝", "氧化铁", "铁"], tags: ["铝", "氧化还原", "铁"],
              checkpoints: ["铝热反应"]),
        solve("builtin-s06",
              "将 SO₂ 通入溴水中，溴水褪色。写出反应的化学方程式，并判断 SO₂ 在反应中表现的性质。",
              ["方程式：SO₂ + Br₂ + 2H₂O = H₂SO₄ + 2HBr。",
               "S 化合价 +4 → +6，被氧化，SO₂ 作还原剂，表现还原性。",
               "这与 SO₂ 使品红褪色的可逆漂白原理不同。"],
              "SO₂ 表现还原性（被 Br₂ 氧化为硫酸）。",
              substances: ["二氧化硫", "SO2", "溴"], tags: ["二氧化硫", "氧化还原", "硫"],
              checkpoints: ["二氧化硫的性质"]),
        solve("builtin-s07",
              "实验室用乙醇、乙酸和浓硫酸制乙酸乙酯：写出化学方程式，说明浓硫酸的作用，并说明提纯产物的分离方法。",
              ["方程式：CH₃COOH + CH₃CH₂OH（浓硫酸，△）⇌ CH₃COOCH₂CH₃ + H₂O。",
               "浓硫酸作催化剂和吸水剂，使平衡正向移动、提高产率。",
               "产物与饱和 Na₂CO₃ 溶液分层，用分液漏斗分液，取上层乙酸乙酯。"],
              "浓硫酸催化并吸水；产物用饱和碳酸钠洗涤后分液提纯。",
              substances: ["乙酸乙酯", "乙酸", "乙醇"], tags: ["酯化", "有机", "制备", "分离"],
              checkpoints: ["乙酸乙酯的制备"]),
        solve("builtin-s08",
              "锌—铜原电池（Zn 浸入 ZnSO₄ 溶液、Cu 浸入 CuSO₄ 溶液，盐桥连接）工作时，写出两极的电极反应式并说明电子流向。",
              ["负极（Zn，氧化）：Zn − 2e⁻ = Zn²⁺。",
               "正极（Cu，还原）：Cu²⁺ + 2e⁻ = Cu。",
               "电子经导线由负极 Zn 流向正极 Cu；盐桥中阳离子移向正极区、阴离子移向负极区，保持电荷平衡。"],
              "总反应 Zn + Cu²⁺ = Zn²⁺ + Cu，电子由 Zn 流向 Cu。",
              substances: ["锌", "铜", "硫酸铜"], tags: ["原电池", "电化学"],
              checkpoints: ["原电池的工作原理"]),
        solve("builtin-s09",
              "NaCl 晶体中 Na⁺ 位于晶胞的顶点和面心，Cl⁻ 位于体心和棱心。用均摊法计算一个晶胞中 Na⁺ 与 Cl⁻ 的数目，并写出化学式。",
              ["Na⁺：顶点 8 × \\frac{1}{8} + 面心 6 × \\frac{1}{2} = 1 + 3 = 4 个。",
               "Cl⁻：体心 1 + 棱心 12 × \\frac{1}{4} = 1 + 3 = 4 个。",
               "Na⁺ : Cl⁻ = 1 : 1，化学式为 NaCl；Na⁺ 与 Cl⁻ 配位数均为 6。"],
              "晶胞含 4 个 Na⁺、4 个 Cl⁻，化学式 NaCl。",
              substances: ["氯化钠", "NaCl"], tags: ["晶体", "晶胞", "氯化钠"],
              checkpoints: ["晶胞的计算"]),
        solve("builtin-s10",
              "配制 100 mL 0.10 mol·L⁻¹ NaCl 溶液：计算需称取 NaCl 的质量，列出主要仪器，并说明定容时俯视刻度线对浓度的影响。",
              ["n(NaCl) = 0.10 mol·L⁻¹ × 0.100 L = 0.010 mol，m = 0.010 × 58.5 = 0.585 g。",
               "主要仪器：天平、烧杯、玻璃棒、100 mL 容量瓶、胶头滴管。",
               "俯视刻度线使实际加水量偏少，溶液体积偏小，浓度偏高。"],
              "称取 0.585 g NaCl；俯视定容使浓度偏高。",
              substances: ["氯化钠", "NaCl"], tags: ["配制", "浓度", "误差分析"],
              checkpoints: ["一定物质的量浓度溶液的配制"]),
        solve("builtin-s11",
              "实验室用 MnO₂ 与浓盐酸加热制氯气：写出化学方程式，并依次说明除杂、干燥、收集与尾气处理的方法。",
              ["方程式：MnO₂ + 4HCl(浓) △= MnCl₂ + Cl₂↑ + 2H₂O。",
               "除杂：气体先通过饱和食盐水除去 HCl。",
               "干燥：再通过浓硫酸除去水蒸气。",
               "收集：Cl₂ 密度比空气大，用向上排空气法收集。",
               "尾气：用 NaOH 溶液吸收多余 Cl₂。"],
              "饱和食盐水除 HCl → 浓硫酸干燥 → 向上排空气法收集 → NaOH 吸收尾气。",
              substances: ["氯气", "二氧化锰", "盐酸"], tags: ["氯气", "制备", "检验"],
              checkpoints: ["氯气的实验室制法"]),
        solve("builtin-s12",
              "Na₂CO₃ 固体中混有少量 NaHCO₃，如何除去？Na₂CO₃ 溶液中混有 NaHCO₃ 又如何除去？写出有关方程式。",
              ["固体混合物加热：2NaHCO₃ △= Na₂CO₃ + CO₂↑ + H₂O，NaHCO₃ 分解转化为 Na₂CO₃。",
               "溶液中加入适量 NaOH：NaHCO₃ + NaOH = Na₂CO₃ + H₂O。",
               "注意：向 Na₂CO₃ 溶液通 CO₂ 会生成 NaHCO₃，方向恰好相反，不能用于除杂。"],
              "固体加热、溶液加适量 NaOH，均可将 NaHCO₃ 转化为 Na₂CO₃。",
              substances: ["碳酸钠", "碳酸氢钠"], tags: ["碳酸钠", "碳酸氢钠", "除杂", "钠"],
              checkpoints: ["碳酸钠与碳酸氢钠"]),
        solve("builtin-s13",
              "已知：① C(s) + O₂(g) = CO₂(g)，ΔH = −393.5 kJ·mol⁻¹；② CO(g) + 1/2O₂(g) = CO₂(g)，ΔH = −283.0 kJ·mol⁻¹。用盖斯定律计算 C(s) + 1/2O₂(g) = CO(g) 的 ΔH。",
              ["目标反应 = ① − ②：消去 CO₂ 与 1/2O₂。",
               "ΔH = (−393.5) − (−283.0) = −110.5 kJ·mol⁻¹。",
               "ΔH < 0，该反应为放热反应。"],
              "ΔH = −110.5 kJ·mol⁻¹，放热反应。",
              substances: ["碳", "一氧化碳", "二氧化碳"], tags: ["盖斯定律", "焓变", "热化学"],
              checkpoints: ["盖斯定律"]),
        solve("builtin-s14",
              "25 ℃ 时 Ksp(AgCl) = 1.8×10⁻¹⁰。计算 AgCl 在纯水中的溶解度（以 mol·L⁻¹ 计），并说明加入 NaCl 对其溶解度的影响。",
              ["设溶解度为 s mol·L⁻¹，则 c(Ag⁺) = c(Cl⁻) = s。",
               "Ksp = s² = 1.8×10⁻¹⁰，s = √(1.8×10⁻¹⁰) ≈ 1.3×10⁻⁵ mol·L⁻¹。",
               "加入 NaCl 使 c(Cl⁻) 增大，平衡逆向移动，AgCl 溶解度减小（同离子效应），Ksp 不变。"],
              "溶解度约 1.3×10⁻⁵ mol·L⁻¹；加 NaCl 使溶解度减小。",
              substances: ["氯化银", "AgCl"], tags: ["沉淀溶解平衡", "ksp", "溶度积"],
              checkpoints: ["沉淀溶解平衡"]),
    ]
}

// MARK: - 例题卡片（选择题点选后提交判分 / 解答题展开分步解答）

struct QuestionCardView: View {
    var question: ChemQuestion
    @State private var selected: Int? = nil
    @State private var revealed = false

    init(question: ChemQuestion, presetSelected: Int? = nil,
         presetRevealed: Bool = false) {
        self.question = question
        _selected = State(initialValue: presetSelected)
        _revealed = State(initialValue: presetRevealed)
    }

    @ViewBuilder
    private var questionHeaderRow: some View {
        TagChip(text: question.kind,
                tint: question.isChoice ? Theme.teal
                    : Color(red: 0.55, green: 0.30, blue: 0.95))
        if question.difficulty > 0 {
            LevelStars(level: min(max(question.difficulty, 1), 5))
        }
        ForEach(Array(question.tags.prefix(2)), id: \.self) { tag in
            TagChip(text: tag, tint: Color.orange)
        }
        Spacer(minLength: 0)
        if !question.source.isEmpty {
            Text(question.source).font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private var letters: [String] { ["A", "B", "C", "D", "E", "F", "G", "H"] }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { questionHeaderRow }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        TagChip(text: question.kind,
                                tint: question.isChoice ? Theme.teal
                                    : Color(red: 0.55, green: 0.30,
                                            blue: 0.95))
                        if question.difficulty > 0 {
                            LevelStars(level: min(
                                max(question.difficulty, 1), 5))
                        }
                    }
                    HStack(spacing: 8) {
                        ForEach(Array(question.tags.prefix(2)),
                                id: \.self) { tag in
                            TagChip(text: tag, tint: Color.orange)
                        }
                    }
                    if !question.source.isEmpty {
                        Text(question.source).font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            ChemText(text: subscriptedFormula(question.stem), size: 17)
            if question.hasFigure {
                QuestionFigureView(svg: question.figureSVG)
                    .frame(height: 230)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Theme.cardStroke, lineWidth: 1))
            }

            if question.isChoice {
                choiceOptions
            } else {
                solutionBody
            }
        }
        .chemCard()
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: revealed)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: selected)
    }

    // MARK: 选择题

    @ViewBuilder
    private var choiceOptions: some View {
        ForEach(Array(question.options.enumerated()), id: \.offset) { index, option in
            Button {
                if !revealed { selected = index }
            } label: {
                HStack(alignment: .top, spacing: 10) {
                    Text(letters[min(index, letters.count - 1)])
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(optionBadgeForeground(index))
                        .frame(width: 30, height: 30)
                        .background(optionBadgeBackground(index), in: Circle())
                    ChemText(text: subscriptedFormula(option), size: 16)
                    Spacer(minLength: 4)
                    if revealed, let correct = question.answerIndex {
                        if index == correct {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.green)
                        } else if index == selected {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(Color.red)
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .background(optionBackground(index),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(optionStroke(index), lineWidth: 1))
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.98))
            .accessibilityLabel("选项 \(letters[min(index, letters.count - 1)])")
        }

        if revealed {
            verdictAndAnalysis
        } else {
            Button {
                revealed = true
                if let picked = selected, let correct = question.answerIndex {
                    ProgressStore.shared.recordAnswer(
                        questionID: question.id, correct: picked == correct)
                }
            } label: {
                Label(selected == nil ? "先点选一个选项" : "提交答案",
                      systemImage: "paperplane.fill")
                    .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(selected == nil
                                    ? AnyShapeStyle(Color.secondary)
                                    : AnyShapeStyle(Theme.heroGradient),
                                in: Capsule())
            }
            .buttonStyle(PressableStyle(scale: 0.97))
            .disabled(selected == nil)
            Text("点选选项后点「提交答案」，提交后才判分并揭晓解析、考点与易错点。")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func optionBadgeBackground(_ index: Int) -> Color {
        guard revealed, let correct = question.answerIndex else {
            return index == selected ? Theme.teal : Theme.teal.opacity(0.14)
        }
        if index == correct { return Color.green }
        if index == selected { return Color.red }
        return Theme.teal.opacity(0.14)
    }
    private func optionBadgeForeground(_ index: Int) -> Color {
        guard revealed, let correct = question.answerIndex else {
            return index == selected ? .white : Theme.teal
        }
        return (index == correct || index == selected) ? .white : Theme.teal
    }
    private func optionBackground(_ index: Int) -> Color {
        guard revealed, let correct = question.answerIndex else {
            return index == selected ? Theme.teal.opacity(0.14)
                : Theme.background.opacity(0.55)
        }
        if index == correct { return Color.green.opacity(0.13) }
        if index == selected { return Color.red.opacity(0.13) }
        return Theme.background.opacity(0.55)
    }
    private func optionStroke(_ index: Int) -> Color {
        guard revealed, let correct = question.answerIndex else {
            return index == selected ? Theme.teal : Theme.cardStroke
        }
        if index == correct { return Color.green.opacity(0.55) }
        if index == selected { return Color.red.opacity(0.55) }
        return Theme.cardStroke
    }

    @ViewBuilder
    private var verdictAndAnalysis: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let correct = question.answerIndex, let picked = selected {
                Label(picked == correct
                        ? "回答正确，选 \(letters[min(correct, letters.count - 1)])"
                        : "回答错误，正确答案是 \(letters[min(correct, letters.count - 1)])",
                      systemImage: picked == correct
                        ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(picked == correct ? Color.green : Color.red)
            } else if !question.answer.isEmpty {
                Label("参考答案：\(question.answer)", systemImage: "checkmark.seal.fill")
                    .font(.subheadline.weight(.bold)).foregroundStyle(Theme.teal)
            }
            if !question.analysis.isEmpty {
                Text("解析").font(.subheadline.weight(.bold)).foregroundStyle(Theme.teal)
                ChemText(text: subscriptedFormula(question.analysis), size: 16)
            }
            checkpointsAndPitfalls
            Button("重新作答") {
                selected = nil
                revealed = false
            }
            .font(.footnote.weight(.bold)).foregroundStyle(Theme.teal)
            .frame(minHeight: 44)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.teal.opacity(0.07),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    // MARK: 解答题

    @ViewBuilder
    private var solutionBody: some View {
        Button {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                revealed.toggle()
            }
        } label: {
            Label(revealed ? "收起分步解答" : "查看分步解答",
                  systemImage: revealed ? "chevron.up.circle.fill"
                                         : "list.number")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Theme.heroGradient, in: Capsule())
        }
        .buttonStyle(PressableStyle(scale: 0.97))

        if revealed {
            VStack(alignment: .leading, spacing: 10) {
                if !question.steps.isEmpty {
                    ForEach(Array(question.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 10) {
                            Text("\(index + 1)")
                                .font(.caption.weight(.bold)).foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(Theme.teal, in: Circle())
                            ChemText(text: subscriptedFormula(step), size: 16)
                        }
                    }
                } else if !question.analysis.isEmpty {
                    ChemText(text: subscriptedFormula(question.analysis), size: 16)
                }
                HStack(spacing: 12) {
                    Button {
                        ProgressStore.shared.recordAnswer(
                            questionID: question.id, correct: true)
                    } label: {
                        Label("我答对了", systemImage: "checkmark.circle.fill")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(Color.green)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Color.green.opacity(0.12), in: Capsule())
                    }.buttonStyle(PressableStyle(scale: 0.97))
                    Button {
                        ProgressStore.shared.recordAnswer(
                            questionID: question.id, correct: false)
                    } label: {
                        Label("答错了 · 进错题本", systemImage: "xmark.circle.fill")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(Color.red)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Color.red.opacity(0.10), in: Capsule())
                    }.buttonStyle(PressableStyle(scale: 0.97))
                }
                checkpointsAndPitfalls
                if !question.answer.isEmpty {
                    Divider()
                    Label("答案：\(question.answer)", systemImage: "checkmark.seal.fill")
                        .font(.subheadline.weight(.bold)).foregroundStyle(Theme.teal)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.teal.opacity(0.07),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }

    @ViewBuilder
    private var checkpointsAndPitfalls: some View {
        if !question.checkpoints.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("考点").font(.subheadline.weight(.bold)).foregroundStyle(Theme.teal)
                ForEach(question.checkpoints, id: \.self) { point in
                    Label(point, systemImage: "target")
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        if !question.pitfalls.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("易错点").font(.subheadline.weight(.bold))
                    .foregroundStyle(Color.orange)
                ChemText(text: subscriptedFormula(question.pitfalls), size: 15)
            }
        }
    }
}

/// 题图渲染：SVG 图随题入包，WebView 只读呈现（禁用滚动与交互）。
struct QuestionFigureView: UIViewRepresentable {
    var svg: String

    func makeUIView(context: Context) -> WKWebView {
        let web = WKWebView()
        web.scrollView.isScrollEnabled = false
        web.isUserInteractionEnabled = false
        web.backgroundColor = .white
        web.isOpaque = true
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        let html = "<html><head><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">"
            + "<style>body{margin:0;background:#fff}svg{width:100%;height:auto;display:block}</style></head><body>"
            + svg + "</body></html>"
        web.loadHTMLString(html, baseURL: nil)
    }
}

// MARK: - 例题小节（物质 / 反应 / 考点详情页下方共用）

struct QuestionSectionView: View {
    var title: String = "例题练一练"
    var subtitle: String
    var questions: [ChemQuestion]
    /// 无直接匹配时的通用推荐（会如实标注，不冒充定向题）
    var generalFallback: [ChemQuestion] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                SectionTitle(title: title, subtitle: subtitle)
                NavigationLink { QuestionsHubView() } label: {
                    Text("题库")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.teal)
                        .frame(minWidth: 52, minHeight: 44)
                }.buttonStyle(PressableStyle(scale: 0.92))
            }
            if !questions.isEmpty {
                ForEach(questions) { q in
                    QuestionCardView(question: q)
                }
            } else if !generalFallback.isEmpty {
                Text("暂无与此处直接匹配的例题，先练这几道通用精选题；题库扩充后这里会自动换上定向题。")
                    .font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(generalFallback) { q in
                    QuestionCardView(question: q)
                }
            } else {
                EmptyStateView(icon: chemSymbol("list.bullet.clipboard"),
                               title: "暂无匹配例题",
                               message: "换个物质、反应或考点试试，这里会匹配对应例题。")
            }
            Text(QuestionStore.shared.sourceNote)
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

// MARK: - 题库例题枢纽（内置精选 + 考点全覆盖 + 错题本；不做搜题入口）

struct QuestionsHubView: View {
    @EnvironmentObject private var store: DataStore
    @ObservedObject private var progress = ProgressStore.shared
    @State private var kind = "全部"
    @State private var query = ""
    @State private var showCount = 30

    private var checkpointTotal: Int {
        store.data.knowledge.reduce(0) { $0 + $1.points.count }
    }
    /// 按物质/化学式/考点关键词搜索 + 题型筛选（与物质详情页同一例题源）
    private var filtered: [ChemQuestion] {
        QuestionStore.shared.search(query, kind: kind)
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("题库例题").font(.title3.bold()).foregroundStyle(.white)
                    Text("选择题点选后提交判分、解答题分步展开 · \(QuestionStore.shared.sourceNote)")
                        .font(.footnote).foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient,
                            in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                NavigationLink { CheckpointCoverageView() } label: {
                    hubRow(title: "考点全覆盖（\(checkpointTotal) 个考点）",
                           subtitle: "按册 → 章 → 考点逐个进入，每个考点都有例题入口与匹配题数",
                           icon: "target", index: 0)
                }.buttonStyle(PressableStyle(scale: 0.98))

                HStack(spacing: 12) {
                    NavigationLink { CompoundsView() } label: {
                        hubTile(title: "按物质找题", subtitle: "物质中心页下方例题",
                                icon: chemSymbol("flask.fill"), index: 1)
                    }.buttonStyle(PressableStyle(scale: 0.96))
                    NavigationLink { ReactionsView() } label: {
                        hubTile(title: "按反应找题", subtitle: "反应详情页下方例题",
                                icon: "arrow.left.arrow.right", index: 2)
                    }.buttonStyle(PressableStyle(scale: 0.96))
                }

                NavigationLink { WrongQuestionsView() } label: {
                    hubRow(title: "错题本（\(progress.wrongQuestionIDs.count) 道）",
                           subtitle: "答错自动收录，重做答对自动移出",
                           icon: chemSymbol("exclamationmark.book.closed.fill"), index: 3)
                }.buttonStyle(PressableStyle(scale: 0.98))

                CapsuleSearchField(placeholder: "搜物质 / 化学式 / 考点，如 二氧化硫、SO2、漂白",
                                   text: $query)
                ChipRow(options: ["全部", "选择题", "解答题"], selection: $kind)
                Text("共 \(filtered.count) 道\(kind == "全部" ? "" : kind)")
                    .font(.footnote).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if filtered.isEmpty {
                    EmptyStateView(icon: "doc.text",
                                   title: "暂无该类例题",
                                   message: "切换上方题型分类查看内置精选。")
                } else {
                    ForEach(Array(filtered.prefix(showCount))) { q in
                        QuestionCardView(question: q)
                    }
                    if filtered.count > showCount {
                        Button("展开更多（还剩 \(filtered.count - showCount) 道）") {
                            showCount += 30
                        }
                        .font(.subheadline.weight(.bold)).foregroundStyle(Theme.teal)
                        .frame(maxWidth: .infinity, minHeight: 48)
                    }
                }
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85),
                       value: filtered.map(\.id))
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("题库例题")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: kind) { _ in showCount = 30 }
        .onChange(of: query) { _ in showCount = 30 }
    }

    private func hubRow(title: String, subtitle: String, icon: String,
                        index: Int) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title2).foregroundStyle(.white)
                .frame(width: 54, height: 54)
                .background(Theme.tileGradient(index),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle).font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right").foregroundStyle(.secondary)
        }
        .chemCard().contentShape(Rectangle())
    }

    private func hubTile(title: String, subtitle: String, icon: String,
                         index: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).font(.title3).foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(Theme.tileGradient(index),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            Text(title).font(.headline).foregroundStyle(.primary)
            Text(subtitle).font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
        .chemCard(padding: 14).contentShape(Rectangle())
    }
}

// MARK: - 考点全覆盖入口（372 考点逐个可达例题）

struct CheckpointCoverageView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query = ""
    @State private var expandedBooks: Set<String> = []

    private var totalPoints: Int {
        store.data.knowledge.reduce(0) { $0 + $1.points.count }
    }
    private var books: [(book: String, chapters: [KnowledgeChapter])] {
        var grouped: [String: [KnowledgeChapter]] = [:]
        var order: [String] = []
        for chapter in store.data.knowledge {
            if grouped[chapter.book] == nil { order.append(chapter.book) }
            grouped[chapter.book, default: []].append(chapter)
        }
        return order.map { ($0, grouped[$0] ?? []) }
    }
    private var searchResults: [(book: String, chapter: String, point: KnowledgePoint)] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return [] }
        var results: [(String, String, KnowledgePoint)] = []
        for chapter in store.data.knowledge {
            for point in chapter.points
            where DataStore.matches(query, in: [point.name, chapter.chapter, chapter.book]) {
                results.append((chapter.book, chapter.chapter, point))
            }
        }
        return results
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("考点全覆盖 · \(totalPoints) 个考点")
                        .font(.title3.bold()).foregroundStyle(.white)
                    Text("每个考点点开都有概览、核心要点与匹配例题；徽标为当前题库匹配到的例题数，0 表示待题库扩充（详情页先给通用精选题）。")
                        .font(.footnote).foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient,
                            in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                CapsuleSearchField(placeholder: "搜考点，如 氧化还原、化学平衡、电解",
                                   text: $query)

                if store.data.knowledge.isEmpty {
                    EmptyStateView(icon: chemSymbol("book.pages"), title: "考点数据待载入",
                                   message: "数据文件就绪后，这里按册 → 章列出全部考点。")
                } else if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                    Text("找到 \(searchResults.count) 个考点")
                        .font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(Array(searchResults.enumerated()), id: \.offset) { _, result in
                        pointRow(book: result.book, chapter: result.chapter,
                                 point: result.point)
                    }
                } else {
                    ForEach(Array(books.enumerated()), id: \.offset) { index, entry in
                        bookSection(entry.book, chapters: entry.chapters, index: index)
                    }
                }

                NavigationLink { KnowledgeView() } label: {
                    HStack(spacing: 12) {
                        Image(systemName: chemSymbol("book.pages.fill"))
                            .font(.title3).foregroundStyle(Theme.teal)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("知识点手册").font(.headline).foregroundStyle(.primary)
                            Text("同一套考点体系，按册 → 章 → 考点查阅概览与要点")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.secondary)
                    }
                    .frame(minHeight: 56).contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle(scale: 0.98))
                .chemCard()
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("考点全覆盖")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func bookSection(_ book: String, chapters: [KnowledgeChapter],
                             index: Int) -> some View {
        let expanded = expandedBooks.contains(book)
        let pointCount = chapters.reduce(0) { $0 + $1.points.count }
        return VStack(spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                    if expanded { expandedBooks.remove(book) }
                    else { expandedBooks.insert(book) }
                }
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "book.fill").font(.title3).foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(Theme.tileGradient(index),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(book).font(.headline).foregroundStyle(.primary)
                        Text("\(chapters.count) 章 · \(pointCount) 个考点")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.subheadline.weight(.bold)).foregroundStyle(Theme.teal)
                        .rotationEffect(.degrees(expanded ? 180 : 0))
                        .frame(width: 44, height: 44)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.98))

            if expanded {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(chapters) { chapter in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(chapter.chapter)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.teal)
                            ForEach(chapter.points) { point in
                                pointRow(book: book, chapter: chapter.chapter,
                                         point: point)
                            }
                        }
                    }
                }
                .padding(.top, 12)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .chemCard()
    }

    private func pointRow(book: String, chapter: String,
                          point: KnowledgePoint) -> some View {
        let count = QuestionStore.shared.checkpointCount(name: point.name,
                                                        chapter: chapter)
        return NavigationLink {
            KnowledgePointDetailView(point: point, book: book, chapter: chapter)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "target").font(.caption).foregroundStyle(Theme.teal)
                Text(point.name).font(.subheadline).foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Text(count > 0 ? "\(count) 道例题" : "通用题")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(count > 0 ? Theme.teal : Color.secondary)
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background((count > 0 ? Theme.teal : Color.secondary).opacity(0.13),
                                in: Capsule())
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold)).foregroundStyle(.secondary)
            }
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }
}
