package com.tifen.review.data

import android.content.Context
import android.net.Uri
import android.provider.OpenableColumns
import java.io.File
import java.security.MessageDigest
import kotlinx.serialization.Serializable
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

/**
 * 本机搜集入库题库（方案 A，2026-12-13）：用户在内置浏览器下载 / 系统文件选择器导入的
 * 公开试卷，经她自己的 API Key 转录、独立求解复核后存入本机。
 * 持久化为 filesDir/local-bank.json（应用私有目录），不回流云端主库；
 * 备份（Backup.kt）包含本机题条目，绝不含 API Key。
 * 图依赖但无随题图的题 matchExcluded=true，不进考点匹配池，figureNote 明示原因，
 * 不写任何占位话术。
 */
@Serializable
data class LocalQuestion(
    val id: String,
    val subject: String = "",
    val type: String = "",
    val stem: String = "",
    val options: List<String> = emptyList(),
    val answer: String = "",
    val analysis: String = "",
    val score: Double = 0.0,
    val tags: List<String> = emptyList(),
    val checkpointTags: List<String> = emptyList(),
    /** 来源标记：文件名（+ 页码），如「2026高三数学模拟卷.pdf 第3页 · 本机搜集入库」。 */
    val source: String = "",
    val sourceFile: String = "",
    val ingestedAtEpochMs: Long = 0,
    /** true = 原卷无答案，答案为独立求解生成的自做参考答案。 */
    val selfMadeAnswer: Boolean = false,
    val figureDependent: Boolean = false,
    val figure: String = "",
    val figureNote: String = "",
    val matchExcluded: Boolean = false
) {
    fun toDoable(no: Int): DoableQuestion = DoableQuestion(
        id = id, no = no, type = type, stem = stem, options = options,
        answer = answer, analysis = analysis, score = score, source = source,
        tags = tags, checkpointTags = checkpointTags, figure = figure,
        figureNote = figureNote, subject = subject, year = 0,
        sourceKind = "本机入库", matchExcluded = matchExcluded
    )
}

val COLLECT_SUBJECTS = listOf("数学", "英语", "物理", "化学", "生物")

/** 入库前公式清洗：Unicode 分数字形 / 分数斜线一律改 \frac{}{} 横杠上下分数。 */
fun cleanCollectFormula(text: String): String {
    if (text.isEmpty()) return text
    val fractions = mapOf(
        '½' to (1 to 2), '⅓' to (1 to 3), '⅔' to (2 to 3), '¼' to (1 to 4),
        '¾' to (3 to 4), '⅕' to (1 to 5), '⅖' to (2 to 5), '⅗' to (3 to 5),
        '⅘' to (4 to 5), '⅙' to (1 to 6), '⅚' to (5 to 6), '⅛' to (1 to 8),
        '⅜' to (3 to 8), '⅝' to (5 to 8), '⅞' to (7 to 8), '⅐' to (1 to 7),
        '⅑' to (1 to 9), '⅒' to (1 to 10)
    )
    var out = text
    for ((ch, nd) in fractions) {
        out = out.replace(ch.toString(), "$\\frac{${nd.first}}{${nd.second}}$")
    }
    // 上标数字 ⁄ 下标数字（如 ¹⁄₂）与普通数字 ⁄ 数字
    val sup = mapOf('⁰' to '0', '¹' to '1', '²' to '2', '³' to '3', '⁴' to '4',
        '⁵' to '5', '⁶' to '6', '⁷' to '7', '⁸' to '8', '⁹' to '9')
    val sub = mapOf('₀' to '0', '₁' to '1', '₂' to '2', '₃' to '3', '₄' to '4',
        '₅' to '5', '₆' to '6', '₇' to '7', '₈' to '8', '₉' to '9')
    out = Regex("([⁰¹²³⁴⁵⁶⁷⁸⁹]+)⁄([₀₁₂₃₄₅₆₇₈₉]+)").replace(out) { m ->
        val n = m.groupValues[1].map { sup[it] ?: it }.joinToString("")
        val d = m.groupValues[2].map { sub[it] ?: it }.joinToString("")
        "$\\frac{$n}{$d}$"
    }
    out = Regex("(?<![\\w.])(\\d+)⁄(\\d+)(?![\\w.])").replace(out) { m ->
        "$\\frac{${m.groupValues[1]}}{${m.groupValues[2]}}$"
    }
    // 模型偶尔把 $ 包裹写重（如 $$\\frac{1}{2}$$ 的行间式在行内题干里），折叠为单 $
    out = out.replace("$$\\frac", "$\\frac").replace("}$$", "}$")
    return out
}

/**
 * 查重归一化题干：清洗公式后只留汉字/字母/数字（小写），去掉空白、标点、
 * LaTeX 命令名与 $ 符号，使同一题的不同转录写法可比对。
 */
