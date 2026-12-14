package com.tifen.chem

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTransformGestures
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

data class Face3(val pts: List<Vec3>, val hex: Int, val alpha: Float)

class SceneBuilder {
    val faces = mutableListOf<Face3>()
    fun lathe(center: Vec3, profile: List<Pair<Float, Float>>, hex: Int, alpha: Float, seg: Int = 22) {
        for (s in 0 until seg) {
            val a0 = s.toFloat() / seg * 2f * PI.toFloat()
            val a1 = (s + 1).toFloat() / seg * 2f * PI.toFloat()
            for (i in 0 until profile.size - 1) {
                val (r0, y0) = profile[i]; val (r1, y1) = profile[i + 1]
                faces.add(Face3(listOf(
                    Vec3(center.x + r0 * cos(a0), center.y + y0, center.z + r0 * sin(a0)),
                    Vec3(center.x + r1 * cos(a0), center.y + y1, center.z + r1 * sin(a0)),
                    Vec3(center.x + r1 * cos(a1), center.y + y1, center.z + r1 * sin(a1)),
                    Vec3(center.x + r0 * cos(a1), center.y + y0, center.z + r0 * sin(a1))
                ), hex, alpha))
            }
        }
    }
    fun box(center: Vec3, size: Vec3, hex: Int, alpha: Float) {
        val dx = size.x / 2; val dy = size.y / 2; val dz = size.z / 2
        val c = listOf(Vec3(-dx,-dy,-dz), Vec3(dx,-dy,-dz), Vec3(dx,dy,-dz), Vec3(-dx,dy,-dz),
            Vec3(-dx,-dy,dz), Vec3(dx,-dy,dz), Vec3(dx,dy,dz), Vec3(-dx,dy,dz)).map { it + center }
        for idx in listOf(listOf(0,1,2,3), listOf(5,4,7,6), listOf(4,0,3,7),
            listOf(1,5,6,2), listOf(3,2,6,7), listOf(4,5,1,0))) {
            faces.add(Face3(idx.map { c[it] }, hex, alpha))
        }
    }
    fun cylinderBetween(a: Vec3, b: Vec3, r: Float, hex: Int, alpha: Float, seg: Int = 14) {
        val axis = (b - a).normalized()
        val ref = if (abs(axis.y) > 0.9f) Vec3(1f, 0f, 0f) else Vec3(0f, 1f, 0f)
        val u = axis.cross(ref).normalized()
        val v = axis.cross(u).normalized()
        fun pt(base: Vec3, ang: Float) = base + u * (r * cos(ang)) + v * (r * sin(ang))
        for (s in 0 until seg) {
            val a0 = s.toFloat() / seg * 2f * PI.toFloat()
            val a1 = (s + 1).toFloat() / seg * 2f * PI.toFloat()
            faces.add(Face3(listOf(pt(a, a0), pt(b, a0), pt(b, a1), pt(a, a1)), hex, alpha))
        }
    }
    fun sphere(center: Vec3, r: Float, hex: Int, alpha: Float) {
        val profile = (0..10).map { i ->
            val t = i.toFloat() / 10f * PI.toFloat()
            max(r * sin(t), 0.001f) to -r * cos(t)
        }
        lathe(center, profile, hex, alpha, seg = 20)
    }
    fun tubePath(points: List<Vec3>, r: Float, hex: Int, alpha: Float) {
        for (i in 0 until points.size - 1) {
            cylinderBetween(points[i], points[i + 1], r, hex, alpha, seg = 12)
            sphere(points[i + 1], r, hex, alpha)
        }
    }
}

const val GLASS_HEX = 0xBFEFFF
const val METAL_HEX = 0x9FB3C8
const val DARK_HEX = 0x1E3A44

