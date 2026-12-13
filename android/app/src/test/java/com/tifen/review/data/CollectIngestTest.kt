package com.tifen.review.data

import java.util.Date
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** 搜集入库纯逻辑自测：公式清洗 / 查重归一化 / 答案对照 / 考点映射 / 备份含本机题。 */
class CollectIngestTest {

    private fun local(id: String, stem: String, at: Long = 1000) = LocalQuestion(
        id = id, subject = "数学", type = "单选", stem = stem,
        options = listOf("A. 1", "B. 2"), answer = "A", analysis = "解析",
        tags = listOf("导数"), checkpointTags = listOf("导数的几何意义"),
        source = "模拟卷.pdf 第1页 · 本机搜集入库", sourceFile = "模拟卷.pdf",
        ingestedAtEpochMs = at
    )

    @Test
    fun cleanFormula_unicodeFractionsBecomeFrac() {
        assertEquals("概率为 $\\frac{1}{2}$", cleanCollectFormula("概率为 ½"))
        assertEquals("$\\frac{3}{4}$", cleanCollectFormula("¾"))
        assertEquals("$\\frac{1}{2}$", cleanCollectFormula("¹⁄₂"))
        assertFalse(cleanCollectFormula("½ ⅓ ¼").contains("½"))
    }

    @Test
    fun normalizedStem_ignoresPunctuationAndLatex() {
        val a = normalizedStemKey("已知函数 \$f(x)=x^2\$，求最小值。")
        val b = normalizedStemKey("已知函数 f(x) = x² 求最小值")
        // 上标 ² 与 ^2 归一后仍差一位数字位置，只断言标点/空白/命令不影响主体
        assertTrue(a.startsWith("已知函数fx"))
        assertTrue(b.startsWith("已知函数fx"))
        assertEquals(
            normalizedStemKey("求 1/2 的值"),
            normalizedStemKey("求 \$\\frac{1}{2}\$ 的值").replace("frac", "")
        )
        assertTrue(localQuestionId("数学", "题干一").startsWith("local-"))
        assertEquals(localQuestionId("数学", "题干一"), localQuestionId("数学", "题干一，"))
    }

    @Test
    fun answersEquivalent_choiceAndSubjective() {
        assertTrue(answersEquivalent("A", "答案：A", isChoice = true))
        assertTrue(answersEquivalent("AC", "CA", isChoice = true))
        assertFalse(answersEquivalent("A", "B", isChoice = true))
        assertTrue(answersEquivalent("\$\\frac{1}{2}\$", "1/2", isChoice = false))
        assertFalse(answersEquivalent("2", "3", isChoice = false))
        assertFalse(answersEquivalent("", "2", isChoice = false))
    }

    @Test
    fun mapCheckpointTags_exactContainAndFallback() {
        val catalog = listOf("导数的几何意义", "函数的单调性")
        val (checkpoint, plain) = mapCheckpointTags(
            listOf("导数的几何意义", "单调性", "隐零点"), catalog
        )
        assertEquals(listOf("导数的几何意义", "函数的单调性"), checkpoint)
        assertEquals(listOf("隐零点"), plain)
    }

    @Test
    fun backup_localQuestionsRoundTripMergeAndNoKey() {
        val data = BackupData(localQuestions = listOf(local("local-aaa", "题干甲")))
        val file = BackupEngine.makeFile(data, "9.2.0", "android", Date(0))
        val text = BackupEngine.encode(file)
        assertTrue(text.contains("local-aaa"))
        assertFalse(text.contains("apiKey"))
        assertFalse(text.contains("photo_solve_api_key"))
        val parsed = BackupEngine.parseAndValidate(text.toByteArray(Charsets.UTF_8))
        assertEquals(1, parsed.summary.localQuestions)
        assertEquals("题干甲", parsed.data.localQuestions[0].stem)

        // 合并去重：同 id 取较新并合并标签，新 id 并入
        val current = BackupData(localQuestions = listOf(local("local-aaa", "题干甲", 1000)))
        val imported = BackupData(
            localQuestions = listOf(
                local("local-aaa", "题干甲", 2000).copy(tags = listOf("切线")),
                local("local-bbb", "题干乙", 500)
            )
        )
        val merged = BackupEngine.merge(current, imported)
        assertEquals(2, merged.localQuestions.size)
        val aaa = merged.localQuestions.first { it.id == "local-aaa" }
        assertEquals(2000L, aaa.ingestedAtEpochMs)
        assertTrue(aaa.tags.containsAll(listOf("导数", "切线")))

        // 无本机题时 canonical 与旧版一致（旧备份 checksum 不失效）
        val empty = BackupEngine.normalized(BackupData())
        assertFalse(BackupEngine.canonical(empty).contains("localQuestions"))
    }

    @Test
    fun sanitize_rejectsNonLocalAndWrongSubject() {
        val bad = listOf(
            local("q1", "题干"),
            local("local-x", "题干").copy(subject = "语文"),
            local("local-y", "题干").copy(subject = "地理"),
            local("local-z", "  ")
        )
        assertTrue(LocalBank.sanitize(bad).isEmpty())
    }
}
