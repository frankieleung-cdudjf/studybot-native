package com.tifen.chem

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import org.json.JSONArray
import org.json.JSONObject

/**
 * 工业反应专区数据（lane11）：
 * 优先读取 lane9 并行产出的 assets/industrial.json（及同名变体），字段多别名容错；
 * 文件缺失/字段不全时用内置精选兜底（≥8 主题 + 流程题），保证专区永不空页、不闪退。
 * 每步带装置作用/进料/产物/考场可能问题（examAngles），供 3D 下方分步详情卡全量呈现，
 * 3D 模型上只留简标，避免拥挤。
 */

/** 考场可能问题分析视角：可能怎么问 + 答题角度/要点。 */
data class ExamAngle(val question: String, val analysis: String)

data class IndustrialStep(
    val title: String,
    val description: String = "",
    val equation: String = "",
    val condition: String = "",
    /** 装置/仪器名（3D 建模与简标依据） */
    val apparatus: String = "",
    /** 装置作用（3D 下方详情卡） */
    val apparatusFunction: String = "",
    val inputs: List<String> = emptyList(),
    val outputs: List<String> = emptyList(),
    val phenomenon: String = "",
    /** 数据 ionicEquation（结构化字段逐项解析，空表示本步不单列离子式） */
    val ionicEquation: String = "",
    /** 粒子类型：bubbles/sparks/steam/crystals/swirl/gas/precipitate/flame/dust */
    val particle: String = "swirl",
    val colorHex: Int = 0x14B8A6,
    val examAngles: List<ExamAngle> = emptyList()
)

data class IndustrialTheme(
    val id: String,
    val title: String,
    val subtitle: String = "",
    val category: String = "工业流程",
    val summary: String = "",
    val rawMaterials: List<String> = emptyList(),
    val products: List<String> = emptyList(),
    val conditions: List<String> = emptyList(),
    val steps: List<IndustrialStep> = emptyList(),
    val examPoints: List<String> = emptyList(),
    val colorHex: Int = 0x0D9488,
    /** 主题级考场可能问题（与分步 examAngles 互补） */
    val examAngles: List<ExamAngle> = emptyList()
)

data class IndustrialSubQuestion(
    val question: String,
    val answer: String = "",
    val explanation: String = ""
)

data class IndustrialQuestion(
    val id: String,
    val year: Int = 0,
    val province: String = "",
    /** 真题 / 模拟 */
    val sourceType: String = "模拟",
    val title: String,
    val stem: String = "",
    val themeId: String = "",
    val themeTitle: String = "",
    /** 流程节点（逐步点亮） */
    val flow: List<String> = emptyList(),
    val subQuestions: List<IndustrialSubQuestion> = emptyList(),
    val tags: List<String> = emptyList()
)

object IndustrialData {
    var themes: List<IndustrialTheme> = emptyList()
        private set
    var questions: List<IndustrialQuestion> = emptyList()
        private set
    /** 数据来源说明（界面如实标注：lane9 数据文件 / 内置精选兜底 / 合并） */
    var sourceNote: String = "内置精选"
        private set
    var loaded by mutableStateOf(false)
        private set

    fun themeById(id: String): IndustrialTheme? = themes.firstOrNull { it.id == id }
    fun questionById(id: String): IndustrialQuestion? = questions.firstOrNull { it.id == id }

    /** 主题关联流程题：themeId 命中优先，其次标题/标签含主题关键词。 */
    fun questionsForTheme(theme: IndustrialTheme): List<IndustrialQuestion> {
        val key = theme.title.replace("工业", "").replace("法", "").take(4)
        return questions.filter {
            it.themeId == theme.id || it.themeTitle == theme.title ||
                (key.length >= 2 && (it.title.contains(key) || it.tags.any { t -> t.contains(key) }))
        }
    }

    fun load(context: Context) {
        if (loaded) return
        var fileThemes: List<IndustrialTheme> = emptyList()
        var fileQuestions: List<IndustrialQuestion> = emptyList()
        var fileName = ""
        for (name in listOf("industrial.json", "industrial-data.json", "chem-industrial.json")) {
            try {
                val text = context.assets.open(name).bufferedReader().use { it.readText() }
                val root = org.json.JSONTokener(text).nextValue()
                val parsed = parseIndustrialRoot(root)
                if (parsed.first.isNotEmpty() || parsed.second.isNotEmpty()) {
                    fileThemes = parsed.first
                    fileQuestions = parsed.second
                    fileName = name
                    break
                }
            } catch (e: Exception) {
                // 文件尚未带入/损坏：继续试下一个，最终走内置精选兜底
            }
        }
        // 主题合并：文件主题优先，内置精选补足到 ≥8 且不重名
        val mergedThemes = ArrayList(fileThemes)
        val seenTitles = fileThemes.map { it.title }.toMutableSet()
        val seenIds = fileThemes.map { it.id }.toMutableSet()
        for (t in FALLBACK_THEMES) {
            if (mergedThemes.size >= 8 && fileThemes.isNotEmpty()) break
            if (t.title !in seenTitles && t.id !in seenIds) {
                mergedThemes += t; seenTitles += t.title; seenIds += t.id
            }
        }
        if (mergedThemes.size < 8) {
            for (t in FALLBACK_THEMES) {
                if (t.id !in seenIds) { mergedThemes += t; seenIds += t.id }
                if (mergedThemes.size >= 8) break
            }
        }
        themes = mergedThemes
        questions = if (fileQuestions.isNotEmpty()) fileQuestions else FALLBACK_QUESTIONS
        sourceNote = when {
            fileName.isEmpty() -> "内置精选兜底（industrial.json 未带入）"
            fileThemes.size >= 8 && fileQuestions.isNotEmpty() -> "数据文件 $fileName"
            else -> "数据文件 $fileName + 内置精选补足"
        }
        loaded = true
    }
}

// ---------- industrial.json 容错解析（键名多别名，结构多形态） ----------

private fun JSONObject.indS(vararg keys: String): String {
    for (k in keys) {
        if (!has(k) || isNull(k)) continue
        when (val v = opt(k)) {
            is String -> if (v.isNotBlank()) return v.trim()
            is Number -> return v.toString()
            is JSONArray -> {
                // 只收字符串元素，对象元素绝不 optString 强转成 JSON 原文外露
                val parts = (0 until v.length()).mapNotNull {
                    (v.opt(it) as? String)?.trim()?.takeIf { s -> s.isNotEmpty() }
                }
                if (parts.isNotEmpty()) return parts.joinToString("；")
            }
        }
    }
    return ""
}

private fun JSONObject.indList(vararg keys: String): List<String> {
    for (k in keys) {
        if (!has(k) || isNull(k)) continue
        val arr = optJSONArray(k)
        if (arr != null) {
            val out = ArrayList<String>()
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i)
                val s = if (o != null) o.indS("name", "title", "text", "formula", "label")
                else (arr.opt(i) as? String)?.trim() ?: ""
                if (s.isNotEmpty()) out += s
            }
            if (out.isNotEmpty()) return out
        }
        val single = indS(k)
        if (single.isNotBlank()) {
            return single.split("、", "，", ",", "；", ";", "→", "->")
                .map { it.trim() }.filter { it.isNotEmpty() }
        }
    }
    return emptyList()
}

private fun JSONObject.indArr(vararg keys: String): JSONArray? {
    for (k in keys) optJSONArray(k)?.let { if (it.length() > 0) return it }
    return null
}

private fun parseColor(o: JSONObject, default: Int): Int {
    val raw = o.indS("colorHex", "color", "themeColor", "accent")
    if (raw.isBlank()) return default
    val cleaned = raw.removePrefix("#").removePrefix("0x").removePrefix("0X")
    return cleaned.toLongOrNull(16)?.toInt()?.and(0xFFFFFF) ?: default
}

private fun parseExamAngles(o: JSONObject): List<ExamAngle> {
    val arr = o.indArr("examAngles", "examQuestions", "possibleQuestions", "考场问题", "考点问题")
        ?: return emptyList()
    val out = ArrayList<ExamAngle>()
    for (i in 0 until arr.length()) {
        val item = arr.optJSONObject(i)
        if (item != null) {
            val q = item.indS("question", "q", "title", "angle", "问题")
            val a = item.indS("analysis", "answer", "point", "explanation", "解析", "答题角度")
            if (q.isNotBlank() || a.isNotBlank()) out += ExamAngle(q, a)
        } else {
            val s = (arr.opt(i) as? String)?.trim() ?: ""
            if (s.isNotEmpty()) out += ExamAngle(s, "")
        }
    }
    return out
}

private fun parseStep(o: JSONObject, index: Int, themeColor: Int): IndustrialStep {
    val title = o.indS("title", "name", "step", "node", "heading", "步骤")
        .ifBlank { "步骤 ${index + 1}" }
    // 数据 apparatus 为对象 {type,label,role}：label 作装置名、role 作装置作用，
    // 逐字段解析，绝不把对象原文/字段名渲染给用户
    val apparatusObj = o.optJSONObject("apparatus")
    return IndustrialStep(
        title = title,
        description = o.indS(
            "description", "detail", "content", "operation", "desc", "note", "说明", "操作"),
        equation = o.indS("equation", "reaction", "formula", "方程式"),
        condition = o.indS("condition", "conditions", "条件"),
        apparatus = o.indS("equipment", "device", "instrument", "装置", "仪器")
            .ifBlank { apparatusObj?.indS("label", "type", "name") ?: "" }
            .ifBlank { title },
        apparatusFunction = o.indS(
            "apparatusFunction", "function", "purpose", "装置作用", "仪器作用", "作用")
            .ifBlank { apparatusObj?.indS("role", "function") ?: "" },
        inputs = o.indList("inputs", "input", "feed", "rawMaterials", "进料", "原料"),
        outputs = o.indList("outputs", "output", "products", "product", "产物", "出料"),
        phenomenon = o.indS("phenomenon", "phenomena", "observation", "现象"),
        ionicEquation = o.indS("ionicEquation", "ionic", "离子方程式"),
        particle = o.indS("particle", "particleKind", "effect").ifBlank { "swirl" },
        colorHex = parseColor(o, themeColor),
        examAngles = parseExamAngles(o)
    )
}

