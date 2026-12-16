package com.tifen.review.data

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.core.stringSetPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import java.io.File
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.withContext
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

val Context.dataStore: DataStore<Preferences> by preferencesDataStore(name = "studybot")

private val json = Json { ignoreUnknownKeys = true; isLenient = true; coerceInputValues = true }

/**
 * 条目 -> 结构化套卷映射（纯函数，规则顺序即优先级，先到先得不覆盖）：
 * 1. 真题：papers-structured/index.json 的 paperIndexIds；
 * 2. 模拟卷：条目 id 去 -paper/-answer 后缀 == mock 索引 id；
 * 3. 模拟卷：filename 与 mock 索引 paperFile/answerFile.filename 唯一精确匹配；
 * 4. 模拟卷：sourceUrl 与 mock 索引 paperFile/answerFile.sourceUrl 唯一精确匹配。
 * 仅结构化套卷 questions 非空才入表；重名 filename（如英语写作专题套）靠规则 2 消歧，
 * 规则 3/4 只认唯一命中，绝不猜。
 */
fun buildPreviewMap(
    papers: List<PaperIndex>,
    structuredIndex: StructuredIndex,
    structuredPapers: Map<String, StructuredPaper>,
    mockIndex: MockIndex,
    mockPapers: Map<String, StructuredPaper>
): Map<String, StructuredPaper> {
    val map = mutableMapOf<String, StructuredPaper>()
    for (entry in structuredIndex.papers) {
        val sp = structuredPapers[entry.id]?.takeIf { it.questions.isNotEmpty() } ?: continue
        for (pid in entry.paperIndexIds) {
            if (pid !in map) map[pid] = sp
        }
    }
    val byFilename = mutableMapOf<String, MutableSet<String>>()
    val bySource = mutableMapOf<String, MutableSet<String>>()
    for (entry in mockIndex.papers) {
        if (mockPapers[entry.id]?.questions.isNullOrEmpty()) continue
        for (file in listOfNotNull(entry.paperFile, entry.answerFile)) {
            if (file.filename.isNotBlank()) {
                byFilename.getOrPut(file.filename) { mutableSetOf() } += entry.id
            }
            val src = file.sourceUrl
            if (!src.isNullOrBlank()) {
                bySource.getOrPut(src) { mutableSetOf() } += entry.id
            }
        }
    }
    for (entry in papers) {
        if (entry.examType != "mock" || entry.id in map) continue
        val candidate = entry.id.removeSuffix("-paper").removeSuffix("-answer")
        val byId = mockPapers[candidate]?.takeIf { it.questions.isNotEmpty() }
        if (byId != null) {
            map[entry.id] = byId
            continue
        }
        val fnIds = byFilename[entry.filename]
        val byName = if (fnIds != null && fnIds.size == 1) mockPapers[fnIds.first()] else null
        if (byName != null) {
            map[entry.id] = byName
            continue
        }
        if (entry.sourceUrl.isNotBlank()) {
            val srcIds = bySource[entry.sourceUrl]
            if (srcIds != null && srcIds.size == 1) {
                mockPapers[srcIds.first()]?.let { map[entry.id] = it }
            }
        }
    }
    return map
}

/** assets 只读加载：任何解析失败都返回空集合并把错误记在 loadErrors，绝不崩溃。 */
object Repo {
    var loadErrors: List<String> = emptyList()
        private set

    var catalog: ReviewCatalog = ReviewCatalog()
        private set
    var papers: List<PaperIndex> = emptyList()
        private set
    var formulas: List<Formula> = emptyList()
        private set
    var demos: List<DemoModel> = emptyList()
        private set
    var structuredIndex: StructuredIndex = StructuredIndex()
        private set
    var structuredPapers: Map<String, StructuredPaper> = emptyMap()
        private set
    var mockIndex: MockIndex = MockIndex()
        private set
    var mockPapers: Map<String, StructuredPaper> = emptyMap()
        private set
    /** 试卷预览映射：papers-index 条目 id -> 随包内置的结构化套卷。
     *  修复「该试卷没有在线地址」：无直链的模拟卷只要有结构化数据就本地整卷预览。
     *  映射规则见 buildPreviewMap（与 iOS Stores.swift / scripts/preview_audit.py 一致）。 */
    var previewPaperByEntryId: Map<String, StructuredPaper> = emptyMap()
        private set
    var vectorBank: List<BankQuestion> = emptyList()
        private set
    /** 本机搜集入库题（filesDir/local-bank.json）：合并进考点匹配池与做题池，
     *  matchExcluded（图依赖无图）的题不进匹配。 */
    var localQuestions: List<LocalQuestion> = emptyList()
        private set

