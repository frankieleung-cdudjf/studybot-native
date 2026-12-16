package com.tifen.review.ui.screens

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import android.content.pm.ActivityInfo
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.DisposableEffect
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.compose.ui.window.DialogWindowProvider
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat

import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Card
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshots.SnapshotStateMap
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.tifen.review.data.DemoModel
import com.tifen.review.data.DemoParam
import com.tifen.review.data.Repo
import com.tifen.review.ui.EmptyHint
import com.tifen.review.ui.Latex
import com.tifen.review.ui.LatexText
import com.tifen.review.ui.ScreenTitle
import com.tifen.review.ui.SectionTitle
import com.tifen.review.ui.glassCardBorder
import com.tifen.review.ui.glassCardColors
import kotlinx.coroutines.delay
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.math.round
import kotlin.math.tan

// =====================================================================
// 表达式求值器：支持 + - * / ^、sin/cos/tan/ln/log/sqrt/exp/abs、变量 x 与参数 a/b/c/d
// =====================================================================
object ExprEval {
    fun eval(expr: String, x: Double, params: Map<String, Double>): Double? {
        return try {
            Parser(expr, x, params).parseExpr().also { /* 完整解析由 parseExpr 保证 */ }
        } catch (e: Exception) {
            null
        }
    }

    private class Parser(val s: String, val x: Double, val params: Map<String, Double>) {
        var pos = 0
        fun parseExpr(): Double {
            var v = parseTerm()
            while (true) {
                skip()
                when {
                    pos < s.length && s[pos] == '+' -> { pos++; v += parseTerm() }
                    pos < s.length && s[pos] == '-' -> { pos++; v -= parseTerm() }
                    else -> return v
                }
            }
        }
        fun parseTerm(): Double {
            var v = parseFactor()
            while (true) {
                skip()
                when {
                    pos < s.length && s[pos] == '*' -> { pos++; v *= parseFactor() }
                    pos < s.length && s[pos] == '/' -> { pos++; v /= parseFactor() }
                    else -> return v
                }
            }
        }
        fun parseFactor(): Double {
            var base = parseUnary()
            skip()
            if (pos < s.length && s[pos] == '^') {
                pos++
                val e = parseFactor()
                base = base.pow(e)
            }
            return base
        }
        fun parseUnary(): Double {
            skip()
            if (pos < s.length && s[pos] == '-') { pos++; return -parseUnary() }
            if (pos < s.length && s[pos] == '+') { pos++; return parseUnary() }
            return parsePrimary()
        }
        fun parsePrimary(): Double {
            skip()
            if (pos < s.length && s[pos] == '(') {
                pos++
                val v = parseExpr()
                skip()
                if (pos < s.length && s[pos] == ')') pos++
                return v
            }
            if (pos < s.length && (s[pos].isDigit() || s[pos] == '.')) {
                val start = pos
                while (pos < s.length && (s[pos].isDigit() || s[pos] == '.')) pos++
                return s.substring(start, pos).toDouble()
            }
            if (pos < s.length && s[pos].isLetter()) {
                val start = pos
                while (pos < s.length && s[pos].isLetter()) pos++
                val name = s.substring(start, pos)
                skip()
                if (pos < s.length && s[pos] == '(') {
                    pos++
                    val arg = parseExpr()
                    skip()
                    if (pos < s.length && s[pos] == ')') pos++
                    return when (name) {
                        "sin" -> sin(arg)
                        "cos" -> cos(arg)
                        "tan" -> tan(arg)
                        "ln", "log" -> ln(arg)
                        "sqrt" -> sqrt(arg)
                        "exp" -> exp(arg)
                        "abs" -> abs(arg)
                        else -> throw IllegalArgumentException("未知函数 $name")
                    }
                }
                return when (name) {
                    "x" -> x
                    "pi" -> PI
                    "e" -> Math.E
                    else -> params[name] ?: throw IllegalArgumentException("未知变量 $name")
                }
            }
            throw IllegalArgumentException("无法解析 @ $pos")
        }
        fun skip() { while (pos < s.length && s[pos].isWhitespace()) pos++ }
    }
}

// =====================================================================
// 内置仿真（数据包里没有的必做模型，在代码内建，不伪造进共享数据）
// =====================================================================
private fun builtinDemos(): List<DemoModel> = listOf(
    DemoModel(
        id = "builtin-projectile", kind = "builtin", subject = "physics", grade = "高一",
        name = "平抛运动", kw = "平抛 抛体运动 射程",
        desc = "平台水平抛出：水平匀速 + 竖直自由落体，轨迹、频闪点、速度矢量与实时读数",
        formula = "x=v₀t，y=h-½gt²，射程=v₀√(2h/g)",
        point = "考点：平抛运动（必修二·抛体运动）",
        params = listOf(
            DemoParam("v0", "初速度 v₀ (m/s)", 1.0, 20.0, 1.0, 10.0),
            DemoParam("h", "抛出高度 h (m)", 1.0, 20.0, 1.0, 10.0),
            DemoParam("g", "重力加速度 g", 1.0, 20.0, 0.5, 10.0)
        ),
        aliases = listOf("builtin-projectile", "平抛", "平抛运动", "抛体运动")
    )
)

// =====================================================================
// 列表页：学科/年级筛选 + 搜索，点一行在该行下方内联展开
// =====================================================================

/** 模型名展示：去掉数据里的内部后缀（如「（真 3D）」），只给用户看名称本身。 */
private fun demoDisplayName(name: String): String =
    name.replace("（真 3D）", "").replace("（内置仿真）", "").trim()

