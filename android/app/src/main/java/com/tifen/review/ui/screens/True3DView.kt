package com.tifen.review.ui.screens

import android.opengl.GLSurfaceView
import android.opengl.Matrix
import android.view.MotionEvent
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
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

    /** 小球 + 光滑圆槽：共同速度、最大高度、是否冲出槽口（解析锚点）。 */
    data class GrooveResult(val V1: Double, val hMax: Double, val leavesGroove: Boolean)
    fun grooveReadouts(v0: Double, m: Double, M: Double, Rg: Double): GrooveResult {
        val V1 = m * v0 / (m + M)
        val hMax = v0 * v0 / (2 * G) * M / (m + M)
        return GrooveResult(V1, hMax, hMax >= Rg)
    }

    // ---- 圆槽真实约束动力学（v94-groove；与校验脚本 groove-verify.py、iOS True3D 同一套算法）----
    // 几何（地面系，米）：弧半径 R，弧底 B 地面坐标 S，圆心 C=(S, R)；
    // 球在弧上用角 phi（0 弧底，90° 弧口，弧口切线竖直）：
    //   球心 x = S + R·sin(phi)，y = R·(1−cos(phi))。
    // 水平动量守恒：V = (m·v0 − m·R·cos(phi)·phidot)/(m+M)。
    // 弧面约束拉格朗日方程：
    //   phiddot = [ −(m/(m+M))·sin(phi)·cos(phi)·phidot² − (g/R)·sin(phi) ]
    //             / [ 1 − (m/(m+M))·cos²(phi) ]。
    // RK4（dt=0.0005 s）积弧面段；离口后抛体用解析解（飞行时长 T=2·vy/g，
    // 落回点恰好在弧口）；最高点定格 0.4 s、末段 0.9 s。
    // 质点模型：球心在半径 R 的弧上；渲染时球心沿同一 phi 向圆心偏置球半径
    // rb=0.12 m（水平段渲染 y=rb），使球面贴合轨道，锚点数值不受影响。
    const val GROOVE_DT = 0.0005
    const val GROOVE_BALL_R = 0.12
    const val GROOVE_X0 = -2.2

    /** phase: 0 接近 / 1 弧面 / 2 最高点定格 / 3 空中 / 4 分离后；phi 在弧外为 -1。 */
    data class GrooveSample(
        val t: Double, val bx: Double, val by: Double, val vx: Double, val vy: Double,
        val s: Double, val V: Double, val phi: Double, val phase: Int
    )

    data class GrooveTimeline(
        val samples: List<GrooveSample>, val duration: Double, val hasExit: Boolean,
        val stageStarts: DoubleArray, // 8 个边界（秒）：7 阶段 + 终点
        val v1: Double, val hMax: Double, val vyExit: Double, val apexY: Double,
        val vxFinal: Double, val vFinal: Double,
        val tContact: Double, val tTurn: Double?, val tExit: Double?,
        val tApex: Double?, val tReentry: Double?, val tSep: Double
    ) {
        /** 线性插值取任意时刻的状态（progress 驱动渲染与读数）。 */
        fun stateAt(time: Double): GrooveSample {
            if (samples.isEmpty()) return GrooveSample(0.0, GROOVE_X0, 0.0, 0.0, 0.0, 0.0, 0.0, -1.0, 0)
            val t = time.coerceIn(0.0, duration)
            var lo = 0; var hi = samples.size - 1
            while (lo < hi) {
                val mid = (lo + hi + 1) / 2
                if (samples[mid].t <= t) lo = mid else hi = mid - 1
            }
            val a = samples[lo]
            if (lo + 1 >= samples.size) return a
            val b = samples[lo + 1]
            val span = b.t - a.t
            if (span <= 1e-12) return a
            val f = (t - a.t) / span
            fun lerp(x: Double, y: Double) = x + (y - x) * f
            return GrooveSample(
                t, lerp(a.bx, b.bx), lerp(a.by, b.by), lerp(a.vx, b.vx), lerp(a.vy, b.vy),
                lerp(a.s, b.s), lerp(a.V, b.V),
                if (a.phi >= 0 && b.phi >= 0) lerp(a.phi, b.phi) else a.phi, a.phase
            )
        }

        /** 当前阶段下标 0...6（阶段名见 JSON data.phases）。 */
        fun stageIndex(time: Double): Int {
            val t = time.coerceIn(0.0, duration)
            for (i in 0 until 7) if (t < stageStarts[i + 1]) return i
            return 6
        }
    }

    private var grooveCacheKey = ""
    private var grooveCache: GrooveTimeline? = null

    /** 弧面约束角加速度（与 groove-verify.py 的 phiddot 逐行对应）。 */
    fun groovePhiDotDot(phi: Double, phidot: Double, m: Double, M: Double, R: Double): Double {
        val mu = m / (m + M)
        val num = -mu * sin(phi) * cos(phi) * phidot * phidot - (G / R) * sin(phi)
        val den = 1 - mu * cos(phi) * cos(phi)
        return num / den
    }

    /** 动量守恒给出的滑块速度。 */
    fun grooveV(phi: Double, phidot: Double, v0: Double, m: Double, M: Double, R: Double): Double =
        (m * v0 - m * R * cos(phi) * phidot) / (m + M)

    /** 全过程时间线（参数变化时重算；同一参数缓存一次）。 */
    fun grooveSimulate(v0: Double, m: Double, M: Double, Rg: Double): GrooveTimeline {
        val key = "$v0/$m/$M/$Rg"
        if (key == grooveCacheKey) grooveCache?.let { return it }
        val R = Rg
        val dt = GROOVE_DT
        val ro = grooveReadouts(v0, m, M, Rg)
        val samples = ArrayList<GrooveSample>()
        var t = 0.0
        // ---- 阶段 A：水平接近 ----
        var bx = GROOVE_X0; var by = 0.0
        var S = 0.0
        while (bx < S) {
            samples.add(GrooveSample(t, bx, by, v0, 0.0, S, 0.0, -1.0, 0))
            bx += v0 * dt
            t += dt
        }
        val tContact = t
        // ---- 阶段 B/C：弧面 + 抛体 ----
        var phi = 0.0; var phidot = v0 / R
        var exited = false
        var tTurn: Double? = null
        var tExit: Double? = null; var tApex: Double? = null; var tReentry: Double? = null
        var vyExit = 0.0; var apexY = 0.0
        var vxFinal = 0.0; var vFinal = 0.0; var tSep = 0.0
        outer@ while (true) {
            fun deriv(ph: Double, pd: Double): Triple<Double, Double, Double> =
                Triple(pd, groovePhiDotDot(ph, pd, m, M, R), grooveV(ph, pd, v0, m, M, R))
            val k1 = deriv(phi, phidot)
            val k2 = deriv(phi + 0.5 * dt * k1.first, phidot + 0.5 * dt * k1.second)
            val k3 = deriv(phi + 0.5 * dt * k2.first, phidot + 0.5 * dt * k2.second)
            val k4 = deriv(phi + dt * k3.first, phidot + dt * k3.second)
            val phiN = phi + dt / 6 * (k1.first + 2 * k2.first + 2 * k3.first + k4.first)
            val phidotN = phidot + dt / 6 * (k1.second + 2 * k2.second + 2 * k3.second + k4.second)
            val sN = S + dt / 6 * (k1.third + 2 * k2.third + 2 * k3.third + k4.third)
            val prevPhidot = phidot
            phi = phiN; phidot = phidotN; S = sN
            t += dt
            // 事件边界处先钳制 phi 再算 V（离口时 V 精确等于共速值）。
            if (phi >= PI / 2 && phidot > 0) phi = PI / 2
            if (phi <= 0 && phidot < 0) phi = 0.0
            val V = grooveV(phi, phidot, v0, m, M, R)
            bx = S + R * sin(phi)
            by = R * (1 - cos(phi))
            val vx = V + R * cos(phi) * phidot
            val vy = R * sin(phi) * phidot
            samples.add(GrooveSample(t, bx, by, vx, vy, S, V, phi, 1))
            // 转向（最高点，不离口）：定格 0.4 s 后继续下滑
            if (!exited && prevPhidot > 0 && phidot <= 0) {
                tTurn = t
                val dwellSteps = (0.4 / dt).toInt()
                for (i in 0 until dwellSteps) {
                    t += dt
                    samples.add(GrooveSample(t, bx, by, vx, vy, S, V, phi, 2))
                }
            }
            // 离口：抛体解析解
            if (phi >= PI / 2 && phidot > 0) {
                tExit = t
                vyExit = R * phidot
                exited = true
                val vxF = V; val vyF = vyExit
                val bxExit = bx; val sExit = S
                val tauEnd = 2 * vyF / G
                var tau = 0.0
                while (true) {
                    tau = min(tau + dt, tauEnd)
                    t += dt
                    val vyNow = vyF - G * tau
                    bx = bxExit + vxF * tau
                    by = R + vyF * tau - 0.5 * G * tau * tau
                    S = sExit + V * tau
                    if (tApex == null && vyNow <= 0) {
                        tApex = t
                        apexY = by
                    }
                    samples.add(GrooveSample(t, bx, by, vxF, vyNow, S, V, -1.0, 3))
                    if (tau >= tauEnd) break
                }
                tReentry = t
                phi = PI / 2
                phidot = -vyF / R
                continue
            }
            // 回到底部：分离
            if (exited || tTurn != null) {
                if (phi <= 0 && phidot < 0) {
                    vxFinal = V + R * phidot
                    vFinal = V
                    tSep = t
                    break@outer
                }
            }
        }
        // ---- 阶段 D：分离后各自匀速 0.9 s ----
        val tEnd = tSep + 0.9
        while (t < tEnd) {
            bx += vxFinal * dt
            S += vFinal * dt
            t += dt
            samples.add(GrooveSample(t, bx, 0.0, vxFinal, 0.0, S, vFinal, -1.0, 4))
        }
        val duration = t
        val stageStarts: DoubleArray = if (exited) {
            doubleArrayOf(0.0, tContact, tExit ?: 0.0, (tExit ?: 0.0) + 0.12, tApex ?: 0.0,
                tReentry ?: 0.0, tSep, duration)
        } else {
            val turn = tTurn ?: tContact
            doubleArrayOf(0.0, tContact, turn, turn + 0.4, turn + 0.4, turn + 0.4, tSep, duration)
        }
        val timeline = GrooveTimeline(
            samples, duration, exited, stageStarts, ro.V1, ro.hMax, vyExit, apexY,
            vxFinal, vFinal, tContact, tTurn, tExit, tApex, tReentry, tSep
        )
        grooveCacheKey = key
        grooveCache = timeline
        return timeline
    }

    /** 渲染用球心（球面贴合轨道的偏置；phi<0 时为水平段，y=球半径）。 */
    fun grooveRenderBall(sample: GrooveSample, R: Double): Pair<Double, Double> {
        if (sample.phi >= 0) {
            val r = R - GROOVE_BALL_R
            return Pair(sample.s + r * sin(sample.phi), R - r * cos(sample.phi))
        }
        return Pair(sample.bx, GROOVE_BALL_R)
    }

    // ---- v9.4 Lane D P0 返工纯函数（与 iOS True3D 同口径） ----
    /** 串联：I = U/(R1+R2)，V1 = I·R1，V2 = I·R2。 */
    data class SeriesResult(val I: Double, val V1: Double, val V2: Double)
    fun seriesReadouts(U: Double, R1: Double, R2: Double): SeriesResult {
        val I = U / (R1 + R2)
        return SeriesResult(I, I * R1, I * R2)
    }

    /** 并联：I1 = U/R1，I2 = U/R2，I = I1+I2。 */
    data class ParallelResult(val I: Double, val I1: Double, val I2: Double)
    fun parallelReadouts(U: Double, R1: Double, R2: Double): ParallelResult =
        ParallelResult(U / R1 + U / R2, U / R1, U / R2)

    /** 欧姆定律实验：I = U/(R+Rh)，V = I·R。 */
    data class OhmResult(val I: Double, val V: Double)
    fun ohmReadouts(U: Double, R: Double, Rh: Double): OhmResult {
        val I = U / (R + Rh)
        return OhmResult(I, I * R)
    }

    /** 通电直导线磁场：B = μ₀I/(2πr)，单位 μT（μ₀ = 4π×10⁻⁷）。 */
    fun wireB(I: Double, rCm: Double): Double {
        if (rCm <= 0) return 0.0
        return 4 * PI * 1e-7 * I / (2 * PI * rCm / 100) * 1e6
    }

    /** 洛伦兹力圆周运动：质子 r = mv/qB（cm），与复合场同口径。 */
    fun lorentzRadiusCm(v5: Double, B: Double): Double = protonRadiusCm(v5, B)

    /** 凹透镜成像（f 取负值）：v = uf/(u−f)，m = |v|/u，恒为正立缩小虚像。 */
    data class ConcaveResult(val v: Double, val m: Double)
    fun concaveImage(fAbs: Double, u: Double): ConcaveResult {
        val v = u * (-fAbs) / (u + fAbs)
        return ConcaveResult(v, kotlin.math.abs(v) / u)
    }

    /** 折射定律：θ₂ = asin(sinθ₁/n)；临界角 C = asin(1/n)，单位度。 */
    data class RefractionResult(val theta2Deg: Double, val critDeg: Double)
    fun refraction(theta1Deg: Double, n: Double): RefractionResult {
        val t2 = kotlin.math.asin(
            min(max(sin(theta1Deg * PI / 180) / n, -1.0), 1.0)
        ) * 180 / PI
        return RefractionResult(t2, kotlin.math.asin(min(1 / n, 1.0)) * 180 / PI)
    }

    /** 自由落体：t = √(2h/g)，落地速度 v = √(2gh)。 */
    data class FreefallResult(val t: Double, val vLand: Double)
    fun freefall(h: Double, g: Double): FreefallResult =
        FreefallResult(sqrt(2 * h / g), sqrt(2 * g * h))

    /** 点电荷电场：E = kQ/r²（Q 以 μC 计，r 以 m 计，E 以 kV/m 计）。 */
    fun pointE(Q_uC: Double, r: Double): Double {
        if (r <= 0) return 0.0
        return 9.0e9 * Q_uC * 1e-6 / (r * r) / 1000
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

// v9.4 Lane D 显示控制（照搬演示空间 displaybar，与 iOS True3DDisplayFlags 同口径）：
// 坐标系默认关、点位字母与数值标注各自独立开关、纯模型一键全关。
// Android GL 层无 3D 钉住文字：letters/numbers 只作用于下方读数面板与提示文案，
// coords/fx 作用于场景内的 Draw（kind 标记）。
data class True3DDisplayFlags(
    val coords: Boolean = false,
    val letters: Boolean = true,
    val numbers: Boolean = true,
    val pure: Boolean = false
)

private data class Draw(
    val verts: FloatArray, // xyz 逐点
    val mode: Int,         // GLES20.GL_TRIANGLES / GL_LINE_STRIP
    val color: FloatArray, // rgb 0..1
    val alpha: Float,
    val model: FloatArray = identityMatrix(),
    // 显示控制分组："model" = 模型本体（永不隐藏）；"coords" = 坐标系；"fx" = 轨迹/箭头。
    val kind: String = "model"
)

private fun identityMatrix(): FloatArray =
    floatArrayOf(1f, 0f, 0f, 0f, 0f, 1f, 0f, 0f, 0f, 0f, 1f, 0f, 0f, 0f, 0f, 1f)

/** 绕坐标轴旋转的模型矩阵（度），供表盘/电阻等需要换向的部件用。 */
private fun rotMatrix(rx: Float = 0f, ry: Float = 0f, rz: Float = 0f): FloatArray {
    val m = identityMatrix()
    if (rx != 0f) android.opengl.Matrix.rotateM(m, 0, rx, 1f, 0f, 0f)
    if (ry != 0f) android.opengl.Matrix.rotateM(m, 0, ry, 0f, 1f, 0f)
    if (rz != 0f) android.opengl.Matrix.rotateM(m, 0, rz, 0f, 0f, 1f)
    return m
}

/** 平移 × 旋转的组合模型矩阵（先旋转后平移）。 */
private fun modelMatrix(tx: Float, ty: Float, tz: Float, rx: Float = 0f, ry: Float = 0f, rz: Float = 0f): FloatArray {
    val m = translateMatrix(tx, ty, tz)
    val r = rotMatrix(rx, ry, rz)
    val out = FloatArray(16)
    android.opengl.Matrix.multiplyMM(out, 0, m, 0, r, 0)
    return out
}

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
                val ox = ((cos(t) * uxn + sin(t) * vxn) * r).toFloat()
                val oy = ((cos(t) * uyn + sin(t) * vyn) * r).toFloat()
                val oz = ((cos(t) * uzn + sin(t) * vzn) * r).toFloat()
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
    // v9.4 视角纠正（2026-12-11 用户纠正"上帝视角"后定）：默认机位是正常的 3D 斜视角
    //（带透视、有纵深），不是固定俯视；"上帝视角"只指"能完整看到全运动过程、不被遮挡"。
    // 方位角 0.6 rad ≈ 34°、俯仰角 0.44 rad ≈ 25°（方位角 30–45°、俯仰角 20–35°），
    // 与 iOS defaultCamera（5.4, 4.9, 7.2 / 圆槽 6.2, 5.9, 8.6）同口径。
    var flags: True3DDisplayFlags = True3DDisplayFlags()
    var azimuth: Float = 0.6f
    var elevation: Float = 0.44f
    var distance: Float = 11f
    // 双指拖动平移的目标点偏移（世界坐标），resetView() 清零。
    var targetOffX: Float = 0f
    var targetOffY: Float = 0f
    var targetOffZ: Float = 0f

    /** 恢复默认机位（方位角/俯仰角/距离/平移偏移全清零；圆槽距离 12.5f）。 */
    fun resetView() {
        azimuth = 0.6f
        elevation = 0.44f
        distance = if (model?.data?.scene == "groove3d") 12.5f else 11f
        targetOffX = 0f; targetOffY = 0f; targetOffZ = 0f
    }

    private var program = 0
    private var uMvp = 0
    private var uColor = 0
    private var aPos = 0
    private var playT = 0f
    private var lastModelId: String? = null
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
        val m0 = model ?: return
        // v94-groove：圆槽的播放由详情页按真实时长推进 progress（见 DemoScreen），
        // 渲染器内置的循环 playT 不适用（会循环、无真实时长），故圆槽始终用 progress。
        val effProgress = if (playing && m0.data.scene != "groove3d") playT else progress
        android.opengl.GLES20.glClear(
            android.opengl.GLES20.GL_COLOR_BUFFER_BIT or android.opengl.GLES20.GL_DEPTH_BUFFER_BIT
        )
        val m = m0
        // 切入圆槽时拉远相机、抬高注视点（平台横跨 x −4.2…3.4、空中最高点约 2.5 m）
        if (m.id != lastModelId) {
            lastModelId = m.id
            if (m.data.scene == "groove3d") distance = 12.5f
        }
        val targetX = (if (m.data.scene == "groove3d") 0.1f else 0f) + targetOffX
        val targetY = (if (m.data.scene == "groove3d") 1.0f else 0.7f) + targetOffY
        val targetZ = targetOffZ
        val eye = floatArrayOf(
            (distance * cos(elevation) * sin(azimuth)) + targetX,
            (distance * sin(elevation) + targetY),
            (distance * cos(elevation) * cos(azimuth)) + targetZ
        )
        Matrix.setLookAtM(view, 0, eye[0], eye[1], eye[2], targetX, targetY, targetZ, 0f, 1f, 0f)
        // v9.4 Lane D 显示控制：纯模型时坐标系与轨迹/箭头全隐藏，只剩模型本体；
        // 否则坐标系按 coords 开关隐藏（字母/数值是读数面板的事，GL 层无 3D 文字）。
        val draws = buildScene(m, effProgress).filter { d ->
            when {
                flags.pure -> d.kind == "model"
                d.kind == "coords" -> flags.coords
                else -> true
            }
        }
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

    private fun triDraw(
        verts: FloatArray, color: FloatArray, alpha: Float = 1f, kind: String = "model",
        model: FloatArray = identityMatrix()
    ) = Draw(verts, android.opengl.GLES20.GL_TRIANGLES, color, alpha, model, kind)

    private fun lineDraw(
        pts: List<FloatArray>, color: FloatArray, kind: String = "model"
    ): Draw {
        val flat = FloatArray(pts.size * 3)
        pts.forEachIndexed { i, p -> flat[i * 3] = p[0]; flat[i * 3 + 1] = p[1]; flat[i * 3 + 2] = p[2] }
        return Draw(flat, android.opengl.GLES20.GL_LINE_STRIP, color, 1f, kind = kind)
    }

    private fun sphereDraw(
        c: FloatArray, r: Float, color: FloatArray, alpha: Float = 1f, kind: String = "model"
    ): Draw {
        val b = MeshBuilder(); b.sphere(c[0], c[1], c[2], r)
        return triDraw(b.tris.toFloatArray(), color, alpha, kind)
    }

    /** 低分段小球（螺钉 / 金色包边 / 标记点；每帧重建场景时省三角数）。 */
    private fun beadDraw(
        c: FloatArray, r: Float, color: FloatArray, alpha: Float = 1f, kind: String = "model"
    ): Draw {
        val b = MeshBuilder(); b.sphere(c[0], c[1], c[2], r, lat = 8, lon = 12)
        return triDraw(b.tris.toFloatArray(), color, alpha, kind)
    }

    private fun buildScene(m: DemoModel, effProgress: Float): List<Draw> {
        return when (m.data.scene) {
            "field3d" -> buildField(effProgress)
            "sphere3d" -> buildSphere(m)
            "reaction3d" -> buildReaction(m, effProgress)
            "mitosis3d" -> buildMitosis(m, effProgress)
            "groove3d" -> buildGroove(m, effProgress)
            // v9.4 Lane D P0 返工：电路 / 磁场 / 透镜与折射 / 自由落体 / 点电荷电场
            "circuit3d" -> buildCircuit(m, effProgress)
            "magnet3d" -> buildMagnet(m, effProgress)
            "lens3d" -> buildLens(m, effProgress)
            "drop3d" -> buildDrop(m, effProgress)
            "efield3d" -> buildEfield(m, effProgress)
            else -> emptyList()
        }
    }

    private fun buildField(effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // 坐标系（kind == "coords"，由坐标系开关控制；默认关；补 z 轴线，复核报告 §3.1 第 3 点）
        val gray = floatArrayOf(0.8f, 0.8f, 0.8f)
        out += lineDraw(listOf(floatArrayOf(-4f, 0f, 0f), floatArrayOf(4f, 0f, 0f)), gray, "coords")
        out += lineDraw(listOf(floatArrayOf(0f, -4f, 0f), floatArrayOf(0f, 4f, 0f)), gray, "coords")
        out += lineDraw(listOf(floatArrayOf(0f, 0f, -4f), floatArrayOf(0f, 0f, 4f)), gray, "coords")
        // B 沿 +z（蓝色箭头阵列）
        val blue = floatArrayOf(0.41f, 0.78f, 0.84f)
        for (i in -2..2) {
            out += lineDraw(
                listOf(floatArrayOf(i.toFloat(), -2.5f, -1.5f), floatArrayOf(i.toFloat(), -2.5f, 0.5f)),
                blue, "fx"
            )
        }
        val E = p("E", 0.0)
        if (kotlin.math.abs(E) > 1) {
            val dir = if (E > 0) 1f else -1f
            out += lineDraw(
                listOf(floatArrayOf(-3f * dir, 2.5f, 0f), floatArrayOf(-1f * dir, 2.5f, 0f)),
                floatArrayOf(1f, 0.3f, 0.3f), "fx"
            )
        }
        val traj = True3DMath.fieldTrajectory(
            p("x0", 0.0), p("y0", 0.0), p("theta", 90.0), p("v", 4.0), p("B", 0.6), E
        )
        // 轨迹（画面半径为示意比例，见读数面板注，复核报告 §3.1 第 4 点）
        out += lineDraw(traj.points, floatArrayOf(1f, 0.79f, 0.24f), "fx")
        val idx = (effProgress * (traj.points.size - 1)).toInt().coerceIn(0, traj.points.size - 1)
        out += sphereDraw(traj.points[idx], 0.14f, floatArrayOf(1f, 0.36f, 0.36f))
        // 速度矢量 v（沿轨迹切向，金色箭头线）与洛伦兹力矢量 F（v 逆时针转 90°，红色）
        if (traj.points.size >= 2) {
            val cur = traj.points[idx]
            val nxt = traj.points[min(idx + 1, traj.points.size - 1)]
            var vx = nxt[0] - cur[0]; var vy = nxt[1] - cur[1]
            val vl = hypot(vx, vy)
            if (vl > 1e-6) {
                vx /= vl; vy /= vl
                out += lineDraw(
                    listOf(cur, floatArrayOf(cur[0] + vx * 0.9f, cur[1] + vy * 0.9f, 0f)),
                    floatArrayOf(1f, 0.79f, 0.24f), "fx"
                )
                out += lineDraw(
                    listOf(cur, floatArrayOf(cur[0] - vy * 0.9f, cur[1] + vx * 0.9f, 0f)),
                    floatArrayOf(1f, 0.3f, 0.3f), "fx"
                )
            }
        }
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

    // ---- 小球 + 光滑圆槽（v94-groove 重做）：实心四分之一圆弧滑块 + 标尺平台 ----
    // 参照：抖音 @物理模型可视化《小球与弧面滑块》。
    // 旧实现是悬空蓝色 U 形管（小球串拼成的圆弧、无实体滑块、无平台标尺），已废弃。
    // 新实现：时间线由真实约束动力学数值积分算出（True3DMath.grooveSimulate），
    // 场景只做渲染——滑块为实心挤出体（圆弧面 + 竖直背板），青绿色实体 + 金色弧边
    // + 深色背板 + 螺钉；铜色小球；金色发光轨迹留痕。
    // 注意：OpenGL ES 自绘无 3D 钉住文字（既有诚实差异，见文件头），速度标签、
    // 初速度与共速卡片放在下方读数面板；顶点字母 M 同样只在读数面板说明。
    private fun buildGroove(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val v0 = p("v0", 8.0); val mm = p("m", 1.0); val M = p("M", 3.0); val Rg = p("Rg", 1.0)
        val tl = True3DMath.grooveSimulate(v0, mm, M, Rg)
        val R = Rg
        val time = effProgress.toDouble() * tl.duration
        val st = tl.stateAt(time)
        val s = st.s.toFloat()
        val teal = floatArrayOf(0.13f, 0.62f, 0.60f)
        val gold = floatArrayOf(1f, 0.79f, 0.24f)
        val darkPlate = floatArrayOf(0.10f, 0.16f, 0.22f)
        val copper = floatArrayOf(0.85f, 0.55f, 0.25f)
        val pink = floatArrayOf(1f, 0.55f, 0.75f)

        // ---- 光滑水平平台（带标尺刻度、初始位置标记）----
        val gb = MeshBuilder()
        gb.box(-0.4f, -0.06f, 0f, 7.6f, 0.12f, 2.6f)
        out += triDraw(gb.tris.toFloatArray(), floatArrayOf(0.16f, 0.22f, 0.26f))
        val rb2 = MeshBuilder()
        rb2.box(-0.4f, 0.008f, 1.08f, 7.0f, 0.015f, 0.16f)
        out += triDraw(rb2.tris.toFloatArray(), floatArrayOf(0.05f, 0.08f, 0.11f))
        val tb = MeshBuilder()
        for (k in 0..14) tb.box(-3.4f + k * 0.5f, 0.02f, 1.08f, 0.02f, 0.02f, 0.10f)
        out += triDraw(tb.tris.toFloatArray(), floatArrayOf(1f, 1f, 1f))
        // 初始位置标记（竖杆；“初始位置”文字见读数面板）
        val mb = MeshBuilder()
        mb.rod(floatArrayOf(True3DMath.GROOVE_X0.toFloat(), 0f, 0.9f),
            floatArrayOf(True3DMath.GROOVE_X0.toFloat(), 0.35f, 0.9f), 0.015f)
        out += triDraw(mb.tris.toFloatArray(), floatArrayOf(1f, 1f, 1f))
        // 底座滑轨线 + 滑块位移（粉色线：初始弧底 → 当前弧底）
        out += lineDraw(listOf(floatArrayOf(-0.15f, 0.015f, 0f),
            floatArrayOf((R + 1.2).toFloat(), 0.015f, 0f)),
            floatArrayOf(1f, 1f, 1f))
        if (st.s > 0.02) {
            out += lineDraw(listOf(floatArrayOf(0f, 0.02f, 0.95f), floatArrayOf(s, 0.02f, 0.95f)), pink, "fx")
        }
        // 坐标系（kind == "coords"，由坐标系开关控制；默认关）：原点在小球初始位置的地面点。
        val x0f = True3DMath.GROOVE_X0.toFloat()
        out += lineDraw(listOf(floatArrayOf(x0f, 0f, 0f), floatArrayOf(x0f + 3.4f, 0f, 0f)),
            floatArrayOf(0.8f, 0.8f, 0.8f), "coords")
        out += lineDraw(listOf(floatArrayOf(x0f, 0f, 0f), floatArrayOf(x0f, 3.2f, 0f)),
            floatArrayOf(0.8f, 0.8f, 0.8f), "coords")

        // ---- 实心滑块：四分之一圆弧凹面（凹面朝左上）+ 竖直背板 ----
        val prof = ArrayList<FloatArray>()
        prof.add(floatArrayOf(s, 0f, 0f))
        for (i in 1..16) {
            val a = i.toDouble() / 16 * PI / 2
            prof.add(floatArrayOf((s + R * sin(a)).toFloat(), (R * (1 - cos(a))).toFloat(), 0f))
        }
        prof.add(floatArrayOf((s + R + 0.18).toFloat(), R.toFloat(), 0f))
        prof.add(floatArrayOf((s + R + 0.18).toFloat(), 0f, 0f))
        val bb = MeshBuilder()
        fun at(p: FloatArray, z: Float) = floatArrayOf(p[0], p[1], z)
        for (i in 1 until prof.size - 1) { // 前后面（扇形三角化；未开背面剔除，绕向不限）
            bb.tri(at(prof[0], 0.45f), at(prof[i], 0.45f), at(prof[i + 1], 0.45f))
            bb.tri(at(prof[0], -0.45f), at(prof[i + 1], -0.45f), at(prof[i], -0.45f))
        }
        for (i in 0 until prof.size - 1) { // 侧壁
            val a0 = at(prof[i], 0.45f); val a1 = at(prof[i + 1], 0.45f)
            val b0 = at(prof[i], -0.45f); val b1 = at(prof[i + 1], -0.45f)
            bb.tri(a0, a1, b1); bb.tri(a0, b1, b0)
        }
        // 弧面本身再加一层三角带（与侧壁共面，颜色同体，仅为加厚弧边视觉）
        out += triDraw(bb.tris.toFloatArray(), teal)
        // 顶部银色盖板
        val cb = MeshBuilder()
        cb.box(s + R.toFloat() + 0.08f, R.toFloat() + 0.06f, 0f, 0.26f, 0.12f, 0.94f)
        out += triDraw(cb.tris.toFloatArray(), floatArrayOf(0.75f, 0.78f, 0.82f))
        // 竖直背板（深色）+ 螺钉（小球，低分段）
        val pb = MeshBuilder()
        pb.box(s + R.toFloat() + 0.10f, R.toFloat() / 2, 0.47f, 0.14f, (R - 0.1).toFloat(), 0.04f)
        out += triDraw(pb.tris.toFloatArray(), darkPlate)
        for (fy in listOf(0.25, 0.5, 0.75)) {
            out += beadDraw(floatArrayOf(s + R.toFloat() + 0.10f, (R * fy).toFloat(), 0.50f),
                0.035f, floatArrayOf(0.6f, 0.6f, 0.6f))
        }
        // 金色弧边包边（低分段小球串）
        for (i in 0..16) {
            val a = i.toDouble() / 16 * PI / 2
            out += beadDraw(
                floatArrayOf((s + (R + 0.02) * sin(a)).toFloat(),
                    (R - (R + 0.02) * cos(a)).toFloat(), 0.47f),
                0.03f, gold)
        }

        // ---- 铜色小球（球面贴合轨道的偏置渲染位置）----
        val (renderX, renderY) = True3DMath.grooveRenderBall(st, R)
        out += sphereDraw(floatArrayOf(renderX.toFloat(), renderY.toFloat(), 0f),
            True3DMath.GROOVE_BALL_R.toFloat(), copper)

        // ---- 金色发光轨迹（球心对地轨迹，全程留痕）----
        val idx = min(max((time / True3DMath.GROOVE_DT).toInt(), 0), tl.samples.size - 1)
        val trailPts = ArrayList<FloatArray>()
        var i = 0
        while (i <= idx) {
            val smp = tl.samples[i]
            val (tx, ty) = True3DMath.grooveRenderBall(smp, R)
            trailPts.add(floatArrayOf(tx.toFloat(), ty.toFloat(), 0f))
            i += 3
        }
        if (trailPts.size >= 2) out += lineDraw(trailPts, gold, "fx")
        // 空中最高点标记（飞出后）
        if (tl.hasExit && tl.tApex != null && time >= tl.tApex!!) {
            val apex = tl.samples.firstOrNull { it.phase == 3 && it.vy <= 0 }
            if (apex != null) {
                out += beadDraw(
                    floatArrayOf(apex.bx.toFloat(), (apex.by + True3DMath.GROOVE_BALL_R).toFloat(), 0f),
                    0.07f, floatArrayOf(1f, 1f, 1f))
            }
        }
        return out
    }

    // MARK: - v9.4 Lane D P0 返工（复核报告 §5.1；与 iOS 同一套装置与公式）
    // Android GL 层无 3D 钉住文字：元件名与读数放在下方读数面板（既有差异，见文件头）。

    private fun matMul(a: FloatArray, b: FloatArray): FloatArray {
        val out = FloatArray(16)
        android.opengl.Matrix.multiplyMM(out, 0, a, 0, b, 0)
        return out
    }

    /** 矩形回路上的点（t ∈ [0,1) 沿周长线性插值），供电子流定位。 */
    private fun loopPoint(corners: List<FloatArray>, t: Double): FloatArray {
        if (corners.size < 2) return floatArrayOf(0f, 0f, 0f)
        var total = 0.0
        val lens = corners.mapIndexed { i, a ->
            val b = corners[(i + 1) % corners.size]
            val len = hypot((b[0] - a[0]).toDouble(), (b[1] - a[1]).toDouble())
            total += len; len
        }
        var d = (t % 1.0) * total
        for (i in corners.indices) {
            val a = corners[i]; val b = corners[(i + 1) % corners.size]
            val len = lens[i]
            if (d <= len || i == corners.size - 1) {
                val f = if (len > 0) (d / len).coerceIn(0.0, 1.0) else 0.0
                return floatArrayOf(
                    (a[0] + (b[0] - a[0]) * f).toFloat(),
                    (a[1] + (b[1] - a[1]) * f).toFloat(), 0f
                )
            }
            d -= len
        }
        return corners[0]
    }

    /** 导线：沿折线走的铜色杆。 */
    private fun wireDraws(pts: List<FloatArray>): List<Draw> {
        val out = ArrayList<Draw>()
        val copper = floatArrayOf(0.85f, 0.6f, 0.25f)
        for (i in 0 until pts.size - 1) {
            val mb = MeshBuilder()
            mb.rod(pts[i], pts[i + 1], 0.045f)
            out += triDraw(mb.tris.toFloatArray(), copper)
        }
        return out
    }

    /** 电阻：陶瓷圆柱（沿 x 放置）+ 色环。 */
    private fun resistorDraws(cx: Float, cy: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val mb = MeshBuilder()
        mb.cylinder(0f, 0f, 0f, 0.16f, 0.16f, 0.7f)
        out += triDraw(
            mb.tris.toFloatArray(), floatArrayOf(0.85f, 0.65f, 0.4f),
            model = matMul(translateMatrix(cx, cy, 0f), rotMatrix(rz = 90f))
        )
        for (dx in listOf(-0.18f, 0f, 0.18f)) {
            val bb = MeshBuilder()
            bb.cylinder(0f, 0f, 0f, 0.165f, 0.165f, 0.05f)
            out += triDraw(
                bb.tris.toFloatArray(), floatArrayOf(0.2f, 0.2f, 0.2f),
                model = matMul(translateMatrix(cx + dx, cy, 0f), rotMatrix(rz = 90f))
            )
        }
        return out
    }

    /** 电池：竖直圆柱（上 + 下 −）+ 顶盖。 */
    private fun batteryDraws(cx: Float, cy: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val mb = MeshBuilder()
        mb.cylinder(cx, cy, 0f, 0.26f, 0.26f, 1.1f)
        out += triDraw(mb.tris.toFloatArray(), floatArrayOf(0.75f, 0.55f, 0.2f))
        val cap = MeshBuilder()
        cap.cylinder(cx, cy + 0.62f, 0f, 0.12f, 0.12f, 0.16f)
        out += triDraw(cap.tris.toFloatArray(), floatArrayOf(0.8f, 0.8f, 0.8f))
        return out
    }

    /** 电表：表盘圆柱（面向相机）+ 指针（按 frac 偏转 −40°…+40°）。 */
    private fun meterDraws(cx: Float, cy: Float, frac: Double): List<Draw> {
        val out = ArrayList<Draw>()
        val dial = MeshBuilder()
        dial.cylinder(0f, 0f, 0f, 0.34f, 0.34f, 0.1f)
        out += triDraw(
            dial.tris.toFloatArray(), floatArrayOf(0.92f, 0.92f, 0.92f),
            model = matMul(translateMatrix(cx, cy, 0f), rotMatrix(rx = 90f))
        )
        val ang = (-0.7 + 1.4 * frac.coerceIn(0.0, 1.0)).toFloat()
        val needle = MeshBuilder()
        needle.box(0f, 0f, 0f, 0.03f, 0.26f, 0.02f)
        val needleModel = matMul(
            translateMatrix(cx, cy, 0.07f),
            matMul(rotMatrix(rz = -ang * 57.2958f), translateMatrix(0f, 0.13f, 0f))
        )
        out += triDraw(
            needle.tris.toFloatArray(), floatArrayOf(1f, 0.2f, 0.2f), model = needleModel
        )
        return out
    }

    /** 开关：断口 + 闭合闸刀。 */
    private fun switchDraws(cx: Float, cy: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val b1 = MeshBuilder(); b1.box(cx - 0.28f, cy, 0f, 0.1f, 0.3f, 0.1f)
        out += triDraw(b1.tris.toFloatArray(), floatArrayOf(0.8f, 0.8f, 0.8f))
        val b2 = MeshBuilder(); b2.box(cx + 0.28f, cy, 0f, 0.1f, 0.3f, 0.1f)
        out += triDraw(b2.tris.toFloatArray(), floatArrayOf(0.8f, 0.8f, 0.8f))
        out += lineDraw(
            listOf(floatArrayOf(cx - 0.28f, cy + 0.12f, 0f), floatArrayOf(cx + 0.28f, cy + 0.12f, 0f)),
            floatArrayOf(1f, 0.79f, 0.24f)
        )
        return out
    }

    /** 电子流：沿回路运动的金色小球。 */
    private fun electronDraws(corners: List<FloatArray>, effProgress: Float, count: Int): List<Draw> {
        val out = ArrayList<Draw>()
        for (i in 0 until count) {
            val t = (effProgress * 0.6 + i.toDouble() / count) % 1.0
            out += beadDraw(loopPoint(corners, t), 0.06f, floatArrayOf(1f, 0.85f, 0.3f))
        }
        return out
    }

    /** 箭头：线 + 端点小球（GL 层无锥体，用球点示意箭头端）。 */
    private fun arrowDraws(a: FloatArray, b: FloatArray, color: FloatArray, kind: String = "fx"): List<Draw> {
        val out = ArrayList<Draw>()
        out += lineDraw(listOf(a, b), color, kind)
        out += beadDraw(b, 0.06f, color)
        return out
    }

    /** 圆环线（x-y 平面，36 段），供磁感线/轨迹/等势面用。 */
    private fun circleDraws(cx: Float, cy: Float, cz: Float, r: Float, color: FloatArray, kind: String = "model"): Draw {
        val pts = ArrayList<FloatArray>()
        for (i in 0..48) {
            val a = i.toDouble() / 48 * 2 * PI
            pts += floatArrayOf((cx + r * cos(a)).toFloat(), (cy + r * sin(a)).toFloat(), cz)
        }
        return lineDraw(pts, color, kind)
    }

    // ---- 电路 3D：串联 / 并联 / 欧姆定律实验 ----
    private fun buildCircuit(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val shape = m.data.shape ?: "series"
        val U = p("U", 6.0)
        val loop = listOf(
            floatArrayOf(-2.6f, 1.6f, 0f), floatArrayOf(2.6f, 1.6f, 0f),
            floatArrayOf(2.6f, -1.6f, 0f), floatArrayOf(-2.6f, -1.6f, 0f)
        )
        when (shape) {
            "parallel" -> {
                val R1 = p("R1", 5.0); val R2 = p("R2", 10.0)
                val res = True3DMath.parallelReadouts(U, R1, R2)
                out += wireDraws(listOf(floatArrayOf(-2.6f, 1.2f, 0f), floatArrayOf(-2.6f, -1.2f, 0f)))
                out += wireDraws(listOf(floatArrayOf(2.6f, 1.2f, 0f), floatArrayOf(2.6f, -1.2f, 0f)))
                out += wireDraws(listOf(floatArrayOf(-2.6f, 1.2f, 0f), floatArrayOf(2.6f, 1.2f, 0f)))
                out += wireDraws(listOf(floatArrayOf(-2.6f, -1.2f, 0f), floatArrayOf(2.6f, -1.2f, 0f)))
                out += batteryDraws(-2.6f, 0f)
                out += resistorDraws(-0.8f, 1.2f)
                out += resistorDraws(-0.8f, -1.2f)
                out += meterDraws(0.9f, 1.2f, res.I1 / 2.0)
                out += meterDraws(0.9f, -1.2f, res.I2 / 2.0)
                out += wireDraws(listOf(floatArrayOf(1.9f, 1.2f, 0f), floatArrayOf(1.9f, 0.55f, 0f)))
                out += wireDraws(listOf(floatArrayOf(1.9f, -1.2f, 0f), floatArrayOf(1.9f, -0.55f, 0f)))
                out += meterDraws(1.9f, 0f, U / 12.0)
                val ploop = listOf(
                    floatArrayOf(-2.6f, 1.2f, 0f), floatArrayOf(2.6f, 1.2f, 0f),
                    floatArrayOf(2.6f, -1.2f, 0f), floatArrayOf(-2.6f, -1.2f, 0f)
                )
                out += electronDraws(ploop, effProgress, 8)
            }
            "ohm" -> {
                val R = p("R", 10.0); val Rh = p("Rh", 5.0)
                val res = True3DMath.ohmReadouts(U, R, Rh)
                out += wireDraws(loop)
                out += batteryDraws(-2.6f, 0f)
                out += switchDraws(-1.7f, 1.6f)
                // 滑动变阻器：5 个线圈环（短圆柱沿 x 排布）+ 滑片（位置随 Rh 变化）
                for (i in 0 until 5) {
                    val ring = MeshBuilder()
                    ring.cylinder(0f, 0f, 0f, 0.16f, 0.16f, 0.07f)
                    out += triDraw(
                        ring.tris.toFloatArray(), floatArrayOf(0.7f, 0.7f, 0.75f),
                        model = matMul(
                            translateMatrix(-0.8f + i * 0.2f, 1.6f, 0f), rotMatrix(rz = 90f)
                        )
                    )
                }
                val sliderX = (-0.8 + 0.8 * (1 - Rh / 20.0)).toFloat()
                val sl = MeshBuilder(); sl.box(sliderX, 1.6f, 0f, 0.1f, 0.42f, 0.1f)
                out += triDraw(sl.tris.toFloatArray(), floatArrayOf(1f, 0.79f, 0.24f))
                out += resistorDraws(1.0f, 1.6f)
                out += meterDraws(0f, -1.6f, res.I / 1.5)
                out += wireDraws(listOf(floatArrayOf(0.55f, 1.6f, 0f), floatArrayOf(0.55f, 2.35f, 0f)))
                out += wireDraws(listOf(floatArrayOf(1.45f, 1.6f, 0f), floatArrayOf(1.45f, 2.35f, 0f)))
                out += wireDraws(listOf(floatArrayOf(0.55f, 2.35f, 0f), floatArrayOf(1.45f, 2.35f, 0f)))
                out += meterDraws(1.0f, 2.35f, res.V / 6.0)
                out += electronDraws(loop, effProgress, 8)
            }
            else -> { // series
                val R1 = p("R1", 5.0); val R2 = p("R2", 10.0)
                val res = True3DMath.seriesReadouts(U, R1, R2)
                out += wireDraws(loop)
                out += batteryDraws(-2.6f, 0f)
                out += switchDraws(-1.9f, 1.6f)
                out += resistorDraws(-0.7f, 1.6f)
                out += resistorDraws(0.9f, 1.6f)
                out += meterDraws(0f, -1.6f, res.I / 1.5)
                out += wireDraws(listOf(floatArrayOf(-1.15f, 1.6f, 0f), floatArrayOf(-1.15f, 2.35f, 0f)))
                out += wireDraws(listOf(floatArrayOf(-0.25f, 1.6f, 0f), floatArrayOf(-0.25f, 2.35f, 0f)))
                out += wireDraws(listOf(floatArrayOf(-1.15f, 2.35f, 0f), floatArrayOf(-0.25f, 2.35f, 0f)))
                out += meterDraws(-0.7f, 2.35f, res.V1 / 6.0)
                out += wireDraws(listOf(floatArrayOf(0.45f, 1.6f, 0f), floatArrayOf(0.45f, 2.35f, 0f)))
                out += wireDraws(listOf(floatArrayOf(1.35f, 1.6f, 0f), floatArrayOf(1.35f, 2.35f, 0f)))
                out += wireDraws(listOf(floatArrayOf(0.45f, 2.35f, 0f), floatArrayOf(1.35f, 2.35f, 0f)))
                out += meterDraws(0.9f, 2.35f, res.V2 / 6.0)
                out += electronDraws(loop, effProgress, 8)
            }
        }
        return out
    }

    // ---- 磁场 3D：通电直导线磁场 / 洛伦兹力 / 电磁感应 ----
    private fun buildMagnet(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val shape = m.data.shape ?: "bfield"
        when (shape) {
            "lorentz" -> {
                val v5 = p("v", 2.0); val B = p("B", 0.5)
                val rScene = min(max(0.34 * v5 / B, 0.8), 2.5)
                val x0 = -2.6; val y0 = -0.6
                val cx = x0; val cy = y0 + rScene
                // B 垂直纸面向里（× 阵列，z = -0.6 平面）
                val crossBlue = floatArrayOf(0.5f, 0.8f, 1f)
                for (ix in -3..3) for (iy in -2..2) {
                    val ox = ix * 0.8f; val oy = iy * 0.8f
                    out += lineDraw(
                        listOf(floatArrayOf(ox - 0.09f, oy - 0.09f, -0.6f), floatArrayOf(ox + 0.09f, oy + 0.09f, -0.6f)),
                        crossBlue
                    )
                    out += lineDraw(
                        listOf(floatArrayOf(ox - 0.09f, oy + 0.09f, -0.6f), floatArrayOf(ox + 0.09f, oy - 0.09f, -0.6f)),
                        crossBlue
                    )
                }
                // 圆形轨迹（金色发光，示意比例）+ 圆心
                val pts = ArrayList<FloatArray>()
                for (i in 0..72) {
                    val a = i.toDouble() / 72 * 2 * PI
                    pts += floatArrayOf(
                        (cx + rScene * cos(a)).toFloat(), (cy + rScene * sin(a)).toFloat(), 0f
                    )
                }
                out += lineDraw(pts, floatArrayOf(1f, 0.79f, 0.24f), "fx")
                out += beadDraw(floatArrayOf(cx.toFloat(), cy.toFloat(), 0f), 0.06f, floatArrayOf(1f, 1f, 1f))
                // 粒子（进程驱动沿圆周运动）+ 速度矢量 v（切向）+ 洛伦兹力 F（指向圆心）
                val ang = -PI / 2 + effProgress.toDouble() * 2 * PI
                val px = cx + rScene * cos(ang); val py = cy + rScene * sin(ang)
                out += sphereDraw(floatArrayOf(px.toFloat(), py.toFloat(), 0f), 0.14f, floatArrayOf(1f, 0.36f, 0.36f))
                val tx = -sin(ang); val ty = cos(ang)
                out += arrowDraws(
                    floatArrayOf(px.toFloat(), py.toFloat(), 0f),
                    floatArrayOf((px + tx * 0.9).toFloat(), (py + ty * 0.9).toFloat(), 0f),
                    floatArrayOf(1f, 0.79f, 0.24f)
                )
                out += arrowDraws(
                    floatArrayOf(px.toFloat(), py.toFloat(), 0f),
                    floatArrayOf(cx.toFloat(), cy.toFloat(), 0f),
                    floatArrayOf(1f, 0.3f, 0.3f)
                )
            }
            "em-induction" -> {
                val n = p("n", 100.0); val dBdt = p("dBdt", 0.5)
                val prog = effProgress.toDouble()
                val tri = if (prog < 0.5) prog * 2 else 2 - 2 * prog
                val approaching = prog < 0.5
                val magX = -3.4 + 1.8 * tri
                // 线圈：6 个短圆柱环沿 x 轴排布（x = 0…1.5）
                for (i in 0 until 6) {
                    val ring = MeshBuilder()
                    ring.cylinder(0f, 0f, 0f, 0.55f, 0.55f, 0.06f)
                    out += triDraw(
                        ring.tris.toFloatArray(), floatArrayOf(0.85f, 0.6f, 0.25f),
                        model = matMul(translateMatrix(i * 0.3f, 0f, 0f), rotMatrix(rz = 90f))
                    )
                }
                val core = MeshBuilder()
                core.cylinder(0f, 0f, 0f, 0.5f, 0.5f, 1.6f)
                out += triDraw(
                    core.tris.toFloatArray(), floatArrayOf(0.9f, 0.9f, 0.9f), alpha = 0.25f,
                    model = matMul(translateMatrix(0.75f, 0f, 0f), rotMatrix(rz = 90f))
                )
                // 条形磁铁（N 红在右、S 蓝在左，N 极朝向线圈）
                val magN = MeshBuilder()
                magN.box((magX + 0.35).toFloat(), 0f, 0f, 0.7f, 0.5f, 0.5f)
                out += triDraw(magN.tris.toFloatArray(), floatArrayOf(0.85f, 0.25f, 0.25f))
                val magS = MeshBuilder()
                magS.box((magX - 0.35).toFloat(), 0f, 0f, 0.7f, 0.5f, 0.5f)
                out += triDraw(magS.tris.toFloatArray(), floatArrayOf(0.25f, 0.45f, 0.85f))
                // 磁感线（N 极发出弧线，示意）
                for (k in 0 until 3) {
                    val a0 = k * 0.5 - 0.5
                    val arcPts = ArrayList<FloatArray>()
                    for (i in 0..12) {
                        val f = i.toDouble() / 12
                        arcPts += floatArrayOf(
                            (magX + 0.7 + f * 1.2).toFloat(),
                            (a0 + sin(f * PI) * (0.5 + k * 0.25)).toFloat(), 0f
                        )
                    }
                    out += lineDraw(arcPts, floatArrayOf(0.5f, 0.8f, 1f))
                }
                // 灵敏电流计（右侧表盘 + 指针，偏转方向随插入/拔出翻转）
                val deflect = (if (approaching) 1.0 else -1.0) * min(max(n / 100 * dBdt / 0.5, 0.0), 1.0)
                out += wireDraws(listOf(floatArrayOf(1.5f, 0.3f, 0f), floatArrayOf(2.4f, 0.3f, 0f), floatArrayOf(2.4f, 1.0f, 0f)))
                out += wireDraws(listOf(floatArrayOf(1.5f, -0.3f, 0f), floatArrayOf(2.4f, -0.3f, 0f), floatArrayOf(2.4f, 0.6f, 0f)))
                out += meterDraws(2.4f, 1.35f, 0.5 + 0.5 * deflect)
            }
            else -> { // bfield：通电直导线磁场（同心圆 + 右手螺旋）
                val I = p("I", 5.0); val rCm = p("r", 5.0)
                // 直导线（竖直铜杆，电流向上）+ 电流箭头
                val wire = MeshBuilder()
                wire.cylinder(0f, 0f, 0f, 0.12f, 0.12f, 4.2f)
                out += triDraw(wire.tris.toFloatArray(), floatArrayOf(0.85f, 0.6f, 0.25f))
                out += arrowDraws(
                    floatArrayOf(0.35f, -1.6f, 0f), floatArrayOf(0.35f, 1.6f, 0f),
                    floatArrayOf(1f, 0.79f, 0.24f)
                )
                // 同心圆磁感线（水平面，俯视看为逆时针）+ 切向箭头
                for (R in listOf(0.9f, 1.6f, 2.3f)) {
                    val pts = ArrayList<FloatArray>()
                    for (i in 0..48) {
                        val a = i.toDouble() / 48 * 2 * PI
                        pts += floatArrayOf((R * cos(a)).toFloat(), 0f, (R * sin(a)).toFloat())
                    }
                    out += lineDraw(pts, floatArrayOf(0.5f, 0.8f, 1f))
                    val a = PI / 4
                    val px = R * cos(a); val pz = R * sin(a)
                    val tx = -sin(a); val tz = cos(a)
                    out += arrowDraws(
                        floatArrayOf(px.toFloat(), 0f, pz.toFloat()),
                        floatArrayOf((px + tx * 0.45).toFloat(), 0f, (pz + tz * 0.45).toFloat()),
                        floatArrayOf(0.5f, 0.8f, 1f)
                    )
                }
                // 探点：距导线 r 处的磁场（切向箭头）
                val rr = 0.45f + (rCm / 100 * 9.0).toFloat()
                out += beadDraw(floatArrayOf(rr, 0f, 0f), 0.09f, floatArrayOf(1f, 1f, 1f))
                out += arrowDraws(
                    floatArrayOf(rr, 0f, 0f), floatArrayOf(rr, 0f, 0.8f),
                    floatArrayOf(1f, 0.79f, 0.24f)
                )
            }
        }
        return out
    }

    // ---- 透镜与折射 3D：凹透镜成像 / 折射定律 ----
    private fun buildLens(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val shape = m.data.shape ?: "concave"
        val gold = floatArrayOf(1f, 0.79f, 0.24f)
        if (shape == "refraction") {
            val theta1 = p("theta", 30.0); val n = p("n", 1.5)
            val refr = True3DMath.refraction(theta1, n)
            val t1 = theta1 * PI / 180; val t2 = refr.theta2Deg * PI / 180
            // 玻璃半空间（半透明蓝）+ 界面线 + 法线
            val glass = MeshBuilder()
            glass.box(0f, -0.85f, 0f, 6.4f, 1.7f, 0.1f)
            out += triDraw(glass.tris.toFloatArray(), floatArrayOf(0.3f, 0.6f, 0.9f), alpha = 0.35f)
            out += lineDraw(
                listOf(floatArrayOf(-3.2f, 0f, 0f), floatArrayOf(3.2f, 0f, 0f)),
                floatArrayOf(1f, 1f, 1f)
            )
            out += lineDraw(
                listOf(floatArrayOf(0f, 2.4f, 0f), floatArrayOf(0f, -1.6f, 0f)),
                floatArrayOf(1f, 1f, 1f)
            )
            val inStart = floatArrayOf((-2.2 * sin(t1)).toFloat(), (2.2 * cos(t1)).toFloat(), 0f)
            val outEnd = floatArrayOf((2.0 * sin(t2)).toFloat(), (-2.0 * cos(t2)).toFloat(), 0f)
            out += arrowDraws(inStart, floatArrayOf(0f, 0f, 0f), gold, "model")
            out += arrowDraws(
                floatArrayOf(0f, 0f, 0f), outEnd, floatArrayOf(0.5f, 0.8f, 1f), "model"
            )
            // 角度弧（半径 0.7）
            val arc1 = ArrayList<FloatArray>()
            for (i in 0..12) {
                val a = i.toDouble() / 12 * t1
                arc1 += floatArrayOf((-0.7 * sin(a)).toFloat(), (0.7 * cos(a)).toFloat(), 0f)
            }
            out += lineDraw(arc1, gold)
            val arc2 = ArrayList<FloatArray>()
            for (i in 0..12) {
                val a = i.toDouble() / 12 * t2
                arc2 += floatArrayOf((0.7 * sin(a)).toFloat(), (-0.7 * cos(a)).toFloat(), 0f)
            }
            out += lineDraw(arc2, floatArrayOf(0.5f, 0.8f, 1f))
            return out
        }
        // 凹透镜成像：边缘厚、中间薄（双凹轮廓挤出）；像恒为正立缩小虚像
        val fAbs = p("f", 10.0); val u = p("u", 20.0)
        val img = True3DMath.concaveImage(fAbs, u)
        val sc = 0.09
        val uS = (u * sc).toFloat(); val fS = (fAbs * sc).toFloat()
        val vS = (kotlin.math.abs(img.v) * sc).toFloat()
        val objH = 0.9f
        // 主光轴
        out += lineDraw(
            listOf(floatArrayOf(-3.4f, 0f, 0f), floatArrayOf(3.4f, 0f, 0f)),
            floatArrayOf(0.8f, 0.8f, 0.8f)
        )
        // 凹透镜体：双凹轮廓（二次贝塞尔采样 9 点）前后盖 + 侧壁
        fun quad(p0: Float, p1: Float, p2: Float, t: Double): Float {
            val u = 1 - t
            return (u * u * p0 + 2 * u * t * p1 + t * t * p2).toFloat()
        }
        val prof = ArrayList<FloatArray>()
        for (i in 0..8) {
            val t = i / 8.0
            prof += floatArrayOf(quad(-0.15f, 0.03f, -0.15f, t), (-1.4 + 2.8 * t).toFloat(), 0f)
        }
        for (i in 0..8) {
            val t = i / 8.0
            prof += floatArrayOf(quad(0.15f, -0.03f, 0.15f, t), (1.4 - 2.8 * t).toFloat(), 0f)
        }
        val lens = MeshBuilder()
        val c0 = floatArrayOf(0f, 0f, 0.15f); val c1 = floatArrayOf(0f, 0f, -0.15f)
        for (i in prof.indices) {
            val a = prof[i]; val b = prof[(i + 1) % prof.size]
            lens.tri(
                floatArrayOf(a[0], a[1], 0.15f), floatArrayOf(b[0], b[1], 0.15f), c0
            )
            lens.tri(
                floatArrayOf(b[0], b[1], -0.15f), floatArrayOf(a[0], a[1], -0.15f), c1
            )
            lens.tri(
                floatArrayOf(a[0], a[1], 0.15f), floatArrayOf(a[0], a[1], -0.15f),
                floatArrayOf(b[0], b[1], -0.15f)
            )
            lens.tri(
                floatArrayOf(a[0], a[1], 0.15f), floatArrayOf(b[0], b[1], -0.15f),
                floatArrayOf(b[0], b[1], 0.15f)
            )
        }
        out += triDraw(
            lens.tris.toFloatArray(), floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.55f
        )
        // 焦点刻度
        for (fx in listOf(-fS, fS)) {
            val tick = MeshBuilder(); tick.box(fx, 0f, 0f, 0.02f, 0.22f, 0.02f)
            out += triDraw(tick.tris.toFloatArray(), floatArrayOf(1f, 1f, 1f))
        }
        // 物：蜡烛（圆柱 + 火焰）+ 虚像（半透明、缩小、正立，同侧）
        val candle = MeshBuilder()
        candle.cylinder(-uS, objH / 2, 0f, 0.09f, 0.09f, objH)
        out += triDraw(candle.tris.toFloatArray(), floatArrayOf(0.95f, 0.95f, 0.95f))
        out += sphereDraw(floatArrayOf(-uS, objH + 0.1f, 0f), 0.09f, floatArrayOf(1f, 0.6f, 0.15f))
        val imgH = objH * img.m.toFloat()
        val imgCyl = MeshBuilder()
        imgCyl.cylinder(-vS, imgH / 2, 0f, 0.07f, 0.07f, imgH)
        out += triDraw(imgCyl.tris.toFloatArray(), floatArrayOf(1f, 0.6f, 0.3f), alpha = 0.55f)
        // 三条特殊光线：① 平行光 → 反向延长线过物方焦点 F；② 射向像方焦点 F′ → 平行；
        // ③ 过光心 O 直进
        val topY = objH
        out += lineDraw(
            listOf(floatArrayOf(-uS, topY, 0f), floatArrayOf(0f, topY, 0f)), gold
        )
        val slope1 = (topY / fS).toFloat()
        out += arrowDraws(
            floatArrayOf(0f, topY, 0f),
            floatArrayOf(2.6f, topY + slope1 * 2.6f, 0f), gold, "model"
        )
        out += lineDraw(
            listOf(floatArrayOf(0f, topY, 0f), floatArrayOf(-fS, 0f, 0f)),
            floatArrayOf(1f, 1f, 1f)
        )
        val yAtLens = topY + (0 - topY) / (fS + uS) * uS
        out += lineDraw(
            listOf(floatArrayOf(-uS, topY, 0f), floatArrayOf(0f, yAtLens, 0f)), gold
        )
        out += arrowDraws(
            floatArrayOf(0f, yAtLens, 0f), floatArrayOf(2.6f, yAtLens, 0f), gold, "model"
        )
        val slope3 = (-topY / uS).toFloat()
        out += arrowDraws(
            floatArrayOf(-uS, topY, 0f),
            floatArrayOf(2.6f, topY + slope3 * (2.6f + uS), 0f), gold, "model"
        )
        return out
    }

    // ---- 自由落体 3D：竖直下落 + 高度标尺 + g 标注 ----
    private fun buildDrop(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val h = p("h", 20.0); val gAcc = p("g", 9.8)
        val ff = True3DMath.freefall(h, gAcc)
        val sc = 3.2 / max(h, 1.0)
        // 标尺（左）+ 地面
        val ruler = MeshBuilder()
        ruler.box(-1.3f, 1.6f, 0f, 0.28f, 3.2f, 0.1f)
        out += triDraw(ruler.tris.toFloatArray(), floatArrayOf(0.05f, 0.08f, 0.11f))
        val meters = h.toInt()
        for (k in 0..meters) {
            val y = (k * sc).toFloat()
            val tick = MeshBuilder(); tick.box(-1.3f, y, 0f, 0.3f, 0.02f, 0.12f)
            out += triDraw(tick.tris.toFloatArray(), floatArrayOf(1f, 1f, 1f))
        }
        val ground = MeshBuilder()
        ground.box(0.4f, -0.05f, 0f, 4.4f, 0.1f, 1.6f)
        out += triDraw(ground.tris.toFloatArray(), floatArrayOf(0.16f, 0.22f, 0.26f))
        // 下落轨迹（等距小点）+ 小球（y = h − ½gt²）
        val t = effProgress.toDouble() * ff.t
        val yNow = max(h - 0.5 * gAcc * t * t, 0.0)
        for (i in 0 until 12) {
            val ti = i.toDouble() / 12 * ff.t
            val yi = max(h - 0.5 * gAcc * ti * ti, 0.0)
            out += beadDraw(
                floatArrayOf(0.4f, (yi * sc).toFloat(), 0f), 0.045f,
                floatArrayOf(1f, 1f, 1f), alpha = 0.5f
            )
        }
        out += sphereDraw(floatArrayOf(0.4f, (yNow * sc).toFloat(), 0f), 0.16f, floatArrayOf(1f, 0.55f, 0.25f))
        out += lineDraw(
            listOf(
                floatArrayOf(0.4f, (h * sc).toFloat(), 0f),
                floatArrayOf(0.4f, (yNow * sc).toFloat(), 0f)
            ),
            floatArrayOf(1f, 0.79f, 0.24f), "fx"
        )
        return out
    }

    // ---- 点电荷电场 3D：+Q 径向电场线 + 试探电荷（复核报告唯一"通过"项） ----
    private fun buildEfield(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val Q = p("Q", 2.0); val r = p("r", 0.5)
        val E = True3DMath.pointE(Q, r)
        out += sphereDraw(floatArrayOf(0f, 0f, 0f), 0.3f, floatArrayOf(1f, 0.3f, 0.3f))
        // 径向电场线（8 个方向）+ 箭头（向外辐射）
        val dirs = listOf(
            floatArrayOf(1f, 0f, 0f), floatArrayOf(0.5f, 0.866f, 0f),
            floatArrayOf(-0.5f, 0.866f, 0f), floatArrayOf(-1f, 0f, 0f),
            floatArrayOf(-0.5f, -0.866f, 0f), floatArrayOf(0.5f, -0.866f, 0f),
            floatArrayOf(0f, 0f, 1f), floatArrayOf(0f, 0f, -1f)
        )
        val eRed = floatArrayOf(1f, 0.4f, 0.4f)
        for (d in dirs) {
            out += arrowDraws(
                floatArrayOf(d[0] * 0.45f, d[1] * 0.45f, d[2] * 0.45f),
                floatArrayOf(d[0] * 2.1f, d[1] * 2.1f, d[2] * 2.1f), eRed, "model"
            )
        }
        // 等势面（两个同心圆环，示意）
        for (R in listOf(1.2f, 2.0f)) {
            out += circleDraws(0f, 0f, 0f, R, floatArrayOf(0.5f, 0.8f, 1f))
        }
        // 试探电荷 q₀（距中心 r 米 → 场景 0.9 + r·1.4）+ 该点场强矢量
        val rS = (0.9 + r * 1.4).toFloat()
        out += sphereDraw(floatArrayOf(rS, 0f, 0f), 0.12f, floatArrayOf(0.3f, 0.6f, 1f))
        val eLen = min(max(E / 50, 0.4), 1.2).toFloat()
        out += arrowDraws(
            floatArrayOf(rS, 0f, 0f), floatArrayOf(rS + eLen, 0f, 0f),
            floatArrayOf(1f, 0.79f, 0.24f), "model"
        )
        return out
    }
}

// ---------------------------------------------------------------------
// Compose 入口：GL 视图 + 实时读数 + 复合场数值输入
// ---------------------------------------------------------------------

// v9.4 Lane D 显示控制条（演示空间 displaybar 的 App 对应物）：坐标系默认关、
// 点位字母与数值各自独立开关、纯模型一键全关、重置视角恢复默认斜视角。
@Composable
fun True3DDisplayBar(
    flags: True3DDisplayFlags,
    onFlagsChange: (True3DDisplayFlags) -> Unit,
    onResetCamera: () -> Unit
) {
    Column {
        Text("显示控制（全模型通用）", style = MaterialTheme.typography.titleSmall)
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .horizontalScroll(rememberScrollState()),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            @Composable
            fun ToggleButton(title: String, on: Boolean, onClick: () -> Unit) {
                Button(
                    onClick = onClick,
                    colors = ButtonDefaults.buttonColors(
                        containerColor = if (on) MaterialTheme.colorScheme.primary
                        else MaterialTheme.colorScheme.surfaceVariant,
                        contentColor = if (on) MaterialTheme.colorScheme.onPrimary
                        else MaterialTheme.colorScheme.onSurfaceVariant
                    ),
                    modifier = Modifier.height(44.dp)
                ) { Text(title, style = MaterialTheme.typography.bodySmall) }
            }
            ToggleButton("坐标系：${if (flags.coords) "开" else "关"}", flags.coords) {
                onFlagsChange(flags.copy(coords = !flags.coords))
            }
            ToggleButton("点位字母：${if (flags.letters) "开" else "关"}", flags.letters) {
                onFlagsChange(flags.copy(letters = !flags.letters))
            }
            ToggleButton("数值标注：${if (flags.numbers) "开" else "关"}", flags.numbers) {
                onFlagsChange(flags.copy(numbers = !flags.numbers))
            }
            ToggleButton(
                if (flags.pure) "纯模型：开（点此恢复）" else "纯模型：一键全关", flags.pure
            ) { onFlagsChange(flags.copy(pure = !flags.pure)) }
            Button(
                onClick = onResetCamera,
                modifier = Modifier.height(44.dp)
            ) { Text("重置视角", style = MaterialTheme.typography.bodySmall) }
        }
        Text(
            "坐标系默认关——需要时再开，避免和虚实线、电场线、磁感线混在一起；开着时可在下方输入坐标换一种情况。字母与数值可各自关闭；「纯模型」把坐标、字母、数值、轨迹与箭头一起关掉，只剩模型本身。",
            style = MaterialTheme.typography.bodySmall
        )
        Text(
            "视角：默认 3D 斜视角（带透视纵深），单指旋转、双指缩放、双指拖动平移，可 360° 自由看全过程——不是固定俯视。",
            style = MaterialTheme.typography.bodySmall
        )
    }
}

