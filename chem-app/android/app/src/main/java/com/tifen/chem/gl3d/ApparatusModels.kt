package com.tifen.chem.gl3d

import com.tifen.chem.ApparatusKind
import com.tifen.chem.Experiment
import com.tifen.chem.ExperimentSceneConfig
import com.tifen.chem.SceneComponent
import com.tifen.chem.Vec3
import android.content.res.AssetManager
import android.util.Log
import com.tifen.chem.buildSceneComponents
import com.tifen.chem.lerpHex
import com.tifen.chem.shortSceneLabel
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.sin

/**
 * 精细实验装置建模：111 条实验按 apparatus 清单逐件建模（真 GPU 网格）。
 * 玻璃双壁（外壁+内壁+卷边）、液体+弯月面、刻度环、磨口塞、铁架台、冷凝管、
 * 滴定管活塞、火焰/气泡/沉淀/火花粒子、步骤高亮、液体颜色/液面动画、仪器标签。
 * 回转体 72 段。贴图走 assets/textures3d/，缺失回退纯色（见 TextureStore）。
 */
object Mats {
    fun glass(alpha: Float = 0.16f, tint: Int = 0xDFF3FF): GlMaterial = GlMaterial.textured(
        "glass", tintHex = tint, roughness = 0.35f, metalness = 0f, alpha = alpha,
        transparent = true, glass = true, castShadow = false, depthWrite = false
    )
    fun frostedGlass(): GlMaterial = GlMaterial.textured(
        "glass", tintHex = 0xE8F2F0, roughness = 0.85f, metalness = 0f, alpha = 0.55f,
        transparent = true, glass = true, castShadow = false, depthWrite = false
    )
    fun liquid(hex: Int, alpha: Float = 0.85f): GlMaterial = GlMaterial.ofHex(
        hex, roughness = 0.08f, alpha = alpha, transparent = true, liquid = true,
        castShadow = false, depthWrite = false
    )
    fun steel(): GlMaterial = GlMaterial.textured("brushed_steel", roughness = 1f, metalness = 1f)
    fun castIron(): GlMaterial = GlMaterial.textured("cast_iron", roughness = 1f, metalness = 1f)
    fun copper(): GlMaterial = GlMaterial.textured("copper", roughness = 1f, metalness = 1f)
    fun zinc(): GlMaterial = GlMaterial.textured("zinc", roughness = 1f, metalness = 1f)
    fun brass(): GlMaterial = GlMaterial.ofHex(0xC9973F, roughness = 0.32f, metalness = 1f)
    fun ceramic(tint: Int = 0xFFFFFF): GlMaterial =
        GlMaterial.textured("ceramic", tintHex = tint, roughness = 0.9f, metalness = 0f)
    fun rubber(tint: Int = 0x2B2F36): GlMaterial =
        GlMaterial.textured("rubber", tintHex = tint, roughness = 1f, metalness = 0f)
    fun cork(): GlMaterial = GlMaterial.textured("cork", roughness = 1f, metalness = 0f)
    fun wood(): GlMaterial = GlMaterial.textured("wood", roughness = 1f, metalness = 0f)
    fun tealPlastic(): GlMaterial = GlMaterial.textured("teal_plastic", roughness = 0.85f, metalness = 0f)
    fun paperLabel(): GlMaterial = GlMaterial.textured(
        "paper_label", roughness = 1f, metalness = 0f, doubleSided = true
    )
    fun bench(): GlMaterial = GlMaterial.textured("bench", roughness = 0.8f, metalness = 0f, uvScale = 2.2f)
    fun darkMetal(): GlMaterial = GlMaterial.ofHex(0x2E3B47, roughness = 0.45f, metalness = 0.85f)
    fun whitePlastic(): GlMaterial = GlMaterial.ofHex(0xEEF2F4, roughness = 0.42f, metalness = 0f)
    fun graduation(): GlMaterial = GlMaterial.ofHex(
        0xE6FFFA, roughness = 0.5f, alpha = 0.75f, transparent = true,
        castShadow = false, depthWrite = false
    )

    /**
     * OBJ usemtl -> PBR 材质：12 基础材质复用同名贴图集；变体复用基础贴图+因子
     * （与 materials.mtl 的 Kd/d 一致）：frosted_glass/amber_glass/liquid_*
     * 复用 glass 贴图，dark_marking 复用 rubber 贴图，mercury_red 复用 glass。
     */
    fun objMaterial(name: String): GlMaterial = when (name) {
        "bench" -> bench()
        "brushed_steel" -> steel()
        "cast_iron" -> castIron()
        "glass" -> glass(alpha = 0.22f)
        "frosted_glass" -> frostedGlass()
        "amber_glass" -> GlMaterial.textured(
            "glass", tintHex = 0x8A4B12, roughness = 0.5f, metalness = 0f, alpha = 0.42f,
            transparent = true, glass = true, castShadow = false, depthWrite = false
        )
        "rubber" -> rubber()
        "ceramic" -> ceramic()
        "cork" -> cork()
        "copper" -> copper()
        "zinc" -> zinc()
        "teal_plastic" -> tealPlastic()
        "paper_label" -> paperLabel()
        "wood" -> wood()
        "liquid_blue" -> liquid(0x1A57C7, alpha = 0.58f)
        "liquid_amber" -> liquid(0xB86B1A, alpha = 0.62f)
        "dark_marking" -> GlMaterial.textured(
            "rubber", tintHex = 0x8C8C94, roughness = 0.8f, metalness = 0f
        )
        "mercury_red" -> GlMaterial.ofHex(
            0xC70D0B, roughness = 0.2f, alpha = 0.92f, transparent = true,
            castShadow = false, depthWrite = false
        )
        else -> GlMaterial.ofHex(0x94A3B8, roughness = 0.5f)
    }

    /** OBJ 部件透明排序偏置：玻璃外壁后画、静态液体先画（与程序化版一致） */
    fun objSortBias(materialName: String): Float = when (materialName) {
        "glass", "amber_glass" -> -0.35f
        "frosted_glass" -> -0.28f
        "liquid_blue", "liquid_amber", "mercury_red" -> 0.25f
        else -> 0f
    }
}

/** 单件仪器的建模上下文：局部坐标 -> 世界（位置+统一缩放） */
class ApparatusBuilder(
    val scene: GlScene,
    val comp: SceneComponent,
    val dynamics: MutableList<(GlFrameState) -> Unit>,
    val assets: AssetManager? = null
) {
    val base: FloatArray = Mat.compose(
        comp.pos.x, comp.pos.y, comp.pos.z,
        sx = comp.scale, sy = comp.scale, sz = comp.scale
    )
    val s: Float get() = comp.scale
    val p: Vec3 get() = comp.pos

    fun world(local: Vec3): Vec3 = Vec3(p.x + local.x * s, p.y + local.y * s, p.z + local.z * s)

    fun add(
        mesh: MeshData, material: GlMaterial, local: FloatArray = Mat.identity(),
        tag: String = "", sortBias: Float = 0f, sortLocal: Vec3 = Vec3(0f, 0.7f, 0f)
    ): DrawItem {
        val model = Mat.multiply(base, local)
        val item = scene.add(mesh, material.copy(), model, comp.id, tag, world(sortLocal))
        item.sortBias = sortBias
        return item
    }

    fun mesh(block: MeshBuilder.() -> Unit): MeshData = MeshBuilder().apply(block).build()

    /**
     * 加入 OBJ 模型本体：按包围盒高度归一化到 spec.targetHeight，底面落 liftY，
     * 绕底面中心倾斜（冷凝管/滴管/温度计）；冷凝管以中心为枢轴（liftY 为中心高）。
     * 几何共享缓存，材质逐件 copy（高亮脉冲互不干扰）。成功返回模型，失败 null。
     * clearBottle=true 时棕色瓶体 amber_glass 换普通玻璃（清水试剂瓶）。
     */
    fun addObj(spec: ObjSpec, clearBottle: Boolean = false): ObjModel? {
        val model = ObjModelCache.load(assets, spec.file) ?: return null
        // 可见部件包围盒（stand 隐藏台面板后底面/高度按可见部分算，防悬浮）
        var visMinY = Float.MAX_VALUE
        var visMaxY = -Float.MAX_VALUE
        for (part in model.parts) {
            if (part.group in spec.hideGroups) continue
            val v = part.mesh.vertices
            var i = 1
            while (i < v.size) {
                if (v[i] < visMinY) visMinY = v[i]
                if (v[i] > visMaxY) visMaxY = v[i]
                i += MeshData.STRIDE
            }
        }
        if (visMinY > visMaxY) return null
        val scale = spec.targetHeight / max(visMaxY - visMinY, 1e-6f)
        val centerPivot = comp.kind == ApparatusKind.CONDENSER
        val local = if (centerPivot) {
            Mat.multiply(
                Mat.compose(tx = spec.offsetX, ty = spec.liftY, rotZDeg = spec.tiltZDeg, sx = scale),
                Mat.compose(ty = -(visMinY + visMaxY) / 2f)
            )
        } else {
            Mat.multiply(
                Mat.compose(tx = spec.offsetX, ty = spec.liftY, rotZDeg = spec.tiltZDeg, sx = scale),
                Mat.compose(ty = -visMinY)
            )
        }
        for (part in model.parts) {
            if (part.group in spec.hideGroups) continue
            val matName = if (clearBottle && part.materialName == "amber_glass") "glass"
                else part.materialName
            add(
                part.mesh, Mats.objMaterial(matName), local,
                sortBias = Mats.objSortBias(matName),
                sortLocal = Vec3(spec.offsetX, spec.liftY + spec.targetHeight * 0.45f, 0f)
            )
        }
        return model
    }

    /** 玻璃双壁回转容器：外壁 + 内壁（壁厚 wall）+ 口部卷边 */
    fun glassVessel(profile: List<Pair<Float, Float>>, wall: Float = 0.032f, alpha: Float = 0.16f) {
        add(mesh { lathe(profile) }, Mats.glass(alpha), sortBias = -0.35f)
        val inner = profile.map { (r, y) -> max(r - wall, 0.008f) to (y + wall * 0.7f) }
        add(mesh { lathe(inner, flip = true) }, Mats.glass(alpha * 0.8f), sortBias = -0.18f)
        val top = profile.last()
        if (top.first > 0.05f) {
            add(mesh { torus(Vec3(0f, top.second, 0f), top.first - wall / 2, wall * 0.62f) },
                Mats.glass(minOf(alpha * 2.2f, 0.5f)), sortBias = -0.4f)
        }
    }

    /**
     * 液体：profile 为自下而上的 (半径, 高度)（高度自 0 起、满高 fullH），
     * 液面弯月面为凹面圆盘。主容器液面随进度升降、颜色随进度渐变。
     */
    fun liquid(
        profile: List<Pair<Float, Float>>, baseY: Float, fullH: Float,
        hex: Int, isMain: Boolean, alpha: Float = 0.85f
    ) {
        val pts = ArrayList<Pair<Float, Float>>()
        pts.add(0.008f to 0f)
        pts.addAll(profile)
        val topR = profile.last().first
        pts.add(0.008f to fullH)
        val item = add(mesh { lathe(pts) }, Mats.liquid(hex, alpha),
            Mat.compose(ty = baseY), tag = "liquid", sortBias = 0.3f,
            sortLocal = Vec3(0f, baseY + fullH / 2, 0f))
        // 弯月面：边缘上爬的凹面
        val meniscusProfile = (0..8).map { i ->
            val t = i / 8f
            max(topR * t, 0.008f) to (0.028f * t * t)
        }
        val meniscus = add(mesh { lathe(meniscusProfile) },
            Mats.liquid(lerpHex(hex, 0xFFFFFF, 0.45f), 0.55f),
            Mat.compose(ty = baseY + fullH), tag = "meniscus", sortBias = 0.25f,
            sortLocal = Vec3(0f, baseY + fullH, 0f))
        val baseMatrix = base
        dynamics.add { st ->
            val fill = if (isMain) 0.38f + 0.52f * st.progress else 0.62f
            val shownHex = if (isMain) st.liquidHex else hex
            item.model = Mat.multiply(baseMatrix, Mat.compose(ty = baseY, sy = fill))
            item.material.albedo = hexToLinear(shownHex)
            meniscus.model = Mat.multiply(baseMatrix, Mat.compose(ty = baseY + fullH * fill))
            meniscus.material.albedo = hexToLinear(lerpHex(shownHex, 0xFFFFFF, 0.45f))
        }
    }

    fun liquidCylinder(r: Float, baseY: Float, fullH: Float, hex: Int, isMain: Boolean, alpha: Float = 0.85f) {
        liquid(listOf(r to 0f, r to fullH), baseY, fullH, hex, isMain, alpha)
    }

    /** 刻度环 + 正面长刻线 */
    fun graduations(radius: Float, y0: Float, y1: Float, count: Int) {
        val b = MeshBuilder()
        for (i in 0..count) {
            val y = if (count == 0) y0 else y0 + (y1 - y0) * i / count
            b.torus(Vec3(0f, y, 0f), radius, 0.006f, segIn = 72, tubeSegIn = 8)
            if (i % 2 == 0) {
                b.box(Vec3(0f, y, radius + 0.004f), Vec3(0.16f, 0.012f, 0.008f))
            }
        }
        add(b.build(), Mats.graduation(), sortBias = -0.1f)
    }

    /** 磨口塞 / 软木塞 / 塑料盖 */
    fun stopper(y: Float, r: Float, kind: String = "frosted") {
        when (kind) {
            "cork" -> add(mesh {
                lathe(listOf(r * 0.82f to 0f, r * 0.95f to 0.16f, r * 1.12f to 0.20f, r * 1.12f to 0.30f, 0.01f to 0.32f))
            }, Mats.cork(), Mat.compose(ty = y))
            "teal" -> {
                add(mesh {
                    lathe(listOf(r to 0f, r to 0.17f, r * 0.92f to 0.22f, 0.01f to 0.24f))
                }, Mats.tealPlastic(), Mat.compose(ty = y))
                val ridges = MeshBuilder()
                for (i in 0 until 3) {
                    ridges.torus(Vec3(0f, y + 0.04f + i * 0.055f, 0f), r + 0.004f, 0.008f, segIn = 48, tubeSegIn = 8)
                }
                add(ridges.build(), Mats.tealPlastic())
            }
            else -> {
                add(mesh {
                    lathe(listOf(r * 0.8f to -0.14f, r * 0.92f to 0f, r * 1.05f to 0.06f,
                        r * 1.18f to 0.16f, r * 0.7f to 0.26f, 0.01f to 0.28f))
                }, Mats.frostedGlass(), Mat.compose(ty = y), sortBias = -0.2f)
            }
        }
    }

    /** 瓶身标签贴片（paper_label 贴图） */
    fun labelPatch(radius: Float, y: Float, height: Float) {
        val start = (PI / 2 - 0.95).toFloat()
        add(mesh { cylinderPatch(Vec3(0f, y, 0f), radius, height, start, 1.9f) },
            Mats.paperLabel(), sortBias = 0.05f)
    }

    /** 活塞（滴定管/分液漏斗）：玻璃套筒 + 聚四氟乙烯芯 + 手柄 */
    fun stopcock(y: Float, scale: Float = 1f) {
        add(mesh {
            cylinderBetween(Vec3(-0.16f * scale, y, 0f), Vec3(0.16f * scale, y, 0f), 0.085f * scale)
        }, Mats.glass(0.3f), sortBias = -0.3f)
        add(mesh {
            cylinderBetween(Vec3(-0.20f * scale, y, 0f), Vec3(0.13f * scale, y, 0f), 0.062f * scale)
        }, Mats.tealPlastic())
        add(mesh {
            roundedBox(Vec3(0.26f * scale, y, 0f), Vec3(0.20f * scale, 0.30f * scale, 0.07f * scale), exponent = 4f)
        }, Mats.tealPlastic())
        add(mesh { sphere(Vec3(-0.22f * scale, y, 0f), 0.055f * scale, 24, 16) }, Mats.tealPlastic())
    }
}

