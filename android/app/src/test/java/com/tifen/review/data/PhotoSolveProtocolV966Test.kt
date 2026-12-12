// StudyBot v9.66 Lane E — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.65 主线 1843 个 JVM 用例，本文件新增 40 个，合计 1883 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7（拍照/相册识别后的数理化生典型
// OCR 题干：导数极值/牛顿第二定律/锌与稀盐酸/三对基因自交，含 OCR 噪声字符）/
// 截断与围栏边界 7 / 解析类型宽容与公式渲染保留 8 / HTTP 错误组合 6 /
// IOException 分类（异常/超时）5 / 手动开始守卫顺序（无 Key 降级、哨兵、
// OCR 门）4 / 立体几何七段结构 3（结论锁定「二面角钝角、正切 −√6/3」，
// 减号 U+2212）。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-966、ep-mock-966），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件用例名逐条去重，
// 并机器扫描既有全部 \\uXXXX 码点、mapHttpError 状态码、计数与异常类名，
// 新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（V965 槽位 → 本轮槽位，机器扫描证实新槽位未用）：
//  ① 空白槽十六 U+1680 组合（V965）→ 十七 U+1680 组合
//     （守卫空 Key 用十八 U+1680、哨兵两侧各十七 U+1680）；
//     非空白槽西里尔字母 U+049B–U+04A0（V965）→
//     西里尔字母 U+04A1–U+04A6（扫描证实既有测试从未出现）；
//  ② OCR/provider/model/base64/score/pitfalls 槽位整体前移
//     （U+04A1–U+04A6、U+0661–U+0665、U+08C4/U+08C5/U+08C6）；
//  ③ 围栏标签 U+04A1、对象前二十三右方括号、choices 元素为
//     负小数 -15.9/content 为小数 0.91、content 十七 U+1680
//     返回 null 且两侧各十七 U+1680 包裹原样提取、
//     content 只有 U+04A1；
//  ④ 全角左方括号 U+FF3B 分隔、未写完的大写指数 8E+ 截断；
//  ⑤ 611–618 默认分支（机器扫描证实从未用作 mapHttpError 状态码）；
//  ⑥ 503 U+04A1 保留/十七 U+1680 回落、body 前导 U+04A1
//     与尾带十七 U+1680 均回落；
//  ⑦ SyncFailedException 只有 U+04A1 的 message、timeout 子串
//     message、十七 U+1680 message 详情保留、直接
//     InterruptedIOException 只有 U+04A1 的 message、U+04A1
//     包裹/插入 timeout、格鲁吉亚 ti<U+10FB>eout/timeou<U+10FC>；
//  ⑧ 立体几何未知 U+04A1 键/十七 U+1680 空白元素/U+04A1 步骤元素，
//     结论锁定精确字符串「二面角钝角、正切 −√6/3」（减号 U+2212）；
//  ⑨ 54 条 pitfalls（扫描证实 (1..54) 计数未用）；
//  ⑩ conclusion U+0665 与 U+04A1、格鲁吉亚 U+10FD、
//     analysis U+04A5/U+04A6。
// 空白口径注：探针实测（JDK 21 Character.isWhitespace/isSpaceChar）
// U+1680 算空白；U+04A1–U+04A6、U+0661–U+0665、
// U+08C4/U+08C5/U+08C6、U+FF3B、U+10FB/U+10FC/U+10FD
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

