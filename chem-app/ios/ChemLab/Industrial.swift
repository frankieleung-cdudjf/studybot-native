import SwiftUI

// MARK: - 工业反应专区（主题 + 近十年高考工业流程题库）
//
// 数据：Resources/industrial.json 由并行 lane 产出，合并带入后由
// gen_pbxproj.py 注册打包。本文件对文件缺失 / 字段别名 / 多种外层结构
// 全部容错解码（JSONSerialization 字典层解析）；文件缺失或主题不足时
// 用内置精选主题兜底（≥8 主题，含完整 steps 与 examAngles），
// 界面如实标注数据来源。内置流程题为原创模拟题（不冒充真题），
// 真题由 industrial.json 带入后按年份/省份筛选。

// MARK: 模型

struct IndustrialStep: Identifiable, Hashable {
    var id: String
    var title: String
    var apparatus: String = ""       // 装置名（3D 简标）
    var apparatusKind: String = ""   // tower/reactor/furnace/electrolyzer/…
    var apparatusRole: String = ""   // 仪器/装置作用（3D 下方解析区）
    var operation: String = ""       // 操作 / 进料与控制
    var phenomenon: String = ""      // 现象 / 观察点
    var product: String = ""         // 本步产物与去向
    var equation: String = ""
    var condition: String = ""
    var feed: String = ""            // 进料标注（3D 进料粒子/简标）
    var particle: String = "flow"    // bubbles/flame/crystals/sparks/mist/precipitate/flow
    var detail: String = ""          // 兼容 lane9 的 detail/description
    var note: String = ""

    var analysis: ProcessStepAnalysis {
        ProcessStepAnalysis(
            id: id, title: title, apparatus: apparatus,
            apparatusRole: apparatusRole.isEmpty
                ? ApparatusRoleCatalog.role(for: apparatus) : apparatusRole,
            operation: operation.isEmpty ? detail : operation,
            phenomenon: phenomenon, product: product,
            equation: equation, condition: condition, note: note)
    }
}

struct IndustrialTheme: Identifiable, Hashable {
    var id: String
    var title: String
    var category: String = "无机化工"
    var subtitle: String = ""
    var summary: String = ""
    var rawMaterials: [String] = []
    var products: [String] = []
    var conditions: [String] = []
    var equations: [String] = []
    var keyPoints: [String] = []
    var steps: [IndustrialStep] = []
    var examAngles: [ExamAngle] = []
    var tags: [String] = []
    var isBuiltin: Bool = false

    var resolvedExamAngles: [ExamAngle] {
        if !examAngles.isEmpty { return examAngles }
        return ProcessAnalysisFactory.examAngles(
            context: title + category + summary + conditions.joined()
                + steps.map { $0.title + $0.operation }.joined(),
            examPoints: keyPoints, safety: "", errors: "",
            equations: equations)
    }
}

struct IndustrialFlowNode: Identifiable, Hashable {
    var id: String
    var label: String
    var detail: String = ""
}

struct IndustrialSubQuestion: Identifiable, Hashable {
    var id: String
    var prompt: String
    var answer: String = ""
    var analysis: String = ""
}

struct IndustrialQuestion: Identifiable, Hashable {
    var id: String
    var title: String
    var year: Int = 0
    var province: String = ""
    var sourceType: String = "模拟"    // 真题 / 模拟
    var themeID: String = ""
    var themeTitle: String = ""
    var stem: String = ""
    var flowNodes: [IndustrialFlowNode] = []
    var subQuestions: [IndustrialSubQuestion] = []
    var difficulty: Int = 0
    var tags: [String] = []
    var isBuiltin: Bool = false

    var sourceLabel: String {
        var parts: [String] = []
        if year > 0 { parts.append("\(year) 年") }
        if !province.isEmpty { parts.append(province) }
        parts.append(sourceType)
        return parts.joined(separator: " · ")
    }
}

// MARK: - 容错解码（字典层，多别名）

private enum IndJSON {
    static func str(_ d: [String: Any], _ keys: [String]) -> String {
        for k in keys {
            if let v = d[k] as? String,
               !v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return v.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if let v = d[k] as? NSNumber { return v.stringValue }
        }
        return ""
    }
    static func int(_ d: [String: Any], _ keys: [String]) -> Int {
        for k in keys {
            if let v = d[k] as? NSNumber { return v.intValue }
            if let s = d[k] as? String {
                let digits = s.filter { $0.isNumber }
                if let v = Int(digits) { return v }
            }
        }
        return 0
    }
    static func list(_ d: [String: Any], _ keys: [String]) -> [String] {
        for k in keys {
            if let arr = d[k] as? [Any] {
                let out = arr.compactMap { item -> String? in
                    if let s = item as? String { return s }
                    if let sub = item as? [String: Any] {
                        let s = str(sub, ["text", "name", "title", "content",
                                          "equation", "label", "value"])
                        return s.isEmpty ? nil : s
                    }
                    return nil
                }.map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                if !out.isEmpty { return out }
            }
            if let s = d[k] as? String, !s.isEmpty {
                return s.components(separatedBy: CharacterSet(charactersIn: "、，,；;|"))
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
            }
        }
        return []
    }
    static func dicts(_ d: [String: Any], _ keys: [String]) -> [[String: Any]] {
        for k in keys {
            if let arr = d[k] as? [[String: Any]], !arr.isEmpty { return arr }
            if let arr = d[k] as? [Any] {
                let out = arr.compactMap { $0 as? [String: Any] }
                if !out.isEmpty { return out }
            }
        }
        return []
    }
    /// 顶层任意结构里找数组：{themes:[…]} / {data:{…}} / 直接数组
    static func findArray(in root: Any, keys: [String]) -> [[String: Any]] {
        if let arr = root as? [[String: Any]] { return arr }
        guard let d = root as? [String: Any] else { return [] }
        let direct = dicts(d, keys)
        if !direct.isEmpty { return direct }
        for wrap in ["data", "result", "content", "industrial"] {
            if let inner = d[wrap] {
                let found = findArray(in: inner, keys: keys)
                if !found.isEmpty { return found }
            }
        }
        return []
    }
}

enum IndustrialDecoder {
    static func decode(_ data: Data)
        -> (themes: [IndustrialTheme], questions: [IndustrialQuestion]) {
        guard let root = try? JSONSerialization.jsonObject(with: data) else {
            return ([], [])
        }
        let themeDicts = IndJSON.findArray(
            in: root, keys: ["themes", "topics", "industrialThemes",
                             "processes", "items"])
        let questionDicts = IndJSON.findArray(
            in: root, keys: ["questions", "flowQuestions", "examQuestions",
                             "problems", "questionBank"])
        // 顶层直接数组时按字段特征分流
        var themes = themeDicts.compactMap(parseTheme)
        var questions = questionDicts.compactMap(parseQuestion)
        if themes.isEmpty, questions.isEmpty, let arr = root as? [[String: Any]] {
            for d in arr {
                if !IndJSON.dicts(d, ["subQuestions", "subquestions", "parts",
                                      "flowNodes", "flow"]).isEmpty
                    || IndJSON.int(d, ["year"]) > 0 {
                    if let q = parseQuestion(d) { questions.append(q) }
                } else if let t = parseTheme(d) {
                    themes.append(t)
                }
            }
        }
        return (themes, questions)
    }

    static func parseTheme(_ d: [String: Any]) -> IndustrialTheme? {
        let title = IndJSON.str(d, ["title", "name", "theme", "topic"])
        guard !title.isEmpty else { return nil }
        let rawID = IndJSON.str(d, ["id", "key", "slug"])
        var theme = IndustrialTheme(
            id: rawID.isEmpty ? "ind-" + title : rawID, title: title)
        theme.category = IndJSON.str(d, ["category", "type", "group"])
        if theme.category.isEmpty { theme.category = "无机化工" }
        theme.subtitle = IndJSON.str(d, ["subtitle", "tagline", "slogan"])
        theme.summary = IndJSON.str(d, ["summary", "description", "intro",
                                        "overview", "principle"])
        theme.rawMaterials = IndJSON.list(d, ["rawMaterials", "materials",
                                              "feedstocks", "inputs", "原料"])
        theme.products = IndJSON.list(d, ["products", "outputs", "产物"])
        theme.conditions = IndJSON.list(d, ["conditions", "condition",
                                            "keyConditions"])
        theme.equations = IndJSON.list(d, ["equations", "reactions",
                                           "equation"])
        theme.keyPoints = IndJSON.list(d, ["keyPoints", "examPoints",
                                           "points", "highlights"])
        theme.tags = IndJSON.list(d, ["tags", "keywords"])
        theme.steps = parseSteps(d, themeID: theme.id)
        theme.examAngles = parseExamAngles(d)
        return theme
    }

    static func parseSteps(_ d: [String: Any],
                           themeID: String) -> [IndustrialStep] {
        let dicts = IndJSON.dicts(d, ["steps", "process", "stages",
                                      "flowSteps", "nodes"])
        if !dicts.isEmpty {
            return dicts.enumerated().map { i, s in
                var step = IndustrialStep(
                    id: IndJSON.str(s, ["id"]).isEmpty
                        ? "\(themeID)-step-\(i)" : IndJSON.str(s, ["id"]),
                    title: IndJSON.str(s, ["title", "name", "label", "step"]))
                if step.title.isEmpty { step.title = "第 \(i + 1) 步" }
                step.apparatus = IndJSON.str(s, ["apparatus", "equipment",
                                                 "device", "unit", "装置"])
                step.apparatusKind = IndJSON.str(s, ["apparatusKind", "kind",
                                                     "deviceKind", "type"])
                step.apparatusRole = IndJSON.str(s, ["apparatusRole", "role",
                                                     "function", "purpose",
                                                     "仪器作用", "作用"])
                step.operation = IndJSON.str(s, ["operation", "operate",
                                                 "action", "操作"])
                step.phenomenon = IndJSON.str(s, ["phenomenon", "phenomena",
                                                  "observation", "现象"])
                step.product = IndJSON.str(s, ["product", "products",
                                               "output", "产物"])
                step.equation = IndJSON.str(s, ["equation", "reaction",
                                                "方程式"])
                step.condition = IndJSON.str(s, ["condition", "conditions"])
                step.feed = IndJSON.str(s, ["feed", "input", "inlet", "进料"])
                step.particle = IndJSON.str(s, ["particle", "effect",
                                                "phenomenonKind"])
                if step.particle.isEmpty { step.particle = "flow" }
                step.detail = IndJSON.str(s, ["detail", "description",
                                              "content", "text"])
                step.note = IndJSON.str(s, ["note", "tip", "remark", "提醒"])
                return step
            }
        }
        // steps 为字符串数组时降级成标题步
        return IndJSON.list(d, ["steps", "process"]).enumerated().map { i, text in
            IndustrialStep(id: "\(themeID)-step-\(i)", title: text)
        }
    }

    static func parseExamAngles(_ d: [String: Any]) -> [ExamAngle] {
        let dicts = IndJSON.dicts(d, ["examAngles", "exam_angles", "angles",
                                      "examAnalysis"])
        if !dicts.isEmpty {
            return dicts.compactMap { a in
                let detail = IndJSON.str(a, ["detail", "content", "text",
                                             "analysis", "answer"])
                guard !detail.isEmpty else { return nil }
                let category = IndJSON.str(a, ["category", "type", "angle"])
                let title = IndJSON.str(a, ["title", "question", "name"])
                return ExamAngle(category.isEmpty ? "考什么" : category,
                                 title.isEmpty ? "考场视角" : title, detail)
            }
        }
        // examAngles 为 {类别: [文本]} 字典时展开
        if let map = d["examAngles"] as? [String: Any] {
            var out: [ExamAngle] = []
            for (category, value) in map.sorted(by: { $0.key < $1.key }) {
                if let arr = value as? [String] {
                    for text in arr {
                        out.append(ExamAngle(category, "考场视角", text))
                    }
                } else if let text = value as? String {
                    out.append(ExamAngle(category, "考场视角", text))
                }
            }
            return out
        }
        return IndJSON.list(d, ["examAngles"]).map {
            ExamAngle("考什么", "考场视角", $0)
        }
    }

