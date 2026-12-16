package com.tifen.chem

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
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
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.floor
import kotlin.math.log10
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

// MARK: 虚拟实验模拟（8 个：参数滑杆 + 实时读数 + 步骤引导 + 粒子动画）

data class SimInfo(val id: String, val title: String, val subtitle: String, val colors: List<Color>)

object VirtualLabCatalog {
    val all = listOf(
        SimInfo("titration", "酸碱滴定曲线", "强/弱酸 · pH 实时曲线 · 指示剂变色", listOf(Color(0xFF0D9488), Color(0xFF2DD4BF))),
        SimInfo("equilibrium", "化学平衡移动", "合成氨 · 温度/压强 · 勒夏特列", listOf(Color(0xFF2563EB), Color(0xFF38BDF8))),
        SimInfo("galvanic", "原电池（锌铜）", "电子/离子流 · 能斯特方程", listOf(Color(0xFFD97706), Color(0xFFFBBF24))),
        SimInfo("electrolysis", "电解池", "CuCl₂/食盐水/水 · 法拉第定律", listOf(Color(0xFF7C3AED), Color(0xFFC084FC))),
        SimInfo("gas", "气体收集", "O₂/H₂/CO₂/Cl₂ · 收集方法选择", listOf(Color(0xFF16A34A), Color(0xFF4ADE80))),
        SimInfo("flame", "焰色试验", "六种金属 · 钴玻璃 · 波长", listOf(Color(0xFFDB2777), Color(0xFFF472B6))),
        SimInfo("rate", "反应速率", "温度/浓度/催化剂 · 产气曲线", listOf(Color(0xFF2563EB), Color(0xFF38BDF8))),
        SimInfo("colloid", "胶体与丁达尔", "激光光路 · 聚沉 · 粒径", listOf(Color(0xFF0D9488), Color(0xFF2DD4BF)))
    )
}

