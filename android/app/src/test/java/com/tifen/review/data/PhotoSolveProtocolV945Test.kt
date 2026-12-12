// StudyBot v9.45 Lane C — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.44 主线 1003 个 JVM 用例，本文件新增 40 个，合计 1043 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-945、ep-mock-945），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件 1003 个用例名（982 个不重名）
// 逐条去重，新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（候选重复/不可行 → 备选顶上）：
//  ① U+001C/U+001D/U+001E OCR 空白、U+115F/U+1160 非空白对照（V944）
//     → 单元分隔符 U+001F 空白，及零宽非连接符 U+200C + 不可见乘号
//       U+2062 非空白对照；
//  ② provider 高棉固有元音符 U+17B4/U+17B5 后缀回落（V944）
//     → provider 双向隔离符 U+2066/U+2069 后缀回落；
//  ③ base64 纯 U+001C 退化、U+FFFC 与标签空格 U+E0020 照发（V944）
//     → base64 纯 U+001F 退化、替换字符 U+FFFD 与行间注释分隔符
//       U+FFFA 照发原样；
//  ④ 围栏标签带 U+001C、对象前单个左方括号、重复 message 键、
//     首个 choice 为 null/字符串（V944）
//     → 围栏标签带 U+200C、对象前双右方括号、重复 content 键、
//       首个 choice 为数组/数字、content 只有 U+200C；
//  ⑤ 箭头/等号/分号分隔键值平衡兜底、字符串内 \u12 未写完截断（既有）
//     → 竖线分隔键值平衡兜底、字符串内未写完代理对转义 \uD83 截断；
//  ⑥ 406/407/408/411/412/414/416/417 默认分支（V944）及更早各码
//     → 419/421/422/423/424/428/506/508 默认分支；
//  ⑦ error 为数组/数字回落、503 U+115F 保留/U+001E 回落（V944）
//     → error 为布尔/null 回落、503 U+200C 保留/U+001F 回落；
//  ⑧ IIO/Remote/Marshal/Unmarshal 与 timed<U+001E>out 分类（V944）
//     → HttpTimeout/HttpConnectTimeout 与 RMI 子类
//       NoSuchObject/StubNotFound、ConnectIOException/Unexpected、
//       Server/Access，及 time<U+200C>out/timed<U+2062>out；
//  ⑨ 立体几何重复 question 键、U+001C/U+001D 空白元素、结论
//     \u2212 转义（V944）→ 未知 U+2062 键忽略、U+001F 空白元素
//     滤除、\u0073core_points 转义键解码；
//  ⑩ U+001C/U+001E 哨兵 trim 与 U+115F 守卫组合（V944）
//     → U+001F 哨兵 trim 与 U+200C 非空白守卫组合。
// 空白口径注：kotlinc 探针实测 Kotlin Char.isWhitespace 下
// U+001F（单元分隔符）算空白且 trim 去除；U+200C（零宽非连接符）、
// U+2062（不可见乘号）、U+2066–U+2069（双向隔离符）、
// U+202A/U+202E（双向嵌入/覆盖）、U+206B/U+206E（已弃用格式符）、
// U+FFF0/U+FFF8（特殊符）、U+FFFA（行间注释分隔符）、
// U+FFFD（替换字符）均不算空白、trim 不去除；本文件多处以此为边界。
// 注：iOS Foundation whitespacesAndNewlines 不含 U+001F，双端口径
// 不一致（只记录，见 docs，与 V944 记录的 U+001C–U+001F 同源）。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.net.http.HttpConnectTimeoutException
import java.net.http.HttpTimeoutException
import java.rmi.AccessException
import java.rmi.ConnectIOException
import java.rmi.NoSuchObjectException
import java.rmi.ServerException
import java.rmi.StubNotFoundException
import java.rmi.UnexpectedException

