// StudyBot v9 — 数据加载与本地状态
// DataStore：Bundle 内 JSON 只读加载（shared-data 的拷贝，不改源文件）。
// FavoritesStore：收藏 / 错题 / 试卷收藏 / 已学模块 / 合成套题 / 教材文件，全部本地 UserDefaults。
// DownloadManager：URLSession 下载（真题 PDF / 题库包 / 浏览器文件），支持进度、暂停、续传、删除。

import Foundation
import Combine
import UIKit

// MARK: - DataStore

final class DataStore: ObservableObject {
@Published var catalog: CatalogData?
@Published var lessons: [String: ReviewLesson] = [:]
@Published var lessonsLoaded = false
private var lessonsLoading = false
@Published var papers: [PaperIndexEntry] = []
@Published var formulas: [FormulaItem] = []
@Published var demos: [DemoModel] = []
@Published var structuredPapers: [StructuredPaperFile] = []
@Published var mockPapers: [StructuredPaperFile] = [] // v9.2 Lane D：结构化模拟卷（mock-papers/）
/// 试卷预览映射：papers-index 条目 id -> 随包内置的结构化套卷。
/// 修复真机「该试卷没有在线地址」：无直链的模拟卷只要有结构化数据就本地整卷预览，
/// 不再只认在线 url。映射规则见 buildPreviewMap（与 Android / scripts/preview_audit.py 一致）。
@Published var previewPaperByEntryId: [String: StructuredPaperFile] = [:]
@Published var vectorQuestions: [VectorQuestion] = []
@Published var manifest: QuestionManifest?
@Published var loadError: String?
@Published var heavyLoaded = false // v10：大题库后台加载完成标记（占位/计数刷新）

/// 科目顺序（固定）：物理 / 数学 / 化学 / 生物 / 地理
let subjectOrder = ["physics", "math", "chem", "bio", "geo"]

init() { loadAll()}

func subjectName(_ key: String) -> String {
catalog?.subjects[key] ?? ["physics": "物理", "math": "数学", "chem": "化学", "bio": "生物", "geo": "地理"][key] ?? key
}

func modules(for subject: String) -> [ReviewModule] {
catalog?.modules.filter { $0.subject == subject } ?? []
}

func pointsCount(for subject: String) -> Int {
modules(for: subject).reduce(0) { $0 + $1.points.count}
}

func structuredPaper(id: String) -> StructuredPaperFile? {
structuredPapers.first { $0.paper.id == id}
}

/// 该搜索条目可否本地整卷预览（有结构化题级数据）。
func previewStructuredPaper(for entry: PaperIndexEntry) -> StructuredPaperFile? {
previewPaperByEntryId[entry.id]
}

/// 条目 -> 结构化套卷映射（纯函数，规则顺序即优先级，先到先得不覆盖）：
/// 1. 真题：papers-structured/index.json 的 paperIndexIds；
/// 2. 模拟卷：条目 id 去 -paper/-answer 后缀 == mock 索引 id；
/// 3. 模拟卷：filename 与 mock 索引 paperFile/answerFile.filename 唯一精确匹配；
/// 4. 模拟卷：sourceUrl 与 mock 索引 paperFile/answerFile.sourceUrl 唯一精确匹配。
/// 仅结构化套卷 questions 非空才入表；重名 filename（如英语写作专题套）靠规则 2 消歧，
/// 规则 3/4 只认唯一命中，绝不猜。
static func buildPreviewMap(papers: [PaperIndexEntry],
                            structuredIndexEntries: [StructuredPaperIndexEntry],
                            structuredPapers: [StructuredPaperFile],
                            mockIndexEntries: [MockPaperIndexEntry],
                            mockPapers: [StructuredPaperFile]) -> [String: StructuredPaperFile] {
let realById = Dictionary(structuredPapers.filter { !$0.questions.isEmpty }.map { ($0.paper.id, $0) }, uniquingKeysWith: { first, _ in first })
let mockById = Dictionary(mockPapers.filter { !$0.questions.isEmpty }.map { ($0.paper.id, $0) }, uniquingKeysWith: { first, _ in first })
var map: [String: StructuredPaperFile] = [:]
for entry in structuredIndexEntries {
guard let sp = realById[entry.id] else { continue }
for pid in entry.paperIndexIds ?? [] where map[pid] == nil { map[pid] = sp }
}
var byFilename: [String: Set<String>] = [:]
var bySource: [String: Set<String>] = [:]
for entry in mockIndexEntries where mockById[entry.id] != nil {
for file in [entry.paperFile, entry.answerFile] {
if let name = file?.filename, !name.isEmpty { byFilename[name, default: []].insert(entry.id) }
if let src = file?.sourceUrl, !src.isEmpty { bySource[src, default: []].insert(entry.id) }
}
}
for entry in papers where entry.examType == "mock" && map[entry.id] == nil {
var candidate = entry.id
for suffix in ["-paper", "-answer"] where candidate.hasSuffix(suffix) {
candidate = String(candidate.dropLast(suffix.count))
}
if let sp = mockById[candidate] { map[entry.id] = sp; continue }
if let ids = byFilename[entry.filename], ids.count == 1, let sp = mockById[ids.first!] {
map[entry.id] = sp; continue
}
if let src = entry.sourceUrl, !src.isEmpty,
   let ids = bySource[src], ids.count == 1, let sp = mockById[ids.first!] {
map[entry.id] = sp
}
}
return map
}

/// 考点五段式 lookup（键 "<moduleId>-<pointIndex>"，pointIndex 从 1 计；纯查询，不触发加载）。
func lesson(moduleId: Int, pointIndex: Int) -> ReviewLesson? {
lessons["\(moduleId)-\(pointIndex)"]
}

/// 考点五段式（review-lessons.json，约 11MB）：首次打开模块详情时才在后台线程加载，
/// 不拖启动速度；加载失败时 loadError 如实记录，详情页显示缺失提示而非空白。
func ensureLessonsLoaded() {
guard !lessonsLoaded && !lessonsLoading else { return }
lessonsLoading = true
DispatchQueue.global(qos: .userInitiated).async {
let url = Bundle.main.url(forResource: "review-lessons", withExtension: "json")
var file: ReviewLessonsFile?
var loadErr: String?
if let url, let data = try? Data(contentsOf: url) {
do { file = try JSONDecoder().decode(ReviewLessonsFile.self, from: data) }
catch { loadErr = "review-lessons.json 解析失败：\(error.localizedDescription)" }
} else {
loadErr = "Bundle 缺少 review-lessons.json"
}
DispatchQueue.main.async {
if let file { self.lessons = file.lessons }
if let loadErr { self.loadError = loadErr }
self.lessonsLoaded = true
self.lessonsLoading = false
}
}
}

var allPracticeQuestions: [PracticeQuestion] {
var list = vectorQuestions.map { PracticeQuestion(vector: $0)}
for sp in structuredPapers {
list += sp.questions.map { PracticeQuestion(bank: $0, chapter: sp.paper.province + sp.paper.subject, paperSubject: sp.paper.subject, year: sp.paper.year, sourceKind: "真题")}
}
// v9.2 Lane D：结构化模拟卷进同一匹配池（与真题同一套 matchQuestions 逻辑）
for sp in mockPapers {
list += sp.questions.map { PracticeQuestion(bank: $0, chapter: sp.paper.province + sp.paper.subject + "模拟", paperSubject: sp.paper.subject, year: sp.paper.year, sourceKind: "模拟")}
}
// 本机搜集入库题并入同一匹配池（matchExcluded 的图依赖题由 matchQuestions 过滤，
// 但保留在本机库）；收藏/错题/引用计数按 local- 前缀 id 自动生效。
list += LocalQuestionStore.load().map { $0.practiceQuestion }
return list
}

// MARK: 加载

private func decode<T: Decodable>(_ type: T.Type, resource: String) -> T? {
guard let url = Bundle.main.url(forResource: resource, withExtension: "json") else {
loadError = "Bundle 缺少 \(resource).json"
return nil
}
guard let data = try? Data(contentsOf: url) else {
loadError = "无法读取 \(resource).json"
return nil
}
do {
return try JSONDecoder().decode(type, from: data)
} catch {
loadError = "\(resource).json 解析失败：\(error.localizedDescription)"
return nil
}
}

private func decodeFromSubpath<T: Decodable>(_ type: T.Type, subpath: String, resource: String) -> T? {
guard let url = Bundle.main.url(forResource: resource, withExtension: "json", subdirectory: subpath) else {
loadError = "Bundle 缺少 \(subpath)/\(resource).json"
return nil
}
guard let data = try? Data(contentsOf: url) else { return nil}
return try? JSONDecoder().decode(type, from: data)
}

/// 后台线程用静默解码（不碰 @Published loadError）。
private static func silentDecodeFromSubpath<T: Decodable>(_ type: T.Type, subpath: String, resource: String) -> T? {
guard let url = Bundle.main.url(forResource: resource, withExtension: "json", subdirectory: subpath),
let data = try? Data(contentsOf: url) else { return nil }
return try? JSONDecoder().decode(type, from: data)
}

private func loadAll() {
catalog = decode(CatalogData.self, resource: "review-catalog")
papers = decode([PaperIndexEntry].self, resource: "papers-index") ?? []
if let f = decode(FormulaFile.self, resource: "formulas") { formulas = f.formulas}
vectorQuestions = decode([VectorQuestion].self, resource: "vector-bank") ?? []
manifest = decode(QuestionManifest.self, resource: "question-manifest")

// 演示模型：12 个分包文件（旧 5 包 + 真 3D batch1–7；旧 4 科包已为空数组，地理 16 条仍在）
var all: [DemoModel] = []
// 演示模型：7 个分包文件（v9.3 Lane D 新增 demo-true3d-batch1：真 3D 模型 13 个；
// v9.4 Lane D 新增 demo-true3d-batch2：P0 返工 10 个，含 phys-efield 迁移）
for name in ["demo-math", "demo-physics", "demo-chem", "demo-bio", "demo-geo",
             "demo-true3d-batch1", "demo-true3d-batch2", "demo-true3d-batch3", "demo-true3d-batch4",
             "demo-true3d-batch5", "demo-true3d-batch6", "demo-true3d-batch7",
             "demo-chem-benchmark",
             // 真3D全量合入：B1 化学20 / B6 生物17 / B3 物理25 / B45 电磁光学18 / B7 数学57 / B8 探索器2
             "demo-chem-b1", "demo-bio-b6", "demo-phys-b3", "demo-phys-b45",
             "demo-math-b7", "demo-b8-explorers"] {
if let list = decodeFromSubpath([DemoModel].self, subpath: "demo-packs", resource: name) {
all += list
}
}
all += DataStore.builtinDemos
demos = all

// v10 冷启动：结构化真题+模拟卷（大 JSON）后台加载，开屏/首页先出，
// 加载完 @Published 回主线程刷新；papers 快照避免后台读可变状态。
let papersSnapshot = papers
DispatchQueue.global(qos: .userInitiated).async { [weak self] in
guard self != nil else { return }
// 结构化真题：以 papers-structured/index.json 为准增量加载（后续批次追加只需加文件 + 改 index，
// 不用改代码）；index 缺失或损坏时回退到写死的 7 套，保证旧包不崩溃。
var sps: [StructuredPaperFile] = []
var structuredIndexEntries: [StructuredPaperIndexEntry] = []
if let idx = Self.silentDecodeFromSubpath(StructuredPaperIndex.self, subpath: "papers-structured", resource: "index") {
structuredIndexEntries = idx.papers
for entry in idx.papers {
if let sp = Self.silentDecodeFromSubpath(StructuredPaperFile.self, subpath: "papers-structured", resource: entry.file.replacingOccurrences(of: ".json", with: "")) {
sps.append(sp)
}
}
}
if sps.isEmpty {
for name in ["2021-newgaokao1-math", "2022-beijing-math",
"2024-zhejiang1-english", "2025-beijing-physics",
"2025-newgaokao2-math", "2026-beijing-physics", "2026-newgaokao2-math"] {
if let sp = Self.silentDecodeFromSubpath(StructuredPaperFile.self, subpath: "papers-structured", resource: name) {
sps.append(sp)
}
}
}
let sortedStructured = sps.sorted { $0.paper.year > $1.paper.year}

// 结构化模拟卷：按 mock-papers/index.json 索引加载（v9.2 Lane D）
let loadedMock = MockMatching.loadMockPapers()

// 试卷预览映射（本地整卷预览优先于在线直链，见 buildPreviewMap）
let previewMap = DataStore.buildPreviewMap(
papers: papersSnapshot,
structuredIndexEntries: structuredIndexEntries,
structuredPapers: sortedStructured,
mockIndexEntries: MockMatching.loadMockIndexEntries(),
mockPapers: loadedMock)
DispatchQueue.main.async { [weak self] in
guard let self else { return }
self.structuredPapers = sortedStructured
self.mockPapers = loadedMock
self.previewPaperByEntryId = previewMap
self.heavyLoaded = true
}
}

}

/// 代码内置模型：只留平抛 1 个（B8：正弦并入 math-func-comp-cos 页签、弹性碰撞并入
/// phys-collision、原电池并入 chem-galvanic-ext，旧名别名搜索仍可达）。其余 172 个来自 JSON。
static var builtinDemos: [DemoModel] {
let projectile = DemoModel(
id: "builtin-projectile", kind: "sim", subject: "physics", grade: "高一", name: "平抛运动",
kw: "平抛运动 水平分运动 竖直分运动", desc: "BENCHMARK-3D：平台水平抛出，水平匀速 + 竖直自由落体，发光轨迹、频闪点、vx/vy/v/g 矢量与实时读数",
formula: "x = v₀t，下落 = ½gt²，T = √(2h/g)，R = v₀T", point: "考点：平抛运动（必修二·抛体运动）",
params: [
DemoParam(k: "v0", label: "初速度 v₀ (m/s)", min: 1, max: 20, step: 1, def: 10),
DemoParam(k: "h", label: "抛出高度 h (m)", min: 1, max: 20, step: 1, def: 10),
DemoParam(k: "g", label: "重力加速度 g", min: 1, max: 20, step: 0.5, def: 10)
],
data: DemoData(sim: "projectile"),
aliases: ["builtin-projectile", "平抛", "平抛运动", "抛体运动"])
return [projectile]
}
}

