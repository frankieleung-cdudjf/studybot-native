// StudyBot v9.31 — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.30 主线 681 个，本文件新增 6 个，合计 687 个。不含任何 Key 字符串。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException

class PhotoSolveProtocolV931Test {

    @Test
    fun mockFor_unknownSubjectFallsBackComplete() {
        val r = PhotoSolveProtocol.parseResult(PhotoSolveProtocol.mockResponseJsonFor("地理", ""))
        assertTrue(r.isComplete())
        assertEquals("数学", r.subject)
    }

    @Test
    fun mockFor_chemistryIsComplete() {
        val r = PhotoSolveProtocol.parseResult(PhotoSolveProtocol.mockResponseJsonFor("化学"))
        assertTrue(r.isComplete())
        assertTrue(r.conclusion.contains("2.24"))
    }

    @Test
    fun extractModelContent_blankOrMissingIsNull() {
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"message":{"content":"  "}}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("not json"))
    }

    @Test
    fun endpointsAndDefaults_perProvider() {
        assertTrue(PhotoSolveProtocol.endpointUrl("豆包").contains("ark.cn-beijing.volces.com"))
        assertTrue(PhotoSolveProtocol.endpointUrl("DeepSeek").contains("api.deepseek.com"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("DeepSeek"))
        assertTrue(PhotoSolveProtocol.defaultModel("豆包").contains("vision"))
    }

    @Test
    fun classify_plainIoIsNetworkWithDetail() {
        val e = PhotoSolveProtocol.classifyIOException(IOException("Connection reset"))
        assertTrue(e.message!!.contains("Connection reset"))
        val e2 = PhotoSolveProtocol.classifyIOException(IOException())
        assertTrue(e2.message!!.contains("未知网络错误"))
    }

    @Test
    fun parseResult_unknownKeysIgnoredAndWhitespaceKept() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":" 题 ","subject":"生物","extra":42,"conclusion":"结论"}"""
        )
        assertEquals(" 题 ", r.question)
        assertEquals("生物", r.subject)
        assertFalse(r.isComplete())
        assertTrue(r.missingSegments().contains("易错点"))
    }
}
