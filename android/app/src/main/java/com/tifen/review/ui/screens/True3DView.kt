package com.tifen.review.ui.screens

import android.opengl.GLSurfaceView
import android.opengl.Matrix
import android.view.MotionEvent
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshots.SnapshotStateMap
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import com.tifen.review.data.DemoModel
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10
import kotlin.math.PI
import kotlin.math.acos
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

// =====================================================================
// v9.3 Lane D 真 3D（Android）：OpenGL ES 2.0 自绘，无外部库。
//
// 选型说明（Filament vs OpenGL ES 自绘）：选 OpenGL ES 自绘。理由：
// ① 零外部依赖——Filament 需引入 AAR（境外 Maven/Gradle 拉包，与“索引与文件
//    一律走 GitHub raw、不引入新的境外主机”口径冲突，且离线构建会失败）；
// ② 包体小（Filament 运行时约数 MB，GLES 是系统框架）；
// ③ 本批场景均为参数化几何体（球/柱/锥/线/弧），手写着色器 + 三角网格已够用。
// 代价（诚实说明）：无光照模型（平面着色，靠面色深浅区分前后），无 3D 钉住文字
// 标注（顶点字母与球心读数放在下方读数面板；iOS SceneKit 有 SCNText 可钉住，
// 两端有差异）；虚实线按初始视角的明暗区分，不随旋转重算。
// engine == "scenekit" 的模型走这里；旧 172 条（engine 为空）继续走 2D Canvas。
// 地理 16 个模型不在真 3D 范围内（用户 2026-12-11 修正：地理保留 2D）。
// =====================================================================

/** 纯函数：与 iOS True3D / 校验脚本同一套公式。 */
object True3DMath {
    const val PROTON_Q = 1.602e-19
    const val PROTON_M = 1.673e-27
    const val G = 9.8

    /** 质子回旋半径（cm）：r = mv/qB，v 以 ×10⁵ m/s 计。 */
    fun protonRadiusCm(v5: Double, B: Double): Double {
        if (B <= 0) return 0.0
        return 100 * PROTON_M * (v5 * 1e5) / (PROTON_Q * B)
    }

    /** 质子回旋周期（ns）：T = 2πm/qB。 */
    fun protonPeriodNs(B: Double): Double {
        if (B <= 0) return 0.0
        return 2 * PI * PROTON_M / (PROTON_Q * B) * 1e9
    }

    data class FieldTraj(val points: List<FloatArray>, val speeds: List<Double>)

    /** 复合场轨迹：洛伦兹力 + 电场力，Boris 算法数值积分（与 iOS 同算法；720 步回旋半径误差 <1%）。
     *  B 沿 +z，E 沿 +x；叠加电场后导引中心沿 E×B 方向漂移（E 沿 +x、B 沿 +z 时沿 −y）。 */
    fun fieldTrajectory(
        x0: Double, y0: Double, thetaDeg: Double, v5: Double, B: Double, E: Double,
        steps: Int = 720
    ): FieldTraj {
        val v = v5 * 1e5
        val theta = thetaDeg * PI / 180
        var px = 0.0; var py = 0.0
        var vx = v * cos(theta); var vy = v * sin(theta)
        val omega = PROTON_Q * B / PROTON_M
        val period = 2 * PI / max(omega, 1e-12)
        val dt = 2 * period / steps
        val rReal = PROTON_M * v / (PROTON_Q * B)
        val rScene = min(max(0.34 * v5 / B, 0.8), 2.5)
        val k = rScene / max(rReal, 1e-12)
        // Boris：t = tan(ω·dt/2) 沿 z，s = 2t/(1+t²)
        val t = kotlin.math.tan(omega * dt / 2)
        val s = 2 * t / (1 + t * t)
        val qmdt2 = (PROTON_Q / PROTON_M) * (dt / 2)
        val points = ArrayList<FloatArray>(steps)
        val speeds = ArrayList<Double>(steps)
        repeat(steps) {
            points += floatArrayOf((x0 + px * k).toFloat(), (y0 + py * k).toFloat(), 0f)
            speeds += hypot(vx, vy)
            val vmx = vx + qmdt2 * E; val vmy = vy
            val vpx = vmx + vmy * t; val vpy = vmy - vmx * t
            vx = vmx + vpy * s + qmdt2 * E
            vy = vmy - vpx * s
            px += vx * dt; py += vy * dt
        }
        return FieldTraj(points, speeds)
    }

    data class SphereResult(val R: Double, val rIn: Double?)

    /** 长方体：外接球 R；仅正方体有内切球。 */
    fun cuboidSphere(a: Double, b: Double, c: Double): SphereResult {
        val R = 0.5 * sqrt(a * a + b * b + c * c)
        return SphereResult(R, if (a == b && b == c) a / 2 else null)
    }

    /** 正四面体：R = a√6/4，r = a√6/12，球心在底面中心上方 h/4。 */
    data class TetraResult(val R: Double, val rIn: Double, val h: Double)
    fun tetraSphere(a: Double): TetraResult =
        TetraResult(a * sqrt(6.0) / 4, a * sqrt(6.0) / 12, a * sqrt(2.0 / 3.0))

