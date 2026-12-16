package com.tifen.chem

import java.util.Locale
import kotlin.math.abs
import kotlin.math.floor
import kotlin.math.log10
import kotlin.math.pow
import kotlin.math.sqrt

/**
 * 计算工具箱引擎（纯逻辑，无 UI）：方程式配平/离子检查、pH、浓度/稀释、
 * 平衡常数/转化率、溶解度/沉淀、滴定、气体摩尔体积、氧化还原电子转移。
 * 与 iOS 端 ChemCalculators.swift 同算法、同口径。所有错误均为中文友好提示。
 */

data class CalcOutcome(
    val headline: String,
    val subheadline: String,
    val steps: List<String>,
    val warnings: List<String> = emptyList()
)

class CalcFailure(message: String) : Exception(message)

object ChemCalc {

    // MARK: 数字格式化与解析

    private val superscripts = mapOf(
        '0' to '⁰', '1' to '¹', '2' to '²', '3' to '³', '4' to '⁴',
        '5' to '⁵', '6' to '⁶', '7' to '⁷', '8' to '⁸', '9' to '⁹', '-' to '⁻'
    )

    /** 通用格式化：常规量级 4 位有效数字，极大/极小用 ×10ⁿ 科学计数。 */
    fun fmt(v: Double): String {
        if (v == 0.0) return "0"
        val a = abs(v)
        if (a >= 100_000 || a < 0.001) {
            val exp = floor(log10(a)).toInt()
            var mantissa = v / 10.0.pow(exp)
            if (abs(mantissa) >= 9.995) {
                mantissa /= 10
                return sci(mantissa, exp + 1)
            }
            return sci(mantissa, exp)
        }
        var s = String.format(Locale.US, "%.4g", v)
        if (s.contains("e")) s = String.format(Locale.US, "%.4f", v)
        if (s.contains(".")) s = s.trimEnd('0').trimEnd('.')
        return s
    }

    private fun sci(mantissa: Double, exp: Int): String {
        var m = String.format(Locale.US, "%.2f", mantissa)
        while (m.endsWith("0")) m = m.dropLast(1)
        if (m.endsWith(".")) m = m.dropLast(1)
        val e = exp.toString().map { superscripts[it] ?: it }.joinToString("")
        return "$m×10$e"
    }

    fun fixed(v: Double, digits: Int = 2): String =
        String.format(Locale.US, "%.${digits}f", v)

    /** 解析用户输入：支持 1.8e-5、1.8×10^-5、1.8×10⁻⁵、全角数字。 */
    fun parseNum(raw: String, field: String): Double {
        val fullWidth = mapOf(
            '０' to '0', '１' to '1', '２' to '2', '３' to '3', '４' to '4',
            '５' to '5', '６' to '6', '７' to '7', '８' to '8', '９' to '9',
            '．' to '.', '－' to '-', '＋' to '+', '，' to '.',
            '⁻' to '-', '⁰' to '0', '¹' to '1', '²' to '2', '³' to '3', '⁴' to '4',
            '⁵' to '5', '⁶' to '6', '⁷' to '7', '⁸' to '8', '⁹' to '9'
        )
        var s = raw.trim().map { fullWidth[it] ?: it }.joinToString("")
        s = s.replace(" ", "")
        for (marker in listOf("×10^", "x10^", "X10^", "*10^", "×10", "x10", "*10")) {
            s = s.replace(marker, "e")
        }
        s = s.replace("^", "")
        val value = s.toDoubleOrNull()
        if (s.isEmpty() || value == null || !value.isFinite()) {
            throw CalcFailure("「$field」不是有效数字，请填如 0.10、25 或 1.8e-5 这样的数。")
        }
        return value
    }

    fun req(v: Map<String, String>, key: String, field: String): Double {
        val raw = (v[key] ?: "").trim()
        if (raw.isEmpty()) throw CalcFailure("请填写「$field」，这一项不能空着。")
        return parseNum(raw, field)
    }

    fun pos(v: Map<String, String>, key: String, field: String): Double {
        val value = req(v, key, field)
        if (value <= 0) {
            throw CalcFailure("「$field」必须大于 0，填 ${fmt(value)} 算不下去，检查一下单位或数值。")
        }
        return value
    }

    fun opt(v: Map<String, String>, key: String, field: String): Double? {
        val raw = (v[key] ?: "").trim()
        if (raw.isEmpty()) return null
        return parseNum(raw, field)
    }

    fun gcd(a: Int, b: Int): Int {
        var x = abs(a); var y = abs(b)
        while (y != 0) { val t = x % y; x = y; y = t }
        return maxOf(x, 1)
    }

    fun lcm(a: Int, b: Int): Int = a / gcd(a, b) * b

    // MARK: 1. 方程式配平 / 离子方程式检查

    data class Species(
        val display: String,
        val inputCoeff: Int,
        val atoms: Map<String, Int>,
        val charge: Int
    )

    fun balance(input: String, ionCheck: Boolean, known: Set<String>): CalcOutcome {
        val (left, right, reversible) = parseEquation(input, known)
        val arrow = if (reversible) "⇌" else "="
        if (ionCheck) return checkIonic(left, right, arrow)
        val species = left + right
        val elements = orderedElements(species)
        val hasCharge = species.any { it.charge != 0 }
        val rows = elements.map { el ->
            species.mapIndexed { i, sp ->
                Fraction((if (i < left.size) 1 else -1) * (sp.atoms[el] ?: 0))
            }.toMutableList()
        }.toMutableList()
        if (hasCharge) {
            rows.add(species.mapIndexed { i, sp ->
                Fraction((if (i < left.size) 1 else -1) * sp.charge)
            }.toMutableList())
        }
        val solution = nullspace(rows, species.size)
        var coeffs = solution.map { it.num }
        val g = coeffs.fold(0) { acc, c -> gcd(acc, c) }
        if (g > 1) coeffs = coeffs.map { it / g }

        val leftText = coeffs.take(left.size).zip(left)
            .joinToString(" + ") { (c, sp) -> coeffText(c, sp.display) }
        val rightText = coeffs.drop(left.size).zip(right)
            .joinToString(" + ") { (c, sp) -> coeffText(c, sp.display) }
        val equation = "$leftText $arrow $rightText"

        val letters = species.indices.map { ('a' + it % 26).toString() }
        val steps = mutableListOf<String>()
        steps.add("设系数：" + letters.zip(species).joinToString(" + ") { (l, sp) -> "$l·${sp.display}" } + "（左右按原顺序）。")
        for (el in elements) {
            fun sideText(letterPart: List<String>, part: List<Species>): String =
                letterPart.zip(part).filter { (_, sp) -> (sp.atoms[el] ?: 0) > 0 }
                    .joinToString(" + ") { (l, sp) ->
                        val n = sp.atoms[el] ?: 0
                        if (n == 1) l else "$n$l"
                    }
            val l = sideText(letters.take(left.size), left)
            val r = sideText(letters.drop(left.size), right)
            steps.add("$el 原子守恒：${l.ifEmpty { "0" }} = ${r.ifEmpty { "0" }}")
        }
        if (hasCharge) steps.add("电荷守恒：左边总电荷 = 右边总电荷（离子方程式必须同时满足）。")
        steps.add("解得最小整数比 ${letters.joinToString(" : ")} = ${coeffs.joinToString(" : ")}。")
        for (el in elements) {
            val l = coeffs.take(left.size).zip(left).sumOf { (c, sp) -> c * (sp.atoms[el] ?: 0) }
            val r = coeffs.drop(left.size).zip(right).sumOf { (c, sp) -> c * (sp.atoms[el] ?: 0) }
            steps.add("验算 $el：左边 $l 个 = 右边 $r 个 ✓")
        }
        val already = coeffs.zip(species).all { (c, sp) -> c == sp.inputCoeff }
        return CalcOutcome(
            headline = equation,
            subheadline = if (already) "你写的系数已经配平 ✓" else "配平完成（系数已化为最简整数比）",
            steps = steps,
            warnings = if (hasCharge) listOf("含离子时已同时按电荷守恒配平；写离子方程式别忘了查「拆与不拆」。") else emptyList()
        )
    }

