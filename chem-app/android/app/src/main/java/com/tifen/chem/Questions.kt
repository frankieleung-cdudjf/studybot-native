package com.tifen.chem

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.ErrorOutline
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp

/**
 * 例题区：全量题库 assets/chem-questions.json（iOS 精选 34 + 安卓精选 19，
 * 合并 53 题，见 chem-app/shared/gen_chem_questions.py）；文件损坏时用下方
 * 内置精选兜底。选择题先点选、可改选，点「提交答案」才判对错并展开解析
 * （提交前不显示答案）；解答题点开才看分步解答。
 * 现代安卓交互：Material3 Card/RadioButton/Button/FilterChip，
 * 字体随系统缩放、无固定高度、触控区 ≥48dp、颜色随外观三档。
 */
object BuiltinQuestions {
    val all: List<ChemQuestion> = listOf(
        ChemQuestion("bq-na-1", true,
            "将一小块金属钠投入滴有酚酞的水中，下列现象描述错误的是（　）",
            listOf("钠浮在水面上", "钠熔化成小球", "溶液变红色", "钠沉入水底剧烈反应"),
            3, "D", "钠密度小于水浮于水面；反应放热使钠熔化；生成 NaOH 使酚酞变红。浮、熔、游、响、红。",
            tags = listOf("Na", "钠", "NaOH")),
        ChemQuestion("bq-cl2-1", true,
            "实验室制取氯气的反应 MnO₂+4HCl(浓) 加热 MnCl₂+Cl₂↑+2H₂O 中，氧化剂与还原剂的物质的量之比为（　）",
            listOf("1:1", "1:2", "1:4", "2:1"), 1, "B",
            "MnO₂ 为氧化剂 1 mol；4 mol HCl 中只有 2 mol Cl⁻ 被氧化为 Cl₂（另 2 mol 起酸性作用），故氧化剂∶还原剂=1:2。",
            tags = listOf("Cl₂", "氯气", "HCl", "MnO₂")),
        ChemQuestion("bq-fe-1", true,
            "检验溶液中是否含 Fe²⁺，下列操作正确的是（　）",
            listOf("加入 KSCN 溶液变血红色", "先加氯水再加 KSCN 变血红色",
                "先加 KSCN 无现象，再加氯水变血红色", "加入 NaOH 溶液生成红褐色沉淀"),
            2, "C", "Fe²⁺ 本身与 KSCN 不显色；加氯水氧化为 Fe³⁺ 后变血红，证明原溶液含 Fe²⁺。直接变红只能证明含 Fe³⁺。",
            tags = listOf("Fe²⁺", "Fe³⁺", "铁", "FeCl₃", "FeCl₂")),
        ChemQuestion("bq-al-1", true,
            "下列物质既能与盐酸反应又能与 NaOH 溶液反应的是（　）",
            listOf("Al₂O₃", "Na₂CO₃", "SiO₂", "CuO"), 0, "A",
            "Al、Al₂O₃、Al(OH)₃ 具两性；Na₂CO₃ 只与酸反应，SiO₂ 只与碱（及 HF）反应，CuO 只与酸反应。",
            tags = listOf("Al", "铝", "Al₂O₃", "Al(OH)₃")),
        ChemQuestion("bq-nh3-1", true,
            "工业合成氨 N₂+3H₂⇌2NH₃（ΔH<0）采取 400~500 ℃ 的主要原因是（　）",
            listOf("该温度下平衡转化率最高", "兼顾反应速率与催化剂活性",
                "该温度下氨的产率最大", "防止催化剂中毒"), 1, "B",
            "升温转化率降低但速率加快；400~500 ℃ 是铁催化剂活性较高的温度，兼顾速率与产率。",
            tags = listOf("NH₃", "氨", "N₂", "平衡")),
        ChemQuestion("bq-eq-1", true,
            "反应 2NO₂(g)⇌N₂O₄(g) ΔH<0，升高温度时气体颜色（　）",
            listOf("变浅", "变深", "不变", "先变深后变浅"), 1, "B",
            "升温平衡向吸热的逆反应方向移动，NO₂ 浓度增大，红棕色变深。",
            tags = listOf("NO₂", "N₂O₄", "平衡")),
        ChemQuestion("bq-h2so4-1", true,
            "浓硫酸与铜加热反应中，浓硫酸表现出的性质是（　）",
            listOf("只有酸性", "只有强氧化性", "酸性和强氧化性", "吸水性和脱水性"), 2, "C",
            "Cu+2H₂SO₄(浓) 加热 CuSO₄+SO₂↑+2H₂O：一半硫酸被还原（强氧化性），一半生成 CuSO₄（酸性）。",
            tags = listOf("H₂SO₄", "硫酸", "Cu", "SO₂")),
        ChemQuestion("bq-na2co3-1", true,
            "鉴别 Na₂CO₃ 与 NaHCO₃ 溶液，下列试剂不能区分的是（　）",
            listOf("BaCl₂ 溶液", "稀盐酸逐滴加入的产气快慢", "Ca(OH)₂ 溶液", "酚酞试液颜色深浅（同浓度）"),
            2, "C", "两者与 Ca(OH)₂ 都生成 CaCO₃ 白色沉淀，不能区分；BaCl₂ 只与 Na₂CO₃ 沉淀。",
            tags = listOf("Na₂CO₃", "NaHCO₃", "碳酸钠", "碳酸氢钠")),
        ChemQuestion("bq-galv-1", true,
            "锌铜原电池（稀硫酸）工作时，下列说法正确的是（　）",
            listOf("锌片为正极", "电子由铜片经导线流向锌片",
                "铜片上有气泡产生", "溶液中 H⁺ 向锌片移动"), 2, "C",
            "锌为负极失电子，电子经外电路流向铜（正极），H⁺ 在铜片得电子生成 H₂ 气泡，阳离子移向正极。",
            tags = listOf("Zn", "Cu", "原电池", "H₂SO₄")),
        ChemQuestion("bq-titr-1", true,
            "用 NaOH 标准溶液滴定未知浓度盐酸，下列操作会使测定结果偏高的是（　）",
            listOf("锥形瓶用待测液润洗", "终点读数时俯视液面",
                "滴定前仰视读数、滴定后俯视读数", "锥形瓶用蒸馏水洗净后未干燥"),
            0, "A", "锥形瓶用待测液润洗使待测酸增多，消耗 NaOH 偏多，结果偏高。俯视终点读数使体积偏小结果偏低；锥形瓶有蒸馏水不影响待测物质量。",
            tags = listOf("滴定", "NaOH", "HCl", "pH")),
        ChemQuestion("bq-org-1", true,
            "乙醇在浓硫酸作用下 170 ℃ 与 140 ℃ 的产物分别是（　）",
            listOf("乙烯、乙醚", "乙醚、乙烯", "乙醛、乙酸", "乙烯、乙醛"), 0, "A",
            "170 ℃ 分子内脱水消去成乙烯；140 ℃ 分子间脱水成乙醚。温度计水银球须插入液面以下测反应液温度。",
            tags = listOf("乙醇", "C₂H₅OH", "乙烯", "有机")),
        ChemQuestion("bq-benz-1", true,
            "苯与液溴在 FeBr₃ 催化下反应的类型与现象是（　）",
            listOf("加成反应，溴色褪去", "取代反应，逸出 HBr 白雾",
                "氧化反应，溶液变红", "聚合反应，生成沉淀"), 1, "B",
            "苯易取代难加成：C₆H₆+Br₂—FeBr₃→C₆H₅Br+HBr，HBr 遇水汽成白雾，与 AgNO₃ 生成淡黄色 AgBr。",
            tags = listOf("苯", "C₆H₆", "Br₂", "有机")),
        ChemQuestion("bq-crystal-1", true,
            "金刚石与石墨的下列比较正确的是（　）",
            listOf("金刚石导电、石墨不导电", "两者碳原子杂化方式相同",
                "金刚石硬度大，石墨质软且导电", "两者熔点都很低"), 2, "C",
            "金刚石 sp³ 三维网状硬度大不导电；石墨 sp² 层状，大 π 键导电、层间滑动质软。",
            tags = listOf("金刚石", "石墨", "晶体", "C")),
        ChemQuestion("bq-so2-1", true,
            "SO₂ 通入下列溶液中，现象与解释对应正确的是（　）",
            listOf("品红溶液褪色——强氧化性", "酸性 KMnO₄ 褪色——还原性",
                "石灰水变浑浊——漂白性", "溴水褪色——酸性氧化物"), 1, "B",
            "SO₂ 使品红褪色是漂白性（加热恢复）；使酸性 KMnO₄、溴水褪色是还原性。",
            tags = listOf("SO₂", "二氧化硫")),
        // ---- 解答题 ----
        ChemQuestion("bq-calc-1", false,
            "将 5.6 g 铁粉加入 100 mL 1.0 mol·L⁻¹ CuSO₄ 溶液中充分反应，求析出铜的质量与反应后溶液中 Fe²⁺ 的物质的量浓度（体积不变）。",
            answer = "析出 Cu 6.4 g；c(Fe²⁺)=1.0 mol·L⁻¹",
            explanation = "Fe 与 CuSO₄ 1:1 反应，先判过量。",
            steps = listOf(
                "n(Fe)=5.6 g÷56 g·mol⁻¹=0.10 mol；n(CuSO₄)=0.100 L×1.0 mol·L⁻¹=0.10 mol",
                "Fe+CuSO₄=FeSO₄+Cu，两者恰好完全反应",
                "n(Cu)=0.10 mol，m(Cu)=0.10 mol×64 g·mol⁻¹=6.4 g",
                "n(Fe²⁺)=0.10 mol，c(Fe²⁺)=0.10 mol÷0.100 L=1.0 mol·L⁻¹"
            ),
            tags = listOf("Fe", "铁", "CuSO₄", "Cu", "计算")),
        ChemQuestion("bq-calc-2", false,
            "25 ℃ 时将 pH=2 的盐酸与 pH=12 的 NaOH 溶液等体积混合，求混合后溶液的 pH。",
            answer = "pH=7",
            explanation = "先算过量 H⁺/OH⁻，等体积等浓度恰好中和。",
            steps = listOf(
                "pH=2 盐酸 c(H⁺)=0.01 mol·L⁻¹；pH=12 NaOH c(OH⁻)=0.01 mol·L⁻¹",
                "等体积混合 n(H⁺)=n(OH⁻)，恰好中和",
                "混合后溶液呈中性，pH=7"
            ),
            tags = listOf("pH", "HCl", "NaOH", "计算", "滴定")),
        ChemQuestion("bq-eq-2", false,
            "恒容容器中 N₂+3H₂⇌2NH₃，起始 n(N₂)=1 mol、n(H₂)=3 mol，达平衡时 n(NH₃)=0.8 mol。求 N₂ 的转化率与平衡时各组分物质的量。",
            answer = "N₂ 转化率 40%；平衡 n(N₂)=0.6 mol、n(H₂)=1.8 mol、n(NH₃)=0.8 mol",
            explanation = "三段式列量，变化量之比等于化学计量数之比。",
            steps = listOf(
                "设 N₂ 转化 x mol，则 H₂ 转化 3x mol、生成 NH₃ 2x mol",
                "2x=0.8，解得 x=0.4 mol",
                "N₂ 转化率=0.4÷1=40%",
                "平衡量：N₂ 0.6 mol、H₂ 3−1.2=1.8 mol、NH₃ 0.8 mol"
            ),
            tags = listOf("NH₃", "氨", "平衡", "N₂", "H₂", "计算")),
        ChemQuestion("bq-gas-1", false,
            "实验室用 MnO₂ 与浓盐酸制 Cl₂，若生成标准状况下 Cl₂ 2.24 L，求被氧化的 HCl 的物质的量。",
            answer = "0.2 mol",
            explanation = "4 mol HCl 中只有 2 mol 被氧化，电子守恒或方程式比例均可。",
            steps = listOf(
                "n(Cl₂)=2.24 L÷22.4 L·mol⁻¹=0.1 mol",
                "MnO₂+4HCl(浓) 加热 MnCl₂+Cl₂↑+2H₂O",
                "每生成 1 mol Cl₂，被氧化的 HCl 为 2 mol",
                "被氧化 n(HCl)=0.1×2=0.2 mol"
            ),
            tags = listOf("Cl₂", "氯气", "HCl", "计算")),
        ChemQuestion("bq-org-2", false,
            "写出乙酸乙酯制备的化学方程式，并说明饱和碳酸钠溶液的作用与导管口位置要求。",
            answer = "CH₃COOH+CH₃CH₂OH⇌CH₃COOCH₂CH₃+H₂O（浓硫酸、加热）；饱和 Na₂CO₃ 吸收乙醇与乙酸、降低乙酸乙酯溶解度便于分层；导管口在液面上方防倒吸。",
            explanation = "酯化是可逆的取代反应，浓硫酸作催化剂与吸水剂。",
            steps = listOf(
                "方程式：CH₃COOH+CH₃CH₂OH⇌CH₃COOCH₂CH₃+H₂O，条件浓硫酸、加热（等号上方）",
                "饱和碳酸钠：溶解乙醇、中和乙酸、降低酯的溶解度，使油层分明",
                "导管口位于饱和碳酸钠液面上方，防止倒吸",
                "长导管兼起冷凝回流作用；先加乙醇再加浓硫酸与乙酸防暴沸"
            ),
            tags = listOf("乙酸乙酯", "乙醇", "乙酸", "有机", "酯化"))
    )
}

