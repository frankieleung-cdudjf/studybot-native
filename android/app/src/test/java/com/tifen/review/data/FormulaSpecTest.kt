// 公式规范全局单测（2026-12-13，JVM 不联网）：
// Unicode 分数 ½ 等转横杠上下 Frac、斜杠分数转 Frac、指数右上角 Sup、
// 分数/小数底数括号、log 下标 Sub、√ 横线覆盖（Sqrt 节点）、
// 题目/答案/PDF/公式搜索/拍照/复习共用 Latex.mixedNodes 同一管线。
package com.tifen.review.data

import com.tifen.review.ui.Latex
import com.tifen.review.ui.Node
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class FormulaSpecTest {

    private fun allNodes(nodes: List<Node>): List<Node> {
        val out = mutableListOf<Node>()
        fun walk(ns: List<Node>) {
            for (n in ns) {
                out.add(n)
                when (n) {
                    is Node.Group -> walk(n.children)
                    is Node.Sub -> walk(n.children)
                    is Node.Sup -> walk(n.children)
                    is Node.Frac -> { walk(n.num); walk(n.den) }
                    is Node.Sqrt -> walk(n.children)
                    is Node.Vec -> walk(n.children)
                    is Node.Blackboard -> walk(n.children)
                    is Node.Cases -> n.rows.forEach { walk(it) }
                    is Node.Sum -> { n.sub?.let { walk(it) }; n.sup?.let { walk(it) } }
                    is Node.Txt -> Unit
                }
            }
        }
        walk(nodes)
        return out
    }

    @Test
    fun unicodeFractions_becomeStackedFrac() {
        for ((glyph, plain) in listOf(
            "½" to "¹⁄₂", "⅓" to "¹⁄₃", "¼" to "¹⁄₄", "¾" to "³⁄₄", "⅛" to "¹⁄₈"
        )) {
            val nodes = Latex.mixedNodes("值是${glyph}。")
            assertTrue(glyph, allNodes(nodes).any { it is Node.Frac })
            assertFalse(glyph, Latex.renderMixed("值是${glyph}。").contains(glyph))
            assertEquals("值是$plain。", Latex.renderMixed("值是${glyph}。"))
        }
        // 系数写法 ½gt²：分数整块 + g + t 的真上标
        val nodes = Latex.mixedNodes("y=h-½gt²")
        assertTrue(allNodes(nodes).any { it is Node.Frac })
        assertTrue(allNodes(nodes).any { it is Node.Sup })
    }

    @Test
    fun slashFractions_becomeStackedFrac_unitsKept() {
        assertTrue(allNodes(Latex.mixedNodes("概率为1/2")).any { it is Node.Frac })
        assertTrue(allNodes(Latex.mixedNodes("√3/2")).any { it is Node.Frac })
        assertTrue(allNodes(Latex.mixedNodes("(a+b)/(c+d)")).any { it is Node.Frac })
        assertFalse(allNodes(Latex.mixedNodes("速度5m/s")).any { it is Node.Frac })
        assertEquals("速度 5 m/s", Latex.renderMixed("速度 5 m/s"))
    }

    @Test
    fun exponent_superscriptRightTop() {
        // 字形上标、^ 记号、带符号/多位指数都进 Sup
        assertTrue(allNodes(Latex.mixedNodes("x²")).any { it is Node.Sup })
        assertEquals("e⁻ˣ", Latex.renderMixed("\$e^-x\$"))
        assertEquals("10⁻⁵", Latex.renderMixed("\$10^-5\$"))
        assertEquals("x¹²", Latex.renderMixed("\$x^12\$"))
        assertEquals("a₁₂", Latex.renderMixed("\$a_12\$"))
    }

    @Test
    fun fractionAndDecimalBase_parenthesized() {
        assertEquals("(¹⁄₂)²", Latex.renderMixed("½²"))
        assertEquals("(0.5)²", Latex.renderMixed("0.5²"))
        assertEquals("(0.5)ˣ", Latex.renderMixed("\$0.5^x\$"))
        assertEquals("(¹⁄₂)²", Latex.renderMixed("\$\\frac{1}{2}^2\$"))
        // 已带括号不重复加，整数底数不加
        assertEquals("(¹⁄₂)²", Latex.renderMixed("(1/2)^2"))
        assertEquals("2²", Latex.renderMixed("2²"))
    }

    @Test
    fun log_subscriptBase() {
        val glyph = Latex.mixedNodes("log₂x")
        assertTrue(allNodes(glyph).any { it is Node.Sub })
        assertEquals("log₂x", Latex.renderMixed("log₂x"))
        assertEquals("logₐ x", Latex.renderMixed("\$\\log_a x\$"))
        // log 底数是分数时下标内仍是横杠分数
        val fracBase = Latex.mixedNodes("\$\\log_{1/2} x\$")
        val sub = allNodes(fracBase).filterIsInstance<Node.Sub>().first()
        assertTrue(allNodes(sub.children).any { it is Node.Frac })
        assertTrue(allNodes(Latex.mixedNodes("\$\\log_{½} x\$"))
            .any { it is Node.Frac })
    }

    @Test
    fun radical_coversWholeRadicand() {
        // √(2h/g)：根号内是分数整块
        val nodes = Latex.mixedNodes("射程=v₀√(2h/g)")
        val sqrt = allNodes(nodes).filterIsInstance<Node.Sqrt>().first()
        assertTrue(allNodes(sqrt.children).any { it is Node.Frac })
        // √3、√2gh、√a² 单项式整体进根号
        assertTrue(allNodes(Latex.mixedNodes("√3")).any { it is Node.Sqrt })
        val gh = allNodes(Latex.mixedNodes("v=√2gh"))
            .filterIsInstance<Node.Sqrt>().first()
        assertEquals("2gh", Latex.plainNodesPub(gh.children))
        val a2 = allNodes(Latex.mixedNodes("√a²"))
            .filterIsInstance<Node.Sqrt>().first()
        assertTrue(allNodes(a2.children).any { it is Node.Sup })
        // √½ 分数整体进根号
        val half = allNodes(Latex.mixedNodes("√½"))
            .filterIsInstance<Node.Sqrt>().first()
        assertTrue(allNodes(half.children).any { it is Node.Frac })
    }

    @Test
    fun mixedPipeline_noRawLatexLeft() {
        val samples = listOf(
            "h=½gt²，v=√(2gh)",
            "\$\\frac{1}{2}mv^2=\\log_2 x\$",
            "概率为1/2，速度5m/s，log₂8=3",
            "\$\\sqrt{\\frac{1}{2}}+(0.5)^x\$"
        )
        for (sample in samples) {
            assertFalse(sample, Latex.containsRawLatex(Latex.renderMixed(sample)))
        }
    }
}
