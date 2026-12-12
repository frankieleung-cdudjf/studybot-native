// StudyBot v9.44 Lane C — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.43 主线 963 个 JVM 用例，本文件新增 40 个，合计 1003 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-944、ep-mock-944），不含任何真实 Key；
// 生产代码 0 改动。写前已通读现有全部测试文件（963 个用例名）逐条去重，
// 新文件 40 个用例名与既有零重名（机器核对 comm 交集为空）。
// 候选去重替换清单（候选重复/不可行 → 备选顶上）：
//  ① U+2000–U+200A、U+1680/U+205F/U+3000/U+00A0/U+202F OCR 空白（既有）
//     → 文件/组/记录分隔符 U+001C/U+001D/U+001E 空白，及韩文初声/中声
//       填充符 U+115F/U+1160 非空白对照；
//  ② provider BOM 前缀/零宽/词连接符/NEL/韩文填充符后缀回落（既有）
//     → provider 高棉固有元音符 U+17B4/U+17B5 后缀回落；
//  ③ base64 中文占位/URL-safe/双重前缀/引号反斜杠/纯空白退化（既有）
//     → base64 纯 U+001C 分隔符退化、对象替换符 U+FFFC 与标签空格
//       U+E0020（代理对）照发原样；
//  ④ 双层围栏/双层数组包裹/完整对象前后多右花括号（既有）
//     → 围栏语言标签带 U+001C、完整对象前只有一个左方括号；
//  ⑤ choices 非数组/message 为字符串/content 布尔数字空值（既有）
//     → content 为图文数组分片、重复 message 键、首个 choice 为
//       null/字符串；
//  ⑥ 301/302/304/307/308/405/409/410/413/415/425/426/431/444/451/
//     499/501/505/507/511/520/599 默认分支（既有）
//     → 406/407/408/411/412/414/416/417 默认分支；
//  ⑦ message 为对象/顶层字符串数字 body/布尔 message 透传（既有）
//     → error 为数组/数字时回落只剩状态码；
//  ⑧ OptionalDataException 分类（候选）→ 其构造器为 package-private，
//     探针编译证实根本构造不出来，已换 IIOException/RemoteException
//     与 Marshal/Unmarshal 顶上；
//  ⑨ 立体几何重复 steps/conclusion/subject/analysis/score/pitfalls
//     键（既有）→ 重复 question 键后值胜出、结论减号写成 \u2212
//     转义解码后精确；
//  ⑩ 盲文/窄空格/U+2004/U+2008 与 U+3164 守卫组合（既有）
//     → U+001C/U+001D/U+001E 空白与 U+115F 非空白守卫组合。
// 空白口径注：kotlinc 探针实测 Kotlin Char.isWhitespace 下
// U+001C/U+001D/U+001E/U+001F（文件/组/记录/单元分隔符）算空白且
// trim 去除；U+115F/U+1160（韩文初声/中声填充符）、U+17B4/U+17B5
// （高棉固有元音符）、U+FFFC（对象替换符）、U+FFF9/U+FFFB（行间
// 注释锚/终止符）、U+034F（组合字素连接符）、U+2061（函数应用）、
// U+206A/U+206F（已弃用格式符）、U+2024（一 dot leader）、U+FF65
// （半角片假名中点）与标签空格 U+E0020 均不算空白、trim 不去除；
// 本文件多处以此为边界。注：iOS Foundation whitespacesAndNewlines
// 不含 U+001C–U+001F，双端口径不一致（只记录，见 docs）。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.io.UnsupportedEncodingException
import java.nio.file.AtomicMoveNotSupportedException
import java.nio.file.FileSystemLoopException
import java.nio.file.NotDirectoryException
import java.rmi.MarshalException
import java.rmi.RemoteException
import java.rmi.UnmarshalException
import javax.imageio.IIOException

