// StudyBot 公式渲染（原生解析，与 iOS MathFormula.swift 同表同规则）
// 全 App 统一入口：
// - Latex.renderMixed：散文/条件/备注转 Unicode 纯文本（PDF、Canvas 用），可换行；
// 分数写成上标⁄下标（如 ¹⁄₂、ᵃ⁺ᵇ⁄₍c+d₎），不再写 (a)/(b)。
// - LatexText：Compose 行内富排版——FlowRow 流式混排散文与 $...$ 公式，
// \frac 分数上下结构（禁斜杠）、根号带横线、\vec/\overrightarrow 箭头在
// 字母上方、\begin{cases} 方程组大括号多行、上下标缩小偏移。
// - 纯文本斜杠分数自动转上下（如 √3/2、1/2、(a+b)/(c+d)、x/y）；
// 单位 m/s、km/h、mol/L 等不转，英文 and/or、日期 12/13日不转。
// - 公式规范（2026-12-13 全局）：Unicode 分数字形 ½⅓¼ 等一律转横杠上下
// Frac 节点（不再原样显示字形）；上/下标字形（²、₀、log₂ 的 ₂）转真
// Sup/Sub 节点（指数右上角、log 底数右下角）；√ 字形后跟括号式/单项式
// 转 Sqrt 节点，横线覆盖全部被开方数；分数或小数作底数带指数时自动
// 加括号（(½)²、(0.5)²）。以上都在节点管线 normalizeNodes 里完成，
// LatexText / MathFormula / PDF 富绘制共用同一棵节点树，全入口同步。
// 兜底规则：渲染结果绝不含裸露 _ \ {}（cases 纯文本用 ⎧⎩，不用花括号）。
package com.tifen.review.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.isSpecified
import androidx.compose.ui.unit.sp

private const val BS = '\u005C' // 反斜杠（用 Unicode 写法，避免源码里数反斜杠出错）

internal sealed interface Node {
    data class Txt(val s: String): Node
    data class Group(val children: List<Node>): Node
    data class Sub(val children: List<Node>): Node
    data class Sup(val children: List<Node>): Node
    data class Frac(val num: List<Node>, val den: List<Node>): Node
    data class Sqrt(val children: List<Node>): Node
    data class Sum(val sub: List<Node>?, val sup: List<Node>?): Node
    data class Vec(val children: List<Node>): Node
    data class Blackboard(val children: List<Node>): Node

    /** 方程组 / 分段函数：\begin{cases}…\\…\end{cases}，brace=false 为 aligned 多行。 */
    data class Cases(val rows: List<List<Node>>, val brace: Boolean = true): Node
}

private val GREEK = mapOf(
    "alpha" to "α", "beta" to "β", "gamma" to "γ", "delta" to "δ", "epsilon" to "ε",
    "varepsilon" to "ε", "zeta" to "ζ", "eta" to "η", "theta" to "θ", "vartheta" to "ϑ",
    "iota" to "ι", "kappa" to "κ", "lambda" to "λ", "mu" to "μ", "nu" to "ν", "xi" to "ξ",
    "pi" to "π", "rho" to "ρ", "sigma" to "σ", "tau" to "τ", "upsilon" to "υ",
    "phi" to "φ", "varphi" to "φ", "chi" to "χ", "psi" to "ψ", "omega" to "ω",
    "Gamma" to "Γ", "Delta" to "Δ", "Theta" to "Θ", "Lambda" to "Λ", "Xi" to "Ξ",
    "Pi" to "Π", "Sigma" to "Σ", "Phi" to "Φ", "Psi" to "Ψ", "Omega" to "Ω"
)

private val SYMBOLS = mapOf(
    "in" to "∈", "notin" to "∉", "cdot" to "·", "cdotp" to "·", "times" to "×",
    "div" to "÷", "pm" to "±", "mp" to "∓", "leq" to "≤", "geq" to "≥",
    "neq" to "≠", "approx" to "≈", "sim" to "∼", "simeq" to "≃", "equiv" to "≡",
    "iff" to "⇔", "implies" to "⇒", "perp" to "⊥", "parallel" to "∥",
    "cdots" to "⋯", "ldots" to "…", "infty" to "∞", "partial" to "∂", "nabla" to "∇",
    "cup" to "∪", "cap" to "∩", "subset" to "⊂", "supset" to "⊃", "subseteq" to "⊆",
    "supseteq" to "⊇", "emptyset" to "∅", "forall" to "∀", "exists" to "∃",
    "rightarrow" to "→", "leftarrow" to "←", "Rightarrow" to "⇒", "Leftarrow" to "⇐",
    "to" to "→", "gets" to "←", "mapsto" to "↦",
    "angle" to "∠", "triangle" to "△", "degree" to "°", "prime" to "′",
    // 2026-12-13 字母乱码大修：此前缺 le/ge/dfrac 等常用命令，未知命令被静默
    // 丢弃，$3\le l\le3\sqrt{3}$ 渲染成「3 l3√(3)」。与 iOS symbols 同步，
    // 新增命令须先过 scripts/garbled_text_audit.py 闸门（未知命令拦截入库）。
    "le" to "≤", "ge" to "≥", "ne" to "≠", "leqslant" to "≤", "geqslant" to "≥",
    "mid" to "|", "odot" to "⊙", "complement" to "∁", "propto" to "∝",
    "langle" to "⟨", "rangle" to "⟩", "neg" to "¬", "dots" to "…", "cong" to "≅",
    "int" to "∫", "gg" to "≫", "ll" to "≪", "bmod" to " mod ", "quad" to " ",
    "qquad" to " ", "varnothing" to "∅", "nmid" to "∤", "nparallel" to "∦",
    "because" to "∵", "therefore" to "∴", "ell" to "ℓ",
    "ast" to "*", "star" to "⋆", "oplus" to "⊕", "otimes" to "⊗",
    "wedge" to "∧", "vee" to "∨", "land" to "∧", "lor" to "∨",
    "ni" to "∋", "setminus" to "∖", "smallsetminus" to "∖",
    // \circ 在本题库中只作角度单位（90^\circ），按度数渲染
    "circ" to "°",
    // 2026-12-14 全局符号整改：与 iOS 同步（化学箭头/可逆/气体沉淀等）
    "uparrow" to "↑", "downarrow" to "↓", "rightleftharpoons" to "⇌",
    "colon" to ":", "frown" to "⌒"
)

private val BLACKBOARD = mapOf("N" to "ℕ", "Z" to "ℤ", "Q" to "ℚ", "R" to "ℝ", "C" to "ℂ")

private val WORDS = setOf(
    "sin", "cos", "tan", "cot", "sec", "csc", "log", "ln", "lg", "lim",
    "max", "min", "exp", "arcsin", "arccos", "arctan", "deg", "gcd", "lcm"
)

private val SUB_MAP = mapOf(
    '0' to '₀', '1' to '₁', '2' to '₂', '3' to '₃', '4' to '₄', '5' to '₅', '6' to '₆',
    '7' to '₇', '8' to '₈', '9' to '₉', '+' to '₊', '-' to '₋', '=' to '₌',
    '(' to '₍', ')' to '₎', 'a' to 'ₐ', 'e' to 'ₑ', 'h' to 'ₕ', 'i' to 'ᵢ',
    'k' to 'ₖ', 'l' to 'ₗ', 'm' to 'ₘ', 'n' to 'ₙ', 'o' to 'ₒ', 'p' to 'ₚ',
    'r' to 'ᵣ', 's' to 'ₛ', 't' to 'ₜ', 'u' to 'ᵤ', 'v' to 'ᵥ', 'x' to 'ₓ',
    'β' to 'ᵦ', 'γ' to 'ᵧ', 'ρ' to 'ᵨ', 'φ' to 'ᵩ', 'χ' to 'ᵪ',
    // 上标字形作下标侧时互转（如 x² 作分母）
    '⁰' to '₀', '¹' to '₁', '²' to '₂', '³' to '₃', '⁴' to '₄', '⁵' to '₅',
    '⁶' to '₆', '⁷' to '₇', '⁸' to '₈', '⁹' to '₉', '⁺' to '₊', '⁻' to '₋',
    '⁼' to '₌', '⁽' to '₍', '⁾' to '₎', 'ⁿ' to 'ₙ', 'ˣ' to 'ₓ'
)

private val SUP_MAP = mapOf(
    '0' to '⁰', '1' to '¹', '2' to '²', '3' to '³', '4' to '⁴', '5' to '⁵', '6' to '⁶',
    '7' to '⁷', '8' to '⁸', '9' to '⁹', '+' to '⁺', '-' to '⁻', '=' to '⁼',
    '(' to '⁽', ')' to '⁾', 'a' to 'ᵃ', 'b' to 'ᵇ', 'c' to 'ᶜ', 'd' to 'ᵈ',
    'e' to 'ᵉ', 'f' to 'ᶠ', 'g' to 'ᵍ', 'h' to 'ʰ', 'i' to 'ⁱ', 'j' to 'ʲ',
    'k' to 'ᵏ', 'l' to 'ˡ', 'm' to 'ᵐ', 'n' to 'ⁿ', 'o' to 'ᵒ', 'p' to 'ᵖ',
    'r' to 'ʳ', 's' to 'ˢ', 't' to 'ᵗ', 'u' to 'ᵘ', 'v' to 'ᵛ', 'w' to 'ʷ',
    'x' to 'ˣ', 'y' to 'ʸ', 'z' to 'ᶻ',
    'A' to 'ᴬ', 'B' to 'ᴮ', 'D' to 'ᴰ', 'E' to 'ᴱ', 'G' to 'ᴳ', 'H' to 'ᴴ',
    'I' to 'ᴵ', 'J' to 'ᴶ', 'K' to 'ᴷ', 'L' to 'ᴸ', 'M' to 'ᴹ', 'N' to 'ᴺ',
    'O' to 'ᴼ', 'P' to 'ᴾ', 'R' to 'ᴿ', 'T' to 'ᵀ', 'U' to 'ᵁ', 'V' to 'ⱽ', 'W' to 'ᵂ',
    'α' to 'ᵅ', 'β' to 'ᵝ', 'γ' to 'ᵞ', 'δ' to 'ᵟ', 'ε' to 'ᵋ', 'θ' to 'ᶿ',
    'ι' to 'ᶥ', 'φ' to 'ᵠ', 'χ' to 'ᵡ',
    // 下标字形作上标侧时互转（如 x₁ 作分子）
    '₀' to '⁰', '₁' to '¹', '₂' to '²', '₃' to '³', '₄' to '⁴', '₅' to '⁵',
    '₆' to '⁶', '₇' to '⁷', '₈' to '⁸', '₉' to '⁹', '₊' to '⁺', '₋' to '⁻',
    '₌' to '⁼', '₍' to '⁽', '₎' to '⁾', 'ₙ' to 'ⁿ', 'ₓ' to 'ˣ'
)