private fun parseTheme(o: JSONObject, index: Int): IndustrialTheme? {
    val title = o.indS("title", "name", "theme", "heading", "主题")
    if (title.isBlank()) return null
    val color = parseColor(o, INDUSTRIAL_PALETTE[index % INDUSTRIAL_PALETTE.size])
    val stepsArr = o.indArr("steps", "flow", "process", "nodes", "流程", "步骤")
    val steps = ArrayList<IndustrialStep>()
    if (stepsArr != null) {
        for (i in 0 until stepsArr.length()) {
            val so = stepsArr.optJSONObject(i)
            if (so != null) steps += parseStep(so, i, color)
            else {
                val s = (stepsArr.opt(i) as? String)?.trim() ?: ""
                if (s.isNotEmpty()) steps += IndustrialStep(title = s, apparatus = s, colorHex = color)
            }
        }
    }
    // 无 steps 时用流程字符串拆节点兜底，保证 3D 与节点点亮可用
    if (steps.isEmpty()) {
        val flowText = o.indS("flowText", "processText", "流程图")
        if (flowText.isNotBlank()) {
            flowText.split("→", "->", "＞", ">").map { it.trim() }
                .filter { it.isNotEmpty() }
                .forEach { steps += IndustrialStep(title = it, apparatus = it, colorHex = color) }
        }
    }
    return IndustrialTheme(
        id = o.indS("id", "key").ifBlank { "ind-theme-$index" },
        title = title,
        subtitle = o.indS("subtitle", "tagline", "副标题"),
        category = o.indS("category", "type", "分类").ifBlank { "工业流程" },
        summary = o.indS("summary", "description", "intro", "overview", "简介", "概述"),
        rawMaterials = o.indList("rawMaterials", "materials", "feedstock", "原料"),
        products = o.indList("products", "product", "output", "产品", "产物"),
        conditions = o.indList("conditions", "condition", "keyConditions", "条件"),
        steps = steps,
        examPoints = o.indList("examPoints", "points", "keyPoints", "考点"),
        colorHex = color,
        examAngles = parseExamAngles(o)
    )
}

private fun parseQuestion(o: JSONObject, index: Int): IndustrialQuestion? {
    val title = o.indS("title", "name", "heading", "题名")
    val stem = o.indS("stem", "question", "content", "题干", "材料")
    if (title.isBlank() && stem.isBlank()) return null
    val yearText = o.indS("year", "年份")
    val year = Regex("(20\\d{2}|19\\d{2})").find(yearText)?.value?.toIntOrNull()
        ?: o.optInt("year", 0)
    val sourceRaw = o.indS("sourceType", "source", "kind", "type", "来源", "题型")
    val sourceType = when {
        sourceRaw.contains("真题") || sourceRaw.equals("real", true) ||
            sourceRaw.equals("gaokao", true) -> "真题"
        else -> "模拟"
    }
    val subs = ArrayList<IndustrialSubQuestion>()
    val subArr = o.indArr("subQuestions", "subquestions", "questions", "parts", "小问", "设问")
    if (subArr != null) {
        for (i in 0 until subArr.length()) {
            val so = subArr.optJSONObject(i)
            if (so != null) {
                val q = so.indS("question", "q", "stem", "title", "问题", "设问")
                if (q.isNotBlank()) {
                    subs += IndustrialSubQuestion(
                        question = q,
                        answer = so.indS("answer", "correctAnswer", "答案"),
                        explanation = so.indS("explanation", "analysis", "解析", "思路")
                    )
                }
            } else {
                val s = (subArr.opt(i) as? String)?.trim() ?: ""
                if (s.isNotEmpty()) subs += IndustrialSubQuestion(s)
            }
        }
    }
    // 无小问数组时，单问答字段收成一问，保证答案展开区不空
    if (subs.isEmpty()) {
        val ans = o.indS("answer", "referenceAnswer", "答案")
        val exp = o.indS("explanation", "analysis", "解析")
        if (ans.isNotBlank() || exp.isNotBlank()) {
            subs += IndustrialSubQuestion("参考答案与解析", ans, exp)
        }
    }
    val flow = o.indList("flow", "flowNodes", "nodes", "process", "流程", "流程节点")
    return IndustrialQuestion(
        id = o.indS("id", "key").ifBlank { "ind-q-$index" },
        year = year,
        province = o.indS("province", "region", "省份", "地区"),
        sourceType = sourceType,
        title = title.ifBlank { stem.take(24) },
        stem = stem,
        themeId = o.indS("themeId", "theme_id", "topicId"),
        themeTitle = o.indS("theme", "themeTitle", "topic", "主题"),
        flow = flow,
        subQuestions = subs,
        tags = o.indList("tags", "keywords", "考点", "标签")
    )
}

private fun parseIndustrialRoot(root: Any?): Pair<List<IndustrialTheme>, List<IndustrialQuestion>> {
    val themes = ArrayList<IndustrialTheme>()
    val questions = ArrayList<IndustrialQuestion>()
    fun addThemes(arr: JSONArray?) {
        if (arr == null) return
        for (i in 0 until arr.length()) {
            arr.optJSONObject(i)?.let { parseTheme(it, themes.size)?.let { t -> themes += t } }
        }
    }
    fun addQuestions(arr: JSONArray?) {
        if (arr == null) return
        for (i in 0 until arr.length()) {
            arr.optJSONObject(i)?.let { parseQuestion(it, questions.size)?.let { q -> questions += q } }
        }
    }
    when (root) {
        is JSONArray -> {
            // 纯数组：按字段特征分流（含 steps/flow 且无小问→主题；含 year/小问→流程题）
            for (i in 0 until root.length()) {
                val o = root.optJSONObject(i) ?: continue
                val looksQuestion = o.has("year") || o.has("subQuestions") ||
                    o.has("province") || o.has("sourceType")
                if (looksQuestion) parseQuestion(o, questions.size)?.let { questions += it }
                else parseTheme(o, themes.size)?.let { themes += it }
            }
        }
        is JSONObject -> {
            addThemes(root.indArr("themes", "topics", "industrial", "industrialThemes", "主题", "工业主题"))
            addQuestions(root.indArr(
                "questions", "flowQuestions", "examQuestions", "industrialQuestions", "流程题", "题目"))
            // 主题内嵌 questions 一并收割
            val themeArr = root.indArr("themes", "topics", "industrial", "industrialThemes")
            if (themeArr != null) {
                for (i in 0 until themeArr.length()) {
                    val to = themeArr.optJSONObject(i) ?: continue
                    val inner = to.indArr("questions", "flowQuestions", "流程题") ?: continue
                    val themeTitle = to.indS("title", "name")
                    val themeId = to.indS("id")
                    for (j in 0 until inner.length()) {
                        val qo = inner.optJSONObject(j) ?: continue
                        parseQuestion(qo, questions.size)?.let { q ->
                            questions += q.copy(
                                themeId = q.themeId.ifBlank { themeId },
                                themeTitle = q.themeTitle.ifBlank { themeTitle }
                            )
                        }
                    }
                }
            }
        }
    }
    return themes to questions
}

val INDUSTRIAL_PALETTE: List<Int> = listOf(
    0x0D9488, 0x2563EB, 0xD97706, 0x7C3AED, 0xDB2777,
    0x0891B2, 0xEA580C, 0x16A34A, 0x9333EA, 0xB45309
)

// ---------- 内置精选兜底（≥8 主题；lane9 数据带入后自动优先/补足） ----------

private fun indStep(
    title: String, apparatus: String, function: String, description: String,
    equation: String = "", condition: String = "",
    inputs: List<String> = emptyList(), outputs: List<String> = emptyList(),
    phenomenon: String = "", particle: String = "swirl", color: Int = 0x14B8A6,
    angles: List<ExamAngle> = emptyList()
): IndustrialStep = IndustrialStep(
    title = title, description = description, equation = equation, condition = condition,
    apparatus = apparatus, apparatusFunction = function, inputs = inputs, outputs = outputs,
    phenomenon = phenomenon, particle = particle, colorHex = color, examAngles = angles
)

private fun angle(q: String, a: String): ExamAngle = ExamAngle(q, a)

