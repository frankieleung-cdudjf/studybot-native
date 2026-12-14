// StudyBot 本机「搜集入库」（方案 A，入口在搜索页，2026-12-13 Victoria 拍板）
//
// 流程：选科目 → 内置浏览器预填搜索词找公开试卷 → 下载/导入进「待入库」
// → 一键转录入库：用用户自己的 API Key 两遍调用（第一遍逐题转录 JSON，
// 第二遍只给题干独立求解并与原答案对照）→ 合格题进本机题库
// （Documents/LocalQuestions/local-questions.json），立刻并入考点匹配池。
//
// 准确度闸门（不降格）：印刷错误 / 转录不清 / 答案不一致 / 重复 → 跳过并
// 逐题明示原因，绝不编造、绝不静默丢弃；无原答案的标「自做参考答案」；
// 图依赖但无图的题 matchExcluded=true 入库并明示不进考点匹配池，
// 绝不写占位图示说明。无 Key 时只明示去设置填自己的 Key，不假装转录。
// 科目边界：只收数/英/物/化/生，不收语文/地理。

import SwiftUI
import Foundation
import PDFKit
import UIKit
import UniformTypeIdentifiers
import CryptoKit

// MARK: - 本机题模型（PracticeQuestion 兼容 + 来源追溯）

struct LocalQuestion: Codable, Equatable, Identifiable, Hashable {
var id: String // 恒为 local- 前缀，收藏/错题/引用计数按 id 自动生效
var subject: String // 数学/英语/物理/化学/生物
var chapter: String = ""
var type: String = "解答题"
var stem: String = ""
var options: [String] = []
var answer: String = ""
var analysis: String = ""
var score: Double = 0
var tags: [String] = []
var checkpointTags: [String] = [] // 多考点标签（挂二级考点体系，含联合标签）
var sourceFilename: String = ""
var sourceURL: String = ""
var ingestedAtEpochMs: Int64 = 0
var selfMadeAnswer: Bool = false // 无原答案、自做参考答案时为 true
var figureNote: String? = nil
var matchExcluded: Bool = false // 图依赖但无图：入库但不进考点匹配池

enum CodingKeys: String, CodingKey {
case id, subject, chapter, type, stem, options, answer, analysis, score
case tags, checkpointTags, sourceFilename, sourceURL, ingestedAtEpochMs
case selfMadeAnswer, figureNote, matchExcluded
}

init(id: String, subject: String, chapter: String = "", type: String = "解答题",
stem: String = "", options: [String] = [], answer: String = "",
analysis: String = "", score: Double = 0, tags: [String] = [],
checkpointTags: [String] = [], sourceFilename: String = "",
sourceURL: String = "", ingestedAtEpochMs: Int64 = 0,
selfMadeAnswer: Bool = false, figureNote: String? = nil,
matchExcluded: Bool = false) {
self.id = id; self.subject = subject; self.chapter = chapter
self.type = type; self.stem = stem; self.options = options
self.answer = answer; self.analysis = analysis; self.score = score
self.tags = tags; self.checkpointTags = checkpointTags
self.sourceFilename = sourceFilename; self.sourceURL = sourceURL
self.ingestedAtEpochMs = ingestedAtEpochMs
self.selfMadeAnswer = selfMadeAnswer; self.figureNote = figureNote
self.matchExcluded = matchExcluded
}

init(from decoder: Decoder) throws {
let c = try decoder.container(keyedBy: CodingKeys.self)
id = try c.decodeIfPresent(String.self, forKey:.id) ?? ""
subject = try c.decodeIfPresent(String.self, forKey:.subject) ?? ""
chapter = try c.decodeIfPresent(String.self, forKey:.chapter) ?? ""
type = try c.decodeIfPresent(String.self, forKey:.type) ?? "解答题"
stem = try c.decodeIfPresent(String.self, forKey:.stem) ?? ""
options = try c.decodeIfPresent([String].self, forKey:.options) ?? []
answer = try c.decodeIfPresent(String.self, forKey:.answer) ?? ""
analysis = try c.decodeIfPresent(String.self, forKey:.analysis) ?? ""
score = try c.decodeIfPresent(Double.self, forKey:.score) ?? 0
tags = try c.decodeIfPresent([String].self, forKey:.tags) ?? []
checkpointTags = try c.decodeIfPresent([String].self, forKey:.checkpointTags) ?? []
sourceFilename = try c.decodeIfPresent(String.self, forKey:.sourceFilename) ?? ""
sourceURL = try c.decodeIfPresent(String.self, forKey:.sourceURL) ?? ""
ingestedAtEpochMs = try c.decodeIfPresent(Int64.self, forKey:.ingestedAtEpochMs) ?? 0
selfMadeAnswer = try c.decodeIfPresent(Bool.self, forKey:.selfMadeAnswer) ?? false
figureNote = try c.decodeIfPresent(String.self, forKey:.figureNote)
matchExcluded = try c.decodeIfPresent(Bool.self, forKey:.matchExcluded) ?? false
}

/// 转统一练习题，进考点匹配池（matchExcluded 由 matchQuestions 过滤）。
var practiceQuestion: PracticeQuestion {
var source = "本机搜集"
if !sourceFilename.isEmpty { source += " · \(sourceFilename)"}
if selfMadeAnswer { source += " · 自做参考答案"}
return PracticeQuestion(
id: id, no: nil, subject: subject,
chapter: chapter.isEmpty ? "本机搜集" : chapter,
type: type, stem: stem, options: options, answer: answer,
analysis: analysis, score: score, tags: tags,
checkpointTags: checkpointTags, source: source,
figure: nil, figureNote: figureNote,
matchExcluded: matchExcluded, year: 0, sourceKind: "本机搜集")
}
}