/** 每种仪器的标签高度（局部坐标）：OBJ 仪器取 ObjCatalog，其余程序化估高 */
fun labelHeight(kind: ApparatusKind): Float =
    ObjCatalog.spec(kind)?.labelHeight ?: when (kind) {
        ApparatusKind.ELECTRODE -> 2.15f
        ApparatusKind.WATER_BATH -> 1.75f
        ApparatusKind.MODEL_BALLS -> 1.95f
        ApparatusKind.CARD -> 1.75f
        ApparatusKind.METER -> 1.95f
        ApparatusKind.TOOL -> 1.75f
        ApparatusKind.POWER -> 1.55f
        ApparatusKind.TUBE -> 1.65f
        ApparatusKind.SOLID_PILE -> 1.25f
        else -> 1.75f
    }


/** 语义变体不走 OBJ（程序化版有专属造型）：水槽/激光笔/秒表/量筒等 */
private fun objExcluded(comp: SceneComponent): Boolean {
    val n = comp.name
    return when (comp.kind) {
        ApparatusKind.BEAKER -> n.contains("水槽") || n.contains("层析缸")
        ApparatusKind.LAMP -> n.contains("激光") || n.contains("光源")
        ApparatusKind.BALANCE -> n.contains("秒表") || n.contains("计算器")
        ApparatusKind.DROPPER -> n.contains("量筒") || n.contains("注射器") ||
            n.contains("移液")
        else -> false
    }
}

/**
 * OBJ 本体 + 程序化动态叠加：液体（液面/颜色动画）、火焰、滴液粒子、
 * 支架/接收瓶、温度计液柱等与程序化版一致；液体尺寸按 OBJ 归一化后
 * 内腔估算（真实比例较程序化版更细长）。返回 (是否已构建, 火焰世界坐标)。
 */