fun normalizedStemKey(stem: String): String {
    var s = cleanCollectFormula(stem)
    s = s.replace(Regex("\\\\[a-zA-Z]+"), "")
    s = s.lowercase()
    return s.filter { it.isLetterOrDigit() }
}

/** 本机题 id：local- 前缀 + 科目与归一化题干的 SHA-256 前 16 位，稳定唯一。 */
fun localQuestionId(subject: String, stem: String): String {
    val raw = subject + "|" + normalizedStemKey(stem)
    val digest = MessageDigest.getInstance("SHA-256").digest(raw.toByteArray(Charsets.UTF_8))
    return "local-" + digest.joinToString("") { String.format("%02x", it) }.take(16)
}

/**
 * 答案等价判定（原答案 vs 独立求解）：选择题比字母集合；其余比归一化文本
 * （去空白/标点/$、\frac{a}{b} 折成 a/b、\sqrt 保留被开方数、全半角统一）。
 * 保守判定：归一化后完全相等，或一方完整包含另一方且较短方长度足够，
 * 才算一致；拿不准一律不一致，调用方按「无法核实」跳过，绝不放行。
 */
fun answersEquivalent(original: String, solved: String, isChoice: Boolean): Boolean {
    fun letters(s: String): Set<Char> =
        s.uppercase().filter { it in 'A'..'H' }.toSet()
    if (isChoice) {
        val a = letters(original); val b = letters(solved)
        return a.isNotEmpty() && a == b
    }
    fun norm(s: String): String {
        var t = cleanCollectFormula(s)
        t = Regex("\\\\frac\\{([^{}]*)\\}\\{([^{}]*)\\}").replace(t) { m ->
            "${m.groupValues[1]}/${m.groupValues[2]}"
        }
        t = t.replace(Regex("\\\\[a-zA-Z]+"), "")
        t = t.replace("，", ",").replace("。", ".").replace("；", ";")
            .replace("：", ":").replace("（", "(").replace("）", ")")
            .replace("－", "-").replace("−", "-").replace("×", "x").replace("·", "")
        return t.lowercase().filter { !it.isWhitespace() && it != '$' && it != '。' }
            .trim('.', ';', ',', '，', '；')
    }
    val a = norm(original); val b = norm(solved)
    if (a.isEmpty() || b.isEmpty()) return false
    if (a == b) return true
    val (short, long) = if (a.length <= b.length) a to b else b to a
    // 主观题原答案常带过程、独立求解只给结论：结论被完整包含且长度足够才算一致
    return short.length >= 4 && long.contains(short)
}

/**
 * 把模型给的考点标签挂到二级考点体系：与目录考点名精确相等直接保留；
 * 一方完整包含另一方（且较短方 ≥3 字）时映射为目录原文名；挂不上的退回普通标签，
 * 仍可被考点匹配按关键词搜到，不丢弃、不编造考点名。
 */
fun mapCheckpointTags(
    rawTags: List<String>,
    catalogPointNames: List<String>
): Pair<List<String>, List<String>> {
    val catalog = catalogPointNames.distinct()
    val exact = catalog.toSet()
    val checkpoint = linkedSetOf<String>()
    val plain = linkedSetOf<String>()
    for (raw in rawTags.map { it.trim() }.filter { it.isNotEmpty() }) {
        when {
            raw in exact -> checkpoint += raw
            else -> {
                val hit = catalog.firstOrNull { name ->
                    (name.contains(raw) || raw.contains(name)) &&
                        minOf(name.length, raw.length) >= 3
                }
                if (hit != null) checkpoint += hit else plain += raw
            }
        }
    }
    return checkpoint.toList() to plain.toList()
}

object LocalBank {
    private val json = Json { ignoreUnknownKeys = true; encodeDefaults = true }

    @Volatile
    private var cache: List<LocalQuestion>? = null

    fun bankFile(ctx: Context): File = File(ctx.filesDir, "local-bank.json")

    /** 读取本机题库（带内存缓存；文件损坏时返回空并保留原文件，不静默覆盖）。 */
    @Synchronized
    fun load(ctx: Context): List<LocalQuestion> {
        cache?.let { return it }
        val file = bankFile(ctx)
        val list = try {
            if (file.exists() && file.length() > 0) {
                json.decodeFromString<List<LocalQuestion>>(file.readText(Charsets.UTF_8))
            } else emptyList()
        } catch (e: Exception) {
            emptyList()
        }
        val cleaned = sanitize(list)
        cache = cleaned
        return cleaned
    }

    /** 过滤非法条目：id 必须 local- 前缀、科目只收数英物化生、题干非空；同 id 去重。 */
    fun sanitize(list: List<LocalQuestion>): List<LocalQuestion> {
        val byId = LinkedHashMap<String, LocalQuestion>()
        for (q in list) {
            if (!q.id.startsWith("local-")) continue
            if (q.subject !in COLLECT_SUBJECTS) continue
            if (q.stem.isBlank()) continue
            val old = byId[q.id]
            if (old == null || q.ingestedAtEpochMs > old.ingestedAtEpochMs) byId[q.id] = q
        }
        return byId.values.sortedByDescending { it.ingestedAtEpochMs }
    }