    /** 圆柱（shape=0）/ 圆锥（shape=1）。 */
    fun cylConeSphere(shape: Double, r: Double, h: Double): SphereResult {
        if (shape < 0.5) {
            val R = sqrt(r * r + (h / 2) * (h / 2))
            return SphereResult(R, if (kotlin.math.abs(h - 2 * r) < 0.05) r else null)
        }
        val R = (r * r + h * h) / (2 * h)
        return SphereResult(R, r * h / (r + sqrt(r * r + h * h)))
    }

    /** 圆台 / 正四棱台：球心距下底 x，外接球半径，内切球半径（nil = 不存在）。 */
    data class FrustumResult(val x: Double, val Rs: Double, val rIn: Double?)
    fun frustumSphere(R: Double, r: Double, h: Double): FrustumResult {
        val x = (r * r - R * R + h * h) / (2 * h)
        val Rs = sqrt(R * R + x * x)
        val slant = sqrt((R - r) * (R - r) + h * h)
        return FrustumResult(x, Rs, if (kotlin.math.abs(slant - (R + r)) < 0.05) h / 2 else null)
    }

    /** 小球 + 光滑圆槽：共同速度、最大高度、是否冲出槽口。 */
    data class GrooveResult(val V1: Double, val hMax: Double, val leavesGroove: Boolean)
    fun grooveReadouts(v0: Double, m: Double, M: Double, Rg: Double): GrooveResult {
        val V1 = m * v0 / (m + M)
        val hMax = v0 * v0 / (2 * G) * M / (m + M)
        return GrooveResult(V1, hMax, hMax >= Rg)
    }

    /** 有丝分裂：时期 →（染色体数，染色单体数，DNA 含量）。 */
    data class MitosisResult(val chromosomes: Int, val chromatids: Int, val dna: String)
    fun mitosisReadouts(phase: Int): MitosisResult = when (phase) {
        0 -> MitosisResult(46, 92, "2C→4C")
        1 -> MitosisResult(46, 92, "4C")
        2 -> MitosisResult(46, 92, "4C")
        3 -> MitosisResult(92, 0, "4C")
        else -> MitosisResult(46, 46, "2C（每子细胞）")
    }
}

// ---------------------------------------------------------------------
// OpenGL ES 2.0 渲染器：单色着色器 + 三角网格 / 线带 + 轨道相机
// ---------------------------------------------------------------------

private data class Draw(
    val verts: FloatArray, // xyz 逐点
    val mode: Int,         // GLES20.GL_TRIANGLES / GL_LINE_STRIP
    val color: FloatArray, // rgb 0..1
    val alpha: Float,
    val model: FloatArray = identityMatrix()
)

private fun identityMatrix(): FloatArray =
    floatArrayOf(1f, 0f, 0f, 0f, 0f, 1f, 0f, 0f, 0f, 0f, 1f, 0f, 0f, 0f, 0f, 1f)

private fun translateMatrix(x: Float, y: Float, z: Float): FloatArray {
    val m = identityMatrix()
    m[12] = x; m[13] = y; m[14] = z
    return m
}

private class MeshBuilder {
    val tris = ArrayList<Float>()
    fun tri(a: FloatArray, b: FloatArray, c: FloatArray) {
        tris.addAll(a.toList()); tris.addAll(b.toList()); tris.addAll(c.toList())
    }

    fun sphere(cx: Float, cy: Float, cz: Float, r: Float, lat: Int = 14, lon: Int = 20) {
        for (i in 0 until lat) {
            val t0 = PI * i / lat; val t1 = PI * (i + 1) / lat
            for (j in 0 until lon) {
                val p0 = 2 * PI * j / lon; val p1 = 2 * PI * (j + 1) / lon
                fun pt(t: Double, p: Double) = floatArrayOf(
                    (cx + r * sin(t) * cos(p)).toFloat(),
                    (cy + r * cos(t)).toFloat(),
                    (cz + r * sin(t) * sin(p)).toFloat()
                )
                val a = pt(t0, p0); val b = pt(t0, p1); val c = pt(t1, p1); val d = pt(t1, p0)
                tri(a, b, c); tri(a, c, d)
            }
        }
    }

    fun cylinder(
        cx: Float, cy: Float, cz: Float, rTop: Float, rBottom: Float, h: Float, seg: Int = 20
    ) {
        val y0 = cy - h / 2; val y1 = cy + h / 2
        for (i in 0 until seg) {
            val a0 = 2 * PI * i / seg; val a1 = 2 * PI * (i + 1) / seg
            fun pt(r: Float, y: Float, a: Double) = floatArrayOf(
                (cx + r * cos(a)).toFloat(), y, (cz + r * sin(a)).toFloat()
            )
            val b0 = pt(rBottom, y0, a0); val b1 = pt(rBottom, y0, a1)
            val t0 = pt(rTop, y1, a0); val t1 = pt(rTop, y1, a1)
            tri(b0, b1, t1); tri(b0, t1, t0)
            // 底盖 / 顶盖
            tri(floatArrayOf(cx, y0, cz), b1, b0)
            tri(floatArrayOf(cx, y1, cz), t0, t1)
        }
    }

