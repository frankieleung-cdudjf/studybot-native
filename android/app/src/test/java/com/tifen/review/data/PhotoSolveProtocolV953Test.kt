// StudyBot v9.53 Lane C — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.52 主线 1323 个 JVM 用例，本文件新增 40 个，合计 1363 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-953、ep-mock-953），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件 1323 个用例名
// 逐条去重，并机器扫描既有全部 \uXXXX 码点、mapHttpError 状态码与异常类名，
// 新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（候选重复/不可行 → 备选顶上）：
//  ① 空白单字符集已穷尽、双 U+1680 组合各槽位 V952 已用 →
//     本轮空白槽改用三 U+1680 组合（守卫空 Key 用四 U+1680、
//     哨兵两侧各三 U+1680），非空白槽改用 U+FE20（既有
//     测试从未出现，组合连字符标记，探针证实非空白）；
//  ② OCR U+FE1A/U+FE1B、provider U+0617/U+0618 后缀、
//     model U+FE1C/U+FE1D、OCR U+0619/U+061A、base64
//     U+089A、score/pitfalls U+089B/U+089C（V952）→
//     OCR U+FE20/U+FE21、provider U+0620/U+0621 后缀、
//     model U+FE22/U+FE23、OCR U+0622/U+0623、base64
//     U+089F、score/pitfalls U+089D/U+089E；
//  ③ 围栏标签 U+FE1A、对象前九右方括号、choices/message
//     为布尔 false、content 双 U+1680、content 只有
//     U+FE1A（V952）→ 围栏标签 U+FE20、对象前十右方括号、
//     choices 元素为布尔 false/content 为数字 42、
//     content 三 U+1680 返回 null 且两侧各三 U+1680 包裹
//     原样提取、content 只有 U+FE20；
//  ④ 全角脱字符 U+FF3E 分隔、未写完的 tr 关键字（V952）；
//     候选 tru/nul 关键字经扫描证实既有已用 →
//     全角重音符 U+FF40 分隔、未写完的 fal 关键字截断；
//  ⑤ 459–466 默认分支（V952）及更早各码 →
//     467/468/469/470/471/472/473/474 默认分支；
//  ⑥ 503 U+FE1A 保留/双 U+1680 回落、body 前导 U+FE1A
//     与尾带双 U+1680 均回落（V952）→
//     503 U+FE20 保留/三 U+1680 回落、body 前导 U+FE20
//     与尾带三 U+1680 均回落；
//  ⑦ InvalidObjectException 双参构造与直接
//     InterruptedIOException 只有 U+FE1A 的 message、
//     U+FE1A 包裹/插入 timeout、格鲁吉亚 ti<U+10D0>eout/
//     timeou<U+10E4>（V952）；候选 ClosedDirectoryStream
//     Exception 探针证实非 IOException 不可用 →
//     SyncFailedException 普通/空 message 与直接
//     InterruptedIOException 只有 U+FE20 的 message、
//     U+FE20 包裹 timeout 仍判超时、
//     time<U+FE20>out/timed<U+FE21>out、格鲁吉亚
//     ti<U+10D1>eout/timeou<U+10D2>；
//  ⑧ 立体几何未知 U+FE1A 键、双 U+1680 空白元素、只有
//     U+FE1A 的步骤元素（V952）→ 未知 U+FE20 键、
//     三 U+1680 空白元素滤除、只有 U+FE20 的步骤元素
//     保留，结论锁定精确字符串「二面角钝角、正切 −√6/3」
//     （减号 U+2212）；
//  ⑨ 425 条 pitfalls（V952）→ 375 条 pitfalls 条数与顺序；
//  ⑩ conclusion U+061B 与 U+FE1A、格鲁吉亚 U+10D0 与
//     analysis U+FE1E/U+FE1F（V952）→ conclusion 阿拉伯
//     字母 U+0624 与 U+FE20、格鲁吉亚 U+10D1 与 analysis
//     U+FE24/U+FE25。
// 空白口径注：探针实测 U+1680 算空白且 trim 去除；
// U+FE20–U+FE25（组合连字符标记）、U+0620–U+0624、
// U+089D/U+089E/U+089F、U+FF40（全角重音符）、
// U+10D1/U+10D2（格鲁吉亚字母）均不算空白、trim 不去除；
// 探针同时证实 SyncFailedException 为 IOException 且非
// InterruptedIOException，ClosedDirectoryStreamException
// 非 IOException 故未采用。
// JSON 文本内的 U+1680 一律写 \u1680 转义（不写裸空格类
// 字符），与真实接口返回的 JSON 转义一致。
// 注：本轮字符在 iOS Foundation whitespacesAndNewlines 下
// 口径与安卓一致（U+1680 在集合内、其余不在），本轮无
// 新增双端分歧；既有分歧只记录，见 docs。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.io.InterruptedIOException
import java.io.SyncFailedException

