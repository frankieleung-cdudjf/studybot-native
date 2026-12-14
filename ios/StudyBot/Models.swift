// StudyBot v9 — 数据模型（全部对应 shared-data 只读 JSON 的实际结构）
// 注意：演示模型在 shared-data 中为 203 个（真 3D 187 + 地理 2D 16；旧 demo-math/physics/chem/bio.json 已为空数组），
// DataStore 会如实加载 203 个 + 2 个代码内置模型（正弦/平抛）。

import Foundation

// MARK: - 复习目录 review-catalog.json

struct CatalogData: Decodable {
    var subjects: [String: String]
    var modules: [ReviewModule]
}

struct ReviewModule: Decodable, Identifiable, Hashable {
    var id: Int
    var subject: String
    var name: String
    var chapter: String
    var chapterGroup: String
    var frequency: String?
    var keywords: String?
    var formulas: [String]
    var points: [CatalogPoint]
}

struct CatalogPoint: Decodable, Hashable {
    var name: String
    var note: String?
}

// MARK: - 考点五段式 review-lessons.json（2503 条，与 review-catalog 的模块/考点一一对应，键 "<moduleId>-<pointIndex>"）
// 根因说明（v9.2 Lane E）：v9 原生重构导数据时解析层只接了 review-catalog.json 的
// 要点名/公式/关键词字段，把 lessons 里的推导、理解技巧、图示、例题、点评、易错提醒
// 全丢了——不是为省算力砍的，是导数据丢字段。本文件把原始 2503 考点数据的全部字段
// 原样接回来；figureSvg 是原始 FIGURES 图库在 Node 里对每条 lesson 的 figure spec
// 预渲染出的 SVG 字符串（原图原样，未重画；无外部 <image> 引用，可离线渲染）。
struct ReviewLessonExample: Decodable, Hashable {
    var q: String
    var sol: [String]
    var comment: String
}

struct ReviewLessonEq: Decodable, Hashable {
    var eq: String
    var note: String?
}

struct ReviewLesson: Decodable, Hashable {
    var conclusion: String
    var stepsTitle: String
    var steps: [String]
    var tip: String
    var figureKind: String
    var figureCaption: String
    var figureSvg: String
    var example: ReviewLessonExample
    var pitfall: String
    var eqs: [ReviewLessonEq]?
}

struct ReviewLessonsFile: Decodable {
    var lessons: [String: ReviewLesson]
}

// MARK: - 真题索引 papers-index.json（条数随入库变化，以文件实测为准、界面动态计数；kind=paper/answer，examType=mock 为模拟卷）

struct PaperStructure: Decodable, Hashable {
    var objective: Int?
    var subjective: Int?
}

struct PaperIndexEntry: Decodable, Identifiable, Hashable {
    var id: String
    var year: Int
    var province: String
    var subject: String
    var kind: String
    var filename: String
    var size: Int?
    var url: String?
    var duration: Int?
    var structure: PaperStructure?
    var note: String?
    // v9.2 Lane D：模拟卷条目扩展（真题条目无这些键，全部可选，向后兼容）
    var grade: String?
    var examType: String? // "mock" 为模拟卷
    var source: String?
    var credibility: String? // 官方公开 / 学校公开 / 公开转载
    var sourceUrl: String?
}

// MARK: - 公式库 formulas.json（条数以文件实测为准、界面动态计数）

struct FormulaFile: Decodable {
    var formulas: [FormulaItem]
}

struct FormulaItem: Decodable, Identifiable, Hashable {
    var id: String
    var subject: String
    var topic: String
    var name: String
    var latex: String
    var cond: String?
    var note: String?
    var grade: String?
}

// MARK: - 演示模型 demo-packs/*.json（共 172 个数据模型：真 3D 156 + 地理 2D 16；
// B1/B6/B3/B45/B7/B8 全量走 bench 共享定义通用解释器，另 + 1 个内置平抛 = 173 独立页）

