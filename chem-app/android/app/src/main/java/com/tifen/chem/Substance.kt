package com.tifen.chem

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
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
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
import kotlin.math.abs
import kotlin.math.max

/**
 * 物质中心：搜化学式/中文名直达物质页，汇总该物质全部反应
 * （作反应物 / 作产物 / 制备分组）；反应详情含配平检验、物质的量比、
 * 吸热/放热 ΔH、现象、关联 3D 模型入口与例题区。符号规范：△ 在等号上方。
 */

/** 化学式归一化：下标转数字、去空格、统一大小写比较（H2O 与 H₂O 等价）。 */
fun normalizeFormula(text: String): String {
    val subs = mapOf('₀' to '0', '₁' to '1', '₂' to '2', '₃' to '3', '₄' to '4',
        '₅' to '5', '₆' to '6', '₇' to '7', '₈' to '8', '₉' to '9')
    return text.trim().replace(" ", "")
        .map { subs[it] ?: it }.joinToString("").lowercase()
}

data class SubstanceHit(
    val formula: String, val name: String, val compound: Compound?,
    val reactionCount: Int
)

/** 物质搜索：化合物表 + 反应表物种合并，化学式精确命中排最前。 */
fun searchSubstances(query: String, limit: Int = 30): List<SubstanceHit> {
    val q = query.trim()
    if (q.isBlank()) return emptyList()
    val nq = normalizeFormula(q)
    val speciesCount = HashMap<String, Int>()
    ChemData.reactions.forEach { r ->
        equationSpecies(r.equation).forEach { sp ->
            speciesCount[sp] = (speciesCount[sp] ?: 0) + 1
        }
    }
    val hits = LinkedHashMap<String, SubstanceHit>()
    ChemData.compounds.forEach { c ->
        if (c.name.contains(q, true) || c.english.contains(q, true) ||
            normalizeFormula(c.formula).contains(nq)
        ) {
            hits[normalizeFormula(c.formula)] = SubstanceHit(
                c.formula, c.name, c, speciesCount[subFormula(c.formula)] ?: 0)
        }
    }
    speciesCount.keys.forEach { sp ->
        if (normalizeFormula(sp).contains(nq) && normalizeFormula(sp) !in hits) {
            hits[normalizeFormula(sp)] = SubstanceHit(sp, "", null, speciesCount[sp] ?: 0)
        }
    }
    return hits.values.sortedWith(
        compareByDescending<SubstanceHit> { normalizeFormula(it.formula) == nq }
            .thenByDescending { it.name == q }
            .thenByDescending { it.compound != null }
            .thenByDescending { it.reactionCount }
    ).take(limit)
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SubstanceHubScreen(navigate: (Route) -> Unit) {
    var query by remember { mutableStateOf("") }
    val results = remember(query, ChemData.compounds.size, ChemData.reactions.size) {
        searchSubstances(query)
    }
    val hot = remember(ChemData.compounds.size) {
        listOf("Na", "Cl₂", "Fe", "Al", "NH₃", "H₂SO₄", "Na₂CO₃", "CO₂", "乙醇", "苯")
    }
    Column(Modifier.fillMaxSize()) {
        ScreenHeader("物质中心", "搜化学式或中文名，直达该物质的全部反应")
        Box(Modifier.padding(horizontal = 20.dp)) {
            CapsuleSearch(query, { query = it }, "如 H2SO4 / 硫酸 / NaOH / 氨气")
        }
        Spacer(Modifier.height(12.dp))
        if (query.isBlank()) {
            Column(Modifier.padding(horizontal = 20.dp)) {
                Text("热门物质", color = Palette.Mint, fontSize = 14.sp, fontWeight = FontWeight.Bold)
                Spacer(Modifier.height(10.dp))
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    hot.forEach { h ->
                        ToggleChip(h, false) { query = h }
                    }
                }
                Spacer(Modifier.height(16.dp))
                PressableCard(onClick = { navigate(Route.Compounds) }, corner = 20,
                    contentPadding = PaddingValues(16.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Column(Modifier.weight(1f)) {
                            Text("浏览全部化合物（${ChemData.compounds.size} 种）",
                                color = Palette.TextMain, fontSize = 16.sp, fontWeight = FontWeight.Bold)
                            Text("按类别筛选，查看物理/化学性质、制备、检验与考点",
                                color = Palette.Muted, fontSize = 13.sp, lineHeight = 18.sp)
                        }
                        Text("›", color = Palette.Faint, fontSize = 22.sp)
                    }
                }
            }
        } else if (results.isEmpty()) {
            EmptyState("没有找到「$query」相关物质，试试化学式如 H2SO4 或中文名如 硫酸")
        } else {
            LazyColumn(
                contentPadding = PaddingValues(horizontal = 20.dp, vertical = 4.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                itemsIndexed(results, key = { _, h -> h.formula + h.name }) { i, hit ->
                    StaggeredIn(i) {
                        PressableCard(
                            onClick = { navigate(Route.SubstanceDetail(hit.compound?.id ?: hit.formula)) },
                            corner = 20, contentPadding = PaddingValues(16.dp)
                        ) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Column(Modifier.weight(1f)) {
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Text(subFormula(hit.formula), color = Palette.Mint,
                                            fontSize = 18.sp, fontWeight = FontWeight.ExtraBold,
                                            maxLines = 1, softWrap = false)
                                        if (hit.name.isNotBlank()) {
                                            Spacer(Modifier.size(10.dp))
                                            Text(hit.name, color = Palette.TextMain, fontSize = 16.sp,
                                                fontWeight = FontWeight.Bold, maxLines = 1,
                                                overflow = TextOverflow.Ellipsis,
                                                modifier = Modifier.weight(1f, fill = false))
                                        }
                                    }
                                    Spacer(Modifier.height(4.dp))
                                    Text(
                                        listOfNotNull(
                                            hit.compound?.category?.takeIf { it.isNotBlank() },
                                            hit.compound?.english?.takeIf { it.isNotBlank() },
                                            "相关反应 ${hit.reactionCount} 条"
                                        ).joinToString(" · "),
                                        color = Palette.Muted, fontSize = 13.sp, maxLines = 1,
                                        overflow = TextOverflow.Ellipsis
                                    )
                                }
                                Text("物质中心 ›", color = Palette.Teal, fontSize = 13.sp,
                                    fontWeight = FontWeight.Bold, maxLines = 1, softWrap = false)
                            }
                        }
                    }
                }
                item { Spacer(Modifier.height(32.dp)) }
            }
        }
    }
}