    private fun coeffText(coeff: Int, display: String): String =
        if (coeff == 1) display else "$coeff$display"

    private fun checkIonic(left: List<Species>, right: List<Species>, arrow: String): CalcOutcome {
        val elements = orderedElements(left + right)
        val steps = mutableListOf<String>()
        val problems = mutableListOf<String>()
        for (el in elements) {
            val l = left.sumOf { it.inputCoeff * (it.atoms[el] ?: 0) }
            val r = right.sumOf { it.inputCoeff * (it.atoms[el] ?: 0) }
            if (l == r) {
                steps.add("$el 原子：左边 $l 个 = 右边 $r 个 ✓")
            } else {
                steps.add("$el 原子：左边 $l 个 ≠ 右边 $r 个 ✗（差 ${abs(l - r)} 个）")
                problems.add("$el 原子不守恒")
            }
        }
        val chargeL = left.sumOf { it.inputCoeff * it.charge }
        val chargeR = right.sumOf { it.inputCoeff * it.charge }
        if (chargeL == chargeR) {
            steps.add("电荷：左边总电荷 ${signed(chargeL)} = 右边 ${signed(chargeR)} ✓")
        } else {
            steps.add("电荷：左边总电荷 ${signed(chargeL)} ≠ 右边 ${signed(chargeR)} ✗")
            problems.add("电荷不守恒")
        }
        val leftIons = left.filter { it.charge != 0 }.map { it.display }.toSet()
        val rightIons = right.filter { it.charge != 0 }.map { it.display }.toSet()
        val warnings = leftIons.intersect(rightIons).sorted()
            .map { "两边都有 $it，是旁观离子，离子方程式里应约去。" }
        val keepMolecular = mapOf(
            "CH3COOH" to "弱酸", "NH3·H2O" to "弱碱", "H2O" to "弱电解质",
            "BaSO4" to "难溶盐", "CaCO3" to "难溶盐", "AgCl" to "难溶盐",
            "BaCO3" to "难溶盐", "Mg(OH)2" to "难溶碱", "Fe(OH)3" to "难溶碱",
            "Cu(OH)2" to "难溶碱", "CO2" to "气体氧化物", "SO2" to "气体氧化物"
        )
        for (sp in left + right) {
            if (sp.charge == 0) {
                keepMolecular[sp.display]?.let { kind ->
                    steps.add("「拆与不拆」：${sp.display} 是$kind，保留化学式、不拆成离子 ✓")
                }
            }
        }
        val equation = left.joinToString(" + ") { coeffText(it.inputCoeff, it.display) } +
            " $arrow " + right.joinToString(" + ") { coeffText(it.inputCoeff, it.display) }
        return if (problems.isEmpty()) {
            CalcOutcome("✓ 原子与电荷均守恒", equation, steps, warnings)
        } else {
            CalcOutcome("✗ " + problems.joinToString("、"),
                "$equation —— 切到「配平」可自动求正确系数", steps, warnings)
        }
    }

    private fun signed(v: Int): String = if (v > 0) "+$v" else "$v"

    private fun orderedElements(species: List<Species>): List<String> {
        val seen = mutableListOf<String>()
        for (sp in species) {
            for (el in sp.atoms.keys.sorted()) if (el !in seen) seen.add(el)
        }
        return seen
    }

    fun parseEquation(input: String, known: Set<String>): Triple<List<Species>, List<Species>, Boolean> {
        var s = input.trim()
        if (s.isEmpty()) {
            throw CalcFailure("先输入方程式，如 Fe + O2 = Fe3O4，或离子式 Ba2+ + SO4^2- = BaSO4。")
        }
        val reversible = s.contains("⇌") || s.contains("<=>") || s.contains("<->")
        for (arrow in listOf("<=>", "<->", "->", "→", "⟶", "⇌", "＝")) {
            s = s.replace(arrow, "=")
        }
        val sides = s.split("=")
        if (sides.size != 2) {
            throw CalcFailure("方程式要用一个 =（或 →、⇌）分隔反应物和生成物，如 H2 + O2 = H2O。")
        }
        val left = splitSpecies(sides[0], known)
        val right = splitSpecies(sides[1], known)
        if (left.isEmpty() || right.isEmpty()) {
            throw CalcFailure("等号两边都要有物质，检查一下是不是漏写了。")
        }
        return Triple(left, right, reversible)
    }

    private fun splitSpecies(side: String, known: Set<String>): List<Species> {
        val trimmed = side.trim()
        val tokens: List<String> = when {
            trimmed.contains(" + ") -> trimmed.split(" + ")
            trimmed.contains("^") && trimmed.contains("+") ->
                throw CalcFailure("离子方程式请在物质之间的 + 两边加空格，如 Ba2+ + SO4^2-，免得和电荷的 + 混淆。")
            else -> trimmed.split("+")
        }
        return tokens.map { parseSpecies(it, known) }
    }

    private fun parseSpecies(token: String, known: Set<String>): Species {
        var t = token.trim()
        for (suffix in listOf("(aq)", "(s)", "(l)", "(g)", "（aq）", "（s）", "（l）", "（g）", "↑", "↓")) {
            if (t.endsWith(suffix)) t = t.dropLast(suffix.length)
        }
        t = t.trim()
        if (t.isEmpty()) throw CalcFailure("有一个物质是空的，检查 + 号两边是不是漏写了化学式。")
        var coeff = 1
        var rest = t
        val digits = t.takeWhile { it.isDigit() }
        if (digits.isNotEmpty() && digits.length < t.length) {
            coeff = digits.toIntOrNull() ?: 1
            if (coeff <= 0) throw CalcFailure("系数不能是 0，不写的系数默认就是 1。")
            rest = t.drop(digits.length)
        }
        if (rest == "e-" || rest == "e^-" || rest == "e") {
            return Species("e-", coeff, emptyMap(), -1)
        }
        var formula = rest
        var charge = 0
        val caret = rest.indexOf('^')
        if (caret >= 0) {
            formula = rest.substring(0, caret)
            charge = parseCharge(rest.substring(caret + 1), t)
        } else if (rest.endsWith("+") || rest.endsWith("-")) {
            val sign = if (rest.endsWith("+")) 1 else -1
            val body = rest.dropLast(1)
            val last = body.lastOrNull()
            if (last != null && last.isDigit()) {
                val head = body.dropLast(1)
                val isSingleElement = (head.length == 1 && head[0].isUpperCase()) ||
                    (head.length == 2 && head[0].isUpperCase() && head[1].isLowerCase())
                if (isSingleElement && (known.isEmpty() || head in known)) {
                    formula = head
                    charge = sign * (last.digitToIntOrNull() ?: 1)
                } else {
                    formula = body
                    charge = sign
                }
            } else {
                formula = body
                charge = sign
            }
        }
        val atoms = parseAtoms(formula, known)
        val display = if (charge == 0) formula else rest
        return Species(display, coeff, atoms, charge)
    }