private class Parser(private val chars: CharArray) {
    var i = 0
    var inCases = false

    fun parse(stop: Char? = null): List<Node> {
        val out = mutableListOf<Node>()
        while (i < chars.size) {
            if (stop!= null && chars[i] == stop) {
                i++
                return out
            }
            out.addAll(parseOne())
        }
        return out
    }

    /** 解析一个记号（命令 / 分组 / 上下标 / 单字符），cases 行内复用。 */
    private fun parseOne(): List<Node> {
        if (i >= chars.size) return emptyList()
        val c = chars[i]
        return when {
            c == BS -> command()
            c == '{' -> {
                i++
                listOf(Node.Group(parse('}')))
            }
            c == '_' -> {
                i++
                listOf(Node.Sub(scriptArg()))
            }
            c == '^' -> {
                i++
                listOf(Node.Sup(scriptArg()))
            }
            c == '\'' -> {
                i++
                listOf(Node.Txt("′"))
            }
            c == '&' && inCases -> {
                i++
                listOf(Node.Txt("，"))
            }
            else -> {
                i++
                listOf(Node.Txt(c.toString()))
            }
        }
    }

    // 上/下标参数：{...} 分组、\命令（如 ^\circ、_\text{甲}）、单个字符。
    // 公式规范：无花括号的带符号/多位指数整体进上标（e^-x、10^-5、x^12、
    // a_12），此前只吃一个字符，e^-x 渲染成 e⁻x、10^-5 渲染成 10⁻5。
    // allowRun=false 供 \frac12 这类无花括号单字符参数用，避免吞掉分母。
    private fun scriptArg(allowRun: Boolean = true): List<Node> {
        if (i < chars.size && chars[i] == '{') {
            i++
            return parse('}')
        }
        if (i < chars.size && chars[i] == BS) return command()
        if (i >= chars.size) return emptyList()
        val ch = chars[i]
        if (allowRun && (ch == '-' || ch == '+')) {
            i++
            val rest = scriptArg()
            return if (rest.isEmpty()) listOf(Node.Txt(ch.toString()))
            else listOf(Node.Txt(ch.toString())) + rest
        }
        if (allowRun && ch.isDigit()) {
            val start = i
            while (i < chars.size && chars[i].isDigit()) i++
            // 小数指数 x^0.5 整体进上标；句号后无数字不吞（x^2. 句末）
            if (i + 1 < chars.size && chars[i] == '.' && chars[i + 1].isDigit()) {
                i++
                while (i < chars.size && chars[i].isDigit()) i++
            }
            return listOf(Node.Txt(chars.concatToString(start, i)))
        }
        i++
        return listOf(Node.Txt(ch.toString()))
    }

    private fun braced(): List<Node> {
        if (i < chars.size && chars[i] == '{') {
            i++
            return parse('}')
        }
        return scriptArg(allowRun = false)
    }

    /** 读 {…} 原始文本（环境名用，不做公式解析）。 */
    private fun bracedRaw(): String {
        if (i >= chars.size || chars[i]!= '{') return ""
        i++
        val sb = StringBuilder()
        while (i < chars.size && chars[i]!= '}') sb.append(chars[i++])
        if (i < chars.size) i++
        return sb.toString()
    }

    private fun startsWithCommand(name: String): Boolean {
        if (i >= chars.size || chars[i]!= BS) return false
        if (i + 1 + name.length > chars.size) return false
        for (k in name.indices) if (chars[i + 1 + k]!= name[k]) return false
        val after = i + 1 + name.length
        return after >= chars.size ||!chars[after].isLetter()
    }

    /**
     * \begin{cases} / \begin{aligned} 本体：\\ 分行、& 分列（列间留空），
     * 直到 \end{…}。行内公式照常解析（分数、向量、上下标都在行内生效）。
     */
    private fun parseEnvRows(brace: Boolean): List<Node> {
        val rows = mutableListOf<List<Node>>()
        var current = mutableListOf<Node>()
        while (i < chars.size) {
            when {
                startsWithCommand("end") -> {
                    i += 1 + "end".length
                    bracedRaw()
                    if (current.isNotEmpty() || rows.isEmpty()) rows.add(current)
                    return listOf(
                        Node.Cases(rows.filter { it.isNotEmpty()}
                            .ifEmpty { listOf(emptyList())}, brace))
                }
                chars[i] == BS && i + 1 < chars.size && chars[i + 1] == BS -> {
                    i += 2
                    // \\[4pt] 行距参数跳过
                    if (i < chars.size && chars[i] == '[') {
                        while (i < chars.size && chars[i]!= ']') i++
                        if (i < chars.size) i++
                    }
                    rows.add(current)
                    current = mutableListOf()
                }
                chars[i] == '&' -> {
                    i++
                    current.add(Node.Txt(" "))
                }
                else -> current.addAll(parseOne())
            }
        }
        if (current.isNotEmpty() || rows.isEmpty()) rows.add(current)
        return listOf(
            Node.Cases(rows.filter { it.isNotEmpty()}
                .ifEmpty { listOf(emptyList())}, brace))
    }

    private fun command(): List<Node> {
        i++ // 跳过反斜杠
        if (i >= chars.size) return emptyList()
        val c = chars[i]
        if (!c.isLetter()) {
            i++
            if (c == ',' || c == ';' || c == ':' || c == ' ') return listOf(Node.Txt(" "))
            if (c == '{' || c == '}') return listOf(Node.Txt(c.toString()))
            if (c == BS) return listOf(Node.Txt(if (inCases) "；" else " "))
            return listOf(Node.Txt(c.toString()))
        }
        val start = i
        while (i < chars.size && chars[i].isLetter()) i++
        val name = chars.concatToString(start, i)
        return when (name) {
            "frac", "dfrac", "tfrac", "cfrac" -> listOf(Node.Frac(braced(), braced()))
            "sqrt" -> {
                var index = ""
                if (i < chars.size && chars[i] == '[') {
                    i++
                    while (i < chars.size && chars[i]!= ']') index += chars[i++]
                    if (i < chars.size) i++
                }
                val root = Node.Sqrt(braced())
                if (index.isEmpty() || index == "2") listOf(root)
                else listOf(
                    Node.Txt(index.map { SUP_MAP[it]?: it}.joinToString("")), root)
            }
            "bar", "overline" -> listOf(Node.Group(braced()), Node.Txt("\u0304"))
            "hat", "widehat" -> listOf(Node.Group(braced()), Node.Txt("\u0302"))
            "tilde", "widetilde" -> listOf(Node.Group(braced()), Node.Txt("\u0303"))
            "ddot" -> listOf(Node.Group(braced()), Node.Txt("\u0308"))
            "overset" -> {
                val over = braced()
                listOf(Node.Sup(over), Node.Group(braced()))
            }
            "xrightarrow", "xrightleftharpoons", "xlongequal" -> {
                // 化学条件箭头 \xrightarrow[下]{上}：条件作上下标不丢弃
                var below: List<Node> = emptyList()
                if (i < chars.size && chars[i] == '[') {
                    i++
                    var depth = 1
                    val body = StringBuilder()
                    while (i < chars.size && depth > 0) {
                        if (chars[i] == '[') depth++
                        if (chars[i] == ']') { depth--; if (depth == 0) break }
                        body.append(chars[i++])
                    }
                    if (i < chars.size) i++
                    below = Parser(body.toString().toCharArray()).parse()
                }
                val above = braced()
                val arrow = when (name) {
                    "xrightarrow" -> "⟶"
                    "xrightleftharpoons" -> "⇌"
                    else -> "="
                }
                val nodes = mutableListOf<Node>(Node.Txt(arrow))
                if (above.isNotEmpty()) nodes.add(Node.Sup(above))
                if (below.isNotEmpty()) nodes.add(Node.Sub(below))
                nodes
            }
            "pmod" -> listOf(Node.Txt(" (mod "), Node.Group(braced()), Node.Txt(")"))
            "binom" -> {
                val n = braced(); val k = braced()
                listOf(Node.Txt("C"), Node.Sub(k), Node.Sup(n))
            }
            "begin" -> when (bracedRaw().trim()) {
                "cases" -> parseEnvRows(brace = true)
                "aligned", "align", "gathered" -> parseEnvRows(brace = false)
                else -> {
                    inCases = true
                    listOf(Node.Txt("{"))
                }
            }
            "end" -> {
                bracedRaw()
                inCases = false
                listOf(Node.Txt("}"))
            }
            "sum" -> {
                var sub: List<Node>? = null
                var sup: List<Node>? = null
                if (i < chars.size && chars[i] == '_') {
                    i++
                    sub = scriptArg()
                }
                if (i < chars.size && chars[i] == '^') {
                    i++
                    sup = scriptArg()
                }
                listOf(Node.Sum(sub, sup))
            }
            "vec", "overrightarrow" -> listOf(Node.Vec(braced()))
            "text", "mathrm", "mathbf", "mathit", "boldsymbol", "mathcal",
            "operatorname", "textbf", "textit", "underline" ->
            listOf(Node.Group(braced()))
            "mathbb" -> listOf(Node.Blackboard(braced()))
            "left", "right" -> emptyList() // 定界符本身随后作为普通字符出现
            "displaystyle", "textstyle", "limits", "nolimits" -> emptyList()
            else -> when {
                GREEK.containsKey(name) -> GREEK[name]?.let { listOf(Node.Txt(it))}?: emptyList()
                SYMBOLS.containsKey(name) -> SYMBOLS[name]?.let { listOf(Node.Txt(it))}?: emptyList()
                WORDS.contains(name) -> listOf(Node.Txt(name))
                else -> emptyList() // 未知命令直接丢弃命令名，绝不把反斜杠漏到界面上
            }
        }
    }
}

object Latex {
    private const val COMBINING_ARROW = "⃗"
    private const val FRACTION_SLASH = "⁄" // U+2044 分数斜线（上标⁄下标用）