/** 反应行（可点进反应详情）。 */
@Composable
fun ReactionRow(r: Reaction, navigate: (Route) -> Unit) {
    PressableCard(onClick = { navigate(Route.ReactionDetail(r.equation, r.condition)) },
        corner = 18, contentPadding = PaddingValues(14.dp)) {
        Column {
            EquationText(r.equation, r.condition, Modifier.fillMaxWidth(), fontSize = 15f)
            Spacer(Modifier.height(3.dp))
            IonicEquationBlock(r.equation, r.condition, r.ionicEquation, compact = true,
                applicable = r.ionicApplicable, note = r.ionicNote)
            Spacer(Modifier.height(6.dp))
            Reaction3DChip(r.equation, r.condition, r.category, r.type, navigate)
            if (r.description.isNotBlank()) {
                Spacer(Modifier.height(3.dp))
                Text(subFormula(r.description), color = Palette.Muted, fontSize = 13.sp,
                    lineHeight = 19.sp, maxLines = 2, overflow = TextOverflow.Ellipsis)
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SubstanceDetailScreen(key: String, navigate: (Route) -> Unit) {
    val compound = ChemData.compounds.firstOrNull { it.id == key }
        ?: ChemData.compounds.firstOrNull { normalizeFormula(it.formula) == normalizeFormula(key) }
        ?: ChemData.compounds.firstOrNull { it.name == key }
    val formula = subFormula(compound?.formula ?: key)
    val asReactant = remember(formula, ChemData.reactions.size) {
        ChemData.reactions.filter { r ->
            formula in equationSpecies(parseEquation(r.equation, r.condition).left + "=x")
        }
    }
    val asProduct = remember(formula, ChemData.reactions.size) {
        ChemData.reactions.filter { r ->
            formula in equationSpecies("x=" + parseEquation(r.equation, r.condition).right)
        }
    }
    val preparation = remember(compound?.id, formula) {
        if (compound != null) compoundCommonReactions(compound, 20)
            .filter { r -> formula in equationSpecies("x=" + parseEquation(r.equation, r.condition).right) }
        else asProduct.take(4).map {
            CompoundReaction(it.equation, it.condition, it.description, it.ionicEquation,
                it.ionicApplicable, it.ionicNote)
        }
    }
    val model = MoleculeCatalog.all.firstOrNull {
        normalizeFormula(it.formula) == normalizeFormula(formula)
    }

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            PressableCard(onClick = {}, corner = 26, brush = Palette.HeroGradient,
                contentPadding = PaddingValues(22.dp)) {
                Column {
                    Text(formula, color = Color.White, fontSize = 32.sp,
                        fontWeight = FontWeight.ExtraBold, maxLines = 1,
                        overflow = TextOverflow.Ellipsis)
                    if (compound != null) {
                        Spacer(Modifier.height(4.dp))
                        Text("${compound.name} · ${compound.english}", color = Color.White,
                            fontSize = 17.sp, fontWeight = FontWeight.Bold, maxLines = 1,
                            overflow = TextOverflow.Ellipsis)
                        if (compound.appearance.isNotBlank()) {
                            Spacer(Modifier.height(6.dp))
                            Text(compound.appearance, color = Color.White.copy(alpha = 0.9f),
                                fontSize = 14.sp, lineHeight = 20.sp, maxLines = 2)
                        }
                    } else {
                        Text("反应库物种（暂无化合物条目）", color = Color.White.copy(alpha = 0.9f),
                            fontSize = 14.sp)
                    }
                    Spacer(Modifier.height(12.dp))
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        TagChip("作反应物 ${asReactant.size} 条", Color.White)
                        TagChip("作产物 ${asProduct.size} 条", Color.White)
                        if (compound != null && compound.molarMass > 0) {
                            TagChip("M=${trimNum(compound.molarMass)} g·mol⁻¹", Color.White)
                        }
                    }
                }
            }
        }
        if (compound != null || model != null) {
            item {
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    if (compound != null) {
                        ToggleChip("化合物详情（性质/制备/检验）", false) {
                            navigate(Route.CompoundDetail(compound.id))
                        }
                    }
                    if (model != null) {
                        ToggleChip("${model.name} 3D 模型", false) {
                            navigate(Route.MoleculeDetail(model.id))
                        }
                    }
                    ToggleChip("全部反应方程式", false) { navigate(Route.Reactions) }
                }
            }
        }
        if (compound?.preparation?.isNotBlank() == true || preparation.isNotEmpty()) {
            item {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    SectionTitle("制备 / 生成该物质", trailing = "${preparation.size} 条途径")
                    if (compound?.preparation?.isNotBlank() == true) {
                        PressableCard(onClick = {}, corner = 18, contentPadding = PaddingValues(14.dp)) {
                            ChemText(subFormula(compound.preparation), color = Palette.TextMain,
                                fontSize = 15.sp, lineHeight = 22.sp)
                        }
                    }
                    preparation.take(6).forEach { r ->
                        PressableCard(
                            onClick = { navigate(Route.ReactionDetail(r.equation, r.condition)) },
                            corner = 18, contentPadding = PaddingValues(14.dp)
                        ) {
                            Column {
                                EquationText(r.equation, r.condition, Modifier.fillMaxWidth(), fontSize = 15f)
                                Spacer(Modifier.height(3.dp))
                                IonicEquationBlock(r.equation, r.condition, r.ionicEquation, compact = true,
                applicable = r.ionicApplicable, note = r.ionicNote)
                                Spacer(Modifier.height(6.dp))
                                Reaction3DChip(r.equation, r.condition, navigate = navigate)
                                if (r.note.isNotBlank()) {
                                    Spacer(Modifier.height(3.dp))
                                    Text(subFormula(r.note), color = Palette.Muted, fontSize = 13.sp,
                                        lineHeight = 19.sp, maxLines = 2)
                                }
                            }
                        }
                    }
                }
            }
        }
        item {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                SectionTitle("作反应物的反应", trailing = "共 ${asReactant.size} 条")
                if (asReactant.isEmpty()) {
                    Text("反应库中暂无该物质作反应物的方程式。", color = Palette.Muted, fontSize = 14.sp)
                } else {
                    asReactant.forEach { ReactionRow(it, navigate) }
                }
            }
        }
        item {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                SectionTitle("作产物的反应", trailing = "共 ${asProduct.size} 条")
                if (asProduct.isEmpty()) {
                    Text("反应库中暂无该物质作产物的方程式。", color = Palette.Muted, fontSize = 14.sp)
                } else {
                    asProduct.forEach { ReactionRow(it, navigate) }
                }
            }
        }
        item {
            QuestionSection(
                keywords = listOfNotNull(formula, compound?.name, compound?.category),
                title = "例题精练 · $formula"
            )
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}

