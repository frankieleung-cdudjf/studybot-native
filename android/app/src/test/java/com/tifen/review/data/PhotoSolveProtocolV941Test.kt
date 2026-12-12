// StudyBot v9.41 Lane D — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.40 主线 843 个 JVM 用例，本文件新增 40 个，合计 883 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-941、ep-mock-941），不含任何真实 Key；
// 生产代码 0 改动。写前已通读现有全部测试文件（843 个用例名）逐条去重。
// 候选去重替换清单（候选重复 → 备选顶上）：
//  ① finish_reason=stop + content 完整（多版已有）
//     → finish_reason=stop 但 content 截断仍判截断；
//  ② 立体几何 score_points 单字符串（dihedral_scorePointsAsPlainString… 已有）
//     → score_points 重复元素保留；
//  ③ 307/501 默认分支（V940 已有）→ 308/511 默认分支；
//  ④ provider 零宽空格后缀回落（V940 已有）→ provider 词连接符 U+2060 后缀；
//  ⑤ NBSP+Ogham 空格 Key（V940 已有）→ 数字空格 U+2007+窄 NBSP U+202F Key；
//  ⑥ SSL/Socket/UTFDataFormat 普通 message（V925/V940 已有）
//     → CharConversion/Zip/StreamCorrupted/SyncFailed/InvalidClass/
//       NotSerializable 普通 message；
//  ⑦ 重复 error 键后值覆盖（V940 已有）→ error 内重复 message 键后值覆盖；
//  ⑧ 立体几何 pitfalls 单字符串（V940 已有）
//     → pitfalls 空白元素过滤 / 重复 conclusion 键后值覆盖；
//  ⑨ U+2028/U+2029、U+1680/U+205F OCR 空白（V940 已有）
//     → U+2007/U+202F、U+2002/U+2003/U+200A OCR 空白；
//  ⑩ base64 含 +/= 往返（既有）→ URL-safe 字符 -_ 且无填充原样发出。
// 空白口径注：kotlinc 探针实测 Kotlin Char.isWhitespace 下 U+2000–U+200A、
// U+202F 均算空白，U+FEFF（BOM）、U+00AD（软连字符）、U+2060（词连接符）
// 不算空白；本文件多处以此为边界（iOS 侧见报告）。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.CharConversionException
import java.io.InterruptedIOException
import java.io.InvalidClassException
import java.io.NotSerializableException
import java.io.StreamCorruptedException
import java.io.SyncFailedException
import java.util.zip.ZipException

