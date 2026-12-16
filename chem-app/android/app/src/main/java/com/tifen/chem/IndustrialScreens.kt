package com.tifen.chem

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.statusBarsPadding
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
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameMillis
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import com.tifen.chem.gl3d.GlCamera
import com.tifen.chem.gl3d.GlFullscreenDialog
import com.tifen.chem.gl3d.GlSceneView
import com.tifen.chem.gl3d.MeshLod
import com.tifen.chem.gl3d.buildIndustrialScene
import com.tifen.chem.gl3d.industrialFitWidth
import com.tifen.chem.gl3d.industrialThemeFromFlow
import kotlin.math.max
import kotlin.math.min

/**
 * 工业反应专区（lane11）：主题列表 + 近十年高考工业流程题（真题/模拟、年份、省份筛选），
 * 详情流程节点逐步点亮、小问答案展开；3D 全过程逐步生成（播放/暂停/步进/调速），
 * 帧率上限与画质档联动（AppSettings）；3D 下方分步详情卡呈现仪器作用/步骤/产物/
 * 考场可能问题分析，模型上只留简标。
 */

// ---------- 播放状态（3D 与下方节点/详情卡共享，逐步点亮同步） ----------

class IndustrialPlayback {
    var step by mutableIntStateOf(0)
    var frac by mutableFloatStateOf(0f)
    var playing by mutableStateOf(false)
    var speed by mutableFloatStateOf(1f)

    fun goTo(index: Int, total: Int) {
        step = index.coerceIn(0, max(total - 1, 0))
        frac = 0f
    }

    fun restart() {
        step = 0; frac = 0f; playing = true
    }

    fun progress(total: Int): Float =
        if (total <= 0) 0f else ((step + frac) / total).coerceIn(0f, 1f)
}

