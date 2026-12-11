// StudyBot v9.19 Lane D — 拍照解题模拟 Key 自测继续覆盖（JVM，不联网、不用真实 Key）。
//
// 在 v9.18（329 个）基础上新增 42 个用例，全部针对 origin/main（1b38bcb）编写，
// 只加测试与文档，不改生产代码。覆盖 v9.18 及之前未触及的组合与边界：
// ① 双 Key 请求构造：空模型名原样透传、豆包 ep- 接入点模型名、DeepSeek 自定义模型名、
//    base64 含 +/= 往返、OCR 为空时豆包仍只发图+固定提示文、OCR 纯空白视为空；
// ② 截断/围栏边界：左右括号相等但非法不判截断、右括号多于左括号不判截断、
//    空对象 {} 合法、仅 "{" 加空白判截断、字符串值内花括号不影响抠取、
//    截断发生在字符串值内花括号处；
// ③ parseResult 类型宽容：得分点取字符串单值、易错点数字数组滤空、
//    全空字符串字段判空结果、纯空白步骤滤除、未知字段忽略、
//    题干为嵌套对象置空、步骤数组的数组元素滤除；
// ④ mapHttpError 默认分支与 HTTP 错误组合：布尔型 message 透传字面量、
//    数组型 message 回落只剩状态码、200 空 choices 走空响应错、
//    401→200、402→200、豆包 404→DeepSeek 200、429 两次→200；
// ⑤ classifyIOException 边界：大写 TIMEOUT / TIMED OUT、复数 timeouts、
//    InterruptedIOException 空 message、空 message 普通 IOException、
//    SocketTimeoutException（InterruptedIOException 子类）；
// ⑥ 手动开始守卫顺序：哨兵 Key 前后空格被 trim、哨兵大小写敏感、
//    哨兵先于 DeepSeek 的 OCR 门、纯空白 OCR 触发 OCR 门、provider 空串被 OCR 门拦截；
// ⑦ 立体几何七段结构（结论精确字符串：二面角钝角、正切 −√6/3，U+2212）：
//    只缺易错点、只缺学科、题干与结论双缺、三垂线定理与 √6/3 内容断言、
//    ASCII 连字符版结论与精确字符串不等。
// 假 Key 说明：本文件只用 "TEST-MOCK" 哨兵常量名义与 "sk-mock-key" 虚构占位
// 字符串（带 mock 标记）及模拟服务端 body 字符串，不含任何真实 Key；
// 不联网、不索要真实 Key。18 道三电荷题、v8.3 文件、语文均未动。

package com.tifen.review.data

import java.io.IOException
import java.io.InterruptedIOException
import java.net.SocketTimeoutException
import kotlinx.serialization.json.Json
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

class PhotoSolveProtocolV919Test {

    // ---------- 本地模拟器（与 v9.18 同款复刻，不含 Android 类，不联网） ----------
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

    // 二面角 JSON 变体：程序化删字段（不用字符串 replace，避免排版换行导致替换落空，见 v9.18 §5）
    private fun dihedralJsonWithout(vararg keys: String): String {
        val map = Json.parseToJsonElement(dihedralMockResponseJson()).jsonObject.toMutableMap()
        for (key in keys) map.remove(key)
        return Json.encodeToString(JsonObject.serializer(), JsonObject(map))
    }

    private fun dihedralJsonWithConclusion(conclusion: String): String {
        val map = Json.parseToJsonElement(dihedralMockResponseJson()).jsonObject.toMutableMap()
        map["conclusion"] = Json.parseToJsonElement("\"$conclusion\"")
        return Json.encodeToString(JsonObject.serializer(), JsonObject(map))
    }

    // ---------- A. 双 Key 请求构造 ----------

    @Test
    fun request_emptyModelNamePassedThroughBothProviders() {
        // 模型名传空串：buildRequestJson 不做默认值回填，原样发出 ""；
        // 端点仍按 provider 区分，采样参数不变
        val ds = parseRequest("DeepSeek", "", "题干", null)
        val db = parseRequest("豆包", "", "题干", "QUJD")
        assertEquals("", ds["model"]!!.jsonPrimitive.content)
        assertEquals("", db["model"]!!.jsonPrimitive.content)
        assertEquals("https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl("DeepSeek"))
        assertEquals("https://ark.cn-beijing.volces.com/api/v3/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包"))
        assertEquals(0.2, ds["temperature"]!!.jsonPrimitive.content.toDouble(), 0.0)
    }