/**
 * 演示页统一滑杆（全类修复）：Material3 默认 thumb 是竖长条、steps 会在轨道上
 * 露出一排圆点，真机上像错位。此处固定为圆形 thumb 对齐细轨道、无圆点；
 * 步进在回调里吸附，数值精度不变。全部参数滑杆与进程滑杆共用本组件。
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun DemoSlider(
    value: Float,
    valueRange: ClosedFloatingPointRange<Float>,
    step: Float = 0f,
    onValueChange: (Float) -> Unit
) {
    val primary = MaterialTheme.colorScheme.primary
    val inactive = MaterialTheme.colorScheme.surfaceVariant
    val thumbBorder = MaterialTheme.colorScheme.surface
    Slider(
        value = value.coerceIn(valueRange.start, valueRange.endInclusive),
        onValueChange = { raw ->
            val snapped = if (step > 0f) {
                valueRange.start + round((raw - valueRange.start) / step) * step
            } else raw
            onValueChange(snapped.coerceIn(valueRange.start, valueRange.endInclusive))
        },
        valueRange = valueRange,
        steps = 0,
        modifier = Modifier.fillMaxWidth().height(48.dp),
        thumb = {
            Box(
                Modifier.size(24.dp).shadow(3.dp, CircleShape)
                    .clip(CircleShape).background(primary)
                    .border(3.dp, thumbBorder, CircleShape)
            )
        },
        track = { state ->
            val span = (state.valueRange.endInclusive - state.valueRange.start)
                .takeIf { it > 0f } ?: 1f
            val fraction = ((state.value - state.valueRange.start) / span)
                .coerceIn(0f, 1f)
            Box(
                Modifier.fillMaxWidth().height(6.dp)
                    .clip(RoundedCornerShape(3.dp)).background(inactive)
            ) {
                Box(
                    Modifier.fillMaxWidth(fraction).fillMaxHeight()
                        .clip(RoundedCornerShape(3.dp)).background(primary)
                )
            }
        }
    )
}

@Composable
fun DemoScreen() {
    var query by remember { mutableStateOf("") }
    var subjectFilter by remember { mutableStateOf("全部") }
    var expandedId by remember { mutableStateOf<String?>(null) }
    var expandedTabId by remember { mutableStateOf<String?>(null) }
    val all = remember { Repo.demos + builtinDemos() }
    // B8 别名搜索：旧名/id 精确命中宿主页签优先排序，展开直达页签
    fun matchedTab(m: DemoModel, q: String): com.tifen.review.data.DemoTab? {
        if (q.isBlank()) return null
        return m.data.tabs.firstOrNull { q in it.aliases }
            ?: m.data.tabs.firstOrNull { t -> t.aliases.any { it.contains(q) } }
    }
    fun matchScore(m: DemoModel, q: String): Int? = when {
        m.name == q || m.id == q -> 0
        m.data.tabs.any { q in it.aliases } -> 1
        q in m.aliases -> 2
        matchedTab(m, q) != null -> 3
        m.aliases.any { it.contains(q) } || m.id.contains(q) -> 4
        m.name.contains(q) -> 5
        m.kw.contains(q) || m.desc.contains(q) -> 6
        else -> null
    }
    val filtered = remember(query, subjectFilter) {
        val q = query.trim()
        val base = all.filter { subjectFilter == "全部" || it.subject == subjectFilter }
        if (q.isBlank()) base
        else base.mapNotNull { m -> matchScore(m, q)?.let { m to it } }
            .sortedBy { it.second }.map { it.first }
    }
    Column(Modifier.fillMaxSize()) {
        ScreenTitle("图形演示")
        Text(
            "共 ${Repo.demos.size + 1} 个模型。点任意一行展开演示，拖动滑杆实时调参数。",
            style = MaterialTheme.typography.bodySmall,
            modifier = Modifier.padding(horizontal = 16.dp)
        )
        OutlinedTextField(
            value = query,
            onValueChange = { query = it },
            label = { Text("搜模型，如 正弦 / 原电池 / DNA") },
            singleLine = true,
            modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp)
        )
        Row(
            Modifier.fillMaxWidth().horizontalScroll(rememberScrollState())
                .padding(horizontal = 20.dp, vertical = 8.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            listOf("全部" to "全部", "physics" to "物理", "math" to "数学", "chem" to "化学", "bio" to "生物", "geo" to "地理").forEach { (code, label) ->
                val selected = subjectFilter == code
                Button(
                    onClick = { subjectFilter = code },
                    modifier = Modifier.height(44.dp),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = if (selected) MaterialTheme.colorScheme.primary
                                         else MaterialTheme.colorScheme.surfaceVariant,
                        contentColor = if (selected) MaterialTheme.colorScheme.onPrimary
                                       else MaterialTheme.colorScheme.onSurfaceVariant
                    )
                ) { Text(label) }
            }
        }
        LazyColumn(
            Modifier.weight(1f),
            contentPadding = androidx.compose.foundation.layout.PaddingValues(top = 4.dp, bottom = 8.dp)
        ) {
            item { SectionTitle("模型（${filtered.size} 个）") }
            if (filtered.isEmpty()) item { EmptyHint("没有匹配的模型，换个关键词试试。") }
            items(filtered, key = { it.id }) { model ->
                Card(
                    Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 6.dp),
                    colors = glassCardColors(),
                    border = glassCardBorder()
                ) {
                    Column(Modifier.padding(12.dp)) {
                        // 只有标题区可点展开/收起；展开区内的滑杆、按钮不再误触发收起
                        Column(
                            Modifier.fillMaxWidth().clickable {
                                if (expandedId == model.id) {
                                    expandedId = null; expandedTabId = null
                                } else {
                                    expandedId = model.id
                                    expandedTabId = matchedTab(model, query.trim())?.tabId
                                }
                            }
                        ) {
                            Text(demoDisplayName(model.name), style = MaterialTheme.typography.titleMedium)
                            Text("${subjectName(model.subject)} · ${model.grade} · ${model.desc}", style = MaterialTheme.typography.bodySmall)
                            matchedTab(model, query.trim())?.let { tab ->
                                Text("「${query.trim()}」→ ${demoDisplayName(model.name)} · ${tab.label}",
                                     style = MaterialTheme.typography.bodySmall,
                                     color = MaterialTheme.colorScheme.primary)
                            }
                        }
                        if (expandedId == model.id) {
                            Spacer(Modifier.height(8.dp))
                            DemoDetail(model, expandedTabId)
                        }
                    }
                }
            }
            item { Spacer(Modifier.height(24.dp)) }
        }
    }
}

// =====================================================================
// 详情：参数滑杆 + 动态画布（按 kind 分发）
// =====================================================================
@Composable
private fun DemoDetail(model: DemoModel, initialTabId: String? = null) {
    val params = remember(model.id) { mutableStateMapOf<String, Double>() }
    var activeTabId by remember(model.id) { mutableStateOf<String?>(null) }
    if (params.isEmpty()) {
        model.params.forEach { params[it.k] = it.def }
        // B8 深链页签：打开即预置参数并高亮
        model.data.tabs.firstOrNull { it.tabId == initialTabId }?.let { tab ->
            tab.presetParams.forEach { (k, v) -> params[k] = v }
            activeTabId = tab.tabId
        }
    }
    // v9.2 通用交互：播放/暂停 + 进程滑杆（与参数滑杆并列，每个模型 ≥2 个控件）
    var playing by remember(model.id) { mutableStateOf(false) }
    var progress by remember(model.id) {
        mutableStateOf(((model.params.firstOrNull { it.k == "prog" }?.def ?: 50.0) / 100.0).toFloat())
    }
    // v9.4 Lane D 真 3D 显示控制（坐标系/字母/数值/纯模型）与视角重置计数
    var displayFlags by remember(model.id) { mutableStateOf(True3DDisplayFlags()) }
    var cameraResetNonce by remember(model.id) { mutableStateOf(0) }
    // 3D 全屏横屏：全屏只有模型视角 + 右侧菜单栏参数调整；进入锁横屏，
    // 退出（按钮/返回键）恢复进入前的方向。参数/进度/显示开关与内联
    // 详情共用同一份状态，全屏调参退出后保留。
    var fullscreen by remember(model.id) { mutableStateOf(false) }
    var fullscreenMenuVisible by remember(model.id) { mutableStateOf(true) }
    val demoContext = LocalContext.current
    val demoActivity = remember(demoContext) {
        var ctx: Context? = demoContext
        while (ctx is ContextWrapper && ctx !is Activity) ctx = ctx.baseContext
        ctx as? Activity
    }
    DisposableEffect(fullscreen, demoActivity) {
        val activity = demoActivity
        if (fullscreen && activity != null) {
            val previousOrientation = activity.requestedOrientation
            activity.requestedOrientation =
                ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
            onDispose { activity.requestedOrientation = previousOrientation }
        } else {
            onDispose { }
        }
    }
    BackHandler(enabled = fullscreen) { fullscreen = false }
    val intensity = remember(params) {
        val p = model.params.firstOrNull()
        if (p == null || p.max <= p.min) 0.5f
        else (((params[p.k] ?: p.def) - p.min) / (p.max - p.min)).toFloat().coerceIn(0f, 1f)
    }
    Column {
        // v9.1：模型公式统一走 LatexText（纯文本原样通过，含 LaTeX 记号时转排版）
        LatexText(model.formula, style = MaterialTheme.typography.bodyMedium)
        LatexText(model.point, style = MaterialTheme.typography.bodySmall)
        Spacer(Modifier.height(8.dp))
        // B0 统一外壳（INVENTORY §1.1，与 iOS 同构）：真 3D 视口（左/上）+
        // 参数面板（宽屏右侧 300dp / 窄屏底部：模型名·考点 / 参数滑杆 / 实时读数 /
        // 步骤页签 / 播放坞），拖参数时模型始终可见。非真 3D 保持原布局。
        @Composable
        fun ParamSliders() {
            model.params.forEach { p ->
                val v = params[p.k] ?: p.def
                Row(
                    Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    LatexText(p.label, style = MaterialTheme.typography.bodyMedium)
                    Text(formatNum(v), style = MaterialTheme.typography.bodyMedium,
                         color = MaterialTheme.colorScheme.primary)
                }
                DemoSlider(
                    value = v.toFloat(),
                    valueRange = p.min.toFloat()..p.max.toFloat(),
                    step = p.step.toFloat()
                ) {
                    params[p.k] = it.toDouble()
                    if (p.k == "prog") progress = (it / 100f).coerceIn(0f, 1f)
                }
            }
        }
        @Composable
        fun PlaybackDock() {
            Column {
                Row(
                    Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Button(onClick = {
                            if (!playing && progress >= 0.999f) progress = 0f
                            playing = !playing
                        }, modifier = Modifier.height(44.dp)) {
                        Text(if (playing) "⏸ 暂停" else "▶ 播放")
                    }
                    Text("进程 ${(progress * 100f).toInt()}%",
                         style = MaterialTheme.typography.bodyMedium,
                         color = MaterialTheme.colorScheme.primary)
                }
                DemoSlider(value = progress, valueRange = 0f..1f) {
                    progress = it
                    if (model.params.any { pp -> pp.k == "prog" }) {
                        params["prog"] = (progress * 100f).toDouble()
                    }
                }
            }
        }
        @Composable
        fun StepTabs() {
            val steps = model.data.steps
            if (steps.isEmpty() || model.data.scene == "groove3d") return
            val cur = (progress * steps.size.toFloat()).toInt().coerceIn(0, steps.size - 1)
            Text("步骤", style = MaterialTheme.typography.titleSmall)
            Row(
                modifier = Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                steps.indices.forEach { idx ->
                    Button(
                        onClick = {
                            playing = false
                            progress = (idx + 0.5f) / steps.size
                            if (model.params.any { it.k == "prog" }) {
                                params["prog"] = (progress * 100f).toDouble()
                            }
                        },
                        modifier = Modifier.height(44.dp),
                        colors = androidx.compose.material3.ButtonDefaults.buttonColors(
                            containerColor = if (idx == cur) MaterialTheme.colorScheme.tertiary
                                             else MaterialTheme.colorScheme.surfaceVariant,
                            contentColor = if (idx == cur) MaterialTheme.colorScheme.onTertiary
                                           else MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    ) { Text("步骤${idx + 1}", style = MaterialTheme.typography.bodySmall) }
                }
            }
            LatexText(steps[cur], style = MaterialTheme.typography.bodyMedium)
        }
        @Composable
        fun HostTabs() {
            val tabs = model.data.tabs
            if (tabs.isEmpty()) return
            Text("页签", style = MaterialTheme.typography.titleSmall)
            Row(
                modifier = Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                tabs.forEach { tab ->
                    Button(
                        onClick = {
                            activeTabId = tab.tabId
                            tab.presetParams.forEach { (k, v) -> params[k] = v }
                        },
                        modifier = Modifier.height(44.dp),
                        colors = androidx.compose.material3.ButtonDefaults.buttonColors(
                            containerColor = if (tab.tabId == activeTabId)
                                MaterialTheme.colorScheme.primary
                                else MaterialTheme.colorScheme.surfaceVariant,
                            contentColor = if (tab.tabId == activeTabId)
                                MaterialTheme.colorScheme.onPrimary
                                else MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    ) { Text(tab.label, style = MaterialTheme.typography.bodySmall) }
                }
            }
            tabs.firstOrNull { it.tabId == activeTabId }?.let { tab ->
                tab.readouts.forEach {
                    LatexText(it, style = MaterialTheme.typography.bodySmall)
                }
                tab.steps.forEach {
                    LatexText(it, style = MaterialTheme.typography.bodySmall)
                }
            }
        }
        @Composable
        fun SceneColumn(modifier: Modifier = Modifier) {
            Column(modifier) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Button(
                        onClick = { fullscreen = true },
                        modifier = Modifier.height(44.dp)
                    ) { Text("⛶ 全屏") }
                    Text(
                        "全屏后可在菜单里调参",
                        style = MaterialTheme.typography.bodySmall,
                        modifier = Modifier.weight(1f).padding(start = 12.dp, top = 12.dp)
                    )
                }
                True3DDisplayBar(
                    flags = displayFlags,
                    onFlagsChange = { displayFlags = it },
                    onResetCamera = { cameraResetNonce++ }
                )
                True3DView(model, params, progress, playing, flags = displayFlags,
                           resetNonce = cameraResetNonce, showReadout = false)
            }
        }
        @Composable
        fun ControlPanel(modifier: Modifier = Modifier) {
            Card(
                modifier = modifier,
                colors = glassCardColors(),
                border = glassCardBorder()
            ) {
                Column(Modifier.padding(12.dp)) {
                    Text(demoDisplayName(model.name), style = MaterialTheme.typography.titleMedium)
                    if (model.point.isNotBlank()) {
                        LatexText(model.point, style = MaterialTheme.typography.bodySmall)
                    }
                    HostTabs()
                    ParamSliders()
                    HorizontalDivider(Modifier.padding(vertical = 6.dp))
                    Text("实时读数", style = MaterialTheme.typography.titleSmall)
                    True3DReadout(model = model, params = params.toMap(),
                                  progress = progress, flags = displayFlags)
                    if (model.data.scene == "groove3d") {
                        GrooveStageControls(
                            model, params, progress,
                            onProgress = { progress = it }, onPlaying = { playing = it }
                        )
                    } else {
                        StepTabs()
                    }
                    HorizontalDivider(Modifier.padding(vertical = 6.dp))
                    PlaybackDock()
                }
            }
        }
        if (model.engine == "scenekit") {
            if (fullscreen) {
                // 全屏期间内联视口卸载，避免两个 GLSurfaceView 同时渲染同一模型
                Box(
                    Modifier.fillMaxWidth().height(320.dp),
                    contentAlignment = androidx.compose.ui.Alignment.Center
                ) {
                    Text("已进入全屏，退出后回到这里。", style = MaterialTheme.typography.bodyMedium)
                }
                Dialog(
                    onDismissRequest = { fullscreen = false },
                    properties = DialogProperties(
                        usePlatformDefaultWidth = false,
                        decorFitsSystemWindows = false
                    )
                ) {
                    val dialogView = LocalView.current
                    DisposableEffect(dialogView) {
                        val window =
                            (dialogView.parent as? DialogWindowProvider)?.window
                        if (window != null) {
                            // 真全屏：窗口铺满整屏、无暗色边距，背景列表不再露出
                            window.setLayout(
                                android.view.ViewGroup.LayoutParams.MATCH_PARENT,
                                android.view.ViewGroup.LayoutParams.MATCH_PARENT
                            )
                            window.setDimAmount(0f)
                            WindowCompat.setDecorFitsSystemWindows(window, false)
                            val controller =
                                WindowCompat.getInsetsController(window, dialogView)
                            controller.systemBarsBehavior =
                                WindowInsetsControllerCompat
                                    .BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
                            controller.hide(WindowInsetsCompat.Type.systemBars())
                        }
                        onDispose {
                            if (window != null) {
                                WindowCompat.getInsetsController(window, dialogView)
                                    .show(WindowInsetsCompat.Type.systemBars())
                            }
                        }
                    }
                    @Composable
                    fun FullscreenMenu(modifier: Modifier) {
                        Column(
                            modifier
                                .background(MaterialTheme.colorScheme.surface)
                                .verticalScroll(rememberScrollState())
                                .padding(16.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Text(
                                demoDisplayName(model.name),
                                style = MaterialTheme.typography.titleMedium
                            )
                            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                Button(
                                    onClick = { fullscreen = false },
                                    modifier = Modifier.height(44.dp)
                                ) { Text("退出全屏") }
                                OutlinedButton(
                                    onClick = { fullscreenMenuVisible = false },
                                    modifier = Modifier.height(44.dp)
                                ) { Text("隐藏菜单") }
                            }
                            if (model.formula.isNotBlank()) {
                                LatexText(model.formula,
                                    style = MaterialTheme.typography.bodyMedium)
                            }
                            True3DDisplayBar(
                                flags = displayFlags,
                                onFlagsChange = { displayFlags = it },
                                onResetCamera = { cameraResetNonce++ }
                            )
                            ParamSliders()
                            HorizontalDivider(Modifier.padding(vertical = 4.dp))
                            if (model.data.scene == "groove3d") {
                                GrooveStageControls(
                                    model, params, progress,
                                    onProgress = { progress = it },
                                    onPlaying = { playing = it }
                                )
                            } else {
                                PlaybackDock()
                            }
                            HorizontalDivider(Modifier.padding(vertical = 4.dp))
                            Text("实时读数", style = MaterialTheme.typography.titleSmall)
                            True3DReadout(
                                model = model, params = params.toMap(),
                                progress = progress, flags = displayFlags)
                            Spacer(Modifier.height(16.dp))
                        }
                    }
                    @Composable
                    fun FullscreenViewport(modifier: Modifier) {
                        Box(modifier.background(Color.Black)) {
                            True3DView(
                                model, params, progress, playing,
                                flags = displayFlags,
                                resetNonce = cameraResetNonce,
                                showReadout = false,
                                viewportModifier = Modifier.fillMaxSize(),
                                showChrome = false
                            )
                            if (!fullscreenMenuVisible) {
                                Row(
                                    Modifier.padding(12.dp),
                                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    Button(
                                        onClick = { fullscreen = false },
                                        modifier = Modifier.height(44.dp)
                                    ) { Text("退出全屏") }
                                    Button(
                                        onClick = { fullscreenMenuVisible = true },
                                        modifier = Modifier.height(44.dp)
                                    ) { Text("显示菜单") }
                                }
                            }
                        }
                    }
                    // 横屏：模型 + 右侧菜单（菜单宽不超过屏宽 42%，完整在屏内）；
                    // 竖屏：模型在上、菜单在下半屏滚动。两种方向都不裁切。
                    BoxWithConstraints(
                        Modifier.fillMaxSize()
                            .background(MaterialTheme.colorScheme.background)
                    ) {
                        val fsMaxWidth = maxWidth
                        val fsMaxHeight = maxHeight
                        if (fsMaxWidth > fsMaxHeight) {
                            Row(Modifier.fillMaxSize()) {
                                FullscreenViewport(
                                    Modifier.weight(1f).fillMaxHeight())
                                if (fullscreenMenuVisible) {
                                    val menuWidth = minOf(320.dp, fsMaxWidth * 0.42f)
                                    FullscreenMenu(
                                        Modifier.width(menuWidth).fillMaxHeight())
                                }
                            }
                        } else {
                            Column(Modifier.fillMaxSize()) {
                                FullscreenViewport(
                                    Modifier.fillMaxWidth().weight(1f))
                                if (fullscreenMenuVisible) {
                                    FullscreenMenu(
                                        Modifier.fillMaxWidth()
                                            .height(fsMaxHeight * 0.45f))
                                }
                            }
                        }
                    }
                }
            } else {
                BoxWithConstraints(Modifier.fillMaxWidth()) {
                    if (maxWidth > 700.dp) {
                        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                            SceneColumn(Modifier.weight(1f))
                            ControlPanel(Modifier.width(300.dp))
                        }
                    } else {
                        Column {
                            SceneColumn()
                            ControlPanel(Modifier.fillMaxWidth())
                        }
                    }
                }
            }
        } else {
            HostTabs()
            ParamSliders()
            PlaybackDock()
            if (!model.data.scene.isNullOrBlank()) {
                LabSceneCanvas(model, params, progress, playing, intensity)
            }
            when (model.id) {
                "builtin-projectile" -> ProjectileCanvas(params)
                else -> when (model.kind) {
                    "func" -> FuncCanvas(model, params)
                    "mol" -> MoleculeCanvas(model, params)
                    "reaction" -> ReactionCanvas(model, params)
                    "diagram" -> DiagramCanvas(model, params)
                    "conic", "solid", "vector", "chart", "phys" -> GenericSimCanvas(model, params)
                    else -> GenericSimCanvas(model, params)
                }
            }
        }
        // v9.87 播放驱动全量修复：此前只对 groove3d 推进 progress，其余模型
        // 渲染器内部 playT 自行循环、与进程滑杆/读数脱节（点播放滑杆不动）。
        // 现全部模型播放都推进 progress 单数据源：圆槽按真实物理时长播完停住；
        // 其余 8 秒一轮自动循环，滑杆/场景/读数/步骤高亮全部同步。
        LaunchedEffect(playing, model.id) {
            if (!playing) return@LaunchedEffect
            while (playing) {
                delay(50)
                if (model.data.scene == "groove3d") {
                    val tl = True3DMath.grooveSimulate(
                        params["v0"] ?: 8.0, params["m"] ?: 1.0,
                        params["M"] ?: 3.0, params["Rg"] ?: 1.0
                    )
                    val next = progress + 0.05f / tl.duration.toFloat()
                    if (next >= 1f) {
                        progress = 1f
                        playing = false
                    } else {
                        progress = next
                    }
                } else {
                    val next = progress + 0.05f / 8f
                    progress = if (next >= 1f) next - 1f else next
                }
                if (model.params.any { it.k == "prog" }) {
                    params["prog"] = (progress * 100f).toDouble()
                }
            }
        }
        // v9.2 实时读数 + 现象；真 3D 实时读数已在 B0 面板内，不再重复
        if (model.engine != "scenekit") {
            val readout = model.params.joinToString(" · ") { "${it.label}=${formatNum(params[it.k] ?: it.def)}" }
            if (readout.isNotBlank()) LatexText("实时读数：$readout", style = MaterialTheme.typography.bodyMedium)
        }
        model.data.phenomenon?.let { LatexText("现象：$it", style = MaterialTheme.typography.bodySmall) }
        // v9.2 操作步骤（按进程高亮当前步；圆槽用专属阶段控制，此处跳过）
        if (model.engine != "scenekit" && model.data.scene != "groove3d" && model.data.steps.isNotEmpty()) {
            Spacer(Modifier.height(4.dp))
            Text("操作步骤", style = MaterialTheme.typography.titleSmall)
            val cur = (progress * model.data.steps.size.toFloat()).toInt().coerceIn(0, model.data.steps.size - 1)
            model.data.steps.forEachIndexed { idx, step ->
                LatexText(
                    "${if (idx == cur) "▶" else "○"} $step",
                    style = if (idx == cur) MaterialTheme.typography.bodyMedium else MaterialTheme.typography.bodySmall
                )
            }
        }
        Text("提示：拖动滑杆即可实时改变参数。", style = MaterialTheme.typography.bodySmall)
    }
}

private fun formatNum(v: Double): String = if (v == v.toLong().toDouble()) v.toLong().toString() else "%.2f".format(v)

// ---- 圆槽分阶段控制（v94-groove）：初速度预设 + 阶段跳转 ----
@Composable
private fun GrooveStageControls(
    model: DemoModel,
    params: SnapshotStateMap<String, Double>,
    progress: Float,
    onProgress: (Float) -> Unit,
    onPlaying: (Boolean) -> Unit
) {
    val tl = True3DMath.grooveSimulate(
        params["v0"] ?: 8.0, params["m"] ?: 1.0, params["M"] ?: 3.0, params["Rg"] ?: 1.0
    )
    val stages = model.data.phases.take(7)
    val current = tl.stageIndex(progress.toDouble() * tl.duration)
    Column {
        Row {
            Text("初速度预设", style = MaterialTheme.typography.bodyMedium)
            listOf(4.0, 8.0).forEach { v ->
                OutlinedButton(
                    onClick = { params["v0"] = v; onProgress(0f); onPlaying(false) },
                    modifier = Modifier.height(44.dp).padding(start = 8.dp)
                ) { Text("%.1f m/s".format(v)) }
            }
        }
        LatexText("共速 V₁ = %.2f m/s".format(tl.v1), style = MaterialTheme.typography.bodyMedium)
        Row(Modifier.horizontalScroll(rememberScrollState())) {
            stages.forEachIndexed { idx, name ->
                val start = tl.stageStarts[idx]
                val end = tl.stageStarts[idx + 1]
                val enabled = end - start > 1e-9
                OutlinedButton(
                    onClick = { onProgress((start / tl.duration).toFloat()); onPlaying(false) },
                    enabled = enabled,
                    modifier = Modifier.height(44.dp).padding(end = 8.dp)
                ) { Text("${idx + 1}. $name") }
            }
        }
        if (current < stages.size) {
            Text(
                "当前：第 ${current + 1} 阶段",
                style = MaterialTheme.typography.bodySmall
            )
        }
    }
}

@Composable
private fun animPhase(): Float {
    val transition = rememberInfiniteTransition(label = "sim")
    val t by transition.animateFloat(
        initialValue = 0f, targetValue = 1f,
        animationSpec = androidx.compose.animation.core.infiniteRepeatable(
            animation = tween(4000, easing = LinearEasing),
            repeatMode = RepeatMode.Restart
        ),
        label = "phase"
    )
    return t
}


/**
 * 设计坐标系（380 宽）内的文字：字号按密度换算成设计单位，
 * 与几何同比例缩放，真机上标签不再相对场景巨大而互相压叠；
 * 颜色随主题（深/浅色都可读）。
 */
