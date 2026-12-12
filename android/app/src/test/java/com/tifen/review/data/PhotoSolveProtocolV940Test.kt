// StudyBot v9.40 Lane D — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.39 主线 803 个 JVM 用例，本文件新增 40 个，合计 843 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-940、ep-mock-940），不含任何真实 Key；
// 生产代码 0 改动。写前已通读现有全部测试文件（803 个用例名）逐条去重。
// 候选去重替换清单（候选重复 → 备选顶上）：
//  ① 零宽空格 OCR 拼接（V938 dualKey_zeroWidthOcrAppended… 已有）
//     → provider/Key 内零宽空格组合（回落 DeepSeek / 哨兵不命中）；
//  ② SSLException 普通 message 判网络错误（V925 classify_sslPlainMessageIsNetwork 已有）
//     → SocketException / UTFDataFormatException 普通 message；
//  ③ finish_reason=length + content 截断（V939 已有）
//     → finish_reason=length 但 content 完整不判截断；
//  ④ NaN 字面量 conclusion（V939 已有）→ Infinity / -Infinity 字面量；
//  ⑤ 重复 score_points/pitfalls 键（V939 已有）→ 重复 analysis 键 / 重复 error 键；
//  ⑥ 413/425/499/599 默认分支（V939 已有）→ 307/501 默认分支；
//  ⑦ 立体几何重复 pitfalls / steps 单字符串（V939 已有）
//     → pitfalls 单字符串 / steps 空白元素过滤 / 未知额外键；
//  ⑧ NEL/NBSP/VT/FF 空白口径（V939 已有）→ U+2028/U+2029/U+1680/U+205F 空白口径。
// 空白口径注：kotlinc 探针实测 Kotlin Char.isWhitespace 下 U+2028/U+2029（行/段
// 分隔符）、U+1680（Ogham 空格）、U+205F（中数学空格）、U+2007 均算空白，
// U+200B（零宽空格）不算空白；本文件多处以此为边界（iOS 侧见报告）。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.io.UTFDataFormatException
import java.net.HttpRetryException
import java.net.MalformedURLException
import java.net.PortUnreachableException
import java.net.SocketException
import java.net.UnknownServiceException

class PhotoSolveProtocolV940Test {

    // 与 PhotoSolveService.solve 开头守卫同序的本地复刻（纯 JVM，不联网）：
    // Key trim → 空 Key 报错 → model trim/回填默认 → 读图失败报错 →
    // TEST-MOCK 哨兵直通 mock → 非豆包且 OCR 为空报错 → 放行。
    private fun simulateManualStart(
        apiKey: String,
        model: String,
        bitmapReadable: Boolean,
        ocrText: String,
        provider: String
    ): String {
        val key = apiKey.trim()
        if (key.isEmpty()) throw PhotoSolveProtocol.noApiKeyError()
        val modelId = model.trim().ifEmpty { PhotoSolveProtocol.defaultModel(provider) }
        if (!bitmapReadable) throw PhotoSolveProtocol.badResponseError("读取照片失败")
        if (key == PhotoSolveProtocol.MOCK_SENTINEL_KEY) return "mock:$modelId"
        if (provider != "豆包" && ocrText.isBlank()) throw PhotoSolveProtocol.ocrEmptyError()
        return "proceed:$modelId"
    }

    private fun expectError(block: () -> Unit): String {
        try {
            block()
        } catch (e: PhotoSolveException) {
            return e.message ?: ""
        }
        throw AssertionError("预期抛出 PhotoSolveException，但未抛出")
    }

    private fun completeJson(subject: String = "数学"): String =
        """{"question":"q","subject":"$subject","analysis":"a","solution_steps":["s"],""" +
            """"conclusion":"c","score_points":["p"],"pitfalls":["f"]}"""

    // ================= A. 双 Key 请求构造（7） =================

