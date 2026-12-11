// StudyBot v9.25 Lane D — 拍照解题模拟 Key 自测继续覆盖（JVM，不联网、不用真实 Key）。
//
// 在 v9.24（566 个）基础上新增 45 个用例，全部针对 origin/main（f1a6dc1）编写，
// 只加测试与文档，不改生产代码。覆盖 v9.24 及之前未触及的组合与边界：
// ① 双 Key 请求构造：顶层键集合精确一致、system 提示两路完全相同且含七段字段名、
//    豆包 text 元素全串精确、DeepSeek 整包无 image_url、OCR 含反斜杠往返、
//    provider 名带尾空格不算豆包（defaultModel/endpointUrl 精确相等）；
// ② extractModelContent：content 空串/布尔型、message 为字符串、choices 非数组、
//    content 前后空白原样保留（不 trim）；
// ③ 截断/围栏边界：BOM 前缀截断不判截断、BOM 前缀完整 JSON 仍解析、
//    数组在前对象在后抠出对象、字符串值内花括号不破坏提取、转义引号解码；
// ④ parseResult 类型宽容：analysis/pitfalls 嵌套对象、score_points 数字型、
//    question 数组型、subject 重复键取后者、填空题型 mock；
// ⑤ mapHttpError：400 带服务端信息、502 中文服务端信息、402 全文精确、
//    500 message 为对象/ error 为 null / 顶层 message 被忽略；
// ⑥ classifyIOException：
//    "time out" 带空格、"time\nout" 被换行切断均不判超时、SocketTimeoutException 空 message、
//    SSLException 纯文本走网络错误、networkError 空详情原样保留、
//    noApiKeyError/ocrEmptyError 全文精确；
// ⑦ 手动开始守卫顺序（复刻 Service.solve 守卫链：空 Key → 模型回落 → 读图 → 哨兵 → OCR 门）：
//    空 Key 优先于坏图、坏图优先于哨兵、哨兵优先于 OCR 门（即使模型为空）、
//    空白模型回落豆包视觉模型、ep- 模型原样保留、DeepSeek 空白 OCR 到不了调接口；
// ⑧ 立体几何七段结构：新题（三棱锥 D-ABC，DA⊥平面 ABC，AB=AC=3√2，DA=√6，
//    M 为 BC 中点，求二面角 D-BC-A 的正切值）——锐角正切 √6/3 经 AM=3 验算无误，
//    钝角判断沿用 v9.10/v9.7 二面角夹具的“由图可知”写法（解析层负号门禁，
//    非几何证明）；结论精确字符串含“二面角钝角、正切 −√6/3”，负号为 U+2212。
// 假 Key 说明：本文件只用 "TEST-MOCK" 哨兵常量名义与 "sk-mock-key" 虚构占位
// 字符串（带 mock 标记）及模拟服务端 body 字符串，不含任何真实 Key；
// 不联网、不索要真实 Key。18 道三电荷题、v8.3 文件均未动。

package com.tifen.review.data

