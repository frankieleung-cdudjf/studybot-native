import Foundation

/// 数据层：优先读 Bundle 内 Resources/phys-data.json（集成线放入，
/// CI 也可从 phys-app/shared/phys-data.json 同步）；文件缺失或解码
/// 失败时回退内置样本（SampleData），保证骨架包可独立运行不崩。
/// 收藏/已学进度存 UserDefaults，支持 JSON 导出/导入合并。
@MainActor
final class DataStore: ObservableObject {
    @Published private(set) var data: PhysData
    /// true = 正在使用内置样本（正式数据未入包），我的页/关于里如实标注
    @Published private(set) var usingSampleData: Bool
    @Published private(set) var favorites: Set<String>
    @Published private(set) var viewed: Set<String>

    private static let favoritesKey = "phys.favorites.v1"
    private static let viewedKey = "phys.viewed.v1"

    init() {
        if let loaded = Self.loadBundledData() {
            data = loaded
            usingSampleData = false
        } else {
            data = SampleData.make()
            usingSampleData = true
        }
        favorites = Set(UserDefaults.standard.stringArray(forKey: Self.favoritesKey) ?? [])
        viewed = Set(UserDefaults.standard.stringArray(forKey: Self.viewedKey) ?? [])
    }

    // MARK: 载入

    private static func loadBundledData() -> PhysData? {
        guard let url = Bundle.main.url(forResource: "phys-data", withExtension: "json"),
              let raw = try? Data(contentsOf: url)
        else { return nil }
        // 正式数据（数据线扁平 schema）优先；骨架嵌套 schema 兼容兜底
        if let rawData = try? JSONDecoder().decode(RawPhysData.self, from: raw),
           !rawData.experiments.isEmpty, !rawData.checkpoints.isEmpty {
            return rawData.mapped()
        }
        guard var decoded = try? JSONDecoder().decode(PhysData.self, from: raw),
              !decoded.experiments.isEmpty || !decoded.books.isEmpty
        else { return nil }
        for bi in decoded.books.indices {
            for ci in decoded.books[bi].chapters.indices {
                for pi in decoded.books[bi].chapters[ci].checkpoints.indices {
                    if decoded.books[bi].chapters[ci].checkpoints[pi].bookTitle.isEmpty {
                        decoded.books[bi].chapters[ci].checkpoints[pi].bookTitle =
                            decoded.books[bi].title
                    }
                    if decoded.books[bi].chapters[ci].checkpoints[pi].chapterTitle.isEmpty {
                        decoded.books[bi].chapters[ci].checkpoints[pi].chapterTitle =
                            decoded.books[bi].chapters[ci].title
                    }
                }
            }
        }
        return decoded
    }

    // MARK: 分类

    var experimentCategories: [String] { orderedCategories(data.experiments.map(\.category)) }
    var modelCategories: [String] { orderedCategories(data.models.map(\.category)) }
    var formulaCategories: [String] { orderedCategories(data.formulas.map(\.category)) }

    /// 按物理大类常用顺序排，未知分类按出现顺序附后
    private func orderedCategories(_ all: [String]) -> [String] {
        // 架构分类：力学/电学/电磁/光学/热学/波动/原子（其余按出现顺序附后）
        let preferred = ["力学", "电学", "电磁", "光学", "热学", "波动",
                         "原子", "近代物理", "天体物理", "运动学", "能量与动量"]
        var seen: [String] = []
        for c in all where !c.isEmpty && !seen.contains(c) { seen.append(c) }
        let head = preferred.filter { seen.contains($0) }
        let tail = seen.filter { !preferred.contains($0) }
        return head + tail
    }

    // MARK: 收藏 / 已学

    func isFavorite(_ key: String) -> Bool { favorites.contains(key) }

    func toggleFavorite(_ key: String) {
        if favorites.contains(key) { favorites.remove(key) } else { favorites.insert(key) }
        persist()
    }

    func markViewed(_ key: String) {
        guard !viewed.contains(key) else { return }
        viewed.insert(key)
        persist()
    }

    private func persist() {
        UserDefaults.standard.set(Array(favorites).sorted(), forKey: Self.favoritesKey)
        UserDefaults.standard.set(Array(viewed).sorted(), forKey: Self.viewedKey)
    }

    var favoriteExperiments: [Experiment] { data.experiments.filter { favorites.contains($0.favoriteKey) } }
    var favoriteModels: [PhysModel] { data.models.filter { favorites.contains($0.favoriteKey) } }
    var favoriteCheckpoints: [Checkpoint] { data.allCheckpoints.filter { favorites.contains($0.favoriteKey) } }
    var favoriteFormulas: [FormulaItem] { data.formulas.filter { favorites.contains($0.favoriteKey) } }

    // MARK: 进度导出 / 导入（合并：并集去重，不覆盖）

    func exportBackup(appearance: String) -> Data? {
        var backup = ProgressBackup()
        backup.exportedAt = ISO8601DateFormatter().string(from: Date())
        backup.favorites = Array(favorites).sorted()
        backup.viewed = Array(viewed).sorted()
        backup.appearance = appearance
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(backup)
    }

