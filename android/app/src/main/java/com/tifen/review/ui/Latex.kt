// StudyBot v9.1 — 公式渲染（方案 ② 原生解析，与 iOS MathFormula.swift / 参考实现同表同规则）
// 全 App 统一入口：Latex.renderMixed（散文/条件/备注转 Unicode 纯文本，可换行）、
// LatexText（Compose 文本组件）。兜底规则：渲染结果绝不含裸露 _ \ { }。
package com.tifen.review.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private const val BS = '\u005C' // 反斜杠（用 Unicode 写法，避免源码里数反斜杠出错）

internal sealed interface Node {
    data class Txt(val s: String) : Node
    data class Group(val children: List<Node>) : Node
    data class Sub(val children: List<Node>) : Node
    data class Sup(val children: List<Node>) : Node
    data class Frac(val num: List<Node>, val den: List<Node>) : Node
    data class Sqrt(val children: List<Node>) : Node
    data class Sum(val sub: List<Node>?, val sup: List<Node>?) : Node
    data class Vec(val children: List<Node>) : Node
    data class Blackboard(val children: List<Node>) : Node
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
    "in" to "∈", "notin" to "∉", "cdot" to "·", "times" to "×", "div" to "÷", "pm" to "±",
    "mp" to "∓", "leq" to "≤", "geq" to "≥", "neq" to "≠", "approx" to "≈", "sim" to "∼",
    "simeq" to "≃", "iff" to "⇔", "implies" to "⇒", "perp" to "⊥", "parallel" to "∥",
    "cdots" to "⋯", "ldots" to "…", "infty" to "∞", "partial" to "∂", "nabla" to "∇",
    "cup" to "∪", "cap" to "∩", "subset" to "⊂", "supset" to "⊃", "subseteq" to "⊆",
    "emptyset" to "∅", "forall" to "∀", "exists" to "∃", "rightarrow" to "→",
    "leftarrow" to "←", "Rightarrow" to "⇒", "Leftarrow" to "⇐", "to" to "→",
    "angle" to "∠", "triangle" to "△", "degree" to "°", "prime" to "′",
    // 2026-12-13 字母乱码大修：此前缺 le/ge/dfrac 等常用命令，未知命令被静默
    // 丢弃，$3\\le l\\le3\\sqrt{3}$ 渲染成「3 l3√(3)」。与 iOS symbols 同步，
    // 新增命令须先过 scripts/garbled_text_audit.py 闸门（未知命令拦截入库）。
    "le" to "≤", "ge" to "≥", "ne" to "≠", "leqslant" to "≤", "geqslant" to "≥",
    "mid" to "|", "odot" to "⊙", "complement" to "∁", "propto" to "∝",
    "langle" to "⟨", "rangle" to "⟩", "neg" to "¬", "dots" to "…", "cong" to "≅",
    "int" to "∫", "gg" to "≫", "ll" to "≪", "bmod" to " mod ", "quad" to " ",
    "qquad" to "  ", "varnothing" to "∅", "nmid" to "∤", "nparallel" to "∦",
    "because" to "∵", "therefore" to "∴",
    // \circ 在本题库中只作角度单位（90^\circ），按度数渲染
    "circ" to "°"
)

private val BLACKBOARD = mapOf("N" to "ℕ", "Z" to "ℤ", "Q" to "ℚ", "R" to "ℝ", "C" to "ℂ")

private val WORDS = setOf(
    "sin", "cos", "tan", "cot", "sec", "csc", "log", "ln", "lg", "lim",
    "max", "min", "exp", "arcsin", "arccos", "arctan"
)

private val SUB_MAP = mapOf(
    '0' to '₀', '1' to '₁', '2' to '₂', '3' to '₃', '4' to '₄', '5' to '₅', '6' to '₆',
    '7' to '₇', '8' to '₈', '9' to '₉', '+' to '₊', '-' to '₋', '=' to '₌',
    '(' to '₍', ')' to '₎', 'a' to 'ₐ', 'e' to 'ₑ', 'h' to 'ₕ', 'i' to 'ᵢ',
    'k' to 'ₖ', 'l' to 'ₗ', 'm' to 'ₘ', 'n' to 'ₙ', 'o' to 'ₒ', 'p' to 'ₚ',
    'r' to 'ᵣ', 's' to 'ₛ', 't' to 'ₜ', 'u' to 'ᵤ', 'v' to 'ᵥ', 'x' to 'ₓ'
)

private val SUP_MAP = mapOf(
    '0' to '⁰', '1' to '¹', '2' to '²', '3' to '³', '4' to '⁴', '5' to '⁵', '6' to '⁶',
    '7' to '⁷', '8' to '⁸', '9' to '⁹', '+' to '⁺', '-' to '⁻', '=' to '⁼',
    '(' to '⁽', ')' to '⁾', 'a' to 'ᵃ', 'b' to 'ᵇ', 'c' to 'ᶜ', 'd' to 'ᵈ',
    'e' to 'ᵉ', 'f' to 'ᶠ', 'g' to 'ᵍ', 'h' to 'ʰ', 'i' to 'ⁱ', 'j' to 'ʲ',
    'k' to 'ᵏ', 'l' to 'ˡ', 'm' to 'ᵐ', 'n' to 'ⁿ', 'o' to 'ᵒ', 'p' to 'ᵖ',
    'r' to 'ʳ', 's' to 'ˢ', 't' to 'ᵗ', 'u' to 'ᵘ', 'v' to 'ᵛ', 'w' to 'ʷ',
    'x' to 'ˣ', 'y' to 'ʸ', 'z' to 'ᶻ'
)

