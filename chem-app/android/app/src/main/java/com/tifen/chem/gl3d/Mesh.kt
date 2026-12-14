package com.tifen.chem.gl3d

import com.tifen.chem.Vec3
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * 真 3D 几何层：所有网格均为索引化三角网格，顶点格式
 * position(3) + normal(3) + uv(2) + tangent(4, w=副切线方向符号)，供 PBR 法线贴图使用。
 * 回转体默认 72 段，球体 64×40，保证轮廓与高光连续。
 */
class MeshData(val vertices: FloatArray, val indices: IntArray) {
    val vertexCount: Int get() = vertices.size / STRIDE
    companion object { const val STRIDE = 12 }
}

/**
 * 程序化网格 LOD（lane7 防发烫）：场景构建前由画质预设设置 factor，
 * 各图元分段数按 factor 缩放（下限保证轮廓不破面）。OBJ 模型为共享缓存几何不重建，
 * 靠纹理/粒子/阴影/帧率分档控制开销。
 */
object MeshLod {
    @Volatile var factor: Float = 0.7f
    fun seg(base: Int): Int {
        if (factor >= 0.99f) return base
        val minSeg = when {
            base >= 48 -> 20
            base >= 28 -> 14
            base >= 16 -> 10
            else -> 6
        }
        return max(minSeg, (base * factor).toInt())
    }
}

class MeshBuilder {
    private val verts = ArrayList<Float>(4096)
    private val idx = ArrayList<Int>(8192)
    private var base = 0

    private fun v(p: Vec3, n: Vec3, u: Float, vv: Float, t: Vec3, tw: Float = 1f): Int {
        verts.add(p.x); verts.add(p.y); verts.add(p.z)
        val nn = n.normalized()
        verts.add(nn.x); verts.add(nn.y); verts.add(nn.z)
        verts.add(u); verts.add(vv)
        val tt = t.normalized()
        verts.add(tt.x); verts.add(tt.y); verts.add(tt.z); verts.add(tw)
        return base++
    }

    private fun tri(a: Int, b: Int, c: Int) { idx.add(a); idx.add(b); idx.add(c) }
    private fun quad(a: Int, b: Int, c: Int, d: Int) { tri(a, b, c); tri(a, c, d) }

    fun build(): MeshData = MeshData(verts.toFloatArray(), idx.toIntArray())

    /**
     * 回转体：profile 为 (半径, 高度) 折线（自下而上），法线由折线切向平滑求得。
     * flip=true 生成内壁（法线朝内、绕序反转），用于玻璃双壁。
     */
    fun lathe(
        profile: List<Pair<Float, Float>>, segIn: Int = 72, flip: Boolean = false,
        uvRepeatU: Float = 1f, center: Vec3 = Vec3(0f, 0f, 0f)
    ): MeshBuilder {
        val seg = MeshLod.seg(segIn)
        if (profile.size < 2) return this
        // 每个轮廓点的平滑法线（r-y 平面内）
        val normals = profile.indices.map { i ->
            val p0 = profile[max(0, i - 1)]; val p1 = profile[minOf(profile.size - 1, i + 1)]
            val dr = p1.first - p0.first; val dy = p1.second - p0.second
            val len = max(sqrt(dr * dr + dy * dy), 1e-6f)
            // 切向 (dr,dy) 的外法线为 (dy,-dr)
            (dy / len) to (-dr / len)
        }
        // v 坐标按弧长
        val arc = FloatArray(profile.size)
        for (i in 1 until profile.size) {
            val dr = profile[i].first - profile[i - 1].first
            val dy = profile[i].second - profile[i - 1].second
            arc[i] = arc[i - 1] + sqrt(dr * dr + dy * dy)
        }
        val totalArc = max(arc[arc.size - 1], 1e-6f)
        val grid = Array(profile.size) { IntArray(seg + 1) }
        for (i in profile.indices) {
            val (r, y) = profile[i]
            val (nr, ny) = normals[i]
            for (s in 0..seg) {
                val a = s.toFloat() / seg * 2f * PI.toFloat()
                val ca = cos(a); val sa = sin(a)
                val sign = if (flip) -1f else 1f
                grid[i][s] = v(
                    Vec3(center.x + r * ca, center.y + y, center.z + r * sa),
                    Vec3(sign * nr * ca, sign * ny, sign * nr * sa),
                    s.toFloat() / seg * uvRepeatU, arc[i] / totalArc,
                    Vec3(-sa, 0f, ca), if (flip) -1f else 1f
                )
            }
        }
        for (i in 0 until profile.size - 1) {
            for (s in 0 until seg) {
                val a = grid[i][s]; val b = grid[i + 1][s]
                val c = grid[i + 1][s + 1]; val d = grid[i][s + 1]
                if (flip) quad(a, d, c, b) else quad(a, b, c, d)
            }
        }
        return this
    }

