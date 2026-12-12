// StudyBot v9.50 Lane C — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.49 主线 1203 个 JVM 用例，本文件新增 40 个，合计 1243 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-950、ep-mock-950），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件 1203 个用例名
// 逐条去重，并机器扫描既有全部 \uXXXX 码点、mapHttpError 状态码与异常类名，
// 新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（候选重复/不可行 → 备选顶上）：
//  ① 空白槽 U+205F 单字符、非空白槽 U+FE06（V949）→ 空白单字符集
//     已穷尽，本轮空白槽改用垂直制表符 U+000B 单字符（此前仅在
//     V939 与 U+000C 的组合中出现，单字符各槽位均未用过），
//     非空白槽改用变体选择符 U+FE0C（既有测试从未出现）；
//  ② OCR 变体选择符 U+FE06/U+FE07（V949）→ 变体选择符
//     U+FE0C/U+FE0D；
//  ③ provider 阿拉伯数学符 U+0606/U+0607 后缀（V949）
//     → provider 阿拉伯符 U+060A/U+060B 后缀回落；
//  ④ base64 纯 U+205F 退化、U+FE06 与阿拉伯标记 U+0891 照发
//     （V949）→ base64 纯 U+000B 退化、U+FE0C 与阿拉伯标记
//     U+0894 照发原样；
//  ⑤ model 变体选择符 U+FE0A/U+FE0B、OCR U+061E/U+061F（V949）
//     → model 竖排形式符 U+FE10/U+FE11、OCR 阿拉伯诗体符号
//       U+060E 与阿拉伯米斯拉符号 U+060F；
//  ⑥ 围栏标签带 U+FE06、对象前六右方括号、choices 为数字/
//     content 为对象、content 只有 U+205F/U+FE06（V949）
//     → 围栏标签带 U+FE0C、对象前七右方括号、choices 为布尔/
//     choices 元素为数字、content 只有 U+000B 返回 null 且两侧
//     U+000B 包裹完整对象原样提取、content 只有 U+FE0C；
//  ⑦ 全角波浪线 U+FF5E 分隔平衡兜底、值以未写完的 tru 关键字
//     截断（V949）→ 全角低线 U+FF3F 分隔平衡兜底、值以未写完的
//     fals 关键字截断；
//  ⑧ 437/438/445/446/531/532/533/534 默认分支（V949）及更早
//     各码 → 439/447/448/449/535/536/537/538 默认分支；
//  ⑨ body 数组包裹回落/前导制表符解析、503 U+FE06 保留/
//     U+205F 回落（V949）→ body 字符串包裹回落/前导 CRLF 解析、
//     503 U+FE0C 保留/U+000B 回落；
//  ⑩ V949 匿名 IOException/InterruptedIOException 子类与
//     U+FE06 包裹/插入 timeout、亚美尼亚同形字分类
//     → JMXProviderException 普通 message 与匿名
//     InterruptedIOException 子类普通 message 仍按类型判超时、
//     JMXProviderException 空 message 与只有 U+FE0C 的 message、
//     U+FE0C 前后缀包裹 timeout 仍判超时、
//     time<U+FE0C>out/timed<U+FE0D>out、格鲁吉亚同形字
//     time<U+10DD>ut/tim<U+10D4>out；候选 PrinterIOException
//     经探针证实不是 IOException（直属 PrinterException），
//     不可传入 classifyIOException，已被 JMXProviderException 顶替；
//  ⑪ 立体几何未知 U+FE06 键、U+205F 空白元素、只有 U+FE06 的
//     步骤元素（V949）→ 未知 U+FE0C 键忽略、U+000B 空白元素
//     滤除、只有 U+FE0C 的步骤元素保留；
//  ⑫ U+205F 哨兵 trim 与 U+FE06 非空白守卫组合（V949）
//     → U+000B 哨兵 trim 与 U+FE0C 非空白守卫组合；
//  ⑬ 400 条 pitfalls（V949）→ 450 条 pitfalls 条数与顺序。
// 空白口径注：kotlinc 探针实测 Kotlin Char.isWhitespace 下
// U+000B（垂直制表符）算空白且 trim 去除；
// U+FE0C/U+FE0D（变体选择符）、U+FE10–U+FE13（竖排形式符）、
// U+060A–U+060F、U+0894–U+0896、U+FF3F（全角低线）、
// U+10D4/U+10DD（格鲁吉亚字母）均不算空白、trim 不去除；
// 探针同时证实 JMXProviderException 为 IOException 且非
// InterruptedIOException、空 message 构造 message 为 null，
// PrinterIOException 不是 IOException。
// 本文件多处以此为边界。JSON 文本内的 U+000B 一律写 \u000B
// 转义（不写裸控制字符），与真实接口返回的 JSON 转义一致。
// 注：本轮字符在 iOS Foundation whitespacesAndNewlines 下口径与
// 安卓一致（U+000B 在集合内、其余变体选择符/竖排形式符不在），
// 本轮无新增双端分歧；既有 U+001C–U+001F 与 NEL 分歧只记录，见 docs。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.io.InterruptedIOException
import javax.management.remote.JMXProviderException