    private fun parseCharge(tail: String, token: String): Int {
        if (!tail.endsWith("+") && !tail.endsWith("-")) {
            throw CalcFailure("「$token」的电荷写法不对，应写成 SO4^2-、NH4^+ 这样（数字在 ^ 后、正负号在最后）。")
        }
        val sign = if (tail.endsWith("+")) 1 else -1
        val numPart = tail.dropLast(1)
        if (numPart.isEmpty()) return sign
        val n = numPart.toIntOrNull()
        if (n == null || n <= 0 || n > 8) {
            throw CalcFailure("「$token」的电荷数看不懂，离子电荷一般是 1~4，如 Fe3+、SO4^2-。")
        }
        return sign * n
    }

    /** 化学式 → 原子计数（括号、结晶水 ·、方括号）。 */
    fun parseAtoms(formula: String, known: Set<String>): Map<String, Int> {
        val normalized = normalizeFormula(formula)
        if (normalized.isEmpty()) throw CalcFailure("化学式是空的，检查一下。")
        val scanner = AtomScanner(normalized.toList(), known)
        val counts = scanner.parseTop()
        if (!scanner.atEnd) {
            throw CalcFailure("化学式「$formula」里有看不懂的字符「${scanner.peek() ?: ' '}」，只能写元素符号、数字、括号和结晶水的「·」。")
        }
        if (counts.isEmpty()) throw CalcFailure("化学式「$formula」不完整，检查一下。")
        return counts
    }

    private fun normalizeFormula(raw: String): String {
        val subs = mapOf(
            '₀' to '0', '₁' to '1', '₂' to '2', '₃' to '3', '₄' to '4',
            '₅' to '5', '₆' to '6', '₇' to '7', '₈' to '8', '₉' to '9',
            '（' to '(', '）' to ')', '［' to '[', '］' to ']',
            '•' to '·', '・' to '·', '．' to '·'
        )
        return raw.trim().filter { it != ' ' && it != '\t' }
            .map { subs[it] ?: it }.joinToString("")
    }

    private class AtomScanner(val chars: List<Char>, val known: Set<String>) {
        var pos = 0
        val atEnd: Boolean get() = pos >= chars.size
        fun peek(): Char? = chars.getOrNull(pos)

        fun parseTop(): MutableMap<String, Int> {
            val total = mutableMapOf<String, Int>()
            var first = true
            while (!atEnd) {
                val ch = peek()
                if (ch == ')' || ch == ']') break
                if (ch == '·' || ch == '.') {
                    if (first) throw CalcFailure("结晶水的「·」不能写在化学式开头。")
                    pos++
                    if (atEnd) throw CalcFailure("结晶水符号后缺少化学式，如 CuSO4·5H2O。")
                    merge(total, parseSegment(), 1)
                    continue
                }
                merge(total, parseSegment(), 1)
                first = false
            }
            return total
        }

        fun parseSegment(): MutableMap<String, Int> {
            val coefficient = parseCount() ?: 1
            val total = mutableMapOf<String, Int>()
            var units = 0
            while (true) {
                val ch = peek() ?: break
                if (ch == ')' || ch == ']' || ch == '·' || ch == '.') break
                merge(total, parseUnit(), 1)
                units++
            }
            if (units == 0) {
                throw CalcFailure("化学式不完整，「${peek()?.toString() ?: "结尾"}」处少了元素符号。")
            }
            if (coefficient != 1) {
                for (k in total.keys) total[k] = total.getValue(k) * coefficient
            }
            return total
        }

        fun parseUnit(): Map<String, Int> {
            val ch = peek() ?: throw CalcFailure("化学式在结尾处不完整。")
            if (ch == '(' || ch == '[') {
                val close = if (ch == '(') ')' else ']'
                pos++
                val inner = parseTop()
                if (peek() != close) throw CalcFailure("括号没有配对，检查 ( ) 或 [ ] 是否成对。")
                if (inner.isEmpty()) throw CalcFailure("括号里是空的，检查化学式。")
                pos++
                val times = parseCount() ?: 1
                val out = mutableMapOf<String, Int>()
                merge(out, inner, times)
                return out
            }
            if (!ch.isLetter() || !ch.isUpperCase()) {
                throw CalcFailure("元素符号首字母要大写，「$ch」这里写错了（如 Na、Cl、Fe）。")
            }
            var symbol = ch.toString()
            pos++
            val next = peek()
            if (next != null && next.isLetter() && next.isLowerCase()) {
                if (known.isEmpty() || (symbol + next) in known) {
                    symbol += next
                    pos++
                } else if (symbol !in known) {
                    throw CalcFailure("不认识元素符号「$symbol$next」，检查大小写：首字母大写、第二个字母小写。")
                }
            }
            if (known.isNotEmpty() && symbol !in known) {
                throw CalcFailure("不认识元素符号「$symbol」，检查一下是不是写错了。")
            }
            val count = parseCount() ?: 1
            return mapOf(symbol to count)
        }

        fun parseCount(): Int? {
            val start = pos
            while (pos < chars.size && chars[pos].isDigit()) pos++
            if (start == pos) return null
            val digits = chars.subList(start, pos).joinToString("")
            val value = digits.toIntOrNull()
            if (value == null || value <= 0 || value > 999) {
                throw CalcFailure("下标「$digits」不对，下标是正整数、不写默认 1。")
            }
            return value
        }

        fun merge(into: MutableMap<String, Int>, from: Map<String, Int>, times: Int) {
            for ((k, v) in from) into[k] = (into[k] ?: 0) + v * times
        }
    }

    // MARK: 有理数与零空间（精确配平，不用浮点凑数）

    class Fraction(n: Int, d: Int = 1) {
        val num: Int
        val den: Int
        init {
            if (n == 0) {
                num = 0; den = 1
            } else {
                var nn = n; var dd = d
                if (dd < 0) { nn = -nn; dd = -dd }
                val g = ChemCalc.gcd(nn, dd)
                num = nn / g
                den = dd / g
            }
        }
        val isZero: Boolean get() = num == 0
        operator fun plus(other: Fraction) = Fraction(num * other.den + other.num * den, den * other.den)
        operator fun minus(other: Fraction) = Fraction(num * other.den - other.num * den, den * other.den)
        operator fun times(other: Fraction) = Fraction(num * other.num, den * other.den)
        operator fun div(other: Fraction) = Fraction(num * other.den, den * other.num)
        operator fun unaryMinus() = Fraction(-num, den)
    }

    /** 解齐次方程组，返回化为整数的唯一（差常数倍）解。 */
    private fun nullspace(input: List<MutableList<Fraction>>, cols: Int): List<Fraction> {
        val a = input.map { it.toMutableList() }.toMutableList()
        val pivotCols = mutableListOf<Int>()
        var r = 0
        for (c in 0 until cols) {
            if (r >= a.size) break
            val pivot = (r until a.size).firstOrNull { !a[it][c].isZero } ?: continue
            val tmp = a[r]; a[r] = a[pivot]; a[pivot] = tmp
            val pivotValue = a[r][c]
            for (j in 0 until cols) a[r][j] = a[r][j] / pivotValue
            for (i in a.indices) {
                if (i != r && !a[i][c].isZero) {
                    val factor = a[i][c]
                    for (j in 0 until cols) a[i][j] = a[i][j] - factor * a[r][j]
                }
            }
            pivotCols.add(c)
            r++
        }
        val freeCols = (0 until cols).filter { it !in pivotCols }
        if (freeCols.isEmpty()) {
            throw CalcFailure("这组物质配不平：左右元素种类或个数对不上。检查有没有写错化学式、漏写生成物（如 H2O、CO2）。")
        }
        if (freeCols.size > 1) {
            throw CalcFailure("这个方程式有无穷多组系数（欠定），多半混入了不参加反应的物质，或其实是两个反应叠在一起。删掉无关物质再试。")
        }
        val free = freeCols[0]
        val solution = MutableList(cols) { Fraction(0) }
        solution[free] = Fraction(1)
        for ((row, col) in pivotCols.withIndex()) {
            solution[col] = -a[row][free]
        }
        if (solution.any { it.num <= 0 }) {
            throw CalcFailure("解出的系数有负数或 0，说明有物质写反了边、或多写了不参加反应的物质。检查反应物/生成物有没有放错。")
        }
        val scale = solution.fold(1) { acc, fr -> lcm(acc, fr.den) }
        return solution.map { Fraction(it.num * scale / it.den) }
    }
}