    // JSON 双重转义残留的 \\frac 等归一为 \frac；只折叠已知命令名前的双反斜杠，
    // 且前面不能再有反斜杠——cases 的行分隔 \\（后跟下一行内容）与 \\\frac
    // （行分隔 + \frac）绝不能被折叠掉，否则方程组分行丢失。
    private val DOUBLE_ESCAPED_COMMAND = Regex(
        "(?<!" + Regex.escape(BS.toString()) + ")" +
        Regex.escape("$BS$BS") +
        "(?=(?:frac|dfrac|tfrac|cfrac|sqrt|vec|overrightarrow|begin|end|" +
        "alpha|beta|gamma|delta|epsilon|varepsilon|zeta|eta|theta|vartheta|" +
        "iota|kappa|lambda|mu|nu|xi|pi|rho|sigma|tau|upsilon|phi|varphi|" +
        "chi|psi|omega|Gamma|Delta|Theta|Lambda|Xi|Pi|Sigma|Phi|Psi|Omega|" +
        "sin|cos|tan|cot|sec|csc|log|ln|lg|lim|max|min|exp|arcsin|arccos|arctan|" +
        "text|mathrm|mathbf|mathit|boldsymbol|mathcal|operatorname|textbf|textit|" +
        "mathbb|binom|bar|overline|hat|widehat|tilde|widetilde|underline|sum|" +
        "left|right|displaystyle|textstyle|limits|nolimits|" +
        "in|notin|cdot|cdotp|times|div|pm|mp|leq|geq|neq|approx|sim|simeq|equiv|" +
        "iff|implies|perp|parallel|cdots|ldots|infty|partial|nabla|cup|cap|" +
        "subset|supset|subseteq|supseteq|emptyset|varnothing|forall|exists|" +
        "rightarrow|leftarrow|Rightarrow|Leftarrow|to|gets|mapsto|angle|triangle|" +
        "degree|prime|le|ge|ne|leqslant|geqslant|mid|odot|complement|propto|" +
        "langle|rangle|neg|dots|cong|int|gg|ll|bmod|quad|qquad|nmid|nparallel|" +
        "because|therefore|ell|ast|star|oplus|otimes|wedge|vee|land|lor|ni|" +
        "setminus|smallsetminus|circ|uparrow|downarrow|rightleftharpoons|" +
        "colon|frown|xrightarrow|xrightleftharpoons|xlongequal|overset|ddot|" +
        "pmod)(?![A-Za-z]))")

    private fun parse(raw: String): List<Node> {
        val s = DOUBLE_ESCAPED_COMMAND.replace(raw) { BS.toString() }
        return normalizeNodes(Parser(s.toCharArray()).parse(), prose = false)
    }

    /**
     * 散文 + $...$ 公式混合文本 → 统一节点流（与 renderMixed 同一切分规则）。
     * LatexText 行内排版、MathFormula 独立公式、PDF 富绘制共用，保证
     * 题目/图注/答案/公式搜索/拍照/复习/PDF 公式规范完全一致。
     */
    internal fun mixedNodes(s: String): List<Node> {
        if (s.isEmpty()) return emptyList()
        val out = mutableListOf<Node>()
        val parts = normalizePlainScripts(decodeEntities(s)).split('$')
        for ((idx, seg) in parts.withIndex()) {
            if (seg.isEmpty()) continue
            out.addAll(
                when {
                    idx % 2 == 1 -> nodes(seg)
                    segHasLatex(seg) -> nodes(seg)
                    else -> proseNodes(seg)
                }
            )
        }
        return out
    }

    fun plain(latex: String): String = plainNodes(parse(latex))

    internal fun nodes(latex: String): List<Node> = parse(latex)

    internal fun plainNodesPub(nodes: List<Node>): String = plainNodes(nodes)

    /** 纯散文段的节点：逐字 Txt + 公式规范归一化（散文规则，见 convertSlashFractions）。 */
    internal fun proseNodes(seg: String): List<Node> =
    normalizeNodes(seg.map { Node.Txt(it.toString())}, prose = true)

    internal fun segHasLatex(seg: String): Boolean =
    seg.contains(BS) || seg.contains('^') || segContainsSubscript(seg)

    private fun plainNodes(nodes: List<Node>): String {
        val sb = StringBuilder()
        for (node in nodes) {
            when (node) {
                is Node.Txt -> sb.append(node.s)
                is Node.Group -> sb.append(plainNodes(node.children))
                is Node.Sub -> sb.append(scriptText(node.children, SUB_MAP, "₍", "₎"))
                is Node.Sup -> {
                    // 度数符号本身已是上标形态，不再套 ⁽⁾
                    val raw = plainNodes(node.children)
                    sb.append(if (raw == "°") "°" else scriptText(node.children, SUP_MAP, "⁽", "⁾"))
                }
                is Node.Frac -> sb.append(fracPlain(node))
                is Node.Sqrt -> {
                    val inner = plainNodes(node.children)
                    // 简单被开方数不带括号：√3 而非 √(3)；复合式保留 √(2gh)
                    val simple = inner.matches(
                        Regex("^[0-9]+(\\.[0-9]+)?$|^[A-Za-zα-ωΑ-Ω]$"))
                    if (simple) sb.append("√").append(inner)
                    else sb.append("√(").append(inner).append(")")
                }
                is Node.Sum -> {
                    sb.append("∑")
                    if (node.sub!= null) sb.append(scriptText(node.sub, SUB_MAP, "₍", "₎"))
                    if (node.sup!= null) sb.append(scriptText(node.sup, SUP_MAP, "⁽", "⁾"))
                }
                is Node.Vec -> {
                    val txt = plainNodes(node.children)
                    sb.append(txt)
                    if (txt.isNotEmpty()) sb.append(COMBINING_ARROW)
                }
                is Node.Blackboard -> {
                    val txt = plainNodes(node.children)
                    sb.append(BLACKBOARD[txt]?: txt)
                }
                is Node.Cases -> {
                    val body = node.rows.joinToString("；") { plainNodes(it).trim()}
                    // 纯文本方程组用 ⎧⎩ 标大括号，不用 {}（裸露花括号视为乱码）
                    if (node.brace) sb.append("⎧").append(body).append("⎩")
                    else sb.append(body)
                }
            }
        }
        return sb.toString()
    }

    /**
     * 纯文本分数：上标⁄下标，如 ¹⁄₂、√3⁄₂、ᵃ⁺ᵇ⁄₍c+d₎、ˣ⁄y。
     * 能全部映射为上/下标字符就映射；简单单项映射不了（如 y 无下标字形）
     * 原样写在 ⁄ 后；复合式映射不了用 ⁽⁾/₍₎ 整段包裹保分组。不再写 (a)/(b)。
     */
    private fun fracPlain(node: Node.Frac): String {
        val num = plainNodes(node.num).trim()
        val den = plainNodes(node.den).trim()
        return scriptSide(num, SUP_MAP, "⁽", "⁾") + FRACTION_SLASH +
        scriptSide(den, SUB_MAP, "₍", "₎")
    }

    private fun scriptSide(s: String, map: Map<Char, Char>, open: String, close: String): String {
        if (s.isEmpty()) return s
        if (s.all { it == ' ' || map.containsKey(it)}) {
            return s.map { if (it == ' ') ' ' else map.getValue(it)}.joinToString("")
        }
        val simpleTerm = s.matches(Regex("^[A-Za-z0-9.√ℓα-ωΑ-Ω°]+$"))
        return if (simpleTerm) s else open + s + close
    }

    // 无 Unicode 下标/上标的字符（如 q、甲）整段用 ₍₎ / ⁽⁾ 包裹，不丢失上下标信息
    private fun scriptText(nodes: List<Node>, map: Map<Char, Char>, open: String, close: String): String {
        val raw = plainNodes(nodes)
        if (raw.all { it == ' ' || map.containsKey(it)}) {
            return raw.map { if (it == ' ') ' ' else map.getValue(it)}.joinToString("")
        }
        return open + raw + close
    }

    // ---------- 纯文本斜杠分数 → 上下分数节点 ----------

    // 单位符号（分子分母都是单位才排除，如 m/s、km/h、mol/L、g/mol；
    // F/m、v/t、W/t 这类变量公式照常转上下。单字母歧义单位 C/F/H/T/K/V/A
    // 不入表，避免 L/C、U/I 等公式被误判为单位。）
    private val UNITS = setOf(
        "m", "km", "cm", "mm", "nm", "s", "ms", "min", "h", "g", "kg", "mg",
        "mol", "mmol", "L", "mL", "J", "kJ", "W", "kW", "N", "Pa", "kPa",
        "Hz", "Ω", "rad", "eV", "atm"
    )

    private fun isCollectableTxt(node: Node): Boolean {
        if (node !is Node.Txt || node.s.isEmpty() || node.s.isBlank()) return false
        return node.s.all { ch ->
            // 只收 ASCII 字母数字：汉字 isLetterOrDigit 为真，不排除会把「概率为1/2」的分子吞成「概率为1」
            ch in 'a'..'z' || ch in 'A'..'Z' || ch in '0'..'9' || ch == '.' || ch == '√' || ch == 'ℓ' || ch == '°' ||
            ch in 'α'..'ω' || ch in 'Α'..'Ω' ||
            ch in "⁰¹²³⁴⁵⁶⁷⁸⁹₀₁₂₃₄₅₆₇₈₉"
        }
    }

    private fun isBlankTxt(node: Node): Boolean = node is Node.Txt && node.s.isBlank()

    /**
     * 把节点流里的斜杠分数转成 Frac 节点：1/2、√3/2、(a+b)/(c+d)、x/y、
     * f(x)/g(x)、x_1/2、1/√2 等。递归进分组/根号/方程组行内部。
     * prose=true 为纯散文段，额外排除英文 and/or、true/false（多字母/多字母）、
     * 日期 12/13日、年月 2026/12；单位 m/s 等两种语境都排除。
     */
    private fun convertSlashFractions(nodes: List<Node>, prose: Boolean): List<Node> {
        val mapped = nodes.map { node ->
            when (node) {
                is Node.Group -> Node.Group(convertSlashFractions(node.children, prose))
                is Node.Frac -> Node.Frac(
                    convertSlashFractions(node.num, prose),
                    convertSlashFractions(node.den, prose))
                is Node.Sqrt -> Node.Sqrt(convertSlashFractions(node.children, prose))
                is Node.Vec -> Node.Vec(convertSlashFractions(node.children, prose))
                is Node.Sub -> Node.Sub(convertSlashFractions(node.children, prose))
                is Node.Sup -> Node.Sup(convertSlashFractions(node.children, prose))
                is Node.Cases -> Node.Cases(
                    node.rows.map { convertSlashFractions(it, prose)}, node.brace)
                is Node.Sum -> Node.Sum(
                    node.sub?.let { convertSlashFractions(it, prose)},
                    node.sup?.let { convertSlashFractions(it, prose)})
                else -> node
            }
        }
        val out = mutableListOf<Node>()
        var i = 0
        while (i < mapped.size) {
            val node = mapped[i]
            if (node is Node.Txt && node.s == "/") {
                val numExtract = extractNumerator(out)
                val denExtract = extractDenominator(mapped, i + 1)
                if (numExtract!= null && denExtract!= null) {
                    val (numNodes, removeCount) = numExtract
                    val (denNodes, endIdx) = denExtract
                    if (!isExcludedFraction(numNodes, denNodes, prose, mapped.getOrNull(endIdx))) {
                        repeat(removeCount) { out.removeAt(out.lastIndex)}
                        out.add(Node.Frac(numNodes, denNodes))
                        i = endIdx
                        continue
                    }
                }
            }
            out.add(node)
            i++
        }
        return out
    }

