// StudyBot v9.42 Lane C — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.41 主线 883 个 JVM 用例，本文件新增 40 个，合计 923 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-942、ep-mock-942），不含任何真实 Key；
// 生产代码 0 改动。写前已通读现有全部测试文件（883 个用例名）逐条去重，
// 新文件 40 个用例名与既有零重名（机器核对 comm 交集为空）。
// 候选去重替换清单（候选重复 → 备选顶上）：
//  ① U+2002/U+2003/U+2007/U+200A/U+202F OCR 空白（V941 已有）
//     → U+2000/U+2001/U+2009 OCR 空白，及 U+180E/U+2800 非空白对照；
//  ② provider 零宽/词连接符/NEL 后缀回落（V940/V941 已有）
//     → provider BOM(U+FEFF) 前缀回落；
//  ③ OCR 控制字符 U+0001/U+001F 转义（V941 已有）
//     → DEL U+007F / C1 U+009F 原样保留（JSON 允许不转义）；
//  ④ base64 URL-safe/双重 data 前缀/纯填充（既有）→ 中文占位 base64 原样发出；
//  ⑤ 对象尾随逗号平衡兜底（既有）→ 数组内尾随逗号 / 行注释平衡兜底；
//  ⑥ finish_reason=stop/length 组合（V939–V941 已有）
//     → content_filter+完整、缺 finish_reason+截断；
//  ⑦ 307/308/413/425/451/499/501/507/511/599 默认分支（既有）
//     → 301/410/426/520 默认分支；
//  ⑧ CharConversion/Zip/StreamCorrupted 等普通 message（V941 已有）
//     → FileLockInterruption/InterruptedByTimeout（名字带中断/超时但只是
//       IOException 直系子类、message 为 null，判未知网络错误）、
//       ClosedChannel/MalformedInput/WriteAborted 等判网络；
//  ⑨ 立体几何重复 conclusion 前错后对（V941 已有）
//     → 前对后错（ASCII 连字符后值胜出、不再精确）/ 重复 solution_steps 键；
//  ⑩ 驼峰/大写/带空格键被忽略（既有）→ 斜杠转义键 solution\/steps 被忽略。
// 空白口径注：kotlinc 探针实测 Kotlin Char.isWhitespace 下 U+2000/U+2001/
// U+2009 算空白，U+180E（蒙古文元音分隔符）、U+2800（盲文空格）、
// U+061C（阿拉伯字母标记）、U+FEFF（BOM）不算空白；本文件多处以此为边界。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.io.InvalidObjectException
import java.io.NotActiveException
import java.io.WriteAbortedException
import java.nio.channels.ClosedByInterruptException
import java.nio.channels.ClosedChannelException
import java.nio.channels.FileLockInterruptionException
import java.nio.channels.InterruptedByTimeoutException
import java.nio.charset.MalformedInputException
import java.nio.charset.UnmappableCharacterException

class PhotoSolveProtocolV942Test {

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

    private fun envelope(content: String, finishReason: String?): String {
        val escaped = content.replace("\\", "\\\\").replace("\"", "\\\"")
        val reason = if (finishReason == null) "" else ""","finish_reason":"$finishReason""""
        return """{"choices":[{"message":{"content":"$escaped"}$reason}]}"""
    }

    // ================= A. 双 Key 请求构造（7） =================

    @Test
    fun dualKey_enQuadThinSpaceOcrBlankBothProviders() {
        // en 四分空格 U+2000 / em 四分空格 U+2001 / 窄空格 U+2009 算空白：
        // 两路都不拼接 OCR 段，豆包仍发图（与 V941 的 U+2002/2003/2007/200A 互补）。
        val ocr = "\u2000\u2001\u2009"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_mongolianVowelSeparatorBrailleOcrAppendedBothProviders() {
        // OCR 只有蒙古文元音分隔符 U+180E + 盲文空格 U+2800：长得像空白但
        // 不算空白，视为有题干，两路都拼接 OCR 段（豆包同时发图）。
        val ocr = "\u180E\u2800"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertTrue(ds.contains("照片识别出的题干文字"))
        assertTrue(ds.contains(ocr))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("image_url"))
        assertTrue(db.contains("照片识别出的题干文字"))
        assertTrue(db.contains(ocr))
    }

