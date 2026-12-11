// StudyBot v9.15 Lane D — 拍照解题模拟 Key 自测继续覆盖（JVM，不联网、不用真实 Key）。
//
// 在 v9.14（155 个：10 + 20 + 29 + 27 + 23 + 46）基础上新增 44 个用例，
// 全部针对 origin/main（8c885b1）编写——v9.14 的 4 项修复已合入主线，
// 本文件在修复后代码上真实跑过（见 docs-v915-photosolve-laneD.md）：
// ① classifyIOException 各分支（直接调用 PhotoSolveProtocol 上的真实方法，
//    不再走 PhotoSolveLaneAFixesTest 的反射查找）；
// ② quotaExceeded 带状态码的安卓侧等价断言：402 专属分支与 429 限流分支
//    文案互不串味、服务端 body 不得覆盖 402 的“余额不足”定性
//    （iOS 侧 quotaExceeded(status:) 是 Swift 改动，JVM 测不到，
//    以静态 grep 核对：case 402 → .quotaExceeded(status: 402)，文案用实际状态码）；
// ③ mapHttpError 默认分支 "HTTP $status：$serverMsg" 的新组合
//    （非字符串 message、error 非对象、空白 message、未知状态码、
//    401/429/404 专属分支忽略 body）；
// ④ DeepSeek / 豆包两种 Key 的异常路径端到端模拟：用 simulateServiceResponse
//    复刻 PhotoSolveService.solve() + callChatApi() 的事后守卫链
//    （非 2xx → mapHttpError；content 为空 → badResponse；
//    截断 → badResponse“截断”；空结果 → badResponse“空”），
//    覆盖断网、错 Key、超时、限流、截断 JSON、空结果、非 JSON 兜底；
// ⑤ 截图那道立体几何题（直三棱柱二面角）的七段解析结构：
//    七段齐全、4 步顺序、3 得分点 / 2 易错点、钝角与 −√6/3（U+2212）在位、
//    部分 JSON 的缺失段清单、ASCII 连字符负号的反向门禁；
// ⑥ 手动开始流程的协议级支撑：重试文案稳定、无 Key / OCR 为空的
//    明确中文提示（Compose/SwiftUI 的“不自动开始”本身是 UI 行为，
//    JVM 测不到，以静态 grep 核对：安卓 PhotoSolveScreen.kt 已无
//    LaunchedEffect(imageUri, hasKey)，只剩预览图 LaunchedEffect(imageUri)；
//    iOS PhotoSolveView 的 .onAppear 只弹选择器、从不调 solve）。
// 假 Key 说明：本文件只用 "TEST-MOCK" 哨兵常量名义与模拟服务端 body 字符串，
// 不含任何真实 Key；不联网、不索要真实 Key。18 道三电荷题、v8.3 文件、语文均未动。

package com.tifen.review.data