// MARK: - FavoritesStore（收藏 / 错题 / 试卷收藏 / 已学 / 合成套题 / 教材）

struct GeneratedSet: Codable, Identifiable, Hashable {
var id: String
var name: String
var questionIds: [String]
var createdAt: Date
var filename: String
}

struct TextbookFile: Codable, Identifiable, Hashable {
var id: String
var name: String
var filename: String
var size: Int
var importedAt: Date
}

final class FavoritesStore: ObservableObject {
@Published var favoriteQuestionIds: Set<String> = []
@Published var wrongQuestionIds: Set<String> = []
@Published var favoritePaperIds: Set<String> = []
@Published var studiedModuleIds: Set<Int> = []
@Published var generatedSets: [GeneratedSet] = []
/// 考点匹配引用计数（v9.52）：key=题目稳定 id，单题 PDF / 生成套卷成功各 +1。
@Published var questionRefCounts: [String: Int] = [:]
@Published var textbooks: [TextbookFile] = []
/// 拍照解题 API Key（仅本地保存，不会上传；未填时拍照解题提示去设置填写）
@Published var apiKey: String = ""
@Published var apiProvider: String = "DeepSeek"
/// 拍照解题模型 / 接入点 ID（可空，空时按服务商取默认值；豆包用户可在方舟
/// 控制台创建推理接入点后把 ep-… 填在这里）
@Published var apiModel: String = ""

/// 各服务商默认模型：DeepSeek 用 deepseek-chat（纯文字，靠本机 OCR 供题干）；
/// 豆包用视觉模型（可直接看图，方舟接入点 ID 优先）。
static func defaultModel(for provider: String) -> String {
    PhotoSolveService.defaultModel(for: provider)
}

var effectiveModel: String {
    let m = apiModel.trimmingCharacters(in: .whitespacesAndNewlines)
    return m.isEmpty ? Self.defaultModel(for: apiProvider) : m
}

private let defaults = UserDefaults.standard

init() {
favoriteQuestionIds = Set(defaults.stringArray(forKey: "favQuestions") ?? [])
wrongQuestionIds = Set(defaults.stringArray(forKey: "wrongQuestions") ?? [])
favoritePaperIds = Set(defaults.stringArray(forKey: "favPapers") ?? [])
studiedModuleIds = Set((defaults.array(forKey: "studiedModules") as? [Int]) ?? [])
apiKey = defaults.string(forKey: "photoSolveApiKey") ?? ""
apiProvider = defaults.string(forKey: "photoSolveProvider") ?? "DeepSeek"
apiModel = defaults.string(forKey: "photoSolveApiModel") ?? ""
if let d = defaults.data(forKey: "generatedSets"),
let v = try? JSONDecoder().decode([GeneratedSet].self, from: d) { generatedSets = v}
if let d = defaults.data(forKey: "questionRefCounts"),
let v = try? JSONDecoder().decode([String: Int].self, from: d) { questionRefCounts = v }
if let d = defaults.data(forKey: "textbooks"),
let v = try? JSONDecoder().decode([TextbookFile].self, from: d) { textbooks = v}
}

private func save() {
defaults.set(Array(favoriteQuestionIds), forKey: "favQuestions")
defaults.set(Array(wrongQuestionIds), forKey: "wrongQuestions")
defaults.set(Array(favoritePaperIds), forKey: "favPapers")
defaults.set(Array(studiedModuleIds), forKey: "studiedModules")
defaults.set(apiKey, forKey: "photoSolveApiKey")
defaults.set(apiProvider, forKey: "photoSolveProvider")
defaults.set(apiModel, forKey: "photoSolveApiModel")
defaults.set(try? JSONEncoder().encode(generatedSets), forKey: "generatedSets")
defaults.set(try? JSONEncoder().encode(questionRefCounts), forKey: "questionRefCounts")
defaults.set(try? JSONEncoder().encode(textbooks), forKey: "textbooks")
}

func toggleFavoriteQuestion(_ id: String) { favoriteQuestionIds.toggle(id); save()}
func toggleWrongQuestion(_ id: String) { wrongQuestionIds.toggle(id); save()}
func toggleFavoritePaper(_ id: String) { favoritePaperIds.toggle(id); save()}
func markStudied(moduleId: Int) { studiedModuleIds.insert(moduleId); save()}
func addWrongQuestion(_ id: String) { wrongQuestionIds.insert(id); save()}
func removeWrongQuestion(_ id: String) { wrongQuestionIds.remove(id); save()}
func addGeneratedSet(_ set: GeneratedSet) { generatedSets.insert(set, at: 0); save()}

func refCount(for id: String) -> Int { questionRefCounts[id] ?? 0 }

func refCountLabel(for id: String) -> String {
    let n = refCount(for: id)
    return n > 0 ? "已引用 \(n) 次" : "未引用"
}

/// PDF 生成成功后调用：被引用每题 +1（同批重复 id 只计一次，空 id 跳过）。
/// @Published 变更会驱动匹配列表即时刷新数字；计数不随清除学习记录清零。
func recordQuestionReferences(ids: [String]) {
    var seen = Set<String>()
    for id in ids where !id.isEmpty && seen.insert(id).inserted {
        questionRefCounts[id, default: 0] += 1
    }
    save()
}
func removeGeneratedSet(_ id: String) {
let filename = generatedSets.first(where: { $0.id == id})?.filename ?? ""
generatedSets.removeAll { $0.id == id}
if let url = generatedSetsURL(filename: filename) {
try? FileManager.default.removeItem(at: url)
}
save()
}
func clearLearningRecords() {
favoriteQuestionIds.removeAll()
wrongQuestionIds.removeAll()
studiedModuleIds.removeAll()
save()
}
func saveApiSettings() { save() }

/// v9.52 备份恢复写入（白名单字段；不触碰 apiKey）。调用方已全量校验。
func applyBackupFields(favoriteQuestionIds: Set<String>, wrongQuestionIds: Set<String>,
                       favoritePaperIds: Set<String>, studiedModuleIds: Set<Int>,
                       generatedSets: [GeneratedSet], questionRefCounts: [String: Int],
                       textbooks: [TextbookFile], apiProvider: String, apiModel: String) {
    self.favoriteQuestionIds = favoriteQuestionIds
    self.wrongQuestionIds = wrongQuestionIds
    self.favoritePaperIds = favoritePaperIds
    self.studiedModuleIds = studiedModuleIds
    self.generatedSets = generatedSets
    self.questionRefCounts = questionRefCounts
    self.textbooks = textbooks
    self.apiProvider = apiProvider
    self.apiModel = apiModel
    save()
}
func addTextbook(_ file: TextbookFile) { textbooks.insert(file, at: 0); save()}
func removeTextbook(_ id: String) {
if let tb = textbooks.first(where: { $0.id == id}) {
try? FileManager.default.removeItem(at: documentsURL().appendingPathComponent("Textbooks/\(tb.filename)"))
}
textbooks.removeAll { $0.id == id}
save()
}

func documentsURL() -> URL {
FileManager.default.urls(for:.documentDirectory, in:.userDomainMask).first
?? FileManager.default.temporaryDirectory
}

func generatedSetsURL(filename: String) -> URL? {
guard !filename.isEmpty else { return nil }
return documentsURL().appendingPathComponent("GeneratedSets/\(filename)")
}
}

