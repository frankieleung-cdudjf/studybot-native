package com.tifen.chem.gl3d

import android.content.res.AssetManager
import android.util.Log
import com.tifen.chem.ApparatusKind
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sqrt

/**
 * 化境ChemX 真 3D OBJ 模型运行时接入（Android）。
 *
 * 资产：assets/models3d/<name>.obj + materials.mtl（20 件，米制真实尺寸、
 * Y 轴向上、原点在底座中心、带 UV/法线/部件组 g/usemtl）。
 * 解析器支持 v/vt/vn/f（三角面，含负索引）/g/usemtl/mtllib（忽略，材质映射
 * 见 Mats.objMaterial），按 (部件组, usemtl) 切分生成现有 MeshData
 * （position+normal+uv+tangent，切线由 UV 导数求得并与法线正交化）。
 * 几何按文件名缓存共享：同一模型多件仪器共用同一 MeshData，仅材质/矩阵独立。
 * 加载失败（资产缺失/解析异常）返回 null，调用方回退程序化建模，不崩溃。
 *
 * 面数估算（资产清单）：20 件合计 441,720 面；单件最大 burette 75,636 面、
 * balance 54,956 面。典型实验场景 4~6 件仪器 + 程序化动态层（液体/粒子），
 * 总面数约 8 万~25 万（滴定场景含滴定管约 12 万），GLES3 中端机可承受；
 * buildExperimentScene 会 Log.i 打印每场景实际面数（tag ChemObj3D）。
 */

class ObjPart(
    val group: String,
    val materialName: String,
    val mesh: MeshData
) {
    val faceCount: Int get() = mesh.indices.size / 3
}

class ObjModel(
    val file: String,
    val parts: List<ObjPart>,
    /** 包围盒（米）：min/max 各 [x,y,z] */
    val bboxMin: FloatArray,
    val bboxMax: FloatArray
) {
    val heightM: Float get() = max(bboxMax[1] - bboxMin[1], 1e-6f)
    val faceCount: Int get() = parts.sumOf { it.faceCount }
}

/** 仪器 kind -> OBJ 规格：目标本体高度（场景单位）、抬升、倾斜、隐藏部件组 */
class ObjSpec(
    val file: String,
    val targetHeight: Float,
    val liftY: Float = 0f,
    val offsetX: Float = 0f,
    val tiltZDeg: Float = 0f,
    val hideGroups: Set<String> = emptySet(),
    /** 标签高度（场景单位，与 labelHeight 一致） */
    val labelHeight: Float
)

object ObjCatalog {
    /**
     * 20 件映射（distillFlask 复用 round_flask + 程序化支管/温度计叠加）。
     * 归一化：按包围盒高度缩放至 targetHeight，底面落 liftY（台面/支架面），
     * x/z 保持模型原点（底座中心），旁置件（灯帽/坩埚盖/研杵）不参与居中。
     * stand 的 bench_top_slab 为可隐藏台面板，场景已有实验台，必须隐藏防重叠。
     */
    fun spec(kind: ApparatusKind): ObjSpec? = when (kind) {
        ApparatusKind.BEAKER -> ObjSpec("beaker.obj", 1.30f, labelHeight = 1.62f)
        ApparatusKind.GAS_JAR -> ObjSpec("gas_jar.obj", 1.60f, labelHeight = 1.92f)
        ApparatusKind.TEST_TUBE -> ObjSpec("test_tube.obj", 1.75f, labelHeight = 2.05f)
        ApparatusKind.CONICAL -> ObjSpec("conical_flask.obj", 1.54f, labelHeight = 1.86f)
        ApparatusKind.ROUND_FLASK -> ObjSpec("round_flask.obj", 2.00f, liftY = 0.10f, labelHeight = 2.42f)
        ApparatusKind.DISTILL_FLASK -> ObjSpec("round_flask.obj", 2.00f, liftY = 0.10f, labelHeight = 2.95f)
        ApparatusKind.VOLUMETRIC -> ObjSpec("volumetric_flask.obj", 2.35f, labelHeight = 2.67f)
        ApparatusKind.BURETTE -> ObjSpec("burette.obj", 2.55f, liftY = 0.35f, labelHeight = 3.20f)
        ApparatusKind.FUNNEL -> ObjSpec("funnel.obj", 1.45f, liftY = 0.55f, labelHeight = 2.32f)
        ApparatusKind.SEP_FUNNEL -> ObjSpec("sep_funnel.obj", 2.05f, liftY = 0.25f, labelHeight = 2.62f)
        ApparatusKind.BOTTLE -> ObjSpec("reagent_bottle.obj", 1.62f, labelHeight = 1.94f)
        // 冷凝管沿局部 Y 建模后倾斜 56°（与程序化版一致），中心抬至 1.18
        ApparatusKind.CONDENSER -> ObjSpec(
            "condenser.obj", 2.90f, liftY = 1.18f, offsetX = 0.05f,
            tiltZDeg = 56f, labelHeight = 2.75f
        )
        ApparatusKind.LAMP -> ObjSpec("alcohol_lamp.obj", 1.02f, labelHeight = 2.35f)
        ApparatusKind.STAND -> ObjSpec(
            "stand.obj", 2.55f, hideGroups = setOf("bench_top_slab"), labelHeight = 2.87f
        )
        ApparatusKind.BALANCE -> ObjSpec("balance.obj", 1.15f, labelHeight = 1.47f)
        ApparatusKind.CRUCIBLE -> ObjSpec("crucible.obj", 0.62f, liftY = 0.50f, labelHeight = 1.45f)
        ApparatusKind.DISH -> ObjSpec("evaporating_dish.obj", 0.42f, labelHeight = 0.78f)
        ApparatusKind.THERMOMETER -> ObjSpec(
            "thermometer.obj", 2.20f, tiltZDeg = 4f, labelHeight = 2.52f
        )
        ApparatusKind.DROPPER -> ObjSpec(
            "dropper.obj", 1.85f, liftY = 0.72f, offsetX = -0.15f,
            tiltZDeg = 24f, labelHeight = 2.55f
        )
        ApparatusKind.MORTAR -> ObjSpec("mortar.obj", 0.58f, labelHeight = 0.95f)
        ApparatusKind.CELL -> ObjSpec("cell.obj", 2.05f, labelHeight = 2.37f)
        else -> null
    }

