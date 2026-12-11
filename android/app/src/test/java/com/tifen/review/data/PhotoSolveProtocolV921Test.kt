// StudyBot v9.21 Lane D — 拍照解题模拟 Key 自测继续覆盖（JVM，不联网、不用真实 Key）。
//
// 在 v9.20（414 个）基础上新增 45 个用例，全部针对 origin/main（466513e）编写，
// 只加测试与文档，不改生产代码。覆盖 v9.20 及之前未触及的组合与边界：
// ① 双 Key 请求构造：豆包空串图片退化纯文字、ep- 接入点 ID + 图片、OCR 制表符原样保留、
//    OCR 含 emoji 往返、模型名两端空格原样透传、豆包纯空白 OCR + 图片时只有固定提示句；
// ② 截断/围栏边界：前导空白 + 完整 JSON 不判截断、三层嵌套未闭合判截断、
//    字符串值内未闭合花括号（括号平衡）不判截断、数组未闭合判截断、
//    首对象截断后对象完整可抠出不判截断、完整首对象屏蔽后半截断不判截断；
// ③ parseResult 类型宽容（与 v9.21 Lane A 的 iOS 对齐修复一致：纯空白元素滤除）：
//    得分点/步骤纯空白数组滤空、易错点空白与有效混杂只留有效、步骤单个纯空白字符串滤空、
//    三个列表全纯空白时缺失按固定顺序、subject 布尔型置空、有效元素两端空格原样保留、
//    得分点单个纯空白字符串滤空；
// ④ mapHttpError 默认分支与 HTTP 错误组合（与 v9.21 Lane A 的 iOS 对齐修复一致：
//    数字/布尔型 error.message 透传字面量）：500 + 数字 0 / 负数 / 浮点 / 布尔 false、
//    error 本身为字符串回落只剩状态码、豆包 404 → DeepSeek 404 → 200 成功、
//    200 但 content 为空串走空响应；
// ⑤ classifyIOException 边界：大小写混合 TiMeOuT、"timed out." 句尾带句号、
//    TimeoutException 字样、IOException 无 message（null）回落未知网络错误、
//    InterruptedIOException 含超时词仍走类型分支、"timed-out" 连字符不断言超时；
// ⑥ 手动开始守卫顺序：哨兵前导制表符被 trim、哨兵先于纯空白 OCR 门、
//    纯空格 Key 先于豆包 OCR 门、非哨兵 Key 两端空格正常放行、哨兵加后缀不是哨兵；
// ⑦ 立体几何七段结构（结论精确字符串：二面角钝角、正切 −√6/3，U+2212）：
//    只缺思路分析、只缺得分点、只缺结论、分析提及钝角与取负、豆包信封全链路结论精确、
//    易错点 2 精确字符串、得分点 1 精确字符串。
// 假 Key 说明：本文件只用 "TEST-MOCK" 哨兵常量名义与 "sk-mock-key" 虚构占位
// 字符串（带 mock 标记）及模拟服务端 body 字符串，不含任何真实 Key；
// 不联网、不索要真实 Key。18 道三电荷题、v8.3 文件、语文均未动。

package com.tifen.review.data

