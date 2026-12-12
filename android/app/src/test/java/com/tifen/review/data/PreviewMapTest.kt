// 试卷预览映射单测：有结构化本地预览 / 仅在线地址 / 两者皆无的分类依据。
// 规则与 iOS Stores.buildPreviewMap、scripts/preview_audit.py 一致。
package com.tifen.review.data

import kotlinx.serialization.decodeFromString
import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PreviewMapTest {

    private fun paper(id: String) = StructuredPaper(
        paper = StructuredPaperMeta(id = id, year = 2025, province = "测试", subject = "数学"),
        questions = listOf(StructuredQuestion(id = "$id-q1", no = 1, stem = "题干"))
    )

    @Test
    fun mapping_allFourRules_andNeitherAbsent() {
        val real = paper("2025-test-math")
        val mockById = paper("mock-2025-a-math")
        val mockByName = paper("mock-2025-b-math")
        val mockBySource = paper("mock-2025-c-math")
        val dup1 = paper("mock-dup-1")
        val dup2 = paper("mock-dup-2")
        val papers = listOf(
            PaperIndex(id = "2025-T-math-paper", kind = "paper", filename = "真题.pdf", url = "https://x/1.pdf"),
            PaperIndex(id = "2025-T-math-answer", kind = "answer", filename = "真题答案.pdf", url = "https://x/2.pdf"),
            // 规则2：id 去后缀
            PaperIndex(id = "mock-2025-a-math-paper", kind = "paper", examType = "mock", filename = "a.pdf"),
            // 规则3：filename 唯一
            PaperIndex(id = "mock-other-paper", kind = "paper", examType = "mock", filename = "b卷.pdf"),
            // 规则4：sourceUrl 唯一
            PaperIndex(
                id = "mock-other2-paper", kind = "paper", examType = "mock",
                filename = "c卷.pdf", sourceUrl = "https://src/c"
            ),
            // 重名 filename 且 id 对不上：不猜 -> 不入表（走在线/引导）
            PaperIndex(id = "mock-dup-paper", kind = "paper", examType = "mock", filename = "专题套"),
            // 两者皆无
            PaperIndex(
                id = "mock-none-paper", kind = "paper", examType = "mock",
                filename = "none.pdf", sourceUrl = "https://src/none"
            )
        )
        val map = buildPreviewMap(
            papers = papers,
            structuredIndex = StructuredIndex(
                papers = listOf(
                    StructuredIndexEntry(
                        id = "2025-test-math",
                        paperIndexIds = listOf("2025-T-math-paper", "2025-T-math-answer")
                    )
                )
            ),
            structuredPapers = mapOf(real.paper.id to real),
            mockIndex = MockIndex(
                papers = listOf(
                    MockIndexEntry(id = "mock-2025-a-math", structuredFile = "a.json"),
                    MockIndexEntry(
                        id = "mock-2025-b-math", structuredFile = "b.json",
                        paperFile = MockPaperFile(filename = "b卷.pdf")
                    ),
                    MockIndexEntry(
                        id = "mock-2025-c-math", structuredFile = "c.json",
                        paperFile = MockPaperFile(filename = "别的.pdf", sourceUrl = "https://src/c")
                    ),
                    MockIndexEntry(
                        id = "mock-dup-1", structuredFile = "d1.json",
                        paperFile = MockPaperFile(filename = "专题套")
                    ),
                    MockIndexEntry(
                        id = "mock-dup-2", structuredFile = "d2.json",
                        paperFile = MockPaperFile(filename = "专题套")
                    )
                )
            ),
            mockPapers = listOf(mockById, mockByName, mockBySource, dup1, dup2)
                .associateBy { it.paper.id }
        )
        assertEquals("2025-test-math", map["2025-T-math-paper"]?.paper?.id)
        assertEquals("2025-test-math", map["2025-T-math-answer"]?.paper?.id)
        assertEquals("mock-2025-a-math", map["mock-2025-a-math-paper"]?.paper?.id)
        assertEquals("mock-2025-b-math", map["mock-other-paper"]?.paper?.id)
        assertEquals("mock-2025-c-math", map["mock-other2-paper"]?.paper?.id)
        assertFalse(map.containsKey("mock-dup-paper"))
        assertFalse(map.containsKey("mock-none-paper"))
    }

    @Test
    fun decode_stringQuestionNo_andDecimalTotalScore() {
        // 真实数据形态：题号是字符串、满分是小数——此前会让整套/整个 mock 索引解码失败
        val json = Json { ignoreUnknownKeys = true; isLenient = true; coerceInputValues = true }
        val sp = json.decodeFromString<StructuredPaper>(
            """{"paper":{"id":"m1","year":2026,"province":"测试","subject":"英语","duration":120,"totalScore":47.5},
               "questions":[{"id":"q1","no":"3","type":"阅读","stem":"s","score":2.5,"options":null,"figure":null}],
               "answerNote":null}"""
        )
        assertEquals(3, sp.questions[0].no)
        assertEquals(47.5, sp.paper.totalScore, 0.0)
        val idx = json.decodeFromString<MockIndex>(
            """{"version":1,"papers":[{"id":"m1","year":2026,"province":"测试","subject":"英语","totalScore":27.5,"structuredFile":"m1.json"}]}"""
        )
        assertTrue(idx.papers[0].totalScore == 27.5)
    }
}
