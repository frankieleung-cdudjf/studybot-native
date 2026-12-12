// StudyBot v9.49 Lane C — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.48 主线 1163 个 JVM 用例，本文件新增 40 个，合计 1203 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-949、ep-mock-949），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件 1163 个用例名
// 逐条去重，并机器扫描既有全部 \uXXXX 码点、mapHttpError 状态码与异常类名，
// 新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（候选重复/不可行 → 备选顶上）：
//  ① 空白槽 U+2003 单字符、非空白槽 U+FE02（V948）→ 空白字符集已穷尽，
//     本轮空白槽改用 U+205F 单字符（此前仅在 V940 OCR 组合中出现，
//     单字符各槽位均未用过），非空白槽改用变体选择符 U+FE06
//     （既有测试从未出现）；
//  ② OCR 变体选择符 U+FE02/U+FE03（V948）→ 变体选择符 U+FE06/U+FE07；
//  ③ provider 阿拉伯格式符 U+0602/U+0603 后缀（V948）
//     → provider 阿拉伯数学符 U+0606/U+0607 后缀回落；
//  ④ base64 纯 U+2003 退化、U+FE02 与阿拉伯镑号标记 U+0890 照发
//     （V948）→ base64 纯 U+205F 退化、U+FE06 与阿拉伯镑号
//     标记 U+0891 照发原样；
//  ⑤ model 特殊符 U+FFF5/U+FFF6（V948；U+FFF0–U+FFFF 特殊符
//     既有测试已全部用过）、OCR U+061D/U+08E1（V948）
//     → model 变体选择符 U+FE0A/U+FE0B、OCR 阿拉伯三点标点
//       U+061E 与阿拉伯问号 U+061F；
//  ⑥ 围栏标签带 U+FE02、对象前五右方括号、choices 为字符串/
//     content 为嵌套数组、content 只有 U+2003/U+FE02（V948）
//     → 围栏标签带 U+FE06、对象前六右方括号、choices 为数字/
//     content 为对象、content 只有 U+205F 返回 null 且两侧
//     U+205F 包裹完整对象原样提取、content 只有 U+FE06；
//  ⑦ 全角竖线 U+FF5C 分隔平衡兜底、字符串内裸 \u 截断（V948）
//     → 全角波浪线 U+FF5E 分隔平衡兜底、值以未写完的 tru
//     关键字截断；
//  ⑧ 435/436/442/443/527/528/529/530 默认分支（V948）及更早
//     各码 → 437/438/445/446/531/532/533/534 默认分支；
//  ⑨ body 前导垃圾回落/前导换行解析、503 U+FE02 保留/
//     U+2003 回落（V948）→ body 数组包裹回落/前导制表符解析、
//     503 U+FE06 保留/U+205F 回落；
//  ⑩ V948 异常类（SkeletonMismatch/IIOInvalidTree/
//     CharacterCoding 空 message）与 U+FE02 包裹/插入 timeout、
//     希腊同形字分类 → 匿名 IOException 子类普通 message 与
//     匿名 InterruptedIOException 子类带 U+FE06 message 仍按
//     类型判超时、匿名 IOException 子类空 message 与只有
//     U+FE06 的 message、U+FE06 前后缀包裹 timeout 仍判超时、
//     time<U+FE06>out/timed<U+FE07>out、亚美尼亚同形字
//     time<U+0585>ut/tim<U+0565>out；候选
//     FileSystemAlreadyExistsException 经探针证实不是
//     IOException（直属 RuntimeException），不可传入
//     classifyIOException，已被匿名 IOException 子类顶替；
//  ⑪ 立体几何未知 U+FE02 键、U+2003 空白元素、只有 U+FE02 的
//     步骤元素（V948）→ 未知 U+FE06 键忽略、U+205F 空白元素
//     滤除、只有 U+FE06 的步骤元素保留；
//  ⑫ U+2003 哨兵 trim 与 U+FE02 非空白守卫组合（V948）
//     → U+205F 哨兵 trim 与 U+FE06 非空白守卫组合；
//  ⑬ 350 条 pitfalls（V948）→ 400 条 pitfalls 条数与顺序。
// 空白口径注：kotlinc 探针实测 Kotlin Char.isWhitespace 下
// U+205F（MEDIUM MATHEMATICAL SPACE）算空白且 trim 去除；
// U+FE06–U+FE0B（变体选择符）、U+0606–U+0609（阿拉伯数学符）、
// U+061E/U+061F、U+0891–U+0893、U+FF5E（全角波浪线）、
// U+0585/U+0565（亚美尼亚字母）均不算空白、trim 不去除；
// 探针同时证实匿名 IOException 子类为 IOException 且非
// InterruptedIOException、空 message 构造 message 为 null，
// FileSystemAlreadyExistsException 不是 IOException。
// 本文件多处以此为边界。
// 注：本轮字符在 iOS Foundation whitespacesAndNewlines 下口径与
// 安卓一致（U+205F 在集合内、其余格式符/变体选择符不在），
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

