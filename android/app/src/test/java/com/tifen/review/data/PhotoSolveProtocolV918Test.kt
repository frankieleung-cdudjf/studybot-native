// StudyBot v9.18 Lane D — 拍照解题模拟 Key 自测继续覆盖（JVM，不联网、不用真实 Key）。
//
// 在 v9.17（285 个）基础上新增 44 个用例，全部针对 origin/main（6377ba4）编写，
// 只加测试与文档，不改生产代码。覆盖 v9.17 及之前未触及的组合与边界：
// ① 双 Key 请求构造：双服务商端点/模型/采样参数对照、决定是否发图的
//    是 provider 而非 model 名、OCR 特殊字符 JSON 往返、system 提示双端一致；
// ② 截断/围栏边界：围栏内完整 JSON 仍可抠出、双对象第二对象截断取首个、
//    完整对象后多余 "{" 不判截断、前导散文/闭合围栏使截断判定失效、
//    围栏截断走 parseResult 原文兜底、步骤数组内截断；
// ③ parseResult 类型宽容：步骤取字符串单值、数组含 null/嵌套对象/数组、
//    布尔与 null 字段置空、结论数字置空、Unicode 转义解码、重复键取后者；
// ④ mapHttpError 默认分支异常 body：空字符串 message、error 为 null、
//    顶层数组 body、503 中文服务端信息保留、500→429→200 与双 404 序列；
// ⑤ classifyIOException 边界：SSLException 带 timed out、UnknownHost 带
//    timeout 文案（message 优先于类型）、中英混合 timeout、FileNotFoundException
//    归网络、timeout 文案精确字符串、message 恰为 "timed out"；
// ⑥ 手动开始守卫顺序：空白 Key 优先于非空 OCR、provider 带尾空格/英文名
//    不命中"豆包"、哨兵先于 provider 形态、四步守卫序列；
// ⑦ 立体几何七段结构（结论精确字符串：二面角钝角、正切 −√6/3，U+2212）：
//    钝角只在最后一步出现、缺结论/缺思路/缺得分点三态、围栏内完整二面角、
//    结论处截断三联断言、空步骤但结论精确。
// 假 Key 说明：本文件只用 "TEST-MOCK" 哨兵常量名义与模拟服务端 body 字符串，
// 不含任何真实 Key；不联网、不索要真实 Key。18 道三电荷题、v8.3 文件、语文均未动。

package com.tifen.review.data

