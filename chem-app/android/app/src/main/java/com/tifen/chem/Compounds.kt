package com.tifen.chem

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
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
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable
fun CompoundRow(c: Compound, onClick: () -> Unit) {
    PressableCard(onClick = onClick, corner = 20, contentPadding = PaddingValues(16.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(c.name, color = Palette.TextMain, fontSize = 17.sp, fontWeight = FontWeight.Bold,
                        maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f, fill = false))
                    Spacer(Modifier.size(8.dp))
                    Text(subFormula(c.formula), color = Palette.Mint, fontSize = 15.sp,
                        fontWeight = FontWeight.Bold, maxLines = 1, softWrap = false)
                }
                Spacer(Modifier.height(3.dp))
                Text(
                    listOf(c.english, c.category).filter { it.isNotBlank() }.joinToString(" · "),
                    color = Palette.Faint, fontSize = 12.sp, maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
                if (c.appearance.isNotBlank()) {
                    Spacer(Modifier.height(5.dp))
                    Text(c.appearance, color = Palette.Muted, fontSize = 13.sp, maxLines = 2,
                        overflow = TextOverflow.Ellipsis, lineHeight = 18.sp)
                }
            }
            if (c.molarMass > 0) {
                Column(horizontalAlignment = Alignment.End) {
                    Text(trimNum(c.molarMass), color = Palette.Teal, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold)
                    Text("g/mol", color = Palette.Faint, fontSize = 11.sp)
                }
            }
            FavStar(c.id in Favorites.compounds, { Favorites.toggleCompound(c.id) })
        }
    }
}

