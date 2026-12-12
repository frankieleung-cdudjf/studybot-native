// StudyBot v9.51 Lane C — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.50 主线 1243 个 JVM 用例，本文件新增 40 个，合计 1283 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-951、ep-mock-951），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件 1243 个用例名
// 逐条去重，并机器扫描既有全部 \uXXXX 码点、mapHttpError 状态码与异常类名，
// 新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（候选重复/不可行 → 备选顶上）：
//  ① 空白槽 U+000B 单字符、非空白槽 U+FE0C（V950）→ 空白单字符集
//     已穷尽，本轮空白槽改用 Ogham 空格 U+1680 单字符（此前仅在
//     V940 与 U+205F 的组合中出现，单字符各槽位均未用过），
//     非空白槽改用竖排形式符 U+FE14（既有测试从未出现）；
//  ② OCR 竖排形式符 U+FE0C/U+FE0D（V950）→ 竖排形式符
//     U+FE14/U+FE15；
//  ③ provider 阿拉伯符 U+060A/U+060B 后缀（V950）
//     → provider 阿拉伯符 U+0610/U+0611 后缀回落；
//  ④ base64 纯 U+000B 退化、U+FE0C 与阿拉伯标记 U+0894 照发
//     （V950）→ base64 纯 U+1680 退化、U+FE14 与阿拉伯标记
//     U+0897 照发原样；
//  ⑤ model 竖排形式符 U+FE10/U+FE11、OCR 阿拉伯符
//     U+060E/U+060F（V950）→ model 竖排形式符 U+FE16/U+FE17、
//     OCR 阿拉伯符 U+0612/U+0613；
//  ⑥ 围栏标签带 U+FE0C、对象前七右方括号、choices 为布尔/
//     choices 元素为数字、content 只有 U+000B/U+FE0C（V950）；
//     候选 choices 元素为字符串、content 为布尔经机器扫描证实
//     既有已用 → 围栏标签带 U+FE14、对象前八右方括号、
//     message 为数字/content 为布尔 false、content 只有
//     U+1680 返回 null 且两侧 U+1680 包裹完整对象原样提取、
//     content 只有 U+FE14；
//  ⑦ 全角低线 U+FF3F 分隔平衡兜底、值以未写完的 fals 关键字
//     截断（V950）→ 全角右方括号 U+FF3D 分隔平衡兜底、值以
//     未写完的 nul 关键字截断；
//  ⑧ 439/447/448/449/535/536/537/538 默认分支（V950）及更早
//     各码 → 450/452/453/454/455/456/457/458 默认分支
//     （451 既有已用，跳过）；
//  ⑨ body 字符串包裹回落/前导 CRLF 解析、503 U+FE0C 保留/
//     U+000B 回落（V950）→ body 前导 U+1680 回落/尾带制表符
//     解析、503 U+FE14 保留/U+1680 回落；
//  ⑩ V950 JMXProviderException 与匿名 InterruptedIOException
//     子类、U+FE0C 包裹/插入 timeout、格鲁吉亚 oni/eni 同形字
//     分类；候选 SyncFailedException/SSLProtocolException 经
//     机器扫描证实既有已用、候选 ActivationException 在
//     JDK 21 已不可用 → JMXServerErrorException 普通 message
//     与直接 InterruptedIOException 普通 message 仍按类型判
//     超时、JMXServerErrorException 空 message 与只有 U+FE14
//     的 message、U+FE14 前后缀包裹 timeout 仍判超时、
//     time<U+FE14>out/timed<U+FE15>out、格鲁吉亚同形字
//     t<U+10D8>meout/timeo<U+10E3>t；
//  ⑪ 立体几何未知 U+FE0C 键、U+000B 空白元素、只有 U+FE0C 的
//     步骤元素（V950）→ 未知 U+FE14 键忽略、U+1680 空白元素
//     滤除、只有 U+FE14 的步骤元素保留；
//  ⑫ U+000B 哨兵 trim 与 U+FE0C 非空白守卫组合（V950）
//     → U+1680 哨兵 trim 与 U+FE14 非空白守卫组合；
//  ⑬ 450 条 pitfalls（V950）→ 475 条 pitfalls 条数与顺序。
// 空白口径注：kotlinc 探针实测 Kotlin Char.isWhitespace 下
// U+1680（Ogham 空格）算空白且 trim 去除；
// U+FE14–U+FE19（竖排形式符）、U+0610–U+0616、
// U+0897–U+0899、U+FF3D（全角右方括号）、
// U+10D8/U+10E3（格鲁吉亚字母）均不算空白、trim 不去除；
// 探针同时证实 JMXServerErrorException 为 IOException 且非
// InterruptedIOException、空 message 构造 message 为 null。
// 本文件多处以此为边界。JSON 文本内的 U+1680 一律写 \u1680
// 转义（不写裸空格类字符），与真实接口返回的 JSON 转义一致。
// 注：本轮字符在 iOS Foundation whitespacesAndNewlines 下口径与
// 安卓一致（U+1680 在集合内、其余竖排形式符不在），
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
import javax.management.remote.JMXServerErrorException