private fun DrawScope.demoDrawText(
    textMeasurer: androidx.compose.ui.text.TextMeasurer,
    color: Color,
    text: String,
    topLeft: Offset
) {
    val style = TextStyle(
        color = color,
        fontSize = (14f / (density * fontScale)).sp
    )
    drawText(textMeasurer.measure(text, style = style), topLeft = topLeft)
}

private val BLUE = Color(0xFF2F6FED)
private val RED = Color(0xFFE5484D)
private val GREEN = Color(0xFF30A46C)
private val AMBER = Color(0xFFF5A524)

// =====================================================================
// v9.2 实验场景画布（原电池标准）：仪器/装置/场景 + 动态过程 + 标注。
// scene 由 JSON 的 data.scene 驱动；气泡、粒子流动、液面、指针均随参数/进程实时变化。
// =====================================================================
@Composable
private fun LabSceneCanvas(
    model: DemoModel, params: Map<String, Double>,
    progress: Float, playing: Boolean, intensity: Float
) {
    val animT = animPhase()
    val t = progress * 10f // v9.87：与进程滑杆单数据源，播放推进 progress 即动画
    val textMeasurer = rememberTextMeasurer()
    val labelColor = MaterialTheme.colorScheme.onSurface
    val scene = model.data.scene?.takeIf { it.isNotBlank() } ?: when (model.kind) {
        "func", "conic", "vector", "chart" -> "coordinate"
        "solid" -> "solid3d"
        "mol", "reaction" -> "beaker"
        "diagram" -> "cell"
        else -> "track"
    }
    val sceneLabel = mapOf(
        "beaker" to "烧杯实验", "flask" to "锥形瓶实验", "testtube" to "试管实验",
        "flame" to "加热/燃烧", "galvanic" to "原电池", "electrolysis" to "电解装置",
        "molecule" to "分子实验台", "cell" to "细胞", "dna" to "双螺旋",
        "ecosystem" to "生态系统", "globe" to "立体地球", "atmosphere" to "大气环流",
        "water" to "水循环", "mountain" to "地层/地貌", "coordinate" to "坐标系",
        "solid3d" to "立体坐标", "circuit" to "电路", "lens" to "光具座",
        "track" to "运动轨道", "orbit" to "轨道运动", "field" to "场",
        "piston" to "气缸活塞", "wave" to "波动"
    )[scene] ?: scene
    Canvas(Modifier.fillMaxWidth().height(240.dp).padding(4.dp)) {
        // 设计坐标系 380 宽等比缩放：几何与文字同比例，真机密度下标签不重叠、不留大片空白
        val canvasScale = size.width / 380f
        withTransform({ scale(canvasScale, canvasScale, Offset.Zero) }) {
        val w = 380f; val h = size.height / canvasScale
        // 实验台
        drawLine(Color.Gray, Offset(8f, h - 18f), Offset(w - 8f, h - 18f), strokeWidth = 2f)
        val sceneTitle = textMeasurer.measure(sceneLabel, style = TextStyle(color = labelColor, fontSize = (14f / (density * fontScale)).sp))
        drawText(sceneTitle, topLeft = Offset((w - sceneTitle.size.width) / 2f, 6f))
        val cx = w / 2; val cy = h / 2
        when (scene) {
            "beaker", "flask", "testtube", "electrolysis" -> {
                val bw = 130f; val bh = 96f
                val x0 = cx - bw / 2; val y0 = h - 18 - bh
                val liquidH = bh * (0.55f + progress * 0.15f)
                drawRect(Color(0xFF2F6FED).copy(alpha = 0.15f + intensity * 0.35f), topLeft = Offset(x0 + 3f, y0 + bh - liquidH), size = androidx.compose.ui.geometry.Size(bw - 6, liquidH))
                drawRect(Color.Gray, topLeft = Offset(x0, y0), size = androidx.compose.ui.geometry.Size(bw, bh), style = Stroke(width = 2f))
                // 铁架台立柱
                drawLine(Color.Gray, Offset(x0 - 26f, h - 18f), Offset(x0 - 26f, y0 - 34f), strokeWidth = 2f)
                drawLine(Color.Gray, Offset(x0 - 26f, y0 - 34f), Offset(x0 + 14f, y0 - 34f), strokeWidth = 2f)
                demoDrawText(textMeasurer, labelColor, "铁架台", topLeft = Offset(x0 - 30f, y0 - 52f))
                // 气泡：数量与速度随进程/强度变化
                val nBub = 2 + (progress * 6).toInt() + (intensity * 4).toInt()
                for (i in 0 until nBub) {
                    val speed = 18f + intensity * 40f
                    val yy = y0 + bh - 4f - ((t * speed + i * 23f) % (bh - 14f))
                    val xx = x0 + 10f + (i * 17) % (bw - 20).toInt()
                    drawCircle(Color.White, radius = (2 + i % 3).toFloat(), center = Offset(xx, yy))
                }
                demoDrawText(textMeasurer, labelColor, demoDisplayName(model.name), topLeft = Offset(cx - 60f, y0 + bh / 2))
                demoDrawText(textMeasurer, labelColor, "烧杯", topLeft = Offset(cx - 15f, h - 34f))
                if (scene == "electrolysis") {
                    demoDrawText(textMeasurer, labelColor, "− 极", topLeft = Offset(x0 + 10f, y0 - 16f))
                    demoDrawText(textMeasurer, labelColor, "+ 极", topLeft = Offset(x0 + bw - 30f, y0 - 16f))
                }
            }
            "flame" -> {
                drawLine(Color.Gray, Offset(cx - 16f, 44f), Offset(cx - 30f, h - 60f), strokeWidth = 2f)
                drawLine(Color.Gray, Offset(cx + 16f, 44f), Offset(cx + 30f, h - 60f), strokeWidth = 2f)
                val flick = (sin(t * 6.0) * 4).toFloat()
                val flamePath = Path().apply {
                    moveTo(cx - 12f, h - 18f); lineTo(cx + flick, h - 52f); lineTo(cx + 12f, h - 18f); close()
                }
                drawPath(flamePath, Color(0xFF2F6FED).copy(alpha = 0.55f))
                demoDrawText(textMeasurer, labelColor, "试管", topLeft = Offset(cx + 40f, 60f))
                demoDrawText(textMeasurer, labelColor, "酒精灯 · 淡蓝色火焰", topLeft = Offset(cx - 70f, h - 44f))
            }
            "galvanic" -> {
                val bw = w * 0.3f
                drawRect(Color(0xFFDCE8FF), topLeft = Offset(w * 0.12f, 52f), size = androidx.compose.ui.geometry.Size(bw, 84f), style = Stroke(width = 2f))
                drawRect(Color(0xFFFFE8D6), topLeft = Offset(w * 0.58f, 52f), size = androidx.compose.ui.geometry.Size(bw, 84f), style = Stroke(width = 2f))
                demoDrawText(textMeasurer, labelColor, "ZnSO₄", topLeft = Offset(w * 0.12f + bw / 2 - 18f, 100f))
                demoDrawText(textMeasurer, labelColor, "CuSO₄", topLeft = Offset(w * 0.58f + bw / 2 - 18f, 100f))
                demoDrawText(textMeasurer, labelColor, "盐桥", topLeft = Offset(cx - 15f, 40f))
                val meterC = Offset(cx, 30f)
                drawCircle(Color.White, radius = 16f, center = meterC, style = Stroke(width = 2f))
                val ang = (-0.9 + intensity.toDouble() * 0.9 + sin(t * 2.0) * 0.05)
                drawLine(RED, meterC, Offset(meterC.x + (14 * sin(ang)).toFloat(), meterC.y - (14 * cos(ang)).toFloat()), strokeWidth = 2f)
                for (k in 0 until 5) {
                    val px = w * 0.15f + ((t * 50f + k * 30f) % (w * 0.7f))
                    drawCircle(BLUE, radius = 4f, center = Offset(px, 40f))
                }
                demoDrawText(textMeasurer, labelColor, "e⁻：Zn → Cu", topLeft = Offset(cx - 40f, h - 44f))
            }
            "molecule" -> {
                val flaskPath = Path().apply {
                    moveTo(cx - 14f, 40f); lineTo(cx - 14f, 70f); lineTo(cx - 56f, h - 40f)
                    lineTo(cx + 56f, h - 40f); lineTo(cx + 14f, 70f); lineTo(cx + 14f, 40f); close()
                }
                drawPath(flaskPath, Color.Gray, style = Stroke(width = 2f))
                drawRect(Color(0xFF7C3AED).copy(alpha = 0.18f), topLeft = Offset(cx - 48f, h - 66f), size = androidx.compose.ui.geometry.Size(96f, 22f))
                demoDrawText(textMeasurer, labelColor, "锥形瓶", topLeft = Offset(cx + 62f, h - 60f))
                demoDrawText(textMeasurer, labelColor, "分子在瓶内运动", topLeft = Offset(cx - 50f, 24f))
                for (k in 0 until 4) {
                    val px = cx + (sin(t * 1.5 + k * 1.7) * 34).toFloat()
                    val py = h - 90f + (cos(t * 1.2 + k.toDouble()) * 14).toFloat()
                    drawCircle(listOf(BLUE, RED, GREEN, AMBER)[k % 4], radius = 5f, center = Offset(px, py))
                }
            }
            "cell" -> {
                drawCircle(Color(0xFF30A46C), radius = 62f, center = Offset(cx, cy - 6), style = Stroke(width = 2f))
                drawCircle(Color(0xFF7C3AED).copy(alpha = 0.3f), radius = 22f, center = Offset(cx, cy - 6))
                demoDrawText(textMeasurer, labelColor, "细胞核", topLeft = Offset(cx - 20f, cy - 12f))
                demoDrawText(textMeasurer, labelColor, "细胞膜", topLeft = Offset(cx + 50f, cy - 58f))
                for (k in 0 until 3) {
                    val px = cx - 70f + k * 30f + (sin(t + k.toFloat()) * 6f).toFloat()
                    val py = cy + 30f + (cos(t * 1.3 + k.toDouble()) * 5).toFloat()
                    drawCircle(AMBER.copy(alpha = 0.7f), radius = 6f, center = Offset(px, py))
                }
                demoDrawText(textMeasurer, labelColor, "线粒体", topLeft = Offset(cx - 60f, cy + 48f))
            }
            "dna" -> {
                for (i in 0..24) {
                    val y = 24f + i.toFloat() * (h - 60f) / 24f
                    val off = (sin(i * 0.5 + t * 1.5) * 44).toFloat()
                    drawCircle(BLUE, radius = 3f, center = Offset(cx + off, y))
                    drawCircle(RED, radius = 3f, center = Offset(cx - off, y))
                    if (i % 3 == 0) drawLine(Color.Gray, Offset(cx + off, y), Offset(cx - off, y), strokeWidth = 1.5f)
                }
                demoDrawText(textMeasurer, labelColor, "双螺旋 · A—T / G—C", topLeft = Offset(cx - 60f, h - 44f))
            }
            "ecosystem" -> {
                drawCircle(Color(0xFFF5A524), radius = 17f, center = Offset(w - 49f, 39f))
                demoDrawText(textMeasurer, labelColor, "太阳", topLeft = Offset(w - 64f, 62f))
                val hill = Path().apply {
                    moveTo(16f, h - 40f); lineTo(w * 0.3f, h - 110f); lineTo(w * 0.55f, h - 40f); close()
                }
                drawPath(hill, Color(0xFF30A46C).copy(alpha = 0.35f))
                for (k in 0 until 3) {
                    val px = 40f + k * 70f + (sin(t + k.toFloat()) * 8f).toFloat()
                    drawLine(AMBER, Offset(px, h - 70f), Offset(px + 34f, h - 70f), strokeWidth = 2f)
                }
                demoDrawText(textMeasurer, labelColor, "生产者 → 消费者 → 分解者", topLeft = Offset(cx - 80f, h - 52f))
            }
            "globe" -> {
                drawCircle(Color(0xFF2F6FED).copy(alpha = 0.25f), radius = 62f, center = Offset(cx, cy - 4))
                drawCircle(BLUE, radius = 62f, center = Offset(cx, cy - 4), style = Stroke(width = 2f))
                drawLine(Color.Gray, Offset(cx - 18f, cy - 76f), Offset(cx + 18f, cy + 68f), strokeWidth = 1.5f)
                demoDrawText(textMeasurer, labelColor, "地轴（倾斜 23°26′）", topLeft = Offset(cx + 30f, cy - 80f))
                val a = t * 0.8
                drawCircle(RED, radius = 5f, center = Offset(cx + (cos(a) * 56).toFloat(), cy - 4 + (sin(a) * 22).toFloat()))
                demoDrawText(textMeasurer, labelColor, "自西向东", topLeft = Offset(cx - 30f, cy + 66f))
            }
            "atmosphere" -> {
                for (i in 0 until 3) {
                    val ccx = w * (0.2f + i.toFloat() * 0.3f)
                    drawCircle(BLUE, radius = 30f, center = Offset(ccx, cy), style = Stroke(width = 1.5f))
                    val a = t * 1.2f + i.toFloat()
                    drawCircle(RED, radius = 4f, center = Offset(ccx + (cos(a) * 42).toFloat(), cy + (sin(a) * 30).toFloat()))
                    demoDrawText(textMeasurer, labelColor, listOf("低纬环流", "中纬环流", "高纬环流")[i], topLeft = Offset(ccx - 24f, cy + 40f))
                }
                demoDrawText(textMeasurer, labelColor, "赤道低气压带 → 副热带高气压带", topLeft = Offset(cx - 100f, 22f))
            }
            "water" -> {
                // 云（左上）→ 降水（左中）→ 海洋（底部）；蒸发箭头在右侧，标签互不压叠
                drawCircle(Color.Gray.copy(alpha = 0.4f), radius = 22f, center = Offset(w * 0.26f, 58f))
                drawCircle(Color.Gray.copy(alpha = 0.3f), radius = 16f, center = Offset(w * 0.26f + 26f, 64f))
                demoDrawText(textMeasurer, labelColor, "云", topLeft = Offset(w * 0.26f - 8f, 50f))
                for (k in 0 until 4) {
                    val yy = 92f + ((t * 40f + k * 18f) % 56f)
                    drawCircle(BLUE, radius = 3f, center = Offset(w * 0.2f + k * 18f, yy))
                }
                demoDrawText(textMeasurer, labelColor, "降水", topLeft = Offset(w * 0.2f - 4f, 156f))
                drawRect(Color(0xFF2F6FED).copy(alpha = 0.3f), topLeft = Offset(16f, h - 56f), size = androidx.compose.ui.geometry.Size(w - 32f, 34f))
                demoDrawText(textMeasurer, labelColor, "海洋", topLeft = Offset(28f, h - 46f))
                demoDrawText(textMeasurer, labelColor, "径流 → 下渗", topLeft = Offset(cx - 44f, h - 46f))
                drawLine(AMBER, Offset(w * 0.78f, h - 60f), Offset(w * 0.78f, 78f), strokeWidth = 2.5f)
                drawLine(AMBER, Offset(w * 0.78f, 78f), Offset(w * 0.78f - 7f, 92f), strokeWidth = 2.5f)
                drawLine(AMBER, Offset(w * 0.78f, 78f), Offset(w * 0.78f + 7f, 92f), strokeWidth = 2.5f)
                demoDrawText(textMeasurer, labelColor, "蒸发", topLeft = Offset(w * 0.78f + 12f, 110f))
            }
            "mountain" -> {
                val labels = listOf("表土层", "心土层", "母质层", "基岩")
                for (i in 0 until 4) {
                    val y0 = 30 + i * 30
                    drawRect(listOf(Color(0xFF8B4513), Color(0xFFF5A524), Color.Gray, Color(0xFF30A46C))[i].copy(alpha = 0.35f), topLeft = Offset(20f, y0.toFloat()), size = androidx.compose.ui.geometry.Size(w - 40, 28f))
                    demoDrawText(textMeasurer, labelColor, labels[i], topLeft = Offset(30f, y0.toFloat() + 6f))
                }
                drawLine(RED, Offset(30f, h - 28f), Offset(cx - 20f, h - 28f), strokeWidth = 2f)
                drawLine(RED, Offset(w - 30f, h - 28f), Offset(cx + 20f, h - 28f), strokeWidth = 2f)
                demoDrawText(textMeasurer, labelColor, "板块挤压 / 岩层", topLeft = Offset(cx - 50f, h - 48f))
            }
            "solid3d" -> {
                val o = Offset(cx, cy + 20)
                drawLine(RED, o, Offset(o.x + 90f, o.y), strokeWidth = 2f)
                drawLine(GREEN, o, Offset(o.x, o.y - 80f), strokeWidth = 2f)
                drawLine(BLUE, o, Offset(o.x - 60f, o.y + 34f), strokeWidth = 2f)
                demoDrawText(textMeasurer, labelColor, "x", topLeft = Offset(o.x + 96f, o.y - 6f))
                demoDrawText(textMeasurer, labelColor, "y", topLeft = Offset(o.x + 6f, o.y - 92f))
                demoDrawText(textMeasurer, labelColor, "z", topLeft = Offset(o.x - 72f, o.y + 30f))
                val a2 = t * 0.6f + progress * 6.28f
                val px = o.x + (cos(a2) * 52).toFloat()
                val py = o.y - 40f + (sin(a2) * 18f).toFloat()
                drawCircle(AMBER, radius = 5f, center = Offset(px, py))
                demoDrawText(textMeasurer, labelColor, "动点", topLeft = Offset(px + 10f, py - 8f))
                demoDrawText(textMeasurer, labelColor, "三维坐标系 · 拖动旋转视角", topLeft = Offset(cx - 80f, 22f))
            }
            "circuit" -> {
                val x0 = 30f; val x1 = w - 30; val y0 = 44f; val y1 = h - 56
                drawRect(Color.Black, topLeft = Offset(x0, y0), size = androidx.compose.ui.geometry.Size(x1 - x0, y1 - y0), style = Stroke(width = 2f))
                drawRect(AMBER, topLeft = Offset(x0 - 4f, (y0 + y1) / 2 - 18f), size = androidx.compose.ui.geometry.Size(8f, 36f))
                demoDrawText(textMeasurer, labelColor, "电源", topLeft = Offset(x0 + 16f, (y0 + y1) / 2 - 8f))
                val bulb = Offset((x0 + x1) / 2, y0)
                drawCircle(Color(0xFFF5A524).copy(alpha = 0.2f + intensity * 0.7f), radius = 16f, center = bulb)
                drawCircle(Color.Black, radius = 16f, center = bulb, style = Stroke(width = 1.5f))
                demoDrawText(textMeasurer, labelColor, "灯泡", topLeft = Offset(bulb.x - 15f, bulb.y + 22f))
                for (k in 0 until 6) {
                    val px = x0 + ((t * 60f + k * 40f) % 400f) * (x1 - x0) / 400f
                    drawCircle(BLUE, radius = 3f, center = Offset(px, y0))
                }
                demoDrawText(textMeasurer, labelColor, "电流方向", topLeft = Offset(cx - 30f, y1 + 10f))
            }
            "lens" -> {
                drawLine(Color.Gray, Offset(16f, cy + 44f), Offset(w - 16f, cy + 44f), strokeWidth = 2f)
                drawLine(BLUE, Offset(cx - 10f, cy - 52f), Offset(cx + 10f, cy - 52f), strokeWidth = 2f)
                drawLine(BLUE, Offset(cx - 10f, cy + 52f), Offset(cx + 10f, cy + 52f), strokeWidth = 2f)
                drawLine(BLUE, Offset(cx, cy - 52), Offset(cx, cy + 52), strokeWidth = 2f)
                demoDrawText(textMeasurer, labelColor, "凸透镜", topLeft = Offset(cx - 25f, cy - 68f))
                drawRect(AMBER, topLeft = Offset(44f, cy - 30f), size = androidx.compose.ui.geometry.Size(8f, 30f))
                demoDrawText(textMeasurer, labelColor, "物", topLeft = Offset(44f, cy + 56f))
                val imgH = 30 * (0.5f + intensity)
                drawRect(GREEN, topLeft = Offset(w - 60f, cy - imgH), size = androidx.compose.ui.geometry.Size(8f, imgH))
                demoDrawText(textMeasurer, labelColor, "像", topLeft = Offset(w - 60f, cy + 56f))
                drawLine(BLUE, Offset(52f, cy - 30f), Offset(cx, cy), strokeWidth = 2f)
                drawLine(BLUE, Offset(cx, cy), Offset(w - 56f, cy - imgH + 8f), strokeWidth = 2f)
            }
            "track" -> {
                val ty = h - 70f
                drawLine(Color.Gray, Offset(16f, ty + 24f), Offset(w - 16f, ty + 24f), strokeWidth = 2f)
                val x = 30f + progress * (w - 110f)
                drawRect(BLUE, topLeft = Offset(x, ty - 22f), size = androidx.compose.ui.geometry.Size(56f, 22f))
                drawCircle(Color.Black, radius = 5f, center = Offset(x + 13f, ty))
                drawCircle(Color.Black, radius = 5f, center = Offset(x + 43f, ty))
                drawLine(RED, Offset(x + 56f, ty - 11f), Offset(x + 56f + 20f + intensity * 40f, ty - 11f), strokeWidth = 2f)
                demoDrawText(textMeasurer, labelColor, "F", topLeft = Offset(x + 56f + 30f + intensity * 40f, ty - 24f))
                drawLine(BLUE.copy(alpha = 0.5f), Offset(30f, ty - 11f), Offset(x, ty - 11f), strokeWidth = 1.5f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(10f, 8f)))
                demoDrawText(textMeasurer, labelColor, "轨道 / 地面", topLeft = Offset(cx - 40f, ty + 34f))
            }
            "orbit" -> {
                drawCircle(Color.Gray, radius = 52f, center = Offset(cx, cy), style = Stroke(width = 1.5f))
                drawCircle(Color(0xFFF5A524), radius = 16f, center = Offset(cx, cy))
                demoDrawText(textMeasurer, labelColor, "太阳", topLeft = Offset(cx - 15f, cy + 22f))
                val a3 = t * 0.7f + progress * 6.28f
                val px = cx + (cos(a3) * 110).toFloat()
                val py = cy + (sin(a3) * 52).toFloat()
                drawCircle(BLUE, radius = 8f, center = Offset(px, py))
                demoDrawText(textMeasurer, labelColor, "行星", topLeft = Offset(px + 12f, py - 8f))
            }
            "field" -> {
                drawCircle(RED, radius = 12f, center = Offset(cx, cy))
                demoDrawText(textMeasurer, labelColor, "+Q", topLeft = Offset(cx - 8f, cy - 8f))
                for (k in 0 until 8) {
                    val a4 = k * PI / 4
                    val p1 = Offset(cx + (cos(a4) * 22).toFloat(), cy + (sin(a4) * 22).toFloat())
                    val p2 = Offset(cx + (cos(a4) * 58).toFloat(), cy + (sin(a4) * 58).toFloat())
                    drawLine(BLUE, p1, p2, strokeWidth = 2f)
                }
                demoDrawText(textMeasurer, labelColor, "电场线：由正电荷出发", topLeft = Offset(cx - 80f, 22f))
            }
            "piston" -> {
                val x0 = cx - 60
                drawRect(Color.Gray, topLeft = Offset(x0, 34f), size = androidx.compose.ui.geometry.Size(120f, 110f), style = Stroke(width = 2f))
                val py = 44f + intensity * 40f
                drawRect(Color.Gray, topLeft = Offset(x0, py), size = androidx.compose.ui.geometry.Size(120f, 10f))
                demoDrawText(textMeasurer, labelColor, "活塞", topLeft = Offset(x0 + 130f, py - 6f))
                for (k in 0 until 6) {
                    val mx = x0 + 14f + (k * 17f) % 92f + (sin(t * 2f + k.toFloat()) * 4f).toFloat()
                    val my = py + 18f + (k * 13f) % 50f
                    drawCircle(BLUE, radius = 4f, center = Offset(mx, my))
                }
                demoDrawText(textMeasurer, labelColor, "气体", topLeft = Offset(cx - 15f, 120f))
                demoDrawText(textMeasurer, labelColor, "气缸", topLeft = Offset(cx - 15f, h - 40f))
            }
            "wave" -> {
                val path = Path()
                var x = 0f
                while (x <= w) {
                    val y = cy + (sin((x / w * 6.28 * 2 + t * 3f).toDouble()) * 30.0 * (0.5 + intensity.toDouble())).toFloat()
                    if (x == 0f) path.moveTo(x, y) else path.lineTo(x, y)
                    x += 4f
                }
                drawPath(path, BLUE, style = Stroke(width = 3f))
                val px = (t * 40f) % w
                val py = cy + (sin((px / w * 6.28 * 2 + t * 3f).toDouble()) * 30.0 * (0.5 + intensity.toDouble())).toFloat()
                drawCircle(RED, radius = 6f, center = Offset(px, py))
                demoDrawText(textMeasurer, labelColor, "λ 波长随参数变化", topLeft = Offset(cx - 60f, h - 44f))
            }
            else -> {
                // 坐标系：网格 + 动点
                for (i in 1 until 8) {
                    val x = i * w / 8
                    drawLine(Color.Gray.copy(alpha = 0.25f), Offset(x, 20f), Offset(x, h - 20f), strokeWidth = 1f)
                }
                drawLine(Color.Gray, Offset(0f, cy), Offset(w, cy), strokeWidth = 1f)
                drawLine(Color.Gray, Offset(cx, 0f), Offset(cx, h), strokeWidth = 1f)
                val px = 20f + progress * (w - 40f)
                val py = h - 20f - progress * (h - 40f)
                drawCircle(RED, radius = 6f, center = Offset(px, py))
                demoDrawText(textMeasurer, labelColor, "动点 (x, y)", topLeft = Offset((px + 12f).coerceAtMost(w - 70f), py - 12f))
            }
        }
            }
    }
}