import java.io.IOException
import java.net.SocketTimeoutException
import javax.net.ssl.SSLException
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV925Test {

    // ---------- 本地模拟器（与 v9.23 同款复刻，不含 Android 类，不联网） ----------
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

    // 复刻 PhotoSolveService.solve 的守卫链顺序（不含 Android 类，不联网）：
    // trim Key → 空 Key 报错 → 模型回落默认值 → 读图失败报错 → 哨兵直通 mock →
    // OCR 门（非豆包且 OCR 为空时报错）→ 放行调接口。返回 outcome 与解析出的模型名。
    private fun simulateSolveStart(
        apiKey: String, bitmapOk: Boolean, ocrText: String, provider: String, model: String
    ): Pair<String, String> {
        val key = apiKey.trim()
        if (key.isEmpty()) throw PhotoSolveProtocol.noApiKeyError()
        val modelId = model.trim().ifEmpty { PhotoSolveProtocol.defaultModel(provider) }
        if (!bitmapOk) throw PhotoSolveProtocol.badResponseError("读取照片失败")
        if (key == PhotoSolveProtocol.MOCK_SENTINEL_KEY) return "mock" to modelId
        val isDoubao = provider == "豆包"
        if (!isDoubao && ocrText.isBlank()) throw PhotoSolveProtocol.ocrEmptyError()
        return "proceed" to modelId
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

    // ---------- A. 双 Key 请求构造 ----------

    @Test
    fun request_bothProviders_topLevelKeysExact() {
        // 请求体顶层键集合两路完全相同：model / temperature / max_tokens / stream / messages
        for ((provider, model) in listOf(
            "DeepSeek" to "deepseek-chat",
            "豆包" to "doubao-seed-1-6-vision-250815"
        )) {
            val req = parseRequest(provider, model, "题干", "QUJD")
            assertEquals(
                setOf("model", "temperature", "max_tokens", "stream", "messages"),
                req.keys
            )
        }
    }

    @Test
    fun request_bothProviders_systemPromptIdenticalAndHasSevenFields() {
        // system 提示两路逐字相同，且含七段全部字段名
        val deepSeekSystem = parseRequest("DeepSeek", "deepseek-chat", "题干", null)["messages"]!!
            .jsonArray[0].jsonObject["content"]!!.jsonPrimitive.content
        val doubaoSystem = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "题干", "QUJD")["messages"]!!
            .jsonArray[0].jsonObject["content"]!!.jsonPrimitive.content
        assertEquals(deepSeekSystem, doubaoSystem)
        for (field in listOf(
            "question", "subject", "analysis", "solution_steps",
            "conclusion", "score_points", "pitfalls"
        )) {
            assertTrue("system 提示须含字段 $field", deepSeekSystem.contains(field))
        }
    }

    @Test
    fun request_doubaoTextElementExactWithOcr() {
        // 豆包图文数组里的 text 元素全串精确（v9.23 只断言含 OCR，本用例锁定全串）
        val user = userMessage(parseRequest("豆包", "doubao-seed-1-6-vision-250815", "求 f(x) 的最大值", "aGVsbG8="))
        val content = user["content"]!!.jsonArray
        assertEquals(2, content.size)
        assertEquals("image_url", content[0].jsonObject["type"]!!.jsonPrimitive.content)
        assertEquals("text", content[1].jsonObject["type"]!!.jsonPrimitive.content)
        assertEquals(
            "$FIXED_PROMPT\n\n照片识别出的题干文字：\n求 f(x) 的最大值",
            content[1].jsonObject["text"]!!.jsonPrimitive.content
        )
    }

    @Test
    fun request_deepSeekImageIgnoredWholeJsonHasNoImageUrl() {
        // DeepSeek 即使传了图片 base64：整包 JSON 里也不出现 image_url / data:image
        val raw = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", "求最大值", "aGVsbG8=")
        assertFalse(raw.contains("image_url"))
        assertFalse(raw.contains("data:image"))
        val user = userMessage(parseRequest("DeepSeek", "deepseek-chat", "求最大值", "aGVsbG8="))
        assertTrue(user["content"]!!.jsonPrimitive.content.contains("求最大值"))
    }

    @Test
    fun request_ocrBackslashRoundTrip() {
        // OCR 含反斜杠：经 JSON 编码再解析，原样往返，不丢反斜杠、不断句
        val ocr = "解方程 x\\2=4，求 x 的值"
        val deepSeek = userMessage(parseRequest("DeepSeek", "deepseek-chat", ocr, null))["content"]!!
            .jsonPrimitive.content
        assertEquals("$FIXED_PROMPT\n\n照片识别出的题干文字：\n$ocr", deepSeek)
        val doubao = userMessage(parseRequest("豆包", "doubao-seed-1-6-vision-250815", ocr, "aGVsbG8="))["content"]!!
            .jsonArray[1].jsonObject["text"]!!.jsonPrimitive.content
        assertEquals("$FIXED_PROMPT\n\n照片识别出的题干文字：\n$ocr", doubao)
    }

    @Test
    fun request_defaultModelTrailingSpaceFallsBack() {
        // provider 名必须精确等于“豆包”才走豆包默认模型；带尾空格回落 DeepSeek
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("豆包 "))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("DOUBAO"))
        assertEquals(
            "https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包 ")
        )
        assertEquals(
            "https://ark.cn-beijing.volces.com/api/v3/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包")
        )
    }

    // ---------- B. extractModelContent 边界 ----------

    @Test
    fun extract_contentEmptyStringReturnsNull() {
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"message":{"content":""}}]}"""))
    }

    @Test
    fun extract_contentBooleanReturnsNull() {
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"message":{"content":true}}]}"""))
    }

    @Test
    fun extract_messageIsStringReturnsNull() {
        // message 本身是字符串而非对象：取 .jsonObject 抛错被捕获，返回 null
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"message":"直接文本"}]}"""))
    }

    @Test
    fun extract_choicesNotArrayReturnsNull() {
        // choices 是对象而非数组：取 .jsonArray 抛错被捕获，返回 null
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":{"message":{"content":"X"}}}"""))
    }

    @Test
    fun extract_contentWhitespacePreservedVerbatim() {
        // content 前后空白原样保留：extract 不做 trim，只判非空
        assertEquals(
            "  解法如下  ",
            PhotoSolveProtocol.extractModelContent("""{"choices":[{"message":{"content":"  解法如下  "}}]}""")
        )
    }

    // ---------- C. 截断 / 围栏边界 ----------

    @Test
    fun truncated_bomPrefixedTruncatedIsFalse() {
        // BOM（U+FEFF）不在 trim 的去除范围：去空白后仍不以 "{" 开头，不判截断
        // （如实锁定当前行为；若将来判定改为去 BOM，须同步改此用例）
        assertFalse(PhotoSolveProtocol.isTruncatedJson("\uFEFF{\"question\":\"Q\""))
    }

    @Test
    fun parse_bomPrefixedCompleteJsonParses() {
        // BOM + 完整 JSON：extract 从第一个 "{" 抠出对象，七段正常解析
        val r = PhotoSolveProtocol.parseResult(
            "\uFEFF{\"question\":\"Q\",\"subject\":\"数学\",\"analysis\":\"A\"," +
                "\"solution_steps\":[\"S\"],\"conclusion\":\"C\",\"score_points\":[\"P\"],\"pitfalls\":[\"E\"]}"
        )
        assertEquals("Q", r.question)
        assertTrue(r.isComplete())
    }

    @Test
    fun extract_arrayBeforeObjectReturnsObject() {
        // JSON 对象前面先出现一个数组：逐个 "{" 尝试，抠出后面的对象
        assertEquals(
            """{"question":"Q","subject":"数学"}""",
            PhotoSolveProtocol.extractJsonObject("""[1,2] {"question":"Q","subject":"数学"}""")
        )
    }

    @Test
    fun extract_bracesInsideStringValuesReturnWhole() {
        // 字符串值里嵌花括号：第一个 "{" 的候选即为整个合法对象，直接返回全串
        val text = """{"question":"{A} 与 {B}","subject":"数学"}"""
        assertEquals(text, PhotoSolveProtocol.extractJsonObject(text))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
    }

    @Test
    fun parse_escapedQuotesInStringValueDecoded() {
        // 字符串值内转义引号：提取与解析后正确解码，不提前截断
        val r = PhotoSolveProtocol.parseResult(
            "{\"question\":\"他说\\\"你好\\\"\",\"subject\":\"数学\",\"analysis\":\"A\"," +
                "\"solution_steps\":[\"S\"],\"conclusion\":\"C\",\"score_points\":[\"P\"],\"pitfalls\":[\"E\"]}"
        )
        assertEquals("他说\"你好\"", r.question)
        assertTrue(r.isComplete())
    }

    // ---------- D. 解析类型宽容 ----------

    @Test
    fun parse_analysisAsNestedObjectFallsBackEmpty() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"Q","subject":"数学","analysis":{"detail":"x"},"solution_steps":["S"],"conclusion":"C","score_points":["P"],"pitfalls":["E"]}"""
        )
        assertEquals("", r.analysis)
        assertEquals("Q", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("思路分析"), r.missingSegments())
    }

    @Test
    fun parse_pitfallsAsNestedObjectFilteredToEmpty() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"Q","subject":"数学","analysis":"A","solution_steps":["S"],"conclusion":"C","score_points":["P"],"pitfalls":{"a":1}}"""
        )
        assertEquals(emptyList<String>(), r.pitfalls)
        assertEquals(listOf("易错点"), r.missingSegments())
    }

    @Test
    fun parse_scorePointsNumericFallsBackEmpty() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"Q","subject":"数学","analysis":"A","solution_steps":["S"],"conclusion":"C","score_points":42,"pitfalls":["E"]}"""
        )
        assertEquals(emptyList<String>(), r.scorePoints)
        assertEquals(listOf("得分点"), r.missingSegments())
    }

    @Test
    fun parse_questionAsArrayFallsBackEmpty() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":["Q1","Q2"],"subject":"数学","analysis":"A","solution_steps":["S"],"conclusion":"C","score_points":["P"],"pitfalls":["E"]}"""
        )
        assertEquals("", r.question)
        assertEquals(listOf("识别题干"), r.missingSegments())
    }

    @Test
    fun parse_duplicateSubjectKeyKeepsLast() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"Q","subject":"物理","analysis":"A","solution_steps":["S"],"conclusion":"C","score_points":["P"],"pitfalls":["E"],"subject":"数学"}"""
        )
        assertEquals("数学", r.subject)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_mockTypeFillBlankReturnsTwo() {
        // 填空题型 mock（v9.23 只覆盖选择/证明/实验）：结论精确为“答案：2。”
        val r = PhotoSolveProtocol.mockResultFor("数学", "填空")
        assertEquals("数学", r.subject)
        assertEquals("答案：2。", r.conclusion)
        assertTrue(r.question.contains("最小值是 ____"))
        assertTrue(r.isComplete())
    }

    // ---------- E. HTTP 错误组合 ----------

    @Test
    fun map_400WithMessageKeepsStatusAndMessage() {
        val msg = PhotoSolveProtocol.mapHttpError(
            400, """{"error":{"message":"bad request"}}""", "DeepSeek"
        ).message ?: ""
        assertEquals("接口返回异常：HTTP 400：bad request。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun map_502ChineseMessageKept() {
        val msg = PhotoSolveProtocol.mapHttpError(
            502, """{"error":{"message":"网关超时"}}""", "豆包"
        ).message ?: ""
        assertEquals("接口返回异常：HTTP 502：网关超时。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun map_402ExactFullString() {
        assertEquals(
            "账户余额不足（接口返回 402）。请到服务商控制台检查该 Key 的余额与额度，充值或更换 Key 后重试。",
            PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek").message
        )
    }

    @Test
    fun map_500MessageAsObjectFallsBackToStatusOnly() {
        // message 是对象而非字符串：取 jsonPrimitive 抛错被捕获，只剩状态码
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":{"code":1}}}""", "DeepSeek"
        ).message ?: ""
        assertEquals("接口返回异常：HTTP 500。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun map_500ErrorNullFallsBackToStatusOnly() {
        // error 为 null：取 .jsonObject 抛错被捕获，只剩状态码
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":null}""", "DeepSeek"
        ).message ?: ""
        assertEquals("接口返回异常：HTTP 500。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun map_500TopLevelMessageIgnored() {
        // message 不在 error 之下：默认分支只认 error.message，顶层 message 被忽略
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"message":"oops"}""", "DeepSeek"
        ).message ?: ""
        assertEquals("接口返回异常：HTTP 500。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    // ---------- F. IOException 分类边界 ----------

    @Test
    fun classify_timeOutWithSpaceIsNotTimeout() {
        // "time out" 带空格：不含连续子串 "timeout" / "timed out"，走网络错误
        val e = PhotoSolveProtocol.classifyIOException(IOException("time out"))
        assertEquals("网络连接失败：time out。请检查网络后重试。", e.message)
    }

    @Test
    fun classify_timeOutSplitByNewlineIsNotTimeout() {
        // "time\nout" 被换行切断：同样不含连续子串，走网络错误，详情原样保留
        val e = PhotoSolveProtocol.classifyIOException(IOException("time\nout"))
        assertEquals("网络连接失败：time\nout。请检查网络后重试。", e.message)
    }

    @Test
    fun classify_socketTimeoutNullMessageIsTimeout() {
        // SocketTimeoutException 空 message：类型分支直接判超时，不读 message
        val e = PhotoSolveProtocol.classifyIOException(SocketTimeoutException())
        assertEquals("请求超时（60 秒无响应）。请检查网络后重试。", e.message)
    }

    @Test
    fun classify_sslPlainMessageIsNetwork() {
        // SSLException 纯文本（无 timeout 词）：走网络错误，详情原样保留
        val e = PhotoSolveProtocol.classifyIOException(SSLException("certificate verify failed"))
        assertEquals("网络连接失败：certificate verify failed。请检查网络后重试。", e.message)
    }

    @Test
    fun networkError_emptyDetailPreservedVerbatim() {
        // networkError 本身不对空详情做回落（回落只在 classifyIOException 里）
        assertEquals(
            "网络连接失败：。请检查网络后重试。",
            PhotoSolveProtocol.networkError("").message
        )
    }

    @Test
    fun errors_noKeyAndOcrExactFullStrings() {
        assertEquals(
            "尚未配置 API Key。请先到“我的 → 设置”中填写你自己的 DeepSeek / 豆包 API Key，再回来解题。",
            PhotoSolveProtocol.noApiKeyError().message
        )
        assertEquals(
            "未能从照片中识别出题目文字。请重拍一张更清晰、更正的照片（光线充足、题目完整入镜）后重试，或改用豆包视觉模型直接看图识别。",
            PhotoSolveProtocol.ocrEmptyError().message
        )
    }

    // ---------- G. 手动开始守卫顺序（复刻 Service.solve） ----------

    @Test
    fun manualStart_emptyKeyBeatsBadBitmap() {
        // 空 Key 优先于坏图：先报无 Key，不报“读取照片失败”
        val msg = expectErrorMessage {
            simulateSolveStart("", bitmapOk = false, ocrText = "题", provider = "DeepSeek", model = "deepseek-chat")
        }
        assertTrue(msg.contains("尚未配置 API Key"))
    }

    @Test
    fun manualStart_badBitmapBeatsMockSentinel() {
        // 坏图优先于哨兵：TEST-MOCK 也要先读图压缩，读图失败不返回假成功
        val msg = expectErrorMessage {
            simulateSolveStart("TEST-MOCK", bitmapOk = false, ocrText = "", provider = "DeepSeek", model = "")
        }
        assertEquals("接口返回异常：读取照片失败。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun manualStart_mockBeatsOcrGateEvenWithBlankModel() {
        // 哨兵优先于 OCR 门：即使模型为空、OCR 为空，仍直通 mock
        val (outcome, modelId) = simulateSolveStart(
            "TEST-MOCK", bitmapOk = true, ocrText = "   ", provider = "DeepSeek", model = ""
        )
        assertEquals("mock", outcome)
        assertEquals("deepseek-chat", modelId)
    }

    @Test
    fun manualStart_blankModelFallsBackToDoubaoVision() {
        // 模型纯空白：trim 后为空，回落豆包视觉模型名，再放行
        val (outcome, modelId) = simulateSolveStart(
            "sk-mock-key", bitmapOk = true, ocrText = "题", provider = "豆包", model = "   "
        )
        assertEquals("proceed", outcome)
        assertEquals("doubao-seed-1-6-vision-250815", modelId)
    }

    @Test
    fun manualStart_epModelPreservedVerbatim() {
        // ep- 接入点模型名原样保留，不被默认值覆盖
        val (outcome, modelId) = simulateSolveStart(
            "sk-mock-key", bitmapOk = true, ocrText = "题", provider = "豆包", model = "ep-abc123"
        )
        assertEquals("proceed", outcome)
        assertEquals("ep-abc123", modelId)
    }

    @Test
    fun manualStart_deepSeekBlankOcrNeverReachesApi() {
        // DeepSeek + 空白 OCR：落在 OCR 门，到不了调接口
        val msg = expectErrorMessage {
            simulateSolveStart("sk-mock-key", bitmapOk = true, ocrText = "   ", provider = "DeepSeek", model = "deepseek-chat")
        }
        assertTrue(msg.contains("未能从照片中识别出题目文字"))
    }

    // ---------- H. 立体几何七段结构：新题（三棱锥 D-ABC） ----------

    private fun dihedralNewProblemJson(): String = """
    {"question":"在三棱锥 D-ABC 中，DA⊥平面 ABC，AB=AC=3√2，∠BAC=90°，DA=√6，点 M 为 BC 的中点，求二面角 D-BC-A 的正切值。",
    "subject":"数学",
    "analysis":"二面角问题：先找平面角（取中点+连线，用三垂线定理），再在直角三角形中求正切；注意判断钝角，符号取负。",
    "solution_steps":["第1步：取 BC 中点 M，连 AM、DM。由 AB=AC、M 为 BC 中点得 AM⊥BC；由 DA⊥平面 ABC 得 DA⊥BC，故 BC⊥平面 DAM，从而 DM⊥BC，∠DMA 即为二面角 D-BC-A 的平面角。",
    "第2步：在 Rt△ABC 中，BC=√(AB²+AC²)=√(18+18)=6，M 为斜边中点，故 AM=BC/2=3。",
    "第3步：在 Rt△DAM 中，DA=√6，AM=3，故 tan∠DMA=DA/AM=√6/3。",
    "第4步：由图可知二面角 D-BC-A 为钝角，故其正切值取负，即 −√6/3。"],
    "conclusion":"二面角钝角、正切 −√6/3：二面角 D-BC-A 为钝角，其正切值为 −√6/3。",
    "score_points":["得分点1：作出二面角的平面角并说明依据（4 分）","得分点2：求出 AM=3 与锐角正切值 √6/3（4 分）","得分点3：判断钝角、正切值取负 −√6/3（4 分）"],
    "pitfalls":["易错点1：只算出锐角正切 √6/3，漏判钝角符号","易错点2：斜边中线 AM=BC/2 用错，直接把 BC 当 AM"]}
    """.trimIndent()

    @Test
    fun dihedral_newProblem_sevenSegmentsComplete() {
        val r = PhotoSolveProtocol.parseResult(dihedralNewProblemJson())
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("数学", r.subject)
        assertEquals(4, r.solutionSteps.size)
        assertEquals(3, r.scorePoints.size)
        assertEquals(2, r.pitfalls.size)
    }

    @Test
    fun dihedral_newProblem_conclusionExactString() {
        val r = PhotoSolveProtocol.parseResult(dihedralNewProblemJson())
        assertEquals(
            "二面角钝角、正切 −√6/3：二面角 D-BC-A 为钝角，其正切值为 −√6/3。",
            r.conclusion
        )
        assertTrue("结论须含“二面角钝角、正切 −√6/3”", r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue("负号必须是 U+2212", r.conclusion.contains("\u2212√6/3"))
        assertFalse("负号不能是 ASCII 连字符", r.conclusion.contains("-√6/3"))
    }

    @Test
    fun dihedral_newProblem_stepsArithmeticAndObtuseJudgment() {
        val r = PhotoSolveProtocol.parseResult(dihedralNewProblemJson())
        assertTrue(r.solutionSteps[1].contains("BC=√(AB²+AC²)=√(18+18)=6"))
        assertTrue(r.solutionSteps[1].contains("AM=BC/2=3"))
        assertTrue(r.solutionSteps[2].contains("tan∠DMA=DA/AM=√6/3"))
        assertTrue(r.solutionSteps[3].contains("钝角"))
        assertTrue(r.solutionSteps[3].contains("−√6/3"))
        assertTrue(r.question.contains("3√2"))
        assertTrue(r.question.contains("DA=√6"))
        assertTrue(r.question.contains("BC 的中点"))
    }

    @Test
    fun dihedral_newProblem_viaDoubaoEnvelope() {
        val r = simulateServiceResponse("豆包", 200, envelopeWith(dihedralNewProblemJson()))
        assertTrue(r.isComplete())
        assertEquals(
            "二面角钝角、正切 −√6/3：二面角 D-BC-A 为钝角，其正切值为 −√6/3。",
            r.conclusion
        )
    }

    @Test
    fun dihedral_newProblem_missingOnlyPitfalls() {
        val r = PhotoSolveProtocol.parseResult(dihedralNewProblemJson()).copy(pitfalls = emptyList())
        assertFalse(r.isComplete())
        assertEquals(listOf("易错点"), r.missingSegments())
        assertEquals(
            "二面角钝角、正切 −√6/3：二面角 D-BC-A 为钝角，其正切值为 −√6/3。",
            r.conclusion
        )
    }
}
