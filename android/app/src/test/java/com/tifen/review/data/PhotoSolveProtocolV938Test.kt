// StudyBot v9.38 Lane D — 拍照解题模拟 Key 自测覆盖追加（不联网、不用真实 Key）。
// 基线 v9.37 主线 723 个 JVM 用例，本文件新增 40 个，合计 763 个。
// 覆盖：双 Key(DeepSeek/豆包)请求构造 7 / 截断与围栏边界 7 / 解析类型宽容 8 /
// HTTP 错误组合 6 / IOException 分类 5 / 手动开始守卫顺序 4 / 立体几何七段结构 3。
// 只用 TEST-MOCK 哨兵与虚构占位 key（sk-mock-key、ep-mock-938），不含任何真实 Key；
// 生产代码 0 改动。写前已通读现有全部测试文件（723 个用例名）并重点核对
// v9.28–v9.37 逐条去重，下列输入与断言组合均未出现过。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.EOFException
import java.io.IOException

class PhotoSolveProtocolV938Test {

    // 与 PhotoSolveService.solve 开头守卫同序的本地复刻（纯 JVM，不联网）：
    // Key trim → 空 Key 报错 → model trim/回填默认 → 读图失败报错 →
    // TEST-MOCK 哨兵直通 mock → 非豆包且 OCR 为空报错 → 放行。
    // 返回值带上回填后的 modelId，以同时锁定守卫顺序与 model 回填。
    private fun simulateManualStart(
        apiKey: String,
        model: String,
        bitmapReadable: Boolean,
        ocrText: String,
        provider: String
    ): String {
        val key = apiKey.trim()
        if (key.isEmpty()) throw PhotoSolveProtocol.noApiKeyError()
        val modelId = model.trim().ifEmpty { PhotoSolveProtocol.defaultModel(provider) }
        if (!bitmapReadable) throw PhotoSolveProtocol.badResponseError("读取照片失败")
        if (key == PhotoSolveProtocol.MOCK_SENTINEL_KEY) return "mock:$modelId"
        if (provider != "豆包" && ocrText.isBlank()) throw PhotoSolveProtocol.ocrEmptyError()
        return "proceed:$modelId"
    }

    private fun expectError(block: () -> Unit): String {
        try {
            block()
        } catch (e: PhotoSolveException) {
            return e.message ?: ""
        }
        throw AssertionError("预期抛出 PhotoSolveException，但未抛出")
    }

    // ================= A. 双 Key 请求构造（7） =================

    @Test
    fun dualKey_ocrContainingFakeDataUrlAndSentinelStaysTextOnlyForDeepSeek() {
        // OCR 原文里恰好含 data URL 字样与哨兵字样：DeepSeek 仍是纯文字请求，
        // 不得出现 image_url 键；OCR 内容原样保留（不是 Key 材料泄漏）。
        val ocr = "题干截图文字含 data:image/jpeg;base64,FAKE 与 TEST-MOCK 字样，求解。"
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", PhotoSolveProtocol.defaultModel("DeepSeek"), ocr, "QUJD")
        assertFalse(ds.contains("image_url"))
        assertTrue(ds.contains("data:image/jpeg;base64,FAKE"))
        assertTrue(ds.contains(ocr))
        // 豆包同一 OCR + 真图：image_url 键出现，且 data URL 是真图而非 OCR 里的 FAKE。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertTrue(db.contains("\"image_url\""))
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
    }

