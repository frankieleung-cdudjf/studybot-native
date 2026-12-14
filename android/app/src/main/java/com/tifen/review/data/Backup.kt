package com.tifen.review.data

import android.content.Context
import android.content.Intent
import androidx.core.content.FileProvider
import java.io.File
import java.security.MessageDigest
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import kotlinx.serialization.Serializable
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

/**
 * StudyBot v9.52 Lane F — 设置「备份与恢复」JSON 导出 / 导入（安卓）。
 * 跨端 schema v1（与 iOS Backup.swift 字段、canonical 校验串完全一致）：
 * 顶层 {format, schemaVersion, exportedAt, appVersion, platform, notice, summary, data, checksum}
 * checksum = "sha256:" + SHA-256(canonical(data))，canonical 为固定字段序、
 * 无空白、字符串最小转义的确定性序列化（双端同一算法，跨端导入可校验）。
 *
 * 安全红线：白名单字段逐项构造，绝不整包 dump DataStore；
 * API Key / 密码 / 验证码永不进备份（photo_solve_api_key 不读取、不写入，
 * 导入文件里即使混入同名字段也会被白名单解码忽略、绝不落盘）。
 * 合并（默认，用户 2026-12-12 14:45 定案「合并去重，取最大值」）：
 * 集合并集去重、数值取 max、时间戳取较新、同 id 记录合并字段；覆盖为备选，
 * 覆盖前自动生成当前数据备份文件。导入先全量校验通过才写入，
 * 写入走单次 DataStore edit 原子事务，失败整体不落盘。
 */

@Serializable
data class BackupGeneratedSet(
    val id: String = "", val name: String = "", val questionIds: List<String> = emptyList(),
    val count: Int = 0, val createdAtEpochMs: Long = 0, val filename: String = ""
)

@Serializable
data class BackupTextbook(
    val id: String = "", val name: String = "", val filename: String = "",
    val size: Long = 0, val importedAtEpochMs: Long = 0
)

@Serializable
data class BackupDownload(
    val id: String = "", val title: String = "", val group: String = "",
    val filename: String = "", val size: Long = 0, val downloadedAtEpochMs: Long = 0
)

/** 演练记录：当前双端演练均为内存态、无持久化生产者，schema 先行预留；导入非空记录专用键保存。 */
@Serializable
data class BackupDrillRecord(
    val id: String = "", val paperId: String = "", val score: Int = 0,
    val totalScore: Int = 0, val finishedAtEpochMs: Long = 0
)

@Serializable
data class BackupBrowserHistory(val url: String = "", val visitedAtEpochMs: Long = 0)

/** 设置项（白名单）：服务商 / 模型名 / 搜索引擎。API Key 不在此结构内。 */
@Serializable
data class BackupSettings(
    val apiProvider: String = "", val apiModel: String = "", val searchEngine: String = ""
)

@Serializable
data class BackupData(
    val favoriteQuestionIds: List<String> = emptyList(),
    val wrongQuestionIds: List<String> = emptyList(),
    val favoritePaperIds: List<String> = emptyList(),
    val studiedModuleIds: List<Int> = emptyList(),
    val questionRefCounts: Map<String, Int> = emptyMap(),
    val generatedSets: List<BackupGeneratedSet> = emptyList(),
    val textbooks: List<BackupTextbook> = emptyList(),
    val downloadRecords: List<BackupDownload> = emptyList(),
    val drillRecords: List<BackupDrillRecord> = emptyList(),
    val browserHistory: List<BackupBrowserHistory> = emptyList(),
    val browserFavorites: List<String> = emptyList(),
    val browserTabs: List<String> = emptyList(),
    // 本机搜集入库题（2026-12-13 方案 A）：整题条目随备份走，不含 API Key；
    // 旧备份无此字段时默认空，canonical 亦不写该字段，旧 checksum 仍可校验。
    val localQuestions: List<LocalQuestion> = emptyList(),
    val settings: BackupSettings = BackupSettings()
)