    @Synchronized
    fun replaceAll(ctx: Context, list: List<LocalQuestion>): List<LocalQuestion> {
        val cleaned = sanitize(list)
        val file = bankFile(ctx)
        val tmp = File(ctx.filesDir, "local-bank.json.tmp")
        tmp.writeText(json.encodeToString(cleaned), Charsets.UTF_8)
        if (!tmp.renameTo(file)) {
            file.writeText(json.encodeToString(cleaned), Charsets.UTF_8)
            tmp.delete()
        }
        cache = cleaned
        return cleaned
    }

    /** 追加入库（同 id 已存在则不重复添加），返回实际新增条数。 */
    @Synchronized
    fun addAll(ctx: Context, questions: List<LocalQuestion>): Int {
        val current = load(ctx)
        val ids = current.map { it.id }.toSet()
        val fresh = questions.filter { it.id !in ids }
        if (fresh.isNotEmpty()) replaceAll(ctx, fresh + current)
        return fresh.size
    }

    @Synchronized
    fun delete(ctx: Context, id: String) {
        replaceAll(ctx, load(ctx).filter { it.id != id })
    }

    // ---------- 待入库文件：待入库目录 + 浏览器下载目录中的 PDF / 图片 ----------
    val PENDING_EXTENSIONS = setOf("pdf", "jpg", "jpeg", "png", "webp")

    fun pendingFiles(ctx: Context): List<File> {
        val dirs = listOf(DownloadDirs.collectDir(ctx), DownloadDirs.browserDir(ctx))
        val seen = mutableSetOf<String>()
        return dirs.flatMap { dir -> dir.listFiles()?.filter { it.isFile } ?: emptyList() }
            .filter { it.extension.lowercase() in PENDING_EXTENSIONS && it.length() > 0 }
            .filter { seen.add(it.absolutePath) }
            .sortedByDescending { it.lastModified() }
    }

    fun isInCollectDir(ctx: Context, file: File): Boolean =
        file.parentFile?.absolutePath == DownloadDirs.collectDir(ctx).absolutePath

    /**
     * 系统文件选择器导入：复制进待入库目录（同名自动加序号，不覆盖已有文件）。
     * 返回给用户看的结果文案。
     */
    fun importPending(ctx: Context, uri: Uri): String {
        return try {
            var name: String? = null
            var size: Long? = null
            ctx.contentResolver.query(
                uri, arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE), null, null, null
            )?.use { c ->
                if (c.moveToFirst()) {
                    name = c.getString(0)
                    if (!c.isNull(1)) size = c.getLong(1)
                }
            }
            val mime = ctx.contentResolver.getType(uri).orEmpty()
            val rawName = name?.takeIf { it.isNotBlank() } ?: when {
                mime == "application/pdf" -> "试卷.pdf"
                mime.startsWith("image/") -> "试卷图片.${mime.substringAfter('/').ifBlank { "jpg" }}"
                else -> "试卷文件"
            }
            val ext = rawName.substringAfterLast('.', "").lowercase()
            if (ext !in PENDING_EXTENSIONS) {
                return "只支持 PDF / JPG / PNG / WebP 文件，这个文件（$rawName）未导入。"
            }
            if (size != null && size!! > 100L * 1024 * 1024) {
                return "文件过大（约 ${size!! / 1024 / 1024}MB），超过 100MB 上限，未导入。"
            }
            val safe = rawName.replace(Regex("[\\\\/:*?\"<>|]"), "_")
            val dir = DownloadDirs.collectDir(ctx)
            var target = File(dir, safe)
            var n = 1
            while (target.exists()) {
                val stem = safe.substringBeforeLast('.')
                target = File(dir, "$stem ($n).$ext")
                n++
            }
            // 流式复制并限额：provider 不报大小时也不能无界写满存储，超限删半成品
            val maxBytes = 100L * 1024 * 1024
            var copied = 0L
            var overflow = false
            ctx.contentResolver.openInputStream(uri)?.use { input ->
                target.outputStream().use { output ->
                    val buf = ByteArray(64 * 1024)
                    while (true) {
                        val n = input.read(buf)
                        if (n < 0) break
                        copied += n
                        if (copied > maxBytes) { overflow = true; break }
                        output.write(buf, 0, n)
                    }
                }
            } ?: return "导入失败：无法读取该文件。"
            if (overflow) {
                target.delete()
                return "文件过大，超过 100MB 上限，未导入。"
            }
            if (target.length() == 0L) {
                target.delete()
                return "导入失败：文件为空。"
            }
            "已导入待入库：${target.name}"
        } catch (e: Exception) {
            "导入失败：${e.message ?: "未知错误"}"
        }
    }
}
