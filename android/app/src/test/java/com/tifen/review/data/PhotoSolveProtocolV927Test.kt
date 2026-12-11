// StudyBot v9.27 Lane D — 拍照解题 iOS 三处相邻差异修复的 JVM 侧锁定（不联网、不用真实 Key）。
//
// 本线只改 iOS 生产代码（ios/StudyBot/PhotoSolveService.swift）：
// ① isComplete / missingSegments 字符串段改用 isBlank 口径（与安卓 isNotBlank 对齐）；
// ② 豆包发图条件改用 isBlank 口径（与安卓 isNullOrBlank 对齐）；
// ③ model 回填移到哨兵之前（与安卓 solve() 顺序一致）。
// 安卓生产代码本轮未动；本文件把上述共享契约在 JVM 侧再锁一遍，锁定 iOS 对齐后的
// 安卓侧行为，供双端对照。写前已通读 V914–V926 的 isComplete / missingSegments /
// 请求构造用例逐条去重，以下候选因重复而删掉、并用括号内备选顶上：
// ① 七段全为纯空白字符串（直接构造，V923 result_blankOnlyFieldsNotComplete 已有）
//    → 改走 parseResult JSON 路径、且只让单个字符串段为空白；
// ② 豆包 base64 "   " 纯空格退化纯文字（V917/V923 已有）→ 制表符+换行混合空白；
// ③ 豆包 base64 "" 空串退化纯文字（V921 已有）→ "\r\n" 回车换行空白；
// ④ DeepSeek 传纯空白串 base64 仍纯文字（V926 已有）→ 本轮不重复；
// ⑤ 只缺学科与结论的缺失顺序（V923 已有）→ 本轮只测空白段单缺与四字符串段全缺；
// ⑥ 步骤/得分点/易错点列表空白元素滤除（V917/V921 已有）→ 本轮只测字符串段，
//    列表段仍用非空白元素；
// ⑦ model 回填顺序：solve() 需 Android Context/OkHttp，JVM harness 无法覆盖，
//    iOS 侧由 scripts/check-photosolve-v99.py 的 v927 断言静态锁定，本文件不写。
// 假 Key 说明：本文件不含任何 Key 字符串；不联网、不索要真实 Key。
// 18 道三电荷题、v8.3 文件（app/）、语文均未动。
//
// 基线：origin/main 1f1bf84（v9.26 已合入），主线已有 653 个 JVM 用例。