// ---------------- 函数图：y=f(x)，零点/极值/渐近线虚实标注 ----------------
@Composable
private fun FuncCanvas(model: DemoModel, params: Map<String, Double>) {
    val expr = model.data.expr ?: return
    val textMeasurer = rememberTextMeasurer()
    val labelColor = MaterialTheme.colorScheme.onSurface
    val points = remember(expr, params) {
        val pts = mutableListOf<Pair<Double, Double>>()
        var x = -10.0
        while (x <= 10.0) {
            val y = ExprEval.eval(expr, x, params)
            if (y != null && y.isFinite() && abs(y) < 50) pts += x to y
            x += 0.05
        }
        pts
    }
    val zeros = remember(points) {
        points.zipWithNext().filter { (a, b) -> a.second == 0.0 || a.second * b.second < 0 }.map { it.first.first }
    }
    val extrema = remember(points) {
        val out = mutableListOf<Pair<Double, Double>>()
        for (i in 1 until points.size - 1) {
            val (x0, y0) = points[i - 1]; val (_, y1) = points[i]; val (_, y2) = points[i + 1]
            if ((y1 > y0 && y1 > y2) || (y1 < y0 && y1 < y2)) out += points[i].first to y1
        }
        out.take(6)
    }
    // 渐近线：ln/sqrt 在 x=b 处（参数 b），tan 在 cos 为 0 处不单独标
    val asymptoteX = remember(expr, params) {
        if ((expr.contains("ln") || expr.contains("sqrt")) && params.containsKey("b")) params["b"] else null
    }
    Canvas(
        Modifier.fillMaxWidth().height(280.dp).padding(4.dp)
    ) {
        // 设计坐标系 380 宽等比缩放：几何与文字同比例，真机密度下标签不重叠、不留大片空白
        val canvasScale = size.width / 380f
        withTransform({ scale(canvasScale, canvasScale, Offset.Zero) }) {
        val w = 380f; val h = size.height / canvasScale
        val xToPx = { x: Double -> (w / 2 + x * w / 22).toFloat() }
        val yToPx = { y: Double -> (h / 2 - y * h / 22).toFloat() }
        drawLine(Color.Gray, Offset(0f, h / 2), Offset(w, h / 2), strokeWidth = 1f)
        drawLine(Color.Gray, Offset(w / 2, 0f), Offset(w / 2, h), strokeWidth = 1f)
        asymptoteX?.let { ax ->
            val path = Path().apply {
                moveTo(xToPx(ax), 0f); lineTo(xToPx(ax), h)
            }
            drawPath(path, Color.Gray, style = Stroke(width = 2f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(10f, 8f))))
            demoDrawText(textMeasurer, labelColor, "渐近线 x=${formatNum(ax)}", topLeft = Offset(xToPx(ax) + 6, 8f))
        }
        val path = Path()
        var started = false
        var prevX: Double? = null
        for ((x, y) in points) {
            val px = prevX
            if (px != null && x - px > 0.06) started = false
            if (!started) { path.moveTo(xToPx(x), yToPx(y)); started = true } else path.lineTo(xToPx(x), yToPx(y))
            prevX = x
        }
        drawPath(path, BLUE, style = Stroke(width = 3f))
        zeros.forEach { zx ->
            drawCircle(RED, radius = 7f, center = Offset(xToPx(zx), h / 2))
        }
        extrema.forEach { (ex, ey) ->
            drawCircle(GREEN, radius = 7f, center = Offset(xToPx(ex), yToPx(ey)))
            demoDrawText(textMeasurer, labelColor, "极值(${formatNum(ex)}, ${formatNum(ey)})", topLeft = Offset(xToPx(ex) + 8, yToPx(ey) - 20))
        }
        demoDrawText(textMeasurer, labelColor, "y = $expr", topLeft = Offset(8f, h - 24f))
        demoDrawText(textMeasurer, labelColor, "●零点  ●极值  ┄渐近线", topLeft = Offset(8f, 8f))
            }
    }
}