    /** 全部 20 件文件名（引用完整性核对用） */
    val ALL_FILES = listOf(
        "beaker.obj", "test_tube.obj", "conical_flask.obj", "round_flask.obj",
        "volumetric_flask.obj", "burette.obj", "funnel.obj", "sep_funnel.obj",
        "gas_jar.obj", "reagent_bottle.obj", "condenser.obj", "alcohol_lamp.obj",
        "stand.obj", "balance.obj", "crucible.obj", "evaporating_dish.obj",
        "thermometer.obj", "dropper.obj", "mortar.obj", "cell.obj"
    )
}

object ObjModelCache {
    private const val TAG = "ChemObj3D"
    // 解析缓存 LRU 上限（lane7）：20 件 OBJ 全缓存几何内存大，只保留最近 8 件，
    // 淘汰后下次用到重新解析（解析结果可复现，不影响正确性）。
    private const val MAX_CACHED = 8
    private val cache = LinkedHashMap<String, ObjModel?>(16, 0.75f, true)

    @Synchronized
    fun clear() {
        cache.clear()
        Log.i(TAG, "OBJ cache cleared")
    }

    @Synchronized
    fun cachedCount(): Int = cache.size

    /** 加载并缓存（共享几何）；失败返回 null 并缓存失败结果避免重复解析 */
    @Synchronized
    fun load(assets: AssetManager?, file: String): ObjModel? {
        if (assets == null) return null
        if (cache.containsKey(file)) return cache[file]
        // 流式逐行解析（不再 readLines 整文件入内存）；catch Throwable 含
        // OutOfMemoryError——旧版只 catch Exception，OOM 直接闪退。失败回退程序化建模。
        val model = try {
            assets.open("models3d/$file").bufferedReader().use { reader ->
                parse(file, generateSequence { reader.readLine() }.asIterable())
            }
        } catch (t: Throwable) {
            Log.w(TAG, "OBJ load failed $file: ${t.message}")
            null
        }
        if (model != null) {
            Log.i(TAG, "OBJ $file parts=${model.parts.size} faces=${model.faceCount} " +
                "h=${model.heightM}m")
        }
        cache[file] = model
        while (cache.size > MAX_CACHED) {
            val eldest = cache.keys.firstOrNull { it != file } ?: break
            cache.remove(eldest)
            Log.i(TAG, "OBJ cache LRU evict $eldest (size=${cache.size})")
        }
        return model
    }

    /** 原始类型可增长缓冲：避免 ArrayList<Float> 装箱（大模型数十万个 Float 对象）。 */
    private class FloatBuf(cap: Int = 8192) {
        var a = FloatArray(cap); var size = 0; private set
        fun add(v: Float) { if (size == a.size) a = a.copyOf(a.size * 2); a[size++] = v }
        operator fun get(i: Int): Float = a[i]
    }
    private class IntBuf(cap: Int = 8192) {
        var a = IntArray(cap); var size = 0; private set
        fun add(v: Int) { if (size == a.size) a = a.copyOf(a.size * 2); a[size++] = v }
        operator fun get(i: Int): Int = a[i]
    }

