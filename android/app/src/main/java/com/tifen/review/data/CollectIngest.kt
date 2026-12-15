package com.tifen.review.data

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.ParcelFileDescriptor
import java.io.File
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.booleanOrNull
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.doubleOrNull
import kotlinx.serialization.json.intOrNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive

/**
* 搜集入库转录流水线（方案 A）：
* PDF 用 PdfRenderer 逐页渲染成页图、图片直接读图，统一走现有本机 OCR
* （ML Kit 中文识别）；豆包同时看页图，DeepSeek 只用 OCR 文字。
* 第一遍逐页转录逐题 JSON；第二遍只给题干+选项独立求解，与原答案对照。
* 印刷错误 / 转录不清 / 答案不一致 / 与内置池+本机库重复的题跳过并记原因；
* 无原答案的用独立求解结果并标注「自做参考答案」。绝不编造、不静默丢弃。
*/

data class IngestItemResult(
val title: String,
val accepted: Boolean,
val reason: String
)

data class IngestReport(
val fileName: String,
val items: List<IngestItemResult> = emptyList(),
val error: String? = null
) {
val acceptedCount: Int get() = items.count { it.accepted}
val skippedCount: Int get() = items.count {!it.accepted}
}

@Serializable
private data class TranscribedQuestion(
val no: Int = 0,
val type: String = "",
val stem: String = "",
val options: List<String> = emptyList(),
val originalAnswer: String = "",
val analysis: String = "",
val tags: List<String> = emptyList(),
val checkpointTags: List<String> = emptyList(),
val figureDependent: Boolean = false,
val printingError: Boolean = false,
val unclear: Boolean = false,
val unclearReason: String = "",
val score: Double = 0.0,
val page: Int = 0
)

private data class SolvedAnswer(
val answer: String = "",
val analysis: String = "",
val solvable: Boolean = false,
val reason: String = ""
)

