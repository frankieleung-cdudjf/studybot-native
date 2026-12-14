package com.tifen.chem.gl3d

import android.content.Context
import android.graphics.Bitmap
import android.util.LruCache
import com.tifen.chem.ElementStyle
import com.tifen.chem.MoleculeModel
import com.tifen.chem.MoleculeRenderMode
import com.tifen.chem.Vec3
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sqrt

/**
 * 分子/晶体真 3D：29 个模型球棍/空间填充/棍状三种模式，
 * 原子为高段数 PBR 球体（64×40），键为圆柱（双键/三键平行多柱），
 * 晶胞棱边虚线，选中原子发光壳，元素符号广告牌标签，射线点选。
 */

fun atomRadius(el: String, mode: MoleculeRenderMode): Float {
    val base = ElementStyle.radius(el)
    return when (mode) {
        MoleculeRenderMode.BALL_STICK -> base * 0.62f
        MoleculeRenderMode.SPACE_FILL -> base * 1.08f
        MoleculeRenderMode.STICK -> 0.13f
    }
}

fun moleculeExtent(model: MoleculeModel): Float =
    max(model.atoms.maxOf { max(abs(it.x), max(abs(it.y), abs(it.z))) }, 0.6f)

fun buildMoleculeScene(
    model: MoleculeModel, mode: MoleculeRenderMode, showBonds: Boolean
): GlScene {
    val scene = GlScene("mol-${model.id}-${mode.name}")
    val extent = moleculeExtent(model)
    scene.shadowRadius = extent * 2.6f + 1.2f
    scene.shadowCenter = Vec3(0f, -extent * 0.4f, 0f)
    scene.envIntensity = 0.95f
    scene.backgroundDim = 0.42f

    // 展示台：深色圆盘底座 + 金属环（承接阴影与反射）
    val pedestalY = -extent - 0.55f
    scene.add(
        MeshBuilder().apply {
            lathe(listOf(
                0.01f to 0f, extent * 1.25f to 0f, extent * 1.38f to 0.10f,
                extent * 1.38f to 0.22f, extent * 1.28f to 0.30f
            ), seg = 72)
        }.build(),
        GlMaterial.ofHex(0x10242E, roughness = 0.28f, metalness = 0.35f).copy(),
        Mat.compose(ty = pedestalY), -1, "", Vec3(0f, pedestalY, 0f)
    )
    scene.add(
        MeshBuilder().apply { torus(Vec3(0f, 0f, 0f), extent * 1.33f, 0.035f) }.build(),
        GlMaterial.textured("brushed_steel", roughness = 0.7f, metalness = 1f).copy(),
        Mat.compose(ty = pedestalY + 0.26f), -1, "", Vec3(0f, pedestalY, 0f)
    )
    scene.add(
        MeshBuilder().apply { disc(Vec3(0f, pedestalY - 0.02f, 0f), extent * 4.2f, seg = 72) }.build(),
        GlMaterial.ofHex(0x0C1A21, roughness = 0.35f, metalness = 0.1f).copy(),
        Mat.identity(), -1, "", Vec3(0f, pedestalY, 0f)
    )

    // 晶胞棱边（虚线段）
    if (model.isCrystal) {
        val e = 1.08f
        val corners = listOf(
            Vec3(-e, -e, -e), Vec3(e, -e, -e), Vec3(e, e, -e), Vec3(-e, e, -e),
            Vec3(-e, -e, e), Vec3(e, -e, e), Vec3(e, e, e), Vec3(-e, e, e)
        )
        val edges = listOf(
            0 to 1, 1 to 2, 2 to 3, 3 to 0, 4 to 5, 5 to 6, 6 to 7, 7 to 4,
            0 to 4, 1 to 5, 2 to 6, 3 to 7
        )
        val edgeMesh = MeshBuilder()
        for ((a, b) in edges) {
            val pa = corners[a]; val pb = corners[b]
            val dashes = 9
            for (i in 0 until dashes) {
                if (i % 2 == 1) continue
                val t0 = i.toFloat() / dashes; val t1 = (i + 1).toFloat() / dashes
                edgeMesh.cylinderBetween(
                    pa + (pb - pa) * t0, pa + (pb - pa) * t1, 0.016f, seg = 10, caps = false
                )
            }
        }
        scene.add(
            edgeMesh.build(),
            GlMaterial.emissiveOf(0x5EEAD4, 0.55f).copy(),
            Mat.identity(), -1, "", Vec3(0f, 0f, 0f)
        )
    }

    // 化学键：圆柱，双键/三键平行偏移
    if (showBonds && mode != MoleculeRenderMode.SPACE_FILL) {
        val bondMesh = MeshBuilder()
        val bondR = if (mode == MoleculeRenderMode.STICK) 0.105f else 0.085f
        for (bond in model.bonds) {
            val pa = model.atoms[bond.a].pos
            val pb = model.atoms[bond.b].pos
            val axis = (pb - pa).normalized()
            val ref = if (abs(axis.y) > 0.9f) Vec3(1f, 0f, 0f) else Vec3(0f, 1f, 0f)
            val side = axis.cross(ref).normalized()
            val offsets = when (bond.order) {
                1 -> listOf(0f)
                2 -> listOf(-0.11f, 0.11f)
                else -> listOf(-0.14f, 0f, 0.14f)
            }
            val r = if (bond.order == 1) bondR else bondR * 0.72f
            for (off in offsets) {
                bondMesh.cylinderBetween(pa + side * off, pb + side * off, r, seg = 28)
            }
        }
        scene.add(
            bondMesh.build(),
            GlMaterial.ofHex(0xD7DEE6, roughness = 0.38f, metalness = 0.25f).copy(),
            Mat.identity(), -1, "", Vec3(0f, 0f, 0f)
        )
    }

    // 原子球体（按元素分组材质，逐个网格以便选中高亮独立）
    model.atoms.forEachIndexed { i, atom ->
        val r = atomRadius(atom.el, mode)
        val mat = GlMaterial.ofHex(
            ElementStyle.hex(atom.el),
            roughness = if (atom.el in listOf("Cu", "Zn", "Fe", "Mg", "Na", "Cs", "Ca")) 0.3f else 0.34f,
            metalness = if (atom.el in listOf("Cu", "Zn", "Fe", "Mg")) 0.55f else 0.05f
        )
        scene.add(
            MeshBuilder().apply { sphere(atom.pos, r, 64, 40) }.build(),
            mat, Mat.identity(), i, "atom", atom.pos
        )
        scene.labels.add(GlLabel(
            text = atom.el,
            anchor = atom.pos,
            heightWorld = max(r * 0.95f, 0.16f),
            style = GlLabel.STYLE_ATOM,
            compId = i
        ))
    }

    // 选中高亮壳（位置由帧状态 activeIndex 驱动，复用步骤高亮通道）
    val shell = scene.add(
        MeshBuilder().apply { sphere(Vec3(0f, 0f, 0f), 1f, 48, 32) }.build(),
        GlMaterial.emissiveOf(0xFBBF24, 1.1f, alpha = 0.30f, transparent = true).copy(),
        Mat.identity(), -1, "selectedShell", Vec3(0f, 0f, 0f)
    )
    shell.sortBias = -0.4f
    shell.material.depthWrite = false
    shell.visible = false

    scene.onFrame = { st, _ ->
        val sel = st.activeIndex
        if (sel in model.atoms.indices) {
            val atom = model.atoms[sel]
            val r = atomRadius(atom.el, mode) * 1.22f
            val pulse = 1f + 0.04f * kotlin.math.sin(st.time * 4.5f)
            shell.model = Mat.compose(
                tx = atom.x, ty = atom.y, tz = atom.z,
                sx = r * pulse, sy = r * pulse, sz = r * pulse
            )
            shell.sortCenter = atom.pos
            shell.visible = true
        } else {
            shell.visible = false
        }
        for (label in scene.labels) label.highlighted = label.compId == sel
    }
    return scene
}