class PhotoSolveProtocolV944Test {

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
    fun dualKey_fileGroupRecordSeparatorOcrBlankBothProviders() {
        // 文件/组/记录分隔符 U+001C/U+001D/U+001E 在 Kotlin 下算空白：
        // 两路都不拼接 OCR 段，豆包仍发图
        //（与既有 U+2000–U+200A、U+1680 等空格类互补）。
        val ocr = "\u001C\u001D\u001E"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_choseongJungseongFillerOcrAppendedBothProviders() {
        // OCR 只有韩文初声填充符 U+115F + 中声填充符 U+1160：渲染为
        // 空位但不算空白，视为有题干，两路都拼接 OCR 段（豆包同时发图）。
        val ocr = "\u115F\u1160"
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
    fun dualKey_providerKhmerInherentSuffixFallsBackDeepSeek() {
        // provider "豆包<U+17B4>" / "豆包<U+17B5>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //（与既有 BOM/零宽/词连接符/NEL/韩文填充符后缀互补）。
        for (provider in listOf("豆包\u17B4", "豆包\u17B5")) {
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
    fun dualKey_doubaoSeparatorBase64DegradesObjectReplacementSends() {
        // 豆包 base64 只有 U+001C/U+001D（空白）：退化为纯文字、不发图；
        // base64 只有对象替换符 U+FFFC（非空白）：只判空白不验编码，
        // 原样拼进 image_url 发出；DeepSeek 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u001C\u001D")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\uFFFC")
        assertTrue(filler.contains("data:image/jpeg;base64,\uFFFC"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\uFFFC")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\uFFFC"))
    }

    @Test
    fun dualKey_modelDeprecatedFormatCharsPreservedBothProvidersNoAuth() {
        // model 名含已弃用格式符 U+206A/U+206F：只是普通 model 字段
        // 原样发出，两路请求体均不含 Authorization/Bearer
        //（Key 只走请求头）。
        val model = "ep-mock-944\u206A\u206Fx"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "题干。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-944"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrOneDotLeaderHalfwidthMiddleDotPreservedBothBodies() {
        // OCR 含 one dot leader U+2024 与半角片假名中点 U+FF65：
        // 非空白、不清洗，两路请求体原样保留并拼接 OCR 段。
        val ocr = "题干\u2024\uFF65求解。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-944", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u2024'))
            assertTrue(body.contains('\uFF65'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoTagSpaceBase64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带标签空格 U+E0020（代理对、不可见）：非空白，
        // 只判空白不验编码，代理对原样拼进 image_url 发出；
        // DeepSeek 不含该串、不发图。
        val tagSpace = "\uDB40\uDC20"
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "QUJD" + tagSpace)
        assertTrue(db.contains("data:image/jpeg;base64,QUJD" + tagSpace))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD" + tagSpace)
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains(tagSpace))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_languageTagWithFileSeparatorParsesComplete() {
        // 围栏语言标签写成 json<U+001C>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断
        //（与 V943 语言标签带 U+3164 互补）。
        val text = "```json\u001C\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingOpenBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前只有一个左方括号（数组没写完）：逐个 "{"
        // 尝试仍抠出完整对象、解析完整；文本以 "[" 开头，不判截断
        //（与既有单/双层数组包裹、对象前多右花括号互补）。
        val complete = completeJson("化学")
        val text = "[" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_arrowSeparatorsBalancedFallback() {
        // 键值之间用箭头分隔（{"conclusion"=>"c"}）：花括号平衡、
        // 抠不出合法对象，不判截断，原文单步兜底
        //（与既有分号/等号分隔、单引号平衡兜底互补）。
        val text = """{"conclusion"=>"c","subject"=>"数学"}"""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_incompleteUnicodeEscapeInsideStringIsTruncated() {
        // 文本在字符串内以未写完的 \u12 转义结尾：左花括号多于右
        // 花括号且抠不出合法对象，判截断，原文单步兜底不丢内容
        //（与 V943 字符串内单个反斜杠结尾互补）。
        val text = "{\"conclusion\":\"a\\u12"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_contentAsArrayOfPartsReturnsNull() {
        // content 是图文数组分片（[{"type":"text","text":...}]，
        // 视觉接口的请求侧形状）：提取只认字符串 content，返回 null，
        // 不把分片文本拼出来（与既有 content 布尔/数字/null 互补）。
        val complete = completeJson()
        val escaped = complete.replace("\\", "\\\\").replace("\"", "\\\"")
        val body = """{"choices":[{"message":{"content":""" +
            """[{"type":"text","text":"$escaped"}]}}]}"""
        assertNull(PhotoSolveProtocol.extractModelContent(body))
    }

    @Test
    fun envelope_duplicateMessageKeyLastWinsComplete() {
        // 信封重复 message 键：前值 content 是普通文本、后值是完整
        // 七段 JSON，后值覆盖前值，提取与解析都以后值为准
        //（与 V943 重复 choices 键互补）。
        val complete = completeJson("英语")
        val escaped = complete.replace("\\", "\\\\").replace("\"", "\\\"")
        val body = """{"choices":[{"message":{"content":"first"},""" +
            """"message":{"content":"$escaped"}}]}"""
        val extracted = PhotoSolveProtocol.extractModelContent(body)
        assertEquals(complete, extracted)
        assertFalse(PhotoSolveProtocol.isTruncatedJson(extracted!!))
        val r = PhotoSolveProtocol.parseResult(extracted)
        assertTrue(r.isComplete())
        assertEquals("英语", r.subject)
    }

    @Test
    fun envelope_firstChoiceNullAndStringReturnNull() {
        // 首个 choice 为 null / 为字符串：取 message 失败，提取返回
        // null，不闪退（与既有 choices 为空/非数组、message 为字符串
        // 互补）。
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[null]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":["text"]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_stepsSeparatorElementsFilteredChoseongFillerKept() {
        // steps 中只有 U+001C/U+001D 的元素（空白，滤除）与只有韩文
        // 初声填充符 U+115F 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\u001C\",\"\u115F\",\"\u001D\",\"第1步\"]}")
        assertEquals(listOf("\u115F", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_choseongFillerQuestionKeptRecordSeparatorSubjectMissingOnly() {
        // question 只有韩文初声填充符 U+115F（非空白）：不算缺失、
        // 原样保留；subject 只有记录分隔符 U+001E（空白）：只缺
        // “学科”一段。
        val json = "{\"question\":\"\u115F\",\"subject\":\"\u001E\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\u115F", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_graphemeJoinerFunctionApplicationConclusionPreservedComplete() {
        // conclusion 含组合字素连接符 U+034F 与函数应用符 U+2061：
        // 逐字原样保留，不清洗，七段完整。
        val conclusion = "答案\u034F是\u2061f(1)=2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u034F'))
        assertTrue(r.conclusion.contains('\u2061'))
    }

    @Test
    fun parse_scoreObjectReplacementKeptPitfallsInterlinearAnchorKept() {
        // score_points 中对象替换符 U+FFFC 元素保留、U+001E 元素
        // 滤除；pitfalls 中行间注释锚 U+FFF9 元素保留、U+001C
        // 元素滤除。
        val json = "{\"score_points\":[\"\u001E\",\"\uFFFC\",\"p\"]," +
            "\"pitfalls\":[\"\u001C\",\"\uFFF9\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\uFFFC", "p"), r.scorePoints)
        assertEquals(listOf("\uFFF9", "f"), r.pitfalls)
    }

    @Test
    fun parse_unicodeEscapedAnalysisPitfallsKeysDecode() {
        // 键名写成 \u0061nalysis / \u0070itfalls：解码后正是精确
        // 蛇形键，被认领，七段完整
        //（与既有 \u0071uestion / \u0073ubject / \u0063onclusion /
        // solution\u005fsteps 互补）。
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":["f"]}"""
            .replace("\"analysis\"", "\"\\u0061nalysis\"")
            .replace("\"pitfalls\"", "\"\\u0070itfalls\"")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals("a", r.analysis)
        assertEquals(listOf("f"), r.pitfalls)
    }

    @Test
    fun parse_unicodeEscapedMinusRadicalConclusionDecodesExact() {
        // conclusion 写成 \u2212\u221a6/3 转义：解码为减号 U+2212
        // 与根号 U+221A，逐字精确，七段完整，无 ASCII "-√"。
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"正切 \u2212\u221a6/3",""" +
            """"score_points":["p"],"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals("正切 −√6/3", r.conclusion)
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }

    @Test
    fun parse_thousandStepsOrderPreservedComplete() {
        // solution_steps 共 1000 条：条数与首尾顺序原样保留，
        // 七段完整（与既有 100 条顺序、单条 10000 字互补）。
        val steps = (1..1000).joinToString(",") { "\"第${it}步\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":[$steps],"conclusion":"c",""" +
            """"score_points":["p"],"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(1000, r.solutionSteps.size)
        assertEquals("第1步", r.solutionSteps.first())
        assertEquals("第1000步", r.solutionSteps.last())
    }

    @Test
    fun parse_unknownTagSpaceKeyIgnoredComplete() {
        // 未知字段的键名是标签空格 U+E0020（代理对、不可见）：
        // 整体忽略，七段完整且各段值不受影响。
        val tagSpace = "\uDB40\uDC20"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"$tagSpace\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_406And407DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 406（不可接受）/ 407（需代理认证）：默认分支
        // 状态码与服务端信息同时保留。
        val e406 = PhotoSolveProtocol.mapHttpError(
            406, """{"error":{"message":"not acceptable"}}""", "DeepSeek")
        assertTrue(e406.message!!.contains("HTTP 406：not acceptable"))
        val e407 = PhotoSolveProtocol.mapHttpError(
            407, """{"error":{"message":"proxy auth required"}}""", "豆包")
        assertTrue(e407.message!!.contains("HTTP 407：proxy auth required"))
        assertNotEquals(e406.message, e407.message)
    }

    @Test
    fun http_408And411DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 408（服务端请求超时）/ 411（需内容长度）：
        // 默认分支保留状态码与服务端信息；408 也不套用本地“请求
        // 超时（60 秒无响应）”文案，与 IOException 超时分类分开。
        val e408 = PhotoSolveProtocol.mapHttpError(
            408, """{"error":{"message":"request timeout"}}""", "豆包")
        assertTrue(e408.message!!.contains("HTTP 408：request timeout"))
        assertFalse(e408.message!!.contains("请求超时"))
        val e411 = PhotoSolveProtocol.mapHttpError(
            411, """{"error":{"message":"length required"}}""", "DeepSeek")
        assertTrue(e411.message!!.contains("HTTP 411：length required"))
        assertNotEquals(e408.message, e411.message)
    }

    @Test
    fun http_412And414DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 412（前置条件失败）/ 414（URI 过长）：默认
        // 分支状态码与服务端信息同时保留。
        val e412 = PhotoSolveProtocol.mapHttpError(
            412, """{"error":{"message":"precondition failed"}}""", "DeepSeek")
        assertTrue(e412.message!!.contains("HTTP 412：precondition failed"))
        val e414 = PhotoSolveProtocol.mapHttpError(
            414, """{"error":{"message":"uri too long"}}""", "豆包")
        assertTrue(e414.message!!.contains("HTTP 414：uri too long"))
        assertNotEquals(e412.message, e414.message)
    }

    @Test
    fun http_416And417DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 416（范围不可满足）/ 417（期望失败）：默认
        // 分支状态码与服务端信息同时保留。
        val e416 = PhotoSolveProtocol.mapHttpError(
            416, """{"error":{"message":"range not satisfiable"}}""", "豆包")
        assertTrue(e416.message!!.contains("HTTP 416：range not satisfiable"))
        val e417 = PhotoSolveProtocol.mapHttpError(
            417, """{"error":{"message":"expectation failed"}}""", "DeepSeek")
        assertTrue(e417.message!!.contains("HTTP 417：expectation failed"))
        assertNotEquals(e416.message, e417.message)
    }

    @Test
    fun http_503ChoseongFillerOnlyMessageKeptSeparatorFallsBack() {
        // 默认分支 message 只有韩文初声填充符 U+115F（非空白）：
        // 原样保留在详情里；只有记录分隔符 U+001E（空白）时回落为
        // 只剩状态码（与 V943 韩文填充符保留/U+2004 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u115F\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\u115F"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u001E\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503ErrorAsArrayAndNumberFallBackStatusOnly() {
        // 默认分支 error 是数组 / 数字（不是对象）：取 error.message
        // 失败，回落为只剩状态码，body 内容不透传
        //（与既有 error 为字符串、message 为对象、顶层字符串/数字
        // body 互补）。
        val arrayError = PhotoSolveProtocol.mapHttpError(
            503, """{"error":["boom"]}""", "DeepSeek")
        assertTrue(arrayError.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(arrayError.message!!.contains("boom"))
        val numberError = PhotoSolveProtocol.mapHttpError(
            503, """{"error":503}""", "豆包")
        assertTrue(numberError.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(numberError.message!!.contains("HTTP 503："))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_notDirectoryAndFileSystemLoopAreNetworkWithDetail() {
        // NotDirectoryException / FileSystemLoopException（文件系统类
        // IOException）：按网络错误处理，详情保留虚构路径，不判超时
        //（与 V943 NoSuchFile/AccessDenied 互补）。
        val notDir = PhotoSolveProtocol.classifyIOException(
            NotDirectoryException("mock-photo-944.jpg"))
        assertTrue(notDir.message!!.contains("网络连接失败"))
        assertTrue(notDir.message!!.contains("mock-photo-944.jpg"))
        val loop = PhotoSolveProtocol.classifyIOException(
            FileSystemLoopException("mock-loop-944"))
        assertTrue(loop.message!!.contains("网络连接失败"))
        assertTrue(loop.message!!.contains("mock-loop-944"))
        assertFalse(loop.message!!.contains("请求超时"))
    }

    @Test
    fun classify_atomicMoveNotSupportedAndUnsupportedEncodingAreNetwork() {
        // AtomicMoveNotSupportedException（message 为
        // "源 -> 目标: 原因"）/ UnsupportedEncodingException：
        // 按网络错误处理，详情原样保留，不判超时。
        val atomic = PhotoSolveProtocol.classifyIOException(
            AtomicMoveNotSupportedException(
                "mock-a-944.jpg", "mock-b-944.jpg", "mock reason"))
        assertTrue(atomic.message!!.contains("网络连接失败"))
        assertTrue(atomic.message!!.contains("mock-a-944.jpg -> mock-b-944.jpg: mock reason"))
        val encoding = PhotoSolveProtocol.classifyIOException(
            UnsupportedEncodingException("mock-charset-944"))
        assertTrue(encoding.message!!.contains("网络连接失败"))
        assertTrue(encoding.message!!.contains("mock-charset-944"))
        assertFalse(encoding.message!!.contains("请求超时"))
    }

    @Test
    fun classify_iioAndRemotePlainAreNetwork() {
        // IIOException（图片读写类）/ RemoteException 普通 message：
        // 按网络错误处理，详情原样保留，不判超时。
        //（注：OptionalDataException 构造器为 package-private，
        // 根本构造不出来进不了 classifyIOException，已换此二者。）
        val iio = PhotoSolveProtocol.classifyIOException(
            IIOException("mock image read failure"))
        assertTrue(iio.message!!.contains("网络连接失败"))
        assertTrue(iio.message!!.contains("mock image read failure"))
        val remote = PhotoSolveProtocol.classifyIOException(
            RemoteException("mock remote failure"))
        assertTrue(remote.message!!.contains("网络连接失败"))
        assertTrue(remote.message!!.contains("mock remote failure"))
        assertFalse(remote.message!!.contains("请求超时"))
    }

    @Test
    fun classify_marshalAndUnmarshalPlainAreNetwork() {
        // MarshalException / UnmarshalException（RMI 类 IOException）
        // 普通 message：按网络错误处理，详情原样保留，不判超时。
        val marshal = PhotoSolveProtocol.classifyIOException(
            MarshalException("mock marshal failure"))
        assertTrue(marshal.message!!.contains("网络连接失败"))
        assertTrue(marshal.message!!.contains("mock marshal failure"))
        val unmarshal = PhotoSolveProtocol.classifyIOException(
            UnmarshalException("mock unmarshal failure"))
        assertTrue(unmarshal.message!!.contains("网络连接失败"))
        assertTrue(unmarshal.message!!.contains("mock unmarshal failure"))
        assertFalse(unmarshal.message!!.contains("请求超时"))
    }

    @Test
    fun classify_timedRecordSeparatorOutAndTimeChoseongOutNotTimeout() {
        // "timed<U+001E>out" 虽含空白分隔符、"time<U+115F>out" 虽
        // 长得像连写，都不含 ASCII "timed out"/"timeout" 子串：
        // 按网络错误处理，详情原样保留
        //（与 V943 纯中文“连接超时”/timed<U+3164>out 互补）。
        val separator = PhotoSolveProtocol.classifyIOException(
            IOException("timed\u001Eout"))
        assertTrue(separator.message!!.contains("网络连接失败"))
        assertTrue(separator.message!!.contains("timed\u001Eout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, separator.message)
        val filler = PhotoSolveProtocol.classifyIOException(
            IOException("time\u115Fout"))
        assertTrue(filler.message!!.contains("网络连接失败"))
        assertTrue(filler.message!!.contains("time\u115Fout"))
        assertFalse(filler.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_fileRecordSeparatorAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧 U+001C/U+001E：trim 后命中哨兵，model 两侧同类
        // 分隔符一并 trim 保留 ep 占位，DeepSeek 空 OCR 也直通 mock；
        // 但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-944",
            simulateManualStart(
                "\u001CTEST-MOCK\u001E", "\u001Cep-mock-944\u001E",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u001CTEST-MOCK\u001E", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_groupRecordSeparatorOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有 U+001D + U+001E：trim 后为空，先报未配置 Key，
        // 优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u001D\u001E", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_choseongFillerAroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧韩文初声填充符 U+115F：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\u115FTEST-MOCK\u115F", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\u115FTEST-MOCK\u115F", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_choseongFillerOnlyOcrProceedsSeparatorOcrGated() {
        // OCR 只有韩文初声填充符 U+115F（非空白）：DeepSeek 放行；
        // OCR 只有组分隔符 U+001D（空白）：DeepSeek 被 OCR 门拦下，
        // 豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-944", "", true, "\u115F", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-944", "", true, "\u001D", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-944",
            simulateManualStart("sk-mock-944", "ep-mock-944", true, "\u001D", "豆包"))
    }

    // ================= G. 立体几何七段结构（3） =================

    private fun dihedralJson(
        questionPart: String =
            """"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。"""",
        stepsPart: String =
            """"solution_steps":["第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。","第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。","第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。","第4步：二面角为钝角，正切取负。","第5步：故二面角钝角、正切 −√6/3。"]""",
        conclusionPart: String = """"conclusion":"二面角钝角、正切 −√6/3。"""",
        pitfallsPart: String =
            ""","pitfalls":["易错点1：钝角忘取负号","易错点2：平面角找错"]"""
    ): String =
        """{$questionPart,"subject":"数学","analysis":"先找二面角的平面角，再在直角三角形中求正切，并判断钝角取负。",$stepsPart,$conclusionPart,"score_points":["得分点1：找对平面角（2 分）","得分点2：算出 AE=√6/2（2 分）","得分点3：判断钝角取负（3 分）"]$pitfallsPart}"""

    @Test
    fun dihedral_duplicateQuestionKeyLastWinsExactConclusion() {
        // 重复 question 键：前值是错题、后值是正确题干，后值覆盖
        // 前值，七段完整，结论精确字符串含
        // “二面角钝角、正切 −√6/3”（减号 U+2212）。
        val json = dihedralJson(
            questionPart =
                """"question":"求函数最小值。","question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。"""")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertTrue(r.question.contains("直三棱柱"))
        assertFalse(r.question.contains("函数"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }

    @Test
    fun dihedral_separatorBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有 U+001C 的元素、pitfalls 含只有
        // U+001D 的元素：空白元素滤除后仍为 5 步 / 2 条、顺序不变，
        // 七段完整，结论精确字符串含“二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\u001C\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\u001D\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_conclusionUnicodeEscapedMinusDecodesExactConclusion() {
        // conclusion 的减号与根号写成 \u2212\u221a 转义：解码后
        // 结论精确字符串仍为“二面角钝角、正切 −√6/3。”
        //（减号 U+2212），七段完整，无 ASCII "-√"。
        val json = dihedralJson(
            conclusionPart =
                """"conclusion":"二面角钝角、正切 \u2212\u221a6/3。"""")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(5, r.solutionSteps.size)
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