    var lessons: Map<String, ReviewLesson> = emptyMap()
        private set

    @Volatile
    var lessonsLoaded: Boolean = false
        private set

    @Volatile
    var loaded: Boolean = false
        private set

    suspend fun load(context: Context) {
        if (loaded) return
        withContext(Dispatchers.IO) {
            val errors = mutableListOf<String>()
            fun <T> readAsset(path: String, parse: (String) -> T, fallback: T): T {
                return try {
                    val text = context.assets.open(path).bufferedReader().use { it.readText() }
                    parse(text)
                } catch (e: Exception) {
                    errors += "$path: ${e.message ?: e.javaClass.simpleName}"
                    fallback
                }
            }
            catalog = readAsset("review-catalog.json", { json.decodeFromString<ReviewCatalog>(it) }, ReviewCatalog())
            papers = readAsset("papers-index.json", { json.decodeFromString<List<PaperIndex>>(it) }, emptyList())
            formulas = readAsset("formulas.json", { json.decodeFromString<FormulaBook>(it).formulas }, emptyList())
            // v9.3 Lane D：真 3D 模型分包（13 个，数理化生四科；地理不在真 3D 范围内）
            val demoFiles = listOf("demo-math.json", "demo-physics.json", "demo-chem.json", "demo-bio.json", "demo-geo.json", "demo-true3d-batch1.json", "demo-true3d-batch2.json", "demo-true3d-batch3.json", "demo-true3d-batch4.json", "demo-true3d-batch5.json", "demo-true3d-batch6.json", "demo-true3d-batch7.json", "demo-chem-benchmark.json", "demo-chem-b1.json", "demo-bio-b6.json", "demo-phys-b3.json", "demo-phys-b45.json", "demo-math-b7.json", "demo-b8-explorers.json")
            demos = demoFiles.flatMap { f ->
                readAsset("demo-packs/$f", { json.decodeFromString<List<DemoModel>>(it) }, emptyList())
            }
            structuredIndex = readAsset(
                "papers-structured/index.json",
                { json.decodeFromString<StructuredIndex>(it) },
                StructuredIndex()
            )
            val map = mutableMapOf<String, StructuredPaper>()
            for (entry in structuredIndex.papers) {
                val p = readAsset(
                    "papers-structured/${entry.file}",
                    { json.decodeFromString<StructuredPaper>(it) },
                    null
                )
                if (p != null) map[entry.id] = p
            }
            structuredPapers = map
            // v9.2 Lane D：结构化模拟卷（mock-papers/，与真题同一套 StructuredPaper 模型）
            mockIndex = readAsset(
                "mock-papers/index.json",
                { json.decodeFromString<MockIndex>(it) },
                MockIndex()
            )
            val mockMap = mutableMapOf<String, StructuredPaper>()
            for (entry in mockIndex.papers) {
                val f = entry.structuredFile ?: continue
                val p = readAsset(
                    "mock-papers/$f",
                    { json.decodeFromString<StructuredPaper>(it) },
                    null
                )
                if (p != null) mockMap[entry.id] = p
            }
            mockPapers = mockMap
            previewPaperByEntryId = buildPreviewMap(
                papers = papers,
                structuredIndex = structuredIndex,
                structuredPapers = structuredPapers,
                mockIndex = mockIndex,
                mockPapers = mockPapers
            )
            vectorBank = readAsset(
                "questions/vector-bank.json",
                { json.decodeFromString<List<BankQuestion>>(it) },
                emptyList()
            )
            localQuestions = LocalBank.load(context)
            loadErrors = errors
            loaded = true
        }
    }

    /** 考点五段式（review-lessons.json，约 11MB）：首次打开模块详情时才加载，不拖启动速度。 */
    suspend fun loadLessons(context: Context) {
        if (lessonsLoaded) return
        withContext(Dispatchers.IO) {
            if (lessonsLoaded) return@withContext
            try {
                val text = context.assets.open("review-lessons.json").bufferedReader().use { it.readText() }
                lessons = json.decodeFromString<ReviewLessonsFile>(text).lessons
            } catch (e: Exception) {
                loadErrors = loadErrors + "review-lessons.json: ${e.message ?: e.javaClass.simpleName}"
            }
            lessonsLoaded = true
        }
    }