    static func parseQuestion(_ d: [String: Any]) -> IndustrialQuestion? {
        let title = IndJSON.str(d, ["title", "name"])
        let stem = IndJSON.str(d, ["stem", "question", "content", "material",
                                   "description"])
        guard !title.isEmpty || !stem.isEmpty else { return nil }
        var q = IndustrialQuestion(
            id: IndJSON.str(d, ["id", "key"]).isEmpty
                ? "indq-" + String(abs((title + stem).hashValue))
                : IndJSON.str(d, ["id", "key"]),
            title: title.isEmpty ? String(stem.prefix(24)) : title)
        q.year = IndJSON.int(d, ["year"])
        q.province = IndJSON.str(d, ["province", "region", "paper", "省份"])
        let rawType = IndJSON.str(d, ["sourceType", "type", "kind", "source"])
        q.sourceType = rawType.contains("真") ? "真题" : "模拟"
        q.themeID = IndJSON.str(d, ["themeID", "themeId", "theme_id"])
        q.themeTitle = IndJSON.str(d, ["themeTitle", "theme", "topic"])
        q.stem = stem
        q.difficulty = min(max(IndJSON.int(d, ["difficulty", "level"]), 0), 5)
        q.tags = IndJSON.list(d, ["tags", "keywords", "checkpoints"])
        q.flowNodes = IndJSON.dicts(d, ["flowNodes", "flow", "nodes",
                                        "processNodes"]).enumerated().map { i, n in
            IndustrialFlowNode(
                id: IndJSON.str(n, ["id"]).isEmpty
                    ? "\(q.id)-node-\(i)" : IndJSON.str(n, ["id"]),
                label: IndJSON.str(n, ["label", "title", "name", "text"]),
                detail: IndJSON.str(n, ["detail", "description", "note"]))
        }
        if q.flowNodes.isEmpty {
            q.flowNodes = IndJSON.list(d, ["flowNodes", "flow"]).enumerated()
                .map { IndustrialFlowNode(id: "\(q.id)-node-\($0.offset)",
                                          label: $0.element) }
        }
        q.subQuestions = IndJSON.dicts(d, ["subQuestions", "subquestions",
                                           "parts", "questions"]).enumerated()
            .compactMap { i, s in
                let prompt = IndJSON.str(s, ["prompt", "question", "stem",
                                             "title", "text"])
                guard !prompt.isEmpty else { return nil }
                return IndustrialSubQuestion(
                    id: IndJSON.str(s, ["id"]).isEmpty
                        ? "\(q.id)-sub-\(i)" : IndJSON.str(s, ["id"]),
                    prompt: prompt,
                    answer: IndJSON.str(s, ["answer", "result", "key"]),
                    analysis: IndJSON.str(s, ["analysis", "explanation",
                                              "solution", "parse"]))
            }
        if q.subQuestions.isEmpty {
            let answer = IndJSON.str(d, ["answer", "referenceAnswer"])
            let analysis = IndJSON.str(d, ["analysis", "explanation"])
            if !answer.isEmpty || !analysis.isEmpty {
                q.subQuestions = [IndustrialSubQuestion(
                    id: q.id + "-sub-0", prompt: "参考答案",
                    answer: answer, analysis: analysis)]
            }
        }
        return q
    }
}

// MARK: - 数据仓库（文件优先 + 内置兜底补齐）

final class IndustrialStore {
    static let shared = IndustrialStore()

    let themes: [IndustrialTheme]
    let questions: [IndustrialQuestion]
    /// 数据来源说明（界面如实标注）
    let sourceNote: String
    let fileThemeCount: Int
    let fileQuestionCount: Int

    private init() {
        var fileThemes: [IndustrialTheme] = []
        var fileQuestions: [IndustrialQuestion] = []
        for sub in [nil, "Resources"] as [String?] {
            if let url = Bundle.main.url(forResource: "industrial",
                                         withExtension: "json",
                                         subdirectory: sub),
               let raw = try? Data(contentsOf: url) {
                let decoded = IndustrialDecoder.decode(raw)
                fileThemes = decoded.themes
                fileQuestions = decoded.questions
                break
            }
        }
        fileThemeCount = fileThemes.count
        fileQuestionCount = fileQuestions.count

        // 主题：文件优先，内置精选补齐到 ≥8（按 id/标题去重）
        var mergedThemes = fileThemes
        let themeKeys = Set(fileThemes.flatMap { [$0.id, $0.title] })
        for builtin in BuiltinIndustrial.themes
        where !themeKeys.contains(builtin.id)
            && !themeKeys.contains(builtin.title) {
            mergedThemes.append(builtin)
        }
        // 文件主题 steps 为空时用同名内置 steps/examAngles 补齐，保证 3D 可播
        themes = mergedThemes.map { theme in
            guard theme.steps.isEmpty,
                  let builtin = BuiltinIndustrial.themes.first(where: {
                      $0.id == theme.id || $0.title == theme.title
                  }) else { return theme }
            var patched = theme
            patched.steps = builtin.steps
            if patched.examAngles.isEmpty {
                patched.examAngles = builtin.examAngles
            }
            return patched
        }

        // 题库：文件题优先，内置模拟题补齐（按 id 去重）
        var mergedQuestions = fileQuestions
        let questionIDs = Set(fileQuestions.map(\.id))
        for builtin in BuiltinIndustrial.questions
        where !questionIDs.contains(builtin.id) {
            mergedQuestions.append(builtin)
        }
        questions = mergedQuestions.sorted {
            ($0.year, $0.title) > ($1.year, $1.title)
        }

        if fileThemes.isEmpty, fileQuestions.isEmpty {
            sourceNote = "内置精选主题 \(themes.count) 个 · 原创模拟流程题 \(questions.count) 道"
        } else {
            sourceNote = "工业流程题库：主题 \(fileThemeCount) 个 · 流程题 \(fileQuestionCount) 道，内置精选补齐至主题 \(themes.count) 个 · 题 \(questions.count) 道"
        }
    }

    var realQuestionCount: Int { questions.filter { $0.sourceType == "真题" }.count }
    var mockQuestionCount: Int { questions.filter { $0.sourceType == "模拟" }.count }
    var categories: [String] {
        DataStore.categories(of: themes,
                             preferred: ["无机化工", "电解化工", "冶金工业",
                                         "海水资源", "能源化工"],
                             key: { $0.category })
    }
    var years: [Int] {
        Array(Set(questions.map(\.year).filter { $0 > 0 })).sorted(by: >)
    }
    var provinces: [String] {
        Array(Set(questions.map(\.province).filter { !$0.isEmpty })).sorted()
    }
    func theme(id: String, title: String) -> IndustrialTheme? {
        themes.first { $0.id == id || (!title.isEmpty && $0.title == title) }
    }
    func questions(forTheme theme: IndustrialTheme) -> [IndustrialQuestion] {
        questions.filter {
            $0.themeID == theme.id || $0.themeTitle == theme.title
                || $0.tags.contains(theme.title)
        }
    }
}

// MARK: - 内置精选主题兜底（10 主题，完整 steps + examAngles，原创编写）

enum BuiltinIndustrial {
    private static func step(_ title: String, _ apparatus: String,
                             _ kind: String, role: String, op: String,
                             phen: String, prod: String,
                             eq: String = "", cond: String = "",
                             feed: String = "", particle: String = "flow",
                             note: String = "") -> IndustrialStep {
        IndustrialStep(id: "", title: title, apparatus: apparatus,
                       apparatusKind: kind, apparatusRole: role,
                       operation: op, phenomenon: phen, product: prod,
                       equation: eq, condition: cond, feed: feed,
                       particle: particle, note: note)
    }
    private static func theme(id: String, title: String, category: String,
                              subtitle: String, summary: String,
                              raw: [String], prod: [String],
                              cond: [String], eqs: [String],
                              points: [String], steps: [IndustrialStep],
                              angles: [ExamAngle]) -> IndustrialTheme {
        var t = IndustrialTheme(id: id, title: title, category: category,
                                subtitle: subtitle, summary: summary,
                                rawMaterials: raw, products: prod,
                                conditions: cond, equations: eqs,
                                keyPoints: points, examAngles: angles,
                                isBuiltin: true)
        t.steps = steps.enumerated().map { i, s in
            var s = s; s.id = "\(id)-step-\(i)"; return s
        }
        return t
    }
    private static func angle(_ c: String, _ t: String, _ d: String) -> ExamAngle {
        ExamAngle(c, t, d)
    }