    /** 从已输出尾部取分子，返回 (分子节点, 需从 out 尾部移除的节点数)。 */
    private fun extractNumerator(out: List<Node>): Pair<List<Node>, Int>? {
        var end = out.size
        while (end > 0 && isBlankTxt(out[end - 1])) end--
        if (end == 0) return null
        return when (val last = out[end - 1]) {
            is Node.Txt -> when {
                last.s == ")" -> {
                    var depth = 0
                    var match = -1
                    for (k in end - 1 downTo 0) {
                        val n = out[k]
                        if (n is Node.Txt && n.s == ")") depth++
                        if (n is Node.Txt && n.s == "(") {
                            depth--
                            if (depth == 0) {
                                match = k
                                break
                            }
                        }
                    }
                    if (match < 0) null
                    else {
                        // f(x)/…、sin(x)/…、2(a+b)/…：括号前的函数名/系数并入分子
                        var ext = match
                        while (ext > 0 && isCollectableTxt(out[ext - 1])) ext--
                        // 纯括号分子 (a+b)/… 去掉外层括号再上下排；f(x)/… 保留
                        (if (ext == match) out.subList(match + 1, end - 1).toList()
                            else out.subList(ext, end).toList()) to (out.size - ext)
                    }
                }
                isCollectableTxt(last) -> {
                    var start = end
                    while (start > 0 && isCollectableTxt(out[start - 1])) start--
                    val num = out.subList(start, end).toList()
                    val text = plainNodes(num)
                    if (text.startsWith(".") || text.endsWith(".")) null
                    else num to (out.size - start)
                }
                else -> null
            }
            is Node.Sub, is Node.Sup -> {
                // x_1/2：底数 + 上下标整体作分子
                if (end < 2) null
                else {
                    val base = extractNumerator(out.subList(0, end - 1))?: return null
                    val start = (end - 1) - base.second
                    (base.first + last) to (out.size - start)
                }
            }
            is Node.Sqrt, is Node.Frac, is Node.Vec, is Node.Group,
            is Node.Blackboard, is Node.Sum, is Node.Cases ->
            listOf(last) to (out.size - (end - 1))
        }
    }

    /** 从 nodes[start] 起取分母，返回 (分母节点, 分母之后的下标)。 */
    private fun extractDenominator(nodes: List<Node>, start: Int): Pair<List<Node>, Int>? {
        var i = start
        while (i < nodes.size && isBlankTxt(nodes[i])) i++
        if (i >= nodes.size) return null
        val first = nodes[i]
        fun withTrailingScript(den: List<Node>, end: Int): Pair<List<Node>, Int> =
        if (end < nodes.size && (nodes[end] is Node.Sub || nodes[end] is Node.Sup)) {
            (den + nodes[end]) to (end + 1)
        } else den to end
        return when {
            first is Node.Txt && first.s == "(" -> {
                var depth = 0
                var match = -1
                for (k in i until nodes.size) {
                    val n = nodes[k]
                    if (n is Node.Txt && n.s == "(") depth++
                    if (n is Node.Txt && n.s == ")") {
                        depth--
                        if (depth == 0) {
                            match = k
                            break
                        }
                    }
                }
                if (match < 0) null
                else {
                    val inner = nodes.subList(i + 1, match).toList()
                    if (inner.isEmpty()) null
                    else if (match + 1 < nodes.size &&
                        (nodes[match + 1] is Node.Sub || nodes[match + 1] is Node.Sup)) {
                        // (c+d)² 作分母保留括号，避免读成 c+d²
                        (listOf(Node.Txt("(")) + inner + Node.Txt(")") +
                            nodes[match + 1]) to (match + 2)
                    } else inner to (match + 1)
                }
            }
            first is Node.Sqrt || first is Node.Frac || first is Node.Vec ||
            first is Node.Group || first is Node.Blackboard ||
            first is Node.Sum || first is Node.Cases ->
            withTrailingScript(listOf(first), i + 1)
            isCollectableTxt(first) -> {
                var j = i
                while (j < nodes.size && isCollectableTxt(nodes[j])) {
                    // 小数点只在后跟数字时并入（1/2.5 转，1/2. 句号不并入）
                    if ((nodes[j] as Node.Txt).s == "." &&
                        (j + 1 >= nodes.size ||!isCollectableTxt(nodes[j + 1]))) break
                    j++
                }
                var den: List<Node> = nodes.subList(i, j).toList()
                val text = plainNodes(den)
                if (text.startsWith(".") || text.endsWith(".")) return null
                // f(x) 作分母：函数名后的括号整体并入
                if (text.all { it.isLetter()} && j < nodes.size &&
                    nodes[j] is Node.Txt && (nodes[j] as Node.Txt).s == "(") {
                    var depth = 0
                    var match = -1
                    for (k in j until nodes.size) {
                        val n = nodes[k]
                        if (n is Node.Txt && n.s == "(") depth++
                        if (n is Node.Txt && n.s == ")") {
                            depth--
                            if (depth == 0) {
                                match = k
                                break
                            }
                        }
                    }
                    if (match >= 0) {
                        den = den + nodes.subList(j, match + 1)
                        j = match + 1
                    }
                }
                withTrailingScript(den, j)
            }
            else -> null
        }
    }

    private fun isExcludedFraction(
        num: List<Node>, den: List<Node>, prose: Boolean, next: Node?
    ): Boolean {
        val numText = plainNodes(num).trim()
        val denText = plainNodes(den).trim()
        if (numText.isEmpty() || denText.isEmpty()) return true
        if (!numText.any { it.isLetterOrDigit()} ||
            !denText.any { it.isLetterOrDigit()}) return true
        // 单位：5m/s、10km/h、2mol/L、m/s²——分子去掉数值前缀后与分母同为单位
        val numUnit = numText.replace(Regex("^[0-9]+(\\.[0-9]+)?"), "")
        val denUnit = denText.trimEnd('²', '³', '⁻', '¹', '⁴', '⁵')
        if (numUnit in UNITS && denUnit in UNITS) return true
        if (prose) {
            // 英文 and/or、true/false、AB/CD 线段比：多字母/多字母不转
            // （公式语境 $…$ 内照常转；散文里 AB/CD 的取舍见报告）
            if (numText.all { it.isLetter()} && denText.all { it.isLetter()} &&
                (numText.length > 1 || denText.length > 1)) return true
            // 日期 12/13日、年月 2026/12 不转
            if (next is Node.Txt && (next.s == "日" || next.s == "月") &&
                numText.all { it.isDigit()} && denText.all { it.isDigit()}) return true
            if (numText.length == 4 && numText.all { it.isDigit()} &&
                (denText.toIntOrNull() ?: -1) in 1..12) return true
        }
        return false
    }

    /** HTML 实体解码（防御层）：数据层已由闸门脚本拦截，残留实体也不乱码。 */
    fun decodeEntities(s: String): String {
        if (!s.contains('&')) return s
        var out = s
        val named = listOf(
            "&lt;" to "<", "&gt;" to ">", "&quot;" to "\"", "&apos;" to "′",
            "&nbsp;" to " ", "&le;" to "≤", "&ge;" to "≥", "&ne;" to "≠",
            "&times;" to "×", "&divide;" to "÷", "&plusmn;" to "±",
            "&deg;" to "°", "&prime;" to "′", "&middot;" to "·",
            "&hellip;" to "…", "&amp;" to "&"
        )
        for ((k, v) in named) out = out.replace(k, v)
        out = Regex("&#(x[0-9a-fA-F]+|[0-9]+);").replace(out) { m ->
            val body = m.groupValues[1]
            val code = if (body.startsWith("x")) body.drop(1).toIntOrNull(16)
            else body.toIntOrNull()
            when {
                code == 39 -> "′"
                code!= null && code in 0..0x10FFFF -> String(Character.toChars(code))
                else -> ""
            }
        }
        return out
    }

    // 散文混排：$...$ 段按公式转；其余段含反斜杠或 _ / ^ 记号时整段按公式转，
    // 纯散文段做斜杠分数转换（1/2 → ¹⁄₂，单位/英文/日期不转），其余原文。
    fun renderMixed(s: String): String {
        if (s.isEmpty()) return ""
        // 独立变量 l 显示为 ℓ，与大写 I / 数字 1 彻底区分（侧棱长为 ℓ）
        return plainNodes(mixedNodes(s))
            .replace(Regex("(?<![A-Za-z])l(?![A-Za-z])"), "ℓ")
    }


    // ---------- 公式规范归一化：Unicode 分数 / 上下标字形 / √ / 底数括号 ----------

    // Unicode 分数字形 → (分子, 分母)：½ 一律横杠上下，不再原样显示字形
    private val VULGAR_FRACTIONS = mapOf(
        '½' to ("1" to "2"), '⅓' to ("1" to "3"), '⅔' to ("2" to "3"),
        '¼' to ("1" to "4"), '¾' to ("3" to "4"),
        '⅕' to ("1" to "5"), '⅖' to ("2" to "5"), '⅗' to ("3" to "5"),
        '⅘' to ("4" to "5"), '⅙' to ("1" to "6"), '⅚' to ("5" to "6"),
        '⅛' to ("1" to "8"), '⅜' to ("3" to "8"), '⅝' to ("5" to "8"),
        '⅞' to ("7" to "8"), '⅐' to ("1" to "7"), '⅑' to ("1" to "9"),
        '⅒' to ("1" to "10")
    )