// MARK: 2~8. 数值型计算器

private fun ChemCalc.phOutcome(
    cH: Double, steps: List<String>, warnings: List<String> = emptyList()
): CalcOutcome {
    val ph = -log10(cH)
    val cOH = 1e-14 / cH
    val nature = when {
        ph < 6.95 -> "酸性"
        ph > 7.05 -> "碱性"
        else -> "接近中性"
    }
    val all = steps + listOf(
        "pH = -lg c(H+) = -lg(${fmt(cH)}) = ${fixed(ph)}",
        "25℃ 时 Kw = c(H+)·c(OH-) = 1.0×10^-14，故 c(OH-) = ${fmt(cOH)} mol·L⁻¹，pOH = ${fixed(14 - ph)}。"
    )
    return CalcOutcome(
        headline = "pH = ${fixed(ph)}",
        subheadline = "$nature · c(H+) = ${fmt(cH)} mol·L⁻¹ · c(OH-) = ${fmt(cOH)} mol·L⁻¹",
        steps = all, warnings = warnings
    )
}

/** mode: 0 强酸 1 强碱 2 弱酸 3 弱碱 4 已知 pH 5 强酸强碱混合 */
fun ChemCalc.ph(mode: Int, v: Map<String, String>): CalcOutcome {
    return when (mode) {
        0, 1 -> {
            val c = pos(v, "c", if (mode == 0) "酸的浓度" else "碱的浓度")
            val n = pos(v, "n", if (mode == 0) "每分子电离出的 H+ 个数" else "每分子电离出的 OH- 个数")
            if (n != floor(n) || n > 4) {
                throw CalcFailure("「电离个数」应是 1~4 的整数：一元酸/碱填 1，H2SO4、Ca(OH)2 填 2。")
            }
            val ion = c * n
            val x = (ion + sqrt(ion * ion + 4e-14)) / 2
            val steps = mutableListOf(
                if (mode == 0) "强酸完全电离：c(H+) = ${fmt(n)} × ${fmt(c)} mol·L⁻¹ = ${fmt(ion)} mol·L⁻¹。"
                else "强碱完全电离：c(OH-) = ${fmt(n)} × ${fmt(c)} mol·L⁻¹ = ${fmt(ion)} mol·L⁻¹。"
            )
            val warnings = mutableListOf<String>()
            if (ion < 1e-6) {
                steps.add("浓度极稀，不能忽略水的电离：由 c(H+)·c(OH-) = Kw 解得实际离子浓度 ${fmt(x)} mol·L⁻¹。")
                warnings.add("酸再稀 pH 也不会超过 7（碱再稀不会低于 7），这是高考常设的陷阱。")
            }
            if (mode == 0) {
                phOutcome(x, steps, warnings)
            } else {
                steps.add("c(H+) = Kw / c(OH-) = 1.0×10^-14 / ${fmt(x)} = ${fmt(1e-14 / x)} mol·L⁻¹。")
                phOutcome(1e-14 / x, steps, warnings)
            }
        }
        2, 3 -> {
            val c = pos(v, "c", if (mode == 2) "弱酸浓度" else "弱碱浓度")
            val k = pos(v, "k", if (mode == 2) "电离常数 Ka" else "电离常数 Kb")
            if (k >= 1) {
                throw CalcFailure("Ka/Kb 一般远小于 1（如醋酸 1.8e-5），你填的 ${fmt(k)} 太大了，检查科学计数写法。")
            }
            val x = (-k + sqrt(k * k + 4 * k * c)) / 2
            val approx = sqrt(k * c)
            val alpha = x / c * 100
            val steps = mutableListOf(
                if (mode == 2) "设电离出的 c(H+) = x mol·L⁻¹，则 Ka = x²/(c-x)。"
                else "设电离出的 c(OH-) = x mol·L⁻¹，则 Kb = x²/(c-x)。",
                "代入 ${if (mode == 2) "Ka" else "Kb"} = ${fmt(k)}、c = ${fmt(c)} mol·L⁻¹，解得 x = ${fmt(x)} mol·L⁻¹。",
                "电离度 α = x/c × 100% = ${fixed(alpha)}%（浓度越稀，电离度越大）。"
            )
            val warnings = mutableListOf<String>()
            if (c / k >= 400) {
                steps.add("c/K = ${fmt(c / k)} ≥ 400，可用近似式 x ≈ √(K·c) = ${fmt(approx)} mol·L⁻¹，与精确解一致。")
            } else {
                warnings.add("c/K < 400，近似式 √(K·c) 误差偏大，这里用的是精确解，考试注意判断条件。")
            }
            if (mode == 2) {
                phOutcome(x, steps, warnings)
            } else {
                steps.add("c(H+) = Kw / c(OH-) = ${fmt(1e-14 / x)} mol·L⁻¹。")
                phOutcome(1e-14 / x, steps, warnings)
            }
        }
        4 -> {
            val ph = req(v, "ph", "pH")
            if (ph < -1 || ph > 15) {
                throw CalcFailure("pH 一般在 0~14 之间，你填的 ${fmt(ph)} 超出常用范围，检查一下。")
            }
            val cH = 10.0.pow(-ph)
            phOutcome(cH, listOf(
                "c(H+) = 10^-pH = 10^-${fmt(ph)} = ${fmt(cH)} mol·L⁻¹。",
                "pH 每减小 1，c(H+) 增大到原来的 10 倍；pH 相差 2，就是 100 倍。"
            ))
        }
        else -> {
            val ca = pos(v, "ca", "强酸浓度")
            val va = pos(v, "va", "强酸体积")
            val cb = pos(v, "cb", "强碱浓度")
            val vb = pos(v, "vb", "强碱体积")
            val nH = ca * va / 1000
            val nOH = cb * vb / 1000
            val totalV = (va + vb) / 1000
            val steps = mutableListOf(
                "n(H+) = ${fmt(ca)} mol·L⁻¹ × ${fmt(va)} mL = ${fmt(nH)} mol；n(OH-) = ${fmt(cb)} mol·L⁻¹ × ${fmt(vb)} mL = ${fmt(nOH)} mol。",
                "先中和：H+ + OH- = H2O，混合后总体积 ${fmt(va + vb)} mL。"
            )
            val warning = listOf("混合 pH 不能把两个 pH 直接平均，必须先算物质的量、再除以总体积。")
            when {
                abs(nH - nOH) < 1e-12 -> {
                    steps.add("n(H+) = n(OH-)，恰好完全中和。")
                    phOutcome(1e-7, steps)
                }
                nH > nOH -> {
                    val cH = (nH - nOH) / totalV
                    steps.add("酸过量：剩余 c(H+) = (${fmt(nH)} - ${fmt(nOH)}) mol / ${fmt(totalV)} L = ${fmt(cH)} mol·L⁻¹。")
                    phOutcome(cH, steps, warning)
                }
                else -> {
                    val cOH = (nOH - nH) / totalV
                    steps.add("碱过量：剩余 c(OH-) = (${fmt(nOH)} - ${fmt(nH)}) mol / ${fmt(totalV)} L = ${fmt(cOH)} mol·L⁻¹。")
                    steps.add("c(H+) = Kw / c(OH-) = ${fmt(1e-14 / cOH)} mol·L⁻¹。")
                    phOutcome(1e-14 / cOH, steps, warning)
                }
            }
        }
    }
}