class PhotoSolveProtocolV945Test {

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
    fun dualKey_unitSeparatorOcrBlankBothProviders() {
        // 单元分隔符 U+001F 在 Kotlin 下算空白：两路都不拼接 OCR 段，
        // 豆包仍发图（与 V944 文件/组/记录分隔符互补，补齐四分隔符）。
        val ocr = "\u001F"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_zeroWidthNonJoinerInvisibleTimesOcrAppendedBothProviders() {
        // OCR 只有零宽非连接符 U+200C + 不可见乘号 U+2062：不可见
        // 但不算空白，视为有题干，两路都拼接 OCR 段（豆包同时发图）。
        val ocr = "\u200C\u2062"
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
    fun dualKey_providerBidiIsolateSuffixFallsBackDeepSeek() {
        // provider "豆包<U+2066>" / "豆包<U+2069>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //（与 V944 高棉固有元音符后缀互补）。
        for (provider in listOf("豆包\u2066", "豆包\u2069")) {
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
    fun dualKey_doubaoUnitSeparatorBase64DegradesReplacementCharSends() {
        // 豆包 base64 只有 U+001F（空白）：退化为纯文字、不发图；
        // base64 只有替换字符 U+FFFD（非空白）：只判空白不验编码，
        // 原样拼进 image_url 发出；DeepSeek 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u001F")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\uFFFD")
        assertTrue(filler.contains("data:image/jpeg;base64,\uFFFD"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\uFFFD")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\uFFFD"))
    }

    @Test
    fun dualKey_modelBidiEmbeddingOverridePreservedBothProvidersNoAuth() {
        // model 名含双向嵌入符 U+202A 与覆盖符 U+202E：只是普通
        // model 字段原样发出，两路请求体均不含 Authorization/Bearer
        //（Key 只走请求头）。
        val model = "ep-mock-945\u202A\u202Ex"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "题干。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-945"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrSpecialsFff0Fff8PreservedBothBodies() {
        // OCR 含特殊符 U+FFF0 与 U+FFF8：非空白、不清洗，两路
        // 请求体原样保留并拼接 OCR 段。
        val ocr = "题干\uFFF0\uFFF8求解。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-945", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\uFFF0'))
            assertTrue(body.contains('\uFFF8'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoInterlinearSeparatorBase64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带行间注释分隔符 U+FFFA（不可见）：非空白，
        // 只判空白不验编码，原样拼进 image_url 发出；
        // DeepSeek 不含该符、不发图。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "QUJD\uFFFA")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\uFFFA"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\uFFFA")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\uFFFA"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_languageTagWithZeroWidthNonJoinerParsesComplete() {
        // 围栏语言标签写成 json<U+200C>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断（与 V944 语言标签带 U+001C 互补）。
        val text = "```json\u200C\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingDoubleCloseBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前有两个右方括号：逐个 "{" 尝试仍抠出完整
        // 对象、解析完整；文本以 "]" 开头，不判截断
        //（与既有对象前单个左方括号/右花括号互补）。
        val complete = completeJson("化学")
        val text = "]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_pipeSeparatorsBalancedFallback() {
        // 键值之间用竖线分隔（{"conclusion"|"c"}）：花括号平衡、
        // 抠不出合法对象，不判截断，原文单步兜底
        //（与既有箭头/等号/分号分隔互补）。
        val text = """{"conclusion"|"c","subject"|"数学"}"""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_incompleteSurrogateEscapeInsideStringIsTruncated() {
        // 文本在字符串内以未写完的代理对转义 \uD83 结尾：左花括号
        // 多于右花括号且抠不出合法对象，判截断，原文单步兜底不丢
        // 内容（与 V944 未写完 \u12 转义互补）。
        val text = "{\"conclusion\":\"a\\uD83"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_duplicateContentKeyLastWinsComplete() {
        // 信封重复 content 键：前值是普通文本、后值是完整七段 JSON，
        // 后值覆盖前值，提取与解析都以后值为准
        //（与既有重复 choices/message 键互补）。
        val complete = completeJson("英语")
        val escaped = complete.replace("\\", "\\\\").replace("\"", "\\\"")
        val body = """{"choices":[{"message":{"content":"first",""" +
            """"content":"$escaped"}}]}"""
        val extracted = PhotoSolveProtocol.extractModelContent(body)
        assertEquals(complete, extracted)
        assertFalse(PhotoSolveProtocol.isTruncatedJson(extracted!!))
        val r = PhotoSolveProtocol.parseResult(extracted)
        assertTrue(r.isComplete())
        assertEquals("英语", r.subject)
    }

    @Test
    fun envelope_firstChoiceArrayAndNumberReturnNull() {
        // 首个 choice 为数组 / 为数字：取 message 失败，提取返回
        // null，不闪退（与 V944 首个 choice 为 null/字符串互补）。
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[[1,2]]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[123]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_contentOnlyZeroWidthNonJoinerPreserved() {
        // content 只有零宽非连接符 U+200C（非空白）：提取原样返回
        // 该符、不判空；解析走原文单步兜底
        //（与既有 content 空串/纯空白返回 null 互补）。
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\u200C"))
        assertEquals("\u200C", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\u200C"), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_stepsUnitSeparatorFilteredZeroWidthNonJoinerKept() {
        // steps 中只有 U+001F 的元素（空白，滤除）与只有零宽非
        // 连接符 U+200C 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\u001F\",\"\u200C\",\"第1步\"]}")
        assertEquals(listOf("\u200C", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_invisibleTimesQuestionKeptUnitSeparatorSubjectMissingOnly() {
        // question 只有不可见乘号 U+2062（非空白）：不算缺失、原样
        // 保留；subject 只有单元分隔符 U+001F（空白）：只缺“学科”。
        val json = "{\"question\":\"\u2062\",\"subject\":\"\u001F\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\u2062", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_bidiIsolateConclusionPreservedComplete() {
        // conclusion 含双向隔离符 U+2066/U+2069：逐字原样保留，
        // 不清洗，七段完整。
        val conclusion = "\u2066答案是 f(1)=2。\u2069"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u2066'))
        assertTrue(r.conclusion.contains('\u2069'))
    }

    @Test
    fun parse_scoreReplacementCharKeptPitfallsSpecialKept() {
        // score_points 中替换字符 U+FFFD 元素保留、U+001F 元素
        // 滤除；pitfalls 中特殊符 U+FFF0 元素保留、U+001F 元素滤除。
        val json = "{\"score_points\":[\"\u001F\",\"\uFFFD\",\"p\"]," +
            "\"pitfalls\":[\"\u001F\",\"\uFFF0\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\uFFFD", "p"), r.scorePoints)
        assertEquals(listOf("\uFFF0", "f"), r.pitfalls)
    }

    @Test
    fun parse_unicodeEscapedScorePointsKeyDecodesComplete() {
        // 键名写成 \u0073core_points：解码后正是精确蛇形键，被
        // 认领，七段完整（与既有 question/subject/conclusion/
        // analysis/pitfalls/solution_steps 转义键互补，补齐七段）。
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":["f"]}"""
            .replace("\"score_points\"", "\"\\u0073core_points\"")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(listOf("p"), r.scorePoints)
    }

    @Test
    fun parse_fiveHundredScorePointsOrderPreservedComplete() {
        // score_points 共 500 条：条数与首尾顺序原样保留，七段完整
        //（与既有 100/1000 条 steps、单条 10000 字互补）。
        val points = (1..500).joinToString(",") { "\"得分点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":[$points],"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(500, r.scorePoints.size)
        assertEquals("得分点1", r.scorePoints.first())
        assertEquals("得分点500", r.scorePoints.last())
    }

    @Test
    fun parse_unknownInvisibleTimesKeyIgnoredComplete() {
        // 未知字段的键名是不可见乘号 U+2062：整体忽略，七段完整
        // 且各段值不受影响（与 V944 未知标签空格键互补）。
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\u2062\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionDeprecatedFormatCharsPreservedComplete() {
        // conclusion 含已弃用格式符 U+206B/U+206E：逐字原样保留，
        // 不清洗，七段完整（与 V944 model 含 U+206A/U+206F 互补）。
        val conclusion = "答案\u206B是\u206E2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u206B'))
        assertTrue(r.conclusion.contains('\u206E'))
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_419And421DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 419 / 421（请求误导）：默认分支状态码与
        // 服务端信息同时保留。
        val e419 = PhotoSolveProtocol.mapHttpError(
            419, """{"error":{"message":"page expired"}}""", "DeepSeek")
        assertTrue(e419.message!!.contains("HTTP 419：page expired"))
        val e421 = PhotoSolveProtocol.mapHttpError(
            421, """{"error":{"message":"misdirected request"}}""", "豆包")
        assertTrue(e421.message!!.contains("HTTP 421：misdirected request"))
        assertNotEquals(e419.message, e421.message)
    }

    @Test
    fun http_422And423DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 422（不可处理内容）/ 423（已锁定）：默认
        // 分支状态码与服务端信息同时保留。
        val e422 = PhotoSolveProtocol.mapHttpError(
            422, """{"error":{"message":"unprocessable content"}}""", "豆包")
        assertTrue(e422.message!!.contains("HTTP 422：unprocessable content"))
        val e423 = PhotoSolveProtocol.mapHttpError(
            423, """{"error":{"message":"locked"}}""", "DeepSeek")
        assertTrue(e423.message!!.contains("HTTP 423：locked"))
        assertNotEquals(e422.message, e423.message)
    }

    @Test
    fun http_424And428DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 424（依赖失败）/ 428（需前置条件）：默认
        // 分支状态码与服务端信息同时保留。
        val e424 = PhotoSolveProtocol.mapHttpError(
            424, """{"error":{"message":"failed dependency"}}""", "DeepSeek")
        assertTrue(e424.message!!.contains("HTTP 424：failed dependency"))
        val e428 = PhotoSolveProtocol.mapHttpError(
            428, """{"error":{"message":"precondition required"}}""", "豆包")
        assertTrue(e428.message!!.contains("HTTP 428：precondition required"))
        assertNotEquals(e424.message, e428.message)
    }

    @Test
    fun http_506And508DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 506（变体协商）/ 508（检测到循环）：默认
        // 分支状态码与服务端信息同时保留。
        val e506 = PhotoSolveProtocol.mapHttpError(
            506, """{"error":{"message":"variant also negotiates"}}""", "豆包")
        assertTrue(e506.message!!.contains("HTTP 506：variant also negotiates"))
        val e508 = PhotoSolveProtocol.mapHttpError(
            508, """{"error":{"message":"loop detected"}}""", "DeepSeek")
        assertTrue(e508.message!!.contains("HTTP 508：loop detected"))
        assertNotEquals(e506.message, e508.message)
    }

    @Test
    fun http_503ZeroWidthNonJoinerOnlyMessageKeptUnitSeparatorFallsBack() {
        // 默认分支 message 只有零宽非连接符 U+200C（非空白）：原样
        // 保留在详情里；只有单元分隔符 U+001F（空白）时回落为只剩
        // 状态码（与 V944 U+115F 保留/U+001E 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u200C\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\u200C"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u001F\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503ErrorAsBooleanAndNullFallBackStatusOnly() {
        // 默认分支 error 是布尔 / null（不是对象）：取 error.message
        // 失败，回落为只剩状态码，body 内容不透传
        //（与 V944 error 为数组/数字互补）。
        val boolError = PhotoSolveProtocol.mapHttpError(
            503, """{"error":true}""", "DeepSeek")
        assertTrue(boolError.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(boolError.message!!.contains("true"))
        val nullError = PhotoSolveProtocol.mapHttpError(
            503, """{"error":null}""", "豆包")
        assertTrue(nullError.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(nullError.message!!.contains("HTTP 503："))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_httpTimeoutTypesPlainMessageAreNetworkNotTimeout() {
        // HttpTimeoutException / HttpConnectTimeoutException 不是
        // InterruptedIOException，message 又不含 timeout/timed out
        // 子串：按网络错误处理，详情原样保留，不判超时（类型名带
        // Timeout 也不触发超时分类，只记录）。
        val http = PhotoSolveProtocol.classifyIOException(
            HttpTimeoutException("mock http deadline exceeded"))
        assertTrue(http.message!!.contains("网络连接失败"))
        assertTrue(http.message!!.contains("mock http deadline exceeded"))
        assertFalse(http.message!!.contains("请求超时"))
        val connect = PhotoSolveProtocol.classifyIOException(
            HttpConnectTimeoutException("mock connect deadline exceeded"))
        assertTrue(connect.message!!.contains("网络连接失败"))
        assertTrue(connect.message!!.contains("mock connect deadline exceeded"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, connect.message)
    }

    @Test
    fun classify_noSuchObjectAndStubNotFoundPlainAreNetwork() {
        // NoSuchObjectException / StubNotFoundException（RMI 类
        // IOException）普通 message：按网络错误处理，详情原样
        // 保留，不判超时。
        val noSuch = PhotoSolveProtocol.classifyIOException(
            NoSuchObjectException("mock no such object"))
        assertTrue(noSuch.message!!.contains("网络连接失败"))
        assertTrue(noSuch.message!!.contains("mock no such object"))
        val stub = PhotoSolveProtocol.classifyIOException(
            StubNotFoundException("mock stub not found"))
        assertTrue(stub.message!!.contains("网络连接失败"))
        assertTrue(stub.message!!.contains("mock stub not found"))
        assertFalse(stub.message!!.contains("请求超时"))
    }

    @Test
    fun classify_connectIoAndUnexpectedPlainAreNetwork() {
        // ConnectIOException / UnexpectedException（RMI 类
        // IOException）普通 message：按网络错误处理，详情原样
        // 保留，不判超时。
        val connectIo = PhotoSolveProtocol.classifyIOException(
            ConnectIOException("mock connect io failure"))
        assertTrue(connectIo.message!!.contains("网络连接失败"))
        assertTrue(connectIo.message!!.contains("mock connect io failure"))
        val unexpected = PhotoSolveProtocol.classifyIOException(
            UnexpectedException("mock unexpected failure"))
        assertTrue(unexpected.message!!.contains("网络连接失败"))
        assertTrue(unexpected.message!!.contains("mock unexpected failure"))
        assertFalse(unexpected.message!!.contains("请求超时"))
    }

    @Test
    fun classify_serverAndAccessPlainAreNetwork() {
        // ServerException / AccessException（RMI 类 IOException）
        // 普通 message：按网络错误处理，详情原样保留，不判超时。
        val server = PhotoSolveProtocol.classifyIOException(
            ServerException("mock server failure"))
        assertTrue(server.message!!.contains("网络连接失败"))
        assertTrue(server.message!!.contains("mock server failure"))
        val access = PhotoSolveProtocol.classifyIOException(
            AccessException("mock access denied"))
        assertTrue(access.message!!.contains("网络连接失败"))
        assertTrue(access.message!!.contains("mock access denied"))
        assertFalse(access.message!!.contains("请求超时"))
    }

    @Test
    fun classify_timeZeroWidthNonJoinerOutAndTimedInvisibleTimesOutNotTimeout() {
        // "time<U+200C>out" 与 "timed<U+2062>out" 都不含 ASCII
        // "timed out"/"timeout" 子串：按网络错误处理，详情原样
        // 保留（与 V944 timed<U+001E>out/time<U+115F>out 互补）。
        val zwnj = PhotoSolveProtocol.classifyIOException(
            IOException("time\u200Cout"))
        assertTrue(zwnj.message!!.contains("网络连接失败"))
        assertTrue(zwnj.message!!.contains("time\u200Cout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, zwnj.message)
        val invisible = PhotoSolveProtocol.classifyIOException(
            IOException("timed\u2062out"))
        assertTrue(invisible.message!!.contains("网络连接失败"))
        assertTrue(invisible.message!!.contains("timed\u2062out"))
        assertFalse(invisible.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_unitSeparatorAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧 U+001F：trim 后命中哨兵，model 两侧同类分隔符
        // 一并 trim 保留 ep 占位，DeepSeek 空 OCR 也直通 mock；
        // 但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-945",
            simulateManualStart(
                "\u001FTEST-MOCK\u001F", "\u001Fep-mock-945\u001F",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u001FTEST-MOCK\u001F", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_unitSeparatorOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有两个 U+001F：trim 后为空，先报未配置 Key，
        // 优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u001F\u001F", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_zeroWidthNonJoinerAroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧零宽非连接符 U+200C：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\u200CTEST-MOCK\u200C", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\u200CTEST-MOCK\u200C", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_zeroWidthNonJoinerOnlyOcrProceedsUnitSeparatorOcrGated() {
        // OCR 只有零宽非连接符 U+200C（非空白）：DeepSeek 放行；
        // OCR 只有单元分隔符 U+001F（空白）：DeepSeek 被 OCR 门
        // 拦下，豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-945", "", true, "\u200C", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-945", "", true, "\u001F", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-945",
            simulateManualStart("sk-mock-945", "ep-mock-945", true, "\u001F", "豆包"))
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
    fun dihedral_unknownInvisibleTimesKeyIgnoredExactConclusion() {
        // 未知字段键名为不可见乘号 U+2062：整体忽略，七段完整，
        // 结论精确字符串含“二面角钝角、正切 −√6/3”
        //（减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(extraPart = ",\"\u2062\":\"x\"")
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
    fun dihedral_unitSeparatorBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有 U+001F 的元素、pitfalls 含只有
        // U+001F 的元素：空白元素滤除后仍为 5 步 / 2 条、顺序不变，
        // 七段完整，结论精确字符串含“二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\u001F\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\u001F\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_unicodeEscapedScorePointsKeyDecodesExactConclusion() {
        // score_points 键名写成 \u0073core_points：解码后被认领，
        // 七段完整，结论精确字符串仍为“二面角钝角、正切 −√6/3。”
        //（减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(
            scorePart =
                """"score_points":["得分点1：找对平面角（2 分）","得分点2：算出 AE=√6/2（2 分）","得分点3：判断钝角取负（3 分）"]"""
                    .replace("\"score_points\"", "\"\\u0073core_points\""))
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(3, r.scorePoints.size)
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
