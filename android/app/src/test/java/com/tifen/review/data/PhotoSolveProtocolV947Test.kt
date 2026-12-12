// StudyBot v9.47 Lane C — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.46 主线 1083 个 JVM 用例，本文件新增 40 个，合计 1123 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-947、ep-mock-947），不含任何真实 Key；
// 生产代码 0 改动。写前已机器提取现有全部测试文件 1083 个用例名（1062 个不重名）
// 逐条去重，并机器扫描既有全部 \uXXXX 码点、mapHttpError 状态码与异常类名，
// 新文件 40 个用例名与既有零重名（机器核对交集为空）。
// 候选去重替换清单（候选重复/不可行 → 备选顶上）：
//  ① 空白槽 U+000C、非空白槽 U+FE0F（V946）→ 空白字符集已穷尽
//     （U+0009–U+000D、U+001C–U+001F、U+0020、U+0085、U+00A0、
//     U+1680、U+2000–U+200A、U+2028/U+2029、U+202F、U+205F、
//     U+3000 既有测试均已出现），本轮空白槽改用 U+2001 单字符
//     （此前仅在 V942 三字符 OCR 组合中出现一次，单字符各槽位
//     均未用过），非空白槽改用文本呈现选择符 U+FE0E；
//  ② OCR 双向隔离符 U+2067/U+2068（V946）→ 蒙古文自由变体
//     选择符后两枚 U+180D/U+180F（与 V946 U+180B/U+180C 互补）；
//  ③ provider 双向嵌入/覆盖符 U+202B/U+202D 后缀（V946）
//     → provider 阿拉伯格式符 U+0600/U+0605 后缀回落；
//  ④ base64 纯 U+000C 退化、U+FE0F 与行间注释终止符 U+FFFB
//     照发（V946）→ base64 纯 U+2001 退化、U+FE0E 与非字符
//     U+FFFE 照发原样；
//  ⑤ model 已弃用格式符 U+206C/U+206D、OCR 特殊符
//     U+FFF1/U+FFF7（V946）→ model 特殊符 U+FFF2/U+FFF3、
//     OCR 叙利亚缩写符 U+070F 与阿拉伯争议符 U+08E2；
//  ⑥ 围栏标签带 U+FE0F、对象前三右方括号、首个 choice 为
//     布尔/message 为 null、message 为数组/数字、content 只有
//     U+FE0F（V946）→ 围栏标签带 U+FE0E、对象前四右方括号、
//     首个 choice 为嵌套数组/message 为布尔、content 只有
//     U+2001 返回 null 且两侧 U+2001 包裹完整对象原样提取、
//     content 只有 U+FE0E；
//  ⑦ 脱字符分隔键值平衡兜底、字符串内未写完低代理转义
//     \uDC6 截断（V946）→ 全角引号/全角冒号分隔平衡兜底、
//     字符串内只写一位十六进制的 \uD 转义截断；
//  ⑧ 420/427/430/432/509/510/521/522 默认分支（V946）及更早
//     各码 → 433/434/440/441/523/524/525/526 默认分支；
//  ⑨ 顶层 body 为布尔/null 回落、503 U+FE0F 保留/U+000C 回落
//     （V946）→ body 尾带垃圾回落/尾带换行照常解析、
//     503 U+FE0E 保留/U+2001 回落；
//  ⑩ V946 八个异常类与 time<U+FE0F>out/timed<U+2067>out 分类
//     → Export/RMI Connect、RMI UnknownHost/ObjectStream
//       子类实例、suppressed 里含 timeout 本体普通、
//       time<U+FE0E>out/timed<U+180D>out、西里尔同形字
//       t<U+0456>meout/tim<U+0435>out；候选全角 timeout
//       （V940 已有）与 cause 里含 timeout（V938/V939 已有）
//       分别被西里尔同形字与 suppressed 顶替；
//  ⑪ 立体几何未知 U+FE0F 键、U+000C 空白元素、只有 U+FE0F 的
//     步骤元素（V946）→ 未知 U+FE0E 键忽略、U+2001 空白元素
//     滤除、只有 U+FE0E 的步骤元素保留；
//  ⑫ U+000C 哨兵 trim 与 U+FE0F 非空白守卫组合（V946）
//     → U+2001 哨兵 trim 与 U+FE0E 非空白守卫组合；
//  ⑬ 250 条 pitfalls（V946）→ 300 条 score_points 条数与顺序。
// 空白口径注：kotlinc 探针实测 Kotlin Char.isWhitespace 下
// U+2001（全角空格 EM QUAD）算空白且 trim 去除；U+FE0E
// （文本呈现选择符）、U+180D/U+180F（蒙古文自由变体选择符）、
// U+FFF2–U+FFF6（特殊符）、U+FFFE/U+FFFF（非字符）、
// U+2065（未分配）、U+0600–U+0605（阿拉伯格式符）、
// U+070F、U+08E2、U+FE00/U+FE01（变体选择符）均不算空白、
// trim 不去除；探针同时证实 U+FFFE/U+FFFF/U+2065/U+0600/
// U+FE0E/U+180D/U+FFF2 在 JSON 字符串内可解析、编码原样
// 输出，Export/RMI Connect/RMI UnknownHost/ObjectStream
// 子类实例均为 IOException 且非 InterruptedIOException、
// 构造器可用。本文件多处以此为边界。
// 注：本轮字符在 iOS Foundation whitespacesAndNewlines 下口径与
// 安卓一致（U+2001 在集合内、其余格式符/非字符不在），本轮无
// 新增双端分歧；既有 U+001C–U+001F 与 NEL 分歧只记录，见 docs。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.io.ObjectStreamException
import java.rmi.ConnectException as RmiConnectException
import java.rmi.UnknownHostException as RmiUnknownHostException
import java.rmi.server.ExportException