    // 上标字形 → 普通字符（x²、10⁻¹⁰ 转真 Sup，指数落在右上角）
    private val SUP_GLYPHS = mapOf(
        '⁰' to '0', '¹' to '1', '²' to '2', '³' to '3', '⁴' to '4',
        '⁵' to '5', '⁶' to '6', '⁷' to '7', '⁸' to '8', '⁹' to '9',
        '⁺' to '+', '⁻' to '-', '⁼' to '=', '⁽' to '(', '⁾' to ')',
        'ᵃ' to 'a', 'ᵇ' to 'b', 'ᶜ' to 'c', 'ᵈ' to 'd', 'ᵉ' to 'e',
        'ᶠ' to 'f', 'ᵍ' to 'g', 'ʰ' to 'h', 'ⁱ' to 'i', 'ʲ' to 'j',
        'ᵏ' to 'k', 'ˡ' to 'l', 'ᵐ' to 'm', 'ⁿ' to 'n', 'ᵒ' to 'o',
        'ᵖ' to 'p', 'ʳ' to 'r', 'ˢ' to 's', 'ᵗ' to 't', 'ᵘ' to 'u',
        'ᵛ' to 'v', 'ʷ' to 'w', 'ˣ' to 'x', 'ʸ' to 'y', 'ᶻ' to 'z',
        'ᴬ' to 'A', 'ᴮ' to 'B', 'ᴰ' to 'D', 'ᴱ' to 'E', 'ᴳ' to 'G',
        'ᴴ' to 'H', 'ᴵ' to 'I', 'ᴶ' to 'J', 'ᴷ' to 'K', 'ᴸ' to 'L',
        'ᴹ' to 'M', 'ᴺ' to 'N', 'ᴼ' to 'O', 'ᴾ' to 'P', 'ᴿ' to 'R',
        'ᵀ' to 'T', 'ᵁ' to 'U', 'ⱽ' to 'V', 'ᵂ' to 'W',
        'ᵅ' to 'α', 'ᵝ' to 'β', 'ᵞ' to 'γ', 'ᵟ' to 'δ', 'ᵋ' to 'ε',
        'ᶿ' to 'θ', 'ᶥ' to 'ι', 'ᵠ' to 'φ', 'ᵡ' to 'χ'
    )

    // 下标字形 → 普通字符（v₀、log₂ 的 ₂ 转真 Sub，log 底数落在右下角）
    private val SUB_GLYPHS = mapOf(
        '₀' to '0', '₁' to '1', '₂' to '2', '₃' to '3', '₄' to '4',
        '₅' to '5', '₆' to '6', '₇' to '7', '₈' to '8', '₉' to '9',
        '₊' to '+', '₋' to '-', '₌' to '=', '₍' to '(', '₎' to ')',
        'ₐ' to 'a', 'ₑ' to 'e', 'ₕ' to 'h', 'ᵢ' to 'i', 'ₖ' to 'k',
        'ₗ' to 'l', 'ₘ' to 'm', 'ₙ' to 'n', 'ₒ' to 'o', 'ₚ' to 'p',
        'ᵣ' to 'r', 'ₛ' to 's', 'ₜ' to 't', 'ᵤ' to 'u', 'ᵥ' to 'v',
        'ₓ' to 'x', 'ᵦ' to 'β', 'ᵧ' to 'γ', 'ᵨ' to 'ρ', 'ᵩ' to 'φ',
        'ᵪ' to 'χ'
    )

    /**
     * 节点管线总入口：归一化（Unicode 分数/上下标字形/√ 覆盖）→ 斜杠分数
     * 转上下 → 分数/小数底数加括号。parse 与 proseNodes 都走这里，
     * 容器节点（Frac/Sqrt/Sub/Sup/Group/Cases…）内部递归同一管线，
     * 故 \frac{½}{2}、\sqrt{½}、log_{½}、cases 行内同样生效。
     */
    private fun normalizeNodes(nodes: List<Node>, prose: Boolean): List<Node> =
        wrapPowerBases(convertSlashFractions(normalizeSequence(nodes, prose), prose))

    private fun normalizeSequence(nodes: List<Node>, prose: Boolean): List<Node> {
        // 容器内部先递归归一化
        val mapped = nodes.map { node ->
            when (node) {
                is Node.Group -> Node.Group(normalizeNodes(node.children, prose))
                is Node.Sub -> Node.Sub(normalizeNodes(node.children, prose))
                is Node.Sup -> Node.Sup(normalizeNodes(node.children, prose))
                is Node.Frac -> Node.Frac(
                    normalizeNodes(node.num, prose), normalizeNodes(node.den, prose))
                is Node.Sqrt -> Node.Sqrt(normalizeNodes(node.children, prose))
                is Node.Vec -> Node.Vec(normalizeNodes(node.children, prose))
                is Node.Blackboard ->
                    Node.Blackboard(normalizeNodes(node.children, prose))
                is Node.Cases -> Node.Cases(
                    node.rows.map { normalizeNodes(it, prose) }, node.brace)
                is Node.Sum -> Node.Sum(
                    node.sub?.let { normalizeNodes(it, prose) },
                    node.sup?.let { normalizeNodes(it, prose) })
                is Node.Txt -> node
            }
        }
        // 原子化：Txt 逐字拆开，½ 等转 Frac，分数斜线 ⁄/∕ 归一为 /
        val atomic = mutableListOf<Node>()
        for (node in mapped) {
            if (node is Node.Txt) {
                for (ch in node.s) {
                    val vulgar = VULGAR_FRACTIONS[ch]
                    when {
                        vulgar != null -> atomic.add(
                            Node.Frac(
                                listOf(Node.Txt(vulgar.first)),
                                listOf(Node.Txt(vulgar.second))))
                        ch == '⁄' || ch == '∕' -> atomic.add(Node.Txt("/"))
                        else -> atomic.add(Node.Txt(ch.toString()))
                    }
                }
            } else {
                atomic.add(node)
            }
        }
        // 上/下标字形连排合并为真 Sup/Sub；¹⁄₂ 形态整体转横杠分数
        val scripted = mutableListOf<Node>()
        var i = 0
        while (i < atomic.size) {
            val node = atomic[i]
            val glyph = (node as? Node.Txt)?.s?.singleOrNull()
            when {
                glyph != null && SUP_GLYPHS.containsKey(glyph) -> {
                    val run = StringBuilder()
                    var j = i
                    while (j < atomic.size) {
                        val g = (atomic[j] as? Node.Txt)?.s?.singleOrNull()
                        val plain = g?.let { SUP_GLYPHS[it] } ?: break
                        run.append(plain)
                        j++
                    }
                    // ¹⁄₂：上标串 + / + 下标串 → Frac（横杠上下）
                    val denRun = StringBuilder()
                    var k = j
                    if (k < atomic.size && atomic[k] == Node.Txt("/")) {
                        k++
                        while (k < atomic.size) {
                            val g = (atomic[k] as? Node.Txt)?.s?.singleOrNull()
                            val plain = g?.let { SUB_GLYPHS[it] } ?: break
                            denRun.append(plain)
                            k++
                        }
                    }
                    if (denRun.isNotEmpty()) {
                        scripted.add(
                            Node.Frac(
                                listOf(Node.Txt(run.toString())),
                                listOf(Node.Txt(denRun.toString()))))
                        i = k
                    } else {
                        scripted.add(Node.Sup(listOf(Node.Txt(run.toString()))))
                        i = j
                    }
                }
                glyph != null && SUB_GLYPHS.containsKey(glyph) -> {
                    val run = StringBuilder()
                    var j = i
                    while (j < atomic.size) {
                        val g = (atomic[j] as? Node.Txt)?.s?.singleOrNull()
                        val plain = g?.let { SUB_GLYPHS[it] } ?: break
                        run.append(plain)
                        j++
                    }
                    scripted.add(Node.Sub(listOf(Node.Txt(run.toString()))))
                    i = j
                }
                else -> {
                    scripted.add(node)
                    i++
                }
            }
        }
        return consumeRadicals(scripted, prose)
    }

    /**
     * √ 字形 → Sqrt 节点，横线覆盖全部被开方数：
     * √(2h/g) 括号内整体（含内部分数）、√3、√2gh、√gr 单项式整体、
     * √a² 上标随被开方数、√½ 分数整体。此前 √ 只是普通字形，
     * 后面的式子不在根号横线之下。
     */
    private fun consumeRadicals(nodes: List<Node>, prose: Boolean): List<Node> {
        val out = mutableListOf<Node>()
        var i = 0
        while (i < nodes.size) {
            val node = nodes[i]
            if (node != Node.Txt("√") || i + 1 >= nodes.size) {
                out.add(node)
                i++
                continue
            }
            val next = nodes[i + 1]
            when {
                next == Node.Txt("(") -> {
                    var depth = 0
                    var match = -1
                    for (k in i + 1 until nodes.size) {
                        if (nodes[k] == Node.Txt("(")) depth++
                        if (nodes[k] == Node.Txt(")")) {
                            depth--
                            if (depth == 0) {
                                match = k
                                break
                            }
                        }
                    }
                    if (match < 0) {
                        out.add(node)
                        i++
                    } else {
                        val inner = nodes.subList(i + 2, match)
                        out.add(Node.Sqrt(normalizeNodes(inner, prose)))
                        i = match + 1
                    }
                }
                next is Node.Frac || next is Node.Sqrt || next is Node.Group ||
                next is Node.Vec || next is Node.Blackboard -> {
                    out.add(Node.Sqrt(listOf(next)))
                    i += 2
                }
                isCollectableTxt(next) && next != Node.Txt("√") -> {
                    var j = i + 1
                    while (j < nodes.size && isCollectableTxt(nodes[j]) &&
                        nodes[j] != Node.Txt("√")) j++
                    var radicand = nodes.subList(i + 1, j).toMutableList()
                    // 尾随句号不进根号（√3. 句末）
                    var trailingDot: Node? = null
                    if (radicand.size > 1 && radicand.last() == Node.Txt(".")) {
                        trailingDot = radicand.removeAt(radicand.lastIndex)
                        j--
                    }
                    // √3sinθ：函数名不进根号，只覆盖前面的单项式
                    val text = plainNodes(radicand)
                    val funcAt = listOf("sin", "cos", "tan", "cot", "log", "ln", "lg", "exp")
                        .mapNotNull { f ->
                            val at = text.indexOf(f, 1)
                            if (at > 0) at else null
                        }.minOrNull()
                    var remainder: List<Node> = emptyList()
                    if (funcAt != null) {
                        remainder = radicand.subList(funcAt, radicand.size).toList()
                        radicand = radicand.subList(0, funcAt).toMutableList()
                    }
                    // √f(x)：函数式整体进根号
                    if (remainder.isEmpty() && text.all { it.isLetter() } &&
                        j < nodes.size && nodes[j] == Node.Txt("(")) {
                        var depth = 0
                        var match = -1
                        for (k in j until nodes.size) {
                            if (nodes[k] == Node.Txt("(")) depth++
                            if (nodes[k] == Node.Txt(")")) {
                                depth--
                                if (depth == 0) {
                                    match = k
                                    break
                                }
                            }
                        }
                        if (match >= 0) {
                            radicand.addAll(nodes.subList(j, match + 1))
                            j = match + 1
                        }
                    }
                    // √a² / √x₁：上下标随被开方数一起在横线之下
                    if (remainder.isEmpty() && j < nodes.size &&
                        (nodes[j] is Node.Sup || nodes[j] is Node.Sub)) {
                        radicand.add(nodes[j])
                        j++
                    }
                    out.add(Node.Sqrt(radicand))
                    out.addAll(remainder)
                    trailingDot?.let { out.add(it) }
                    i = j
                }
                else -> {
                    out.add(node)
                    i++
                }
            }
        }
        return out
    }