/** 粒子/动画时钟：播放时按速度推进，暂停时冻结（省电且画面不乱跳）。 */
@Composable
private fun rememberPlaybackTime(playing: Boolean, autoRotate: Boolean, speed: Float): Float {
    var time by remember { mutableFloatStateOf(0f) }
    LaunchedEffect(playing, autoRotate, speed) {
        if (!playing && !autoRotate) return@LaunchedEffect
        var last = -1L
        var lastEmit = -1L
        var pending = 0f
        while (true) {
            withFrameMillis { frame ->
                if (last >= 0) {
                    pending += (frame - last) / 1000f * if (playing) speed else 1f
                    // 状态更新封顶约 60fps，时间按真实 dt 累计连续不跳变
                    if (frame - lastEmit >= 15L) {
                        lastEmit = frame
                        time += pending
                        pending = 0f
                    }
                } else lastEmit = frame
                last = frame
            }
        }
    }
    return time
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun IndustrialPlayer(theme: IndustrialTheme, playback: IndustrialPlayback) {
    val context = LocalContext.current
    val steps = theme.steps.ifEmpty {
        listOf(IndustrialStep(title = theme.title, apparatus = theme.title))
    }
    val n = steps.size
    val preset = AppSettings.effectivePreset()
    // 后台构建工业场景，不堵主线程（与实验 3D 同一闪退修复）
    val sceneState = androidx.compose.runtime.produceState<com.tifen.chem.gl3d.GlScene?>(
        null, theme.id, preset, steps.size
    ) {
        value = null
        value = try {
            kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.Default) {
                MeshLod.factor = preset.lodFactor
                buildIndustrialScene(theme)
            }
        } catch (t: Throwable) { null }
    }
    val scene = sceneState.value
    var yaw by remember(theme.id) { mutableFloatStateOf(0.42f) }
    var pitch by remember(theme.id) { mutableFloatStateOf(0.4f) }
    var zoom by remember(theme.id) { mutableFloatStateOf(1f) }
    var panTarget by remember(theme.id) { mutableStateOf(Vec3(0f, 0f, 0f)) }
    var showLabels by remember { mutableStateOf(true) }
    var autoRotate by remember { mutableStateOf(false) }
    var fullscreen by remember { mutableStateOf(false) }
    val time = rememberPlaybackTime(playback.playing, autoRotate, playback.speed)

    // 丝滑步进：每步约 2.8 秒（1×），帧驱动推进 frac，步间无跳变
    LaunchedEffect(playback.playing, playback.speed, n) {
        if (!playback.playing) return@LaunchedEffect
        var last = -1L
        while (playback.playing) {
            withFrameMillis { frame ->
                if (last >= 0) {
                    val dt = (frame - last) / 1000f
                    playback.frac += dt * playback.speed / 2.8f
                    if (playback.frac >= 1f) {
                        if (playback.step < n - 1) {
                            playback.step += 1
                            playback.frac = 0f
                        } else {
                            playback.frac = 1f
                            playback.playing = false
                        }
                    }
                }
                last = frame
            }
        }
    }

    val currentStep = steps[playback.step.coerceIn(0, n - 1)]
    val progress = playback.progress(n)

    val canvas: @Composable (Modifier) -> Unit = { modifier ->
        if (scene == null) {
            Box(modifier.background(Color(0xFF031A21)), contentAlignment = Alignment.Center) {
                Text("3D 全过程加载中…", color = Color.White, fontSize = 14.sp,
                    fontWeight = FontWeight.Bold)
            }
        } else GlSceneView(
            scene = scene,
            yaw = yaw + if (autoRotate) time * 0.3f else 0f,
            pitch = pitch,
            distance = 11.5f / zoom.coerceIn(0.4f, 3.2f),
            target = Vec3(panTarget.x, 0.05f + panTarget.y, panTarget.z),
            time = time, progress = progress, amount = 18f,
            activeIndex = playback.step, showLabels = showLabels,
            liquidHex = currentStep.colorHex,
            heating = currentStep.particle in listOf("flame", "sparks"),
            modifier = modifier, fitWidth = industrialFitWidth(theme),
            onRotate = { dx, dy ->
                if (autoRotate) { yaw += time * 0.3f; autoRotate = false }
                yaw += dx * 0.011f
                pitch = (pitch + dy * 0.009f).coerceIn(-0.25f, 1.25f)
            },
            onZoom = { factor -> zoom = (zoom * factor).coerceIn(0.55f, 2.8f) },
            onPan = { dx, dy ->
                val cam = GlCamera(yaw, pitch, 10f)
                val k = 0.012f / zoom
                panTarget = panTarget - cam.right() * (dx * k) + cam.up() * (dy * k)
            }
        )
    }

    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Box(
            Modifier.fillMaxWidth().height(400.dp).clip(RoundedCornerShape(26.dp))
                .background(Brush.linearGradient(listOf(Color(0xFF031A21), Color(0xFF05383D))))
        ) {
            if (!fullscreen) canvas(Modifier.fillMaxSize())
            Column(
                Modifier.padding(12.dp).clip(RoundedCornerShape(14.dp))
                    .background(Color.Black.copy(alpha = 0.42f))
                    .padding(horizontal = 12.dp, vertical = 8.dp)
            ) {
                Text(
                    theme.title, color = Color.White, fontSize = 17.sp,
                    fontWeight = FontWeight.ExtraBold, maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
                Text(
                    "真 3D 全过程 · 模型简标，详情见下方分步卡",
                    color = Palette.Mint, fontSize = 12.sp, fontWeight = FontWeight.Bold,
                    maxLines = 1, overflow = TextOverflow.Ellipsis
                )
            }
            Box(
                Modifier.align(Alignment.TopEnd).padding(12.dp).clip(CircleShape)
                    .background(Color.Black.copy(alpha = 0.5f))
                    .clickable { fullscreen = true }
                    .padding(horizontal = 14.dp, vertical = 10.dp)
            ) {
                Text("⛶ 全屏", color = Color.White, fontSize = 13.sp,
                    fontWeight = FontWeight.Bold, maxLines = 1, softWrap = false)
            }
            Row(
                Modifier.align(Alignment.BottomStart).fillMaxWidth().padding(12.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    "进料 → ${steps.joinToString(" → ") { shortSceneLabel(it.title, 5) }} → 产物",
                    color = Color.White, fontSize = 11.sp, fontWeight = FontWeight.Bold,
                    maxLines = 1, overflow = TextOverflow.Ellipsis,
                    modifier = Modifier.weight(1f, fill = false).clip(CircleShape)
                        .background(Color.Black.copy(alpha = 0.42f))
                        .padding(horizontal = 10.dp, vertical = 5.dp)
                )
                Spacer(Modifier.size(8.dp))
                Text(
                    "步骤 ${playback.step + 1}/$n", color = Palette.Amber, fontSize = 11.sp,
                    fontWeight = FontWeight.Bold, maxLines = 1, softWrap = false,
                    modifier = Modifier.clip(CircleShape)
                        .background(Color.Black.copy(alpha = 0.42f))
                        .padding(horizontal = 10.dp, vertical = 5.dp)
                )
            }
        }

        PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(16.dp)) {
            Column(verticalArrangement = Arrangement.spacedBy(11.dp)) {
                Row(
                    Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(Modifier.weight(1f)) {
                        Text(
                            "${playback.step + 1}. ${currentStep.title}",
                            color = Palette.TextMain, fontSize = 16.sp,
                            fontWeight = FontWeight.ExtraBold, maxLines = 2,
                            overflow = TextOverflow.Ellipsis
                        )
                        if (currentStep.apparatus.isNotBlank()) {
                            Text(
                                "装置：${currentStep.apparatus}",
                                color = Palette.Faint, fontSize = 12.sp, maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                        }
                    }
                    Box(
                        Modifier.clip(CircleShape).background(Palette.Teal)
                            .clickable {
                                if (!playback.playing &&
                                    playback.step == n - 1 && playback.frac >= 1f
                                ) playback.restart() else playback.playing = !playback.playing
                            }
                            .padding(horizontal = 16.dp, vertical = 12.dp)
                    ) {
                        Text(
                            if (playback.playing) "❚❚ 暂停" else "▶ 播放全过程",
                            color = Color(0xFF04211D), fontSize = 13.sp,
                            fontWeight = FontWeight.ExtraBold, maxLines = 1, softWrap = false
                        )
                    }
                }
                // 流程节点逐步点亮（点击直达，3D 同步生成到该步）
                LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    itemsIndexed(steps, key = { i, _ -> i }) { i, s ->
                        val lit = i <= playback.step
                        val active = i == playback.step
                        Box(
                            Modifier.clip(CircleShape)
                                .background(
                                    when {
                                        active -> Palette.Teal
                                        lit -> Palette.Teal.copy(alpha = 0.28f)
                                        else -> Palette.Surface2
                                    }
                                )
                                .clickable { playback.goTo(i, n) }
                                .padding(horizontal = 12.dp, vertical = 9.dp)
                        ) {
                            Text(
                                "${i + 1} ${shortSceneLabel(s.title, 6)}",
                                color = if (active) Color(0xFF04211D) else Palette.Muted,
                                fontSize = 12.sp, fontWeight = FontWeight.Bold,
                                maxLines = 1, softWrap = false
                            )
                        }
                    }
                }
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    ToggleChip("上一步", false) { playback.goTo(playback.step - 1, n) }
                    Slider(
                        value = progress,
                        onValueChange = { v ->
                            val pos = (v * n).coerceIn(0f, n.toFloat())
                            val newStep = min(pos.toInt(), n - 1)
                            playback.step = newStep
                            playback.frac = if (newStep == n - 1 && pos >= n) 1f
                            else (pos - newStep).coerceIn(0f, 1f)
                        },
                        valueRange = 0f..1f,
                        modifier = Modifier.weight(1f),
                        colors = SliderDefaults.colors(
                            thumbColor = Palette.Teal, activeTrackColor = Palette.Teal
                        )
                    )
                    ToggleChip("下一步", false) { playback.goTo(playback.step + 1, n) }
                }
                LinearProgressIndicator(
                    progress = { progress }, color = Palette.Teal,
                    trackColor = Palette.Surface2, modifier = Modifier.fillMaxWidth()
                )
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    ToggleChip("↺ 重播", false) { playback.restart() }
                    listOf(0.5f, 1f, 1.5f, 2f).forEach { s ->
                        ToggleChip("${s}×", playback.speed == s) { playback.speed = s }
                    }
                    ToggleChip("简标", showLabels) { showLabels = !showLabels }
                    ToggleChip("自动旋转", autoRotate) { autoRotate = !autoRotate }
                    ToggleChip("复位视角", false) {
                        yaw = 0.42f; pitch = 0.4f; zoom = 1f; panTarget = Vec3(0f, 0f, 0f)
                    }
                }
                // 画质档 + 帧率上限联动（与设置页同一套 AppSettings，防发烫）
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(
                        "画质 ${preset.label} · 帧率上限 ${AppSettings.effectiveFpsCap()} fps" +
                            "（过热自动降至 ${AppSettings.fpsCapWithThermal(context)} fps）" +
                            " · 粒子预算 ${preset.particleBudget}",
                        color = Palette.Faint, fontSize = 12.sp, lineHeight = 17.sp
                    )
                    FlowRow(
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        QualityPreset.entries.forEach { p ->
                            ToggleChip(p.label, AppSettings.preset == p && !AppSettings.lowPowerMode) {
                                AppSettings.updatePreset(p)
                                AppSettings.setLowPower(false)
                            }
                        }
                        ToggleChip("省电模式", AppSettings.lowPowerMode) {
                            AppSettings.setLowPower(!AppSettings.lowPowerMode)
                        }
                        listOf(0 to "帧率跟随", 30 to "30fps", 60 to "60fps")
                            .forEach { (cap, label) ->
                                ToggleChip(label, AppSettings.fpsCapOverride == cap) {
                                    AppSettings.setFpsCap(cap)
                                }
                            }
                    }
                }
            }
        }
    }

    if (fullscreen) {
        // 安卓沉浸式全屏：隐藏系统栏、边缘滑动临时唤出、返回手势关全屏
        GlFullscreenDialog(onDismiss = { fullscreen = false }) {
            Box(Modifier.fillMaxSize().background(Color(0xFF031A21))) {
                canvas(Modifier.fillMaxSize())
                Column(
                    Modifier.statusBarsPadding().padding(16.dp).clip(RoundedCornerShape(14.dp))
                        .background(Color.Black.copy(alpha = 0.45f))
                        .padding(horizontal = 14.dp, vertical = 10.dp)
                ) {
                    Text(theme.title, color = Color.White, fontSize = 18.sp,
                        fontWeight = FontWeight.ExtraBold, maxLines = 1,
                        overflow = TextOverflow.Ellipsis)
                    Text(
                        "步骤 ${playback.step + 1}/$n：${currentStep.title}",
                        color = Palette.Mint, fontSize = 13.sp, maxLines = 2, lineHeight = 18.sp
                    )
                }
                FlowRow(
                    Modifier.align(Alignment.BottomCenter).fillMaxWidth().navigationBarsPadding().padding(16.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    ToggleChip(if (playback.playing) "❚❚ 暂停" else "▶ 播放", playback.playing) {
                        playback.playing = !playback.playing
                    }
                    ToggleChip("上一步", false) { playback.goTo(playback.step - 1, n) }
                    ToggleChip("下一步", false) { playback.goTo(playback.step + 1, n) }
                    listOf(0.5f, 1f, 2f).forEach { s ->
                        ToggleChip("${s}×", playback.speed == s) { playback.speed = s }
                    }
                    ToggleChip("简标", showLabels) { showLabels = !showLabels }
                    ToggleChip("自动旋转", autoRotate) { autoRotate = !autoRotate }
                    ToggleChip("✕ 退出全屏", true) { fullscreen = false }
                }
            }
        }
    }
}