object CollectIngest {
private const val MAX_PDF_PAGES = 40
private const val SOLVE_CHUNK = 5
private val lenientJson = Json { ignoreUnknownKeys = true; isLenient = true}

private fun transcribeSystemPrompt(subject: String): String = """
你是高中试卷转录员。用户给你一页${subject}试卷的 OCR 文字（豆包还会同时看到这一页的图片）。
请逐题转录这一页上完整的题目，只输出一个 JSON 对象，不要输出 JSON 之外的文字，不要用 ``` 包裹：
{"questions":[{"no":题号整数,"type":"单选/多选/填空/解答/实验/阅读/写作等","stem":"完整题干",
"options":["A. …","B. …"],"originalAnswer":"原卷给出的答案，没有就留空字符串",
"analysis":"原卷给出的解析，没有就留空字符串",
"tags":["多考点标签，至少两个，含子考点与联合考点，如 导数、隐零点、切线放缩"],
"checkpointTags":["二级考点名，尽量用教材二级考点的标准说法，可多个"],
"figureDependent":true或false（解题必须看图/表/装置图才为true）,
"printingError":true或false（题目本身有印刷错误、条件矛盾、无正确选项才为true）,
"unclear":true或false（转录不清、题干残缺、跨页未完、材料缺失才为true）,
"unclearReason":"unclear为true时写明原因，否则留空","score":分值数字，没有写0}]}
规则：
1. 只转录题干在本页完整出现的题；题干从上一页延续、在本页只有后半截的，unclear=true 并写明跨页残缺。
2. 若本页是答案/解析页：每条只填 no、originalAnswer、analysis，stem 留空字符串，其余字段照常给默认值。
3. 公式用 ${'$'}...${'$'} 包裹 LaTeX；分数必须用 \frac{分子}{分母} 横杠上下书写，禁止斜杠分数与 ½ 等 Unicode 分数字形（单位如 m/s 除外）；根号用 \sqrt{...}；JSON 字符串里反斜杠双写。
4. 看不清的字不要猜：unclear=true 并在 unclearReason 写明哪一处看不清。绝不编造题干、选项或答案。
5. 英语阅读/完形等材料题：stem 必须包含完整材料与设问，材料残缺则 unclear=true。
""".trimIndent()

private val solveSystemPrompt: String = """
你是高中新高考阅卷标准的解题老师。用户给你若干道题的题干与选项（不含任何原答案）。
请逐题独立求解，只输出一个 JSON 对象，不要输出 JSON 之外的文字，不要用 ``` 包裹：
{"answers":[{"index":题目序号整数（与输入一致）,"answer":"最终答案（选择题只写字母；填空/解答写结论）",
"analysis":"完整解答过程，步骤齐全","solvable":true或false,"reason":"solvable为false时写明原因，如条件不足/依赖缺失的图形"}]}
公式用 ${'$'}...${'$'} 包裹 LaTeX；分数用 \frac{分子}{分母} 横杠上下书写，禁止斜杠分数与 Unicode 分数字形（单位除外）；JSON 字符串里反斜杠双写。
条件不足、必须看图但题干未给出图面信息、或题目本身有误时，solvable=false 并写明原因，不要硬编答案。
""".trimIndent()

suspend fun ingestFile(
context: Context,
file: File,
subject: String,
provider: String,
apiKey: String,
model: String,
onProgress: (String) -> Unit,
shouldContinue: () -> Boolean = { true }
): IngestReport {
if (subject!in COLLECT_SUBJECTS) {
return IngestReport(file.name, error = "科目「$subject」不在搜集入库范围内（只收数学/英语/物理/化学/生物）。")
}
if (apiKey.isBlank()) {
return IngestReport(file.name, error = "尚未配置 API Key：请先到“我的 → 设置”填自己的 DeepSeek / 豆包 API Key，再回来转录入库。")
}
var pdfPfd: ParcelFileDescriptor? = null
var pdfRenderer: PdfRenderer? = null
return try {
val pageCount: Int
when (file.extension.lowercase()) {
"pdf" -> {
val opened = withContext(Dispatchers.IO) {
val pfd = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
try {
val renderer = PdfRenderer(pfd)
if (renderer.pageCount > MAX_PDF_PAGES) {
val count = renderer.pageCount
renderer.close(); pfd.close()
throw IllegalStateException(
"PDF 共 $count 页，超过单次转录上限 $MAX_PDF_PAGES 页，" +
"请拆分后再入库（避免单次调用过久与费用失控）。")
}
pfd to renderer
} catch (e: Exception) {
try { pfd.close() } catch (_: Exception) {}
throw e
}
}
pdfPfd = opened.first; pdfRenderer = opened.second
pageCount = opened.second.pageCount
}
"jpg", "jpeg", "png", "webp" -> pageCount = 1
else -> throw IllegalStateException("只支持 PDF / JPG / PNG / WebP，${file.name} 不在支持范围内。")
}
if (pageCount <= 0) {
return IngestReport(file.name, error = "没能读出任何页面（文件损坏或格式不支持）。")
}
// 第一遍：逐页转录（渲染一页→转录一页→回收位图，内存只驻留一页）
val transcribed = mutableListOf<TranscribedQuestion>()
val answerKey = mutableMapOf<Int, Pair<String, String>>() // 题号 -> (原答案, 解析)
for (index in 0 until pageCount) {
if (!shouldContinue()) throw CancellationException("cancelled")
val bitmap = withContext(Dispatchers.IO) {
val renderer = pdfRenderer
if (renderer != null) renderPdfPage(renderer, index)
else PhotoSolveService.loadAndCompressBitmap(context, Uri.fromFile(file))
?: throw IllegalStateException("图片读取失败：${file.name}（文件损坏或格式不支持）")
}
try {
onProgress("正在转录 ${file.name} 第 ${index + 1}/$pageCount 页…")
val ocr = try {
PhotoSolveService.recognizeText(bitmap)
} catch (e: Exception) {
""
}
if (provider!= "豆包" && ocr.isBlank()) {
transcribed += TranscribedQuestion(
no = 0, page = index + 1, unclear = true,
unclearReason = "第 ${index + 1} 页 OCR 未识别出文字（DeepSeek 只用 OCR 文字；可改用豆包视觉或换更清晰的文件）"
)
continue
}
val imageB64 = if (provider == "豆包") {
withContext(Dispatchers.Default) { PhotoSolveService.bitmapToBase64(bitmap) }
} else null
val userText = "科目：$subject\n这是第 ${index + 1} 页。OCR 文字如下：\n" +
ocr.ifBlank { "（OCR 无文字，请直接看图转录）"}
val raw = PhotoSolveService.chatText(
provider, apiKey, model, transcribeSystemPrompt(subject), userText, imageB64
)
val pageQuestions = withContext(Dispatchers.Default) { parseTranscribed(raw, index + 1) }
if (pageQuestions.isEmpty()) {
transcribed += TranscribedQuestion(
no = 0, page = index + 1, unclear = true,
unclearReason = "第 ${index + 1} 页转录结果为空或格式异常，未入库任何题"
)
}
for (q in pageQuestions) {
if (q.stem.isBlank() && q.originalAnswer.isNotBlank() && q.no > 0) {
// 答案/解析页条目：按题号登记，稍后回填到对应题目
val old = answerKey[q.no]
answerKey[q.no] = q.originalAnswer to
q.analysis.ifBlank { old?.second?: ""}
} else {
transcribed += q
}
}
} finally {
if (!bitmap.isRecycled) bitmap.recycle()
}
}
// 答案页回填
val merged = transcribed.map { q ->
val key = answerKey[q.no]
if (key!= null && q.originalAnswer.isBlank()) {
q.copy(
originalAnswer = key.first,
analysis = q.analysis.ifBlank { key.second}
)
} else q
}
finishIngest(context, file, subject, provider, apiKey, model, merged, onProgress, shouldContinue)
} catch (e: CancellationException) {
IngestReport(file.name, error = "已取消转录：本文件未入库新题（此前已入库的其他文件不受影响）。")
} catch (e: Exception) {
IngestReport(file.name, error = e.message?: "转录入库失败（未知错误）")
} finally {
try { pdfRenderer?.close() } catch (_: Exception) {}
try { pdfPfd?.close() } catch (_: Exception) {}
}
}

private suspend fun finishIngest(
context: Context,
file: File,
subject: String,
provider: String,
apiKey: String,
model: String,
questions: List<TranscribedQuestion>,
onProgress: (String) -> Unit,
shouldContinue: () -> Boolean = { true }
): IngestReport {
val results = mutableListOf<IngestItemResult>()
val candidates = mutableListOf<TranscribedQuestion>()
// 查重池：内置匹配池 + 本机库的归一化题干（两万余题归一化走 Default，不卡 UI/动画）
val (existingKeys, existingStems) = withContext(Dispatchers.Default) {
val keys = HashSet<String>()
val stems = mutableListOf<String>()
for (q in Repo.allDoable()) {
val k = normalizedStemKey(q.stem)
if (k.isNotEmpty()) {
keys += k
if (k.length >= 40) stems += k
}
}
keys to stems
}
val seenInBatch = HashSet<String>()
for (q in questions) {
val title = titleOf(q)
when {
q.printingError ->
results += IngestItemResult(title, false, "印刷错误，按标准跳过不入库。")
q.unclear || q.stem.isBlank() ->
results += IngestItemResult(
title, false,
"转录不清跳过：${q.unclearReason.ifBlank { "题干残缺或无法确认"}}。"
)
else -> {
val key = normalizedStemKey(q.stem)
val duplicate = key in existingKeys || key in seenInBatch ||
(key.length >= 40 && existingStems.any { it.contains(key) || key.contains(it)})
if (duplicate) {
results += IngestItemResult(title, false, "与内置题库或本机库已有题重复，跳过。")
} else {
seenInBatch += key
candidates += q
}
}
}
}
if (candidates.isEmpty()) {
return IngestReport(file.name, results)
}
// 第二遍：只给题干+选项独立求解（分批，避免单次输出截断）
val solved = HashMap<Int, SolvedAnswer>()
var offset = 0
while (offset < candidates.size) {
if (!shouldContinue()) throw CancellationException("cancelled")
val chunk = candidates.subList(offset, minOf(offset + SOLVE_CHUNK, candidates.size))
onProgress("正在独立求解复核 ${file.name}：第 ${offset + 1}–${offset + chunk.size} 题 / 共 ${candidates.size} 题…")
val userText = buildString {
append("科目：").append(subject).append("\n请独立求解下面 ").append(chunk.size).append(" 道题：\n")
chunk.forEachIndexed { i, q ->
append("\n")
append(q.stem)
if (q.options.isNotEmpty()) append("\n").append(q.options.joinToString("\n"))
}
}
val raw = PhotoSolveService.chatText(provider, apiKey, model, solveSystemPrompt, userText)
solved.putAll(withContext(Dispatchers.Default) { parseSolved(raw) })
offset += chunk.size
}
// 对照与入库
val catalogNames = catalogPointNames(subject)
val now = System.currentTimeMillis()
val toStore = mutableListOf<LocalQuestion>()
candidates.forEachIndexed { i, q ->
val title = titleOf(q)
val sol = solved[i]
val isChoice = q.options.isNotEmpty()
when {
sol == null ||!sol.solvable || sol.answer.isBlank() ->
results += IngestItemResult(
title, false,
"独立求解无法核实跳过：${sol?.reason?.ifBlank { "模型未给出可核实的答案"}?: "模型未返回该题答案"}。"
)
q.originalAnswer.isNotBlank() &&
!answersEquivalent(q.originalAnswer, sol.answer, isChoice) ->
results += IngestItemResult(
title, false,
"答案不一致无法核实跳过：原答案「${q.originalAnswer.take(60)}」与独立求解「${sol.answer.take(60)}」对不上。"
)
else -> {
val selfMade = q.originalAnswer.isBlank()
val answer = if (selfMade) sol.answer else q.originalAnswer
val analysis = when {
q.analysis.isNotBlank() -> q.analysis
selfMade -> "自做参考答案（原卷无答案，独立求解生成）：\n${sol.analysis}"
else -> sol.analysis
}
val (checkpoint, plainFromCheckpoint) =
mapCheckpointTags(q.checkpointTags, catalogNames)
val tags = (q.tags + plainFromCheckpoint).map { it.trim()}
.filter { it.isNotEmpty()}.distinct()
val excluded = q.figureDependent
val local = LocalQuestion(
id = localQuestionId(subject, q.stem),
subject = subject,
type = normalizeType(q.type, isChoice),
stem = cleanCollectFormula(q.stem.trim()),
options = q.options.map { cleanCollectFormula(it.trim())},
answer = cleanCollectFormula(answer.trim()),
analysis = cleanCollectFormula(analysis.trim()),
score = q.score,
tags = tags,
checkpointTags = checkpoint,
source = "${file.name} 第${q.page}页 · 本机搜集入库" +
if (selfMade) " · 自做参考答案" else "",
sourceFile = file.name,
ingestedAtEpochMs = now,
selfMadeAnswer = selfMade,
figureDependent = q.figureDependent,
figure = "",
figureNote = if (excluded)
"本题依赖原图，本机入库未随题保存原图，已排除考点匹配；请对照待入库原文件「${file.name}」第${q.page}页查看图形。"
else "",
matchExcluded = excluded
)
toStore += local
results += IngestItemResult(
title, true,
buildString {
append("已入库（").append(local.id).append("）")
if (selfMade) append("，原卷无答案，标注自做参考答案")
if (excluded) append("；图依赖无随题图，已排除考点匹配（matchExcluded）")
append("。")
}
)
}
}
}
if (!shouldContinue()) throw CancellationException("cancelled")
if (toStore.isNotEmpty()) {
withContext(Dispatchers.IO) { LocalBank.addAll(context, toStore)}
Repo.refreshLocalQuestions(context)
}
// 结果按题号排序展示（无题号的排后面）
return IngestReport(file.name, results)
}

private fun titleOf(q: TranscribedQuestion): String {
val head = q.stem.replace(Regex("\\s+"), " ").trim().take(42)
val noText = if (q.no > 0) "第${q.no}题" else "第${q.page}页条目"
return if (head.isEmpty()) noText else "$noText：$head…"
}

private fun normalizeType(type: String, isChoice: Boolean): String {
val t = type.trim()
return when {
t.contains("多选") -> "多选"
t.contains("单选") || t.contains("选择") -> "单选"
t.contains("填空") -> "填空"
t.contains("实验") -> "实验"
t.contains("判断") -> "判断"
t.isNotEmpty() -> t
isChoice -> "单选"
else -> "解答"
}
}

/** 该科目二级考点原文名（英语目录无考点体系，返回空，标签走普通 tags）。 */
private fun catalogPointNames(subject: String): List<String> {
val key = when (subject) {
"数学" -> "math"; "物理" -> "physics"; "化学" -> "chem"; "生物" -> "bio"
else -> return emptyList()
}
return Repo.catalog.modules.filter { it.subject == key}
.flatMap { m -> m.points.map { it.name}}
}

// ---------- 页图加载：PDF 逐页渲染 / 图片读图（流式，一次一页） ----------
private fun renderPdfPage(renderer: PdfRenderer, index: Int): Bitmap {
renderer.openPage(index).use { page ->
// 长边渲染到约 1600px，与拍照解题压缩口径一致，OCR 与视觉都够清晰
val scale = 1600f / maxOf(page.width, page.height).coerceAtLeast(1)
val w = (page.width * scale).toInt().coerceAtLeast(1)
val h = (page.height * scale).toInt().coerceAtLeast(1)
val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
bmp.eraseColor(Color.WHITE)
page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
return bmp
}
}

// ---------- 模型 JSON 解析（宽容：字段缺失给默认值，整体坏掉返回空） ----------
private fun parseTranscribed(raw: String, page: Int): List<TranscribedQuestion> {
val obj = extractJsonObject(raw)?: return emptyList()
val arr = (obj["questions"] as? JsonArray)?: return emptyList()
return arr.mapNotNull { el ->
val o = el as? JsonObject?: return@mapNotNull null
TranscribedQuestion(
no = o.intField("no"),
type = o.strField("type"),
stem = o.strField("stem"),
options = o.strListField("options"),
originalAnswer = o.strField("originalAnswer"),
analysis = o.strField("analysis"),
tags = o.strListField("tags"),
checkpointTags = o.strListField("checkpointTags"),
figureDependent = o.boolField("figureDependent"),
printingError = o.boolField("printingError"),
unclear = o.boolField("unclear"),
unclearReason = o.strField("unclearReason"),
score = o.doubleField("score"),
page = page
)
}
}

private fun parseSolved(raw: String): Map<Int, SolvedAnswer> {
val obj = extractJsonObject(raw)?: return emptyMap()
val arr = (obj["answers"] as? JsonArray)?: return emptyMap()
val out = mutableMapOf<Int, SolvedAnswer>()
for (el in arr) {
val o = el as? JsonObject?: continue
val index = o.intField("index", -1)
if (index < 0) continue
out[index] = SolvedAnswer(
answer = o.strField("answer"),
analysis = o.strField("analysis"),
solvable = o.boolField("solvable"),
reason = o.strField("reason")
)
}
return out
}

private fun extractJsonObject(raw: String): JsonObject? {
val text = PhotoSolveProtocol.extractJsonObject(raw.trim())?: return null
return try {
lenientJson.parseToJsonElement(text).jsonObject
} catch (e: Exception) {
null
}
}

private fun JsonObject.strField(key: String): String =
(this[key]?.jsonPrimitive?.takeIf { it.isString}?.contentOrNull)?: ""

private fun JsonObject.strListField(key: String): List<String> =
try {
this[key]?.jsonArray?.mapNotNull {
it.jsonPrimitive.takeIf { p -> p.isString}?.contentOrNull
}?.filter { it.isNotBlank()}?: emptyList()
} catch (e: Exception) {
emptyList()
}

private fun JsonObject.boolField(key: String): Boolean =
this[key]?.jsonPrimitive?.booleanOrNull?: false

private fun JsonObject.intField(key: String, fallback: Int = 0): Int =
this[key]?.jsonPrimitive?.intOrNull
?: this[key]?.jsonPrimitive?.contentOrNull?.toIntOrNull()
?: fallback

private fun JsonObject.doubleField(key: String): Double =
this[key]?.jsonPrimitive?.doubleOrNull
?: this[key]?.jsonPrimitive?.contentOrNull?.toDoubleOrNull()
?: 0.0
}
