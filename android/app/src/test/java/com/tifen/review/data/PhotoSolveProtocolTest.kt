// StudyBot v9.6 Lane 5 — 拍照解题协议单测（JVM，不联网、不用真实 Key）。
// 覆盖：模拟返回解析、``` 包裹 JSON、非 JSON 兜底、缺失字段默认值、
// DeepSeek 纯文字请求（无 image_url）、豆包图文请求（含 image_url）、
// HTTP 错误映射（401/402/429/404/500）、模型回复提取。

package com.tifen.review.data

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.net.SocketTimeoutException

class PhotoSolveProtocolTest {

    @Test
    fun mockResult_parsesAllSections() {
        val r = PhotoSolveProtocol.mockResult()
        assertEquals("数学", r.subject)
        assertTrue(r.question.isNotBlank())
        assertTrue(r.analysis.isNotBlank())
        assertEquals(3, r.solutionSteps.size)
        assertTrue(r.conclusion.contains("最小值是 2"))
        assertEquals(3, r.scorePoints.size)
        assertEquals(2, r.pitfalls.size)
    }

    @Test
    fun parseResult_extractsJsonWrappedInFences() {
        val text = "好的，这是解析：\n```json\n" +
            "{\"question\":\"求 1+1 的值\",\"subject\":\"数学\"," +
            "\"solution_steps\":[\"第1步：1+1=2\"],\"conclusion\":\"2\"," +
            "\"score_points\":[],\"pitfalls\":[]}\n```\n完毕。"
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals("求 1+1 的值", r.question)
        assertEquals(listOf("第1步：1+1=2"), r.solutionSteps)
        assertEquals("2", r.conclusion)
    }

    @Test
    fun parseResult_plainTextFallsBackToSingleStep() {
        val r = PhotoSolveProtocol.parseResult("这是一段没有 JSON 的解析文字。")
        assertEquals(listOf("这是一段没有 JSON 的解析文字。"), r.solutionSteps)
        assertTrue(r.question.isEmpty())
    }

    @Test
    fun parseResult_partialJsonUsesDefaults() {
        val r = PhotoSolveProtocol.parseResult("{\"subject\":\"物理\"}")
        assertEquals("物理", r.subject)
        assertTrue(r.question.isEmpty())
        assertTrue(r.solutionSteps.isEmpty())
        assertTrue(r.scorePoints.isEmpty())
    }

