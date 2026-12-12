// StudyBot v9.28 Lane D — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 仅锁定协议层契约：端点/默认模型、402 与 429 文案区分、JSON 提取与截断判定、
// 未知字段容忍。假 Key 说明：本文件不含任何 Key 字符串；哨兵 TEST-MOCK 未使用。
// 18 道三电荷题、v8.3 文件（app/）、语文均未动。
// 基线：v9.27 主线 663 个 JVM 用例，本文件新增 6 个，合计 669 个。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV928Test {

    @Test
    fun endpointUrl_doubaoAndDeepseek() {
        assertEquals(
            "https://ark.cn-beijing.volces.com/api/v3/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包")
        )
        assertEquals(
            "https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl("DeepSeek")
        )
    }

    @Test
    fun defaultModel_unknownProviderFallsBackToDeepseek() {
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("未知服务商"))
        assertEquals(
            "doubao-seed-1-6-vision-250815",
            PhotoSolveProtocol.defaultModel("豆包")
        )
    }

    @Test
    fun mapHttpError_402And429MessagesDiffer() {
        val e402 = PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek")
        val e429 = PhotoSolveProtocol.mapHttpError(429, null, "DeepSeek")
        assertTrue(e402.message!!.contains("402"))
        assertTrue(e429.message!!.contains("429"))
        assertNotEquals(e402.message, e429.message)
    }

    @Test
    fun extractJsonObject_nestedBracesInsideString() {
        val text = "前缀 {\"question\":\"集合 {1,2} 的元素个数\",\"subject\":\"数学\"} 后缀"
        val json = PhotoSolveProtocol.extractJsonObject(text)
        assertEquals("{\"question\":\"集合 {1,2} 的元素个数\",\"subject\":\"数学\"}", json)
    }

    @Test
    fun isTruncatedJson_completeObjectIsFalse() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"题干\"}"))
        assertTrue(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"题干\""))
    }

    @Test
    fun parseResult_ignoresUnknownKeys() {
        val r = PhotoSolveProtocol.parseResult(
            "{\"question\":\"题干\",\"subject\":\"物理\",\"analysis\":\"思路\"," +
                "\"solution_steps\":[\"第1步\"],\"conclusion\":\"答\"," +
                "\"score_points\":[\"得分点\"],\"pitfalls\":[\"易错点\"]," +
                "\"extra_field\":\"应被忽略\"}"
        )
        assertEquals("题干", r.question)
        assertTrue(r.isComplete())
    }
}
