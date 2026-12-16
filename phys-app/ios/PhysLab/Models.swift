import Foundation

// MARK: - 数据模型（phys-data.json 的解码结构）
//
// 数据文件由集成线放入 PhysLab/Resources/phys-data.json（或 CI 从
// phys-app/shared/phys-data.json 同步），结构见 phys-app/ios/README.md。
// 解码一律宽容：缺字段给默认值、未知字段忽略，数据不全也不崩，
// 缺失/解码失败时 DataStore 回退内置样本（SampleData.swift）。
// 所有条目 Hashable，可直接作 NavigationStack 的 navigationDestination 值。

/// 顶层数据包
struct PhysData: Codable {
    var version: Int = 1
    var experiments: [Experiment] = []
    var models: [PhysModel] = []
    var books: [PhysBook] = []
    var formulas: [FormulaItem] = []
    var constants: [ConstantItem] = []

    enum CodingKeys: String, CodingKey {
        case version, experiments, models, books, formulas, constants
    }
    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = c.decodeOrDefault(.version, 1)
        experiments = c.decodeOrDefault(.experiments, [])
        models = c.decodeOrDefault(.models, [])
        books = c.decodeOrDefault(.books, [])
        formulas = c.decodeOrDefault(.formulas, [])
        constants = c.decodeOrDefault(.constants, [])
    }

    /// 全部考点拍平（册/章信息已在载入时回填到考点自身）
    var allCheckpoints: [Checkpoint] {
        books.flatMap { $0.chapters.flatMap { $0.checkpoints } }
    }
}

/// 实验条目：器材/步骤/现象/原理/误差/考场要点 + 3D 场景标识
struct Experiment: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var category: String = "力学"
    var summary: String = ""
    /// 3D 场景标识，取值见 PhysSceneKind（pendulum/projectile/incline/
    /// circuit/wave/field/orbit/generic），未知值回退 generic。
    var sceneKind: String = "generic"
    var apparatus: [String] = []
    var steps: [String] = []
    var phenomena: [String] = []
    var principle: String = ""
    var errors: [String] = []
    /// 考场解析要点（集成线可扩为结构化解析，见 PhysExamAnalysisSectionView）
    var examPoints: [String] = []
    /// 关联例题 id（例题线数据接入后按 id 取题，见 PhysExampleSectionView）
    var exampleIds: [String] = []
    var tags: [String] = []
    var difficulty: String = ""
    var durationMinutes: Int = 0

    enum CodingKeys: String, CodingKey {
        case id, title, category, summary, sceneKind, apparatus, steps,
             phenomena, principle, errors, examPoints, exampleIds, tags,
             difficulty, durationMinutes
    }
    init(id: String, title: String) { self.id = id; self.title = title }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.decodeOrDefault(.id, UUID().uuidString)
        title = c.decodeOrDefault(.title, "未命名实验")
        category = c.decodeOrDefault(.category, "力学")
        summary = c.decodeOrDefault(.summary, "")
        sceneKind = c.decodeOrDefault(.sceneKind, "generic")
        apparatus = c.decodeOrDefault(.apparatus, [])
        steps = c.decodeOrDefault(.steps, [])
        phenomena = c.decodeOrDefault(.phenomena, [])
        principle = c.decodeOrDefault(.principle, "")
        errors = c.decodeOrDefault(.errors, [])
        examPoints = c.decodeOrDefault(.examPoints, [])
        exampleIds = c.decodeOrDefault(.exampleIds, [])
        tags = c.decodeOrDefault(.tags, [])
        difficulty = c.decodeOrDefault(.difficulty, "")
        durationMinutes = c.decodeOrDefault(.durationMinutes, 0)
    }

    var favoriteKey: String { "exp:" + id }
}

/// 物理模型条目：理想化模型/典型情景，可调参 3D 演示
struct PhysModel: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var category: String = "力学"
    var summary: String = ""
    var sceneKind: String = "generic"
    var principle: String = ""
    /// 核心公式（文本式，如 "T = 2π√(L/g)"）
    var formulas: [String] = []
    var keyPoints: [String] = []
    var pitfalls: [String] = []
    var exampleIds: [String] = []
    var tags: [String] = []

    enum CodingKeys: String, CodingKey {
        case id, title, category, summary, sceneKind, principle, formulas,
             keyPoints, pitfalls, exampleIds, tags
    }
    init(id: String, title: String) { self.id = id; self.title = title }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.decodeOrDefault(.id, UUID().uuidString)
        title = c.decodeOrDefault(.title, "未命名模型")
        category = c.decodeOrDefault(.category, "力学")
        summary = c.decodeOrDefault(.summary, "")
        sceneKind = c.decodeOrDefault(.sceneKind, "generic")
        principle = c.decodeOrDefault(.principle, "")
        formulas = c.decodeOrDefault(.formulas, [])
        keyPoints = c.decodeOrDefault(.keyPoints, [])
        pitfalls = c.decodeOrDefault(.pitfalls, [])
        exampleIds = c.decodeOrDefault(.exampleIds, [])
        tags = c.decodeOrDefault(.tags, [])
    }

    var favoriteKey: String { "model:" + id }
}