extension Set {
mutating func toggle(_ element: Element) {
if contains(element) { remove(element)} else { insert(element)}
}
}

// MARK: - DownloadManager

enum DownloadState: String, Codable {
case downloading, paused, done, failed
}

struct DownloadRecord: Codable, Identifiable, Hashable {
var id: String // 试卷 id / 题库包 id / 浏览器文件 url hash
var title: String
var group: String // 题库 / 真题 / 浏览器
var filename: String
var size: Int?
var downloadedAt: Date?
var url: String? // v10：存源地址，下载管理页可暂停/继续/重试
}

final class DownloadManager: NSObject, ObservableObject, URLSessionDownloadDelegate {
@Published var records: [DownloadRecord] = []
@Published var progress: [String: Double] = [:]
@Published var states: [String: DownloadState] = [:]
@Published var errorMessage: String?

private lazy var session: URLSession = {
URLSession(configuration:.default, delegate: self, delegateQueue: nil)
}()
private var tasks: [String: URLSessionDownloadTask] = [:]
private var resumeData: [String: Data] = [:]
private var destinations: [String: URL] = [:]
private let defaults = UserDefaults.standard

override init() {
super.init()
if let d = defaults.data(forKey: "downloadRecords"),
let v = try? JSONDecoder().decode([DownloadRecord].self, from: d) {
records = v
for r in v { states[r.id] = fileExists(r) ? .done : .failed}
}
}

private func save() {
defaults.set(try? JSONEncoder().encode(records), forKey: "downloadRecords")
}

/// v9.52 备份恢复：只写下载记录元数据（文件本身不在备份内，缺文件时状态如实为失败）。
func applyBackupRecords(_ newRecords: [DownloadRecord]) {
    records = newRecords
    for r in newRecords { states[r.id] = fileExists(r) ? .done : .failed }
    save()
}

func documentsURL() -> URL {
FileManager.default.urls(for:.documentDirectory, in:.userDomainMask).first
?? FileManager.default.temporaryDirectory
}

/// v10：group 白名单防路径穿越（备份导入的恶意 group 如 ../../ 不得逃出 Downloads）。
static let allowedGroups: Set<String> = ["题库", "真题", "浏览器", "待入库"]
static func safeGroup(_ group: String) -> String {
allowedGroups.contains(group) ? group : "待入库"
}
/// 文件名只取末段，防 ../ 穿越。
static func safeFilename(_ filename: String) -> String {
let base = (filename as NSString).lastPathComponent
return base.isEmpty || base == "." || base == ".." ? "download" : base
}

func downloadsDir(group: String) -> URL {
let dir = documentsURL().appendingPathComponent("Downloads/\(Self.safeGroup(group))")
try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
return dir
}

func fileExists(_ record: DownloadRecord) -> Bool {
FileManager.default.fileExists(atPath: localURL(for: record).path)
}

func localURL(for record: DownloadRecord) -> URL {
downloadsDir(group: record.group).appendingPathComponent(Self.safeFilename(record.filename))
}

func record(id: String) -> DownloadRecord? { records.first { $0.id == id}}
func isDownloaded(id: String) -> Bool {
guard let r = record(id: id) else { return false}
return states[id] == .done && fileExists(r)
}

func startDownload(id: String, title: String, group: String, filename: String, urlString: String, size: Int? = nil) {
guard let url = URL(string: urlString) else {
errorMessage = "下载地址无效：\(urlString)"
return
}
if tasks[id] != nil { return}
let safeName = Self.safeFilename(filename)
var dest = downloadsDir(group: group).appendingPathComponent(safeName)
// v10 同名覆盖防护：另一条记录已占用同路径时改名 -2/-3，不覆盖别人的文件。
if records.contains(where: { $0.id != id && localURL(for: $0).path == dest.path }) {
let base = (safeName as NSString).deletingPathExtension
let ext = (safeName as NSString).pathExtension
var n = 2
repeat {
let cand = ext.isEmpty ? "\(base)-\(n)" : "\(base)-\(n).\(ext)"
dest = downloadsDir(group: group).appendingPathComponent(cand)
n += 1
} while records.contains(where: { $0.id != id && localURL(for: $0).path == dest.path })
}
// v10 重新下载先删旧文件（无续传数据时）：坏包/空包不残留冒充已下载。
if resumeData[id] == nil {
try? FileManager.default.removeItem(at: dest)
if states[id] == .done { states[id] = .downloading }
}
destinations[id] = dest
let task: URLSessionDownloadTask
if let resume = resumeData[id] {
task = session.downloadTask(withResumeData: resume)
resumeData.removeValue(forKey: id)
} else {
task = session.downloadTask(with: url)
}
tasks[id] = task
progress[id] = 0
states[id] = .downloading
if record(id: id) == nil {
records.append(DownloadRecord(id: id, title: title, group: Self.safeGroup(group), filename: dest.lastPathComponent, size: size, downloadedAt: nil, url: urlString))
} else if let idx = records.firstIndex(where: { $0.id == id }) {
records[idx].url = urlString
records[idx].filename = dest.lastPathComponent
}
save()
task.resume()
}

/// 搜集入库文件导入：复制到 Documents/Downloads/待入库 并登记 record，
/// 与浏览器下载同一套列表/删除/分享。返回登记后的 record，失败返回 nil。
@discardableResult
func registerImportedFile(_ source: URL) -> DownloadRecord? {
let scoped = source.startAccessingSecurityScopedResource()
defer { if scoped { source.stopAccessingSecurityScopedResource() } }
let dir = downloadsDir(group: "待入库")
var filename = source.lastPathComponent.isEmpty ? "导入文件" : source.lastPathComponent
var dest = dir.appendingPathComponent(filename)
var n = 1
while FileManager.default.fileExists(atPath: dest.path) {
let base = (filename as NSString).deletingPathExtension
let ext = (filename as NSString).pathExtension
let candidate = ext.isEmpty ? "\(base)-\(n)" : "\(base)-\(n).\(ext)"
dest = dir.appendingPathComponent(candidate)
n += 1
}
filename = dest.lastPathComponent
do {
try FileManager.default.copyItem(at: source, to: dest)
} catch {
errorMessage = "导入失败：\(error.localizedDescription)"
return nil
}
let size = (try? FileManager.default.attributesOfItem(atPath: dest.path))?[.size] as? Int
let record = DownloadRecord(id: "pending-\(UUID().uuidString)", title: filename,
                            group: "待入库", filename: filename,
                            size: size, downloadedAt: Date())
records.append(record)
states[record.id] = .done
progress[record.id] = 1
save()
return record
}

func pauseDownload(id: String) {
guard let task = tasks[id] else { return}
task.cancel { [weak self] data in
guard let self else { return}
DispatchQueue.main.async {
if let data { self.resumeData[id] = data}
self.states[id] = .paused
self.tasks.removeValue(forKey: id)
}
}
}

func deleteDownload(id: String) {
tasks[id]?.cancel()
tasks.removeValue(forKey: id)
resumeData.removeValue(forKey: id)
if let r = record(id: id) { try? FileManager.default.removeItem(at: localURL(for: r))}
records.removeAll { $0.id == id}
progress.removeValue(forKey: id)
states.removeValue(forKey: id)
save()
}

// MARK: URLSessionDownloadDelegate

func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
totalBytesExpectedToWrite: Int64) {
guard totalBytesExpectedToWrite > 0 else { return}
let p = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
DispatchQueue.main.async { [weak self] in
guard let self else { return}
// 通过 taskIdentifier 反查 id
if let id = self.tasks.first(where: { $0.value.taskIdentifier == downloadTask.taskIdentifier})?.key {
self.progress[id] = p
}
}
}

