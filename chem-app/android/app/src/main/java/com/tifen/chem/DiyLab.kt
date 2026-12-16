package com.tifen.chem

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.Canvas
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
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material.icons.filled.Bolt
import androidx.compose.material.icons.filled.Build
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.ErrorOutline
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.filled.Science
import androidx.compose.material.icons.filled.Visibility
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedCard
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Slider
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.delay
import kotlin.math.abs
import kotlin.math.roundToInt
import kotlin.math.sin

/**
 * DIY 实验台（7 大类 / 111 实验，与 iOS 同源 diy-lab.json）：
 * 选器材·试剂·电极 → 调条件 → 开始反应；选错给出真实后果与纠错，可重选；
 * 宏观搭建 ↔ 微观粒子切换；点一下揭晓。
 *
 * 现代安卓交互：Material3 原生控件（Card/FilterChip/RadioButton/Slider/
 * Switch/Button），点选为主、无横向拖拽手势，不与系统边缘返回手势冲突；
 * 字体走 MaterialTheme.typography 随系统缩放，无固定高度裁切；
 * 颜色走 Palette（跟随系统/浅色/深色三档）。
 * 3D 接口：本页微观为 2D 粒子动画 + 粒子身份/轨迹标注；装置 3D 走既有
 * Route.Experiment3D（GL 引擎，线 A 修复范围），入口在搭建页顶部。
 */

// ---------- 入口：七大类 ----------

@Composable
fun DiyHubScreen(navigate: (Route) -> Unit) {
    val categories = ParityData.diyCategories
    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            Column {
                Text(
                    "DIY 实验台",
                    style = MaterialTheme.typography.headlineMedium,
                    fontWeight = FontWeight.ExtraBold, color = Palette.TextMain
                )
                Spacer(Modifier.height(4.dp))
                Text(
                    "自己选器材与试剂、调条件，搭错了看后果、改对了看现象。" +
                        "共 ${ParityData.diyByExperiment.size} 个实验、" +
                        "${ParityData.diySlotTotal} 处搭建、" +
                        "${ParityData.diyParticleTotal} 个微观粒子。",
                    style = MaterialTheme.typography.bodyMedium, color = Palette.Muted
                )
                Spacer(Modifier.height(8.dp))
            }
        }
        if (categories.isEmpty()) {
            item { EmptyState("DIY 数据加载中或暂无数据") }
        }
        items(categories, key = { it.id }) { cat ->
            val count = ParityData.diyExperimentsIn(cat.id).size
            Card(
                onClick = { navigate(Route.DiyCategory(cat.id)) },
                colors = CardDefaults.cardColors(containerColor = Palette.Surface),
                modifier = Modifier.fillMaxWidth().heightIn(min = 56.dp)
            ) {
                Row(
                    Modifier.padding(horizontal = 16.dp, vertical = 14.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Icon(
                        Icons.Filled.Build, contentDescription = null,
                        tint = Palette.Teal, modifier = Modifier.size(26.dp)
                    )
                    Spacer(Modifier.size(14.dp))
                    Column(Modifier.weight(1f)) {
                        Text(
                            cat.diyTitle.ifBlank { cat.name },
                            style = MaterialTheme.typography.titleMedium,
                            fontWeight = FontWeight.Bold, color = Palette.TextMain
                        )
                        Text(
                            cat.tagline,
                            style = MaterialTheme.typography.bodyMedium,
                            color = Palette.Muted
                        )
                        Text(
                            "$count 个实验可搭",
                            style = MaterialTheme.typography.bodySmall,
                            color = Palette.Faint
                        )
                    }
                    Icon(
                        Icons.AutoMirrored.Filled.ArrowForward,
                        contentDescription = "进入${cat.name}",
                        tint = Palette.Faint
                    )
                }
            }
        }
        item { Spacer(Modifier.height(24.dp)) }
    }
}

// ---------- 大类内实验列表 ----------

