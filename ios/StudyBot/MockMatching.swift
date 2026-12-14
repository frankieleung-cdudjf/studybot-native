// StudyBot v9.2 Lane D — 模拟卷库：结构化模拟卷加载 + 考点匹配池接入
// 数据源：shared-data/mock-papers/index.json（总索引）+ mock-papers/*.json（题级数据，
// 与 papers-structured/*.json 完全同一套 StructuredPaperFile schema，复用现有模型）。
// 试卷 PDF 走按需下载，不塞进包；结构化题级数据随包内置。
// 只有结构化拆成题级数据的模拟卷进匹配池，仅有 PDF 的不算。

import Foundation

/// mock-papers/index.json 的单套卷条目（仅做索引与来源追溯，不直接参与匹配）。
struct MockPaperIndexEntry: Decodable {
    var id: String
    var title: String?
    var year: Int
    var province: String
    var grade: String?
    var subject: String
    var examType: String?
    var duration: Int?
    var totalScore: Double?
    var questionCount: Int?
    var structuredFile: String?
    var note: String?
    var paperFile: MockPaperFile?
    var answerFile: MockPaperFile?
}

struct MockPaperFile: Decodable {
    var filename: String?
    var url: String?
    var sourceUrl: String?
    var sourceName: String?
    var credibility: String?
}

struct MockPaperIndex: Decodable {
    var version: Int?
    var totals: MockPaperTotals?
    var perSubject: [String: MockSubjectCount]?
    var papers: [MockPaperIndexEntry]
}

struct MockPaperTotals: Decodable {
    var papers: Int?
    var structuredPapers: Int?
    var structuredQuestions: Int?
    var directPdfUrls: Int?
}

struct MockSubjectCount: Decodable {
    var papers: Int?
    var structured: Int?
}

enum MockMatching {
    // v10：索引只解析一次（此前 loadMockPapers 与预览映射各解析一遍）
    private static var cachedIndexEntries: [MockPaperIndexEntry]?
    private static let cacheLock = NSLock()
    /// mock-papers/index.json 的全部索引条目（预览映射要用 paperFile/answerFile
    /// 的 filename 与 sourceUrl 把 papers-index 条目对到结构化套卷）。
    static func loadMockIndexEntries() -> [MockPaperIndexEntry] {
        cacheLock.lock(); defer { cacheLock.unlock() }
        if let cachedIndexEntries { return cachedIndexEntries }
        guard let url = Bundle.main.url(forResource: "index", withExtension: "json", subdirectory: "mock-papers"),
              let data = try? Data(contentsOf: url),
              let index = try? JSONDecoder().decode(MockPaperIndex.self, from: data) else { return [] }
        cachedIndexEntries = index.papers
        return index.papers
    }

    /// 按 mock-papers/index.json 的索引加载已结构化的模拟卷（仅随包内置的文件能读到）。
    static func loadMockPapers() -> [StructuredPaperFile] {
        var out: [StructuredPaperFile] = []
        for entry in loadMockIndexEntries() {
            guard let file = entry.structuredFile else { continue }
            let name = (file as NSString).deletingPathExtension
            guard let paperURL = Bundle.main.url(forResource: name, withExtension: "json", subdirectory: "mock-papers"),
                  let paperData = try? Data(contentsOf: paperURL),
                  let sp = try? JSONDecoder().decode(StructuredPaperFile.self, from: paperData) else { continue }
            out.append(sp)
        }
        return out.sorted { $0.paper.year > $1.paper.year }
    }

    /// 模拟卷可匹配题数（按科目汇总，供界面动态计数）。
    static func questionCountBySubject(_ mockPapers: [StructuredPaperFile]) -> [String: Int] {
        var counts: [String: Int] = [:]
        for sp in mockPapers {
            counts[sp.paper.subject, default: 0] += sp.questions.count
        }
        return counts
    }
}
