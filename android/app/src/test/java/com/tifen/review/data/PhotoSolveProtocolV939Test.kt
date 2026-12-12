// StudyBot v9.39 Lane D — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.38 主线 763 个 JVM 用例，本文件新增 40 个，合计 803 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-939、ep-mock-939），不含任何真实 Key；
// 生产代码 0 改动。写前已通读现有全部测试文件（763 个用例名）逐条去重。
// 候选去重替换清单（候选重复 → 备选顶上）：
//  ① 408 默认分支（V917 default_408RequestTimeoutKeepsStatusAndMessage 已有）
//     → 413/425 与 499/599 默认分支；
//  ② "timed-out" 连字符不判超时（V921 已有）→ "timed<NEL>out"/"timed<NBSP>out"；
//  ③ 重复 solution_steps 键后值覆盖（V938 已有）→ 重复 score_points/pitfalls 键；
//  ④ BOM 前缀截断判定（V925 已有）→ 四反引号围栏 / 未闭合围栏完整对象；
//  ⑤ deadline exceeded 分类（V937 已有）→ request cancelled 分类；
//  ⑥ 重复 conclusion 键（parse_duplicateConclusionKeyKeepsLast 已有）
//     → 立体几何重复 pitfalls 键后值覆盖；
//  ⑦ SSL 含 timed out 判超时（classify_sslExceptionWithTimedOutMessageIsTimeout 已有）
//     → SSLHandshakeException 普通 message 判网络错误；
//  ⑧ OCR 含 emoji 往返（V921 已有）→ conclusion 代理对 emoji 原样保留。
// 空白口径注：Kotlin Char.isWhitespace 下 NBSP(U+00A0)/VT(U+000B)/FF(U+000C) 算空白，
// NEL(U+0085) 不算空白；本文件多处以此为边界（iOS 侧差异见报告，只记录不改生产代码）。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.net.BindException
import java.net.NoRouteToHostException
import java.net.ProtocolException
import javax.net.ssl.SSLHandshakeException

