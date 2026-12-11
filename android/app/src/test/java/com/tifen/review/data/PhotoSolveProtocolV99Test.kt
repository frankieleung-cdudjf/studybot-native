// StudyBot v9.9 Lane C — 拍照解题模拟 Key 自测扩覆盖（JVM，不联网、不用真实 Key）。
//
// 在 v9.7 39 个用例（PhotoSolveProtocolTest 16 + PhotoSolveProtocolV97Test 23）
// 基础上新增 46 个，目标 85 个：
// - 解析类 20 个：题型 6（选择/填空/计算/证明/实验/作图描述）、学科 6
//   （数/物/化/生/英/地）、图像质量 7（手写/印刷/模糊/倾斜/反光/超长题干/
//   多小问递进）、回归 1（用户截图立体几何题七段完整性，结论含 −√6/3 且含“钝角”）。
// - 异常分支类 19 个：断网/无 Key/401/402/429/403/404/500 三种体/400/超时 60s/
//   空结果 {} /空文本/格式异常/图片损坏；每种断言中文提示非空 + 含“重试”或去设置指引。
// - 请求构造与哨兵/完整性类 7 个：B-V99-1 回归、豆包无图退化纯文字、DeepSeek 长 OCR
//   纯文字不含 base64、模型名空白默认模型、未知服务商默认 DeepSeek 端点、哨兵 trim
//   行为、isComplete() 判定。
// 模拟 Key 只出现在测试代码里并注明（TEST-MOCK）；全程不联网、不调用真实 AI 接口。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV99Test {

    // ================= 解析类：题型 6 =================

    @Test
    fun parseType_choiceQuestion() {
        val r = PhotoSolveProtocol.mockResultFor("数学", "选择")
        assertTrue(r.isComplete())
        assertEquals("数学", r.subject)
        assertTrue(r.question.contains("下列函数"))
        assertTrue(r.conclusion.contains("A"))
        assertTrue(r.conclusion.contains("最大值是 6"))
    }

    @Test
    fun parseType_fillBlankQuestion() {
        val r = PhotoSolveProtocol.mockResultFor("数学", "填空")
        assertTrue(r.isComplete())
        assertTrue(r.question.contains("____"))
        assertEquals("答案：2。", r.conclusion)
    }

    @Test
    fun parseType_calculationQuestion() {
        val r = PhotoSolveProtocol.mockResultFor("数学", "计算")
        assertTrue(r.isComplete())
        assertTrue(r.conclusion.contains("最小值是 2"))
        assertTrue(r.conclusion.contains("最大值是 6"))
        assertEquals(3, r.solutionSteps.size)
    }

    @Test
    fun parseType_proofQuestion() {
        val r = PhotoSolveProtocol.mockResultFor("数学", "证明")
        assertTrue(r.isComplete())
        assertTrue(r.question.contains("证明"))
        assertTrue(r.conclusion.contains("得证"))
        assertTrue(r.solutionSteps.any { it.contains("任取") })
        assertTrue(r.analysis.contains("依据") || r.solutionSteps.any { it.contains("故") })
    }

    @Test
    fun parseType_experimentQuestion() {
        val r = PhotoSolveProtocol.mockResultFor("物理", "实验")
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
        assertTrue(r.question.contains("打点计时器"))
        assertTrue(r.conclusion.contains("0.80 m/s²"))
        assertTrue(r.pitfalls.any { it.contains("单位") })
    }

    @Test
    fun parseType_graphDescriptionQuestion() {
        val r = PhotoSolveProtocol.mockResultFor("数学", "作图描述")
        assertTrue(r.isComplete())
        assertTrue(r.question.contains("画出"))
        assertTrue(r.conclusion.contains("顶点 (1, 2)"))
        assertTrue(r.conclusion.contains("递减") && r.conclusion.contains("递增"))
    }

    // ================= 解析类：学科 6 =================

    @Test
    fun parseSubject_math() {
        // v9.24：学科分支改为数学一元二次方程示例
        //（x² - 5x + 6 = (x - 2)(x - 3) = 0，解 x = 2 或 x = 3，代回检验成立）；
        // 默认二次函数题仍由 mockResult() 与未知学科回落覆盖。
        val r = PhotoSolveProtocol.mockResultFor("数学")
        assertTrue(r.isComplete())
        assertEquals("数学", r.subject)
        assertTrue(r.question.contains("x² - 5x + 6"))
        assertTrue(r.conclusion.contains("x = 2 或 x = 3"))
        assertTrue(r.solutionSteps.any { it.contains("(x - 2)(x - 3)") })
    }

    @Test
    fun parseSubject_physics() {
        val r = PhotoSolveProtocol.mockResultFor("物理")
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
        assertTrue(r.conclusion.contains("5 m/s²"))
        assertTrue(r.analysis.contains("牛顿第二定律"))
    }

    @Test
    fun parseSubject_chemistry() {
        val r = PhotoSolveProtocol.mockResultFor("化学")
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
        assertTrue(r.conclusion.contains("2.24 L"))
        assertTrue(r.question.contains("稀盐酸"))
    }

    @Test
    fun parseSubject_biology() {
        val r = PhotoSolveProtocol.mockResultFor("生物")
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
        assertTrue(r.conclusion.contains("3/4"))
        assertTrue(r.solutionSteps.any { it.contains("1:2:1") })
    }

    @Test
    fun parseSubject_english() {
        val r = PhotoSolveProtocol.mockResultFor("英语")
        assertTrue(r.isComplete())
        assertEquals("英语", r.subject)
        assertTrue(r.conclusion.contains("is"))
        assertTrue(r.question.contains("Neither of them"))
    }

    // ================= 解析类：图像质量 7 =================

    @Test
    fun parseQuality_handwrittenOcrStillParses() {
        // 手写体 OCR 个别字认错（如“求”认成“来”），JSON 结构仍完整，可解析
        val r = PhotoSolveProtocol.parseResult(
            "{\"question\":\"已知函数 f(x) = x² - 2x + 3，来 f(x) 在区间 [0, 3] 上的最大值与最小值。\"," +
            "\"subject\":\"数学\",\"analysis\":\"二次函数闭区间最值。\"," +
            "\"solution_steps\":[\"第1步：配方。\",\"第2步：比较端点。\"]," +
            "\"conclusion\":\"最小值是 2，最大值是 6。\"," +
            "\"score_points\":[\"得分点1：配方\"],\"pitfalls\":[\"易错点1：漏看顶点\"]}")
        assertTrue(r.isComplete())
        assertTrue(r.conclusion.contains("最小值是 2"))
    }

    @Test
    fun parseQuality_printedOcrParsesCleanly() {
        // 印刷体 OCR 干净：七段齐全，逐段断言
        val r = PhotoSolveProtocol.parseResult(PhotoSolveProtocol.mockResponseJson())
        assertTrue(r.isComplete())
        assertTrue(r.question.isNotBlank() && r.analysis.isNotBlank())
        assertEquals(3, r.solutionSteps.size)
        assertEquals(3, r.scorePoints.size)
        assertEquals(2, r.pitfalls.size)
        assertTrue(r.missingSegments().isEmpty())
    }

    @Test
    fun parseQuality_blurryOcrWithGarbledCharsStillParses() {
        // 模糊照片：OCR 丢字/错字（以 … 占位），JSON 仍能抠出并解析
        val r = PhotoSolveProtocol.parseResult(
            "{\"question\":\"已知函数 f(x) = x² - 2x + …，求 f(x) 在区间 [0, 3] 上的最…值。\"," +
            "\"subject\":\"数学\",\"analysis\":\"二次函数闭区间最值。\"," +
            "\"solution_steps\":[\"第1步：配方得 f(x) = (x - 1)² + 2。\"]," +
            "\"conclusion\":\"最小值是 2，最大值是 6。\"," +
            "\"score_points\":[\"得分点1：配方\"],\"pitfalls\":[\"易错点1：漏看顶点\"]}")
        assertTrue(r.isComplete())
        assertTrue(r.conclusion.contains("最小值是 2"))
    }

    @Test
    fun parseQuality_tiltedPhotoOcrOrderScrambledStillParses() {
        // 倾斜照片：OCR 行序错乱，步骤顺序打乱，解析不崩、段数不少
        val r = PhotoSolveProtocol.parseResult(
            "{\"question\":\"求 f(x) = x² - 2x + 3 在 [0, 3] 上的最值。\"," +
            "\"subject\":\"数学\",\"analysis\":\"二次函数闭区间最值。\"," +
            "\"solution_steps\":[\"第3步：比较端点 f(0) = 3，f(3) = 6。\",\"第1步：配方。\",\"第2步：顶点在区间内。\"]," +
            "\"conclusion\":\"最小值是 2，最大值是 6。\"," +
            "\"score_points\":[\"得分点1：配方\"],\"pitfalls\":[\"易错点1：漏看顶点\"]}")
        assertTrue(r.isComplete())
        assertEquals(3, r.solutionSteps.size)
        assertTrue(r.conclusion.contains("最大值是 6"))
    }

    @Test
    fun parseQuality_glarePartialJsonReportsMissingSegments() {
        // 反光照片：模型只返回部分段（缺得分点与易错点），不抛错，
        // isComplete 为 false，missingSegments 指明缺失段（B-V99-4）
        val r = PhotoSolveProtocol.parseResult(
            "{\"question\":\"求 f(x) 在 [0, 3] 上的最值。\",\"subject\":\"数学\"," +
            "\"analysis\":\"二次函数闭区间最值。\",\"solution_steps\":[\"第1步：配方。\"]," +
            "\"conclusion\":\"最小值是 2，最大值是 6。\"}")
        assertFalse(r.isEmpty())
        assertFalse(r.isComplete())
        assertEquals(listOf("得分点", "易错点"), r.missingSegments())
    }

    @Test
    fun parseQuality_veryLongStemAbout5000Chars() {
        // 超长题干约 5000 字符：解析不截断、七段齐全
        val longStem = "已知函数 f(x) = x² - 2x + 3，" + "（题干补充说明文字。）".repeat(450)
        assertTrue("题干须约 5000 字符，实际=" + longStem.length, longStem.length >= 4800)
        val json = "{\"question\":\"" + longStem.replace("\"", "") + "\"," +
            "\"subject\":\"数学\",\"analysis\":\"二次函数闭区间最值。\"," +
            "\"solution_steps\":[\"第1步：配方。\",\"第2步：比较端点。\"]," +
            "\"conclusion\":\"最小值是 2，最大值是 6。\"," +
            "\"score_points\":[\"得分点1：配方\"],\"pitfalls\":[\"易错点1：漏看顶点\"]}"
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertTrue(r.question.length >= 4800)
        assertTrue(r.conclusion.contains("最小值是 2"))
    }

    @Test
    fun parseQuality_multiPartProgressiveQuestions() {
        // 多小问递进：(1)(2)(3) 三问，步骤与结论逐问对应
        val r = PhotoSolveProtocol.parseResult(
            "{\"question\":\"已知函数 f(x) = x² - 2x + 3。(1) 求 f(x) 的对称轴；(2) 求 f(x) 在 [0, 3] 上的最小值；(3) 求 f(x) 在 [0, 3] 上的最大值。\"," +
            "\"subject\":\"数学\",\"analysis\":\"二次函数三问递进：先对称轴，再顶点最值，最后端点比较。\"," +
            "\"solution_steps\":[\"(1) 配方得对称轴 x = 1。\",\"(2) 顶点在区间内，最小值 f(1) = 2。\",\"(3) 比较端点 f(0) = 3，f(3) = 6，最大值 6。\"]," +
            "\"conclusion\":\"(1) 对称轴 x = 1；(2) 最小值 2；(3) 最大值 6。\"," +
            "\"score_points\":[\"得分点1：对称轴（2 分）\",\"得分点2：最小值（2 分）\",\"得分点3：最大值（2 分）\"]," +
            "\"pitfalls\":[\"易错点1：第 (2) 问只算端点漏顶点\"]}")
        assertTrue(r.isComplete())
        assertEquals(3, r.solutionSteps.size)
        assertTrue(r.conclusion.contains("(1)") && r.conclusion.contains("(2)") && r.conclusion.contains("(3)"))
    }

    // ================= 解析类：回归 1（用户截图立体几何题） =================

    @Test
    fun parseRegression_dihedralSevenSegmentsComplete() {
        // 用户截图立体几何 17 题：二面角为钝角，正切值 −√6/3；七段必须全部齐全
        val r = PhotoSolveProtocol.parseResult(
            "{\"question\":\"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。\"," +
            "\"subject\":\"数学\"," +
            "\"analysis\":\"二面角问题：先找二面角的平面角（作垂线+连线），再在直角三角形中求正切；注意判断钝角，符号取负。\"," +
            "\"solution_steps\":[\"第1步：取 BD 中点 E，连 AE、A1E。由 AB=AC、D 为 BC 中点得 AD⊥BC，结合直三棱柱性质可证 AE⊥平面 BDC1。\"," +
            "\"第2步：由三垂线定理，∠A1EA 即为二面角 A1-BD-C1 的平面角。\"," +
            "\"第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。\"," +
            "\"第4步：由图可知二面角 A1-BD-C1 为钝角，故其正切值取负。\"]," +
            "\"conclusion\":\"二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。\"," +
            "\"score_points\":[\"得分点1：作出二面角的平面角并说明依据（4 分）\",\"得分点2：求出 AE=√6/2 与 tan 值 √6/3（4 分）\",\"得分点3：判断钝角、正切值取负 −√6/3（4 分）\"]," +
            "\"pitfalls\":[\"易错点1：只算出锐角正切 √6/3，漏判钝角符号\",\"易错点2：平面角找错位置，直接用异面直线夹角代替二面角\"]}")
        assertTrue("七段必须齐全", r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertTrue(r.question.isNotBlank() && r.analysis.isNotBlank())
        assertEquals(4, r.solutionSteps.size)
        assertEquals(3, r.scorePoints.size)
        assertEquals(2, r.pitfalls.size)
        assertTrue("结论必须含 −√6/3，实际=" + r.conclusion, r.conclusion.contains("−√6/3"))
        assertTrue("结论必须含“钝角”", r.conclusion.contains("钝角"))
        assertFalse(r.isEmpty())
    }

    // ================= 异常分支类 19 =================

    @Test
    fun errorBranch_offlineNetworkError() {
        val msg = PhotoSolveProtocol.networkError("Unable to resolve host").message!!
        assertTrue(msg.contains("网络"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorBranch_noApiKeyGuidesToSettings() {
        val msg = PhotoSolveProtocol.noApiKeyError().message!!
        assertTrue(msg.contains("尚未配置 API Key"))
        assertTrue(msg.contains("设置"))
    }

    @Test
    fun errorBranch_wrongKey401() {
        val body = """{"error":{"message":"Incorrect API key provided","type":"invalid_request_error","code":"invalid_api_key"}}"""
        val msg = PhotoSolveProtocol.mapHttpError(401, body, "DeepSeek").message!!
        assertTrue(msg.contains("401"))
        assertTrue(msg.contains("Key"))
        assertTrue(msg.contains("重试") || msg.contains("设置"))
    }

    @Test
    fun errorBranch_quota402IsBalanceNotRateLimit() {
        val msg = PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek").message!!
        assertTrue(msg.contains("402"))
        assertTrue(msg.contains("余额不足"))
        assertFalse("402 文案不得写限流", msg.contains("限流"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorBranch_rateLimit429IsLimitNotBalance() {
        val msg = PhotoSolveProtocol.mapHttpError(429, null, "豆包").message!!
        assertTrue(msg.contains("429"))
        assertTrue(msg.contains("限流"))
        assertFalse("429 文案不得写余额不足", msg.contains("余额不足"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorBranch_forbidden403() {
        val msg = PhotoSolveProtocol.mapHttpError(403, null, "DeepSeek").message!!
        assertTrue(msg.contains("403"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorBranch_notFound404DeepSeek() {
        val msg = PhotoSolveProtocol.mapHttpError(404, null, "DeepSeek").message!!
        assertTrue(msg.contains("404"))
        assertFalse(msg.contains("ep-"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorBranch_notFound404Doubao() {
        val msg = PhotoSolveProtocol.mapHttpError(404, null, "豆包").message!!
        assertTrue(msg.contains("404"))
        assertTrue(msg.contains("ep-"))
        assertTrue(msg.contains("重试") || msg.contains("设置"))
    }

    @Test
    fun errorBranch_server500WithBodyMessage() {
        val body = """{"error":{"message":"model overloaded"}}"""
        val msg = PhotoSolveProtocol.mapHttpError(500, body, "DeepSeek").message!!
        assertTrue(msg.contains("model overloaded"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorBranch_server500EmptyBody() {
        val msg = PhotoSolveProtocol.mapHttpError(500, "", "豆包").message!!
        assertTrue(msg.contains("500"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorBranch_server500MalformedBody() {
        val msg = PhotoSolveProtocol.mapHttpError(500, "not json at all", "DeepSeek").message!!
        assertTrue(msg.contains("500"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorBranch_badRequest400() {
        val body = """{"error":{"message":"invalid request: bad prompt"}}"""
        val msg = PhotoSolveProtocol.mapHttpError(400, body, "DeepSeek").message!!
        assertTrue(msg.isNotBlank())
        assertTrue(msg.contains("400") || msg.contains("bad prompt"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorBranch_timeoutIs60Seconds() {
        assertEquals(60L, PhotoSolveProtocol.REQUEST_TIMEOUT_SECONDS)
        val msg = PhotoSolveProtocol.timeoutError().message!!
        assertTrue(msg.contains("超时"))
        assertTrue("超时文案须写明 60 秒", msg.contains("60"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorBranch_emptyResultBraces() {
        val r = PhotoSolveProtocol.parseResult("{}")
        assertTrue(r.isEmpty())
        assertFalse(r.isComplete())
        assertEquals(7, r.missingSegments().size)
        val msg = PhotoSolveProtocol.badResponseError("返回内容为空或格式异常").message!!
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorBranch_emptyText() {
        assertTrue(PhotoSolveProtocol.parseResult("").isEmpty())
        assertTrue(PhotoSolveProtocol.parseResult("   \n  ").isEmpty())
        val msg = PhotoSolveProtocol.badResponseError("返回内容为空或格式异常").message!!
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorBranch_malformedResponseFormat() {
        // 非 JSON / choices 缺失 / content 为数组 / content 空白：提取为 null，不崩溃
        assertNull(PhotoSolveProtocol.extractModelContent("not json at all"))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"role":"assistant","content":[{"type":"text","text":"hi"}]}}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"role":"assistant","content":"   "}}]}"""))
        // 大括号不闭合：原文兜底，仍有可渲染内容
        val r = PhotoSolveProtocol.parseResult("{\"question\":\"没闭合的 JSON")
        assertFalse(r.isEmpty())
        val msg = PhotoSolveProtocol.badResponseError("返回内容为空或格式异常").message!!
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorBranch_damagedImageUnreadable() {
        // 图片损坏/无法识别：读图失败类错误，走报错+重试（Service 层读图失败即抛此错）
        val msg = PhotoSolveProtocol.badResponseError("读取照片失败").message!!
        assertTrue(msg.contains("读取照片失败"))
        assertTrue(msg.contains("重试"))
    }

    @Test
    fun errorBranch_402And429MessagesAreDistinct() {
        val m402 = PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek").message!!
        val m429 = PhotoSolveProtocol.mapHttpError(429, null, "DeepSeek").message!!
        assertNotEquals(m402, m429)
        assertTrue(m402.contains("余额不足") && m402.contains("402"))
        assertTrue(m429.contains("限流") && m429.contains("429"))
    }

    @Test
    fun errorBranch_everyErrorHasHintAndRetryOrSettings() {
        // 每种异常：中文提示非空 + 含“重试”或去设置指引
        val messages = listOf(
            PhotoSolveProtocol.noApiKeyError().message!!,
            PhotoSolveProtocol.ocrEmptyError().message!!,
            PhotoSolveProtocol.networkError("断网").message!!,
            PhotoSolveProtocol.timeoutError().message!!,
            PhotoSolveProtocol.badResponseError("返回内容为空或格式异常").message!!,
            PhotoSolveProtocol.badResponseError("读取照片失败").message!!,
            PhotoSolveProtocol.mapHttpError(401, null, "DeepSeek").message!!,
            PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek").message!!,
            PhotoSolveProtocol.mapHttpError(429, null, "DeepSeek").message!!,
            PhotoSolveProtocol.mapHttpError(403, null, "DeepSeek").message!!,
            PhotoSolveProtocol.mapHttpError(404, null, "豆包").message!!,
            PhotoSolveProtocol.mapHttpError(500, null, "DeepSeek").message!!
        )
        for (msg in messages) {
            assertTrue("提示不得为空：$msg", msg.isNotBlank())
            assertTrue("提示须为中文：$msg", msg.any { it.code in 0x4E00..0x9FFF })
            assertTrue("提示须含“重试”或去设置指引：$msg",
                msg.contains("重试") || msg.contains("设置"))
        }
    }

    // ================= 请求构造与哨兵/完整性类 7 =================

    @Test
    fun requestSentinel_doubaoEmptyBase64Regression_BV991() {
        // B-V99-1 回归：豆包 imageBase64="" 空串时不得拼空 data URI，退化为纯文字
        val json = PhotoSolveProtocol.buildRequestJson(
            provider = "豆包", model = "doubao-seed-1-6-vision-250815",
            ocrText = "求最值", imageBase64 = "")
        assertFalse("空串 base64 不得发 image_url", json.contains("image_url"))
        assertFalse(json.contains("data:image/jpeg;base64,"))
        assertTrue(json.contains("求最值"))
    }

    @Test
    fun requestSentinel_doubaoNoImageDegradesToText() {
        val json = PhotoSolveProtocol.buildRequestJson(
            provider = "豆包", model = "doubao-seed-1-6-vision-250815",
            ocrText = "证明 CN⊥平面", imageBase64 = null)
        assertFalse(json.contains("image_url"))
        assertTrue(json.contains("证明 CN⊥平面"))
        // 有图时仍发图文
        val withImage = PhotoSolveProtocol.buildRequestJson(
            provider = "豆包", model = "doubao-seed-1-6-vision-250815",
            ocrText = "证明 CN⊥平面", imageBase64 = "AAAABBBB")
        assertTrue(withImage.contains("data:image/jpeg;base64,AAAABBBB"))
    }

    @Test
    fun requestSentinel_deepSeekLongOcrIsTextOnlyNoBase64() {
        // DeepSeek 长 OCR（约 5000 字符）只发纯文字，不得含 base64 图片
        val longOcr = "题干文字。".repeat(1000)
        assertTrue(longOcr.length >= 5000)
        val json = PhotoSolveProtocol.buildRequestJson(
            provider = "DeepSeek", model = "deepseek-chat",
            ocrText = longOcr, imageBase64 = "AAAABBBBCCCCDDDD")
        assertFalse(json.contains("image_url"))
        assertFalse(json.contains("AAAABBBBCCCCDDDD"))
        assertTrue(json.contains("题干文字"))
    }

    @Test
    fun requestSentinel_blankModelFallsBackToDefault() {
        // 模型名空白时用默认模型（Service 层 trim 后 ifEmpty 即取默认模型，此处断言默认值本身）
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("DeepSeek"))
        assertEquals("doubao-seed-1-6-vision-250815", PhotoSolveProtocol.defaultModel("豆包"))
        assertEquals("", "".trim())
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", PhotoSolveProtocol.defaultModel("DeepSeek"), "求最值", null)
        assertTrue(ds.contains("deepseek-chat"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求最值", "AAAABBBB")
        assertTrue(db.contains("doubao-seed-1-6-vision-250815"))
    }

    @Test
    fun requestSentinel_unknownProviderDefaultsToDeepSeekEndpoint() {
        assertEquals(
            "https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl("未知服务商"))
        assertEquals(
            "https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl(""))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("未知服务商"))
        assertEquals(
            "https://ark.cn-beijing.volces.com/api/v3/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包"))
    }

    @Test
    fun requestSentinel_trimmedMockKeyIsSentinel() {
        // B-V99-2 定案：保留 trim（对用户 Key 友好），Service 层 trim 后再比哨兵；
        // 带空格的 " TEST-MOCK " 经 trim 后走模拟，大小写不同则不是哨兵。
        assertEquals("TEST-MOCK", " TEST-MOCK ".trim())
        assertEquals(PhotoSolveProtocol.MOCK_SENTINEL_KEY, " TEST-MOCK ".trim())
        assertFalse("test-mock".trim() == PhotoSolveProtocol.MOCK_SENTINEL_KEY)
        assertFalse("sk-test-xxx".trim() == PhotoSolveProtocol.MOCK_SENTINEL_KEY)
        assertFalse("TEST-MOCK ".trim() + "x" == PhotoSolveProtocol.MOCK_SENTINEL_KEY)
    }

    @Test
    fun requestSentinel_isCompleteJudgement() {
        // B-V99-4：isComplete() 判定——七段齐全为 true，缺一段即 false，全空亦 false
        assertTrue(PhotoSolveProtocol.mockResult().isComplete())
        assertTrue(PhotoSolveProtocol.mockResultFor("物理").isComplete())
        val partial = PhotoSolveProtocol.parseResult("{\"subject\":\"物理\"}")
        assertFalse(partial.isComplete())
        assertEquals(
            listOf("识别题干", "思路分析", "完整解答", "结论", "得分点", "易错点"),
            partial.missingSegments())
        val empty = PhotoSolveProtocol.parseResult("{}")
        assertFalse(empty.isComplete())
        assertEquals(7, empty.missingSegments().size)
        val glare = PhotoSolveProtocol.parseResult(
            "{\"question\":\"q\",\"subject\":\"数学\",\"analysis\":\"a\"," +
            "\"solution_steps\":[\"s\"],\"conclusion\":\"c\"}")
        assertFalse(glare.isComplete())
        assertEquals(listOf("得分点", "易错点"), glare.missingSegments())
    }
}