class PhotoSolveProtocolV950Test {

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
    fun dualKey_verticalTabOcrBlankBothProviders() {
        // OCR 只有垂直制表符 U+000B（空白）：两路都不拼接 OCR 段，
        // 豆包仍发图（此前该符仅在 V939 与 U+000C 组合中出现）。
        val ocr = "\u000B"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_variationSelectorCAndDOcrAppendedBothProviders() {
        // OCR 只有变体选择符 U+FE0C/U+FE0D：不可见但不算空白，
        // 视为有题干，两路都拼接 OCR 段（豆包同时发图；
        // 与 V949 变体选择符 U+FE06/U+FE07 互补）。
        val ocr = "\uFE0C\uFE0D"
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
    fun dualKey_providerArabic060aSuffixFallsBackDeepSeek() {
        // provider "豆包<U+060A>" / "豆包<U+060B>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //（与 V949 阿拉伯数学符 U+0606/U+0607 后缀互补）。
        for (provider in listOf("豆包\u060A", "豆包\u060B")) {
            assertEquals(
                "https://api.deepseek.com/chat/completions",
                PhotoSolveProtocol.endpointUrl(provider))
            assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(provider))
            val body = PhotoSolveProtocol.buildRequestJson(
                provider, PhotoSolveProtocol.defaultModel(provider), "求最小值。", "QUJD")
            assertFalse(body.contains("image_url"))
            assertTrue(body.contains("求最小值。"))
        }
    }

    @Test
    fun dualKey_doubaoVerticalTabBase64DegradesVariationSelectorCSends() {
        // 豆包 base64 只有垂直制表符 U+000B（空白）：退化为纯文字、
        // 不发图；base64 只有变体选择符 U+FE0C（非空白）：
        // 只判空白不验编码，原样拼进 image_url 发出；DeepSeek
        // 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u000B")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\uFE0C")
        assertTrue(filler.contains("data:image/jpeg;base64,\uFE0C"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\uFE0C")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\uFE0C"))
    }

    @Test
    fun dualKey_modelVerticalFormsFe10Fe11PreservedBothProvidersNoAuth() {
        // model 名含竖排形式符 U+FE10 与 U+FE11：只是普通 model
        // 字段原样发出，两路请求体均不含 Authorization/Bearer
        //（Key 只走请求头；与 V949 变体选择符 U+FE0A/U+FE0B 互补）。
        val model = "ep-mock-950\uFE10\uFE11x"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "题干。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-950"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrArabicPoeticVerseAndMisraPreservedBothBodies() {
        // OCR 含阿拉伯诗体符号 U+060E 与阿拉伯米斯拉符号 U+060F：
        // 非空白、不清洗，两路请求体原样保留并拼接 OCR 段。
        val ocr = "题干\u060E\u060F求解。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-950", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u060E'))
            assertTrue(body.contains('\u060F'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoArabicMark0894Base64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带阿拉伯标记 U+0894（不可见）：
        // 非空白，只判空白不验编码，原样拼进 image_url 发出；
        // DeepSeek 不含该符、不发图（与 V949 U+0891 互补）。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "QUJD\u0894")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\u0894"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\u0894")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u0894"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_languageTagWithVariationSelectorCParsesComplete() {
        // 围栏语言标签写成 json<U+FE0C>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断（与 V949 语言标签带 U+FE06 互补）。
        val text = "```json\uFE0C\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingSeptupleCloseBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前有七个右方括号：逐个 "{" 尝试仍抠出完整
        // 对象、解析完整；文本以 "]" 开头，不判截断
        //（与 V949 对象前六右方括号互补）。
        val complete = completeJson("化学")
        val text = "]]]]]]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_fullWidthLowLineBalancedFallback() {
        // 键值用全角低线 U+FF3F 分隔（{"conclusion"＿"c"}）：
        // 花括号平衡、抠不出合法对象，不判截断，原文单步兜底
        //（与既有箭头/等号/分号/竖线/脱字符/全角竖线/全角波浪线分隔互补）。
        val text = "{\"conclusion\"\uFF3F\"c\"}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_unfinishedFalsKeywordValueIsTruncated() {
        // 文本在值处以未写完的关键字 fals 结尾：左花括号多于右
        // 花括号且抠不出合法对象，判截断，原文单步兜底不丢内容
        //（与 V949 未写完的 tru 关键字互补）。
        val text = "{\"conclusion\":fals"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_booleanChoicesAndNumberChoiceElementReturnNull() {
        // choices 为布尔 / choices 元素为数字：取 content 失败，
        // 提取返回 null，不闪退（与既有 choices 为
        // null/对象/字符串/数字、元素为 null/字符串/布尔互补）。
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":true}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[42]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_contentOnlyVerticalTabReturnsNullPaddedCompleteKeptVerbatim() {
        // content 只有垂直制表符 U+000B（空白，JSON 内写 \u000B
        // 转义）：提取返回 null；content 两侧各带一个 U+000B 包裹
        // 完整对象：提取原样保留两侧空白，解析时 trim 后七段完整。
        assertNull(PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u000B\"}}]}"))
        val complete = completeJson("生物")
        val escaped = complete.replace("\\", "\\\\").replace("\"", "\\\"")
        val extracted = PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u000B" + escaped + "\\u000B\"}}]}")
        assertEquals("\u000B" + complete + "\u000B", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun envelope_contentOnlyVariationSelectorCPreserved() {
        // content 只有变体选择符 U+FE0C（非空白）：提取原样
        // 返回该符、不判空；解析走原文单步兜底
        //（与 V949 content 只有 U+FE06 互补）。
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\uFE0C"))
        assertEquals("\uFE0C", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\uFE0C"), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_stepsVerticalTabFilteredVariationSelectorCKept() {
        // steps 中只有垂直制表符 U+000B 的元素（空白，滤除）与
        // 只有变体选择符 U+FE0C 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\\u000B\",\"\uFE0C\",\"第1步\"]}")
        assertEquals(listOf("\uFE0C", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_variationSelectorDQuestionKeptVerticalTabSubjectMissingOnly() {
        // question 只有变体选择符 U+FE0D（非空白）：不算缺失、
        // 原样保留；subject 只有垂直制表符 U+000B（空白）：
        // 只缺“学科”。
        val json = "{\"question\":\"\uFE0D\",\"subject\":\"\\u000B\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\uFE0D", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_arabic060cConclusionPreservedComplete() {
        // conclusion 含阿拉伯逗号 U+060C 与阿拉伯日期分隔符
        // U+060D：逐字原样保留，不清洗，七段完整。
        val conclusion = "\u060C答案是 f(1)=2。\u060D"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u060C'))
        assertTrue(r.conclusion.contains('\u060D'))
    }

    @Test
    fun parse_scoreArabicMark0895KeptPitfallsArabicMark0896Kept() {
        // score_points 中阿拉伯标记 U+0895 元素保留、U+000B 元素
        // 滤除；pitfalls 中阿拉伯标记 U+0896 元素保留、U+000B
        // 元素滤除。
        val json = "{\"score_points\":[\"\\u000B\",\"\u0895\",\"p\"]," +
            "\"pitfalls\":[\"\\u000B\",\"\u0896\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\u0895", "p"), r.scorePoints)
        assertEquals(listOf("\u0896", "f"), r.pitfalls)
    }

    @Test
    fun parse_fourHundredFiftyPitfallsOrderPreservedComplete() {
        // pitfalls 共 450 条：条数与首尾顺序原样保留，七段
        // 完整（与既有 500/300 条 score_points、400/350/250 条
        // pitfalls、100/1000 条 steps 互补）。
        val points = (1..450).joinToString(",") { "\"易错点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":[$points]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(450, r.pitfalls.size)
        assertEquals("易错点1", r.pitfalls.first())
        assertEquals("易错点450", r.pitfalls.last())
    }

    @Test
    fun parse_unknownVariationSelectorCKeyIgnoredComplete() {
        // 未知字段的键名是变体选择符 U+FE0C：整体忽略，七段
        // 完整且各段值不受影响（与 V949 未知 U+FE06 键互补）。
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\uFE0C\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionArabicPoeticVersePreservedComplete() {
        // conclusion 含阿拉伯诗体符号 U+060E：逐字原样保留，
        // 不清洗，七段完整。
        val conclusion = "答案\u060E是2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u060E'))
    }

    @Test
    fun parse_analysisVerticalFormsFe12Fe13PreservedComplete() {
        // analysis 含竖排形式符 U+FE12/U+FE13：逐字原样保留，
        // 不清洗，七段完整（与 V949 U+FE08/U+FE09 互补）。
        val analysis = "先找平面角\uFE12，再求正切\uFE13。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\"," +
            "\"analysis\":\"$analysis\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(analysis, r.analysis)
        assertTrue(r.analysis.contains('\uFE12'))
        assertTrue(r.analysis.contains('\uFE13'))
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_439And447DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 439 / 447：默认分支状态码与服务端信息
        // 同时保留。
        val e439 = PhotoSolveProtocol.mapHttpError(
            439, """{"error":{"message":"mock status four three nine"}}""", "DeepSeek")
        assertTrue(e439.message!!.contains("HTTP 439：mock status four three nine"))
        val e447 = PhotoSolveProtocol.mapHttpError(
            447, """{"error":{"message":"mock status four four seven"}}""", "豆包")
        assertTrue(e447.message!!.contains("HTTP 447：mock status four four seven"))
        assertNotEquals(e439.message, e447.message)
    }

    @Test
    fun http_448And449DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 448 / 449：默认分支状态码与服务端信息
        // 同时保留。
        val e448 = PhotoSolveProtocol.mapHttpError(
            448, """{"error":{"message":"mock status four four eight"}}""", "豆包")
        assertTrue(e448.message!!.contains("HTTP 448：mock status four four eight"))
        val e449 = PhotoSolveProtocol.mapHttpError(
            449, """{"error":{"message":"mock status four four nine"}}""", "DeepSeek")
        assertTrue(e449.message!!.contains("HTTP 449：mock status four four nine"))
        assertNotEquals(e448.message, e449.message)
    }

    @Test
    fun http_535And536DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 535 / 536：默认分支状态码与服务端信息
        // 同时保留。
        val e535 = PhotoSolveProtocol.mapHttpError(
            535, """{"error":{"message":"mock status five three five"}}""", "DeepSeek")
        assertTrue(e535.message!!.contains("HTTP 535：mock status five three five"))
        val e536 = PhotoSolveProtocol.mapHttpError(
            536, """{"error":{"message":"mock status five three six"}}""", "豆包")
        assertTrue(e536.message!!.contains("HTTP 536：mock status five three six"))
        assertNotEquals(e535.message, e536.message)
    }

    @Test
    fun http_537And538DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 537 / 538：默认分支状态码与服务端信息
        // 同时保留。
        val e537 = PhotoSolveProtocol.mapHttpError(
            537, """{"error":{"message":"mock status five three seven"}}""", "豆包")
        assertTrue(e537.message!!.contains("HTTP 537：mock status five three seven"))
        val e538 = PhotoSolveProtocol.mapHttpError(
            538, """{"error":{"message":"mock status five three eight"}}""", "DeepSeek")
        assertTrue(e538.message!!.contains("HTTP 538：mock status five three eight"))
        assertNotEquals(e537.message, e538.message)
    }

    @Test
    fun http_503VariationSelectorCOnlyMessageKeptVerticalTabFallsBack() {
        // 默认分支 message 只有变体选择符 U+FE0C（非空白）：
        // 原样保留在详情里；只有垂直制表符 U+000B（空白）时回落
        // 为只剩状态码（与 V949 U+FE06 保留/U+205F 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\uFE0C\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\uFE0C"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\\u000B\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503StringWrappedBodyFallsBackLeadingCrlfBodyParses() {
        // 默认分支 body 是字符串包裹的合法错误对象：顶层不是对象，
        // 回落为只剩状态码、服务端信息不透传；body 前导 CRLF
        // 则照常解析、服务端信息保留
        //（与 V949 数组包裹回落/前导制表符解析互补）。
        val wrapped = PhotoSolveProtocol.mapHttpError(
            503, "\"{\\\"error\\\":{\\\"message\\\":\\\"mock wrapped\\\"}}\"", "DeepSeek")
        assertTrue(wrapped.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(wrapped.message!!.contains("mock wrapped"))
        val crlf = PhotoSolveProtocol.mapHttpError(
            503, "\r\n{\"error\":{\"message\":\"mock wrapped\"}}", "豆包")
        assertTrue(crlf.message!!.contains("HTTP 503：mock wrapped"))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_jmxProviderPlainNetworkAnonymousInterruptedPlainMessageTimeout() {
        // JMXProviderException 普通 message：按网络错误处理，
        // 详情原样保留；匿名 InterruptedIOException 子类普通
        // message：按类型判超时，不看 message
        //（探针证实候选 PrinterIOException 不是 IOException、
        // 直属 PrinterException，已顶替）。
        val plain = PhotoSolveProtocol.classifyIOException(
            JMXProviderException("mock jmx provider"))
        assertTrue(plain.message!!.contains("网络连接失败"))
        assertTrue(plain.message!!.contains("mock jmx provider"))
        assertFalse(plain.message!!.contains("请求超时"))
        val interrupted = PhotoSolveProtocol.classifyIOException(
            object : InterruptedIOException("mock interrupted plain") {})
        assertEquals(PhotoSolveProtocol.timeoutError().message, interrupted.message)
    }

    @Test
    fun classify_jmxProviderNullMessageAndVariationSelectorCOnlyMessageAreNetwork() {
        // JMXProviderException 空 message 构造 message 为 null：
        // 按网络错误处理，详情回落“未知网络错误”；message 只有
        // 变体选择符 U+FE0C（非空白）时详情原样保留该符。
        val nullMsg = PhotoSolveProtocol.classifyIOException(
            JMXProviderException(null))
        assertTrue(nullMsg.message!!.contains("网络连接失败"))
        assertTrue(nullMsg.message!!.contains("未知网络错误"))
        assertFalse(nullMsg.message!!.contains("请求超时"))
        val selector = PhotoSolveProtocol.classifyIOException(IOException("\uFE0C"))
        assertTrue(selector.message!!.contains("网络连接失败"))
        assertTrue(selector.message!!.contains("\uFE0C"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, selector.message)
    }

    @Test
    fun classify_variationSelectorCAroundTimeoutStillTimeout() {
        // 变体选择符 U+FE0C 在 "timeout" 前缀/后缀包裹：仍含
        // ASCII "timeout" 子串，判超时（与插入打断子串的
        // time<U+FE0C>out 相对照）。
        val prefix = PhotoSolveProtocol.classifyIOException(
            IOException("\uFE0Ctimeout"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, prefix.message)
        val suffix = PhotoSolveProtocol.classifyIOException(
            IOException("timeout\uFE0C"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, suffix.message)
    }

    @Test
    fun classify_timeVariationSelectorCOutAndTimedVariationSelectorDOutNotTimeout() {
        // "time<U+FE0C>out" 与 "timed<U+FE0D>out" 都不含 ASCII
        // "timed out"/"timeout" 子串：按网络错误处理，详情原样
        // 保留（与 V949 time<U+FE06>out/timed<U+FE07>out 互补）。
        val vsC = PhotoSolveProtocol.classifyIOException(
            IOException("time\uFE0Cout"))
        assertTrue(vsC.message!!.contains("网络连接失败"))
        assertTrue(vsC.message!!.contains("time\uFE0Cout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, vsC.message)
        val vsD = PhotoSolveProtocol.classifyIOException(
            IOException("timed\uFE0Dout"))
        assertTrue(vsD.message!!.contains("网络连接失败"))
        assertTrue(vsD.message!!.contains("timed\uFE0Dout"))
        assertFalse(vsD.message!!.contains("请求超时"))
    }

    @Test
    fun classify_georgianHomoglyphTimeoutIsNetworkNotTimeout() {
        // 格鲁吉亚同形字拼成的 "time<U+10DD>ut"（oni 代 o）与
        // "tim<U+10D4>out"（eni 代 e）不含 ASCII "timeout"
        // 子串：按网络错误处理，详情原样保留
        //（与 V949 亚美尼亚同形字、V948 希腊同形字互补）。
        val oni = PhotoSolveProtocol.classifyIOException(
            IOException("time\u10DDut"))
        assertTrue(oni.message!!.contains("网络连接失败"))
        assertTrue(oni.message!!.contains("time\u10DDut"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, oni.message)
        val eni = PhotoSolveProtocol.classifyIOException(
            IOException("tim\u10D4out"))
        assertTrue(eni.message!!.contains("网络连接失败"))
        assertTrue(eni.message!!.contains("tim\u10D4out"))
        assertFalse(eni.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_verticalTabAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧垂直制表符 U+000B：trim 后命中哨兵，model 两侧
        // 同类空白一并 trim 保留 ep 占位，DeepSeek 空 OCR 也
        // 直通 mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-950",
            simulateManualStart(
                "\u000BTEST-MOCK\u000B", "\u000Bep-mock-950\u000B",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u000BTEST-MOCK\u000B", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_verticalTabOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有两个垂直制表符 U+000B：trim 后为空，先报未配置
        // Key，优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u000B\u000B", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_variationSelectorCAroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧变体选择符 U+FE0C：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\uFE0CTEST-MOCK\uFE0C", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\uFE0CTEST-MOCK\uFE0C", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_variationSelectorCOnlyOcrProceedsVerticalTabOcrGated() {
        // OCR 只有变体选择符 U+FE0C（非空白）：DeepSeek 放行；
        // OCR 只有垂直制表符 U+000B（空白）：DeepSeek 被 OCR 门
        // 拦下，豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-950", "", true, "\uFE0C", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-950", "", true, "\u000B", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-950",
            simulateManualStart("sk-mock-950", "ep-mock-950", true, "\u000B", "豆包"))
    }

    // ================= G. 立体几何七段结构（3） =================

    private fun dihedralJson(
        questionPart: String =
            """"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。"""",
        stepsPart: String =
            """"solution_steps":["第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。","第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。","第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。","第4步：二面角为钝角，正切取负。","第5步：故二面角钝角、正切 −√6/3。"]""",
        conclusionPart: String = """"conclusion":"二面角钝角、正切 −√6/3。"""",
        scorePart: String =
            """"score_points":["得分点1：找对平面角（2 分）","得分点2：算出 AE=√6/2（2 分）","得分点3：判断钝角取负（3 分）"]""",
        pitfallsPart: String =
            ""","pitfalls":["易错点1：钝角忘取负号","易错点2：平面角找错"]""",
        extraPart: String = ""
    ): String =
        """{$questionPart,"subject":"数学","analysis":"先找二面角的平面角，再在直角三角形中求正切，并判断钝角取负。",$stepsPart,$conclusionPart,$scorePart$pitfallsPart$extraPart}"""

    @Test
    fun dihedral_unknownVariationSelectorCKeyIgnoredExactConclusion() {
        // 未知字段键名为变体选择符 U+FE0C：整体忽略，七段
        // 完整，结论精确字符串含“二面角钝角、正切 −√6/3”
        //（减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(extraPart = ",\"\uFE0C\":\"x\"")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(5, r.solutionSteps.size)
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }

    @Test
    fun dihedral_verticalTabBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有垂直制表符 U+000B 的元素、pitfalls
        // 含只有垂直制表符的元素：空白元素滤除后仍为 5 步 / 2 条、
        // 顺序不变，七段完整，结论精确字符串含
        // “二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\\u000B\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\\u000B\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(5, r.solutionSteps.size)
        assertTrue(r.solutionSteps[0].contains("中点 E"))
        assertEquals(
            listOf("易错点1：钝角忘取负号", "易错点2：平面角找错"), r.pitfalls)
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertEquals('\u2212', r.conclusion[r.conclusion.indexOf('√') - 1])
        assertFalse(r.conclusion.contains("-√"))
    }

    @Test
    fun dihedral_variationSelectorCStepElementKeptExactConclusion() {
        // solution_steps 含只有变体选择符 U+FE0C 的元素
        //（非空白）：该元素保留、共 6 步，七段完整，结论精确
        // 字符串仍为“二面角钝角、正切 −√6/3。”（减号 U+2212），
        // 无 ASCII "-√"。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\uFE0C\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(6, r.solutionSteps.size)
        assertEquals("\uFE0C", r.solutionSteps[0])
        assertTrue(r.solutionSteps[1].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