@Composable
fun DiyCategoryScreen(categoryId: String, navigate: (Route) -> Unit) {
    val category = ParityData.diyCategories.firstOrNull { it.id == categoryId }
    var query by remember(categoryId) { mutableStateOf("") }
    val experiments = remember(categoryId, query, ParityData.loaded) {
        ParityData.diyExperimentsIn(categoryId)
            .mapNotNull { diy ->
                ChemData.experiments.firstOrNull { it.id == diy.experimentId }
                    ?.let { it to diy }
            }
            .filter { (exp, _) ->
                query.isBlank() || exp.name.contains(query, true) ||
                    exp.purpose.contains(query, true)
            }
            .sortedBy { it.first.id }
    }
    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        item {
            Column {
                Text(
                    category?.diyTitle?.ifBlank { category.name } ?: "DIY 实验",
                    style = MaterialTheme.typography.headlineSmall,
                    fontWeight = FontWeight.ExtraBold, color = Palette.TextMain
                )
                if (!category?.diyIntro.isNullOrBlank()) {
                    Spacer(Modifier.height(4.dp))
                    Text(
                        category!!.diyIntro,
                        style = MaterialTheme.typography.bodyMedium,
                        color = Palette.Muted
                    )
                }
                Spacer(Modifier.height(12.dp))
                OutlinedTextField(
                    value = query, onValueChange = { query = it },
                    label = { Text("搜实验名称 / 目的") },
                    singleLine = true, modifier = Modifier.fillMaxWidth()
                )
                Spacer(Modifier.height(4.dp))
            }
        }
        if (experiments.isEmpty()) {
            item { EmptyState("没有符合条件的实验") }
        }
        items(experiments, key = { it.first.id }) { (exp, diy) ->
            Card(
                onClick = { navigate(Route.DiyBuild(exp.id)) },
                colors = CardDefaults.cardColors(containerColor = Palette.Surface),
                modifier = Modifier.fillMaxWidth().heightIn(min = 56.dp)
            ) {
                Row(
                    Modifier.padding(horizontal = 16.dp, vertical = 12.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(Modifier.weight(1f)) {
                        Text(
                            exp.name,
                            style = MaterialTheme.typography.titleMedium,
                            fontWeight = FontWeight.Bold, color = Palette.TextMain,
                            maxLines = 2, overflow = TextOverflow.Ellipsis
                        )
                        Text(
                            "${diy.slots.size} 处搭建 · ${diy.conditions.size} 个条件 · " +
                                "${diy.micro.particles.size} 个微观粒子",
                            style = MaterialTheme.typography.bodySmall,
                            color = Palette.Faint
                        )
                        if (exp.purpose.isNotBlank()) {
                            Text(
                                exp.purpose,
                                style = MaterialTheme.typography.bodyMedium,
                                color = Palette.Muted,
                                maxLines = 2, overflow = TextOverflow.Ellipsis
                            )
                        }
                    }
                    Icon(
                        Icons.AutoMirrored.Filled.ArrowForward,
                        contentDescription = "搭建${exp.name}",
                        tint = Palette.Faint
                    )
                }
            }
        }
        item { Spacer(Modifier.height(24.dp)) }
    }
}

// ---------- 搭建页 ----------