    /** 搜集入库 / 备份恢复后刷新本机题缓存，匹配与做题立刻可见。 */
    fun refreshLocalQuestions(context: Context) {
        localQuestions = LocalBank.load(context)
    }

    /** 考点五段式 lookup（键 "<moduleId>-<pointIndex>"，pointIndex 从 1 计）。 */
    fun lessonFor(moduleId: Int, pointIndex: Int): ReviewLesson? = lessons["$moduleId-$pointIndex"]

    // ---------- 真题搜索：本地模糊搜，年份/省份/科目/关键词，多命中倒序 ----------
    fun searchPapers(query: String): List<PaperIndex> {
        val q = query.trim()
        if (q.isEmpty()) return papers.filter { it.kind == "paper" }.sortedByDescending { it.year }
        // v10 多词 AND + 大小写不敏感 + note/source/grade/examType 全字段
        val terms = q.lowercase().split(Regex("\\s+")).filter { it.isNotEmpty() }
        val hits = papers.filter { p ->
            if (p.kind != "paper") return@filter false
            val hay = listOf(
                p.year.toString(), p.province, p.subject, p.filename, p.id,
                p.note, p.source, p.grade, p.examType, p.credibility
            ).joinToString(" ").lowercase()
            terms.all { hay.contains(it) }
        }
        return hits.sortedWith(compareByDescending<PaperIndex> { it.year }.thenBy { it.subject })
    }

    /** 试卷文件名去后缀取“题头”：去掉扩展名后，在首次出现的“试卷”或“模拟卷”处截断。
     * 真题如“2026年新高考II卷数学试卷.pdf”→“2026年新高考II卷数学”；
     * 模拟卷如“2025年北京市海淀区高三数学模拟卷.pdf”→“2025年北京市海淀区高三数学”
     * （旧逻辑只认“试卷”，模拟卷文件名不含“试卷”时截不断，答案永远匹配不上）。
     * 无上述后缀时返回去扩展名的全名；空题头返回空串，调用方据此不匹配。 */
    private fun paperBase(filename: String): String {
        val stem = filename.substringBeforeLast(".")
        val cut = listOf(stem.indexOf("试卷"), stem.indexOf("模拟卷")).filter { it >= 0 }.minOrNull()
        return if (cut != null) stem.substring(0, cut) else stem
    }

    fun answerFor(paper: PaperIndex): PaperIndex? {
        val base = paperBase(paper.filename)
        if (base.isEmpty()) return null
        return papers.firstOrNull { it.kind == "answer" && it.filename.startsWith(base) && it.subject == paper.subject && it.year == paper.year }
    }

    // ---------- 考点匹配：分词 + 子串 + 同义词，对向量题（道数以 vector-bank.json 实测为准）+ 结构化真题 + 结构化模拟卷（见各自 index.json） ----------
    val synonyms: Map<String, List<String>> = mapOf(
        "异面直线" to listOf("异面", "直线", "夹角"),
        "椭圆" to listOf("椭圆", "圆锥曲线", "焦点"),
        "弦长" to listOf("弦长", "弦长公式", "弦长问题", "相交弦", "中点弦", "弦心距", "椭圆弦长", "双曲线弦长", "抛物线弦长", "焦点弦", "圆的弦长"), // v9.51: 去单字「弦」(误召正弦)与「直线与圆」(过宽, 非弦长题亦命中)
        "电流" to listOf("电流", "恒定电流", "欧姆定律"),
        "电阻" to listOf("电阻", "电阻定律", "串并联"),
        "函数" to listOf("函数", "单调性", "值域"),
        "导数" to listOf("导数", "切线", "极值"),
        "向量" to listOf("向量", "空间向量", "数量积"),
        "基因" to listOf("基因", "遗传", "DNA"),
        "大气环流" to listOf("大气", "环流", "气压带", "风带"),
        "原电池" to listOf("原电池", "电化学", "电极"),
        "平抛" to listOf("平抛", "抛体", "运动"),
        "碰撞" to listOf("碰撞", "动量", "弹性碰撞")
    )