@Composable
fun CompoundsScreen(navigate: (Route) -> Unit) {
    var query by remember { mutableStateOf("") }
    var category by remember { mutableStateOf("全部") }
    val categories = remember {
        listOf("全部") + ChemData.compounds.map { it.category }
            .filter { it.isNotBlank() }.distinct()
    }
    val filtered = remember(query, category) {
        ChemData.compounds.filter { c ->
            (category == "全部" || c.category == category) &&
                (query.isBlank() || c.name.contains(query, true) ||
                    c.formula.contains(query, true) || c.english.contains(query, true) ||
                    c.category.contains(query, true))
        }
    }
    Column(Modifier.fillMaxSize()) {
        ScreenHeader("化合物查询", "共 ${ChemData.compounds.size} 种 · 当前 ${filtered.size} 种")
        Box(Modifier.padding(horizontal = 20.dp)) {
            CapsuleSearch(query, { query = it }, "搜名称 / 化学式 / 英文名")
        }
        Spacer(Modifier.height(12.dp))
        CategoryCapsules(categories, category, { category = it })
        Spacer(Modifier.height(12.dp))
        if (filtered.isEmpty()) {
            EmptyState(if (ChemData.compounds.isEmpty()) "化合物数据加载中或暂无数据" else "没有符合条件的化合物")
        } else {
            LazyColumn(
                contentPadding = PaddingValues(horizontal = 20.dp, vertical = 4.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                itemsIndexed(filtered, key = { _, c -> c.id }) { i, c ->
                    StaggeredIn(i) {
                        CompoundRow(c, onClick = { navigate(Route.CompoundDetail(c.id)) })
                    }
                }
                item { Spacer(Modifier.height(32.dp)) }
            }
        }
    }
}

/**
 * 化合物详情分区：物理性质 / 化学性质 / 常见反应方程式 / 制备 / 用途 / 检验 / 安全 / 考点。
 * 数据优先用可选扩展字段（physicalProperties 等，lane1 并行扩充）；
 * 缺失时兜底：properties 按关键词拆物理/化学两类句子，常见反应由 relatedReactions
 * + reactions 表按物种精确匹配合并去重，制备由「产物含该物质」的反应匹配，
 * 检验由考点中含检验/鉴别关键词的条目提取。只重组已有数据，不臆造数值。
 */
private val PHYSICAL_KEYWORDS = listOf(
    "溶于", "溶解", "难溶", "微溶", "易溶", "熔点", "沸点", "密度", "颜色", "无色",
    "气味", "状态", "液体", "固体", "气体", "晶体", "粉末", "导电", "导热", "硬度",
    "延展", "挥发", "升华", "潮解", "吸水", "黏稠", "油状", "金属光泽", "磁性"
)

private fun splitProperties(properties: String): Pair<String, String> {
    if (properties.isBlank()) return "" to ""
    val sentences = properties.split('；', ';', '。')
        .map { it.trim() }.filter { it.isNotEmpty() }
    val physical = sentences.filter { s -> PHYSICAL_KEYWORDS.any { s.contains(it) } }
    val chemical = sentences.filter { it !in physical }
    return physical.joinToString("；") to chemical.joinToString("；")
}

/** reactions 表中物种精确含该化合物化学式的反应（按出现顺序）。 */
private fun matchedReactions(c: Compound): List<Reaction> {
    val formula = subFormula(c.formula).trim()
    if (formula.isBlank()) return emptyList()
    return ChemData.reactions.filter { formula in equationSpecies(it.equation) }
}

/** 常见反应：数据 commonReactions 优先，其次 relatedReactions，再补 reactions 表匹配，去重封顶。 */
fun compoundCommonReactions(c: Compound, limit: Int = 8): List<CompoundReaction> {
    val out = LinkedHashMap<String, CompoundReaction>()
    fun add(r: CompoundReaction) {
        val key = parseEquation(r.equation, r.condition).key
        if (key.isNotBlank() && key !in out) out[key] = r
    }
    c.commonReactions.forEach(::add)
    c.relatedReactions.forEach { add(CompoundReaction(it)) }
    matchedReactions(c).forEach { r ->
        add(CompoundReaction(r.equation, r.condition, r.description, r.ionicEquation,
                r.ionicApplicable, r.ionicNote))
    }
    return out.values.take(limit)
}

/** 制备兜底：reactions 表中产物侧含该物质的反应（标注来源，不冒充专门制备条目）。 */
private fun preparationReactions(c: Compound): List<CompoundReaction> {
    val formula = subFormula(c.formula).trim()
    if (formula.isBlank()) return emptyList()
    return ChemData.reactions.filter { r ->
        val right = parseEquation(r.equation, r.condition).right
        right.split(" + ").any { term ->
            term.trim().replace(Regex("^[0-9]+"), "")
                .replace(Regex("[↑↓]$"), "")
                .replace(Regex("\\((浓|稀|aq|s|l|g)\\)$"), "") == formula
        }
    }.take(4).map {
            CompoundReaction(it.equation, it.condition, it.description, it.ionicEquation,
                it.ionicApplicable, it.ionicNote)
        }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun DetailSection(title: String, accent: Color = Palette.Mint,
                          content: @Composable () -> Unit) {
    PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
        Column {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.size(width = 4.dp, height = 17.dp)
                    .background(accent, RoundedCornerShape(2.dp)))
                Spacer(Modifier.size(8.dp))
                Text(title, color = accent, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold,
                    maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
            Spacer(Modifier.height(8.dp))
            content()
        }
    }
}

@Composable
private fun ReactionEntry(
    r: CompoundReaction, showNote: Boolean = true,
    navigate: ((Route) -> Unit)? = null
) {
    Column(Modifier.fillMaxWidth().padding(vertical = 5.dp)) {
        EquationText(r.equation, r.condition, Modifier.fillMaxWidth(), fontSize = 16f)
        Spacer(Modifier.height(3.dp))
        IonicEquationBlock(r.equation, r.condition, r.ionicEquation, compact = true,
            applicable = r.ionicApplicable, note = r.ionicNote)
        if (navigate != null) {
            Spacer(Modifier.height(6.dp))
            Reaction3DChip(r.equation, r.condition, navigate = navigate)
        }
        if (showNote && r.note.isNotBlank()) {
            Spacer(Modifier.height(2.dp))
            Text(subFormula(r.note), color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp)
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun CompoundDetailScreen(id: String, navigate: (Route) -> Unit = {}) {
    val c = ChemData.compounds.firstOrNull { it.id == id }
    if (c == null) {
        EmptyState("未找到该化合物")
        return
    }
    val (physicalFromProps, chemicalFromProps) = remember(c.id) { splitProperties(c.properties) }
    val physical = c.physicalProperties.ifBlank { physicalFromProps }
    val chemical = c.chemicalProperties.ifBlank {
        chemicalFromProps.ifBlank { if (physicalFromProps.isBlank()) c.properties else "" }
    }
    val commonReactions = remember(c.id, ChemData.reactions.size) { compoundCommonReactions(c) }
    val prepReactions = remember(c.id, ChemData.reactions.size) {
        if (c.preparation.isBlank()) preparationReactions(c) else emptyList()
    }
    val testPoints = remember(c.id) {
        c.examPoints.filter { p ->
            listOf("检验", "鉴别", "验纯", "验满", "显色", "褪色", "试纸", "试剂").any { p.contains(it) }
        }
    }

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            PressableCard(onClick = {}, corner = 26, brush = Palette.HeroGradient,
                contentPadding = PaddingValues(22.dp)) {
                Row(verticalAlignment = Alignment.Top) {
                    Column(Modifier.weight(1f)) {
                        Text(subFormula(c.formula), color = androidx.compose.ui.graphics.Color.White,
                            fontSize = 32.sp, fontWeight = FontWeight.ExtraBold, maxLines = 1,
                            overflow = TextOverflow.Ellipsis)
                        Spacer(Modifier.height(4.dp))
                        Text(c.name, color = androidx.compose.ui.graphics.Color.White,
                            fontSize = 20.sp, fontWeight = FontWeight.Bold, maxLines = 2, lineHeight = 26.sp)
                        if (c.english.isNotBlank()) {
                            Text(c.english, color = androidx.compose.ui.graphics.Color.White.copy(alpha = 0.85f),
                                fontSize = 14.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                        }
                        Spacer(Modifier.height(10.dp))
                        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            if (c.category.isNotBlank()) {
                                TagChip(c.category, androidx.compose.ui.graphics.Color.White)
                            }
                            if (c.molarMass > 0) {
                                TagChip("摩尔质量 ${trimNum(c.molarMass)} g/mol",
                                    androidx.compose.ui.graphics.Color.White)
                            }
                        }
                    }
                    FavStar(c.id in Favorites.compounds, { Favorites.toggleCompound(c.id) })
                }
            }
        }
        item {
            DetailSection("物理性质") {
                if (c.appearance.isNotBlank()) {
                    InfoBlock("外观与状态", subFormula(c.appearance))
                }
                if (physical.isNotBlank()) {
                    InfoBlock("溶解性与物理特征", subFormula(physical))
                }
                if (c.molarMass > 0) {
                    InfoBlock("摩尔质量", "${trimNum(c.molarMass)} g/mol")
                }
                if (c.appearance.isBlank() && physical.isBlank() && c.molarMass <= 0) {
                    Text("暂无物理性质数据", color = Palette.Muted, fontSize = 14.sp)
                }
            }
        }
        if (chemical.isNotBlank()) {
            item {
                DetailSection("化学性质") {
                    ChemText(subFormula(chemical), color = Palette.TextMain,
                        fontSize = 15.sp, lineHeight = 23.sp)
                }
            }
        }
        if (commonReactions.isNotEmpty()) {
            item {
                DetailSection("常见反应方程式（${commonReactions.size} 条）") {
                    commonReactions.forEachIndexed { i, r ->
                        if (i > 0) {
                            Box(Modifier.fillMaxWidth().height(1.dp)
                                .background(Palette.Stroke))
                        }
                        ReactionEntry(r, navigate = navigate)
                    }
                    Text("条件写在等号上方，加热为 △，与课本写法一致。",
                        color = Palette.Faint, fontSize = 12.sp)
                }
            }
        }
        if (c.preparation.isNotBlank() || prepReactions.isNotEmpty()) {
            item {
                DetailSection("制备") {
                    if (c.preparation.isNotBlank()) {
                        ChemText(subFormula(c.preparation), color = Palette.TextMain,
                            fontSize = 15.sp, lineHeight = 23.sp)
                    }
                    if (prepReactions.isNotEmpty()) {
                        Text("反应库中生成该物质的反应：", color = Palette.Muted, fontSize = 13.sp)
                        prepReactions.forEach { ReactionEntry(it, navigate = navigate) }
                    }
                }
            }
        }
        if (c.uses.isNotBlank()) {
            item {
                DetailSection("用途") {
                    ChemText(subFormula(c.uses), color = Palette.TextMain,
                        fontSize = 15.sp, lineHeight = 23.sp)
                }
            }
        }
        if (c.identification.isNotBlank() || testPoints.isNotEmpty()) {
            item {
                DetailSection("检验与鉴别") {
                    if (c.identification.isNotBlank()) {
                        ChemText(subFormula(c.identification), color = Palette.TextMain,
                            fontSize = 15.sp, lineHeight = 23.sp)
                    }
                    if (testPoints.isNotEmpty()) {
                        BulletBlock("考点中的检验要点", testPoints.map { subFormula(it) })
                    }
                }
            }
        }
        val safety = listOf(c.hazards, c.safetyNotes).filter { it.isNotBlank() }
            .distinct().joinToString("；")
        if (safety.isNotBlank()) {
            item {
                DetailSection("安全与防护", Palette.Amber) {
                    ChemText(subFormula(safety), color = Palette.TextMain,
                        fontSize = 15.sp, lineHeight = 23.sp)
                }
            }
        }
        if (c.examPoints.isNotEmpty()) {
            item {
                DetailSection("高考考点") {
                    BulletBlock("", c.examPoints.map { subFormula(it) })
                }
            }
        }
        item {
            QuestionSection(
                keywords = listOf(c.formula, c.name, c.category),
                title = "例题精练 · ${c.name}"
            )
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}