private enum class DiyPhase { BUILDING, RUNNING, FAILED }

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun DiyBuildScreen(experimentId: String, navigate: (Route) -> Unit) {
    val exp = ChemData.experiments.firstOrNull { it.id == experimentId }
    val diy = ParityData.diyByExperiment[experimentId]
    if (exp == null || diy == null) {
        EmptyState("未找到该实验的 DIY 数据")
        return
    }
    val isElectro = diy.categoryId == "electro"
    var phase by remember(experimentId) { mutableStateOf(DiyPhase.BUILDING) }
    var microMode by remember(experimentId) { mutableStateOf(false) }
    var notice by remember(experimentId) { mutableStateOf<String?>(null) }
    var progress by remember(experimentId) { mutableFloatStateOf(0f) }
    var playing by remember(experimentId) { mutableStateOf(false) }
    var wireConnected by remember(experimentId) { mutableStateOf(true) }
    var electroReversed by remember(experimentId) { mutableStateOf(false) }
    val selections = remember(experimentId) { mutableStateMapOf<String, String>() }
    val conditionValues = remember(experimentId) {
        mutableStateMapOf<String, Float>().apply {
            diy.conditions.forEach { put(it.id, it.defaultValue.toFloat()) }
        }
    }
    val wrongSlots = diy.slots.filter { slot ->
        val picked = selections[slot.id] ?: return@filter false
        slot.options.firstOrNull { it.id == picked }?.correct != true
    }
    val allSelected = diy.slots.all { selections[it.id] != null }

    LaunchedEffect(playing, phase) {
        while (playing && phase == DiyPhase.RUNNING && progress < 1f) {
            delay(50)
            progress = (progress + 0.01f).coerceAtMost(1f)
            if (progress >= 1f) playing = false
        }
    }

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            Column {
                Text(
                    exp.name,
                    style = MaterialTheme.typography.headlineSmall,
                    fontWeight = FontWeight.ExtraBold, color = Palette.TextMain
                )
                if (exp.purpose.isNotBlank()) {
                    Spacer(Modifier.height(4.dp))
                    ChemText(
                        subFormula(exp.purpose), color = Palette.Muted,
                        fontSize = MaterialTheme.typography.bodyMedium.fontSize,
                        lineHeight = MaterialTheme.typography.bodyMedium.lineHeight
                    )
                }
                Spacer(Modifier.height(10.dp))
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    FilterChip(
                        selected = !microMode,
                        onClick = { microMode = false },
                        label = { Text("宏观搭建") },
                        leadingIcon = {
                            Icon(Icons.Filled.Build, null, Modifier.size(18.dp))
                        }
                    )
                    FilterChip(
                        selected = microMode,
                        onClick = { microMode = true },
                        label = { Text("微观粒子") },
                        leadingIcon = {
                            Icon(Icons.Filled.Science, null, Modifier.size(18.dp))
                        }
                    )
                    OutlinedButton(
                        onClick = { navigate(Route.Experiment3D(exp.id)) },
                        modifier = Modifier.heightIn(min = 40.dp)
                    ) { Text("打开 3D 装置") }
                }
            }
        }

        if (microMode) {
            item {
                MicroStage(
                    diy = diy,
                    running = phase == DiyPhase.RUNNING,
                    failed = phase == DiyPhase.FAILED,
                    electroReversed = electroReversed,
                    wireConnected = wireConnected
                )
            }
        } else {
            // 第一步：逐槽选器材/试剂/电极（点选，不拖拽）
            item {
                Text(
                    "第一步 · 搭装置（已选 ${selections.size}/${diy.slots.size}）",
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold, color = Palette.Teal
                )
            }
            itemsIndexed(diy.slots, key = { _, s -> s.id }) { _, slot ->
                DiySlotCard(
                    slot = slot,
                    selectedId = selections[slot.id],
                    showFeedback = phase != DiyPhase.BUILDING,
                    onSelect = { optionId ->
                        selections[slot.id] = optionId
                        notice = null
                        if (phase == DiyPhase.FAILED) phase = DiyPhase.BUILDING
                    }
                )
            }
            // 第二步：调条件
            if (diy.conditions.isNotEmpty()) {
                item {
                    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                        Text(
                            "第二步 · 调条件",
                            style = MaterialTheme.typography.titleMedium,
                            fontWeight = FontWeight.Bold, color = Palette.Teal
                        )
                        diy.conditions.forEach { cond ->
                            DiyConditionRow(
                                cond = cond,
                                value = conditionValues[cond.id]
                                    ?: cond.defaultValue.toFloat(),
                                onValueChange = { conditionValues[cond.id] = it }
                            )
                        }
                    }
                }
            }
            if (isElectro) {
                item {
                    ElectroControls(
                        wireConnected = wireConnected,
                        onWireChange = { wireConnected = it },
                        reversed = electroReversed,
                        onReversedChange = { electroReversed = it }
                    )
                }
            }
            item {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    if (notice != null) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(
                                Icons.Filled.ErrorOutline, null,
                                tint = Palette.Amber, modifier = Modifier.size(20.dp)
                            )
                            Spacer(Modifier.size(8.dp))
                            Text(
                                notice!!,
                                style = MaterialTheme.typography.bodyMedium,
                                fontWeight = FontWeight.SemiBold,
                                color = Palette.Amber,
                                modifier = Modifier.weight(1f)
                            )
                        }
                    }
                    Button(
                        onClick = {
                            when {
                                !allSelected -> notice =
                                    "还有 ${diy.slots.size - selections.size} 处没选——" +
                                        "装置没搭完，反应没法开始。"
                                isElectro && !wireConnected -> {
                                    notice = "导线没有接通，电路是断路，" +
                                        "两极不会有反应。先接通导线再开始。"
                                    phase = DiyPhase.FAILED
                                }
                                else -> {
                                    notice = null
                                    progress = 0f
                                    phase = if (wrongSlots.isEmpty()) {
                                        DiyPhase.RUNNING
                                    } else {
                                        DiyPhase.FAILED
                                    }
                                    playing = phase == DiyPhase.RUNNING
                                }
                            }
                        },
                        modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp)
                    ) {
                        Icon(Icons.Filled.PlayArrow, null)
                        Spacer(Modifier.size(8.dp))
                        Text(
                            if (phase == DiyPhase.BUILDING) "开始反应" else "重新开始反应",
                            style = MaterialTheme.typography.titleMedium
                        )
                    }
                    Text(
                        if (allSelected) "搭错了也会演出后果——放心试，错了能重选。"
                        else "先把每一处都选好，再点开始反应。",
                        style = MaterialTheme.typography.bodySmall,
                        color = Palette.Faint
                    )
                }
            }
        }

        if (phase != DiyPhase.BUILDING) {
            item {
                DiyVerdict(
                    phase = phase, diy = diy, exp = exp,
                    wrongSlots = wrongSlots, selections = selections,
                    progress = progress, playing = playing,
                    onTogglePlaying = {
                        if (!playing && progress >= 1f) progress = 0f
                        playing = !playing
                    },
                    onReset = {
                        selections.clear()
                        phase = DiyPhase.BUILDING
                        progress = 0f
                        playing = false
                        notice = null
                    }
                )
            }
            item { RevealCards(diy.reveals) }
        }

        if (exp.safety.isNotBlank()) {
            item {
                OutlinedCard(
                    colors = CardDefaults.outlinedCardColors(
                        containerColor = Palette.Surface
                    ),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Column(Modifier.padding(16.dp)) {
                        Text(
                            "安全提示",
                            style = MaterialTheme.typography.titleSmall,
                            fontWeight = FontWeight.Bold, color = Palette.Amber
                        )
                        Spacer(Modifier.height(4.dp))
                        ChemText(
                            subFormula(exp.safety), color = Palette.TextMain,
                            fontSize = MaterialTheme.typography.bodyMedium.fontSize,
                            lineHeight = MaterialTheme.typography.bodyMedium.lineHeight
                        )
                    }
                }
            }
        }
        item { Spacer(Modifier.height(24.dp)) }
    }
}