// ---------- 反应详情：配平 / 物质的量比 / ΔH / 现象 / 3D ----------

data class StoichTerm(val coefficient: Int, val formula: String, val isProduct: Boolean)

/** 解析方程式各项计量数与化学式（去状态标注/电荷）。 */
fun stoichTerms(eq: ParsedEquation): List<StoichTerm> {
    fun parseSide(side: String, isProduct: Boolean): List<StoichTerm> =
        side.split(" + ").mapNotNull { raw ->
            val term = raw.trim()
            if (term.isEmpty()) return@mapNotNull null
            val coeff = Regex("^([0-9]+)").find(term)?.groupValues?.get(1)?.toIntOrNull() ?: 1
            val formula = term.replace(Regex("^[0-9]+"), "")
                .replace(Regex("[↑↓]$"), "")
                .replace(Regex("\\((浓|稀|aq|s|l|g)\\)$"), "")
                .trim()
            if (formula.isEmpty()) null else StoichTerm(coeff, formula, isProduct)
        }
    return parseSide(eq.left, false) + parseSide(eq.right, true)
}

/** 化学式原子计数（支持括号与结晶水 ·nH₂O；含中文/未知符号返回 null）。 */
fun atomCounts(formula: String): Map<String, Int>? {
    val subs = mapOf('₀' to '0', '₁' to '1', '₂' to '2', '₃' to '3', '₄' to '4',
        '₅' to '5', '₆' to '6', '₇' to '7', '₈' to '8', '₉' to '9')
    val text = formula.map { subs[it] ?: it }.joinToString("")
        .replace(Regex("[⁺⁻⁰¹²³⁴⁵⁶⁷⁸⁹]+$"), "")
    if (text.any { it in '一'..'鿿' }) return null
    var i = 0
    fun parseGroup(stopAtParen: Boolean): Map<String, Int>? {
        val counts = HashMap<String, Int>()
        while (i < text.length) {
            val ch = text[i]
            when {
                ch == ')' -> { if (stopAtParen) { i++; return counts } else return null }
                ch == '(' || ch == '[' -> {
                    i++
                    val inner = parseGroup(true) ?: return null
                    var num = ""
                    while (i < text.length && text[i].isDigit()) { num += text[i]; i++ }
                    val mult = num.toIntOrNull() ?: 1
                    inner.forEach { (el, n) -> counts[el] = (counts[el] ?: 0) + n * mult }
                }
                ch == '·' || ch == '.' -> {
                    i++
                    var num = ""
                    while (i < text.length && text[i].isDigit()) { num += text[i]; i++ }
                    val mult = num.toIntOrNull() ?: 1
                    val rest = parseGroup(stopAtParen) ?: return null
                    rest.forEach { (el, n) -> counts[el] = (counts[el] ?: 0) + n * mult }
                    return counts
                }
                ch.isUpperCase() -> {
                    var el = ch.toString(); i++
                    if (i < text.length && text[i].isLowerCase()) { el += text[i]; i++ }
                    var num = ""
                    while (i < text.length && text[i].isDigit()) { num += text[i]; i++ }
                    counts[el] = (counts[el] ?: 0) + (num.toIntOrNull() ?: 1)
                }
                ch == 'e' -> { i++ } // 电子 e⁻ 不计原子
                else -> return null
            }
        }
        return if (stopAtParen) null else counts
    }
    val result = parseGroup(false)
    return if (result.isNullOrEmpty()) null else result
}

