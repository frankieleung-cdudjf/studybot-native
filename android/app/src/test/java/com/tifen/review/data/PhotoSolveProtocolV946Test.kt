// StudyBot v9.46 Lane C — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.45 主线 1043 个 JVM 用例，本文件新增 40 个，合计 1083 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-946、ep-mock-946），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件 1043 个用例名（1022 个不重名）
// 逐条去重，新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（候选重复/不可行 → 备选顶上）：
//  ① U+001F OCR 空白、U+200C/U+2062 非空白对照（V945）
//     → 制表/回车/换行 OCR 空白，及双向隔离符中间两枚
//       U+2067/U+2068 非空白对照；
//  ② provider 双向隔离符 U+2066/U+2069 后缀回落（V945）
//     → provider 双向嵌入/左至右覆盖符 U+202B/U+202D 后缀回落；
//  ③ base64 纯 U+001F 退化、U+FFFD 与行间注释分隔符 U+FFFA
//     照发（V945）→ base64 纯换页符 U+000C 退化、变体选择符
//       U+FE0F 与行间注释终止符 U+FFFB 照发原样；
//  ④ 围栏标签带 U+200C、对象前双右方括号、重复 content 键、
//     首个 choice 为数组/数字、content 只有 U+200C（V945）
//     → 围栏标签带 U+FE0F、对象前三右方括号、首个 choice 为
//       布尔/message 为 null、message 为数组/数字、
//       content 只有 U+FE0F；
//  ⑤ 竖线分隔键值平衡兜底、字符串内未写完代理对转义 \uD83
//     截断（V945）→ 脱字符分隔键值平衡兜底、字符串内未写完
//       低代理转义 \uDC6 截断；
//  ⑥ 419/421/422/423/424/428/506/508 默认分支（V945）及更早各码
//     → 420/427/430/432/509/510/521/522 默认分支；
//  ⑦ error 为布尔/null 回落、503 U+200C 保留/U+001F 回落（V945）
//     → 顶层 body 为布尔/null 回落、503 U+FE0F 保留/U+000C 回落；
//  ⑧ HttpTimeout/HttpConnectTimeout 与 RMI 子类、
//     time<U+200C>out/timed<U+2062>out 分类（V945）
//     → InvalidPropertiesFormat/NotLink、FileSystem/Filer、
//       UserPrincipalNotFound/ChangedCharSet（message 为 null）、
//       Sasl/SkeletonNotFound，及 time<U+FE0F>out/timed<U+2067>out；
//     候选 RMI activation 三类与 OptionalData 在 JDK 21 不可用
//     （activation 已移除、OptionalData 构造器包私有），已替换；
//  ⑨ 立体几何未知 U+2062 键、U+001F 空白元素、\u0073core_points
//     转义键（V945）→ 未知 U+FE0F 键忽略、U+000C 空白元素
//     滤除、只有 U+FE0F 的步骤元素保留；
//  ⑩ U+001F 哨兵 trim 与 U+200C 非空白守卫组合（V945）
//     → U+000C 哨兵 trim 与 U+FE0F 非空白守卫组合。
// 空白口径注：kotlinc 探针实测 Kotlin Char.isWhitespace 下
// U+0009/U+000B/U+000C（制表/垂直制表/换页）算空白且 trim 去除；
// U+2067/U+2068（双向隔离符）、U+202B/U+202C/U+202D（双向
// 嵌入/弹出/覆盖）、U+206C/U+206D（已弃用格式符）、
// U+FFFB（行间注释终止符）、U+FFF1/U+FFF7（特殊符）、
// U+FE0F（变体选择符）、U+180B/U+180C（蒙古文自由变体选择符）
// 均不算空白、trim 不去除；本文件多处以此为边界。
// 注：本轮字符在 iOS Foundation whitespacesAndNewlines 下口径与
// 安卓一致（U+0009–U+000D 在集合内、其余格式符不在），本轮无
// 新增双端分歧；既有 U+001C–U+001F 与 NEL 分歧只记录，见 docs。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.nio.file.FileSystemException
import java.nio.file.NotLinkException
import java.nio.file.attribute.UserPrincipalNotFoundException
import java.rmi.server.SkeletonNotFoundException
import java.util.InvalidPropertiesFormatException
import javax.annotation.processing.FilerException
import javax.security.sasl.SaslException
import javax.swing.text.ChangedCharSetException

