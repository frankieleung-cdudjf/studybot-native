// StudyBot v9.26 Lane D — 拍照解题模拟 Key 自测继续覆盖（JVM，不联网、不用真实 Key）。
//
// 在 v9.25（611 个）基础上新增 42 个用例，全部针对 origin/main（be825eb）编写，
// 只加测试与文档，不改生产代码。写前已通读 V920–V925 与当时的协议文件逐条去重，
// 以下候选因与 V920–V925 重复而删掉、并用括号内备选顶上：
// ① A④ 豆包 imageBase64="" 空串退化（V921 已有）→ provider "豆包 " 尾空格回落 DeepSeek；
// ② A⑤ DeepSeek 传非空 base64 仍纯文字（V922 已有）→ DeepSeek 传纯空白串 base64 仍纯文字；
// ③ A⑥ 豆包采样参数 + messages 结构（V920 已有）→ 小写 "deepseek" 传图仍纯文字；
// ④ B① 前言 {函数} + 合法 JSON（V923 已有）→ 前言 + 合法 JSON + 尾巴文字仍抠出；
// ⑤ B② 文本仅 "}}"（V920 单 "}" 同分支）→ 前言 + 截断 JSON 不判截断；
// ⑥ B③ {"question":{"a":1}}（V919 嵌套对象题干同形）→ subject 嵌套对象置空；
// ⑦ B④ solution_steps 数组未闭合（V921 已有）→ 两个完整对象并列抠出后一个；
// ⑧ C③ subject 布尔（V921 已有；数字版 V923 亦有）→ subject 数组置空；
// ⑨ C④ analysis 数组（V920 已有）→ analysis 数字置空；
// ⑩ C⑤ score_points 混杂（V920 已有两字符串版）→ 混杂 + 空串只剩一个得分点；
// ⑪ D① 500 无 error.message 键（V920 error 空对象同分支）→ 503 布尔 message 透传；
// ⑫ D② 500 error 为字符串（V921 已有）→ 500 error 为数字回落只剩状态码；
// ⑬ D③ 500 非 JSON 纯文本 body（V920/V923 已有）→ 500 body 为 JSON 数组回落；
// ⑭ D④ 500 body 为 null（V922 已有）→ 备选：201 成功解析；
// ⑮ D⑤ 403 带 message（V920 已有）→ 503 带 message 保留状态码；
// ⑯ E① message 含 TimeoutException 子串（V921 已有）→ "time-out" 带连字符不判超时；
// ⑰ E④ SocketTimeoutException 空 message（V919 InterruptedIOException 空 message 同分支）
//     → InterruptedIOException null message 仍判超时；
// ⑱ F① 空 Key + 空 OCR + DeepSeek（V920 已有）→ 空 Key + 空 OCR + provider 空串；
// ⑲ F② 空 Key + 豆包（V922 已有）→ 空 Key + 小写 "deepseek"；
// ⑳ F③ 纯空白 Key（V921 已有）→ 备选：Key 含换行/制表符 "\nTEST-MOCK\t" trim 后为哨兵；
// ㉑ F④ 哨兵 + 豆包 + 空 OCR（V920 已有）→ 哨兵 + provider 空串 + 空 OCR；
// ㉒ F⑤ 真实占位 Key + 豆包 + 空 OCR（V920/V922 已有）→ 占位 Key + "DeepSeek " 尾空格 + 空 OCR；
// ㉓ G① 只缺 analysis（V921 已有）→ 缺 analysis + score_points 两缺固定顺序；
// ㉔ G② 只缺 score_points（V921 已有）→ 缺 score_points + pitfalls 两缺固定顺序；
// ㉕ G③ 只缺 solution_steps（V920/V922 已有）→ 缺 solution_steps + conclusion 两缺固定顺序；
// ㉖ G⑤ solution_steps 字符串单值（V923 通用版已有）→ 二面角 score_points 字符串单值收为 1 点。
// 其余候选（A①②③、B⑤⑥、C①②⑥、D⑥、E②③⑤⑥、F⑥、G④⑥）经核对未在 V920–V925
// 出现相同输入与断言组合，原样保留。
// 假 Key 说明：本文件只用 "TEST-MOCK" 哨兵常量名义与 "sk-mock-key" 虚构占位
// 字符串（带 mock 标记）及模拟服务端 body 字符串，不含任何真实 Key；
// 不联网、不索要真实 Key。18 道三电荷题、v8.3 文件、语文均未动。

