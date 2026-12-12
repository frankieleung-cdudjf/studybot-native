// StudyBot v9.60 Lane E — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.59 主线 1603 个 JVM 用例，本文件新增 40 个，合计 1643 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7（拍照/相册识别后的数理化生典型
// OCR 题干：导数极值/牛顿第二定律/铁与稀盐酸/豌豆自交，含 OCR 噪声字符）/
// 截断与围栏边界 7 / 解析类型宽容与公式渲染保留 8 / HTTP 错误组合 6 /
// IOException 分类（异常/超时）5 / 手动开始守卫顺序（无 Key 降级、哨兵、
// OCR 门）4 / 立体几何七段结构 3（结论锁定「二面角钝角、正切 −√6/3」，
// 减号 U+2212）。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-960、ep-mock-960），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件用例名逐条去重，
// 并机器扫描既有全部 \uXXXX 码点、mapHttpError 状态码、计数与异常类名，
// 新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（候选重复/不可行 → 备选顶上）：
//  ① 空白单字符集已穷尽、九 U+1680 组合各槽位 V959 已用 →
//     本轮空白槽改用十 U+1680 组合（守卫空 Key 用十一 U+1680、
//     哨兵两侧各十 U+1680），非空白槽改用 U+20EA（既有
//     测试从未出现，组合符号标记，探针证实非空白；本轮用
//     U+20EA–U+20EF）；
//  ② OCR U+20E4/U+20E5、provider U+063E/U+063F 后缀、
//     model U+20E6/U+20E7、OCR U+0640/U+0641、base64
//     U+08B1、score/pitfalls U+08AF/U+08B0（V959）→
//     OCR U+20EA/U+20EB、provider U+0643/U+0644 后缀、
//     model U+20EC/U+20ED、OCR U+0645/U+0646、base64
//     U+08B4、score/pitfalls U+08B2/U+08B3；
//  ③ 围栏标签 U+20E4、对象前十五右方括号、choices 元素为
//     负小数 -8.6/content 为小数 0.59、content 九 U+1680、
//     content 只有 U+20E4（V959）→ 围栏标签 U+20EA、
//     对象前十七右方括号、choices 元素为负小数 -9.7/content
//     为小数 0.68、content 十 U+1680 返回 null 且两侧各十
//     U+1680 包裹原样提取、content 只有 U+20EA；
//  ④ 全角叹号 U+FF01 分隔、未写完的大写指数 1E+ 截断（V959）→
//     全角井号 U+FF03 分隔、未写完的大写指数 2E+ 截断；
//  ⑤ 547–554 默认分支（V959）及更早各码 →
//     555/556/557/558/559/560/561/562 默认分支
//     （机器扫描证实 555–562 从未用作 mapHttpError 状态码）；
//  ⑥ 503 U+20E4 保留/九 U+1680 回落、body 前导 U+20E4
//     与尾带九 U+1680 均回落（V959）→
//     503 U+20EA 保留/十 U+1680 回落、body 前导 U+20EA
//     与尾带十 U+1680 均回落；
//  ⑦ SyncFailedException 只有 U+20E4 的 message 与 timeout
//     子串 message、九 U+1680 message 详情保留、直接
//     InterruptedIOException 只有 U+20E4 的 message、
//     U+20E4 包裹/插入 timeout、格鲁吉亚 ti<U+10E6>eout/
//     timeou<U+10E7>（V959）→ SyncFailedException 只有
//     U+20EA 的 message 与 timeout 子串 message、十 U+1680
//     message 详情保留、U+20EA 包裹 timeout 仍判超时、
//     time<U+20EA>out/timed<U+20EB>out、格鲁吉亚
//     ti<U+10E9>eout/timeou<U+10EA>；
//  ⑧ 立体几何未知 U+20E4 键、九 U+1680 空白元素、只有
//     U+20E4 的步骤元素（V959）→ 未知 U+20EA 键、
//     十 U+1680 空白元素滤除、只有 U+20EA 的步骤元素
//     保留，结论锁定精确字符串「二面角钝角、正切 −√6/3」
//     （减号 U+2212）；
//  ⑨ 150 条 pitfalls（V959）→ 125 条 pitfalls 条数与顺序
//     （扫描证实 125 计数未用）；
//  ⑩ conclusion U+0642 与 U+20E4、格鲁吉亚 U+10E8 与
//     analysis U+20E8/U+20E9（V959）→ conclusion 阿拉伯
//     字母 U+0647 与 U+20EA、格鲁吉亚 U+10EB 与 analysis
//     U+20EE/U+20EF。
// 空白口径注：探针实测（JDK 21 Character.isWhitespace/
// isSpaceChar）U+1680 算空白且 Kotlin trim 去除；
// U+20EA–U+20EF（组合符号标记）、U+0643–U+0647、
// U+08B2/U+08B3/U+08B4、U+FF03（全角井号）、
// U+10E9/U+10EA/U+10EB（格鲁吉亚字母）均不算空白、trim 不去除；
// 探针同时证实 SyncFailedException 为 IOException。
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

