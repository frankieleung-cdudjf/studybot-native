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
              let raw = try? Data(contentsOf: url),
              var decoded = try? JSONDecoder().decode(PhysData.self, from: raw),
              !decoded.experiments.isEmpty || !decoded.books.isEmpty
        else { return nil }
        // 回填考点所属册/章（数据文件可省略 bookTitle/chapterTitle）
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
        var experiments: [Experiment] = []
        var models: [PhysModel] = []
        var checkpoints: [Checkpoint] = []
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
