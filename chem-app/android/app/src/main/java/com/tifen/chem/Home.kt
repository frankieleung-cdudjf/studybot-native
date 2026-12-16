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
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.MenuBook
import androidx.compose.material.icons.filled.Calculate
import androidx.compose.material.icons.filled.CompareArrows
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.Factory
import androidx.compose.material.icons.filled.Functions
import androidx.compose.material.icons.filled.GridView
import androidx.compose.material.icons.filled.Science
import androidx.compose.material.icons.outlined.Biotech
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private data class GridEntry(
    val title: String, val subtitle: String, val icon: ImageVector,
    val colors: List<Color>, val route: Route
)

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun HomeScreen(navigate: (Route) -> Unit) {
    var query by remember { mutableStateOf("") }
    val searchResults = remember(query, ChemData.compounds.size, ChemData.reactions.size) {
        searchSubstances(query, limit = 8)
    }
    // 功能分类宫格（9 大类，一眼分清）：物质中心/反应/实验3D/工业反应/专题/计算/题库/周期表/考点全覆盖
    val entries = listOf(
        GridEntry("物质中心", "${ChemData.compounds.size} 种物质 · 全部反应", Icons.Filled.Science,
            listOf(Color(0xFF0D9488), Color(0xFF2DD4BF)), Route.SubstanceHub),
        GridEntry("反应方程式", "${ChemData.reactions.size} 条 · 配平/ΔH/例题", Icons.Filled.CompareArrows,
            listOf(Color(0xFF7C3AED), Color(0xFFC084FC)), Route.Reactions),
        GridEntry("实验 3D", "${ChemData.experiments.size} 实验装置 · 虚拟模拟", Icons.Outlined.Biotech,
            listOf(Color(0xFF2563EB), Color(0xFF38BDF8)), Route.Experiment3DHub),
        GridEntry("工业反应", "${IndustrialData.themes.size} 主题 · 流程题 · 3D 全过程", Icons.Filled.Factory,
            listOf(Color(0xFFEA580C), Color(0xFFF59E0B)), Route.IndustrialHub),
        GridEntry("专题精讲", "价电子·晶体·平衡·有机·计算", Icons.AutoMirrored.Filled.MenuBook,
            listOf(Color(0xFFB45309), Color(0xFFF59E0B)), Route.TopicHub),
        GridEntry("计算工具", "18 个工具 · 公式速查", Icons.Filled.Calculate,
            listOf(Color(0xFFD97706), Color(0xFFFBBF24)), Route.Calculator),
        GridEntry("题库例题", "${allQuestions().size} 题 · 提交后判对错", Icons.Filled.Functions,
            listOf(Color(0xFF0F766E), Color(0xFF5EEAD4)), Route.QuestionBank),
        GridEntry("元素周期表", "${ChemData.elements.size} 种元素", Icons.Filled.GridView,
            listOf(Color(0xFFDB2777), Color(0xFFF472B6)), Route.Periodic),
        GridEntry("考点梳理", "${ChemData.knowledge.sumOf { it.points.size }} 考点 · 按册章梳理",
            Icons.AutoMirrored.Filled.MenuBook,
            listOf(Color(0xFF1E3A5F), Color(0xFF38BDF8)), Route.Knowledge)
    )

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(bottom = 32.dp),
        verticalArrangement = Arrangement.spacedBy(18.dp)
    ) {
        item {
            // 青绿渐变大卡片
            Box(
                Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 8.dp)
                    .clip(RoundedCornerShape(28.dp))
                    .background(Palette.HeroGradient)
                    .padding(22.dp)
            ) {
                Column {
                    Text("化境ChemX", color = Color.White, fontSize = 27.sp, fontWeight = FontWeight.ExtraBold)
                    Spacer(Modifier.height(4.dp))
                    Text(
                        "化合物 · 实验 · 方程式 · 周期表，一册查全",
                        color = Color.White.copy(alpha = 0.88f), fontSize = 14.sp
                    )
                    Spacer(Modifier.height(14.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        HeroStat("${ChemData.compounds.size}", "化合物")
                        HeroStat("${ChemData.experiments.size}", "实验")
                        HeroStat("${ChemData.reactions.size}", "方程式")
                        HeroStat("${ChemData.knowledge.sumOf { it.points.size }}", "考点")
                    }
                }
            }
        }
        item {
            Column(Modifier.padding(horizontal = 20.dp)) {
                CapsuleSearch(query, { query = it }, "搜化学式 / 中文名直达物质中心，如 H2SO4 / 硫酸")
                if (query.isNotBlank()) {
                    Spacer(Modifier.height(10.dp))
                    if (searchResults.isEmpty()) {
                        Text("没有找到「$query」相关物质", color = Palette.Muted, fontSize = 14.sp)
                    } else {
                        searchResults.forEachIndexed { i, hit ->
                            StaggeredIn(i) {
                                PressableCard(
                                    onClick = { navigate(Route.SubstanceDetail(hit.compound?.id ?: hit.formula)) },
                                    corner = 20, contentPadding = PaddingValues(16.dp)
                                ) {
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Column(Modifier.weight(1f)) {
                                            Row(verticalAlignment = Alignment.CenterVertically) {
                                                Text(subFormula(hit.formula), color = Palette.Mint,
                                                    fontSize = 17.sp, fontWeight = FontWeight.ExtraBold,
                                                    maxLines = 1, softWrap = false)
                                                if (hit.name.isNotBlank()) {
                                                    Spacer(Modifier.size(10.dp))
                                                    Text(hit.name, color = Palette.TextMain, fontSize = 16.sp,
                                                        fontWeight = FontWeight.Bold, maxLines = 1,
                                                        overflow = TextOverflow.Ellipsis,
                                                        modifier = Modifier.weight(1f, fill = false))
                                                }
                                            }
                                            Spacer(Modifier.height(3.dp))
                                            Text("相关反应 ${hit.reactionCount} 条 · 作反应物/产物/制备分组",
                                                color = Palette.Muted, fontSize = 13.sp, maxLines = 1,
                                                overflow = TextOverflow.Ellipsis)
                                        }
                                        Text("物质中心 ›", color = Palette.Teal, fontSize = 13.sp,
                                            fontWeight = FontWeight.Bold, maxLines = 1, softWrap = false)
                                    }
                                }
                            }
                            Spacer(Modifier.height(8.dp))
                        }
                    }
                }
            }
        }
        item {
            Column(Modifier.padding(horizontal = 20.dp)) {
                SectionTitle("功能分类", trailing = "9 大类")
                Spacer(Modifier.height(12.dp))
                entries.chunked(2).forEach { rowEntries ->
                    Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                        rowEntries.forEach { entry ->
                            Box(Modifier.weight(1f)) {
                                PressableCard(
                                    onClick = { navigate(entry.route) },
                                    modifier = Modifier.fillMaxWidth(),
                                    corner = 22,
                                    contentPadding = PaddingValues(14.dp)
                                ) {
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Box(
                                            Modifier.size(46.dp).clip(RoundedCornerShape(14.dp))
                                                .background(Brush.linearGradient(entry.colors)),
                                            contentAlignment = Alignment.Center
                                        ) {
                                            Icon(entry.icon, contentDescription = entry.title,
                                                tint = Color.White, modifier = Modifier.size(24.dp))
                                        }
                                        Spacer(Modifier.size(10.dp))
                                        Column(Modifier.weight(1f)) {
                                            Text(entry.title, color = Palette.TextMain, fontSize = 15.sp,
                                                fontWeight = FontWeight.Bold, maxLines = 1,
                                                overflow = TextOverflow.Ellipsis)
                                            Spacer(Modifier.height(2.dp))
                                            Text(entry.subtitle, color = Palette.Faint, fontSize = 11.sp,
                                                maxLines = 2, lineHeight = 15.sp,
                                                overflow = TextOverflow.Ellipsis)
                                        }
                                    }
                                }
                            }
                        }
                        repeat(2 - rowEntries.size) { Spacer(Modifier.weight(1f)) }
                    }
                    Spacer(Modifier.height(12.dp))
                }
            }
        }
        item {
            Column(Modifier.padding(horizontal = 20.dp)) {
                SectionTitle("更多工具")
                Spacer(Modifier.height(12.dp))
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    ToggleChip("化合物查询", false) { navigate(Route.Compounds) }
                    ToggleChip("DIY 实验台", false) { navigate(Route.DiyHub) }
                    ToggleChip("虚拟实验模拟", false) { navigate(Route.VirtualLab) }
                    ToggleChip("分子晶体 3D", false) { navigate(Route.MoleculeLab) }
                    ToggleChip("计算公式", false) { navigate(Route.Formulas) }
                    ToggleChip("实验方法", false) { navigate(Route.Experiments) }
                    ToggleChip("我的收藏", false) { navigate(Route.Favorites) }
                    ToggleChip("设置 · 画质/备份", false) { navigate(Route.Settings) }
                }
            }
        }
        if (ChemData.compounds.isNotEmpty()) {
            item {
                Column {
                    SectionTitle("常用化合物", Modifier.padding(horizontal = 20.dp),
                        trailing = "共 ${ChemData.compounds.size} 种")
                    Spacer(Modifier.height(12.dp))
                    LazyRow(
                        horizontalArrangement = Arrangement.spacedBy(12.dp),
                        contentPadding = PaddingValues(horizontal = 20.dp)
                    ) {
                        items(ChemData.compounds.take(12), key = { it.id }) { c ->
                            PressableCard(
                                onClick = { navigate(Route.CompoundDetail(c.id)) },
                                modifier = Modifier.width(150.dp),
                                corner = 22,
                                contentPadding = PaddingValues(16.dp)
                            ) {
                                Column {
                                    Text(subFormula(c.formula), color = Palette.Mint,
                                        fontSize = 20.sp, fontWeight = FontWeight.ExtraBold, maxLines = 1)
                                    Spacer(Modifier.height(6.dp))
                                    Text(c.name, color = Palette.TextMain, fontSize = 15.sp,
                                        fontWeight = FontWeight.Bold, maxLines = 1,
                                        overflow = TextOverflow.Ellipsis)
                                    Spacer(Modifier.height(2.dp))
                                    Text(c.category, color = Palette.Faint, fontSize = 12.sp, maxLines = 1)
                                    if (c.molarMass > 0) {
                                        Spacer(Modifier.height(8.dp))
                                        TagChip("M = ${trimNum(c.molarMass)} g·mol⁻¹")
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        if (ChemData.experiments.isNotEmpty()) {
            item {
                SectionTitle("常用实验", Modifier.padding(horizontal = 20.dp),
                    trailing = "共 ${ChemData.experiments.size} 个")
            }
            itemsIndexed(ChemData.experiments.take(6), key = { _, e -> e.id }) { i, e ->
                Box(Modifier.padding(horizontal = 20.dp)) {
                    StaggeredIn(i) {
                        ExperimentRow(e, onClick = { navigate(Route.ExperimentDetail(e.id)) })
                    }
                }
            }
        }
    }
}

@Composable
private fun HeroStat(value: String, label: String) {
    Column(
        Modifier.clip(RoundedCornerShape(14.dp))
            .background(Color.White.copy(alpha = 0.18f))
            .padding(horizontal = 12.dp, vertical = 8.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text(value, color = Color.White, fontSize = 17.sp, fontWeight = FontWeight.ExtraBold)
        Text(label, color = Color.White.copy(alpha = 0.85f), fontSize = 11.sp)
    }
}

fun trimNum(v: Double): String =
    if (v == v.toLong().toDouble()) v.toLong().toString()
    else String.format("%.3f", v).trimEnd('0').trimEnd('.')
