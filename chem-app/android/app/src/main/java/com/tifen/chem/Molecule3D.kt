package com.tifen.chem

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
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
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameMillis
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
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
import androidx.compose.foundation.Image
import androidx.compose.runtime.produceState
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.IntSize
import com.tifen.chem.gl3d.GlCamera
import com.tifen.chem.gl3d.GlFullscreenDialog
import com.tifen.chem.gl3d.GlSceneView
import com.tifen.chem.gl3d.MoleculeThumbnails
import com.tifen.chem.gl3d.buildMoleculeScene
import com.tifen.chem.gl3d.effectiveDistance
import com.tifen.chem.gl3d.moleculeExtent
import com.tifen.chem.gl3d.pickAtom
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

// MARK: 3D 基础（分子/晶体与实验装置共用）

data class Vec3(val x: Float, val y: Float, val z: Float) {
    operator fun plus(o: Vec3) = Vec3(x + o.x, y + o.y, z + o.z)
    operator fun minus(o: Vec3) = Vec3(x - o.x, y - o.y, z - o.z)
    operator fun times(s: Float) = Vec3(x * s, y * s, z * s)
    val length: Float get() = sqrt(x * x + y * y + z * z)
    fun normalized(): Vec3 { val l = max(length, 1e-6f); return Vec3(x / l, y / l, z / l) }
    fun dot(o: Vec3) = x * o.x + y * o.y + z * o.z
    fun cross(o: Vec3) = Vec3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x)
}

class Projector(val yaw: Float, val pitch: Float, val scale: Float, val center: Offset) {
    fun project(p: Vec3): Pair<Offset, Float> {
        val cy = cos(yaw); val sy = sin(yaw); val cp = cos(pitch); val sp = sin(pitch)
        val x1 = p.x * cy + p.z * sy
        val z1 = -p.x * sy + p.z * cy
        val y2 = p.y * cp - z1 * sp
        val z2 = p.y * sp + z1 * cp
        val persp = 1f / (1f + max(-0.6f, -z2) * 0.06f)
        return Offset(center.x + x1 * scale * persp, center.y - y2 * scale * persp) to z2
    }
}

fun hexColor(hex: Int, alpha: Float = 1f): Color = Color(
    red = ((hex shr 16) and 0xFF) / 255f,
    green = ((hex shr 8) and 0xFF) / 255f,
    blue = (hex and 0xFF) / 255f, alpha = alpha
)

fun lerpHex(a: Int, b: Int, t: Float): Int {
    val tt = t.coerceIn(0f, 1f)
    fun ch(s: Int): Int {
        val va = ((a shr s) and 0xFF).toFloat(); val vb = ((b shr s) and 0xFF).toFloat()
        return (va + (vb - va) * tt).toInt()
    }
    return (ch(16) shl 16) or (ch(8) shl 8) or ch(0)
}

/**
 * 动画时钟（秒），供粒子/火焰/自动旋转使用。
 * 状态更新封顶约 60fps：120Hz 屏旧版每 8.3ms 触发整页重组，
 * 与 GL 节流叠加造成顿挫与发烫；时间本身按真实帧时刻连续推进不跳变。
 */
@Composable
fun rememberAnimTime(running: Boolean = true): Float {
    var time by remember { mutableFloatStateOf(0f) }
    LaunchedEffect(running) {
        if (!running) return@LaunchedEffect
        var start = -1L
        var lastEmit = -1L
        while (true) {
            withFrameMillis { frame ->
                if (start < 0) { start = frame; lastEmit = frame }
                if (frame - lastEmit >= 15L) {
                    lastEmit = frame
                    time = (frame - start) / 1000f
                }
            }
        }
    }
    return time
}

// MARK: 分子 / 晶体模型

data class Atom3D(val el: String, val x: Float, val y: Float, val z: Float) {
    val pos: Vec3 get() = Vec3(x, y, z)
}
data class Bond3D(val a: Int, val b: Int, val order: Int)
data class MoleculeModel(
    val id: String, val name: String, val formula: String, val category: String,
    val geometry: String, val angle: String, val hybrid: String, val note: String,
    val isCrystal: Boolean, val atoms: List<Atom3D>, val bonds: List<Bond3D>
)

object ElementStyle {
    // hex, 半径, 中文名, 电负性
    val table: Map<String, List<Any>> = mapOf(
        "H" to listOf(0xF8FAFC, 0.34f, "氢", "2.20"), "C" to listOf(0x334155, 0.55f, "碳", "2.55"),
        "N" to listOf(0x2563EB, 0.53f, "氮", "3.04"), "O" to listOf(0xDC2626, 0.53f, "氧", "3.44"),
        "F" to listOf(0x4ADE80, 0.50f, "氟", "3.98"), "Cl" to listOf(0x22C55E, 0.68f, "氯", "3.16"),
        "S" to listOf(0xFACC15, 0.70f, "硫", "2.58"), "P" to listOf(0xF97316, 0.72f, "磷", "2.19"),
        "B" to listOf(0xF9A8D4, 0.60f, "硼", "2.04"), "Si" to listOf(0xD6B48C, 0.78f, "硅", "1.90"),
        "Na" to listOf(0xA855F7, 0.82f, "钠", "0.93"), "Cs" to listOf(0x7C3AED, 1.05f, "铯", "0.79"),
        "Ca" to listOf(0x65A30D, 0.90f, "钙", "1.00"), "Zn" to listOf(0x94A3B8, 0.78f, "锌", "1.65"),
        "Cu" to listOf(0xD97706, 0.80f, "铜", "1.90"), "Fe" to listOf(0xB45309, 0.82f, "铁", "1.83"),
        "Mg" to listOf(0x34D399, 0.86f, "镁", "1.31")
    )
    fun hex(el: String): Int = (table[el]?.get(0) as? Int) ?: 0x94A3B8
    fun radius(el: String): Float = (table[el]?.get(1) as? Float) ?: 0.55f
    fun cn(el: String): String = (table[el]?.get(2) as? String) ?: el
    fun en(el: String): String = (table[el]?.get(3) as? String) ?: "—"
}

enum class MoleculeRenderMode(val label: String) {
    BALL_STICK("球棍模型"), SPACE_FILL("空间填充"), STICK("棍状模型")
}

/**
 * 分子真 3D 画布（OpenGL ES 3.0 PBR 渲染，见 gl3d 包）。
 * 入口签名与旧 Canvas 版一致；球棍/空间填充/棍状、晶胞棱边、选中高亮壳、元素标签。
 */
