// StudyBot v9.52 Lane F — 设置「备份与恢复」JSON 导出 / 导入（iOS）。
// 跨端 schema v1（与安卓 data/Backup.kt 字段、canonical 校验串完全一致）：
// 顶层 {format, schemaVersion, exportedAt, appVersion, platform, notice, summary, data, checksum}
// checksum = "sha256:" + SHA-256(canonical(data))，canonical 为固定字段序、
// 无空白、字符串最小转义的确定性序列化（双端同一算法，跨端导入可校验）。
//
// 安全红线：白名单字段逐项构造，绝不整包 dump UserDefaults；
// API Key / 密码 / 验证码永不进备份（photoSolveApiKey 不读取、不写入，
// 导入文件里即使混入同名字段也会被白名单解码忽略、绝不落盘）。
// 合并（默认，用户 2026-12-12 14:45 定案「合并去重，取最大值」）：
// 集合并集去重、数值取 max、时间戳取较新、同 id 记录合并字段；覆盖为备选，
// 覆盖前自动生成当前数据备份文件。导入先全量校验（格式/版本/checksum/
// 摘要条数/字段合法性）通过才写入，写入异常回滚到导入前快照。

import Foundation
import CryptoKit

// MARK: - 跨端备份模型（白名单）

struct BackupGeneratedSet: Codable, Equatable {
    var id: String = ""
    var name: String = ""
    var questionIds: [String] = []
    var count: Int = 0
    var createdAtEpochMs: Int64 = 0
    var filename: String = ""
    enum CodingKeys: String, CodingKey { case id, name, questionIds, count, createdAtEpochMs, filename }
    init() {}
    init(id: String, name: String, questionIds: [String], count: Int, createdAtEpochMs: Int64, filename: String) {
        self.id = id; self.name = name; self.questionIds = questionIds
        self.count = count; self.createdAtEpochMs = createdAtEpochMs; self.filename = filename
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        questionIds = try c.decodeIfPresent([String].self, forKey: .questionIds) ?? []
        count = try c.decodeIfPresent(Int.self, forKey: .count) ?? questionIds.count
        createdAtEpochMs = try c.decodeIfPresent(Int64.self, forKey: .createdAtEpochMs) ?? 0
        filename = try c.decodeIfPresent(String.self, forKey: .filename) ?? ""
    }
}

struct BackupTextbook: Codable, Equatable {
    var id: String = ""
    var name: String = ""
    var filename: String = ""
    var size: Int64 = 0
    var importedAtEpochMs: Int64 = 0
    enum CodingKeys: String, CodingKey { case id, name, filename, size, importedAtEpochMs }
    init() {}
    init(id: String, name: String, filename: String, size: Int64, importedAtEpochMs: Int64) {
        self.id = id; self.name = name; self.filename = filename
        self.size = size; self.importedAtEpochMs = importedAtEpochMs
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        filename = try c.decodeIfPresent(String.self, forKey: .filename) ?? ""
        size = try c.decodeIfPresent(Int64.self, forKey: .size) ?? 0
        importedAtEpochMs = try c.decodeIfPresent(Int64.self, forKey: .importedAtEpochMs) ?? 0
    }
}

struct BackupDownload: Codable, Equatable {
    var id: String = ""
    var title: String = ""
    var group: String = ""
    var filename: String = ""
    var size: Int64 = 0
    var downloadedAtEpochMs: Int64 = 0
    enum CodingKeys: String, CodingKey { case id, title, group, filename, size, downloadedAtEpochMs }
    init() {}
    init(id: String, title: String, group: String, filename: String, size: Int64, downloadedAtEpochMs: Int64) {
        self.id = id; self.title = title; self.group = group; self.filename = filename
        self.size = size; self.downloadedAtEpochMs = downloadedAtEpochMs
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        group = try c.decodeIfPresent(String.self, forKey: .group) ?? ""
        filename = try c.decodeIfPresent(String.self, forKey: .filename) ?? ""
        size = try c.decodeIfPresent(Int64.self, forKey: .size) ?? 0
        downloadedAtEpochMs = try c.decodeIfPresent(Int64.self, forKey: .downloadedAtEpochMs) ?? 0
    }
}

/// 演练记录：当前双端演练均为内存态、无持久化生产者，schema 先行预留；
/// 导入的非空记录保存在专用 key，不丢失。合并同 id 分数取 max、时间取较新。
struct BackupDrillRecord: Codable, Equatable {
    var id: String = ""
    var paperId: String = ""
    var score: Int = 0
    var totalScore: Int = 0
    var finishedAtEpochMs: Int64 = 0
    enum CodingKeys: String, CodingKey { case id, paperId, score, totalScore, finishedAtEpochMs }
    init() {}
    init(id: String, paperId: String, score: Int, totalScore: Int, finishedAtEpochMs: Int64) {
        self.id = id; self.paperId = paperId; self.score = score
        self.totalScore = totalScore; self.finishedAtEpochMs = finishedAtEpochMs
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        paperId = try c.decodeIfPresent(String.self, forKey: .paperId) ?? ""
        score = try c.decodeIfPresent(Int.self, forKey: .score) ?? 0
        totalScore = try c.decodeIfPresent(Int.self, forKey: .totalScore) ?? 0
        finishedAtEpochMs = try c.decodeIfPresent(Int64.self, forKey: .finishedAtEpochMs) ?? 0
    }
}

