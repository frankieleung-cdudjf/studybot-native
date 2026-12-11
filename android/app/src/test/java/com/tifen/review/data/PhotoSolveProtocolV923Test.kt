// StudyBot v9.23 Lane B — 拍照解题模拟 Key 自测继续覆盖（JVM，不联网、不用真实 Key）。
//
// 在 v9.22（513 个）基础上新增 54 个用例，全部针对 origin/main（99ecf9a7）编写，
// 只加测试与文档，不改生产代码。覆盖 v9.22 及之前未触及的组合与边界：
// ① 请求构造：豆包有图+OCR 图文顺序、豆包纯空白 base64 退化纯文字（锁定安卓
//    isNullOrBlank 口径，即 iOS 分歧点 #4 的安卓侧行为）、defaultModel/endpointUrl
//    按 provider 精确值、豆包纯空白 OCR + 图时 text 恰好等于固定提示句、
//    OCR 文本拼在固定提示句之后顺序固定；
// ② extractModelContent：content 为 null/数字/纯空白、choices 空数组、
//    缺 message、非 JSON、只取 choices[0]；
// ③ extractJsonObject/isTruncatedJson：无花括号、JSON 后多余文字、
//    前言含花括号跳过取有效对象、花括号平衡的非法 JSON 不判截断、
//    前导空白仍判截断、完整嵌套 JSON 不判截断；
// ④ parseResult 类型宽容：subject 数字型、conclusion 布尔型、
//    solution_steps 单个字符串成单步、步骤纯空白元素滤除、多余字段忽略、
//    纯空白文本走空结果、前言+JSON 提取、score_points 单个字符串成单元素；
// ⑤ isEmpty/isComplete/missingSegments：mockResult 七段齐全、纯空白字段
//    不算完整（锁定安卓 isNotBlank 口径，即 iOS 分歧点 #3 的安卓侧行为）、
//    缺失清单固定顺序、只缺完整解答、只缺得分点；
// ⑥ mapHttpError：404 豆包提 ep- 接入点、404 DeepSeek 不提 ep-、
//    500 非 JSON body/无 message/纯空白 message 只剩状态码、403 默认分支带 message；
// ⑦ classifyIOException：InterruptedIOException（非 Socket）判超时、
//    message 为 null 回落未知网络错误、timeout 在句中命中、
//    "Timed Out" 混合大小写命中；
// ⑧ mockResponseJsonFor 学科×题型矩阵：物理/化学/生物/英语结论精确值、
//    未知学科回落默认数学二次函数、选择/证明/实验题型；
// ⑨ 守卫顺序：哨兵前后换行符被 trim、非哨兵 Key 去空格后放行、
//    provider 名带尾空格不算豆包（精确相等）、DeepSeek 纯空白 OCR 报 OCR 空。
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

class PhotoSolveProtocolV923Test {

    // ---------- 本地模拟器（与 v9.20/v9.21/v9.22 同款复刻，不含 Android 类，不联网） ----------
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

    private val FIXED_PROMPT = "请解答下面这道题，按要求只输出 JSON。"

    private fun userMessage(req: JsonObject) =
        req["messages"]!!.jsonArray[1].jsonObject

    // ---------- A. 请求构造 ----------

    @Test
    fun request_doubaoWithImageAndOcrBothPresent() {
        // 豆包有图 + 有 OCR：content 为数组，先 image_url 后 text，text 含 OCR 段
        val user = userMessage(parseRequest("豆包", "doubao-seed-1-6-vision-250815", "求最大值", "aGVsbG8="))
        val content = user["content"]!!.jsonArray
        assertEquals(2, content.size)
        val img = content[0].jsonObject
        assertEquals("image_url", img["type"]!!.jsonPrimitive.content)
        assertEquals("data:image/jpeg;base64,aGVsbG8=", img["image_url"]!!.jsonObject["url"]!!.jsonPrimitive.content)
        val text = content[1].jsonObject
        assertEquals("text", text["type"]!!.jsonPrimitive.content)
        assertTrue(text["text"]!!.jsonPrimitive.content.contains("求最大值"))
    }

