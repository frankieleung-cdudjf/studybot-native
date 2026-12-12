// StudyBot v9.64 Lane E — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.63 主线 1763 个 JVM 用例，本文件新增 40 个，合计 1803 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7（拍照/相册识别后的数理化生典型
// OCR 题干：导数极值/牛顿第二定律/锌与稀盐酸/豌豆双杂合自交，含 OCR 噪声字符）/
// 截断与围栏边界 7 / 解析类型宽容与公式渲染保留 8 / HTTP 错误组合 6 /
// IOException 分类（异常/超时）5 / 手动开始守卫顺序（无 Key 降级、哨兵、
// OCR 门）4 / 立体几何七段结构 3（结论锁定「二面角钝角、正切 −√6/3」，
// 减号 U+2212）。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-964、ep-mock-964），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件用例名逐条去重，
// 并机器扫描既有全部 \\uXXXX 码点、mapHttpError 状态码、计数与异常类名，
// 新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（V963 槽位 → 本轮槽位，机器扫描证实新槽位未用）：
//  ① 空白槽十四 U+1680 组合（V963）→ 十五 U+1680 组合
//     （守卫空 Key 用十六 U+1680、哨兵两侧各十五 U+1680）；
//     非空白槽西里尔字母 U+048F–U+0494（V963）→
//     西里尔字母 U+0495–U+049A（扫描证实既有测试从未出现）；
//  ② OCR/provider/model/base64/score/pitfalls 槽位整体前移
//     （U+0495–U+049A、U+0657–U+065B、U+08BE/U+08BF/U+08C0）；
//  ③ 围栏标签 U+0495、对象前二十一右方括号、choices 元素为
//     负小数 -13.9/content 为小数 0.84、content 十五 U+1680
//     返回 null 且两侧各十五 U+1680 包裹原样提取、
//     content 只有 U+0495；
//  ④ 全角撇号 U+FF07 分隔、未写完的大写指数 6E+ 截断；
//  ⑤ 587–594 默认分支（机器扫描证实从未用作 mapHttpError 状态码）；
//  ⑥ 503 U+0495 保留/十五 U+1680 回落、body 前导 U+0495
//     与尾带十五 U+1680 均回落；
//  ⑦ SyncFailedException 只有 U+0495 的 message、timeout 子串
//     message、十五 U+1680 message 详情保留、直接
//     InterruptedIOException 只有 U+0495 的 message、U+0495
//     包裹/插入 timeout、格鲁吉亚 ti<U+10F5>eout/timeou<U+10F6>；
//  ⑧ 立体几何未知 U+0495 键/十五 U+1680 空白元素/U+0495 步骤元素，
//     结论锁定精确字符串「二面角钝角、正切 −√6/3」（减号 U+2212）；
//  ⑨ 52 条 pitfalls（扫描证实 (1..52) 计数未用）；
//  ⑩ conclusion U+065B 与 U+0495、格鲁吉亚 U+10F7、
//     analysis U+0499/U+049A。
// 空白口径注：探针实测（JDK 21 Character.isWhitespace/isSpaceChar）
// U+1680 算空白；U+0495–U+049A、U+0657–U+065B、
// U+08BE/U+08BF/U+08C0、U+FF07、U+10F5/U+10F6/U+10F7
// 均不算空白、trim 不去除；SyncFailedException 为 IOException。
// JSON 文本内的 U+1680 一律写 \\u1680 转义（不写裸空格类字符）。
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

class PhotoSolveProtocolV964Test {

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
    fun dualKey_quindecupleOghamSpaceOcrBlankBothProviders() {
        // OCR 只有十五个 Ogham 空格 U+1680（空白）：两路都不拼接
        // OCR 段，豆包仍发图（与 V963 十四 U+1680 互补）。
        val ocr = "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_cyrillicLetter0495And0496OcrAppendedBothProviders() {
        // OCR 只有西里尔字母 U+0495/U+0496：不可见但不算空白，
        // 视为有题干，两路都拼接 OCR 段（豆包同时发图；
        // 与 V963 U+048F/U+0490 互补）。
        val ocr = "\u0495\u0496"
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
    fun dualKey_providerArabic0657SuffixFallsBackDeepSeek() {
        // provider "豆包<U+0657>" / "豆包<U+0658>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //（与 V963 阿拉伯符 U+0652/U+0653 后缀互补）。
        for (provider in listOf("豆包\u0657", "豆包\u0658")) {
            assertEquals(
                "https://api.deepseek.com/chat/completions",
                PhotoSolveProtocol.endpointUrl(provider))
            assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(provider))
            val body = PhotoSolveProtocol.buildRequestJson(
                provider, PhotoSolveProtocol.defaultModel(provider), "生物：AaBb 自交后代双显性比例。", "QUJD")
            assertFalse(body.contains("image_url"))
            assertTrue(body.contains("生物：AaBb 自交后代双显性比例。"))
        }
    }