    fun box(cx: Float, cy: Float, cz: Float, sx: Float, sy: Float, sz: Float) {
        val x0 = cx - sx / 2; val x1 = cx + sx / 2
        val y0 = cy - sy / 2; val y1 = cy + sy / 2
        val z0 = cz - sz / 2; val z1 = cz + sz / 2
        val v = arrayOf(
            floatArrayOf(x0, y0, z0), floatArrayOf(x1, y0, z0),
            floatArrayOf(x1, y1, z0), floatArrayOf(x0, y1, z0),
            floatArrayOf(x0, y0, z1), floatArrayOf(x1, y0, z1),
            floatArrayOf(x1, y1, z1), floatArrayOf(x0, y1, z1)
        )
        val faces = arrayOf(
            intArrayOf(0, 1, 2, 0, 2, 3), intArrayOf(4, 6, 5, 4, 7, 6),
            intArrayOf(0, 4, 5, 0, 5, 1), intArrayOf(2, 6, 7, 2, 7, 3),
            intArrayOf(0, 3, 7, 0, 7, 4), intArrayOf(1, 5, 6, 1, 6, 2)
        )
        for (f in faces) for (k in 0 until 6 step 3) tri(v[f[k]], v[f[k + 1]], v[f[k + 2]])
    }

    /** 两点之间的细圆柱（棱 / 纺锤丝）。 */
    fun rod(a: FloatArray, b: FloatArray, r: Float) {
        val dx = b[0] - a[0]; val dy = b[1] - a[1]; val dz = b[2] - a[2]
        val len = sqrt(dx * dx + dy * dy + dz * dz)
        if (len < 1e-6f) return
        // 在局部空间沿 Y 建圆柱，再用模型矩阵搬过去——由调用方把 rod 的 Draw.model 设好；
        // 这里直接生成世界坐标近似：用 6 边形棱柱沿方向拉伸（简化，不用旋转矩阵）。
        val mx = (a[0] + b[0]) / 2; val my = (a[1] + b[1]) / 2; val mz = (a[2] + b[2]) / 2
        // 取一个与方向垂直的单位向量
        var ux = 0f; var uy = 0f; var uz = 1f
        val dot = dz / len
        if (kotlin.math.abs(dot) > 0.9f) { ux = 1f; uy = 0f; uz = 0f }
        // u × d 得到第二垂直向量
        val vx = uy * dz - uz * dy; val vy = uz * dx - ux * dz; val vz = ux * dy - uy * dx
        val vlen = sqrt(vx * vx + vy * vy + vz * vz)
        val vxn = vx / vlen; val vyn = vy / vlen; val vzn = vz / vlen
        val ulen = sqrt(ux * ux + uy * uy + uz * uz)
        val uxn = ux / ulen; val uyn = uy / ulen; val uzn = uz / ulen
        val seg = 6
        for (i in 0 until seg) {
            val a0 = 2 * PI * i / seg; val a1 = 2 * PI * (i + 1) / seg
            fun ring(t: Double, s: Float): FloatArray {
                val ox = (cos(t) * uxn + sin(t) * vxn) * r
                val oy = (cos(t) * uyn + sin(t) * vyn) * r
                val oz = (cos(t) * uzn + sin(t) * vzn) * r
                return floatArrayOf(mx + dx / 2 * s + ox, my + dy / 2 * s + oy, mz + dz / 2 * s + oz)
            }
            tri(ring(a0, -1f), ring(a1, -1f), ring(a1, 1f))
            tri(ring(a0, -1f), ring(a1, 1f), ring(a0, 1f))
        }
    }
}

private class True3DRenderer : GLSurfaceView.Renderer {
    var model: DemoModel? = null
    var params: Map<String, Double> = emptyMap()
    var progress: Float = 0.5f
    var playing: Boolean = false
    var azimuth: Float = 0.6f
    var elevation: Float = 0.35f
    var distance: Float = 11f

    private var program = 0
    private var uMvp = 0
    private var uColor = 0
    private var aPos = 0
    private var playT = 0f
    private var lastTime = System.nanoTime()
    private val proj = FloatArray(16)
    private val view = FloatArray(16)