@Serializable
data class BackupSummary(
    val favoriteQuestions: Int = 0, val wrongQuestions: Int = 0, val favoritePapers: Int = 0,
    val studiedModules: Int = 0, val questionRefCounts: Int = 0, val generatedSets: Int = 0,
    val textbooks: Int = 0, val downloadRecords: Int = 0, val drillRecords: Int = 0,
    val browserHistory: Int = 0, val browserFavorites: Int = 0,
    val localQuestions: Int = 0
)

@Serializable
data class BackupFile(
    val format: String = BackupEngine.FORMAT_TAG,
    val schemaVersion: Int = BackupEngine.SCHEMA_VERSION,
    val exportedAt: String = "",
    val appVersion: String = "",
    val platform: String = "android",
    val notice: String = BackupEngine.NOTICE,
    val summary: BackupSummary = BackupSummary(),
    val data: BackupData = BackupData(),
    val checksum: String = ""
)

class BackupException(message: String) : Exception(message)

enum class BackupRestoreMode { MERGE, OVERWRITE }

object BackupEngine {
    const val FORMAT_TAG = "studybot-backup"
    const val SCHEMA_VERSION = 1
    const val NOTICE = "StudyBot 本机数据备份：含本机搜集入库题条目；不含 API Key、密码、验证码等任何密钥凭据；教材/下载/合成套题 PDF 文件本身不在备份内，仅含记录元数据。"
    const val MAX_FILE_BYTES = 20 * 1024 * 1024

    private val strictJson = Json { ignoreUnknownKeys = true }
    private val prettyJson = Json { ignoreUnknownKeys = true; prettyPrint = true; encodeDefaults = true }

    // canonical 字符串转义（双端一致）：仅转义 " \ 与控制字符，其余 Unicode 原样 UTF-8。
    fun esc(s: String): String {
        val out = StringBuilder("\"")
        for (ch in s) {
            when (ch) {
                '"' -> out.append("\\\"")
                '\\' -> out.append("\\\\")
                '\n' -> out.append("\\n")
                '\r' -> out.append("\\r")
                '\t' -> out.append("\\t")
                else -> if (ch.code < 0x20) out.append(String.format("\\u%04x", ch.code)) else out.append(ch)
            }
        }
        return out.append('"').toString()
    }

    private fun strArray(a: List<String>): String = a.joinToString(",", "[", "]") { esc(it) }
    private fun intArray(a: List<Int>): String = a.joinToString(",", "[", "]") { it.toString() }

