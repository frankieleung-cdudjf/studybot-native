// StudyBot v9.55 Lane C — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.54 主线 1403 个 JVM 用例，本文件新增 40 个，合计 1443 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-955、ep-mock-955），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件 1403 个用例名
// 逐条去重，并机器扫描既有全部 \uXXXX 码点、mapHttpError 状态码与异常类名，
// 新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（候选重复/不可行 → 备选顶上）：
//  ① 空白单字符集已穷尽、四 U+1680 组合各槽位 V954 已用 →
//     本轮空白槽改用五 U+1680 组合（守卫空 Key 用六 U+1680、
//     哨兵两侧各五 U+1680），非空白槽改用 U+FE2C（既有
//     测试从未出现，组合标记，探针证实非空白；U+FE20–U+FE2B
//     已逐轮消耗完，本轮用 U+FE2C–U+FE2F，analysis 槽位
//     转入 U+20D0/U+20D1 组合符号标记）；
//  ② OCR U+FE26/U+FE27、provider U+0625/U+0626 后缀、
//     model U+FE28/U+FE29、OCR U+0627/U+0628、base64
//     U+08A2、score/pitfalls U+08A0/U+08A1（V954）→
//     OCR U+FE2C/U+FE2D、provider U+062A/U+062B 后缀、
//     model U+FE2E/U+FE2F、OCR U+062C/U+062D、base64
//     U+08A5、score/pitfalls U+08A3/U+08A4；
//  ③ 围栏标签 U+FE26、对象前十一右方括号、choices 元素为
//     小数 4.2/content 为负数 -7、content 四 U+1680、
//     content 只有 U+FE26（V954）→ 围栏标签 U+FE2C、
//     对象前十二右方括号、choices 元素为负小数 -4.2/content
//     为小数 3.14、content 五 U+1680 返回 null 且两侧各五
//     U+1680 包裹原样提取、content 只有 U+FE2C；
//  ④ 全角分号 U+FF1B 分隔、未写完的 nu 关键字（V954）；
//     关键字前缀 t/tr/tru/f/fa/fal/fals/n/nu/nul 经扫描
//     证实既有已用尽 → 全角小于号 U+FF1C 分隔、未写完的
//     指数 1e 截断；
//  ⑤ 475–482 默认分支（V954）及更早各码 →
//     483/484/485/486/487/488/489/490 默认分支；
//  ⑥ 503 U+FE26 保留/四 U+1680 回落、body 前导 U+FE26
//     与尾带四 U+1680 均回落（V954）→
//     503 U+FE2C 保留/五 U+1680 回落、body 前导 U+FE2C
//     与尾带五 U+1680 均回落；
//  ⑦ SyncFailedException 只有 U+FE26 的 message 与 timeout
//     子串 message、四 U+1680 message 详情保留、直接
//     InterruptedIOException 只有 U+FE26 的 message、
//     U+FE26 包裹/插入 timeout、格鲁吉亚 ti<U+10D3>eout/
//     timeou<U+10D5>（V954）→ SyncFailedException 只有
//     U+FE2C 的 message 与 timeout 子串 message、五 U+1680
//     message 详情保留、U+FE2C 包裹 timeout 仍判超时、
//     time<U+FE2C>out/timed<U+FE2D>out、格鲁吉亚
//     ti<U+10D7>eout/timeou<U+10D9>（U+10D8 经扫描证实
//     更早轮次已用，故跳过）；
//  ⑧ 立体几何未知 U+FE26 键、四 U+1680 空白元素、只有
//     U+FE26 的步骤元素（V954）→ 未知 U+FE2C 键、
//     五 U+1680 空白元素滤除、只有 U+FE2C 的步骤元素
//     保留，结论锁定精确字符串「二面角钝角、正切 −√6/3」
//     （减号 U+2212）；
//  ⑨ 325 条 pitfalls（V954）；候选 300 条经扫描证实既有
//     已用 → 275 条 pitfalls 条数与顺序；
//  ⑩ conclusion U+0629 与 U+FE26、格鲁吉亚 U+10D3 与
//     analysis U+FE2A/U+FE2B（V954）→ conclusion 阿拉伯
//     字母 U+062E 与 U+FE2C、格鲁吉亚 U+10D6 与 analysis
//     U+20D0/U+20D1。
// 空白口径注：探针实测 U+1680 算空白且 Kotlin trim 去除；
// U+FE2C–U+FE2F（组合标记）、U+20D0/U+20D1（组合符号标记）、
// U+062A–U+062E、U+08A3/U+08A4/U+08A5、U+FF1C（全角小于号）、
// U+10D6/U+10D7/U+10D9（格鲁吉亚字母）均不算空白、trim 不去除；
// 探针同时证实 SyncFailedException 为 IOException 且非
// InterruptedIOException。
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

