// StudyBot v9.20 Lane D — 拍照解题模拟 Key 自测继续覆盖（JVM，不联网、不用真实 Key）。
//
// 在 v9.19（371 个）基础上新增 43 个用例，全部针对 origin/main（2cc9540）编写，
// 只加测试与文档，不改生产代码。覆盖 v9.19 及之前未触及的组合与边界：
// ① 双 Key 请求构造：OCR 换行原样保留、data URL 前缀精确、采样参数双端一致、
//    豆包 OCR 特殊字符往返、未知 provider 回落 DeepSeek 默认模型/端点、messages 顺序与角色；
// ② 截断/围栏边界：空串与纯空白不判截断、完整 JSON 后接尾巴不判截断、
//    仅右花括号不判截断、嵌套内层对象未闭合判截断、键名内花括号截断判截断、
//    以 "[" 开头的截断数组文本不判截断；
// ③ parseResult 类型宽容：analysis 取数组置空、得分点数字/布尔/null 混杂过滤、
//    易错点取字符串单值、步骤取带换行字符串单值不拆分、结论重复键取后者、
//    solution_steps 键缺失按空处理；
// ④ mapHttpError 默认分支与 HTTP 错误组合：403 带服务端信息、error.message 为 null、
//    error 为空对象、body 非 JSON、body 为空串、429→401→200、200 但 content 为 null；
// ⑤ classifyIOException 边界：timeout 在句首/句尾、time_out 下划线不断言超时、
//    TimeOut 驼峰大小写、ConnectException 无超时词按网络错、timed 单词不断言超时；
// ⑥ 手动开始守卫顺序：空 Key 先于 OCR 门、哨兵先于豆包 OCR 门、非哨兵豆包空 OCR 放行、
//    Key 内部空格不是哨兵、哨兵尾部换行被 trim；
// ⑦ 立体几何七段结构（结论精确字符串：二面角钝角、正切 −√6/3，U+2212）：
//    只缺题干、只缺完整解答、三段缺失按固定顺序、信封全链路结论精确、
//    减号字符码点确为 U+2212、得分点 3 精确字符串。
// 假 Key 说明：本文件只用 "TEST-MOCK" 哨兵常量名义与 "sk-mock-key" 虚构占位
// 字符串（带 mock 标记）及模拟服务端 body 字符串，不含任何真实 Key；
// 不联网、不索要真实 Key。18 道三电荷题、v8.3 文件、语文均未动。

package com.tifen.review.data

import java.io.IOException
import java.io.InterruptedIOException
import java.net.ConnectException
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

class PhotoSolveProtocolV920Test {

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

    // ---------- A. 双 Key 请求构造 ----------

    @Test
    fun request_deepSeekOcrWithNewlinesPreservedVerbatim() {
        // OCR 含换行与多段文字：DeepSeek 内容里 "照片识别出的题干文字：\n" 之后
        // OCR 原文一字不差（含换行），不做压缩或截断
        val ocr = "第1题\n求二面角 A1-BD-C1\n的正切值"
        val req = parseRequest("DeepSeek", "deepseek-chat", ocr, null)
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonPrimitive.content
        assertTrue(content.contains("照片识别出的题干文字：\n第1题\n求二面角 A1-BD-C1\n的正切值"))
        assertTrue(content.startsWith("请解答下面这道题，按要求只输出 JSON。"))
    }

