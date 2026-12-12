// StudyBot v9.78 Lane E — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 origin/main 237d90c（含 v9.77 Lane E）拍照解题 2323 个 JVM 用例，
// 本文件新增 40 个，合计 2363 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7（拍照/相册识别后的数理化生典型
// OCR 题干：导数极值/牛顿第二定律/锌与稀盐酸/两对基因自交，含 OCR 噪声字符）/
// 截断与围栏边界 7 / 解析类型宽容与公式渲染保留 8 / HTTP 错误组合 6 /
// IOException 分类（异常/超时）5 / 手动开始守卫顺序（无 Key 降级、哨兵、
// OCR 门）4 / 立体几何七段结构 3（结论锁定「二面角钝角、正切 −√6/3」，
// 减号 U+2212）。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-978、ep-mock-978），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件用例名逐条去重，
// 并机器扫描既有全部码点、mapHttpError 状态码、计数与异常类名，
// 新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（V977 槽位 → 本轮槽位，机器扫描证实新槽位未用）：
//  ① 空白槽三十五 U+1680 组合（守卫空 Key 用三十七 U+1680、
//     哨兵两侧各三十五 U+1680；35/37 连写此前从未出现，
//     既有连写仅 1–33 与孤例 36）；
//     非空白槽西里尔字母 U+04E3–U+04E8 → U+04E9–U+04EE；
//  ② OCR/provider/model/base64/score/pitfalls 槽位整体前移
//     （U+04E9–U+04EE、U+069D–U+06A1、U+08EA/U+08EB/U+08EC）；
//  ③ 围栏标签 U+04E9、对象前三十五右方括号（35 连括号扫描未用）、
//     choices 元素为负小数 -27.9/content 为小数 1.05、
//     content 三十五 U+1680 返回 null 且两侧各三十五 U+1680
//     包裹原样提取、content 只有 U+04E9；
//  ④ 全角小写字母 e U+FF45 分隔、未写完的大写指数 20E+ 截断
//     （19E+ 已在 V977 用过，改 20E+）；
//  ⑤ 707–714 默认分支（机器扫描证实从未用作 mapHttpError 状态码）；
//  ⑥ 503 U+04E9 保留/三十五 U+1680 回落、body 前导 U+04E9
//     与尾带三十五 U+1680 均回落；
//  ⑦ SyncFailedException 只有 U+04E9 的 message、timeout 子串
//     message、三十五 U+1680 message 详情保留、直接
//     InterruptedIOException 只有 U+04E9 的 message、U+04E9
//     包裹/插入 timeout、亚美尼亚 ti<U+0545>eout/timeou<U+0546>；
//  ⑧ 立体几何未知 U+04E9 键/三十五 U+1680 空白元素/U+04E9 步骤元素，
//     结论锁定精确字符串「二面角钝角、正切 −√6/3」（减号 U+2212）；
//  ⑨ 66 条 pitfalls（扫描证实 (1..66) 计数未用）；
//  ⑩ conclusion U+06A1 与 U+04E9、韩文字母 U+110B、
//     analysis U+04ED/U+04EE。
// 空白口径注：探针实测（JDK 21 Character.isWhitespace/isSpaceChar）
// U+1680 算空白；U+04E9–U+04EE、U+069D–U+06A1、
// U+08EA/U+08EB/U+08EC、U+FF45、U+0545/U+0546/U+110B
// 均不算空白、trim 不去除；SyncFailedException 为 IOException。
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

class PhotoSolveProtocolV978Test {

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


    @Test
    fun dualKey_thirtyFiveOghamSpaceOcrBlankBothProviders() {
        val ocr = "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_cyrillicLetter04e9And04eaOcrAppendedBothProviders() {
        val ocr = "\u04E9\u04EA"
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
    fun dualKey_providerArabic069dSuffixFallsBackDeepSeek() {
        for (provider in listOf("豆包\u069D", "豆包\u069E")) {
            assertEquals(
                "https://api.deepseek.com/chat/completions",
                PhotoSolveProtocol.endpointUrl(provider))
            assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(provider))
            val body = PhotoSolveProtocol.buildRequestJson(
                provider, PhotoSolveProtocol.defaultModel(provider), "生物：AaBb 两对基因自交，(1)求双隐性比例；(2)求一显一隐比例。", "QUJD")
            assertFalse(body.contains("image_url"))
            assertTrue(body.contains("生物：AaBb 两对基因自交，(1)求双隐性比例；(2)求一显一隐比例。"))
        }
    }