func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
didFinishDownloadingTo location: URL) {
guard let id = tasks.first(where: { $0.value.taskIdentifier == downloadTask.taskIdentifier})?.key,
let dest = destinations[id] else { return}
// v10 HTTP 状态校验：404/500 错误页不得落盘标 done。
if let http = downloadTask.response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
DispatchQueue.main.async { [weak self] in
self?.states[id] = .failed
self?.errorMessage = "下载失败：服务器返回 HTTP \(http.statusCode)，请稍后重试。"
self?.tasks.removeValue(forKey: id)
}
return
}
// v10 题库 JSON 校验：>2 字节且试解析为非空数组，否则不落盘不标 done。
if dest.pathExtension.lowercased() == "json" {
var valid = false
if let data = try? Data(contentsOf: location), data.count > 2,
let arr = (try? JSONSerialization.jsonObject(with: data)) as? [Any], !arr.isEmpty {
valid = true
}
if !valid {
DispatchQueue.main.async { [weak self] in
self?.states[id] = .failed
self?.errorMessage = "下载到的题库包为空或格式损坏，已丢弃，请重新下载。"
self?.tasks.removeValue(forKey: id)
}
return
}
}
do {
if FileManager.default.fileExists(atPath: dest.path) {
try FileManager.default.removeItem(at: dest)
}
try FileManager.default.moveItem(at: location, to: dest)
DispatchQueue.main.async { [weak self] in
guard let self else { return}
self.progress[id] = 1
self.states[id] = .done
self.tasks.removeValue(forKey: id)
if let idx = self.records.firstIndex(where: { $0.id == id}) {
self.records[idx].downloadedAt = Date()
self.save()
}
}
} catch {
DispatchQueue.main.async { [weak self] in
self?.states[id] = .failed
self?.errorMessage = "保存失败：\(error.localizedDescription)"
self?.tasks.removeValue(forKey: id)
}
}
}

