package com.tifen.chem

import androidx.compose.material3.ripple
import android.app.Activity
import android.content.pm.ActivityInfo
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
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
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat

/**
 * 元素周期表（课本排版 1:1 还原）：
 *  - 18 列主表 + 族标头（IA、IIA、IIIB…VIIB、VIII、IB、IIB、IIIA…VIIA、0 族）
 *    + 左侧周期标头（一~七），镧系/锕系单独两行置于主表下方（57–71 / 89–103 占位格）。
 *  - 分区配色同人教版课本逻辑：主族、副族、VIII 族、过渡元素区、镧系、锕系、
 *    卤素、稀有气体、类金属（金属/非金属分界阶梯）分别着色，深色主题下提亮保证可读。
 *  - 默认竖屏（点 Tab 不自动旋转/全屏），点「横屏」按钮才横屏全屏，再点切回竖屏。
 *  - 功能工具栏可折叠：收起时仅右上角小按钮，不遮挡表格。
 *  - 递变规律开关：金属性/非金属性、还原性/氧化性、原子半径、电负性、第一电离能
 *    色阶叠加 + 方向箭头与规律说明开关；点元素进详情。
 */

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

private fun isLanthanide(e: ChemElement) = e.z in 57..71
private fun isActinide(e: ChemElement) = e.z in 89..103

/** 族标头（课本写法）：列号 -> 族名。 */
private val GROUP_LABELS = listOf(
    "IA", "IIA", "IIIB", "IVB", "VB", "VIB", "VIIB", "VIII", "VIII", "VIII",
    "IB", "IIB", "IIIA", "IVA", "VA", "VIA", "VIIA", "0"
)
private val PERIOD_LABELS = listOf("一", "二", "三", "四", "五", "六", "七")

/** 分区判定（课本分区）：主族 / 副族 / VIII族 / 过渡 / 镧系 / 锕系 / 稀有气体。 */
fun elementZone(e: ChemElement): String = when {
    isLanthanide(e) -> "镧系"
    isActinide(e) -> "锕系"
    e.group == 18 -> "0族（稀有气体）"
    e.group in 8..10 -> "VIII族（过渡元素）"
    e.group in 3..7 || e.group in 11..12 -> "副族（过渡元素）"
    else -> "主族"
}

/**
 * 分区配色（课本分区逻辑，深色适配）：
 * 碱金属粉红、碱土橙、副族/VIII 金黄、IB/IIB 铜青、主族非金属绿、卤素亮绿、
 * 稀有气体蓝、类金属青、贫金属灰蓝、镧系粉、锕系紫、未知灰。
 */
fun zoneColor(e: ChemElement): Color = when {
    isLanthanide(e) -> Color(0xFFF472B6)
    isActinide(e) -> Color(0xFFC084FC)
    e.category.contains("未知") -> Color(0xFF64748B)
    e.group == 18 -> Color(0xFF38BDF8)
    e.group == 17 -> Color(0xFF4ADE80)
    e.group == 1 && e.z > 1 -> Color(0xFFFB7185)
    e.group == 2 -> Color(0xFFFB923C)
    e.group in 8..10 -> Color(0xFFF59E0B)
    e.group in 3..7 -> Color(0xFFFACC15)
    e.group in 11..12 -> Color(0xFF2DD4BF)
    e.category.contains("类金属") -> Color(0xFF14B8A6)
    e.category.contains("贫金属") -> Color(0xFF94A3B8)
    e.category.contains("非金属") -> Color(0xFF34D399)
    else -> categoryColor(e.category)
}

private val METALLOIDS = setOf("B", "Si", "Ge", "As", "Sb", "Te")

// ---------- 递变规律数据（内置精选，缺失灰色不叠加） ----------

enum class PeriodicTrend(val label: String) {
    NONE("分区配色"),
    METALLIC("金属性/非金属性"),
    REDOX("还原性/氧化性"),
    RADIUS("原子半径"),
    ELECTRONEGATIVITY("电负性"),
    IONIZATION("第一电离能")
}

private data class TrendInfo(
    val horizontal: String, val vertical: String,
    val lowLabel: String, val highLabel: String, val unit: String
)

