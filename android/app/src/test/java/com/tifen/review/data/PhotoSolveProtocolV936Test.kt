// StudyBot v9.36 — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.35 主线 711 个，本文件新增 6 个，合计 717 个。不含任何 Key 字符串。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException

class PhotoSolveProtocolV936Test {

    @Test
    fun mockFor_chemistryEnglishCompleteAndSubjectEcho() {
        assertTrue(PhotoSolveProtocol.mockResultFor("化学").isComplete())
        assertTrue(PhotoSolveProtocol.mockResultFor("英语").isComplete())
        assertEquals("化学", PhotoSolveProtocol.mockResultFor("化学").subject)
        assertEquals("英语", PhotoSolveProtocol.mockResultFor("英语").subject)
    }

    @Test
    fun parseResult_emptyStepsAndBlankConclusion() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"q","subject":"化学","analysis":"a","solution_steps":[],"conclusion":""}""")
        assertTrue(r.solutionSteps.isEmpty())
        assertEquals("", r.conclusion)
        assertFalse(r.isComplete())
    }

    @Test
    fun extractModelContent_nullContentAndMissingMessage() {
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":null}}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{}]}"""))
    }

    @Test
    fun mapHttpError_429And500KeepStatus() {
        assertTrue(PhotoSolveProtocol.mapHttpError(429, null, "DeepSeek").message!!.contains("429"))
        assertTrue(PhotoSolveProtocol.mapHttpError(500, null, "DeepSeek").message!!.contains("500"))
    }

    @Test
    fun classify_timeoutMessageNonEmpty() {
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("timeout"))
            .message!!.isNotEmpty())
    }

    @Test
    fun isTruncatedJson_completeArrayVsOpenObject() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson(
            """{"question":"q","solution_steps":["a","b"],"conclusion":"c"}"""))
        assertTrue(PhotoSolveProtocol.isTruncatedJson("""{"question":"q","""))
    }
}
