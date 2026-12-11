// StudyBot v9.22 Lane D — 拍照解题模拟 Key 自测继续覆盖（JVM，不联网、不用真实 Key）。
//
// 在 v9.21（467 个）基础上新增 44 个用例，全部针对 origin/main（3b30116）编写，
// 只加测试与文档，不改生产代码。覆盖 v9.21 及之前未触及的组合与边界：
// ① 双 Key 请求构造与异常路径：DeepSeek 有图仍只发纯文字、豆包 null 图退化纯文字、
//    模型名空串原样透传、未知 provider 回落 DeepSeek 端点与模型、豆包空串 OCR + 图时
//    text 恰好等于固定提示句、DeepSeek 纯空白 OCR 不拼 OCR 段、请求信封常量
//    （temperature 0.2 / max_tokens 4096 / stream false / system 在前 user 在后）；
// ② 截断/围栏边界：空串不判截断、纯文本含花括号不判截断且走原文兜底、
//    仅 "{" 判截断、两层全未闭合判截断、内层完整对象可抠出不判截断、
//    字符串值内花括号不影响完整 JSON 判定；
// ③ parseResult 类型宽容（与 v9.21 Lane A 的 iOS 对齐修复一致：纯空白元素滤除、
//    布尔/数字 error.message 透传字面量）：500 + 浮点 1.5 / 负零 -0 / 大整数全串锁定、
//    得分点数组含 null 元素滤除、步骤混杂数字布尔只留字符串、question 数字型置空、
//    analysis null 置空、空对象 {} 七段全缺失固定顺序、纯文本走单步兜底、
//    solution_steps 为对象时滤空；
// ④ HTTP 错误组合：401 → 200 成功、429 → 402 → 200 成功、
//    500 字符串 message → 200 成功、503 空 body 只剩状态码、500 null body 只剩状态码、
//    200 截断 → 200 成功；
// ⑤ classifyIOException 边界：SocketTimeoutException 走类型分支判超时、
//    "timeout occurred" 句首命中、"READ TIMED OUT" 全大写命中、
//    "connection_timeout" 含连续 timeout 判超时、空串 message 回落未知网络错误、
//    "Connection refused" 按网络错误且原样保留 detail；
// ⑥ 手动开始守卫顺序：哨兵前后空格加制表符被 trim、空 Key 先于豆包 OCR 门、
//    非哨兵 Key + DeepSeek + 空 OCR 报 OCR 空、非哨兵 Key + 豆包 + 空 OCR 正常放行、
//    小写 test-mock 不是哨兵；
// ⑦ 立体几何七段结构（结论精确字符串：二面角钝角、正切 −√6/3，U+2212）：
//    只缺识别题干、只缺完整解答、只缺易错点、第 3 步精确字符串、
//    得分点 3 精确字符串、结论全串精确且减号为 U+2212（非 ASCII 连字符）。
// 假 Key 说明：本文件只用 "TEST-MOCK" 哨兵常量名义与 "sk-mock-key" 虚构占位
// 字符串（带 mock 标记）及模拟服务端 body 字符串，不含任何真实 Key；
// 不联网、不索要真实 Key。18 道三电荷题、v8.3 文件、语文均未动。

package com.tifen.review.data

import java.io.IOException
import java.io.InterruptedIOException
import java.net.SocketTimeoutException
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.boolean
import kotlinx.serialization.json.double
import kotlinx.serialization.json.int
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

class PhotoSolveProtocolV922Test {

    // ---------- 本地模拟器（与 v9.20/v9.21 同款复刻，不含 Android 类，不联网） ----------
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

    // ---------- A. 双 Key 请求构造与异常路径 ----------

    @Test
    fun request_deepSeekWithImageIgnoresImage() {
        // DeepSeek 即使传了图片 base64 也只发纯文字：content 是字符串而非数组，
        // 不得出现 image_url / data:image（协议层按 provider 分支，与 OCR 内容无关）
        // （与 v9.21 豆包空串图退化相对照：本用例锁定 DeepSeek 路"有图也忽略"）
        val req = parseRequest("DeepSeek", "deepseek-chat", "题干", "QUJD")
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonPrimitive.content
        assertTrue(content.contains("题干"))
        assertFalse(content.contains("data:image"))
        assertFalse(content.contains("image_url"))
    }

