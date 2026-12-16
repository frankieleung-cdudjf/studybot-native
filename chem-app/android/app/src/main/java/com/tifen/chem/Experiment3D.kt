package com.tifen.chem

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTransformGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.statusBarsPadding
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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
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
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.withFrameMillis
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import com.tifen.chem.gl3d.GlCamera
import com.tifen.chem.gl3d.GlFullscreenDialog
import com.tifen.chem.gl3d.GlSceneView
import com.tifen.chem.gl3d.buildExperimentScene
import kotlinx.coroutines.delay
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin

// MARK: 全部实验 3D 装置引擎（111 条逐条配置 + apparatus 逐件建模）

data class ExperimentSceneConfig(
    val template: String, val phenomenon: String,
    val colorStart: Int, val colorEnd: Int, val particleLabel: String,
    val paramName: String, val paramUnit: String,
    val paramMin: Float, val paramMax: Float, val paramDefault: Float
)

enum class ApparatusKind {
    BEAKER, TEST_TUBE, CONICAL, ROUND_FLASK, DISTILL_FLASK, VOLUMETRIC, BURETTE,
    FUNNEL, SEP_FUNNEL, GAS_JAR, BOTTLE, CONDENSER, LAMP, STAND, BALANCE,
    CRUCIBLE, DISH, THERMOMETER, METER, DROPPER, CELL, ELECTRODE, POWER,
    TUBE, WATER_BATH, MORTAR, CARD, MODEL_BALLS, TOOL, SOLID_PILE
}

fun apparatusKind(name: String): ApparatusKind {
    val n = name
    return when {
        n.contains("滴定管") -> ApparatusKind.BURETTE
        n.contains("容量瓶") -> ApparatusKind.VOLUMETRIC
        n.contains("蒸馏烧瓶") || n.contains("蒸馏装置") -> ApparatusKind.DISTILL_FLASK
        n.contains("圆底烧瓶") || n.contains("烧瓶") -> ApparatusKind.ROUND_FLASK
        n.contains("锥形瓶") -> ApparatusKind.CONICAL
        n.contains("冷凝管") -> ApparatusKind.CONDENSER
        n.contains("分液漏斗") -> ApparatusKind.SEP_FUNNEL
        n.contains("漏斗") -> ApparatusKind.FUNNEL
        n.contains("集气瓶") -> ApparatusKind.GAS_JAR
        n.contains("试管") || n.contains("U形管") || n.contains("燃烧管") || n.contains("吸收管") || n.contains("量气管") -> ApparatusKind.TEST_TUBE
        n.contains("烧杯") || n.contains("水槽") || n.contains("层析缸") -> ApparatusKind.BEAKER
        n.contains("酒精灯") || n.contains("喷灯") || n.contains("光源") || n.contains("激光") -> ApparatusKind.LAMP
        n.contains("铁架台") -> ApparatusKind.STAND
        n.contains("天平") || n.contains("秒表") || n.contains("计算器") -> ApparatusKind.BALANCE
        n.contains("坩埚") && !n.contains("坩埚钳") -> ApparatusKind.CRUCIBLE
        n.contains("蒸发皿") -> ApparatusKind.DISH
        n.contains("温度计") || n.contains("密度计") -> ApparatusKind.THERMOMETER
        n.contains("pH计") || n.contains("电流表") || n.contains("电压表") || n.contains("量热计") ||
            n.contains("电解器") || n.contains("演示器") || n.contains("蓄电池") || n.contains("发生器") -> ApparatusKind.METER
        n.contains("滴管") || n.contains("移液管") || n.contains("量筒") || n.contains("毛细管") || n.contains("注射器") -> ApparatusKind.DROPPER
        n.contains("电解槽") || n.contains("平衡球") || n.contains("平衡体系") -> ApparatusKind.CELL
        n.contains("电极") || n.contains("锌片") || n.contains("铜片") || n.contains("铁片") ||
            n.contains("铜板") || n.contains("粗铜") || n.contains("铂丝") || n.contains("铁丝") ||
            n.contains("铜丝") || n.contains("镁条") || n.contains("铁钉") -> ApparatusKind.ELECTRODE
        n.contains("电源") || n.contains("充电器") || n.contains("风扇") -> ApparatusKind.POWER
        n.contains("导管") || n.contains("导线") -> ApparatusKind.TUBE
        n.contains("水浴") || n.contains("热水") || n.contains("冰水") -> ApparatusKind.WATER_BATH
        n.contains("研钵") -> ApparatusKind.MORTAR
        n.contains("资料") || n.contains("图表") || n.contains("流程图") || n.contains("数据") ||
            n.contains("卡片") || n.contains("纸笔") || n.contains("谱图") || n.contains("比色卡") ||
            n.contains("试纸") || n.contains("滤纸") || n.contains("纱布") || n.contains("棉花") -> ApparatusKind.CARD
        n.contains("模型") || n.contains("球棍") || n.contains("气球") || n.contains("晶胞") -> ApparatusKind.MODEL_BALLS
        n.contains("镊子") || n.contains("小刀") || n.contains("玻璃棒") || n.contains("搅拌棒") ||
            n.contains("坩埚钳") || n.contains("砂纸") || n.contains("铅笔") || n.contains("木条") ||
            n.contains("泥三角") || n.contains("沸石") || n.contains("碎瓷片") || n.contains("干燥剂") ||
            n.contains("布条") || n.contains("钴玻璃") -> ApparatusKind.TOOL
        n.contains("粉") || n.contains("固体") || n.contains("晶体") || n.contains("锌粒") ||
            n.contains("大理石") || n.contains("电石") || n.contains("海带") || n.contains("沙") ||
            n.contains("样品") || n.contains("铝片") -> ApparatusKind.SOLID_PILE
        else -> ApparatusKind.BOTTLE
    }
}

data class SceneComponent(
    val id: Int, val name: String, val kind: ApparatusKind,
    val pos: Vec3, val scale: Float, val isMain: Boolean
)