    static let themes: [IndustrialTheme] = [
        // 1 侯氏制碱
        theme(id: "hou-soda", title: "侯氏制碱法", category: "无机化工",
              subtitle: "联合制碱：纯碱 + 氯化铵双产品",
              summary: "以食盐、氨、二氧化碳为原料，先氨化盐水再碳化析出 NaHCO3，煅烧得纯碱；母液加盐析出 NH4Cl，CO2 与 NH3 循环利用，原子利用率高。",
              raw: ["饱和食盐水 NaCl", "氨气 NH3", "二氧化碳 CO2"],
              prod: ["纯碱 Na2CO3", "氯化铵 NH4Cl（氮肥）"],
              cond: ["先通 NH3 后通 CO2", "碳化塔冷却控温", "母液加 NaCl 盐析"],
              eqs: ["NaCl + NH3 + CO2 + H2O = NaHCO3↓ + NH4Cl",
                    "2NaHCO3 = Na2CO3 + CO2↑ + H2O"],
              points: ["先氨化后碳化的顺序理由", "NaHCO3 析出原因（溶解度小）",
                       "母液循环与盐析 NH4Cl", "与氨碱法（索尔维法）对比"],
              steps: [
                step("饱和盐水氨化", "氨化塔", "tower",
                     role: "向饱和食盐水通 NH3 使溶液呈碱性并增大 CO2 吸收量，为碳化析晶做准备。",
                     op: "先通入 NH3 至饱和，溶液呈碱性；顺序不可颠倒。",
                     phen: "溶液温度升高（氨溶于水放热），pH 增大。",
                     prod: "氨盐水送入碳化塔。",
                     feed: "饱和食盐水 + NH3", particle: "bubbles",
                     note: "CO2 在水中的溶解度小，先通 NH3 形成碱性环境才能大量吸收 CO2。"),
                step("碳化析出碳酸氢钠", "碳化塔", "tower",
                     role: "通 CO2 碳化：生成的 NaHCO3 溶解度较小而结晶析出，塔内冷却带走反应热。",
                     op: "自下而上通 CO2（合成氨厂副产），逆流接触、冷却控温。",
                     phen: "塔内析出白色 NaHCO3 晶体，溶液变浑浊。",
                     prod: "NaHCO3 晶体去过滤；母液含 NH4Cl 与未反应 NaCl。",
                     eq: "NaCl + NH3 + CO2 + H2O = NaHCO3↓ + NH4Cl",
                     feed: "CO2", particle: "crystals"),
                step("过滤分离", "过滤机", "filter",
                     role: "固液分离：滤出 NaHCO3 晶体，滤液（母液）送去盐析回收 NH4Cl。",
                     op: "过滤、洗涤晶体，母液单独收集不排放。",
                     phen: "滤纸上得白色晶体，滤液澄清。",
                     prod: "NaHCO3 晶体去煅烧；母液去盐析。",
                     particle: "precipitate"),
                step("煅烧制纯碱", "煅烧炉", "furnace",
                     role: "高温分解 NaHCO3 得纯碱，释放的 CO2 回收送回碳化塔循环。",
                     op: "加热煅烧，CO2 经净化后循环使用。",
                     phen: "固体受热分解，产生无色气体 CO2 与水蒸气。",
                     prod: "纯碱 Na2CO3 产品；CO2 循环。",
                     eq: "2NaHCO3 = Na2CO3 + CO2↑ + H2O", cond: "△",
                     particle: "flame"),
                step("母液盐析氯化铵", "结晶器", "crystallizer",
                     role: "向母液加食盐粉末，利用同离子效应降低 NH4Cl 溶解度使其结晶析出。",
                     op: "母液降温并加入 NaCl 粉末，搅拌结晶后过滤。",
                     phen: "析出 NH4Cl 晶体。",
                     prod: "NH4Cl 作氮肥；剩余母液返回配制饱和盐水循环。",
                     feed: "NaCl 粉末", particle: "crystals",
                     note: "盐析原理：增大 Cl⁻ 浓度使 NH4Cl 溶解平衡逆向移动。"),
              ],
              angles: [
                angle("考什么", "顺序与析晶", "先通 NH3 后通 CO2 的理由、NaHCO3 析出的溶解度解释、母液成分判断，是流程题固定三问。"),
                angle("易错点", "产物与副产物", "纯碱是 Na2CO3 不是 NaHCO3；NH4Cl 是产品不是废液；方程式中 NaHCO3 标 ↓。"),
                angle("条件理由", "碳化塔冷却", "碳化放热，冷却降温使 NaHCO3 溶解度减小、析出更完全，并增大气体溶解量。"),
                angle("分离提纯", "过滤与盐析", "NaHCO3 靠过滤分离；NH4Cl 靠加 NaCl 盐析（同离子效应），不能蒸发母液（NH4Cl 受热分解）。"),
                angle("产率计算", "钠元素守恒", "以 NaCl 中 Na 守恒算纯碱理论产量；循环母液中的 NaCl 不重复计入原料。"),
                angle("绿色与循环", "联合制碱优势", "CO2、NH3 与母液全循环，无 CaCl2 废液，原子利用率高——与氨碱法对比答绿色化学。"),
                angle("安全与守恒", "氨的回收", "NH3 有毒且易挥发，装置密闭并回收；各步查 Na、N、C、Cl 原子守恒。"),
              ]),
        // 2 合成氨
        theme(id: "ammonia", title: "合成氨工业", category: "无机化工",
              subtitle: "哈伯法：高压催化合成 + 循环",
              summary: "N2 与 H2 在铁催化剂、高温高压下合成 NH3，液氨冷凝分离，未反应气循环回塔；条件选择是速率与平衡转化率的折中。",
              raw: ["氮气 N2（空气分离）", "氢气 H2（天然气/煤气化）"],
              prod: ["液氨 NH3"],
              cond: ["铁触媒催化剂", "约 400~500 ℃", "10~30 MPa 高压", "N2∶H2 = 1∶3"],
              eqs: ["N2 + 3H2 ⇌ 2NH3"],
              points: ["条件选择的平衡/速率分析", "液氨分离与循环", "原料气净化防催化剂中毒"],
              steps: [
                step("原料气制备与净化", "净化塔", "tower",
                     role: "制取并净化 N2、H2，除去 CO、硫化物等杂质，防止催化剂中毒。",
                     op: "空气分离得 N2，天然气/煤气化制 H2，脱硫、脱碳净化后按 1∶3 混合。",
                     phen: "无明显现象，气体纯度达标后送压缩。",
                     prod: "合格原料气去压缩。",
                     feed: "N2 + H2（1∶3）", particle: "flow",
                     note: "CO、H2S 会使铁触媒中毒，净化是必考问点。"),
                step("压缩加压", "循环压缩机", "compressor",
                     role: "把原料气加压到 10~30 MPa：增大速率并使平衡正向移动提高转化率。",
                     op: "多级压缩并冷却，压力与设备强度、能耗折中。",
                     phen: "气体温度升高需段间冷却。",
                     prod: "高压原料气去合成塔。",
                     particle: "flow"),
                step("合成塔催化合成", "合成塔", "reactor",
                     role: "铁触媒床层上 N2 与 H2 合成 NH3；内设换热器用反应热预热原料气。",
                     op: "约 400~500 ℃、高压、铁触媒；单程转化率仅约 10%~20%。",
                     phen: "放热反应，塔内温度靠换热维持。",
                     prod: "含 NH3 约 15% 的混合气出塔。",
                     eq: "N2 + 3H2 ⇌ 2NH3", cond: "催化剂、高温、高压",
                     particle: "sparks"),
                step("冷凝分离液氨", "氨分离器", "separator",
                     role: "冷却使 NH3 液化分离（沸点 -33 ℃），N2、H2 仍为气体被分出。",
                     op: "水冷/氨冷降温，液氨去储罐。",
                     phen: "分离器底部积聚液氨。",
                     prod: "液氨产品；未反应 N2、H2 去循环。",
                     particle: "mist"),
                step("未反应气循环", "循环压缩机", "compressor",
                     role: "未反应的 N2、H2 加压送回合成塔，提高原料总利用率；少量放空防惰性气积累。",
                     op: "循环气与新鲜气混合后入塔，定期放空排惰性气体。",
                     phen: "循环量大，系统维持高压运行。",
                     prod: "原料总利用率接近完全转化。",
                     particle: "flow"),
              ],
              angles: [
                angle("考什么", "条件分析大题", "温度、压强、催化剂、浓度四条件对速率与平衡的影响，是平衡章节与工业结合的经典大题。"),
                angle("易错点", "催化剂与平衡", "催化剂只加快到达平衡，不改变转化率；升温速率快但平衡逆向，选 400~500 ℃ 是催化剂活性与平衡的折中。"),
                angle("条件理由", "高压的理由", "正反应气体分子数减小，加压平衡正向且速率增大；但压强过高设备与能耗成本大，故取 10~30 MPa。"),
                angle("分离提纯", "液氨分离", "利用 NH3 易液化冷凝分离，及时移走产物也推动平衡正向。"),
                angle("产率计算", "转化率计算", "用三段式算 N2/H2 转化率；注意体积分数与物质的量分数等同（同温同压），循环气不算新原料。"),
                angle("绿色与循环", "循环与热回收", "未反应气循环、反应热预热原料，节能减排；放空防 CH4、Ar 等惰性气积累。"),
                angle("安全与守恒", "高压安全", "高压设备防泄漏爆炸，H2 易燃须检漏；原子守恒查 N、H。"),
              ]),
        // 3 接触法制硫酸
        theme(id: "sulfuric-acid", title: "接触法制硫酸", category: "无机化工",
              subtitle: "造气 → 催化氧化 → 浓硫酸吸收",
              summary: "硫铁矿焙烧造 SO2，净化干燥后 V2O5 催化氧化为 SO3，用 98.3% 浓硫酸吸收得发烟硫酸再稀释成成品酸。",
              raw: ["硫铁矿 FeS2（或硫磺）", "空气", "98.3% 浓硫酸（吸收剂）"],
              prod: ["浓硫酸 H2SO4", "炉渣（可炼铁）"],
              cond: ["沸腾炉焙烧", "V2O5 催化剂约 400~500 ℃", "常压接触氧化"],
              eqs: ["4FeS2 + 11O2 = 2Fe2O3 + 8SO2",
                    "2SO2 + O2 ⇌ 2SO3",
                    "SO3 + H2O = H2SO4"],
              points: ["炉气净化防催化剂中毒", "接触室常压理由", "浓硫酸吸收防酸雾"],
              steps: [
                step("沸腾炉造气", "沸腾炉", "furnace",
                     role: "硫铁矿粉末在空气流中沸腾焙烧生成 SO2，接触面积大、反应快而完全。",
                     op: "矿石粉碎后通空气焙烧，炉气含 SO2、O2、N2 与矿尘。",
                     phen: "矿石燃烧放热，产生刺激性气体 SO2。",
                     prod: "炉气去净化；炉渣 Fe2O3 可作炼铁原料。",
                     eq: "4FeS2 + 11O2 = 2Fe2O3 + 8SO2", cond: "高温",
                     feed: "FeS2 + 空气", particle: "flame"),
                step("炉气净化干燥", "净化塔", "tower",
                     role: "除尘、洗涤、干燥除去矿尘与水蒸气，防止催化剂中毒与设备腐蚀。",
                     op: "除尘→洗涤→电除雾→浓硫酸干燥塔干燥。",
                     phen: "炉气由浑浊变洁净干燥。",
                     prod: "洁净干燥的 SO2 混合气去接触室。",
                     particle: "mist",
                     note: "砷、硒化合物与矿尘会使 V2O5 催化剂中毒，必须净化。"),
                step("接触氧化", "接触室", "reactor",
                     role: "V2O5 催化下 SO2 氧化为 SO3，多层床层分段转化、段间换热控温。",
                     op: "约 400~500 ℃、常压、V2O5 催化，转化率可达 97% 以上。",
                     phen: "放热反应，床层温度升高靠换热回收。",
                     prod: "含 SO3 的气体去吸收塔。",
                     eq: "2SO2 + O2 ⇌ 2SO3", cond: "催化剂、△",
                     particle: "sparks"),
                step("浓硫酸吸收", "吸收塔", "absorber",
                     role: "用 98.3% 浓硫酸逆流吸收 SO3，避免水吸收形成酸雾、吸收更完全。",
                     op: "气体自下而上、浓硫酸自上而下喷淋逆流吸收。",
                     phen: "吸收放热，酸浓度升高成发烟硫酸。",
                     prod: "发烟硫酸去稀释调配。",
                     eq: "SO3 + H2O = H2SO4（实际由浓硫酸中水吸收）",
                     feed: "98.3% 浓硫酸", particle: "flow",
                     note: "不能用水直接吸收 SO3：放热剧烈形成酸雾，吸收不完全。"),
                step("稀释与尾气处理", "储罐", "tank",
                     role: "发烟硫酸加水/稀酸调至成品浓度；尾气中少量 SO2 用氨水/石灰乳吸收防污染。",
                     op: "按成品规格调配浓度，尾气吸收后排放。",
                     phen: "稀释放热须冷却控温。",
                     prod: "成品浓硫酸；副产硫酸铵等可作肥料。",
                     particle: "flow"),
              ],
              angles: [
                angle("考什么", "三阶段方程式", "造气、接触氧化、吸收三步方程式与设备名称对应，是必考填空。"),
                angle("易错点", "吸收剂选择", "用 98.3% 浓硫酸不用水、不用稀硫酸，理由是防酸雾且吸收完全。"),
                angle("条件理由", "接触室常压", "常压下 SO2 转化率已达 97% 以上，加压收益小而成本高，故常压操作；温度取催化剂活性温度。"),
                angle("分离提纯", "炉气净化顺序", "除尘→洗涤→干燥，目的是防催化剂中毒、防腐蚀，顺序与目的常考。"),
                angle("产率计算", "硫元素守恒", "以 FeS2 中 S 守恒算硫酸产量，注意矿石纯度与转化率、吸收率连乘。"),
                angle("绿色与循环", "尾气与炉渣", "尾气 SO2 吸收制肥、炉渣炼铁、反应热发电，体现综合利用。"),
                angle("安全与守恒", "SO2 毒性", "SO2 有毒，装置密闭、尾气达标排放；浓硫酸稀释防飞溅（酸入水）。"),
              ]),
        // 4 氯碱工业
        theme(id: "chlor-alkali", title: "氯碱工业", category: "电解化工",
              subtitle: "离子交换膜法电解饱和食盐水",
              summary: "电解饱和食盐水制 NaOH、Cl2 与 H2，离子交换膜只允许 Na⁺ 通过，保证碱纯度并分隔氯气与氢气防爆炸。",
              raw: ["饱和食盐水（精制盐水）"],
              prod: ["氢氧化钠 NaOH", "氯气 Cl2", "氢气 H2"],
              cond: ["直流电电解", "阳离子交换膜", "盐水精制除 Ca²⁺、Mg²⁺"],
              eqs: ["2NaCl + 2H2O = 2NaOH + H2↑ + Cl2↑"],
              points: ["阴阳极反应与产物位置", "离子膜作用", "盐水精制与淡盐水循环"],
              steps: [
                step("盐水精制", "净化塔", "tower",
                     role: "除去粗盐水中的 Ca²⁺、Mg²⁺、SO₄²⁻，防止沉淀堵塞离子膜与电极。",
                     op: "加 Na2CO3 除 Ca²⁺、NaOH 除 Mg²⁺、BaCl2 除 SO₄²⁻，过滤后调 pH。",
                     phen: "产生白色沉淀，过滤得澄清精盐水。",
                     prod: "精制饱和盐水去电解槽阳极室。",
                     feed: "粗盐水", particle: "precipitate",
                     note: "除杂试剂顺序：BaCl2 必须在 Na2CO3 之前（除过量 Ba²⁺）。"),
                step("阳极放氯", "电解槽阳极室", "electrolyzer",
                     role: "阳极氧化：Cl⁻ 失电子生成 Cl2，钛阳极耐氯腐蚀。",
                     op: "精盐水进阳极室，直流电电解，Cl2 从阳极导出干燥液化。",
                     phen: "阳极产生黄绿色刺激性气体 Cl2。",
                     prod: "Cl2 产品；淡盐水回盐水工段再饱和循环。",
                     eq: "2Cl⁻ - 2e- = Cl2↑",
                     particle: "bubbles"),
                step("离子膜选择透过", "离子交换膜", "membrane",
                     role: "阳离子交换膜只允许 Na⁺ 通过，阻止 Cl⁻、OH⁻ 迁移，保证 NaOH 纯度并防气体混合。",
                     op: "Na⁺ 在电场作用下穿过膜进入阴极室。",
                     phen: "阴极区碱性增强，膜两侧液位与浓度差维持。",
                     prod: "Na⁺ 进入阴极室与 OH⁻ 形成 NaOH。",
                     particle: "flow"),
                step("阴极放氢制碱", "电解槽阴极室", "electrolyzer",
                     role: "阴极还原：水得电子生成 H2 与 OH⁻，与迁入的 Na⁺ 形成 NaOH 溶液。",
                     op: "纯水/稀碱液进阴极室，H2 导出，碱液浓缩得成品。",
                     phen: "阴极产生无色气体 H2，溶液 pH 升高。",
                     prod: "NaOH 溶液与 H2 产品。",
                     eq: "2H2O + 2e- = H2↑ + 2OH⁻",
                     particle: "bubbles"),
                step("产品精制与循环", "储罐", "tank",
                     role: "Cl2 干燥液化、H2 净化、碱液蒸发浓缩；淡盐水脱氯后回配饱和盐水。",
                     op: "各产品分别精制储存，淡盐水循环利用。",
                     phen: "—",
                     prod: "液氯、氢气、烧碱三产品出厂。",
                     particle: "flow"),
              ],
              angles: [
                angle("考什么", "电极反应与膜", "阴阳极方程式、产物出口位置、离子膜只让 Na⁺ 通过，是电化学与工业结合的热点。"),
                angle("易错点", "放电顺序", "阳极 Cl⁻ 先于 OH⁻ 放电、阴极 H⁺（水）先于 Na⁺ 放电；Na⁺ 不在阴极析出钠。"),
                angle("条件理由", "为什么用离子膜", "防 Cl2 与 H2 混合爆炸、防 Cl2 与 NaOH 反应生成次氯酸盐降低碱纯度。"),
                angle("分离提纯", "盐水精制顺序", "BaCl2 除 SO₄²⁻ 须在 Na2CO3 之前，过量试剂用后续试剂除去，最后加盐酸调 pH。"),
                angle("产率计算", "电子守恒计算", "以通过电子物质的量算 Cl2、H2、NaOH 产量，三者物质的量比 1∶1∶2。"),
                angle("绿色与循环", "淡盐水循环", "淡盐水脱氯再饱和回用，H2 作燃料/化工原料，Cl2 制盐酸、漂白剂综合利用。"),
                angle("安全与守恒", "氯气毒性", "Cl2 有毒须密闭与尾气吸收（NaOH 溶液）；H2 易燃防混氯爆炸。"),
              ]),
        // 5 海水提镁
        theme(id: "seawater-mg", title: "海水提镁", category: "海水资源",
              subtitle: "沉淀富集 → 氯化 → 电解熔融氯化镁",
              summary: "海水中 Mg²⁺ 浓度低，先用石灰乳沉淀为 Mg(OH)2 富集，再盐酸溶解、浓缩结晶得 MgCl2·6H2O，脱水后电解熔融 MgCl2 制镁。",
              raw: ["海水", "石灰乳 Ca(OH)2（贝壳煅烧）", "盐酸"],
              prod: ["金属镁 Mg", "氯气 Cl2（循环制盐酸）"],
              cond: ["石灰乳沉淀", "HCl 气氛中脱水防水解", "电解熔融 MgCl2"],
              eqs: ["Mg²⁺ + Ca(OH)2 = Mg(OH)2↓ + Ca²⁺",
                    "Mg(OH)2 + 2HCl = MgCl2 + 2H2O",
                    "MgCl2 = Mg + Cl2↑"],
              points: ["富集思想（沉淀）", "石灰乳便宜易得", "脱水防 MgCl2 水解", "电解熔融盐不用溶液"],
              steps: [
                step("贝壳煅烧制石灰乳", "石灰窑", "furnace",
                     role: "煅烧贝壳（CaCO3）得 CaO，加水制石灰乳作廉价沉淀剂。",
                     op: "高温煅烧 CaCO3，CaO 加水消化成石灰乳。",
                     phen: "贝壳分解放出 CO2，CaO 遇水放热。",
                     prod: "石灰乳去沉淀池。",
                     eq: "CaCO3 = CaO + CO2↑", cond: "高温",
                     feed: "贝壳", particle: "flame"),
                step("沉淀富集镁", "沉淀池", "tank",
                     role: "石灰乳使海水中低浓度 Mg²⁺ 沉淀为 Mg(OH)2，实现富集分离。",
                     op: "海水（或卤水）中加石灰乳，搅拌沉降、过滤。",
                     phen: "产生白色 Mg(OH)2 沉淀。",
                     prod: "Mg(OH)2 滤饼去溶解；滤液回海/综合利用。",
                     eq: "Mg²⁺ + 2OH⁻ = Mg(OH)2↓",
                     feed: "海水 + 石灰乳", particle: "precipitate",
                     note: "用石灰乳不用 NaOH：原料便宜、成本低。"),
                step("盐酸溶解", "反应釜", "reactor",
                     role: "Mg(OH)2 溶于盐酸生成 MgCl2 溶液，为制无水氯化镁做准备。",
                     op: "滤饼加盐酸溶解，过滤除杂。",
                     phen: "白色沉淀溶解，溶液澄清。",
                     prod: "MgCl2 溶液去浓缩结晶。",
                     eq: "Mg(OH)2 + 2HCl = MgCl2 + 2H2O",
                     feed: "盐酸", particle: "bubbles"),
                step("浓缩结晶与脱水", "结晶器", "crystallizer",
                     role: "蒸发浓缩结晶得 MgCl2·6H2O，在 HCl 气氛中加热脱水抑制水解得无水 MgCl2。",
                     op: "浓缩、冷却结晶；脱水时通 HCl 气体。",
                     phen: "析出晶体，加热脱水放出水蒸气。",
                     prod: "无水 MgCl2 去电解。",
                     particle: "crystals",
                     note: "直接加热 MgCl2·6H2O 会水解生成 Mg(OH)Cl/MgO，须在 HCl 气流中脱水。"),
                step("电解熔融氯化镁", "电解槽", "electrolyzer",
                     role: "电解熔融 MgCl2：阴极析出液态镁，阳极放出 Cl2 循环制盐酸。",
                     op: "熔融电解，镁液收集铸锭，Cl2 回收与 H2 合成 HCl。",
                     phen: "阴极析出银白色液态镁，阳极放出黄绿色气体。",
                     prod: "金属镁产品；Cl2 循环。",
                     eq: "MgCl2 = Mg + Cl2↑", cond: "电解（熔融）",
                     particle: "sparks"),
              ],
              angles: [
                angle("考什么", "富集与转化链", "Mg²⁺ → Mg(OH)2 → MgCl2 → Mg 转化链及每步试剂选择理由是流程题主线。"),
                angle("易错点", "电解对象", "电解熔融 MgCl2 不是 MgCl2 溶液（溶液电解阴极放 H2 得不到镁），也不是电解 MgO（熔点太高）。"),
                angle("条件理由", "石灰乳与 HCl 气氛", "石灰乳廉价；脱水通 HCl 抑制 MgCl2 水解，保证无水盐纯度。"),
                angle("分离提纯", "沉淀过滤富集", "低浓度离子先沉淀富集再转化，是海水资源开发的通用思想。"),
                angle("产率计算", "镁元素守恒", "以海水体积与 Mg²⁺ 浓度算理论镁产量，注意各步损失率连乘。"),
                angle("绿色与循环", "氯气循环", "电解 Cl2 与 H2 合成 HCl 回用于溶解步骤，闭环利用。"),
                angle("安全与守恒", "镁的活泼性", "镁粉易燃，熔融镁隔绝空气收集；Cl2 尾气吸收。"),
              ]),
        // 6 海水提溴
        theme(id: "seawater-br", title: "海水提溴", category: "海水资源",
              subtitle: "氧化 → 空气吹出 → 吸收富集 → 蒸馏",
              summary: "氯气氧化海水中 Br⁻ 为 Br2，空气吹出后用 SO2 吸收还原富集，再氯化蒸馏得液溴，体现富集思想。",
              raw: ["海水/苦卤", "氯气 Cl2", "二氧化硫 SO2"],
              prod: ["液溴 Br2"],
              cond: ["酸化海水防 Br2 水解", "空气吹出", "SO2 吸收富集"],
              eqs: ["Cl2 + 2Br⁻ = Br2 + 2Cl⁻",
                    "Br2 + SO2 + 2H2O = 2HBr + H2SO4"],
              points: ["吹出与吸收的富集原理", "酸化目的", "溴的保存（水封）"],
              steps: [
                step("酸化与氯气氧化", "氧化塔", "tower",
                     role: "酸化抑制 Br2 水解，Cl2 把 Br⁻ 氧化为 Br2。",
                     op: "海水加稀硫酸酸化至 pH 约 3.5，通 Cl2 氧化。",
                     phen: "溶液呈橙黄色（Br2 生成）。",
                     prod: "含 Br2 的海水去吹出塔。",
                     eq: "Cl2 + 2Br⁻ = Br2 + 2Cl⁻",
                     feed: "Cl2", particle: "bubbles"),
                step("空气吹出", "吹出塔", "tower",
                     role: "利用 Br2 挥发性，空气逆流吹出 Br2 实现气液分离。",
                     op: "塔顶喷淋海水、塔底鼓空气，含溴空气去吸收塔。",
                     phen: "吹出气带橙色溴蒸气。",
                     prod: "含 Br2 空气；贫溴海水排放。",
                     feed: "空气", particle: "mist"),
                step("二氧化硫吸收富集", "吸收塔", "absorber",
                     role: "SO2 把 Br2 还原为 HBr 吸收富集，浓度提高数十倍。",
                     op: "含溴空气与 SO2、水逆流接触吸收。",
                     phen: "橙色消失，生成无色 HBr 溶液。",
                     prod: "富集的 HBr 溶液去蒸馏。",
                     eq: "Br2 + SO2 + 2H2O = 2HBr + H2SO4",
                     feed: "SO2", particle: "flow",
                     note: "先吹出再吸收：把低浓度溴富集，是提溴的核心思想。"),
                step("氯化蒸馏得液溴", "蒸馏塔", "tower",
                     role: "再通 Cl2 氧化 HBr 为 Br2，蒸馏冷凝得粗溴，精制后得液溴。",
                     op: "氯化后加热蒸馏，冷凝收集，水封保存。",
                     phen: "蒸出红棕色溴蒸气，冷凝成深红棕色液体。",
                     prod: "液溴产品（加水液封防挥发）。",
                     eq: "Cl2 + 2HBr = Br2 + 2HCl",
                     particle: "mist"),
              ],
              angles: [
                angle("考什么", "富集思想", "氧化—吹出—吸收—蒸馏每步目的与方程式，尤其 SO2 吸收的富集作用。"),
                angle("易错点", "酸化目的", "酸化是抑制 Br2 与水反应、提高氧化效率，不是中和海水碱性那么简单。"),
                angle("条件理由", "吹出条件", "Br2 易挥发，空气吹出分离；温度过高 Br2 损失与能耗增大。"),
                angle("分离提纯", "蒸馏分离", "利用 Br2 沸点低蒸馏分离，冷凝收集并水封。"),
                angle("产率计算", "溴元素守恒", "以海水 Br⁻ 含量与回收率算液溴产量。"),
                angle("绿色与循环", "尾气吸收", "含溴/氯尾气用碱液吸收，SO2 用量控制防污染。"),
                angle("安全与守恒", "溴的腐蚀性", "Br2 强腐蚀、有毒，密闭操作、水封保存、远离有机物。"),
              ]),
        // 7 高炉炼铁
        theme(id: "iron-smelting", title: "高炉炼铁", category: "冶金工业",
              subtitle: "焦炭造气，CO 还原铁矿石",
              summary: "焦炭燃烧产生 CO，CO 在高炉内逐层还原铁矿石为生铁，石灰石造渣除脉石，炉气回收利用。",
              raw: ["铁矿石（赤铁矿 Fe2O3）", "焦炭", "石灰石 CaCO3", "热空气"],
              prod: ["生铁", "炉渣（水泥原料）", "高炉煤气"],
              cond: ["高温", "CO 还原", "石灰石造渣"],
              eqs: ["C + O2 = CO2", "CO2 + C = 2CO",
                    "Fe2O3 + 3CO = 2Fe + 3CO2",
                    "CaCO3 = CaO + CO2↑", "CaO + SiO2 = CaSiO3"],
              points: ["CO 的生成与还原作用", "造渣原理", "生铁与钢的区别"],
              steps: [
                step("焦炭燃烧造气", "高炉风口", "furnace",
                     role: "焦炭在风口燃烧放热并生成 CO2，上升时被焦炭还原为 CO 还原剂。",
                     op: "热空气鼓入，焦炭燃烧供热。",
                     phen: "炉内高温，产生大量 CO 气体上升。",
                     prod: "CO 与热量供还原使用。",
                     eq: "CO2 + C = 2CO", cond: "高温",
                     feed: "焦炭 + 热空气", particle: "flame"),
                step("矿石逐层还原", "高炉炉身", "furnace",
                     role: "铁矿石在下降过程中被 CO 逐级还原：Fe2O3 → Fe3O4 → FeO → Fe。",
                     op: "炉料自上而下、煤气自下而上逆流接触，热交换充分。",
                     phen: "矿石由红棕色逐渐变为灰黑色海绵铁。",
                     prod: "还原出的铁渗碳熔化成铁水下滴。",
                     eq: "Fe2O3 + 3CO = 2Fe + 3CO2", cond: "高温",
                     feed: "铁矿石", particle: "sparks"),
                step("石灰石造渣", "高炉炉腹", "furnace",
                     role: "石灰石分解的 CaO 与矿石中 SiO2 结合成炉渣，除去脉石并保护铁水。",
                     op: "石灰石随炉料加入，高温分解造渣。",
                     phen: "形成熔融炉渣浮于铁水之上。",
                     prod: "炉渣定期排出作水泥原料。",
                     eq: "CaO + SiO2 = CaSiO3", cond: "高温",
                     feed: "石灰石", particle: "flow"),
                step("出铁出渣与炉气回收", "出铁口", "separator",
                     role: "铁水与炉渣靠密度分层分别排出；高炉煤气回收作燃料。",
                     op: "定期打开出铁口放出生铁，炉顶煤气除尘回收。",
                     phen: "铁水炽热流出，火花四溅。",
                     prod: "生铁去炼钢；煤气回收利用。",
                     particle: "sparks",
                     note: "生铁含碳量高（2%~4.3%），炼钢需氧化降碳除杂。"),
              ],
              angles: [
                angle("考什么", "还原与造渣", "CO 生成、还原方程式、石灰石造渣三问固定；焦炭的双重作用（供热+造还原剂）。"),
                angle("易错点", "还原剂判断", "真正还原剂是 CO 不是焦炭；方程式条件写高温不写加热。"),
                angle("条件理由", "逆流接触", "炉料与煤气逆流使热交换与还原更充分，提高热利用率。"),
                angle("分离提纯", "渣铁分离", "靠密度不同分层排出；造渣除 SiO2 等脉石。"),
                angle("产率计算", "铁元素守恒", "以矿石品位与 Fe 守恒算生铁产量，注意生铁含碳折算纯铁。"),
                angle("绿色与循环", "炉气与炉渣利用", "高炉煤气回收发电/加热，炉渣制水泥，减排 CO。"),
                angle("安全与守恒", "CO 毒性", "CO 有毒，炉气密闭回收；高温铁水防遇水爆炸。"),
              ]),
        // 8 电解铝
        theme(id: "aluminum", title: "电解铝工业", category: "电解化工",
              subtitle: "冰晶石熔盐电解氧化铝",
              summary: "铝土矿提纯得氧化铝，溶于熔融冰晶石降低熔点后电解，阴极析出铝液，阳极碳被氧化消耗需定期更换。",
              raw: ["铝土矿（提纯 Al2O3）", "冰晶石 Na3AlF6", "碳阳极"],
              prod: ["铝锭 Al", "CO2（阳极气体）"],
              cond: ["冰晶石作熔剂降熔点", "约 950 ℃ 熔盐电解", "碳阳极消耗"],
              eqs: ["2Al2O3 = 4Al + 3O2↑（阳极碳氧化为 CO2）"],
              points: ["冰晶石作用", "阳极反应与碳消耗", "铝土矿提纯（碱溶法）"],
              steps: [
                step("铝土矿提纯氧化铝", "反应釜", "reactor",
                     role: "碱溶法分离 Al2O3 与 Fe2O3 等杂质：Al2O3 溶于 NaOH，Fe2O3 不溶过滤除去。",
                     op: "铝土矿加 NaOH 溶液溶出，过滤后通 CO2 析出 Al(OH)3，煅烧得 Al2O3。",
                     phen: "红棕色矿渣被滤除，析出白色 Al(OH)3。",
                     prod: "纯净 Al2O3 去电解。",
                     eq: "Al2O3 + 2NaOH = 2NaAlO2 + H2O",
                     feed: "铝土矿 + NaOH", particle: "precipitate"),
                step("冰晶石熔盐溶解", "电解槽", "electrolyzer",
                     role: "冰晶石作熔剂使 Al2O3 在约 950 ℃ 熔融溶解（纯 Al2O3 熔点 2054 ℃）。",
                     op: "Al2O3 加入熔融冰晶石电解质，通直流电。",
                     phen: "电解质熔融呈液态，槽内高温。",
                     prod: "熔盐电解质供离子迁移。",
                     feed: "Al2O3 + 冰晶石", particle: "flame",
                     note: "冰晶石作用：降低熔点、增强导电性，本身不被电解消耗。"),
                step("阴极析出铝", "电解槽阴极", "electrolyzer",
                     role: "阴极 Al³⁺ 得电子析出液态铝，沉于槽底定期抽出铸锭。",
                     op: "直流电电解，铝液汇集槽底。",
                     phen: "槽底积聚银白色液态铝。",
                     prod: "铝液铸成铝锭。",
                     eq: "Al³⁺ + 3e- = Al",
                     particle: "sparks"),
                step("阳极碳消耗", "碳阳极", "electrolyzer",
                     role: "阳极 O²⁻ 放电生成 O2 并与碳阳极反应生成 CO2，阳极不断消耗需更换。",
                     op: "定期更换碳阳极，阳极气体净化排放。",
                     phen: "阳极产生气体，碳块逐渐变薄。",
                     prod: "CO2 排出；碳阳极消耗补充。",
                     eq: "2O²⁻ - 4e- = O2↑（C + O2 = CO2）",
                     particle: "bubbles"),
              ],
              angles: [
                angle("考什么", "冰晶石与电极", "冰晶石降熔点、阴阳极反应、阳极碳消耗是固定考点。"),
                angle("易错点", "电解对象", "电解熔融 Al2O3 不是 AlCl3（共价化合物熔融不导电），也不是铝盐溶液。"),
                angle("条件理由", "为什么加冰晶石", "Al2O3 熔点太高，冰晶石作熔剂大幅降低熔化温度、节约电能。"),
                angle("分离提纯", "碱溶法提纯", "利用 Al2O3 两性溶于碱、Fe2O3 不溶分离；通 CO2 析 Al(OH)3 不用盐酸（防 Al(OH)3 溶解）。"),
                angle("产率计算", "电子守恒", "以电量算铝产量：3 mol 电子析出 1 mol Al；注意电流效率。"),
                angle("绿色与循环", "能耗与氟化物", "电解铝耗电大，阳极气体含氟化物需净化；废铝回收节能显著。"),
                angle("安全与守恒", "高温熔盐", "熔盐高温防烫伤、防水溅；铝液隔绝水。"),
              ]),
        // 9 硝酸工业
        theme(id: "nitric-acid", title: "硝酸工业", category: "无机化工",
              subtitle: "氨催化氧化法",
              summary: "氨在铂铑合金网催化下氧化为 NO，NO 氧化为 NO2 后用水吸收制硝酸，尾气碱吸收处理。",
              raw: ["氨气 NH3", "空气", "水"],
              prod: ["硝酸 HNO3", "硝酸铵等副产（尾气吸收）"],
              cond: ["Pt-Rh 合金网催化", "约 800~900 ℃", "加压吸收"],
              eqs: ["4NH3 + 5O2 = 4NO + 6H2O",
                    "2NO + O2 = 2NO2",
                    "3NO2 + H2O = 2HNO3 + NO"],
              points: ["三步方程式与氮守恒", "NO 循环吸收", "尾气处理"],
              steps: [
                step("氨催化氧化", "氧化炉", "reactor",
                     role: "NH3 与空气在铂铑合金网催化下氧化为 NO，放热维持反应温度。",
                     op: "氨空混合气通过炽热催化网，接触时间极短。",
                     phen: "催化网保持红热，生成无色 NO 气体。",
                     prod: "含 NO 的气体去冷却氧化。",
                     eq: "4NH3 + 5O2 = 4NO + 6H2O", cond: "催化剂、△",
                     feed: "NH3 + 空气", particle: "flame"),
                step("一氧化氮氧化", "氧化塔", "tower",
                     role: "NO 与 O2 化合生成红棕色 NO2，为吸收制酸做准备。",
                     op: "气体冷却后在氧化空间与过量空气反应。",
                     phen: "无色气体变为红棕色（NO2）。",
                     prod: "NO2 混合气去吸收塔。",
                     eq: "2NO + O2 = 2NO2",
                     particle: "mist"),
                step("水吸收制硝酸", "吸收塔", "absorber",
                     role: "NO2 被水吸收生成 HNO3 并放出 NO，NO 再氧化循环吸收提高氮利用率。",
                     op: "加压下水逆流吸收，塔底得稀硝酸。",
                     phen: "红棕色逐渐变浅，生成酸液。",
                     prod: "稀硝酸去浓缩；NO 循环氧化吸收。",
                     eq: "3NO2 + H2O = 2HNO3 + NO",
                     feed: "水", particle: "flow",
                     note: "吸收反应放出 NO 必须循环，否则氮损失大。"),
                step("浓缩与尾气处理", "储罐", "tank",
                     role: "稀硝酸浓缩得浓硝酸；尾气中氮氧化物用碱液吸收制硝酸盐。",
                     op: "脱水浓缩，尾气碱吸收达标排放。",
                     phen: "浓硝酸易挥发、见光分解须棕色瓶保存。",
                     prod: "浓硝酸产品；副产硝酸钠/铵。",
                     particle: "flow"),
              ],
              angles: [
                angle("考什么", "氮的转化链", "NH3 → NO → NO2 → HNO3 三步方程式与氧化剂、还原剂判断。"),
                angle("易错点", "NO 循环", "吸收步生成 NO 不是废气，要循环氧化；总反应以氮守恒合并计算。"),
                angle("条件理由", "催化与加压", "Pt-Rh 网催化选择性氧化为 NO；加压吸收提高 NO2 吸收率。"),
                angle("分离提纯", "吸收分离", "气液吸收分离硝酸，尾气碱吸收除氮氧化物。"),
                angle("产率计算", "氮元素守恒", "1 mol NH3 理论得 1 mol HNO3，以氮守恒算产量与氨耗。"),
                angle("绿色与循环", "尾气治理", "氮氧化物是大气污染物，碱吸收/催化还原处理后排放。"),
                angle("安全与守恒", "硝酸腐蚀性", "浓硝酸强腐蚀、强氧化，防泄漏；氨空混合气防爆配比。"),
              ]),
        // 10 粗硅提纯
        theme(id: "silicon", title: "粗硅制备与提纯", category: "冶金工业",
              subtitle: "碳还原二氧化硅 → 氯化精馏 → 氢还原",
              summary: "焦炭高温还原石英砂得粗硅，氯化为 SiHCl3 精馏提纯后氢气还原得高纯硅，供半导体与光伏使用。",
              raw: ["石英砂 SiO2", "焦炭", "氯化氢", "氢气"],
              prod: ["高纯硅 Si", "一氧化碳（回收）"],
              cond: ["电弧炉高温", "SiHCl3 精馏", "氢还原沉积"],
              eqs: ["SiO2 + 2C = Si + 2CO↑",
                    "Si + 3HCl = SiHCl3 + H2",
                    "SiHCl3 + H2 = Si + 3HCl"],
              points: ["碳还原 SiO2 的条件", "提纯的化学循环思想", "HCl 循环"],
              steps: [
                step("碳还原制粗硅", "电弧炉", "furnace",
                     role: "焦炭在电弧炉高温下还原 SiO2 得粗硅，CO 气体排出回收。",
                     op: "石英砂与焦炭混合电弧加热至约 1800 ℃。",
                     phen: "炉内电弧高温，产生 CO 气体。",
                     prod: "粗硅（含 Fe、Al、C 等杂质）去氯化。",
                     eq: "SiO2 + 2C = Si + 2CO↑", cond: "高温",
                     feed: "石英砂 + 焦炭", particle: "flame",
                     note: "C 还原 SiO2 生成 CO 不是 CO2，高温下 CO 更稳定。"),
                step("氯化生成三氯氢硅", "反应器", "reactor",
                     role: "粗硅与 HCl 反应生成易挥发的 SiHCl3，把硅转化为可精馏的液体化合物。",
                     op: "粗硅粉与 HCl 气体在流化床中反应。",
                     phen: "生成无色易挥发液体 SiHCl3。",
                     prod: "SiHCl3 粗品去精馏。",
                     eq: "Si + 3HCl = SiHCl3 + H2", cond: "△",
                     feed: "HCl", particle: "mist"),
                step("精馏提纯", "精馏塔", "tower",
                     role: "利用沸点差异精馏分离 SiHCl3 与杂质氯化物，得到高纯中间体。",
                     op: "多塔精馏，控制塔顶温度收集 SiHCl3。",
                     phen: "塔内气液逆流，杂质在塔底/塔顶分离。",
                     prod: "高纯 SiHCl3 去氢还原。",
                     particle: "flow"),
                step("氢还原沉积高纯硅", "还原炉", "reactor",
                     role: "H2 还原 SiHCl3 在硅芯上沉积高纯多晶硅，HCl 回收循环氯化。",
                     op: "约 1100 ℃ 氢还原，硅在加热硅芯上沉积生长。",
                     phen: "硅棒逐渐长粗，副产 HCl 气体。",
                     prod: "高纯多晶硅；HCl 循环。",
                     eq: "SiHCl3 + H2 = Si + 3HCl", cond: "高温",
                     feed: "H2", particle: "sparks"),
              ],
              angles: [
                angle("考什么", "提纯循环思想", "粗硅→SiHCl3→高纯硅的转化提纯链与 HCl 循环，是流程题高频素材。"),
                angle("易错点", "还原产物", "SiO2 + 2C 生成 CO 不生成 CO2；硅与 NaOH、HF 反应方程式勿混。"),
                angle("条件理由", "高温电弧炉", "SiO2 熔点高、反应吸热，需电弧炉提供极高温度。"),
                angle("分离提纯", "精馏分离", "把固体硅转化为易挥发化合物再精馏，是提纯难熔物质的通用策略。"),
                angle("产率计算", "硅元素守恒", "以 SiO2 中 Si 守恒算粗硅/高纯硅产量，注意纯度折算。"),
                angle("绿色与循环", "HCl 与 CO 回收", "HCl 闭环循环、CO 回收作燃料，降低排放与成本。"),
                angle("安全与守恒", "SiHCl3 遇水", "SiHCl3 遇水剧烈水解，装置须干燥密闭；H2 防爆。"),
              ]),
    ]

