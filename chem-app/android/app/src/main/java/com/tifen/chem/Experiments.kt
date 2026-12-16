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
            PressableCard(onClick = { navigate(Route.DiyHub) }, corner = 20,
                contentPadding = PaddingValues(horizontal = 16.dp, vertical = 12.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text("DIY 实验台", color = Palette.TextMain,
                            fontSize = 15.sp, fontWeight = FontWeight.ExtraBold)
                        Text("7 大类 · ${ParityData.diyByExperiment.size} 个实验自己搭，选错看后果",
                            color = Palette.Muted, fontSize = 12.sp)
                    }
                    Text("›", color = Palette.Teal, fontSize = 22.sp)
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
                item { Spacer(Modifier.height(32.dp)) }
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
                        FlowRow(verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(10.dp),
                            verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            if (e.category.isNotBlank()) {
                                TagChip(e.category, androidx.compose.ui.graphics.Color.White)
                            }
                            LevelStars(e.level.coerceIn(0, 5))
                            Text("难度 ${e.level.coerceIn(0, 5)}/5",
                                color = androidx.compose.ui.graphics.Color.White.copy(alpha = 0.9f),
                                fontSize = 12.sp, maxLines = 1, softWrap = false)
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
        item { ExperimentEquationCard(e, navigate = navigate) }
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
        // 考场视角全解析（详情下方专门区域，五段完整）
        item { ExamAnalysisSection(e.id) }
        // DIY 紧凑入口（不占大片）
        item {
            PressableCard(onClick = { navigate(Route.DiyBuild(e.id)) }, corner = 20,
                contentPadding = PaddingValues(horizontal = 16.dp, vertical = 12.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text("自己搭这个实验（DIY）", color = Palette.TextMain,
                            fontSize = 15.sp, fontWeight = FontWeight.ExtraBold)
                        Text("选器材与试剂、调条件，选错看后果，微观粒子同步看",
                            color = Palette.Muted, fontSize = 12.sp)
                    }
                    Text("›", color = Palette.Teal, fontSize = 22.sp)
                }
            }
        }
        item {
            QuestionSection(
                keywords = listOf(e.name, e.category) + e.apparatus + e.examPoints,
                title = "例题精练 · 本实验"
            )
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}

/**
 * 实验图示下方的方程式卡：完整方程式（条件上等号）+ 离子方程式 + 现象对应。
 * 数据字段优先，缺失时用精选兜底（ExperimentEquations.kt）；纯物理实验明确说明无反应。
 */
@Composable
fun ExperimentEquationCard(
    e: Experiment, progress: Float? = null,
    navigate: ((Route) -> Unit)? = null
) {
    val info = androidx.compose.runtime.remember(e.id, e.equations.size) {
        experimentEquationInfo(e)
    }
    PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
        Column {
            Text("完整方程式 · 离子方程式 · 现象对应", color = Palette.Mint,
                fontSize = 16.sp, fontWeight = FontWeight.ExtraBold, maxLines = 1,
                overflow = TextOverflow.Ellipsis)
            Spacer(Modifier.height(8.dp))
            if (info.equations.isEmpty()) {
                Text("本实验无化学方程式（物理过程/观察类），亦无离子方程式。",
                    color = Palette.Muted, fontSize = 14.sp)
            } else {
                info.equations.forEachIndexed { i, r ->
                    if (i > 0) Spacer(Modifier.height(4.dp))
                    EquationText(r.equation, r.condition, Modifier.fillMaxWidth(), fontSize = 16f)
                    IonicEquationBlock(r.equation, r.condition, r.ionicEquation, compact = true)
                    if (navigate != null) {
                        Spacer(Modifier.height(6.dp))
                        Reaction3DChip(r.equation, r.condition, navigate = navigate)
                    }
                    if (r.note.isNotBlank()) {
                        Text(subFormula(r.note), color = Palette.Muted, fontSize = 13.sp,
                            lineHeight = 19.sp)
                    }
                }
            }
            // 精选离子式中与逐条推导重复的不再重复展示
            val derivedIonics = info.equations.map {
                ionicInfo(it.equation, it.condition, it.ionicEquation).equation
            }.toSet()
            val ionics = info.ionicEquations.filter { ion ->
                ion !in derivedIonics &&
                    info.equations.none { it.ionicEquation == ion }
            }
            if (ionics.isNotEmpty()) {
                Spacer(Modifier.height(8.dp))
                Text("离子方程式", color = Palette.Mint, fontSize = 14.sp, fontWeight = FontWeight.Bold)
                Spacer(Modifier.height(4.dp))
                ionics.forEach { ion ->
                    IonicEquationText(ion, Modifier.fillMaxWidth(), fontSize = 15f)
                    Spacer(Modifier.height(2.dp))
                }
            }
            if (info.phenomenonNote.isNotBlank()) {
                Spacer(Modifier.height(8.dp))
                Text("现象对应", color = Palette.Amber, fontSize = 14.sp, fontWeight = FontWeight.Bold)
                Spacer(Modifier.height(3.dp))
                Text(subFormula(info.phenomenonNote), color = Palette.TextMain,
                    fontSize = 14.sp, lineHeight = 21.sp)
            }
            if (progress != null) {
                Spacer(Modifier.height(8.dp))
                val stage = when {
                    progress < 0.3f -> "当前阶段：反应刚开始，现象逐渐显现（进度 ${(progress * 100).toInt()}%）"
                    progress < 0.75f -> "当前阶段：反应进行中，现象最明显（进度 ${(progress * 100).toInt()}%）"
                    progress < 0.98f -> "当前阶段：接近终点，现象趋于稳定（进度 ${(progress * 100).toInt()}%）"
                    else -> "当前阶段：反应完成，记录现象与结论（进度 100%）"
                }
                Text(stage, color = Palette.Teal, fontSize = 13.sp, fontWeight = FontWeight.Bold)
            }
        }
    }
}