enum JSONScalar: Decodable, Hashable {
    case text(String)
    case number(Double)

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let s = try? c.decode(String.self) { self = .text(s); return }
        if let n = try? c.decode(Double.self) { self = .number(n); return }
        self = .text("")
    }

    var stringValue: String {
        switch self {
        case .text(let s): return s
        case .number(let n): return String(n)
        }
    }

    var doubleValue: Double {
        switch self {
        case .text(let s): return Double(s) ?? 0
        case .number(let n): return n
        }
    }
}

struct DemoParam: Decodable, Hashable {
    var k: String
    var label: String
    var min: Double
    var max: Double
    var step: Double
    var def: Double
}

struct DemoData: Decodable, Hashable {
    var expr: String?
    var family: String?
    var sim: String?
    var type: String?
    var shape: String?
    var note: String?
    var readout: String?
    var svg: String?
    var phenomenon: String?
    var phases: [String]?
    var atoms: [[JSONScalar]]?
    var bonds: [[Int]]?
    /// v9.3 Lane D 真 3D：装置名（reaction3d）与试剂清单（reaction3d）
    var apparatus: String?
    var reagents: [String]?
    /// v9.2 实验场景：beaker/testtube/flame/flask/galvanic/electrolysis/molecule/cell/dna/
    /// ecosystem/globe/atmosphere/water/mountain/coordinate/solid3d/circuit/lens/track/orbit/field/piston/wave
    /// v9.3 真 3D 场景：field3d/sphere3d/reaction3d/mitosis3d/groove3d
    var scene: String?
    /// v9.2 操作步骤文案（3–5 步，按进程高亮当前步）
    var steps: [String]?
    /// 化学标杆共享场景定义（scene == "chembench3d"）：部件/材质/微观粒子/标注/读数
    /// 全部写在 demo-chem-benchmark.json 一份文件里，iOS 与 Android 字节一致、
    /// 各自用通用解释器渲染，改装置只改 JSON 不改双端代码。
    var bench: BenchSpec?
    /// B8 宿主页签（探索器变体/旧条目深链落点）：点页签预置参数，旧名别名见 DemoModel.aliases
    var tabs: [DemoTab]? = nil
}

/// B8 页签：presetParams 为打开时预置的参数（深链/别名命中同此），aliases 为旧名搜索 token
struct DemoTab: Decodable, Hashable {
    var tabId: String
    var label: String
    var presetParams: [String: Double]?
    var readouts: [String]?
    var steps: [String]?
    var sourceOldIds: [String]?
    var aliases: [String]?
}

/// 共享定义中的条件显示（如乙烯 T>=155 显示乙烯、T<155 显示乙醚）
struct BenchShow: Decodable, Hashable {
    var k: String
    var op: String
    var v: Double
    /// 第二/第三条件（与第一条件 AND，如 variant==i、mode/lonePair 开关）
    var k2: String? = nil
    var op2: String? = nil
    var v2: Double? = nil
    var k3: String? = nil
    var op3: String? = nil
    var v3: Double? = nil
}

/// 部件动画：由 progress(0...1) 在窗口 [t0,t1] 内驱动
/// kind: grow/shrink/growFade/fade/level(底锚定液面)/levelTop(顶锚定气柱)/
/// flame(火焰抖动)/orbit(钠球游动)/needle(表针)/colorTo(溶液变色)/move
struct BenchAnim: Decodable, Hashable {
    var kind: String
    var t0: Double
    var t1: Double
    var from: Double?
    var to: Double?
    var base: Double?
    var top: Double?
    var color2: [Double]?
    var center: [Double]?
    var radius: Double?
    var turns: Double?
    var shrinkFrom: Double?
    var shrinkTo: Double?
    var alphaFrom: Double?
    var alphaTo: Double?
    var pivot: [Double]?
    /// move 动画位移向量（B1 绝对起止/B6 偏移统一规范化为 delta，进程窗口内线性插值）
    var delta: [Double]? = nil
}