// MARK: - 本机题库持久化（Documents/LocalQuestions/local-questions.json）

enum LocalQuestionStore {
private static var cache: [LocalQuestion]?
private static var cacheMtime: Date?

static func fileURL() -> URL {
let docs = FileManager.default.urls(for:.documentDirectory, in:.userDomainMask).first
?? FileManager.default.temporaryDirectory
let dir = docs.appendingPathComponent("LocalQuestions")
try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
return dir.appendingPathComponent("local-questions.json")
}

static func load() -> [LocalQuestion] {
let url = fileURL()
let mtime = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
if let cache, cacheMtime == mtime { return cache}
guard let data = try? Data(contentsOf: url),
let list = try? JSONDecoder().decode([LocalQuestion].self, from: data) else {
cache = []; cacheMtime = mtime
return []
}
cache = list; cacheMtime = mtime
return list
}

static func save(_ list: [LocalQuestion]) throws {
let enc = JSONEncoder()
enc.outputFormatting = [.prettyPrinted,.sortedKeys,.withoutEscapingSlashes]
try enc.encode(list).write(to: fileURL(), options:.atomic)
cache = list
cacheMtime = (try? FileManager.default.attributesOfItem(atPath: fileURL().path))?[.modificationDate] as? Date
}

/// 追加入库（按 id 与归一化题干双重去重），返回实际新增条数。
@discardableResult
static func append(_ newOnes: [LocalQuestion]) throws -> Int {
var list = load()
var ids = Set(list.map { $0.id})
var stems = Set(list.map { normalizedStem($0.stem)})
var added = 0
for q in newOnes where !ids.contains(q.id) && !stems.contains(normalizedStem(q.stem)) {
list.append(q); ids.insert(q.id); stems.insert(normalizedStem(q.stem)); added += 1
}
if added > 0 { try save(list)}
return added
}

/// 题干归一化（查重口径）：只留字母/数字/汉字，去空白标点与公式符号后小写。
static func normalizedStem(_ s: String) -> String {
var view = String.UnicodeScalarView()
view.append(contentsOf: s.unicodeScalars.filter {
CharacterSet.alphanumerics.contains($0)
})
return String(view).lowercased()
}

/// 稳定 id：local- + 归一化题干 SHA-256 前 16 位十六进制，同题重复入库同 id。
static func makeId(subject: String, stem: String) -> String {
let digest = SHA256.hash(data: Data((subject + "|" + normalizedStem(stem)).utf8))
return "local-" + String(digest.map { String(format: "%02x", $0)}.joined().prefix(16))
}
}

// MARK: - 公式清洗（横杠分数：Unicode 分数与斜杠分数 → \frac）

