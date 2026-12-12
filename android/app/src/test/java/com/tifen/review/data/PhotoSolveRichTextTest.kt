// 拍照解题富排版升级单测（JVM，不联网）：
// - Latex 纯文本：\frac 上标⁄下标、斜杠分数自动转上下、单位/英文/日期不转、
//   cases 方程组、向量箭头、渲染结果无裸露 _ \ { }。
// - systemPrompt 公式规则（$...$ LaTeX、\frac 禁斜杠、overrightarrow、cases），
//   且旧契约子串（七字段、只输出 JSON、不裹 ```）不破。
// - 追问协议：followUpSystemPrompt、buildFollowUpRequestJson、mock 回答。

package com.tifen.review.data

import com.tifen.review.ui.Latex
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveRichTextTest {

    @Test
    fun frac_plainIsSuperscriptFractionSlash() {
        assertEquals("值是 ¹⁄₂。", Latex.renderMixed("值是 \$\\frac{1}{2}\$。"))
        assertEquals("ᵃ⁺ᵇ⁄₍c+d₎", Latex.renderMixed("\$\\frac{a+b}{c+d}\$"))
        assertFalse(Latex.renderMixed("\$\\frac{a}{b}\$").contains("(a)/(b)"))
    }

    @Test
    fun slashFraction_plainTextConverted() {
        assertEquals("sin60°=√3⁄₂", Latex.renderMixed("sin60°=√3/2"))
        assertEquals("概率为¹⁄₂。", Latex.renderMixed("概率为1/2。"))
        assertEquals("ᵃ⁺ᵇ⁄₍c+d₎", Latex.renderMixed("(a+b)/(c+d)"))
        assertEquals("比值 ˣ⁄y 不变", Latex.renderMixed("比值 x/y 不变"))
        assertEquals("¹⁄√2", Latex.renderMixed("1/√2"))
    }

    @Test
    fun slashFraction_unitsEnglishDatesNotConverted() {
        assertEquals("速度 5 m/s，5m/s", Latex.renderMixed("速度 5 m/s，5m/s"))
        assertEquals(
            "60 km/h，2mol/L，22.4 L/mol",
            Latex.renderMixed("60 km/h，2mol/L，22.4 L/mol"))
        assertEquals("g=9.8 m/s²", Latex.renderMixed("g=9.8 m/s²"))
        assertEquals("true/false and/or", Latex.renderMixed("true/false and/or"))
        assertEquals("12/13日，2026/12", Latex.renderMixed("12/13日，2026/12"))
        // 公式语境里单位同样不转、变量分数照常转
        assertEquals("v=5 m/s", Latex.renderMixed("\$v=5\\text{ m/s}\$"))
        assertEquals("¹⁄₂+√3⁄₂", Latex.renderMixed("\$1/2+\\sqrt{3}/2\$"))
    }

    @Test
    fun cases_plainBraceRows() {
        assertEquals(
            "⎧x+y=1；x-y=2⎩",
            Latex.renderMixed("\$\\begin{cases}x+y=1\\\\x-y=2\\end{cases}\$"))
        assertEquals(
            "⎧ˣ⁄₂=1；y=2⎩",
            Latex.renderMixed("\$\\begin{cases}\\frac{x}{2}=1\\\\y=2\\end{cases}\$"))
        assertFalse(
            Latex.containsRawLatex(
                Latex.renderMixed("\$\\begin{cases}x=1\\\\y=2\\end{cases}\$")))
    }

    @Test
    fun vecAndScripts_plain() {
        assertEquals(
            "AB⃗+a⃗", Latex.renderMixed("\$\\overrightarrow{AB}+\\vec{a}\$"))
        assertEquals("x₁²+aₙ₊₁", Latex.renderMixed("\$x_1^2+a_{n+1}\$"))
        assertEquals("√(¹⁄₂)", Latex.renderMixed("\$\\sqrt{\\frac{1}{2}}\$"))
        // JSON 双重转义残留 \\frac 仍可渲染
        assertEquals("¹⁄₂", Latex.renderMixed("\$\\\\frac{1}{2}\$"))
    }

    @Test
    fun systemPrompt_formulaRulesAndOldContract() {
        val p = PhotoSolveProtocol.systemPrompt
        // 新公式规则
        assertTrue(p.contains("\$...\$"))
        assertTrue(p.contains("\\frac{分子}{分母}"))
        assertTrue(p.contains("禁止斜杠分数"))
        assertTrue(p.contains("\\overrightarrow{AB}"))
        assertTrue(p.contains("\\begin{cases}"))
        assertTrue(p.contains("\\sqrt{...}"))
        // 旧契约不破
        assertTrue(p.contains("只输出一个 JSON 对象"))
        assertTrue(p.contains("不要输出任何 JSON 之外的文字"))
        assertTrue(p.contains("不要用 ``` 包裹"))
        assertTrue(p.contains("高考答题卡标准"))
        assertTrue(p.contains("证明题的每一步都要写清依据"))
        assertTrue(p.contains("不要只给答案"))
        listOf(
            "question", "subject", "analysis", "solution_steps",
            "conclusion", "score_points", "pitfalls"
        ).forEach { assertTrue(it, p.contains(it)) }
    }

    @Test
    fun followUp_promptAndRequest() {
        val p = PhotoSolveProtocol.followUpSystemPrompt
        assertTrue(p.contains("\$...\$"))
        assertTrue(p.contains("\\frac{分子}{分母}"))
        assertTrue(p.contains("禁止斜杠分数"))
        assertTrue(p.contains("\\overrightarrow{AB}"))
        assertTrue(p.contains("\\begin{cases}"))
        assertTrue(p.contains("不要输出 JSON"))

        val result = PhotoSolveResult(
            question = "求 \$\\frac{1}{2}\$ 的值",
            analysis = "思路",
            solutionSteps = listOf("第1步：代入"),
            conclusion = "答案是 ¹⁄₂")
        val json = PhotoSolveProtocol.buildFollowUpRequestJson(
            provider = "DeepSeek",
            model = "deepseek-chat",
            result = result,
            history = listOf("为什么配方" to "因为要找顶点"),
            question = "第1步为什么这样代入")
        assertTrue(json.contains("学生追问：第1步为什么这样代入"))
        assertTrue(json.contains("学生此前追问：为什么配方"))
        assertTrue(json.contains("原题题干"))
        assertFalse(json.contains("image_url"))

        val mock = PhotoSolveProtocol.mockFollowUpAnswer("为什么")
        assertTrue(mock.contains("为什么"))
        assertTrue(mock.contains("\$\\frac{1}{2}\$"))
    }
}