/** mode: 0 c=n/V 1 稀释(留一空) 2 质量分数→c 3 配制求溶质质量 */
fun ChemCalc.concentration(mode: Int, v: Map<String, String>): CalcOutcome {
    return when (mode) {
        0 -> {
            val n = pos(v, "n", "溶质的物质的量 n")
            val vol = pos(v, "vol", "溶液体积 V")
            val c = n / vol
            CalcOutcome("c = ${fmt(c)} mol·L⁻¹", "物质的量浓度", listOf(
                "c = n/V = ${fmt(n)} mol / ${fmt(vol)} L = ${fmt(c)} mol·L⁻¹。",
                "注意 V 是溶液体积（不是溶剂体积），单位必须换成 L。"
            ))
        }
        1 -> {
            val c1 = opt(v, "c1", "稀释前浓度 c1")
            val v1 = opt(v, "v1", "稀释前体积 V1")
            val c2 = opt(v, "c2", "稀释后浓度 c2")
            val v2 = opt(v, "v2", "稀释后体积 V2")
            val blanks = listOf(c1, v1, c2, v2).count { it == null }
            if (blanks != 1) {
                throw CalcFailure("稀释计算要恰好留空一项（要求的那项），其余三项都填上。你现在空了 $blanks 项。")
            }
            for ((value, name) in listOf(c1 to "c1", v1 to "V1", c2 to "c2", v2 to "V2")) {
                if (value != null && value <= 0) throw CalcFailure("「$name」必须大于 0。")
            }
            val names = listOf("c1（稀释前浓度）", "V1（稀释前体积）", "c2（稀释后浓度）", "V2（稀释后体积）")
            val units = listOf("mol·L⁻¹", "mL", "mol·L⁻¹", "mL")
            val values = listOf(
                c1 ?: (c2!! * v2!! / v1!!),
                v1 ?: (c2!! * v2!! / c1!!),
                c2 ?: (c1!! * v1!! / v2!!),
                v2 ?: (c1!! * v1!! / c2!!)
            )
            val missing = listOf(c1, v1, c2, v2).indexOfFirst { it == null }
            val steps = mutableListOf(
                "稀释前后溶质的物质的量不变：c1V1 = c2V2。",
                "代入已知量，解得 ${names[missing]} = ${fmt(values[missing])} ${units[missing]}。"
            )
            val warnings = mutableListOf<String>()
            if (values[2] > values[0]) {
                warnings.add("算出的 c2 > c1，这不是稀释而是浓缩了，检查数据有没有填反。")
            }
            if (missing == 3) {
                steps.add("需加水约 ${fmt(values[3] - values[1])} mL（体积近似相加，实际配制应转移到容量瓶定容到刻度线）。")
            }
            CalcOutcome("${names[missing].take(2)} = ${fmt(values[missing])} ${units[missing]}",
                "由 c1V1 = c2V2 求得", steps, warnings)
        }
        2 -> {
            val w = pos(v, "w", "溶质质量分数 w")
            val rho = pos(v, "rho", "溶液密度 ρ")
            val m = pos(v, "m", "溶质摩尔质量 M")
            if (w >= 100) {
                throw CalcFailure("质量分数 w 应填百分数的数值且小于 100，如 98% 浓硫酸填 98。")
            }
            val c = 1000 * rho * (w / 100) / m
            CalcOutcome("c = ${fmt(c)} mol·L⁻¹", "由质量分数换算的物质的量浓度", listOf(
                "取 1 L 溶液：质量 = 1000 mL × ${fmt(rho)} g·mL⁻¹ = ${fmt(1000 * rho)} g。",
                "溶质质量 = ${fmt(1000 * rho)} g × ${fmt(w)}% = ${fmt(10 * rho * w)} g，n = ${fmt(10 * rho * w)} g / ${fmt(m)} g·mol⁻¹ = ${fmt(c)} mol。",
                "公式 c = 1000ρw/M（w 用小数）= ${fmt(c)} mol·L⁻¹。"
            ))
        }
        else -> {
            val c = pos(v, "c", "目标浓度 c")
            val vol = pos(v, "vol", "溶液体积 V")
            val m = pos(v, "m", "溶质摩尔质量 M")
            val n = c * vol / 1000
            val mass = n * m
            CalcOutcome("需称量溶质 ${fmt(mass)} g",
                "n = ${fmt(n)} mol · 配 ${fmt(vol)} mL ${fmt(c)} mol·L⁻¹ 溶液", listOf(
                    "n = cV = ${fmt(c)} mol·L⁻¹ × ${fmt(vol / 1000)} L = ${fmt(n)} mol。",
                    "m = nM = ${fmt(n)} mol × ${fmt(m)} g·mol⁻¹ = ${fmt(mass)} g。",
                    "配制步骤：计算 → 称量 → 溶解 → 转移 → 洗涤 → 定容 → 摇匀；容量瓶规格要与体积匹配（如 ${fmt(vol)} mL）。"
                ), listOf("若溶质是结晶水合物（如 CuSO4·5H2O），M 要用含结晶水的摩尔质量。"))
        }
    }
}