@Composable
fun True3DView(
    model: DemoModel,
    params: SnapshotStateMap<String, Double>,
    progress: Float,
    playing: Boolean,
    flags: True3DDisplayFlags = True3DDisplayFlags(),
    resetNonce: Int = 0
) {
    var rendererRef by remember { mutableStateOf<True3DRenderer?>(null) }
    var lastResetNonce by remember { mutableStateOf(0) }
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
                var lastMidX = 0f; var lastMidY = 0f
                setOnTouchListener { _, ev ->
                    when (ev.actionMasked) {
                        MotionEvent.ACTION_DOWN -> { lastX = ev.x; lastY = ev.y }
                        MotionEvent.ACTION_POINTER_DOWN -> {
                            lastDist = 0f
                            lastMidX = (ev.getX(0) + ev.getX(1)) / 2
                            lastMidY = (ev.getY(0) + ev.getY(1)) / 2
                        }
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
                                // 双指拖动平移：中点位移换算到相机右方向与世界 Y 方向，
                                // 系数随距离缩放；手指上移 = 场景上移（目标点下移）。
                                val midX = (ev.getX(0) + ev.getX(1)) / 2
                                val midY = (ev.getY(0) + ev.getY(1)) / 2
                                val k = renderer.distance * 0.0016f
                                val dMidX = midX - lastMidX
                                val dMidY = midY - lastMidY
                                val cosAz = cos(renderer.azimuth)
                                val sinAz = sin(renderer.azimuth)
                                renderer.targetOffX += -dMidX * k * cosAz
                                renderer.targetOffZ += dMidX * k * sinAz
                                renderer.targetOffY += dMidY * k
                                lastMidX = midX; lastMidY = midY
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
                it.flags = flags
                if (resetNonce != lastResetNonce) {
                    lastResetNonce = resetNonce
                    it.resetView()
                }
            }
        },
        modifier = Modifier.fillMaxWidth().height(320.dp)
    )
    Text(
        "真 3D（OpenGL ES 自绘）· 单指拖动旋转，双指缩放，双指拖动平移",
        style = MaterialTheme.typography.bodySmall
    )
    True3DReadout(model = model, params = params.toMap(), progress = progress, flags = flags)
    // 复合场数值输入只在坐标系打开时出现（演示空间口径：开着坐标系才输坐标换情况）
    if (model.data.scene == "field3d" && flags.coords) {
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
    if (model.data.scene == "sphere3d" && flags.letters) {
        Text(
            "顶点字母与球心读数见下方实时读数（Android GL 层无 3D 钉住文字，见报告两端差异）。",
            style = MaterialTheme.typography.bodySmall
        )
    }
}

