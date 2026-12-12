package com.tifen.review.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.Serializable
import kotlinx.serialization.descriptors.PrimitiveKind
import kotlinx.serialization.descriptors.PrimitiveSerialDescriptor
import kotlinx.serialization.descriptors.SerialDescriptor
import kotlinx.serialization.encoding.Decoder
import kotlinx.serialization.encoding.Encoder
import kotlinx.serialization.json.JsonDecoder
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonPrimitive

// ---------- 复习目录：review-catalog.json ----------
@Serializable
data class CatalogPoint(val name: String, val note: String? = null)

@Serializable
data class CatalogModule(
    val id: Int,
    val subject: String,
    val name: String,
    val chapter: String = "",
    val chapterGroup: String = "",
    val frequency: String = "",
    val keywords: String = "",
    val formulas: List<String> = emptyList(),
    val points: List<CatalogPoint> = emptyList()
)

@Serializable
data class ReviewCatalog(
    val subjects: Map<String, String> = emptyMap(),
    val modules: List<CatalogModule> = emptyList()
) {
    /** 册：chapter 形如 "必修第一册 · 第一章"，取 " · " 之前；无分隔符时归为"综合"。 */
    fun bookOf(m: CatalogModule): String =
        m.chapter.substringBefore(" · ").ifBlank { "综合" }

    /** 章节：取 " · " 之后；无分隔符时用 chapterGroup。 */
    fun chapterOf(m: CatalogModule): String =
        if (m.chapter.contains(" · ")) m.chapter.substringAfter(" · ") else m.chapterGroup.ifBlank { "未分组" }
}

// ---------- 考点五段式：review-lessons.json（2503 条，键 "<moduleId>-<pointIndex>"） ----------
// 根因说明（v9.2 Lane E）：v9 原生重构导数据时解析层只接了 review-catalog.json 的
// 要点名/公式/关键词字段，把 lessons 里的推导、理解技巧、图示、例题、点评、易错提醒
// 全丢了——不是为省算力砍的，是导数据丢字段。本文件把原始 2503 考点数据的全部字段
// 原样接回来；figureSvg 是原始 FIGURES 图库在 Node 里对每条 lesson 的 figure spec
// 预渲染出的 SVG 字符串（原图原样，未重画；无外部 <image> 引用，可离线渲染）。
@Serializable
data class LessonExample(val q: String = "", val sol: List<String> = emptyList(), val comment: String = "")

@Serializable
data class LessonEq(val eq: String = "", val note: String? = null)

@Serializable
data class ReviewLesson(
    val conclusion: String = "",
    val stepsTitle: String = "",
    val steps: List<String> = emptyList(),
    val tip: String = "",
    val figureKind: String = "",
    val figureCaption: String = "",
    val figureSvg: String = "",
    val example: LessonExample = LessonExample(),
    val pitfall: String = "",
    val eqs: List<LessonEq> = emptyList()
)

@Serializable
data class ReviewLessonsFile(val lessons: Map<String, ReviewLesson> = emptyMap())

// ---------- 真题索引：papers-index.json（条数随入库变化，以文件实测为准、界面动态计数；kind=paper/answer，examType=mock 为模拟卷） ----------
@Serializable
data class PaperStructure(val objective: Int = 0, val subjective: Int = 0)

@Serializable
data class PaperIndex(
    val id: String,
    val year: Int = 0,
    val province: String = "",
    val subject: String = "",
    val kind: String = "", // paper | answer
    val filename: String = "",
    val size: Long = 0,
    val url: String = "",
    val duration: Int = 0,
    val structure: PaperStructure? = null,
    val note: String = "",
    // v9.2 Lane D：模拟卷条目扩展（真题条目无这些键，全部带默认值，向后兼容）
    val grade: String = "",
    val examType: String = "", // "mock" 为模拟卷
    val source: String = "",
    val credibility: String = "", // 官方公开 / 学校公开 / 公开转载
    val sourceUrl: String = ""
)