struct BackupBrowserHistory: Codable, Equatable {
    var url: String = ""
    var visitedAtEpochMs: Int64 = 0
    enum CodingKeys: String, CodingKey { case url, visitedAtEpochMs }
    init() {}
    init(url: String, visitedAtEpochMs: Int64) { self.url = url; self.visitedAtEpochMs = visitedAtEpochMs }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        url = try c.decodeIfPresent(String.self, forKey: .url) ?? ""
        visitedAtEpochMs = try c.decodeIfPresent(Int64.self, forKey: .visitedAtEpochMs) ?? 0
    }
}

/// 设置项（白名单）：服务商 / 模型名 / 搜索引擎。API Key 不在此结构内。
struct BackupSettings: Codable, Equatable {
    var apiProvider: String = ""
    var apiModel: String = ""
    var searchEngine: String = "" // bing | baidu（跨端归一）
    enum CodingKeys: String, CodingKey { case apiProvider, apiModel, searchEngine }
    init() {}
    init(apiProvider: String, apiModel: String, searchEngine: String) {
        self.apiProvider = apiProvider; self.apiModel = apiModel; self.searchEngine = searchEngine
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        apiProvider = try c.decodeIfPresent(String.self, forKey: .apiProvider) ?? ""
        apiModel = try c.decodeIfPresent(String.self, forKey: .apiModel) ?? ""
        searchEngine = try c.decodeIfPresent(String.self, forKey: .searchEngine) ?? ""
    }
}

struct BackupData: Codable, Equatable {
    var favoriteQuestionIds: [String] = []
    var wrongQuestionIds: [String] = []
    var favoritePaperIds: [String] = []
    var studiedModuleIds: [Int] = []
    var questionRefCounts: [String: Int] = [:]
    var generatedSets: [BackupGeneratedSet] = []
    var textbooks: [BackupTextbook] = []
    var downloadRecords: [BackupDownload] = []
    var drillRecords: [BackupDrillRecord] = []
    var browserHistory: [BackupBrowserHistory] = []
    var browserFavorites: [String] = []
    var browserTabs: [String] = []
    var settings: BackupSettings = BackupSettings()
    /// 本机搜集入库题（local- 前缀）。旧备份无此字段，解码默认空；
    /// canonical 仅在非空时纳入，旧备份 checksum 不受影响。绝不含 API Key。
    var localQuestions: [LocalQuestion] = []
    enum CodingKeys: String, CodingKey {
        case favoriteQuestionIds, wrongQuestionIds, favoritePaperIds, studiedModuleIds
        case questionRefCounts, generatedSets, textbooks, downloadRecords, drillRecords
        case browserHistory, browserFavorites, browserTabs, settings, localQuestions
    }
    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        favoriteQuestionIds = try c.decodeIfPresent([String].self, forKey: .favoriteQuestionIds) ?? []
        wrongQuestionIds = try c.decodeIfPresent([String].self, forKey: .wrongQuestionIds) ?? []
        favoritePaperIds = try c.decodeIfPresent([String].self, forKey: .favoritePaperIds) ?? []
        studiedModuleIds = try c.decodeIfPresent([Int].self, forKey: .studiedModuleIds) ?? []
        questionRefCounts = try c.decodeIfPresent([String: Int].self, forKey: .questionRefCounts) ?? [:]
        generatedSets = try c.decodeIfPresent([BackupGeneratedSet].self, forKey: .generatedSets) ?? []
        textbooks = try c.decodeIfPresent([BackupTextbook].self, forKey: .textbooks) ?? []
        downloadRecords = try c.decodeIfPresent([BackupDownload].self, forKey: .downloadRecords) ?? []
        drillRecords = try c.decodeIfPresent([BackupDrillRecord].self, forKey: .drillRecords) ?? []
        browserHistory = try c.decodeIfPresent([BackupBrowserHistory].self, forKey: .browserHistory) ?? []
        browserFavorites = try c.decodeIfPresent([String].self, forKey: .browserFavorites) ?? []
        browserTabs = try c.decodeIfPresent([String].self, forKey: .browserTabs) ?? []
        settings = try c.decodeIfPresent(BackupSettings.self, forKey: .settings) ?? BackupSettings()
        localQuestions = try c.decodeIfPresent([LocalQuestion].self, forKey: .localQuestions) ?? []
    }
}

