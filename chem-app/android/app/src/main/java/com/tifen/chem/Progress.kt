package com.tifen.chem

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import org.json.JSONArray
import org.json.JSONObject

/**
 * 学习进度（lane7）：例题作答记录（尝试/答对/查看解答）本地持久化，
 * 与收藏一起支持 JSON 导出/导入（合并校验：并集去重、计数取大、时间取新；
 * 损坏/版本不兼容时报错且不破坏现有数据）。
 */
data class QuestionProgress(
    val attempts: Int = 0,
    val correct: Int = 0,
    val viewedSolution: Boolean = false,
    val lastAt: Long = 0L
)

object ProgressStore {
    private const val PREFS = "chem_progress"
    private const val KEY = "questions_json"

    var records by mutableStateOf<Map<String, QuestionProgress>>(emptyMap())
        private set
    private var appContext: Context? = null

    fun init(context: Context) {
        appContext = context.applicationContext
        val text = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY, null) ?: return
        records = try {
            parseRecords(JSONObject(text))
        } catch (e: Exception) {
            emptyMap() // 损坏时保持空，不闪退
        }
    }

    private fun persist() {
        val obj = JSONObject()
        for ((id, r) in records) {
            obj.put(id, JSONObject()
                .put("attempts", r.attempts)
                .put("correct", r.correct)
                .put("viewed", r.viewedSolution)
                .put("lastAt", r.lastAt))
        }
        appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            ?.edit()?.putString(KEY, obj.toString())?.apply()
    }

    fun recordAnswer(questionId: String, isCorrect: Boolean) {
        if (questionId.isBlank()) return
        val old = records[questionId] ?: QuestionProgress()
        records = records + (questionId to old.copy(
            attempts = old.attempts + 1,
            correct = old.correct + if (isCorrect) 1 else 0,
            lastAt = System.currentTimeMillis()
        ))
        persist()
    }

    fun recordViewedSolution(questionId: String) {
        if (questionId.isBlank()) return
        val old = records[questionId] ?: QuestionProgress()
        if (old.viewedSolution) return
        records = records + (questionId to old.copy(
            viewedSolution = true,
            lastAt = System.currentTimeMillis()
        ))
        persist()
    }

    val attemptedCount: Int get() = records.values.count { it.attempts > 0 }
    val correctCount: Int get() = records.values.count { it.correct > 0 }
    val viewedCount: Int get() = records.values.count { it.viewedSolution }
    val totalAttempts: Int get() = records.values.sumOf { it.attempts }

    /** 合并导入：计数取大、查看标记取或、时间取新。返回合并后题目数。 */
    fun mergeFrom(incoming: Map<String, QuestionProgress>): Int {
        val merged = HashMap(records)
        for ((id, inc) in incoming) {
            val old = merged[id]
            merged[id] = if (old == null) inc else QuestionProgress(
                attempts = maxOf(old.attempts, inc.attempts),
                correct = maxOf(old.correct, inc.correct),
                viewedSolution = old.viewedSolution || inc.viewedSolution,
                lastAt = maxOf(old.lastAt, inc.lastAt)
            )
        }
        records = merged
        persist()
        return records.size
    }

    fun clearAll() {
        records = emptyMap()
        persist()
    }

    internal fun parseRecords(obj: JSONObject): Map<String, QuestionProgress> {
        val out = HashMap<String, QuestionProgress>()
        val keys = obj.keys()
        while (keys.hasNext()) {
            val id = keys.next()
            val o = obj.optJSONObject(id) ?: continue
            out[id] = QuestionProgress(
                attempts = o.optInt("attempts", 0).coerceAtLeast(0),
                correct = o.optInt("correct", 0).coerceAtLeast(0),
                viewedSolution = o.optBoolean("viewed", false),
                lastAt = o.optLong("lastAt", 0L).coerceAtLeast(0L)
            )
        }
        return out
    }
}

/** JSON 备份：收藏（五分类）+ 例题进度 + 画质设置。格式带 app/version 校验头。 */
object BackupManager {
    const val FORMAT = "chemx-backup"
    const val VERSION = 1

    data class ImportSummary(
        val favoritesAdded: Int,
        val progressQuestions: Int,
        val settingsApplied: Boolean,
        val exportedAt: Long
    )

    fun exportJson(): String {
        val root = JSONObject()
        root.put("format", FORMAT)
        root.put("version", VERSION)
        root.put("app", "化境ChemX")
        root.put("exportedAt", System.currentTimeMillis())
        root.put("favorites", JSONObject()
            .put("experiments", JSONArray(Favorites.experiments.sorted()))
            .put("reactions", JSONArray(Favorites.reactions.sorted()))
            .put("compounds", JSONArray(Favorites.compounds.sorted()))
            .put("topics", JSONArray(Favorites.topics.sorted()))
            .put("formulas", JSONArray(Favorites.formulas.sorted())))
        val progress = JSONObject()
        for ((id, r) in ProgressStore.records) {
            progress.put(id, JSONObject()
                .put("attempts", r.attempts)
                .put("correct", r.correct)
                .put("viewed", r.viewedSolution)
                .put("lastAt", r.lastAt))
        }
        root.put("progress", JSONObject().put("questions", progress))
        root.put("settings", AppSettings.exportJson())
        return root.toString(2)
    }

    /**
     * 导入并合并。先完整校验（格式头、版本、结构），全部通过后才写入；
     * 任一步失败抛 IllegalArgumentException 且不修改现有数据。
     */
    fun importJson(text: String): ImportSummary {
        val root = try {
            JSONObject(text)
        } catch (e: Exception) {
            throw IllegalArgumentException("文件不是有效的 JSON，已取消导入（现有数据未改动）")
        }
        if (root.optString("format") != FORMAT) {
            throw IllegalArgumentException("不是化境ChemX 备份文件（format 不匹配），已取消导入")
        }
        val version = root.optInt("version", -1)
        if (version < 1 || version > VERSION) {
            throw IllegalArgumentException("备份版本 v$version 与当前 App 不兼容，已取消导入")
        }
        val fav = root.optJSONObject("favorites")
            ?: throw IllegalArgumentException("备份缺少收藏数据，已取消导入")
        fun idSet(key: String): Set<String> {
            val arr = fav.optJSONArray(key) ?: return emptySet()
            val out = LinkedHashSet<String>()
            for (i in 0 until arr.length()) {
                val id = arr.optString(i, "").trim()
                if (id.isNotEmpty() && id.length <= 200) out.add(id)
            }
            return out
        }
        val experiments = idSet("experiments")
        val reactions = idSet("reactions")
        val compounds = idSet("compounds")
        val topics = idSet("topics")
        val formulas = idSet("formulas")
        val progressObj = root.optJSONObject("progress")?.optJSONObject("questions")
        val progress = if (progressObj != null) {
            ProgressStore.parseRecords(progressObj)
        } else {
            emptyMap()
        }
        val settingsObj = root.optJSONObject("settings")
        // 校验全部通过后统一合并写入
        val added = Favorites.mergeFrom(compounds, experiments, reactions, formulas, topics)
        val progressCount = ProgressStore.mergeFrom(progress)
        val settingsApplied = settingsObj != null && AppSettings.importJson(settingsObj)
        return ImportSummary(
            favoritesAdded = added,
            progressQuestions = progressCount,
            settingsApplied = settingsApplied,
            exportedAt = root.optLong("exportedAt", 0L)
        )
    }
}