@Composable
private fun DiySlotCard(
    slot: DiySlot,
    selectedId: String?,
    showFeedback: Boolean,
    onSelect: (String) -> Unit
) {
    val picked = slot.options.firstOrNull { it.id == selectedId }
    Card(
        colors = CardDefaults.cardColors(containerColor = Palette.Surface),
        modifier = Modifier.fillMaxWidth()
    ) {
        Column(Modifier.padding(horizontal = 16.dp, vertical = 12.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    slot.label,
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.Bold, color = Palette.TextMain,
                    modifier = Modifier.weight(1f)
                )
                if (selectedId != null) {
                    Icon(
                        Icons.Filled.CheckCircle, contentDescription = "已选",
                        tint = Palette.Teal, modifier = Modifier.size(20.dp)
                    )
                }
            }
            Spacer(Modifier.height(6.dp))
            Column(Modifier.selectableGroup()) {
                slot.options.forEach { option ->
                    val selected = option.id == selectedId
                    Row(
                        Modifier.fillMaxWidth()
                            .heightIn(min = 48.dp)
                            .selectable(
                                selected = selected,
                                role = Role.RadioButton
                            ) { onSelect(option.id) }
                            .padding(vertical = 6.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        RadioButton(
                            selected = selected,
                            onClick = { onSelect(option.id) }
                        )
                        Spacer(Modifier.size(8.dp))
                        ChemText(
                            subFormula(option.label),
                            color = if (selected) Palette.TextMain else Palette.Muted,
                            fontSize = MaterialTheme.typography.bodyLarge.fontSize,
                            fontWeight = if (selected) {
                                FontWeight.SemiBold
                            } else {
                                FontWeight.Normal
                            },
                            lineHeight = MaterialTheme.typography.bodyLarge.lineHeight,
                            modifier = Modifier.weight(1f)
                        )
                    }
                }
            }
            // 开始反应后才揭晓对错与后果，搭建阶段不泄露答案
            AnimatedVisibility(
                visible = showFeedback && picked != null &&
                    picked.feedback.isNotBlank(),
                enter = expandVertically() + fadeIn(),
                exit = shrinkVertically() + fadeOut()
            ) {
                if (picked != null) {
                    Row(
                        Modifier.padding(top = 8.dp),
                        verticalAlignment = Alignment.Top
                    ) {
                        Icon(
                            if (picked.correct) Icons.Filled.CheckCircle
                            else Icons.Filled.ErrorOutline,
                            contentDescription = null,
                            tint = if (picked.correct) Palette.Teal else Palette.Amber,
                            modifier = Modifier.size(20.dp)
                        )
                        Spacer(Modifier.size(8.dp))
                        ChemText(
                            subFormula(picked.feedback),
                            color = if (picked.correct) Palette.Teal else Palette.Amber,
                            fontSize = MaterialTheme.typography.bodyMedium.fontSize,
                            lineHeight = MaterialTheme.typography.bodyMedium.lineHeight,
                            modifier = Modifier.weight(1f)
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun DiyConditionRow(
    cond: DiyCondition,
    value: Float,
    onValueChange: (Float) -> Unit
) {
    val steps = if (cond.step > 0 && cond.max > cond.min) {
        ((cond.max - cond.min) / cond.step).roundToInt() - 1
    } else {
        0
    }
    Column {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                cond.label,
                style = MaterialTheme.typography.bodyLarge,
                color = Palette.TextMain, modifier = Modifier.weight(1f)
            )
            Text(
                "${formatConditionValue(value, cond.step)} ${cond.unit}".trim(),
                style = MaterialTheme.typography.bodyLarge,
                fontWeight = FontWeight.Bold, color = Palette.Teal
            )
        }
        Slider(
            value = value.coerceIn(cond.min.toFloat(), cond.max.toFloat()),
            onValueChange = onValueChange,
            valueRange = cond.min.toFloat()..cond.max.toFloat(),
            steps = steps.coerceIn(0, 200),
            modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp)
        )
        Row {
            Text(
                "${formatConditionValue(cond.min.toFloat(), cond.step)} ${cond.unit}".trim(),
                style = MaterialTheme.typography.bodySmall, color = Palette.Faint,
                modifier = Modifier.weight(1f)
            )
            Text(
                "${formatConditionValue(cond.max.toFloat(), cond.step)} ${cond.unit}".trim(),
                style = MaterialTheme.typography.bodySmall, color = Palette.Faint
            )
        }
    }
}

private fun formatConditionValue(value: Float, step: Double): String =
    if (step >= 1.0 || value == value.roundToInt().toFloat()) {
        value.roundToInt().toString()
    } else {
        String.format("%.1f", value)
    }

@Composable
private fun ElectroControls(
    wireConnected: Boolean,
    onWireChange: (Boolean) -> Unit,
    reversed: Boolean,
    onReversedChange: (Boolean) -> Unit
) {
    Card(
        colors = CardDefaults.cardColors(containerColor = Palette.Surface),
        modifier = Modifier.fillMaxWidth()
    ) {
        Column(Modifier.padding(horizontal = 16.dp, vertical = 12.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(
                    Icons.Filled.Bolt, null,
                    tint = Palette.Amber, modifier = Modifier.size(22.dp)
                )
                Spacer(Modifier.size(8.dp))
                Text(
                    "电路控制",
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.Bold, color = Palette.TextMain
                )
            }
            Spacer(Modifier.height(8.dp))
            Row(
                Modifier.fillMaxWidth().heightIn(min = 48.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column(Modifier.weight(1f)) {
                    Text(
                        if (wireConnected) "导线已接通" else "导线已断开",
                        style = MaterialTheme.typography.bodyLarge,
                        color = Palette.TextMain
                    )
                    Text(
                        if (wireConnected) "电子沿导线流动，两极发生反应。"
                        else "断路时电子无路可走，两极没有反应。",
                        style = MaterialTheme.typography.bodySmall,
                        color = Palette.Muted
                    )
                }
                Switch(checked = wireConnected, onCheckedChange = onWireChange)
            }
            HorizontalDivider(color = Palette.Stroke)
            Row(
                Modifier.fillMaxWidth().heightIn(min = 48.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column(Modifier.weight(1f)) {
                    Text(
                        if (reversed) "已交换接法（反向）" else "正常接法",
                        style = MaterialTheme.typography.bodyLarge,
                        color = Palette.TextMain
                    )
                    Text(
                        "一点就换：切到微观粒子看电子与离子流向如何反转。",
                        style = MaterialTheme.typography.bodySmall,
                        color = Palette.Muted
                    )
                }
                Switch(checked = reversed, onCheckedChange = onReversedChange)
            }
        }
    }
}

@Composable
private fun DiyVerdict(
    phase: DiyPhase,
    diy: DiyExperiment,
    exp: Experiment,
    wrongSlots: List<DiySlot>,
    selections: Map<String, String>,
    progress: Float,
    playing: Boolean,
    onTogglePlaying: () -> Unit,
    onReset: () -> Unit
) {
    Card(
        colors = CardDefaults.cardColors(containerColor = Palette.Surface),
        modifier = Modifier.fillMaxWidth()
    ) {
        Column(
            Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            if (phase == DiyPhase.RUNNING) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(
                        Icons.Filled.CheckCircle, null,
                        tint = Palette.Teal, modifier = Modifier.size(24.dp)
                    )
                    Spacer(Modifier.size(8.dp))
                    Text(
                        "装置正确，反应进行中",
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold, color = Palette.Teal
                    )
                }
                ChemText(
                    subFormula(
                        diy.successText.ifBlank {
                            "装置搭建正确，观察现象并切到微观粒子看粒子如何迁移。"
                        }
                    ),
                    color = Palette.TextMain,
                    fontSize = MaterialTheme.typography.bodyLarge.fontSize,
                    lineHeight = MaterialTheme.typography.bodyLarge.lineHeight
                )
                if (exp.phenomena.isNotBlank()) {
                    ChemText(
                        subFormula("预期现象：${exp.phenomena}"),
                        color = Palette.Muted,
                        fontSize = MaterialTheme.typography.bodyMedium.fontSize,
                        lineHeight = MaterialTheme.typography.bodyMedium.lineHeight
                    )
                }
                Text(
                    "反应进度 ${(progress * 100).roundToInt()}%",
                    style = MaterialTheme.typography.bodyMedium,
                    fontWeight = FontWeight.Bold, color = Palette.Teal
                )
                LinearProgressIndicator(
                    progress = { progress },
                    modifier = Modifier.fillMaxWidth()
                )
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedButton(
                        onClick = onTogglePlaying,
                        modifier = Modifier.heightIn(min = 48.dp)
                    ) { Text(if (playing) "暂停" else "继续反应") }
                    OutlinedButton(
                        onClick = onReset,
                        modifier = Modifier.heightIn(min = 48.dp)
                    ) {
                        Icon(Icons.Filled.Refresh, null, Modifier.size(18.dp))
                        Spacer(Modifier.size(6.dp))
                        Text("重新搭建")
                    }
                }
            } else if (phase == DiyPhase.FAILED) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(
                        Icons.Filled.ErrorOutline, null,
                        tint = Palette.Amber, modifier = Modifier.size(24.dp)
                    )
                    Spacer(Modifier.size(8.dp))
                    Text(
                        "出事了——装置有问题",
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold, color = Palette.Amber
                    )
                }
                ChemText(
                    subFormula(
                        diy.failHint.ifBlank {
                            "有 ${wrongSlots.size} 处搭错了，预期现象没有出现。"
                        }
                    ),
                    color = Palette.TextMain,
                    fontSize = MaterialTheme.typography.bodyLarge.fontSize,
                    lineHeight = MaterialTheme.typography.bodyLarge.lineHeight
                )
                wrongSlots.forEach { slot ->
                    val picked = slot.options.firstOrNull {
                        it.id == selections[slot.id]
                    }
                    if (picked != null && picked.feedback.isNotBlank()) {
                        ChemText(
                            subFormula("${slot.label}：${picked.feedback}"),
                            color = Palette.Muted,
                            fontSize = MaterialTheme.typography.bodyMedium.fontSize,
                            lineHeight = MaterialTheme.typography.bodyMedium.lineHeight
                        )
                    }
                }
                Text(
                    "改好上面标出的位置，再点「开始反应」重新试——这正是实验的常态。",
                    style = MaterialTheme.typography.bodyMedium,
                    fontWeight = FontWeight.SemiBold, color = Palette.Teal
                )
                OutlinedButton(
                    onClick = onReset,
                    modifier = Modifier.heightIn(min = 48.dp)
                ) {
                    Icon(Icons.Filled.Refresh, null, Modifier.size(18.dp))
                    Spacer(Modifier.size(6.dp))
                    Text("清空重搭")
                }
            }
        }
    }
}

// ---------- 微观粒子舞台（2D 动画 + 身份/轨迹标注） ----------

@Composable
private fun MicroStage(
    diy: DiyExperiment,
    running: Boolean,
    failed: Boolean,
    electroReversed: Boolean,
    wireConnected: Boolean
) {
    val micro = diy.micro
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(
            micro.title.ifBlank { "微观视角" },
            style = MaterialTheme.typography.titleMedium,
            fontWeight = FontWeight.Bold, color = Palette.Teal
        )
        if (micro.equation.isNotBlank()) {
            // 条件上等号上下（EquationText 课本规范渲染）
            EquationText(micro.equation, "", Modifier.fillMaxWidth(), fontSize = 16f)
        }
        if (micro.latticeLabel.isNotBlank()) {
            Text(
                micro.latticeLabel,
                style = MaterialTheme.typography.bodySmall, color = Palette.Muted
            )
        }
        Text(
            when {
                failed -> "装置有问题：粒子没有按预期路径迁移，先回宏观搭建改对。"
                running -> "反应进行中：看粒子身份、带电情况与迁移方向。"
                else -> "先在宏观搭建里选好并开始反应，再回来看粒子如何迁移。"
            },
            style = MaterialTheme.typography.bodyMedium, color = Palette.Muted
        )
        ParticleCanvas(
            particles = micro.particles,
            animate = running && wireConnected,
            reversed = electroReversed
        )
        micro.particles.forEach { particle ->
            ParticleRow(particle)
        }
    }
}