func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
guard let error = error as NSError?,
let id = tasks.first(where: { $0.value.taskIdentifier == task.taskIdentifier})?.key else { return}
// 用户主动暂停会走 cancel 回调产生 resumeData，不当作失败
if error.code == NSURLErrorCancelled { return}
if let resume = error.userInfo[NSURLSessionDownloadTaskResumeData] as? Data {
resumeData[id] = resume
}
DispatchQueue.main.async { [weak self] in
self?.states[id] = .failed
self?.errorMessage = "下载失败：\(error.localizedDescription)"
self?.tasks.removeValue(forKey: id)
}
}
}

// MARK: - 考点匹配同义词表

let topicSynonyms: [String: [String]] = [
"异面直线": ["异面直线夹角", "异面直线", "异面"],
"椭圆": ["椭圆", "椭圆动点", "椭圆方程", "焦点"],
"弦长": ["弦长", "弦长公式", "弦长问题", "相交弦", "中点弦", "弦心距", "椭圆弦长", "双曲线弦长", "抛物线弦长", "焦点弦", "圆的弦长"], // v9.51: 去单字「弦」, 防正弦误召
"基因": ["基因", "遗传", "DNA", "染色体"],
"大气环流": ["大气环流", "三圈环流", "气压带", "风带"],
"动量": ["动量", "动量守恒", "冲量"],
"电磁感应": ["电磁感应", "感应电流", "法拉第"],
"函数": ["函数", "定义域", "值域", "单调性"],
"数列": ["数列", "等差", "等比", "求和"],
"立体几何": ["立体几何", "空间距离", "二面角", "线面角"],
"化学平衡": ["化学平衡", "平衡移动", "勒夏特列"],
"原电池": ["原电池", "电极反应", "电化学"],
]

