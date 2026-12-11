// StudyBot v9.10 Lane D — 拍照解题模拟 Key 自测继续覆盖（JVM，不联网、不用真实 Key）。
//
// 在 v9.7（39/39：旧 16 + 新 23）基础上新增 29 个用例（Lane D 原写 35 个，
// Lane A 与 v9.9 分支 v99-photosolve-test 的 85 个用例去重后删 6 个重复：
// 二面角七段、mockResult 七段、401 豆包、429 带 body、503 留服务端信息、
// 超时 60s；见 docs-v910-photosolve-laneD.md 末尾 Lane A 记录）：
// - 七段齐全门禁：二面角结论负号必须是
//   U+2212（−√6/3），不是 ASCII 连字符；豆包路整包解析结论仍为 −√6/3。
//   （二面角七段与 mockResult 七段两用例与 v9.9 85 用例重复，Lane A 已删。）
// - JSON 截断（v9.10 修 isTruncatedJson）：花括号不闭合的模型输出在 Service 层
//   按接口异常处理（明确中文提示+可重试），不再把截断文本当作单步解答渲染。
//   边界：花括号平衡的非法 JSON 不判截断，仍走原文兜底（parseResult 语义不变）。
// - JSON 提取加固：字符串值内嵌花括号、前言花括号 + 值内花括号、只有 "{"、空文本。
// - 宽容解析：null 字段、数字/空白步骤、仅结论的部分 JSON、数字型 content。
// - 错误映射补齐：400 空体保状态码、无 Key 提及双服务商、空网络详情、
//   截断提示含“重试”。
// - 请求构造结构断言：豆包 content 为图文数组、DeepSeek content 为纯字符串、
//   空服务商默认 DeepSeek、systemPrompt 含七段字段名。
// 假 Key 说明：本文件只用 "TEST-MOCK" 哨兵常量名义与 "sk-test-xxx"（假 Key，
// 仅用于说明“不是哨兵”，从未发往任何真实接口）；不联网、不索要真实 Key。
//
// 注意：Lane A 已在本机实际运行（见 docs-v910-photosolve-laneD.md 末尾 Lane A 记录）。
// 实测：JVM 68/68（旧 39 + 新 29），0 失败。

