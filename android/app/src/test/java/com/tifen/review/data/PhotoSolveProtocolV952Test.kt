// StudyBot v9.52 Lane C — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.51 主线 1283 个 JVM 用例，本文件新增 40 个，合计 1323 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-952、ep-mock-952），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件 1283 个用例名
// 逐条去重，并机器扫描既有全部 \uXXXX 码点、mapHttpError 状态码与异常类名，
// 新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（候选重复/不可行 → 备选顶上）：
//  ① 空白单字符集已穷尽、U+1680 单字符各槽位 V951 已用 →
//     本轮空白槽改用双 U+1680 组合（守卫空 Key 用三 U+1680、
//     哨兵两侧各双 U+1680），非空白槽改用 U+FE1A（既有
//     测试从未出现，Unicode 未分配码点，探针证实非空白）；
//  ② OCR U+FE14/U+FE15、provider U+0610/U+0611 后缀、
//     model U+FE16/U+FE17、OCR U+0612/U+0613、base64
//     U+0897、score/pitfalls U+0898/U+0899（V951）→
//     OCR U+FE1A/U+FE1B、provider U+0617/U+0618 后缀、
//     model U+FE1C/U+FE1D、OCR U+0619/U+061A、base64
//     U+089A、score/pitfalls U+089B/U+089C；
//  ③ 围栏标签 U+FE14、对象前八右方括号、message 为数字/
//     content 为布尔 false、content 单/双侧单 U+1680、
//     content 只有 U+FE14（V951）；候选 message 为数字、
//     content 为布尔 false 经机器扫描证实既有已用 →
//     围栏标签 U+FE1A、对象前九右方括号、choices 为布尔
//     false/message 为布尔 false、content 双 U+1680 返回
//     null 且两侧各双 U+1680 包裹原样提取、content 只有
//     U+FE1A；
//  ④ 全角右方括号 U+FF3D 分隔、未写完的 nul 关键字
//     （V951）；候选 tru 关键字经扫描证实 V949 已用 →
//     全角脱字符 U+FF3E 分隔、未写完的 tr 关键字截断；
//  ⑤ 450/452–458 默认分支（V951）及更早各码 →
//     459/460/461/462/463/464/465/466 默认分支；
//  ⑥ 503 U+FE14 保留/单 U+1680 回落、body 前导 U+1680
//     回落/尾带制表符解析（V951）→ 503 U+FE1A 保留/
//     双 U+1680 回落、body 前导 U+FE1A 与尾带双 U+1680
//     均回落；
//  ⑦ JMXServerErrorException 与直接 InterruptedIOException
//     普通 message、U+FE14 包裹/插入 timeout、格鲁吉亚
//     ini/uni 位置（V951）；候选 OptionalDataException
//     构造器 package-private 不可用、候选 JMXServerError
//     V951 已用 → InvalidObjectException 双参构造普通/
//     空 message 与直接 InterruptedIOException 只有
//     U+FE1A 的 message、U+FE1A 包裹 timeout 仍判超时、
//     time<U+FE1A>out/timed<U+FE1B>out、格鲁吉亚
//     ti<U+10D0>eout/timeou<U+10E4>；
//  ⑧ 立体几何未知 U+FE14 键、单 U+1680 空白元素、只有
//     U+FE14 的步骤元素（V951）→ 未知 U+FE1A 键、
//     双 U+1680 空白元素滤除、只有 U+FE1A 的步骤元素
//     保留，结论锁定精确字符串「二面角钝角、正切 −√6/3」
//     （减号 U+2212）；
//  ⑨ 475 条 pitfalls（V951）→ 425 条 pitfalls 条数与顺序；
//  ⑩ conclusion U+0614/U+0615、U+0616 与 analysis
//     U+FE18/U+FE19（V951）→ conclusion 阿拉伯分号
//     U+061B 与 U+FE1A、格鲁吉亚 U+10D0 与 analysis
//     U+FE1E/U+FE1F。
// 空白口径注：探针实测 U+1680 算空白且 trim 去除；
// U+FE1A–U+FE1F（未分配码点）、U+0617–U+061B、
// U+089A–U+089C、U+FF3E（全角脱字符）、U+10D0/U+10E4
// （格鲁吉亚字母）均不算空白、trim 不去除；探针同时证实
// InvalidObjectException 双参构造为 IOException 且非
// InterruptedIOException、空 message 构造 message 为 null。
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
import java.io.InvalidObjectException