@Composable
fun MoleculeCanvas(
    model: MoleculeModel, mode: MoleculeRenderMode, yaw: Float, pitch: Float,
    zoom: Float, showLabels: Boolean, showBonds: Boolean, selected: Int?,
    modifier: Modifier = Modifier, panTarget: Vec3 = Vec3(0f, 0f, 0f),
    onRotate: ((Float, Float) -> Unit)? = null,
    onZoom: ((Float) -> Unit)? = null,
    onPan: ((Float, Float) -> Unit)? = null,
    onTap: ((androidx.compose.ui.geometry.Offset) -> Unit)? = null
) {
    val preset = AppSettings.effectivePreset()
    // 后台构建场景（晶胞大模型程序化网格不堵主线程），占位保持深色舞台
    val sceneState = produceState<com.tifen.chem.gl3d.GlScene?>(
        null, model.id, mode, showBonds, preset
    ) {
        value = null
        value = try {
            withContext(Dispatchers.Default) {
                com.tifen.chem.gl3d.MeshLod.factor = preset.lodFactor
                buildMoleculeScene(model, mode, showBonds)
            }
        } catch (t: Throwable) { null }
    }
    val scene = sceneState.value
    if (scene == null) {
        Box(modifier.background(Color(0xFF031A21)), contentAlignment = Alignment.Center) {
            Text("3D 模型加载中…", color = Color.White, fontSize = 14.sp,
                fontWeight = FontWeight.Bold)
        }
        return
    }
    val extent = moleculeExtent(model)
    val time = rememberAnimTime(true)
    GlSceneView(
        scene = scene,
        yaw = yaw, pitch = pitch,
        distance = (extent * 3.4f + 1.7f) / zoom.coerceIn(0.4f, 3.4f),
        target = Vec3(panTarget.x, -extent * 0.10f + panTarget.y, panTarget.z),
        time = time, progress = 0.65f, amount = 15f,
        activeIndex = selected ?: -1, showLabels = showLabels,
        liquidHex = 0x14B8A6, heating = false,
        modifier = modifier, fitWidth = extent * 2.7f + 0.7f,
        onRotate = onRotate, onZoom = onZoom, onPan = onPan, onTap = onTap
    )
}

/** 列表缩略图：离屏真 3D 渲染一帧并缓存，避免列表内多个 GLSurfaceView */
@Composable
fun MoleculeThumbnail(model: MoleculeModel, modifier: Modifier = Modifier) {
    val context = LocalContext.current
    val bitmap by produceState<android.graphics.Bitmap?>(null, model.id) {
        value = withContext(Dispatchers.IO) { MoleculeThumbnails.get(context, model) }
    }
    val bmp = bitmap
    if (bmp != null) {
        Image(
            bitmap = bmp.asImageBitmap(), contentDescription = model.name,
            modifier = modifier, contentScale = ContentScale.Crop
        )
    } else {
        Box(modifier.background(Palette.Bg), contentAlignment = Alignment.Center) {
            Text(model.formula, color = Palette.Teal, fontSize = 20.sp, fontWeight = FontWeight.ExtraBold)
        }
    }
}