@Composable
private fun ParticleCanvas(
    particles: List<DiyParticle>,
    animate: Boolean,
    reversed: Boolean
) {
    val transition = rememberInfiniteTransition(label = "particles")
    val t by transition.animateFloat(
        initialValue = 0f, targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(3600, easing = LinearEasing),
            repeatMode = RepeatMode.Restart
        ),
        label = "particleT"
    )
    val phase = if (animate) t else 0.35f
    Surface(
        color = Palette.Surface2,
        shape = MaterialTheme.shapes.large,
        modifier = Modifier.fillMaxWidth()
    ) {
        Canvas(
            Modifier.fillMaxWidth().height(220.dp).padding(12.dp)
        ) {
            if (particles.isEmpty()) return@Canvas
            particles.forEachIndexed { index, particle ->
                val seed = abs((particle.id + particle.label).hashCode())
                val baseX = 0.08f + (seed % 80) / 100f
                val baseY = 0.12f + ((seed / 80) % 70) / 100f
                val dir = trajectoryDirection(particle.trajectory, reversed)
                val travel = ((phase + (index % 5) * 0.17f) % 1f - 0.5f) * 0.22f
                val wobble = sin((phase * 6.28f + index).toDouble()).toFloat() * 0.015f
                val cx = ((baseX + dir.first * travel + wobble)
                    .coerceIn(0.04f, 0.96f)) * size.width
                val cy = ((baseY + dir.second * travel)
                    .coerceIn(0.06f, 0.94f)) * size.height
                val color = parseHexColor(particle.colorHex) ?: Palette.Teal
                // 轨迹拖尾
                drawLine(
                    color = color.copy(alpha = 0.35f),
                    start = Offset(
                        cx - dir.first * size.width * 0.07f,
                        cy - dir.second * size.height * 0.07f
                    ),
                    end = Offset(cx, cy),
                    strokeWidth = 3f
                )
                drawCircle(color = color, radius = 13f, center = Offset(cx, cy))
                drawCircle(
                    color = Color.White.copy(alpha = 0.75f),
                    radius = 4f,
                    center = Offset(cx - 4f, cy - 4f)
                )
            }
        }
    }
}