    fun sphere(center: Vec3, r: Float, widthSegIn: Int = 64, heightSegIn: Int = 40): MeshBuilder {
        val widthSeg = MeshLod.seg(widthSegIn); val heightSeg = MeshLod.seg(heightSegIn)
        val grid = Array(heightSeg + 1) { IntArray(widthSeg + 1) }
        for (iy in 0..heightSeg) {
            val phi = iy.toFloat() / heightSeg * PI.toFloat() // 0..π 自上而下
            val sp = sin(phi); val cp = cos(phi)
            for (ix in 0..widthSeg) {
                val theta = ix.toFloat() / widthSeg * 2f * PI.toFloat()
                val n = Vec3(sp * cos(theta), cp, sp * sin(theta))
                grid[iy][ix] = v(
                    center + n * r, n,
                    ix.toFloat() / widthSeg, 1f - iy.toFloat() / heightSeg,
                    Vec3(-sin(theta), 0f, cos(theta))
                )
            }
        }
        for (iy in 0 until heightSeg) for (ix in 0 until widthSeg) {
            quad(grid[iy][ix], grid[iy + 1][ix], grid[iy + 1][ix + 1], grid[iy][ix + 1])
        }
        return this
    }

    /** 椭球（火焰、橡胶球、旋钮等） */
    fun ellipsoid(center: Vec3, rx: Float, ry: Float, rz: Float, widthSegIn: Int = 48, heightSegIn: Int = 32): MeshBuilder {
        val widthSeg = MeshLod.seg(widthSegIn); val heightSeg = MeshLod.seg(heightSegIn)
        val grid = Array(heightSeg + 1) { IntArray(widthSeg + 1) }
        for (iy in 0..heightSeg) {
            val phi = iy.toFloat() / heightSeg * PI.toFloat()
            val sp = sin(phi); val cp = cos(phi)
            for (ix in 0..widthSeg) {
                val theta = ix.toFloat() / widthSeg * 2f * PI.toFloat()
                val dir = Vec3(sp * cos(theta), cp, sp * sin(theta))
                val p = Vec3(center.x + dir.x * rx, center.y + dir.y * ry, center.z + dir.z * rz)
                val n = Vec3(dir.x / max(rx, 1e-4f), dir.y / max(ry, 1e-4f), dir.z / max(rz, 1e-4f))
                grid[iy][ix] = v(p, n, ix.toFloat() / widthSeg, 1f - iy.toFloat() / heightSeg,
                    Vec3(-sin(theta), 0f, cos(theta)))
            }
        }
        for (iy in 0 until heightSeg) for (ix in 0 until widthSeg) {
            quad(grid[iy][ix], grid[iy + 1][ix], grid[iy + 1][ix + 1], grid[iy][ix + 1])
        }
        return this
    }