@Composable
fun MoleculeLabScreen(navigate: (Route) -> Unit) {
    var query by remember { mutableStateOf("") }
    var category by remember { mutableStateOf("全部") }
    val categories = remember { listOf("全部") + MoleculeCatalog.all.map { it.category }.distinct().sorted() }
    val filtered = MoleculeCatalog.all.filter {
        (category == "全部" || it.category == category) &&
            (query.isBlank() || it.name.contains(query) || it.formula.contains(query))
    }
    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            Box(
                Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp))
                    .background(Palette.HeroGradient).padding(18.dp)
            ) {
                Column {
                    Text("分子 / 晶体 3D 模型库", color = Color.White, fontSize = 20.sp, fontWeight = FontWeight.ExtraBold)
                    Spacer(Modifier.height(4.dp))
                    Text("${MoleculeCatalog.all.size} 个高中重要模型 · 拖动旋转 · 双指缩放平移 · 球棍/空间填充切换 · 点选原子看电负性",
                        color = Color.White.copy(alpha = 0.9f), fontSize = 13.sp)
                }
            }
        }
        item { CapsuleSearch(query, { query = it }, "搜模型，如 苯 / NaCl / 金刚石") }
        item { CategoryCapsules(categories, category, { category = it }) }
        itemsIndexed(filtered.chunked(2), key = { _, row -> row.first().id }) { _, row ->
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                row.forEach { m ->
                    Box(Modifier.weight(1f)) {
                        PressableCard(onClick = { navigate(Route.MoleculeDetail(m.id)) },
                            modifier = Modifier.fillMaxWidth(), corner = 20,
                            contentPadding = PaddingValues(12.dp)) {
                            Column {
                                Box(Modifier.fillMaxWidth().heightIn(min = 110.dp, max = 150.dp)
                                    .clip(RoundedCornerShape(16.dp)).background(Palette.Bg)) {
                                    MoleculeThumbnail(m, Modifier.fillMaxSize())
                                }
                                Spacer(Modifier.height(8.dp))
                                Text(m.formula, color = Palette.Teal, fontSize = 17.sp, fontWeight = FontWeight.ExtraBold)
                                Text(m.name, color = Palette.TextMain, fontSize = 14.sp, fontWeight = FontWeight.Bold, maxLines = 1)
                                Spacer(Modifier.height(5.dp))
                                WrapRow(horizontalArrangement = Arrangement.spacedBy(6.dp),
                                    verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                    TagChip(m.category); TagChip(m.geometry, Color(0xFF60A5FA))
                                }
                            }
                        }
                    }
                }
                if (row.size == 1) Spacer(Modifier.weight(1f))
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun MoleculeDetailScreen(id: String) {
    val model = MoleculeCatalog.all.firstOrNull { it.id == id }
    if (model == null) { EmptyState("未找到该模型"); return }
    var mode by remember { mutableStateOf(MoleculeRenderMode.BALL_STICK) }
    var yaw by remember { mutableFloatStateOf(0.7f) }
    var pitch by remember { mutableFloatStateOf(0.45f) }
    var zoom by remember { mutableFloatStateOf(1f) }
    var autoRotate by remember { mutableStateOf(true) }
    var showLabels by remember { mutableStateOf(true) }
    var showBonds by remember { mutableStateOf(true) }
    var selected by remember { mutableStateOf<Int?>(null) }
    var panTarget by remember { mutableStateOf(Vec3(0f, 0f, 0f)) }
    var viewSize by remember { mutableStateOf(IntSize.Zero) }
    var fullscreen by remember { mutableStateOf(false) }
    val time = rememberAnimTime(autoRotate)
    val effectiveYaw = yaw + if (autoRotate) time * 0.45f else 0f

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            Box(
                Modifier.fillMaxWidth().heightIn(min = 340.dp, max = 440.dp).clip(RoundedCornerShape(26.dp))
                    .background(Brush.linearGradient(listOf(Color(0xFF031A21), Color(0xFF05383D))))
                    .onSizeChanged { viewSize = it }
            ) {
                if (!fullscreen) MoleculeCanvas(model, mode, effectiveYaw, pitch, zoom,
                    showLabels, showBonds, selected, Modifier.fillMaxSize(), panTarget,
                    onRotate = { dx, dy ->
                        if (autoRotate) { yaw = effectiveYaw; autoRotate = false }
                        yaw += dx * 0.012f
                        pitch = (pitch + dy * 0.010f).coerceIn(-1.35f, 1.35f)
                    },
                    onZoom = { factor -> zoom = (zoom * factor).coerceIn(0.45f, 3.2f) },
                    onPan = { dx, dy ->
                        val cam = GlCamera(effectiveYaw, pitch, 8f)
                        val k = 0.006f / zoom
                        panTarget = panTarget - cam.right() * (dx * k) + cam.up() * (dy * k)
                    },
                    onTap = { offset ->
                        if (viewSize.width > 0 && viewSize.height > 0) {
                            val extent = moleculeExtent(model)
                            val picked = pickAtom(
                                model, mode, effectiveYaw, pitch,
                                effectiveDistance(
                                    (extent * 3.4f + 1.7f) / zoom,
                                    extent * 2.7f + 0.7f,
                                    viewSize.width.toFloat() / viewSize.height
                                ),
                                Vec3(panTarget.x, -extent * 0.10f + panTarget.y, panTarget.z),
                                ndcX = offset.x / viewSize.width * 2f - 1f,
                                ndcY = 1f - offset.y / viewSize.height * 2f,
                                aspect = viewSize.width.toFloat() / viewSize.height
                            )
                            if (picked != null) selected = picked
                        }
                    })
                Column(
                    Modifier.padding(12.dp).clip(RoundedCornerShape(14.dp))
                        .background(Color.Black.copy(alpha = 0.42f))
                        .padding(horizontal = 12.dp, vertical = 8.dp)
                ) {
                    Text(model.formula, color = Color.White, fontSize = 24.sp,
                        fontWeight = FontWeight.ExtraBold, maxLines = 1,
                        overflow = TextOverflow.Ellipsis)
                    Text("${model.name} · ${model.geometry}",
                        color = Color.White.copy(alpha = 0.88f), fontSize = 13.sp,
                        maxLines = 1, overflow = TextOverflow.Ellipsis)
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
                    Text("拖动旋转 · 双指缩放 · 点原子查看", color = Color.White, fontSize = 11.sp,
                        maxLines = 1, overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.weight(1f, fill = false).clip(CircleShape)
                            .background(Color.Black.copy(alpha = 0.42f))
                            .padding(horizontal = 10.dp, vertical = 5.dp))
                    Spacer(Modifier.size(8.dp))
                    Text("${model.atoms.size} 原子 · ${model.bonds.size} 键", color = Palette.Mint,
                        fontSize = 11.sp, fontWeight = FontWeight.Bold, maxLines = 1, softWrap = false,
                        modifier = Modifier.clip(CircleShape)
                            .background(Color.Black.copy(alpha = 0.42f))
                            .padding(horizontal = 10.dp, vertical = 5.dp))
                }
            }
        }
        item {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                MoleculeRenderMode.entries.forEach { m ->
                    val sel = m == mode
                    Box(
                        Modifier.weight(1f).clip(CircleShape)
                            .background(if (sel) Palette.Teal else Palette.Surface2)
                            .clickable { mode = m }.padding(vertical = 12.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(m.label, color = if (sel) Color(0xFF04211D) else Palette.TextMain,
                            fontSize = 14.sp, fontWeight = FontWeight.Bold, maxLines = 1,
                            overflow = TextOverflow.Ellipsis)
                    }
                }
            }
        }
        item {
            PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(16.dp)) {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text("缩放", color = Palette.TextMain, fontSize = 14.sp,
                            fontWeight = FontWeight.Bold, maxLines = 1, softWrap = false)
                        Slider(value = zoom, onValueChange = { zoom = it }, valueRange = 0.45f..3.2f,
                            modifier = Modifier.weight(1f).padding(horizontal = 10.dp),
                            colors = SliderDefaults.colors(thumbColor = Palette.Teal, activeTrackColor = Palette.Teal))
                        Text(String.format("%.1f×", zoom), color = Palette.Teal, fontSize = 14.sp,
                            fontWeight = FontWeight.ExtraBold, maxLines = 1, softWrap = false)
                    }
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        ToggleChip("自动旋转", autoRotate) { autoRotate = !autoRotate }
                        ToggleChip("元素标注", showLabels) { showLabels = !showLabels }
                        ToggleChip("显示化学键", showBonds) { showBonds = !showBonds }
                        ToggleChip("复位视角", false) {
                            yaw = 0.7f; pitch = 0.45f; zoom = 1f; selected = null
                            panTarget = Vec3(0f, 0f, 0f)
                        }
                        ToggleChip("全屏演示", false) { fullscreen = true }
                    }
                }
            }
        }
        selected?.let { s ->
            if (s in model.atoms.indices) {
                item {
                    val a = model.atoms[s]
                    PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(16.dp)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Box(Modifier.size(46.dp).clip(CircleShape)
                                .background(hexColor(ElementStyle.hex(a.el))),
                                contentAlignment = Alignment.Center) {
                                Text(a.el, color = if (a.el in listOf("H", "S")) Color.Black else Color.White,
                                    fontWeight = FontWeight.ExtraBold)
                            }
                            Spacer(Modifier.size(14.dp))
                            Column {
                                Text("${ElementStyle.cn(a.el)}（${a.el}）· 第 ${s + 1} 号原子",
                                    color = Palette.TextMain, fontSize = 16.sp, fontWeight = FontWeight.Bold)
                                Text("电负性 ${ElementStyle.en(a.el)} · 成键数 ${model.bonds.count { it.a == s || it.b == s }} · 坐标 (${a.x}, ${a.y}, ${a.z})",
                                    color = Palette.Muted, fontSize = 13.sp)
                            }
                        }
                    }
                }
            }
        }
        item {
            PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(18.dp)) {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("结构要点（高考）", color = Palette.Mint, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold)
                    ReadoutRow("空间构型", model.geometry)
                    ReadoutRow("键角 / 配位", model.angle)
                    ReadoutRow("杂化方式", model.hybrid)
                    ReadoutRow("模型类别", model.category + if (model.isCrystal) " · 显示晶胞棱边" else "")
                    Text(model.note, color = Palette.TextMain, fontSize = 15.sp, lineHeight = 22.sp)
                    Text("图例：双键/三键以平行双柱/三柱表示；空间填充按范德华半径示意原子占位大小。",
                        color = Palette.Faint, fontSize = 13.sp, lineHeight = 19.sp)
                }
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
    if (fullscreen) {
        // 安卓沉浸式全屏：隐藏系统栏、边缘滑动临时唤出、返回手势关全屏
        GlFullscreenDialog(onDismiss = { fullscreen = false }) {
            Box(Modifier.fillMaxSize().background(Color(0xFF031A21))) {
                MoleculeCanvas(model, mode, effectiveYaw, pitch, zoom,
                    showLabels, showBonds, selected, Modifier.fillMaxSize(), panTarget,
                    onRotate = { dx, dy ->
                        if (autoRotate) { yaw = effectiveYaw; autoRotate = false }
                        yaw += dx * 0.012f
                        pitch = (pitch + dy * 0.010f).coerceIn(-1.35f, 1.35f)
                    },
                    onZoom = { factor -> zoom = (zoom * factor).coerceIn(0.45f, 3.2f) },
                    onPan = { dx, dy ->
                        val cam = GlCamera(effectiveYaw, pitch, 8f)
                        val k = 0.006f / zoom
                        panTarget = panTarget - cam.right() * (dx * k) + cam.up() * (dy * k)
                    })
                Column(
                    Modifier.statusBarsPadding().padding(16.dp).clip(RoundedCornerShape(14.dp))
                        .background(Color.Black.copy(alpha = 0.45f))
                        .padding(horizontal = 14.dp, vertical = 10.dp)
                ) {
                    Text("${model.formula} · ${model.name}", color = Color.White, fontSize = 18.sp,
                        fontWeight = FontWeight.ExtraBold, maxLines = 1,
                        overflow = TextOverflow.Ellipsis)
                    Text("${model.geometry} · ${model.angle} · ${model.hybrid}",
                        color = Palette.Mint, fontSize = 13.sp, maxLines = 1,
                        overflow = TextOverflow.Ellipsis)
                }
                FlowRow(
                    Modifier.align(Alignment.BottomCenter).fillMaxWidth().navigationBarsPadding().padding(16.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    MoleculeRenderMode.entries.forEach { m ->
                        ToggleChip(m.label, m == mode) { mode = m }
                    }
                    ToggleChip("自动旋转", autoRotate) { autoRotate = !autoRotate }
                    ToggleChip("元素标注", showLabels) { showLabels = !showLabels }
                    ToggleChip("复位视角", false) {
                        yaw = 0.7f; pitch = 0.45f; zoom = 1f; panTarget = Vec3(0f, 0f, 0f)
                    }
                    ToggleChip("✕ 退出全屏", true) { fullscreen = false }
                }
            }
        }
    }
}

