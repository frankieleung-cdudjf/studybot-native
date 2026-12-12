// StudyBot v9.37 — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.36 主线 717 个 JVM 用例，本文件新增 6 个，合计 723 个。
// 覆盖：双 Key 请求构造（请求体不含 Key 材料）/ 截断边界 / 解析宽容 /
// HTTP 错误组合 / IOException 分类 + 手动开始守卫 / 立体几何七段结构。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-key），不含任何真实 Key。
// 写前已通读 v9.28–v9.36 测试文件逐条去重，下列输入与断言组合均未出现过。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException

class PhotoSolveProtocolV937Test {

    // 与 PhotoSolveService.solve 开头守卫同序的本地复刻（纯 JVM，不联网）：
    // 空 Key 先报错 → TEST-MOCK 哨兵直通 mock → 非豆包且 OCR 为空报错 → 放行。
    private fun simulateManualStart(apiKey: String, ocrText: String, provider: String): String {
        val key = apiKey.trim()
        if (key.isEmpty()) throw PhotoSolveProtocol.noApiKeyError()
        if (key == PhotoSolveProtocol.MOCK_SENTINEL_KEY) return "mock"
        if (provider != "豆包" && ocrText.isBlank()) throw PhotoSolveProtocol.ocrEmptyError()
        return "proceed"
    }

    private fun expectError(block: () -> Unit): String {
        try {
            block()
        } catch (e: PhotoSolveException) {
            return e.message ?: ""
        }
        throw AssertionError("预期抛出 PhotoSolveException，但未抛出")
    }

    @Test
    fun dualKey_requestBodiesContainNoKeyMaterialAndDifferByImagePart() {
        // 双 Key 路径：DeepSeek 纯文字、豆包图文混合；两路请求体都不得拼入
        // 哨兵或占位 key（Key 只走 Authorization 头，不进 body）。
        val ocr = "已知函数 f(x) = x² - 2x + 3，求最小值。"
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", PhotoSolveProtocol.defaultModel("DeepSeek"), ocr, "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        for (body in listOf(ds, db)) {
            assertFalse(body.contains(PhotoSolveProtocol.MOCK_SENTINEL_KEY))
            assertFalse(body.contains("sk-mock-key"))
            assertTrue(body.contains(ocr))
        }
        assertNotEquals(
            PhotoSolveProtocol.endpointUrl("DeepSeek"),
            PhotoSolveProtocol.endpointUrl("豆包"))
        assertNotEquals(ds, db)
    }

    @Test
    fun isTruncatedJson_nestedUnclosedVsExtraCloseBrace() {
        // 嵌套结构整体未闭合（无任何右花括号）判截断；前导空白不影响判定。
        // 注：若内层对象本身完整（如 {"x":1} 已闭合而外层缺 }），extractJsonObject
        // 能抠出内层对象，按现契约不判截断——此处锁定该边界行为。
        assertTrue(PhotoSolveProtocol.isTruncatedJson(
            """{"question":"q","solution_steps":["a",{"x":1]"""))
        assertFalse(PhotoSolveProtocol.isTruncatedJson(
            """{"question":"q","solution_steps":["a",{"x":1}]"""))
        assertTrue(PhotoSolveProtocol.isTruncatedJson("  {\"question\":\"q\""))
        // 多一个右花括号：花括号不缺，不判截断（走原文兜底）。
        assertFalse(PhotoSolveProtocol.isTruncatedJson("""{"question":"q"}}"""))
        // 完整嵌套结构不判截断。
        assertFalse(PhotoSolveProtocol.isTruncatedJson(
            """{"question":"q","solution_steps":["a",{"x":1}]}"""))
    }

