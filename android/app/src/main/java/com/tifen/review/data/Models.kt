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
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonNull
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
    val data: DemoData = DemoData(),
    // B8 别名搜索 token（旧名/id/同义词）：搜旧名命中宿主页并预置页签，不产生死链
    val aliases: List<String> = emptyList()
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
    val bonds: List<List<Int>> = emptyList(),
    // 化学标杆共享场景定义（scene == "chembench3d"）：部件/材质/微观粒子/标注/读数
    // 全部写在 demo-chem-benchmark.json 一份文件里，Android 与 iOS 字节一致、
    // 各自用通用解释器渲染，改装置只改 JSON 不改双端代码。
    val bench: BenchSpec? = null,
    // B8 宿主页签（探索器变体/旧条目深链落点）
    val tabs: List<DemoTab> = emptyList()
)

/** B8 页签：presetParams 为打开时预置参数（深链/别名命中同此），aliases 为旧名搜索 token。 */
@Serializable
data class DemoTab(
    val tabId: String = "", val label: String = "",
    val presetParams: Map<String, Double> = emptyMap(),
    val readouts: List<String> = emptyList(),
    val steps: List<String> = emptyList(),
    val sourceOldIds: List<String> = emptyList(),
    val aliases: List<String> = emptyList()
)

/** 共享定义中的条件显示（如乙烯 T>=155 显示乙烯、T<155 显示乙醚）。 */
@Serializable
data class BenchShow(
    val k: String = "", val op: String = ">=", val v: Double = 0.0,
    // 第二/第三条件（与第一条件 AND，如 variant==i、mode/lonePair 开关）
    val k2: String? = null, val op2: String? = null, val v2: Double? = null,
    val k3: String? = null, val op3: String? = null, val v3: Double? = null
)

/**
 * 部件动画：由 progress(0..1) 在窗口 [t0,t1] 内驱动。
 * kind: grow/shrink/growFade/fade/level(底锚定液面)/levelTop(顶锚定气柱)/
 * flame(火焰抖动)/orbit(钠球游动)/needle(表针)/colorTo(溶液变色)/move
 */
@Serializable
data class BenchAnim(
    val kind: String = "", val t0: Double = 0.0, val t1: Double = 1.0,
    @kotlinx.serialization.SerialName("from") val fromV: Double? = null,
    @kotlinx.serialization.SerialName("to") val toV: Double? = null,
    val base: Double? = null, val top: Double? = null,
    val color2: List<Double>? = null, val center: List<Double>? = null,
    val radius: Double? = null, val turns: Double? = null,
    val shrinkFrom: Double? = null, val shrinkTo: Double? = null,
    val alphaFrom: Double? = null, val alphaTo: Double? = null,
    val pivot: List<Double>? = null,
    // move 动画位移向量（B1/B6 统一规范化为 delta）
    val delta: List<Double>? = null
)

/**
 * 装置部件：type = box/cyl(rTop,rBot,h)/sphere(r)/cone(r,h)/torus(R,r)/rod(from,to)/tube(points)；
 * mat = glass/liquid/metal/rubber/plastic/ceramic/flame/gas；
 * step = 所属步骤下标（-1 不高亮），当前步部件高亮，与步骤文案同步。
 */
@Serializable
data class BenchPart(
    val id: String = "", val type: String = "",
    val pos: List<Double>? = null, val size: List<Double>? = null,
    @kotlinx.serialization.SerialName("from") val fromP: List<Double>? = null,
    @kotlinx.serialization.SerialName("to") val toP: List<Double>? = null,
    val points: List<List<Double>>? = null,
    val color: List<Double> = listOf(1.0, 1.0, 1.0), val alpha: Double = 1.0,
    val mat: String = "plastic", val rot: List<Double>? = null,
    val scale: List<Double>? = null, val step: Int = -1,
    val anim: BenchAnim? = null, val show: BenchShow? = null
)

@Serializable
data class BenchAtom(
    val label: String = "", val off: List<Double> = listOf(0.0, 0.0, 0.0),
    val r: Double = 0.08, val color: List<Double> = listOf(1.0, 1.0, 1.0)
)

/** 微观粒子流：沿 path 折线按进程循环移动；atoms 非空时画球棍分子。 */
@Serializable
data class BenchParticle(
    val label: String = "", val color: List<Double> = listOf(1.0, 1.0, 1.0),
    val r: Double = 0.07, val count: Int = 1, val speed: Double = 1.0,
    val alpha: Double = 1.0, val step: Int = -1,
    val path: List<List<Double>> = emptyList(), val jitter: Double = 0.0,
    val trail: Boolean = true, val atoms: List<BenchAtom>? = null,
    val bonds: List<List<Int>>? = null, val show: BenchShow? = null,
    val gate: List<Double>? = null
)