fun buildSceneComponents(item: Experiment): List<SceneComponent> {
    val names = item.apparatus.ifEmpty { listOf("烧杯", "试管", "酒精灯") }
    val kinds = names.map { apparatusKind(it) }
    val vesselKinds = listOf(ApparatusKind.BEAKER, ApparatusKind.CONICAL, ApparatusKind.ROUND_FLASK,
        ApparatusKind.DISTILL_FLASK, ApparatusKind.CELL, ApparatusKind.TEST_TUBE,
        ApparatusKind.GAS_JAR, ApparatusKind.VOLUMETRIC)
    val mainIdx = kinds.indexOfFirst { it in vesselKinds }.let { if (it < 0) 0 else it }
    val comps = mutableListOf<SceneComponent>()
    var slot = 0
    val others = max(names.size - 1, 1)
    names.forEachIndexed { i, name ->
        if (i == mainIdx) {
            comps.add(SceneComponent(i, name, kinds[i], Vec3(-0.55f, -1.45f, 0.15f), 1.25f, true))
        } else {
            val t = if (others <= 1) 0.5f else slot.toFloat() / (others - 1)
            val x = -3.1f + t * 6.4f
            val back = slot % 2 == 0
            val z = if (back) -1.15f else 0.95f
            val y = -1.45f + if (back) 0.12f else 0f
            val adjX = if (abs(x + 0.55f) < 1.15f) x + if (x < -0.55f) -1.15f else 1.15f else x
            comps.add(SceneComponent(i, name, kinds[i], Vec3(adjX, y, z), 0.82f, false))
            slot++
        }
    }
    return comps
}

/**
 * 实验真 3D 画布（OpenGL ES 3.0 PBR 渲染，见 gl3d 包）。
 * 入口签名与旧 Canvas 版一致；内部按 apparatus 逐件建模、粒子、标签、步骤高亮。
 */
@Composable
fun ExperimentSceneCanvas(
    item: Experiment, config: ExperimentSceneConfig,
    yaw: Float, pitch: Float, zoom: Float, progress: Float, time: Float,
    activeIndex: Int, showLabels: Boolean, amount: Float,
    modifier: Modifier = Modifier, panTarget: Vec3 = Vec3(0f, 0f, 0f),
    onRotate: ((Float, Float) -> Unit)? = null,
    onZoom: ((Float) -> Unit)? = null,
    onPan: ((Float, Float) -> Unit)? = null
) {
    val assets = LocalContext.current.assets
    val preset = AppSettings.effectivePreset()
    // 闪退修复：场景构建（含 OBJ 解析，最大单件 7.1MB/7.6 万面、多件合计
    // 可达数十万面）旧版在主线程 remember{} 同步执行，点击即卡死/OOM；
    // 现后台构建 + 深色舞台加载占位，失败给重试而非闪退。
    var retry by remember(item.id) { mutableIntStateOf(0) }
    val sceneState = produceState<Result<com.tifen.chem.gl3d.GlScene>?>(
        null, item.id, preset, retry
    ) {
        value = null
        value = try {
            Result.success(
                kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.Default) {
                    com.tifen.chem.gl3d.MeshLod.factor = preset.lodFactor
                    buildExperimentScene(item, config, assets)
                }
            )
        } catch (t: Throwable) {
            Result.failure(t)
        }
    }
    val sceneResult = sceneState.value
    if (sceneResult == null || sceneResult.isFailure) {
        Box(
            modifier.background(Brush.linearGradient(listOf(Color(0xFF031A21), Color(0xFF05383D)))),
            contentAlignment = Alignment.Center
        ) {
            Column(horizontalAlignment = Alignment.CenterHorizontally,
                modifier = Modifier.padding(24.dp)) {
                if (sceneResult == null) {
                    Text("3D 装置加载中…", color = Color.White, fontSize = 15.sp,
                        fontWeight = FontWeight.Bold)
                    Spacer(Modifier.height(12.dp))
                    LinearProgressIndicator(color = Color(0xFF2DD4BF))
                } else {
                    Text("3D 装置加载失败", color = Color.White, fontSize = 15.sp,
                        fontWeight = FontWeight.Bold)
                    Spacer(Modifier.height(8.dp))
                    Text("下方步骤与解析可正常阅读。", color = Color(0xFFB9D6DE),
                        fontSize = 13.sp)
                    Spacer(Modifier.height(14.dp))
                    Box(
                        Modifier.clip(CircleShape).background(Color(0xFF14B8A6))
                            .clickable { retry++ }
                            .padding(horizontal = 20.dp, vertical = 11.dp)
                    ) {
                        Text("重试加载", color = Color(0xFF04211D), fontSize = 14.sp,
                            fontWeight = FontWeight.Bold)
                    }
                }
            }
        }
        return
    }
    val scene = sceneResult.getOrThrow()
    val heating = config.template in listOf("heating", "distillation", "flame") ||
        item.apparatus.any { it.contains("酒精灯") || it.contains("喷灯") }
    GlSceneView(
        scene = scene,
        yaw = yaw, pitch = pitch,
        distance = 10.6f / zoom.coerceIn(0.4f, 3.2f),
        target = Vec3(panTarget.x, 0.02f + panTarget.y, panTarget.z),
        time = time, progress = progress, amount = amount,
        activeIndex = activeIndex, showLabels = showLabels,
        liquidHex = lerpHex(config.colorStart, config.colorEnd, progress),
        heating = heating,
        modifier = modifier, fitWidth = 8.8f, onRotate = onRotate, onZoom = onZoom, onPan = onPan
    )
}

// MARK: 全部实验 3D 入口 + 单个实验页