private class Parser(private val chars: CharArray) {
    var i = 0
    var inCases = false

    fun parse(stop: Char? = null): List<Node> {
        val out = mutableListOf<Node>()
        while (i < chars.size) {
            val c = chars[i]
            if (stop != null && c == stop) {
                i++
                return out
            }
            when {
                c == BS -> out.addAll(command())
                c == '{' -> {
                    i++
                    out.add(Node.Group(parse('}')))
                }
                c == '_' -> {
                    i++
                    out.add(Node.Sub(scriptArg()))
                }
                c == '^' -> {
                    i++
                    out.add(Node.Sup(scriptArg()))
                }
                c == '\'' -> {
                    i++
                    out.add(Node.Txt("′"))
                }
                c == '&' && inCases -> {
                    i++
                    out.add(Node.Txt("，"))
                }
                else -> {
                    i++
                    out.add(Node.Txt(c.toString()))
                }
            }
        }
        return out
    }

    // 上/下标参数：{...} 分组、\命令（如 ^\circ、_\text{甲}）、单个字符
    private fun scriptArg(): List<Node> {
        if (i < chars.size && chars[i] == '{') {
            i++
            return parse('}')
        }
        if (i < chars.size && chars[i] == BS) return command()
        if (i < chars.size) {
            val ch = chars[i]
            i++
            return listOf(Node.Txt(ch.toString()))
        }
        return emptyList()
    }

    private fun braced(): List<Node> {
        if (i < chars.size && chars[i] == '{') {
            i++
            return parse('}')
        }
        return scriptArg()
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
                    while (i < chars.size && chars[i] != ']') index += chars[i++]
                    if (i < chars.size) i++
                }
                val root = Node.Sqrt(braced())
                if (index.isEmpty() || index == "2") listOf(root)
                else listOf(
                    Node.Txt(index.map { SUP_MAP[it] ?: it }.joinToString("")), root)
            }
            "bar", "overline" -> listOf(Node.Group(braced()), Node.Txt("\u0304"))
            "hat", "widehat" -> listOf(Node.Group(braced()), Node.Txt("\u0302"))
            "binom" -> {
                val n = braced(); val k = braced()
                listOf(Node.Txt("C"), Node.Sub(k), Node.Sup(n))
            }
            "begin" -> { braced(); inCases = true; listOf(Node.Txt("{")) }
            "end" -> { braced(); inCases = false; listOf(Node.Txt("}")) }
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
            "operatorname", "textbf", "textit" -> listOf(Node.Group(braced()))
            "mathbb" -> listOf(Node.Blackboard(braced()))
            "left", "right" -> emptyList() // 定界符本身随后作为普通字符出现
            "displaystyle", "textstyle", "limits", "nolimits" -> emptyList()
            else -> when {
                GREEK.containsKey(name) -> GREEK[name]?.let { listOf(Node.Txt(it)) } ?: emptyList()
                SYMBOLS.containsKey(name) -> SYMBOLS[name]?.let { listOf(Node.Txt(it)) } ?: emptyList()
                WORDS.contains(name) -> listOf(Node.Txt(name))
                else -> emptyList() // 未知命令直接丢弃命令名，绝不把反斜杠漏到界面上
            }
        }
    }
}

object Latex {
    private const val COMBINING_ARROW = "⃗"

    private fun parse(raw: String): List<Node> {
        // JSON 双重转义残留的双反斜杠先归一为单反斜杠（向量库 $...$ 段有此情况）
        var s = raw
        val dbl = "$BS$BS"
        while (s.contains(dbl)) s = s.replace(dbl, BS.toString())
        return Parser(s.toCharArray()).parse()
    }

    fun plain(latex: String): String = plainNodes(parse(latex))

    internal fun nodes(latex: String): List<Node> = parse(latex)