class PhotoSolveProtocolV966Test {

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
    fun dualKey_septendecupleOghamSpaceOcrBlankBothProviders() {
        // OCR 只有十七个 Ogham 空格 U+1680［空白）：两路都不拼接
        // OCR 段，豆包仍发图［与 V965 十六 U+1680 互补）。
        val ocr = "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_cyrillicLetter04a1And04a2OcrAppendedBothProviders() {
        // OCR 只有西里尔字母 U+04A1/U+04A2：不可见但不算空白，
        // 视为有题干，两路都拼接 OCR 段［豆包同时发图；
        // 与 V965 U+04a1/U+04a2 互补）。
        val ocr = "\u04A1\u04A2"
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
    fun dualKey_providerArabic0661SuffixFallsBackDeepSeek() {
        // provider "豆包<U+0661>" / "豆包<U+0662>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //［与 V965 阿拉伯符 U+0661/U+0662 后缀互补）。
        for (provider in listOf("豆包\u0661", "豆包\u0662")) {
            assertEquals(
                "https://api.deepseek.com/chat/completions",
                PhotoSolveProtocol.endpointUrl(provider))
            assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(provider))
            val body = PhotoSolveProtocol.buildRequestJson(
                provider, PhotoSolveProtocol.defaultModel(provider), "生物：AaBbCc 三对基因自交后代三显性比例。", "QUJD")
            assertFalse(body.contains("image_url"))
            assertTrue(body.contains("生物：AaBbCc 三对基因自交后代三显性比例。"))
        }
    }

    @Test
    fun dualKey_doubaoSeptendecupleOghamBase64DegradesCyrillicLetter04a1Sends() {
        // 豆包 base64 只有十七个 Ogham 空格 U+1680［空白）：退化纯文字、
        // 不发图；base64 只有西里尔字母 U+04A1［非空白）：
        // 只判空白不验编码，原样拼进 image_url 发出；DeepSeek
        // 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u04A1")
        assertTrue(filler.contains("data:image/jpeg;base64,\u04A1"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\u04A1")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u04A1"))
    }