    /** 轴对齐盒（可由模型矩阵旋转），每面独立法线/UV/切线 */
    fun box(center: Vec3, size: Vec3, uvScale: Float = 1f): MeshBuilder {
        val hx = size.x / 2; val hy = size.y / 2; val hz = size.z / 2
        // 面: 法线, 切线, 四角(逆时针自外看)
        data class Face(val n: Vec3, val t: Vec3, val corners: List<Vec3>)
        val faces = listOf(
            Face(Vec3(0f, 0f, 1f), Vec3(1f, 0f, 0f), listOf(
                Vec3(-hx, -hy, hz), Vec3(hx, -hy, hz), Vec3(hx, hy, hz), Vec3(-hx, hy, hz))),
            Face(Vec3(0f, 0f, -1f), Vec3(-1f, 0f, 0f), listOf(
                Vec3(hx, -hy, -hz), Vec3(-hx, -hy, -hz), Vec3(-hx, hy, -hz), Vec3(hx, hy, -hz))),
            Face(Vec3(1f, 0f, 0f), Vec3(0f, 0f, -1f), listOf(
                Vec3(hx, -hy, hz), Vec3(hx, -hy, -hz), Vec3(hx, hy, -hz), Vec3(hx, hy, hz))),
            Face(Vec3(-1f, 0f, 0f), Vec3(0f, 0f, 1f), listOf(
                Vec3(-hx, -hy, -hz), Vec3(-hx, -hy, hz), Vec3(-hx, hy, hz), Vec3(-hx, hy, -hz))),
            Face(Vec3(0f, 1f, 0f), Vec3(1f, 0f, 0f), listOf(
                Vec3(-hx, hy, hz), Vec3(hx, hy, hz), Vec3(hx, hy, -hz), Vec3(-hx, hy, -hz))),
            Face(Vec3(0f, -1f, 0f), Vec3(1f, 0f, 0f), listOf(
                Vec3(-hx, -hy, -hz), Vec3(hx, -hy, -hz), Vec3(hx, -hy, hz), Vec3(-hx, -hy, hz)))
        )
        val uvs = listOf(0f to 0f, 1f to 0f, 1f to 1f, 0f to 1f)
        for (f in faces) {
            val ids = f.corners.mapIndexed { i, c ->
                v(center + c, f.n, uvs[i].first * uvScale, uvs[i].second * uvScale, f.t)
            }
            quad(ids[0], ids[1], ids[2], ids[3])
        }
        return this
    }

    /**
     * 圆角盒（超椭球近似，指数越高越方）：实验台面、铁架台底座、仪器外壳。
     */
    fun roundedBox(center: Vec3, size: Vec3, exponent: Float = 5f, widthSegIn: Int = 56, heightSegIn: Int = 36): MeshBuilder {
        val widthSeg = MeshLod.seg(widthSegIn); val heightSeg = MeshLod.seg(heightSegIn)
        val a = size.x / 2; val b = size.y / 2; val c = size.z / 2
        val e = 2f / exponent
        fun spow(x: Float): Float = (if (x < 0) -1f else 1f) * abs(x).pow(e)
        val grid = Array(heightSeg + 1) { IntArray(widthSeg + 1) }
        for (iy in 0..heightSeg) {
            val phi = iy.toFloat() / heightSeg * PI.toFloat()
            val sp = sin(phi); val cp = cos(phi)
            for (ix in 0..widthSeg) {
                val theta = ix.toFloat() / widthSeg * 2f * PI.toFloat()
                val dir = Vec3(sp * cos(theta), cp, sp * sin(theta))
                val p = Vec3(center.x + a * spow(dir.x), center.y + b * spow(dir.y), center.z + c * spow(dir.z))
                // 超椭球梯度法线近似
                val n = Vec3(
                    dir.x / max(a, 1e-4f) * abs(spow(dir.x)).pow(exponent - 2f),
                    dir.y / max(b, 1e-4f) * abs(spow(dir.y)).pow(exponent - 2f),
                    dir.z / max(c, 1e-4f) * abs(spow(dir.z)).pow(exponent - 2f)
                )
                grid[iy][ix] = v(p, if (n.length < 1e-5f) dir else n,
                    ix.toFloat() / widthSeg * 2f, iy.toFloat() / heightSeg,
                    Vec3(-sin(theta), 0f, cos(theta)))
            }
        }
        for (iy in 0 until heightSeg) for (ix in 0 until widthSeg) {
            quad(grid[iy][ix], grid[iy + 1][ix], grid[iy + 1][ix + 1], grid[iy][ix + 1])
        }
        return this
    }