    // MARK: 内置原创模拟流程题（不冒充真题；真题由 industrial.json 带入）

    private static func question(id: String, title: String, year: Int,
                                 themeID: String, themeTitle: String,
                                 stem: String, nodes: [(String, String)],
                                 subs: [(String, String, String)],
                                 difficulty: Int = 3) -> IndustrialQuestion {
        IndustrialQuestion(
            id: id, title: title, year: year, province: "精选模拟",
            sourceType: "模拟", themeID: themeID, themeTitle: themeTitle,
            stem: stem,
            flowNodes: nodes.enumerated().map {
                IndustrialFlowNode(id: "\(id)-node-\($0.offset)",
                                   label: $0.element.0, detail: $0.element.1)
            },
            subQuestions: subs.enumerated().map {
                IndustrialSubQuestion(id: "\(id)-sub-\($0.offset)",
                                      prompt: $0.element.0,
                                      answer: $0.element.1,
                                      analysis: $0.element.2)
            },
            difficulty: difficulty, tags: [themeTitle], isBuiltin: true)
    }

    static let questions: [IndustrialQuestion] = [
        question(id: "mock-hou-01", title: "联合制碱流程分析", year: 2025,
                 themeID: "hou-soda", themeTitle: "侯氏制碱法",
                 stem: "以饱和食盐水、氨气和二氧化碳为原料的联合制碱流程如下：饱和食盐水先通氨气，再通二氧化碳，过滤后晶体煅烧，母液加食盐粉末处理。回答下列问题。",
                 nodes: [("饱和食盐水", "原料"), ("通 NH3 氨化", "先氨化"),
                         ("通 CO2 碳化", "析出 NaHCO3"), ("过滤", "晶体与母液分离"),
                         ("煅烧", "得纯碱，CO2 循环"), ("母液加 NaCl", "盐析 NH4Cl")],
                 subs: [
                    ("通入气体的顺序为什么不能颠倒？",
                     "先通 NH3 使溶液呈碱性，增大 CO2 溶解量；若先通 CO2，CO2 在水中溶解度小，吸收量不足，难以析出 NaHCO3。",
                     "从气体溶解度与酸碱反应角度答顺序理由。"),
                    ("写出碳化塔中生成晶体的主要化学方程式，并说明晶体析出的原因。",
                     "NaCl + NH3 + CO2 + H2O = NaHCO3↓ + NH4Cl；NaHCO3 在该体系中溶解度较小，过饱和而结晶析出。",
                     "方程式注意 NaHCO3 标沉淀符号。"),
                    ("母液中加入食盐粉末的作用是什么？母液处理后还能循环利用的物质是什么？",
                     "增大 Cl⁻ 浓度，利用同离子效应降低 NH4Cl 溶解度使其结晶析出；剩余母液含 NaCl，可返回配制饱和食盐水循环。",
                     "盐析原理与循环物料判断。"),
                    ("与氨碱法相比，联合制碱法在绿色化学方面的优点是什么？",
                     "副产 NH4Cl 作氮肥，无 CaCl2 废液排放，CO2、NH3 与母液循环利用，原子利用率高。",
                     "对比两种制碱法的副产物与废液。"),
                 ]),
        question(id: "mock-nh3-01", title: "合成氨条件选择", year: 2025,
                 themeID: "ammonia", themeTitle: "合成氨工业",
                 stem: "合成氨反应 N2 + 3H2 ⇌ 2NH3（放热）。工业上采用铁触媒、约 400~500 ℃、10~30 MPa，并将未反应气循环使用。回答下列问题。",
                 nodes: [("原料气净化", "防催化剂中毒"), ("压缩", "10~30 MPa"),
                         ("合成塔", "铁触媒催化"), ("冷凝分离", "液氨分离"),
                         ("未反应气循环", "提高利用率")],
                 subs: [
                    ("为什么温度不选更低以提高平衡转化率？",
                     "温度过低反应速率太慢、催化剂活性低；400~500 ℃ 是催化剂活性温度与平衡转化率的折中。",
                     "速率与平衡双角度分析。"),
                    ("加压对该反应有什么影响？压强为什么不是越大越好？",
                     "正反应气体分子数减小，加压使平衡正向移动并增大速率；压强过大对设备强度要求高、能耗大，成本不合算。",
                     "勒夏特列原理与工程折中。"),
                    ("液氨分离后未反应气为什么要循环？循环中为什么要少量放空？",
                     "单程转化率低，循环提高原料总利用率；放空防止 CH4、Ar 等惰性气体积累降低反应物浓度。",
                     "循环与放空的目的区分。"),
                    ("原料气净化的目的是什么？举出一种会使铁触媒中毒的杂质。",
                     "防止催化剂中毒失活；如 CO、H2S 等硫化物。",
                     "催化剂中毒概念。"),
                 ]),
        question(id: "mock-h2so4-01", title: "接触法制硫酸流程", year: 2024,
                 themeID: "sulfuric-acid", themeTitle: "接触法制硫酸",
                 stem: "以硫铁矿为原料接触法制硫酸的主要流程：沸腾炉焙烧、炉气净化干燥、接触室催化氧化、吸收塔吸收。回答下列问题。",
                 nodes: [("硫铁矿", "原料 FeS2"), ("沸腾炉", "生成 SO2"),
                         ("净化干燥", "除尘除水"), ("接触室", "SO2 氧化为 SO3"),
                         ("吸收塔", "浓硫酸吸收"), ("成品硫酸", "稀释调配")],
                 subs: [
                    ("写出沸腾炉中反应的化学方程式，矿石粉碎的目的是什么？",
                     "4FeS2 + 11O2 = 2Fe2O3 + 8SO2（高温）；粉碎增大接触面积，使焙烧更快更完全。",
                     "方程式配平与速率因素。"),
                    ("炉气进入接触室前为什么要净化干燥？",
                     "除去矿尘和砷、硒化合物防止 V2O5 催化剂中毒，干燥防止水蒸气腐蚀设备并影响转化。",
                     "催化剂中毒与腐蚀。"),
                    ("吸收塔为什么用 98.3% 浓硫酸而不用水吸收 SO3？",
                     "SO3 与水反应放热剧烈形成酸雾，吸收不完全；浓硫酸吸收可避免酸雾且吸收更完全。",
                     "酸雾形成原理。"),
                    ("接触氧化为什么采用常压？",
                     "常压下 SO2 平衡转化率已达 97% 以上，加压收益小而设备与能耗成本高。",
                     "转化率数据支撑条件选择。"),
                 ]),
        question(id: "mock-chlor-01", title: "离子交换膜法电解食盐水", year: 2024,
                 themeID: "chlor-alkali", themeTitle: "氯碱工业",
                 stem: "离子交换膜法电解饱和食盐水的装置中，阳极室通入精制饱和盐水，阴极室通入纯水，中间为阳离子交换膜。回答下列问题。",
                 nodes: [("粗盐水精制", "除 Ca²⁺、Mg²⁺、SO₄²⁻"), ("阳极室", "放出 Cl2"),
                         ("离子交换膜", "只许 Na⁺ 通过"), ("阴极室", "放出 H2 生成 NaOH"),
                         ("淡盐水循环", "再饱和回用")],
                 subs: [
                    ("写出阳极、阴极的电极反应式。",
                     "阳极：2Cl⁻ - 2e- = Cl2↑；阴极：2H2O + 2e- = H2↑ + 2OH⁻。",
                     "放电顺序判断。"),
                    ("离子交换膜的作用是什么？",
                     "只允许 Na⁺ 通过，阻止 Cl⁻、OH⁻ 迁移，保证 NaOH 纯度，并防止 Cl2 与 H2 混合爆炸、Cl2 与 NaOH 反应。",
                     "膜的选择透过性。"),
                    ("盐水精制时除 SO₄²⁻ 的试剂应在除 Ca²⁺ 之前还是之后加入？为什么？",
                     "之前。用 BaCl2 除 SO₄²⁻ 引入的过量 Ba²⁺ 可被后续 Na2CO3 除去，避免引入新杂质。",
                     "除杂顺序与过量试剂处理。"),
                    ("若通过电路的电子为 2 mol，理论上生成 NaOH 的物质的量是多少？",
                     "2 mol。阴极每生成 2 mol OH⁻ 转移 2 mol 电子，与 Na⁺ 结合生成 2 mol NaOH。",
                     "电子守恒计算。"),
                 ]),
        question(id: "mock-mg-01", title: "海水提镁流程", year: 2023,
                 themeID: "seawater-mg", themeTitle: "海水提镁",
                 stem: "海水提镁流程：海水加石灰乳沉淀，过滤后沉淀加盐酸溶解，溶液浓缩结晶，晶体脱水后电解。回答下列问题。",
                 nodes: [("海水", "Mg²⁺ 浓度低"), ("加石灰乳", "沉淀 Mg(OH)2"),
                         ("过滤", "富集分离"), ("加盐酸", "生成 MgCl2 溶液"),
                         ("浓缩结晶脱水", "无水 MgCl2"), ("电解熔融盐", "得镁与氯气")],
                 subs: [
                    ("为什么用石灰乳而不用氢氧化钠作沉淀剂？",
                     "石灰乳可由贝壳煅烧制得，原料丰富、成本低，适合大规模工业生产。",
                     "工业选试剂的成本角度。"),
                    ("写出沉淀与溶解两步的离子方程式。",
                     "Mg²⁺ + 2OH⁻ = Mg(OH)2↓；Mg(OH)2 + 2H⁺ = Mg²⁺ + 2H2O。",
                     "离子方程式书写。"),
                    ("MgCl2·6H2O 脱水为什么要在 HCl 气流中进行？",
                     "抑制 MgCl2 水解，防止生成 Mg(OH)Cl 或 MgO，保证得到无水 MgCl2。",
                     "盐类水解平衡移动。"),
                    ("为什么电解熔融 MgCl2 而不电解 MgCl2 溶液制镁？",
                     "溶液电解时阴极 H⁺ 先放电生成 H2，得不到镁；熔融盐电解阴极 Mg²⁺ 放电析出镁。",
                     "放电顺序。"),
                 ]),
        question(id: "mock-br-01", title: "海水提溴的富集过程", year: 2023,
                 themeID: "seawater-br", themeTitle: "海水提溴",
                 stem: "海水提溴流程：酸化海水通氯气氧化，空气吹出溴，二氧化硫吸收，再通氯气蒸馏。回答下列问题。",
                 nodes: [("酸化海水", "pH 约 3.5"), ("通 Cl2 氧化", "Br⁻ 变 Br2"),
                         ("空气吹出", "气液分离"), ("SO2 吸收", "富集为 HBr"),
                         ("氯化蒸馏", "得液溴")],
                 subs: [
                    ("酸化海水的目的是什么？",
                     "抑制 Br2 与水反应，提高 Br2 的生成与吹出效率。",
                     "水解平衡角度。"),
                    ("写出 SO2 吸收溴的化学方程式，并说明这一步的作用。",
                     "Br2 + SO2 + 2H2O = 2HBr + H2SO4；把低浓度溴富集为较高浓度的 HBr 溶液。",
                     "富集思想。"),
                    ("空气吹出利用了溴的什么性质？",
                     "溴易挥发，可被空气带出实现与海水的分离。",
                     "物理性质与分离方法对应。"),
                    ("液溴保存时为什么要加水液封？",
                     "溴易挥发且有毒，水封减少挥发损失并降低毒性危害。",
                     "保存方法与性质对应。"),
                 ]),
        question(id: "mock-fe-01", title: "高炉炼铁原理", year: 2022,
                 themeID: "iron-smelting", themeTitle: "高炉炼铁",
                 stem: "高炉炼铁的原料为铁矿石、焦炭和石灰石，鼓入热空气。回答下列问题。",
                 nodes: [("铁矿石+焦炭+石灰石", "炉料"), ("焦炭燃烧", "供热造 CO"),
                         ("CO 还原矿石", "逐层还原"), ("石灰石造渣", "除 SiO2"),
                         ("出铁出渣", "密度分层")],
                 subs: [
                    ("焦炭在高炉中的作用是什么？写出生成还原剂的方程式。",
                     "燃烧供热并生成还原剂 CO；CO2 + C = 2CO（高温）。",
                     "焦炭双重作用。"),
                    ("写出 CO 还原赤铁矿的化学方程式。",
                     "Fe2O3 + 3CO = 2Fe + 3CO2（高温）。",
                     "还原反应方程式。"),
                    ("石灰石的作用是什么？写出造渣的主要方程式。",
                     "石灰石分解的 CaO 与 SiO2 结合成炉渣除去脉石；CaO + SiO2 = CaSiO3（高温）。",
                     "造渣原理。"),
                    ("生铁为什么还要炼钢？炼钢的主要目的是什么？",
                     "生铁含碳量高、杂质多，性能受限；炼钢氧化降碳并除去硫、磷等杂质，调整成分。",
                     "生铁与钢的区别。"),
                 ]),
        question(id: "mock-al-01", title: "电解铝与氧化铝提纯", year: 2022,
                 themeID: "aluminum", themeTitle: "电解铝工业",
                 stem: "工业上先由铝土矿提纯氧化铝，再在冰晶石熔盐中电解氧化铝制铝。回答下列问题。",
                 nodes: [("铝土矿", "含 Fe2O3 杂质"), ("碱溶过滤", "分离 Fe2O3"),
                         ("通 CO2 析晶", "Al(OH)3"), ("煅烧", "Al2O3"),
                         ("冰晶石熔盐电解", "得铝")],
                 subs: [
                    ("碱溶法分离 Al2O3 与 Fe2O3 的原理是什么？",
                     "Al2O3 是两性氧化物可溶于 NaOH 溶液，Fe2O3 不溶，过滤即可分离。",
                     "两性氧化物性质。"),
                    ("向偏铝酸钠溶液通 CO2 析出 Al(OH)3，为什么不用盐酸？",
                     "盐酸过量会溶解 Al(OH)3，且用量难控制；CO2 是弱酸，只生成 Al(OH)3 不再溶解。",
                     "强弱酸与两性氢氧化物。"),
                    ("冰晶石的作用是什么？",
                     "作熔剂降低 Al2O3 熔化温度并增强导电性，节约电能。",
                     "熔剂作用。"),
                    ("电解时阳极为什么要定期更换？",
                     "阳极放出的 O2 与碳阳极反应生成 CO2，碳不断消耗变薄，需定期更换。",
                     "阳极反应与材料消耗。"),
                 ]),
        question(id: "mock-hno3-01", title: "氨氧化法制硝酸", year: 2021,
                 themeID: "nitric-acid", themeTitle: "硝酸工业",
                 stem: "硝酸工业以氨和空气为原料，经催化氧化、氧化、水吸收三步制得硝酸。回答下列问题。",
                 nodes: [("氨+空气", "原料气"), ("催化氧化", "生成 NO"),
                         ("NO 氧化", "生成 NO2"), ("水吸收", "生成 HNO3 与 NO"),
                         ("尾气碱吸收", "制硝酸盐")],
                 subs: [
                    ("写出三步反应的化学方程式。",
                     "4NH3 + 5O2 = 4NO + 6H2O（催化剂、加热）；2NO + O2 = 2NO2；3NO2 + H2O = 2HNO3 + NO。",
                     "氮转化链方程式。"),
                    ("吸收塔中生成的 NO 为什么要循环？",
                     "NO 可再氧化为 NO2 继续吸收制酸，循环提高氮元素利用率，减少尾气污染。",
                     "循环利用。"),
                    ("理论上 1 mol NH3 最多可制得多少摩尔 HNO3？依据是什么？",
                     "1 mol。依据氮元素守恒，NH3 中氮全部转化为 HNO3 中的氮。",
                     "元素守恒计算。"),
                    ("尾气为什么不能直接排放？常用什么方法处理？",
                     "尾气含 NO、NO2 等氮氧化物污染大气；常用碱液吸收制硝酸盐或催化还原处理。",
                     "尾气治理。"),
                 ]),
        question(id: "mock-si-01", title: "粗硅提纯流程", year: 2021,
                 themeID: "silicon", themeTitle: "粗硅制备与提纯",
                 stem: "高纯硅制备流程：石英砂与焦炭在电弧炉中反应得粗硅，粗硅与氯化氢反应，产物精馏后用氢气还原。回答下列问题。",
                 nodes: [("石英砂+焦炭", "电弧炉高温"), ("粗硅", "含杂质"),
                         ("通 HCl", "生成 SiHCl3"), ("精馏", "提纯中间体"),
                         ("氢还原", "高纯硅，HCl 循环")],
                 subs: [
                    ("写出制粗硅的化学方程式，并说明为什么生成 CO 而不是 CO2。",
                     "SiO2 + 2C = Si + 2CO↑（高温）；高温下 CO 比 CO2 更稳定，碳过量时生成 CO。",
                     "高温还原产物判断。"),
                    ("把粗硅转化为 SiHCl3 再精馏的目的是什么？",
                     "SiHCl3 易挥发，可用精馏与杂质分离，实现硅的提纯。",
                     "转化提纯思想。"),
                    ("写出氢还原的化学方程式，副产 HCl 如何处理？",
                     "SiHCl3 + H2 = Si + 3HCl（高温）；HCl 回收循环用于粗硅氯化步骤。",
                     "循环物料。"),
                    ("装置为什么要保持干燥？",
                     "SiHCl3 遇水剧烈水解，会损失原料并产生腐蚀性 HCl。",
                     "水解性质与操作要求。"),
                 ]),
        question(id: "mock-soda-compare", title: "氨碱法与联合制碱法对比", year: 2020,
                 themeID: "hou-soda", themeTitle: "侯氏制碱法",
                 stem: "氨碱法以食盐、石灰石为原料，母液蒸氨回收氨并副产氯化钙；联合制碱法母液盐析得氯化铵。对比回答下列问题。",
                 nodes: [("食盐水", "共同原料"), ("氨化碳化", "析出 NaHCO3"),
                         ("过滤煅烧", "纯碱"), ("母液处理", "两法不同"),
                         ("副产物", "CaCl2 或 NH4Cl")],
                 subs: [
                    ("氨碱法中石灰石的作用是什么？",
                     "煅烧石灰石得 CO2 供碳化，CaO 制石灰乳蒸氨回收 NH3。",
                     "原料作用分析。"),
                    ("联合制碱法为什么不需要石灰石？",
                     "CO2 来自合成氨厂副产气体，母液盐析得 NH4Cl 产品，无需蒸氨回收。",
                     "两法原料差异。"),
                    ("从原子利用率角度比较两法优劣。",
                     "联合制碱法 NaCl 中钠、氯分别进入纯碱与氯化铵，原子利用率高；氨碱法氯进入 CaCl2 废液，利用率低。",
                     "绿色化学评价。"),
                    ("两法共同的析晶原理是什么？",
                     "NaHCO3 溶解度较小，在氨化盐水中通 CO2 后过饱和结晶析出。",
                     "共同原理提炼。"),
                 ], difficulty: 4),
        question(id: "mock-general-01", title: "工业流程题通用解法训练", year: 2020,
                 themeID: "", themeTitle: "流程题方法",
                 stem: "工业流程题常包含原料预处理、核心反应、分离提纯、循环利用四部分。结合任一熟悉流程回答下列问题。",
                 nodes: [("原料预处理", "粉碎/酸浸/焙烧"), ("核心反应", "转化目标元素"),
                         ("分离提纯", "过滤/结晶/蒸馏"), ("产品", "目标产物"),
                         ("循环物料", "未反应原料回用")],
                 subs: [
                    ("原料预处理中粉碎、酸浸、焙烧的共同目的是什么？",
                     "增大接触面积或改变物质形态，提高后续反应速率与浸出率。",
                     "预处理目的归纳。"),
                    ("判断循环物料的方法是什么？",
                     "看流程图中箭头指向：从后段返回前段的物质即循环物料，通常是未反应原料或副产气体。",
                     "流程图读图方法。"),
                    ("分离提纯步骤答题时应从哪两个角度说明？",
                     "分离依据（溶解度、沸点、密度等性质差异）与分离目的（得到纯产品/除去杂质）。",
                     "答题规范。"),
                    ("产率计算最常用的守恒是什么？列式前先做什么？",
                     "目标元素守恒；先找限量反应物并折算纯度，再列守恒关系式。",
                     "计算方法。"),
                 ], difficulty: 2),
    ]
}

