package com.tifen.chem

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

fun categoryColor(category: String): Color = when {
    category.contains("碱金属") -> Color(0xFFF87171)
    category.contains("碱土") -> Color(0xFFFB923C)
    category.contains("过渡") -> Color(0xFFFACC15)
    category.contains("卤") -> Color(0xFF4ADE80)
    category.contains("稀有") || category.contains("惰性") || category.contains("贵气体") -> Color(0xFF38BDF8)
    category.contains("镧") -> Color(0xFFF472B6)
    category.contains("锕") -> Color(0xFFC084FC)
    category.contains("类金属") || category.contains("半金属") || category.contains("准金属") -> Color(0xFF2DD4BF)
    category.contains("非金属") -> Color(0xFF34D399)
    category.contains("金属") -> Color(0xFF94A3B8)
    else -> Color(0xFF64748B)
}

private fun isLanthanide(e: ChemElement) = e.z in 57..71 || e.category.contains("镧")
private fun isActinide(e: ChemElement) = e.z in 89..103 || e.category.contains("锕")

@Composable
fun PeriodicScreen(navigate: (Route) -> Unit) {
    var query by remember { mutableStateOf("") }
    val elements = ChemData.elements
    val matched = remember(query) {
        if (query.isBlank()) null
        else elements.filter {
            it.symbol.equals(query, true) || it.name.contains(query) ||
                it.english.contains(query, true) || it.z.toString() == query.trim()
        }.map { it.z }.toSet()
    }
    val legend = remember {
        elements.map { it.category }.filter { it.isNotBlank() }.distinct()
    }

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item { ScreenHeader("元素周期表", "共 ${elements.size} 种元素 · 点按格子看详情") }
        item {
            Box(Modifier.padding(horizontal = 20.dp)) {
                CapsuleSearch(query, { query = it }, "搜元素：符号 / 名称 / 原子序数")
            }
        }
        if (elements.isEmpty()) {
            item { EmptyState("元素数据加载中或暂无数据") }
        } else {
            item {
                Box(Modifier.padding(horizontal = 10.dp)) {
                    PeriodicGrid(elements, matched) { z -> navigate(Route.ElementDetail(z)) }
                }
            }
            if (legend.isNotEmpty()) {
                item {
                    Column(Modifier.padding(horizontal = 20.dp)) {
                        SectionTitle("分类图例")
                        Spacer(Modifier.height(10.dp))
                        legend.chunked(3).forEach { row ->
                            Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                                row.forEach { cat ->
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Box(Modifier.size(12.dp).clip(RoundedCornerShape(3.dp))
                                            .background(categoryColor(cat)))
                                        Spacer(Modifier.size(5.dp))
                                        Text(cat, color = Palette.Muted, fontSize = 12.sp)
                                    }
                                }
                            }
                            Spacer(Modifier.height(8.dp))
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun PeriodicGrid(
    elements: List<ChemElement>,
    highlighted: Set<Int>?,
    onTap: (Int) -> Unit
) {
    // 主表：period 1..7 × group 1..18；镧系/锕系单独两行
    val main = elements.filter { !isLanthanide(it) && !isActinide(it) }
        .associateBy { it.period to it.group }
    val lanthanides = elements.filter { isLanthanide(it) }.sortedBy { it.z }
    val actinides = elements.filter { isActinide(it) }.sortedBy { it.z }

    BoxWithConstraints(Modifier.fillMaxWidth()) {
        val cell = maxWidth / 18f
        Column {
            for (period in 1..7) {
                Row {
                    for (group in 1..18) {
                        val e = main[period to group]
                        Box(Modifier.size(cell).padding(1.dp)) {
                            when {
                                e != null -> ElementCell(e, highlighted, onTap)
                                period == 6 && group == 3 && lanthanides.isNotEmpty() ->
                                    PlaceholderCell("57–71", "镧系", categoryColor("镧系"))
                                period == 7 && group == 3 && actinides.isNotEmpty() ->
                                    PlaceholderCell("89–103", "锕系", categoryColor("锕系"))
                                else -> Spacer(Modifier.fillMaxSize())
                            }
                        }
                    }
                }
            }
            if (lanthanides.isNotEmpty() || actinides.isNotEmpty()) {
                Spacer(Modifier.height(cell * 0.45f))
                listOf(lanthanides, actinides).forEach { rowElements ->
                    if (rowElements.isNotEmpty()) {
                        Row {
                            // 前两列留空，f 区从第 3 列起排
                            Spacer(Modifier.size(cell * 2f))
                            rowElements.take(15).forEach { e ->
                                Box(Modifier.size(cell).padding(1.dp)) {
                                    ElementCell(e, highlighted, onTap)
                                }
                            }
                            Spacer(Modifier.size(cell))
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun ElementCell(e: ChemElement, highlighted: Set<Int>?, onTap: (Int) -> Unit) {
    val color = categoryColor(e.category)
    val dimmed = highlighted != null && e.z !in highlighted
    val interaction = remember { MutableInteractionSource() }
    Box(
        modifier = Modifier.fillMaxSize()
            .pressScale(interaction)
            .clip(RoundedCornerShape(5.dp))
            .background(color.copy(alpha = if (dimmed) 0.10f else 0.30f))
            .clickable(interactionSource = interaction, indication = null) { onTap(e.z) }
            .padding(2.dp),
        contentAlignment = Alignment.Center
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text(
                e.z.toString(),
                color = if (dimmed) Palette.Faint else Palette.Muted,
                fontSize = 7.sp, lineHeight = 8.sp, textAlign = TextAlign.Center
            )
            Text(
                e.symbol,
                color = if (dimmed) Palette.Faint else color,
                fontSize = 12.sp, lineHeight = 14.sp,
                fontWeight = FontWeight.ExtraBold, textAlign = TextAlign.Center
            )
            Text(
                e.name,
                color = if (dimmed) Palette.Faint else Palette.TextMain,
                fontSize = 8.sp, lineHeight = 9.sp, textAlign = TextAlign.Center, maxLines = 1
            )
        }
    }
}

@Composable
private fun PlaceholderCell(range: String, label: String, color: Color) {
    Box(
        Modifier.fillMaxSize().clip(RoundedCornerShape(5.dp))
            .background(color.copy(alpha = 0.16f)).padding(2.dp),
        contentAlignment = Alignment.Center
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text(range, color = Palette.Muted, fontSize = 6.sp, lineHeight = 7.sp,
                textAlign = TextAlign.Center)
            Text(label, color = color, fontSize = 9.sp, lineHeight = 11.sp,
                fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
        }
    }
}

@Composable
fun ElementDetailScreen(z: Int, navigate: (Route) -> Unit) {
    val e = ChemData.elements.firstOrNull { it.z == z }
    if (e == null) {
        EmptyState("未找到该元素")
        return
    }
    val color = categoryColor(e.category)
    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            PressableCard(onClick = {}, corner = 26,
                brush = androidx.compose.ui.graphics.Brush.linearGradient(
                    listOf(color.copy(alpha = 0.55f), Palette.Surface)
                ),
                contentPadding = PaddingValues(22.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        Modifier.size(92.dp).clip(RoundedCornerShape(22.dp))
                            .background(color.copy(alpha = 0.30f)),
                        contentAlignment = Alignment.Center
                    ) {
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Text(e.z.toString(), color = Palette.Muted, fontSize = 13.sp)
                            Text(e.symbol, color = color, fontSize = 36.sp,
                                fontWeight = FontWeight.ExtraBold, lineHeight = 40.sp)
                            Text(trimNum(e.mass), color = Palette.Muted, fontSize = 12.sp)
                        }
                    }
                    Spacer(Modifier.size(18.dp))
                    Column(Modifier.weight(1f)) {
                        Text(e.name, color = Palette.TextMain, fontSize = 26.sp,
                            fontWeight = FontWeight.ExtraBold)
                        if (e.english.isNotBlank()) {
                            Text(e.english, color = Palette.Muted, fontSize = 15.sp)
                        }
                        Spacer(Modifier.height(8.dp))
                        if (e.category.isNotBlank()) TagChip(e.category, color)
                    }
                }
            }
        }
        item {
            PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                Column {
                    InfoBlock("原子序数", e.z.toString())
                    InfoBlock("相对原子质量", if (e.mass > 0) trimNum(e.mass) else "")
                    InfoBlock("周期 / 族", buildString {
                        if (e.period > 0) append("第 ${e.period} 周期")
                        if (e.group > 0) {
                            if (isNotEmpty()) append(" · ")
                            append("第 ${e.group} 族")
                        }
                    })
                    InfoBlock("电子排布", e.electronConfig)
                    InfoBlock("性质", e.properties)
                }
            }
        }
        item {
            // 相邻元素快捷跳转
            val prev = ChemData.elements.firstOrNull { it.z == z - 1 }
            val next = ChemData.elements.firstOrNull { it.z == z + 1 }
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                if (prev != null) {
                    Box(Modifier.weight(1f)) {
                        PressableCard(onClick = { navigate(Route.ElementDetail(prev.z)) },
                            corner = 18, contentPadding = PaddingValues(14.dp)) {
                            Text("← ${prev.z} ${prev.symbol} ${prev.name}",
                                color = Palette.Muted, fontSize = 14.sp)
                        }
                    }
                }
                if (next != null) {
                    Box(Modifier.weight(1f)) {
                        PressableCard(onClick = { navigate(Route.ElementDetail(next.z)) },
                            corner = 18, contentPadding = PaddingValues(14.dp)) {
                            Text("${next.z} ${next.symbol} ${next.name} →",
                                color = Palette.Muted, fontSize = 14.sp)
                        }
                    }
                }
            }
        }
        item { Spacer(Modifier.height(16.dp)) }
    }
}