// ---------- 专区首页：主题列表 + 流程题筛选 ----------

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun IndustrialHubScreen(navigate: (Route) -> Unit) {
    val context = LocalContext.current
    LaunchedEffect(Unit) { IndustrialData.load(context) }
    var tab by remember { mutableStateOf("themes") }
    var query by remember { mutableStateOf("") }
    var source by remember { mutableStateOf("全部") }
    var year by remember { mutableStateOf("全部") }
    var province by remember { mutableStateOf("全部") }

    val themes = IndustrialData.themes.filter {
        query.isBlank() || it.title.contains(query, true) || it.subtitle.contains(query, true) ||
            it.products.any { p -> p.contains(query, true) } ||
            it.rawMaterials.any { p -> p.contains(query, true) }
    }
    val years = remember(IndustrialData.questions) {
        listOf("全部") + IndustrialData.questions.map { it.year }.filter { it > 0 }
            .distinct().sortedDescending().map { it.toString() }
    }
    val provinces = remember(IndustrialData.questions) {
        listOf("全部") + IndustrialData.questions.map { it.province }
            .filter { it.isNotBlank() }.distinct().sorted()
    }
    val questions = IndustrialData.questions.filter { q ->
        (source == "全部" || q.sourceType == source) &&
            (year == "全部" || q.year.toString() == year) &&
            (province == "全部" || q.province == province) &&
            (query.isBlank() || q.title.contains(query, true) || q.stem.contains(query, true) ||
                q.themeTitle.contains(query, true) || q.tags.any { it.contains(query, true) })
    }.sortedWith(compareByDescending<IndustrialQuestion> { it.year }.thenBy { it.province })

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            Box(
                Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp))
                    .background(
                        Brush.linearGradient(
                            listOf(Color(0xFF7C2D12), Color(0xFFEA580C), Color(0xFFF59E0B))
                        )
                    )
                    .padding(18.dp)
            ) {
                Column {
                    Text("工业反应专区", color = Color.White, fontSize = 22.sp,
                        fontWeight = FontWeight.ExtraBold)
                    Spacer(Modifier.height(4.dp))
                    Text(
                        "${IndustrialData.themes.size} 个工业主题 · ${IndustrialData.questions.size} 道流程题" +
                            "（近十年真题/模拟）· 3D 全过程逐步生成 · ${IndustrialData.sourceNote}",
                        color = Color.White.copy(alpha = 0.92f), fontSize = 13.sp, lineHeight = 19.sp
                    )
                }
            }
        }
        item { CapsuleSearch(query, { query = it }, "搜主题/产品/流程题，如 合成氨 / 硫酸 / 侯氏") }
        item {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                ToggleChip("工业主题 ${themes.size}", tab == "themes") { tab = "themes" }
                ToggleChip("流程题库 ${questions.size}", tab == "questions") { tab = "questions" }
            }
        }
        if (tab == "themes") {
            if (themes.isEmpty()) {
                item { EmptyState("没有找到相关工业主题") }
            }
            itemsIndexed(themes, key = { _, t -> t.id }) { i, theme ->
                StaggeredIn(i) {
                    PressableCard(
                        onClick = { navigate(Route.IndustrialTheme(theme.id)) },
                        corner = 22, contentPadding = PaddingValues(16.dp)
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Box(
                                Modifier.size(52.dp).clip(RoundedCornerShape(15.dp))
                                    .background(
                                        Brush.linearGradient(
                                            listOf(
                                                hexColor(theme.colorHex),
                                                hexColor(lerpHex(theme.colorHex, 0xFFFFFF, 0.35f))
                                            )
                                        )
                                    ),
                                contentAlignment = Alignment.Center
                            ) {
                                Text("3D", color = Color.White, fontSize = 16.sp,
                                    fontWeight = FontWeight.ExtraBold)
                            }
                            Spacer(Modifier.width(13.dp))
                            Column(Modifier.weight(1f)) {
                                Text(theme.title, color = Palette.TextMain, fontSize = 17.sp,
                                    fontWeight = FontWeight.ExtraBold, maxLines = 1,
                                    overflow = TextOverflow.Ellipsis)
                                if (theme.subtitle.isNotBlank()) {
                                    Spacer(Modifier.height(2.dp))
                                    Text(theme.subtitle, color = Palette.Muted, fontSize = 13.sp,
                                        maxLines = 1, overflow = TextOverflow.Ellipsis)
                                }
                                Spacer(Modifier.height(7.dp))
                                FlowRow(
                                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                                    verticalArrangement = Arrangement.spacedBy(6.dp)
                                ) {
                                    TagChip(theme.category)
                                    TagChip("${theme.steps.size} 步流程", Color(0xFFF59E0B))
                                    if (theme.products.isNotEmpty()) {
                                        TagChip("产物 ${theme.products.first()}", Color(0xFF60A5FA))
                                    }
                                    val qCount = IndustrialData.questionsForTheme(theme).size
                                    if (qCount > 0) TagChip("流程题 $qCount 道", Palette.Mint)
                                }
                            }
                            Text("›", color = Palette.Faint, fontSize = 22.sp)
                        }
                    }
                }
            }
        } else {
            item {
                Column(verticalArrangement = Arrangement.spacedBy(9.dp)) {
                    Text("来源", color = Palette.Mint, fontSize = 13.sp, fontWeight = FontWeight.Bold)
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        listOf("全部", "真题", "模拟").forEach { s ->
                            ToggleChip(s, source == s) { source = s }
                        }
                    }
                    Text("年份（近十年）", color = Palette.Mint, fontSize = 13.sp,
                        fontWeight = FontWeight.Bold)
                    LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        items(years, key = { it }) { y ->
                            ToggleChip(if (y == "全部") "全部年份" else "${y}年", year == y) { year = y }
                        }
                    }
                    Text("省份", color = Palette.Mint, fontSize = 13.sp, fontWeight = FontWeight.Bold)
                    LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        items(provinces, key = { it }) { p ->
                            ToggleChip(p, province == p) { province = p }
                        }
                    }
                    Text(
                        "筛选结果 ${questions.size} 道（真题 ${questions.count { it.sourceType == "真题" }} · " +
                            "模拟 ${questions.count { it.sourceType == "模拟" }}）",
                        color = Palette.Faint, fontSize = 12.sp
                    )
                }
            }
            if (questions.isEmpty()) {
                item { EmptyState("当前筛选下没有流程题，换个年份/省份试试") }
            }
            itemsIndexed(questions, key = { _, q -> q.id }) { i, q ->
                StaggeredIn(i) {
                    PressableCard(
                        onClick = { navigate(Route.IndustrialQuestion(q.id)) },
                        corner = 20, contentPadding = PaddingValues(16.dp)
                    ) {
                        Column {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                TagChip(
                                    q.sourceType,
                                    if (q.sourceType == "真题") Palette.Amber else Color(0xFF60A5FA)
                                )
                                Spacer(Modifier.width(7.dp))
                                if (q.year > 0) TagChip("${q.year}年")
                                Spacer(Modifier.width(7.dp))
                                if (q.province.isNotBlank()) TagChip(q.province, Palette.Mint)
                                Spacer(Modifier.weight(1f))
                                Text("›", color = Palette.Faint, fontSize = 20.sp)
                            }
                            Spacer(Modifier.height(8.dp))
                            Text(ChemTextParser.stripMarkup(q.title), color = Palette.TextMain, fontSize = 16.sp,
                                fontWeight = FontWeight.Bold, maxLines = 2,
                                overflow = TextOverflow.Ellipsis)
                            if (q.stem.isNotBlank()) {
                                Spacer(Modifier.height(4.dp))
                                Text(ChemTextParser.stripMarkup(q.stem), color = Palette.Muted, fontSize = 13.sp,
                                    lineHeight = 19.sp, maxLines = 2,
                                    overflow = TextOverflow.Ellipsis)
                            }
                            Spacer(Modifier.height(7.dp))
                            Text(
                                "流程 ${q.flow.size} 节点 · 小问 ${q.subQuestions.size} 个" +
                                    if (q.themeTitle.isNotBlank()) " · 主题 ${q.themeTitle}" else "",
                                color = Palette.Faint, fontSize = 12.sp, maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                        }
                    }
                }
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}

