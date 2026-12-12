// StudyBot v9.71 Lane E — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.70 主线 2043 个 JVM 用例，本文件新增 40 个，合计 2083 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7（拍照/相册识别后的数理化生典型
// OCR 题干：导数极值/牛顿第二定律/锌与稀盐酸/两对基因自交，含 OCR 噪声字符）/
// 截断与围栏边界 7 / 解析类型宽容与公式渲染保留 8 / HTTP 错误组合 6 /
// IOException 分类（异常/超时）5 / 手动开始守卫顺序（无 Key 降级、哨兵、
// OCR 门）4 / 立体几何七段结构 3（结论锁定「二面角钝角、正切 −√6/3」，
// 减号 U+2212）。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-971、ep-mock-971），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件用例名逐条去重，
// 并机器扫描既有全部 \\uXXXX 码点、mapHttpError 状态码、计数与异常类名，
// 新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（V970 槽位 → 本轮槽位，机器扫描证实新槽位未用）：
//  ① 空白槽二十一 U+1680 组合（V970）→ 二十二 U+1680 组合
//     （守卫空 Key 用二十三 U+1680、哨兵两侧各二十二 U+1680）；
//     非空白槽西里尔字母 U+04B9–U+04BE（V970）→
//     西里尔字母 U+04BF–U+04C4（扫描证实既有测试从未出现）；
//  ② OCR/provider/model/base64/score/pitfalls 槽位整体前移
//     （U+04BF–U+04C4、U+067A–U+067E、U+08D3/U+08D4/U+08D5）；
//  ③ 围栏标签 U+04BF、对象前二十八右方括号（28 连括号扫描未用）、
//     choices 元素为负小数 -20.9/content 为小数 0.97（0.96 已在
//     V970 用过，跳过）、content 二十二 U+1680
//     返回 null 且两侧各二十二 U+1680 包裹原样提取、
//     content 只有 U+04BF；
//  ④ 全角句号 U+FF0E 分隔、未写完的大写指数 13E+ 截断
//     （12E+ 已在 V970 用过，改 13E+）；
//  ⑤ 651–658 默认分支（机器扫描证实从未用作 mapHttpError 状态码）；
//  ⑥ 503 U+04BF 保留/二十二 U+1680 回落、body 前导 U+04BF
//     与尾带二十二 U+1680 均回落；
//  ⑦ SyncFailedException 只有 U+04BF 的 message、timeout 子串
//     message、二十二 U+1680 message 详情保留、直接
//     InterruptedIOException 只有 U+04BF 的 message、U+04BF
//     包裹/插入 timeout、亚美尼亚 ti<U+0537>eout/timeou<U+0538>
//     （顺延 V970 的 U+0535/U+0536 下一组）；
//  ⑧ 立体几何未知 U+04BF 键/二十二 U+1680 空白元素/U+04BF 步骤元素，
//     结论锁定精确字符串「二面角钝角、正切 −√6/3」（减号 U+2212）；
//  ⑨ 59 条 pitfalls（扫描证实 (1..59) 计数未用）；
//  ⑩ conclusion U+067E 与 U+04BF、韩文字母 U+1104、
//     analysis U+04C3/U+04C4。
// 空白口径注：探针实测（JDK 21 Character.isWhitespace/isSpaceChar）
// U+1680 算空白；U+04BF–U+04C4、U+067A–U+067E、
// U+08D3/U+08D4/U+08D5、U+FF0E、U+0537/U+0538/U+1104
// 均不算空白、trim 不去除；SyncFailedException 为 IOException。
// JSON 文本内的 U+1680 一律写 \\u1680\\u1680 转义（不写裸空格类字符）。
// 注：本轮字符在 iOS Foundation whitespacesAndNewlines 下口径与
// 安卓一致（U+1680 在集合内、其余不在），本轮无新增双端分歧。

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

class PhotoSolveProtocolV971Test {

    // 与 PhotoSolveService.solve 开头守卫同序的本地复刻［纯 JVM，不联网）：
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

    // ================= A. 双 Key 请求构造［7） =================

