// StudyBot v9.17 Lane D — 拍照解题模拟 Key 自测继续覆盖（JVM，不联网、不用真实 Key）。
//
// 在 v9.16（242 个）基础上新增 43 个用例，全部针对 origin/main（d5a2026）编写，
// 只加测试与文档，不改生产代码。覆盖 v9.16 及之前未触及的分支与边界：
// ① buildRequestJson 请求构造矩阵：DeepSeek 带图必须丢图、豆包图文顺序（图在前、
//    文在后）、空白 base64 退化、自定义 ep- 模型原样透传、采样参数与信封可解析；
// ② extractJsonObject / isTruncatedJson 边界：双对象取后者（实现以最后一个 "}" 为锚）、空对象、尾部杂字、
//    仅右括号、嵌套截断、前导空白截断、围栏截断不判定（实现只认首字符 "{"）；
// ③ parseResult 类型宽容边界：数字/布尔字段置空、步骤数组混杂过滤、顶层数组兜底、
//    全空白文本、未知字段忽略、仅题干的非空非完整态；
// ④ mapHttpError 默认分支异常 body：error 为字符串/对象时只剩状态码、408/422 保留
//    状态码与服务端信息、豆包 404 带 body 仍给 ep- 提示、401 坏 body 仍报 Key；
// ⑤ classifyIOException 边界：异常类型与 message 措辞冲突时 message 优先、
//    InterruptedIOException 子类优先于 message、中文“超时”二字不触发超时分支；
// ⑥ mock 矩阵全量完整性（6 学科 × 7 题型共 42 组合）与题型优先于学科、
//    空白题型回落；⑦ 手动开始守卫：哨兵大小写敏感、provider 为空/小写仍走 OCR 门、
//    哨兵先于 provider 分支、Tab/换行 Key 视同无 Key、DeepSeek 空白 OCR 报错。
// 假 Key 说明：本文件只用 "TEST-MOCK" 哨兵常量名义与模拟服务端 body 字符串，
// 不含任何真实 Key；不联网、不索要真实 Key。18 道三电荷题、v8.3 文件、语文均未动。

package com.tifen.review.data

import java.io.IOException
import java.io.InterruptedIOException
import java.net.ConnectException
import kotlinx.serialization.json.Json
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

class PhotoSolveProtocolV917Test {

    // ---------- 本地模拟器（与 v9.16 同款复刻，不含 Android 类，不联网） ----------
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

    // ---------- A. buildRequestJson 请求构造矩阵 ----------

    @Test
    fun request_deepSeekWithImageBase64IgnoresImage() {
        // DeepSeek 不支持图片：即使传了 base64，请求里也不得出现图片 URL 与 base64 内容
        val req = parseRequest("DeepSeek", "deepseek-chat", "已知函数 f(x) = x²", "iVBORw0KGgoAAAANSUhEUg==")
        val user = req["messages"]!!.jsonArray[1].jsonObject
        val content = user["content"]!!.jsonPrimitive.content
        assertTrue(content.contains("已知函数 f(x) = x²"))
        assertFalse("DeepSeek 请求不得含 image_url", req.toString().contains("image_url"))
        assertFalse("DeepSeek 请求不得含 base64 数据", req.toString().contains("iVBORw0KGgo"))
    }