// ---------- 主题详情：3D 全过程 + 下方分步详情 + 考场问题 + 关联流程题 ----------

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun IndustrialThemeScreen(id: String, navigate: (Route) -> Unit) {
    val context = LocalContext.current
    LaunchedEffect(Unit) { IndustrialData.load(context) }
    val theme = IndustrialData.themeById(id)
    if (theme == null) {
        EmptyState("未找到该工业主题")
        return
    }
    val playback = remember(theme.id) { IndustrialPlayback() }
    val detailSteps = remember(theme.id, theme.steps.size) { industrialProcessSteps(theme) }
    val related = remember(theme.id, IndustrialData.questions.size) {
        IndustrialData.questionsForTheme(theme)
    }

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                Column {
                    Text(theme.title, color = Palette.TextMain, fontSize = 21.sp,
                        fontWeight = FontWeight.ExtraBold)
                    if (theme.subtitle.isNotBlank()) {
                        Spacer(Modifier.height(3.dp))
                        Text(theme.subtitle, color = Palette.Mint, fontSize = 13.sp,
                            fontWeight = FontWeight.Bold)
                    }
                    if (theme.summary.isNotBlank()) {
                        Spacer(Modifier.height(8.dp))
                        ChemText(theme.summary, color = Palette.Muted, fontSize = 14.sp,
                            lineHeight = 21.sp)
                    }
                    Spacer(Modifier.height(10.dp))
                    if (theme.rawMaterials.isNotEmpty() || theme.products.isNotEmpty()) {
                        Text(
                            "原料 ${theme.rawMaterials.joinToString("、").ifBlank { "—" }}" +
                                "  →  产品 ${theme.products.joinToString("、").ifBlank { "—" }}",
                            color = Palette.TextMain, fontSize = 14.sp,
                            fontWeight = FontWeight.SemiBold, lineHeight = 21.sp
                        )
                    }
                    if (theme.conditions.isNotEmpty()) {
                        Spacer(Modifier.height(9.dp))
                        FlowRow(horizontalArrangement = Arrangement.spacedBy(7.dp),
                            verticalArrangement = Arrangement.spacedBy(7.dp)) {
                            theme.conditions.forEach { TagChip(it, Palette.Amber) }
                        }
                    }
                }
            }
        }
        item { IndustrialPlayer(theme, playback) }
        item {
            ProcessDetailSection(
                title = "全过程详情解析",
                steps = detailSteps,
                activeStep = playback.step,
                onStepSelect = { playback.goTo(it, detailSteps.size) }
            )
        }
        if (theme.examAngles.isNotEmpty()) {
            item {
                PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(16.dp)) {
                    Column {
                        Text("主题级考场可能问题", color = Palette.Amber, fontSize = 16.sp,
                            fontWeight = FontWeight.ExtraBold)
                        theme.examAngles.forEach { angle ->
                            Spacer(Modifier.height(9.dp))
                            ChemText("问：${angle.question}", color = Palette.TextMain,
                                fontSize = 14.sp, fontWeight = FontWeight.Bold, lineHeight = 20.sp)
                            if (angle.analysis.isNotBlank()) {
                                Spacer(Modifier.height(2.dp))
                                ChemText("析：${angle.analysis}", color = Palette.Muted,
                                    fontSize = 13.sp, lineHeight = 20.sp)
                            }
                        }
                    }
                }
            }
        }
        if (theme.examPoints.isNotEmpty()) {
            item {
                PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(16.dp)) {
                    BulletBlock("高考考点", theme.examPoints)
                }
            }
        }
        if (related.isNotEmpty()) {
            item { SectionTitle("关联流程题", trailing = "${related.size} 道") }
            itemsIndexed(related, key = { _, q -> q.id }) { _, q ->
                PressableCard(
                    onClick = { navigate(Route.IndustrialQuestion(q.id)) },
                    corner = 20, contentPadding = PaddingValues(15.dp)
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Column(Modifier.weight(1f)) {
                            Text(q.title, color = Palette.TextMain, fontSize = 15.sp,
                                fontWeight = FontWeight.Bold, maxLines = 2,
                                overflow = TextOverflow.Ellipsis)
                            Spacer(Modifier.height(4.dp))
                            Text(
                                "${q.sourceType}${if (q.year > 0) " · ${q.year}年" else ""}" +
                                    if (q.province.isNotBlank()) " · ${q.province}" else "",
                                color = Palette.Faint, fontSize = 12.sp
                            )
                        }
                        Text("›", color = Palette.Faint, fontSize = 20.sp)
                    }
                }
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}