    @Test
    fun dualKey_doubaoEpMockModelBlankOcrSingleCharImage() {
        // 豆包 + 虚构接入点 ep-mock-938 + 空 OCR + 单字符 base64：
        // model 原样透传、图照发、user 文字只有固定提示（无 OCR 段）。
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "ep-mock-938", "", "Q")
        assertTrue(db.contains("\"model\":\"ep-mock-938\""))
        assertTrue(db.contains("data:image/jpeg;base64,Q"))
        assertFalse(db.contains("照片识别出的题干文字"))
        assertTrue(db.contains("请解答下面这道题，按要求只输出 JSON。"))
    }

    @Test
    fun dualKey_leadingSpaceProviderFallsBackDeepSeekBothEndpointAndText() {
        // provider 前导空格 " 豆包" 不是豆包：端点、默认模型、发图判定三处
        // 一律回落 DeepSeek（与既有尾随空格用例互补，此处锁前导空格）。
        assertEquals(
            "https://api.deepseek.com/chat/completions",
            PhotoSolveProtocol.endpointUrl(" 豆包"))
        assertEquals("deepseek-chat", PhotoSolveProtocol.defaultModel(" 豆包"))
        val body = PhotoSolveProtocol.buildRequestJson(
            " 豆包", PhotoSolveProtocol.defaultModel(" 豆包"), "求最小值。", "QUJD")
        assertFalse(body.contains("image_url"))
        assertTrue(body.contains("求最小值。"))
    }

    @Test
    fun dualKey_zeroWidthOcrAppendedButFullWidthSpaceOcrTreatedBlank() {
        // 零宽空格 U+200B 不算空白：OCR 段照常拼接；全角空格 U+3000 算空白：
        // OCR 段不拼接。豆包全角空格 OCR + 图仍发图。
        val zw = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "\u200B", null)
        assertTrue(zw.contains("照片识别出的题干文字"))
        assertTrue(zw.contains("\u200B"))
        val fw = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "\u3000", null)
        assertFalse(fw.contains("照片识别出的题干文字"))
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "\u3000", "QUJD")
        assertTrue(db.contains("data:image/jpeg;base64,QUJD"))
        assertFalse(db.contains("照片识别出的题干文字"))
    }

    @Test
    fun dualKey_requestDeterministicAndOcrChangeChangesBody() {
        // 同输入两次构造逐字相同（无随机字段/时间戳）；OCR 变则请求体必变。
        val ocr = "已知函数 f(x) = x² - 2x + 3，求最小值。"
        val ds1 = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        val ds2 = PhotoSolveProtocol.buildRequestJson("DeepSeek", "deepseek-chat", ocr, null)
        assertEquals(ds1, ds2)
        val db1 = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        val db2 = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), ocr, "QUJD")
        assertEquals(db1, db2)
        assertNotEquals(ds1, PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "另一道题。", null))
    }

    @Test
    fun dualKey_doubaoPaddingOnlyBase64StillSendsImage() {
        // base64 只有填充符 "====" 也是非空白：按现契约照发（不做 base64 合法性校验），
        // DeepSeek 同输入仍纯文字。锁定“只判空白、不验编码”的边界。
        val db = PhotoSolveProtocol.buildRequestJson(
            "豆包", PhotoSolveProtocol.defaultModel("豆包"), "求解。", "====")
        assertTrue(db.contains("data:image/jpeg;base64,===="))
        val ds = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", "deepseek-chat", "求解。", "====")
        assertFalse(ds.contains("image_url"))
        assertFalse(ds.contains("===="))
    }

    @Test
    fun dualKey_sameCustomModelBothProvidersOnlyImagePartDiffers() {
        // 两路用同一虚构模型名 mock-model-938：model 字段一致，
        // 差异只在豆包多 image_url 部分，OCR 与固定提示两路都在。
        val ocr = "解方程 x² - 5x + 6 = 0。"
        val ds = PhotoSolveProtocol.buildRequestJson("DeepSeek", "mock-model-938", ocr, "QUJD")
        val db = PhotoSolveProtocol.buildRequestJson("豆包", "mock-model-938", ocr, "QUJD")
        assertTrue(ds.contains("\"model\":\"mock-model-938\""))
        assertTrue(db.contains("\"model\":\"mock-model-938\""))
        assertFalse(ds.contains("image_url"))
        assertTrue(db.contains("image_url"))
        assertTrue(ds.contains(ocr) && db.contains(ocr))
        assertNotEquals(ds, db)
    }

    // ================= B. 截断 / 围栏边界（7） =================

    @Test
    fun fence_tildeJsonFenceParsesComplete() {
        // ~~~json 波浪围栏（非反引号）：抠 JSON 不依赖围栏符号，七段照常解析。
        val text = "~~~json\n" +
            """{"question":"q","subject":"数学","analysis":"a","solution_steps":["s"],""" +
            """"conclusion":"c","score_points":["p"],"pitfalls":["f"]}""" +
            "\n~~~"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("c", r.conclusion)
    }

    @Test
    fun fence_uppercaseJsonFenceWithTrailingProseParses() {
        // ```JSON 大写语言标记 + 围栏后尾随说明文字：仍抠出完整对象。
        val text = "```JSON\n" +
            """{"question":"q","subject":"物理","analysis":"a","solution_steps":["s"],""" +
            """"conclusion":"c","score_points":["p"],"pitfalls":["f"]}""" +
            "\n```\n以上是解析。"
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertEquals("物理", r.subject)
        assertEquals(listOf("s"), r.solutionSteps)
    }

    @Test
    fun truncated_arrayBracketUnclosedButBraceBalancedIsFalseAndFallback() {
        // 数组方括号未闭合但花括号平衡：{"solution_steps":["a"}
        // 抠不出合法对象、花括号不缺 → 不判截断，走原文单步兜底（锁定现契约）。
        val text = """{"solution_steps":["a"}"""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertFalse(r.isEmpty())
    }

    @Test
    fun truncated_trailingCommaBalancedInvalidIsFalseAndFallback() {
        // 尾随逗号的平衡非法 JSON：不判截断，原文兜底为单步，不丢内容。
        val text = """{"question":"q",}"""
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertEquals(listOf(text), r.solutionSteps)
        assertEquals("", r.question)
    }

    @Test
    fun extract_invalidObjectBeforeValidObjectReturnsValid() {
        // 前面一个非法花括号块 {invalid}，后面才是合法对象：逐个 "{" 尝试后返回合法者。
        val extracted = PhotoSolveProtocol.extractJsonObject(
            """{invalid} {"question":"q","conclusion":"c"}""")
        assertEquals("""{"question":"q","conclusion":"c"}""", extracted)
        val r = PhotoSolveProtocol.parseResult(
            """{invalid} {"question":"q","conclusion":"c"}""")
        assertEquals("q", r.question)
        assertEquals("c", r.conclusion)
    }

    @Test
    fun truncated_escapedQuoteThenUnclosedObjectIsTrue() {
        // 字符串内转义引号之后对象未闭合（缺右花括号）：判截断。
        val text = "{\"question\":\"a\\\"b\",\"conclusion\":\"x\""
        assertTrue(PhotoSolveProtocol.isTruncatedJson(text))
        assertEquals(null, PhotoSolveProtocol.extractJsonObject(text))
    }

    @Test
    fun fence_fencedContentViaEnvelopePreservedThenParsed() {
        // choices 信封里的 content 本身带 ```json 围栏：提取逐字保留围栏，
        // 再 parseResult 抠出七段；围栏文本不判截断。
        val content = "```json\n" +
            """{"question":"q","subject":"化学","analysis":"a","solution_steps":["s"],""" +
            """"conclusion":"c","score_points":["p"],"pitfalls":["f"]}""" +
            "\n```"
        val escaped = content.replace("\\", "\\\\").replace("\"", "\\\"")
            .replace("\n", "\\n")
        val envelope = """{"choices":[{"message":{"content":"$escaped"}}]}"""
        val extracted = PhotoSolveProtocol.extractModelContent(envelope)
        assertEquals(content, extracted)
        assertFalse(PhotoSolveProtocol.isTruncatedJson(extracted!!))
        assertTrue(PhotoSolveProtocol.parseResult(extracted).isComplete())
    }

    // ================= C. 解析类型宽容（8） =================

    @Test
    fun parse_allSevenFieldsWrongTypesIsEmptyAndAllMissing() {
        // 七段类型全错（数字/布尔/数组/对象/null 混搭）：全部降级为空，
        // isEmpty 为真、缺失七段按固定顺序全列——Service 层会按空结果报错。
        val r = PhotoSolveProtocol.parseResult(
            """{"question":1,"subject":true,"analysis":[],"solution_steps":42,""" +
                """"conclusion":null,"score_points":{},"pitfalls":false}""")
        assertTrue(r.isEmpty())
        assertFalse(r.isComplete())
        assertEquals(
            listOf("识别题干", "学科", "思路分析", "完整解答", "结论", "得分点", "易错点"),
            r.missingSegments())
    }

    @Test
    fun parse_camelCaseAndCapitalizedKeysIgnored() {
        // 键名大小写敏感：Question / solutionSteps 等驼峰与首字母大写键一律忽略，
        // 只有蛇形小写键生效；已给的 subject/conclusion 正常保留。
        val r = PhotoSolveProtocol.parseResult(
            """{"Question":"q","subject":"数学","solutionSteps":["a"],""" +
                """"conclusion":"c","ScorePoints":["p"],"Pitfalls":["f"]}""")
        assertEquals("", r.question)
        assertEquals("数学", r.subject)
        assertTrue(r.solutionSteps.isEmpty())
        assertEquals("c", r.conclusion)
        assertEquals(
            listOf("识别题干", "思路分析", "完整解答", "得分点", "易错点"),
            r.missingSegments())
    }

    @Test
    fun parse_duplicateSolutionStepsKeyKeepsLast() {
        // 重复 solution_steps 键：后值覆盖前值（与既有 question/subject/
        // conclusion 重复键互补，此处锁数组段）。
        val r = PhotoSolveProtocol.parseResult(
            """{"solution_steps":["旧步"],"solution_steps":["新步一","新步二"]}""")
        assertEquals(listOf("新步一", "新步二"), r.solutionSteps)
    }

    @Test
    fun parse_duplicateScorePointsPreservedNoDedup() {
        // 数组内重复元素不去重、不排序：得分点与易错点的重复项原样保留。
        val r = PhotoSolveProtocol.parseResult(
            """{"score_points":["得分点1","得分点1"],"pitfalls":["易错点1","易错点1","易错点2"]}""")
        assertEquals(listOf("得分点1", "得分点1"), r.scorePoints)
        assertEquals(listOf("易错点1", "易错点1", "易错点2"), r.pitfalls)
    }

    @Test
    fun parse_topLevelNullAndNumberTextFallbackSingleStep() {
        // 顶层非对象文本 "null" / "42" / "true"：原文兜底为单步，
        // 不判空结果（与 "{}" 空结果区分）。
        for (text in listOf("null", "42", "true")) {
            val r = PhotoSolveProtocol.parseResult(text)
            assertEquals(listOf(text), r.solutionSteps)
            assertFalse(r.isEmpty())
            assertFalse(r.isComplete())
        }
    }

    @Test
    fun parse_nestedMixedListElementsOnlyStringsKept() {
        // steps 数组混入嵌套数组/对象/布尔/null：只保留字符串元素且顺序不变。
        val r = PhotoSolveProtocol.parseResult(
            """{"solution_steps":["第一步",["嵌套"],{"x":1},true,null,"第二步"]}""")
        assertEquals(listOf("第一步", "第二步"), r.solutionSteps)
    }

    @Test
    fun parse_pitfallsSingleStringWithNewlineStaysSingle() {
        // pitfalls 为含换行的单字符串：宽容收为 1 个易错点，换行不拆分
        //（与既有 steps 单字符串换行互补，此处锁 pitfalls）。
        val r = PhotoSolveProtocol.parseResult(
            "{\"pitfalls\":\"易错点1：钝角忘取负号\\n易错点2：平面角找错\"}")
        assertEquals(listOf("易错点1：钝角忘取负号\n易错点2：平面角找错"), r.pitfalls)
    }

    @Test
    fun parse_subjectAndConclusionSurroundingSpacesPreservedVerbatim() {
        // 字符串段前后空格原样保留（不 trim），但 isComplete 按 isNotBlank 仍判完整。
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"q","subject":" 数学 ","analysis":"a","solution_steps":["s"],""" +
                """"conclusion":" 答案 2 ","score_points":["p"],"pitfalls":["f"]}""")
        assertEquals(" 数学 ", r.subject)
        assertEquals(" 答案 2 ", r.conclusion)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
    }

    // ================= D. HTTP 错误组合（6） =================

    @Test
    fun http_404TrailingSpaceProviderUsesGenericHintNotEp() {
        // 404 + provider "豆包 "（尾随空格）：不是豆包，走通用模型提示，
        // 不得出现接入点 ep- 提示；与精确 "豆包" 的文案不同。
        val generic = PhotoSolveProtocol.mapHttpError(404, null, "豆包 ")
        assertTrue(generic.message!!.contains("404"))
        assertFalse(generic.message!!.contains("ep-"))
        val doubao = PhotoSolveProtocol.mapHttpError(404, null, "豆包")
        assertTrue(doubao.message!!.contains("ep-"))
        assertNotEquals(generic.message, doubao.message)
    }

    @Test
    fun http_401NullAndMalformedBodySameExactMessage() {
        // 401 定性文案与 body 无关：null body 与畸形 body 给出逐字相同报错。
        val a = PhotoSolveProtocol.mapHttpError(401, null, "DeepSeek")
        val b = PhotoSolveProtocol.mapHttpError(401, "not-json{{{", "豆包")
        assertEquals(a.message, b.message)
        assertTrue(a.message!!.contains("401"))
        assertFalse(a.message!!.contains("not-json"))
    }

    @Test
    fun http_500PaddedServerMessagePreservedVerbatim() {
        // 默认分支服务端 message 前后空格原样保留（只判 isNotBlank、不 trim）。
        val e = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":"  padded detail  "}}""", "DeepSeek")
        assertTrue(e.message!!.contains("HTTP 500：  padded detail  。"))
    }

    @Test
    fun http_500ServerMessageMentioning401DoesNotFlipBranch() {
        // 500 的服务端 message 里提到 401：仍走默认分支保留 "HTTP 500：…"，
        // 不得翻成 401 的 Key 无效定性文案。
        val e = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":"upstream said 401 unauthorized"}}""", "豆包")
        assertTrue(e.message!!.contains("HTTP 500：upstream said 401 unauthorized"))
        assertFalse(e.message!!.contains("API Key 无效"))
    }

    @Test
    fun http_507And451DefaultBranchKeepStatusAndMessage() {
        // 未单列状态码 507 / 451：默认分支状态码与服务端信息同时保留。
        val e507 = PhotoSolveProtocol.mapHttpError(
            507, """{"error":{"message":"insufficient storage"}}""", "DeepSeek")
        assertTrue(e507.message!!.contains("HTTP 507：insufficient storage"))
        val e451 = PhotoSolveProtocol.mapHttpError(
            451, """{"error":{"message":"unavailable for legal reasons"}}""", "豆包")
        assertTrue(e451.message!!.contains("HTTP 451：unavailable for legal reasons"))
        assertNotEquals(e507.message, e451.message)
    }

    @Test
    fun http_status200AndZeroFallToDefaultBranch() {
        // 异常调用把 200 / 0 传入 mapHttpError：落默认分支拼 "HTTP 状态码"，
        // 不抛其它异常（锁定现行为，正常链路不会走到这里）。
        val e200 = PhotoSolveProtocol.mapHttpError(200, null, "DeepSeek")
        assertTrue(e200.message!!.contains("HTTP 200"))
        val e0 = PhotoSolveProtocol.mapHttpError(
            0, """{"error":{"message":"no status"}}""", "豆包")
        assertTrue(e0.message!!.contains("HTTP 0：no status"))
    }

    // ================= E. IOException 分类（5） =================

    @Test
    fun classify_timedDoubleSpaceAndTabAreNotTimeout() {
        // "timed  out"（双空格）与 "timed\tout"（制表符）都不含 "timeout"/
        // "timed out" 子串：按网络错误处理且详情原样保留。
        val dbl = PhotoSolveProtocol.classifyIOException(IOException("timed  out"))
        assertTrue(dbl.message!!.contains("网络连接失败"))
        assertTrue(dbl.message!!.contains("timed  out"))
        val tab = PhotoSolveProtocol.classifyIOException(IOException("timed\tout"))
        assertTrue(tab.message!!.contains("网络连接失败"))
        assertFalse(tab.message!!.contains("请求超时"))
    }

    @Test
    fun classify_spacesOnlyMessageIsNetworkWithSpacesDetail() {
        // message 为纯空格（非空串）：不走"未知网络错误"兜底，
        // 详情就是那串空格（锁定 ifEmpty 而非 ifBlank 的现口径）。
        val e = PhotoSolveProtocol.classifyIOException(IOException("   "))
        assertTrue(e.message!!.contains("网络连接失败：   。"))
        assertFalse(e.message!!.contains("未知网络错误"))
    }

    @Test
    fun classify_causeTimeoutButNullMessageIsUnknownNetwork() {
        // 本体 message 为 null、cause 里才有 timeout：分类只看本体 message，
        // 按未知网络错误处理（记录现行为，不改生产代码）。
        val e = PhotoSolveProtocol.classifyIOException(
            IOException(null as String?, IOException("read timeout")))
        assertTrue(e.message!!.contains("网络连接失败"))
        assertTrue(e.message!!.contains("未知网络错误"))
        assertFalse(e.message!!.contains("请求超时"))
    }

    @Test
    fun classify_eofExceptionIsNetworkWithDetail() {
        // EOFException（响应读一半断流）：网络错误，详情原样保留，不判超时。
        val e = PhotoSolveProtocol.classifyIOException(
            EOFException("unexpected end of stream"))
        assertTrue(e.message!!.contains("网络连接失败"))
        assertTrue(e.message!!.contains("unexpected end of stream"))
        assertFalse(e.message!!.contains("请求超时"))
    }

    @Test
    fun classify_timeoutOnSecondLineIsTimeout() {
        // 多行 message 第二行才出现 timeout：子串判定跨行仍命中超时。
        val e = PhotoSolveProtocol.classifyIOException(
            IOException("connect failed\nread timeout after 60s"))
        assertTrue(e.message!!.contains("请求超时（60 秒无响应）"))
        assertFalse(e.message!!.contains("网络连接失败"))
    }

    // ================= F. 手动开始守卫顺序（4） =================

    @Test
    fun manualStart_badBitmapBeatsDoubaoProceedAndSentinelLowercase() {
        // 坏图守卫在哨兵与 OCR 门之前：豆包非哨兵空 OCR 本可放行，
        // 坏图先报读取照片失败；小写 test-mock 同样先被坏图拦下。
        assertTrue(expectError {
            simulateManualStart("sk-mock-key", "", false, "", "豆包")
        }.contains("读取照片失败"))
        assertTrue(expectError {
            simulateManualStart("test-mock", "", false, "题干", "DeepSeek")
        }.contains("读取照片失败"))
    }

    @Test
    fun manualStart_blankKeyBeatsBadBitmapAndModelFallbackPerProvider() {
        // 空 Key 先于坏图；model 空白回填按 provider 分别取默认值：
        // 哨兵 + DeepSeek 回填 deepseek-chat（回填在哨兵之前），
        // 非哨兵豆包空 OCR 放行且回填视觉模型名。
        assertTrue(expectError {
            simulateManualStart("  ", "", false, "", "豆包")
        }.contains("尚未配置 API Key"))
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "  ", true, "", "DeepSeek"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("sk-mock-key", "", true, "", "豆包"))
    }

    @Test
    fun manualStart_internalSpaceSentinelIsNotMockAndOcrGateApplies() {
        // "TEST -MOCK" 内部空格：trim 后仍不等于哨兵，按普通 Key 处理，
        // DeepSeek + 空 OCR 被 OCR 门拦下；豆包同 Key 空 OCR 则放行看图。
        assertTrue(expectError {
            simulateManualStart("TEST -MOCK", "", true, "", "DeepSeek")
        }.contains("未能从照片中识别"))
        assertEquals("proceed:doubao-seed-1-6-vision-250815",
            simulateManualStart("TEST -MOCK", "", true, "", "豆包"))
    }

    @Test
    fun manualStart_modelWhitespaceTrimmedAndEpPreservedOnProceed() {
        // model 前后空格先 trim 再用：虚构接入点 ep-mock-938 保留本体；
        // DeepSeek 空白 model + 有 OCR 放行并回填 deepseek-chat。
        assertEquals("proceed:ep-mock-938",
            simulateManualStart("sk-mock-key", " ep-mock-938 ", true, "", "豆包"))
        assertEquals("proceed:deepseek-chat",
            simulateManualStart("sk-mock-key", "   ", true, "题干文字", "DeepSeek"))
    }

    // ================= G. 立体几何七段结构（3） =================

    private fun dihedralJson(includePitfalls: Boolean = true): String {
        val pitfalls = if (includePitfalls)
            ""","pitfalls":["易错点1：钝角忘取负号","易错点2：平面角找错"]""" else ""
        return """{"question":"直三棱柱 ABC-A1B1C1 中，AB=AC=2，AA1=3，∠BAC=90°，点 D 为 BC 的中点，求二面角 A1-BD-C1 的正切值。","subject":"数学","analysis":"先找二面角的平面角，再在直角三角形中求正切，并判断钝角取负。","solution_steps":["第1步：取 BD 的中点 E，连结 A1E、AE，则 AE⊥BD。","第2步：由三垂线定理，∠A1EA 为二面角 A1-BD-C1 的平面角。","第3步：在 Rt△A1EA 中，A1A=3，AE=√6/2，故 tan∠A1EA=√6/3。","第4步：二面角为钝角，正切取负。","第5步：故二面角钝角、正切 −√6/3。"],"conclusion":"二面角钝角、正切 −√6/3。","score_points":["得分点1：找对平面角（2 分）","得分点2：算出 AE=√6/2（2 分）","得分点3：判断钝角取负（3 分）"]$pitfalls}"""
    }

    @Test
    fun dihedral_fencedWithPreambleSevenSegmentsExactConclusion() {
        // 前言 + ```json 围栏包裹的立体几何七段：解析完整，
        // 结论精确字符串含“二面角钝角、正切 −√6/3”，减号 U+2212。
        val text = "解析如下：\n```json\n" + dihedralJson() + "\n```"
        assertFalse(PhotoSolveProtocol.isTruncatedJson(text))
        val r = PhotoSolveProtocol.parseResult(text)
        assertTrue(r.isComplete())
        assertTrue(r.missingSegments().isEmpty())
        assertEquals(5, r.solutionSteps.size)
        assertEquals(3, r.scorePoints.size)
        assertEquals(2, r.pitfalls.size)
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains("二面角钝角、正切 −√6/3"))
        assertTrue(r.conclusion.contains('\u2212'))
        assertFalse(r.conclusion.contains("-√"))
    }

    @Test
    fun dihedral_unicodeEscapedMinusDecodesToU2212ExactConclusion() {
        // 结论里的减号以 JSON 转义 \u2212 给出：解码后与字面 U+2212 逐字相同。
        val json = dihedralJson().replace(
            "\"conclusion\":\"二面角钝角、正切 −√6/3。\"",
            "\"conclusion\":\"二面角钝角、正切 \\u2212√6/3。\"")
        assertTrue(json.contains("\\u2212"))
        val r = PhotoSolveProtocol.parseResult(json)
        assertTrue(r.isComplete())
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertEquals('\u2212', r.conclusion[r.conclusion.indexOf('√') - 1])
    }

    @Test
    fun dihedral_missingPitfallsOnlyButConclusionExactAndCompleteFalse() {
        // 立体几何七段只缺 pitfalls：不完整、缺失清单只有“易错点”，
        // 结论精确字符串不受影响，仍含“二面角钝角、正切 −√6/3”（U+2212）。
        val r = PhotoSolveProtocol.parseResult(dihedralJson(includePitfalls = false))
        assertFalse(r.isComplete())
        assertFalse(r.isEmpty())
        assertEquals(listOf("易错点"), r.missingSegments())
        assertEquals("二面角钝角、正切 −√6/3。", r.conclusion)
        assertTrue(r.conclusion.contains('\u2212'))
        assertEquals(5, r.solutionSteps.size)
    }
}