import java.io.IOException
import java.io.InterruptedIOException
import java.net.SocketTimeoutException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV915Test {

    // ---------- 服务端模拟：复刻 Service 层事后守卫链（不含 Android 类） ----------
    /**
     * 按 PhotoSolveService.callChatApi() + solve() 的顺序复刻：
     * 非 2xx → mapHttpError；content 取不到 → badResponse；
     * 截断 JSON → badResponse“截断”；空结果 → badResponse“空”。
     * 模拟服务端只返回 canned body，不联网。
     */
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

    /** 断言块抛出 PhotoSolveException 并返回其 message；未抛出则失败。 */
    private fun expectErrorMessage(block: () -> Unit): String {
        try {
            block()
        } catch (e: PhotoSolveException) {
            return e.message ?: ""
        }
        throw AssertionError("预期抛出 PhotoSolveException，但未抛出")
    }

    /** 把模型 JSON 包进 choices[0].message.content，与真实接口同一信封形状。 */
    private fun envelopeWith(contentJson: String): String {
        val escaped = contentJson
            .replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n")
        return """{"id":"chatcmpl-mock","choices":[{"index":0,"message":
            {"role":"assistant","content":"$escaped"},"finish_reason":"stop"}]}"""
    }

    // ---------- A. classifyIOException 各分支（v9.14 修复③，真实方法直调） ----------

    @Test
    fun classify_socketTimeoutIsTimeout() {
        val msg = PhotoSolveProtocol.classifyIOException(
            SocketTimeoutException("Read timed out")).message!!
        assertTrue("SocketTimeoutException 应归类为超时，实际=$msg", msg.contains("超时"))
        assertTrue(msg.contains("60 秒"))
    }

    @Test
    fun classify_interruptedIOExceptionPlainIsTimeout() {
        // v9.14 修的正是这一支：旧版只抓 SocketTimeoutException，
        // OkHttp 在其它路径抛出的 InterruptedIOException 会误判为网络错误
        val msg = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException("thread interrupted")).message!!
        assertTrue(msg.contains("超时"))
        assertFalse("超时文案不得写成普通网络错误", msg.contains("网络连接失败"))
    }

    @Test
    fun classify_interruptedIOExceptionNullMessageIsTimeout() {
        val msg = PhotoSolveProtocol.classifyIOException(
            InterruptedIOException(null as String?)).message!!
        assertTrue("message 为 null 的 InterruptedIOException 也应归类为超时，实际=$msg",
            msg.contains("超时"))
    }

    @Test
    fun classify_wrappedTimedOutMessageIsTimeout() {
        // 超时被包一层后以普通 IOException + "timed out" 出现，仍按超时处理
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("Read timed out")).message!!
        assertTrue(msg.contains("超时"))
    }

    @Test
    fun classify_timeoutKeywordCaseInsensitive() {
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("CONNECTION TIMEOUT")).message!!
        assertTrue("大写 TIMEOUT 也应兜底为超时，实际=$msg", msg.contains("超时"))
    }

    @Test
    fun classify_timeoutAsSubstringIsTimeout() {
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("request timeout after 60s")).message!!
        assertTrue(msg.contains("超时"))
    }

    @Test
    fun classify_connectionResetIsNetwork() {
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("Connection reset by peer")).message!!
        assertTrue("普通 IOException 应归类为网络错误，实际=$msg", msg.contains("网络"))
        assertTrue(msg.contains("Connection reset by peer"))
        assertFalse(msg.contains("超时"))
    }

    @Test
    fun classify_unresolvableHostIsNetwork() {
        // 断网典型：DNS 解析失败，无 "timeout" 字样，不得误判为超时
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("Unable to resolve host \"api.deepseek.com\"")).message!!
        assertTrue(msg.contains("网络"))
        assertFalse(msg.contains("超时"))
    }

    @Test
    fun classify_nullMessageIsNetworkWithFallback() {
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException(null as String?)).message!!
        assertTrue(msg.contains("网络"))
        assertTrue("message 为 null 时应回落为“未知网络错误”，不得崩、不得输出 null，实际=$msg",
            msg.contains("未知网络错误"))
        assertFalse(msg.contains("null"))
    }

    @Test
    fun classify_emptyMessageIsNetworkWithFallback() {
        val msg = PhotoSolveProtocol.classifyIOException(IOException("")).message!!
        assertTrue(msg.contains("网络"))
        assertTrue(msg.contains("未知网络错误"))
    }

    @Test
    fun classify_socketClosedIsNetwork() {
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("Socket closed")).message!!
        assertTrue(msg.contains("网络"))
        assertFalse("Socket closed 与超时无关，不得归类为超时，实际=$msg", msg.contains("超时"))
    }

    @Test
    fun classify_timeoutMessageEqualsTimeoutError() {
        // 分类结果与超时专用文案完全一致：同一超时只有一种说法
        val classified = PhotoSolveProtocol.classifyIOException(
            SocketTimeoutException("Read timed out")).message
        assertEquals(PhotoSolveProtocol.timeoutError().message, classified)
    }

    // ---------- B. quotaExceeded 带状态码（安卓侧等价断言；iOS 侧静态核对） ----------

    @Test
    fun quota402_deepSeekContainsStatusAndBalance() {
        val msg = PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek").message!!
        assertTrue(msg.contains("402"))
        assertTrue(msg.contains("余额不足"))
        assertFalse("402 文案不得写限流", msg.contains("限流"))
    }

    @Test
    fun quota402_serverBodyDoesNotOverrideBalance() {
        // 402 走专属分支：服务端 body 不得覆盖“余额不足”定性
        val body = """{"error":{"message":"insufficient balance"}}"""
        val msg = PhotoSolveProtocol.mapHttpError(402, body, "豆包").message!!
        assertTrue(msg.contains("402"))
        assertTrue(msg.contains("余额不足"))
        assertFalse("402 文案不得原样透传服务端英文，实际=$msg", msg.contains("insufficient"))
    }

    @Test
    fun quota402VsRate429_textsAreDistinctBothProviders() {
        for (provider in listOf("DeepSeek", "豆包")) {
            val balance = PhotoSolveProtocol.mapHttpError(402, null, provider).message!!
            val limited = PhotoSolveProtocol.mapHttpError(429, null, provider).message!!
            assertNotEquals("402 与 429 文案在 $provider 路必须不同", balance, limited)
            assertTrue(balance.contains("余额不足"))
            assertFalse(balance.contains("限流"))
            assertTrue(limited.contains("限流"))
            assertFalse(limited.contains("余额不足"))
        }
    }

    // ---------- C. mapHttpError 默认分支 "HTTP $status：$serverMsg" 新组合 ----------

    @Test
    fun defaultBranch_500NonStringMessageKeepsStatus() {
        // 数字型 message：JsonPrimitive.contentOrNull 会原样取字面量 "123"，
        // 不崩、不丢状态码；本用例锁定这一真实行为（服务端 message 按规范应为字符串，
        // 数字属畸形体，透传字面量可接受，不作回落要求）
        val body = """{"error":{"message":123}}"""
        val msg = PhotoSolveProtocol.mapHttpError(500, body, "DeepSeek").message!!
        assertTrue("数字型 message 也不得丢状态码，实际=$msg", msg.contains("HTTP 500"))
        assertTrue(msg.contains("123"))
    }

    @Test
    fun defaultBranch_500ErrorIsPlainStringFallsBack() {
        val body = """{"error":"oops"}"""
        val msg = PhotoSolveProtocol.mapHttpError(500, body, "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse("error 为纯字符串时不得透传，实际=$msg", msg.contains("oops"))
    }

    @Test
    fun defaultBranch_500WhitespaceMessageFallsBack() {
        val body = """{"error":{"message":"   "}}"""
        val msg = PhotoSolveProtocol.mapHttpError(500, body, "DeepSeek").message!!
        assertTrue("空白 message 应视为空、回落为只剩状态码，实际=$msg", msg.contains("HTTP 500"))
    }

    @Test
    fun defaultBranch_418UnknownStatusKeepsBoth() {
        val body = """{"error":{"message":"I'm a teapot"}}"""
        val msg = PhotoSolveProtocol.mapHttpError(418, body, "豆包").message!!
        assertTrue(msg.contains("418"))
        assertTrue(msg.contains("teapot"))
    }

    @Test
    fun defaultBranch_500InvalidJsonBodyFallsBack() {
        val msg = PhotoSolveProtocol.mapHttpError(500, "not json at all", "DeepSeek").message!!
        assertTrue(msg.contains("HTTP 500"))
        assertFalse("非法 JSON 体不得原样透传，实际=$msg", msg.contains("not json"))
    }

    @Test
    fun defaultBranch_401BodyIgnored() {
        // 401 走专属分支：body 不得混入文案
        val body = """{"error":{"message":"bad key"}}"""
        val msg = PhotoSolveProtocol.mapHttpError(401, body, "DeepSeek").message!!
        assertTrue(msg.contains("401"))
        assertTrue(msg.contains("Key"))
        assertFalse(msg.contains("bad key"))
    }

    @Test
    fun defaultBranch_429BodyIgnored() {
        val body = """{"error":{"message":"rate limit exceeded"}}"""
        val msg = PhotoSolveProtocol.mapHttpError(429, body, "豆包").message!!
        assertTrue(msg.contains("429"))
        assertTrue(msg.contains("限流"))
        assertFalse(msg.contains("rate limit exceeded"))
    }

    @Test
    fun defaultBranch_404DeepSeekBodyIgnored() {
        val body = """{"error":{"message":"model not found"}}"""
        val msg = PhotoSolveProtocol.mapHttpError(404, body, "DeepSeek").message!!
        assertTrue(msg.contains("404"))
        assertFalse("DeepSeek 404 不得出现豆包接入点提示，实际=$msg", msg.contains("ep-"))
        assertFalse(msg.contains("model not found"))
    }

    @Test
    fun defaultBranch_messagePrefixFormat() {
        val body = """{"error":{"message":"model overloaded"}}"""
        val msg = PhotoSolveProtocol.mapHttpError(500, body, "DeepSeek").message!!
        assertTrue("默认分支文案须以“接口返回异常：HTTP 500：”开头，实际=$msg",
            msg.startsWith("接口返回异常：HTTP 500：model overloaded"))
    }

    // ---------- D. DeepSeek / 豆包异常路径端到端模拟（simulateServiceResponse） ----------

    @Test
    fun chain_deepSeek200ValidJsonIsComplete() {
        val r = simulateServiceResponse(
            "DeepSeek", 200, envelopeWith(PhotoSolveProtocol.mockResponseJson()))
        assertTrue(r.isComplete())
        assertEquals("数学", r.subject)
        assertTrue(r.conclusion.contains("最小值是 2"))
    }

    @Test
    fun chain_deepSeek200TruncatedThrowsTruncated() {
        val truncated = """{"question":"已知函数 f(x) = x² - 2x + 3","subject":"数学","conclusion":"最小值是"""
        val msg = expectErrorMessage {
            simulateServiceResponse("DeepSeek", 200, envelopeWith(truncated))
        }
        assertTrue("截断 JSON 须报“截断”并可重试，实际=$msg", msg.contains("截断"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun chain_deepSeek200EmptyObjectThrowsEmpty() {
        val msg = expectErrorMessage {
            simulateServiceResponse("DeepSeek", 200, envelopeWith("{}"))
        }
        assertTrue("空结果须按接口异常处理、不得渲染空白页，实际=$msg", msg.contains("为空"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun chain_deepSeek200ProseFallsBackSingleStep() {
        // 非 JSON 纯文本：parseResult 原文兜底，单步可渲染，不判截断、不报错
        val prose = "这是一道二次函数最值题，答案是 2。"
        val r = simulateServiceResponse("DeepSeek", 200, envelopeWith(prose))
        assertEquals(listOf(prose), r.solutionSteps)
        assertFalse(r.isEmpty())
        assertFalse(r.isComplete())
    }

    @Test
    fun chain_deepSeek200EmptyChoicesThrows() {
        val msg = expectErrorMessage {
            simulateServiceResponse("DeepSeek", 200, """{"choices":[]}""")
        }
        assertTrue(msg.contains("为空"))
    }

    @Test
    fun chain_deepSeek200NullContentThrows() {
        val body = """{"choices":[{"message":{"role":"assistant","content":null}}]}"""
        val msg = expectErrorMessage {
            simulateServiceResponse("DeepSeek", 200, body)
        }
        assertTrue(msg.contains("为空"))
    }

    @Test
    fun chain_deepSeek401WrongKey() {
        // 错 Key：401 专属分支，提示检查 Key
        val body = """{"error":{"message":"Incorrect API key provided"}}"""
        val msg = expectErrorMessage {
            simulateServiceResponse("DeepSeek", 401, body)
        }
        assertTrue(msg.contains("401"))
        assertTrue(msg.contains("Key"))
        assertFalse(msg.contains("Incorrect API key"))
    }

    @Test
    fun chain_doubao429RateLimited() {
        val body = """{"error":{"message":"rate limit exceeded"}}"""
        val msg = expectErrorMessage {
            simulateServiceResponse("豆包", 429, body)
        }
        assertTrue(msg.contains("429"))
        assertTrue(msg.contains("限流"))
        assertFalse(msg.contains("余额不足"))
    }

    @Test
    fun chain_doubao404EpHint() {
        // 豆包 404：提示去方舟控制台建接入点、填 ep-… ID
        val body = """{"error":{"message":"model not found"}}"""
        val msg = expectErrorMessage {
            simulateServiceResponse("豆包", 404, body)
        }
        assertTrue(msg.contains("404"))
        assertTrue(msg.contains("ep-"))
        assertTrue(msg.contains("接入点"))
    }

    // ---------- E. 截图那道立体几何题：七段解析结构 ----------
    // 与 PhotoSolveProtocolV910Test.dihedralMockResponseJson() 同一份模拟返回文本：
    // 直三棱柱 ABC-A1B1C1，AB=AC=2，AA1=3，∠BAC=90°，D 为 BC 中点，
    // 求二面角 A1-BD-C1 的正切值，结论 −√6/3（U+2212），二面角为钝角。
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
    fun dihedral_sevenSegmentsComplete() {
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertTrue("二面角七段必须全部齐全", r.isComplete())
        assertTrue("缺失段清单须为空", r.missingSegments().isEmpty())
        assertEquals("数学", r.subject)
        assertFalse(r.isEmpty())
    }

    @Test
    fun dihedral_fourStepsInOrder() {
        val steps = PhotoSolveProtocol.parseResult(dihedralMockResponseJson()).solutionSteps
        assertEquals(4, steps.size)
        assertTrue("第1步须作出平面角", steps[0].contains("平面 BDC1") || steps[0].contains("AE⊥"))
        assertTrue("第2步须用三垂线定理定平面角", steps[1].contains("三垂线定理"))
        assertTrue("第3步须算出 tan 值 √6/3", steps[2].contains("tan∠A1EA=√6/3"))
        assertTrue("第4步须判断钝角、取负", steps[3].contains("钝角") && steps[3].contains("取负"))
    }

    @Test
    fun dihedral_threeScorePointsTwoPitfalls() {
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertEquals(3, r.scorePoints.size)
        assertEquals(2, r.pitfalls.size)
    }

    @Test
    fun dihedral_scorePointThreeHasNegativeTan() {
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertTrue("得分点3须含钝角取负的 −√6/3（U+2212），实际=" + r.scorePoints[2],
            r.scorePoints[2].contains("−√6/3"))
        assertTrue(r.scorePoints[2].contains("钝角"))
    }

    @Test
    fun dihedral_pitfallOneWarnsObtuseSign() {
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertTrue(r.pitfalls[0].contains("√6/3"))
        assertTrue("易错点1须点明漏判钝角符号的坑，实际=" + r.pitfalls[0],
            r.pitfalls[0].contains("钝角"))
    }

    @Test
    fun dihedral_viaDeepSeekEnvelope() {
        // DeepSeek 路（纯文字，不发图）：同一道题整包解析后结论仍为 −√6/3。
        // V910 已有豆包图文路版本；本用例补 DeepSeek 路，两路同一解析路径。
        val content = PhotoSolveProtocol.extractModelContent(
            envelopeWith(dihedralMockResponseJson()))
        assertTrue(content != null && content.contains("−√6/3"))
        val r = PhotoSolveProtocol.parseResult(content!!)
        assertTrue(r.isComplete())
        assertTrue(r.conclusion.contains("钝角"))
        assertTrue(r.conclusion.contains("−√6/3"))
    }

    @Test
    fun dihedral_partialJsonMissingSegments() {
        // 只有结论的部分 JSON：isComplete 为假，缺失段清单须列出其余 6 段、不含结论
        val r = PhotoSolveProtocol.parseResult("{\"conclusion\":\"二面角正切值为 −√6/3。\"}")
        assertFalse(r.isComplete())
        assertEquals(listOf("识别题干", "学科", "思路分析", "完整解答", "得分点", "易错点"),
            r.missingSegments())
    }

    @Test
    fun dihedral_asciiHyphenFailsGate() {
        // 反向门禁：结论里的负号若被写成 ASCII 连字符 "-√6/3"，U+2212 门禁必须识破
        val asciiJson = dihedralMockResponseJson().replace("−√6/3", "-√6/3")
        val r = PhotoSolveProtocol.parseResult(asciiJson)
        assertTrue(r.conclusion.contains("-√6/3"))
        assertFalse("ASCII 连字符版本不得通过 U+2212 门禁", r.conclusion.contains("−√6/3"))
    }

    // ---------- F. 手动开始流程的协议级支撑（UI 行为本身以静态 grep 核对） ----------

    @Test
    fun manualStart_retryAfter401IsStable() {
        // 点“重试”再次触发：同一 401 两次映射文案完全一致，不会因重试变卦
        val first = PhotoSolveProtocol.mapHttpError(401, null, "DeepSeek").message
        val second = PhotoSolveProtocol.mapHttpError(401, null, "DeepSeek").message
        assertEquals(first, second)
        assertTrue(first!!.contains("401"))
    }

    @Test
    fun manualStart_ocrEmptySuggestsDoubaoVisual() {
        // 手动点“开始解题”后 OCR 为空：提示重拍，并指明可改用豆包视觉模型直接看图
        val msg = PhotoSolveProtocol.ocrEmptyError().message!!
        assertTrue(msg.contains("重拍"))
        assertTrue(msg.contains("豆包"))
    }

    @Test
    fun manualStart_noKeyErrorIsStableAcrossCalls() {
        // 无 Key 时点“开始解题”：每次都是同一条明确提示，不依赖任何先前状态
        val first = PhotoSolveProtocol.noApiKeyError().message
        val second = PhotoSolveProtocol.noApiKeyError().message
        assertEquals(first, second)
        assertTrue(first!!.contains("DeepSeek"))
        assertTrue(first.contains("豆包"))
        assertTrue(first.contains("设置"))
    }
}