    /**
     * 分数/小数作底数带指数时加括号：(½)²、(\frac{1}{2})^2、(0.5)²、(0.5)^x。
     * 已带括号的 (1/2)^2 底数是右括号，不重复加；整数/字母底数不加。
     */
    private fun wrapPowerBases(nodes: List<Node>): List<Node> {
        val mapped = nodes.map { node ->
            when (node) {
                is Node.Group -> Node.Group(wrapPowerBases(node.children))
                is Node.Sub -> Node.Sub(wrapPowerBases(node.children))
                is Node.Sup -> Node.Sup(wrapPowerBases(node.children))
                is Node.Frac -> Node.Frac(
                    wrapPowerBases(node.num), wrapPowerBases(node.den))
                is Node.Sqrt -> Node.Sqrt(wrapPowerBases(node.children))
                is Node.Vec -> Node.Vec(wrapPowerBases(node.children))
                is Node.Blackboard -> Node.Blackboard(wrapPowerBases(node.children))
                is Node.Cases -> Node.Cases(
                    node.rows.map { wrapPowerBases(it) }, node.brace)
                is Node.Sum -> Node.Sum(
                    node.sub?.let { wrapPowerBases(it) },
                    node.sup?.let { wrapPowerBases(it) })
                is Node.Txt -> node
            }
        }
        val out = mutableListOf<Node>()
        for (node in mapped) {
            if (node is Node.Sup && out.isNotEmpty()) {
                val prev = out.last()
                if (prev is Node.Frac) {
                    out[out.lastIndex] = Node.Txt("(")
                    out.add(prev)
                    out.add(Node.Txt(")"))
                } else {
                    // 小数底数：尾随 collectable 串以小数结尾（0.5、10.25、.5）
                    var start = out.size
                    while (start > 0 && isCollectableTxt(out[start - 1])) start--
                    val runText = plainNodes(out.subList(start, out.size))
                    val dec = Regex("""(?:\d+\.\d+|\.\d+)$""").find(runText)
                    if (dec != null) {
                        val decStart = out.size - dec.value.length
                        // 小数前若紧贴字母（如 a0.5 的系数写法）仍只括小数部分
                        if (decStart >= start) {
                            out.add(decStart, Node.Txt("("))
                            out.add(Node.Txt(")"))
                        }
                    }
                }
            }
            out.add(node)
        }
        return out
    }

    private fun segContainsSubscript(seg: String): Boolean {
        for (idx in seg.indices) {
            if (seg[idx] == '_' && idx + 1 < seg.length) {
                val next = seg[idx + 1]
                if (next.isLetter() || next.isDigit() || next == '{') return true
            }
        }
        return false
    }

    // ---------- 纯文本上下标规范化（线A 2026-12-16） ----------
    // 数据里大量化学式/离子/科学计数/变量下标是纯 ASCII（FeSO4、S2-、K+、
    // 1×103、t1、xB、sp3），此前原样显示上下标全丢。只处理 $...$ 外的散文段，
    // 转成 Unicode 上/下标字形后由 normalizeSequence 合并为真 Sup/Sub 节点；
    // 字母下标（N_A、x_B、K_a1）无字形，用 $...$ 插入后走公式管线。
    // 防误伤：元素符号白名单全 token 解析（英文词 Carbon/DNA 不转）、
    // 电荷符号后跟字母/数字不转（方程式 Fe+CuSO4 的 + 是加号）、
    // ×100 档位不转科学计数、URL 段跳过、log/ln 后的数字不转下标。

    private val ELEMENTS = setOf(
        "H", "He", "Li", "Be", "B", "C", "N", "O", "F", "Ne", "Na", "Mg", "Al",
        "Si", "P", "S", "Cl", "Ar", "K", "Ca", "Sc", "Ti", "V", "Cr", "Mn", "Fe",
        "Co", "Ni", "Cu", "Zn", "Ga", "Ge", "As", "Se", "Br", "Kr", "Rb", "Sr",
        "Y", "Zr", "Nb", "Mo", "Tc", "Ru", "Rh", "Pd", "Ag", "Cd", "In", "Sn",
        "Sb", "Te", "I", "Xe", "Cs", "Ba", "La", "Ce", "Pt", "Au", "Hg", "Tl",
        "Pb", "Bi", "Po", "At", "Rn", "Ra", "Th", "U", "Np", "Pu"
    )

    private fun subGlyphs(digits: String): String =
        digits.map { SUB_MAP[it] ?: it }.joinToString("")

    private fun supGlyphs(s: String): String =
        s.map { SUP_MAP[it] ?: if (it == '−') '⁻' else it }.joinToString("")

    /** 解析 s[start] 处的化学式，成功返回 (渲染文本, 结束下标)；无数字且无电荷返回 null。 */
    private fun parseFormula(s: String, start: Int, allowPlain: Boolean = false): Pair<String, Int>? {
        var i = start
        val out = StringBuilder()
        var elements = 0
        var hasDigit = false
        var lastDigitRun = "" // 最后一个元素/基团的数字串（电荷拆分用）
        var lastDigitOutStart = -1
        while (i < s.length) {
            val c = s[i]
            if (c == '(') {
                val close = s.indexOf(')', i)
                if (close < 0) break
                val inner = parseFormula(s, i + 1, allowPlain = true)
                if (inner == null || inner.second != close) break
                out.append('(').append(inner.first).append(')')
                i = close + 1
                elements++
                val dStart = i
                while (i < s.length && s[i].isDigit()) i++
                lastDigitRun = s.substring(dStart, i)
                lastDigitOutStart = out.length
                if (lastDigitRun.isNotEmpty()) {
                    hasDigit = true
                    out.append(subGlyphs(lastDigitRun))
                }
                continue
            }
            if (!c.isUpperCase()) break
            val two = if (i + 1 < s.length && s[i + 1].isLowerCase())
                s.substring(i, i + 2) else null
            val el = when {
                two != null && two in ELEMENTS -> two
                c.toString() in ELEMENTS -> c.toString()
                else -> break
            }
            out.append(el)
            i += el.length
            elements++
            val dStart = i
            while (i < s.length && s[i].isDigit()) i++
            lastDigitRun = s.substring(dStart, i)
            lastDigitOutStart = out.length
            if (lastDigitRun.isNotEmpty()) {
                hasDigit = true
                out.append(subGlyphs(lastDigitRun))
            }
        }
        if (elements == 0) return null
        // token 必须完整消费：后面紧跟 ASCII 字母说明是英文词/缩写，不转
        if (i < s.length && s[i].isLetter() && s[i].code < 128) return null
        // 电荷：公式后 + / -，且符号后不跟字母/数字（否则是方程式加号/减号）
        var charge = ""
        if (i < s.length && (s[i] == '+' || s[i] == '-') &&
            (i + 1 >= s.length || !(s[i + 1].isLetterOrDigit() && s[i + 1].code < 128))
        ) {
            val sign = s[i].toString()
            charge = when {
                // 单元素带数字：S2-、Fe3+、Cu2+ 数字是电荷量
                elements == 1 && lastDigitRun.length == 1 -> {
                    out.delete(lastDigitOutStart, out.length)
                    supGlyphs(lastDigitRun + sign)
                }
                // 多元素末位两位数：CO32-、SO42- 前一位下标、末位电荷量
                lastDigitRun.length >= 2 -> {
                    out.delete(lastDigitOutStart, out.length)
                    out.append(subGlyphs(lastDigitRun.dropLast(1)))
                    supGlyphs(lastDigitRun.takeLast(1) + sign)
                }
                // NH4+、K+、OH-：数字是下标，符号本身上标
                else -> supGlyphs(sign)
            }
            i++
        }
        if (!hasDigit && charge.isEmpty() && !allowPlain) return null
        return (out.toString() + charge) to i
    }

    private fun normalizeFormulas(seg: String): String {
        val out = StringBuilder()
        var i = 0
        while (i < seg.length) {
            val c = seg[i]
            val prevOk = i == 0 || !(seg[i - 1].isLetter() && seg[i - 1].code < 128)
            if (prevOk && (c.isUpperCase() || c == '(')) {
                val parsed = parseFormula(seg, i)
                if (parsed != null) {
                    out.append(parsed.first)
                    i = parsed.second
                    continue
                }
            }
            out.append(c)
            i++
        }
        return out.toString()
    }

    internal fun normalizePlainScripts(s: String): String {
        if (s.isEmpty()) return s
        val parts = s.split('$')
        return parts.mapIndexed { idx, seg ->
            if (idx % 2 == 1) seg else normalizePlainSegment(seg)
        }.joinToString("$")
    }