// ---------------- 平抛（BENCHMARK-3D builtin-projectile，与 iOS 同口径 v0/h/g） ----------------
@Composable
private fun ProjectileCanvas(params: Map<String, Double>) {
    // 平台桌沿 + 小球(高光) + 发光已走轨迹/淡全轨迹 + 等时频闪点 + vx/vy/v/g 矢量 +
    // 投影虚线 + 标尺 + 实时读数（t/x/下落/vx/vy/|v|/偏角/R/T）
    val t = animPhase()
    val v0 = params["v0"] ?: 10.0
    val h = params["h"] ?: 10.0
    val g = params["g"] ?: 10.0
    val tFall = sqrt(2 * h / maxOf(g, 0.1))
    val range = v0 * tFall
    val textMeasurer = rememberTextMeasurer()
    val labelColor = MaterialTheme.colorScheme.onSurface
    Canvas(Modifier.fillMaxWidth().height(300.dp).padding(4.dp)) {
        // 设计坐标系 380 宽等比缩放：几何与文字同比例，真机密度下标签不重叠、不留大片空白
        val canvasScale = size.width / 380f
        withTransform({ scale(canvasScale, canvasScale, Offset.Zero) }) {
        val w = 380f; val hPx = size.height / canvasScale
        val groundY = hPx - 44f
        val originX = 120f
        val scale = minOf((w - originX - 60) / maxOf(range, 1.0),
            (hPx - 150) / maxOf(h, 1.0)).toFloat()
        fun pt(x: Double, yUp: Double) = Offset(
            originX + (x * scale).toFloat(), groundY - (yUp * scale).toFloat())
        val orange = Color(0xFFF76B15)
        val brown = Color(0xFF8D6E63)
        // 地面 + 斜纹
        drawLine(Color.Gray, Offset(8f, groundY), Offset(w - 8, groundY), strokeWidth = 3f)
        for (i in 0 until 14) {
            val gx = 24f + i * (w - 48) / 14
            drawLine(Color.Gray, Offset(gx, groundY), Offset(gx - 12, groundY + 16), strokeWidth = 2f)
        }
        // 平台桌体 + 竖直标尺
        val platTop = pt(0.0, h)
        drawRect(brown, topLeft = Offset(16f, platTop.y), size = androidx.compose.ui.geometry.Size(originX - 16, 14f))
        drawRect(brown.copy(alpha = 0.7f), topLeft = Offset(28f, platTop.y + 14),
            size = androidx.compose.ui.geometry.Size(14f, groundY - platTop.y - 14))
        demoDrawText(textMeasurer, labelColor, "平台 h=${"%.0f".format(h)}m", topLeft = Offset(16f, platTop.y - 36))
        drawLine(Color.Gray, Offset(originX - 14, platTop.y), Offset(originX - 14, groundY),
            strokeWidth = 2f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(8f, 6f)))
        // 全轨迹（淡虚线）+ 已走轨迹（橙粗发光）
        fun trajPath(upTo: Double): Path {
            val path = Path()
            val steps = maxOf(2, (upTo / tFall * 100).toInt())
            for (i in 0..steps) {
                val ti = upTo * i / steps
                val p = pt(v0 * ti, h - 0.5 * g * ti * ti)
                if (i == 0) path.moveTo(p.x, p.y) else path.lineTo(p.x, p.y)
            }
            return path
        }
        val ct = (t * tFall).coerceAtMost(tFall)
        drawPath(trajPath(tFall), BLUE.copy(alpha = 0.35f),
            style = Stroke(width = 3f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(12f, 8f))))
        drawPath(trajPath(ct), orange, style = Stroke(width = 7f))
        // 等时频闪点 T/8
        for (i in 0..8) {
            val ti = tFall * i / 8
            drawCircle(BLUE.copy(alpha = 0.75f), radius = 7f,
                center = pt(v0 * ti, h - 0.5 * g * ti * ti))
        }
        // 小球 + 投影虚线
        val bx = v0 * ct; val drop = 0.5 * g * ct * ct
        val ball = pt(bx, h - drop)
        drawLine(Color.Gray, ball, Offset(ball.x, groundY), strokeWidth = 2f,
            pathEffect = PathEffect.dashPathEffect(floatArrayOf(8f, 6f)))
        drawLine(Color.Gray, ball, Offset(originX, ball.y), strokeWidth = 2f,
            pathEffect = PathEffect.dashPathEffect(floatArrayOf(8f, 6f)))
        drawCircle(RED, radius = 18f, center = ball)
        drawCircle(Color.White.copy(alpha = 0.85f), radius = 6f,
            center = Offset(ball.x - 6, ball.y - 7))
        // 矢量 vx/vy/v/g
        val vx = v0; val vy = g * ct
        val vScale = 6f
        fun arrow(from: Offset, dx: Float, dy: Float, color: Color, label: String) {
            val to = Offset(from.x + dx, from.y + dy)
            drawLine(color, from, to, strokeWidth = 5f)
            val ang = kotlin.math.atan2(dy, dx)
            for (sgn in listOf(2.65, -2.65)) {
                drawLine(color, to, Offset(
                    to.x + (18 * kotlin.math.cos(ang + sgn)).toFloat(),
                    to.y + (18 * kotlin.math.sin(ang + sgn)).toFloat()), strokeWidth = 5f)
            }
            demoDrawText(textMeasurer, labelColor, label, topLeft = Offset(to.x + 14, to.y - 14))
        }
        arrow(ball, (vx * vScale).toFloat(), 0f, orange, "vx")
        if (vy > 0.3) arrow(ball, 0f, (vy * vScale).toFloat(), BLUE, "vy")
        arrow(ball, (vx * vScale).toFloat(), (vy * vScale).toFloat(), RED, "v")
        arrow(Offset(ball.x - 44, ball.y), 0f, 56f, GREEN, "g")
        // 落点 + 读数
        val land = pt(range, 0.0)
        drawCircle(GREEN, radius = 9f, center = Offset(land.x, groundY))
        demoDrawText(textMeasurer, labelColor, "落点 R=${"%.1f".format(range)}m",
            topLeft = Offset(land.x - 60, groundY + 18))
        val speed = sqrt(vx * vx + vy * vy)
        val angDeg = kotlin.math.atan2(vy, vx) * 180 / PI
        demoDrawText(textMeasurer, labelColor,
            "t=${"%.2f".format(ct)}s  x=${"%.1f".format(bx)}m  下落=${"%.1f".format(drop)}m  T=${"%.2f".format(tFall)}s",
            topLeft = Offset(8f, 8f))
        demoDrawText(textMeasurer, labelColor,
            "vx=${"%.1f".format(vx)}  vy=${"%.1f".format(vy)}  |v|=${"%.1f".format(speed)}m/s  偏角=${"%.0f".format(angDeg)}°",
            topLeft = Offset(8f, 44f))
            }
    }
}

// ---------------- 弹性碰撞 ----------------
@Composable
private fun CollisionCanvas(params: Map<String, Double>) {
    val t = animPhase()
    val m1 = params["m1"] ?: 2.0
    val m2 = params["m2"] ?: 1.0
    val v1 = params["v1"] ?: 3.0
    val v2 = params["v2"] ?: 0.0
    val v1p = ((m1 - m2) * v1 + 2 * m2 * v2) / (m1 + m2)
    val v2p = ((m2 - m1) * v2 + 2 * m1 * v1) / (m1 + m2)
    val textMeasurer = rememberTextMeasurer()
    val labelColor = MaterialTheme.colorScheme.onSurface
    Canvas(Modifier.fillMaxWidth().height(220.dp).padding(4.dp)) {
        // 设计坐标系 380 宽等比缩放：几何与文字同比例，真机密度下标签不重叠、不留大片空白
        val canvasScale = size.width / 380f
        withTransform({ scale(canvasScale, canvasScale, Offset.Zero) }) {
        val w = 380f; val h = size.height / canvasScale
        val cy = h / 2
        drawLine(Color.Gray, Offset(0f, cy + 40), Offset(w, cy + 40), strokeWidth = 2f)
        // 碰撞时刻取 t=0.5；之前按初速度运动，之后按碰后速度
        val period = 4.0
        val tt = t * period
        val x1: Float; val x2: Float
        if (tt < 2.0) {
            x1 = (w * 0.2 + v1 * tt * 40).toFloat()
            x2 = (w * 0.65 + v2 * tt * 40).toFloat()
        } else {
            val dt = tt - 2.0
            x1 = (w * 0.2 + v1 * 2.0 * 40 + v1p * dt * 40).toFloat()
            x2 = (w * 0.65 + v2 * 2.0 * 40 + v2p * dt * 40).toFloat()
        }
        drawCircle(BLUE, radius = (14 + m1 * 4).toFloat(), center = Offset(x1.coerceIn(20f, w - 20), cy))
        drawCircle(RED, radius = (14 + m2 * 4).toFloat(), center = Offset(x2.coerceIn(20f, w - 20), cy))
        demoDrawText(textMeasurer, labelColor, "碰前 v₁=${formatNum(v1)} v₂=${formatNum(v2)}  碰后 v₁'=${formatNum(v1p)} v₂'=${formatNum(v2p)}", topLeft = Offset(8f, 8f))
        demoDrawText(textMeasurer, labelColor, "动量守恒：m₁v₁+m₂v₂=${formatNum(m1 * v1 + m2 * v2)}", topLeft = Offset(8f, h - 24f))
            }
    }
}

