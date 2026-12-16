package com.tifen.chem

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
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
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/**
 * 计算工具箱：摩尔质量 + 17 个专业计算工具的统一入口。
 * 每个工具带模式切换、例题一键填入、分步解答、单位与中文错误提示，结果可复制。
 */

enum class CalcFieldKind { DECIMAL, SIGNED, TEXT }

data class CalcFieldSpec(
    val id: String, val label: String, val unit: String = "",
    val placeholder: String = "", val kind: CalcFieldKind = CalcFieldKind.DECIMAL,
    val optional: Boolean = false
)

data class CalcExample(val label: String, val values: Map<String, String>)

data class CalcModeSpec(
    val name: String, val fields: List<CalcFieldSpec>, val examples: List<CalcExample>
)

data class CalcToolSpec(
    val id: String, val title: String, val subtitle: String, val icon: String,
    val group: String, val modes: List<CalcModeSpec>,
    val compute: (Int, Map<String, String>) -> CalcOutcome
)

private fun f(
    id: String, label: String, unit: String = "", placeholder: String = "",
    optional: Boolean = false
) = CalcFieldSpec(id, label, unit, placeholder, CalcFieldKind.DECIMAL, optional)

private fun fs(id: String, label: String, unit: String = "", placeholder: String = "",
               optional: Boolean = false) =
    CalcFieldSpec(id, label, unit, placeholder, CalcFieldKind.SIGNED, optional)

private fun ft(id: String, label: String, placeholder: String = "") =
    CalcFieldSpec(id, label, "", placeholder, CalcFieldKind.TEXT)

private fun ex(label: String, vararg pairs: Pair<String, String>) =
    CalcExample(label, mapOf(*pairs))

private fun mode(name: String, fields: List<CalcFieldSpec>, examples: List<CalcExample>) =
    CalcModeSpec(name, fields, examples)

private val TileColors = listOf(
    listOf(Color(0xFF0D9488), Color(0xFF2DD4BF)),
    listOf(Color(0xFF2563EB), Color(0xFF38BDF8)),
    listOf(Color(0xFF7C3AED), Color(0xFFC084FC)),
    listOf(Color(0xFFD97706), Color(0xFFFBBF24)),
    listOf(Color(0xFFDB2777), Color(0xFFF472B6)),
    listOf(Color(0xFF16A34A), Color(0xFF4ADE80))
)