/// 考点匹配：分词（按 2 字滑窗 + 同义词扩展）+ 子串命中 + 兜底推荐。
func matchQuestions(keyword: String, pool poolAll: [PracticeQuestion], subject: String = "全部") -> [(question: PracticeQuestion, score: Int)] {
let kw = keyword.trimmingCharacters(in:.whitespacesAndNewlines)
let poolAll2 = poolAll.filter { !$0.matchExcluded }
let pool = subject == "全部" ? poolAll2 : poolAll2.filter { $0.subject.contains(subject) }
guard !kw.isEmpty else { return [] }
var terms: Set<String> = [kw]
for (key, syns) in topicSynonyms {
if kw.contains(key) || syns.contains(where: { kw.contains($0)}) {
terms.formUnion(syns)
terms.insert(key)
}
}
// 2 字滑窗分词
let chars = Array(kw)
if chars.count >= 2 {
for i in 0..<(chars.count - 1) { terms.insert(String(chars[i...i + 1]))}
}
var scored: [(PracticeQuestion, Int)] = []
for q in pool {
let hay = q.stem + " " + q.chapter + " " + q.tags.joined(separator: " ") + " " + q.checkpointTags.joined(separator: " ") + " " + q.subject
var score = 0
for t in terms where t.count >= 2 {
if hay.contains(t) { score += t.count * 2}
}
if hay.contains(kw) { score += 10}
if score > 0 { scored.append((q, score))}
}
scored.sort { $0.1 > $1.1}
if scored.isEmpty {
// 兜底：按任一单字命中推荐前 10 条，避免“出不了题”
var fallback: [(PracticeQuestion, Int)] = []
for q in pool {
let hay = q.stem + q.chapter + q.tags.joined() + q.checkpointTags.joined()
let hits = chars.filter { hay.contains($0)}.count
if hits > 0 { fallback.append((q, hits))}
}
fallback.sort { $0.1 > $1.1}
return Array(fallback.prefix(10)).map { ($0.0, $0.1)}
}
return scored // 全量真实匹配，不设上限；列表分页加载
}

// MARK: - 套题 / 单题 PDF 生成（UIGraphicsPDFRenderer，纯本地）
// v9.50 Lane F：单题与批量套卷共用同一生成器。排版分区：标题/元信息 →
// 试题（题号+题型+题干+选项）→ 另起一页「参考答案与解析」（答案+解析逐题）。
// 公式经 MathPDFDrawer 按节点真绘制（分数横杠上下/指数右上角/log 下标/
// 根号横线，与 App 内 RichMathText 同口径）；逐行折行分页，长题干/
// 长解析跨页不截断；文件名用重命名后的标题（清洗非法字符）+ 时间戳防重名。

enum PDFBuilder {
    /// 生成内容模式：题目卷只含题干/选项（不含答案，防做题时瞥见）、
    /// 答案卷只含参考答案与解析、combined 为题目+答案另页分区（旧行为，默认兼容旧调用）。
    enum Mode {
        case questionsOnly
        case answersOnly
        case combined
    }

    /// 生成 PDF 并存入 Documents/GeneratedSets，返回文件 URL（失败 nil）。
    static func makeQuestionsPDF(title: String, questions: [PracticeQuestion],
                                 mode: Mode = .combined) -> URL? {
        guard !questions.isEmpty else { return nil }
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
            .appendingPathComponent("GeneratedSets")
        guard let dir else { return nil }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let safeTitle = title
            .components(separatedBy: CharacterSet(charactersIn: "\\/:*?\"<>|\n\r\t"))
            .joined(separator: "_")
            .trimmingCharacters(in: .whitespaces)
        let base = safeTitle.isEmpty ? "合成套题" : String(safeTitle.prefix(60))
        let filename = "\(base)-\(Int(Date().timeIntervalSince1970)).pdf"
        let url = dir.appendingPathComponent(filename)
        let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842) // A4
        let margin: CGFloat = 48
        let contentWidth = pageRect.width - margin * 2
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        let titleAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 20)]
        let sectionAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 16)]
        let metaAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 12),
                                                        .foregroundColor: UIColor.secondaryLabel]
        let bodyAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 13)]
        let smallAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 12),
                                                         .foregroundColor: UIColor.secondaryLabel]

        do {
            try renderer.writePDF(to: url) { ctx in
                var pageNo = 0
                var y: CGFloat = margin
                func beginPage() {
                    ctx.beginPage()
                    pageNo += 1
                    y = margin
                    let footer = "第 \(pageNo) 页"
                    let fw = (footer as NSString).size(withAttributes: smallAttrs).width
                    (footer as NSString).draw(
                        at: CGPoint(x: (pageRect.width - fw) / 2, y: pageRect.height - 36),
                        withAttributes: smallAttrs)
                }
                func drawBlock(_ text: String, attrs: [NSAttributedString.Key: Any],
                               indent: CGFloat = 0, lineHeight: CGFloat, spacingAfter: CGFloat) {
                    // 公式真绘制：原文（含 $...$/½/斜杠分数）交 MathPDFDrawer
                    // 规范化+节点绘制，不再先降为 renderMixed 纯文本。
                    let uiFont = attrs[.font] as? UIFont
                        ?? UIFont.systemFont(ofSize: 13)
                    let isBold = uiFont.fontDescriptor.symbolicTraits
                        .contains(.traitBold)
                    let color = attrs[.foregroundColor] as? UIColor ?? .black
                    let width = contentWidth - indent
                    for line in MathPDFDrawer.lines(text: text, width: width,
                                                    fontSize: uiFont.pointSize,
                                                    bold: isBold) {
                        let height = max(line.height + 2, lineHeight)
                        if y + height > pageRect.height - margin {
                            beginPage()
                        }
                        MathPDFDrawer.draw(
                            line: line,
                            at: CGPoint(x: margin + indent, y: y),
                            fontSize: uiFont.pointSize, bold: isBold,
                            color: color)
                        y += height
                    }
                    y += spacingAfter
                }

                beginPage()
                drawBlock(title, attrs: titleAttrs, lineHeight: 26, spacingAfter: 4)
                let modeLabel: String
                switch mode {
                case .questionsOnly: modeLabel = "题目卷"
                case .answersOnly: modeLabel = "答案卷"
                case .combined: modeLabel = "合成套题"
                }
                let meta = "StudyBot \(modeLabel) · 共 \(questions.count) 题 · "
                    + DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short)
                drawBlock(meta, attrs: metaAttrs, lineHeight: 16, spacingAfter: 14)

                // 试题部分：只含题干与选项，答案解析在后面分区，避免做题时瞥见答案。
                // answersOnly（答案卷）整段跳过，不留空白页。
                if mode != .answersOnly {
                for (idx, q) in questions.enumerated() {
                    let head = "\(idx + 1). （\(q.type)）" + q.stem
                    drawBlock(head, attrs: bodyAttrs, lineHeight: 19, spacingAfter: 4)
                    // 题图矢量绘制（2026-12-12 修复：PDF 此前无图）
                    if let figure = q.figure, !figure.isEmpty {
                        let figW = min(contentWidth, 420)
                        let figH = figW / SVGFigureDrawer.aspect(figure)
                        if y + figH > pageRect.height - margin { beginPage() }
                        SVGFigureDrawer.draw(
                            figure,
                            in: CGRect(x: margin + (contentWidth - figW) / 2, y: y,
                                       width: figW, height: figH),
                            ctx: ctx.cgContext)
                        y += figH + 8
                    }
                    if let note = q.figureNote, !note.isEmpty {
                        drawBlock(note, attrs: smallAttrs, indent: 18,
                                  lineHeight: 16, spacingAfter: 2)
                    }
                    for opt in q.options {
                        drawBlock(opt, attrs: bodyAttrs,
                                  indent: 18, lineHeight: 19, spacingAfter: 2)
                    }
                    if let source = q.source,
                       !source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        drawBlock("来源：\(source)", attrs: smallAttrs,
                                  indent: 18, lineHeight: 16, spacingAfter: 2)
                    }
                    y += 10
                }
                }

                // 参考答案与解析：combined 另起一页逐题分区；answersOnly 紧跟标题；
                // questionsOnly（题目卷）整段跳过，答案不进文件。
                if mode != .questionsOnly {
                if mode == .combined { beginPage() }
                drawBlock("参考答案与解析", attrs: sectionAttrs, lineHeight: 22, spacingAfter: 12)
                for (idx, q) in questions.enumerated() {
                    let answer = q.answer.trimmingCharacters(in: .whitespacesAndNewlines)
                    drawBlock("\(idx + 1). 答案：\(answer.isEmpty ? "见解析" : answer)",
                              attrs: bodyAttrs, lineHeight: 19, spacingAfter: 2)
                    let analysis = q.analysis.trimmingCharacters(in: .whitespacesAndNewlines)
                    drawBlock("解析：\(analysis.isEmpty ? "本题暂无解析。" : analysis)",
                              attrs: bodyAttrs, indent: 18, lineHeight: 19, spacingAfter: 12)
                }
                }
            }
            return url
        } catch {
            return nil
        }
    }
}