    private fun p(k: String, def: Double): Double = params[k] ?: def

    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        val vs = """
            attribute vec3 aPos; uniform mat4 uMVP;
            void main(){ gl_Position = uMVP * vec4(aPos, 1.0); }
        """.trimIndent()
        val fs = """
            precision mediump float; uniform vec4 uColor;
            void main(){ gl_FragColor = uColor; }
        """.trimIndent()
        fun shader(type: Int, src: String): Int {
            val s = android.opengl.GLES20.glCreateShader(type)
            android.opengl.GLES20.glShaderSource(s, src)
            android.opengl.GLES20.glCompileShader(s)
            return s
        }
        program = android.opengl.GLES20.glCreateProgram()
        android.opengl.GLES20.glAttachShader(program, shader(android.opengl.GLES20.GL_VERTEX_SHADER, vs))
        android.opengl.GLES20.glAttachShader(program, shader(android.opengl.GLES20.GL_FRAGMENT_SHADER, fs))
        android.opengl.GLES20.glLinkProgram(program)
        uMvp = android.opengl.GLES20.glGetUniformLocation(program, "uMVP")
        uColor = android.opengl.GLES20.glGetUniformLocation(program, "uColor")
        aPos = android.opengl.GLES20.glGetAttribLocation(program, "aPos")
        android.opengl.GLES20.glClearColor(0.06f, 0.11f, 0.14f, 1f) // 演示空间舞台色 #101c24
        android.opengl.GLES20.glEnable(android.opengl.GLES20.GL_DEPTH_TEST)
        android.opengl.GLES20.glEnable(android.opengl.GLES20.GL_BLEND)
        android.opengl.GLES20.glBlendFunc(
            android.opengl.GLES20.GL_SRC_ALPHA, android.opengl.GLES20.GL_ONE_MINUS_SRC_ALPHA
        )
    }

    override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
        android.opengl.GLES20.glViewport(0, 0, width, height)
        val ratio = width.toFloat() / max(height, 1)
        Matrix.perspectiveM(proj, 0, 42f, ratio, 0.1f, 100f)
    }

    override fun onDrawFrame(gl: GL10?) {
        val now = System.nanoTime()
        val dt = ((now - lastTime) / 1e9).toFloat().coerceIn(0f, 0.1f)
        lastTime = now
        if (playing) { playT = (playT + dt * 0.12f) % 1f }
        val effProgress = if (playing) playT else progress
        android.opengl.GLES20.glClear(
            android.opengl.GLES20.GL_COLOR_BUFFER_BIT or android.opengl.GLES20.GL_DEPTH_BUFFER_BIT
        )
        val m = model ?: return
        val eye = floatArrayOf(
            (distance * cos(elevation) * sin(azimuth)),
            (distance * sin(elevation) + 0.7f),
            (distance * cos(elevation) * cos(azimuth))
        )
        Matrix.setLookAtM(view, 0, eye[0], eye[1], eye[2], 0f, 0.7f, 0f, 0f, 1f, 0f)
        val draws = buildScene(m, effProgress)
        android.opengl.GLES20.glUseProgram(program)
        // 先画不透明，再画半透明
        for (pass in listOf(false, true)) {
            for (d in draws) {
                if ((d.alpha < 1f) != pass) continue
                val mvp = FloatArray(16)
                Matrix.multiplyMM(mvp, 0, proj, 0, view, 0)
                val tmp = FloatArray(16)
                Matrix.multiplyMM(tmp, 0, mvp, 0, d.model, 0)
                android.opengl.GLES20.glUniformMatrix4fv(uMvp, 1, false, tmp, 0)
                android.opengl.GLES20.glUniform4f(
                    uColor, d.color[0], d.color[1], d.color[2], d.alpha
                )
                val buf: FloatBuffer = ByteBuffer.allocateDirect(d.verts.size * 4)
                    .order(ByteOrder.nativeOrder()).asFloatBuffer()
                buf.put(d.verts).position(0)
                android.opengl.GLES20.glEnableVertexAttribArray(aPos)
                android.opengl.GLES20.glVertexAttribPointer(aPos, 3, android.opengl.GLES20.GL_FLOAT, false, 0, buf)
                android.opengl.GLES20.glDrawArrays(d.mode, 0, d.verts.size / 3)
                android.opengl.GLES20.glDisableVertexAttribArray(aPos)
            }
        }
    }

    // ---- 场景搭建（与 iOS True3DViews 同一参数口径） ----

    private fun triDraw(verts: FloatArray, color: FloatArray, alpha: Float = 1f) =
        Draw(verts, android.opengl.GLES20.GL_TRIANGLES, color, alpha)

    private fun lineDraw(pts: List<FloatArray>, color: FloatArray): Draw {
        val flat = FloatArray(pts.size * 3)
        pts.forEachIndexed { i, p -> flat[i * 3] = p[0]; flat[i * 3 + 1] = p[1]; flat[i * 3 + 2] = p[2] }
        return Draw(flat, android.opengl.GLES20.GL_LINE_STRIP, color, 1f)
    }

    private fun sphereDraw(c: FloatArray, r: Float, color: FloatArray, alpha: Float = 1f): Draw {
        val b = MeshBuilder(); b.sphere(c[0], c[1], c[2], r)
        return triDraw(b.tris.toFloatArray(), color, alpha)
    }

    private fun buildScene(m: DemoModel, effProgress: Float): List<Draw> {
        return when (m.data.scene) {
            "field3d" -> buildField(effProgress)
            "sphere3d" -> buildSphere(m)
            "reaction3d" -> buildReaction(m, effProgress)
            "mitosis3d" -> buildMitosis(m, effProgress)
            "groove3d" -> buildGroove(m, effProgress)
            else -> emptyList()
        }
    }

    private fun buildField(effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val gray = floatArrayOf(0.8f, 0.8f, 0.8f)
        out += lineDraw(listOf(floatArrayOf(-4f, 0f, 0f), floatArrayOf(4f, 0f, 0f)), gray)
        out += lineDraw(listOf(floatArrayOf(0f, -4f, 0f), floatArrayOf(0f, 4f, 0f)), gray)
        // B 沿 +z（蓝色箭头阵列）
        val blue = floatArrayOf(0.41f, 0.78f, 0.84f)
        for (i in -2..2) {
            out += lineDraw(
                listOf(floatArrayOf(i.toFloat(), -2.5f, -1.5f), floatArrayOf(i.toFloat(), -2.5f, 0.5f)),
                blue
            )
        }
        val E = p("E", 0.0)
        if (kotlin.math.abs(E) > 1) {
            val dir = if (E > 0) 1f else -1f
            out += lineDraw(
                listOf(floatArrayOf(-3f * dir, 2.5f, 0f), floatArrayOf(-1f * dir, 2.5f, 0f)),
                floatArrayOf(1f, 0.3f, 0.3f)
            )
        }
        val traj = True3DMath.fieldTrajectory(
            p("x0", 0.0), p("y0", 0.0), p("theta", 90.0), p("v", 4.0), p("B", 0.6), E
        )
        out += lineDraw(traj.points, floatArrayOf(1f, 0.79f, 0.24f))
        val idx = (effProgress * (traj.points.size - 1)).toInt().coerceIn(0, traj.points.size - 1)
        out += sphereDraw(traj.points[idx], 0.14f, floatArrayOf(1f, 0.36f, 0.36f))
        out += sphereDraw(
            floatArrayOf(p("x0", 0.0).toFloat(), p("y0", 0.0).toFloat(), 0f),
            0.09f, floatArrayOf(1f, 1f, 1f)
        )
        return out
    }

    private fun buildSphere(m: DemoModel): List<Draw> {
        val out = ArrayList<Draw>()
        val solid = floatArrayOf(0.11f, 0.60f, 0.67f)
        val glass = floatArrayOf(0.62f, 0.84f, 0.91f)
        val orange = floatArrayOf(1f, 0.55f, 0.2f)
        var R = 0.0; var rIn: Double? = null
        var center = floatArrayOf(0f, 0f, 0f); var k = 0.9f
        when (m.data.shape) {
            "cuboid" -> {
                val a = p("a", 3.0); val b = p("b", 2.0); val c = p("c", 4.0)
                val mb = MeshBuilder()
                mb.box(0f, (c * 0.9f / 2).toFloat(), 0f, (a * 0.9).toFloat(), (c * 0.9).toFloat(), (b * 0.9).toFloat())
                out += triDraw(mb.tris.toFloatArray(), solid, 0.85f)
                center = floatArrayOf(0f, (c * 0.9f / 2).toFloat(), 0f)
                val s = True3DMath.cuboidSphere(a, b, c); R = s.R; rIn = s.rIn
            }
            "tetra" -> {
                val a = p("a", 2.0)
                val t = True3DMath.tetraSphere(a)
                val scale = 1.1f
                val rb = (a / sqrt(3.0) * scale).toFloat()
                val h = (t.h * scale).toFloat()
                val A = floatArrayOf(0f, h, 0f)
                val B = floatArrayOf(rb, 0f, 0f)
                val C = floatArrayOf(-rb / 2, 0f, (rb * sqrt(3.0) / 2).toFloat())
                val D = floatArrayOf(-rb / 2, 0f, (-rb * sqrt(3.0) / 2).toFloat())
                val mb = MeshBuilder()
                mb.tri(A, B, C); mb.tri(A, C, D); mb.tri(A, D, B); mb.tri(B, D, C)
                out += triDraw(mb.tris.toFloatArray(), solid, 0.85f)
                center = floatArrayOf(0f, (t.h / 4 * scale).toFloat(), 0f)
                R = t.R; rIn = t.rIn; k = 1.1f
            }
            "cylcone" -> {
                val shape = p("shape", 0.0); val r = p("r", 1.0); val h = p("h", 3.0)
                val mb = MeshBuilder()
                if (shape < 0.5) {
                    mb.cylinder(0f, (h * 0.9f / 2).toFloat(), 0f, (r * 0.9).toFloat(), (r * 0.9).toFloat(), (h * 0.9).toFloat())
                    center = floatArrayOf(0f, (h * 0.9f / 2).toFloat(), 0f)
                } else {
                    mb.cylinder(0f, (h * 0.9f / 2).toFloat(), 0f, 0f, (r * 0.9).toFloat(), (h * 0.9).toFloat())
                    val Rs = True3DMath.cylConeSphere(1.0, r, h).R
                    center = floatArrayOf(0f, ((h - Rs) * 0.9).toFloat(), 0f)
                }
                out += triDraw(mb.tris.toFloatArray(), solid, 0.85f)
                val s = True3DMath.cylConeSphere(shape, r, h); R = s.R; rIn = s.rIn
            }
            else -> { // frustum
                val shape = p("shape", 0.0); val Rb = p("R", 2.0); val rt = p("r", 1.0); val h = p("h", 3.0)
                val f = True3DMath.frustumSphere(Rb, rt, h)
                if (shape < 0.5) {
                    val mb = MeshBuilder()
                    mb.cylinder(0f, (h * 0.9f / 2).toFloat(), 0f, (rt * 0.9).toFloat(), (Rb * 0.9).toFloat(), (h * 0.9).toFloat())
                    out += triDraw(mb.tris.toFloatArray(), solid, 0.85f)
                } else {
                    // 正四棱台：画上下底框 + 侧棱（线）
                    val aBot = (Rb * sqrt(2.0) * 0.9).toFloat(); val aTop = (rt * sqrt(2.0) * 0.9).toFloat()
                    val hb = aBot / 2; val ht = aTop / 2; val y1 = (h * 0.9).toFloat()
                    val white = floatArrayOf(1f, 1f, 1f)
                    val bot = listOf(
                        floatArrayOf(-hb, 0f, -hb), floatArrayOf(hb, 0f, -hb),
                        floatArrayOf(hb, 0f, hb), floatArrayOf(-hb, 0f, hb), floatArrayOf(-hb, 0f, -hb)
                    )
                    val top = listOf(
                        floatArrayOf(-ht, y1, -ht), floatArrayOf(ht, y1, -ht),
                        floatArrayOf(ht, y1, ht), floatArrayOf(-ht, y1, ht), floatArrayOf(-ht, y1, -ht)
                    )
                    out += lineDraw(bot, white); out += lineDraw(top, white)
                    for (i in 0 until 4) {
                        out += lineDraw(listOf(bot[i], top[i]), white)
                    }
                }
                center = floatArrayOf(0f, (f.x * 0.9).toFloat(), 0f)
                R = f.Rs; rIn = f.rIn
            }
        }
        out += sphereDraw(center, (R * k).toFloat(), glass, 0.22f)
        out += sphereDraw(center, 0.06f, floatArrayOf(1f, 1f, 1f))
        if (rIn != null) out += sphereDraw(center, (rIn!! * k).toFloat(), orange, 0.35f)
        return out
    }

    private fun buildReaction(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val liquidColor = when (m.id) {
            "chem-rxn-haber-3d" -> floatArrayOf(0.2f, 0.55f, 0.85f)
            "chem-rxn-sulfuric-3d" -> floatArrayOf(0.85f, 0.6f, 0.15f)
            "chem-rxn-chloralkali-3d" -> floatArrayOf(0.15f, 0.75f, 0.55f)
            "chem-rxn-iron-3d" -> floatArrayOf(0.85f, 0.3f, 0.15f)
            "chem-rxn-ammonia-3d" -> floatArrayOf(0.6f, 0.75f, 0.9f)
            else -> floatArrayOf(0.5f, 0.7f, 0.95f)
        }
        val mb = MeshBuilder()
        mb.cylinder(0f, 1.5f, 0f, 1.1f, 1.1f, 3.0f)
        out += triDraw(mb.tris.toFloatArray(), floatArrayOf(1f, 1f, 1f), 0.14f)
        val liquidH = 0.6f + 1.6f * effProgress
        val ml = MeshBuilder()
        ml.cylinder(0f, liquidH / 2, 0f, 1.0f, 1.0f, liquidH)
        out += triDraw(ml.tris.toFloatArray(), liquidColor, 0.8f)
        val bubbleCount = (effProgress * 12).toInt()
        for (i in 0 until bubbleCount) {
            val ang = i * 2.4
            val y = min(0.4 + i * 0.18, liquidH - 0.15)
            out += sphereDraw(
                floatArrayOf((0.7 * cos(ang)).toFloat(), y.toFloat(), (0.7 * sin(ang)).toFloat()),
                0.07f, floatArrayOf(1f, 1f, 1f), 0.75f
            )
        }
        return out
    }

    private fun buildMitosis(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val phase = p("phase", 2.0).toInt()
        out += sphereDraw(floatArrayOf(0f, 0f, 0f), 2.2f, floatArrayOf(0.4f, 0.7f, 0.9f), 0.10f)
        out += sphereDraw(floatArrayOf(-1.9f, 0f, 0f), 0.12f, floatArrayOf(1f, 0.85f, 0.2f))
        out += sphereDraw(floatArrayOf(1.9f, 0f, 0f), 0.12f, floatArrayOf(1f, 0.85f, 0.2f))
        val chromColor = if (phase == 3) floatArrayOf(1f, 0.45f, 0.35f)
        else floatArrayOf(0.75f, 0.45f, 0.95f)
        for (i in 0 until 6) {
            val ang = i.toDouble() / 6 * 2 * PI
            val pos: FloatArray = when (phase) {
                0 -> floatArrayOf((0.9 * cos(ang)).toFloat(), (0.7 * sin(ang * 1.7)).toFloat(), (0.5 * sin(ang)).toFloat())
                1 -> floatArrayOf((1.2 * cos(ang)).toFloat(), (1.0 * sin(ang)).toFloat(), (0.6 * sin(ang * 2)).toFloat())
                2 -> floatArrayOf(0f, (1.1 * sin(ang)).toFloat(), (1.1 * cos(ang)).toFloat())
                3 -> {
                    val side = if (i % 2 == 0) -1f else 1f
                    floatArrayOf(side * (0.3f + 1.2f * effProgress), (1.0 * sin(ang)).toFloat(), (1.0 * cos(ang)).toFloat())
                }
                else -> {
                    val side = if (i % 2 == 0) -1f else 1f
                    floatArrayOf(side * 1.5f, (0.5 * sin(ang)).toFloat(), (0.5 * cos(ang)).toFloat())
                }
            }
            // X 形染色体：两根交叉细杆
            val mb = MeshBuilder()
            mb.rod(floatArrayOf(pos[0] - 0.16f, pos[1] - 0.16f, pos[2]), floatArrayOf(pos[0] + 0.16f, pos[1] + 0.16f, pos[2]), 0.045f)
            mb.rod(floatArrayOf(pos[0] - 0.16f, pos[1] + 0.16f, pos[2]), floatArrayOf(pos[0] + 0.16f, pos[1] - 0.16f, pos[2]), 0.045f)
            out += triDraw(mb.tris.toFloatArray(), chromColor)
            if (phase >= 1) {
                out += lineDraw(listOf(floatArrayOf(-1.9f, 0f, 0f), pos), floatArrayOf(0.8f, 0.8f, 0.8f))
                out += lineDraw(listOf(floatArrayOf(1.9f, 0f, 0f), pos), floatArrayOf(0.8f, 0.8f, 0.8f))
            }
        }
        return out
    }

    private fun buildGroove(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val v0 = p("v0", 5.0); val mm = p("m", 1.0); val M = p("M", 2.0); val Rg = p("Rg", 1.0)
        val ro = True3DMath.grooveReadouts(v0, mm, M, Rg)
        val s = 1.2f
        val gb = MeshBuilder()
        gb.box(0f, -0.06f, 0f, 7f, 0.12f, 2.4f)
        out += triDraw(gb.tris.toFloatArray(), floatArrayOf(0.14f, 0.18f, 0.21f))
        val recoil = (-0.4 * (mm / (mm + M)) * sin(PI * effProgress)).toFloat()
        // 四分之一圆弧轨道（小球串）
        for (i in 0..24) {
            val a = i.toDouble() / 24 * PI / 2
            out += sphereDraw(
                floatArrayOf(
                    recoil + (Rg * s * sin(a)).toFloat(),
                    (Rg * s * (1 - cos(a))).toFloat() + 0.06f, 0f
                ),
                0.06f, floatArrayOf(0.11f, 0.60f, 0.67f)
            )
        }
        val thetaMax = if (ro.leavesGroove) PI / 2
        else acos(max(-1.0, min(1.0, 1 - ro.hMax / Rg)))
        val theta = thetaMax * sin(PI * effProgress)
        val bx = recoil + (Rg * s * sin(theta)).toFloat()
        val by = (Rg * s * (1 - cos(theta))).toFloat() + 0.22f
        out += sphereDraw(floatArrayOf(bx, by, 0f), 0.22f, floatArrayOf(1f, 0.36f, 0.36f))
        return out
    }
}

