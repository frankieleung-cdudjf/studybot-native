package com.tifen.chem

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import org.json.JSONArray
import org.json.JSONObject

/**
 * 一条结构化方程式（实验 equations / 化合物 reactionDetails / 专题 equations 共用）。
 * 数据原文形如 {"equation":…,"cond":…,"ionic":…,"ionicApplicable":…,
 * "ionicNote":…,"phenomenon"/"note":…}，必须逐字段解析后分行渲染，
 * 绝不把 JSON 原文、字段名、引号大括号暴露给用户（见 reactionList）。
 * ionicApplicable=null 表示数据未标注（走 Ionic.kt 推导）；false 表示明确
 * 不写离子方程式，界面只说明原因（ionicNote），不硬凑伪离子式。
 */
data class CompoundReaction(
    val equation: String, val condition: String = "",
    val note: String = "", val ionicEquation: String = "",
    val ionicApplicable: Boolean? = null,
    val ionicNote: String = ""
)

data class Compound(
    val id: String, val name: String, val formula: String, val english: String,
    val category: String, val molarMass: Double, val appearance: String,
    val properties: String, val uses: String, val hazards: String,
    val examPoints: List<String>, val relatedReactions: List<String>,
    // ---- 以下为可选扩展字段（lane1 数据扩充并行中，缺失时界面用现有字段兜底分区）----
    val physicalProperties: String = "",
    val chemicalProperties: String = "",
    val preparation: String = "",
    val identification: String = "",
    val safetyNotes: String = "",
    val commonReactions: List<CompoundReaction> = emptyList()
)

data class Experiment(
    val id: String, val name: String, val category: String, val level: Int,
    val purpose: String, val principle: String, val apparatus: List<String>,
    val steps: List<String>, val phenomena: String, val conclusion: String,
    val errors: String, val safety: String, val examPoints: List<String>,
    // 可选：完整方程式 / 离子方程式（缺失时按实验名内置精选兜底，见 ExperimentEquations.kt）
    val equations: List<CompoundReaction> = emptyList(),
    val ionicEquations: List<String> = emptyList(),
    /** 数据 equationsNote：无方程式实验的说明（如物理过程），优先于现象兜底展示。 */
    val equationsNote: String = ""
)

data class Reaction(
    val id: String, val category: String, val type: String, val equation: String,
    val condition: String, val description: String, val examPoints: List<String>,
    val ionicEquation: String = "",
    // 可选：焓变 ΔH（kJ·mol⁻¹，负=放热）与吸热/放热标注、现象（缺失时详情页内置精选/定性兜底）
    val deltaH: Double? = null,
    val heatType: String = "",
    val phenomenon: String = "",
    /** 数据 ionicApplicable/ionicNote：false 时只说明不写离子式的原因，不推导伪离子式。 */
    val ionicApplicable: Boolean? = null,
    val ionicNote: String = ""
)

data class ChemFormula(
    val id: String, val category: String, val name: String, val expression: String,
    val variables: List<String>, val note: String, val example: String
)

data class ChemElement(
    val z: Int, val symbol: String, val name: String, val english: String,
    val mass: Double, val group: Int, val period: Int, val category: String,
    val electronConfig: String, val properties: String,
    // 可选扩展：价电子数 / 常见化合价 / 电负性（缺失时专题页用内置表兜底）
    val valenceElectrons: Int = -1,
    val oxidationStates: String = "",
    val electronegativity: Double = -1.0,
    // 周期表课本数值（线D 2026-12-16，口径见 chem-app/tools/periodic_data.py）：
    // massText 保留课本尾零与方括号质量数（如 [98]）；无可靠值字段为 -1/空，
    // 界面显示「—」，不填假数。
    val massText: String = "",
    val valenceConfig: String = "",
    val shellConfig: String = "",
    val block: String = "",
    val metallicity: String = "",
    val atomicRadiusPm: Double = -1.0,
    val firstIonizationKJ: Double = -1.0,
    val redoxTrend: String = ""
)

data class KnowledgePoint(val name: String, val summary: String, val keyPoints: List<String>)
data class KnowledgeChapter(val book: String, val chapter: String, val points: List<KnowledgePoint>)