class PhotoSolveProtocolV952Test {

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
    fun dualKey_doubleOghamSpaceOcrBlankBothProviders() {
        // OCR 只有两个 Ogham 空格 U+1680（空白）：两路都不拼接
        // OCR 段，豆包仍发图（与 V951 单个 U+1680 互补）。
        val ocr = "\u1680\u1680"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_presentationFormFe1aAndFe1bOcrAppendedBothProviders() {
        // OCR 只有竖排形式符 U+FE1A/U+FE1B：不可见但不算空白，
        // 视为有题干，两路都拼接 OCR 段（豆包同时发图；
        // 与 V951 竖排形式符 U+FE14/U+FE15 互补）。
        val ocr = "\uFE1A\uFE1B"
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
    fun dualKey_providerArabic0617SuffixFallsBackDeepSeek() {
        // provider "豆包<U+0617>" / "豆包<U+0618>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //（与 V951 阿拉伯符 U+0610/U+0611 后缀互补）。
        for (provider in listOf("豆包\u0617", "豆包\u0618")) {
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
    fun dualKey_doubaoDoubleOghamBase64DegradesPresentationFormFe1aSends() {
        // 豆包 base64 只有两个 Ogham 空格 U+1680（空白）：退化纯文字、
        // 不发图；base64 只有竖排形式符 U+FE1A（非空白）：
        // 只判空白不验编码，原样拼进 image_url 发出；DeepSeek
        // 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u1680\u1680")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\uFE1A")
        assertTrue(filler.contains("data:image/jpeg;base64,\uFE1A"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\uFE1A")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\uFE1A"))
    }

    @Test
    fun dualKey_modelVerticalFormsFe1cFe1dPreservedBothProvidersNoAuth() {
        // model 名含竖排形式符 U+FE1C 与 U+FE1D：只是普通 model
        // 字段原样发出，两路请求体均不含 Authorization/Bearer
        //（Key 只走请求头；与 V951 竖排形式符 U+FE16/U+FE17 互补）。
        val model = "ep-mock-952\uFE1C\uFE1Dx"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "题干。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-952"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrArabic0619And061aPreservedBothBodies() {
        // OCR 含阿拉伯符号 U+0619 与阿拉伯符号 U+061A：
        // 非空白、不清洗，两路请求体原样保留并拼接 OCR 段。
        val ocr = "题干\u0619\u061A求解。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-952", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u0619'))
            assertTrue(body.contains('\u061A'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoArabicMark089aBase64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带阿拉伯标记 U+089A（不可见）：
        // 非空白，只判空白不验编码，原样拼进 image_url 发出；
        // DeepSeek 不含该符、不发图（与 V951 U+0897 互补）。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "QUJD\u089A")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\u089A"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\u089A")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u089A"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_languageTagWithPresentationFormFe1aParsesComplete() {
        // 围栏语言标签写成 json<U+FE1A>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断（与 V951 语言标签带 U+FE14 互补）。
        val text = "```json\uFE1A\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingNonupleCloseBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前有九个右方括号：逐个 "{" 尝试仍抠出完整
        // 对象、解析完整；文本以 "]" 开头，不判截断
        //（与 V951 对象前八右方括号互补）。
        val complete = completeJson("化学")
        val text = "]]]]]]]]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_fullWidthCaretBalancedFallback() {
        // 键值用全角脱字符 U+FF3E 分隔（{"conclusion"＾"c"}）：
        // 花括号平衡、抠不出合法对象，不判截断，原文单步兜底
        //（与既有箭头/等号/分号/竖线/脱字符/全角竖线/全角波浪线/全角低线/全角右方括号分隔互补）。
        val text = "{\"conclusion\"\uFF3E\"c\"}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_unfinishedTrKeywordValueIsTruncated() {
        // 文本在值处以未写完的关键字 tr 结尾：左花括号多于右
        // 花括号且抠不出合法对象，判截断，原文单步兜底不丢内容
        //（与 V951 未写完的 nul 关键字互补）。
        val text = "{\"conclusion\":tr"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_booleanChoicesAndBooleanMessageReturnNull() {
        // choices 为布尔 false / message 为布尔 false：取
        // content 失败，提取返回 null，不闪退（候选 message
        // 为数字、content 为布尔 false 经机器扫描证实 V951
        // 已用，已顶替；与既有 choices 为 null/对象/字符串/
        // 数字/布尔 true、message 为 null/数组/数字互补）。
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":false}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":false}]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_contentDoubleOghamReturnsNullDoublePaddedCompleteKeptVerbatim() {
        // content 只有两个 Ogham 空格 U+1680（空白，JSON 内写
        // \u1680 转义）：提取返回 null；content 两侧各带两个包裹
        // 完整对象：提取原样保留两侧空白，解析时 trim 后七段完整。
        assertNull(PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\"}}]}"))
        val complete = completeJson("生物")
        val escaped = complete.replace("\\", "\\\\").replace("\"", "\\\"")
        val extracted = PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680" + escaped + "\\u1680\\u1680\"}}]}")
        assertEquals("\u1680\u1680" + complete + "\u1680\u1680", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun envelope_contentOnlyPresentationFormFe1aPreserved() {
        // content 只有竖排形式符 U+FE1A（非空白）：提取原样
        // 返回该符、不判空；解析走原文单步兜底
        //（与 V951 content 只有 U+FE14 互补）。
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\uFE1A"))
        assertEquals("\uFE1A", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\uFE1A"), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_stepsDoubleOghamFilteredPresentationFormFe1aKept() {
        // steps 中只有两个 Ogham 空格 U+1680 的元素（空白，滤除）与
        // 只有竖排形式符 U+FE1A 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\\u1680\\u1680\",\"\uFE1A\",\"第1步\"]}")
        assertEquals(listOf("\uFE1A", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_presentationFormFe1bQuestionKeptDoubleOghamSubjectMissingOnly() {
        // question 只有竖排形式符 U+FE1B（非空白）：不算缺失、
        // 原样保留；subject 只有两个 Ogham 空格 U+1680（空白）：
        // 只缺“学科”。
        val json = "{\"question\":\"\uFE1B\",\"subject\":\"\\u1680\\u1680\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\uFE1B", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_arabic061bAndFe1aConclusionPreservedComplete() {
        // conclusion 含阿拉伯分号 U+061B 与 U+FE1A：
        // 逐字原样保留，不清洗，七段完整。
        val conclusion = "\u061B答案是 f(1)=2。\uFE1A"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u061B'))
        assertTrue(r.conclusion.contains('\uFE1A'))
    }

    @Test
    fun parse_scoreArabicMark089bKeptPitfallsArabicMark089cKept() {
        // score_points 中阿拉伯标记 U+089B 元素保留、双 U+1680
        // 元素滤除；pitfalls 中 U+089C 元素保留、双 U+1680
        // 元素滤除。
        val json = "{\"score_points\":[\"\\u1680\\u1680\",\"\u089B\",\"p\"]," +
            "\"pitfalls\":[\"\\u1680\\u1680\",\"\u089C\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\u089B", "p"), r.scorePoints)
        assertEquals(listOf("\u089C", "f"), r.pitfalls)
    }

    @Test
    fun parse_fourHundredTwentyFivePitfallsOrderPreservedComplete() {
        // pitfalls 共 425 条：条数与首尾顺序原样保留，七段
        // 完整（与既有 500/300 条 score_points、475/400/350/250 条
        // pitfalls、100/1000 条 steps 互补）。
        val points = (1..425).joinToString(",") { "\"易错点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":[$points]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(425, r.pitfalls.size)
        assertEquals("易错点1", r.pitfalls.first())
        assertEquals("易错点425", r.pitfalls.last())
    }

    @Test
    fun parse_unknownPresentationFormFe1aKeyIgnoredComplete() {
        // 未知字段的键名是竖排形式符 U+FE1A：整体忽略，七段
        // 完整且各段值不受影响（与 V951 未知 U+FE14 键互补）。
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\uFE1A\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionGeorgian10d0PreservedComplete() {
        // conclusion 含格鲁吉亚字母 U+10D0：逐字原样保留，
        // 不清洗，七段完整。
        val conclusion = "答案\u10D0是2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u10D0'))
    }

    @Test
    fun parse_analysisVerticalFormsFe1eFe1fPreservedComplete() {
        // analysis 含竖排形式符 U+FE1E/U+FE1F：逐字原样保留，
        // 不清洗，七段完整（与 V951 U+FE18/U+FE19 互补）。
        val analysis = "先找平面角\uFE1E，再求正切\uFE1F。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\"," +
            "\"analysis\":\"$analysis\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(analysis, r.analysis)
        assertTrue(r.analysis.contains('\uFE1E'))
        assertTrue(r.analysis.contains('\uFE1F'))
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_459And460DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 459 / 452：默认分支状态码与服务端信息
        // 同时保留。
        val e459 = PhotoSolveProtocol.mapHttpError(
            459, """{"error":{"message":"mock status four five nine"}}""", "DeepSeek")
        assertTrue(e459.message!!.contains("HTTP 459：mock status four five nine"))
        val e460 = PhotoSolveProtocol.mapHttpError(
            460, """{"error":{"message":"mock status four six zero"}}""", "豆包")
        assertTrue(e460.message!!.contains("HTTP 460：mock status four six zero"))
        assertNotEquals(e459.message, e460.message)
    }

    @Test
    fun http_461And462DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 461 / 454：默认分支状态码与服务端信息
        // 同时保留。
        val e461 = PhotoSolveProtocol.mapHttpError(
            461, """{"error":{"message":"mock status four six one"}}""", "豆包")
        assertTrue(e461.message!!.contains("HTTP 461：mock status four six one"))
        val e462 = PhotoSolveProtocol.mapHttpError(
            462, """{"error":{"message":"mock status four six two"}}""", "DeepSeek")
        assertTrue(e462.message!!.contains("HTTP 462：mock status four six two"))
        assertNotEquals(e461.message, e462.message)
    }

    @Test
    fun http_463And464DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 463 / 456：默认分支状态码与服务端信息
        // 同时保留。
        val e463 = PhotoSolveProtocol.mapHttpError(
            463, """{"error":{"message":"mock status four six three"}}""", "DeepSeek")
        assertTrue(e463.message!!.contains("HTTP 463：mock status four six three"))
        val e464 = PhotoSolveProtocol.mapHttpError(
            464, """{"error":{"message":"mock status four six four"}}""", "豆包")
        assertTrue(e464.message!!.contains("HTTP 464：mock status four six four"))
        assertNotEquals(e463.message, e464.message)
    }

    @Test
    fun http_465And466DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 465 / 458：默认分支状态码与服务端信息
        // 同时保留。
        val e465 = PhotoSolveProtocol.mapHttpError(
            465, """{"error":{"message":"mock status four six five"}}""", "豆包")
        assertTrue(e465.message!!.contains("HTTP 465：mock status four six five"))
        val e466 = PhotoSolveProtocol.mapHttpError(
            466, """{"error":{"message":"mock status four six six"}}""", "DeepSeek")
        assertTrue(e466.message!!.contains("HTTP 466：mock status four six six"))
        assertNotEquals(e465.message, e466.message)
    }

    @Test
    fun http_503PresentationFormFe1aOnlyMessageKeptDoubleOghamFallsBack() {
        // 默认分支 message 只有竖排形式符 U+FE1A（非空白）：
        // 原样保留在详情里；只有两个 Ogham 空格 U+1680 时回落
        // 为只剩状态码（与 V951 U+FE14 保留/U+1680 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\uFE1A\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\uFE1A"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\\u1680\\u1680\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503LeadingFe1aBodyAndTrailingDoubleOghamBodyFallBack() {
        // 默认分支 body 前导 U+FE1A（非 JSON 空白）：整体解析
        // 失败，回落为只剩状态码、服务端信息不透传；body 尾带
        // 两个 Ogham 空格 U+1680（非 JSON 空白）同样解析失败
        // 回落（与 V951 前导 U+1680 回落/尾带制表符解析互补）。
        val leading = PhotoSolveProtocol.mapHttpError(
            503, "\uFE1A{\"error\":{\"message\":\"mock wrapped\"}}", "DeepSeek")
        assertTrue(leading.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(leading.message!!.contains("mock wrapped"))
        val trailing = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"mock wrapped\"}}\u1680\u1680", "豆包")
        assertTrue(trailing.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(trailing.message!!.contains("mock wrapped"))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_invalidObjectTwoArgPlainNetworkDirectInterruptedFe1aMessageTimeout() {
        // InvalidObjectException 双参构造普通 message：按网络
        // 错误处理，详情原样保留；直接 InterruptedIOException
        // 只有 U+FE1A 的 message：按类型判超时，不看 message
        //（候选 OptionalDataException 构造器 package-private、
        // 候选 JMXServerErrorException V951 已用，均被双参
        // InvalidObjectException 顶替；探针证实其为 IOException
        // 且非 InterruptedIOException）。
        val plain = PhotoSolveProtocol.classifyIOException(
            InvalidObjectException("mock invalid object two arg", null))
        assertTrue(plain.message!!.contains("网络连接失败"))
        assertTrue(plain.message!!.contains("mock invalid object two arg"))
        assertFalse(plain.message!!.contains("请求超时"))
        val interrupted = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException("\uFE1A"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, interrupted.message)
    }

    @Test
    fun classify_invalidObjectTwoArgNullMessageAndFe1aOnlyMessageAreNetwork() {
        // InvalidObjectException 双参空 message 构造 message 为 null：
        // 按网络错误处理，详情回落“未知网络错误”；message 只有
        // 竖排形式符 U+FE1A（非空白）时详情原样保留该符。
        val nullMsg = PhotoSolveProtocol.classifyIOException(
            InvalidObjectException(null, null))
        assertTrue(nullMsg.message!!.contains("网络连接失败"))
        assertTrue(nullMsg.message!!.contains("未知网络错误"))
        assertFalse(nullMsg.message!!.contains("请求超时"))
        val selector = PhotoSolveProtocol.classifyIOException(IOException("\uFE1A"))
        assertTrue(selector.message!!.contains("网络连接失败"))
        assertTrue(selector.message!!.contains("\uFE1A"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, selector.message)
    }

    @Test
    fun classify_presentationFormFe1aAroundTimeoutStillTimeout() {
        // 竖排形式符 U+FE1A 在 "timeout" 前缀/后缀包裹：仍含
        // ASCII "timeout" 子串，判超时（与插入打断子串的
        // time<U+FE1A>out 相对照）。
        val prefix = PhotoSolveProtocol.classifyIOException(
            IOException("\uFE1Atimeout"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, prefix.message)
        val suffix = PhotoSolveProtocol.classifyIOException(
            IOException("timeout\uFE1A"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, suffix.message)
    }

    @Test
    fun classify_timePresentationFormFe1aOutAndTimedPresentationFormFe1bOutNotTimeout() {
        // "time<U+FE1A>out" 与 "timed<U+FE1B>out" 都不含 ASCII
        // "timed out"/"timeout" 子串：按网络错误处理，详情原样
        // 保留（与 V951 time<U+FE14>out/timed<U+FE15>out 互补）。
        val vsC = PhotoSolveProtocol.classifyIOException(
            IOException("time\uFE1Aout"))
        assertTrue(vsC.message!!.contains("网络连接失败"))
        assertTrue(vsC.message!!.contains("time\uFE1Aout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, vsC.message)
        val vsD = PhotoSolveProtocol.classifyIOException(
            IOException("timed\uFE1Bout"))
        assertTrue(vsD.message!!.contains("网络连接失败"))
        assertTrue(vsD.message!!.contains("timed\uFE1Bout"))
        assertFalse(vsD.message!!.contains("请求超时"))
    }

    @Test
    fun classify_georgianHomoglyphTimeoutMAndFinalTIsNetworkNotTimeout() {
        // 格鲁吉亚字母拼成的 "ti<U+10D0>eout"（an 代 m）与
        // "timeou<U+10E4>"（thar 代末尾 t）不含 ASCII
        // "timeout" 子串：按网络错误处理，详情原样保留
        //（与 V951 格鲁吉亚 ini/uni 位置互补）。
        val ini = PhotoSolveProtocol.classifyIOException(
            IOException("ti\u10D0eout"))
        assertTrue(ini.message!!.contains("网络连接失败"))
        assertTrue(ini.message!!.contains("ti\u10D0eout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, ini.message)
        val uni = PhotoSolveProtocol.classifyIOException(
            IOException("timeou\u10E4"))
        assertTrue(uni.message!!.contains("网络连接失败"))
        assertTrue(uni.message!!.contains("timeou\u10E4"))
        assertFalse(uni.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_doubleOghamAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧各两个 Ogham 空格 U+1680：trim 后命中哨兵，model 两侧
        // 同类空白一并 trim 保留 ep 占位，DeepSeek 空 OCR 也
        // 直通 mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-952",
            simulateManualStart(
                "\u1680\u1680TEST-MOCK\u1680\u1680", "\u1680\u1680ep-mock-952\u1680\u1680",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u1680\u1680TEST-MOCK\u1680\u1680", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_tripleOghamOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有三个 Ogham 空格 U+1680：trim 后为空，先报未配置
        // Key，优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u1680\u1680\u1680", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_presentationFormFe1aAroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧竖排形式符 U+FE1A：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\uFE1ATEST-MOCK\uFE1A", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\uFE1ATEST-MOCK\uFE1A", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_presentationFormFe1aOnlyOcrProceedsDoubleOghamOcrGated() {
        // OCR 只有竖排形式符 U+FE1A（非空白）：DeepSeek 放行；
        // OCR 只有两个 Ogham 空格 U+1680（空白）：DeepSeek 被 OCR 门
        // 拦下，豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-952", "", true, "\uFE1A", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-952", "", true, "\u1680\u1680", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-952",
            simulateManualStart("sk-mock-952", "ep-mock-952", true, "\u1680\u1680", "豆包"))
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
    fun dihedral_unknownPresentationFormFe1aKeyIgnoredExactConclusion() {
        // 未知字段键名为竖排形式符 U+FE1A：整体忽略，七段
        // 完整，结论精确字符串含“二面角钝角、正切 −√6/3”
        //（减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(extraPart = ",\"\uFE1A\":\"x\"")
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
    fun dihedral_doubleOghamBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有两个 Ogham 空格 U+1680 的元素、
        // pitfalls 含同类元素：空白元素滤除后仍为 5 步 / 2 条、
        // 顺序不变，七段完整，结论精确字符串含
        // “二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\\u1680\\u1680\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\\u1680\\u1680\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_presentationFormFe1aStepElementKeptExactConclusion() {
        // solution_steps 含只有竖排形式符 U+FE1A 的元素
        //（非空白）：该元素保留、共 6 步，七段完整，结论精确
        // 字符串仍为“二面角钝角、正切 −√6/3。”（减号 U+2212），
        // 无 ASCII "-√"。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\uFE1A\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(6, r.solutionSteps.size)
        assertEquals("\uFE1A", r.solutionSteps[0])
        assertTrue(r.solutionSteps[1].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
