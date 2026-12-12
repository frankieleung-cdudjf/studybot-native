// StudyBot v9.48 Lane C — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.47 主线 1123 个 JVM 用例，本文件新增 40 个，合计 1163 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-948、ep-mock-948），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件 1123 个用例名（1102 个不重名）
// 逐条去重，并机器扫描既有全部 \uXXXX 码点、mapHttpError 状态码与异常类名，
// 新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（候选重复/不可行 → 备选顶上）：
//  ① 空白槽 U+2001、非空白槽 U+FE0E（V947）→ 空白字符集已穷尽，
//     本轮空白槽改用 U+2003 单字符（此前仅在 V941 三字符 OCR
//     组合中出现一次，单字符各槽位均未用过），非空白槽改用
//     变体选择符 U+FE02（既有测试从未出现）；
//  ② OCR 蒙古文自由变体选择符 U+180D/U+180F（V947）
//     → 变体选择符 U+FE02/U+FE03；
//  ③ provider 阿拉伯格式符 U+0600/U+0605 后缀（V947）
//     → provider 阿拉伯格式符 U+0602/U+0603 后缀回落；
//  ④ base64 纯 U+2001 退化、U+FE0E 与非字符 U+FFFE 照发
//     （V947）→ base64 纯 U+2003 退化、U+FE02 与阿拉伯镑号
//     标记 U+0890 照发原样；
//  ⑤ model 特殊符 U+FFF2/U+FFF3、OCR U+070F/U+08E2（V947）
//     → model 特殊符 U+FFF5/U+FFF6、OCR 阿拉伯文末标记
//       U+061D 与阿拉伯争议符 U+08E1；
//  ⑥ 围栏标签带 U+FE0E、对象前四右方括号、首个 choice 为
//     嵌套数组/message 为布尔、content 只有 U+2001/U+FE0E
//     （V947）→ 围栏标签带 U+FE02、对象前五右方括号、
//     choices 为字符串/content 为嵌套数组、content 只有
//     U+2003 返回 null 且两侧 U+2003 包裹完整对象原样提取、
//     content 只有 U+FE02；
//  ⑦ 全角引号/全角冒号分隔平衡兜底、字符串内只写一位
//     十六进制的 \uD 转义截断（V947）→ 全角竖线 U+FF5C
//     分隔平衡兜底、字符串内裸 \u（零位十六进制）截断；
//  ⑧ 433/434/440/441/523/524/525/526 默认分支（V947）及更早
//     各码 → 435/436/442/443/527/528/529/530 默认分支；
//  ⑨ body 尾带垃圾回落/尾带换行解析、503 U+FE0E 保留/
//     U+2001 回落（V947）→ body 前导垃圾回落/前导换行解析、
//     503 U+FE02 保留/U+2003 回落；
//  ⑩ V947 异常类（Export/RMI Connect/RMI UnknownHost/
//     ObjectStream 子类）与 time<U+FE0E>out、suppressed、西里尔
//     同形字分类 → SkeletonMismatch/IIOInvalidTree、
//     CharacterCoding 空 message 与只有 U+FE02 的 message、
//     U+FE02 前后缀包裹 timeout 仍判超时、
//     time<U+FE02>out/timed<U+FE03>out、希腊同形字
//     time<U+03BF>ut/tim<U+03B5>out；候选 RMI AlreadyBound
//     经探针证实不是 IOException（直属 Exception），不可传入
//     classifyIOException，已被 SkeletonMismatch 顶替；
//  ⑪ 立体几何未知 U+FE0E 键、U+2001 空白元素、只有 U+FE0E 的
//     步骤元素（V947）→ 未知 U+FE02 键忽略、U+2003 空白元素
//     滤除、只有 U+FE02 的步骤元素保留；
//  ⑫ U+2001 哨兵 trim 与 U+FE0E 非空白守卫组合（V947）
//     → U+2003 哨兵 trim 与 U+FE02 非空白守卫组合；
//  ⑬ 300 条 score_points（V947）→ 350 条 pitfalls 条数与顺序。
// 空白口径注：kotlinc 探针实测 Kotlin Char.isWhitespace 下
// U+2003（EM SPACE）算空白且 trim 去除；U+FE02–U+FE05
// （变体选择符）、U+0602–U+0604（阿拉伯格式符）、U+061D、
// U+08E1、U+0890、U+FFF5/U+FFF6（特殊符）、U+FF5C（全角
// 竖线）、U+03BF/U+03B5（希腊字母）均不算空白、trim 不去除；
// 探针同时证实 SkeletonMismatch/IIOInvalidTree/
// CharacterCoding 均为 IOException 且非 InterruptedIOException、
// 构造器可用（CharacterCoding 无参构造 message 为 null），
// RMI AlreadyBound 不是 IOException。本文件多处以此为边界。
// 注：本轮字符在 iOS Foundation whitespacesAndNewlines 下口径与
// 安卓一致（U+2003 在集合内、其余格式符/变体选择符不在），
// 本轮无新增双端分歧；既有 U+001C–U+001F 与 NEL 分歧只记录，见 docs。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.nio.charset.CharacterCodingException
import javax.imageio.metadata.IIOInvalidTreeException