/**
 * 射线点选原子：由相机与 NDC 坐标构造射线，求与原子球最近交点。
 * 返回原子序号，无命中返回 null。
 */
fun pickAtom(
    model: MoleculeModel, mode: MoleculeRenderMode,
    yaw: Float, pitch: Float, distance: Float, target: Vec3,
    ndcX: Float, ndcY: Float, aspect: Float, fovDeg: Float = 42f
): Int? {
    val camera = GlCamera(yaw, pitch, distance, target, fovDeg)
    val eye = camera.eye()
    val tanHalf = kotlin.math.tan(fovDeg * kotlin.math.PI.toFloat() / 360f)
    val dir = (camera.forward() +
        camera.right() * (ndcX * tanHalf * aspect) +
        camera.up() * (ndcY * tanHalf)).normalized()
    var best: Int? = null
    var bestT = Float.MAX_VALUE
    model.atoms.forEachIndexed { i, atom ->
        val r = max(atomRadius(atom.el, mode) * 1.35f, 0.22f)
        val oc = eye - atom.pos
        val b = oc.dot(dir)
        val c = oc.dot(oc) - r * r
        val disc = b * b - c
        if (disc >= 0f) {
            val t = -b - sqrt(disc)
            if (t > 0f && t < bestT) {
                bestT = t; best = i
            }
        }
    }
    return best
}

/** 分子缩略图缓存：离屏真 3D 渲染一帧，列表复用 */
object MoleculeThumbnails {
    private val cache = LruCache<String, Bitmap>(40)

    fun get(context: Context, model: MoleculeModel): Bitmap? {
        cache.get(model.id)?.let { return it }
        val extent = moleculeExtent(model)
        val scene = buildMoleculeScene(model, MoleculeRenderMode.BALL_STICK, showBonds = true)
        val camera = GlCamera(
            yaw = 0.7f, pitch = 0.42f,
            distance = extent * 3.4f + 1.6f,
            target = Vec3(0f, -extent * 0.12f, 0f)
        )
        val bmp = GlOffscreen.render(context, scene, camera, 360, 300)
        if (bmp != null) cache.put(model.id, bmp)
        return bmp
    }
}

/** 与引擎 fitWidth 一致的有效相机距离（点选射线须与渲染一致） */
fun effectiveDistance(baseDistance: Float, fitWidth: Float, aspect: Float, fovDeg: Float = 42f): Float {
    if (fitWidth <= 0f || aspect <= 0f) return baseDistance
    val tanHalf = kotlin.math.tan(fovDeg * kotlin.math.PI.toFloat() / 360f)
    return max(baseDistance, fitWidth / (2f * tanHalf * aspect))
}
