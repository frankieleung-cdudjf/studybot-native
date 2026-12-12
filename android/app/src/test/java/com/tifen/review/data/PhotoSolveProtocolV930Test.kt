// StudyBot v9.30 — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 锁定：mock 结果七段完整、solution_steps 字符串形态、非字符串字段降级、
// 前言花括号抠 JSON、平衡非法 JSON 不判截断、500 错误保留状态码与服务端信息。
// 本文件不含任何 Key 字符串。基线 v9.29 主线 675 个，本文件新增 6 个，合计 681 个。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV930Test {

    @Test
    fun mockResult_isCompleteWithNoMissingSegments() {
        val r = PhotoSolveProtocol.mockResult()
        assertTrue(r.isComplete())
        assertFalse(r.isEmpty())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("数学", r.subject)
    }

    @Test
    fun parseResult_solutionStepsAsSingleString() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题","subject":"物理","solution_steps":"只有一步"}"""
        )
        assertEquals(listOf("只有一步"), r.solutionSteps)
        assertEquals("物理", r.subject)
    }

    @Test
    fun parseResult_nonStringFieldsDegradeToEmpty() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":123,"subject":true,"conclusion":"结论"}"""
        )
        assertEquals("", r.question)
        assertEquals("", r.subject)
        assertEquals("结论", r.conclusion)
        assertTrue(r.missingSegments().contains("识别题干"))
    }

    @Test
    fun extractJsonObject_preambleWithBracesStillFindsObject() {
        val text = "本题考查 {函数} 最值。{\"question\":\"题\",\"subject\":\"数学\"}"
        val json = PhotoSolveProtocol.extractJsonObject(text)
        assertEquals("""{"question":"题","subject":"数学"}""", json)
    }

    @Test
    fun isTruncatedJson_balancedInvalidJsonIsFalse() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson("{不是 JSON：}"))
        assertTrue(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"题\""))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("纯文本解答"))
    }

    @Test
    fun mapHttpError_500KeepsStatusAndServerMessage() {
        val e = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":"model overloaded"}}""", "DeepSeek"
        )
        assertTrue(e.message!!.contains("500"))
        assertTrue(e.message!!.contains("model overloaded"))
        val e2 = PhotoSolveProtocol.mapHttpError(503, null, "豆包")
        assertTrue(e2.message!!.contains("503"))
    }
}