struct BackupSummary: Codable, Equatable {
    var favoriteQuestions: Int = 0
    var wrongQuestions: Int = 0
    var favoritePapers: Int = 0
    var studiedModules: Int = 0
    var questionRefCounts: Int = 0
    var generatedSets: Int = 0
    var textbooks: Int = 0
    var downloadRecords: Int = 0
    var drillRecords: Int = 0
    var browserHistory: Int = 0
    var browserFavorites: Int = 0
    var localQuestions: Int = 0
    enum CodingKeys: String, CodingKey {
        case favoriteQuestions, wrongQuestions, favoritePapers, studiedModules
        case questionRefCounts, generatedSets, textbooks, downloadRecords
        case drillRecords, browserHistory, browserFavorites, localQuestions
    }
    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        favoriteQuestions = try c.decodeIfPresent(Int.self, forKey: .favoriteQuestions) ?? 0
        wrongQuestions = try c.decodeIfPresent(Int.self, forKey: .wrongQuestions) ?? 0
        favoritePapers = try c.decodeIfPresent(Int.self, forKey: .favoritePapers) ?? 0
        studiedModules = try c.decodeIfPresent(Int.self, forKey: .studiedModules) ?? 0
        questionRefCounts = try c.decodeIfPresent(Int.self, forKey: .questionRefCounts) ?? 0
        generatedSets = try c.decodeIfPresent(Int.self, forKey: .generatedSets) ?? 0
        textbooks = try c.decodeIfPresent(Int.self, forKey: .textbooks) ?? 0
        downloadRecords = try c.decodeIfPresent(Int.self, forKey: .downloadRecords) ?? 0
        drillRecords = try c.decodeIfPresent(Int.self, forKey: .drillRecords) ?? 0
        browserHistory = try c.decodeIfPresent(Int.self, forKey: .browserHistory) ?? 0
        browserFavorites = try c.decodeIfPresent(Int.self, forKey: .browserFavorites) ?? 0
        localQuestions = try c.decodeIfPresent(Int.self, forKey: .localQuestions) ?? 0
    }
}

struct BackupFile: Codable {
    var format: String = BackupEngine.formatTag
    var schemaVersion: Int = BackupEngine.schemaVersion
    var exportedAt: String = ""
    var appVersion: String = ""
    var platform: String = "ios"
    var notice: String = BackupEngine.notice
    var summary: BackupSummary = BackupSummary()
    var data: BackupData = BackupData()
    var checksum: String = ""
    enum CodingKeys: String, CodingKey {
        case format, schemaVersion, exportedAt, appVersion, platform, notice, summary, data, checksum
    }
    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        format = try c.decodeIfPresent(String.self, forKey: .format) ?? ""
        schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 0
        exportedAt = try c.decodeIfPresent(String.self, forKey: .exportedAt) ?? ""
        appVersion = try c.decodeIfPresent(String.self, forKey: .appVersion) ?? ""
        platform = try c.decodeIfPresent(String.self, forKey: .platform) ?? ""
        notice = try c.decodeIfPresent(String.self, forKey: .notice) ?? ""
        summary = try c.decodeIfPresent(BackupSummary.self, forKey: .summary) ?? BackupSummary()
        data = try c.decodeIfPresent(BackupData.self, forKey: .data) ?? BackupData()
        checksum = try c.decodeIfPresent(String.self, forKey: .checksum) ?? ""
    }
}

enum BackupError: LocalizedError {
    case tooLarge
    case notBackup
    case incompatibleVersion(Int)
    case checksumMismatch
    case summaryMismatch
    case invalidField(String)
    case parseFailed(String)
    var errorDescription: String? {
        switch self {
        case .tooLarge: return "备份文件过大（超过 20MB），已拒绝导入，现有数据未改动。"
        case .notBackup: return "这不是 StudyBot 备份文件（格式标记不匹配），现有数据未改动。"
        case .incompatibleVersion(let v):
            return "备份版本不兼容（schemaVersion=\(v)，本版只支持 \(BackupEngine.schemaVersion)），请用相近版本 App 导出后再导入。现有数据未改动。"
        case .checksumMismatch: return "备份文件校验失败（checksum 不匹配，文件可能损坏或被改动），已拒绝导入，现有数据未改动。"
        case .summaryMismatch: return "备份文件摘要条数与内容不一致，文件可能损坏，已拒绝导入，现有数据未改动。"
        case .invalidField(let f): return "备份文件字段不合法：\(f)，已拒绝导入，现有数据未改动。"
        case .parseFailed(let m): return "备份文件解析失败：\(m)，现有数据未改动。"
        }
    }
}

enum BackupRestoreMode { case merge, overwrite }

// MARK: - 引擎：canonical / checksum / 校验 / 合并（纯逻辑，双端镜像）

enum BackupEngine {
    static let formatTag = "studybot-backup"
    static let schemaVersion = 1
    static let notice = "StudyBot 本机数据备份：不含 API Key、密码、验证码等任何密钥凭据；教材/下载/合成套题 PDF 文件本身不在备份内，仅含记录元数据。"
    static let maxFileBytes = 20 * 1024 * 1024

    // canonical 字符串转义（双端一致）：仅转义 " \ 与控制字符，其余 Unicode 原样 UTF-8。
    static func esc(_ s: String) -> String {
        var out = "\""
        for scalar in s.unicodeScalars {
            switch scalar.value {
            case 0x22: out += "\\\""   // "
            case 0x5C: out += "\\\\"   // \
            case 0x0A: out += "\\n"
            case 0x0D: out += "\\r"
            case 0x09: out += "\\t"
            default:
                if scalar.value < 0x20 {
                    out += String(format: "\\u%04x", scalar.value)
                } else {
                    out.unicodeScalars.append(scalar)
                }
            }
        }
        return out + "\""
    }
    static func strArray(_ a: [String]) -> String { "[" + a.map(esc).joined(separator: ",") + "]" }
    static func intArray(_ a: [Int]) -> String { "[" + a.map(String.init).joined(separator: ",") + "]" }