    @Test
    fun dualKey_vigintiduupleOghamSpaceOcrBlankBothProviders() {
        // OCR 只有二十二个 Ogham 空格 U+1680［空白）：两路都不拼接
        // OCR 段，豆包仍发图［与 V970 二十一 U+1680 互补）。
        val ocr = "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_cyrillicLetter04bfAnd04c0OcrAppendedBothProviders() {
        // OCR 只有西里尔字母 U+04BF/U+04C0：不可见但不算空白，
        // 视为有题干，两路都拼接 OCR 段［豆包同时发图；
        // 与 V970 U+04B9/U+04BA 互补）。
        val ocr = "\u04BF\u04C0"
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
    fun dualKey_providerArabic067ASuffixFallsBackDeepSeek() {
        // provider "豆包<U+067A>" / "豆包<U+067B>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //［与 V970 阿拉伯符 U+0675/U+0676 后缀互补）。
        for (provider in listOf("豆包\u067A", "豆包\u067B")) {
            assertEquals(
                "https://api.deepseek.com/chat/completions",
                PhotoSolveProtocol.endpointUrl(provider))
            assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(provider))
            val body = PhotoSolveProtocol.buildRequestJson(
                provider, PhotoSolveProtocol.defaultModel(provider), "生物：AaBb 两对基因自交，(1)求双显性比例；(2)求一显一隐比例。", "QUJD")
            assertFalse(body.contains("image_url"))
            assertTrue(body.contains("生物：AaBb 两对基因自交，(1)求双显性比例；(2)求一显一隐比例。"))
        }
    }

    @Test
    fun dualKey_doubaoVigintiDuupleOghamBase64DegradesCyrillicLetter04bfSends() {
        // 豆包 base64 只有二十二个 Ogham 空格 U+1680［空白）：退化纯文字、
        // 不发图；base64 只有西里尔字母 U+04BF［非空白）：
        // 只判空白不验编码，原样拼进 image_url 发出；DeepSeek
        // 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u04BF")
        assertTrue(filler.contains("data:image/jpeg;base64,\u04BF"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\u04BF")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u04BF"))
    }

