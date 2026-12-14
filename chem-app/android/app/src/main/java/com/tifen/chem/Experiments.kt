package com.tifen.chem

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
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
fun ExperimentRow(e: Experiment, onClick: () -> Unit) {
    PressableCard(onClick = onClick, corner = 20, contentPadding = PaddingValues(16.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(e.name, color = Palette.TextMain, fontSize = 16.sp, fontWeight = FontWeight.Bold,
                    maxLines = 2, overflow = TextOverflow.Ellipsis)
                Spacer(Modifier.height(5.dp))
                Row(verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    if (e.category.isNotBlank()) TagChip(e.category)
                    LevelStars(e.level.coerceIn(0, 5))
                }
                if (e.purpose.isNotBlank()) {
                    Spacer(Modifier.height(6.dp))
                    Text(e.purpose, color = Palette.Muted, fontSize = 13.sp, maxLines = 2,
                        overflow = TextOverflow.Ellipsis, lineHeight = 18.sp)
                }
            }
            FavStar(e.id in Favorites.experiments, { Favorites.toggleExperiment(e.id) })
        }
    }
}

@Composable
fun ExperimentsScreen(navigate: (Route) -> Unit) {
    var query by remember { mutableStateOf("") }
    var category by remember { mutableStateOf("全部") }
    val categories = remember {
        listOf("全部") + ChemData.experiments.map { it.category }
            .filter { it.isNotBlank() }.distinct()
    }
    val filtered = remember(query, category) {
        ChemData.experiments.filter { e ->
            (category == "全部" || e.category == category) &&
                (query.isBlank() || e.name.contains(query, true) ||
                    e.category.contains(query, true) || e.purpose.contains(query, true))
        }
    }
    Column(Modifier.fillMaxSize()) {
        ScreenHeader("实验方法", "共 ${ChemData.experiments.size} 个 · 当前 ${filtered.size} 个")
        Box(Modifier.padding(horizontal = 20.dp)) {
            PressableCard(onClick = { navigate(Route.Experiment3DHub) }, corner = 22,
                brush = Palette.HeroGradient, contentPadding = PaddingValues(16.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text("全部实验 3D 装置（${Experiment3DCatalog.coveredCount}/${ChemData.experiments.size}）",
                            color = androidx.compose.ui.graphics.Color.White, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold)
                        Spacer(Modifier.height(4.dp))
                        Text("逐件仪器建模 · 自由视角 · 步骤动画 · 现象粒子 · 参数可调",
                            color = androidx.compose.ui.graphics.Color.White.copy(alpha = 0.9f), fontSize = 12.sp)
                    }
                    Text("›", color = androidx.compose.ui.graphics.Color.White, fontSize = 24.sp)
                }
            }
        }
        Spacer(Modifier.height(12.dp))
        Row(Modifier.padding(horizontal = 20.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Box(Modifier.weight(1f)) {
                PressableCard(onClick = { navigate(Route.MoleculeLab) }, corner = 20,
                    brush = androidx.compose.ui.graphics.Brush.linearGradient(
                        listOf(androidx.compose.ui.graphics.Color(0xFF16A34A), androidx.compose.ui.graphics.Color(0xFF4ADE80))),
                    contentPadding = PaddingValues(14.dp)) {
                    Text("分子晶体 3D", color = androidx.compose.ui.graphics.Color.White,
                        fontSize = 15.sp, fontWeight = FontWeight.ExtraBold)
                }
            }
            Box(Modifier.weight(1f)) {
                PressableCard(onClick = { navigate(Route.VirtualLab) }, corner = 20,
                    brush = androidx.compose.ui.graphics.Brush.linearGradient(
                        listOf(androidx.compose.ui.graphics.Color(0xFF7C3AED), androidx.compose.ui.graphics.Color(0xFFC084FC))),
                    contentPadding = PaddingValues(14.dp)) {
                    Text("虚拟实验模拟", color = androidx.compose.ui.graphics.Color.White,
                        fontSize = 15.sp, fontWeight = FontWeight.ExtraBold)
                }
            }
        }
        Spacer(Modifier.height(12.dp))
        Box(Modifier.padding(horizontal = 20.dp)) {
            CapsuleSearch(query, { query = it }, "搜实验名称 / 目的")
        }
        Spacer(Modifier.height(12.dp))
        CategoryCapsules(categories, category, { category = it })
        Spacer(Modifier.height(12.dp))
        if (filtered.isEmpty()) {
            EmptyState(if (ChemData.experiments.isEmpty()) "实验数据加载中或暂无数据" else "没有符合条件的实验")
        } else {
            LazyColumn(
                contentPadding = PaddingValues(horizontal = 20.dp, vertical = 4.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                itemsIndexed(filtered, key = { _, e -> e.id }) { i, e ->
                    StaggeredIn(i) {
                        ExperimentRow(e, onClick = { navigate(Route.ExperimentDetail(e.id)) })
                    }
                }
                item { Spacer(Modifier.height(16.dp)) }
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun ExperimentDetailScreen(id: String, navigate: (Route) -> Unit = {}) {
    val e = ChemData.experiments.firstOrNull { it.id == id }
    if (e == null) {
        EmptyState("未找到该实验")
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
                        Text(e.name, color = androidx.compose.ui.graphics.Color.White,
                            fontSize = 23.sp, fontWeight = FontWeight.ExtraBold, lineHeight = 30.sp)
                        Spacer(Modifier.height(10.dp))
                        Row(verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                            if (e.category.isNotBlank()) {
                                TagChip(e.category, androidx.compose.ui.graphics.Color.White)
                            }
                            LevelStars(e.level.coerceIn(0, 5))
                            Text("难度 ${e.level.coerceIn(0, 5)}/5",
                                color = androidx.compose.ui.graphics.Color.White.copy(alpha = 0.9f),
                                fontSize = 12.sp)
                        }
                    }
                    FavStar(e.id in Favorites.experiments, { Favorites.toggleExperiment(e.id) })
                }
            }
        }
        item {
            PressableCard(onClick = { navigate(Route.Experiment3D(e.id)) }, corner = 22,
                brush = Palette.HeroGradient, contentPadding = PaddingValues(16.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text("打开本实验 3D 装置", color = androidx.compose.ui.graphics.Color.White,
                            fontSize = 17.sp, fontWeight = FontWeight.ExtraBold)
                        Spacer(Modifier.height(4.dp))
                        Text("${e.apparatus.size} 件仪器逐件建模 · ${e.steps.size} 步动画 · 参数可调",
                            color = androidx.compose.ui.graphics.Color.White.copy(alpha = 0.9f), fontSize = 12.sp)
                    }
                    Text("▶", color = androidx.compose.ui.graphics.Color.White, fontSize = 22.sp)
                }
            }
        }
        item {
            PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                Column {
                    InfoBlock("实验目的", e.purpose)
                    InfoBlock("实验原理", subFormula(e.principle))
                    if (e.apparatus.isNotEmpty()) {
                        Spacer(Modifier.height(6.dp))
                        Text("仪器与药品", color = Palette.Mint, fontSize = 14.sp, fontWeight = FontWeight.Bold)
                        Spacer(Modifier.height(8.dp))
                        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            e.apparatus.forEach { TagChip(subFormula(it)) }
                        }
                        Spacer(Modifier.height(6.dp))
                    }
                    BulletBlock("实验步骤", e.steps.map { subFormula(it) }, numbered = true)
                    InfoBlock("实验现象", subFormula(e.phenomena))
                    InfoBlock("实验结论", subFormula(e.conclusion))
                }
            }
        }
        if (e.errors.isNotBlank() || e.safety.isNotBlank()) {
            item {
                PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                    Column {
                        InfoBlock("误差分析", e.errors)
                        InfoBlock("安全注意", e.safety)
                    }
                }
            }
        }
        if (e.examPoints.isNotEmpty()) {
            item {
                PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                    BulletBlock("高考考点", e.examPoints.map { subFormula(it) })
                }
            }
        }
        item { Spacer(Modifier.height(16.dp)) }
    }
}