fun SceneBuilder.apparatus(comp: SceneComponent, liquidHex: Int, fill: Float, time: Float, heating: Boolean) {
    val p = comp.pos; val s = comp.scale
    fun prof(vararg pts: Pair<Float, Float>) = pts.map { (it.first * s) to (it.second * s) }
    fun liquid(radius: Float, baseY: Float, height: Float) {
        val h = max(height * fill, 0.02f)
        lathe(Vec3(p.x, p.y + baseY * s, p.z),
            prof(0.01f to 0f, radius to 0f, radius to h / s, 0.01f to h / s), liquidHex, 0.82f)
        lathe(Vec3(p.x, p.y + (baseY + h / s) * s, p.z),
            prof(radius * 0.92f to 0f, radius to 0.035f), 0xFFFFFF, 0.5f)
    }
    fun graduations(radius: Float, y0: Float, y1: Float, count: Int) {
        for (i in 0..count) {
            val y = if (count == 0) y0 else y0 + (y1 - y0) * i / count
            lathe(Vec3(p.x, p.y + y * s, p.z), prof(radius to 0f, radius * 1.02f to 0.018f), 0xFFFFFF, 0.55f)
        }
    }
    when (comp.kind) {
        ApparatusKind.BEAKER, ApparatusKind.GAS_JAR -> {
            lathe(p, prof(0.01f to 0f, 0.62f to 0f, 0.66f to 0.06f, 0.66f to 1.25f, 0.70f to 1.32f), GLASS_HEX, 0.30f)
            liquid(0.60f, 0.05f, 0.95f * s)
            graduations(0.665f, 0.3f, 1.15f, 5)
            if (comp.kind == ApparatusKind.GAS_JAR) {
                box(Vec3(p.x, p.y + 1.38f * s, p.z), Vec3(1.5f * s, 0.06f * s, 1.5f * s), 0xE2E8F0, 0.75f)
            }
        }
        ApparatusKind.TEST_TUBE -> {
            lathe(p, prof(0.01f to 0.02f, 0.22f to 0.05f, 0.30f to 0.22f, 0.30f to 1.55f, 0.34f to 1.62f), GLASS_HEX, 0.30f)
            liquid(0.26f, 0.10f, 0.85f * s)
        }
        ApparatusKind.CONICAL -> {
            lathe(p, prof(0.01f to 0f, 0.68f to 0f, 0.70f to 0.08f, 0.30f to 1.05f, 0.30f to 1.45f, 0.34f to 1.52f), GLASS_HEX, 0.30f)
            liquid(0.58f, 0.05f, 0.55f * s)
            graduations(0.55f, 0.25f, 0.75f, 3)
        }
        ApparatusKind.ROUND_FLASK, ApparatusKind.DISTILL_FLASK -> {
            sphere(Vec3(p.x, p.y + 0.68f * s, p.z), 0.68f * s, GLASS_HEX, 0.28f)
            lathe(Vec3(p.x, p.y + 1.15f * s, p.z), prof(0.24f to 0f, 0.24f to 0.75f, 0.28f to 0.82f), GLASS_HEX, 0.32f)
            liquid(0.52f, 0.12f, 0.55f * s)
            lathe(Vec3(p.x, p.y + 1.88f * s, p.z), prof(0.20f to 0f, 0.26f to 0.16f, 0.30f to 0.22f), 0xF59E0B, 0.9f)
            if (comp.kind == ApparatusKind.DISTILL_FLASK) {
                tubePath(listOf(Vec3(p.x + 0.22f * s, p.y + 1.55f * s, p.z),
                    Vec3(p.x + 0.85f * s, p.y + 1.25f * s, p.z),
                    Vec3(p.x + 1.15f * s, p.y + 0.85f * s, p.z)), 0.11f * s, GLASS_HEX, 0.4f)
            }
        }
        ApparatusKind.VOLUMETRIC -> {
            sphere(Vec3(p.x, p.y + 0.55f * s, p.z), 0.60f * s, GLASS_HEX, 0.28f)
            lathe(Vec3(p.x, p.y + 0.95f * s, p.z), prof(0.17f to 0f, 0.17f to 1.25f, 0.21f to 1.32f), GLASS_HEX, 0.32f)
            liquid(0.48f, 0.08f, 0.75f * s)
            graduations(0.175f, 1.95f, 1.95f, 0)
            lathe(Vec3(p.x, p.y + 2.28f * s, p.z), prof(0.14f to 0f, 0.20f to 0.14f), 0x14B8A6, 0.95f)
        }
        ApparatusKind.BURETTE -> {
            lathe(p, prof(0.02f to 0f, 0.05f to 0.28f, 0.13f to 0.42f, 0.13f to 2.35f, 0.16f to 2.42f), GLASS_HEX, 0.34f)
            liquid(0.10f, 0.45f, 1.55f * s)
            graduations(0.135f, 0.6f, 2.25f, 9)
            box(Vec3(p.x + 0.20f * s, p.y + 0.38f * s, p.z), Vec3(0.34f * s, 0.10f * s, 0.12f * s), 0xF59E0B, 0.95f)
        }
        ApparatusKind.FUNNEL, ApparatusKind.SEP_FUNNEL -> {
            if (comp.kind == ApparatusKind.SEP_FUNNEL) {
                sphere(Vec3(p.x, p.y + 1.05f * s, p.z), 0.48f * s, GLASS_HEX, 0.30f)
                liquid(0.38f, 0.70f, 0.45f * s)
                lathe(Vec3(p.x, p.y + 1.45f * s, p.z), prof(0.15f to 0f, 0.15f to 0.35f, 0.19f to 0.42f), GLASS_HEX, 0.34f)
            } else {
                lathe(Vec3(p.x, p.y + 0.55f * s, p.z), prof(0.10f to 0f, 0.62f to 0.75f, 0.66f to 0.82f), GLASS_HEX, 0.32f)
                lathe(Vec3(p.x, p.y + 0.62f * s, p.z), prof(0.08f to 0f, 0.52f to 0.62f), 0xFFFFFF, 0.85f)
            }
            cylinderBetween(Vec3(p.x, p.y, p.z), Vec3(p.x, p.y + 0.62f * s, p.z), 0.07f * s, GLASS_HEX, 0.45f)
            box(Vec3(p.x + 0.16f * s, p.y + 0.55f * s, p.z), Vec3(0.28f * s, 0.09f * s, 0.11f * s), 0x14B8A6, 0.95f)
        }
        ApparatusKind.BOTTLE -> {
            lathe(p, prof(0.01f to 0f, 0.42f to 0f, 0.45f to 0.08f, 0.45f to 0.95f,
                0.20f to 1.18f, 0.20f to 1.42f, 0.24f to 1.48f), GLASS_HEX, 0.34f)
            liquid(0.40f, 0.05f, 0.70f * s)
            lathe(Vec3(p.x, p.y + 0.42f * s, p.z), prof(0.46f to 0f, 0.46f to 0.38f), 0xFFFFFF, 0.88f)
            lathe(Vec3(p.x, p.y + 1.42f * s, p.z), prof(0.22f to 0f, 0.24f to 0.18f), 0x0F766E, 0.95f)
        }
        ApparatusKind.CONDENSER -> {
            val a = Vec3(p.x - 0.75f * s, p.y + 1.55f * s, p.z)
            val b = Vec3(p.x + 0.85f * s, p.y + 0.45f * s, p.z)
            cylinderBetween(a, b, 0.30f * s, GLASS_HEX, 0.30f, seg = 18)
            cylinderBetween(a, b, 0.13f * s, 0x7DD3FC, 0.55f)
            cylinderBetween(Vec3(p.x + 0.55f * s, p.y + 0.62f * s, p.z),
                Vec3(p.x + 0.55f * s, p.y + 0.05f * s, p.z), 0.08f * s, GLASS_HEX, 0.5f)
            cylinderBetween(Vec3(p.x - 0.45f * s, p.y + 1.42f * s, p.z),
                Vec3(p.x - 0.45f * s, p.y + 1.95f * s, p.z), 0.08f * s, GLASS_HEX, 0.5f)
        }
        ApparatusKind.LAMP -> {
            lathe(p, prof(0.01f to 0f, 0.48f to 0f, 0.52f to 0.10f, 0.38f to 0.55f, 0.20f to 0.68f, 0.20f to 0.82f), 0x38BDF8, 0.55f)
            cylinderBetween(Vec3(p.x, p.y + 0.78f * s, p.z), Vec3(p.x, p.y + 0.98f * s, p.z), 0.07f * s, 0x334155, 1f)
            if (heating) {
                val flick = 1f + 0.14f * sin(time * 11f + comp.id)
                lathe(Vec3(p.x, p.y + 0.95f * s, p.z),
                    prof(0.20f to 0f, 0.24f to 0.28f * flick, 0.10f to 0.72f * flick, 0.01f to 1.02f * flick), 0xF97316, 0.78f)
                lathe(Vec3(p.x, p.y + 0.95f * s, p.z),
                    prof(0.11f to 0f, 0.13f to 0.22f * flick, 0.04f to 0.52f * flick, 0.01f to 0.70f * flick), 0xFDE68A, 0.9f)
                lathe(Vec3(p.x, p.y + 0.95f * s, p.z),
                    prof(0.05f to 0f, 0.05f to 0.18f * flick, 0.01f to 0.30f * flick), 0x38BDF8, 0.9f)
            }
        }
        ApparatusKind.STAND -> {
            box(Vec3(p.x, p.y + 0.06f * s, p.z), Vec3(1.15f * s, 0.12f * s, 0.72f * s), DARK_HEX, 1f)
            cylinderBetween(Vec3(p.x - 0.42f * s, p.y, p.z), Vec3(p.x - 0.42f * s, p.y + 2.35f * s, p.z), 0.055f * s, METAL_HEX, 1f)
            cylinderBetween(Vec3(p.x - 0.42f * s, p.y + 1.85f * s, p.z), Vec3(p.x + 0.55f * s, p.y + 1.85f * s, p.z), 0.045f * s, METAL_HEX, 1f)
            lathe(Vec3(p.x + 0.55f * s, p.y + 1.82f * s, p.z), prof(0.34f to 0f, 0.36f to 0.07f), METAL_HEX, 0.9f)
            box(Vec3(p.x - 0.42f * s, p.y + 1.85f * s, p.z), Vec3(0.20f * s, 0.20f * s, 0.20f * s), 0xF59E0B, 1f)
        }
        ApparatusKind.BALANCE -> {
            box(Vec3(p.x, p.y + 0.28f * s, p.z), Vec3(1.25f * s, 0.56f * s, 0.95f * s), 0xE2E8F0, 1f)
            lathe(Vec3(p.x - 0.25f * s, p.y + 0.58f * s, p.z), prof(0.38f to 0f, 0.40f to 0.08f), METAL_HEX, 1f)
            box(Vec3(p.x + 0.34f * s, p.y + 0.34f * s, p.z + 0.49f * s), Vec3(0.42f * s, 0.22f * s, 0.03f * s), 0x0F766E, 1f)
        }
        ApparatusKind.CRUCIBLE -> {
            lathe(p, prof(0.01f to 0f, 0.34f to 0f, 0.46f to 0.55f, 0.50f to 0.62f), 0xF8FAFC, 0.95f)
            lathe(Vec3(p.x, p.y + 0.60f * s, p.z), prof(0.50f to 0f, 0.52f to 0.08f, 0.20f to 0.16f), 0xE2E8F0, 0.95f)
            if (heating) sphere(Vec3(p.x, p.y + 0.30f * s, p.z), 0.30f * s, 0xF97316, 0.45f)
        }
        ApparatusKind.DISH -> {
            lathe(p, prof(0.01f to 0f, 0.42f to 0f, 0.72f to 0.34f, 0.76f to 0.40f), 0xF8FAFC, 0.92f)
            liquid(0.55f, 0.06f, 0.20f * s)
        }
        ApparatusKind.THERMOMETER -> {
            cylinderBetween(Vec3(p.x, p.y + 0.15f * s, p.z), Vec3(p.x, p.y + 1.95f * s, p.z), 0.07f * s, GLASS_HEX, 0.5f)
            sphere(Vec3(p.x, p.y + 0.14f * s, p.z), 0.13f * s, 0xDC2626, 0.95f)
            cylinderBetween(Vec3(p.x, p.y + 0.15f * s, p.z), Vec3(p.x, p.y + (0.6f + fill) * s, p.z), 0.03f * s, 0xDC2626, 1f)
            graduations(0.075f, 0.5f, 1.8f, 7)
        }
        ApparatusKind.METER -> {
            box(Vec3(p.x, p.y + 0.55f * s, p.z), Vec3(1.05f * s, 1.10f * s, 0.62f * s), 0x164E63, 1f)
            box(Vec3(p.x, p.y + 0.78f * s, p.z + 0.33f * s), Vec3(0.72f * s, 0.42f * s, 0.03f * s), 0xA5F3FC, 1f)
            cylinderBetween(Vec3(p.x + 0.30f * s, p.y + 0.55f * s, p.z + 0.33f * s),
                Vec3(p.x + 0.30f * s, p.y + 0.10f * s, p.z + 0.33f * s), 0.035f * s, 0xF59E0B, 1f)
        }
        ApparatusKind.DROPPER -> {
            cylinderBetween(Vec3(p.x, p.y + 0.05f * s, p.z), Vec3(p.x, p.y + 1.45f * s, p.z), 0.06f * s, GLASS_HEX, 0.5f)
            sphere(Vec3(p.x, p.y + 1.62f * s, p.z), 0.20f * s, 0xDC2626, 0.9f)
            liquid(0.045f, 0.15f, 0.8f * s)
        }
        ApparatusKind.CELL -> {
            box(Vec3(p.x, p.y + 0.62f * s, p.z), Vec3(1.45f * s, 1.24f * s, 0.95f * s), GLASS_HEX, 0.28f)
            box(Vec3(p.x, p.y + 0.42f * s, p.z), Vec3(1.32f * s, 0.78f * s, 0.82f * s), liquidHex, 0.75f)
            box(Vec3(p.x - 0.42f * s, p.y + 0.95f * s, p.z), Vec3(0.14f * s, 1.15f * s, 0.62f * s), 0x94A3B8, 1f)
            box(Vec3(p.x + 0.42f * s, p.y + 0.95f * s, p.z), Vec3(0.14f * s, 1.15f * s, 0.62f * s), 0xD97706, 1f)
        }
        ApparatusKind.ELECTRODE -> {
            box(Vec3(p.x, p.y + 0.75f * s, p.z), Vec3(0.42f * s, 1.50f * s, 0.10f * s),
                when { comp.name.contains("铜") -> 0xD97706; comp.name.contains("锌") -> 0x94A3B8; else -> 0x475569 }, 1f)
        }
        ApparatusKind.POWER -> {
            box(Vec3(p.x, p.y + 0.42f * s, p.z), Vec3(1.15f * s, 0.84f * s, 0.72f * s), 0x1F2937, 1f)
            sphere(Vec3(p.x - 0.28f * s, p.y + 0.92f * s, p.z), 0.11f * s, 0xDC2626, 1f)
            sphere(Vec3(p.x + 0.28f * s, p.y + 0.92f * s, p.z), 0.11f * s, 0x111827, 1f)
        }
        ApparatusKind.TUBE -> {
            tubePath(listOf(Vec3(p.x - 0.65f * s, p.y + 0.25f * s, p.z),
                Vec3(p.x - 0.30f * s, p.y + 1.05f * s, p.z),
                Vec3(p.x + 0.35f * s, p.y + 1.15f * s, p.z),
                Vec3(p.x + 0.70f * s, p.y + 0.35f * s, p.z)), 0.075f * s, GLASS_HEX, 0.55f)
        }
        ApparatusKind.WATER_BATH -> {
            lathe(p, prof(0.01f to 0f, 0.78f to 0f, 0.82f to 0.08f, 0.82f to 0.85f, 0.86f to 0.92f), METAL_HEX, 0.85f)
            liquid(0.74f, 0.08f, 0.62f * s)
            if (heating) {
                for (i in 0 until 5) {
                    val ph = (time * 0.35f + i * 0.21f) % 1f
                    sphere(Vec3(p.x + sin(i * 2.4f) * 0.4f * s, p.y + (0.95f + ph * 0.7f) * s, p.z),
                        (0.10f + ph * 0.12f) * s, 0xFFFFFF, 0.35f * (1 - ph))
                }
            }
        }
        ApparatusKind.MORTAR -> {
            lathe(p, prof(0.01f to 0f, 0.45f to 0f, 0.68f to 0.42f, 0.72f to 0.50f), 0xE2E8F0, 0.95f)
            cylinderBetween(Vec3(p.x + 0.15f * s, p.y + 0.35f * s, p.z),
                Vec3(p.x + 0.62f * s, p.y + 1.05f * s, p.z), 0.09f * s, 0xCBD5E1, 1f)
        }
        ApparatusKind.CARD -> {
            box(Vec3(p.x, p.y + 0.72f * s, p.z), Vec3(0.95f * s, 1.35f * s, 0.05f * s), 0xF8FAFC, 0.96f)
            for (i in 0 until 4) {
                box(Vec3(p.x, p.y + (1.12f - i * 0.24f) * s, p.z + 0.04f * s),
                    Vec3(0.68f * s, 0.07f * s, 0.02f * s), 0x14B8A6, 0.9f)
            }
        }
        ApparatusKind.MODEL_BALLS -> {
            val cols = listOf(0xDC2626, 0x2563EB, 0xF8FAFC, 0x334155, 0xFACC15)
            val pts = listOf(Vec3(0f, 0.75f, 0f), Vec3(-0.55f, 0.35f, 0.25f), Vec3(0.55f, 0.35f, 0.25f),
                Vec3(0f, 0.35f, -0.55f), Vec3(0.35f, 1.15f, -0.2f))
            pts.forEachIndexed { i, q ->
                sphere(p + q * s, 0.26f * s, cols[i % cols.size], 1f)
                if (i > 0) cylinderBetween(p + pts[0] * s, p + q * s, 0.05f * s, 0xE2E8F0, 1f)
            }
        }
        ApparatusKind.TOOL -> {
            cylinderBetween(Vec3(p.x - 0.5f * s, p.y + 0.25f * s, p.z),
                Vec3(p.x + 0.55f * s, p.y + 1.05f * s, p.z), 0.06f * s, METAL_HEX, 1f)
            box(Vec3(p.x + 0.58f * s, p.y + 1.08f * s, p.z), Vec3(0.30f * s, 0.16f * s, 0.08f * s), 0xF59E0B, 1f)
        }
        ApparatusKind.SOLID_PILE -> {
            lathe(p, prof(0.62f to 0f, 0.40f to 0.34f, 0.12f to 0.62f, 0.01f to 0.72f), liquidHex, 0.95f)
            for (i in 0 until 7) {
                val ang = i * 2.4f
                sphere(Vec3(p.x + cos(ang) * 0.38f * s, p.y + 0.16f * s, p.z + sin(ang) * 0.38f * s),
                    0.13f * s, liquidHex, 1f)
            }
        }
    }
}