private fun trendInfo(trend: PeriodicTrend): TrendInfo = when (trend) {
    PeriodicTrend.METALLIC -> TrendInfo(
        "同周期左→右：金属性减弱、非金属性增强",
        "同主族上→下：金属性增强、非金属性减弱", "非金属性强", "金属性强", "")
    PeriodicTrend.REDOX -> TrendInfo(
        "同周期左→右：单质还原性减弱、氧化性增强",
        "同主族上→下：单质还原性增强、氧化性减弱（卤素氧化性 F₂>Cl₂>Br₂>I₂）",
        "氧化性强", "还原性强", "")
    PeriodicTrend.RADIUS -> TrendInfo(
        "同周期左→右：原子半径减小（稀有气体除外）",
        "同主族上→下：原子半径增大", "半径小", "半径大", "pm")
    PeriodicTrend.ELECTRONEGATIVITY -> TrendInfo(
        "同周期左→右：电负性增大（F 最大 3.98）",
        "同主族上→下：电负性减小", "电负性小", "电负性大", "")
    PeriodicTrend.IONIZATION -> TrendInfo(
        "同周期左→右：第一电离能总体增大（IIA>IIIA、VA>VIA 反常）",
        "同主族上→下：第一电离能减小", "电离能小", "电离能大", "kJ·mol⁻¹")
    PeriodicTrend.NONE -> TrendInfo("", "", "", "", "")
}

/** 电负性（Pauling，精选常用元素）。 */
private val ELECTRONEGATIVITY = mapOf(
    "H" to 2.20, "Li" to 0.98, "Be" to 1.57, "B" to 2.04, "C" to 2.55, "N" to 3.04,
    "O" to 3.44, "F" to 3.98, "Na" to 0.93, "Mg" to 1.31, "Al" to 1.61, "Si" to 1.90,
    "P" to 2.19, "S" to 2.58, "Cl" to 3.16, "K" to 0.82, "Ca" to 1.00, "Sc" to 1.36,
    "Ti" to 1.54, "V" to 1.63, "Cr" to 1.66, "Mn" to 1.55, "Fe" to 1.83, "Co" to 1.88,
    "Ni" to 1.91, "Cu" to 1.90, "Zn" to 1.65, "Ga" to 1.81, "Ge" to 2.01, "As" to 2.18,
    "Se" to 2.55, "Br" to 2.96, "Rb" to 0.82, "Sr" to 0.95, "Ag" to 1.93, "Cd" to 1.69,
    "In" to 1.78, "Sn" to 1.96, "Sb" to 2.05, "Te" to 2.10, "I" to 2.66, "Cs" to 0.79,
    "Ba" to 0.89, "Au" to 2.54, "Hg" to 2.00, "Pb" to 2.33, "Bi" to 2.02
)

/** 原子半径 pm（金属/共价半径近似，精选）。 */
private val ATOMIC_RADIUS = mapOf(
    "H" to 53.0, "He" to 31.0, "Li" to 167.0, "Be" to 112.0, "B" to 87.0, "C" to 67.0,
    "N" to 56.0, "O" to 48.0, "F" to 42.0, "Ne" to 38.0, "Na" to 190.0, "Mg" to 145.0,
    "Al" to 118.0, "Si" to 111.0, "P" to 98.0, "S" to 88.0, "Cl" to 79.0, "Ar" to 71.0,
    "K" to 243.0, "Ca" to 194.0, "Sc" to 184.0, "Ti" to 176.0, "V" to 171.0, "Cr" to 166.0,
    "Mn" to 161.0, "Fe" to 156.0, "Co" to 152.0, "Ni" to 149.0, "Cu" to 145.0, "Zn" to 142.0,
    "Ga" to 136.0, "Ge" to 125.0, "As" to 114.0, "Se" to 103.0, "Br" to 94.0, "Kr" to 88.0,
    "Rb" to 265.0, "Sr" to 219.0, "Ag" to 165.0, "Cd" to 161.0, "In" to 156.0, "Sn" to 145.0,
    "Sb" to 133.0, "Te" to 123.0, "I" to 115.0, "Cs" to 298.0, "Ba" to 253.0, "Au" to 174.0,
    "Hg" to 171.0, "Pb" to 175.0
)

/** 第一电离能 kJ·mol⁻¹（精选）。 */
private val FIRST_IONIZATION = mapOf(
    "H" to 1312.0, "He" to 2372.0, "Li" to 520.0, "Be" to 900.0, "B" to 801.0,
    "C" to 1086.0, "N" to 1402.0, "O" to 1314.0, "F" to 1681.0, "Ne" to 2081.0,
    "Na" to 496.0, "Mg" to 738.0, "Al" to 578.0, "Si" to 787.0, "P" to 1012.0,
    "S" to 1000.0, "Cl" to 1251.0, "Ar" to 1521.0, "K" to 419.0, "Ca" to 590.0,
    "Sc" to 633.0, "Ti" to 659.0, "V" to 651.0, "Cr" to 653.0, "Mn" to 717.0,
    "Fe" to 763.0, "Co" to 760.0, "Ni" to 737.0, "Cu" to 746.0, "Zn" to 906.0,
    "Ga" to 579.0, "Ge" to 762.0, "As" to 947.0, "Se" to 941.0, "Br" to 1140.0,
    "Kr" to 1351.0, "Rb" to 403.0, "Sr" to 550.0, "Ag" to 731.0, "Cd" to 868.0,
    "In" to 558.0, "Sn" to 709.0, "Sb" to 834.0, "Te" to 869.0, "I" to 1008.0,
    "Cs" to 376.0, "Ba" to 503.0, "Au" to 890.0, "Hg" to 1007.0, "Pb" to 716.0
)