/** 专题（数据可选顶层字段 topics/specialTopics；缺失时用内置精选专题兜底，见 Topics.kt）。 */
data class TopicSection(
    val heading: String, val body: String = "",
    val bullets: List<String> = emptyList(),
    val equations: List<CompoundReaction> = emptyList()
)

data class ChemTopic(
    val id: String, val title: String, val subtitle: String = "",
    val sections: List<TopicSection> = emptyList()
)

/** 例题（assets/chem-questions.json 全量带入；文件损坏时用内置精选兜底，见 Questions.kt）。 */
data class ChemQuestion(
    val id: String,
    val isChoice: Boolean,
    val stem: String,
    val options: List<String> = emptyList(),
    val answerIndex: Int = -1,
    val answer: String = "",
    val explanation: String = "",
    val steps: List<String> = emptyList(),
    val tags: List<String> = emptyList(),
    val difficulty: Int = 0,
    // 关联物质（中文名/化学式/俗名）与考点名，与 iOS ChemQuestion 同口径
    val substances: List<String> = emptyList(),
    val checkpoints: List<String> = emptyList()
)

object ChemData {
    var compounds: List<Compound> = emptyList()
    var experiments: List<Experiment> = emptyList()
    var reactions: List<Reaction> = emptyList()
    var formulas: List<ChemFormula> = emptyList()
    var elements: List<ChemElement> = emptyList()
    var knowledge: List<KnowledgeChapter> = emptyList()
    var topics: List<ChemTopic> = emptyList()
    var questions: List<ChemQuestion> = emptyList()
    var loaded by mutableStateOf(false)