    /** 固定字段序 canonical 串（与 iOS Backup.swift canonical() 逐字一致）。 */
    fun canonical(d: BackupData): String {
        val ref = d.questionRefCounts.keys.sorted()
            .joinToString(",", "{", "}") { "${esc(it)}:${d.questionRefCounts[it] ?: 0}" }
        val gen = d.generatedSets.joinToString(",", "[", "]") {
            "{\"id\":${esc(it.id)},\"name\":${esc(it.name)},\"questionIds\":${strArray(it.questionIds)},\"count\":${it.count},\"createdAtEpochMs\":${it.createdAtEpochMs},\"filename\":${esc(it.filename)}}"
        }
        val tb = d.textbooks.joinToString(",", "[", "]") {
            "{\"id\":${esc(it.id)},\"name\":${esc(it.name)},\"filename\":${esc(it.filename)},\"size\":${it.size},\"importedAtEpochMs\":${it.importedAtEpochMs}}"
        }
        val dl = d.downloadRecords.joinToString(",", "[", "]") {
            "{\"id\":${esc(it.id)},\"title\":${esc(it.title)},\"group\":${esc(it.group)},\"filename\":${esc(it.filename)},\"size\":${it.size},\"downloadedAtEpochMs\":${it.downloadedAtEpochMs}}"
        }
        val drill = d.drillRecords.joinToString(",", "[", "]") {
            "{\"id\":${esc(it.id)},\"paperId\":${esc(it.paperId)},\"score\":${it.score},\"totalScore\":${it.totalScore},\"finishedAtEpochMs\":${it.finishedAtEpochMs}}"
        }
        val hist = d.browserHistory.joinToString(",", "[", "]") {
            "{\"url\":${esc(it.url)},\"visitedAtEpochMs\":${it.visitedAtEpochMs}}"
        }
        val settings = "{\"apiProvider\":${esc(d.settings.apiProvider)},\"apiModel\":${esc(d.settings.apiModel)},\"searchEngine\":${esc(d.settings.searchEngine)}}"
        // 本机题为空时 canonical 与旧版逐字一致（旧备份 checksum 不失效）；
        // 非空时在 settings 前插入 localQuestions 字段参与校验。
        // v10 canonical 统一：双端共同字段集、score 固定 %.2f、localQuestions 在 settings 前
        val local = if (d.localQuestions.isEmpty()) "" else
            ",\"localQuestions\":" + d.localQuestions.joinToString(",", "[", "]") { q ->
                "{\"id\":${esc(q.id)},\"subject\":${esc(q.subject)},\"type\":${esc(q.type)}," +
                    "\"stem\":${esc(q.stem)},\"options\":${strArray(q.options)},\"answer\":${esc(q.answer)}," +
                    "\"analysis\":${esc(q.analysis)},\"score\":${String.format(java.util.Locale.US, "%.2f", q.score)},\"tags\":${strArray(q.tags)}," +
                    "\"checkpointTags\":${strArray(q.checkpointTags)},\"ingestedAtEpochMs\":${q.ingestedAtEpochMs}," +
                    "\"selfMadeAnswer\":${q.selfMadeAnswer},\"figureNote\":${esc(q.figureNote)},\"matchExcluded\":${q.matchExcluded}}"
            }
        return "{\"favoriteQuestionIds\":${strArray(d.favoriteQuestionIds)},\"wrongQuestionIds\":${strArray(d.wrongQuestionIds)},\"favoritePaperIds\":${strArray(d.favoritePaperIds)},\"studiedModuleIds\":${intArray(d.studiedModuleIds)},\"questionRefCounts\":$ref,\"generatedSets\":$gen,\"textbooks\":$tb,\"downloadRecords\":$dl,\"drillRecords\":$drill,\"browserHistory\":$hist,\"browserFavorites\":${strArray(d.browserFavorites)},\"browserTabs\":${strArray(d.browserTabs)}$local,\"settings\":$settings}"
    }

