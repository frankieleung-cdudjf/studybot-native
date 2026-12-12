// StudyBot v9.33 — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.32 主线 693 个，本文件新增 6 个，合计 699 个。不含任何 Key 字符串。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException

class PhotoSolveProtocolV933Test {

    @Test
    fun mockFor_biologyAndDrawingComplete() {
        assertTrue(PhotoSolveProtocol.mockResultFor("生物").isComplete())
        assertTrue(PhotoSolveProtocol.mockResultFor("数学", "作图描述").isComplete())
    }

    @Test
    fun parseResult_stepsAsString() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"q","subject":"物理","solution_steps":"只有一步"}""")
        assertEquals(listOf("只有一步"), r.solutionSteps)
        assertEquals("物理", r.subject)
    }

    @Test
    fun extractJsonObject_skipsPreambleBraces() {
        val text = "本题考查 {函数} 最值。{\"question\":\"q\",\"subject\":\"数学\"}"
        val obj = PhotoSolveProtocol.extractJsonObject(text)
        assertTrue(obj!!.contains("\"question\""))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
    }

    @Test
    fun mapHttpError_404ProviderSpecific() {
        assertTrue(PhotoSolveProtocol.mapHttpError(404, null, "豆包").message!!.contains("火山"))
        assertFalse(PhotoSolveProtocol.mapHttpError(404, null, "DeepSeek").message!!.contains("火山"))
        assertTrue(PhotoSolveProtocol.mapHttpError(401, null, "DeepSeek").message!!.contains("401"))
    }

    @Test
    fun classify_timeoutMessageAndNetwork() {
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("Read timed out"))
            .message!!.contains("超时"))
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("connection reset"))
            .message!!.contains("网络连接失败"))
    }

    @Test
    fun missingSegments_partialResult() {
        val r = PhotoSolveResult(question = "q", subject = "化学")
        assertFalse(r.isComplete())
        assertFalse(r.isEmpty())
        assertEquals(listOf("思路分析", "完整解答", "结论", "得分点", "易错点"), r.missingSegments())
        assertTrue(PhotoSolveResult().isEmpty())
    }
}