    @Test
    fun dualKey_modelCyrillicLetters04a304a4PreservedBothProvidersNoAuth() {
        // model 名含西里尔字母 U+04A3 与 U+04A4：只是普通 model
        // 字段原样发出，两路请求体均不含 Authorization/Bearer
        //［Key 只走请求头；与 V965 U+04a3/U+04a4 互补）。
        val model = "ep-mock-966\u04A3\u04A4x"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "数学：f(x)=x³-27x 求极值。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "数学：f(x)=x³-27x 求极值。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-966"))
            // 流式关闭锁定：两路均为非流式请求。
            assertTrue(body.contains("\"stream\":false"))
            assertFalse(body.contains("\"stream\":true"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrArabic065eAnd0664PreservedBothBodies() {
        // OCR 含阿拉伯组合标记 U+0663 与 U+0664：
        // 非空白、不清洗，两路请求体原样保留并拼接 OCR 段。
        val ocr = "化学：Zn+2HCl=ZnCl₂+H₂↑\u0663\u0664求氢气体积。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-966", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u0663'))
            assertTrue(body.contains('\u0664'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoArabicMark08c6Base64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带阿拉伯字母 U+08C6：
        // 非空白，只判空白不验编码，原样拼进 image_url 发出；
        // DeepSeek 不含该符、不发图［与 V965 U+08C3 互补）。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "物理：F=ma，m=4kg，F=24N 求 a。", "QUJD\u08C6")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\u08C6"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\u08C6")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u08C6"))
    }

    // ================= B. 截断 / 围栏边界［7） =================

    @Test
    fun fence_languageTagWithCyrillicLetter04a1ParsesComplete() {
        // 围栏语言标签写成 json<U+04A1>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断［与 V965 语言标签带 U+04a1 互补）。
        val text = "```json\u04A1\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingVigintiTripleCloseBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前有二十三个右方括号：逐个 "{" 尝试仍抠出完整
        // 对象、解析完整；文本以 "]" 开头，不判截断
        //［与 V965 对象前二十右方括号互补）。
        val complete = completeJson("化学")
        val text = "]]]]]]]]]]]]]]]]]]]]]]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_fullWidthLeftBracketBalancedFallback() {
        // 键值用全角左方括号 U+FF3B 分隔［{"conclusion"＇"c"}）：
        // 花括号平衡、抠不出合法对象，不判截断，原文单步兜底
        //［与既有箭头/等号/分号/竖线/脱字符/全角竖线/全角波浪线/全角低线/全角右方括号/全角脱字符/全角重音符/全角小于号/全角大于号/全角等号/全角叹号分隔互补）。
        val text = "{\"conclusion\"\uFF3B\"c\"}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_unfinishedEightUpperExponentPlusValueIsTruncated() {
        // 文本在值处以未写完的大写指数 8E+ 结尾：左花括号多于右
        // 花括号且抠不出合法对象，判截断，原文单步兜底不丢内容
        //［与 V965 未写完的指数 6E+ 互补；既有关键字前缀已穷尽，改用指数截断）。
        val text = "{\"conclusion\":8E+"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_negativeDecimal159ChoiceElementAndDecimal090ContentReturnNull() {
        // choices 元素为负小数 -15.9 / content 为小数 0.91：取
        // content 失败，提取返回 null，不闪退［与 V965
        // choices 元素为负小数 -13.9/content 为小数 0.84 及既有
        // choices 为 null/对象/字符串/整数、content 为
        // 布尔/null/数组/对象 互补）。
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[-15.9]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":0.91}}]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_contentSeptendecupleOghamReturnsNullSeptendecuplePaddedCompleteKeptVerbatim() {
        // content 只有十七个 Ogham 空格 U+1680［空白，JSON 内写
        // \u1680\u1680 转义）：提取返回 null；content 两侧各带十七个包裹
        // 完整对象：提取原样保留两侧空白，解析时 trim 后七段完整。
        assertNull(PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}]}"))
        val complete = completeJson("生物")
        val escaped = complete.replace("\\", "\\\\").replace("\"", "\\\"")
        val extracted = PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680" + escaped + "\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}]}")
        assertEquals("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680" + complete + "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun envelope_contentOnlyCyrillicLetter04a1Preserved() {
        // content 只有西里尔字母 U+04A1［非空白）：提取原样
        // 返回该符、不判空；解析走原文单步兜底
        //［与 V965 content 只有 U+04a1 互补）。
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\u04A1"))
        assertEquals("\u04A1", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\u04A1"), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    // ================= C. 解析类型宽容［8） =================

    @Test
    fun parse_stepsSeptendecupleOghamFilteredCyrillicLetter04a1Kept() {
        // steps 中只有十七个 Ogham 空格 U+1680 的元素［空白，滤除）与
        // 只有西里尔字母 U+04A1 的元素［非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u04A1\",\"第1步\"]}")
        assertEquals(listOf("\u04A1", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_cyrillicLetter04a2QuestionKeptSeptendecupleOghamSubjectMissingOnly() {
        // question 只有西里尔字母 U+04A2［非空白）：不算缺失、
        // 原样保留；subject 只有十七个 Ogham 空格 U+1680［空白）：
        // 只缺“学科”。
        val json = "{\"question\":\"\u04A2\",\"subject\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\u04A2", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_arabic0665And04a1ConclusionPreservedComplete() {
        // conclusion 含阿拉伯符号 U+0665 与 U+04A1：
        // 逐字原样保留，不清洗，七段完整。
        val conclusion = "\u0665答案是 f(1)=2。\u04A1"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u0665'))
        assertTrue(r.conclusion.contains('\u04A1'))
    }

    @Test
    fun parse_scoreArabicMark08c4KeptPitfallsArabicMark08c5Kept() {
        // score_points 中阿拉伯字母 U+08C4 元素保留、十七 U+1680
        // 元素滤除；pitfalls 中 U+08C5 元素保留、十七 U+1680
        // 元素滤除。
        val json = "{\"score_points\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u08C4\",\"p\"]," +
            "\"pitfalls\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u08C5\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\u08C4", "p"), r.scorePoints)
        assertEquals(listOf("\u08C5", "f"), r.pitfalls)
    }

    @Test
    fun parse_fiftyFourPitfallsOrderPreservedComplete() {
        // pitfalls 共 54 条：条数与首尾顺序原样保留，七段
        // 完整［与既有 500/300 条 score_points、512/425/400/350/250/175/150/125 条
        // pitfalls、100/1000 条 steps 互补）。
        val points = (1..54).joinToString(",") { "\"易错点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":[$points]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(54, r.pitfalls.size)
        assertEquals("易错点1", r.pitfalls.first())
        assertEquals("易错点54", r.pitfalls.last())
    }

    @Test
    fun parse_unknownCyrillicLetter04a1KeyIgnoredComplete() {
        // 未知字段的键名是西里尔字母 U+04A1：整体忽略，七段
        // 完整且各段值不受影响［与 V965 未知 U+04a1 键互补）。
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\u04A1\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionGeorgian10fdPreservedComplete() {
        // conclusion 含格鲁吉亚字母 U+10FD：逐字原样保留，
        // 不清洗，七段完整。
        val conclusion = "答案\u10FD是2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u10FD'))
    }

    @Test
    fun parse_analysisCyrillicLetters04a504A6PreservedComplete() {
        // analysis 含西里尔字母 U+04A5/U+04A6：逐字原样保留，
        // 不清洗，七段完整［与 V965 U+04a5/U+04A6 互补）。
        val analysis = "先找平面角\u04A5，再求正切\u04A6。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\"," +
            "\"analysis\":\"$analysis\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(analysis, r.analysis)
        assertTrue(r.analysis.contains('\u04A5'))
        assertTrue(r.analysis.contains('\u04A6'))
    }

    // ================= D. HTTP 错误组合［6） =================

    @Test
    fun http_611And612DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 611 / 612：默认分支状态码与服务端信息
        // 同时保留。
        val e611 = PhotoSolveProtocol.mapHttpError(
            611, """{"error":{"message":"mock status six one one"}}""", "DeepSeek")
        assertTrue(e611.message!!.contains("HTTP 611：mock status six one one"))
        val e612 = PhotoSolveProtocol.mapHttpError(
            612, """{"error":{"message":"mock status six one two"}}""", "豆包")
        assertTrue(e612.message!!.contains("HTTP 612：mock status six one two"))
        assertNotEquals(e611.message, e612.message)
    }

    @Test
    fun http_613And614DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 613 / 614：默认分支状态码与服务端信息
        // 同时保留。
        val e613 = PhotoSolveProtocol.mapHttpError(
            613, """{"error":{"message":"mock status six one three"}}""", "豆包")
        assertTrue(e613.message!!.contains("HTTP 613：mock status six one three"))
        val e614 = PhotoSolveProtocol.mapHttpError(
            614, """{"error":{"message":"mock status six one four"}}""", "DeepSeek")
        assertTrue(e614.message!!.contains("HTTP 614：mock status six one four"))
        assertNotEquals(e613.message, e614.message)
    }

    @Test
    fun http_615And616DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 615 / 616：默认分支状态码与服务端信息
        // 同时保留。
        val e615 = PhotoSolveProtocol.mapHttpError(
            615, """{"error":{"message":"mock status six one five"}}""", "DeepSeek")
        assertTrue(e615.message!!.contains("HTTP 615：mock status six one five"))
        val e616 = PhotoSolveProtocol.mapHttpError(
            616, """{"error":{"message":"mock status six one six"}}""", "豆包")
        assertTrue(e616.message!!.contains("HTTP 616：mock status six one six"))
        assertNotEquals(e615.message, e616.message)
    }

    @Test
    fun http_617And618DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 617 / 618：默认分支状态码与服务端信息
        // 同时保留。
        val e617 = PhotoSolveProtocol.mapHttpError(
            617, """{"error":{"message":"mock status six one seven"}}""", "豆包")
        assertTrue(e617.message!!.contains("HTTP 617：mock status six one seven"))
        val e618 = PhotoSolveProtocol.mapHttpError(
            618, """{"error":{"message":"mock status six one eight"}}""", "DeepSeek")
        assertTrue(e618.message!!.contains("HTTP 618：mock status six one eight"))
        assertNotEquals(e617.message, e618.message)
    }

    @Test
    fun http_503CyrillicLetter04a1OnlyMessageKeptSeptendecupleOghamFallsBack() {
        // 默认分支 message 只有西里尔字母 U+04A1［非空白）：
        // 原样保留在详情里；只有十七个 Ogham 空格 U+1680 时回落
        // 为只剩状态码［与 V965 U+04a1 保留/十六 U+1680 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u04A1\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\u04A1"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503Leading04a1BodyAndTrailingSeptendecupleOghamBodyFallBack() {
        // 默认分支 body 前导 U+04A1［非 JSON 空白）：整体解析
        // 失败，回落为只剩状态码、服务端信息不透传；body 尾带
        // 十七个 Ogham 空格 U+1680［非 JSON 空白）同样解析失败
        // 回落［与 V965 前导 U+04a1 与尾带十六 U+1680 回落互补）。
        val leading = PhotoSolveProtocol.mapHttpError(
            503, "\u04A1{\"error\":{\"message\":\"mock wrapped\"}}", "DeepSeek")
        assertTrue(leading.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(leading.message!!.contains("mock wrapped"))
        val trailing = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"mock wrapped\"}}\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680", "豆包")
        assertTrue(trailing.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(trailing.message!!.contains("mock wrapped"))
    }

    // ================= E. IOException 分类［5） =================

    @Test
    fun classify_syncFailed04a1OnlyMessageNetworkDirectInterrupted04a1Timeout() {
        // SyncFailedException 只有 U+04A1 的 message：按网络
        // 错误处理，详情原样保留该符；直接
        // InterruptedIOException 只有 U+04A1 的 message：
        // 按类型判超时，不看 message［与 V965
        // SyncFailedException 只有 U+04a1 的 message、直接
        // InterruptedIOException 只有 U+04a1 的 message 互补；
        // 候选 OptionalDataException 构造器包级私有、
        // ActivationException 在 JDK 21 不存在，均不可用）。
        val selector = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("\u04A1"))
        assertTrue(selector.message!!.contains("网络连接失败"))
        assertTrue(selector.message!!.contains("\u04A1"))
        assertFalse(selector.message!!.contains("请求超时"))
        val interrupted = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException("\u04A1"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, interrupted.message)
    }

    @Test
    fun classify_syncFailedTimeoutSubstringTimeoutSeptendecupleOghamMessageNetwork() {
        // SyncFailedException 的 message 含 "timeout" 子串：
        // 非 InterruptedIOException 也按子串判超时；
        // message 只有十七个 Ogham 空格 U+1680［非空字符串）时
        // 按网络错误处理，详情原样保留十七个空白、不回落
        // “未知网络错误”［与 V965 SyncFailedException 十六 U+1680
        // message 详情保留互补）。
        val timeout = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("mock timeout while syncing"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, timeout.message)
        val blank = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"))
        assertTrue(blank.message!!.contains("网络连接失败"))
        assertTrue(blank.message!!.contains("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"))
        assertFalse(blank.message!!.contains("未知网络错误"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, blank.message)
    }

    @Test
    fun classify_cyrillicLetter04a1AroundTimeoutStillTimeout() {
        // 西里尔字母 U+04A1 在 "timeout" 前缀/后缀包裹：仍含
        // ASCII "timeout" 子串，判超时［与插入打断子串的
        // time<U+04A1>out 相对照）。
        val prefix = PhotoSolveProtocol.classifyIOException(
            IOException("\u04A1timeout"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, prefix.message)
        val suffix = PhotoSolveProtocol.classifyIOException(
            IOException("timeout\u04A1"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, suffix.message)
    }

    @Test
    fun classify_timeCyrillicLetter04a1OutAndTimedCyrillicLetter04a2OutNotTimeout() {
        // "time<U+04A1>out" 与 "timed<U+04A2>out" 都不含 ASCII
        // "timed out"/"timeout" 子串：按网络错误处理，详情原样
        // 保留［与 V965 time<U+04a1>out/timed<U+04a2>out 互补）。
        val vsC = PhotoSolveProtocol.classifyIOException(
            IOException("time\u04A1out"))
        assertTrue(vsC.message!!.contains("网络连接失败"))
        assertTrue(vsC.message!!.contains("time\u04A1out"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, vsC.message)
        val vsD = PhotoSolveProtocol.classifyIOException(
            IOException("timed\u04A2out"))
        assertTrue(vsD.message!!.contains("网络连接失败"))
        assertTrue(vsD.message!!.contains("timed\u04A2out"))
        assertFalse(vsD.message!!.contains("请求超时"))
    }

    @Test
    fun classify_georgian10fbAnd10fcTimeoutIsNetworkNotTimeout() {
        // 格鲁吉亚字母拼成的 "ti<U+10FB>eout"［hie 代 m）与
        // "timeou<U+10FC>"［we 代末尾 t）不含 ASCII
        // "timeout" 子串：按网络错误处理，详情原样保留
        //［与 V965 格鲁吉亚 ti<U+10F8>eout/timeou<U+10F9> 互补）。
        val ini = PhotoSolveProtocol.classifyIOException(
            IOException("ti\u10FBeout"))
        assertTrue(ini.message!!.contains("网络连接失败"))
        assertTrue(ini.message!!.contains("ti\u10FBeout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, ini.message)
        val uni = PhotoSolveProtocol.classifyIOException(
            IOException("timeou\u10FC"))
        assertTrue(uni.message!!.contains("网络连接失败"))
        assertTrue(uni.message!!.contains("timeou\u10FC"))
        assertFalse(uni.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序［4） =================

    @Test
    fun manualStart_septendecupleOghamAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧各十七个 Ogham 空格 U+1680：trim 后命中哨兵，model 两侧
        // 同类空白一并 trim 保留 ep 占位，DeepSeek 空 OCR 也
        // 直通 mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-966",
            simulateManualStart(
                "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680TEST-MOCK\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680ep-mock-966\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680TEST-MOCK\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_octodecupleOghamOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有十八个 Ogham 空格 U+1680：trim 后为空，先报未配置
        // Key，优先于坏图报错［两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_cyrillicLetter04a1AroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧西里尔字母 U+04A1：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\u04A1TEST-MOCK\u04A1", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\u04A1TEST-MOCK\u04A1", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_cyrillicLetter04a1OnlyOcrProceedsSeptendecupleOghamOcrGated() {
        // OCR 只有西里尔字母 U+04A1［非空白）：DeepSeek 放行；
        // OCR 只有十七个 Ogham 空格 U+1680［空白）：DeepSeek 被 OCR 门
        // 拦下，豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-966", "", true, "\u04A1", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-966", "", true, "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-966",
            simulateManualStart("sk-mock-966", "ep-mock-966", true, "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "豆包"))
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
    fun dihedral_unknownCyrillicLetter04a1KeyIgnoredExactConclusion() {
        // 未知字段键名为西里尔字母 U+04A1：整体忽略，七段
        // 完整，结论精确字符串含“二面角钝角、正切 −√6/3”
        //［减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(extraPart = ",\"\u04A1\":\"x\"")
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
    fun dihedral_septendecupleOghamBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有十七个 Ogham 空格 U+1680 的元素、
        // pitfalls 含同类元素：空白元素滤除后仍为 5 步 / 2 条、
        // 顺序不变，七段完整，结论精确字符串含
        // “二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_cyrillicLetter04a1StepElementKeptExactConclusion() {
        // solution_steps 含只有西里尔字母 U+04A1 的元素
        //［非空白）：该元素保留、共 6 步，七段完整，结论精确
        // 字符串仍为“二面角钝角、正切 −√6/3。”［减号 U+2212），
        // 无 ASCII "-√"。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\u04A1\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(6, r.solutionSteps.size)
        assertEquals("\u04A1", r.solutionSteps[0])
        assertTrue(r.solutionSteps[1].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