class PhotoSolveProtocolV949Test {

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
    fun dualKey_mediumMathSpaceOcrBlankBothProviders() {
        // OCR 只有中数学空格 U+205F（空白）：两路都不拼接 OCR 段，
        // 豆包仍发图（此前该符仅在 V940 OCR 组合中出现）。
        val ocr = "\u205F"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_variationSelector67OcrAppendedBothProviders() {
        // OCR 只有变体选择符 U+FE06/U+FE07：不可见但不算空白，
        // 视为有题干，两路都拼接 OCR 段（豆包同时发图；
        // 与 V948 变体选择符 U+FE02/U+FE03 互补）。
        val ocr = "\uFE06\uFE07"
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
    fun dualKey_providerArabicMath0606SuffixFallsBackDeepSeek() {
        // provider "豆包<U+0606>" / "豆包<U+0607>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //（与 V948 阿拉伯格式符 U+0602/U+0603 后缀互补）。
        for (provider in listOf("豆包\u0606", "豆包\u0607")) {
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
    fun dualKey_doubaoMediumMathSpaceBase64DegradesVariationSelectorSends() {
        // 豆包 base64 只有中数学空格 U+205F（空白）：退化为纯文字、
        // 不发图；base64 只有变体选择符 U+FE06（非空白）：
        // 只判空白不验编码，原样拼进 image_url 发出；DeepSeek
        // 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u205F")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\uFE06")
        assertTrue(filler.contains("data:image/jpeg;base64,\uFE06"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\uFE06")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\uFE06"))
    }

    @Test
    fun dualKey_modelVariationSelectorsFe0aFe0bPreservedBothProvidersNoAuth() {
        // model 名含变体选择符 U+FE0A 与 U+FE0B：只是普通 model
        // 字段原样发出，两路请求体均不含 Authorization/Bearer
        //（Key 只走请求头；U+FFF0–U+FFFF 特殊符已全部用过，
        // 与 V948 特殊符 U+FFF5/U+FFF6 互补）。
        val model = "ep-mock-949\uFE0A\uFE0Bx"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "题干。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-949"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrArabicTripleDotAndQuestionPreservedBothBodies() {
        // OCR 含阿拉伯三点标点 U+061E 与阿拉伯问号 U+061F：
        // 非空白、不清洗，两路请求体原样保留并拼接 OCR 段。
        val ocr = "题干\u061E\u061F求解。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-949", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u061E'))
            assertTrue(body.contains('\u061F'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoArabicPoundMarkAboveBase64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带阿拉伯镑号上标记 U+0891（不可见）：
        // 非空白，只判空白不验编码，原样拼进 image_url 发出；
        // DeepSeek 不含该符、不发图（与 V948 U+0890 互补）。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "QUJD\u0891")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\u0891"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\u0891")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u0891"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_languageTagWithVariationSelector6ParsesComplete() {
        // 围栏语言标签写成 json<U+FE06>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断（与 V948 语言标签带 U+FE02 互补）。
        val text = "```json\uFE06\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingSextupleCloseBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前有六个右方括号：逐个 "{" 尝试仍抠出完整
        // 对象、解析完整；文本以 "]" 开头，不判截断
        //（与 V948 对象前五右方括号互补）。
        val complete = completeJson("化学")
        val text = "]]]]]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_fullWidthTildeBalancedFallback() {
        // 键值用全角波浪线 U+FF5E 分隔（{"conclusion"～"c"}）：
        // 花括号平衡、抠不出合法对象，不判截断，原文单步兜底
        //（与既有箭头/等号/分号/竖线/脱字符/全角竖线分隔互补）。
        val text = "{\"conclusion\"\uFF5E\"c\"}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_unfinishedTruKeywordValueIsTruncated() {
        // 文本在值处以未写完的关键字 tru 结尾：左花括号多于右
        // 花括号且抠不出合法对象，判截断，原文单步兜底不丢内容
        //（与既有各类字符串内转义截断互补）。
        val text = "{\"conclusion\":tru"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_numberChoicesAndObjectContentReturnNull() {
        // choices 为数字 / content 为对象：取 content 失败，
        // 提取返回 null，不闪退（与既有 choices 为
        // null/对象/字符串、content 为数字/布尔/null/数组互补）。
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":42}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":{"x":1}}}]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_contentOnlyMediumMathSpaceReturnsNullPaddedCompleteKeptVerbatim() {
        // content 只有中数学空格 U+205F（空白）：提取返回 null；
        // content 两侧各带一个 U+205F 包裹完整对象：提取原样
        // 保留两侧空白，解析时 trim 后七段完整。
        assertNull(PhotoSolveProtocol.extractModelContent(envelope("\u205F")))
        val complete = completeJson("生物")
        val extracted = PhotoSolveProtocol.extractModelContent(
            envelope("\u205F" + complete + "\u205F"))
        assertEquals("\u205F" + complete + "\u205F", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun envelope_contentOnlyVariationSelector6Preserved() {
        // content 只有变体选择符 U+FE06（非空白）：提取原样
        // 返回该符、不判空；解析走原文单步兜底
        //（与 V948 content 只有 U+FE02 互补）。
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\uFE06"))
        assertEquals("\uFE06", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\uFE06"), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_stepsMediumMathSpaceFilteredVariationSelector6Kept() {
        // steps 中只有中数学空格 U+205F 的元素（空白，滤除）与
        // 只有变体选择符 U+FE06 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\u205F\",\"\uFE06\",\"第1步\"]}")
        assertEquals(listOf("\uFE06", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_variationSelector7QuestionKeptMediumMathSpaceSubjectMissingOnly() {
        // question 只有变体选择符 U+FE07（非空白）：不算缺失、
        // 原样保留；subject 只有中数学空格 U+205F（空白）：
        // 只缺“学科”。
        val json = "{\"question\":\"\uFE07\",\"subject\":\"\u205F\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\uFE07", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_arabicMath0608ConclusionPreservedComplete() {
        // conclusion 含阿拉伯数学符 U+0608 与 U+0609：逐字原样
        // 保留，不清洗，七段完整。
        val conclusion = "\u0608答案是 f(1)=2。\u0609"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u0608'))
        assertTrue(r.conclusion.contains('\u0609'))
    }

    @Test
    fun parse_scoreArabicMark0892KeptPitfallsArabicMark0893Kept() {
        // score_points 中阿拉伯标记 U+0892 元素保留、U+205F 元素
        // 滤除；pitfalls 中阿拉伯标记 U+0893 元素保留、U+205F
        // 元素滤除。
        val json = "{\"score_points\":[\"\u205F\",\"\u0892\",\"p\"]," +
            "\"pitfalls\":[\"\u205F\",\"\u0893\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\u0892", "p"), r.scorePoints)
        assertEquals(listOf("\u0893", "f"), r.pitfalls)
    }

    @Test
    fun parse_fourHundredPitfallsOrderPreservedComplete() {
        // pitfalls 共 400 条：条数与首尾顺序原样保留，七段
        // 完整（与既有 500/300 条 score_points、350/250 条
        // pitfalls、100/1000 条 steps 互补）。
        val points = (1..400).joinToString(",") { "\"易错点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":[$points]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(400, r.pitfalls.size)
        assertEquals("易错点1", r.pitfalls.first())
        assertEquals("易错点400", r.pitfalls.last())
    }

    @Test
    fun parse_unknownVariationSelector6KeyIgnoredComplete() {
        // 未知字段的键名是变体选择符 U+FE06：整体忽略，七段
        // 完整且各段值不受影响（与 V948 未知 U+FE02 键互补）。
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\uFE06\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionArabicTripleDotPreservedComplete() {
        // conclusion 含阿拉伯三点标点 U+061E：逐字原样保留，
        // 不清洗，七段完整。
        val conclusion = "答案\u061E是2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u061E'))
    }

    @Test
    fun parse_analysisVariationSelector89PreservedComplete() {
        // analysis 含变体选择符 U+FE08/U+FE09：逐字原样保留，
        // 不清洗，七段完整（与 V948 U+FE04/U+FE05 互补）。
        val analysis = "先找平面角\uFE08，再求正切\uFE09。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\"," +
            "\"analysis\":\"$analysis\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(analysis, r.analysis)
        assertTrue(r.analysis.contains('\uFE08'))
        assertTrue(r.analysis.contains('\uFE09'))
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_437And438DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 437 / 438：默认分支状态码与服务端信息
        // 同时保留。
        val e437 = PhotoSolveProtocol.mapHttpError(
            437, """{"error":{"message":"mock status four three seven"}}""", "DeepSeek")
        assertTrue(e437.message!!.contains("HTTP 437：mock status four three seven"))
        val e438 = PhotoSolveProtocol.mapHttpError(
            438, """{"error":{"message":"mock status four three eight"}}""", "豆包")
        assertTrue(e438.message!!.contains("HTTP 438：mock status four three eight"))
        assertNotEquals(e437.message, e438.message)
    }

    @Test
    fun http_445And446DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 445 / 446：默认分支状态码与服务端信息
        // 同时保留。
        val e445 = PhotoSolveProtocol.mapHttpError(
            445, """{"error":{"message":"mock status four four five"}}""", "豆包")
        assertTrue(e445.message!!.contains("HTTP 445：mock status four four five"))
        val e446 = PhotoSolveProtocol.mapHttpError(
            446, """{"error":{"message":"mock status four four six"}}""", "DeepSeek")
        assertTrue(e446.message!!.contains("HTTP 446：mock status four four six"))
        assertNotEquals(e445.message, e446.message)
    }

    @Test
    fun http_531And532DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 531 / 532：默认分支状态码与服务端信息
        // 同时保留。
        val e531 = PhotoSolveProtocol.mapHttpError(
            531, """{"error":{"message":"mock status five three one"}}""", "DeepSeek")
        assertTrue(e531.message!!.contains("HTTP 531：mock status five three one"))
        val e532 = PhotoSolveProtocol.mapHttpError(
            532, """{"error":{"message":"mock status five three two"}}""", "豆包")
        assertTrue(e532.message!!.contains("HTTP 532：mock status five three two"))
        assertNotEquals(e531.message, e532.message)
    }

    @Test
    fun http_533And534DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 533 / 534：默认分支状态码与服务端信息
        // 同时保留。
        val e533 = PhotoSolveProtocol.mapHttpError(
            533, """{"error":{"message":"mock status five three three"}}""", "豆包")
        assertTrue(e533.message!!.contains("HTTP 533：mock status five three three"))
        val e534 = PhotoSolveProtocol.mapHttpError(
            534, """{"error":{"message":"mock status five three four"}}""", "DeepSeek")
        assertTrue(e534.message!!.contains("HTTP 534：mock status five three four"))
        assertNotEquals(e533.message, e534.message)
    }

    @Test
    fun http_503VariationSelector6OnlyMessageKeptMediumMathSpaceFallsBack() {
        // 默认分支 message 只有变体选择符 U+FE06（非空白）：
        // 原样保留在详情里；只有中数学空格 U+205F（空白）时回落
        // 为只剩状态码（与 V948 U+FE02 保留/U+2003 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\uFE06\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\uFE06"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u205F\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503ArrayWrappedBodyFallsBackLeadingTabBodyParses() {
        // 默认分支 body 是数组包裹的合法错误对象：顶层不是对象，
        // 回落为只剩状态码、服务端信息不透传；body 前导制表符
        // 则照常解析、服务端信息保留
        //（与 V948 前导垃圾回落/前导换行解析互补）。
        val wrapped = PhotoSolveProtocol.mapHttpError(
            503, """[{"error":{"message":"mock wrapped"}}]""", "DeepSeek")
        assertTrue(wrapped.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(wrapped.message!!.contains("mock wrapped"))
        val tab = PhotoSolveProtocol.mapHttpError(
            503, "\t{\"error\":{\"message\":\"mock wrapped\"}}", "豆包")
        assertTrue(tab.message!!.contains("HTTP 503：mock wrapped"))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_anonymousIoPlainNetworkAnonymousInterruptedSelectorMessageTimeout() {
        // 匿名 IOException 子类普通 message：按网络错误处理，
        // 详情原样保留；匿名 InterruptedIOException 子类 message
        // 只有变体选择符 U+FE06：按类型判超时，不看 message
        //（探针证实候选 FileSystemAlreadyExistsException 不是
        // IOException、直属 RuntimeException，已顶替）。
        val plain = PhotoSolveProtocol.classifyIOException(
            object : IOException("mock anonymous io") {})
        assertTrue(plain.message!!.contains("网络连接失败"))
        assertTrue(plain.message!!.contains("mock anonymous io"))
        assertFalse(plain.message!!.contains("请求超时"))
        val interrupted = PhotoSolveProtocol.classifyIOException(
            object : InterruptedIOException("\uFE06") {})
        assertEquals(PhotoSolveProtocol.timeoutError().message, interrupted.message)
    }

    @Test
    fun classify_anonymousIoNullMessageAndVariationSelectorOnlyMessageAreNetwork() {
        // 匿名 IOException 子类空 message 构造 message 为 null：
        // 按网络错误处理，详情回落“未知网络错误”；message 只有
        // 变体选择符 U+FE06（非空白）时详情原样保留该符。
        val nullMsg = PhotoSolveProtocol.classifyIOException(
            object : IOException(null as String?) {})
        assertTrue(nullMsg.message!!.contains("网络连接失败"))
        assertTrue(nullMsg.message!!.contains("未知网络错误"))
        assertFalse(nullMsg.message!!.contains("请求超时"))
        val selector = PhotoSolveProtocol.classifyIOException(IOException("\uFE06"))
        assertTrue(selector.message!!.contains("网络连接失败"))
        assertTrue(selector.message!!.contains("\uFE06"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, selector.message)
    }

    @Test
    fun classify_variationSelector6AroundTimeoutStillTimeout() {
        // 变体选择符 U+FE06 在 "timeout" 前缀/后缀包裹：仍含
        // ASCII "timeout" 子串，判超时（与插入打断子串的
        // time<U+FE06>out 相对照）。
        val prefix = PhotoSolveProtocol.classifyIOException(
            IOException("\uFE06timeout"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, prefix.message)
        val suffix = PhotoSolveProtocol.classifyIOException(
            IOException("timeout\uFE06"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, suffix.message)
    }

    @Test
    fun classify_timeVariationSelector6OutAndTimedVariationSelector7OutNotTimeout() {
        // "time<U+FE06>out" 与 "timed<U+FE07>out" 都不含 ASCII
        // "timed out"/"timeout" 子串：按网络错误处理，详情原样
        // 保留（与 V948 time<U+FE02>out/timed<U+FE03>out 互补）。
        val vs6 = PhotoSolveProtocol.classifyIOException(
            IOException("time\uFE06out"))
        assertTrue(vs6.message!!.contains("网络连接失败"))
        assertTrue(vs6.message!!.contains("time\uFE06out"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, vs6.message)
        val vs7 = PhotoSolveProtocol.classifyIOException(
            IOException("timed\uFE07out"))
        assertTrue(vs7.message!!.contains("网络连接失败"))
        assertTrue(vs7.message!!.contains("timed\uFE07out"))
        assertFalse(vs7.message!!.contains("请求超时"))
    }

    @Test
    fun classify_armenianHomoglyphTimeoutIsNetworkNotTimeout() {
        // 亚美尼亚同形字拼成的 "time<U+0585>ut"（oh 代 o）与
        // "tim<U+0565>out"（ech 代 e）不含 ASCII "timeout"
        // 子串：按网络错误处理，详情原样保留
        //（与 V948 希腊同形字、V947 西里尔同形字互补）。
        val oh = PhotoSolveProtocol.classifyIOException(
            IOException("time\u0585ut"))
        assertTrue(oh.message!!.contains("网络连接失败"))
        assertTrue(oh.message!!.contains("time\u0585ut"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, oh.message)
        val ech = PhotoSolveProtocol.classifyIOException(
            IOException("tim\u0565out"))
        assertTrue(ech.message!!.contains("网络连接失败"))
        assertTrue(ech.message!!.contains("tim\u0565out"))
        assertFalse(ech.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_mediumMathSpaceAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧中数学空格 U+205F：trim 后命中哨兵，model 两侧
        // 同类空格一并 trim 保留 ep 占位，DeepSeek 空 OCR 也
        // 直通 mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-949",
            simulateManualStart(
                "\u205FTEST-MOCK\u205F", "\u205Fep-mock-949\u205F",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u205FTEST-MOCK\u205F", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_mediumMathSpaceOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有两个中数学空格 U+205F：trim 后为空，先报未配置
        // Key，优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u205F\u205F", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_variationSelector6AroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧变体选择符 U+FE06：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\uFE06TEST-MOCK\uFE06", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\uFE06TEST-MOCK\uFE06", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_variationSelector6OnlyOcrProceedsMediumMathSpaceOcrGated() {
        // OCR 只有变体选择符 U+FE06（非空白）：DeepSeek 放行；
        // OCR 只有中数学空格 U+205F（空白）：DeepSeek 被 OCR 门
        // 拦下，豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-949", "", true, "\uFE06", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-949", "", true, "\u205F", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-949",
            simulateManualStart("sk-mock-949", "ep-mock-949", true, "\u205F", "豆包"))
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
    fun dihedral_unknownVariationSelector6KeyIgnoredExactConclusion() {
        // 未知字段键名为变体选择符 U+FE06：整体忽略，七段
        // 完整，结论精确字符串含“二面角钝角、正切 −√6/3”
        //（减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(extraPart = ",\"\uFE06\":\"x\"")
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
    fun dihedral_mediumMathSpaceBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有中数学空格 U+205F 的元素、pitfalls
        // 含只有中数学空格的元素：空白元素滤除后仍为 5 步 / 2 条、
        // 顺序不变，七段完整，结论精确字符串含
        // “二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\u205F\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\u205F\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_variationSelector6StepElementKeptExactConclusion() {
        // solution_steps 含只有变体选择符 U+FE06 的元素
        //（非空白）：该元素保留、共 6 步，七段完整，结论精确
        // 字符串仍为“二面角钝角、正切 −√6/3。”（减号 U+2212），
        // 无 ASCII "-√"。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\uFE06\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(6, r.solutionSteps.size)
        assertEquals("\uFE06", r.solutionSteps[0])
        assertTrue(r.solutionSteps[1].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