/** 递变数值：金属性/还原性为位置定性分（0~1），其余为真实精选数据。 */
private fun trendValue(trend: PeriodicTrend, e: ChemElement): Double? = when (trend) {
    PeriodicTrend.NONE -> null
    PeriodicTrend.METALLIC, PeriodicTrend.REDOX -> {
        if (e.group == 18) 0.02
        else ((e.period - 1) / 6.0 * 0.55 + (18 - e.group) / 17.0 * 0.45)
            .coerceIn(0.0, 1.0)
    }
    // 优先 chem-data.json 全量数值（线D），内置精选表仅作缺失兜底
    PeriodicTrend.RADIUS ->
        e.atomicRadiusPm.takeIf { it > 0 } ?: ATOMIC_RADIUS[e.symbol]
    PeriodicTrend.ELECTRONEGATIVITY ->
        e.electronegativity.takeIf { it > 0 } ?: ELECTRONEGATIVITY[e.symbol]
    PeriodicTrend.IONIZATION ->
        e.firstIonizationKJ.takeIf { it > 0 } ?: FIRST_IONIZATION[e.symbol]
}

private fun trendRange(trend: PeriodicTrend): ClosedFloatingPointRange<Double> = when (trend) {
    PeriodicTrend.METALLIC, PeriodicTrend.REDOX -> 0.0..1.0
    PeriodicTrend.RADIUS -> 30.0..300.0
    PeriodicTrend.ELECTRONEGATIVITY -> 0.7..4.0
    PeriodicTrend.IONIZATION -> 350.0..2400.0
    PeriodicTrend.NONE -> 0.0..1.0
}

/** 色阶：低=蓝 → 中=青绿 → 高=红。 */
private fun scaleColor(t: Float): Color {
    val x = t.coerceIn(0f, 1f)
    return if (x < 0.5f) {
        val k = x / 0.5f
        Color(
            red = 0.15f + 0.05f * k, green = 0.45f + 0.35f * k, blue = 0.95f - 0.55f * k
        )
    } else {
        val k = (x - 0.5f) / 0.5f
        Color(
            red = 0.20f + 0.75f * k, green = 0.80f - 0.45f * k, blue = 0.40f - 0.25f * k
        )
    }
}

// ---------- 横屏全屏 ----------

/**
 * 仅用户点「横屏」后才横屏+全屏；默认竖屏不自动旋转。
 * landscape=false 恢复竖屏与系统栏，页面销毁一律恢复。
 */
@Composable
private fun LandscapeFullscreen(enabled: Boolean) {
    val context = LocalContext.current
    DisposableEffect(enabled) {
        val activity = context as? Activity
        if (activity != null) {
            if (enabled) {
                activity.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
                val controller = WindowCompat.getInsetsController(activity.window, activity.window.decorView)
                controller.systemBarsBehavior =
                    WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
                controller.hide(WindowInsetsCompat.Type.systemBars())
            } else {
                activity.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
                WindowCompat.getInsetsController(activity.window, activity.window.decorView)
                    .show(WindowInsetsCompat.Type.systemBars())
            }
        }
        onDispose {
            if (activity != null) {
                activity.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
                WindowCompat.getInsetsController(activity.window, activity.window.decorView)
                    .show(WindowInsetsCompat.Type.systemBars())
            }
        }
    }
}