class PhotoSolveProtocolV941Test {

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
    fun dualKey_figureAndNarrowNbspOcrBlankDoubaoStillSendsImage() {
        // 数字空格 U+2007 / 窄 NBSP U+202F 算空白：OCR 段不拼接；
        // 豆包仍发图，DeepSeek 仍纯文字固定提示。
        val ocr = "\u2007\u202F"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_enEmHairSpaceOcrBlankBothProviders() {
        // en 空格 U+2002 / em 空格 U+2003 / 发丝空格 U+200A 算空白：
        // 两路都不拼接 OCR 段；夹在题干中间原样保留。
        val ocr = "\u2002\u2003\u200A"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        assertFalse(ds.contains("照片识别出的题干文字"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("image_url"))
        assertFalse(db.contains("照片识别出的题干文字"))
        val mixed = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求\u2002最小值\u200A。", null)
        assertTrue(mixed.contains("求\u2002最小值\u200A。"))
    }

    @Test
    fun dualKey_providerWithWordJoinerSuffixFallsBackDeepSeek() {
        // provider "豆包<U+2060 词连接符>" 不是豆包：端点、默认模型、发图
        // 三处回落 DeepSeek（与既有尾随空格/NEL/零宽空格后缀互补）。
        val provider = "豆包\u2060"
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
    fun dualKey_ocrControlCharsEscapedInBothBodies() {
        // OCR 含控制字符 U+0001/U+001F：两路请求体里转义为 \u0001/\u001f，
        // 不出现裸控制字符，结构不被撑破，也不含 Key 材料。
        val ocr = "题干\u0001\u001F。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-941", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\\u0001"))
            assertTrue(body.contains("\\u001f"))
            assertFalse(body.contains('\u0001'))
            assertFalse(body.contains('\u001F'))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("sk-mock-941"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_modelWithTabAndBackslashEscapedBothProviders() {
        // model 名含制表符与反斜杠：两路请求体里均转义（\t 与 \\），
        // 请求体本身不含裸制表符（与既有引号+换行 model 互补）。
        val model = "ep-mock-941\tbad\\model"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "题干。", null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("ep-mock-941\\tbad\\\\model"))
            assertFalse(body.contains("\t"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoUrlSafeBase64NoPaddingSendsVerbatim() {
        // base64 为 URL-safe 字母表（含 -_、无 = 填充）：只判空白不验编码，
        // 原样拼进 image_url；DeepSeek 同输入不含该串。
        val b64 = "QUJD-REVGR0g"
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", b64)
        assertTrue(db.contains("data:image/jpeg;base64,QUJD-REVGR0g"))
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", "求解。", b64)
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("QUJD-REVGR0g"))
    }

    @Test
    fun dualKey_softHyphenWordJoinerOcrAppendedBothProviders() {
        // OCR 只有软连字符 U+00AD + 词连接符 U+2060：不算空白，视为有题干，
        // 两路都拼接 OCR 段（豆包同时发图，DeepSeek 纯文字）。
        val ocr = "\u00AD\u2060"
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

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_indentedJsonFenceWithTrailingTabParsesComplete() {
        // ```json 围栏整体缩进 3 空格、语言标记后带制表符：
        // 抠 JSON 不依赖围栏位置，七段照常解析。
        val text = "   ```json\t\n" + completeJson("物理") + "\n   ```\n"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
        assertEquals("c", r.conclusion)
    }

    @Test
    fun extract_emptyObjectBeforeCompleteObjectExtractsComplete() {
        // 完整七段对象前先有一个空对象 {}：逐个 "{" 尝试后抠出后面的
        // 完整对象（与既有两对象取第二个、无效对象在前互补）。
        val text = "{}" + completeJson("化学")
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(completeJson("化学"), PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_semicolonSeparatorsBalancedFallbackNotTruncated() {
        // 字段间误用分号分隔：花括号平衡、抠不出合法对象，
        // 不判截断，原文兜底为单步，不丢内容。
        val text = """{"question":"q";"conclusion":"c"}"""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.question)
    }

    @Test
    fun truncated_pythonTrueNoneLiteralsBalancedEmptyNotTruncated() {
        // Python 式 True/None 字面量：kotlinx 解析器可抠出对象，
        // 非字符串段降级为空、判空结果，不判截断
        //（与既有 NaN/Infinity 字面量同类，此处锁 True/None）。
        val text = """{"conclusion":True,"subject":None}"""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(text, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isEmpty())
        assertEquals("", r.conclusion)
        assertEquals("", r.subject)
    }

    @Test
    fun envelope_finishReasonStopButContentTruncatedIsTruncated() {
        // choices 信封 finish_reason=stop 但 content 是未闭合 JSON：
        // 提取逐字保留、判截断（截断判定只看 content，不看 finish_reason；
        // 与既有 stop+完整、length+截断/length+完整相对照）。
        val content = """{"question":"q","conclusion":"没写完"""
        val escaped = content.replace("\\", "\\\\").replace("\"", "\\\"")
        val envelope = """{"choices":[{"message":{"content":"$escaped"},""" +
            """"finish_reason":"stop"}]}"""
        val extracted = PhotoSolveProtocol.extractModelContent(envelope)
        assertEquals(content, extracted)
        assertTrue(PhotoSolveProtocol.isTruncatedJson(extracted!!))
    }

    @Test
    fun parse_escapedBraceUnicodeInStringValueParsesComplete() {
        // 字符串值里花括号写成 \u007b/\u007d 转义：解码为 { } 原样保留，
        // 不干扰抠 JSON 与截断判定，七段完整。
        val json = """{"question":"集合 {1,2} 的子集个数","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"子集共 4 个 {空集}",""" +
            """"score_points":["p"],"pitfalls":["f"]}"""
            .replace("{1,2}", "\\u007b1,2\\u007d")
            .replace("{空集}", "\\u007b空集\\u007d")
        assertFalse(PhotoSolveProtocol.isTruncatedJson(json))
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals("集合 {1,2} 的子集个数", r.question)
        assertEquals("子集共 4 个 {空集}", r.conclusion)
    }

    @Test
    fun truncated_unclosedBlockCommentAfterOpenBraceIsTruncated() {
        // "{" 后跟未闭合块注释且无右花括号：左花括号多于右，
        // 判截断；parseResult 本身仍原文单步兜底。
        val text = "{ /* 未闭合注释"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_unicodeEscapedUnderscoreKeyDecodesToSolutionSteps() {
        // 键名下划线用 \u005f 转义写（solution\u005fsteps）：JSON 解码后
        // 与精确蛇形键等效，七段完整（与既有 \u0071uestion 互补）。
        val text = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution\u005fsteps":["s"],"conclusion":"c","score_points":["p"],""" +
            """"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf("s"), r.solutionSteps)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
    }

    @Test
    fun parse_stepsFigureSpaceElementsFilteredSoftHyphenKept() {
        // solution_steps 含只有 U+2007/U+202F 的元素（空白，滤除）与
        // 只有软连字符 U+00AD 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"第1步\",\"\u2007\",\"\u00AD\",\"\u202F\",\"第2步\"]}")
        assertEquals(listOf("第1步", "\u00AD", "第2步"), r.solutionSteps)
    }

    @Test
    fun parse_allThreeListFieldsSingleStringsComplete() {
        // 三个列表字段同时为单字符串：各自收为 1 条，七段仍判完整
        //（与既有逐个单字符串互补，此处锁三者同现）。
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":"第1步：配方。","conclusion":"c",""" +
            """"score_points":"得分点1：配方","pitfalls":"易错点1：漏顶点"}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("第1步：配方。"), r.solutionSteps)
        assertEquals(listOf("得分点1：配方"), r.scorePoints)
        assertEquals(listOf("易错点1：漏顶点"), r.pitfalls)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
    }

    @Test
    fun parse_camelCaseExtraKeysAlongsideSnakeKeysIgnoredSnakeWins() {
        // 驼峰键 solutionSteps/scorePoints 与蛇形键同现：驼峰被忽略，
        // 只认蛇形键的值（与既有只有驼峰键被忽略互补）。
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["蛇形步"],"solutionSteps":["驼峰步"],"conclusion":"c",""" +
            """"score_points":["蛇形点"],"scorePoints":["驼峰点"],"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("蛇形步"), r.solutionSteps)
        assertEquals(listOf("蛇形点"), r.scorePoints)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_conclusionLiteralNullTrueNumberStringsPreserved() {
        // conclusion 为字符串 "null"/"true"/"123"：按普通字符串原样保留，
        // 不被当作字面量降级，七段完整性不受影响。
        for (literal in listOf("null", "true", "123")) {
            val json = """{"question":"q","subject":"英语","analysis":"a",""" +
                """"solution_steps":["s"],"conclusion":"$literal",""" +
                """"score_points":["p"],"pitfalls":["f"]}"""
            val r = PhotoSolveProtocol.parseResult(json)
            assertEquals(literal, r.conclusion)
            assertTrue(r.isComplete())
        }
    }

    @Test
    fun parse_scorePointsObjectAndPitfallsNullElementsFiltered() {
        // score_points 含对象元素、pitfalls 含 null 元素：
        // 只保留字符串元素，顺序不变（与既有嵌套数组/布尔元素互补）。
        val r = PhotoSolveProtocol.parseResult(
            """{"score_points":["得分点1",{"text":"嵌套"},"得分点2"],""" +
                """"pitfalls":[null,"易错点1"]}""")
        assertEquals(listOf("得分点1", "得分点2"), r.scorePoints)
        assertEquals(listOf("易错点1"), r.pitfalls)
    }

    @Test
    fun parse_controlEscapesBackspaceFormFeedDecoded() {
        // conclusion 含 \b 退格与 \f 换页转义、analysis 含 \r 回车转义：
        // 解码为真实控制字符，七段完整性不受影响
        //（与既有 \/ 与 \t 转义互补）。
        val json = """{"question":"q","subject":"数学","analysis":"a\rb",""" +
            """"solution_steps":["s"],"conclusion":"x\by\fz",""" +
            """"score_points":["p"],"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("a\rb", r.analysis)
        assertEquals("x\u0008y\u000Cz", r.conclusion)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_subjectWithZeroWidthInsidePreservedComplete() {
        // subject 中间夹零宽空格 "数<ZWSP>学"：原样保留不清洗，
        // 非空白故七段仍判完整。
        val json = "{\"question\":\"q\",\"subject\":\"数\u200B学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("数\u200B学", r.subject)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_308And511DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 308（永久重定向）/ 511：默认分支状态码与
        // 服务端信息同时保留（与既有 307/501、413/425 等互补）。
        val e308 = PhotoSolveProtocol.mapHttpError(
            308, """{"error":{"message":"permanent redirect"}}""", "DeepSeek")
        assertTrue(e308.message!!.contains("HTTP 308：permanent redirect"))
        val e511 = PhotoSolveProtocol.mapHttpError(
            511, """{"error":{"message":"network authentication required"}}""", "豆包")
        assertTrue(e511.message!!.contains("HTTP 511：network authentication required"))
        assertNotEquals(e308.message, e511.message)
    }

    @Test
    fun http_402DoubaoBodyMentioningEpAnd404StillBalance() {
        // 402 豆包 body 同时提到 ep- 接入点与 404：定性文案仍是余额不足，
        // 不被 body 带偏到 404 分支，body 内容不透传。
        val e = PhotoSolveProtocol.mapHttpError(
            402,
            """{"error":{"message":"ep-mock-941 not found 404, balance empty"}}""",
            "豆包")
        assertTrue(e.message!!.contains("账户余额不足（接口返回 402）"))
        assertFalse(e.message!!.contains("ep-mock-941"))
        assertFalse(e.message!!.contains("模型不存在"))
    }

    @Test
    fun http_429BodyMentioningEpAnd404StillRateLimited() {
        // 429 body 同时提到 ep- 接入点与 404：定性文案仍是限流，
        // 不被 body 带偏，body 内容不透传（与既有 429 body 提余额互补）。
        val e = PhotoSolveProtocol.mapHttpError(
            429,
            """{"error":{"message":"ep-mock-941 returned 404, slow down"}}""",
            "豆包")
        assertTrue(e.message!!.contains("调用过于频繁被限流（接口返回 429）"))
        assertFalse(e.message!!.contains("ep-mock-941"))
        assertFalse(e.message!!.contains("模型不存在"))
    }

    @Test
    fun http_404DoubaoBodyMentioningBalanceAnd429StillEpHint() {
        // 404 豆包 body 同时提到余额与 429：仍给 ep- 接入点提示，
        // 不被 body 带偏到 402/429 分支，body 内容不透传。
        val e = PhotoSolveProtocol.mapHttpError(
            404,
            """{"error":{"message":"balance empty, rate limited 429"}}""",
            "豆包")
        assertTrue(e.message!!.contains("模型不存在（接口返回 404）"))
        assertTrue(e.message!!.contains("ep-"))
        assertFalse(e.message!!.contains("balance empty"))
        assertFalse(e.message!!.contains("余额不足"))
    }

    @Test
    fun http_500DuplicateMessageKeyInsideErrorLastWins() {
        // 默认分支 error 对象内重复 message 键：后值覆盖前值，
        // 只保留新 message（与既有重复 error 键互补）。
        val e = PhotoSolveProtocol.mapHttpError(
            500,
            """{"error":{"message":"old detail","message":"new detail"}}""",
            "DeepSeek")
        assertTrue(e.message!!.contains("HTTP 500：new detail"))
        assertFalse(e.message!!.contains("old detail"))
    }

    @Test
    fun http_503FigureNarrowSpaceOnlyMessageFallsBackStatus() {
        // 默认分支 message 只有 U+2007/U+202F（空白）：回落为只剩状态码，
        // 不拼 "HTTP 503：" 空详情（与既有 NEL 保留/NBSP 回落互补）。
        val e = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u2007\u202F\"}}", "豆包")
        assertTrue(e.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(e.message!!.contains("HTTP 503："))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_charConversionAndZipPlainAreNetwork() {
        // CharConversionException / ZipException 普通 message：
        // 按网络错误处理，详情原样保留，不判超时。
        val conv = PhotoSolveProtocol.classifyIOException(
            CharConversionException("invalid character"))
        assertTrue(conv.message!!.contains("网络连接失败"))
        assertTrue(conv.message!!.contains("invalid character"))
        val zip = PhotoSolveProtocol.classifyIOException(
            ZipException("bad zip header"))
        assertTrue(zip.message!!.contains("网络连接失败"))
        assertTrue(zip.message!!.contains("bad zip header"))
        assertFalse(zip.message!!.contains("请求超时"))
    }

    @Test
    fun classify_streamCorruptedAndSyncFailedPlainAreNetwork() {
        // StreamCorruptedException / SyncFailedException 普通 message：
        // 按网络错误处理，详情原样保留。
        val stream = PhotoSolveProtocol.classifyIOException(
            StreamCorruptedException("invalid stream header"))
        assertTrue(stream.message!!.contains("网络连接失败"))
        assertTrue(stream.message!!.contains("invalid stream header"))
        val sync = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("sync failed"))
        assertTrue(sync.message!!.contains("网络连接失败"))
        assertTrue(sync.message!!.contains("sync failed"))
        assertFalse(sync.message!!.contains("请求超时"))
    }

    @Test
    fun classify_invalidClassAndNotSerializablePlainAreNetwork() {
        // InvalidClassException / NotSerializableException 普通 message：
        // 按网络错误处理，详情原样保留。
        val invalid = PhotoSolveProtocol.classifyIOException(
            InvalidClassException("mock class mismatch"))
        assertTrue(invalid.message!!.contains("网络连接失败"))
        assertTrue(invalid.message!!.contains("mock class mismatch"))
        val serial = PhotoSolveProtocol.classifyIOException(
            NotSerializableException("mock not serializable"))
        assertTrue(serial.message!!.contains("网络连接失败"))
        assertTrue(serial.message!!.contains("mock not serializable"))
        assertFalse(serial.message!!.contains("请求超时"))
    }

    @Test
    fun classify_timeZeroWidthOutAndTimedLineSeparatorOutAreNotTimeout() {
        // "time<ZWSP>out" 与 "timed<U+2028>out" 都不含 ASCII
        // "timeout"/"timed out" 子串：按网络错误处理，详情原样保留。
        val zwsp = PhotoSolveProtocol.classifyIOException(
            java.io.IOException("time\u200Bout"))
        assertTrue(zwsp.message!!.contains("网络连接失败"))
        assertTrue(zwsp.message!!.contains("time\u200Bout"))
        assertFalse(zwsp.message!!.contains("请求超时"))
        val lineSep = PhotoSolveProtocol.classifyIOException(
            java.io.IOException("timed\u2028out"))
        assertTrue(lineSep.message!!.contains("网络连接失败"))
        assertTrue(lineSep.message!!.contains("timed\u2028out"))
        assertFalse(lineSep.message!!.contains("请求超时"))
    }

    @Test
    fun classify_customInterruptedSubclassResetMessageIsTimeout() {
        // InterruptedIOException 的自定义子类、message 为连接重置：
        // 类型优先于 message，一律按超时处理
        //（与既有 InterruptedIOException 本类互补）。
        val e = PhotoSolveProtocol.classifyIOException(
            object : InterruptedIOException("connection reset by peer") {})
        assertEquals(PhotoSolveProtocol.timeoutError().message, e.message)
        assertTrue(e.message!!.contains("请求超时（60 秒无响应）"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_figureNarrowSpaceAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧 U+2007/U+202F：trim 后命中哨兵，DeepSeek 空 OCR
        // 也直通 mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:deepseek-chat",
            simulateManualStart("\u2007TEST-MOCK\u202F", "", true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u2007TEST-MOCK\u202F", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_figureNarrowSpaceOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有 U+2007 + U+202F：trim 后为空，先报未配置 Key，
        // 优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u2007\u202F", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_modelSurroundedByEnHairSpaceTrimmedEpPreserved() {
        // model 两侧 en 空格 U+2002 / 发丝空格 U+200A：trim 后 ep 接入点
        // 原样放行；model 只有该字符时回填默认模型。
        assertEquals("proceed:ep-mock-941",
            simulateManualStart(
                "sk-mock-941", "\u2002ep-mock-941\u200A", true, "", "豆包"))
        assertEquals("proceed:deepseek-chat",
            simulateManualStart(
                "sk-mock-941", "\u2002\u200A", true, "题干文字", "DeepSeek"))
    }

    @Test
    fun manualStart_providerWordJoinerSuffixOcrGateAppliesExactDoubaoProceeds() {
        // provider "豆包<U+2060>" 不是豆包：空 OCR 被 OCR 门拦下、
        // 默认模型回落 deepseek-chat；精确 "豆包" 空 OCR 正常放行看图。
        assertTrue(expectError {
            simulateManualStart("sk-mock-941", "", true, "", "豆包\u2060")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-941", "", true, "题干文字", "豆包\u2060"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("sk-mock-941", "", true, "", "豆包"))
    }

    // ================= G. 立体几何七段结构（3） =================

    private fun dihedralJson(
        conclusionPart: String = """"conclusion":"二面角钝角、正切 −√6/3。"""",
        scorePart: String =
            """"score_points":["得分点1：找对平面角（2 分）","得分点2：算出 AE=√6/2（2 分）","得分点3：判断钝角取负（3 分）"]""",
        pitfallsPart: String =
            ""","pitfalls":["易错点1：钝角忘取负号","易错点2：平面角找错"]"""
    ): String =
        """{"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。","subject":"数学","analysis":"先找二面角的平面角，再在直角三角形中求正切，并判断钝角取负。","solution_steps":["第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。","第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。","第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。","第4步：二面角为钝角，正切取负。","第5步：故二面角钝角、正切 −√6/3。"],$conclusionPart,$scorePart$pitfallsPart}"""

    @Test
    fun dihedral_duplicateConclusionKeyLastWinsExactConclusion() {
        // 重复 conclusion 键：前值是 ASCII 连字符的错误写法、后值精确，
        // 后值覆盖前值，七段完整，结论精确字符串含“二面角钝角、正切 −√6/3”
        //（减号 U+2212）。
        val json = dihedralJson(
            conclusionPart =
                """"conclusion":"二面角钝角、正切 -√6/3。","conclusion":"二面角钝角、正切 −√6/3。"""")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }

    @Test
    fun dihedral_pitfallsBlankElementsFilteredExactConclusion() {
        // pitfalls 两条之间夹空白元素（空格/U+2007/制表符）：滤除后仍为
        // 两条、顺序不变，七段完整，结论精确字符串不受影响。
        val json = dihedralJson(
            pitfallsPart =
                ",\"pitfalls\":[\"易错点1：钝角忘取负号\",\" \",\"\u2007\",\"\\t\",\"易错点2：平面角找错\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(
            listOf("易错点1：钝角忘取负号", "易错点2：平面角找错"), r.pitfalls)
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertEquals('\u2212', r.conclusion[r.conclusion.indexOf('√') - 1])
        assertFalse(r.conclusion.contains("-√"))
    }

    @Test
    fun dihedral_scorePointsDuplicateElementPreservedExactConclusion() {
        // score_points 含完全相同的重复元素：原样保留、不去重（共 4 条），
        // 七段完整，结论精确字符串含“二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            scorePart =
                """"score_points":["得分点1：找对平面角（2 分）","得分点2：算出 AE=√6/2（2 分）","得分点2：算出 AE=√6/2（2 分）","得分点3：判断钝角取负（3 分）"]""")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(4, r.scorePoints.size)
        assertEquals(r.scorePoints[1], r.scorePoints[2])
        assertEquals(5, r.solutionSteps.size)
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