import java.io.IOException
import java.io.InterruptedIOException
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV921Test {

    // ---------- 本地模拟器（与 v9.20 同款复刻，不含 Android 类，不联网） ----------
    private fun simulateServiceResponse(provider: String, status: Int, body: String): PhotoSolveResult {
        if (status !in 200..299) throw PhotoSolveProtocol.mapHttpError(status, body, provider)
        val content = PhotoSolveProtocol.extractModelContent(body)
            ?: throw PhotoSolveProtocol.badResponseError("返回内容为空或格式异常")
        if (PhotoSolveProtocol.isTruncatedJson(content)) {
            throw PhotoSolveProtocol.badResponseError("返回内容不完整（JSON 被截断）")
        }
        val result = PhotoSolveProtocol.parseResult(content)
        if (result.isEmpty()) throw PhotoSolveProtocol.badResponseError("返回内容为空或格式异常")
        return result
    }

    private fun envelopeWith(contentJson: String): String {
        val escaped = contentJson
            .replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n")
        return """{"id":"chatcmpl-mock","choices":[{"index":0,"message":
            {"role":"assistant","content":"$escaped"},"finish_reason":"stop"}]}"""
    }

    private fun simulateSolveGuards(apiKey: String, ocrText: String, provider: String): String {
        val key = apiKey.trim()
        if (key.isEmpty()) throw PhotoSolveProtocol.noApiKeyError()
        if (key == PhotoSolveProtocol.MOCK_SENTINEL_KEY) return "mock"
        if (provider != "豆包" && ocrText.isBlank()) throw PhotoSolveProtocol.ocrEmptyError()
        return "proceed"
    }

    private fun expectErrorMessage(block: () -> Unit): String {
        try {
            block()
        } catch (e: PhotoSolveException) {
            return e.message ?: ""
        }
        throw AssertionError("预期抛出 PhotoSolveException，但未抛出")
    }

    private fun parseRequest(provider: String, model: String, ocr: String, image: String?) =
        Json.parseToJsonElement(
            PhotoSolveProtocol.buildRequestJson(provider, model, ocr, image)
        ).jsonObject

    private fun dihedralMockResponseJson(): String = """
    {"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。",
    "subject":"数学",
    "analysis":"二面角问题：先找二面角的平面角（作垂线+连线），再在直角三角形中求正切；注意判断钝角，符号取负。",
    "solution_steps":["第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。",
    "第2步：由三垂线定理，∠A1EA 即为二面角 A1-BD-C1 的平面角。",
    "第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。",
    "第4步：由图可知二面角 A1-BD-C1 为钝角，故其正切值取负。"],
    "conclusion":"二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。",
    "score_points":["得分点1：找对平面角 ∠A1EA（2 分）","得分点2：算出 tan∠A1EA=√6/3（2 分）","得分点3：判断钝角取负，得 −√6/3（2 分）"],
    "pitfalls":["易错点1：平面角找错，误把线面角当二面角","易错点2：钝角忘取负号，写成 √6/3"]}
    """.trimIndent()

    // 二面角 JSON 变体：程序化删字段（不用字符串 replace，避免排版换行导致替换落空，见 v9.18 §5）
    private fun dihedralJsonWithout(vararg keys: String): String {
        val map = Json.parseToJsonElement(dihedralMockResponseJson()).jsonObject.toMutableMap()
        for (key in keys) map.remove(key)
        return Json.encodeToString(JsonObject.serializer(), JsonObject(map))
    }

    // ---------- A. 双 Key 请求构造 ----------

    @Test
    fun request_doubaoEmptyStringImageDegradesToText() {
        // 豆包图片 base64 为空串 ""：isNullOrBlank 为真，退化为纯文字消息，
        // 不得拼出 "data:image/jpeg;base64," 空 image_url
        // （与 v9.17 纯空白 base64、v9.20 null 图相对照：本用例锁定空串同一分支）
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "题干", "")
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonPrimitive.content
        assertTrue(content.contains("题干"))
        assertFalse(content.contains("data:image"))
    }

    @Test
    fun request_doubaoEpModelIdWithImageKeepsEpAndImage() {
        // 豆包 model 为方舟接入点 ID（ep-…）且有图：模型名原样保留 ep- 前缀，
        // image_url 同时存在（接入点 ID 不改变图文混合结构）
        val req = parseRequest("豆包", "ep-20261212-abc123", "题干", "QUJD")
        assertEquals("ep-20261212-abc123", req["model"]!!.jsonPrimitive.content)
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonArray
        assertEquals("image_url", content[0].jsonObject["type"]!!.jsonPrimitive.content)
        assertEquals(
            "data:image/jpeg;base64,QUJD",
            content[0].jsonObject["image_url"]!!.jsonObject["url"]!!.jsonPrimitive.content
        )
    }

    @Test
    fun request_deepSeekOcrWithTabsPreservedVerbatim() {
        // OCR 含制表符与换行：DeepSeek 内容里 OCR 原文一字不差（含 \t 与 \n），
        // 不做空白归一化或压缩
        val ocr = "第1题\t求值\n\t第2行"
        val req = parseRequest("DeepSeek", "deepseek-chat", ocr, null)
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonPrimitive.content
        assertTrue(content.contains("照片识别出的题干文字：\n第1题\t求值\n\t第2行"))
    }

    @Test
    fun request_doubaoOcrWithEmojiRoundTrip() {
        // 豆包 OCR 含 emoji：JSON 编码/解码往返后 text 部分原样保留，
        // 不得被转义残留、截断或替换为问号
        val ocr = "求 f(x) 😀 的值"
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", ocr, "QUJD")
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonArray
        val text = content[1].jsonObject["text"]!!.jsonPrimitive.content
        assertTrue(text.contains(ocr))
        assertFalse(text.contains("?"))
    }

    @Test
    fun request_deepSeekModelNameWithSpacesPreservedVerbatim() {
        // 模型名两端带空格：buildRequestJson 不做 trim，原样透传
        // （trim 是 Service 层调用前的职责，协议层不得擅自改模型名）
        val req = parseRequest("DeepSeek", " deepseek-chat ", "题干", null)
        assertEquals(" deepseek-chat ", req["model"]!!.jsonPrimitive.content)
    }

    @Test
    fun request_doubaoWhitespaceOcrWithImageTextIsFixedPromptOnly() {
        // 豆包 OCR 纯空白 + 有图：isNotBlank 为假，不拼 OCR 段，text 恰好等于固定提示句
        // （与 v9.19 DeepSeek 路纯空白 OCR 相对照：本用例锁定豆包图文路的同一分支）
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "   \n  ", "QUJD")
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonArray
        val text = content[1].jsonObject["text"]!!.jsonPrimitive.content
        assertEquals("请解答下面这道题，按要求只输出 JSON。", text)
        assertFalse(text.contains("照片识别出"))
    }

    // ---------- B. 截断 / 围栏边界 ----------

    @Test
    fun truncated_leadingWhitespaceBeforeValidJsonIsFalse() {
        // 前导空白 + 完整 JSON：trim 后以 "{" 开头且能抠出合法对象，不判截断
        // （与 v9.17 前导空白 + 截断 JSON 判截断相对照：完整时前导空白无影响）
        val text = "  \n {\"question\":\"题干\",\"subject\":\"数学\"}"
        assertEquals("""{"question":"题干","subject":"数学"}""",
            PhotoSolveProtocol.extractJsonObject(text))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
    }

    @Test
    fun truncated_deeplyNestedThreeLevelsUnclosedIsTrue() {
        // 三层嵌套全部未闭合：左 3 右 0，extract 抠不出（无 "}"），判截断
        val text = """{"a":{"b":{"c":"x""""
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertNull(PhotoSolveProtocol.extractJsonObject(text))
    }

    @Test
    fun truncated_unclosedStringValueWithBalancedBracesIsFalse() {
        // 字符串值未闭合但花括号平衡（左 1 右 1）：非法 JSON 但括号数相等，
        // 不判截断，走原文兜底（与 v9.10 "{不是 JSON：}" 平衡非法同一规则，
        // 本用例锁定"值内缺引号"这一非法形态）
        val text = """{"question":"题干}"""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertNull(PhotoSolveProtocol.extractJsonObject(text))
        assertEquals(listOf(text), PhotoSolveProtocol.parseResult(text).solutionSteps)
    }

    @Test
    fun truncated_arrayValueUnclosedIsTrue() {
        // 数组值未闭合：左 1 右 0，extract 抠不出（无 "}"），判截断
        val text = """{"solution_steps":["第1步"""
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertNull(PhotoSolveProtocol.extractJsonObject(text))
    }

    @Test
    fun truncated_secondObjectCompleteAfterTruncatedFirstIsFalse() {
        // 首对象截断、后对象完整：extract 从第二个 "{" 起抠出完整对象，
        // 判定不截断（逐个 "{" 尝试的收益：后半段结构化内容不丢）
        val text = """{"question":"题干","subject":"数学", {"question":"题干2","subject":"数学"}"""
        assertEquals("""{"question":"题干2","subject":"数学"}""",
            PhotoSolveProtocol.extractJsonObject(text))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals("题干2", PhotoSolveProtocol.parseResult(text).question)
    }

    @Test
    fun truncated_completeFirstObjectShieldsTruncatedSecondIsFalse() {
        // 首对象完整、后对象截断：extract 抠出首个完整对象，判定不截断，
        // parseResult 按首对象解析（后半截断不污染已完整的第一段）
        val text = """{"question":"题干"} {"subject":"数学""""
        assertEquals("""{"question":"题干"}""",
            PhotoSolveProtocol.extractJsonObject(text))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals("题干", PhotoSolveProtocol.parseResult(text).question)
    }

    // ---------- C. parseResult 类型宽容（Lane A 对齐：纯空白元素滤除） ----------

    @Test
    fun parse_scorePointsBlankOnlyArrayFilteredToEmpty() {
        // 得分点数组全是纯空白元素（空格/制表符/空串）：isNotBlank 过滤后为空，
        // 缺失清单只剩"得分点"，其余六段完整
        // （iOS 基线 strArray 对纯字符串数组不过滤，Lane A 应对齐为同款 isNotBlank）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":[" ","\t",""],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(emptyList<String>(), r.scorePoints)
        assertFalse(r.isComplete())
        assertEquals(listOf("得分点"), r.missingSegments())
    }

    @Test
    fun parse_pitfallsBlankElementsMixedWithValidFiltered() {
        // 易错点数组空白与有效混杂：只保留非空白元素，顺序不变、内容不 trim
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":[" ","易错点1：错","  \n "]}"""
        )
        assertEquals(listOf("易错点1：错"), r.pitfalls)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_stepsBlankOnlyArrayFilteredToEmpty() {
        // 步骤数组全是纯空白元素：过滤后为空，缺失清单只剩"完整解答"
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["  ","\n"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(emptyList<String>(), r.solutionSteps)
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答"), r.missingSegments())
    }

    @Test
    fun parse_stepsSingleBlankStringFilteredToEmpty() {
        // 步骤是单个纯空白字符串：宽容分支收为单值后 isNotBlank 过滤，仍为空
        // （iOS 基线 strArray 单值分支只判 !isEmpty，会保留 ["   "]，Lane A 应对齐）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":"   ","conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(emptyList<String>(), r.solutionSteps)
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答"), r.missingSegments())
    }

    @Test
    fun parse_allThreeListsBlankOnlyMissingInFixedOrder() {
        // 三个列表全是纯空白：三段同时缺失，缺失清单按 missingSegments() 固定顺序
        // ["完整解答", "得分点", "易错点"]，与 JSON 键顺序无关
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":[" "],"conclusion":"答。","score_points":["\t"],"pitfalls":["","  "]}"""
        )
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答", "得分点", "易错点"), r.missingSegments())
    }

    @Test
    fun parse_subjectBooleanFallsBackEmpty() {
        // subject 是布尔型 true：str() 只取字符串，置空，缺失只剩"学科"
        // （与 v9.20 结论数字型置空相对照：本用例锁定布尔型 + 学科字段）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":true,"analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("", r.subject)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
    }

    @Test
    fun parse_stepsElementsWithSpacesKeptVerbatim() {
        // 有效步骤元素两端带空格：过滤只做 isNotBlank 判定，不 trim 内容，
        // 元素原样保留（与 C 组滤除空白相对照：滤除的是整元素，不是元素内空白）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["  第1步：算。  "],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(listOf("  第1步：算。  "), r.solutionSteps)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_scorePointsSingleBlankStringFilteredToEmpty() {
        // 得分点是单个纯空白字符串：与步骤单值空白同一分支，过滤后为空，
        // 缺失清单只剩"得分点"
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":"\n  ","pitfalls":["易错点1：错"]}"""
        )
        assertEquals(emptyList<String>(), r.scorePoints)
        assertFalse(r.isComplete())
        assertEquals(listOf("得分点"), r.missingSegments())
    }

    // ---------- D. mapHttpError 默认分支与 HTTP 错误组合（Lane A 对齐：数字/布尔字面量透传） ----------

    @Test
    fun default_500NumericZeroKeepsLiteral() {
        // error.message 为数字 0：jsonPrimitive.contentOrNull 取字面量 "0"，透传
        // （0 是合法字面量，不得按"空值"回落只剩状态码）
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":0}}""", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 500：0"))
    }

    @Test
    fun default_500NegativeNumberKeepsLiteral() {
        // error.message 为负数 -5：字面量 "-5" 透传，负号保留
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":-5}}""", "豆包").message!!
        assertTrue(msg.contains("HTTP 500：-5"))
    }

    @Test
    fun default_500FloatKeepsLiteral() {
        // error.message 为浮点数 1.5：字面量 "1.5" 透传，不四舍五入、不转整型
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":1.5}}""", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 500：1.5"))
    }

    @Test
    fun default_500BooleanFalseKeepsLiteral() {
        // error.message 为布尔型 false：字面量 "false" 透传
        // （与 v9.19 布尔 true 相对照：false 同样不是"空"，不得回落；
        // iOS 基线只取 as? String，true/false 均回落，Lane A 应对齐为透传）
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":false}}""", "豆包").message!!
        assertTrue(msg.contains("HTTP 500：false"))
    }

    @Test
    fun default_500ErrorIsPlainStringFallsBackToStatusOnly() {
        // error 本身是字符串而非对象：取 .jsonObject 抛异常被捕获，
        // 回落为只剩状态码，不得透传字符串内容、不得崩溃
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":"server overloaded"}""", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse(msg.contains("HTTP 500："))
        assertFalse(msg.contains("server overloaded"))
    }

    @Test
    fun combo_doubao404ThenDeepSeek404Then200Success() {
        // 豆包 404（ep- 提示）→ DeepSeek 404（通用提示）→ 200 成功：
        // 两次 404 文案不同（按 provider 区分），第三次完整解析
        // （与 v9.20 豆包 404 → DeepSeek 200 相对照：本用例两端都先报 404）
        val errors = mutableListOf<String>()
        var result: PhotoSolveResult? = null
        val attempts = listOf(
            Triple("豆包", 404, """{"error":{"message":"Not Found"}}"""),
            Triple("DeepSeek", 404, """{"error":{"message":"Not Found"}}"""),
            Triple("DeepSeek", 200, envelopeWith(PhotoSolveProtocol.mockResponseJson()))
        )
        for ((provider, status, body) in attempts) {
            try {
                result = simulateServiceResponse(provider, status, body)
                break
            } catch (e: PhotoSolveException) {
                errors.add(e.message ?: "")
            }
        }
        assertEquals(2, errors.size)
        assertTrue(errors[0].contains("ep-"))
        assertFalse(errors[1].contains("ep-"))
        assertNotEquals(errors[0], errors[1])
        assertNotNull(result)
        assertTrue(result!!.isComplete())
    }

    @Test
    fun combo_200WithEmptyStringContentThrowsBadResponse() {
        // 200 但 message.content 为空串 ""：extractModelContent 的 isNotBlank 守卫
        // 取不到内容，走"返回内容为空或格式异常"
        // （与 v9.20 content 为 null 相对照：本用例 content 键存在但为空串）
        val msg = expectErrorMessage {
            simulateServiceResponse(
                "DeepSeek", 200,
                """{"choices":[{"message":{"role":"assistant","content":""}}]}"""
            )
        }
        assertTrue(msg.contains("返回内容为空或格式异常"))
    }

    // ---------- E. classifyIOException 边界 ----------

    @Test
    fun classify_timeoutMixedCaseTiMeOuTIsTimeout() {
        // "TiMeOuT" 大小写混合：contains 忽略大小写，仍判超时
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("TiMeOuT after 30s")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_timedOutWithTrailingPeriodIsTimeout() {
        // "timed out." 句尾带句号：子串 "timed out" 仍命中，判超时
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("Read timed out.")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_timeoutExceptionWordInMessageIsTimeout() {
        // message 含 "TimeoutException" 字样：内含 "timeout" 子串，判超时
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("TimeoutException: connect timed out")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_ioExceptionNullMessageIsUnknownNetworkError() {
        // IOException 无参构造、message 为 null：orEmpty 得 ""，回落"未知网络错误"
        // （与 v9.19 空串 message 相对照：本用例锁定 null message 同一回落）
        val msg = PhotoSolveProtocol.classifyIOException(IOException()).message!!
        assertTrue(msg.contains("网络"))
        assertTrue(msg.contains("未知网络错误"))
        assertFalse(msg.contains("超时"))
    }

    @Test
    fun classify_interruptedIOExceptionWithTimeoutWordStillTimeout() {
        // InterruptedIOException 且 message 含超时词：类型分支优先，判超时
        // （与 v9.19 空 message 的 InterruptedIOException 相对照：类型分支不依赖 message）
        val msg = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException("Read timed out")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_timedOutHyphenatedIsNotTimeout() {
        // "timed-out" 连字符打断：既不含 "timeout" 也不含 "timed out"，
        // 按网络错误处理，detail 原样保留 "timed-out"
        // （与 v9.20 "time_out" 下划线打断相对照：连字符同样打断子串）
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("connection timed-out after 30s")).message!!
        assertTrue(msg.contains("网络"))
        assertFalse(msg.contains("超时"))
        assertTrue(msg.contains("timed-out"))
    }

    // ---------- F. 手动开始守卫顺序 ----------

    @Test
    fun guard_mockSentinelWithLeadingTabIsMock() {
        // 哨兵前导制表符："\tTEST-MOCK" 经 trim 后等于哨兵，直通 mock
        // （与 v9.19 前后空格、v9.20 尾部换行相对照：制表符同样被 trim 去掉）
        assertEquals("mock", simulateSolveGuards("\tTEST-MOCK", "", "DeepSeek"))
    }

    @Test
    fun guard_mockSentinelBeatsWhitespaceOcrGate() {
        // 哨兵 + 纯空白 OCR：哨兵检查先于 OCR 门，直通 mock
        // （与 v9.19 哨兵先于 DeepSeek OCR 门相对照：本用例 OCR 为纯空白而非空串）
        assertEquals("mock", simulateSolveGuards(PhotoSolveProtocol.MOCK_SENTINEL_KEY, "   ", "DeepSeek"))
    }

    @Test
    fun guard_spacesOnlyKeyBeatsDoubaoOcrGate() {
        // 纯空格 Key + 豆包 + 空 OCR：Key 空检查在先，报"尚未配置"，
        // 不是"正常放行"（豆包 OCR 豁免只豁免 OCR 门，不豁免 Key 检查）
        val msg = expectErrorMessage { simulateSolveGuards("   ", "", "豆包") }
        assertTrue(msg.contains("尚未配置"))
    }

    @Test
    fun guard_nonMockKeyWithSurroundingSpacesProceeds() {
        // 非哨兵 Key 两端带空格：" sk-mock-key " 经 trim 后仍不是哨兵，
        // OCR 非空时正常放行（trim 只影响比较，不改变"非哨兵"定性）
        assertEquals("proceed",
            simulateSolveGuards(" sk-mock-key ", "已知函数 f(x)", "DeepSeek"))
    }

    @Test
    fun guard_keyIsMockSentinelPrefixIsNotMock() {
        // Key 是哨兵加后缀："TEST-MOCK-EXTRA" 不等于哨兵，OCR 非空时正常放行
        // （哨兵判定是精确相等，不是前缀匹配）
        assertEquals("proceed",
            simulateSolveGuards("TEST-MOCK-EXTRA", "已知函数 f(x)", "DeepSeek"))
    }

    // ---------- G. 立体几何七段结构（结论精确字符串：二面角钝角、正切 −√6/3） ----------

    @Test
    fun dihedral_missingOnlyAnalysis() {
        // 只缺思路分析：缺失清单恰好是 ["思路分析"]，结论仍精确为钝角 + −√6/3
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("analysis"))
        assertFalse(r.isComplete())
        assertEquals(listOf("思路分析"), r.missingSegments())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
    }

    @Test
    fun dihedral_missingOnlyScorePoints() {
        // 只缺得分点：缺失清单恰好是 ["得分点"]，其余六段齐全
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("score_points"))
        assertFalse(r.isComplete())
        assertEquals(listOf("得分点"), r.missingSegments())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
    }

    @Test
    fun dihedral_missingOnlyConclusion() {
        // 只缺结论：缺失清单恰好是 ["结论"]，题干、步骤与得分点齐全
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("conclusion"))
        assertFalse(r.isComplete())
        assertEquals(listOf("结论"), r.missingSegments())
        assertEquals(4, r.solutionSteps.size)
        assertEquals(3, r.scorePoints.size)
    }

    @Test
    fun dihedral_analysisMentionsObtuseAndNegativeSign() {
        // 分析段同时提及"钝角"与"取负"：结论符号的依据写在分析里，
        // 不是只在结论段出现一次
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertTrue(r.analysis.contains("钝角"))
        assertTrue(r.analysis.contains("取负"))
        assertTrue(r.isComplete())
    }

    @Test
    fun dihedral_conclusionExactThroughDoubaoEnvelope() {
        // 豆包信封全链路：extractModelContent → isTruncatedJson → parseResult，
        // 结论精确字符串不变，七段完整（解析路径与 provider 无关）
        val result = simulateServiceResponse(
            "豆包", 200, envelopeWith(dihedralMockResponseJson()))
        assertTrue(result.isComplete())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", result.conclusion)
        assertEquals("数学", result.subject)
    }

    @Test
    fun dihedral_pitfallTwoExactString() {
        // 易错点 2 精确字符串：含"钝角忘取负号"与 √6/3（正值写法，无减号），一字不差
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertEquals("易错点2：钝角忘取负号，写成 √6/3", r.pitfalls[1])
        assertFalse(r.pitfalls[1].contains("−"))
    }

    @Test
    fun dihedral_scorePointOneExactString() {
        // 得分点 1 精确字符串：含平面角 ∠A1EA 与（2 分），一字不差
        // （与 v9.20 得分点 3 相对照：本用例锁定得分点 1）
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertEquals("得分点1：找对平面角 ∠A1EA（2 分）", r.scorePoints[0])
    }

    // ---------- Lane A 对齐契约（iOS 向安卓看齐的精确全串断言） ----------

    @Test
    fun align_boolTrueMessageExact() {
        // v9.19 已锁定安卓 "HTTP 500：true"；v9.21 iOS 改后须逐字相同。
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":true}}""", "DeepSeek").message!!
        assertEquals("接口返回异常：HTTP 500：true。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun align_boolFalseMessageExact() {
        // false 与 true 同一代码路径（JsonPrimitive.contentOrNull 透传字面量），
        // 既有用例只覆盖 true；false 不得回落为只剩状态码、不得写成 "0"。
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":false}}""", "豆包").message!!
        assertEquals("接口返回异常：HTTP 500：false。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun align_numberMessageExact() {
        // 数字型 message 透传字面量 "123"（V915 只做 contains 断言，本用例锁定全串）。
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":123}}""", "DeepSeek").message!!
        assertEquals("接口返回异常：HTTP 500：123。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun align_stringMessageExact() {
        // 字符串型 message 常规路径全串锁定（iOS 旧版此路径已一致，本用例防回归）。
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":"model overloaded"}}""", "DeepSeek").message!!
        assertEquals("接口返回异常：HTTP 500：model overloaded。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun align_whitespaceMessageFallsBackToStatusOnlyExact() {
        // 纯空白字符串 message 视为空、回落为只剩状态码（V915 只做 contains 断言）；
        // 不得出现 "HTTP 500：" 后缀，不得透传空白。
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":"   "}}""", "DeepSeek").message!!
        assertEquals("接口返回异常：HTTP 500。请重试；多次出现请检查 Key 与模型设置。", msg)
        assertFalse(msg.contains("HTTP 500："))
    }

    // ---------- B. parseResult：纯空白元素过滤（isNotBlank 口径） ----------

    @Test
    fun align_blankElementsFilteredInScorePointsAndPitfalls() {
        // 既有用例只覆盖 solution_steps 的空白过滤；得分点/易错点数组同样须滤除
        // 纯空白（空格、空串、制表符）元素，只留非空字符串。
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":[" ","得分点1：对","","\t"],"pitfalls":["易错点1：错","  "]}"""
        )
        assertEquals(listOf("得分点1：对"), r.scorePoints)
        assertEquals(listOf("易错点1：错"), r.pitfalls)
        assertTrue(r.isComplete())
    }

    @Test
    fun align_blankSingleStringBecomesEmptyList() {
        // 字符串单值分支：纯空白单值须视为空（与安卓 listOfNotNull(...).filter isNotBlank 同款）；
        // iOS 旧版单值分支只判 !isEmpty，"   " 会被保留为 ["   "]。
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":"   ","pitfalls":"\n"}"""
        )
        assertEquals(emptyList<String>(), r.scorePoints)
        assertEquals(emptyList<String>(), r.pitfalls)
        assertFalse(r.isComplete())
        assertEquals(listOf("得分点", "易错点"), r.missingSegments())
    }

    @Test
    fun align_blankElementsInStepsArrayExact() {
        // solution_steps 数组含空格、换行空白元素：只留非空步骤（V919 同类用例只含
        // " " 与 ""，本用例补 "\n" 与 "\t" 组合）。
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":[" ","第1步：算。","\n","\t"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(listOf("第1步：算。"), r.solutionSteps)
        assertTrue(r.isComplete())
    }
}