package com.tifen.review.data

import java.io.IOException
import java.io.InterruptedIOException
import java.net.SocketTimeoutException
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

class PhotoSolveProtocolV926Test {

    // ---------- 本地模拟器（与 v9.19 同款复刻，不含 Android 类，不联网） ----------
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

    private fun dihedralJsonWithConclusion(conclusion: String): String {
        val map = Json.parseToJsonElement(dihedralMockResponseJson()).jsonObject.toMutableMap()
        map["conclusion"] = Json.parseToJsonElement("\"$conclusion\"")
        return Json.encodeToString(JsonObject.serializer(), JsonObject(map))
    }

    private fun dihedralJsonWithScorePoints(scorePointsJson: String): String {
        val map = Json.parseToJsonElement(dihedralMockResponseJson()).jsonObject.toMutableMap()
        map["score_points"] = Json.parseToJsonElement(scorePointsJson)
        return Json.encodeToString(JsonObject.serializer(), JsonObject(map))
    }

    // ---------- A. 双 Key 请求构造 ----------

    @Test
    fun request_lowercaseDeepseekFallsBackToDeepSeekDefaults() {
        // provider 小写 "deepseek" 不等于 "豆包"：端点与默认模型双双回落 DeepSeek，
        // 请求仍是纯文字（不发图）；与 V920 未知 provider 回落相对照：本用例锁定
        // "大小写写错的真 provider 名"这一现实输入
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("deepseek"))
        assertEquals("https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl("deepseek"))
        val req = parseRequest("deepseek", "deepseek-chat", "题干", null)
        assertEquals("deepseek-chat", req["model"]!!.jsonPrimitive.content)
        val user = req["messages"]!!.jsonArray[1].jsonObject
        assertTrue(user["content"]!!.jsonPrimitive.isString)
        assertFalse(req.toString().contains("image_url"))
    }

    @Test
    fun request_doubaoModelNameWithSpacesPreservedVerbatim() {
        // 豆包 model 名带前后空格：buildRequestJson 不 trim，原样透传；
        // trim 只在 Service 层做（见 V919 §F 守卫）；图照常发
        val req = parseRequest("豆包", "  doubao-seed-1-6-vision-250815  ", "题干", "QUJD")
        assertEquals("  doubao-seed-1-6-vision-250815  ", req["model"]!!.jsonPrimitive.content)
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonArray
        assertEquals("image_url", content[0].jsonObject["type"]!!.jsonPrimitive.content)
    }

    @Test
    fun request_deepSeekOcrWithQuotesAndBracesRoundTripExact() {
        // OCR 含引号与花括号：请求 JSON 解析回来的 user 文本与原 OCR 一字不差；
        // 与 V920 豆包引号+反斜杠往返相对照：本用例补花括号并改走 DeepSeek 路、
        // 断言全串精确相等（不只是 contains）
        val ocr = "求集合 {1,2,3} 的元素个数 \"x\""
        val req = parseRequest("DeepSeek", "deepseek-chat", ocr, null)
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonPrimitive.content
        assertEquals("请解答下面这道题，按要求只输出 JSON。\n\n照片识别出的题干文字：\n$ocr", content)
    }

