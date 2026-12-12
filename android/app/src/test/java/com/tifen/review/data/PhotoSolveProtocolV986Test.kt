package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.io.InterruptedIOException
import java.net.SocketTimeoutException

/**
 * StudyBot v9.86 复核线 拍照解题 +40（PS-V986-01..40）。
 * 只用 TEST-MOCK 哨兵与虚构占位（ep-test、QUJD），不用真实 Key、不联网。
 * 基线 origin/main a830f86（v9.85）拍照用例 2603，合入后预期 2603 + 40 = 2643。
 * 合入目标路径：android/app/src/test/java/com/tifen/review/data/
 */
class PhotoSolveProtocolV986Test {

    @Test fun psV98601_sentinelConstants() {
        assertEquals("TEST-MOCK", PhotoSolveProtocol.MOCK_SENTINEL_KEY)
        assertEquals(60L, PhotoSolveProtocol.REQUEST_TIMEOUT_SECONDS)
        assertEquals(1600, PhotoSolveProtocol.MAX_IMAGE_DIMENSION)
        assertTrue(PhotoSolveProtocol.mockResponseJson().contains("\"subject\":\"数学\""))
    }

    @Test fun psV98602_defaultModelExactMatchOnly() {
        assertEquals("doubao-seed-1-6-vision-250815", PhotoSolveProtocol.defaultModel("豆包"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("DeepSeek"))
        // 服务商名须精确匹配：带空格/英文名一律回落 DeepSeek 默认模型
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("豆包 "))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("DOUBAO"))
    }

    @Test fun psV98603_endpointDoubao() {
        val url = PhotoSolveProtocol.endpointUrl("豆包")
        assertEquals("https://ark.cn-beijing.volces.com/api/v3/chat/completions", url)
        assertFalse(url.contains("deepseek"))
    }

    @Test fun psV98604_endpointDeepseekAndUnknown() {
        assertEquals("https://api.deepseek.com/chat/completions", PhotoSolveProtocol.endpointUrl("DeepSeek"))
        assertEquals("https://api.deepseek.com/chat/completions", PhotoSolveProtocol.endpointUrl(""))
        assertEquals("https://api.deepseek.com/chat/completions", PhotoSolveProtocol.endpointUrl("未知服务商"))
    }

    @Test fun psV98605_buildRequestDeepseekTextOnlyWithParams() {
        val json = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", "求数列通项", "QUJD")
        assertTrue(json.contains("deepseek-chat"))
        assertTrue(json.contains("求数列通项"))
        assertFalse(json.contains("image_url"))
        assertTrue(json.contains("\"temperature\":0.2"))
        assertTrue(json.contains("\"max_tokens\":4096"))
        assertTrue(json.contains("\"stream\":false"))
    }

    @Test fun psV98606_buildRequestDoubaoWithImage() {
        val json = PhotoSolveProtocol.buildRequestJson("豆包", "ep-test", "看受力图", "QUJD")
        assertTrue(json.contains("data:image/jpeg;base64,QUJD"))
        assertTrue(json.contains("\"type\":\"image_url\""))
        assertTrue(json.contains("\"role\":\"system\""))
        assertTrue(json.contains("\"role\":\"user\""))
    }

    @Test fun psV98607_buildRequestDoubaoBlankImageDegrades() {
        val json = PhotoSolveProtocol.buildRequestJson("豆包", "ep-test", "纯文本选择题", "   ")
        assertFalse(json.contains("image_url"))
        assertFalse(json.contains("base64,"))
        assertTrue(json.contains("纯文本选择题"))
    }

    @Test fun psV98608_buildRequestDoubaoNullImageBlankOcr() {
        val json = PhotoSolveProtocol.buildRequestJson("豆包", "ep-test", "", null)
        assertFalse(json.contains("base64,"))
        assertTrue(json.contains("请解答下面这道题，按要求只输出 JSON。"))
        assertFalse(json.contains("照片识别出的题干文字"))
    }

    @Test fun psV98609_systemPromptFields() {
        val p = PhotoSolveProtocol.systemPrompt
        listOf("question", "subject", "analysis", "solution_steps", "conclusion",
            "score_points", "pitfalls").forEach { assertTrue(it, p.contains(it)) }
        assertTrue(p.contains("只输出一个 JSON 对象"))
    }

    @Test fun psV98610_extractModelContent() {
        val resp = """{"id":"x","choices":[{"index":0,"message":{"role":"assistant","content":"解答文本"}}]}"""
        assertEquals("解答文本", PhotoSolveProtocol.extractModelContent(resp))
    }

    @Test fun psV98611_extractModelContentBlankOrMissingNull() {
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"message":{"content":"  "}}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"error":{"message":"bad"}}"""))
    }

    @Test fun psV98612_extractModelContentInvalidNull() {
        assertNull(PhotoSolveProtocol.extractModelContent("不是JSON"))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"message":{"content":42}}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent(""))
    }

    @Test fun psV98613_extractJsonObjectSkipsPreambleBraces() {
        val text = "本题考查 {数列} 求和。{\"question\":\"q\",\"subject\":\"数学\"}"
        val obj = PhotoSolveProtocol.extractJsonObject(text)
        assertTrue(obj!!.contains("\"question\""))
        assertFalse(obj.contains("数列"))
    }

    @Test fun psV98614_extractJsonObjectNone() {
        assertNull(PhotoSolveProtocol.extractJsonObject("纯文本无花括号"))
        assertNull(PhotoSolveProtocol.extractJsonObject("{未闭合"))
        assertNull(PhotoSolveProtocol.extractJsonObject(""))
    }

    @Test fun psV98615_isTruncatedTrue() {
        assertTrue(PhotoSolveProtocol.isTruncatedJson(
            "{\"question\":\"题\",\"solution_steps\":[\"第1步\",\"第2步\""))
    }

    @Test fun psV98616_isTruncatedBalancedInvalidFalse() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson("{不是 JSON：}"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"完整\"}{结束}"))
    }

    @Test fun psV98617_isTruncatedPlainAndCompleteFalse() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson("直接给出的文字解答"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"完整\"}"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("  {\"question\":\"带前导空格\"}  "))
    }

    @Test fun psV98618_parseResultFull() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"英语","analysis":"分析","solution_steps":["步1","步2","步3"],"conclusion":"结论","score_points":["点1"],"pitfalls":["错1"]}"""
        )
        assertTrue(r.isComplete())
        assertEquals(3, r.solutionSteps.size)
        assertEquals("英语", r.subject)
        assertTrue(r.missingSegments().isEmpty())
    }

    @Test fun psV98619_parseResultMissingSegments() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"化学","analysis":"只有分析"}""")
        assertFalse(r.isComplete())
        assertEquals(listOf("完整解答", "结论", "得分点", "易错点"), r.missingSegments())
    }

    @Test fun psV98620_parseResultPlainTextFallback() {
        val r = PhotoSolveProtocol.parseResult("只有一段文字解答")
        assertEquals(listOf("只有一段文字解答"), r.solutionSteps)
        assertFalse(r.isEmpty())
        assertFalse(r.isComplete())
        assertTrue(r.missingSegments().contains("识别题干"))
    }

    @Test fun psV98621_parseResultEmpty() {
        assertTrue(PhotoSolveProtocol.parseResult("").isEmpty())
        assertTrue(PhotoSolveProtocol.parseResult("   ").isEmpty())
        assertTrue(PhotoSolveProtocol.parseResult("{}").isEmpty())
    }

    @Test fun psV98622_parseResultListFieldsAsString() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"q","subject":"数学","solution_steps":"单步字符串","score_points":"单个得分点"}"""
        )
        assertEquals(listOf("单步字符串"), r.solutionSteps)
        assertEquals(listOf("单个得分点"), r.scorePoints)
    }

    @Test fun psV98623_parseResultUnknownKeysIgnored() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"q","subject":"生物","extra_field":"忽略","confidence":0.9,"tags":["遗传"]}"""
        )
        assertEquals("q", r.question)
        assertEquals("生物", r.subject)
    }

    @Test fun psV98624_parseResultNonStringFieldsFiltered() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":123,"subject":true,"solution_steps":["步1",42,"","步2"]}""")
        assertEquals("", r.question)
        assertEquals("", r.subject)
        assertEquals(listOf("步1", "步2"), r.solutionSteps)
    }

    @Test fun psV98625_mapHttp401() {
        val e = PhotoSolveProtocol.mapHttpError(401, null, "DeepSeek")
        assertTrue(e.message!!.contains("401"))
        assertTrue(e.message!!.contains("API Key"))
        assertTrue(e.message!!.contains("设置"))
    }

    @Test fun psV98626_mapHttp402vs429() {
        val e402 = PhotoSolveProtocol.mapHttpError(402, null, "豆包")
        val e429 = PhotoSolveProtocol.mapHttpError(429, null, "豆包")
        assertTrue(e402.message!!.contains("余额不足"))
        assertTrue(e402.message!!.contains("402"))
        assertTrue(e429.message!!.contains("限流"))
        assertTrue(e429.message!!.contains("429"))
        assertFalse(e402.message == e429.message)
    }

    @Test fun psV98627_mapHttp404Doubao() {
        val e = PhotoSolveProtocol.mapHttpError(404, null, "豆包")
        assertTrue(e.message!!.contains("404"))
        assertTrue(e.message!!.contains("ep-"))
        assertTrue(e.message!!.contains("推理接入点"))
    }

    @Test fun psV98628_mapHttp404Deepseek() {
        val e = PhotoSolveProtocol.mapHttpError(404, null, "DeepSeek")
        assertTrue(e.message!!.contains("404"))
        assertFalse(e.message!!.contains("ep-"))
    }

    @Test fun psV98629_mapHttp500KeepsStatusAndServerMsg() {
        val e = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":"model overloaded"}}""", "DeepSeek")
        assertTrue(e.message!!.contains("HTTP 500"))
        assertTrue(e.message!!.contains("model overloaded"))
        val e502 = PhotoSolveProtocol.mapHttpError(502, "网关返回的非 JSON 文本", "豆包")
        assertTrue(e502.message!!.contains("HTTP 502"))
    }

    @Test fun psV98630_mapHttp503NoBodyAndBlankMsg() {
        assertTrue(PhotoSolveProtocol.mapHttpError(503, null, "豆包")
            .message!!.contains("HTTP 503"))
        assertTrue(PhotoSolveProtocol.mapHttpError(
            400, """{"error":{"message":"  "}}""", "DeepSeek")
            .message!!.contains("HTTP 400"))
    }

    @Test fun psV98631_noKeyAndOcrEmptyErrors() {
        assertTrue(PhotoSolveProtocol.noApiKeyError().message!!.contains("尚未配置 API Key"))
        val ocr = PhotoSolveProtocol.ocrEmptyError().message!!
        assertTrue(ocr.contains("未能从照片中识别"))
        assertTrue(ocr.contains("重拍"))
    }

    @Test fun psV98632_networkTimeoutBadResponseErrors() {
        assertTrue(PhotoSolveProtocol.networkError("断开").message!!.contains("网络连接失败：断开"))
        assertTrue(PhotoSolveProtocol.timeoutError().message!!.contains("60 秒"))
        assertTrue(PhotoSolveProtocol.badResponseError("空").message!!.contains("接口返回异常：空"))
    }

    @Test fun psV98633_classifyInterruptedAndSocketTimeout() {
        assertTrue(PhotoSolveProtocol.classifyIOException(InterruptedIOException("interrupted"))
            .message!!.contains("请求超时"))
        // SocketTimeoutException 是 InterruptedIOException 子类，同样按超时处理
        assertTrue(PhotoSolveProtocol.classifyIOException(SocketTimeoutException("read timed out"))
            .message!!.contains("请求超时"))
    }

    @Test fun psV98634_classifyTimeoutMessageAndOther() {
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("connect timed out"))
            .message!!.contains("请求超时"))
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("Timeout waiting"))
            .message!!.contains("请求超时"))
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("connection reset"))
            .message!!.contains("网络连接失败"))
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException(""))
            .message!!.contains("未知网络错误"))
    }

    @Test fun psV98635_mockResultComplete() {
        val r = PhotoSolveProtocol.mockResult()
        assertTrue(r.isComplete())
        assertEquals("数学", r.subject)
        assertTrue(r.conclusion.contains("最大值是 6"))
        assertTrue(r.conclusion.contains("最小值是 2"))
    }

    @Test fun psV98636_mockResultForPhysicsChem() {
        val phys = PhotoSolveProtocol.mockResultFor("物理")
        assertEquals("物理", phys.subject)
        assertTrue(phys.conclusion.contains("5 m/s²"))
        val chem = PhotoSolveProtocol.mockResultFor("化学")
        assertEquals("化学", chem.subject)
        assertTrue(chem.conclusion.contains("2.24 L"))
    }

    @Test fun psV98637_mockResultForBioEnglishUnknown() {
        val bio = PhotoSolveProtocol.mockResultFor("生物")
        assertEquals("生物", bio.subject)
        assertTrue(bio.conclusion.contains("3/4"))
        val eng = PhotoSolveProtocol.mockResultFor("英语")
        assertEquals("英语", eng.subject)
        assertTrue(eng.conclusion.contains("is"))
        // 未知学科回落默认数学二次函数题，七段仍齐全
        val unknown = PhotoSolveProtocol.mockResultFor("未知学科")
        assertTrue(unknown.isComplete())
        assertEquals("数学", unknown.subject)
    }

    @Test fun psV98638_mockResultForTypes() {
        listOf("选择", "填空", "计算", "证明", "实验", "作图描述").forEach { type ->
            assertTrue(type, PhotoSolveProtocol.mockResultFor("数学", type).isComplete())
        }
        assertTrue(PhotoSolveProtocol.mockResultFor("数学", "选择").conclusion.contains("A"))
        assertTrue(PhotoSolveProtocol.mockResultFor("数学", "证明").conclusion.contains("得证"))
        val exp = PhotoSolveProtocol.mockResultFor("数学", "实验")
        assertEquals("物理", exp.subject)
        assertTrue(exp.conclusion.contains("0.80 m/s²"))
    }

    /**
     * 二面角钝角锁定（一）：法向量数量积得 cosθ = -√15/5（θ 为钝角，
     * 约 140.77°），sinθ = √10/5，故 tanθ = -√6/3，负号绝不能丢，
     * 更不能误报补角约 39.23° 的正切。法向量只用数量积列方程组求解。
     */
    @Test fun psV98639_dihedralObtuseTanLock() {
        val canned = """{"question":"求二面角的正切值","subject":"数学","analysis":"设两个平面的法向量，用数量积求夹角余弦，并结合图形判定二面角为钝角","solution_steps":["第1步：设平面法向量 n=(x,y,z)，由 n·a=0、n·b=0 列方程组解出法向量","第2步：由数量积得 cosθ=-√15/5<0，故 θ 为钝角","第3步：sinθ=√(1-cos²θ)=√10/5，tanθ=sinθ/cosθ=-√6/3"],"conclusion":"tanθ=-√6/3","score_points":["得分点1：法向量列方程组求解","得分点2：钝角判定与负号保留"],"pitfalls":["易错点1：丢负号误得 √6/3","易错点2：误用补角"]}"""
        val r = PhotoSolveProtocol.parseResult(canned)
        assertTrue(r.isComplete())
        assertEquals("tanθ=-√6/3", r.conclusion)
        assertTrue(r.solutionSteps.any { it.contains("cosθ=-√15/5") })
        assertTrue(r.solutionSteps.any { it.contains("sinθ=√(1-cos²θ)=√10/5") })
        assertFalse(canned.contains("39.23"))
        assertFalse(r.conclusion.contains("tanθ=√6/3"))
    }

    /**
     * 二面角钝角锁定（二）：已知 sinθ = √10/5 且 θ 为钝角，
     * cosθ 必须取负根 -√15/5，tanθ = -√6/3；全程只用数量积，
     * 不得出现超纲工具字样。
     */
    @Test fun psV98640_dihedralObtuseGivenSinTanLock() {
        val canned = """{"question":"已知二面角 θ 为钝角且 sinθ=√10/5，求 tanθ","subject":"数学","analysis":"钝角余弦为负，由同角关系开方时取负根","solution_steps":["第1步：cos²θ=1-sin²θ=1-2/5=3/5","第2步：θ 为钝角，故 cosθ=-√15/5（取负根）","第3步：tanθ=sinθ/cosθ=(√10/5)/(-√15/5)=-√6/3"],"conclusion":"tanθ=-√6/3","score_points":["得分点1：钝角取负根","得分点2：正切负号保留"],"pitfalls":["易错点1：cosθ 误取正根 √15/5","易错点2：tanθ 丢负号"]}"""
        val r = PhotoSolveProtocol.parseResult(canned)
        assertTrue(r.isComplete())
        assertEquals("tanθ=-√6/3", r.conclusion)
        assertTrue(r.solutionSteps.any { it.contains("cosθ=-√15/5") })
        assertFalse(r.conclusion.contains("tanθ=√6/3"))
        listOf("叉乘", "叉积", "混合积", "行列式").forEach {
            assertFalse(it, canned.contains(it))
        }
    }
}