    @Test
    fun request_doubaoImageBase64WhitespaceOnlyDegradesToText() {
        // 豆包图片 base64 为纯空白：isNullOrBlank 命中，退化纯文字，不得拼空 image_url
        // （锁定安卓侧行为；iOS 只判 !b64.isEmpty，纯空白 base64 会拼出 image_url，见分歧 #4）
        val user = userMessage(parseRequest("豆包", "doubao-seed-1-6-vision-250815", "求最大值", "   "))
        val content = user["content"]!!
        assertTrue(content is kotlinx.serialization.json.JsonPrimitive)
        assertEquals("$FIXED_PROMPT\n\n照片识别出的题干文字：\n求最大值", content.jsonPrimitive.content)
    }

    @Test
    fun request_defaultModelPerProvider() {
        assertEquals("doubao-seed-1-6-vision-250815", PhotoSolveProtocol.defaultModel("豆包"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("DeepSeek"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(""))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("豆包x"))
    }

    @Test
    fun request_endpointUrlsExact() {
        assertEquals(
            "https://ark.cn-beijing.volces.com/api/v3/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包")
        )
        assertEquals("https://api.deepseek.com/chat/completions", PhotoSolveProtocol.endpointUrl("DeepSeek"))
        assertEquals("https://api.deepseek.com/chat/completions", PhotoSolveProtocol.endpointUrl("未知"))
        assertEquals("https://api.deepseek.com/chat/completions", PhotoSolveProtocol.endpointUrl(""))
    }

    @Test
    fun request_doubaoBlankOcrWithImageTextIsFixedPromptOnly() {
        // 豆包纯空白 OCR + 图片：text 恰好等于固定提示句，不拼 OCR 段
        // （v9.22 是空串 OCR；本用例锁定纯空白 OCR 同样不拼段）
        val user = userMessage(parseRequest("豆包", "doubao-seed-1-6-vision-250815", "   ", "aGVsbG8="))
        val content = user["content"]!!.jsonArray
        val text = content[1].jsonObject["text"]!!.jsonPrimitive.content
        assertEquals(FIXED_PROMPT, text)
    }

    @Test
    fun request_userTextOcrAppendedAfterFixedPrompt() {
        // OCR 文本拼在固定提示句之后，顺序固定，全串精确
        val user = userMessage(parseRequest("DeepSeek", "deepseek-chat", "求 f(x) 的最大值", null))
        val content = user["content"]!!.jsonPrimitive.content
        assertEquals("$FIXED_PROMPT\n\n照片识别出的题干文字：\n求 f(x) 的最大值", content)
        assertTrue(content.indexOf(FIXED_PROMPT) == 0)
        assertTrue(content.indexOf("求 f(x) 的最大值") > FIXED_PROMPT.length)
    }

    // ---------- B. extractModelContent ----------