@Composable
fun Experiment3DHubScreen(navigate: (Route) -> Unit) {
    var query by remember { mutableStateOf("") }
    var category by remember { mutableStateOf("全部") }
    val categories = remember {
        listOf("全部") + ChemData.experiments.map { it.category }.filter { it.isNotBlank() }.distinct()
    }
    val filtered = ChemData.experiments.filter {
        (category == "全部" || it.category == category) &&
            (query.isBlank() || it.name.contains(query, true) || it.category.contains(query, true))
    }
    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            Box(Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp))
                .background(Palette.HeroGradient).padding(18.dp)) {
                Column {
                    Text("课本实验全量 3D 装置", color = Color.White, fontSize = 20.sp, fontWeight = FontWeight.ExtraBold)
                    Spacer(Modifier.height(4.dp))
                    Text("已覆盖 ${Experiment3DCatalog.coveredCount} / ${ChemData.experiments.size} 条实验 · 真 3D PBR 渲染 · 每条按仪器清单逐件建模，自由视角 + 步骤动画 + 现象粒子 + 参数可调",
                        color = Color.White.copy(alpha = 0.92f), fontSize = 13.sp, lineHeight = 19.sp)
                }
            }
        }
        item { CapsuleSearch(query, { query = it }, "搜实验，如 蒸馏 / 原电池 / 银镜") }
        item { CategoryCapsules(categories, category, { category = it }) }
        itemsIndexed(filtered, key = { _, e -> e.id }) { i, e ->
            StaggeredIn(i) {
                PressableCard(onClick = { navigate(Route.Experiment3D(e.id)) },
                    corner = 20, contentPadding = PaddingValues(16.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Box(Modifier.size(48.dp).clip(RoundedCornerShape(14.dp))
                            .background(Brush.linearGradient(listOf(Color(0xFF0D9488), Color(0xFF2DD4BF)))),
                            contentAlignment = Alignment.Center) {
                            Text("3D", color = Color.White, fontWeight = FontWeight.ExtraBold)
                        }
                        Spacer(Modifier.size(14.dp))
                        Column(Modifier.weight(1f)) {
                            Text(e.name, color = Palette.TextMain, fontSize = 16.sp, fontWeight = FontWeight.Bold)
                            Spacer(Modifier.height(5.dp))
                            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                TagChip(e.category)
                                TagChip("${e.apparatus.size} 件仪器", Color(0xFF60A5FA))
                                TagChip("${e.steps.size} 步动画", Color(0xFFF59E0B))
                            }
                        }
                        Text("›", color = Palette.Faint, fontSize = 22.sp)
                    }
                }
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun Experiment3DScreen(id: String) {
    val item = ChemData.experiments.firstOrNull { it.id == id }
    if (item == null) { EmptyState("未找到该实验"); return }
    val config = Experiment3DCatalog.configs[item.id] ?: ExperimentSceneConfig(
        "testTube", "colorChange", 0x14B8A6, 0x0EA5E9, "反应粒子", "温度", "℃", 20f, 100f, 40f)
    var yaw by remember { mutableFloatStateOf(0.55f) }
    var pitch by remember { mutableFloatStateOf(0.42f) }
    var zoom by remember { mutableFloatStateOf(1f) }
    var step by remember { mutableIntStateOf(0) }
    var playing by remember { mutableStateOf(false) }
    var progress by remember { mutableFloatStateOf(0.06f) }
    var showLabels by remember { mutableStateOf(true) }
    var autoRotate by remember { mutableStateOf(false) }
    var panTarget by remember { mutableStateOf(Vec3(0f, 0f, 0f)) }
    var param by remember { mutableFloatStateOf(config.paramDefault) }
    var amount by remember { mutableFloatStateOf(15f) }
    var speed by remember { mutableFloatStateOf(1f) }
    var fullscreen by remember { mutableStateOf(false) }
    val time = rememberAnimTime(true)
    val steps = item.steps.ifEmpty { listOf("观察装置", "进行反应", "记录现象") }
    val activeIndex = min(max(item.apparatus.size, 1) - 1, step * max(item.apparatus.size, 1) / max(steps.size, 1))
    val relativeRate = (if (config.paramUnit == "℃") 2f.pow((param - 25f) / 10f) else 1f + param) * (0.5f + amount / 20f)
    val readout: Pair<String, String> = when (config.template) {
        "titration" -> "溶液 pH（估算）" to String.format("%.2f",
            if (param < 20) 1.5f + param / 20f * 4f else if (param < 21) 7f else 9f + (param - 21f) / 19f * 3.5f)
        "galvanic" -> "电动势 E（估算）" to String.format("%.2f V", 0.76f + 0.35f * progress)
        "electrolysis" -> "析出量（相对）" to String.format("%.2f g", param * progress * amount / 10f)
        "gasPrep" -> "收集气体（估算）" to String.format("%.0f mL", 280f * progress * (0.5f + amount / 30f))
        "equilibrium" -> "平衡移动" to if (progress < 0.4f) "正向进行中" else if (progress < 0.85f) "接近平衡" else "已达新平衡"
        "rate" -> "相对速率" to String.format("%.1f×", relativeRate)
        "calorimetry" -> "温度变化 ΔT" to String.format("%.1f ℃", progress * amount * 0.42f)
        else -> "反应进度" to "${(progress * 100).toInt()}%"
    }
    fun syncProgress() {
        // 跳步落到该步片段中段，播放从此处连续往下演（一条龙不回退）
        progress = (step + 0.35f) / max(steps.size, 1)
    }
    LaunchedEffect(playing, speed) {
        // 一条龙连续时间轴：60fps 按真实 dt 推进，progress 单调连续，
        // 步骤由进度派生，液体/粒子/产物丝滑演化，绝不跳步回退。
        // vsync 帧驱动 + 真实 dt（旧版 delay(16) 与刷新率不对齐，动画顿挫）
        var last = -1L
        while (playing) {
            withFrameMillis { frame ->
                if (last >= 0) {
                    val dt = min((frame - last) / 1000f, 0.05f)
                    val duration = max(steps.size, 1) * 3.2f
                    progress = min(progress + dt * speed / duration, 1f)
                    step = min(steps.size - 1, (progress * max(steps.size, 1)).toInt())
                    if (progress >= 1f) playing = false
                }
                last = frame
            }
        }
    }

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            Box(
                Modifier.fillMaxWidth().height(400.dp).clip(RoundedCornerShape(26.dp))
                    .background(Brush.linearGradient(listOf(Color(0xFF031A21), Color(0xFF05383D))))
            ) {
                // 全屏时卸载内嵌 GL 表面：旧版双 GLSurfaceView/双引擎并存，
                // 纹理与网格显存翻倍，是闪退来源之一。
                if (!fullscreen) ExperimentSceneCanvas(item, config, yaw + if (autoRotate) time * 0.35f else 0f,
                    pitch, zoom, progress, time, activeIndex, showLabels, amount,
                    Modifier.fillMaxSize(), panTarget,
                    onRotate = { dx, dy ->
                        if (autoRotate) { yaw += time * 0.35f; autoRotate = false }
                        yaw += dx * 0.011f
                        pitch = (pitch + dy * 0.009f).coerceIn(-0.25f, 1.25f)
                    },
                    onZoom = { factor -> zoom = (zoom * factor).coerceIn(0.55f, 2.8f) },
                    onPan = { dx, dy ->
                        val cam = GlCamera(yaw, pitch, 10f)
                        val k = 0.012f / zoom
                        panTarget = panTarget - cam.right() * (dx * k) + cam.up() * (dy * k)
                    })
                // 标题加半透明底衬并限行，避免与 3D 仪器标注重叠看不清
                Column(
                    Modifier.padding(12.dp).clip(RoundedCornerShape(14.dp))
                        .background(Color.Black.copy(alpha = 0.42f)).padding(horizontal = 12.dp, vertical = 8.dp)
                ) {
                    Text(item.name, color = Color.White, fontSize = 17.sp, fontWeight = FontWeight.ExtraBold,
                        maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Text("${item.category} · 真 3D 装置（${item.apparatus.size} 件仪器逐件建模）",
                        color = Palette.Mint, fontSize = 12.sp, fontWeight = FontWeight.Bold,
                        maxLines = 1, overflow = TextOverflow.Ellipsis)
                }
                Box(
                    Modifier.align(Alignment.TopEnd).padding(12.dp).clip(CircleShape)
                        .background(Color.Black.copy(alpha = 0.5f))
                        .clickable { fullscreen = true }
                        .padding(horizontal = 14.dp, vertical = 10.dp)
                ) {
                    Text("⛶ 全屏", color = Color.White, fontSize = 13.sp, fontWeight = FontWeight.Bold,
                        maxLines = 1, softWrap = false)
                }
                Row(
                    Modifier.align(Alignment.BottomStart).fillMaxWidth().padding(12.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(config.particleLabel, color = Color.White, fontSize = 11.sp,
                        fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.weight(1f, fill = false).clip(CircleShape)
                            .background(Color.Black.copy(alpha = 0.42f))
                            .padding(horizontal = 10.dp, vertical = 5.dp))
                    Spacer(Modifier.size(8.dp))
                    Text("步骤 ${step + 1}/${steps.size}", color = Palette.Amber, fontSize = 11.sp,
                        fontWeight = FontWeight.Bold, maxLines = 1, softWrap = false,
                        modifier = Modifier.clip(CircleShape)
                            .background(Color.Black.copy(alpha = 0.42f))
                            .padding(horizontal = 10.dp, vertical = 5.dp))
                }
            }
        }
        item { ExperimentEquationCard(item, progress = progress) }
        item {
            PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(16.dp)) {
                Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically) {
                        Text("步骤引导", color = Palette.Mint, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold)
                        Box(Modifier.clip(CircleShape).background(Palette.Teal)
                            .clickable { playing = !playing }
                            .padding(horizontal = 14.dp, vertical = 11.dp)) {
                            Text(if (playing) "❚❚ 暂停动画" else "▶ 播放步骤动画",
                                color = Color(0xFF04211D), fontSize = 12.sp, fontWeight = FontWeight.ExtraBold)
                        }
                    }
                    Text("${step + 1}. ${steps[min(step, steps.size - 1)]}",
                        color = Palette.TextMain, fontSize = 15.sp, fontWeight = FontWeight.SemiBold, lineHeight = 22.sp)
                    // 步骤圆点与 3D 高亮/进度同步，点击直达
                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        steps.forEachIndexed { i, _ ->
                            Box(
                                Modifier.size(if (i == step) 30.dp else 26.dp).clip(CircleShape)
                                    .background(if (i == step) Palette.Teal else Palette.Surface2)
                                    .clickable { step = i; syncProgress() },
                                contentAlignment = Alignment.Center
                            ) {
                                Text("${i + 1}", color = if (i == step) Color(0xFF04211D) else Palette.Muted,
                                    fontSize = 12.sp, fontWeight = FontWeight.ExtraBold, maxLines = 1)
                            }
                        }
                    }
                    Row(verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        ToggleChip("上一步", false) { step = max(0, step - 1); syncProgress() }
                        Slider(value = step.toFloat(),
                            onValueChange = { step = it.toInt(); syncProgress() },
                            valueRange = 0f..max(steps.size - 1, 1).toFloat(),
                            steps = max(steps.size - 2, 0),
                            modifier = Modifier.weight(1f),
                            colors = SliderDefaults.colors(thumbColor = Palette.Teal, activeTrackColor = Palette.Teal))
                        ToggleChip("下一步", false) { step = min(steps.size - 1, step + 1); syncProgress() }
                    }
                    LinearProgressIndicator(progress = { progress }, color = Palette.Teal,
                        trackColor = Palette.Surface2, modifier = Modifier.fillMaxWidth())
                }
            }
        }
        item {
            // 3D 下方全过程详情解析：仪器作用/步骤/产物/考场可能问题（模型只留简标）
            val detailSteps = remember(item.id, config.template) {
                experimentProcessSteps(item, config)
            }
            Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                ProcessDetailSection(
                    title = "全过程详情解析",
                    steps = detailSteps,
                    activeStep = min(step, detailSteps.size - 1),
                    onStepSelect = { step = it; syncProgress() }
                )
                PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(16.dp)) {
                    Column {
                        Text("仪器作用速查", color = Palette.Mint, fontSize = 16.sp,
                            fontWeight = FontWeight.ExtraBold)
                        Spacer(Modifier.height(8.dp))
                        experimentApparatusGuide(item).forEach { (name, function) ->
                            Row(Modifier.padding(vertical = 3.dp)) {
                                Text(name, color = Palette.TextMain, fontSize = 14.sp,
                                    fontWeight = FontWeight.Bold,
                                    modifier = Modifier.weight(0.42f))
                                Text(function, color = Palette.Muted, fontSize = 13.sp,
                                    lineHeight = 19.sp, modifier = Modifier.weight(0.58f))
                            }
                        }
                    }
                }
            }
        }
        item {
            PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(16.dp)) {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text("参数调节 · 实时读数", color = Palette.Mint, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold)
                    ParamSliderRow(config.paramName, param, config.paramMin..config.paramMax,
                        String.format("%.1f %s", param, config.paramUnit)) { param = it }
                    ParamSliderRow("试剂用量 / 浓度", amount, 1f..30f,
                        String.format("%.0f mL·相对", amount)) { amount = it }
                    ParamSliderRow("动画速度", speed, 0.3f..2.5f,
                        String.format("%.1f×", speed)) { speed = it }
                    // 读数去重：主读数已是相对速率/反应进度时不再重复出现同名芯片
                    val readoutChips = listOf(
                        readout,
                        "相对速率" to String.format("%.1f×", relativeRate),
                        "反应进度" to "${(progress * 100).toInt()}%",
                        "当前步骤" to "${step + 1}/${steps.size}"
                    ).distinctBy { it.first }.take(3)
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        readoutChips.forEach { (k, v) -> ReadoutChip(k, v, Modifier.weight(1f)) }
                    }
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        ToggleChip("仪器标注", showLabels) { showLabels = !showLabels }
                        ToggleChip("自动旋转", autoRotate) { autoRotate = !autoRotate }
                        ToggleChip("复位视角", false) { yaw = 0.55f; pitch = 0.42f; zoom = 1f; panTarget = Vec3(0f, 0f, 0f) }
                        ToggleChip("全屏演示", false) { fullscreen = true }
                    }
                }
            }
        }
        item {
            PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(18.dp)) {
                Column {
                    InfoBlock("实验现象（粒子/颜色标注对应）", item.phenomena)
                    InfoBlock("实验原理", subFormula(item.principle))
                    BulletBlock("高考考点", item.examPoints.map { subFormula(it) })
                    InfoBlock("安全提示", item.safety)
                }
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
    if (fullscreen) {
        // 安卓沉浸式全屏：隐藏系统栏、边缘滑动临时唤出、返回手势关全屏
        GlFullscreenDialog(onDismiss = { fullscreen = false }) {
            Box(Modifier.fillMaxSize().background(Color(0xFF031A21))) {
                ExperimentSceneCanvas(item, config, yaw + if (autoRotate) time * 0.35f else 0f,
                    pitch, zoom, progress, time, activeIndex, showLabels, amount,
                    Modifier.fillMaxSize(), panTarget,
                    onRotate = { dx, dy ->
                        if (autoRotate) { yaw += time * 0.35f; autoRotate = false }
                        yaw += dx * 0.011f
                        pitch = (pitch + dy * 0.009f).coerceIn(-0.25f, 1.25f)
                    },
                    onZoom = { factor -> zoom = (zoom * factor).coerceIn(0.55f, 2.8f) },
                    onPan = { dx, dy ->
                        val cam = GlCamera(yaw, pitch, 10f)
                        val k = 0.012f / zoom
                        panTarget = panTarget - cam.right() * (dx * k) + cam.up() * (dy * k)
                    })
                Column(
                    Modifier.statusBarsPadding().padding(16.dp).clip(RoundedCornerShape(14.dp))
                        .background(Color.Black.copy(alpha = 0.45f))
                        .padding(horizontal = 14.dp, vertical = 10.dp)
                ) {
                    Text(item.name, color = Color.White, fontSize = 18.sp,
                        fontWeight = FontWeight.ExtraBold, maxLines = 1,
                        overflow = TextOverflow.Ellipsis)
                    Text("步骤 ${step + 1}/${steps.size}：${steps[min(step, steps.size - 1)]}",
                        color = Palette.Mint, fontSize = 13.sp, maxLines = 2, lineHeight = 18.sp)
                    Text("${readout.first} ${readout.second} · 反应进度 ${(progress * 100).toInt()}%",
                        color = Palette.Amber, fontSize = 13.sp, fontWeight = FontWeight.Bold,
                        maxLines = 1, overflow = TextOverflow.Ellipsis)
                }
                FlowRow(
                    Modifier.align(Alignment.BottomCenter).fillMaxWidth().navigationBarsPadding().padding(16.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    ToggleChip(if (playing) "❚❚ 暂停" else "▶ 播放", playing) { playing = !playing }
                    ToggleChip("上一步", false) { step = max(0, step - 1); syncProgress() }
                    ToggleChip("下一步", false) { step = min(steps.size - 1, step + 1); syncProgress() }
                    ToggleChip("仪器标注", showLabels) { showLabels = !showLabels }
                    ToggleChip("自动旋转", autoRotate) { autoRotate = !autoRotate }
                    ToggleChip("复位视角", false) {
                        yaw = 0.55f; pitch = 0.42f; zoom = 1f; panTarget = Vec3(0f, 0f, 0f)
                    }
                    ToggleChip("✕ 退出全屏", true) { fullscreen = false }
                }
            }
        }
    }
}

/**
 * 参数滑杆（上下布局）：第一行标签左、读数右（各占一行不挤压、不重复），
 * 第二行滑杆全宽。旧版固定 112dp 标签宽会截断长标签并与读数挤在一起。
 */
@Composable
fun ParamSliderRow(title: String, value: Float, range: ClosedFloatingPointRange<Float>,
                   text: String, onChange: (Float) -> Unit) {
    Column(Modifier.fillMaxWidth()) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Text(title, color = Palette.TextMain, fontSize = 14.sp, fontWeight = FontWeight.Bold,
                maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f))
            Spacer(Modifier.size(10.dp))
            Text(text, color = Palette.Teal, fontSize = 14.sp, fontWeight = FontWeight.ExtraBold,
                maxLines = 1, softWrap = false)
        }
        Slider(value = value, onValueChange = onChange, valueRange = range,
            modifier = Modifier.fillMaxWidth(),
            colors = SliderDefaults.colors(thumbColor = Palette.Teal, activeTrackColor = Palette.Teal))
    }
}