@Composable
fun ExperimentSceneCanvas(
    item: Experiment, config: ExperimentSceneConfig,
    yaw: Float, pitch: Float, zoom: Float, progress: Float, time: Float,
    activeIndex: Int, showLabels: Boolean, amount: Float,
    modifier: Modifier = Modifier
) {
    val measurer = rememberTextMeasurer()
    Canvas(modifier) {
        val comps = buildSceneComponents(item)
        val proj = Projector(yaw, pitch, min(size.width, size.height) * 0.115f * zoom,
            Offset(size.width / 2, size.height * 0.56f))
        val b = SceneBuilder()
        b.box(Vec3(0f, -1.62f, 0f), Vec3(7.6f, 0.22f, 4.6f), 0x0B2E35, 1f)
        b.box(Vec3(0f, -1.48f, 0f), Vec3(7.6f, 0.06f, 4.6f), 0x115E59, 0.9f)
        val heating = config.template in listOf("heating", "distillation") ||
            item.apparatus.any { it.contains("酒精灯") || it.contains("喷灯") }
        val liquidHex = lerpHex(config.colorStart, config.colorEnd, progress)
        for (comp in comps) {
            val fill = if (comp.isMain) 0.35f + 0.5f * progress else 0.55f
            b.apparatus(comp, if (comp.isMain) liquidHex else config.colorStart,
                fill, time, heating && progress > 0.05f)
        }
        val main = comps.firstOrNull { it.isMain }
        if (main != null) {
            val target = comps.firstOrNull { it.kind == ApparatusKind.GAS_JAR || (it.kind == ApparatusKind.CONICAL && !it.isMain) }
                ?: comps.last()
            if (target.id != main.id && config.template in listOf("gasPrep", "distillation", "extraction")) {
                b.tubePath(listOf(
                    Vec3(main.pos.x + 0.3f, main.pos.y + 1.95f, main.pos.z),
                    Vec3((main.pos.x + target.pos.x) / 2, main.pos.y + 2.45f, (main.pos.z + target.pos.z) / 2),
                    Vec3(target.pos.x, target.pos.y + 1.55f, target.pos.z)), 0.07f, GLASS_HEX, 0.55f)
            }
            if (config.template in listOf("galvanic", "electrolysis")) {
                b.tubePath(listOf(
                    Vec3(main.pos.x - 0.55f, main.pos.y + 1.75f, main.pos.z),
                    Vec3(main.pos.x, main.pos.y + 2.55f, main.pos.z),
                    Vec3(main.pos.x + 0.55f, main.pos.y + 1.75f, main.pos.z)), 0.045f, 0xF59E0B, 1f)
            }
        }
        val light = Vec3(-0.45f, 0.8f, 0.65f).normalized()
        data class Drawn(val pts: List<Offset>, val depth: Float, val hex: Int, val alpha: Float, val shade: Float)
        val drawn = b.faces.map { face ->
            val ps = face.pts.map { proj.project(it) }
            val depth = ps.map { it.second }.average().toFloat()
            var shade = 0.82f
            if (face.pts.size >= 3) {
                val n = (face.pts[1] - face.pts[0]).cross(face.pts[2] - face.pts[0]).normalized()
                shade = 0.62f + 0.55f * abs(n.dot(light))
            }
            Drawn(ps.map { it.first }, depth, face.hex, face.alpha, shade)
        }.sortedBy { it.depth }
        for (f in drawn) {
            if (f.pts.isEmpty()) continue
            val path = Path().apply {
                moveTo(f.pts[0].x, f.pts[0].y)
                f.pts.drop(1).forEach { lineTo(it.x, it.y) }
                close()
            }
            drawPath(path, hexColor(f.hex, (f.alpha * min(f.shade, 1.12f)).coerceIn(0f, 1f)))
            drawPath(path, Color.White.copy(alpha = 0.10f), style = Stroke(0.6f))
        }
        // 现象粒子
        if (main != null) {
            drawPhenomenonParticles(config, main, proj, progress, time, amount, liquidHex) { text, pt, color, sizeSp ->
                val layout = measurer.measure(text, TextStyle(color = color, fontSize = sizeSp.sp, fontWeight = FontWeight.Bold))
                drawText(layout, topLeft = Offset(pt.x - layout.size.width / 2, pt.y - layout.size.height / 2))
            }
        }
        for (comp in comps) {
            val basePt = proj.project(Vec3(comp.pos.x, comp.pos.y + 0.03f, comp.pos.z)).first
            if (comp.id == activeIndex) {
                val r = 52f * zoom * comp.scale
                drawOval(Palette.Amber, topLeft = Offset(basePt.x - r, basePt.y - r * 0.28f),
                    size = Size(r * 2, r * 0.56f),
                    style = Stroke(2.6f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(7f, 5f))))
            }
            if (showLabels) {
                val top = proj.project(Vec3(comp.pos.x, comp.pos.y + 2.15f * comp.scale, comp.pos.z)).first
                drawLine(Palette.Mint.copy(alpha = 0.45f), Offset(top.x, top.y + 12f),
                    Offset(basePt.x, basePt.y - 30f * comp.scale), 1f)
                val layout = measurer.measure(comp.name, TextStyle(
                    color = if (comp.id == activeIndex) Palette.Amber else Color.White.copy(alpha = 0.92f),
                    fontSize = if (comp.id == activeIndex) 12.sp else 10.5.sp,
                    fontWeight = FontWeight.Bold))
                drawText(layout, topLeft = Offset(top.x - layout.size.width / 2, top.y - layout.size.height / 2))
            }
        }
    }
}