/// 装置部件：type = box/cyl(rTop,rBot,h)/sphere(r)/cone(r,h)/torus(R,r)/rod(from,to)/tube(points)
/// mat = glass/liquid/metal/rubber/plastic/ceramic/flame/gas（决定粗糙度/金属度/透明）
/// step = 所属步骤下标（-1 不高亮），当前步部件发光高亮，与步骤文案同步
struct BenchPart: Decodable, Hashable {
    var id: String
    var type: String
    var pos: [Double]?
    var size: [Double]?
    var from: [Double]?
    var to: [Double]?
    var points: [[Double]]?
    var color: [Double]
    var alpha: Double
    var mat: String
    var rot: [Double]?
    var scale: [Double]?
    var step: Int
    var anim: BenchAnim?
    var show: BenchShow?
}

struct BenchAtom: Decodable, Hashable {
    var label: String
    var off: [Double]
    var r: Double
    var color: [Double]
}

/// 微观粒子流：沿 path 折线按进程循环移动；atoms 非空时画球棍分子
struct BenchParticle: Decodable, Hashable {
    var label: String
    var color: [Double]
    var r: Double
    var count: Int
    var speed: Double
    var alpha: Double
    var step: Int
    var path: [[Double]]
    var jitter: Double
    var trail: Bool
    var atoms: [BenchAtom]?
    var bonds: [[Int]]?
    var show: BenchShow?
    var gate: [Double]?
}

/// 钉在装置上的标注（带引线 leader 指向部件；step 同步高亮）
struct BenchLabel: Decodable, Hashable {
    var text: String
    var pos: [Double]
    var kind: String
    var step: Int
    var size: Double
    var leader: [Double]?
    var show: BenchShow?
    var color: [Double]?
}

/// 读数模板：{progPct} 与参数 {T}/{c} 等占位符运行时替换
struct BenchReadout: Decodable, Hashable {
    var text: String
    var show: BenchShow?
}

/// 公式读数：expr 只含参数键/prog 与 min/max/abs/sqrt/log10/exp/sin/cos 等，面板实时求值
struct BenchFormula: Decodable, Hashable {
    var name: String
    var expr: String
    var unit: String
    var basis: String?
}

/// 现象清单：进程 >= at 时点亮
struct BenchPhenomenon: Decodable, Hashable {
    var text: String
    var at: Double
    var step: Int
}

struct BenchSpec: Decodable, Hashable {
    var parts: [BenchPart]
    var particles: [BenchParticle]
    var labels: [BenchLabel]
    var readouts: [BenchReadout]
    var readoutFormulas: [BenchFormula]? = nil
    var phenomena: [BenchPhenomenon]? = nil
}

struct DemoModel: Decodable, Identifiable, Hashable {
    var id: String
    var kind: String
    var subject: String
    var grade: String?
    var name: String
    var kw: String?
    var desc: String?
    var formula: String?
    var point: String?
    var q: String?
    /// v9.3 Lane D：真 3D 标记。"scenekit" = 真 3D 模型（iOS 用 SceneKit 直连，
    /// Android 以此为标记用 OpenGL ES 自绘）；为空 = 沿用 2D Canvas。
    var engine: String?
    var params: [DemoParam]
    var data: DemoData
    /// B8 别名搜索 token（旧名/id/同义词）：搜旧名命中宿主页并预置页签，不产生死链
    var aliases: [String]?

    // 代码内置模型用
    init(id: String, kind: String, subject: String, grade: String? = nil, name: String,
         kw: String? = nil, desc: String? = nil, formula: String? = nil, point: String? = nil,
         engine: String? = nil,
         params: [DemoParam] = [], data: DemoData, aliases: [String]? = nil) {
        self.id = id; self.kind = kind; self.subject = subject; self.grade = grade
        self.name = name; self.kw = kw; self.desc = desc; self.formula = formula
        self.point = point; self.q = nil; self.engine = engine; self.params = params; self.data = data
        self.aliases = aliases
    }
}

// MARK: - 结构化真题 papers-structured/*.json（套数/题数随入库变化，以 index.json 实测为准）

struct StructuredPaperFile: Decodable {
    var paper: StructuredPaperMeta
    var questions: [BankQuestion]
    var answerNote: String?
}