    fun checksum(d: BackupData): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(canonical(d).toByteArray(Charsets.UTF_8))
        return "sha256:" + digest.joinToString("") { String.format("%02x", it) }
    }

    fun summaryOf(d: BackupData): BackupSummary = BackupSummary(
        favoriteQuestions = d.favoriteQuestionIds.size,
        wrongQuestions = d.wrongQuestionIds.size,
        favoritePapers = d.favoritePaperIds.size,
        studiedModules = d.studiedModuleIds.size,
        questionRefCounts = d.questionRefCounts.size,
        generatedSets = d.generatedSets.size,
        textbooks = d.textbooks.size,
        downloadRecords = d.downloadRecords.size,
        drillRecords = d.drillRecords.size,
        browserHistory = d.browserHistory.size,
        browserFavorites = d.browserFavorites.size,
        localQuestions = d.localQuestions.size
    )

    /** 归一化：集合去重排序、引用计数滤空 id/非正数、记录按时间倒序。导出与导入共用。 */
    fun normalized(input: BackupData): BackupData {
        fun cleanSet(a: List<String>): List<String> = a.filter { it.isNotBlank() }.distinct().sorted()
        return input.copy(
            favoriteQuestionIds = cleanSet(input.favoriteQuestionIds),
            wrongQuestionIds = cleanSet(input.wrongQuestionIds),
            favoritePaperIds = cleanSet(input.favoritePaperIds),
            browserFavorites = cleanSet(input.browserFavorites),
            browserTabs = cleanSet(input.browserTabs),
            studiedModuleIds = input.studiedModuleIds.distinct().sorted(),
            questionRefCounts = input.questionRefCounts.filterKeys { it.isNotEmpty() }.filterValues { it > 0 },
            generatedSets = input.generatedSets.sortedByDescending { it.createdAtEpochMs },
            textbooks = input.textbooks.sortedByDescending { it.importedAtEpochMs },
            // v10 group 白名单防路径穿越
            downloadRecords = input.downloadRecords.map { r ->
                r.copy(
                    group = if (r.group in setOf("题库", "真题", "浏览器", "待入库")) r.group else "待入库",
                    filename = r.filename.substringAfterLast('/').substringAfterLast('\\')
                )
            }.sortedByDescending { it.downloadedAtEpochMs },
            drillRecords = input.drillRecords.sortedByDescending { it.finishedAtEpochMs },
            browserHistory = input.browserHistory.sortedByDescending { it.visitedAtEpochMs },
            localQuestions = LocalBank.sanitize(input.localQuestions)
        )
    }

    private fun validateFields(d: BackupData) {
        for ((k, v) in d.questionRefCounts) {
            if (k.isEmpty() || v <= 0) throw BackupException("备份文件字段不合法：questionRefCounts[$k]=$v，已拒绝导入，现有数据未改动。")
        }
        for (g in d.generatedSets) {
            if (g.id.isEmpty() || g.count < 0 || g.createdAtEpochMs < 0)
                throw BackupException("备份文件字段不合法：generatedSets.id/count/createdAtEpochMs，已拒绝导入，现有数据未改动。")
        }
        for (t in d.textbooks) {
            if (t.id.isEmpty() || t.size < 0)
                throw BackupException("备份文件字段不合法：textbooks.id/size，已拒绝导入，现有数据未改动。")
        }
        for (r in d.downloadRecords) {
            if (r.id.isEmpty() || r.size < 0)
                throw BackupException("备份文件字段不合法：downloadRecords.id/size，已拒绝导入，现有数据未改动。")
        }
        for (r in d.drillRecords) {
            if (r.id.isEmpty() || r.score < 0 || r.totalScore < 0)
                throw BackupException("备份文件字段不合法：drillRecords.id/score，已拒绝导入，现有数据未改动。")
        }
        for (h in d.browserHistory) {
            if (h.url.isEmpty())
                throw BackupException("备份文件字段不合法：browserHistory.url，已拒绝导入，现有数据未改动。")
        }
        for (q in d.localQuestions) {
            if (!q.id.startsWith("local-") || q.subject !in COLLECT_SUBJECTS || q.stem.isBlank())
                throw BackupException("备份文件字段不合法：localQuestions.id/subject/stem，已拒绝导入，现有数据未改动。")
        }
        if (d.settings.searchEngine !in listOf("", "bing", "baidu"))
            throw BackupException("备份文件字段不合法：settings.searchEngine=${d.settings.searchEngine}，已拒绝导入，现有数据未改动。")
    }

    /** 全量校验解析：任一失败抛错，调用方不得写入。返回归一化后的备份。 */
    fun parseAndValidate(raw: ByteArray): BackupFile {
        if (raw.size > MAX_FILE_BYTES)
            throw BackupException("备份文件过大（超过 20MB），已拒绝导入，现有数据未改动。")
        val file = try {
            strictJson.decodeFromString<BackupFile>(raw.toString(Charsets.UTF_8))
        } catch (e: Exception) {
            throw BackupException("备份文件解析失败：${e.message ?: e.javaClass.simpleName}，现有数据未改动。")
        }
        if (file.format != FORMAT_TAG)
            throw BackupException("这不是 StudyBot 备份文件（格式标记不匹配），现有数据未改动。")
        if (file.schemaVersion != SCHEMA_VERSION)
            throw BackupException("备份版本不兼容（schemaVersion=${file.schemaVersion}，本版只支持 $SCHEMA_VERSION），请用相近版本 App 导出后再导入。现有数据未改动。")
        val data = normalized(file.data)
        validateFields(data)
        if (file.checksum != checksum(data))
            throw BackupException("备份文件校验失败（checksum 不匹配，文件可能损坏或被改动），已拒绝导入，现有数据未改动。")
        if (file.summary != summaryOf(data))
            throw BackupException("备份文件摘要条数与内容不一致，文件可能损坏，已拒绝导入，现有数据未改动。")
        return file.copy(data = data)
    }

    fun makeFile(data: BackupData, appVersion: String, platform: String, exportedAt: Date): BackupFile {
        val normalized = normalized(data)
        val fmt = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.US)
        fmt.timeZone = TimeZone.getTimeZone("UTC")
        return BackupFile(
            exportedAt = fmt.format(exportedAt),
            appVersion = appVersion,
            platform = platform,
            summary = summaryOf(normalized),
            data = normalized,
            checksum = checksum(normalized)
        )
    }

    fun encode(file: BackupFile): String = prettyJson.encodeToString(file)

    // ---------- 合并（默认）：去重 + 数值取 max + 时间取较新 ----------

    fun merge(current: BackupData, imported: BackupData): BackupData {
        val refCounts = current.questionRefCounts.toMutableMap()
        for ((k, v) in imported.questionRefCounts) {
            refCounts[k] = maxOf(refCounts[k] ?: 0, v) // 同题取较大值，防重复导入重复计数
        }
        val genById = LinkedHashMap<String, BackupGeneratedSet>()
        for (g in current.generatedSets + imported.generatedSets) {
            val old = genById[g.id]
            if (old == null) {
                genById[g.id] = g
            } else {
                val newer = if (g.createdAtEpochMs > old.createdAtEpochMs) g else old
                val ids = (old.questionIds + g.questionIds).distinct()
                genById[g.id] = old.copy(
                    name = newer.name.ifEmpty { old.name },
                    filename = newer.filename.ifEmpty { old.filename },
                    questionIds = ids,
                    count = maxOf(old.count, g.count, ids.size),
                    createdAtEpochMs = maxOf(old.createdAtEpochMs, g.createdAtEpochMs)
                )
            }
        }
        val tbById = LinkedHashMap<String, BackupTextbook>()
        for (t in current.textbooks + imported.textbooks) {
            val old = tbById[t.id]
            if (old == null) tbById[t.id] = t else {
                val newer = if (t.importedAtEpochMs > old.importedAtEpochMs) t else old
                tbById[t.id] = old.copy(
                    name = newer.name.ifEmpty { old.name },
                    filename = newer.filename.ifEmpty { old.filename },
                    size = maxOf(old.size, t.size),
                    importedAtEpochMs = maxOf(old.importedAtEpochMs, t.importedAtEpochMs)
                )
            }
        }
        val dlById = LinkedHashMap<String, BackupDownload>()
        for (r in current.downloadRecords + imported.downloadRecords) {
            val old = dlById[r.id]
            if (old == null) dlById[r.id] = r else {
                val newer = if (r.downloadedAtEpochMs > old.downloadedAtEpochMs) r else old
                dlById[r.id] = old.copy(
                    title = newer.title.ifEmpty { old.title },
                    group = newer.group.ifEmpty { old.group },
                    filename = newer.filename.ifEmpty { old.filename },
                    size = maxOf(old.size, r.size),
                    downloadedAtEpochMs = maxOf(old.downloadedAtEpochMs, r.downloadedAtEpochMs)
                )
            }
        }
        val drillById = LinkedHashMap<String, BackupDrillRecord>()
        for (r in current.drillRecords + imported.drillRecords) {
            val old = drillById[r.id]
            if (old == null) drillById[r.id] = r else {
                drillById[r.id] = old.copy(
                    paperId = old.paperId.ifEmpty { r.paperId },
                    score = maxOf(old.score, r.score),
                    totalScore = maxOf(old.totalScore, r.totalScore),
                    finishedAtEpochMs = maxOf(old.finishedAtEpochMs, r.finishedAtEpochMs)
                )
            }
        }
        val histByUrl = LinkedHashMap<String, BackupBrowserHistory>()
        for (h in current.browserHistory + imported.browserHistory) {
            val old = histByUrl[h.url]
            histByUrl[h.url] = if (old == null) h
            else h.copy(visitedAtEpochMs = maxOf(old.visitedAtEpochMs, h.visitedAtEpochMs))
        }
        val localById = LinkedHashMap<String, LocalQuestion>()
        for (q in current.localQuestions + imported.localQuestions) {
            val old = localById[q.id]
            if (old == null) localById[q.id] = q else {
                val newer = if (q.ingestedAtEpochMs > old.ingestedAtEpochMs) q else old
                localById[q.id] = newer.copy(
                    tags = (old.tags + q.tags).distinct(),
                    checkpointTags = (old.checkpointTags + q.checkpointTags).distinct(),
                    ingestedAtEpochMs = maxOf(old.ingestedAtEpochMs, q.ingestedAtEpochMs)
                )
            }
        }
        return normalized(
            BackupData(
                favoriteQuestionIds = (current.favoriteQuestionIds + imported.favoriteQuestionIds).distinct(),
                wrongQuestionIds = (current.wrongQuestionIds + imported.wrongQuestionIds).distinct(),
                favoritePaperIds = (current.favoritePaperIds + imported.favoritePaperIds).distinct(),
                studiedModuleIds = (current.studiedModuleIds + imported.studiedModuleIds).distinct(),
                questionRefCounts = refCounts,
                generatedSets = genById.values.toList(),
                textbooks = tbById.values.toList(),
                downloadRecords = dlById.values.toList(),
                drillRecords = drillById.values.toList(),
                browserHistory = histByUrl.values.sortedByDescending { it.visitedAtEpochMs }.take(200),
                browserFavorites = (current.browserFavorites + imported.browserFavorites).distinct(),
                browserTabs = (current.browserTabs + imported.browserTabs).distinct(),
                localQuestions = localById.values.toList(),
                // 设置：字符串无 max 语义，合并时本机非空优先、本机为空才用导入值
                settings = BackupSettings(
                    apiProvider = current.settings.apiProvider.ifEmpty { imported.settings.apiProvider },
                    apiModel = current.settings.apiModel.ifEmpty { imported.settings.apiModel },
                    searchEngine = current.settings.searchEngine.ifEmpty { imported.settings.searchEngine }
                )
            )
        )
    }
}