    /** 两点间圆柱（导管、键、支杆），可选端盖 */
    fun cylinderBetween(a: Vec3, b: Vec3, r: Float, segIn: Int = 36, caps: Boolean = true, uvRepeatU: Float = 1f): MeshBuilder {
        val seg = MeshLod.seg(segIn)
        val axis = (b - a)
        val len = max(axis.length, 1e-6f)
        val dir = axis * (1f / len)
        val ref = if (abs(dir.y) > 0.92f) Vec3(1f, 0f, 0f) else Vec3(0f, 1f, 0f)
        val u = dir.cross(ref).normalized()
        val w = dir.cross(u).normalized()
        val ringA = IntArray(seg + 1); val ringB = IntArray(seg + 1)
        for (s in 0..seg) {
            val ang = s.toFloat() / seg * 2f * PI.toFloat()
            val n = u * cos(ang) + w * sin(ang)
            ringA[s] = v(a + n * r, n, s.toFloat() / seg * uvRepeatU, 0f, dir)
            ringB[s] = v(b + n * r, n, s.toFloat() / seg * uvRepeatU, len, dir)
        }
        for (s in 0 until seg) quad(ringA[s], ringB[s], ringB[s + 1], ringA[s + 1])
        if (caps) {
            capDisc(a, dir * -1f, r, seg, u, w)
            capDisc(b, dir, r, seg, u, w)
        }
        return this
    }

    private fun capDisc(center: Vec3, normal: Vec3, r: Float, seg: Int, u: Vec3, w: Vec3) {
        val cId = v(center, normal, 0.5f, 0.5f, u)
        val ring = IntArray(seg + 1)
        for (s in 0..seg) {
            val ang = s.toFloat() / seg * 2f * PI.toFloat()
            val off = u * (r * cos(ang)) + w * (r * sin(ang))
            ring[s] = v(center + off, normal, 0.5f + 0.5f * cos(ang), 0.5f + 0.5f * sin(ang), u)
        }
        val flip = normal.dot(u.cross(w)) < 0
        for (s in 0 until seg) {
            if (flip) tri(cId, ring[s + 1], ring[s]) else tri(cId, ring[s], ring[s + 1])
        }
    }

    /** 水平圆盘（液面、秤盘、地面），法线朝上 */
    fun disc(center: Vec3, r: Float, segIn: Int = 72, flip: Boolean = false): MeshBuilder {
        val seg = MeshLod.seg(segIn)
        val n = Vec3(0f, if (flip) -1f else 1f, 0f)
        val cId = v(center, n, 0.5f, 0.5f, Vec3(1f, 0f, 0f))
        val ring = IntArray(seg + 1)
        for (s in 0..seg) {
            val a = s.toFloat() / seg * 2f * PI.toFloat()
            ring[s] = v(Vec3(center.x + r * cos(a), center.y, center.z + r * sin(a)), n,
                0.5f + 0.5f * cos(a), 0.5f + 0.5f * sin(a), Vec3(1f, 0f, 0f))
        }
        for (s in 0 until seg) {
            if (flip) tri(cId, ring[s + 1], ring[s]) else tri(cId, ring[s], ring[s + 1])
        }
        return this
    }