    fun load(context: Context) {
        if (loaded) return
        try {
            val text = context.assets.open("chem-data.json").bufferedReader().use { it.readText() }
            val root = JSONObject(text)
            compounds = root.optJSONArray("compounds").mapObjects { o ->
                Compound(
                    o.s("id"), o.s("name"), o.s("formula"), o.s("english"), o.s("category"),
                    o.optDouble("molarMass", 0.0), o.s("appearance"), o.s("properties"),
                    o.s("uses"), o.s("hazards"), o.strList("examPoints"), o.strList("relatedReactions"),
                    physicalProperties = o.optText(
                        "physicalProperties", "physical", "physProperties", "physicalProperty"),
                    chemicalProperties = o.optText(
                        "chemicalProperties", "chemicalPoints", "chemical",
                        "chemProperties", "chemicalProperty"),
                    preparation = o.optText("preparation", "prep", "synthesis", "prepare"),
                    identification = o.optText(
                        "identification", "test", "testing", "detection", "identify"),
                    safetyNotes = o.optText("safety", "safetyNotes", "safetyNote", "storage"),
                    // 数据实际字段为 reactionDetails（结构化数组），必须排在别名最前
                    commonReactions = o.reactionList(
                        "reactionDetails", "commonReactions", "reactionEquations",
                        "reactionsDetail", "mainReactions")
                )
            }
            experiments = root.optJSONArray("experiments").mapObjects { o ->
                Experiment(
                    o.s("id"), o.s("name"), o.s("category"), o.optInt("level", 1),
                    o.s("purpose"), o.s("principle"), o.strList("apparatus"), o.strList("steps"),
                    o.s("phenomena"), o.s("conclusion"), o.s("errors"), o.s("safety"),
                    o.strList("examPoints"),
                    equations = o.reactionList(
                        "equations", "equation", "mainEquation", "principleEquation", "reactions"),
                    ionicEquations = o.strListAny(
                        "ionicEquations", "ionicEquation", "ionEquations"),
                    equationsNote = o.optText("equationsNote", "equationNote")
                )
            }
            reactions = root.optJSONArray("reactions").mapObjects { o ->
                // 数据实际字段：cond / ionic / ionicApplicable / ionicNote /
                // enthalpy{type,deltaH,unit,note}，与旧别名 condition/ionicEquation 并存容错
                val enthalpy = o.optJSONObject("enthalpy")
                Reaction(
                    o.s("id"), o.s("category"), o.s("type"), o.s("equation"),
                    o.optText("condition", "cond"), o.s("description"), o.strList("examPoints"),
                    ionicEquation = o.optText("ionicEquation", "ionic", "ionEquation"),
                    deltaH = o.optDoubleOrNull("deltaH", "dH", "heat")
                        ?: enthalpy?.optDoubleOrNull("deltaH", "value"),
                    heatType = o.optText("heatType", "thermal", "exothermic")
                        .ifBlank { enthalpy?.optText("type", "heatType") ?: "" },
                    phenomenon = o.optText("phenomenon", "phenomena", "observation"),
                    ionicApplicable = o.optBooleanOrNull("ionicApplicable"),
                    ionicNote = o.optText("ionicNote")
                )
            }
            formulas = root.optJSONArray("formulas").mapObjects { o ->
                ChemFormula(
                    o.s("id"), o.s("category"), o.s("name"), o.s("expression"),
                    o.strList("variables"), o.s("note"), o.s("example")
                )
            }
            elements = root.optJSONArray("elements").mapObjects { o ->
                ChemElement(
                    o.optInt("z", 0), o.s("symbol"), o.s("name"), o.s("english"),
                    o.optDouble("mass", 0.0), o.optInt("group", 0), o.optInt("period", 0),
                    o.s("category"), o.s("electronConfig"), o.s("properties"),
                    valenceElectrons = o.optIntAny(-1, "valenceElectrons", "valence", "outerElectrons"),
                    oxidationStates = o.optText("oxidationStates", "oxidationState", "valenceStates"),
                    electronegativity = o.optDoubleAny(-1.0, "electronegativity", "en"),
                    massText = o.s("massText"),
                    valenceConfig = o.s("valenceConfig"),
                    shellConfig = o.s("shellConfig"),
                    block = o.s("block"),
                    metallicity = o.s("metallicity"),
                    atomicRadiusPm = o.optDoubleAny(-1.0, "atomicRadiusPm"),
                    firstIonizationKJ = o.optDoubleAny(-1.0, "firstIonizationEnergyKJ"),
                    redoxTrend = o.s("redoxTrend")
                )
            }.sortedBy { it.z }
            knowledge = root.optJSONArray("knowledge").mapObjects { o ->
                KnowledgeChapter(
                    o.s("book"), o.s("chapter"),
                    o.optJSONArray("points").mapObjects { p ->
                        KnowledgePoint(p.s("name"), p.s("summary"), p.strList("keyPoints"))
                    }
                )
            }
            // 专题可选顶层字段：topics / specialTopics / 专题，结构容错见 parseTopics
            topics = parseTopics(root)
            questions = parseQuestions(root.optJSONArray("questions"))
            // 题库文件全量带入；文件不存在/损坏时保持空表走内置兜底
            try {
                val qText = context.assets.open("chem-questions.json")
                    .bufferedReader().use { it.readText() }
                val qRoot = org.json.JSONTokener(qText).nextValue()
                val qArr = when (qRoot) {
                    is JSONArray -> qRoot
                    is JSONObject -> qRoot.optJSONArray("questions")
                        ?: qRoot.optJSONArray("items") ?: qRoot.optJSONArray("data")
                    else -> null
                }
                val fromFile = parseQuestions(qArr)
                if (fromFile.isNotEmpty()) questions = fromFile
            } catch (e: Exception) {
                // 题库文件尚未带入，忽略
            }
        } catch (e: Exception) {
            // 数据文件缺失/损坏时保持空表，界面显示空状态，不闪退
        }
        loaded = true
    }

    /** 元素相对原子质量表：优先 assets 数据，缺失时用内置常用元素兜底（保证计算器可用）。 */
    fun elementMasses(): Map<String, Double> {
        val fromData = elements.filter { it.symbol.isNotBlank() && it.mass > 0 }
            .associate { it.symbol to it.mass }
        return if (fromData.size >= 20) fromData else FALLBACK_MASSES + fromData
    }

    fun elementNames(): Map<String, String> =
        elements.filter { it.symbol.isNotBlank() }.associate { it.symbol to it.name }
}

/**
 * 只读字符串字段。严禁直接用 optString 读未知类型：org.json 会把 JSONArray/
 * JSONObject 强转成 JSON 原文（如 [{"equation":…}]），这正是实验详情把方程式
 * 数组当字符串渲染、JSON 外露的根因。非字符串一律返回空串，走结构化解析。
 */
private fun JSONObject.s(key: String): String = when (val v = opt(key)) {
    is String -> v.trim()
    is Number -> v.toString()
    else -> ""
}

private fun JSONObject.optBooleanOrNull(key: String): Boolean? =
    if (has(key) && !isNull(key) && opt(key) is Boolean) optBoolean(key) else null

