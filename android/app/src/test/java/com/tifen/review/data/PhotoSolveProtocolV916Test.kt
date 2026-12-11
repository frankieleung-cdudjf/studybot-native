// StudyBot v9.16 Lane D — 拍照解题模拟 Key 自测继续覆盖（JVM，不联网、不用真实 Key）。
//
// 在 v9.15（199 个：10 + 20 + 29 + 27 + 23 + 46 + 44）基础上新增 43 个用例，
// 全部针对 origin/main（0895d78）编写——v9.14 的 4 项修复已合入主线，
// 本文件在修复后代码上真实跑过（见 docs-v916-photosolve-laneD.md）：
// ① DeepSeek / 豆包双 Key 异常路径矩阵：同一状态码在两路的文案异同
//    （401/402/429 与服务商无关、404 两路分叉）、专属分支不得被服务端
//    body 带偏的交叉污染门禁（402 体里写限流、429 体里写余额不足、
//    401 体里写 insufficient_quota 均不得改变定性）、403/502/503 默认分支；
// ② 断网 / 错 Key / 超时 / 限流组合序列：多次尝试按顺序记录错误、
//    恢复后成功可解析；UnknownHost / ConnectException 归类、
//    SocketTimeoutException 空 message、"timeout" 与 "reset" 并存时超时优先；
// ③ 截图那道立体几何题（直三棱柱二面角）七段结构续补：结论精确字符串、
//    U+2212 负号码点断言、锐角中间值与最终取负的区分、钝角四处在位、
//    题干条件齐全、步骤序号前缀、带花括号前言的包裹解析、豆包信封路、
//    单段缺失清单、"−√6/3" 出现次数；
// ④ 手动开始流程的守卫顺序模拟：复刻 PhotoSolveService.solve() 的纯协议
//    守卫链（Key 为空 → 模拟 Key 直通 → DeepSeek 才查 OCR），
//    覆盖空白 Key、豆包免 OCR、模拟 Key 跳过 OCR 门、全部错误文案两两不同、
//    重试文案稳定（Compose/SwiftUI 的“不自动开始”本身是 UI 行为，
//    JVM 测不到，以静态 grep 核对，见文档第 3 节）。
// 假 Key 说明：本文件只用 "TEST-MOCK" 哨兵常量名义与模拟服务端 body 字符串，
// 不含任何真实 Key；不联网、不索要真实 Key。18 道三电荷题、v8.3 文件、语文均未动。

package com.tifen.review.data

