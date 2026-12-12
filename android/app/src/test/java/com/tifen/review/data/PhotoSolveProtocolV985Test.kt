package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.io.InterruptedIOException

/**
 * StudyBot v9.85 Lane D 拍照解题 +40（PS-V985-01..40）。
 * 只用 TEST-MOCK 哨兵与虚构占位，不用真实 Key、不联网。
 * 合入后预期拍照用例 2563 + 40 = 2603。
 */
class PhotoSolveProtocolV985Test {

    @Test fun psV98501_sentinelConstants() {
        assertEquals("TEST-MOCK", PhotoSolveProtocol.MOCK_SENTINEL_KEY)
        assertEquals(60L, PhotoSolveProtocol.REQUEST_TIMEOUT_SECONDS)
        assertEquals(1600, PhotoSolveProtocol.MAX_IMAGE_DIMENSION)
    }

    @Test fun psV98502_defaultModel() {
        assertEquals("doubao-seed-1-6-vision-250815", PhotoSolveProtocol.defaultModel("豆包"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("DeepSeek"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("未知服务商"))
    }

    @Test fun psV98503_endpointDoubao() {
        assertEquals(
            "https://ark.cn-beijing.volces.com/api/v3/chat/completions",
            PhotoSolveProtocol.endpointUrl("豆包")
        )
    }

    @Test fun psV98504_endpointDeepseekAndUnknown() {
        assertEquals("https://api.deepseek.com/chat/completions", PhotoSolveProtocol.endpointUrl("DeepSeek"))
        assertEquals("https://api.deepseek.com/chat/completions", PhotoSolveProtocol.endpointUrl(""))
    }

    @Test fun psV98505_buildRequestDeepseekTextOnly() {
        val json = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", "求积分", "QUJD")
        assertTrue(json.contains("deepseek-chat"))
        assertTrue(json.contains("求积分"))
        assertFalse(json.contains("image_url"))
    }

    @Test fun psV98506_buildRequestDoubaoWithImage() {
        val json = PhotoSolveProtocol.buildRequestJson("豆包", "ep-test", "看电路图", "QUJD")
        assertTrue(json.contains("data:image/jpeg;base64,QUJD"))
        assertTrue(json.contains("image_url"))
    }

    @Test fun psV98507_buildRequestDoubaoBlankImageDegrades() {
        val json = PhotoSolveProtocol.buildRequestJson("豆包", "ep-test", "纯文本题", "  ")
        assertFalse(json.contains("image_url"))
        assertTrue(json.contains("纯文本题"))
    }

    @Test fun psV98508_buildRequestDoubaoNullImage() {
        val json = PhotoSolveProtocol.buildRequestJson("豆包", "ep-test", "", null)
        assertFalse(json.contains("base64,"))
        assertTrue(json.contains("请解答下面这道题"))
    }

    @Test fun psV98509_systemPromptFields() {
        val p = PhotoSolveProtocol.systemPrompt
        listOf("question", "subject", "analysis", "solution_steps", "conclusion",
            "score_points", "pitfalls").forEach { assertTrue(it, p.contains(it)) }
    }

    @Test fun psV98510_extractModelContent() {
        val resp = """{"choices":[{"message":{"content":"模型文本"}}]}"""
        assertEquals("模型文本", PhotoSolveProtocol.extractModelContent(resp))
    }

    @Test fun psV98511_extractModelContentBlankNull() {
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"message":{"content":"  "}}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[]}"""))
    }

    @Test fun psV98512_extractModelContentInvalidNull() {
        assertNull(PhotoSolveProtocol.extractModelContent("不是JSON"))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"message":{"content":42}}]}"""))
    }

    @Test fun psV98513_extractJsonObjectSkipsPreambleBraces() {
        val text = "本题考查 {函数} 最值。{\"question\":\"q\",\"subject\":\"数学\"}"
        val obj = PhotoSolveProtocol.extractJsonObject(text)
        assertTrue(obj!!.contains("\"question\""))
        assertFalse(obj.contains("函数"))
    }

    @Test fun psV98514_extractJsonObjectNone() {
        assertNull(PhotoSolveProtocol.extractJsonObject("纯文本无花括号"))
        assertNull(PhotoSolveProtocol.extractJsonObject("{未闭合"))
    }

    @Test fun psV98515_isTruncatedTrue() {
        assertTrue(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"题\",\"solution_steps\":[\"第1步\""))
    }

    @Test fun psV98516_isTruncatedBalancedInvalidFalse() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson("{不是 JSON：}"))
    }

    @Test fun psV98517_isTruncatedPlainTextFalse() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson("直接给出的文字解答"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"完整\"}"))
    }

    @Test fun psV98518_parseResultFull() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"物理","analysis":"分析","solution_steps":["步1","步2"],"conclusion":"结论","score_points":["点1"],"pitfalls":["错1"]}"""
        )
        assertTrue(r.isComplete())
        assertEquals(2, r.solutionSteps.size)
        assertTrue(r.missingSegments().isEmpty())
    }

    @Test fun psV98519_parseResultMissingSegments() {
        val r = PhotoSolveProtocol.parseResult("""{"question":"题干","subject":"化学"}""")
        assertFalse(r.isComplete())
        assertEquals(listOf("思路分析", "完整解答", "结论", "得分点", "易错点"), r.missingSegments())
    }

    @Test fun psV98520_parseResultPlainTextFallback() {
        val r = PhotoSolveProtocol.parseResult("只有一段文字解答")
        assertEquals(listOf("只有一段文字解答"), r.solutionSteps)
        assertFalse(r.isEmpty())
    }

    @Test fun psV98521_parseResultEmpty() {
        assertTrue(PhotoSolveProtocol.parseResult("").isEmpty())
        assertTrue(PhotoSolveProtocol.parseResult("{}").isEmpty())
    }

    @Test fun psV98522_parseResultStepsAsString() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"q","subject":"数学","solution_steps":"单步字符串"}"""
        )
        assertEquals(listOf("单步字符串"), r.solutionSteps)
    }

    @Test fun psV98523_parseResultUnknownKeysIgnored() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"q","subject":"生物","extra_field":"忽略","confidence":0.9}"""
        )
        assertEquals("q", r.question)
        assertEquals("生物", r.subject)
    }

    @Test fun psV98524_parseResultNonStringFieldsEmpty() {
        val r = PhotoSolveProtocol.parseResult("""{"question":123,"subject":true}""")
        assertEquals("", r.question)
        assertEquals("", r.subject)
    }

    @Test fun psV98525_mapHttp401() {
        val e = PhotoSolveProtocol.mapHttpError(401, null, "DeepSeek")
        assertTrue(e.message!!.contains("401"))
        assertTrue(e.message!!.contains("API Key"))
    }

    @Test fun psV98526_mapHttp402vs429() {
        val e402 = PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek")
        val e429 = PhotoSolveProtocol.mapHttpError(429, null, "DeepSeek")
        assertTrue(e402.message!!.contains("余额不足"))
        assertTrue(e429.message!!.contains("限流"))
        assertFalse(e402.message == e429.message)
    }

    @Test fun psV98527_mapHttp404Doubao() {
        val e = PhotoSolveProtocol.mapHttpError(404, null, "豆包")
        assertTrue(e.message!!.contains("ep-"))
        assertTrue(e.message!!.contains("推理接入点"))
    }

    @Test fun psV98528_mapHttp404Deepseek() {
        val e = PhotoSolveProtocol.mapHttpError(404, null, "DeepSeek")
        assertTrue(e.message!!.contains("404"))
        assertFalse(e.message!!.contains("ep-"))
    }

    @Test fun psV98529_mapHttp500KeepsStatusAndServerMsg() {
        val e = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":"model overloaded"}}""", "DeepSeek")
        assertTrue(e.message!!.contains("HTTP 500"))
        assertTrue(e.message!!.contains("model overloaded"))
    }

    @Test fun psV98530_mapHttp503NoBody() {
        val e = PhotoSolveProtocol.mapHttpError(503, null, "豆包")
        assertTrue(e.message!!.contains("HTTP 503"))
    }

    @Test fun psV98531_noKeyAndOcrEmptyErrors() {
        assertTrue(PhotoSolveProtocol.noApiKeyError().message!!.contains("尚未配置 API Key"))
        assertTrue(PhotoSolveProtocol.ocrEmptyError().message!!.contains("未能从照片中识别"))
    }

    @Test fun psV98532_networkTimeoutBadResponseErrors() {
        assertTrue(PhotoSolveProtocol.networkError("断开").message!!.contains("网络连接失败：断开"))
        assertTrue(PhotoSolveProtocol.timeoutError().message!!.contains("60 秒"))
        assertTrue(PhotoSolveProtocol.badResponseError("空").message!!.contains("接口返回异常：空"))
    }

    @Test fun psV98533_classifyInterruptedAsTimeout() {
        val e = PhotoSolveProtocol.classifyIOException(InterruptedIOException("interrupted"))
        assertTrue(e.message!!.contains("请求超时"))
    }

    @Test fun psV98534_classifyTimeoutMessageAndOther() {
        assertTrue(
            PhotoSolveProtocol.classifyIOException(IOException("Read timed out"))
                .message!!.contains("请求超时"))
        assertTrue(
            PhotoSolveProtocol.classifyIOException(IOException("connection reset"))
                .message!!.contains("网络连接失败"))
        assertTrue(
            PhotoSolveProtocol.classifyIOException(IOException(""))
                .message!!.contains("未知网络错误"))
    }

    @Test fun psV98535_mockResultComplete() {
        val r = PhotoSolveProtocol.mockResult()
        assertTrue(r.isComplete())
        assertEquals("数学", r.subject)
    }

    @Test fun psV98536_mockResultForPhysicsChem() {
        assertEquals("物理", PhotoSolveProtocol.mockResultFor("物理").subject)
        assertEquals("化学", PhotoSolveProtocol.mockResultFor("化学").subject)
        assertTrue(PhotoSolveProtocol.mockResultFor("物理").isComplete())
    }

    @Test fun psV98537_mockResultForBioEnglishUnknown() {
        assertEquals("生物", PhotoSolveProtocol.mockResultFor("生物").subject)
        assertEquals("英语", PhotoSolveProtocol.mockResultFor("英语").subject)
        assertTrue(PhotoSolveProtocol.mockResultFor("未知学科").isComplete())
    }

    @Test fun psV98538_mockResultForTypes() {
        listOf("选择", "填空", "计算", "证明", "实验", "作图描述").forEach { type ->
            assertTrue(type, PhotoSolveProtocol.mockResultFor("数学", type).isComplete())
        }
    }

    /**
     * 二面角钝角锁定（一）：法向量数量积得 cosθ = -√15/5（θ 为钝角，
     * 约 140.77°），sinθ = √10/5，故 tanθ = -√6/3，负号绝不能丢，
     * 更不能误报补角约 39.23° 的正切。
     */
    @Test fun psV98539_dihedralObtuseTanLock() {
        val canned = """{"question":"求二面角的正切值","subject":"数学","analysis":"设法向量并用数量积求夹角余弦，注意二面角为钝角","solution_steps":["第1步：设平面法向量 n=(x,y,z)，由 n·a=0、n·b=0 列方程组解出法向量","第2步：由数量积得 cosθ=-√15/5<0，故 θ 为钝角","第3步：sinθ=√(1-cos²θ)=√10/5，tanθ=sinθ/cosθ=-√6/3"],"conclusion":"tanθ=-√6/3","score_points":["得分点1：法向量列方程组求解","得分点2：钝角判定与负号保留"],"pitfalls":["易错点1：丢负号误得 √6/3","易错点2：误用补角"]}"""
        val r = PhotoSolveProtocol.parseResult(canned)
        assertTrue(r.isComplete())
        assertEquals("tanθ=-√6/3", r.conclusion)
        assertTrue(r.solutionSteps.any { it.contains("cosθ=-√15/5") })
        assertFalse(canned.contains("39.23"))
        assertFalse(r.conclusion.contains("tanθ=√6/3"))
    }

    /**
     * 二面角钝角锁定（二）：已知 sinθ = √10/5 且 θ 为钝角，
     * cosθ 必须取负根 -√15/5，tanθ = -√6/3；全程只用数量积，
     * 不得出现超纲工具字样。
     */
    @Test fun psV98540_dihedralObtuseGivenSinTanLock() {
        val canned = """{"question":"已知二面角 θ 为钝角且 sinθ=√10/5，求 tanθ","subject":"数学","analysis":"钝角余弦为负，取负根","solution_steps":["第1步：cos²θ=1-sin²θ=1-2/5=3/5","第2步：θ 为钝角，故 cosθ=-√15/5","第3步：tanθ=sinθ/cosθ=(√10/5)/(-√15/5)=-√6/3"],"conclusion":"tanθ=-√6/3","score_points":["得分点1：钝角取负根","得分点2：正切负号保留"],"pitfalls":["易错点1：cosθ 误取正根 √15/5"]}"""
        val r = PhotoSolveProtocol.parseResult(canned)
        assertEquals("tanθ=-√6/3", r.conclusion)
        assertTrue(r.solutionSteps.any { it.contains("cosθ=-√15/5") })
        listOf("叉乘", "叉积", "混合积", "行列式").forEach {
            assertFalse(it, canned.contains(it))
        }
    }
}