// ---------------------------------------------------------------------
// Compose 入口：GL 视图 + 实时读数 + 复合场数值输入
// ---------------------------------------------------------------------

@Composable
fun True3DView(
    model: DemoModel,
    params: SnapshotStateMap<String, Double>,
    progress: Float,
    playing: Boolean
) {
    var rendererRef by remember { mutableStateOf<True3DRenderer?>(null) }
    AndroidView(
        factory = { ctx ->
            GLSurfaceView(ctx).apply {
                setEGLContextClientVersion(2)
                val renderer = True3DRenderer()
                setRenderer(renderer)
                renderMode = GLSurfaceView.RENDERMODE_CONTINUOUSLY
                rendererRef = renderer
                var lastX = 0f; var lastY = 0f
                var lastDist = 0f
                setOnTouchListener { _, ev ->
                    when (ev.actionMasked) {
                        MotionEvent.ACTION_DOWN -> { lastX = ev.x; lastY = ev.y }
                        MotionEvent.ACTION_MOVE -> {
                            if (ev.pointerCount == 1) {
                                renderer.azimuth -= (ev.x - lastX) * 0.01f
                                renderer.elevation =
                                    (renderer.elevation + (ev.y - lastY) * 0.008f)
                                        .coerceIn(-0.2f, 1.4f)
                                lastX = ev.x; lastY = ev.y
                            } else if (ev.pointerCount == 2) {
                                val dx = ev.getX(0) - ev.getX(1)
                                val dy = ev.getY(0) - ev.getY(1)
                                val d = kotlin.math.sqrt(dx * dx + dy * dy)
                                if (lastDist > 0f) {
                                    renderer.distance =
                                        (renderer.distance * lastDist / d).coerceIn(5f, 20f)
                                }
                                lastDist = d
                            }
                        }
                        MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> { lastDist = 0f }
                    }
                    true
                }
            }
        },
        update = { _ ->
            rendererRef?.let {
                it.model = model
                it.params = params.toMap()
                it.progress = progress
                it.playing = playing
            }
        },
        modifier = Modifier.fillMaxWidth().height(320.dp)
    )
    Text(
        "真 3D（OpenGL ES 自绘）· 单指拖动旋转，双指缩放",
        style = MaterialTheme.typography.bodySmall
    )
    True3DReadout(model = model, params = params.toMap(), progress = progress)
    if (model.data.scene == "field3d") {
        Text("数值输入（与上方滑杆同步）", style = MaterialTheme.typography.titleSmall)
        val keys = listOf(
            "x0" to "入射点 x₀", "y0" to "入射点 y₀", "theta" to "方向角 θ°",
            "v" to "速率 v（×10⁵ m/s）", "B" to "磁感应强度 B（T）", "E" to "电场 E（V/m）"
        )
        LazyVerticalGrid(
            columns = GridCells.Fixed(2),
            modifier = Modifier.fillMaxWidth().height(220.dp)
        ) {
            items(keys) { (key, label) ->
                var text by remember(key) {
                    mutableStateOf(params[key]?.let { formatTrue3DNum(it) } ?: "")
                }
                Column(Modifier.padding(4.dp)) {
                    Text(label, style = MaterialTheme.typography.bodySmall)
                    OutlinedTextField(
                        value = text,
                        onValueChange = { new ->
                            text = new
                            new.toDoubleOrNull()?.let { params[key] = it }
                        },
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )
                }
            }
        }
    }
    if (model.data.scene == "sphere3d") {
        Text(
            "顶点字母与球心读数见下方实时读数（Android GL 层无 3D 钉住文字，见报告两端差异）。",
            style = MaterialTheme.typography.bodySmall
        )
    }
}

