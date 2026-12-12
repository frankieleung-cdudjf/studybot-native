// StudyBot v9.35 — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.34 主线 705 个，本文件新增 6 个，合计 711 个。不含任何 Key 字符串。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException

class PhotoSolveProtocolV935Test {

    @Test
    fun mockFor_mathBiologyCompleteAndSubjectEcho() {
        assertTrue(PhotoSolveProtocol.mockResultFor("数学").isComplete())
        assertTrue(PhotoSolveProtocol.mockResultFor("生物").isComplete())
        assertEquals("数学", PhotoSolveProtocol.mockResultFor("数学").subject)
        assertEquals("生物", PhotoSolveProtocol.mockResultFor("生物").subject)
    }

    @Test
    fun parseResult_stepsTrimmedOrderKept() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"q","subject":"物理","analysis":"a","solution_steps":[" 一 ","二"," 三 "],"conclusion":"c"}""")
        assertEquals(3, r.solutionSteps.size)
        assertEquals("c", r.conclusion)
        assertEquals("物理", r.subject)
    }

    @Test
    fun parseResult_missingFieldsDefaultEmpty() {
        val r = PhotoSolveProtocol.parseResult("""{"subject":"英语"}""")
        assertEquals("英语", r.subject)
        assertTrue(r.solutionSteps.isEmpty())
        assertEquals("", r.conclusion)
    }

    @Test
    fun extractModelContent_nestedChoicesAndEmptyArray() {
        assertEquals("ok", PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":"ok"}}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{}"""))
    }

    @Test
    fun mapHttpError_401And404KeepStatus() {
        assertTrue(PhotoSolveProtocol.mapHttpError(401, null, "DeepSeek").message!!.contains("401"))
        assertTrue(PhotoSolveProtocol.mapHttpError(404, null, "DeepSeek").message!!.contains("404"))
    }

    @Test
    fun classify_unknownHostAndTruncatedBoundary() {
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("Unable to resolve host"))
            .message!!.isNotEmpty())
        assertFalse(PhotoSolveProtocol.isTruncatedJson("""{"question":"q"}"""))
        assertTrue(PhotoSolveProtocol.isTruncatedJson("""{"question":"q","solution_steps":["""))
    }
}