private fun buildObjApparatus(
    b: ApparatusBuilder, liquidHex: Int, heating: Boolean
): Pair<Boolean, Vec3?> {
    val comp = b.comp
    if (objExcluded(comp)) return false to null
    val spec = ObjCatalog.spec(comp.kind) ?: return false to null
    val amber = comp.name.contains("棕") || comp.name.contains("溴") ||
        comp.name.contains("碘") || comp.name.contains("硝酸银") ||
        comp.name.contains("浓硝酸")
    b.addObj(spec, clearBottle = comp.kind == ApparatusKind.BOTTLE && !amber)
        ?: return false to null
    val isMain = comp.isMain
    var flamePos: Vec3? = null
    when (comp.kind) {
        ApparatusKind.BEAKER -> b.liquidCylinder(0.48f, 0.06f, 0.98f, liquidHex, isMain)
        ApparatusKind.GAS_JAR -> b.liquidCylinder(0.33f, 0.07f, 1.05f, liquidHex, isMain, alpha = 0.7f)
        ApparatusKind.TEST_TUBE -> {
            // 木质试管架环托（圆底试管不能直立）
            b.add(b.mesh { torus(Vec3(0f, 0.10f, 0f), 0.20f, 0.055f) }, Mats.wood())
            b.add(b.mesh {
                cylinderBetween(Vec3(-0.20f, 0f, 0f), Vec3(-0.20f, 0.10f, 0f), 0.04f)
                cylinderBetween(Vec3(0.20f, 0f, 0f), Vec3(0.20f, 0.10f, 0f), 0.04f)
            }, Mats.wood())
            b.liquid(listOf(0.08f to 0f, 0.12f to 0.14f, 0.12f to 1.25f), 0.10f, 1.25f, liquidHex, isMain)
        }
        ApparatusKind.CONICAL ->
            b.liquid(listOf(0.38f to 0f, 0.40f to 0.10f, 0.27f to 0.62f, 0.19f to 0.88f),
                0.07f, 0.80f, liquidHex, isMain)
        ApparatusKind.ROUND_FLASK, ApparatusKind.DISTILL_FLASK -> {
            // 铁圈三脚支架托住圆底烧瓶
            b.add(b.mesh { torus(Vec3(0f, 0.34f, 0f), 0.44f, 0.04f) }, Mats.castIron())
            val legs = MeshBuilder()
            for (i in 0 until 3) {
                val a = i * 2f * PI.toFloat() / 3f + 0.5f
                legs.cylinderBetween(
                    Vec3(cos(a) * 0.44f, 0.34f, sin(a) * 0.44f),
                    Vec3(cos(a) * 0.58f, 0f, sin(a) * 0.58f), 0.035f, segIn = 16
                )
            }
            b.add(legs.build(), Mats.castIron())
            b.liquid(listOf(0.25f to 0f, 0.48f to 0.20f, 0.54f to 0.50f, 0.44f to 0.80f),
                0.22f, 0.74f, liquidHex, isMain)
            if (comp.kind == ApparatusKind.DISTILL_FLASK) {
                b.add(b.mesh {
                    tubePath(listOf(
                        Vec3(0.18f, 1.72f, 0f), Vec3(0.70f, 1.48f, 0f),
                        Vec3(1.02f, 1.05f, 0f), Vec3(1.14f, 0.78f, 0f)
                    ), 0.10f)
                }, Mats.glass(0.3f), sortBias = -0.3f)
                b.add(b.mesh {
                    cylinderBetween(Vec3(0f, 1.62f, 0f), Vec3(0f, 2.68f, 0f), 0.042f, segIn = 24)
                }, Mats.glass(0.35f), sortBias = -0.3f)
                b.add(b.mesh { sphere(Vec3(0f, 1.60f, 0f), 0.07f, 24, 16) },
                    Mats.liquid(0xDC2626, 0.95f), sortBias = 0.2f)
            }
        }
        ApparatusKind.VOLUMETRIC ->
            b.liquid(listOf(0.33f to 0f, 0.45f to 0.22f, 0.46f to 0.46f, 0.35f to 0.76f, 0.11f to 1.02f),
                0.07f, 1.02f, liquidHex, isMain, alpha = 0.8f)
        ApparatusKind.BURETTE -> {
            // 铁架台 + 蝴蝶夹（与程序化版一致）
            b.add(b.mesh {
                roundedBox(Vec3(-0.10f, 0.05f, -0.30f), Vec3(1.05f, 0.10f, 0.68f), exponent = 5f)
            }, Mats.castIron())
            b.add(b.mesh {
                cylinderBetween(Vec3(-0.42f, 0.08f, -0.30f), Vec3(-0.42f, 2.55f, -0.30f), 0.05f)
                cylinderBetween(Vec3(-0.42f, 1.95f, -0.30f), Vec3(0.02f, 1.95f, -0.05f), 0.04f)
                torus(Vec3(0f, 1.95f, 0f), 0.11f, 0.032f)
            }, Mats.steel())
            b.liquidCylinder(0.050f, 0.95f, 1.70f, liquidHex, isMain, alpha = 0.88f)
            b.scene.emitters.add(ParticleEmitter(
                ParticleKind.DRIPS, b.world(Vec3(0f, 0.36f, 0f)), count = 7,
                spread = 0.02f, rise = 0.5f, colorHex = liquidHex, size = 0.035f,
                target = b.world(Vec3(0f, -0.20f, 0f)), speed = 0.8f
            ))
        }
        ApparatusKind.FUNNEL, ApparatusKind.SEP_FUNNEL -> {
            // 铁架台环托 + 下方接收瓶
            b.add(b.mesh {
                roundedBox(Vec3(-0.15f, 0.05f, -0.34f), Vec3(1.0f, 0.10f, 0.66f), exponent = 5f)
            }, Mats.castIron())
            val ringY = if (comp.kind == ApparatusKind.SEP_FUNNEL) 1.05f else 1.35f
            b.add(b.mesh {
                cylinderBetween(Vec3(-0.48f, 0.08f, -0.34f), Vec3(-0.48f, ringY + 0.55f, -0.34f), 0.05f)
                cylinderBetween(Vec3(-0.48f, ringY, -0.34f), Vec3(-0.05f, ringY, -0.06f), 0.04f)
                torus(Vec3(0f, ringY, 0f), 0.34f, 0.038f)
            }, Mats.steel())
            b.add(b.mesh {
                lathe(listOf(0.01f to 0f, 0.40f to 0f, 0.44f to 0.05f, 0.44f to 0.72f, 0.47f to 0.78f))
            }, Mats.glass(0.2f), sortBias = -0.35f)
            b.liquidCylinder(0.38f, 0.07f, 0.52f, liquidHex, isMain, alpha = 0.7f)
            if (comp.kind == ApparatusKind.SEP_FUNNEL) {
                b.liquid(listOf(0.12f to 0f, 0.30f to 0.24f, 0.32f to 0.48f, 0.25f to 0.72f),
                    0.88f, 0.66f, liquidHex, isMain, alpha = 0.88f)
            } else {
                // 滤纸锥 + 滤液膜
                b.add(b.mesh {
                    lathe(listOf(0.04f to 1.38f, 0.40f to 1.94f, 0.42f to 1.97f))
                }, Mats.paperLabel(), sortBias = 0.1f)
                b.liquid(listOf(0.05f to 0f, 0.22f to 0.24f, 0.33f to 0.42f),
                    1.42f, 0.40f, liquidHex, isMain, alpha = 0.75f)
            }
        }
        ApparatusKind.BOTTLE -> {
            b.liquidCylinder(0.30f, 0.07f, 0.72f, liquidHex, isMain, alpha = 0.88f)
            b.labelPatch(0.348f, 0.34f, 0.42f)
            if (comp.name.contains("洗气瓶")) {
                b.add(b.mesh {
                    tubePath(listOf(Vec3(-0.12f, 2.10f, 0f), Vec3(-0.12f, 0.28f, 0f)), 0.052f, segIn = 20)
                    tubePath(listOf(
                        Vec3(0.14f, 1.35f, 0f), Vec3(0.14f, 1.98f, 0f), Vec3(0.55f, 2.05f, 0f)
                    ), 0.052f, segIn = 20)
                }, Mats.glass(0.35f), sortBias = -0.3f)
            }
        }
        ApparatusKind.CONDENSER -> {
            // 支架 + 接收锥形瓶（冷凝管本体已倾斜放置）
            b.add(b.mesh {
                roundedBox(Vec3(-0.55f, 0.05f, -0.36f), Vec3(1.0f, 0.10f, 0.66f), exponent = 5f)
            }, Mats.castIron())
            b.add(b.mesh {
                cylinderBetween(Vec3(-0.85f, 0.08f, -0.36f), Vec3(-0.85f, 2.15f, -0.36f), 0.05f)
                cylinderBetween(Vec3(-0.85f, 1.72f, -0.36f), Vec3(-0.30f, 1.66f, -0.05f), 0.04f)
            }, Mats.steel())
            b.add(b.mesh {
                lathe(listOf(0.01f to 0f, 0.42f to 0f, 0.47f to 0.05f, 0.23f to 0.66f, 0.23f to 0.92f, 0.26f to 0.98f))
            }, Mats.glass(0.2f), Mat.compose(tx = 1.05f, tz = 0.10f), sortBias = -0.35f)
            b.add(b.mesh {
                lathe(listOf(0.01f to 0.07f, 0.36f to 0.07f, 0.30f to 0.37f, 0.01f to 0.37f))
            }, Mats.liquid(liquidHex, 0.7f), Mat.compose(tx = 1.05f, tz = 0.10f), sortBias = 0.3f)
        }
        ApparatusKind.LAMP -> {
            b.liquidCylinder(0.31f, 0.06f, 0.34f, 0xBAE6FD, false, alpha = 0.55f)
            if (heating) {
                val flameBaseY = 1.04f
                fun flameCone(r: Float, h: Float, hex: Int, alpha: Float, intensity: Float): DrawItem {
                    val mat = GlMaterial.emissiveOf(hex, intensity, alpha = alpha, transparent = true)
                    return b.add(b.mesh {
                        lathe(listOf(r to 0f, r * 1.08f to h * 0.30f, r * 0.45f to h * 0.78f, 0.008f to h), segIn = 48)
                    }, mat, Mat.compose(ty = flameBaseY), tag = "flame", sortBias = -0.5f,
                        sortLocal = Vec3(0f, flameBaseY + h / 2, 0f))
                }
                val outer = flameCone(0.20f, 1.02f, 0xF97316, 0.42f, 1.5f)
                val inner = flameCone(0.115f, 0.66f, 0xFDE68A, 0.62f, 2.0f)
                val core = flameCone(0.055f, 0.34f, 0x38BDF8, 0.75f, 1.6f)
                val baseMatrix = b.base
                val seedPhase = comp.id * 1.37f
                b.dynamics.add { st ->
                    val flick = 1f + 0.13f * sin(st.time * 11f + seedPhase) +
                        0.06f * sin(st.time * 23f + seedPhase * 2f)
                    val sway = 0.05f * sin(st.time * 7f + seedPhase)
                    for ((item, k) in listOf(outer to 1f, inner to 0.9f, core to 0.8f)) {
                        item.model = Mat.multiply(baseMatrix, Mat.compose(
                            ty = flameBaseY, rotZDeg = sway * 22f * k,
                            sx = 2f - flick, sy = flick, sz = 2f - flick
                        ))
                        item.visible = st.progress > 0.03f
                    }
                }
                b.scene.emitters.add(ParticleEmitter(
                    ParticleKind.FLAME, b.world(Vec3(0f, flameBaseY + 0.05f, 0f)), count = 46,
                    spread = 0.20f * b.s, rise = 0.95f * b.s,
                    colorHex = 0xF97316, colorHex2 = 0xFDE68A, size = 0.085f, additive = true, speed = 1.6f
                ))
                flamePos = b.world(Vec3(0f, flameBaseY + 0.45f, 0f))
            }
        }
        ApparatusKind.CRUCIBLE -> {
            b.add(b.mesh { torus(Vec3(0f, 0.48f, 0f), 0.34f, 0.045f) }, Mats.ceramic(0xD8CFC4))
            val legs = MeshBuilder()
            for (i in 0 until 3) {
                val a = i * 2f * PI.toFloat() / 3f + 0.5f
                legs.cylinderBetween(
                    Vec3(cos(a) * 0.34f, 0.48f, sin(a) * 0.34f),
                    Vec3(cos(a) * 0.52f, 0f, sin(a) * 0.52f), 0.035f, segIn = 16
                )
            }
            b.add(legs.build(), Mats.castIron())
            b.add(b.mesh {
                lathe(listOf(0.30f to 0.58f, 0.20f to 0.68f, 0.01f to 0.74f))
            }, GlMaterial.ofHex(liquidHex, roughness = 0.9f))
            if (heating) {
                val glow = b.add(b.mesh { sphere(Vec3(0f, 0.82f, 0f), 0.30f, 36, 24) },
                    GlMaterial.emissiveOf(0xF97316, 1.3f, alpha = 0.5f, transparent = true),
                    tag = "glow", sortBias = 0.2f)
                b.dynamics.add { st ->
                    glow.visible = st.progress > 0.05f
                    glow.material.emissiveIntensity = 0.7f + st.progress * 1.4f
                }
            }
        }
        ApparatusKind.DISH -> {
            b.liquid(listOf(0.32f to 0f, 0.46f to 0.12f, 0.54f to 0.22f), 0.06f, 0.20f,
                liquidHex, isMain, alpha = 0.8f)
            val crystals = MeshBuilder()
            for (i in 0 until 12) {
                val a = i * 2.39996f
                val rr = 0.10f + (i % 5) * 0.07f
                crystals.crystal(Vec3(cos(a) * rr, 0.14f, sin(a) * rr), 0.055f)
            }
            b.add(crystals.build(),
                GlMaterial.ofHex(liquidHex, roughness = 0.25f), sortBias = 0.15f)
        }
        ApparatusKind.THERMOMETER -> {
            val column = b.add(b.mesh {
                cylinderBetween(Vec3(0f, 0f, 0f), Vec3(0f, 1.55f, 0f), 0.022f, segIn = 16)
            }, GlMaterial.ofHex(0xDC2626, roughness = 0.3f),
                Mat.compose(ty = 0.16f, rotZDeg = 4f), tag = "column", sortBias = 0.2f)
            val baseMatrix = b.base
            b.dynamics.add { st ->
                val h = 0.25f + 0.7f * st.progress
                column.model = Mat.multiply(baseMatrix,
                    Mat.compose(ty = 0.16f, rotZDeg = 4f, sy = h))
            }
        }
        ApparatusKind.DROPPER -> {
            b.scene.emitters.add(ParticleEmitter(
                ParticleKind.DRIPS, b.world(Vec3(-0.15f, 0.70f, 0f)), count = 5,
                spread = 0.02f, rise = 0.5f, colorHex = liquidHex, size = 0.04f,
                target = b.world(Vec3(-0.15f, 0.10f, 0f)), speed = 0.6f
            ))
        }
        ApparatusKind.MORTAR -> {
            b.add(b.mesh {
                lathe(listOf(0.36f to 0.30f, 0.24f to 0.42f, 0.01f to 0.48f))
            }, GlMaterial.ofHex(liquidHex, roughness = 0.95f))
        }
        ApparatusKind.CELL -> {
            // 电解液动态层（覆盖 OBJ 静态电解液，液面/颜色随进度）
            val electrolyte = b.add(b.mesh {
                box(Vec3(0f, 0.42f, 0f), Vec3(0.94f, 0.84f, 0.94f))
            }, Mats.liquid(liquidHex, 0.72f), Mat.compose(ty = 0.06f), tag = "liquid", sortBias = 0.3f)
            val baseMatrix = b.base
            b.dynamics.add { st ->
                val fill = if (isMain) 0.55f + 0.35f * st.progress else 0.78f
                electrolyte.model = Mat.multiply(baseMatrix, Mat.compose(ty = 0.06f, sy = fill))
                if (isMain) electrolyte.material.albedo = hexToLinear(st.liquidHex)
            }
        }
        else -> Unit // STAND/BALANCE：OBJ 本体即完整装置
    }
    return true to flamePos
}