    @Test
    fun request_doubaoNullImageDegradesToText() {
        // 豆包图片 base64 为 null：isNullOrBlank 为真，退化为纯文字消息，
        // content 是字符串而非数组（与 v9.21 空串图同一分支的另一形态）
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "题干", null)
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonPrimitive.content
        assertTrue(content.contains("题干"))
        assertFalse(content.contains("data:image"))
    }

    @Test
    fun request_modelEmptyStringPreservedVerbatim() {
        // 模型名为空串：buildRequestJson 不做兜底，原样透传 ""（默认值填充是
        // Service 层调用前的职责，协议层不得擅自改模型名）
        // （与 v9.21 模型名两端空格原样透传相对照：本用例锁定空串同一规则）
        val req = parseRequest("DeepSeek", "", "题干", null)
        assertEquals("", req["model"]!!.jsonPrimitive.content)
    }

    @Test
    fun request_unknownProviderFallsBackDeepSeekEndpointAndModel() {
        // 未知 provider（如 "豆包x" / 空串）：endpointUrl 与 defaultModel 均按
        // 非豆包处理，回落 DeepSeek 端点与 deepseek-chat（不是抛错、不是豆包端点）
        assertEquals(
            "https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包x")
        )
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("豆包x"))
        assertEquals(
            "https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl("")
        )
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(""))
    }

    @Test
    fun request_doubaoEmptyOcrWithImageTextIsFixedPromptOnly() {
        // 豆包 OCR 为空串 "" + 有图：isNotBlank 为假，不拼 OCR 段，
        // text 恰好等于固定提示句（与 v9.21 纯空白 OCR 同一分支的另一形态）
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "", "QUJD")
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonArray
        val text = content[1].jsonObject["text"]!!.jsonPrimitive.content
        assertEquals("请解答下面这道题，按要求只输出 JSON。", text)
        assertFalse(text.contains("照片识别出"))
    }

    @Test
    fun request_deepSeekBlankOcrTextIsFixedPromptOnly() {
        // DeepSeek OCR 纯空白：isNotBlank 为假，不拼 OCR 段，text 恰好等于固定提示句
        // （与 v9.21 豆包纯空白 OCR 相对照：本用例锁定 DeepSeek 纯文字路的同一分支）
        val req = parseRequest("DeepSeek", "deepseek-chat", "  \t\n ", null)
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonPrimitive.content
        assertEquals("请解答下面这道题，按要求只输出 JSON。", content)
        assertFalse(content.contains("照片识别出"))
    }

    @Test
    fun request_envelopeConstantsExact() {
        // 请求信封常量全串锁定：temperature 0.2、max_tokens 4096、stream false、
        // messages[0] 为 system 且含"只输出一个 JSON 对象"、messages[1] 为 user
        val req = parseRequest("DeepSeek", "deepseek-chat", "题干", null)
        assertEquals(0.2, req["temperature"]!!.jsonPrimitive.double, 0.0)
        assertEquals(4096, req["max_tokens"]!!.jsonPrimitive.int)
        assertEquals(false, req["stream"]!!.jsonPrimitive.boolean)
        val messages = req["messages"]!!.jsonArray
        assertEquals(2, messages.size)
        assertEquals("system", messages[0].jsonObject["role"]!!.jsonPrimitive.content)
        assertTrue(messages[0].jsonObject["content"]!!.jsonPrimitive.content.contains("只输出一个 JSON 对象"))
        assertEquals("user", messages[1].jsonObject["role"]!!.jsonPrimitive.content)
    }

    // ---------- B. 截断 / 围栏边界 ----------

    @Test
    fun truncated_emptyStringIsFalse() {
        // 空串：trim 后不以 "{" 开头，不判截断；extract 抠不出，parse 走原文兜底为空步骤
        assertFalse(PhotoSolveProtocol.isTruncatedJson(""))
        assertNull(PhotoSolveProtocol.extractJsonObject(""))
        assertEquals(emptyList<String>(), PhotoSolveProtocol.parseResult("").solutionSteps)
    }

    @Test
    fun truncated_plainTextWithBracesBalancedIsFalse() {
        // 纯文本含花括号但不以 "{" 开头：不判截断；extract 抠不出（无合法对象），
        // parseResult 把整段原文当作单步解答（v9.7 修的"前言带花括号"场景的纯文本形态）
        val text = "本题考查 {函数} 最值，请先求对称轴。"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertNull(PhotoSolveProtocol.extractJsonObject(text))
        assertEquals(listOf(text), PhotoSolveProtocol.parseResult(text).solutionSteps)
    }

    @Test
    fun truncated_onlyOpenBraceIsTrue() {
        // 仅一个 "{"：以 "{" 开头、抠不出对象、左 1 右 0，判截断
        assertTrue(PhotoSolveProtocol.isTruncatedJson("{"))
        assertNull(PhotoSolveProtocol.extractJsonObject("{"))
    }

    @Test
    fun truncated_twoLevelsUnclosedIsTrue() {
        // 两层嵌套全未闭合：左 2 右 0，extract 抠不出（无 "}"），判截断
        // （与 v9.21 三层未闭合相对照：本用例锁定两层同一规则）
        val text = """{"a":{"b":"x""""
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertNull(PhotoSolveProtocol.extractJsonObject(text))
    }

    @Test
    fun truncated_innerObjectRescuesOuterTruncationIsFalse() {
        // 外层截断、内层完整：extract 从第二个 "{" 起抠出完整内层对象，
        // 判定不截断（逐个 "{" 尝试的收益：内层结构化内容不丢）
        // （与 v9.21 首对象截断后对象完整相对照：本用例是"嵌套内层完整"形态）
        val text = """{"a":{"b":"x"}"""
        assertEquals("""{"b":"x"}""", PhotoSolveProtocol.extractJsonObject(text))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
    }

    @Test
    fun truncated_bracesInsideStringValueDoNotBreakCompleteJson() {
        // 字符串值内含花括号的完整 JSON：extract 抠出整个对象，不判截断，
        // parseResult 的 question 原样保留值内花括号
        val text = """{"question":"{函数}最值","subject":"数学"}"""
        assertEquals(text, PhotoSolveProtocol.extractJsonObject(text))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals("{函数}最值", PhotoSolveProtocol.parseResult(text).question)
    }

    // ---------- C. parseResult 类型宽容（Lane A 对齐：纯空白滤除、字面量透传） ----------

    @Test
    fun parse_http500FloatMessageExactFullString() {
        // error.message 为浮点数 1.5：全串锁定 "接口返回异常：HTTP 500：1.5。…"
        // （v9.21 只做 contains 断言；本用例锁定全串，iOS 侧 String(describing:) 同款）
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":1.5}}""", "DeepSeek").message!!
        assertEquals("接口返回异常：HTTP 500：1.5。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun parse_http500NegativeZeroKeepsLiteral() {
        // error.message 为 -0：字面量 "-0" 透传，不得按 0 处理、不得回落只剩状态码
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":-0}}""", "豆包").message!!
        assertTrue(msg.contains("HTTP 500：-0"))
    }

    @Test
    fun parse_http500LargeIntegerKeepsLiteral() {
        // error.message 为大整数 9999999999：字面量原样透传，不溢出、不转科学计数法
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":9999999999}}""", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 500：9999999999"))
    }

    @Test
    fun parse_scorePointsNullElementFiltered() {
        // 得分点数组含 null 元素：null 不是 JsonPrimitive，mapNotNull 滤除，
        // 只留两个有效得分点，顺序不变
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对",null,"得分点2：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(listOf("得分点1：对", "得分点2：对"), r.scorePoints)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_stepsMixedNumberAndBooleanFiltered() {
        // 步骤数组混杂数字与布尔：只有字符串元素被保留，数字 42 与布尔 true 滤除
        // （与 v9.21 纯空白元素滤除相对照：本用例锁定"非字符串类型"同一过滤路径）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。",42,true,"第2步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(listOf("第1步：算。", "第2步：算。"), r.solutionSteps)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_questionNumericFallsBackEmpty() {
        // question 是数字型 123：str() 只取字符串，置空，缺失只剩"识别题干"
        // （与 v9.21 subject 布尔型置空相对照：本用例锁定数字型 + 题干字段）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":123,"subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("识别题干"), r.missingSegments())
    }

    @Test
    fun parse_analysisNullFallsBackEmpty() {
        // analysis 是 null：str() 取不到字符串，置空，缺失只剩"思路分析"
        // （与数字型/布尔型置空相对照：本用例锁定 null 形态）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":null,"solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("", r.analysis)
        assertFalse(r.isComplete())
        assertEquals(listOf("思路分析"), r.missingSegments())
    }

    @Test
    fun parse_emptyObjectAllSevenMissingInFixedOrder() {
        // 空对象 {}：七段全缺失，缺失清单按 missingSegments() 固定顺序，
        // isEmpty 为真（与 v9.7 "{}" 空结果场景同一规则，本用例锁定缺失全串）
        val r = PhotoSolveProtocol.parseResult("{}")
        assertTrue(r.isEmpty())
        assertFalse(r.isComplete())
        assertEquals(
            listOf("识别题干", "学科", "思路分析", "完整解答", "结论", "得分点", "易错点"),
            r.missingSegments()
        )
    }

    @Test
    fun parse_plainTextFallbackSingleStepMissingOthers() {
        // 纯文本（非 JSON）：整段原文当作单步解答，isEmpty 为假（步骤非空），
        // 缺失清单为除"完整解答"外的六段（与 v9.21 花括号平衡非法同一兜底路径）
        val r = PhotoSolveProtocol.parseResult("这是一段文字解答")
        assertEquals(listOf("这是一段文字解答"), r.solutionSteps)
        assertFalse(r.isEmpty())
        assertEquals(
            listOf("识别题干", "学科", "思路分析", "结论", "得分点", "易错点"),
            r.missingSegments()
        )
    }

    @Test
    fun parse_stepsObjectValueFilteredToEmpty() {
        // solution_steps 是 JSON 对象而非数组/字符串：jsonArray 抛异常走 catch 分支，
        // 对象不是 JsonPrimitive，收为空列表，缺失只剩"完整解答"
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":{"a":"b"},"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(emptyList<String>(), r.solutionSteps)
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答"), r.missingSegments())
    }

    // ---------- D. HTTP 错误组合 ----------

    @Test
    fun combo_401Then200Success() {
        // 401（Key 无效）→ 200 成功：第一次报错含"401"与"API Key 无效"，
        // 第二次完整解析（与 v9.21 双 404 组合相对照：本用例锁定 401 恢复路径）
        val errors = mutableListOf<String>()
        var result: PhotoSolveResult? = null
        val attempts = listOf(
            Triple("DeepSeek", 401, """{"error":{"message":"Incorrect API key"}}"""),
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
        assertTrue(errors[0].contains("401"))
        assertTrue(errors[0].contains("API Key 无效"))
        assertNotNull(result)
        assertTrue(result!!.isComplete())
    }

    @Test
    fun combo_429Then402Then200Success() {
        // 429（限流）→ 402（余额不足）→ 200 成功：两次错误文案不同，
        // 429 含"限流"、402 含"余额不足"，第三次完整解析
        val errors = mutableListOf<String>()
        var result: PhotoSolveResult? = null
        val attempts = listOf(
            Triple("DeepSeek", 429, """{"error":{"message":"Rate limit"}}"""),
            Triple("豆包", 402, """{"error":{"message":"Insufficient balance"}}"""),
            Triple("豆包", 200, envelopeWith(PhotoSolveProtocol.mockResponseJson()))
        )
        for ((provider, status, body) in attempts) {
            try {
                result = simulateServiceResponse(provider, status, body)
                break
            } catch (e: PhotoSolveException) {
                errors.add(e.message ?: "")
            }
        }
        assertEquals(2, errors.size)
        assertTrue(errors[0].contains("限流"))
        assertTrue(errors[1].contains("余额不足"))
        assertNotEquals(errors[0], errors[1])
        assertNotNull(result)
        assertTrue(result!!.isComplete())
    }

    @Test
    fun combo_500StringMessageThen200Success() {
        // 500 + 字符串 message → 200 成功：第一次报错含 "HTTP 500：model overloaded"，
        // 第二次完整解析（与 v9.21 双 404 组合相对照：本用例锁定默认分支恢复路径）
        val errors = mutableListOf<String>()
        var result: PhotoSolveResult? = null
        val attempts = listOf(
            Triple("DeepSeek", 500, """{"error":{"message":"model overloaded"}}"""),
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
        assertTrue(errors[0].contains("HTTP 500：model overloaded"))
        assertNotNull(result)
        assertTrue(result!!.isComplete())
    }

    @Test
    fun combo_503EmptyBodyFallsBackToStatusOnly() {
        // 503 + 空 body：解析 body 失败，serverMsg 为 null，回落为只剩 "HTTP 503"，
        // 不得出现 "HTTP 503：" 后缀（与 v9.21 error 本身为字符串相对照：
        // 本用例锁定"空 body"同一回落）
        val msg = PhotoSolveProtocol.mapHttpError(503, "", "DeepSeek").message!!
        assertEquals("接口返回异常：HTTP 503。请重试；多次出现请检查 Key 与模型设置。", msg)
        assertFalse(msg.contains("HTTP 503："))
    }

    @Test
    fun combo_500NullBodyFallsBackToStatusOnly() {
        // 500 + null body：body 为 null 时 serverMsg 为 null，回落为只剩 "HTTP 500"
        val msg = PhotoSolveProtocol.mapHttpError(500, null, "豆包").message!!
        assertEquals("接口返回异常：HTTP 500。请重试；多次出现请检查 Key 与模型设置。", msg)
        assertFalse(msg.contains("HTTP 500："))
    }

    @Test
    fun combo_200TruncatedThen200Success() {
        // 200 但内容截断 → 200 成功：第一次走"返回内容不完整（JSON 被截断）"，
        // 第二次完整解析（与 v9.21 200 空 content 相对照：本用例锁定截断恢复路径）
        val errors = mutableListOf<String>()
        var result: PhotoSolveResult? = null
        val truncated = """{"question":"题干","subject":"数学","""
        val attempts = listOf(
            Triple("DeepSeek", 200, envelopeWith(truncated)),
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
        assertTrue(errors[0].contains("返回内容不完整（JSON 被截断）"))
        assertNotNull(result)
        assertTrue(result!!.isComplete())
    }

    // ---------- E. classifyIOException 边界 ----------

    @Test
    fun classify_socketTimeoutExceptionIsTimeout() {
        // SocketTimeoutException 是 InterruptedIOException 的子类：走类型分支判超时，
        // 不依赖 message 内容（与 v9.14 注释的 OkHttp 超时路径一致）
        val msg = PhotoSolveProtocol.classifyIOException(
            SocketTimeoutException("Read timed out")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_timeoutAtStartOfMessageIsTimeout() {
        // "timeout occurred"：子串 "timeout" 在句首仍命中，判超时
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("timeout occurred")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_timedOutUppercaseIsTimeout() {
        // "READ TIMED OUT" 全大写：contains 忽略大小写，仍判超时
        // （与 v9.21 大小写混合 TiMeOuT 相对照：本用例锁定全大写 "TIMED OUT"）
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("READ TIMED OUT")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_connectionTimeoutUnderscoreIsTimeout() {
        // "connection_timeout"：含连续子串 "timeout"，判超时
        // （与 v9.20 "time_out"、v9.21 "timed-out" 相对照：下划线在 timeout 之前
        // 不打断子串本身，只有插进 timeout/timed out 中间才打断）
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("connection_timeout after 30s")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_emptyStringMessageIsUnknownNetworkError() {
        // IOException 空串 message：orEmpty 得 ""，ifEmpty 回落"未知网络错误"
        // （与 v9.21 null message 相对照：本用例锁定空串 message 同一回落）
        val msg = PhotoSolveProtocol.classifyIOException(IOException("")).message!!
        assertTrue(msg.contains("网络"))
        assertTrue(msg.contains("未知网络错误"))
        assertFalse(msg.contains("超时"))
    }

    @Test
    fun classify_connectionRefusedIsNetworkErrorWithDetail() {
        // "Connection refused"：不含超时词，按网络错误处理，detail 原样保留
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("Connection refused")).message!!
        assertTrue(msg.contains("网络"))
        assertFalse(msg.contains("超时"))
        assertTrue(msg.contains("Connection refused"))
    }

    // ---------- F. 手动开始守卫顺序 ----------

    @Test
    fun guard_mockSentinelWithSpacesAndTabsIsMock() {
        // 哨兵前后空格加制表符：" \tTEST-MOCK\t " 经 trim 后等于哨兵，直通 mock
        // （与 v9.21 前导制表符相对照：本用例锁定"前后混合空白"同一 trim 规则）
        assertEquals("mock", simulateSolveGuards(" \tTEST-MOCK\t ", "题干", "DeepSeek"))
    }

    @Test
    fun guard_emptyKeyBeatsDoubaoOcrGate() {
        // 空 Key + 豆包 + 空 OCR：Key 空检查在先，报"尚未配置"
        // （与 v9.21 纯空格 Key 先于豆包 OCR 门相对照：本用例锁定空串 Key 同一顺序）
        val msg = expectErrorMessage { simulateSolveGuards("", "", "豆包") }
        assertTrue(msg.contains("尚未配置"))
    }

    @Test
    fun guard_nonMockKeyDeepSeekBlankOcrThrowsOcrEmpty() {
        // 非哨兵 Key + DeepSeek + 空 OCR：过 Key 门、过哨兵门，落在 OCR 门，
        // 报"未能从照片中识别出题目文字"（OCR 门正向触发路径）
        val msg = expectErrorMessage { simulateSolveGuards("sk-mock-key", "", "DeepSeek") }
        assertTrue(msg.contains("未能从照片中识别出题目文字"))
    }

    @Test
    fun guard_nonMockKeyDoubaoBlankOcrProceeds() {
        // 非哨兵 Key + 豆包 + 空 OCR：豆包豁免 OCR 门，正常放行
        // （与上例相对照：同一 Key 与空 OCR，只因 provider 不同而结果不同）
        assertEquals("proceed", simulateSolveGuards("sk-mock-key", "", "豆包"))
    }

    @Test
    fun guard_mockSentinelLowercaseIsNotMock() {
        // 小写 "test-mock"：哨兵判定区分大小写，不是哨兵，OCR 非空时正常放行
        // （与 v9.21 哨兵加后缀不是哨兵相对照：本用例锁定大小写敏感同一规则）
        assertEquals("proceed",
            simulateSolveGuards("test-mock", "已知函数 f(x)", "DeepSeek"))
    }

    // ---------- G. 立体几何七段结构（结论精确字符串：二面角钝角、正切 −√6/3，U+2212） ----------

    @Test
    fun dihedral_missingOnlyQuestion() {
        // 只缺识别题干：缺失清单恰好是 ["识别题干"]，结论仍精确为钝角 + −√6/3
        // （与 v9.21 只缺思路分析/得分点/结论相对照：本用例锁定题干字段）
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("question"))
        assertFalse(r.isComplete())
        assertEquals(listOf("识别题干"), r.missingSegments())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
    }

    @Test
    fun dihedral_missingOnlySolutionSteps() {
        // 只缺完整解答：缺失清单恰好是 ["完整解答"]，结论与得分点齐全
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("solution_steps"))
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答"), r.missingSegments())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
        assertEquals(3, r.scorePoints.size)
    }

    @Test
    fun dihedral_missingOnlyPitfalls() {
        // 只缺易错点：缺失清单恰好是 ["易错点"]，其余六段齐全
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("pitfalls"))
        assertFalse(r.isComplete())
        assertEquals(listOf("易错点"), r.missingSegments())
        assertEquals(4, r.solutionSteps.size)
    }

    @Test
    fun dihedral_stepThreeExactString() {
        // 第 3 步精确字符串：含 Rt△A1EA、A1A=3、AE=√6/2、tan∠A1EA=√6/3，一字不差
        // （与 v9.21 得分点 1 精确字符串相对照：本用例锁定步骤 3）
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertEquals("第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。", r.solutionSteps[2])
    }

    @Test
    fun dihedral_scorePointThreeExactString() {
        // 得分点 3 精确字符串：含"判断钝角取负"与 −√6/3（U+2212 减号），一字不差
        // （与 v9.21 得分点 1、易错点 2 相对照：本用例锁定得分点 3）
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertEquals("得分点3：判断钝角取负，得 −√6/3（2 分）", r.scorePoints[2])
        assertTrue(r.scorePoints[2].contains("−√6/3"))
        assertFalse(r.scorePoints[2].contains("-√6/3"))
    }

    @Test
    fun dihedral_conclusionMinusSignIsUnicodeMinus() {
        // 结论全串精确：减号必须是 U+2212（−），不是 ASCII 连字符（-）；
        // "A1-BD-C1" 中的连字符仍是 ASCII，断言只针对 "√6/3" 前的减号
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("−√6/3"))
        assertFalse(r.conclusion.contains("-√6/3"))
        assertTrue(r.conclusion.contains("钝角"))
        assertTrue(r.isComplete())
    }
}
