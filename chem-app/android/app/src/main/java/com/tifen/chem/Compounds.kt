package com.tifen.chem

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
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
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
                    Text(c.name, color = Palette.TextMain, fontSize = 17.sp, fontWeight = FontWeight.Bold)
                    Spacer(Modifier.size(8.dp))
                    Text(subFormula(c.formula), color = Palette.Mint, fontSize = 15.sp, fontWeight = FontWeight.Bold)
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
                item { Spacer(Modifier.height(16.dp)) }
            }
        }
    }
}

@Composable
fun CompoundDetailScreen(id: String) {
    val c = ChemData.compounds.firstOrNull { it.id == id }
    if (c == null) {
        EmptyState("未找到该化合物")
        return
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
                            fontSize = 34.sp, fontWeight = FontWeight.ExtraBold)
                        Spacer(Modifier.height(4.dp))
                        Text(c.name, color = androidx.compose.ui.graphics.Color.White,
                            fontSize = 20.sp, fontWeight = FontWeight.Bold)
                        if (c.english.isNotBlank()) {
                            Text(c.english, color = androidx.compose.ui.graphics.Color.White.copy(alpha = 0.85f),
                                fontSize = 14.sp)
                        }
                        Spacer(Modifier.height(10.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            if (c.category.isNotBlank()) TagChip(c.category, androidx.compose.ui.graphics.Color.White)
                            if (c.molarMass > 0) TagChip("摩尔质量 ${trimNum(c.molarMass)} g/mol",
                                androidx.compose.ui.graphics.Color.White)
                        }
                    }
                    FavStar(c.id in Favorites.compounds, { Favorites.toggleCompound(c.id) })
                }
            }
        }
        item {
            PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                Column {
                    InfoBlock("外观", c.appearance)
                    InfoBlock("性质", c.properties)
                    InfoBlock("用途", c.uses)
                    InfoBlock("危害与防护", c.hazards)
                }
            }
        }
        if (c.examPoints.isNotEmpty()) {
            item {
                PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                    BulletBlock("高考要点", c.examPoints)
                }
            }
        }
        if (c.relatedReactions.isNotEmpty()) {
            item {
                PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                    Column {
                        Text("相关反应", color = Palette.Mint, fontSize = 14.sp, fontWeight = FontWeight.Bold)
                        Spacer(Modifier.height(6.dp))
                        c.relatedReactions.forEach { eq ->
                            Text(subFormula(eq), color = Palette.TextMain, fontSize = 15.sp,
                                lineHeight = 24.sp, modifier = Modifier.padding(vertical = 3.dp))
                        }
                    }
                }
            }
        }
        item { Spacer(Modifier.height(16.dp)) }
    }
}
