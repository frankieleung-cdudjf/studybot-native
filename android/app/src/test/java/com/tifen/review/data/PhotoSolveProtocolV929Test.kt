// StudyBot v9.29 Lane D — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 锁定：超时/图片尺寸常量、空结果与缺段提示、请求体不拼空 image_url、
// choices content 提取的异常兜底。本文件不含任何 Key 字符串。
// 基线：v9.28 主线 669 个 JVM 用例，本文件新增 6 个，合计 675 个（待协调人实跑确认）。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV929Test {

    @Test
    fun constants_timeoutAndMaxImageDimension() {
        assertEquals(60L, PhotoSolveProtocol.REQUEST_TIMEOUT_SECONDS)
        assertEquals(1600, PhotoSolveProtocol.MAX_IMAGE_DIMENSION)
    }

    @Test
    fun emptyResult_isEmptyAndAllSegmentsMissing() {
        val r = PhotoSolveResult()
        assertTrue(r.isEmpty())
        assertFalse(r.isComplete())
        assertEquals(7, r.missingSegments().size)
    }

    @Test
    fun partialResult_missingSegmentsNamesOnlyAbsent() {
        val r = PhotoSolveResult(question = "题干", subject = "物理")
        assertFalse(r.isEmpty())
        assertFalse(r.isComplete())
        assertTrue(r.missingSegments().contains("得分点"))
        assertFalse(r.missingSegments().contains("识别题干"))
    }

    @Test
    fun buildRequestJson_deepseekNeverContainsImageUrl() {
        val json = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "题干文字", "QUJD"
        )
        assertTrue(json.contains("deepseek-chat"))
        assertFalse(json.contains("image_url"))
    }

    @Test
    fun buildRequestJson_doubaoBlankImageFallsBackToText() {
        val json = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "题干文字", ""
        )
        assertFalse(json.contains("image_url"))
        assertFalse(json.contains("base64,"))
    }

    @Test
    fun extractModelContent_validAndInvalid() {
        val ok = """{"choices":[{"message":{"content":"{\"question\":\"题\"}"}}]}"""
        assertEquals("{\"question\":\"题\"}", PhotoSolveProtocol.extractModelContent(ok))
        assertNull(PhotoSolveProtocol.extractModelContent("不是JSON"))
        assertNull(PhotoSolveProtocol.extractModelContent("{\"choices\":[]}"))
    }
}