struct StructuredPaperMeta: Decodable, Identifiable, Hashable {
    var id: String
    var year: Int
    var province: String
    var subject: String
    var duration: Int
    var totalScore: Double
}

struct BankQuestion: Decodable, Identifiable, Hashable {
    var id: String
    var no: Int
    var type: String
    var stem: String
    var options: [String]?
    var answer: String?
    var analysis: String?
    var score: Double
    var tags: [String]?
    /// v9.50 多考点标签: review-catalog 二级考点原文名 (旧数据缺字段为 nil, 向后兼容)
    var checkpointTags: [String]?
    /// 选考题（二选一）：Q22/Q23 等只计其中一道，演练总分按 paper.totalScore 计（见 ExamView）。
    var elective: Bool?
    var electiveNote: String?
    var paperId: String?
    var subject: String?
    var chapter: String?
    /// 题图 SVG（图依赖题必备，2026-12-12 致命缺陷修复；旧数据缺字段为 nil）
    var figure: String?
    /// 缺图/缺材料说明（2026-12-13「见原卷」清零：无法重绘的题随题标注原因，
    /// 不让学生翻套卷找图；旧数据缺字段为 nil）
    var figureNote: String?
    /// 缺图无法恢复: 剔除考点匹配池(2026-12-13攻坚)
    var matchExcluded: Bool?
}

extension BankQuestion {
    private enum CodingKeys: String, CodingKey {
        case id, no, type, stem, options, answer, analysis, score, tags
        case checkpointTags, elective, electiveNote, paperId, subject, chapter, figure, figureNote, matchExcluded
    }

    /// 容错解码：部分模拟卷批次把题号写成字符串（"1"），严格 Int 解码会让整套卷
    /// 被 try? 静默丢弃（预览/匹配都找不到）。题号接受 Int 或数字字符串，
    /// 解析不出时按 0 处理，不因单题字段类型毁掉整套。
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        if let n = try? c.decode(Int.self, forKey: .no) {
            no = n
        } else if let s = try? c.decode(String.self, forKey: .no) {
            no = Int(s) ?? 0
        } else {
            no = 0
        }
        type = try c.decode(String.self, forKey: .type)
        stem = try c.decode(String.self, forKey: .stem)
        options = try c.decodeIfPresent([String].self, forKey: .options)
        answer = try c.decodeIfPresent(String.self, forKey: .answer)
        analysis = try c.decodeIfPresent(String.self, forKey: .analysis)
        score = try c.decodeIfPresent(Double.self, forKey: .score) ?? 0
        tags = try c.decodeIfPresent([String].self, forKey: .tags)
        checkpointTags = try c.decodeIfPresent([String].self, forKey: .checkpointTags)
        elective = try c.decodeIfPresent(Bool.self, forKey: .elective)
        electiveNote = try c.decodeIfPresent(String.self, forKey: .electiveNote)
        paperId = try c.decodeIfPresent(String.self, forKey: .paperId)
        subject = try c.decodeIfPresent(String.self, forKey: .subject)
        chapter = try c.decodeIfPresent(String.self, forKey: .chapter)
        figure = try c.decodeIfPresent(String.self, forKey: .figure)
        figureNote = try c.decodeIfPresent(String.self, forKey: .figureNote)
        matchExcluded = try c.decodeIfPresent(Bool.self, forKey: .matchExcluded)
    }
}

// MARK: - 向量题库 questions/vector-bank.json（道数以文件实测为准、界面动态计数，顶层数组）

struct VectorQuestion: Decodable, Identifiable, Hashable {
    var id: String
    var subject: String
    var chapter: String
    var type: String
    var stem: String
    var options: [String]?
    var answer: String
    var analysis: String?
    var source: String?
    var figure: String?
    var solutionFigure: String?

    enum CodingKeys: String, CodingKey {
        case id, subject, chapter, type, stem, options, answer, analysis, source, figure, solutionFigure
    }