// ---------- 流程题详情：节点逐步点亮 + 3D + 小问答案展开 ----------

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun IndustrialQuestionScreen(id: String, navigate: (Route) -> Unit) {
    val context = LocalContext.current
    LaunchedEffect(Unit) { IndustrialData.load(context) }
    val question = IndustrialData.questionById(id)
    if (question == null) {
        EmptyState("未找到该流程题")
        return
    }
    val linkedTheme = IndustrialData.themeById(question.themeId)
        ?: IndustrialData.themes.firstOrNull { it.title == question.themeTitle }
    val synthesizedTheme = remember(question.id) {
        industrialThemeFromFlow("q-${question.id}", question.title, question.flow)
    }
    val theme = linkedTheme ?: synthesizedTheme
    val playback = remember(question.id) { IndustrialPlayback() }
    val detailSteps = remember(theme.id, theme.steps.size) { industrialProcessSteps(theme) }
    var expandedAnswers by remember(question.id) { mutableStateOf(setOf<Int>()) }

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
                Column {
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(7.dp),
                        verticalArrangement = Arrangement.spacedBy(7.dp)) {
                        TagChip(question.sourceType,
                            if (question.sourceType == "真题") Palette.Amber else Color(0xFF60A5FA))
                        if (question.year > 0) TagChip("${question.year}年")
                        if (question.province.isNotBlank()) TagChip(question.province, Palette.Mint)
                        if (question.themeTitle.isNotBlank()) TagChip(question.themeTitle)
                        question.tags.forEach { TagChip(it, Palette.Faint) }
                    }
                    Spacer(Modifier.height(10.dp))
                    Text(question.title, color = Palette.TextMain, fontSize = 20.sp,
                        fontWeight = FontWeight.ExtraBold, lineHeight = 27.sp)
                    if (question.stem.isNotBlank()) {
                        Spacer(Modifier.height(8.dp))
                        ChemText(question.stem, color = Palette.Muted, fontSize = 14.sp,
                            lineHeight = 22.sp)
                    }
                    if (linkedTheme != null) {
                        Spacer(Modifier.height(12.dp))
                        Box(
                            Modifier.clip(CircleShape).background(Palette.Teal.copy(alpha = 0.16f))
                                .clickable { navigate(Route.IndustrialTheme(linkedTheme.id)) }
                                .padding(horizontal = 14.dp, vertical = 10.dp)
                        ) {
                            Text("▶ 打开「${linkedTheme.title}」主题 3D 全过程",
                                color = Palette.Teal, fontSize = 13.sp,
                                fontWeight = FontWeight.Bold, maxLines = 1,
                                overflow = TextOverflow.Ellipsis)
                        }
                    }
                }
            }
        }
        // 流程节点逐步点亮（与下方 3D 步进同步）
        if (question.flow.isNotEmpty()) {
            item {
                PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(16.dp)) {
                    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Row(Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically) {
                            Text("流程节点逐步点亮", color = Palette.Mint, fontSize = 16.sp,
                                fontWeight = FontWeight.ExtraBold)
                            Text(
                                "${min(playback.step + 1, question.flow.size)}/${question.flow.size}",
                                color = Palette.Amber, fontSize = 13.sp,
                                fontWeight = FontWeight.Bold
                            )
                        }
                        FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            question.flow.forEachIndexed { i, node ->
                                // 流程节点数与主题步数不一致时按比例映射到 3D 步
                                val mappedStep = if (question.flow.size <= 1) 0
                                else i * (theme.steps.size - 1) / (question.flow.size - 1)
                                val lit = mappedStep <= playback.step
                                val active = mappedStep == playback.step
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Box(
                                        Modifier.clip(CircleShape)
                                            .background(
                                                when {
                                                    active -> Palette.Teal
                                                    lit -> Palette.Teal.copy(alpha = 0.3f)
                                                    else -> Palette.Surface2
                                                }
                                            )
                                            .clickable { playback.goTo(mappedStep, theme.steps.size) }
                                            .padding(horizontal = 12.dp, vertical = 9.dp)
                                    ) {
                                        Text(
                                            "${i + 1} $node",
                                            color = if (active) Color(0xFF04211D) else Palette.Muted,
                                            fontSize = 12.sp, fontWeight = FontWeight.Bold,
                                            maxLines = 1, softWrap = false
                                        )
                                    }
                                    if (i < question.flow.size - 1) {
                                        Text(" → ", color = Palette.Faint, fontSize = 12.sp)
                                    }
                                }
                            }
                        }
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            ToggleChip(if (playback.playing) "❚❚ 暂停" else "▶ 自动点亮",
                                playback.playing) { playback.playing = !playback.playing }
                            ToggleChip("上一步", false) {
                                playback.goTo(playback.step - 1, theme.steps.size)
                            }
                            ToggleChip("下一步", false) {
                                playback.goTo(playback.step + 1, theme.steps.size)
                            }
                        }
                    }
                }
            }
        }
        item { IndustrialPlayer(theme, playback) }
        item {
            ProcessDetailSection(
                title = "全过程详情解析",
                steps = detailSteps,
                activeStep = playback.step,
                onStepSelect = { playback.goTo(it, detailSteps.size) }
            )
        }
        item {
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Text("小问与答案", color = Palette.Mint, fontSize = 17.sp,
                    fontWeight = FontWeight.ExtraBold, modifier = Modifier.weight(1f))
                Box(
                    Modifier.clip(CircleShape).background(Palette.Surface2)
                        .clickable {
                            expandedAnswers =
                                if (expandedAnswers.size >= question.subQuestions.size) emptySet()
                                else question.subQuestions.indices.toSet()
                        }
                        .padding(horizontal = 12.dp, vertical = 9.dp)
                ) {
                    Text(
                        if (expandedAnswers.size >= question.subQuestions.size &&
                            question.subQuestions.isNotEmpty()
                        ) "全部收起答案" else "全部展开答案",
                        color = Palette.Teal, fontSize = 12.sp, fontWeight = FontWeight.Bold,
                        maxLines = 1, softWrap = false
                    )
                }
            }
        }
        if (question.subQuestions.isEmpty()) {
            item { EmptyState("本题暂无小问数据") }
        }
        itemsIndexed(question.subQuestions, key = { i, _ -> i }) { i, sub ->
            val open = i in expandedAnswers
            PressableCard(
                onClick = {
                    expandedAnswers = if (open) expandedAnswers - i else expandedAnswers + i
                },
                corner = 20, contentPadding = PaddingValues(16.dp)
            ) {
                Column {
                    Row(verticalAlignment = Alignment.Top) {
                        Box(
                            Modifier.size(28.dp).clip(CircleShape).background(Palette.Teal),
                            contentAlignment = Alignment.Center
                        ) {
                            Text("${i + 1}", color = Color(0xFF04211D), fontSize = 13.sp,
                                fontWeight = FontWeight.ExtraBold)
                        }
                        Spacer(Modifier.width(11.dp))
                        ChemText(sub.question, color = Palette.TextMain, fontSize = 15.sp,
                            fontWeight = FontWeight.SemiBold, lineHeight = 22.sp,
                            modifier = Modifier.weight(1f))
                        Spacer(Modifier.width(8.dp))
                        Text(if (open) "收起 ▴" else "看答案 ▾", color = Palette.Teal,
                            fontSize = 12.sp, fontWeight = FontWeight.Bold,
                            maxLines = 1, softWrap = false)
                    }
                    AnimatedVisibility(visible = open) {
                        Column(Modifier.padding(top = 12.dp)) {
                            if (sub.answer.isNotBlank()) {
                                Box(
                                    Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp))
                                        .background(Palette.Teal.copy(alpha = 0.12f))
                                        .padding(12.dp)
                                ) {
                                    Column {
                                        Text("参考答案", color = Palette.Mint, fontSize = 12.sp,
                                            fontWeight = FontWeight.ExtraBold)
                                        Spacer(Modifier.height(4.dp))
                                        ChemText(subFormula(sub.answer), color = Palette.TextMain,
                                            fontSize = 14.sp, lineHeight = 21.sp)
                                    }
                                }
                            }
                            if (sub.explanation.isNotBlank()) {
                                Spacer(Modifier.height(9.dp))
                                Text("解析 · 答题角度", color = Palette.Amber, fontSize = 12.sp,
                                    fontWeight = FontWeight.ExtraBold)
                                Spacer(Modifier.height(3.dp))
                                ChemText(sub.explanation, color = Palette.Muted,
                                    fontSize = 13.sp, lineHeight = 20.sp)
                            }
                            if (sub.answer.isBlank() && sub.explanation.isBlank()) {
                                Text("暂无参考答案数据", color = Palette.Faint, fontSize = 13.sp)
                            }
                        }
                    }
                }
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}