// ---------- 公式库：formulas.json（条数以文件实测为准、界面动态计数） ----------
@Serializable
data class Formula(
    val id: String,
    val subject: String = "",
    val topic: String = "",
    val name: String = "",
    val latex: String = "",
    val cond: String = "",
    val note: String = "",
    val grade: String = ""
)

@Serializable
data class FormulaBook(val version: String = "", val count: Int = 0, val formulas: List<Formula> = emptyList())

// ---------- 图形演示：demo-packs/demo-*.json ----------
@Serializable
data class DemoParam(
    val k: String,
    val label: String = "",
    val min: Double = 0.0,
    val max: Double = 1.0,
    val step: Double = 0.1,
    val def: Double = 0.0
)

@Serializable
data class DemoModel(
    val id: String,
    val kind: String = "", // func | phys | mol | reaction | diagram | solid | conic | chart | vector
    val subject: String = "",
    val grade: String = "",
    val name: String = "",
    val kw: String = "",
    val desc: String = "",
    val formula: String = "",
    val point: String = "",
    val q: String = "",
    // v9.3 Lane D：真 3D 标记。"scenekit" = 真 3D 模型（iOS 用 SceneKit，Android 以此为标记用 OpenGL ES 自绘）
    val engine: String = "",
    val params: List<DemoParam> = emptyList(),
    val data: DemoData = DemoData()
)

@Serializable
data class DemoData(
    val expr: String? = null,
    val family: String? = null,
    val sim: String? = null,
    val type: String? = null,
    val shape: String? = null,
    val note: String? = null,
    val svg: String? = null,
    val phases: List<String> = emptyList(),
    val readout: String? = null,
    val phenomenon: String? = null,
    // v9.2：实验场景（beaker/flask/globe/cell/circuit/…）与操作步骤文案
    val scene: String? = null,
    // v9.3 Lane D 真 3D：装置名与试剂清单（reaction3d）；真 3D 场景：field3d/sphere3d/reaction3d/mitosis3d/groove3d
    val apparatus: String? = null,
    val reagents: List<String> = emptyList(),
    val steps: List<String> = emptyList(),
    val atoms: List<JsonElement> = emptyList(), // 形如 ["C", -0.6, 0, 0, 0.5]，混合类型故用 JsonElement
    val bonds: List<List<Int>> = emptyList()
)

// ---------- 结构化真题：papers-structured/*.json（套数/题数随入库变化，以 index.json 实测为准） ----------
@Serializable
data class StructuredPaperMeta(
    val id: String,
    val year: Int = 0,
    val province: String = "",
    val subject: String = "",
    val duration: Int = 0,
    // 满分可能是 47.5 这类小数（英语专题套）：用 Int 会让整套/整个 mock 索引解码失败被静默丢弃
    val totalScore: Double = 0.0
)

/** 题号容错：部分模拟卷批次把 no 写成字符串（"1"），严格 Int 解码会毁掉整套卷。 */
object FlexibleIntSerializer : KSerializer<Int> {
    override val descriptor: SerialDescriptor =
        PrimitiveSerialDescriptor("FlexibleInt", PrimitiveKind.INT)
    override fun serialize(encoder: Encoder, value: Int) = encoder.encodeInt(value)
    override fun deserialize(decoder: Decoder): Int {
        val input = decoder as? JsonDecoder ?: return decoder.decodeInt()
        val el = input.decodeJsonElement()
        val prim = el as? JsonPrimitive ?: return 0
        return prim.content.toIntOrNull() ?: prim.content.toDoubleOrNull()?.toInt() ?: 0
    }
}

@Serializable
data class StructuredQuestion(
    val id: String,
    @Serializable(with = FlexibleIntSerializer::class)
    val no: Int = 0,
    val paperId: String = "",
    val province: String = "",
    val subject: String = "",
    val year: Int = 0,
    val type: String = "",
    val score: Double = 0.0,
    val stem: String = "",
    /// 选考题（二选一）：只计其中一道（取较高分），演练总分按 paper.totalScore 计。
    val elective: Boolean = false,
    val options: List<String> = emptyList(),
    val answer: String = "",
    val analysis: String = "",
    val tags: List<String> = emptyList(),
    // v9.50 多考点标签: review-catalog 二级考点原文名 (旧数据缺字段走默认值, 向后兼容)
    val checkpointTags: List<String> = emptyList(),
    val source: String = "",
    // 题图 SVG（图依赖题必备，2026-12-12 致命缺陷修复；旧数据缺字段走默认值）
    val figure: String = ""
)