/** 钉在装置上的标注（带引线 leader 指向部件；step 同步高亮）。安卓 GL 无 3D 文字，标注进读数区图例。 */
@Serializable
data class BenchLabel(
    val text: String = "", val pos: List<Double> = listOf(0.0, 0.0, 0.0),
    val kind: String = "other", val step: Int = -1, val size: Double = 0.14,
    val leader: List<Double>? = null, val show: BenchShow? = null,
    val color: List<Double>? = null
)

/** 读数模板：{progPct} 与参数 {T}/{c} 等占位符运行时替换。 */
@Serializable
data class BenchReadout(val text: String = "", val show: BenchShow? = null)

/** 公式读数：expr 只含参数键/prog 与常用函数，面板实时求值。 */
@Serializable
data class BenchFormula(
    val name: String = "", val expr: String = "",
    val unit: String = "", val basis: String? = null
)

/** 现象清单：进程 >= at 时点亮。 */
@Serializable
data class BenchPhenomenon(val text: String = "", val at: Double = 0.5, val step: Int = -1)

@Serializable
data class BenchSpec(
    val parts: List<BenchPart> = emptyList(),
    val particles: List<BenchParticle> = emptyList(),
    val labels: List<BenchLabel> = emptyList(),
    val readouts: List<BenchReadout> = emptyList(),
    val readoutFormulas: List<BenchFormula> = emptyList(),
    val phenomena: List<BenchPhenomenon> = emptyList()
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

/**
 * v10 figure 容错：数据里既有单图字符串、也有多图数组、也可能缺失/null；
 * 严格 String 解码会让整包题库打开失败。数组拼接为一段 SVG 串，缺失为空。
 */
object FlexibleFigureSerializer : KSerializer<String> {
    override val descriptor: SerialDescriptor =
        PrimitiveSerialDescriptor("FlexibleFigure", PrimitiveKind.STRING)
    override fun serialize(encoder: Encoder, value: String) = encoder.encodeString(value)
    override fun deserialize(decoder: Decoder): String {
        val input = decoder as? JsonDecoder ?: return decoder.decodeString()
        return when (val el = input.decodeJsonElement()) {
            is JsonPrimitive -> if (el is JsonNull) "" else el.content
            is JsonArray -> el.joinToString("") { (it as? JsonPrimitive)?.content ?: "" }
            else -> ""
        }
    }
}

/**
 * source 容错：个别批次把 source 写成 {name,url,access} 对象，严格 String
 * 解码会让整套卷被静默丢弃（线A 实测 6 套 81 题）。对象取 name，原文数据层
 * 已同步清洗为字符串 + internalSource，此处作防复发兜底。
 */
object FlexibleSourceSerializer : KSerializer<String> {
    override val descriptor: SerialDescriptor =
        PrimitiveSerialDescriptor("FlexibleSource", PrimitiveKind.STRING)
    override fun serialize(encoder: Encoder, value: String) = encoder.encodeString(value)
    override fun deserialize(decoder: Decoder): String {
        val input = decoder as? JsonDecoder ?: return decoder.decodeString()
        return when (val el = input.decodeJsonElement()) {
            is JsonPrimitive -> if (el is JsonNull) "" else el.content
            is kotlinx.serialization.json.JsonObject ->
                (el["name"] as? JsonPrimitive)?.content ?: ""
            else -> ""
        }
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
    @Serializable(with = FlexibleSourceSerializer::class)
    val source: String = "",
    // 题图 SVG（图依赖题必备，2026-12-12 致命缺陷修复；旧数据缺字段走默认值）
    @Serializable(with = FlexibleFigureSerializer::class)
    val figure: String = "",
    // 缺图/缺材料说明（2026-12-13「见原卷」清零：无法重绘随题标注原因）
    val figureNote: String = "",
    val matchExcluded: Boolean = false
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
    @Serializable(with = FlexibleFigureSerializer::class)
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
    val figure: String = "",
    val figureNote: String = "",
    val subject: String = "",
    val year: Int = 0,
    val sourceKind: String = "题库",
    val matchExcluded: Boolean = false
) {
    val isChoice: Boolean get() = options.isNotEmpty()
    /** 客观题才可自动判分：有选项且答案为单个字母/简短标识。 */
    val autoGradable: Boolean get() = isChoice
}

fun BankQuestion.toDoable(index: Int): DoableQuestion = DoableQuestion(
    id = id, no = index + 1, type = type, stem = stem, options = options,
    answer = answer, analysis = analysis, score = 0.0, source = source, figure = figure, subject = subject
)

fun StructuredQuestion.toDoable(paperSubject: String = "", year: Int = 0, sourceKind: String = "真题"): DoableQuestion = DoableQuestion(
    id = id, no = no, type = type, stem = stem, options = options,
    answer = answer, analysis = analysis, score = score, source = source,
    tags = tags, checkpointTags = checkpointTags, figure = figure,
    figureNote = figureNote, subject = subject.ifBlank { paperSubject }, year = year, sourceKind = sourceKind, matchExcluded = matchExcluded
)