/** mode: 0 由平衡浓度算 K 1 转化率 2 Q 与 K 比较 3 三段式 */
fun ChemCalc.equilibrium(mode: Int, v: Map<String, String>): CalcOutcome {
    return when (mode) {
        0 -> {
            val a = req(v, "a", "A 的系数 a")
            val b = req(v, "b", "B 的系数 b")
            val c = req(v, "c", "C 的系数 c")
            val d = req(v, "d", "D 的系数 d")
            for ((coef, name) in listOf(a to "a", b to "b", c to "c", d to "d")) {
                if (coef < 0) throw CalcFailure("系数「$name」不能为负；不参加的物质系数填 0。")
            }
            if (a + b <= 0 || c + d <= 0) {
                throw CalcFailure("反应物、生成物两边至少各有一种物质，系数不能全填 0。")
            }
            fun conc(key: String, name: String, coef: Double): Double =
                if (coef == 0.0) 1.0 else pos(v, key, "$name 的平衡浓度")
            val ca = conc("ca", "A", a); val cb = conc("cb", "B", b)
            val cc = conc("cc", "C", c); val cd = conc("cd", "D", d)
            val k = (cc.pow(c) * cd.pow(d)) / (ca.pow(a) * cb.pow(b))
            fun term(coef: Double, value: Double): String = when {
                coef == 0.0 -> ""
                coef == 1.0 -> fmt(value)
                else -> "${fmt(value)}^${fmt(coef)}"
            }
            val numText = listOf(term(c, cc), term(d, cd)).filter { it.isNotEmpty() }.joinToString(" × ")
            val denText = listOf(term(a, ca), term(b, cb)).filter { it.isNotEmpty() }.joinToString(" × ")
            CalcOutcome("K = ${fmt(k)}", "平衡常数（高中计算不写单位）", listOf(
                "反应 aA + bB ⇌ cC + dD，K = [c(C)^c · c(D)^d] / [c(A)^a · c(B)^b]。",
                "代入平衡浓度：K = ($numText) / ($denText) = ${fmt(k)}。",
                when {
                    k > 1e5 -> "K 很大，反应进行得很完全。"
                    k < 1e-5 -> "K 很小，反应很难进行。"
                    else -> "K 大小适中，是可逆程度明显的平衡。"
                }
            ), listOf("纯固体、纯液体不写入 K 表达式；K 只与温度有关，与浓度无关。"))
        }
        1 -> {
            val n0 = pos(v, "n0", "起始量")
            val nEq = req(v, "neq", "平衡时剩余量")
            if (nEq < 0) throw CalcFailure("「平衡时剩余量」不能为负。")
            if (nEq > n0) {
                throw CalcFailure("平衡时剩余量（${fmt(nEq)}）比起始量（${fmt(n0)}）还大，检查数据：剩余量应小于起始量。")
            }
            val delta = n0 - nEq
            val alpha = delta / n0 * 100
            CalcOutcome("转化率 α = ${fixed(alpha)}%",
                "已转化 ${fmt(delta)}（与起始量同单位）", listOf(
                    "转化量 Δn = 起始量 - 平衡剩余量 = ${fmt(n0)} - ${fmt(nEq)} = ${fmt(delta)}。",
                    "α = Δn/n(起始) × 100% = ${fmt(delta)}/${fmt(n0)} × 100% = ${fixed(alpha)}%。",
                    "增大压强/浓度使平衡移动时，转化率变化要结合勒夏特列原理判断，不能只看 K。"
                ))
        }
        2 -> {
            val q = pos(v, "q", "浓度商 Q")
            val k = pos(v, "k", "平衡常数 K")
            val ratio = q / k
            val (direction, explain) = when {
                abs(ratio - 1) < 1e-9 ->
                    "已达平衡" to "Q = K，v(正) = v(逆)，各组分浓度不再变化。"
                q < k ->
                    "平衡正向移动 →" to "Q < K，生成物相对偏少，反应向生成物方向进行，直到 Q = K。"
                else ->
                    "← 平衡逆向移动" to "Q > K，生成物相对偏多，反应向反应物方向进行，直到 Q = K。"
            }
            CalcOutcome(direction, "Q = ${fmt(q)}，K = ${fmt(k)}，Q/K = ${fmt(ratio)}", listOf(
                "Q 的表达式与 K 相同，只是代入任意时刻的浓度。",
                explain,
                "温度不变时 K 不变；改变浓度/压强只改变 Q，平衡移动到 Q 重新等于 K 为止。"
            ))
        }
        else -> {
            val a = pos(v, "a", "A 的系数 a")
            val b = req(v, "b", "B 的系数 b")
            val c = req(v, "c", "C 的系数 c")
            val d = req(v, "d", "D 的系数 d")
            val ca0 = pos(v, "ca0", "A 起始浓度")
            val cb0 = if (b > 0) pos(v, "cb0", "B 起始浓度") else 0.0
            val cc0 = if (c > 0) req(v, "cc0", "C 起始浓度") else 0.0
            val cd0 = if (d > 0) req(v, "cd0", "D 起始浓度") else 0.0
            val x = pos(v, "x", "A 消耗的浓度 x")
            if (x >= ca0) {
                throw CalcFailure("A 消耗的浓度 x（${fmt(x)}）必须小于 A 起始浓度（${fmt(ca0)}），否则 A 就耗完了。")
            }
            val unit = x / a
            val ca = ca0 - x
            val cb = cb0 - b * unit
            val cc = cc0 + c * unit
            val cd = cd0 + d * unit
            if (b > 0 && cb <= 0) {
                throw CalcFailure("按这个 x 算，B 的平衡浓度会变成负数（${fmt(cb)}），说明 B 不够消耗，x 填大了。")
            }
            val k = cc.pow(c) * cd.pow(d) / (ca.pow(a) * if (b > 0) cb.pow(b) else 1.0)
            val alpha = x / ca0 * 100
            val steps = mutableListOf(
                "三段式（浓度 mol·L⁻¹）：变化量之比 = 系数之比，A 消耗 ${fmt(x)}，则每份变化 ${fmt(unit)}。",
                "A：起始 ${fmt(ca0)} → 变化 -${fmt(x)} → 平衡 ${fmt(ca)}"
            )
            if (b > 0) steps.add("B：起始 ${fmt(cb0)} → 变化 -${fmt(b * unit)} → 平衡 ${fmt(cb)}")
            if (c > 0) steps.add("C：起始 ${fmt(cc0)} → 变化 +${fmt(c * unit)} → 平衡 ${fmt(cc)}")
            if (d > 0) steps.add("D：起始 ${fmt(cd0)} → 变化 +${fmt(d * unit)} → 平衡 ${fmt(cd)}")
            steps.add("K = [生成物浓度幂] / [反应物浓度幂] = ${fmt(k)}；A 的转化率 α = ${fmt(x)}/${fmt(ca0)} × 100% = ${fixed(alpha)}%。")
            var sub = "平衡浓度：A ${fmt(ca)}"
            if (b > 0) sub += " · B ${fmt(cb)}"
            if (c > 0) sub += " · C ${fmt(cc)}"
            if (d > 0) sub += " · D ${fmt(cd)}"
            sub += " mol·L⁻¹"
            CalcOutcome("K = ${fmt(k)}，α(A) = ${fixed(alpha)}%", sub, steps,
                listOf("三段式关键：变化量之比等于化学计量数之比；起始量、变化量、平衡量单位要统一（都用浓度或都用物质的量）。"))
        }
    }
}