/** 轨迹方向（x 右为正，y 下为正）：气体上升、沉淀下沉、阳离子奔阴极等。 */
private fun trajectoryDirection(trajectory: String, reversed: Boolean): Pair<Float, Float> {
    val base = when (trajectory) {
        "gasUp" -> 0f to -1f
        "precipitate" -> 0f to 1f
        "toCathode", "electronWire" -> 1f to 0f
        "toAnode" -> -1f to 0f
        "dissolve" -> 0.6f to 0.6f
        "react" -> 0.8f to -0.3f
        else -> 0.5f to 0.2f // diffuse 等
    }
    return if (reversed && (trajectory == "toCathode" ||
            trajectory == "toAnode" || trajectory == "electronWire")
    ) {
        -base.first to base.second
    } else {
        base
    }
}

private fun parseHexColor(hex: String): Color? {
    val clean = hex.trim().removePrefix("#")
    if (clean.length != 6) return null
    val value = clean.toLongOrNull(16) ?: return null
    return Color(0xFF000000 or value)
}

@Composable
private fun ParticleRow(particle: DiyParticle) {
    Card(
        colors = CardDefaults.cardColors(containerColor = Palette.Surface),
        modifier = Modifier.fillMaxWidth()
    ) {
        Row(
            Modifier.padding(horizontal = 14.dp, vertical = 10.dp),
            verticalAlignment = Alignment.Top
        ) {
            Canvas(Modifier.size(22.dp).padding(top = 2.dp)) {
                drawCircle(
                    color = parseHexColor(particle.colorHex) ?: Palette.Teal,
                    radius = size.minDimension / 2.4f,
                    center = center
                )
            }
            Spacer(Modifier.size(10.dp))
            Column(Modifier.weight(1f)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    ChemText(
                        subFormula(particle.label), color = Palette.TextMain,
                        fontSize = MaterialTheme.typography.bodyLarge.fontSize,
                        fontWeight = FontWeight.Bold,
                        lineHeight = MaterialTheme.typography.bodyLarge.lineHeight
                    )
                    Spacer(Modifier.size(8.dp))
                    Text(
                        particle.role,
                        style = MaterialTheme.typography.bodySmall,
                        color = Palette.Teal, fontWeight = FontWeight.Bold
                    )
                    if (particle.charge != 0) {
                        Spacer(Modifier.size(8.dp))
                        Text(
                            if (particle.charge > 0) {
                                "带 ${particle.charge} 个正电荷"
                            } else {
                                "带 ${-particle.charge} 个负电荷"
                            },
                            style = MaterialTheme.typography.bodySmall,
                            color = Palette.Faint
                        )
                    }
                }
                if (particle.fromLabel.isNotBlank() || particle.toLabel.isNotBlank()) {
                    Text(
                        "${particle.fromLabel} → ${particle.toLabel}",
                        style = MaterialTheme.typography.bodySmall,
                        color = Palette.Muted
                    )
                }
                if (particle.note.isNotBlank()) {
                    ChemText(
                        subFormula(particle.note), color = Palette.Muted,
                        fontSize = MaterialTheme.typography.bodyMedium.fontSize,
                        lineHeight = MaterialTheme.typography.bodyMedium.lineHeight
                    )
                }
            }
        }
    }
}