package com.tifen.review.data

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV910Test {

    // ---------- 用户截图那道题：七段齐全门禁 + 结论负号必须是 U+2212 ----------
    // 与 PhotoSolveProtocolV97Test.dihedralMockResponseJson() 同一份模拟返回文本。
    private fun dihedralMockResponseJson(): String = """
    {"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。",
    "subject":"数学",
    "analysis":"二面角问题：先找二面角的平面角（作垂线+连线），再在直角三角形中求正切；注意判断钝角，符号取负。",
    "solution_steps":["第1步：取 BD 中点 E，连 AE、A1E。由 AB=AC、D 为 BC 中点得 AD⊥BC，结合直三棱柱性质可证 AE⊥平面 BDC1。",
    "第2步：由三垂线定理，∠A1EA 即为二面角 A1-BD-C1 的平面角。",
    "第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。",
    "第4步：由图可知二面角 A1-BD-C1 为钝角，故其正切值取负。"],
    "conclusion":"二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。",
    "score_points":["得分点1：作出二面角的平面角并说明依据（4 分）","得分点2：求出 AE=√6/2 与 tan 值 √6/3（4 分）","得分点3：判断钝角、正切值取负 −√6/3（4 分）"],
    "pitfalls":["易错点1：只算出锐角正切 √6/3，漏判钝角符号","易错点2：平面角找错位置，直接用异面直线夹角代替二面角"]}
    """.trimIndent()

    @Test
    fun dihedralMock_minusSignIsUnicodeMinus() {
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertTrue("结论必须含 U+2212 的 −√6/3，实际=" + r.conclusion,
            r.conclusion.contains("\u2212√6/3"))
        assertFalse("结论里的负号必须是 U+2212，不能被写成 ASCII 连字符",
            r.conclusion.contains("-√6/3"))
        assertTrue(r.conclusion.contains("钝角"))
    }

    @Test
    fun dihedralMock_viaDoubaoEnvelopeAndImageRequest() {
        // 豆包路：同一道二面角题，请求须含图片 + OCR 题干 + 视觉模型名；
        // 整包解析后结论仍为 −√6/3（与 DeepSeek 同一解析路径）。
        val ocr = "直三棱柱 ABC-A1B1C1，求二面角 A1-BD-C1 的正切值"
        val req = PhotoSolveProtocol.buildRequestJson(
            "豆包", "doubao-seed-1-6-vision-250815", ocr, "AAAABBBB")
        assertTrue(req.contains("image_url"))
        assertTrue(req.contains("二面角"))
        assertTrue(req.contains("doubao-seed-1-6-vision-250815"))
        val escaped = dihedralMockResponseJson()
            .replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n")
        val envelope = """{"id":"chatcmpl-mock-db","choices":[{"index":0,"message":
            {"role":"assistant","content":"$escaped"},"finish_reason":"stop"}]}"""
        val content = PhotoSolveProtocol.extractModelContent(envelope)
        assertTrue(content != null && content.contains("−√6/3"))
        val r = PhotoSolveProtocol.parseResult(content!!)
        assertTrue(r.conclusion.contains("−√6/3"))
        assertTrue(r.conclusion.contains("钝角"))
        assertFalse(r.isEmpty())
    }

    @Test
    fun mockResponseJson_hasAllSevenFields() {
        val obj = Json.parseToJsonElement(PhotoSolveProtocol.mockResponseJson()).jsonObject
        assertTrue(obj.keys.containsAll(listOf(
            "question", "subject", "analysis", "solution_steps",
            "conclusion", "score_points", "pitfalls")))
    }

    // ---------- JSON 截断判定 isTruncatedJson（v9.10 修） ----------
    @Test
    fun isTruncatedJson_trueForUnclosedBrace() {
        // v9.7 旧用例只断言 parseResult 走原文兜底；v9.10 要求 Service 层判截断、报错+重试
        assertTrue(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"没闭合的 JSON"))
    }

    @Test
    fun isTruncatedJson_trueForTruncatedMidSentence() {
        assertTrue(PhotoSolveProtocol.isTruncatedJson(
            "{\"subject\":\"数学\",\"conclusion\":\"最小值是"))
    }

    @Test
    fun isTruncatedJson_trueForNestedBracesTruncated() {
        // 字符串值里的 "{1,2}" 提供了一个右花括号，但整体仍未闭合：左 2 右 1
        assertTrue(PhotoSolveProtocol.isTruncatedJson(
            "{\"question\":\"集合 {1,2} 的元素个数\",\"subject\":\"数学\""))
    }

    @Test
    fun isTruncatedJson_trueForLoneOpeningBrace() {
        assertTrue(PhotoSolveProtocol.isTruncatedJson("{"))
    }

    @Test
    fun isTruncatedJson_falseForValidJson() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson(
            "{\"subject\":\"数学\",\"conclusion\":\"2\"}"))
    }

    @Test
    fun isTruncatedJson_falseForFencedJson() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson(
            "```json\n{\"subject\":\"数学\",\"conclusion\":\"2\"}\n```"))
    }

    @Test
    fun isTruncatedJson_falseForPlainProse() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson("这是一段没有 JSON 的解析文字。"))
    }

    @Test
    fun isTruncatedJson_falseForProseWithBraces() {
        // 不以 "{" 开头：纯文本兜底，不判截断
        assertFalse(PhotoSolveProtocol.isTruncatedJson("本题考查 {函数} 最值"))
    }

    @Test
    fun isTruncatedJson_falseForBalancedNonJson() {
        // 花括号平衡的非法 JSON 不判截断，仍走原文兜底（parseResult 语义不变）
        val text = "{不是 JSON：}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertFalse(r.isEmpty())
        assertEquals(1, r.solutionSteps.size)
    }

    @Test
    fun isTruncatedJson_falseForBalancedWithSuffixBraces() {
        // 末尾多余 "{结束}" 使 extractJsonObject 抠不出 JSON，但花括号平衡，
        // 不判截断：仍走原文兜底渲染整段，不丢内容
        val text = "{\"subject\":\"数学\",\"conclusion\":\"2\"} 完毕 {结束}"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertFalse(PhotoSolveProtocol.parseResult(text).isEmpty())
    }

    @Test
    fun isTruncatedJson_falseForEmpty() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson(""))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("   \n  "))
    }

    // ---------- JSON 提取加固 ----------
    @Test
    fun extractJsonObject_nestedBracesInsideStringValue() {
        val r = PhotoSolveProtocol.parseResult(
            "提示：{\"question\":\"集合 {1,2} 的元素个数\",\"subject\":\"数学\",\"conclusion\":\"2 个\"}")
        assertEquals("集合 {1,2} 的元素个数", r.question)
        assertEquals("2 个", r.conclusion)
    }

    @Test
    fun extractJsonObject_bracesBeforeAndInsideValue() {
        // 前言带花括号 + 字符串值里也有花括号：两处都要扛住
        val r = PhotoSolveProtocol.parseResult(
            "本题考查 {函数} 最值：{\"question\":\"求 {x} 的值\",\"subject\":\"数学\",\"conclusion\":\"x=2\"}")
        assertEquals("求 {x} 的值", r.question)
        assertEquals("x=2", r.conclusion)
    }

    // ---------- 宽容解析：null 字段 / 数字与空白步骤 / 部分 JSON ----------
    @Test
    fun parseResult_nullFieldsDefaultToEmpty() {
        val r = PhotoSolveProtocol.parseResult(
            "{\"question\":null,\"conclusion\":\"答案是 2\",\"subject\":null}")
        assertEquals("", r.question)
        assertEquals("答案是 2", r.conclusion)
        assertEquals("", r.subject)
        assertFalse(r.isEmpty())
    }

    @Test
    fun parseResult_numericStepsFiltered() {
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[1,\"第1步：算\"],\"conclusion\":\"x\"}")
        assertEquals(listOf("第1步：算"), r.solutionSteps)
    }

    @Test
    fun parseResult_blankStepsFiltered() {
        val r = PhotoSolveProtocol.parseResult(
            "{\"solution_steps\":[\"\", \"  \", \"第1步：算\"],\"conclusion\":\"x\"}")
        assertEquals(listOf("第1步：算"), r.solutionSteps)
    }

    @Test
    fun parseResult_partialJsonWithConclusionIsNotEmpty() {
        val r = PhotoSolveProtocol.parseResult("{\"conclusion\":\"−√6/3\"}")
        assertEquals("−√6/3", r.conclusion)
        assertFalse(r.isEmpty())
    }

    @Test
    fun extractModelContent_nullOnNumericContent() {
        val body = """{"choices":[{"message":{"role":"assistant","content":42}}]}"""
        assertNull(PhotoSolveProtocol.extractModelContent(body))
    }

    // ---------- 错误映射补齐 ----------
    @Test
    fun mapHttpError_400KeepsStatus() {
        val e = PhotoSolveProtocol.mapHttpError(400, null, "DeepSeek")
        assertTrue(e.message!!.contains("400"))
    }

    // ---------- 错误文案：每种异常都有明确中文提示与重试指引 ----------
    @Test
    fun errorMessages_noKeyMentionsBothProviders() {
        val msg = PhotoSolveProtocol.noApiKeyError().message!!
        assertTrue(msg.contains("DeepSeek"))
        assertTrue(msg.contains("豆包"))
        assertTrue(msg.contains("设置"))
    }

    @Test
    fun errorMessages_networkEmptyDetailStillChinese() {
        val msg = PhotoSolveProtocol.networkError("").message!!
        assertTrue(msg.contains("网络"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorMessages_truncatedJsonHintMentionsRetry() {
        // v9.10 新增：截断提示须明确说“截断”并给重试入口
        val msg = PhotoSolveProtocol.badResponseError("返回内容不完整（JSON 被截断）").message!!
        assertTrue(msg.contains("截断"))
        assertTrue(msg.contains("重试"))
    }

    // ---------- 请求构造结构断言 ----------
    @Test
    fun systemPrompt_requiresSevenFields() {
        val p = PhotoSolveProtocol.systemPrompt
        assertTrue(p.contains("只输出一个 JSON 对象"))
        assertTrue(p.contains("question"))
        assertTrue(p.contains("solution_steps"))
        assertTrue(p.contains("score_points"))
        assertTrue(p.contains("pitfalls"))
    }

    @Test
    fun buildRequest_doubaoContentIsImageArray() {
        val json = PhotoSolveProtocol.buildRequestJson(
            provider = "豆包", model = "doubao-seed-1-6-vision-250815",
            ocrText = "求最值", imageBase64 = "AAAABBBB")
        val root = Json.parseToJsonElement(json).jsonObject
        assertEquals("doubao-seed-1-6-vision-250815",
            root["model"]?.jsonPrimitive?.content)
        val userContent = root["messages"]!!.jsonArray[1]
            .jsonObject["content"]!!.jsonArray
        assertEquals("image_url", userContent[0].jsonObject["type"]?.jsonPrimitive?.content)
        assertEquals("text", userContent[1].jsonObject["type"]?.jsonPrimitive?.content)
        assertTrue(userContent[1].jsonObject["text"]?.jsonPrimitive?.contentOrNull!!.contains("求最值"))
    }

    @Test
    fun buildRequest_deepSeekContentIsPlainString() {
        val json = PhotoSolveProtocol.buildRequestJson(
            provider = "DeepSeek", model = "deepseek-chat",
            ocrText = "求最值", imageBase64 = "AAAABBBB")
        val root = Json.parseToJsonElement(json).jsonObject
        assertEquals("deepseek-chat", root["model"]?.jsonPrimitive?.content)
        val content = root["messages"]!!.jsonArray[1]
            .jsonObject["content"]?.jsonPrimitive?.contentOrNull
        assertTrue("DeepSeek user content 必须是纯字符串", content != null)
        assertTrue(content!!.contains("求最值"))
        assertFalse(json.contains("image_url"))
    }

    @Test
    fun endpointAndDefault_emptyProviderDefaultsDeepSeek() {
        assertEquals(
            "https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl(""))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(""))
    }
}