// ---------- 主屏幕 ----------

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun PeriodicScreen(navigate: (Route) -> Unit) {
    var query by remember { mutableStateOf("") }
    var trend by remember { mutableStateOf(PeriodicTrend.NONE) }
    var showScale by remember { mutableStateOf(true) }
    var showArrows by remember { mutableStateOf(true) }
    var toolbarExpanded by remember { mutableStateOf(false) }
    var landscape by remember { mutableStateOf(false) }   // 默认竖屏
    LandscapeFullscreen(landscape)

    val elements = ChemData.elements
    val matched = remember(query, elements.size) {
        if (query.isBlank()) null
        else elements.filter {
            it.symbol.equals(query, true) || it.name.contains(query) ||
                it.english.contains(query, true) || it.z.toString() == query.trim()
        }.map { it.z }.toSet()
    }

    Box(Modifier.fillMaxSize().background(Palette.Bg)) {
        if (elements.isEmpty()) {
            EmptyState("元素加载中…")
        } else {
            // 表格主体占满全屏，工具栏悬浮其上（收起不遮表）
            BoxWithConstraints(Modifier.fillMaxSize().padding(horizontal = 6.dp, vertical = 4.dp)) {
                if (maxWidth > maxHeight) {
                    // 横屏：19 列 × 约 10.6 行一屏适宽适高，不裁切不错位
                    val cellByWidth = maxWidth / 19f
                    val cellByHeight = maxHeight / 10.6f
                    val cell = if (cellByWidth < cellByHeight) cellByWidth else cellByHeight
                    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                        PeriodicGrid(elements, matched, trend, showScale, showArrows, cell) { z ->
                            navigate(Route.ElementDetail(z))
                        }
                    }
                } else {
                    // 竖屏默认（安卓习惯）：18 族 + 周期标列共 19 列等比缩放一屏看全，
                    // 不横向裁切；格内小字自适应（序数/符号/相对原子质量），
                    // 中文名在小格省略、点元素进详情看；点「横屏」放大看。
                    // 仅纵向滚动（镧系/锕系在主表下方完整 15 个）。
                    val cell = maxWidth / 19f
                    Box(
                        Modifier.fillMaxSize()
                            .verticalScroll(rememberScrollState())
                            .padding(top = 56.dp, bottom = 16.dp)
                    ) {
                        PeriodicGrid(elements, matched, trend, showScale, showArrows, cell) { z ->
                            navigate(Route.ElementDetail(z))
                        }
                    }
                }
            }
        }

        // 可折叠工具栏
        if (toolbarExpanded) {
            Column(
                Modifier.align(Alignment.TopCenter).fillMaxWidth()
                    .padding(horizontal = 12.dp, vertical = 8.dp)
                    .clip(RoundedCornerShape(20.dp))
                    .background(Palette.BgDeep.copy(alpha = 0.94f))
                    .border(1.dp, Palette.Stroke, RoundedCornerShape(20.dp))
                    .padding(14.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text("元素周期表", color = Palette.TextMain, fontSize = 18.sp,
                        fontWeight = FontWeight.ExtraBold, maxLines = 1,
                        modifier = Modifier.weight(1f))
                    Text("${elements.size} 种元素 · 点元素看详情", color = Palette.Faint,
                        fontSize = 12.sp, maxLines = 1, softWrap = false)
                    Spacer(Modifier.size(10.dp))
                    ToggleChip("收起工具栏 ▴", false) { toolbarExpanded = false }
                }
                CapsuleSearch(query, { query = it }, "搜元素：符号 / 名称 / 原子序数")
                WrapRow {
                    PeriodicTrend.entries.forEach { t ->
                        ToggleChip(t.label, trend == t) { trend = t }
                    }
                }
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    ToggleChip("色阶叠加", showScale) { showScale = !showScale }
                    ToggleChip("递变箭头", showArrows) { showArrows = !showArrows }
                    ToggleChip(if (landscape) "竖屏" else "横屏", landscape) {
                        landscape = !landscape
                    }
                }
                if (trend != PeriodicTrend.NONE) {
                    val info = trendInfo(trend)
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(info.lowLabel, color = Palette.Muted, fontSize = 11.sp,
                            maxLines = 1, softWrap = false)
                        Spacer(Modifier.size(8.dp))
                        Box(
                            Modifier.weight(1f).height(10.dp).clip(CircleShape)
                                .background(Brush.horizontalGradient(
                                    listOf(scaleColor(0f), scaleColor(0.5f), scaleColor(1f))))
                        )
                        Spacer(Modifier.size(8.dp))
                        Text(info.highLabel, color = Palette.Muted, fontSize = 11.sp,
                            maxLines = 1, softWrap = false)
                    }
                    Text("→ ${info.horizontal}　↓ ${info.vertical}",
                        color = Palette.Mint, fontSize = 12.sp, lineHeight = 17.sp)
                } else {
                    // 分区图例
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(12.dp),
                        verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        listOf(
                            "碱金属" to Color(0xFFFB7185), "碱土金属" to Color(0xFFFB923C),
                            "副族/VIII（过渡）" to Color(0xFFFACC15), "IB/IIB" to Color(0xFF2DD4BF),
                            "主族非金属" to Color(0xFF34D399), "卤素" to Color(0xFF4ADE80),
                            "稀有气体" to Color(0xFF38BDF8), "类金属（分界）" to Color(0xFF14B8A6),
                            "镧系" to Color(0xFFF472B6), "锕系" to Color(0xFFC084FC)
                        ).forEach { (label, color) ->
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Box(Modifier.size(12.dp).clip(RoundedCornerShape(3.dp))
                                    .background(color))
                                Spacer(Modifier.size(5.dp))
                                Text(label, color = Palette.Muted, fontSize = 12.sp,
                                    maxLines = 1, softWrap = false)
                            }
                        }
                    }
                }
            }
        } else {
            Row(
                Modifier.align(Alignment.TopEnd).padding(12.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Box(
                    Modifier.clip(CircleShape)
                        .background(Palette.BgDeep.copy(alpha = 0.88f))
                        .border(1.dp, Palette.Stroke, CircleShape)
                        .heightIn(min = 48.dp)
                        .clickable { landscape = !landscape }
                        .padding(horizontal = 16.dp, vertical = 11.dp)
                ) {
                    Text(if (landscape) "竖屏" else "横屏", color = Palette.Teal,
                        fontSize = 13.sp, fontWeight = FontWeight.Bold,
                        maxLines = 1, softWrap = false)
                }
            Box(
                Modifier.clip(CircleShape)
                    .background(Palette.BgDeep.copy(alpha = 0.88f))
                    .border(1.dp, Palette.Stroke, CircleShape)
                    .heightIn(min = 48.dp)
                    .clickable { toolbarExpanded = true }
                    .padding(horizontal = 16.dp, vertical = 11.dp)
            ) {
                Text("工具 ▾", color = Palette.Teal, fontSize = 13.sp,
                    fontWeight = FontWeight.Bold, maxLines = 1, softWrap = false)
            }
            }
        }
    }
}

