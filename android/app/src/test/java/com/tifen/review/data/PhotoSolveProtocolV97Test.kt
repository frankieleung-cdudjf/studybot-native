// StudyBot v9.7 Lane 3 — 拍照解题模拟 Key 全流程自测（JVM，不联网、不用真实 Key）。
//
// 覆盖 v9.6 旧单测之外的场景：
// - 用户截图那道立体几何大题（二面角为钝角，正切值 −√6/3）的模拟返回解析
//   （DeepSeek / 豆包同一解析路径；结论必须含 −√6/3）。
// - 模拟 Key 哨兵：只有精确的 "TEST-MOCK" 走模拟；自编假 Key "sk-test-xxx"
//   不是哨兵、不会走模拟——它从未发往任何真实接口，本文件也不联网验证它，
//   401/超时等异常一律用本地模拟服务端返回（canned payload）验证。
// - 异常全覆盖：401 错误 Key、402/429 限流、403、404（双端）、500、
//   返回格式异常（非 JSON / choices 为空 / content 为数组 / content 空白）、
//   空结果 "{}"（v9.7 修：isEmpty 判定，调用方按接口异常处理，不渲染空白页）。
// - 请求构造：豆包无图时退化为纯文字不崩；DeepSeek 空 OCR 时仍可构造请求
//   （空 OCR 拦截在 Service 层，见 PhotoSolveService.ocrEmptyError）。
// - 超时与压缩常量：60s 超时、长边 1600px。