class PhotoSolveProtocolV948Test {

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
    fun dualKey_emSpaceOcrBlankBothProviders() {
        // OCR 只有 EM SPACE U+2003（空白）：两路都不拼接 OCR 段，
        // 豆包仍发图（此前该符仅在 V941 三字符 OCR 组合中出现）。
        val ocr = "\u2003"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_variationSelector23OcrAppendedBothProviders() {
        // OCR 只有变体选择符 U+FE02/U+FE03：不可见但不算空白，
        // 视为有题干，两路都拼接 OCR 段（豆包同时发图；
        // 与 V947 蒙古文自由变体选择符 U+180D/U+180F 互补）。
        val ocr = "\uFE02\uFE03"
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
    fun dualKey_providerArabicFormat0602SuffixFallsBackDeepSeek() {
        // provider "豆包<U+0602>" / "豆包<U+0603>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //（与 V947 阿拉伯格式符 U+0600/U+0605 后缀互补）。
        for (provider in listOf("豆包\u0602", "豆包\u0603")) {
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
    fun dualKey_doubaoEmSpaceBase64DegradesVariationSelectorSends() {
        // 豆包 base64 只有 EM SPACE U+2003（空白）：退化为纯文字、
        // 不发图；base64 只有变体选择符 U+FE02（非空白）：
        // 只判空白不验编码，原样拼进 image_url 发出；DeepSeek
        // 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u2003")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\uFE02")
        assertTrue(filler.contains("data:image/jpeg;base64,\uFE02"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\uFE02")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\uFE02"))
    }

    @Test
    fun dualKey_modelSpecialsFff5Fff6PreservedBothProvidersNoAuth() {
        // model 名含特殊符 U+FFF5 与 U+FFF6：只是普通 model 字段
        // 原样发出，两路请求体均不含 Authorization/Bearer
        //（Key 只走请求头；与 V947 特殊符 U+FFF2/U+FFF3 互补）。
        val model = "ep-mock-948\uFFF5\uFFF6x"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "题干。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-948"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrArabicEndMarkAndDisputedPreservedBothBodies() {
        // OCR 含阿拉伯文末标记 U+061D 与阿拉伯争议符 U+08E1：
        // 非空白、不清洗，两路请求体原样保留并拼接 OCR 段。
        val ocr = "题干\u061D\u08E1求解。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-948", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u061D'))
            assertTrue(body.contains('\u08E1'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoArabicPoundMarkBase64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带阿拉伯镑号标记 U+0890（不可见）：非空白，
        // 只判空白不验编码，原样拼进 image_url 发出；DeepSeek
        // 不含该符、不发图（与 V947 非字符 U+FFFE 互补）。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "QUJD\u0890")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\u0890"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\u0890")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\u0890"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_languageTagWithVariationSelector2ParsesComplete() {
        // 围栏语言标签写成 json<U+FE02>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断（与 V947 语言标签带 U+FE0E 互补）。
        val text = "```json\uFE02\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingQuintupleCloseBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前有五个右方括号：逐个 "{" 尝试仍抠出完整
        // 对象、解析完整；文本以 "]" 开头，不判截断
        //（与 V947 对象前四右方括号互补）。
        val complete = completeJson("化学")
        val text = "]]]]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_fullWidthVerticalBarBalancedFallback() {
        // 键值用全角竖线 U+FF5C 分隔（{"conclusion"｜"c"}）：
        // 花括号平衡、抠不出合法对象，不判截断，原文单步兜底
        //（与既有箭头/等号/分号/竖线/脱字符/全角引号冒号分隔互补）。
        val text = "{\"conclusion\"\uFF5C\"c\"}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_bareUnicodeEscapeInsideStringIsTruncated() {
        // 文本在字符串内以裸转义 \u（零位十六进制）结尾：左
        // 花括号多于右花括号且抠不出合法对象，判截断，原文单步
        // 兜底不丢内容（与 V944 \u12、V945 \uD83、V946 \uDC6、
        // V947 \uD 互补）。
        val text = "{\"conclusion\":\"a\\u"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_stringChoicesAndNestedArrayContentReturnNull() {
        // choices 为字符串 / content 为嵌套数组：取 content
        // 失败，提取返回 null，不闪退（与既有 choices 为
        // null/对象、首个 choice 各类型、content 为
        // 数字/布尔/null 互补）。
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":"x"}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":[["x"]]}}]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_contentOnlyEmSpaceReturnsNullPaddedCompleteKeptVerbatim() {
        // content 只有 EM SPACE U+2003（空白）：提取返回 null；
        // content 两侧各带一个 U+2003 包裹完整对象：提取原样
        // 保留两侧空白，解析时 trim 后七段完整。
        assertNull(PhotoSolveProtocol.extractModelContent(envelope("\u2003")))
        val complete = completeJson("生物")
        val extracted = PhotoSolveProtocol.extractModelContent(
            envelope("\u2003" + complete + "\u2003"))
        assertEquals("\u2003" + complete + "\u2003", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun envelope_contentOnlyVariationSelector2Preserved() {
        // content 只有变体选择符 U+FE02（非空白）：提取原样
        // 返回该符、不判空；解析走原文单步兜底
        //（与 V947 content 只有 U+FE0E 互补）。
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\uFE02"))
        assertEquals("\uFE02", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\uFE02"), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_stepsEmSpaceFilteredVariationSelector2Kept() {
        // steps 中只有 EM SPACE U+2003 的元素（空白，滤除）与只有
        // 变体选择符 U+FE02 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\u2003\",\"\uFE02\",\"第1步\"]}")
        assertEquals(listOf("\uFE02", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_variationSelector3QuestionKeptEmSpaceSubjectMissingOnly() {
        // question 只有变体选择符 U+FE03（非空白）：不算缺失、
        // 原样保留；subject 只有 EM SPACE U+2003（空白）：
        // 只缺“学科”。
        val json = "{\"question\":\"\uFE03\",\"subject\":\"\u2003\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\uFE03", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_arabicFormat0602ConclusionPreservedComplete() {
        // conclusion 含阿拉伯格式符 U+0602 与 U+0604：逐字原样
        // 保留，不清洗，七段完整。
        val conclusion = "\u0602答案是 f(1)=2。\u0604"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u0602'))
        assertTrue(r.conclusion.contains('\u0604'))
    }

    @Test
    fun parse_scoreSpecialFff5KeptPitfallsSpecialFff6Kept() {
        // score_points 中特殊符 U+FFF5 元素保留、U+2003 元素
        // 滤除；pitfalls 中特殊符 U+FFF6 元素保留、U+2003
        // 元素滤除。
        val json = "{\"score_points\":[\"\u2003\",\"\uFFF5\",\"p\"]," +
            "\"pitfalls\":[\"\u2003\",\"\uFFF6\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\uFFF5", "p"), r.scorePoints)
        assertEquals(listOf("\uFFF6", "f"), r.pitfalls)
    }

    @Test
    fun parse_threeHundredFiftyPitfallsOrderPreservedComplete() {
        // pitfalls 共 350 条：条数与首尾顺序原样保留，七段
        // 完整（与既有 500/300 条 score_points、250 条 pitfalls、
        // 100/1000 条 steps 互补）。
        val points = (1..350).joinToString(",") { "\"易错点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":[$points]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(350, r.pitfalls.size)
        assertEquals("易错点1", r.pitfalls.first())
        assertEquals("易错点350", r.pitfalls.last())
    }

    @Test
    fun parse_unknownVariationSelector2KeyIgnoredComplete() {
        // 未知字段的键名是变体选择符 U+FE02：整体忽略，七段
        // 完整且各段值不受影响（与 V947 未知 U+FE0E 键互补）。
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\uFE02\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionArabicEndMarkPreservedComplete() {
        // conclusion 含阿拉伯文末标记 U+061D：逐字原样保留，
        // 不清洗，七段完整。
        val conclusion = "答案\u061D是2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u061D'))
    }

    @Test
    fun parse_analysisVariationSelector45PreservedComplete() {
        // analysis 含变体选择符 U+FE04/U+FE05：逐字原样保留，
        // 不清洗，七段完整（与 V947 U+FE00/U+FE01 互补）。
        val analysis = "先找平面角\uFE04，再求正切\uFE05。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\"," +
            "\"analysis\":\"$analysis\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(analysis, r.analysis)
        assertTrue(r.analysis.contains('\uFE04'))
        assertTrue(r.analysis.contains('\uFE05'))
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_435And436DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 435 / 436：默认分支状态码与服务端信息
        // 同时保留。
        val e435 = PhotoSolveProtocol.mapHttpError(
            435, """{"error":{"message":"mock status four three five"}}""", "DeepSeek")
        assertTrue(e435.message!!.contains("HTTP 435：mock status four three five"))
        val e436 = PhotoSolveProtocol.mapHttpError(
            436, """{"error":{"message":"mock status four three six"}}""", "豆包")
        assertTrue(e436.message!!.contains("HTTP 436：mock status four three six"))
        assertNotEquals(e435.message, e436.message)
    }

    @Test
    fun http_442And443DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 442 / 443：默认分支状态码与服务端信息
        // 同时保留。
        val e442 = PhotoSolveProtocol.mapHttpError(
            442, """{"error":{"message":"mock status four four two"}}""", "豆包")
        assertTrue(e442.message!!.contains("HTTP 442：mock status four four two"))
        val e443 = PhotoSolveProtocol.mapHttpError(
            443, """{"error":{"message":"mock status four four three"}}""", "DeepSeek")
        assertTrue(e443.message!!.contains("HTTP 443：mock status four four three"))
        assertNotEquals(e442.message, e443.message)
    }

    @Test
    fun http_527And528DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 527（Railgun 错误）/ 528（站点过载）：
        // 默认分支状态码与服务端信息同时保留。
        val e527 = PhotoSolveProtocol.mapHttpError(
            527, """{"error":{"message":"railgun error"}}""", "DeepSeek")
        assertTrue(e527.message!!.contains("HTTP 527：railgun error"))
        val e528 = PhotoSolveProtocol.mapHttpError(
            528, """{"error":{"message":"site is overloaded"}}""", "豆包")
        assertTrue(e528.message!!.contains("HTTP 528：site is overloaded"))
        assertNotEquals(e527.message, e528.message)
    }

    @Test
    fun http_529And530DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 529（站点过载）/ 530（站点冻结）：默认
        // 分支状态码与服务端信息同时保留。
        val e529 = PhotoSolveProtocol.mapHttpError(
            529, """{"error":{"message":"site overloaded"}}""", "豆包")
        assertTrue(e529.message!!.contains("HTTP 529：site overloaded"))
        val e530 = PhotoSolveProtocol.mapHttpError(
            530, """{"error":{"message":"site is frozen"}}""", "DeepSeek")
        assertTrue(e530.message!!.contains("HTTP 530：site is frozen"))
        assertNotEquals(e529.message, e530.message)
    }

    @Test
    fun http_503VariationSelector2OnlyMessageKeptEmSpaceFallsBack() {
        // 默认分支 message 只有变体选择符 U+FE02（非空白）：
        // 原样保留在详情里；只有 EM SPACE U+2003（空白）时回落
        // 为只剩状态码（与 V947 U+FE0E 保留/U+2001 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\uFE02\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\uFE02"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u2003\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503LeadingGarbageBodyFallsBackLeadingNewlineBodyParses() {
        // 默认分支 body 是垃圾文本前导合法 JSON：整体解析失败，
        // 回落为只剩状态码、垃圾内容不透传；body 前导换行则照常
        // 解析、服务端信息保留（与 V947 尾带垃圾/尾带换行互补）。
        val garbage = PhotoSolveProtocol.mapHttpError(
            503, """garbage{"error":{"message":"mock leading"}}""", "DeepSeek")
        assertTrue(garbage.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(garbage.message!!.contains("garbage"))
        assertFalse(garbage.message!!.contains("mock leading"))
        val newline = PhotoSolveProtocol.mapHttpError(
            503, "\n{\"error\":{\"message\":\"mock leading\"}}", "豆包")
        assertTrue(newline.message!!.contains("HTTP 503：mock leading"))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    @Suppress("DEPRECATION")
    fun classify_skeletonMismatchAndIioInvalidTreePlainAreNetwork() {
        // SkeletonMismatchException / IIOInvalidTreeException
        // 普通 message：按网络错误处理，详情原样保留，不判超时
        //（探针实测均为 IOException 且非 InterruptedIOException；
        // 候选 RMI AlreadyBound 不是 IOException，已顶替）。
        val skeleton = PhotoSolveProtocol.classifyIOException(
            java.rmi.server.SkeletonMismatchException("mock skeleton mismatch"))
        assertTrue(skeleton.message!!.contains("网络连接失败"))
        assertTrue(skeleton.message!!.contains("mock skeleton mismatch"))
        val tree = PhotoSolveProtocol.classifyIOException(
            IIOInvalidTreeException("mock invalid tree", null))
        assertTrue(tree.message!!.contains("网络连接失败"))
        assertTrue(tree.message!!.contains("mock invalid tree"))
        assertFalse(tree.message!!.contains("请求超时"))
    }

    @Test
    fun classify_characterCodingNullMessageAndVariationSelectorOnlyMessageAreNetwork() {
        // CharacterCodingException 无参构造 message 为 null：
        // 按网络错误处理，详情回落“未知网络错误”；message 只有
        // 变体选择符 U+FE02（非空白）时详情原样保留该符。
        val coding = PhotoSolveProtocol.classifyIOException(CharacterCodingException())
        assertTrue(coding.message!!.contains("网络连接失败"))
        assertTrue(coding.message!!.contains("未知网络错误"))
        assertFalse(coding.message!!.contains("请求超时"))
        val selector = PhotoSolveProtocol.classifyIOException(IOException("\uFE02"))
        assertTrue(selector.message!!.contains("网络连接失败"))
        assertTrue(selector.message!!.contains("\uFE02"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, selector.message)
    }

    @Test
    fun classify_variationSelectorAroundTimeoutStillTimeout() {
        // 变体选择符 U+FE02 在 "timeout" 前缀/后缀包裹：仍含
        // ASCII "timeout" 子串，判超时（与插入打断子串的
        // time<U+FE02>out 相对照）。
        val prefix = PhotoSolveProtocol.classifyIOException(
            IOException("\uFE02timeout"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, prefix.message)
        val suffix = PhotoSolveProtocol.classifyIOException(
            IOException("timeout\uFE02"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, suffix.message)
    }

    @Test
    fun classify_timeVariationSelector2OutAndTimedVariationSelector3OutNotTimeout() {
        // "time<U+FE02>out" 与 "timed<U+FE03>out" 都不含 ASCII
        // "timed out"/"timeout" 子串：按网络错误处理，详情原样
        // 保留（与 V947 time<U+FE0E>out/timed<U+180D>out 互补）。
        val vs2 = PhotoSolveProtocol.classifyIOException(
            IOException("time\uFE02out"))
        assertTrue(vs2.message!!.contains("网络连接失败"))
        assertTrue(vs2.message!!.contains("time\uFE02out"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, vs2.message)
        val vs3 = PhotoSolveProtocol.classifyIOException(
            IOException("timed\uFE03out"))
        assertTrue(vs3.message!!.contains("网络连接失败"))
        assertTrue(vs3.message!!.contains("timed\uFE03out"))
        assertFalse(vs3.message!!.contains("请求超时"))
    }

    @Test
    fun classify_greekHomoglyphTimeoutIsNetworkNotTimeout() {
        // 希腊同形字拼成的 "time<U+03BF>ut"（omicron 代 o）与
        // "tim<U+03B5>out"（epsilon 代 e）不含 ASCII "timeout"
        // 子串：按网络错误处理，详情原样保留
        //（与 V947 西里尔同形字、V940 全角 timeout 互补）。
        val omicron = PhotoSolveProtocol.classifyIOException(
            IOException("time\u03BFut"))
        assertTrue(omicron.message!!.contains("网络连接失败"))
        assertTrue(omicron.message!!.contains("time\u03BFut"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, omicron.message)
        val epsilon = PhotoSolveProtocol.classifyIOException(
            IOException("tim\u03B5out"))
        assertTrue(epsilon.message!!.contains("网络连接失败"))
        assertTrue(epsilon.message!!.contains("tim\u03B5out"))
        assertFalse(epsilon.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_emSpaceAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧 EM SPACE U+2003：trim 后命中哨兵，model 两侧
        // 同类空格一并 trim 保留 ep 占位，DeepSeek 空 OCR 也
        // 直通 mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-948",
            simulateManualStart(
                "\u2003TEST-MOCK\u2003", "\u2003ep-mock-948\u2003",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u2003TEST-MOCK\u2003", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_emSpaceOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有两个 EM SPACE U+2003：trim 后为空，先报未配置
        // Key，优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u2003\u2003", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_variationSelector2AroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧变体选择符 U+FE02：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\uFE02TEST-MOCK\uFE02", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\uFE02TEST-MOCK\uFE02", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_variationSelector2OnlyOcrProceedsEmSpaceOcrGated() {
        // OCR 只有变体选择符 U+FE02（非空白）：DeepSeek 放行；
        // OCR 只有 EM SPACE U+2003（空白）：DeepSeek 被 OCR 门
        // 拦下，豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-948", "", true, "\uFE02", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-948", "", true, "\u2003", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-948",
            simulateManualStart("sk-mock-948", "ep-mock-948", true, "\u2003", "豆包"))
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
    fun dihedral_unknownVariationSelector2KeyIgnoredExactConclusion() {
        // 未知字段键名为变体选择符 U+FE02：整体忽略，七段
        // 完整，结论精确字符串含“二面角钝角、正切 −√6/3”
        //（减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(extraPart = ",\"\uFE02\":\"x\"")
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
    fun dihedral_emSpaceBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有 EM SPACE U+2003 的元素、pitfalls
        // 含只有 EM SPACE 的元素：空白元素滤除后仍为 5 步 / 2 条、
        // 顺序不变，七段完整，结论精确字符串含
        // “二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\u2003\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\u2003\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_variationSelector2StepElementKeptExactConclusion() {
        // solution_steps 含只有变体选择符 U+FE02 的元素
        //（非空白）：该元素保留、共 6 步，七段完整，结论精确
        // 字符串仍为“二面角钝角、正切 −√6/3。”（减号 U+2212），
        // 无 ASCII "-√"。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\uFE02\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(6, r.solutionSteps.size)
        assertEquals("\uFE02", r.solutionSteps[0])
        assertTrue(r.solutionSteps[1].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