@Composable
fun ReadoutChip(k: String, v: String, modifier: Modifier = Modifier) {
    Column(
        modifier.clip(RoundedCornerShape(14.dp)).background(Palette.Teal.copy(alpha = 0.12f))
            .padding(horizontal = 6.dp, vertical = 10.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text(v, color = Palette.Teal, fontSize = 15.sp, fontWeight = FontWeight.ExtraBold,
            maxLines = 1, overflow = TextOverflow.Ellipsis)
        Text(k, color = Palette.Faint, fontSize = 11.sp, maxLines = 1,
            overflow = TextOverflow.Ellipsis)
    }
}

// 111 条实验逐条 3D 场景配置：模板/现象/颜色/粒子/可调参数（与 chem-data.json 的 apparatus/steps 联动建模）
object Experiment3DCatalog {
    val configs: Map<String, ExperimentSceneConfig> = mapOf(
        "exp-0001" to ExperimentSceneConfig("separation", "precipitate", 0x14B8A6, 0x0EA5E9, "离子结合生成沉淀微粒", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0002" to ExperimentSceneConfig("separation", "colorChange", 0x14B8A6, 0x0EA5E9, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0003" to ExperimentSceneConfig("testTube", "colorChange", 0xDC2626, 0xF59E0B, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0004" to ExperimentSceneConfig("heating", "colorChange", 0x14B8A6, 0xEAB308, "反应粒子碰撞与转化", "温度", "℃", 20f, 120f, 60f),
        "exp-0005" to ExperimentSceneConfig("flame", "flameColor", 0x2563EB, 0x9333EA, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0006" to ExperimentSceneConfig("gasPrep", "bubbles", 0x84CC16, 0x84CC16, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0007" to ExperimentSceneConfig("gasPrep", "colorChange", 0x84CC16, 0xF59E0B, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0008" to ExperimentSceneConfig("testTube", "bubbles", 0x84CC16, 0x0EA5E9, "气体分子聚集成气泡", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0009" to ExperimentSceneConfig("testTube", "colorChange", 0x14B8A6, 0x334155, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0010" to ExperimentSceneConfig("gasPrep", "precipitate", 0x16A34A, 0x16A34A, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0011" to ExperimentSceneConfig("testTube", "colorChange", 0x84CC16, 0xF59E0B, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0012" to ExperimentSceneConfig("testTube", "bubbles", 0x14B8A6, 0x0EA5E9, "气体分子聚集成气泡", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0013" to ExperimentSceneConfig("testTube", "precipitate", 0x14B8A6, 0x0EA5E9, "离子结合生成沉淀微粒", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0014" to ExperimentSceneConfig("heating", "sparks", 0x14B8A6, 0x0EA5E9, "反应粒子碰撞与转化", "温度", "℃", 20f, 120f, 60f),
        "exp-0015" to ExperimentSceneConfig("heating", "precipitate", 0xDC2626, 0x0EA5E9, "离子结合生成沉淀微粒", "温度", "℃", 20f, 120f, 60f),
        "exp-0016" to ExperimentSceneConfig("extraction", "colorChange", 0x92400E, 0x9333EA, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0017" to ExperimentSceneConfig("distillation", "colorChange", 0x14B8A6, 0x0EA5E9, "反应粒子碰撞与转化", "温度", "℃", 20f, 120f, 60f),
        "exp-0018" to ExperimentSceneConfig("separation", "crystals", 0x14B8A6, 0x0EA5E9, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0019" to ExperimentSceneConfig("separation", "crystals", 0x14B8A6, 0x2563EB, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0020" to ExperimentSceneConfig("calorimetry", "colorChange", 0x14B8A6, 0x0EA5E9, "反应粒子碰撞与转化", "温度", "℃", 20f, 120f, 60f),
        "exp-0021" to ExperimentSceneConfig("titration", "colorChange", 0xDC2626, 0x0EA5E9, "反应粒子碰撞与转化", "滴加体积", "mL", 0f, 40f, 20f),
        "exp-0022" to ExperimentSceneConfig("rate", "bubbles", 0x14B8A6, 0x0EA5E9, "气体分子聚集成气泡", "温度", "℃", 20f, 120f, 60f),
        "exp-0023" to ExperimentSceneConfig("rate", "precipitate", 0x14B8A6, 0x0EA5E9, "离子结合生成沉淀微粒", "温度", "℃", 20f, 120f, 60f),
        "exp-0024" to ExperimentSceneConfig("equilibrium", "colorChange", 0xF97316, 0xF59E0B, "正、逆反应粒子动态平衡", "温度", "℃", 0f, 100f, 25f),
        "exp-0025" to ExperimentSceneConfig("equilibrium", "colorChange", 0x92400E, 0x0EA5E9, "正、逆反应粒子动态平衡", "温度", "℃", 0f, 100f, 25f),
        "exp-0026" to ExperimentSceneConfig("equilibrium", "precipitate", 0xDC2626, 0x0EA5E9, "离子结合生成沉淀微粒", "温度", "℃", 0f, 100f, 25f),
        "exp-0027" to ExperimentSceneConfig("galvanic", "bubbles", 0x14B8A6, 0x0EA5E9, "e⁻ 电子流 · 阳离子/阴离子迁移", "电压 / 电极电势", "V", 0.2f, 3.0f, 1.5f),
        "exp-0028" to ExperimentSceneConfig("galvanic", "crystals", 0x2563EB, 0x0EA5E9, "e⁻ 电子流 · 阳离子/阴离子迁移", "电压 / 电极电势", "V", 0.2f, 3.0f, 1.5f),
        "exp-0029" to ExperimentSceneConfig("electrolysis", "bubbles", 0x92400E, 0x84CC16, "阳离子→阴极 · 阴离子→阳极", "电压 / 电极电势", "V", 0.2f, 3.0f, 1.5f),
        "exp-0030" to ExperimentSceneConfig("electrolysis", "bubbles", 0xDC2626, 0x84CC16, "阳离子→阴极 · 阴离子→阳极", "电压 / 电极电势", "V", 0.2f, 3.0f, 1.5f),
        "exp-0031" to ExperimentSceneConfig("electrolysis", "colorChange", 0x2563EB, 0x0EA5E9, "阳离子→阴极 · 阴离子→阳极", "电压 / 电极电势", "V", 0.2f, 3.0f, 1.5f),
        "exp-0032" to ExperimentSceneConfig("electrolysis", "crystals", 0x2563EB, 0x0EA5E9, "阳离子→阴极 · 阴离子→阳极", "电压 / 电极电势", "V", 0.2f, 3.0f, 1.5f),
        "exp-0033" to ExperimentSceneConfig("galvanic", "colorChange", 0x14B8A6, 0x0EA5E9, "e⁻ 电子流 · 阳离子/阴离子迁移", "电压 / 电极电势", "V", 0.2f, 3.0f, 1.5f),
        "exp-0034" to ExperimentSceneConfig("galvanic", "colorChange", 0x14B8A6, 0x2563EB, "e⁻ 电子流 · 阳离子/阴离子迁移", "电压 / 电极电势", "V", 0.2f, 3.0f, 1.5f),
        "exp-0035" to ExperimentSceneConfig("electrolysis", "bubbles", 0x14B8A6, 0x0EA5E9, "阳离子→阴极 · 阴离子→阳极", "电压 / 电极电势", "V", 0.2f, 3.0f, 1.5f),
        "exp-0036" to ExperimentSceneConfig("equilibrium", "colorChange", 0x14B8A6, 0x0EA5E9, "正、逆反应粒子动态平衡", "温度", "℃", 0f, 100f, 25f),
        "exp-0037" to ExperimentSceneConfig("equilibrium", "colorChange", 0xDC2626, 0x0EA5E9, "正、逆反应粒子动态平衡", "温度", "℃", 0f, 100f, 25f),
        "exp-0038" to ExperimentSceneConfig("equilibrium", "precipitate", 0x92400E, 0xEAB308, "离子结合生成沉淀微粒", "温度", "℃", 0f, 100f, 25f),
        "exp-0039" to ExperimentSceneConfig("testTube", "precipitate", 0xDC2626, 0xDC2626, "离子结合生成沉淀微粒", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0040" to ExperimentSceneConfig("heating", "colorChange", 0x14B8A6, 0x0EA5E9, "反应粒子碰撞与转化", "温度", "℃", 20f, 120f, 60f),
        "exp-0041" to ExperimentSceneConfig("gasPrep", "layers", 0x14B8A6, 0x0EA5E9, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0042" to ExperimentSceneConfig("gasPrep", "mirror", 0x14B8A6, 0x0EA5E9, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0043" to ExperimentSceneConfig("heating", "precipitate", 0x2563EB, 0x2563EB, "离子结合生成沉淀微粒", "温度", "℃", 20f, 120f, 60f),
        "exp-0044" to ExperimentSceneConfig("equilibrium", "mirror", 0x92400E, 0x92400E, "正、逆反应粒子动态平衡", "温度", "℃", 0f, 100f, 25f),
        "exp-0045" to ExperimentSceneConfig("heating", "precipitate", 0x2563EB, 0x0EA5E9, "离子结合生成沉淀微粒", "温度", "℃", 20f, 120f, 60f),
        "exp-0046" to ExperimentSceneConfig("heating", "colorChange", 0x14B8A6, 0xEAB308, "反应粒子碰撞与转化", "温度", "℃", 20f, 120f, 60f),
        "exp-0047" to ExperimentSceneConfig("heating", "crystals", 0x14B8A6, 0x0EA5E9, "反应粒子碰撞与转化", "温度", "℃", 20f, 120f, 60f),
        "exp-0048" to ExperimentSceneConfig("testTube", "colorChange", 0x92400E, 0xF59E0B, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0049" to ExperimentSceneConfig("testTube", "colorChange", 0x14B8A6, 0xEAB308, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0050" to ExperimentSceneConfig("gasPrep", "bubbles", 0x9333EA, 0x9333EA, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0051" to ExperimentSceneConfig("gasPrep", "bubbles", 0x9333EA, 0x9333EA, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0052" to ExperimentSceneConfig("distillation", "colorChange", 0x14B8A6, 0x0EA5E9, "反应粒子碰撞与转化", "温度", "℃", 20f, 120f, 60f),
        "exp-0053" to ExperimentSceneConfig("equilibrium", "precipitate", 0x9333EA, 0x9333EA, "离子结合生成沉淀微粒", "温度", "℃", 0f, 100f, 25f),
        "exp-0054" to ExperimentSceneConfig("testTube", "precipitate", 0xDC2626, 0x9333EA, "离子结合生成沉淀微粒", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0055" to ExperimentSceneConfig("testTube", "colorChange", 0x334155, 0x0EA5E9, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0056" to ExperimentSceneConfig("testTube", "precipitate", 0x14B8A6, 0x0EA5E9, "离子结合生成沉淀微粒", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0057" to ExperimentSceneConfig("equilibrium", "colorChange", 0xDC2626, 0xF59E0B, "正、逆反应粒子动态平衡", "温度", "℃", 0f, 100f, 25f),
        "exp-0058" to ExperimentSceneConfig("gasPrep", "bubbles", 0x14B8A6, 0x0EA5E9, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0059" to ExperimentSceneConfig("gasPrep", "precipitate", 0x14B8A6, 0x0EA5E9, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0060" to ExperimentSceneConfig("gasPrep", "bubbles", 0x14B8A6, 0x2563EB, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0061" to ExperimentSceneConfig("gasPrep", "bubbles", 0x14B8A6, 0x0EA5E9, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0062" to ExperimentSceneConfig("gasPrep", "colorChange", 0x92400E, 0x9333EA, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0063" to ExperimentSceneConfig("gasPrep", "bubbles", 0x92400E, 0xDC2626, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0064" to ExperimentSceneConfig("gasPrep", "bubbles", 0x14B8A6, 0xDC2626, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0065" to ExperimentSceneConfig("gasPrep", "precipitate", 0x2563EB, 0x2563EB, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0066" to ExperimentSceneConfig("colloid", "beam", 0x2563EB, 0x0EA5E9, "胶粒（1~100 nm）散射光线", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0067" to ExperimentSceneConfig("electrolysis", "precipitate", 0x14B8A6, 0x0EA5E9, "阳离子→阴极 · 阴离子→阳极", "电压 / 电极电势", "V", 0.2f, 3.0f, 1.5f),
        "exp-0068" to ExperimentSceneConfig("electrolysis", "bubbles", 0x14B8A6, 0x0EA5E9, "阳离子→阴极 · 阴离子→阳极", "电压 / 电极电势", "V", 0.2f, 3.0f, 1.5f),
        "exp-0069" to ExperimentSceneConfig("testTube", "precipitate", 0xDC2626, 0x0EA5E9, "离子结合生成沉淀微粒", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0070" to ExperimentSceneConfig("testTube", "precipitate", 0x14B8A6, 0x0EA5E9, "离子结合生成沉淀微粒", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0071" to ExperimentSceneConfig("testTube", "precipitate", 0x14B8A6, 0x0EA5E9, "离子结合生成沉淀微粒", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0072" to ExperimentSceneConfig("heating", "bubbles", 0x14B8A6, 0x0EA5E9, "气体分子聚集成气泡", "温度", "℃", 20f, 120f, 60f),
        "exp-0073" to ExperimentSceneConfig("testTube", "precipitate", 0x14B8A6, 0x0EA5E9, "离子结合生成沉淀微粒", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0074" to ExperimentSceneConfig("testTube", "precipitate", 0x9333EA, 0xEC4899, "离子结合生成沉淀微粒", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0075" to ExperimentSceneConfig("testTube", "colorChange", 0x9333EA, 0x0EA5E9, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0076" to ExperimentSceneConfig("gasPrep", "bubbles", 0x9333EA, 0xDC2626, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0077" to ExperimentSceneConfig("testTube", "mirror", 0x92400E, 0x0EA5E9, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0078" to ExperimentSceneConfig("ph", "colorChange", 0xF97316, 0xF59E0B, "反应粒子碰撞与转化", "温度", "℃", 0f, 100f, 25f),
        "exp-0079" to ExperimentSceneConfig("ph", "colorChange", 0x14B8A6, 0x0EA5E9, "反应粒子碰撞与转化", "温度", "℃", 0f, 100f, 25f),
        "exp-0080" to ExperimentSceneConfig("titration", "colorChange", 0x14B8A6, 0x0EA5E9, "反应粒子碰撞与转化", "滴加体积", "mL", 0f, 40f, 20f),
        "exp-0081" to ExperimentSceneConfig("titration", "colorChange", 0x9333EA, 0xF59E0B, "反应粒子碰撞与转化", "滴加体积", "mL", 0f, 40f, 20f),
        "exp-0082" to ExperimentSceneConfig("titration", "colorChange", 0x92400E, 0x2563EB, "反应粒子碰撞与转化", "滴加体积", "mL", 0f, 40f, 20f),
        "exp-0083" to ExperimentSceneConfig("titration", "precipitate", 0x14B8A6, 0x0EA5E9, "离子结合生成沉淀微粒", "滴加体积", "mL", 0f, 40f, 20f),
        "exp-0084" to ExperimentSceneConfig("calorimetry", "colorChange", 0x14B8A6, 0x0EA5E9, "反应粒子碰撞与转化", "温度", "℃", 20f, 120f, 60f),
        "exp-0085" to ExperimentSceneConfig("calorimetry", "colorChange", 0x14B8A6, 0x0EA5E9, "反应粒子碰撞与转化", "温度", "℃", 20f, 120f, 60f),
        "exp-0086" to ExperimentSceneConfig("calorimetry", "colorChange", 0x14B8A6, 0x0EA5E9, "反应粒子碰撞与转化", "温度", "℃", 20f, 120f, 60f),
        "exp-0087" to ExperimentSceneConfig("equilibrium", "colorChange", 0x14B8A6, 0x0EA5E9, "正、逆反应粒子动态平衡", "温度", "℃", 0f, 100f, 25f),
        "exp-0088" to ExperimentSceneConfig("equilibrium", "colorChange", 0x14B8A6, 0x0EA5E9, "正、逆反应粒子动态平衡", "温度", "℃", 0f, 100f, 25f),
        "exp-0089" to ExperimentSceneConfig("equilibrium", "colorChange", 0x14B8A6, 0x0EA5E9, "正、逆反应粒子动态平衡", "温度", "℃", 0f, 100f, 25f),
        "exp-0090" to ExperimentSceneConfig("equilibrium", "precipitate", 0x14B8A6, 0x0EA5E9, "离子结合生成沉淀微粒", "温度", "℃", 0f, 100f, 25f),
        "exp-0091" to ExperimentSceneConfig("model", "crystals", 0x2563EB, 0x2563EB, "原子/离子空间排布", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0092" to ExperimentSceneConfig("separation", "crystals", 0x14B8A6, 0x0EA5E9, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0093" to ExperimentSceneConfig("chromatography", "colorChange", 0x14B8A6, 0xF97316, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0094" to ExperimentSceneConfig("distillation", "precipitate", 0x14B8A6, 0x0EA5E9, "离子结合生成沉淀微粒", "温度", "℃", 20f, 120f, 60f),
        "exp-0095" to ExperimentSceneConfig("gasPrep", "precipitate", 0x14B8A6, 0x0EA5E9, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0096" to ExperimentSceneConfig("extraction", "colorChange", 0x92400E, 0x9333EA, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0097" to ExperimentSceneConfig("gasPrep", "crystals", 0x14B8A6, 0x0EA5E9, "气体分子沿导管流动", "温度", "℃", 20f, 120f, 60f),
        "exp-0098" to ExperimentSceneConfig("equilibrium", "colorChange", 0x14B8A6, 0x0EA5E9, "正、逆反应粒子动态平衡", "温度", "℃", 0f, 100f, 25f),
        "exp-0099" to ExperimentSceneConfig("model", "colorChange", 0x14B8A6, 0x0EA5E9, "原子/离子空间排布", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0100" to ExperimentSceneConfig("electrolysis", "bubbles", 0x2563EB, 0x0EA5E9, "阳离子→阴极 · 阴离子→阳极", "电压 / 电极电势", "V", 0.2f, 3.0f, 1.5f),
        "exp-0101" to ExperimentSceneConfig("galvanic", "colorChange", 0x14B8A6, 0x0EA5E9, "e⁻ 电子流 · 阳离子/阴离子迁移", "电压 / 电极电势", "V", 0.2f, 3.0f, 1.5f),
        "exp-0102" to ExperimentSceneConfig("electrolysis", "bubbles", 0x14B8A6, 0x0EA5E9, "阳离子→阴极 · 阴离子→阳极", "电压 / 电极电势", "V", 0.2f, 3.0f, 1.5f),
        "exp-0103" to ExperimentSceneConfig("testTube", "colorChange", 0x334155, 0x0EA5E9, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0104" to ExperimentSceneConfig("model", "colorChange", 0x14B8A6, 0x0EA5E9, "原子/离子空间排布", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0105" to ExperimentSceneConfig("model", "colorChange", 0x14B8A6, 0x0EA5E9, "原子/离子空间排布", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0106" to ExperimentSceneConfig("model", "colorChange", 0x14B8A6, 0x0EA5E9, "原子/离子空间排布", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0107" to ExperimentSceneConfig("model", "colorChange", 0x14B8A6, 0x0EA5E9, "原子/离子空间排布", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0108" to ExperimentSceneConfig("model", "colorChange", 0x14B8A6, 0x0EA5E9, "原子/离子空间排布", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0109" to ExperimentSceneConfig("model", "colorChange", 0x14B8A6, 0x0EA5E9, "原子/离子空间排布", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0110" to ExperimentSceneConfig("model", "colorChange", 0x14B8A6, 0x0EA5E9, "原子/离子空间排布", "试剂用量", "mL", 0f, 30f, 12f),
        "exp-0111" to ExperimentSceneConfig("testTube", "colorChange", 0x2563EB, 0xF59E0B, "反应粒子碰撞与转化", "试剂用量", "mL", 0f, 30f, 12f),
    )
    val coveredCount: Int get() = configs.size
}