val FALLBACK_THEMES: List<IndustrialTheme> = listOf(
    IndustrialTheme(
        id = "ind-ammonia", title = "工业合成氨", subtitle = "哈伯法 · 可逆放热反应的条件权衡",
        category = "气体工业", colorHex = 0x0D9488,
        summary = "N₂ 与 H₂ 在铁触媒上直接合成 NH₃，是高考考查化学平衡移动、速率与转化率权衡的经典工业流程。",
        rawMaterials = listOf("N₂（空气分离）", "H₂（天然气/煤气化）"),
        products = listOf("液氨 NH₃"), conditions = listOf("铁触媒", "400~500 ℃", "10~30 MPa", "循环利用未反应气"),
        examPoints = listOf("平衡移动与条件选择", "转化率与速率权衡", "氨的液化分离", "循环工艺与原料利用率"),
        steps = listOf(
            indStep("原料气制备与净化", "净化塔", "除去 CO、CO₂、H₂S 等杂质，防止铁触媒中毒",
                "空气分离得 N₂，天然气重整或煤气化得 H₂，混合气经脱硫、脱碳净化后按体积比约 1∶3 配气。",
                inputs = listOf("空气", "天然气/煤", "水蒸气"), outputs = listOf("净化 N₂/H₂ 混合气"),
                phenomenon = "杂质气体被吸收剂吸收", particle = "gas", color = 0x38BDF8,
                angles = listOf(
                    angle("为什么原料气必须净化？", "CO、H₂S 等会使铁触媒中毒失活；答题落点：保护催化剂、延长寿命。"),
                    angle("N₂ 与 H₂ 的配比为什么约为 1∶3？", "按方程式计量比配气可提高原料利用率；实际略过量 H₂ 兼顾速率与成本。"))),
            indStep("压缩与预热", "压缩机与换热器", "加压至 10~30 MPa 并回收反应热预热原料气",
                "混合气压缩后经换热器被出塔热气预热，节能并达到触媒活性温度。",
                condition = "10~30 MPa", inputs = listOf("净化混合气"), outputs = listOf("高压预热混合气"),
                phenomenon = "气体被压缩、温度升高", particle = "gas", color = 0xF59E0B,
                angles = listOf(
                    angle("加压对合成氨有什么利弊？", "利：平衡正向移动、速率加快、氨易液化；弊：设备与能耗成本高，故选适中高压。"),
                    angle("换热器体现什么工业思想？", "热量回收、节能降耗，是流程题常考的绿色/经济评价角度。"))),
            indStep("合成塔催化反应", "合成塔（铁触媒床层）", "提供催化表面，降低活化能，使 N₂+H₂ 快速达到平衡",
                "混合气在铁触媒床层中反应，单程转化率仅约 10%~15%，出塔气含 NH₃ 约 15%。",
                equation = "N₂ + 3H₂ ⇌ 2NH₃", condition = "铁触媒，400~500 ℃，高压",
                inputs = listOf("N₂", "H₂"), outputs = listOf("NH₃", "未反应 N₂/H₂"),
                phenomenon = "反应放热，床层温度升高", particle = "flame", color = 0xF97316,
                angles = listOf(
                    angle("为什么温度选 400~500 ℃ 而不是越低越好？", "正反应放热，低温利于平衡但速率太慢、触媒活性低；该温度是速率与转化率的折中。"),
                    angle("催化剂能否提高氨的产率（平衡转化率）？", "不能，只加快达到平衡的速率，不改变平衡组成；但能提高单位时间产量。"))),
            indStep("冷却液化分离氨", "冷凝分离器", "利用 NH₃ 易液化将其与 N₂/H₂ 分离",
                "出塔气冷却，NH₃ 液化成液氨排出，未反应的 N₂、H₂ 与气态 NH₃ 分离。",
                inputs = listOf("出塔混合气"), outputs = listOf("液氨", "未反应气"),
                phenomenon = "氨气液化，液面形成", particle = "steam", color = 0x2DD4BF,
                angles = listOf(
                    angle("分离氨的原理是什么？", "NH₃ 沸点较高、易液化，而 N₂/H₂ 难液化，冷却加压即可分离。"),
                    angle("及时分离氨对平衡有何影响？", "减小生成物浓度，平衡正向移动，提高总转化率。"))),
            indStep("未反应气循环", "循环压缩机", "将未反应 N₂/H₂ 送回合成塔，提高原料总利用率",
                "分离氨后的气体补加新鲜原料气后循环入塔，少量放空以防惰性气体积累。",
                inputs = listOf("未反应 N₂/H₂", "新鲜原料气"), outputs = listOf("循环混合气"),
                phenomenon = "气体循环流动", particle = "gas", color = 0x84CC16,
                angles = listOf(
                    angle("为什么要循环？为什么还要少量放空？", "循环提高总转化率与原料利用率；放空排出 Ar、CH₄ 等惰性气，防止积累稀释原料气。"),
                    angle("单程转化率低为什么工业上仍可行？", "靠循环实现总转化率接近完全，配合热回收与高压分离，经济上可行。")))
        ),
        examAngles = listOf(
            angle("合成氨条件选择题的答题框架？", "逐项说：温度—速率与平衡折中；压强—平衡、速率与成本折中；催化剂—只改速率；循环—提高总转化率。"),
            angle("若增大压强，氨的体积分数如何变？", "正反应气体分子数减小，加压平衡正向移动，氨的体积分数增大。"))
    ),
    IndustrialTheme(
        id = "ind-sulfuric", title = "接触法制硫酸", subtitle = "沸腾炉—接触室—吸收塔三段式",
        category = "酸工业", colorHex = 0xD97706,
        summary = "以硫铁矿或硫黄为原料，经造气、催化氧化、吸收三步制硫酸，尾气回收与 98.3% 浓硫酸吸收是高频考点。",
        rawMaterials = listOf("硫铁矿 FeS₂ / 硫黄", "空气", "98.3% 浓硫酸"),
        products = listOf("浓硫酸 H₂SO₄"), conditions = listOf("V₂O₅ 催化剂", "400~500 ℃", "常压", "逆流吸收"),
        examPoints = listOf("三段方程式", "为什么用浓硫酸吸收 SO₃", "尾气处理", "矿石粉碎与沸腾燃烧"),
        steps = listOf(
            indStep("沸腾炉造气", "沸腾炉", "使硫铁矿粉末在空气流中悬浮燃烧，充分接触、快速反应",
                "硫铁矿粉碎后通入强空气流呈沸腾状燃烧，生成 SO₂，炉气经除尘净化。",
                equation = "4FeS₂ + 11O₂ = 2Fe₂O₃ + 8SO₂", condition = "高温、过量空气",
                inputs = listOf("FeS₂ 粉末", "空气"), outputs = listOf("SO₂ 炉气", "Fe₂O₃ 炉渣"),
                phenomenon = "矿石悬浮燃烧、放出大量热", particle = "sparks", color = 0xF97316,
                angles = listOf(
                    angle("矿石为什么要粉碎、为什么用沸腾炉？", "增大接触面积、加快反应速率，使燃烧充分，提高 SO₂ 产率。"),
                    angle("炉气为什么要净化？", "除去矿尘与杂质，防止 V₂O₅ 催化剂中毒、堵塞管道。"))),
            indStep("接触室催化氧化", "接触室（V₂O₅ 床层）", "催化 SO₂ 氧化为 SO₃，多段换热控温",
                "净化后的 SO₂ 与 O₂ 在 V₂O₅ 催化下反应，放热明显，需分段冷却控温在 400~500 ℃。",
                equation = "2SO₂ + O₂ ⇌ 2SO₃", condition = "V₂O₅，400~500 ℃，常压",
                inputs = listOf("SO₂", "O₂"), outputs = listOf("SO₃"),
                phenomenon = "反应放热，床层升温", particle = "flame", color = 0xF59E0B,
                angles = listOf(
                    angle("为什么采用常压？", "常压下 SO₂ 转化率已很高，加压收益小而成本高。"),
                    angle("温度为什么控制在 400~500 ℃？", "正反应放热，低温利于平衡但速率慢、催化剂活性低，取折中温度。"))),
            indStep("吸收塔吸收 SO₃", "吸收塔", "用 98.3% 浓硫酸逆流吸收 SO₃，避免酸雾",
                "SO₃ 从塔底进入，98.3% 浓硫酸从塔顶喷淋逆流吸收，生成发烟硫酸后稀释成浓硫酸。",
                equation = "SO₃ + H₂O = H₂SO₄", condition = "98.3% 浓硫酸逆流吸收",
                inputs = listOf("SO₃", "98.3% 浓硫酸"), outputs = listOf("发烟硫酸→浓硫酸"),
                phenomenon = "SO₃ 被浓硫酸吸收", particle = "steam", color = 0xEAB308,
                angles = listOf(
                    angle("为什么不用水或稀硫酸吸收 SO₃？", "会形成酸雾，吸收慢且难沉降、腐蚀设备；98.3% 浓硫酸吸收效果最好。"),
                    angle("气液为什么逆流？", "增大接触面积与浓度差，提高吸收效率。"))),
            indStep("尾气回收处理", "尾气吸收装置", "用氨水/石灰乳吸收残余 SO₂，防止污染并回收硫资源",
                "尾气含少量 SO₂，用氨水吸收生成亚硫酸铵，可进一步氧化制硫酸铵化肥。",
                equation = "SO₂ + 2NH₃ + H₂O = (NH₄)₂SO₃",
                inputs = listOf("含 SO₂ 尾气", "氨水"), outputs = listOf("(NH₄)₂SO₃→硫酸铵"),
                phenomenon = "SO₂ 被吸收，尾气达标排放", particle = "bubbles", color = 0x38BDF8,
                angles = listOf(
                    angle("尾气处理体现什么原则？", "防污染与资源回收利用，绿色化学与综合利用角度。"),
                    angle("炉渣 Fe₂O₃ 有何用途？", "可作炼铁原料，实现废物资源化。")))
        ),
        examAngles = listOf(
            angle("接触法三段方程式默写要点？", "造气、催化氧化（可逆号+条件）、吸收；注意配平与条件标注位置。"),
            angle("提高 SO₂ 转化率的措施有哪些？", "适当过量空气、及时移出 SO₃、分段控温、逆流吸收；加压收益小一般不用。"))
    ),
    IndustrialTheme(
        id = "ind-hou-soda", title = "侯氏制碱法", subtitle = "联合制碱 · 母液循环与副产氯化铵",
        category = "盐工业", colorHex = 0x2563EB,
        summary = "侯德榜联合制碱法：饱和食盐水先通氨再通 CO₂ 析出 NaHCO₃，母液加盐析出 NH₄Cl，原料利用率高。",
        rawMaterials = listOf("饱和食盐水", "NH₃（合成氨厂）", "CO₂（合成氨厂）"),
        products = listOf("纯碱 Na₂CO₃", "氯化铵 NH₄Cl"), conditions = listOf("先通 NH₃ 后通 CO₂", "低温析晶", "母液循环"),
        examPoints = listOf("通气顺序", "NaHCO₃ 析出原理", "母液处理与加盐析铵", "与氨碱法的比较"),
        steps = listOf(
            indStep("饱和食盐水氨化", "氨化塔", "通入 NH₃ 使溶液呈碱性，为吸收 CO₂ 做准备",
                "饱和食盐水先通入足量氨气，生成氨盐水，碱性增强后更易吸收 CO₂。",
                inputs = listOf("饱和 NaCl 溶液", "NH₃"), outputs = listOf("氨盐水"),
                phenomenon = "氨气溶解，溶液呈碱性", particle = "bubbles", color = 0x38BDF8,
                angles = listOf(
                    angle("为什么先通 NH₃ 再通 CO₂？", "NH₃ 溶解度大、使溶液呈碱性，能大量吸收 CO₂；顺序反了 CO₂ 溶解少、产率低。"),
                    angle("氨在流程中起什么作用？", "媒介作用：促进 CO₂ 吸收与 NaHCO₃ 生成，母液中以 NH₄Cl 形式回收。"))),
            indStep("碳酸化析出 NaHCO₃", "碳酸化塔", "通入 CO₂ 生成溶解度较小的 NaHCO₃ 并析晶",
                "氨盐水通入 CO₂，生成的 NaHCO₃ 溶解度相对较小而结晶析出，过滤分离。",
                equation = "NaCl + NH₃ + CO₂ + H₂O = NaHCO₃↓ + NH₄Cl",
                inputs = listOf("氨盐水", "CO₂"), outputs = listOf("NaHCO₃ 晶体", "母液（NH₄Cl/NaCl）"),
                phenomenon = "白色晶体析出", particle = "crystals", color = 0x2DD4BF,
                angles = listOf(
                    angle("为什么析出的是 NaHCO₃ 而不是 Na₂CO₃？", "相同条件下 NaHCO₃ 溶解度较小，先达到饱和析出。"),
                    angle("该反应为什么能发生？", "生成难溶/微溶的 NaHCO₃ 沉淀，推动反应进行。"))),
            indStep("煅烧制纯碱", "煅烧炉", "加热分解 NaHCO₃ 得纯碱，CO₂ 回收循环",
                "过滤洗涤后的 NaHCO₃ 加热分解，得到 Na₂CO₃，释放的 CO₂ 返回碳酸化塔。",
                equation = "2NaHCO₃ = Na₂CO₃ + CO₂↑ + H₂O", condition = "加热",
                inputs = listOf("NaHCO₃"), outputs = listOf("Na₂CO₃", "CO₂（循环）", "H₂O"),
                phenomenon = "固体分解、放出气体", particle = "steam", color = 0xF59E0B,
                angles = listOf(
                    angle("煅烧产生的 CO₂ 如何处理？", "回收循环通入碳酸化塔，提高原料利用率。"),
                    angle("检验纯碱中是否混有 NaHCO₃ 的方法？", "加热看是否产生使石灰水变浑浊的气体，或滴加 CaCl₂ 溶液（Na₂CO₃ 产生沉淀）。"))),
            indStep("母液加盐析出 NH₄Cl", "冷析结晶槽", "向母液加食盐粉末并降温，利用同离子效应析出 NH₄Cl",
                "母液主要含 NH₄Cl 与未反应 NaCl，加入 NaCl 粉末、降温，NH₄Cl 溶解度受温度影响大而析出，滤液循环制碱。",
                condition = "加 NaCl 粉末、降温", inputs = listOf("母液", "NaCl 粉末"),
                outputs = listOf("NH₄Cl 晶体", "循环母液"),
                phenomenon = "NH₄Cl 晶体析出", particle = "crystals", color = 0x84CC16,
                angles = listOf(
                    angle("加食盐粉末的作用是什么？", "增大 Cl⁻ 浓度（同离子效应），使 NH₄Cl 溶解度减小而析出。"),
                    angle("侯氏制碱法比氨碱法优越在哪？", "食盐利用率由约 70% 提高到 96% 以上，副产 NH₄Cl 化肥，不产生 CaCl₂ 废渣。")))
        ),
        examAngles = listOf(
            angle("流程中循环利用的物质有哪些？", "CO₂、母液（NaCl）循环；答题时逐项指出循环点。"),
            angle("母液的主要成分是什么？", "NH₄Cl 与未反应的 NaCl，另含少量 NaHCO₃。"))
    ),
    IndustrialTheme(
        id = "ind-chlor-alkali", title = "氯碱工业", subtitle = "电解饱和食盐水 · 离子交换膜法",
        category = "电化学工业", colorHex = 0x7C3AED,
        summary = "电解饱和食盐水制烧碱、氯气和氢气，阳离子交换膜只允许 Na⁺ 通过，防止产物混合与副反应。",
        rawMaterials = listOf("精制饱和食盐水"), products = listOf("NaOH", "Cl₂", "H₂"),
        conditions = listOf("直流电", "阳离子交换膜", "盐水精制除杂"),
        examPoints = listOf("电极反应式", "离子交换膜作用", "盐水精制除 Ca²⁺/Mg²⁺/SO₄²⁻", "产物分离与安全"),
        steps = listOf(
            indStep("盐水精制", "精制槽", "除去 Ca²⁺、Mg²⁺、SO₄²⁻，防止沉淀堵塞交换膜",
                "粗盐水依次加 BaCl₂、Na₂CO₃、NaOH 除杂，过滤后调 pH 得精制饱和食盐水。",
                inputs = listOf("粗盐水", "BaCl₂/Na₂CO₃/NaOH"), outputs = listOf("精制饱和食盐水"),
                phenomenon = "生成沉淀后过滤澄清", particle = "precipitate", color = 0xA78BFA,
                angles = listOf(
                    angle("除杂试剂的加入顺序有什么要求？", "Na₂CO₃ 必须在 BaCl₂ 之后，以除去过量 Ba²⁺；过滤后加盐酸调 pH 除过量 CO₃²⁻/OH⁻。"),
                    angle("为什么必须精制盐水？", "Ca²⁺、Mg²⁺ 与 OH⁻ 生成沉淀堵塞离子交换膜、降低电解效率。"))),
            indStep("电解槽电解", "离子交换膜电解槽", "阳极氧化 Cl⁻、阴极还原 H₂O，交换膜只允许 Na⁺ 通过",
                "精制盐水进阳极室，水进阴极室；阳极产生 Cl₂，阴极产生 H₂ 与 NaOH。",
                equation = "2NaCl + 2H₂O = 2NaOH + H₂↑ + Cl₂↑", condition = "电解",
                inputs = listOf("饱和食盐水", "水"), outputs = listOf("Cl₂", "H₂", "NaOH 溶液"),
                phenomenon = "两极均产生气泡", particle = "bubbles", color = 0x84CC16,
                angles = listOf(
                    angle("写出两极电极反应式。", "阳极：2Cl⁻−2e⁻=Cl₂↑；阴极：2H₂O+2e⁻=H₂↑+2OH⁻。"),
                    angle("阳离子交换膜的作用是什么？", "只允许 Na⁺ 通过，阻止 Cl⁻、OH⁻ 迁移，防止 Cl₂ 与 NaOH 反应、H₂ 与 Cl₂ 混合爆炸。"))),
            indStep("产物分离与精制", "分离与蒸发装置", "分离淡盐水、浓缩烧碱，氯气干燥液化",
                "阳极淡盐水脱氯后回用，阴极碱液蒸发浓缩得固碱，Cl₂ 干燥后液化储运，H₂ 用作燃料或合成 HCl。",
                inputs = listOf("淡盐水", "碱液", "Cl₂/H₂"), outputs = listOf("固碱", "液氯", "氢气"),
                phenomenon = "蒸发浓缩、气体干燥", particle = "steam", color = 0x38BDF8,
                angles = listOf(
                    angle("淡盐水为什么要脱氯后循环？", "回收未反应 NaCl 并防止溶解的 Cl₂ 腐蚀设备、污染环境。"),
                    angle("氯碱厂为什么要防 H₂ 与 Cl₂ 混合？", "混合气体光照或点燃易爆炸，须严格分离。")))
        ),
        examAngles = listOf(
            angle("电解后溶液 pH 如何变化？", "阴极区生成 OH⁻ 呈碱性；可用酚酞检验阴极区变红。"),
            angle("离子放电顺序在本流程中的体现？", "阳极 Cl⁻ 先于 OH⁻ 放电，阴极 H⁺（水）先于 Na⁺ 放电。"))
    ),
    IndustrialTheme(
        id = "ind-seawater-mg", title = "海水提镁", subtitle = "沉淀—酸溶—电解熔融 MgCl₂",
        category = "金属冶炼", colorHex = 0x0891B2,
        summary = "海水中 Mg²⁺ 浓度低，先加石灰乳富集为 Mg(OH)₂，再酸溶、结晶、脱水，最后电解熔融 MgCl₂ 得镁。",
        rawMaterials = listOf("海水", "贝壳/石灰石（制石灰乳）", "盐酸"),
        products = listOf("金属镁 Mg"), conditions = listOf("石灰乳沉淀", "HCl 气氛中脱水", "电解熔融 MgCl₂"),
        examPoints = listOf("富集思想", "为什么电解 MgCl₂ 而非 MgO", "脱水防水解", "氯气循环利用"),
        steps = listOf(
            indStep("石灰乳沉淀富集", "沉淀池", "把稀海水中的 Mg²⁺ 富集为 Mg(OH)₂ 沉淀",
                "贝壳煅烧、消化制石灰乳，加入海水使 Mg²⁺ 转化为 Mg(OH)₂ 沉淀，过滤洗涤。",
                equation = "MgCl₂ + Ca(OH)₂ = Mg(OH)₂↓ + CaCl₂",
                inputs = listOf("海水", "石灰乳"), outputs = listOf("Mg(OH)₂ 沉淀"),
                phenomenon = "生成白色沉淀", particle = "precipitate", color = 0xE2E8F0,
                angles = listOf(
                    angle("为什么先沉淀富集而不是直接电解海水？", "海水中 Mg²⁺ 浓度低，直接电解耗能大、产物不纯；富集后再处理。"),
                    angle("石灰乳为什么用贝壳制取？", "海边贝壳资源丰富、成本低，就地取材降低成本。"))),
            indStep("盐酸溶解与结晶", "溶解结晶槽", "将 Mg(OH)₂ 转化为 MgCl₂ 并结晶为水合盐",
                "Mg(OH)₂ 加盐酸溶解，蒸发浓缩、冷却结晶得 MgCl₂·6H₂O。",
                equation = "Mg(OH)₂ + 2HCl = MgCl₂ + 2H₂O",
                inputs = listOf("Mg(OH)₂", "盐酸"), outputs = listOf("MgCl₂·6H₂O"),
                phenomenon = "沉淀溶解、晶体析出", particle = "crystals", color = 0x38BDF8,
                angles = listOf(
                    angle("为什么要把 Mg(OH)₂ 转成 MgCl₂？", "最终需电解熔融 MgCl₂ 制镁，Mg(OH)₂ 受热分解为 MgO，熔点太高难电解。"),
                    angle("结晶母液如何处理？", "循环利用，提高镁的回收率。"))),
            indStep("HCl 气氛中脱水", "脱水炉", "在 HCl 气流中加热脱水，抑制 MgCl₂ 水解",
                "MgCl₂·6H₂O 在 HCl 气氛中加热脱水得无水 MgCl₂，防止生成 MgO。",
                equation = "MgCl₂·6H₂O = MgCl₂ + 6H₂O", condition = "HCl 气氛中加热",
                inputs = listOf("MgCl₂·6H₂O", "HCl 气体"), outputs = listOf("无水 MgCl₂"),
                phenomenon = "水蒸气逸出", particle = "steam", color = 0xF59E0B,
                angles = listOf(
                    angle("为什么要在 HCl 气氛中脱水？", "抑制 MgCl₂ 水解（MgCl₂+2H₂O⇌Mg(OH)₂+2HCl），防止生成 MgO 杂质。"),
                    angle("直接加热水合氯化镁得到什么？", "水解最终得 MgO，不能得到无水 MgCl₂。"))),
            indStep("电解熔融 MgCl₂", "熔盐电解槽", "电解熔融 MgCl₂，阴极析出镁、阳极产生氯气",
                "无水 MgCl₂ 熔融电解，镁在阴极析出并浮于熔盐表面收集，Cl₂ 回收制盐酸循环。",
                equation = "MgCl₂ = Mg + Cl₂↑", condition = "电解（熔融）",
                inputs = listOf("熔融 MgCl₂"), outputs = listOf("Mg", "Cl₂（循环）"),
                phenomenon = "阴极析出银白色金属", particle = "sparks", color = 0xF97316,
                angles = listOf(
                    angle("为什么电解熔融 MgCl₂ 而不电解 MgO 或 MgCl₂ 溶液？", "MgO 熔点极高耗能大；溶液中 H⁺ 先放电得 H₂ 而非 Mg。"),
                    angle("阳极 Cl₂ 的去向体现什么思想？", "回收制 HCl 循环利用，氯元素闭环、绿色经济。")))
        ),
        examAngles = listOf(
            angle("海水提镁流程的物质循环有哪些？", "Cl₂→HCl 循环；答题指出循环物质与意义。"),
            angle("镁的冶炼为什么不用热还原法？", "镁活泼性强，常用还原剂难以还原其化合物，须电解熔融盐。"))
    ),
    IndustrialTheme(
        id = "ind-aluminium", title = "铝的冶炼", subtitle = "拜耳法提纯氧化铝 + 电解熔融氧化铝",
        category = "金属冶炼", colorHex = 0xEA580C,
        summary = "铝土矿先经拜耳法提纯 Al₂O₃，再以冰晶石为熔剂电解熔融 Al₂O₃ 制铝，阳极碳棒被氧化消耗。",
        rawMaterials = listOf("铝土矿（Al₂O₃·xH₂O，含 Fe₂O₃/SiO₂）", "NaOH 溶液", "冰晶石 Na₃AlF₆"),
        products = listOf("金属铝 Al"), conditions = listOf("高压碱溶", "通 CO₂ 析晶", "冰晶石降低熔点", "电解"),
        examPoints = listOf("两性氧化物/氢氧化物", "冰晶石作用", "阳极反应与碳棒消耗", "为什么不电解 AlCl₃"),
        steps = listOf(
            indStep("碱溶铝土矿", "高压溶出釜", "用 NaOH 溶解 Al₂O₃，Fe₂O₃ 等杂质留渣分离",
                "铝土矿粉与 NaOH 溶液高压加热，Al₂O₃ 转化为 NaAlO₂ 溶液，过滤除去 Fe₂O₃ 残渣。",
                equation = "Al₂O₃ + 2NaOH = 2NaAlO₂ + H₂O", condition = "高压加热",
                inputs = listOf("铝土矿", "NaOH 溶液"), outputs = listOf("NaAlO₂ 溶液", "赤泥残渣"),
                phenomenon = "氧化铝溶解、残渣沉降", particle = "swirl", color = 0xF97316,
                angles = listOf(
                    angle("碱溶利用了 Al₂O₃ 的什么性质？", "两性氧化物：能与强碱反应生成偏铝酸盐，Fe₂O₃ 不溶于 NaOH 而被分离。"),
                    angle("SiO₂ 在碱溶中如何处理？", "SiO₂ 也溶于 NaOH 生成硅酸盐，后续需脱硅除杂，防止污染氧化铝。"))),
            indStep("通 CO₂ 析出 Al(OH)₃", "碳酸化分解槽", "通入过量 CO₂ 使 NaAlO₂ 转化为 Al(OH)₃ 沉淀",
                "向 NaAlO₂ 溶液通入过量 CO₂，析出 Al(OH)₃，过滤洗涤，母液（NaHCO₃/Na₂CO₃）回收制碱循环。",
                equation = "NaAlO₂ + CO₂ + 2H₂O = Al(OH)₃↓ + NaHCO₃",
                inputs = listOf("NaAlO₂ 溶液", "CO₂"), outputs = listOf("Al(OH)₃ 沉淀"),
                phenomenon = "白色沉淀析出", particle = "precipitate", color = 0xE2E8F0,
                angles = listOf(
                    angle("为什么用 CO₂ 而不用盐酸析出 Al(OH)₃？", "CO₂ 是弱酸，生成的 Al(OH)₃ 不会再溶解；强酸过量会使沉淀溶解、难以控制用量。"),
                    angle("该步体现 Al(OH)₃ 的什么性质？", "两性氢氧化物：溶于强碱、强酸，但不溶于弱酸碳酸。"))),
            indStep("煅烧得氧化铝", "回转煅烧窑", "高温分解 Al(OH)₃ 得到纯净 Al₂O₃",
                "Al(OH)₃ 洗涤后高温煅烧，分解为 Al₂O₃ 并放出水蒸气。",
                equation = "2Al(OH)₃ = Al₂O₃ + 3H₂O", condition = "高温煅烧",
                inputs = listOf("Al(OH)₃"), outputs = listOf("Al₂O₃", "H₂O"),
                phenomenon = "固体分解、水蒸气逸出", particle = "steam", color = 0xF59E0B,
                angles = listOf(
                    angle("为什么必须先提纯 Al₂O₃ 再电解？", "杂质会降低铝的纯度、增加能耗，Fe₂O₃ 等还会被还原污染产品。"),
                    angle("煅烧温度过高有什么不利？", "生成难溶的 α-Al₂O₃ 溶解慢、能耗高，须控制温度。"))),
            indStep("电解熔融氧化铝", "电解槽（碳阳极）", "冰晶石降低 Al₂O₃ 熔点，电解得铝，阳极碳被氧化",
                "Al₂O₃ 溶于熔融冰晶石中电解，阴极析出液态铝沉于槽底，阳极产生 CO₂，碳棒逐渐消耗需更换。",
                equation = "2Al₂O₃ = 4Al + 3O₂↑", condition = "电解，冰晶石熔剂，约 950 ℃",
                inputs = listOf("Al₂O₃", "冰晶石", "碳阳极"), outputs = listOf("Al", "CO₂"),
                phenomenon = "阴极析出液态铝、阳极冒气泡", particle = "sparks", color = 0xFB923C,
                angles = listOf(
                    angle("冰晶石的作用是什么？", "作熔剂降低 Al₂O₃ 熔点（由 2050 ℃ 降至约 950 ℃），节省电能。"),
                    angle("阳极反应式及碳棒为什么要定期更换？", "2O²⁻−4e⁻=O₂↑，O₂ 与碳阳极反应生成 CO₂，碳棒被消耗。"),
                    angle("为什么不电解熔融 AlCl₃ 制铝？", "AlCl₃ 是共价化合物，熔融状态不导电，无法电解。")))
        ),
        examAngles = listOf(
            angle("电解铝的能耗问题如何评价？", "电解法耗电大，工业上选址靠近水电站、回收废铝再生以节能。"),
            angle("阴极反应式怎么写？", "Al³⁺+3e⁻=Al。"))
    ),
    IndustrialTheme(
        id = "ind-iron", title = "高炉炼铁", subtitle = "焦炭造气 · CO 还原铁矿石",
        category = "金属冶炼", colorHex = 0xB45309,
        summary = "高炉中焦炭燃烧产生 CO，CO 还原铁矿石得生铁，石灰石造渣除脉石，炉气回收利用。",
        rawMaterials = listOf("铁矿石（Fe₂O₃）", "焦炭", "石灰石", "热空气"),
        products = listOf("生铁", "炉渣", "高炉煤气"), conditions = listOf("高温", "逆流换热", "石灰石造渣"),
        examPoints = listOf("CO 的生成与还原", "石灰石作用", "生铁与钢的区别", "炉气回收"),
        steps = listOf(
            indStep("焦炭燃烧造气", "高炉风口区", "焦炭与热空气反应生成 CO₂ 并放热，CO₂ 再被碳还原为 CO",
                "热空气从风口鼓入，焦炭燃烧放热维持炉温，生成的 CO₂ 上升与焦炭反应生成还原剂 CO。",
                equation = "C + O₂ = CO₂；CO₂ + C = 2CO", condition = "高温",
                inputs = listOf("焦炭", "热空气"), outputs = listOf("CO", "热量"),
                phenomenon = "焦炭剧烈燃烧、炉温升高", particle = "flame", color = 0xF97316,
                angles = listOf(
                    angle("焦炭在炼铁中的作用有哪些？", "提供热量、生成还原剂 CO、支撑料柱保持透气性。"),
                    angle("为什么实际还原剂是 CO 而不是焦炭？", "气固接触充分，CO 还原速率快且可随炉气上升逐级还原矿石。"))),
            indStep("CO 还原铁矿石", "高炉炉身", "CO 与铁矿石逆流接触，逐级还原为铁",
                "炉料下降、煤气上升逆流换热，Fe₂O₃ 被 CO 还原为铁并熔化滴落。",
                equation = "Fe₂O₃ + 3CO = 2Fe + 3CO₂", condition = "高温",
                inputs = listOf("Fe₂O₃", "CO"), outputs = listOf("熔融生铁", "CO₂"),
                phenomenon = "矿石被还原、铁水滴落", particle = "sparks", color = 0xEF4444,
                angles = listOf(
                    angle("逆流接触有什么好处？", "换热充分、还原剂利用率高，炉气热量被炉料回收。"),
                    angle("生铁含碳量与钢有什么区别？", "生铁含碳 2%~4.3%，硬而脆；钢含碳 0.03%~2%，需炼钢降碳。"))),
            indStep("石灰石造渣除脉石", "高炉炉腹", "石灰石分解的 CaO 与 SiO₂ 结合成炉渣排出",
                "石灰石高温分解得 CaO，与矿石中的 SiO₂ 反应生成 CaSiO₃ 炉渣，浮于铁水上排出。",
                equation = "CaCO₃ = CaO + CO₂↑；CaO + SiO₂ = CaSiO₃", condition = "高温",
                inputs = listOf("石灰石", "SiO₂ 脉石"), outputs = listOf("炉渣 CaSiO₃"),
                phenomenon = "炉渣熔融浮于铁水表面", particle = "swirl", color = 0xA8A29E,
                angles = listOf(
                    angle("石灰石的作用是什么？", "造渣：除去 SiO₂ 脉石，降低炉渣熔点便于排出。"),
                    angle("炉渣有什么用途？", "可作水泥、建筑材料，废物资源化。"))),
            indStep("出铁与炉气回收", "出铁口与煤气回收系统", "放出生铁，回收含 CO 的高炉煤气作燃料",
                "铁水从出铁口放出铸锭或送炼钢，炉顶煤气除尘后回收作热风炉燃料。",
                inputs = listOf("熔融生铁", "高炉煤气"), outputs = listOf("生铁锭", "回收煤气"),
                phenomenon = "铁水流出、煤气回收", particle = "steam", color = 0xFBBF24,
                angles = listOf(
                    angle("高炉煤气为什么要回收？", "含 CO 可作燃料，节能并减少污染排放。"),
                    angle("炼铁与炼钢的主要区别？", "炼铁是还原得生铁；炼钢是氧化降碳、除杂质。")))
        ),
        examAngles = listOf(
            angle("高炉炼铁的三个主要反应如何串联？", "造气（C→CO₂→CO）—还原（CO 还原 Fe₂O₃）—造渣（CaO+SiO₂）。"),
            angle("为什么铁矿石要预先烧结/球团？", "提高品位与透气性，改善还原条件。"))
    ),
    IndustrialTheme(
        id = "ind-nitric", title = "硝酸工业", subtitle = "氨的催化氧化法",
        category = "酸工业", colorHex = 0xDB2777,
        summary = "氨在铂铑网催化下氧化为 NO，再氧化为 NO₂ 并用水吸收制硝酸，尾气需碱液处理防污染。",
        rawMaterials = listOf("氨气 NH₃", "空气", "水"),
        products = listOf("硝酸 HNO₃"), conditions = listOf("Pt-Rh 催化剂", "约 800 ℃", "加压吸收"),
        examPoints = listOf("三步方程式", "NO 循环氧化吸收", "尾气处理", "浓硝酸的保存"),
        steps = listOf(
            indStep("氨的催化氧化", "氧化炉（铂铑网）", "催化 NH₃ 与 O₂ 反应生成 NO，反应放热维持炉温",
                "氨与空气混合气通过红热的铂铑合金网，迅速氧化为 NO，接触时间短以防副反应。",
                equation = "4NH₃ + 5O₂ = 4NO + 6H₂O", condition = "Pt-Rh 催化剂，加热",
                inputs = listOf("NH₃", "空气"), outputs = listOf("NO", "H₂O"),
                phenomenon = "铂网红热、反应放热", particle = "flame", color = 0xF472B6,
                angles = listOf(
                    angle("为什么接触时间要短？", "防止 NO 进一步被氧化或分解、减少副反应，提高 NO 产率。"),
                    angle("氨氧化是放热反应，工业上如何利用？", "回收热量预热原料气、产生蒸汽，节能。"))),
            indStep("NO 氧化为 NO₂", "氧化塔", "冷却后 NO 与 O₂ 反应生成红棕色 NO₂",
                "NO 气体冷却后与空气中 O₂ 反应，生成 NO₂，温度越低氧化越完全。",
                equation = "2NO + O₂ = 2NO₂",
                inputs = listOf("NO", "O₂"), outputs = listOf("NO₂"),
                phenomenon = "气体变为红棕色", particle = "gas", color = 0xB45309,
                angles = listOf(
                    angle("NO 与 NO₂ 如何鉴别？", "NO 无色、遇空气变红棕色；NO₂ 红棕色、易溶于水。"),
                    angle("为什么要冷却后再氧化？", "NO 氧化为放热反应，低温利于平衡正向移动、提高转化率。"))),
            indStep("吸收塔制硝酸", "吸收塔", "NO₂ 与水反应生成硝酸并放出 NO，NO 循环氧化",
                "NO₂ 在吸收塔中与水逆流接触生成 HNO₃，放出的 NO 返回氧化再吸收，加压可提高吸收率。",
                equation = "3NO₂ + H₂O = 2HNO₃ + NO", condition = "加压、逆流吸收",
                inputs = listOf("NO₂", "水"), outputs = listOf("HNO₃", "NO（循环）"),
                phenomenon = "红棕色气体被水吸收", particle = "bubbles", color = 0x38BDF8,
                angles = listOf(
                    angle("吸收时为什么要不断通入空气？", "把生成的 NO 再氧化为 NO₂ 继续吸收，提高氮的利用率。"),
                    angle("为什么加压吸收？", "增大气体溶解度、促进 NO₂ 吸收与转化，提高硝酸浓度。"))),
            indStep("尾气碱液处理", "尾气吸收塔", "用 NaOH 溶液吸收残余 NO/NO₂，防止大气污染",
                "尾气含少量氮氧化物，用碱液吸收生成硝酸盐与亚硝酸盐后达标排放。",
                equation = "2NO₂ + 2NaOH = NaNO₃ + NaNO₂ + H₂O",
                inputs = listOf("含 NOx 尾气", "NaOH 溶液"), outputs = listOf("NaNO₃/NaNO₂ 溶液"),
                phenomenon = "红棕色气体被吸收", particle = "bubbles", color = 0x84CC16,
                angles = listOf(
                    angle("氮氧化物尾气有什么危害？", "形成酸雨与光化学烟雾，须处理后排放。"),
                    angle("NO 单独能否被 NaOH 吸收？", "NO 不与碱反应，需先与 NO₂ 混合（NO+NO₂+2NaOH=2NaNO₂+H₂O）或氧化后吸收。")))
        ),
        examAngles = listOf(
            angle("硝酸工业总反应如何书写？", "NH₃+2O₂=HNO₃+H₂O（由三步叠加并循环 NO 得到）。"),
            angle("浓硝酸为什么要避光保存？", "见光受热分解生成 NO₂ 使溶液变黄，保存在棕色瓶、阴凉处。"))
    ),
    IndustrialTheme(
        id = "ind-silicon", title = "硅的制备与提纯", subtitle = "粗硅—氯化—氢还原制高纯硅",
        category = "材料工业", colorHex = 0x9333EA,
        summary = "石英砂与焦炭高温制粗硅，再经氯化、精馏、氢还原提纯为半导体级高纯硅。",
        rawMaterials = listOf("石英砂 SiO₂", "焦炭", "氯气/氯化氢", "氢气"),
        products = listOf("高纯硅 Si"), conditions = listOf("电弧炉高温", "精馏提纯", "氢还原"),
        examPoints = listOf("碳还原 SiO₂ 的产物判断", "提纯的化学原理", "SiCl₄ 水解", "半导体材料"),
        steps = listOf(
            indStep("电弧炉制粗硅", "电弧炉", "高温下焦炭还原 SiO₂ 得到粗硅",
                "石英砂与焦炭在电弧炉中加热至 1800 ℃ 左右，生成粗硅与 CO 气体。",
                equation = "SiO₂ + 2C = Si + 2CO↑", condition = "高温（电弧炉）",
                inputs = listOf("SiO₂", "焦炭"), outputs = listOf("粗硅", "CO"),
                phenomenon = "高温熔融、放出气体", particle = "sparks", color = 0xF97316,
                angles = listOf(
                    angle("为什么产物是 CO 而不是 CO₂？", "高温下 CO₂ 与过量碳反应生成 CO，实际生成 CO。"),
                    angle("粗硅为什么不能直接作半导体？", "纯度不足，杂质严重影响半导体性能，须提纯至 99.9999% 以上。"))),
            indStep("氯化生成 SiCl₄", "氯化炉", "粗硅与 Cl₂ 反应生成易挥发的 SiCl₄，便于精馏分离",
                "粗硅与氯气加热反应生成 SiCl₄（或与 HCl 生成 SiHCl₃），杂质氯化物沸点不同可分离。",
                equation = "Si + 2Cl₂ = SiCl₄", condition = "加热",
                inputs = listOf("粗硅", "Cl₂"), outputs = listOf("SiCl₄ 粗品"),
                phenomenon = "生成无色液体氯化物", particle = "steam", color = 0xA78BFA,
                angles = listOf(
                    angle("提纯为什么先把硅转化为氯化物？", "SiCl₄ 易挥发、可精馏分离杂质，提纯后再还原回硅。"),
                    angle("SiCl₄ 遇水有什么现象？", "剧烈水解生成硅酸与 HCl，冒白雾，须隔绝水分。"))),
            indStep("精馏提纯 SiCl₄", "精馏塔", "利用沸点差异分离 SiCl₄ 与杂质氯化物",
                "SiCl₄ 粗品多次精馏，得到高纯 SiCl₄，杂质从塔顶/塔底排出。",
                inputs = listOf("SiCl₄ 粗品"), outputs = listOf("高纯 SiCl₄"),
                phenomenon = "气液逆流传质分离", particle = "bubbles", color = 0x38BDF8,
                angles = listOf(
                    angle("精馏分离的原理是什么？", "利用各组分沸点不同，多次气化—冷凝实现分离。"),
                    angle("为什么提纯过程要严格隔绝空气与水？", "防止 SiCl₄ 水解、氧化引入杂质。"))),
            indStep("氢还原得高纯硅", "还原炉", "H₂ 还原高纯 SiCl₄，硅沉积在发热硅棒上",
                "高纯 SiCl₄ 蒸气与 H₂ 在高温下反应，生成的高纯硅沉积长大，HCl 回收循环。",
                equation = "SiCl₄ + 2H₂ = Si + 4HCl", condition = "高温",
                inputs = listOf("高纯 SiCl₄", "H₂"), outputs = listOf("高纯硅", "HCl（循环）"),
                phenomenon = "硅在硅棒表面沉积长大", particle = "crystals", color = 0x2DD4BF,
                angles = listOf(
                    angle("HCl 回收体现什么思想？", "循环利用、减少排放，氯元素闭环。"),
                    angle("高纯硅的主要用途是什么？", "半导体芯片、太阳能电池材料。")))
        ),
        examAngles = listOf(
            angle("硅的提纯属于物理变化还是化学变化？", "氯化、还原是化学变化，精馏是物理变化，整体是化学提纯法。"),
            angle("SiO₂ 与 C 反应中 C 的作用？", "还原剂，被氧化为 CO。"))
    ),
    IndustrialTheme(
        id = "ind-iodine", title = "海带提碘", subtitle = "氧化—萃取—反萃取富集碘",
        category = "资源提取", colorHex = 0x16A34A,
        summary = "海带灰浸出液中的 I⁻ 用 Cl₂ 或 H₂O₂ 氧化为 I₂，再经萃取、反萃取富集回收碘单质。",
        rawMaterials = listOf("海带灰浸出液（含 I⁻）", "氯气/双氧水", "CCl₄ 或苯"),
        products = listOf("碘单质 I₂"), conditions = listOf("酸化氧化", "有机溶剂萃取", "碱液反萃取"),
        examPoints = listOf("I⁻ 的氧化与检验", "萃取剂选择", "反萃取原理", "氧化剂用量控制"),
        steps = listOf(
            indStep("海带灰浸出", "浸出槽", "灼烧海带并用水浸出，使碘以 I⁻ 形式进入溶液",
                "海带晒干灼烧成灰，加水搅拌浸出，过滤得含 I⁻ 的浸出液。",
                inputs = listOf("海带灰", "水"), outputs = listOf("含 I⁻ 浸出液"),
                phenomenon = "可溶性碘化物溶出", particle = "swirl", color = 0x84CC16,
                angles = listOf(
                    angle("海带为什么要先灼烧成灰？", "除去有机物，使碘转化为可溶性碘化物便于浸出。"),
                    angle("如何检验浸出液中含 I⁻？", "加氯水氧化后加淀粉溶液变蓝，或加 AgNO₃ 生成黄色 AgI 沉淀。"))),
            indStep("氧化 I⁻ 为 I₂", "氧化反应槽", "用适量 Cl₂/H₂O₂ 把 I⁻ 氧化为 I₂",
                "浸出液酸化后通入适量氯气（或加双氧水），I⁻ 被氧化为 I₂，溶液变棕黄色。",
                equation = "2I⁻ + Cl₂ = I₂ + 2Cl⁻", condition = "酸性、适量氧化剂",
                inputs = listOf("I⁻ 浸出液", "Cl₂/H₂O₂"), outputs = listOf("含 I₂ 溶液"),
                phenomenon = "溶液由无色变棕黄色", particle = "bubbles", color = 0xD97706,
                angles = listOf(
                    angle("氯气为什么不能过量？", "过量 Cl₂ 会把 I₂ 进一步氧化为 IO₃⁻，降低碘的产率。"),
                    angle("用 H₂O₂ 氧化有什么优点？", "产物只有水，绿色环保、不引入新杂质。"))),
            indStep("萃取富集碘", "分液萃取装置", "用 CCl₄ 等有机溶剂把 I₂ 从水溶液中萃取出来",
                "含 I₂ 溶液加 CCl₄ 振荡，碘进入有机层呈紫红色，静置分液分离。",
                inputs = listOf("含 I₂ 水溶液", "CCl₄"), outputs = listOf("碘的 CCl₄ 溶液"),
                phenomenon = "有机层呈紫红色、水层褪色", particle = "layers", color = 0x9333EA,
                angles = listOf(
                    angle("萃取剂选择的条件是什么？", "与水互不相溶、碘在其中溶解度远大于水中、不与碘反应。"),
                    angle("为什么不能用酒精萃取碘水？", "酒精与水互溶，无法分层萃取。"))),
            indStep("反萃取与回收碘", "反萃取槽", "用 NaOH 溶液把碘从有机层转回水层，再酸化析出 I₂",
                "碘的有机溶液加 NaOH 溶液振荡，I₂ 歧化进入水层；分离后加酸，I⁻ 与 IO₃⁻ 归中析出 I₂，过滤干燥得产品，有机溶剂回收。",
                equation = "I₂ + 2NaOH = NaI + NaIO + H₂O",
                inputs = listOf("碘的有机溶液", "NaOH 溶液", "稀硫酸"), outputs = listOf("I₂ 晶体", "回收溶剂"),
                phenomenon = "有机层褪色、酸化后析出碘", particle = "crystals", color = 0x7C3AED,
                angles = listOf(
                    angle("反萃取的目的是什么？", "把碘从有机溶剂中转移出来并富集，同时回收萃取剂循环使用。"),
                    angle("酸化析碘的反应类型是什么？", "归中反应：I⁻ 与 IO₃⁻ 在酸性条件下生成 I₂。")))
        ),
        examAngles = listOf(
            angle("海带提碘中碘元素化合价如何变化？", "−1 价（I⁻）→0 价（I₂）→歧化为 −1/+1 价→归中回 0 价。"),
            angle("碘的保存与升华提纯要注意什么？", "密封、避光、阴凉保存；升华可提纯碘。"))
    )
)