/// 册 → 章 → 考点
struct PhysBook: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var subtitle: String = ""
    var chapters: [PhysChapter] = []

    enum CodingKeys: String, CodingKey { case id, title, subtitle, chapters }
    init(id: String, title: String) { self.id = id; self.title = title }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.decodeOrDefault(.id, UUID().uuidString)
        title = c.decodeOrDefault(.title, "未命名册")
        subtitle = c.decodeOrDefault(.subtitle, "")
        chapters = c.decodeOrDefault(.chapters, [])
    }

    var checkpointCount: Int { chapters.reduce(0) { $0 + $1.checkpoints.count } }
}

struct PhysChapter: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var checkpoints: [Checkpoint] = []

    enum CodingKeys: String, CodingKey { case id, title, checkpoints }
    init(id: String, title: String) { self.id = id; self.title = title }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.decodeOrDefault(.id, UUID().uuidString)
        title = c.decodeOrDefault(.title, "未命名章")
        checkpoints = c.decodeOrDefault(.checkpoints, [])
    }
}

/// 考点五段式：核心结论 / 推导过程 / 公式 / 例题 / 易错提醒。
/// bookTitle/chapterTitle 自带上下文，详情页可独立导航；
/// 数据文件里可省略，DataStore 载入时按所属册章回填。
struct Checkpoint: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var bookTitle: String = ""
    var chapterTitle: String = ""
    var core: String = ""
    var derivation: String = ""
    var formulas: [String] = []
    /// 例题说明/例题 id 列表（例题线接入后按 exampleIds 取题）
    var exampleNote: String = ""
    var exampleIds: [String] = []
    var pitfalls: [String] = []
    var tags: [String] = []

    enum CodingKeys: String, CodingKey {
        case id, title, bookTitle, chapterTitle, core, derivation, formulas,
             exampleNote, exampleIds, pitfalls, tags
    }
    init(id: String, title: String) { self.id = id; self.title = title }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.decodeOrDefault(.id, UUID().uuidString)
        title = c.decodeOrDefault(.title, "未命名考点")
        bookTitle = c.decodeOrDefault(.bookTitle, "")
        chapterTitle = c.decodeOrDefault(.chapterTitle, "")
        core = c.decodeOrDefault(.core, "")
        derivation = c.decodeOrDefault(.derivation, "")
        formulas = c.decodeOrDefault(.formulas, [])
        exampleNote = c.decodeOrDefault(.exampleNote, "")
        exampleIds = c.decodeOrDefault(.exampleIds, [])
        pitfalls = c.decodeOrDefault(.pitfalls, [])
        tags = c.decodeOrDefault(.tags, [])
    }

    var favoriteKey: String { "cp:" + id }
}

/// 公式条目（公式页 + 全局搜索）
struct FormulaItem: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var category: String = "力学"
    var expression: String = ""
    var meaning: String = ""
    var variables: [String] = []
    var conditions: String = ""
    var tags: [String] = []

    enum CodingKeys: String, CodingKey {
        case id, title, category, expression, meaning, variables, conditions, tags
    }
    init(id: String, title: String) { self.id = id; self.title = title }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.decodeOrDefault(.id, UUID().uuidString)
        title = c.decodeOrDefault(.title, "未命名公式")
        category = c.decodeOrDefault(.category, "力学")
        expression = c.decodeOrDefault(.expression, "")
        meaning = c.decodeOrDefault(.meaning, "")
        variables = c.decodeOrDefault(.variables, [])
        conditions = c.decodeOrDefault(.conditions, "")
        tags = c.decodeOrDefault(.tags, [])
    }

    var favoriteKey: String { "formula:" + id }
}

/// 物理常数条目（常数页 + 全局搜索）
struct ConstantItem: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var symbol: String = ""
    var value: String = ""
    var unit: String = ""
    var note: String = ""

    enum CodingKeys: String, CodingKey { case id, name, symbol, value, unit, note }
    init(id: String, name: String) { self.id = id; self.name = name }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.decodeOrDefault(.id, UUID().uuidString)
        name = c.decodeOrDefault(.name, "未命名常数")
        symbol = c.decodeOrDefault(.symbol, "")
        value = c.decodeOrDefault(.value, "")
        unit = c.decodeOrDefault(.unit, "")
        note = c.decodeOrDefault(.note, "")
    }
}

// MARK: - 宽容解码小工具

extension KeyedDecodingContainer {
    /// 缺键/类型不符时回退默认值，单条坏数据不拖垮整包
    func decodeOrDefault<T: Decodable>(_ key: Key, _ fallback: T) -> T {
        (try? decodeIfPresent(T.self, forKey: key)) ?? nil ?? fallback
    }
}

// MARK: - 进度备份（JSON 导出/导入）

/// 我的页导出/导入的进度包：收藏 + 已学记录 + 外观。
/// 导入默认合并（并集去重），不覆盖现有数据。
struct ProgressBackup: Codable {
    var version: Int = 1
    var exportedAt: String = ""
    var favorites: [String] = []
    var viewed: [String] = []
    var appearance: String = AppearanceMode.system.rawValue

    enum CodingKeys: String, CodingKey {
        case version, exportedAt, favorites, viewed, appearance
    }
    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = c.decodeOrDefault(.version, 1)
        exportedAt = c.decodeOrDefault(.exportedAt, "")
        favorites = c.decodeOrDefault(.favorites, [])
        viewed = c.decodeOrDefault(.viewed, [])
        appearance = c.decodeOrDefault(.appearance, AppearanceMode.system.rawValue)
    }
}