private fun JSONObject.strList(key: String): List<String> {
    val arr = optJSONArray(key) ?: return emptyList()
    // 只收字符串元素；对象/数组元素跳过，绝不 optString 强转成 JSON 原文
    return (0 until arr.length()).mapNotNull { i ->
        (arr.opt(i) as? String)?.trim()?.takeIf { it.isNotEmpty() }
    }
}

/** 结构化对象字段的中文标签（物理性质 physical / 焓变 enthalpy 等）；未收录的英文键名不外露。 */
private val OBJECT_FIELD_LABELS = mapOf(
    "state" to "状态", "color" to "颜色", "odor" to "气味", "smell" to "气味",
    "solubility" to "溶解性", "meltingPoint" to "熔点/℃", "boilingPoint" to "沸点/℃",
    "density" to "密度", "notes" to "备注", "note" to "备注",
    "type" to "类型", "unit" to "单位"
)

/**
 * 可选文本字段容错读取：依次试多个键名；值可以是字符串、字符串数组（拼行）、
 * 或对象（仅已知字段译成中文标签逐行，未知英文键名跳过，绝不外露字段名/JSON）。
 * 都没有返回空串，界面据此走兜底，绝不因新字段缺失崩溃。
 */
private fun JSONObject.optText(vararg keys: String): String {
    for (key in keys) {
        if (!has(key) || isNull(key)) continue
        when (val v = opt(key)) {
            is String -> if (v.isNotBlank()) return v.trim()
            is JSONArray -> {
                val parts = (0 until v.length()).mapNotNull { i ->
                    (v.opt(i) as? String)?.trim()?.takeIf { it.isNotEmpty() }
                }
                if (parts.isNotEmpty()) return parts.joinToString("；")
            }
            is JSONObject -> {
                val parts = v.keys().asSequence().mapNotNull { k ->
                    val label = OBJECT_FIELD_LABELS[k]
                        ?: k.takeIf { key2 -> key2.any { it in '一'..'鿿' } }
                        ?: return@mapNotNull null
                    val value = (v.opt(k) as? String)?.trim()
                        ?: (v.opt(k) as? Number)?.toString() ?: ""
                    if (value.isEmpty()) null else "$label：$value"
                }.toList()
                if (parts.isNotEmpty()) return parts.joinToString("；")
            }
            is Number -> return v.toString()
        }
    }
    return ""
}

private fun JSONObject.strListAny(vararg keys: String): List<String> {
    for (key in keys) {
        val list = strList(key)
        if (list.isNotEmpty()) return list
        val single = s(key)
        if (single.isNotBlank()) return listOf(single)
    }
    return emptyList()
}

private fun JSONObject.optIntAny(default: Int, vararg keys: String): Int {
    for (key in keys) if (has(key) && !isNull(key)) return optInt(key, default)
    return default
}

private fun JSONObject.optDoubleAny(default: Double, vararg keys: String): Double {
    for (key in keys) if (has(key) && !isNull(key)) return optDouble(key, default)
    return default
}

/**
 * 反应列表结构化读取（与 iOS Models.swift equationItems 同序：先数组、后单字符串）。
 * 数组元素可以是字符串（方程式原文），或对象
 * {equation, cond/condition, ionic/ionicEquation, ionicApplicable, ionicNote,
 *  phenomenon/note/description}，逐字段解析。
 * 根因修复：旧实现先 s(key) 读字符串，org.json 把数组强转成 JSON 原文后
 * 非空短路，结构化分支永远走不到，界面直接渲染 [{"equation":…}]。
 */
