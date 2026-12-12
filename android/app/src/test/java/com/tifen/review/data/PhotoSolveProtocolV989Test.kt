package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.io.InterruptedIOException

/**
 * StudyBot v9.89 复核线 拍照解题 +40（PS-V989-01..40）。
 * 只用 TEST-MOCK 哨兵与虚构占位（ep-test-989、QUJD），不用真实 Key、不联网。
 * 基线 v9.88 合入树拍照用例 2723（78 个 PhotoSolve*.kt 实数），
 * 合入后预期 2723 + 40 = 2763。
 * 合入目标路径：android/app/src/test/java/com/tifen/review/data/
 */
class PhotoSolveProtocolV989Test {

    @Test fun psV98901_sentinelNotBlankOrPadded() {
        assertEquals("TEST-MOCK", PhotoSolveProtocol.MOCK_SENTINEL_KEY)
        assertFalse(PhotoSolveProtocol.MOCK_SENTINEL_KEY == " TEST-MOCK")
        assertFalse(PhotoSolveProtocol.MOCK_SENTINEL_KEY == "TEST-MOCK ")
        assertTrue(PhotoSolveProtocol.REQUEST_TIMEOUT_SECONDS > 0)
        assertTrue(PhotoSolveProtocol.MAX_IMAGE_DIMENSION >= 1024)
    }

    @Test fun psV98902_defaultModelProviderVariants() {
        assertEquals("doubao-seed-1-6-vision-250815", PhotoSolveProtocol.defaultModel("豆包"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel("豆包2"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(" 豆包"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(""))
    }

    @Test fun psV98903_endpointHttpsAndProviderFallback() {
        assertTrue(PhotoSolveProtocol.endpointUrl("豆包").startsWith("https://"))
        assertTrue(PhotoSolveProtocol.endpointUrl("DeepSeek").startsWith("https://"))
        assertTrue(PhotoSolveProtocol.endpointUrl("未知服务商").contains("api.deepseek.com"))
        assertFalse(PhotoSolveProtocol.endpointUrl("豆包").contains("deepseek"))
    }

    @Test fun psV98904_buildRequestDoubaoImageDataUrl() {
        val json = PhotoSolveProtocol.buildRequestJson("豆包", "ep-test-989", "看图求解", "QUJD")
        assertTrue(json.contains("data:image/jpeg;base64,QUJD"))
        assertTrue(json.contains("\"type\":\"image_url\""))
        assertTrue(json.contains("\"type\":\"text\""))
        assertTrue(json.indexOf("image_url") < json.indexOf("看图求解"))
    }

    @Test fun psV98905_buildRequestCustomModelKept() {
        val json = PhotoSolveProtocol.buildRequestJson("DeepSeek", "custom-model-989", "题干", null)
        assertTrue(json.contains("\"model\":\"custom-model-989\""))
        assertFalse(json.contains("deepseek-chat"))
    }

    @Test fun psV98906_buildRequestBlankOcrNoStemLabel() {
        val json = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", "   ", null)
        assertFalse(json.contains("照片识别出的题干文字"))
        assertTrue(json.contains("请解答下面这道题"))
    }

    @Test fun psV98907_buildRequestOcrQuoteAndNewlineEscaped() {
        val json = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "他说\"好\"\n第二行", null)
        assertTrue(json.contains("\\\"好\\\""))
        assertTrue(json.contains("\\n第二行"))
    }

    @Test fun psV98908_buildRequestDoubaoWhitespaceImageNoDataUrl() {
        val json = PhotoSolveProtocol.buildRequestJson("豆包", "ep-test-989", "纯文字", "\n\t ")
        assertFalse(json.contains("data:image"))
        assertTrue(json.contains("纯文字"))
    }

    @Test fun psV98909_systemPromptNoMarkdownFenceInstruction() {
        val p = PhotoSolveProtocol.systemPrompt
        assertTrue(p.contains("不要用 ``` 包裹"))
        assertTrue(p.contains("高考答题卡标准"))
        assertTrue(p.contains("不要只给答案"))
    }

    @Test fun psV98910_extractModelContentFirstChoiceOnly() {
        val body = """{"choices":[{"message":{"content":"第一"}},{"message":{"content":"第二"}}]}"""
        assertEquals("第一", PhotoSolveProtocol.extractModelContent(body))
    }

    @Test fun psV98911_extractModelContentMissingMessage() {
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{"choices":[{"message":{}}]}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("""{}"""))
        assertNull(PhotoSolveProtocol.extractModelContent("[]"))
    }

    @Test fun psV98912_extractJsonObjectTrailingText() {
        val text = "{\"question\":\"q\",\"subject\":\"物理\"} 以上是解答。"
        val obj = PhotoSolveProtocol.extractJsonObject(text)
        assertEquals("{\"question\":\"q\",\"subject\":\"物理\"}", obj)
    }

    @Test fun psV98913_extractJsonObjectNestedArray() {
        val text = "前言 {草稿} {\"solution_steps\":[\"a\",\"b\"],\"conclusion\":\"c\"}"
        val obj = PhotoSolveProtocol.extractJsonObject(text)
        assertTrue(obj!!.contains("\"conclusion\":\"c\""))
        assertFalse(obj.contains("草稿"))
    }

    @Test fun psV98914_isTruncatedLeadingWhitespace() {
        assertTrue(PhotoSolveProtocol.isTruncatedJson("  {\"question\":\"q\",\"steps\":[\"a\""))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("  {\"question\":\"q\"}"))
    }

