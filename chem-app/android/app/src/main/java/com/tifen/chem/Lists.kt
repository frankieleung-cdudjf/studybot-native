package com.tifen.chem

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.spring
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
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
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ExpandLess
import androidx.compose.material.icons.filled.ExpandMore
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

// ---------- 反应方程式 ----------

@Composable
fun ReactionCard(r: Reaction, navigate: (Route) -> Unit = {}) {
    PressableCard(onClick = { navigate(Route.ReactionDetail(r.equation, r.condition)) }, corner = 20, contentPadding = PaddingValues(16.dp)) {
        Row(verticalAlignment = Alignment.Top) {
            Column(Modifier.weight(1f)) {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    if (r.category.isNotBlank()) TagChip(r.category)
                    if (r.type.isNotBlank()) TagChip(r.type, Palette.Amber)
                }
                Spacer(Modifier.height(8.dp))
                // 课本规范：条件在等号上方（加热=△），不再另起一行重复写条件
                EquationText(r.equation, r.condition, Modifier.fillMaxWidth(), fontSize = 17f)
                if (r.ionicEquation.isNotBlank()) {
                    Spacer(Modifier.height(4.dp))
                    Row(verticalAlignment = Alignment.Top) {
                        Text("离子：", color = Palette.Faint, fontSize = 13.sp,
                            maxLines = 1, softWrap = false)
                        IonicEquationText(r.ionicEquation, Modifier.weight(1f), fontSize = 14f)
                    }
                }
                if (r.description.isNotBlank()) {
                    Spacer(Modifier.height(5.dp))
                    Text(r.description, color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp)
                }
                if (r.examPoints.isNotEmpty()) {
                    Spacer(Modifier.height(6.dp))
                    r.examPoints.forEach {
                        Text("• ${subFormula(it)}", color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp)
                    }
                }
            }
            FavStar(r.id in Favorites.reactions, { Favorites.toggleReaction(r.id) })
        }
    }
}

@Composable
fun ReactionsScreen(navigate: (Route) -> Unit = {}) {
    var query by remember { mutableStateOf("") }
    var category by remember { mutableStateOf("全部") }
    var type by remember { mutableStateOf("全部类型") }
    val categories = remember {
        listOf("全部") + ChemData.reactions.map { it.category }.filter { it.isNotBlank() }.distinct()
    }
    val types = remember {
        listOf("全部类型") + ChemData.reactions.map { it.type }.filter { it.isNotBlank() }.distinct()
    }
    val filtered = remember(query, category, type) {
        ChemData.reactions.filter { r ->
            (category == "全部" || r.category == category) &&
                (type == "全部类型" || r.type == type) &&
                (query.isBlank() || r.equation.contains(query, true) ||
                    r.description.contains(query, true) || r.category.contains(query, true) ||
                    r.type.contains(query, true))
        }
    }
    Column(Modifier.fillMaxSize()) {
        ScreenHeader("反应方程式", "共 ${ChemData.reactions.size} 条 · 当前 ${filtered.size} 条 · 点卡片看配平/ΔH/例题")
        Box(Modifier.padding(horizontal = 20.dp)) {
            CapsuleSearch(query, { query = it }, "搜方程式 / 物质 / 描述")
        }
        Spacer(Modifier.height(12.dp))
        CategoryCapsules(categories, category, { category = it })
        Spacer(Modifier.height(8.dp))
        CategoryCapsules(types, type, { type = it })
        Spacer(Modifier.height(12.dp))
        if (filtered.isEmpty()) {
            EmptyState(if (ChemData.reactions.isEmpty()) "方程式数据加载中或暂无数据" else "没有符合条件的方程式")
        } else {
            LazyColumn(
                contentPadding = PaddingValues(horizontal = 20.dp, vertical = 4.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                itemsIndexed(filtered, key = { _, r -> r.id }) { i, r ->
                    StaggeredIn(i) { ReactionCard(r, navigate) }
                }
                item { Spacer(Modifier.height(32.dp)) }
            }
        }
    }
}

// ---------- 计算公式 ----------

@Composable
fun FormulaCard(f: ChemFormula) {
    PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(16.dp)) {
        Row(verticalAlignment = Alignment.Top) {
            Column(Modifier.weight(1f)) {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalAlignment = Alignment.CenterVertically) {
                    if (f.category.isNotBlank()) TagChip(f.category)
                    Text(f.name, color = Palette.TextMain, fontSize = 16.sp, fontWeight = FontWeight.Bold)
                }
                Spacer(Modifier.height(10.dp))
                Box(
                    Modifier.fillMaxWidth()
                        .padding(vertical = 2.dp)
                ) {
                    ChemText(f.expression, color = Palette.Mint, fontSize = 19.sp,
                        fontWeight = FontWeight.ExtraBold, lineHeight = 28.sp, centered = true,
                        modifier = Modifier.fillMaxWidth())
                }
                if (f.variables.isNotEmpty()) {
                    Spacer(Modifier.height(6.dp))
                    f.variables.forEach {
                        Row { Text("• ", color = Palette.Muted, fontSize = 13.sp)
                            ChemText(it, color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp,
                                modifier = Modifier.weight(1f)) }
                    }
                }
                if (f.note.isNotBlank()) {
                    Spacer(Modifier.height(6.dp))
                    Row { Text("注意：", color = Palette.Amber, fontSize = 13.sp)
                        ChemText(f.note, color = Palette.Amber, fontSize = 13.sp, lineHeight = 19.sp,
                            modifier = Modifier.weight(1f)) }
                }
                if (f.example.isNotBlank()) {
                    Spacer(Modifier.height(6.dp))
                    Row { Text("例：", color = Palette.Muted, fontSize = 13.sp)
                        ChemText(f.example, color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp,
                            modifier = Modifier.weight(1f)) }
                }
            }
            FavStar(f.id in Favorites.formulas, { Favorites.toggleFormula(f.id) })
        }
    }
}