    @Test
    fun dualKey_lineParaSeparatorOcrBlankDoubaoStillSendsImage() {
        // 行分隔符 U+2028 / 段分隔符 U+2029 算空白：OCR 段不拼接；
        // 豆包仍发图，DeepSeek 仍纯文字固定提示。
        val ocr = "\u2028\u2029"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_oghamAndMediumMathSpaceOcrBlankBothProviders() {
        // Ogham 空格 U+1680 / 中数学空格 U+205F 算空白：两路都不拼接 OCR 段；
        // 有真实题干时同字符夹在中间原样保留。
        val ocr = "\u1680\u205F"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        assertFalse(ds.contains("照片识别出的题干文字"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("image_url"))
        assertFalse(db.contains("照片识别出的题干文字"))
        val mixed = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求\u1680最小值\u205F。", null)
        assertTrue(mixed.contains("求\u1680最小值\u205F。"))
    }

    @Test
    fun dualKey_providerWithZeroWidthSuffixFallsBackDeepSeek() {
        // provider "豆包<ZWSP>" 不是豆包：端点、默认模型、发图三处回落 DeepSeek
        //（与既有尾随空格/NEL 后缀互补，此处锁零宽空格后缀）。
        val provider = "豆包\u200B"
        assertEquals(
            "https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl(provider))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(provider))
        val body = PhotoSolveProtocol.buildRequestJson(
            provider, PhotoSolveProtocol.defaultModel(provider), "求最小值。", "QUJD")
        assertFalse(body.contains("image_url"))
        assertTrue(body.contains("求最小值。"))
    }

    @Test
    fun dualKey_doubaoBase64WithInternalNewlineAndSpaceSendsVerbatim() {
        // base64 内部含换行与空格（MIME 折行式）仍是非空白：按现契约原样
        // 拼进 image_url（换行在请求 JSON 里转义为 \n）；DeepSeek 不含该串。
        val b64 = "QUJD\nREVG R0g="
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", b64)
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\\nREVG R0g="))
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", "求解。", b64)
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("QUJD"))
    }

    @Test
    fun dualKey_ocrJsonInjectionEscapedModelUnchangedBothProviders() {
        // OCR 含 JSON 注入串 `","model":"evil-model`：两路请求体里引号被转义，
        // 顶层 model 不被改写，也不会出现未转义的注入键。
        val ocr = "题干\",\"model\":\"evil-model\",\"x\":\""
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-940", ocr, "QUJD")
        assertTrue(ds.contains("\"model\":\"deepseek-chat\""))
        assertTrue(db.contains("\"model\":\"ep-mock-940\""))
        for (body in listOf(ds, db)) {
            assertFalse(body.contains("\"model\":\"evil-model\""))
            assertTrue(body.contains("\\\"model\\\":\\\"evil-model"))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("sk-mock-940"))
        }
    }

    @Test
    fun dualKey_doubaoBase64AlreadyDataUrlPrefixDoublePrefixedVerbatim() {
        // base64 入参误带 data:image/png 前缀：只判空白不验内容，原样双前缀
        // 拼出（锁定现契约）；DeepSeek 同输入不含该串。
        val b64 = "data:image/png;base64,QUJD"
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", b64)
        assertTrue(db.contains(
            "data:image/jpeg;base64,data:image/png;base64,QUJD"))
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", "求解。", b64)
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("data:image/png"))
    }

