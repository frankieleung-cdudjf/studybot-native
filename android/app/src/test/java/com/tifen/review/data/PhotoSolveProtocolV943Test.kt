// StudyBot v9.43 Lane C — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.42 主线 923 个 JVM 用例，本文件新增 40 个，合计 963 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-943、ep-mock-943），不含任何真实 Key；
// 生产代码 0 改动。写前已通读现有全部测试文件（923 个用例名）逐条去重，
// 新文件 40 个用例名与既有零重名（机器核对 comm 交集为空）。
// 候选去重替换清单（候选重复 → 备选顶上）：
//  ① U+2000/U+2001/U+2009、U+2002/U+2003/U+2007/U+200A OCR 空白（V941/V942 已有）
//     → U+2004/U+2005/U+2006/U+2008 OCR 空白，及 U+3164/U+FFA0 非空白对照；
//  ② provider BOM 前缀/零宽/词连接符/NEL 后缀回落（既有）
//     → provider 韩文填充符 U+3164 后缀回落；
//  ③ base64 中文占位/URL-safe/双重前缀/纯填充（既有）
//     → base64 含引号与反斜杠时 JSON 转义、纯 U+2004 空白退化纯文字；
//  ④ 双层围栏/引号花括号前言/完整对象后多右花括号（V942 已有）
//     → 围栏语言标签带 U+3164、双层数组包裹、完整对象前多右花括号；
//  ⑤ finish_reason content_filter/缺失组合（V942 已有）
//     → 信封重复 choices 键后值胜出、content 带 BOM 前缀仍解析；
//  ⑥ 301/410/426/520、307/308/413/425/451/499/501/507/511/599 默认分支（既有）
//     → 302/304/405/409/415/431/444/505 默认分支；
//  ⑦ FileLockInterruption/ClosedChannel/MalformedInput 等（V942 已有）
//     → Jar/SSLPeerUnverified/NoSuchFile/AccessDenied/AsynchronousClose/
//       SSLKey/SSLProtocol/DirectoryNotEmpty/FileAlreadyExists 等判网络；
//  ⑧ 立体几何重复 solution_steps/conclusion 键（V941/V942 已有）
//     → 重复 subject+analysis 键、重复 score_points+pitfalls 键后值胜出；
//  ⑨ 斜杠转义键 solution\/steps 被忽略（V942 已有）
//     → \u0073ubject / \u0063onclusion 转义键解码后被认领；
//  ⑩ 盲文空格/窄空格守卫组合（V942 已有）
//     → U+2004/U+2008 空白与 U+3164 非空白守卫组合。
// 空白口径注：kotlinc 探针实测 Kotlin Char.isWhitespace 下 U+2004/U+2005/
// U+2006/U+2008 算空白且 trim 去除，U+3164（韩文填充符）、U+FFA0（半角
// 韩文填充符）、U+2063/U+2064（不可见分隔符/加号）不算空白、trim 不去除；
// 本文件多处以此为边界。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.nio.channels.AsynchronousCloseException
import java.nio.file.DirectoryNotEmptyException
import java.nio.file.FileAlreadyExistsException
import java.nio.file.AccessDeniedException
import java.nio.file.NoSuchFileException
import java.util.jar.JarException
import javax.net.ssl.SSLKeyException
import javax.net.ssl.SSLPeerUnverifiedException
import javax.net.ssl.SSLProtocolException

class PhotoSolveProtocolV943Test {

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

    private fun envelope(content: String): String {
        val escaped = content.replace("\\", "\\\\").replace("\"", "\\\"")
        return """{"choices":[{"message":{"content":"$escaped"}}]}"""
    }

    // ================= A. 双 Key 请求构造（7） =================