    @Test
    fun parseResult_stringStepsAccepted() {
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":\"单步解答文字\",\"score_points\":\"一个得分点\"}")
        assertEquals(listOf("单步解答文字"), r.solutionSteps)
        assertEquals(listOf("一个得分点"), r.scorePoints)
    }

    @Test
    fun extractJsonObject_returnsNullForPlainText() {
        assertNull(PhotoSolveProtocol.extractJsonObject("没有大括号"))
    }

    @Test
    fun buildRequest_deepSeekIsTextOnly() {
        val json = PhotoSolveProtocol.buildRequestJson(
            provider = "DeepSeek", model = "deepseek-chat",
            ocrText = "求 f(x) 的最大值", imageBase64 = "AAAABBBB")
        assertFalse("DeepSeek 请求不得含 image_url", json.contains("image_url"))
        assertFalse("DeepSeek 请求不得含 base64 图片", json.contains("AAAABBBB"))
        assertTrue(json.contains("求 f(x) 的最大值"))
        val model = Json.parseToJsonElement(json).jsonObject["model"]
            ?.jsonPrimitive?.content
        assertEquals("deepseek-chat", model)
    }

    @Test
    fun buildRequest_doubaoIncludesImage() {
        val json = PhotoSolveProtocol.buildRequestJson(
            provider = "豆包", model = "doubao-seed-1-6-vision-250815",
            ocrText = "证明 CN⊥平面", imageBase64 = "AAAABBBB")
        assertTrue(json.contains("image_url"))
        assertTrue(json.contains("data:image/jpeg;base64,AAAABBBB"))
        assertTrue(json.contains("证明 CN⊥平面"))
    }

    @Test
    fun defaultModel_perProvider() {
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("DeepSeek"))
        assertEquals(
            "doubao-seed-1-6-vision-250815",
            PhotoSolveProtocol.defaultModel("豆包"))
    }

    @Test
    fun extractModelContent_parsesChatCompletion() {
        val body = """{"id":"chatcmpl-1","choices":[{"index":0,"message":
            {"role":"assistant","content":"{\"conclusion\":\"答案是 2\"}"},
            "finish_reason":"stop"}]}"""
        val content = PhotoSolveProtocol.extractModelContent(body)
        assertNotNull(content)
        assertTrue(content!!.contains("答案是 2"))
    }

    @Test
    fun extractModelContent_returnsNullOnEmpty() {
        assertNull(PhotoSolveProtocol.extractModelContent("{\"choices\":[]}"))
        assertNull(PhotoSolveProtocol.extractModelContent("not json"))
    }

    @Test
    fun mapHttpError_unauthorized() {
        val e = PhotoSolveProtocol.mapHttpError(401, null, "DeepSeek")
        assertTrue(e.message!!.contains("401"))
        assertTrue(e.message!!.contains("Key"))
    }

    @Test
    fun mapHttpError_quota() {
        assertTrue(PhotoSolveProtocol.mapHttpError(429, null, "DeepSeek").message!!.contains("429"))
        assertTrue(PhotoSolveProtocol.mapHttpError(402, null, "豆包").message!!.contains("402"))
    }

    @Test
    fun mapHttpError_doubao404MentionsEndpointId() {
        val e = PhotoSolveProtocol.mapHttpError(404, null, "豆包")
        assertTrue(e.message!!.contains("ep-"))
    }

    @Test
    fun mapHttpError_otherKeepsStatusAndServerMessage() {
        val body = """{"error":{"message":"model overloaded"}}"""
        val e = PhotoSolveProtocol.mapHttpError(500, body, "DeepSeek")
        // v9.14：默认分支统一为 "HTTP $status：$serverMsg"，状态码与服务端信息须同时保留。
        assertTrue(e.message!!.contains("500"))
        assertTrue(e.message!!.contains("model overloaded"))
    }

    @Test
    fun mapHttpError_403KeepsStatusAndServerMessage() {
        val body = """{"error":{"message":"insufficient permissions"}}"""
        val e = PhotoSolveProtocol.mapHttpError(403, body, "DeepSeek")
        assertTrue(e.message!!.contains("403"))
        assertTrue(e.message!!.contains("insufficient permissions"))
    }

    @Test
    fun classifyIOException_socketTimeoutIsTimeout() {
        val e = PhotoSolveProtocol.classifyIOException(SocketTimeoutException("Read timed out"))
        assertTrue(e.message!!.contains("超时"))
    }

    @Test
    fun classifyIOException_plainIOExceptionWithTimeoutMessageIsTimeout() {
        val e = PhotoSolveProtocol.classifyIOException(IOException("Read timed out"))
        assertTrue(e.message!!.contains("超时"))
    }

    @Test
    fun classifyIOException_otherIOExceptionIsNetworkError() {
        val e = PhotoSolveProtocol.classifyIOException(IOException("Connection reset by peer"))
        assertTrue(e.message!!.contains("网络连接失败"))
        assertFalse(e.message!!.contains("超时"))
    }

    @Test
    fun errorMessages_areUserFacingChinese() {
        assertTrue(PhotoSolveProtocol.noApiKeyError().message!!.contains("设置"))
        assertTrue(PhotoSolveProtocol.ocrEmptyError().message!!.contains("重拍"))
        assertTrue(PhotoSolveProtocol.timeoutError().message!!.contains("超时"))
    }
}