/** 逐件建模一件仪器；返回火焰世界坐标（若有酒精灯且加热） */
fun buildApparatus(
    b: ApparatusBuilder, liquidHex: Int, heating: Boolean
): Vec3? {
    val comp = b.comp
    val isMain = comp.isMain
    var flamePos: Vec3? = null
    // OBJ 模型优先（20 件映射）；资产缺失/语义变体回退下方程序化建模
    val (objBuilt, objFlame) = buildObjApparatus(b, liquidHex, heating)
    if (objBuilt) return objFlame
    when (comp.kind) {
        ApparatusKind.BEAKER, ApparatusKind.GAS_JAR -> {
            val profile = listOf(
                0.01f to 0f, 0.55f to 0f, 0.64f to 0.03f, 0.66f to 0.12f,
                0.66f to 1.22f, 0.69f to 1.30f
            )
            b.glassVessel(profile)
            // 烧杯嘴（小三角导流口近似）
            if (comp.kind == ApparatusKind.BEAKER) {
                b.add(b.mesh {
                    lathe(listOf(0.02f to 0f, 0.14f to 0.10f, 0.20f to 0.16f), segIn = 36)
                }, Mats.glass(0.3f), Mat.compose(tx = 0.62f, ty = 1.22f, rotZDeg = -38f), sortBias = -0.35f)
                b.graduations(0.668f, 0.32f, 1.12f, 5)
                b.labelPatch(0.668f, 0.42f, 0.42f)
            } else {
                // 集气瓶毛玻璃口 + 玻璃片盖（错开）
                b.add(b.mesh { torus(Vec3(0f, 1.31f, 0f), 0.66f, 0.028f) }, Mats.frostedGlass(), sortBias = -0.3f)
                b.add(b.mesh {
                    roundedBox(Vec3(0.22f, 1.38f, 0f), Vec3(1.55f, 0.05f, 1.55f), exponent = 6f)
                }, Mats.glass(0.35f), sortBias = -0.35f)
            }
            b.liquidCylinder(0.60f, 0.07f, 0.92f, liquidHex, isMain)
        }
        ApparatusKind.TEST_TUBE -> {
            // 木质试管架环托（圆底试管不能直立）
            b.add(b.mesh { torus(Vec3(0f, 0.10f, 0f), 0.34f, 0.07f) }, Mats.wood())
            b.add(b.mesh { cylinderBetween(Vec3(-0.34f, 0f, 0f), Vec3(-0.34f, 0.10f, 0f), 0.045f) }, Mats.wood())
            b.add(b.mesh { cylinderBetween(Vec3(0.34f, 0f, 0f), Vec3(0.34f, 0.10f, 0f), 0.045f) }, Mats.wood())
            val profile = listOf(
                0.01f to 0.10f, 0.16f to 0.12f, 0.26f to 0.22f, 0.30f to 0.42f,
                0.30f to 1.58f, 0.335f to 1.66f
            )
            b.glassVessel(profile, wall = 0.026f)
            b.liquid(listOf(0.20f to 0f, 0.255f to 0.18f, 0.255f to 0.85f), 0.16f, 0.85f, liquidHex, isMain)
        }
        ApparatusKind.CONICAL -> {
            val profile = listOf(
                0.01f to 0f, 0.60f to 0f, 0.68f to 0.04f, 0.70f to 0.10f,
                0.32f to 1.02f, 0.30f to 1.10f, 0.30f to 1.46f, 0.335f to 1.53f
            )
            b.glassVessel(profile)
            b.liquid(listOf(0.58f to 0f, 0.50f to 0.30f, 0.43f to 0.55f), 0.06f, 0.55f, liquidHex, isMain)
            b.graduations(0.565f, 0.28f, 0.72f, 3)
            b.labelPatch(0.60f, 0.16f, 0.30f)
        }
        ApparatusKind.ROUND_FLASK, ApparatusKind.DISTILL_FLASK -> {
            // 软木圈托
            b.add(b.mesh { torus(Vec3(0f, 0.16f, 0f), 0.46f, 0.11f) }, Mats.cork())
            b.add(b.mesh { sphere(Vec3(0f, 0.74f, 0f), 0.68f) }, Mats.glass(0.15f), sortBias = -0.35f)
            b.add(b.mesh { sphere(Vec3(0f, 0.74f, 0f), 0.645f) }, Mats.glass(0.12f), sortBias = -0.18f)
            b.glassVessel(listOf(0.24f to 1.18f, 0.24f to 1.92f, 0.275f to 1.99f), wall = 0.028f)
            // 球内液体（球冠近似）
            b.liquid(
                listOf(0.30f to 0f, 0.52f to 0.18f, 0.60f to 0.40f, 0.60f to 0.58f),
                0.14f, 0.58f, liquidHex, isMain
            )
            if (comp.kind == ApparatusKind.DISTILL_FLASK) {
                b.add(b.mesh {
                    tubePath(listOf(
                        Vec3(0.20f, 1.62f, 0f), Vec3(0.72f, 1.38f, 0f),
                        Vec3(1.05f, 1.02f, 0f), Vec3(1.18f, 0.72f, 0f)
                    ), 0.105f)
                }, Mats.glass(0.3f), sortBias = -0.3f)
                b.add(b.mesh { torus(Vec3(0f, 0f, 0f), 0.115f, 0.02f, segIn = 36, tubeSegIn = 10) },
                    Mats.frostedGlass(), Mat.compose(tx = 1.16f, ty = 0.78f, rotZDeg = 18f), sortBias = -0.3f)
            } else {
                b.stopper(1.96f, 0.24f, "frosted")
            }
        }
        ApparatusKind.VOLUMETRIC -> {
            val profile = ArrayList<Pair<Float, Float>>()
            profile.add(0.01f to 0f); profile.add(0.42f to 0f)
            for (i in 1..8) {
                val t = i / 8f
                val ang = -PI.toFloat() / 2 + t * PI.toFloat() * 0.72f
                profile.add((0.60f * cos(ang).coerceAtLeast(0.17f)) to (0.58f + 0.58f * sin(ang)))
            }
            profile.add(0.175f to 1.05f); profile.add(0.175f to 2.18f); profile.add(0.21f to 2.25f)
            b.glassVessel(profile, wall = 0.028f)
            b.liquid(
                listOf(0.40f to 0f, 0.55f to 0.30f, 0.55f to 0.62f, 0.38f to 0.88f, 0.15f to 1.05f),
                0.05f, 1.05f, liquidHex, isMain, alpha = 0.8f
            )
            // 刻度线（单环，容量瓶标志）
            b.add(b.mesh { torus(Vec3(0f, 1.92f, 0f), 0.182f, 0.008f) },
                GlMaterial.ofHex(0x0F766E, roughness = 0.5f), sortBias = -0.1f)
            b.stopper(2.22f, 0.19f, "teal")
        }
        ApparatusKind.BURETTE -> {
            val profile = listOf(
                0.012f to 0f, 0.045f to 0.22f, 0.075f to 0.40f, 0.13f to 0.52f,
                0.13f to 2.38f, 0.16f to 2.45f
            )
            b.glassVessel(profile, wall = 0.024f, alpha = 0.2f)
            b.liquidCylinder(0.10f, 0.55f, 1.62f, liquidHex, isMain, alpha = 0.88f)
            b.graduations(0.136f, 0.72f, 2.30f, 12)
            b.stopcock(0.44f, 0.95f)
            // 滴液粒子
            b.scene.emitters.add(ParticleEmitter(
                ParticleKind.DRIPS, b.world(Vec3(0f, 0.02f, 0f)), count = 7,
                spread = 0.02f, rise = 0.5f, colorHex = liquidHex, size = 0.035f,
                target = b.world(Vec3(0f, -0.55f, 0f)), speed = 0.8f
            ))
        }
        ApparatusKind.FUNNEL, ApparatusKind.SEP_FUNNEL -> {
            if (comp.kind == ApparatusKind.SEP_FUNNEL) {
                val profile = ArrayList<Pair<Float, Float>>()
                profile.add(0.09f to 0.55f)
                for (i in 0..10) {
                    val t = i / 10f
                    val ang = -PI.toFloat() / 2 + t * PI.toFloat()
                    profile.add(max(0.50f * cos(ang), 0.09f) to (1.08f + 0.52f * sin(ang)))
                }
                profile.add(0.16f to 1.62f); profile.add(0.16f to 1.92f); profile.add(0.195f to 1.99f)
                b.glassVessel(profile, wall = 0.028f)
                // 两层液体（萃取分层）
                b.liquid(listOf(0.30f to 0f, 0.42f to 0.22f, 0.44f to 0.38f),
                    0.66f, 0.38f, liquidHex, isMain, alpha = 0.88f)
                b.stopper(1.96f, 0.17f, "frosted")
                b.add(b.mesh {
                    cylinderBetween(Vec3(0f, 0f, 0f), Vec3(0f, 0.58f, 0f), 0.065f)
                }, Mats.glass(0.3f), sortBias = -0.3f)
                b.stopcock(0.52f, 0.85f)
            } else {
                b.glassVessel(listOf(0.10f to 0.58f, 0.58f to 1.28f, 0.64f to 1.36f), wall = 0.026f)
                // 滤纸锥
                b.add(b.mesh {
                    lathe(listOf(0.07f to 0.66f, 0.50f to 1.26f, 0.54f to 1.32f))
                }, Mats.paperLabel(), sortBias = 0.1f)
                b.liquid(listOf(0.10f to 0f, 0.30f to 0.22f, 0.38f to 0.34f),
                    0.72f, 0.34f, liquidHex, isMain, alpha = 0.75f)
                b.add(b.mesh {
                    cylinderBetween(Vec3(0f, 0f, 0f), Vec3(0f, 0.62f, 0f), 0.062f)
                }, Mats.glass(0.3f), sortBias = -0.3f)
                // 铁圈托
                b.add(b.mesh { torus(Vec3(0f, 0.92f, 0f), 0.42f, 0.03f) }, Mats.castIron())
            }
        }
        ApparatusKind.BOTTLE -> {
            val amber = comp.name.contains("棕") || comp.name.contains("碘") ||
                comp.name.contains("硝酸银") || comp.name.contains("浓硝酸")
            val profile = listOf(
                0.01f to 0f, 0.40f to 0f, 0.45f to 0.05f, 0.45f to 0.92f,
                0.38f to 1.08f, 0.20f to 1.22f, 0.20f to 1.44f, 0.235f to 1.50f
            )
            b.glassVessel(profile, alpha = if (amber) 0.42f else 0.18f)
            if (amber) {
                // 棕色瓶身着色层
                b.add(b.mesh { lathe(profile) },
                    GlMaterial.ofHex(0x7C3F12, roughness = 0.15f, alpha = 0.45f,
                        transparent = true, glass = true, castShadow = false, depthWrite = false),
                    sortBias = -0.32f)
            }
            b.liquidCylinder(0.40f, 0.06f, 0.72f, liquidHex, isMain, alpha = 0.88f)
            b.labelPatch(0.458f, 0.34f, 0.44f)
            if (!comp.name.contains("碱") && !comp.name.contains("NaOH")) b.stopper(1.47f, 0.215f, "frosted")
            if (comp.name.contains("碱") || comp.name.contains("NaOH")) {
                b.add(b.mesh {
                    lathe(listOf(0.19f to 0f, 0.22f to 0.10f, 0.20f to 0.24f, 0.01f to 0.27f))
                }, Mats.rubber(0x3A3F47), Mat.compose(ty = 1.44f))
            }
        }
        ApparatusKind.CONDENSER -> {
            // 直形冷凝管：斜置，外套管双壁 + 内管 + 冷却水 + 进出水口（宝塔头）
            val tilt = Mat.compose(rotZDeg = 38f)
            fun tilted(mesh: MeshData, mat: GlMaterial, bias: Float = 0f) {
                val model = Mat.multiply(b.base, Mat.multiply(Mat.compose(ty = 0.15f), tilt))
                val item = b.scene.add(mesh, mat.copy(), model, comp.id, "", b.world(Vec3(0f, 1.0f, 0f)))
                item.sortBias = bias
            }
            // 内管
            tilted(b.mesh {
                lathe(listOf(0.115f to -0.95f, 0.115f to 0.95f), segIn = 48)
            }, Mats.glass(0.28f), -0.2f)
            // 冷却水环隙
            tilted(b.mesh {
                lathe(listOf(0.135f to -0.62f, 0.255f to -0.62f, 0.255f to 0.62f, 0.135f to 0.62f), segIn = 48)
            }, Mats.liquid(0x38BDF8, 0.4f), 0.2f)
            // 外套管双壁
            tilted(b.mesh {
                lathe(listOf(0.16f to -0.72f, 0.29f to -0.64f, 0.29f to 0.64f, 0.16f to 0.72f), segIn = 56)
            }, Mats.glass(0.15f), -0.35f)
            tilted(b.mesh {
                lathe(listOf(0.145f to -0.70f, 0.265f to -0.62f, 0.265f to 0.62f, 0.145f to 0.70f),
                    segIn = 56, flip = true)
            }, Mats.glass(0.12f), -0.18f)
            // 磨口接头
            tilted(b.mesh {
                lathe(listOf(0.13f to 0.72f, 0.16f to 0.86f, 0.16f to 0.98f), segIn = 40)
            }, Mats.frostedGlass(), -0.3f)
            tilted(b.mesh {
                lathe(listOf(0.10f to -0.98f, 0.13f to -0.84f, 0.13f to -0.72f), segIn = 40)
            }, Mats.frostedGlass(), -0.3f)
            // 进出水支管 + 宝塔头 ridges（在倾斜坐标系内近似竖直）
            for ((sy, dir) in listOf(-0.48f to -1f, 0.48f to 1f)) {
                tilted(b.mesh {
                    cylinderBetween(Vec3(0.24f, sy, 0f), Vec3(0.52f, sy + dir * 0.30f, 0f), 0.065f, segIn = 28)
                }, Mats.glass(0.35f), -0.3f)
                val ridges = MeshBuilder()
                for (i in 0 until 3) {
                    val t = 0.55f + i * 0.18f
                    val cx = 0.24f + (0.52f - 0.24f) * t
                    val cy = sy + dir * 0.30f * t
                    ridges.sphere(Vec3(cx, cy, 0f), 0.078f, 24, 16)
                }
                tilted(ridges.build(), Mats.glass(0.4f), -0.3f)
            }
        }
        ApparatusKind.LAMP -> {
            // 酒精灯：玻璃壶体 + 酒精 + 黄铜灯芯座 + 灯芯 + 火焰（内焰/外焰+粒子+点光）
            val profile = listOf(
                0.01f to 0f, 0.44f to 0f, 0.50f to 0.06f, 0.46f to 0.34f,
                0.34f to 0.58f, 0.21f to 0.68f, 0.21f to 0.80f
            )
            b.glassVessel(profile, alpha = 0.22f)
            b.liquidCylinder(0.40f, 0.05f, 0.34f, 0xBAE6FD, false, alpha = 0.55f)
            b.add(b.mesh {
                lathe(listOf(0.20f to 0.74f, 0.23f to 0.80f, 0.23f to 0.92f, 0.19f to 0.97f))
            }, Mats.brass())
            b.add(b.mesh {
                cylinderBetween(Vec3(0f, 0.92f, 0f), Vec3(0f, 1.06f, 0f), 0.065f, segIn = 24)
            }, Mats.rubber(0x4A3728))
            if (heating) {
                val flameBaseY = 1.04f
                fun flameCone(r: Float, h: Float, hex: Int, alpha: Float, intensity: Float): DrawItem {
                    val mat = GlMaterial.emissiveOf(hex, intensity, alpha = alpha, transparent = true)
                    return b.add(b.mesh {
                        lathe(listOf(r to 0f, r * 1.08f to h * 0.30f, r * 0.45f to h * 0.78f, 0.008f to h), segIn = 48)
                    }, mat, Mat.compose(ty = flameBaseY), tag = "flame", sortBias = -0.5f,
                        sortLocal = Vec3(0f, flameBaseY + h / 2, 0f))
                }
                val outer = flameCone(0.20f, 1.02f, 0xF97316, 0.42f, 1.5f)
                val inner = flameCone(0.115f, 0.66f, 0xFDE68A, 0.62f, 2.0f)
                val core = flameCone(0.055f, 0.34f, 0x38BDF8, 0.75f, 1.6f)
                val baseMatrix = b.base
                val seedPhase = comp.id * 1.37f
                b.dynamics.add { st ->
                    val flick = 1f + 0.13f * sin(st.time * 11f + seedPhase) +
                        0.06f * sin(st.time * 23f + seedPhase * 2f)
                    val sway = 0.05f * sin(st.time * 7f + seedPhase)
                    for ((item, k) in listOf(outer to 1f, inner to 0.9f, core to 0.8f)) {
                        item.model = Mat.multiply(baseMatrix, Mat.compose(
                            ty = flameBaseY, rotZDeg = sway * 22f * k,
                            sx = 2f - flick, sy = flick, sz = 2f - flick
                        ))
                        item.visible = st.progress > 0.03f
                    }
                }
                b.scene.emitters.add(ParticleEmitter(
                    ParticleKind.FLAME, b.world(Vec3(0f, flameBaseY + 0.05f, 0f)), count = 46,
                    spread = 0.20f * b.s, rise = 0.95f * b.s,
                    colorHex = 0xF97316, colorHex2 = 0xFDE68A, size = 0.085f, additive = true, speed = 1.6f
                ))
                flamePos = b.world(Vec3(0f, flameBaseY + 0.45f, 0f))
            }
        }
        ApparatusKind.STAND -> {
            // 铁架台：铸铁底座 + 不锈钢杆 + 十字夹 + 铁夹/铁圈
            b.add(b.mesh {
                roundedBox(Vec3(0f, 0.07f, 0f), Vec3(1.25f, 0.14f, 0.78f), exponent = 5f)
            }, Mats.castIron())
            b.add(b.mesh {
                cylinderBetween(Vec3(-0.45f, 0.10f, 0f), Vec3(-0.45f, 2.42f, 0f), 0.052f)
            }, Mats.steel())
            b.add(b.mesh { sphere(Vec3(-0.45f, 2.44f, 0f), 0.065f, 24, 16) }, Mats.steel())
            // 十字夹（bosshead）+ 翼形螺丝
            b.add(b.mesh {
                roundedBox(Vec3(-0.45f, 1.88f, 0f), Vec3(0.22f, 0.22f, 0.22f), exponent = 4f)
            }, Mats.castIron())
            b.add(b.mesh {
                cylinderBetween(Vec3(-0.45f, 1.88f, 0.10f), Vec3(-0.45f, 1.88f, 0.30f), 0.04f, segIn = 20)
            }, Mats.steel())
            b.add(b.mesh {
                roundedBox(Vec3(-0.45f, 1.88f, 0.36f), Vec3(0.30f, 0.09f, 0.06f), exponent = 4f)
            }, Mats.tealPlastic())
            // 横杆 + 铁圈
            b.add(b.mesh {
                cylinderBetween(Vec3(-0.45f, 1.88f, 0f), Vec3(0.52f, 1.88f, 0f), 0.042f)
            }, Mats.steel())
            b.add(b.mesh { torus(Vec3(0.58f, 1.86f, 0f), 0.36f, 0.035f) }, Mats.castIron())
            // 第二组夹子（低位）
            b.add(b.mesh {
                roundedBox(Vec3(-0.45f, 1.15f, 0f), Vec3(0.20f, 0.20f, 0.20f), exponent = 4f)
            }, Mats.castIron())
            b.add(b.mesh {
                cylinderBetween(Vec3(-0.45f, 1.15f, 0f), Vec3(0.30f, 1.15f, 0f), 0.04f)
            }, Mats.steel())
            b.add(b.mesh {
                box(Vec3(0.48f, 1.15f, 0.09f), Vec3(0.42f, 0.07f, 0.10f))
                box(Vec3(0.48f, 1.15f, -0.09f), Vec3(0.42f, 0.07f, 0.10f))
            }, Mats.steel())
            b.add(b.mesh {
                cylinderBetween(Vec3(0.30f, 1.15f, 0.16f), Vec3(0.30f, 1.15f, 0.34f), 0.038f, segIn = 20)
            }, Mats.steel())
            b.add(b.mesh {
                roundedBox(Vec3(0.30f, 1.15f, 0.40f), Vec3(0.26f, 0.08f, 0.06f), exponent = 4f)
            }, Mats.tealPlastic())
        }
        ApparatusKind.BALANCE -> {
            b.add(b.mesh {
                roundedBox(Vec3(0f, 0.30f, 0f), Vec3(1.30f, 0.60f, 0.98f), exponent = 5f)
            }, Mats.ceramic())
            b.add(b.mesh {
                cylinderBetween(Vec3(-0.28f, 0.60f, 0f), Vec3(-0.28f, 0.74f, 0f), 0.07f, segIn = 24)
            }, Mats.steel())
            b.add(b.mesh {
                lathe(listOf(0.01f to 0f, 0.36f to 0f, 0.42f to 0.07f, 0.44f to 0.10f))
            }, Mats.steel(), Mat.compose(tx = -0.28f, ty = 0.74f))
            // 显示屏 + 按键
            b.add(b.mesh {
                roundedBox(Vec3(0.34f, 0.38f, 0.50f), Vec3(0.52f, 0.30f, 0.04f), exponent = 5f)
            }, GlMaterial.emissiveOf(0x0B3B3F, 0.55f))
            b.add(b.mesh {
                roundedBox(Vec3(0.34f, 0.38f, 0.525f), Vec3(0.44f, 0.22f, 0.015f), exponent = 5f)
            }, GlMaterial.emissiveOf(0x5EEAD4, 0.9f))
            val buttons = MeshBuilder()
            for (i in 0 until 3) {
                buttons.cylinderBetween(
                    Vec3(0.16f + i * 0.18f, 0.14f, 0.48f), Vec3(0.16f + i * 0.18f, 0.14f, 0.54f),
                    0.045f, segIn = 20
                )
            }
            b.add(buttons.build(), Mats.tealPlastic())
        }
        ApparatusKind.CRUCIBLE -> {
            // 泥三角 + 三脚架
            b.add(b.mesh { torus(Vec3(0f, 0.34f, 0f), 0.40f, 0.05f) }, Mats.ceramic(0xD8CFC4))
            val legs = MeshBuilder()
            for (i in 0 until 3) {
                val a = i * 2f * PI.toFloat() / 3f + 0.5f
                legs.cylinderBetween(
                    Vec3(cos(a) * 0.52f, 0f, sin(a) * 0.52f),
                    Vec3(cos(a) * 0.40f, 0.36f, sin(a) * 0.40f), 0.035f, segIn = 16
                )
            }
            b.add(legs.build(), Mats.castIron())
            val profile = listOf(
                0.01f to 0.36f, 0.30f to 0.36f, 0.38f to 0.44f, 0.48f to 0.92f, 0.51f to 0.98f
            )
            b.add(b.mesh { lathe(profile) }, Mats.ceramic())
            val inner = profile.map { (r, y) -> max(r - 0.045f, 0.01f) to (y + 0.04f) }
            b.add(b.mesh { lathe(inner, flip = true) }, Mats.ceramic(0xE7E2D8))
            // 坩埚盖（斜置）
            b.add(b.mesh {
                lathe(listOf(0.52f to 0f, 0.50f to 0.06f, 0.28f to 0.16f, 0.10f to 0.20f, 0.01f to 0.22f))
            }, Mats.ceramic(), Mat.compose(tx = 0.16f, ty = 0.98f, rotZDeg = 7f))
            b.add(b.mesh { sphere(Vec3(0.30f, 1.24f, 0f), 0.07f, 24, 16) }, Mats.ceramic())
            if (heating) {
                val glow = b.add(b.mesh { sphere(Vec3(0f, 0.66f, 0f), 0.34f, 36, 24) },
                    GlMaterial.emissiveOf(0xF97316, 1.3f, alpha = 0.5f, transparent = true),
                    tag = "glow", sortBias = 0.2f)
                b.dynamics.add { st ->
                    glow.visible = st.progress > 0.05f
                    glow.material.emissiveIntensity = 0.7f + st.progress * 1.4f
                }
            }
        }
        ApparatusKind.DISH -> {
            b.add(b.mesh {
                lathe(listOf(0.01f to 0f, 0.40f to 0f, 0.68f to 0.30f, 0.74f to 0.38f))
            }, Mats.ceramic())
            val inner = listOf(0.01f to 0.05f, 0.38f to 0.05f, 0.63f to 0.32f, 0.69f to 0.39f)
            b.add(b.mesh { lathe(inner, flip = true) }, Mats.ceramic(0xF3EFE6))
            b.liquid(listOf(0.36f to 0f, 0.52f to 0.16f), 0.07f, 0.16f, liquidHex, isMain, alpha = 0.8f)
        }
        ApparatusKind.THERMOMETER -> {
            // 刻度背板
            b.add(b.mesh {
                roundedBox(Vec3(0f, 1.05f, -0.09f), Vec3(0.34f, 2.1f, 0.04f), exponent = 5f)
            }, Mats.paperLabel())
            val ticks = MeshBuilder()
            for (i in 0..10) {
                val y = 0.35f + i * 0.16f
                ticks.box(Vec3(if (i % 5 == 0) 0.09f else 0.11f, y, -0.065f),
                    Vec3(if (i % 5 == 0) 0.14f else 0.10f, 0.014f, 0.01f))
            }
            b.add(ticks.build(), GlMaterial.ofHex(0x334155, roughness = 0.6f))
            b.add(b.mesh {
                cylinderBetween(Vec3(0f, 0.10f, 0f), Vec3(0f, 2.05f, 0f), 0.065f, segIn = 28)
            }, Mats.glass(0.3f), sortBias = -0.3f)
            b.add(b.mesh { sphere(Vec3(0f, 0.13f, 0f), 0.13f, 36, 24) },
                Mats.liquid(0xDC2626, 0.95f), sortBias = 0.2f)
            val column = b.add(b.mesh {
                cylinderBetween(Vec3(0f, 0f, 0f), Vec3(0f, 1.55f, 0f), 0.028f, segIn = 16)
            }, GlMaterial.ofHex(0xDC2626, roughness = 0.3f), Mat.compose(ty = 0.16f), tag = "column")
            val baseMatrix = b.base
            b.dynamics.add { st ->
                val h = 0.25f + 0.7f * st.progress
                column.model = Mat.multiply(baseMatrix, Mat.compose(ty = 0.16f, sy = h))
            }
            b.add(b.mesh { torus(Vec3(0f, 2.08f, 0f), 0.07f, 0.02f, segIn = 28, tubeSegIn = 10) },
                Mats.glass(0.4f), sortBias = -0.3f)
        }
        ApparatusKind.METER -> {
            b.add(b.mesh {
                roundedBox(Vec3(0f, 0.58f, 0f), Vec3(1.08f, 1.16f, 0.64f), exponent = 5f)
            }, Mats.tealPlastic())
            // 表盘
            b.add(b.mesh {
                cylinderBetween(Vec3(0f, 0.82f, 0.30f), Vec3(0f, 0.82f, 0.36f), 0.34f, segIn = 48)
            }, Mats.whitePlastic())
            b.add(b.mesh {
                cylinderBetween(Vec3(0f, 0.82f, 0.355f), Vec3(0f, 0.82f, 0.375f), 0.315f, segIn = 48)
            }, Mats.paperLabel())
            val dialTicks = MeshBuilder()
            for (i in 0..10) {
                val a = PI.toFloat() * (0.82f - i * 0.064f)
                dialTicks.box(
                    Vec3(cos(a) * 0.26f, 0.82f + sin(a) * 0.26f, 0.378f),
                    Vec3(0.014f, 0.05f, 0.008f)
                )
            }
            b.add(dialTicks.build(), GlMaterial.ofHex(0x1E293B, roughness = 0.6f))
            val needle = b.add(b.mesh {
                box(Vec3(0f, 0.13f, 0f), Vec3(0.022f, 0.30f, 0.012f))
            }, GlMaterial.ofHex(0xDC2626, roughness = 0.4f),
                Mat.compose(ty = 0.82f, tz = 0.385f, rotZDeg = 55f), tag = "needle")
            b.add(b.mesh { sphere(Vec3(0f, 0.82f, 0.39f), 0.04f, 20, 14) }, Mats.darkMetal())
            val baseMatrix = b.base
            b.dynamics.add { st ->
                val ang = 55f - 110f * st.progress
                needle.model = Mat.multiply(baseMatrix,
                    Mat.compose(ty = 0.82f, tz = 0.385f, rotZDeg = ang))
            }
            // 接线柱 + 旋钮
            b.add(b.mesh {
                cylinderBetween(Vec3(-0.30f, 0.22f, 0.30f), Vec3(-0.30f, 0.22f, 0.46f), 0.06f, segIn = 24)
            }, GlMaterial.ofHex(0xDC2626, roughness = 0.4f))
            b.add(b.mesh {
                cylinderBetween(Vec3(0.30f, 0.22f, 0.30f), Vec3(0.30f, 0.22f, 0.46f), 0.06f, segIn = 24)
            }, Mats.rubber())
            b.add(b.mesh {
                cylinderBetween(Vec3(0f, 0.22f, 0.30f), Vec3(0f, 0.22f, 0.44f), 0.10f, segIn = 28)
            }, Mats.rubber(0x3A3F47))
        }
        ApparatusKind.DROPPER -> {
            val isPipette = comp.name.contains("移液") || comp.name.contains("量筒")
            if (isPipette) {
                b.glassVessel(listOf(0.09f to 0.02f, 0.09f to 1.7f, 0.12f to 1.78f), wall = 0.02f, alpha = 0.22f)
                b.liquidCylinder(0.065f, 0.10f, 1.25f, liquidHex, isMain, alpha = 0.88f)
                b.graduations(0.096f, 0.3f, 1.6f, 10)
                b.add(b.mesh { ellipsoid(Vec3(0f, 1.95f, 0f), 0.16f, 0.22f, 0.16f) }, Mats.rubber(0xB91C1C))
            } else {
                b.add(b.mesh {
                    lathe(listOf(0.012f to 0f, 0.05f to 0.16f, 0.075f to 0.42f, 0.075f to 1.30f, 0.095f to 1.38f), segIn = 40)
                }, Mats.glass(0.28f), sortBias = -0.3f)
                b.liquidCylinder(0.05f, 0.20f, 0.72f, liquidHex, isMain, alpha = 0.9f)
                b.add(b.mesh { ellipsoid(Vec3(0f, 1.58f, 0f), 0.20f, 0.26f, 0.20f) }, Mats.rubber(0xB91C1C))
                b.add(b.mesh { torus(Vec3(0f, 1.36f, 0f), 0.10f, 0.025f, segIn = 32, tubeSegIn = 10) }, Mats.rubber())
            }
            b.scene.emitters.add(ParticleEmitter(
                ParticleKind.DRIPS, b.world(Vec3(0f, 0.02f, 0f)), count = 5,
                spread = 0.02f, rise = 0.5f, colorHex = liquidHex, size = 0.04f,
                target = b.world(Vec3(0f, -0.5f, 0f)), speed = 0.6f
            ))
        }
        ApparatusKind.CELL -> {
            // 电解槽/原电池槽：玻璃箱体双壁 + 电解液 + 锌/铜电极 + 盐桥
            val w = 1.5f; val h = 1.24f; val d = 0.98f; val t = 0.045f
            val walls = MeshBuilder()
            walls.box(Vec3(0f, t / 2, 0f), Vec3(w, t, d))
            walls.box(Vec3(0f, h / 2, d / 2 - t / 2), Vec3(w, h, t))
            walls.box(Vec3(0f, h / 2, -d / 2 + t / 2), Vec3(w, h, t))
            walls.box(Vec3(-w / 2 + t / 2, h / 2, 0f), Vec3(t, h, d))
            walls.box(Vec3(w / 2 - t / 2, h / 2, 0f), Vec3(t, h, d))
            b.add(walls.build(), Mats.glass(0.18f), sortBias = -0.35f)
            b.add(b.mesh {
                box(Vec3(0f, h + 0.015f, d / 2 - t / 2), Vec3(w + 0.04f, 0.03f, t + 0.03f))
                box(Vec3(0f, h + 0.015f, -d / 2 + t / 2), Vec3(w + 0.04f, 0.03f, t + 0.03f))
                box(Vec3(-w / 2 + t / 2, h + 0.015f, 0f), Vec3(t + 0.03f, 0.03f, d + 0.04f))
                box(Vec3(w / 2 - t / 2, h + 0.015f, 0f), Vec3(t + 0.03f, 0.03f, d + 0.04f))
            }, Mats.glass(0.4f), sortBias = -0.4f)
            // 电解液（盒体，高度动画）
            val electrolyte = b.add(b.mesh {
                box(Vec3(0f, 0.5f, 0f), Vec3(w - 0.12f, 1.0f, d - 0.12f))
            }, Mats.liquid(liquidHex, 0.72f), Mat.compose(ty = 0.05f), tag = "liquid", sortBias = 0.3f)
            val baseMatrix = b.base
            b.dynamics.add { st ->
                val fill = if (isMain) 0.55f + 0.35f * st.progress else 0.78f
                electrolyte.model = Mat.multiply(baseMatrix, Mat.compose(ty = 0.05f, sy = fill * 0.92f))
                if (isMain) electrolyte.material.albedo = hexToLinear(st.liquidHex)
            }
            // 电极板：锌（左）铜（右）+ 接线耳
            b.add(b.mesh {
                roundedBox(Vec3(-0.44f, 0.78f, 0f), Vec3(0.09f, 1.30f, 0.62f), exponent = 6f)
            }, Mats.zinc())
            b.add(b.mesh {
                roundedBox(Vec3(0.44f, 0.78f, 0f), Vec3(0.09f, 1.30f, 0.62f), exponent = 6f)
            }, Mats.copper())
            b.add(b.mesh { sphere(Vec3(-0.44f, 1.50f, 0f), 0.06f, 20, 14) }, Mats.zinc())
            b.add(b.mesh { sphere(Vec3(0.44f, 1.50f, 0f), 0.06f, 20, 14) }, Mats.copper())
            // 盐桥 U 形管（琼脂凝胶色）
            b.add(b.mesh {
                tubePath(listOf(
                    Vec3(-0.20f, 0.55f, -0.28f), Vec3(-0.20f, 1.55f, -0.28f),
                    Vec3(0.20f, 1.55f, -0.28f), Vec3(0.20f, 0.55f, -0.28f)
                ), 0.075f, segIn = 24)
            }, Mats.glass(0.3f), sortBias = -0.3f)
            b.add(b.mesh {
                tubePath(listOf(
                    Vec3(-0.20f, 0.62f, -0.28f), Vec3(-0.20f, 1.50f, -0.28f),
                    Vec3(0.20f, 1.50f, -0.28f), Vec3(0.20f, 0.62f, -0.28f)
                ), 0.052f, segIn = 20)
            }, Mats.liquid(0xFDE68A, 0.75f), sortBias = 0.2f)
        }
        ApparatusKind.ELECTRODE -> {
            val mat = when {
                comp.name.contains("铜") -> Mats.copper()
                comp.name.contains("锌") -> Mats.zinc()
                comp.name.contains("镁") -> GlMaterial.ofHex(0xC7CDD6, roughness = 0.38f, metalness = 1f)
                comp.name.contains("铂") -> GlMaterial.ofHex(0xE5E7EB, roughness = 0.22f, metalness = 1f)
                else -> Mats.steel()
            }
            if (comp.name.contains("丝") || comp.name.contains("条") || comp.name.contains("钉")) {
                b.add(b.mesh {
                    tubePath(listOf(
                        Vec3(-0.1f, 1.55f, 0f), Vec3(0f, 1.05f, 0f),
                        Vec3(0.05f, 0.55f, 0.05f), Vec3(0f, 0.12f, 0f)
                    ), 0.045f, segIn = 20)
                }, mat)
                b.add(b.mesh {
                    cylinderBetween(Vec3(-0.1f, 1.55f, 0f), Vec3(-0.16f, 1.85f, 0f), 0.07f, segIn = 16)
                }, Mats.wood())
            } else {
                b.add(b.mesh {
                    roundedBox(Vec3(0f, 0.78f, 0f), Vec3(0.46f, 1.56f, 0.09f), exponent = 6f)
                }, mat)
                b.add(b.mesh { torus(Vec3(0f, 1.62f, 0f), 0.09f, 0.028f, segIn = 28, tubeSegIn = 10) }, mat)
            }
        }
        ApparatusKind.POWER -> {
            b.add(b.mesh {
                roundedBox(Vec3(0f, 0.44f, 0f), Vec3(1.20f, 0.88f, 0.76f), exponent = 5f)
            }, Mats.rubber(0x232A33))
            b.add(b.mesh {
                roundedBox(Vec3(0f, 0.62f, 0.39f), Vec3(0.72f, 0.34f, 0.03f), exponent = 5f)
            }, GlMaterial.emissiveOf(0x0B3B3F, 0.5f))
            b.add(b.mesh {
                roundedBox(Vec3(0f, 0.62f, 0.41f), Vec3(0.62f, 0.25f, 0.015f), exponent = 5f)
            }, GlMaterial.emissiveOf(0xFBBF24, 0.85f))
            b.add(b.mesh {
                cylinderBetween(Vec3(-0.32f, 0.88f, 0f), Vec3(-0.32f, 1.06f, 0f), 0.07f, segIn = 24)
            }, GlMaterial.ofHex(0xDC2626, roughness = 0.4f))
            b.add(b.mesh {
                cylinderBetween(Vec3(0.32f, 0.88f, 0f), Vec3(0.32f, 1.06f, 0f), 0.07f, segIn = 24)
            }, Mats.rubber())
            b.add(b.mesh { sphere(Vec3(0f, 0.24f, 0.40f), 0.045f, 20, 14) },
                GlMaterial.emissiveOf(0x22C55E, 1.6f))
            b.add(b.mesh {
                roundedBox(Vec3(-0.38f, 0.24f, 0.39f), Vec3(0.16f, 0.10f, 0.05f), exponent = 4f)
            }, Mats.tealPlastic())
        }
        ApparatusKind.TUBE -> {
            b.add(b.mesh {
                tubePath(listOf(
                    Vec3(-0.72f, 0.18f, 0f), Vec3(-0.45f, 0.95f, 0f),
                    Vec3(0.05f, 1.22f, 0f), Vec3(0.55f, 0.95f, 0f), Vec3(0.78f, 0.28f, 0f)
                ), 0.082f, segIn = 28)
            }, Mats.glass(0.32f), sortBias = -0.3f)
            // 橡胶连接段
            b.add(b.mesh {
                tubePath(listOf(Vec3(-0.72f, 0.18f, 0f), Vec3(-0.62f, 0.48f, 0f)), 0.105f, segIn = 24)
            }, Mats.rubber(0x7C2D12))
            b.add(b.mesh {
                tubePath(listOf(Vec3(0.70f, 0.52f, 0f), Vec3(0.78f, 0.28f, 0f)), 0.105f, segIn = 24)
            }, Mats.rubber(0x7C2D12))
        }
        ApparatusKind.WATER_BATH -> {
            val profile = listOf(
                0.01f to 0f, 0.72f to 0f, 0.82f to 0.06f, 0.84f to 0.82f, 0.88f to 0.90f
            )
            b.add(b.mesh { lathe(profile) }, Mats.steel())
            val inner = profile.map { (r, y) -> max(r - 0.05f, 0.01f) to (y + 0.05f) }
            b.add(b.mesh { lathe(inner, flip = true) }, Mats.steel())
            b.add(b.mesh { torus(Vec3(0f, 0.90f, 0f), 0.86f, 0.035f) }, Mats.steel())
            // 双耳把手
            b.add(b.mesh {
                tubePath(listOf(Vec3(-0.84f, 0.72f, 0f), Vec3(-1.08f, 0.82f, 0f), Vec3(-0.84f, 0.92f, 0f)), 0.04f, segIn = 16)
                tubePath(listOf(Vec3(0.84f, 0.72f, 0f), Vec3(1.08f, 0.82f, 0f), Vec3(0.84f, 0.92f, 0f)), 0.04f, segIn = 16)
            }, Mats.darkMetal())
            b.liquidCylinder(0.76f, 0.08f, 0.62f, 0x38BDF8, false, alpha = 0.5f)
            // 内置小烧杯
            b.glassVessel(listOf(0.01f to 0.30f, 0.34f to 0.30f, 0.38f to 0.36f, 0.38f to 1.18f, 0.41f to 1.24f),
                wall = 0.026f)
            b.liquidCylinder(0.33f, 0.36f, 0.55f, liquidHex, isMain, alpha = 0.85f)
            if (heating) {
                b.scene.emitters.add(ParticleEmitter(
                    ParticleKind.STEAM, b.world(Vec3(0f, 0.95f, 0f)), count = 34,
                    spread = 0.55f * b.s, rise = 1.0f * b.s, colorHex = 0xFFFFFF,
                    size = 0.16f, speed = 0.7f
                ))
            }
        }
        ApparatusKind.MORTAR -> {
            val profile = listOf(
                0.01f to 0f, 0.42f to 0f, 0.62f to 0.16f, 0.72f to 0.46f, 0.74f to 0.54f
            )
            b.add(b.mesh { lathe(profile) }, Mats.ceramic(0xEDE6DA))
            val inner = listOf(0.01f to 0.14f, 0.40f to 0.16f, 0.60f to 0.36f, 0.66f to 0.54f)
            b.add(b.mesh { lathe(inner, flip = true) }, Mats.ceramic(0xF7F2E8))
            b.add(b.mesh {
                lathe(listOf(0.52f to 0.16f, 0.34f to 0.30f, 0.10f to 0.40f, 0.01f to 0.42f))
            }, GlMaterial.ofHex(liquidHex, roughness = 0.95f))
            // 研杵
            b.add(b.mesh {
                tubePath(listOf(Vec3(0.12f, 0.38f, 0f), Vec3(0.42f, 0.85f, 0f), Vec3(0.62f, 1.18f, 0f)), 0.085f, segIn = 24)
            }, Mats.ceramic(0xEDE6DA))
            b.add(b.mesh { sphere(Vec3(0.64f, 1.22f, 0f), 0.11f, 28, 20) }, Mats.ceramic(0xEDE6DA))
        }
        ApparatusKind.CARD -> {
            val tilt = Mat.compose(ty = 0.78f, rotXDeg = -10f)
            fun card(mesh: MeshData, mat: GlMaterial) {
                val model = Mat.multiply(b.base, tilt)
                b.scene.add(mesh, mat.copy(), model, comp.id, "", b.world(Vec3(0f, 0.8f, 0f)))
            }
            card(b.mesh {
                roundedBox(Vec3(0f, 0f, 0f), Vec3(1.0f, 1.42f, 0.045f), exponent = 6f)
            }, Mats.paperLabel())
            val lines = MeshBuilder()
            for (i in 0 until 5) {
                lines.box(Vec3(0f, 0.48f - i * 0.22f, 0.035f),
                    Vec3(if (i == 0) 0.62f else 0.78f, if (i == 0) 0.10f else 0.055f, 0.015f))
            }
            card(lines.build(), GlMaterial.ofHex(0x0F766E, roughness = 0.6f))
            // 支架
            b.add(b.mesh {
                box(Vec3(0f, 0.05f, -0.12f), Vec3(0.9f, 0.10f, 0.42f))
            }, Mats.wood())
        }
        ApparatusKind.MODEL_BALLS -> {
            val cols = listOf(0x334155, 0xDC2626, 0x2563EB, 0xF8FAFC, 0xFACC15)
            val pts = listOf(
                Vec3(0f, 0.85f, 0f), Vec3(-0.58f, 0.42f, 0.28f), Vec3(0.58f, 0.42f, 0.28f),
                Vec3(0f, 0.42f, -0.58f), Vec3(0.38f, 1.28f, -0.22f)
            )
            val bonds = MeshBuilder()
            for (i in 1 until pts.size) bonds.cylinderBetween(pts[0], pts[i], 0.05f, segIn = 20)
            b.add(bonds.build(), Mats.whitePlastic())
            pts.forEachIndexed { i, q ->
                b.add(b.mesh { sphere(q, 0.27f, 48, 32) },
                    GlMaterial.ofHex(cols[i % cols.size], roughness = 0.3f))
            }
            b.add(b.mesh {
                cylinderBetween(Vec3(0f, 0f, 0f), Vec3(0f, 0.30f, 0f), 0.05f, segIn = 16)
                lathe(listOf(0.01f to 0f, 0.42f to 0f, 0.46f to 0.07f))
            }, Mats.darkMetal())
        }
        ApparatusKind.TOOL -> {
            when {
                comp.name.contains("钳") || comp.name.contains("镊子") -> {
                    b.add(b.mesh {
                        tubePath(listOf(Vec3(-0.55f, 0.15f, 0.10f), Vec3(0f, 0.75f, 0.05f), Vec3(0.52f, 1.30f, 0.02f)), 0.045f, segIn = 16)
                        tubePath(listOf(Vec3(-0.55f, 0.15f, -0.10f), Vec3(0f, 0.75f, -0.05f), Vec3(0.52f, 1.30f, -0.02f)), 0.045f, segIn = 16)
                    }, Mats.steel())
                    b.add(b.mesh { sphere(Vec3(0f, 0.75f, 0f), 0.075f, 20, 14) }, Mats.darkMetal())
                    b.add(b.mesh {
                        box(Vec3(0.58f, 1.36f, 0f), Vec3(0.22f, 0.06f, 0.16f))
                    }, Mats.steel())
                }
                comp.name.contains("玻璃棒") || comp.name.contains("搅拌") -> {
                    b.add(b.mesh {
                        cylinderBetween(Vec3(-0.55f, 0.12f, 0f), Vec3(0.55f, 1.25f, 0f), 0.045f, segIn = 24)
                    }, Mats.glass(0.4f), sortBias = -0.3f)
                    b.add(b.mesh { sphere(Vec3(0.57f, 1.28f, 0f), 0.06f, 20, 14) }, Mats.glass(0.45f), sortBias = -0.3f)
                }
                comp.name.contains("泥三角") -> {
                    b.add(b.mesh { torus(Vec3(0f, 0.55f, 0f), 0.45f, 0.06f) }, Mats.ceramic(0xD8CFC4))
                    val wires = MeshBuilder()
                    for (i in 0 until 3) {
                        val a = i * 2f * PI.toFloat() / 3f
                        wires.cylinderBetween(
                            Vec3(cos(a) * 0.45f, 0.55f, sin(a) * 0.45f),
                            Vec3(cos(a) * 0.62f, 0.08f, sin(a) * 0.62f), 0.03f, segIn = 12
                        )
                    }
                    b.add(wires.build(), Mats.steel())
                }
                else -> {
                    b.add(b.mesh {
                        tubePath(listOf(Vec3(-0.52f, 0.18f, 0f), Vec3(0.1f, 0.80f, 0f), Vec3(0.55f, 1.22f, 0f)), 0.055f, segIn = 20)
                    }, Mats.steel())
                    b.add(b.mesh {
                        cylinderBetween(Vec3(-0.62f, 0.08f, 0f), Vec3(-0.40f, 0.32f, 0f), 0.09f, segIn = 20)
                    }, Mats.wood())
                }
            }
        }
        ApparatusKind.SOLID_PILE -> {
            // 表面皿 + 固体堆 + 晶体颗粒
            b.add(b.mesh {
                lathe(listOf(0.01f to 0f, 0.55f to 0f, 0.78f to 0.16f, 0.82f to 0.22f))
            }, Mats.glass(0.3f), sortBias = -0.3f)
            b.add(b.mesh {
                lathe(listOf(0.62f to 0.04f, 0.44f to 0.34f, 0.18f to 0.58f, 0.01f to 0.66f))
            }, GlMaterial.ofHex(liquidHex, roughness = 0.9f))
            val crystals = MeshBuilder()
            for (i in 0 until 9) {
                val a = i * 2.4f
                val rad = 0.30f + (i % 3) * 0.14f
                crystals.crystal(
                    Vec3(cos(a) * rad, 0.20f + (i % 2) * 0.10f, sin(a) * rad),
                    0.11f + (i % 3) * 0.03f
                )
            }
            b.add(crystals.build(),
                GlMaterial.ofHex(lerpHex(liquidHex, 0xFFFFFF, 0.25f), roughness = 0.25f, metalness = 0.1f))
        }
    }
    return flamePos
}

