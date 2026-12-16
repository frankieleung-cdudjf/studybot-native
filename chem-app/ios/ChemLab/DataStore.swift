import Foundation
import SwiftUI

/// 全局数据与收藏状态。数据来自打包的 chem-data.json（源文件 chem-app/shared/chem-data.json）。
@MainActor
final class DataStore: ObservableObject {
    @Published private(set) var data = ChemData()
    @Published private(set) var loadError: String?

    @Published private(set) var favCompounds: Set<String> = []
    @Published private(set) var favExperiments: Set<String> = []
    @Published private(set) var favReactions: Set<String> = []
    @Published private(set) var favFormulas: Set<String> = []
    @Published private(set) var favTopics: Set<String> = []

    private enum Keys {
        static let compounds = "chem.fav.compounds"
        static let experiments = "chem.fav.experiments"
        static let reactions = "chem.fav.reactions"
        static let formulas = "chem.fav.formulas"
        static let topics = "chem.fav.topics"
    }

    init() {
        loadData()
        favCompounds = Self.readSet(Keys.compounds)
        favExperiments = Self.readSet(Keys.experiments)
        favReactions = Self.readSet(Keys.reactions)
        favFormulas = Self.readSet(Keys.formulas)
        favTopics = Self.readSet(Keys.topics)
    }

    private func loadData() {
        guard let url = Bundle.main.url(forResource: "chem-data", withExtension: "json") else {
            loadError = "数据文件 chem-data.json 未打包进 App。"
            return
        }
        do {
            let raw = try Data(contentsOf: url)
            data = try JSONDecoder().decode(ChemData.self, from: raw)
        } catch {
            loadError = "数据文件解析失败：\(error.localizedDescription)"
        }
    }

    // MARK: 元素（真数据优先，不足 118 时用内置表补齐）

    var elements: [ElementItem] {
        let fromData = data.elements.filter { $0.z >= 1 && $0.z <= 118 && !$0.symbol.isEmpty }
        if fromData.count >= 118 {
            return fromData.sorted { $0.z < $1.z }
        }
        var byZ: [Int: ElementItem] = [:]
        for e in BuiltinElements.all { byZ[e.z] = e }
        for e in fromData {
            // 真数据字段为空时保留内置值，避免详情页空白
            let base = byZ[e.z]
            byZ[e.z] = ElementItem(
                z: e.z,
                symbol: e.symbol,
                name: e.name.isEmpty ? (base?.name ?? "") : e.name,
                english: e.english,
                mass: e.mass > 0 ? e.mass : (base?.mass ?? 0),
                group: e.group > 0 ? e.group : (base?.group ?? 0),
                period: e.period > 0 ? e.period : (base?.period ?? 0),
                category: e.category.isEmpty ? (base?.category ?? "") : e.category,
                electronConfig: e.electronConfig.isEmpty ? (base?.electronConfig ?? "") : e.electronConfig,
                properties: e.properties)
            byZ[e.z]?.valenceElectrons = e.valenceElectrons
            byZ[e.z]?.massText = e.massText
            byZ[e.z]?.valenceConfig = e.valenceConfig
            byZ[e.z]?.shellConfig = e.shellConfig
        }
        return byZ.values.sorted { $0.z < $1.z }
    }

    lazy var formulaParser = FormulaParser(elements: elements)

    // MARK: 收藏

    var favoriteCount: Int {
        favCompounds.count + favExperiments.count + favReactions.count
            + favFormulas.count + favTopics.count
    }

    func isFavCompound(_ id: String) -> Bool { favCompounds.contains(id) }
    func isFavExperiment(_ id: String) -> Bool { favExperiments.contains(id) }
    func isFavReaction(_ id: String) -> Bool { favReactions.contains(id) }
    func isFavFormula(_ id: String) -> Bool { favFormulas.contains(id) }
    func isFavTopic(_ id: String) -> Bool { favTopics.contains(id) }

    func toggleCompound(_ id: String) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
            if favCompounds.contains(id) { favCompounds.remove(id) }
            else { favCompounds.insert(id) }
        }
        Self.writeSet(favCompounds, key: Keys.compounds)
    }

    func toggleExperiment(_ id: String) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
            if favExperiments.contains(id) { favExperiments.remove(id) }
            else { favExperiments.insert(id) }
        }
        Self.writeSet(favExperiments, key: Keys.experiments)
    }

    func toggleReaction(_ id: String) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
            if favReactions.contains(id) { favReactions.remove(id) }
            else { favReactions.insert(id) }
        }
        Self.writeSet(favReactions, key: Keys.reactions)
    }

    func toggleFormula(_ id: String) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
            if favFormulas.contains(id) { favFormulas.remove(id) }
            else { favFormulas.insert(id) }
        }
        Self.writeSet(favFormulas, key: Keys.formulas)
    }

    func toggleTopic(_ id: String) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
            if favTopics.contains(id) { favTopics.remove(id) }
            else { favTopics.insert(id) }
        }
        Self.writeSet(favTopics, key: Keys.topics)
    }

    /// JSON 备份导入：合并取并集，覆盖则整体替换（导入前已校验）
    func applyFavorites(_ favorites: ProgressBackup.Favorites, merge: Bool) {
        if merge {
            favCompounds.formUnion(favorites.compounds)
            favExperiments.formUnion(favorites.experiments)
            favReactions.formUnion(favorites.reactions)
            favFormulas.formUnion(favorites.formulas)
            favTopics.formUnion(favorites.topics)
        } else {
            favCompounds = Set(favorites.compounds)
            favExperiments = Set(favorites.experiments)
            favReactions = Set(favorites.reactions)
            favFormulas = Set(favorites.formulas)
            favTopics = Set(favorites.topics)
        }
        Self.writeSet(favCompounds, key: Keys.compounds)
        Self.writeSet(favExperiments, key: Keys.experiments)
        Self.writeSet(favReactions, key: Keys.reactions)
        Self.writeSet(favFormulas, key: Keys.formulas)
        Self.writeSet(favTopics, key: Keys.topics)
    }

    private static func readSet(_ key: String) -> Set<String> {
        guard let raw = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([String].self, from: raw)
        else { return [] }
        return Set(list)
    }

    private static func writeSet(_ set: Set<String>, key: String) {
        if let raw = try? JSONEncoder().encode(Array(set).sorted()) {
            UserDefaults.standard.set(raw, forKey: key)
        }
    }

    // MARK: 分类（按数据动态生成，常用分类优先排前）

    nonisolated static func categories<T>(of items: [T], preferred: [String],
                              key: (T) -> String) -> [String] {
        var seen: [String] = []
        for item in items {
            let c = key(item).trimmingCharacters(in: .whitespaces)
            if !c.isEmpty && !seen.contains(c) { seen.append(c) }
        }
        let head = preferred.filter { seen.contains($0) }
        let tail = seen.filter { !preferred.contains($0) }
        return ["全部"] + head + tail
    }

    // MARK: 搜索匹配（大小写/下标不敏感）

    nonisolated static func matches(_ query: String, in fields: [String]) -> Bool {
        let q = normalize(query)
        if q.isEmpty { return true }
        return fields.contains { normalize($0).contains(q) }
    }

    nonisolated static func normalize(_ s: String) -> String {
        // 剥离横杠分数标记，搜 "mM" 或分子分母文本都能命中 \frac{m}{M}
        let stripped = s.replacingOccurrences(of: "\\frac", with: "")
            .replacingOccurrences(of: "{", with: "")
            .replacingOccurrences(of: "}", with: "")
        return FormulaParser.normalize(stripped).lowercased()
    }
}