    private fun tokens(query: String): List<String> {
        val expanded = mutableListOf<String>()
        val raw = query.trim().split(Regex("[\\s,，。；;、]+")).filter { it.isNotEmpty() }
        for (t in raw) {
            expanded += t
            synonyms[t]?.let { expanded += it }
            // 2 字切分兜底：让“异面直线夹角”能拆出“异面”“直线”“夹角”
            if (t.length >= 4) {
                var i = 0
                while (i + 2 <= t.length) { expanded += t.substring(i, i + 2); i += 2 }
            }
        }
        return expanded.distinct()
    }

    /** 强相关 = 任一 token 命中题干/标签/来源；无强相关时返回按 token 命中数排序的前 10 道兜底推荐。 */
    fun matchQuestions(query: String, subject: String = "全部"): List<DoableQuestion> {
        val toks = tokens(query)
        if (toks.isEmpty()) return emptyList()
        val poolAll: List<DoableQuestion> =
            vectorBank.mapIndexed { i, q -> q.toDoable(i) } +
                structuredPapers.values.flatMap { sp -> sp.questions.map { q -> q.toDoable(sp.paper.subject, sp.paper.year, "真题") } } +
                mockPapers.values.flatMap { sp -> sp.questions.map { q -> q.toDoable(sp.paper.subject, sp.paper.year, "模拟") } } +
                localQuestions.mapIndexed { i, q -> q.toDoable(i + 1) }
        val pool0 = poolAll.filter { !it.matchExcluded && !it.hasMissingOptionFigure() }
        val pool = if (subject == "全部") pool0 else pool0.filter { it.subject.contains(subject) || subject.contains(it.subject) && it.subject.isNotBlank() }
        fun score(q: DoableQuestion): Int {
            // v9.50: hay 纳入 tags+checkpointTags (原只搜题干/来源/题型, 多考点标签搜不到)
            val hay = q.stem + " " + q.source + " " + q.type + " " +
                q.tags.joinToString(" ") + " " + q.checkpointTags.joinToString(" ")
            var s = 0
            for (t in toks) {
                if (hay.contains(t)) s += if (t.length >= 3) 3 else 2
            }
            return s
        }
        val scored = pool.map { it to score(it) }
        val strong = scored.filter { it.second >= 3 }.sortedByDescending { it.second }.map { it.first }
        if (strong.isNotEmpty()) return strong
        return scored.sortedByDescending { it.second }.filter { it.second > 0 }.take(10).map { it.first }
    }

    fun allDoable(): List<DoableQuestion> =
        vectorBank.mapIndexed { i, q -> q.toDoable(i) } +
            structuredPapers.values.flatMap { sp -> sp.questions.map { q -> q.toDoable(sp.paper.subject, sp.paper.year, "真题") } } +
            mockPapers.values.flatMap { sp -> sp.questions.map { q -> q.toDoable(sp.paper.subject, sp.paper.year, "模拟") } } +
            localQuestions.mapIndexed { i, q -> q.toDoable(i + 1) }
}

// ---------- DataStore：只存 id，不存题面 ----------
object Store {
    val FAV = stringSetPreferencesKey("fav_questions")
    val WRONG = stringSetPreferencesKey("wrong_questions")
    val FAV_PAPERS = stringSetPreferencesKey("fav_papers")
    val SYNTHETIC = stringPreferencesKey("synthetic_sets_json") // [{name, ids:[...], createdAt}]
    val REF_COUNTS = stringPreferencesKey("question_ref_counts_json") // {题id: 引用次数}（v9.52）
    val ENGINE = stringPreferencesKey("search_engine") // bing | baidu
    val HISTORY = stringSetPreferencesKey("browser_history")
    val BOOKMARKS = stringSetPreferencesKey("browser_bookmarks")
    val API_KEY = stringPreferencesKey("photo_solve_api_key")
    val API_PROVIDER = stringPreferencesKey("photo_solve_provider") // DeepSeek | 豆包
    val API_MODEL = stringPreferencesKey("photo_solve_model") // 可空，空时按服务商取默认值
    val COLLECT_SUBJECT = stringPreferencesKey("collect_ingest_subject") // 搜集入库上次科目
    val APPEARANCE = stringPreferencesKey("appearance_mode") // system|light|dark，默认 system（跟随系统）
    // v9.52 备份恢复专用保留键：本端无原生 UI 的跨端字段在此保存，导出时并入、导入时写入，不丢失。
    val STUDIED = stringPreferencesKey("studied_modules_json") // [moduleId,...]（iOS 已学模块）
    val TEXTBOOKS_JSON = stringPreferencesKey("textbooks_json")
    val DOWNLOADS_JSON = stringPreferencesKey("download_records_json")
    val DRILL_JSON = stringPreferencesKey("drill_records_json")
    val HISTORY_JSON = stringPreferencesKey("browser_history_json") // [{url,visitedAtEpochMs}]
    val TABS_JSON = stringPreferencesKey("browser_tabs_json")