/**
 * 内置精选流程题兜底（模拟题，原创命制；lane9 真题/模拟数据带入后自动替换）。
 * 年份覆盖近十年、省份多地分布，支持真题/模拟+年份+省份筛选界面验证。
 */
private fun indQ(
    id: String, year: Int, province: String, title: String, stem: String,
    themeId: String, themeTitle: String, flow: List<String>,
    subs: List<Triple<String, String, String>>, tags: List<String>
): IndustrialQuestion = IndustrialQuestion(
    id = id, year = year, province = province, sourceType = "模拟", title = title,
    stem = stem, themeId = themeId, themeTitle = themeTitle, flow = flow,
    subQuestions = subs.map { IndustrialSubQuestion(it.first, it.second, it.third) },
    tags = tags
)

val FALLBACK_QUESTIONS: List<IndustrialQuestion> = listOf(
    indQ("ind-fq-01", 2026, "新疆", "合成氨流程与条件选择",
        "某合成氨厂流程为：原料气净化→压缩预热→合成塔（铁触媒，450 ℃，20 MPa）→冷却分离液氨→未反应气循环。单程转化率约 14%。",
        "ind-ammonia", "工业合成氨",
        listOf("原料气净化", "压缩预热", "合成塔反应", "冷却分离氨", "未反应气循环"),
        listOf(
            Triple("合成塔温度选 450 ℃ 的原因是什么？",
                "速率与平衡转化率的折中：温度过低速率慢、触媒活性低，过高平衡逆向移动、转化率低。",
                "答题框架：正反应放热+可逆，先说平衡再说速率与催化剂活性。"),
            Triple("未反应气为什么循环？为什么还要少量放空？",
                "循环提高原料总利用率；放空排出 Ar、CH₄ 等惰性气体，防止积累。",
                "循环与放空是一对常考设问，分别对应利用率与防积累。"),
            Triple("若其他条件不变增大压强，氨的体积分数如何变化？",
                "增大。加压使平衡向气体分子数减小的正反应方向移动。",
                "用勒夏特列原理判断，注意比较反应前后气体计量数。")),
        listOf("合成氨", "化学平衡", "条件选择")),
    indQ("ind-fq-02", 2025, "山东", "接触法制硫酸与尾气处理",
        "以硫铁矿为原料接触法制硫酸：沸腾炉造气→接触室（V₂O₅，450 ℃）→98.3% 浓硫酸吸收→尾气氨水吸收。",
        "ind-sulfuric", "接触法制硫酸",
        listOf("沸腾炉造气", "炉气净化", "接触室氧化", "浓硫酸吸收", "尾气处理"),
        listOf(
            Triple("写出沸腾炉中反应的化学方程式。",
                "4FeS₂ + 11O₂ = 2Fe₂O₃ + 8SO₂（高温）。",
                "注意配平与高温条件标注。"),
            Triple("为什么用 98.3% 浓硫酸吸收 SO₃ 而不用水？",
                "用水吸收会形成酸雾，吸收慢、难沉降且腐蚀设备；98.3% 浓硫酸吸收效果最好。",
                "酸雾是本问关键词，必须写出。"),
            Triple("尾气用氨水吸收的目的是什么？写出反应。",
                "吸收残余 SO₂ 防污染并回收制化肥；SO₂+2NH₃+H₂O=(NH₄)₂SO₃。",
                "绿色化学+资源回收双角度作答。")),
        listOf("硫酸工业", "SO₂", "尾气处理")),
    indQ("ind-fq-03", 2024, "河北", "侯氏制碱法母液处理",
        "侯氏制碱法：饱和食盐水先通 NH₃ 再通 CO₂，过滤得 NaHCO₃，煅烧得纯碱；母液加食盐粉末、降温析出 NH₄Cl。",
        "ind-hou-soda", "侯氏制碱法",
        listOf("饱和食盐水", "通 NH₃ 氨化", "通 CO₂ 碳酸化", "过滤 NaHCO₃", "煅烧制纯碱", "母液析 NH₄Cl"),
        listOf(
            Triple("为什么先通 NH₃ 后通 CO₂？",
                "NH₃ 溶解度大且使溶液呈碱性，能大量吸收 CO₂；顺序颠倒 CO₂ 吸收少、产率低。",
                "从溶解度与酸碱性两方面回答。"),
            Triple("母液加食盐粉末的作用是什么？",
                "增大 Cl⁻ 浓度，同离子效应使 NH₄Cl 溶解度减小而析出。",
                "同离子效应是得分词。"),
            Triple("侯氏制碱法的主要优点是什么？",
                "食盐利用率高，副产 NH₄Cl 化肥，不产生 CaCl₂ 废渣，母液循环。",
                "与氨碱法对比作答。")),
        listOf("侯氏制碱", "同离子效应", "母液循环")),
    indQ("ind-fq-04", 2023, "广东", "氯碱工业与离子交换膜",
        "离子交换膜法电解饱和食盐水：精制盐水进阳极室，水进阴极室，阳极得 Cl₂，阴极得 H₂ 与 NaOH 溶液。",
        "ind-chlor-alkali", "氯碱工业",
        listOf("盐水精制", "阳极室进盐水", "电解", "阴极得碱液", "产物分离"),
        listOf(
            Triple("写出阴、阳极电极反应式。",
                "阳极：2Cl⁻−2e⁻=Cl₂↑；阴极：2H₂O+2e⁻=H₂↑+2OH⁻。",
                "注意电子得失与气体符号。"),
            Triple("阳离子交换膜的作用是什么？",
                "只允许 Na⁺ 通过，阻止 Cl⁻、OH⁻ 迁移，防止 Cl₂ 与 NaOH 反应、H₂ 与 Cl₂ 混合。",
                "答全三防：防副反应、防混合爆炸、防产物污染。"),
            Triple("盐水精制除 Ca²⁺、Mg²⁺ 的目的是什么？",
                "防止生成 Ca(OH)₂、Mg(OH)₂ 沉淀堵塞交换膜、降低电解效率。",
                "联系阴极区碱性环境作答。")),
        listOf("氯碱工业", "电解", "离子交换膜")),
    indQ("ind-fq-05", 2022, "江苏", "海水提镁流程分析",
        "海水提镁：海水加石灰乳得 Mg(OH)₂，盐酸溶解、结晶得 MgCl₂·6H₂O，HCl 气氛脱水，电解熔融 MgCl₂ 得镁。",
        "ind-seawater-mg", "海水提镁",
        listOf("海水", "石灰乳沉淀", "盐酸溶解结晶", "HCl 气氛脱水", "电解熔融 MgCl₂"),
        listOf(
            Triple("为什么先沉淀富集 Mg²⁺？",
                "海水中 Mg²⁺ 浓度低，富集后再处理可降低能耗、提高纯度。",
                "富集思想是资源提取流程的通用答法。"),
            Triple("脱水为什么要在 HCl 气氛中进行？",
                "抑制 MgCl₂ 水解，防止生成 MgO，保证得到无水 MgCl₂。",
                "写出水解方程式辅助说明更完整。"),
            Triple("为什么电解熔融 MgCl₂ 而不电解 MgO？",
                "MgO 熔点极高，熔融耗能大；MgCl₂ 熔点较低，电解可行。",
                "比较熔点与能耗。")),
        listOf("海水提镁", "水解抑制", "电解冶炼")),
    indQ("ind-fq-06", 2021, "湖南", "铝土矿提纯与电解炼铝",
        "铝土矿（含 Al₂O₃、Fe₂O₃、SiO₂）经碱溶、通 CO₂ 析晶、煅烧得 Al₂O₃，再加冰晶石电解制铝。",
        "ind-aluminium", "铝的冶炼",
        listOf("铝土矿碱溶", "过滤除渣", "通 CO₂ 析 Al(OH)₃", "煅烧得 Al₂O₃", "电解制铝"),
        listOf(
            Triple("碱溶时 Fe₂O₃ 为什么不溶解？",
                "Al₂O₃ 是两性氧化物溶于 NaOH，Fe₂O₃ 是碱性氧化物不溶于 NaOH。",
                "用两性概念作答。"),
            Triple("为什么用 CO₂ 而不用盐酸析出 Al(OH)₃？",
                "CO₂ 弱酸性，生成的 Al(OH)₃ 不再溶解；盐酸过量会使沉淀溶解。",
                "联系 Al(OH)₃ 两性与弱酸不溶。"),
            Triple("冰晶石的作用及阳极碳棒为什么消耗？",
                "冰晶石降低 Al₂O₃ 熔点节能；阳极生成 O₂ 与碳反应生成 CO₂，碳棒被氧化消耗。",
                "熔剂作用+阳极反应两点齐全。")),
        listOf("炼铝", "两性", "冰晶石")),
    indQ("ind-fq-07", 2020, "浙江", "高炉炼铁与造渣",
        "高炉炼铁原料为铁矿石、焦炭、石灰石与热空气，产品为生铁、炉渣与高炉煤气。",
        "ind-iron", "高炉炼铁",
        listOf("焦炭燃烧", "生成 CO", "还原铁矿石", "石灰石造渣", "出铁回收煤气"),
        listOf(
            Triple("焦炭的作用有哪些？",
                "提供热量、生成还原剂 CO、支撑料柱保持透气性。",
                "三点缺一不可。"),
            Triple("写出 CO 还原 Fe₂O₃ 的方程式。",
                "Fe₂O₃ + 3CO = 2Fe + 3CO₂（高温）。",
                "注意高温条件。"),
            Triple("石灰石造渣的原理是什么？",
                "CaCO₃ 分解得 CaO，CaO 与 SiO₂ 反应生成 CaSiO₃ 炉渣排出。",
                "两步方程式串联。")),
        listOf("炼铁", "CO 还原", "造渣")),
    indQ("ind-fq-08", 2019, "北京", "氨氧化法制硝酸",
        "硝酸工业：NH₃ 经铂铑网催化氧化得 NO，氧化为 NO₂ 后用水吸收制 HNO₃，尾气碱液处理。",
        "ind-nitric", "硝酸工业",
        listOf("氨催化氧化", "NO 氧化", "吸收塔制酸", "尾气碱处理"),
        listOf(
            Triple("写出氨催化氧化的方程式。",
                "4NH₃ + 5O₂ = 4NO + 6H₂O（催化剂、加热）。",
                "条件写催化剂与加热。"),
            Triple("吸收塔中为什么不断通入空气？",
                "把生成的 NO 再氧化为 NO₂ 继续吸收，提高氮元素利用率。",
                "NO 循环氧化是关键。"),
            Triple("尾气为什么要用碱液处理？",
                "吸收残余 NO₂ 等氮氧化物，防止酸雨与光化学烟雾污染。",
                "环保角度作答。")),
        listOf("硝酸工业", "氨氧化", "尾气处理")),
    indQ("ind-fq-09", 2018, "四川", "高纯硅的制备",
        "石英砂与焦炭高温制粗硅，氯化得 SiCl₄，精馏提纯后氢还原得高纯硅。",
        "ind-silicon", "硅的制备与提纯",
        listOf("石英砂+焦炭", "电弧炉制粗硅", "氯化得 SiCl₄", "精馏提纯", "氢还原得高纯硅"),
        listOf(
            Triple("制粗硅的方程式及产物为什么是 CO？",
                "SiO₂+2C=Si+2CO↑；高温下 CO₂ 与过量碳反应生成 CO。",
                "高温条件决定产物。"),
            Triple("为什么先转化为 SiCl₄ 再提纯？",
                "SiCl₄ 易挥发，可用精馏分离杂质，提纯后再还原回硅。",
                "化学提纯法的通用思路。"),
            Triple("SiCl₄ 遇水冒白雾的原因是什么？",
                "SiCl₄ 剧烈水解生成硅酸与 HCl，HCl 遇水蒸气形成酸雾。",
                "写出水解方程式。")),
        listOf("硅提纯", "精馏", "水解")),
    indQ("ind-fq-10", 2017, "湖北", "海带提碘与萃取",
        "海带灰浸出液含 I⁻，酸化后通入适量氯气氧化，加 CCl₄ 萃取，再用 NaOH 反萃取回收碘。",
        "ind-iodine", "海带提碘",
        listOf("海带灰浸出", "氯气氧化", "CCl₄ 萃取", "NaOH 反萃取", "酸化析碘"),
        listOf(
            Triple("氯气为什么不能过量？",
                "过量氯气把 I₂ 进一步氧化为 IO₃⁻，降低碘的产率。",
                "氧化剂用量控制是常考细节。"),
            Triple("CCl₄ 萃取碘的现象是什么？",
                "下层有机层呈紫红色，上层水层颜色变浅。",
                "注意 CCl₄ 密度大于水在下层。"),
            Triple("反萃取的目的是什么？",
                "把碘转回水层富集回收，同时回收萃取剂循环使用。",
                "富集+溶剂回收双角度。")),
        listOf("海带提碘", "萃取", "氧化还原")),
    indQ("ind-fq-11", 2025, "新疆", "合成氨与硫酸工业综合比较",
        "比较合成氨与接触法制硫酸中催化氧化步骤的条件选择：两者均放热、可逆，均选 400~500 ℃，但压强选择不同。",
        "ind-ammonia", "工业合成氨",
        listOf("原料净化", "催化反应", "产物分离", "尾气/循环处理"),
        listOf(
            Triple("两反应温度都选 400~500 ℃ 的共同原因是什么？",
                "均为放热可逆反应，该温度是速率、催化剂活性与平衡转化率的折中。",
                "共同点：放热、可逆、催化剂活性温度。"),
            Triple("合成氨用高压而 SO₂ 氧化用常压，为什么？",
                "合成氨常压转化率低、加压收益大；SO₂ 氧化常压转化率已很高，加压收益小而成本高。",
                "从转化率收益与成本对比。"),
            Triple("两流程中循环/回收的物质各举一例。",
                "合成氨循环未反应 N₂/H₂；硫酸工业回收反应热、尾气 SO₂ 制化肥。",
                "举例须对应流程。")),
        listOf("工业综合", "条件比较", "平衡移动")),
    indQ("ind-fq-12", 2023, "河南", "氯碱与海水提镁的电解比较",
        "氯碱工业电解饱和食盐水溶液，海水提镁电解熔融 MgCl₂，两者电解对象与产物截然不同。",
        "ind-chlor-alkali", "氯碱工业",
        listOf("原料精制/富集", "电解", "产物分离", "副产物循环"),
        listOf(
            Triple("为什么制镁不能电解 MgCl₂ 溶液？",
                "溶液中 H⁺ 先于 Mg²⁺ 放电生成 H₂，得不到金属镁。",
                "离子放电顺序。"),
            Triple("氯碱电解中 Na⁺ 为什么不放电？",
                "阴极水中的 H⁺ 放电能力强于 Na⁺，生成 H₂ 与 OH⁻，Na⁺ 迁移与 OH⁻ 形成 NaOH。",
                "结合交换膜 Na⁺ 迁移说明。"),
            Triple("两流程副产物循环利用各举一例。",
                "氯碱淡盐水脱氯循环、H₂ 制 HCl；提镁 Cl₂ 回收制盐酸。",
                "循环利用角度。")),
        listOf("电解比较", "放电顺序", "循环利用"))
)