@Composable
private fun PeriodicGrid(
    elements: List<ChemElement>,
    highlighted: Set<Int>?,
    trend: PeriodicTrend,
    showScale: Boolean,
    showArrows: Boolean,
    cell: Dp,
    onTap: (Int) -> Unit
) {
    val main = remember(elements.size) {
        elements.filter { !isLanthanide(it) && !isActinide(it) }
            .associateBy { it.period to it.group }
    }
    val lanthanides = remember(elements.size) {
        elements.filter { isLanthanide(it) }.sortedBy { it.z }
    }
    val actinides = remember(elements.size) {
        elements.filter { isActinide(it) }.sortedBy { it.z }
    }
    val info = trendInfo(trend)

    Column {
        // 递变箭头（横向）：表头上方
        if (showArrows && trend != PeriodicTrend.NONE) {
            Row(Modifier.width(cell * 19f), verticalAlignment = Alignment.CenterVertically) {
                Spacer(Modifier.width(cell))
                Text("⟶  ${info.horizontal}", color = Palette.Amber, fontSize = 12.sp,
                    fontWeight = FontWeight.Bold, maxLines = 1,
                    overflow = TextOverflow.Ellipsis)
            }
            Spacer(Modifier.height(2.dp))
        }
        // 族标头行
        Row {
            Box(Modifier.size(cell), contentAlignment = Alignment.Center) {
                Text("周期/族", color = Palette.Faint,
                    fontSize = if (cell >= 30.dp) 9.sp else 6.sp,
                    fontWeight = FontWeight.Bold, textAlign = TextAlign.Center,
                    maxLines = 1, softWrap = false)
            }
            GROUP_LABELS.forEach { label ->
                Box(Modifier.size(cell), contentAlignment = Alignment.Center) {
                    Text(label, color = readableOnSurface(Palette.Mint),
                        fontSize = if (cell >= 38.dp) 11.sp else if (cell >= 26.dp) 8.5.sp else 7.sp,
                        fontWeight = FontWeight.ExtraBold, textAlign = TextAlign.Center,
                        maxLines = 1, softWrap = false)
                }
            }
        }
        // 主表 7 周期
        for (period in 1..7) {
            Row {
                Box(Modifier.size(cell), contentAlignment = Alignment.Center) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(PERIOD_LABELS[period - 1], color = readableOnSurface(Palette.Mint),
                            fontSize = if (cell >= 30.dp) 13.sp else 9.sp,
                            fontWeight = FontWeight.ExtraBold, maxLines = 1)
                        if (showArrows && trend != PeriodicTrend.NONE && period == 4) {
                            Text("↓", color = Palette.Amber, fontSize = 12.sp,
                                fontWeight = FontWeight.ExtraBold, maxLines = 1)
                        }
                    }
                }
                for (group in 1..18) {
                    val e = main[period to group]
                    Box(Modifier.size(cell).padding(1.dp)) {
                        when {
                            e != null -> ElementCell(e, highlighted, trend, showScale, cell, onTap)
                            period == 6 && group == 3 && lanthanides.isNotEmpty() ->
                                PlaceholderCell("57–71", "镧系", Color(0xFFF472B6), cell)
                            period == 7 && group == 3 && actinides.isNotEmpty() ->
                                PlaceholderCell("89–103", "锕系", Color(0xFFC084FC), cell)
                            else -> Spacer(Modifier.fillMaxSize())
                        }
                    }
                }
            }
        }
        // 镧系 / 锕系行（课本置于主表下方，前空两列对齐 IIIB）
        if (lanthanides.isNotEmpty() || actinides.isNotEmpty()) {
            Spacer(Modifier.height(cell * 0.35f))
            listOf("镧系" to lanthanides, "锕系" to actinides).forEach { (label, rowElements) ->
                if (rowElements.isNotEmpty()) {
                    Row {
                        Box(Modifier.size(cell), contentAlignment = Alignment.Center) {
                            Text(label, color = readableOnSurface(Palette.Mint),
                                fontSize = if (cell >= 30.dp) 11.sp else 8.sp,
                                fontWeight = FontWeight.ExtraBold, maxLines = 1, softWrap = false)
                        }
                        Spacer(Modifier.size(cell * 2f))
                        rowElements.take(15).forEach { e ->
                            Box(Modifier.size(cell).padding(1.dp)) {
                                ElementCell(e, highlighted, trend, showScale, cell, onTap)
                            }
                        }
                        Spacer(Modifier.size(cell))
                    }
                }
            }
        }
        if (showArrows && trend != PeriodicTrend.NONE) {
            Spacer(Modifier.height(4.dp))
            Text("↓  ${info.vertical}", color = Palette.Amber, fontSize = 12.sp,
                fontWeight = FontWeight.Bold, maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                modifier = Modifier.width(cell * 19f).padding(start = cell))
        }
    }
}