    @Test
    fun dualKey_doubaoQuindecupleOghamBase64DegradesCyrillicLetter0495Sends() {
        // 豆包 base64 只有十五个 Ogham 空格 U+1680（空白）：退化纯文字、
        // 不发图；base64 只有西里尔字母 U+0495（非空白）：
        // 只判空白不验编码，原样拼进 image_url 发出；DeepSeek
        // 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u0495")
        assertTrue(filler.contains("data:image/jpeg;base64,\u0495"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\u0495")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u0495"))
    }

    @Test
    fun dualKey_modelCyrillicLetters04970498PreservedBothProvidersNoAuth() {
        // model 名含西里尔字母 U+0497 与 U+0498：只是普通 model
        // 字段原样发出，两路请求体均不含 Authorization/Bearer
        //（Key 只走请求头；与 V963 U+0491/U+0492 互补）。
        val model = "ep-mock-964\u0497\u0498x"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "数学：f(x)=x³-3x 求极值。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "数学：f(x)=x³-3x 求极值。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-964"))
            // 流式关闭锁定：两路均为非流式请求。
            assertTrue(body.contains("\"stream\":false"))
            assertFalse(body.contains("\"stream\":true"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrArabic0659And065APreservedBothBodies() {
        // OCR 含阿拉伯组合标记 U+0659 与 U+065A：
        // 非空白、不清洗，两路请求体原样保留并拼接 OCR 段。
        val ocr = "化学：Zn+2HCl=ZnCl₂+H₂↑\u0659\u065A求氢气体积。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-964", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u0659'))
            assertTrue(body.contains('\u065A'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoArabicMark08c0Base64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带阿拉伯字母 U+08C0：
        // 非空白，只判空白不验编码，原样拼进 image_url 发出；
        // DeepSeek 不含该符、不发图（与 V963 U+08BD 互补）。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "物理：F=ma，m=2kg，F=10N 求 a。", "QUJD\u08C0")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\u08C0"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\u08C0")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u08C0"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_languageTagWithCyrillicLetter0495ParsesComplete() {
        // 围栏语言标签写成 json<U+0495>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断（与 V963 语言标签带 U+048F 互补）。
        val text = "```json\u0495\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingVigintiUnupleCloseBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前有二十一个右方括号：逐个 "{" 尝试仍抠出完整
        // 对象、解析完整；文本以 "]" 开头，不判截断
        //（与 V963 对象前二十右方括号互补）。
        val complete = completeJson("化学")
        val text = "]]]]]]]]]]]]]]]]]]]]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_fullWidthApostropheBalancedFallback() {
        // 键值用全角撇号 U+FF07 分隔（{"conclusion"＇"c"}）：
        // 花括号平衡、抠不出合法对象，不判截断，原文单步兜底
        //（与既有箭头/等号/分号/竖线/脱字符/全角竖线/全角波浪线/全角低线/全角右方括号/全角脱字符/全角重音符/全角小于号/全角大于号/全角等号/全角叹号分隔互补）。
        val text = "{\"conclusion\"\uFF07\"c\"}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_unfinishedSixUpperExponentPlusValueIsTruncated() {
        // 文本在值处以未写完的大写指数 6E+ 结尾：左花括号多于右
        // 花括号且抠不出合法对象，判截断，原文单步兜底不丢内容
        //（与 V963 未写完的指数 5E+ 互补；既有关键字前缀已穷尽，改用指数截断）。
        val text = "{\"conclusion\":6E+"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_negativeDecimal139ChoiceElementAndDecimal084ContentReturnNull() {
        // choices 元素为负小数 -13.9 / content 为小数 0.84：取
        // content 失败，提取返回 null，不闪退（与 V963
        // choices 元素为负小数 -11.9/content 为小数 0.81 及既有
        // choices 为 null/对象/字符串/整数、content 为
        // 布尔/null/数组/对象 互补）。
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[-13.9]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":0.84}}]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_contentQuindecupleOghamReturnsNullQuindecuplePaddedCompleteKeptVerbatim() {
        // content 只有十五个 Ogham 空格 U+1680（空白，JSON 内写
        // \u1680 转义）：提取返回 null；content 两侧各带十五个包裹
        // 完整对象：提取原样保留两侧空白，解析时 trim 后七段完整。
        assertNull(PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}]}"))
        val complete = completeJson("生物")
        val escaped = complete.replace("\\", "\\\\").replace("\"", "\\\"")
        val extracted = PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680" + escaped + "\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}]}")
        assertEquals("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680" + complete + "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun envelope_contentOnlyCyrillicLetter0495Preserved() {
        // content 只有西里尔字母 U+0495（非空白）：提取原样
        // 返回该符、不判空；解析走原文单步兜底
        //（与 V963 content 只有 U+048F 互补）。
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\u0495"))
        assertEquals("\u0495", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\u0495"), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_stepsQuindecupleOghamFilteredCyrillicLetter0495Kept() {
        // steps 中只有十五个 Ogham 空格 U+1680 的元素（空白，滤除）与
        // 只有西里尔字母 U+0495 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u0495\",\"第1步\"]}")
        assertEquals(listOf("\u0495", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_cyrillicLetter0496QuestionKeptQuindecupleOghamSubjectMissingOnly() {
        // question 只有西里尔字母 U+0496（非空白）：不算缺失、
        // 原样保留；subject 只有十五个 Ogham 空格 U+1680（空白）：
        // 只缺“学科”。
        val json = "{\"question\":\"\u0496\",\"subject\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\u0496", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_arabic065BAnd0495ConclusionPreservedComplete() {
        // conclusion 含阿拉伯符号 U+065B 与 U+0495：
        // 逐字原样保留，不清洗，七段完整。
        val conclusion = "\u065B答案是 f(1)=2。\u0495"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u065B'))
        assertTrue(r.conclusion.contains('\u0495'))
    }

    @Test
    fun parse_scoreArabicMark08beKeptPitfallsArabicMark08bfKept() {
        // score_points 中阿拉伯字母 U+08BE 元素保留、十五 U+1680
        // 元素滤除；pitfalls 中 U+08BF 元素保留、十五 U+1680
        // 元素滤除。
        val json = "{\"score_points\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u08BE\",\"p\"]," +
            "\"pitfalls\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u08BF\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\u08BE", "p"), r.scorePoints)
        assertEquals(listOf("\u08BF", "f"), r.pitfalls)
    }

    @Test
    fun parse_fiftyTwoPitfallsOrderPreservedComplete() {
        // pitfalls 共 52 条：条数与首尾顺序原样保留，七段
        // 完整（与既有 500/300 条 score_points、512/425/400/350/250/175/150/125 条
        // pitfalls、100/1000 条 steps 互补）。
        val points = (1..52).joinToString(",") { "\"易错点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":[$points]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(52, r.pitfalls.size)
        assertEquals("易错点1", r.pitfalls.first())
        assertEquals("易错点52", r.pitfalls.last())
    }

    @Test
    fun parse_unknownCyrillicLetter0495KeyIgnoredComplete() {
        // 未知字段的键名是西里尔字母 U+0495：整体忽略，七段
        // 完整且各段值不受影响（与 V963 未知 U+048F 键互补）。
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\u0495\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionGeorgian10f7PreservedComplete() {
        // conclusion 含格鲁吉亚字母 U+10F7：逐字原样保留，
        // 不清洗，七段完整。
        val conclusion = "答案\u10F7是2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u10F7'))
    }

    @Test
    fun parse_analysisCyrillicLetters0499049APreservedComplete() {
        // analysis 含西里尔字母 U+0499/U+049A：逐字原样保留，
        // 不清洗，七段完整（与 V963 U+0493/U+0494 互补）。
        val analysis = "先找平面角\u0499，再求正切\u049A。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\"," +
            "\"analysis\":\"$analysis\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(analysis, r.analysis)
        assertTrue(r.analysis.contains('\u0499'))
        assertTrue(r.analysis.contains('\u049A'))
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_587And588DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 587 / 588：默认分支状态码与服务端信息
        // 同时保留。
        val e587 = PhotoSolveProtocol.mapHttpError(
            587, """{"error":{"message":"mock status five eight seven"}}""", "DeepSeek")
        assertTrue(e587.message!!.contains("HTTP 587：mock status five eight seven"))
        val e588 = PhotoSolveProtocol.mapHttpError(
            588, """{"error":{"message":"mock status five eight eight"}}""", "豆包")
        assertTrue(e588.message!!.contains("HTTP 588：mock status five eight eight"))
        assertNotEquals(e587.message, e588.message)
    }

    @Test
    fun http_589And590DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 589 / 590：默认分支状态码与服务端信息
        // 同时保留。
        val e589 = PhotoSolveProtocol.mapHttpError(
            589, """{"error":{"message":"mock status five eight nine"}}""", "豆包")
        assertTrue(e589.message!!.contains("HTTP 589：mock status five eight nine"))
        val e590 = PhotoSolveProtocol.mapHttpError(
            590, """{"error":{"message":"mock status five nine zero"}}""", "DeepSeek")
        assertTrue(e590.message!!.contains("HTTP 590：mock status five nine zero"))
        assertNotEquals(e589.message, e590.message)
    }

    @Test
    fun http_591And592DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 591 / 592：默认分支状态码与服务端信息
        // 同时保留。
        val e591 = PhotoSolveProtocol.mapHttpError(
            591, """{"error":{"message":"mock status five nine one"}}""", "DeepSeek")
        assertTrue(e591.message!!.contains("HTTP 591：mock status five nine one"))
        val e592 = PhotoSolveProtocol.mapHttpError(
            592, """{"error":{"message":"mock status five nine two"}}""", "豆包")
        assertTrue(e592.message!!.contains("HTTP 592：mock status five nine two"))
        assertNotEquals(e591.message, e592.message)
    }

    @Test
    fun http_593And594DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 593 / 594：默认分支状态码与服务端信息
        // 同时保留。
        val e593 = PhotoSolveProtocol.mapHttpError(
            593, """{"error":{"message":"mock status five nine three"}}""", "豆包")
        assertTrue(e593.message!!.contains("HTTP 593：mock status five nine three"))
        val e594 = PhotoSolveProtocol.mapHttpError(
            594, """{"error":{"message":"mock status five nine four"}}""", "DeepSeek")
        assertTrue(e594.message!!.contains("HTTP 594：mock status five nine four"))
        assertNotEquals(e593.message, e594.message)
    }

    @Test
    fun http_503CyrillicLetter0495OnlyMessageKeptQuindecupleOghamFallsBack() {
        // 默认分支 message 只有西里尔字母 U+0495（非空白）：
        // 原样保留在详情里；只有十五个 Ogham 空格 U+1680 时回落
        // 为只剩状态码（与 V963 U+048F 保留/十四 U+1680 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u0495\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\u0495"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503Leading0495BodyAndTrailingQuindecupleOghamBodyFallBack() {
        // 默认分支 body 前导 U+0495（非 JSON 空白）：整体解析
        // 失败，回落为只剩状态码、服务端信息不透传；body 尾带
        // 十五个 Ogham 空格 U+1680（非 JSON 空白）同样解析失败
        // 回落（与 V963 前导 U+048F 与尾带十四 U+1680 回落互补）。
        val leading = PhotoSolveProtocol.mapHttpError(
            503, "\u0495{\"error\":{\"message\":\"mock wrapped\"}}", "DeepSeek")
        assertTrue(leading.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(leading.message!!.contains("mock wrapped"))
        val trailing = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"mock wrapped\"}}\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680", "豆包")
        assertTrue(trailing.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(trailing.message!!.contains("mock wrapped"))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_syncFailed0495OnlyMessageNetworkDirectInterrupted0495Timeout() {
        // SyncFailedException 只有 U+0495 的 message：按网络
        // 错误处理，详情原样保留该符；直接
        // InterruptedIOException 只有 U+0495 的 message：
        // 按类型判超时，不看 message（与 V963
        // SyncFailedException 只有 U+0489 的 message、直接
        // InterruptedIOException 只有 U+0489 的 message 互补；
        // 候选 OptionalDataException 构造器包级私有、
        // ActivationException 在 JDK 21 不存在，均不可用）。
        val selector = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("\u0495"))
        assertTrue(selector.message!!.contains("网络连接失败"))
        assertTrue(selector.message!!.contains("\u0495"))
        assertFalse(selector.message!!.contains("请求超时"))
        val interrupted = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException("\u0495"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, interrupted.message)
    }

    @Test
    fun classify_syncFailedTimeoutSubstringTimeoutQuindecupleOghamMessageNetwork() {
        // SyncFailedException 的 message 含 "timeout" 子串：
        // 非 InterruptedIOException 也按子串判超时；
        // message 只有十五个 Ogham 空格 U+1680（非空字符串）时
        // 按网络错误处理，详情原样保留十五个空白、不回落
        // “未知网络错误”（与 V963 SyncFailedException 十四 U+1680
        // message 详情保留互补）。
        val timeout = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("mock timeout while syncing"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, timeout.message)
        val blank = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"))
        assertTrue(blank.message!!.contains("网络连接失败"))
        assertTrue(blank.message!!.contains("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"))
        assertFalse(blank.message!!.contains("未知网络错误"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, blank.message)
    }

    @Test
    fun classify_cyrillicLetter0495AroundTimeoutStillTimeout() {
        // 西里尔字母 U+0495 在 "timeout" 前缀/后缀包裹：仍含
        // ASCII "timeout" 子串，判超时（与插入打断子串的
        // time<U+0495>out 相对照）。
        val prefix = PhotoSolveProtocol.classifyIOException(
            IOException("\u0495timeout"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, prefix.message)
        val suffix = PhotoSolveProtocol.classifyIOException(
            IOException("timeout\u0495"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, suffix.message)
    }

    @Test
    fun classify_timeCyrillicLetter0495OutAndTimedCyrillicLetter0496OutNotTimeout() {
        // "time<U+0495>out" 与 "timed<U+0496>out" 都不含 ASCII
        // "timed out"/"timeout" 子串：按网络错误处理，详情原样
        // 保留（与 V963 time<U+048F>out/timed<U+0490>out 互补）。
        val vsC = PhotoSolveProtocol.classifyIOException(
            IOException("time\u0495out"))
        assertTrue(vsC.message!!.contains("网络连接失败"))
        assertTrue(vsC.message!!.contains("time\u0495out"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, vsC.message)
        val vsD = PhotoSolveProtocol.classifyIOException(
            IOException("timed\u0496out"))
        assertTrue(vsD.message!!.contains("网络连接失败"))
        assertTrue(vsD.message!!.contains("timed\u0496out"))
        assertFalse(vsD.message!!.contains("请求超时"))
    }

    @Test
    fun classify_georgian10f5And10f6TimeoutIsNetworkNotTimeout() {
        // 格鲁吉亚字母拼成的 "ti<U+10F5>eout"（hie 代 m）与
        // "timeou<U+10F6>"（we 代末尾 t）不含 ASCII
        // "timeout" 子串：按网络错误处理，详情原样保留
        //（与 V963 格鲁吉亚 ti<U+10F2>eout/timeou<U+10F3> 互补）。
        val ini = PhotoSolveProtocol.classifyIOException(
            IOException("ti\u10F5eout"))
        assertTrue(ini.message!!.contains("网络连接失败"))
        assertTrue(ini.message!!.contains("ti\u10F5eout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, ini.message)
        val uni = PhotoSolveProtocol.classifyIOException(
            IOException("timeou\u10F6"))
        assertTrue(uni.message!!.contains("网络连接失败"))
        assertTrue(uni.message!!.contains("timeou\u10F6"))
        assertFalse(uni.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_quindecupleOghamAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧各十五个 Ogham 空格 U+1680：trim 后命中哨兵，model 两侧
        // 同类空白一并 trim 保留 ep 占位，DeepSeek 空 OCR 也
        // 直通 mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-964",
            simulateManualStart(
                "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680TEST-MOCK\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680ep-mock-964\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680TEST-MOCK\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_sedecupleOghamOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有十六个 Ogham 空格 U+1680：trim 后为空，先报未配置
        // Key，优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_cyrillicLetter0495AroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧西里尔字母 U+0495：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\u0495TEST-MOCK\u0495", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\u0495TEST-MOCK\u0495", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_cyrillicLetter0495OnlyOcrProceedsQuindecupleOghamOcrGated() {
        // OCR 只有西里尔字母 U+0495（非空白）：DeepSeek 放行；
        // OCR 只有十五个 Ogham 空格 U+1680（空白）：DeepSeek 被 OCR 门
        // 拦下，豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-964", "", true, "\u0495", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-964", "", true, "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-964",
            simulateManualStart("sk-mock-964", "ep-mock-964", true, "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "豆包"))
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
    fun dihedral_unknownCyrillicLetter0495KeyIgnoredExactConclusion() {
        // 未知字段键名为西里尔字母 U+0495：整体忽略，七段
        // 完整，结论精确字符串含“二面角钝角、正切 −√6/3”
        //（减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(extraPart = ",\"\u0495\":\"x\"")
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
    fun dihedral_quindecupleOghamBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有十五个 Ogham 空格 U+1680 的元素、
        // pitfalls 含同类元素：空白元素滤除后仍为 5 步 / 2 条、
        // 顺序不变，七段完整，结论精确字符串含
        // “二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_cyrillicLetter0495StepElementKeptExactConclusion() {
        // solution_steps 含只有西里尔字母 U+0495 的元素
        //（非空白）：该元素保留、共 6 步，七段完整，结论精确
        // 字符串仍为“二面角钝角、正切 −√6/3。”（减号 U+2212），
        // 无 ASCII "-√"。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\u0495\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(6, r.solutionSteps.size)
        assertEquals("\u0495", r.solutionSteps[0])
        assertTrue(r.solutionSteps[1].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
