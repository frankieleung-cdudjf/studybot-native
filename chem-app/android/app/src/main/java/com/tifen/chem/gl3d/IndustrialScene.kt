package com.tifen.chem.gl3d

import com.tifen.chem.IndustrialStep
import com.tifen.chem.IndustrialTheme
import com.tifen.chem.Vec3
import com.tifen.chem.shortSceneLabel
import kotlin.math.max
import kotlin.math.sin

/**
 * 工业反应真 3D 全过程（lane11）：复用 OpenGL ES 3.0 PBR 引擎（GlSceneView），
 * 按 industrial.json 的 steps 逐步生成装置站：进料斗 → 各步装置（塔/炉/电解槽/
 * 结晶槽/吸收塔等按装置名建模）→ 管道连接 → 产物堆；粒子表现进料流动与各步现象。
 * progress（0~1）驱动逐站弹性生成（缩放+升起），activeIndex 高亮当前站；
 * 模型上只放简标（装置短名），仪器作用/步骤/产物/考场问题在 3D 下方分步卡呈现。
 * 粒子总量受画质档 particleBudget 约束（引擎内），帧率上限由 GlSceneView 节流联动。
 */

private const val IND_BASE_Y = -1.42f

/** 工业场景横向宽度（供 GlSceneView fitWidth 自适应取景）。 */
fun industrialFitWidth(theme: IndustrialTheme): Float {
    val n = max(theme.steps.size, 1)
    return max(8.6f, stationSpacing(n) * (n - 1) + 5.2f)
}

private fun stationSpacing(n: Int): Float = when {
    n <= 3 -> 3.1f
    n == 4 -> 2.85f
    n == 5 -> 2.6f
    n == 6 -> 2.4f
    else -> max(1.7f, 13.2f / (n - 1))
}

private enum class StationKind { TOWER, FURNACE, ELECTROLYZER, CRYSTALLIZER, CONDENSER, TANK, SEPARATOR, REACTOR }

private fun stationKind(step: IndustrialStep): StationKind {
    val n = step.apparatus + step.title
    return when {
        n.contains("电解") -> StationKind.ELECTROLYZER
        n.contains("炉") || n.contains("窑") || n.contains("高炉") -> StationKind.FURNACE
        n.contains("结晶") || n.contains("过滤") || n.contains("冷析") || n.contains("析") ->
            StationKind.CRYSTALLIZER
        n.contains("冷凝") || n.contains("精馏") || n.contains("分馏") -> StationKind.CONDENSER
        n.contains("萃取") || n.contains("分液") -> StationKind.SEPARATOR
        n.contains("塔") -> StationKind.TOWER
        n.contains("槽") || n.contains("罐") || n.contains("池") || n.contains("釜") -> StationKind.TANK
        else -> StationKind.REACTOR
    }
}

private class IndItem(
    val item: DrawItem, val step: Int, val centerX: Float, val baseModel: FloatArray
)

private class IndEmitter(
    val emitter: ParticleEmitter, val step: Int,
    val baseOrigin: Vec3, val baseTarget: Vec3?, val revealAt: Float
)

