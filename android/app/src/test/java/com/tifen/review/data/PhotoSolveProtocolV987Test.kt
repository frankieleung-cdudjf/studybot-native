package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.net.ConnectException
import java.net.UnknownHostException

/**
 * StudyBot v9.87 复核线 拍照解题 +40（PS-V987-01..40）。
 * 只用 TEST-MOCK 哨兵与虚构占位（ep-test-987、QUJD），不用真实 Key、不联网。
 * 基线 v9.86 合入树拍照用例 2643（76 个 PhotoSolve*.kt 实数），
 * 合入后预期 2643 + 40 = 2683。
 * 合入目标路径：android/app/src/test/java/com/tifen/review/data/
 */
class PhotoSolveProtocolV987Test {

    @Test fun psV98701_sentinelAndLimits() {
        assertEquals("TEST-MOCK", PhotoSolveProtocol.MOCK_SENTINEL_KEY)
        assertTrue(PhotoSolveProtocol.MOCK_SENTINEL_KEY.isNotBlank())
        assertEquals(60L, PhotoSolveProtocol.REQUEST_TIMEOUT_SECONDS)
        assertEquals(1600, PhotoSolveProtocol.MAX_IMAGE_DIMENSION)
        assertTrue(PhotoSolveProtocol.MAX_IMAGE_DIMENSION > 0)
    }

    @Test fun psV98702_defaultModelFallbackVariants() {
        assertEquals("doubao-seed-1-6-vision-250815", PhotoSolveProtocol.defaultModel("豆包"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(""))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("doubao"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(" 豆包"))
    }

    @Test fun psV98703_endpointsHttpsAndDistinct() {
        val doubao = PhotoSolveProtocol.endpointUrl("豆包")
        val deepseek = PhotoSolveProtocol.endpointUrl("DeepSeek")
        assertTrue(doubao.startsWith("https://"))
        assertTrue(deepseek.startsWith("https://"))
        assertFalse(doubao == deepseek)
        assertTrue(doubao.endsWith("/chat/completions"))
        assertTrue(deepseek.endsWith("/chat/completions"))
        assertEquals(doubao.trim(), doubao)
        assertEquals(deepseek.trim(), deepseek)
    }

    @Test fun psV98704_buildRequestCustomModelAndUnknownProvider() {
        val json = PhotoSolveProtocol.buildRequestJson("未知服务商", "ep-test-987", "求导数", "QUJD")
        assertTrue(json.contains("\"model\":\"ep-test-987\""))
        assertTrue(json.contains("求导数"))
        // 未知服务商按 DeepSeek 纯文本路径处理，绝不带图
        assertFalse(json.contains("image_url"))
        assertFalse(json.contains("base64,"))
    }

    @Test fun psV98705_buildRequestOcrEscaping() {
        val json = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "已知 \"f(x)\" 的值\n求最大值", null)
        // 引号与换行必须被 JSON 转义，不能破坏请求结构
        assertTrue(json.contains("\\\"f(x)\\\""))
        assertTrue(json.contains("\\n求最大值"))
        assertTrue(json.contains("\"temperature\":0.2"))
        assertTrue(json.contains("\"stream\":false"))
    }

    @Test fun psV98706_buildRequestDoubaoImageBeforeText() {
        val json = PhotoSolveProtocol.buildRequestJson("豆包", "ep-test-987", "看电路图", "QUJD")
        val imageIdx = json.indexOf("\"type\":\"image_url\"")
        val textIdx = json.indexOf("\"type\":\"text\"")
        assertTrue(imageIdx >= 0)
        assertTrue(textIdx > imageIdx)
        assertTrue(json.contains("data:image/jpeg;base64,QUJD"))
    }

    @Test fun psV98707_buildRequestDoubaoImageOnlyNoOcr() {
        val json = PhotoSolveProtocol.buildRequestJson("豆包", "ep-test-987", "  ", "QUJD")
        assertTrue(json.contains("image_url"))
        assertFalse(json.contains("照片识别出的题干文字"))
        assertTrue(json.contains("请解答下面这道题，按要求只输出 JSON。"))
    }

    @Test fun psV98708_buildRequestDeepseekBlankOcr() {
        val json = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", "\n  \n", null)
        assertFalse(json.contains("照片识别出的题干文字"))
        assertFalse(json.contains("image_url"))
        assertTrue(json.contains("请解答下面这道题，按要求只输出 JSON。"))
    }

    @Test fun psV98709_systemPromptProofAndNoFence() {
        val p = PhotoSolveProtocol.systemPrompt
        assertTrue(p.contains("证明题的每一步都要写清依据"))
        assertTrue(p.contains("不要只给答案"))
        assertTrue(p.contains("不要输出任何 JSON 之外的文字"))
        assertTrue(p.contains("高考答题卡标准"))
    }