@Composable
private fun ElementCell(
    e: ChemElement, highlighted: Set<Int>?, trend: PeriodicTrend,
    showScale: Boolean, cell: Dp, onTap: (Int) -> Unit
) {
    val zone = zoneColor(e)
    val dimmed = highlighted != null && e.z !in highlighted
    val interaction = remember { MutableInteractionSource() }
    val value = if (trend != PeriodicTrend.NONE && showScale) trendValue(trend, e) else null
    val range = trendRange(trend)
    val bg = when {
        dimmed -> zone.copy(alpha = 0.08f)
        value != null -> scaleColor(
            ((value - range.start) / (range.endInclusive - range.start)).toFloat()
        ).copy(alpha = 0.88f)
        trend != PeriodicTrend.NONE && showScale -> Color(0xFF334155).copy(alpha = 0.55f)
        else -> zone.copy(alpha = 0.32f)
    }
    val onScale = value != null && !dimmed
    val symbolColor = when {
        dimmed -> Palette.Faint
        onScale -> Color.White
        else -> zone
    }
    val subColor = when {
        dimmed -> Palette.Faint
        onScale -> Color.White.copy(alpha = 0.92f)
        else -> Palette.TextMain
    }
    // 格内数值（线D）：相对原子质量任何格宽都显示（massText 原样，含 [98]
    // 方括号与课本尾零）；旧逻辑 cell>=46dp 才显示，手机横/竖屏永不触发。
    // 竖屏 18 族完整时格约 19–21dp：小格省中文名（详情/搜索仍有），
    // 保原子序数+符号+相对原子质量三行小字不裁切；格变大自动恢复中文名。
    val massLabel = e.massText.ifBlank { if (e.mass > 0) trimNum(e.mass) else "" }
    val showValue = onScale && cell >= 34.dp &&
        trend !in listOf(PeriodicTrend.METALLIC, PeriodicTrend.REDOX)
    val bottomLabel = if (showValue && value != null) trimNum(value) else massLabel
    val showName = cell >= 38.dp
    val zSize = when { cell >= 46.dp -> 8.5.sp; cell >= 30.dp -> 7.sp; else -> 5.sp }
    val symbolSize = when {
        cell >= 46.dp -> 16.sp; cell >= 38.dp -> 14.sp
        cell >= 30.dp -> 14.sp; cell >= 24.dp -> 11.sp; else -> 9.5.sp
    }
    val bottomSize = when {
        cell >= 46.dp -> 8.5.sp; cell >= 30.dp -> 7.sp; else -> 5.sp
    }
    Box(
        modifier = Modifier.fillMaxSize()
            .pressScale(interaction)
            .clip(RoundedCornerShape(5.dp))
            .background(bg)
            .then(
                if (e.symbol in METALLOIDS && !dimmed)
                    Modifier.border(1.6.dp, Color(0xFF14B8A6), RoundedCornerShape(5.dp))
                else Modifier
            )
            .clickable(interactionSource = interaction, indication = ripple()) { onTap(e.z) }
            .padding(horizontal = if (cell < 30.dp) 1.dp else 2.dp, vertical = 0.dp)
    ) {
        Column(Modifier.fillMaxSize(), verticalArrangement = Arrangement.Center) {
            Text(
                e.z.toString(), color = if (dimmed) Palette.Faint else subColor.copy(alpha = 0.85f),
                fontSize = zSize, lineHeight = zSize * 1.1f, maxLines = 1, softWrap = false
            )
            Text(
                e.symbol, color = if (onScale || dimmed) symbolColor else readableOnSurface(symbolColor),
                fontSize = symbolSize, lineHeight = symbolSize * 1.08f,
                fontWeight = FontWeight.ExtraBold, textAlign = TextAlign.Center,
                maxLines = 1, softWrap = false,
                modifier = Modifier.fillMaxWidth()
            )
            if (showName) {
                Text(
                    e.name, color = subColor,
                    fontSize = if (cell >= 46.dp) 10.sp else 8.5.sp,
                    lineHeight = if (cell >= 46.dp) 11.sp else 9.5.sp,
                    textAlign = TextAlign.Center, maxLines = 1, softWrap = false,
                    modifier = Modifier.fillMaxWidth()
                )
            }
            if (bottomLabel.isNotBlank()) {
                Text(
                    bottomLabel, color = subColor.copy(alpha = 0.9f),
                    fontSize = bottomSize, lineHeight = bottomSize * 1.1f,
                    textAlign = TextAlign.Center, maxLines = 1, softWrap = false,
                    modifier = Modifier.fillMaxWidth()
                )
            }
        }
    }
}