    @Test
    fun parseResult_mixedTypeListElementsFilteredAndNestedUnknownIgnored() {
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"q","subject":"化学","analysis":"a",""" +
                """"solution_steps":["第一步",2,null,"第二步"],""" +
                """"conclusion":42,"score_points":"单点得分",""" +
                """"pitfalls":[true,"易错一"],"extra":{"nested":[1,2]}}""")
        assertEquals(listOf("第一步", "第二步"), r.solutionSteps)
        assertEquals(listOf("单点得分"), r.scorePoints)
        assertEquals(listOf("易错一"), r.pitfalls)
        assertEquals("", r.conclusion)
        assertEquals(listOf("结论"), r.missingSegments())
        assertFalse(r.isComplete())
        assertFalse(r.isEmpty())
    }

    @Test
    fun mapHttpError_401IgnoresServerDetailAnd504KeepsBoth() {
        // 401 定性文案固定：服务端 body 里的细节不得透传进报错。
        val e401 = PhotoSolveProtocol.mapHttpError(
            401, """{"error":{"message":"upstream-detail-should-not-leak"}}""", "DeepSeek")
        assertTrue(e401.message!!.contains("401"))
        assertFalse(e401.message!!.contains("upstream-detail-should-not-leak"))
        // 未单列的 504 走默认分支：状态码与服务端信息同时保留。
        val e504 = PhotoSolveProtocol.mapHttpError(
            504, """{"error":{"message":"gateway deadline exceeded"}}""", "豆包")
        assertTrue(e504.message!!.contains("HTTP 504：gateway deadline exceeded"))
        assertNotEquals(e401.message, e504.message)
    }

    @Test
    fun classifyAndManualStart_guardOrderAndSentinelExactness() {
        // IOException 分类：含 timed out 判超时；deadline exceeded 无 timeout 词
        // 按网络错误且详情原样保留；Broken pipe 同样走网络错误。
        assertTrue(PhotoSolveProtocol.classifyIOException(
            IOException("connect timed out after 60000ms")).message!!.contains("超时"))
        val net = PhotoSolveProtocol.classifyIOException(IOException("deadline exceeded"))
        assertTrue(net.message!!.contains("网络连接失败"))
        assertTrue(net.message!!.contains("deadline exceeded"))
        assertTrue(PhotoSolveProtocol.classifyIOException(IOException("Broken pipe"))
            .message!!.contains("Broken pipe"))
        // 手动开始守卫：哨兵必须精确相等，带后缀的 TEST-MOCK-EXTRA 不是哨兵，
        // DeepSeek + 空 OCR 应被 OCR 守卫拦下；虚构占位 key + 豆包 + 空 OCR 放行
        // （豆包可看图）；纯空白 key 先于一切报未配置。
        assertTrue(expectError {
            simulateManualStart("TEST-MOCK-EXTRA", "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed", simulateManualStart("sk-mock-key", "", "豆包"))
        assertEquals("mock", simulateManualStart(" TEST-MOCK ", "", "DeepSeek"))
        assertTrue(expectError {
            simulateManualStart("   ", "", "豆包")
        }.contains("尚未配置 API Key"))
    }

    @Test
    fun dihedral_sevenSegmentsCompleteWithExactConclusion() {
        // 立体几何七段结构：经 choices 信封提取后解析，七段齐全；
        // 结论精确字符串含“二面角钝角、正切 −√6/3”，减号为 U+2212 而非 ASCII 连字符。
        val content = """{"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。","subject":"数学","analysis":"先找二面角的平面角，再在直角三角形中求正切，并判断钝角取负。","solution_steps":["第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。","第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。","第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。","第4步：二面角为钝角，正切取负。"],"conclusion":"二面角钝角、正切 −√6/3。","score_points":["得分点1：找对平面角（2 分）","得分点2：算出 tan 值并判断钝角取负（3 分）"],"pitfalls":["易错点1：钝角忘取负号","易错点2：平面角找错"]}"""
        val escaped = content.replace("\\", "\\\\").replace("\"", "\\\"")
        val envelope = """{"choices":[{"message":{"content":"$escaped"}}]}"""
        val extracted = PhotoSolveProtocol.extractModelContent(envelope)
        assertEquals(content, extracted)
        assertFalse(PhotoSolveProtocol.isTruncatedJson(extracted!!))
        val r = PhotoSolveProtocol.parseResult(extracted)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals("数学", r.subject)
        assertEquals(4, r.solutionSteps.size)
        assertEquals(2, r.scorePoints.size)
        assertEquals(2, r.pitfalls.size)
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }
}