import java.io.FileNotFoundException
import java.io.IOException
import java.net.UnknownHostException
import javax.net.ssl.SSLException
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV918Test {

    // ---------- 本地模拟器（与 v9.17 同款复刻，不含 Android 类，不联网） ----------
    private fun simulateServiceResponse(provider: String, status: Int, body: String): PhotoSolveResult {
        if (status !in 200..299) throw PhotoSolveProtocol.mapHttpError(status, body, provider)
        val content = PhotoSolveProtocol.extractModelContent(body)
            ?: throw PhotoSolveProtocol.badResponseError("返回内容为空或格式异常")
        if (PhotoSolveProtocol.isTruncatedJson(content)) {
            throw PhotoSolveProtocol.badResponseError("返回内容不完整（JSON 被截断）")
        }
        val result = PhotoSolveProtocol.parseResult(content)
        if (result.isEmpty()) throw PhotoSolveProtocol.badResponseError("返回内容为空或格式异常")
        return result
    }

    private fun envelopeWith(contentJson: String): String {
        val escaped = contentJson
            .replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n")
        return """{"id":"chatcmpl-mock","choices":[{"index":0,"message":
            {"role":"assistant","content":"$escaped"},"finish_reason":"stop"}]}"""
    }

    private fun simulateSolveGuards(apiKey: String, ocrText: String, provider: String): String {
        val key = apiKey.trim()
        if (key.isEmpty()) throw PhotoSolveProtocol.noApiKeyError()
        if (key == PhotoSolveProtocol.MOCK_SENTINEL_KEY) return "mock"
        if (provider != "豆包" && ocrText.isBlank()) throw PhotoSolveProtocol.ocrEmptyError()
        return "proceed"
    }

    private fun expectErrorMessage(block: () -> Unit): String {
        try {
            block()
        } catch (e: PhotoSolveException) {
            return e.message ?: ""
        }
        throw AssertionError("预期抛出 PhotoSolveException，但未抛出")
    }

    private fun parseRequest(provider: String, model: String, ocr: String, image: String?) =
        Json.parseToJsonElement(
            PhotoSolveProtocol.buildRequestJson(provider, model, ocr, image)
        ).jsonObject

    private fun dihedralMockResponseJson(): String = """
    {"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。",
    "subject":"数学",
    "analysis":"二面角问题：先找二面角的平面角（作垂线+连线），再在直角三角形中求正切；注意判断钝角，符号取负。",
    "solution_steps":["第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。",
    "第2步：由三垂线定理，∠A1EA 即为二面角 A1-BD-C1 的平面角。",
    "第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。",
    "第4步：由图可知二面角 A1-BD-C1 为钝角，故其正切值取负。"],
    "conclusion":"二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。",
    "score_points":["得分点1：找对平面角 ∠A1EA（2 分）","得分点2：算出 tan∠A1EA=√6/3（2 分）","得分点3：判断钝角取负，得 −√6/3（2 分）"],
    "pitfalls":["易错点1：平面角找错，误把线面角当二面角","易错点2：钝角忘取负号，写成 √6/3"]}
    """.trimIndent()

    // 二面角 JSON 变体：程序化删字段/置空步骤（不用字符串 replace，避免排版换行导致替换落空）
    private fun dihedralJsonWithout(vararg keys: String): String {
        val map = Json.parseToJsonElement(dihedralMockResponseJson()).jsonObject.toMutableMap()
        for (key in keys) map.remove(key)
        return Json.encodeToString(JsonObject.serializer(), JsonObject(map))
    }

    private fun dihedralJsonWithEmptySteps(): String {
        val map = Json.parseToJsonElement(dihedralMockResponseJson()).jsonObject.toMutableMap()
        map["solution_steps"] = JsonArray(emptyList())
        return Json.encodeToString(JsonObject.serializer(), JsonObject(map))
    }

    // ---------- A. 双 Key 请求构造 ----------

    @Test
    fun request_dualProvider_endpointsAndModelsDiffer() {
        // 同一道题、同一份 OCR：DeepSeek 与豆包走不同端点、不同默认模型，OCR 文本双端一致
        val ocr = "直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3"
        val ds = parseRequest("DeepSeek", PhotoSolveProtocol.defaultModel("DeepSeek"), ocr, "QUJD")
        val db = parseRequest("豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertEquals("https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl("DeepSeek"))
        assertEquals("https://ark.cn-beijing.volces.com/api/v3/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包"))
        assertEquals("deepseek-chat", ds["model"]!!.jsonPrimitive.content)
        assertEquals("doubao-seed-1-6-vision-250815", db["model"]!!.jsonPrimitive.content)
        assertNotEquals(ds["model"]!!.jsonPrimitive.content, db["model"]!!.jsonPrimitive.content)
        assertTrue(ds.toString().contains(ocr))
        assertTrue(db.toString().contains(ocr))
    }

    @Test
    fun request_dualProvider_sameSystemPromptBoth() {
        // 双服务商首条 system 消息内容完全一致：同一套"只输出 JSON + 七段"要求
        val ds = parseRequest("DeepSeek", "deepseek-chat", "题干", null)
        val db = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "题干", "QUJD")
        val dsSystem = ds["messages"]!!.jsonArray[0].jsonObject["content"]!!.jsonPrimitive.content
        val dbSystem = db["messages"]!!.jsonArray[0].jsonObject["content"]!!.jsonPrimitive.content
        assertEquals(dsSystem, dbSystem)
        assertTrue(dsSystem.contains("只输出一个 JSON 对象"))
        assertTrue(dsSystem.contains("solution_steps"))
    }

    @Test
    fun request_providerDecidesImageNotModelName_deepSeekWithDoubaoModelStillText() {
        // 决定是否发图的是 provider，不是 model 名：DeepSeek 路即使 model 填豆包视觉模型名，
        // 仍只发纯文字，不得出现 image_url
        val req = parseRequest("DeepSeek", "doubao-seed-1-6-vision-250815", "求二面角正切值", "QUJDREVGR0g=")
        val user = req["messages"]!!.jsonArray[1].jsonObject
        assertTrue(user["content"]!!.jsonPrimitive.isString)
        assertFalse(req.toString().contains("image_url"))
        assertFalse(req.toString().contains("QUJDREVGR0g="))
    }

    @Test
    fun request_providerDecidesImageNotModelName_doubaoWithDeepSeekModelStillImage() {
        // 反向：豆包路即使 model 填 deepseek-chat，仍发图文混合（图在前、文在后）
        val req = parseRequest("豆包", "deepseek-chat", "求二面角正切值", "QUJDREVGR0g=")
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonArray
        assertEquals(2, content.size)
        assertEquals("image_url", content[0].jsonObject["type"]!!.jsonPrimitive.content)
        assertEquals("text", content[1].jsonObject["type"]!!.jsonPrimitive.content)
        assertTrue(content[1].jsonObject["text"]!!.jsonPrimitive.content.contains("求二面角正切值"))
    }

    @Test
    fun request_ocrSpecialCharsRoundTrip() {
        // OCR 含引号、反斜杠、换行：请求体 JSON 编码后解析回来，OCR 原文一字不差
        val ocr = "已知 f(x) = \"x²\" \\ 求 f(1)\n求最大值"
        val req = parseRequest("DeepSeek", "deepseek-chat", ocr, null)
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonPrimitive.content
        assertTrue(content.contains(ocr))
        // 反斜杠与引号在请求体原文里须被转义，不得出现裸的未转义引号破坏 JSON
        val raw = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        assertTrue(raw.contains("\\\"x²\\\""))
        assertTrue(raw.contains("\\\\"))
    }

    @Test
    fun request_dualProvider_samplingParamsIdentical() {
        // 双服务商采样参数完全一致：temperature 0.2、max_tokens 4096、stream false
        for ((provider, model) in listOf(
            "DeepSeek" to "deepseek-chat",
            "豆包" to "doubao-seed-1-6-vision-250815"
        )) {
            val req = parseRequest(provider, model, "题干", "QUJD")
            assertEquals(0.2, req["temperature"]!!.jsonPrimitive.content.toDouble(), 0.0)
            assertEquals(4096, req["max_tokens"]!!.jsonPrimitive.content.toInt())
            assertEquals(false, req["stream"]!!.jsonPrimitive.content.toBoolean())
        }
    }

    // ---------- B. 截断 / 围栏边界 ----------

    @Test
    fun extract_fencedCompleteJsonExtractsObject() {
        // 围栏包裹的完整 JSON：extractJsonObject 仍能抠出对象（围栏只在"截断判定"里
        // 不认首字符 "{"，不影响完整对象的抠取）
        val json = """{"question":"题干","subject":"数学"}"""
        assertEquals(json, PhotoSolveProtocol.extractJsonObject("```json\n$json\n```"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("```json\n$json\n```"))
    }

    @Test
    fun extract_twoObjectsSecondTruncatedReturnsFirst() {
        // 两个对象、第二个截断未闭合：实现以最后一个 "}" 为锚（即第一个对象的 "}"），
        // 从第一个 "{" 抠到该处恰好是第一个完整对象，于是返回首个（与 v9.17 双完整
        // 对象取后者相对照：锚点决定取哪一个）
        val first = """{"question":"第一题","subject":"数学"}"""
        assertEquals(first, PhotoSolveProtocol.extractJsonObject("$first {\"question\":\"第二题\""))
    }

    @Test
    fun truncated_trailingOpenBraceAfterCompleteObjectIsFalse() {
        // 完整对象后多一个未闭合 "{"：extractJsonObject 已抠出完整对象，判定不截断
        assertFalse(PhotoSolveProtocol.isTruncatedJson("""{"question":"x"} {"""))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("""{"question":"x"} 还有后续 {"""))
    }

    @Test
    fun truncated_prosePrefixBeforeTruncatedJsonIsFalse() {
        // 截断 JSON 前有散文前言：去空白后首字符不是 "{"，不判截断（判定只认首字符）；
        // parseResult 同样抠不出对象，走原文兜底单步
        val text = "以下是解析：{\"question\":\"x"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertNull(PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
    }

    @Test
    fun truncated_fencedTruncatedWithClosingFenceIsFalse() {
        // 围栏截断即使带了闭合围栏 ```：首字符仍是 "`"，不判截断（与 v9.17 无闭合
        // 围栏用例相对照：有无闭合围栏都不改变判定）
        assertFalse(PhotoSolveProtocol.isTruncatedJson("```json\n{\"question\":\"x\n```"))
    }

    @Test
    fun parse_fencedTruncatedJsonFallsBackToSingleStep() {
        // 围栏截断文本：parseResult 抠不出对象，把整段原文（含围栏）当作单步解答，
        // 不抛错、不判空
        val text = "```json\n{\"question\":\"x"
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.question)
        assertFalse(r.isEmpty())
        assertFalse(r.isComplete())
    }

    @Test
    fun truncated_stepsArrayTruncatedIsTrue() {
        // 截断发生在 solution_steps 数组值中间：左括号多于右括号，判截断
        assertTrue(PhotoSolveProtocol.isTruncatedJson("""{"solution_steps":["第1步：算。"""))
        assertTrue(PhotoSolveProtocol.isTruncatedJson("""{"question":"题干","solution_steps":["第1步"""))
    }

    // ---------- C. parseResult 类型宽容 ----------

    @Test
    fun parse_stepsAsPlainStringBecomesSingleStep() {
        // solution_steps 是单个字符串而非数组：宽容分支把它收为一步（与 v9.17 数字/
        // 布尔混杂数组相对照：字符串单值走另一条兜底分支）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":"第1步：算。第2步：答。","conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(listOf("第1步：算。第2步：答。"), r.solutionSteps)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_stepsWithNullElementsFiltered() {
        // 步骤数组含 JSON null 元素：只保留非空字符串步骤，null 被滤掉不抛错
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":[null,"第1步：算。",null],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(listOf("第1步：算。"), r.solutionSteps)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_stepsWithNestedObjectsAndArraysFiltered() {
        // 步骤数组混入对象与数组元素：只有字符串元素保留，嵌套结构被滤掉
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":[{"step":"第1步"},"第1步：算。",["嵌套"],"第2步：答。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(listOf("第1步：算。", "第2步：答。"), r.solutionSteps)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_booleanAndNullFieldsFallBackToEmpty() {
        // 布尔型题干、null 型学科、数字型思路：全部按空值处理，不得抛错、不得拼进文本
        val r = PhotoSolveProtocol.parseResult(
            """{"question":true,"subject":null,"analysis":3.14,"solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("", r.question)
        assertEquals("", r.subject)
        assertEquals("", r.analysis)
        assertFalse(r.isComplete())
        assertEquals(listOf("识别题干", "学科", "思路分析"), r.missingSegments())
    }

    @Test
    fun parse_conclusionNumericFallsBackEmpty() {
        // 结论是数字：按空值处理，缺失清单只剩"结论"，其余六段齐全
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":42,"score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("", r.conclusion)
        assertFalse(r.isComplete())
        assertEquals(listOf("结论"), r.missingSegments())
    }

    @Test
    fun parse_unicodeEscapesDecoded() {
        // JSON Unicode 转义 \uXXXX：解析后还原为中文"二面角"，题干可正常比对
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"\u4e8c\u9762\u89d2\u6b63\u5207\u503c","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("二面角正切值", r.question)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_duplicateQuestionKeyKeepsLast() {
        // 同一 JSON 对象里 question 出现两次：以后一次为准（kotlinx 解析行为如实锁定；
        // 若将来换解析器须同步复核此用例）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"甲题干","question":"乙题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("乙题干", r.question)
        assertTrue(r.isComplete())
    }

    // ---------- D. mapHttpError 默认分支异常 body 与 HTTP 错误组合 ----------

    @Test
    fun default_500EmptyStringMessageFallsBackToStatusOnly() {
        // error.message 是空字符串：isNotBlank 不命中，只剩状态码，不得出现 "HTTP 500："
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":""}}""", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse("空 message 不得拼出冒号后缀，实际=$msg", msg.contains("HTTP 500："))
    }

    @Test
    fun default_500ErrorNullFallsBackToStatusOnly() {
        // error 本身是 null：取 message 时抛异常被捕获，只剩状态码
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":null}""", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse(msg.contains("HTTP 500："))
        assertFalse(msg.contains("null"))
    }

    @Test
    fun default_500TopLevelArrayBodyFallsBackToStatusOnly() {
        // body 顶层是数组而非对象：解析取 error 失败被捕获，只剩状态码
        val msg = PhotoSolveProtocol.mapHttpError(500, "[1, 2, 3]", "豆包").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse(msg.contains("HTTP 500："))
    }

    @Test
    fun default_503ChineseServerMessageKept() {
        // 503 + 中文服务端信息：状态码与中文信息同时保留（与 v9.16 502/503 只验
        // 状态码相对照：本用例锁定中文 message 透传）
        val msg = PhotoSolveProtocol.mapHttpError(
            503, """{"error":{"message":"服务暂时不可用"}}""", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 503：服务暂时不可用"))
    }

    @Test
    fun combo_500Then429Then200Success() {
        // 500（带服务端信息）→ 429 限流 → 200 成功：前两次文案定性不同，第三次完整
        val errors = mutableListOf<String>()
        var result: PhotoSolveResult? = null
        val attempts = listOf(
            500 to """{"error":{"message":"model overloaded"}}""",
            429 to """{"error":{"message":"rate limit exceeded"}}""",
            200 to envelopeWith(PhotoSolveProtocol.mockResponseJson())
        )
        for ((status, body) in attempts) {
            try {
                result = simulateServiceResponse("DeepSeek", status, body)
                break
            } catch (e: PhotoSolveException) {
                errors.add(e.message ?: "")
            }
        }
        assertEquals(2, errors.size)
        assertTrue(errors[0].contains("HTTP 500：model overloaded"))
        assertTrue(errors[1].contains("限流"))
        assertNotEquals(errors[0], errors[1])
        assertNotNull(result)
        assertTrue(result!!.isComplete())
    }

    @Test
    fun combo_doubao404ThenDeepSeek404MessagesDiffer() {
        // 同一份"未找到" body：豆包 404 给 ep- 接入点提示，DeepSeek 404 给通用模型提示；
        // 两次都含 404，但文案互不相同
        val dbMsg = PhotoSolveProtocol.mapHttpError(
            404, """{"error":{"message":"not found"}}""", "豆包").message!!
        val dsMsg = PhotoSolveProtocol.mapHttpError(
            404, """{"error":{"message":"not found"}}""", "DeepSeek").message!!
        assertTrue(dbMsg.contains("404"))
        assertTrue(dsMsg.contains("404"))
        assertTrue(dbMsg.contains("ep-"))
        assertFalse(dsMsg.contains("ep-"))
        assertNotEquals(dbMsg, dsMsg)
    }

    // ---------- E. classifyIOException 边界 ----------

    @Test
    fun classify_sslExceptionWithTimedOutMessageIsTimeout() {
        // SSLException 不是 InterruptedIOException 子类，但 message 含 "timed out"：
        // message 分支判超时（类型与 message 冲突时 message 优先的又一例）
        val msg = PhotoSolveProtocol.classifyIOException(
            SSLException("Read timed out")).message!!
        assertTrue(msg.contains("超时"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_unknownHostWithTimeoutMessageIsTimeout() {
        // UnknownHostException 平时判网络错误，但 message 一旦含 timeout 就判超时：
        // 同一异常类型因 message 不同走不同分支
        val plain = PhotoSolveProtocol.classifyIOException(
            UnknownHostException("api.deepseek.com")).message!!
        assertTrue(plain.contains("网络"))
        assertFalse(plain.contains("超时"))
        val withTimeout = PhotoSolveProtocol.classifyIOException(
            UnknownHostException("api.deepseek.com timed out")).message!!
        assertTrue(withTimeout.contains("超时"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, withTimeout)
    }

    @Test
    fun classify_mixedChineseEnglishTimeoutMessageIsTimeout() {
        // 中英混合 message："连接 timeout，请重试"含英文 timeout 关键词，判超时
        // （与 v9.17 纯中文"请求超时"不触发相对照：是否触发只看英文关键词）
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("连接 timeout，请重试")).message!!
        assertTrue(msg.contains("超时"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_fileNotFoundExceptionIsNetwork() {
        // FileNotFoundException 是 IOException 子类、无 timeout 文案：按普通网络错误处理，
        // 原始 detail 保留在文案里
        val msg = PhotoSolveProtocol.classifyIOException(
            FileNotFoundException("config.json (No such file)")).message!!
        assertTrue(msg.contains("网络"))
        assertFalse(msg.contains("超时"))
        assertTrue(msg.contains("config.json"))
    }

    @Test
    fun classify_timeoutErrorExactMessage() {
        // 超时文案精确字符串锁定：60 秒、无响应、检查网络后重试三要素齐全
        assertEquals(
            "请求超时（60 秒无响应）。请检查网络后重试。",
            PhotoSolveProtocol.timeoutError().message
        )
    }

    @Test
    fun classify_messageExactlyTimedOutIsTimeout() {
        // message 恰好就是 "timed out" 两个词：仍判超时（关键词匹配不要求前后文）
        val msg = PhotoSolveProtocol.classifyIOException(IOException("timed out")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    // ---------- F. 手动开始守卫顺序 ----------

    @Test
    fun guard_blankKeyBeatsNonEmptyOcr() {
        // Key 为空、OCR 非空：Key 检查在最前，仍报无 Key（与 v9.16 空白 Key +
        // 空 OCR 相对照：OCR 有无都不影响 Key 优先）
        val msg = expectErrorMessage {
            simulateSolveGuards("   ", "已知函数 f(x) = x²", "DeepSeek")
        }
        assertTrue(msg.contains("尚未配置"))
        assertFalse(msg.contains("重拍"))
    }

    @Test
    fun guard_providerWithTrailingSpaceIsOcrGated() {
        // provider 带尾空格："豆包 " 不等于 "豆包"，OCR 门照常生效（provider 不做 trim）
        val msg = expectErrorMessage { simulateSolveGuards("sk-mock-key", "", "豆包 ") }
        assertTrue(msg.contains("重拍"))
    }

    @Test
    fun guard_providerEnglishDoubaoIsOcrGated() {
        // provider 写英文 "doubao"：不等于中文"豆包"，OCR 门照常生效
        val msg = expectErrorMessage { simulateSolveGuards("sk-mock-key", "", "doubao") }
        assertTrue(msg.contains("重拍"))
    }

    @Test
    fun guard_mockKeyBeatsProviderCaseMismatch() {
        // 哨兵检查先于 provider 分支：哨兵 + 英文 provider + 空 OCR 仍直通 mock
        assertEquals("mock", simulateSolveGuards(PhotoSolveProtocol.MOCK_SENTINEL_KEY, "", "doubao"))
        assertEquals("mock", simulateSolveGuards(PhotoSolveProtocol.MOCK_SENTINEL_KEY, "", "豆包 "))
    }

    @Test
    fun guard_sequenceNoKeyThenOcrThenProceed() {
        // 四步守卫序列：无 Key → 错 Key 空 OCR 报 OCR → 补 OCR 放行 → 切豆包清空 OCR 仍放行；
        // 每一步的错误/放行文案互不相同
        val noKey = expectErrorMessage { simulateSolveGuards("", "", "DeepSeek") }
        assertTrue(noKey.contains("尚未配置"))
        val ocrErr = expectErrorMessage { simulateSolveGuards("sk-mock-key", "", "DeepSeek") }
        assertTrue(ocrErr.contains("重拍"))
        assertNotEquals(noKey, ocrErr)
        assertEquals("proceed", simulateSolveGuards("sk-mock-key", "已知函数 f(x)", "DeepSeek"))
        assertEquals("proceed", simulateSolveGuards("sk-mock-key", "", "豆包"))
    }

    // ---------- G. 立体几何七段结构（结论精确字符串：二面角钝角、正切 −√6/3） ----------

    @Test
    fun dihedral_stepsMentionObtuseOnlyInLastStep() {
        // "钝角"只在第 4 步出现：前三步只算平面角与正切（锐角中间值），符号判断
        // 是最后一步的事；结论同步为钝角 + −√6/3
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertTrue(r.isComplete())
        assertFalse(r.solutionSteps[0].contains("钝角"))
        assertFalse(r.solutionSteps[1].contains("钝角"))
        assertFalse(r.solutionSteps[2].contains("钝角"))
        assertTrue(r.solutionSteps[3].contains("钝角"))
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
    }

    @Test
    fun dihedral_missingOnlyConclusion() {
        // 只缺结论：非完整，缺失清单恰好是 ["结论"]，其余六段齐全、题干精确
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("conclusion"))
        assertFalse(r.isEmpty())
        assertFalse(r.isComplete())
        assertEquals(listOf("结论"), r.missingSegments())
        assertTrue(r.question.contains("二面角 A1-BD-C1"))
        assertEquals(4, r.solutionSteps.size)
    }

    @Test
    fun dihedral_missingOnlyAnalysis() {
        // 只缺思路分析：缺失清单恰好是 ["思路分析"]，结论仍精确为钝角 + −√6/3
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("analysis"))
        assertFalse(r.isComplete())
        assertEquals(listOf("思路分析"), r.missingSegments())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
    }

    @Test
    fun dihedral_missingOnlyScorePoints() {
        // 只缺得分点：缺失清单恰好是 ["得分点"]，步骤与易错点齐全
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("score_points"))
        assertFalse(r.isComplete())
        assertEquals(listOf("得分点"), r.missingSegments())
        assertEquals(2, r.pitfalls.size)
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
    }

    @Test
    fun dihedral_parseFromFencedCompleteJson() {
        // 围栏包裹的完整二面角 JSON：仍解析完整，结论精确字符串不变
        val r = PhotoSolveProtocol.parseResult("```json\n${dihedralMockResponseJson()}\n```")
        assertTrue(r.isComplete())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
        assertTrue(r.solutionSteps[3].contains("钝角"))
    }

    @Test
    fun dihedral_truncatedAfterConclusion() {
        // 结论处截断的三联断言：isTruncatedJson 判真、extractJsonObject 为 null、
        // parseResult 原文兜底单步仍含"钝角"与"−√6"
        val text = """{"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。","analysis":"二面角问题","solution_steps":["第1步：作垂线。"],"conclusion":"二面角 A1-BD-C1 为钝角，其正切值为 −√6"""
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertNull(PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertTrue(r.solutionSteps[0].contains("钝角"))
        assertTrue(r.solutionSteps[0].contains("−√6"))
        assertFalse(r.isComplete())
    }

    @Test
    fun dihedral_emptyStepsButConclusionExact() {
        // 步骤为空数组、其余六段齐全：缺失清单只剩 ["完整解答"]，结论仍精确
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithEmptySteps())
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答"), r.missingSegments())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
        assertEquals("数学", r.subject)
    }
}