// MARK: - 工业反应专区首页（分类清晰：主题 / 流程题库两大区）

struct IndustrialHubView: View {
    private var store: IndustrialStore { .shared }
    @State private var section = "工业主题"
    @State private var category = "全部"
    @State private var query = ""
    @State private var sourceFilter = "全部"
    @State private var yearFilter = "全部年份"
    @State private var provinceFilter = "全部省份"

    private var filteredThemes: [IndustrialTheme] {
        store.themes.filter {
            (category == "全部" || $0.category == category)
                && DataStore.matches(query, in: [$0.title, $0.subtitle,
                                                 $0.summary, $0.category]
                                     + $0.rawMaterials + $0.products + $0.tags)
        }
    }
    private var filteredQuestions: [IndustrialQuestion] {
        store.questions.filter { q in
            (sourceFilter == "全部" || q.sourceType == sourceFilter)
                && (yearFilter == "全部年份" || "\(q.year) 年" == yearFilter)
                && (provinceFilter == "全部省份" || q.province == provinceFilter)
                && DataStore.matches(query, in: [q.title, q.stem, q.themeTitle,
                                                 q.province, q.sourceType]
                                     + q.tags)
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                header.staggered(0)
                CapsuleSearchField(
                    placeholder: section == "工业主题"
                        ? "搜主题 / 原料 / 产品，如 制碱、合成氨、氯碱"
                        : "搜流程题，如 侯氏制碱、海水提镁、产率",
                    text: $query).staggered(1)
                Picker("专区分区", selection: $section) {
                    Text("工业主题").tag("工业主题")
                    Text("高考流程题库").tag("高考流程题库")
                }
                .pickerStyle(.segmented)
                .frame(minHeight: 44)
                .staggered(2)
                if section == "工业主题" {
                    ChipRow(options: store.categories, selection: $category)
                    themeList
                } else {
                    questionFilters
                    questionList
                }
                Text(store.sourceNote)
                    .font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85),
                       value: section)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("工业反应专区")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("工业反应专区")
                        .font(.title2.bold()).foregroundStyle(.white)
                    Text("制碱、合成氨、硫酸、氯碱、海水提镁……\n主题 3D 全过程 + 近十年高考流程题")
                        .font(.subheadline).foregroundStyle(.white.opacity(0.9))
                        .lineSpacing(3)
                }
                Spacer()
                Image(systemName: chemSymbol("factory.fill"))
                    .font(.system(size: 42))
                    .foregroundStyle(.white.opacity(0.35))
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)],
                      alignment: .leading, spacing: 8) {
                statChip("\(store.themes.count) 个工业主题")
                statChip("\(store.questions.count) 道流程题")
                statChip("真题 \(store.realQuestionCount) 道")
                statChip("模拟 \(store.mockQuestionCount) 道")
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tileGradient(3),
                    in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .orange.opacity(0.30), radius: 18, x: 0, y: 9)
    }

    private func statChip(_ text: String) -> some View {
        Text(text).font(.caption.weight(.bold)).foregroundStyle(.white)
            .lineLimit(1).minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, minHeight: 34)
            .padding(.horizontal, 8)
            .background(.white.opacity(0.22), in: Capsule())
    }

    // MARK: 主题列表（按分类筛选，卡片进详情看 3D 全过程）

    @ViewBuilder
    private var themeList: some View {
        if filteredThemes.isEmpty {
            EmptyStateView(icon: chemSymbol("factory"), title: "没有匹配的工业主题",
                           message: "换个关键词或分类试试。")
        } else {
            ForEach(Array(filteredThemes.enumerated()), id: \.element.id) { index, theme in
                NavigationLink {
                    IndustrialThemeDetailView(theme: theme)
                } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            Image(systemName: chemSymbol("factory.fill"))
                                .font(.title3).foregroundStyle(.white)
                                .frame(width: 50, height: 50)
                                .background(Theme.tileGradient(index % 6),
                                            in: RoundedRectangle(cornerRadius: 15,
                                                                 style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(theme.title).font(.headline)
                                    .foregroundStyle(.primary)
                                Text(theme.subtitle)
                                    .font(.footnote).foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.secondary)
                        }
                        if !theme.summary.isEmpty {
                            Text(subscriptedFormula(theme.summary))
                                .font(.subheadline).foregroundStyle(.secondary)
                                .lineSpacing(3).lineLimit(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        HStack(spacing: 8) {
                            TagChip(text: theme.category)
                            TagChip(text: "\(theme.steps.count) 步 3D 全过程",
                                    tint: .orange)
                            let related = store.questions(forTheme: theme).count
                            if related > 0 {
                                TagChip(text: "\(related) 道流程题", tint: .blue)
                            }
                            if theme.isBuiltin {
                                TagChip(text: "精选主题", tint: .green)
                            }
                        }
                    }
                    .chemCard().contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle(scale: 0.98))
                .staggered(index)
            }
        }
    }

    // MARK: 题库筛选（真题/模拟 + 年份 + 省份）

    private var questionFilters: some View {
        VStack(alignment: .leading, spacing: 10) {
            ChipRow(options: ["全部", "真题", "模拟"], selection: $sourceFilter)
            ChipRow(options: ["全部年份"] + store.years.map { "\($0) 年" },
                    selection: $yearFilter)
            ChipRow(options: ["全部省份"] + store.provinces,
                    selection: $provinceFilter)
            HStack {
                Text("共 \(filteredQuestions.count) 道 · 真题 \(store.realQuestionCount) · 模拟 \(store.mockQuestionCount)")
                    .font(.footnote).foregroundStyle(.secondary)
                Spacer()
                if sourceFilter != "全部" || yearFilter != "全部年份"
                    || provinceFilter != "全部省份" || !query.isEmpty {
                    Button("清除筛选") {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            sourceFilter = "全部"; yearFilter = "全部年份"
                            provinceFilter = "全部省份"; query = ""
                        }
                    }
                    .font(.footnote.weight(.bold)).foregroundStyle(Theme.teal)
                    .frame(minHeight: 44)
                }
            }
        }
    }

    @ViewBuilder
    private var questionList: some View {
        if filteredQuestions.isEmpty {
            EmptyStateView(
                icon: chemSymbol("list.bullet.clipboard"),
                title: sourceFilter == "真题" && store.realQuestionCount == 0
                    ? "真题数据尚未载入"
                    : "没有匹配的流程题",
                message: sourceFilter == "真题" && store.realQuestionCount == 0
                    ? "当前为内置原创模拟题；近十年真题载入后将出现在此筛选下。"
                    : "换个年份、省份或关键词试试。")
        } else {
            ForEach(Array(filteredQuestions.enumerated()),
                    id: \.element.id) { index, question in
                NavigationLink {
                    IndustrialQuestionDetailView(question: question)
                } label: {
                    IndustrialQuestionCard(question: question)
                }
                .buttonStyle(PressableStyle(scale: 0.98))
                .staggered(index)
            }
        }
    }
}