private fun formatTrue3DNum(v: Double): String =
    if (v == v.toLong().toDouble()) v.toLong().toString() else "%.2f".format(v)

@Composable
private fun True3DReadout(
    model: DemoModel,
    params: Map<String, Double>,
    progress: Float,
    flags: True3DDisplayFlags = True3DDisplayFlags()
) {
    // 数值标注关闭：读数面板只留提示行（画面上的数值标签已由 flags 同步隐藏）。
    if (!flags.numbers) {
        Column {
            Text("数值标注已关闭——打开「数值标注」查看实时读数。", style = MaterialTheme.typography.bodyMedium)
        }
        Spacer(Modifier.height(4.dp))
        return
    }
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
                "瞬时速率 v = ${"%.2f".format(spd / 1e5)} ×10⁵ m/s　电场 E = ${"%.0f".format(E)} V/m",
                "注：画面轨迹半径为示意比例（已按 0.8–2.5 场景单位钳制），读数为真实值。"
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
            // v94-groove：时间线驱动的实时读数（与场景同一套数值积分结果）。
            // 注意：OpenGL ES 自绘无 3D 钉住文字，速度标签与共速卡片只能放在这里
            //（iOS SceneKit 版钉在场景里，两端有此差异）。
            val tl = True3DMath.grooveSimulate(p("v0", 8.0), p("m", 1.0), p("M", 3.0), p("Rg", 1.0))
            val time = progress.toDouble() * tl.duration
            val st = tl.stateAt(time)
            val stage = tl.stageIndex(time)
            val stageName = model.data.phases.getOrNull(stage) ?: ""
            val lines = mutableListOf(
                "阶段 ${stage + 1}/7：$stageName",
                "小球初速度 ${"%.1f".format(p("v0", 8.0))} m/s　小球 vₓ = ${"%+.2f".format(st.vx)} m/s　v_y = ${"%+.2f".format(st.vy)} m/s　滑块 V = ${"%+.2f".format(st.V)} m/s",
                "系统动量 p = ${"%.2f".format(p("m", 1.0) * st.vx + p("M", 3.0) * st.V)} kg·m/s（初动量 ${"%.2f".format(p("m", 1.0) * p("v0", 8.0))}，守恒）　滑块位移 Δx = ${"%.2f".format(st.s)} m",
                "— 金色线：球心对地轨迹　— 粉色线：滑块位移　初始位置在标尺 0 处"
            )
            if (stage == 2 || stage == 3) {
                if (tl.hasExit) {
                    lines.add("水平共速：小球水平速度 ${"%.2f".format(st.vx)} m/s / 滑块水平速度 ${"%.2f".format(st.V)} m/s / 水平速度相等，小球继续向上")
                } else {
                    lines.add("弧内最高点·共速：小球水平速度 ${"%.2f".format(st.vx)} m/s / 滑块水平速度 ${"%.2f".format(st.V)} m/s / 竖直速度为零，最大高度 ${"%.2f".format(tl.hMax)} m")
                }
            }
            if (progress >= 0.999f) {
                lines.add("完整对地轨迹·定格回看：末态小球 ${"%+.2f".format(tl.vxFinal)} m/s，滑块 ${"%+.2f".format(tl.vFinal)} m/s")
            }
            lines
        }
        "mitosis3d" -> {
            val m = True3DMath.mitosisReadouts(p("phase", 2.0).toInt())
            listOf(
                "染色体 ${m.chromosomes} 条　染色单体 ${m.chromatids} 条　DNA ${m.dna}",
                "时期：第 ${p("phase", 2.0).toInt() + 1} 期 / 共 5 期"
            )
        }
        "circuit3d" -> {
            val U = p("U", 6.0)
            when (model.data.shape ?: "series") {
                "parallel" -> {
                    val r = True3DMath.parallelReadouts(U, p("R1", 5.0), p("R2", 10.0))
                    listOf(
                        "总电流 I = ${"%.2f".format(r.I)}A　支路 I₁ = ${"%.2f".format(r.I1)}A　I₂ = ${"%.2f".format(r.I2)}A",
                        "各支路电压相等（= U = ${"%.0f".format(U)}V），电流与电阻成反比：I₁/I₂ = R₂/R₁"
                    )
                }
                "ohm" -> {
                    val r = True3DMath.ohmReadouts(U, p("R", 10.0), p("Rh", 5.0))
                    listOf(
                        "电流 I = ${"%.2f".format(r.I)}A　定值电阻两端电压 U_R = ${"%.2f".format(r.V)}V",
                        "I = U/(R+R滑)，滑片移动改变接入电阻，电流与电压同步变化"
                    )
                }
                else -> {
                    val r = True3DMath.seriesReadouts(U, p("R1", 5.0), p("R2", 10.0))
                    listOf(
                        "电流 I = ${"%.2f".format(r.I)}A（处处相等）　U₁ = ${"%.2f".format(r.V1)}V　U₂ = ${"%.2f".format(r.V2)}V",
                        "电压按电阻分配：U₁/U₂ = R₁/R₂，总电阻 R = R₁+R₂ = ${formatTrue3DNum(p("R1", 5.0) + p("R2", 10.0))}Ω"
                    )
                }
            }
        }
        "magnet3d" -> when (model.data.shape ?: "bfield") {
            "lorentz" -> {
                val v5 = p("v", 2.0); val B = p("B", 0.5)
                listOf(
                    "回旋半径 r = ${"%.2f".format(True3DMath.lorentzRadiusCm(v5, B))}cm（示意比例）　周期 T = ${"%.0f".format(True3DMath.protonPeriodNs(B))}ns",
                    "洛伦兹力 f = qvB，方向指向圆心（左手定则：B 向里、v 向右时 F 向上）"
                )
            }
            "em-induction" -> listOf(
                "感应电动势 E = nΔΦ/Δt：匝数 n = ${"%.0f".format(p("n", 100.0))}　ΔB/Δt = ${formatTrue3DNum(p("dBdt", 0.5))}T/s",
                "磁铁插入时磁通量增大、拔出时减小，感应电流方向相反（楞次定律）"
            )
            else -> listOf(
                "距导线 r = ${"%.0f".format(p("r", 5.0))}cm 处 B = ${"%.1f".format(True3DMath.wireB(p("I", 5.0), p("r", 5.0)))}μT",
                "B = μ₀I/(2πr)，方向由安培定则（右手螺旋）判断：电流向上时磁感线俯视为逆时针"
            )
        }
        "lens3d" -> if (model.data.shape == "refraction") {
            val r = True3DMath.refraction(p("theta", 30.0), p("n", 1.5))
            listOf(
                "入射角 θ₁ = ${"%.0f".format(p("theta", 30.0))}°　折射角 θ₂ = ${"%.1f".format(r.theta2Deg)}°　n = ${formatTrue3DNum(p("n", 1.5))}",
                "n = sinθ₁/sinθ₂；临界角 C = ${"%.1f".format(r.critDeg)}°（光密到光疏、入射角 ≥ C 时全反射）"
            )
        } else {
            val r = True3DMath.concaveImage(p("f", 10.0), p("u", 20.0))
            listOf(
                "像距 |v| = ${"%.1f".format(kotlin.math.abs(r.v))}cm（虚像，物同侧）　放大率 m = ${"%.2f".format(r.m)}",
                "凹透镜：像恒为正立、缩小、虚像；1/f = 1/u + 1/v（f 取负值）"
            )
        }
        "drop3d" -> {
            val ff = True3DMath.freefall(p("h", 20.0), p("g", 9.8))
            val t = progress.toDouble() * ff.t
            listOf(
                "下落时间 t = ${"%.2f".format(t)}s / ${"%.2f".format(ff.t)}s　瞬时速度 v = ${"%.1f".format(p("g", 9.8) * t)}m/s",
                "h = ½gt²，v = gt；落地速度 ${"%.1f".format(ff.vLand)}m/s（与质量无关）"
            )
        }
        "efield3d" -> listOf(
            "距 +Q r = ${formatTrue3DNum(p("r", 0.5))}m 处 E = ${"%.0f".format(True3DMath.pointE(p("Q", 2.0), p("r", 0.5)))}kV/m",
            "E = kQ/r²，方向沿径向向外；等势面是以 +Q 为圆心的同心圆"
        )
        else -> if (model.params.isEmpty()) emptyList() else listOf(
            "当前：" + model.params.joinToString("　") { "${it.label}：${formatTrue3DNum(p(it.k, it.def))}" }
        )
    }
    Column {
        lines.forEach { Text(it, style = MaterialTheme.typography.bodyMedium) }
    }
    Spacer(Modifier.height(4.dp))
}