/** 全部例题：题库文件全量优先，内置精选去重补齐（文件损坏时仍有题可做）。 */
fun allQuestions(): List<ChemQuestion> =
    (ChemData.questions + BuiltinQuestions.all).distinctBy { it.id }

/**
 * 按关键词匹配例题（实验/物质/反应详情共用）：关联物质/考点/标签强匹配，
 * 题干出现弱匹配；无匹配时给精选通用题，保证例题区不空。
 */
fun matchedQuestions(keywords: List<String>, limit: Int = 6): List<ChemQuestion> {
    val keys = keywords.map { it.trim() }.filter { it.length >= 2 }.distinct()
    fun score(q: ChemQuestion): Int {
        var s = 0
        val strong = q.substances + q.checkpoints + q.tags
        for (key in keys) {
            if (strong.any { it.equals(key, true) }) s += 100
            else if (strong.any {
                    it.contains(key, true) || key.contains(it, true)
                }) s += 60
            else if (q.stem.contains(key, true)) s += 20
        }
        return s
    }
    val ranked = allQuestions()
        .map { it to score(it) }
        .filter { it.second > 0 }
        .sortedByDescending { it.second }
        .map { it.first }
    if (ranked.isEmpty()) return allQuestions().take(limit)
    // 选择题与解答题都尽量出现
    val choices = ranked.filter { it.isChoice }
    val solutions = ranked.filter { !it.isChoice }
    val picked = (choices.take(3) + solutions.take(3) +
        ranked.filter { it !in choices.take(3) && it !in solutions.take(3) })
    return picked.take(limit)
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun QuestionCard(question: ChemQuestion, index: Int) {
    var selected by remember(question.id) { mutableIntStateOf(-1) }
    var submitted by remember(question.id) { mutableStateOf(false) }
    var expanded by remember(question.id) { mutableStateOf(false) }
    Card(
        colors = CardDefaults.cardColors(containerColor = Palette.Surface),
        modifier = Modifier.fillMaxWidth()
    ) {
        Column(
            Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            FlowRow(horizontalArrangement = Arrangement.spacedBy(4.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Surface(
                    color = (if (question.isChoice) Palette.Teal else Palette.Amber)
                        .copy(alpha = 0.16f),
                    shape = MaterialTheme.shapes.small
                ) {
                    Text(
                        if (question.isChoice) "选择题" else "解答题",
                        style = MaterialTheme.typography.labelMedium,
                        fontWeight = FontWeight.Bold,
                        color = if (question.isChoice) Palette.Teal else Palette.Amber,
                        modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp)
                    )
                }
                Spacer(Modifier.size(8.dp))
                Text(
                    "例题 ${index + 1}",
                    style = MaterialTheme.typography.bodySmall, color = Palette.Faint
                )
                if (question.difficulty > 0) {
                    Spacer(Modifier.size(8.dp))
                    LevelStars(question.difficulty.coerceIn(0, 5))
                }
            }
            ChemText(
                subFormula(question.stem), color = Palette.TextMain,
                fontSize = MaterialTheme.typography.bodyLarge.fontSize,
                lineHeight = MaterialTheme.typography.bodyLarge.lineHeight
            )
            if (question.isChoice) {
                Column(Modifier.selectableGroup()) {
                    question.options.forEachIndexed { i, option ->
                        val isSelected = selected == i
                        val isCorrect = i == question.answerIndex
                        val bg = when {
                            !submitted -> Palette.Surface2
                            isCorrect -> Palette.Teal.copy(alpha = 0.18f)
                            isSelected -> Palette.Red.copy(alpha = 0.16f)
                            else -> Palette.Surface2
                        }
                        Surface(
                            color = bg,
                            shape = MaterialTheme.shapes.medium,
                            modifier = Modifier.fillMaxWidth().padding(vertical = 4.dp)
                        ) {
                            Row(
                                Modifier.fillMaxWidth().heightIn(min = 52.dp)
                                    .selectable(
                                        selected = isSelected,
                                        enabled = !submitted,
                                        role = Role.RadioButton
                                    ) { selected = i }
                                    .padding(horizontal = 8.dp, vertical = 6.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                RadioButton(
                                    selected = isSelected,
                                    onClick = { if (!submitted) selected = i },
                                    enabled = !submitted
                                )
                                Text(
                                    "${'A' + i}.",
                                    style = MaterialTheme.typography.bodyLarge,
                                    fontWeight = FontWeight.Bold,
                                    color = Palette.TextMain
                                )
                                Spacer(Modifier.size(8.dp))
                                ChemText(
                                    subFormula(option), color = Palette.TextMain,
                                    fontSize = MaterialTheme.typography.bodyLarge.fontSize,
                                    lineHeight = MaterialTheme.typography.bodyLarge.lineHeight,
                                    modifier = Modifier.weight(1f)
                                )
                                if (submitted && isCorrect) {
                                    Icon(
                                        Icons.Filled.CheckCircle,
                                        contentDescription = "正确选项",
                                        tint = Palette.Teal
                                    )
                                } else if (submitted && isSelected) {
                                    Icon(
                                        Icons.Filled.ErrorOutline,
                                        contentDescription = "你选的选项不正确",
                                        tint = Palette.Red
                                    )
                                }
                            }
                        }
                    }
                }
                if (!submitted) {
                    Button(
                        onClick = {
                            submitted = true
                            expanded = true
                            ProgressStore.recordAnswer(
                                question.id, selected == question.answerIndex
                            )
                        },
                        enabled = selected >= 0,
                        modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp)
                    ) {
                        Text(
                            if (selected >= 0) "提交答案" else "先选一个选项",
                            style = MaterialTheme.typography.titleMedium
                        )
                    }
                    Text(
                        "提交前可以改选；提交后才显示对错与解析。",
                        style = MaterialTheme.typography.bodySmall, color = Palette.Faint
                    )
                } else {
                    val right = selected == question.answerIndex
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(
                            if (right) Icons.Filled.CheckCircle
                            else Icons.Filled.ErrorOutline,
                            contentDescription = null,
                            tint = if (right) Palette.Teal else Palette.Red
                        )
                        Spacer(Modifier.size(8.dp))
                        Text(
                            if (right) "回答正确！"
                            else "回答错误，正确答案是 ${'A' + question.answerIndex}。",
                            style = MaterialTheme.typography.bodyLarge,
                            fontWeight = FontWeight.Bold,
                            color = if (right) Palette.Teal else Palette.Red,
                            modifier = Modifier.weight(1f)
                        )
                        OutlinedButton(
                            onClick = {
                                selected = -1
                                submitted = false
                                expanded = false
                            },
                            modifier = Modifier.heightIn(min = 48.dp)
                        ) { Text("再试一次") }
                    }
                }
            } else {
                OutlinedButton(
                    onClick = {
                        expanded = !expanded
                        if (expanded) ProgressStore.recordViewedSolution(question.id)
                    },
                    modifier = Modifier.heightIn(min = 48.dp)
                ) {
                    Text(if (expanded) "收起分步解答" else "查看分步解答")
                }
            }
            AnimatedVisibility(
                visible = expanded,
                enter = expandVertically() + fadeIn(),
                exit = shrinkVertically() + fadeOut()
            ) {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    question.steps.forEachIndexed { i, step ->
                        Row(verticalAlignment = Alignment.Top) {
                            Surface(
                                color = Palette.Teal,
                                shape = MaterialTheme.shapes.small
                            ) {
                                Text(
                                    "${i + 1}",
                                    style = MaterialTheme.typography.labelMedium,
                                    fontWeight = FontWeight.Bold,
                                    color = Palette.Surface,
                                    modifier = Modifier.padding(
                                        horizontal = 7.dp, vertical = 3.dp
                                    )
                                )
                            }
                            Spacer(Modifier.size(10.dp))
                            ChemText(
                                subFormula(step), color = Palette.TextMain,
                                fontSize = MaterialTheme.typography.bodyLarge.fontSize,
                                lineHeight = MaterialTheme.typography.bodyLarge.lineHeight,
                                modifier = Modifier.weight(1f)
                            )
                        }
                    }
                    if (question.answer.isNotBlank() && !question.isChoice) {
                        ChemText(
                            subFormula("答案：${question.answer}"),
                            color = Palette.Teal,
                            fontSize = MaterialTheme.typography.bodyLarge.fontSize,
                            fontWeight = FontWeight.Bold,
                            lineHeight = MaterialTheme.typography.bodyLarge.lineHeight
                        )
                    }
                    if (question.explanation.isNotBlank()) {
                        ChemText(
                            subFormula("解析：${question.explanation}"),
                            color = Palette.Muted,
                            fontSize = MaterialTheme.typography.bodyMedium.fontSize,
                            lineHeight = MaterialTheme.typography.bodyMedium.lineHeight
                        )
                    }
                }
            }
        }
    }
}

