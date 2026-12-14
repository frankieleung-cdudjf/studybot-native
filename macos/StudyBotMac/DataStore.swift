// StudyBot Mac — 数据加载（全部离线 Bundle JSON，后台解码，界面动态计数）

import Foundation
import SwiftUI

@MainActor
final class DataStore: ObservableObject {
    @Published var catalog: CatalogData?
    @Published var formulas: [FormulaItem] = []
    @Published var manifest: QuestionManifest?
    @Published var packs: [LoadedPack] = []          // 15 个 exercise-packs + 向量库
    @Published var demos: [DemoEntry] = []
    @Published var isLoading = true
    @Published var loadErrors: [String] = []
    @Published var viewedIds: Set<String> = []
    @Published var favoriteIds: Set<String> = []

    private let viewedKey = "mac.viewedQuestionIds"
    private let favoriteKey = "mac.favoriteQuestionIds"

    init() {
        viewedIds = Set(UserDefaults.standard.stringArray(forKey: viewedKey) ?? [])
        favoriteIds = Set(UserDefaults.standard.stringArray(forKey: favoriteKey) ?? [])
        Task { await load() }
    }

    // MARK: 统计（全部由实测数据计算，不写死）
    var totalQuestions: Int { packs.reduce(0) { $0 + $1.questions.count } }
    var packQuestions: Int { packs.filter { $0.id != "vector-bank" }.reduce(0) { $0 + $1.questions.count } }
    var vectorQuestions: Int { packs.first { $0.id == "vector-bank" }?.questions.count ?? 0 }
    var moduleCount: Int { catalog?.modules.count ?? 0 }
    var pointCount: Int { catalog?.modules.reduce(0) { $0 + $1.points.count } ?? 0 }

    func subjectBreakdown() -> [(subject: String, count: Int)] {
        var map: [String: Int] = [:]
        for pack in packs {
            for q in pack.questions { map[q.subject, default: 0] += 1 }
        }
        return map.map { (subject: $0.key, count: $0.value) }.sorted { $0.count > $1.count }
    }

    func typeBreakdown() -> [(type: String, count: Int)] {
        var map: [String: Int] = [:]
        for pack in packs {
            for q in pack.questions { map[q.type, default: 0] += 1 }
        }
        return map.map { (type: $0.key, count: $0.value) }.sorted { $0.count > $1.count }
    }

    func searchQuestions(_ keyword: String, limit: Int = 200) -> [PackQuestion] {
        let k = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !k.isEmpty else { return [] }
        var out: [PackQuestion] = []
        for pack in packs {
            for q in pack.questions {
                if q.stem.localizedCaseInsensitiveContains(k)
                    || q.chapter.localizedCaseInsensitiveContains(k)
                    || q.id.localizedCaseInsensitiveContains(k) {
                    out.append(q)
                    if out.count >= limit { return out }
                }
            }
        }
        return out
    }

    // MARK: 已看 / 收藏（本地持久化）
    func markViewed(_ id: String) {
        guard !viewedIds.contains(id) else { return }
        viewedIds.insert(id)
        UserDefaults.standard.set(Array(viewedIds), forKey: viewedKey)
    }

    func toggleFavorite(_ id: String) {
        if favoriteIds.contains(id) { favoriteIds.remove(id) } else { favoriteIds.insert(id) }
        UserDefaults.standard.set(Array(favoriteIds), forKey: favoriteKey)
    }

    // MARK: 加载
    private func load() async {
        let result = await Task.detached(priority: .userInitiated) { () -> LoadResult in
            var errors: [String] = []
            let catalog = Self.decode(CatalogData.self, resource: "review-catalog", errors: &errors)
            let formulaFile = Self.decode(FormulaFile.self, resource: "formulas", errors: &errors)
            let manifest = Self.decode(QuestionManifest.self, resource: "question-manifest", errors: &errors)

            var packs: [LoadedPack] = []
            if let manifest {
                // 内置向量库 119 道
                for meta in manifest.builtin {
                    let qs = Self.decode([PackQuestion].self, resource: meta.id, errors: &errors) ?? []
                    packs.append(LoadedPack(meta: meta, questions: qs))
                }
                // 15 个题库包 8996 道：Mac 版全部随包离线，不再走下载
                for meta in manifest.downloadable {
                    let qs = Self.decode([PackQuestion].self, resource: meta.id,
                                         subdirectory: "exercise-packs", errors: &errors) ?? []
                    if let expected = meta.count, qs.count != expected {
                        errors.append("\(meta.id)：清单 \(expected) 道，实测 \(qs.count) 道")
                    }
                    packs.append(LoadedPack(meta: meta, questions: qs))
                }
            }

            var demos: [DemoEntry] = []
            for name in Self.demoPackNames() {
                if let list = Self.decode([DemoEntry].self, resource: name,
                                          subdirectory: "demo-packs", errors: &errors) {
                    demos.append(contentsOf: list)
                }
            }
            return LoadResult(catalog: catalog, formulas: formulaFile?.formulas ?? [],
                              manifest: manifest, packs: packs, demos: demos, errors: errors)
        }.value

        catalog = result.catalog
        formulas = result.formulas
        manifest = result.manifest
        packs = result.packs
        demos = result.demos
        loadErrors = result.errors
        isLoading = false
    }

    private struct LoadResult {
        var catalog: CatalogData?
        var formulas: [FormulaItem]
        var manifest: QuestionManifest?
        var packs: [LoadedPack]
        var demos: [DemoEntry]
        var errors: [String]
    }

    private nonisolated static func demoPackNames() -> [String] {
        if let dir = Bundle.main.url(forResource: "demo-packs", withExtension: nil),
           let files = try? FileManager.default.contentsOfDirectory(atPath: dir.path) {
            return files.filter { $0.hasSuffix(".json") }
                .map { String($0.dropLast(5)) }.sorted()
        }
        return []
    }

    private nonisolated static func resourceURL(_ name: String, subdirectory: String?) -> URL? {
        if let url = Bundle.main.url(forResource: name, withExtension: "json",
                                     subdirectory: subdirectory) {
            return url
        }
        // 兜底：递归在 Bundle 资源目录里找同名文件（folder reference 层级差异时仍可达）
        guard let root = Bundle.main.resourceURL,
              let walker = FileManager.default.enumerator(at: root,
                                                          includingPropertiesForKeys: nil) else {
            return nil
        }
        for case let url as URL in walker where url.lastPathComponent == "\(name).json" {
            return url
        }
        return nil
    }

    private nonisolated static func decode<T: Decodable>(_ type: T.Type, resource: String,
                                                         subdirectory: String? = nil,
                                                         errors: inout [String]) -> T? {
        guard let url = resourceURL(resource, subdirectory: subdirectory) else {
            errors.append("\(resource).json：Bundle 内未找到")
            return nil
        }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            errors.append("\(resource).json：解析失败 \(error.localizedDescription)")
            return nil
        }
    }
}