@Serializable
data class StructuredPaper(
    val paper: StructuredPaperMeta,
    val questions: List<StructuredQuestion> = emptyList(),
    val answerNote: String? = null
)

@Serializable
data class StructuredIndexEntry(
    val id: String,
    val year: Int = 0,
    val province: String = "",
    val subject: String = "",
    val duration: Int = 0,
    val totalScore: Double = 0.0,
    val count: Int = 0,
    val objective: Int = 0,
    val subjective: Int = 0,
    val file: String = "",
    val answerNote: String = "",
    // 该套真题在 papers-index.json 中的条目 id（试卷/答案），预览映射用
    val paperIndexIds: List<String> = emptyList()
)

@Serializable
data class StructuredIndex(val papers: List<StructuredIndexEntry> = emptyList(), val totalQuestions: Int = 0)

// ---------- 模拟卷库：mock-papers/index.json（v9.2 Lane D） ----------
// 题级数据复用 StructuredPaper / StructuredQuestion；本索引只做来源追溯与计数。
@Serializable
data class MockPaperFile(
    val filename: String = "",
    val url: String? = null,
    val sourceUrl: String? = null,
    val sourceName: String = "",
    val credibility: String = ""
)

@Serializable
data class MockIndexEntry(
    val id: String,
    val title: String = "",
    val year: Int = 0,
    val province: String = "",
    val grade: String = "",
    val subject: String = "",
    val examType: String = "",
    val duration: Int? = null,
    val totalScore: Double? = null,
    val questionCount: Int = 0,
    val structuredFile: String? = null,
    val note: String = "",
    val paperFile: MockPaperFile? = null,
    val answerFile: MockPaperFile? = null
)

@Serializable
data class MockIndex(
    val version: Int = 0,
    val papers: List<MockIndexEntry> = emptyList()
)

// ---------- 向量题库：questions/vector-bank.json（道数以文件实测为准、界面动态计数） ----------
@Serializable
data class BankQuestion(
    val id: String,
    val subject: String = "",
    val chapter: String = "",
    val type: String = "", // 单选 | 解答 | 判断 | 实验
    val stem: String = "",
    val options: List<String> = emptyList(),
    val answer: String = "",
    val analysis: String = "",
    val source: String = "",
    val figure: String = ""
)

// ---------- 通用做题模型（向量库 + 结构化真题统一） ----------
data class DoableQuestion(
    val id: String,
    val no: Int,
    val type: String,
    val stem: String,
    val options: List<String>,
    val answer: String,
    val analysis: String,
    val score: Double,
    val source: String,
    // v9.50: 考点匹配标签 (tags + checkpointTags), 旧构造默认空
    val tags: List<String> = emptyList(),
    val checkpointTags: List<String> = emptyList(),
    // 题图 SVG，作答/演练/匹配页真渲染，PDF 矢量绘制
    val figure: String = ""
) {
    val isChoice: Boolean get() = options.isNotEmpty()
    /** 客观题才可自动判分：有选项且答案为单个字母/简短标识。 */
    val autoGradable: Boolean get() = isChoice
}

fun BankQuestion.toDoable(index: Int): DoableQuestion = DoableQuestion(
    id = id, no = index + 1, type = type, stem = stem, options = options,
    answer = answer, analysis = analysis, score = 0.0, source = source, figure = figure
)

fun StructuredQuestion.toDoable(): DoableQuestion = DoableQuestion(
    id = id, no = no, type = type, stem = stem, options = options,
    answer = answer, analysis = analysis, score = score, source = source,
    tags = tags, checkpointTags = checkpointTags, figure = figure
)
