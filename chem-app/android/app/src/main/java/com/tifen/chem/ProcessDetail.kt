package com.tifen.chem

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/**
 * 3D 下方「全过程详情解析」（lane11 新增，工业 + 实验/反应 3D 共用）：
 * 模型上只留简标不拥挤；仪器作用 / 步骤操作 / 进料产物 / 条件现象 / 方程式 /
 * 考场可能问题分析（examAngles）全部放在 3D 下方分步卡中，逐步点亮、点卡展开，
 * 与 3D 当前步双向联动。
 */
data class ProcessStepDetail(
    val title: String,
    val apparatus: String = "",
    val apparatusFunction: String = "",
    val operation: String = "",
    val inputs: List<String> = emptyList(),
    val outputs: List<String> = emptyList(),
    val condition: String = "",
    val phenomenon: String = "",
    val equation: String = "",
    /** 方程式条件（渲染时置于等号上下，不在方程式后另注） */
    val equationCondition: String = "",
    val ionicEquation: String = "",
    val examAngles: List<ExamAngle> = emptyList()
)

/** 模型简标：只保留短名（去括号说明、截断），详细标注下沉到分步卡。 */
fun shortSceneLabel(name: String, maxLen: Int = 7): String {
    val cleaned = name.substringBefore("（").substringBefore("(")
        .substringBefore("·").trim().ifBlank { name.trim() }
    return if (cleaned.length <= maxLen) cleaned else cleaned.take(maxLen) + "…"
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun ProcessDetailSection(
    title: String,
    steps: List<ProcessStepDetail>,
    activeStep: Int,
    onStepSelect: (Int) -> Unit,
    subtitle: String = "仪器作用 · 步骤 · 产物 · 考场可能问题，点卡展开并同步 3D"
) {
    if (steps.isEmpty()) return
    var expanded by remember { mutableStateOf(setOf(activeStep.coerceIn(0, steps.size - 1))) }
    // 3D 播放推进时自动展开当前步卡
    LaunchedEffect(activeStep) {
        expanded = expanded + activeStep.coerceIn(0, steps.size - 1)
    }
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(title, color = Palette.Mint, fontSize = 17.sp, fontWeight = FontWeight.ExtraBold)
                Spacer(Modifier.height(2.dp))
                Text(subtitle, color = Palette.Faint, fontSize = 12.sp, lineHeight = 17.sp)
            }
            Box(
                Modifier.clip(CircleShape).background(Palette.Surface2)
                    .clickable {
                        expanded = if (expanded.size >= steps.size) emptySet()
                        else steps.indices.toSet()
                    }
                    .padding(horizontal = 12.dp, vertical = 9.dp)
            ) {
                Text(
                    if (expanded.size >= steps.size) "全部收起" else "全部展开",
                    color = Palette.Teal, fontSize = 12.sp, fontWeight = FontWeight.Bold,
                    maxLines = 1, softWrap = false
                )
            }
        }
        steps.forEachIndexed { i, step ->
            val lit = i <= activeStep
            val isActive = i == activeStep
            val isOpen = i in expanded
            PressableCard(
                onClick = {
                    onStepSelect(i)
                    expanded = if (isOpen && !isActive) expanded - i else expanded + i
                },
                corner = 20,
                brush = if (isActive) Palette.HeroGradient else Palette.CardGradient,
                contentPadding = PaddingValues(15.dp)
            ) {
                Column {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Box(
                            Modifier.size(32.dp).clip(CircleShape)
                                .background(
                                    when {
                                        isActive -> Color.White
                                        lit -> Palette.Teal
                                        else -> Palette.Surface2
                                    }
                                ),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(
                                "${i + 1}",
                                color = if (isActive || lit) Color(0xFF04211D) else Palette.Muted,
                                fontSize = 14.sp, fontWeight = FontWeight.ExtraBold, maxLines = 1
                            )
                        }
                        Spacer(Modifier.width(11.dp))
                        Column(Modifier.weight(1f)) {
                            Text(
                                step.title,
                                color = if (isActive) Color.White else Palette.TextMain,
                                fontSize = 15.sp, fontWeight = FontWeight.Bold,
                                maxLines = 2, overflow = TextOverflow.Ellipsis
                            )
                            if (step.apparatus.isNotBlank()) {
                                Spacer(Modifier.height(2.dp))
                                Text(
                                    "装置：${step.apparatus}",
                                    color = if (isActive) Color.White.copy(alpha = 0.9f) else Palette.Faint,
                                    fontSize = 12.sp, maxLines = 1, overflow = TextOverflow.Ellipsis
                                )
                            }
                        }
                        Text(
                            if (isOpen) "收起 ▴" else "详情 ▾",
                            color = if (isActive) Color.White else Palette.Teal,
                            fontSize = 12.sp, fontWeight = FontWeight.Bold,
                            maxLines = 1, softWrap = false
                        )
                    }
                    AnimatedVisibility(visible = isOpen) {
                        Column(Modifier.padding(top = 12.dp)) {
                            val bodyColor = if (isActive) Color.White else Palette.TextMain
                            val labelColor = if (isActive) Color.White.copy(alpha = 0.85f) else Palette.Mint
                            if (step.apparatusFunction.isNotBlank()) {
                                DetailRow("仪器/装置作用", step.apparatusFunction, labelColor, bodyColor)
                            }
                            if (step.operation.isNotBlank()) {
                                DetailRow("步骤操作", step.operation, labelColor, bodyColor)
                            }
                            if (step.inputs.isNotEmpty() || step.outputs.isNotEmpty()) {
                                DetailRow(
                                    "进料 → 产物",
                                    (step.inputs.joinToString("、").ifBlank { "—" }) + "  →  " +
                                        (step.outputs.joinToString("、").ifBlank { "—" }),
                                    labelColor, bodyColor
                                )
                            }
                            if (step.condition.isNotBlank()) {
                                DetailRow("条件", step.condition, labelColor, bodyColor)
                            }
                            if (step.phenomenon.isNotBlank()) {
                                DetailRow("现象", step.phenomenon, labelColor, bodyColor)
                            }
                            if (step.equation.isNotBlank()) {
                                // 结构化渲染：多条方程式（；分隔）分行，条件在等号上下，
                                // 长式适宽换行；离子式单列一行，绝不渲染 JSON/字段名
                                Spacer(Modifier.height(4.dp))
                                Text("方程式", color = labelColor, fontSize = 12.sp,
                                    fontWeight = FontWeight.ExtraBold)
                                Spacer(Modifier.height(2.dp))
                                step.equation.split('；', ';')
                                    .map { it.trim() }.filter { it.isNotEmpty() }
                                    .forEach { eq ->
                                        EquationText(eq, step.equationCondition,
                                            Modifier.fillMaxWidth(), fontSize = 15f,
                                            color = bodyColor)
                                    }
                                if (step.ionicEquation.isNotBlank()) {
                                    step.ionicEquation.split('；', ';')
                                        .map { it.trim() }.filter { it.isNotEmpty() }
                                        .forEach { ion ->
                                            Row(verticalAlignment = Alignment.Top) {
                                                Text("离子：", color = labelColor,
                                                    fontSize = 13.sp, maxLines = 1,
                                                    softWrap = false)
                                                IonicEquationText(ion,
                                                    Modifier.weight(1f), fontSize = 14f)
                                            }
                                        }
                                }
                            }
                            if (step.examAngles.isNotEmpty()) {
                                Spacer(Modifier.height(8.dp))
                                Text(
                                    "考场可能问题分析",
                                    color = if (isActive) Color(0xFFFFE9A8) else Palette.Amber,
                                    fontSize = 13.sp, fontWeight = FontWeight.ExtraBold
                                )
                                step.examAngles.forEach { angle ->
                                    Spacer(Modifier.height(7.dp))
                                    Box(
                                        Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp))
                                            .background(
                                                if (isActive) Color.White.copy(alpha = 0.16f)
                                                else Palette.Amber.copy(alpha = 0.10f)
                                            )
                                            .padding(11.dp)
                                    ) {
                                        Column {
                                            if (angle.question.isNotBlank()) {
                                                ChemText(
                                                    "问：${angle.question}", color = bodyColor,
                                                    fontSize = 13.sp, fontWeight = FontWeight.Bold,
                                                    lineHeight = 19.sp
                                                )
                                            }
                                            if (angle.analysis.isNotBlank()) {
                                                Spacer(Modifier.height(3.dp))
                                                ChemText(
                                                    "析：${angle.analysis}",
                                                    color = if (isActive) Color.White.copy(alpha = 0.94f)
                                                    else Palette.Muted,
                                                    fontSize = 13.sp, lineHeight = 19.sp
                                                )
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun DetailRow(label: String, body: String, labelColor: Color, bodyColor: Color) {
    Column(Modifier.fillMaxWidth().padding(vertical = 4.dp)) {
        Text(label, color = labelColor, fontSize = 12.sp, fontWeight = FontWeight.ExtraBold)
        Spacer(Modifier.height(2.dp))
        ChemText(body, color = bodyColor, fontSize = 14.sp, lineHeight = 21.sp)
    }
}

// ---------- 工业主题 → 分步详情（examAngles 缺失时按步骤要素自动补全考场视角） ----------

fun industrialProcessSteps(theme: IndustrialTheme): List<ProcessStepDetail> =
    theme.steps.mapIndexed { i, s ->
        ProcessStepDetail(
            title = s.title,
            apparatus = s.apparatus,
            apparatusFunction = s.apparatusFunction.ifBlank {
                defaultApparatusFunction(s.apparatus.ifBlank { s.title })
            },
            operation = s.description,
            inputs = s.inputs,
            outputs = s.outputs,
            condition = s.condition,
            phenomenon = s.phenomenon,
            equation = s.equation,
            ionicEquation = s.ionicEquation,
            examAngles = s.examAngles.ifEmpty { autoIndustrialAngles(theme, s, i) }
        )
    }

private fun autoIndustrialAngles(
    theme: IndustrialTheme, step: IndustrialStep, index: Int
): List<ExamAngle> {
    val out = ArrayList<ExamAngle>()
    val apparatus = step.apparatus.ifBlank { step.title }
    out += ExamAngle(
        "「${step.title}」中${apparatus}的作用是什么？",
        step.apparatusFunction.ifBlank { defaultApparatusFunction(apparatus) } +
            "。答题先点明装置功能，再联系本步的进料与产物说明。"
    )
    if (step.equation.isNotBlank()) {
        out += ExamAngle(
            "写出本步反应的化学方程式，并指出反应类型/条件。",
            "${subFormula(step.equation)}" +
                if (step.condition.isNotBlank()) "。反应条件「${step.condition}」写在等号上方（加热写 △）；注意配平与气体/沉淀符号。"
                else "。注意配平与气体/沉淀符号。"
        )
    }
    if (step.inputs.isNotEmpty() || step.outputs.isNotEmpty()) {
        out += ExamAngle(
            "本步的进料与产物分别是什么？产物去向如何？",
            "进料：${step.inputs.joinToString("、").ifBlank { "见上一步产物" }}；" +
                "产物：${step.outputs.joinToString("、").ifBlank { "进入下一步" }}。" +
                if (index >= theme.steps.size - 1) "末步产物即目标产品，注意副产物回收。"
                else "产物进入下一步继续转化，注意中间产物不要误写为最终产品。"
        )
    }
    if (step.condition.isNotBlank()) {
        out += ExamAngle(
            "为什么选择「${step.condition}」这一条件？",
            "从速率、平衡（转化率）、催化剂活性、成本与安全五方面权衡作答，不要只答单一因素。"
        )
    }
    if (step.phenomenon.isNotBlank()) {
        out += ExamAngle(
            "本步可观察到什么现象？如何用现象判断反应进行程度？",
            "${step.phenomenon}。现象描述要写清颜色/状态/气体变化，并联系产物生成。"
        )
    }
    return out
}

/** 装置/仪器作用通用表（工业装置 + 实验仪器共用，关键词匹配）。 */
fun defaultApparatusFunction(name: String): String {
    val n = name
    return when {
        n.contains("合成塔") || n.contains("接触室") || n.contains("氧化炉") ||
            n.contains("反应器") || n.contains("反应塔") ->
            "提供催化反应场所，使气体与催化剂充分接触并控制温度"
        n.contains("吸收塔") || n.contains("吸收") ->
            "气液逆流接触吸收目标气体，提高吸收效率并回收产物"
        n.contains("沸腾炉") -> "使固体粉末悬浮燃烧，增大接触面积、加快反应"
        n.contains("高炉") -> "逆流换热并完成还原、造渣，产出熔融生铁"
        n.contains("电解") -> "以电能驱动氧化还原反应，在两极分别得到产物"
        n.contains("精馏") || n.contains("分馏") -> "利用沸点差异多次气化—冷凝分离组分"
        n.contains("冷凝") || n.contains("分离器") -> "冷却使目标组分液化，与难液化气体分离"
        n.contains("压缩") -> "加压提高气体浓度与反应速率，并利于后续液化分离"
        n.contains("换热") -> "回收反应热预热原料，节能降耗"
        n.contains("净化") || n.contains("精制") -> "除去杂质，防止催化剂中毒或堵塞设备"
        n.contains("结晶") || n.contains("析晶") || n.contains("冷析") ->
            "降温/浓缩使目标晶体析出，实现分离提纯"
        n.contains("沉淀池") || n.contains("沉淀") -> "使目标离子转化为沉淀富集分离"
        n.contains("过滤") -> "分离固体与液体，得到滤渣/滤液"
        n.contains("煅烧") || n.contains("焙烧") -> "高温分解或氧化固体，得到目标氧化物/产品"
        n.contains("干燥") -> "除去气体或固体中的水分，防止副反应与腐蚀"
        n.contains("萃取") || n.contains("分液") -> "利用溶解度差异把溶质转移到另一溶剂中富集"
        n.contains("滴定管") -> "精确量取并滴加标准溶液，控制滴加速度与终点"
        n.contains("容量瓶") -> "精确配制一定物质的量浓度的溶液"
        n.contains("冷凝管") -> "冷凝蒸气为液体，回收馏分"
        n.contains("分液漏斗") -> "萃取分液或控制液体滴加速度"
        n.contains("漏斗") -> "过滤或向容器中转移液体/固体"
        n.contains("集气瓶") -> "收集、储存气体"
        n.contains("试管") -> "少量试剂的反应容器，便于加热与观察现象"
        n.contains("烧杯") || n.contains("水槽") -> "配制溶液、混合试剂或作水浴容器"
        n.contains("锥形瓶") -> "滴定/反应容器，振荡不易溅出"
        n.contains("烧瓶") -> "加热反应或蒸馏的发生容器"
        n.contains("酒精灯") || n.contains("喷灯") -> "提供热源加热反应体系"
        n.contains("铁架台") -> "固定、支撑反应装置"
        n.contains("天平") -> "称量固体/液体质量"
        n.contains("坩埚") -> "高温灼烧固体"
        n.contains("蒸发皿") -> "蒸发浓缩溶液、析出晶体"
        n.contains("温度计") -> "测量并控制反应温度"
        n.contains("电极") || n.contains("锌片") || n.contains("铜片") ->
            "电子得失场所，发生氧化/还原反应"
        n.contains("电源") -> "提供直流电驱动电解"
        n.contains("导管") -> "输送气体，连接各装置"
        n.contains("水浴") -> "均匀加热并控制温度"
        n.contains("研钵") -> "研磨固体增大接触面积"
        n.contains("试纸") -> "检验溶液酸碱性或气体性质"
        n.contains("量筒") || n.contains("移液管") || n.contains("滴管") ->
            "量取或转移一定体积液体"
        n.contains("塔") -> "气液/气固逆流接触的反应或吸收场所"
        n.contains("炉") -> "高温加热反应场所"
        n.contains("槽") || n.contains("罐") || n.contains("釜") -> "盛装反应物并提供反应/储存空间"
        else -> "完成本步的反应、分离或输送功能，与上下步衔接"
    }
}

// ---------- 实验/反应 3D → 分步详情（仪器作用/步骤/产物/考场问题全量派生） ----------

/**
 * 由实验数据派生全过程详情：每步绑定相关仪器（作用）、操作、产物/现象，
 * 并从考场视角生成可能问题（仪器作用、操作顺序原因、现象解释、方程式、
 * 误差与安全），结合该实验的考点/误差/安全字段，避免空泛模板话。
 */
fun experimentProcessSteps(
    item: Experiment, config: ExperimentSceneConfig
): List<ProcessStepDetail> {
    val steps = item.steps.ifEmpty { listOf("观察装置", "进行反应", "记录现象") }
    val apparatus = item.apparatus.ifEmpty { listOf("烧杯", "试管", "酒精灯") }
    val eqInfo = experimentEquationInfo(item)
    val mainEquation = eqInfo.equations.firstOrNull()
    return steps.mapIndexed { i, stepText ->
        // 本步相关仪器：按进度映射仪器清单，首步带主容器、末步带收集/测量仪器
        val primaryIdx = (i * apparatus.size / steps.size).coerceIn(0, apparatus.size - 1)
        val primary = apparatus[primaryIdx]
        val related = LinkedHashSet<String>()
        related += primary
        if (i == 0) related += apparatus.first()
        if (i == steps.size - 1) related += apparatus.last()
        val apparatusText = related.joinToString("、")
        val functionText = related.joinToString("；") { "$it：${defaultApparatusFunction(it)}" }
        val isLast = i == steps.size - 1
        val outputs = when {
            isLast && item.conclusion.isNotBlank() -> listOf(item.conclusion)
            isLast -> listOf("实验结论与记录数据")
            i == 0 -> listOf("组装完成、可运行的装置")
            else -> listOf("中间产物/待观察体系")
        }
        ProcessStepDetail(
            title = "步骤 ${i + 1}",
            apparatus = apparatusText,
            apparatusFunction = functionText,
            operation = stepText,
            inputs = if (i == 0) apparatus.take(4) else emptyList(),
            outputs = outputs,
            condition = when {
                config.paramUnit == "℃" -> "温度约 ${config.paramDefault.toInt()} ℃（可调）"
                config.paramUnit == "V" -> "电压约 ${config.paramDefault} V（可调）"
                else -> ""
            },
            phenomenon = if (isLast || i >= steps.size / 2) item.phenomena else "",
            equation = if (i >= steps.size / 2) (mainEquation?.equation ?: "") else "",
            equationCondition = if (i >= steps.size / 2) (mainEquation?.condition ?: "") else "",
            ionicEquation = if (i >= steps.size / 2) (mainEquation?.ionicEquation ?: "") else "",
            examAngles = experimentExamAngles(item, config, i, steps.size, primary, stepText)
        )
    }
}

private fun experimentExamAngles(
    item: Experiment, config: ExperimentSceneConfig,
    index: Int, total: Int, apparatus: String, stepText: String
): List<ExamAngle> {
    val out = ArrayList<ExamAngle>()
    val eqInfo = experimentEquationInfo(item)
    // 1) 仪器作用（考场最高频）
    out += ExamAngle(
        "本步中「$apparatus」的作用是什么？",
        "${defaultApparatusFunction(apparatus)}。答题联系本实验目的「${item.purpose.ifBlank { item.name }}」说明，不要只写仪器通用用途。"
    )
    // 2) 操作顺序/原因
    out += ExamAngle(
        "为什么要按「$stepText」这一步操作？顺序能否颠倒？",
        "操作顺序服务于反应条件与安全：先检查气密性/先加固体后加液体/先通气后加热等原则" +
            "在本实验中对应本步目的，颠倒易导致副反应、倒吸、暴沸或产物不纯，须结合原理说明。"
    )
    // 3) 现象解释（中后段）
    if (index >= total / 2 && item.phenomena.isNotBlank()) {
        out += ExamAngle(
            "实验现象是什么？如何用原理解释？",
            "${item.phenomena}。解释须落到产物生成/颜色变化/气体产生的原因，并写出对应方程式。"
        )
    }
    // 4) 方程式（中段起）
    val eq = eqInfo.equations.getOrNull(index.coerceAtMost(maxOf(eqInfo.equations.size - 1, 0)))
    if (eq != null && index >= total / 2) {
        out += ExamAngle(
            "写出本实验的主要化学方程式${if (eqInfo.ionicEquations.isNotEmpty()) "及离子方程式" else ""}。",
            subFormula(eq.equation) +
                (if (eq.condition.isNotBlank())
                    "。反应条件「${eq.condition}」写在等号上方（加热写 △）" else "") +
                (if (eq.note.isNotBlank()) "。${eq.note}" else "。注意配平与条件标注。") +
                (eqInfo.ionicEquations.firstOrNull()?.let { " 离子方程式：${subFormula(it)}" } ?: "")
        )
    }
    // 5) 考点直击（轮换取 examPoints）
    if (item.examPoints.isNotEmpty()) {
        val point = item.examPoints[index % item.examPoints.size]
        out += ExamAngle(
            "考点直击：$point——考场可能怎么问？",
            "围绕「$point」设问通常考查原理判断、现象解释或误差方向；答题先给结论再用本实验原理/数据论证。"
        )
    }
    // 6) 误差与安全（末段）
    if (index == total - 1) {
        if (item.errors.isNotBlank()) {
            out += ExamAngle(
                "本实验的误差来源有哪些？如何减小？",
                "${item.errors}。误差分析要指出偏大/偏小方向及改进措施。"
            )
        }
        if (item.safety.isNotBlank()) {
            out += ExamAngle(
                "本实验的安全注意事项是什么？",
                "${item.safety}。涉及气体/加热/腐蚀性试剂时须写明防护与尾气处理。"
            )
        }
        if (item.conclusion.isNotBlank()) {
            out += ExamAngle(
                "由现象能得出什么结论？",
                "${item.conclusion}。结论须与现象、数据对应，避免过度外推。"
            )
        }
    }
    // 7) 参数影响（温度/电压类实验）
    if (config.paramUnit == "℃" && index == total / 2) {
        out += ExamAngle(
            "温度升高对本实验速率与平衡/产率有何影响？",
            "升温加快反应速率；若为可逆放热反应，升温使平衡逆向移动、转化率下降，须结合本实验是动力学还是热力学主导判断。"
        )
    }
    return out
}

/** 实验全部仪器作用一览（3D 下方详情区顶部速查，与分步卡互补）。 */
fun experimentApparatusGuide(item: Experiment): List<Pair<String, String>> =
    item.apparatus.distinct().map { it to defaultApparatusFunction(it) }