/** 配平检验：返回 (元素, 左边原子数, 右边原子数) 列表；无法解析返回 null。 */
fun balanceCheck(eq: ParsedEquation): List<Triple<String, Int, Int>>? {
    val terms = stoichTerms(eq)
    if (terms.isEmpty() || terms.none { it.isProduct }) return null
    val left = HashMap<String, Int>(); val right = HashMap<String, Int>()
    for (term in terms) {
        val counts = atomCounts(term.formula) ?: return null
        val target = if (term.isProduct) right else left
        counts.forEach { (el, n) -> target[el] = (target[el] ?: 0) + n * term.coefficient }
    }
    val elements = (left.keys + right.keys).sorted()
    return elements.map { Triple(it, left[it] ?: 0, right[it] ?: 0) }
}

/** 内置 ΔH 精选（kJ·mol⁻¹，按方程式 as written）；键为物种集合特征。 */
private data class DeltaHInfo(val value: Double?, val label: String, val note: String)

private fun deltaHInfo(eq: ParsedEquation, matched: Reaction?): DeltaHInfo {
    matched?.deltaH?.let {
        return DeltaHInfo(it, if (it < 0) "放热反应" else "吸热反应",
            "数据标注 ΔH=${trimNum(it)} kJ·mol⁻¹")
    }
    if (!matched?.heatType.isNullOrBlank()) {
        val exothermic = matched!!.heatType.contains("放热")
        return DeltaHInfo(null, if (exothermic) "放热反应" else "吸热反应", "数据标注：${matched.heatType}")
    }
    val key = eq.key
    val curated: List<Pair<String, Pair<Double, String>>> = listOf(
        "CH₄+2O₂" to (-890.3 to "甲烷燃烧热（生成液态水）"),
        "2H₂+O₂" to (-571.6 to "生成 2 mol 液态水"),
        "H₂+Cl₂" to (-184.6 to "氢气在氯气中燃烧"),
        "C+O₂" to (-393.5 to "碳完全燃烧"),
        "2CO+O₂" to (-566.0 to "CO 燃烧"),
        "N₂+3H₂" to (-92.4 to "合成氨，ΔH<0"),
        "2NO₂" to (-57.2 to "NO₂ 二聚，ΔH<0"),
        "CaCO₃" to (178.2 to "碳酸钙高温分解，吸热"),
        "2Al+Fe₂O₃" to (-851.5 to "铝热反应，大量放热"),
        "HCl+NaOH" to (-57.3 to "强酸强碱中和热"),
        "H⁺+OH⁻" to (-57.3 to "中和反应离子方程式"),
        "CaO+H₂O" to (-65.2 to "生石灰与水反应放热"),
        "2SO₂+O₂" to (-196.6 to "SO₂ 催化氧化"),
        "C+H₂O" to (131.3 to "碳与水蒸气反应吸热（水煤气）"),
        "CO₂+C" to (172.5 to "CO₂ 与碳反应吸热"),
        "Zn+H₂SO₄" to (-153.9 to "锌与稀硫酸放热"),
        "2Na+2H₂O" to (-368.6 to "钠与水剧烈放热")
    )
    for ((pattern, info) in curated) {
        if (key.contains(pattern.replace("+", "")) || eq.left.replace(" ", "").contains(pattern)) {
            val v = info.first
            return DeltaHInfo(v, if ((v ?: 0.0) < 0) "放热反应" else "吸热反应",
                "内置精选：ΔH≈${v?.let { trimNum(it) }} kJ·mol⁻¹，${info.second}")
        }
    }
    // 定性判断（不臆造数值）
    val left = eq.left; val right = eq.right
    val cond = eq.conditionAbove
    return when {
        cond == "点燃" || left.contains("O₂") && (left.contains("CH") || left.contains("C₂") ||
            left.contains("H₂") || left.contains("CO")) ->
            DeltaHInfo(null, "放热反应（燃烧）", "燃烧均为放热，ΔH<0；具体数值可用燃烧热/盖斯定律计算")
        eq.conditionAbove == "△" && left.split(" + ").size == 1 ->
            DeltaHInfo(null, "多为吸热（分解）", "加热分解一般吸热，ΔH>0；具体数值查热化学数据")
        right.contains("H₂O") && (left.contains("HCl") || left.contains("H₂SO₄")) &&
            (left.contains("NaOH") || left.contains("KOH") || left.contains("Ca(OH)₂")) ->
            DeltaHInfo(-57.3, "放热反应（中和）", "强酸强碱中和 ΔH≈−57.3 kJ·mol⁻¹（生成 1 mol 水）")
        else -> DeltaHInfo(null, "ΔH 未标注", "可用键能估算（ΔH=反应物键能和−生成物键能和）或盖斯定律计算，见计算工具箱")
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun ReactionDetailScreen(equation: String, condition: String, navigate: (Route) -> Unit) {
    val eq = remember(equation, condition) { parseEquation(equation, condition) }
    val matched = remember(equation, ChemData.reactions.size) {
        ChemData.reactions.firstOrNull {
            parseEquation(it.equation, it.condition).key == eq.key
        }
    }
    val terms = remember(eq) { stoichTerms(eq) }
    val balance = remember(eq) { balanceCheck(eq) }
    val balanced = balance?.all { it.second == it.third } == true
    val deltaH = remember(eq, matched?.id) { deltaHInfo(eq, matched) }
    var baseAmount by remember { mutableFloatStateOf(1f) }
    val species = remember(eq) { equationSpecies(equation) }
    val models = MoleculeCatalog.all.filter { normalizeFormula(it.formula) in species.map { s -> normalizeFormula(s) } }
    val relatedExperiments = remember(eq, ChemData.experiments.size) {
        ChemData.experiments.filter { exp ->
            experimentEquationInfo(exp).equations.any {
                parseEquation(it.equation, it.condition).key == eq.key
            }
        }.take(4)
    }

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            PressableCard(onClick = {}, corner = 26, brush = Palette.HeroGradient,
                contentPadding = PaddingValues(22.dp)) {
                Column {
                    EquationView(eq, Modifier.fillMaxWidth(), fontSize = 20f, color = Color.White)
                    Spacer(Modifier.height(12.dp))
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        matched?.category?.takeIf { it.isNotBlank() }?.let { TagChip(it, Color.White) }
                        matched?.type?.takeIf { it.isNotBlank() }?.let { TagChip(it, Color.White) }
                        TagChip(if (eq.reversible) "可逆反应" else "不可逆（按书写方向）", Color.White)
                        if (matched != null) {
                            Box(Modifier.clickable { Favorites.toggleReaction(matched.id) }) {
                                TagChip(if (matched.id in Favorites.reactions) "★ 已收藏" else "☆ 收藏", Color.White)
                            }
                        }
                    }
                }
            }
        }
        item {
            PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text("离子方程式", color = Palette.Mint, fontSize = 16.sp,
                        fontWeight = FontWeight.ExtraBold)
                    IonicEquationBlock(
                        equation, condition, matched?.ionicEquation ?: "", compact = false,
                        applicable = matched?.ionicApplicable,
                        note = matched?.ionicNote ?: ""
                    )
                }
            }
        }
        item {
            Reaction3DEntryCard(
                equation, condition,
                matched?.category ?: "", matched?.type ?: "", navigate
            )
        }
        item {
            PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text("配平检验 · 物质的量之比", color = Palette.Mint, fontSize = 16.sp,
                        fontWeight = FontWeight.ExtraBold, maxLines = 1,
                        overflow = TextOverflow.Ellipsis)
                    if (balance == null) {
                        Text("含复杂有机物/未知符号，无法自动验算原子守恒，请按元素逐一核对。",
                            color = Palette.Muted, fontSize = 14.sp, lineHeight = 20.sp)
                    } else {
                        balance.forEach { (el, l, r) ->
                            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                                Text(el, color = Palette.TextMain, fontSize = 14.sp,
                                    fontWeight = FontWeight.Bold, modifier = Modifier.size(width = 44.dp, height = 20.dp))
                                Text("左边 $l 个原子", color = Palette.Muted, fontSize = 13.sp,
                                    modifier = Modifier.weight(1f))
                                Text("右边 $r 个原子", color = Palette.Muted, fontSize = 13.sp,
                                    modifier = Modifier.weight(1f))
                                Text(if (l == r) "✓" else "✕",
                                    color = if (l == r) Color(0xFF4ADE80) else Palette.Red,
                                    fontSize = 15.sp, fontWeight = FontWeight.ExtraBold)
                            }
                        }
                        Text(
                            if (balanced) "✓ 已配平：各元素原子数左右相等" else "⚠ 未配平：请检查计量数",
                            color = if (balanced) Color(0xFF4ADE80) else Palette.Red,
                            fontSize = 14.sp, fontWeight = FontWeight.Bold
                        )
                    }
                    if (terms.isNotEmpty()) {
                        Text("物质的量之比 = ${terms.joinToString(" : ") { it.coefficient.toString() }}" +
                            "（${terms.joinToString(" : ") { it.formula }}）",
                            color = Palette.TextMain, fontSize = 14.sp, lineHeight = 20.sp)
                        ParamSliderRow("以 ${terms.first().formula} 为基准的物质的量",
                            baseAmount, 0.1f..5f, String.format("%.2f mol", baseAmount)) { baseAmount = it }
                        val baseCoeff = max(terms.first().coefficient, 1)
                        terms.forEach { term ->
                            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                                Text(term.formula, color = if (term.isProduct) Palette.Mint else Palette.TextMain,
                                    fontSize = 14.sp, fontWeight = FontWeight.Bold,
                                    modifier = Modifier.weight(1f), maxLines = 1,
                                    overflow = TextOverflow.Ellipsis)
                                Text(if (term.isProduct) "生成" else "消耗", color = Palette.Faint,
                                    fontSize = 12.sp, maxLines = 1, softWrap = false)
                                Spacer(Modifier.size(10.dp))
                                Text(String.format("%.3f mol", baseAmount * term.coefficient / baseCoeff),
                                    color = Palette.Teal, fontSize = 14.sp, fontWeight = FontWeight.ExtraBold,
                                    maxLines = 1, softWrap = false)
                            }
                        }
                    }
                }
            }
        }
        item {
            PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("吸热 / 放热 · ΔH", color = Palette.Mint, fontSize = 16.sp,
                        fontWeight = FontWeight.ExtraBold)
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        TagChip(deltaH.label,
                            if (deltaH.label.contains("放热")) Color(0xFFF97316) else Color(0xFF60A5FA))
                        if (deltaH.value != null) {
                            Spacer(Modifier.size(10.dp))
                            Text("ΔH = ${trimNum(deltaH.value)} kJ·mol⁻¹", color = Palette.TextMain,
                                fontSize = 16.sp, fontWeight = FontWeight.ExtraBold, maxLines = 1,
                                softWrap = false)
                        }
                    }
                    Text(deltaH.note, color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp)
                    Text("符号约定：放热 ΔH<0、吸热 ΔH>0；热化学方程式须标状态与 ΔH 数值。",
                        color = Palette.Faint, fontSize = 12.sp, lineHeight = 17.sp)
                }
            }
        }
        val phenomenon = matched?.phenomenon?.ifBlank { matched.description }
            ?: matched?.description ?: ""
        if (phenomenon.isNotBlank() || matched?.examPoints?.isNotEmpty() == true) {
            item {
                PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                    Column {
                        if (phenomenon.isNotBlank()) InfoBlock("现象与说明", subFormula(phenomenon))
                        if (matched?.examPoints?.isNotEmpty() == true) {
                            BulletBlock("高考考点", matched.examPoints.map { subFormula(it) })
                        }
                    }
                }
            }
        }
        item {
            PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text("关联入口", color = Palette.Mint, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold)
                    Text("涉及物质（点进物质中心看全部反应）", color = Palette.Muted, fontSize = 13.sp)
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        species.forEach { sp ->
                            ToggleChip(sp, false) { navigate(Route.SubstanceDetail(sp)) }
                        }
                    }
                    if (models.isNotEmpty()) {
                        Text("关联 3D 模型", color = Palette.Muted, fontSize = 13.sp)
                        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            models.forEach { model ->
                                ToggleChip("${model.name} ${model.formula} 3D", false) {
                                    navigate(Route.MoleculeDetail(model.id))
                                }
                            }
                        }
                    }
                    if (relatedExperiments.isNotEmpty()) {
                        Text("关联实验 3D", color = Palette.Muted, fontSize = 13.sp)
                        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            relatedExperiments.forEach { exp ->
                                ToggleChip(exp.name, false) { navigate(Route.Experiment3D(exp.id)) }
                            }
                        }
                    }
                }
            }
        }
        item {
            QuestionSection(
                keywords = species.toList() + listOfNotNull(matched?.category, matched?.type),
                title = "例题精练 · 本反应"
            )
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}