    /// 固定字段序 canonical 串（与安卓 Backup.kt canonical() 逐字一致）。
    static func canonical(_ d: BackupData) -> String {
        let ref = "{" + d.questionRefCounts.keys.sorted().map { "\(esc($0)):\(d.questionRefCounts[$0] ?? 0)" }
            .joined(separator: ",") + "}"
        let gen = "[" + d.generatedSets.map {
            "{\"id\":\(esc($0.id)),\"name\":\(esc($0.name)),\"questionIds\":\(strArray($0.questionIds)),\"count\":\($0.count),\"createdAtEpochMs\":\($0.createdAtEpochMs),\"filename\":\(esc($0.filename))}"
        }.joined(separator: ",") + "]"
        let tb = "[" + d.textbooks.map {
            "{\"id\":\(esc($0.id)),\"name\":\(esc($0.name)),\"filename\":\(esc($0.filename)),\"size\":\($0.size),\"importedAtEpochMs\":\($0.importedAtEpochMs)}"
        }.joined(separator: ",") + "]"
        let dl = "[" + d.downloadRecords.map {
            "{\"id\":\(esc($0.id)),\"title\":\(esc($0.title)),\"group\":\(esc($0.group)),\"filename\":\(esc($0.filename)),\"size\":\($0.size),\"downloadedAtEpochMs\":\($0.downloadedAtEpochMs)}"
        }.joined(separator: ",") + "]"
        let drill = "[" + d.drillRecords.map {
            "{\"id\":\(esc($0.id)),\"paperId\":\(esc($0.paperId)),\"score\":\($0.score),\"totalScore\":\($0.totalScore),\"finishedAtEpochMs\":\($0.finishedAtEpochMs)}"
        }.joined(separator: ",") + "]"
        let hist = "[" + d.browserHistory.map {
            "{\"url\":\(esc($0.url)),\"visitedAtEpochMs\":\($0.visitedAtEpochMs)}"
        }.joined(separator: ",") + "]"
        let settings = "{\"apiProvider\":\(esc(d.settings.apiProvider)),\"apiModel\":\(esc(d.settings.apiModel)),\"searchEngine\":\(esc(d.settings.searchEngine))}"
        // 本机题仅非空时纳入 canonical：旧备份（无此字段）checksum 保持不变可导入；
        // 含本机题的新备份在未升级的安卓端会校验失败，待安卓端同步此字段。
        var local = ""
        if !d.localQuestions.isEmpty {
            let items = d.localQuestions.map { q in
                "{\"id\":\(esc(q.id)),\"subject\":\(esc(q.subject)),\"type\":\(esc(q.type)),\"stem\":\(esc(q.stem)),\"options\":\(strArray(q.options)),\"answer\":\(esc(q.answer)),\"analysis\":\(esc(q.analysis)),\"score\":\(String(format: "%.2f", q.score)),\"tags\":\(strArray(q.tags)),\"checkpointTags\":\(strArray(q.checkpointTags)),\"ingestedAtEpochMs\":\(q.ingestedAtEpochMs),\"selfMadeAnswer\":\(q.selfMadeAnswer),\"figureNote\":\(esc(q.figureNote ?? String())),\"matchExcluded\":\(q.matchExcluded)}"
            }.joined(separator: ",")
            local = ",\"localQuestions\":[\(items)]"
        }
        return "{\"favoriteQuestionIds\":\(strArray(d.favoriteQuestionIds)),\"wrongQuestionIds\":\(strArray(d.wrongQuestionIds)),\"favoritePaperIds\":\(strArray(d.favoritePaperIds)),\"studiedModuleIds\":\(intArray(d.studiedModuleIds)),\"questionRefCounts\":\(ref),\"generatedSets\":\(gen),\"textbooks\":\(tb),\"downloadRecords\":\(dl),\"drillRecords\":\(drill),\"browserHistory\":\(hist),\"browserFavorites\":\(strArray(d.browserFavorites)),\"browserTabs\":\(strArray(d.browserTabs))\(local),\"settings\":\(settings)}"
    }

    static func checksum(_ d: BackupData) -> String {
        let digest = SHA256.hash(data: Data(canonical(d).utf8))
        return "sha256:" + digest.map { String(format: "%02x", $0) }.joined()
    }

    static func summary(of d: BackupData) -> BackupSummary {
        var s = BackupSummary()
        s.favoriteQuestions = d.favoriteQuestionIds.count
        s.wrongQuestions = d.wrongQuestionIds.count
        s.favoritePapers = d.favoritePaperIds.count
        s.studiedModules = d.studiedModuleIds.count
        s.questionRefCounts = d.questionRefCounts.count
        s.generatedSets = d.generatedSets.count
        s.textbooks = d.textbooks.count
        s.downloadRecords = d.downloadRecords.count
        s.drillRecords = d.drillRecords.count
        s.browserHistory = d.browserHistory.count
        s.browserFavorites = d.browserFavorites.count
        s.localQuestions = d.localQuestions.count
        return s
    }