/** 开关胶囊按钮：文字单行不挤压（softWrap=false），最小高度 44dp 保证可点。 */
@Composable
fun ToggleChip(title: String, on: Boolean, onClick: () -> Unit) {
    Box(
        Modifier.clip(CircleShape)
            .background(if (on) Palette.Teal else Palette.Surface2)
            .heightIn(min = 48.dp)
            .clickable { onClick() }
            .padding(horizontal = 14.dp, vertical = 12.dp),
        contentAlignment = Alignment.Center
    ) {
        Text(title, color = if (on) Color(0xFF04211D) else Palette.TextMain,
            fontSize = 13.sp, fontWeight = FontWeight.Bold, maxLines = 2,
            textAlign = androidx.compose.ui.text.style.TextAlign.Center)
    }
}

@Composable
fun ReadoutRow(k: String, v: String) {
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Text(k, color = Palette.Muted, fontSize = 14.sp, maxLines = 1, softWrap = false)
        Spacer(Modifier.size(12.dp))
        Text(v, color = Palette.TextMain, fontSize = 14.sp, fontWeight = FontWeight.Bold,
            modifier = Modifier.weight(1f), textAlign = androidx.compose.ui.text.style.TextAlign.End)
    }
}

// 分子/晶体 3D 模型数据（原创坐标建模，键长为示意比例）
object MoleculeCatalog {
    val all: List<MoleculeModel> = listOf(
        MoleculeModel("h2o", "水", "H₂O", "分子", "V形（弯曲形）", "104.5°", "O: sp³", "两对孤电子对压缩键角，极性分子，分子间氢键使沸点反常高。", false, listOf(Atom3D("O", 0f, 0.25f, 0f), Atom3D("H", -0.78f, -0.35f, 0f), Atom3D("H", 0.78f, -0.35f, 0f)), listOf(Bond3D(0, 1, 1), Bond3D(0, 2, 1))),
        MoleculeModel("nh3", "氨", "NH₃", "分子", "三角锥形", "107°", "N: sp³", "一对孤电子对，极性分子，易溶于水并与水形成氢键。", false, listOf(Atom3D("N", 0f, 0.45f, 0f), Atom3D("H", -0.85f, -0.35f, 0.3f), Atom3D("H", 0.85f, -0.35f, 0.3f), Atom3D("H", 0f, -0.35f, -0.85f)), listOf(Bond3D(0, 1, 1), Bond3D(0, 2, 1), Bond3D(0, 3, 1))),
        MoleculeModel("ch4", "甲烷", "CH₄", "分子", "正四面体", "109°28′", "C: sp³", "非极性分子，键角为四面体角。", false, listOf(Atom3D("C", 0f, 0f, 0f), Atom3D("H", 0.606f, 0.606f, 0.606f), Atom3D("H", 0.606f, -0.606f, -0.606f), Atom3D("H", -0.606f, 0.606f, -0.606f), Atom3D("H", -0.606f, -0.606f, 0.606f)), listOf(Bond3D(0, 1, 1), Bond3D(0, 2, 1), Bond3D(0, 3, 1), Bond3D(0, 4, 1))),
        MoleculeModel("co2", "二氧化碳", "CO₂", "分子", "直线形", "180°", "C: sp", "含两个碳氧双键，分子非极性但键有极性。", false, listOf(Atom3D("O", -1.15f, 0f, 0f), Atom3D("C", 0f, 0f, 0f), Atom3D("O", 1.15f, 0f, 0f)), listOf(Bond3D(0, 1, 2), Bond3D(1, 2, 2))),
        MoleculeModel("so2", "二氧化硫", "SO₂", "分子", "V形", "约119°", "S: sp²", "一对孤电子对，极性分子，漂白与还原性是高考重点。", false, listOf(Atom3D("S", 0f, 0.3f, 0f), Atom3D("O", -0.95f, -0.4f, 0f), Atom3D("O", 0.95f, -0.4f, 0f)), listOf(Bond3D(0, 1, 2), Bond3D(0, 2, 2))),
        MoleculeModel("bf3", "三氟化硼", "BF₃", "分子", "平面三角形", "120°", "B: sp²", "缺电子分子，非极性。", false, listOf(Atom3D("B", 0f, 0f, 0f), Atom3D("F", 0.0f, 1.0f, 0f), Atom3D("F", -0.866f, -0.5f, 0f), Atom3D("F", 0.866f, -0.5f, 0f)), listOf(Bond3D(0, 1, 1), Bond3D(0, 2, 1), Bond3D(0, 3, 1))),
        MoleculeModel("pcl5", "五氯化磷", "PCl₅", "分子", "三角双锥", "120° / 90°", "P: sp³d", "轴向与赤道键不等同。", false, listOf(Atom3D("P", 0f, 0f, 0f), Atom3D("Cl", 0f, 1.15f, 0f), Atom3D("Cl", 0f, -1.15f, 0f), Atom3D("Cl", 1.0f, 0f, 0.0f), Atom3D("Cl", -0.5f, 0f, 0.866f), Atom3D("Cl", -0.5f, 0f, -0.866f)), listOf(Bond3D(0, 1, 1), Bond3D(0, 2, 1), Bond3D(0, 3, 1), Bond3D(0, 4, 1), Bond3D(0, 5, 1))),
        MoleculeModel("sf6", "六氟化硫", "SF₆", "分子", "正八面体", "90° / 180°", "S: sp³d²", "高度对称、化学性质稳定。", false, listOf(Atom3D("S", 0f, 0f, 0f), Atom3D("F", 1.05f, 0f, 0f), Atom3D("F", -1.05f, 0f, 0f), Atom3D("F", 0f, 1.05f, 0f), Atom3D("F", 0f, -1.05f, 0f), Atom3D("F", 0f, 0f, 1.05f), Atom3D("F", 0f, 0f, -1.05f)), listOf(Bond3D(0, 1, 1), Bond3D(0, 2, 1), Bond3D(0, 3, 1), Bond3D(0, 4, 1), Bond3D(0, 5, 1), Bond3D(0, 6, 1))),
        MoleculeModel("hcl", "氯化氢", "HCl", "分子", "直线形", "—", "—", "极性共价键，水溶液为强酸。", false, listOf(Atom3D("H", -0.55f, 0f, 0f), Atom3D("Cl", 0.55f, 0f, 0f)), listOf(Bond3D(0, 1, 1))),
        MoleculeModel("h2s", "硫化氢", "H₂S", "分子", "V形", "约92°", "S: sp³（近似）", "弱酸，键角小于水。", false, listOf(Atom3D("S", 0f, 0.3f, 0f), Atom3D("H", -0.8f, -0.4f, 0f), Atom3D("H", 0.8f, -0.4f, 0f)), listOf(Bond3D(0, 1, 1), Bond3D(0, 2, 1))),
        MoleculeModel("c2h4", "乙烯", "C₂H₄", "有机分子", "平面形", "约120°", "C: sp²", "碳碳双键含一个σ键和一个π键，可加成、聚合。", false, listOf(Atom3D("C", -0.55f, 0f, 0f), Atom3D("C", 0.55f, 0f, 0f), Atom3D("H", -1.15f, 0.75f, 0f), Atom3D("H", -1.15f, -0.75f, 0f), Atom3D("H", 1.15f, 0.75f, 0f), Atom3D("H", 1.15f, -0.75f, 0f)), listOf(Bond3D(0, 1, 2), Bond3D(0, 2, 1), Bond3D(0, 3, 1), Bond3D(1, 4, 1), Bond3D(1, 5, 1))),
        MoleculeModel("c2h2", "乙炔", "C₂H₂", "有机分子", "直线形", "180°", "C: sp", "碳碳三键，酸性弱于水但可与银氨溶液反应。", false, listOf(Atom3D("H", -1.45f, 0f, 0f), Atom3D("C", -0.55f, 0f, 0f), Atom3D("C", 0.55f, 0f, 0f), Atom3D("H", 1.45f, 0f, 0f)), listOf(Bond3D(0, 1, 1), Bond3D(1, 2, 3), Bond3D(2, 3, 1))),
        MoleculeModel("benzene", "苯", "C₆H₆", "有机分子", "平面正六边形", "120°", "C: sp²", "大π键，键长均等，易取代、难加成。", false, listOf(Atom3D("C", 0.95f, 0.0f, 0f), Atom3D("C", 0.475f, 0.823f, 0f), Atom3D("C", -0.475f, 0.823f, 0f), Atom3D("C", -0.95f, 0.0f, 0f), Atom3D("C", -0.475f, -0.823f, 0f), Atom3D("C", 0.475f, -0.823f, 0f), Atom3D("H", 1.55f, 0.0f, 0f), Atom3D("H", 0.775f, 1.342f, 0f), Atom3D("H", -0.775f, 1.342f, 0f), Atom3D("H", -1.55f, 0.0f, 0f), Atom3D("H", -0.775f, -1.342f, 0f), Atom3D("H", 0.775f, -1.342f, 0f)), listOf(Bond3D(0, 6, 1), Bond3D(0, 1, 2), Bond3D(1, 7, 1), Bond3D(1, 2, 1), Bond3D(2, 8, 1), Bond3D(2, 3, 2), Bond3D(3, 9, 1), Bond3D(3, 4, 1), Bond3D(4, 10, 1), Bond3D(4, 5, 2), Bond3D(5, 11, 1), Bond3D(5, 0, 1))),
        MoleculeModel("ethanol", "乙醇", "C₂H₅OH", "有机分子", "链状（羟基）", "约109°", "C: sp³", "羟基决定与钠反应、催化氧化、酯化等性质。", false, listOf(Atom3D("C", -1.25f, -0.35f, 0f), Atom3D("C", -0.15f, 0.35f, 0f), Atom3D("O", 0.95f, -0.25f, 0f), Atom3D("H", 1.55f, 0.35f, 0f), Atom3D("H", -1.75f, 0.45f, 0.35f), Atom3D("H", -1.75f, -0.85f, -0.4f), Atom3D("H", -1.15f, -0.35f, 0.9f), Atom3D("H", -0.15f, 0.95f, 0.65f), Atom3D("H", -0.15f, 0.75f, -0.75f)), listOf(Bond3D(0, 1, 1), Bond3D(1, 2, 1), Bond3D(2, 3, 1), Bond3D(0, 4, 1), Bond3D(0, 5, 1), Bond3D(0, 6, 1), Bond3D(1, 7, 1), Bond3D(1, 8, 1))),
        MoleculeModel("acetic", "乙酸", "CH₃COOH", "有机分子", "平面羧基", "约120°", "羧基C: sp²", "羧基显酸性，可酯化；二聚时形成氢键。", false, listOf(Atom3D("C", -1.15f, 0f, 0f), Atom3D("C", 0f, 0.25f, 0f), Atom3D("O", 0.75f, 0.95f, 0f), Atom3D("O", 0.75f, -0.55f, 0f), Atom3D("H", 1.45f, -0.75f, 0f), Atom3D("H", -1.55f, 0.8f, 0.3f), Atom3D("H", -1.55f, -0.65f, -0.45f), Atom3D("H", -1.35f, 0.05f, 0.9f)), listOf(Bond3D(0, 1, 1), Bond3D(1, 2, 2), Bond3D(1, 3, 1), Bond3D(3, 4, 1), Bond3D(0, 5, 1), Bond3D(0, 6, 1), Bond3D(0, 7, 1))),
        MoleculeModel("glucose", "葡萄糖（吡喃环式）", "C₆H₁₂O₆", "有机分子", "六元环（椅式近似）", "约109°", "C: sp³", "多羟基醛的环式结构；模型省略碳上氢以便看清骨架。", false, listOf(Atom3D("C", 1.0f, 0f, 0.25f), Atom3D("C", 0.5f, 0.85f, -0.25f), Atom3D("C", -0.5f, 0.85f, 0.25f), Atom3D("C", -1.0f, 0f, -0.25f), Atom3D("C", -0.5f, -0.85f, 0.25f), Atom3D("O", 0.5f, -0.85f, -0.25f), Atom3D("O", 1.75f, 0.45f, 0.7f), Atom3D("H", 2.065f, 0.531f, 1.05f), Atom3D("O", 0.75f, 1.6f, -0.7f), Atom3D("H", 0.885f, 1.888f, -0.35f), Atom3D("O", -0.75f, 1.6f, 0.7f), Atom3D("H", -0.885f, 1.888f, 1.05f), Atom3D("O", -1.75f, -0.45f, -0.7f), Atom3D("H", -2.065f, -0.531f, -0.35f), Atom3D("C", -0.85f, -1.65f, 0.75f), Atom3D("O", -1.65f, -2.15f, 0.35f), Atom3D("H", -2.2f, -2.5f, 0.7f)), listOf(Bond3D(0, 1, 1), Bond3D(1, 2, 1), Bond3D(2, 3, 1), Bond3D(3, 4, 1), Bond3D(4, 5, 1), Bond3D(5, 0, 1), Bond3D(0, 6, 1), Bond3D(6, 7, 1), Bond3D(1, 8, 1), Bond3D(8, 9, 1), Bond3D(2, 10, 1), Bond3D(10, 11, 1), Bond3D(3, 12, 1), Bond3D(12, 13, 1), Bond3D(4, 14, 1), Bond3D(14, 15, 1), Bond3D(15, 16, 1))),
        MoleculeModel("nh4", "铵根离子", "NH₄⁺", "离子", "正四面体", "109°28′", "N: sp³", "含配位键，与甲烷等电子。", false, listOf(Atom3D("N", 0f, 0f, 0f), Atom3D("H", 0.548f, 0.548f, 0.548f), Atom3D("H", 0.548f, -0.548f, -0.548f), Atom3D("H", -0.548f, 0.548f, -0.548f), Atom3D("H", -0.548f, -0.548f, 0.548f)), listOf(Bond3D(0, 1, 1), Bond3D(0, 2, 1), Bond3D(0, 3, 1), Bond3D(0, 4, 1))),
        MoleculeModel("so4", "硫酸根离子", "SO₄²⁻", "离子", "正四面体", "109°28′", "S: sp³", "四条硫氧键等同。", false, listOf(Atom3D("S", 0f, 0f, 0f), Atom3D("O", 0.606f, 0.606f, 0.606f), Atom3D("O", 0.606f, -0.606f, -0.606f), Atom3D("O", -0.606f, 0.606f, -0.606f), Atom3D("O", -0.606f, -0.606f, 0.606f)), listOf(Bond3D(0, 1, 2), Bond3D(0, 2, 2), Bond3D(0, 3, 2), Bond3D(0, 4, 2))),
        MoleculeModel("nacl", "氯化钠晶体", "NaCl", "离子晶体", "面心立方晶胞", "配位数 6:6", "—", "Na⁺与Cl⁻交替排列，每个离子周围6个异性离子；晶胞中Na⁺、Cl⁻各4个。", true, listOf(Atom3D("Cl", -1f, -1f, -1f), Atom3D("Cl", -1f, -1f, 1f), Atom3D("Cl", -1f, 1f, -1f), Atom3D("Cl", -1f, 1f, 1f), Atom3D("Cl", 1f, -1f, -1f), Atom3D("Cl", 1f, -1f, 1f), Atom3D("Cl", 1f, 1f, -1f), Atom3D("Cl", 1f, 1f, 1f), Atom3D("Na", 0f, 0f, 1f), Atom3D("Na", 0f, 0f, -1f), Atom3D("Na", 0f, 1f, 0f), Atom3D("Na", 0f, -1f, 0f), Atom3D("Na", 1f, 0f, 0f), Atom3D("Na", -1f, 0f, 0f), Atom3D("Cl", 0f, 0f, 0f)), listOf(Bond3D(8, 14, 1), Bond3D(9, 14, 1), Bond3D(10, 14, 1), Bond3D(11, 14, 1), Bond3D(12, 14, 1), Bond3D(13, 14, 1))),
        MoleculeModel("cscl", "氯化铯晶体", "CsCl", "离子晶体", "简单立方型晶胞", "配位数 8:8", "—", "Cs⁺位于立方体中心，8个Cl⁻位于顶角。", true, listOf(Atom3D("Cs", 0f, 0f, 0f), Atom3D("Cl", -1f, -1f, -1f), Atom3D("Cl", -1f, -1f, 1f), Atom3D("Cl", -1f, 1f, -1f), Atom3D("Cl", -1f, 1f, 1f), Atom3D("Cl", 1f, -1f, -1f), Atom3D("Cl", 1f, -1f, 1f), Atom3D("Cl", 1f, 1f, -1f), Atom3D("Cl", 1f, 1f, 1f)), listOf(Bond3D(0, 1, 1), Bond3D(0, 2, 1), Bond3D(0, 3, 1), Bond3D(0, 4, 1), Bond3D(0, 5, 1), Bond3D(0, 6, 1), Bond3D(0, 7, 1), Bond3D(0, 8, 1))),
        MoleculeModel("caf2", "氟化钙（萤石）", "CaF₂", "离子晶体", "萤石型晶胞", "Ca²⁺配位8，F⁻配位4", "—", "Ca²⁺作面心立方排列，F⁻填充全部四面体空隙。", true, listOf(Atom3D("Ca", -1f, -1f, -1f), Atom3D("Ca", -1f, -1f, 1f), Atom3D("Ca", -1f, 1f, -1f), Atom3D("Ca", -1f, 1f, 1f), Atom3D("Ca", 1f, -1f, -1f), Atom3D("Ca", 1f, -1f, 1f), Atom3D("Ca", 1f, 1f, -1f), Atom3D("Ca", 1f, 1f, 1f), Atom3D("Ca", 0f, 0f, 1f), Atom3D("Ca", 0f, 0f, -1f), Atom3D("Ca", 0f, 1f, 0f), Atom3D("Ca", 0f, -1f, 0f), Atom3D("Ca", 1f, 0f, 0f), Atom3D("Ca", -1f, 0f, 0f), Atom3D("F", -0.5f, -0.5f, -0.5f), Atom3D("F", -0.5f, -0.5f, 0.5f), Atom3D("F", -0.5f, 0.5f, -0.5f), Atom3D("F", -0.5f, 0.5f, 0.5f), Atom3D("F", 0.5f, -0.5f, -0.5f), Atom3D("F", 0.5f, -0.5f, 0.5f), Atom3D("F", 0.5f, 0.5f, -0.5f), Atom3D("F", 0.5f, 0.5f, 0.5f)), listOf(Bond3D(0, 14, 1), Bond3D(1, 15, 1), Bond3D(2, 16, 1), Bond3D(3, 17, 1), Bond3D(4, 18, 1), Bond3D(5, 19, 1), Bond3D(6, 20, 1), Bond3D(7, 21, 1), Bond3D(8, 15, 1), Bond3D(8, 17, 1), Bond3D(8, 19, 1), Bond3D(8, 21, 1), Bond3D(9, 14, 1), Bond3D(9, 16, 1), Bond3D(9, 18, 1), Bond3D(9, 20, 1), Bond3D(10, 16, 1), Bond3D(10, 17, 1), Bond3D(10, 20, 1), Bond3D(10, 21, 1), Bond3D(11, 14, 1), Bond3D(11, 15, 1), Bond3D(11, 18, 1), Bond3D(11, 19, 1), Bond3D(12, 18, 1), Bond3D(12, 19, 1), Bond3D(12, 20, 1), Bond3D(12, 21, 1), Bond3D(13, 14, 1), Bond3D(13, 15, 1), Bond3D(13, 16, 1), Bond3D(13, 17, 1))),
        MoleculeModel("zns", "硫化锌（闪锌矿）", "ZnS", "离子/共价晶体", "闪锌矿型晶胞", "配位数 4:4", "Zn/S: sp³", "与金刚石结构相似，Zn²⁺填充一半四面体空隙。", true, listOf(Atom3D("S", -1f, -1f, -1f), Atom3D("S", -1f, -1f, 1f), Atom3D("S", -1f, 1f, -1f), Atom3D("S", -1f, 1f, 1f), Atom3D("S", 1f, -1f, -1f), Atom3D("S", 1f, -1f, 1f), Atom3D("S", 1f, 1f, -1f), Atom3D("S", 1f, 1f, 1f), Atom3D("S", 0f, 0f, 1f), Atom3D("S", 0f, 0f, -1f), Atom3D("S", 0f, 1f, 0f), Atom3D("S", 0f, -1f, 0f), Atom3D("S", 1f, 0f, 0f), Atom3D("S", -1f, 0f, 0f), Atom3D("Zn", -0.5f, -0.5f, -0.5f), Atom3D("Zn", 0.5f, 0.5f, -0.5f), Atom3D("Zn", 0.5f, -0.5f, 0.5f), Atom3D("Zn", -0.5f, 0.5f, 0.5f)), listOf(Bond3D(0, 14, 1), Bond3D(3, 17, 1), Bond3D(5, 16, 1), Bond3D(6, 15, 1), Bond3D(8, 16, 1), Bond3D(8, 17, 1), Bond3D(9, 14, 1), Bond3D(9, 15, 1), Bond3D(10, 15, 1), Bond3D(10, 17, 1), Bond3D(11, 14, 1), Bond3D(11, 16, 1), Bond3D(12, 15, 1), Bond3D(12, 16, 1), Bond3D(13, 14, 1), Bond3D(13, 17, 1))),
        MoleculeModel("diamond", "金刚石", "C", "共价晶体", "四面体网络", "109°28′", "C: sp³", "每个碳与4个碳共价相连，三维网状，硬度大、不导电。", true, listOf(Atom3D("C", 0f, 0f, 0f), Atom3D("C", 0.75f, 0.75f, 0.75f), Atom3D("C", 0.75f, -0.75f, -0.75f), Atom3D("C", -0.75f, 0.75f, -0.75f), Atom3D("C", -0.75f, -0.75f, 0.75f), Atom3D("C", 1.3f, 1.1f, 0.4f), Atom3D("C", 1.3f, 0.4f, 1.1f), Atom3D("C", 1.3f, 1.1f, 1.1f), Atom3D("C", 1.3f, -0.4f, -1.1f), Atom3D("C", 1.3f, -1.1f, -0.4f), Atom3D("C", 1.3f, -0.4f, -0.4f), Atom3D("C", -1.3f, 1.1f, -1.1f), Atom3D("C", -1.3f, 0.4f, -0.4f), Atom3D("C", -1.3f, 1.1f, -0.4f), Atom3D("C", -1.3f, -0.4f, 0.4f), Atom3D("C", -1.3f, -1.1f, 1.1f), Atom3D("C", -1.3f, -0.4f, 1.1f)), listOf(Bond3D(0, 1, 1), Bond3D(0, 2, 1), Bond3D(0, 3, 1), Bond3D(0, 4, 1), Bond3D(1, 5, 1), Bond3D(1, 6, 1), Bond3D(1, 7, 1), Bond3D(5, 8, 1), Bond3D(5, 9, 1), Bond3D(5, 10, 1), Bond3D(9, 11, 1), Bond3D(9, 12, 1), Bond3D(9, 13, 1), Bond3D(13, 14, 1), Bond3D(13, 15, 1), Bond3D(13, 16, 1))),
        MoleculeModel("graphite", "石墨（双层片段）", "C", "混合晶体", "层状六边形", "120°", "C: sp²", "层内共价键与大π键，层间范德华力；导电、质软。", true, listOf(Atom3D("C", 1.15f, 0.0f, -0.55f), Atom3D("C", 0.575f, 0.996f, -0.55f), Atom3D("C", -0.575f, 0.996f, -0.55f), Atom3D("C", -1.15f, 0.0f, -0.55f), Atom3D("C", -0.575f, -0.996f, -0.55f), Atom3D("C", 0.575f, -0.996f, -0.55f), Atom3D("C", 0f, 0f, -0.55f), Atom3D("C", 1.6f, 0.0f, 0.55f), Atom3D("C", 1.025f, 0.996f, 0.55f), Atom3D("C", -0.125f, 0.996f, 0.55f), Atom3D("C", -0.7f, 0.0f, 0.55f), Atom3D("C", -0.125f, -0.996f, 0.55f), Atom3D("C", 1.025f, -0.996f, 0.55f), Atom3D("C", 0.45f, 0f, 0.55f)), listOf(Bond3D(0, 1, 2), Bond3D(0, 6, 1), Bond3D(1, 2, 1), Bond3D(1, 6, 1), Bond3D(2, 3, 2), Bond3D(2, 6, 1), Bond3D(3, 4, 1), Bond3D(3, 6, 1), Bond3D(4, 5, 2), Bond3D(4, 6, 1), Bond3D(5, 0, 1), Bond3D(5, 6, 1), Bond3D(7, 8, 2), Bond3D(7, 13, 1), Bond3D(8, 9, 1), Bond3D(8, 13, 1), Bond3D(9, 10, 2), Bond3D(9, 13, 1), Bond3D(10, 11, 1), Bond3D(10, 13, 1), Bond3D(11, 12, 2), Bond3D(11, 13, 1), Bond3D(12, 7, 1), Bond3D(12, 13, 1))),
        MoleculeModel("sio2", "二氧化硅（网络片段）", "SiO₂", "共价晶体", "硅氧四面体网络", "109°28′", "Si: sp³", "每个Si连4个O、每个O连2个Si，化学式由原子个数比得出。", true, listOf(Atom3D("Si", 0f, 0f, 0f), Atom3D("O", 0.548f, 0.548f, 0.548f), Atom3D("O", 0.548f, -0.548f, -0.548f), Atom3D("O", -0.548f, 0.548f, -0.548f), Atom3D("O", -0.548f, -0.548f, 0.548f), Atom3D("Si", 1.014f, 1.014f, 1.014f), Atom3D("Si", 1.014f, -1.014f, -1.014f), Atom3D("Si", -1.014f, 1.014f, -1.014f), Atom3D("Si", -1.014f, -1.014f, 1.014f)), listOf(Bond3D(0, 1, 1), Bond3D(0, 2, 1), Bond3D(0, 3, 1), Bond3D(0, 4, 1), Bond3D(1, 5, 1), Bond3D(2, 6, 1), Bond3D(3, 7, 1), Bond3D(4, 8, 1))),
        MoleculeModel("ice", "冰（氢键网络片段）", "H₂O(s)", "分子晶体", "四面体氢键网络", "约109°", "O: sp³", "氢键使冰中水分子排列疏松，密度小于液态水。", true, listOf(Atom3D("O", 1.15f, 0.0f, 0.35f), Atom3D("O", 0.575f, 0.996f, -0.35f), Atom3D("O", -0.575f, 0.996f, 0.35f), Atom3D("O", -1.15f, 0.0f, -0.35f), Atom3D("O", -0.575f, -0.996f, 0.35f), Atom3D("O", 0.575f, -0.996f, -0.35f), Atom3D("H", 0.793f, 0.458f, 0.0f), Atom3D("H", 1.75f, 0.0f, 0.8f), Atom3D("H", 0.0f, 0.916f, 0.0f), Atom3D("H", 0.875f, 1.516f, 0.1f), Atom3D("H", -0.793f, 0.458f, 0.0f), Atom3D("H", -0.875f, 1.516f, 0.8f), Atom3D("H", -0.793f, -0.458f, 0.0f), Atom3D("H", -1.75f, 0.0f, 0.1f), Atom3D("H", 0.0f, -0.916f, 0.0f), Atom3D("H", -0.875f, -1.516f, 0.8f), Atom3D("H", 0.793f, -0.458f, 0.0f), Atom3D("H", 0.875f, -1.516f, 0.1f)), listOf(Bond3D(0, 6, 1), Bond3D(0, 7, 1), Bond3D(1, 8, 1), Bond3D(1, 9, 1), Bond3D(2, 10, 1), Bond3D(2, 11, 1), Bond3D(3, 12, 1), Bond3D(3, 13, 1), Bond3D(4, 14, 1), Bond3D(4, 15, 1), Bond3D(5, 16, 1), Bond3D(5, 17, 1))),
        MoleculeModel("cu", "铜晶体", "Cu", "金属晶体", "面心立方（A1）", "配位数12", "—", "晶胞含4个Cu原子，堆积密度高、延展性好。", true, listOf(Atom3D("Cu", -1f, -1f, -1f), Atom3D("Cu", -1f, -1f, 1f), Atom3D("Cu", -1f, 1f, -1f), Atom3D("Cu", -1f, 1f, 1f), Atom3D("Cu", 1f, -1f, -1f), Atom3D("Cu", 1f, -1f, 1f), Atom3D("Cu", 1f, 1f, -1f), Atom3D("Cu", 1f, 1f, 1f), Atom3D("Cu", 0f, 0f, 1f), Atom3D("Cu", 0f, 0f, -1f), Atom3D("Cu", 0f, 1f, 0f), Atom3D("Cu", 0f, -1f, 0f), Atom3D("Cu", 1f, 0f, 0f), Atom3D("Cu", -1f, 0f, 0f)), listOf(Bond3D(0, 9, 1), Bond3D(0, 11, 1), Bond3D(0, 13, 1), Bond3D(1, 8, 1), Bond3D(1, 11, 1), Bond3D(1, 13, 1), Bond3D(2, 9, 1), Bond3D(2, 10, 1), Bond3D(2, 13, 1), Bond3D(3, 8, 1), Bond3D(3, 10, 1), Bond3D(3, 13, 1), Bond3D(4, 9, 1), Bond3D(4, 11, 1), Bond3D(4, 12, 1), Bond3D(5, 8, 1), Bond3D(5, 11, 1), Bond3D(5, 12, 1), Bond3D(6, 9, 1), Bond3D(6, 10, 1), Bond3D(6, 12, 1), Bond3D(7, 8, 1), Bond3D(7, 10, 1), Bond3D(7, 12, 1), Bond3D(8, 10, 1), Bond3D(8, 11, 1), Bond3D(8, 12, 1), Bond3D(8, 13, 1), Bond3D(9, 10, 1), Bond3D(9, 11, 1), Bond3D(9, 12, 1), Bond3D(9, 13, 1), Bond3D(10, 12, 1), Bond3D(10, 13, 1), Bond3D(11, 12, 1), Bond3D(11, 13, 1))),
        MoleculeModel("fe", "铁晶体（α-Fe）", "Fe", "金属晶体", "体心立方（A2）", "配位数8", "—", "晶胞含2个Fe原子。", true, listOf(Atom3D("Fe", 0f, 0f, 0f), Atom3D("Fe", -1f, -1f, -1f), Atom3D("Fe", -1f, -1f, 1f), Atom3D("Fe", -1f, 1f, -1f), Atom3D("Fe", -1f, 1f, 1f), Atom3D("Fe", 1f, -1f, -1f), Atom3D("Fe", 1f, -1f, 1f), Atom3D("Fe", 1f, 1f, -1f), Atom3D("Fe", 1f, 1f, 1f)), listOf(Bond3D(0, 1, 1), Bond3D(0, 2, 1), Bond3D(0, 3, 1), Bond3D(0, 4, 1), Bond3D(0, 5, 1), Bond3D(0, 6, 1), Bond3D(0, 7, 1), Bond3D(0, 8, 1))),
        MoleculeModel("mg", "镁晶体（片段）", "Mg", "金属晶体", "六方最密堆积（A3）", "配位数12", "—", "ABAB…层状堆积，晶胞为六棱柱。", true, listOf(Atom3D("Mg", 1.05f, 0.0f, -0.8f), Atom3D("Mg", 0.525f, 0.909f, -0.8f), Atom3D("Mg", -0.525f, 0.909f, -0.8f), Atom3D("Mg", -1.05f, 0.0f, -0.8f), Atom3D("Mg", -0.525f, -0.909f, -0.8f), Atom3D("Mg", 0.525f, -0.909f, -0.8f), Atom3D("Mg", 0f, 0f, -0.8f), Atom3D("Mg", 1.014f, 0.272f, 0f), Atom3D("Mg", 0.272f, 1.014f, 0f), Atom3D("Mg", -0.742f, 0.742f, 0f), Atom3D("Mg", -1.014f, -0.272f, 0f), Atom3D("Mg", -0.272f, -1.014f, 0f), Atom3D("Mg", 0.742f, -0.742f, 0f), Atom3D("Mg", 0f, 0f, 0f), Atom3D("Mg", 1.05f, 0.0f, 0.8f), Atom3D("Mg", 0.525f, 0.909f, 0.8f), Atom3D("Mg", -0.525f, 0.909f, 0.8f), Atom3D("Mg", -1.05f, 0.0f, 0.8f), Atom3D("Mg", -0.525f, -0.909f, 0.8f), Atom3D("Mg", 0.525f, -0.909f, 0.8f), Atom3D("Mg", 0f, 0f, 0.8f)), listOf(Bond3D(0, 1, 1), Bond3D(0, 5, 1), Bond3D(0, 6, 1), Bond3D(0, 7, 1), Bond3D(0, 12, 1), Bond3D(1, 2, 1), Bond3D(1, 6, 1), Bond3D(1, 7, 1), Bond3D(1, 8, 1), Bond3D(2, 3, 1), Bond3D(2, 6, 1), Bond3D(2, 8, 1), Bond3D(2, 9, 1), Bond3D(3, 4, 1), Bond3D(3, 6, 1), Bond3D(3, 9, 1), Bond3D(3, 10, 1), Bond3D(4, 5, 1), Bond3D(4, 6, 1), Bond3D(4, 10, 1), Bond3D(4, 11, 1), Bond3D(5, 6, 1), Bond3D(5, 11, 1), Bond3D(5, 12, 1), Bond3D(6, 13, 1), Bond3D(7, 8, 1), Bond3D(7, 12, 1), Bond3D(7, 13, 1), Bond3D(7, 14, 1), Bond3D(7, 15, 1), Bond3D(8, 9, 1), Bond3D(8, 13, 1), Bond3D(8, 15, 1), Bond3D(8, 16, 1), Bond3D(9, 10, 1), Bond3D(9, 13, 1), Bond3D(9, 16, 1), Bond3D(9, 17, 1), Bond3D(10, 11, 1), Bond3D(10, 13, 1), Bond3D(10, 17, 1), Bond3D(10, 18, 1), Bond3D(11, 12, 1), Bond3D(11, 13, 1), Bond3D(11, 18, 1), Bond3D(11, 19, 1), Bond3D(12, 13, 1), Bond3D(12, 14, 1), Bond3D(12, 19, 1), Bond3D(13, 20, 1), Bond3D(14, 15, 1), Bond3D(14, 19, 1), Bond3D(14, 20, 1), Bond3D(15, 16, 1), Bond3D(15, 20, 1), Bond3D(16, 17, 1), Bond3D(16, 20, 1), Bond3D(17, 18, 1), Bond3D(17, 20, 1), Bond3D(18, 19, 1), Bond3D(18, 20, 1), Bond3D(19, 20, 1))),
    )
}