// MARK: - 结构化真题索引 papers-structured/index.json（增量加载用）
struct StructuredPaperIndex: Decodable {
    var papers: [StructuredPaperIndexEntry]
    var totalQuestions: Int?
}
struct StructuredPaperIndexEntry: Decodable {
    var id: String
    var file: String
    /// 该套真题在 papers-index.json 中的条目 id（试卷/答案条目），预览映射用；旧数据缺字段为 nil。
    var paperIndexIds: [String]?
}

// MARK: - 题图 SVG 矢量绘制（PDF 用，2026-12-12 图示缺陷修复）
// 支持补图引擎产出的 SVG 子集: line/circle/ellipse/rect/polyline/polygon/
// path(M L H V C Q Z)/text, 属性 stroke/fill/stroke-width/stroke-dasharray/
// font-size/text-anchor。未知元素跳过, 不中断 PDF 生成。
enum SVGFigureDrawer {
    static func aspect(_ svg: String) -> CGFloat {
        guard let r = svg.range(of: "viewBox=\"") else { return 360.0 / 260.0 }
        let rest = svg[r.upperBound...]
        guard let e = rest.firstIndex(of: "\"") else { return 360.0 / 260.0 }
        let p = rest[..<e].split(separator: " ").compactMap { Double($0) }
        guard p.count == 4, p[2] > 0, p[3] > 0 else { return 360.0 / 260.0 }
        return CGFloat(p[2] / p[3])
    }

    private static func attrs(_ tag: String) -> [String: String] {
        var out: [String: String] = [:]
        let pattern = "([\\w-]+)=\"([^\"]*)\""
        guard let re = try? NSRegularExpression(pattern: pattern) else { return out }
        let ns = tag as NSString
        for m in re.matches(in: tag, range: NSRange(location: 0, length: ns.length)) {
            out[ns.substring(with: m.range(at: 1))] = ns.substring(with: m.range(at: 2))
        }
        return out
    }

    private static func color(_ s: String?) -> UIColor? {
        guard let s, s != "none", !s.isEmpty else { return nil }
        let named: [String: UIColor] = ["black": .black, "white": .white, "red": .red,
                                        "blue": .blue, "gray": .gray, "grey": .gray]
        if let c = named[s.lowercased()] { return c }
        if s.hasPrefix("#"), s.count == 7, let v = UInt64(s.dropFirst(), radix: 16) {
            return UIColor(red: CGFloat((v >> 16) & 0xff) / 255,
                           green: CGFloat((v >> 8) & 0xff) / 255,
                           blue: CGFloat(v & 0xff) / 255, alpha: 1)
        }
        if s.hasPrefix("#"), s.count == 4 {
            let h = Array(s.dropFirst())
            if let r = UInt64(String(repeating: h[0], count: 2), radix: 16),
               let g = UInt64(String(repeating: h[1], count: 2), radix: 16),
               let b = UInt64(String(repeating: h[2], count: 2), radix: 16) {
                return UIColor(red: CGFloat(r) / 255, green: CGFloat(g) / 255,
                               blue: CGFloat(b) / 255, alpha: 1)
            }
        }
        return .black
    }