    /// 归一化：集合去重排序、引用计数滤空 id/非正数、记录按时间倒序。
    /// 导出与导入校验共用，保证 checksum 对归一化后数据计算、跨端一致。
    static func normalized(_ input: BackupData) -> BackupData {
        var d = input
        func cleanSet(_ a: [String]) -> [String] {
            Array(Set(a.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty })).sorted()
        }
        d.favoriteQuestionIds = cleanSet(d.favoriteQuestionIds)
        d.wrongQuestionIds = cleanSet(d.wrongQuestionIds)
        d.favoritePaperIds = cleanSet(d.favoritePaperIds)
        d.browserFavorites = cleanSet(d.browserFavorites)
        d.browserTabs = cleanSet(d.browserTabs)
        d.studiedModuleIds = Array(Set(d.studiedModuleIds)).sorted()
        d.questionRefCounts = d.questionRefCounts.filter { !$0.key.isEmpty && $0.value > 0 }
        d.generatedSets = d.generatedSets.sorted { $0.createdAtEpochMs > $1.createdAtEpochMs }
        d.textbooks = d.textbooks.sorted { $0.importedAtEpochMs > $1.importedAtEpochMs }
        // v10 group 白名单防路径穿越：非白名单 group 归「待入库」，filename 只取末段
        d.downloadRecords = d.downloadRecords.map { r in
            var r = r
            if !["题库", "真题", "浏览器", "待入库"].contains(r.group) { r.group = "待入库" }
            r.filename = (r.filename as NSString).lastPathComponent
            return r
        }.sorted { $0.downloadedAtEpochMs > $1.downloadedAtEpochMs }
        d.drillRecords = d.drillRecords.sorted { $0.finishedAtEpochMs > $1.finishedAtEpochMs }
        d.browserHistory = d.browserHistory.sorted { $0.visitedAtEpochMs > $1.visitedAtEpochMs }
        // 本机题：只认 local- 前缀且题干非空，同 id 取入库时间较新，按时间倒序
        var lqById: [String: LocalQuestion] = [:]
        for q in d.localQuestions where q.id.hasPrefix("local-")
            && !q.stem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if let old = lqById[q.id], old.ingestedAtEpochMs >= q.ingestedAtEpochMs { continue }
            lqById[q.id] = q
        }
        d.localQuestions = lqById.values.sorted { $0.ingestedAtEpochMs > $1.ingestedAtEpochMs }
        return d
    }

    static func validateFields(_ d: BackupData) throws {
        for (k, v) in d.questionRefCounts where k.isEmpty || v <= 0 {
            throw BackupError.invalidField("questionRefCounts[\(k)]=\(v)")
        }
        for g in d.generatedSets where g.id.isEmpty || g.count < 0 || g.createdAtEpochMs < 0 {
            throw BackupError.invalidField("generatedSets.id/count/createdAtEpochMs")
        }
        for t in d.textbooks where t.id.isEmpty || t.size < 0 {
            throw BackupError.invalidField("textbooks.id/size")
        }
        for r in d.downloadRecords where r.id.isEmpty || r.size < 0 {
            throw BackupError.invalidField("downloadRecords.id/size")
        }
        for r in d.drillRecords where r.id.isEmpty || r.score < 0 || r.totalScore < 0 {
            throw BackupError.invalidField("drillRecords.id/score")
        }
        for h in d.browserHistory where h.url.isEmpty {
            throw BackupError.invalidField("browserHistory.url")
        }
        for q in d.localQuestions where !q.id.hasPrefix("local-") || q.stem.isEmpty {
            throw BackupError.invalidField("localQuestions.id/stem")
        }
        if !["", "bing", "baidu"].contains(d.settings.searchEngine) {
            throw BackupError.invalidField("settings.searchEngine=\(d.settings.searchEngine)")
        }
    }

    /// 全量校验解析：任一失败抛错，调用方不得写入。返回归一化后的备份。
    static func parseAndValidate(_ raw: Data) throws -> BackupFile {
        if raw.count > maxFileBytes { throw BackupError.tooLarge }
        let file: BackupFile
        do {
            file = try JSONDecoder().decode(BackupFile.self, from: raw)
        } catch {
            throw BackupError.parseFailed(error.localizedDescription)
        }
        if file.format != formatTag { throw BackupError.notBackup }
        if file.schemaVersion != schemaVersion { throw BackupError.incompatibleVersion(file.schemaVersion) }
        var result = file
        result.data = normalized(file.data)
        try validateFields(result.data)
        if file.checksum != checksum(result.data) { throw BackupError.checksumMismatch }
        if file.summary != summary(of: result.data) { throw BackupError.summaryMismatch }
        return result
    }

    static func makeFile(data: BackupData, appVersion: String, platform: String, exportedAt: Date) -> BackupFile {
        var f = BackupFile()
        f.exportedAt = ISO8601DateFormatter().string(from: exportedAt)
        f.appVersion = appVersion
        f.platform = platform
        f.data = normalized(data)
        f.summary = summary(of: f.data)
        f.checksum = checksum(f.data)
        return f
    }

    static func encode(_ file: BackupFile) throws -> Data {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try enc.encode(file)
    }

    // MARK: 合并（默认）：去重 + 数值取 max + 时间取较新

    static func merge(current: BackupData, imported: BackupData) -> BackupData {
        var d = BackupData()
        d.favoriteQuestionIds = Array(Set(current.favoriteQuestionIds).union(imported.favoriteQuestionIds))
        d.wrongQuestionIds = Array(Set(current.wrongQuestionIds).union(imported.wrongQuestionIds))
        d.favoritePaperIds = Array(Set(current.favoritePaperIds).union(imported.favoritePaperIds))
        d.studiedModuleIds = Array(Set(current.studiedModuleIds).union(imported.studiedModuleIds))
        d.browserFavorites = Array(Set(current.browserFavorites).union(imported.browserFavorites))
        d.browserTabs = Array(Set(current.browserTabs).union(imported.browserTabs))
        // 引用次数：同题取较大值（防重复导入重复计数）
        d.questionRefCounts = current.questionRefCounts
        for (k, v) in imported.questionRefCounts {
            d.questionRefCounts[k] = max(d.questionRefCounts[k] ?? 0, v)
        }
        // 合成套题：同 id 合并，count/createdAt 取 max，questionIds 并集，名称/文件名取较新一条
        var genById: [String: BackupGeneratedSet] = [:]
        for g in current.generatedSets + imported.generatedSets {
            if var old = genById[g.id] {
                let newer = g.createdAtEpochMs > old.createdAtEpochMs ? g : old
                old.name = newer.name.isEmpty ? old.name : newer.name
                old.filename = newer.filename.isEmpty ? old.filename : newer.filename
                var ids = old.questionIds
                for q in g.questionIds where !ids.contains(q) { ids.append(q) }
                old.questionIds = ids
                old.count = max(old.count, g.count, ids.count)
                old.createdAtEpochMs = max(old.createdAtEpochMs, g.createdAtEpochMs)
                genById[g.id] = old
            } else {
                genById[g.id] = g
            }
        }
        d.generatedSets = Array(genById.values)
        // 教材：同 id，size/importedAt 取 max，名称/文件名取较新
        var tbById: [String: BackupTextbook] = [:]
        for t in current.textbooks + imported.textbooks {
            if var old = tbById[t.id] {
                let newer = t.importedAtEpochMs > old.importedAtEpochMs ? t : old
                old.name = newer.name.isEmpty ? old.name : newer.name
                old.filename = newer.filename.isEmpty ? old.filename : newer.filename
                old.size = max(old.size, t.size)
                old.importedAtEpochMs = max(old.importedAtEpochMs, t.importedAtEpochMs)
                tbById[t.id] = old
            } else { tbById[t.id] = t }
        }
        d.textbooks = Array(tbById.values)
        // 下载记录：同 id，size/downloadedAt 取 max，其余取较新
        var dlById: [String: BackupDownload] = [:]
        for r in current.downloadRecords + imported.downloadRecords {
            if var old = dlById[r.id] {
                let newer = r.downloadedAtEpochMs > old.downloadedAtEpochMs ? r : old
                old.title = newer.title.isEmpty ? old.title : newer.title
                old.group = newer.group.isEmpty ? old.group : newer.group
                old.filename = newer.filename.isEmpty ? old.filename : newer.filename
                old.size = max(old.size, r.size)
                old.downloadedAtEpochMs = max(old.downloadedAtEpochMs, r.downloadedAtEpochMs)
                dlById[r.id] = old
            } else { dlById[r.id] = r }
        }
        d.downloadRecords = Array(dlById.values)
        // 演练记录：同 id，score/totalScore/finishedAt 取 max（最高分保留）
        var drillById: [String: BackupDrillRecord] = [:]
        for r in current.drillRecords + imported.drillRecords {
            if var old = drillById[r.id] {
                old.paperId = old.paperId.isEmpty ? r.paperId : old.paperId
                old.score = max(old.score, r.score)
                old.totalScore = max(old.totalScore, r.totalScore)
                old.finishedAtEpochMs = max(old.finishedAtEpochMs, r.finishedAtEpochMs)
                drillById[r.id] = old
            } else { drillById[r.id] = r }
        }
        d.drillRecords = Array(drillById.values)
        // 浏览器历史：同 url 访问时间取较新，保留最近 200 条
        var histByUrl: [String: BackupBrowserHistory] = [:]
        for h in current.browserHistory + imported.browserHistory {
            if let old = histByUrl[h.url] {
                histByUrl[h.url] = BackupBrowserHistory(
                    url: h.url, visitedAtEpochMs: max(old.visitedAtEpochMs, h.visitedAtEpochMs))
            } else { histByUrl[h.url] = h }
        }
        d.browserHistory = Array(histByUrl.values
            .sorted { $0.visitedAtEpochMs > $1.visitedAtEpochMs }.prefix(200))
        // 本机题：同 id 取入库时间较新（normalized 再去重排序）
        var lqById: [String: LocalQuestion] = [:]
        for q in current.localQuestions + imported.localQuestions {
            if let old = lqById[q.id], old.ingestedAtEpochMs >= q.ingestedAtEpochMs { continue }
            lqById[q.id] = q
        }
        d.localQuestions = Array(lqById.values)
        // 设置：字符串无 max 语义，合并时本机非空优先、本机为空才用导入值
        d.settings = BackupSettings(
            apiProvider: current.settings.apiProvider.isEmpty ? imported.settings.apiProvider : current.settings.apiProvider,
            apiModel: current.settings.apiModel.isEmpty ? imported.settings.apiModel : current.settings.apiModel,
            searchEngine: current.settings.searchEngine.isEmpty ? imported.settings.searchEngine : current.settings.searchEngine)
        return normalized(d)
    }
}

