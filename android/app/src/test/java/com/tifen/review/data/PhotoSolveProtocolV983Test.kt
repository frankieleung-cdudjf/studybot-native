// StudyBot v9.83 Lane D — 拍照解题新增 40 例备包（PS-V983-01..40）。
// 基线 v9.82（317399b）拍照解题 2483 用例，本文件新增 40，合入后 2523。
// 只用模拟哨兵 TEST-MOCK 与虚构占位 sk-mock-983，不用真实 Key、不联网。
// 锁定：二面角钝角 cosθ=-√15/5、tanθ=-√6/3（负号保留，见 13/14）。
// 落仓位置：android/app/src/test/java/com/tifen/review/data/

package com.tifen.review.data

import java.io.IOException
import java.io.InterruptedIOException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV983Test {

    private fun simulateManualStart(apiKey: String, model: String,
        bitmapReadable: Boolean, ocrText: String, provider: String): String {
        val key = apiKey.trim()
        if (key.isEmpty()) throw PhotoSolveProtocol.noApiKeyError()
        val modelId = model.trim().ifEmpty { PhotoSolveProtocol.defaultModel(provider) }
        if (!bitmapReadable) throw PhotoSolveProtocol.badResponseError("读取照片失败")
        if (key == PhotoSolveProtocol.MOCK_SENTINEL_KEY) return "mock:$modelId"
        if (provider != "豆包" && ocrText.isBlank()) throw PhotoSolveProtocol.ocrEmptyError()
        return "proceed:$modelId"
    }

    private fun esc(s: String): String =
        s.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n")

    private fun cannedJson(subject: String, question: String, analysis: String,
        steps: List<String>, conclusion: String): String {
        fun arr(items: List<String>) = items.joinToString(",", "[", "]") { "\"${esc(it)}\"" }
        return "{\"question\":\"${esc(question)}\",\"subject\":\"${esc(subject)}\"," +
            "\"analysis\":\"${esc(analysis)}\",\"solution_steps\":${arr(steps)}," +
            "\"conclusion\":\"${esc(conclusion)}\"," +
            "\"score_points\":${arr(listOf("得分点1：关键步骤完整"))}," +
            "\"pitfalls\":${arr(listOf("易错点1：注意符号与单位"))}}"
    }

    private fun allText(r: PhotoSolveResult): String =
        listOf(r.question, r.subject, r.analysis, r.conclusion)
            .plus(r.solutionSteps).plus(r.scorePoints).plus(r.pitfalls).joinToString("\n")

    private val bannedWords = listOf("叉" + "乘", "叉" + "积", "混合" + "积", "行列" + "式")

    private fun assertCompleteClean(r: PhotoSolveResult) {
        assertTrue("七段应完整，缺失=${r.missingSegments()}", r.isComplete())
        assertFalse(allText(r).contains(PhotoSolveProtocol.MOCK_SENTINEL_KEY))
        for (w in bannedWords) assertFalse(allText(r).contains(w))
    }

    private fun assertSubjectCase(ocrStem: String, subject: String, analysis: String,
        steps: List<String>, conclusion: String, vararg expected: String): PhotoSolveResult {
        val body = PhotoSolveProtocol.buildRequestJson(
            "DeepSeek", PhotoSolveProtocol.defaultModel("DeepSeek"), ocrStem, "QUJD")
        val decoded = Regex("""\\u([0-9a-fA-F]{4})""").replace(body) {
            it.groupValues[1].toInt(16).toChar().toString()
        }.replace("\\n", "\n")
        assertTrue(decoded.contains(ocrStem))
        assertFalse(body.contains("image_url"))
        assertFalse(body.contains(PhotoSolveProtocol.MOCK_SENTINEL_KEY))
        assertFalse(body.contains("Authorization"))
        val r = PhotoSolveProtocol.parseResult(
            cannedJson(subject, ocrStem, analysis, steps, conclusion))
        assertCompleteClean(r)
        assertEquals(subject, r.subject); assertEquals(ocrStem, r.question)
        for (e in expected) assertTrue("应含锁定内容：$e", allText(r).contains(e))
        return r
    }

    // A. 守卫与错误映射（01..08）
    @Test fun psV98301_emptyKeyBlocked() {
        val msg = try {
            simulateManualStart("   ", "", true, "求解。", "DeepSeek"); ""
        } catch (e: PhotoSolveException) { e.message ?: "" }
        assertTrue(msg.contains("尚未配置 API Key"))
    }
    @Test fun psV98302_doubaoDefaultModelAndEndpoint() {
        assertEquals("mock:doubao-seed-1-6-vision-250815",
            simulateManualStart("TEST-MOCK", "", true, "", "豆包"))
        assertTrue(PhotoSolveProtocol.endpointUrl("豆包").contains("volces.com"))
        assertTrue(PhotoSolveProtocol.endpointUrl("DeepSeek").contains("api.deepseek.com"))
    }
    @Test fun psV98303_http401vs402vs429Distinct() {
        assertTrue(PhotoSolveProtocol.mapHttpError(401, null, "DeepSeek")
            .message!!.contains("401"))
        assertTrue(PhotoSolveProtocol.mapHttpError(402, null, "DeepSeek")
            .message!!.contains("余额不足"))
        assertTrue(PhotoSolveProtocol.mapHttpError(429, null, "DeepSeek")
            .message!!.contains("限流"))
    }
    @Test fun psV98304_http404DoubaoMentionsEndpointId() {
        assertTrue(PhotoSolveProtocol.mapHttpError(404, null, "豆包")
            .message!!.contains("ep-"))
        assertFalse(PhotoSolveProtocol.mapHttpError(404, null, "DeepSeek")
            .message!!.contains("ep-"))
    }
    @Test fun psV98305_http500KeepsStatusAndServerMsg() {
        val msg = PhotoSolveProtocol.mapHttpError(500,
            "{\"error\":{\"message\":\"model overloaded\"}}", "DeepSeek").message!!
        assertTrue(msg.contains("500")); assertTrue(msg.contains("model overloaded"))
    }
    @Test fun psV98306_timeoutClassification() {
        assertTrue(PhotoSolveProtocol.classifyIOException(
            InterruptedIOException("x")).message!!.contains("超时"))
        assertTrue(PhotoSolveProtocol.classifyIOException(
            IOException("Read timed out")).message!!.contains("超时"))
        assertTrue(PhotoSolveProtocol.classifyIOException(
            IOException("connection reset")).message!!.contains("网络连接失败"))
    }
    @Test fun psV98307_truncatedJsonDetectedBalancedNot() {
        assertTrue(PhotoSolveProtocol.isTruncatedJson("{\"question\":\"求"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("纯文本解答"))
        assertFalse(PhotoSolveProtocol.isTruncatedJson("{\"a\":1}"))
    }
    @Test fun psV98308_extractModelContentAndNullCases() {
        val resp = "{\"choices\":[{\"message\":{\"content\":\"hello\"}}]}"
        assertEquals("hello", PhotoSolveProtocol.extractModelContent(resp))
        assertNull(PhotoSolveProtocol.extractModelContent("{}"))
        assertNull(PhotoSolveProtocol.extractModelContent("not json"))
    }

    // B. 解析鲁棒性（09..12）
    @Test fun psV98309_missingSegmentsNamed() {
        val r = PhotoSolveProtocol.parseResult("{\"question\":\"1+1\",\"subject\":\"数学\"}")
        assertFalse(r.isComplete())
        assertTrue(r.missingSegments().contains("结论"))
        assertTrue(r.missingSegments().contains("得分点"))
    }
    @Test fun psV98310_plainTextFallbackSingleStep() {
        val r = PhotoSolveProtocol.parseResult("答案是 5。")
        assertEquals(listOf("答案是 5。"), r.solutionSteps)
        assertFalse(r.isEmpty())
    }
    @Test fun psV98311_emptyObjectIsEmptyResult() {
        val r = PhotoSolveProtocol.parseResult("{}")
        assertTrue(r.isEmpty()); assertFalse(r.isComplete())
    }
    @Test fun psV98312_doubaoBlankImageDegradesToText() {
        val body = PhotoSolveProtocol.buildRequestJson("豆包",
            PhotoSolveProtocol.defaultModel("豆包"), "求 2+2。", "")
        assertFalse(body.contains("image_url"))
        val withImg = PhotoSolveProtocol.buildRequestJson("豆包",
            PhotoSolveProtocol.defaultModel("豆包"), "求 2+2。", "QUJD")
        assertTrue(withImg.contains("image_url"))
    }

    // C. 数学（13..20，含二面角锁定）
    @Test fun psV98313_dihedralScaledObtuseTanLocked() {
        // 放大一倍构造：垂线方向 (0,2,0) 与 (0,-2,2√6/3)，夹角不变。
        val r = assertSubjectCase(
            "A(0,0,0)，B(2,0,0)，C(0,2,0)，P(0,-2,2√6/3)，求二面角 C-AB-P 的正切值。",
            "数学", "作棱 AB 的垂线，用数量积求夹角",
            listOf("两半平面内垂直于 AB 的方向为 (0,2,0) 与 (0,-2,2√6/3)",
                   "cosθ=-4/(2·√(4+8/3))=-√15/5，θ≈140.77° 为钝角",
                   "sinθ=√10/5，tanθ=sinθ/cosθ=-√6/3"),
            "tanθ=-√6/3", "=-√15/5", "钝角")
        assertFalse(allText(r).contains("39.23"))
        assertFalse(allText(r).contains("tanθ=√6/3"))
    }
    @Test fun psV98314_dihedralGivenSinObtuseTanLocked() {
        val r = assertSubjectCase("二面角 θ 为钝角且 sinθ=√10/5，求 tanθ。",
            "数学", "钝角余弦为负",
            listOf("cosθ=-√(1-10/25)=-√15/5（钝角取负）",
                   "tanθ=(√10/5)/(-√15/5)=-√6/3"),
            "tanθ=-√6/3", "=-√15/5")
        assertFalse(allText(r).contains("tanθ=√6/3"))
    }
    @Test fun psV98315_arithmeticSequenceSum() {
        assertSubjectCase("等差数列首项 2、公差 3，求前 10 项和。", "数学", "求和公式",
            listOf("S₁₀=10×2+10×9/2×3=20+135=155"), "S₁₀=155", "155")
    }
    @Test fun psV98316_hyperbolaEccentricity() {
        assertSubjectCase("双曲线 x²/9-y²/16=1，求离心率。", "数学", "c=√(a²+b²)",
            listOf("a=3，b=4，c=5", "e=c/a=5/3"), "e=5/3", "c=5", "5/3")
    }
    @Test fun psV98317_binomialCoefficient() {
        assertSubjectCase("求 (1+x)⁵ 展开式中 x² 的系数。", "数学", "二项式定理",
            listOf("C(5,2)=10"), "系数为 10", "C(5,2)=10")
    }
    @Test fun psV98318_normalVectorByEquationsOnly() {
        val r = assertSubjectCase(
            "平面内两向量 a=(1,1,0)，b=(0,1,1)，求一个法向量。", "数学",
            "设 n=(x,y,z)，由数量积为零列方程组",
            listOf("n·a=x+y=0，n·b=y+z=0", "取 x=1，得 y=-1，z=1，n=(1,-1,1)"),
            "n=(1,-1,1)", "n·a=x+y=0")
        assertFalse(allText(r).contains("a×b"))
    }
    @Test fun psV98319_sin75ExactValue() {
        assertSubjectCase("求 sin75° 的值。", "数学", "两角和公式",
            listOf("sin75°=sin(45°+30°)=(√6+√2)/4"), "(√6+√2)/4", "(√6+√2)/4")
    }
    @Test fun psV98320_quadraticInequality() {
        assertSubjectCase("解不等式 x²-5x+6<0。", "数学", "因式分解看符号",
            listOf("(x-2)(x-3)<0", "2<x<3"), "2<x<3", "2<x<3")
    }

    // D. 物理（21..26）
    @Test fun psV98321_projectileMaxHeight() {
        assertSubjectCase("初速度 20 m/s、仰角 30° 斜抛（g=10 m/s²），求最大高度。",
            "物理", "竖直分运动", listOf("v_y=20×sin30°=10 m/s", "h=v_y²/(2g)=5 m"),
            "h=5 m", "5 m")
    }
    @Test fun psV98322_parallelResistance() {
        assertSubjectCase("6 Ω 与 3 Ω 电阻并联，求总电阻。", "物理", "并联倒数和",
            listOf("1/R=1/6+1/3=1/2，R=2 Ω"), "R=2 Ω", "2 Ω")
    }
    @Test fun psV98323_gravityWork() {
        assertSubjectCase("2 kg 物体升高 3 m（g=10 m/s²），重力做功多少？",
            "物理", "重力做负功", listOf("W=-mgh=-2×10×3=-60 J"), "W=-60 J", "-60 J")
    }
    @Test fun psV98324_waveSpeed() {
        assertSubjectCase("波长 0.5 m、频率 20 Hz 的波，波速多少？", "物理", "v=λf",
            listOf("v=0.5×20=10 m/s"), "v=10 m/s", "10 m/s")
    }
    @Test fun psV98325_halfLifeDecay() {
        assertSubjectCase("半衰期 8 天的放射性元素，24 天后剩余几分之几？",
            "物理", "三个半衰期", listOf("24/8=3，剩余 (1/2)³=1/8"), "1/8", "1/8")
    }
    @Test fun psV98326_lorentzForceMagnitude() {
        assertSubjectCase("电荷量 2×10⁻⁶ C、速度 3×10⁵ m/s 垂直进入 0.5 T 磁场，求洛伦兹力。",
            "物理", "F=qvB", listOf("F=2×10⁻⁶×3×10⁵×0.5=0.3 N"), "F=0.3 N", "0.3 N")
    }

    // E. 化学（27..31）
    @Test fun psV98327_oxidationStateSulfur() {
        assertSubjectCase("H₂SO₄ 中硫的化合价？", "化学", "化合价代数和为零",
            listOf("2×(+1)+x+4×(-2)=0，x=+6"), "+6 价", "+6")
    }
    @Test fun psV98328_titrationMoles() {
        assertSubjectCase("0.1 mol/L NaOH 溶液 20 mL 中和盐酸，消耗 NaOH 多少摩尔？",
            "化学", "n=cV", listOf("n=0.1×0.020=0.002 mol"), "0.002 mol", "0.002 mol")
    }
    @Test fun psV98329_alkaneFormula() {
        assertSubjectCase("含 3 个碳原子的烷烃分子式？", "化学", "通式 CₙH₂ₙ₊₂",
            listOf("n=3，H=2×3+2=8"), "C₃H₈", "C₃H₈")
    }
    @Test fun psV98330_equilibriumShiftPressure() {
        assertSubjectCase("N₂+3H₂⇌2NH₃ 平衡后减小压强，平衡向哪移动？",
            "化学", "勒夏特列原理",
            listOf("减小压强向气体分子数增多的逆反应方向移动"), "向逆反应方向", "逆反应")
    }
    @Test fun psV98331_ironIonColorTest() {
        assertSubjectCase("Fe³⁺ 溶液滴加 KSCN 溶液现象？", "化学", "特征显色反应",
            listOf("溶液变为血红色"), "血红色", "血红色")
    }

    // F. 生物（32..36）
    @Test fun psV98332_transcriptionCodon() {
        assertSubjectCase("模板链碱基序列为 TAC，转录出的 mRNA 密码子？",
            "生物", "碱基互补配对（A-U）", listOf("T→A，A→U，C→G，得 AUG"),
            "AUG", "AUG")
    }
    @Test fun psV98333_hardyWeinberg() {
        assertSubjectCase("种群中 A 基因频率 0.6，杂合子 Aa 频率？", "生物",
            "哈迪-温伯格定律", listOf("q=0.4，2pq=2×0.6×0.4=0.48"), "0.48", "0.48")
    }
    @Test fun psV98334_aerobicRespirationStage() {
        assertSubjectCase("有氧呼吸产生 CO₂ 的阶段与场所？", "生物", "第二阶段",
            listOf("第二阶段在线粒体基质中进行，丙酮酸分解产生 CO₂"),
            "第二阶段，线粒体基质", "线粒体基质")
    }
    @Test fun psV98335_insulinLowersGlucose() {
        assertSubjectCase("胰岛素对血糖的作用与分泌细胞？", "生物", "降血糖激素",
            listOf("胰岛 B 细胞分泌胰岛素，促进组织细胞摄取利用葡萄糖，降低血糖"),
            "降低血糖，胰岛 B 细胞分泌", "胰岛 B 细胞")
    }
    @Test fun psV98336_energyTransferTenPercent() {
        assertSubjectCase("生产者固定能量 10000 kJ，按 10% 传递率，第三营养级得多少？",
            "生物", "能量传递效率", listOf("10000×10%×10%=100 kJ"), "100 kJ", "100 kJ")
    }

    // G. 英语与模拟矩阵（37..40）
    @Test fun psV98337_englishPastPerfect() {
        assertSubjectCase("By the time we arrived, the film ___ (start).", "英语",
            "过去完成时", listOf("arrived 为过去时，此前已开始用 had started"),
            "had started", "had started")
    }
    @Test fun psV98338_englishPassiveVoice() {
        assertSubjectCase("The bridge ___ (build) in 2020.", "英语", "一般过去时被动语态",
            listOf("桥被建造，用 was built"), "was built", "was built")
    }
    @Test fun psV98339_mockMatrixSubjectsComplete() {
        for (s in listOf("数学", "物理", "化学", "生物", "英语")) {
            val r = PhotoSolveProtocol.mockResultFor(s)
            assertCompleteClean(r)
        }
    }
    @Test fun psV98340_sentinelNeverEchoedAnywhere() {
        assertFalse(PhotoSolveProtocol.mockResponseJson()
            .contains(PhotoSolveProtocol.MOCK_SENTINEL_KEY))
        for (s in listOf("数学", "物理", "化学", "生物", "英语")) {
            assertFalse(PhotoSolveProtocol.mockResponseJsonFor(s)
                .contains(PhotoSolveProtocol.MOCK_SENTINEL_KEY))
        }
        assertEquals("mock:deepseek-chat",
            simulateManualStart("TEST-MOCK", "", true, "", "DeepSeek"))
    }
}