// ---------------- 原电池：可点开关 + 电流表指针 + 电子/离子流动 + 实时读数 ----------------
@Composable
private fun GalvanicCanvas(params: Map<String, Double>) {
    val t = animPhase()
    var switchOn by remember { mutableStateOf(true) }
    val rExt = params["R"] ?: 5.0
    val rIn = params["r"] ?: 0.5
    val emf = 1.10
    val current = if (switchOn) emf / (rExt + rIn) else 0.0
    val textMeasurer = rememberTextMeasurer()
    val labelColor = MaterialTheme.colorScheme.onSurface
    var switchRect by remember { mutableStateOf(androidx.compose.ui.geometry.Rect.Zero) }
    Canvas(
        Modifier.fillMaxWidth().height(320.dp).padding(4.dp)
            .onSizeChanged { sz ->
                // 设计坐标（380 宽）算开关位置，再乘缩放换回像素供点击命中
                val scaleF = sz.width / 380f
                val h = sz.height / scaleF
                val wireY = h - 60 - 150 - 90
                val swX = 380f * 0.70f
                switchRect = androidx.compose.ui.geometry.Rect(
                    (swX - 30) * scaleF, (wireY - 24) * scaleF,
                    (swX + 30) * scaleF, (wireY + 24) * scaleF
                )
            }
            .pointerInput(Unit) {
                detectTapGestures { offset ->
                    if (switchRect.contains(offset)) switchOn = !switchOn
                }
            }
    ) {
        // 设计坐标系 380 宽等比缩放：几何与文字同比例，真机密度下标签不重叠、不留大片空白
        val canvasScale = size.width / 380f
        withTransform({ scale(canvasScale, canvasScale, Offset.Zero) }) {
        val w = 380f; val h = size.height / canvasScale
        val groundY = h - 60
        // 两个烧杯
        val leftX = w * 0.12f; val rightX = w * 0.58f; val bw = w * 0.3f; val bh = 150f
        drawRect(Color(0xFFDCE8FF), topLeft = Offset(leftX, groundY - bh), size = androidx.compose.ui.geometry.Size(bw, bh), style = Stroke(width = 3f))
        drawRect(Color(0xFFFFE8D6), topLeft = Offset(rightX, groundY - bh), size = androidx.compose.ui.geometry.Size(bw, bh), style = Stroke(width = 3f))
        // 电极：Zn（左）Cu（右）
        drawRect(Color.Gray, topLeft = Offset(leftX + 20, groundY - bh - 50), size = androidx.compose.ui.geometry.Size(18f, 90f))
        drawRect(Color(0xFFB87333), topLeft = Offset(rightX + bw - 38, groundY - bh - 50), size = androidx.compose.ui.geometry.Size(18f, 90f))
        demoDrawText(textMeasurer, labelColor, "Zn 极（负极）", topLeft = Offset(leftX, groundY - bh - 70))
        demoDrawText(textMeasurer, labelColor, "Cu 极（正极）", topLeft = Offset(rightX + bw - 90, groundY - bh - 70))
        demoDrawText(textMeasurer, labelColor, "ZnSO₄", topLeft = Offset(leftX + bw / 2 - 20, groundY - 30))
        demoDrawText(textMeasurer, labelColor, "CuSO₄", topLeft = Offset(rightX + bw / 2 - 20, groundY - 30))
        // 盐桥
        drawRect(Color.White, topLeft = Offset(w * 0.42f, groundY - bh - 20), size = androidx.compose.ui.geometry.Size(w * 0.16f, 26f), style = Stroke(width = 3f))
        demoDrawText(textMeasurer, labelColor, "盐桥", topLeft = Offset(w * 0.44f, groundY - bh - 44))
        // 导线：左电极 → 电流表 → 开关 → 右电极
        val wireY = groundY - bh - 90
        drawLine(Color.Black, Offset(leftX + 29, groundY - bh - 50), Offset(leftX + 29, wireY), strokeWidth = 3f)
        drawLine(Color.Black, Offset(leftX + 29, wireY), Offset(w * 0.38f, wireY), strokeWidth = 3f)
        drawLine(Color.Black, Offset(w * 0.62f, wireY), Offset(rightX + bw - 29, wireY), strokeWidth = 3f)
        drawLine(Color.Black, Offset(rightX + bw - 29, wireY), Offset(rightX + bw - 29, groundY - bh - 50), strokeWidth = 3f)
        // 电流表（圆形 + 指针，指针角随电流）
        val meterC = Offset(w * 0.5f, wireY)
        drawCircle(Color.White, radius = 26f, center = meterC, style = Stroke(width = 3f))
        val angle = (-60 + (current / 0.5 * 120).coerceIn(0.0, 120.0)) * PI / 180
        val nx = meterC.x + (20 * sin(angle)).toFloat()
        val ny = meterC.y - (20 * cos(angle)).toFloat()
        drawLine(RED, meterC, Offset(nx, ny), strokeWidth = 3f)
        demoDrawText(textMeasurer, labelColor, "A", topLeft = Offset(meterC.x - 5, meterC.y + 8))
        // 开关（可点区域，画在右侧导线中段；可点矩形由 onSizeChanged 同公式计算）
        val swX = w * 0.70f
        drawLine(Color.Black, Offset(swX - 30, wireY), Offset(swX - 8, wireY), strokeWidth = 3f)
        drawLine(Color.Black, Offset(swX + 8, wireY), Offset(swX + 30, wireY), strokeWidth = 3f)
        if (switchOn) {
            drawLine(GREEN, Offset(swX - 8, wireY), Offset(swX + 8, wireY), strokeWidth = 4f)
        } else {
            drawLine(RED, Offset(swX - 8, wireY), Offset(swX + 14, wireY - 16), strokeWidth = 4f)
        }
        demoDrawText(textMeasurer, labelColor, if (switchOn) "开关：闭合（点我断开）" else "开关：断开（点我闭合）", topLeft = Offset(swX - 60, wireY + 30))
        // 电子流动：开关闭合时沿导线移动的小圆点
        if (switchOn && current > 0) {
            for (i in 0 until 6) {
                val p = (t + i / 6f) % 1f
                val ex = leftX + 29 + p * (rightX + bw - 29 - (leftX + 29))
                drawCircle(BLUE, radius = 6f, center = Offset(ex, wireY))
            }
            // 离子移动：Zn²⁺ 离开 Zn 极，Cu²⁺ 移向 Cu 极
            for (i in 0 until 4) {
                val p = (t + i / 4f) % 1f
                drawCircle(GREEN, radius = 5f, center = Offset(leftX + 40 + p * (bw - 80), groundY - 60 - p * 40))
                drawCircle(AMBER, radius = 5f, center = Offset(rightX + bw - 40 - p * (bw - 80), groundY - 60 - p * 40))
            }
        }
        demoDrawText(textMeasurer, labelColor, "Zn → Zn²⁺ + 2e⁻（氧化）  Cu²⁺ + 2e⁻ → Cu（还原）", topLeft = Offset(8f, h - 44))
        demoDrawText(textMeasurer, labelColor, "电动势 1.10 V · 电流 I=${"%.2f".format(current)} A · 电子：Zn→Cu（外电路）", topLeft = Offset(8f, h - 22))
            }
    }
    Text(
        if (switchOn) "已接通：电流表指针偏转，电子从 Zn 极经导线流向 Cu 极，Zn²⁺ 进入溶液、Cu²⁺ 在 Cu 极得电子析出。"
        else "已断开：无电流，指针回零，电子与离子停止定向移动。点导线上的开关可重新接通。",
        style = MaterialTheme.typography.bodyMedium
    )
}

// ---------------- 分子：可拖动旋转的球棍模型（v9.2：旋转/缩放由 JSON 参数滑杆驱动） ----------------
@Composable
private fun MoleculeCanvas(model: DemoModel, params: Map<String, Double>) {
    var dragRot by remember { mutableStateOf(0f) }
    // 参数 rot（上方滑杆）+ 拖动偏移共同决定旋转角；scale 控制缩放
    val rotation = (((params["rot"] ?: 0.0) * PI / 180.0).toFloat() + dragRot)
    val scaleF = (params["scale"] ?: 1.0).toFloat()
    val textMeasurer = rememberTextMeasurer()
    val labelColor = MaterialTheme.colorScheme.onSurface
    Canvas(
        Modifier.fillMaxWidth().height(260.dp).padding(4.dp)
            .pointerInput(Unit) {
                detectDragGestures { change, dragAmount ->
                    change.consume()
                    dragRot += dragAmount.x * 0.01f
                }
            }
    ) {
        // 设计坐标系 380 宽等比缩放：几何与文字同比例，真机密度下标签不重叠、不留大片空白
        val canvasScale = size.width / 380f
        withTransform({ scale(canvasScale, canvasScale, Offset.Zero) }) {
        val w = 380f; val h = size.height / canvasScale
        val cx = w / 2; val cy = h / 2
        // 键
        model.data.bonds.forEach { bond ->
            if (bond.size >= 2) {
                val a = atomPos(model, bond[0], cx, cy, rotation, scaleF)
                val b = atomPos(model, bond[1], cx, cy, rotation, scaleF)
                if (a != null && b != null) drawLine(Color.Gray, a, b, strokeWidth = 5f)
            }
        }
        model.data.atoms.forEachIndexed { i, el ->
            val pos = atomPos(model, i, cx, cy, rotation, scaleF) ?: return@forEachIndexed
            val label = el.toString().trim('[', ']').split(",").firstOrNull()?.trim('"', ' ') ?: "?"
            val radius = 26f * scaleF
            drawCircle(BLUE, radius = radius, center = pos)
            demoDrawText(textMeasurer, labelColor, label, topLeft = Offset(pos.x - 8, pos.y - 10))
        }
        demoDrawText(textMeasurer, labelColor, "拖动可旋转分子 · 旋转 ${formatNum(rotation.toDouble())}° · 缩放 ${formatNum(scaleF.toDouble())}× · ${demoDisplayName(model.name)}", topLeft = Offset(8f, h - 24f))
            }
    }
    if (model.kind == "reaction") {
        val prog = (params["prog"] ?: 50.0) / 100.0
        if (prog > 0.3) model.data.phenomenon?.let { Text("现象：$it", style = MaterialTheme.typography.bodyMedium) }
        Text("反应进程 ${(prog * 100).toInt()}%（上方滑杆调节）", style = MaterialTheme.typography.bodySmall)
    }
}

private fun atomPos(model: DemoModel, idx: Int, cx: Float, cy: Float, rot: Float, scaleF: Float = 1f): Offset? {
    val el = model.data.atoms.getOrNull(idx) ?: return null
    return try {
        val arr = el.toString().trim('[', ']').split(",").map { it.trim() }
        val x = arr.getOrNull(1)?.toDoubleOrNull() ?: 0.0
        val y = arr.getOrNull(2)?.toDoubleOrNull() ?: 0.0
        val xr = x * cos(rot) - y * sin(rot)
        val yr = x * sin(rot) + y * cos(rot)
        Offset((cx + xr * 90 * scaleF).toFloat(), (cy + yr * 90 * scaleF).toFloat())
    } catch (e: Exception) {
        null
    }
}

// ---------------- 反应：阶段滑杆 + 粒子动画 + 方程式 ----------------
@Composable
private fun ReactionCanvas(model: DemoModel, params: Map<String, Double>) {
    val t = animPhase()
    // v9.2：反应进程由 JSON 参数 prog（%）驱动，不再用 phase 猜测
    val prog = ((params["prog"] ?: 50.0) / 100.0).toFloat()
    val textMeasurer = rememberTextMeasurer()
    val labelColor = MaterialTheme.colorScheme.onSurface
    Canvas(Modifier.fillMaxWidth().height(220.dp).padding(4.dp)) {
        // 设计坐标系 380 宽等比缩放：几何与文字同比例，真机密度下标签不重叠、不留大片空白
        val canvasScale = size.width / 380f
        withTransform({ scale(canvasScale, canvasScale, Offset.Zero) }) {
        val w = 380f; val h = size.height / canvasScale
        // 反应进度条
        drawRect(Color(0xFFE8ECF3), topLeft = Offset(20f, 30f), size = androidx.compose.ui.geometry.Size(w - 40, 14f))
        val progAnim = (prog + t * 0.02f).coerceIn(0f, 1f)
        drawRect(GREEN, topLeft = Offset(20f, 30f), size = androidx.compose.ui.geometry.Size((w - 40) * progAnim, 14f))
        // 碰撞粒子：数量随进度减少（反应物消耗）
        val n = (8 * (1 - progAnim)).toInt().coerceAtLeast(1)
        for (i in 0 until n) {
            val px = 40 + ((i * 67 + t * 120) % (w - 80)).toFloat()
            val py = 90 + (i % 3) * 40f
            drawCircle(if (i % 2 == 0) BLUE else RED, radius = 12f, center = Offset(px, py))
        }
        demoDrawText(textMeasurer, labelColor, Latex.renderMixed(model.formula), topLeft = Offset(20f, h - 30))
        demoDrawText(textMeasurer, labelColor, "反应进度 ${(progAnim * 100).toInt()}% · 反应物粒子 ${n} 个", topLeft = Offset(20f, 60f))
            }
    }
    Text("拖动上方滑杆改变反应阶段，粒子数与进度条实时变化。", style = MaterialTheme.typography.bodySmall)
}

