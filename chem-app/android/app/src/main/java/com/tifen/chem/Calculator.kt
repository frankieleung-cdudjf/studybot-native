package com.tifen.chem

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

data class CompositionRow(
    val symbol: String, val name: String, val count: Int,
    val atomicMass: Double, val contribution: Double, val fraction: Double
)

sealed interface CalcResult {
    data class Ok(val total: Double, val rows: List<CompositionRow>) : CalcResult
    data class Err(val message: String) : CalcResult
}

/**
 * 化学式解析：支持括号 Ca(OH)2、方括号、结晶水 CuSO4·5H2O（· . • * 均可）。
 * 返回元素 → 原子个数；失败抛 IllegalArgumentException（中文友好信息）。
 */
fun parseFormula(input: String, known: Set<String>): Map<String, Int> {
    val s = input.trim().replace(" ", "")
        .replace('（', '(').replace('）', ')')
        .replace('［', '[').replace('］', ']')
    if (s.isEmpty()) throw IllegalArgumentException("请输入化学式，例如 H2SO4")
    var pos = 0

    fun peek(): Char? = s.getOrNull(pos)

    fun readNumber(): Int {
        val start = pos
        while (pos < s.length && s[pos].isDigit()) pos++
        if (start == pos) return 1
        val n = s.substring(start, pos).toInt()
        if (n <= 0) throw IllegalArgumentException("原子个数不能为 0")
        if (n > 999) throw IllegalArgumentException("数字太大了，请检查化学式")
        return n
    }

    fun parseGroup(end: Char?): MutableMap<String, Int> {
        val acc = mutableMapOf<String, Int>()
        var sawAny = false
        var closed = end == null
        while (true) {
            val ch = peek() ?: break
            when {
                end != null && ch == end -> { pos++; closed = true; break }
                ch == '(' || ch == '[' -> {
                    pos++
                    val inner = parseGroup(if (ch == '(') ')' else ']')
                    val mult = readNumber()
                    inner.forEach { (k, v) -> acc[k] = (acc[k] ?: 0) + v * mult }
                    sawAny = true
                }
                ch == ')' || ch == ']' ->
                    throw IllegalArgumentException("括号不配对，多了「$ch」")
                ch == '·' || ch == '.' || ch == '•' || ch == '*' -> {
                    if (end != null) throw IllegalArgumentException("结晶水符号「·」不能写在括号里")
                    break
                }
                ch.isUpperCase() -> {
                    pos++
                    var symbol = ch.toString()
                    val next = peek()
                    if (next != null && next.isLowerCase()) {
                        // 优先两位符号（如 Cl），不认识再退回一位
                        if ((symbol + next) in known) {
                            symbol += next; pos++
                        } else if (symbol !in known) {
                            throw IllegalArgumentException("不认识的元素符号「${symbol + next}」，请检查大小写")
                        }
                    }
                    if (symbol !in known) {
                        throw IllegalArgumentException("不认识的元素符号「$symbol」，请检查大小写（如 Cl、Na）")
                    }
                    val count = readNumber()
                    acc[symbol] = (acc[symbol] ?: 0) + count
                    sawAny = true
                }
                ch.isLowerCase() ->
                    throw IllegalArgumentException("元素符号首字母要大写，如「$ch」应写作大写开头")
                ch.isDigit() ->
                    throw IllegalArgumentException("数字「$ch」位置不对，应写在元素或括号后面")
                else ->
                    throw IllegalArgumentException("无法识别的字符「$ch」")
            }
        }
        if (!closed) throw IllegalArgumentException("括号没有闭合，缺少「$end」")
        if (!sawAny) throw IllegalArgumentException("化学式不完整，请检查")
        return acc
    }

    // 结晶水：主式 · nH2O，可多段
    val total = mutableMapOf<String, Int>()
    var first = true
    while (pos < s.length) {
        if (!first) {
            val dot = peek()
            if (dot == '·' || dot == '.' || dot == '•' || dot == '*') pos++
            else throw IllegalArgumentException("无法识别的字符「$dot」")
            if (pos >= s.length) throw IllegalArgumentException("结晶水符号后缺少化学式，如 CuSO4·5H2O")
        }
        // 每段可带系数（结晶水段的 5H2O；主式一般不带，带了也按倍数算）
        val coef = if (peek()?.isDigit() == true) readNumber() else 1
        val part = parseGroup(null)
        part.forEach { (k, v) -> total[k] = (total[k] ?: 0) + v * coef }
        first = false
    }
    if (total.isEmpty()) throw IllegalArgumentException("请输入化学式，例如 H2SO4")
    return total
}

fun calculateMolarMass(input: String): CalcResult {
    val masses = ChemData.elementMasses()
    val names = ChemData.elementNames()
    return try {
        val counts = parseFormula(input, masses.keys)
        val total = counts.entries.sumOf { (sym, n) -> masses.getValue(sym) * n }
        val rows = counts.entries.map { (sym, n) ->
            val contribution = masses.getValue(sym) * n
            CompositionRow(sym, names[sym] ?: "", n, masses.getValue(sym),
                contribution, if (total > 0) contribution / total else 0.0)
        }.sortedByDescending { it.contribution }
        CalcResult.Ok(total, rows)
    } catch (e: IllegalArgumentException) {
        CalcResult.Err(e.message ?: "化学式有误，请检查")
    }
}