private fun JSONObject.reactionList(vararg keys: String): List<CompoundReaction> {
    for (key in keys) {
        if (!has(key) || isNull(key)) continue
        val arr = optJSONArray(key)
        if (arr != null) {
            val out = ArrayList<CompoundReaction>()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i)
                if (obj != null) {
                    val eq = obj.optText("equation", "formula", "text")
                    if (eq.isNotBlank()) {
                        // 现象对应：phenomenon（实验）与 note（化合物/专题）合并展示，不丢字段
                        val phenomenon = obj.optText("phenomenon", "phenomena")
                        val note = obj.optText("note", "description", "remark")
                        out += CompoundReaction(
                            equation = eq,
                            condition = obj.optText("cond", "condition", "conditions"),
                            note = listOf(phenomenon, note)
                                .filter { it.isNotBlank() }.distinct()
                                .joinToString("；"),
                            ionicEquation = obj.optText(
                                "ionic", "ionicEquation", "ionEquation"),
                            ionicApplicable = obj.optBooleanOrNull("ionicApplicable"),
                            ionicNote = obj.optText("ionicNote")
                        )
                    }
                } else {
                    val str = (arr.opt(i) as? String)?.trim() ?: ""
                    if (str.isNotEmpty()) out += CompoundReaction(str)
                }
            }
            if (out.isNotEmpty()) return out
            continue
        }
        // 非数组时才接受单字符串（s() 已做类型守卫，对象不会被强转成 JSON）
        val single = s(key)
        if (single.isNotBlank()) return listOf(CompoundReaction(single))
        optJSONObject(key)?.let { obj ->
            val eq = obj.optText("equation", "formula", "text")
            if (eq.isNotBlank()) return listOf(
                CompoundReaction(
                    equation = eq,
                    condition = obj.optText("cond", "condition", "conditions"),
                    note = obj.optText("phenomenon", "note", "description"),
                    ionicEquation = obj.optText("ionic", "ionicEquation", "ionEquation"),
                    ionicApplicable = obj.optBooleanOrNull("ionicApplicable"),
                    ionicNote = obj.optText("ionicNote")
                )
            )
        }
    }
    return emptyList()
}

/** 专题通用解析：[{id,title,subtitle,sections:[{heading,body,bullets,equations}]}]，键名多别名容错。 */
private fun parseTopics(root: JSONObject): List<ChemTopic> {
    val arr = root.optJSONArray("topics") ?: root.optJSONArray("specialTopics")
        ?: root.optJSONArray("专题") ?: return emptyList()
    val out = ArrayList<ChemTopic>()
    for (i in 0 until arr.length()) {
        val o = arr.optJSONObject(i) ?: continue
        val title = o.optText("title", "name", "heading")
        if (title.isBlank()) continue
        val id = o.s("id").ifBlank { "topic-$i" }
        val sections = ArrayList<TopicSection>()
        val secArr = o.optJSONArray("sections") ?: o.optJSONArray("chapters")
            ?: o.optJSONArray("parts")
        if (secArr != null) {
            for (j in 0 until secArr.length()) {
                val so = secArr.optJSONObject(j) ?: continue
                // 数据实际结构 sections[{title,cards[{title,body,bullets,equations,example}]}]：
                // 每张卡展开为一节，结构化方程式逐字段解析，不丢弃、不外露 JSON
                val cards = so.optJSONArray("cards")
                if (cards != null && cards.length() > 0) {
                    for (k in 0 until cards.length()) {
                        val card = cards.optJSONObject(k) ?: continue
                        val bullets = card.strListAny(
                            "bullets", "points", "keyPoints", "items").toMutableList()
                        card.optJSONObject("example")?.let { ex ->
                            val exTitle = ex.optText("title", "question")
                            if (exTitle.isNotBlank()) bullets += "例题：$exTitle"
                            bullets += ex.strListAny("steps", "solution")
                            val ans = ex.optText("answer", "result")
                            if (ans.isNotBlank()) bullets += "答案：$ans"
                        }
                        sections += TopicSection(
                            heading = card.optText("heading", "title", "name"),
                            body = card.optText("body", "content", "summary", "text"),
                            bullets = bullets,
                            equations = card.reactionList(
                                "equations", "reactions", "equation")
                        )
                    }
                    continue
                }
                sections += TopicSection(
                    heading = so.optText("heading", "title", "name"),
                    body = so.optText("body", "content", "summary", "text"),
                    bullets = so.strListAny("bullets", "points", "keyPoints", "items"),
                    equations = so.reactionList("equations", "reactions", "equation")
                )
            }
        }
        // 无 sections 时把专题自身的 body/points/equations 收成一节，保证不空页
        if (sections.isEmpty()) {
            val body = o.optText("body", "content", "summary", "description")
            val bullets = o.strListAny("bullets", "points", "keyPoints", "items")
            val equations = o.reactionList("equations", "reactions", "equation")
            if (body.isNotBlank() || bullets.isNotEmpty() || equations.isNotEmpty()) {
                sections += TopicSection(title, body, bullets, equations)
            }
        }
        out += ChemTopic(id, title, o.optText("subtitle", "summary", "description"), sections)
    }
    return out
}