    internal fun plainNodesPub(nodes: List<Node>): String = plainNodes(nodes)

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
                is Node.Frac -> sb.append("(").append(plainNodes(node.num)).append(")/(")
                    .append(plainNodes(node.den)).append(")")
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
                    if (node.sub != null) sb.append(scriptText(node.sub, SUB_MAP, "₍", "₎"))
                    if (node.sup != null) sb.append(scriptText(node.sup, SUP_MAP, "⁽", "⁾"))
                }
                is Node.Vec -> {
                    val txt = plainNodes(node.children)
                    sb.append(txt)
                    if (txt.isNotEmpty()) sb.append(COMBINING_ARROW)
                }
                is Node.Blackboard -> {
                    val txt = plainNodes(node.children)
                    sb.append(BLACKBOARD[txt] ?: txt)
                }
            }
        }
        return sb.toString()
    }

    // 无 Unicode 下标/上标的字符（如 q、甲）用 ₍₎ / ⁽⁾ 包裹，不丢失上下标信息
    private fun scriptText(nodes: List<Node>, map: Map<Char, Char>, open: String, close: String): String {
        val raw = plainNodes(nodes)
        val sb = StringBuilder()
        for (ch in raw) {
            if (ch == ' ') {
                sb.append(' ')
                continue
            }
            val mapped = map[ch]
            if (mapped != null) sb.append(mapped) else sb.append(open).append(ch).append(close)
        }
        return sb.toString()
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
                code != null && code in 0..0x10FFFF -> String(Character.toChars(code))
                else -> ""
            }
        }
        return out
    }

    // 散文混排：$...$ 段按公式转；其余段含反斜杠或 _ / ^ 记号时整段按公式转，否则原文。
    fun renderMixed(s: String): String {
        if (s.isEmpty()) return ""
        val parts = decodeEntities(s).split('$')
        val sb = StringBuilder()
        for ((idx, seg) in parts.withIndex()) {
            if (idx % 2 == 1) {
                sb.append(plain(seg))
            } else if (seg.contains(BS) || seg.contains('^') || segContainsSubscript(seg)) {
                sb.append(plain(seg))
            } else {
                sb.append(seg)
            }
        }
        // 独立变量 l 显示为 ℓ，与大写 I / 数字 1 彻底区分（侧棱长为 ℓ）
        return sb.toString().replace(Regex("(?<![A-Za-z])l(?![A-Za-z])"), "ℓ")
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

    // 兜底校验：渲染结果含裸露 _ \ { } 即不合格
    fun containsRawLatex(rendered: String): Boolean =
        rendered.contains('_') || rendered.contains(BS) || rendered.contains('{') || rendered.contains('}')
}

/** 全 App 统一的公式文本：LaTeX 源码先转 Unicode 排版再显示。纯文本原样通过。 */
@Composable
fun LatexText(
    raw: String,
    modifier: Modifier = Modifier,
    style: TextStyle = MaterialTheme.typography.bodyMedium
) {
    Text(Latex.renderMixed(raw), modifier = modifier, style = style)
}

/**
 * 独立公式真排版（与 iOS MathFormulaView 对齐）：分数上下结构、横线只覆盖
 * 分子/分母较宽者并居中紧凑（IntrinsicSize.Max 定宽，绝不拉满整行）、
 * 根号顶线只覆盖被开方数、上/下标缩小并偏移。
 */
@Composable
fun MathFormula(raw: String, modifier: Modifier = Modifier, fontSize: Float = 17f) {
    Row(modifier, verticalAlignment = Alignment.CenterVertically) {
        Latex.nodes(raw).forEach { MathNodeView(it, fontSize) }
    }
}

@Composable
private fun MathNodeRow(nodes: List<Node>, fontSize: Float) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        nodes.forEach { MathNodeView(it, fontSize) }
    }
}

@Composable
private fun MathNodeView(node: Node, fontSize: Float) {
    when (node) {
        is Node.Txt -> Text(node.s, fontSize = fontSize.sp)
        is Node.Group -> MathNodeRow(node.children, fontSize)
        is Node.Sub -> Box(Modifier.offset(y = (fontSize * 0.22f).dp)) {
            MathNodeRow(node.children, fontSize * 0.7f)
        }
        is Node.Sup -> {
            if (Latex.plainNodesPub(node.children) == "°") {
                Text("°", fontSize = fontSize.sp)
            } else {
                Box(Modifier.offset(y = (-fontSize * 0.32f).dp)) {
                    MathNodeRow(node.children, fontSize * 0.7f)
                }
            }
        }
        is Node.Frac -> Column(
            Modifier.width(IntrinsicSize.Max).padding(horizontal = 3.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            MathNodeRow(node.num, fontSize * 0.85f)
            Box(
                Modifier.fillMaxWidth().height(1.dp)
                    .background(LocalContentColor.current)
            )
            MathNodeRow(node.den, fontSize * 0.85f)
        }
        is Node.Sqrt -> Row(verticalAlignment = Alignment.Top) {
            Text("√", fontSize = fontSize.sp)
            Column(Modifier.width(IntrinsicSize.Max)) {
                Box(
                    Modifier.fillMaxWidth().height(1.dp)
                        .background(LocalContentColor.current)
                )
                MathNodeRow(node.children, fontSize)
            }
        }
        is Node.Sum -> Column(horizontalAlignment = Alignment.CenterHorizontally) {
            node.sup?.let { MathNodeRow(it, fontSize * 0.62f) }
            Text("∑", fontSize = fontSize.sp)
            node.sub?.let { MathNodeRow(it, fontSize * 0.62f) }
        }
        is Node.Vec -> Text(
            Latex.plainNodesPub(node.children) + "⃗",
            fontSize = fontSize.sp
        )
        is Node.Blackboard -> {
            val txt = Latex.plainNodesPub(node.children)
            Text(BLACKBOARD[txt] ?: txt, fontSize = fontSize.sp)
        }
    }
}