struct IndustrialQuestionCard: View {
    var question: IndustrialQuestion
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                TagChip(text: question.sourceLabel,
                        tint: question.sourceType == "真题" ? .red : .blue)
                if !question.themeTitle.isEmpty {
                    TagChip(text: question.themeTitle, tint: .orange)
                }
                Spacer(minLength: 0)
                if question.difficulty > 0 {
                    LevelStars(level: question.difficulty)
                }
            }
            Text(question.title).font(.headline).foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            if !question.stem.isEmpty {
                Text(subscriptedFormula(question.stem)).font(.subheadline)
                    .foregroundStyle(.secondary).lineSpacing(3).lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 6) {
                Image(systemName: "arrow.right.circle.fill")
                    .foregroundStyle(Theme.teal)
                Text("流程图 \(question.flowNodes.count) 节点逐步点亮 · \(question.subQuestions.count) 小问答案展开")
                    .font(.caption.weight(.bold)).foregroundStyle(Theme.teal)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
        }
        .chemCard().contentShape(Rectangle())
    }
}

// MARK: - 主题详情（3D 全过程播放器 + 下方解析 + 方程式 + 关联题）

struct IndustrialThemeDetailView: View {
    var theme: IndustrialTheme
    private var store: IndustrialStore { .shared }