    @Test
    fun request_doubaoEndpointWithEpModelId() {
        // 豆包路 model 填方舟接入点 ID（ep-…）：端点仍是 Ark 端点，模型名原样保留
        val req = parseRequest("豆包", "ep-20261211-abc123", "题干", "QUJD")
        assertEquals("ep-20261211-abc123", req["model"]!!.jsonPrimitive.content)
        assertEquals("https://ark.cn-beijing.volces.com/api/v3/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包"))
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonArray
        assertEquals("image_url", content[0].jsonObject["type"]!!.jsonPrimitive.content)
    }

    @Test
    fun request_deepSeekCustomModelNamePreservedTextOnly() {
        // DeepSeek 路 model 填 deepseek-reasoner：模型名原样保留，仍只发纯文字，不得带图
        val req = parseRequest("DeepSeek", "deepseek-reasoner", "求二面角正切值", "QUJDREVGR0g=")
        assertEquals("deepseek-reasoner", req["model"]!!.jsonPrimitive.content)
        val user = req["messages"]!!.jsonArray[1].jsonObject
        assertTrue(user["content"]!!.jsonPrimitive.isString)
        assertFalse(req.toString().contains("image_url"))
    }

    @Test
    fun request_imageBase64WithPlusSlashEqualsRoundTrip() {
        // base64 含 +、/、=：data URL 里原样保留，解析回来一字不差（不得被 URL 编码改写）
        val b64 = "QUJD+/=="
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "题干", b64)
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonArray
        val url = content[0].jsonObject["image_url"]!!.jsonObject["url"]!!.jsonPrimitive.content
        assertEquals("data:image/jpeg;base64,$b64", url)
        assertTrue(url.contains("+/=="))
    }

    @Test
    fun request_doubaoEmptyOcrWithImageSendsFixedPromptOnly() {
        // OCR 为空、豆包有图：仍发图文混合，文字部分只有固定提示句，不拼"照片识别出的题干文字"
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "", "QUJD")
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonArray
        assertEquals(2, content.size)
        assertEquals("请解答下面这道题，按要求只输出 JSON。",
            content[1].jsonObject["text"]!!.jsonPrimitive.content)
        assertFalse(req.toString().contains("照片识别出"))
    }

    @Test
    fun request_ocrWhitespaceOnlyTreatedAsBlank() {
        // OCR 只有空白与换行：isNotBlank 为假，DeepSeek 内容只有固定提示句，不拼 OCR 段
        val req = parseRequest("DeepSeek", "deepseek-chat", "   \n  ", null)
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonPrimitive.content
        assertEquals("请解答下面这道题，按要求只输出 JSON。", content)
        assertFalse(content.contains("照片识别出"))
    }

    // ---------- B. 截断 / 围栏边界 ----------

    @Test
    fun truncated_equalBracesButInvalidJsonIsFalse() {
        // 左右花括号数相等（1 比 1）但内容非法：extract 抠不出，判定仍不截断
        // （截断判定只认"左多于右"，不认"解析失败"本身）
        assertNull(PhotoSolveProtocol.extractJsonObject("""{"question":}"""))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("""{"question":}"""))
    }

    @Test
    fun truncated_moreRightBracesThanLeftIsFalse() {
        // 右花括号多于左花括号：extract 抠不出（多余 "}" 破坏解析），判定仍不截断
        assertNull(PhotoSolveProtocol.extractJsonObject("""{"question":"x"}}"""))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("""{"question":"x"}}"""))
    }

    @Test
    fun truncated_emptyBracesIsValidJsonNotTruncated() {
        // 空对象 {} 是合法 JSON：extract 抠出、判定不截断；parseResult 得空结果
        // （空结果由 Service 层另行按空响应处理，不走截断分支）
        assertEquals("{}", PhotoSolveProtocol.extractJsonObject("{}"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("{}"))
        assertTrue(PhotoSolveProtocol.parseResult("{}").isEmpty())
    }

    @Test
    fun truncated_loneOpeningBraceWithSpacesIsTrue() {
        // 仅一个 "{" 加空白：去空白后首字符是 "{"、左多于右，判截断
        assertTrue(PhotoSolveProtocol.isTruncatedJson("  {  "))
        assertNull(PhotoSolveProtocol.extractJsonObject("  {  "))
    }

    @Test
    fun truncated_bracesInsideStringValueDoNotBreakExtract() {
        // 字符串值里带花括号 {1,2,3}：完整 JSON 仍能抠出，题干原样保留花括号内容
        val json = """{"question":"集合 {1,2,3} 的元素个数","subject":"数学"}"""
        assertEquals(json, PhotoSolveProtocol.extractJsonObject(json))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(json))
        assertEquals("集合 {1,2,3} 的元素个数",
            PhotoSolveProtocol.parseResult(json).question)
    }

    @Test
    fun truncated_insideStringBraceIsTrue() {
        // 截断发生在字符串值内的花括号处：左 2 右 0，判截断；parseResult 走原文兜底
        val text = """{"question":"集合 {1,2"""
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertNull(PhotoSolveProtocol.extractJsonObject(text))
        assertEquals(listOf(text), PhotoSolveProtocol.parseResult(text).solutionSteps)
    }

    // ---------- C. parseResult 类型宽容 ----------

    @Test
    fun parse_scorePointsAsPlainStringBecomesSinglePoint() {
        // score_points 是单个字符串而非数组：宽容分支收为一个得分点（与 v9.18
        // solution_steps 字符串单值相对照：同一兜底分支覆盖两个字段）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":"得分点1：对","pitfalls":["易错点1：错"]}"""
        )
        assertEquals(listOf("得分点1：对"), r.scorePoints)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_pitfallsNumericArrayFilteredToEmpty() {
        // pitfalls 是全数字数组：非字符串元素全部滤掉，得易错点为空，缺失清单只剩"易错点"
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":[1,2,3]}"""
        )
        assertEquals(emptyList<String>(), r.pitfalls)
        assertFalse(r.isComplete())
        assertEquals(listOf("易错点"), r.missingSegments())
    }

    @Test
    fun parse_allEmptyStringFieldsIsEmptyResult() {
        // 全部字符串字段为空串、两段数组为空：判空结果（isEmpty 为真），与 "{}" 等价
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"","subject":"","analysis":"","solution_steps":[],"conclusion":"","score_points":[],"pitfalls":[]}"""
        )
        assertTrue(r.isEmpty())
        assertFalse(r.isComplete())
        assertEquals(7, r.missingSegments().size)
    }

    @Test
    fun parse_whitespaceOnlyStepsFiltered() {
        // 步骤数组含纯空白与空串元素：只保留非空步骤（与 v9.17 数字/布尔混杂相对照：
        // 空白串走同一 isNotBlank 过滤）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":[" ","第1步：算。",""],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(listOf("第1步：算。"), r.solutionSteps)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_unknownFieldsIgnored() {
        // 未知字段（字符串与数字各一）：lenientJson 忽略未知键，七段完整不受影响
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"],"difficulty":5,"extra_key":"附加信息"}"""
        )
        assertTrue(r.isComplete())
        assertEquals("题干", r.question)
        assertEquals("答。", r.conclusion)
    }

    @Test
    fun parse_questionAsNestedObjectFallsBackEmpty() {
        // question 是嵌套对象而非字符串：str() 取不到字符串，按空值处理
        val r = PhotoSolveProtocol.parseResult(
            """{"question":{"text":"题干"},"subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("识别题干"), r.missingSegments())
    }

    @Test
    fun parse_stepsArrayOfArraysFilteredToEmpty() {
        // 步骤数组元素全是数组：非字符串元素全部滤掉，步骤为空，缺失清单只剩"完整解答"
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":[["第1步"],["第2步"]],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(emptyList<String>(), r.solutionSteps)
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答"), r.missingSegments())
    }

    // ---------- D. mapHttpError 默认分支异常 body 与 HTTP 错误组合 ----------

    @Test
    fun default_500BooleanMessageKeepsLiteral() {
        // error.message 是布尔值：与 v9.15 数字型 123 同一代码路径，透传字面量 "true"，
        // 状态码不丢（服务端 message 按规范应为字符串，畸形体透传可接受）
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":true}}""", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertTrue("布尔型 message 应透传字面量，实际=$msg", msg.contains("true"))
    }

    @Test
    fun default_500ArrayMessageFallsBackToStatusOnly() {
        // error.message 是数组：jsonPrimitive 取值抛异常被捕获，回落为只剩状态码，
        // 不得透传数组内容、不得出现冒号后缀
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":["a","b"]}}""", "豆包").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse(msg.contains("HTTP 500："))
        assertFalse(msg.contains("a"))
    }

    @Test
    fun combo_200WithEmptyChoicesThrowsBadResponse() {
        // 200 但 choices 为空数组：extractModelContent 取不到内容，走"返回内容为空或格式异常"
        val msg = expectErrorMessage {
            simulateServiceResponse("DeepSeek", 200, """{"choices":[]}""")
        }
        assertTrue(msg.contains("返回内容为空或格式异常"))
    }

    @Test
    fun combo_401Then200Success() {
        // 401（Key 无效）→ 200 成功：第一次文案定性为 Key 问题，第二次完整解析
        val errors = mutableListOf<String>()
        var result: PhotoSolveResult? = null
        val attempts = listOf(
            401 to """{"error":{"message":"Incorrect API key"}}""",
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
        assertEquals(1, errors.size)
        assertTrue(errors[0].contains("401"))
        assertTrue(errors[0].contains("Key"))
        assertNotNull(result)
        assertTrue(result!!.isComplete())
    }

    @Test
    fun combo_402Then200Success() {
        // 402（余额不足）→ 200 成功：第一次文案定性为余额问题，与 401 文案互不相同
        val errors = mutableListOf<String>()
        var result: PhotoSolveResult? = null
        val attempts = listOf(
            402 to """{"error":{"message":"insufficient balance"}}""",
            200 to envelopeWith(PhotoSolveProtocol.mockResponseJson())
        )
        for ((status, body) in attempts) {
            try {
                result = simulateServiceResponse("豆包", status, body)
                break
            } catch (e: PhotoSolveException) {
                errors.add(e.message ?: "")
            }
        }
        assertEquals(1, errors.size)
        assertTrue(errors[0].contains("402"))
        assertTrue(errors[0].contains("余额不足"))
        assertFalse(errors[0].contains("401"))
        assertNotNull(result)
        assertTrue(result!!.isComplete())
    }

    @Test
    fun combo_doubao404ThenDeepSeek200Success() {
        // 豆包 404（ep- 提示）→ 切 DeepSeek 200 成功：404 文案含 ep-，成功结果完整
        val errors = mutableListOf<String>()
        var result: PhotoSolveResult? = null
        val attempts = listOf(
            Triple("豆包", 404, """{"error":{"message":"endpoint not found"}}"""),
            Triple("DeepSeek", 200, envelopeWith(PhotoSolveProtocol.mockResponseJson()))
        )
        for ((provider, status, body) in attempts) {
            try {
                result = simulateServiceResponse(provider, status, body)
                break
            } catch (e: PhotoSolveException) {
                errors.add(e.message ?: "")
            }
        }
        assertEquals(1, errors.size)
        assertTrue(errors[0].contains("404"))
        assertTrue(errors[0].contains("ep-"))
        assertNotNull(result)
        assertTrue(result!!.isComplete())
    }

    @Test
    fun combo_429TwiceThen200Success() {
        // 429 限流两次 → 200 成功：两次文案相同（同一定性），第三次完整解析
        val errors = mutableListOf<String>()
        var result: PhotoSolveResult? = null
        val attempts = listOf(
            429 to """{"error":{"message":"rate limit exceeded"}}""",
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
        assertEquals(errors[0], errors[1])
        assertTrue(errors[0].contains("限流"))
        assertNotNull(result)
        assertTrue(result!!.isComplete())
    }

    // ---------- E. classifyIOException 边界 ----------

    @Test
    fun classify_timeoutUppercaseTIMEOUTIsTimeout() {
        // 大写 "TIMEOUT"：contains 忽略大小写，仍判超时
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("Connection TIMEOUT")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_timedOutUppercaseIsTimeout() {
        // 大写 "TIMED OUT"：contains 忽略大小写，仍判超时
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("READ TIMED OUT")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_timeoutsPluralContainsTimeoutKeyword() {
        // "timeouts" 复数：contains 是子串匹配，仍含 "timeout"，判超时
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("multiple timeouts occurred")).message!!
        assertTrue(msg.contains("超时"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_interruptedIOExceptionEmptyMessageIsTimeout() {
        // InterruptedIOException 即使 message 为空：类型分支先于 message 判超时，
        // 不走"未知网络错误"分支
        val msg = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException("")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_ioExceptionEmptyMessageIsUnknownNetworkError() {
        // 普通 IOException 且 message 为空：按网络错误处理，detail 回落为"未知网络错误"
        val msg = PhotoSolveProtocol.classifyIOException(IOException("")).message!!
        assertTrue(msg.contains("网络"))
        assertFalse(msg.contains("超时"))
        assertTrue(msg.contains("未知网络错误"))
    }

    @Test
    fun classify_socketTimeoutExceptionIsTimeout() {
        // SocketTimeoutException 是 InterruptedIOException 的子类：类型分支判超时
        val msg = PhotoSolveProtocol.classifyIOException(
            SocketTimeoutException("Read timed out")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    // ---------- F. 手动开始守卫顺序 ----------

    @Test
    fun guard_keyWithSpacesAroundMockSentinelIsMock() {
        // Key 前后带空格：" TEST-MOCK " 经 trim 后等于哨兵，直通 mock
        assertEquals("mock", simulateSolveGuards(" TEST-MOCK ", "", "DeepSeek"))
        assertEquals("mock", simulateSolveGuards(" TEST-MOCK ", "", "豆包"))
    }

    @Test
    fun guard_mockSentinelIsCaseSensitive() {
        // 哨兵大小写敏感：小写 "test-mock" 不是哨兵，OCR 非空时正常放行（非 mock）
        assertEquals("proceed",
            simulateSolveGuards("test-mock", "已知函数 f(x)", "DeepSeek"))
        assertEquals("proceed",
            simulateSolveGuards("Test-Mock", "已知函数 f(x)", "DeepSeek"))
    }

    @Test
    fun guard_mockKeyBeatsDeepSeekOcrGate() {
        // 哨兵检查先于 OCR 门：哨兵 + DeepSeek + 空 OCR 仍直通 mock，不报 OCR 错
        // （与 v9.18 英文 provider 版相对照：本用例锁定 DeepSeek 路的同一顺序）
        assertEquals("mock", simulateSolveGuards(PhotoSolveProtocol.MOCK_SENTINEL_KEY, "", "DeepSeek"))
    }

    @Test
    fun guard_whitespaceOnlyOcrTriggersOcrGate() {
        // OCR 只有空白：isBlank 为真，DeepSeek 路触发 OCR 门（与空串同一分支）
        val msg = expectErrorMessage { simulateSolveGuards("sk-mock-key", "   ", "DeepSeek") }
        assertTrue(msg.contains("重拍"))
        assertFalse(msg.contains("尚未配置"))
    }

    @Test
    fun guard_emptyProviderIsOcrGated() {
        // provider 为空串：不等于"豆包"，OCR 门照常生效
        val msg = expectErrorMessage { simulateSolveGuards("sk-mock-key", "", "") }
        assertTrue(msg.contains("重拍"))
    }

    // ---------- G. 立体几何七段结构（结论精确字符串：二面角钝角、正切 −√6/3） ----------

    @Test
    fun dihedral_missingOnlyPitfalls() {
        // 只缺易错点：缺失清单恰好是 ["易错点"]，结论仍精确为钝角 + −√6/3
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("pitfalls"))
        assertFalse(r.isComplete())
        assertEquals(listOf("易错点"), r.missingSegments())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
        assertEquals(3, r.scorePoints.size)
    }

    @Test
    fun dihedral_missingOnlySubject() {
        // 只缺学科：缺失清单恰好是 ["学科"]，题干与结论均精确
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("subject"))
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertTrue(r.question.contains("二面角 A1-BD-C1"))
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
    }

    @Test
    fun dihedral_missingQuestionAndConclusion() {
        // 题干与结论双缺：缺失清单按固定顺序为 ["识别题干", "结论"]，其余五段齐全
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("question", "conclusion"))
        assertFalse(r.isComplete())
        assertEquals(listOf("识别题干", "结论"), r.missingSegments())
        assertEquals(4, r.solutionSteps.size)
        assertEquals(3, r.scorePoints.size)
        assertEquals(2, r.pitfalls.size)
    }

    @Test
    fun dihedral_asciiHyphenConclusionIsNotExactString() {
        // ASCII 连字符 "-" 版结论与精确字符串（U+2212 减号）不等：用例必须区分两种减号，
        // 否则"−√6/3"断言会被 ASCII 版蒙混过关
        val ascii = "二面角 A1-BD-C1 为钝角，其正切值为 -√6/3。"
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithConclusion(ascii))
        assertNotEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("-√6/3"))
        assertFalse(r.conclusion.contains("−√6/3"))
        assertTrue(r.isComplete())
    }

    @Test
    fun dihedral_stepContentsCiteTheoremAndValue() {
        // 步骤内容断言：第 2 步引三垂线定理、第 3 步算出 √6/3、第 4 步钝角取负；
        // 结论精确字符串不变，七段完整
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertTrue(r.isComplete())
        assertTrue(r.solutionSteps[1].contains("三垂线定理"))
        assertTrue(r.solutionSteps[2].contains("√6/3"))
        assertTrue(r.solutionSteps[3].contains("钝角"))
        assertTrue(r.scorePoints[2].contains("取负"))
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
    }
}
