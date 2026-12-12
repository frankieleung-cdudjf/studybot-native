package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.net.SocketTimeoutException

/**
 * StudyBot v9.88 复核线 拍照解题 +40（PS-V988-01..40）。
 * 只用 TEST-MOCK 哨兵与虚构占位（ep-test-988、QUJD），不用真实 Key、不联网。
 * 基线 origin/main 16f9fc6（v9.87 合入）拍照用例 2683（77 个 PhotoSolve*.kt 实数），
 * 合入后预期 2683 + 40 = 2723。
 * 合入目标路径：android/app/src/test/java/com/tifen/review/data/
 */
class PhotoSolveProtocolV988Test {

    @Test fun psV98801_sentinelExactCaseSensitive() {
        assertEquals("TEST-MOCK", PhotoSolveProtocol.MOCK_SENTINEL_KEY)
        assertFalse(PhotoSolveProtocol.MOCK_SENTINEL_KEY == "test-mock")
        assertFalse(PhotoSolveProtocol.MOCK_SENTINEL_KEY.contains(" "))
        assertEquals(60L, PhotoSolveProtocol.REQUEST_TIMEOUT_SECONDS)
        assertEquals(1600, PhotoSolveProtocol.MAX_IMAGE_DIMENSION)
    }

    @Test fun psV98802_defaultModelExactStrings() {
        assertEquals("doubao-seed-1-6-vision-250815", PhotoSolveProtocol.defaultModel("豆包"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("DeepSeek"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("豆包 "))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("DEEPSEEK"))
    }

    @Test fun psV98803_endpointExactUrls() {
        assertEquals("https://ark.cn-beijing.volces.com/api/v3/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包"))
        assertEquals("https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl("DeepSeek"))
        assertEquals("https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl(""))
    }

    @Test fun psV98804_buildRequestSamplingParams() {
        val json = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", "求极限", null)
        assertTrue(json.contains("\"temperature\":0.2"))
        assertTrue(json.contains("\"max_tokens\":4096"))
        assertTrue(json.contains("\"stream\":false"))
        assertTrue(json.contains("\"role\":\"system\""))
        assertTrue(json.contains("\"role\":\"user\""))
    }

    @Test fun psV98805_buildRequestSystemBeforeUser() {
        val json = PhotoSolveProtocol.buildRequestJson("豆包", "ep-test-988", "看图", "QUJD")
        assertTrue(json.indexOf("\"role\":\"system\"") < json.indexOf("\"role\":\"user\""))
        assertTrue(json.contains("\"model\":\"ep-test-988\""))
    }

    @Test fun psV98806_buildRequestDoubaoBlankImageDegrades() {
        val json = PhotoSolveProtocol.buildRequestJson("豆包", "ep-test-988", "纯文字题", "   ")
        assertFalse(json.contains("image_url"))
        assertFalse(json.contains("base64,"))
        assertTrue(json.contains("纯文字题"))
    }

    @Test fun psV98807_buildRequestDoubaoNullImageDegrades() {
        val json = PhotoSolveProtocol.buildRequestJson("豆包", "ep-test-988", "纯文字题", null)
        assertFalse(json.contains("image_url"))
        assertTrue(json.contains("照片识别出的题干文字"))
    }

    @Test fun psV98808_buildRequestDeepseekIgnoresImage() {
        val json = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", "题干", "QUJD")
        assertFalse(json.contains("image_url"))
        assertFalse(json.contains("QUJD"))
    }

    @Test fun psV98809_buildRequestOcrBackslashAndTab() {
        val json = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "路径 a\\b\t制表", null)
        assertTrue(json.contains("a\\\\b"))
        assertTrue(json.contains("\\t制表"))
    }

    @Test fun psV98810_systemPromptFieldsListed() {
        val p = PhotoSolveProtocol.systemPrompt
        listOf("question", "subject", "analysis", "solution_steps",
            "conclusion", "score_points", "pitfalls").forEach {
            assertTrue(it, p.contains(it))
        }
        assertTrue(p.contains("只输出一个 JSON 对象"))
    }

    @Test fun psV98811_extractModelContentEmptyAndBlank() {
        assertNull(PhotoSolveProtocol.extractModelContent(""))
        assertNull(PhotoSolveProtocol.extractModelContent("   "))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":"  "}}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[]}"""))
    }

    @Test fun psV98812_extractModelContentNonString() {
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":42}}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(
            """{"choices":[{"message":{"content":["x"]}}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("not json"))
    }

    @Test fun psV98813_extractJsonObjectPreambleBraces() {
        val text = "本题考查 {函数} 最值。{\"question\":\"q\",\"subject\":\"数学\"}"
        val obj = PhotoSolveProtocol.extractJsonObject(text)
        assertTrue(obj!!.contains("\"subject\":\"数学\""))
        assertFalse(obj.contains("函数"))
    }

    @Test fun psV98814_extractJsonObjectNone() {
        assertNull(PhotoSolveProtocol.extractJsonObject("没有任何花括号"))
        assertNull(PhotoSolveProtocol.extractJsonObject(""))
        assertNull(PhotoSolveProtocol.extractJsonObject("{不是 JSON"))
    }

    @Test fun psV98815_isTruncatedVariants() {
        assertTrue(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"q\",\"steps\":[\"a\""))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("纯文本解答，没有 JSON"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"q\"}"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(""))
    }

    @Test fun psV98816_isTruncatedBalancedInvalidNotTruncated() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson("{不是 JSON：}"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"q\"} {结束}"))
    }

    @Test fun psV98817_parseResultPlainTextFallback() {
        val r = PhotoSolveProtocol.parseResult("直接给出的纯文本解答")
        assertEquals(listOf("直接给出的纯文本解答"), r.solutionSteps)
        assertFalse(r.isEmpty())
        assertFalse(r.isComplete())
    }

    @Test fun psV98818_parseResultEmptyObject() {
        val r = PhotoSolveProtocol.parseResult("{}")
        assertTrue(r.isEmpty())
        assertEquals(7, r.missingSegments().size)
    }

    @Test fun psV98819_parseResultStepsAsString() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"q","subject":"物理","solution_steps":"单步字符串"}""")
        assertEquals(listOf("单步字符串"), r.solutionSteps)
        assertEquals("物理", r.subject)
    }

    @Test fun psV98820_parseResultUnknownKeysIgnored() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"q","subject":"生物","extra_field":"忽略我","confidence":0.9}""")
        assertEquals("q", r.question)
        assertEquals("生物", r.subject)
    }

    @Test fun psV98821_parseResultBlankListItemsFiltered() {
        val r = PhotoSolveProtocol.parseResult(
            """{"solution_steps":["步1","","  ","步2"],"score_points":["","点1"]}""")
        assertEquals(listOf("步1", "步2"), r.solutionSteps)
        assertEquals(listOf("点1"), r.scorePoints)
    }

    @Test fun psV98822_resultMissingOnlyPitfalls() {
        val r = PhotoSolveResult(
            question = "题", subject = "化学", analysis = "析",
            solutionSteps = listOf("步1"), conclusion = "结",
            scorePoints = listOf("点1"), pitfalls = emptyList())
        assertEquals(listOf("易错点"), r.missingSegments())
        assertFalse(r.isComplete())
        assertFalse(r.isEmpty())
    }

    @Test fun psV98823_resultCompleteAllSegments() {
        val r = PhotoSolveResult(
            question = "题", subject = "英语", analysis = "析",
            solutionSteps = listOf("步1"), conclusion = "结",
            scorePoints = listOf("点1"), pitfalls = listOf("错1"))
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertFalse(r.isEmpty())
    }

    @Test fun psV98824_mapHttp402Balance() {
        val e = PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek")
        assertTrue(e.message!!.contains("402"))
        assertTrue(e.message!!.contains("余额不足"))
        assertFalse(e.message!!.contains("限流"))
    }

    @Test fun psV98825_mapHttp429RateLimit() {
        val e = PhotoSolveProtocol.mapHttpError(429, null, "豆包")
        assertTrue(e.message!!.contains("429"))
        assertTrue(e.message!!.contains("限流"))
        assertFalse(e.message!!.contains("余额不足"))
    }

    @Test fun psV98826_mapHttp404DoubaoVsDeepseek() {
        val d = PhotoSolveProtocol.mapHttpError(404, null, "豆包")
        assertTrue(d.message!!.contains("推理接入点"))
        assertTrue(d.message!!.contains("ep-"))
        val s = PhotoSolveProtocol.mapHttpError(404, null, "DeepSeek")
        assertTrue(s.message!!.contains("404"))
        assertFalse(s.message!!.contains("推理接入点"))
    }

    @Test fun psV98827_mapHttp500KeepsStatusAndMsg() {
        val e = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":"model overloaded"}}""", "DeepSeek")
        assertTrue(e.message!!.contains("HTTP 500"))
        assertTrue(e.message!!.contains("model overloaded"))
    }

    @Test fun psV98828_mapHttp503NoBody() {
        val e = PhotoSolveProtocol.mapHttpError(503, null, "豆包")
        assertTrue(e.message!!.contains("HTTP 503"))
        assertTrue(e.message!!.contains("接口返回异常"))
        val e2 = PhotoSolveProtocol.mapHttpError(503, "not json", "豆包")
        assertTrue(e2.message!!.contains("HTTP 503"))
    }

    @Test fun psV98829_errorFactoriesDistinct() {
        val msgs = listOf(
            PhotoSolveProtocol.noApiKeyError().message,
            PhotoSolveProtocol.ocrEmptyError().message,
            PhotoSolveProtocol.timeoutError().message,
            PhotoSolveProtocol.networkError("断开").message,
            PhotoSolveProtocol.badResponseError("空").message)
        assertEquals(5, msgs.toSet().size)
        assertTrue(PhotoSolveProtocol.timeoutError().message!!.contains("60 秒"))
        assertTrue(PhotoSolveProtocol.ocrEmptyError().message!!.contains("重拍"))
    }

    @Test fun psV98830_classifySocketTimeoutSubclass() {
        val e = PhotoSolveProtocol.classifyIOException(SocketTimeoutException("Read timed out"))
        assertTrue(e.message!!.contains("请求超时"))
    }

    @Test fun psV98831_classifyTimeoutMessageVariants() {
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("connect timeout"))
            .message!!.contains("请求超时"))
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("connection reset"))
            .message!!.contains("网络连接失败"))
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("connection reset"))
            .message!!.contains("connection reset"))
    }

    @Test fun psV98832_mockDefaultQuadratic() {
        val r = PhotoSolveProtocol.mockResult()
        assertTrue(r.isComplete())
        assertEquals("数学", r.subject)
        assertTrue(r.conclusion.contains("最大值是 6"))
        assertTrue(r.conclusion.contains("最小值是 2"))
        assertEquals(3, r.solutionSteps.size)
        assertEquals(3, r.scorePoints.size)
    }

    @Test fun psV98833_mockPhysicsNewton() {
        val r = PhotoSolveProtocol.mockResultFor("物理")
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
        assertTrue(r.conclusion.contains("5 m/s²"))
    }

    @Test fun psV98834_mockChemistryHydrogen() {
        val r = PhotoSolveProtocol.mockResultFor("化学")
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
        assertTrue(r.conclusion.contains("2.24 L"))
        assertTrue(r.solutionSteps.any { it.contains("22.4") })
    }

    @Test fun psV98835_mockBiologyMendel() {
        val r = PhotoSolveProtocol.mockResultFor("生物")
        assertTrue(r.isComplete())
        assertEquals("生物", r.subject)
        assertTrue(r.conclusion.contains("3/4"))
        assertTrue(r.solutionSteps.any { it.contains("1:2:1") })
    }

    @Test fun psV98836_mockTypesChoiceFillProof() {
        val choice = PhotoSolveProtocol.mockResultFor("数学", "选择")
        assertTrue(choice.isComplete())
        assertTrue(choice.conclusion.contains("A"))
        val fill = PhotoSolveProtocol.mockResultFor("数学", "填空")
        assertEquals("答案：2。", fill.conclusion)
        val proof = PhotoSolveProtocol.mockResultFor("数学", "证明")
        assertTrue(proof.conclusion.contains("单调递增"))
        val draw = PhotoSolveProtocol.mockResultFor("数学", "作图描述")
        assertTrue(draw.conclusion.contains("顶点 (1, 2)"))
    }

    @Test fun psV98837_mockCalcTypeEqualsDefault() {
        assertEquals(PhotoSolveProtocol.mockResponseJson(),
            PhotoSolveProtocol.mockResponseJsonFor("物理", "计算"))
        assertEquals(PhotoSolveProtocol.mockResult(),
            PhotoSolveProtocol.mockResultFor("化学", "计算"))
    }

    @Test fun psV98838_mockUnknownSubjectFallsBack() {
        assertEquals(PhotoSolveProtocol.mockResponseJson(),
            PhotoSolveProtocol.mockResponseJsonFor("地理"))
        assertEquals(PhotoSolveProtocol.mockResponseJson(),
            PhotoSolveProtocol.mockResponseJsonFor(""))
        assertTrue(PhotoSolveProtocol.mockResultFor("语文").isComplete())
    }

    /**
     * 二面角钝角锁定（v988 变体）：法向量数量积得 cosθ = -5/13，
     * θ 为钝角（约 112.62°），sinθ = 12/13，tanθ = -12/5，负号不能丢，
     * 不得误报补角约 67.38° 的正切 12/5。法向量只用数量积列方程组。
     */
    @Test fun psV98839_dihedralObtuseTanMinusTwelveFifths() {
        val canned = """{"question":"求二面角的正切值","subject":"数学","analysis":"设两个平面的法向量，用数量积求夹角余弦，并结合图形判定二面角为钝角","solution_steps":["第1步：设平面法向量 n=(x,y,z)，由 n·a=0、n·b=0 列方程组解出法向量","第2步：由数量积得 cosθ=-5/13<0，故 θ 为钝角","第3步：sinθ=√(1-cos²θ)=12/13，tanθ=sinθ/cosθ=-12/5"],"conclusion":"tanθ=-12/5","score_points":["得分点1：法向量列方程组求解","得分点2：钝角判定与负号保留"],"pitfalls":["易错点1：丢负号误得 12/5","易错点2：误用补角"]}"""
        val r = PhotoSolveProtocol.parseResult(canned)
        assertTrue(r.isComplete())
        assertEquals("tanθ=-12/5", r.conclusion)
        assertTrue(r.solutionSteps.any { it.contains("cosθ=-5/13") })
        assertTrue(r.solutionSteps.any { it.contains("sinθ=√(1-cos²θ)=12/13") })
        assertFalse(canned.contains("67.38"))
        assertFalse(r.conclusion.contains("tanθ=12/5"))
        listOf("叉乘", "叉积", "混合积", "行列式").forEach {
            assertFalse(it, canned.contains(it))
        }
    }

    /**
     * 点到平面距离锁定（v988 变体）：法向量 n=(1,2,2) 由数量积方程组解出，
     * AP=(2,1,6)，d=|AP·n|/|n|=|2+2+12|/3=16/3，只用数量积与投影，
     * 不得出现超纲工具字样。
     */
    @Test fun psV98840_pointPlaneDistanceDotOnly() {
        val canned = """{"question":"求点 P 到平面的距离","subject":"数学","analysis":"先由数量积列方程组求平面法向量，再用投影求点面距离","solution_steps":["第1步：设平面法向量 n=(x,y,z)，由 n·a=0、n·b=0 列方程组解得 n=(1,2,2)","第2步：AP=(2,1,6)，数量积 AP·n=2+2+12=16，|n|=3","第3步：d=|AP·n|/|n|=16/3"],"conclusion":"点 P 到平面的距离为 16/3","score_points":["得分点1：法向量列方程组求解","得分点2：投影公式求距离"],"pitfalls":["易错点1：忘记除以 |n|","易错点2：AP 坐标写错"]}"""
        val r = PhotoSolveProtocol.parseResult(canned)
        assertTrue(r.isComplete())
        assertEquals("点 P 到平面的距离为 16/3", r.conclusion)
        assertTrue(r.solutionSteps.any { it.contains("AP·n=2+2+12=16") })
        assertTrue(r.solutionSteps.any { it.contains("d=|AP·n|/|n|=16/3") })
        listOf("叉乘", "叉积", "混合积", "行列式").forEach {
            assertFalse(it, canned.contains(it))
        }
    }
}