    var body: some View {
        GeometryReader { geo in
        ScrollView {
            LazyVStack(spacing: 14) {
                hero.staggered(0)
                IndustrialPlayerView(theme: theme,
                                     availableWidth: geo.size.width)
                    .staggered(1)
                if !theme.equations.isEmpty {
                    EquationListSection(
                        title: "核心方程式",
                        items: theme.equations.map {
                            EquationItem(equation: $0)
                        }).staggered(2)
                }
                BulletSection(title: "高考要点", icon: "target",
                              items: theme.keyPoints).staggered(3)
                relatedQuestions.staggered(4)
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(theme.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                TagChip(text: theme.category)
                if theme.isBuiltin { TagChip(text: "精选主题", tint: .green) }
                Spacer(minLength: 0)
            }
            Text(theme.title).font(.title2.bold())
                .fixedSize(horizontal: false, vertical: true)
            if !theme.subtitle.isEmpty {
                Text(theme.subtitle).font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.teal)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !theme.summary.isEmpty {
                ChemText(text: subscriptedFormula(theme.summary), size: 16)
            }
            infoLine(icon: "arrow.down.to.line", label: "原料",
                     values: theme.rawMaterials)
            infoLine(icon: "shippingbox.fill", label: "产品",
                     values: theme.products)
            infoLine(icon: chemSymbol("thermometer.sun.fill"), label: "关键条件",
                     values: theme.conditions)
        }
        .chemCard()
    }

    @ViewBuilder
    private func infoLine(icon: String, label: String,
                          values: [String]) -> some View {
        if !values.isEmpty {
            HStack(alignment: .top, spacing: 10) {
                Label(label, systemImage: icon)
                    .font(.subheadline.weight(.bold)).foregroundStyle(Theme.teal)
                    .frame(width: 92, alignment: .leading)
                ChemText(text: subscriptedFormula(values.joined(separator: "；")), size: 15)
                Spacer(minLength: 0)
            }
        }
    }

    @ViewBuilder
    private var relatedQuestions: some View {
        let related = store.questions(forTheme: theme)
        if !related.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label("关联流程题（\(related.count) 道）",
                      systemImage: chemSymbol("list.bullet.clipboard.fill"))
                    .font(.headline).foregroundStyle(Theme.teal)
                ForEach(related) { question in
                    NavigationLink {
                        IndustrialQuestionDetailView(question: question)
                    } label: {
                        IndustrialQuestionCard(question: question)
                    }
                    .buttonStyle(PressableStyle(scale: 0.98))
                }
            }
        }
    }
}