    /// 返回合并摘要文案；解码失败返回 nil（调用方报错且不改现有数据）
    func importBackup(_ raw: Data) -> String? {
        guard let backup = try? JSONDecoder().decode(ProgressBackup.self, from: raw)
        else { return nil }
        let beforeFav = favorites.count
        let beforeViewed = viewed.count
        favorites.formUnion(backup.favorites)
        viewed.formUnion(backup.viewed)
        persist()
        return "导入完成：收藏 \(beforeFav) → \(favorites.count) 条，"
            + "已学记录 \(beforeViewed) → \(viewed.count) 条（合并去重，未覆盖现有数据）。"
    }

    // MARK: 全局搜索（实验 / 模型 / 考点 / 公式 / 常数）

    struct SearchResults {
        var experiments: [RawExperiment] = []
        var models: [PhysModel] = []
        var checkpoints: [RawCheckpoint] = []
        var formulas: [FormulaItem] = []
        var constants: [ConstantItem] = []
        var isEmpty: Bool {
            experiments.isEmpty && models.isEmpty && checkpoints.isEmpty
                && formulas.isEmpty && constants.isEmpty
        }
        var total: Int {
            experiments.count + models.count + checkpoints.count
                + formulas.count + constants.count
        }
    }

    func search(_ query: String) -> SearchResults {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return SearchResults() }
        func hit(_ fields: [String]) -> Bool {
            fields.contains { $0.localizedCaseInsensitiveContains(q) }
        }
        var r = SearchResults()
        r.experiments = data.experiments.filter {
            hit([$0.title, $0.category, $0.summary, $0.principle] + $0.tags + $0.apparatus)
        }
        r.models = data.models.filter {
            hit([$0.title, $0.category, $0.summary, $0.principle] + $0.tags + $0.formulas)
        }
        r.checkpoints = data.allCheckpoints.filter {
            hit([$0.title, $0.bookTitle, $0.chapterTitle, $0.core] + $0.tags + $0.formulas)
        }
        r.formulas = data.formulas.filter {
            hit([$0.title, $0.category, $0.expression, $0.meaning] + $0.tags)
        }
        r.constants = data.constants.filter {
            hit([$0.name, $0.symbol, $0.value, $0.note])
        }
        return r
    }
}

// MARK: - 数据线 phys-data.json（扁平 schema）→ 骨架模型映射
//
// 数据线：chapters/checkpoints/experiments/models/formulas/constants
// 扁平表 + focusArea + sceneKind 51 枚举。映射规则：
// - 实验大类按所属章归物理大类（力学/电学/电磁/光学/热学/波动/原子），
//   原 category（课本必做/演示/高考热点）作难度标签；
// - 模型大类由「力学模型」等归并，原始分类保留为标签；
// - focusArea 转中文专区标签，首页四大专区据此聚合；
// - 考点 formulaIds 解析为公式表达式，gaokao 作考法说明。

private struct RawPhysData: Decodable {
    struct RawChapter: Decodable {
        var id: String
        var book: String
        var title: String
        var order: Int?
        var focusArea: String?
    }
    struct RawCheckpoint: Decodable {
        var id: String
        var chapterId: String
        var title: String
        var core: String
        var derivation: String
        var formulaIds: [String]
        var pitfalls: String
        var gaokao: String
        var focusArea: String?
    }
    struct RawExperiment: Decodable {
        var id: String
        var title: String
        var chapterId: String
        var category: String
        var apparatus: [String]
        var purpose: String
        var steps: [String]
        var phenomena: String
        var principles: String
        var errors: String
        var safety: String
        var sceneKind: String
        var examPoints: [String]
        var focusArea: String?
    }
    struct RawModel: Decodable {
        var id: String
        var title: String
        var category: String
        var description: String
        var coreFormulas: [String]
        var sceneKind: String
        var variants: [String]
        var traps: String
        var focusArea: String?
    }
    struct RawFormula: Decodable {
        var id: String
        var name: String
        var expression: String
        var conditions: String
        var variables: String
        var chapterId: String
    }
    struct RawConstant: Decodable {
        var name: String
        var symbol: String
        var value: String
        var unit: String
        var note: String
    }

    var chapters: [RawChapter]
    var checkpoints: [Checkpoint]
    var experiments: [Experiment]
    var models: [RawModel]
    var formulas: [RawFormula]
    var constants: [RawConstant]

    private func focusTag(_ focusArea: String?) -> [String] {
        switch focusArea {
        case "electric": return ["电学双层"]
        case "magneticComposite": return ["复合场"]
        case "motionOrbit": return ["天体圆周"]
        case "wavePendulum": return ["波动单摆"]
        default: return []
        }
    }

    private func chapterCategory(_ chapterId: String) -> String {
        switch chapterId {
        case "b3c1", "b3c2", "b3c3", "b3c5": return "电学"
        case "b3c4", "x2c1", "x2c2", "x2c3", "x2c4", "x2c5": return "电磁"
        case "x1c2", "x1c3": return "波动"
        case "x1c4": return "光学"
        case "x3c1", "x3c2", "x3c3": return "热学"
        case "x3c4", "x3c5": return "原子"
        default: return "力学"
        }
    }

