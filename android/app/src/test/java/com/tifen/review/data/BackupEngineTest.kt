package com.tifen.review.data

import java.util.Date
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test

/**
 * v9.52 Lane F 备份引擎自测（JVM 纯逻辑）：合并去重取最大值 / checksum /
 * 损坏文件 / 版本不兼容 / 摘要不一致 / 密钥字段不进备份。
 * canonical 期望串与 iOS Backup.swift、Python 镜像三方逐字一致。
 */
class BackupEngineTest {

    private fun sample() = BackupData(
        favoriteQuestionIds = listOf("q2", "q1", "q1"),
        wrongQuestionIds = listOf("q3"),
        favoritePaperIds = listOf("p1"),
        studiedModuleIds = listOf(3, 1),
        questionRefCounts = mapOf("q1" to 2, "q9" to 1),
        generatedSets = listOf(
            BackupGeneratedSet("g1", "套题A", listOf("q1", "q2"), 2, 1000, "a.pdf")
        ),
        settings = BackupSettings("DeepSeek", "", "bing")
    )

    @Test
    fun canonical_fixedFieldOrderAndEscaping() {
        val d = BackupEngine.normalized(sample())
        val expected = "{\"favoriteQuestionIds\":[\"q1\",\"q2\"],\"wrongQuestionIds\":[\"q3\"]," +
            "\"favoritePaperIds\":[\"p1\"],\"studiedModuleIds\":[1,3]," +
            "\"questionRefCounts\":{\"q1\":2,\"q9\":1}," +
            "\"generatedSets\":[{\"id\":\"g1\",\"name\":\"套题A\",\"questionIds\":[\"q1\",\"q2\"]," +
            "\"count\":2,\"createdAtEpochMs\":1000,\"filename\":\"a.pdf\"}]," +
            "\"textbooks\":[],\"downloadRecords\":[],\"drillRecords\":[],\"browserHistory\":[]," +
            "\"browserFavorites\":[],\"browserTabs\":[]," +
            "\"settings\":{\"apiProvider\":\"DeepSeek\",\"apiModel\":\"\",\"searchEngine\":\"bing\"}}"
        assertEquals(expected, BackupEngine.canonical(d))
        assertTrue(BackupEngine.checksum(d).startsWith("sha256:"))
        assertEquals(71, BackupEngine.checksum(d).length)
    }

    @Test
    fun exportParse_roundTripAndNoSecretFields() {
        val file = BackupEngine.makeFile(sample(), "9.2.0", "android", Date(0))
        val text = BackupEngine.encode(file)
        assertFalse(text.contains("apiKey"))
        assertFalse(text.contains("photo_solve_api_key"))
        assertFalse(text.contains("photoSolveApiKey"))
        assertTrue(text.contains("不含 API Key"))
        val parsed = BackupEngine.parseAndValidate(text.toByteArray(Charsets.UTF_8))
        assertEquals(2, parsed.summary.favoriteQuestions)
        assertEquals(listOf("q1", "q2"), parsed.data.favoriteQuestionIds)
        assertEquals(file.checksum, parsed.checksum)
    }