// ---------- 安卓本机读写（白名单逐项，不 dump DataStore） ----------

/** 合成套题本机存储镜像（与 ui.screens.SyntheticSet 同构，含 v9.52 新增字段，旧数据缺省兼容）。 */
@Serializable
private data class SyntheticMirror(
    val name: String = "", val file: String = "", val count: Int = 0, val createdAt: Long = 0,
    val questionIds: List<String> = emptyList(), val id: String = ""
)

object BackupStore {
    private val json = Json { ignoreUnknownKeys = true }

    fun appVersion(ctx: Context): String = try {
        @Suppress("DEPRECATION")
        ctx.packageManager.getPackageInfo(ctx.packageName, 0).versionName ?: "未知"
    } catch (e: Exception) {
        "未知"
    }

    private inline fun <reified T> decodeOr(raw: String?, fallback: T): T = try {
        if (raw.isNullOrBlank()) fallback else json.decodeFromString<T>(raw)
    } catch (e: Exception) {
        fallback
    }

    suspend fun currentData(ctx: Context): BackupData {
        val prefs = Store.snapshotPrefs(ctx)
        val synthetic: List<SyntheticMirror> = decodeOr(prefs[Store.SYNTHETIC], emptyList())
        val generated = synthetic.map { s ->
            val filename = File(s.file).name
            BackupGeneratedSet(
                id = s.id.ifEmpty { filename.ifEmpty { "synthetic-${s.createdAt}" } },
                name = s.name,
                questionIds = s.questionIds,
                count = maxOf(s.count, s.questionIds.size),
                createdAtEpochMs = s.createdAt,
                filename = filename
            )
        }
        // 教材：书架文件（原生）∪ 备份保留元数据，同 id 取较新/较大
        val booksDir = File(ctx.getExternalFilesDir(null), "books")
        val fileBooks = (booksDir.listFiles()?.filter { it.isFile } ?: emptyList()).map { f ->
            BackupTextbook(id = f.name, name = f.name, filename = f.name,
                size = f.length(), importedAtEpochMs = f.lastModified())
        }
        val storedBooks: List<BackupTextbook> = decodeOr(prefs[Store.TEXTBOOKS_JSON], emptyList())
        val textbooks = BackupEngine.merge(
            BackupData(textbooks = fileBooks), BackupData(textbooks = storedBooks)
        ).textbooks
        // 下载记录：三分组目录文件（原生）∪ 备份保留元数据
        val fileDownloads = listOf("题库" to DownloadDirs.bankDir(ctx),
            "真题" to DownloadDirs.papersDir(ctx), "浏览器" to DownloadDirs.browserDir(ctx))
            .flatMap { (group, dir) ->
                (dir.listFiles()?.filter { it.isFile } ?: emptyList()).map { f ->
                    BackupDownload(id = "$group/${f.name}", title = f.name, group = group,
                        filename = f.name, size = f.length(), downloadedAtEpochMs = f.lastModified())
                }
            }
        val storedDownloads: List<BackupDownload> = decodeOr(prefs[Store.DOWNLOADS_JSON], emptyList())
        val downloads = BackupEngine.merge(
            BackupData(downloadRecords = fileDownloads), BackupData(downloadRecords = storedDownloads)
        ).downloadRecords
        // 浏览器历史：原生 url 集合（无时间）∪ 保留的带时间记录
        val storedHistory: List<BackupBrowserHistory> = decodeOr(prefs[Store.HISTORY_JSON], emptyList())
        val history = BackupEngine.merge(
            BackupData(browserHistory = (prefs[Store.HISTORY] ?: emptySet()).map { BackupBrowserHistory(it, 0) }),
            BackupData(browserHistory = storedHistory)
        ).browserHistory
        return BackupEngine.normalized(
            BackupData(
                favoriteQuestionIds = (prefs[Store.FAV] ?: emptySet()).toList(),
                wrongQuestionIds = (prefs[Store.WRONG] ?: emptySet()).toList(),
                favoritePaperIds = (prefs[Store.FAV_PAPERS] ?: emptySet()).toList(),
                studiedModuleIds = decodeOr(prefs[Store.STUDIED], emptyList<Int>()),
                questionRefCounts = decodeOr(prefs[Store.REF_COUNTS], emptyMap<String, Int>()),
                generatedSets = generated,
                textbooks = textbooks,
                downloadRecords = downloads,
                drillRecords = decodeOr(prefs[Store.DRILL_JSON], emptyList()),
                browserHistory = history,
                browserFavorites = (prefs[Store.BOOKMARKS] ?: emptySet()).toList(),
                browserTabs = decodeOr(prefs[Store.TABS_JSON], emptyList<String>()),
                localQuestions = LocalBank.load(ctx),
                settings = BackupSettings(
                    apiProvider = prefs[Store.API_PROVIDER] ?: "DeepSeek",
                    apiModel = prefs[Store.API_MODEL] ?: "",
                    searchEngine = prefs[Store.ENGINE] ?: "bing"
                )
            )
        )
    }