package com.tifen.review.data

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV97Test {

    // ---------- 用户截图那道题：立体几何二面角（钝角，正切值 −√6/3） ----------
    // 模拟服务端返回：按答题卡标准 JSON，与真实接口同一解析路径。
    private fun dihedralMockResponseJson(): String = """
    {"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。",
    "subject":"数学",
    "analysis":"二面角问题：先找二面角的平面角（作垂线+连线），再在直角三角形中求正切；注意判断钝角，符号取负。",
    "solution_steps":["第1步：取 BD 中点 E，连 AE、A1E。由 AB=AC、D 为 BC 中点得 AD⊥BC，结合直三棱柱性质可证 AE⊥平面 BDC1。",
    "第2步：由三垂线定理，∠A1EA 即为二面角 A1-BD-C1 的平面角。",
    "第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。",
    "第4步：由图可知二面角 A1-BD-C1 为钝角，故其正切值取负。"],
    "conclusion":"二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。",
    "score_points":["得分点1：作出二面角的平面角并说明依据（4 分）","得分点2：求出 AE=√6/2 与 tan 值 √6/3（4 分）","得分点3：判断钝角、正切值取负 −√6/3（4 分）"],
    "pitfalls":["易错点1：只算出锐角正切 √6/3，漏判钝角符号","易错点2：平面角找错位置，直接用异面直线夹角代替二面角"]}
    """.trimIndent()

    @Test
    fun dihedralMock_parsesAnswerMinusSqrt6Over3() {
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertEquals("数学", r.subject)
        assertTrue(r.question.contains("二面角"))
        assertEquals(4, r.solutionSteps.size)
        assertTrue("结论必须含 −√6/3，实际=" + r.conclusion, r.conclusion.contains("−√6/3"))
        assertTrue(r.conclusion.contains("钝角"))
        assertEquals(3, r.scorePoints.size)
        assertEquals(2, r.pitfalls.size)
        assertFalse(r.isEmpty())
    }

    @Test
    fun dihedralMock_viaChatCompletionEnvelope() {
        // 模拟服务端整包：choices[0].message.content 是含 JSON 的字符串，再解析
        val escaped = dihedralMockResponseJson()
            .replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n")
        val envelope = """{"id":"chatcmpl-mock","choices":[{"index":0,"message":
            {"role":"assistant","content":"$escaped"},"finish_reason":"stop"}]}"""
        val content = PhotoSolveProtocol.extractModelContent(envelope)
        assertTrue(content != null && content.contains("−√6/3"))
        val r = PhotoSolveProtocol.parseResult(content!!)
        assertTrue(r.conclusion.contains("−√6/3"))
    }

    @Test
    fun dihedralMock_requestShapesPerProvider() {
        val ocr = "直三棱柱 ABC-A1B1C1，求二面角 A1-BD-C1 的正切值"
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", ocr, "AAAABBBB")
        assertFalse("DeepSeek 不得含图片", ds.contains("image_url"))
        assertTrue(ds.contains("二面角"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", "doubao-seed-1-6-vision-250815", ocr, "AAAABBBB")
        assertTrue("豆包须含图片", db.contains("image_url"))
        assertTrue(db.contains("二面角"))
    }

    // ---------- 模拟 Key 哨兵：只有精确的 TEST-MOCK 走模拟 ----------
    @Test
    fun mockSentinel_onlyExactTestMock() {
        assertEquals("TEST-MOCK", PhotoSolveProtocol.MOCK_SENTINEL_KEY)
        // 自编假 Key sk-test-xxx 不是哨兵：绝不把它当模拟 Key 用，也绝不发往真实接口。
        assertFalse("sk-test-xxx" == PhotoSolveProtocol.MOCK_SENTINEL_KEY)
        assertFalse("test-mock" == PhotoSolveProtocol.MOCK_SENTINEL_KEY)
        assertFalse(" TEST-MOCK " == PhotoSolveProtocol.MOCK_SENTINEL_KEY)
    }

    // ---------- 异常：错误 Key 401 / 限流 / 403 / 404 / 500（模拟服务端返回） ----------
    @Test
    fun mapHttpError_wrongKey401() {
        // 模拟服务端 401 返回体（错误 Key，如 sk-test-xxx 被真实接口拒收时的形态）
        val body = """{"error":{"message":"Incorrect API key provided","type":"invalid_request_error","code":"invalid_api_key"}}"""
        val e = PhotoSolveProtocol.mapHttpError(401, body, "DeepSeek")
        assertTrue(e.message!!.contains("401"))
        assertTrue(e.message!!.contains("Key"))
    }

    @Test
    fun mapHttpError_403KeepsStatus() {
        val e = PhotoSolveProtocol.mapHttpError(403, null, "DeepSeek")
        assertTrue(e.message!!.contains("403"))
    }

    @Test
    fun mapHttpError_500EmptyBodyKeepsStatus() {
        val e = PhotoSolveProtocol.mapHttpError(500, "", "豆包")
        assertTrue(e.message!!.contains("500"))
    }

    @Test
    fun mapHttpError_500MalformedBodyKeepsStatus() {
        val e = PhotoSolveProtocol.mapHttpError(500, "not json at all", "DeepSeek")
        assertTrue(e.message!!.contains("500"))
    }

    @Test
    fun mapHttpError_deepSeek404HasNoEndpointHint() {
        val e = PhotoSolveProtocol.mapHttpError(404, null, "DeepSeek")
        assertTrue(e.message!!.contains("404"))
        assertFalse("DeepSeek 404 不应提示 ep-…", e.message!!.contains("ep-"))
    }

    @Test
    fun mapHttpError_doubao404MentionsEndpointId() {
        val e = PhotoSolveProtocol.mapHttpError(404, null, "豆包")
        assertTrue(e.message!!.contains("ep-"))
    }

    // ---------- 异常：返回格式异常 / 空结果 ----------
    @Test
    fun extractModelContent_nullOnArrayContent() {
        // 个别服务端把 content 返回为数组（parts 形态）：应判为格式异常，不崩溃
        val body = """{"choices":[{"message":{"role":"assistant","content":[{"type":"text","text":"hi"}]}}]}"""
        assertNull(PhotoSolveProtocol.extractModelContent(body))
    }

    @Test
    fun extractModelContent_nullOnBlankContent() {
        val body = """{"choices":[{"message":{"role":"assistant","content":"   "}}]}"""
        assertNull(PhotoSolveProtocol.extractModelContent(body))
    }

    @Test
    fun extractModelContent_nullOnMissingMessage() {
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"index":0}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":null}"""))
    }

    @Test
    fun parseResult_emptyJsonIsEmptyResult() {
        val r = PhotoSolveProtocol.parseResult("{}")
        assertTrue("模型返回 {} 应判定为空结果", r.isEmpty())
        assertTrue(r.solutionSteps.isEmpty())
    }

    @Test
    fun parseResult_emptyTextIsEmptyResult() {
        assertTrue(PhotoSolveProtocol.parseResult("").isEmpty())
        assertTrue(PhotoSolveProtocol.parseResult("   \n  ").isEmpty())
    }

    @Test
    fun parseResult_mockResultIsNotEmpty() {
        assertFalse(PhotoSolveProtocol.mockResult().isEmpty())
    }

    @Test
    fun parseResult_malformedJsonFallsBackToRawText() {
        // 大括号不闭合：走原文兜底，仍有可渲染内容，不判空、不崩溃
        val r = PhotoSolveProtocol.parseResult("{\"question\":\"没闭合的 JSON")
        assertFalse(r.isEmpty())
        assertEquals(1, r.solutionSteps.size)
    }

    @Test
    fun parseResult_contentWithBracesInProse() {
        // 模型在 JSON 前后夹杂文字（含花括号）：仍能抠出 JSON（v9.7 修 extractJsonObject）
        val r = PhotoSolveProtocol.parseResult(
            "好的（本题考查 {函数} 最值）：\n{\"subject\":\"数学\",\"conclusion\":\"最小值是 2\"}\n完毕。")
        assertEquals("数学", r.subject)
        assertEquals("最小值是 2", r.conclusion)
    }

    // ---------- 请求构造边界 ----------
    @Test
    fun buildRequest_doubaoWithoutImageDegradesToText() {
        val json = PhotoSolveProtocol.buildRequestJson(
            provider = "豆包", model = "doubao-seed-1-6-vision-250815",
            ocrText = "求最值", imageBase64 = null)
        assertFalse("无图时不得含 image_url", json.contains("image_url"))
        assertTrue(json.contains("求最值"))
    }

    @Test
    fun buildRequest_deepSeekEmptyOcrStillBuilds() {
        // 空 OCR 由 Service 层拦截（ocrEmptyError）；协议层构造本身不崩
        val json = PhotoSolveProtocol.buildRequestJson(
            provider = "DeepSeek", model = "deepseek-chat",
            ocrText = "", imageBase64 = "AAAABBBB")
        assertFalse(json.contains("image_url"))
        assertTrue(json.contains("请解答下面这道题"))
    }

    @Test
    fun buildRequest_unknownProviderDefaultsToDeepSeekEndpoint() {
        assertEquals(
            "https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl("未知服务商"))
        assertEquals(
            "https://ark.cn-beijing.volces.com/api/v3/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包"))
    }

    // ---------- 超时 / 压缩常量 ----------
    @Test
    fun timeoutAndImageConstants() {
        assertEquals(60L, PhotoSolveProtocol.REQUEST_TIMEOUT_SECONDS)
        assertEquals(1600, PhotoSolveProtocol.MAX_IMAGE_DIMENSION)
    }

    // ---------- 错误文案：每种异常都有明确中文提示与重试指引 ----------
    @Test
    fun errorMessages_coverAllFailureModes() {
        assertTrue(PhotoSolveProtocol.noApiKeyError().message!!.contains("设置"))
        assertTrue(PhotoSolveProtocol.ocrEmptyError().message!!.contains("重拍"))
        assertTrue(PhotoSolveProtocol.timeoutError().message!!.contains("超时"))
        assertTrue(PhotoSolveProtocol.networkError("断网").message!!.contains("网络"))
        assertTrue(PhotoSolveProtocol.badResponseError("返回内容为空或格式异常").message!!.contains("重试"))
        assertTrue(PhotoSolveProtocol.badResponseError("读取照片失败").message!!.contains("读取照片失败"))
    }
}