fun buildIndustrialScene(theme: IndustrialTheme): GlScene {
    val scene = GlScene("industrial-${theme.id}")
    val steps = theme.steps.ifEmpty {
        listOf(IndustrialStep(title = theme.title, apparatus = theme.title))
    }
    val n = steps.size
    val spacing = stationSpacing(n)
    val totalW = spacing * (n - 1)
    fun stationX(i: Int): Float = -totalW / 2f + i * spacing
    scene.shadowRadius = max(6.2f, totalW / 2f + 3.4f)
    scene.shadowCenter = Vec3(0f, -0.5f, 0f)
    scene.envIntensity = 0.82f
    scene.backgroundDim = 0.5f

    val items = ArrayList<IndItem>()
    val emitters = ArrayList<IndEmitter>()
    val glowCores = ArrayList<Pair<DrawItem, Int>>()

    fun add(
        step: Int, mesh: MeshData, material: GlMaterial,
        centerX: Float, sortCenter: Vec3 = Vec3(centerX, 0f, 0f), sortBias: Float = 0f
    ): DrawItem {
        val item = scene.add(mesh, material.copy(), Mat.identity(), step, "ind-$step", sortCenter)
        item.sortBias = sortBias
        items += IndItem(item, step, centerX, Mat.identity())
        return item
    }

    // ---- 环境：地面 + 长平台 + 背景立柱/灯带（不抢主体） ----
    scene.add(
        MeshBuilder().apply { disc(Vec3(0f, -2.78f, 0f), 17f, segIn = 64) }.build(),
        GlMaterial.ofHex(0x0D1B22, roughness = 0.32f, metalness = 0.15f).copy(),
        Mat.identity(), -1, "", Vec3(0f, -2.7f, 0f)
    )
    val platformW = totalW + 4.6f
    scene.add(
        MeshBuilder().apply {
            roundedBox(Vec3(0f, IND_BASE_Y - 0.16f, 0f), Vec3(platformW, 0.32f, 4.4f), exponent = 6f)
        }.build(),
        Mats.bench().copy(), Mat.identity(), -1, "", Vec3(0f, IND_BASE_Y, 0f)
    )
    scene.add(
        MeshBuilder().apply {
            box(Vec3(0f, IND_BASE_Y - 0.78f, 0f), Vec3(platformW - 0.7f, 0.95f, 3.9f))
        }.build(),
        GlMaterial.ofHex(0x12333B, roughness = 0.6f, metalness = 0.1f).copy(),
        Mat.identity(), -1, "", Vec3(0f, IND_BASE_Y - 0.8f, 0f)
    )
    val pillars = MeshBuilder()
    val pillarCount = max(3, n + 1)
    for (i in 0 until pillarCount) {
        val x = -platformW / 2f + 0.6f + i * (platformW - 1.2f) / max(pillarCount - 1, 1)
        pillars.cylinderBetween(
            Vec3(x, IND_BASE_Y, -2.05f), Vec3(x, IND_BASE_Y + 3.6f, -2.05f), 0.07f, segIn = 14
        )
    }
    pillars.cylinderBetween(
        Vec3(-platformW / 2f + 0.6f, IND_BASE_Y + 3.6f, -2.05f),
        Vec3(platformW / 2f - 0.6f, IND_BASE_Y + 3.6f, -2.05f), 0.06f, segIn = 14
    )
    scene.add(
        pillars.build(), Mats.darkMetal().copy(), Mat.identity(), -1, "",
        Vec3(0f, IND_BASE_Y + 2f, -2f)
    )

    // ---- 各步装置站 ----
    val stationTops = ArrayList<Vec3>()
    steps.forEachIndexed { i, step ->
        val cx = stationX(i)
        val kind = stationKind(step)
        val color = step.colorHex
        val bodyH = when (kind) {
            StationKind.TOWER, StationKind.CONDENSER -> 2.9f
            StationKind.FURNACE -> 2.45f
            StationKind.ELECTROLYZER, StationKind.SEPARATOR -> 1.55f
            else -> 2.1f
        }
        val topY = IND_BASE_Y + bodyH
        stationTops += Vec3(cx, topY, 0f)

        // 基座 + 彩色状态环
        add(i, MeshBuilder().apply {
            lathe(listOf(0.02f to 0f, 0.78f to 0f, 0.82f to 0.12f, 0.66f to 0.22f),
                segIn = 44, center = Vec3(cx, IND_BASE_Y, 0f))
        }.build(), Mats.darkMetal(), cx)
        val ringItem = add(i, MeshBuilder().apply {
            torus(Vec3(cx, IND_BASE_Y + 0.24f, 0f), 0.7f, 0.035f, segIn = 56, tubeSegIn = 10)
        }.build(), GlMaterial.emissiveOf(color, 1.1f), cx)
        ringItem.material.castShadow = false
        glowCores += ringItem to i

        when (kind) {
            StationKind.TOWER, StationKind.CONDENSER -> {
                // 塔体 + 分段环 + 塔顶穹顶 + 填料视窗（发光芯）
                add(i, MeshBuilder().apply {
                    lathe(
                        listOf(0.02f to 0.2f, 0.52f to 0.2f, 0.55f to 0.34f, 0.5f to bodyH - 0.42f,
                            0.42f to bodyH - 0.16f, 0.2f to bodyH - 0.02f, 0.02f to bodyH),
                        segIn = 48, center = Vec3(cx, IND_BASE_Y, 0f))
                }.build(), Mats.steel(), cx)
                val rings = MeshBuilder()
                for (r in 1..3) {
                    val y = IND_BASE_Y + 0.55f + r * (bodyH - 1.0f) / 3.4f
                    rings.torus(Vec3(cx, y, 0f), 0.535f, 0.045f, segIn = 48, tubeSegIn = 10)
                }
                if (kind == StationKind.CONDENSER) {
                    // 冷凝盘管
                    for (c in 0 until 4) {
                        val y = IND_BASE_Y + 0.8f + c * 0.42f
                        rings.torus(Vec3(cx, y, 0f), 0.66f, 0.05f, segIn = 48, tubeSegIn = 10)
                    }
                }
                add(i, rings.build(), Mats.copper(), cx)
                val core = add(i, MeshBuilder().apply {
                    lathe(listOf(0.02f to 0.42f, 0.34f to 0.42f, 0.34f to bodyH - 0.75f,
                        0.02f to bodyH - 0.6f), segIn = 36, center = Vec3(cx, IND_BASE_Y, 0f))
                }.build(), GlMaterial.emissiveOf(color, 0.85f, alpha = 0.5f, transparent = true),
                    cx, sortBias = 0.25f)
                core.material.depthWrite = false
                glowCores += core to i
            }
            StationKind.FURNACE -> {
                // 炉体（铸铁）+ 炉口发光 + 烟囱
                add(i, MeshBuilder().apply {
                    lathe(
                        listOf(0.02f to 0.2f, 0.72f to 0.2f, 0.78f to 0.5f, 0.68f to 1.55f,
                            0.5f to 1.95f, 0.34f to bodyH - 0.18f, 0.34f to bodyH, 0.02f to bodyH),
                        segIn = 48, center = Vec3(cx, IND_BASE_Y, 0f))
                }.build(), Mats.castIron(), cx)
                val mouth = add(i, MeshBuilder().apply {
                    ellipsoid(Vec3(cx, IND_BASE_Y + 0.72f, 0.66f), 0.3f, 0.3f, 0.12f, widthSegIn = 32, heightSegIn = 22)
                }.build(), GlMaterial.emissiveOf(0xFF7A1A, 2.0f), cx, sortBias = -0.1f)
                glowCores += mouth to i
                add(i, MeshBuilder().apply {
                    cylinderBetween(Vec3(cx + 0.42f, IND_BASE_Y + 1.7f, -0.25f),
                        Vec3(cx + 0.42f, IND_BASE_Y + bodyH + 0.75f, -0.25f), 0.16f, segIn = 28)
                    torus(Vec3(cx + 0.42f, IND_BASE_Y + bodyH + 0.75f, -0.25f),
                        0.17f, 0.04f, segIn = 32, tubeSegIn = 10)
                }.build(), Mats.darkMetal(), cx)
            }
            StationKind.ELECTROLYZER -> {
                // 电解槽箱体 + 液面 + 双电极 + 母线
                add(i, MeshBuilder().apply {
                    roundedBox(Vec3(cx, IND_BASE_Y + 0.85f, 0f), Vec3(1.55f, 1.3f, 1.05f),
                        exponent = 5f)
                }.build(), Mats.tealPlastic(), cx)
                val liquid = add(i, MeshBuilder().apply {
                    box(Vec3(cx, IND_BASE_Y + 1.42f, 0f), Vec3(1.38f, 0.14f, 0.9f))
                }.build(), Mats.liquid(color, 0.88f), cx, sortBias = 0.25f)
                glowCores += liquid to i
                add(i, MeshBuilder().apply {
                    box(Vec3(cx - 0.42f, IND_BASE_Y + 1.75f, 0f), Vec3(0.16f, 1.15f, 0.62f))
                    box(Vec3(cx + 0.42f, IND_BASE_Y + 1.75f, 0f), Vec3(0.16f, 1.15f, 0.62f))
                    cylinderBetween(Vec3(cx - 0.42f, IND_BASE_Y + 2.38f, 0f),
                        Vec3(cx + 0.42f, IND_BASE_Y + 2.38f, 0f), 0.045f, segIn = 14)
                }.build(), Mats.copper(), cx)
                val lamp = add(i, MeshBuilder().apply {
                    sphere(Vec3(cx, IND_BASE_Y + 2.55f, 0f), 0.13f, 28, 20)
                }.build(), GlMaterial.emissiveOf(0xFDE68A, 1.4f, alpha = 0.9f, transparent = true),
                    cx, sortBias = -0.15f)
                glowCores += lamp to i
            }
            StationKind.CRYSTALLIZER -> {
                // 结晶槽：玻璃锥体 + 晶体堆
                val glass = add(i, MeshBuilder().apply {
                    lathe(
                        listOf(0.16f to 0.24f, 0.3f to 0.62f, 0.66f to 1.55f, 0.7f to 1.95f,
                            0.62f to 2.05f), segIn = 48, center = Vec3(cx, IND_BASE_Y, 0f))
                }.build(), Mats.glass(0.24f), cx, sortBias = -0.3f)
                glass.material.depthWrite = false
                val crystals = MeshBuilder()
                for (c in 0 until 9) {
                    val ang = c * 2.4f
                    val rad = 0.14f + (c % 3) * 0.13f
                    crystals.crystal(
                        Vec3(cx + kotlin.math.cos(ang) * rad,
                            IND_BASE_Y + 0.72f + (c % 4) * 0.16f,
                            kotlin.math.sin(ang) * rad * 0.8f),
                        0.13f + (c % 3) * 0.035f
                    )
                }
                val crystalItem = add(i, crystals.build(),
                    GlMaterial.ofHex(color, roughness = 0.22f, metalness = 0.1f), cx,
                    sortBias = 0.2f)
                glowCores += crystalItem to i
            }
            StationKind.SEPARATOR -> {
                // 分液/萃取：玻璃罐 + 双层液体
                val glass = add(i, MeshBuilder().apply {
                    lathe(
                        listOf(0.02f to 0.24f, 0.55f to 0.24f, 0.6f to 0.5f, 0.6f to 1.7f,
                            0.44f to 2.0f, 0.2f to 2.12f, 0.02f to 2.16f),
                        segIn = 48, center = Vec3(cx, IND_BASE_Y, 0f))
                }.build(), Mats.glass(0.22f), cx, sortBias = -0.3f)
                glass.material.depthWrite = false
                add(i, MeshBuilder().apply {
                    lathe(listOf(0.02f to 0.34f, 0.5f to 0.34f, 0.5f to 0.95f, 0.02f to 0.98f),
                        segIn = 40, center = Vec3(cx, IND_BASE_Y, 0f))
                }.build(), Mats.liquid(0x38BDF8, 0.8f), cx, sortBias = 0.25f)
                val upper = add(i, MeshBuilder().apply {
                    lathe(listOf(0.02f to 0.98f, 0.5f to 0.98f, 0.5f to 1.5f, 0.02f to 1.53f),
                        segIn = 40, center = Vec3(cx, IND_BASE_Y, 0f))
                }.build(), Mats.liquid(color, 0.85f), cx, sortBias = 0.26f)
                glowCores += upper to i
            }
            StationKind.TANK, StationKind.REACTOR -> {
                // 反应釜/储罐：钢制罐体 + 穹顶 + 搅拌轴/视镜
                add(i, MeshBuilder().apply {
                    lathe(
                        listOf(0.02f to 0.22f, 0.62f to 0.22f, 0.68f to 0.45f, 0.68f to bodyH - 0.55f,
                            0.55f to bodyH - 0.22f, 0.28f to bodyH - 0.05f, 0.02f to bodyH),
                        segIn = 48, center = Vec3(cx, IND_BASE_Y, 0f))
                }.build(), Mats.steel(), cx)
                val core = add(i, MeshBuilder().apply {
                    lathe(listOf(0.02f to 0.5f, 0.46f to 0.5f, 0.46f to bodyH - 0.95f,
                        0.02f to bodyH - 0.8f), segIn = 36, center = Vec3(cx, IND_BASE_Y, 0f))
                }.build(), GlMaterial.emissiveOf(color, 0.8f, alpha = 0.45f, transparent = true),
                    cx, sortBias = 0.25f)
                core.material.depthWrite = false
                glowCores += core to i
                add(i, MeshBuilder().apply {
                    cylinderBetween(Vec3(cx, IND_BASE_Y + bodyH - 0.05f, 0f),
                        Vec3(cx, IND_BASE_Y + bodyH + 0.42f, 0f), 0.09f, segIn = 20)
                    sphere(Vec3(cx + 0.68f, IND_BASE_Y + 1.15f, 0.18f), 0.13f, 24, 18)
                }.build(), Mats.brass(), cx)
            }
        }

        // 顶部短管（与管道衔接）
        add(i, MeshBuilder().apply {
            cylinderBetween(Vec3(cx, topY - 0.12f, 0f), Vec3(cx, topY + 0.34f, 0f),
                0.11f, segIn = 22)
            torus(Vec3(cx, topY + 0.34f, 0f), 0.13f, 0.035f, segIn = 28, tubeSegIn = 10)
        }.build(), Mats.steel(), cx)

        // 简标（不拥挤）：装置短名 + 步序，详情在下方分步卡
        val labelText = "${i + 1} ${shortSceneLabel(step.apparatus.ifBlank { step.title }, 6)}"
        scene.labels.add(
            GlLabel(
                text = labelText,
                anchor = Vec3(cx, topY + 0.78f, 0f),
                heightWorld = 0.27f,
                style = GlLabel.STYLE_PILL,
                compId = i,
                leaderTo = Vec3(cx, topY + 0.36f, 0f)
            )
        )

        // 现象粒子（按 step.particle）
        val origin = Vec3(cx, IND_BASE_Y + 0.75f, 0f)
        val emitter = when (step.particle.lowercase()) {
            "bubbles" -> ParticleEmitter(ParticleKind.BUBBLES, origin, 42, 0.36f, 1.15f,
                0xE0F2FE, size = 0.055f, speed = 1.15f)
            "sparks" -> ParticleEmitter(ParticleKind.SPARKS,
                Vec3(cx, IND_BASE_Y + 1.15f, 0f), 46, 0.42f, 1.25f,
                0xF97316, size = 0.05f, additive = true, speed = 1.35f)
            "steam", "smoke" -> ParticleEmitter(ParticleKind.STEAM,
                Vec3(cx, topY + 0.4f, 0f), 30, 0.3f, 1.35f,
                0xE2E8F0, size = 0.2f, speed = 0.7f)
            "crystals" -> ParticleEmitter(ParticleKind.CRYSTALS, origin, 40, 0.4f, 0.85f,
                color, size = 0.05f, additive = true, speed = 0.6f)
            "precipitate" -> ParticleEmitter(ParticleKind.PRECIPITATE,
                Vec3(cx, IND_BASE_Y + 0.85f, 0f), 44, 0.38f, 0.95f,
                color, size = 0.045f, speed = 0.8f)
            "flame" -> ParticleEmitter(ParticleKind.FLAME,
                Vec3(cx, IND_BASE_Y + 0.65f, 0f), 40, 0.36f, 1.2f,
                0xF97316, 0xFDE68A, size = 0.1f, additive = true, speed = 1.25f)
            "layers" -> ParticleEmitter(ParticleKind.LAYERS, origin, 38, 0.38f, 0.95f,
                color, 0x38BDF8, size = 0.05f, speed = 0.7f)
            "gas", "gas_flow" -> ParticleEmitter(ParticleKind.SWIRL, origin, 40, 0.4f, 1.35f,
                color, size = 0.05f, speed = 1f)
            else -> ParticleEmitter(ParticleKind.SWIRL, origin, 40, 0.4f, 1.15f,
                color, size = 0.05f, speed = 1f)
        }
        scene.emitters.add(emitter)
        emitters += IndEmitter(emitter, i, emitter.origin, emitter.target, 0.45f)
    }

    // ---- 进料斗（首站左侧）+ 产物堆（末站右侧），随首/末步生成 ----
    val firstX = stationX(0) - spacing * 0.52f
    add(0, MeshBuilder().apply {
        lathe(listOf(0.14f to 0f, 0.2f to 0.35f, 0.62f to 1.15f, 0.66f to 1.32f),
            segIn = 40, center = Vec3(firstX, IND_BASE_Y + 0.85f, 0.55f))
        cylinderBetween(Vec3(firstX - 0.42f, IND_BASE_Y, 0.55f),
            Vec3(firstX - 0.3f, IND_BASE_Y + 1.05f, 0.55f), 0.05f, segIn = 12)
        cylinderBetween(Vec3(firstX + 0.42f, IND_BASE_Y, 0.55f),
            Vec3(firstX + 0.3f, IND_BASE_Y + 1.05f, 0.55f), 0.05f, segIn = 12)
    }.build(), Mats.copper(), firstX)
    val feedPile = MeshBuilder()
    for (c in 0 until 10) {
        val ang = c * 2.1f
        feedPile.sphere(
            Vec3(firstX + kotlin.math.cos(ang) * 0.3f, IND_BASE_Y + 2.18f + (c % 3) * 0.09f,
                0.55f + kotlin.math.sin(ang) * 0.24f), 0.13f, 20, 14
        )
    }
    add(0, feedPile.build(),
        GlMaterial.ofHex(steps.first().colorHex, roughness = 0.55f), firstX)
    scene.labels.add(
        GlLabel("进料", Vec3(firstX, IND_BASE_Y + 2.85f, 0.55f), 0.25f,
            GlLabel.STYLE_PILL, 0, Vec3(firstX, IND_BASE_Y + 2.35f, 0.55f))
    )
    val feedFlow = ParticleEmitter(
        ParticleKind.GAS_FLOW, Vec3(firstX, IND_BASE_Y + 1.7f, 0.4f),
        count = 22, spread = 0.05f, rise = 0.4f, colorHex = steps.first().colorHex,
        size = 0.055f, target = Vec3(stationX(0), stationTops[0].y + 0.2f, 0f), speed = 1f
    )
    scene.emitters.add(feedFlow)
    emitters += IndEmitter(feedFlow, 0, feedFlow.origin, feedFlow.target, 0.25f)

    val lastX = stationX(n - 1) + spacing * 0.52f
    val productCrystals = MeshBuilder()
    for (c in 0 until 12) {
        val ang = c * 1.9f
        val rad = 0.12f + (c % 4) * 0.13f
        productCrystals.crystal(
            Vec3(lastX + kotlin.math.cos(ang) * rad,
                IND_BASE_Y + 0.28f + (c % 3) * 0.17f,
                0.45f + kotlin.math.sin(ang) * rad * 0.8f),
            0.15f + (c % 3) * 0.04f
        )
    }
    val productItem = add(n - 1, productCrystals.build(),
        GlMaterial.emissiveOf(theme.colorHex, 0.55f), lastX)
    glowCores += productItem to (n - 1)
    add(n - 1, MeshBuilder().apply {
        lathe(listOf(0.02f to 0f, 0.72f to 0f, 0.78f to 0.14f, 0.6f to 0.24f),
            segIn = 40, center = Vec3(lastX, IND_BASE_Y, 0.45f))
    }.build(), Mats.darkMetal(), lastX)
    scene.labels.add(
        GlLabel("产物", Vec3(lastX, IND_BASE_Y + 1.35f, 0.45f), 0.25f,
            GlLabel.STYLE_PILL, n - 1, Vec3(lastX, IND_BASE_Y + 0.8f, 0.45f))
    )

    // ---- 站间管道 + 物料流动粒子（随目标站生成） ----
    for (i in 1 until n) {
        val from = Vec3(stationX(i - 1), stationTops[i - 1].y + 0.34f, 0f)
        val to = Vec3(stationX(i), stationTops[i].y + 0.34f, 0f)
        val mid = Vec3((from.x + to.x) / 2f, max(from.y, to.y) + 0.42f, 0f)
        val pipe = add(i, MeshBuilder().apply {
            tubePath(listOf(from, mid, to), 0.085f, segIn = 22)
            sphere(mid, 0.12f, 24, 18)
        }.build(), Mats.steel(), stationX(i), sortCenter = mid)
        pipe.sortBias = -0.1f
        val flow = ParticleEmitter(
            ParticleKind.GAS_FLOW, from, count = 24, spread = 0.05f, rise = 0.4f,
            colorHex = steps[i].colorHex, size = 0.055f, target = to, speed = 1.05f
        )
        scene.emitters.add(flow)
        emitters += IndEmitter(flow, i, flow.origin, flow.target, 0.3f)
    }

    // ---- 当前站高亮环 + 点光源 ----
    val highlightRing = scene.add(
        MeshBuilder().apply {
            torus(Vec3(0f, 0f, 0f), 0.98f, 0.04f, segIn = 64, tubeSegIn = 12)
        }.build(),
        GlMaterial.emissiveOf(0xFBBF24, 1.7f).copy(),
        Mat.compose(ty = IND_BASE_Y + 0.06f), -1, "highlightRing",
        Vec3(0f, IND_BASE_Y, 0f)
    )
    highlightRing.material.castShadow = false
    scene.pointLightHex = 0xFFD9A0
    scene.pointLightIntensity = 2.0f

    scene.onFrame = { st, sc ->
        val progress = st.progress.coerceIn(0f, 1f)
        fun reveal(step: Int): Float {
            val local = (progress * n - step).coerceIn(0f, 1f)
            // smoothstep 缓动：生成过程丝滑不跳变
            return local * local * (3f - 2f * local)
        }
        for (ind in items) {
            val e = reveal(ind.step)
            ind.item.visible = e > 0.015f
            if (!ind.item.visible) continue
            val s = 0.03f + 0.97f * e
            val yOff = -(1f - e) * 0.85f
            // 以站基座为中心缩放+升起
            val m = Mat.multiply(
                Mat.compose(tx = ind.centerX, ty = IND_BASE_Y + yOff, tz = 0f, sx = s, sy = s, sz = s),
                Mat.compose(tx = -ind.centerX, ty = -IND_BASE_Y, tz = 0f)
            )
            ind.item.model = Mat.multiply(m, ind.baseModel)
            ind.item.material.highlight =
                if (ind.step == st.activeIndex) 1f else 0f
        }
        for (label in sc.labels) {
            label.visible = label.compId < 0 || reveal(label.compId) > 0.5f
            label.highlighted = label.compId == st.activeIndex
        }
        for (ind in emitters) {
            val on = reveal(ind.step) > ind.revealAt
            ind.emitter.origin =
                if (on) ind.baseOrigin else Vec3(ind.baseOrigin.x, -80f, ind.baseOrigin.z)
            ind.emitter.target = ind.baseTarget?.let {
                if (on) it else Vec3(it.x, -80f, it.z)
            }
        }
        for ((core, step) in glowCores) {
            val active = step == st.activeIndex
            core.material.emissiveIntensity =
                (if (active) 1.5f + 0.45f * sin(st.time * 4.5f) else 0.75f) *
                    reveal(step)
        }
        val active = st.activeIndex.coerceIn(0, n - 1)
        val pulse = 1f + 0.05f * sin(st.time * 4.2f)
        highlightRing.model = Mat.compose(
            tx = stationX(active), ty = IND_BASE_Y + 0.06f, tz = 0f,
            sx = pulse, sy = 1f, sz = pulse
        )
        highlightRing.visible = reveal(active) > 0.2f
        sc.pointLightPos = Vec3(stationX(active), stationTops[active].y + 1.15f, 1.1f)
        sc.pointLightIntensity = 1.7f + 0.5f * sin(st.time * 3.1f)
    }
    return scene
}

/** 流程题节点 → 合成主题（无对应主题时也能按流程节点逐步生成 3D）。 */
fun industrialThemeFromFlow(
    id: String, title: String, flow: List<String>, colorHex: Int = 0x0D9488
): IndustrialTheme {
    val nodes = flow.ifEmpty { listOf("原料", "反应", "分离", "产物") }
    return IndustrialTheme(
        id = id, title = title, colorHex = colorHex,
        steps = nodes.mapIndexed { i, node ->
            IndustrialStep(
                title = node, apparatus = node,
                particle = when (i % 4) {
                    0 -> "gas"; 1 -> "flame"; 2 -> "bubbles"; else -> "crystals"
                },
                colorHex = listOf(0x38BDF8, 0xF97316, 0x2DD4BF, 0x84CC16, 0xA78BFA)[i % 5]
            )
        }
    )
}
