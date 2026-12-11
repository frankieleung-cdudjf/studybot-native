// StudyBot v9.14 Lane E — 拍照解题模拟 Key 自测继续覆盖（JVM，不联网、不用真实 Key）。
//
// 在 v9.11（114 个：16 + 23 + 29 + 46）基础上新增 27 个用例，全部针对当前
// origin/main（a4a0dfa）基底编写、在当前代码上应当全部通过：
// - 错误映射矩阵补齐：401/402/429/404 × {DeepSeek, 豆包} 之前未覆盖的组合
//   （401 豆包、429 豆包、429 带 body、402 豆包带 body、404 带 body 两路）；
// - 403 组合补齐：空体、非法体、无 error.message 体、豆包路（带服务端
//   message 的 403 属于 Lane A 修复后行为，见 PhotoSolveLaneAFixesTest）；
// - 500/502/503 兜底组合：null 体、error 对象缺 message、message 为 null、
//   数组体——状态码必须保留在文案里；
// - 全流程模拟：非数学科目（物理实验、化学、英语）分别走豆包图文路与
//   DeepSeek 纯文字路，同一解析路径出七段齐全结果；
// - 模拟回落：未知学科 / 未知题型回落到默认数学题；
// - 请求结构：采样参数（temperature / max_tokens / stream）与两路端点；
// - 文案与工具函数：超时/网络/接口异常三者互不相同、缺失段清单、
//   extractModelContent 取首条 choices / 空 choices 为 null。
// 假 Key 说明：本文件不含任何真实 Key，只用 "TEST-MOCK" 哨兵与模拟返回；
// 不联网、不索要真实 Key。18 道三电荷题、v8.3 文件、语文均未动。