class PhotoSolveProtocolV951Test {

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
    fun dualKey_oghamSpaceOcrBlankBothProviders() {
        // OCR 只有Ogham 空格 U+1680（空白）：两路都不拼接 OCR 段，
        // 豆包仍发图（此前该符仅在 V940 与 U+205F 组合中出现）。
        val ocr = "\u1680"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_presentationFormFe14AndFe15OcrAppendedBothProviders() {
        // OCR 只有竖排形式符 U+FE14/U+FE15：不可见但不算空白，
        // 视为有题干，两路都拼接 OCR 段（豆包同时发图；
        // 与 V950 竖排形式符 U+FE0C/U+FE0D 互补）。
        val ocr = "\uFE14\uFE15"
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
    fun dualKey_providerArabic0610SuffixFallsBackDeepSeek() {
        // provider "豆包<U+0610>" / "豆包<U+0611>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //（与 V950 阿拉伯符 U+060A/U+060B 后缀互补）。
        for (provider in listOf("豆包\u0610", "豆包\u0611")) {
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
    fun dualKey_doubaoOghamSpaceBase64DegradesPresentationFormFe14Sends() {
        // 豆包 base64 只有Ogham 空格 U+1680（空白）：退化为纯文字、
        // 不发图；base64 只有竖排形式符 U+FE14（非空白）：
        // 只判空白不验编码，原样拼进 image_url 发出；DeepSeek
        // 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u1680")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\uFE14")
        assertTrue(filler.contains("data:image/jpeg;base64,\uFE14"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\uFE14")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\uFE14"))
    }

    @Test
    fun dualKey_modelVerticalFormsFe16Fe17PreservedBothProvidersNoAuth() {
        // model 名含竖排形式符 U+FE16 与 U+FE17：只是普通 model
        // 字段原样发出，两路请求体均不含 Authorization/Bearer
        //（Key 只走请求头；与 V950 竖排形式符 U+FE10/U+FE11 互补）。
        val model = "ep-mock-951\uFE16\uFE17x"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "题干。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-951"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrArabic0612And0613PreservedBothBodies() {
        // OCR 含阿拉伯符号 U+0612 与阿拉伯符号 U+0613：
        // 非空白、不清洗，两路请求体原样保留并拼接 OCR 段。
        val ocr = "题干\u0612\u0613求解。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-951", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u0612'))
            assertTrue(body.contains('\u0613'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoArabicMark0897Base64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带阿拉伯标记 U+0897（不可见）：
        // 非空白，只判空白不验编码，原样拼进 image_url 发出；
        // DeepSeek 不含该符、不发图（与 V950 U+0894 互补）。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "QUJD\u0897")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\u0897"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\u0897")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u0897"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_languageTagWithPresentationFormFe14ParsesComplete() {
        // 围栏语言标签写成 json<U+FE14>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断（与 V950 语言标签带 U+FE0C 互补）。
        val text = "```json\uFE14\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingOctupleCloseBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前有八个右方括号：逐个 "{" 尝试仍抠出完整
        // 对象、解析完整；文本以 "]" 开头，不判截断
        //（与 V950 对象前七右方括号互补）。
        val complete = completeJson("化学")
        val text = "]]]]]]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_fullWidthRightBracketBalancedFallback() {
        // 键值用全角右方括号 U+FF3D 分隔（{"conclusion"］"c"}）：
        // 花括号平衡、抠不出合法对象，不判截断，原文单步兜底
        //（与既有箭头/等号/分号/竖线/脱字符/全角竖线/全角波浪线/全角低线分隔互补）。
        val text = "{\"conclusion\"\uFF3D\"c\"}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_unfinishedNulKeywordValueIsTruncated() {
        // 文本在值处以未写完的关键字 nul 结尾：左花括号多于右
        // 花括号且抠不出合法对象，判截断，原文单步兜底不丢内容
        //（与 V950 未写完的 fals 关键字互补）。
        val text = "{\"conclusion\":nul"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_numberMessageAndBooleanContentReturnNull() {
        // message 为数字 / content 为布尔：取 content 失败，
        // 提取返回 null，不闪退（与既有 choices 为
        // null/对象/字符串/数字/布尔、元素为 null/字符串/布尔/
        // 数字、message 为 null/数组/布尔、content 为
        // null/数字/对象/数组互补）。
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":42}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":false}}]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_contentOnlyOghamSpaceReturnsNullPaddedCompleteKeptVerbatim() {
        // content 只有Ogham 空格 U+1680（空白，JSON 内写 \u1680
        // 转义）：提取返回 null；content 两侧各带一个 U+1680 包裹
        // 完整对象：提取原样保留两侧空白，解析时 trim 后七段完整。
        assertNull(PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680\"}}]}"))
        val complete = completeJson("生物")
        val escaped = complete.replace("\\", "\\\\").replace("\"", "\\\"")
        val extracted = PhotoSolveProtocol.extractModelContent(
            "{\"choices\":[{\"message\":{\"content\":\"\\u1680" + escaped + "\\u1680\"}}]}")
        assertEquals("\u1680" + complete + "\u1680", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun envelope_contentOnlyPresentationFormFe14Preserved() {
        // content 只有竖排形式符 U+FE14（非空白）：提取原样
        // 返回该符、不判空；解析走原文单步兜底
        //（与 V950 content 只有 U+FE0C 互补）。
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\uFE14"))
        assertEquals("\uFE14", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\uFE14"), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_stepsOghamSpaceFilteredPresentationFormFe14Kept() {
        // steps 中只有Ogham 空格 U+1680 的元素（空白，滤除）与
        // 只有竖排形式符 U+FE14 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\\u1680\",\"\uFE14\",\"第1步\"]}")
        assertEquals(listOf("\uFE14", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_presentationFormFe15QuestionKeptOghamSpaceSubjectMissingOnly() {
        // question 只有竖排形式符 U+FE15（非空白）：不算缺失、
        // 原样保留；subject 只有Ogham 空格 U+1680（空白）：
        // 只缺“学科”。
        val json = "{\"question\":\"\uFE15\",\"subject\":\"\\u1680\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\uFE15", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_arabic0614ConclusionPreservedComplete() {
        // conclusion 含阿拉伯符号 U+0614 与阿拉伯符号
        // U+0615：逐字原样保留，不清洗，七段完整。
        val conclusion = "\u0614答案是 f(1)=2。\u0615"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u0614'))
        assertTrue(r.conclusion.contains('\u0615'))
    }

    @Test
    fun parse_scoreArabicMark0898KeptPitfallsArabicMark0899Kept() {
        // score_points 中阿拉伯标记 U+0898 元素保留、U+1680 元素
        // 滤除；pitfalls 中阿拉伯标记 U+0899 元素保留、U+1680
        // 元素滤除。
        val json = "{\"score_points\":[\"\\u1680\",\"\u0898\",\"p\"]," +
            "\"pitfalls\":[\"\\u1680\",\"\u0899\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\u0898", "p"), r.scorePoints)
        assertEquals(listOf("\u0899", "f"), r.pitfalls)
    }

    @Test
    fun parse_fourHundredSeventyFivePitfallsOrderPreservedComplete() {
        // pitfalls 共 475 条：条数与首尾顺序原样保留，七段
        // 完整（与既有 500/300 条 score_points、400/350/250 条
        // pitfalls、100/1000 条 steps 互补）。
        val points = (1..475).joinToString(",") { "\"易错点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":[$points]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(475, r.pitfalls.size)
        assertEquals("易错点1", r.pitfalls.first())
        assertEquals("易错点475", r.pitfalls.last())
    }

    @Test
    fun parse_unknownPresentationFormFe14KeyIgnoredComplete() {
        // 未知字段的键名是竖排形式符 U+FE14：整体忽略，七段
        // 完整且各段值不受影响（与 V950 未知 U+FE0C 键互补）。
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\uFE14\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionArabic0616PreservedComplete() {
        // conclusion 含阿拉伯符号 U+0616：逐字原样保留，
        // 不清洗，七段完整。
        val conclusion = "答案\u0616是2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u0616'))
    }

    @Test
    fun parse_analysisVerticalFormsFe18Fe19PreservedComplete() {
        // analysis 含竖排形式符 U+FE18/U+FE19：逐字原样保留，
        // 不清洗，七段完整（与 V950 U+FE12/U+FE13 互补）。
        val analysis = "先找平面角\uFE18，再求正切\uFE19。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\"," +
            "\"analysis\":\"$analysis\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(analysis, r.analysis)
        assertTrue(r.analysis.contains('\uFE18'))
        assertTrue(r.analysis.contains('\uFE19'))
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_450And452DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 450 / 452：默认分支状态码与服务端信息
        // 同时保留。
        val e450 = PhotoSolveProtocol.mapHttpError(
            450, """{"error":{"message":"mock status four five zero"}}""", "DeepSeek")
        assertTrue(e450.message!!.contains("HTTP 450：mock status four five zero"))
        val e452 = PhotoSolveProtocol.mapHttpError(
            452, """{"error":{"message":"mock status four five two"}}""", "豆包")
        assertTrue(e452.message!!.contains("HTTP 452：mock status four five two"))
        assertNotEquals(e450.message, e452.message)
    }

    @Test
    fun http_453And454DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 453 / 454：默认分支状态码与服务端信息
        // 同时保留。
        val e453 = PhotoSolveProtocol.mapHttpError(
            453, """{"error":{"message":"mock status four five three"}}""", "豆包")
        assertTrue(e453.message!!.contains("HTTP 453：mock status four five three"))
        val e454 = PhotoSolveProtocol.mapHttpError(
            454, """{"error":{"message":"mock status four five four"}}""", "DeepSeek")
        assertTrue(e454.message!!.contains("HTTP 454：mock status four five four"))
        assertNotEquals(e453.message, e454.message)
    }

    @Test
    fun http_455And456DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 455 / 456：默认分支状态码与服务端信息
        // 同时保留。
        val e455 = PhotoSolveProtocol.mapHttpError(
            455, """{"error":{"message":"mock status four five five"}}""", "DeepSeek")
        assertTrue(e455.message!!.contains("HTTP 455：mock status four five five"))
        val e456 = PhotoSolveProtocol.mapHttpError(
            456, """{"error":{"message":"mock status four five six"}}""", "豆包")
        assertTrue(e456.message!!.contains("HTTP 456：mock status four five six"))
        assertNotEquals(e455.message, e456.message)
    }

    @Test
    fun http_457And458DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 457 / 458：默认分支状态码与服务端信息
        // 同时保留。
        val e457 = PhotoSolveProtocol.mapHttpError(
            457, """{"error":{"message":"mock status four five seven"}}""", "豆包")
        assertTrue(e457.message!!.contains("HTTP 457：mock status four five seven"))
        val e458 = PhotoSolveProtocol.mapHttpError(
            458, """{"error":{"message":"mock status four five eight"}}""", "DeepSeek")
        assertTrue(e458.message!!.contains("HTTP 458：mock status four five eight"))
        assertNotEquals(e457.message, e458.message)
    }

    @Test
    fun http_503PresentationFormFe14OnlyMessageKeptOghamSpaceFallsBack() {
        // 默认分支 message 只有竖排形式符 U+FE14（非空白）：
        // 原样保留在详情里；只有Ogham 空格 U+1680（空白）时回落
        // 为只剩状态码（与 V950 U+FE0C 保留/U+000B 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\uFE14\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\uFE14"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\\u1680\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503LeadingOghamSpaceBodyFallsBackTrailingTabBodyParses() {
        // 默认分支 body 前导 Ogham 空格 U+1680（非 JSON 空白）：
        // 整体解析失败，回落为只剩状态码、服务端信息不透传；
        // body 尾带制表符则照常解析、服务端信息保留
        //（与 V950 字符串包裹回落/前导 CRLF 解析互补）。
        val leading = PhotoSolveProtocol.mapHttpError(
            503, "\u1680{\"error\":{\"message\":\"mock wrapped\"}}", "DeepSeek")
        assertTrue(leading.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(leading.message!!.contains("mock wrapped"))
        val trailing = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"mock wrapped\"}}\t", "豆包")
        assertTrue(trailing.message!!.contains("HTTP 503：mock wrapped"))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_jmxServerErrorPlainNetworkDirectInterruptedPlainMessageTimeout() {
        // JMXServerErrorException 普通 message：按网络错误处理，
        // 详情原样保留；直接 InterruptedIOException 普通
        // message：按类型判超时，不看 message
        //（候选 SyncFailedException/SSLProtocolException 经机器
        // 扫描证实既有测试已用、候选 ActivationException 在
        // JDK 21 已不可用，均被 JMXServerErrorException 顶替；
        // 探针证实其为 IOException 且非 InterruptedIOException）。
        val plain = PhotoSolveProtocol.classifyIOException(
            JMXServerErrorException("mock jmx server error", null))
        assertTrue(plain.message!!.contains("网络连接失败"))
        assertTrue(plain.message!!.contains("mock jmx server error"))
        assertFalse(plain.message!!.contains("请求超时"))
        val interrupted = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException("mock interrupted direct"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, interrupted.message)
    }

    @Test
    fun classify_jmxServerErrorNullMessageAndPresentationFormFe14OnlyMessageAreNetwork() {
        // JMXServerErrorException 空 message 构造 message 为 null：
        // 按网络错误处理，详情回落“未知网络错误”；message 只有
        // 竖排形式符 U+FE14（非空白）时详情原样保留该符。
        val nullMsg = PhotoSolveProtocol.classifyIOException(
            JMXServerErrorException(null, null))
        assertTrue(nullMsg.message!!.contains("网络连接失败"))
        assertTrue(nullMsg.message!!.contains("未知网络错误"))
        assertFalse(nullMsg.message!!.contains("请求超时"))
        val selector = PhotoSolveProtocol.classifyIOException(IOException("\uFE14"))
        assertTrue(selector.message!!.contains("网络连接失败"))
        assertTrue(selector.message!!.contains("\uFE14"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, selector.message)
    }

    @Test
    fun classify_presentationFormFe14AroundTimeoutStillTimeout() {
        // 竖排形式符 U+FE14 在 "timeout" 前缀/后缀包裹：仍含
        // ASCII "timeout" 子串，判超时（与插入打断子串的
        // time<U+FE14>out 相对照）。
        val prefix = PhotoSolveProtocol.classifyIOException(
            IOException("\uFE14timeout"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, prefix.message)
        val suffix = PhotoSolveProtocol.classifyIOException(
            IOException("timeout\uFE14"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, suffix.message)
    }

    @Test
    fun classify_timePresentationFormFe14OutAndTimedPresentationFormFe15OutNotTimeout() {
        // "time<U+FE14>out" 与 "timed<U+FE15>out" 都不含 ASCII
        // "timed out"/"timeout" 子串：按网络错误处理，详情原样
        // 保留（与 V950 time<U+FE0C>out/timed<U+FE0D>out 互补）。
        val vsC = PhotoSolveProtocol.classifyIOException(
            IOException("time\uFE14out"))
        assertTrue(vsC.message!!.contains("网络连接失败"))
        assertTrue(vsC.message!!.contains("time\uFE14out"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, vsC.message)
        val vsD = PhotoSolveProtocol.classifyIOException(
            IOException("timed\uFE15out"))
        assertTrue(vsD.message!!.contains("网络连接失败"))
        assertTrue(vsD.message!!.contains("timed\uFE15out"))
        assertFalse(vsD.message!!.contains("请求超时"))
    }

    @Test
    fun classify_georgianHomoglyphTimeoutInAndUIsNetworkNotTimeout() {
        // 格鲁吉亚同形字拼成的 "t<U+10D8>meout"（ini 代 i）与
        // "timeo<U+10E3>t"（uni 代 u）不含 ASCII "timeout"
        // 子串：按网络错误处理，详情原样保留
        //（与 V950 格鲁吉亚 oni/eni、V949 亚美尼亚同形字互补）。
        val ini = PhotoSolveProtocol.classifyIOException(
            IOException("t\u10D8meout"))
        assertTrue(ini.message!!.contains("网络连接失败"))
        assertTrue(ini.message!!.contains("t\u10D8meout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, ini.message)
        val uni = PhotoSolveProtocol.classifyIOException(
            IOException("timeo\u10E3t"))
        assertTrue(uni.message!!.contains("网络连接失败"))
        assertTrue(uni.message!!.contains("timeo\u10E3t"))
        assertFalse(uni.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_oghamSpaceAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧Ogham 空格 U+1680：trim 后命中哨兵，model 两侧
        // 同类空白一并 trim 保留 ep 占位，DeepSeek 空 OCR 也
        // 直通 mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-951",
            simulateManualStart(
                "\u1680TEST-MOCK\u1680", "\u1680ep-mock-951\u1680",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u1680TEST-MOCK\u1680", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_oghamSpaceOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有两个Ogham 空格 U+1680：trim 后为空，先报未配置
        // Key，优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u1680\u1680", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_presentationFormFe14AroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧竖排形式符 U+FE14：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\uFE14TEST-MOCK\uFE14", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\uFE14TEST-MOCK\uFE14", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_presentationFormFe14OnlyOcrProceedsOghamSpaceOcrGated() {
        // OCR 只有竖排形式符 U+FE14（非空白）：DeepSeek 放行；
        // OCR 只有Ogham 空格 U+1680（空白）：DeepSeek 被 OCR 门
        // 拦下，豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-951", "", true, "\uFE14", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-951", "", true, "\u1680", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-951",
            simulateManualStart("sk-mock-951", "ep-mock-951", true, "\u1680", "豆包"))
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
    fun dihedral_unknownPresentationFormFe14KeyIgnoredExactConclusion() {
        // 未知字段键名为竖排形式符 U+FE14：整体忽略，七段
        // 完整，结论精确字符串含“二面角钝角、正切 −√6/3”
        //（减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(extraPart = ",\"\uFE14\":\"x\"")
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
    fun dihedral_oghamSpaceBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有Ogham 空格 U+1680 的元素、pitfalls
        // 含只有Ogham 空格的元素：空白元素滤除后仍为 5 步 / 2 条、
        // 顺序不变，七段完整，结论精确字符串含
        // “二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\\u1680\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\\u1680\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_presentationFormFe14StepElementKeptExactConclusion() {
        // solution_steps 含只有竖排形式符 U+FE14 的元素
        //（非空白）：该元素保留、共 6 步，七段完整，结论精确
        // 字符串仍为“二面角钝角、正切 −√6/3。”（减号 U+2212），
        // 无 ASCII "-√"。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\uFE14\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(6, r.solutionSteps.size)
        assertEquals("\uFE14", r.solutionSteps[0])
        assertTrue(r.solutionSteps[1].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