package com.tifen.review.data

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV927Test {

    private fun parseRequest(provider: String, model: String, ocr: String, image: String?) =
        Json.parseToJsonElement(
            PhotoSolveProtocol.buildRequestJson(provider, model, ocr, image)
        ).jsonObject

    private val FIXED_PROMPT = "请解答下面这道题，按要求只输出 JSON。"

    /** 七段齐全的 JSON，仅改一个字符串段为纯空白（其余段保持完整）。 */
    private fun completeJsonWith(question: String = "题干", subject: String = "数学",
                                 analysis: String = "思路", conclusion: String = "答。"): String {
        fun esc(s: String) = s.replace("\\", "\\\\").replace("\"", "\\\"")
            .replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t")
        return """{"question":"${esc(question)}","subject":"${esc(subject)}","analysis":"${esc(analysis)}","solution_steps":["第1步：算。"],"conclusion":"${esc(conclusion)}","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
    }

    // ---------- A. isComplete / missingSegments：纯空白字符串段（走 parseResult 路径） ----------

    @Test
    fun blank_questionSpacesOnlyViaParseIsNotComplete() {
        // 仅题干为三个空格：parseResult 保留原值、isComplete 为假、缺失恰好 ["识别题干"]。
        // V923 同名义用例是直接构造且七段全空白；本用例走 JSON 解析路径、单段空白。
        val r = PhotoSolveProtocol.parseResult(completeJsonWith(question = "   "))
        assertEquals("   ", r.question)
        assertFalse(r.isComplete())
        assertEquals(listOf("识别题干"), r.missingSegments())
    }

    @Test
    fun blank_subjectTabNewlineOnlyViaParseIsNotComplete() {
        // 仅学科为制表符+换行+空格混合空白：缺失恰好 ["学科"]。
        val r = PhotoSolveProtocol.parseResult(completeJsonWith(subject = "\t\n "))
        assertFalse(r.isComplete())
        assertEquals(listOf("学科"), r.missingSegments())
    }

    @Test
    fun blank_analysisOnlyViaParseIsNotComplete() {
        // 仅思路分析为 "  \n "：缺失恰好 ["思路分析"]。
        val r = PhotoSolveProtocol.parseResult(completeJsonWith(analysis = "  \n "))
        assertFalse(r.isComplete())
        assertEquals(listOf("思路分析"), r.missingSegments())
    }

    @Test
    fun blank_conclusionSingleSpaceViaParseIsNotComplete() {
        // 仅结论为单个空格：缺失恰好 ["结论"]。
        val r = PhotoSolveProtocol.parseResult(completeJsonWith(conclusion = " "))
        assertFalse(r.isComplete())
        assertEquals(listOf("结论"), r.missingSegments())
    }

    @Test
    fun blank_allFourStringFieldsViaParseMissingExactlyFour() {
        // 四个字符串段全空白、三个列表段齐全：缺失恰好四项、按字段顺序排列。
        // V923 直接构造版的列表段含空白元素；本用例走解析路径、列表段为真实完整内容。
        val r = PhotoSolveProtocol.parseResult(
            completeJsonWith(question = " ", subject = "  ", analysis = "\t", conclusion = "\n"))
        assertFalse(r.isComplete())
        assertEquals(listOf("识别题干", "学科", "思路分析", "结论"), r.missingSegments())
    }

    @Test
    fun blank_conclusionWithTrailingSpaceStillComplete() {
        // 边界：结论非空白、仅尾随空格，仍算完整（空白口径只判全空白，不判尾随空格）。
        val r = PhotoSolveProtocol.parseResult(completeJsonWith(conclusion = "答。 "))
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
    }

    // ---------- B. isEmpty 仍用 isEmpty 口径（不随 isComplete 改 blank） ----------

    @Test
    fun empty_whitespaceOnlyQuestionIsNotEmptyButNotComplete() {
        // 仅题干为单个空格、其余六段全空：字符串非空故 isEmpty 为假；七段全空白/空故
        // isComplete 为假、缺失清单为全部七段。
        // 锁定 isEmpty 未被改成 blank 口径（与安卓 isEmpty() 的 isEmpty 口径一致）。
        val r = PhotoSolveResult(question = " ")
        assertFalse(r.isEmpty())
        assertFalse(r.isComplete())
        assertEquals(
            listOf("识别题干", "学科", "思路分析", "完整解答", "结论", "得分点", "易错点"),
            r.missingSegments())
    }

    // ---------- C. 豆包发图条件：混合空白 base64 退化纯文字 ----------

    @Test
    fun request_doubaoImageBase64TabNewlineMixDegradesToText() {
        // base64 为 " \t\n "（空格+制表符+换行混合）：isNullOrBlank 命中，退化纯文字。
        // V917/V923 只覆盖了纯空格 "   "；本用例覆盖混合空白字符。
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "求最大值", " \t\n ")
        val user = req["messages"]!!.jsonArray[1].jsonObject
        val content = user["content"]!!
        assertTrue(content is kotlinx.serialization.json.JsonPrimitive)
        assertEquals("$FIXED_PROMPT\n\n照片识别出的题干文字：\n求最大值", content.jsonPrimitive.content)
        assertFalse(req.toString().contains("image_url"))
    }

    @Test
    fun request_doubaoImageBase64CrLfOnlyDegradesToText() {
        // base64 为 "\r\n"：isNullOrBlank 命中，退化纯文字，不得拼空 image_url。
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "求最大值", "\r\n")
        val user = req["messages"]!!.jsonArray[1].jsonObject
        assertTrue(user["content"]!! is kotlinx.serialization.json.JsonPrimitive)
        assertFalse(req.toString().contains("data:image"))
    }

    @Test
    fun request_doubaoImageBase64WithSurroundingSpacesStillSends() {
        // 边界：base64 前后带空格但中间有有效内容，不是全空白，仍发图（原样透传）。
        // 锁定“只有全空白才退化”，与 iOS 改用 isBlank 后的行为一致。
        val req = parseRequest("豆包", "doubao-seed-1-6-vision-250815", "求最大值", " aGVsbG8= ")
        val user = req["messages"]!!.jsonArray[1].jsonObject
        val content = user["content"]!!.jsonArray
        assertEquals(2, content.size)
        assertEquals("image_url", content[0].jsonObject["type"]!!.jsonPrimitive.content)
        assertEquals(
            "data:image/jpeg;base64, aGVsbG8= ",
            content[0].jsonObject["image_url"]!!.jsonObject["url"]!!.jsonPrimitive.content)
    }
}