// MARK: - iOS 本机读写（白名单逐项，不 dump UserDefaults）

enum BackupStore {
    private static var defaults: UserDefaults { .standard }
    static let searchEngineKey = "browserSearchEngine" // bing | baidu
    static let drillRecordsKey = "drillRecordsBackup"

    /// v10 演练交卷落盘：追加一条记录（同 paperId+时间戳 id），备份导出自动带上。
    static func recordDrill(paperId: String, score: Int, totalScore: Int) {
        var list: [BackupDrillRecord] = []
        if let raw = defaults.data(forKey: drillRecordsKey),
           let v = try? JSONDecoder().decode([BackupDrillRecord].self, from: raw) { list = v }
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        list.insert(BackupDrillRecord(id: "drill-\(paperId)-\(now)", paperId: paperId,
                                      score: max(0, score), totalScore: max(0, totalScore),
                                      finishedAtEpochMs: now), at: 0)
        if let data = try? JSONEncoder().encode(Array(list.prefix(200))) {
            defaults.set(data, forKey: drillRecordsKey)
        }
    }

    static func appVersion() -> String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "未知"
    }

    static func currentData(favorites: FavoritesStore, downloads: DownloadManager) -> BackupData {
        var d = BackupData()
        d.favoriteQuestionIds = Array(favorites.favoriteQuestionIds)
        d.wrongQuestionIds = Array(favorites.wrongQuestionIds)
        d.favoritePaperIds = Array(favorites.favoritePaperIds)
        d.studiedModuleIds = Array(favorites.studiedModuleIds)
        d.questionRefCounts = favorites.questionRefCounts
        d.generatedSets = favorites.generatedSets.map {
            BackupGeneratedSet(id: $0.id, name: $0.name, questionIds: $0.questionIds,
                               count: max($0.questionIds.count, 0),
                               createdAtEpochMs: Int64($0.createdAt.timeIntervalSince1970 * 1000),
                               filename: ($0.filename as NSString).lastPathComponent)
        }
        d.textbooks = favorites.textbooks.map {
            BackupTextbook(id: $0.id, name: $0.name,
                           filename: ($0.filename as NSString).lastPathComponent,
                           size: Int64($0.size),
                           importedAtEpochMs: Int64($0.importedAt.timeIntervalSince1970 * 1000))
        }
        d.downloadRecords = downloads.records.map {
            BackupDownload(id: $0.id, title: $0.title, group: $0.group,
                           filename: ($0.filename as NSString).lastPathComponent,
                           size: Int64($0.size ?? 0),
                           downloadedAtEpochMs: Int64(($0.downloadedAt?.timeIntervalSince1970 ?? 0) * 1000))
        }
        if let raw = defaults.data(forKey: drillRecordsKey),
           let v = try? JSONDecoder().decode([BackupDrillRecord].self, from: raw) {
            d.drillRecords = v
        }
        if let raw = defaults.data(forKey: "browserHistory"),
           let v = try? JSONDecoder().decode([BrowserHistoryEntry].self, from: raw) {
            d.browserHistory = v.map {
                BackupBrowserHistory(url: $0.url,
                                     visitedAtEpochMs: Int64($0.date.timeIntervalSince1970 * 1000))
            }
        }
        d.browserFavorites = defaults.stringArray(forKey: "browserFavorites") ?? []
        d.browserTabs = defaults.stringArray(forKey: "browserTabs") ?? []
        d.localQuestions = LocalQuestionStore.load()
        d.settings = BackupSettings(
            apiProvider: favorites.apiProvider,
            apiModel: favorites.apiModel,
            searchEngine: defaults.string(forKey: searchEngineKey) ?? "bing")
        return BackupEngine.normalized(d)
    }

    /// 写入已校验数据。先备好全部编码再落盘；任一步异常回滚到 snapshot。
    static func apply(_ data: BackupData, favorites: FavoritesStore,
                      downloads: DownloadManager, snapshot: BackupData) throws {
        let d = BackupEngine.normalized(data)
        let generated = d.generatedSets.map {
            GeneratedSet(id: $0.id, name: $0.name, questionIds: $0.questionIds,
                         createdAt: Date(timeIntervalSince1970: Double($0.createdAtEpochMs) / 1000),
                         filename: ($0.filename as NSString).lastPathComponent)
        }
        let textbooks = d.textbooks.map {
            TextbookFile(id: $0.id, name: $0.name,
                         filename: ($0.filename as NSString).lastPathComponent,
                         size: Int(clamping: $0.size),
                         importedAt: Date(timeIntervalSince1970: Double($0.importedAtEpochMs) / 1000))
        }
        let records = d.downloadRecords.map {
            DownloadRecord(id: $0.id, title: $0.title, group: $0.group,
                           filename: ($0.filename as NSString).lastPathComponent,
                           size: $0.size > 0 ? Int(clamping: $0.size) : nil,
                           downloadedAt: $0.downloadedAtEpochMs > 0
                               ? Date(timeIntervalSince1970: Double($0.downloadedAtEpochMs) / 1000) : nil)
        }
        let history = d.browserHistory.map {
            BrowserHistoryEntry(url: $0.url,
                                date: Date(timeIntervalSince1970: Double($0.visitedAtEpochMs) / 1000))
        }
        // 全部编码先行，失败则尚未写入任何字段
        let drillData = try JSONEncoder().encode(d.drillRecords)
        let historyData = try JSONEncoder().encode(history)
        do {
            favorites.applyBackupFields(
                favoriteQuestionIds: Set(d.favoriteQuestionIds),
                wrongQuestionIds: Set(d.wrongQuestionIds),
                favoritePaperIds: Set(d.favoritePaperIds),
                studiedModuleIds: Set(d.studiedModuleIds),
                generatedSets: generated,
                questionRefCounts: d.questionRefCounts,
                textbooks: textbooks,
                apiProvider: d.settings.apiProvider.isEmpty ? favorites.apiProvider : d.settings.apiProvider,
                apiModel: d.settings.apiModel)
            downloads.applyBackupRecords(records)
            defaults.set(drillData, forKey: drillRecordsKey)
            defaults.set(historyData, forKey: "browserHistory")
            defaults.set(d.browserFavorites, forKey: "browserFavorites")
            defaults.set(d.browserTabs, forKey: "browserTabs")
            if !d.settings.searchEngine.isEmpty {
                defaults.set(d.settings.searchEngine, forKey: searchEngineKey)
            }
            try LocalQuestionStore.save(d.localQuestions)
        } catch {
            // 回滚：用导入前快照重写（不递归抛错，尽力恢复）
            try? applyWithoutRollback(snapshot, favorites: favorites, downloads: downloads)
            throw error
        }
    }

    private static func applyWithoutRollback(_ data: BackupData, favorites: FavoritesStore,
                                             downloads: DownloadManager) throws {
        // 复用 apply 的编码路径但以自身为快照，避免无限递归时二次回滚放大
        let d = BackupEngine.normalized(data)
        favorites.applyBackupFields(
            favoriteQuestionIds: Set(d.favoriteQuestionIds),
            wrongQuestionIds: Set(d.wrongQuestionIds),
            favoritePaperIds: Set(d.favoritePaperIds),
            studiedModuleIds: Set(d.studiedModuleIds),
            generatedSets: d.generatedSets.map {
                GeneratedSet(id: $0.id, name: $0.name, questionIds: $0.questionIds,
                             createdAt: Date(timeIntervalSince1970: Double($0.createdAtEpochMs) / 1000),
                             filename: ($0.filename as NSString).lastPathComponent)
            },
            questionRefCounts: d.questionRefCounts,
            textbooks: d.textbooks.map {
                TextbookFile(id: $0.id, name: $0.name,
                             filename: ($0.filename as NSString).lastPathComponent,
                             size: Int(clamping: $0.size),
                             importedAt: Date(timeIntervalSince1970: Double($0.importedAtEpochMs) / 1000))
            },
            apiProvider: d.settings.apiProvider.isEmpty ? favorites.apiProvider : d.settings.apiProvider,
            apiModel: d.settings.apiModel)
        downloads.applyBackupRecords(d.downloadRecords.map {
            DownloadRecord(id: $0.id, title: $0.title, group: $0.group,
                           filename: ($0.filename as NSString).lastPathComponent,
                           size: $0.size > 0 ? Int(clamping: $0.size) : nil,
                           downloadedAt: $0.downloadedAtEpochMs > 0
                               ? Date(timeIntervalSince1970: Double($0.downloadedAtEpochMs) / 1000) : nil)
        })
        defaults.set(try JSONEncoder().encode(d.drillRecords), forKey: drillRecordsKey)
        defaults.set(try JSONEncoder().encode(d.browserHistory.map {
            BrowserHistoryEntry(url: $0.url,
                                date: Date(timeIntervalSince1970: Double($0.visitedAtEpochMs) / 1000))
        }), forKey: "browserHistory")
        defaults.set(d.browserFavorites, forKey: "browserFavorites")
        defaults.set(d.browserTabs, forKey: "browserTabs")
        if !d.settings.searchEngine.isEmpty {
            defaults.set(d.settings.searchEngine, forKey: searchEngineKey)
        }
        try LocalQuestionStore.save(d.localQuestions)
    }

    static func backupsDir() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = docs.appendingPathComponent("Backups")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// 导出当前数据为 JSON 文件（Documents/Backups），返回文件 URL。
    @discardableResult
    static func exportToFile(favorites: FavoritesStore, downloads: DownloadManager,
                             prefix: String = "StudyBot备份") throws -> URL {
        let file = BackupEngine.makeFile(
            data: currentData(favorites: favorites, downloads: downloads),
            appVersion: appVersion(), platform: DeviceAdapt.isMac ? "macCatalyst" : "ios", exportedAt: Date())
        let stamp = DateFormatter()
        stamp.dateFormat = "yyyyMMdd-HHmmss"
        let url = backupsDir().appendingPathComponent("\(prefix)-\(stamp.string(from: Date())).json")
        try BackupEngine.encode(file).write(to: url, options: .atomic)
        return url
    }
}