enum FormulaCleaner {
static func clean(_ s: String) -> String {
var out = s
let unicodeFractions: [(String, String)] = [
("½", "\\frac{1}{2}"), ("¼", "\\frac{1}{4}"), ("¾", "\\frac{3}{4}"),
("⅓", "\\frac{1}{3}"), ("⅔", "\\frac{2}{3}"), ("⅛", "\\frac{1}{8}"),
("⅜", "\\frac{3}{8}"), ("⅝", "\\frac{5}{8}"), ("⅞", "\\frac{7}{8}"),
("⅕", "\\frac{1}{5}"), ("⅖", "\\frac{2}{5}"), ("⅗", "\\frac{3}{5}"),
("⅘", "\\frac{4}{5}"), ("⅙", "\\frac{1}{6}"), ("⅚", "\\frac{5}{6}"),
]
for (from, to) in unicodeFractions {
out = out.replacingOccurrences(of: from, with: to)
}
// 纯数字斜杠分数 1/2、3.5/2 → \frac{1 }{2}；单位 m/s、km/h 不动（非数字开头）。
out = replace(pattern: #"(?<![\w.\\])(\d+(?:\.\d+)?)\s*/\s*(\d+(?:\.\d+)?)(?![\w.])"#,
in: out, template: "\\\\frac{$1}{$2}")
// 括号式斜杠分数 (a+b)/(c+d) → \frac{a+b }{c+d}
out = replace(pattern: #"\(([^()]{1,40})\)\s*/\s*\(([^()]{1,40})\)"#,
in: out, template: "\\\\frac{$1}{$2}")
return out
}

private static func replace(pattern: String, in s: String, template: String) -> String {
guard let re = try? NSRegularExpression(pattern: pattern) else { return s}
return re.stringByReplacingMatches(
in: s, range: NSRange(s.startIndex..., in: s), withTemplate: template)
}
}

// MARK: - 转录入库服务（两遍调用 + 准确度闸门）

struct CollectItemResult: Identifiable {
var id = UUID()
var title: String
var ingested: Bool
var reason: String
}

enum CollectIngestError: LocalizedError {
case unsupportedFile(String)
case noText(String)
case badModelJSON(String)
var errorDescription: String? {
switch self {
case .unsupportedFile(let m): return m
case .noText(let m): return m
case .badModelJSON(let m): return m
}
}
}