class PhotoSolveProtocolV960Test {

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
    fun dualKey_decupleOghamSpaceOcrBlankBothProviders() {
        // OCR 只有十个 Ogham 空格 U+1680（空白）：两路都不拼接
        // OCR 段，豆包仍发图（与 V959 九 U+1680 互补）。
        val ocr = "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_combiningMark20EAAnd20EBOcrAppendedBothProviders() {
        // OCR 只有组合标记 U+20EA/U+20EB：不可见但不算空白，
        // 视为有题干，两路都拼接 OCR 段（豆包同时发图；
        // 与 V959 U+20E4/U+20E5 互补）。
        val ocr = "\u20EA\u20EB"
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
    fun dualKey_providerArabic0643SuffixFallsBackDeepSeek() {
        // provider "豆包<U+0643>" / "豆包<U+0644>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //（与 V959 阿拉伯符 U+063E/U+063F 后缀互补）。
        for (provider in listOf("豆包\u0643", "豆包\u0644")) {
            assertEquals(
                "https://api.deepseek.com/chat/completions",
                PhotoSolveProtocol.endpointUrl(provider))
            assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(provider))
            val body = PhotoSolveProtocol.buildRequestJson(
                provider, PhotoSolveProtocol.defaultModel(provider), "生物：Dd 自交后代高茎比例。", "QUJD")
            assertFalse(body.contains("image_url"))
            assertTrue(body.contains("生物：Dd 自交后代高茎比例。"))
        }
    }

    @Test
    fun dualKey_doubaoDecupleOghamBase64DegradesCombiningMark20EASends() {
        // 豆包 base64 只有十个 Ogham 空格 U+1680（空白）：退化纯文字、
        // 不发图；base64 只有组合标记 U+20EA（非空白）：
        // 只判空白不验编码，原样拼进 image_url 发出；DeepSeek
        // 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u20EA")
        assertTrue(filler.contains("data:image/jpeg;base64,\u20EA"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\u20EA")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u20EA"))
    }