    /** v9.52 备份：一次性快照全部偏好（只读）。 */
    suspend fun snapshotPrefs(ctx: Context): Preferences = ctx.dataStore.data.first()

    /** v9.52 备份恢复：单次 DataStore edit 原子写入全部白名单键（失败整体不落盘）。 */
    suspend fun editPrefs(ctx: Context, block: (androidx.datastore.preferences.core.MutablePreferences) -> Unit) {
        ctx.dataStore.edit { prefs -> block(prefs) }
    }

    fun favFlow(ctx: Context): Flow<Set<String>> = ctx.dataStore.data.map { it[FAV] ?: emptySet() }
    fun wrongFlow(ctx: Context): Flow<Set<String>> = ctx.dataStore.data.map { it[WRONG] ?: emptySet() }
    fun favPapersFlow(ctx: Context): Flow<Set<String>> = ctx.dataStore.data.map { it[FAV_PAPERS] ?: emptySet() }
    fun syntheticFlow(ctx: Context): Flow<String> = ctx.dataStore.data.map { it[SYNTHETIC] ?: "[]" }

    private fun decodeRefCounts(raw: String?): Map<String, Int> = try {
        if (raw.isNullOrBlank()) emptyMap()
        else json.decodeFromString<Map<String, Int>>(raw)
            .filterKeys { it.isNotBlank() }.filterValues { it > 0 }
    } catch (e: Exception) {
        emptyMap()
    }

    fun refCountsFlow(ctx: Context): Flow<Map<String, Int>> =
        ctx.dataStore.data.map { decodeRefCounts(it[REF_COUNTS]) }
    fun engineFlow(ctx: Context): Flow<String> = ctx.dataStore.data.map { it[ENGINE] ?: "bing" }
    fun historyFlow(ctx: Context): Flow<Set<String>> = ctx.dataStore.data.map { it[HISTORY] ?: emptySet() }
    fun bookmarksFlow(ctx: Context): Flow<Set<String>> = ctx.dataStore.data.map { it[BOOKMARKS] ?: emptySet() }
    fun apiKeyFlow(ctx: Context): Flow<String> = ctx.dataStore.data.map { it[API_KEY] ?: "" }
    fun apiProviderFlow(ctx: Context): Flow<String> = ctx.dataStore.data.map { it[API_PROVIDER] ?: "DeepSeek" }
    fun apiModelFlow(ctx: Context): Flow<String> = ctx.dataStore.data.map { it[API_MODEL] ?: "" }
    fun collectSubjectFlow(ctx: Context): Flow<String> =
        ctx.dataStore.data.map { it[COLLECT_SUBJECT]?.takeIf { s -> s in COLLECT_SUBJECTS } ?: "数学" }

    /** 外观三档原始值（system|light|dark）；未知/缺失回落 system。UI 层映射 AppearanceMode。 */
    fun appearanceFlow(ctx: Context): Flow<String> =
        ctx.dataStore.data.map {
            it[APPEARANCE]?.takeIf { v -> v == "system" || v == "light" || v == "dark" } ?: "system"
        }

    suspend fun toggle(ctx: Context, key: Preferences.Key<Set<String>>, id: String) {
        ctx.dataStore.edit { prefs ->
            val cur = prefs[key] ?: emptySet()
            prefs[key] = if (cur.contains(id)) cur - id else cur + id
        }
    }

    suspend fun toggleFav(ctx: Context, id: String) = toggle(ctx, FAV, id)
    suspend fun toggleWrong(ctx: Context, id: String) = toggle(ctx, WRONG, id)
    suspend fun toggleFavPaper(ctx: Context, id: String) = toggle(ctx, FAV_PAPERS, id)
    suspend fun toggleBookmark(ctx: Context, url: String) = toggle(ctx, BOOKMARKS, url)

    suspend fun addWrong(ctx: Context, id: String) {
        ctx.dataStore.edit { prefs ->
            prefs[WRONG] = (prefs[WRONG] ?: emptySet()) + id
        }
    }