// MARK: - 流程题详情（流程图节点逐步点亮 + 小问答案展开）

struct IndustrialQuestionDetailView: View {
    var question: IndustrialQuestion
    @State private var litIndex = 0
    @State private var playing = false
    @State private var expandedSubs: Set<String> = []
    private var store: IndustrialStore { .shared }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                header.staggered(0)
                flowSection.staggered(1)
                subQuestionsSection.staggered(2)
                if let theme = store.theme(id: question.themeID,
                                           title: question.themeTitle) {
                    NavigationLink {
                        IndustrialThemeDetailView(theme: theme)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: chemSymbol("factory.fill"))
                                .font(.title2).foregroundStyle(.white)
                                .frame(width: 54, height: 54)
                                .background(.white.opacity(0.22),
                                            in: RoundedRectangle(cornerRadius: 16,
                                                                 style: .continuous))
                            VStack(alignment: .leading, spacing: 4) {
                                Text("看「\(theme.title)」3D 全过程")
                                    .font(.headline).foregroundStyle(.white)
                                Text("\(theme.steps.count) 步装置逐步生成 · 下方仪器作用与考场视角解析")
                                    .font(.footnote).foregroundStyle(.white.opacity(0.88))
                            }
                            Spacer()
                            Image(systemName: "play.circle.fill")
                                .font(.title2).foregroundStyle(.white)
                        }
                        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.tileGradient(3),
                                    in: RoundedRectangle(cornerRadius: 22,
                                                         style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle(scale: 0.97))
                    .staggered(3)
                }
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("工业流程题")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: playing) {
            guard playing else { return }
            while playing && !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_150_000_000)
                guard playing else { break }
                if litIndex < question.flowNodes.count - 1 {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.72)) {
                        litIndex += 1
                    }
                } else {
                    playing = false
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                TagChip(text: question.sourceLabel,
                        tint: question.sourceType == "真题" ? .red : .blue)
                if !question.themeTitle.isEmpty {
                    TagChip(text: question.themeTitle, tint: .orange)
                }
                Spacer(minLength: 0)
                if question.difficulty > 0 {
                    LevelStars(level: question.difficulty)
                }
            }
            Text(question.title).font(.title3.bold())
                .fixedSize(horizontal: false, vertical: true)
            if !question.stem.isEmpty {
                ChemText(text: subscriptedFormula(question.stem), size: 16)
            }
        }
        .chemCard()
    }

    // 流程图：节点逐步点亮（已点亮实色、当前脉冲放大、未点亮灰色）
    private var flowSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("工艺流程图（逐步点亮）", systemImage: "arrow.triangle.branch")
                    .font(.headline).foregroundStyle(Theme.teal)
                Spacer()
                Text("节点 \(min(litIndex + 1, max(question.flowNodes.count, 1)))/\(question.flowNodes.count)")
                    .font(.caption.weight(.bold)).foregroundStyle(.secondary)
            }
            if question.flowNodes.isEmpty {
                Text("本题流程图节点待数据补齐，可先看下方小问与答案。")
                    .font(.subheadline).foregroundStyle(.secondary)
            } else {
                ForEach(Array(question.flowNodes.enumerated()),
                        id: \.element.id) { index, node in
                    flowNodeRow(index: index, node: node)
                    if index < question.flowNodes.count - 1 {
                        HStack {
                            Image(systemName: "arrow.down")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(index < litIndex
                                                 ? Theme.teal : Color.secondary.opacity(0.4))
                                .frame(width: 40)
                            Rectangle()
                                .fill(index < litIndex
                                      ? Theme.teal.opacity(0.55)
                                      : Color.secondary.opacity(0.18))
                                .frame(width: 3, height: 18)
                                .offset(x: -22)
                            Spacer()
                        }
                        .padding(.leading, 8)
                        .animation(.spring(response: 0.45, dampingFraction: 0.8),
                                   value: litIndex)
                    }
                }
                HStack(spacing: 10) {
                    ControlChip(title: playing ? "暂停" : "自动点亮",
                                icon: playing ? "pause.fill" : "play.fill",
                                isOn: playing) {
                        if !playing,
                           litIndex >= question.flowNodes.count - 1 {
                            litIndex = 0
                        }
                        playing.toggle()
                    }
                    ControlChip(title: "上一步", icon: "chevron.left") {
                        playing = false
                        litIndex = max(0, litIndex - 1)
                    }
                    ControlChip(title: "下一步", icon: "chevron.right") {
                        playing = false
                        litIndex = min(question.flowNodes.count - 1,
                                       litIndex + 1)
                    }
                }
                ProgressView(value: question.flowNodes.count <= 1 ? 1
                             : Double(litIndex) / Double(question.flowNodes.count - 1))
                    .tint(Theme.teal)
            }
        }
        .chemCard()
        .animation(.spring(response: 0.5, dampingFraction: 0.75), value: litIndex)
    }

    private func flowNodeRow(index: Int, node: IndustrialFlowNode) -> some View {
        let lit = index <= litIndex
        let current = index == litIndex
        return Button {
            playing = false
            withAnimation(.spring(response: 0.5, dampingFraction: 0.72)) {
                litIndex = index
            }
        } label: {
            HStack(alignment: .center, spacing: 12) {
                Text("\(index + 1)")
                    .font(.subheadline.bold())
                    .foregroundStyle(lit ? Color.white : Color.secondary)
                    .frame(width: 40, height: 40)
                    .background(lit ? AnyShapeStyle(Theme.heroGradient)
                                : AnyShapeStyle(Color.secondary.opacity(0.15)),
                                in: Circle())
                    .scaleEffect(current ? 1.16 : 1)
                    .shadow(color: current ? Theme.teal.opacity(0.5) : .clear,
                            radius: 10)
                VStack(alignment: .leading, spacing: 2) {
                    ChemText(text: subscriptedFormula(node.label), size: 16,
                             weight: current ? .bold : .semibold,
                             color: lit ? .primary : .secondary)
                    if !node.detail.isEmpty, lit {
                        ChemText(text: subscriptedFormula(node.detail), size: 14, color: .secondary)
                    }
                }
                Spacer(minLength: 4)
                if current {
                    TagChip(text: "当前节点", tint: .orange)
                } else if lit {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Theme.teal)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(current ? Theme.teal.opacity(0.12)
                        : (lit ? Theme.teal.opacity(0.05)
                           : Color.secondary.opacity(0.06)),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(current ? Theme.teal.opacity(0.6) : Theme.cardStroke,
                        lineWidth: current ? 1.6 : 1))
            .opacity(lit ? 1 : 0.62)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .accessibilityLabel("流程节点 \(index + 1) \(node.label)")
    }

    // 小问：先想后看，答案逐条展开
    private var subQuestionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("小问与参考答案", systemImage: "questionmark.circle.fill")
                    .font(.headline).foregroundStyle(Theme.teal)
                Spacer()
                Button(expandedSubs.count == question.subQuestions.count
                       ? "全部收起" : "全部展开") {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                        if expandedSubs.count == question.subQuestions.count {
                            expandedSubs = []
                        } else {
                            expandedSubs = Set(question.subQuestions.map(\.id))
                        }
                    }
                }
                .font(.footnote.weight(.bold)).foregroundStyle(Theme.teal)
                .frame(minHeight: 44)
            }
            if question.subQuestions.isEmpty {
                Text("本题小问与答案待数据补齐。")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(Array(question.subQuestions.enumerated()),
                    id: \.element.id) { index, sub in
                let open = expandedSubs.contains(sub.id)
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top, spacing: 10) {
                        Text("(\(index + 1))")
                            .font(.headline).foregroundStyle(Theme.teal)
                        ChemText(text: subscriptedFormula(sub.prompt), size: 16, weight: .semibold)
                        Spacer(minLength: 0)
                    }
                    Button {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                            if open { expandedSubs.remove(sub.id) }
                            else { expandedSubs.insert(sub.id) }
                        }
                    } label: {
                        Label(open ? "收起答案" : "展开参考答案",
                              systemImage: open ? "chevron.up" : "eye.fill")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(open ? Theme.teal : Color.white)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(open
                                        ? AnyShapeStyle(Theme.teal.opacity(0.12))
                                        : AnyShapeStyle(Theme.heroGradient),
                                        in: Capsule())
                    }
                    .buttonStyle(PressableStyle(scale: 0.97))
                    if open {
                        VStack(alignment: .leading, spacing: 8) {
                            if !sub.answer.isEmpty {
                                Label("参考答案", systemImage: "checkmark.seal.fill")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.green)
                                ChemText(text: subscriptedFormula(sub.answer), size: 16)
                            }
                            if !sub.analysis.isEmpty {
                                Label("解析思路", systemImage: "lightbulb.fill")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.orange)
                                ChemText(text: subscriptedFormula(sub.analysis), size: 15,
                                         color: .secondary)
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.green.opacity(0.07),
                                    in: RoundedRectangle(cornerRadius: 14,
                                                         style: .continuous))
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .padding(12)
                .background(Theme.background.opacity(0.55),
                            in: RoundedRectangle(cornerRadius: 16,
                                                 style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Theme.cardStroke, lineWidth: 1))
            }
        }
        .chemCard()
        .animation(.spring(response: 0.45, dampingFraction: 0.85),
                   value: expandedSubs)
    }
}