    // figure/solutionFigure 数据里既有单图字符串也有多图数组（3 道 solutionFigure 为数组）；
    // 旧版按 String? 解码，一道类型不符整库 119 道归零（真机内置题库 0 道根因）。
    // 容错解码：字符串原样，数组拼接，缺失为 nil，绝不因单题字段形态拖垮整库。
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        subject = try c.decodeIfPresent(String.self, forKey: .subject) ?? ""
        chapter = try c.decodeIfPresent(String.self, forKey: .chapter) ?? ""
        type = try c.decodeIfPresent(String.self, forKey: .type) ?? ""
        stem = try c.decode(String.self, forKey: .stem)
        options = try c.decodeIfPresent([String].self, forKey: .options)
        answer = try c.decodeIfPresent(String.self, forKey: .answer) ?? ""
        analysis = try c.decodeIfPresent(String.self, forKey: .analysis)
        source = try c.decodeIfPresent(String.self, forKey: .source)
        figure = Self.flexibleString(c, .figure)
        solutionFigure = Self.flexibleString(c, .solutionFigure)
    }

    private static func flexibleString(_ c: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys) -> String? {
        if let s = try? c.decodeIfPresent(String.self, forKey: key) { return s }
        if let list = try? c.decodeIfPresent([String].self, forKey: key) { return list.joined(separator: "\n") }
        return nil
    }
}

// MARK: - 题库清单 question-manifest.json（totalStructured = 内置 + 按需下载之和；按需下载数由 downloadable 各包 count 求和，界面动态计数）

struct QuestionManifest: Decodable {
    var builtin: [ManifestPack]
    var downloadable: [ManifestPack]
    var totalStructured: Int?
}

struct ManifestPack: Decodable, Identifiable, Hashable {
    var id: String
    var title: String
    var subject: String?
    var chapter: String?
    var count: Int?
    var structured: Int?
    var file: String?
    var bytes: Int?
    var downloadUrl: String?
    /// v11：true = 题包已随 App 内置（Resources/exercise-packs/<id>.json），
    /// 直接打开不走下载；旧 manifest 无此字段为 nil，按未内置处理。
    var bundled: Bool? = nil
}

// MARK: - 统一练习题（向量库 + 结构化真题共用一套作答 UI）

struct PracticeQuestion: Identifiable, Hashable {
    var id: String
    var no: Int?
    var subject: String
    var chapter: String
    var type: String
    var stem: String
    var options: [String]
    var answer: String
    var analysis: String
    var score: Double
    var tags: [String]
    /// v9.50 多考点标签: review-catalog 二级考点原文名, 参与考点匹配
    var checkpointTags: [String] = []
    var source: String?
    /// 选考题（二选一）：只计其中一道（取较高分），见 ExamView 计分。
    var elective: Bool = false
    /// 题图 SVG（图依赖题必备）；作答/演练/匹配页以 FigureSVGView 真渲染，PDF 矢量绘制。
    var figure: String? = nil
    /// 缺图/缺材料说明，随题显示于匹配/预览/演练/PDF。
    var figureNote: String? = nil
    var matchExcluded: Bool = false
    var year: Int = 0
    var sourceKind: String = "题库"

    var isChoice: Bool { type.contains("单选") || type.contains("多选") }
    var isJudge: Bool { type.contains("判断") }
    var isFill: Bool { type.contains("填空") }
    var isObjective: Bool { isChoice || isJudge || isFill }

    /// 判断题答案归一化：正确/对 -> true，错误/错 -> false
    var judgeAnswer: Bool? {
        guard isJudge else { return nil }
        let a = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        if a.hasPrefix("正确") || a.hasPrefix("对") { return true }
        if a.hasPrefix("错误") || a.hasPrefix("错") { return false }
        return nil
    }