private fun <T> JSONArray?.mapObjects(transform: (JSONObject) -> T): List<T> {
    if (this == null) return emptyList()
    val out = ArrayList<T>(length())
    for (i in 0 until length()) {
        val o = optJSONObject(i) ?: continue
        out.add(transform(o))
    }
    return out
}

private fun JSONObject.optDoubleOrNull(vararg keys: String): Double? {
    for (key in keys) {
        if (has(key) && !isNull(key)) {
            val v = optDouble(key, Double.NaN)
            if (!v.isNaN()) return v
            val text = s(key).replace("kJ·mol⁻¹", "").replace("kJ/mol", "").replace("ΔH", "")
                .replace("=", "").trim().toDoubleOrNull()
            if (text != null) return text
        }
    }
    return null
}

/** 题库容错解析：字段多别名，答案可为下标/字母/原文。 */
private fun parseQuestions(arr: JSONArray?): List<ChemQuestion> {
    if (arr == null) return emptyList()
    val out = ArrayList<ChemQuestion>()
    for (i in 0 until arr.length()) {
        val o = arr.optJSONObject(i) ?: continue
        val stem = o.optText("stem", "question", "title", "content", "题干")
        if (stem.isBlank()) continue
        val typeText = o.optText("type", "kind", "题型")
        val options = o.strListAny("options", "choices", "选项")
        val isChoice = typeText.contains("选择") || typeText.equals("choice", true) ||
            typeText.equals("mcq", true) || (options.isNotEmpty() && !typeText.contains("解答"))
        var answerIndex = o.optIntAny(-1, "answerIndex", "correctIndex", "answer_index")
        var answer = o.optText("answer", "correctAnswer", "答案")
        if (answerIndex < 0 && answer.isNotBlank()) {
            val letter = answer.trim().firstOrNull()?.uppercaseChar()
            if (answer.trim().length == 1 && letter != null && letter in 'A'..'H') {
                answerIndex = letter - 'A'
            } else {
                val idx = options.indexOfFirst { it.trim() == answer.trim() }
                if (idx >= 0) answerIndex = idx
                answer.trim().toIntOrNull()?.let { answerIndex = it }
            }
        }
        if (answer.isBlank() && answerIndex in options.indices) answer = options[answerIndex]
        out += ChemQuestion(
            id = o.s("id").ifBlank { "q-$i" },
            isChoice = isChoice && options.isNotEmpty(),
            stem = stem,
            options = options,
            answerIndex = answerIndex,
            answer = answer,
            explanation = o.optText("explanation", "analysis", "解析", "explain"),
            steps = o.strListAny("steps", "solutionSteps", "solution", "解答步骤"),
            tags = o.strListAny("tags", "keywords", "topics"),
            difficulty = o.optIntAny(0, "difficulty", "level"),
            substances = o.strListAny("substances", "compounds", "relatedSubstances"),
            checkpoints = o.strListAny("checkpoints", "knowledgePoints", "考点")
        )
    }
    return out
}

/** 常用元素相对原子质量（高考常用近似值），仅作数据缺失时兜底。 */
val FALLBACK_MASSES: Map<String, Double> = mapOf(
    "H" to 1.008, "He" to 4.003, "Li" to 6.94, "Be" to 9.012, "B" to 10.81,
    "C" to 12.011, "N" to 14.007, "O" to 15.999, "F" to 18.998, "Ne" to 20.180,
    "Na" to 22.990, "Mg" to 24.305, "Al" to 26.982, "Si" to 28.085, "P" to 30.974,
    "S" to 32.06, "Cl" to 35.45, "Ar" to 39.948, "K" to 39.098, "Ca" to 40.078,
    "Sc" to 44.956, "Ti" to 47.867, "V" to 50.942, "Cr" to 51.996, "Mn" to 54.938,
    "Fe" to 55.845, "Co" to 58.933, "Ni" to 58.693, "Cu" to 63.546, "Zn" to 65.38,
    "Ga" to 69.723, "Ge" to 72.630, "As" to 74.922, "Se" to 78.971, "Br" to 79.904,
    "Kr" to 83.798, "Rb" to 85.468, "Sr" to 87.62, "Y" to 88.906, "Zr" to 91.224,
    "Nb" to 92.906, "Mo" to 95.95, "Tc" to 98.0, "Ru" to 101.07, "Rh" to 102.91,
    "Pd" to 106.42, "Ag" to 107.868, "Cd" to 112.414, "In" to 114.818, "Sn" to 118.710,
    "Sb" to 121.760, "Te" to 127.60, "I" to 126.904, "Xe" to 131.293, "Cs" to 132.905,
    "Ba" to 137.327, "La" to 138.905, "Ce" to 140.116, "Pt" to 195.084, "Au" to 196.967,
    "Hg" to 200.592, "Pb" to 207.2, "Bi" to 208.980, "U" to 238.029
)