@Composable
fun CalculatorScreen() {
    var query by remember { mutableStateOf("") }
    var selected by remember { mutableStateOf<CalcToolSpec?>(null) }
    var showMolar by remember { mutableStateOf(false) }
    BackHandler(enabled = selected != null || showMolar) {
        selected = null
        showMolar = false
    }
    val tools = remember { CalcToolCatalog.all() }
    val groups = remember(tools) { tools.map { it.group }.distinct() }

    when {
        showMolar -> MolarCalculatorScreen()
        selected != null -> CalcToolScreen(selected!!)
        else -> LazyColumn(
            Modifier.fillMaxSize(),
            contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            item {
                Box(
                    Modifier.fillMaxWidth().clip(RoundedCornerShape(28.dp))
                        .background(Palette.HeroGradient).padding(22.dp)
                ) {
                    Column {
                        Text("辅导老师与学生专业工具", color = Color.White.copy(alpha = 0.85f),
                            fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
                        Spacer(Modifier.height(4.dp))
                        Text("18 个计算工具\n带步骤、带单位、带易错提醒", color = Color.White,
                            fontSize = 24.sp, fontWeight = FontWeight.ExtraBold, lineHeight = 32.sp)
                        Spacer(Modifier.height(12.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            listOf("方程式配平", "pH · 滴定 · 平衡", "晶胞 · 电化学").forEach { chip ->
                                Box(
                                    Modifier.clip(CircleShape)
                                        .background(Color.White.copy(alpha = 0.22f))
                                        .padding(horizontal = 10.dp, vertical = 6.dp)
                                ) {
                                    Text(chip, color = Color.White, fontSize = 12.sp,
                                        fontWeight = FontWeight.Bold)
                                }
                            }
                        }
                    }
                }
            }
            item {
                CapsuleSearch(query, { query = it }, "搜工具：配平、pH、滴定、晶胞…")
            }
            if (query.isEmpty() || "摩尔质量".contains(query) || "相对分子质量".contains(query)) {
                item { SectionTitle("基础") }
                item {
                    ToolRow("摩尔质量计算", "化学式 → 摩尔质量与元素质量分数", "⚖️", 3) {
                        showMolar = true
                    }
                }
            }
            var anyVisible = false
            for ((groupIndex, group) in groups.withIndex()) {
                val itemsInGroup = tools.filter {
                    it.group == group && (query.isEmpty() ||
                        it.title.contains(query) || it.subtitle.contains(query))
                }
                if (itemsInGroup.isNotEmpty()) {
                    anyVisible = true
                    item { SectionTitle(group) }
                    itemsIndexed(itemsInGroup, key = { _, tool -> tool.id }) { index, tool ->
                        ToolRow(tool.title, tool.subtitle, tool.icon, index + groupIndex) {
                            selected = tool
                        }
                    }
                }
            }
            if (!anyVisible && query.isNotEmpty() &&
                !"摩尔质量".contains(query) && !"相对分子质量".contains(query)
            ) {
                item { EmptyState("没找到这个工具，换个关键词试试，如「配平」「pH」「稀释」「滴定」。") }
            }
            item {
                Text(
                    "每个工具都带分步解答：先看例题怎么填，再换成自己的数据。结果与步骤可一键复制，方便记笔记或发给老师检查。",
                    color = Palette.Faint, fontSize = 12.sp, lineHeight = 18.sp
                )
            }
            item { Spacer(Modifier.height(32.dp)) }
        }
    }
}

@Composable
private fun ToolRow(
    title: String, subtitle: String, icon: String, index: Int, onClick: () -> Unit
) {
    PressableCard(onClick = onClick, corner = 20, contentPadding = PaddingValues(14.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(
                Modifier.size(50.dp).clip(RoundedCornerShape(15.dp))
                    .background(Brush.linearGradient(TileColors[((index % 6) + 6) % 6])),
                contentAlignment = Alignment.Center
            ) {
                Text(icon, fontSize = 22.sp)
            }
            Spacer(Modifier.size(14.dp))
            Column(Modifier.weight(1f)) {
                Text(title, color = Palette.TextMain, fontSize = 16.sp, fontWeight = FontWeight.Bold)
                Spacer(Modifier.height(3.dp))
                Text(subtitle, color = Palette.Muted, fontSize = 13.sp, lineHeight = 18.sp)
            }
            Text("›", color = Palette.Faint, fontSize = 22.sp, fontWeight = FontWeight.Bold)
        }
    }
}

@Composable
private fun CalcToolScreen(spec: CalcToolSpec) {
    var modeIndex by remember(spec.id) { mutableStateOf(0) }
    var values by remember(spec.id) { mutableStateOf<Map<String, String>>(emptyMap()) }
    var outcome by remember(spec.id) { mutableStateOf<CalcOutcome?>(null) }
    var errorMessage by remember(spec.id) { mutableStateOf<String?>(null) }
    var copied by remember(spec.id) { mutableStateOf(false) }
    val clipboard = LocalClipboardManager.current
    val currentMode = spec.modes[modeIndex]

    fun calculate(mode: Int, vals: Map<String, String>) {
        try {
            outcome = spec.compute(mode, vals)
            errorMessage = null
        } catch (e: CalcFailure) {
            outcome = null
            errorMessage = e.message
        } catch (e: Exception) {
            outcome = null
            errorMessage = "这组数据算不下去，检查一下数值和单位再试。"
        }
    }

    fun applyExample(mode: Int, example: CalcExample?) {
        val vals = example?.values ?: emptyMap()
        values = vals
        copied = false
        calculate(mode, vals)
    }

    LaunchedEffect(spec.id) {
        applyExample(0, spec.modes[0].examples.firstOrNull())
    }

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        item { ScreenHeader(spec.title, spec.subtitle) }
        if (spec.modes.size > 1) {
            item {
                LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    itemsIndexed(spec.modes) { index, modeSpec ->
                        val isSel = index == modeIndex
                        val interaction = remember { MutableInteractionSource() }
                        Box(
                            Modifier.pressScale(interaction).clip(CircleShape)
                                .background(
                                    if (isSel) Palette.HeroGradient
                                    else Brush.linearGradient(listOf(Palette.Surface2, Palette.Surface2))
                                )
                                .clickable(interactionSource = interaction, indication = null) {
                                    modeIndex = index
                                    applyExample(index, spec.modes[index].examples.firstOrNull())
                                }
                                .padding(horizontal = 16.dp, vertical = 10.dp)
                        ) {
                            Text(
                                modeSpec.name,
                                color = if (isSel) Color(0xFF04211D) else Palette.Muted,
                                fontSize = 14.sp,
                                fontWeight = if (isSel) FontWeight.Bold else FontWeight.Normal
                            )
                        }
                    }
                }
            }
        }
        if (currentMode.examples.isNotEmpty()) {
            item {
                Column {
                    Text("例题一键填入", color = Palette.Muted, fontSize = 13.sp,
                        fontWeight = FontWeight.SemiBold)
                    Spacer(Modifier.height(8.dp))
                    LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        items(currentMode.examples) { example ->
                            val interaction = remember { MutableInteractionSource() }
                            Box(
                                Modifier.pressScale(interaction).clip(CircleShape)
                                    .background(Palette.Teal.copy(alpha = 0.14f))
                                    .clickable(interactionSource = interaction, indication = null) {
                                        applyExample(modeIndex, example)
                                    }
                                    .padding(horizontal = 14.dp, vertical = 10.dp)
                            ) {
                                Text(example.label, color = Palette.Mint, fontSize = 14.sp,
                                    fontWeight = FontWeight.SemiBold)
                            }
                        }
                    }
                }
            }
        }
        item {
            PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
                    Text("${spec.icon} ${currentMode.name}", color = Palette.Mint,
                        fontSize = 16.sp, fontWeight = FontWeight.Bold)
                    currentMode.fields.forEach { field ->
                        Column {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Text(field.label, color = Palette.TextMain, fontSize = 14.sp,
                                    fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f))
                                if (field.optional) TagChip("可空", Palette.Amber)
                                if (field.unit.isNotEmpty()) {
                                    Spacer(Modifier.size(6.dp))
                                    Text(field.unit, color = Palette.Faint, fontSize = 12.sp)
                                }
                            }
                            Spacer(Modifier.height(6.dp))
                            Row(
                                Modifier.fillMaxWidth().clip(CircleShape)
                                    .background(Palette.Surface2)
                                    .padding(horizontal = 16.dp, vertical = 4.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Box(Modifier.weight(1f).padding(vertical = 12.dp)) {
                                    val value = values[field.id] ?: ""
                                    if (value.isEmpty()) {
                                        Text(field.placeholder, color = Palette.Faint, fontSize = 15.sp)
                                    }
                                    BasicTextField(
                                        value = value,
                                        onValueChange = {
                                            values = values + (field.id to it)
                                            copied = false
                                        },
                                        singleLine = true,
                                        textStyle = TextStyle(
                                            color = Palette.TextMain,
                                            fontSize = if (field.kind == CalcFieldKind.TEXT) 16.sp else 18.sp,
                                            fontWeight = FontWeight.Bold
                                        ),
                                        cursorBrush = SolidColor(Palette.Teal),
                                        keyboardOptions = KeyboardOptions(
                                            keyboardType = when (field.kind) {
                                                CalcFieldKind.DECIMAL -> KeyboardType.Ascii
                                                CalcFieldKind.SIGNED -> KeyboardType.Ascii
                                                CalcFieldKind.TEXT -> KeyboardType.Text
                                            }
                                        ),
                                        modifier = Modifier.fillMaxWidth()
                                    )
                                }
                                if ((values[field.id] ?: "").isNotEmpty()) {
                                    Text(
                                        "✕", color = Palette.Faint, fontSize = 16.sp,
                                        modifier = Modifier.clip(CircleShape)
                                            .clickable { values = values + (field.id to "") }
                                            .padding(10.dp)
                                    )
                                }
                            }
                        }
                    }
                    Text("数字可用科学计数，如 1.8e-5 或 1.8×10⁻⁵；留空的项按工具说明处理。",
                        color = Palette.Faint, fontSize = 12.sp)
                }
            }
        }
        item {
            val interaction = remember { MutableInteractionSource() }
            Box(
                Modifier.fillMaxWidth().pressScale(interaction).clip(CircleShape)
                    .background(Palette.HeroGradient)
                    .clickable(interactionSource = interaction, indication = null) {
                        copied = false
                        calculate(modeIndex, values)
                    }
                    .padding(vertical = 16.dp),
                contentAlignment = Alignment.Center
            ) {
                Text("= 计算", color = Color.White, fontSize = 17.sp, fontWeight = FontWeight.Bold)
            }
        }
        errorMessage?.let { message ->
            item {
                Box(
                    Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp))
                        .background(Palette.Red.copy(alpha = 0.14f)).padding(16.dp)
                ) {
                    Text("⚠ $message", color = Palette.Red, fontSize = 15.sp, lineHeight = 22.sp)
                }
            }
        }
        outcome?.let { result ->
            item {
                PressableCard(onClick = {}, corner = 26, brush = Palette.HeroGradient,
                    contentPadding = PaddingValues(22.dp)) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally,
                        modifier = Modifier.fillMaxWidth()) {
                        ChemText(result.headline, color = Color.White,
                            fontSize = 24.sp, fontWeight = FontWeight.ExtraBold, lineHeight = 32.sp)
                        Spacer(Modifier.height(6.dp))
                        ChemText(result.subheadline,
                            color = Color.White.copy(alpha = 0.88f), fontSize = 14.sp, lineHeight = 20.sp)
                    }
                }
            }
            item {
                PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                        Text("分步解答", color = Palette.Mint, fontSize = 16.sp,
                            fontWeight = FontWeight.Bold)
                        result.steps.forEachIndexed { index, step ->
                            Row {
                                Box(
                                    Modifier.size(22.dp).clip(CircleShape)
                                        .background(Palette.HeroGradient),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text("${index + 1}", color = Color.White, fontSize = 12.sp,
                                        fontWeight = FontWeight.Bold)
                                }
                                Spacer(Modifier.size(10.dp))
                                ChemText(step, color = Palette.TextMain,
                                    fontSize = 15.sp, lineHeight = 22.sp)
                            }
                        }
                    }
                }
            }
            if (result.warnings.isNotEmpty()) {
                item {
                    PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            Text("💡 易错提醒", color = Palette.Amber, fontSize = 16.sp,
                                fontWeight = FontWeight.Bold)
                            result.warnings.forEach { warning ->
                                ChemText("• $warning", color = Palette.TextMain,
                                    fontSize = 14.sp, lineHeight = 21.sp)
                            }
                        }
                    }
                }
            }
            item {
                val interaction = remember { MutableInteractionSource() }
                Box(
                    Modifier.fillMaxWidth().pressScale(interaction).clip(CircleShape)
                        .background(Palette.Teal.copy(alpha = 0.14f))
                        .clickable(interactionSource = interaction, indication = null) {
                            val text = (listOf(result.headline, result.subheadline, "分步解答：") +
                                result.steps.mapIndexed { i, s -> "${i + 1}. $s" } +
                                result.warnings.map { "提醒：$it" }).joinToString("\n")
                            clipboard.setText(AnnotatedString(text))
                            copied = true
                        }
                        .padding(vertical = 14.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Text(if (copied) "✓ 已复制" else "复制结果与步骤", color = Palette.Mint,
                        fontSize = 15.sp, fontWeight = FontWeight.Bold)
                }
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}

// MARK: 工具目录（17 个 + 摩尔质量 = 18），与 iOS 端目录同数据

object CalcToolCatalog {
    fun all(): List<CalcToolSpec> {
        val known = ChemData.elementMasses().keys
        val masses = ChemData.elementMasses()
        return listOf(
            CalcToolSpec(
                id = "balance", title = "方程式配平器",
                subtitle = "输入未配平方程式自动配平；离子方程式查原子与电荷守恒",
                icon = "⇌", group = "方程式与反应",
                modes = listOf(
                    CalcModeSpec(name = "配平",
                                 fields = listOf(ft("eq", "化学方程式", "如 Fe + O2 = Fe3O4")),
                                 examples = listOf(
                                    CalcExample(label = "Fe + O2", values = mapOf("eq" to "Fe + O2 = Fe3O4")),
                                    CalcExample(label = "KMnO4 + HCl", values = mapOf("eq" to "KMnO4 + HCl = KCl + MnCl2 + H2O + Cl2")),
                                    CalcExample(label = "乙醇燃烧", values = mapOf("eq" to "C2H5OH + O2 = CO2 + H2O")),
                                    CalcExample(label = "Cu + 浓HNO3", values = mapOf("eq" to "Cu + HNO3 = Cu(NO3)2 + NO2 + H2O")),
                                 )),
                    CalcModeSpec(name = "离子方程式检查",
                                 fields = listOf(ft("eq", "离子方程式（+ 两边加空格）", "如 Ba2+ + SO4^2- = BaSO4")),
                                 examples = listOf(
                                    CalcExample(label = "BaSO4 沉淀", values = mapOf("eq" to "Ba2+ + SO4^2- = BaSO4")),
                                    CalcExample(label = "碳酸盐 + 酸", values = mapOf("eq" to "2H+ + CO3^2- = H2O + CO2")),
                                    CalcExample(label = "故意写错看看", values = mapOf("eq" to "H+ + CO3^2- = H2O + CO2")),
                                    CalcExample(label = "Fe 置换 Cu", values = mapOf("eq" to "Fe + Cu2+ = Fe2+ + Cu")),
                                 )),
                ),
                compute = { mode, v -> ChemCalc.balance(v["eq"] ?: "", mode == 1, known) }),
            CalcToolSpec(
                id = "redox", title = "氧化还原电子转移",
                subtitle = "化合价升降、转移电子数、氧化剂/还原剂系数比",
                icon = "↕️", group = "方程式与反应",
                modes = listOf(
                    CalcModeSpec(name = "化合价变化",
                                 fields = listOf(fs("before", "反应前化合价", "", "+7"),
                                          fs("after", "反应后化合价", "", "+2"),
                                          f("count", "变价原子个数（按方程式）", "个", "2")),
                                 examples = listOf(
                                    CalcExample(label = "KMnO4 中 Mn", values = mapOf("before" to "7", "after" to "2", "count" to "2")),
                                    CalcExample(label = "Fe2+ → Fe3+", values = mapOf("before" to "2", "after" to "3", "count" to "1")),
                                 )),
                    CalcModeSpec(name = "电子总数",
                                 fields = listOf(f("n", "物质的物质的量", "mol", "0.1"),
                                          f("per", "每摩尔物质转移电子数", "mol", "2")),
                                 examples = listOf(
                                    CalcExample(label = "0.1 mol Cl2", values = mapOf("n" to "0.1", "per" to "2")),
                                    CalcExample(label = "1 mol Na", values = mapOf("n" to "1", "per" to "1")),
                                 )),
                    CalcModeSpec(name = "系数比",
                                 fields = listOf(f("gain", "氧化剂每分子得电子数", "个", "5"),
                                          f("lose", "还原剂每分子失电子数", "个", "2")),
                                 examples = listOf(
                                    CalcExample(label = "KMnO4 与草酸", values = mapOf("gain" to "5", "lose" to "2")),
                                    CalcExample(label = "Cl2 与 Fe2+", values = mapOf("gain" to "2", "lose" to "1")),
                                 )),
                ),
                compute = { mode, v -> ChemCalc.redox(mode, v) }),
            CalcToolSpec(
                id = "amount", title = "物质的量综合换算",
                subtitle = "m、n、N、cV 互算与微粒个数，留空一项自动求",
                icon = "⚖️", group = "方程式与反应",
                modes = listOf(
                    CalcModeSpec(name = "m ↔ n",
                                 fields = listOf(f("molar", "摩尔质量 M", "g·mol⁻¹", "58.5"),
                                          f("m", "质量 m", "g", "5.85", optional = true),
                                          f("n", "物质的量 n", "mol", "", optional = true)),
                                 examples = listOf(
                                    CalcExample(label = "5.85 g NaCl", values = mapOf("molar" to "58.5", "m" to "5.85")),
                                    CalcExample(label = "0.5 mol H2O", values = mapOf("molar" to "18", "n" to "0.5")),
                                 )),
                    CalcModeSpec(name = "N ↔ n",
                                 fields = listOf(f("count", "微粒个数 N", "个", "3.01e23", optional = true),
                                          f("n", "物质的量 n", "mol", "", optional = true)),
                                 examples = listOf(
                                    CalcExample(label = "3.01×10²³ 个", values = mapOf("count" to "3.01e23")),
                                    CalcExample(label = "2 mol", values = mapOf("n" to "2")),
                                 )),
                    CalcModeSpec(name = "c·V ↔ n",
                                 fields = listOf(f("c", "浓度 c", "mol·L⁻¹", "0.1", optional = true),
                                          f("vol", "溶液体积 V", "mL", "250", optional = true),
                                          f("n", "溶质的物质的量 n", "mol", "", optional = true)),
                                 examples = listOf(
                                    CalcExample(label = "250 mL 0.1 mol·L⁻¹", values = mapOf("c" to "0.1", "vol" to "250")),
                                 )),
                    CalcModeSpec(name = "微粒个数",
                                 fields = listOf(f("n", "物质的物质的量", "mol", "1"),
                                          f("per", "每分子所含微粒数", "个", "10")),
                                 examples = listOf(
                                    CalcExample(label = "1 mol H2O 的电子", values = mapOf("n" to "1", "per" to "10")),
                                    CalcExample(label = "0.5 mol CH4 的 H", values = mapOf("n" to "0.5", "per" to "4")),
                                 )),
                ),
                compute = { mode, v -> ChemCalc.amount(mode, v) }),
            CalcToolSpec(
                id = "empirical", title = "最简式 / 分子式推断",
                subtitle = "由元素质量分数推最简式，给 Mr 再推分子式",
                icon = "🔎", group = "方程式与反应",
                modes = listOf(
                    CalcModeSpec(name = "质量分数推断",
                                 fields = listOf(ft("input", "元素质量分数", "C 40.0, H 6.7, O 53.3"),
                                          f("molar", "相对分子质量 Mr", "", "60", optional = true)),
                                 examples = listOf(
                                    CalcExample(label = "醋酸", values = mapOf("input" to "C 40.0, H 6.7, O 53.3", "molar" to "60")),
                                    CalcExample(label = "葡萄糖", values = mapOf("input" to "C 40.0, H 6.7, O 53.3", "molar" to "180")),
                                    CalcExample(label = "只求最简式", values = mapOf("input" to "C 85.7, H 14.3")),
                                 )),
                ),
                compute = { _, v -> ChemCalc.empirical(v["input"] ?: "", v["molar"] ?: "", masses) }),
            CalcToolSpec(
                id = "yield", title = "产率与纯度",
                subtitle = "产率、由产物反推纯度、理论产量",
                icon = "%", group = "方程式与反应",
                modes = listOf(
                    CalcModeSpec(name = "产率",
                                 fields = listOf(f("actual", "实际产量", "g", "8"),
                                          f("theoretical", "理论产量", "g", "10")),
                                 examples = listOf(CalcExample(label = "8 g / 10 g",
                                                        values = mapOf("actual" to "8", "theoretical" to "10")))),
                    CalcModeSpec(name = "由产物求纯度",
                                 fields = listOf(f("sample", "样品质量", "g", "10"),
                                          f("product", "产物质量", "g", "4.48"),
                                          f("mana", "待测物摩尔质量", "g·mol⁻¹", "100"),
                                          f("mprod", "产物摩尔质量", "g·mol⁻¹", "56"),
                                          f("nuana", "待测物计量数", "", "1"),
                                          f("nuprod", "产物计量数", "", "1")),
                                 examples = listOf(CalcExample(label = "石灰石纯度",
                                                        values = mapOf("sample" to "10", "product" to "4.48", "mana" to "100",
                                                                 "mprod" to "56", "nuana" to "1", "nuprod" to "1")))),
                    CalcModeSpec(name = "理论产量",
                                 fields = listOf(f("nreact", "限制反应物的物质的量", "mol", "0.1"),
                                          f("nureact", "反应物计量数", "", "1"),
                                          f("nuprod", "产物计量数", "", "1"),
                                          f("mprod", "产物摩尔质量", "g·mol⁻¹", "56")),
                                 examples = listOf(CalcExample(label = "CaCO3 → CaO",
                                                        values = mapOf("nreact" to "0.1", "nureact" to "1",
                                                                 "nuprod" to "1", "mprod" to "56")))),
                ),
                compute = { mode, v -> ChemCalc.yieldCalc(mode, v) }),
            CalcToolSpec(
                id = "ph", title = "pH 计算器",
                subtitle = "强酸/强碱、弱酸/弱碱、已知 pH、酸碱混合",
                icon = "💧", group = "溶液与平衡",
                modes = listOf(
                    CalcModeSpec(name = "强酸",
                                 fields = listOf(f("c", "酸的浓度", "mol·L⁻¹", "0.01"),
                                          f("n", "每分子电离出的 H+ 个数", "个", "1")),
                                 examples = listOf(
                                    CalcExample(label = "0.01 mol·L⁻¹ HCl", values = mapOf("c" to "0.01", "n" to "1")),
                                    CalcExample(label = "0.005 mol·L⁻¹ H2SO4", values = mapOf("c" to "0.005", "n" to "2")),
                                    CalcExample(label = "极稀盐酸", values = mapOf("c" to "1e-8", "n" to "1")),
                                 )),
                    CalcModeSpec(name = "强碱",
                                 fields = listOf(f("c", "碱的浓度", "mol·L⁻¹", "0.01"),
                                          f("n", "每分子电离出的 OH- 个数", "个", "1")),
                                 examples = listOf(
                                    CalcExample(label = "0.01 mol·L⁻¹ NaOH", values = mapOf("c" to "0.01", "n" to "1")),
                                    CalcExample(label = "0.005 mol·L⁻¹ Ca(OH)2", values = mapOf("c" to "0.005", "n" to "2")),
                                 )),
                    CalcModeSpec(name = "弱酸",
                                 fields = listOf(f("c", "弱酸浓度", "mol·L⁻¹", "0.1"),
                                          f("k", "电离常数 Ka", "", "1.8e-5")),
                                 examples = listOf(
                                    CalcExample(label = "0.1 mol·L⁻¹ 醋酸", values = mapOf("c" to "0.1", "k" to "1.8e-5")),
                                    CalcExample(label = "0.1 mol·L⁻¹ HF", values = mapOf("c" to "0.1", "k" to "6.8e-4")),
                                 )),
                    CalcModeSpec(name = "弱碱",
                                 fields = listOf(f("c", "弱碱浓度", "mol·L⁻¹", "0.1"),
                                          f("k", "电离常数 Kb", "", "1.8e-5")),
                                 examples = listOf(
                                    CalcExample(label = "0.1 mol·L⁻¹ 氨水", values = mapOf("c" to "0.1", "k" to "1.8e-5")),
                                 )),
                    CalcModeSpec(name = "已知 pH",
                                 fields = listOf(fs("ph", "pH", "", "3")),
                                 examples = listOf(
                                    CalcExample(label = "pH = 3", values = mapOf("ph" to "3")),
                                    CalcExample(label = "pH = 11", values = mapOf("ph" to "11")),
                                 )),
                    CalcModeSpec(name = "酸碱混合",
                                 fields = listOf(f("ca", "强酸浓度", "mol·L⁻¹", "0.1"),
                                          f("va", "强酸体积", "mL", "20"),
                                          f("cb", "强碱浓度", "mol·L⁻¹", "0.1"),
                                          f("vb", "强碱体积", "mL", "10")),
                                 examples = listOf(
                                    CalcExample(label = "酸过量", values = mapOf("ca" to "0.1", "va" to "20", "cb" to "0.1", "vb" to "10")),
                                    CalcExample(label = "恰好中和", values = mapOf("ca" to "0.1", "va" to "20", "cb" to "0.1", "vb" to "20")),
                                 )),
                ),
                compute = { mode, v -> ChemCalc.ph(mode, v) }),
            CalcToolSpec(
                id = "concentration", title = "浓度 / 稀释计算器",
                subtitle = "c=n/V、稀释定律、质量分数换算、配制称量",
                icon = "🧪", group = "溶液与平衡",
                modes = listOf(
                    CalcModeSpec(name = "c = n/V",
                                 fields = listOf(f("n", "溶质的物质的量 n", "mol", "0.5"),
                                          f("vol", "溶液体积 V", "L", "0.25")),
                                 examples = listOf(CalcExample(label = "0.5 mol / 0.25 L",
                                                        values = mapOf("n" to "0.5", "vol" to "0.25")))),
                    CalcModeSpec(name = "稀释（留一空）",
                                 fields = listOf(f("c1", "稀释前浓度 c1", "mol·L⁻¹", "18.4", optional = true),
                                          f("v1", "稀释前体积 V1", "mL", "10", optional = true),
                                          f("c2", "稀释后浓度 c2", "mol·L⁻¹", "0.92", optional = true),
                                          f("v2", "稀释后体积 V2", "mL", "", optional = true)),
                                 examples = listOf(
                                    CalcExample(label = "浓硫酸稀释", values = mapOf("c1" to "18.4", "v1" to "10", "c2" to "0.92")),
                                    CalcExample(label = "求稀释后浓度", values = mapOf("c1" to "1", "v1" to "10", "v2" to "100")),
                                 )),
                    CalcModeSpec(name = "质量分数 → c",
                                 fields = listOf(f("w", "溶质质量分数 w", "%", "98"),
                                          f("rho", "溶液密度 ρ", "g·mL⁻¹", "1.84"),
                                          f("m", "溶质摩尔质量 M", "g·mol⁻¹", "98")),
                                 examples = listOf(CalcExample(label = "98% 浓硫酸",
                                                        values = mapOf("w" to "98", "rho" to "1.84", "m" to "98")))),
                    CalcModeSpec(name = "配制称量",
                                 fields = listOf(f("c", "目标浓度 c", "mol·L⁻¹", "0.1"),
                                          f("vol", "溶液体积 V", "mL", "250"),
                                          f("m", "溶质摩尔质量 M", "g·mol⁻¹", "58.5")),
                                 examples = listOf(
                                    CalcExample(label = "250 mL NaCl", values = mapOf("c" to "0.1", "vol" to "250", "m" to "58.5")),
                                    CalcExample(label = "胆矾配液", values = mapOf("c" to "0.1", "vol" to "500", "m" to "250")),
                                 )),
                ),
                compute = { mode, v -> ChemCalc.concentration(mode, v) }),
            CalcToolSpec(
                id = "equilibrium", title = "平衡常数 / 转化率",
                subtitle = "由平衡浓度算 K、转化率、Q 与 K、三段式",
                icon = "⚖️", group = "溶液与平衡",
                modes = listOf(
                    CalcModeSpec(name = "算 K",
                                 fields = listOf(f("a", "A 的系数 a", "", "1"), f("b", "B 的系数 b", "", "3"),
                                          f("c", "C 的系数 c", "", "2"), f("d", "D 的系数 d", "", "0"),
                                          f("ca", "A 平衡浓度", "mol·L⁻¹", "0.5"),
                                          f("cb", "B 平衡浓度", "mol·L⁻¹", "1.5"),
                                          f("cc", "C 平衡浓度", "mol·L⁻¹", "1"),
                                          f("cd", "D 平衡浓度", "mol·L⁻¹", "", optional = true)),
                                 examples = listOf(CalcExample(label = "合成氨",
                                                        values = mapOf("a" to "1", "b" to "3", "c" to "2", "d" to "0",
                                                                 "ca" to "0.5", "cb" to "1.5", "cc" to "1")))),
                    CalcModeSpec(name = "转化率",
                                 fields = listOf(f("n0", "起始量", "mol", "2"),
                                          f("neq", "平衡时剩余量", "mol", "0.5")),
                                 examples = listOf(CalcExample(label = "2 mol → 0.5 mol",
                                                        values = mapOf("n0" to "2", "neq" to "0.5")))),
                    CalcModeSpec(name = "Q 与 K",
                                 fields = listOf(f("q", "浓度商 Q", "", "0.1"),
                                          f("k", "平衡常数 K", "", "4")),
                                 examples = listOf(
                                    CalcExample(label = "Q < K", values = mapOf("q" to "0.1", "k" to "4")),
                                    CalcExample(label = "Q > K", values = mapOf("q" to "10", "k" to "4")),
                                 )),
                    CalcModeSpec(name = "三段式",
                                 fields = listOf(f("a", "A 的系数 a", "", "1"), f("b", "B 的系数 b", "", "3"),
                                          f("c", "C 的系数 c", "", "2"), f("d", "D 的系数 d", "", "0"),
                                          f("ca0", "A 起始浓度", "mol·L⁻¹", "1"),
                                          f("cb0", "B 起始浓度", "mol·L⁻¹", "3"),
                                          f("cc0", "C 起始浓度", "mol·L⁻¹", "0"),
                                          f("cd0", "D 起始浓度", "mol·L⁻¹", "0"),
                                          f("x", "A 消耗的浓度 x", "mol·L⁻¹", "0.4")),
                                 examples = listOf(CalcExample(label = "合成氨三段式",
                                                        values = mapOf("a" to "1", "b" to "3", "c" to "2", "d" to "0",
                                                                 "ca0" to "1", "cb0" to "3", "cc0" to "0",
                                                                 "cd0" to "0", "x" to "0.4")))),
                ),
                compute = { mode, v -> ChemCalc.equilibrium(mode, v) }),
            CalcToolSpec(
                id = "solubility", title = "溶解度 / 沉淀计算",
                subtitle = "Ksp 与溶解度互算、Qc 判断沉淀生成",
                icon = "🌧️", group = "溶液与平衡",
                modes = listOf(
                    CalcModeSpec(name = "Ksp → s",
                                 fields = listOf(f("ksp", "溶度积 Ksp", "", "1.8e-10"),
                                          f("m", "阳离子个数 m", "个", "1"),
                                          f("n", "阴离子个数 n", "个", "1"),
                                          f("molar", "摩尔质量 M", "g·mol⁻¹", "143.5", optional = true)),
                                 examples = listOf(
                                    CalcExample(label = "AgCl", values = mapOf("ksp" to "1.8e-10", "m" to "1", "n" to "1", "molar" to "143.5")),
                                    CalcExample(label = "Mg(OH)2", values = mapOf("ksp" to "5.6e-12", "m" to "1", "n" to "2", "molar" to "58")),
                                 )),
                    CalcModeSpec(name = "s → Ksp",
                                 fields = listOf(f("s", "溶解度 s", "mol·L⁻¹", "1.3e-5"),
                                          f("m", "阳离子个数 m", "个", "1"),
                                          f("n", "阴离子个数 n", "个", "1")),
                                 examples = listOf(CalcExample(label = "AgCl",
                                                        values = mapOf("s" to "1.3e-5", "m" to "1", "n" to "1")))),
                    CalcModeSpec(name = "沉淀判断",
                                 fields = listOf(f("ksp", "溶度积 Ksp", "", "1.8e-10"),
                                          f("m", "阳离子个数 m", "个", "1"),
                                          f("n", "阴离子个数 n", "个", "1"),
                                          f("ccat", "阳离子浓度", "mol·L⁻¹", "0.001"),
                                          f("can", "阴离子浓度", "mol·L⁻¹", "0.001")),
                                 examples = listOf(
                                    CalcExample(label = "有沉淀", values = mapOf("ksp" to "1.8e-10", "m" to "1", "n" to "1",
                                                                        "ccat" to "0.001", "can" to "0.001")),
                                    CalcExample(label = "无沉淀", values = mapOf("ksp" to "1.8e-10", "m" to "1", "n" to "1",
                                                                        "ccat" to "1e-6", "can" to "1e-6")),
                                 )),
                ),
                compute = { mode, v -> ChemCalc.solubility(mode, v) }),
            CalcToolSpec(
                id = "titration", title = "滴定计算",
                subtitle = "求待测浓度、标准液体积、样品含量/纯度",
                icon = "🧫", group = "溶液与平衡",
                modes = listOf(
                    CalcModeSpec(name = "求待测浓度",
                                 fields = listOf(f("cstd", "标准液浓度", "mol·L⁻¹", "0.1"),
                                          f("vstd", "标准液体积", "mL", "20"),
                                          f("vana", "待测液体积", "mL", "25"),
                                          f("nustd", "标准液的计量数", "", "1"),
                                          f("nuana", "待测物的计量数", "", "1")),
                                 examples = listOf(
                                    CalcExample(label = "HCl 滴定 NaOH", values = mapOf("cstd" to "0.1", "vstd" to "20",
                                                                               "vana" to "25", "nustd" to "1", "nuana" to "1")),
                                    CalcExample(label = "H2SO4 滴定 NaOH", values = mapOf("cstd" to "0.1", "vstd" to "20",
                                                                                 "vana" to "25", "nustd" to "1", "nuana" to "2")),
                                 )),
                    CalcModeSpec(name = "求标准液体积",
                                 fields = listOf(f("cstd", "标准液浓度", "mol·L⁻¹", "0.1"),
                                          f("cana", "待测液浓度", "mol·L⁻¹", "0.08"),
                                          f("vana", "待测液体积", "mL", "25"),
                                          f("nustd", "标准液的计量数", "", "1"),
                                          f("nuana", "待测物的计量数", "", "1")),
                                 examples = listOf(CalcExample(label = "预估终点",
                                                        values = mapOf("cstd" to "0.1", "cana" to "0.08", "vana" to "25",
                                                                 "nustd" to "1", "nuana" to "1")))),
                    CalcModeSpec(name = "含量 / 纯度",
                                 fields = listOf(f("cstd", "标准液浓度", "mol·L⁻¹", "0.1"),
                                          f("vstd", "标准液体积", "mL", "20"),
                                          f("molar", "待测物摩尔质量 M", "g·mol⁻¹", "106"),
                                          f("sample", "样品质量", "g", "0.15"),
                                          f("nustd", "标准液的计量数", "", "2"),
                                          f("nuana", "待测物的计量数", "", "1")),
                                 examples = listOf(CalcExample(label = "纯碱含量",
                                                        values = mapOf("cstd" to "0.1", "vstd" to "20", "molar" to "106",
                                                                 "sample" to "0.15", "nustd" to "2", "nuana" to "1")))),
                ),
                compute = { mode, v -> ChemCalc.titration(mode, v) }),
            CalcToolSpec(
                id = "buffer", title = "缓冲溶液 pH",
                subtitle = "Henderson-Hasselbalch 公式，弱酸与共轭碱体系",
                icon = "🛡️", group = "溶液与平衡",
                modes = listOf(
                    CalcModeSpec(name = "已知 pKa",
                                 fields = listOf(f("pka", "pKa", "", "4.76"),
                                          f("csalt", "共轭碱（盐）浓度", "mol·L⁻¹", "0.1"),
                                          f("cacid", "弱酸浓度", "mol·L⁻¹", "0.1")),
                                 examples = listOf(CalcExample(label = "醋酸-醋酸钠",
                                                        values = mapOf("pka" to "4.76", "csalt" to "0.1", "cacid" to "0.1")))),
                    CalcModeSpec(name = "已知 Ka",
                                 fields = listOf(f("ka", "电离常数 Ka", "", "1.8e-5"),
                                          f("csalt", "共轭碱（盐）浓度", "mol·L⁻¹", "0.2"),
                                          f("cacid", "弱酸浓度", "mol·L⁻¹", "0.1")),
                                 examples = listOf(CalcExample(label = "盐多酸少",
                                                        values = mapOf("ka" to "1.8e-5", "csalt" to "0.2", "cacid" to "0.1")))),
                ),
                compute = { mode, v -> ChemCalc.buffer(mode, v) }),
            CalcToolSpec(
                id = "gas", title = "气体摩尔体积计算",
                subtitle = "标准状况 n↔V、理想气体方程、密度求摩尔质量",
                icon = "💨", group = "气体与能量",
                modes = listOf(
                    CalcModeSpec(name = "标准状况",
                                 fields = listOf(f("n", "物质的量 n", "mol", "0.5", optional = true),
                                          f("vol", "气体体积 V", "L", "", optional = true)),
                                 examples = listOf(
                                    CalcExample(label = "0.5 mol 气体", values = mapOf("n" to "0.5")),
                                    CalcExample(label = "11.2 L 气体", values = mapOf("vol" to "11.2")),
                                 )),
                    CalcModeSpec(name = "PV = nRT（留一空）",
                                 fields = listOf(f("p", "压强 P", "kPa", "101", optional = true),
                                          fs("t", "温度 t", "℃", "25", optional = true),
                                          f("vol", "体积 V", "L", "24.5", optional = true),
                                          f("n", "物质的量 n", "mol", "", optional = true)),
                                 examples = listOf(
                                    CalcExample(label = "常温常压求 n", values = mapOf("p" to "101", "t" to "25", "vol" to "24.5")),
                                    CalcExample(label = "求体积", values = mapOf("p" to "202", "t" to "0", "n" to "1")),
                                 )),
                    CalcModeSpec(name = "密度求 M",
                                 fields = listOf(f("rho", "气体密度 ρ", "g·L⁻¹", "1.25"),
                                          f("vm", "气体摩尔体积 Vm", "L·mol⁻¹", "22.4", optional = true)),
                                 examples = listOf(CalcExample(label = "氮气", values = mapOf("rho" to "1.25", "vm" to "22.4")))),
                ),
                compute = { mode, v -> ChemCalc.gas(mode, v) }),
            CalcToolSpec(
                id = "mixture", title = "混合气体 / 十字交叉",
                subtitle = "平均摩尔质量、十字交叉求比例、相对密度",
                icon = "🥧", group = "气体与能量",
                modes = listOf(
                    CalcModeSpec(name = "十字交叉",
                                 fields = listOf(f("mavg", "平均摩尔质量", "g·mol⁻¹", "20"),
                                          f("m1", "组分1摩尔质量 M1", "g·mol⁻¹", "16"),
                                          f("m2", "组分2摩尔质量 M2", "g·mol⁻¹", "28")),
                                 examples = listOf(CalcExample(label = "CH4 与 C2H4",
                                                        values = mapOf("mavg" to "20", "m1" to "16", "m2" to "28")))),
                    CalcModeSpec(name = "平均摩尔质量",
                                 fields = listOf(f("n1", "组分1物质的量", "mol", "1"),
                                          f("m1", "组分1摩尔质量 M1", "g·mol⁻¹", "16"),
                                          f("n2", "组分2物质的量", "mol", "1"),
                                          f("m2", "组分2摩尔质量 M2", "g·mol⁻¹", "28")),
                                 examples = listOf(CalcExample(label = "等物质的量混合",
                                                        values = mapOf("n1" to "1", "m1" to "16", "n2" to "1", "m2" to "28")))),
                    CalcModeSpec(name = "相对密度求 M",
                                 fields = listOf(f("density", "相对密度 D", "", "14"),
                                          f("refm", "参照气体摩尔质量", "g·mol⁻¹", "2")),
                                 examples = listOf(CalcExample(label = "对氢气 D=14",
                                                        values = mapOf("density" to "14", "refm" to "2")))),
                ),
                compute = { mode, v -> ChemCalc.mixture(mode, v) }),
            CalcToolSpec(
                id = "rate", title = "化学反应速率",
                subtitle = "v=Δc/Δt、速率之比等于计量数之比",
                icon = "⏱️", group = "气体与能量",
                modes = listOf(
                    CalcModeSpec(name = "Δc/Δt 与速率比",
                                 fields = listOf(f("dc", "浓度变化量 Δc", "mol·L⁻¹", "0.4"),
                                          f("dt", "时间 Δt", "s", "20"),
                                          f("coefself", "该物质计量数", "", "1"),
                                          f("coefother", "另一物质计量数", "", "2")),
                                 examples = listOf(CalcExample(label = "N2 + 3H2",
                                                        values = mapOf("dc" to "0.4", "dt" to "20",
                                                                 "coefself" to "1", "coefother" to "3")))),
                    CalcModeSpec(name = "由 Δn 求速率",
                                 fields = listOf(f("dn", "物质的量变化量 Δn", "mol", "0.8"),
                                          f("vol", "容器体积 V", "L", "2"),
                                          f("dt", "时间 Δt", "s", "20")),
                                 examples = listOf(CalcExample(label = "恒容容器",
                                                        values = mapOf("dn" to "0.8", "vol" to "2", "dt" to "20")))),
                ),
                compute = { mode, v -> ChemCalc.rate(mode, v) }),
            CalcToolSpec(
                id = "thermochem", title = "反应热 ΔH",
                subtitle = "量热法（中和热）与键能估算",
                icon = "🌡️", group = "气体与能量",
                modes = listOf(
                    CalcModeSpec(name = "量热法",
                                 fields = listOf(f("mass", "溶液质量", "g", "100"),
                                          fs("dt", "温度变化 Δt", "℃", "6.8"),
                                          f("n", "参加反应的物质的量", "mol", "0.05"),
                                          f("cheat", "比热容 c", "J/(g·℃)", "4.18", optional = true)),
                                 examples = listOf(CalcExample(label = "中和热测定",
                                                        values = mapOf("mass" to "100", "dt" to "6.8", "n" to "0.05")))),
                    CalcModeSpec(name = "键能估算",
                                 fields = listOf(f("broken", "断键吸收总能量", "kJ·mol⁻¹", "679"),
                                          f("formed", "成键放出总能量", "kJ·mol⁻¹", "862")),
                                 examples = listOf(CalcExample(label = "H2 + Cl2",
                                                        values = mapOf("broken" to "679", "formed" to "862")))),
                ),
                compute = { mode, v -> ChemCalc.thermochem(mode, v) }),
            CalcToolSpec(
                id = "electrochem", title = "电化学 · 法拉第定律",
                subtitle = "电量、转移电子、析出质量/气体体积、通电时间",
                icon = "⚡", group = "电化学与结构",
                modes = listOf(
                    CalcModeSpec(name = "求析出质量",
                                 fields = listOf(f("current", "电流 I", "A", "2"),
                                          f("time", "通电时间 t", "s", "965"),
                                          f("molar", "析出物摩尔质量 M", "g·mol⁻¹", "64"),
                                          f("z", "每摩尔析出物得电子数 z", "mol", "2")),
                                 examples = listOf(CalcExample(label = "电解硫酸铜析铜",
                                                        values = mapOf("current" to "2", "time" to "965",
                                                                 "molar" to "64", "z" to "2")))),
                    CalcModeSpec(name = "求通电时间",
                                 fields = listOf(f("current", "电流 I", "A", "2"),
                                          f("mass", "目标析出质量 m", "g", "0.64"),
                                          f("molar", "析出物摩尔质量 M", "g·mol⁻¹", "64"),
                                          f("z", "每摩尔析出物得电子数 z", "mol", "2")),
                                 examples = listOf(CalcExample(label = "析铜 0.64 g",
                                                        values = mapOf("current" to "2", "mass" to "0.64",
                                                                 "molar" to "64", "z" to "2")))),
                    CalcModeSpec(name = "求气体体积",
                                 fields = listOf(f("current", "电流 I", "A", "2"),
                                          f("time", "通电时间 t", "s", "965"),
                                          f("per", "每摩尔气体转移电子数", "mol", "2")),
                                 examples = listOf(CalcExample(label = "阴极析氢",
                                                        values = mapOf("current" to "2", "time" to "965", "per" to "2")))),
                ),
                compute = { mode, v -> ChemCalc.electrochem(mode, v) }),
            CalcToolSpec(
                id = "crystal", title = "晶胞密度计算",
                subtitle = "由晶胞参数求密度，或由密度反求边长",
                icon = "🧊", group = "电化学与结构",
                modes = listOf(
                    CalcModeSpec(name = "求密度",
                                 fields = listOf(f("molar", "化学式量 M", "g·mol⁻¹", "58.5"),
                                          f("z", "晶胞中化学式单元数 Z", "个", "4"),
                                          f("a", "晶胞边长 a", "pm", "564")),
                                 examples = listOf(
                                    CalcExample(label = "NaCl 晶胞", values = mapOf("molar" to "58.5", "z" to "4", "a" to "564")),
                                    CalcExample(label = "CsCl 晶胞", values = mapOf("molar" to "168.5", "z" to "1", "a" to "412")),
                                 )),
                    CalcModeSpec(name = "求边长",
                                 fields = listOf(f("molar", "化学式量 M", "g·mol⁻¹", "58.5"),
                                          f("z", "晶胞中化学式单元数 Z", "个", "4"),
                                          f("rho", "晶体密度 ρ", "g·cm⁻³", "2.16")),
                                 examples = listOf(CalcExample(label = "NaCl 反求",
                                                        values = mapOf("molar" to "58.5", "z" to "4", "rho" to "2.16")))),
                ),
                compute = { mode, v -> ChemCalc.crystal(mode, v) }),
        )
    }
}
