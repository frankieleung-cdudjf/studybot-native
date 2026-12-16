package com.tifen.chem

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import org.json.JSONArray
import org.json.JSONObject

/**
 * 与 iOS 同源数据（shared / iOS Resources / 安卓 assets 三份字节一致）：
 * - exam-analysis.json：111 实验考场解析（问题→回答→原理→易错点→变式）
 * - diy-lab.json：7 大类 DIY（槽位/选项/条件/微观粒子/点一下揭晓）
 * 解析全程容错：字段缺失用默认值，文件损坏保持空表、界面显示空状态，不闪退。
 */

data class ExamAnalysisItem(
    val type: String,
    val question: String,
    val answer: String,
    val principle: String,
    val pitfall: String,
    val variant: String
)

data class DiyCategory(
    val id: String,
    val name: String,
    val tagline: String,
    val diyTitle: String,
    val diyIntro: String
)

data class DiyParticle(
    val id: String,
    val label: String,
    val role: String,
    val colorHex: String,
    val charge: Int,
    val fromLabel: String,
    val toLabel: String,
    val trajectory: String,
    val note: String
)

data class DiyMicro(
    val title: String,
    val equation: String,
    val latticeLabel: String,
    val particles: List<DiyParticle>
)

data class DiyReveal(val question: String, val answer: String)

data class DiyOption(
    val id: String,
    val label: String,
    val correct: Boolean,
    val feedback: String
)

data class DiySlot(
    val id: String,
    val label: String,
    val options: List<DiyOption>
)

data class DiyCondition(
    val id: String,
    val label: String,
    val unit: String,
    val min: Double,
    val max: Double,
    val defaultValue: Double,
    val step: Double
)

data class DiyExperiment(
    val experimentId: String,
    val categoryId: String,
    val micro: DiyMicro,
    val reveals: List<DiyReveal>,
    val slots: List<DiySlot>,
    val conditions: List<DiyCondition>,
    val successText: String,
    val failHint: String
)

object ParityData {
    var examByExperiment: Map<String, List<ExamAnalysisItem>> = emptyMap()
        private set
    var diyCategories: List<DiyCategory> = emptyList()
        private set
    var diyByExperiment: Map<String, DiyExperiment> = emptyMap()
        private set
    var loaded by mutableStateOf(false)
        private set

    val examTotal: Int get() = examByExperiment.values.sumOf { it.size }
    val diySlotTotal: Int get() = diyByExperiment.values.sumOf { it.slots.size }
    val diyOptionTotal: Int
        get() = diyByExperiment.values.sumOf { exp -> exp.slots.sumOf { it.options.size } }
    val diyParticleTotal: Int get() = diyByExperiment.values.sumOf { it.micro.particles.size }
    val diyRevealTotal: Int get() = diyByExperiment.values.sumOf { it.reveals.size }

    fun examItems(experimentId: String): List<ExamAnalysisItem> =
        examByExperiment[experimentId] ?: emptyList()

    fun diyExperimentsIn(categoryId: String): List<DiyExperiment> =
        diyByExperiment.values.filter { it.categoryId == categoryId }

    fun load(context: Context) {
        if (loaded) return
        examByExperiment = runCatching { parseExam(context) }.getOrDefault(emptyMap())
        runCatching { parseDiy(context) }.onSuccess { (cats, exps) ->
            diyCategories = cats
            diyByExperiment = exps
        }
        loaded = true
    }

    private fun parseExam(context: Context): Map<String, List<ExamAnalysisItem>> {
        val text = context.assets.open("exam-analysis.json")
            .bufferedReader().use { it.readText() }
        val root = JSONObject(text)
        val out = LinkedHashMap<String, List<ExamAnalysisItem>>()
        for (expId in root.keys()) {
            val arr = root.optJSONArray(expId) ?: continue
            out[expId] = arr.objects().map { o ->
                ExamAnalysisItem(
                    type = o.optString("type").trim(),
                    question = o.optString("question").trim(),
                    answer = o.optString("answer").trim(),
                    principle = o.optString("principle").trim(),
                    pitfall = o.optString("pitfall").trim(),
                    variant = o.optString("variant").trim()
                )
            }.filter { it.question.isNotBlank() }
        }
        return out
    }

    private fun parseDiy(
        context: Context
    ): Pair<List<DiyCategory>, Map<String, DiyExperiment>> {
        val text = context.assets.open("diy-lab.json")
            .bufferedReader().use { it.readText() }
        val root = JSONObject(text)
        val categories = root.optJSONArray("categories").objects().map { o ->
            DiyCategory(
                id = o.optString("id").trim(),
                name = o.optString("name").trim(),
                tagline = o.optString("tagline").trim(),
                diyTitle = o.optString("diyTitle").trim(),
                diyIntro = o.optString("diyIntro").trim()
            )
        }.filter { it.id.isNotBlank() }

        val experiments = LinkedHashMap<String, DiyExperiment>()
        val expRoot = root.optJSONObject("experiments") ?: JSONObject()
        for (expId in expRoot.keys()) {
            val e = expRoot.optJSONObject(expId) ?: continue
            val microObj = e.optJSONObject("micro") ?: JSONObject()
            val micro = DiyMicro(
                title = microObj.optString("title").trim(),
                equation = microObj.optString("equation").trim(),
                latticeLabel = microObj.optString("latticeLabel").trim(),
                particles = microObj.optJSONArray("particles").objects().map { p ->
                    DiyParticle(
                        id = p.optString("id").trim(),
                        label = p.optString("label").trim(),
                        role = p.optString("role").trim(),
                        colorHex = p.optString("colorHex").trim(),
                        charge = p.optInt("charge", 0),
                        fromLabel = p.optString("fromLabel").trim(),
                        toLabel = p.optString("toLabel").trim(),
                        trajectory = p.optString("trajectory").trim(),
                        note = p.optString("note").trim()
                    )
                }.filter { it.label.isNotBlank() }
            )
            val diy = e.optJSONObject("diy") ?: JSONObject()
            experiments[expId] = DiyExperiment(
                experimentId = expId,
                categoryId = e.optString("categoryId").trim(),
                micro = micro,
                reveals = e.optJSONArray("reveal").objects().map { r ->
                    DiyReveal(
                        question = r.optString("q").trim(),
                        answer = r.optString("a").trim()
                    )
                }.filter { it.question.isNotBlank() },
                slots = diy.optJSONArray("slots").objects().map { s ->
                    DiySlot(
                        id = s.optString("id").trim(),
                        label = s.optString("label").trim(),
                        options = s.optJSONArray("options").objects().map { o ->
                            DiyOption(
                                id = o.optString("id").trim(),
                                label = o.optString("label").trim(),
                                correct = o.optBoolean("correct", false),
                                feedback = o.optString("feedback").trim()
                            )
                        }.filter { it.label.isNotBlank() }
                    )
                }.filter { it.options.isNotEmpty() },
                conditions = diy.optJSONArray("conditions").objects().map { c ->
                    DiyCondition(
                        id = c.optString("id").trim(),
                        label = c.optString("label").trim(),
                        unit = c.optString("unit").trim(),
                        min = c.optDouble("min", 0.0),
                        max = c.optDouble("max", 100.0),
                        defaultValue = c.optDouble("defaultValue", 0.0),
                        step = c.optDouble("step", 0.0)
                    )
                },
                successText = diy.optString("successText").trim(),
                failHint = diy.optString("failHint").trim()
            )
        }
        return categories to experiments
    }
}

private fun JSONArray?.objects(): List<JSONObject> {
    if (this == null) return emptyList()
    return (0 until length()).mapNotNull { optJSONObject(it) }
}