    /** 纯解析（可单测）：lines 可为流式 Iterable，逐行消费不整文件驻留 */
    fun parse(file: String, lines: Iterable<String>): ObjModel? {
        val pos = FloatBuf()   // x,y,z
        val uv = FloatBuf()    // u,v
        val nor = FloatBuf()   // x,y,z
        var group = "default"
        var material = "glass"
        // (group, material) -> 部件构建器，保持出现顺序
        val builders = LinkedHashMap<Pair<String, String>, PartBuilder>()
        fun builder(): PartBuilder =
            builders.getOrPut(group to material) { PartBuilder(group, material) }

        var minX = Float.MAX_VALUE; var minY = Float.MAX_VALUE; var minZ = Float.MAX_VALUE
        var maxX = -Float.MAX_VALUE; var maxY = -Float.MAX_VALUE; var maxZ = -Float.MAX_VALUE

        for (raw in lines) {
            if (raw.isEmpty()) continue
            when (raw[0]) {
                'v' -> {
                    val p = raw.split(' ')
                    when {
                        raw.startsWith("v ") && p.size >= 4 -> {
                            val x = p[1].toFloat(); val y = p[2].toFloat(); val z = p[3].toFloat()
                            pos.add(x); pos.add(y); pos.add(z)
                            if (x < minX) minX = x; if (x > maxX) maxX = x
                            if (y < minY) minY = y; if (y > maxY) maxY = y
                            if (z < minZ) minZ = z; if (z > maxZ) maxZ = z
                        }
                        raw.startsWith("vt ") && p.size >= 3 -> {
                            uv.add(p[1].toFloat()); uv.add(p[2].toFloat())
                        }
                        raw.startsWith("vn ") && p.size >= 4 -> {
                            nor.add(p[1].toFloat()); nor.add(p[2].toFloat()); nor.add(p[3].toFloat())
                        }
                    }
                }
                'g' -> if (raw.startsWith("g ")) group = raw.substring(2).trim()
                'u' -> if (raw.startsWith("usemtl ")) material = raw.substring(7).trim()
                'f' -> if (raw.startsWith("f ")) {
                    val p = raw.split(' ')
                    if (p.size < 4) continue
                    val b = builder()
                    // 扇形三角化（资产为三角面，兼容多边形）
                    val corners = (1 until p.size).map { parseCorner(p[it], pos.size / 3, uv.size / 2, nor.size / 3) }
                    for (i in 1 until corners.size - 1) {
                        b.addCorner(corners[0], pos, uv, nor)
                        b.addCorner(corners[i], pos, uv, nor)
                        b.addCorner(corners[i + 1], pos, uv, nor)
                    }
                }
                else -> Unit // o/mtllib/s/注释等忽略
            }
        }
        if (builders.isEmpty() || pos.size == 0) return null
        val parts = builders.values.mapNotNull { it.build() }
        if (parts.isEmpty()) return null
        return ObjModel(
            file, parts,
            floatArrayOf(minX, minY, minZ), floatArrayOf(maxX, maxY, maxZ)
        )
    }

    /** 解析面角 "v/vt/vn"（vt/vn 可缺省，支持负索引），返回 [v, vt, vn] 0 基，缺省 -1 */
    private fun parseCorner(token: String, vCount: Int, vtCount: Int, vnCount: Int): IntArray {
        val seg = token.split('/')
        fun idx(s: String?, count: Int): Int {
            if (s.isNullOrEmpty()) return -1
            val n = s.toInt()
            return if (n > 0) n - 1 else count + n
        }
        return intArrayOf(
            idx(seg.getOrNull(0), vCount),
            idx(seg.getOrNull(1), vtCount),
            idx(seg.getOrNull(2), vnCount)
        )
    }

    private class PartBuilder(val group: String, val materialName: String) {
        private val verts = FloatBuf(4096)  // pos3+nor3+uv2，暂不含切线
        private val idx = IntBuf()
        private val dedup = HashMap<Long, Int>()

        fun addCorner(c: IntArray, pos: FloatBuf, uv: FloatBuf, nor: FloatBuf) {
            val vi = c[0]; val ti = c[1]; val ni = c[2]
            if (vi < 0 || vi * 3 + 2 >= pos.size) return
            // 索引 < 2^21 时打包去重（资产最大 44,117 顶点）
            val key = (vi.toLong() shl 42) or ((ti + 1).toLong() shl 21) or (ni + 1).toLong()
            val existing = dedup[key]
            if (existing != null) { idx.add(existing); return }
            val id = verts.size / 8
            verts.add(pos[vi * 3]); verts.add(pos[vi * 3 + 1]); verts.add(pos[vi * 3 + 2])
            if (ni >= 0 && ni * 3 + 2 < nor.size) {
                verts.add(nor[ni * 3]); verts.add(nor[ni * 3 + 1]); verts.add(nor[ni * 3 + 2])
            } else { verts.add(0f); verts.add(1f); verts.add(0f) }
            if (ti >= 0 && ti * 2 + 1 < uv.size) {
                verts.add(uv[ti * 2]); verts.add(uv[ti * 2 + 1])
            } else { verts.add(0f); verts.add(0f) }
            dedup[key] = id
            idx.add(id)
        }