    private func modelCategory(_ raw: String) -> String {
        if raw.contains("电路") || raw.contains("电场")
            || raw.contains("交流") { return "电学" }
        if raw.contains("磁场") || raw.contains("感应")
            || raw.contains("复合场") || raw.contains("电磁") {
            return "电磁"
        }
        if raw.contains("波动") || raw.contains("振动") { return "波动" }
        if raw.contains("光学") { return "光学" }
        if raw.contains("热学") { return "热学" }
        if raw.contains("原子") { return "原子" }
        return "力学"
    }

    func mapped() -> PhysData {
        var data = PhysData()
        let chapterById = Dictionary(uniqueKeysWithValues:
            chapters.map { ($0.id, $0) })
        let formulaById = Dictionary(uniqueKeysWithValues:
            formulas.map { ($0.id, $0) })

        // 册 → 章 → 考点（按章节出现顺序分组）
        var bookOrder: [String] = []
        var chaptersByBook: [String: [RawChapter]] = [:]
        for chapter in chapters {
            if chaptersByBook[chapter.book] == nil {
                bookOrder.append(chapter.book)
            }
            chaptersByBook[chapter.book, default: []].append(chapter)
        }
        let subtitles = ["必修第一册": "运动与力", "必修第二册": "抛体 · 圆周 · 天体 · 能量",
                         "必修第三册": "静电场 · 电路 · 电磁初步",
                         "选择性必修第一册": "动量 · 振动 · 波 · 光",
                         "选择性必修第二册": "磁场 · 感应 · 交流 · 传感器",
                         "选择性必修第三册": "分子 · 气体 · 热力学 · 原子"]
        data.books = bookOrder.map { book in
            var physBook = PhysBook(id: book, title: book)
            physBook.subtitle = subtitles[book] ?? ""
            physBook.chapters = (chaptersByBook[book] ?? []).map { chapter in
                var physChapter = PhysChapter(id: chapter.id,
                                              title: chapter.title)
                physChapter.checkpoints = checkpoints
                    .filter { $0.chapterId == chapter.id }
                    .map { cp in
                        var item = Checkpoint(id: cp.id, title: cp.title)
                        item.bookTitle = book
                        item.chapterTitle = chapter.title
                        item.core = cp.core
                        item.derivation = cp.derivation
                        item.formulas = cp.formulaIds.compactMap {
                            formulaById[$0]?.expression
                        }
                        item.exampleNote = cp.gaokao
                        item.pitfalls = cp.pitfalls.isEmpty
                            ? [] : [cp.pitfalls]
                        item.tags = focusTag(cp.focusArea) + [chapter.title]
                        return item
                    }
                return physChapter
            }
            return physBook
        }

        data.experiments = experiments.map { raw in
            var item = Experiment(id: raw.id, title: raw.title)
            item.category = chapterCategory(raw.chapterId)
            item.difficulty = raw.category
            item.summary = raw.purpose
            item.sceneKind = raw.sceneKind
            item.apparatus = raw.apparatus
            item.steps = raw.steps
            item.phenomena = raw.phenomena.isEmpty ? [] : [raw.phenomena]
            item.principle = raw.principles
            item.errors = [raw.errors,
                           raw.safety.isEmpty ? "" : "安全：\(raw.safety)"]
                .filter { !$0.isEmpty }
            item.examPoints = raw.examPoints
            item.tags = focusTag(raw.focusArea)
                + [chapterById[raw.chapterId]?.title ?? ""]
                    .filter { !$0.isEmpty }
            return item
        }

        data.models = models.map { raw in
            var item = PhysModel(id: raw.id, title: raw.title)
            item.category = modelCategory(raw.category)
            item.summary = raw.description
            item.sceneKind = raw.sceneKind
            item.principle = raw.description
            item.formulas = raw.coreFormulas
            item.keyPoints = raw.variants
            item.pitfalls = raw.traps.isEmpty ? [] : [raw.traps]
            item.tags = focusTag(raw.focusArea) + [raw.category]
            return item
        }

        data.formulas = formulas.map { raw in
            var item = FormulaItem(id: raw.id, title: raw.name)
            item.category = chapterCategory(raw.chapterId)
            item.expression = raw.expression
            item.meaning = raw.conditions
            item.variables = raw.variables.isEmpty ? [] : [raw.variables]
            item.conditions = raw.conditions
            item.tags = [chapterById[raw.chapterId]?.title ?? ""]
                .filter { !$0.isEmpty }
            return item
        }

        data.constants = constants.map { raw in
            var item = ConstantItem(id: "\(raw.symbol)-\(raw.name)",
                                    name: raw.name)
            item.symbol = raw.symbol
            item.value = raw.value
            item.unit = raw.unit
            item.note = raw.note
            return item
        }
        return data
    }
}