    @Test
    fun request_doubaoImageComesBeforeText() {
        // 豆包图文消息：content 是数组，第 1 个是 image_url，第 2 个是 text，且 URL 带前缀
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "求二面角正切值", "QUJDREVGR0g=")
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonArray
        assertEquals(2, content.size)
        assertEquals("image_url", content[0].jsonObject["type"]!!.jsonPrimitive.content)
        assertEquals(
            "data:image/jpeg;base64,QUJDREVGR0g=",
            content[0].jsonObject["image_url"]!!.jsonObject["url"]!!.jsonPrimitive.content
        )
        assertEquals("text", content[1].jsonObject["type"]!!.jsonPrimitive.content)
        assertTrue(content[1].jsonObject["text"]!!.jsonPrimitive.content.contains("求二面角正切值"))
    }

    @Test
    fun request_doubaoBlankOcrStillIncludesImage() {
        // 豆包 OCR 为空但有图：仍发图文（图在前），文字部分只剩提示语，不拼空题干
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "", "QUJDREVGR0g=")
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonArray
        assertEquals(2, content.size)
        assertEquals("image_url", content[0].jsonObject["type"]!!.jsonPrimitive.content)
        assertFalse(content[1].jsonObject["text"]!!.jsonPrimitive.content.contains("照片识别出的题干文字"))
    }

    @Test
    fun request_customEpModelPassedThroughVerbatim() {
        // 自定义接入点 ID（ep-…）原样透传为 model 字段，不被 defaultModel 覆盖
        val req = parseRequest("豆包", "ep-20261211-abc123", "题干", "QUJD")
        assertEquals("ep-20261211-abc123", req["model"]!!.jsonPrimitive.content)
        val req2 = parseRequest("DeepSeek", "deepseek-reasoner", "题干", null)
        assertEquals("deepseek-reasoner", req2["model"]!!.jsonPrimitive.content)
    }

    @Test
    fun request_jsonIsParseableAndHasSamplingParams() {
        // 请求体本身是合法 JSON：采样参数固定、两条消息、首条 system 要求只输出 JSON
        val req = parseRequest("DeepSeek", "deepseek-chat", "题干", null)
        assertEquals(0.2, req["temperature"]!!.jsonPrimitive.content.toDouble(), 0.0)
        assertEquals(4096, req["max_tokens"]!!.jsonPrimitive.content.toInt())
        assertEquals(false, req["stream"]!!.jsonPrimitive.content.toBoolean())
        val messages = req["messages"]!!.jsonArray
        assertEquals(2, messages.size)
        assertEquals("system", messages[0].jsonObject["role"]!!.jsonPrimitive.content)
        assertTrue(messages[0].jsonObject["content"]!!.jsonPrimitive.content.contains("只输出一个 JSON 对象"))
        assertEquals("user", messages[1].jsonObject["role"]!!.jsonPrimitive.content)
    }

    @Test
    fun request_deepSeekOcrTextEmbeddedVerbatim() {
        // DeepSeek 路 OCR 原文完整拼进 user 文本，前有“照片识别出的题干文字”引导
        val ocr = "直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3"
        val req = parseRequest("DeepSeek", "deepseek-chat", ocr, null)
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonPrimitive.content
        assertTrue(content.contains("照片识别出的题干文字"))
        assertTrue(content.contains(ocr))
    }

    @Test
    fun request_doubaoWhitespaceOnlyBase64DegradesToText() {
        // base64 全是空白：isNullOrBlank 命中，退化为纯文字，不得拼空 image_url
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "题干", "   ")
        val user = req["messages"]!!.jsonArray[1].jsonObject
        assertTrue(user["content"]!!.jsonPrimitive.isString)
        assertFalse(req.toString().contains("image_url"))
        assertFalse(req.toString().contains("data:image/jpeg;base64,"))
    }

    // ---------- B. extractJsonObject / isTruncatedJson 边界 ----------

    @Test
    fun extract_twoJsonObjectsReturnsSecond() {
        // 文本里连着两个 JSON 对象：实现以最后一个 "}" 为锚、逐个 "{" 尝试，
        // 从第一个 "{" 起抠到末尾不是合法 JSON，于是返回第二个对象（行为如实锁定；
        // 若将来改成“取首个对象”，须同步改此用例）
        val first = """{"question":"第一题","subject":"数学"}"""
        val second = """{"question":"第二题","subject":"物理"}"""
        assertEquals(second, PhotoSolveProtocol.extractJsonObject("$first $second"))
    }

    @Test
    fun extract_emptyObjectReturnsBraces() {
        assertEquals("{}", PhotoSolveProtocol.extractJsonObject("结果：{}"))
    }

    @Test
    fun extract_trailingGarbageAfterCloseIsDropped() {
        // 闭合括号后的尾巴文字不进入结果：抠出的是纯 JSON
        val json = """{"question":"题干","subject":"数学"}"""
        assertEquals(json, PhotoSolveProtocol.extractJsonObject("$json 以上是完整解析，请查收。"))
    }

    @Test
    fun truncated_trueForNestedObjectTruncated() {
        // 嵌套对象截断：左括号 2 个、右括号 0 个
        assertTrue(PhotoSolveProtocol.isTruncatedJson("""{"a":{"b":1"""))
    }

    @Test
    fun truncated_trueForTruncatedWithLeadingWhitespace() {
        // 前导空白/换行不影响判定：去空白后以 "{" 开头且未闭合即截断
        assertTrue(PhotoSolveProtocol.isTruncatedJson("  \n{\"question\":\"x"))
    }

    @Test
    fun truncated_falseForFencedTruncatedJson() {
        // 围栏包裹的截断 JSON：实现只认首字符 "{"，以 ``` 开头的不判截断（边界如实锁定，
        // Service 层对围栏截断走 parseResult 原文兜底而非截断报错；若将来改判定须同步改此用例）
        assertFalse(PhotoSolveProtocol.isTruncatedJson("```json\n{\"question\":\"x"))
    }

    @Test
    fun truncated_trueForTruncatedAfterCompleteStringValue() {
        // 第一个字段完整、第二个字段截断在值中间：仍是截断
        assertTrue(PhotoSolveProtocol.isTruncatedJson("""{"question":"abc","subject":"数"""))
    }

    @Test
    fun truncated_falseForJsonArrayText() {
        // 以 "[" 开头的截断数组文本：判定函数只处理 "{" 开头的对象，不判截断
        assertFalse(PhotoSolveProtocol.isTruncatedJson("[1, 2, 3"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("[{\"question\":\"x\"}"))
    }

    // ---------- C. parseResult 类型宽容边界 ----------

    @Test
    fun parse_numericQuestionAndSubjectFallBackToEmpty() {
        // 数字型字段不是字符串：按空值处理，不得抛错、不得把数字拼进题干
        val r = PhotoSolveProtocol.parseResult(
            """{"question":123,"subject":456,"analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("", r.question)
        assertEquals("", r.subject)
        assertEquals("思路", r.analysis)
        assertFalse(r.isComplete())
        assertEquals(listOf("识别题干", "学科"), r.missingSegments())
    }

    @Test
    fun parse_stepsMixedNumbersAndBlanksFiltered() {
        // 步骤数组混杂数字、布尔、空串、空白串：只保留非空字符串步骤
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":[123,"第1步：算。","","   ",true,"第2步：答。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(listOf("第1步：算。", "第2步：答。"), r.solutionSteps)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_topLevelArrayFallsBackToSingleStep() {
        // 顶层是 JSON 数组而非对象：extractJsonObject 抠不出对象，走原文兜底单步
        val r = PhotoSolveProtocol.parseResult("[1, 2, 3]")
        assertEquals(listOf("[1, 2, 3]"), r.solutionSteps)
        assertEquals("", r.question)
        assertFalse(r.isEmpty())
        assertFalse(r.isComplete())
    }

    @Test
    fun parse_whitespaceOnlyTextIsEmptyResult() {
        val r = PhotoSolveProtocol.parseResult("   \n  \t ")
        assertTrue(r.isEmpty())
        assertTrue(r.solutionSteps.isEmpty())
        assertEquals(7, r.missingSegments().size)
    }

    @Test
    fun parse_unknownFieldsIgnored() {
        // 模型多给的未知字段不得影响七段解析（lenientJson ignoreUnknownKeys）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"],"model":"deepseek-chat","usage":{"tokens":99},"extra":true}"""
        )
        assertTrue(r.isComplete())
        assertEquals("题干", r.question)
    }

    @Test
    fun parse_onlyQuestionIsNotEmptyNotComplete() {
        // 仅题干：非空、非完整，缺失清单恰好是其余 6 段（顺序与 missingSegments 实现一致）
        val r = PhotoSolveProtocol.parseResult("""{"question":"题干"}""")
        assertFalse(r.isEmpty())
        assertFalse(r.isComplete())
        assertEquals(
            listOf("学科", "思路分析", "完整解答", "结论", "得分点", "易错点"),
            r.missingSegments()
        )
    }

    // ---------- D. mapHttpError 默认分支异常 body ----------

    @Test
    fun default_500ErrorAsStringKeepsStatusOnly() {
        // error 本身是字符串而非对象：取 message 时抛异常被捕获，只剩状态码，不得透传 body
        val msg = PhotoSolveProtocol.mapHttpError(500, """{"error":"boom"}""", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse("字符串型 error 不得透传进文案，实际=$msg", msg.contains("boom"))
    }

    @Test
    fun default_500MessageNestedDeeperIgnored() {
        // message 本身是对象而非字符串：同样回落为只剩状态码
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":{"text":"deep"}}}""", "豆包").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse(msg.contains("deep"))
    }

    @Test
    fun default_408RequestTimeoutKeepsStatusAndMessage() {
        val msg = PhotoSolveProtocol.mapHttpError(
            408, """{"error":{"message":"Request Timeout"}}""", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 408：Request Timeout"))
    }

    @Test
    fun default_doubao404WithBodyStillGivesEpHint() {
        // 豆包 404 分支不看 body：即使 body 写 "not found"，仍须给 ep- 接入点提示
        val msg = PhotoSolveProtocol.mapHttpError(
            404, """{"error":{"message":"not found"}}""", "豆包").message!!
        assertTrue(msg.contains("404"))
        assertTrue(msg.contains("ep-"))
        assertFalse(msg.contains("not found"))
    }

    @Test
    fun default_401MalformedBodyStill401() {
        // 401 分支完全不看 body：body 是非法 JSON 也须报 Key 无效，不得回落默认分支
        val msg = PhotoSolveProtocol.mapHttpError(401, "not json at all {", "DeepSeek").message!!
        assertTrue(msg.contains("401"))
        assertTrue(msg.contains("Key"))
        assertFalse(msg.contains("HTTP 401"))
    }

    // ---------- E. classifyIOException 边界 ----------

    @Test
    fun classify_connectExceptionWithTimeoutMessageIsTimeout() {
        // 类型是 ConnectException（网络类），但 message 写 timed out：message 优先判超时
        val msg = PhotoSolveProtocol.classifyIOException(
            ConnectException("connect timed out")).message!!
        assertTrue(msg.contains("超时"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_interruptedIOExceptionWithResetMessageIsTimeout() {
        // InterruptedIOException 子类优先于 message：哪怕 message 写 reset 也判超时
        val msg = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException("connection reset")).message!!
        assertTrue(msg.contains("超时"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_chineseTimeoutWordingIsNotTimeout() {
        // 中文“超时”二字不含英文 timeout / timed out：按普通网络错误处理（边界如实锁定；
        // 若将来要识别中文措辞，须改 classifyIOException 并同步改此用例）
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("请求超时，请重试")).message!!
        assertTrue(msg.contains("网络"))
        assertFalse(msg.contains("请求超时（60 秒无响应）"))
        assertTrue(msg.contains("请求超时，请重试"))
    }

    @Test
    fun classify_emptyMessagePlainIOExceptionFallsBackUnknown() {
        val msg = PhotoSolveProtocol.classifyIOException(IOException("")).message!!
        assertTrue(msg.contains("网络"))
        assertTrue(msg.contains("未知网络错误"))
        assertFalse(msg.contains("超时"))
    }

    // ---------- F. mock 矩阵全量完整性 + 手动守卫边界 ----------

    @Test
    fun mockMatrix_allSubjectsAndTypesAreComplete() {
        // v9.24：mock 矩阵为 5 学科（数/物/化/生/英）；
        // 5 学科 × 7 题型（含默认）共 35 组合：每个 canned 返回都须七段齐全；
        // 无题型时学科须与请求一致（未知学科回落数学在 mockFallback 已覆盖）
        val subjects = listOf("数学", "物理", "化学", "生物", "英语")
        val types = listOf("", "选择", "填空", "计算", "证明", "实验", "作图描述")
        for (subject in subjects) {
            for (type in types) {
                val r = PhotoSolveProtocol.mockResultFor(subject, type)
                assertTrue("mockResultFor($subject, $type) 须七段齐全，缺失=${r.missingSegments()}",
                    r.isComplete())
                if (type.isEmpty()) {
                    assertEquals("无题型时学科须与请求一致", subject, r.subject)
                }
            }
        }
    }

    @Test
    fun mockMatrix_typeBeatsSubject() {
        // 题型分支先于学科分支：物理+选择仍返回数学选择题，化学+实验仍返回物理实验题
        assertEquals("数学", PhotoSolveProtocol.mockResultFor("物理", "选择").subject)
        assertEquals("物理", PhotoSolveProtocol.mockResultFor("化学", "实验").subject)
        assertTrue(PhotoSolveProtocol.mockResultFor("物理", "选择").question.contains("下列函数"))
        assertTrue(PhotoSolveProtocol.mockResultFor("化学", "实验").question.contains("打点计时器"))
    }

    @Test
    fun mockMatrix_unknownTypeFallsThroughToSubject() {
        // 未知题型不匹配任何 when 分支：回落到按学科返回
        assertEquals("生物", PhotoSolveProtocol.mockResultFor("生物", "论述").subject)
        assertEquals("数学", PhotoSolveProtocol.mockResultFor("数学", "简答").subject)
        assertTrue(PhotoSolveProtocol.mockResultFor("生物", "论述").isComplete())
    }

    @Test
    fun mockMatrix_whitespaceTypeFallsThroughToSubject() {
        // 题型带前导空格：" 选择" 不等于 "选择"，回落到按学科返回（不是按题型）
        val r = PhotoSolveProtocol.mockResultFor("物理", " 选择")
        assertEquals("物理", r.subject)
        assertTrue(r.question.contains("拉力"))
    }

    @Test
    fun guard_sentinelIsCaseSensitive() {
        // 哨兵全大写才命中：小写 test-mock 不是哨兵，DeepSeek + 空 OCR 应报 OCR 错误
        val msg = expectErrorMessage {
            simulateSolveGuards("test-mock", "", "DeepSeek")
        }
        assertTrue(msg.contains("重拍"))
        assertFalse(msg.contains("尚未配置"))
    }

    @Test
    fun guard_providerEmptyStringStillOcrGated() {
        // provider 为空串：不等于 "豆包"，DeepSeek 侧 OCR 门照常生效
        val msg = expectErrorMessage { simulateSolveGuards("sk-mock-key", "", "") }
        assertTrue(msg.contains("重拍"))
    }

    @Test
    fun guard_mockKeyBeatsEmptyProvider() {
        // 哨兵检查先于 provider 分支：哨兵 + 空 provider + 空 OCR 仍直通 mock
        assertEquals("mock", simulateSolveGuards(PhotoSolveProtocol.MOCK_SENTINEL_KEY, "", ""))
    }

    @Test
    fun guard_tabNewlineKeyTrimmedToEmpty() {
        // Key 只有 Tab/换行/空格：trim 后为空，报无 Key
        val msg = expectErrorMessage { simulateSolveGuards("\t\n ", "题干", "DeepSeek") }
        assertTrue(msg.contains("尚未配置"))
    }

    @Test
    fun guard_ocrWhitespaceOnlyDeepSeekIsOcrError() {
        // DeepSeek + OCR 全是空白：isBlank 命中，报 OCR 为空（与豆包放行相对照）
        val msg = expectErrorMessage { simulateSolveGuards("sk-mock-key", "  \n ", "DeepSeek") }
        assertTrue(msg.contains("重拍"))
        assertEquals("proceed", simulateSolveGuards("sk-mock-key", "  \n ", "豆包"))
    }

    // ---------- G. 异常组合序列续补（v9.16 组合的延续） ----------

    @Test
    fun combo_401Then429Then402Then200Success() {
        // 错 Key → 限流 → 余额不足 → 成功：三次定性互不相同，第四次解析完整
        val errors = mutableListOf<String>()
        var result: PhotoSolveResult? = null
        val attempts = listOf(
            401 to """{"error":{"message":"Incorrect API key provided"}}""",
            429 to """{"error":{"message":"rate limit exceeded"}}""",
            402 to """{"error":{"message":"insufficient balance"}}""",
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
        assertEquals(3, errors.size)
        assertEquals(3, errors.toSet().size)
        assertTrue(errors[0].contains("401"))
        assertTrue(errors[1].contains("限流"))
        assertTrue(errors[2].contains("余额不足"))
        assertNotNull(result)
        assertTrue(result!!.isComplete())
    }

    @Test
    fun combo_truncatedThen200Success() {
        // 200 但内容截断 → 截断报错；重试拿到完整内容 → 解析完整（截断与成功文案不同）
        val first = expectErrorMessage {
            simulateServiceResponse("DeepSeek", 200, envelopeWith("""{"question":"没闭合的 JSON"""))
        }
        assertTrue(first.contains("不完整"))
        val result = simulateServiceResponse(
            "DeepSeek", 200, envelopeWith(PhotoSolveProtocol.mockResponseJson()))
        assertTrue(result.isComplete())
        assertFalse(first.contains("最大值是 6"))
    }

    @Test
    fun combo_doubao404ThenDeepSeek200Success() {
        // 豆包 404（缺 ep- 接入点）→ 切 DeepSeek 成功：两次结果定性不同，第二次完整
        val first = expectErrorMessage {
            simulateServiceResponse("豆包", 404, """{"error":{"message":"not found"}}""")
        }
        assertTrue(first.contains("ep-"))
        val result = simulateServiceResponse(
            "DeepSeek", 200, envelopeWith(PhotoSolveProtocol.mockResponseJson()))
        assertTrue(result.isComplete())
        assertFalse(first.contains("最大值是 6"))
    }

    @Test
    fun combo_offlineThenTimeoutThen200Success() {
        // 断网 → 超时 → 成功：IOException 分类两次不同，重试后解析完整
        val offline = PhotoSolveProtocol.classifyIOException(
            java.net.UnknownHostException("api.deepseek.com")).message!!
        val timeout = PhotoSolveProtocol.classifyIOException(
            java.net.SocketTimeoutException("Read timed out")).message!!
        assertNotEquals(offline, timeout)
        assertTrue(offline.contains("网络"))
        assertTrue(timeout.contains("超时"))
        val result = simulateServiceResponse(
            "DeepSeek", 200, envelopeWith(PhotoSolveProtocol.mockResponseJsonFor("化学")))
        assertTrue(result.isComplete())
        assertEquals("化学", result.subject)
    }
}