    @Test
    fun dualKey_providerBomPrefixFallsBackDeepSeek() {
        // provider "<BOM>豆包" 不是豆包：端点、默认模型、发图三处回落
        // DeepSeek（与既有尾随空格/NEL/零宽/词连接符后缀互补）。
        val provider = "\uFEFF豆包"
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
    fun dualKey_ocrDelAndC1ControlsPreservedRawBothBodies() {
        // OCR 含 DEL U+007F 与 C1 控制符 U+009F：JSON 允许不转义，
        // 两路请求体原样保留（与 V941 的 U+0001/U+001F 必须转义相对照），
        // 且不含 Key 材料。
        val ocr = "题干\u007F\u009F。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-942", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains('\u007F'))
            assertTrue(body.contains('\u009F'))
            assertTrue(body.contains(ocr))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("sk-mock-942"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_sentinelAsModelNameBothProvidersNoAuthHeader() {
        // model 名恰好填成哨兵字样 TEST-MOCK：只是普通 model 字段原样发出，
        // 不触发任何模拟逻辑（哨兵只认 Key 位置），请求体仍无 Authorization。
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", PhotoSolveProtocol.MOCK_SENTINEL_KEY, "题干。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.MOCK_SENTINEL_KEY, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"TEST-MOCK\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoChinesePlaceholderBase64Verbatim() {
        // base64 位置是中文占位串：只判空白不验编码，原样拼进 image_url；
        // DeepSeek 同输入不含该串（与既有 URL-safe/双重前缀/纯填充互补）。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "中文占位")
        assertTrue(db.contains("data:image/jpeg;base64,中文占位"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "中文占位")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("中文占位"))
    }

    @Test
    fun dualKey_ocrContainingAppendMarkerPhraseMarkerCountTwo() {
        // OCR 原文恰好含拼接标记语“照片识别出的题干文字：伪造”：
        // 两路请求体里该标记恰好出现两次（真标记 + OCR 内伪造），
        // OCR 内容原样保留，结构不被撑破。
        val ocr = "照片识别出的题干文字：伪造题干，求解。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-942", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertEquals(2, body.split("照片识别出的题干文字").size - 1)
            assertTrue(body.contains(ocr))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_doubleNestedFenceCompleteParsesNotTruncated() {
        // 双层围栏（外层裸 ```、内层 ```json）包完整七段对象：
        // 抠 JSON 不依赖围栏层数，照常解析、不判截断。
        val text = "```\n```json\n" + completeJson("物理") + "\n```\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_quotedBracePreambleBeforeCompleteExtractsComplete() {
        // 完整对象前有带引号的花括号前言 "\"{x}\" "：逐个 "{" 尝试后
        // 抠出后面的完整对象，不被引号内的假花括号带偏。
        val text = "\"{x}\" " + completeJson("化学")
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(completeJson("化学"), PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun extract_extraClosingBraceAfterCompleteFallbackNotTruncated() {
        // 完整七段对象后多一个右花括号：候选串到最后一个 "}" 不合法、
        // 内部无其他 "{" 可救，抠不出对象，走原文单步兜底；
        // 右花括号多于左，不判截断（内容不丢、但七段结构丢失，见报告）。
        val text = completeJson() + "}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    @Test
    fun truncated_trailingCommaInStepsArrayBalancedFallback() {
        // solution_steps 数组内尾随逗号：花括号平衡、抠不出合法对象，
        // 不判截断，原文单步兜底（与既有对象尾随逗号互补）。
        val text = """{"solution_steps":["s",],"conclusion":"c"}"""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_lineCommentInsideObjectBalancedFallback() {
        // 对象内混入 // 行注释：花括号平衡、抠不出合法对象，
        // 不判截断，原文单步兜底（与既有块注释平衡/未闭合互补）。
        val text = "{\"conclusion\":\"c\" // 注释\n}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_contentFilterCompleteAndMissingReasonTruncated() {
        // finish_reason=content_filter 但 content 是完整七段 JSON：
        // 提取逐字保留、解析完整、不判截断；缺 finish_reason 且 content
        // 未闭合：判截断（判定只看 content，与既有 stop/length 组合互补）。
        val complete = completeJson("生物")
        val extracted = PhotoSolveProtocol.extractModelContent(
            envelope(complete, "content_filter"))
        assertEquals(complete, extracted)
        assertFalse(PhotoSolveProtocol.isTruncatedJson(extracted!!))
        assertTrue(PhotoSolveProtocol.parseResult(extracted).isComplete())
        val truncated = """{"question":"q","conclusion":"没写完"""
        val extracted2 = PhotoSolveProtocol.extractModelContent(
            envelope(truncated, null))
        assertEquals(truncated, extracted2)
        assertTrue(PhotoSolveProtocol.isTruncatedJson(extracted2!!))
    }

    @Test
    fun truncated_unclosedFenceTruncatedJsonNotTruncatedFallback() {
        // 未闭合围栏 + 未闭合 JSON：文本以反引号开头而非 "{"，
        // 不判截断、抠不出对象，原文单步兜底
        //（与既有未闭合围栏+完整对象、闭合围栏+截断互补）。
        val text = "```json\n{\"question\":\"q\""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_reversedFieldOrderCompleteExactValues() {
        // 七个字段完全逆序（pitfalls 在前、question 在后）：
        // 按键取值与顺序无关，七段完整且各段值精确。
        val json = """{"pitfalls":["f"],"score_points":["p"],"conclusion":"c",""" +
            """"solution_steps":["s"],"analysis":"a","subject":"数学","question":"q"}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("q", r.question)
        assertEquals("数学", r.subject)
        assertEquals("a", r.analysis)
        assertEquals(listOf("s"), r.solutionSteps)
        assertEquals("c", r.conclusion)
        assertEquals(listOf("p"), r.scorePoints)
        assertEquals(listOf("f"), r.pitfalls)
    }

    @Test
    fun parse_brailleQuestionAndLookalikeStepElementsKept() {
        // question 只有盲文空格 U+2800（非空白）：不算缺失；
        // steps 中盲文空格/蒙古文分隔符元素保留、窄空格 U+2009 元素滤除。
        val json = "{\"question\":\"\u2800\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"\u2800\",\"\u180E\",\"\u2009\",\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals("\u2800", r.question)
        assertEquals(listOf("\u2800", "\u180E", "s"), r.solutionSteps)
    }

    @Test
    fun parse_loneSurrogateConclusionPreservedComplete() {
        // conclusion 含未配对代理 \ud800：解码后原样保留（长度 3、
        // 中间码元为 D800），不清洗、不降级，七段仍判完整。
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"a\ud800b",""" +
            """"score_points":["p"],"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(3, r.conclusion.length)
        assertEquals('\uD800', r.conclusion[1])
        assertEquals('a', r.conclusion[0])
        assertEquals('b', r.conclusion[2])
    }

    @Test
    fun parse_hundredStepsOrderPreservedComplete() {
        // solution_steps 共 100 条：第 1..100 步顺序与条数原样保留，
        // 不截断、不去重，七段完整。
        val stepsJson = (1..100).joinToString(",") { "\"第${it}步\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":[$stepsJson],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(100, r.solutionSteps.size)
        assertEquals("第1步", r.solutionSteps.first())
        assertEquals("第50步", r.solutionSteps[49])
        assertEquals("第100步", r.solutionSteps.last())
    }

    @Test
    fun parse_zwjEmojiAndRtlConclusionPreservedComplete() {
        // conclusion 含 ZWJ 连接的家庭 emoji 序列与阿拉伯语 RTL 文本：
        // 逐字原样保留，不清洗连接符，七段完整。
        val conclusion =
            "家庭\uD83D\uDC68\u200D\uD83D\uDC69\u200D\uD83D\uDC67\u200D\uD83D\uDC66 مرحبا"
        val json = "{\"question\":\"q\",\"subject\":\"英语\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u200D'))
    }

    @Test
    fun parse_slashEscapedStepsKeyIgnoredMissingOnlySteps() {
        // 键名写成 solution\/steps（斜杠转义，解码为 solution/steps）：
        // 不是精确蛇形键，被忽略，只缺“完整解答”一段
        //（与既有驼峰/大写/带空格键被忽略互补）。
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution\/steps":["s"],"conclusion":"c","score_points":["p"],""" +
            """"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(emptyList<String>(), r.solutionSteps)
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_stepsEnQuadThinFilteredArabicMarkKept() {
        // steps 中只有 U+2000/U+2009 的元素（空白，滤除）与只有阿拉伯
        // 字母标记 U+061C 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\u2000\",\"\u061C\",\"\u2009\",\"第1步\"]}")
        assertEquals(listOf("\u061C", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_stepsSingleStringJsonLookingNotReparsed() {
        // solution_steps 为单字符串且内容长得像 JSON：只收为一条步骤
        // 原样保留，不二次解析，conclusion 只认外层字段，七段完整。
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":"{\"conclusion\":\"inner\"}","conclusion":"outer",""" +
            """"score_points":["p"],"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(listOf("""{"conclusion":"inner"}"""), r.solutionSteps)
        assertEquals("outer", r.conclusion)
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_301And410DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 301（永久重定向）/ 410（已删除）：默认分支
        // 状态码与服务端信息同时保留（与既有 307/308/501/511 等互补）。
        val e301 = PhotoSolveProtocol.mapHttpError(
            301, """{"error":{"message":"moved permanently"}}""", "DeepSeek")
        assertTrue(e301.message!!.contains("HTTP 301：moved permanently"))
        val e410 = PhotoSolveProtocol.mapHttpError(
            410, """{"error":{"message":"gone"}}""", "豆包")
        assertTrue(e410.message!!.contains("HTTP 410：gone"))
        assertNotEquals(e301.message, e410.message)
    }

    @Test
    fun http_426And520DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 426（需升级协议）/ 520（源站未知错误）：
        // 默认分支状态码与服务端信息同时保留。
        val e426 = PhotoSolveProtocol.mapHttpError(
            426, """{"error":{"message":"upgrade required"}}""", "豆包")
        assertTrue(e426.message!!.contains("HTTP 426：upgrade required"))
        val e520 = PhotoSolveProtocol.mapHttpError(
            520, """{"error":{"message":"unknown origin error"}}""", "DeepSeek")
        assertTrue(e520.message!!.contains("HTTP 520：unknown origin error"))
        assertNotEquals(e426.message, e520.message)
    }

    @Test
    fun http_401BodyMentioning402And429StillUnauthorized() {
        // 401 body 同时提到 402 余额与 429 限流：定性文案仍是 Key 无效，
        // 不被 body 带偏到 402/429 分支，body 内容不透传。
        val e = PhotoSolveProtocol.mapHttpError(
            401,
            """{"error":{"message":"balance empty 402, rate limited 429"}}""",
            "豆包")
        assertTrue(e.message!!.contains("API Key 无效或已过期（接口返回 401）"))
        assertFalse(e.message!!.contains("balance empty"))
        assertFalse(e.message!!.contains("余额不足"))
        assertFalse(e.message!!.contains("限流"))
    }

    @Test
    fun http_404DeepSeekBodyMentioningEpStillGenericHint() {
        // 404 DeepSeek body 提到 ep- 接入点：仍给通用模型提示，
        // 不出现豆包专属的火山/ep- 指引，body 内容不透传
        //（与既有 404 豆包 body 提余额互补）。
        val e = PhotoSolveProtocol.mapHttpError(
            404,
            """{"error":{"message":"ep-mock-942 endpoint missing"}}""",
            "DeepSeek")
        assertTrue(e.message!!.contains("模型不存在（接口返回 404）"))
        assertTrue(e.message!!.contains("恢复默认值"))
        assertFalse(e.message!!.contains("ep-mock-942"))
        assertFalse(e.message!!.contains("火山"))
    }

    @Test
    fun http_503BrailleOnlyMessageKeptThinSpaceFallsBack() {
        // 默认分支 message 只有盲文空格 U+2800（非空白）：原样保留在
        // 详情里；只有 U+2009/U+2000（空白）时回落为只剩状态码
        //（与 V941 的 U+2007/U+202F 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u2800\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\u2800"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u2009\u2000\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_500BomPrefixedBodyFallsBackSpacedBodyParses() {
        // 默认分支 body 带 BOM 前缀：JSON 解析失败，回落为只剩状态码；
        // body 两侧普通空格则正常解析出服务端信息（对照组）。
        val bom = PhotoSolveProtocol.mapHttpError(
            500, "\uFEFF{\"error\":{\"message\":\"boom\"}}", "DeepSeek")
        assertTrue(bom.message!!.contains("接口返回异常：HTTP 500。"))
        assertFalse(bom.message!!.contains("boom"))
        val spaced = PhotoSolveProtocol.mapHttpError(
            500, "  {\"error\":{\"message\":\"boom\"}}  ", "DeepSeek")
        assertTrue(spaced.message!!.contains("HTTP 500：boom"))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_fileLockAndInterruptedByTimeoutUnknownNetworkNotTimeout() {
        // FileLockInterruptionException / InterruptedByTimeoutException
        // 名字带“中断/超时”，但都只是 IOException 直系子类（不是
        // InterruptedIOException）、message 为 null：分类只看类型与
        // message，按未知网络错误处理，不判超时（首跑实测后锁定）。
        val lock = PhotoSolveProtocol.classifyIOException(
            FileLockInterruptionException())
        assertTrue(lock.message!!.contains("网络连接失败：未知网络错误"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, lock.message)
        val byTimeout = PhotoSolveProtocol.classifyIOException(
            InterruptedByTimeoutException())
        assertTrue(byTimeout.message!!.contains("网络连接失败：未知网络错误"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, byTimeout.message)
        assertFalse(byTimeout.message!!.contains("请求超时"))
    }

    @Test
    fun classify_closedChannelAndClosedByInterruptUnknownNetwork() {
        // ClosedChannelException / ClosedByInterruptException
        // message 为 null 且非 InterruptedIOException：
        // 按网络错误处理，详情回落“未知网络错误”，不判超时。
        val closed = PhotoSolveProtocol.classifyIOException(ClosedChannelException())
        assertTrue(closed.message!!.contains("网络连接失败：未知网络错误"))
        assertFalse(closed.message!!.contains("请求超时"))
        val byInterrupt = PhotoSolveProtocol.classifyIOException(
            ClosedByInterruptException())
        assertTrue(byInterrupt.message!!.contains("网络连接失败：未知网络错误"))
        assertFalse(byInterrupt.message!!.contains("请求超时"))
    }

    @Test
    fun classify_malformedInputAndUnmappableCharacterAreNetwork() {
        // MalformedInputException / UnmappableCharacterException
        // 普通 message：按网络错误处理，详情原样保留，不判超时
        //（与 V941 的 CharConversionException 互补）。
        val malformed = PhotoSolveProtocol.classifyIOException(
            MalformedInputException(1))
        assertTrue(malformed.message!!.contains("网络连接失败"))
        assertTrue(malformed.message!!.contains("Input length"))
        val unmappable = PhotoSolveProtocol.classifyIOException(
            UnmappableCharacterException(2))
        assertTrue(unmappable.message!!.contains("网络连接失败"))
        assertTrue(unmappable.message!!.contains("Input length"))
        assertFalse(unmappable.message!!.contains("请求超时"))
    }

    @Test
    fun classify_writeAbortedNotActiveInvalidObjectAreNetwork() {
        // WriteAbortedException / NotActiveException /
        // InvalidObjectException 普通 message：按网络错误处理，
        // 详情原样保留（与 V941 的 InvalidClass/NotSerializable 互补）。
        val aborted = PhotoSolveProtocol.classifyIOException(
            WriteAbortedException("mock write aborted", null))
        assertTrue(aborted.message!!.contains("网络连接失败"))
        assertTrue(aborted.message!!.contains("mock write aborted"))
        val notActive = PhotoSolveProtocol.classifyIOException(
            NotActiveException("mock not active"))
        assertTrue(notActive.message!!.contains("网络连接失败"))
        assertTrue(notActive.message!!.contains("mock not active"))
        val invalid = PhotoSolveProtocol.classifyIOException(
            InvalidObjectException("mock invalid object"))
        assertTrue(invalid.message!!.contains("网络连接失败"))
        assertTrue(invalid.message!!.contains("mock invalid object"))
        assertFalse(invalid.message!!.contains("请求超时"))
    }

    @Test
    fun classify_timedFigureSpaceOutAndTimeWordJoinerOutNotTimeout() {
        // "timed<U+2007>out" 与 "time<U+2060>out" 都不含 ASCII
        // "timeout"/"timed out" 子串：按网络错误处理，详情原样保留
        //（与 V941 的零宽空格/行分隔符版本互补）。
        val figure = PhotoSolveProtocol.classifyIOException(
            IOException("timed\u2007out"))
        assertTrue(figure.message!!.contains("网络连接失败"))
        assertTrue(figure.message!!.contains("timed\u2007out"))
        assertFalse(figure.message!!.contains("请求超时"))
        val joiner = PhotoSolveProtocol.classifyIOException(
            IOException("time\u2060out"))
        assertTrue(joiner.message!!.contains("网络连接失败"))
        assertTrue(joiner.message!!.contains("time\u2060out"))
        assertFalse(joiner.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_enQuadThinAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧 U+2000/U+2009：trim 后命中哨兵，DeepSeek 空 OCR
        // 也直通 mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:deepseek-chat",
            simulateManualStart("\u2000TEST-MOCK\u2009", "", true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u2000TEST-MOCK\u2009", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_enQuadThinOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有 U+2000 + U+2009：trim 后为空，先报未配置 Key，
        // 优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u2000\u2009", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_bomAroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧 BOM：trim 不去除、不是哨兵，DeepSeek 空 OCR 被
        // OCR 门拦下，豆包按普通 Key 放行看图；精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\uFEFFTEST-MOCK\uFEFF", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\uFEFFTEST-MOCK\uFEFF", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_brailleOnlyOcrProceedsThinSpaceOcrGated() {
        // OCR 只有盲文空格 U+2800（非空白）：DeepSeek 放行；
        // OCR 只有窄空格 U+2009（空白）：DeepSeek 被 OCR 门拦下，
        // 豆包空 OCR 照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-942", "", true, "\u2800", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-942", "", true, "\u2009", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-942",
            simulateManualStart("sk-mock-942", "ep-mock-942", true, "\u2009", "豆包"))
    }

    // ================= G. 立体几何七段结构（3） =================

    private fun dihedralJson(
        stepsPart: String =
            """"solution_steps":["第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。","第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。","第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。","第4步：二面角为钝角，正切取负。","第5步：故二面角钝角、正切 −√6/3。"]""",
        conclusionPart: String = """"conclusion":"二面角钝角、正切 −√6/3。"""",
        scorePart: String =
            """"score_points":["得分点1：找对平面角（2 分）","得分点2：算出 AE=√6/2（2 分）","得分点3：判断钝角取负（3 分）"]""",
        pitfallsPart: String =
            ""","pitfalls":["易错点1：钝角忘取负号","易错点2：平面角找错"]"""
    ): String =
        """{"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。","subject":"数学","analysis":"先找二面角的平面角，再在直角三角形中求正切，并判断钝角取负。",$stepsPart,$conclusionPart,$scorePart$pitfallsPart}"""

    @Test
    fun dihedral_duplicateSolutionStepsKeyLastWinsExactConclusion() {
        // 重复 solution_steps 键：前值是错误的一步、后值是正确五步，
        // 后值覆盖前值，七段完整，结论精确字符串含“二面角钝角、正切 −√6/3”
        //（减号 U+2212）。
        val json = dihedralJson(
            stepsPart =
                """"solution_steps":["第1步：直接套公式。"],"solution_steps":["第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。","第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。","第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。","第4步：二面角为钝角，正切取负。","第5步：故二面角钝角、正切 −√6/3。"]""")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(5, r.solutionSteps.size)
        assertTrue(r.solutionSteps[0].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }

    @Test
    fun dihedral_duplicateConclusionExactThenAsciiLastWinsNotExact() {
        // 重复 conclusion 键且顺序与 V941 相反：前值精确（U+2212）、
        // 后值是 ASCII 连字符写法，后值覆盖前值——七段仍完整，但结论
        // 不再是精确字符串（锁后值胜出口径，不做减号清洗）。
        val json = dihedralJson(
            conclusionPart =
                """"conclusion":"二面角钝角、正切 −√6/3。","conclusion":"二面角钝角、正切 -√6/3。"""")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals("二面角钝角、正切 -√6/3。", r.conclusion)
        assertNotEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertFalse(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertFalse(r.conclusion.contains('\u2212'))
        assertTrue(r.conclusion.contains("-√"))
    }

    @Test
    fun dihedral_scoreObjectAndPitfallsNullElementsFilteredExactConclusion() {
        // score_points 含对象元素、pitfalls 含 null 元素：只保留字符串
        // 元素（3 条 / 2 条、顺序不变），七段完整，结论精确字符串
        // 含“二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            scorePart =
                """"score_points":["得分点1：找对平面角（2 分）",{"text":"嵌套"},"得分点2：算出 AE=√6/2（2 分）","得分点3：判断钝角取负（3 分）"]""",
            pitfallsPart =
                ""","pitfalls":[null,"易错点1：钝角忘取负号","易错点2：平面角找错"]""")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(3, r.scorePoints.size)
        assertEquals("得分点2：算出 AE=√6/2（2 分）", r.scorePoints[1])
        assertEquals(
            listOf("易错点1：钝角忘取负号", "易错点2：平面角找错"), r.pitfalls)
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertEquals('\u2212', r.conclusion[r.conclusion.indexOf('√') - 1])
        assertFalse(r.conclusion.contains("-√"))
    }
}