import java.io.IOException
import java.net.ConnectException
import java.net.SocketTimeoutException
import java.net.UnknownHostException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV916Test {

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

    /**
     * 多次尝试序列：按顺序逐个尝试，记录每次失败的错误文案，首次成功即返回
     * （结果 + 此前失败文案列表）；全部失败则抛 AssertionError 并列出全部文案。
     * 用于覆盖“断网→错 Key→超时→限流→成功”等真实使用中连续遇到的失败组合。
     */
    private fun attemptSequence(
        provider: String,
        attempts: List<Pair<Int, String>>
    ): Pair<PhotoSolveResult, List<String>> {
        val errors = mutableListOf<String>()
        for ((status, body) in attempts) {
            try {
                return simulateServiceResponse(provider, status, body) to errors
            } catch (e: PhotoSolveException) {
                errors.add(e.message ?: "")
            }
        }
        throw AssertionError("全部尝试均失败，错误依次为：$errors")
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

    /**
     * 复刻 PhotoSolveService.solve() 的纯协议守卫链（不含 Android 类，不读图、不调网）：
     * Key trim 后为空 → noApiKey；模拟 Key 直通（跳过 OCR 门，见 Service 注释）；
     * 非豆包且 OCR 为空 → ocrEmpty；否则放行（返回 "proceed"）。
     * 读图压缩一步在 Service 里先于模拟 Key，但那是 Android Bitmap 流程，JVM 测不到。
     */
    private fun simulateSolveGuards(apiKey: String, ocrText: String, provider: String): String {
        val key = apiKey.trim()
        if (key.isEmpty()) throw PhotoSolveProtocol.noApiKeyError()
        if (key == PhotoSolveProtocol.MOCK_SENTINEL_KEY) return "mock"
        if (provider != "豆包" && ocrText.isBlank()) throw PhotoSolveProtocol.ocrEmptyError()
        return "proceed"
    }

    private fun countOccurrences(text: String, needle: String): Int =
        if (needle.isEmpty()) 0 else text.split(needle).size - 1

    // ---------- A. DeepSeek / 豆包双 Key 异常路径矩阵 ----------

    @Test
    fun dualKey_401MessageIsProviderIndependent() {
        // 401 定性与服务商无关：两路文案完全相同，都是“Key 无效或已过期”
        val deepSeek = PhotoSolveProtocol.mapHttpError(401, null, "DeepSeek").message!!
        val doubao = PhotoSolveProtocol.mapHttpError(401, null, "豆包").message!!
        assertEquals(deepSeek, doubao)
        assertTrue(deepSeek.contains("401"))
        assertTrue(deepSeek.contains("Key"))
    }

    @Test
    fun dualKey_402MessageIsProviderIndependent() {
        val deepSeek = PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek").message!!
        val doubao = PhotoSolveProtocol.mapHttpError(402, null, "豆包").message!!
        assertEquals(deepSeek, doubao)
        assertTrue(deepSeek.contains("402"))
        assertTrue(deepSeek.contains("余额不足"))
    }

    @Test
    fun dualKey_429MessageIsProviderIndependent() {
        val deepSeek = PhotoSolveProtocol.mapHttpError(429, null, "DeepSeek").message!!
        val doubao = PhotoSolveProtocol.mapHttpError(429, null, "豆包").message!!
        assertEquals(deepSeek, doubao)
        assertTrue(deepSeek.contains("429"))
        assertTrue(deepSeek.contains("限流"))
    }

    @Test
    fun dualKey_404MessagesDifferByProvider() {
        // 404 是唯一分叉的状态码：豆包须给 ep- 接入点提示，DeepSeek 绝不能给
        val deepSeek = PhotoSolveProtocol.mapHttpError(404, null, "DeepSeek").message!!
        val doubao = PhotoSolveProtocol.mapHttpError(404, null, "豆包").message!!
        assertNotEquals("404 文案在两路必须不同", deepSeek, doubao)
        assertTrue(deepSeek.contains("404"))
        assertFalse("DeepSeek 404 不得出现豆包接入点提示，实际=$deepSeek", deepSeek.contains("ep-"))
        assertTrue(doubao.contains("404"))
        assertTrue(doubao.contains("ep-"))
        assertTrue(doubao.contains("接入点"))
    }

    @Test
    fun dualKey_402BodySayingRateLimitDoesNotFlipToLimited() {
        // 交叉污染门禁：402 的服务端 body 里写限流，也不得把定性带偏为限流
        val body = """{"error":{"message":"rate limit exceeded, slow down"}}"""
        for (provider in listOf("DeepSeek", "豆包")) {
            val msg = PhotoSolveProtocol.mapHttpError(402, body, provider).message!!
            assertTrue("$provider 402 仍须是余额不足，实际=$msg", msg.contains("余额不足"))
            assertFalse(msg.contains("限流"))
            assertFalse(msg.contains("rate limit"))
        }
    }

    @Test
    fun dualKey_429BodySayingInsufficientBalanceDoesNotFlipToBalance() {
        // 交叉污染门禁：429 的服务端 body 里写余额不足，也不得把定性带偏为余额不足
        val body = """{"error":{"message":"insufficient balance, please recharge"}}"""
        for (provider in listOf("DeepSeek", "豆包")) {
            val msg = PhotoSolveProtocol.mapHttpError(429, body, provider).message!!
            assertTrue("$provider 429 仍须是限流，实际=$msg", msg.contains("限流"))
            assertFalse(msg.contains("余额不足"))
            assertFalse(msg.contains("insufficient"))
        }
    }

    @Test
    fun dualKey_401BodySayingInsufficientQuotaDoesNotFlipToBalance() {
        // 401 体里写 insufficient_quota（余额类措辞）时，仍须是“Key 无效”，不得串成 402
        val body = """{"error":{"message":"insufficient_quota"}}"""
        for (provider in listOf("DeepSeek", "豆包")) {
            val msg = PhotoSolveProtocol.mapHttpError(401, body, provider).message!!
            assertTrue(msg.contains("401"))
            assertTrue(msg.contains("Key"))
            assertFalse(msg.contains("余额不足"))
            assertFalse(msg.contains("insufficient_quota"))
        }
    }

    @Test
    fun dualKey_403DefaultBranchKeepsServerMsgBothProviders() {
        // 403 走默认分支：两路都保留状态码与服务端信息，文案格式一致
        val body = """{"error":{"message":"forbidden"}}"""
        for (provider in listOf("DeepSeek", "豆包")) {
            val msg = PhotoSolveProtocol.mapHttpError(403, body, provider).message!!
            assertTrue(msg.contains("HTTP 403"))
            assertTrue(msg.contains("forbidden"))
            assertTrue(msg.startsWith("接口返回异常：HTTP 403：forbidden"))
        }
    }

    @Test
    fun dualKey_502And503DefaultBranch() {
        val badGateway = PhotoSolveProtocol.mapHttpError(
            502, """{"error":{"message":"Bad Gateway"}}""", "DeepSeek").message!!
        assertTrue(badGateway.contains("HTTP 502：Bad Gateway"))
        val unavailable = PhotoSolveProtocol.mapHttpError(
            503, """{"error":{"message":"Service Unavailable"}}""", "豆包").message!!
        assertTrue(unavailable.contains("HTTP 503：Service Unavailable"))
        assertNotEquals("502 与 503 文案必须不同", badGateway, unavailable)
    }

    @Test
    fun dualKey_400EmptyBodyFallsBackToStatusOnly() {
        // 400 且 body 为空：默认分支只剩状态码，末尾不得多一个空冒号段
        for (provider in listOf("DeepSeek", "豆包")) {
            val msg = PhotoSolveProtocol.mapHttpError(400, null, provider).message!!
            assertTrue(msg.contains("HTTP 400"))
            assertFalse("空 body 时不得出现“HTTP 400：”，实际=$msg", msg.contains("HTTP 400："))
        }
    }

    // ---------- B. 断网 / 错 Key / 超时 / 限流组合序列 ----------

    @Test
    fun combo_429Then401Then200Success() {
        // 先限流、再错 Key、最后成功：前两次错误按顺序记录、互不相同，第三次解析完整
        val (result, errors) = attemptSequence("DeepSeek", listOf(
            429 to """{"error":{"message":"rate limit exceeded"}}""",
            401 to """{"error":{"message":"Incorrect API key provided"}}""",
            200 to envelopeWith(PhotoSolveProtocol.mockResponseJson())
        ))
        assertEquals(2, errors.size)
        assertTrue("第一次须是限流，实际=${errors[0]}", errors[0].contains("限流"))
        assertTrue("第二次须是 Key 错误，实际=${errors[1]}", errors[1].contains("401"))
        assertNotEquals(errors[0], errors[1])
        assertTrue(result.isComplete())
    }

    @Test
    fun combo_offlineThenWrongKeyAreDifferentErrors() {
        // 断网（无状态码，走 IOException 分类）与恢复后的错 Key 是两种错误，指导语不同
        val offline = PhotoSolveProtocol.classifyIOException(
            UnknownHostException("api.deepseek.com")).message!!
        assertTrue(offline.contains("网络"))
        assertFalse(offline.contains("超时"))
        val wrongKey = expectErrorMessage {
            simulateServiceResponse("DeepSeek", 401,
                """{"error":{"message":"Incorrect API key provided"}}""")
        }
        assertTrue(wrongKey.contains("401"))
        assertTrue(wrongKey.contains("Key"))
        assertNotEquals(offline, wrongKey)
        assertFalse("断网文案不得提 Key", offline.contains("Key"))
        assertFalse("错 Key 文案不得写成网络错误", wrongKey.contains("网络连接失败"))
    }

    @Test
    fun combo_timeoutThenSuccess() {
        // 超时一次、重试成功：超时文案与超时专用文案一致，重试后解析完整
        val timeout = PhotoSolveProtocol.classifyIOException(
            SocketTimeoutException("Read timed out")).message!!
        assertTrue(timeout.contains("超时"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, timeout)
        val (result, errors) = attemptSequence("豆包", listOf(
            200 to envelopeWith(PhotoSolveProtocol.mockResponseJsonFor("物理"))
        ))
        assertTrue(errors.isEmpty())
        assertTrue(result.isComplete())
        assertEquals("物理", result.subject)
    }

    @Test
    fun combo_429TwiceThenSuccess() {
        // 连续两次限流：文案完全相同、稳定可重试，第三次成功
        val (result, errors) = attemptSequence("豆包", listOf(
            429 to """{"error":{"message":"rate limit exceeded"}}""",
            429 to """{"error":{"message":"slow down"}}""",
            200 to envelopeWith(PhotoSolveProtocol.mockResponseJsonFor("化学"))
        ))
        assertEquals(2, errors.size)
        assertEquals("同一 429 两次映射文案必须完全一致", errors[0], errors[1])
        assertTrue(errors[0].contains("限流"))
        assertTrue(result.isComplete())
        assertEquals("化学", result.subject)
    }

    @Test
    fun combo_429ThenEmptyChoicesIsDifferentError() {
        // 重试后限流消失、却拿到空 choices：第二次错误须是“为空”，不是限流
        val first = expectErrorMessage {
            simulateServiceResponse("DeepSeek", 429,
                """{"error":{"message":"rate limit exceeded"}}""")
        }
        assertTrue(first.contains("限流"))
        val second = expectErrorMessage {
            simulateServiceResponse("DeepSeek", 200, """{"choices":[]}""")
        }
        assertTrue("空 choices 须报“为空”，实际=$second", second.contains("为空"))
        assertFalse(second.contains("限流"))
        assertNotEquals(first, second)
    }

    @Test
    fun combo_deepSeek402ThenDoubao429Distinct() {
        // 双 Key 组合：DeepSeek 余额不足、切到豆包又遇限流，两次定性互不相同
        val balance = PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek").message!!
        val limited = PhotoSolveProtocol.mapHttpError(429, null, "豆包").message!!
        assertTrue(balance.contains("余额不足"))
        assertFalse(balance.contains("限流"))
        assertTrue(limited.contains("限流"))
        assertFalse(limited.contains("余额不足"))
        assertNotEquals(balance, limited)
    }

    @Test
    fun combo_unknownHostIsNetworkNotTimeout() {
        val msg = PhotoSolveProtocol.classifyIOException(
            UnknownHostException("api.deepseek.com")).message!!
        assertTrue(msg.contains("网络"))
        assertTrue(msg.contains("api.deepseek.com"))
        assertFalse(msg.contains("超时"))
    }

    @Test
    fun combo_connectRefusedIsNetworkNotTimeout() {
        val msg = PhotoSolveProtocol.classifyIOException(
            ConnectException("Connection refused")).message!!
        assertTrue(msg.contains("网络"))
        assertTrue(msg.contains("Connection refused"))
        assertFalse(msg.contains("超时"))
    }

    @Test
    fun combo_socketTimeoutNullMessageIsTimeout() {
        // SocketTimeoutException 本身即超时：message 为 null 也不得回落为网络错误
        val msg = PhotoSolveProtocol.classifyIOException(
            SocketTimeoutException(null as String?)).message!!
        assertTrue(msg.contains("超时"))
        assertFalse(msg.contains("网络连接失败"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    @Test
    fun combo_timeoutKeywordWinsOverReset() {
        // message 同时含 "timeout" 与 "reset"：超时分支优先，不得误判为普通网络错误
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("connection reset after timeout")).message!!
        assertTrue(msg.contains("超时"))
        assertFalse(msg.contains("网络连接失败"))
    }

    @Test
    fun combo_timedOutWhileConnectingIsTimeout() {
        val msg = PhotoSolveProtocol.classifyIOException(
            IOException("Read timed out while connecting")).message!!
        assertTrue(msg.contains("超时"))
        assertEquals(PhotoSolveProtocol.timeoutError().message, msg)
    }

    // ---------- C. 截图立体几何题：七段结构续补 ----------
    // 与 v9.15 同一份模拟返回文本：直三棱柱 ABC-A1B1C1，AB=AC=2，AA1=3，
    // ∠BAC=90°，D 为 BC 中点，求二面角 A1-BD-C1 的正切值，
    // 结论 −√6/3（U+2212），二面角为钝角。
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
    fun dihedral_conclusionExactString() {
        // 结论与主聊天一致：二面角为钝角、正切 −√6/3，一字不差
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
    }

    @Test
    fun dihedral_minusSignIsUnicodeMinusU2212() {
        // 负号必须是 U+2212（−），不是 ASCII 连字符（-）：码点级断言
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        val idx = r.conclusion.indexOf('√')
        assertTrue("结论须含 √，实际=${r.conclusion}", idx > 0)
        val minus = r.conclusion[idx - 1]
        assertEquals("结论中 √ 前的负号码点须为 U+2212，实际=U+%04X".format(minus.code),
            0x2212, minus.code)
        assertFalse(r.conclusion.contains("-√6/3"))
    }

    @Test
    fun dihedral_acuteIntermediateHasNoMinus() {
        // 第3步是锐角中间值 tan∠A1EA=√6/3（不带负号），取负只发生在第4步与结论
        val steps = PhotoSolveProtocol.parseResult(dihedralMockResponseJson()).solutionSteps
        assertTrue(steps[2].contains("tan∠A1EA=√6/3"))
        assertFalse("第3步是锐角中间值，不得提前带负号，实际=${steps[2]}",
            steps[2].contains("−√6/3"))
        assertFalse(steps[2].contains("钝角"))
    }

    @Test
    fun dihedral_obtuseMentionedInFourPlaces() {
        // “钝角”须在第4步、结论、得分点3、易错点1 四处同时在位，缺一处即断链
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertTrue(r.solutionSteps[3].contains("钝角"))
        assertTrue(r.conclusion.contains("钝角"))
        assertTrue(r.scorePoints[2].contains("钝角"))
        assertTrue(r.pitfalls[0].contains("钝角"))
    }

    @Test
    fun dihedral_questionContainsAllGivens() {
        // 题干条件齐全：边长、棱长、直角、中点、所求，缺一不可
        val q = PhotoSolveProtocol.parseResult(dihedralMockResponseJson()).question
        assertTrue(q.contains("AB=AC=2"))
        assertTrue(q.contains("AA1=3"))
        assertTrue(q.contains("∠BAC=90°"))
        assertTrue(q.contains("D 为 BC 的中点"))
        assertTrue(q.contains("二面角 A1-BD-C1"))
        assertTrue(q.contains("正切值"))
    }

    @Test
    fun dihedral_analysisNamesDihedralAndPlaneAngle() {
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertTrue(r.analysis.contains("二面角"))
        assertTrue(r.analysis.contains("平面角"))
        assertTrue(r.analysis.contains("钝角"))
    }

    @Test
    fun dihedral_stepsNumberedInOrder() {
        // 四步须按“第1步：”至“第4步：”顺序编号，不得乱序、不得缺号
        val steps = PhotoSolveProtocol.parseResult(dihedralMockResponseJson()).solutionSteps
        assertEquals(4, steps.size)
        for (i in steps.indices) {
            assertTrue("第 ${i + 1} 步须以“第${i + 1}步：”开头，实际=${steps[i]}",
                steps[i].startsWith("第${i + 1}步："))
        }
    }

    @Test
    fun dihedral_proseWithBracesStillParsesComplete() {
        // 模型前言带花括号（如“本题考查 {二面角} 的求法”）时仍须抠出完整 JSON、
        // 七段齐全、结论仍为 −√6/3（v9.7 extractJsonObject 修复在二面角内容上的复核）
        val wrapped = "本题考查 {二面角} 的求法，下面给出解析：\n" +
            dihedralMockResponseJson() + "\n以上是完整解析。"
        val r = PhotoSolveProtocol.parseResult(wrapped)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
    }

    @Test
    fun dihedral_viaDoubaoEnvelope() {
        // 豆包路（图文信封）与 DeepSeek 路同一解析路径：整包解析后结论仍为 −√6/3
        val r = simulateServiceResponse("豆包", 200, envelopeWith(dihedralMockResponseJson()))
        assertTrue(r.isComplete())
        assertEquals("数学", r.subject)
        assertTrue(r.conclusion.contains("钝角"))
        assertTrue(r.conclusion.contains("−√6/3"))
        assertEquals(4, r.solutionSteps.size)
    }

    @Test
    fun dihedral_missingOnlyPitfalls() {
        // 只缺易错点：缺失清单须恰好是 ["易错点"]，结论仍保留 −√6/3
        val json = """
        {"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。",
        "subject":"数学",
        "analysis":"二面角问题：先找二面角的平面角，再在直角三角形中求正切；注意判断钝角，符号取负。",
        "solution_steps":["第1步：取 BD 中点 E，连 AE、A1E。","第2步：由三垂线定理，∠A1EA 即为二面角 A1-BD-C1 的平面角。","第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。","第4步：由图可知二面角 A1-BD-C1 为钝角，故其正切值取负。"],
        "conclusion":"二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。",
        "score_points":["得分点1：作出二面角的平面角并说明依据（4 分）","得分点2：求出 AE=√6/2 与 tan 值 √6/3（4 分）","得分点3：判断钝角、正切值取负 −√6/3（4 分）"]}
        """.trimIndent()
        val r = PhotoSolveProtocol.parseResult(json)
        assertFalse(r.isComplete())
        assertEquals(listOf("易错点"), r.missingSegments())
        assertEquals("二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。", r.conclusion)
    }

    @Test
    fun dihedral_missingOnlySteps() {
        // 只缺完整解答：缺失清单须恰好是 ["完整解答"]，其余段不受影响
        val json = """
        {"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。",
        "subject":"数学",
        "analysis":"二面角问题：先找二面角的平面角，再在直角三角形中求正切；注意判断钝角，符号取负。",
        "conclusion":"二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。",
        "score_points":["得分点1：作出二面角的平面角并说明依据（4 分）","得分点2：求出 AE=√6/2 与 tan 值 √6/3（4 分）","得分点3：判断钝角、正切值取负 −√6/3（4 分）"],
        "pitfalls":["易错点1：只算出锐角正切 √6/3，漏判钝角符号","易错点2：平面角找错位置，直接用异面直线夹角代替二面角"]}
        """.trimIndent()
        val r = PhotoSolveProtocol.parseResult(json)
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答"), r.missingSegments())
        assertTrue(r.conclusion.contains("−√6/3"))
    }

    @Test
    fun dihedral_negativeTanOccurrenceCount() {
        // "−√6/3" 在七段中恰好出现 2 次（结论 1 次、得分点3 1 次）；
        // 易错点1 只提正值 √6/3，不得带负号（否则“漏判符号”的坑就不存在了）
        val r = PhotoSolveProtocol.parseResult(dihedralMockResponseJson())
        assertEquals(1, countOccurrences(r.conclusion, "−√6/3"))
        assertEquals(1, countOccurrences(r.scorePoints[2], "−√6/3"))
        assertEquals(0, countOccurrences(r.solutionSteps[2], "−√6/3"))
        assertTrue(r.pitfalls[0].contains("√6/3"))
        assertEquals(0, countOccurrences(r.pitfalls[0], "−√6/3"))
        val whole = r.question + r.analysis + r.solutionSteps.joinToString("") +
            r.conclusion + r.scorePoints.joinToString("") + r.pitfalls.joinToString("")
        assertEquals(2, countOccurrences(whole, "−√6/3"))
    }

    // ---------- D. 手动开始流程：守卫顺序模拟 ----------

    @Test
    fun manualStart_blankKeyBeatsEmptyOcrOnDeepSeek() {
        // Key 为空且 OCR 为空：先报无 Key，不得报 OCR 为空（守卫顺序：Key 检查在先）
        val msg = expectErrorMessage { simulateSolveGuards("", "", "DeepSeek") }
        assertTrue(msg.contains("尚未配置"))
        assertTrue(msg.contains("DeepSeek"))
        assertFalse(msg.contains("重拍"))
    }

    @Test
    fun manualStart_whitespaceOnlyKeyIsNoKey() {
        // 全是空格的 Key：trim 后为空，同样报无 Key
        val msg = expectErrorMessage { simulateSolveGuards("   ", "已知函数 f(x) = x²", "DeepSeek") }
        assertTrue(msg.contains("尚未配置"))
    }

    @Test
    fun manualStart_deepSeekEmptyOcrIsOcrError() {
        // 有 Key、DeepSeek、OCR 为空：报 OCR 为空、提示重拍并指明豆包视觉模型
        val msg = expectErrorMessage {
            simulateSolveGuards("sk-mock-key", "", "DeepSeek")
        }
        assertTrue(msg.contains("重拍"))
        assertTrue(msg.contains("豆包"))
    }

    @Test
    fun manualStart_doubaoEmptyOcrProceeds() {
        // 有 Key、豆包、OCR 为空：豆包直接看图，放行，不报 OCR 错误
        assertEquals("proceed", simulateSolveGuards("sk-mock-key", "", "豆包"))
        assertEquals("proceed", simulateSolveGuards("sk-mock-key", "   ", "豆包"))
    }

    @Test
    fun manualStart_deepSeekWithOcrProceeds() {
        assertEquals("proceed",
            simulateSolveGuards("sk-mock-key", "直三棱柱 ABC-A1B1C1，求二面角正切值。", "DeepSeek"))
    }

    @Test
    fun manualStart_blankKeyBeatsEmptyOcrOnDoubao() {
        // Key 为空时即使豆包也免不了无 Key 错误：Key 检查先于服务商分支
        val msg = expectErrorMessage { simulateSolveGuards("", "", "豆包") }
        assertTrue(msg.contains("尚未配置"))
        assertFalse(msg.contains("重拍"))
    }

    @Test
    fun manualStart_mockKeySkipsOcrGateOnDeepSeek() {
        // 模拟 Key（TEST-MOCK）在 Service 里先于 OCR 检查直通：DeepSeek + OCR 为空也不报错
        assertEquals("mock", simulateSolveGuards(PhotoSolveProtocol.MOCK_SENTINEL_KEY, "", "DeepSeek"))
        assertEquals("mock", simulateSolveGuards(PhotoSolveProtocol.MOCK_SENTINEL_KEY, "", "豆包"))
    }

    @Test
    fun manualStart_mockKeyWithWhitespaceStillSkipsOcrGate() {
        // 模拟 Key 前后带空格：trim 后命中哨兵，同样直通（Service 先 trim 再比对）
        assertEquals("mock",
            simulateSolveGuards("  ${PhotoSolveProtocol.MOCK_SENTINEL_KEY}  ", "", "DeepSeek"))
    }

    @Test
    fun manualStart_allErrorMessagesArePairwiseDistinct() {
        // 全部错误类型文案两两不同：用户看到的每一种失败都有唯一说法，不会混淆
        val messages = listOf(
            PhotoSolveProtocol.noApiKeyError().message!!,
            PhotoSolveProtocol.ocrEmptyError().message!!,
            PhotoSolveProtocol.timeoutError().message!!,
            PhotoSolveProtocol.networkError("断网").message!!,
            PhotoSolveProtocol.badResponseError("返回内容为空").message!!,
            PhotoSolveProtocol.mapHttpError(401, null, "DeepSeek").message!!,
            PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek").message!!,
            PhotoSolveProtocol.mapHttpError(429, null, "DeepSeek").message!!,
            PhotoSolveProtocol.mapHttpError(404, null, "豆包").message!!,
            PhotoSolveProtocol.mapHttpError(404, null, "DeepSeek").message!!,
            PhotoSolveProtocol.mapHttpError(500, """{"error":{"message":"boom"}}""", "DeepSeek").message!!
        )
        assertEquals("11 种错误文案须全部不同，实际去重后=${messages.toSet().size}",
            messages.size, messages.toSet().size)
    }

    @Test
    fun manualStart_retryErrorMessagesAreStable() {
        // 点“重试”再次触发同一失败：429 / 402 / 超时 / OCR 为空四种文案两次完全一致
        assertEquals(
            PhotoSolveProtocol.mapHttpError(429, null, "豆包").message,
            PhotoSolveProtocol.mapHttpError(429, null, "豆包").message)
        assertEquals(
            PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek").message,
            PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek").message)
        assertEquals(
            PhotoSolveProtocol.timeoutError().message,
            PhotoSolveProtocol.timeoutError().message)
        assertEquals(
            PhotoSolveProtocol.ocrEmptyError().message,
            PhotoSolveProtocol.ocrEmptyError().message)
    }
}