        fun build(): ObjPart? {
            if (idx.size < 3) return null
            val vCount = verts.size / 8
            // 切线：由每三角 UV 导数累加，再与法线正交化，w 为副切线符号
            val tan = FloatArray(vCount * 4)
            var i = 0
            while (i + 2 < idx.size) {
                val a = idx[i]; val b = idx[i + 1]; val c = idx[i + 2]
                val ax = verts[a * 8]; val ay = verts[a * 8 + 1]; val az = verts[a * 8 + 2]
                val e1x = verts[b * 8] - ax; val e1y = verts[b * 8 + 1] - ay; val e1z = verts[b * 8 + 2] - az
                val e2x = verts[c * 8] - ax; val e2y = verts[c * 8 + 1] - ay; val e2z = verts[c * 8 + 2] - az
                val du1 = verts[b * 8 + 6] - verts[a * 8 + 6]
                val dv1 = verts[b * 8 + 7] - verts[a * 8 + 7]
                val du2 = verts[c * 8 + 6] - verts[a * 8 + 6]
                val dv2 = verts[c * 8 + 7] - verts[a * 8 + 7]
                val det = du1 * dv2 - du2 * dv1
                if (abs(det) > 1e-12f) {
                    val r = 1f / det
                    val tx = (e1x * dv2 - e2x * dv1) * r
                    val ty = (e1y * dv2 - e2y * dv1) * r
                    val tz = (e1z * dv2 - e2z * dv1) * r
                    val bx = (e2x * du1 - e1x * du2) * r
                    val by = (e2y * du1 - e1y * du2) * r
                    val bz = (e2z * du1 - e1z * du2) * r
                    for (v in intArrayOf(a, b, c)) {
                        tan[v * 4] += tx; tan[v * 4 + 1] += ty; tan[v * 4 + 2] += tz
                        // w 符号暂存副切线与 (n x t) 的点积符号，累加后判定
                        val nx = verts[v * 8 + 3]; val ny = verts[v * 8 + 4]; val nz = verts[v * 8 + 5]
                        val cx = ny * tz - nz * ty; val cy = nz * tx - nx * tz; val cz = nx * ty - ny * tx
                        tan[v * 4 + 3] += cx * bx + cy * by + cz * bz
                    }
                }
                i += 3
            }
            val out = FloatArray(vCount * MeshData.STRIDE)
            for (v in 0 until vCount) {
                val o = v * MeshData.STRIDE; val s = v * 8
                out[o] = verts[s]; out[o + 1] = verts[s + 1]; out[o + 2] = verts[s + 2]
                var nx = verts[s + 3]; var ny = verts[s + 4]; var nz = verts[s + 5]
                val nl = max(sqrt(nx * nx + ny * ny + nz * nz), 1e-9f)
                nx /= nl; ny /= nl; nz /= nl
                out[o + 3] = nx; out[o + 4] = ny; out[o + 5] = nz
                out[o + 6] = verts[s + 6]; out[o + 7] = verts[s + 7]
                var tx = tan[v * 4]; var ty = tan[v * 4 + 1]; var tz = tan[v * 4 + 2]
                val d = nx * tx + ny * ty + nz * tz
                tx -= nx * d; ty -= ny * d; tz -= nz * d
                val tl = sqrt(tx * tx + ty * ty + tz * tz)
                if (tl < 1e-9f) {
                    // 退化 UV：任取与法线垂直方向
                    tx = if (abs(ny) < 0.9f) -nz else 0f
                    ty = 0f
                    tz = if (abs(ny) < 0.9f) nx else -ny
                    val l2 = max(sqrt(tx * tx + ty * ty + tz * tz), 1e-9f)
                    tx /= l2; ty /= l2; tz /= l2
                } else { tx /= tl; ty /= tl; tz /= tl }
                out[o + 8] = tx; out[o + 9] = ty; out[o + 10] = tz
                out[o + 11] = if (tan[v * 4 + 3] < 0f) -1f else 1f
            }
            val indices = idx.a.copyOf(idx.size)
            return ObjPart(group, materialName, MeshData(out, indices))
        }
    }
}