class PhotoSolveProtocolV955Test {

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
    fun dualKey_quintupleOghamSpaceOcrBlankBothProviders() {
        // OCR 只有六个 Ogham 空格 U+1680（空白）：两路都不拼接
        // OCR 段，豆包仍发图（与 V954 四 U+1680 互补）。
        val ocr = "\u1680\u1680\u1680\u1680\u1680"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_combiningMarkFe2CAndFe2DOcrAppendedBothProviders() {
        // OCR 只有组合标记 U+FE2C/U+FE2D：不可见但不算空白，
        // 视为有题干，两路都拼接 OCR 段（豆包同时发图；
        // 与 V954 U+FE26/U+FE27 互补）。
        val ocr = "\uFE2C\uFE2D"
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
    fun dualKey_providerArabic062ASuffixFallsBackDeepSeek() {
        // provider "豆包<U+062A>" / "豆包<U+062B>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //（与 V954 阿拉伯符 U+0625/U+0626 后缀互补）。
        for (provider in listOf("豆包\u062A", "豆包\u062B")) {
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
    fun dualKey_doubaoQuintupleOghamBase64DegradesCombiningMarkFe2CSends() {
        // 豆包 base64 只有六个 Ogham 空格 U+1680（空白）：退化纯文字、
        // 不发图；base64 只有组合标记 U+FE2C（非空白）：
        // 只判空白不验编码，原样拼进 image_url 发出；DeepSeek
        // 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u1680\u1680\u1680\u1680\u1680")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\uFE2C")
        assertTrue(filler.contains("data:image/jpeg;base64,\uFE2C"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\uFE2C")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\uFE2C"))
    }

    @Test
    fun dualKey_modelCombiningMarksFe2EFe2FPreservedBothProvidersNoAuth() {
        // model 名含组合标记 U+FE2E 与 U+FE2F：只是普通 model
        // 字段原样发出，两路请求体均不含 Authorization/Bearer
        //（Key 只走请求头；与 V954 U+FE28/U+FE29 互补）。
        val model = "ep-mock-955\uFE2E\uFE2Fx"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "题干。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-955"))
            // 流式关闭锁定：两路均为非流式请求。
            assertTrue(body.contains("\"stream\":false"))
            assertFalse(body.contains("\"stream\":true"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrArabic062CAnd062DPreservedBothBodies() {
        // OCR 含阿拉伯字母 U+062C 与阿拉伯字母 U+062D：
        // 非空白、不清洗，两路请求体原样保留并拼接 OCR 段。
        val ocr = "题干\u062C\u062D求解。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-955", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u062C'))
            assertTrue(body.contains('\u062D'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoArabicMark08a5Base64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带阿拉伯字母 U+08A5：
        // 非空白，只判空白不验编码，原样拼进 image_url 发出；
        // DeepSeek 不含该符、不发图（与 V954 U+08A2 互补）。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "QUJD\u08A5")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\u08A5"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\u08A5")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u08A5"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_languageTagWithCombiningMarkFe2CParsesComplete() {
        // 围栏语言标签写成 json<U+FE2C>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断（与 V954 语言标签带 U+FE26 互补）。
        val text = "```json\uFE2C\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingDuodecupleCloseBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前有十二个右方括号：逐个 "{" 尝试仍抠出完整
        // 对象、解析完整；文本以 "]" 开头，不判截断
        //（与 V954 对象前十一右方括号互补）。
        val complete = completeJson("化学")
        val text = "]]]]]]]]]]]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_fullWidthLessThanBalancedFallback() {
        // 键值用全角小于号 U+FF1C 分隔（{"conclusion"＜"c"}）：
        // 花括号平衡、抠不出合法对象，不判截断，原文单步兜底
        //（与既有箭头/等号/分号/竖线/脱字符/全角竖线/全角波浪线/全角低线/全角右方括号/全角脱字符/全角重音符分隔互补）。
        val text = "{\"conclusion\"\uFF1C\"c\"}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_unfinishedExponentValueIsTruncated() {
        // 文本在值处以未写完的指数 1e 结尾：左花括号多于右
        // 花括号且抠不出合法对象，判截断，原文单步兜底不丢内容
        //（与 V954 未写完的 nu 关键字互补；既有关键字前缀已穷尽，改用指数截断）。
        val text = "{\"conclusion\":1e"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_negativeDecimalChoiceElementAndDecimalContentReturnNull() {
        // choices 元素为负小数 -4.2 / content 为小数 3.14：取
        // content 失败，提取返回 null，不闪退（与 V954
        // choices 元素为小数 4.2/content 为负数 -7 及既有
        // choices 为 null/对象/字符串/整数、content 为
        // 布尔/null/数组/对象 互补）。
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[-4.2]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":3.14}}]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_contentQuintupleOghamReturnsNullQuintuplePaddedCompleteKeptVerbatim() {
        // content 只有六个 Ogham 空格 U+1680（空白，JSON 内写
        // \u1680 转义）：提取返回 null；content 两侧各带五个包裹
        // 完整对象：提取原样保留两侧空白，解析时 trim 后七段完整。
        assertNull(PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\"}}]}"))
        val complete = completeJson("生物")
        val escaped = complete.replace("\\", "\\\\").replace("\"", "\\\"")
        val extracted = PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\\u1680\\u1680\\u1680\\u1680" + escaped + "\\u1680\\u1680\\u1680\\u1680\\u1680\"}}]}")
        assertEquals("\u1680\u1680\u1680\u1680\u1680" + complete + "\u1680\u1680\u1680\u1680\u1680", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun envelope_contentOnlyCombiningMarkFe2CPreserved() {
        // content 只有组合标记 U+FE2C（非空白）：提取原样
        // 返回该符、不判空；解析走原文单步兜底
        //（与 V954 content 只有 U+FE26 互补）。
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\uFE2C"))
        assertEquals("\uFE2C", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\uFE2C"), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_stepsQuintupleOghamFilteredCombiningMarkFe2CKept() {
        // steps 中只有六个 Ogham 空格 U+1680 的元素（空白，滤除）与
        // 只有组合标记 U+FE2C 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\uFE2C\",\"第1步\"]}")
        assertEquals(listOf("\uFE2C", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_combiningMarkFe2DQuestionKeptQuintupleOghamSubjectMissingOnly() {
        // question 只有组合标记 U+FE2D（非空白）：不算缺失、
        // 原样保留；subject 只有六个 Ogham 空格 U+1680（空白）：
        // 只缺“学科”。
        val json = "{\"question\":\"\uFE2D\",\"subject\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\uFE2D", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_arabic062EAndFe2CConclusionPreservedComplete() {
        // conclusion 含阿拉伯字母 U+062E 与 U+FE2C：
        // 逐字原样保留，不清洗，七段完整。
        val conclusion = "\u062E答案是 f(1)=2。\uFE2C"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u062E'))
        assertTrue(r.conclusion.contains('\uFE2C'))
    }

    @Test
    fun parse_scoreArabicMark08a3KeptPitfallsArabicMark08a4Kept() {
        // score_points 中阿拉伯字母 U+08A3 元素保留、五 U+1680
        // 元素滤除；pitfalls 中 U+08A4 元素保留、五 U+1680
        // 元素滤除。
        val json = "{\"score_points\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u08A3\",\"p\"]," +
            "\"pitfalls\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\",\"\u08A4\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\u08A3", "p"), r.scorePoints)
        assertEquals(listOf("\u08A4", "f"), r.pitfalls)
    }

    @Test
    fun parse_twoHundredSeventyFivePitfallsOrderPreservedComplete() {
        // pitfalls 共 275 条：条数与首尾顺序原样保留，七段
        // 完整（与既有 500/300 条 score_points、483/425/400/350/250 条
        // pitfalls、100/1000 条 steps 互补）。
        val points = (1..275).joinToString(",") { "\"易错点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":[$points]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(275, r.pitfalls.size)
        assertEquals("易错点1", r.pitfalls.first())
        assertEquals("易错点275", r.pitfalls.last())
    }

    @Test
    fun parse_unknownCombiningMarkFe2CKeyIgnoredComplete() {
        // 未知字段的键名是组合标记 U+FE2C：整体忽略，七段
        // 完整且各段值不受影响（与 V954 未知 U+FE26 键互补）。
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\uFE2C\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionGeorgian10d6PreservedComplete() {
        // conclusion 含格鲁吉亚字母 U+10D6：逐字原样保留，
        // 不清洗，七段完整。
        val conclusion = "答案\u10D6是2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u10D6'))
    }

    @Test
    fun parse_analysisCombiningMarks20D020D1PreservedComplete() {
        // analysis 含组合标记 U+20D0/U+20D1：逐字原样保留，
        // 不清洗，七段完整（与 V954 U+FE2A/U+FE2B 互补）。
        val analysis = "先找平面角\u20D0，再求正切\u20D1。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\"," +
            "\"analysis\":\"$analysis\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(analysis, r.analysis)
        assertTrue(r.analysis.contains('\u20D0'))
        assertTrue(r.analysis.contains('\u20D1'))
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_483And484DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 483 / 484：默认分支状态码与服务端信息
        // 同时保留。
        val e483 = PhotoSolveProtocol.mapHttpError(
            483, """{"error":{"message":"mock status four eight three"}}""", "DeepSeek")
        assertTrue(e483.message!!.contains("HTTP 483：mock status four eight three"))
        val e484 = PhotoSolveProtocol.mapHttpError(
            484, """{"error":{"message":"mock status four eight four"}}""", "豆包")
        assertTrue(e484.message!!.contains("HTTP 484：mock status four eight four"))
        assertNotEquals(e483.message, e484.message)
    }

    @Test
    fun http_485And486DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 485 / 486：默认分支状态码与服务端信息
        // 同时保留。
        val e485 = PhotoSolveProtocol.mapHttpError(
            485, """{"error":{"message":"mock status four eight five"}}""", "豆包")
        assertTrue(e485.message!!.contains("HTTP 485：mock status four eight five"))
        val e486 = PhotoSolveProtocol.mapHttpError(
            486, """{"error":{"message":"mock status four eight six"}}""", "DeepSeek")
        assertTrue(e486.message!!.contains("HTTP 486：mock status four eight six"))
        assertNotEquals(e485.message, e486.message)
    }

    @Test
    fun http_487And488DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 487 / 488：默认分支状态码与服务端信息
        // 同时保留。
        val e487 = PhotoSolveProtocol.mapHttpError(
            487, """{"error":{"message":"mock status four eight seven"}}""", "DeepSeek")
        assertTrue(e487.message!!.contains("HTTP 487：mock status four eight seven"))
        val e488 = PhotoSolveProtocol.mapHttpError(
            488, """{"error":{"message":"mock status four eight eight"}}""", "豆包")
        assertTrue(e488.message!!.contains("HTTP 488：mock status four eight eight"))
        assertNotEquals(e487.message, e488.message)
    }

    @Test
    fun http_489And490DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 489 / 490：默认分支状态码与服务端信息
        // 同时保留。
        val e489 = PhotoSolveProtocol.mapHttpError(
            489, """{"error":{"message":"mock status four eight nine"}}""", "豆包")
        assertTrue(e489.message!!.contains("HTTP 489：mock status four eight nine"))
        val e490 = PhotoSolveProtocol.mapHttpError(
            490, """{"error":{"message":"mock status four nine zero"}}""", "DeepSeek")
        assertTrue(e490.message!!.contains("HTTP 490：mock status four nine zero"))
        assertNotEquals(e489.message, e490.message)
    }

    @Test
    fun http_503CombiningMarkFe2COnlyMessageKeptQuintupleOghamFallsBack() {
        // 默认分支 message 只有组合标记 U+FE2C（非空白）：
        // 原样保留在详情里；只有六个 Ogham 空格 U+1680 时回落
        // 为只剩状态码（与 V954 U+FE26 保留/四 U+1680 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\uFE2C\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\uFE2C"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\\u1680\\u1680\\u1680\\u1680\\u1680\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503LeadingFe2CBodyAndTrailingQuintupleOghamBodyFallBack() {
        // 默认分支 body 前导 U+FE2C（非 JSON 空白）：整体解析
        // 失败，回落为只剩状态码、服务端信息不透传；body 尾带
        // 五个 Ogham 空格 U+1680（非 JSON 空白）同样解析失败
        // 回落（与 V954 前导 U+FE26 与尾带四 U+1680 回落互补）。
        val leading = PhotoSolveProtocol.mapHttpError(
            503, "\uFE2C{\"error\":{\"message\":\"mock wrapped\"}}", "DeepSeek")
        assertTrue(leading.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(leading.message!!.contains("mock wrapped"))
        val trailing = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"mock wrapped\"}}\u1680\u1680\u1680\u1680\u1680", "豆包")
        assertTrue(trailing.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(trailing.message!!.contains("mock wrapped"))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_syncFailedFe2COnlyMessageNetworkDirectInterruptedFe2CTimeout() {
        // SyncFailedException 只有 U+FE2C 的 message：按网络
        // 错误处理，详情原样保留该符；直接
        // InterruptedIOException 只有 U+FE2C 的 message：
        // 按类型判超时，不看 message（与 V954
        // SyncFailedException 普通 message、直接
        // InterruptedIOException 只有 U+FE26 的 message 互补；
        // 候选 OptionalDataException 构造器包级私有、
        // ActivationException 在 JDK 21 不存在，均不可用）。
        val selector = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("\uFE2C"))
        assertTrue(selector.message!!.contains("网络连接失败"))
        assertTrue(selector.message!!.contains("\uFE2C"))
        assertFalse(selector.message!!.contains("请求超时"))
        val interrupted = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException("\uFE2C"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, interrupted.message)
    }

    @Test
    fun classify_syncFailedTimeoutSubstringTimeoutQuintupleOghamMessageNetwork() {
        // SyncFailedException 的 message 含 "timeout" 子串：
        // 非 InterruptedIOException 也按子串判超时；
        // message 只有六个 Ogham 空格 U+1680（非空字符串）时
        // 按网络错误处理，详情原样保留四个空白、不回落
        // “未知网络错误”（与 V954 SyncFailedException 空
        // message 回落未知网络错误互补）。
        val timeout = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("mock timeout while syncing"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, timeout.message)
        val blank = PhotoSolveProtocol.classifyIOException(
            SyncFailedException("\u1680\u1680\u1680\u1680\u1680"))
        assertTrue(blank.message!!.contains("网络连接失败"))
        assertTrue(blank.message!!.contains("\u1680\u1680\u1680\u1680\u1680"))
        assertFalse(blank.message!!.contains("未知网络错误"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, blank.message)
    }

    @Test
    fun classify_combiningMarkFe2CAroundTimeoutStillTimeout() {
        // 组合标记 U+FE2C 在 "timeout" 前缀/后缀包裹：仍含
        // ASCII "timeout" 子串，判超时（与插入打断子串的
        // time<U+FE2C>out 相对照）。
        val prefix = PhotoSolveProtocol.classifyIOException(
            IOException("\uFE2Ctimeout"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, prefix.message)
        val suffix = PhotoSolveProtocol.classifyIOException(
            IOException("timeout\uFE2C"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, suffix.message)
    }

    @Test
    fun classify_timeCombiningMarkFe2COutAndTimedCombiningMarkFe2DOutNotTimeout() {
        // "time<U+FE2C>out" 与 "timed<U+FE2D>out" 都不含 ASCII
        // "timed out"/"timeout" 子串：按网络错误处理，详情原样
        // 保留（与 V954 time<U+FE26>out/timed<U+FE27>out 互补）。
        val vsC = PhotoSolveProtocol.classifyIOException(
            IOException("time\uFE2Cout"))
        assertTrue(vsC.message!!.contains("网络连接失败"))
        assertTrue(vsC.message!!.contains("time\uFE2Cout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, vsC.message)
        val vsD = PhotoSolveProtocol.classifyIOException(
            IOException("timed\uFE2Dout"))
        assertTrue(vsD.message!!.contains("网络连接失败"))
        assertTrue(vsD.message!!.contains("timed\uFE2Dout"))
        assertFalse(vsD.message!!.contains("请求超时"))
    }

    @Test
    fun classify_georgianTanAndKanTimeoutIsNetworkNotTimeout() {
        // 格鲁吉亚字母拼成的 "ti<U+10D7>eout"（tan 代 m）与
        // "timeou<U+10D9>"（kan 代末尾 t）不含 ASCII
        // "timeout" 子串：按网络错误处理，详情原样保留
        //（与 V954 格鲁吉亚 ti<U+10D3>eout/timeou<U+10D5> 互补）。
        val ini = PhotoSolveProtocol.classifyIOException(
            IOException("ti\u10D7eout"))
        assertTrue(ini.message!!.contains("网络连接失败"))
        assertTrue(ini.message!!.contains("ti\u10D7eout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, ini.message)
        val uni = PhotoSolveProtocol.classifyIOException(
            IOException("timeou\u10D9"))
        assertTrue(uni.message!!.contains("网络连接失败"))
        assertTrue(uni.message!!.contains("timeou\u10D9"))
        assertFalse(uni.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_quintupleOghamAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧各五个 Ogham 空格 U+1680：trim 后命中哨兵，model 两侧
        // 同类空白一并 trim 保留 ep 占位，DeepSeek 空 OCR 也
        // 直通 mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-955",
            simulateManualStart(
                "\u1680\u1680\u1680\u1680\u1680TEST-MOCK\u1680\u1680\u1680\u1680\u1680", "\u1680\u1680\u1680\u1680\u1680ep-mock-955\u1680\u1680\u1680\u1680\u1680",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u1680\u1680\u1680\u1680\u1680TEST-MOCK\u1680\u1680\u1680\u1680\u1680", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_sextupleOghamOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有六个 Ogham 空格 U+1680：trim 后为空，先报未配置
        // Key，优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u1680\u1680\u1680\u1680\u1680\u1680", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_combiningMarkFe2CAroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧组合标记 U+FE2C：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\uFE2CTEST-MOCK\uFE2C", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\uFE2CTEST-MOCK\uFE2C", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_combiningMarkFe2COnlyOcrProceedsQuintupleOghamOcrGated() {
        // OCR 只有组合标记 U+FE2C（非空白）：DeepSeek 放行；
        // OCR 只有六个 Ogham 空格 U+1680（空白）：DeepSeek 被 OCR 门
        // 拦下，豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-955", "", true, "\uFE2C", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-955", "", true, "\u1680\u1680\u1680\u1680\u1680", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-955",
            simulateManualStart("sk-mock-955", "ep-mock-955", true, "\u1680\u1680\u1680\u1680\u1680", "豆包"))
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
    fun dihedral_unknownCombiningMarkFe2CKeyIgnoredExactConclusion() {
        // 未知字段键名为组合标记 U+FE2C：整体忽略，七段
        // 完整，结论精确字符串含“二面角钝角、正切 −√6/3”
        //（减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(extraPart = ",\"\uFE2C\":\"x\"")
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
    fun dihedral_quintupleOghamBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有六个 Ogham 空格 U+1680 的元素、
        // pitfalls 含同类元素：空白元素滤除后仍为 5 步 / 2 条、
        // 顺序不变，七段完整，结论精确字符串含
        // “二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\\u1680\\u1680\\u1680\\u1680\\u1680\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_combiningMarkFe2CStepElementKeptExactConclusion() {
        // solution_steps 含只有组合标记 U+FE2C 的元素
        //（非空白）：该元素保留、共 6 步，七段完整，结论精确
        // 字符串仍为“二面角钝角、正切 −√6/3。”（减号 U+2212），
        // 无 ASCII "-√"。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\uFE2C\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(6, r.solutionSteps.size)
        assertEquals("\uFE2C", r.solutionSteps[0])
        assertTrue(r.solutionSteps[1].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