    @Test
    fun dualKey_modelCyrillicLetters04c104c2PreservedBothProvidersNoAuth() {
        // model 名含西里尔字母 U+04C1 与 U+04C2：只是普通 model
        // 字段原样发出，两路请求体均不含 Authorization/Bearer
        //［Key 只走请求头；与 V970 U+04BB/U+04BC 互补）。
        val model = "ep-mock-971\u04C1\u04C2x"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "数学：f(x)=x³-108x，(1)求单调区间；(2)求极值。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "数学：f(x)=x³-108x，(1)求单调区间；(2)求极值。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-971"))
            // 流式关闭锁定：两路均为非流式请求。
            assertTrue(body.contains("\"stream\":false"))
            assertFalse(body.contains("\"stream\":true"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrArabic067CAnd067DPreservedBothBodies() {
        // OCR 含阿拉伯符号 U+067C 与阿拉伯字母 U+067D：
        // 非空白、不清洗，两路请求体原样保留并拼接 OCR 段。
        val ocr = "化学：Zn+2HCl=ZnCl₂+H₂↑\u067C\u067D求氢气体积。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-971", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u067C'))
            assertTrue(body.contains('\u067D'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoArabicMark08d5Base64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带阿拉伯字母 U+08D5：
        // 非空白，只判空白不验编码，原样拼进 image_url 发出；
        // DeepSeek 不含该符、不发图［与 V970 U+08D2 互补）。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "物理：如图所示，F=ma，m=7kg，F=56N，(1)求 a；(2)若图缺失请提示补图。", "QUJD\u08D5")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\u08D5"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\u08D5")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u08D5"))
    }

    // ================= B. 截断 / 围栏边界［7） =================

    @Test
    fun fence_languageTagWithCyrillicLetter04bfParsesComplete() {
        // 围栏语言标签写成 json<U+04BF>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断［与 V970 语言标签带 U+04B9 互补）。
        val text = "```json\u04BF\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingVigintiOctupleCloseBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前有二十八个右方括号：逐个 "{" 尝试仍抠出完整
        // 对象、解析完整；文本以 "]" 开头，不判截断
        //［与 V970 对象前二十七右方括号互补）。
        val complete = completeJson("化学")
        val text = "]]]]]]]]]]]]]]]]]]]]]]]]]]]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_fullWidthFullStopBalancedFallback() {
        // 键值用全角句号 U+FF0E 分隔［{"conclusion"＋"c"}）：
        // 花括号平衡、抠不出合法对象，不判截断，原文单步兜底
        //［与既有箭头/等号/分号/竖线/脱字符/全角竖线/全角波浪线/全角低线/全角右方括号/全角脱字符/全角重音符/全角小于号/全角大于号/全角等号/全角叹号/全角星号/全角连字符分隔互补）。
        val text = "{\"conclusion\"\uFF0E\"c\"}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_unfinishedThirteenUpperExponentPlusValueIsTruncated() {
        // 文本在值处以未写完的大写指数 13E+ 结尾：左花括号多于右
        // 花括号且抠不出合法对象，判截断，原文单步兜底不丢内容
        //［与 V970 未写完的指数 12E+ 互补；既有关键字前缀已穷尽，改用指数截断）。
        val text = "{\"conclusion\":13E+"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_negativeDecimal209ChoiceElementAndDecimal097ContentReturnNull() {
        // choices 元素为负小数 -20.9 / content 为小数 0.97：取
        // content 失败，提取返回 null，不闪退［与 V970
        // choices 元素为负小数 -19.9/content 为小数 0.96 及既有
        // choices 为 null/对象/字符串/整数、content 为
        // 布尔/null/数组/对象 互补）。
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[-20.9]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":0.97}}]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_contentVigintiDuupleOghamReturnsNullVigintiDuuplePaddedCompleteKeptVerbatim() {
        // content 只有二十二个 Ogham 空格 U+1680［空白，JSON 内写
        // \u1680\u1680\u1680\u1680 转义）：提取返回 null；content 两侧各带二十二个包裹
        // 完整对象：提取原样保留两侧空白，解析时 trim 后七段完整。
        assertNull(PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}]}"))
        val complete = completeJson("生物")
        val escaped = complete.replace("\\", "\\\\").replace("\"", "\\\"")
        val extracted = PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680" + escaped + "\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}]}")
        assertEquals("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680" + complete + "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun envelope_contentOnlyCyrillicLetter04bfPreserved() {
        // content 只有西里尔字母 U+04BF［非空白）：提取原样
        // 返回该符、不判空；解析走原文单步兜底
        //［与 V970 content 只有 U+04B9 互补）。
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\u04BF"))
        assertEquals("\u04BF", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\u04BF"), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    // ================= C. 解析类型宽容［8） =================

    @Test
    fun parse_stepsVigintiDuupleOghamFilteredCyrillicLetter04bfKept() {
        // steps 中只有二十二个 Ogham 空格 U+1680 的元素［空白，滤除）与
        // 只有西里尔字母 U+04BF 的元素［非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u04BF\",\"第1步\"]}")
        assertEquals(listOf("\u04BF", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_cyrillicLetter04c0QuestionKeptVigintiDuupleOghamSubjectMissingOnly() {
        // question 只有西里尔字母 U+04C0［非空白）：不算缺失、
        // 原样保留；subject 只有二十二个 Ogham 空格 U+1680［空白）：
        // 只缺“学科”。
        val json = "{\"question\":\"\u04C0\",\"subject\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\u04C0", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_arabic067EAnd04bfConclusionPreservedComplete() {
        // conclusion 含阿拉伯符号 U+067E 与 U+04BF：
        // 逐字原样保留，不清洗，七段完整。
        val conclusion = "\u067E答案是 f(1)=2。\u04BF"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u067E'))
        assertTrue(r.conclusion.contains('\u04BF'))
    }

    @Test
    fun parse_scoreArabicMark08d3KeptPitfallsArabicMark08d4Kept() {
        // score_points 中阿拉伯字母 U+08D3 元素保留、二十二 U+1680
        // 元素滤除；pitfalls 中 U+08D4 元素保留、二十二 U+1680
        // 元素滤除。
        val json = "{\"score_points\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u08D3\",\"p\"]," +
            "\"pitfalls\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u08D4\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\u08D3", "p"), r.scorePoints)
        assertEquals(listOf("\u08D4", "f"), r.pitfalls)
    }

    @Test
    fun parse_fiftyNinePitfallsOrderPreservedComplete() {
        // pitfalls 共 59 条：条数与首尾顺序原样保留，七段
        // 完整［与既有 500/300 条 score_points、512/425/400/350/250/175/150/125 条
        // pitfalls、100/1000 条 steps 互补）。
        val points = (1..59).joinToString(",") { "\"易错点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":[$points]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(59, r.pitfalls.size)
        assertEquals("易错点1", r.pitfalls.first())
        assertEquals("易错点59", r.pitfalls.last())
    }

    @Test
    fun parse_unknownCyrillicLetter04bfKeyIgnoredComplete() {
        // 未知字段的键名是西里尔字母 U+04BF：整体忽略，七段
        // 完整且各段值不受影响［与 V970 未知 U+04B9 键互补）。
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\u04BF\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionHangul1104PreservedComplete() {
        // conclusion 含韩文字母 U+1104：逐字原样保留，
        // 不清洗，七段完整。
        val conclusion = "答案\u1104是2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u1104'))
    }

    @Test
    fun parse_analysisCyrillicLetters04c304C4PreservedComplete() {
        // analysis 含西里尔字母 U+04C3/U+04C4：逐字原样保留，
        // 不清洗，七段完整［与 V970 U+04BD/U+04BE 互补）。
        val analysis = "先找平面角\u04C3，再求正切\u04C4。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\"," +
            "\"analysis\":\"$analysis\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(analysis, r.analysis)
        assertTrue(r.analysis.contains('\u04C3'))
        assertTrue(r.analysis.contains('\u04C4'))
    }

    // ================= D. HTTP 错误组合［6） =================

    @Test
    fun http_651And652DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 651 / 652：默认分支状态码与服务端信息
        // 同时保留。
        val e643 = PhotoSolveProtocol.mapHttpError(
            651, """{"error":{"message":"mock status six five one"}}""", "DeepSeek")
        assertTrue(e643.message!!.contains("HTTP 651：mock status six five one"))
        val e644 = PhotoSolveProtocol.mapHttpError(
            652, """{"error":{"message":"mock status six five two"}}""", "豆包")
        assertTrue(e644.message!!.contains("HTTP 652：mock status six five two"))
        assertNotEquals(e643.message, e644.message)
    }

    @Test
    fun http_653And654DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 653 / 654：默认分支状态码与服务端信息
        // 同时保留。
        val e645 = PhotoSolveProtocol.mapHttpError(
            653, """{"error":{"message":"mock status six five three"}}""", "豆包")
        assertTrue(e645.message!!.contains("HTTP 653：mock status six five three"))
        val e646 = PhotoSolveProtocol.mapHttpError(
            654, """{"error":{"message":"mock status six five four"}}""", "DeepSeek")
        assertTrue(e646.message!!.contains("HTTP 654：mock status six five four"))
        assertNotEquals(e645.message, e646.message)
    }

    @Test
    fun http_655And656DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 655 / 656：默认分支状态码与服务端信息
        // 同时保留。
        val e647 = PhotoSolveProtocol.mapHttpError(
            655, """{"error":{"message":"mock status six five five"}}""", "DeepSeek")
        assertTrue(e647.message!!.contains("HTTP 655：mock status six five five"))
        val e648 = PhotoSolveProtocol.mapHttpError(
            656, """{"error":{"message":"mock status six five six"}}""", "豆包")
        assertTrue(e648.message!!.contains("HTTP 656：mock status six five six"))
        assertNotEquals(e647.message, e648.message)
    }

    @Test
    fun http_657And658DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 657 / 658：默认分支状态码与服务端信息
        // 同时保留。
        val e649 = PhotoSolveProtocol.mapHttpError(
            657, """{"error":{"message":"mock status six five seven"}}""", "豆包")
        assertTrue(e649.message!!.contains("HTTP 657：mock status six five seven"))
        val e650 = PhotoSolveProtocol.mapHttpError(
            658, """{"error":{"message":"mock status six five eight"}}""", "DeepSeek")
        assertTrue(e650.message!!.contains("HTTP 658：mock status six five eight"))
        assertNotEquals(e649.message, e650.message)
    }

    @Test
    fun http_503CyrillicLetter04bfOnlyMessageKeptVigintiDuupleOghamFallsBack() {
        // 默认分支 message 只有西里尔字母 U+04BF［非空白）：
        // 原样保留在详情里；只有二十二个 Ogham 空格 U+1680 时回落
        // 为只剩状态码［与 V970 U+04B9 保留/二十一 U+1680 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u04BF\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\u04BF"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503Leading04bfBodyAndTrailingVigintiDuupleOghamBodyFallBack() {
        // 默认分支 body 前导 U+04BF［非 JSON 空白）：整体解析
        // 失败，回落为只剩状态码、服务端信息不透传；body 尾带
        // 二十二个 Ogham 空格 U+1680［非 JSON 空白）同样解析失败
        // 回落［与 V970 前导 U+04B9 与尾带二十一 U+1680 回落互补）。
        val leading = PhotoSolveProtocol.mapHttpError(
            503, "\u04BF{\"error\":{\"message\":\"mock wrapped\"}}", "DeepSeek")
        assertTrue(leading.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(leading.message!!.contains("mock wrapped"))
        val trailing = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"mock wrapped\"}}\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680", "豆包")
        assertTrue(trailing.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(trailing.message!!.contains("mock wrapped"))
    }

    // ================= E. IOException 分类［5） =================

    @Test
    fun classify_syncFailed04bfOnlyMessageNetworkDirectInterrupted04bfTimeout() {
        // SyncFailedException 只有 U+04BF 的 message：按网络
        // 错误处理，详情原样保留该符；直接
        // InterruptedIOException 只有 U+04BF 的 message：
        // 按类型判超时，不看 message［与 V970
        // SyncFailedException 只有 U+04B9 的 message、直接
        // InterruptedIOException 只有 U+04B9 的 message 互补；
        // 候选 OptionalDataException 构造器包级私有、
        // ActivationException 在 JDK 21 不存在，均不可用）。
        val selector = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("\u04BF"))
        assertTrue(selector.message!!.contains("网络连接失败"))
        assertTrue(selector.message!!.contains("\u04BF"))
        assertFalse(selector.message!!.contains("请求超时"))
        val interrupted = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException("\u04BF"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, interrupted.message)
    }

    @Test
    fun classify_syncFailedTimeoutSubstringTimeoutVigintiDuupleOghamMessageNetwork() {
        // SyncFailedException 的 message 含 "timeout" 子串：
        // 非 InterruptedIOException 也按子串判超时；
        // message 只有二十二个 Ogham 空格 U+1680［非空字符串）时
        // 按网络错误处理，详情原样保留二十二个空白、不回落
        // “未知网络错误”［与 V970 SyncFailedException 二十一 U+1680
        // message 详情保留互补）。
        val timeout = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("mock timeout while syncing"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, timeout.message)
        val blank = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"))
        assertTrue(blank.message!!.contains("网络连接失败"))
        assertTrue(blank.message!!.contains("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"))
        assertFalse(blank.message!!.contains("未知网络错误"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, blank.message)
    }

    @Test
    fun classify_cyrillicLetter04bfAroundTimeoutStillTimeout() {
        // 西里尔字母 U+04BF 在 "timeout" 前缀/后缀包裹：仍含
        // ASCII "timeout" 子串，判超时［与插入打断子串的
        // time<U+04BF>out 相对照）。
        val prefix = PhotoSolveProtocol.classifyIOException(
            IOException("\u04BFtimeout"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, prefix.message)
        val suffix = PhotoSolveProtocol.classifyIOException(
            IOException("timeout\u04BF"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, suffix.message)
    }

    @Test
    fun classify_timeCyrillicLetter04bfOutAndTimedCyrillicLetter04c0OutNotTimeout() {
        // "time<U+04BF>out" 与 "timed<U+04C0>out" 都不含 ASCII
        // "timed out"/"timeout" 子串：按网络错误处理，详情原样
        // 保留［与 V970 time<U+04B9>out/timed<U+04BA>out 互补）。
        val vsC = PhotoSolveProtocol.classifyIOException(
            IOException("time\u04BFout"))
        assertTrue(vsC.message!!.contains("网络连接失败"))
        assertTrue(vsC.message!!.contains("time\u04BFout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, vsC.message)
        val vsD = PhotoSolveProtocol.classifyIOException(
            IOException("timed\u04C0out"))
        assertTrue(vsD.message!!.contains("网络连接失败"))
        assertTrue(vsD.message!!.contains("timed\u04C0out"))
        assertFalse(vsD.message!!.contains("请求超时"))
    }

    @Test
    fun classify_armenian0537And0538TimeoutIsNetworkNotTimeout() {
        // 亚美尼亚字母拼成的 "ti<U+0537>eout"［Ayb 代 m）与
        // "timeou<U+0538>"［Ben 代末尾 t）不含 ASCII
        // "timeout" 子串：按网络错误处理，详情原样保留
        //［与 V970 亚美尼亚 ti<U+0535>eout/timeou<U+0536> 互补（亚美尼亚字母顺延下一组））。
        val ini = PhotoSolveProtocol.classifyIOException(
            IOException("ti\u0537eout"))
        assertTrue(ini.message!!.contains("网络连接失败"))
        assertTrue(ini.message!!.contains("ti\u0537eout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, ini.message)
        val uni = PhotoSolveProtocol.classifyIOException(
            IOException("timeou\u0538"))
        assertTrue(uni.message!!.contains("网络连接失败"))
        assertTrue(uni.message!!.contains("timeou\u0538"))
        assertFalse(uni.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序［4） =================

    @Test
    fun manualStart_vigintiduupleOghamAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧各二十二一个 Ogham 空格 U+1680：trim 后命中哨兵，model 两侧
        // 同类空白一并 trim 保留 ep 占位，DeepSeek 空 OCR 也
        // 直通 mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-971",
            simulateManualStart(
                "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680TEST-MOCK\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680ep-mock-971\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680TEST-MOCK\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_vigintitriupleOghamOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有二十三个 Ogham 空格 U+1680：trim 后为空，先报未配置
        // Key，优先于坏图报错［两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_cyrillicLetter04bfAroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧西里尔字母 U+04BF：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\u04BFTEST-MOCK\u04BF", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\u04BFTEST-MOCK\u04BF", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_cyrillicLetter04bfOnlyOcrProceedsVigintiDuupleOghamOcrGated() {
        // OCR 只有西里尔字母 U+04BF［非空白）：DeepSeek 放行；
        // OCR 只有二十二个 Ogham 空格 U+1680［空白）：DeepSeek 被 OCR 门
        // 拦下，豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-971", "", true, "\u04BF", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-971", "", true, "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-971",
            simulateManualStart("sk-mock-971", "ep-mock-971", true, "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "豆包"))
    }

    // ================= G. 立体几何七段结构［3） =================

    private fun dihedralJson(
        questionPart: String =
            """"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。"""",
        stepsPart: String =
            """"solution_steps":["第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。","第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。","第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。","第4步：二面角为钝角，正切取负。","第5步：故二面角钝角、正切 −√6/3。"]""",
        conclusionPart: String = """"conclusion":"二面角钝角、正切 −√6/3。"""",
        scorePart: String =
            """"score_points":["得分点1：找对平面角［2 分）","得分点2：算出 AE=√6/2［2 分）","得分点3：判断钝角取负［3 分）"]""",
        pitfallsPart: String =
            ""","pitfalls":["易错点1：钝角忘取负号","易错点2：平面角找错"]""",
        extraPart: String = ""
    ): String =
        """{$questionPart,"subject":"数学","analysis":"先找二面角的平面角，再在直角三角形中求正切，并判断钝角取负。",$stepsPart,$conclusionPart,$scorePart$pitfallsPart$extraPart}"""

    @Test
    fun dihedral_unknownCyrillicLetter04bfKeyIgnoredExactConclusion() {
        // 未知字段键名为西里尔字母 U+04BF：整体忽略，七段
        // 完整，结论精确字符串含“二面角钝角、正切 −√6/3”
        //［减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(extraPart = ",\"\u04BF\":\"x\"")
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
    fun dihedral_vigintiduupleOghamBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有二十二个 Ogham 空格 U+1680 的元素、
        // pitfalls 含同类元素：空白元素滤除后仍为 5 步 / 2 条、
        // 顺序不变，七段完整，结论精确字符串含
        // “二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_cyrillicLetter04bfStepElementKeptExactConclusion() {
        // solution_steps 含只有西里尔字母 U+04BF 的元素
        //［非空白）：该元素保留、共 6 步，七段完整，结论精确
        // 字符串仍为“二面角钝角、正切 −√6/3。”［减号 U+2212），
        // 无 ASCII "-√"。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\u04BF\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(6, r.solutionSteps.size)
        assertEquals("\u04BF", r.solutionSteps[0])
        assertTrue(r.solutionSteps[1].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