    suspend fun addHistory(ctx: Context, url: String) {
        ctx.dataStore.edit { prefs ->
            val cur = (prefs[HISTORY] ?: emptySet()) + url
            prefs[HISTORY] = cur.toList().takeLast(100).toSet()
        }
    }

    suspend fun setEngine(ctx: Context, engine: String) {
        ctx.dataStore.edit { it[ENGINE] = engine }
    }

    suspend fun setApiKey(ctx: Context, key: String) {
        ctx.dataStore.edit { it[API_KEY] = key }
    }

    suspend fun setApiProvider(ctx: Context, provider: String) {
        ctx.dataStore.edit { it[API_PROVIDER] = provider }
    }

    suspend fun setApiModel(ctx: Context, model: String) {
        ctx.dataStore.edit { it[API_MODEL] = model }
    }

    suspend fun setCollectSubject(ctx: Context, subject: String) {
        if (subject in COLLECT_SUBJECTS) ctx.dataStore.edit { it[COLLECT_SUBJECT] = subject }
    }

    suspend fun setAppearance(ctx: Context, value: String) {
        if (value == "system" || value == "light" || value == "dark") {
            ctx.dataStore.edit { it[APPEARANCE] = value }
        }
    }

    suspend fun saveSynthetic(ctx: Context, jsonText: String) {
        ctx.dataStore.edit { it[SYNTHETIC] = jsonText }
    }

    suspend fun readSynthetic(ctx: Context): String = ctx.dataStore.data.first()[SYNTHETIC] ?: "[]"

    /** v10 演练交卷落盘：追加到 DRILL_JSON（备份导出自动带上），保留最近 200 条。 */
    suspend fun recordDrill(ctx: Context, paperId: String, score: Int, totalScore: Int) {
        val now = System.currentTimeMillis()
        ctx.dataStore.edit { prefs ->
            val cur: List<BackupDrillRecord> = try {
                json.decodeFromString(prefs[DRILL_JSON] ?: "[]")
            } catch (e: Exception) { emptyList() }
            val next = (listOf(
                BackupDrillRecord("drill-$paperId-$now", paperId, maxOf(0, score), maxOf(0, totalScore), now)
            ) + cur).take(200)
            prefs[DRILL_JSON] = json.encodeToString(next)
        }
    }

    /** PDF 生成成功后调用：被引用每题 +1（同批重复 id 只计一次，空 id 跳过）。
     *  DataStore edit 为原子事务，写入后 Flow 发射新值，列表即时刷新。 */
    suspend fun recordQuestionReferences(ctx: Context, ids: Collection<String>) {
        val uniq = ids.filter { it.isNotBlank() }.distinct()
        if (uniq.isEmpty()) return
        ctx.dataStore.edit { prefs ->
            val cur = decodeRefCounts(prefs[REF_COUNTS]).toMutableMap()
            uniq.forEach { cur[it] = (cur[it] ?: 0) + 1 }
            prefs[REF_COUNTS] = json.encodeToString<Map<String, Int>>(cur)
        }
    }
}

// ---------- 下载文件目录：应用私有目录 ----------
object DownloadDirs {
    fun papersDir(ctx: Context): File = File(ctx.getExternalFilesDir(null), "papers").apply { mkdirs() }
    fun bankDir(ctx: Context): File = File(ctx.getExternalFilesDir(null), "banks").apply { mkdirs() }
    fun browserDir(ctx: Context): File = File(ctx.getExternalFilesDir(null), "browser").apply { mkdirs() }
    fun syntheticDir(ctx: Context): File = File(ctx.getExternalFilesDir(null), "synthetic").apply { mkdirs() }
    /** 搜集入库待入库目录：文件选择器导入复制到这里；浏览器下载在 browserDir，两处一并列为待入库。 */
    fun collectDir(ctx: Context): File = File(ctx.getExternalFilesDir(null), "collect-pending").apply { mkdirs() }

    fun downloadedPaper(ctx: Context, paper: PaperIndex): File? {
        val f = File(papersDir(ctx), paper.filename)
        return if (f.exists() && f.length() > 0) f else null
    }

    /** 用 FileProvider 分享/打开 PDF（系统查看器兜底）。 */
    fun viewPdfIntent(ctx: Context, file: File): Intent? {
        return try {
            val uri: Uri = FileProvider.getUriForFile(ctx, "com.tifen.review.fileprovider", file)
            Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/pdf")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
        } catch (e: Exception) {
            null
        }
    }
}
