package com.tifen.chem

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/**
 * 课本规范方程式渲染：
 *  - 反应条件写在等号上方（如 点燃 / 催化剂 / 浓硫酸），加热写 △；
 *    复合条件拆上下：催化剂加热 → 上「催化剂」下「△」，浓硫酸加热 → 上「浓硫酸」下「△」；
 *    合成氨 高温高压催化剂 → 上「高温、高压」下「催化剂」。
 *  - 可逆反应等号改为 ⇌；等号画成等长双横线，条件居中其上，不与正文挤在一行。
 *  - 解析兼容三种数据写法：
 *      a) equation="4Na + O₂ = 2Na₂O" + condition="点燃"（reactions 表）
 *      b) "2H₂+O₂ 点燃 2H₂O"（compounds.relatedReactions，条件夹在中间、无等号）
 *      c) "Cl₂+2NaOH=NaCl+NaClO+H₂O"（等号紧贴）
 *  - 尾随汉字注解（如方程式后粘连的中文说明）一律剥离，不出现在方程式里；
 *    (浓)/(稀)/(aq) 等状态标注保留。
 */
data class ParsedEquation(
    val left: String,
    val right: String,
    val conditionAbove: String = "",
    val conditionBelow: String = "",
    val reversible: Boolean = false
) {
    /** 归一化键，用于去重（去空格/等号差异）。 */
    val key: String get() = (left + right).replace(" ", "").replace("=", "")
}

private val CONDITION_WORDS = listOf(
    "高温高压催化剂", "催化剂加热", "加热催化剂", "浓硫酸加热", "稀硫酸加热",
    "浓硫酸催化", "水溶液加热", "醇溶液加热", "熔融通电", "催化剂", "浓硫酸",
    "稀硫酸", "加热", "点燃", "高温", "高压", "光照", "通电", "放电", "水浴",
    "常温", "酶", "可逆", "正极还原", "负极氧化", "阳极氧化", "阴极还原"
)

/** 剥离尾随汉字注解与标点；保留括号内的 (浓)/(稀) 等。 */
fun stripTrailingAnnotation(s: String): String {
    var t = s.trim().trimEnd('。', '；', ';', '，', ',', '、')
    // 末尾括号汉字注解（如 "…+H₂O(肽键形成)"/"…⇌2NH₃（放热）"）剥离；(浓)/(稀) 等短状态标注保留
    val paren = Regex("[\\(（]([^()（）]{2,})[\\)）]$").find(t)
    if (paren != null && paren.groupValues[1].any { it in '一'..'鿿' }) {
        t = t.substring(0, paren.range.first).trim()
    }
    // 末尾连续汉字且不在括号内 -> 注解，剥掉（如 "…=2H₂O加热" / "…生成水"）
    while (t.isNotEmpty()) {
        val last = t.last()
        if (last in '一'..'鿿' && !t.endsWith(")") && !t.endsWith("）")) {
            // 形如 HCl(浓) 的右括号结尾上面已排除；裸汉字结尾视为注解
            t = t.dropLast(1).trimEnd('。', '；', ';', '，', ',', '、', ' ')
        } else break
    }
    return t.trim()
}

/**
 * 把条件词拆成等号上/下两部分（课本手写规范）。返回 (above, below, reversible)。
 * 数据 cond 常见写法：△ / 点燃 / 浓H₂SO₄,△ / 催化剂,△ / 高温,高压,Fe /
 * 熔融,通电 / 正极。规则：△（加热）单独占等号一侧，其余条件占另一侧；
 * 只有 △ 时写等号上方；逗号统一为顿号，不在方程式后另注汉字。
 */
fun splitCondition(condition: String): Triple<String, String, Boolean> {
    var c = condition.trim().replace(" ", "")
        .replace("，", "、").replace(",", "、").replace("/", "、")
        .trim('、')
    if (c.isEmpty() || c == "常温" || c == "无" || c.endsWith("总反应")) return Triple("", "", false)
    if (c == "微热") return Triple("△", "", false)
    var reversible = false
    if (c.contains("可逆")) {
        reversible = true
        c = c.replace("可逆", "").trim('、', ' ')
        if (c.isEmpty()) return Triple("", "", true)
    }
    if (c == "高温高压催化剂") return Triple("高温、高压", "催化剂", true)
    // 拆分复合条件：加热/△ 归一为 △，其余为上条件
    val parts = c.split('、').map { it.trim() }.filter { it.isNotEmpty() }
        .flatMap { part ->
            when {
                part == "加热" || part == "△" -> listOf("△")
                part.endsWith("加热") && part.length > 2 ->
                    listOf(part.removeSuffix("加热"), "△")
                part.startsWith("加热") && part.length > 2 ->
                    listOf(part.removePrefix("加热"), "△")
                part.contains("△") && part.length > 1 ->
                    listOf(part.replace("△", "").trim('、'), "△")
                        .filter { it.isNotEmpty() }
                else -> listOf(part)
            }
        }
    val above = parts.filter { it != "△" }.distinct().joinToString("、")
    val hasDelta = parts.contains("△")
    return when {
        above.isEmpty() && hasDelta -> Triple("△", "", reversible)
        hasDelta -> Triple(above, "△", reversible)
        else -> Triple(above, "", reversible)
    }
}