    /** 水平圆环面（刻度环、铁圈、瓶口卷边、弯月面边缘） */
    fun torus(center: Vec3, ringR: Float, tubeR: Float, segIn: Int = 72, tubeSegIn: Int = 18): MeshBuilder {
        val seg = MeshLod.seg(segIn); val tubeSeg = MeshLod.seg(tubeSegIn)
        val grid = Array(seg + 1) { IntArray(tubeSeg + 1) }
        for (s in 0..seg) {
            val a = s.toFloat() / seg * 2f * PI.toFloat()
            val ca = cos(a); val sa = sin(a)
            val ringCenter = Vec3(center.x + ringR * ca, center.y, center.z + ringR * sa)
            for (t in 0..tubeSeg) {
                val b = t.toFloat() / tubeSeg * 2f * PI.toFloat()
                val n = Vec3(cos(b) * ca, sin(b), cos(b) * sa)
                grid[s][t] = v(ringCenter + n * tubeR, n,
                    s.toFloat() / seg * 4f, t.toFloat() / tubeSeg, Vec3(-sa, 0f, ca))
            }
        }
        for (s in 0 until seg) for (t in 0 until tubeSeg) {
            quad(grid[s][t], grid[s][t + 1], grid[s + 1][t + 1], grid[s + 1][t])
        }
        return this
    }

    /**
     * 沿 Catmull-Rom 样条扫掠的管（导管、导线、盐桥），平行移动标架避免扭转。
     */
    fun tubePath(points: List<Vec3>, r: Float, segIn: Int = 28, samplesPerSpanIn: Int = 16, caps: Boolean = true): MeshBuilder {
        val seg = MeshLod.seg(segIn); val samplesPerSpan = MeshLod.seg(samplesPerSpanIn)
        if (points.size < 2) return this
        val pts = ArrayList<Vec3>()
        val ext = listOf(points.first()) + points + listOf(points.last())
        for (i in 1 until ext.size - 2) {
            val p0 = ext[i - 1]; val p1 = ext[i]; val p2 = ext[i + 1]; val p3 = ext[i + 2]
            for (j in 0 until samplesPerSpan) {
                val t = j.toFloat() / samplesPerSpan
                val t2 = t * t; val t3 = t2 * t
                fun cr(a: Float, b: Float, c: Float, d: Float): Float =
                    0.5f * ((2f * b) + (-a + c) * t + (2f * a - 5f * b + 4f * c - d) * t2 +
                        (-a + 3f * b - 3f * c + d) * t3)
                pts.add(Vec3(cr(p0.x, p1.x, p2.x, p3.x), cr(p0.y, p1.y, p2.y, p3.y), cr(p0.z, p1.z, p2.z, p3.z)))
            }
        }
        pts.add(points.last())
        // 平行移动标架
        var tangent = (pts[1] - pts[0]).normalized()
        var normal = if (abs(tangent.y) > 0.92f) Vec3(1f, 0f, 0f) else Vec3(0f, 1f, 0f)
        normal = (normal - tangent * normal.dot(tangent)).normalized()
        val rings = ArrayList<IntArray>()
        var arcLen = 0f
        for (i in pts.indices) {
            val newTangent = when {
                i == 0 -> (pts[1] - pts[0]).normalized()
                i == pts.size - 1 -> (pts[i] - pts[i - 1]).normalized()
                else -> (pts[i + 1] - pts[i - 1]).normalized()
            }
            // 将法线投影到新切向的垂面（平行移动近似）
            normal = (normal - newTangent * normal.dot(newTangent))
            if (normal.length < 1e-5f) {
                normal = if (abs(newTangent.y) > 0.92f) Vec3(1f, 0f, 0f) else Vec3(0f, 1f, 0f)
                normal = (normal - newTangent * normal.dot(newTangent))
            }
            normal = normal.normalized()
            tangent = newTangent
            val binormal = tangent.cross(normal).normalized()
            if (i > 0) arcLen += (pts[i] - pts[i - 1]).length
            val ring = IntArray(seg + 1)
            for (s in 0..seg) {
                val ang = s.toFloat() / seg * 2f * PI.toFloat()
                val n = normal * cos(ang) + binormal * sin(ang)
                ring[s] = v(pts[i] + n * r, n, s.toFloat() / seg, arcLen, tangent)
            }
            rings.add(ring)
        }
        for (i in 0 until rings.size - 1) {
            for (s in 0 until seg) {
                quad(rings[i][s], rings[i + 1][s], rings[i + 1][s + 1], rings[i][s + 1])
            }
        }
        if (caps) {
            sphere(pts.first(), r, 24, 16)
            sphere(pts.last(), r, 24, 16)
        }
        return this
    }