class PhotoSolveProtocolV953Test {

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
    fun dualKey_tripleOghamSpaceOcrBlankBothProviders() {
        // OCR 只有三个 Ogham 空格 U+1680（空白）：两路都不拼接
        // OCR 段，豆包仍发图（与 V952 双 U+1680 互补）。
        val ocr = "\u1680\u1680\u1680"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_combiningMarkFe20AndFe21OcrAppendedBothProviders() {
        // OCR 只有组合连字符 U+FE20/U+FE21：不可见但不算空白，
        // 视为有题干，两路都拼接 OCR 段（豆包同时发图；
        // 与 V952 U+FE1A/U+FE1B 互补）。
        val ocr = "\uFE20\uFE21"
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
    fun dualKey_providerArabic0620SuffixFallsBackDeepSeek() {
        // provider "豆包<U+0620>" / "豆包<U+0621>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //（与 V952 阿拉伯符 U+0617/U+0618 后缀互补）。
        for (provider in listOf("豆包\u0620", "豆包\u0621")) {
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
    fun dualKey_doubaoTripleOghamBase64DegradesCombiningMarkFe20Sends() {
        // 豆包 base64 只有三个 Ogham 空格 U+1680（空白）：退化纯文字、
        // 不发图；base64 只有组合连字符 U+FE20（非空白）：
        // 只判空白不验编码，原样拼进 image_url 发出；DeepSeek
        // 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u1680\u1680\u1680")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\uFE20")
        assertTrue(filler.contains("data:image/jpeg;base64,\uFE20"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\uFE20")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\uFE20"))
    }

    @Test
    fun dualKey_modelCombiningMarksFe22Fe23PreservedBothProvidersNoAuth() {
        // model 名含组合连字符 U+FE22 与 U+FE23：只是普通 model
        // 字段原样发出，两路请求体均不含 Authorization/Bearer
        //（Key 只走请求头；与 V952 U+FE1C/U+FE1D 互补）。
        val model = "ep-mock-953\uFE22\uFE23x"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "题干。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-953"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrArabic0622And0623PreservedBothBodies() {
        // OCR 含阿拉伯符号 U+0622 与阿拉伯符号 U+0623：
        // 非空白、不清洗，两路请求体原样保留并拼接 OCR 段。
        val ocr = "题干\u0622\u0623求解。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-953", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u0622'))
            assertTrue(body.contains('\u0623'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoArabicMark089fBase64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带阿拉伯标记 U+089F（不可见）：
        // 非空白，只判空白不验编码，原样拼进 image_url 发出；
        // DeepSeek 不含该符、不发图（与 V952 U+089A 互补）。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "QUJD\u089F")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\u089F"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\u089F")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u089F"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_languageTagWithCombiningMarkFe20ParsesComplete() {
        // 围栏语言标签写成 json<U+FE20>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断（与 V952 语言标签带 U+FE1A 互补）。
        val text = "```json\uFE20\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingDecupleCloseBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前有十个右方括号：逐个 "{" 尝试仍抠出完整
        // 对象、解析完整；文本以 "]" 开头，不判截断
        //（与 V952 对象前九右方括号互补）。
        val complete = completeJson("化学")
        val text = "]]]]]]]]]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_fullWidthGraveAccentBalancedFallback() {
        // 键值用全角重音符 U+FF40 分隔（{"conclusion"＾"c"}）：
        // 花括号平衡、抠不出合法对象，不判截断，原文单步兜底
        //（与既有箭头/等号/分号/竖线/脱字符/全角竖线/全角波浪线/全角低线/全角右方括号/全角脱字符分隔互补）。
        val text = "{\"conclusion\"\uFF40\"c\"}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_unfinishedFalKeywordValueIsTruncated() {
        // 文本在值处以未写完的关键字 fal 结尾：左花括号多于右
        // 花括号且抠不出合法对象，判截断，原文单步兜底不丢内容
        //（与 V952 未写完的 tr 关键字互补）。
        val text = "{\"conclusion\":fal"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_falseChoiceElementAndNumericContentReturnNull() {
        // choices 元素为布尔 false / content 为数字 42：取
        // content 失败，提取返回 null，不闪退（与 V952
        // choices/message 为布尔 false 及既有 choices 为
        // null/对象/字符串/数字、content 为布尔/null 互补）。
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[false]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":42}}]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_contentTripleOghamReturnsNullTriplePaddedCompleteKeptVerbatim() {
        // content 只有三个 Ogham 空格 U+1680（空白，JSON 内写
        // \u1680 转义）：提取返回 null；content 两侧各带三个包裹
        // 完整对象：提取原样保留两侧空白，解析时 trim 后七段完整。
        assertNull(PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\\u1680\"}}]}"))
        val complete = completeJson("生物")
        val escaped = complete.replace("\\", "\\\\").replace("\"", "\\\"")
        val extracted = PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\\u1680" + escaped + "\\u1680\\u1680\\u1680\"}}]}")
        assertEquals("\u1680\u1680\u1680" + complete + "\u1680\u1680\u1680", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun envelope_contentOnlyCombiningMarkFe20Preserved() {
        // content 只有组合连字符 U+FE20（非空白）：提取原样
        // 返回该符、不判空；解析走原文单步兜底
        //（与 V952 content 只有 U+FE1A 互补）。
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\uFE20"))
        assertEquals("\uFE20", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\uFE20"), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_stepsTripleOghamFilteredCombiningMarkFe20Kept() {
        // steps 中只有三个 Ogham 空格 U+1680 的元素（空白，滤除）与
        // 只有组合连字符 U+FE20 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\\u1680\\u1680\\u1680\",\"\uFE20\",\"第1步\"]}")
        assertEquals(listOf("\uFE20", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_combiningMarkFe21QuestionKeptTripleOghamSubjectMissingOnly() {
        // question 只有组合连字符 U+FE21（非空白）：不算缺失、
        // 原样保留；subject 只有三个 Ogham 空格 U+1680（空白）：
        // 只缺“学科”。
        val json = "{\"question\":\"\uFE21\",\"subject\":\"\\u1680\\u1680\\u1680\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\uFE21", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_arabic0624AndFe20ConclusionPreservedComplete() {
        // conclusion 含阿拉伯字母 U+0624 与 U+FE20：
        // 逐字原样保留，不清洗，七段完整。
        val conclusion = "\u0624答案是 f(1)=2。\uFE20"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u0624'))
        assertTrue(r.conclusion.contains('\uFE20'))
    }

    @Test
    fun parse_scoreArabicMark089dKeptPitfallsArabicMark089eKept() {
        // score_points 中阿拉伯标记 U+089D 元素保留、三 U+1680
        // 元素滤除；pitfalls 中 U+089E 元素保留、三 U+1680
        // 元素滤除。
        val json = "{\"score_points\":[\"\\u1680\\u1680\\u1680\",\"\u089D\",\"p\"]," +
            "\"pitfalls\":[\"\\u1680\\u1680\\u1680\",\"\u089E\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\u089D", "p"), r.scorePoints)
        assertEquals(listOf("\u089E", "f"), r.pitfalls)
    }

    @Test
    fun parse_threeHundredSeventyFivePitfallsOrderPreservedComplete() {
        // pitfalls 共 375 条：条数与首尾顺序原样保留，七段
        // 完整（与既有 500/300 条 score_points、475/425/400/350/250 条
        // pitfalls、100/1000 条 steps 互补）。
        val points = (1..375).joinToString(",") { "\"易错点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":[$points]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(375, r.pitfalls.size)
        assertEquals("易错点1", r.pitfalls.first())
        assertEquals("易错点375", r.pitfalls.last())
    }

    @Test
    fun parse_unknownCombiningMarkFe20KeyIgnoredComplete() {
        // 未知字段的键名是组合连字符 U+FE20：整体忽略，七段
        // 完整且各段值不受影响（与 V952 未知 U+FE1A 键互补）。
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\uFE20\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionGeorgian10d1PreservedComplete() {
        // conclusion 含格鲁吉亚字母 U+10D1：逐字原样保留，
        // 不清洗，七段完整。
        val conclusion = "答案\u10D1是2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u10D1'))
    }

    @Test
    fun parse_analysisCombiningMarksFe24Fe25PreservedComplete() {
        // analysis 含组合连字符 U+FE24/U+FE25：逐字原样保留，
        // 不清洗，七段完整（与 V952 U+FE1E/U+FE1F 互补）。
        val analysis = "先找平面角\uFE24，再求正切\uFE25。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\"," +
            "\"analysis\":\"$analysis\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(analysis, r.analysis)
        assertTrue(r.analysis.contains('\uFE24'))
        assertTrue(r.analysis.contains('\uFE25'))
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_467And468DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 467 / 468：默认分支状态码与服务端信息
        // 同时保留。
        val e467 = PhotoSolveProtocol.mapHttpError(
            467, """{"error":{"message":"mock status four six seven"}}""", "DeepSeek")
        assertTrue(e467.message!!.contains("HTTP 467：mock status four six seven"))
        val e468 = PhotoSolveProtocol.mapHttpError(
            468, """{"error":{"message":"mock status four six eight"}}""", "豆包")
        assertTrue(e468.message!!.contains("HTTP 468：mock status four six eight"))
        assertNotEquals(e467.message, e468.message)
    }

    @Test
    fun http_469And470DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 469 / 470：默认分支状态码与服务端信息
        // 同时保留。
        val e469 = PhotoSolveProtocol.mapHttpError(
            469, """{"error":{"message":"mock status four six nine"}}""", "豆包")
        assertTrue(e469.message!!.contains("HTTP 469：mock status four six nine"))
        val e470 = PhotoSolveProtocol.mapHttpError(
            470, """{"error":{"message":"mock status four seven zero"}}""", "DeepSeek")
        assertTrue(e470.message!!.contains("HTTP 470：mock status four seven zero"))
        assertNotEquals(e469.message, e470.message)
    }

    @Test
    fun http_471And472DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 471 / 472：默认分支状态码与服务端信息
        // 同时保留。
        val e471 = PhotoSolveProtocol.mapHttpError(
            471, """{"error":{"message":"mock status four seven one"}}""", "DeepSeek")
        assertTrue(e471.message!!.contains("HTTP 471：mock status four seven one"))
        val e472 = PhotoSolveProtocol.mapHttpError(
            472, """{"error":{"message":"mock status four seven two"}}""", "豆包")
        assertTrue(e472.message!!.contains("HTTP 472：mock status four seven two"))
        assertNotEquals(e471.message, e472.message)
    }

    @Test
    fun http_473And474DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 473 / 474：默认分支状态码与服务端信息
        // 同时保留。
        val e473 = PhotoSolveProtocol.mapHttpError(
            473, """{"error":{"message":"mock status four seven three"}}""", "豆包")
        assertTrue(e473.message!!.contains("HTTP 473：mock status four seven three"))
        val e474 = PhotoSolveProtocol.mapHttpError(
            474, """{"error":{"message":"mock status four seven four"}}""", "DeepSeek")
        assertTrue(e474.message!!.contains("HTTP 474：mock status four seven four"))
        assertNotEquals(e473.message, e474.message)
    }

    @Test
    fun http_503CombiningMarkFe20OnlyMessageKeptTripleOghamFallsBack() {
        // 默认分支 message 只有组合连字符 U+FE20（非空白）：
        // 原样保留在详情里；只有三个 Ogham 空格 U+1680 时回落
        // 为只剩状态码（与 V952 U+FE1A 保留/双 U+1680 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\uFE20\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\uFE20"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\\u1680\\u1680\\u1680\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503LeadingFe20BodyAndTrailingTripleOghamBodyFallBack() {
        // 默认分支 body 前导 U+FE20（非 JSON 空白）：整体解析
        // 失败，回落为只剩状态码、服务端信息不透传；body 尾带
        // 三个 Ogham 空格 U+1680（非 JSON 空白）同样解析失败
        // 回落（与 V952 前导 U+FE1A 与尾带双 U+1680 回落互补）。
        val leading = PhotoSolveProtocol.mapHttpError(
            503, "\uFE20{\"error\":{\"message\":\"mock wrapped\"}}", "DeepSeek")
        assertTrue(leading.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(leading.message!!.contains("mock wrapped"))
        val trailing = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"mock wrapped\"}}\u1680\u1680\u1680", "豆包")
        assertTrue(trailing.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(trailing.message!!.contains("mock wrapped"))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_syncFailedPlainNetworkDirectInterruptedFe20MessageTimeout() {
        // SyncFailedException 普通 message：按网络错误处理，
        // 详情原样保留；直接 InterruptedIOException 只有
        // U+FE20 的 message：按类型判超时，不看 message
        //（候选 ClosedDirectoryStreamException 探针证实非
        // IOException 不可用，已被 SyncFailedException 顶替；
        // 探针证实其为 IOException 且非
        // InterruptedIOException）。
        val plain = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("mock sync failed"))
        assertTrue(plain.message!!.contains("网络连接失败"))
        assertTrue(plain.message!!.contains("mock sync failed"))
        assertFalse(plain.message!!.contains("请求超时"))
        val interrupted = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException("\uFE20"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, interrupted.message)
    }

    @Test
    fun classify_syncFailedEmptyMessageAndFe20OnlyMessageAreNetwork() {
        // SyncFailedException 空字符串 message：按网络错误
        // 处理，详情回落“未知网络错误”；message 只有
        // 组合连字符 U+FE20（非空白）时详情原样保留该符。
        val emptyMsg = PhotoSolveProtocol.classifyIOException(
            SyncFailedException(""))
        assertTrue(emptyMsg.message!!.contains("网络连接失败"))
        assertTrue(emptyMsg.message!!.contains("未知网络错误"))
        assertFalse(emptyMsg.message!!.contains("请求超时"))
        val selector = PhotoSolveProtocol.classifyIOException(IOException("\uFE20"))
        assertTrue(selector.message!!.contains("网络连接失败"))
        assertTrue(selector.message!!.contains("\uFE20"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, selector.message)
    }

    @Test
    fun classify_combiningMarkFe20AroundTimeoutStillTimeout() {
        // 组合连字符 U+FE20 在 "timeout" 前缀/后缀包裹：仍含
        // ASCII "timeout" 子串，判超时（与插入打断子串的
        // time<U+FE20>out 相对照）。
        val prefix = PhotoSolveProtocol.classifyIOException(
            IOException("\uFE20timeout"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, prefix.message)
        val suffix = PhotoSolveProtocol.classifyIOException(
            IOException("timeout\uFE20"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, suffix.message)
    }

    @Test
    fun classify_timeCombiningMarkFe20OutAndTimedCombiningMarkFe21OutNotTimeout() {
        // "time<U+FE20>out" 与 "timed<U+FE21>out" 都不含 ASCII
        // "timed out"/"timeout" 子串：按网络错误处理，详情原样
        // 保留（与 V952 time<U+FE1A>out/timed<U+FE1B>out 互补）。
        val vsC = PhotoSolveProtocol.classifyIOException(
            IOException("time\uFE20out"))
        assertTrue(vsC.message!!.contains("网络连接失败"))
        assertTrue(vsC.message!!.contains("time\uFE20out"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, vsC.message)
        val vsD = PhotoSolveProtocol.classifyIOException(
            IOException("timed\uFE21out"))
        assertTrue(vsD.message!!.contains("网络连接失败"))
        assertTrue(vsD.message!!.contains("timed\uFE21out"))
        assertFalse(vsD.message!!.contains("请求超时"))
    }

    @Test
    fun classify_georgianBanAndGanTimeoutIsNetworkNotTimeout() {
        // 格鲁吉亚字母拼成的 "ti<U+10D1>eout"（ban 代 m）与
        // "timeou<U+10D2>"（gan 代末尾 t）不含 ASCII
        // "timeout" 子串：按网络错误处理，详情原样保留
        //（与 V952 格鲁吉亚 ti<U+10D0>eout/timeou<U+10E4> 互补）。
        val ini = PhotoSolveProtocol.classifyIOException(
            IOException("ti\u10D1eout"))
        assertTrue(ini.message!!.contains("网络连接失败"))
        assertTrue(ini.message!!.contains("ti\u10D1eout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, ini.message)
        val uni = PhotoSolveProtocol.classifyIOException(
            IOException("timeou\u10D2"))
        assertTrue(uni.message!!.contains("网络连接失败"))
        assertTrue(uni.message!!.contains("timeou\u10D2"))
        assertFalse(uni.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_tripleOghamAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧各三个 Ogham 空格 U+1680：trim 后命中哨兵，model 两侧
        // 同类空白一并 trim 保留 ep 占位，DeepSeek 空 OCR 也
        // 直通 mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-953",
            simulateManualStart(
                "\u1680\u1680\u1680TEST-MOCK\u1680\u1680\u1680", "\u1680\u1680\u1680ep-mock-953\u1680\u1680\u1680",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u1680\u1680\u1680TEST-MOCK\u1680\u1680\u1680", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_quadrupleOghamOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有四个 Ogham 空格 U+1680：trim 后为空，先报未配置
        // Key，优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u1680\u1680\u1680\u1680", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_combiningMarkFe20AroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧组合连字符 U+FE20：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\uFE20TEST-MOCK\uFE20", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\uFE20TEST-MOCK\uFE20", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_combiningMarkFe20OnlyOcrProceedsTripleOghamOcrGated() {
        // OCR 只有组合连字符 U+FE20（非空白）：DeepSeek 放行；
        // OCR 只有三个 Ogham 空格 U+1680（空白）：DeepSeek 被 OCR 门
        // 拦下，豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-953", "", true, "\uFE20", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-953", "", true, "\u1680\u1680\u1680", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-953",
            simulateManualStart("sk-mock-953", "ep-mock-953", true, "\u1680\u1680\u1680", "豆包"))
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
    fun dihedral_unknownCombiningMarkFe20KeyIgnoredExactConclusion() {
        // 未知字段键名为组合连字符 U+FE20：整体忽略，七段
        // 完整，结论精确字符串含“二面角钝角、正切 −√6/3”
        //（减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(extraPart = ",\"\uFE20\":\"x\"")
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
    fun dihedral_tripleOghamBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有三个 Ogham 空格 U+1680 的元素、
        // pitfalls 含同类元素：空白元素滤除后仍为 5 步 / 2 条、
        // 顺序不变，七段完整，结论精确字符串含
        // “二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\\u1680\\u1680\\u1680\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\\u1680\\u1680\\u1680\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_combiningMarkFe20StepElementKeptExactConclusion() {
        // solution_steps 含只有组合连字符 U+FE20 的元素
        //（非空白）：该元素保留、共 6 步，七段完整，结论精确
        // 字符串仍为“二面角钝角、正切 −√6/3。”（减号 U+2212），
        // 无 ASCII "-√"。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\uFE20\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(6, r.solutionSteps.size)
        assertEquals("\uFE20", r.solutionSteps[0])
        assertTrue(r.solutionSteps[1].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