    @Test
    fun request_doubaoProviderNameWithTrailingSpaceFallsBackToDeepSeek() {
        // provider "豆包 " 带尾空格：不等于 "豆包"，端点/默认模型回落 DeepSeek，
        // 即使传了 base64 也不发图；与 V925 defaultModel 尾空格回落相对照：
        // 本用例把回落贯穿到 buildRequestJson 的图文分支
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("豆包 "))
        assertEquals("https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包 "))
        val req = parseRequest("豆包 ", "deepseek-chat", "题干", "QUJD")
        val user = req["messages"]!!.jsonArray[1].jsonObject
        assertTrue(user["content"]!!.jsonPrimitive.isString)
        assertFalse(req.toString().contains("image_url"))
        assertFalse(req.toString().contains("data:image"))
    }

    @Test
    fun request_deepSeekWhitespaceOnlyImageStaysTextOnly() {
        // DeepSeek 传纯空白串 base64：DeepSeek 路本就不发图，仍是纯文字、无 image_url；
        // 与 V923 豆包空白串 base64 退化相对照：本用例锁定 DeepSeek 路同一输入
        val req = parseRequest("DeepSeek", "deepseek-chat", "题干", "   ")
        val user = req["messages"]!!.jsonArray[1].jsonObject
        assertTrue(user["content"]!!.jsonPrimitive.isString)
        assertFalse(req.toString().contains("image_url"))
    }

    @Test
    fun request_lowercaseDeepseekWithImageStaysTextOnly() {
        // 小写 "deepseek" 传非空 base64：provider 不等于 "豆包"，仍纯文字；
        // 与 A① 的端点/模型回落相对照：本用例把回落贯穿到图文分支
        val req = parseRequest("deepseek", "deepseek-chat", "题干", "QUJDREVGR0g=")
        val user = req["messages"]!!.jsonArray[1].jsonObject
        assertTrue(user["content"]!!.jsonPrimitive.isString)
        assertFalse(req.toString().contains("image_url"))
        assertFalse(req.toString().contains("data:image"))
    }

    // ---------- B. 截断 / 围栏边界 ----------

    @Test
    fun truncated_preambleWithBracesAndTrailingProseExtractsValidObject() {
        // 前言含 {函数}、合法 JSON 后还有尾巴文字：逐个 "{" 尝试后抠出合法 JSON，
        // 尾巴在末 "}" 之外被丢弃，判定不截断；
        // 与 V923 纯前言版、V920 纯尾巴版相对照：本用例是两者的交叉
        val text = """本题考查 {函数} 最值：{"question":"Q","subject":"数学"} 以上是我的解答。"""
        assertEquals("""{"question":"Q","subject":"数学"}""",
            PhotoSolveProtocol.extractJsonObject(text))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals("Q", PhotoSolveProtocol.parseResult(text).question)
    }

    @Test
    fun truncated_preambleBeforeTruncatedJsonIsFalse() {
        // 前言在前、后跟截断 JSON：去空白后不以 "{" 开头，判定不截断；
        // extract 抠不出（无 "}"），parseResult 走原文兜底单步
        // （截断判定只认"看起来像 JSON"，前言在前就不算）
        val text = """本题考查函数最值：{"question":"x"""
        assertNull(PhotoSolveProtocol.extractJsonObject(text))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(listOf(text), PhotoSolveProtocol.parseResult(text).solutionSteps)
    }

    @Test
    fun parse_subjectAsNestedObjectFallsBackEmpty() {
        // subject 是嵌套对象而非字符串：str() 取不到字符串，按空值处理；
        // 与 V919 question 嵌套对象、V925 analysis 嵌套对象相对照：
        // 本用例补 subject 字段的同一宽容分支
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":{"name":"数学"},"analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("", r.subject)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
    }

    @Test
    fun extract_twoCompleteObjectsSideBySideReturnsSecond() {
        // 两个完整对象并列：首 "{" 到末 "}" 的整串不是合法 JSON（两个对象），
        // 逐个 "{" 尝试后抠出后一个对象，判定不截断；
        // （extract 并不保证取第一个对象，如实锁定当前行为）
        val text = """{"question":"x"} {"question":"y"}"""
        assertEquals("""{"question":"y"}""", PhotoSolveProtocol.extractJsonObject(text))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals("y", PhotoSolveProtocol.parseResult(text).question)
    }

    @Test
    fun truncated_emptyBracesWithTrailingProseIsFalse() {
        // 空对象 {} 后跟尾巴文字：extract 抠出 "{}"、判定不截断、parse 为空结果；
        // 与 V919 裸 "{}"、V920 非空对象 + 尾巴相对照：本用例是两者的交叉
        val text = "{} 结束"
        assertEquals("{}", PhotoSolveProtocol.extractJsonObject(text))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertTrue(PhotoSolveProtocol.parseResult(text).isEmpty())
    }

    @Test
    fun truncated_unclosedQuestionStringIsTrue() {
        // 无右括号的 {"question":"x：去空白后以 "{" 开头、左多于右，判截断；
        // extract 抠不出（无 "}"）；parseResult 走原文兜底单步
        // （与 V919 多余右括号版相对照：本用例是"缺右括号"的另一侧）
        val text = """{"question":"x"""
        assertNull(PhotoSolveProtocol.extractJsonObject(text))
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(listOf(text), PhotoSolveProtocol.parseResult(text).solutionSteps)
    }

    // ---------- C. parseResult 类型宽容 ----------

    @Test
    fun parse_solutionStepsNumericFallsBackEmpty() {
        // solution_steps 为数字：jsonArray 取值抛异常走单值分支，单值又不是字符串，
        // 步骤为空，缺失清单只剩 "完整解答"；
        // 与 V925 score_points 数字版、V922 solution_steps 对象版相对照
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":5,"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(emptyList<String>(), r.solutionSteps)
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答"), r.missingSegments())
    }

    @Test
    fun parse_conclusionNumericFallsBackEmpty() {
        // conclusion 为数字：str() 取不到字符串，结论为空，缺失清单只剩 "结论"；
        // 与 V923 conclusion 布尔版相对照：本用例补数字型
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":42,"score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("", r.conclusion)
        assertFalse(r.isComplete())
        assertEquals(listOf("结论"), r.missingSegments())
    }

    @Test
    fun parse_subjectAsArrayFallsBackEmpty() {
        // subject 为数组而非字符串：str() 取不到字符串，学科为空；
        // 与 V925 question 数组版、V923 subject 数字版相对照：本用例补 subject 数组型
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":["数学"],"analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("", r.subject)
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
    }

    @Test
    fun parse_analysisNumericFallsBackEmpty() {
        // analysis 为数字：str() 取不到字符串，思路为空，缺失清单只剩 "思路分析"；
        // 与 V920 analysis 数组版、V925 analysis 嵌套对象版相对照：本用例补数字型
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":7,"solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("", r.analysis)
        assertFalse(r.isComplete())
        assertEquals(listOf("思路分析"), r.missingSegments())
    }

    @Test
    fun parse_scorePointsMixedWithEmptyStringKeepsOnlyFirst() {
        // score_points 混杂 ["得分点1", 123, true, ""]：数字/布尔滤掉，空串被
        // isNotBlank 滤掉，只剩 ["得分点1"]，七段仍完整；
        // 与 V920 混杂两字符串版相对照：本用例加空串元素且只剩一个得分点
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1",123,true,""],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(listOf("得分点1"), r.scorePoints)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_pitfallsSingleBlankStringFilteredToEmpty() {
        // pitfalls 为单个空白字符串 " "：单值分支的 isNotBlank 过滤掉，易错点空，
        // 缺失清单只剩 "易错点"；
        // 与 V921 score_points / solution_steps 单空白串版相对照：本用例补 pitfalls 字段
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":" "}"""
        )
        assertEquals(emptyList<String>(), r.pitfalls)
        assertFalse(r.isComplete())
        assertEquals(listOf("易错点"), r.missingSegments())
    }

    // ---------- D. HTTP 错误组合 ----------

    @Test
    fun default_503BooleanMessageKeepsLiteral() {
        // 503 且 error.message 是布尔值：默认分支透传字面量 "true"，状态码不丢；
        // 与 V919 500 布尔版相对照：本用例补 503 状态码，锁定默认分支与状态码无关
        val msg = PhotoSolveProtocol.mapHttpError(
            503, """{"error":{"message":true}}""", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 503：true"))
    }

    @Test
    fun default_500ErrorNumericFallsBackToStatusOnly() {
        // 500 且 error 本身是数字：["error"]?.jsonObject 取值抛异常被捕获，
        // 回落为只剩状态码，不得出现冒号后缀、不得透传数字；
        // 与 V921 error 字符串版、V925 error null 版相对照：本用例补数字型
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":123}""", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse(msg.contains("HTTP 500："))
        assertFalse(msg.contains("123"))
    }

    @Test
    fun default_500BodyJsonArrayFallsBackToStatusOnly() {
        // 500 且 body 为 JSON 数组：根元素不是对象，.jsonObject 取值抛异常被捕获，
        // 回落为只剩状态码；
        // 与 V920/V923 非 JSON 纯文本 body 版相对照：本用例补"合法 JSON 但非对象"形态
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """["a","b"]""", "豆包").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse(msg.contains("HTTP 500："))
        assertFalse(msg.contains("a"))
    }

    @Test
    fun combo_201SuccessParses() {
        // 201 成功解析：2xx 均走成功分支（不只是 200），完整解析出七段；
        // 与 V920/V921 的 200 空 content 失败相对照：本用例锁定成功状态码的范围
        val result = simulateServiceResponse(
            "DeepSeek", 201, envelopeWith(PhotoSolveProtocol.mockResponseJson()))
        assertNotNull(result)
        assertTrue(result.isComplete())
        assertEquals("数学", result.subject)
    }

    @Test
    fun default_503WithMessageKeepsStatusAndMessage() {
        // 503 带 message：默认分支保留 "HTTP 503：<message>"，状态码与服务端信息都不丢；
        // 与 V920 403 版、V925 502 中文版相对照：本用例补 503
        val msg = PhotoSolveProtocol.mapHttpError(
            503, """{"error":{"message":"Service Unavailable"}}""", "豆包").message!!
        assertTrue(msg.contains("HTTP 503：Service Unavailable"))
    }

    @Test
    fun combo_500Then429Then200Success() {
        // 组合：500（服务端过载）→ 429（限流）→ 200 成功：前两次文案定性不同
        // （500 含服务端 message、429 含"限流"），第三次完整解析；
        // 与 V922 500→200、429→402→200 相对照：本用例是 500→429 的新顺序
        val errors = mutableListOf<String>()
        var result: PhotoSolveResult? = null
        val attempts = listOf(
            500 to """{"error":{"message":"model overloaded"}}""",
            429 to """{"error":{"message":"rate limit exceeded"}}""",
            200 to envelopeWith(PhotoSolveProtocol.mockResponseJson())
        )
        for ((status, body) in attempts) {
            try {
                result = simulateServiceResponse("DeepSeek", status, body)
                break
            } catch (e: PhotoSolveException) {
                errors.add(e.message ?: "")
            }
        }
        assertEquals(2, errors.size)
        assertTrue(errors[0].contains("500"))
        assertTrue(errors[0].contains("model overloaded"))
        assertTrue(errors[1].contains("429"))
        assertTrue(errors[1].contains("限流"))
        assertNotEquals(errors[0], errors[1])
        assertNotNull(result)
        assertTrue(result!!.isComplete())
    }

    // ---------- E. IOException 分类边界 ----------

    @Test
    fun classify_timeHyphenOutIsNotTimeout() {
        // "time-out" 带连字符：既不含 "timeout" 也不含 "timed out" 子串，判网络错误；
        // 与 V921 "timed-out" 连字符版相对照：本用例补 "time-out" 形态
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("Connection time-out")).message!!
        assertTrue(msg.contains("网络"))
        assertFalse(msg.contains("超时"))
        assertTrue(msg.contains("time-out"))
    }

    @Test
    fun classify_timedOutLowercaseMidSentenceIsTimeout() {
        // 句中小写 "timed out"：contains 忽略大小写，仍判超时；
        // 与 V919 大写、V923 混合大小写相对照：本用例补全小写形态
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("read timed out")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_timeoutCapitalizedFirstLetterIsTimeout() {
        // 首字母大写 "Timeout"：contains 忽略大小写，仍判超时；
        // 与 V920 句首小写、V921 混合大小写相对照：本用例补句首大写的自然写法
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("Timeout waiting for response")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_interruptedIOExceptionNullMessageIsTimeout() {
        // InterruptedIOException 且 message 为 null：类型分支先于 message 判超时，
        // 不走"未知网络错误"分支；
        // 与 V919 空 message 版、V921 普通 IOException null message 版相对照
        val msg = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException(null)).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_connectionResetByPeerIsNetworkError() {
        // "Connection reset by peer"：不含超时关键词，判网络错误，detail 原样保留；
        // 与 V922 "Connection refused" 相对照：本用例补另一常见网络错误文案
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("Connection reset by peer")).message!!
        assertTrue(msg.contains("网络"))
        assertFalse(msg.contains("超时"))
        assertTrue(msg.contains("Connection reset by peer"))
    }

    @Test
    fun classify_unknownHostExceptionKeepsDetailVerbatim() {
        // "UnknownHostException: api.deepseek.com"：不含超时关键词，判网络错误，
        // detail 原样保留（含主机名）；
        // 与 V925 SSL 文案版相对照：本用例补 DNS 解析失败形态
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("UnknownHostException: api.deepseek.com")).message!!
        assertTrue(msg.contains("网络"))
        assertFalse(msg.contains("超时"))
        assertTrue(msg.contains("UnknownHostException: api.deepseek.com"))
    }

    // ---------- F. 手动开始守卫顺序 ----------

    @Test
    fun guard_emptyKeyWithEmptyProviderBeatsOcrGate() {
        // 空 Key + 空 OCR + provider 空串：Key 门先于 OCR 门，报"尚未配置"；
        // 与 V920 空 Key + DeepSeek 版相对照：本用例补 provider 空串形态
        val msg = expectErrorMessage { simulateSolveGuards("", "", "") }
        assertTrue(msg.contains("尚未配置"))
        assertFalse(msg.contains("重拍"))
    }

    @Test
    fun guard_emptyKeyWithLowercaseDeepseekBeatsOcrGate() {
        // 空 Key + 空 OCR + 小写 "deepseek"：Key 门先于 OCR 门，报"尚未配置"；
        // 与 V920 空 Key + DeepSeek 版相对照：本用例补小写 provider 形态
        val msg = expectErrorMessage { simulateSolveGuards("", "", "deepseek") }
        assertTrue(msg.contains("尚未配置"))
        assertFalse(msg.contains("重拍"))
    }

    @Test
    fun guard_keyWithNewlineAndTabAroundMockSentinelIsMock() {
        // Key 含换行/制表符 "\nTEST-MOCK\t"：trim 后等于哨兵，直通 mock；
        // 与 V919 前后空格、V920 尾换行、V921 首制表符相对照：本用例是换行+制表符组合
        assertEquals("mock", simulateSolveGuards("\nTEST-MOCK\t", "", "DeepSeek"))
        assertEquals("mock", simulateSolveGuards("\nTEST-MOCK\t", "", "豆包"))
    }

    @Test
    fun guard_mockSentinelWithEmptyProviderBeatsOcrGate() {
        // 哨兵 + provider 空串 + 空 OCR：哨兵检查先于 OCR 门，直通 mock；
        // 与 V920 哨兵 + 豆包版相对照：本用例补 provider 空串形态
        assertEquals("mock", simulateSolveGuards(PhotoSolveProtocol.MOCK_SENTINEL_KEY, "", ""))
    }

    @Test
    fun guard_trailingSpaceDeepSeekProviderIsOcrGated() {
        // 真实占位 Key + provider "DeepSeek "（带尾空格）+ 空 OCR：provider 不等于
        // "豆包"，OCR 门照常生效；与 V919 provider 空串版、V923 "豆包 " 版相对照
        val msg = expectErrorMessage { simulateSolveGuards("sk-mock-key", "", "DeepSeek ") }
        assertTrue(msg.contains("重拍"))
        assertFalse(msg.contains("尚未配置"))
    }

    @Test
    fun guard_lowercaseDeepseekProviderIsOcrGated() {
        // 真实占位 Key + 小写 "deepseek" + 空 OCR：provider 不等于 "豆包"，
        // OCR 门照常生效；与 V919 provider 空串版相对照：本用例补小写形态
        val msg = expectErrorMessage { simulateSolveGuards("sk-mock-key", "", "deepseek") }
        assertTrue(msg.contains("重拍"))
        assertFalse(msg.contains("尚未配置"))
    }

    // ---------- G. 立体几何七段结构（结论精确字符串：二面角钝角、正切 −√6/3） ----------

    @Test
    fun dihedral_missingAnalysisAndScorePointsInFixedOrder() {
        // 缺 analysis + score_points 两缺：缺失清单按固定顺序为 ["思路分析", "得分点"]，
        // 结论仍精确为钝角 + −√6/3；
        // 与 V920 三缺（思路分析/得分点/易错点）相对照：本用例是两缺组合
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("analysis", "score_points"))
        assertFalse(r.isComplete())
        assertEquals(listOf("思路分析", "得分点"), r.missingSegments())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
        assertEquals(4, r.solutionSteps.size)
    }

    @Test
    fun dihedral_missingScorePointsAndPitfallsInFixedOrder() {
        // 缺 score_points + pitfalls 两缺：缺失清单按固定顺序为 ["得分点", "易错点"]，
        // 步骤仍 4 条、结论仍精确；
        // 与 V919/V921 单缺版相对照：本用例是两缺组合
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("score_points", "pitfalls"))
        assertFalse(r.isComplete())
        assertEquals(listOf("得分点", "易错点"), r.missingSegments())
        assertEquals(4, r.solutionSteps.size)
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
    }

    @Test
    fun dihedral_missingSolutionStepsAndConclusionInFixedOrder() {
        // 缺 solution_steps + conclusion 两缺：缺失清单按固定顺序为 ["完整解答", "结论"]，
        // 其余五段齐全；与 V920/V922 单缺步骤版相对照：本用例是两缺组合
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("solution_steps", "conclusion"))
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答", "结论"), r.missingSegments())
        assertEquals("直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。", r.question)
        assertEquals(3, r.scorePoints.size)
        assertEquals(2, r.pitfalls.size)
    }

    @Test
    fun dihedral_missingQuestionSubjectAndConclusionInFixedOrder() {
        // 题干 + 学科 + 结论三缺：缺失清单按固定顺序为 ["识别题干", "学科", "结论"]，
        // 其余四段齐全；与 V920 三缺（思路分析/得分点/易错点）相对照：
        // 本用例是另一组三缺，锁定顺序与 JSON 键缺失顺序无关
        val r = PhotoSolveProtocol.parseResult(
            dihedralJsonWithout("conclusion", "question", "subject"))
        assertFalse(r.isComplete())
        assertEquals(listOf("识别题干", "学科", "结论"), r.missingSegments())
        assertEquals(4, r.solutionSteps.size)
        assertEquals(3, r.scorePoints.size)
        assertEquals(2, r.pitfalls.size)
    }

    @Test
    fun dihedral_scorePointsAsPlainStringBecomesSinglePoint() {
        // 二面角 JSON 的 score_points 为字符串单值：宽容分支收为 1 个得分点，
        // 七段仍完整、结论仍精确；与 V919 通用字符串单值得分点版相对照：
        // 本用例用二面角夹具并断言精确结论
        val r = PhotoSolveProtocol.parseResult(
            dihedralJsonWithScorePoints("\"得分点1：找对平面角 ∠A1EA（2 分）\""))
        assertEquals(listOf("得分点1：找对平面角 ∠A1EA（2 分）"), r.scorePoints)
        assertTrue(r.isComplete())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
    }

    @Test
    fun dihedral_conclusionWithTrailingSpaceIsNotExactButComplete() {
        // 结论精确串后加尾随空格：与精确字符串不等（多一个空格），
        // 但 isComplete 仍为真（isNotBlank，只认非空不认精确相等）；
        // 与 V919 ASCII 连字符版相对照：本用例补尾随空格形态
        val r = PhotoSolveProtocol.parseResult(
            dihedralJsonWithConclusion("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。 "))
        assertNotEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.endsWith(" "))
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion.trim())
        assertTrue(r.isComplete())
    }
}