    @Test fun psV98915_isTruncatedPreambleNotTruncated() {
        assertFalse(PhotoSolveProtocol.isTruncatedJson("解答如下 {\"question\":\"q\""))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("   "))
    }

    @Test fun psV98916_parseResultNumericFieldsBlank() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":42,"subject":true,"conclusion":3.14}""")
        assertEquals("", r.question)
        assertEquals("", r.subject)
        assertEquals("", r.conclusion)
        assertTrue(r.isEmpty())
    }

    @Test fun psV98917_parseResultMixedListFiltered() {
        val r = PhotoSolveProtocol.parseResult(
            """{"solution_steps":["步1",42,null,"步2"],"pitfalls":[true,"错1"]}""")
        assertEquals(listOf("步1", "步2"), r.solutionSteps)
        assertEquals(listOf("错1"), r.pitfalls)
    }

    @Test fun psV98918_parseResultScorePitfallsStringForm() {
        val r = PhotoSolveProtocol.parseResult(
            """{"score_points":"单点字符串","pitfalls":"单错字符串"}""")
        assertEquals(listOf("单点字符串"), r.scorePoints)
        assertEquals(listOf("单错字符串"), r.pitfalls)
    }

    @Test fun psV98919_parseResultWhitespaceOnlyText() {
        val r = PhotoSolveProtocol.parseResult("   \n  ")
        assertTrue(r.isEmpty())
        assertEquals(7, r.missingSegments().size)
        assertTrue(r.solutionSteps.isEmpty())
    }

    @Test fun psV98920_resultWhitespaceSegmentNotComplete() {
        val r = PhotoSolveResult(
            question = " ", subject = "数学", analysis = "析",
            solutionSteps = listOf("步1"), conclusion = "结",
            scorePoints = listOf("点1"), pitfalls = listOf("错1"))
        assertFalse(r.isComplete())
        assertEquals(listOf("识别题干"), r.missingSegments())
        assertFalse(r.isEmpty())
    }

    @Test fun psV98921_resultMissingOrderStable() {
        val r = PhotoSolveResult(subject = "物理", conclusion = "结")
        assertEquals(
            listOf("识别题干", "思路分析", "完整解答", "得分点", "易错点"),
            r.missingSegments())
    }

    @Test fun psV98922_resultDefaultEmpty() {
        val r = PhotoSolveResult()
        assertTrue(r.isEmpty())
        assertFalse(r.isComplete())
        assertEquals(
            listOf("识别题干", "学科", "思路分析", "完整解答", "结论", "得分点", "易错点"),
            r.missingSegments())
    }

    @Test fun psV98923_mapHttp401KeyInvalid() {
        val e = PhotoSolveProtocol.mapHttpError(401, null, "DeepSeek")
        assertTrue(e.message!!.contains("401"))
        assertTrue(e.message!!.contains("API Key 无效"))
        assertFalse(e.message!!.contains("余额不足"))
    }

    @Test fun psV98924_mapHttp404ProviderCaseSensitive() {
        val e = PhotoSolveProtocol.mapHttpError(404, null, "豆包 ")
        assertTrue(e.message!!.contains("404"))
        assertFalse(e.message!!.contains("推理接入点"))
    }

    @Test fun psV98925_mapHttp400ServerMessageKept() {
        val e = PhotoSolveProtocol.mapHttpError(
            400, """{"error":{"message":"invalid model"}}""", "豆包")
        assertTrue(e.message!!.contains("HTTP 400"))
        assertTrue(e.message!!.contains("invalid model"))
    }

    @Test fun psV98926_mapHttp502BlankServerMessage() {
        val e = PhotoSolveProtocol.mapHttpError(
            502, """{"error":{"message":"  "}}""", "DeepSeek")
        assertTrue(e.message!!.contains("HTTP 502"))
        assertFalse(e.message!!.contains("HTTP 502："))
    }

    @Test fun psV98927_errorFactoriesActionable() {
        assertTrue(PhotoSolveProtocol.noApiKeyError().message!!.contains("设置"))
        assertTrue(PhotoSolveProtocol.networkError("断开").message!!.contains("断开"))
        assertTrue(PhotoSolveProtocol.badResponseError("空响应").message!!.contains("空响应"))
        assertTrue(PhotoSolveProtocol.ocrEmptyError().message!!.contains("豆包"))
    }

    @Test fun psV98928_classifyInterruptedIOException() {
        val e = PhotoSolveProtocol.classifyIOException(InterruptedIOException("interrupted"))
        assertTrue(e.message!!.contains("请求超时"))
        assertTrue(e.message!!.contains("60 秒"))
    }

    @Test fun psV98929_classifyTimedOutUppercase() {
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("TIMED OUT"))
            .message!!.contains("请求超时"))
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("TimeoutException"))
            .message!!.contains("请求超时"))
    }

    @Test fun psV98930_classifyEmptyMessageNetwork() {
        val e = PhotoSolveProtocol.classifyIOException(IOException(""))
        assertTrue(e.message!!.contains("网络连接失败"))
        assertTrue(e.message!!.contains("未知网络错误"))
    }

    @Test fun psV98931_mockEnglishNeither() {
        val r = PhotoSolveProtocol.mockResultFor("英语")
        assertTrue(r.isComplete())
        assertEquals("英语", r.subject)
        assertEquals("答案：is。", r.conclusion)
    }

    @Test fun psV98932_mockMathSubjectEquation() {
        val r = PhotoSolveProtocol.mockResultFor("数学")
        assertTrue(r.isComplete())
        assertEquals("数学", r.subject)
        assertTrue(r.conclusion.contains("x = 2 或 x = 3"))
        assertTrue(r.solutionSteps.any { it.contains("(x - 2)(x - 3)") })
    }

    @Test fun psV98933_mockExperimentType() {
        val r = PhotoSolveProtocol.mockResultFor("物理", "实验")
        assertTrue(r.isComplete())
        assertTrue(r.conclusion.contains("0.80 m/s²"))
        assertTrue(r.solutionSteps.any { it.contains("T = 5 × 0.02") })
    }

    @Test fun psV98934_mockTypeTakesPriorityOverSubject() {
        val r = PhotoSolveProtocol.mockResultFor("物理", "选择")
        assertEquals("数学", r.subject)
        assertTrue(r.conclusion.contains("答案：A"))
    }

    @Test fun psV98935_mockUnknownTypeFallsToSubject() {
        val r = PhotoSolveProtocol.mockResultFor("化学", "未知题型")
        assertEquals("化学", r.subject)
        assertTrue(r.conclusion.contains("2.24 L"))
    }

    @Test fun psV98936_mockBlankTypeSubjectBranch() {
        assertEquals(PhotoSolveProtocol.mockResponseJsonFor("生物"),
            PhotoSolveProtocol.mockResponseJsonFor("生物", ""))
        assertTrue(PhotoSolveProtocol.mockResultFor("生物", " ").isComplete())
    }

    @Test fun psV98937_mockRoundTripParseComplete() {
        listOf("数学", "物理", "化学", "生物", "英语").forEach { s ->
            val r = PhotoSolveProtocol.parseResult(PhotoSolveProtocol.mockResponseJsonFor(s))
            assertTrue(s, r.isComplete())
            assertEquals(s, r.subject)
        }
    }

    @Test fun psV98938_mockTypesAllComplete() {
        listOf("选择", "填空", "计算", "证明", "实验", "作图描述").forEach { t ->
            val r = PhotoSolveProtocol.mockResultFor("数学", t)
            assertTrue(t, r.isComplete())
            assertTrue(t, r.missingSegments().isEmpty())
        }
    }

    /**
     * 线面角锁定（v989 变体）：平面法向量 n=(1,2,2) 只用数量积方程组解出，
     * 直线方向向量 s=(2,-1,2)，s·n=4、|s|=3、|n|=3，
     * sinθ=|s·n|/(|s||n|)=4/9（线面角取锐角/直角，sin 非负）。
     */
    @Test fun psV98939_linePlaneAngleSinFourNinths() {
        val canned = """{"question":"求直线与平面所成角的正弦值","subject":"数学","analysis":"先由数量积列方程组求平面法向量，再用方向向量与法向量的数量积求线面角正弦","solution_steps":["第1步：设平面法向量 n=(x,y,z)，由 n·a=0、n·b=0 列方程组解得 n=(1,2,2)","第2步：直线方向向量 s=(2,-1,2)，数量积 s·n=2-2+4=4","第3步：|s|=3，|n|=3，sinθ=|s·n|/(|s||n|)=4/9"],"conclusion":"线面角的正弦值为 4/9","score_points":["得分点1：法向量列方程组求解","得分点2：线面角公式用正弦"],"pitfalls":["易错点1：线面角误用余弦公式","易错点2：忘记取绝对值"]}"""
        val r = PhotoSolveProtocol.parseResult(canned)
        assertTrue(r.isComplete())
        assertEquals("线面角的正弦值为 4/9", r.conclusion)
        assertTrue(r.solutionSteps.any { it.contains("s·n=2-2+4=4") })
        assertTrue(r.solutionSteps.any { it.contains("sinθ=|s·n|/(|s||n|)=4/9") })
        listOf("叉乘", "叉积", "混合积", "行列式").forEach {
            assertFalse(it, canned.contains(it))
        }
    }

    /**
     * 点到直线距离锁定（v989 变体）：只用投影法，
     * AP=(3,4,0)，直线单位方向 e=(1,0,0)，AP·e=3，
     * d=√(|AP|²-(AP·e)²)=√(25-9)=4。
     */
    @Test fun psV98940_pointLineDistanceProjectionOnly() {
        val canned = """{"question":"求点 P 到直线的距离","subject":"数学","analysis":"用投影法：先求 AP 在直线方向上的投影数量，再由勾股关系求垂线段长","solution_steps":["第1步：AP=(3,4,0)，直线单位方向向量 e=(1,0,0)","第2步：数量积 AP·e=3，|AP|²=25","第3步：d=√(|AP|²-(AP·e)²)=√(25-9)=4"],"conclusion":"点 P 到直线的距离为 4","score_points":["得分点1：投影数量求解","得分点2：勾股关系求距离"],"pitfalls":["易错点1：直接用 |AP| 当距离","易错点2：投影数量忘记平方"]}"""
        val r = PhotoSolveProtocol.parseResult(canned)
        assertTrue(r.isComplete())
        assertEquals("点 P 到直线的距离为 4", r.conclusion)
        assertTrue(r.solutionSteps.any { it.contains("AP·e=3") })
        assertTrue(r.solutionSteps.any { it.contains("d=√(|AP|²-(AP·e)²)=√(25-9)=4") })
        listOf("叉乘", "叉积", "混合积", "行列式").forEach {
            assertFalse(it, canned.contains(it))
        }
    }
}
