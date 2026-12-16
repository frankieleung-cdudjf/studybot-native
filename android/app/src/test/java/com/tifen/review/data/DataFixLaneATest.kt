// 线A 数据/题图修复单测（2026-12-16 vivo X100 台账）：
// 分值小数、标题来源备注、年份重复、解析话术前缀、选项图缺失判定、
// 纯文本化学式/离子/科学计数/变量上下标规范化及防误伤。
package com.tifen.review.data

import com.tifen.review.ui.Latex
import com.tifen.review.ui.Node
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class DataFixLaneATest {

    @Test
    fun score_noTrailingZeros() {
        assertEquals("100", formatScore(100.0))
        assertEquals("3", formatScore(3.0))
        assertEquals("1.5", formatScore(1.5))
        assertEquals("1.25", formatScore(1.25))
        assertEquals("47.5", formatScore(47.5))
        assertEquals("0", formatScore(0.0))
    }

    @Test
    fun paperTitle_stripsSourceNoteAndYearDup() {
        assertEquals(
            "2027年高考化学模拟试卷（二）",
            cleanPaperTitle("2027年高考化学模拟试卷（二）（小红书图片套卷14张）")
        )
        assertEquals("2025年海淀数学模拟卷", cleanPaperTitle("2025年海淀数学模拟卷.pdf"))
        assertEquals("2027年高考模拟（二） 化学", paperTitle(2027, "高考模拟（二）", "化学"))
        assertEquals("2027高考模拟（二） 化学", paperTitle(2027, "2027高考模拟（二）", "化学"))
        assertEquals("2026年 浙江 物理", paperTitle(2026, "浙江", "物理"))
    }

    @Test
    fun analysis_stripsProvenancePrefixOnly() {
        assertEquals("Co 原子序数 27。", cleanAnalysisForDisplay("双验（自制参考答案）：Co 原子序数 27。"))
        assertEquals("B 正确。", cleanAnalysisForDisplay("官方答案核对+独立复算：B 正确。"))
        assertEquals("故选 C。", cleanAnalysisForDisplay("原答案核对+独立作答一致：故选 C。"))
        assertEquals("火碱 NaOH。", cleanAnalysisForDisplay("双验：官方答案D；独立复算：火碱 NaOH。"))
        // 正文首句含冒号但无内部标记，不剥
        assertEquals("结论：选 B。", cleanAnalysisForDisplay("结论：选 B。"))
        assertEquals("由楞次定律，感应电流沿顺时针方向。",
            cleanAnalysisForDisplay("由楞次定律，感应电流沿顺时针方向。"))
    }

    @Test
    fun missingOptionFigure_detected() {
        assertTrue(hasMissingOptionFigure(listOf("A. 图A（选项图缺失）", "B. 图B（选项图缺失）")))
        assertFalse(hasMissingOptionFigure(listOf("A. 位移", "B. 热量")))
    }

    @Test
    fun chemFormula_subscriptAndCharge() {
        assertEquals("配制FeSO₄溶液要加入铁粉，配制SnCl₂溶液",
            Latex.renderMixed("配制FeSO4溶液要加入铁粉，配制SnCl2溶液"))
        assertEquals("半径：S²⁻>K⁺>F⁻>Al³⁺",
            Latex.renderMixed("半径：S2->K+>F->Al3+"))
        assertEquals("Cu²⁺(aq)+MnS(s)⇌CuS(s)+Mn²⁺(aq)",
            Latex.renderMixed("Cu2+(aq)+MnS(s)⇌CuS(s)+Mn2+(aq)"))
        assertEquals("SO₄²⁻与PO₄³⁻", Latex.renderMixed("SO4^2-与PO4^3-"))
        assertEquals("Ca(OH)₂、(NH₄)₂SO₄、H₂O、CO₂",
            Latex.renderMixed("Ca(OH)2、(NH4)2SO4、H2O、CO2"))
        assertEquals("2KMnO₄+16HCl(浓)=2KCl+2MnCl₂",
            Latex.renderMixed("2KMnO4+16HCl(浓)=2KCl+2MnCl2"))
    }

    @Test
    fun sciNotationAndVariableSubscript() {
        assertEquals("质量为 1×10³ kg，从 t₁ = 0 时刻，t₂ = 0.6 s，g 取 10 m/s²",
            Latex.renderMixed("质量为 1×103 kg，从 t1 = 0 时刻，t2 = 0.6 s，g 取 10 m/s2"))
        assertEquals("流量约为 2.4×10⁻⁴ m³/s",
            Latex.renderMixed("流量约为 2.4×10−4 m3/s"))
        assertEquals("xB 点".replace("xB", "x₍B₎"), Latex.renderMixed("xB 点"))
        assertTrue(Latex.mixedNodes("xB = 0.5 m").any { it is Node.Sub })
        assertEquals("sp²、sp³ 杂化", Latex.renderMixed("sp2、sp3 杂化"))
        assertEquals("θ₀ = 30°", Latex.renderMixed("θ0 = 30°"))
        assertEquals("浓度 1 mol·L⁻¹", Latex.renderMixed("浓度 1 mol·L-1"))
    }

    @Test
    fun plainScript_noFalsePositives() {
        // 英文词、DNA、方程式加号、欧姆表档位、单位 eV/pH/mL 不转
        assertEquals("Carbon and DNA", Latex.renderMixed("Carbon and DNA"))
        assertEquals("Fe+CuSO₄", Latex.renderMixed("Fe+CuSO4"))
        assertEquals("欧姆表×100档", Latex.renderMixed("欧姆表×100档"))
        assertEquals("能量 1 eV，pH=7，体积 5 mL", Latex.renderMixed("能量 1 eV，pH=7，体积 5 mL"))
        assertEquals("速度 5 m/s，概率为¹⁄₂", Latex.renderMixed("速度 5 m/s，概率为1/2"))
        // 生物 NA（去甲肾上腺素）不转 N_A
        assertEquals("去甲肾上腺素（NA）", Latex.renderMixed("去甲肾上腺素（NA）"))
        assertTrue(Latex.mixedNodes("原子数为3NA").any { it is Node.Sub })
    }
}