    @Test
    fun merge_unionMaxAndNewer() {
        val current = BackupData(
            favoriteQuestionIds = listOf("q1"),
            wrongQuestionIds = listOf("q3"),
            studiedModuleIds = listOf(1, 2),
            questionRefCounts = mapOf("q1" to 5, "q2" to 1),
            generatedSets = listOf(BackupGeneratedSet("g1", "旧名", listOf("q1"), 1, 1000, "a.pdf")),
            drillRecords = listOf(BackupDrillRecord("d1", "p1", 80, 100, 1000)),
            browserHistory = listOf(BackupBrowserHistory("https://a.example", 1000)),
            settings = BackupSettings("DeepSeek", "", "bing")
        )
        val imported = BackupData(
            favoriteQuestionIds = listOf("q1", "q7"),
            wrongQuestionIds = listOf("q8"),
            studiedModuleIds = listOf(2, 9),
            questionRefCounts = mapOf("q1" to 3, "q2" to 4, "q7" to 2),
            generatedSets = listOf(
                BackupGeneratedSet("g1", "新名", listOf("q2"), 3, 2000, "b.pdf"),
                BackupGeneratedSet("g2", "另一套", listOf("q7"), 1, 500, "c.pdf")
            ),
            drillRecords = listOf(BackupDrillRecord("d1", "p1", 95, 100, 500)),
            browserHistory = listOf(BackupBrowserHistory("https://a.example", 3000)),
            settings = BackupSettings("豆包", "ep-x", "baidu")
        )
        val m = BackupEngine.merge(current, imported)
        assertEquals(listOf("q1", "q7"), m.favoriteQuestionIds)
        assertEquals(listOf("q3", "q8"), m.wrongQuestionIds)
        assertEquals(listOf(1, 2, 9), m.studiedModuleIds)
        assertEquals(mapOf("q1" to 5, "q2" to 4, "q7" to 2), m.questionRefCounts)
        val g1 = m.generatedSets.first { it.id == "g1" }
        assertEquals("新名", g1.name)
        assertEquals(listOf("q1", "q2"), g1.questionIds)
        assertEquals(3, g1.count)
        assertEquals(2000L, g1.createdAtEpochMs)
        assertEquals(2, m.generatedSets.size)
        assertEquals(95, m.drillRecords[0].score)
        assertEquals(1000L, m.drillRecords[0].finishedAtEpochMs)
        assertEquals(3000L, m.browserHistory[0].visitedAtEpochMs)
        // 设置：本机非空优先，空模型才用导入值
        assertEquals("DeepSeek", m.settings.apiProvider)
        assertEquals("ep-x", m.settings.apiModel)
        assertEquals("bing", m.settings.searchEngine)
        // 重复合并同一导入不重复计数（引用次数取 max 幂等）
        val again = BackupEngine.merge(m, imported)
        assertEquals(m.questionRefCounts, again.questionRefCounts)
        assertEquals(m.favoriteQuestionIds, again.favoriteQuestionIds)
    }

    @Test
    fun parse_rejectsCorruptChecksumVersionSummaryAndGarbage() {
        val file = BackupEngine.makeFile(sample(), "9.2.0", "ios", Date(0))
        val good = BackupEngine.encode(file)

        fun expectFail(text: String, needle: String) {
            try {
                BackupEngine.parseAndValidate(text.toByteArray(Charsets.UTF_8))
                fail("应拒绝：$needle")
            } catch (e: BackupException) {
                assertTrue(e.message!!.contains(needle))
            }
        }
        expectFail(good.replace("\"q3\"", "\"qX\""), "checksum")
        expectFail(good.replace("\"schemaVersion\": 1", "\"schemaVersion\": 2"), "不兼容")
        expectFail(good.replace("\"favoriteQuestions\": 2", "\"favoriteQuestions\": 9"), "摘要")
        expectFail("这不是 JSON", "解析失败")
        expectFail("{\"format\":\"other\"}", "不是 StudyBot 备份")
        expectFail(good.replace("\"searchEngine\": \"bing\"", "\"searchEngine\": \"google\""), "不合法")
    }

    @Test
    fun parse_ignoresInjectedSecretField() {
        val file = BackupEngine.makeFile(sample(), "9.2.0", "android", Date(0))
        val text = BackupEngine.encode(file)
            .replace("\"checksum\":", "\"apiKey\":\"sk-should-be-ignored\",\"checksum\":")
        val parsed = BackupEngine.parseAndValidate(text.toByteArray(Charsets.UTF_8))
        // 白名单解码忽略注入的密钥字段，数据本身仍校验通过且不含该字段
        assertEquals(2, parsed.summary.favoriteQuestions)
        assertFalse(BackupEngine.encode(parsed).contains("sk-should-be-ignored"))
    }
}
