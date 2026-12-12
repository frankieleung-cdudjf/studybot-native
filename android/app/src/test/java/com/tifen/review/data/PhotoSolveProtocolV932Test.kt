// StudyBot v9.32 — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.31 主线 687 个，本文件新增 6 个，合计 693 个。不含任何 Key 字符串。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.InterruptedIOException

class PhotoSolveProtocolV932Test {

    @Test
    fun mockFor_physicsAndEnglishComplete() {
        assertTrue(PhotoSolveProtocol.mockResultFor("物理").isComplete())
        assertTrue(PhotoSolveProtocol.mockResultFor("英语").isComplete())
    }

    @Test
    fun mockFor_typesComplete() {
        for (t in listOf("选择", "填空", "计算", "证明", "实验")) {
            assertTrue(t, PhotoSolveProtocol.mockResultFor("数学", t).isComplete())
        }
    }

    @Test
    fun buildRequest_deepseekTextOnlyNoImageUrl() {
        val j = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", "题干", "AAAA")
        assertFalse(j.contains("image_url"))
        assertTrue(j.contains("题干"))
    }

    @Test
    fun buildRequest_doubaoBlankImageFallsBackText() {
        val j = PhotoSolveProtocol.buildRequestJson("豆包", "m", "题干", "  ")
        assertFalse(j.contains("image_url"))
        val j2 = PhotoSolveProtocol.buildRequestJson("豆包", "m", "", "AAAA")
        assertTrue(j2.contains("data:image/jpeg;base64,AAAA"))
    }

    @Test
    fun classify_interruptedIsTimeout() {
        val e = PhotoSolveProtocol.classifyIOException(InterruptedIOException("x"))
        assertTrue(e.message!!.contains("超时"))
        assertEquals(60L, PhotoSolveProtocol.REQUEST_TIMEOUT_SECONDS)
    }

    @Test
    fun extractJsonObject_andTruncated() {
        assertNull(PhotoSolveProtocol.extractJsonObject("no braces"))
        assertTrue(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"abc"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"abc\"}"))
        assertTrue(PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek").message!!.contains("余额"))
        assertTrue(PhotoSolveProtocol.mapHttpError(429, null, "DeepSeek").message!!.contains("限流"))
    }
}