/** 详情页下方例题区（实验/物质/反应详情共用）。 */
@Composable
fun QuestionSection(keywords: List<String>, title: String = "例题精练") {
    val questions = remember(keywords, ChemData.questions.size) {
        matchedQuestions(keywords)
    }
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                title, style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold, color = Palette.TextMain,
                modifier = Modifier.weight(1f)
            )
            Text(
                "题库 ${allQuestions().size} 题",
                style = MaterialTheme.typography.bodySmall, color = Palette.Faint
            )
        }
        questions.forEachIndexed { i, q -> QuestionCard(q, i) }
    }
}

/** 题库入口页：全部例题可搜可筛。 */
@Composable
fun QuestionBankScreen() {
    var query by remember { mutableStateOf("") }
    var typeFilter by remember { mutableStateOf("全部") }
    val all = remember(ChemData.questions.size) { allQuestions() }
    val filtered = all.filter { q ->
        (typeFilter == "全部" || (typeFilter == "选择题") == q.isChoice) &&
            (query.isBlank() || q.stem.contains(query, true) ||
                (q.tags + q.substances + q.checkpoints)
                    .any { it.contains(query, true) })
    }
    Column(Modifier.fillMaxSize()) {
        ScreenHeader(
            "题库 · 例题精练",
            "共 ${all.size} 题（选择 ${all.count { it.isChoice }} · " +
                "解答 ${all.count { !it.isChoice }}）" +
                " · 已答 ${ProgressStore.attemptedCount} 题 · " +
                "答对 ${ProgressStore.correctCount} 题"
        )
        Box(Modifier.padding(horizontal = 20.dp)) {
            OutlinedTextField(
                value = query, onValueChange = { query = it },
                label = { Text("搜题干 / 物质 / 考点，如 氯气 / 平衡") },
                singleLine = true, modifier = Modifier.fillMaxWidth()
            )
        }
        Spacer(Modifier.height(10.dp))
        Row(
            Modifier.padding(horizontal = 20.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            listOf("全部", "选择题", "解答题").forEach { type ->
                FilterChip(
                    selected = typeFilter == type,
                    onClick = { typeFilter = type },
                    label = { Text(type) },
                    modifier = Modifier.heightIn(min = 40.dp)
                )
            }
        }
        Spacer(Modifier.height(10.dp))
        if (filtered.isEmpty()) {
            EmptyState("没有符合条件的题目")
        } else {
            LazyColumn(
                contentPadding = PaddingValues(horizontal = 20.dp, vertical = 4.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                itemsIndexed(filtered, key = { _, q -> q.id }) { i, q ->
                    QuestionCard(q, i)
                }
                item { Spacer(Modifier.height(32.dp)) }
            }
        }
    }
}
