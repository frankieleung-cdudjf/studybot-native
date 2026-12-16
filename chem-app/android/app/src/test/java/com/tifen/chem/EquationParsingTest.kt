package com.tifen.chem

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * 方程式 JSON 外露回归单测（vivo X100 截图问题）：
 * 结构化字段必须分行渲染，字段名/引号大括号永不出现在用户可见文本中；
 * 条件置于等号上下（△/催化剂等课本规范）；离子不适用时不推导伪离子式。
 */
class EquationParsingTest {

    @Test
    fun jsonArrayInputNeverLeaksFieldNames() {
        val raw = """[{"equation":"BaCl₂ + Na₂SO₄ = BaSO₄↓ + 2NaCl","cond":"","ionic":"Ba²⁺ + SO₄²⁻ = BaSO₄↓","ionicApplicable":true,"phenomenon":"白色沉淀"}]"""
        val eq = parseEquation(raw)
        assertEquals("BaCl₂ + Na₂SO₄", eq.left)
        assertEquals("BaSO₄↓ + 2NaCl", eq.right)
        val visible = eq.left + eq.right + eq.conditionAbove + eq.conditionBelow
        for (marker in listOf("[{\"equation\"", "\"cond\"", "ionicApplicable", "{", "}")) {
            assertFalse("JSON 特征外露: $marker", visible.contains(marker))
        }
    }

    @Test
    fun ammoniaConditionAboveBelowEquals() {
        val eq = parseEquation("N₂ + 3H₂ ⇌ 2NH₃", "高温,高压,Fe")
        assertTrue(eq.reversible)
        assertEquals("高温、高压、Fe", eq.conditionAbove)
        assertEquals("", eq.conditionBelow)
    }

    @Test
    fun deltaAndCatalystSplitAboveBelow() {
        assertEquals(Triple("△", "", false), splitCondition("△"))
        assertEquals(Triple("△", "", false), splitCondition("加热"))
        assertEquals(Triple("浓H₂SO₄", "△", false), splitCondition("浓H₂SO₄,△"))
        assertEquals(Triple("催化剂", "△", false), splitCondition("催化剂加热"))
        assertEquals(Triple("点燃", "", false), splitCondition("点燃"))
        assertEquals(Triple("", "", false), splitCondition(""))
        assertEquals(Triple("", "", false), splitCondition("常温"))
    }

    @Test
    fun industrialArrowConditionExtracted() {
        val eq = parseEquation("CH₄ + H₂O —高温/催化剂→ CO + 3H₂")
        assertEquals("CH₄ + H₂O", eq.left)
        assertEquals("CO + 3H₂", eq.right)
        assertEquals("高温、催化剂", eq.conditionAbove)
    }

    @Test
    fun trailingHeatAnnotationStripped() {
        val eq = parseEquation("N₂ + 3H₂ ⇌ 2NH₃（放热）")
        assertEquals("2NH₃", eq.right)
    }

    @Test
    fun ionicNotApplicableShowsReasonNotPseudoIonic() {
        val info = ionicInfo(
            "N₂ + 3H₂ ⇌ 2NH₃", "高温,高压,Fe", "",
            applicable = false,
            note = "高温气相反应,非水溶液离子反应,不写离子方程式"
        )
        assertFalse(info.hasIonic)
        assertTrue(info.noneReason.contains("不写离子方程式"))
    }

    @Test
    fun ionicProvidedFromDataWins() {
        val info = ionicInfo(
            "BaCl₂ + Na₂SO₄ = BaSO₄↓ + 2NaCl", "",
            "Ba²⁺ + SO₄²⁻ = BaSO₄↓", applicable = true
        )
        assertEquals("Ba²⁺ + SO₄²⁻ = BaSO₄↓", info.equation)
    }

    @Test
    fun subscriptsPreserved() {
        val eq = parseEquation("5C₇H₈ + 6KMnO₄ + 9H₂SO₄ = 5C₇H₆O₂ + 3K₂SO₄ + 6MnSO₄ + 14H₂O")
        assertTrue(eq.left.contains("C₇H₈"))
        assertTrue(eq.right.contains("MnSO₄"))
    }
}