/**
 * 防御性兜底：若某条路径仍把结构化 JSON 原文喂进来（如 [{"equation":"…",
 * "cond":"…"}]），只提取 equation/cond 字段值渲染，字段名/引号大括号永不外露。
 * 正常路径已在 Data.kt 结构化解析，此处仅作最后一道闸。
 */
fun extractEquationFromJson(raw: String): Pair<String, String>? {
    val t = raw.trim()
    if (!t.startsWith("[") && !t.startsWith("{")) return null
    if (!t.contains("\"equation\"")) return null
    fun field(name: String): String =
        Regex("\"$name\"\\s*:\\s*\"([^\"]*)\"").find(t)?.groupValues?.get(1)?.trim() ?: ""
    val eq = field("equation")
    if (eq.isBlank()) return null
    return eq to field("cond").ifBlank { field("condition") }
}

/** 解析任意写法方程式；conditionHint 为数据表单独给出的条件（优先）。 */
fun parseEquation(raw: String, conditionHint: String = ""): ParsedEquation {
    var text = raw.trim()
    var condition = conditionHint.trim()
    extractEquationFromJson(text)?.let { (eq, cond) ->
        text = eq
        if (condition.isBlank()) condition = cond
    }
    // 工业数据写法 "CH₄ + H₂O —高温/催化剂→ CO + 3H₂"：箭头内条件提出置于等号上下
    val arrowCond = Regex("—([^—→]{1,24})→").findAll(text).toList()
    if (arrowCond.isNotEmpty()) {
        if (condition.isBlank()) {
            condition = arrowCond.joinToString("、") { it.groupValues[1].trim() }
        }
        text = text.replace(Regex("—[^—→]{1,24}→"), "=")
    }
    var reversible = text.contains('⇌') || text.contains('⇄') || text.contains("↔")
    text = text.replace('→', '=')

    // 写法 b：空格分隔三段，中间段是条件（含汉字或催化剂化学式如 MnO₂ / FeBr₃）
    val tokens = text.split(Regex("\\s+")).filter { it.isNotEmpty() }
    if (!text.contains('=') && !text.contains('⇌') && tokens.size >= 3) {
        // 找中间的条件词（汉字条件或催化剂化学式），其前后分别为反应物/产物
        val condIdx = tokens.indices.firstOrNull { i ->
            i in 1 until tokens.lastIndex && (
                CONDITION_WORDS.any { tokens[i] == it } ||
                    (tokens.size == 3 && (tokens[i].any { it in '一'..'鿿' } ||
                        tokens[i].matches(Regex("[A-Za-z][A-Za-z0-9₀-₉]*"))))
                )
        }
        if (condIdx != null) {
            if (condition.isBlank()) condition = tokens[condIdx]
            text = tokens.take(condIdx).joinToString("") + "=" +
                tokens.drop(condIdx + 1).joinToString("")
        }
    }
    // 条件粘连在等号两侧的汉字（如 "2H₂+O₂点燃=2H₂O"）：等号前尾随汉字提出作条件
    // 两段式尾随注解（如 "NH₄NO₃+H₂O 溶解吸热(物理过程)"）剥离，不当条件
    val twoTokens = text.split(Regex("\\s+")).filter { it.isNotEmpty() }
    if (twoTokens.size == 2 && !text.contains('=') &&
        twoTokens[1].any { it in '一'..'鿿' } && twoTokens[0].any { it.isLetter() }) {
        text = twoTokens[0]
    }
    val eqIndex = text.indexOfFirst { it == '=' || it == '⇌' || it == '⇄' }
    var left: String
    var right: String
    if (eqIndex >= 0) {
        if (text[eqIndex] != '=') reversible = true
        left = text.substring(0, eqIndex)
        right = text.substring(eqIndex + 1)
        // 等号上方若数据写成 "=点燃=" 之类，清理
        right = right.trimStart('=', ' ')
    } else {
        // 无等号也无三段式：整串当反应物侧（不臆造产物）
        left = text
        right = ""
    }
    // 左侧尾随条件词提出（如 "…+O₂点燃"），但保留 (浓) 等括号标注
    if (condition.isBlank()) {
        val trimmedLeft = left.trimEnd()
        for (w in CONDITION_WORDS) {
            if (trimmedLeft.endsWith(w) && trimmedLeft.length > w.length) {
                condition = w
                left = trimmedLeft.removeSuffix(w)
                break
            }
        }
    }
    left = stripTrailingAnnotation(left.replace(" ", ""))
    right = stripTrailingAnnotation(right.replace(" ", ""))
    // 左右两侧内部的 '+' 统一加空格便于断行（不改化学含义）
    left = left.replace("+", " + ")
    right = right.replace("+", " + ")
    val (above, below, revFromCond) = splitCondition(condition)
    return ParsedEquation(
        left = subFormula(left),
        right = subFormula(right),
        conditionAbove = above,
        conditionBelow = below,
        reversible = reversible || revFromCond
    )
}