@Composable
fun MolarCalculatorScreen() {
    var input by remember { mutableStateOf("CuSO4·5H2O") }
    val result = remember(input) {
        if (input.isBlank()) null else calculateMolarMass(input)
    }
    val examples = listOf("H2O", "H2SO4", "Ca(OH)2", "CuSO4·5H2O", "NH4NO3", "Fe2(SO4)3", "C6H12O6", "Na2CO3·10H2O")

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        item { ScreenHeader("摩尔质量计算", "支持括号与结晶水，如 Ca(OH)2、CuSO4·5H2O") }
        item {
            Column {
                Row(
                    Modifier.fillMaxWidth().clip(RoundedCornerShape(22.dp))
                        .background(Palette.Surface2).padding(horizontal = 18.dp, vertical = 6.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Box(Modifier.weight(1f).padding(vertical = 14.dp)) {
                        if (input.isEmpty()) {
                            Text("输入化学式，如 H2SO4", color = Palette.Faint, fontSize = 18.sp)
                        }
                        BasicTextField(
                            value = input,
                            onValueChange = { input = it },
                            singleLine = true,
                            textStyle = TextStyle(color = Palette.TextMain, fontSize = 20.sp,
                                fontWeight = FontWeight.Bold),
                            cursorBrush = SolidColor(Palette.Teal),
                            modifier = Modifier.fillMaxWidth()
                        )
                    }
                    if (input.isNotBlank()) {
                        Text(subFormula(input.trim()), color = Palette.Mint,
                            fontSize = 17.sp, fontWeight = FontWeight.Bold)
                    }
                }
                Spacer(Modifier.height(12.dp))
                CategoryCapsules(examples, input, { input = it })
            }
        }
        item {
            AnimatedVisibility(
                visible = result is CalcResult.Err,
                enter = expandVertically(spring(stiffness = 300f)) + fadeIn()
            ) {
                val msg = (result as? CalcResult.Err)?.message ?: ""
                Box(
                    Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp))
                        .background(Palette.Red.copy(alpha = 0.14f)).padding(16.dp)
                ) {
                    Text("⚠ $msg", color = Palette.Red, fontSize = 15.sp, lineHeight = 22.sp)
                }
            }
        }
        if (result is CalcResult.Ok) {
            item {
                PressableCard(onClick = {}, corner = 26, brush = Palette.HeroGradient,
                    contentPadding = PaddingValues(22.dp)) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally,
                        modifier = Modifier.fillMaxWidth()) {
                        Text("${subFormula(input.trim())} 的摩尔质量",
                            color = Color.White.copy(alpha = 0.9f), fontSize = 14.sp)
                        Spacer(Modifier.height(6.dp))
                        Text("${trimNum(result.total)} g·mol⁻¹", color = Color.White,
                            fontSize = 36.sp, fontWeight = FontWeight.ExtraBold)
                        Text("相对分子质量 Mr = ${trimNum(result.total)}",
                            color = Color.White.copy(alpha = 0.85f), fontSize = 13.sp)
                    }
                }
            }
            item { SectionTitle("元素组成与质量分数") }
            item {
                PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
                        result.rows.forEach { row -> CompositionBar(row) }
                    }
                }
            }
            item {
                Text("相对原子质量取常用近似值，与课本附录一致；结晶水用「·」连接。",
                    color = Palette.Faint, fontSize = 12.sp)
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}

@Composable
private fun CompositionBar(row: CompositionRow) {
    val animated by animateFloatAsState(
        targetValue = row.fraction.toFloat(),
        animationSpec = spring(dampingRatio = 0.9f, stiffness = 120f),
        label = "fractionBar"
    )
    Column {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(
                Modifier.size(42.dp).clip(CircleShape)
                    .background(Palette.Teal.copy(alpha = 0.16f)),
                contentAlignment = Alignment.Center
            ) {
                Text(row.symbol, color = Palette.Mint, fontSize = 15.sp, fontWeight = FontWeight.ExtraBold)
            }
            Spacer(Modifier.size(12.dp))
            Column(Modifier.weight(1f)) {
                Text(
                    "${row.name.ifBlank { row.symbol }} × ${row.count}",
                    color = Palette.TextMain, fontSize = 15.sp, fontWeight = FontWeight.Bold
                )
                Text(
                    "${trimNum(row.atomicMass)} × ${row.count} = ${trimNum(row.contribution)}",
                    color = Palette.Faint, fontSize = 12.sp
                )
            }
            Text(
                String.format("%.2f%%", row.fraction * 100),
                color = Palette.Teal, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold
            )
        }
        Spacer(Modifier.height(8.dp))
        Box(
            Modifier.fillMaxWidth().height(8.dp).clip(CircleShape)
                .background(Palette.Surface2)
        ) {
            Box(
                Modifier.fillMaxWidth(animated.coerceIn(0f, 1f)).height(8.dp)
                    .clip(CircleShape).background(Palette.HeroGradient)
            )
        }
    }
}