    @Test
    fun dualKey_modelCombiningMarks20EC20EDPreservedBothProvidersNoAuth() {
        // model 名含组合标记 U+20EC 与 U+20ED：只是普通 model
        // 字段原样发出，两路请求体均不含 Authorization/Bearer
        //（Key 只走请求头；与 V959 U+20E6/U+20E7 互补）。
        val model = "ep-mock-960\u20EC\u20EDx"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "数学：f(x)=x³-3x 求极值。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "数学：f(x)=x³-3x 求极值。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-960"))
            // 流式关闭锁定：两路均为非流式请求。
            assertTrue(body.contains("\"stream\":false"))
            assertFalse(body.contains("\"stream\":true"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrArabic0645And0646PreservedBothBodies() {
        // OCR 含阿拉伯字母 U+0645 与阿拉伯字母 U+0646：
        // 非空白、不清洗，两路请求体原样保留并拼接 OCR 段。
        val ocr = "化学：Fe+2HCl=FeCl₂+H₂↑\u0645\u0646求氢气体积。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-960", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u0645'))
            assertTrue(body.contains('\u0646'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoArabicMark08b4Base64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带阿拉伯字母 U+08B4：
        // 非空白，只判空白不验编码，原样拼进 image_url 发出；
        // DeepSeek 不含该符、不发图（与 V959 U+08B1 互补）。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "物理：F=ma，m=2kg，F=10N 求 a。", "QUJD\u08B4")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\u08B4"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\u08B4")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u08B4"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_languageTagWithCombiningMark20EAParsesComplete() {
        // 围栏语言标签写成 json<U+20EA>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断（与 V959 语言标签带 U+20E4 互补）。
        val text = "```json\u20EA\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingSeptendecupleCloseBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前有十七个右方括号：逐个 "{" 尝试仍抠出完整
        // 对象、解析完整；文本以 "]" 开头，不判截断
        //（与 V959 对象前十五右方括号互补）。
        val complete = completeJson("化学")
        val text = "]]]]]]]]]]]]]]]]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_fullWidthNumberSignBalancedFallback() {
        // 键值用全角井号 U+FF03 分隔（{"conclusion"＃"c"}）：
        // 花括号平衡、抠不出合法对象，不判截断，原文单步兜底
        //（与既有箭头/等号/分号/竖线/脱字符/全角竖线/全角波浪线/全角低线/全角右方括号/全角脱字符/全角重音符/全角小于号/全角大于号/全角等号/全角叹号分隔互补）。
        val text = "{\"conclusion\"\uFF03\"c\"}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_unfinishedTwoUpperExponentPlusValueIsTruncated() {
        // 文本在值处以未写完的大写指数 2E+ 结尾：左花括号多于右
        // 花括号且抠不出合法对象，判截断，原文单步兜底不丢内容
        //（与 V959 未写完的指数 1E+ 互补；既有关键字前缀已穷尽，改用指数截断）。
        val text = "{\"conclusion\":2E+"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_negativeDecimal97ChoiceElementAndDecimal068ContentReturnNull() {
        // choices 元素为负小数 -9.7 / content 为小数 0.68：取
        // content 失败，提取返回 null，不闪退（与 V959
        // choices 元素为负小数 -8.6/content 为小数 0.59 及既有
        // choices 为 null/对象/字符串/整数、content 为
        // 布尔/null/数组/对象 互补）。
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[-9.7]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":0.68}}]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_contentDecupleOghamReturnsNullDecuplePaddedCompleteKeptVerbatim() {
        // content 只有十个 Ogham 空格 U+1680（空白，JSON 内写
        // \u1680 转义）：提取返回 null；content 两侧各带十个包裹
        // 完整对象：提取原样保留两侧空白，解析时 trim 后七段完整。
        assertNull(PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}]}"))
        val complete = completeJson("生物")
        val escaped = complete.replace("\\", "\\\\").replace("\"", "\\\"")
        val extracted = PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680" + escaped + "\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}]}")
        assertEquals("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680" + complete + "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun envelope_contentOnlyCombiningMark20EAPreserved() {
        // content 只有组合标记 U+20EA（非空白）：提取原样
        // 返回该符、不判空；解析走原文单步兜底
        //（与 V959 content 只有 U+20E4 互补）。
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\u20EA"))
        assertEquals("\u20EA", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\u20EA"), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_stepsDecupleOghamFilteredCombiningMark20EAKept() {
        // steps 中只有十个 Ogham 空格 U+1680 的元素（空白，滤除）与
        // 只有组合标记 U+20EA 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u20EA\",\"第1步\"]}")
        assertEquals(listOf("\u20EA", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_combiningMark20EBQuestionKeptDecupleOghamSubjectMissingOnly() {
        // question 只有组合标记 U+20EB（非空白）：不算缺失、
        // 原样保留；subject 只有十个 Ogham 空格 U+1680（空白）：
        // 只缺“学科”。
        val json = "{\"question\":\"\u20EB\",\"subject\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\u20EB", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_arabic0647And20EAConclusionPreservedComplete() {
        // conclusion 含阿拉伯字母 U+0647 与 U+20EA：
        // 逐字原样保留，不清洗，七段完整。
        val conclusion = "\u0647答案是 f(1)=2。\u20EA"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u0647'))
        assertTrue(r.conclusion.contains('\u20EA'))
    }

    @Test
    fun parse_scoreArabicMark08b2KeptPitfallsArabicMark08b3Kept() {
        // score_points 中阿拉伯字母 U+08B2 元素保留、十 U+1680
        // 元素滤除；pitfalls 中 U+08B3 元素保留、十 U+1680
        // 元素滤除。
        val json = "{\"score_points\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u08B2\",\"p\"]," +
            "\"pitfalls\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u08B3\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\u08B2", "p"), r.scorePoints)
        assertEquals(listOf("\u08B3", "f"), r.pitfalls)
    }

    @Test
    fun parse_oneHundredTwentyFivePitfallsOrderPreservedComplete() {
        // pitfalls 共 125 条：条数与首尾顺序原样保留，七段
        // 完整（与既有 500/300 条 score_points、512/425/400/350/250/175/150 条
        // pitfalls、100/1000 条 steps 互补）。
        val points = (1..125).joinToString(",") { "\"易错点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":[$points]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(125, r.pitfalls.size)
        assertEquals("易错点1", r.pitfalls.first())
        assertEquals("易错点125", r.pitfalls.last())
    }

    @Test
    fun parse_unknownCombiningMark20EAKeyIgnoredComplete() {
        // 未知字段的键名是组合标记 U+20EA：整体忽略，七段
        // 完整且各段值不受影响（与 V959 未知 U+20E4 键互补）。
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\u20EA\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionGeorgian10ebPreservedComplete() {
        // conclusion 含格鲁吉亚字母 U+10EB：逐字原样保留，
        // 不清洗，七段完整。
        val conclusion = "答案\u10EB是2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u10EB'))
    }

    @Test
    fun parse_analysisCombiningMarks20EE20EFPreservedComplete() {
        // analysis 含组合标记 U+20EE/U+20EF：逐字原样保留，
        // 不清洗，七段完整（与 V959 U+20E8/U+20E9 互补）。
        val analysis = "先找平面角\u20EE，再求正切\u20EF。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\"," +
            "\"analysis\":\"$analysis\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(analysis, r.analysis)
        assertTrue(r.analysis.contains('\u20EE'))
        assertTrue(r.analysis.contains('\u20EF'))
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_555And556DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 555 / 556：默认分支状态码与服务端信息
        // 同时保留。
        val e555 = PhotoSolveProtocol.mapHttpError(
            555, """{"error":{"message":"mock status five five five"}}""", "DeepSeek")
        assertTrue(e555.message!!.contains("HTTP 555：mock status five five five"))
        val e556 = PhotoSolveProtocol.mapHttpError(
            556, """{"error":{"message":"mock status five five six"}}""", "豆包")
        assertTrue(e556.message!!.contains("HTTP 556：mock status five five six"))
        assertNotEquals(e555.message, e556.message)
    }

    @Test
    fun http_557And558DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 557 / 558：默认分支状态码与服务端信息
        // 同时保留。
        val e557 = PhotoSolveProtocol.mapHttpError(
            557, """{"error":{"message":"mock status five five seven"}}""", "豆包")
        assertTrue(e557.message!!.contains("HTTP 557：mock status five five seven"))
        val e558 = PhotoSolveProtocol.mapHttpError(
            558, """{"error":{"message":"mock status five five eight"}}""", "DeepSeek")
        assertTrue(e558.message!!.contains("HTTP 558：mock status five five eight"))
        assertNotEquals(e557.message, e558.message)
    }

    @Test
    fun http_559And560DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 559 / 560：默认分支状态码与服务端信息
        // 同时保留。
        val e559 = PhotoSolveProtocol.mapHttpError(
            559, """{"error":{"message":"mock status five five nine"}}""", "DeepSeek")
        assertTrue(e559.message!!.contains("HTTP 559：mock status five five nine"))
        val e560 = PhotoSolveProtocol.mapHttpError(
            560, """{"error":{"message":"mock status five six zero"}}""", "豆包")
        assertTrue(e560.message!!.contains("HTTP 560：mock status five six zero"))
        assertNotEquals(e559.message, e560.message)
    }

    @Test
    fun http_561And562DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 561 / 562：默认分支状态码与服务端信息
        // 同时保留。
        val e561 = PhotoSolveProtocol.mapHttpError(
            561, """{"error":{"message":"mock status five six one"}}""", "豆包")
        assertTrue(e561.message!!.contains("HTTP 561：mock status five six one"))
        val e562 = PhotoSolveProtocol.mapHttpError(
            562, """{"error":{"message":"mock status five six two"}}""", "DeepSeek")
        assertTrue(e562.message!!.contains("HTTP 562：mock status five six two"))
        assertNotEquals(e561.message, e562.message)
    }

    @Test
    fun http_503CombiningMark20EAOnlyMessageKeptDecupleOghamFallsBack() {
        // 默认分支 message 只有组合标记 U+20EA（非空白）：
        // 原样保留在详情里；只有十个 Ogham 空格 U+1680 时回落
        // 为只剩状态码（与 V959 U+20E4 保留/九 U+1680 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u20EA\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\u20EA"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503Leading20EABodyAndTrailingDecupleOghamBodyFallBack() {
        // 默认分支 body 前导 U+20EA（非 JSON 空白）：整体解析
        // 失败，回落为只剩状态码、服务端信息不透传；body 尾带
        // 十个 Ogham 空格 U+1680（非 JSON 空白）同样解析失败
        // 回落（与 V959 前导 U+20E4 与尾带九 U+1680 回落互补）。
        val leading = PhotoSolveProtocol.mapHttpError(
            503, "\u20EA{\"error\":{\"message\":\"mock wrapped\"}}", "DeepSeek")
        assertTrue(leading.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(leading.message!!.contains("mock wrapped"))
        val trailing = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"mock wrapped\"}}\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680", "豆包")
        assertTrue(trailing.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(trailing.message!!.contains("mock wrapped"))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_syncFailed20EAOnlyMessageNetworkDirectInterrupted20EATimeout() {
        // SyncFailedException 只有 U+20EA 的 message：按网络
        // 错误处理，详情原样保留该符；直接
        // InterruptedIOException 只有 U+20EA 的 message：
        // 按类型判超时，不看 message（与 V959
        // SyncFailedException 只有 U+20E4 的 message、直接
        // InterruptedIOException 只有 U+20E4 的 message 互补；
        // 候选 OptionalDataException 构造器包级私有、
        // ActivationException 在 JDK 21 不存在，均不可用）。
        val selector = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("\u20EA"))
        assertTrue(selector.message!!.contains("网络连接失败"))
        assertTrue(selector.message!!.contains("\u20EA"))
        assertFalse(selector.message!!.contains("请求超时"))
        val interrupted = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException("\u20EA"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, interrupted.message)
    }

    @Test
    fun classify_syncFailedTimeoutSubstringTimeoutDecupleOghamMessageNetwork() {
        // SyncFailedException 的 message 含 "timeout" 子串：
        // 非 InterruptedIOException 也按子串判超时；
        // message 只有十个 Ogham 空格 U+1680（非空字符串）时
        // 按网络错误处理，详情原样保留十个空白、不回落
        // “未知网络错误”（与 V959 SyncFailedException 九 U+1680
        // message 详情保留互补）。
        val timeout = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("mock timeout while syncing"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, timeout.message)
        val blank = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"))
        assertTrue(blank.message!!.contains("网络连接失败"))
        assertTrue(blank.message!!.contains("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680"))
        assertFalse(blank.message!!.contains("未知网络错误"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, blank.message)
    }

    @Test
    fun classify_combiningMark20EAAroundTimeoutStillTimeout() {
        // 组合标记 U+20EA 在 "timeout" 前缀/后缀包裹：仍含
        // ASCII "timeout" 子串，判超时（与插入打断子串的
        // time<U+20EA>out 相对照）。
        val prefix = PhotoSolveProtocol.classifyIOException(
            IOException("\u20EAtimeout"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, prefix.message)
        val suffix = PhotoSolveProtocol.classifyIOException(
            IOException("timeout\u20EA"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, suffix.message)
    }

    @Test
    fun classify_timeCombiningMark20EAOutAndTimedCombiningMark20EBOutNotTimeout() {
        // "time<U+20EA>out" 与 "timed<U+20EB>out" 都不含 ASCII
        // "timed out"/"timeout" 子串：按网络错误处理，详情原样
        // 保留（与 V959 time<U+20E4>out/timed<U+20E5>out 互补）。
        val vsC = PhotoSolveProtocol.classifyIOException(
            IOException("time\u20EAout"))
        assertTrue(vsC.message!!.contains("网络连接失败"))
        assertTrue(vsC.message!!.contains("time\u20EAout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, vsC.message)
        val vsD = PhotoSolveProtocol.classifyIOException(
            IOException("timed\u20EBout"))
        assertTrue(vsD.message!!.contains("网络连接失败"))
        assertTrue(vsD.message!!.contains("timed\u20EBout"))
        assertFalse(vsD.message!!.contains("请求超时"))
    }

    @Test
    fun classify_georgianChinAndCanTimeoutIsNetworkNotTimeout() {
        // 格鲁吉亚字母拼成的 "ti<U+10E9>eout"（par 代 m）与
        // "timeou<U+10EA>"（zhar 代末尾 t）不含 ASCII
        // "timeout" 子串：按网络错误处理，详情原样保留
        //（与 V959 格鲁吉亚 ti<U+10E6>eout/timeou<U+10E7> 互补）。
        val ini = PhotoSolveProtocol.classifyIOException(
            IOException("ti\u10E9eout"))
        assertTrue(ini.message!!.contains("网络连接失败"))
        assertTrue(ini.message!!.contains("ti\u10E9eout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, ini.message)
        val uni = PhotoSolveProtocol.classifyIOException(
            IOException("timeou\u10EA"))
        assertTrue(uni.message!!.contains("网络连接失败"))
        assertTrue(uni.message!!.contains("timeou\u10EA"))
        assertFalse(uni.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_decupleOghamAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧各十个 Ogham 空格 U+1680：trim 后命中哨兵，model 两侧
        // 同类空白一并 trim 保留 ep 占位，DeepSeek 空 OCR 也
        // 直通 mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-960",
            simulateManualStart(
                "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680TEST-MOCK\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680ep-mock-960\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680TEST-MOCK\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_undecupleOghamOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有十一个 Ogham 空格 U+1680：trim 后为空，先报未配置
        // Key，优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_combiningMark20EAAroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧组合标记 U+20EA：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\u20EATEST-MOCK\u20EA", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\u20EATEST-MOCK\u20EA", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_combiningMark20EAOnlyOcrProceedsDecupleOghamOcrGated() {
        // OCR 只有组合标记 U+20EA（非空白）：DeepSeek 放行；
        // OCR 只有十个 Ogham 空格 U+1680（空白）：DeepSeek 被 OCR 门
        // 拦下，豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-960", "", true, "\u20EA", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-960", "", true, "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-960",
            simulateManualStart("sk-mock-960", "ep-mock-960", true, "\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680\u1680", "豆包"))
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
    fun dihedral_unknownCombiningMark20EAKeyIgnoredExactConclusion() {
        // 未知字段键名为组合标记 U+20EA：整体忽略，七段
        // 完整，结论精确字符串含“二面角钝角、正切 −√6/3”
        //（减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(extraPart = ",\"\u20EA\":\"x\"")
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
    fun dihedral_decupleOghamBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有十个 Ogham 空格 U+1680 的元素、
        // pitfalls 含同类元素：空白元素滤除后仍为 5 步 / 2 条、
        // 顺序不变，七段完整，结论精确字符串含
        // “二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\\u1680\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_combiningMark20EAStepElementKeptExactConclusion() {
        // solution_steps 含只有组合标记 U+20EA 的元素
        //（非空白）：该元素保留、共 6 步，七段完整，结论精确
        // 字符串仍为“二面角钝角、正切 −√6/3。”（减号 U+2212），
        // 无 ASCII "-√"。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\u20EA\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(6, r.solutionSteps.size)
        assertEquals("\u20EA", r.solutionSteps[0])
        assertTrue(r.solutionSteps[1].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