private fun formatTrue3DNum(v: Double): String =
    if (v == v.toLong().toDouble()) v.toLong().toString() else "%.2f".format(v)

@Composable
private fun True3DReadout(model: DemoModel, params: Map<String, Double>, progress: Float) {
    fun p(k: String, def: Double): Double = params[k] ?: def
    val lines: List<String> = when (model.data.scene) {
        "field3d" -> {
            val v5 = p("v", 4.0); val B = p("B", 0.6); val E = p("E", 0.0)
            val traj = True3DMath.fieldTrajectory(p("x0", 0.0), p("y0", 0.0), p("theta", 90.0), v5, B, E)
            val idx = (progress * (traj.points.size - 1)).toInt().coerceIn(0, traj.points.size - 1)
            val pos = traj.points[idx]; val spd = traj.speeds[idx]
            listOf(
                "回旋半径 r = ${"%.2f".format(True3DMath.protonRadiusCm(v5, B))} cm",
                "回旋周期 T = ${"%.0f".format(True3DMath.protonPeriodNs(B))} ns",
                "当前位置 (x, y) = (${"%.2f".format(pos[0])}, ${"%.2f".format(pos[1])})",
                "瞬时速率 v = ${"%.2f".format(spd / 1e5)} ×10⁵ m/s　电场 E = ${"%.0f".format(E)} V/m"
            )
        }
        "sphere3d" -> when (model.data.shape) {
            "cuboid" -> {
                val s = True3DMath.cuboidSphere(p("a", 3.0), p("b", 2.0), p("c", 4.0))
                listOf(
                    "外接球 R = ${"%.2f".format(s.R)}（球心：体对角线中点）",
                    s.rIn?.let { "内切球 r = ${"%.2f".format(it)}" } ?: "内切球：无（仅正方体有内切球）"
                )
            }
            "tetra" -> {
                val t = True3DMath.tetraSphere(p("a", 2.0))
                listOf(
                    "外接球 R = ${"%.2f".format(t.R)}　内切球 r = ${"%.2f".format(t.rIn)}",
                    "R : r = 3 : 1　球心在底面中心上方 h/4 = ${"%.2f".format(t.h / 4)} 处"
                )
            }
            "cylcone" -> {
                val s = True3DMath.cylConeSphere(p("shape", 0.0), p("r", 1.0), p("h", 3.0))
                listOf(
                    "外接球 R = ${"%.2f".format(s.R)}",
                    s.rIn?.let { "内切球 r = ${"%.2f".format(it)}" } ?: "内切球：无（圆柱须 h = 2r）"
                )
            }
            else -> {
                val f = True3DMath.frustumSphere(p("R", 2.0), p("r", 1.0), p("h", 3.0))
                listOf(
                    "外接球 R = ${"%.2f".format(f.Rs)}　球心距下底 x = ${"%.2f".format(f.x)}",
                    f.rIn?.let { "内切球 r = ${"%.2f".format(it)}（母线 l = R+r 时存在）" }
                        ?: "内切球：无（须母线 l = R+r）"
                )
            }
        }
        "groove3d" -> {
            val ro = True3DMath.grooveReadouts(p("v0", 5.0), p("m", 1.0), p("M", 2.0), p("Rg", 1.0))
            listOf(
                "共同速度 V₁ = ${"%.2f".format(ro.V1)} m/s　系统动量 p = ${"%.2f".format(p("m", 1.0) * p("v0", 5.0))} kg·m/s",
                "最大高度 h_max = ${"%.2f".format(ro.hMax)} m（槽半径 ${"%.2f".format(p("Rg", 1.0))} m）" +
                    if (ro.leavesGroove) "　⚠ 小球冲出槽口" else ""
            )
        }
        "mitosis3d" -> {
            val m = True3DMath.mitosisReadouts(p("phase", 2.0).toInt())
            listOf(
                "染色体 ${m.chromosomes} 条　染色单体 ${m.chromatids} 条　DNA ${m.dna}",
                "时期：第 ${p("phase", 2.0).toInt() + 1} 期 / 共 5 期"
            )
        }
        else -> if (model.params.isEmpty()) emptyList() else listOf(
            "当前：" + model.params.joinToString("　") { "${it.label}：${formatTrue3DNum(p(it.k, it.def))}" }
        )
    }
    Column {
        lines.forEach { Text(it, style = MaterialTheme.typography.bodyMedium) }
    }
    Spacer(Modifier.height(4.dp))
}