package com.tifen.review.data

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.doubleOrNull
import kotlinx.serialization.json.intOrNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV914Test {

    // ---------- 错误映射矩阵：401 / 402 / 429 / 404 × 两路（此前未覆盖的组合） ----------

    @Test
    fun matrix_401Doubao() {
        val msg = PhotoSolveProtocol.mapHttpError(401, null, "豆包").message!!
        assertTrue(msg.contains("401"))
        assertTrue(msg.contains("Key"))
        assertTrue(msg.contains("重试") || msg.contains("设置"))
    }

    @Test
    fun matrix_429Doubao() {
        val msg = PhotoSolveProtocol.mapHttpError(429, null, "豆包").message!!
        assertTrue(msg.contains("429"))
        assertTrue(msg.contains("限流"))
        assertFalse("429 文案不得写余额不足", msg.contains("余额不足"))
    }

    @Test
    fun matrix_429DeepSeekWithBody() {
        // 429 走专属分支：服务端 body 不得覆盖“限流”定性
        val body = """{"error":{"message":"rate limit exceeded"}}"""
        val msg = PhotoSolveProtocol.mapHttpError(429, body, "DeepSeek").message!!
        assertTrue(msg.contains("429"))
        assertTrue(msg.contains("限流"))
        assertFalse("429 文案不得写余额不足", msg.contains("余额不足"))
    }

    @Test
    fun matrix_402DoubaoWithBody() {
        // 402 走专属分支：服务端 body 不得覆盖“余额不足”定性
        val body = """{"error":{"message":"insufficient balance"}}"""
        val msg = PhotoSolveProtocol.mapHttpError(402, body, "豆包").message!!
        assertTrue(msg.contains("402"))
        assertTrue(msg.contains("余额不足"))
        assertFalse("402 文案不得写限流", msg.contains("限流"))
    }

    @Test
    fun matrix_404DeepSeekWithBody() {
        val body = """{"error":{"message":"model not found"}}"""
        val msg = PhotoSolveProtocol.mapHttpError(404, body, "DeepSeek").message!!
        assertTrue(msg.contains("404"))
        assertTrue(msg.contains("默认值"))
        assertFalse("DeepSeek 404 不得提接入点 ID", msg.contains("ep-"))
    }

    @Test
    fun matrix_404DoubaoWithBody() {
        val body = """{"error":{"message":"model not found"}}"""
        val msg = PhotoSolveProtocol.mapHttpError(404, body, "豆包").message!!
        assertTrue(msg.contains("404"))
        assertTrue(msg.contains("ep-"))
    }

    // ---------- 403 组合（无服务端 message 时状态码必须保留） ----------

    @Test
    fun forbidden403_emptyBodyKeepsStatus() {
        val msg = PhotoSolveProtocol.mapHttpError(403, "", "DeepSeek").message!!
        assertTrue(msg.contains("403"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun forbidden403_malformedBodyKeepsStatus() {
        val msg = PhotoSolveProtocol.mapHttpError(403, "not json at all", "DeepSeek").message!!
        assertTrue(msg.contains("403"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun forbidden403_bodyWithoutErrorMessageKeepsStatus() {
        val msg = PhotoSolveProtocol.mapHttpError(403, """{"foo":1}""", "DeepSeek").message!!
        assertTrue(msg.contains("403"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun forbidden403_doubaoKeepsStatus() {
        val msg = PhotoSolveProtocol.mapHttpError(403, null, "豆包").message!!
        assertTrue(msg.contains("403"))
        assertTrue(msg.contains("重试"))
    }

    // ---------- 500 / 502 / 503 兜底组合（无可用服务端 message 时状态码必须保留） ----------

    @Test
    fun server500_nullBodyKeepsStatus() {
        val msg = PhotoSolveProtocol.mapHttpError(500, null, "DeepSeek").message!!
        assertTrue(msg.contains("500"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun server500_errorObjectWithoutMessageKeepsStatus() {
        val msg = PhotoSolveProtocol.mapHttpError(500, """{"error":{}}""", "DeepSeek").message!!
        assertTrue(msg.contains("500"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun server500_nullMessageKeepsStatus() {
        val msg = PhotoSolveProtocol.mapHttpError(500, """{"error":{"message":null}}""", "DeepSeek").message!!
        assertTrue(msg.contains("500"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun server500_arrayBodyKeepsStatus() {
        val msg = PhotoSolveProtocol.mapHttpError(500, "[1,2]", "DeepSeek").message!!
        assertTrue(msg.contains("500"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun server502_nullBodyKeepsStatus() {
        val msg = PhotoSolveProtocol.mapHttpError(502, null, "豆包").message!!
        assertTrue(msg.contains("502"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun server503_nullBodyKeepsStatus() {
        val msg = PhotoSolveProtocol.mapHttpError(503, null, "DeepSeek").message!!
        assertTrue(msg.contains("503"))
        assertTrue(msg.contains("重试"))
    }

    // ---------- 全流程模拟：非数学科目 × 两路（同一解析路径出七段齐全结果） ----------

    /** 把模拟 JSON 包进 chat/completions 信封，走 extractModelContent + parseResult。 */
    private fun parseViaEnvelope(mockJson: String): PhotoSolveResult {
        val escaped = mockJson
            .replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n")
        val envelope = """{"id":"chatcmpl-mock-v914","choices":[{"index":0,"message":
            {"role":"assistant","content":"$escaped"},"finish_reason":"stop"}]}"""
        val content = PhotoSolveProtocol.extractModelContent(envelope)
        assertTrue("信封必须抠出模型文本", content != null)
        return PhotoSolveProtocol.parseResult(content!!)
    }

    @Test
    fun fullPath_physicsExperimentViaDoubao() {
        // 豆包路：视觉模型 + 图片 + OCR 题干；实验题七段齐全
        val req = PhotoSolveProtocol.buildRequestJson(
            "豆包", "doubao-seed-1-6-vision-250815",
            "打点计时器纸带求加速度", "AAAABBBB")
        assertTrue(req.contains("image_url"))
        assertTrue(req.contains("打点计时器"))
        val r = parseViaEnvelope(PhotoSolveProtocol.mockResponseJsonFor("物理", "实验"))
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
        assertTrue(r.conclusion.contains("0.80 m/s²"))
    }

    @Test
    fun fullPath_chemistryViaDeepSeek() {
        // DeepSeek 路：只发 OCR 文字、不发图；化学计算题七段齐全
        val req = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "铁与稀盐酸反应求氢气体积", "AAAABBBB")
        assertFalse(req.contains("image_url"))
        assertTrue(req.contains("铁与稀盐酸"))
        val r = parseViaEnvelope(PhotoSolveProtocol.mockResponseJsonFor("化学"))
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
        assertTrue(r.conclusion.contains("2.24 L"))
    }

    @Test
    fun fullPath_englishViaDoubao() {
        val req = PhotoSolveProtocol.buildRequestJson(
            "豆包", "doubao-seed-1-6-vision-250815",
            "Neither of them is/are coming", "AAAABBBB")
        assertTrue(req.contains("image_url"))
        val r = parseViaEnvelope(PhotoSolveProtocol.mockResponseJsonFor("英语"))
        assertTrue(r.isComplete())
        assertEquals("英语", r.subject)
        assertTrue(r.conclusion.contains("答案：is"))
    }

    // ---------- 模拟回落：未知学科 / 未知题型 ----------

    @Test
    fun mockFallback_unknownSubjectReturnsMathDefault() {
        // 语文已删除、历史不在六科内：未知学科回落到默认数学二次函数题
        val r = PhotoSolveProtocol.mockResultFor("历史")
        assertEquals("数学", r.subject)
        assertTrue(r.question.contains("f(x)"))
        assertTrue(r.isComplete())
    }

    @Test
    fun mockFallback_unknownTypeFallsThroughToSubject() {
        // 未知题型不回落到数学，而是按学科分支返回对应学科题
        val r = PhotoSolveProtocol.mockResultFor("物理", "阅读理解")
        assertEquals("物理", r.subject)
        assertTrue(r.isComplete())
    }

    // ---------- 请求结构：采样参数与两路端点 ----------

    @Test
    fun requestStructure_samplingParams() {
        val json = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求最值", null)
        val root = Json.parseToJsonElement(json).jsonObject
        assertEquals(0.2, root["temperature"]?.jsonPrimitive?.doubleOrNull)
        assertEquals(4096, root["max_tokens"]?.jsonPrimitive?.intOrNull)
        assertEquals(false, root["stream"]?.jsonPrimitive?.contentOrNull?.toBoolean())
        assertEquals("deepseek-chat", root["model"]?.jsonPrimitive?.content)
        val system = root["messages"]!!.jsonArray[0].jsonObject
        assertEquals("system", system["role"]?.jsonPrimitive?.content)
        assertTrue(system["content"]?.jsonPrimitive?.contentOrNull!!.contains("只输出一个 JSON 对象"))
    }

    @Test
    fun endpoint_bothProvidersExplicit() {
        assertEquals(
            "https://ark.cn-beijing.volces.com/api/v3/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包"))
        assertEquals(
            "https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl("DeepSeek"))
        assertEquals("doubao-seed-1-6-vision-250815", PhotoSolveProtocol.defaultModel("豆包"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("DeepSeek"))
    }

    // ---------- 文案与工具函数 ----------

    @Test
    fun errorTexts_timeoutNetworkBadResponseAreDistinct() {
        val timeout = PhotoSolveProtocol.timeoutError().message!!
        val network = PhotoSolveProtocol.networkError("DNS fail").message!!
        val bad = PhotoSolveProtocol.badResponseError("返回内容为空或格式异常").message!!
        assertNotEquals(timeout, network)
        assertNotEquals(timeout, bad)
        assertNotEquals(network, bad)
        assertTrue(timeout.contains("超时"))
        assertTrue(network.contains("网络") && network.contains("DNS fail"))
        assertTrue(bad.contains("返回内容为空或格式异常") && bad.contains("重试"))
    }

    @Test
    fun missingSegments_emptyResultListsAllSeven() {
        assertEquals(
            listOf("识别题干", "学科", "思路分析", "完整解答", "结论", "得分点", "易错点"),
            PhotoSolveResult().missingSegments())
        assertTrue(PhotoSolveResult().isEmpty())
        assertFalse(PhotoSolveResult().isComplete())
    }

    @Test
    fun extractModelContent_firstChoiceWins() {
        val body = """{"choices":[
            {"message":{"role":"assistant","content":"第一条"}},
            {"message":{"role":"assistant","content":"第二条"}}]}"""
        assertEquals("第一条", PhotoSolveProtocol.extractModelContent(body))
    }

    @Test
    fun extractModelContent_emptyChoicesIsNull() {
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[]}"""))
    }
}