class PhotoSolveProtocolV939Test {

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
    fun dualKey_nelOcrAppendedButNbspOcrTreatedBlank() {
        // NEL U+0085 不算空白：OCR 段照常拼接；NBSP U+00A0 算空白：不拼接。
        val nel = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "\u0085", null)
        assertTrue(nel.contains("照片识别出的题干文字"))
        assertTrue(nel.contains("\u0085"))
        val nbsp = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "\u00A0", null)
        assertFalse(nbsp.contains("照片识别出的题干文字"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "\u00A0", "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_verticalTabFormFeedOcrBlankDoubaoStillSendsImage() {
        // VT U+000B + FF U+000C 组成的 OCR 算空白：两路都不拼接 OCR 段，
        // 豆包仍发图、DeepSeek 仍纯文字固定提示。
        val ocr = "\u000B\u000C"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_providerWithNelSuffixFallsBackDeepSeek() {
        // provider "豆包<NEL>" 不是豆包：端点、默认模型、发图三处回落 DeepSeek。
        val provider = "豆包\u0085"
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
    fun dualKey_doubaoBase64WithInternalNelStillSendsVerbatim() {
        // base64 内部含 NEL 仍是非空白：按现契约原样拼进 image_url 发出
        //（只判空白、不验编码）；DeepSeek 同输入不含该串。
        val b64 = "QU\u0085JD"
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", b64)
        assertTrue(db.contains("data:image/jpeg;base64,QU\u0085JD"))
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", "求解。", b64)
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains(b64))
    }

    @Test
    fun dualKey_doubaoVerticalTabFormFeedBase64DegradesToText() {
        // 豆包 base64 只有 VT/FF（空白）：退化纯文字，不拼空 image_url；
        // OCR 有内容时文字段照常在。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "解方程。", "\u000B\u000C")
        assertFalse(db.contains("image_url"))
        assertTrue(db.contains("解方程。"))
        assertTrue(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_ocrWithNulCharEscapedInBothBodiesNoBearer() {
        // OCR 含 NUL U+0000：请求 JSON 里转义为 \u0000，两路都在；
        // 请求体不含 Authorization/Bearer/占位 key 字样（Key 只走请求头）。
        val ocr = "题干\u0000文字"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\\u0000"))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-939"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoEpMock939NullImageBlankOcrDegradesTextModelKept() {
        // 豆包 + 虚构接入点 ep-mock-939 + 空 OCR + null 图片：退化纯文字，
        // model 原样透传、端点仍是方舟、user 文字只有固定提示。
        assertEquals(
            "https://ark.cn-beijing.volces.com/api/v3/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包"))
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-939", "", null)
        assertTrue(db.contains("\"model\":\"ep-mock-939\""))
        assertFalse(db.contains("image_url"))
        assertFalse(db.contains("照片识别出的题干文字"))
        assertTrue(db.contains("请解答下面这道题，按要求只输出 JSON。"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_fourBacktickJsonFenceParsesComplete() {
        // ````json 四反引号围栏：抠 JSON 不依赖围栏长度，七段照常解析。
        val text = "````json\n" + completeJson() + "\n````"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun fence_spaceBeforeJsonLanguageTagParses() {
        // ``` json（语言标记前有空格）+ 围栏后尾随说明：仍抠出完整对象。
        val text = "``` json\n" + completeJson("物理") + "\n```\n以上是解析。"
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun fence_unclosedFenceCompleteObjectParsesNotTruncated() {
        // 围栏未闭合但 JSON 对象本身完整：不判截断，七段完整解析
        //（与既有“围栏内截断 JSON”互补，此处锁对象完整一侧）。
        val text = "```json\n" + completeJson("化学")
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_singleQuotedJsonBalancedFallbackNotTruncated() {
        // 单引号伪 JSON {'question':'q'}：花括号平衡、抠不出合法对象，
        // 不判截断，原文兜底为单步，不丢内容。
        val text = "{'question':'q','conclusion':'c'}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.question)
    }

    @Test
    fun truncated_unquotedKeysBalancedFallbackNotTruncated() {
        // 无引号键 {question:"q"}：同样平衡非法，不判截断、原文单步兜底。
        val text = """{question:"q",conclusion:"c"}"""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertFalse(r.isEmpty())
        assertFalse(r.isComplete())
    }

    @Test
    fun truncated_nanConclusionBalancedParsesEmptyNotTruncated() {
        // conclusion 为 NaN 字面量：对象可抠出、非字符串段降级为空，
        // 整段判空结果（Service 层会报错），不判截断、不走原文兜底。
        val text = """{"conclusion":NaN}"""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(text, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isEmpty())
        assertEquals(
            listOf("识别题干", "学科", "思路分析", "完整解答", "结论", "得分点", "易错点"),
            r.missingSegments())
    }

    @Test
    fun envelope_finishReasonLengthWithTruncatedContentIsTruncated() {
        // choices 信封 finish_reason=length 且 content 是未闭合 JSON：
        // 提取逐字保留 content，截断判定为真（Service 层按异常处理）。
        val content = """{"question":"q","solution_steps":["第1步"""
        val escaped = content.replace("\\", "\\\\").replace("\"", "\\\"")
        val envelope = """{"choices":[{"message":{"content":"$escaped"},""" +
            """"finish_reason":"length"}]}"""
        val extracted = PhotoSolveProtocol.extractModelContent(envelope)
        assertEquals(content, extracted)
        assertTrue(PhotoSolveProtocol.isTruncatedJson(extracted!!))
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_duplicateScorePointsKeyKeepsLast() {
        // 重复 score_points 键：后值覆盖前值（与既有 steps/question 等互补）。
        val r = PhotoSolveProtocol.parseResult(
            """{"score_points":["旧得分点"],"score_points":["新得分点一","新得分点二"]}""")
        assertEquals(listOf("新得分点一", "新得分点二"), r.scorePoints)
    }

    @Test
    fun parse_duplicatePitfallsKeyKeepsLast() {
        // 重复 pitfalls 键：后值覆盖前值，且只剩新值一条。
        val r = PhotoSolveProtocol.parseResult(
            """{"pitfalls":["旧易错点一","旧易错点二"],"pitfalls":["新易错点"]}""")
        assertEquals(listOf("新易错点"), r.pitfalls)
    }

    @Test
    fun parse_nelOnlyQuestionStillCompleteAndNotMissing() {
        // question 只有 NEL U+0085（Kotlin 口径非空白）：原样保留，
        // isComplete 仍判完整、缺失清单为空（锁定现口径，iOS 差异见报告）。
        val json = "{\"question\":\"\u0085\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\u0085", r.question)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
    }

    @Test
    fun parse_nelOnlyStepElementKeptWhileBlankFiltered() {
        // steps 元素：NEL-only 保留（非空白），空格/NBSP-only 滤除，顺序不变。
        val json = "{\"solution_steps\":[\"第一步\",\" \",\"\u0085\",\"\u00A0\",\"第二步\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("第一步", "\u0085", "第二步"), r.solutionSteps)
    }

    @Test
    fun parse_scorePointsSingleStringWithTabNewlineStaysSingle() {
        // score_points 为含制表符与换行的单字符串：宽容收为 1 点，不拆分
        //（与既有 pitfalls/steps 单字符串互补，此处锁 score_points）。
        val r = PhotoSolveProtocol.parseResult(
            "{\"score_points\":\"得分点1：配方\\t（2 分）\\n得分点2：比端点（2 分）\"}")
        assertEquals(listOf("得分点1：配方\t（2 分）\n得分点2：比端点（2 分）"), r.scorePoints)
    }

    @Test
    fun parse_nestedResultWrapperIgnoredIsEmptyAllMissing() {
        // 七段被包在未知键 result 里：顶层无已知键，整段判空、缺失七段全列，
        // 不去 result 里捞字段（Service 层按空结果报错）。
        val r = PhotoSolveProtocol.parseResult(
            """{"result":${completeJson()}}""")
        assertTrue(r.isEmpty())
        assertFalse(r.isComplete())
        assertEquals(
            listOf("识别题干", "学科", "思路分析", "完整解答", "结论", "得分点", "易错点"),
            r.missingSegments())
    }

    @Test
    fun parse_keysWithSurroundingSpacesIgnored() {
        // 键名带前后空格（" question" / "conclusion "）一律忽略，
        // 只有精确蛇形键生效；已给的 subject 正常保留。
        val r = PhotoSolveProtocol.parseResult(
            """{" question":"q","subject":"数学","conclusion ":"c","solution_steps ":["s"]}""")
        assertEquals("", r.question)
        assertEquals("数学", r.subject)
        assertEquals("", r.conclusion)
        assertTrue(r.solutionSteps.isEmpty())
        assertEquals(
            listOf("识别题干", "思路分析", "完整解答", "结论", "得分点", "易错点"),
            r.missingSegments())
    }

    @Test
    fun parse_conclusionSurrogatePairEmojiPreservedVerbatim() {
        // conclusion 含代理对 emoji（U+1F600）：逐字保留、长度按 UTF-16 计，
        // 七段完整性不受影响。
        val emoji = "\uD83D\uDE00"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"答案 2 $emoji\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("答案 2 $emoji", r.conclusion)
        assertEquals(2, emoji.length)
        assertTrue(r.conclusion.endsWith(emoji))
        assertTrue(r.isComplete())
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_413And425DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 413 / 425：默认分支状态码与服务端信息同时保留。
        val e413 = PhotoSolveProtocol.mapHttpError(
            413, """{"error":{"message":"payload too large"}}""", "DeepSeek")
        assertTrue(e413.message!!.contains("HTTP 413：payload too large"))
        val e425 = PhotoSolveProtocol.mapHttpError(
            425, """{"error":{"message":"too early"}}""", "豆包")
        assertTrue(e425.message!!.contains("HTTP 425：too early"))
        assertNotEquals(e413.message, e425.message)
    }

    @Test
    fun http_499And599DefaultBranchKeepStatusAndMessage() {
        // 非标准状态码 499 / 599：同样落默认分支，不翻成已单列文案。
        val e499 = PhotoSolveProtocol.mapHttpError(
            499, """{"error":{"message":"client closed request"}}""", "豆包")
        assertTrue(e499.message!!.contains("HTTP 499：client closed request"))
        val e599 = PhotoSolveProtocol.mapHttpError(
            599, """{"error":{"message":"network connect timeout error"}}""", "DeepSeek")
        assertTrue(e599.message!!.contains("HTTP 599：network connect timeout error"))
        assertFalse(e599.message!!.contains("请求超时（60 秒"))
    }

    @Test
    fun http_402BodyMentioningEpAnd429BodyMentioningRetryAfterIgnored() {
        // 402 body 提到 ep- 接入点、429 body 提到 Retry-After：
        // 定性文案不变，不被 body 带偏到 404/其它分支。
        val e402 = PhotoSolveProtocol.mapHttpError(
            402, """{"error":{"message":"ep-mock-939 balance empty"}}""", "豆包")
        assertTrue(e402.message!!.contains("账户余额不足（接口返回 402）"))
        assertFalse(e402.message!!.contains("ep-mock-939"))
        val e429 = PhotoSolveProtocol.mapHttpError(
            429, """{"error":{"message":"Retry-After: 30"}}""", "DeepSeek")
        assertTrue(e429.message!!.contains("调用过于频繁被限流（接口返回 429）"))
        assertFalse(e429.message!!.contains("Retry-After"))
    }

    @Test
    fun http_404ProviderWithNelSuffixUsesGenericHint() {
        // 404 + provider "豆包<NEL>"：不是豆包，走通用模型提示、无 ep- 提示；
        // 与精确 "豆包" 文案不同。
        val generic = PhotoSolveProtocol.mapHttpError(404, null, "豆包\u0085")
        assertTrue(generic.message!!.contains("404"))
        assertFalse(generic.message!!.contains("ep-"))
        val doubao = PhotoSolveProtocol.mapHttpError(404, null, "豆包")
        assertTrue(doubao.message!!.contains("ep-"))
        assertNotEquals(generic.message, doubao.message)
    }

    @Test
    fun http_500NelOnlyMessageKeptButNbspOnlyFallsBack() {
        // 默认分支 message 只有 NEL（非空白）：原样保留进详情；
        // 只有 NBSP（空白）：回落为只剩状态码。
        val nel = PhotoSolveProtocol.mapHttpError(
            500, "{\"error\":{\"message\":\"\u0085\"}}", "DeepSeek")
        assertTrue(nel.message!!.contains("HTTP 500：\u0085。"))
        val nbsp = PhotoSolveProtocol.mapHttpError(
            500, "{\"error\":{\"message\":\"\u00A0\"}}", "豆包")
        assertTrue(nbsp.message!!.contains("接口返回异常：HTTP 500。"))
        assertFalse(nbsp.message!!.contains("HTTP 500："))
    }

    @Test
    fun http_negativeAnd999StatusFallToDefaultBranch() {
        // 异常调用把 -1 / 999 传入 mapHttpError：落默认分支拼状态码，
        // 不抛其它异常（与既有 200/0 互补，锁定现行为）。
        val eNeg = PhotoSolveProtocol.mapHttpError(-1, null, "DeepSeek")
        assertTrue(eNeg.message!!.contains("HTTP -1"))
        val e999 = PhotoSolveProtocol.mapHttpError(
            999, """{"error":{"message":"unknown status"}}""", "豆包")
        assertTrue(e999.message!!.contains("HTTP 999：unknown status"))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_bindAndNoRouteToHostAreNetwork() {
        // BindException / NoRouteToHostException：网络错误，详情原样保留。
        val bind = PhotoSolveProtocol.classifyIOException(
            BindException("address already in use"))
        assertTrue(bind.message!!.contains("网络连接失败"))
        assertTrue(bind.message!!.contains("address already in use"))
        val noRoute = PhotoSolveProtocol.classifyIOException(
            NoRouteToHostException("no route to host"))
        assertTrue(noRoute.message!!.contains("网络连接失败"))
        assertTrue(noRoute.message!!.contains("no route to host"))
        assertFalse(noRoute.message!!.contains("请求超时"))
    }

    @Test
    fun classify_protocolAndSslHandshakePlainAreNetwork() {
        // ProtocolException / SSLHandshakeException 普通 message：
        // 按网络错误处理（与既有 SSL 含 timed out 判超时相对照）。
        val proto = PhotoSolveProtocol.classifyIOException(
            ProtocolException("unexpected status line"))
        assertTrue(proto.message!!.contains("网络连接失败"))
        assertTrue(proto.message!!.contains("unexpected status line"))
        val ssl = PhotoSolveProtocol.classifyIOException(
            SSLHandshakeException("certificate verify failed"))
        assertTrue(ssl.message!!.contains("网络连接失败"))
        assertTrue(ssl.message!!.contains("certificate verify failed"))
        assertFalse(ssl.message!!.contains("请求超时"))
    }

    @Test
    fun classify_timedNelOutAndTimedNbspOutAreNotTimeout() {
        // "timed<NEL>out" / "timed<NBSP>out" 都不含 "timeout"/"timed out" 子串：
        // 按网络错误处理，详情原样保留。
        val nel = PhotoSolveProtocol.classifyIOException(IOException("timed\u0085out"))
        assertTrue(nel.message!!.contains("网络连接失败"))
        assertTrue(nel.message!!.contains("timed\u0085out"))
        val nbsp = PhotoSolveProtocol.classifyIOException(IOException("timed\u00A0out"))
        assertTrue(nbsp.message!!.contains("网络连接失败"))
        assertFalse(nbsp.message!!.contains("请求超时"))
    }

    @Test
    fun classify_nonNullNetworkMessageWithTimeoutCauseStaysNetwork() {
        // 本体 message 是普通网络错误、cause 里才有 timeout：
        // 分类只看本体 message，按网络错误处理（与 V938 null message 版互补）。
        val e = PhotoSolveProtocol.classifyIOException(
            IOException("connection reset", IOException("read timeout")))
        assertTrue(e.message!!.contains("网络连接失败"))
        assertTrue(e.message!!.contains("connection reset"))
        assertFalse(e.message!!.contains("请求超时"))
    }

    @Test
    fun classify_requestCancelledMessageIsNetworkNotTimeout() {
        // "request cancelled" / "call was canceled" 无 timeout 词：
        // 按网络错误处理，详情原样保留（与既有 deadline exceeded 互补）。
        val cancelled = PhotoSolveProtocol.classifyIOException(
            IOException("request cancelled by user"))
        assertTrue(cancelled.message!!.contains("网络连接失败"))
        assertTrue(cancelled.message!!.contains("request cancelled by user"))
        val canceled = PhotoSolveProtocol.classifyIOException(
            IOException("call was canceled"))
        assertTrue(canceled.message!!.contains("网络连接失败"))
        assertFalse(canceled.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_nelOnlyKeyNotTrimmedOcrGateAppliesDoubaoProceeds() {
        // NEL-only Key：trim 不去除、非空且非哨兵，按普通 Key 处理——
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包空 OCR 放行看图。
        assertTrue(expectError {
            simulateManualStart("\u0085", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\u0085", "", true, "", "豆包"))
    }

    @Test
    fun manualStart_nbspAndVerticalTabAroundSentinelTrimmedToMock() {
        // 哨兵两侧 NBSP/VT/FF：trim 后精确等于 TEST-MOCK，走模拟直通，
        // 且 model 空白回填在哨兵之前（DeepSeek 回填 deepseek-chat）。
        assertEquals("mock:deepseek-chat",
            simulateManualStart("\u00A0TEST-MOCK\u000B", "  ", true, "", "DeepSeek"))
        assertEquals("mock:ep-mock-939",
            simulateManualStart("\u000CTEST-MOCK\u00A0", "ep-mock-939", true, "", "豆包"))
    }

    @Test
    fun manualStart_nelOnlyModelNotReplacedByDefault() {
        // model 只有 NEL：trim 后非空，不回填默认值，原样作为 modelId 放行；
        // 与空白 model 回填默认形成对照。
        assertEquals("proceed:\u0085",
            simulateManualStart("sk-mock-939", "\u0085", true, "题干文字", "DeepSeek"))
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-939", "\u00A0\u000B", true, "题干文字", "DeepSeek"))
    }

    @Test
    fun manualStart_badBitmapBeatsNelProviderThenOcrGateApplies() {
        // provider "豆包<NEL>" 非豆包：坏图先于 OCR 门报错；
        // 图可读时空 OCR 被 OCR 门拦下，有 OCR 时 ep 模型原样放行。
        assertTrue(expectError {
            simulateManualStart("sk-mock-939", "ep-mock-939", false, "", "豆包\u0085")
        }.contains("读取照片失败"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-939", "ep-mock-939", true, "", "豆包\u0085")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-939",
            simulateManualStart("sk-mock-939", "ep-mock-939", true, "题干文字", "豆包\u0085"))
    }

    // ================= G. 立体几何七段结构（3） =================

    private fun dihedralJson(
        pitfallsPart: String =
            ""","pitfalls":["易错点1：钝角忘取负号","易错点2：平面角找错"]""",
        stepsPart: String =
            """"solution_steps":["第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。","第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。","第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。","第4步：二面角为钝角，正切取负。","第5步：故二面角钝角、正切 −√6/3。"]"""
    ): String =
        """{"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。","subject":"数学","analysis":"先找二面角的平面角，再在直角三角形中求正切，并判断钝角取负。",$stepsPart,"conclusion":"二面角钝角、正切 −√6/3。","score_points":["得分点1：找对平面角（2 分）","得分点2：算出 AE=√6/2（2 分）","得分点3：判断钝角取负（3 分）"]$pitfallsPart}"""

    @Test
    fun dihedral_envelopeWithReasoningContentExtraIgnoredExactConclusion() {
        // choices 信封 message 带 reasoning_content 额外字段：提取只取 content，
        // 立体几何七段完整，结论精确字符串含“二面角钝角、正切 −√6/3”（U+2212）。
        val content = dihedralJson()
        val escaped = content.replace("\\", "\\\\").replace("\"", "\\\"")
        val envelope = """{"choices":[{"message":{"role":"assistant",""" +
            """"reasoning_content":"先想平面角","content":"$escaped"},""" +
            """"finish_reason":"stop"}]}"""
        val extracted = PhotoSolveProtocol.extractModelContent(envelope)
        assertEquals(content, extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertTrue(r.isComplete())
        assertEquals(5, r.solutionSteps.size)
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }

    @Test
    fun dihedral_duplicatePitfallsKeyLastWinsExactConclusion() {
        // 立体几何 JSON 重复 pitfalls 键：后值覆盖前值，七段仍完整，
        // 结论精确字符串不受影响（减号 U+2212）。
        val json = dihedralJson(
            pitfallsPart = ""","pitfalls":["旧易错点"],""" +
                """"pitfalls":["易错点1：钝角忘取负号","易错点2：平面角找错"]""")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(listOf("易错点1：钝角忘取负号", "易错点2：平面角找错"), r.pitfalls)
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertEquals('\u2212', r.conclusion[r.conclusion.indexOf('√') - 1])
    }

    @Test
    fun dihedral_solutionStepsSingleStringCompleteExactConclusion() {
        // solution_steps 为单字符串（五步合写一段）：宽容收为 1 步，
        // 七段仍判完整，结论精确字符串含“二面角钝角、正切 −√6/3”（U+2212）。
        val json = dihedralJson(
            stepsPart = """"solution_steps":"第1步找平面角，第2步算 AE=√6/2，第3步 tan=√6/3，第4步钝角取负，故二面角钝角、正切 −√6/3。"""")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(1, r.solutionSteps.size)
        assertTrue(r.solutionSteps[0].contains("二面角钝角、正切 −√6/3"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