    /** 圆柱面贴片（瓶身标签），theta 为弧度范围，绕 Y 轴 */
    fun cylinderPatch(center: Vec3, r: Float, height: Float, thetaStart: Float, thetaLength: Float, segIn: Int = 36): MeshBuilder {
        val seg = MeshLod.seg(segIn)
        val bottom = IntArray(seg + 1); val top = IntArray(seg + 1)
        for (s in 0..seg) {
            val a = thetaStart + thetaLength * s / seg
            val n = Vec3(cos(a), 0f, sin(a))
            val p = Vec3(center.x + r * cos(a), center.y, center.z + r * sin(a))
            bottom[s] = v(p, n, s.toFloat() / seg, 0f, Vec3(-sin(a), 0f, cos(a)))
            top[s] = v(Vec3(p.x, p.y + height, p.z), n, s.toFloat() / seg, 1f, Vec3(-sin(a), 0f, cos(a)))
        }
        for (s in 0 until seg) quad(bottom[s], top[s], top[s + 1], bottom[s + 1])
        return this
    }

    /** 二十面体晶体颗粒（平面法线，切面闪光） */
    fun crystal(center: Vec3, r: Float, squashY: Float = 1.35f): MeshBuilder {
        val t = (1f + sqrt(5f)) / 2f
        val raw = listOf(
            Vec3(-1f, t, 0f), Vec3(1f, t, 0f), Vec3(-1f, -t, 0f), Vec3(1f, -t, 0f),
            Vec3(0f, -1f, t), Vec3(0f, 1f, t), Vec3(0f, -1f, -t), Vec3(0f, 1f, -t),
            Vec3(t, 0f, -1f), Vec3(t, 0f, 1f), Vec3(-t, 0f, -1f), Vec3(-t, 0f, 1f)
        ).map { it.normalized() }
        val faces = listOf(
            intArrayOf(0, 11, 5), intArrayOf(0, 5, 1), intArrayOf(0, 1, 7), intArrayOf(0, 7, 10),
            intArrayOf(0, 10, 11), intArrayOf(1, 5, 9), intArrayOf(5, 11, 4), intArrayOf(11, 10, 2),
            intArrayOf(10, 7, 6), intArrayOf(7, 1, 8), intArrayOf(3, 9, 4), intArrayOf(3, 4, 2),
            intArrayOf(3, 2, 6), intArrayOf(3, 6, 8), intArrayOf(3, 8, 9), intArrayOf(4, 9, 5),
            intArrayOf(2, 4, 11), intArrayOf(6, 2, 10), intArrayOf(8, 6, 7), intArrayOf(9, 8, 1)
        )
        for (f in faces) {
            val p = f.map { i ->
                val d = raw[i]
                Vec3(center.x + d.x * r, center.y + d.y * r * squashY, center.z + d.z * r)
            }
            val n = (p[1] - p[0]).cross(p[2] - p[0])
            val ids = p.map { pt ->
                v(pt, n, 0.5f + atan2(pt.z - center.z, pt.x - center.x) / (2f * PI.toFloat()),
                    0.5f + (pt.y - center.y) / (2f * r * squashY), Vec3(1f, 0f, 0f))
            }
            tri(ids[0], ids[1], ids[2])
        }
        return this
    }
}

private fun ArrayList<Float>.toFloatArray(): FloatArray {
    val out = FloatArray(size); for (i in indices) out[i] = this[i]; return out
}
private fun ArrayList<Int>.toIntArray(): IntArray {
    val out = IntArray(size); for (i in indices) out[i] = this[i]; return out
}