private fun seeded(i: Int, salt: Float): Float {
    val v = sin(i * 127.1f + salt * 311.7f) * 43758.5453f
    return v - floor(v)
}

private fun androidx.compose.ui.graphics.drawscope.DrawScope.drawPhenomenonParticles(
    config: ExperimentSceneConfig, main: SceneComponent, proj: Projector,
    progress: Float, time: Float, amount: Float, liquidHex: Int,
    drawLabel: (String, Offset, Color, Float) -> Unit
) {
    val intensity = 0.25f + 0.75f * progress
    val count = max((46 * intensity * (0.6f + amount / 30f)).toInt(), 6)
    val cx = main.pos.x; val cz = main.pos.z; val baseY = main.pos.y
    for (i in 0 until count) {
        val r1 = seeded(i, 1f); val r2 = seeded(i, 2f); val r3 = seeded(i, 3f)
        val phase = (time * (0.25f + r3 * 0.4f) + r1) % 1f
        var pos = Vec3(cx + (r1 - 0.5f) * 0.85f, baseY + 0.25f + phase * 1.05f, cz + (r2 - 0.5f) * 0.7f)
        var radius = 3.5f + r3 * 4f
        var color = Color.White.copy(alpha = 0.75f)
        when (config.phenomenon) {
            "bubbles" -> { radius = 2.5f + phase * 5f; color = Color.White.copy(alpha = 0.85f - phase * 0.4f) }
            "precipitate" -> {
                pos = Vec3(pos.x, if (phase > 0.85f) baseY + 0.18f + r2 * 0.15f else baseY + 1.25f - phase * 1.0f, pos.z)
                color = hexColor(config.colorEnd, 0.95f); radius = 3f + r3 * 3f
            }
            "crystals" -> {
                pos = Vec3(pos.x, baseY + 0.16f + r2 * 0.35f * progress, pos.z)
                color = hexColor(config.colorEnd, 0.95f); radius = 3f + progress * 5f * r3
            }
            "sparks" -> {
                val ang = r1 * 2f * PI.toFloat()
                pos = Vec3(cx + cos(ang) * phase * 1.5f,
                    baseY + 1.0f + phase * 1.3f - phase * phase * 1.6f, cz + sin(ang) * phase * 1.1f)
                color = Color(0xFFF97316).copy(alpha = 1 - phase); radius = max(3.5f - phase * 2f, 0.8f)
            }
            "smoke" -> {
                pos = Vec3(pos.x, baseY + 1.5f + phase * 1.5f, pos.z)
                radius = 7f + phase * 16f; color = Color.White.copy(alpha = 0.30f * (1 - phase))
            }
            "mirror" -> {
                pos = Vec3(cx + cos(r1 * 2f * PI.toFloat()) * 0.42f, baseY + 0.3f + r2 * 1.0f, cz + 0.30f)
                color = Color.White.copy(alpha = 0.9f); radius = 3f + r3 * 3f
            }
            "layers" -> {
                pos = Vec3(pos.x, baseY + if (i % 2 == 0) 0.35f + r2 * 0.3f else 0.85f + r2 * 0.3f, pos.z)
                color = hexColor(if (i % 2 == 0) config.colorStart else config.colorEnd, 0.9f)
            }
            "flameColor" -> {
                pos = Vec3(cx + (r1 - 0.5f) * 0.5f, baseY + 1.1f + phase * 1.1f, cz)
                color = hexColor(config.colorEnd, 0.85f * (1 - phase)); radius = 6f + phase * 10f
            }
            "beam" -> {
                pos = Vec3(cx - 1.6f + phase * 3.2f, baseY + 0.85f + (r2 - 0.5f) * 0.18f, cz + (r3 - 0.5f) * 0.3f)
                color = Color.Red.copy(alpha = 0.9f); radius = 2.6f
            }
            else -> {
                val ang = r1 * 2f * PI.toFloat() + time * 0.9f
                pos = Vec3(cx + cos(ang) * (0.15f + r2 * 0.38f), baseY + 0.3f + phase * 0.95f,
                    cz + sin(ang) * (0.15f + r2 * 0.3f))
                color = hexColor(liquidHex, 0.95f); radius = 3.5f + r3 * 3.5f
            }
        }
        val pt = proj.project(pos).first
        drawCircle(color, radius = radius, center = pt)
        if (config.phenomenon == "crystals") {
            drawCircle(Color.White.copy(alpha = 0.7f), radius = radius, center = pt, style = Stroke(0.8f))
        }
    }
    if (config.phenomenon == "beam") {
        val a = proj.project(Vec3(cx - 2.2f, baseY + 0.9f, cz)).first
        val b = proj.project(Vec3(cx + 1.8f, baseY + 0.8f, cz)).first
        drawLine(Color.Red.copy(alpha = 0.55f), a, b, strokeWidth = 7f)
        drawLine(Color.Red.copy(alpha = 0.95f), a, b, strokeWidth = 2.2f)
    }
    if (config.template in listOf("galvanic", "electrolysis")) {
        for (i in 0 until 10) {
            val t = (time * 0.45f + i / 10f) % 1f
            val ang = PI.toFloat() * (1 - t)
            val pos = Vec3(cx + cos(ang) * 0.55f, baseY + 1.78f + sin(ang) * 0.72f, cz)
            val pt = proj.project(pos).first
            drawCircle(Palette.Amber, radius = 5f, center = pt)
            drawLabel("e⁻", pt, Color.Black, 8f)
        }
        for (i in 0 until 12) {
            val t = (time * 0.3f + seeded(i, 7f)) % 1f
            val toLeft = i % 2 == 0
            val x = cx + if (toLeft) 0.45f - t * 0.9f else -0.45f + t * 0.9f
            val pos = Vec3(x, baseY + 0.45f + seeded(i, 8f) * 0.75f, cz + (seeded(i, 9f) - 0.5f) * 0.5f)
            val pt = proj.project(pos).first
            drawCircle(if (toLeft) Color.Blue.copy(alpha = 0.9f) else Color.Red.copy(alpha = 0.9f),
                radius = 7f, center = pt)
            drawLabel(if (toLeft) "+" else "−", pt, Color.White, 10f)
        }
    }
    if (config.template in listOf("gasPrep", "distillation")) {
        for (i in 0 until 9) {
            val t = (time * 0.35f + i / 9f) % 1f
            val pos = Vec3(cx + 0.3f + t * 2.6f, baseY + 2.0f + sin(t * PI.toFloat()) * 0.45f, cz)
            drawCircle(hexColor(config.colorEnd, 0.9f), radius = 4.5f, center = proj.project(pos).first)
        }
    }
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
                    Text("已覆盖 ${Experiment3DCatalog.coveredCount} / ${ChemData.experiments.size} 条实验 · 每条按仪器清单逐件建模，自由视角 + 步骤动画 + 现象粒子 + 参数可调",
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
        item { Spacer(Modifier.height(16.dp)) }
    }
}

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
    var progress by remember { mutableFloatStateOf(0.15f) }
    var showLabels by remember { mutableStateOf(true) }
    var autoRotate by remember { mutableStateOf(false) }
    var param by remember { mutableFloatStateOf(config.paramDefault) }
    var amount by remember { mutableFloatStateOf(15f) }
    var speed by remember { mutableFloatStateOf(1f) }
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
        progress = if (steps.size <= 1) 0.6f else 0.12f + 0.83f * step / (steps.size - 1)
    }
    LaunchedEffect(playing, speed) {
        while (playing) {
            delay(90)
            progress += 0.012f * speed
            if (progress >= 1f) {
                if (step < steps.size - 1) {
                    step += 1
                    progress = step.toFloat() / max(steps.size, 1)
                } else { progress = 1f; playing = false }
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
                    .pointerInput(Unit) {
                        detectTransformGestures { _, pan, zoomChange, _ ->
                            autoRotate = false
                            yaw += pan.x * 0.011f
                            pitch = (pitch + pan.y * 0.009f).coerceIn(-0.25f, 1.25f)
                            zoom = (zoom * zoomChange).coerceIn(0.55f, 2.8f)
                        }
                    }
            ) {
                ExperimentSceneCanvas(item, config, yaw + if (autoRotate) time * 0.35f else 0f,
                    pitch, zoom, progress, time, activeIndex, showLabels, amount, Modifier.fillMaxSize())
                Column(Modifier.padding(14.dp)) {
                    Text(item.name, color = Color.White, fontSize = 17.sp, fontWeight = FontWeight.ExtraBold)
                    Text("${item.category} · 3D 装置（${item.apparatus.size} 件仪器/药品逐件建模）",
                        color = Palette.Mint, fontSize = 12.sp, fontWeight = FontWeight.Bold)
                }
                Row(Modifier.align(Alignment.BottomStart).fillMaxWidth().padding(12.dp),
                    horizontalArrangement = Arrangement.SpaceBetween) {
                    Text(config.particleLabel, color = Color.White.copy(alpha = 0.9f),
                        fontSize = 11.sp, fontWeight = FontWeight.Bold)
                    Text("步骤 ${step + 1}/${steps.size}", color = Palette.Amber,
                        fontSize = 11.sp, fontWeight = FontWeight.Bold)
                }
            }
        }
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
            PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(16.dp)) {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text("参数调节 · 实时读数", color = Palette.Mint, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold)
                    ParamSliderRow(config.paramName, param, config.paramMin..config.paramMax,
                        String.format("%.1f %s", param, config.paramUnit)) { param = it }
                    ParamSliderRow("试剂用量 / 浓度", amount, 1f..30f,
                        String.format("%.0f mL·相对", amount)) { amount = it }
                    ParamSliderRow("动画速度", speed, 0.3f..2.5f,
                        String.format("%.1f×", speed)) { speed = it }
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        ReadoutChip(readout.first, readout.second, Modifier.weight(1f))
                        ReadoutChip("相对速率", String.format("%.1f×", relativeRate), Modifier.weight(1f))
                        ReadoutChip("反应进度", "${(progress * 100).toInt()}%", Modifier.weight(1f))
                    }
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        ToggleChip("仪器标注", showLabels) { showLabels = !showLabels }
                        ToggleChip("自动旋转", autoRotate) { autoRotate = !autoRotate }
                        ToggleChip("复位视角", false) { yaw = 0.55f; pitch = 0.42f; zoom = 1f }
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
        item { Spacer(Modifier.height(16.dp)) }
    }
}

@Composable
fun ParamSliderRow(title: String, value: Float, range: ClosedFloatingPointRange<Float>,
                   text: String, onChange: (Float) -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(title, color = Palette.TextMain, fontSize = 14.sp, fontWeight = FontWeight.Bold,
            modifier = Modifier.size(width = 112.dp, height = 20.dp))
        Slider(value = value, onValueChange = onChange, valueRange = range,
            modifier = Modifier.weight(1f).padding(horizontal = 8.dp),
            colors = SliderDefaults.colors(thumbColor = Palette.Teal, activeTrackColor = Palette.Teal))
        Text(text, color = Palette.Muted, fontSize = 12.sp, fontWeight = FontWeight.Bold)
    }
}

@Composable
fun ReadoutChip(k: String, v: String, modifier: Modifier = Modifier) {
    Column(
        modifier.clip(RoundedCornerShape(14.dp)).background(Palette.Teal.copy(alpha = 0.12f))
            .padding(vertical = 10.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text(v, color = Palette.Teal, fontSize = 15.sp, fontWeight = FontWeight.ExtraBold, maxLines = 1)
        Text(k, color = Palette.Faint, fontSize = 11.sp, maxLines = 1)
    }
}
package com.tifen.chem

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