// ---------- 点一下揭晓 ----------

@Composable
fun RevealCards(reveals: List<DiyReveal>) {
    if (reveals.isEmpty()) return
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(
                Icons.Filled.Visibility, null,
                tint = Palette.Teal, modifier = Modifier.size(22.dp)
            )
            Spacer(Modifier.size(8.dp))
            Text(
                "先想一想，点一下揭晓 · ${reveals.size} 问",
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold, color = Palette.TextMain
            )
        }
        reveals.forEach { reveal ->
            RevealCard(reveal)
        }
    }
}

@Composable
private fun RevealCard(reveal: DiyReveal) {
    var open by remember(reveal.question) { mutableStateOf(false) }
    Card(
        onClick = { open = !open },
        colors = CardDefaults.cardColors(containerColor = Palette.Surface),
        modifier = Modifier.fillMaxWidth().heightIn(min = 56.dp)
    ) {
        Column(Modifier.padding(horizontal = 16.dp, vertical = 12.dp)) {
            ChemText(
                subFormula(reveal.question), color = Palette.TextMain,
                fontSize = MaterialTheme.typography.bodyLarge.fontSize,
                fontWeight = FontWeight.SemiBold,
                lineHeight = MaterialTheme.typography.bodyLarge.lineHeight
            )
            TextButton(
                onClick = { open = !open },
                modifier = Modifier.heightIn(min = 48.dp)
            ) {
                Text(if (open) "收起" else "点一下揭晓")
            }
            AnimatedVisibility(
                visible = open,
                enter = expandVertically() + fadeIn(),
                exit = shrinkVertically() + fadeOut()
            ) {
                ChemText(
                    subFormula(reveal.answer), color = Palette.Muted,
                    fontSize = MaterialTheme.typography.bodyLarge.fontSize,
                    lineHeight = MaterialTheme.typography.bodyLarge.lineHeight
                )
            }
        }
    }
}