// ---------------- 图解：阶段切换（phases 列表） ----------------
@Composable
private fun DiagramCanvas(model: DemoModel, params: Map<String, Double>) {
    val phases = model.data.phases
    val phaseIdx = if (phases.isNotEmpty()) {
        ((params["phase"] ?: 2.0).toInt()).coerceIn(0, phases.size - 1)
    } else 0
    val t = animPhase()
    val textMeasurer = rememberTextMeasurer()
    val labelColor = MaterialTheme.colorScheme.onSurface
    Canvas(Modifier.fillMaxWidth().height(220.dp).padding(4.dp)) {
        // 设计坐标系 380 宽等比缩放：几何与文字同比例，真机密度下标签不重叠、不留大片空白
        val canvasScale = size.width / 380f
        withTransform({ scale(canvasScale, canvasScale, Offset.Zero) }) {
        val w = 380f; val h = size.height / canvasScale
        // 阶段节点：横向排列，当前阶段高亮并有脉动圆
        val n = phases.size.coerceAtLeast(1)
        for (i in 0 until n) {
            val cx = w * (i + 0.5f) / n
            val cy = h / 2
            val r = if (i == phaseIdx) 24f + 4f * sin(t * 6.28f) else 20f
            if (i < n - 1) {
                drawLine(Color.Gray, Offset(cx + r + 4f, cy), Offset(w * (i + 1.5f) / n - 24f, cy), strokeWidth = 2f)
            }
            drawCircle(if (i == phaseIdx) BLUE else Color.Gray, radius = r, center = Offset(cx, cy))
            val num = textMeasurer.measure("${i + 1}",
                style = TextStyle(color = Color.White, fontSize = (14f / (density * fontScale)).sp))
            drawText(num, topLeft = Offset(cx - num.size.width / 2f, cy - num.size.height / 2f))
        }
        demoDrawText(textMeasurer, labelColor, "阶段 ${phaseIdx + 1}/${n}", topLeft = Offset(8f, 12f))
            }
    }
    if (phases.isNotEmpty()) {
        Text("当前：${phases[phaseIdx]}", style = MaterialTheme.typography.bodyMedium)
        Text(model.data.readout?.replace("{{phaseName}}", phases[phaseIdx]) ?: "", style = MaterialTheme.typography.bodySmall)
    } else {
        Text(model.desc, style = MaterialTheme.typography.bodyMedium)
    }
}