    @Test fun psV98710_extractModelContentFirstChoice() {
        val resp = """{"choices":[{"message":{"content":"第一条"}},{"message":{"content":"第二条"}}]}"""
        assertEquals("第一条", PhotoSolveProtocol.extractModelContent(resp))
    }

    @Test fun psV98711_extractModelContentMalformedShapes() {
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"message":{"content":null}}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"index":0}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":{"message":{"content":"x"}}}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""[1,2,3]"""))
    }

    @Test fun psV98712_extractModelContentPreservesSpaces() {
        val resp = """{"choices":[{"message":{"content":"  解答文本  "}}]}"""
        assertEquals("  解答文本  ", PhotoSolveProtocol.extractModelContent(resp))
    }

    @Test fun psV98713_extractJsonObjectCodeFenced() {
        val text = "```json\n{\"question\":\"q\",\"subject\":\"物理\"}\n```"
        val obj = PhotoSolveProtocol.extractJsonObject(text)
        assertTrue(obj!!.startsWith("{"))
        assertTrue(obj.endsWith("}"))
        assertTrue(obj.contains("\"subject\":\"物理\""))
        assertFalse(obj.contains("```"))
    }

    @Test fun psV98714_extractJsonObjectNested() {
        val text = "前言 {\"question\":\"q\",\"meta\":{\"level\":3,\"tags\":[\"导数\"]}} 后记"
        val obj = PhotoSolveProtocol.extractJsonObject(text)
        assertTrue(obj!!.contains("\"meta\""))
        assertTrue(obj.contains("\"level\":3"))
        assertFalse(obj.contains("后记"))
    }

    @Test fun psV98715_isTruncatedBareBraceAndFence() {
        assertTrue(PhotoSolveProtocol.isTruncatedJson("{"))
        assertTrue(PhotoSolveProtocol.isTruncatedJson("  {\"question\":\"q\""))
        // 代码围栏开头不以 { 起始，不判截断（走抠取/兜底路径）
        assertFalse(PhotoSolveProtocol.isTruncatedJson("```json\n{\"question\":\"q\""))
    }

    @Test fun psV98716_isTruncatedArrayAndNestedComplete() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson("[{\"question\":\"q\"}]"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(
            "{\"question\":\"q\",\"meta\":{\"a\":1}}"))
    }

    @Test fun psV98717_parseResultCodeFenced() {
        val r = PhotoSolveProtocol.parseResult(
            "```json\n{\"question\":\"题\",\"subject\":\"化学\",\"analysis\":\"析\"," +
                "\"solution_steps\":[\"步1\"],\"conclusion\":\"结\"," +
                "\"score_points\":[\"点1\"],\"pitfalls\":[\"错1\"]}\n```")
        assertTrue(r.isComplete())
        assertEquals("化学", r.subject)
        assertEquals("结", r.conclusion)
    }

    @Test fun psV98718_parseResultWhitespaceFieldsMissing() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"  ","subject":"数学","analysis":"析","solution_steps":["步1"],"conclusion":"结","score_points":["点1"],"pitfalls":["错1"]}""")
        assertFalse(r.isComplete())
        assertFalse(r.isEmpty())
        assertEquals(listOf("识别题干"), r.missingSegments())
    }

    @Test fun psV98719_resultDefaultsAllMissing() {
        val r = PhotoSolveResult()
        assertTrue(r.isEmpty())
        assertFalse(r.isComplete())
        assertEquals(
            listOf("识别题干", "学科", "思路分析", "完整解答", "结论", "得分点", "易错点"),
            r.missingSegments())
    }

    @Test fun psV98720_resultMissingOnlyConclusion() {
        val r = PhotoSolveResult(
            question = "题", subject = "生物", analysis = "析",
            solutionSteps = listOf("步1"), conclusion = "",
            scorePoints = listOf("点1"), pitfalls = listOf("错1"))
        assertFalse(r.isComplete())
        assertEquals(listOf("结论"), r.missingSegments())
        assertEquals(r, r.copy())
    }

    @Test fun psV98721_parseResultPitfallsStringScoreNull() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"q","subject":"数学","pitfalls":"单个易错点","score_points":null}""")
        assertEquals(listOf("单个易错点"), r.pitfalls)
        assertTrue(r.scorePoints.isEmpty())
        assertTrue(r.missingSegments().contains("得分点"))
    }

    @Test fun psV98722_parseResultNestedFieldTypesFiltered() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":{"text":"q"},"subject":["数学"],"solution_steps":[["步1"],"步2",null,"  "]}""")
        assertEquals("", r.question)
        assertEquals("", r.subject)
        assertEquals(listOf("步2"), r.solutionSteps)
    }

    @Test fun psV98723_parseResultDuplicateKeyLastWins() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"q","subject":"物理","subject":"化学"}""")
        assertEquals("化学", r.subject)
    }

    @Test fun psV98724_parseResultUnicodeEscapes() {
        val r = PhotoSolveProtocol.parseResult(
            "{\"question\":\"q\",\"subject\":\"\\u6570\\u5b66\",\"conclusion\":\"x=2\"}")
        assertEquals("数学", r.subject)
        assertEquals("x=2", r.conclusion)
    }

    @Test fun psV98725_mapHttp403KeepsServerMsg() {
        val e = PhotoSolveProtocol.mapHttpError(
            403, """{"error":{"message":"forbidden by policy"}}""", "DeepSeek")
        assertTrue(e.message!!.contains("HTTP 403"))
        assertTrue(e.message!!.contains("forbidden by policy"))
        assertFalse(e.message!!.contains("401"))
    }

    @Test fun psV98726_mapHttp408GenericBranch() {
        val e = PhotoSolveProtocol.mapHttpError(408, null, "豆包")
        assertTrue(e.message!!.contains("HTTP 408"))
        assertTrue(e.message!!.contains("接口返回异常"))
    }

    @Test fun psV98727_mapHttpNumericServerMsgStillStatus() {
        val e = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":123}}""", "DeepSeek")
        assertTrue(e.message!!.contains("HTTP 500"))
        val e2 = PhotoSolveProtocol.mapHttpError(
            502, """{"error":"not an object"}""", "豆包")
        assertTrue(e2.message!!.contains("HTTP 502"))
    }

    @Test fun psV98728_mapHttp401SameForDoubao() {
        val e = PhotoSolveProtocol.mapHttpError(
            401, """{"error":{"message":"invalid key detail"}}""", "豆包")
        assertTrue(e.message!!.contains("401"))
        assertTrue(e.message!!.contains("API Key 无效或已过期"))
        assertTrue(e.message!!.contains("我的 → 设置"))
    }

    @Test fun psV98729_errorFactoriesFormatting() {
        assertTrue(PhotoSolveProtocol.noApiKeyError().message!!.contains("DeepSeek / 豆包 API Key"))
        assertTrue(PhotoSolveProtocol.ocrEmptyError().message!!.contains("豆包视觉模型"))
        assertEquals("网络连接失败：。请检查网络后重试。",
            PhotoSolveProtocol.networkError("").message)
        assertTrue(PhotoSolveProtocol.badResponseError("空响应").message!!.contains("空响应"))
    }

    @Test fun psV98730_classifyConnectAndUnknownHost() {
        val e1 = PhotoSolveProtocol.classifyIOException(ConnectException("connection refused"))
        assertTrue(e1.message!!.contains("网络连接失败"))
        assertTrue(e1.message!!.contains("connection refused"))
        val e2 = PhotoSolveProtocol.classifyIOException(UnknownHostException("api.example.invalid"))
        assertTrue(e2.message!!.contains("网络连接失败"))
        assertFalse(e2.message!!.contains("请求超时"))
    }

    @Test fun psV98731_classifyNullMessage() {
        val e = PhotoSolveProtocol.classifyIOException(IOException())
        assertTrue(e.message!!.contains("未知网络错误"))
    }

    @Test fun psV98732_classifyTimeoutCaseVariants() {
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("TIMEOUT"))
            .message!!.contains("请求超时"))
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("Request Timed Out"))
            .message!!.contains("请求超时"))
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("socket closed"))
            .message!!.contains("网络连接失败"))
    }

    @Test fun psV98733_mockMathSubjectEquation() {
        val r = PhotoSolveProtocol.mockResultFor("数学")
        assertTrue(r.isComplete())
        assertEquals("数学", r.subject)
        assertTrue(r.conclusion.contains("x = 2 或 x = 3"))
        assertEquals(3, r.solutionSteps.size)
        // 与默认二次函数最值题不是同一道
        assertFalse(r.conclusion.contains("最大值是 6"))
    }

    @Test fun psV98734_mockTypePriorityAndUnknownType() {
        // 题型优先于学科：物理+选择仍返回数学选择题 canned
        val typed = PhotoSolveProtocol.mockResultFor("物理", "选择")
        assertEquals("数学", typed.subject)
        assertTrue(typed.conclusion.contains("A"))
        // 未知题型回落学科 canned
        val fallback = PhotoSolveProtocol.mockResultFor("物理", "未知题型")
        assertEquals("物理", fallback.subject)
        assertTrue(fallback.conclusion.contains("5 m/s²"))
    }

    @Test fun psV98735_mockBlankAndSpacedType() {
        val chem = PhotoSolveProtocol.mockResultFor("化学", "")
        assertEquals("化学", chem.subject)
        assertTrue(chem.conclusion.contains("2.24 L"))
        // 题型带空格不精确匹配，回落学科（数学方程题）
        val spaced = PhotoSolveProtocol.mockResultFor("数学", " 选择")
        assertTrue(spaced.conclusion.contains("x = 2 或 x = 3"))
    }

    @Test fun psV98736_mockExperimentNumbers() {
        val exp = PhotoSolveProtocol.mockResultFor("物理", "实验")
        assertTrue(exp.isComplete())
        assertEquals("物理", exp.subject)
        assertTrue(exp.solutionSteps.any { it.contains("T = 5 × 0.02 s = 0.10 s") })
        assertTrue(exp.conclusion.contains("0.80 m/s²"))
        assertEquals(2, exp.scorePoints.size)
    }

    @Test fun psV98737_mockEnglishNeither() {
        val eng = PhotoSolveProtocol.mockResultFor("英语")
        assertTrue(eng.isComplete())
        assertTrue(eng.solutionSteps.any { it.contains("neither") })
        assertTrue(eng.pitfalls.any { it.contains("are") })
        assertEquals("答案：is。", eng.conclusion)
    }

    @Test fun psV98738_mockUnknownSubjectUnknownTypeEqualsDefault() {
        assertEquals(PhotoSolveProtocol.mockResponseJson(),
            PhotoSolveProtocol.mockResponseJsonFor("未知学科", "未知题型"))
        assertEquals(PhotoSolveProtocol.mockResult(),
            PhotoSolveProtocol.mockResultFor("未知学科", "未知题型"))
    }

    /**
     * 二面角钝角锁定（v987 变体）：法向量数量积得 cosθ = -3/5，
     * θ 为钝角（约 126.87°），sinθ = 4/5，tanθ = -4/3，负号不能丢，
     * 不得误报补角约 53.13° 的正切 4/3。法向量只用数量积列方程组。
     */
    @Test fun psV98739_dihedralObtuseTanMinusFourThirds() {
        val canned = """{"question":"求二面角的正切值","subject":"数学","analysis":"设两个平面的法向量，用数量积求夹角余弦，并结合图形判定二面角为钝角","solution_steps":["第1步：设平面法向量 n=(x,y,z)，由 n·a=0、n·b=0 列方程组解出法向量","第2步：由数量积得 cosθ=-3/5<0，故 θ 为钝角","第3步：sinθ=√(1-cos²θ)=4/5，tanθ=sinθ/cosθ=-4/3"],"conclusion":"tanθ=-4/3","score_points":["得分点1：法向量列方程组求解","得分点2：钝角判定与负号保留"],"pitfalls":["易错点1：丢负号误得 4/3","易错点2：误用补角"]}"""
        val r = PhotoSolveProtocol.parseResult(canned)
        assertTrue(r.isComplete())
        assertEquals("tanθ=-4/3", r.conclusion)
        assertTrue(r.solutionSteps.any { it.contains("cosθ=-3/5") })
        assertTrue(r.solutionSteps.any { it.contains("sinθ=√(1-cos²θ)=4/5") })
        assertFalse(canned.contains("53.13"))
        assertFalse(r.conclusion.contains("tanθ=4/3"))
        listOf("叉乘", "叉积", "混合积", "行列式").forEach {
            assertFalse(it, canned.contains(it))
        }
    }

    /**
     * 点到平面距离锁定：法向量 n=(1,2,2) 由数量积方程组解出，
     * AP=(3,0,4)，d=|AP·n|/|n|=|3+8|/3=11/3，只用数量积与投影，
     * 不得出现超纲工具字样。
     */
    @Test fun psV98740_pointPlaneDistanceDotOnly() {
        val canned = """{"question":"求点 P 到平面的距离","subject":"数学","analysis":"先由数量积列方程组求平面法向量，再用投影求点面距离","solution_steps":["第1步：设平面法向量 n=(x,y,z)，由 n·a=0、n·b=0 列方程组解得 n=(1,2,2)","第2步：AP=(3,0,4)，数量积 AP·n=3+0+8=11，|n|=3","第3步：d=|AP·n|/|n|=11/3"],"conclusion":"点 P 到平面的距离为 11/3","score_points":["得分点1：法向量列方程组求解","得分点2：投影公式求距离"],"pitfalls":["易错点1：忘记除以 |n|","易错点2：AP 坐标写错"]}"""
        val r = PhotoSolveProtocol.parseResult(canned)
        assertTrue(r.isComplete())
        assertEquals("点 P 到平面的距离为 11/3", r.conclusion)
        assertTrue(r.solutionSteps.any { it.contains("AP·n=3+0+8=11") })
        assertTrue(r.solutionSteps.any { it.contains("d=|AP·n|/|n|=11/3") })
        listOf("叉乘", "叉积", "混合积", "行列式").forEach {
            assertFalse(it, canned.contains(it))
        }
    }
}