    @Test
    fun dualKey_threeFourSixPerEmPunctuationSpaceOcrBlankBothProviders() {
        // 三分/四分/六分空格 U+2004/U+2005/U+2006 与标点空格 U+2008
        // 算空白：两路都不拼接 OCR 段，豆包仍发图
        //（与 V941/V942 的 U+2000–U+2003/U+2007/U+2009/U+200A 互补）。
        val ocr = "\u2004\u2005\u2006\u2008"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_hangulFillerOcrAppendedBothProviders() {
        // OCR 只有韩文填充符 U+3164 + 半角韩文填充符 U+FFA0：长得像
        // 空格但不算空白，视为有题干，两路都拼接 OCR 段（豆包同时发图）。
        val ocr = "\u3164\uFFA0"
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
    fun dualKey_providerHangulFillerSuffixFallsBackDeepSeek() {
        // provider "豆包<U+3164>" 不是豆包：端点、默认模型、发图三处
        // 回落 DeepSeek（与既有 BOM 前缀/零宽/词连接符/NEL 后缀互补）。
        val provider = "豆包\u3164"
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
    fun dualKey_doubaoBlankSpaceBase64DegradesHangulFillerBase64Sends() {
        // 豆包 base64 只有 U+2004/U+2008（空白）：退化为纯文字、不发图；
        // base64 只有韩文填充符 U+3164（非空白）：只判空白不验编码，
        // 原样拼进 image_url 发出；DeepSeek 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u2004\u2008")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u3164")
        assertTrue(filler.contains("data:image/jpeg;base64,\u3164"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\u3164")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u3164"))
    }

    @Test
    fun dualKey_modelWithInvisibleSeparatorPreservedBothProvidersNoAuth() {
        // model 名含不可见分隔符 U+2063：只是普通 model 字段原样发出，
        // 两路请求体均不含 Authorization/Bearer（Key 只走请求头）。
        val model = "ep-mock-943\u2063x"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "题干。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-943"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrInvisibleSeparatorAndPlusPreservedBothBodies() {
        // OCR 含不可见分隔符 U+2063 与不可见加号 U+2064：非空白、
        // 不清洗，两路请求体原样保留并拼接 OCR 段。
        val ocr = "题干\u2063\u2064求解。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-943", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u2063'))
            assertTrue(body.contains('\u2064'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoBase64QuoteBackslashEscapedInImageUrl() {
        // base64 含引号与反斜杠：拼进 image_url 时按 JSON 规则转义
        // （\" 与 \\），请求体结构不被撑破；DeepSeek 不含该串。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "QU\"JD\\")
        assertTrue(db.contains("data:image/jpeg;base64,QU\\\"JD\\\\"))
        assertFalse(db.contains("data:image/jpeg;base64,QU\"JD\\"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QU\"JD\\")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("QU"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_languageTagWithHangulFillerParsesComplete() {
        // 围栏语言标签写成 json<U+3164>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断。
        val text = "```json\u3164\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_doubleArrayWrappedCompleteExtractsObject() {
        // 完整七段对象被双层数组 [[...]] 包裹：逐个 "{" 尝试后抠出
        // 内层对象，解析完整；文本以 "[" 开头，不判截断
        //（与既有单层数组包裹互补）。
        val complete = completeJson("化学")
        val text = "[[$complete]]"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun extract_leadingClosingBraceBeforeCompleteExtractsComplete() {
        // 完整七段对象前多一个右花括号：抠取从对象自身的 "{" 起算，
        // 仍抠出完整对象、解析完整，不判截断
        //（与 V942 完整对象后多右花括号丢结构相对照）。
        val complete = completeJson("生物")
        val text = "}" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun truncated_endingWithLoneBackslashInsideStringIsTruncated() {
        // 文本在字符串内以单个反斜杠结尾（转义未写完）：左花括号多于
        // 右花括号且抠不出合法对象，判截断，原文单步兜底不丢内容。
        val text = "{\"conclusion\":\"abc\\"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_equalsSignSeparatorsBalancedFallback() {
        // 键值之间用等号分隔（{"conclusion"="c"}）：花括号平衡、
        // 抠不出合法对象，不判截断，原文单步兜底
        //（与既有分号分隔/单引号平衡兜底互补）。
        val text = """{"conclusion"="c","subject"="数学"}"""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_duplicateChoicesKeyLastWinsComplete() {
        // 信封重复 choices 键：前值 content 是普通文本、后值是完整
        // 七段 JSON，后值覆盖前值，提取与解析都以后值为准。
        val complete = completeJson("英语")
        val escaped = complete.replace("\\", "\\\\").replace("\"", "\\\"")
        val body = """{"choices":[{"message":{"content":"first"}}],""" +
            """"choices":[{"message":{"content":"$escaped"}}]}"""
        val extracted = PhotoSolveProtocol.extractModelContent(body)
        assertEquals(complete, extracted)
        assertFalse(PhotoSolveProtocol.isTruncatedJson(extracted!!))
        val r = PhotoSolveProtocol.parseResult(extracted)
        assertTrue(r.isComplete())
        assertEquals("英语", r.subject)
    }

    @Test
    fun envelope_bomPrefixedContentPreservedThenParsesComplete() {
        // content 带 BOM 前缀再跟完整七段 JSON：提取逐字保留 BOM，
        // 解析时抠出后面的完整对象，七段完整；文本不以 "{" 开头，
        // 不判截断。
        val complete = completeJson()
        val extracted = PhotoSolveProtocol.extractModelContent(
            envelope("\uFEFF" + complete))
        assertEquals("\uFEFF" + complete, extracted)
        assertFalse(PhotoSolveProtocol.isTruncatedJson(extracted!!))
        val r = PhotoSolveProtocol.parseResult(extracted)
        assertTrue(r.isComplete())
        assertEquals("c", r.conclusion)
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_stepsPerEmPunctuationFilteredHangulFillerKept() {
        // steps 中只有 U+2004/U+2008 的元素（空白，滤除）与只有韩文
        // 填充符 U+3164 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\u2004\",\"\u3164\",\"\u2008\",\"第1步\"]}")
        assertEquals(listOf("\u3164", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_hangulFillerQuestionKeptPerEmSubjectMissingOnly() {
        // question 只有韩文填充符 U+3164（非空白）：不算缺失、原样
        // 保留；subject 只有 U+2004（空白）：只缺“学科”一段。
        val json = "{\"question\":\"\u3164\",\"subject\":\"\u2004\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\u3164", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_invisibleSeparatorPlusConclusionPreservedComplete() {
        // conclusion 含不可见分隔符 U+2063 与不可见加号 U+2064：
        // 逐字原样保留，不清洗，七段完整。
        val conclusion = "答案\u2063是\u20642。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u2063'))
        assertTrue(r.conclusion.contains('\u2064'))
    }

    @Test
    fun parse_unknownNestedExtraFieldIgnoredComplete() {
        // 未知字段的值是深层嵌套对象/数组混合结构：整体忽略，
        // 七段完整且各段值不受影响。
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c","score_points":["p"],""" +
            """"pitfalls":["f"],"extra":{"deep":[{"x":1},{"y":[true,null]}]}}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_scoreHalfwidthFillerKeptPitfallsHangulFillerKept() {
        // score_points 中半角韩文填充符 U+FFA0 元素保留、U+2005
        // 元素滤除；pitfalls 中 U+3164 元素保留、U+2006 元素滤除。
        val json = "{\"score_points\":[\"\u2005\",\"\uFFA0\",\"p\"]," +
            "\"pitfalls\":[\"\u2006\",\"\u3164\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\uFFA0", "p"), r.scorePoints)
        assertEquals(listOf("\u3164", "f"), r.pitfalls)
    }

    @Test
    fun parse_tenThousandCharStepPreservedComplete() {
        // solution_steps 单条长达 10000 字：原样保留不截断，
        // 七段完整（与既有约 5000 字长题干互补）。
        val longStep = "步".repeat(10000)
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["$longStep"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(1, r.solutionSteps.size)
        assertEquals(10000, r.solutionSteps[0].length)
        assertEquals(longStep, r.solutionSteps[0])
    }

    @Test
    fun parse_unicodeEscapedSubjectConclusionKeysDecode() {
        // 键名写成 \u0073ubject / \u0063onclusion：解码后正是精确
        // 蛇形键，被认领，七段完整
        //（与既有 \u0071uestion / solution\u005fsteps 互补，
        // 与 V942 斜杠转义键被忽略相对照）。
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":["f"]}"""
            .replace("\"subject\"", "\"\\u0073ubject\"")
            .replace("\"conclusion\"", "\"\\u0063onclusion\"")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals("数学", r.subject)
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_slashBackspaceFormFeedEscapesDecodeInConclusion() {
        // conclusion 含 \/、\b、\f 转义：分别解码为 /、退格 U+0008、
        // 换页 U+000C，逐字保留，七段完整。
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"a\/b\bc\fd",""" +
            """"score_points":["p"],"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals("a/b\u0008c\u000Cd", r.conclusion)
        assertEquals(7, r.conclusion.length)
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_302And304DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 302（临时重定向）/ 304（未修改）：默认分支
        // 状态码与服务端信息同时保留（与既有 301/307/308/410 等互补）。
        val e302 = PhotoSolveProtocol.mapHttpError(
            302, """{"error":{"message":"found elsewhere"}}""", "DeepSeek")
        assertTrue(e302.message!!.contains("HTTP 302：found elsewhere"))
        val e304 = PhotoSolveProtocol.mapHttpError(
            304, """{"error":{"message":"not modified"}}""", "豆包")
        assertTrue(e304.message!!.contains("HTTP 304：not modified"))
        assertNotEquals(e302.message, e304.message)
    }

    @Test
    fun http_405And409DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 405（方法不允许）/ 409（冲突）：默认分支
        // 状态码与服务端信息同时保留。
        val e405 = PhotoSolveProtocol.mapHttpError(
            405, """{"error":{"message":"method not allowed"}}""", "豆包")
        assertTrue(e405.message!!.contains("HTTP 405：method not allowed"))
        val e409 = PhotoSolveProtocol.mapHttpError(
            409, """{"error":{"message":"conflict"}}""", "DeepSeek")
        assertTrue(e409.message!!.contains("HTTP 409：conflict"))
        assertNotEquals(e405.message, e409.message)
    }

    @Test
    fun http_415And431DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 415（不支持的媒体类型）/ 431（请求头过大）：
        // 默认分支状态码与服务端信息同时保留。
        val e415 = PhotoSolveProtocol.mapHttpError(
            415, """{"error":{"message":"unsupported media type"}}""", "DeepSeek")
        assertTrue(e415.message!!.contains("HTTP 415：unsupported media type"))
        val e431 = PhotoSolveProtocol.mapHttpError(
            431, """{"error":{"message":"headers too large"}}""", "豆包")
        assertTrue(e431.message!!.contains("HTTP 431：headers too large"))
        assertNotEquals(e415.message, e431.message)
    }

    @Test
    fun http_444And505DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 444（无响应关闭）/ 505（HTTP 版本不支持）：
        // 默认分支状态码与服务端信息同时保留。
        val e444 = PhotoSolveProtocol.mapHttpError(
            444, """{"error":{"message":"connection closed"}}""", "豆包")
        assertTrue(e444.message!!.contains("HTTP 444：connection closed"))
        val e505 = PhotoSolveProtocol.mapHttpError(
            505, """{"error":{"message":"http version not supported"}}""", "DeepSeek")
        assertTrue(e505.message!!.contains("HTTP 505：http version not supported"))
        assertNotEquals(e444.message, e505.message)
    }

    @Test
    fun http_503HangulFillerOnlyMessageKeptPerEmFallsBack() {
        // 默认分支 message 只有韩文填充符 U+3164（非空白）：原样
        // 保留在详情里；只有 U+2004（空白）时回落为只剩状态码
        //（与 V942 盲文空格保留/窄空格回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u3164\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\u3164"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u2004\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503TopLevelStringAndNumberBodyFallBackStatusOnly() {
        // 默认分支 body 是顶层 JSON 字符串 / 顶层数字（不是对象）：
        // 取 error.message 失败，回落为只剩状态码，body 内容不透传
        //（与既有顶层数组 body、error 为字符串互补）。
        val strBody = PhotoSolveProtocol.mapHttpError(
            503, "\"boom\"", "DeepSeek")
        assertTrue(strBody.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(strBody.message!!.contains("boom"))
        val numBody = PhotoSolveProtocol.mapHttpError(
            503, "503", "豆包")
        assertTrue(numBody.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(numBody.message!!.contains("HTTP 503："))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_jarAndSslPeerUnverifiedPlainAreNetwork() {
        // JarException / SSLPeerUnverifiedException 普通 message：
        // 按网络错误处理，详情原样保留，不判超时
        //（与既有 Zip/SSL/SSLHandshake 互补）。
        val jar = PhotoSolveProtocol.classifyIOException(
            JarException("mock jar entry missing"))
        assertTrue(jar.message!!.contains("网络连接失败"))
        assertTrue(jar.message!!.contains("mock jar entry missing"))
        val peer = PhotoSolveProtocol.classifyIOException(
            SSLPeerUnverifiedException("mock peer not verified"))
        assertTrue(peer.message!!.contains("网络连接失败"))
        assertTrue(peer.message!!.contains("mock peer not verified"))
        assertFalse(peer.message!!.contains("请求超时"))
    }

    @Test
    fun classify_noSuchFileAndAccessDeniedAreNetworkWithDetail() {
        // NoSuchFileException / AccessDeniedException（文件系统类
        // IOException）：按网络错误处理，详情保留虚构路径，不判超时。
        val noSuch = PhotoSolveProtocol.classifyIOException(
            NoSuchFileException("mock-photo-943.jpg"))
        assertTrue(noSuch.message!!.contains("网络连接失败"))
        assertTrue(noSuch.message!!.contains("mock-photo-943.jpg"))
        val denied = PhotoSolveProtocol.classifyIOException(
            AccessDeniedException("mock-photo-943.jpg"))
        assertTrue(denied.message!!.contains("网络连接失败"))
        assertTrue(denied.message!!.contains("mock-photo-943.jpg"))
        assertFalse(denied.message!!.contains("请求超时"))
    }

    @Test
    fun classify_asynchronousCloseUnknownAndSslKeyProtocolAreNetwork() {
        // AsynchronousCloseException message 为 null 且非
        // InterruptedIOException：详情回落“未知网络错误”；
        // SSLKeyException / SSLProtocolException 普通 message：
        // 按网络错误处理，详情原样保留，都不判超时
        //（与 V942 ClosedChannel/FileLockInterruption 互补；
        // 注：OverlappingFileLock/NonReadable/NonWritable 是运行时
        // 异常而非 IOException，根本进不了 classifyIOException）。
        val async = PhotoSolveProtocol.classifyIOException(
            AsynchronousCloseException())
        assertTrue(async.message!!.contains("网络连接失败：未知网络错误"))
        assertFalse(async.message!!.contains("请求超时"))
        val key = PhotoSolveProtocol.classifyIOException(
            SSLKeyException("mock ssl key failure"))
        assertTrue(key.message!!.contains("网络连接失败"))
        assertTrue(key.message!!.contains("mock ssl key failure"))
        val protocol = PhotoSolveProtocol.classifyIOException(
            SSLProtocolException("mock ssl protocol failure"))
        assertTrue(protocol.message!!.contains("网络连接失败"))
        assertTrue(protocol.message!!.contains("mock ssl protocol failure"))
        assertFalse(protocol.message!!.contains("请求超时"))
    }

    @Test
    fun classify_directoryNotEmptyAndFileAlreadyExistsAreNetwork() {
        // DirectoryNotEmptyException / FileAlreadyExistsException
        //（文件系统类 IOException）：按网络错误处理，详情保留
        // 虚构路径，不判超时。
        val dir = PhotoSolveProtocol.classifyIOException(
            DirectoryNotEmptyException("mock-dir-943"))
        assertTrue(dir.message!!.contains("网络连接失败"))
        assertTrue(dir.message!!.contains("mock-dir-943"))
        val exists = PhotoSolveProtocol.classifyIOException(
            FileAlreadyExistsException("mock-photo-943.jpg"))
        assertTrue(exists.message!!.contains("网络连接失败"))
        assertTrue(exists.message!!.contains("mock-photo-943.jpg"))
        assertFalse(exists.message!!.contains("请求超时"))
    }

    @Test
    fun classify_chineseTimeoutAndTimedHangulFillerOutNotTimeout() {
        // 纯中文“连接超时”不含英文 timeout/timed out 子串；
        // "timed<U+3164>out" 同样不含 ASCII 子串：都按网络错误
        // 处理，详情原样保留（与既有中英混合超时判超时相对照）。
        val chinese = PhotoSolveProtocol.classifyIOException(
            IOException("连接超时，请重试"))
        assertTrue(chinese.message!!.contains("网络连接失败"))
        assertTrue(chinese.message!!.contains("连接超时，请重试"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, chinese.message)
        val filler = PhotoSolveProtocol.classifyIOException(
            IOException("timed\u3164out"))
        assertTrue(filler.message!!.contains("网络连接失败"))
        assertTrue(filler.message!!.contains("timed\u3164out"))
        assertFalse(filler.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_perEmPunctuationAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧 U+2004/U+2008：trim 后命中哨兵，model 两侧同类
        // 空白一并 trim 保留 ep 占位，DeepSeek 空 OCR 也直通 mock；
        // 但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-943",
            simulateManualStart(
                "\u2004TEST-MOCK\u2008", "\u2004ep-mock-943\u2008",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u2004TEST-MOCK\u2008", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_perEmOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有 U+2005 + U+2006：trim 后为空，先报未配置 Key，
        // 优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u2005\u2006", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_hangulFillerAroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧韩文填充符 U+3164：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\u3164TEST-MOCK\u3164", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\u3164TEST-MOCK\u3164", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_hangulFillerOnlyOcrProceedsPerEmOcrGated() {
        // OCR 只有韩文填充符 U+3164（非空白）：DeepSeek 放行；
        // OCR 只有 U+2004（空白）：DeepSeek 被 OCR 门拦下，
        // 豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-943", "", true, "\u3164", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-943", "", true, "\u2004", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-943",
            simulateManualStart("sk-mock-943", "ep-mock-943", true, "\u2004", "豆包"))
    }

    // ================= G. 立体几何七段结构（3） =================

    private fun dihedralJson(
        subjectPart: String = """"subject":"数学"""",
        analysisPart: String =
            """"analysis":"先找二面角的平面角，再在直角三角形中求正切，并判断钝角取负。"""",
        stepsPart: String =
            """"solution_steps":["第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。","第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。","第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。","第4步：二面角为钝角，正切取负。","第5步：故二面角钝角、正切 −√6/3。"]""",
        scorePart: String =
            """"score_points":["得分点1：找对平面角（2 分）","得分点2：算出 AE=√6/2（2 分）","得分点3：判断钝角取负（3 分）"]""",
        pitfallsPart: String =
            ""","pitfalls":["易错点1：钝角忘取负号","易错点2：平面角找错"]"""
    ): String =
        """{"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。",$subjectPart,$analysisPart,$stepsPart,"conclusion":"二面角钝角、正切 −√6/3。",$scorePart$pitfallsPart}"""

    @Test
    fun dihedral_duplicateSubjectAnalysisKeysLastWinsExactConclusion() {
        // 重复 subject + analysis 键：前值错误（物理/略）、后值正确，
        // 后值覆盖前值，七段完整，结论精确字符串含
        // “二面角钝角、正切 −√6/3”（减号 U+2212）。
        val json = dihedralJson(
            subjectPart = """"subject":"物理","subject":"数学"""",
            analysisPart =
                """"analysis":"略。","analysis":"先找二面角的平面角，再在直角三角形中求正切，并判断钝角取负。"""")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("数学", r.subject)
        assertTrue(r.analysis.contains("平面角"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }

    @Test
    fun dihedral_duplicateScorePitfallsKeysLastWinsExactConclusion() {
        // 重复 score_points + pitfalls 键：前值各一条错误内容、后值
        // 正确 3 条 / 2 条，后值覆盖前值，七段完整，结论精确字符串
        // 含“二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            scorePart =
                """"score_points":["得分点：套公式。"],"score_points":["得分点1：找对平面角（2 分）","得分点2：算出 AE=√6/2（2 分）","得分点3：判断钝角取负（3 分）"]""",
            pitfallsPart =
                ""","pitfalls":["易错点：无。"],"pitfalls":["易错点1：钝角忘取负号","易错点2：平面角找错"]""")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(3, r.scorePoints.size)
        assertEquals("得分点3：判断钝角取负（3 分）", r.scorePoints[2])
        assertEquals(
            listOf("易错点1：钝角忘取负号", "易错点2：平面角找错"), r.pitfalls)
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertEquals('\u2212', r.conclusion[r.conclusion.indexOf('√') - 1])
        assertFalse(r.conclusion.contains("-√"))
    }

    @Test
    fun dihedral_perEmBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有 U+2004 的元素、score_points 含只有
        // U+2008 的元素：空白元素滤除后仍为 5 步 / 3 条、顺序不变，
        // 七段完整，结论精确字符串含“二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\u2004\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            scorePart =
                "\"score_points\":[\"得分点1：找对平面角（2 分）\",\"\u2008\",\"得分点2：算出 AE=√6/2（2 分）\",\"得分点3：判断钝角取负（3 分）\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(5, r.solutionSteps.size)
        assertTrue(r.solutionSteps[0].contains("中点 E"))
        assertEquals(3, r.scorePoints.size)
        assertEquals("得分点2：算出 AE=√6/2（2 分）", r.scorePoints[1])
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