/** 实验台 + 地面 + 背景试剂架（营造实验室空间感与 IBL 反射内容） */
private fun buildLabEnvironment(scene: GlScene) {
    fun add(mesh: MeshData, mat: GlMaterial, model: FloatArray = Mat.identity()) {
        scene.add(mesh, mat.copy(), model, -1, "", Vec3(0f, -1f, 0f))
    }
    // 地面（深色微反光，承接阴影）
    add(MeshBuilder().apply { disc(Vec3(0f, -2.75f, 0f), 16f, segIn = 72) }.build(),
        GlMaterial.ofHex(0x0D1B22, roughness = 0.32f, metalness = 0.15f))
    // 实验台：台面（bench 贴图）+ 柜体 + 抽屉缝
    add(MeshBuilder().apply {
        roundedBox(Vec3(0f, -1.60f, 0f), Vec3(8.6f, 0.26f, 5.4f), exponent = 6f)
    }.build(), Mats.bench())
    add(MeshBuilder().apply {
        box(Vec3(0f, -2.18f, 0f), Vec3(8.0f, 0.92f, 4.8f))
    }.build(), GlMaterial.ofHex(0x12333B, roughness = 0.6f, metalness = 0.1f))
    val drawers = MeshBuilder()
    for (i in 0 until 4) {
        val x = -3.0f + i * 2.0f
        drawers.box(Vec3(x, -2.18f, 2.42f), Vec3(1.8f, 0.74f, 0.04f))
        drawers.cylinderBetween(Vec3(x - 0.3f, -2.05f, 2.48f), Vec3(x + 0.3f, -2.05f, 2.48f), 0.03f, segIn = 14)
    }
    add(drawers.build(), GlMaterial.ofHex(0x1B4750, roughness = 0.5f, metalness = 0.3f))
    // 背景试剂架：两层搁板 + 一排试剂瓶（虚化背景层，不抢主体）
    val shelfZ = -3.4f
    for (shelfY in listOf(0.55f, 1.95f)) {
        add(MeshBuilder().apply {
            roundedBox(Vec3(0f, shelfY, shelfZ), Vec3(9.2f, 0.10f, 0.85f), exponent = 6f)
        }.build(), Mats.wood())
    }
    val bottleColors = listOf(0x0EA5E9, 0xF59E0B, 0x14B8A6, 0xDC2626, 0x7C3AED, 0x84CC16, 0xF97316, 0x38BDF8)
    for (row in 0..1) {
        val shelfY = if (row == 0) 0.60f else 2.00f
        for (i in 0 until 9) {
            val x = -4.0f + i * 1.0f + (if (row == 1) 0.35f else 0f)
            val h = 0.85f + ((i * 37 + row * 13) % 5) * 0.09f
            val r = 0.26f + ((i * 17) % 3) * 0.035f
            val profile = listOf(
                0.01f to 0f, r to 0f, r * 1.05f to 0.05f, r * 1.05f to h * 0.68f,
                r * 0.45f to h * 0.86f, r * 0.45f to h, r * 0.55f to h * 1.04f
            )
            val item = scene.add(
                MeshBuilder().apply { lathe(profile, segIn = 36) }.build(),
                Mats.glass(0.35f).copy(), Mat.compose(tx = x, ty = shelfY, tz = shelfZ),
                -1, "", Vec3(x, shelfY + 0.5f, shelfZ)
            )
            item.sortBias = 0.6f
            scene.add(
                MeshBuilder().apply {
                    lathe(listOf(r * 0.9f to 0f, r * 0.92f to h * 0.45f, 0.01f to h * 0.47f), segIn = 28)
                }.build(),
                Mats.liquid(bottleColors[(i + row * 3) % bottleColors.size], 0.8f).copy(),
                Mat.compose(tx = x, ty = shelfY + 0.04f, tz = shelfZ),
                -1, "", Vec3(x, shelfY + 0.4f, shelfZ)
            ).sortBias = 0.7f
            scene.add(
                MeshBuilder().apply {
                    cylinderPatch(Vec3(0f, h * 0.18f, 0f), r * 1.07f, h * 0.34f,
                        (PI / 2 - 0.9).toFloat(), 1.8f, segIn = 20)
                }.build(),
                Mats.paperLabel().copy(), Mat.compose(tx = x, ty = shelfY, tz = shelfZ),
                -1, "", Vec3(x, shelfY + 0.4f, shelfZ)
            )
        }
    }
}