    @Test
    fun extract_contentNullReturnsNull() {
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"message":{"content":null}}]}"""))
    }

    @Test
    fun extract_contentNumericReturnsNull() {
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"message":{"content":123}}]}"""))
    }

    @Test
    fun extract_contentBlankStringReturnsNull() {
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"message":{"content":"   "}}]}"""))
    }

    @Test
    fun extract_choicesEmptyReturnsNull() {
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[]}"""))
    }

    @Test
    fun extract_missingMessageReturnsNull() {
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"index":0}]}"""))
    }

    @Test
    fun extract_invalidJsonReturnsNull() {
        assertNull(PhotoSolveProtocol.extractModelContent("not json at all"))
        assertNull(PhotoSolveProtocol.extractModelContent(""))
    }

    @Test
    fun extract_secondChoiceIgnored() {
        // 只取 choices[0]，第二个 choice 的 content 不被取用
        val body = """{"choices":[
            {"message":{"content":"FIRST"}},
            {"message":{"content":"SECOND"}}]}"""
        assertEquals("FIRST", PhotoSolveProtocol.extractModelContent(body))
    }

    // ---------- C. extractJsonObject / isTruncatedJson ----------

    @Test
    fun extract_noBracesReturnsNull() {
        assertNull(PhotoSolveProtocol.extractJsonObject("纯文本，没有任何花括号"))
    }

    @Test
    fun extract_trailingTextAfterJsonStillExtracts() {
        // JSON 之后有多余文字，仍抠出完整对象（lastIndexOf('}') 定位在 JSON 右括号）
        val text = """{"question":"Q","subject":"数学"} 结束"""
        assertEquals("""{"question":"Q","subject":"数学"}""", PhotoSolveProtocol.extractJsonObject(text))
    }

    @Test
    fun extract_preambleWithBracesSkipsToValidObject() {
        // 前言含花括号“本题考查 {函数} 最值”，逐个 "{" 尝试后抠出有效 JSON
        val text = """本题考查 {函数} 最值：{"question":"Q","subject":"数学"}"""
        assertEquals("""{"question":"Q","subject":"数学"}""", PhotoSolveProtocol.extractJsonObject(text))
    }

    @Test
    fun truncated_balancedInvalidJsonIsFalse() {
        // 花括号平衡的非法 JSON 不判截断，仍走原文兜底（协议注释明确）
        assertFalse(PhotoSolveProtocol.isTruncatedJson("{不是 JSON：}"))
    }

    @Test
    fun truncated_leadingWhitespaceStillDetected() {
        // 前导空白不影响：trim 后以 "{" 开头、未闭合即判截断
        assertTrue(PhotoSolveProtocol.isTruncatedJson("   \n{\"question\":\"Q\""))
    }

    @Test
    fun truncated_nestedCompleteObjectIsFalse() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson("""{"a":{"b":"x"}}"""))
    }

    // ---------- D. parseResult 类型宽容 ----------

    @Test
    fun parse_subjectNumericFallsBackEmpty() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"Q","subject":123,"analysis":"A","solution_steps":["S"],"conclusion":"C","score_points":["P"],"pitfalls":["E"]}"""
        )
        assertEquals("Q", r.question)
        assertEquals("", r.subject)
    }

    @Test
    fun parse_conclusionBooleanFallsBackEmpty() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"Q","subject":"数学","analysis":"A","solution_steps":["S"],"conclusion":true,"score_points":["P"],"pitfalls":["E"]}"""
        )
        assertEquals("", r.conclusion)
        assertEquals("Q", r.question)
    }

    @Test
    fun parse_stepsSingleStringBecomesOneStep() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"Q","subject":"数学","analysis":"A","solution_steps":"第1步：直接解","conclusion":"C","score_points":["P"],"pitfalls":["E"]}"""
        )
        assertEquals(listOf("第1步：直接解"), r.solutionSteps)
    }

    @Test
    fun parse_stepsBlankStringElementsFiltered() {
        // 步骤数组含纯空白字符串元素：滤除，只留有效步骤（与 iOS strArray 口径一致）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"Q","subject":"数学","analysis":"A","solution_steps":["第1步：A","","   ","第2步：B"],"conclusion":"C","score_points":["P"],"pitfalls":["E"]}"""
        )
        assertEquals(listOf("第1步：A", "第2步：B"), r.solutionSteps)
    }

    @Test
    fun parse_unknownFieldsIgnored() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"Q","subject":"数学","analysis":"A","solution_steps":["S"],"conclusion":"C","score_points":["P"],"pitfalls":["E"],"extra_field":"zzz","another":42}"""
        )
        assertTrue(r.isComplete())
        assertEquals("Q", r.question)
        assertTrue(r.missingSegments().isEmpty())
    }

    @Test
    fun parse_whitespaceOnlyTextFallsBackEmpty() {
        val r = PhotoSolveProtocol.parseResult("   \n\t  ")
        assertTrue(r.isEmpty())
        assertEquals(PhotoSolveResult(), r)
    }

    @Test
    fun parse_nestedJsonInPreambleExtracts() {
        val r = PhotoSolveProtocol.parseResult(
            """好的，这道题的解答如下：{"question":"Q1","subject":"物理","analysis":"A","solution_steps":["S1"],"conclusion":"C","score_points":["P1"],"pitfalls":["E1"]}"""
        )
        assertEquals("Q1", r.question)
        assertEquals("物理", r.subject)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_scorePointsSingleStringBecomesOne() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"Q","subject":"数学","analysis":"A","solution_steps":["S"],"conclusion":"C","score_points":"得分点1：X","pitfalls":["E"]}"""
        )
        assertEquals(listOf("得分点1：X"), r.scorePoints)
    }

    // ---------- E. isEmpty / isComplete / missingSegments ----------

    @Test
    fun result_mockResultIsCompleteWithNoMissing() {
        val r = PhotoSolveProtocol.mockResult()
        assertTrue(r.isComplete())
        assertFalse(r.isEmpty())
        assertTrue(r.missingSegments().isEmpty())
    }

    @Test
    fun result_blankOnlyFieldsNotComplete() {
        // 七段全为纯空白字符串：安卓 isNotBlank 口径下不算完整
        // （锁定安卓侧行为；iOS 用 isEmpty，纯空白字符串在 iOS 算“完整段”，见分歧 #3）
        // 注意：列表含空白字符串元素时 isNotEmpty 为真，故“完整解答/得分点/易错点”不算缺失
        val r = PhotoSolveResult(
            question = " ", subject = "  ", analysis = "\t",
            solutionSteps = listOf(" "), conclusion = " ",
            scorePoints = listOf("  "), pitfalls = listOf("\n")
        )
        assertFalse(r.isComplete())
        assertEquals(listOf("识别题干", "学科", "思路分析", "结论"), r.missingSegments())
    }

    @Test
    fun result_missingSegmentsOrderFixed() {
        // 只缺学科与结论：缺失清单按固定字段顺序排列
        val r = PhotoSolveResult(
            question = "Q", subject = "", analysis = "A",
            solutionSteps = listOf("S"), conclusion = "",
            scorePoints = listOf("P"), pitfalls = listOf("E")
        )
        assertFalse(r.isComplete())
        assertEquals(listOf("学科", "结论"), r.missingSegments())
    }

    @Test
    fun result_stepsEmptyButOthersPresentMissingOnlySolution() {
        val r = PhotoSolveProtocol.mockResult().copy(solutionSteps = emptyList())
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答"), r.missingSegments())
    }

    @Test
    fun result_scorePointsEmptyCountsAsMissing() {
        val r = PhotoSolveProtocol.mockResult().copy(scorePoints = emptyList())
        assertFalse(r.isComplete())
        assertEquals(listOf("得分点"), r.missingSegments())
    }

    // ---------- F. mapHttpError 更多分支 ----------

    @Test
    fun map_404DoubaoMentionsEndpoint() {
        val msg = PhotoSolveProtocol.mapHttpError(404, null, "豆包").message ?: ""
        assertTrue(msg.contains("模型不存在"))
        assertTrue(msg.contains("ep-"))
    }

    @Test
    fun map_404DeepSeekNoEndpointHint() {
        val msg = PhotoSolveProtocol.mapHttpError(404, null, "DeepSeek").message ?: ""
        assertTrue(msg.contains("模型不存在"))
        assertFalse(msg.contains("ep-"))
    }

    @Test
    fun map_500NonJsonBodyFallsBackToStatusOnly() {
        val msg = PhotoSolveProtocol.mapHttpError(500, "Internal Server Error", "DeepSeek").message ?: ""
        assertEquals("接口返回异常：HTTP 500。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun map_500ErrorWithoutMessageFallsBackToStatusOnly() {
        val msg = PhotoSolveProtocol.mapHttpError(500, """{"error":{}}""", "DeepSeek").message ?: ""
        assertEquals("接口返回异常：HTTP 500。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun map_500BlankMessageFallsBackToStatusOnly() {
        val msg = PhotoSolveProtocol.mapHttpError(500, """{"error":{"message":"   "}}""", "DeepSeek").message ?: ""
        assertEquals("接口返回异常：HTTP 500。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun map_403FallsBackToStatusWithMessage() {
        val msg = PhotoSolveProtocol.mapHttpError(403, """{"error":{"message":"forbidden"}}""", "DeepSeek").message ?: ""
        assertEquals("接口返回异常：HTTP 403：forbidden。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    // ---------- G. classifyIOException 更多边界 ----------

    @Test
    fun classify_interruptedIOExceptionIsTimeout() {
        // InterruptedIOException（非 Socket 子类）同样走类型分支判超时
        val e = PhotoSolveProtocol.classifyIOException(InterruptedIOException("sleep interrupted"))
        assertEquals("请求超时（60 秒无响应）。请检查网络后重试。", e.message)
    }

    @Test
    fun classify_nullMessageIsUnknownNetworkError() {
        val e = PhotoSolveProtocol.classifyIOException(IOException())
        assertEquals("网络连接失败：未知网络错误。请检查网络后重试。", e.message)
    }

    @Test
    fun classify_timeoutSubstringInMiddleIsTimeout() {
        val e = PhotoSolveProtocol.classifyIOException(IOException("read timeout after 30s"))
        assertEquals("请求超时（60 秒无响应）。请检查网络后重试。", e.message)
    }

    @Test
    fun classify_timedOutMixedCaseIsTimeout() {
        val e = PhotoSolveProtocol.classifyIOException(IOException("Timed Out while waiting"))
        assertEquals("请求超时（60 秒无响应）。请检查网络后重试。", e.message)
    }

    // ---------- H. mockResponseJsonFor 学科×题型矩阵 ----------

    @Test
    fun mock_forPhysicsReturnsPhysicsSubject() {
        val r = PhotoSolveProtocol.mockResultFor("物理")
        assertEquals("物理", r.subject)
        assertTrue(r.conclusion.contains("5 m/s²"))
        assertTrue(r.isComplete())
    }

    @Test
    fun mock_forChemistryReturnsVolume() {
        val r = PhotoSolveProtocol.mockResultFor("化学")
        assertEquals("化学", r.subject)
        assertTrue(r.conclusion.contains("2.24 L"))
    }

    @Test
    fun mock_forBiologyReturnsThreeQuarters() {
        val r = PhotoSolveProtocol.mockResultFor("生物")
        assertEquals("生物", r.subject)
        assertTrue(r.conclusion.contains("3/4"))
    }

    @Test
    fun mock_forEnglishReturnsIs() {
        val r = PhotoSolveProtocol.mockResultFor("英语")
        assertEquals("英语", r.subject)
        assertTrue(r.conclusion.contains("is"))
    }

    @Test
    fun mock_forUnknownSubjectFallsBackMath() {
        val r = PhotoSolveProtocol.mockResultFor("历史")
        assertEquals("数学", r.subject)
        assertTrue(r.question.contains("x² - 2x + 3"))
    }

    @Test
    fun mock_forTypeChoiceReturnsChoice() {
        val r = PhotoSolveProtocol.mockResultFor("数学", "选择")
        assertTrue(r.conclusion.contains("答案：A"))
        assertTrue(r.question.contains("最大值是 6"))
    }

    @Test
    fun mock_forTypeProofReturnsProof() {
        val r = PhotoSolveProtocol.mockResultFor("数学", "证明")
        assertTrue(r.conclusion.contains("得证"))
        assertTrue(r.question.contains("单调递增"))
    }

    @Test
    fun mock_forTypeExperimentReturnsPhysics() {
        val r = PhotoSolveProtocol.mockResultFor("数学", "实验")
        assertEquals("物理", r.subject)
        assertTrue(r.conclusion.contains("0.80 m/s²"))
    }

    // ---------- I. 守卫顺序（新增边界） ----------

    @Test
    fun guard_mockSentinelWithNewlinesTrimmedIsMock() {
        // 哨兵前后换行符同样被 trim，直通 mock（v9.22 是空格加制表符）
        assertEquals("mock", simulateSolveGuards(" \nTEST-MOCK\r\n ", "题目文字", "DeepSeek"))
    }

    @Test
    fun guard_keyWithSpacesNonMockProceeds() {
        // 非哨兵 Key 去掉首尾空格后仍不是哨兵，OCR 非空则正常放行
        assertEquals("proceed", simulateSolveGuards(" sk-mock-key ", "题目文字", "DeepSeek"))
    }

    @Test
    fun guard_doubaoProviderNameWithTrailingSpaceIsNotDoubao() {
        // provider 名必须精确等于“豆包”才豁免 OCR 门；带尾空格不算豆包，空 OCR 仍报错
        val msg = expectErrorMessage { simulateSolveGuards("sk-mock-key", "   ", "豆包 ") }
        assertTrue(msg.contains("未能从照片中识别出题目文字"))
    }

    @Test
    fun guard_deepSeekWhitespaceOcrThrowsOcrEmpty() {
        // DeepSeek + 纯空白 OCR（非空串）同样落在 OCR 门（isBlank 口径）
        val msg = expectErrorMessage { simulateSolveGuards("sk-mock-key", "   ", "DeepSeek") }
        assertTrue(msg.contains("未能从照片中识别出题目文字"))
    }
}