/** mode: 0 Ksp→溶解度 s 1 s→Ksp 2 沉淀判断 Qc vs Ksp */
fun ChemCalc.solubility(mode: Int, v: Map<String, String>): CalcOutcome {
    val m = pos(v, "m", "阳离子个数 m")
    val n = pos(v, "n", "阴离子个数 n")
    if (m != floor(m) || n != floor(n) || m > 4 || n > 4) {
        throw CalcFailure("m、n 是化学式中离子个数，应是 1~4 的整数：AgCl 填 1、1；Mg(OH)2 填 1、2；Fe(OH)3 填 1、3。")
    }
    val mi = m.toInt(); val ni = n.toInt()
    return when (mode) {
        0 -> {
            val ksp = pos(v, "ksp", "溶度积 Ksp")
            val s = (ksp / (m.pow(m) * n.pow(n))).pow(1.0 / (m + n))
            val steps = mutableListOf(
                "设溶解度为 s mol·L⁻¹，则 c(阳离子) = ${mi}s，c(阴离子) = ${ni}s。",
                "Ksp = (${mi}s)^$mi · (${ni}s)^$ni = ${fmt(ksp)}，解得 s = ${fmt(s)} mol·L⁻¹。"
            )
            var sub = "饱和溶液中 c(阳离子) = ${fmt(m * s)} mol·L⁻¹，c(阴离子) = ${fmt(n * s)} mol·L⁻¹"
            val molar = opt(v, "molar", "摩尔质量 M")
            if (molar != null && molar > 0) {
                steps.add("换算成质量溶解度：${fmt(s)} mol·L⁻¹ × ${fmt(molar)} g·mol⁻¹ = ${fmt(s * molar)} g·L⁻¹（约 ${fmt(s * molar / 10)} g/100 mL）。")
                sub += " · 约 ${fmt(s * molar / 10)} g/100 mL"
            }
            CalcOutcome("溶解度 s = ${fmt(s)} mol·L⁻¹", sub, steps,
                listOf("同类型（m、n 相同）难溶物可直接比 Ksp 大小判溶解度；不同类型必须先算 s 再比。"))
        }
        1 -> {
            val s = pos(v, "s", "溶解度 s")
            val ksp = (m * s).pow(m) * (n * s).pow(n)
            CalcOutcome("Ksp = ${fmt(ksp)}", "由溶解度 s = ${fmt(s)} mol·L⁻¹ 求得", listOf(
                "饱和溶液中 c(阳离子) = $mi × ${fmt(s)} = ${fmt(m * s)} mol·L⁻¹，c(阴离子) = $ni × ${fmt(s)} = ${fmt(n * s)} mol·L⁻¹。",
                "Ksp = c(阳离子)^$mi · c(阴离子)^$ni = ${fmt(ksp)}。",
                "Ksp 只与温度有关；加同离子会使溶解度减小，但 Ksp 不变。"
            ))
        }
        else -> {
            val ksp = pos(v, "ksp", "溶度积 Ksp")
            val cCat = pos(v, "ccat", "阳离子浓度")
            val cAn = pos(v, "can", "阴离子浓度")
            val qc = cCat.pow(m) * cAn.pow(n)
            val (verdict, explain) = when {
                qc > ksp -> "有沉淀生成 ↓" to "Qc > Ksp，溶液过饱和，析出沉淀直至 Qc = Ksp。"
                qc < ksp -> "无沉淀生成" to "Qc < Ksp，溶液未饱和，若已有沉淀会继续溶解。"
                else -> "恰好饱和" to "Qc = Ksp，处于沉淀溶解平衡状态。"
            }
            CalcOutcome(verdict, "Qc = ${fmt(qc)}，Ksp = ${fmt(ksp)}", listOf(
                "Qc = c(阳离子)^$mi · c(阴离子)^$ni = ${fmt(cCat)}^$mi × ${fmt(cAn)}^$ni = ${fmt(qc)}。",
                explain,
                "判断沉淀完全：残留离子浓度 < 1.0×10^-5 mol·L⁻¹ 时可认为沉淀完全。"
            ), listOf("混合两种溶液时离子浓度要先按体积稀释再算 Qc，这是最常见的丢分点。"))
        }
    }
}

/** mode: 0 求待测浓度 1 求标准液体积 2 求样品含量/纯度 */
fun ChemCalc.titration(mode: Int, v: Map<String, String>): CalcOutcome {
    val nuStd = pos(v, "nustd", "标准液的计量数")
    val nuAna = pos(v, "nuana", "待测物的计量数")
    val ratioNote = "计量关系：n(待测)/${fmt(nuAna)} = n(标准)/${fmt(nuStd)}（系数比来自配平的方程式）。"
    return when (mode) {
        0 -> {
            val cStd = pos(v, "cstd", "标准液浓度")
            val vStd = pos(v, "vstd", "标准液体积")
            val vAna = pos(v, "vana", "待测液体积")
            val nStd = cStd * vStd / 1000
            val nAna = nStd * nuAna / nuStd
            val cAna = nAna / (vAna / 1000)
            CalcOutcome("待测液浓度 c = ${fmt(cAna)} mol·L⁻¹", "n(待测) = ${fmt(nAna)} mol", listOf(
                "n(标准) = ${fmt(cStd)} mol·L⁻¹ × ${fmt(vStd)} mL = ${fmt(nStd)} mol。",
                ratioNote,
                "n(待测) = ${fmt(nStd)} × ${fmt(nuAna)}/${fmt(nuStd)} = ${fmt(nAna)} mol。",
                "c(待测) = ${fmt(nAna)} mol / ${fmt(vAna / 1000)} L = ${fmt(cAna)} mol·L⁻¹。"
            ), listOf("滴定管读数估读到 0.01 mL；终点判断：指示剂变色且半分钟内不恢复。"))
        }
        1 -> {
            val cStd = pos(v, "cstd", "标准液浓度")
            val cAna = pos(v, "cana", "待测液浓度")
            val vAna = pos(v, "vana", "待测液体积")
            val nAna = cAna * vAna / 1000
            val nStd = nAna * nuStd / nuAna
            val vStd = nStd / cStd * 1000
            CalcOutcome("需标准液 V = ${fmt(vStd)} mL", "理论终点体积", listOf(
                "n(待测) = ${fmt(cAna)} mol·L⁻¹ × ${fmt(vAna)} mL = ${fmt(nAna)} mol。",
                ratioNote,
                "n(标准) = ${fmt(nAna)} × ${fmt(nuStd)}/${fmt(nuAna)} = ${fmt(nStd)} mol。",
                "V(标准) = n/c = ${fmt(nStd)} mol / ${fmt(cStd)} mol·L⁻¹ = ${fmt(vStd)} mL。"
            ), if (vStd > 50) listOf("算出的体积超过 50 mL（一支滴定管量程），实际操作需中途补液或改用更浓的标准液。") else emptyList())
        }
        else -> {
            val cStd = pos(v, "cstd", "标准液浓度")
            val vStd = pos(v, "vstd", "标准液体积")
            val molar = pos(v, "molar", "待测物摩尔质量 M")
            val sample = pos(v, "sample", "样品质量")
            val nStd = cStd * vStd / 1000
            val nAna = nStd * nuAna / nuStd
            val mass = nAna * molar
            val purity = mass / sample * 100
            if (purity > 100.5) {
                throw CalcFailure("算出的含量是 ${fixed(purity)}%，超过 100% 了。检查计量数之比、样品质量或体积单位（mL）有没有填错。")
            }
            CalcOutcome("含量（纯度）= ${fixed(purity)}%",
                "待测物质量 ${fmt(mass)} g / 样品 ${fmt(sample)} g", listOf(
                    "n(标准) = ${fmt(cStd)} mol·L⁻¹ × ${fmt(vStd)} mL = ${fmt(nStd)} mol。",
                    ratioNote,
                    "n(待测) = ${fmt(nAna)} mol，m(待测) = ${fmt(nAna)} × ${fmt(molar)} g·mol⁻¹ = ${fmt(mass)} g。",
                    "含量 = ${fmt(mass)} g / ${fmt(sample)} g × 100% = ${fixed(purity)}%。"
                ), listOf("若样品先配成溶液再取一部分滴定，记得乘上分取倍数（如 250 mL 中取 25 mL，乘 10）。"))
        }
    }
}