/** 收藏：五类（实验/方程式/化合物/专题/公式），SharedPreferences 持久化。 */
object Favorites {
    private const val PREFS = "chem_favorites"
    var compounds by mutableStateOf<Set<String>>(emptySet()); private set
    var experiments by mutableStateOf<Set<String>>(emptySet()); private set
    var reactions by mutableStateOf<Set<String>>(emptySet()); private set
    var formulas by mutableStateOf<Set<String>>(emptySet()); private set
    var topics by mutableStateOf<Set<String>>(emptySet()); private set
    private var appContext: Context? = null

    fun init(context: Context) {
        appContext = context.applicationContext
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        compounds = prefs.getStringSet("compounds", emptySet())?.toSet() ?: emptySet()
        experiments = prefs.getStringSet("experiments", emptySet())?.toSet() ?: emptySet()
        reactions = prefs.getStringSet("reactions", emptySet())?.toSet() ?: emptySet()
        formulas = prefs.getStringSet("formulas", emptySet())?.toSet() ?: emptySet()
        topics = prefs.getStringSet("topics", emptySet())?.toSet() ?: emptySet()
    }

    private fun persist(key: String, value: Set<String>) {
        appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            ?.edit()?.putStringSet(key, value)?.apply()
    }

    private fun toggle(set: Set<String>, id: String): Set<String> =
        if (id in set) set - id else set + id

    fun toggleCompound(id: String) { compounds = toggle(compounds, id); persist("compounds", compounds) }
    fun toggleExperiment(id: String) { experiments = toggle(experiments, id); persist("experiments", experiments) }
    fun toggleReaction(id: String) { reactions = toggle(reactions, id); persist("reactions", reactions) }
    fun toggleFormula(id: String) { formulas = toggle(formulas, id); persist("formulas", formulas) }
    fun toggleTopic(id: String) { topics = toggle(topics, id); persist("topics", topics) }

    fun totalCount(): Int =
        compounds.size + experiments.size + reactions.size + formulas.size + topics.size

    /** JSON 备份导入合并：各分类取并集去重（不丢现有收藏）。返回新增条数。 */
    fun mergeFrom(
        compoundsIn: Set<String>, experimentsIn: Set<String>, reactionsIn: Set<String>,
        formulasIn: Set<String>, topicsIn: Set<String>
    ): Int {
        val before = totalCount()
        compounds = compounds + compoundsIn; persist("compounds", compounds)
        experiments = experiments + experimentsIn; persist("experiments", experiments)
        reactions = reactions + reactionsIn; persist("reactions", reactions)
        formulas = formulas + formulasIn; persist("formulas", formulas)
        topics = topics + topicsIn; persist("topics", topics)
        return totalCount() - before
    }

    /** 清空全部收藏（设置页危险操作，需二次确认后调用）。 */
    fun clearAll() {
        compounds = emptySet(); experiments = emptySet(); reactions = emptySet()
        formulas = emptySet(); topics = emptySet()
        listOf("compounds", "experiments", "reactions", "formulas", "topics")
            .forEach { persist(it, emptySet()) }
    }
}

private fun subDigits(s: String): String =
    s.map { if (it.isDigit()) "₀₁₂₃₄₅₆₇₈₉"[it - '0'] else it }.joinToString("")

private fun supDigits(s: String): String = s.map {
    when {
        it.isDigit() -> "⁰¹²³⁴⁵⁶⁷⁸⁹"[it - '0']
        it == '+' -> '⁺'
        it == '-' -> '⁻'
        else -> it
    }
}.joinToString("")

