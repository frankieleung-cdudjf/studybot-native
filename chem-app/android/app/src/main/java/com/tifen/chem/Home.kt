package com.tifen.chem

import androidx.compose.foundation.background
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

@Composable
fun HomeScreen(navigate: (Route) -> Unit) {
    var query by remember { mutableStateOf("") }
    val searchResults = remember(query) {
        if (query.isBlank()) emptyList()
        else ChemData.compounds.filter {
            it.name.contains(query, true) || it.formula.contains(query, true) ||
                it.english.contains(query, true)
        }.take(8)
    }
    val entries = listOf(
        GridEntry("化合物查询", "${ChemData.compounds.size} 种物质", Icons.Filled.Science,
            listOf(Color(0xFF0D9488), Color(0xFF2DD4BF)), Route.Compounds),
        GridEntry("实验方法", "${ChemData.experiments.size} 个实验", Icons.Outlined.Biotech,
            listOf(Color(0xFF2563EB), Color(0xFF38BDF8)), Route.Experiments),
        GridEntry("反应方程式", "${ChemData.reactions.size} 条方程式", Icons.Filled.CompareArrows,
            listOf(Color(0xFF7C3AED), Color(0xFFC084FC)), Route.Reactions),
        GridEntry("计算工具箱", "18 个工具 · 带步骤", Icons.Filled.Calculate,
            listOf(Color(0xFFD97706), Color(0xFFFBBF24)), Route.Calculator),
        GridEntry("元素周期表", "${ChemData.elements.size} 种元素", Icons.Filled.GridView,
            listOf(Color(0xFFDB2777), Color(0xFFF472B6)), Route.Periodic),
        GridEntry("我的收藏", "${Favorites.totalCount()} 条收藏", Icons.Filled.Favorite,
            listOf(Color(0xFFDC2626), Color(0xFFF87171)), Route.Favorites),
        GridEntry("分子晶体3D", "${MoleculeCatalog.all.size} 个模型", Icons.Filled.Science,
            listOf(Color(0xFF0D9488), Color(0xFF5EEAD4)), Route.MoleculeLab),
        GridEntry("虚拟实验", "8 模拟 + 111 实验3D", Icons.Outlined.Biotech,
            listOf(Color(0xFF7C3AED), Color(0xFFC084FC)), Route.VirtualLab)
    )

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(bottom = 24.dp),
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
                    Text("化境 ChemRealm", color = Color.White, fontSize = 27.sp, fontWeight = FontWeight.ExtraBold)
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
                CapsuleSearch(query, { query = it }, "搜化合物：名称 / 化学式 / 英文名")
                if (query.isNotBlank()) {
                    Spacer(Modifier.height(10.dp))
                    if (searchResults.isEmpty()) {
                        Text("没有找到「$query」相关化合物", color = Palette.Muted, fontSize = 14.sp)
                    } else {
                        searchResults.forEachIndexed { i, c ->
                            StaggeredIn(i) {
                                CompoundRow(c, onClick = { navigate(Route.CompoundDetail(c.id)) })
                            }
                            Spacer(Modifier.height(8.dp))
                        }
                    }
                }
            }
        }
        item {
            Column(Modifier.padding(horizontal = 20.dp)) {
                SectionTitle("功能入口")
                Spacer(Modifier.height(12.dp))
                entries.chunked(3).forEach { rowEntries ->
                    Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                        rowEntries.forEach { entry ->
                            Box(Modifier.weight(1f)) {
                                PressableCard(
                                    onClick = { navigate(entry.route) },
                                    modifier = Modifier.fillMaxWidth(),
                                    corner = 22,
                                    contentPadding = PaddingValues(14.dp)
                                ) {
                                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                        Box(
                                            Modifier.size(52.dp).clip(RoundedCornerShape(16.dp))
                                                .background(Brush.linearGradient(entry.colors)),
                                            contentAlignment = Alignment.Center
                                        ) {
                                            Icon(entry.icon, contentDescription = entry.title,
                                                tint = Color.White, modifier = Modifier.size(27.dp))
                                        }
                                        Spacer(Modifier.height(9.dp))
                                        Text(entry.title, color = Palette.TextMain, fontSize = 14.sp,
                                            fontWeight = FontWeight.Bold, maxLines = 1)
                                        Spacer(Modifier.height(2.dp))
                                        Text(entry.subtitle, color = Palette.Faint, fontSize = 11.sp, maxLines = 1)
                                    }
                                }
                            }
                        }
                        repeat(3 - rowEntries.size) { Spacer(Modifier.weight(1f)) }
                    }
                    Spacer(Modifier.height(12.dp))
                }
            }
        }
        item {
            // 计算公式 + 知识点横幅
            Row(
                Modifier.padding(horizontal = 20.dp),
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Box(Modifier.weight(1f)) {
                    PressableCard(
                        onClick = { navigate(Route.Formulas) },
                        modifier = Modifier.fillMaxWidth(),
                        corner = 22,
                        brush = Brush.linearGradient(listOf(Color(0xFF134E4A), Color(0xFF0F766E))),
                        contentPadding = PaddingValues(16.dp)
                    ) {
                        Column {
                            Icon(Icons.Filled.Functions, contentDescription = "计算公式",
                                tint = Palette.Mint, modifier = Modifier.size(26.dp))
                            Spacer(Modifier.height(8.dp))
                            Text("计算公式", color = Color.White, fontSize = 16.sp, fontWeight = FontWeight.Bold)
                            Text("${ChemData.formulas.size} 条公式速查", color = Color.White.copy(alpha = 0.8f), fontSize = 12.sp)
                        }
                    }
                }
                Box(Modifier.weight(1f)) {
                    PressableCard(
                        onClick = { navigate(Route.Knowledge) },
                        modifier = Modifier.fillMaxWidth(),
                        corner = 22,
                        brush = Brush.linearGradient(listOf(Color(0xFF1E3A5F), Color(0xFF2563EB))),
                        contentPadding = PaddingValues(16.dp)
                    ) {
                        Column {
                            Icon(Icons.AutoMirrored.Filled.MenuBook, contentDescription = "知识点",
                                tint = Color(0xFFBFDBFE), modifier = Modifier.size(26.dp))
                            Spacer(Modifier.height(8.dp))
                            Text("知识点", color = Color.White, fontSize = 16.sp, fontWeight = FontWeight.Bold)
                            Text("按册 · 章 · 考点梳理", color = Color.White.copy(alpha = 0.8f), fontSize = 12.sp)
                        }
                    }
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
                                        TagChip("M = ${trimNum(c.molarMass)} g/mol")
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
