// StudyBot v9.34 — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.33 主线 699 个，本文件新增 6 个，合计 705 个。不含任何 Key 字符串。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException

class PhotoSolveProtocolV934Test {

    @Test
    fun mockFor_physicsChemistryEnglishComplete() {
        assertTrue(PhotoSolveProtocol.mockResultFor("物理").isComplete())
        assertTrue(PhotoSolveProtocol.mockResultFor("化学").isComplete())
        assertTrue(PhotoSolveProtocol.mockResultFor("英语").isComplete())
        assertEquals("物理", PhotoSolveProtocol.mockResultFor("物理").subject)
    }

    @Test
    fun parseResult_blankStepsFilteredAndNumericFieldIgnored() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"q","subject":"化学","analysis":123,"solution_steps":[" 第一步 ","","  "],"conclusion":"c"}""")
        assertEquals(listOf(" 第一步 "), r.solutionSteps)
        assertEquals("", r.analysis)
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parseResult_plainTextFallbackAndEmpty() {
        val r = PhotoSolveProtocol.parseResult("直接给出的解答")
        assertEquals(listOf("直接给出的解答"), r.solutionSteps)
        assertTrue(PhotoSolveProtocol.parseResult("   ").solutionSteps.isEmpty())
    }

    @Test
    fun extractModelContent_blankAndMalformedNull() {
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":"  "}}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("not json"))
        assertEquals("hello", PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":"hello"}}]}"""))
    }

    @Test
    fun mapHttpError_402And429DistinctAnd500KeepsStatus() {
        assertTrue(PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek").message!!.contains("余额"))
        assertTrue(PhotoSolveProtocol.mapHttpError(429, null, "DeepSeek").message!!.contains("限流"))
        val e = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":"model overloaded"}}""", "DeepSeek")
        assertTrue(e.message!!.contains("500"))
        assertTrue(e.message!!.contains("model overloaded"))
    }

    @Test
    fun classify_caseInsensitiveTimeoutAndEmptyMessage() {
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("TIMEOUT"))
            .message!!.contains("超时"))
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException(""))
            .message!!.contains("未知网络错误"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("纯文本 {未闭合"))
        assertTrue(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"q\""))
    }
}