enum CollectIngestService {
static let subjects = ["数学", "英语", "物理", "化学", "生物"]

static func searchTemplate(subject: String) -> String {
let year = Calendar.current.component(.year, from: Date())
return "\(year) 高三\(subject)模拟卷 PDF"
}

private static let transcribeSystemPrompt = """
你是高中试卷转录员。把用户给出的试卷文本逐题转录为结构化 JSON，只输出一个 JSON 对象，不要输出任何 JSON 之外的文字，不要用 ``` 包裹。
字段：{"questions":[{"no":题号数字或0,"type":"单选题/多选题/填空题/判断题/解答题/实验题/写作题等","stem":"完整题干","options":["A. …","B. …"],"originalAnswer":"原卷给出的参考答案，没有则空字符串","analysis":"原卷解析，没有则空字符串","checkpointTags":["多考点标签，尽量具体，如导数、隐零点、切线放缩；一题多个，含跨考点联合标签"],"figureDependent":true或false（题干依赖图形/图表才能作答为true）,"figureNote":"图依赖时用文字转述图中关键信息（拓扑/关键点/数据），否则空字符串","printingError":true或false（题干自相矛盾/条件缺失等印刷错误为true）,"unclear":true或false（转录不清/缺字到无法确定题意为true）,"score":分值数字或0}]}
规则：忠实转录，不补题、不改题、不编造答案；材料题把材料并入题干；公式一律用 $...$ 包裹，分数必须写成 \\frac{分子}{分母} 横杠上下结构，禁止 1/2 等斜杠分数与 ½ 等 Unicode 分数，指数写成上标如 x^{2}，根号用 \\sqrt{...}；JSON 字符串内反斜杠按 JSON 规则转义。
"""

private static let solveSystemPrompt = """
你是独立复核的解题者。用户只给你题干（和选项），没有原答案。请独立求解，只输出一个 JSON 对象，不要输出任何 JSON 之外的文字，不要用 ``` 包裹。
字段：{"answer":"你的最终答案（选择题只写字母如 B 或 ABC；填空/解答写最终结果）","analysis":"完整解答过程，公式用 $...$ 包裹、分数用 \\frac{分子}{分母} 禁斜杠分数、指数上标","solvable":true或false（题干条件不足/自相矛盾无法求解为false）}
"""

/// 对一批待入库文件逐个转录入库。existingStems 为内置匹配池+本机库的归一化题干集（查重）。
/// progress 在主线程回调阶段文案。返回逐题结果（入库/跳过及原因）。
static func ingest(records: [DownloadRecord], urls: [String: URL], subject: String,
provider: String, apiKey: String, model: String,
existingStems: Set<String>,
progress: @escaping (String) -> Void) async -> [CollectItemResult] {
var results: [CollectItemResult] = []
var seenStems = existingStems
var toSave: [LocalQuestion] = []
for record in records {
guard let url = urls[record.id] else {
results.append(CollectItemResult(title: record.title, ingested: false,
reason: "文件不存在或尚未下载完成，已跳过"))
continue
}
progress("正在处理「\(record.title)」…")
do {
let extracted = try await extractText(url: url, provider: provider)
if let note = extracted.note {
progress(note)
results.append(CollectItemResult(title: record.title, ingested: false, reason: note))
}
let chunks = chunkText(extracted.text)
var fileQuestions = 0
for (idx, chunk) in chunks.enumerated() {
progress("「\(record.title)」第 \(idx + 1)/\(chunks.count) 段转录中…")
let drafts = try await transcribe(chunk: chunk, subject: subject,
provider: provider, apiKey: apiKey,
model: model,
imageBase64: idx == 0 ? extracted.imageBase64 : nil)
for draft in drafts {
fileQuestions += 1
let label = "\(record.title) · 第\(draft.no > 0 ? "\(draft.no)" : "\(fileQuestions)")题"
let outcome = await verifyAndBuild(
draft: draft, subject: subject, record: record,
provider: provider, apiKey: apiKey, model: model,
seenStems: seenStems)
switch outcome {
case .ingested(let q, let note):
seenStems.insert(LocalQuestionStore.normalizedStem(q.stem))
toSave.append(q)
results.append(CollectItemResult(title: label, ingested: true, reason: note))
case .skipped(let reason):
results.append(CollectItemResult(title: label, ingested: false, reason: reason))
}
}
}
if fileQuestions == 0 {
results.append(CollectItemResult(title: record.title, ingested: false,
reason: "未转录出任何题目（文本可能不是试卷），已跳过"))
}
} catch {
results.append(CollectItemResult(
title: record.title, ingested: false,
reason: "处理失败：\(error.localizedDescription)"))
}
}
if !toSave.isEmpty {
do {
let added = try LocalQuestionStore.append(toSave)
if added < toSave.count {
results.append(CollectItemResult(
title: "本机题库", ingested: false,
reason: "\(toSave.count - added) 题与本机库已有题重复，未重复入库"))
}
} catch {
results.append(CollectItemResult(
title: "本机题库", ingested: false,
reason: "写入本机题库失败：\(error.localizedDescription)"))
}
}
return results
}

// MARK: 文本抽取（PDFKit / OCR / 豆包视觉）

private struct Extracted { var text: String; var imageBase64: String?; var note: String? = nil }

private static func extractText(url: URL, provider: String) async throws -> Extracted {
let ext = url.pathExtension.lowercased()
if ext == "pdf" {
guard let doc = PDFDocument(url: url) else {
throw CollectIngestError.noText("PDF 无法打开（可能损坏或加密）")
}
var pages: [String] = []
for i in 0..<doc.pageCount {
if let s = doc.page(at: i)?.string { pages.append(s)}
}
let text = pages.joined(separator: "\n")
if text.trimmingCharacters(in:.whitespacesAndNewlines).count >= 80 {
return Extracted(text: text, imageBase64: nil)
}
// 扫描版 PDF：渲染前 6 页走本机 OCR；豆包另附第一页图走视觉。
var ocrParts: [String] = []
var firstImageB64: String? = nil
for i in 0..<min(doc.pageCount, 6) {
guard let page = doc.page(at: i) else { continue}
let bounds = page.bounds(for:.mediaBox)
let scale: CGFloat = 1600 / max(bounds.width, 1)
let size = CGSize(width: bounds.width * scale, height: bounds.height * scale)
let image = page.thumbnail(of: size, for:.mediaBox)
if i == 0, provider == "豆包" {
firstImageB64 = PhotoSolveService.jpegData(
of: PhotoSolveService.normalizedImage(image))?.base64EncodedString()
}
if let t = try? await PhotoSolveService.recognizeText(in: image),
!t.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty {
ocrParts.append(t)
}
}
let ocrText = ocrParts.joined(separator: "\n")
// v10 扫描 PDF 超 6 页明示只处理前 6 页，不静默截断
let truncNote = doc.pageCount > 6
? "扫描版 PDF 共 \(doc.pageCount) 页，本次只 OCR 前 6 页，第 7 页起未处理（可拆分后分批导入）。"
: nil
if ocrText.trimmingCharacters(in:.whitespacesAndNewlines).count >= 40 {
return Extracted(text: ocrText, imageBase64: firstImageB64, note: truncNote)
}
if let firstImageB64 {
return Extracted(text: "（扫描版 PDF，OCR 无有效文本，请直接看图转录）",
imageBase64: firstImageB64)
}
throw CollectIngestError.noText("扫描版 PDF 无文本层且 OCR 未识别出文字，已跳过（可换清晰版或图片再试）")
}
if ["png", "jpg", "jpeg", "heic", "webp", "bmp", "gif"].contains(ext) {
guard let image = UIImage(contentsOfFile: url.path) else {
throw CollectIngestError.noText("图片无法打开")
}
let normalized = PhotoSolveService.normalizedImage(image)
let ocrText = (try? await PhotoSolveService.recognizeText(in: normalized)) ?? ""
let b64 = provider == "豆包"
? PhotoSolveService.jpegData(of: normalized)?.base64EncodedString() : nil
if ocrText.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty && b64 == nil {
throw CollectIngestError.noText("图片 OCR 未识别出文字，已跳过（豆包服务商可走视觉看图）")
}
return Extracted(text: ocrText.isEmpty ? "（请直接看图转录）" : ocrText,
imageBase64: b64)
}
if ext == "txt" || ext == "md" {
let text = (try? String(contentsOf: url, encoding:.utf8)) ?? ""
if text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty {
throw CollectIngestError.noText("文本文件为空")
}
return Extracted(text: text, imageBase64: nil)
}
throw CollectIngestError.unsupportedFile("不支持的文件类型.\(ext)，只支持 PDF / 图片 / txt")
}

/// 长文本分段（每段约 9000 字，按段落切），避免单次调用输出截断。
private static func chunkText(_ text: String, limit: Int = 9000) -> [String] {
if text.count <= limit { return [text]}
var chunks: [String] = []
var current = ""
for para in text.components(separatedBy: "\n") {
if current.count + para.count > limit && !current.isEmpty {
chunks.append(current); current = ""
}
current += para + "\n"
}
if !current.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty {
chunks.append(current)
}
return chunks.isEmpty ? [text] : chunks
}

// MARK: 第一遍转录

private struct Draft {
var no: Int = 0
var type: String = "解答题"
var stem: String = ""
var options: [String] = []
var originalAnswer: String = ""
var analysis: String = ""
var checkpointTags: [String] = []
var figureDependent: Bool = false
var figureNote: String = ""
var printingError: Bool = false
var unclear: Bool = false
var score: Double = 0
}

private static func transcribe(chunk: String, subject: String, provider: String,
apiKey: String, model: String,
imageBase64: String?) async throws -> [Draft] {
let prompt = "科目：\(subject)。请转录下面这份试卷文本中的全部题目（含原卷答案/解析，如有）：\n\n\(chunk)"
let content = try await PhotoSolveService.callChatAPI(
provider: provider, model: model, apiKey: apiKey, ocrText: "",
imageBase64: imageBase64,
systemPromptOverride: transcribeSystemPrompt,
userPrompt: prompt, maxTokens: 8192)
guard let jsonText = PhotoSolveService.extractJSONObject(from: content),
let data = jsonText.data(using:.utf8),
let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
let arr = obj["questions"] as? [[String: Any]] else {
throw CollectIngestError.badModelJSON("转录结果不是合法 JSON，已跳过本段（可重试）")
}
return arr.map { q in
var d = Draft()
d.no = (q["no"] as? NSNumber)?.intValue ?? 0
d.type = q["type"] as? String ?? "解答题"
d.stem = q["stem"] as? String ?? ""
d.options = (q["options"] as? [Any])?.compactMap { $0 as? String } ?? []
d.originalAnswer = q["originalAnswer"] as? String ?? ""
d.analysis = q["analysis"] as? String ?? ""
d.checkpointTags = (q["checkpointTags"] as? [Any])?.compactMap { $0 as? String } ?? []
d.figureDependent = (q["figureDependent"] as? NSNumber)?.boolValue ?? false
d.figureNote = q["figureNote"] as? String ?? ""
d.printingError = (q["printingError"] as? NSNumber)?.boolValue ?? false
d.unclear = (q["unclear"] as? NSNumber)?.boolValue ?? false
d.score = (q["score"] as? NSNumber)?.doubleValue ?? 0
return d
}
}

// MARK: 第二遍独立求解 + 闸门

private enum VerifyOutcome {
case ingested(LocalQuestion, String)
case skipped(String)
}

private static func verifyAndBuild(draft: Draft, subject: String, record: DownloadRecord,
provider: String, apiKey: String, model: String,
seenStems: Set<String>) async -> VerifyOutcome {
let stem = FormulaCleaner.clean(draft.stem.trimmingCharacters(in:.whitespacesAndNewlines))
if stem.isEmpty { return.skipped("转录题干为空，已跳过")}
if draft.printingError { return.skipped("印刷错误（题干自相矛盾/条件缺失），已跳过")}
if draft.unclear { return.skipped("转录不清，无法确定题意，已跳过")}
if seenStems.contains(LocalQuestionStore.normalizedStem(stem)) {
return.skipped("与内置题库/本机题库重复，已跳过")
}
// 第二遍：只给题干独立求解
var optionsText = ""
if !draft.options.isEmpty {
optionsText = "\n选项：\n" + draft.options.joined(separator: "\n")
}
let solvePrompt = "科目：\(subject)。题型：\(draft.type)。请独立求解：\n\n\(stem)\(optionsText)"
let solved: (answer: String, analysis: String, solvable: Bool)
do {
let content = try await PhotoSolveService.callChatAPI(
provider: provider, model: model, apiKey: apiKey, ocrText: "",
imageBase64: nil, systemPromptOverride: solveSystemPrompt,
userPrompt: solvePrompt, maxTokens: 4096)
guard let jsonText = PhotoSolveService.extractJSONObject(from: content),
let data = jsonText.data(using:.utf8),
let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
return.skipped("独立求解结果无法解析，无法核实，已跳过")
}
solved = (obj["answer"] as? String ?? "",
obj["analysis"] as? String ?? "",
(obj["solvable"] as? NSNumber)?.boolValue ?? true)
} catch {
return.skipped("独立求解调用失败（\(error.localizedDescription)），无法核实，已跳过")
}
if !solved.solvable || solved.answer.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty {
return.skipped("独立求解判定题干条件不足/无法求解，已跳过")
}
let original = draft.originalAnswer.trimmingCharacters(in:.whitespacesAndNewlines)
let selfMade = original.isEmpty
if !selfMade && !answersAgree(original: original, solved: solved.answer, type: draft.type) {
return.skipped("答案不一致（原答案「\(original.prefix(40))」vs 独立求解「\(solved.answer.prefix(40))」），无法核实，已跳过")
}
let answer = FormulaCleaner.clean(selfMade ? solved.answer : original)
var analysis = FormulaCleaner.clean(
draft.analysis.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty
? solved.analysis: draft.analysis)
if selfMade && !analysis.contains("自做参考答案") {
analysis = "" + analysis
}
let matchExcluded = draft.figureDependent
var figureNote: String? = nil
if matchExcluded {
let note = FormulaCleaner.clean(draft.figureNote.trimmingCharacters(in:.whitespacesAndNewlines))
figureNote = note.isEmpty
? "本题依赖图形，图无法恢复，不进考点匹配池。"
: note + "（图无法恢复，不进考点匹配池。）"
}
let q = LocalQuestion(
id: LocalQuestionStore.makeId(subject: subject, stem: stem),
subject: subject, chapter: "本机搜集", type: draft.type,
stem: stem,
options: draft.options.map { FormulaCleaner.clean($0)},
answer: answer, analysis: analysis, score: draft.score,
tags: [], checkpointTags: draft.checkpointTags,
sourceFilename: record.filename, sourceURL: "",
ingestedAtEpochMs: Int64(Date().timeIntervalSince1970 * 1000),
selfMadeAnswer: selfMade, figureNote: figureNote,
matchExcluded: matchExcluded)
var note = selfMade ? "已入库（自做参考答案）" : "已入库（双验一致）"
if matchExcluded { note += "；图无法恢复，不进考点匹配池"}
return.ingested(q, note)
}