    /// 在 rect 内等比绘制 SVG（白底）。
    static func draw(_ svg: String, in rect: CGRect, ctx: CGContext) {
        let vb: [Double] = {
            guard let r = svg.range(of: "viewBox=\"") else { return [0, 0, 360, 260] }
            let rest = svg[r.upperBound...]
            guard let e = rest.firstIndex(of: "\"") else { return [0, 0, 360, 260] }
            let p = rest[..<e].split(separator: " ").compactMap { Double($0) }
            return p.count == 4 ? p : [0, 0, 360, 260]
        }()
        let scale = min(rect.width / CGFloat(vb[2]), rect.height / CGFloat(vb[3]))
        ctx.saveGState()
        UIColor.white.setFill()
        ctx.fill(rect)
        ctx.translateBy(x: rect.minX - CGFloat(vb[0]) * scale,
                        y: rect.minY - CGFloat(vb[1]) * scale)
        ctx.scaleBy(x: scale, y: scale)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        func num(_ a: [String: String], _ k: String, _ d: Double = 0) -> CGFloat {
            CGFloat(Double(a[k] ?? "") ?? d)
        }
        func style(_ a: [String: String], defaultFill: Bool) {
            ctx.setLineWidth(CGFloat(Double(a["stroke-width"] ?? "") ?? 1.5))
            if let dash = a["stroke-dasharray"] {
                let parts = dash.split(whereSeparator: { $0 == "," || $0 == " " })
                    .compactMap { Double($0) }.map { CGFloat($0) }
                ctx.setLineDash(phase: 0, lengths: parts)
            } else {
                ctx.setLineDash(phase: 0, lengths: [])
            }
            _ = defaultFill
        }
        func paint(_ a: [String: String], defaultFill: Bool = false) {
            let fill = color(a["fill"]) ?? (defaultFill ? .black : nil)
            let stroke = color(a["stroke"]) ?? (a["stroke"] == "none" ? nil : .black)
            if let fill, let stroke {
                ctx.setFillColor(fill.cgColor); ctx.setStrokeColor(stroke.cgColor)
                ctx.drawPath(using: .fillStroke)
            } else if let fill {
                ctx.setFillColor(fill.cgColor); ctx.fillPath()
            } else if let stroke {
                ctx.setStrokeColor(stroke.cgColor); ctx.strokePath()
            } else {
                ctx.beginPath()
            }
        }
        func points(_ s: String) -> [CGPoint] {
            let nums = s.split(whereSeparator: { $0 == "," || $0 == " " })
                .compactMap { Double($0) }
            return stride(from: 0, to: nums.count - 1, by: 2)
                .map { CGPoint(x: nums[$0], y: nums[$0 + 1]) }
        }

        let tagPattern = "<(line|circle|ellipse|rect|polyline|polygon|path|text)\\b([^>]*?)(/>|>([^<]*)</\\1>)"
        guard let re = try? NSRegularExpression(pattern: tagPattern) else {
            ctx.restoreGState(); return
        }
        let ns = svg as NSString
        for m in re.matches(in: svg, range: NSRange(location: 0, length: ns.length)) {
            let name = ns.substring(with: m.range(at: 1))
            let a = attrs(ns.substring(with: m.range(at: 2)))
            style(a, defaultFill: false)
            switch name {
            case "line":
                ctx.beginPath()
                ctx.move(to: CGPoint(x: num(a, "x1"), y: num(a, "y1")))
                ctx.addLine(to: CGPoint(x: num(a, "x2"), y: num(a, "y2")))
                paint(a)
            case "circle":
                let r = num(a, "r")
                ctx.beginPath()
                ctx.addEllipse(in: CGRect(x: num(a, "cx") - r, y: num(a, "cy") - r,
                                          width: r * 2, height: r * 2))
                paint(a)
            case "ellipse":
                ctx.beginPath()
                ctx.addEllipse(in: CGRect(x: num(a, "cx") - num(a, "rx"),
                                          y: num(a, "cy") - num(a, "ry"),
                                          width: num(a, "rx") * 2, height: num(a, "ry") * 2))
                paint(a)
            case "rect":
                ctx.beginPath()
                ctx.addRect(CGRect(x: num(a, "x"), y: num(a, "y"),
                                   width: num(a, "width"), height: num(a, "height")))
                paint(a)
            case "polyline", "polygon":
                let pts = points(a["points"] ?? "")
                guard let first = pts.first else { continue }
                ctx.beginPath(); ctx.move(to: first)
                pts.dropFirst().forEach { ctx.addLine(to: $0) }
                if name == "polygon" { ctx.closePath() }
                paint(a)
            case "path":
                ctx.beginPath()
                var cur = CGPoint.zero
                var start = CGPoint.zero
                let tokens = (a["d"] ?? "").replacingOccurrences(
                    of: "([MLHVCQZmlhvcqz])", with: " $1 ", options: .regularExpression)
                    .split(whereSeparator: { $0 == "," || $0 == " " }).map(String.init)
                var i = 0
                func nextNum() -> CGFloat {
                    defer { i += 1 }
                    return CGFloat(Double(i < tokens.count ? tokens[i] : "0") ?? 0)
                }
                while i < tokens.count {
                    let t = tokens[i]; i += 1
                    switch t {
                    case "M":
                        cur = CGPoint(x: nextNum(), y: nextNum()); start = cur
                        ctx.move(to: cur)
                        while i < tokens.count, Double(tokens[i]) != nil {
                            cur = CGPoint(x: nextNum(), y: nextNum()); ctx.addLine(to: cur)
                        }
                    case "L":
                        while i < tokens.count, Double(tokens[i]) != nil {
                            cur = CGPoint(x: nextNum(), y: nextNum()); ctx.addLine(to: cur)
                        }
                    case "H":
                        while i < tokens.count, Double(tokens[i]) != nil {
                            cur.x = nextNum(); ctx.addLine(to: cur)
                        }
                    case "V":
                        while i < tokens.count, Double(tokens[i]) != nil {
                            cur.y = nextNum(); ctx.addLine(to: cur)
                        }
                    case "C":
                        while i < tokens.count, Double(tokens[i]) != nil {
                            let c1 = CGPoint(x: nextNum(), y: nextNum())
                            let c2 = CGPoint(x: nextNum(), y: nextNum())
                            cur = CGPoint(x: nextNum(), y: nextNum())
                            ctx.addCurve(to: cur, control1: c1, control2: c2)
                        }
                    case "Q":
                        while i < tokens.count, Double(tokens[i]) != nil {
                            let c = CGPoint(x: nextNum(), y: nextNum())
                            cur = CGPoint(x: nextNum(), y: nextNum())
                            ctx.addQuadCurve(to: cur, control: c)
                        }
                    case "Z", "z":
                        ctx.closePath(); cur = start
                    default:
                        break
                    }
                }
                paint(a)
            case "text":
                // SVG 文本实体必须解码再绘制（B&#x27; → B′、pH&lt;4.6 → pH<4.6），
                // 此前原样 drawText 是合成套题 PDF 顶点乱码的根源。
                let rawContent = m.range(at: 4).location != NSNotFound
                    ? ns.substring(with: m.range(at: 4)) : ""
                let content = LatexRenderer.renderMixed(rawContent)
                    .replacingOccurrences(
                        of: "([A-Za-z])'", with: "$1′",
                        options: .regularExpression)
                guard !content.isEmpty else { continue }
                let size = CGFloat(Double(a["font-size"] ?? "") ?? 13)
                let font = UIFont.systemFont(ofSize: size)
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: color(a["fill"]) ?? .black,
                ]
                let w = (content as NSString).size(withAttributes: attrs).width
                var x = num(a, "x")
                if a["text-anchor"] == "middle" { x -= w / 2 }
                if a["text-anchor"] == "end" { x -= w }
                (content as NSString).draw(
                    at: CGPoint(x: x, y: num(a, "y") - size), withAttributes: attrs)
            default:
                break
            }
        }
        ctx.restoreGState()
    }
}