/**
 * 组装一条实验的真 3D 场景：111 条实验逐条按 apparatus 建模，
 * 模板连接（导气管/导线）+ 现象粒子 + 标签 + 步骤高亮 + 液体动画。
 */
fun buildExperimentScene(
    item: Experiment, config: ExperimentSceneConfig, assets: AssetManager? = null
): GlScene {
    val scene = GlScene("exp-${item.id}")
    scene.shadowRadius = 6.2f
    scene.shadowCenter = Vec3(0f, -0.4f, 0f)
    scene.envIntensity = 0.8f
    scene.backgroundDim = 0.5f
    buildLabEnvironment(scene)

    val comps = buildSceneComponents(item)
    val heating = config.template in listOf("heating", "distillation", "flame") ||
        item.apparatus.any { it.contains("酒精灯") || it.contains("喷灯") }
    val dynamics = ArrayList<(GlFrameState) -> Unit>()
    var flamePos: Vec3? = null

    for (comp in comps) {
        val builder = ApparatusBuilder(scene, comp, dynamics, assets)
        val liquidHex = if (comp.isMain) config.colorStart else config.colorStart
        val fp = buildApparatus(builder, liquidHex, heating)
        if (fp != null) flamePos = fp
        // 仪器标签（广告牌 + 引线）
        val labelY = comp.pos.y + labelHeight(comp.kind) * comp.scale
        scene.labels.add(GlLabel(
            text = shortSceneLabel(comp.name),
            anchor = Vec3(comp.pos.x, labelY, comp.pos.z),
            heightWorld = 0.24f,
            style = GlLabel.STYLE_PILL,
            compId = comp.id,
            leaderTo = Vec3(comp.pos.x, comp.pos.y + 1.05f * comp.scale, comp.pos.z)
        ))
    }

    val main = comps.firstOrNull { it.isMain }
    if (main != null) {
        val mainTop = Vec3(main.pos.x, main.pos.y + 1.9f * main.scale, main.pos.z)
        // 模板连接件
        val target = comps.firstOrNull {
            it.kind == ApparatusKind.GAS_JAR || (it.kind == ApparatusKind.CONICAL && !it.isMain)
        } ?: comps.lastOrNull { it.id != main.id }
        if (target != null && config.template in listOf("gasPrep", "distillation", "extraction")) {
            val end = Vec3(target.pos.x, target.pos.y + 1.45f * target.scale, target.pos.z)
            val mid = Vec3((mainTop.x + end.x) / 2, max(mainTop.y, end.y) + 0.55f, (mainTop.z + end.z) / 2)
            val tube = scene.add(
                MeshBuilder().apply {
                    tubePath(listOf(
                        Vec3(main.pos.x + 0.25f, mainTop.y, main.pos.z), mid, end
                    ), 0.07f, segIn = 24)
                }.build(),
                Mats.glass(0.32f).copy(), Mat.identity(), main.id, "",
                Vec3(mid.x, mid.y, mid.z)
            )
            tube.sortBias = -0.3f
            scene.emitters.add(ParticleEmitter(
                ParticleKind.GAS_FLOW,
                Vec3(main.pos.x + 0.25f, mainTop.y, main.pos.z),
                count = 26, spread = 0.05f, rise = 0.4f,
                colorHex = config.colorEnd, size = 0.05f, target = end, speed = 1f
            ))
        }
        if (config.template in listOf("galvanic", "electrolysis")) {
            // 红/黑导线（垂弧）+ 电子流 + 离子迁移
            val left = Vec3(main.pos.x - 0.55f, main.pos.y + 1.85f, main.pos.z)
            val right = Vec3(main.pos.x + 0.55f, main.pos.y + 1.85f, main.pos.z)
            val wireTop = Vec3(main.pos.x, main.pos.y + 2.65f, main.pos.z)
            scene.add(MeshBuilder().apply {
                tubePath(listOf(left, Vec3(main.pos.x - 0.3f, wireTop.y, main.pos.z), wireTop), 0.035f, segIn = 16)
            }.build(), GlMaterial.ofHex(0x1F2937, roughness = 0.55f).copy(),
                Mat.identity(), main.id, "", wireTop)
            scene.add(MeshBuilder().apply {
                tubePath(listOf(wireTop, Vec3(main.pos.x + 0.3f, wireTop.y, main.pos.z), right), 0.035f, segIn = 16)
            }.build(), GlMaterial.ofHex(0xDC2626, roughness = 0.55f).copy(),
                Mat.identity(), main.id, "", wireTop)
            // 小灯泡（原电池）/ 电源指示
            val bulb = scene.add(MeshBuilder().apply {
                sphere(wireTop + Vec3(0f, 0.16f, 0f), 0.14f, 36, 24)
            }.build(), GlMaterial.emissiveOf(0xFDE68A, 1.2f, alpha = 0.85f, transparent = true).copy(),
                Mat.identity(), main.id, "bulb", wireTop)
            bulb.sortBias = -0.2f
            dynamics.add { st ->
                bulb.material.emissiveIntensity = 0.4f + st.progress * 2.2f
            }
            scene.emitters.add(ParticleEmitter(
                ParticleKind.ELECTRONS, Vec3(main.pos.x, main.pos.y + 1.85f, main.pos.z),
                count = 14, spread = 0.55f, rise = 0.8f, colorHex = 0xFBBF24,
                size = 0.055f, additive = true, speed = 1f
            ))
            scene.emitters.add(ParticleEmitter(
                ParticleKind.IONS, Vec3(main.pos.x, main.pos.y + 0.35f, main.pos.z),
                count = 30, spread = 0.5f, rise = 0.85f, colorHex = 0x3B82F6,
                size = 0.06f, speed = 1f
            ))
        }
        // 现象粒子（主容器）
        val origin = Vec3(main.pos.x, main.pos.y + 0.30f * main.scale, main.pos.z)
        val spread = 0.42f * main.scale
        val rise = 1.05f * main.scale
        val emitter = when (config.phenomenon) {
            "bubbles" -> ParticleEmitter(ParticleKind.BUBBLES, origin, 70, spread, rise,
                0xE0F2FE, size = 0.055f, speed = 1.2f)
            "precipitate" -> ParticleEmitter(ParticleKind.PRECIPITATE,
                Vec3(origin.x, origin.y + 0.1f, origin.z), 80, spread, rise,
                config.colorEnd, size = 0.045f, speed = 0.8f)
            "crystals" -> ParticleEmitter(ParticleKind.CRYSTALS, origin, 60, spread, rise * 0.7f,
                config.colorEnd, size = 0.05f, additive = true, speed = 0.6f)
            "sparks" -> ParticleEmitter(ParticleKind.SPARKS,
                Vec3(origin.x, origin.y + 0.7f, origin.z), 70, spread, rise,
                0xF97316, size = 0.05f, additive = true, speed = 1.4f)
            "smoke" -> ParticleEmitter(ParticleKind.SMOKE,
                Vec3(origin.x, origin.y + 1.2f, origin.z), 40, spread * 0.7f, rise * 1.4f,
                0xE2E8F0, size = 0.22f, speed = 0.7f)
            "mirror" -> ParticleEmitter(ParticleKind.MIRROR, origin, 70, spread * 1.15f, rise,
                0xFFFFFF, size = 0.045f, additive = true, speed = 0.8f)
            "layers" -> ParticleEmitter(ParticleKind.LAYERS, origin, 60, spread, rise,
                config.colorStart, config.colorEnd, size = 0.05f, speed = 0.7f)
            "flameColor" -> ParticleEmitter(ParticleKind.FLAME_COLOR,
                Vec3(origin.x, origin.y + 0.8f, origin.z), 60, spread * 0.8f, rise * 1.2f,
                config.colorEnd, 0xFDE68A, size = 0.11f, additive = true, speed = 1.3f)
            "beam" -> ParticleEmitter(ParticleKind.BEAM,
                Vec3(origin.x - 1.9f, origin.y + 0.55f, origin.z), 46, 0.05f, 0.2f,
                0xEF4444, size = 0.045f, additive = true,
                target = Vec3(origin.x + 1.9f, origin.y + 0.45f, origin.z), speed = 1.6f)
            else -> ParticleEmitter(ParticleKind.SWIRL, origin, 64, spread, rise,
                config.colorEnd, size = 0.05f, speed = 1f)
        }
        scene.emitters.add(emitter)
        if (config.phenomenon == "beam") {
            // 丁达尔光束体积感：半透明发光圆柱
            val beamItem = scene.add(MeshBuilder().apply {
                cylinderBetween(
                    Vec3(origin.x - 2.1f, origin.y + 0.58f, origin.z),
                    Vec3(origin.x + 2.0f, origin.y + 0.46f, origin.z), 0.09f, segIn = 24
                )
            }.build(), GlMaterial.emissiveOf(0xEF4444, 1.1f, alpha = 0.35f, transparent = true).copy(),
                Mat.identity(), main.id, "beam", origin)
            beamItem.sortBias = -0.15f
            beamItem.material.depthWrite = false
        }
    }

    // 无高亮圆环/圆弧：物料流粒子由当前仪器连续流向主反应器（一条龙）
    val flowParticles = (0 until 16).map {
        scene.add(MeshBuilder().apply {
            sphere(Vec3(0f, 0f, 0f), 0.055f, 20, 14)
        }.build(), GlMaterial.emissiveOf(config.colorEnd, 1.1f).copy(),
            Mat.compose(ty = -10f), -1, "flowParticle", Vec3(0f, -10f, 0f))
            .also { item -> item.material.castShadow = false; item.visible = false }
    }

    // 单场景面数统计（性能核对：OBJ 本体 + 程序化动态层）
    val totalFaces = scene.items.sumOf { it.mesh.indices.size / 3 }
    Log.i("ChemObj3D", "scene ${scene.name} items=${scene.items.size} faces=$totalFaces")

    if (flamePos != null) {
        scene.pointLightPos = flamePos
        scene.pointLightHex = 0xFF9A3C
        scene.pointLightIntensity = 2.6f
    }

    scene.onFrame = { st, sc ->
        for (d in dynamics) d(st)
        // 高亮：当前仪器材质脉冲 + 标签 + 地面环
        for (item in sc.items) {
            item.material.highlight = if (item.compId == st.activeIndex && item.compId >= 0) 1f else 0f
        }
        for (label in sc.labels) {
            label.highlighted = label.compId == st.activeIndex
        }
        val active = comps.firstOrNull { it.id == st.activeIndex }
        val mainComp = comps.firstOrNull { it.isMain }
        val flowing = active != null && mainComp != null && active.id != mainComp.id &&
            st.progress > 0.02f && st.progress < 0.99f
        flowParticles.forEachIndexed { i, node ->
            node.visible = flowing
            if (flowing && active != null && mainComp != null) {
                val a = Vec3(active.pos.x, active.pos.y + 1.55f * active.scale, active.pos.z)
                val b = Vec3(mainComp.pos.x, mainComp.pos.y + 1.85f * mainComp.scale, mainComp.pos.z)
                val mid = Vec3((a.x + b.x) / 2, max(a.y, b.y) + 0.55f, (a.z + b.z) / 2)
                val t = (st.time * 0.38f + i.toFloat() / flowParticles.size) % 1f
                val u = 1f - t
                val px = u * u * a.x + 2 * u * t * mid.x + t * t * b.x
                val py = u * u * a.y + 2 * u * t * mid.y + t * t * b.y
                val pz = u * u * a.z + 2 * u * t * mid.z + t * t * b.z
                val s = 0.55f + 0.65f * sin(t * Math.PI.toFloat())
                node.model = Mat.compose(tx = px, ty = py, tz = pz, sx = s, sy = s, sz = s)
                node.sortCenter = Vec3(px, py, pz)
            }
        }
        if (sc.pointLightPos != null) {
            sc.pointLightIntensity = (2.2f + 0.25f * sin(st.time * 3.1f)) *
                if (st.progress > 0.03f) 1f else 0.25f
        }
    }
    return scene
}