/// 答案对照：选择题比字母集合；其余归一化后相等或一方包含另一方核心串。
static func answersAgree(original: String, solved: String, type: String) -> Bool {
func letters(_ s: String) -> Set<Character> {
Set(s.uppercased().filter { ("A"..."H").contains($0)})
}
if type.contains("选") {
let a = letters(original), b = letters(solved)
if !a.isEmpty && !b.isEmpty { return a == b }
}
func norm(_ s: String) -> String {
LocalQuestionStore.normalizedStem(
s.replacingOccurrences(of: "\\frac", with: "")
.replacingOccurrences(of: "$", with: ""))
}
let a = norm(original), b = norm(solved)
if a.isEmpty || b.isEmpty { return false}
if a == b { return true}
// 主观题原答案常为长文本：独立求解的核心结果串被原答案包含即视为一致，
// 反之不算（避免短串误判）。短答案（≤12 归一字符）要求严格相等已在上面处理，
// 这里只对较长原答案做包含判定。
if a.count > 12 && b.count >= 2 && a.contains(b) { return true}
return false
}
}

// MARK: - 搜集入库页

struct CollectIngestView: View {
@EnvironmentObject private var store: DataStore
@EnvironmentObject private var downloads: DownloadManager
@EnvironmentObject private var favorites: FavoritesStore
@AppStorage("collectSubject") private var subject = "数学"
@State private var showBrowser = false
@State private var showImporter = false
@State private var selectedIds: Set<String> = []
@State private var running = false
@State private var progressText = ""
@State private var results: [CollectItemResult] = []
@State private var message: String?
@State private var localCount = 0
@State private var localExcludedCount = 0

private var pending: [DownloadRecord] {
downloads.records.filter { $0.group == "浏览器" || $0.group == "待入库"}
}
private var hasKey: Bool {
!favorites.apiKey.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty
}
private var selectedRecords: [DownloadRecord] {
pending.filter { selectedIds.contains($0.id) && downloads.isDownloaded(id: $0.id) }
}

var body: some View {
List {
Section(header: SBSectionHeader(title: "科目", subtitle: "只收数/英/物/化/生，不收语文/地理")) {
Picker("科目", selection: $subject) {
ForEach(CollectIngestService.subjects, id: \.self) { Text($0).tag($0)}
}
.pickerStyle(.segmented)
Button {
showBrowser = true
} label: {
Label("去搜试卷（内置浏览器）", systemImage: "safari")
.frame(maxWidth:.infinity, minHeight: 44)
}
.buttonStyle(GlassProminentButtonStyle())
Text("已预填搜索词「\(CollectIngestService.searchTemplate(subject: subject))」，可在浏览器里改词。找到公开试卷后，把文件直链粘到浏览器页「文件下载」下载，或先存到「文件」再用下方导入。登录/扫码请本人在浏览器完成，付费内容不绕过。")
.font(.footnote).foregroundStyle(.secondary)
Button {
showImporter = true
} label: {
Label("导入 PDF / 图片到待入库", systemImage: "square.and.arrow.down")
.frame(maxWidth:.infinity, minHeight: 44)
}
.buttonStyle(SBGlassCapsuleButtonStyle())
}
Section(header: SBSectionHeader(
title: "待入库",
subtitle: "\(pending.count) 个文件 · 已选 \(selectedRecords.count) 个")) {
if pending.isEmpty {
Text("暂无待入库文件。先去搜试卷下载，或导入 PDF / 图片。")
.foregroundStyle(.secondary).font(.subheadline)
}
ForEach(pending) { record in
pendingRow(record)
}
}
Section(header: SBSectionHeader(title: "转录入库")) {
if !hasKey {
Label("尚未填写 API Key：可以先搜集下载，但转录入库需先去「我的 → 设置」填自己的 Key（DeepSeek / 豆包），不会假装免费转录。",
systemImage: "key.slash")
.font(.subheadline).foregroundStyle(.orange)
}
Button {
startIngest()
} label: {
if running {
HStack(spacing: 8) {
ProgressView()
Text(progressText.isEmpty ? "转录中…" : progressText)
}
.frame(maxWidth:.infinity, minHeight: 44)
} else {
Label("一键转录入库（\(selectedRecords.count) 个文件）",
systemImage: "tray.and.arrow.down.fill")
.frame(maxWidth:.infinity, minHeight: 44)
}
}
.buttonStyle(GlassProminentButtonStyle())
.disabled(running || selectedRecords.isEmpty)
Text("用你的 Key 两遍核验：逐题转录 → 独立求解与原答案对照。印刷错误/转录不清/答案不一致/重复题跳过并逐题说明；无原答案标「自做参考答案」；图依赖无图的题入库但不进考点匹配池。")
.font(.footnote).foregroundStyle(.secondary)
Text("本机题库现有 \(localCount) 题（其中图无法恢复、不进匹配池 \(localExcludedCount) 题）。入库题可在考点匹配中搜到，引用次数/收藏/错题与 JSON 备份同样生效。")
.font(.footnote).foregroundStyle(.secondary)
}
if !results.isEmpty {
Section(header: SBSectionHeader(
title: "入库结果",
subtitle: "入库 \(results.filter { $0.ingested}.count) 题 · 跳过 \(results.filter {!$0.ingested}.count) 题")) {
ForEach(results) { r in
HStack(alignment:.top, spacing: 10) {
Image(systemName: r.ingested ? "checkmark.circle.fill" : "xmark.circle.fill")
.foregroundStyle(r.ingested ? Color.green : Color.orange)
VStack(alignment:.leading, spacing: 2) {
Text(r.title).font(.subheadline.weight(.medium))
Text(r.reason).font(.caption).foregroundStyle(.secondary)
}
}
.padding(.vertical, 2)
}
}
}
}
.listStyle(.insetGrouped)
.scrollContentBackground(.hidden)
.background(GlassBackground())
.navigationTitle("搜集入库")
.glassNavBar()
.hideFloatingTabBarOnDetail()
.onAppear {
refreshLocalCount()
// v10 取消自动全选：默认不选，用户逐个勾（防误转录整批文件）
}
.sheet(isPresented: $showBrowser) {
NavigationStack {
BrowserHomeView(initialQuery: CollectIngestService.searchTemplate(subject: subject))
}
.sbSheetStyle()
.onDisappear {
// 浏览器新下载的文件不自动勾选，回列表手动勾
}
}
.fileImporter(isPresented: $showImporter,
allowedContentTypes: [.pdf,.image],
allowsMultipleSelection: true) { result in
switch result {
case .success(let urls):
var ok = 0
for url in urls {
if let rec = downloads.registerImportedFile(url) { ok += 1; selectedIds.insert(rec.id) }
}
// v10 只勾本次新增导入的文件，不全选存量
message = ok == urls.count
? "已导入 \(ok) 个文件到待入库。"
: "导入 \(ok)/\(urls.count) 个文件，其余读取失败。"
case .failure(let error):
message = "选择文件失败：\(error.localizedDescription)"
}
}
.alert("搜集入库", isPresented: Binding(
get: { message != nil}, set: { if !$0 { message = nil}})) {
Button("好的", role:.cancel) {}
} message: {
Text(message ?? "")
}
}

@ViewBuilder
private func pendingRow(_ record: DownloadRecord) -> some View {
let done = downloads.isDownloaded(id: record.id)
let state = downloads.states[record.id]
HStack(spacing: 12) {
Button {
if selectedIds.contains(record.id) { selectedIds.remove(record.id) }
else if done { selectedIds.insert(record.id) }
} label: {
Image(systemName: selectedIds.contains(record.id) && done
? "checkmark.circle.fill" : "circle")
.foregroundStyle(selectedIds.contains(record.id) && done ? Color.green : Color.secondary)
.font(.title3)
}
.frame(minWidth: 44, minHeight: 44)
.buttonStyle(PressableButtonStyle())
.disabled(!done)
VStack(alignment:.leading, spacing: 4) {
Text(record.title).font(.headline).lineLimit(1)
HStack(spacing: 6) {
SBChip(text: record.group, tint:.teal)
if let size = record.size, size > 0 {
SBChip(text: ByteCountFormatter.string(fromByteCount: Int64(size), countStyle:.file),
systemImage: "internaldrive", tint:.gray)
}
SBChip(text: done ? "已下载" : (state == .downloading ? "下载中" : "未完成"),
tint: done ? Color.green : Color.orange)
}
}
Spacer(minLength: 0)
if done {
ShareLink(item: downloads.localURL(for: record)) {
Image(systemName: "square.and.arrow.up")
}
.frame(minWidth: 44, minHeight: 44)
.buttonStyle(SBGlassCapsuleButtonStyle())
}
Button(role:.destructive) {
downloads.deleteDownload(id: record.id)
selectedIds.remove(record.id)
} label: {
Image(systemName: "trash")
}
.frame(minWidth: 44, minHeight: 44)
}
.padding(.vertical, 4)
}

private func refreshLocalCount() {
let list = LocalQuestionStore.load()
localCount = list.count
localExcludedCount = list.filter { $0.matchExcluded}.count
}

private func startIngest() {
guard hasKey else {
message = "尚未填写 API Key。请先去「我的 → 设置」填自己的 Key（DeepSeek / 豆包），再回来一键转录入库。搜集下载不受影响。"
return
}
let records = selectedRecords
guard !records.isEmpty else {
message = "请先勾选已下载完成的待入库文件。"
return
}
running = true
progressText = "准备中…"
results = []
let urls = Dictionary(uniqueKeysWithValues: records.map { ($0.id, downloads.localURL(for: $0))})
let provider = favorites.apiProvider
let apiKey = favorites.apiKey
let model = favorites.effectiveModel
let subj = subject
let existing = Set(store.allPracticeQuestions.map {
LocalQuestionStore.normalizedStem($0.stem)
})
Task {
let outcome = await CollectIngestService.ingest(
records: records, urls: urls, subject: subj,
provider: provider, apiKey: apiKey, model: model,
existingStems: existing) { text in
Task { @MainActor in progressText = text}
}
await MainActor.run {
results = outcome
running = false
progressText = ""
refreshLocalCount()
}
}
}
}