    @Test
    fun dualKey_modelWithQuoteAndNewlineEscapedBothProviders() {
        // model 名含引号与换行：两路请求体里均转义（\" 与 \n），
        // 请求体本身不含裸换行，结构不被撑破。
        val model = "ep-mock-940\"bad\nmodel"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "题干。", null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("ep-mock-940\\\"bad\\nmodel"))
            assertFalse(body.contains("\n"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_crlfLineEndingsParsesComplete() {
        // ```json 围栏用 CRLF 换行：抠 JSON 不依赖换行风格，七段照常解析。
        val text = "```json\r\n" + completeJson("物理") + "\r\n```\r\n"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
        assertEquals("c", r.conclusion)
    }

    @Test
    fun fence_json5LanguageTagParsesComplete() {
        // ```json5 语言标记 + 尾随说明：语言标记内容不影响抠 JSON。
        val text = "```json5\n" + completeJson("化学") + "\n```\n以上是解析。"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_infinityConclusionBalancedParsesEmptyNotTruncated() {
        // conclusion 为 Infinity / -Infinity 字面量：对象可抠出、非字符串段
        // 降级为空，判空结果不判截断（与既有 NaN 互补）。
        for (text in listOf(
            """{"conclusion":Infinity}""", """{"conclusion":-Infinity}""")) {
            assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
            assertEquals(text, PhotoSolveProtocol.extractJsonObject(text))
            val r = PhotoSolveProtocol.parseResult(text)
            assertTrue(r.isEmpty())
            assertEquals("", r.conclusion)
        }
    }

    @Test
    fun truncated_commentInsideJsonBalancedFallbackNotTruncated() {
        // JSON 内带 /* 注释 */：花括号平衡、抠不出合法对象，
        // 不判截断，原文兜底为单步，不丢内容。
        val text = """{"question":"q" /* 注释 */,"conclusion":"c"}"""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.question)
    }

    @Test
    fun extract_objectInsideTopLevelArrayExtractedAndParses() {
        // 七段对象被包在顶层数组 [ {...} ] 里：抠出内层对象照常解析完整，
        // 且不判截断（去空白后不以 "{" 开头）。
        val text = "[" + completeJson("生物") + "]"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(completeJson("生物"), PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun truncated_reversedBracesFallbackNotTruncated() {
        // 花括号逆序 "} {" 与 "}{"：抠不出对象、不判截断，原文单步兜底。
        for (text in listOf("} {", "}{")) {
            assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
            assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
            val r = PhotoSolveProtocol.parseResult(text)
            assertEquals(listOf(text), r.solutionSteps)
            assertFalse(r.isEmpty())
            assertFalse(r.isComplete())
        }
    }

    @Test
    fun envelope_finishReasonLengthButContentCompleteNotTruncated() {
        // choices 信封 finish_reason=length 但 content 是完整七段 JSON：
        // 提取逐字保留、不判截断、七段完整（与 V939 length+截断相对照，
        // 截断判定只看 content 本身，不看 finish_reason）。
        val content = completeJson("英语")
        val escaped = content.replace("\\", "\\\\").replace("\"", "\\\"")
        val envelope = """{"choices":[{"message":{"content":"$escaped"},""" +
            """"finish_reason":"length"}]}"""
        val extracted = PhotoSolveProtocol.extractModelContent(envelope)
        assertEquals(content, extracted)
        assertFalse(PhotoSolveProtocol.isTruncatedJson(extracted!!))
        val r = PhotoSolveProtocol.parseResult(extracted)
        assertTrue(r.isComplete())
        assertEquals("英语", r.subject)
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_duplicateAnalysisKeyKeepsLast() {
        // 重复 analysis 键：后值覆盖前值（与既有 question/conclusion/
        // solution_steps/score_points/pitfalls 重复键互补）。
        val r = PhotoSolveProtocol.parseResult(
            """{"analysis":"旧思路","subject":"数学","analysis":"新思路"}""")
        assertEquals("新思路", r.analysis)
        assertEquals("数学", r.subject)
    }

    @Test
    fun parse_unicodeEscapedKeyNameDecodesToQuestion() {
        // 键名用 \u 转义写（\u0071uestion = question）：JSON 解码后
        // 与精确蛇形键等效，七段完整解析。
        val text = """{"\u0071uestion":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c","score_points":["p"],""" +
            """"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals("q", r.question)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
    }

    @Test
    fun parse_conclusionAsArrayAndObjectFallsBackEmpty() {
        // conclusion 为数组 / 对象：非字符串段降级为空，其余段不受影响
        //（与既有 conclusion 数字/布尔降级互补）。
        val asArray = PhotoSolveProtocol.parseResult(
            """{"subject":"数学","conclusion":["c1","c2"]}""")
        assertEquals("", asArray.conclusion)
        assertEquals("数学", asArray.subject)
        val asObject = PhotoSolveProtocol.parseResult(
            """{"subject":"物理","conclusion":{"text":"c"}}""")
        assertEquals("", asObject.conclusion)
        assertEquals("物理", asObject.subject)
        assertFalse(asArray.isEmpty())
        assertFalse(asObject.isComplete())
    }

    @Test
    fun parse_stepsDuplicateIdenticalElementsPreservedNoDedup() {
        // solution_steps 含完全相同的重复元素：原样保留、不去重、顺序不变
        //（与既有 score_points 重复元素保留互补，此处锁 steps）。
        val r = PhotoSolveProtocol.parseResult(
            """{"solution_steps":["第1步：配方。","第1步：配方。","第2步：比端点。"]}""")
        assertEquals(
            listOf("第1步：配方。", "第1步：配方。", "第2步：比端点。"),
            r.solutionSteps)
    }

    @Test
    fun parse_questionSurroundingSpacesPreservedVerbatimComplete() {
        // question 带前后空格：原样保留不 trim，七段仍判完整
        //（与既有 subject/conclusion 前后空格保留互补，此处锁 question）。
        val json = """{"question":"  求最小值。  ","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c","score_points":["p"],""" +
            """"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("  求最小值。  ", r.question)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
    }

    @Test
    fun parse_scorePointsNestedArrayAndPitfallsBooleanElementsFiltered() {
        // score_points 含嵌套数组元素、pitfalls 含布尔元素：
        // 只保留字符串元素，顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            """{"score_points":["得分点1",["嵌套"],"得分点2"],""" +
                """"pitfalls":[true,"易错点1",false]}""")
        assertEquals(listOf("得分点1", "得分点2"), r.scorePoints)
        assertEquals(listOf("易错点1"), r.pitfalls)
    }

    @Test
    fun parse_subjectEmptyStringOnlyMissingSubject() {
        // subject 为空字符串、其余六段齐全：只缺“学科”一段，
        // 不判空结果、不判完整。
        val json = """{"question":"q","subject":"","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c","score_points":["p"],""" +
            """"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertFalse(r.isEmpty())
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
    }

    @Test
    fun parse_escapedSlashAndControlEscapesInConclusionDecoded() {
        // conclusion 含 \/ 转义斜杠与 \t 制表符转义：解码为 / 与真实制表符，
        // 七段完整性不受影响。
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"a\/b\tc",""" +
            """"score_points":["p"],"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("a/b\tc", r.conclusion)
        assertTrue(r.isComplete())
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_307And501DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 307（重定向）/ 501：默认分支状态码与服务端信息同时保留。
        val e307 = PhotoSolveProtocol.mapHttpError(
            307, """{"error":{"message":"temporary redirect"}}""", "DeepSeek")
        assertTrue(e307.message!!.contains("HTTP 307：temporary redirect"))
        val e501 = PhotoSolveProtocol.mapHttpError(
            501, """{"error":{"message":"not implemented"}}""", "豆包")
        assertTrue(e501.message!!.contains("HTTP 501：not implemented"))
        assertNotEquals(e307.message, e501.message)
    }

    @Test
    fun http_500DuplicateErrorKeyLastWins() {
        // 默认分支 body 重复 error 键：后值覆盖前值，只保留新 message。
        val e = PhotoSolveProtocol.mapHttpError(
            500,
            """{"error":{"message":"old error"},"error":{"message":"new error"}}""",
            "DeepSeek")
        assertTrue(e.message!!.contains("HTTP 500：new error"))
        assertFalse(e.message!!.contains("old error"))
    }

    @Test
    fun http_500MessageWithNewlineTabPreservedVerbatim() {
        // 默认分支 message 含换行与制表符：原样保留进详情，不折叠不 trim
        //（与既有 message 前后空格保留互补）。
        val e = PhotoSolveProtocol.mapHttpError(
            500, "{\"error\":{\"message\":\"line1\\nline2\\tcol\"}}", "豆包")
        assertTrue(e.message!!.contains("HTTP 500：line1\nline2\tcol。"))
    }

    @Test
    fun http_500ErrorCodeOnlyNoMessageFallsBackStatus() {
        // 默认分支 body 只有 error.code/type、没有 message：
        // 回落为只剩状态码，不把 code 当 message 展示。
        val e = PhotoSolveProtocol.mapHttpError(
            500,
            """{"error":{"code":"server_error","type":"internal"}}""",
            "DeepSeek")
        assertTrue(e.message!!.contains("接口返回异常：HTTP 500。"))
        assertFalse(e.message!!.contains("server_error"))
        assertFalse(e.message!!.contains("HTTP 500："))
    }

    @Test
    fun http_404ProviderWithZeroWidthSuffixUsesGenericHint() {
        // 404 + provider "豆包<ZWSP>"：不是豆包，走通用模型提示、无 ep- 提示；
        // 与精确 "豆包" 文案不同（与既有尾随空格/NEL 后缀互补）。
        val generic = PhotoSolveProtocol.mapHttpError(404, null, "豆包\u200B")
        assertTrue(generic.message!!.contains("404"))
        assertFalse(generic.message!!.contains("ep-"))
        val doubao = PhotoSolveProtocol.mapHttpError(404, null, "豆包")
        assertTrue(doubao.message!!.contains("ep-"))
        assertNotEquals(generic.message, doubao.message)
    }

    @Test
    fun http_401DoubaoBodyMentioningEpAndBalanceStillUnauthorized() {
        // 401 豆包 body 同时提到 ep- 接入点与余额：定性文案仍是 Key 无效，
        // 不被 body 带偏到 404/402 分支，body 内容不透传。
        val e = PhotoSolveProtocol.mapHttpError(
            401,
            """{"error":{"message":"ep-mock-940 balance empty, invalid key"}}""",
            "豆包")
        assertTrue(e.message!!.contains("API Key 无效或已过期（接口返回 401）"))
        assertFalse(e.message!!.contains("ep-mock-940"))
        assertFalse(e.message!!.contains("余额不足"))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_portUnreachableAndMalformedUrlAreNetwork() {
        // PortUnreachableException / MalformedURLException：
        // 网络错误，详情原样保留，不判超时。
        val port = PhotoSolveProtocol.classifyIOException(
            PortUnreachableException("port unreachable"))
        assertTrue(port.message!!.contains("网络连接失败"))
        assertTrue(port.message!!.contains("port unreachable"))
        val url = PhotoSolveProtocol.classifyIOException(
            MalformedURLException("no protocol: mock"))
        assertTrue(url.message!!.contains("网络连接失败"))
        assertTrue(url.message!!.contains("no protocol: mock"))
        assertFalse(url.message!!.contains("请求超时"))
    }

    @Test
    fun classify_httpRetryAndUnknownServiceAreNetwork() {
        // HttpRetryException / UnknownServiceException：
        // 网络错误，详情原样保留。
        val retry = PhotoSolveProtocol.classifyIOException(
            HttpRetryException("cannot retry request", 503))
        assertTrue(retry.message!!.contains("网络连接失败"))
        assertTrue(retry.message!!.contains("cannot retry request"))
        val service = PhotoSolveProtocol.classifyIOException(
            UnknownServiceException("unknown service"))
        assertTrue(service.message!!.contains("网络连接失败"))
        assertTrue(service.message!!.contains("unknown service"))
        assertFalse(service.message!!.contains("请求超时"))
    }

    @Test
    fun classify_noTimeoutOccurredMessageIsTimeoutBySubstring() {
        // message 为 "no timeout occurred"：含 "timeout" 子串，
        // 按现契约子串匹配判超时（锁定现行为，语义否定不做特殊处理）。
        val e = PhotoSolveProtocol.classifyIOException(
            IOException("no timeout occurred, connection refused"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, e.message)
        assertTrue(e.message!!.contains("请求超时（60 秒无响应）"))
    }

    @Test
    fun classify_fullWidthTimeoutMessageIsNetworkNotTimeout() {
        // 全角字母 "ｔｉｍｅｏｕｔ" 不含 ASCII "timeout" 子串：
        // 按网络错误处理，详情原样保留。
        val e = PhotoSolveProtocol.classifyIOException(
            IOException("ｔｉｍｅｏｕｔ"))
        assertTrue(e.message!!.contains("网络连接失败"))
        assertTrue(e.message!!.contains("ｔｉｍｅｏｕｔ"))
        assertFalse(e.message!!.contains("请求超时"))
    }

    @Test
    fun classify_socketAndUtfDataFormatPlainAreNetwork() {
        // SocketException / UTFDataFormatException 普通 message：
        // 按网络错误处理（与既有 SSLException 普通 message 互补）。
        val socket = PhotoSolveProtocol.classifyIOException(
            SocketException("connection aborted"))
        assertTrue(socket.message!!.contains("网络连接失败"))
        assertTrue(socket.message!!.contains("connection aborted"))
        val utf = PhotoSolveProtocol.classifyIOException(
            UTFDataFormatException("malformed input"))
        assertTrue(utf.message!!.contains("网络连接失败"))
        assertTrue(utf.message!!.contains("malformed input"))
        assertFalse(utf.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_zeroWidthInsideSentinelIsNotMockOcrGateApplies() {
        // 哨兵中间插入零宽空格 "TEST<ZWSP>MOCK"：trim 不去除、非哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包空 OCR 按普通 Key 放行（非 mock）。
        assertTrue(expectError {
            simulateManualStart("TEST\u200BMOCK", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("TEST\u200BMOCK", "", true, "", "豆包"))
    }

    @Test
    fun manualStart_nbspOghamOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有 NBSP + Ogham 空格：trim 后为空，先报未配置 Key，
        // 优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u00A0\u1680", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_modelSurroundedByLineSeparatorTrimmedEpPreserved() {
        // model 两侧行/段分隔符 U+2028/U+2029：trim 后 ep 接入点原样放行；
        // model 只有 U+2028/U+2029 时回填默认模型。
        assertEquals("proceed:ep-mock-940",
            simulateManualStart(
                "sk-mock-940", "\u2028ep-mock-940\u2029", true, "", "豆包"))
        assertEquals("proceed:deepseek-chat",
            simulateManualStart(
                "sk-mock-940", "\u2028\u2029", true, "题干文字", "DeepSeek"))
    }

    @Test
    fun manualStart_lowercaseSentinelDoubaoProceedsNotMockDeepSeekOcrGate() {
        // 小写 "test-mock" 非哨兵：豆包空 OCR 按普通 Key 放行看图（非 mock），
        // DeepSeek 空 OCR 被 OCR 门拦下；有 OCR 时 DeepSeek 正常放行。
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("test-mock", "", true, "", "豆包"))
        assertTrue(expectError {
            simulateManualStart("test-mock", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("test-mock", "", true, "题干文字", "DeepSeek"))
    }

    // ================= G. 立体几何七段结构（3） =================

    private fun dihedralJson(
        pitfallsPart: String =
            ""","pitfalls":["易错点1：钝角忘取负号","易错点2：平面角找错"]""",
        stepsPart: String =
            """"solution_steps":["第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。","第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。","第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。","第4步：二面角为钝角，正切取负。","第5步：故二面角钝角、正切 −√6/3。"]""",
        extraPart: String = ""
    ): String =
        """{"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。","subject":"数学","analysis":"先找二面角的平面角，再在直角三角形中求正切，并判断钝角取负。",$stepsPart,"conclusion":"二面角钝角、正切 −√6/3。","score_points":["得分点1：找对平面角（2 分）","得分点2：算出 AE=√6/2（2 分）","得分点3：判断钝角取负（3 分）"]$pitfallsPart$extraPart}"""

    @Test
    fun dihedral_pitfallsSingleStringCompleteExactConclusion() {
        // pitfalls 为单字符串（两条合写）：宽容收为 1 条，七段仍判完整，
        // 结论精确字符串含“二面角钝角、正切 −√6/3”（减号 U+2212）。
        val json = dihedralJson(
            pitfallsPart = ""","pitfalls":"易错点1：钝角忘取负号；易错点2：平面角找错"""")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(listOf("易错点1：钝角忘取负号；易错点2：平面角找错"), r.pitfalls)
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }

    @Test
    fun dihedral_stepsWithBlankElementsFilteredExactConclusion() {
        // solution_steps 五步间夹空白元素（空格/制表符/U+2028）：
        // 空白元素滤除后仍为五步、顺序不变，七段完整、结论精确字符串不变。
        val steps = "\"solution_steps\":[\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\"," +
            "\" \",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\"," +
            "\"\\t\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\"," +
            "\"\u2028\",\"第4步：二面角为钝角，正切取负。\"," +
            "\"第5步：故二面角钝角、正切 −√6/3。\"]"
        val r = PhotoSolveProtocol.parseResult(dihedralJson(stepsPart = steps))
        assertTrue(r.isComplete())
        assertEquals(5, r.solutionSteps.size)
        assertTrue(r.solutionSteps[4].contains("二面角钝角、正切 −√6/3"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertEquals('\u2212', r.conclusion[r.conclusion.indexOf('√') - 1])
        assertFalse(r.conclusion.contains("-√"))
    }

    @Test
    fun dihedral_unknownExtraKeysIgnoredExactConclusion() {
        // 七段之外带未知额外键（confidence 数值、meta 嵌套对象、tags 数组）：
        // 全部忽略，七段完整，结论精确字符串含“二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            extraPart = ""","confidence":0.93,"meta":{"model":"mock","tokens":512},""" +
                """"tags":["立体几何","二面角"]""")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(5, r.solutionSteps.size)
        assertEquals(3, r.scorePoints.size)
        assertEquals(2, r.pitfalls.size)
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