@Composable
private fun PlaceholderCell(range: String, label: String, color: Color, cell: Dp) {
    Box(
        Modifier.fillMaxSize().clip(RoundedCornerShape(5.dp))
            .background(color.copy(alpha = 0.20f))
            .border(1.dp, color.copy(alpha = 0.6f), RoundedCornerShape(5.dp))
            .padding(2.dp),
        contentAlignment = Alignment.Center
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text(range, color = Palette.Muted,
                fontSize = if (cell >= 46.dp) 9.sp else 6.sp, lineHeight = 10.sp,
                textAlign = TextAlign.Center, maxLines = 1, softWrap = false)
            Text(label, color = color,
                fontSize = if (cell >= 46.dp) 13.sp else 9.sp, lineHeight = 15.sp,
                fontWeight = FontWeight.ExtraBold, textAlign = TextAlign.Center, maxLines = 1)
            Text("↓", color = color, fontSize = 10.sp, lineHeight = 11.sp, maxLines = 1)
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun ElementDetailScreen(z: Int, navigate: (Route) -> Unit) {
    val e = ChemData.elements.firstOrNull { it.z == z }
    if (e == null) {
        EmptyState("未找到该元素")
        return
    }
    val color = zoneColor(e)
    val groupLabel = GROUP_LABELS.getOrNull(e.group - 1) ?: ""
    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            PressableCard(onClick = {}, corner = 26,
                brush = Brush.linearGradient(listOf(color.copy(alpha = 0.55f), Palette.Surface)),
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
                            Text(
                                e.massText.ifBlank { trimNum(e.mass) },
                                color = Palette.Muted, fontSize = 12.sp, maxLines = 1
                            )
                        }
                    }
                    Spacer(Modifier.size(18.dp))
                    Column(Modifier.weight(1f)) {
                        Text(e.name, color = Palette.TextMain, fontSize = 26.sp,
                            fontWeight = FontWeight.ExtraBold, maxLines = 1,
                            overflow = TextOverflow.Ellipsis)
                        if (e.english.isNotBlank()) {
                            Text(e.english, color = Palette.Muted, fontSize = 15.sp, maxLines = 1,
                                overflow = TextOverflow.Ellipsis)
                        }
                        Spacer(Modifier.height(8.dp))
                        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            if (e.category.isNotBlank()) TagChip(e.category, color)
                            TagChip(elementZone(e), Palette.Mint)
                            if (e.block.isNotBlank()) TagChip(e.block, Palette.Teal)
                            if (groupLabel.isNotBlank()) TagChip("$groupLabel 族", Palette.Amber)
                        }
                    }
                }
            }
        }
        item {
            PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                Column {
                    // 课本数值全量（线D）：无可靠值显示「—」并注明，不填假数；
                    // 颜色走 Palette，深/浅/跟随系统三档均可读。
                    InfoBlock("原子序数", e.z.toString())
                    InfoBlock("相对原子质量", buildString {
                        append(e.massText.ifBlank {
                            if (e.mass > 0) trimNum(e.mass) else "—"
                        })
                        if (e.massText.startsWith("[")) {
                            append("（方括号内为无稳定同位素元素最长寿命同位素的质量数，非标准相对原子质量）")
                        }
                    })
                    InfoBlock("周期 / 族 / 分区", buildString {
                        if (e.period > 0) append("第 ${e.period} 周期")
                        if (groupLabel.isNotBlank()) append(" · $groupLabel 族")
                        append(" · ${elementZone(e)}")
                        if (e.block.isNotBlank()) append(" · ${e.block}")
                    })
                    InfoBlock("分类", listOf(e.category, e.metallicity)
                        .filter { it.isNotBlank() }.distinct().joinToString(" · "))
                    InfoBlock("价电子排布", e.valenceConfig.ifBlank { "—" })
                    if (e.valenceElectrons > 0) {
                        InfoBlock("价电子数", e.valenceElectrons.toString())
                    }
                    InfoBlock("电子层排布", e.shellConfig.ifBlank { "—" })
                    InfoBlock("基态电子排布", e.electronConfig)
                    InfoBlock("常见化合价 / 氧化态",
                        e.oxidationStates.ifBlank { "—" })
                    val en = e.electronegativity.takeIf { it > 0 } ?: ELECTRONEGATIVITY[e.symbol]
                    InfoBlock("电负性（Pauling）",
                        en?.let { trimNum(it) } ?: "—（无可靠 Pauling 值）")
                    val radius = e.atomicRadiusPm.takeIf { it > 0 }
                        ?: ATOMIC_RADIUS[e.symbol]
                    InfoBlock("原子半径",
                        radius?.let { "${trimNum(it)} pm（经验/共价近似，不同定义数值不同）" }
                            ?: "—（无可靠数据）")
                    val ionization = e.firstIonizationKJ.takeIf { it > 0 }
                        ?: FIRST_IONIZATION[e.symbol]
                    InfoBlock("第一电离能",
                        ionization?.let { "${trimNum(it)} kJ·mol⁻¹" }
                            ?: "—（无可靠数据）")
                    if (e.redoxTrend.isNotBlank()) {
                        InfoBlock("递变规律", e.redoxTrend)
                    }
                    InfoBlock("性质", e.properties)
                    InfoBlock(
                        "数据口径",
                        "相对原子质量按人教版附录元素周期表（与 IUPAC 简化标准原子量一致）；" +
                            "价电子/电子层排布由基态电子排布导出；电负性为 Pauling 值，" +
                            "原子半径为近似值、第一电离能取整。超重元素化合价为预测值。"
                    )
                }
            }
        }
        item {
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp)) {
                ToggleChip("价电子专题", false) { navigate(Route.TopicDetail("valence")) }
                ToggleChip("物质中心搜 ${e.symbol}", false) { navigate(Route.SubstanceHub) }
                ToggleChip("返回周期表", false) { navigate(Route.Periodic) }
            }
        }
        item {
            val prev = ChemData.elements.firstOrNull { it.z == z - 1 }
            val next = ChemData.elements.firstOrNull { it.z == z + 1 }
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                if (prev != null) {
                    Box(Modifier.weight(1f)) {
                        PressableCard(onClick = { navigate(Route.ElementDetail(prev.z)) },
                            corner = 18, contentPadding = PaddingValues(14.dp)) {
                            Text("← ${prev.z} ${prev.symbol} ${prev.name}",
                                color = Palette.Muted, fontSize = 14.sp, maxLines = 1,
                                overflow = TextOverflow.Ellipsis)
                        }
                    }
                }
                if (next != null) {
                    Box(Modifier.weight(1f)) {
                        PressableCard(onClick = { navigate(Route.ElementDetail(next.z)) },
                            corner = 18, contentPadding = PaddingValues(14.dp)) {
                            Text("${next.z} ${next.symbol} ${next.name} →",
                                color = Palette.Muted, fontSize = 14.sp, maxLines = 1,
                                overflow = TextOverflow.Ellipsis)
                        }
                    }
                }
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}