    private fun normalizePlainSegment(seg0: String): String {
        if (seg0.isBlank()) return seg0
        // URL 段不规范化（链接里的字母+数字不是下标）
        if (seg0.contains("://")) {
            return seg0.split(Regex("\\s+")).joinToString(" ") { tok ->
                if (tok.contains("://")) tok else normalizePlainSegment(tok)
            }
        }
        var seg = seg0
        val placeholders = mutableListOf<String>()
        fun protect(latex: String): String {
            placeholders.add(latex)
            return "\uE000${placeholders.lastIndex}\uE001"
        }
        // K_a / pK_a / K_sp 等字母下标先保护，避免变量下标规则误伤
        seg = Regex("""(?<![A-Za-z])(p?K)(sp|[abw])(\d)?(?![A-Za-z0-9])""")
            .replace(seg) { m ->
                val sub = m.groupValues[2] + m.groupValues[3]
                protect("$" + m.groupValues[1] + "_{" + sub + "}$")
            }
        // 阿伏加德罗常数 N_A：只认数字后/明确语境，生物 NA（去甲肾上腺素）不转
        seg = Regex("""(\d)NA(?![A-Za-z])""").replace(seg) { m ->
            m.groupValues[1] + protect("$" + "N_A" + "$")
        }
        seg = Regex("""(?<![A-Za-z])NA(?=为阿伏加德罗|表示阿伏加德罗|的值|个)""")
            .replace(seg) { protect("$" + "N_A" + "$") }
        // 变量字母下标 x_B / x_C（点位下标）；m_B、p_A 等只认等号语境防单位误伤
        seg = Regex("""(?<![A-Za-z])([xy])([A-Z])(?![A-Za-z])""").replace(seg) { m ->
            protect("$" + m.groupValues[1] + "_" + m.groupValues[2] + "$")
        }
        seg = Regex("""(?<![A-Za-z])([mvptFVUT])([A-Z])(?=\s*=)""").replace(seg) { m ->
            if (m.value == "pH") m.value
            else protect("$" + m.groupValues[1] + "_" + m.groupValues[2] + "$")
        }
        // 动能/势能 E_k / E_p
        seg = Regex("""(?<![A-Za-z])E([kp])(?![A-Za-z])""").replace(seg) { m ->
            protect("$" + "E_" + m.groupValues[1] + "$")
        }
        // 科学计数：1×103、1.5×105、2.4×10−4、1×10^-5（×100 档位指数为 0 不转）
        seg = Regex("""(\d+(?:\.\d+)?)\s*×\s*10(?:\^\{?([−-]?\d+)\}?|([−-]\d+)|([1-9]\d?))(?![0-9])""")
            .replace(seg) { m ->
                val exp = m.groupValues[2].ifEmpty { m.groupValues[3] }
                    .ifEmpty { m.groupValues[4] }
                if (exp.trimStart('−', '-').startsWith("0")) m.value
                else m.groupValues[1] + "×10" + supGlyphs(exp)
            }
        // 裸 10^3 / 10^{-5}
        seg = Regex("""(?<![0-9])10\^\{?([−-]?\d+)\}?""").replace(seg) { m ->
            "10" + supGlyphs(m.groupValues[1])
        }
        // 离子电荷 ^ 写法：SO4^2-、Cu^2+、H^+
        seg = Regex("""([A-Za-z0-9\)])\^(\d*[+-])""").replace(seg) { m ->
            m.groupValues[1] + supGlyphs(m.groupValues[2])
        }
        // 杂化 sp2/sp3、sp3d2、dsp2
        seg = Regex("""(?<![A-Za-z])(d?sp)([23])d([12])(?![0-9])""").replace(seg) { m ->
            m.groupValues[1] + supGlyphs(m.groupValues[2]) + "d" + supGlyphs(m.groupValues[3])
        }
        seg = Regex("""(?<![A-Za-z])(d?sp)([23])(?![0-9A-Za-z])""").replace(seg) { m ->
            m.groupValues[1] + supGlyphs(m.groupValues[2])
        }
        // 电子排布 1s2、2p6、3d5（数字是电子数，上标）
        seg = Regex("""(?<![A-Za-z0-9])([1-7][spdf])(\d{1,2})(?![0-9A-Za-z])""")
            .replace(seg) { m -> m.groupValues[1] + supGlyphs(m.groupValues[2]) }
        // 化学式/离子：FeSO4、S2-、K+、Ca(OH)2、CO32-
        seg = normalizeFormulas(seg)
        // 单位指数：5 m2、2.4 m3/s、kg/m3、m/s2
        seg = Regex("""(?<=[0-9]\s)(m|cm|mm|km)([23])(?![0-9A-Za-z])""").replace(seg) { m ->
            m.groupValues[1] + supGlyphs(m.groupValues[2])
        }
        seg = Regex("""(?<![A-Za-z0-9])(m|cm|mm|km)([23])(?=/)""").replace(seg) { m ->
            m.groupValues[1] + supGlyphs(m.groupValues[2])
        }
        seg = Regex("""(?<=/)(s|m|cm)([23])(?![0-9A-Za-z])""").replace(seg) { m ->
            m.groupValues[1] + supGlyphs(m.groupValues[2])
        }
        // 单位负指数：mol·L-1、kJ·mol-1、10 s-1
        seg = Regex("""(·[A-Za-z]+)-([12])(?![0-9A-Za-z])""").replace(seg) { m ->
            m.groupValues[1] + supGlyphs("-" + m.groupValues[2])
        }
        seg = Regex("""(?<=[0-9]\s)([A-Za-z]+)-([12])(?![0-9A-Za-z])""").replace(seg) { m ->
            m.groupValues[1] + supGlyphs("-" + m.groupValues[2])
        }
        // 变量数字下标：t1、v0、m1、x12、θ0（限 1-2 位，X100 类型号不转；
        // log2/ln2 的字母前有字母已被 (?<![A-Za-z]) 排除）
        seg = Regex("""(?<![A-Za-z0-9_])([A-Za-zα-ωΑ-Ω])(\d{1,2})(?![0-9A-Za-z])""")
            .replace(seg) { m -> m.groupValues[1] + subGlyphs(m.groupValues[2]) }
        // 还原字母下标占位
        seg = Regex("\uE000(\\d+)\uE001").replace(seg) { m ->
            placeholders[m.groupValues[1].toInt()]
        }
        return seg
    }

    // 兜底校验：渲染结果含裸露 _ \ {} 即不合格（cases 纯文本用 ⎧⎩，不触发）
    fun containsRawLatex(rendered: String): Boolean =
    rendered.contains('_') || rendered.contains(BS) || rendered.contains('{') || rendered.contains('}')
}

// ---------- LatexText 行内富排版：散文 + 公式流式混排 ----------

private sealed interface InlineAtom {
    data class Word(val text: String): InlineAtom
    data class Math(val nodes: List<Node>): InlineAtom
    object Space: InlineAtom
}

private class AtomBuilder {
    val atoms = mutableListOf<InlineAtom>()
    private var pendingOpen = ""

    fun addWord(text: String) {
        if (text.isEmpty()) return
        atoms.add(InlineAtom.Word(pendingOpen + text))
        pendingOpen = ""
    }

    fun addMath(nodes: List<Node>) {
        val ns = if (pendingOpen.isEmpty()) nodes
        else listOf(Node.Txt(pendingOpen)) + nodes
        pendingOpen = ""
        atoms.add(InlineAtom.Math(ns))
    }

    fun addSpace() {
        if (atoms.isNotEmpty() && atoms.last()!is InlineAtom.Space &&
            pendingOpen.isEmpty()) {
            atoms.add(InlineAtom.Space)
        }
    }

    /** 闭合标点/撇号/百分号贴回前一个原子，绝不落到行首。 */
    fun addClosing(text: String) {
        when (val last = atoms.lastOrNull()) {
            is InlineAtom.Word ->
            atoms[atoms.lastIndex] = InlineAtom.Word(last.text + text)
            is InlineAtom.Math ->
            atoms[atoms.lastIndex] = InlineAtom.Math(last.nodes + Node.Txt(text))
            else -> addWord(text)
        }
    }

    /** 开口标点/根号贴到下一个原子，绝不落到行尾。 */
    fun addOpening(text: String) {
        pendingOpen += text
    }

    /** 上下标并入前一个原子，换行不拆底数与上下标。 */
    fun addScript(node: Node) {
        when (val last = atoms.lastOrNull()) {
            is InlineAtom.Math ->
            atoms[atoms.lastIndex] = InlineAtom.Math(last.nodes + node)
            is InlineAtom.Word ->
            atoms[atoms.lastIndex] =
            InlineAtom.Math(listOf(Node.Txt(last.text), node))
            else -> addMath(listOf(node))
        }
    }

    fun finish(): List<InlineAtom> {
        if (pendingOpen.isNotEmpty()) {
            atoms.add(InlineAtom.Word(pendingOpen))
            pendingOpen = ""
        }
        while (atoms.lastOrNull() is InlineAtom.Space) atoms.removeAt(atoms.lastIndex)
        return atoms
    }
}

private val OPENING_TOKENS = setOf("\uFF08", "\u3010", "\u300C", "\u300E",
    "(", "[", "{", "\u3008", "\u300A", "\u201C", "\u2018", "\u221A")
private val CLOSING_TOKENS = setOf(
    "\uFF0C", "\u3002", "\uFF1B", "\uFF1A", "\u3001", "\uFF1F", "\uFF01",
    "\uFF09", "\u3011", "\u300D", "\u300F", ")", "]", "}", "\u3009", "\u300B",
    "\u201D", "\u2019", "%", "\u2032", ",", ".", "!", "?", ";", ":")

private fun isCjk(ch: Char): Boolean =
ch in '\u4E00'..'\u9FFF' || ch in '\u3400'..'\u4DBF' ||
ch in '\u3000'..'\u303F' || ch in '\uFF00'..'\uFF65'

private fun isWordChar(ch: Char): Boolean =
ch.isLetterOrDigit() || ch == 'ℓ' || ch in 'α'..'ω' || ch in 'Α'..'Ω' ||
ch in "⁰¹²³⁴⁵⁶⁷⁸⁹₀₁₂₃₄₅₆₇₈₉°"

/**
 * 文本切词（FlowRow 换行粒度）：汉字逐字、英文/数字整词（内部. / ' 不拆，
 * 如 3.14、and/or、m/s 整词），其余符号单字。超长词切块防溢出。
 */
private fun tokenizeText(s: String): List<String> {
    val tokens = mutableListOf<String>()
    var i = 0
    while (i < s.length) {
        val c = s[i]
        when {
            c.isWhitespace() -> {
                while (i < s.length && s[i].isWhitespace()) i++
                tokens.add(" ")
            }
            isCjk(c) -> {
                tokens.add(c.toString())
                i++
            }
            isWordChar(c) -> {
                val start = i
                while (i < s.length) {
                    val ch = s[i]
                    if (isWordChar(ch)) {
                        i++
                    } else if ((ch == '.' || ch == '/' || ch == '\'' || ch == '’') &&
                        i + 1 < s.length && isWordChar(s[i + 1]) && i > start) {
                        i++
                    } else break
                }
                var word = s.substring(start, i)
                // 独立变量 l 显示为 ℓ，与 I / 1 区分
                if (word == "l") word = "ℓ"
                while (word.length > 14) {
                    tokens.add(word.substring(0, 14))
                    word = word.substring(14)
                }
                tokens.add(word)
            }
            else -> {
                tokens.add(c.toString())
                i++
            }
        }
    }
    return tokens
}