class PhotoSolveProtocolV947Test {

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
    fun dualKey_emQuadOcrBlankBothProviders() {
        // OCR 只有全角空格 U+2001（空白）：两路都不拼接 OCR 段，
        // 豆包仍发图（此前该符仅在 V942 三字符 OCR 组合中出现）。
        val ocr = "\u2001"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, "QUJD")
        assertFalse(ds.contains("照片识别出的题干文字"))
        assertFalse(ds.contains("image_url"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_mongolianFvs34OcrAppendedBothProviders() {
        // OCR 只有蒙古文自由变体选择符后两枚 U+180D/U+180F：
        // 不可见但不算空白，视为有题干，两路都拼接 OCR 段
        //（豆包同时发图；与 V946 analysis 中 U+180B/U+180C 互补）。
        val ocr = "\u180D\u180F"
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
    fun dualKey_providerArabicFormatSuffixFallsBackDeepSeek() {
        // provider "豆包<U+0600>" / "豆包<U+0605>" 不是豆包：端点、
        // 默认模型、发图三处回落 DeepSeek
        //（与 V946 双向嵌入/覆盖符后缀互补）。
        for (provider in listOf("豆包\u0600", "豆包\u0605")) {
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
    fun dualKey_doubaoEmQuadBase64DegradesTextPresentationSelectorSends() {
        // 豆包 base64 只有全角空格 U+2001（空白）：退化为纯文字、
        // 不发图；base64 只有文本呈现选择符 U+FE0E（非空白）：
        // 只判空白不验编码，原样拼进 image_url 发出；DeepSeek
        // 同输入永不发图。
        val blank = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\u2001")
        assertFalse(blank.contains("image_url"))
        assertTrue(blank.contains("求解。"))
        val filler = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "\uFE0E")
        assertTrue(filler.contains("data:image/jpeg;base64,\uFE0E"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "\uFE0E")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\uFE0E"))
    }

    @Test
    fun dualKey_modelSpecialsFff2Fff3PreservedBothProvidersNoAuth() {
        // model 名含特殊符 U+FFF2 与 U+FFF3：只是普通 model 字段
        // 原样发出，两路请求体均不含 Authorization/Bearer
        //（Key 只走请求头；与 V946 已弃用格式符 U+206C/U+206D 互补）。
        val model = "ep-mock-947\uFFF2\uFFF3x"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", model, "题干。", "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", model, "题干。", "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("\"model\":\"$model\""))
            assertFalse(body.contains("Authorization"))
            assertFalse(body.contains("Bearer"))
            assertFalse(body.contains("sk-mock-947"))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_ocrSyriacAndArabicDisputedPreservedBothBodies() {
        // OCR 含叙利亚缩写符 U+070F 与阿拉伯争议符 U+08E2：
        // 非空白、不清洗，两路请求体原样保留并拼接 OCR 段。
        val ocr = "题干\u070F\u08E2求解。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-947", ocr, "QUJD")
        for (body in listOf(ds, db)) {
            assertTrue(body.contains("照片识别出的题干文字"))
            assertTrue(body.contains(ocr))
            assertTrue(body.contains('\u070F'))
            assertTrue(body.contains('\u08E2'))
        }
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
    }

    @Test
    fun dualKey_doubaoNoncharacterFffeBase64SendsVerbatimDeepSeekOmits() {
        // 豆包 base64 尾带非字符 U+FFFE（不可见）：非空白，只判
        // 空白不验编码，原样拼进 image_url 发出；DeepSeek 不含
        // 该符、不发图（与 V946 行间注释终止符 U+FFFB 互补）。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "QUJD\uFFFE")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD\uFFFE"))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "QUJD\uFFFE")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("\uFFFE"))
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_languageTagWithTextPresentationSelectorParsesComplete() {
        // 围栏语言标签写成 json<U+FE0E>：抠 JSON 不依赖围栏标签，
        // 照常解析完整七段、不判截断（与 V946 语言标签带 U+FE0F 互补）。
        val text = "```json\uFE0E\n" + completeJson("物理") + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
    }

    @Test
    fun extract_leadingQuadrupleCloseBracketBeforeCompleteExtractsComplete() {
        // 完整七段对象前有四个右方括号：逐个 "{" 尝试仍抠出完整
        // 对象、解析完整；文本以 "]" 开头，不判截断
        //（与 V946 对象前三右方括号互补）。
        val complete = completeJson("化学")
        val text = "]]]]" + complete
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(complete, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
    }

    @Test
    fun truncated_fullWidthQuotesAndColonBalancedFallback() {
        // 键值全用全角引号 U+FF02 与全角冒号 U+FF1A 分隔
        //（{＂conclusion＂：＂c＂}）：花括号平衡、抠不出合法对象，
        // 不判截断，原文单步兜底（与既有箭头/等号/分号/竖线/
        // 脱字符分隔互补）。
        val text = "{\uFF02conclusion\uFF02\uFF1A\uFF02c\uFF02}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun truncated_singleHexDigitUnicodeEscapeInsideStringIsTruncated() {
        // 文本在字符串内以只写一位十六进制的转义 \uD 结尾：左
        // 花括号多于右花括号且抠不出合法对象，判截断，原文单步
        // 兜底不丢内容（与 V944 \u12、V945 \uD83、V946 \uDC6 互补）。
        val text = "{\"conclusion\":\"a\\uD"
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.conclusion)
    }

    @Test
    fun envelope_nestedArrayChoiceAndBooleanMessageReturnNull() {
        // 首个 choice 为嵌套数组 / message 为布尔：取 content
        // 失败，提取返回 null，不闪退（与既有首个 choice 为
        // null/字符串/数组/数字/布尔、message 为
        // null/字符串/数组/数字互补）。
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[[]]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":true}]}"""))
        // 对照：正常信封仍可提取。
        assertEquals("c", PhotoSolveProtocol.parseResult(
            PhotoSolveProtocol.extractModelContent(envelope(completeJson()))!!).conclusion)
    }

    @Test
    fun envelope_contentOnlyEmQuadReturnsNullPaddedCompleteKeptVerbatim() {
        // content 只有全角空格 U+2001（空白）：提取返回 null；
        // content 两侧各带一个 U+2001 包裹完整对象：提取原样
        // 保留两侧空白，解析时 trim 后七段完整。
        assertNull(PhotoSolveProtocol.extractModelContent(envelope("\u2001")))
        val complete = completeJson("生物")
        val extracted = PhotoSolveProtocol.extractModelContent(
            envelope("\u2001" + complete + "\u2001"))
        assertEquals("\u2001" + complete + "\u2001", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
    }

    @Test
    fun envelope_contentOnlyTextPresentationSelectorPreserved() {
        // content 只有文本呈现选择符 U+FE0E（非空白）：提取原样
        // 返回该符、不判空；解析走原文单步兜底
        //（与 V946 content 只有 U+FE0F 互补）。
        val extracted = PhotoSolveProtocol.extractModelContent(envelope("\uFE0E"))
        assertEquals("\uFE0E", extracted)
        val r = PhotoSolveProtocol.parseResult(extracted!!)
        assertEquals(listOf("\uFE0E"), r.solutionSteps)
        assertFalse(r.isComplete())
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_stepsEmQuadFilteredTextPresentationSelectorKept() {
        // steps 中只有全角空格 U+2001 的元素（空白，滤除）与只有
        // 文本呈现选择符 U+FE0E 的元素（非空白，保留），顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\u2001\",\"\uFE0E\",\"第1步\"]}")
        assertEquals(listOf("\uFE0E", "第1步"), r.solutionSteps)
    }

    @Test
    fun parse_mongolianFvs3QuestionKeptEmQuadSubjectMissingOnly() {
        // question 只有蒙古文自由变体选择符 U+180D（非空白）：
        // 不算缺失、原样保留；subject 只有全角空格 U+2001
        //（空白）：只缺“学科”。
        val json = "{\"question\":\"\u180D\",\"subject\":\"\u2001\"," +
            "\"analysis\":\"a\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals("\u180D", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun parse_arabicFormatConclusionPreservedComplete() {
        // conclusion 含阿拉伯格式符 U+0601 与 U+0605：逐字原样
        // 保留，不清洗，七段完整。
        val conclusion = "\u0601答案是 f(1)=2。\u0605"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u0601'))
        assertTrue(r.conclusion.contains('\u0605'))
    }

    @Test
    fun parse_scoreNoncharacterFfffKeptPitfallsSpecialFff4Kept() {
        // score_points 中非字符 U+FFFF 元素保留、U+2001 元素
        // 滤除；pitfalls 中特殊符 U+FFF4 元素保留、U+2001
        // 元素滤除。
        val json = "{\"score_points\":[\"\u2001\",\"\uFFFF\",\"p\"]," +
            "\"pitfalls\":[\"\u2001\",\"\uFFF4\",\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertEquals(listOf("\uFFFF", "p"), r.scorePoints)
        assertEquals(listOf("\uFFF4", "f"), r.pitfalls)
    }

    @Test
    fun parse_threeHundredScorePointsOrderPreservedComplete() {
        // score_points 共 300 条：条数与首尾顺序原样保留，七段
        // 完整（与既有 500 条 score_points、250 条 pitfalls、
        // 100/1000 条 steps 互补）。
        val points = (1..300).joinToString(",") { "\"得分点${it}\"" }
        val json = """{"question":"q","subject":"数学","analysis":"a",""" +
            """"solution_steps":["s"],"conclusion":"c",""" +
            """"score_points":[$points],"pitfalls":["f"]}"""
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(300, r.scorePoints.size)
        assertEquals("得分点1", r.scorePoints.first())
        assertEquals("得分点300", r.scorePoints.last())
    }

    @Test
    fun parse_unknownTextPresentationSelectorKeyIgnoredComplete() {
        // 未知字段的键名是文本呈现选择符 U+FE0E：整体忽略，七段
        // 完整且各段值不受影响（与 V946 未知 U+FE0F 键互补）。
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"],\"\uFE0E\":\"x\"}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun parse_conclusionUnassigned2065PreservedComplete() {
        // conclusion 含未分配码点 U+2065：逐字原样保留，不清洗，
        // 七段完整。
        val conclusion = "答案\u2065是2。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"$conclusion\"," +
            "\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(conclusion, r.conclusion)
        assertTrue(r.conclusion.contains('\u2065'))
    }

    @Test
    fun parse_analysisVariationSelectorFe00Fe01PreservedComplete() {
        // analysis 含变体选择符 U+FE00/U+FE01：逐字原样保留，
        // 不清洗，七段完整。
        val analysis = "先找平面角\uFE00，再求正切\uFE01。"
        val json = "{\"question\":\"q\",\"subject\":\"数学\"," +
            "\"analysis\":\"$analysis\",\"solution_steps\":[\"s\"]," +
            "\"conclusion\":\"c\",\"score_points\":[\"p\"],\"pitfalls\":[\"f\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals(analysis, r.analysis)
        assertTrue(r.analysis.contains('\uFE00'))
        assertTrue(r.analysis.contains('\uFE01'))
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_433And434DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 433 / 434：默认分支状态码与服务端信息
        // 同时保留。
        val e433 = PhotoSolveProtocol.mapHttpError(
            433, """{"error":{"message":"mock status four three three"}}""", "DeepSeek")
        assertTrue(e433.message!!.contains("HTTP 433：mock status four three three"))
        val e434 = PhotoSolveProtocol.mapHttpError(
            434, """{"error":{"message":"mock status four three four"}}""", "豆包")
        assertTrue(e434.message!!.contains("HTTP 434：mock status four three four"))
        assertNotEquals(e433.message, e434.message)
    }

    @Test
    fun http_440And441DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 440（登录超时类）/ 441：默认分支状态码与
        // 服务端信息同时保留。
        val e440 = PhotoSolveProtocol.mapHttpError(
            440, """{"error":{"message":"login timeout"}}""", "豆包")
        assertTrue(e440.message!!.contains("HTTP 440：login timeout"))
        val e441 = PhotoSolveProtocol.mapHttpError(
            441, """{"error":{"message":"mock status four four one"}}""", "DeepSeek")
        assertTrue(e441.message!!.contains("HTTP 441：mock status four four one"))
        assertNotEquals(e440.message, e441.message)
    }

    @Test
    fun http_523And524DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 523（源站不可达）/ 524（源站超时）：默认
        // 分支状态码与服务端信息同时保留。
        val e523 = PhotoSolveProtocol.mapHttpError(
            523, """{"error":{"message":"origin is unreachable"}}""", "DeepSeek")
        assertTrue(e523.message!!.contains("HTTP 523：origin is unreachable"))
        val e524 = PhotoSolveProtocol.mapHttpError(
            524, """{"error":{"message":"a timeout occurred"}}""", "豆包")
        assertTrue(e524.message!!.contains("HTTP 524：a timeout occurred"))
        assertNotEquals(e523.message, e524.message)
    }

    @Test
    fun http_525And526DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 525（SSL 握手失败）/ 526（SSL 证书无效）：
        // 默认分支状态码与服务端信息同时保留。
        val e525 = PhotoSolveProtocol.mapHttpError(
            525, """{"error":{"message":"ssl handshake failed"}}""", "豆包")
        assertTrue(e525.message!!.contains("HTTP 525：ssl handshake failed"))
        val e526 = PhotoSolveProtocol.mapHttpError(
            526, """{"error":{"message":"invalid ssl certificate"}}""", "DeepSeek")
        assertTrue(e526.message!!.contains("HTTP 526：invalid ssl certificate"))
        assertNotEquals(e525.message, e526.message)
    }

    @Test
    fun http_503TextPresentationSelectorOnlyMessageKeptEmQuadFallsBack() {
        // 默认分支 message 只有文本呈现选择符 U+FE0E（非空白）：
        // 原样保留在详情里；只有全角空格 U+2001（空白）时回落为
        // 只剩状态码（与 V946 U+FE0F 保留/U+000C 回落互补）。
        val kept = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\uFE0E\"}}", "豆包")
        assertTrue(kept.message!!.contains("HTTP 503：\uFE0E"))
        val fallback = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"\u2001\"}}", "豆包")
        assertTrue(fallback.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(fallback.message!!.contains("HTTP 503："))
    }

    @Test
    fun http_503TrailingGarbageBodyFallsBackTrailingNewlineBodyParses() {
        // 默认分支 body 是合法 JSON 后尾带垃圾文本：整体解析失败，
        // 回落为只剩状态码、垃圾内容不透传；body 尾带换行则照常
        // 解析、服务端信息保留（与既有顶层非对象 body、error
        // 非对象互补）。
        val garbage = PhotoSolveProtocol.mapHttpError(
            503, """{"error":{"message":"mock trailing"}}garbage""", "DeepSeek")
        assertTrue(garbage.message!!.contains("接口返回异常：HTTP 503。"))
        assertFalse(garbage.message!!.contains("garbage"))
        assertFalse(garbage.message!!.contains("mock trailing"))
        val newline = PhotoSolveProtocol.mapHttpError(
            503, "{\"error\":{\"message\":\"mock trailing\"}}\n", "豆包")
        assertTrue(newline.message!!.contains("HTTP 503：mock trailing"))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_exportAndRmiConnectPlainAreNetwork() {
        // ExportException / RMI ConnectException 普通 message：
        // 按网络错误处理，详情原样保留，不判超时。
        val export = PhotoSolveProtocol.classifyIOException(
            ExportException("mock export failure"))
        assertTrue(export.message!!.contains("网络连接失败"))
        assertTrue(export.message!!.contains("mock export failure"))
        val connect = PhotoSolveProtocol.classifyIOException(
            RmiConnectException("mock rmi connect failure"))
        assertTrue(connect.message!!.contains("网络连接失败"))
        assertTrue(connect.message!!.contains("mock rmi connect failure"))
        assertFalse(connect.message!!.contains("请求超时"))
    }

    @Test
    fun classify_rmiUnknownHostAndObjectStreamSubclassPlainAreNetwork() {
        // RMI UnknownHostException / ObjectStreamException 子类
        // 实例（构造器 protected，经匿名子类构造）普通 message：
        // 按网络错误处理，详情原样保留，不判超时（探针实测）。
        val unknown = PhotoSolveProtocol.classifyIOException(
            RmiUnknownHostException("mock rmi unknown host"))
        assertTrue(unknown.message!!.contains("网络连接失败"))
        assertTrue(unknown.message!!.contains("mock rmi unknown host"))
        val stream = PhotoSolveProtocol.classifyIOException(
            object : ObjectStreamException("mock object stream failure") {})
        assertTrue(stream.message!!.contains("网络连接失败"))
        assertTrue(stream.message!!.contains("mock object stream failure"))
        assertFalse(stream.message!!.contains("请求超时"))
    }

    @Test
    fun classify_suppressedTimeoutButPlainMessageStaysNetwork() {
        // 本体 message 普通、suppressed 异常里才有 timeout：分类
        // 只看本体 message 与类型，按网络错误处理，详情保留本体
        // message（与 V938/V939 cause 里含 timeout 互补）。
        val e = IOException("mock plain failure")
        e.addSuppressed(IOException("timeout"))
        val classified = PhotoSolveProtocol.classifyIOException(e)
        assertTrue(classified.message!!.contains("网络连接失败"))
        assertTrue(classified.message!!.contains("mock plain failure"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, classified.message)
    }

    @Test
    fun classify_timeTextPresentationSelectorOutAndTimedMongolianFvs3OutNotTimeout() {
        // "time<U+FE0E>out" 与 "timed<U+180D>out" 都不含 ASCII
        // "timed out"/"timeout" 子串：按网络错误处理，详情原样
        // 保留（与 V946 time<U+FE0F>out/timed<U+2067>out 互补）。
        val vs = PhotoSolveProtocol.classifyIOException(
            IOException("time\uFE0Eout"))
        assertTrue(vs.message!!.contains("网络连接失败"))
        assertTrue(vs.message!!.contains("time\uFE0Eout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, vs.message)
        val fvs = PhotoSolveProtocol.classifyIOException(
            IOException("timed\u180Dout"))
        assertTrue(fvs.message!!.contains("网络连接失败"))
        assertTrue(fvs.message!!.contains("timed\u180Dout"))
        assertFalse(fvs.message!!.contains("请求超时"))
    }

    @Test
    fun classify_cyrillicHomoglyphTimeoutIsNetworkNotTimeout() {
        // 西里尔同形字拼成的 "t<U+0456>meout" 与
        // "tim<U+0435>out" 不含 ASCII "timeout" 子串：按网络
        // 错误处理，详情原样保留（与 V940 全角 timeout 互补）。
        val dotted = PhotoSolveProtocol.classifyIOException(
            IOException("t\u0456meout"))
        assertTrue(dotted.message!!.contains("网络连接失败"))
        assertTrue(dotted.message!!.contains("t\u0456meout"))
        assertNotEquals(PhotoSolveProtocol.timeoutError().message, dotted.message)
        val ie = PhotoSolveProtocol.classifyIOException(
            IOException("tim\u0435out"))
        assertTrue(ie.message!!.contains("网络连接失败"))
        assertTrue(ie.message!!.contains("tim\u0435out"))
        assertFalse(ie.message!!.contains("请求超时"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_emQuadAroundSentinelTrimmedToMockBadBitmapFirst() {
        // 哨兵两侧全角空格 U+2001：trim 后命中哨兵，model 两侧
        // 同类全角空格一并 trim 保留 ep 占位，DeepSeek 空 OCR 也
        // 直通 mock；但坏图仍优先于哨兵报错。
        assertEquals("mock:ep-mock-947",
            simulateManualStart(
                "\u2001TEST-MOCK\u2001", "\u2001ep-mock-947\u2001",
                true, "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("\u2001TEST-MOCK\u2001", "", false, "", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_emQuadOnlyKeyIsNoKeyBeatsBadBitmap() {
        // Key 只有两个全角空格 U+2001：trim 后为空，先报未配置
        // Key，优先于坏图报错（两家 provider 一致）。
        for (provider in listOf("DeepSeek", "豆包")) {
            assertTrue(expectError {
                simulateManualStart("\u2001\u2001", "", false, "", provider)
            }.contains("尚未配置 API Key"))
        }
    }

    @Test
    fun manualStart_textPresentationSelectorAroundSentinelIsNotMockOcrGateApplies() {
        // 哨兵两侧文本呈现选择符 U+FE0E：trim 不去除、不是哨兵，
        // DeepSeek 空 OCR 被 OCR 门拦下，豆包按普通 Key 放行看图；
        // 精确哨兵仍直通 mock。
        assertTrue(expectError {
            simulateManualStart("\uFE0ETEST-MOCK\uFE0E", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("\uFE0ETEST-MOCK\uFE0E", "", true, "", "豆包"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }

    @Test
    fun manualStart_textPresentationSelectorOnlyOcrProceedsEmQuadOcrGated() {
        // OCR 只有文本呈现选择符 U+FE0E（非空白）：DeepSeek 放行；
        // OCR 只有全角空格 U+2001（空白）：DeepSeek 被 OCR 门
        // 拦下，豆包照常放行看图。
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-947", "", true, "\uFE0E", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("sk-mock-947", "", true, "\u2001", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:ep-mock-947",
            simulateManualStart("sk-mock-947", "ep-mock-947", true, "\u2001", "豆包"))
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
    fun dihedral_unknownTextPresentationSelectorKeyIgnoredExactConclusion() {
        // 未知字段键名为文本呈现选择符 U+FE0E：整体忽略，七段
        // 完整，结论精确字符串含“二面角钝角、正切 −√6/3”
        //（减号 U+2212），无 ASCII "-√"。
        val json = dihedralJson(extraPart = ",\"\uFE0E\":\"x\"")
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
    fun dihedral_emQuadBlankElementsFilteredExactConclusion() {
        // solution_steps 含只有全角空格 U+2001 的元素、pitfalls
        // 含只有全角空格的元素：空白元素滤除后仍为 5 步 / 2 条、
        // 顺序不变，七段完整，结论精确字符串含
        // “二面角钝角、正切 −√6/3”。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\u2001\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]",
            pitfallsPart =
                ",\"pitfalls\":[\"\u2001\",\"易错点1：钝角忘取负号\",\"易错点2：平面角找错\"]")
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
    fun dihedral_textPresentationSelectorStepElementKeptExactConclusion() {
        // solution_steps 含只有文本呈现选择符 U+FE0E 的元素
        //（非空白）：该元素保留、共 6 步，七段完整，结论精确
        // 字符串仍为“二面角钝角、正切 −√6/3。”（减号 U+2212），
        // 无 ASCII "-√"。
        val json = dihedralJson(
            stepsPart =
                "\"solution_steps\":[\"\uFE0E\",\"第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。\",\"第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。\",\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\",\"第4步：二面角为钝角，正切取负。\",\"第5步：故二面角钝角、正切 −√6/3。\"]")
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(6, r.solutionSteps.size)
        assertEquals("\uFE0E", r.solutionSteps[0])
        assertTrue(r.solutionSteps[1].contains("中点 E"))
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