    /// 客观题判分（单选/多选/判断/填空）。填空做宽松归一化。
    func grade(userAnswer: String) -> Bool {
        let norm: (String) -> String = { s in
            s.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: " ", with: "")
                .replacingOccurrences(of: "$", with: "")
                .replacingOccurrences(of: "\\", with: "")
                .replacingOccurrences(of: "{", with: "")
                .replacingOccurrences(of: "}", with: "")
                .replacingOccurrences(of: "，", with: ",")
                .lowercased()
        }
        if isJudge {
            let u = userAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
            let userBool: Bool? = (u == "对" || u == "正确") ? true : (u == "错" || u == "错误") ? false : nil
            guard let ub = userBool, let jb = judgeAnswer else { return false }
            return ub == jb
        }
        if isFill {
            // 填空可能含多空（答案含分号/换行分隔时逐空比对，顺序一致即算对）
            let aParts = norm(answer).split(separator: ";").map(String.init)
            let uParts = norm(userAnswer).split(separator: ";").map(String.init)
            if aParts.count > 1 { return aParts == uParts }
            return norm(answer) == norm(userAnswer)
        }
        // 单选/多选：答案为字母（如 B / ABC），多选要求集合相等
        let a = norm(answer)
        let u = norm(userAnswer)
        if type.contains("多选") { return Set(a) == Set(u) && !u.isEmpty }
        return a == u
    }
}

extension PracticeQuestion {
    init(vector q: VectorQuestion) {
        self.init(id: q.id, no: nil, subject: q.subject, chapter: q.chapter, type: q.type,
                  stem: q.stem, options: q.options ?? [], answer: q.answer,
                  analysis: q.analysis ?? "", score: 0, tags: [], source: q.source, figure: q.figure)
    }

    init(bank q: BankQuestion, chapter: String = "", paperSubject: String = "", year: Int = 0, sourceKind: String = "真题") {
        self.init(id: q.id, no: q.no, subject: (q.subject?.isEmpty == false ? q.subject! : paperSubject), chapter: chapter,
                  type: q.type, stem: q.stem, options: q.options ?? [],
                  answer: q.answer ?? "", analysis: q.analysis ?? "",
                  score: q.score, tags: q.tags ?? [], checkpointTags: q.checkpointTags ?? [],
                  source: nil, elective: q.elective ?? false,
                  figure: q.figure, figureNote: q.figureNote, matchExcluded: q.matchExcluded ?? false, year: year, sourceKind: sourceKind)
    }
}

// MARK: - 册 / 章节分组

struct BookGroup: Identifiable, Hashable {
    var id: String { book }
    var book: String
    var chapters: [ChapterGroup]
}

struct ChapterGroup: Identifiable, Hashable {
    var id: String { name }
    var name: String
    var modules: [ReviewModule]
}

/// 从 chapterGroup（如“化必一第一章”“第九章”）拆出册名与章节名。
func splitBookChapter(_ group: String, subject: String) -> (book: String, chapter: String) {
    let numerals = "一二三四五六七八九十"
    var book = ""
    var chapter = group
    // 找“第X章”出现的位置，之前为册名
    let chars = Array(group)
    var idx = 0
    while idx < chars.count {
        if chars[idx] == "第" {
            var j = idx + 1
            var num = ""
            while j < chars.count && numerals.contains(chars[j]) { num.append(chars[j]); j += 1 }
            if !num.isEmpty && j < chars.count && chars[j] == "章" {
                book = String(chars[0..<idx])
                chapter = String(chars[idx...])
                break
            }
        }
        idx += 1
    }
    if book.isEmpty {
        book = ["physics": "必修三", "math": "必修一", "chem": "必修一", "bio": "必修一", "geo": "必修一"][subject] ?? "综合"
    }
    return (book, chapter)
}

func groupModulesByBook(_ modules: [ReviewModule]) -> [BookGroup] {
    var books: [String: [String: [ReviewModule]]] = [:]
    var bookOrder: [String] = []
    var chapterOrder: [String: [String]] = [:]
    for m in modules {
        let (book, chapter) = splitBookChapter(m.chapterGroup, subject: m.subject)
        if books[book] == nil { books[book] = [:]; bookOrder.append(book) }
        if books[book]?[chapter] == nil {
            books[book]?[chapter] = []
            chapterOrder[book, default: []].append(chapter)
        }
        books[book]?[chapter]?.append(m)
    }
    return bookOrder.map { book in
        BookGroup(book: book, chapters: (chapterOrder[book] ?? []).map { ch in
            ChapterGroup(name: ch, modules: books[book]?[ch] ?? [])
        })
    }
}