private fun subFormulaDigits(tok: String): String {
    val sb = StringBuilder()
    var prev: Char? = null
    for (ch in tok) {
        if (ch.isDigit() && prev != null &&
            (prev.isLetter() || prev == ')' || prev == ']' || prev in "₀₁₂₃₄₅₆₇₈₉")
        ) sb.append(subDigits(ch.toString())) else sb.append(ch)
        prev = sb.last()
    }
    return sb.toString()
}

/**
 * 化学式上下标排版（渲染规范化，与数据规范化同口径、幂等）：
 * H2O→H₂O、Ca(OH)2→Ca(OH)₂、Fe3+→Fe³⁺、SO42-→SO₄²⁻、NH4+→NH₄⁺；
 * 计量数、枚举 (4)4NH₃、萃取剂 P204 等不误下标；$…$/\mathrm{}/_{}/^{}
 * 等 LaTeX 残留一并清理，\frac 标记保留给 ChemText 渲染横杠分数。
 */
fun subFormula(text: String): String {
    var s = text.replace("$", "")
    s = Regex("""\\mathrm\{([^{}]*)\}""").replace(s) { it.groupValues[1] }
    s = s.replace("\\cdot", "·").replace("\\rightarrow", "→")
    s = Regex("""_\{(\d+)\}""").replace(s) { subDigits(it.groupValues[1]) }
    s = Regex("""\^\{(\d+[+-]?|[+-])\}""").replace(s) { supDigits(it.groupValues[1]) }
    s = Regex("""\^(\d+)([+-])""").replace(s) { supDigits(it.groupValues[1] + it.groupValues[2]) }
    s = Regex("""([A-Za-z0-9)\]])_(\d+)""").replace(s) { it.groupValues[1] + subDigits(it.groupValues[2]) }
    // 多原子离子：末位数字是电荷数
    s = Regex("""(?<![A-Za-z])(\d*)(SO4|CO3|PO4|Cr2O7|S2O3|SiO3|C2O4|MnO4|ClO4|ClO3|NO3|HCO3|HSO4)(\d)([+-])(?![A-Za-z0-9=\[])""")
        .replace(s) {
            it.groupValues[1] + subFormulaDigits(it.groupValues[2]) +
                supDigits(it.groupValues[3] + it.groupValues[4])
        }
    s = Regex("""(?<![A-Za-z])(\d*)(NH4|OH|HCO3|HSO4|CH3COO|HCOO|ClO|CN|SCN)([+-])(?![A-Za-z0-9=\[])""")
        .replace(s) {
            it.groupValues[1] + subFormulaDigits(it.groupValues[2]) + supDigits(it.groupValues[3])
        }
    s = Regex("""(?<![A-Za-z])(\d*)H([+-])(?![A-Za-z0-9=\[])""")
        .replace(s) { it.groupValues[1] + "H" + supDigits(it.groupValues[2]) }
    // 单元素离子 Fe3+（H2+O2 的分隔 + 后接字母，不误判）
    s = Regex("""(?<![A-Za-z])(\d*)([A-Z][a-z]?)(\d)([+-])(?![A-Za-z0-9=\[])""")
        .replace(s) {
            it.groupValues[1] + it.groupValues[2] +
                supDigits(it.groupValues[3] + it.groupValues[4])
        }
    s = Regex("""(\d)e-(?![\w-])""").replace(s) { it.groupValues[1] + "e⁻" }
    // 其余字母/右括号后数字转下标；枚举 (4)4 与三位以上数字串（P204）除外
    val sb = StringBuilder()
    var i = 0
    while (i < s.length) {
        val ch = s[i]
        if (ch.isDigit()) {
            var j = i
            while (j < s.length && s[j].isDigit()) j++
            val run = s.substring(i, j)
            val prev = sb.lastOrNull()
            val prev2 = if (sb.length >= 2) sb[sb.length - 2] else null
            val enumeration = prev == ')' && prev2?.isDigit() == true
            val subscript = prev != null && run.length < 3 && !enumeration &&
                (prev.isLetter() || prev == ')' || prev == ']' || prev in "₀₁₂₃₄₅₆₇₈₉")
            sb.append(if (subscript) subDigits(run) else run)
            i = j
        } else {
            sb.append(ch)
            i++
        }
    }
    return sb.toString()
}