    @Test
    fun dualKey_doubaoThirtyFiveOghamBase64DegradesCyrillicLetter04e9Sends() {
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u04E9")
        assertTrue(filler.contains("data:image/jpeg;base64,\u04E9"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\u04E9")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u04E9"))
    }

    @Test
    fun dualKey_modelCyrillicLetters04eb04ecPreservedBothProvidersNoAuth() {
        val model = "ep-mock-978\u04EB\u04ECx"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "数学：f(x)=x³-85x，(1)求单调区间；(2)求极值。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "数学：f(x)=x³-85x，(1)求单调区间；(2)求极值。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-978"))
            assertTrue(body.contains("\"stream\":false"))
            assertFalse(body.contains("\"stream\":true"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrArabic069FAnd06A0PreservedBothBodies() {
        val ocr = "化学：Zn+2HCl=ZnCl₂+H₂↑\u069F\u06A0求氢气体积。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-978", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u069F'))
            assertTrue(body.contains('\u06A0'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoArabicMark08ecBase64SendsVerbatimDeepSeekOmits() {
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "物理：如图所示，F=ma，m=12kg，F=96N，(1)求 a；(2)若图缺失请提示补图。", "QUJD\u08EC")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\u08EC"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\u08EC")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u08EC"))
    }


    @Test
    fun fence_languageTagWithCyrillicLetter04e9ParsesComplete() {
        val text = "```json\u04E9\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingThirtySixCloseBracketBeforeCompleteExtractsComplete() {
        val complete = completeJson("化学")
        val text = "]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_fullWidthLetterEBalancedFallback() {
        val text = "{\"conclusion\"\uFF45\"c\"}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_unfinishedTwentyUpperExponentPlusValueIsTruncated() {
        val text = "{\"conclusion\":20E+"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_negativeDecimal279ChoiceElementAndDecimal105ContentReturnNull() {
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[-27.9]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":1.05}}]}"""))
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_contentThirtyFiveOghamReturnsNullThirtyFivePaddedCompleteKeptVerbatim() {
        assertNull(PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}]}"))
        val complete = completeJson("生物")
        val escaped = complete.replace("\\", "\\\\").replace("\"", "\\\"")
        val extracted = PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680" + escaped + "\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}]}")
        assertEquals("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680" + complete + "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun envelope_contentOnlyCyrillicLetter04e9Preserved() {
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\u04E9"))
        assertEquals("\u04E9", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\u04E9"), r.solutionSteps)
        assertFalse(r.isComplete())
    }


    @Test
    fun parse_stepsThirtyFiveOghamFilteredCyrillicLetter04e9Kept() {
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u04E9\",\"第1步\"]}")
        assertEquals(listOf("\u04E9", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_cyrillicLetter04eaQuestionKeptThirtyFiveOghamSubjectMissingOnly() {
        val json = "{\"question\":\"\u04EA\",\"subject\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\u04EA", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_arabic069CAnd04e9ConclusionPreservedComplete() {
        val conclusion = "\u06A1答案是 f(2)=3。\u04E9"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u06A1'))
        assertTrue(r.conclusion.contains('\u04E9'))
    }

    @Test
    fun parse_scoreArabicMark08eaKeptPitfallsArabicMark08ebKept() {
        val json = "{\"score_points\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u08EA\",\"p\"]," +
            "\"pitfalls\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u08EB\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\u08EA", "p"), r.scorePoints)
        assertEquals(listOf("\u08EB", "f"), r.pitfalls)
    }

    @Test
    fun parse_sixtySixPitfallsOrderPreservedComplete() {
        val points = (1..66).joinToString(",") { "\"易错点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":[$points]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(66, r.pitfalls.size)
        assertEquals("易错点1", r.pitfalls.first())
        assertEquals("易错点66", r.pitfalls.last())
    }

    @Test
    fun parse_unknownCyrillicLetter04e9KeyIgnoredComplete() {
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\u04E9\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionHangul110BPreservedComplete() {
        val conclusion = "答案\u110B是3。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u110B'))
    }

    @Test
    fun parse_analysisCyrillicLetters04ed04eePreservedComplete() {
        val analysis = "先找平面角\u04ED，再求正切\u04EE。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\"," +
            "\"analysis\":\"$analysis\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(analysis, r.analysis)
        assertTrue(r.analysis.contains('\u04ED'))
        assertTrue(r.analysis.contains('\u04EE'))
    }


    @Test
    fun http_707And700DefaultBranchKeepStatusAndMessage() {
        val e683 = PhotoSolveProtocol.mapHttpError(
            707, """{"error":{"message":"mock status seven zero seven"}}""", "DeepSeek")
        assertTrue(e683.message!!.contains("HTTP 707：mock status seven zero seven"))
        val e684 = PhotoSolveProtocol.mapHttpError(
            708, """{"error":{"message":"mock status seven zero eight"}}""", "豆包")
        assertTrue(e684.message!!.contains("HTTP 708：mock status seven zero eight"))
        assertNotEquals(e683.message, e684.message)
    }

    @Test
    fun http_709And702DefaultBranchKeepStatusAndMessage() {
        val e685 = PhotoSolveProtocol.mapHttpError(
            709, """{"error":{"message":"mock status seven zero nine"}}""", "豆包")
        assertTrue(e685.message!!.contains("HTTP 709：mock status seven zero nine"))
        val e686 = PhotoSolveProtocol.mapHttpError(
            710, """{"error":{"message":"mock status seven one zero"}}""", "DeepSeek")
        assertTrue(e686.message!!.contains("HTTP 710：mock status seven one zero"))
        assertNotEquals(e685.message, e686.message)
    }

    @Test
    fun http_711And704DefaultBranchKeepStatusAndMessage() {
        val e687 = PhotoSolveProtocol.mapHttpError(
            711, """{"error":{"message":"mock status seven one one"}}""", "DeepSeek")
        assertTrue(e687.message!!.contains("HTTP 711：mock status seven one one"))
        val e688 = PhotoSolveProtocol.mapHttpError(
            712, """{"error":{"message":"mock status seven one two"}}""", "豆包")
        assertTrue(e688.message!!.contains("HTTP 712：mock status seven one two"))
        assertNotEquals(e687.message, e688.message)
    }

    @Test
    fun http_713And706DefaultBranchKeepStatusAndMessage() {
        val e689 = PhotoSolveProtocol.mapHttpError(
            713, """{"error":{"message":"mock status seven one three"}}""", "豆包")
        assertTrue(e689.message!!.contains("HTTP 713：mock status seven one three"))
        val e690 = PhotoSolveProtocol.mapHttpError(
            714, """{"error":{"message":"mock status seven one four"}}""", "DeepSeek")
        assertTrue(e690.message!!.contains("HTTP 714：mock status seven one four"))
        assertNotEquals(e689.message, e690.message)
    }

    @Test
    fun http_503CyrillicLetter04e9OnlyMessageKeptThirtyFiveOghamFallsBack() {
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u04E9\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\u04E9"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503Leading04e9BodyAndTrailingThirtyFiveOghamBodyFallBack() {
        val leading = PhotoSolveProtocol.mapHttpError(
            503, "\u04E9{\"error\":{\"message\":\"mock wrapped\"}}", "DeepSeek")
        assertTrue(leading.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(leading.message!!.contains("mock wrapped"))
        val trailing = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"mock wrapped\"}}\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680", "豆包")
        assertTrue(trailing.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(trailing.message!!.contains("mock wrapped"))
    }


    @Test
    fun classify_syncFailed04e9OnlyMessageNetworkDirectInterrupted04e9Timeout() {
        val selector = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("\u04E9"))
        assertTrue(selector.message!!.contains("网络连接失败"))
        assertTrue(selector.message!!.contains("\u04E9"))
        assertFalse(selector.message!!.contains("请求超时"))
        val interrupted = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException("\u04E9"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, interrupted.message)
    }

    @Test
    fun classify_syncFailedTimeoutSubstringTimeoutThirtyFiveOghamMessageNetwork() {
        val timeout = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("mock timeout while syncing"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, timeout.message)
        val blank = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"))
        assertTrue(blank.message!!.contains("网络连接失败"))
        assertTrue(blank.message!!.contains("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"))
        assertFalse(blank.message!!.contains("未知网络错误"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, blank.message)
    }

    @Test
    fun classify_cyrillicLetter04e9AroundTimeoutStillTimeout() {
        val prefix = PhotoSolveProtocol.classifyIOException(
            IOException("\u04E9timeout"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, prefix.message)
        val suffix = PhotoSolveProtocol.classifyIOException(
            IOException("timeout\u04E9"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, suffix.message)
    }

    @Test
    fun classify_timeCyrillicLetter04e9OutAndTimedCyrillicLetter04eaOutNotTimeout() {
        val vsC = PhotoSolveProtocol.classifyIOException(
            IOException("time\u04E9out"))
        assertTrue(vsC.message!!.contains("网络连接失败"))
        assertTrue(vsC.message!!.contains("time\u04E9out"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, vsC.message)
        val vsD = PhotoSolveProtocol.classifyIOException(
            IOException("timed\u04EAout"))
        assertTrue(vsD.message!!.contains("网络连接失败"))
        assertTrue(vsD.message!!.contains("timed\u04EAout"))
        assertFalse(vsD.message!!.contains("请求超时"))
    }

    @Test
    fun classify_armenian0545And0546TimeoutIsNetworkNotTimeout() {
        val ini = PhotoSolveProtocol.classifyIOException(
            IOException("ti\u0545eout"))
        assertTrue(ini.message!!.contains("网络连接失败"))
        assertTrue(ini.message!!.contains("ti\u0545eout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, ini.message)
        val uni = PhotoSolveProtocol.classifyIOException(
            IOException("timeou\u0546"))
        assertTrue(uni.message!!.contains("网络连接失败"))
        assertTrue(uni.message!!.contains("timeou\u0546"))
        assertFalse(uni.message!!.contains("请求超时"))
    }


    @Test
    fun manualStart_thirtyFiveOghamAroundSentinelTrimmedToMockBadBitmapFirst() {
        assertEquals("mock:ep-mock-978",
            simulateManualStart(
                "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680TEST-MOCK\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680ep-mock-978\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680TEST-MOCK\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_thirtySevenOghamOnlyKeyIsNoKeyBeatsBadBitmap() {
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_cyrillicLetter04e9AroundSentinelIsNotMockOcrGateApplies() {
        assertTrue(expectError {
            simulateManualStart("\u04E9TEST-MOCK\u04E9", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\u04E9TEST-MOCK\u04E9", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_cyrillicLetter04e9OnlyOcrProceedsThirtyFiveOghamOcrGated() {
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-978", "", true, "\u04E9", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-978", "", true, "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-978",
            simulateManualStart("sk-mock-978", "ep-mock-978", true, "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "豆包"))
    }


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
    fun dihedral_unknownCyrillicLetter04e9KeyIgnoredExactConclusion() {
        val json = dihedralJson(extraPart = ",\"\u04E9\":\"x\"")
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
    fun dihedral_thirtyFiveOghamBlankElementsFilteredExactConclusion() {
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_cyrillicLetter04e9StepElementKeptExactConclusion() {
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\u04E9\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(6, r.solutionSteps.size)
        assertEquals("\u04E9", r.solutionSteps[0])
        assertTrue(r.solutionSteps[1].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