    @Test
    fun request_doubaoImageDataUrlPrefixIsJpeg() {
        // data URL 前缀精确为 "data:image/jpeg;base64,"：协议写死 JPEG（与
        // bitmapToBase64 的 JPEG 82 压缩一致），不得是 png 或无 mime 前缀
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "题干", "QUJD")
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonArray
        val url = content[0].jsonObject["image_url"]!!.jsonObject["url"]!!.jsonPrimitive.content
        assertTrue(url.startsWith("data:image/jpeg;base64,"))
        assertFalse(url.contains("data:image/png"))
        assertEquals("data:image/jpeg;base64,QUJD", url)
    }

    @Test
    fun request_samplingParamsIdenticalBothProviders() {
        // 采样参数双端一致：temperature 0.2（数值型非字符串）、max_tokens 4096、
        // stream false；与 v9.17 双端点/模型区分用例互补，锁定数值本身
        for ((provider, model) in listOf(
            "DeepSeek" to "deepseek-chat",
            "豆包" to "doubao-seed-1-6-vision-250815"
        )) {
            val req = parseRequest(provider, model, "题干", "QUJD")
            assertEquals(0.2, req["temperature"]!!.jsonPrimitive.content.toDouble(), 0.0)
            assertEquals(4096, req["max_tokens"]!!.jsonPrimitive.content.toInt())
            assertEquals(false, req["stream"]!!.jsonPrimitive.content.toBoolean())
        }
    }

    @Test
    fun request_doubaoOcrSpecialCharsRoundTrip() {
        // 豆包 OCR 含引号与反斜杠：JSON 编码/解码往返后 text 部分原样保留，
        // 不得被转义残留或截断
        val ocr = "求 f(x) = \"x²\" 的值，其中 x \\in [0, 3]"
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", ocr, "QUJD")
        val content = req["messages"]!!.jsonArray[1].jsonObject["content"]!!.jsonArray
        val text = content[1].jsonObject["text"]!!.jsonPrimitive.content
        assertTrue(text.contains(ocr))
        assertFalse(text.contains("\\\""))
    }

    @Test
    fun request_unknownProviderFallsBackToDeepSeekDefaults() {
        // provider 不是 "豆包"（含空串与大小写变体）：默认模型与端点一律回落 DeepSeek，
        // provider 判定是精确字符串相等，不是包含或忽略大小写
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(""))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("未知"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("Doubao"))
        assertEquals("https://api.deepseek.com/chat/completions", PhotoSolveProtocol.endpointUrl(""))
        assertEquals("https://api.deepseek.com/chat/completions", PhotoSolveProtocol.endpointUrl("Doubao"))
    }

    @Test
    fun request_messagesOrderSystemFirstUserSecond() {
        // messages 固定两条：[0] system（内容即 systemPrompt 全文）、[1] user；
        // 双端一致，顺序不得颠倒
        for ((provider, model) in listOf(
            "DeepSeek" to "deepseek-chat",
            "豆包" to "doubao-seed-1-6-vision-250815"
        )) {
            val req = parseRequest(provider, model, "题干", "QUJD")
            val messages = req["messages"]!!.jsonArray
            assertEquals(2, messages.size)
            assertEquals("system", messages[0].jsonObject["role"]!!.jsonPrimitive.content)
            assertEquals("user", messages[1].jsonObject["role"]!!.jsonPrimitive.content)
            assertEquals(
                PhotoSolveProtocol.systemPrompt,
                messages[0].jsonObject["content"]!!.jsonPrimitive.content
            )
        }
    }

    // ---------- B. 截断 / 围栏边界 ----------

    @Test
    fun truncated_emptyStringIsFalse() {
        // 空串：去空白后不以 "{" 开头，不判截断（parseResult 走原文兜底得空结果，
        // 空结果由 Service 层另行处理，不走截断分支）
        assertFalse(PhotoSolveProtocol.isTruncatedJson(""))
        assertNull(PhotoSolveProtocol.extractJsonObject(""))
        assertTrue(PhotoSolveProtocol.parseResult("").isEmpty())
    }

    @Test
    fun truncated_whitespaceOnlyIsFalse() {
        // 纯空白：trim 后为空串，不以 "{" 开头，不判截断
        assertFalse(PhotoSolveProtocol.isTruncatedJson("   \n\t  "))
        assertNull(PhotoSolveProtocol.extractJsonObject("   \n\t  "))
    }

    @Test
    fun truncated_validJsonWithTrailingProseIsFalse() {
        // 完整 JSON 后接模型尾巴文字：extract 抠出完整对象，判定不截断
        // （extract 取首 "{" 到末 "}"，尾巴在末 "}" 之外被丢弃）
        val text = """{"question":"题干","subject":"数学"} 以上是我的解答。"""
        assertEquals("""{"question":"题干","subject":"数学"}""",
            PhotoSolveProtocol.extractJsonObject(text))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
    }

    @Test
    fun truncated_closingBraceOnlyIsFalse() {
        // 仅一个 "}"：不以 "{" 开头，不判截断；parseResult 走原文兜底单步
        assertFalse(PhotoSolveProtocol.isTruncatedJson("}"))
        assertNull(PhotoSolveProtocol.extractJsonObject("}"))
        assertEquals(listOf("}"), PhotoSolveProtocol.parseResult("}").solutionSteps)
    }

    @Test
    fun truncated_nestedInnerObjectUnclosedIsTrue() {
        // 嵌套内层对象未闭合：左 2 右 0，extract 抠不出（无 "}"），判截断
        val text = """{"question":{"text":"题干"""
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertNull(PhotoSolveProtocol.extractJsonObject(text))
    }

    @Test
    fun truncated_braceInsideKeyNameIsTrue() {
        // 截断发生在键名内的花括号处：左 2 右 0，判截断（与 v9.19 字符串值内
        // 花括号截断相对照：键名位置同样触发）
        val text = """{"quest{ion":"题干"""
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertNull(PhotoSolveProtocol.extractJsonObject(text))
    }

    @Test
    fun truncated_jsonArrayTextStartingWithBracketIsFalse() {
        // 以 "[" 开头的截断数组文本：首字符不是 "{"，不判截断；parseResult 走原文兜底
        val text = """[{"question":"题干"""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        assertNull(PhotoSolveProtocol.extractJsonObject(text))
        assertEquals(listOf(text), PhotoSolveProtocol.parseResult(text).solutionSteps)
    }

    // ---------- C. parseResult 类型宽容 ----------

    @Test
    fun parse_analysisAsArrayFallsBackEmpty() {
        // analysis 是数组而非字符串：str() 取不到字符串，按空值处理，缺失只剩"思路分析"
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":["思路1","思路2"],"solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("", r.analysis)
        assertFalse(r.isComplete())
        assertEquals(listOf("思路分析"), r.missingSegments())
    }

    @Test
    fun parse_scorePointsMixedTypesFilteredToStringsOnly() {
        // 得分点数组混杂数字、布尔、null：只保留字符串元素，顺序不变
        // （与 v9.19 易错点全数字数组滤空相对照：混杂仍保留字符串部分）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对",5,true,null,"得分点2：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(listOf("得分点1：对", "得分点2：对"), r.scorePoints)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_pitfallsAsPlainStringBecomesSinglePitfall() {
        // pitfalls 是单个字符串而非数组：与 v9.19 得分点字符串单值同一兜底分支，
        // 收为一个易错点，七段完整
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":"易错点1：错"}"""
        )
        assertEquals(listOf("易错点1：错"), r.pitfalls)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_stepsAsPlainStringWithNewlinesStaysSingleStep() {
        // 步骤是带换行的单个字符串：宽容分支收为一个步骤，不按换行拆分
        // （多步内容挤在一个字符串里时仍整体渲染，不丢内容）
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":"第1步：算。\n第2步：验。","conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(1, r.solutionSteps.size)
        assertTrue(r.solutionSteps[0].contains("\n"))
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_duplicateConclusionKeyKeepsLast() {
        // 结论键重复：与 v9.17 题干重复键取后者同一行为，JSON 对象后值覆盖前值
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"旧结论。","conclusion":"新结论。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals("新结论。", r.conclusion)
        assertTrue(r.isComplete())
    }

    @Test
    fun parse_solutionStepsKeyMissingIsEmptySteps() {
        // solution_steps 键整个缺失：与空数组同一结果，步骤为空，
        // 缺失清单只剩"完整解答"，其余六段不受影响
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(emptyList<String>(), r.solutionSteps)
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答"), r.missingSegments())
    }

    // ---------- D. mapHttpError 默认分支与 HTTP 错误组合 ----------

    @Test
    fun default_403KeepsStatusAndMessage() {
        // 403 不在 401/402/429/404 显式分支内：走默认分支，状态码与服务端信息同时保留
        val msg = PhotoSolveProtocol.mapHttpError(
            403, """{"error":{"message":"quota exceeded"}}""", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 403"))
        assertTrue(msg.contains("quota exceeded"))
        assertTrue(msg.contains("接口返回异常"))
    }

    @Test
    fun default_500MessageNullFallsBackToStatusOnly() {
        // error.message 显式为 null：contentOrNull 取不到，回落为只剩状态码，
        // 不得出现 "null" 字面量、不得出现冒号后缀
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":null}}""", "豆包").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse(msg.contains("HTTP 500："))
        assertFalse(msg.contains("null"))
    }

    @Test
    fun default_500ErrorEmptyObjectFallsBackToStatusOnly() {
        // error 为空对象 {}：无 message 键，回落为只剩状态码
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{}}""", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse(msg.contains("HTTP 500："))
    }

    @Test
    fun default_500BodyNotJsonFallsBackToStatusOnly() {
        // body 是纯文本非 JSON：解析抛异常被捕获，回落为只剩状态码，
        // 不得透传原文、不得崩溃
        val msg = PhotoSolveProtocol.mapHttpError(
            500, "Internal Server Error", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse(msg.contains("Internal Server Error"))
        assertFalse(msg.contains("HTTP 500："))
    }

    @Test
    fun default_500BodyEmptyStringFallsBackToStatusOnly() {
        // body 为空串：解析抛异常被捕获，回落为只剩状态码
        // （与 v9.18 空字符串 message 相对照：本用例是整个 body 为空）
        val msg = PhotoSolveProtocol.mapHttpError(500, "", "豆包").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse(msg.contains("HTTP 500："))
    }

    @Test
    fun combo_429Then401Then200Success() {
        // 429 限流 → 401 Key 无效 → 200 成功：两次错误定性不同、顺序不变，
        // 第三次完整解析（与 v9.18 401→429→402 顺序组合相对照：本用例先限流后 Key 错）
        val errors = mutableListOf<String>()
        var result: PhotoSolveResult? = null
        val attempts = listOf(
            429 to """{"error":{"message":"rate limit exceeded"}}""",
            401 to """{"error":{"message":"Incorrect API key"}}""",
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
        assertTrue(errors[0].contains("限流"))
        assertTrue(errors[1].contains("401"))
        assertTrue(errors[1].contains("Key"))
        assertNotEquals(errors[0], errors[1])
        assertNotNull(result)
        assertTrue(result!!.isComplete())
    }

    @Test
    fun combo_200WithNullContentThrowsBadResponse() {
        // 200 但 message.content 为 null：extractModelContent 取不到内容，
        // 走"返回内容为空或格式异常"（与 v9.19 choices 为空数组相对照：本用例 content 键存在但为 null）
        val msg = expectErrorMessage {
            simulateServiceResponse(
                "DeepSeek", 200,
                """{"choices":[{"message":{"role":"assistant","content":null}}]}"""
            )
        }
        assertTrue(msg.contains("返回内容为空或格式异常"))
    }

    // ---------- E. classifyIOException 边界 ----------

    @Test
    fun classify_timeoutAtStartOfMessageIsTimeout() {
        // "timeout" 在句首：子串匹配命中，判超时
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("timeout while connecting")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_timeoutAtEndOfMessageIsTimeout() {
        // "timeout" 在句尾：子串匹配命中，判超时
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("connection failed: timeout")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_timeUnderscoreOutIsNotTimeout() {
        // "time_out" 含下划线：子串 "timeout" 不成立（下划线打断），按网络错误处理，
        // detail 原样保留 time_out
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("time_out occurred")).message!!
        assertTrue(msg.contains("网络"))
        assertFalse(msg.contains("超时"))
        assertTrue(msg.contains("time_out"))
    }

    @Test
    fun classify_timeOutCamelCaseIsTimeout() {
        // "TimeOut" 驼峰大小写：contains 忽略大小写，仍判超时
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("Read TimeOut after 30s")).message!!
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun classify_connectExceptionWithoutTimeoutIsNetwork() {
        // ConnectException 无超时词：按普通网络错误处理，detail 原样保留
        // （与 v9.18 含超时词的 ConnectException 相对照：类型本身不决定超时）
        val msg = PhotoSolveProtocol.classifyIOException(
            ConnectException("Connection refused")).message!!
        assertTrue(msg.contains("网络"))
        assertFalse(msg.contains("超时"))
        assertTrue(msg.contains("Connection refused"))
    }

    @Test
    fun classify_timedAloneIsNotTimeout() {
        // 只有 "timed" 一个词：既不含 "timeout" 也不含 "timed out"，按网络错误处理
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("timed")).message!!
        assertTrue(msg.contains("网络"))
        assertFalse(msg.contains("超时"))
        assertTrue(msg.contains("timed"))
    }

    // ---------- F. 手动开始守卫顺序 ----------

    @Test
    fun guard_emptyKeyErrorBeatsOcrGate() {
        // 空 Key + 空 OCR：无 Key 检查在先，报"尚未配置"，不是 OCR 错
        // （守卫顺序：Key 空 → 哨兵 → OCR 门；本用例锁定第一步优先于第三步）
        val msg = expectErrorMessage { simulateSolveGuards("", "", "DeepSeek") }
        assertTrue(msg.contains("尚未配置"))
        assertFalse(msg.contains("重拍"))
    }

    @Test
    fun guard_mockKeyBeatsDoubaoOcrGate() {
        // 哨兵 + 豆包 + 空 OCR：哨兵检查在先，直通 mock
        // （与 v9.19 DeepSeek 路相对照：本用例锁定豆包路的同一顺序）
        assertEquals("mock", simulateSolveGuards(PhotoSolveProtocol.MOCK_SENTINEL_KEY, "", "豆包"))
    }

    @Test
    fun guard_nonMockDoubaoEmptyOcrProceeds() {
        // 非哨兵 Key + 豆包 + 空 OCR：豆包不走 OCR 门，正常放行
        // （与 v9.19 空 provider 被 OCR 门拦截相对照：豆包是唯一豁免）
        assertEquals("proceed", simulateSolveGuards("sk-mock-key", "", "豆包"))
    }

    @Test
    fun guard_keyWithInternalSpaceIsNotMock() {
        // Key 内部含空格："TEST MOCK" 经 trim 后内部空格仍在，不等于哨兵，
        // OCR 非空时正常放行（非 mock）
        assertEquals("proceed",
            simulateSolveGuards("TEST MOCK", "已知函数 f(x)", "DeepSeek"))
    }

    @Test
    fun guard_mockSentinelWithTrailingNewlineIsMock() {
        // 哨兵尾部带换行："TEST-MOCK\n" 经 trim 后等于哨兵，直通 mock
        // （与 v9.19 前后空格相对照：换行同样被 trim 去掉）
        assertEquals("mock", simulateSolveGuards("TEST-MOCK\n", "", "DeepSeek"))
    }

    // ---------- G. 立体几何七段结构（结论精确字符串：二面角钝角、正切 −√6/3） ----------

    @Test
    fun dihedral_missingOnlyQuestion() {
        // 只缺题干：缺失清单恰好是 ["识别题干"]，结论仍精确为钝角 + −√6/3
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("question"))
        assertFalse(r.isComplete())
        assertEquals(listOf("识别题干"), r.missingSegments())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
        assertEquals(4, r.solutionSteps.size)
    }

    @Test
    fun dihedral_missingOnlySolutionSteps() {
        // 只缺完整解答：缺失清单恰好是 ["完整解答"]，结论仍精确，题干与学科齐全
        val r = PhotoSolveProtocol.parseResult(dihedralJsonWithout("solution_steps"))
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答"), r.missingSegments())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
        assertTrue(r.question.contains("二面角 A1-BD-C1"))
    }

    @Test
    fun dihedral_missingThreeSegmentsInFixedOrder() {
        // 三段缺失：缺失清单按 missingSegments() 固定顺序为
        // ["思路分析", "得分点", "易错点"]，与 JSON 键缺失顺序无关
        val r = PhotoSolveProtocol.parseResult(
            dihedralJsonWithout("pitfalls", "analysis", "score_points"))
        assertFalse(r.isComplete())
        assertEquals(listOf("思路分析", "得分点", "易错点"), r.missingSegments())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
    }

    @Test
    fun dihedral_conclusionExactThroughFullEnvelope() {
        // 信封全链路：extractModelContent → isTruncatedJson → parseResult，
        // 结论精确字符串不变，七段完整（结论精确性不只在裸 JSON 层成立）
        val result = simulateServiceResponse(
            "DeepSeek", 200, envelopeWith(dihedralMockResponseJson()))
        assertTrue(result.isComplete())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", result.conclusion)
        assertEquals("数学", result.subject)
    }

    @Test
    fun dihedral_conclusionMinusSignIsUnicodeMinusU2212() {
        // 减号字符码点确为 U+2212（数学减号）：取"正切值为 "之后的首字符，
        // 码点必须为 0x2212，不得是 ASCII 连字符 0x2D
        // （与 v9.19 ASCII 版不等用例相对照：本用例从码点层锁定精确字符串）
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        val value = r.conclusion.substringAfter("正切值为 ")
        assertTrue(value.startsWith("−√6/3"))
        assertEquals(0x2212, value[0].code)
        assertNotEquals('-', value[0])
        assertTrue(r.conclusion.contains("钝角"))
    }

    @Test
    fun dihedral_scorePointThreeExactString() {
        // 得分点 3 精确字符串：含"判断钝角取负"与 −√6/3（U+2212），一字不差
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertEquals("得分点3：判断钝角取负，得 −√6/3（2 分）", r.scorePoints[2])
        assertTrue(r.scorePoints[2].contains("−√6/3"))
        assertFalse(r.scorePoints[2].contains("-√6/3"))
    }
}