/** mode: 0 标准状况 n↔V 1 理想气体 PV=nRT(留一空) 2 密度求摩尔质量 */
fun ChemCalc.gas(mode: Int, v: Map<String, String>): CalcOutcome {
    return when (mode) {
        0 -> {
            val n = opt(v, "n", "物质的量 n")
            val vol = opt(v, "vol", "气体体积 V")
            if ((n == null) == (vol == null)) {
                throw CalcFailure("n 和 V 恰好填一个、留空一个（留空的就是要求的那项）。")
            }
            if (n != null) {
                if (n <= 0) throw CalcFailure("「物质的量 n」必须大于 0。")
                CalcOutcome("V = ${fmt(n * 22.4)} L", "标准状况（0℃、101 kPa）", listOf(
                    "标准状况下气体摩尔体积 Vm = 22.4 L·mol⁻¹。",
                    "V = n·Vm = ${fmt(n)} mol × 22.4 L·mol⁻¹ = ${fmt(n * 22.4)} L。"
                ), listOf("22.4 L·mol⁻¹ 只适用于标准状况下的气体；标况下水、SO3、HF 等不是气体，不能用。"))
            } else {
                val volume = vol!!
                if (volume <= 0) throw CalcFailure("「气体体积 V」必须大于 0。")
                CalcOutcome("n = ${fmt(volume / 22.4)} mol", "标准状况（0℃、101 kPa）", listOf(
                    "n = V/Vm = ${fmt(volume)} L / 22.4 L·mol⁻¹ = ${fmt(volume / 22.4)} mol。",
                    "若还要求质量：m = nM；求分子数：N = n·NA。"
                ), listOf("22.4 L·mol⁻¹ 只适用于标准状况下的气体；常温常压下 Vm 约为 24.5 L·mol⁻¹。"))
            }
        }
        1 -> {
            val p = opt(v, "p", "压强 P")
            val t = opt(v, "t", "温度 t")
            val vol = opt(v, "vol", "体积 V")
            val n = opt(v, "n", "物质的量 n")
            val blanks = listOf(p, t, vol, n).count { it == null }
            if (blanks != 1) {
                throw CalcFailure("PV = nRT 要恰好留空一项（要求的那项），其余三项都填上。你现在空了 $blanks 项。")
            }
            val r = 8.314
            val tempK = t?.plus(273.15)
            if (tempK != null && tempK <= 0) {
                throw CalcFailure("温度不能低于 -273.15℃（绝对零度），检查摄氏温度有没有填错。")
            }
            for ((value, name) in listOf(p to "压强 P", vol to "体积 V", n to "物质的量 n")) {
                if (value != null && value <= 0) throw CalcFailure("「$name」必须大于 0。")
            }
            val names = listOf("压强 P", "温度 t", "体积 V", "物质的量 n")
            val units = listOf("kPa", "℃", "L", "mol")
            val pVal = p ?: (n!! * r * tempK!! / vol!!)
            val tVal = t ?: (p!! * vol!! / (n!! * r) - 273.15)
            val vVal = vol ?: (n!! * r * tempK!! / p!!)
            val nVal = n ?: (p!! * vol!! / (r * tempK!!))
            val values = listOf(pVal, tVal, vVal, nVal)
            val missing = listOf(p, t, vol, n).indexOfFirst { it == null }
            CalcOutcome("${names[missing]} = ${fmt(values[missing])} ${units[missing]}",
                "理想气体状态方程 PV = nRT", listOf(
                    "温度换算：T = t + 273.15 = ${fmt(tVal + 273.15)} K（必须用热力学温度）。",
                    "P = ${fmt(pVal)} kPa，V = ${fmt(vVal)} L，n = ${fmt(nVal)} mol，R = 8.314 kPa·L/(mol·K)。",
                    "验算 PV = ${fmt(pVal * vVal)}，nRT = ${fmt(nVal * r * (tVal + 273.15))}，两边相等 ✓",
                    "此状态下气体摩尔体积 Vm = V/n = ${fmt(vVal / nVal)} L·mol⁻¹。"
                ), listOf("同温同压下气体体积比 = 物质的量比（阿伏伽德罗定律），很多题不必代 R。"))
        }
        else -> {
            val rho = pos(v, "rho", "气体密度 ρ")
            val vm = opt(v, "vm", "气体摩尔体积 Vm") ?: 22.4
            if (vm <= 0) throw CalcFailure("「气体摩尔体积 Vm」必须大于 0，标况填 22.4。")
            val molar = rho * vm
            CalcOutcome("M = ${fmt(molar)} g·mol⁻¹", "由密度求摩尔质量", listOf(
                "M = ρ·Vm = ${fmt(rho)} g·L⁻¹ × ${fmt(vm)} L·mol⁻¹ = ${fmt(molar)} g·mol⁻¹。",
                "相对密度法：同温同压下 ρ1/ρ2 = M1/M2，对氢气相对密度 D = M/2 = ${fmt(molar / 2)}，对空气 D = M/29 = ${fmt(molar / 29)}。"
            ))
        }
    }
}

/** mode: 0 化合价变化求转移电子 1 电子物质的量与个数 2 氧化剂/还原剂系数比 */
fun ChemCalc.redox(mode: Int, v: Map<String, String>): CalcOutcome {
    return when (mode) {
        0 -> {
            val before = req(v, "before", "反应前化合价")
            val after = req(v, "after", "反应后化合价")
            val count = pos(v, "count", "变价原子个数")
            if (count != floor(count)) {
                throw CalcFailure("「变价原子个数」应是整数，如 2KMnO4 中 Mn 个数填 2。")
            }
            val delta = after - before
            if (delta == 0.0) {
                throw CalcFailure("化合价没变（都是 ${fmt(before)}），这个元素没有得失电子，换个变价元素试试。")
            }
            val total = abs(delta) * count
            val isOxidized = delta > 0
            CalcOutcome("转移电子 ${fmt(total)} mol（按方程式计量）",
                if (isOxidized) "化合价升高，被氧化，作还原剂" else "化合价降低，被还原，作氧化剂",
                listOf(
                    "每个原子化合价由 ${fmt(before)} 变为 ${fmt(after)}，${if (isOxidized) "升高" else "降低"} ${fmt(abs(delta))} 价，${if (isOxidized) "失去" else "得到"} ${fmt(abs(delta))} 个电子。",
                    "变价原子共 ${fmt(count)} 个，转移电子总数 = ${fmt(abs(delta))} × ${fmt(count)} = ${fmt(total)} mol（以方程式系数为准）。",
                    "口诀：升失氧（价升高、失电子、被氧化、是还原剂）；降得还（价降低、得电子、被还原、是氧化剂）。"
                ), listOf("氧化剂得电子总数 = 还原剂失电子总数，这是配平氧化还原方程式的核心。"))
        }
        1 -> {
            val n = pos(v, "n", "物质的物质的量")
            val per = pos(v, "per", "每摩尔物质转移电子数")
            val ne = n * per
            CalcOutcome("转移电子 ${fmt(ne)} mol",
                "电子个数 N(e-) = ${fmt(ne * 6.02e23)} 个", listOf(
                    "n(e-) = n(物质) × 每摩尔转移数 = ${fmt(n)} × ${fmt(per)} = ${fmt(ne)} mol。",
                    "N(e-) = n(e-)·NA = ${fmt(ne)} × 6.02×10^23 = ${fmt(ne * 6.02e23)} 个。",
                    "注意区分「转移电子数」与「得失电子后所含电子数」，阿伏伽德罗常数题最爱在这里设陷阱。"
                ))
        }
        else -> {
            val gain = pos(v, "gain", "氧化剂每分子得电子数")
            val lose = pos(v, "lose", "还原剂每分子失电子数")
            if (gain != floor(gain) || lose != floor(lose) || gain > 30 || lose > 30) {
                throw CalcFailure("得/失电子数应是 1~30 的整数（按一个分子或一个离子计）。")
            }
            val g = gain.toInt(); val l = lose.toInt()
            val total = lcm(g, l)
            val oxidantCoeff = total / g
            val reductantCoeff = total / l
            CalcOutcome("系数比 氧化剂 : 还原剂 = $oxidantCoeff : $reductantCoeff",
                "共转移电子 $total mol（按最小公倍数）", listOf(
                    "得失电子最小公倍数 = lcm($g, $l) = $total。",
                    "氧化剂系数 = $total/$g = $oxidantCoeff；还原剂系数 = $total/$l = $reductantCoeff。",
                    "再用观察法配平其他物质，最后查原子守恒与电荷守恒（离子方程式）。"
                ), listOf("同一种物质既作氧化剂又作还原剂（歧化）或既是还原剂又是酸时，系数要分开算再相加。"))
        }
    }
}