// ---------------- 通用物理/数学仿真：按 sim 名分发，兜底为参数驱动的动态画布 ----------------
@Composable
private fun GenericSimCanvas(model: DemoModel, params: Map<String, Double>) {
    val t = animPhase()
    val textMeasurer = rememberTextMeasurer()
    val labelColor = MaterialTheme.colorScheme.onSurface
    val sim = model.data.sim ?: model.kind
    Canvas(Modifier.fillMaxWidth().height(260.dp).padding(4.dp)) {
        // 设计坐标系 380 宽等比缩放：几何与文字同比例，真机密度下标签不重叠、不留大片空白
        val canvasScale = size.width / 380f
        withTransform({ scale(canvasScale, canvasScale, Offset.Zero) }) {
        val w = 380f; val h = size.height / canvasScale
        val cx = w / 2; val cy = h / 2
        when (sim) {
            "freefall", "mech-energy" -> {
                val hgt = params["h"] ?: 20.0
                val fallT = sqrt(2 * hgt / 9.8)
                val tt = (t * fallT).coerceAtMost(fallT)
                val fallen = 0.5 * 9.8 * tt * tt
                val scaleY = (h - 60) / hgt.coerceAtLeast(1.0)
                val by = (30 + minOf(fallen, hgt) * scaleY).toFloat()
                drawLine(Color.Gray, Offset(0f, h - 30f), Offset(w, h - 30f), strokeWidth = 2f)
                drawLine(BLUE, Offset(cx, 30f), Offset(cx, by), strokeWidth = 2f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(10f, 8f)))
                drawCircle(RED, radius = 12f, center = Offset(cx, by))
                demoDrawText(textMeasurer, labelColor, "h=${formatNum(hgt)}m · t=${"%.2f".format(tt)}s / 落地 ${"%.2f".format(fallT)}s", topLeft = Offset(8f, 8f))
            }
            "uniformly-acc", "friction" -> {
                val a = params["a"] ?: params["mu"] ?: 2.0
                val x = (30f + (t * 12f * a.coerceAtLeast(0.2).toFloat()) % (w - 100f)).toFloat()
                drawLine(Color.Gray, Offset(12f, cy + 22f), Offset(w - 12f, cy + 22f), strokeWidth = 2f)
                drawRect(BLUE, topLeft = Offset(x, cy - 18f), size = androidx.compose.ui.geometry.Size(52f, 18f))
                drawLine(RED, Offset(x + 52f, cy - 9f), Offset(x + 52f + (14f + a.toFloat() * 8f), cy - 9f), strokeWidth = 3f)
                demoDrawText(textMeasurer, labelColor, if (sim == "friction") "摩擦力与运动方向相反" else "匀加速：v 随时间均匀增大", topLeft = Offset(8f, 8f))
            }
            "hooke", "harmonic" -> {
                val amp = ((params["A"] ?: params["x"] ?: 0.2) * 40).toFloat()
                val off = (sin(t * 2f * 6.28f) * amp)
                val bx = cx + off
                val springPath = Path()
                springPath.moveTo(16f, cy)
                for (i in 0..8) {
                    val sx = 16f + i * (bx - 36f) / 8f
                    val sy = cy + (if (i % 2 == 0) -12f else 12f)
                    springPath.lineTo(sx, sy)
                }
                springPath.lineTo(bx - 20f, cy)
                drawPath(springPath, Color.Gray, style = Stroke(width = 2f))
                drawRect(BLUE, topLeft = Offset(bx - 20f, cy - 18f), size = androidx.compose.ui.geometry.Size(40f, 36f))
                demoDrawText(textMeasurer, labelColor, "弹簧振子：F = −kx，x 随时间正弦变化", topLeft = Offset(8f, 8f))
            }
            "series", "parallel", "transformer", "ac" -> {
                drawRect(Color.Black, topLeft = Offset(30f, 40f), size = androidx.compose.ui.geometry.Size(w - 60, h - 100), style = Stroke(width = 3f))
                for (i in 0 until 8) {
                    val p = (t + i / 8f) % 1f
                    val per = (w - 60) * 2 + (h - 100) * 2
                    val d = p * per
                    val pos = rectPos(d, 30f, 40f, w - 60, h - 100)
                    drawCircle(AMBER, radius = 7f, center = pos)
                }
                val rTot = when (sim) {
                    "series" -> (params["R1"] ?: 5.0) + (params["R2"] ?: 10.0)
                    "parallel" -> { val a = params["R1"] ?: 5.0; val b = params["R2"] ?: 10.0; a * b / (a + b) }
                    else -> (params["R1"] ?: 5.0)
                }
                demoDrawText(textMeasurer, labelColor, "总电阻 R=${"%.1f".format(rTot)} Ω（${when (sim) { "series" -> "串联 R=R₁+R₂"; "parallel" -> "并联 1/R=1/R₁+1/R₂"; "transformer" -> "变压器 U₁/U₂=n₁/n₂"; else -> "交流电 u=Uₘ·sin(ωt)" } }）", topLeft = Offset(8f, 12f))
            }
            "ideal-gas", "thermo1" -> {
                val px0 = cx - 60
                drawRect(Color.Gray, topLeft = Offset(px0, 34f), size = androidx.compose.ui.geometry.Size(120f, 96f), style = Stroke(width = 2f))
                val py = 44f + ((params["n"] ?: 1.0) * 8).toFloat()
                drawRect(Color.Gray, topLeft = Offset(px0, py), size = androidx.compose.ui.geometry.Size(120f, 8f))
                for (k in 0 until 5) {
                    val mx = px0 + 14f + (k * 19f) % 92f + (sin(t * 2f + k.toFloat()) * 3f).toFloat()
                    val my = py + 16f + (k * 11f) % 50f
                    drawCircle(BLUE, radius = 4f, center = Offset(mx, my))
                }
                demoDrawText(textMeasurer, labelColor, "气缸 · 活塞 · 气体分子", topLeft = Offset(8f, 12f))
            }
            "decay" -> {
                for (i in 0 until 6) {
                    val frac = 0.5.pow(i.toDouble())
                    val hgt = (frac * 90).toFloat()
                    val x = cx - 90 + i * 32
                    drawRect(BLUE, topLeft = Offset(x, h - 30f - hgt), size = androidx.compose.ui.geometry.Size(22f, hgt))
                    demoDrawText(textMeasurer, labelColor, "${i}T", topLeft = Offset(x, h - 24f))
                }
                demoDrawText(textMeasurer, labelColor, "每过一个半衰期，剩余核数减半", topLeft = Offset(8f, 12f))
            }
            "newton2" -> {
                val f = params["F"] ?: 10.0; val m = params["m"] ?: 2.0
                val a = f / m
                val x = (30 + (t * a * 40) % (w - 120)).toFloat()
                drawRect(BLUE, topLeft = Offset(x, cy - 30), size = androidx.compose.ui.geometry.Size(60f, 60f))
                drawLine(RED, Offset(x + 60, cy), Offset(x + 60 + (f * 3).toFloat(), cy), strokeWidth = 4f)
                demoDrawText(textMeasurer, labelColor, "F=${formatNum(f)}N m=${formatNum(m)}kg a=F/m=${"%.1f".format(a)} m/s²", topLeft = Offset(8f, 12f))
            }
            "centripetal", "kepler", "satellite" -> {
                val r = minOf(w, h) * 0.32f
                drawCircle(Color.Gray, radius = r, center = Offset(cx, cy), style = Stroke(width = 2f))
                val ang = t * 6.28f
                val bx = cx + r * cos(ang); val by = cy + r * sin(ang)
                drawCircle(Color(0xFFF5A524), radius = 22f, center = Offset(cx, cy))
                drawCircle(BLUE, radius = 14f, center = Offset(bx, by))
                drawLine(RED, Offset(cx, cy), Offset(bx, by), strokeWidth = 2f)
                demoDrawText(textMeasurer, labelColor, "轨道运动 · 角速度恒定（示意）", topLeft = Offset(8f, 12f))
            }
            "efield", "efield-lines", "bfield", "lorentz" -> {
                for (i in 0 until 5) {
                    for (j in 0 until 4) {
                        val px = 40f + i * (w - 80) / 4
                        val py = 50f + j * (h - 100) / 3
                        val dir = atan2f(cy - py, cx - px)
                        val len = 26f
                        drawLine(BLUE, Offset(px, py), Offset(px + len * cos(dir), py + len * sin(dir)), strokeWidth = 3f)
                    }
                }
                drawCircle(RED, radius = 16f, center = Offset(cx, cy))
                demoDrawText(textMeasurer, labelColor, "点电荷场：箭头为场强方向，离电荷越近越密（示意）", topLeft = Offset(8f, 12f))
            }
            "current", "ohm", "power" -> {
                drawRect(Color.Gray, topLeft = Offset(30f, 40f), size = androidx.compose.ui.geometry.Size(w - 60, h - 100), style = Stroke(width = 3f))
                for (i in 0 until 8) {
                    val p = (t + i / 8f) % 1f
                    val per = (w - 60) * 2 + (h - 100) * 2
                    val d = p * per
                    val pos = rectPos(d, 30f, 40f, w - 60, h - 100)
                    drawCircle(AMBER, radius = 7f, center = pos)
                }
                val v = params["V"] ?: params["U"] ?: 6.0
                val r = params["R"] ?: 3.0
                demoDrawText(textMeasurer, labelColor, "I=U/R=${"%.2f".format(v / r)} A（U=${formatNum(v)}V，R=${formatNum(r)}Ω）", topLeft = Offset(8f, 12f))
            }
            "lens", "lens-concave", "reflection", "refraction", "total-reflection" -> {
                drawLine(Color.Gray, Offset(cx, 20f), Offset(cx, h - 20), strokeWidth = 3f)
                drawLine(BLUE, Offset(20f, cy - 60), Offset(cx, cy), strokeWidth = 3f)
                drawLine(BLUE, Offset(cx, cy), Offset(w - 20, cy + 60), strokeWidth = 3f)
                drawLine(GREEN, Offset(20f, cy + 40), Offset(cx, cy), strokeWidth = 2f)
                drawLine(GREEN, Offset(cx, cy), Offset(w - 20, cy - 40), strokeWidth = 2f)
                demoDrawText(textMeasurer, labelColor, "光线追迹示意：入射光经透镜/界面偏折", topLeft = Offset(8f, 12f))
            }
            "sound", "standing-wave" -> {
                val path = Path()
                var x = 0f
                while (x <= w) {
                    val y = cy + (sin((x / w * 6.28 * 2 + t * 6.28).toDouble()) * 50).toFloat()
                    if (x == 0f) path.moveTo(x, y) else path.lineTo(x, y)
                    x += 4f
                }
                drawPath(path, BLUE, style = Stroke(width = 3f))
                demoDrawText(textMeasurer, labelColor, "波形实时传播（示意）", topLeft = Offset(8f, 12f))
            }
            "pv", "adiabatic", "carnot" -> {
                val path = Path()
                var x = 0f
                while (x <= w - 40) {
                    val px = 40 + x
                    val py = h - 40 - (2000 / (x + 40)).toFloat()
                    if (x == 0f) path.moveTo(px, py) else path.lineTo(px, py)
                    x += 4f
                }
                drawPath(path, BLUE, style = Stroke(width = 3f))
                demoDrawText(textMeasurer, labelColor, "p-V 图：等温线 pV=C（示意）", topLeft = Offset(8f, 12f))
            }
            "conic", "solid", "vector", "chart" -> {
                // v9.2：按 kind/type/shape 分发真实几何图形，不再共用旋转线框
                when (model.kind) {
                    "conic" -> {
                        when (model.data.type) {
                            "ellipse", "ellipse-line" -> {
                                val a = (params["a"] ?: 3.0).toFloat()
                                val b = (params["b"] ?: 2.0).toFloat()
                                drawCircle(BLUE, radius = 1f, center = Offset(cx, cy)) // 占位锚点
                                drawOval(BLUE, topLeft = Offset(cx - a * 22, cy - b * 22), size = androidx.compose.ui.geometry.Size(a * 44, b * 44))
                                val c = sqrt(maxOf(a * a - b * b, 0f))
                                drawCircle(RED, radius = 5f, center = Offset(cx - c * 22, cy))
                                drawCircle(RED, radius = 5f, center = Offset(cx + c * 22, cy))
                                demoDrawText(textMeasurer, labelColor, "椭圆 a=${formatNum(a.toDouble())} b=${formatNum(b.toDouble())} c=√(a²−b²)=${formatNum(c.toDouble())}", topLeft = Offset(8f, 12f))
                            }
                            "hyperbola" -> {
                                val a = (params["a"] ?: 2.0).toFloat()
                                val b = (params["b"] ?: 1.0).toFloat()
                                val pathL = Path(); val pathR = Path()
                                var y = -4.0
                                while (y <= 4.0) {
                                    val x = a * sqrt(1 + (y * y) / (b * b))
                                    val py = (cy - y * 22).toFloat()
                                    if (y == -4.0) { pathL.moveTo((cx - x * 22).toFloat(), py); pathR.moveTo((cx + x * 22).toFloat(), py) }
                                    else { pathL.lineTo((cx - x * 22).toFloat(), py); pathR.lineTo((cx + x * 22).toFloat(), py) }
                                    y += 0.1
                                }
                                drawPath(pathL, BLUE, style = Stroke(width = 3f))
                                drawPath(pathR, BLUE, style = Stroke(width = 3f))
                                demoDrawText(textMeasurer, labelColor, "双曲线：渐近线 y=±${formatNum((b / a).toDouble())}x", topLeft = Offset(8f, 12f))
                            }
                            "parabola-up", "parabola-focus" -> {
                                val p = (params["p"] ?: 2.0)
                                val path = Path()
                                var x = -6.0
                                while (x <= 6.0) {
                                    val y = (x * x) / (2 * p)
                                    val px = (cx + x * 22).toFloat()
                                    val py = (cy - y * 22 + 30).toFloat()
                                    if (x == -6.0) path.moveTo(px, py) else path.lineTo(px, py)
                                    x += 0.1
                                }
                                drawPath(path, BLUE, style = Stroke(width = 3f))
                                drawCircle(RED, radius = 5f, center = Offset(cx, (cy - p / 2 * 22 + 30).toFloat()))
                                demoDrawText(textMeasurer, labelColor, "抛物线 x²=2py，焦点 F(0, p/2)，p=${formatNum(p)}", topLeft = Offset(8f, 12f))
                            }
                            "circle-std" -> {
                                val r = (params["r"] ?: 3.0).toFloat()
                                val a = (params["a"] ?: 0.0).toFloat()
                                val b = (params["b"] ?: 0.0).toFloat()
                                drawCircle(BLUE, radius = r * 22, center = Offset(cx + a * 22, cy - b * 22), style = Stroke(width = 3f))
                                drawCircle(RED, radius = 5f, center = Offset(cx + a * 22, cy - b * 22))
                                demoDrawText(textMeasurer, labelColor, "圆 (x−a)²+(y−b)²=r²，圆心(${formatNum(a.toDouble())}, ${formatNum(b.toDouble())})，r=${formatNum(r.toDouble())}", topLeft = Offset(8f, 12f))
                            }
                            else -> {
                                demoDrawText(textMeasurer, labelColor, "${demoDisplayName(model.name)}：拖动滑杆看曲线变化", topLeft = Offset(8f, 12f))
                            }
                        }
                    }
                    "solid" -> {
                        val r = (params["r"] ?: 2.0).toFloat()
                        val hgt = (params["h"] ?: 4.0).toFloat()
                        when (model.data.shape) {
                            "cuboid" -> {
                                drawRect(BLUE, topLeft = Offset(cx - 40, cy - 28), size = androidx.compose.ui.geometry.Size(80f, 56f), style = Stroke(width = 2f))
                                drawRect(BLUE, topLeft = Offset(cx - 16, cy - 48), size = androidx.compose.ui.geometry.Size(80f, 56f), style = Stroke(width = 1.5f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(10f, 8f))))
                                demoDrawText(textMeasurer, labelColor, "长方体（虚线为隐藏棱）", topLeft = Offset(8f, 12f))
                            }
                            "cylinder-unfold" -> {
                                drawRect(BLUE, topLeft = Offset(cx - 60, cy - 30), size = androidx.compose.ui.geometry.Size(120f, 60f), style = Stroke(width = 2f))
                                drawCircle(BLUE, radius = 13f, center = Offset(cx - 73, cy), style = Stroke(width = 1.5f))
                                drawCircle(BLUE, radius = 13f, center = Offset(cx + 73, cy), style = Stroke(width = 1.5f))
                                demoDrawText(textMeasurer, labelColor, "圆柱侧面展开：长方形长 2πr、宽 h", topLeft = Offset(8f, 12f))
                            }
                            "sphere-section" -> {
                                drawCircle(BLUE, radius = r * 16, center = Offset(cx, cy), style = Stroke(width = 2f))
                                drawLine(RED, Offset(cx - r * 12, cy - 20), Offset(cx + r * 12, cy - 20), strokeWidth = 2f)
                                demoDrawText(textMeasurer, labelColor, "球的截面：截面圆半径 r=√(R²−d²)", topLeft = Offset(8f, 12f))
                            }
                            "pyramid-quad", "pyramid-tri" -> {
                                val apex = Offset(cx, cy - 58)
                                drawLine(BLUE, apex, Offset(cx - 50, cy + 30), strokeWidth = 2f)
                                drawLine(BLUE, apex, Offset(cx + 50, cy + 30), strokeWidth = 2f)
                                drawLine(BLUE, Offset(cx - 50, cy + 30), Offset(cx + 50, cy + 30), strokeWidth = 2f)
                                drawLine(BLUE, Offset(cx + 50, cy + 30), Offset(cx + 66, cy + 8), strokeWidth = 2f)
                                drawLine(BLUE, Offset(cx + 66, cy + 8), Offset(cx - 34, cy + 8), strokeWidth = 2f)
                                drawLine(BLUE, Offset(cx - 34, cy + 8), Offset(cx - 50, cy + 30), strokeWidth = 2f)
                                demoDrawText(textMeasurer, labelColor, "${demoDisplayName(model.name)}：V=Sh/3", topLeft = Offset(8f, 12f))
                            }
                            else -> {
                                drawRect(BLUE, topLeft = Offset(cx - 40, cy - 40), size = androidx.compose.ui.geometry.Size(80f, 80f), style = Stroke(width = 2f))
                                demoDrawText(textMeasurer, labelColor, "${demoDisplayName(model.name)}：r=${formatNum(r.toDouble())} h=${formatNum(hgt.toDouble())}", topLeft = Offset(8f, 12f))
                            }
                        }
                    }
                    "vector" -> {
                        val ax = (params["ax"] ?: 2.0).toFloat()
                        val ay = (params["ay"] ?: 1.0).toFloat()
                        val bx = (params["bx"] ?: 1.0).toFloat()
                        val by = (params["by"] ?: 2.0).toFloat()
                        val o = Offset(cx - 50, cy + 40)
                        val aEnd = Offset(o.x + ax * 18f, o.y - ay * 18f)
                        val bEnd = Offset(o.x + bx * 18f, o.y - by * 18f)
                        drawLine(BLUE, o, aEnd, strokeWidth = 3f)
                        drawLine(RED, o, bEnd, strokeWidth = 3f)
                        demoDrawText(textMeasurer, labelColor, "a", topLeft = Offset(aEnd.x + 8f, aEnd.y - 8f))
                        demoDrawText(textMeasurer, labelColor, "b", topLeft = Offset(bEnd.x + 8f, bEnd.y - 8f))
                        when (model.data.type) {
                            "add" -> {
                                val sEnd = Offset(o.x + (ax + bx) * 18f, o.y - (ay + by) * 18f)
                                drawLine(GREEN, o, sEnd, strokeWidth = 3f)
                                demoDrawText(textMeasurer, labelColor, "a+b=(${formatNum((ax + bx).toDouble())}, ${formatNum((ay + by).toDouble())})", topLeft = Offset(8f, 12f))
                            }
                            "dot", "angle" -> {
                                val dot = ax * bx + ay * by
                                val la = sqrt(ax * ax + ay * ay); val lb = sqrt(bx * bx + by * by)
                                val theta = Math.toDegrees(acos((dot / maxOf(la * lb, 0.01f)).toDouble().coerceIn(-1.0, 1.0)))
                                demoDrawText(textMeasurer, labelColor, "a·b=${formatNum(dot.toDouble())}，θ=${formatNum(theta)}°", topLeft = Offset(8f, 12f))
                            }
                            "collinear" -> {
                                val lam = params["k"] ?: 2.0
                                demoDrawText(textMeasurer, labelColor, "b=λa，λ=${formatNum(lam)}，${if (lam > 0) "同向" else "反向"}", topLeft = Offset(8f, 12f))
                            }
                            else -> demoDrawText(textMeasurer, labelColor, "${demoDisplayName(model.name)}", topLeft = Offset(8f, 12f))
                        }
                    }
                    "chart" -> {
                        when (model.data.type) {
                            "scatter" -> {
                                val rr = params["r"] ?: 0.8
                                val n = (params["n"] ?: 20.0).toInt()
                                for (i in 0 until n) {
                                    val xv = i.toDouble() / maxOf(n - 1, 1) * 8 - 4
                                    val yv = rr * xv + (1 - abs(rr)) * sin(i * 2.7) * 2
                                    drawCircle(BLUE, radius = 4f, center = Offset(cx + (xv * 26).toFloat(), cy - (yv * 22).toFloat()))
                                }
                                demoDrawText(textMeasurer, labelColor, "散点图：r=${formatNum(rr)}，${if (rr > 0.3) "正相关" else if (rr < -0.3) "负相关" else "几乎不相关"}", topLeft = Offset(8f, 12f))
                            }
                            "regression" -> {
                                val b = params["b"] ?: 0.8; val a = params["a"] ?: 0.0
                                for (i in 0 until 12) {
                                    val xv = i * 0.7 - 4
                                    val yv = b * xv + a + sin(i * 1.9) * 0.6
                                    drawCircle(BLUE, radius = 4f, center = Offset(cx + (xv * 26).toFloat(), cy - (yv * 22).toFloat()))
                                }
                                drawLine(RED, Offset(cx - 104f, cy - ((b * -4 + a) * 22).toFloat()), Offset(cx + 104f, cy - ((b * 4 + a) * 22).toFloat()), strokeWidth = 2f)
                                demoDrawText(textMeasurer, labelColor, "回归直线 ŷ=${formatNum(b)}x+${formatNum(a)}", topLeft = Offset(8f, 12f))
                            }
                            "arith" -> {
                                val a1 = params["a1"] ?: 1.0; val d = params["d"] ?: 1.0
                                val n = (params["n"] ?: 5.0).toInt()
                                var total = 0.0
                                for (i in 0 until n) {
                                    val term = a1 + i * d; total += term
                                    val hh = (term * 24).toFloat()
                                    val x = cx - n * 14f + i * 28f
                                    drawRect(BLUE, topLeft = Offset(x, cy - hh), size = androidx.compose.ui.geometry.Size(20f, hh.coerceAtLeast(2f)))
                                }
                                demoDrawText(textMeasurer, labelColor, "等差数列前 $n 项和 Sₙ=${formatNum(total)}", topLeft = Offset(8f, 12f))
                            }
                            "median" -> {
                                drawLine(RED, Offset(cx, 30f), Offset(cx, cy), strokeWidth = 2f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(10f, 8f)))
                                demoDrawText(textMeasurer, labelColor, "中位数：左右面积各半处（红虚线）", topLeft = Offset(8f, 12f))
                            }
                            else -> demoDrawText(textMeasurer, labelColor, "${demoDisplayName(model.name)}", topLeft = Offset(8f, 12f))
                        }
                    }
                    else -> {
                        demoDrawText(textMeasurer, labelColor, "${demoDisplayName(model.name)}：滑杆调参数实时变化", topLeft = Offset(8f, 12f))
                    }
                }
            }
            else -> {
                // 兜底通用动态画布：参数驱动的振荡点 + 读数，绝不只画静态小球
                val p0 = params.values.firstOrNull() ?: 1.0
                for (i in 0 until 5) {
                    val px = 40f + i * (w - 80) / 4
                    val py = cy + (sin((t * 6.28 + i).toDouble()) * 40 * p0).toFloat()
                    drawCircle(if (i % 2 == 0) BLUE else GREEN, radius = 12f, center = Offset(px, py))
                }
                demoDrawText(textMeasurer, labelColor, "${demoDisplayName(model.name)}", topLeft = Offset(8f, 12f))
            }
        }
        demoDrawText(textMeasurer, labelColor, Latex.renderMixed(model.formula), topLeft = Offset(8f, h - 24f))
            }
    }
    val readout = buildString {
        model.params.forEach { p ->
            append("${p.label}=${formatNum(params[p.k] ?: p.def)}  ")
        }
    }
    if (readout.isNotBlank()) Text(readout, style = MaterialTheme.typography.bodyMedium)
}

private fun atan2f(y: Float, x: Float): Float = kotlin.math.atan2(y, x)

private fun rectPos(d: Float, x: Float, y: Float, w: Float, h: Float): Offset {
    val top = w; val right = w + h; val bottom = 2 * w + h
    return when {
        d < top -> Offset(x + d, y)
        d < right -> Offset(x + w, y + (d - top))
        d < bottom -> Offset(x + w - (d - right), y + h)
        else -> Offset(x, y + h - (d - bottom))
    }
}