/** 方程式中出现的物种集合（去计量数/状态标注），用于按化合物匹配反应。 */
fun equationSpecies(equation: String): Set<String> {
    val parsed = parseEquation(equation)
    val all = (parsed.left + "+" + parsed.right)
    return all.split('+').map { term ->
        term.trim()
            .replace(Regex("^[0-9]+"), "")
            .replace(Regex("[↑↓]$"), "")
            .replace(Regex("\\((浓|稀|aq|s|l|g)\\)$"), "")
            .trim()
    }.filter { it.isNotEmpty() }.toSet()
}

/** 等号块：条件在上、双横线（或 ⇌）居中、次要条件在下，宽度随条件自适应。 */
@Composable
private fun EqualsBlock(eq: ParsedEquation, color: Color, fontSize: Float) {
    val condSize = (fontSize * 0.72f).coerceAtLeast(10f)
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = Modifier.padding(horizontal = 4.dp)
    ) {
        // 上条件：始终占位（无条件时留空高），保证多条方程式等号基线对齐、不跳动
        Text(
            eq.conditionAbove.ifBlank { " " },
            color = Palette.Mint, fontSize = condSize.sp, fontWeight = FontWeight.Bold,
            textAlign = TextAlign.Center
        )
        if (eq.reversible) {
            Text(
                "⇌", color = color, fontSize = (fontSize * 1.15f).sp,
                fontWeight = FontWeight.Bold, maxLines = 1,
                modifier = Modifier.widthIn(min = 40.dp), textAlign = TextAlign.Center
            )
        } else {
            // 双横线等号：宽度至少 38dp，条件长时随文字撑宽（Column 取最宽子项）
            Column(Modifier.widthIn(min = 38.dp).padding(vertical = 2.dp)) {
                Box(Modifier.fillMaxWidth().height(1.8.dp).background(color))
                Spacer(Modifier.height(3.5.dp))
                Box(Modifier.fillMaxWidth().height(1.8.dp).background(color))
            }
        }
        if (eq.conditionBelow.isNotBlank()) {
            Text(
                eq.conditionBelow, color = Palette.Mint, fontSize = condSize.sp,
                fontWeight = FontWeight.Bold, textAlign = TextAlign.Center
            )
        }
    }
}

/**
 * 课本规范方程式一行（过长时按 + 号断行，等号块不拆）。
 * modifier 建议 fillMaxWidth；centered 时整体居中。
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun EquationView(
    eq: ParsedEquation,
    modifier: Modifier = Modifier,
    fontSize: Float = 16f,
    color: Color = Palette.TextMain,
    centered: Boolean = false
) {
    // 按 " + " 切词块，断行只发生在 + 处
    val leftTerms = remember(eq.left) { eq.left.split(" + ") }
    val rightTerms = remember(eq.right) { eq.right.split(" + ") }
    FlowRow(
        modifier = modifier,
        horizontalArrangement = if (centered) Arrangement.Center else Arrangement.Start,
        verticalArrangement = Arrangement.Center
    ) {
        leftTerms.forEachIndexed { i, term ->
            if (i > 0) Text(" + ", color = color, fontSize = fontSize.sp,
                fontWeight = FontWeight.SemiBold, maxLines = 1)
            Text(term, color = color, fontSize = fontSize.sp,
                fontWeight = FontWeight.SemiBold, softWrap = true)
        }
        if (eq.right.isNotBlank()) {
            EqualsBlock(eq, color, fontSize)
            rightTerms.forEachIndexed { i, term ->
                if (i > 0) Text(" + ", color = color, fontSize = fontSize.sp,
                    fontWeight = FontWeight.SemiBold, maxLines = 1)
                Text(term, color = color, fontSize = fontSize.sp,
                    fontWeight = FontWeight.SemiBold, softWrap = true)
            }
        }
    }
}

@Composable
fun EquationText(
    raw: String,
    condition: String = "",
    modifier: Modifier = Modifier,
    fontSize: Float = 16f,
    color: Color = Palette.TextMain,
    centered: Boolean = false
) {
    val eq = remember(raw, condition) { parseEquation(raw, condition) }
    EquationView(eq, modifier, fontSize, color, centered)
}

/** 离子方程式同样走等号上条件规范（电荷上标数据已含，不做改写）。 */
@Composable
fun IonicEquationText(
    raw: String,
    modifier: Modifier = Modifier,
    fontSize: Float = 15f
) {
    EquationText(raw, "", modifier, fontSize, Palette.Mint)
}