    /**
     * 写入已校验数据：全部编码先行，再单次 DataStore edit 原子落盘；
     * API Key 键不在写入清单内，永不触碰。合成套题 file 还原为本机合成目录路径
     * （PDF 文件本身不在备份内，缺失时列表如实显示「文件已删除」）。
     */
    suspend fun apply(ctx: Context, data: BackupData) {
        val d = BackupEngine.normalized(data)
        val syntheticDir = DownloadDirs.syntheticDir(ctx)
        val synthetic = d.generatedSets.map { g ->
            val filename = File(g.filename).name
            SyntheticMirror(
                name = g.name,
                file = if (filename.isEmpty()) "" else File(syntheticDir, filename).absolutePath,
                count = maxOf(g.count, g.questionIds.size),
                createdAt = g.createdAtEpochMs,
                questionIds = g.questionIds,
                id = g.id
            )
        }
        // 全部编码先行，失败则尚未写入任何键
        val syntheticJson = json.encodeToString(synthetic)
        val refCountsJson = json.encodeToString(d.questionRefCounts)
        val studiedJson = json.encodeToString(d.studiedModuleIds)
        val textbooksJson = json.encodeToString(d.textbooks)
        val downloadsJson = json.encodeToString(d.downloadRecords)
        val drillJson = json.encodeToString(d.drillRecords)
        val historyJson = json.encodeToString(d.browserHistory)
        val tabsJson = json.encodeToString(d.browserTabs)
        Store.editPrefs(ctx) { prefs ->
            prefs[Store.FAV] = d.favoriteQuestionIds.toSet()
            prefs[Store.WRONG] = d.wrongQuestionIds.toSet()
            prefs[Store.FAV_PAPERS] = d.favoritePaperIds.toSet()
            prefs[Store.SYNTHETIC] = syntheticJson
            prefs[Store.REF_COUNTS] = refCountsJson
            prefs[Store.STUDIED] = studiedJson
            prefs[Store.TEXTBOOKS_JSON] = textbooksJson
            prefs[Store.DOWNLOADS_JSON] = downloadsJson
            prefs[Store.DRILL_JSON] = drillJson
            prefs[Store.HISTORY_JSON] = historyJson
            prefs[Store.HISTORY] = d.browserHistory.map { it.url }.toSet()
            prefs[Store.BOOKMARKS] = d.browserFavorites.toSet()
            prefs[Store.TABS_JSON] = tabsJson
            if (d.settings.apiProvider.isNotEmpty()) prefs[Store.API_PROVIDER] = d.settings.apiProvider
            prefs[Store.API_MODEL] = d.settings.apiModel
            if (d.settings.searchEngine.isNotEmpty()) prefs[Store.ENGINE] = d.settings.searchEngine
            // 注意：Store.API_KEY 不在此清单，导入永不改动本机 Key。
        }
        // 本机搜集入库题：合并模式下 data 已是合并结果，覆盖模式下即导入内容；
        // 写入 filesDir/local-bank.json 并刷新匹配池。API Key 不参与。
        LocalBank.replaceAll(ctx, d.localQuestions)
        Repo.refreshLocalQuestions(ctx)
    }

    fun backupsDir(ctx: Context): File =
        File(ctx.getExternalFilesDir(null), "backups").apply { mkdirs() }

    /** 导出当前数据为 JSON 文件（应用外部 backups 目录），返回文件。 */
    suspend fun exportToFile(ctx: Context, prefix: String = "StudyBot备份"): File {
        val file = BackupEngine.makeFile(currentData(ctx), appVersion(ctx), "android", Date())
        val stamp = SimpleDateFormat("yyyyMMdd-HHmmss", Locale.getDefault()).format(Date())
        val out = File(backupsDir(ctx), "$prefix-$stamp.json")
        out.writeText(BackupEngine.encode(file), Charsets.UTF_8)
        return out
    }

    /** 分享备份文件（FileProvider，与 PDF 分享同一机制风格）。 */
    fun shareBackupIntent(ctx: Context, file: File): Intent? = try {
        val uri = FileProvider.getUriForFile(ctx, "com.tifen.review.fileprovider", file)
        Intent(Intent.ACTION_SEND).apply {
            type = "application/json"
            putExtra(Intent.EXTRA_STREAM, uri)
            putExtra(Intent.EXTRA_SUBJECT, file.name)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
    } catch (e: Exception) {
        null
    }
}