@Composable
fun FormulasScreen() {
    var query by remember { mutableStateOf("") }
    var category by remember { mutableStateOf("全部") }
    val categories = remember {
        listOf("全部") + ChemData.formulas.map { it.category }.filter { it.isNotBlank() }.distinct()
    }
    val filtered = remember(query, category) {
        ChemData.formulas.filter { f ->
            (category == "全部" || f.category == category) &&
                (query.isBlank() || f.name.contains(query, true) ||
                    ChemTextParser.stripMarkup(f.expression).contains(ChemTextParser.stripMarkup(query), true) || f.category.contains(query, true))
        }
    }
    Column(Modifier.fillMaxSize()) {
        ScreenHeader("计算公式", "共 ${ChemData.formulas.size} 条 · 当前 ${filtered.size} 条")
        Box(Modifier.padding(horizontal = 20.dp)) {
            CapsuleSearch(query, { query = it }, "搜公式名称，如「物质的量」")
        }
        Spacer(Modifier.height(12.dp))
        CategoryCapsules(categories, category, { category = it })
        Spacer(Modifier.height(12.dp))
        if (filtered.isEmpty()) {
            EmptyState(if (ChemData.formulas.isEmpty()) "公式数据加载中或暂无数据" else "没有符合条件的公式")
        } else {
            LazyColumn(
                contentPadding = PaddingValues(horizontal = 20.dp, vertical = 4.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                itemsIndexed(filtered, key = { _, f -> f.id }) { i, f ->
                    StaggeredIn(i) { FormulaCard(f) }
                }
                item { Spacer(Modifier.height(32.dp)) }
            }
        }
    }
}

// ---------- 知识点：册 → 章 → 考点 ----------

@Composable
fun KnowledgeScreen() {
    var query by remember { mutableStateOf("") }
    val books = remember { ChemData.knowledge.map { it.book }.distinct() }
    var expandedBook by remember { mutableStateOf<String?>(books.firstOrNull()) }
    var expandedChapter by remember { mutableStateOf<String?>(null) }
    var expandedPoint by remember { mutableStateOf<String?>(null) }

    val searching = query.isNotBlank()
    val searchHits = remember(query) {
        if (!searching) emptyList()
        else ChemData.knowledge.flatMap { ch ->
            ch.points.filter {
                it.name.contains(query, true) || it.summary.contains(query, true) ||
                    it.keyPoints.any { k -> k.contains(query, true) }
            }.map { ch to it }
        }
    }

    Column(Modifier.fillMaxSize()) {
        ScreenHeader("知识点", "按册 · 章 · 考点三级梳理")
        Box(Modifier.padding(horizontal = 20.dp)) {
            CapsuleSearch(query, { query = it }, "搜考点关键词")
        }
        Spacer(Modifier.height(12.dp))
        if (ChemData.knowledge.isEmpty()) {
            EmptyState("知识点数据加载中或暂无数据")
            return@Column
        }
        if (searching) {
            if (searchHits.isEmpty()) {
                EmptyState("没有找到「$query」相关考点")
            } else {
                LazyColumn(
                    contentPadding = PaddingValues(horizontal = 20.dp, vertical = 4.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    itemsIndexed(searchHits, key = { i, _ -> i }) { i, (ch, point) ->
                        StaggeredIn(i) {
                            PressableCard(onClick = {}, corner = 20,
                                contentPadding = PaddingValues(16.dp)) {
                                Column {
                                    TagChip("${ch.book} · ${ch.chapter}")
                                    Spacer(Modifier.height(8.dp))
                                    KnowledgePointBody(point)
                                }
                            }
                        }
                    }
                    item { Spacer(Modifier.height(32.dp)) }
                }
            }
            return@Column
        }
        LazyColumn(
            contentPadding = PaddingValues(horizontal = 20.dp, vertical = 4.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            items(books, key = { it }) { book ->
                val chapters = ChemData.knowledge.filter { it.book == book }
                val bookOpen = expandedBook == book
                Column {
                    PressableCard(
                        onClick = { expandedBook = if (bookOpen) null else book },
                        corner = 22,
                        brush = if (bookOpen) Palette.HeroGradient else Palette.CardGradient,
                        contentPadding = PaddingValues(18.dp)
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Column(Modifier.weight(1f)) {
                                Text(book, color = if (bookOpen) androidx.compose.ui.graphics.Color.White
                                    else Palette.TextMain,
                                    fontSize = 18.sp, fontWeight = FontWeight.ExtraBold)
                                Text("${chapters.size} 章 · ${chapters.sumOf { it.points.size }} 个考点",
                                    color = if (bookOpen) androidx.compose.ui.graphics.Color.White.copy(alpha = 0.85f)
                                    else Palette.Faint, fontSize = 12.sp)
                            }
                            Icon(
                                if (bookOpen) Icons.Filled.ExpandLess else Icons.Filled.ExpandMore,
                                contentDescription = if (bookOpen) "收起" else "展开",
                                tint = if (bookOpen) androidx.compose.ui.graphics.Color.White else Palette.Muted
                            )
                        }
                    }
                    AnimatedVisibility(
                        visible = bookOpen,
                        enter = expandVertically(spring(stiffness = 300f)) + fadeIn(),
                        exit = shrinkVertically(spring(stiffness = 300f)) + fadeOut()
                    ) {
                        Column(
                            Modifier.padding(top = 10.dp, start = 8.dp),
                            verticalArrangement = Arrangement.spacedBy(10.dp)
                        ) {
                            chapters.forEach { ch ->
                                val chKey = "$book|${ch.chapter}"
                                val chOpen = expandedChapter == chKey
                                Column {
                                    PressableCard(
                                        onClick = { expandedChapter = if (chOpen) null else chKey },
                                        corner = 18, contentPadding = PaddingValues(15.dp)
                                    ) {
                                        Row(verticalAlignment = Alignment.CenterVertically) {
                                            Text(ch.chapter, color = Palette.TextMain, fontSize = 16.sp,
                                                fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
                                            Text("${ch.points.size} 考点", color = Palette.Faint, fontSize = 12.sp)
                                            Spacer(Modifier.size(6.dp))
                                            Icon(
                                                if (chOpen) Icons.Filled.ExpandLess else Icons.Filled.ExpandMore,
                                                contentDescription = null, tint = Palette.Muted,
                                                modifier = Modifier.size(20.dp)
                                            )
                                        }
                                    }
                                    AnimatedVisibility(
                                        visible = chOpen,
                                        enter = expandVertically(spring(stiffness = 300f)) + fadeIn(),
                                        exit = shrinkVertically(spring(stiffness = 300f)) + fadeOut()
                                    ) {
                                        Column(
                                            Modifier.padding(top = 8.dp, start = 8.dp),
                                            verticalArrangement = Arrangement.spacedBy(8.dp)
                                        ) {
                                            ch.points.forEach { point ->
                                                val pKey = "$chKey|${point.name}"
                                                val pOpen = expandedPoint == pKey
                                                PressableCard(
                                                    onClick = { expandedPoint = if (pOpen) null else pKey },
                                                    corner = 16, contentPadding = PaddingValues(14.dp)
                                                ) {
                                                    Column {
                                                        Row(verticalAlignment = Alignment.CenterVertically) {
                                                            Box(Modifier.size(7.dp)
                                                                .padding(0.dp))
                                                            Text(point.name, color = Palette.Mint,
                                                                fontSize = 15.sp, fontWeight = FontWeight.Bold,
                                                                modifier = Modifier.weight(1f))
                                                            Icon(
                                                                if (pOpen) Icons.Filled.ExpandLess
                                                                else Icons.Filled.ExpandMore,
                                                                contentDescription = null, tint = Palette.Faint,
                                                                modifier = Modifier.size(18.dp)
                                                            )
                                                        }
                                                        AnimatedVisibility(
                                                            visible = pOpen,
                                                            enter = expandVertically(spring(stiffness = 300f)) + fadeIn(),
                                                            exit = shrinkVertically(spring(stiffness = 300f)) + fadeOut()
                                                        ) {
                                                            Column(Modifier.padding(top = 8.dp)) {
                                                                if (point.summary.isNotBlank()) {
                                                                    ChemText(point.summary, color = Palette.TextMain,
                                                                        fontSize = 14.sp, lineHeight = 21.sp)
                                                                }
                                                                point.keyPoints.forEach {
                                                                    Row(Modifier.padding(top = 3.dp)) {
                                                                        Text("• ", color = Palette.Muted, fontSize = 13.sp)
                                                                        ChemText(subFormula(it), color = Palette.Muted,
                                                                            fontSize = 13.sp, lineHeight = 20.sp,
                                                                            modifier = Modifier.weight(1f))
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
                    }
                }
            }
            item { Spacer(Modifier.height(32.dp)) }
        }
    }
}

@Composable
private fun KnowledgePointBody(point: KnowledgePoint) {
    Column {
        Text(point.name, color = Palette.Mint, fontSize = 16.sp, fontWeight = FontWeight.Bold)
        if (point.summary.isNotBlank()) {
            Spacer(Modifier.height(5.dp))
            ChemText(point.summary, color = Palette.TextMain, fontSize = 14.sp, lineHeight = 21.sp)
        }
        point.keyPoints.forEach {
            Row(Modifier.padding(top = 3.dp)) {
                Text("• ", color = Palette.Muted, fontSize = 13.sp)
                ChemText(subFormula(it), color = Palette.Muted, fontSize = 13.sp,
                    lineHeight = 20.sp, modifier = Modifier.weight(1f))
            }
        }
    }
}

// ---------- 收藏 ----------

@Composable
fun FavoritesScreen(navigate: (Route) -> Unit) {
    val tabs = listOf("化合物", "实验", "方程式", "公式")
    var tab by remember { mutableStateOf(tabs[0]) }
    Column(Modifier.fillMaxSize()) {
        ScreenHeader("我的收藏", "共 ${Favorites.totalCount()} 条 · 本地保存")
        CategoryCapsules(tabs, tab, { tab = it })
        Spacer(Modifier.height(12.dp))
        when (tab) {
            "化合物" -> {
                val list = ChemData.compounds.filter { it.id in Favorites.compounds }
                if (list.isEmpty()) EmptyState("还没有收藏化合物，去化合物页点星标吧")
                else LazyColumn(
                    contentPadding = PaddingValues(horizontal = 20.dp, vertical = 4.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    itemsIndexed(list, key = { _, c -> c.id }) { i, c ->
                        StaggeredIn(i) { CompoundRow(c) { navigate(Route.CompoundDetail(c.id)) } }
                    }
                    item { Spacer(Modifier.height(32.dp)) }
                }
            }
            "实验" -> {
                val list = ChemData.experiments.filter { it.id in Favorites.experiments }
                if (list.isEmpty()) EmptyState("还没有收藏实验，去实验页点星标吧")
                else LazyColumn(
                    contentPadding = PaddingValues(horizontal = 20.dp, vertical = 4.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    itemsIndexed(list, key = { _, e -> e.id }) { i, e ->
                        StaggeredIn(i) { ExperimentRow(e) { navigate(Route.ExperimentDetail(e.id)) } }
                    }
                    item { Spacer(Modifier.height(32.dp)) }
                }
            }
            "方程式" -> {
                val list = ChemData.reactions.filter { it.id in Favorites.reactions }
                if (list.isEmpty()) EmptyState("还没有收藏方程式")
                else LazyColumn(
                    contentPadding = PaddingValues(horizontal = 20.dp, vertical = 4.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    itemsIndexed(list, key = { _, r -> r.id }) { i, r ->
                        StaggeredIn(i) { ReactionCard(r, navigate) }
                    }
                    item { Spacer(Modifier.height(32.dp)) }
                }
            }
            else -> {
                val list = ChemData.formulas.filter { it.id in Favorites.formulas }
                if (list.isEmpty()) EmptyState("还没有收藏公式")
                else LazyColumn(
                    contentPadding = PaddingValues(horizontal = 20.dp, vertical = 4.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    itemsIndexed(list, key = { _, f -> f.id }) { i, f ->
                        StaggeredIn(i) { FormulaCard(f) }
                    }
                    item { Spacer(Modifier.height(32.dp)) }
                }
            }
        }
    }
}