@Composable
fun VirtualLabScreen(navigate: (Route) -> Unit) {
    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            Box(Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp))
                .background(Palette.HeroGradient).padding(18.dp)) {
                Column {
                    Text("虚拟实验模拟", color = Color.White, fontSize = 20.sp, fontWeight = FontWeight.ExtraBold)
                    Spacer(Modifier.height(4.dp))
                    Text("${VirtualLabCatalog.all.size} 个可交互模拟 · 拖滑杆改参数，曲线与读数实时变化 · 可切换 3D 装置",
                        color = Color.White.copy(alpha = 0.92f), fontSize = 13.sp)
                }
            }
        }
        val rows = VirtualLabCatalog.all.chunked(2)
        items(rows.size) { r ->
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                rows[r].forEach { sim ->
                    Box(Modifier.weight(1f)) {
                        PressableCard(onClick = { navigate(Route.VirtualSim(sim.id)) },
                            modifier = Modifier.fillMaxWidth(), corner = 20,
                            contentPadding = PaddingValues(14.dp)) {
                            Column {
                                Box(Modifier.size(54.dp).clip(RoundedCornerShape(16.dp))
                                    .background(Brush.linearGradient(sim.colors)),
                                    contentAlignment = Alignment.Center) {
                                    Text("⚗", color = Color.White, fontSize = 26.sp)
                                }
                                Spacer(Modifier.height(10.dp))
                                Text(sim.title, color = Palette.TextMain, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold)
                                Spacer(Modifier.height(4.dp))
                                Text(sim.subtitle, color = Palette.Muted, fontSize = 12.sp, lineHeight = 17.sp)
                            }
                        }
                    }
                }
            }
        }
        item {
            PressableCard(onClick = { navigate(Route.Experiment3DHub) }, corner = 24,
                brush = Brush.linearGradient(listOf(Color(0xFF7C3AED), Color(0xFFC084FC))),
                contentPadding = PaddingValues(18.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(Modifier.size(56.dp).clip(RoundedCornerShape(16.dp))
                        .background(Color.White.copy(alpha = 0.22f)), contentAlignment = Alignment.Center) {
                        Text("3D", color = Color.White, fontWeight = FontWeight.ExtraBold, fontSize = 18.sp)
                    }
                    Spacer(Modifier.size(14.dp))
                    Column(Modifier.weight(1f)) {
                        Text("课本实验 3D 装置", color = Color.White, fontSize = 17.sp, fontWeight = FontWeight.ExtraBold)
                        Text("全部实验都有 3D 装置：拖动旋转、分步动画、现象演示",
                            color = Color.White.copy(alpha = 0.9f), fontSize = 13.sp)
                    }
                    Text("›", color = Color.White, fontSize = 24.sp)
                }
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}

@Composable
fun VirtualSimScreen(id: String) {
    when (id) {
        "titration" -> TitrationSim()
        "equilibrium" -> EquilibriumSim()
        "galvanic" -> GalvanicSim()
        "electrolysis" -> ElectrolysisSim()
        "gas" -> GasSim()
        "flame" -> FlameSim()
        "rate" -> RateSim()
        else -> ColloidSim()
    }
}

// MARK: 通用脚手架

/**
 * 虚拟实验脚手架：模拟图示（2D 曲线/粒子，参数实时计算）与真 3D 装置可切换。
 * 真 3D 为对应课本实验的 OpenGL ES3 装置场景（逐件仪器建模），
 * 其进度/步骤高亮与本模拟的参数和步骤引导同步；曲线与读数仍由模拟参数实时计算。
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SimScaffold(
    title: String, subtitle: String, steps: List<String>,
    canvas: @Composable () -> Unit, controls: @Composable () -> Unit,
    experimentId: String? = null, progress: Float = 0.5f
) {
    var step by remember { mutableIntStateOf(0) }
    var show3D by remember { mutableStateOf(false) }
    var yaw by remember { mutableFloatStateOf(0.55f) }
    var pitch by remember { mutableFloatStateOf(0.42f) }
    var zoom by remember { mutableFloatStateOf(1f) }
    var showLabels by remember { mutableStateOf(true) }
    var autoRotate by remember { mutableStateOf(false) }
    val time = rememberAnimTime(true)
    val experiment = experimentId?.let { id -> ChemData.experiments.firstOrNull { it.id == id } }
    val config = experiment?.let { Experiment3DCatalog.configs[it.id] }
    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            Box(Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp))
                .background(Palette.HeroGradient).padding(18.dp)) {
                Column {
                    Text(title, color = Color.White, fontSize = 20.sp, fontWeight = FontWeight.ExtraBold,
                        maxLines = 1, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
                    Spacer(Modifier.height(4.dp))
                    Text(subtitle, color = Color.White.copy(alpha = 0.92f), fontSize = 13.sp, lineHeight = 18.sp)
                }
            }
        }
        if (experiment != null && config != null) {
            item {
                SegmentedRow(listOf("模拟图示（曲线与读数）", "3D 装置"), if (show3D) 1 else 0) {
                    show3D = it == 1
                }
            }
        }
        item {
            Box(Modifier.fillMaxWidth().heightIn(min = if (show3D) 360.dp else 320.dp, max = 460.dp)
                .clip(RoundedCornerShape(26.dp))
                .background(Brush.linearGradient(listOf(Color(0xFF031A21), Color(0xFF05383D))))) {
                if (show3D && experiment != null && config != null) {
                    val activeIndex = if (steps.size <= 1) 0 else
                        step * max(experiment.apparatus.size - 1, 0) / max(steps.size - 1, 1)
                    ExperimentSceneCanvas(
                        experiment, config,
                        yaw + if (autoRotate) time * 0.35f else 0f, pitch, zoom,
                        progress.coerceIn(0f, 1f), time, activeIndex, showLabels, 15f,
                        Modifier.fillMaxSize(),
                        onRotate = { dx, dy ->
                            if (autoRotate) { yaw += time * 0.35f; autoRotate = false }
                            yaw += dx * 0.011f
                            pitch = (pitch + dy * 0.009f).coerceIn(-0.25f, 1.25f)
                        },
                        onZoom = { factor -> zoom = (zoom * factor).coerceIn(0.55f, 2.8f) }
                    )
                    Column(
                        Modifier.padding(12.dp).clip(RoundedCornerShape(14.dp))
                            .background(Color.Black.copy(alpha = 0.42f))
                            .padding(horizontal = 12.dp, vertical = 8.dp)
                    ) {
                        Text(experiment.name, color = Color.White, fontSize = 15.sp,
                            fontWeight = FontWeight.ExtraBold, maxLines = 1,
                            overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
                        Text("3D 装置 · 拖动旋转 · 双指缩放",
                            color = Palette.Mint, fontSize = 11.sp, fontWeight = FontWeight.Bold,
                            maxLines = 1, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
                    }
                } else {
                    canvas()
                }
            }
            if (show3D && experiment != null) {
                Spacer(Modifier.height(10.dp))
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    ToggleChip("仪器标注", showLabels) { showLabels = !showLabels }
                    ToggleChip("自动旋转", autoRotate) { autoRotate = !autoRotate }
                    ToggleChip("复位视角", false) { yaw = 0.55f; pitch = 0.42f; zoom = 1f }
                }
            }
        }
        if (experiment != null) {
            item { ExperimentEquationCard(experiment, progress = progress.coerceIn(0f, 1f)) }
        }
        item {
            PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(16.dp)) {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text("参数调节 · 实时读数", color = Palette.Mint, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold)
                    controls()
                }
            }
        }
        item {
            PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(16.dp)) {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                        Text("步骤引导", color = Palette.Mint, fontSize = 16.sp,
                            fontWeight = FontWeight.ExtraBold, modifier = Modifier.weight(1f))
                        ToggleChip("上一步", false) { step = max(0, step - 1) }
                        Spacer(Modifier.size(8.dp))
                        ToggleChip("下一步", false) { step = min(steps.size - 1, step + 1) }
                    }
                    steps.forEachIndexed { i, s ->
                        Row(
                            Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp))
                                .background(if (i == step) Palette.Teal.copy(alpha = 0.14f) else Color.Transparent)
                                .clickable { step = i }.padding(10.dp),
                            verticalAlignment = Alignment.Top
                        ) {
                            Box(Modifier.size(if (i == step) 32.dp else 28.dp).clip(CircleShape)
                                .background(if (i == step) Palette.Teal else Palette.Surface2),
                                contentAlignment = Alignment.Center) {
                                Text("${i + 1}", color = if (i == step) Color(0xFF04211D) else Palette.Muted,
                                    fontWeight = FontWeight.ExtraBold, maxLines = 1)
                            }
                            Spacer(Modifier.size(12.dp))
                            Text(s, color = Palette.TextMain, fontSize = 15.sp,
                                fontWeight = if (i == step) FontWeight.SemiBold else FontWeight.Normal,
                                lineHeight = 22.sp, modifier = Modifier.weight(1f))
                        }
                    }
                    if (experiment != null) {
                        Text("上方是课本实验「${experiment.name}」的装置；改参数时曲线、读数与步骤会一起更新。",
                            color = Palette.Faint, fontSize = 12.sp, lineHeight = 17.sp)
                    }
                }
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}

@Composable
fun SimSwitchRow(title: String, on: Boolean, onChange: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically) {
        Text(title, color = Palette.TextMain, fontSize = 14.sp, fontWeight = FontWeight.Bold,
            maxLines = 2, lineHeight = 19.sp, modifier = Modifier.weight(1f))
        Spacer(Modifier.size(10.dp))
        Switch(checked = on, onCheckedChange = onChange,
            colors = SwitchDefaults.colors(checkedThumbColor = Color.White, checkedTrackColor = Palette.Teal))
    }
}

@Composable
fun SegmentedRow(options: List<String>, selected: Int, onSelect: (Int) -> Unit) {
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        options.forEachIndexed { i, opt ->
            val sel = i == selected
            Box(Modifier.weight(1f).clip(CircleShape)
                .background(if (sel) Palette.Teal else Palette.Surface2)
                .heightIn(min = 48.dp)
                .clickable { onSelect(i) }.padding(vertical = 12.dp),
                contentAlignment = Alignment.Center) {
                Text(opt, color = if (sel) Color(0xFF04211D) else Palette.TextMain,
                    fontSize = 13.sp, fontWeight = FontWeight.Bold, maxLines = 2,
                    textAlign = androidx.compose.ui.text.style.TextAlign.Center,
                    modifier = Modifier.padding(horizontal = 6.dp))
            }
        }
    }
}

// 画布小工具
fun DrawScope.simBeaker(center: Offset, w: Float, h: Float, liquid: Color, fill: Float) {
    val outline = Path().apply {
        moveTo(center.x - w / 2, center.y - h / 2)
        lineTo(center.x - w / 2 + 6, center.y + h / 2)
        lineTo(center.x + w / 2 - 6, center.y + h / 2)
        lineTo(center.x + w / 2, center.y - h / 2)
    }
    drawPath(outline, Color.White.copy(alpha = 0.10f))
    val lh = h * fill
    drawRect(liquid.copy(alpha = 0.78f),
        topLeft = Offset(center.x - w / 2 + 8, center.y + h / 2 - lh), size = Size(w - 16, lh - 4))
    drawPath(outline, Color.White.copy(alpha = 0.75f), style = Stroke(2.4f))
    for (i in 1..4) {
        val y = center.y + h / 2 - h * i / 5
        drawLine(Color.White.copy(alpha = 0.55f),
            Offset(center.x + w / 2 - 22, y), Offset(center.x + w / 2 - 8, y), strokeWidth = 1.4f)
    }
}

fun frac(v: Float): Float = v - floor(v)

fun DrawScope.simParticles(center: Offset, w: Float, h: Float, count: Int, time: Float,
                           color: Color, label: String? = null,
                           drawLabel: (String, Offset, Color, Float) -> Unit) {
    for (i in 0 until count) {
        val r1 = frac(sin(i * 127.1f) * 43758.5f)
        val r2 = frac(sin(i * 311.7f) * 12543.2f)
        val phase = frac(time * (0.18f + r2 * 0.25f) + r1)
        val x = center.x + (r1 - 0.5f) * (w - 34) + sin(time * 2 + i) * 3
        val y = center.y + h / 2 - 12 - phase * (h - 34)
        val r = 3f + r2 * 4.5f
        drawCircle(color.copy(alpha = 0.9f - phase * 0.35f), radius = r, center = Offset(x, y))
        if (label != null && i % 6 == 0) drawLabel(label, Offset(x, y), Color.White, 9f)
    }
}

@Composable
fun rememberLabelDrawer(): (DrawScope, String, Offset, Color, Float) -> Unit {
    val measurer = rememberTextMeasurer()
    return remember {
        { scope: DrawScope, text: String, pt: Offset, color: Color, sizeSp: Float ->
            val layout = measurer.measure(text, TextStyle(color = color, fontSize = sizeSp.sp, fontWeight = FontWeight.Bold))
            with(scope) {
                drawText(layout, topLeft = Offset(pt.x - layout.size.width / 2, pt.y - layout.size.height / 2))
            }
        }
    }
}

// MARK: 1 滴定

@Composable
fun TitrationSim() {
    var weak by remember { mutableStateOf(false) }
    var ca by remember { mutableFloatStateOf(0.10f) }
    var cb by remember { mutableFloatStateOf(0.10f) }
    var vb by remember { mutableFloatStateOf(12f) }
    val va = 25f
    val vEq = ca * va / cb
    fun ph(v: Float): Float {
        val na = ca * va / 1000f; val nb = cb * v / 1000f; val vol = (va + v) / 1000f
        if (!weak) {
            return when {
                kotlin.math.abs(na - nb) < 1e-9f -> 7f
                na > nb -> -log10((na - nb) / vol)
                else -> 14f + log10((nb - na) / vol)
            }
        }
        val ka = 1.8e-5f; val pKa = 4.74f
        return when {
            v < 0.01f -> -log10(sqrt(ka * ca))
            v < vEq - 0.05f -> pKa + log10(nb / max(na - nb, 1e-9f))
            v <= vEq + 0.05f -> 7f + 0.5f * (pKa + log10(max(na / vol, 1e-9f)))
            else -> 14f + log10(max((nb - na) / vol, 1e-12f))
        }
    }
    val time = rememberAnimTime(true)
    val label = rememberLabelDrawer()
    SimScaffold("酸碱滴定曲线", "25.00 mL 酸 + NaOH 滴定 · 酚酞指示剂 · 观察突跃范围",
        listOf("酸式/碱式滴定管润洗、装液、排气泡、调零读数。",
            "锥形瓶中加 25.00 mL 待测酸与 2 滴酚酞，瓶下垫白纸。",
            "左手控制活塞逐滴加入 NaOH，右手摇瓶，近终点半滴操作。",
            "溶液由无色变为浅粉红且半分钟不褪色，记录终点体积，平行滴定 2~3 次。"),
        experimentId = "exp-0021", progress = (vb / 50f).coerceIn(0f, 1f),
        canvas = {
            Canvas(Modifier.fillMaxSize()) {
                val bx = size.width * 0.24f
                drawRect(Color.White.copy(alpha = 0.16f), Offset(bx - 7, 26f), Size(14f, 150f))
                drawRect(Palette.Teal.copy(alpha = 0.75f), Offset(bx - 5, 26f + vb * 1.7f), Size(10f, 150f - vb * 1.7f))
                drawRect(Color.White.copy(alpha = 0.8f), Offset(bx - 7, 26f), Size(14f, 150f), style = Stroke(2f))
                for (i in 0..10) drawLine(Color.White.copy(alpha = 0.6f),
                    Offset(bx + 7, 26f + i * 15f), Offset(bx + 15, 26f + i * 15f), strokeWidth = 1.2f)
                drawLine(Color.White.copy(alpha = 0.8f), Offset(bx, 176f), Offset(bx, 196f), strokeWidth = 3f)
                val drop = frac(time * 1.6f)
                drawOval(Palette.Mint, Offset(bx - 3.5f, 196f + drop * 34f), Size(7f, 10f))
                val flaskColor = when {
                    ph(vb) < 8.2f -> Color.White.copy(alpha = 0.25f)
                    ph(vb) < 10f -> Color(0xFFF9A8D4).copy(alpha = 0.85f)
                    else -> Color.Red.copy(alpha = 0.85f)
                }
                val flask = Path().apply {
                    moveTo(bx - 16, 228f); lineTo(bx - 58, 298f); lineTo(bx + 58, 298f); lineTo(bx + 16, 228f); close()
                }
                drawPath(flask, flaskColor)
                drawPath(flask, Color.White.copy(alpha = 0.8f), style = Stroke(2.4f))
                label(this, "NaOH ${String.format("%.1f", vb)} mL", Offset(bx, 16f), Palette.Mint, 12f)
                label(this, if (weak) "CH₃COOH + 酚酞" else "HCl + 酚酞", Offset(bx, 312f), Color.White, 11f)
                val ox = size.width * 0.48f; val oy = 36f; val cw = size.width * 0.46f; val ch = 238f
                drawLine(Color.White.copy(alpha = 0.65f), Offset(ox, oy), Offset(ox, oy + ch), strokeWidth = 1.6f)
                drawLine(Color.White.copy(alpha = 0.65f), Offset(ox, oy + ch), Offset(ox + cw, oy + ch), strokeWidth = 1.6f)
                for (phv in listOf(0f, 7f, 14f)) {
                    val y = oy + ch - phv / 14f * ch
                    drawLine(Color.White.copy(alpha = 0.14f), Offset(ox, y), Offset(ox + cw, y),
                        strokeWidth = 1f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(4f, 4f)))
                    label(this, "${phv.toInt()}", Offset(ox - 14, y), Color.White, 10f)
                }
                val curve = Path()
                for (i in 0..120) {
                    val v = i / 120f * 50f
                    val x = ox + v / 50f * cw
                    val y = oy + ch - ph(v).coerceIn(0f, 14f) / 14f * ch
                    if (i == 0) curve.moveTo(x, y) else curve.lineTo(x, y)
                }
                drawPath(curve, Palette.Mint, style = Stroke(3f))
                val px = ox + vb / 50f * cw
                val py = oy + ch - ph(vb).coerceIn(0f, 14f) / 14f * ch
                drawCircle(Palette.Amber, radius = 6f, center = Offset(px, py))
                drawCircle(Palette.Amber.copy(alpha = 0.6f), radius = 10f, center = Offset(px, py), style = Stroke(1.6f))
                label(this, "pH = ${String.format("%.2f", ph(vb))}",
                    Offset(min(px + 44, ox + cw - 30), max(py - 18, 18f)), Palette.Amber, 12f)
                label(this, "V(NaOH)/mL →", Offset(ox + cw / 2, oy + ch + 20), Color.White, 11f)
                label(this, "等当点 ${String.format("%.1f", vEq)} mL",
                    Offset(ox + min(vEq, 50f) / 50f * cw, oy + ch + 38), Palette.Mint, 10f)
            }
        },
        controls = {
            SegmentedRow(listOf("强酸 HCl", "弱酸 CH₃COOH"), if (weak) 1 else 0) { weak = it == 1 }
            ParamSliderRow("酸浓度", ca, 0.02f..0.50f, String.format("%.2f mol·L⁻¹", ca)) { ca = it }
            ParamSliderRow("NaOH 浓度", cb, 0.02f..0.50f, String.format("%.2f mol·L⁻¹", cb)) { cb = it }
            ParamSliderRow("滴加体积", vb, 0f..50f, String.format("%.1f mL", vb)) { vb = it }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                ReadoutChip("距等当点", String.format("%+.1f mL", vb - vEq), Modifier.weight(1f))
                ReadoutChip("等当点体积", String.format("%.1f mL", vEq), Modifier.weight(1f))
                ReadoutChip("酚酞颜色", if (ph(vb) < 8.2f) "无色" else if (ph(vb) < 10f) "浅粉红" else "红色", Modifier.weight(1f))
            }
            Text(if (weak) "弱酸滴定：等当点 pH>7（盐水解），突跃范围小，选酚酞；半等当点 pH=pKa。"
                else "强酸滴定：等当点 pH=7，突跃范围大，甲基橙/酚酞均可。",
                color = Palette.Muted, fontSize = 13.sp)
        })
}

// MARK: 2 平衡

@Composable
fun EquilibriumSim() {
    var temp by remember { mutableFloatStateOf(450f) }
    var pressure by remember { mutableFloatStateOf(20f) }
    val conversion = (0.62f - (temp - 350f) / 350f * 0.42f + log10(max(pressure, 1f)) / 2.3f * 0.30f)
        .coerceIn(0.03f, 0.92f)
    val time = rememberAnimTime(true)
    val label = rememberLabelDrawer()
    SimScaffold("化学平衡移动", "N₂ + 3H₂ ⇌ 2NH₃（ΔH<0）· 勒夏特列原理",
        listOf("观察平衡时各组分粒子数与转化率。",
            "升高温度：平衡向吸热方向（逆反应）移动，氨产率降低但速率加快。",
            "增大压强：平衡向气体分子数减小方向（正反应）移动。",
            "工业合成氨取 400~500 ℃、10~30 MPa 并及时分离氨，兼顾速率与产率。"),
        experimentId = "exp-0098", progress = conversion,
        canvas = {
            Canvas(Modifier.fillMaxSize()) {
                val center = Offset(size.width * 0.34f, size.height * 0.52f)
                simBeaker(center, 190f, 230f, Palette.Teal.copy(alpha = 0.35f), 0.92f)
                simParticles(center, 190f, 230f, (conversion * 30).toInt(), time, Color.Green, "NH₃") { t, p, c, s -> label(this, t, p, c, s) }
                simParticles(Offset(center.x - 34, center.y), 110f, 230f,
                    max(3, ((1 - conversion) * 12).toInt()), time * 0.8f, Color.Blue, "N₂") { t, p, c, s -> label(this, t, p, c, s) }
                simParticles(Offset(center.x + 40, center.y), 110f, 230f,
                    max(6, ((1 - conversion) * 26).toInt()), time * 1.25f, Color.White, "H₂") { t, p, c, s -> label(this, t, p, c, s) }
                val items = listOf(Triple("NH₃", conversion, Color.Green),
                    Triple("N₂", (1 - conversion) * 0.35f, Color.Blue),
                    Triple("H₂", (1 - conversion) * 0.85f, Color.White))
                items.forEachIndexed { i, item ->
                    val x = size.width * 0.66f + i * size.width * 0.11f
                    val h = 40f + item.second * 180f
                    drawRoundRect(item.third.copy(alpha = 0.85f), Offset(x - 20, 272f - h),
                        Size(40f, h), CornerRadius(9f, 9f))
                    label(this, item.first, Offset(x, 292f), Color.White, 12f)
                    label(this, "${(item.second * 100).toInt()}%", Offset(x, 262f - h), Palette.Mint, 11f)
                }
                label(this, "转化率 ${(conversion * 100).toInt()}%", Offset(center.x, 24f), Palette.Amber, 15f)
            }
        },
        controls = {
            ParamSliderRow("温度", temp, 300f..700f, String.format("%.0f ℃", temp)) { temp = it }
            ParamSliderRow("压强", pressure, 1f..60f, String.format("%.0f MPa", pressure)) { pressure = it }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                ReadoutChip("平衡状态", if (conversion > 0.45f) "产氨较有利" else "产氨不利", Modifier.weight(1f))
                ReadoutChip("升温影响", "逆向移动", Modifier.weight(1f))
                ReadoutChip("加压影响", "正向移动", Modifier.weight(1f))
            }
            Text("催化剂只改变速率、不改变平衡位置与转化率——这是高考高频辨析点。",
                color = Palette.Muted, fontSize = 13.sp)
        })
}

// MARK: 3 原电池

@Composable
fun GalvanicSim() {
    var logZn by remember { mutableFloatStateOf(-1f) }
    var logCu by remember { mutableFloatStateOf(-1f) }
    var minutes by remember { mutableFloatStateOf(10f) }
    val emf = 1.10f - 0.059f / 2f * (logZn - logCu)
    val time = rememberAnimTime(true)
    val label = rememberLabelDrawer()
    SimScaffold("原电池（锌铜）", "Zn + Cu²⁺ = Zn²⁺ + Cu · 盐桥 · 能斯特方程",
        listOf("锌片（负极）失电子：Zn − 2e⁻ = Zn²⁺，锌片逐渐溶解。",
            "电子经外电路流向铜片（正极）：Cu²⁺ + 2e⁻ = Cu，铜片增重。",
            "盐桥中 K⁺ 移向正极区、NO₃⁻ 移向负极区，保持电中性。",
            "改变离子浓度，观察电动势按能斯特方程变化。"),
        experimentId = "exp-0028", progress = (minutes / 60f).coerceIn(0f, 1f),
        canvas = {
            Canvas(Modifier.fillMaxSize()) {
                val left = Offset(size.width * 0.27f, size.height * 0.62f)
                val right = Offset(size.width * 0.73f, size.height * 0.62f)
                simBeaker(left, 150f, 170f, Color.Gray.copy(alpha = 0.5f), 0.78f)
                simBeaker(right, 150f, 170f, Color.Blue, 0.78f)
                drawRect(Color.White.copy(alpha = 0.72f), Offset(left.x - 13, 92f), Size(26f, 168f))
                drawRect(Color(0xFFF97316).copy(alpha = 0.9f), Offset(right.x - 13, 92f), Size(26f, 168f + minutes * 0.7f))
                label(this, "Zn 负极", Offset(left.x, 76f), Color.White, 12f)
                label(this, "Cu 正极", Offset(right.x, 76f), Color.White, 12f)
                label(this, "ZnSO₄", Offset(left.x, 296f), Color.White, 11f)
                label(this, "CuSO₄", Offset(right.x, 296f), Color.White, 11f)
                val bridge = Path().apply {
                    moveTo(left.x + 42, 150f)
                    quadraticBezierTo(size.width / 2, 58f, right.x - 42, 150f)
                }
                drawPath(bridge, Color(0xFFF9A8D4).copy(alpha = 0.85f), style = Stroke(13f))
                label(this, "盐桥 KCl", Offset(size.width / 2, 96f), Color.White, 11f)
                val wire = Path().apply {
                    moveTo(left.x, 92f); lineTo(left.x, 42f); lineTo(right.x, 42f); lineTo(right.x, 92f)
                }
                drawPath(wire, Palette.Amber, style = Stroke(3f))
                for (i in 0 until 8) {
                    val ph = frac(time * 0.32f + i / 8f)
                    val x = left.x + ph * (right.x - left.x)
                    drawCircle(Palette.Amber, radius = 7f, center = Offset(x, 42f))
                    label(this, "e⁻", Offset(x, 42f), Color.Black, 8f)
                }
                simParticles(left, 150f, 170f, 14, time, Color.White, "Zn²⁺") { t, p, c, s -> label(this, t, p, c, s) }
                simParticles(right, 150f, 170f, 14, time * 0.9f, Color.Blue, "Cu²⁺") { t, p, c, s -> label(this, t, p, c, s) }
                label(this, "E = ${String.format("%.3f", emf)} V", Offset(size.width / 2, 22f), Palette.Mint, 15f)
            }
        },
        controls = {
            ParamSliderRow("lg c(Zn²⁺)", logZn, -3f..0f, String.format("%.3f mol·L⁻¹", 10f.pow(logZn))) { logZn = it }
            ParamSliderRow("lg c(Cu²⁺)", logCu, -3f..0f, String.format("%.3f mol·L⁻¹", 10f.pow(logCu))) { logCu = it }
            ParamSliderRow("工作时间", minutes, 0f..60f, String.format("%.0f min", minutes)) { minutes = it }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                ReadoutChip("盐桥 K⁺ 方向", "移向正极区", Modifier.weight(1f))
                ReadoutChip("负极", "Zn 溶解", Modifier.weight(1f))
                ReadoutChip("正极", "Cu 析出", Modifier.weight(1f))
            }
        })
}

// MARK: 4 电解池

@Composable
fun ElectrolysisSim() {
    var kind by remember { mutableIntStateOf(0) }
    var voltage by remember { mutableFloatStateOf(6f) }
    var minutes by remember { mutableFloatStateOf(10f) }
    val current = max(voltage - 1.2f, 0f) * 0.45f
    val charge = current * minutes * 60f
    val product = when (kind) {
        0 -> String.format("Cu %.2f g · Cl₂ %.0f mL", charge / 96485f / 2f * 63.5f, charge / 96485f / 2f * 22400f)
        1 -> String.format("H₂ %.0f mL · Cl₂ %.0f mL", charge / 96485f / 2f * 22400f, charge / 96485f / 2f * 22400f)
        else -> String.format("H₂ %.0f mL · O₂ %.0f mL", charge / 96485f / 2f * 22400f, charge / 96485f / 4f * 22400f)
    }
    val time = rememberAnimTime(true)
    val label = rememberLabelDrawer()
    SimScaffold("电解池", "惰性电极电解 · 放电顺序 · 法拉第定律",
        listOf("接通直流电源，阳离子移向阴极、阴离子移向阳极。",
            "阴极得电子（还原），阳极失电子（氧化）——与原电池电极名称别混淆。",
            "按放电顺序判断产物：阳极 S²⁻>I⁻>Br⁻>Cl⁻>OH⁻；阴极 Ag⁺>Cu²⁺>H⁺>Zn²⁺…",
            "由 Q=It 与电子守恒计算析出量（法拉第定律）。"),
        experimentId = when (kind) { 0 -> "exp-0029"; 1 -> "exp-0030"; else -> "exp-0068" }, progress = (minutes / 60f).coerceIn(0f, 1f),
        canvas = {
            Canvas(Modifier.fillMaxSize()) {
                val center = Offset(size.width / 2, size.height * 0.60f)
                val liquid = when (kind) { 0 -> Palette.Teal; 1 -> Color.White.copy(alpha = 0.4f); else -> Color.Blue.copy(alpha = 0.5f) }
                simBeaker(center, 280f, 200f, liquid, 0.82f)
                val lx = center.x - 82; val rx = center.x + 82
                drawRect(Color.White.copy(alpha = 0.35f), Offset(lx - 11, 78f), Size(22f, 196f))
                drawRect(Color.White.copy(alpha = 0.35f), Offset(rx - 11, 78f), Size(22f, 196f))
                if (kind == 0) drawRect(Color(0xFFF97316).copy(alpha = 0.9f), Offset(lx - 15, 170f), Size(30f, 104f))
                label(this, "阴极（−）", Offset(lx, 62f), Color.White, 12f)
                label(this, "阳极（+）", Offset(rx, 62f), Color.White, 12f)
                label(this, if (kind == 0) "Cu²⁺→Cu" else "H⁺→H₂↑", Offset(lx, 296f), Palette.Mint, 12f)
                label(this, if (kind == 2) "OH⁻→O₂↑" else "Cl⁻→Cl₂↑", Offset(rx, 296f), Palette.Amber, 12f)
                val wire = Path().apply {
                    moveTo(lx, 78f); lineTo(lx, 36f); lineTo(rx, 36f); lineTo(rx, 78f)
                }
                drawPath(wire, Palette.Amber, style = Stroke(3f))
                label(this, "直流电源 ${String.format("%.0f", voltage)} V", Offset(center.x, 22f), Palette.Mint, 12f)
                for (i in 0 until 16) {
                    val ph = frac(time * 0.28f + i / 16f)
                    val toLeft = i % 2 == 0
                    val x = if (toLeft) rx - 30 - ph * (rx - lx - 60) else lx + 30 + ph * (rx - lx - 60)
                    val y = 150f + (i % 5) * 26f
                    drawCircle(if (toLeft) Color.Blue.copy(alpha = 0.92f) else Color.Red.copy(alpha = 0.92f),
                        radius = 9f, center = Offset(x, y))
                    label(this, if (toLeft) "+" else "−", Offset(x, y), Color.White, 12f)
                }
                simParticles(Offset(rx, center.y), 60f, 190f, if (kind == 0) 12 else 16, time,
                    if (kind == 2) Color.White else Color.Green) { t, p, c, s -> label(this, t, p, c, s) }
                if (kind != 0) simParticles(Offset(lx, center.y), 60f, 190f, 16, time * 1.1f, Color.White) { t, p, c, s -> label(this, t, p, c, s) }
            }
        },
        controls = {
            SegmentedRow(listOf("CuCl₂ 溶液", "饱和食盐水", "水（加 NaOH）"), kind) { kind = it }
            ParamSliderRow("电压", voltage, 0f..12f, String.format("%.1f V", voltage)) { voltage = it }
            ParamSliderRow("通电时间", minutes, 0f..60f, String.format("%.0f min", minutes)) { minutes = it }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                ReadoutChip("电流（估算）", String.format("%.2f A", current), Modifier.weight(1f))
                ReadoutChip("电荷量 Q", String.format("%.0f C", charge), Modifier.weight(1f))
                ReadoutChip("转移电子", String.format("%.3f mol", charge / 96485f), Modifier.weight(1f))
            }
            Text("产物（标准状况估算）：$product", color = Palette.Teal, fontSize = 14.sp, fontWeight = FontWeight.Bold)
        })
}

// MARK: 5 气体收集

@Composable
fun GasSim() {
    var gas by remember { mutableIntStateOf(0) }
    var rate by remember { mutableFloatStateOf(30f) }
    var seconds by remember { mutableFloatStateOf(40f) }
    val gases = listOf("O₂", "H₂", "CO₂", "Cl₂")
    val volume = min(rate * seconds / 60f * 22.4f, 500f)
    val method = when (gas) {
        0 -> "排水法 / 向上排空气法"; 1 -> "排水法 / 向下排空气法"
        2 -> "向上排空气法（不可排水）"; else -> "向上排空气法 + NaOH 尾气吸收"
    }
    val time = rememberAnimTime(true)
    val label = rememberLabelDrawer()
    SimScaffold("气体收集", "按密度与溶解性选收集方法 · 验满与尾气处理",
        listOf("先查装置气密性，再装药品；固体加热时试管口略向下倾斜。",
            "导管伸入集气瓶底部，排尽空气；排水法待气泡连续均匀再收集。",
            "验满：O₂ 带火星木条、CO₂ 燃着木条、Cl₂ 湿润淀粉碘化钾试纸。",
            "有毒气体（Cl₂、SO₂、H₂S）必须尾气吸收，防倒吸。"),
        experimentId = when (gas) { 0 -> "exp-0058"; 1 -> "exp-0060"; 2 -> "exp-0059"; else -> "exp-0006" }, progress = (volume / 500f).coerceIn(0f, 1f),
        canvas = {
            Canvas(Modifier.fillMaxSize()) {
                val gen = Offset(size.width * 0.26f, size.height * 0.62f)
                simBeaker(gen, 150f, 175f, Palette.Teal.copy(alpha = 0.55f), 0.72f)
                simParticles(gen, 150f, 175f, (rate / 2.2f).toInt(), time, Color.White) { t, p, c, s -> label(this, t, p, c, s) }
                label(this, "发生装置", Offset(gen.x, 300f), Color.White, 11f)
                val tube = Path().apply {
                    moveTo(gen.x, gen.y - 92)
                    quadraticBezierTo(size.width * 0.50f, 52f, size.width * 0.70f, 128f)
                }
                drawPath(tube, Color.White.copy(alpha = 0.75f), style = Stroke(7f))
                drawPath(tube, Palette.Teal.copy(alpha = 0.55f), style = Stroke(3f))
                for (i in 0 until 8) {
                    val ph = frac(time * rate / 90f + i / 8f)
                    val x = gen.x + ph * (size.width * 0.70f - gen.x)
                    val y = (gen.y - 92) + (128f - (gen.y - 92)) * ph - sin(ph * PI.toFloat()) * 42f
                    drawCircle(if (gas == 3) Color.Green else Palette.Mint, radius = 5f, center = Offset(x, y))
                }
                val jar = Offset(size.width * 0.74f, size.height * 0.62f)
                val gasColor = if (gas == 3) Color.Green.copy(alpha = 0.75f) else Palette.Teal.copy(alpha = 0.45f)
                simBeaker(jar, 150f, 195f, gasColor, max(volume / 500f, 0.04f))
                label(this, "${gases[gas]} ${volume.toInt()} mL", Offset(jar.x, jar.y - 118), Palette.Amber, 14f)
                label(this, method, Offset(jar.x, 300f), Color.White, 11f)
                if (volume >= 495f) label(this, "已集满 ✓", jar, Color.White, 17f)
            }
        },
        controls = {
            SegmentedRow(gases, gas) { gas = it }
            ParamSliderRow("产气速率", rate, 2f..80f, String.format("%.0f mmol·min⁻¹", rate)) { rate = it }
            ParamSliderRow("收集时间", seconds, 0f..120f, String.format("%.0f s", seconds)) { seconds = it }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                ReadoutChip("验满方法", when (gas) { 0 -> "带火星木条"; 1 -> "点燃爆鸣"; 2 -> "燃着木条"; else -> "淀粉KI试纸" }, Modifier.weight(1f))
                ReadoutChip("收集方法", if (gas == 1) "向下排空气" else "向上排空气", Modifier.weight(1f))
                ReadoutChip("状态", if (volume >= 495f) "已满" else "收集中", Modifier.weight(1f))
            }
            Text(method, color = Palette.Teal, fontSize = 14.sp, fontWeight = FontWeight.Bold)
        })
}

// MARK: 6 焰色

@Composable
fun FlameSim() {
    var element by remember { mutableIntStateOf(0) }
    var intensity by remember { mutableFloatStateOf(0.8f) }
    var cobalt by remember { mutableStateOf(false) }
    val data = listOf(
        arrayOf("钠 Na", "0xFACC15", "黄色", "589 nm"), arrayOf("钾 K", "0xC084FC", "紫色", "766 nm"),
        arrayOf("钙 Ca", "0xF97316", "砖红色", "622 nm"), arrayOf("铜 Cu", "0x22C55E", "绿色", "510 nm"),
        arrayOf("钡 Ba", "0xA3E635", "黄绿色", "553 nm"), arrayOf("锶 Sr", "0xEF4444", "洋红色", "606 nm")
    )
    fun hexOf(i: Int) = data[i][1].removePrefix("0x").toInt(16)
    val time = rememberAnimTime(true)
    val label = rememberLabelDrawer()
    SimScaffold("焰色试验", "金属元素特征焰色 · 钾的紫色须透过蓝色钴玻璃",
        listOf("铂丝（或铁丝）蘸稀盐酸在火焰上灼烧至无色。",
            "蘸取待测盐溶液，在酒精灯外焰灼烧，观察火焰颜色。",
            "检验钾元素时透过蓝色钴玻璃滤去钠的黄光干扰。",
            "每次检验后用稀盐酸洗净铂丝再灼烧。"),
        experimentId = "exp-0005", progress = intensity,
        canvas = {
            Canvas(Modifier.fillMaxSize()) {
                val cx = size.width / 2
                drawRoundRect(Color.Blue.copy(alpha = 0.55f), Offset(cx - 52, 252f), Size(104f, 52f), CornerRadius(18f, 18f))
                drawRoundRect(Color.White.copy(alpha = 0.7f), Offset(cx - 52, 252f), Size(104f, 52f), CornerRadius(18f, 18f), style = Stroke(2f))
                val flick = 1f + 0.10f * sin(time * 10f) + 0.05f * sin(time * 23f)
                val flameHex = if (element == 1 && !cobalt) 0xFACC15 else hexOf(element)
                for ((w, h, alpha) in listOf(Triple(118f, 205f, 0.55f), Triple(76f, 150f, 0.8f), Triple(38f, 88f, 0.95f))) {
                    val flame = Path().apply {
                        moveTo(cx - w / 2, 254f)
                        quadraticBezierTo(cx - w / 2, 254f - h * 0.55f,
                            cx + sin(time * 3f) * 7f, 254f - h * flick * (0.55f + intensity * 0.6f))
                        quadraticBezierTo(cx + w / 2, 254f - h * 0.55f, cx + w / 2, 254f)
                        close()
                    }
                    drawPath(flame, hexColor(flameHex, alpha * (0.45f + intensity * 0.55f)))
                }
                drawLine(Color.White.copy(alpha = 0.85f), Offset(cx + 118, 118f), Offset(cx + 14, 196f), strokeWidth = 3.4f)
                drawCircle(hexColor(hexOf(element)), radius = 8f, center = Offset(cx + 14, 198f))
                if (cobalt) {
                    drawRoundRect(Color.Blue.copy(alpha = 0.5f), Offset(26f, 44f), Size(118f, 150f), CornerRadius(16f, 16f))
                    drawRoundRect(Color.Blue.copy(alpha = 0.9f), Offset(26f, 44f), Size(118f, 150f), CornerRadius(16f, 16f), style = Stroke(2.4f))
                    label(this, "蓝色钴玻璃", Offset(85f, 214f), Color.White, 11f)
                }
                label(this, "${data[element][0]} · ${data[element][2]}", Offset(cx, 26f), hexColor(hexOf(element)), 17f)
                if (element == 1 && !cobalt) label(this, "钠黄光干扰：请打开钴玻璃", Offset(cx, 50f), Palette.Amber, 12f)
            }
        },
        controls = {
            Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                data.forEachIndexed { i, d ->
                    val sel = i == element
                    Box(Modifier.clip(CircleShape)
                        .background(if (sel) hexColor(hexOf(i)) else Palette.Surface2)
                        .clickable { element = i }.padding(horizontal = 14.dp, vertical = 12.dp)) {
                        Text(d[0], color = if (sel) Color.White else Palette.TextMain,
                            fontSize = 14.sp, fontWeight = FontWeight.Bold)
                    }
                }
            }
            ParamSliderRow("火焰强度", intensity, 0.15f..1f, "${(intensity * 100).toInt()}%") { intensity = it }
            SimSwitchRow("透过蓝色钴玻璃观察", cobalt) { cobalt = it }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                ReadoutChip("元素", data[element][0], Modifier.weight(1f))
                ReadoutChip("特征波长", data[element][3], Modifier.weight(1f))
                ReadoutChip("观察方式", if (cobalt) "钴玻璃" else "直接观察", Modifier.weight(1f))
            }
        })
}

// MARK: 7 速率

@Composable
fun RateSim() {
    var temp by remember { mutableFloatStateOf(25f) }
    var conc by remember { mutableFloatStateOf(1f) }
    var catalyst by remember { mutableStateOf(false) }
    val k = 2f.pow((temp - 25f) / 10f) * conc * (if (catalyst) 3.2f else 1f) * 0.018f
    fun volume(t: Float) = 500f * (1f - exp(-k * t))
    val time = rememberAnimTime(true)
    val label = rememberLabelDrawer()
    SimScaffold("反应速率", "Zn + H₂SO₄ 产气曲线 · 温度/浓度/催化剂",
        listOf("相同锌粒分别加入不同浓度硫酸，记录气体体积随时间变化。",
            "曲线斜率即瞬时速率；温度每升高 10 ℃，速率约增大 2~4 倍。",
            "增大浓度、增大接触面积、使用催化剂均加快反应。",
            "注意：改变浓度不改变最终产气总量（锌量相同时）。"),
        experimentId = "exp-0022", progress = (volume(60f) / 500f).coerceIn(0f, 1f),
        canvas = {
            Canvas(Modifier.fillMaxSize()) {
                val flask = Offset(size.width * 0.24f, size.height * 0.60f)
                simBeaker(flask, 150f, 185f, Palette.Teal.copy(alpha = 0.55f), 0.74f)
                simParticles(flask, 150f, 185f, min((k * 900).toInt() + 4, 42), time, Color.White) { t, p, c, s -> label(this, t, p, c, s) }
                label(this, "Zn + H₂SO₄", Offset(flask.x, 302f), Color.White, 11f)
                val ox = size.width * 0.47f; val oy = 34f; val cw = size.width * 0.46f; val ch = 232f
                drawLine(Color.White.copy(alpha = 0.65f), Offset(ox, oy), Offset(ox, oy + ch), strokeWidth = 1.6f)
                drawLine(Color.White.copy(alpha = 0.65f), Offset(ox, oy + ch), Offset(ox + cw, oy + ch), strokeWidth = 1.6f)
                val curve = Path()
                for (i in 0..100) {
                    val tt = i / 100f * 180f
                    val x = ox + tt / 180f * cw
                    val y = oy + ch - volume(tt) / 520f * ch
                    if (i == 0) curve.moveTo(x, y) else curve.lineTo(x, y)
                }
                drawPath(curve, Palette.Mint, style = Stroke(3f))
                val t0 = 30f
                val slope = 500f * k * exp(-k * t0)
                val px = ox + t0 / 180f * cw; val py = oy + ch - volume(t0) / 520f * ch
                val dy = slope * 34f / 180f * cw / (520f / ch) * 0.14f
                drawLine(Palette.Amber, Offset(px - 34, py + dy), Offset(px + 34, py - dy),
                    strokeWidth = 2f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(6f, 4f)))
                drawCircle(Palette.Amber, radius = 5f, center = Offset(px, py))
                label(this, "切线斜率=瞬时速率", Offset(ox + cw * 0.62f, 52f), Palette.Amber, 11f)
                label(this, "V(H₂)/mL", Offset(ox + 30, 20f), Color.White, 11f)
                label(this, "t/s →", Offset(ox + cw / 2, oy + ch + 22), Color.White, 11f)
            }
        },
        controls = {
            ParamSliderRow("温度", temp, 5f..80f, String.format("%.0f ℃", temp)) { temp = it }
            ParamSliderRow("硫酸浓度", conc, 0.2f..3f, String.format("%.1f mol·L⁻¹", conc)) { conc = it }
            SimSwitchRow("加入催化剂（CuSO₄ 溶液）", catalyst) { catalyst = it }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                ReadoutChip("初始速率", String.format("%.1f mL·s⁻¹", 500f * k), Modifier.weight(1f))
                ReadoutChip("60 s 产气", "${volume(60f).toInt()} mL", Modifier.weight(1f))
                ReadoutChip("相对速率", String.format("%.1f×", k / 0.018f), Modifier.weight(1f))
            }
        })
}

// MARK: 8 胶体

@Composable
fun ColloidSim() {
    var particleSize by remember { mutableFloatStateOf(40f) }
    var electrolyte by remember { mutableFloatStateOf(0f) }
    var laser by remember { mutableStateOf(true) }
    val beam = if (!laser) 0f else {
        val sizeFactor = when { particleSize < 1f -> 0.05f; particleSize > 100f -> 0.25f; else -> min(particleSize / 60f, 1f) }
        sizeFactor * max(1f - electrolyte / 12f, 0.05f)
    }
    val systemType = when {
        particleSize < 1f -> "溶液（<1 nm）"
        particleSize <= 100f -> "胶体（1~100 nm）"
        else -> "浊液（>100 nm）"
    }
    val time = rememberAnimTime(true)
    val label = rememberLabelDrawer()
    SimScaffold("胶体与丁达尔效应", "Fe(OH)₃ 胶体 · 激光光路 · 电解质聚沉",
        listOf("向沸水中逐滴加入饱和 FeCl₃ 溶液，继续煮沸至红褐色，制得 Fe(OH)₃ 胶体。",
            "激光笔照射：胶体出现光亮通路（丁达尔效应），溶液无此现象。",
            "加入电解质中和胶粒电荷，胶体聚沉产生沉淀。",
            "胶粒带电可电泳；渗析可提纯胶体（半透膜）。"),
        experimentId = "exp-0066", progress = (electrolyte / 12f).coerceIn(0.08f, 1f),
        canvas = {
            Canvas(Modifier.fillMaxSize()) {
                val center = Offset(size.width * 0.56f, size.height * 0.56f)
                simBeaker(center, 215f, 225f, Color(0xFF92400E).copy(alpha = 0.75f), 0.86f)
                label(this, "Fe(OH)₃ 胶体", Offset(center.x, 302f), Color.White, 12f)
                drawRoundRect(Color.White.copy(alpha = 0.25f), Offset(18f, center.y - 13), Size(74f, 26f), CornerRadius(9f, 9f))
                label(this, "激光", Offset(55f, center.y), Color.White, 11f)
                if (laser) {
                    drawLine(Color.Red.copy(alpha = 0.22f + beam * 0.4f),
                        Offset(92f, center.y), Offset(center.x + 150, center.y - 6), strokeWidth = 15f)
                    drawLine(Color.Red.copy(alpha = 0.35f + beam * 0.65f),
                        Offset(92f, center.y), Offset(center.x + 150, center.y - 6), strokeWidth = 3.2f)
                }
                val settle = min(electrolyte / 10f, 1f)
                for (i in 0 until 30) {
                    val r1 = frac(sin(i * 127.1f) * 43758.5f)
                    val r2 = frac(sin(i * 311.7f) * 12543.2f)
                    val x = center.x + (r1 - 0.5f) * 175f + sin(time * 1.7f + i * 2.1f) * (5f - settle * 4f)
                    val y0 = center.y - 82f + r2 * 160f + cos(time * 1.3f + i) * 4f
                    val y = y0 + settle * (center.y + 92f - y0) * 0.82f
                    val r = 2.5f + min(particleSize, 120f) / 22f + settle * 3f
                    drawCircle(Color(0xFFF97316).copy(alpha = 0.92f), radius = r, center = Offset(x, y))
                }
                label(this, systemType, Offset(center.x, 26f), Palette.Amber, 15f)
                label(this, if (beam > 0.35f) "丁达尔效应明显 ✓" else "光路不明显",
                    Offset(center.x, 50f), Palette.Mint, 12f)
            }
        },
        controls = {
            ParamSliderRow("分散质粒径", particleSize, 0.2f..180f, String.format("%.0f nm", particleSize)) { particleSize = it }
            ParamSliderRow("电解质加入量", electrolyte, 0f..12f, String.format("%.1f mL", electrolyte)) { electrolyte = it }
            SimSwitchRow("激光笔照射", laser) { laser = it }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                ReadoutChip("聚沉判断", if (electrolyte > 7f) "电解质过量" else "未聚沉", Modifier.weight(1f))
                ReadoutChip("光路亮度", "${(beam * 100).toInt()}%", Modifier.weight(1f))
                ReadoutChip("状态", if (electrolyte > 7f) "已聚沉" else "稳定胶体", Modifier.weight(1f))
            }
        })
}