class PhotoSolveProtocolV946Test {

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
    fun dualKey_tabCrLfOcrBlankBothProviders() {
        // OCR 只有制表/回车/换行：视为空白，两路都不拼接 OCR 段，
        // 豆包仍发图（空白字符已穷尽至 ASCII 控制空白组合）。
        val ocr = "\t\r\n"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_bidiIsolateMiddleOcrAppendedBothProviders() {
        // OCR 只有双向隔离符中间两枚 U+2067/U+2068：不可见但不算
        // 空白，视为有题干，两路都拼接 OCR 段（豆包同时发图；
        // 与 V945 U+2066/U+2069 首尾两枚互补，补齐四隔离符）。
        val ocr = "\u2067\u2068"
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
    fun dualKey_providerBidiEmbeddingSuffixFallsBackDeepSeek() {
        // provider "豆包<U+202B>" / "豆包<U+202D>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //（与 V945 双向隔离符后缀互补）。
        for (provider in listOf("豆包\u202B", "豆包\u202D")) {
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
    fun dualKey_doubaoFormFeedBase64DegradesVariationSelectorSends() {
        // 豆包 base64 只有换页符 U+000C（空白）：退化为纯文字、
        // 不发图；base64 只有变体选择符 U+FE0F（非空白）：只判
        // 空白不验编码，原样拼进 image_url 发出；DeepSeek 同输入
        // 永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u000C")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\uFE0F")
        assertTrue(filler.contains("data:image/jpeg;base64,\uFE0F"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\uFE0F")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\uFE0F"))
    }

    @Test
    fun dualKey_modelDeprecatedFormatMiddlePreservedBothProvidersNoAuth() {
        // model 名含已弃用格式符 U+206C 与 U+206D：只是普通 model
        // 字段原样发出，两路请求体均不含 Authorization/Bearer
        //（Key 只走请求头；与 V944 U+206A/U+206F 互补）。
        val model = "ep-mock-946\u206C\u206Dx"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "题干。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-946"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrSpecialsFff1Fff7PreservedBothBodies() {
        // OCR 含特殊符 U+FFF1 与 U+FFF7：非空白、不清洗，两路
        // 请求体原样保留并拼接 OCR 段（与 V945 U+FFF0/U+FFF8 互补）。
        val ocr = "题干\uFFF1\uFFF7求解。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-946", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\uFFF1'))
            assertTrue(body.contains('\uFFF7'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoInterlinearTerminatorBase64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带行间注释终止符 U+FFFB（不可见）：非空白，
        // 只判空白不验编码，原样拼进 image_url 发出；DeepSeek 不含
        // 该符、不发图（与 V945 行间注释分隔符 U+FFFA 互补）。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "QUJD\uFFFB")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\uFFFB"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\uFFFB")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\uFFFB"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_languageTagWithVariationSelectorParsesComplete() {
        // 围栏语言标签写成 json<U+FE0F>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断（与 V945 语言标签带 U+200C 互补）。
        val text = "```json\uFE0F\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingTripleCloseBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前有三个右方括号：逐个 "{" 尝试仍抠出完整
        // 对象、解析完整；文本以 "]" 开头，不判截断
        //（与 V945 对象前双右方括号互补）。
        val complete = completeJson("化学")
        val text = "]]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_caretSeparatorsBalancedFallback() {
        // 键值之间用脱字符分隔（{"conclusion"^"c"}）：花括号平衡、
        // 抠不出合法对象，不判截断，原文单步兜底
        //（与既有箭头/等号/分号/竖线分隔互补）。
        val text = """{"conclusion"^"c","subject"^"数学"}"""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_incompleteLowSurrogateEscapeInsideStringIsTruncated() {
        // 文本在字符串内以未写完的低代理转义 \uDC6 结尾：左花括号
        // 多于右花括号且抠不出合法对象，判截断，原文单步兜底不丢
        // 内容（与 V945 未写完 \uD83 高代理转义互补）。
        val text = "{\"conclusion\":\"a\\uDC6"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_firstChoiceBooleanAndNullMessageReturnNull() {
        // 首个 choice 为布尔 / message 为 null：取 content 失败，
        // 提取返回 null，不闪退（与既有首个 choice 为
        // null/字符串/数组/数字互补）。
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[true]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":null}]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_messageArrayAndNumberReturnNull() {
        // message 为数组 / 为数字（不是对象）：取 content 失败，
        // 提取返回 null，不闪退（与既有 message 为字符串/缺失互补）。
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":[{"content":"x"}]}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":123}]}"""))
    }

    @Test
    fun envelope_contentOnlyVariationSelectorPreserved() {
        // content 只有变体选择符 U+FE0F（非空白）：提取原样返回
        // 该符、不判空；解析走原文单步兜底
        //（与 V945 content 只有 U+200C 互补）。
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\uFE0F"))
        assertEquals("\uFE0F", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\uFE0F"), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_stepsFormFeedFilteredVariationSelectorKept() {
        // steps 中只有换页符 U+000C 的元素（空白，滤除）与只有
        // 变体选择符 U+FE0F 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\u000C\",\"\uFE0F\",\"第1步\"]}")
        assertEquals(listOf("\uFE0F", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_bidiIsolateMiddleQuestionKeptFormFeedSubjectMissingOnly() {
        // question 只有双向隔离符 U+2067（非空白）：不算缺失、原样
        // 保留；subject 只有换页符 U+000C（空白）：只缺“学科”。
        val json = "{\"question\":\"\u2067\",\"subject\":\"\u000C\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\u2067", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_bidiEmbeddingConclusionPreservedComplete() {
        // conclusion 含双向嵌入符 U+202B 与弹出符 U+202C：逐字
        // 原样保留，不清洗，七段完整（与 V945 U+2066/U+2069 互补）。
        val conclusion = "\u202B答案是 f(1)=2。\u202C"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u202B'))
        assertTrue(r.conclusion.contains('\u202C'))
    }

    @Test
    fun parse_scoreInterlinearTerminatorKeptPitfallsSpecialFff1Kept() {
        // score_points 中行间注释终止符 U+FFFB 元素保留、U+000C
        // 元素滤除；pitfalls 中特殊符 U+FFF1 元素保留、U+000C
        // 元素滤除。
        val json = "{\"score_points\":[\"\u000C\",\"\uFFFB\",\"p\"]," +
            "\"pitfalls\":[\"\u000C\",\"\uFFF1\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\uFFFB", "p"), r.scorePoints)
        assertEquals(listOf("\uFFF1", "f"), r.pitfalls)
    }

    @Test
    fun parse_twoHundredFiftyPitfallsOrderPreservedComplete() {
        // pitfalls 共 250 条：条数与首尾顺序原样保留，七段完整
        //（与既有 500 条 score_points、100/1000 条 steps 互补）。
        val pitfalls = (1..250).joinToString(",") { "\"易错点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":[$pitfalls]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(250, r.pitfalls.size)
        assertEquals("易错点1", r.pitfalls.first())
        assertEquals("易错点250", r.pitfalls.last())
    }

    @Test
    fun parse_unknownVariationSelectorKeyIgnoredComplete() {
        // 未知字段的键名是变体选择符 U+FE0F：整体忽略，七段完整
        // 且各段值不受影响（与 V945 未知 U+2062 键互补）。
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\uFE0F\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionDeprecatedFormatMiddlePreservedComplete() {
        // conclusion 含已弃用格式符 U+206C/U+206D：逐字原样保留，
        // 不清洗，七段完整（与 V945 U+206B/U+206E 互补）。
        val conclusion = "答案\u206C是\u206D2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u206C'))
        assertTrue(r.conclusion.contains('\u206D'))
    }

    @Test
    fun parse_mongolianFvsAnalysisPreservedComplete() {
        // analysis 含蒙古文自由变体选择符 U+180B/U+180C：逐字
        // 原样保留，不清洗，七段完整。
        val analysis = "先找平面角\u180B，再求正切\u180C。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\"," +
            "\"analysis\":\"$analysis\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(analysis, r.analysis)
        assertTrue(r.analysis.contains('\u180B'))
        assertTrue(r.analysis.contains('\u180C'))
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_420And427DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 420 / 427：默认分支状态码与服务端信息
        // 同时保留。
        val e420 = PhotoSolveProtocol.mapHttpError(
            420, """{"error":{"message":"method failure"}}""", "DeepSeek")
        assertTrue(e420.message!!.contains("HTTP 420：method failure"))
        val e427 = PhotoSolveProtocol.mapHttpError(
            427, """{"error":{"message":"mock status four two seven"}}""", "豆包")
        assertTrue(e427.message!!.contains("HTTP 427：mock status four two seven"))
        assertNotEquals(e420.message, e427.message)
    }

    @Test
    fun http_430And432DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 430 / 432：默认分支状态码与服务端信息
        // 同时保留。
        val e430 = PhotoSolveProtocol.mapHttpError(
            430, """{"error":{"message":"mock status four three zero"}}""", "豆包")
        assertTrue(e430.message!!.contains("HTTP 430：mock status four three zero"))
        val e432 = PhotoSolveProtocol.mapHttpError(
            432, """{"error":{"message":"mock status four three two"}}""", "DeepSeek")
        assertTrue(e432.message!!.contains("HTTP 432：mock status four three two"))
        assertNotEquals(e430.message, e432.message)
    }

    @Test
    fun http_509And510DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 509（带宽超限）/ 510（未扩展）：默认分支
        // 状态码与服务端信息同时保留。
        val e509 = PhotoSolveProtocol.mapHttpError(
            509, """{"error":{"message":"bandwidth limit exceeded"}}""", "DeepSeek")
        assertTrue(e509.message!!.contains("HTTP 509：bandwidth limit exceeded"))
        val e510 = PhotoSolveProtocol.mapHttpError(
            510, """{"error":{"message":"not extended"}}""", "豆包")
        assertTrue(e510.message!!.contains("HTTP 510：not extended"))
        assertNotEquals(e509.message, e510.message)
    }

    @Test
    fun http_521And522DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 521 / 522（源站不可达类）：默认分支状态码
        // 与服务端信息同时保留。
        val e521 = PhotoSolveProtocol.mapHttpError(
            521, """{"error":{"message":"web server is down"}}""", "豆包")
        assertTrue(e521.message!!.contains("HTTP 521：web server is down"))
        val e522 = PhotoSolveProtocol.mapHttpError(
            522, """{"error":{"message":"origin unreachable"}}""", "DeepSeek")
        assertTrue(e522.message!!.contains("HTTP 522：origin unreachable"))
        assertNotEquals(e521.message, e522.message)
    }

    @Test
    fun http_503VariationSelectorOnlyMessageKeptFormFeedFallsBack() {
        // 默认分支 message 只有变体选择符 U+FE0F（非空白）：原样
        // 保留在详情里；只有换页符 U+000C（空白）时回落为只剩
        // 状态码（与 V945 U+200C 保留/U+001F 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\uFE0F\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\uFE0F"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u000C\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503TopLevelBooleanAndNullBodyFallBackStatusOnly() {
        // 默认分支 body 顶层是布尔 / null（不是对象）：取
        // error.message 失败，回落为只剩状态码，body 内容不透传
        //（与既有顶层字符串/数字 body、error 为布尔/null 互补）。
        val boolBody = PhotoSolveProtocol.mapHttpError(503, "true", "DeepSeek")
        assertTrue(boolBody.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(boolBody.message!!.contains("true"))
        val nullBody = PhotoSolveProtocol.mapHttpError(503, "null", "豆包")
        assertTrue(nullBody.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(nullBody.message!!.contains("HTTP 503："))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_invalidPropertiesFormatAndNotLinkPlainAreNetwork() {
        // InvalidPropertiesFormatException / NotLinkException 普通
        // message：按网络错误处理，详情原样保留，不判超时。
        val invalid = PhotoSolveProtocol.classifyIOException(
            InvalidPropertiesFormatException("mock invalid properties"))
        assertTrue(invalid.message!!.contains("网络连接失败"))
        assertTrue(invalid.message!!.contains("mock invalid properties"))
        val notLink = PhotoSolveProtocol.classifyIOException(
            NotLinkException("mock-not-link"))
        assertTrue(notLink.message!!.contains("网络连接失败"))
        assertTrue(notLink.message!!.contains("mock-not-link"))
        assertFalse(notLink.message!!.contains("请求超时"))
    }

    @Test
    fun classify_fileSystemAndFilerPlainAreNetwork() {
        // FileSystemException（message 为“文件 -> 其他: 原因”拼装）
        // / FilerException 普通 message：按网络错误处理，详情原样
        // 保留，不判超时。
        val fs = PhotoSolveProtocol.classifyIOException(
            FileSystemException("mock-file", "mock-other", "mock fs failure"))
        assertTrue(fs.message!!.contains("网络连接失败"))
        assertTrue(fs.message!!.contains("mock-file -> mock-other: mock fs failure"))
        val filer = PhotoSolveProtocol.classifyIOException(
            FilerException("mock filer failure"))
        assertTrue(filer.message!!.contains("网络连接失败"))
        assertTrue(filer.message!!.contains("mock filer failure"))
        assertFalse(filer.message!!.contains("请求超时"))
    }

    @Test
    fun classify_userPrincipalNotFoundAndChangedCharSetNullMessageUnknownNetwork() {
        // UserPrincipalNotFoundException / ChangedCharSetException
        // 的构造参数不进 message（message 为 null）：按网络错误
        // 处理且详情回落“未知网络错误”，不判超时（探针实测）。
        val principal = PhotoSolveProtocol.classifyIOException(
            UserPrincipalNotFoundException("mock-principal"))
        assertTrue(principal.message!!.contains("网络连接失败：未知网络错误"))
        assertFalse(principal.message!!.contains("mock-principal"))
        val charset = PhotoSolveProtocol.classifyIOException(
            ChangedCharSetException("mock-charset", false))
        assertTrue(charset.message!!.contains("网络连接失败：未知网络错误"))
        assertFalse(charset.message!!.contains("请求超时"))
        assertEquals(principal.message, charset.message)
    }

    @Test
    fun classify_saslAndSkeletonNotFoundPlainAreNetwork() {
        // SaslException / SkeletonNotFoundException（已弃用 RMI 类）
        // 普通 message：按网络错误处理，详情原样保留，不判超时。
        val sasl = PhotoSolveProtocol.classifyIOException(
            SaslException("mock sasl failure"))
        assertTrue(sasl.message!!.contains("网络连接失败"))
        assertTrue(sasl.message!!.contains("mock sasl failure"))
        @Suppress("DEPRECATION")
        val skeleton = PhotoSolveProtocol.classifyIOException(
            SkeletonNotFoundException("mock skeleton not found"))
        assertTrue(skeleton.message!!.contains("网络连接失败"))
        assertTrue(skeleton.message!!.contains("mock skeleton not found"))
        assertFalse(skeleton.message!!.contains("请求超时"))
    }

    @Test
    fun classify_timeVariationSelectorOutAndTimedBidiIsolateOutNotTimeout() {
        // "time<U+FE0F>out" 与 "timed<U+2067>out" 都不含 ASCII
        // "timed out"/"timeout" 子串：按网络错误处理，详情原样
        // 保留（与 V945 time<U+200C>out/timed<U+2062>out 互补）。
        val vs = PhotoSolveProtocol.classifyIOException(
            IOException("time\uFE0Fout"))
        assertTrue(vs.message!!.contains("网络连接失败"))
        assertTrue(vs.message!!.contains("time\uFE0Fout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, vs.message)
        val isolate = PhotoSolveProtocol.classifyIOException(
            IOException("timed\u2067out"))
        assertTrue(isolate.message!!.contains("网络连接失败"))
        assertTrue(isolate.message!!.contains("timed\u2067out"))
        assertFalse(isolate.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_formFeedAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧换页符 U+000C：trim 后命中哨兵，model 两侧同类
        // 换页符一并 trim 保留 ep 占位，DeepSeek 空 OCR 也直通
        // mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-946",
            simulateManualStart(
                "\u000CTEST-MOCK\u000C", "\u000Cep-mock-946\u000C",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u000CTEST-MOCK\u000C", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_formFeedOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有两个换页符 U+000C：trim 后为空，先报未配置
        // Key，优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u000C\u000C", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_variationSelectorAroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧变体选择符 U+FE0F：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\uFE0FTEST-MOCK\uFE0F", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\uFE0FTEST-MOCK\uFE0F", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_variationSelectorOnlyOcrProceedsFormFeedOcrGated() {
        // OCR 只有变体选择符 U+FE0F（非空白）：DeepSeek 放行；
        // OCR 只有换页符 U+000C（空白）：DeepSeek 被 OCR 门拦下，
        // 豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-946", "", true, "\uFE0F", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-946", "", true, "\u000C", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-946",
            simulateManualStart("sk-mock-946", "ep-mock-946", true, "\u000C", "豆包"))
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
    fun dihedral_unknownVariationSelectorKeyIgnoredExactConclusion() {
        // 未知字段键名为变体选择符 U+FE0F：整体忽略，七段完整，
        // 结论精确字符串含“二面角钝角、正切 −√6/3”
        //（减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(extraPart = ",\"\uFE0F\":\"x\"")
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
    fun dihedral_formFeedBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有换页符 U+000C 的元素、pitfalls 含
        // 只有换页符的元素：空白元素滤除后仍为 5 步 / 2 条、顺序
        // 不变，七段完整，结论精确字符串含“二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\u000C\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\u000C\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_variationSelectorStepElementKeptExactConclusion() {
        // solution_steps 含只有变体选择符 U+FE0F 的元素（非空白）：
        // 该元素保留、共 6 步，七段完整，结论精确字符串仍为
        // “二面角钝角、正切 −√6/3。”（减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\uFE0F\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(6, r.solutionSteps.size)
        assertEquals("\uFE0F", r.solutionSteps[0])
        assertTrue(r.solutionSteps[1].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