private fun flattenNodes(nodes: List<Node>, builder: AtomBuilder) {
    val buf = StringBuilder()
    fun flush() {
        if (buf.isEmpty()) return
        for (token in tokenizeText(buf.toString())) {
            when {
                token == " " -> builder.addSpace()
                token in OPENING_TOKENS -> builder.addOpening(token)
                token in CLOSING_TOKENS -> builder.addClosing(token)
                else -> builder.addWord(token)
            }
        }
        buf.clear()
    }
    for (node in nodes) {
        when (node) {
            is Node.Txt -> buf.append(node.s)
            is Node.Group -> {
                flush()
                flattenNodes(node.children, builder)
            }
            is Node.Sub, is Node.Sup -> {
                flush()
                builder.addScript(node)
            }
            else -> {
                flush()
                builder.addMath(listOf(node))
            }
        }
    }
    flush()
}

/** 一段（无换行）散文+$...$公式 → 行内原子流。 */
private fun inlineAtoms(paragraph: String): List<InlineAtom> {
    val builder = AtomBuilder()
    flattenNodes(Latex.mixedNodes(paragraph), builder)
    return builder.finish()
}

/**
 * 全 App 统一的公式文本：行内富排版。散文与 $...$ 公式在 FlowRow 里流式
 * 混排换行；\frac 上下分数、根号横线、向量箭头、cases 大括号多行、
 * 上下标、纯文本斜杠分数转上下（单位/英文/日期除外）。纯文本原样通过。
 * 无障碍朗读用 renderMixed 纯文本作 contentDescription。
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun LatexText(
    raw: String,
    modifier: Modifier = Modifier,
    style: TextStyle = MaterialTheme.typography.bodyMedium
) {
    val fontSize = if (style.fontSize.isSpecified) style.fontSize.value else 16f
    val paragraphs = remember(raw) { raw.split('\n')}
    val paragraphAtoms = remember(raw) {
        paragraphs.map { if (it.isBlank()) null else inlineAtoms(it) }
    }
    val description = remember(raw) { Latex.renderMixed(raw)}
    Column(
        modifier.semantics(mergeDescendants = true) { contentDescription = description}
    ) {
        paragraphs.forEachIndexed { pIdx, paragraph ->
            if (paragraph.isBlank()) {
                if (pIdx!= 0 && pIdx!= paragraphs.lastIndex) {
                    Spacer(Modifier.height((fontSize * 0.6f).dp))
                }
            } else {
                val atoms = paragraphAtoms[pIdx].orEmpty()
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(0.dp),
                    verticalArrangement = Arrangement.spacedBy(2.dp)
                ) {
                    atoms.forEach { atom ->
                        when (atom) {
                            is InlineAtom.Word -> Text(
                                atom.text,
                                style = style,
                                softWrap = false,
                                maxLines = 1,
                                modifier = Modifier.align(Alignment.CenterVertically)
                            )
                            is InlineAtom.Space -> Spacer(
                                Modifier.width((fontSize * 0.28f).dp)
                                    .align(Alignment.CenterVertically))
                            is InlineAtom.Math -> Row(
                                verticalAlignment = Alignment.CenterVertically,
                                modifier = Modifier.align(Alignment.CenterVertically)
                            ) {
                                atom.nodes.forEach { MathNodeView(it, fontSize, style)}
                            }
                        }
                    }
                }
            }
        }
    }
}

/**
 * 独立公式真排版（与 iOS MathFormulaView 对齐）：分数上下结构、横线只覆盖
 * 分子/分母较宽者并居中紧凑（IntrinsicSize.Max 定宽，绝不拉满整行）、
 * 根号顶线只覆盖被开方数、向量箭头在上方、cases 大括号多行、上/下标偏移。
 */
@Composable
fun MathFormula(raw: String, modifier: Modifier = Modifier, fontSize: Float = 17f) {
    val style = MaterialTheme.typography.bodyLarge
    // mixedNodes 与 LatexText/PDF 同管线：½、斜杠分数、√、log 下标、
    // 分数/小数底数括号在公式搜索里同样生效；超宽公式横向滚动不裁切。
    val nodes = remember(raw) { Latex.mixedNodes(raw) }
    Row(
        modifier.horizontalScroll(rememberScrollState()),
        verticalAlignment = Alignment.CenterVertically
    ) {
        nodes.forEach { MathNodeView(it, fontSize, style) }
    }
}

@Composable
private fun MathNodeRow(nodes: List<Node>, fontSize: Float, style: TextStyle) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        nodes.forEach { MathNodeView(it, fontSize, style)}
    }
}

@Composable
private fun MathText(text: String, fontSize: Float, style: TextStyle) {
    Text(
        if (text == "l") "ℓ" else text,
        style = style.copy(
        fontSize = fontSize.sp,
        lineHeight = (fontSize * 1.15f).sp
    ),
        softWrap = false,
        maxLines = 1
    )
}

@Composable
private fun MathNodeView(node: Node, fontSize: Float, style: TextStyle) {
    when (node) {
        is Node.Txt -> MathText(node.s, fontSize, style)
        is Node.Group -> MathNodeRow(node.children, fontSize, style)
        is Node.Sub -> Box(Modifier.offset(y = (fontSize * 0.22f).dp)) {
            MathNodeRow(node.children, fontSize * 0.7f, style)
        }
        is Node.Sup -> {
            if (Latex.plainNodesPub(node.children) == "°") {
                MathText("°", fontSize, style)
            } else {
                Box(Modifier.offset(y = (-fontSize * 0.32f).dp)) {
                    MathNodeRow(node.children, fontSize * 0.7f, style)
                }
            }
        }
        is Node.Frac -> Column(
            Modifier.width(IntrinsicSize.Max).padding(horizontal = 3.dp, vertical = 1.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            MathNodeRow(node.num, fontSize * 0.85f, style)
            Box(
                Modifier.fillMaxWidth().height(1.dp)
                    .background(LocalContentColor.current)
            )
            MathNodeRow(node.den, fontSize * 0.85f, style)
        }
        is Node.Sqrt -> SqrtView(node, fontSize, style)
        is Node.Sum -> Column(horizontalAlignment = Alignment.CenterHorizontally) {
            node.sup?.let { MathNodeRow(it, fontSize * 0.62f, style)}
            MathText("∑", fontSize, style)
            node.sub?.let { MathNodeRow(it, fontSize * 0.62f, style)}
        }
        is Node.Vec -> VecView(node, fontSize, style)
        is Node.Blackboard -> {
            val txt = Latex.plainNodesPub(node.children)
            MathText(BLACKBOARD[txt]?: txt, fontSize, style)
        }
        is Node.Cases -> CasesView(node, fontSize, style)
    }
}

/** 根号：Canvas 折线根号随被开方数高度拉伸，顶横线只覆盖被开方数宽度
 * （含分数等高内容时根号不再矮一截、横线不缺口）。 */
@Composable
private fun SqrtView(node: Node.Sqrt, fontSize: Float, style: TextStyle) {
    val color = LocalContentColor.current
    Row(
        Modifier.height(IntrinsicSize.Min).padding(horizontal = 1.dp),
        verticalAlignment = Alignment.Top
    ) {
        Canvas(Modifier.width((fontSize * 0.55f).dp).fillMaxHeight()) {
            val w = size.width
            val h = size.height
            val stroke = 1.4.dp.toPx()
            val path = Path().apply {
                moveTo(0f, h * 0.58f)
                lineTo(w * 0.32f, h * 0.58f)
                lineTo(w * 0.58f, h - stroke)
                lineTo(w * 0.92f, stroke)
                lineTo(w, stroke)
            }
            drawPath(path, color, style = Stroke(width = stroke, cap = StrokeCap.Round))
        }
        Column(Modifier.width(IntrinsicSize.Max)) {
            Box(
                Modifier.fillMaxWidth().height(1.dp)
                    .background(color)
            )
            MathNodeRow(node.children, fontSize, style)
        }
    }
}

/** 向量：箭头横线 + 箭头头画在字母正上方，宽度随内容（AB 两字母全覆盖）。 */
@Composable
private fun VecView(node: Node.Vec, fontSize: Float, style: TextStyle) {
    val color = LocalContentColor.current
    Column(
        Modifier.width(IntrinsicSize.Max).padding(horizontal = 1.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Canvas(Modifier.fillMaxWidth().height(6.dp)) {
            val y = size.height * 0.55f
            val xEnd = size.width - 1f
            val stroke = 1.4.dp.toPx()
            drawLine(color, Offset(0f, y), Offset(xEnd, y),
                strokeWidth = stroke, cap = StrokeCap.Round)
            val head = 4.5.dp.toPx()
            val dy = 2.4.dp.toPx()
            drawLine(color, Offset(xEnd, y), Offset(xEnd - head, y - dy),
                strokeWidth = stroke, cap = StrokeCap.Round)
            drawLine(color, Offset(xEnd, y), Offset(xEnd - head, y + dy),
                strokeWidth = stroke, cap = StrokeCap.Round)
        }
        MathNodeRow(node.children, fontSize, style)
    }
}

/** 方程组：左侧大括号（Canvas 贝塞尔）随行高拉伸，右侧多行左对齐。 */
@Composable
private fun CasesView(node: Node.Cases, fontSize: Float, style: TextStyle) {
    val color = LocalContentColor.current
    Row(
        Modifier.height(IntrinsicSize.Min).padding(horizontal = 2.dp, vertical = 1.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        if (node.brace) {
            Canvas(Modifier.width(9.dp).fillMaxHeight()) {
                val w = size.width
                val h = size.height
                val mid = h / 2f
                val path = Path().apply {
                    moveTo(w * 0.9f, 1f)
                    cubicTo(w * 0.3f, 1f, w * 0.45f, h * 0.16f, w * 0.45f, h * 0.33f)
                    cubicTo(w * 0.45f, h * 0.44f, w * 0.25f, h * 0.47f, 0f, mid)
                    cubicTo(w * 0.25f, h * 0.53f, w * 0.45f, h * 0.56f, w * 0.45f, h * 0.67f)
                    cubicTo(w * 0.45f, h * 0.84f, w * 0.3f, h - 1f, w * 0.9f, h - 1f)
                }
                drawPath(
                    path, color,
                    style = Stroke(width = 1.6.dp.toPx(), cap = StrokeCap.Round))
            }
            Spacer(Modifier.width(3.dp))
        }
        Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
            node.rows.forEach { row ->
                MathNodeRow(row, fontSize * 0.94f, style)
            }
        }
    }
}
