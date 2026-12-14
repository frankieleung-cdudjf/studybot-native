package com.tifen.review.ui.screens

import android.content.Context
import android.opengl.GLSurfaceView
import android.opengl.Matrix
import android.os.Build
import android.os.PowerManager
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
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshots.SnapshotStateMap
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import com.tifen.review.data.DemoModel
import com.tifen.review.ui.LatexText
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer
import javax.microedition.khronos.egl.EGL10
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.egl.EGLDisplay
import javax.microedition.khronos.opengles.GL10
import kotlin.math.PI
import kotlin.math.acos
import kotlin.math.atan2
import kotlin.math.exp
import kotlin.math.roundToInt
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.math.cosh
import kotlin.math.sinh
import kotlinx.serialization.json.double
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonPrimitive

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
// engine == "scenekit" 的模型走这里；engine 为空的地理 2D 模型继续走 2D Canvas（个数以 demo-packs 实测为准）。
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

    /** 凹透镜成像（f 取负值；带符号约定：m = +|v|/u，正立为正）：v = uf/(u−f)，恒为正立缩小虚像。 */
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

    // v9.5 Lane 2 Batch 3/4 公式集（与 iOS True3D / 校验脚本同一套公式）。
    fun newtonAcc(F: Double, m: Double): Double = if (m > 0) F / m else 0.0
    data class UaccResult(val v: Double, val x: Double)
    fun uacc(v0: Double, a: Double, t: Double): UaccResult =
        UaccResult(v0 + a * t, v0 * t + 0.5 * a * t * t)
    fun friction(mu: Double, m: Double): Double = mu * m * G
    data class ImpulseResult(val I: Double, val dv: Double)
    fun impulse(F: Double, dt: Double, m: Double): ImpulseResult =
        ImpulseResult(F * dt, if (m > 0) F * dt / m else 0.0)
    fun hookeForce(k: Double, x: Double): Double = k * x
    data class MechEnergyResult(val v: Double, val E: Double)
    fun mechEnergy(m: Double, h: Double): MechEnergyResult =
        MechEnergyResult(sqrt(2 * G * h), m * G * h)
    fun carnotEta(TH: Double, TC: Double): Double = if (TH > 0) 1 - TC / TH else 0.0
    fun idealGasP(n: Double, T: Double, vL: Double): Double =
        if (vL > 0) n * 8.314 * T / vL else 0.0
    fun soundLambda(f: Double): Double = if (f > 0) 340 / f else 0.0
    data class StandingResult(val lambda: Double, val f: Double)
    fun standingWave(L: Double, n: Double, v: Double = 100.0): StandingResult =
        if (n > 0) StandingResult(2 * L / n, n * v / (2 * L)) else StandingResult(0.0, 0.0)
    fun interferenceDx(L: Double, lam: Double, d: Double): Double = if (d > 0) L * lam / d else 0.0
    fun dopplerF(f0: Double, vs: Double, v: Double = 340.0): Double =
        if (v - vs != 0.0) f0 * v / (v - vs) else 0.0
    data class HarmonicResult(val omega: Double, val vmax: Double)
    fun harmonic(T: Double, A: Double): HarmonicResult {
        val w = if (T > 0) 2 * PI / T else 0.0
        return HarmonicResult(w, A * w)
    }
    data class CentripetalResult(val F: Double, val v: Double)
    fun centripetal(m: Double, w: Double, r: Double): CentripetalResult = CentripetalResult(m * w * w * r, w * r)
    fun keplerPeriod(aAU: Double): Double = sqrt(aAU * aAU * aAU)
    fun satelliteV(hKm: Double): Double = sqrt(3.986e14 / ((6371 + hKm) * 1000)) / 1000
    fun buoyancy(rho: Double, vCm3: Double): Double = rho * vCm3 * G * 1e-3
    fun pressure(F: Double, S: Double): Double = if (S > 0) F / S else 0.0
    data class CapacitorResult(val Q: Double, val eMJ: Double)
    fun capacitor(cUF: Double, U: Double): CapacitorResult = CapacitorResult(cUF * U, 0.5 * cUF * U * U / 1000)
    fun transformerU2(U1: Double, N1: Double, N2: Double): Double = if (N1 > 0) U1 * N2 / N1 else 0.0
    fun acEff(Em: Double): Double = Em / sqrt(2.0)
    data class PowerResult(val P: Double, val I: Double)
    fun power(U: Double, R: Double): PowerResult = if (R > 0) PowerResult(U * U / R, U / R) else PowerResult(0.0, 0.0)
    /** 凸透镜成像（带符号约定：u、v 取正值距离；m = −v/u，倒立为负、正立为正）：v = uf/(u−f)（u>f 时为实像）。 */
    data class ConvexResult(val v: Double, val m: Double)
    fun convexImage(f: Double, u: Double): ConvexResult {
        if (u == f) return ConvexResult(Double.POSITIVE_INFINITY, 0.0)
        val v = u * f / (u - f)
        return ConvexResult(v, -v / u)
    }
    fun photoEk(nu14: Double, wEv: Double): Double = nu14 * 1e14 * 4.136e-15 - wEv
    fun decayN(N0: Double, t: Double, tHalf: Double): Double =
        if (tHalf > 0) N0 * 0.5.pow(t / tHalf) else 0.0
    fun pendulumT(L: Double): Double = 2 * PI * sqrt(L / G)
    fun doubleslitDx(l: Double, lamNm: Double, dMm: Double): Double =
        if (dMm > 0) l * lamNm * 1e-9 / (dMm * 1e-3) * 1000 else 0.0
    data class CollisionResult(val v1p: Double, val v2p: Double, val dEk: Double)
    fun collision(m1: Double, m2: Double, v1: Double, mode: Double): CollisionResult {
        val s = m1 + m2
        return if (mode < 0.5) {
            CollisionResult((m1 - m2) / s * v1, 2 * m1 / s * v1, 0.0)
        } else {
            val V = m1 * v1 / s
            CollisionResult(V, V, 0.5 * m1 * v1 * v1 - 0.5 * s * V * V)
        }
    }
    fun solidVolume(shape: String, a: Double, b: Double, c: Double, R: Double, r: Double, h: Double): Double =
        when (shape) {
            "tetra" -> sqrt(2.0) / 12 * a * a * a
            "octa" -> sqrt(2.0) / 3 * a * a * a
            "cone" -> PI * r * r * h / 3
            "cylinder" -> PI * r * r * h
            "sphere" -> 4 / 3 * PI * r * r * r
            "frustum" -> PI * h * (R * R + R * r + r * r) / 3
            "cuboid" -> a * b * c
            "prism-tri" -> sqrt(3.0) / 4 * a * a * h
            "prism-hex" -> 3 * sqrt(3.0) / 2 * a * a * h
            "pyramid-tri" -> sqrt(3.0) / 4 * a * a * h / 3
            "pyramid-quad" -> a * a * h / 3
            else -> 0.0
        }
    /** 分子 CPK 配色（元素 → RGB）。 */
    fun cpkColor(el: String): FloatArray = when (el) {
        "H" -> floatArrayOf(1f, 1f, 1f)
        "C" -> floatArrayOf(0.25f, 0.25f, 0.25f)
        "O" -> floatArrayOf(1f, 0.2f, 0.2f)
        "N" -> floatArrayOf(0.2f, 0.35f, 1f)
        "Cl" -> floatArrayOf(0.2f, 0.85f, 0.2f)
        "S" -> floatArrayOf(1f, 0.85f, 0.2f)
        "P" -> floatArrayOf(1f, 0.55f, 0.1f)
        else -> floatArrayOf(0.6f, 0.6f, 0.6f)
    }
    fun cpkRadius(el: String): Float = when (el) {
        "H" -> 0.22f
        "C" -> 0.34f
        "O" -> 0.32f
        "N" -> 0.32f
        "Cl" -> 0.42f
        "S" -> 0.42f
        "P" -> 0.42f
        else -> 0.34f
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
    // v9.6 Lane 2 Batch 5/6/7 纯函数（与 iOS True3D 同口径）
    data class LatticeInfo(val a: String, val coord: Int, val cell: String, val rho: String)
    fun latticeInfo(shape: String): LatticeInfo = when (shape) {
        "nacl" -> LatticeInfo("563 pm", 6, "Na⁺ 4、Cl⁻ 4", "2.16 g/cm³")
        "kcl" -> LatticeInfo("629 pm", 6, "K⁺ 4、Cl⁻ 4", "1.98 g/cm³")
        "cao" -> LatticeInfo("481 pm", 6, "Ca²⁺ 4、O²⁻ 4", "3.34 g/cm³")
        "mgo" -> LatticeInfo("421 pm", 6, "Mg²⁺ 4、O²⁻ 4", "3.58 g/cm³")
        "fe2o3" -> LatticeInfo("a=503 pm、c=1375 pm", 6, "Fe³⁺:O²⁻ = 2:3", "5.26 g/cm³")
        "caco3" -> LatticeInfo("方解石", 6, "Ca²⁺:CO₃²⁻ = 1:1", "2.71 g/cm³")
        "graphite" -> LatticeInfo("层间距 335 pm", 3, "层内 C—C 142 pm", "2.26 g/cm³")
        "crystal" -> LatticeInfo("CsCl 412 pm / 金刚石 357 pm", 8, "CsCl 配位 8；金刚石配位 4", "3.99 / 3.51 g/cm³")
        else -> LatticeInfo("—", 6, "—", "—")
    }
    data class GasResult(val h2: Double, val o2: Double)
    fun electrolysisGas(progress: Double, current: Double): GasResult {
        val total = current * progress
        return GasResult(2 * total / 3, total / 3)
    }
    fun normalPDF(x: Double, mu: Double, sigma: Double): Double {
        if (sigma <= 0) return 0.0
        val z = (x - mu) / sigma
        return exp(-z * z / 2) / (sigma * sqrt(2 * PI))
    }
    fun factorial(n: Int): Double = if (n <= 1) 1.0 else (2..n).fold(1.0) { acc, i -> acc * i }
    fun binomialPMF(n: Int, k: Int, p: Double): Double {
        if (n < 0 || k < 0 || k > n || p < 0 || p > 1) return 0.0
        return factorial(n) / (factorial(k) * factorial(n - k)) * p.pow(k) * (1 - p).pow(n - k)
    }
    fun geoSum(a1: Double, q: Double, n: Int): Double {
        if (n <= 0) return 0.0
        if (kotlin.math.abs(q - 1) < 1e-9) return a1 * n
        return a1 * (1 - q.pow(n)) / (1 - q)
    }
    fun arithSum(a1: Double, d: Double, n: Int): Double = n * (2 * a1 + (n - 1) * d) / 2
    data class MeiosisResult(val chrom: Int, val chromatids: Int)
    fun meiosisCounts(phase: Int): MeiosisResult = when (phase) {
        0, 1, 2 -> MeiosisResult(46, 92)
        3, 4 -> MeiosisResult(23, 46)
        5 -> MeiosisResult(46, 0)
        else -> MeiosisResult(23, 0)
    }
    fun bloodTypeCross(father: Int, mother: Int): String {
        val genes = listOf(listOf("IA", "IA"), listOf("IA", "i"), listOf("IB", "IB"), listOf("IB", "i"), listOf("i", "i"))
        if (father !in genes.indices || mother !in genes.indices) return "—"
        val counts = mutableMapOf<String, Int>()
        for (g1 in genes[father]) for (g2 in genes[mother]) {
            val pair = listOf(g1, g2).sorted().joinToString("")
            counts[pair] = (counts[pair] ?: 0) + 1
        }
        fun pheno(g: String): String = when {
            g.contains("IA") && g.contains("IB") -> "AB"
            g.contains("IA") -> "A"
            g.contains("IB") -> "B"
            else -> "O"
        }
        val ph = mutableMapOf<String, Int>()
        for ((g, c) in counts) ph[pheno(g)] = (ph[pheno(g)] ?: 0) + c
        return ph.toSortedMap().map { (k, v) -> "${k}型 $v/4" }.joinToString("、")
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
    val kind: String = "model",
    // B0 PBR-lite：逐顶点法线（线条为 null，走自发光）；roughness<0 时按 alpha 推断材质预设，
    // 与 iOS mat()/benchMaterial 同名同参（glass .08/0、liquid .15/0、plastic .42/.12）。
    val normals: FloatArray? = null,
    val roughness: Float = -1f,
    val metalness: Float = 0f,
    val emissive: Float = 0f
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

// v11 发热优化：几何细节缩放（热降档时调低）。同一时刻只有一个 GLSurfaceView
// （DemoScreen 全屏时卸载内联视口），全局一份即可；新视图创建时按当前热状态重设。
private object True3DQuality {
    @Volatile var detailScale: Float = 1f
    fun scaled(base: Int, min: Int): Int =
        max(min, (base * detailScale).roundToInt())
}

private class MeshBuilder {
    val tris = ArrayList<Float>()
    val normals = ArrayList<Float>() // B0：与 tris 逐点对应的法线
    private fun pushN(n: FloatArray) {
        val l = sqrt(n[0] * n[0] + n[1] * n[1] + n[2] * n[2])
        if (l < 1e-9f) { normals.add(0f); normals.add(1f); normals.add(0f) }
        else { normals.add(n[0] / l); normals.add(n[1] / l); normals.add(n[2] / l) }
    }
    fun tri(a: FloatArray, b: FloatArray, c: FloatArray) {
        // 平面法线（盒/填充面）：叉积定方向，与绕序一致
        val ux = b[0] - a[0]; val uy = b[1] - a[1]; val uz = b[2] - a[2]
        val vx = c[0] - a[0]; val vy = c[1] - a[1]; val vz = c[2] - a[2]
        val n = floatArrayOf(uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx)
        tris.addAll(a.toList()); tris.addAll(b.toList()); tris.addAll(c.toList())
        pushN(n); pushN(n); pushN(n)
    }
    /** 带逐顶点法线的三角形（球/柱/环/杆平滑着色）。 */
    fun triN(a: FloatArray, na: FloatArray, b: FloatArray, nb: FloatArray,
             c: FloatArray, nc: FloatArray) {
        tris.addAll(a.toList()); tris.addAll(b.toList()); tris.addAll(c.toList())
        pushN(na); pushN(nb); pushN(nc)
    }

    fun sphere(cx: Float, cy: Float, cz: Float, r: Float, lat: Int = 18, lon: Int = 28) {
        // v11：默认 24×36→18×28 降几何预算，热降档再按 detailScale 缩
        val latEff = True3DQuality.scaled(lat, 6)
        val lonEff = True3DQuality.scaled(lon, 8)
        for (i in 0 until latEff) {
            val t0 = PI * i / latEff; val t1 = PI * (i + 1) / latEff
            for (j in 0 until lonEff) {
                val p0 = 2 * PI * j / lonEff; val p1 = 2 * PI * (j + 1) / lonEff
                fun pt(t: Double, p: Double) = floatArrayOf(
                    (cx + r * sin(t) * cos(p)).toFloat(),
                    (cy + r * cos(t)).toFloat(),
                    (cz + r * sin(t) * sin(p)).toFloat()
                )
                val a = pt(t0, p0); val b = pt(t0, p1); val c = pt(t1, p1); val d = pt(t1, p0)
                fun nrm(q: FloatArray) = floatArrayOf(q[0] - cx, q[1] - cy, q[2] - cz)
                triN(a, nrm(a), b, nrm(b), c, nrm(c)); triN(a, nrm(a), c, nrm(c), d, nrm(d))
            }
        }
    }

    fun cylinder(
        cx: Float, cy: Float, cz: Float, rTop: Float, rBottom: Float, h: Float, seg: Int = 28
    ) {
        val segEff = True3DQuality.scaled(seg, 8)
        val y0 = cy - h / 2; val y1 = cy + h / 2
        for (i in 0 until segEff) {
            val a0 = 2 * PI * i / segEff; val a1 = 2 * PI * (i + 1) / segEff
            fun pt(r: Float, y: Float, a: Double) = floatArrayOf(
                (cx + r * cos(a)).toFloat(), y, (cz + r * sin(a)).toFloat()
            )
            val b0 = pt(rBottom, y0, a0); val b1 = pt(rBottom, y0, a1)
            val t0 = pt(rTop, y1, a0); val t1 = pt(rTop, y1, a1)
            // 侧面法线含锥度斜率分量
            val slope = if (h > 1e-6f) (rBottom - rTop) / h else 0f
            fun sn(a: Double) = floatArrayOf(cos(a).toFloat(), slope, sin(a).toFloat())
            triN(b0, sn(a0), b1, sn(a1), t1, sn(a1)); triN(b0, sn(a0), t1, sn(a1), t0, sn(a0))
            // 底盖 / 顶盖
            triN(floatArrayOf(cx, y0, cz), floatArrayOf(0f, -1f, 0f),
                 b1, floatArrayOf(0f, -1f, 0f), b0, floatArrayOf(0f, -1f, 0f))
            triN(floatArrayOf(cx, y1, cz), floatArrayOf(0f, 1f, 0f),
                 t0, floatArrayOf(0f, 1f, 0f), t1, floatArrayOf(0f, 1f, 0f))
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

    /** 圆环（口沿/铁环）：规格约定环在 XY 平面，旋转由调用方模型矩阵完成。 */
    fun torus(ringR: Float, pipeR: Float, seg: Int = 24, tub: Int = 8) {
        val segEff = True3DQuality.scaled(seg, 10)
        val tubEff = True3DQuality.scaled(tub, 5)
        fun pt(u: Double, v: Double) = floatArrayOf(
            ((ringR + pipeR * cos(v)) * cos(u)).toFloat(),
            ((ringR + pipeR * cos(v)) * sin(u)).toFloat(),
            (pipeR * sin(v)).toFloat()
        )
        for (i in 0 until segEff) {
            val u0 = 2 * PI * i / segEff; val u1 = 2 * PI * (i + 1) / segEff
            for (j in 0 until tubEff) {
                val v0 = 2 * PI * j / tubEff; val v1 = 2 * PI * (j + 1) / tubEff
                fun tn(u: Double, v: Double) = floatArrayOf(
                    (cos(v) * cos(u)).toFloat(), (cos(v) * sin(u)).toFloat(), sin(v).toFloat())
                triN(pt(u0, v0), tn(u0, v0), pt(u1, v0), tn(u1, v0), pt(u1, v1), tn(u1, v1))
                triN(pt(u0, v0), tn(u0, v0), pt(u1, v1), tn(u1, v1), pt(u0, v1), tn(u0, v1))
            }
        }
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
        val seg = True3DQuality.scaled(8, 5) // v11：10→8 段，热降档再缩
        fun offN(t: Double) = floatArrayOf(
            (cos(t) * uxn + sin(t) * vxn).toFloat(),
            (cos(t) * uyn + sin(t) * vyn).toFloat(),
            (cos(t) * uzn + sin(t) * vzn).toFloat())
        for (i in 0 until seg) {
            val a0 = 2 * PI * i / seg; val a1 = 2 * PI * (i + 1) / seg
            fun ring(t: Double, s: Float): FloatArray {
                val ox = ((cos(t) * uxn + sin(t) * vxn) * r).toFloat()
                val oy = ((cos(t) * uyn + sin(t) * vyn) * r).toFloat()
                val oz = ((cos(t) * uzn + sin(t) * vzn) * r).toFloat()
                return floatArrayOf(mx + dx / 2 * s + ox, my + dy / 2 * s + oy, mz + dz / 2 * s + oz)
            }
            triN(ring(a0, -1f), offN(a0), ring(a1, -1f), offN(a1), ring(a1, 1f), offN(a1))
            triN(ring(a0, -1f), offN(a0), ring(a1, 1f), offN(a1), ring(a0, 1f), offN(a0))
            // B0 端盖（此前空心管，审计 §2.1）
            val dirN = floatArrayOf(dx / len, dy / len, dz / len)
            val negN = floatArrayOf(-dirN[0], -dirN[1], -dirN[2])
            triN(a, negN, ring(a1, -1f), negN, ring(a0, -1f), negN)
            triN(b, dirN, ring(a0, 1f), dirN, ring(a1, 1f), dirN)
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
    // B0 手势惯性：松手角速度（rad/s），onDrawFrame 在 GL 线程衰减积分
    var velAzimuth: Float = 0f
    var velElevation: Float = 0f
    var targetOffX: Float = 0f
    var targetOffY: Float = 0f
    var targetOffZ: Float = 0f

    /** 恢复默认机位（方位角/俯仰角/距离/平移偏移全清零；圆槽距离 12.5f）。 */
    fun resetView() {
        azimuth = 0.6f
        elevation = 0.44f
        distance = when (model?.data?.scene) {
            "groove3d" -> 12.5f
            "chembench3d" -> 13.5f // 化学标杆装置横向展开，拉远保证整套入画
            else -> 11f
        }
        targetOffX = 0f; targetOffY = 0f; targetOffZ = 0f
        velAzimuth = 0f; velElevation = 0f
    }

    private var program = 0
    private var uMvp = 0
    private var uModel = 0
    private var uColor = 0
    private var uRoughness = 0
    private var uMetalness = 0
    private var uEmissive = 0
    private var uCamPos = 0
    private var uGround = 0
    private var uBlobCenter = 0
    private var uBlobRadius = 0
    private var aPos = 0
    private var aNormal = 0
    // v9.87 复核发现2：playT 死字段已删（播放统一由 progress 单数据源驱动）
    private var lastModelId: String? = null
    // v11 发热优化：帧率上限（默认约 60fps，热降档 30/20fps）。GL 线程 sleep 节流，
    // 不占 UI 线程；120Hz 屏此前连续渲染可冲 120fps，是全屏发热闪退主因之一。
    @Volatile var frameIntervalNs: Long = 16_666_667L
    private var lastFrameStartNs: Long = 0L
    // v11 场景缓存：buildScene 是 model/params/progress/flags 的纯函数（无系统时间），
    // 静止/暂停/转视角时复用几何，不再每帧全量重建（CPU 发热大头）。
    private var cachedDraws: List<Draw>? = null
    private var cachedKey: String? = null
    private var lastTime = System.nanoTime()
    private val proj = FloatArray(16)
    private val view = FloatArray(16)

    private fun p(k: String, def: Double): Double = params[k] ?: def

    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        // B0 PBR-lite（审计 §4.3-2）：此前片段着色器纯色输出、零光照（§2.1）。
        // GGX 直接光（主光+青色轮廓光，与 iOS 三光源同向）+ 半球环境漫反射 +
        // 解析环境反射（程序化渐变+主光窗，模拟 iOS IBL 环境图）+ ACES 色调映射。
        // uGround=1 时同一程序画承影地面：接触阴影贴片 + 地面网格（INVENTORY §1.2）。
        val vs = """
            attribute vec3 aPos; attribute vec3 aNormal;
            uniform mat4 uMVP; uniform mat4 uModel;
            varying vec3 vWorld; varying vec3 vNormal;
            void main(){
                vec4 wp = uModel * vec4(aPos, 1.0);
                vWorld = wp.xyz;
                vNormal = mat3(uModel[0].xyz, uModel[1].xyz, uModel[2].xyz) * aNormal;
                gl_Position = uMVP * vec4(aPos, 1.0);
            }
        """.trimIndent()
        val fs = """
            precision highp float;
            uniform vec4 uColor; uniform float uRoughness; uniform float uMetalness;
            uniform float uEmissive; uniform vec3 uCamPos;
            uniform float uGround; uniform vec3 uBlobCenter; uniform vec2 uBlobRadius;
            varying vec3 vWorld; varying vec3 vNormal;
            const float PI = 3.14159265;
            vec3 aces(vec3 x){ return clamp((x*(2.51*x+0.03))/(x*(2.43*x+0.59)+0.14), 0.0, 1.0); }
            float ggxD(float nDotH, float rough){
                float a = rough*rough; float a2 = a*a;
                float d = nDotH*nDotH*(a2-1.0)+1.0;
                return a2/(PI*d*d);
            }
            float smithG(float nDotV, float nDotL, float rough){
                float k = rough*rough*0.5;
                return (nDotL/(nDotL*(1.0-k)+k)) * (nDotV/(nDotV*(1.0-k)+k));
            }
            void main(){
                if (uGround > 0.5) {
                    vec2 q = (vWorld.xz - uBlobCenter.xz) / uBlobRadius;
                    float shadow = (1.0 - smoothstep(0.25, 1.0, length(q))) * 0.52;
                    vec2 f = abs(fract(vWorld.xz) - 0.5);
                    float grid = smoothstep(0.46, 0.5, max(f.x, f.y));
                    float fade = 1.0 - smoothstep(4.0, 15.0, length(vWorld.xz - uBlobCenter.xz));
                    float a = clamp(shadow + grid * 0.10 * fade, 0.0, 0.62);
                    vec3 col = mix(vec3(0.45, 0.65, 0.75), vec3(0.0), clamp(shadow*2.2, 0.0, 1.0));
                    gl_FragColor = vec4(col, a);
                    return;
                }
                vec3 base = pow(uColor.rgb, vec3(2.2)); // sRGB -> 线性
                if (uEmissive > 0.5) { gl_FragColor = vec4(uColor.rgb, uColor.a); return; }
                vec3 N = normalize(vNormal);
                vec3 V = normalize(uCamPos - vWorld);
                if (dot(N, V) < 0.0) N = -N; // 双面（玻璃内壁/薄片背面）
                float rough = clamp(uRoughness, 0.04, 1.0);
                float metal = clamp(uMetalness, 0.0, 1.0);
                vec3 F0 = mix(vec3(0.04), base, metal);
                vec3 col = vec3(0.0);
                // 主光（与 iOS key 同向）+ 轮廓光
                for (int i = 0; i < 2; i++) {
                    vec3 L = i == 0 ? normalize(vec3(0.55, 0.82, 0.46))
                                    : normalize(vec3(-0.65, 0.37, -0.55));
                    vec3 lc = i == 0 ? vec3(1.0, 0.98, 0.94) * 2.6
                                     : vec3(0.5, 0.83, 0.87) * 0.9;
                    vec3 H = normalize(L + V);
                    float nDotL = max(dot(N, L), 0.0);
                    float nDotV = max(dot(N, V), 0.001);
                    float nDotH = max(dot(N, H), 0.0);
                    float vDotH = max(dot(V, H), 0.0);
                    vec3 F = F0 + (1.0 - F0) * pow(1.0 - vDotH, 5.0);
                    vec3 spec = ggxD(nDotH, rough) * smithG(nDotV, nDotL, rough) * F
                                / max(4.0 * nDotV * nDotL, 0.001);
                    vec3 kd = (1.0 - F) * (1.0 - metal);
                    col += (kd * base / PI + spec) * lc * nDotL;
                }
                // 环境：半球漫反射 + 解析反射（渐变 + 主光窗亮斑）
                vec3 hemi = mix(vec3(0.05, 0.07, 0.09), vec3(0.16, 0.26, 0.38), N.y * 0.5 + 0.5);
                col += hemi * base * (1.0 - metal) * 1.15;
                vec3 R = reflect(-V, N);
                vec3 env = mix(vec3(0.05, 0.08, 0.11), vec3(0.20, 0.34, 0.48), R.y * 0.5 + 0.5);
                env += vec3(0.10, 0.35, 0.42) * pow(max(dot(R, normalize(vec3(-0.8, 0.2, -0.4))), 0.0), 6.0);
                float winPow = mix(6.0, 220.0, pow(1.0 - rough, 2.0));
                env += vec3(1.0) * pow(max(dot(R, normalize(vec3(0.55, 0.82, 0.46))), 0.0), winPow) * 1.6;
                float fres = pow(1.0 - max(dot(N, V), 0.0), 5.0);
                vec3 envF = F0 + (max(vec3(1.0 - rough), F0) - F0) * fres;
                col += env * envF * (0.35 + 0.65 * metal + 0.45 * (1.0 - rough));
                col = pow(aces(col * 1.05), vec3(1.0 / 2.2));
                float alpha = uColor.a;
                if (alpha < 0.999) alpha = clamp(alpha + fres * 0.38 * (1.0 - alpha), 0.0, 1.0); // 玻璃菲涅尔边缘
                gl_FragColor = vec4(col, alpha);
            }
        """.trimIndent()
        fun shader(type: Int, src: String): Int {
            val sh = android.opengl.GLES20.glCreateShader(type)
            android.opengl.GLES20.glShaderSource(sh, src)
            android.opengl.GLES20.glCompileShader(sh)
            return sh
        }
        program = android.opengl.GLES20.glCreateProgram()
        android.opengl.GLES20.glAttachShader(program, shader(android.opengl.GLES20.GL_VERTEX_SHADER, vs))
        android.opengl.GLES20.glAttachShader(program, shader(android.opengl.GLES20.GL_FRAGMENT_SHADER, fs))
        android.opengl.GLES20.glLinkProgram(program)
        uMvp = android.opengl.GLES20.glGetUniformLocation(program, "uMVP")
        uModel = android.opengl.GLES20.glGetUniformLocation(program, "uModel")
        uColor = android.opengl.GLES20.glGetUniformLocation(program, "uColor")
        uRoughness = android.opengl.GLES20.glGetUniformLocation(program, "uRoughness")
        uMetalness = android.opengl.GLES20.glGetUniformLocation(program, "uMetalness")
        uEmissive = android.opengl.GLES20.glGetUniformLocation(program, "uEmissive")
        uCamPos = android.opengl.GLES20.glGetUniformLocation(program, "uCamPos")
        uGround = android.opengl.GLES20.glGetUniformLocation(program, "uGround")
        uBlobCenter = android.opengl.GLES20.glGetUniformLocation(program, "uBlobCenter")
        uBlobRadius = android.opengl.GLES20.glGetUniformLocation(program, "uBlobRadius")
        aPos = android.opengl.GLES20.glGetAttribLocation(program, "aPos")
        aNormal = android.opengl.GLES20.glGetAttribLocation(program, "aNormal")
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
        // v11 帧率节流：距上一帧不足 frameIntervalNs 就在 GL 线程睡足差额
        val frameStart = System.nanoTime()
        if (lastFrameStartNs != 0L) {
            val waitNs = frameIntervalNs - (frameStart - lastFrameStartNs)
            if (waitNs > 0) {
                try {
                    Thread.sleep(waitNs / 1_000_000L, (waitNs % 1_000_000L).toInt())
                } catch (_: InterruptedException) {
                    Thread.currentThread().interrupt()
                }
            }
        }
        lastFrameStartNs = System.nanoTime()
        val now = lastFrameStartNs
        val dt = ((now - lastTime) / 1e9).toFloat().coerceIn(0f, 0.1f)
        lastTime = now
        val m0 = model ?: return
        // v9.87：渲染器不再自带 playT 循环（与进程滑杆/读数脱节，点播放滑杆不动）；
        // 播放由详情页统一推进 progress 单数据源，场景/滑杆/读数全部同步。
        val effProgress = progress
        // B0 手势惯性积分（GL 线程）：松手后角速度指数衰减
        if (velAzimuth != 0f || velElevation != 0f) {
            azimuth += velAzimuth * dt
            elevation = (elevation + velElevation * dt).coerceIn(-1.45f, 1.45f)
            val decay = kotlin.math.exp(-3.2f * dt)
            velAzimuth *= decay; velElevation *= decay
            if (kotlin.math.abs(velAzimuth) < 0.01f) velAzimuth = 0f
            if (kotlin.math.abs(velElevation) < 0.01f) velElevation = 0f
        }
        android.opengl.GLES20.glClear(
            android.opengl.GLES20.GL_COLOR_BUFFER_BIT or android.opengl.GLES20.GL_DEPTH_BUFFER_BIT
        )
        val m = m0
        // 切入圆槽时拉远相机、抬高注视点（平台横跨 x −4.2…3.4、空中最高点约 2.5 m）
        if (m.id != lastModelId) {
            lastModelId = m.id
            if (m.data.scene == "groove3d") distance = 12.5f
            if (m.data.scene in setOf("chembench3d", "biobench3d", "physbench3d", "mathbench3d", "mol-explorer3d")) distance = 13.5f
        }
        val targetX = (if (m.data.scene == "groove3d") 0.1f else 0f) + targetOffX
        val targetY = (when (m.data.scene) {
            "groove3d" -> 1.0f
            "chembench3d", "biobench3d", "physbench3d", "mathbench3d", "mol-explorer3d" -> 1.55f
            else -> 0.7f
        }) + targetOffY
        val targetZ = targetOffZ
        val eye = floatArrayOf(
            (distance * cos(elevation) * sin(azimuth)) + targetX,
            (distance * sin(elevation) + targetY),
            (distance * cos(elevation) * cos(azimuth)) + targetZ
        )
        Matrix.setLookAtM(view, 0, eye[0], eye[1], eye[2], targetX, targetY, targetZ, 0f, 1f, 0f)
        // v9.4 Lane D 显示控制：纯模型时坐标系与轨迹/箭头全隐藏，只剩模型本体；
        // 否则坐标系按 coords 开关隐藏（字母/数值是读数面板的事，GL 层无 3D 文字）。
        val sceneKey = m.id + "|" + effProgress + "|" + params + "|" + flags +
            "|" + True3DQuality.detailScale
        val scene = if (sceneKey == cachedKey) cachedDraws!! else
            buildScene(m, effProgress).also { cachedDraws = it; cachedKey = sceneKey }
        val draws = scene.filter { d ->
            when {
                flags.pure -> d.kind == "model"
                d.kind == "coords" -> flags.coords
                else -> true
            }
        }
        android.opengl.GLES20.glUseProgram(program)
        android.opengl.GLES20.glUniform3f(uCamPos, eye[0], eye[1], eye[2])
        val vp = FloatArray(16)
        Matrix.multiplyMM(vp, 0, proj, 0, view, 0)
        fun drawOne(d: Draw) {
            val mvp = FloatArray(16)
            Matrix.multiplyMM(mvp, 0, vp, 0, d.model, 0)
            android.opengl.GLES20.glUniformMatrix4fv(uMvp, 1, false, mvp, 0)
            android.opengl.GLES20.glUniformMatrix4fv(uModel, 1, false, d.model, 0)
            android.opengl.GLES20.glUniform4f(uColor, d.color[0], d.color[1], d.color[2], d.alpha)
            // 材质推断（roughness<0）：玻璃/液体/塑料预设与 iOS 同参
            val rough = if (d.roughness >= 0f) d.roughness
                        else if (d.alpha < 0.55f) 0.08f else if (d.alpha < 1f) 0.15f else 0.42f
            val metal = if (d.roughness >= 0f) d.metalness else if (d.alpha < 1f) 0f else 0.12f
            android.opengl.GLES20.glUniform1f(uRoughness, rough)
            android.opengl.GLES20.glUniform1f(uMetalness, metal)
            android.opengl.GLES20.glUniform1f(uEmissive, d.emissive)
            android.opengl.GLES20.glUniform1f(uGround, 0f)
            val buf: FloatBuffer = ByteBuffer.allocateDirect(d.verts.size * 4)
                .order(ByteOrder.nativeOrder()).asFloatBuffer()
            buf.put(d.verts).position(0)
            android.opengl.GLES20.glEnableVertexAttribArray(aPos)
            android.opengl.GLES20.glVertexAttribPointer(aPos, 3, android.opengl.GLES20.GL_FLOAT, false, 0, buf)
            val nrm = d.normals
            if (nrm != null && nrm.size == d.verts.size) {
                val nbuf: FloatBuffer = ByteBuffer.allocateDirect(nrm.size * 4)
                    .order(ByteOrder.nativeOrder()).asFloatBuffer()
                nbuf.put(nrm).position(0)
                android.opengl.GLES20.glEnableVertexAttribArray(aNormal)
                android.opengl.GLES20.glVertexAttribPointer(aNormal, 3, android.opengl.GLES20.GL_FLOAT, false, 0, nbuf)
            } else {
                android.opengl.GLES20.glDisableVertexAttribArray(aNormal)
                android.opengl.GLES20.glVertexAttrib3f(aNormal, 0f, 1f, 0f)
            }
            android.opengl.GLES20.glDrawArrays(d.mode, 0, d.verts.size / 3)
            android.opengl.GLES20.glDisableVertexAttribArray(aPos)
            android.opengl.GLES20.glDisableVertexAttribArray(aNormal)
        }
        // B0 承影地面：按模型本体包围盒定地面高度/阴影椭圆（接触阴影+网格，uGround 模式）
        run {
            var minX = Float.MAX_VALUE; var maxX = -Float.MAX_VALUE
            var minY = Float.MAX_VALUE
            var minZ = Float.MAX_VALUE; var maxZ = -Float.MAX_VALUE
            for (d in draws) {
                if (d.kind != "model" || d.mode != android.opengl.GLES20.GL_TRIANGLES) continue
                var i = 0
                while (i + 2 < d.verts.size) {
                    val x = d.verts[i] + d.model[12]
                    val y = d.verts[i + 1] + d.model[13]
                    val z = d.verts[i + 2] + d.model[14]
                    if (x < minX) minX = x; if (x > maxX) maxX = x
                    if (y < minY) minY = y
                    if (z < minZ) minZ = z; if (z > maxZ) maxZ = z
                    i += 9 // 抽样每 3 顶点，够定包围盒
                }
            }
            if (minY != Float.MAX_VALUE) {
                val groundY = (minY - 0.01f).coerceIn(-2.6f, 0.05f)
                val cx = (minX + maxX) / 2; val cz = (minZ + maxZ) / 2
                val rx = max((maxX - minX) / 2 * 1.15f, 1.2f)
                val rz = max((maxZ - minZ) / 2 * 1.15f, 1.2f)
                val ext = 16f
                val quad = floatArrayOf(
                    cx - ext, groundY, cz - ext, cx + ext, groundY, cz - ext, cx + ext, groundY, cz + ext,
                    cx - ext, groundY, cz - ext, cx + ext, groundY, cz + ext, cx - ext, groundY, cz + ext
                )
                android.opengl.GLES20.glDepthMask(false)
                android.opengl.GLES20.glUniform1f(uGround, 1f)
                // 阴影中心沿主光反向偏移（光自右上前方来，影落左后）
                android.opengl.GLES20.glUniform3f(uBlobCenter, cx - 0.35f, groundY, cz - 0.3f)
                android.opengl.GLES20.glUniform2f(uBlobRadius, rx, rz)
                val g = Draw(quad, android.opengl.GLES20.GL_TRIANGLES,
                             floatArrayOf(0f, 0f, 0f), 1f, kind = "b0-ground")
                val mvp = FloatArray(16)
                Matrix.multiplyMM(mvp, 0, vp, 0, g.model, 0)
                android.opengl.GLES20.glUniformMatrix4fv(uMvp, 1, false, mvp, 0)
                android.opengl.GLES20.glUniformMatrix4fv(uModel, 1, false, g.model, 0)
                val buf: FloatBuffer = ByteBuffer.allocateDirect(quad.size * 4)
                    .order(ByteOrder.nativeOrder()).asFloatBuffer()
                buf.put(quad).position(0)
                android.opengl.GLES20.glEnableVertexAttribArray(aPos)
                android.opengl.GLES20.glVertexAttribPointer(aPos, 3, android.opengl.GLES20.GL_FLOAT, false, 0, buf)
                android.opengl.GLES20.glDisableVertexAttribArray(aNormal)
                android.opengl.GLES20.glVertexAttrib3f(aNormal, 0f, 1f, 0f)
                android.opengl.GLES20.glDrawArrays(android.opengl.GLES20.GL_TRIANGLES, 0, 6)
                android.opengl.GLES20.glDisableVertexAttribArray(aPos)
                android.opengl.GLES20.glDepthMask(true)
            }
        }
        // 不透明先画（写深度）；半透明按质心距相机远→近排序且不写深度（审计 §2.1/§4.3-4）
        fun centroidDist2(d: Draw): Float {
            var sx = 0f; var sy = 0f; var sz = 0f; var n = 0
            var i = 0
            while (i + 2 < d.verts.size) {
                sx += d.verts[i]; sy += d.verts[i + 1]; sz += d.verts[i + 2]; n++
                i += 27
            }
            if (n == 0) return 0f
            val dx = sx / n + d.model[12] - eye[0]
            val dy = sy / n + d.model[13] - eye[1]
            val dz = sz / n + d.model[14] - eye[2]
            return dx * dx + dy * dy + dz * dz
        }
        val opaque = draws.filter { it.alpha >= 1f }
        val translucent = draws.filter { it.alpha < 1f }
            .sortedByDescending { centroidDist2(it) }
        for (d in opaque) drawOne(d)
        android.opengl.GLES20.glDepthMask(false)
        for (d in translucent) drawOne(d)
        android.opengl.GLES20.glDepthMask(true)
    }

    // ---- 场景搭建（与 iOS True3DViews 同一参数口径） ----

    private fun triDraw(
        verts: FloatArray, normals: FloatArray?, color: FloatArray, alpha: Float = 1f,
        kind: String = "model", model: FloatArray = identityMatrix(),
        roughness: Float = -1f, metalness: Float = 0f, emissive: Float = 0f
    ) = Draw(verts, android.opengl.GLES20.GL_TRIANGLES, color, alpha, model, kind,
             normals, roughness, metalness, emissive)

    /** B0 材质预设（与 iOS benchMaterial 同名同参）：返回 (roughness, metalness, emissive)。 */
    private fun b0Mat(mat: String, type: String = ""): Triple<Float, Float, Float> {
        // v10 flame 降级：只保留锥形真火焰/细杆轨迹，实体降 plastic（与 iOS 一致）
        val effective = if (mat == "flame" && type != "cone" && type != "rod") "plastic" else mat
        return when (effective) {
            "glass" -> Triple(0.08f, 0f, 0f)
            "liquid" -> Triple(0.10f, 0f, 0f)
            "metal" -> Triple(0.22f, 0.9f, 0f)
            "rubber" -> Triple(0.9f, 0f, 0f)
            "ceramic" -> Triple(0.30f, 0f, 0f)
            "flame", "gas" -> Triple(0.5f, 0f, 1f)
            else -> Triple(0.42f, 0.05f, 0f) // plastic
        }
    }

    private fun lineDraw(
        pts: List<FloatArray>, color: FloatArray, kind: String = "model"
    ): Draw {
        val flat = FloatArray(pts.size * 3)
        pts.forEachIndexed { i, p -> flat[i * 3] = p[0]; flat[i * 3 + 1] = p[1]; flat[i * 3 + 2] = p[2] }
        return Draw(flat, android.opengl.GLES20.GL_LINE_STRIP, color, 1f, kind = kind, emissive = 1f) // B0 轨迹/场线自发光
    }

    private fun sphereDraw(
        c: FloatArray, r: Float, color: FloatArray, alpha: Float = 1f, kind: String = "model"
    ): Draw {
        val b = MeshBuilder(); b.sphere(c[0], c[1], c[2], r)
        return triDraw(b.tris.toFloatArray(), b.normals.toFloatArray(), color, alpha, kind)
    }

    /** 低分段小球（螺钉 / 金色包边 / 标记点；每帧重建场景时省三角数）。 */
    private fun beadDraw(
        c: FloatArray, r: Float, color: FloatArray, alpha: Float = 1f, kind: String = "model"
    ): Draw {
        val b = MeshBuilder(); b.sphere(c[0], c[1], c[2], r, lat = 8, lon = 12)
        return triDraw(b.tris.toFloatArray(), b.normals.toFloatArray(), color, alpha, kind)
    }

    private fun buildScene(m: DemoModel, effProgress: Float): List<Draw> {
        val base = when (m.data.scene) {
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
            // v9.5 Lane 2 Batch 3/4
            "track3d" -> buildTrack(m, effProgress)
            "piston3d" -> buildPiston(m, effProgress)
            "wave3d" -> buildWave(m, effProgress)
            "orbit3d" -> buildOrbit(m, effProgress)
            "vessel3d" -> buildVessel(m, effProgress)
            "decay3d" -> buildDecay(m, effProgress)
            "pendulum3d" -> buildPendulum(m, effProgress)
            "doubleslit3d" -> buildDoubleslit(m, effProgress)
            "collision3d" -> buildCollision(m, effProgress)
            "solid3d" -> buildSolid(m, effProgress)
            "mol3d" -> buildMol(m)
            // v9.6 Lane 2 Batch 5/6/7：晶格 / 烧杯 / 电解 / 工业流程 / 数学曲线 / 生物
            "lattice3d" -> buildLattice(m)
            "beaker3d" -> buildBeaker(m, effProgress)
            "electro3d" -> buildElectro(m, effProgress)
            "chembench3d", "biobench3d", "physbench3d", "mathbench3d", "mol-explorer3d" ->
                buildChemBench(m, effProgress) // 通用 bench 解释器 B1/B6/B3/B45/B7/B8
            "plant3d" -> buildPlant(m, effProgress)
            "curve3d" -> buildCurve(m, effProgress)
            "bio3d" -> buildBio(m, effProgress)
            else -> emptyList()
        }
        return base + buildProgressOverlay(m, effProgress)
    }

    /**
     * v9.87 进程动态层（与 iOS buildProgressOverlay 同口径）：审计发现
     * 110/185 个模型场景不引用 progress（curve51/bio19/mol17/lattice8/
     * piston5/sphere4/efield2/vessel2/decay1/doubleslit1，solid 本端亦静态）。
     * 按场景类别叠加随 progress 连续变化的现象，kind=fx 纯模型时隐藏，
     * 360° 旋转缩放/标注开关照常：化学气泡上升+沉淀增厚+气体逸出+离子流；
     * 数学动点描迹+截面扫掠；生物粒子螺旋流动；物理分子/电荷/光子/衰变等。
     * （安卓 GL 层无 3D 文字，身份标注在读数面板与 iOS 端呈现。）
     */
    private fun buildProgressOverlay(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // BENCHMARK-3D：7 标杆动态在各自 builder 内真实实现，通用 overlay 悬空点对它们是假动态，跳过
        if ((m.data.shape ?: "") in setOf("centripetal", "em-induction", "dna",
                "photosynthesis", "conic-section", "cube-section")) return out
        if (m.data.scene in setOf("chembench3d", "biobench3d", "physbench3d", "mathbench3d", "mol-explorer3d")) return out // bench 粒子/动画已在定义内
        val t = effProgress.toDouble()
        fun frac(x: Double) = x - kotlin.math.floor(x)
        val gold = floatArrayOf(1f, 0.79f, 0.24f)
        val cyan = floatArrayOf(0.3f, 0.85f, 1f)
        val red = floatArrayOf(1f, 0.36f, 0.36f)
        val white = floatArrayOf(1f, 1f, 1f)
        fun dot(x: Double, y: Double, z: Double, r: Float, c: FloatArray, alpha: Float = 1f) {
            out += beadDraw(floatArrayOf(x.toFloat(), y.toFloat(), z.toFloat()), r, c, alpha, "fx")
        }
        when (m.data.scene) {
            "beaker3d", "reaction3d", "electro3d", "plant3d" -> {
                for (i in 0 until 10) {
                    val a = i * 2.4
                    dot(0.62 * cos(a), 0.25 + frac(t * 1.6 + i / 10.0) * 1.9, 0.62 * sin(a), 0.065f, white, 0.8f)
                }
                val sedH = (0.04 + t * 0.34).toFloat()
                val mb = MeshBuilder(); mb.cylinder(0f, sedH / 2 + 0.02f, 0f, 1.02f, 1.02f, sedH)
                out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), floatArrayOf(0.95f, 0.62f, 0.2f), 0.9f, "fx")
                for (i in 0 until 6) {
                    val a = i * 1.7
                    dot(0.45 * cos(a), 2.55 + frac(t * 1.2 + i / 6.0) * 0.95, 0.45 * sin(a), 0.07f, cyan, 0.75f)
                }
                for (i in 0 until 5) {
                    dot(-1.0 + frac(t * 1.4 + i / 5.0) * 2.0, 1.15, 0.78, 0.055f, cyan)
                }
            }
            "mol3d", "lattice3d" -> {
                for (i in 0 until 6) {
                    val a = (t * 2 + i / 6.0) * 2 * PI
                    dot(1.65 * cos(a), 0.55 * sin(a), 1.65 * sin(a), 0.07f, cyan)
                }
                for (i in 0 until 4) dot(-1.5 + frac(t + i / 4.0) * 3.0, -1.35, 0.6, 0.08f, gold)
            }
            "curve3d" -> {
                val shape = m.data.shape ?: "func"
                val sc = 0.42
                var px = -5 + 10 * t; var py = 0.0
                when {
                    shape == "func" -> {
                        py = (m.data.expr?.let { ExprEval.eval(it, px, params) } ?: 0.0)
                            .coerceIn(-6.0, 6.0)
                    }
                    shape.contains("ellipse") -> {
                        val a = p("a", 3.0); val b = p("b", 2.0); val th = t * 2 * PI
                        px = a * cos(th); py = b * sin(th)
                        val c = sqrt(max(a * a - b * b, 0.0))
                        out += lineDraw(listOf(
                            floatArrayOf((-c * sc).toFloat(), 0f, 0f),
                            floatArrayOf((px * sc).toFloat(), (py * sc).toFloat(), 0f)), gold, "fx")
                        out += lineDraw(listOf(
                            floatArrayOf((c * sc).toFloat(), 0f, 0f),
                            floatArrayOf((px * sc).toFloat(), (py * sc).toFloat(), 0f)), gold, "fx")
                    }
                    shape.contains("circle") || shape.contains("chord") || shape.contains("tangent") -> {
                        val r = p("r", 2.0); val th = t * 2 * PI
                        px = p("a", 0.0) + r * cos(th); py = p("b", 0.0) + r * sin(th)
                    }
                    shape.contains("parabola") -> {
                        val pp = max(p("p", 2.0), 0.2); val u = -4 + 8 * t
                        when {
                            shape.contains("left") -> { px = -u * u / (2 * pp); py = u }
                            shape.contains("right") -> { px = u * u / (2 * pp); py = u }
                            shape.contains("down") -> { px = u; py = -u * u / (2 * pp) }
                            else -> { px = u; py = u * u / (2 * pp) }
                        }
                    }
                    shape.contains("hyperbola") -> {
                        val a = p("a", 2.0); val b = p("b", 2.0); val u = -1.6 + 3.2 * t
                        px = a * cosh(u); py = b * sinh(u)
                    }
                    else -> {
                        out += lineDraw(listOf(
                            floatArrayOf((px * sc).toFloat(), -2.6f, 0f),
                            floatArrayOf((px * sc).toFloat(), 2.6f, 0f)), gold, "fx")
                        py = 2.2 * sin(t * 2 * PI)
                    }
                }
                dot(px * sc, py * sc, 0.12, 0.13f, red)
            }
            "solid3d", "sphere3d" -> {
                val y = 0.25 + t * 2.1
                val mb = MeshBuilder(); mb.box(0f, y.toFloat(), 0f, 3.4f, 0.04f, 3.4f)
                out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), gold, 0.35f, "fx")
                val th = t * 2 * PI
                dot(1.45 * cos(th), y, 1.45 * sin(th), 0.11f, red)
            }
            "bio3d", "mitosis3d" -> {
                for (i in 0 until 12) {
                    val f = frac(t * 1.3 + i / 12.0)
                    val a = f * 4 * PI
                    dot(1.15 * cos(a), -1.2 + f * 3.0, 1.15 * sin(a), 0.075f,
                        if (i % 2 == 0) gold else cyan)
                }
            }
            "piston3d" -> {
                for (i in 0 until 12) {
                    val a = i * 2.4
                    val y = 0.3 + frac(t * (1.1 + (i % 3) * 0.35) + i / 12.0) * 1.7
                    dot(-1.2 + 0.62 * cos(a + t * 3), y, 0.62 * sin(a + t * 3), 0.07f,
                        floatArrayOf(1f, 0.6f, 0.3f))
                }
            }
            "efield3d", "field3d", "magnet3d", "circuit3d" -> {
                for (i in 0 until 6) {
                    val f = frac(t * 1.5 + i / 6.0)
                    dot(-2.2 + f * 4.4, 0.9 * sin(f * 2 * PI), 0.85, 0.07f, cyan)
                }
            }
            "vessel3d" -> {
                for (i in 0 until 8) {
                    val a = i * 2.4
                    dot(0.55 * cos(a), 0.35 + frac(t * 1.4 + i / 8.0) * 1.15, 0.55 * sin(a),
                        0.06f, cyan, 0.8f)
                }
            }
            "decay3d" -> {
                val alive = max(1, ((1 - t) * 16).toInt())
                for (i in 0 until alive) {
                    dot(-1.9 + (i % 4) * 0.42, 2.15 + (i / 4) * 0.42, 0.7, 0.11f,
                        floatArrayOf(1f, 0.5f, 0.25f))
                }
            }
            "doubleslit3d", "lens3d", "wave3d" -> {
                for (i in 0 until 7) {
                    val f = frac(t * 1.6 + i / 7.0)
                    dot(-2.4 + f * 4.8, 0.55 * sin(f * 6 * PI), 0.8, 0.065f, gold)
                }
            }
            "track3d", "orbit3d", "drop3d", "pendulum3d", "collision3d", "groove3d" -> {
                dot(-2.3 + t * 4.6, 2.55, 0.9, 0.09f, gold)
                out += lineDraw(listOf(
                    floatArrayOf(-2.3f, 2.55f, 0.9f),
                    floatArrayOf((-2.3 + t * 4.6).toFloat(), 2.55f, 0.9f)), gold, "fx")
            }
            else -> {}
        }
        return out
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
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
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
                out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), solid, 0.85f)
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
                out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), solid, 0.85f)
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
                out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), solid, 0.85f)
                val s = True3DMath.cylConeSphere(shape, r, h); R = s.R; rIn = s.rIn
            }
            else -> { // frustum
                val shape = p("shape", 0.0); val Rb = p("R", 2.0); val rt = p("r", 1.0); val h = p("h", 3.0)
                val f = True3DMath.frustumSphere(Rb, rt, h)
                if (shape < 0.5) {
                    val mb = MeshBuilder()
                    mb.cylinder(0f, (h * 0.9f / 2).toFloat(), 0f, (rt * 0.9).toFloat(), (Rb * 0.9).toFloat(), (h * 0.9).toFloat())
                    out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), solid, 0.85f)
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
        // v9.9 Lane D 复核返工：rot（视角旋转）滑杆原先不读；现对全部 Draw 叠加绕 Y 轴旋转矩阵
        // （与 iOS buildSphere 的 eulerAngles 同口径；球心在 Y 轴上，旋转后位置不变；默认 rot=0 时为单位阵）。
        val rotDeg = p("rot", 0.0).toFloat()
        return if (rotDeg == 0f) out else out.map { it.copy(model = matMul(rotMatrix(ry = rotDeg), it.model)) }
    }

    private fun buildReaction(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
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
        out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), floatArrayOf(1f, 1f, 1f), 0.14f)
        val liquidH = 0.6f + 1.6f * effProgress
        val ml = MeshBuilder()
        ml.cylinder(0f, liquidH / 2, 0f, 1.0f, 1.0f, liquidH)
        out += triDraw(ml.tris.toFloatArray(), ml.normals.toFloatArray(), liquidColor, 0.8f)
        // v9.7 Lane 4 复核返工：步骤②③承诺调 T/p/c/I/ore/m/V 能看到效果，但原来只读 prog，
        // 其余滑杆拖了画面纹丝不动。现按模型给速率因子 rate（示意，与 iOS 同口径），驱动气泡数；
        // 安卓无 3D 文字，效果文字由读数区（true3DReadouts 的 reaction3d 分支）呈现。
        val rate: Double = when (m.id) {
            "chem-rxn-haber-3d" -> {
                val t = p("T", 400.0); val pr = p("p", 10.0)
                maxOf(0.2, 1.3 - t / 1000) * minOf(1.4, 0.5 + pr / 10)
            }
            "chem-rxn-sulfuric-3d" -> {
                val t = p("T", 450.0); val c = p("c", 1.0)
                0.3 + exp(-((t - 450) / 250).pow(2)) * minOf(c / 2, 1.0)
            }
            "chem-rxn-chloralkali-3d" -> {
                val i = p("I", 2.0); val c = p("c", 1.0)
                minOf(2.0, 0.4 + i * 0.4 + c * 0.2)
            }
            "chem-rxn-iron-3d" -> {
                val t = p("T", 1500.0); val ore = p("ore", 2.0)
                minOf(2.0, 0.4 + (t - 1200) / 1500 + ore * 0.2)
            }
            "chem-rxn-ammonia-3d" -> {
                val t = p("T", 200.0); val mm = p("m", 10.0)
                minOf(2.0, 0.4 + t / 400 + mm / 25)
            }
            else -> { // chem-rxn-ethylene-3d
                val v = p("V", 20.0)
                minOf(2.0, 0.5 + v / 25)
            }
        }
        val bubbleCount = (effProgress * 12 * rate).toInt()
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
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(2.6f)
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
            out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), chromColor)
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
        out += triDraw(gb.tris.toFloatArray(), gb.normals.toFloatArray(), floatArrayOf(0.16f, 0.22f, 0.26f))
        val rb2 = MeshBuilder()
        rb2.box(-0.4f, 0.008f, 1.08f, 7.0f, 0.015f, 0.16f)
        out += triDraw(rb2.tris.toFloatArray(), rb2.normals.toFloatArray(), floatArrayOf(0.05f, 0.08f, 0.11f))
        val tb = MeshBuilder()
        for (k in 0..14) tb.box(-3.4f + k * 0.5f, 0.02f, 1.08f, 0.02f, 0.02f, 0.10f)
        out += triDraw(tb.tris.toFloatArray(), tb.normals.toFloatArray(), floatArrayOf(1f, 1f, 1f))
        // 初始位置标记（竖杆；“初始位置”文字见读数面板）
        val mb = MeshBuilder()
        mb.rod(floatArrayOf(True3DMath.GROOVE_X0.toFloat(), 0f, 0.9f),
            floatArrayOf(True3DMath.GROOVE_X0.toFloat(), 0.35f, 0.9f), 0.015f)
        out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), floatArrayOf(1f, 1f, 1f))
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
        out += triDraw(bb.tris.toFloatArray(), bb.normals.toFloatArray(), teal)
        // 顶部银色盖板
        val cb = MeshBuilder()
        cb.box(s + R.toFloat() + 0.08f, R.toFloat() + 0.06f, 0f, 0.26f, 0.12f, 0.94f)
        out += triDraw(cb.tris.toFloatArray(), cb.normals.toFloatArray(), floatArrayOf(0.75f, 0.78f, 0.82f))
        // 竖直背板（深色）+ 螺钉（小球，低分段）
        val pb = MeshBuilder()
        pb.box(s + R.toFloat() + 0.10f, R.toFloat() / 2, 0.47f, 0.14f, (R - 0.1).toFloat(), 0.04f)
        out += triDraw(pb.tris.toFloatArray(), pb.normals.toFloatArray(), darkPlate)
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
            out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), copper)
        }
        return out
    }

    /** 电阻：陶瓷圆柱（沿 x 放置）+ 色环。 */
    private fun resistorDraws(cx: Float, cy: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val mb = MeshBuilder()
        mb.cylinder(0f, 0f, 0f, 0.16f, 0.16f, 0.7f)
        out += triDraw(
            mb.tris.toFloatArray(), mb.normals.toFloatArray(), floatArrayOf(0.85f, 0.65f, 0.4f),
            model = matMul(translateMatrix(cx, cy, 0f), rotMatrix(rz = 90f))
        )
        for (dx in listOf(-0.18f, 0f, 0.18f)) {
            val bb = MeshBuilder()
            bb.cylinder(0f, 0f, 0f, 0.165f, 0.165f, 0.05f)
            out += triDraw(
                bb.tris.toFloatArray(), bb.normals.toFloatArray(), floatArrayOf(0.2f, 0.2f, 0.2f),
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
        out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), floatArrayOf(0.75f, 0.55f, 0.2f))
        val cap = MeshBuilder()
        cap.cylinder(cx, cy + 0.62f, 0f, 0.12f, 0.12f, 0.16f)
        out += triDraw(cap.tris.toFloatArray(), cap.normals.toFloatArray(), floatArrayOf(0.8f, 0.8f, 0.8f))
        return out
    }

    /** 电表：表盘圆柱（面向相机）+ 指针（按 frac 偏转 −40°…+40°）。 */
    private fun meterDraws(cx: Float, cy: Float, frac: Double): List<Draw> {
        val out = ArrayList<Draw>()
        val dial = MeshBuilder()
        dial.cylinder(0f, 0f, 0f, 0.34f, 0.34f, 0.1f)
        out += triDraw(
            dial.tris.toFloatArray(), dial.normals.toFloatArray(), floatArrayOf(0.92f, 0.92f, 0.92f),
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
            needle.tris.toFloatArray(), needle.normals.toFloatArray(), floatArrayOf(1f, 0.2f, 0.2f), model = needleModel
        )
        return out
    }

    /** 开关：断口 + 闭合闸刀。 */
    private fun switchDraws(cx: Float, cy: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val b1 = MeshBuilder(); b1.box(cx - 0.28f, cy, 0f, 0.1f, 0.3f, 0.1f)
        out += triDraw(b1.tris.toFloatArray(), b1.normals.toFloatArray(), floatArrayOf(0.8f, 0.8f, 0.8f))
        val b2 = MeshBuilder(); b2.box(cx + 0.28f, cy, 0f, 0.1f, 0.3f, 0.1f)
        out += triDraw(b2.tris.toFloatArray(), b2.normals.toFloatArray(), floatArrayOf(0.8f, 0.8f, 0.8f))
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


    // BENCHMARK-3D 精细化标杆小工具（共享定义 shared-data/demo-packs/benchmark-3d-spec.json，与 iOS 同口径）
    /** 虚线段（隐藏棱/准线/轴线/投影）：短杆分段，间隔留空。 */
    private fun dashedDraws(a: FloatArray, b: FloatArray, color: FloatArray, kind: String = "fx"): List<Draw> {
        val out = ArrayList<Draw>()
        val dx = b[0] - a[0]; val dy = b[1] - a[1]; val dz = b[2] - a[2]
        val len = sqrt(dx * dx + dy * dy + dz * dz)
        if (len < 1e-6f) return out
        var d = 0f
        while (d < len) {
            val e = minOf(d + 0.11f, len)
            val mb = MeshBuilder()
            mb.rod(
                floatArrayOf(a[0] + dx * d / len, a[1] + dy * d / len, a[2] + dz * d / len),
                floatArrayOf(a[0] + dx * e / len, a[1] + dy * e / len, a[2] + dz * e / len), 0.018f
            )
            out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), color, 1f, kind)
            d = e + 0.07f
        }
        return out
    }

    /** 发光轨迹：粗杆折线（GL 无光照，亮色粗线即辉光观感）。 */
    private fun glowDraws(pts: List<FloatArray>, color: FloatArray, r: Float = 0.035f): List<Draw> {
        val out = ArrayList<Draw>()
        for (i in 0 until pts.size - 1) {
            val mb = MeshBuilder(); mb.rod(pts[i], pts[i + 1], r)
            out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), color, 1f, "fx")
        }
        return out
    }

    /** 多边形填充（截面）：质心扇形三角化。 */
    private fun polygonDraws(pts: List<FloatArray>, color: FloatArray, alpha: Float = 0.5f): List<Draw> {
        if (pts.size < 3) return emptyList()
        val c = floatArrayOf(
            pts.map { it[0] }.average().toFloat(),
            pts.map { it[1] }.average().toFloat(),
            pts.map { it[2] }.average().toFloat()
        )
        val mb = MeshBuilder()
        for (i in pts.indices) mb.tri(c, pts[i], pts[(i + 1) % pts.size])
        return listOf(triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), color, alpha, "fx"))
    }

    // ---- 电路 3D：串联 / 并联 / 欧姆定律实验 ----
    private fun buildCircuit(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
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
                        ring.tris.toFloatArray(), ring.normals.toFloatArray(), floatArrayOf(0.7f, 0.7f, 0.75f),
                        model = matMul(
                            translateMatrix(-0.8f + i * 0.2f, 1.6f, 0f), rotMatrix(rz = 90f)
                        )
                    )
                }
                val sliderX = (-0.8 + 0.8 * (1 - Rh / 20.0)).toFloat()
                val sl = MeshBuilder(); sl.box(sliderX, 1.6f, 0f, 0.1f, 0.42f, 0.1f)
                out += triDraw(sl.tris.toFloatArray(), sl.normals.toFloatArray(), floatArrayOf(1f, 0.79f, 0.24f))
                out += resistorDraws(1.0f, 1.6f)
                out += meterDraws(0f, -1.6f, res.I / 1.5)
                out += wireDraws(listOf(floatArrayOf(0.55f, 1.6f, 0f), floatArrayOf(0.55f, 2.35f, 0f)))
                out += wireDraws(listOf(floatArrayOf(1.45f, 1.6f, 0f), floatArrayOf(1.45f, 2.35f, 0f)))
                out += wireDraws(listOf(floatArrayOf(0.55f, 2.35f, 0f), floatArrayOf(1.45f, 2.35f, 0f)))
                out += meterDraws(1.0f, 2.35f, res.V / 6.0)
                out += electronDraws(loop, effProgress, 8)
            }
            "capacitor" -> {
                val C = p("C", 100.0); val prog = p("prog", 50.0) / 100
                // 两极板（竖直）+ 介质 + 充放电电路
                for ((px, _) in listOf(-0.55f to 0, 0.55f to 1)) {
                    val plate = MeshBuilder(); plate.box(px, 0f, 0f, 0.12f, 2.0f, 1.4f)
                    out += triDraw(plate.tris.toFloatArray(), plate.normals.toFloatArray(), floatArrayOf(0.75f, 0.78f, 0.82f))
                }
                val diel = MeshBuilder(); diel.box(0f, 0f, 0f, 0.98f, 1.7f, 1.2f)
                out += triDraw(diel.tris.toFloatArray(), diel.normals.toFloatArray(), floatArrayOf(0.6f, 0.8f, 0.9f), alpha = 0.3f)
                val nDots = (prog * 8).toInt()
                for (i in 0 until nDots) {
                    out += beadDraw(
                        floatArrayOf(-0.45f, (-0.8 + (i % 4) * 0.5).toFloat(), if (i < 4) 0.5f else -0.5f),
                        0.06f, floatArrayOf(1f, 0.85f, 0.3f)
                    )
                }
                out += wireDraws(listOf(floatArrayOf(-0.55f, -1f, 0f), floatArrayOf(-2.6f, -1f, 0f),
                    floatArrayOf(-2.6f, 1.6f, 0f), floatArrayOf(0.55f, 1.6f, 0f), floatArrayOf(0.55f, 1f, 0f)))
                out += batteryDraws(-2.6f, 0.3f)
                out += meterDraws(0f, 1.6f, prog)
            }
            "transformer" -> {
                val N1 = p("N1", 200.0); val N2 = p("N2", 400.0); val U1 = p("U1", 110.0)
                val U2 = True3DMath.transformerU2(U1, N1, N2)
                // 闭合铁芯（矩形框）+ 原副线圈（短圆柱环）
                for (q in listOf(
                    floatArrayOf(-1.6f, 0f, 0.35f, 3.0f), floatArrayOf(1.6f, 0f, 0.35f, 3.0f),
                    floatArrayOf(0f, 1.5f, 3.55f, 0.35f), floatArrayOf(0f, -1.5f, 3.55f, 0.35f)
                )) {
                    val bar = MeshBuilder(); bar.box(q[0], q[1], 0f, q[2], q[3], 0.35f)
                    out += triDraw(bar.tris.toFloatArray(), bar.normals.toFloatArray(), floatArrayOf(0.45f, 0.48f, 0.52f))
                }
                for ((cx, n) in listOf(-1.6f to (N1 / 50).toInt(), 1.6f to (N2 / 50).toInt())) {
                    for (i in 0 until min(n, 8)) {
                        val ring = MeshBuilder()
                        ring.cylinder(cx, (-1.0 + i * 0.28).toFloat(), 0f, 0.3f, 0.3f, 0.07f)
                        out += triDraw(
                            ring.tris.toFloatArray(), ring.normals.toFloatArray(), floatArrayOf(0.85f, 0.6f, 0.25f),
                            model = matMul(translateMatrix(cx, (-1.0 + i * 0.28).toFloat(), 0f), rotMatrix(rz = 90f))
                        )
                    }
                }
                out += meterDraws(-1.6f, 2.0f, (U1 / 220).coerceIn(0.0, 1.0))
                out += meterDraws(1.6f, 2.0f, (U2 / 220).coerceIn(0.0, 1.0))
            }
            "ac" -> {
                val f = p("f", 50.0); val Em = p("Em", 220.0)
                // 旋转线圈（矩形框，随进程旋转）+ 磁极 N/S + e-t 正弦曲线
                val ang = effProgress * 2 * PI.toFloat() * 57.2958f
                val coilModel = matMul(translateMatrix(-1.2f, 0.6f, 0f), rotMatrix(rz = ang))
                for (q in listOf(
                    floatArrayOf(-0.9f, 0f, 0.08f, 1.8f), floatArrayOf(0.9f, 0f, 0.08f, 1.8f),
                    floatArrayOf(0f, 0.9f, 1.88f, 0.08f), floatArrayOf(0f, -0.9f, 1.88f, 0.08f)
                )) {
                    val bar = MeshBuilder(); bar.box(0f, 0f, 0f, q[2], q[3], 0.08f)
                    out += triDraw(
                        bar.tris.toFloatArray(), bar.normals.toFloatArray(), floatArrayOf(1f, 0.79f, 0.24f),
                        model = matMul(coilModel, translateMatrix(q[0], q[1], 0f))
                    )
                }
                val nPole = MeshBuilder(); nPole.box(-1.2f, 2.0f, 0f, 0.3f, 1.6f, 0.5f)
                out += triDraw(nPole.tris.toFloatArray(), nPole.normals.toFloatArray(), floatArrayOf(1f, 0.3f, 0.3f))
                val sPole = MeshBuilder(); sPole.box(-1.2f, -0.8f, 0f, 0.3f, 1.6f, 0.5f)
                out += triDraw(sPole.tris.toFloatArray(), sPole.normals.toFloatArray(), floatArrayOf(0.3f, 0.6f, 1f))
                val sine = ArrayList<FloatArray>()
                for (i in 0..40) {
                    val ff = i / 40.0
                    sine += floatArrayOf((0.8 + ff * 2.2).toFloat(), (0.6 + sin(ff * 2 * PI) * 0.8).toFloat(), -0.5f)
                }
                out += lineDraw(sine, floatArrayOf(1f, 0.79f, 0.24f), "fx")
            }
            "power" -> {
                val R = p("R", 10.0)
                val res = True3DMath.power(U, R)
                out += wireDraws(loop)
                out += batteryDraws(-2.6f, 0f)
                out += switchDraws(-1.7f, 1.6f)
                out += resistorDraws(0f, 1.6f)
                out += sphereDraw(floatArrayOf(0f, 1.6f, 0f), (0.2 + min(res.P / 30, 0.4)).toFloat(),
                    floatArrayOf(1f, 0.3f, 0.15f), alpha = (0.35 + min(res.P / 40, 0.5)).toFloat())
                out += meterDraws(0f, -1.6f, res.I / 2.0)
                out += meterDraws(1.6f, -1.6f, U / 24.0)
                out += electronDraws(loop, effProgress, 8)
            }
            "current" -> {
                val R = p("R", 10.0)
                val I = U / R
                out += wireDraws(loop)
                out += batteryDraws(-2.6f, 0f)
                out += switchDraws(-1.7f, 1.6f)
                out += resistorDraws(0.6f, 1.6f)
                out += meterDraws(0f, -1.6f, I / 1.5)
                out += electronDraws(loop, effProgress, 10)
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
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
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
                // BENCHMARK-3D phys-em-induction：磁铁+螺线管(骨架+螺旋绕组)+导线+灵敏电流计
                // 磁感线箭头、感应电流弧箭头随插拔翻转、电子流、E=nSΔB/Δt（S=0.01m²，读数明示）
                val n = p("n", 100.0); val dBdt = p("dBdt", 0.5)
                val emf = n * 0.01 * dBdt
                val prog = effProgress.toDouble()
                val tri = if (prog < 0.5) prog * 2 else 2 - 2 * prog
                val approaching = prog < 0.5
                val magX = -3.3 + 1.7 * tri
                val copper = floatArrayOf(0.85f, 0.6f, 0.25f)
                val cyan = floatArrayOf(0.3f, 0.85f, 1f)
                val gold = floatArrayOf(1f, 0.79f, 0.24f)
                val bench = MeshBuilder(); bench.box(0f, -1.05f, 0f, 7.6f, 0.12f, 2.2f)
                out += triDraw(bench.tris.toFloatArray(), bench.normals.toFloatArray(), floatArrayOf(0.32f, 0.32f, 0.32f))
                val former = MeshBuilder(); former.cylinder(0f, 0f, 0f, 0.52f, 0.52f, 1.7f)
                out += triDraw(former.tris.toFloatArray(), former.normals.toFloatArray(), floatArrayOf(0.9f, 0.9f, 0.9f), 0.22f,
                    model = matMul(translateMatrix(0.75f, 0f, 0f), rotMatrix(rz = 90f)))
                val helix = (0..160).map { i ->
                    val f = i / 160.0; val a = f * 8 * 2 * PI
                    floatArrayOf((f * 1.5).toFloat(), (0.58 * cos(a)).toFloat(), (0.58 * sin(a)).toFloat())
                }
                out += glowDraws(helix, copper, 0.032f)
                for (ex in listOf(-0.05f, 1.55f)) {
                    val fl = MeshBuilder(); fl.cylinder(0f, 0f, 0f, 0.72f, 0.72f, 0.07f)
                    out += triDraw(fl.tris.toFloatArray(), fl.normals.toFloatArray(), floatArrayOf(0.35f, 0.4f, 0.5f),
                        model = matMul(translateMatrix(ex, 0f, 0f), rotMatrix(rz = 90f)))
                }
                val dirSign = if (approaching) 1.0 else -1.0
                for (ringX in listOf(0.35, 0.75, 1.15)) {
                    val a0 = 0.6; val a1 = a0 + dirSign * 1.5
                    out += arrowDraws(
                        floatArrayOf(ringX.toFloat(), (0.72 * cos(a0)).toFloat(), (0.72 * sin(a0)).toFloat()),
                        floatArrayOf(ringX.toFloat(), (0.72 * cos(a1)).toFloat(), (0.72 * sin(a1)).toFloat()),
                        gold) // 感应电流方向
                }
                val magN = MeshBuilder(); magN.box((magX + 0.35).toFloat(), 0f, 0f, 0.7f, 0.5f, 0.5f)
                out += triDraw(magN.tris.toFloatArray(), magN.normals.toFloatArray(), floatArrayOf(0.85f, 0.25f, 0.25f))
                val magS = MeshBuilder(); magS.box((magX - 0.35).toFloat(), 0f, 0f, 0.7f, 0.5f, 0.5f)
                out += triDraw(magS.tris.toFloatArray(), magS.normals.toFloatArray(), floatArrayOf(0.25f, 0.45f, 0.85f))
                out += arrowDraws(floatArrayOf(magX.toFloat(), 0.55f, 0f),
                    floatArrayOf((magX + if (approaching) 0.9 else -0.9).toFloat(), 0.55f, 0f), gold) // 磁铁 v
                for (k in 0 until 5) {
                    val a0 = k * 0.28 - 0.56
                    val arcPts = (0..16).map { i ->
                        val f = i / 16.0
                        floatArrayOf((magX + 0.7 + f * 2.1).toFloat(),
                            (a0 * (1 - f * 0.55) + sin(f * PI) * a0 * 0.4).toFloat(),
                            (a0 * 0.6 * (1 - f)).toFloat())
                    }
                    out += lineDraw(arcPts, cyan, "fx")
                    out += arrowDraws(arcPts[10], arcPts[12], cyan) // B 方向
                }
                out += wireDraws(listOf(floatArrayOf(1.55f, 0.35f, 0f),
                    floatArrayOf(2.55f, 0.35f, 0f), floatArrayOf(2.55f, 1.05f, 0f)))
                out += wireDraws(listOf(floatArrayOf(1.55f, -0.35f, 0f),
                    floatArrayOf(2.55f, -0.35f, 0f), floatArrayOf(2.55f, 0.65f, 0f)))
                for (i in 0 until 6) {
                    val f = (prog * 2 + i / 6.0) % 1.0
                    val ff = if (approaching) f else 1 - f
                    out += beadDraw(floatArrayOf((1.6 + ff * 0.9).toFloat(), 0.35f, 0f), 0.055f, cyan, kind = "fx")
                }
                val deflect = (if (approaching) 1.0 else -1.0) * emf.coerceIn(0.0, 1.0)
                out += meterDraws(2.55f, 1.4f, 0.5 + 0.5 * deflect)
                for (tick in -2..2) {
                    val ta = tick * 0.35
                    out += lineDraw(listOf(
                        floatArrayOf((2.55 + 0.26 * sin(ta)).toFloat(), (1.4 + 0.26 * cos(ta)).toFloat(), 0.08f),
                        floatArrayOf((2.55 + 0.32 * sin(ta)).toFloat(), (1.4 + 0.32 * cos(ta)).toFloat(), 0.08f)),
                        floatArrayOf(0.25f, 0.25f, 0.25f))
                }
            }
            else -> { // bfield：通电直导线磁场（同心圆 + 右手螺旋）
                val I = p("I", 5.0); val rCm = p("r", 5.0)
                // 直导线（竖直铜杆，电流向上）+ 电流箭头
                val wire = MeshBuilder()
                wire.cylinder(0f, 0f, 0f, 0.12f, 0.12f, 4.2f)
                out += triDraw(wire.tris.toFloatArray(), wire.normals.toFloatArray(), floatArrayOf(0.85f, 0.6f, 0.25f))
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
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val shape = m.data.shape ?: "concave"
        val gold = floatArrayOf(1f, 0.79f, 0.24f)
        if (shape == "refraction") {
            val theta1 = p("theta", 30.0); val n = p("n", 1.5)
            val refr = True3DMath.refraction(theta1, n)
            val t1 = theta1 * PI / 180; val t2 = refr.theta2Deg * PI / 180
            // 玻璃半空间（半透明蓝）+ 界面线 + 法线
            val glass = MeshBuilder()
            glass.box(0f, -0.85f, 0f, 6.4f, 1.7f, 0.1f)
            out += triDraw(glass.tris.toFloatArray(), glass.normals.toFloatArray(), floatArrayOf(0.3f, 0.6f, 0.9f), alpha = 0.35f)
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
        if (shape == "lens") {
            val f = p("f", 10.0); val u = p("u", 30.0)
            val img = True3DMath.convexImage(f, u)
            val sc = 0.09
            val uS = (u * sc).toFloat(); val fS = (f * sc).toFloat()
            val vS = (img.v * sc).toFloat()
            val objH = 0.9f
            out += lineDraw(
                listOf(floatArrayOf(-3.4f, 0f, 0f), floatArrayOf(3.4f, 0f, 0f)),
                floatArrayOf(0.8f, 0.8f, 0.8f)
            )
            // 凸透镜体：双凸轮廓挤出（与凹透镜镜像的贝塞尔采样）
            fun quad(p0: Float, p1: Float, p2: Float, t: Double): Float {
                val uu = 1 - t
                return (uu * uu * p0 + 2 * uu * t * p1 + t * t * p2).toFloat()
            }
            val prof = ArrayList<FloatArray>()
            for (i in 0..8) {
                val t = i / 8.0
                prof += floatArrayOf(quad(-0.08f, -0.24f, -0.08f, t), (-1.4 + 2.8 * t).toFloat(), 0f)
            }
            for (i in 0..8) {
                val t = i / 8.0
                prof += floatArrayOf(quad(0.08f, 0.24f, 0.08f, t), (1.4 - 2.8 * t).toFloat(), 0f)
            }
            val lens = MeshBuilder()
            val c0 = floatArrayOf(0f, 0f, 0.15f); val c1 = floatArrayOf(0f, 0f, -0.15f)
            for (i in prof.indices) {
                val a = prof[i]; val b = prof[(i + 1) % prof.size]
                lens.tri(floatArrayOf(a[0], a[1], 0.15f), floatArrayOf(b[0], b[1], 0.15f), c0)
                lens.tri(floatArrayOf(b[0], b[1], -0.15f), floatArrayOf(a[0], a[1], -0.15f), c1)
                lens.tri(floatArrayOf(a[0], a[1], 0.15f), floatArrayOf(a[0], a[1], -0.15f), floatArrayOf(b[0], b[1], -0.15f))
                lens.tri(floatArrayOf(a[0], a[1], 0.15f), floatArrayOf(b[0], b[1], -0.15f), floatArrayOf(b[0], b[1], 0.15f))
            }
            out += triDraw(lens.tris.toFloatArray(), lens.normals.toFloatArray(), floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.55f)
            for (fx in listOf(-fS, fS)) {
                val tick = MeshBuilder(); tick.box(fx, 0f, 0f, 0.02f, 0.22f, 0.02f)
                out += triDraw(tick.tris.toFloatArray(), tick.normals.toFloatArray(), floatArrayOf(1f, 1f, 1f))
            }
            // 物与像
            val candle = MeshBuilder()
            candle.cylinder(-uS, objH / 2, 0f, 0.09f, 0.09f, objH)
            out += triDraw(candle.tris.toFloatArray(), candle.normals.toFloatArray(), floatArrayOf(0.95f, 0.95f, 0.95f))
            out += sphereDraw(floatArrayOf(-uS, objH + 0.1f, 0f), 0.09f, floatArrayOf(1f, 0.6f, 0.15f))
            val imgH = objH * img.m.toFloat()
            val imgCyl = MeshBuilder()
            imgCyl.cylinder(vS, imgH / 2, 0f, 0.07f, 0.07f, imgH)
            out += triDraw(imgCyl.tris.toFloatArray(), imgCyl.normals.toFloatArray(), floatArrayOf(1f, 0.6f, 0.3f), alpha = 0.55f)
            // 三条特殊光线：① 平行光 → 过像方焦点 F；② 过物方焦点 F′ → 平行射出；③ 过光心 O 直进
            val topY = objH
            val imgY = if (img.m < 0) -kotlin.math.abs(imgH) else kotlin.math.abs(imgH)
            val slopeOut = (topY / fS).toFloat()
            // ① 平行光 → 过像方焦点 F
            out += lineDraw(listOf(floatArrayOf(-uS, topY, 0f), floatArrayOf(0f, topY, 0f)), gold)
            out += arrowDraws(
                floatArrayOf(0f, topY, 0f),
                floatArrayOf(vS, topY - slopeOut * vS, 0f), gold, "model"
            )
            // ② 过物方焦点 F′ → 平行
            out += lineDraw(listOf(floatArrayOf(-fS, 0f, 0f), floatArrayOf(0f, topY, 0f)), floatArrayOf(1f, 1f, 1f))
            out += lineDraw(listOf(floatArrayOf(0f, topY, 0f), floatArrayOf(vS, topY, 0f)), floatArrayOf(1f, 1f, 1f))
            // ③ 过光心 O 直进：物顶 → 像顶
            out += arrowDraws(floatArrayOf(-uS, topY, 0f), floatArrayOf(vS, imgY, 0f), gold, "model")
            return out
        }
        if (shape == "reflection") {
            val theta = p("theta", 45.0)
            val t = theta * PI / 180
            // 平面镜（竖直面）+ 法线 + 入射/反射光线（等角）
            val mirror = MeshBuilder(); mirror.box(0f, 0f, 0f, 0.08f, 3.2f, 1.6f)
            out += triDraw(mirror.tris.toFloatArray(), mirror.normals.toFloatArray(), floatArrayOf(0.75f, 0.8f, 0.85f), alpha = 0.7f)
            out += lineDraw(
                listOf(floatArrayOf(-1.8f, 0f, 0f), floatArrayOf(1.8f, 0f, 0f)),
                floatArrayOf(0.8f, 0.8f, 0.8f)
            )
            out += arrowDraws(
                floatArrayOf((-2.4 * sin(t)).toFloat(), (2.4 * cos(t)).toFloat(), 0f),
                floatArrayOf(0f, 0f, 0f), gold, "model"
            )
            out += arrowDraws(
                floatArrayOf(0f, 0f, 0f),
                floatArrayOf((2.4 * sin(t)).toFloat(), (2.4 * cos(t)).toFloat(), 0f),
                floatArrayOf(0.5f, 0.8f, 1f), "model"
            )
            return out
        }
        if (shape == "total-reflection") {
            val theta = p("theta", 50.0); val n = p("n", 1.5)
            val refr = True3DMath.refraction(theta, n)
            val t = theta * PI / 180
            val glass = MeshBuilder()
            glass.box(0f, -0.85f, 0f, 6.4f, 1.7f, 0.1f)
            out += triDraw(glass.tris.toFloatArray(), glass.normals.toFloatArray(), floatArrayOf(0.3f, 0.6f, 0.9f), alpha = 0.35f)
            out += lineDraw(
                listOf(floatArrayOf(-3.2f, 0f, 0f), floatArrayOf(3.2f, 0f, 0f)),
                floatArrayOf(1f, 1f, 1f)
            )
            out += lineDraw(
                listOf(floatArrayOf(0f, 2.4f, 0f), floatArrayOf(0f, -1.6f, 0f)),
                floatArrayOf(1f, 1f, 1f)
            )
            val inStart = floatArrayOf((-2.2 * sin(t)).toFloat(), (-2.2 * cos(t)).toFloat(), 0f)
            out += arrowDraws(inStart, floatArrayOf(0f, 0f, 0f), gold, "model")
            if (theta < refr.critDeg) {
                val t2 = refr.theta2Deg * PI / 180
                out += arrowDraws(
                    floatArrayOf(0f, 0f, 0f),
                    floatArrayOf((2.0 * sin(t2)).toFloat(), (2.0 * cos(t2)).toFloat(), 0f),
                    floatArrayOf(0.5f, 0.8f, 1f), "model"
                )
            } else {
                // 全反射：入射角 = 反射角，回到玻璃一侧
                out += arrowDraws(
                    floatArrayOf(0f, 0f, 0f),
                    floatArrayOf((2.2 * sin(t)).toFloat(), (-2.2 * cos(t)).toFloat(), 0f),
                    floatArrayOf(1f, 0.3f, 0.3f), "model"
                )
            }
            // 临界角弧线（θ < θc 时画 θc 弧）
            val crit = refr.critDeg * PI / 180
            val arc = ArrayList<FloatArray>()
            for (i in 0..12) {
                val a = i / 12.0 * crit
                arc += floatArrayOf((-0.7 * sin(a)).toFloat(), (-0.7 * cos(a)).toFloat(), 0f)
            }
            out += lineDraw(arc, floatArrayOf(0.5f, 0.8f, 1f))
            return out
        }
        if (shape == "photoelectric") {
            val nu = p("nu", 8.0); val W = p("W", 2.0)
            val ek = max(0.0, True3DMath.photoEk(nu, W))
            // 光电管（圆柱壳）+ 锌板阴极（金）+ 光子箭头 + 逸出电子小球
            val tube = MeshBuilder()
            tube.cylinder(0f, 0f, 0f, 1.1f, 1.1f, 0.7f)
            out += triDraw(
                tube.tris.toFloatArray(), tube.normals.toFloatArray(), floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.3f,
                model = matMul(translateMatrix(0f, 0f, 0f), rotMatrix(rz = 90f))
            )
            val plate = MeshBuilder(); plate.box(-0.5f, 0f, 0f, 0.1f, 1.8f, 1.2f)
            out += triDraw(plate.tris.toFloatArray(), plate.normals.toFloatArray(), gold)
            for (i in 0 until 5) {
                out += arrowDraws(
                    floatArrayOf(-2.8f, (-0.8 + i * 0.4).toFloat(), 0f),
                    floatArrayOf(-0.55f, (-0.8 + i * 0.4).toFloat(), 0f),
                    floatArrayOf(1f, 0.85f, 0.3f), "fx"
                )
            }
            val nE = if (ek > 0) 5 else 0
            for (i in 0 until nE) {
                val fx = -0.4f + effProgress * 1.6f
                out += beadDraw(
                    floatArrayOf(fx, (-0.6 + i * 0.3).toFloat(), 0f),
                    0.08f, floatArrayOf(0.4f, 0.7f, 1f)
                )
            }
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
            lens.tris.toFloatArray(), lens.normals.toFloatArray(), floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.55f
        )
        // 焦点刻度
        for (fx in listOf(-fS, fS)) {
            val tick = MeshBuilder(); tick.box(fx, 0f, 0f, 0.02f, 0.22f, 0.02f)
            out += triDraw(tick.tris.toFloatArray(), tick.normals.toFloatArray(), floatArrayOf(1f, 1f, 1f))
        }
        // 物：蜡烛（圆柱 + 火焰）+ 虚像（半透明、缩小、正立，同侧）
        val candle = MeshBuilder()
        candle.cylinder(-uS, objH / 2, 0f, 0.09f, 0.09f, objH)
        out += triDraw(candle.tris.toFloatArray(), candle.normals.toFloatArray(), floatArrayOf(0.95f, 0.95f, 0.95f))
        out += sphereDraw(floatArrayOf(-uS, objH + 0.1f, 0f), 0.09f, floatArrayOf(1f, 0.6f, 0.15f))
        val imgH = objH * img.m.toFloat()
        val imgCyl = MeshBuilder()
        imgCyl.cylinder(-vS, imgH / 2, 0f, 0.07f, 0.07f, imgH)
        out += triDraw(imgCyl.tris.toFloatArray(), imgCyl.normals.toFloatArray(), floatArrayOf(1f, 0.6f, 0.3f), alpha = 0.55f)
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
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val h = p("h", 20.0); val gAcc = p("g", 9.8)
        val ff = True3DMath.freefall(h, gAcc)
        val sc = 3.2 / max(h, 1.0)
        // 标尺（左）+ 地面
        val ruler = MeshBuilder()
        ruler.box(-1.3f, 1.6f, 0f, 0.28f, 3.2f, 0.1f)
        out += triDraw(ruler.tris.toFloatArray(), ruler.normals.toFloatArray(), floatArrayOf(0.05f, 0.08f, 0.11f))
        val meters = h.toInt()
        for (k in 0..meters) {
            val y = (k * sc).toFloat()
            val tick = MeshBuilder(); tick.box(-1.3f, y, 0f, 0.3f, 0.02f, 0.12f)
            out += triDraw(tick.tris.toFloatArray(), tick.normals.toFloatArray(), floatArrayOf(1f, 1f, 1f))
        }
        val ground = MeshBuilder()
        ground.box(0.4f, -0.05f, 0f, 4.4f, 0.1f, 1.6f)
        out += triDraw(ground.tris.toFloatArray(), ground.normals.toFloatArray(), floatArrayOf(0.16f, 0.22f, 0.26f))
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
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val shape = m.data.shape ?: "efield"
        if (shape == "efield-lines") {
            val Q = p("Q", 2.0)
            val pos = Q >= 0
            // 中心点电荷（+Q 红、−Q 蓝）+ 径向电场线：正电荷向外辐射，负电荷向内汇聚
            val col = if (pos) floatArrayOf(1f, 0.3f, 0.3f) else floatArrayOf(0.3f, 0.6f, 1f)
            out += sphereDraw(floatArrayOf(0f, 0f, 0f), 0.35f, col)
            val dirs = listOf(
                floatArrayOf(1f, 0f, 0f), floatArrayOf(0.5f, 0.866f, 0f),
                floatArrayOf(-0.5f, 0.866f, 0f), floatArrayOf(-1f, 0f, 0f),
                floatArrayOf(-0.5f, -0.866f, 0f), floatArrayOf(0.5f, -0.866f, 0f),
                floatArrayOf(0f, 0f, 1f), floatArrayOf(0f, 0f, -1f)
            )
            for (d in dirs) {
                val a = if (pos) floatArrayOf(d[0] * 0.45f, d[1] * 0.45f, d[2] * 0.45f)
                        else floatArrayOf(d[0] * 2.1f, d[1] * 2.1f, d[2] * 2.1f)
                val b = if (pos) floatArrayOf(d[0] * 2.1f, d[1] * 2.1f, d[2] * 2.1f)
                        else floatArrayOf(d[0] * 0.45f, d[1] * 0.45f, d[2] * 0.45f)
                out += arrowDraws(a, b, col, "model")
            }
            return out
        }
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

    // ---- v9.5 Lane 2 Batch 3：牛顿/匀加速/摩擦/冲量/胡克/机械能 ----
    private fun buildTrack(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val shape = m.data.shape ?: "newton"
        val white = floatArrayOf(1f, 1f, 1f)
        // 轨道（公共）
        out += lineDraw(
            listOf(floatArrayOf(-3.2f, -0.5f, 0f), floatArrayOf(3.2f, -0.5f, 0f)),
            floatArrayOf(0.8f, 0.8f, 0.8f)
        )
        when (shape) {
            "uacc" -> {
                val v0 = p("v0", 2.0); val a = p("a", 2.0)
                val t = effProgress * 4.0
                val (v, x) = True3DMath.uacc(v0, a, t)
                val xS = (-2.8 + min(x, 5.6)).toFloat()
                val cart = MeshBuilder(); cart.box(xS, -0.25f, 0f, 0.7f, 0.5f, 0.5f)
                out += triDraw(cart.tris.toFloatArray(), cart.normals.toFloatArray(), floatArrayOf(0.3f, 0.6f, 1f))
                out += sphereDraw(floatArrayOf(xS - 0.2f, -0.62f, 0.25f), 0.09f, floatArrayOf(0.2f, 0.2f, 0.2f))
                out += sphereDraw(floatArrayOf(xS + 0.2f, -0.62f, 0.25f), 0.09f, floatArrayOf(0.2f, 0.2f, 0.2f))
                val vLen = min(0.3 + v * 0.35, 2.2).toFloat()
                out += arrowDraws(floatArrayOf(xS + 0.45f, 0f, 0f), floatArrayOf(xS + 0.45f + vLen, 0f, 0f),
                    floatArrayOf(1f, 0.79f, 0.24f), "fx")
            }
            "friction" -> {
                val mu = p("mu", 0.4); val m = p("m", 2.0); val F = p("F", 8.0)
                val f = True3DMath.friction(mu, m)
                val moving = F > f
                val xS = (-1.2 + if (moving) effProgress * 2.4 else 0.0).toFloat()
                val blk = MeshBuilder(); blk.box(xS, -0.2f, 0f, 0.8f, 0.6f, 0.6f)
                out += triDraw(blk.tris.toFloatArray(), blk.normals.toFloatArray(), floatArrayOf(0.3f, 0.6f, 1f))
                // 粗糙面（锯齿折线）
                val zig = ArrayList<FloatArray>()
                for (i in 0..12) zig += floatArrayOf((-1.8 + i * 0.3).toFloat(), if (i % 2 == 0) -0.5f else -0.62f, 0f)
                out += lineDraw(zig, floatArrayOf(1f, 0.79f, 0.24f))
                out += arrowDraws(floatArrayOf(xS + 0.5f, 0f, 0f), floatArrayOf(xS + 1.6f, 0f, 0f),
                    floatArrayOf(1f, 0.79f, 0.24f), "fx")
                out += arrowDraws(floatArrayOf(xS - 0.5f, -0.2f, 0f), floatArrayOf(xS - 1.5f, -0.2f, 0f),
                    floatArrayOf(1f, 0.3f, 0.3f), "fx")
            }
            "impulse" -> {
                val F = p("F", 10.0); val dt = p("dt", 2.0); val m = p("m", 2.0)
                val (I, _) = True3DMath.impulse(F, dt, m)
                val xS = (-2.0 + effProgress * 3.6).toFloat()
                val cart = MeshBuilder(); cart.box(xS, -0.25f, 0f, 0.7f, 0.5f, 0.5f)
                out += triDraw(cart.tris.toFloatArray(), cart.normals.toFloatArray(), floatArrayOf(0.3f, 0.6f, 1f))
                // F-t 矩形（面积 = 冲量）
                val bar = MeshBuilder(); bar.box(-2.2f, 1.0f, -0.8f, (dt * 0.5).toFloat(), (F * 0.08).toFloat(), 0.1f)
                out += triDraw(bar.tris.toFloatArray(), bar.normals.toFloatArray(), floatArrayOf(1f, 0.79f, 0.24f), alpha = 0.8f)
                out += arrowDraws(floatArrayOf(xS - 0.45f, 0f, 0f), floatArrayOf(xS + 1.2f, 0f, 0f),
                    floatArrayOf(1f, 0.79f, 0.24f), "fx")
            }
            "hooke" -> {
                val k = p("k", 100.0); val x = p("x", 0.2)
                val F = True3DMath.hookeForce(k, x)
                val xs = min(x, 0.5)
                val coil = ArrayList<FloatArray>()
                val cStart = -2.8; val cEnd = -2.8 + 1.8 + xs * 2.4
                for (i in 0..32) {
                    val ff = i / 32.0
                    coil += floatArrayOf(
                        (cStart + ff * (cEnd - cStart)).toFloat(),
                        (0.25 * sin(ff * PI * 8)).toFloat(), 0f
                    )
                }
                out += lineDraw(coil, floatArrayOf(0.8f, 0.8f, 0.8f))
                val blk = MeshBuilder(); blk.box((cEnd + 0.35).toFloat(), 0f, 0f, 0.7f, 0.5f, 0.5f)
                out += triDraw(blk.tris.toFloatArray(), blk.normals.toFloatArray(), floatArrayOf(0.3f, 0.6f, 1f))
                out += arrowDraws(floatArrayOf((cEnd + 0.8).toFloat(), 0f, 0f), floatArrayOf((cEnd + 1.6).toFloat(), 0f, 0f),
                    floatArrayOf(1f, 0.79f, 0.24f), "fx")
            }
            "energy" -> {
                val m = p("m", 2.0); val h = p("h", 5.0)
                val (v, _) = True3DMath.mechEnergy(m, h)
                val t = effProgress.toDouble()
                val yBall = (2.0 - t * t * 0.5 * True3DMath.G * h / 5.0).coerceAtLeast(0.0)
                // 高台 + 小球下落轨迹
                val plat = MeshBuilder(); plat.box(-2.6f, 1.4f, 0f, 0.6f, 0.3f, 0.6f)
                out += triDraw(plat.tris.toFloatArray(), plat.normals.toFloatArray(), floatArrayOf(0.6f, 0.6f, 0.65f))
                out += lineDraw(
                    listOf(floatArrayOf(-2.3f, 1.55f, 0f), floatArrayOf(-2.3f, -0.4f, 0f)),
                    floatArrayOf(1f, 0.79f, 0.24f), "fx"
                )
                out += sphereDraw(floatArrayOf(-2.3f, yBall.toFloat() - 0.4f, 0f), 0.22f, floatArrayOf(1f, 0.3f, 0.3f))
                // 能量条：势能（金）随高度减、动能（蓝）随速度增
                val epH = (0.9 * (1 - t)).toFloat(); val ekH = (0.9 * t).toFloat()
                val ep = MeshBuilder(); ep.box(1.2f, -0.05f + epH / 2, -0.8f, 0.35f, epH, 0.1f)
                out += triDraw(ep.tris.toFloatArray(), ep.normals.toFloatArray(), floatArrayOf(1f, 0.79f, 0.24f))
                val ek = MeshBuilder(); ek.box(2.0f, -0.05f + ekH / 2, -0.8f, 0.35f, ekH, 0.1f)
                out += triDraw(ek.tris.toFloatArray(), ek.normals.toFloatArray(), floatArrayOf(0.3f, 0.6f, 1f))
            }
            else -> { // newton
                val F = p("F", 10.0); val m = p("m", 2.0)
                val a = True3DMath.newtonAcc(F, m)
                val xS = (-2.6 + effProgress * 4.8).toFloat()
                val cart = MeshBuilder(); cart.box(xS, -0.25f, 0f, 0.7f, 0.5f, 0.5f)
                out += triDraw(cart.tris.toFloatArray(), cart.normals.toFloatArray(), floatArrayOf(0.3f, 0.6f, 1f))
                val fLen = (0.4 + F * 0.15).toFloat()
                out += arrowDraws(floatArrayOf(xS + 0.45f, 0f, 0f), floatArrayOf(xS + 0.45f + fLen, 0f, 0f),
                    floatArrayOf(1f, 0.79f, 0.24f), "fx")
            }
        }
        return out
    }

    // ---- v9.5 Lane 2 Batch 3：p-V 图 / 绝热 / 卡诺 / 理想气体 / 热力学第一定律 ----
    private fun buildPiston(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val shape = m.data.shape ?: "pv"
        val n = p("n", 1.0)
        val V = p("V", 2.0)
        // pv 模型直接给 p（数据参数），ideal 模型才用 nRT/V 算 p
        val P = if (shape == "pv") p("p", 100.0) else True3DMath.idealGasP(n, p("T", 300.0), V)
        val pistonY = (0.6 + V * 0.45).toFloat()
        // 气缸筒身（半透明）+ 活塞板 + 分子小球
        val cyl = MeshBuilder()
        cyl.cylinder(0f, 1.1f, 0f, 1.05f, 1.05f, 2.2f)
        out += triDraw(cyl.tris.toFloatArray(), cyl.normals.toFloatArray(), floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.25f)
        val pist = MeshBuilder(); pist.box(0f, pistonY, 0f, 2.2f, 0.16f, 0.2f)
        out += triDraw(pist.tris.toFloatArray(), pist.normals.toFloatArray(), floatArrayOf(0.75f, 0.78f, 0.82f))
        val rod = MeshBuilder(); rod.box(0f, pistonY + 0.6f, 0f, 0.14f, 1.1f, 0.14f)
        out += triDraw(rod.tris.toFloatArray(), rod.normals.toFloatArray(), floatArrayOf(0.6f, 0.6f, 0.65f))
        for (i in 0 until 8) {
            val a = i * PI / 4
            val rr = 0.55
            out += beadDraw(
                floatArrayOf((rr * cos(a)).toFloat(), (0.3 + (i % 4) * 0.35).toFloat(), (rr * sin(a)).toFloat()),
                0.09f, floatArrayOf(1f, 0.3f, 0.3f)
            )
        }
        when (shape) {
            "adiabatic" -> {
                val v1 = p("V", 2.0); val v2 = v1 * 2
                val p1 = p("p", 100.0)
                val gamma = 1.4
                val p2 = p1 * (v1 / v2).pow(gamma)
                val curve = ArrayList<FloatArray>()
                for (i in 0..24) {
                    val ff = i / 24.0
                    val vv = v1 + ff * (v2 - v1)
                    val pp = p1 * (v1 / vv).pow(gamma)
                    curve += floatArrayOf(
                        (2.2 + ff * (v2 - v1) * 1.2).toFloat(), (-1.2 + pp / p1 * 1.6).toFloat(), 0f
                    )
                }
                out += lineDraw(curve, floatArrayOf(1f, 0.79f, 0.24f), "fx")
                out += arrowDraws(
                    floatArrayOf((2.2 + (p2 / p1) * 1.2).toFloat(), -1.0f, 0f),
                    floatArrayOf((2.2 + (v2 - v1) * 1.2).toFloat(), (-1.2 + p2 / p1 * 1.6).toFloat(), 0f),
                    floatArrayOf(1f, 0.79f, 0.24f), "fx"
                )
            }
            "carnot" -> {
                val TH = p("TH", 600.0); val TC = p("TC", 300.0)
                val eta = True3DMath.carnotEta(TH, TC)
                // 四段循环：等温膨胀 → 绝热膨胀 → 等温压缩 → 绝热压缩（矩形示意）
                val cyc = listOf(
                    floatArrayOf(-2.6f, 1.2f, 0f), floatArrayOf(-0.4f, 1.2f, 0f),
                    floatArrayOf(-0.4f, -0.6f, 0f), floatArrayOf(-2.6f, -0.6f, 0f),
                    floatArrayOf(-2.6f, 1.2f, 0f)
                )
                out += lineDraw(cyc, floatArrayOf(1f, 0.79f, 0.24f), "fx")
                // 高温热源（红）/ 低温热源（蓝）
                val hot = MeshBuilder(); hot.box(-1.5f, 2.0f, -0.8f, 2.4f, 0.35f, 0.1f)
                out += triDraw(hot.tris.toFloatArray(), hot.normals.toFloatArray(), floatArrayOf(1f, 0.3f, 0.3f))
                val cold = MeshBuilder(); cold.box(-1.5f, -1.2f, -0.8f, 2.4f, 0.35f, 0.1f)
                out += triDraw(cold.tris.toFloatArray(), cold.normals.toFloatArray(), floatArrayOf(0.3f, 0.6f, 1f))
            }
            "ideal" -> {
                // 等容线：P-T 直线（过原点），斜率 nR/V
                out += lineDraw(
                    listOf(floatArrayOf(2.0f, -1.2f, 0f), floatArrayOf(2.0f, 1.4f, 0f)),
                    floatArrayOf(0.8f, 0.8f, 0.8f)
                )
                out += arrowDraws(
                    floatArrayOf(2.0f, -1.2f, 0f), floatArrayOf(2.0f, 1.2f, 0f),
                    floatArrayOf(1f, 0.79f, 0.24f), "fx"
                )
                out += sphereDraw(floatArrayOf(2.0f, (-1.2 + P / 300 * 2.2).toFloat(), 0f), 0.1f, floatArrayOf(1f, 0.79f, 0.24f))
            }
            "thermo1" -> {
                val Q = p("Q", 100.0); val W = p("W", -60.0)
                val dU = Q + W
                val qBar = MeshBuilder(); qBar.box(-1.8f, (Q / 100 * 0.8).toFloat(), -0.8f, 0.4f, (Q / 100 * 1.6).toFloat(), 0.1f)
                out += triDraw(qBar.tris.toFloatArray(), qBar.normals.toFloatArray(), floatArrayOf(1f, 0.79f, 0.24f))
                // W 条柱高取 |W|：W<0 为气体对外做功，柱高只表大小、正负见读数（box 负高会翻转面朝向）
                val wBar = MeshBuilder(); wBar.box(-0.9f, (kotlin.math.abs(W) / 100 * 0.8).toFloat(), -0.8f, 0.4f, (kotlin.math.abs(W) / 100 * 1.6).toFloat(), 0.1f)
                out += triDraw(wBar.tris.toFloatArray(), wBar.normals.toFloatArray(), floatArrayOf(0.3f, 0.6f, 1f))
                val uBar = MeshBuilder(); uBar.box(0f, (dU / 100 * 0.8).toFloat(), -0.8f, 0.4f, (dU / 100 * 1.6).toFloat(), 0.1f)
                out += triDraw(uBar.tris.toFloatArray(), uBar.normals.toFloatArray(), floatArrayOf(0.2f, 0.85f, 0.2f))
            }
            else -> { // pv
                // p-V 等温线（双曲线）+ 当前状态点
                val curve = ArrayList<FloatArray>()
                for (i in 0..24) {
                    val ff = i / 24.0
                    val vv = 0.4 + ff * 1.6
                    curve += floatArrayOf(
                        (2.0 + vv * 0.9).toFloat(), (-1.2 + 1.6 / vv).toFloat(), 0f
                    )
                }
                out += lineDraw(curve, floatArrayOf(1f, 0.79f, 0.24f), "fx")
                out += sphereDraw(
                    floatArrayOf((2.0 + V * 0.9).toFloat(), (-1.2 + 1.6 / V).toFloat(), 0f),
                    0.12f, floatArrayOf(1f, 0.79f, 0.24f)
                )
            }
        }
        return out
    }

    // ---- v9.5 Lane 2 Batch 3：声波/驻波/干涉/多普勒/简谐运动 ----
    private fun buildWave(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val shape = m.data.shape ?: "sound"
        when (shape) {
            "standing" -> {
                val L = p("L", 1.0); val n = p("n", 2.0)
                val (lam, _) = True3DMath.standingWave(L, n)
                val tt = effProgress * 2 * PI
                // 弦（两端固定）+ 驻波包络（虚线）+ 瞬时波形
                out += lineDraw(
                    listOf(floatArrayOf(-2.4f, 0f, 0f), floatArrayOf(2.4f, 0f, 0f)),
                    floatArrayOf(0.8f, 0.8f, 0.8f)
                )
                val env = ArrayList<FloatArray>()
                val wave = ArrayList<FloatArray>()
                for (i in 0..40) {
                    val ff = i / 40.0
                    val x = -2.4 + ff * 4.8
                    val amp = sin(n * PI * ff)
                    env += floatArrayOf(x.toFloat(), (0.8 * kotlin.math.abs(amp)).toFloat(), 0f)
                    wave += floatArrayOf(x.toFloat(), (0.8 * amp * sin(tt)).toFloat(), 0f)
                }
                out += lineDraw(env, floatArrayOf(0.8f, 0.8f, 0.8f))
                out += lineDraw(wave, floatArrayOf(1f, 0.79f, 0.24f), "fx")
                // 波节（固定点）
                for (k in 0..n.toInt()) {
                    out += sphereDraw(
                        floatArrayOf((-2.4 + k / n * 4.8).toFloat(), 0f, 0f),
                        0.08f, floatArrayOf(1f, 0.3f, 0.3f)
                    )
                }
            }
            "interference" -> {
                val L = p("L", 30.0); val lam = p("lam", 1.0); val d = p("d", 5.0)
                val dx = True3DMath.interferenceDx(L, lam, d)
                val dxS = 0.55f
                // 两相干波源（红/蓝圆）+ 同心波阵面 + 干涉条纹（屏幕，间距固定 0.55 场景单位，Δx 见读数）
                for ((cx, col) in listOf(
                    -0.9f to floatArrayOf(1f, 0.3f, 0.3f),
                    0.9f to floatArrayOf(0.3f, 0.6f, 1f)
                )) {
                    out += sphereDraw(floatArrayOf(cx, 0f, 0f), 0.16f, col)
                    for (k in 1..3) {
                        out += circleDraws(cx, 0f, 0f, k * 0.5f, col)
                    }
                }
                val scr = MeshBuilder(); scr.box(2.4f, 0f, 0f, 0.08f, 3.2f, 1.6f)
                out += triDraw(scr.tris.toFloatArray(), scr.normals.toFloatArray(), floatArrayOf(0.75f, 0.8f, 0.85f), alpha = 0.7f)
                for (k in -3..3) {
                    val bar = MeshBuilder()
                    bar.box(2.45f, k.toFloat() * dxS, 0f, 0.04f, (dxS * 0.45).toFloat(), 0.1f)
                    out += triDraw(
                        bar.tris.toFloatArray(), bar.normals.toFloatArray(),
                        if (k % 2 == 0) floatArrayOf(1f, 0.79f, 0.24f) else floatArrayOf(0.3f, 0.3f, 0.35f)
                    )
                }
            }
            "doppler" -> {
                val f0 = p("f0", 800.0); val vs = p("vs", 20.0)
                val fFront = True3DMath.dopplerF(f0, vs)
                // 声源小车（随进程向右）+ 前方压缩波阵面 / 后方稀疏波阵面
                val sx = (-2.2 + effProgress * 2.0).toFloat()
                val car = MeshBuilder(); car.box(sx, 0f, 0f, 0.6f, 0.4f, 0.4f)
                out += triDraw(car.tris.toFloatArray(), car.normals.toFloatArray(), floatArrayOf(1f, 0.3f, 0.3f))
                for (k in 1..4) {
                    out += circleDraws(sx, 0f, 0f, (k * 0.28).toFloat(), floatArrayOf(1f, 0.79f, 0.24f))
                    out += circleDraws(sx, 0f, 0f, (k * 0.55).toFloat(), floatArrayOf(0.5f, 0.8f, 1f))
                }
                val obs = MeshBuilder(); obs.box(2.6f, 0f, 0f, 0.25f, 0.9f, 0.25f)
                out += triDraw(obs.tris.toFloatArray(), obs.normals.toFloatArray(), floatArrayOf(0.2f, 0.85f, 0.2f))
            }
            "harmonic" -> {
                val T = p("T", 2.0); val A = p("A", 0.3)
                val (omega, _) = True3DMath.harmonic(T, A)
                val tt = effProgress * T
                val x = A * sin(omega * tt)
                val xt = effProgress.toDouble()
                // 弹簧振子：墙 + 弹簧（正弦线）+ 振子 + x-t 曲线
                out += lineDraw(
                    listOf(floatArrayOf(-2.8f, -0.8f, 0f), floatArrayOf(-2.8f, 0.8f, 0f)),
                    floatArrayOf(0.8f, 0.8f, 0.8f)
                )
                val coil = ArrayList<FloatArray>()
                for (i in 0..32) {
                    val ff = i / 32.0
                    coil += floatArrayOf(
                        (-2.8 + ff * (1.2 + x)).toFloat(),
                        (0.25 * sin(ff * PI * 8)).toFloat(), 0f
                    )
                }
                out += lineDraw(coil, floatArrayOf(0.8f, 0.8f, 0.8f))
                val blk = MeshBuilder(); blk.box((-1.3 + x).toFloat(), 0f, 0f, 0.7f, 0.5f, 0.5f)
                out += triDraw(blk.tris.toFloatArray(), blk.normals.toFloatArray(), floatArrayOf(0.3f, 0.6f, 1f))
                val curve = ArrayList<FloatArray>()
                for (i in 0..40) {
                    val ff = i / 40.0
                    curve += floatArrayOf(
                        (1.2 + ff * 1.6).toFloat(),
                        (-1.2 + A * sin(omega * ff * T)).toFloat(), 0f
                    )
                }
                out += lineDraw(curve, floatArrayOf(1f, 0.79f, 0.24f), "fx")
                out += sphereDraw(
                    floatArrayOf((1.2 + xt * 1.6).toFloat(), (-1.2 + A * sin(omega * xt * T)).toFloat(), 0f),
                    0.09f, floatArrayOf(1f, 0.79f, 0.24f)
                )
            }
            else -> { // sound
                val f = p("f", 440.0)
                val lam = True3DMath.soundLambda(f)
                // 声源球 + 同心波阵面（半径随进程扩张）
                out += sphereDraw(floatArrayOf(-2.2f, 0f, 0f), 0.25f, floatArrayOf(1f, 0.3f, 0.3f))
                for (k in 1..4) {
                    val r = (k * 0.6 * (0.6 + effProgress * 0.8)).toFloat()
                    out += circleDraws(-2.2f, 0f, 0f, r, floatArrayOf(1f, 0.79f, 0.24f))
                }
            }
        }
        return out
    }

    // ---- v9.5 Lane 2 Batch 3：向心力（转盘/圆锥摆）/ 开普勒 / 卫星 ----
    private fun buildOrbit(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val shape = m.data.shape ?: "centripetal"
        val th = effProgress * 2 * PI
        when (shape) {
            "kepler" -> {
                val a = p("a", 2.0); val e = p("e", 0.5)
                val T = True3DMath.keplerPeriod(a)
                val aS = 2.2; val bS = aS * sqrt(1 - e * e); val cS = aS * e
                // 椭圆轨道（长轴 a、偏心率 e，太阳在焦点）+ 行星
                val ell = ArrayList<FloatArray>()
                for (i in 0..60) {
                    val u = i / 60.0 * 2 * PI
                    ell += floatArrayOf((aS * cos(u)).toFloat(), (bS * sin(u)).toFloat(), 0f)
                }
                out += lineDraw(ell, floatArrayOf(1f, 0.79f, 0.24f))
                out += sphereDraw(floatArrayOf(cS.toFloat(), 0f, 0f), 0.35f, floatArrayOf(1f, 0.79f, 0.24f))
                val px = (aS * cos(th) + cS).toFloat(); val py = (bS * sin(th)).toFloat()
                out += sphereDraw(floatArrayOf(px, py, 0f), 0.16f, floatArrayOf(0.3f, 0.6f, 1f))
                out += lineDraw(
                    listOf(floatArrayOf(cS.toFloat(), 0f, 0f), floatArrayOf(px, py, 0f)),
                    floatArrayOf(0.8f, 0.8f, 0.8f)
                )
                // 长半轴（金色线）与短半轴（蓝色线）
                out += lineDraw(
                    listOf(floatArrayOf(-aS.toFloat(), 0f, 0f), floatArrayOf(aS.toFloat(), 0f, 0f)),
                    floatArrayOf(1f, 0.79f, 0.24f)
                )
                out += lineDraw(
                    listOf(floatArrayOf(0f, -bS.toFloat(), 0f), floatArrayOf(0f, bS.toFloat(), 0f)),
                    floatArrayOf(0.5f, 0.8f, 1f)
                )
            }
            "satellite" -> {
                val h = p("h", 400.0)
                val v = True3DMath.satelliteV(h)
                val rO = 1.0f + (h / 400 * 1.2).toFloat()
                // 地球球体 + 圆形轨道 + 卫星（带太阳能板）
                out += sphereDraw(floatArrayOf(0f, 0f, 0f), 1.0f, floatArrayOf(0.3f, 0.6f, 1f))
                out += circleDraws(0f, 0f, 0f, rO, floatArrayOf(1f, 0.79f, 0.24f))
                val sx = (rO * cos(th)).toFloat(); val sy = (rO * sin(th)).toFloat()
                val sat = MeshBuilder(); sat.box(sx, sy, 0f, 0.25f, 0.25f, 0.25f)
                out += triDraw(sat.tris.toFloatArray(), sat.normals.toFloatArray(), floatArrayOf(0.75f, 0.78f, 0.82f))
                val panel = MeshBuilder(); panel.box(sx, sy + 0.3f, 0f, 0.7f, 0.04f, 0.3f)
                out += triDraw(panel.tris.toFloatArray(), panel.normals.toFloatArray(), floatArrayOf(0.2f, 0.35f, 0.9f))
                out += arrowDraws(
                    floatArrayOf(sx, sy, 0f),
                    floatArrayOf(sx + (-sin(th) * 0.8).toFloat(), sy + (cos(th) * 0.8).toFloat(), 0f),
                    floatArrayOf(1f, 0.79f, 0.24f), "fx"
                )
            }
            else -> { // BENCHMARK-3D phys-centripetal 圆周运动：转盘+绳+物块 / 圆锥摆支架+摆球
                // 发光圆轨迹+已走弧、v/a_n/F/T/mg 矢量（字母见读数行，GL 无 3D 文字，与 iOS 同几何）
                val mm = p("m", 1.0); val w = p("w", 3.0); val r = p("r", 1.0)
                val gold = floatArrayOf(1f, 0.79f, 0.24f)
                val red = floatArrayOf(1f, 0.36f, 0.36f)
                val cyan = floatArrayOf(0.3f, 0.85f, 1f)
                val orange = floatArrayOf(1f, 0.55f, 0.25f)
                val grey = floatArrayOf(0.75f, 0.78f, 0.85f)
                fun rod(a: FloatArray, b: FloatArray, rr: Float, c: FloatArray, kind: String = "model") {
                    val mb = MeshBuilder(); mb.rodAt(out, a, b, rr, c, kind)
                }
                // 左：转盘+盘沿+中心轴+支柱
                val disc = MeshBuilder(); disc.cylinder(-1.55f, 0.1f, 0f, 1.35f, 1.35f, 0.12f)
                out += triDraw(disc.tris.toFloatArray(), disc.normals.toFloatArray(), floatArrayOf(0.3f, 0.35f, 0.4f))
                val rimPts = (0..72).map { i ->
                    val f = i / 72.0 * 2 * PI
                    floatArrayOf((-1.55 + 1.35 * cos(f)).toFloat(), 0.16f, (1.35 * sin(f)).toFloat())
                }
                out += glowDraws(rimPts, grey, 0.04f)
                val post = MeshBuilder(); post.cylinder(-1.55f, 0.45f, 0f, 0.07f, 0.07f, 0.85f)
                out += triDraw(post.tris.toFloatArray(), post.normals.toFloatArray(), grey)
                val leg = MeshBuilder(); leg.cylinder(-1.55f, -0.25f, 0f, 0.16f, 0.16f, 0.55f)
                out += triDraw(leg.tris.toFloatArray(), leg.normals.toFloatArray(), floatArrayOf(0.35f, 0.35f, 0.35f))
                val rScene = r.coerceIn(0.4, 1.25)
                val orbitPts = (0..72).map { i ->
                    val f = i / 72.0 * 2 * PI
                    floatArrayOf((-1.55 + rScene * cos(f)).toFloat(), 0.34f, (rScene * sin(f)).toFloat())
                }
                out += glowDraws(orbitPts, gold, 0.02f)
                val walkedSteps = maxOf(2, (effProgress * 72).toInt())
                out += glowDraws(orbitPts.take(walkedSteps + 1), red, 0.045f)
                val bx = (-1.55 + rScene * cos(th)).toFloat(); val bz = (rScene * sin(th)).toFloat()
                val blk = MeshBuilder(); blk.box(bx, 0.34f, bz, 0.34f, 0.3f, 0.34f)
                out += triDraw(blk.tris.toFloatArray(), blk.normals.toFloatArray(), orange)
                rod(floatArrayOf(-1.55f, 0.4f, 0f), floatArrayOf(bx, 0.4f, bz), 0.028f,
                    floatArrayOf(1f, 1f, 1f)) // 绳
                val tx = (-sin(th)).toFloat(); val tz = cos(th).toFloat()
                val inX = (-cos(th)).toFloat(); val inZ = (-sin(th)).toFloat()
                out += arrowDraws(floatArrayOf(bx, 0.5f, bz),
                    floatArrayOf(bx + tx * 0.85f, 0.5f, bz + tz * 0.85f), gold) // v 切向
                out += arrowDraws(floatArrayOf(bx, 0.72f, bz),
                    floatArrayOf(bx + inX * 0.55f, 0.72f, bz + inZ * 0.55f), cyan) // a_n 向心
                out += arrowDraws(floatArrayOf(bx, 0.28f, bz),
                    floatArrayOf(bx + inX * 0.95f, 0.28f, bz + inZ * 0.95f), red) // F 向心
                // 右：圆锥摆支架+横杆+绳+摆球+发光轨迹+轴线虚线
                val stand = MeshBuilder(); stand.cylinder(2.55f, 0.9f, 0f, 0.06f, 0.06f, 2.9f)
                out += triDraw(stand.tris.toFloatArray(), stand.normals.toFloatArray(), grey)
                rod(floatArrayOf(2.55f, 2.35f, 0f), floatArrayOf(1.55f, 2.35f, 0f), 0.045f, grey)
                val base = MeshBuilder(); base.cylinder(2.55f, -0.55f, 0f, 0.42f, 0.42f, 0.1f)
                out += triDraw(base.tris.toFloatArray(), base.normals.toFloatArray(), floatArrayOf(0.35f, 0.35f, 0.35f))
                val L = 1.7
                val theta = kotlin.math.atan(r / 1.2)
                val bobR = L * sin(theta); val bobY = (2.35 - L * cos(theta)).toFloat()
                val px2 = (1.55 + bobR * cos(th)).toFloat(); val pz2 = (bobR * sin(th)).toFloat()
                val bobOrbit = (0..72).map { i ->
                    val f = i / 72.0 * 2 * PI
                    floatArrayOf((1.55 + bobR * cos(f)).toFloat(), bobY, (bobR * sin(f)).toFloat())
                }
                out += glowDraws(bobOrbit, cyan, 0.022f)
                out += dashedDraws(floatArrayOf(1.55f, 2.35f, 0f), floatArrayOf(1.55f, bobY, 0f),
                    floatArrayOf(0.85f, 0.85f, 0.85f))
                rod(floatArrayOf(1.55f, 2.35f, 0f), floatArrayOf(px2, bobY, pz2), 0.025f,
                    floatArrayOf(1f, 1f, 1f)) // 摆绳
                out += sphereDraw(floatArrayOf(px2, bobY, pz2), 0.17f, orange)
                out += arrowDraws(floatArrayOf(px2, bobY, pz2),
                    floatArrayOf(px2 + tx * 0.8f, bobY, pz2 + tz * 0.8f), gold) // v
                out += arrowDraws(floatArrayOf(px2, bobY, pz2),
                    floatArrayOf(px2, bobY - 0.85f, pz2), floatArrayOf(0.4f, 0.9f, 0.4f)) // mg
                val tdx = 1.55f - px2; val tdy = 2.35f - bobY; val tdz = -pz2
                val tLen = sqrt(tdx * tdx + tdy * tdy + tdz * tdz)
                out += arrowDraws(floatArrayOf(px2, bobY, pz2),
                    floatArrayOf(px2 + tdx / tLen * 0.95f, bobY + tdy / tLen * 0.95f,
                        pz2 + tdz / tLen * 0.95f), red) // T 沿绳
            }
        }
        return out
    }

    // ---- v9.5 Lane 2 Batch 3：浮力 / 压强 ----
    private fun buildVessel(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val shape = m.data.shape ?: "buoyancy"
        // 水槽（半透明蓝）+ 水面线
        val tank = MeshBuilder(); tank.box(0f, 0f, 0f, 3.6f, 2.4f, 1.6f)
        out += triDraw(tank.tris.toFloatArray(), tank.normals.toFloatArray(), floatArrayOf(0.3f, 0.6f, 0.9f), alpha = 0.18f)
        out += lineDraw(
            listOf(floatArrayOf(-1.8f, 0.8f, 0.8f), floatArrayOf(1.8f, 0.8f, 0.8f)),
            floatArrayOf(0.5f, 0.8f, 1f)
        )
        if (shape == "pressure") {
            val F = p("F", 50.0); val S = p("S", 0.05)
            val depth = min(max(F / (S * 100), 0.2), 1.0)
            // 海绵（可压缩方块，深度随压强变）+ 压力箭头
            val sponge = MeshBuilder()
            sponge.box(0f, (0.35 - depth / 2).toFloat(), 0f, 1.2f, (1.0 - depth).toFloat(), 1.0f)
            out += triDraw(sponge.tris.toFloatArray(), sponge.normals.toFloatArray(), floatArrayOf(1f, 0.79f, 0.24f))
            out += arrowDraws(
                floatArrayOf(0f, 1.6f, 0f), floatArrayOf(0f, (0.35 + (1 - depth) / 2 + 0.1).toFloat(), 0f),
                floatArrayOf(1f, 0.3f, 0.3f), "fx"
            )
            val area = MeshBuilder()
            area.box(0f, -0.9f, 0f, (S * 2).toFloat(), 0.08f, 1.2f)
            out += triDraw(area.tris.toFloatArray(), area.normals.toFloatArray(), floatArrayOf(0.75f, 0.78f, 0.82f))
        } else { // buoyancy
            // v9.27：浮体高度由 V 驱动的浸入比例 ratio（V/200，钳制 0.1–0.9）；
            // 旧版用未声明参数 m（p("m", 1.0)）算 frac，phys-buoyancy 数据未声明 m，iOS 同分支亦无此读数。
            // ratio 本已算出但未使用，现启用；ρ 只进读数（F 浮 = ρgV，见 true3DReadouts）。
            // 默认 V=500 时 y 由 0.20 变为 0.68，F 浮读数不变（4.9 N）。
            val V = p("V", 500.0)
            val ratio = min(max(V / 200, 0.1), 0.9)
            val y = (-0.4 + ratio * 1.2).toFloat()
            val blk = MeshBuilder(); blk.box(0f, y, 0f, 1.0f, 1.0f, 1.0f)
            out += triDraw(blk.tris.toFloatArray(), blk.normals.toFloatArray(), floatArrayOf(0.85f, 0.6f, 0.25f))
            // 水线（浮体浸入部分）
            out += lineDraw(
                listOf(floatArrayOf(-0.6f, 0.8f, 0.55f), floatArrayOf(0.6f, 0.8f, 0.55f)),
                floatArrayOf(1f, 1f, 1f)
            )
            out += arrowDraws(
                floatArrayOf(0f, y - 0.5f, 0f), floatArrayOf(0f, y + 0.9f, 0f),
                floatArrayOf(0.3f, 0.6f, 1f), "fx"
            )
            out += arrowDraws(
                floatArrayOf(0f, y + 0.5f, 0f), floatArrayOf(0f, y - 0.9f, 0f),
                floatArrayOf(1f, 0.79f, 0.24f), "fx"
            )
        }
        return out
    }

    // ---- v9.5 Lane 2 Batch 3：放射性衰变 ----
    private fun buildDecay(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val N0 = p("N0", 1000.0); val t = p("T", 5.0); val tHalf = p("T", 5.0)
        val N = True3DMath.decayN(N0, t, tHalf)
        val frac = N / N0
        // 衰变曲线（指数）+ 未衰变原子（红球）与已衰变原子（灰球）
        val curve = ArrayList<FloatArray>()
        for (i in 0..32) {
            val tt = i / 32.0 * t * 2
            curve += floatArrayOf(
                (-2.4 + tt / (t * 2) * 4.8).toFloat(),
                (-1.2 + 2.0 * True3DMath.decayN(1.0, tt, tHalf)).toFloat(), 0f
            )
        }
        out += lineDraw(curve, floatArrayOf(1f, 0.79f, 0.24f), "fx")
        val nLive = (frac * 12).toInt()
        for (i in 0 until 12) {
            val a = i * PI / 6
            val col = if (i < nLive) floatArrayOf(1f, 0.3f, 0.3f) else floatArrayOf(0.6f, 0.6f, 0.65f)
            out += beadDraw(
                floatArrayOf((1.2 * cos(a)).toFloat(), (0.6 + 0.5 * sin(a)).toFloat(), 0f),
                0.14f, col
            )
        }
        // 半衰期刻度线（t = T₁/₂ 处 N = N₀/2）
        val tickX = (-2.4 + tHalf / (t * 2) * 4.8).toFloat()
        out += lineDraw(
            listOf(floatArrayOf(tickX, -1.2f, 0f), floatArrayOf(tickX, -0.2f, 0f)),
            floatArrayOf(0.8f, 0.8f, 0.8f)
        )
        return out
    }

    // ---- v9.5 Lane 2 Batch 3：单摆实验 ----
    private fun buildPendulum(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val L = p("L", 1.0); val theta0 = p("theta", 5.0)
        val T = True3DMath.pendulumT(L)
        val th = theta0 * PI / 180 * cos(2 * PI * effProgress.toDouble())
        val lS = (L * 1.4).toFloat()
        val ox = 0f; val oy = 2.2f
        val bx = ox + lS * sin(th).toFloat(); val by = oy - lS * cos(th).toFloat()
        // 支架 + 摆线 + 摆球 + 摆角弧线
        val bar = MeshBuilder(); bar.box(0f, 2.3f, 0f, 3.2f, 0.12f, 0.12f)
        out += triDraw(bar.tris.toFloatArray(), bar.normals.toFloatArray(), floatArrayOf(0.6f, 0.6f, 0.65f))
        val post = MeshBuilder(); post.box(-1.5f, 1.1f, 0f, 0.12f, 2.4f, 0.12f)
        out += triDraw(post.tris.toFloatArray(), post.normals.toFloatArray(), floatArrayOf(0.6f, 0.6f, 0.65f))
        out += lineDraw(
            listOf(floatArrayOf(ox, oy, 0f), floatArrayOf(bx, by, 0f)),
            floatArrayOf(0.9f, 0.9f, 0.9f)
        )
        out += sphereDraw(floatArrayOf(bx, by, 0f), 0.22f, floatArrayOf(1f, 0.79f, 0.24f))
        // 摆角弧线（悬点 → 摆角 θ）
        val arc = ArrayList<FloatArray>()
        for (i in 0..12) {
            val a = -i / 12.0 * th
            arc += floatArrayOf((ox.toDouble() + 0.6 * sin(a)).toFloat(), (oy.toDouble() - 0.6 * cos(a)).toFloat(), 0f)
        }
        out += lineDraw(arc, floatArrayOf(1f, 0.79f, 0.24f))
        // 摆长标尺（悬点 → 球心，L = 摆线 + 球半径）
        out += lineDraw(
            listOf(floatArrayOf(ox + 0.3f, oy, 0f), floatArrayOf(bx + 0.3f, by, 0f)),
            floatArrayOf(0.5f, 0.8f, 1f)
        )
        return out
    }

    // ---- v9.5 Lane 2 Batch 3：双缝干涉实验 ----
    private fun buildDoubleslit(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val lam = p("lam", 600.0); val d = p("d", 0.25); val l = p("l", 0.8)
        val dx = True3DMath.doubleslitDx(l, lam, d)
        // 光源（激光器）→ 单缝 → 双缝板（S₁/S₂）→ 毛玻璃屏（干涉条纹）
        val laser = MeshBuilder(); laser.box(-2.8f, 0f, 0f, 0.5f, 0.3f, 0.3f)
        out += triDraw(laser.tris.toFloatArray(), laser.normals.toFloatArray(), floatArrayOf(0.75f, 0.78f, 0.82f))
        out += arrowDraws(
            floatArrayOf(-2.5f, 0f, 0f), floatArrayOf(-1.5f, 0f, 0f),
            floatArrayOf(1f, 0.3f, 0.3f), "fx"
        )
        val single = MeshBuilder(); single.box(-1.5f, 0f, 0f, 0.08f, 1.6f, 1.2f)
        out += triDraw(single.tris.toFloatArray(), single.normals.toFloatArray(), floatArrayOf(0.6f, 0.6f, 0.65f), alpha = 0.8f)
        out += lineDraw(
            listOf(floatArrayOf(-1.5f, 0f, 0f), floatArrayOf(-1.5f, 0.5f, 0f)),
            floatArrayOf(1f, 0.3f, 0.3f)
        )
        val plate = MeshBuilder(); plate.box(0f, 0f, 0f, 0.08f, 2.4f, 1.8f)
        out += triDraw(plate.tris.toFloatArray(), plate.normals.toFloatArray(), floatArrayOf(0.6f, 0.6f, 0.65f), alpha = 0.8f)
        for (dz in listOf(-0.12f, 0.12f)) {
            out += sphereDraw(floatArrayOf(0.05f, 0f, dz), 0.08f, floatArrayOf(1f, 0.79f, 0.24f))
        }
        // 两缝发出的光（金色线）→ 屏幕
        out += lineDraw(
            listOf(floatArrayOf(0.05f, 0f, -0.12f), floatArrayOf(2.4f, 0.3f, 0f)),
            floatArrayOf(1f, 0.79f, 0.24f), "fx"
        )
        out += lineDraw(
            listOf(floatArrayOf(0.05f, 0f, 0.12f), floatArrayOf(2.4f, -0.3f, 0f)),
            floatArrayOf(1f, 0.79f, 0.24f), "fx"
        )
        val scr = MeshBuilder(); scr.box(2.4f, 0f, 0f, 0.08f, 3.2f, 1.6f)
        out += triDraw(scr.tris.toFloatArray(), scr.normals.toFloatArray(), floatArrayOf(0.75f, 0.8f, 0.85f), alpha = 0.7f)
        // 干涉条纹：亮纹间距 Δx，中央亮纹最宽最亮
        val dxS = (dx * 150).toFloat()
        for (k in -4..4) {
            val w = if (k == 0) dxS * 0.5f else dxS * 0.35f
            val bar = MeshBuilder()
            bar.box(2.45f, k.toFloat() * dxS, 0f, 0.04f, w, 0.1f)
            out += triDraw(
                bar.tris.toFloatArray(), bar.normals.toFloatArray(),
                if (k % 2 == 0) floatArrayOf(1f, 0.79f, 0.24f) else floatArrayOf(0.3f, 0.3f, 0.35f)
            )
        }
        return out
    }

    // ---- v9.5 Lane 2 Batch 3：碰撞系列（弹性 / 完全非弹性） ----
    private fun buildCollision(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val shape = m.data.shape ?: "collision"
        val m1 = p("m1", 2.0); val m2 = p("m2", 2.0); val v1 = p("v1", 4.0)
        val mode = p("mode", 0.0)
        val res = True3DMath.collision(m1, m2, v1, mode)
        val t = effProgress.toDouble()
        val tCol = 0.4
        // 轨道
        out += lineDraw(
            listOf(floatArrayOf(-3.2f, -0.5f, 0f), floatArrayOf(3.2f, -0.5f, 0f)),
            floatArrayOf(0.8f, 0.8f, 0.8f)
        )
        val (x1, x2) = if (t < tCol) {
            val f = t / tCol
            Pair((-2.4 + f * 1.6).toFloat(), -0.4f)
        } else {
            val f = (t - tCol) / (1 - tCol)
            if (mode < 0.5) {
                Pair((-0.8 + res.v1p * 0.35 * f).toFloat(), (-0.4 + res.v2p * 0.35 * f).toFloat())
            } else {
                Pair((-0.8 + res.v1p * 0.35 * f).toFloat(), (-0.4 + res.v1p * 0.35 * f).toFloat())
            }
        }
        val c1 = MeshBuilder(); c1.box(x1, -0.25f, 0f, 0.7f, 0.5f, 0.5f)
        out += triDraw(c1.tris.toFloatArray(), c1.normals.toFloatArray(), floatArrayOf(1f, 0.3f, 0.3f))
        val c2 = MeshBuilder(); c2.box(x2, -0.25f, 0f, 0.7f, 0.5f, 0.5f)
        out += triDraw(c2.tris.toFloatArray(), c2.normals.toFloatArray(), floatArrayOf(0.3f, 0.6f, 1f))
        // 碰撞瞬间火花（金色小球）
        if (t in tCol - 0.08..tCol + 0.12) {
            out += sphereDraw(floatArrayOf(-0.6f, 0.2f, 0f), 0.18f, floatArrayOf(1f, 0.85f, 0.3f))
        }
        // 速度箭头（碰后）
        if (t >= tCol) {
            out += arrowDraws(
                floatArrayOf(x1 + 0.4f, 0f, 0f),
                floatArrayOf((x1 + 0.4 + res.v1p * 0.3).toFloat(), 0f, 0f),
                floatArrayOf(1f, 0.79f, 0.24f), "fx"
            )
            out += arrowDraws(
                floatArrayOf(x2 + 0.4f, 0f, 0f),
                floatArrayOf((x2 + 0.4 + res.v2p * 0.3).toFloat(), 0f, 0f),
                floatArrayOf(1f, 0.79f, 0.24f), "fx"
            )
        }
        return out
    }

    // ---- v9.5 Lane 2 Batch 4：立体几何 15 个 ----
    private fun buildSolid(m: DemoModel, effProgress: Float = 0.5f): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val shape = m.data.shape ?: "cuboid"
        val a = p("a", 3.0); val b = p("b", 3.0); val h = p("h", 4.0)
        val R = p("R", 3.0); val r = p("r", 2.0)
        val white = floatArrayOf(1f, 1f, 1f)
        val blue = floatArrayOf(0.3f, 0.6f, 1f)
        fun edges(pts: List<FloatArray>, pairs: List<Pair<Int, Int>>, color: FloatArray = white) {
            for ((i, j) in pairs) out += lineDraw(listOf(pts[i], pts[j]), color)
        }
        fun beads(pts: List<FloatArray>) {
            for (pt in pts) out += beadDraw(pt, 0.07f, floatArrayOf(1f, 0.79f, 0.24f))
        }
        fun v(x: Float, y: Float, z: Float) = floatArrayOf(x, y, z)
        when (shape) {
            "cuboid" -> {
                val w = (a * 0.45).toFloat(); val hh = (h * 0.45).toFloat(); val d = (b * 0.45).toFloat()
                val box = MeshBuilder(); box.box(0f, hh / 2 + 0.2f, 0f, w, hh, d)
                out += triDraw(box.tris.toFloatArray(), box.normals.toFloatArray(), floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.5f)
                val y0 = 0.2f; val y1 = 0.2f + hh
                val pts = listOf(
                    v(-w / 2f, y0, -d / 2f), v(w / 2f, y0, -d / 2f),
                    v(w / 2f, y0, d / 2f), v(-w / 2f, y0, d / 2f),
                    v(-w / 2f, y1, -d / 2f), v(w / 2f, y1, -d / 2f),
                    v(w / 2f, y1, d / 2f), v(-w / 2f, y1, d / 2f)
                )
                edges(pts, listOf(0 to 1, 1 to 2, 2 to 3, 3 to 0, 4 to 5, 5 to 6, 6 to 7, 7 to 4, 0 to 4, 1 to 5, 2 to 6, 3 to 7))
                beads(pts)
            }
            "cylinder" -> {
                val rr = (r * 0.45).toFloat(); val hh = (h * 0.45).toFloat()
                val cyl = MeshBuilder(); cyl.cylinder(0f, hh / 2 + 0.2f, 0f, rr, rr, hh)
                out += triDraw(cyl.tris.toFloatArray(), cyl.normals.toFloatArray(), floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.5f)
                for (ang in listOf(0.0, PI / 2, PI, 3 * PI / 2)) {
                    out += lineDraw(
                        listOf(v((rr * cos(ang)).toFloat(), 0.2f, (rr * sin(ang)).toFloat()), v((rr * cos(ang)).toFloat(), 0.2f + hh, (rr * sin(ang)).toFloat())),
                        white
                    )
                }
                out += circleDraws(0f, 0.2f + hh, 0f, rr, white)
            }
            "cone" -> {
                val rr = (r * 0.45).toFloat(); val hh = (h * 0.45).toFloat()
                val cone = MeshBuilder(); cone.cylinder(0f, hh / 2 + 0.2f, 0f, 0.02f, rr, hh)
                out += triDraw(cone.tris.toFloatArray(), cone.normals.toFloatArray(), floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.5f)
                out += circleDraws(0f, 0.2f, 0f, rr, white)
                out += lineDraw(listOf(v(0f, 0.2f + hh, 0f), v(rr, 0.2f, 0f)), white)
                out += lineDraw(listOf(v(0f, 0.2f + hh, 0f), v(-rr, 0.2f, 0f)), white)
            }
            "sphere" -> {
                val rr = (r * 0.45).toFloat()
                out += sphereDraw(floatArrayOf(0f, 1.0f, 0f), rr, floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.5f)
                out += circleDraws(0f, 1.0f, 0f, rr, white)
                // 经线（半圆弧）
                val mer = ArrayList<FloatArray>()
                for (i in 0..24) {
                    val u = i / 24.0 * PI
                    mer += v((rr * cos(u)).toFloat(), 1.0f + (rr * sin(u)).toFloat(), 0f)
                }
                out += lineDraw(mer, white)
            }
            "frustum" -> {
                val rTop = (r * 0.45).toFloat(); val rBot = (R * 0.45).toFloat(); val hh = (h * 0.45).toFloat()
                val fr = MeshBuilder(); fr.cylinder(0f, hh / 2 + 0.2f, 0f, rTop, rBot, hh)
                out += triDraw(fr.tris.toFloatArray(), fr.normals.toFloatArray(), floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.5f)
                out += circleDraws(0f, 0.2f + hh, 0f, rTop, white)
                out += circleDraws(0f, 0.2f, 0f, rBot, white)
            }
            "tetra" -> {
                val s = (a * 0.5).toFloat()
                val pts = listOf(
                    v(0f, 1.9f, 0f), v(-s, 0.2f, -s * 0.6f), v(s, 0.2f, -s * 0.6f), v(0f, 0.2f, s)
                )
                edges(pts, listOf(0 to 1, 0 to 2, 0 to 3, 1 to 2, 2 to 3, 3 to 1))
                beads(pts)
            }
            "octa" -> {
                val s = (a * 0.5).toFloat()
                val pts = listOf(
                    v(0f, 1.9f, 0f), v(0f, 0.2f, 0f),
                    v(s, 1.05f, 0f), v(0f, 1.05f, s), v(-s, 1.05f, 0f), v(0f, 1.05f, -s)
                )
                edges(pts, listOf(0 to 2, 0 to 3, 0 to 4, 0 to 5, 1 to 2, 1 to 3, 1 to 4, 1 to 5, 2 to 3, 3 to 4, 4 to 5, 5 to 2))
                beads(pts)
            }
            "prism-tri" -> {
                val s = (a * 0.5).toFloat(); val hh = (h * 0.45).toFloat()
                val bot = listOf(v(-s, 0.2f, -s * 0.5f), v(s, 0.2f, -s * 0.5f), v(0f, 0.2f, s))
                val top = bot.map { v(it[0], 0.2f + hh, it[2]) }
                val pts = bot + top
                edges(pts, listOf(0 to 1, 1 to 2, 2 to 0, 3 to 4, 4 to 5, 5 to 3, 0 to 3, 1 to 4, 2 to 5))
                beads(pts)
            }
            "prism-hex" -> {
                val s = (a * 0.4).toFloat(); val hh = (h * 0.45).toFloat()
                val bot = (0 until 6).map { k ->
                    val ang = k * PI / 3
                    v((s * cos(ang)).toFloat(), 0.2f, (s * sin(ang)).toFloat())
                }
                val top = bot.map { v(it[0], 0.2f + hh, it[2]) }
                val pts = bot + top
                val pairs = ArrayList<Pair<Int, Int>>()
                for (k in 0 until 6) {
                    pairs += k to (k + 1) % 6
                    pairs += (k + 6) to ((k + 1) % 6 + 6)
                    pairs += k to k + 6
                }
                edges(pts, pairs)
                beads(pts)
            }
            "pyramid-tri" -> {
                val s = (a * 0.5).toFloat(); val hh = (h * 0.45).toFloat()
                val pts = listOf(
                    v(0f, 0.2f + hh, 0f),
                    v(-s, 0.2f, -s * 0.5f), v(s, 0.2f, -s * 0.5f), v(0f, 0.2f, s)
                )
                edges(pts, listOf(0 to 1, 0 to 2, 0 to 3, 1 to 2, 2 to 3, 3 to 1))
                beads(pts)
            }
            "pyramid-quad" -> {
                val s = (a * 0.45).toFloat(); val hh = (h * 0.45).toFloat()
                val pts = listOf(
                    v(0f, 0.2f + hh, 0f),
                    v(-s, 0.2f, -s), v(s, 0.2f, -s), v(s, 0.2f, s), v(-s, 0.2f, s)
                )
                edges(pts, listOf(0 to 1, 0 to 2, 0 to 3, 0 to 4, 1 to 2, 2 to 3, 3 to 4, 4 to 1))
                beads(pts)
            }
            "cube-section" -> {
                // BENCHMARK-3D math-solid-cube-section：截平面 x+0.7y+0.45z=c 与 12 棱真实交点
                // A–H 顶点（字母见读数行）、后角三棱虚线（虚实分明）、截面填充+发光边+P_i 点
                val t = p("t", 0.5)
                val side = (a * 0.9).toFloat() // 与 iOS 同场景边长 0.9a，中心 y=1.35
                val cy = 1.35f
                val box = MeshBuilder(); box.box(0f, cy, 0f, side, side, side)
                out += triDraw(box.tris.toFloatArray(), box.normals.toFloatArray(), floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.3f)
                // 单位立方体顶点 A(-,-,-) B(+,-,-) C(+,+,-)... 按 (u,v,w)∈{0,1}³，v 为竖直
                val unit = listOf(
                    Triple(0.0, 0.0, 0.0), Triple(1.0, 0.0, 0.0), Triple(1.0, 0.0, 1.0), Triple(0.0, 0.0, 1.0),
                    Triple(0.0, 1.0, 0.0), Triple(1.0, 1.0, 0.0), Triple(1.0, 1.0, 1.0), Triple(0.0, 1.0, 1.0))
                fun mapPt(u: Double, vv: Double, w: Double) = floatArrayOf(
                    ((u - 0.5) * side).toFloat(), (cy + (vv - 0.5) * side).toFloat(),
                    ((w - 0.5) * side).toFloat())
                val verts = unit.map { mapPt(it.first, it.second, it.third) }
                val edgePairs = listOf(0 to 1, 1 to 2, 2 to 3, 3 to 0, 4 to 5, 5 to 6, 6 to 7, 7 to 4,
                    0 to 4, 1 to 5, 2 to 6, 3 to 7)
                val hidden = setOf(0 to 1, 3 to 0, 0 to 4) // 后下左角 A 引出的三棱（课本虚线）
                for ((i, j) in edgePairs) {
                    if ((i to j) in hidden) {
                        out += dashedDraws(verts[i], verts[j], floatArrayOf(0.75f, 0.75f, 0.75f), "model")
                    } else {
                        val mb = MeshBuilder(); mb.rodAt(out, verts[i], verts[j], 0.022f, white)
                    }
                }
                beads(verts)
                val cUnit = 0.1 + 1.95 * t
                val hits = ArrayList<FloatArray>()
                for ((i, j) in edgePairs) {
                    val A = unit[i]; val B = unit[j]
                    val dA = A.first + 0.7 * A.second + 0.45 * A.third - cUnit
                    val dB = B.first + 0.7 * B.second + 0.45 * B.third - cUnit
                    if (dA * dB < 0) {
                        val f = dA / (dA - dB)
                        hits += mapPt(A.first + (B.first - A.first) * f,
                            A.second + (B.second - A.second) * f,
                            A.third + (B.third - A.third) * f)
                    }
                }
                if (hits.size >= 3) {
                    val cen = floatArrayOf(hits.map { it[0] }.average().toFloat(),
                        hits.map { it[1] }.average().toFloat(), hits.map { it[2] }.average().toFloat())
                    hits.sortBy { pt ->
                        val dx = (pt[0] - cen[0]).toDouble(); val dy = (pt[1] - cen[1]).toDouble()
                        val dz = (pt[2] - cen[2]).toDouble()
                        kotlin.math.atan2(-0.7 * dx + 1.2025 * dy - 0.315 * dz, 0.45 * dx - dz)
                    }
                    val gold = floatArrayOf(1f, 0.79f, 0.24f)
                    out += polygonDraws(hits, gold, 0.5f)
                    out += glowDraws(hits + hits.first(), gold, 0.04f)
                    for (pt in hits) out += beadDraw(pt, 0.07f, floatArrayOf(1f, 0.4f, 0.3f))
                }
            }
            "cylinder-unfold" -> {
                val rr = (r * 0.45).toFloat(); val hh = (h * 0.45).toFloat()
                val cyl = MeshBuilder(); cyl.cylinder(-1.2f, 1.0f, 0f, rr, rr, hh)
                out += triDraw(cyl.tris.toFloatArray(), cyl.normals.toFloatArray(), floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.5f)
                // 展开图（右侧）：矩形 + 两个底圆
                val w = ((2 * PI).toFloat() * rr)
                val rect = MeshBuilder(); rect.box(1.6f, 1.0f, 0f, w, hh, 0.05f)
                out += triDraw(rect.tris.toFloatArray(), rect.normals.toFloatArray(), floatArrayOf(1f, 0.79f, 0.24f), alpha = 0.4f)
                out += circleDraws(1.6f, 1.0f + hh / 2 + rr, 0f, rr, white)
                out += circleDraws(1.6f, 1.0f - hh / 2 - rr, 0f, rr, white)
            }
            "cone-unfold" -> {
                val rr = (r * 0.45).toFloat(); val hh = (h * 0.45).toFloat()
                val cone = MeshBuilder(); cone.cylinder(-1.2f, 1.0f, 0f, 0.02f, rr, hh)
                out += triDraw(cone.tris.toFloatArray(), cone.normals.toFloatArray(), floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.5f)
                // 展开扇形（右侧）：半径 = 母线长，圆心角 = 2πr/l
                val l = sqrt(rr * rr + hh * hh)
                val sweep = (2 * PI).toFloat() * rr / l
                val sec = ArrayList<FloatArray>()
                sec += v(1.6f, 1.0f, 0f)
                for (i in 0..24) {
                    val u = -sweep / 2 + i / 24.0 * sweep
                    sec += v(1.6f + (l * cos(u)).toFloat(), 1.0f + (l * sin(u)).toFloat(), 0f)
                }
                sec += v(1.6f, 1.0f, 0f)
                out += lineDraw(sec, floatArrayOf(1f, 0.79f, 0.24f))
            }
            "sphere-section" -> {
                val RR = p("R", 3.0); val dd = p("d", 1.0)
                val rr = (RR * 0.45).toFloat()
                out += sphereDraw(floatArrayOf(0f, 1.0f, 0f), rr, floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.5f)
                // 截面圆（球心上方 d 处，半径 √(R²−d²)，按 0.45 缩放）
                val dS = (dd * 0.45).toFloat()
                val rSec = sqrt(max(rr * rr - dS * dS, 0f))
                out += circleDraws(0f, 1.0f + dS, 0f, rSec, floatArrayOf(1f, 0.79f, 0.24f))
                out += lineDraw(
                    listOf(v(-rr, 1.0f + dS, 0f), v(rr, 1.0f + dS, 0f)),
                    floatArrayOf(0.8f, 0.8f, 0.8f)
                )
            }
            else -> {
                // 默认：长方体
                val w = (a * 0.45).toFloat(); val hh = (h * 0.45).toFloat(); val d = (b * 0.45).toFloat()
                val box = MeshBuilder(); box.box(0f, hh / 2 + 0.2f, 0f, w, hh, d)
                out += triDraw(box.tris.toFloatArray(), box.normals.toFloatArray(), floatArrayOf(0.62f, 0.84f, 0.91f), alpha = 0.5f)
            }
        }
        // v9.9 Lane D 复核返工：rot（视角旋转）滑杆原先不读；现对全部 Draw 叠加绕 Y 轴旋转矩阵
        // （与 iOS buildSolid 的 eulerAngles 同口径；默认 rot=0 时为单位阵）。
        val rotDeg = p("rot", 0.0).toFloat()
        return if (rotDeg == 0f) out else out.map { it.copy(model = matMul(rotMatrix(ry = rotDeg), it.model)) }
    }

    // ---- v9.5 Lane 2 Batch 4：分子球棍模型（CPK 配色，数据驱动） ----
    private fun buildMol(m: DemoModel): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(2.6f)
        val scale = p("scale", 1.0).toFloat()
        val rot = p("rot", 0.0) * PI / 180
        val pts = ArrayList<FloatArray>()
        val els = ArrayList<String>()
        for (el in m.data.atoms) {
            runCatching {
                val arr = el.jsonArray
                els += arr[0].jsonPrimitive.content
                val x = arr[1].jsonPrimitive.double.toFloat() * scale
                val y = arr[2].jsonPrimitive.double.toFloat() * scale + 0.9f
                val z = arr[3].jsonPrimitive.double.toFloat() * scale
                // rot 参数：绕 Y 轴旋转（与 iOS eulerAngles.y 同口径）
                val cosR = cos(rot).toFloat(); val sinR = sin(rot).toFloat()
                pts += floatArrayOf(x * cosR + z * sinR, y, -x * sinR + z * cosR)
            }
        }
        // 化学键（单/双/三键：平行细杆）
        for (bond in m.data.bonds) {
            if (bond.size < 2) continue
            val i = bond[0]; val j = bond[1]
            val order = if (bond.size > 2) bond[2] else 1
            if (i !in pts.indices || j !in pts.indices) continue
            val a = pts[i]; val b = pts[j]
            val grey = floatArrayOf(0.7f, 0.7f, 0.75f)
            when (order) {
                0 -> {
                    // 氢键（虚线）：沿键方向画 3 段短杆，中间留空
                    val dx = b[0] - a[0]; val dy = b[1] - a[1]; val dz = b[2] - a[2]
                    for (seg in 0 until 3) {
                        val t0 = seg * 0.32f; val t1 = t0 + 0.2f
                        val rod = MeshBuilder()
                        rod.rod(
                            floatArrayOf(a[0] + dx * t0, a[1] + dy * t0, a[2] + dz * t0),
                            floatArrayOf(a[0] + dx * t1, a[1] + dy * t1, a[2] + dz * t1),
                            0.035f
                        )
                        out += triDraw(rod.tris.toFloatArray(), rod.normals.toFloatArray(), grey)
                    }
                }
                1 -> {
                    val rod = MeshBuilder(); rod.rod(a, b, 0.05f)
                    out += triDraw(rod.tris.toFloatArray(), rod.normals.toFloatArray(), grey)
                }
                2 -> {
                    // 两条平行杆：沿键轴垂直方向偏移 ±0.09
                    val dx = b[0] - a[0]; val dy = b[1] - a[1]; val dz = b[2] - a[2]
                    val len = sqrt(dx * dx + dy * dy + dz * dz)
                    if (len > 1e-6f) {
                        var ux = 0f; var uy = 0f; var uz = 1f
                        if (kotlin.math.abs(dz / len) > 0.9f) { ux = 1f; uy = 0f; uz = 0f }
                        for (s in listOf(-0.09f, 0.09f)) {
                            val off = floatArrayOf(ux * s, uy * s, uz * s)
                            val rod = MeshBuilder()
                            rod.rod(
                                floatArrayOf(a[0] + off[0], a[1] + off[1], a[2] + off[2]),
                                floatArrayOf(b[0] + off[0], b[1] + off[1], b[2] + off[2]),
                                0.04f
                            )
                            out += triDraw(rod.tris.toFloatArray(), rod.normals.toFloatArray(), grey)
                        }
                    }
                }
                else -> {
                    val dx = b[0] - a[0]; val dy = b[1] - a[1]; val dz = b[2] - a[2]
                    val len = sqrt(dx * dx + dy * dy + dz * dz)
                    if (len > 1e-6f) {
                        var ux = 0f; var uy = 0f; var uz = 1f
                        if (kotlin.math.abs(dz / len) > 0.9f) { ux = 1f; uy = 0f; uz = 0f }
                        for (s in listOf(-0.12f, 0f, 0.12f)) {
                            val off = floatArrayOf(ux * s, uy * s, uz * s)
                            val rod = MeshBuilder()
                            rod.rod(
                                floatArrayOf(a[0] + off[0], a[1] + off[1], a[2] + off[2]),
                                floatArrayOf(b[0] + off[0], b[1] + off[1], b[2] + off[2]),
                                0.035f
                            )
                            out += triDraw(rod.tris.toFloatArray(), rod.normals.toFloatArray(), grey)
                        }
                    }
                }
            }
        }
        // 原子球（CPK 配色 + 半径）
        for ((idx, pt) in pts.withIndex()) {
            val el = els.getOrNull(idx) ?: "C"
            out += sphereDraw(pt, True3DMath.cpkRadius(el) * scale, True3DMath.cpkColor(el))
        }
        return out
    }

    // ---- v9.6 Lane 2 Batch 5/6/7 新场景（Android GL 层无 3D 钉住文字，字母/数值读数放下方读数面板） ----

    private fun ionColorF(ion: String): FloatArray = when (ion) {
        "Na+" -> floatArrayOf(0.62f, 0.45f, 0.95f)
        "Cl-" -> floatArrayOf(0.2f, 0.85f, 0.2f)
        "K+" -> floatArrayOf(0.75f, 0.55f, 1f)
        "Ca2+" -> floatArrayOf(1f, 0.6f, 0.1f)
        "O2-" -> floatArrayOf(1f, 0.2f, 0.2f)
        "Mg2+" -> floatArrayOf(0.1f, 0.8f, 0.8f)
        "Fe3+" -> floatArrayOf(0.65f, 0.35f, 0.15f)
        "Cs+" -> floatArrayOf(0.85f, 0.65f, 1f)
        "C" -> floatArrayOf(0.25f, 0.25f, 0.25f)
        else -> floatArrayOf(1f, 1f, 1f)
    }

    private fun axesDraws(len: Float = 3.4f): List<Draw> {
        val grey = floatArrayOf(0.8f, 0.8f, 0.8f)
        return listOf(
            lineDraw(listOf(floatArrayOf(-len, 0f, 0f), floatArrayOf(len, 0f, 0f)), grey, "coords"),
            lineDraw(listOf(floatArrayOf(0f, -len, 0f), floatArrayOf(0f, len, 0f)), grey, "coords"),
            lineDraw(listOf(floatArrayOf(0f, 0f, -len), floatArrayOf(0f, 0f, len)), grey, "coords")
        )
    }

    private fun MeshBuilder.sphereAt(out: MutableList<Draw>, x: Float, y: Float, z: Float, r: Float, color: FloatArray, alpha: Float = 1f) {
        sphere(x, y, z, r)
        out += triDraw(tris.toFloatArray(), null, color, alpha)
        tris.clear()
    }

    private fun MeshBuilder.rodAt(out: MutableList<Draw>, a: FloatArray, b: FloatArray, r: Float, color: FloatArray, kind: String = "model") {
        rod(a, b, r)
        out += triDraw(tris.toFloatArray(), null, color, 1f, kind)
        tris.clear()
    }

    private fun MeshBuilder.boxAt(out: MutableList<Draw>, cx: Float, cy: Float, cz: Float, sx: Float, sy: Float, sz: Float, color: FloatArray, alpha: Float = 1f) {
        box(cx, cy, cz, sx, sy, sz)
        out += triDraw(tris.toFloatArray(), null, color, alpha)
        tris.clear()
    }

    private fun MeshBuilder.cylAt(out: MutableList<Draw>, cx: Float, cy: Float, cz: Float, rTop: Float, rBottom: Float, h: Float, color: FloatArray, alpha: Float = 1f) {
        cylinder(cx, cy, cz, rTop, rBottom, h)
        out += triDraw(tris.toFloatArray(), null, color, alpha)
        tris.clear()
    }

    // ---- 晶格 ----
    private fun buildLattice(m: DemoModel): List<Draw> {
        val out = ArrayList<Draw>()
        // B8 NaCl 型晶胞对比器：variant 页签切 NaCl/KCl/CaO/MgO
        val shape = if (m.id == "chem-nacl")
            listOf("nacl", "kcl", "cao", "mgo")[p("variant", 0.0).toInt().coerceIn(0, 3)]
        else m.data.shape ?: "nacl"
        val n = maxOf(2, p("n", 2.0).toInt())
        val rot = p("rot", 0.0) * PI / 180
        val cosR = cos(rot).toFloat(); val sinR = sin(rot).toFloat()
        fun rotPt(x: Float, y: Float, z: Float) = floatArrayOf(x * cosR + z * sinR, y, -x * sinR + z * cosR)
        fun ion(x: Double, y: Double, z: Double, r: Float, color: FloatArray) {
            val pt = rotPt(x.toFloat(), y.toFloat(), z.toFloat())
            val b = MeshBuilder(); b.sphereAt(out, pt[0], pt[1], pt[2], r, color)
        }
        fun rodP(ax: Double, ay: Double, az: Double, bx: Double, by: Double, bz: Double, r: Float, color: FloatArray) {
            val b = MeshBuilder()
            b.rodAt(out, rotPt(ax.toFloat(), ay.toFloat(), az.toFloat()), rotPt(bx.toFloat(), by.toFloat(), bz.toFloat()), r, color)
        }
        out += axesDraws(3.2f)
        val white = floatArrayOf(1f, 1f, 1f)
        when (shape) {
            "nacl", "kcl", "cao", "mgo" -> {
                val (cat, an) = when (shape) {
                    "kcl" -> ionColorF("K+") to ionColorF("Cl-")
                    "cao" -> ionColorF("Ca2+") to ionColorF("O2-")
                    "mgo" -> ionColorF("Mg2+") to ionColorF("O2-")
                    else -> ionColorF("Na+") to ionColorF("Cl-")
                }
                val d = 0.85; val o = -d * (n - 1) / 2
                for (i in 0 until n) for (j in 0 until n) for (k in 0 until n) {
                    val isCat = (i + j + k) % 2 == 0
                    ion(o + i * d, o + j * d, o + k * d, if (isCat) 0.24f else 0.3f, if (isCat) cat else an)
                }
            }
            "fe2o3" -> {
                for (layer in 0 until 2) {
                    val y = if (layer == 0) -0.7 else 0.7
                    for (i in 0 until 3) {
                        val a = i * 2 * PI / 3 + layer * PI / 3
                        ion(cos(a) * 1.1, y, sin(a) * 1.1, 0.3f, ionColorF("O2-"))
                    }
                }
                for (i in 0 until 4) {
                    val a = i * PI / 2 + PI / 4
                    ion(cos(a) * 0.55, 0.0, sin(a) * 0.55, 0.24f, ionColorF("Fe3+"))
                }
            }
            "caco3" -> {
                for (ix in 0 until 2) for (iz in 0 until 2) {
                    val x = ix * 1.8 - 0.9; val z = iz * 1.8 - 0.9
                    ion(x, 0.0, z, 0.26f, ionColorF("Ca2+"))
                    val y = if ((ix + iz) % 2 == 0) 1.1 else -1.1
                    ion(x, y, z, 0.16f, ionColorF("C"))
                    for (i in 0 until 3) {
                        val a = i * 2 * PI / 3
                        val ox = x + cos(a) * 0.42; val oz = z + sin(a) * 0.42
                        ion(ox, y, oz, 0.2f, ionColorF("O2-"))
                        rodP(x, y, z, ox, y, oz, 0.04f, white)
                    }
                }
            }
            "graphite" -> {
                for (layer in 0 until 2) {
                    val y = if (layer == 0) -0.85 else 0.85
                    var prev: FloatArray? = null; var first: FloatArray? = null
                    for (i in 0 until 6) {
                        val a = i * PI / 3
                        val pt = floatArrayOf(cos(a).toFloat(), y.toFloat(), sin(a).toFloat())
                        ion(pt[0].toDouble(), y, pt[2].toDouble(), 0.22f, ionColorF("C"))
                        if (first == null) first = pt
                        if (prev != null) rodP(prev[0].toDouble(), prev[1].toDouble(), prev[2].toDouble(), pt[0].toDouble(), pt[1].toDouble(), pt[2].toDouble(), 0.04f, white)
                        prev = pt
                    }
                    if (prev != null && first != null) rodP(prev[0].toDouble(), prev[1].toDouble(), prev[2].toDouble(), first[0].toDouble(), first[1].toDouble(), first[2].toDouble(), 0.04f, white)
                }
                rodP(1.0, -0.85, 0.0, 1.0, 0.85, 0.0, 0.02f, floatArrayOf(0.8f, 0.8f, 0.8f))
            }
            else -> { // crystal：t=0 CsCl，t=1 金刚石
                if (p("t", 0.0) < 0.5) {
                    for (ix in 0 until 2) for (iy in 0 until 2) for (iz in 0 until 2) {
                        val x = ix * 1.8 - 0.9; val y = iy * 1.8 - 0.9; val z = iz * 1.8 - 0.9
                        ion(x, y, z, 0.26f, ionColorF("Cl-"))
                        rodP(x, y, z, 0.0, 0.0, 0.0, 0.02f, white)
                    }
                    ion(0.0, 0.0, 0.0, 0.3f, ionColorF("Cs+"))
                } else {
                    for (ix in 0 until 2) for (iy in 0 until 2) for (iz in 0 until 2) {
                        ion(ix * 1.8 - 0.9, iy * 1.8 - 0.9, iz * 1.8 - 0.9, 0.22f, ionColorF("C"))
                    }
                    val inners = listOf(
                        Triple(0.45, 0.45, 0.45), Triple(0.45, -0.45, -0.45),
                        Triple(-0.45, 0.45, -0.45), Triple(-0.45, -0.45, 0.45)
                    )
                    for ((qx, qy, qz) in inners) {
                        ion(qx, qy, qz, 0.22f, ionColorF("C"))
                        val vx = if (qx > 0) 0.9 else -0.9; val vy = if (qy > 0) 0.9 else -0.9; val vz = if (qz > 0) 0.9 else -0.9
                        rodP(qx, qy, qz, vx, vy, vz, 0.04f, white)
                    }
                }
            }
        }
        return out
    }

    // ---- 烧杯/试管反应 ----
    private fun buildBeaker(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val shape = m.data.shape ?: "zn-cuso4"
        val prog = effProgress.toDouble()
        // v9.10 Lane E：c（浓度/流量/光照）原先在 10 个烧杯模型里是死参数；现按默认值归一接线（默认画面与默认读数不变）
        val cRate: Double = when (shape) {
            "caco3-hcl", "al-hcl", "mg-hcl", "benzene" -> p("c", 1.0)
            "neutralization", "salt-hydrolysis" -> p("c", 0.5) / 0.5
            else -> p("c", 2.0) / 2
        }
        // 滴定终点进程（仅 neutralization）：NaOH 浓度加倍，终点约提前一半；默认 c=0.5 时仍为 0.95
        val endProg = minOf(0.95, maxOf(0.2, 0.95 * 0.5 / maxOf(p("c", 0.5), 0.05)))
        val colorT = if (shape == "neutralization") minOf(1.0, prog / endProg) else prog
        fun mix(a: FloatArray, b: FloatArray, t: Float): FloatArray =
            floatArrayOf(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)
        val (c0, c1) = when (shape) {
            "zn-cuso4", "fe-cuso4" -> floatArrayOf(0.15f, 0.45f, 0.95f) to floatArrayOf(0.75f, 0.85f, 0.9f)
            "neutralization" -> floatArrayOf(0.95f, 0.95f, 0.95f) to floatArrayOf(0.95f, 0.5f, 0.65f)
            "photosynthesis" -> floatArrayOf(0.5f, 0.85f, 0.95f) to floatArrayOf(0.5f, 0.85f, 0.95f)
            "esterification", "benzene" -> floatArrayOf(0.95f, 0.95f, 0.95f) to floatArrayOf(0.95f, 0.8f, 0.3f)
            else -> floatArrayOf(0.95f, 0.95f, 0.95f) to floatArrayOf(0.95f, 0.95f, 0.95f)
        }
        val b = MeshBuilder()
        // 烧杯玻璃（透明）+ 溶液
        b.cylAt(out, 0f, 1.2f, 0f, 1.3f, 1.3f, 2.4f, floatArrayOf(0.9f, 0.9f, 0.9f), 0.16f)
        b.cylAt(out, 0f, 0.85f, 0f, 1.15f, 1.15f, 1.6f, mix(c0, c1, colorT.toFloat()), 0.85f)
        when (shape) {
            "zn-cuso4", "fe-cuso4" -> {
                val stripCol = if (shape == "zn-cuso4") floatArrayOf(0.75f, 0.75f, 0.75f) else floatArrayOf(0.5f, 0.5f, 0.5f)
                b.boxAt(out, -0.6f, 1.3f, 0.7f, 0.18f, 1.4f, 0.08f, stripCol)
                b.sphereAt(out, -0.6f, 0.7f, 0.7f, (0.08f + effProgress * 0.22f), floatArrayOf(0.85f, 0.35f, 0.15f))
            }
            "caco3-hcl", "al-hcl", "mg-hcl" -> {
                b.boxAt(out, 0f, (0.25f + (1 - effProgress) * 0.2f), 0f, 0.5f, 0.3f, 0.4f, floatArrayOf(0.85f, 0.85f, 0.85f))
            }
            "neutralization" -> {
                b.cylAt(out, 0.9f, 3.0f, 0f, 0.09f, 0.09f, 1.6f, floatArrayOf(0.9f, 0.9f, 0.9f), 0.5f)
            }
            "h2-burn" -> {
                // 淡蓝色火焰 + 上方干冷烧杯壁水雾；火焰高度随氢气流量 c 变化（默认 c=2 时不变）
                b.cylAt(out, 0f, 0.9f, 0f, 0.0f, 0.35f, (1.2f * (0.7f + 0.3f * cRate).toFloat()), floatArrayOf(0.5f, 0.75f, 1f))
                for (i in 0 until maxOf(1, (prog * 6).toInt())) {
                    b.sphereAt(out, (-0.5f + i * 0.2f), 2.6f, 0.9f, 0.06f, floatArrayOf(0.7f, 0.9f, 1f))
                }
            }
            "photosynthesis" -> {
                for (i in 0 until 3) {
                    b.boxAt(out, (-0.5f + i * 0.5f), 1.0f, 0f, 0.08f, 0.9f, 0.3f, floatArrayOf(0.15f, 0.7f, 0.3f))
                }
            }
            "corrosion" -> {
                b.rodAt(out, floatArrayOf(-0.5f, 0.3f, 0.5f), floatArrayOf(0.5f, 1.6f, 0.5f), 0.09f, floatArrayOf(0.55f, 0.55f, 0.55f))
                for (i in 0 until maxOf(1, (prog * 5).toInt())) {
                    b.sphereAt(out, (-0.3f + i * 0.18f), (0.7f + i * 0.14f), 0.5f, 0.09f, floatArrayOf(0.6f, 0.3f, 0.1f))
                }
            }
            "salt-hydrolysis" -> {
                // v9.10 Lane E：OH⁻ 示意点数随浓度 c 变化（默认 c=0.5 时 3 个）
                for (i in 0 until maxOf(1, (p("c", 0.5) * 6).toInt())) {
                    b.sphereAt(out, (-0.6f + (i % 3) * 0.6f), (0.6f + (i / 3) * 0.5f), 0.3f, 0.07f, floatArrayOf(0.6f, 0.5f, 0.95f))
                }
            }
        }
        val gasShapes = setOf("caco3-hcl", "al-hcl", "mg-hcl", "photosynthesis", "respiration", "h2-burn")
        if (shape in gasShapes || (shape == "corrosion" && p("t", 0.0) >= 0.5)) {
            // v9.10 Lane E：气泡数随进程与浓度/流量/光照增加；默认 c 时与旧版一致
            val nB = minOf(24, maxOf(1, (prog * 8 * cRate).toInt()))
            for (i in 0 until nB) {
                val ang = i * 2.4
                b.sphereAt(out, (cos(ang) * 0.7).toFloat(), (0.5f + effProgress * 1.2f + (i % 3) * 0.3f), (sin(ang) * 0.7).toFloat(), 0.07f, floatArrayOf(1f, 1f, 1f), 0.7f)
            }
        }
        if (shape == "esterification" || shape == "benzene") {
            // v9.10 Lane E：分层厚度随配比 c 变化；默认 c 时与旧版一致
            val layerF: Double = if (shape == "esterification") (p("c", 2.0) / (p("c", 2.0) + 1)) / (2.0 / 3.0) else p("c", 1.0)
            b.cylAt(out, 0f, 1.55f, 0f, 1.15f, 1.15f, (0.25f + effProgress * 0.3f * layerF.toFloat()), floatArrayOf(0.95f, 0.8f, 0.3f), 0.9f)
        }
        return out
    }

    // ---- 电解/原电池 ----
    private fun buildElectro(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val shape = m.data.shape ?: "electrolysis-water"
        val prog = effProgress.toDouble()
        val b = MeshBuilder()
        b.boxAt(out, 0f, 0.9f, 0f, 2.6f, 1.8f, 1.2f, floatArrayOf(0.9f, 0.9f, 0.9f), 0.14f)
        b.boxAt(out, 0f, 0.65f, 0f, 2.4f, 1.2f, 1.0f, floatArrayOf(0.6f, 0.85f, 1f), 0.5f)
        if (shape == "electrolysis-water") {
            for ((x, _) in listOf(-0.9f to "c", 0.9f to "a")) {
                b.boxAt(out, x, 1.2f, 0f, 0.12f, 1.5f, 0.8f, floatArrayOf(0.5f, 0.5f, 0.5f))
            }
            b.boxAt(out, 0f, 2.6f, 0f, 0.7f, 0.5f, 0.4f, floatArrayOf(0.9f, 0.3f, 0.2f))
            for (i in 0 until maxOf(1, (prog * 8).toInt())) {
                b.sphereAt(out, -0.9f, (0.4f + (i % 4) * 0.3f), 0.5f, 0.07f, floatArrayOf(1f, 1f, 1f), 0.75f)
            }
            for (i in 0 until maxOf(1, (prog * 4).toInt())) {
                b.sphereAt(out, 0.9f, (0.4f + (i % 4) * 0.3f), 0.5f, 0.07f, floatArrayOf(1f, 1f, 1f), 0.75f)
            }
            // H⁺ 移向阴极、OH⁻ 移向阳极（箭头 fx）
            val hx = (-0.9 + (1 - prog) * 0.8).toFloat()
            out += arrowDraws(floatArrayOf(hx, 0.6f, 0.6f), floatArrayOf(-0.9f, 0.6f, 0.6f), floatArrayOf(0.3f, 0.85f, 1f))
            val ox = (0.9 - (1 - prog) * 0.8).toFloat()
            out += arrowDraws(floatArrayOf(ox, 1.1f, 0.6f), floatArrayOf(0.9f, 1.1f, 0.6f), floatArrayOf(1f, 0.6f, 0.6f))
        } else {
            b.boxAt(out, -0.9f, 1.2f, 0f, 0.12f, 1.5f, 0.8f, floatArrayOf(0.75f, 0.75f, 0.75f))
            b.boxAt(out, 0.9f, 1.2f, 0f, 0.12f, 1.5f, 0.8f, floatArrayOf(0.85f, 0.4f, 0.2f))
            b.rodAt(out, floatArrayOf(-0.9f, 2.0f, 0f), floatArrayOf(0.9f, 2.0f, 0f), 0.04f, floatArrayOf(1f, 0.8f, 0.2f))
            b.sphereAt(out, 0f, 2.0f, 0f, 0.22f, floatArrayOf(1f, 0.85f, 0.3f))
            for (i in 0 until 5) {
                val fx = (-0.9 + ((prog + i * 0.2) % 1.0) * 1.8).toFloat()
                b.sphereAt(out, fx, 2.0f, 0f, 0.06f, floatArrayOf(0.3f, 0.85f, 1f))
            }
            b.rodAt(out, floatArrayOf(-0.4f, 0.3f, -0.55f), floatArrayOf(0.4f, 0.3f, -0.55f), 0.08f, floatArrayOf(0.7f, 0.9f, 1f))
        }
        return out
    }

    // ---- 工业流程 ----

    // ---- 化学标杆 chembench3d：共享定义通用解释器 ----
    // 装置/材质/微观粒子/标注/读数全部来自 demo-chem-benchmark.json 的 bench 字段
    // （与 iOS 字节一致）；本函数只负责把定义翻译成 OpenGL Draw 列表。
    // 当前步骤部件向金色提亮高亮，与步骤文案同步；轨迹/引线 kind=fx，
    // 纯模型开关照常隐藏。安卓 GL 无 3D 文字：标注文字进读数区图例（见
    // true3DReadouts 的 chembench3d 分支），场景内保留引线与标注点。
    private fun benchShowOK(show: com.tifen.review.data.BenchShow?): Boolean {
        if (show == null) return true
        fun ok(k: String?, op: String?, v: Double?): Boolean {
            if (k == null || op == null || v == null) return true
            val x = p(k, 0.0)
            return when (op) {
                ">=" -> x >= v
                "<" -> x < v
                ">" -> x > v
                "<=" -> x <= v
                else -> true
            }
        }
        return ok(show.k, show.op, show.v) && ok(show.k2, show.op2, show.v2) &&
            ok(show.k3, show.op3, show.v3)
    }

    private fun buildChemBench(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        val bench = m.data.bench ?: return out
        val prog = effProgress.toDouble()
        val stepCount = max(m.data.steps.size, 1)
        val curStep = min((prog * stepCount).toInt(), stepCount - 1)
        fun fa(c: List<Double>): FloatArray =
            floatArrayOf(c.getOrElse(0) { 1.0 }.toFloat(),
                         c.getOrElse(1) { 1.0 }.toFloat(),
                         c.getOrElse(2) { 1.0 }.toFloat())
        fun hiColor(c: List<Double>, highlight: Boolean, mat: String): FloatArray {
            val base = fa(c)
            if (!highlight || mat == "glass") return base
            // 无光照模型：当前步部件向金色混合提亮，代替 iOS 的自发光高亮
            val gold = floatArrayOf(1f, 0.8f, 0.3f)
            return FloatArray(3) { i -> base[i] * 0.55f + gold[i] * 0.45f }
        }
        fun modelMat(pos: List<Double>, rot: List<Double>?, scale: List<Double>): FloatArray {
            val t = translateMatrix(pos.getOrElse(0) { 0.0 }.toFloat(),
                                    pos.getOrElse(1) { 0.0 }.toFloat(),
                                    pos.getOrElse(2) { 0.0 }.toFloat())
            val r = rotMatrix(rot?.getOrElse(0) { 0.0 }?.toFloat() ?: 0f,
                              rot?.getOrElse(1) { 0.0 }?.toFloat() ?: 0f,
                              rot?.getOrElse(2) { 0.0 }?.toFloat() ?: 0f)
            val s = identityMatrix()
            android.opengl.Matrix.scaleM(s, 0, scale.getOrElse(0) { 1.0 }.toFloat(),
                                         scale.getOrElse(1) { 1.0 }.toFloat(),
                                         scale.getOrElse(2) { 1.0 }.toFloat())
            val tmp = FloatArray(16); val res = FloatArray(16)
            android.opengl.Matrix.multiplyMM(tmp, 0, r, 0, s, 0)
            android.opengl.Matrix.multiplyMM(res, 0, t, 0, tmp, 0)
            return res
        }
        // ---- 部件 ----
        for (part in bench.parts) {
            if (!benchShowOK(part.show)) continue
            var pos = (part.pos ?: listOf(0.0, 0.0, 0.0)).toMutableList()
            var scale = (part.scale ?: listOf(1.0, 1.0, 1.0)).toMutableList()
            var alpha = part.alpha
            var color = part.color
            var size = (part.size ?: emptyList()).toMutableList()
            var needleDeg: Double? = null
            var moveOff = listOf(0.0, 0.0, 0.0)
            part.anim?.let { a ->
                if (a.kind == "move" && (a.delta?.size ?: 0) >= 3) {
                    val u = ((prog - a.t0) / max(a.t1 - a.t0, 1e-9)).coerceIn(0.0, 1.0)
                    val d = a.delta!!
                    moveOff = listOf(d[0] * u, d[1] * u, d[2] * u)
                    if (pos.size >= 3) pos = mutableListOf(
                        pos[0] + moveOff[0], pos[1] + moveOff[1], pos[2] + moveOff[2])
                }
            }
            part.anim?.let { a ->
                val u = ((prog - a.t0) / max(a.t1 - a.t0, 1e-9)).coerceIn(0.0, 1.0)
                when (a.kind) {
                    "grow", "shrink" -> {
                        val f = (a.fromV ?: 1.0) + ((a.toV ?: 1.0) - (a.fromV ?: 1.0)) * u
                        scale = scale.map { it * f }.toMutableList()
                    }
                    "growFade" -> {
                        val f = (a.fromV ?: 1.0) + ((a.toV ?: 1.0) - (a.fromV ?: 1.0)) * u
                        scale = scale.map { it * f }.toMutableList()
                        alpha = (a.alphaFrom ?: alpha) +
                            ((a.alphaTo ?: alpha) - (a.alphaFrom ?: alpha)) * u
                    }
                    "fade" -> alpha = (a.fromV ?: alpha) +
                        ((a.toV ?: alpha) - (a.fromV ?: alpha)) * u
                    "level" -> { // 底锚定：液面升降
                        val h = (a.fromV ?: 0.0) + ((a.toV ?: 0.0) - (a.fromV ?: 0.0)) * u
                        if (size.size >= 3) size[2] = h
                        if (pos.size >= 2) pos[1] = (a.base ?: 0.0) + h / 2
                    }
                    "levelTop" -> { // 顶锚定：气柱自上而下生长
                        val h = (a.fromV ?: 0.0) + ((a.toV ?: 0.0) - (a.fromV ?: 0.0)) * u
                        if (size.size >= 3) size[2] = h
                        if (pos.size >= 2) pos[1] = (a.top ?: 0.0) - h / 2
                    }
                    "flame" -> {
                        val f = 0.85 + 0.3 * kotlin.math.abs(sin(prog * 40 + (pos.firstOrNull() ?: 0.0) * 7))
                        if (scale.size >= 2) scale[1] *= f
                        if (pos.size >= 2) pos[1] += (f - 1) * 0.2
                    }
                    "orbit" -> { // 钠球在液面游动并缩小
                        val c = a.center ?: pos
                        val th = u * (a.turns ?: 1.0) * 2 * PI
                        val r = a.radius ?: 0.5
                        pos = mutableListOf(c[0] + r * cos(th), c[1] + 0.03 * sin(th * 3),
                                            c[2] + r * 0.55 * sin(th))
                        val f = (a.shrinkFrom ?: 1.0) +
                            ((a.shrinkTo ?: 1.0) - (a.shrinkFrom ?: 1.0)) * u
                        scale = scale.map { it * f }.toMutableList()
                    }
                    "needle" -> needleDeg = (a.fromV ?: 0.0) +
                        ((a.toV ?: 0.0) - (a.fromV ?: 0.0)) * u
                    "colorTo" -> a.color2?.let { c2 ->
                        color = (0 until 3).map { i ->
                            color.getOrElse(i) { 1.0 } +
                                (c2.getOrElse(i) { 1.0 } - color.getOrElse(i) { 1.0 }) * u
                        }
                    }
                    else -> {}
                }
            }
            val highlight = part.step == curStep
            val col = hiColor(color, highlight, part.mat)
            when (part.type) {
                "box", "cyl", "cone", "sphere", "torus" -> {
                    val b = MeshBuilder()
                    when (part.type) {
                        "box" -> if (size.size >= 3) b.box(0f, 0f, 0f, size[0].toFloat(),
                                                           size[1].toFloat(), size[2].toFloat())
                        "cyl" -> if (size.size >= 3) b.cylinder(0f, 0f, 0f, size[0].toFloat(),
                                                                size[1].toFloat(), size[2].toFloat(), seg = 26)
                        "cone" -> if (size.size >= 2) b.cylinder(0f, 0f, 0f, 0f,
                                                                 size[0].toFloat(), size[1].toFloat(), seg = 26)
                        "sphere" -> if (size.isNotEmpty()) b.sphere(0f, 0f, 0f, size[0].toFloat(),
                                                                    lat = 16, lon = 24)
                        "torus" -> if (size.size >= 2) b.torus(size[0].toFloat(), size[1].toFloat())
                    }
                    if (b.tris.isNotEmpty()) {
                        val bm = b0Mat(part.mat, part.type)
                        out += triDraw(b.tris.toFloatArray(), b.normals.toFloatArray(), col, alpha.toFloat(),
                                       model = modelMat(pos, part.rot, scale),
                                       roughness = bm.first, metalness = bm.second, emissive = bm.third)
                    }
                }
                "rod" -> {
                    var a = (part.fromP ?: listOf(0.0, 0.0, 0.0))
                        .mapIndexed { i, v -> v + moveOff[i] }.toMutableList()
                    var bb = (part.toP ?: listOf(0.0, 0.0, 0.0))
                        .mapIndexed { i, v -> v + moveOff[i] }.toMutableList()
                    val deg = needleDeg
                    val pivot = part.anim?.pivot
                    if (deg != null && pivot != null && pivot.size >= 3) {
                        val th = deg * PI / 180
                        fun rotZ(q: MutableList<Double>): MutableList<Double> {
                            val dx = q[0] - pivot[0]; val dy = q[1] - pivot[1]
                            return mutableListOf(pivot[0] + dx * cos(th) - dy * sin(th),
                                                 pivot[1] + dx * sin(th) + dy * cos(th), q[2])
                        }
                        a = rotZ(a); bb = rotZ(bb)
                    }
                    val b = MeshBuilder()
                    b.rod(floatArrayOf(a[0].toFloat(), a[1].toFloat(), a[2].toFloat()),
                          floatArrayOf(bb[0].toFloat(), bb[1].toFloat(), bb[2].toFloat()),
                          (size.firstOrNull() ?: 0.04).toFloat())
                    if (b.tris.isNotEmpty()) {
                        val bm2 = b0Mat(part.mat, part.type)
                    out += triDraw(b.tris.toFloatArray(), b.normals.toFloatArray(), col, alpha.toFloat(),
                                   roughness = bm2.first, metalness = bm2.second, emissive = bm2.third)
                    }
                }
                "face" -> {
                    // 数学面片（B7 立体几何面）：扇形三角化
                    val pts = (part.points ?: emptyList()).map { q ->
                        floatArrayOf((q[0] + moveOff[0]).toFloat(), (q[1] + moveOff[1]).toFloat(),
                                     (q[2] + moveOff[2]).toFloat())
                    }
                    if (pts.size >= 3) {
                        val b = MeshBuilder()
                        for (i in 1 until pts.size - 1) b.tri(pts[0], pts[i], pts[i + 1])
                        val bm2 = b0Mat(part.mat, part.type)
                        out += triDraw(b.tris.toFloatArray(), b.normals.toFloatArray(), col,
                                       alpha.toFloat(), roughness = bm2.first,
                                       metalness = bm2.second, emissive = bm2.third)
                    }
                }
                "tube" -> {
                    val pts = (part.points ?: emptyList()).map { q ->
                        listOf(q[0] + moveOff[0], q[1] + moveOff[1], q[2] + moveOff[2])
                    }
                    val b = MeshBuilder()
                    for (i in 0 until pts.size - 1) {
                        b.rod(floatArrayOf(pts[i][0].toFloat(), pts[i][1].toFloat(), pts[i][2].toFloat()),
                              floatArrayOf(pts[i + 1][0].toFloat(), pts[i + 1][1].toFloat(), pts[i + 1][2].toFloat()),
                              (size.firstOrNull() ?: 0.05).toFloat())
                    }
                    if (b.tris.isNotEmpty()) {
                        val bm2 = b0Mat(part.mat, part.type)
                    out += triDraw(b.tris.toFloatArray(), b.normals.toFloatArray(), col, alpha.toFloat(),
                                   roughness = bm2.first, metalness = bm2.second, emissive = bm2.third)
                    }
                    for (q in pts) {
                        out += beadDraw(floatArrayOf(q[0].toFloat(), q[1].toFloat(), q[2].toFloat()),
                                        (size.firstOrNull() ?: 0.05).toFloat(), col, alpha.toFloat())
                    }
                }
                else -> {}
            }
        }
        // ---- 微观粒子流（电子/离子/分子/气泡，沿轨迹随进程移动）----
        for (ps in bench.particles) {
            if (!benchShowOK(ps.show)) continue
            val gate = ps.gate
            if (gate != null && gate.size >= 2 && (prog < gate[0] || prog > gate[1])) continue
            val pts = ps.path
            if (pts.size < 2) continue
            if (ps.trail) {
                out += lineDraw(pts.map {
                    floatArrayOf(it[0].toFloat(), it[1].toFloat(), it[2].toFloat())
                }, fa(ps.color), "fx")
            }
            val lens = ArrayList<Double>(); var total = 0.0
            for (i in 0 until pts.size - 1) {
                val dx = pts[i + 1][0] - pts[i][0]; val dy = pts[i + 1][1] - pts[i][1]
                val dz = pts[i + 1][2] - pts[i][2]
                val l = sqrt(dx * dx + dy * dy + dz * dz); lens += l; total += l
            }
            fun pathPos(f: Double): DoubleArray {
                var d = (f - kotlin.math.floor(f)) * total
                for (i in lens.indices) {
                    if (d <= lens[i] || i == lens.size - 1) {
                        val t = d / max(lens[i], 1e-9)
                        return doubleArrayOf(
                            pts[i][0] + (pts[i + 1][0] - pts[i][0]) * t,
                            pts[i][1] + (pts[i + 1][1] - pts[i][1]) * t,
                            pts[i][2] + (pts[i + 1][2] - pts[i][2]) * t)
                    }
                    d -= lens[i]
                }
                return doubleArrayOf(pts.last()[0], pts.last()[1], pts.last()[2])
            }
            for (i in 0 until max(ps.count, 0)) {
                val c = pathPos(prog * ps.speed + i.toDouble() / max(ps.count, 1))
                if (ps.jitter > 0) {
                    c[0] += ps.jitter * sin(i * 2.4 + prog * 9)
                    c[2] += ps.jitter * 0.6 * cos(i * 1.7)
                }
                val atoms = ps.atoms
                if (atoms != null) {
                    for (at in atoms) {
                        out += beadDraw(
                            floatArrayOf((c[0] + at.off.getOrElse(0) { 0.0 }).toFloat(),
                                         (c[1] + at.off.getOrElse(1) { 0.0 }).toFloat(),
                                         (c[2] + at.off.getOrElse(2) { 0.0 }).toFloat()),
                            at.r.toFloat(), fa(at.color), 0.95f)
                    }
                    for (bond in ps.bonds ?: emptyList()) {
                        if (bond.size < 2 || bond[0] !in atoms.indices || bond[1] !in atoms.indices) continue
                        val a = atoms[bond[0]].off; val bb = atoms[bond[1]].off
                        val mb = MeshBuilder()
                        mb.rod(floatArrayOf((c[0] + a[0]).toFloat(), (c[1] + a[1]).toFloat(), (c[2] + a[2]).toFloat()),
                               floatArrayOf((c[0] + bb[0]).toFloat(), (c[1] + bb[1]).toFloat(), (c[2] + bb[2]).toFloat()),
                               0.022f)
                        if (mb.tris.isNotEmpty()) {
                            out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(),
                                           floatArrayOf(1f, 1f, 1f), 0.85f)
                        }
                    }
                } else {
                    out += beadDraw(floatArrayOf(c[0].toFloat(), c[1].toFloat(), c[2].toFloat()),
                                    ps.r.toFloat(), fa(ps.color), ps.alpha.toFloat())
                }
            }
        }
        // ---- 标注引线与标注点（文字在读数区图例，当前步金色）----
        for (l in bench.labels) {
            if (!benchShowOK(l.show)) continue
            val col = if (l.step == curStep) floatArrayOf(1f, 0.85f, 0.35f)
                      else floatArrayOf(0.85f, 0.9f, 0.95f)
            out += beadDraw(floatArrayOf(l.pos[0].toFloat(), l.pos[1].toFloat(), l.pos[2].toFloat()),
                            0.045f, col, 0.95f, "fx")
            l.leader?.let { leader ->
                out += lineDraw(listOf(
                    floatArrayOf(l.pos[0].toFloat(), l.pos[1].toFloat(), l.pos[2].toFloat()),
                    floatArrayOf(leader[0].toFloat(), leader[1].toFloat(), leader[2].toFloat())
                ), col, "fx")
            }
        }
        return out
    }

    private fun buildPlant(m: DemoModel, effProgress: Float): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；kind == "coords"，由坐标系开关控制）
        out += axesDraws(3.4f)
        val shape = m.data.shape ?: "nitric-acid"
        val stage = minOf(2, (effProgress * 3).toInt())
        val b = MeshBuilder()
        for (i in 0 until 3) {
            val x = (i * 1.9f - 1.9f)
            val col = if (i == stage) floatArrayOf(0.95f, 0.6f, 0.15f) else floatArrayOf(0.55f, 0.55f, 0.55f)
            b.cylAt(out, x, 1.1f, 0f, 0.55f, 0.55f, 2.0f, col)
            if (i < 2) {
                out += arrowDraws(floatArrayOf(x + 0.6f, 1.1f, 0f), floatArrayOf(x + 1.3f, 1.1f, 0f), floatArrayOf(1f, 0.8f, 0.2f))
            }
        }
        return out
    }

    // ---- 数学曲线 3D（Android：与 iOS 同口径；文字标注见读数面板） ----
    private fun buildCurve(m: DemoModel, effProgress: Float = 0.5f): List<Draw> {
        val out = ArrayList<Draw>()
        val shape = m.data.shape ?: "func"
        val s = 0.42f
        fun M(x: Double, y: Double) = floatArrayOf((x * s).toFloat(), (y * s).toFloat(), 0f)
        fun curveLine(pts: List<FloatArray>, color: FloatArray, kind: String = "model") {
            if (pts.size >= 2) out += lineDraw(pts, color, kind)
        }
        fun dot(pt: FloatArray, color: FloatArray, r: Float = 0.09f) {
            val b = MeshBuilder(); b.sphereAt(out, pt[0], pt[1], pt[2], r, color)
        }
        out += axesDraws(3.4f)
        val cyan = floatArrayOf(0.3f, 0.85f, 1f)
        val grey = floatArrayOf(0.7f, 0.7f, 0.7f)
        val orange = floatArrayOf(1f, 0.6f, 0.2f)
        val red = floatArrayOf(1f, 0.2f, 0.2f)
        when (shape) {
            "func" -> {
                val expr = m.data.expr ?: ""
                // 采样：与 iOS sampleFunction 同口径（|y|<=12，跳变>8 断开）
                var segs = ArrayList<ArrayList<Pair<Double, Double>>>()
                var cur = ArrayList<Pair<Double, Double>>()
                for (i in 0..240) {
                    val x = -6.0 + i * 12.0 / 240
                    val y = ExprEval.eval(expr, x, params)
                    if (y != null && kotlin.math.abs(y) <= 12) {
                        if (cur.isNotEmpty() && kotlin.math.abs(y - cur.last().second) > 8) {
                            segs.add(cur); cur = ArrayList()
                        }
                        cur.add(x to y)
                    } else if (cur.isNotEmpty()) { segs.add(cur); cur = ArrayList() }
                }
                if (cur.isNotEmpty()) segs.add(cur)
                for (seg in segs) {
                    if (seg.size >= 2) curveLine(seg.map { M(it.first, it.second) }, cyan)
                }
                // 零点（绿点）与极值点（橙点）
                for (seg in segs) {
                    for (i in 1 until seg.size) {
                        val (ax, ay) = seg[i - 1]; val (bx, by) = seg[i]
                        if ((ay < 0 && by > 0) || (ay > 0 && by < 0)) {
                            val t = kotlin.math.abs(ay) / (kotlin.math.abs(ay) + kotlin.math.abs(by))
                            dot(M(ax + (bx - ax) * t, 0.0), floatArrayOf(0.2f, 0.9f, 0.2f))
                        }
                    }
                }
            }
            "conic-ellipse", "conic-ellipse-focus" -> {
                // BENCHMARK-3D math-conic-ellipse：顶点 A1/A2/B1/B2 + 焦点 F1/F2 + 长短轴/准线虚线
                // （字母见读数行；动点 P 与焦半径由 overlay 描迹，|PF1|+|PF2|=2a）
                val a = p("a", 3.0); val b = p("b", 2.0)
                val pts = (0..120).map { i -> val t = i / 120.0 * 2 * PI; M(a * cos(t), b * sin(t)) }
                out += glowDraws(pts, cyan, 0.028f)
                val c = sqrt(maxOf(a * a - b * b, 0.0))
                dot(M(c, 0.0), red); dot(M(-c, 0.0), red)
                val white = floatArrayOf(1f, 1f, 1f)
                dot(M(a, 0.0), white); dot(M(-a, 0.0), white)
                dot(M(0.0, b), white); dot(M(0.0, -b), white); dot(M(0.0, 0.0), white)
                out += dashedDraws(M(-a, 0.0), M(a, 0.0), floatArrayOf(0.8f, 0.8f, 0.8f))
                out += dashedDraws(M(0.0, -b), M(0.0, b), floatArrayOf(0.8f, 0.8f, 0.8f))
                val ecc = if (a > 0) c / a else 0.0
                if (ecc > 0.01) {
                    val dx = a / ecc
                    val gold = floatArrayOf(1f, 0.8f, 0.25f)
                    out += dashedDraws(M(dx, -b - 1), M(dx, b + 1), gold)
                    out += dashedDraws(M(-dx, -b - 1), M(-dx, b + 1), gold)
                }
            }
            "conic-hyperbola", "conic-hyperbola-asym" -> {
                val a = p("a", 2.0); val b = p("b", 2.0)
                for (sgn in listOf(-1.0, 1.0)) {
                    for (sgnY in listOf(1.0, -1.0)) {
                        val pts = (0..60).map { i ->
                            val x = a + i / 60.0 * 4
                            val y = b * sqrt(maxOf(x * x / (a * a) - 1, 0.0))
                            M(sgn * x, sgnY * y)
                        }
                        curveLine(pts, cyan)
                    }
                }
                curveLine(listOf(M(-6.0, -6 * b / a), M(6.0, 6 * b / a)), grey, "fx")
                curveLine(listOf(M(-6.0, 6 * b / a), M(6.0, -6 * b / a)), grey, "fx")
                val c = sqrt(a * a + b * b)
                dot(M(c, 0.0), red)
            }
            "conic-parabola-right" -> {
                val pp = p("p", 2.0)
                val pts = (0..80).map { i -> val y = -4 + i / 80.0 * 8; M(y * y / (2 * pp), y) }
                curveLine(pts, cyan)
                dot(M(pp / 2, 0.0), red)
                curveLine(listOf(M(-pp / 2, -4.0), M(-pp / 2, 4.0)), grey, "fx")
            }
            "conic-parabola-left" -> {
                val pp = p("p", 2.0)
                val pts = (0..80).map { i -> val y = -4 + i / 80.0 * 8; M(-y * y / (2 * pp), y) }
                curveLine(pts, cyan)
                dot(M(-pp / 2, 0.0), red)
                curveLine(listOf(M(pp / 2, -4.0), M(pp / 2, 4.0)), grey, "fx")
            }
            "conic-parabola-up", "conic-parabola-focus" -> {
                val pp = p("p", 2.0)
                val pts = (0..80).map { i -> val x = -4 + i / 80.0 * 8; M(x, x * x / (2 * pp)) }
                curveLine(pts, cyan)
                dot(M(0.0, pp / 2), red)
                curveLine(listOf(M(-6.0, -pp / 2), M(6.0, -pp / 2)), grey, "fx")
            }
            "conic-parabola-down" -> {
                val pp = p("p", 2.0)
                val pts = (0..80).map { i -> val x = -4 + i / 80.0 * 8; M(x, -x * x / (2 * pp)) }
                curveLine(pts, cyan)
                dot(M(0.0, -pp / 2), red)
                curveLine(listOf(M(-6.0, pp / 2), M(6.0, pp / 2)), grey, "fx")
            }
            "conic-circle-std" -> {
                val r = p("r", 2.0); val a = p("a", 0.0); val b = p("b", 0.0)
                val pts = (0..120).map { i -> val t = i / 120.0 * 2 * PI; M(a + r * cos(t), b + r * sin(t)) }
                curveLine(pts, cyan)
                dot(M(a, b), red)
            }
            "conic-line-circle" -> {
                val r = p("r", 2.0); val d = p("d", 1.0)
                val pts = (0..120).map { i -> val t = i / 120.0 * 2 * PI; M(r * cos(t), r * sin(t)) }
                curveLine(pts, cyan)
                curveLine(listOf(M(-5.0, d), M(5.0, d)), orange)
            }
            "conic-chord" -> {
                // v9.22：兜底 r 与数据默认一致（math-conic-chord：r=4）；旧版 r=2。
                val r = p("r", 4.0); val d = p("d", 1.0)
                val pts = (0..120).map { i -> val t = i / 120.0 * 2 * PI; M(r * cos(t), r * sin(t)) }
                curveLine(pts, cyan)
                val half = sqrt(maxOf(r * r - d * d, 0.0))
                curveLine(listOf(M(-half, d), M(half, d)), orange)
                dot(M(-half, d), red); dot(M(half, d), red)
            }
            "conic-tangent" -> {
                // v9.27：r 兜底与数据默认一致（math-conic-tangent：r=3）；旧版 r=2。
                val r = p("r", 3.0); val k = p("k", 1.0)
                val pts = (0..120).map { i -> val t = i / 120.0 * 2 * PI; M(r * cos(t), r * sin(t)) }
                curveLine(pts, cyan)
                val phi = atan2(-1.0, k)
                val tx = r * cos(phi); val ty = r * sin(phi)
                dot(M(tx, ty), red)
                val dx = -sin(phi); val dy = cos(phi)
                curveLine(listOf(M(tx - dx * 3, ty - dy * 3), M(tx + dx * 3, ty + dy * 3)), orange)
                val b2 = MeshBuilder(); b2.rodAt(out, M(0.0, 0.0), M(tx, ty), 0.02f, floatArrayOf(1f, 1f, 1f))
            }
            "conic-line-ellipse" -> {
                // v9.26：兜底与数据默认一致（math-conic-line-ellipse：a=4、b=3、k=0、d=1）；旧版 a=3、b=2、k=0.5。
                val a = p("a", 4.0); val b = p("b", 3.0); val k = p("k", 0.0); val d = p("d", 1.0)
                val pts = (0..120).map { i -> val t = i / 120.0 * 2 * PI; M(a * cos(t), b * sin(t)) }
                curveLine(pts, cyan)
                curveLine(listOf(M(-5.0, -5 * k + d), M(5.0, 5 * k + d)), orange)
            }
            "conic-section" -> {
                // BENCHMARK-3D math-conic-section：双圆锥(α 真实锥面)+切割平面+真实交线发光+动点P
                // 旧版固定单圆锥+斜板无截面曲线，现废弃（与 iOS 同数学）
                val alphaDeg = p("alpha", 30.0); val thetaDeg = p("theta", 60.0)
                val alpha = alphaDeg * PI / 180; val theta = thetaDeg * PI / 180
                val coneH = 2.6; val coneR = coneH * kotlin.math.tan(alpha)
                val coneCol = floatArrayOf(0.4f, 0.7f, 1f)
                val b3 = MeshBuilder()
                b3.cylAt(out, 0f, (0.6 + coneH / 2).toFloat(), 0f, 0.02f, coneR.toFloat(),
                    coneH.toFloat(), coneCol, 0.4f)
                b3.cylAt(out, 0f, (0.6 - coneH / 2).toFloat(), 0f, coneR.toFloat(), 0.02f,
                    coneH.toFloat(), coneCol, 0.4f)
                dot(floatArrayOf(0f, 0.6f, 0f), floatArrayOf(1f, 1f, 1f), 0.07f) // 顶点
                out += dashedDraws(floatArrayOf(0f, -2.4f, 0f), floatArrayOf(0f, 3.6f, 0f),
                    floatArrayOf(0.85f, 0.85f, 0.85f)) // 轴线
                out += lineDraw(listOf(floatArrayOf(0f, 0.6f, 0f),
                    floatArrayOf(coneR.toFloat(), (0.6 + coneH).toFloat(), 0f)),
                    floatArrayOf(1f, 1f, 1f)) // 母线
                val planeY = 1.7
                val plane = modelMatrix(0f, planeY.toFloat(), 0f, rz = (90 - thetaDeg).toFloat())
                val pb = MeshBuilder(); pb.box(0f, 0f, 0f, 4.6f, 0.05f, 3.4f)
                out += triDraw(pb.tris.toFloatArray(), pb.normals.toFloatArray(), floatArrayOf(1f, 0.8f, 0.2f), 0.45f, model = plane)
                val nrmX = cos(theta); val nrmY = -sin(theta)
                val sectionPts = ArrayList<FloatArray>()
                for (i in 0..180) {
                    val phi = i / 180.0 * 2 * PI
                    for (sgn in listOf(1.0, -1.0)) {
                        val dx = sin(alpha) * cos(phi); val dy = sgn * cos(alpha)
                        val denom = nrmX * dx + nrmY * dy
                        if (kotlin.math.abs(denom) < 1e-6) continue
                        val sc2 = nrmY * (planeY - 0.6) / denom
                        if (sc2 <= 0.05 || sc2 > 6) continue
                        sectionPts += floatArrayOf((sc2 * dx).toFloat(), (0.6 + sc2 * dy).toFloat(),
                            (sc2 * sin(alpha) * sin(phi)).toFloat())
                    }
                }
                sectionPts.sortBy { kotlin.math.atan2(it[2].toDouble(), it[0].toDouble()) }
                var seg = ArrayList<FloatArray>()
                fun flushSeg() {
                    if (seg.size >= 2) out += glowDraws(seg, floatArrayOf(1f, 0.45f, 0.3f), 0.04f)
                    seg = ArrayList()
                }
                for (pt in sectionPts) {
                    val last = seg.lastOrNull()
                    if (last != null) {
                        val ddx = pt[0] - last[0]; val ddy = pt[1] - last[1]; val ddz = pt[2] - last[2]
                        if (sqrt(ddx * ddx + ddy * ddy + ddz * ddz) > 0.85f) flushSeg()
                    }
                    seg += pt
                }
                flushSeg()
                if (sectionPts.isNotEmpty()) {
                    val idx = (effProgress * (sectionPts.size - 1)).toInt()
                        .coerceIn(0, sectionPts.size - 1)
                    out += beadDraw(sectionPts[idx], 0.11f, floatArrayOf(1f, 0.3f, 0.3f), kind = "fx")
                }
            }
            "energy-curve" -> {
                val ea = p("Ea", 100.0)
                fun hump(x: Double, pk: Double) = pk * exp(-(x - 3) * (x - 3) / 2) - 92 * (x / 6) * (x / 6)
                for ((pk, col, kind) in listOf(
                    Triple(ea, grey, "model"),
                    Triple(ea * 0.6, orange, "fx")
                )) {
                    val pts = (0..80).map { i -> val x = i / 80.0 * 6; M(x - 3, hump(x, pk) / 40) }
                    curveLine(pts, col, kind)
                }
            }
            "vector-add", "vector-proj", "vector-dot", "vector-angle", "vector-coord", "vector-decomp", "vector-collinear" -> {
                // v9.7 Lane 4 复核返工（与 iOS 同口径）：
                // ① vector-coord 的数据参数是 x1/y1/x2/y2，之前读 ax/ay/bx/by 默认值，四个分量滑杆拖了没反应；
                // ② vector-decomp 外层又画了一支青色 a 箭头，与内层绿色分解向量 a 重叠；
                // ③ vector-collinear 外层又画了一支橙色 b 箭头，与内层 b=λa 箭头重叠。两处外层箭头现按形状抑制。
                // v9.22：兜底按形状取各模型自身数据默认（缺参时画面与读数一致）；旧版全形状 (2,1)/(1,2)。
                val (dAx, dAy, dBx, dBy) = when (shape) {
                    "vector-proj" -> doubleArrayOf(2.0, 1.0, 3.0, 0.0)   // math-vector-proj：a=(2,1)、b=(3,0)
                    "vector-dot" -> doubleArrayOf(3.0, 0.0, 2.0, 2.0)    // math-vector-dot：a=(3,0)、b=(2,2)
                    "vector-angle" -> doubleArrayOf(3.0, 1.0, 1.0, 3.0)  // math-vector-angle：a=(3,1)、b=(1,3)
                    else -> doubleArrayOf(2.0, 1.0, 1.0, 2.0)            // vector-add / collinear / decomp
                }
                val ax = if (shape == "vector-coord") p("x1", 2.0) else p("ax", dAx)
                val ay = if (shape == "vector-coord") p("y1", 1.0) else p("ay", dAy)
                val bx = if (shape == "vector-coord") p("x2", 1.0) else p("bx", dBx)
                val by = if (shape == "vector-coord") p("y2", 2.0) else p("by", dBy)
                val o = M(0.0, 0.0)
                if (shape != "vector-decomp") out += arrowDraws(o, M(ax, ay), cyan)
                if (shape != "vector-decomp" && shape != "vector-collinear") out += arrowDraws(o, M(bx, by), orange)
                when (shape) {
                    "vector-add", "vector-coord" -> {
                        val sum = M(ax + bx, ay + by)
                        out += arrowDraws(o, sum, floatArrayOf(0.2f, 0.9f, 0.2f))
                        curveLine(listOf(M(ax, ay), sum), grey, "fx")
                        curveLine(listOf(M(bx, by), sum), grey, "fx")
                    }
                    "vector-proj" -> {
                        val dotAB = ax * bx + ay * by; val bb = bx * bx + by * by
                        val t = if (bb > 0) dotAB / bb else 0.0
                        val foot = M(bx * t, by * t)
                        out += arrowDraws(o, foot, floatArrayOf(0.2f, 0.9f, 0.2f))
                        curveLine(listOf(M(ax, ay), foot), grey, "fx")
                    }
                    "vector-decomp" -> {
                        val x = p("x", 2.0); val y = p("y", 1.0)
                        out += arrowDraws(o, M(2.0, 0.0), grey)
                        out += arrowDraws(o, M(0.0, 2.0), grey)
                        val avec = M(x, y)
                        out += arrowDraws(o, avec, floatArrayOf(0.2f, 0.9f, 0.2f))
                        curveLine(listOf(M(x, 0.0), avec), grey, "fx")
                        curveLine(listOf(M(0.0, y), avec), grey, "fx")
                    }
                    "vector-collinear" -> {
                        val k = p("k", 2.0)
                        out += arrowDraws(o, M(ax * k, ay * k), orange)
                    }
                }
            }
            "chart-sum-geo", "chart-arith-sum" -> {
                val isGeo = shape == "chart-sum-geo"
                // v9.27：n 兜底按 shape 取数据默认（等比 n=10；等差 n=5）；旧版两形状统一 n=5。
                val n = maxOf(1, p("n", if (isGeo) 10.0 else 5.0).toInt())
                val a1 = p("a1", 1.0)
                val b4 = MeshBuilder()
                for (i in 0 until n) {
                    // v9.22：等差和兜底 d 与数据默认一致（math-chart-arith-sum：d=1）；旧版 d=2。
                    // v9.27：等比 q 兜底与数据默认一致（math-chart-sum-geo：q=2）；旧版 q=0.5。
                    val term = if (isGeo) a1 * p("q", 2.0).pow(i) else a1 + p("d", 1.0) * i
                    val h = maxOf(term * 0.35, 0.05).toFloat()
                    b4.boxAt(out, ((i - n / 2) * 0.7).toFloat(), h / 2, 0f, 0.45f, h, 0.45f, floatArrayOf(0.3f, 0.7f, 1f))
                }
            }
            "chart-binomial" -> {
                val n = maxOf(1, p("n", 5.0).toInt()); val pp = p("p", 0.5)
                val b5 = MeshBuilder()
                for (k in 0..n) {
                    val pmf = True3DMath.binomialPMF(n, k, pp)
                    val h = maxOf(pmf * 8, 0.05).toFloat()
                    b5.boxAt(out, ((k - n / 2) * 0.7).toFloat(), h / 2, 0f, 0.45f, h, 0.45f, floatArrayOf(0.3f, 0.7f, 1f))
                }
            }
            "chart-normal" -> {
                val mu = p("mu", 0.0); val sigma = p("sigma", 1.0)
                val pts = (0..120).map { i ->
                    val x = mu - 4 * sigma + i / 120.0 * 8 * sigma
                    M(x, True3DMath.normalPDF(x, mu, sigma) * 6)
                }
                curveLine(pts, cyan)
                curveLine(listOf(M(mu - sigma, 0.0), M(mu - sigma, True3DMath.normalPDF(mu - sigma, mu, sigma) * 6)), grey, "fx")
                curveLine(listOf(M(mu + sigma, 0.0), M(mu + sigma, True3DMath.normalPDF(mu + sigma, mu, sigma) * 6)), grey, "fx")
            }
            "chart-freq", "chart-freq-line", "chart-median" -> {
                // v9.9 Lane D 复核返工：w（组距）滑杆原先不读，组数/形状写死 5 组；步骤②承诺“拖组距：
                // 组数变化，形状跟着变”。现组数由 w 驱动（freq/freq-line：组数 = clamp(round(25/w),3,10)，
                // w=5 时仍为 5 组，默认画面不变；median：组数 = n，w 驱动中位数数据值），频率为示意分布，面积和为 1。
                // 另修潜伏 bug：旧代码用 medianX == 0 作哨兵，中位数落在中间组（x=0）时竖线会右偏一组。
                val w = p("w", if (shape == "chart-median") 1.0 else 5.0)
                val gCount = if (shape == "chart-median") maxOf(3, minOf(8, p("n", 5.0).toInt()))
                    else maxOf(3, minOf(10, (25 / w).roundToInt()))
                val freqs: List<Double>
                if (gCount == 5) {
                    freqs = listOf(0.1, 0.2, 0.4, 0.2, 0.1)
                } else {
                    val weights = (0 until gCount).map { minOf((it + 1).toDouble(), (gCount - it).toDouble()) }
                    val wSum = weights.sum()
                    freqs = weights.map { it / wSum }
                }
                val spacing = 3.75 / gCount
                val barW = minOf(0.6, spacing * 0.8)
                val b6 = MeshBuilder()
                var midPts = ArrayList<FloatArray>()
                var cumF = 0.0; var medianX = 0.0; var medianData = 0.0; var medianFound = false
                for (i in 0 until gCount) {
                    val h = (freqs[i] * 6).toFloat()
                    val x = ((i - (gCount - 1) / 2.0) * spacing).toFloat()
                    b6.boxAt(out, x, h / 2, 0f, barW.toFloat(), h, 0.45f, floatArrayOf(0.3f, 0.7f, 1f))
                    midPts += floatArrayOf(x, h / 2, 0f)
                    val before = cumF
                    cumF += freqs[i]
                    if (!medianFound && cumF >= 0.5) {
                        medianFound = true
                        medianX = x.toDouble()
                        medianData = (i + (0.5 - before) / freqs[i]) * w
                    }
                }
                if (shape == "chart-freq-line") curveLine(midPts, orange)
                if (shape == "chart-median") {
                    curveLine(listOf(floatArrayOf(medianX.toFloat(), 0f, 0f), floatArrayOf(medianX.toFloat(), 3f, 0f)), orange, "fx")
                }
            }
            "chart-scatter", "chart-regression" -> {
                val r = p("r", 0.8); val n = maxOf(3, p("n", 10.0).toInt())
                val spread = (1 - kotlin.math.abs(r)) * 1.5 + 0.15
                for (i in 0 until n) {
                    val x = -2.5 + i * 5.0 / maxOf(n - 1, 1)
                    val y = x * 0.7 + sin(i * 2.3) * spread
                    dot(M(x, y), cyan, 0.07f)
                }
                if (shape == "chart-regression") {
                    // v9.27：b 兜底与数据默认一致（math-chart-regression：b=0.8）；旧版 b=0.7。
                    val b = p("b", 0.8); val a = p("a", 0.0)
                    curveLine(listOf(M(-3.0, -3 * b + a), M(3.0, 3 * b + a)), orange)
                }
            }
        }
        return out
    }

    // ---- 生物 3D（Android：与 iOS 同口径；文字标注见读数面板） ----
    private fun buildBio(m: DemoModel, effProgress: Float = 0.5f): List<Draw> {
        val out = ArrayList<Draw>()
        // v9.14 Lane F O3：bio3d 坐标系补齐到全部分支（原只在 evolution/population 两分支，见下删除的两行）
        out += axesDraws(2.6f)
        val shape = m.data.shape ?: "dna"
        val phase = p("phase", 0.0).toInt()
        val b = MeshBuilder()
        fun dot(x: Double, y: Double, z: Double, color: FloatArray, r: Float = 0.12f) {
            b.sphereAt(out, x.toFloat(), y.toFloat(), z.toFloat(), r, color)
        }
        fun chrom(x: Double, y: Double, z: Double, color: FloatArray) {
            b.rodAt(out, floatArrayOf((x - 0.18).toFloat(), (y - 0.3).toFloat(), z.toFloat()),
                floatArrayOf((x + 0.18).toFloat(), (y + 0.3).toFloat(), z.toFloat()), 0.05f, color)
            b.rodAt(out, floatArrayOf((x + 0.18).toFloat(), (y - 0.3).toFloat(), z.toFloat()),
                floatArrayOf((x - 0.18).toFloat(), (y + 0.3).toFloat(), z.toFloat()), 0.05f, color)
        }
        fun rodP(a: FloatArray, bb: FloatArray, r: Float, color: FloatArray, kind: String = "model") {
            b.rodAt(out, a, bb, r, color, kind)
        }
        when (shape) {
            "dna", "dna-replication" -> {
                // BENCHMARK-3D bio-dna：磷酸球—脱氧核糖块交替骨架、四色碱基半档、
                // A—T 两条/G—C 三条氢键虚线、5'→3' 反向箭头、螺距尺寸线、进程逐对高亮（与 iOS 同几何）
                val turns = p("turns", 2.0).toInt()
                val bp = maxOf(1, p("bp", 10.0).toInt())
                val rot = p("rot", 0.0) * PI / 180
                val cosR = cos(rot).toFloat(); val sinR = sin(rot).toFloat()
                fun rp(x: Double, y: Double, z: Double) = floatArrayOf(
                    (x * cosR + z * sinR).toFloat(), y.toFloat(), (-x * sinR + z * cosR).toFloat())
                val nPairs = minOf(bp, turns * 10)
                val seq = listOf("A", "T", "G", "C", "A", "G", "T", "C", "G", "A")
                val comp = mapOf("A" to "T", "T" to "A", "G" to "C", "C" to "G")
                val baseCol = mapOf(
                    "A" to floatArrayOf(0.95f, 0.4f, 0.4f), "T" to floatArrayOf(0.3f, 0.7f, 1f),
                    "G" to floatArrayOf(0.3f, 0.85f, 0.45f), "C" to floatArrayOf(1f, 0.8f, 0.25f))
                val phosphate = floatArrayOf(0.95f, 0.6f, 0.2f)
                val sugar = floatArrayOf(0.75f, 0.55f, 0.95f)
                val highlight = (effProgress * nPairs).toInt().coerceIn(0, maxOf(0, nPairs - 1))
                var prev1: FloatArray? = null
                var prev2: FloatArray? = null
                for (i in 0 until nPairs) {
                    val ang = i * PI / 5
                    val y = -2.2 + i * 0.44
                    val p1 = rp(cos(ang), y, sin(ang))
                    val p2 = rp(cos(ang + PI), y, sin(ang + PI))
                    prev1?.let { rodP(it, p1, 0.04f, phosphate) }
                    prev2?.let { rodP(it, p2, 0.04f, sugar) }
                    prev1 = p1; prev2 = p2
                    b.sphereAt(out, p1[0], p1[1], p1[2], 0.11f, phosphate)
                    val sg1 = rp(cos(ang) * 0.88, y + 0.1, sin(ang) * 0.88)
                    b.boxAt(out, sg1[0], sg1[1], sg1[2], 0.16f, 0.16f, 0.16f, sugar)
                    b.sphereAt(out, p2[0], p2[1], p2[2], 0.11f, sugar)
                    val sg2 = rp(cos(ang + PI) * 0.88, y + 0.1, sin(ang + PI) * 0.88)
                    b.boxAt(out, sg2[0], sg2[1], sg2[2], 0.16f, 0.16f, 0.16f, phosphate)
                    val b1 = seq[i % seq.size]; val b2 = comp[b1] ?: "T"
                    val mid1 = rp(cos(ang) * 0.18, y, sin(ang) * 0.18)
                    val mid2 = rp(cos(ang + PI) * 0.18, y, sin(ang + PI) * 0.18)
                    val rungR = if (i == highlight) 0.085f else 0.055f
                    rodP(rp(cos(ang) * 0.85, y, sin(ang) * 0.85), mid1, rungR, baseCol[b1]!!)
                    rodP(rp(cos(ang + PI) * 0.85, y, sin(ang + PI) * 0.85), mid2, rungR, baseCol[b2]!!)
                    val hBonds = if (b1 == "A" || b1 == "T") 2 else 3
                    for (hb in 0 until hBonds) {
                        val off = (hb - (hBonds - 1) / 2.0) * 0.09
                        out += dashedDraws(
                            floatArrayOf(mid1[0], (y + off).toFloat(), mid1[2]),
                            floatArrayOf(mid2[0], (y + off).toFloat(), mid2[2]),
                            floatArrayOf(1f, 1f, 1f), "model")
                    }
                }
                out += arrowDraws(floatArrayOf(-1.55f, -2.2f, 0f), floatArrayOf(-1.55f, 1.8f, 0f), phosphate)
                out += arrowDraws(floatArrayOf(1.55f, 1.8f, 0f), floatArrayOf(1.55f, -2.2f, 0f), sugar)
                out += dashedDraws(floatArrayOf(1.9f, -2.2f, 0f), floatArrayOf(1.9f, 2.2f, 0f),
                    floatArrayOf(0.8f, 0.8f, 0.8f))
            }
            "gene-expression" -> {
                // v9.7 Lane 4 复核返工：phase 滑杆原先不驱动任何画面，现按步骤分阶段高亮
                // （0 转录：DNA 行亮；1 加工：mRNA 行亮；2 翻译：核糖体 + 多肽亮；3 全部）
                val dim = floatArrayOf(0.45f, 0.45f, 0.45f)
                val dnaCol = if (phase == 0 || phase >= 3) floatArrayOf(0.95f, 0.6f, 0.2f) else dim
                val mrnaCol = if (phase == 1 || phase >= 3) floatArrayOf(0.3f, 0.85f, 0.5f) else dim
                val riboCol = if (phase == 2 || phase >= 3) floatArrayOf(0.6f, 0.5f, 0.95f) else dim
                val pepCol = if (phase == 2 || phase >= 3) floatArrayOf(1f, 0.4f, 0.4f) else dim
                for (i in 0 until 6) dot(-2.0 + i * 0.3, 1.2, 0.0, dnaCol, 0.14f)
                for (i in 0 until 6) dot(-2.0 + i * 0.3, 0.2, 0.0, mrnaCol, 0.11f)
                b.sphereAt(out, 1.2f, -0.8f, 0f, 0.45f, riboCol)
                for (i in 0 until 5) dot(0.4 + i * 0.3, -1.6, 0.0, pepCol, 0.11f)
                out += arrowDraws(floatArrayOf(-1.0f, 1.2f, 0f), floatArrayOf(-1.0f, 0.4f, 0f), floatArrayOf(1f, 1f, 1f))
                out += arrowDraws(floatArrayOf(0.0f, 0.2f, 0f), floatArrayOf(0.8f, -0.6f, 0f), floatArrayOf(1f, 1f, 1f))
            }
            "genetic-code" -> {
                val idx = minOf(maxOf(p("codon", 0.0).toInt(), 0), 3)
                for (i in 0 until 4) {
                    val col = if (i == idx) floatArrayOf(0.95f, 0.6f, 0.15f) else floatArrayOf(0.5f, 0.5f, 0.5f)
                    b.boxAt(out, ((i % 2) * 1.4f - 0.7f), (1.0f - (i / 2) * 0.9f), 0f, 1.1f, 0.6f, 0.2f, col)
                }
            }
            "blood-type" -> {
                for (r in 0 until 2) for (c in 0 until 2) {
                    b.boxAt(out, (c * 1.3f - 0.65f), (0.8f - r * 0.9f), 0f, 1.0f, 0.6f, 0.2f, floatArrayOf(0.3f, 0.7f, 1f))
                }
            }
            "mendel" -> {
                val heights = listOf(0.9, 1.8, 0.9)
                for (i in 0 until 3) {
                    val col = if (i == 2) floatArrayOf(0.9f, 0.5f, 0.3f) else floatArrayOf(0.3f, 0.7f, 1f)
                    val h = heights[i].toFloat()
                    b.boxAt(out, ((i - 1) * 1.0f), h / 2, 0f, 0.6f, h, 0.5f, col)
                }
            }
            "evolution" -> {
                // v9.27：补读 t（bio-evolution 数据默认 t=5、s=0.5）；旧版 builder 只读 s，t 只出现在 iOS 的
                // “t=%.0f 代”标注与两端读数。t 驱动当前代标记点（红点落在曲线 t 处，与读数频率公式同式）；
                // GL 无钉住文字，代数文案见读数面板（t = 5 代，选择强度 s = 0.5）。
                val t = p("t", 5.0)
                val s = p("s", 0.5)
                val pts = (0..60).map { i ->
                    val tt = i / 60.0 * 10
                    val freq = 0.5 / (1 + exp(-s * (tt - 5))) + 0.1
                    floatArrayOf((tt * 0.4 - 2).toFloat(), (freq * 3 - 0.5).toFloat(), 0f)
                }
                out += lineDraw(pts, floatArrayOf(0.3f, 0.85f, 1f))
                val freqT = 0.5 / (1 + exp(-s * (t - 5))) + 0.1
                dot(t * 0.4 - 2, freqT * 3 - 0.5, 0.0, floatArrayOf(1f, 0.2f, 0.2f), 0.15f)
            }
            "cell" -> {
                val layer = p("layer", 0.0).toInt()
                b.sphereAt(out, 0f, 0.5f, 0f, 1.8f, floatArrayOf(0.5f, 0.8f, 1f), if (layer == 0) 0.25f else 0.08f)
                b.sphereAt(out, -0.5f, 0.8f, 0f, 0.6f, floatArrayOf(0.7f, 0.5f, 0.95f))
                b.sphereAt(out, 0.8f, 0.2f, 0.5f, 0.3f, floatArrayOf(0.95f, 0.6f, 0.2f))
                b.boxAt(out, 0.3f, -0.8f, 0f, 0.9f, 0.15f, 0.4f, floatArrayOf(0.3f, 0.8f, 0.5f))
                b.boxAt(out, -0.9f, -0.7f, 0.3f, 0.7f, 0.4f, 0.3f, floatArrayOf(1f, 0.8f, 0.3f))
            }
            "photosynthesis" -> {
                // BENCHMARK-3D bio-photosynthesis：双层膜+基粒类囊体堆叠+基质卡尔文环+粒子流（与 iOS 同几何）
                val light = p("light", 2.0)
                val prog = effProgress.toDouble()
                fun frac(x: Double) = x - kotlin.math.floor(x)
                val dimP = floatArrayOf(0.45f, 0.45f, 0.45f)
                val lightCol = if (phase == 0 || phase >= 3) floatArrayOf(0.1f, 0.55f, 0.25f) else dimP
                val darkCol = if (phase == 1 || phase >= 3) floatArrayOf(0.15f, 0.7f, 0.3f) else dimP
                val prodCol = if (phase == 2 || phase >= 3) floatArrayOf(1f, 0.85f, 0.3f) else dimP
                val gold = floatArrayOf(1f, 0.79f, 0.24f)
                val cyan = floatArrayOf(0.3f, 0.85f, 1f)
                // 双层膜（椭球以球体近似 + 缩放矩阵）
                for ((rr, al) in listOf(1.25f to 0.28f, 1.12f to 0.4f)) {
                    val mb = MeshBuilder(); mb.sphere(0f, 0f, 0f, rr)
                    val scaleM = floatArrayOf(1.5f, 0f, 0f, 0f, 0f, 0.78f, 0f, 0f,
                        0f, 0f, 0.78f, 0f, 0f, 0.5f, 0f, 1f)
                    out += triDraw(mb.tris.toFloatArray(), mb.normals.toFloatArray(), darkCol, al, model = scaleM)
                }
                for (stack in 0 until 3) {
                    val sx = -1.15 + stack * 0.75
                    for (layer in 0 until 4) {
                        b.cylAt(out, sx.toFloat(), (0.35 + layer * 0.17).toFloat(), 0f,
                            0.3f, 0.3f, 0.09f, lightCol)
                    }
                    if (stack < 2) rodP(floatArrayOf((sx + 0.3).toFloat(), 0.62f, 0f),
                        floatArrayOf((sx + 0.45).toFloat(), 0.62f, 0f), 0.035f, lightCol)
                }
                val ringPts = (0..48).map { i ->
                    val f = i / 48.0 * 2 * PI
                    floatArrayOf((1.15 + 0.42 * cos(f)).toFloat(), (0.75 + 0.42 * sin(f)).toFloat(), 0.25f)
                }
                out += glowDraws(ringPts, prodCol, 0.025f)
                val ca = prog * 2 * PI
                dot(1.15 + 0.42 * cos(ca), 0.75 + 0.42 * sin(ca), 0.25, prodCol, 0.09f)
                b.sphereAt(out, -2.5f, 2.6f, 0f, 0.3f, gold) // 太阳
                for (i in 0 until maxOf(1, light.toInt())) {
                    val off = i * 0.45
                    out += arrowDraws(floatArrayOf((-2.3 + off).toFloat(), 2.4f, 0f),
                        floatArrayOf((-1.2 + off).toFloat(), 1.15f, 0f), gold)
                }
                for (i in 0 until 5) {
                    val f = frac(prog + i / 5.0)
                    dot(-2.4 + f * 1.3, -0.5 + f * 0.9, 0.3, cyan, 0.07f) // H2O 入
                }
                for (i in 0 until maxOf(1, (light * 3).toInt())) {
                    val f = frac(prog * 1.4 + i / 6.0)
                    dot(-1.0 + (i % 3) * 0.55, 1.15 + f * 1.1, 0.25,
                        floatArrayOf(1f, 1f, 1f), 0.075f) // O2 气泡上升
                }
                for (i in 0 until 6) {
                    val f = frac(prog * 1.2 + i / 6.0)
                    dot(-0.5 + f * 1.5, 0.95 - sin(f * PI) * 0.35, 0.35,
                        if (i % 2 == 0) gold else cyan, 0.065f) // ATP/NADPH
                }
                out += arrowDraws(floatArrayOf(2.6f, 1.9f, 0f), floatArrayOf(1.55f, 1.15f, 0.2f), cyan) // CO2 入
                out += arrowDraws(floatArrayOf(1.55f, 0.35f, 0.2f), floatArrayOf(2.6f, -0.35f, 0f), prodCol) // 糖类出
            }
            "respiration" -> {
                val mito = MeshBuilder()
                mito.sphere(0f, 0.5f, 0f, 1.0f)
                out += triDraw(mito.tris.toFloatArray(), mito.normals.toFloatArray(), floatArrayOf(0.95f, 0.6f, 0.2f), 0.5f)
                for (i in 0 until 3) {
                    val col = if (i == phase) floatArrayOf(0.95f, 0.6f, 0.15f) else floatArrayOf(0.5f, 0.5f, 0.5f)
                    b.sphereAt(out, (-1.5f + i * 1.5f), 1.8f, 0f, 0.18f, col)
                }
            }
            "meiosis" -> {
                val cols = listOf(floatArrayOf(0.95f, 0.4f, 0.4f), floatArrayOf(0.3f, 0.7f, 1f))
                for (i in 0 until 4) chrom(-1.2 + (i % 2) * 1.2, 1.2 - (i / 2) * 1.2, 0.0, cols[i / 2])
            }
            "immunity" -> {
                // v9.7 Lane 4：line 之前在 GL 里完全无表现，现以当前节点高亮颜色区分
                // （0 体液免疫：橙色；1 细胞免疫：红色），两条线的阶段名见读数区
                val line = p("line", 0.0).toInt()
                val hl = if (line == 0) floatArrayOf(0.95f, 0.6f, 0.15f) else floatArrayOf(1f, 0.3f, 0.3f)
                for (i in 0 until 4) {
                    val col = if (i == phase) hl else floatArrayOf(0.6f, 0.6f, 0.6f)
                    dot(-1.8 + i * 1.2, 0.8, 0.0, col, 0.22f)
                    if (i < 3) {
                        out += arrowDraws(
                            floatArrayOf((-1.8 + i * 1.2 + 0.25).toFloat(), 0.8f, 0f),
                            floatArrayOf((-1.8 + (i + 1) * 1.2 - 0.25).toFloat(), 0.8f, 0f),
                            floatArrayOf(1f, 1f, 1f)
                        )
                    }
                }
            }
            "hormone" -> {
                // v9.7 Lane 4：glucose 滑杆原先不驱动画面，现血糖球半径随血糖值放大（3→0.24，12→0.51）
                val glu = p("glucose", 5.5)
                val gluR = (0.15 + 0.03 * glu).toFloat()
                dot(0.0, 1.2, 0.0, floatArrayOf(1f, 0.8f, 0.3f), gluR)
                dot(-1.6, -0.6, 0.0, floatArrayOf(0.3f, 0.8f, 1f), 0.22f)
                dot(1.6, -0.6, 0.0, floatArrayOf(1f, 0.5f, 0.3f), 0.22f)
                out += arrowDraws(floatArrayOf(0f, 0.9f, 0f), floatArrayOf(-1.4f, -0.4f, 0f), floatArrayOf(0.3f, 0.8f, 1f))
                out += arrowDraws(floatArrayOf(0f, 0.9f, 0f), floatArrayOf(1.4f, -0.4f, 0f), floatArrayOf(1f, 0.5f, 0.3f))
            }
            "nerve" -> {
                dot(-1.8, 0.8, 0.0, floatArrayOf(0.7f, 0.5f, 0.95f), 0.4f)
                rodP(floatArrayOf(-1.4f, 0.8f, 0f), floatArrayOf(1.8f, 0.8f, 0f), 0.08f, floatArrayOf(0.95f, 0.7f, 0.3f))
                for (i in 0 until 3) {
                    b.boxAt(out, (-0.6f + i * 0.9f), 0.8f, 0f, 0.4f, 0.3f, 0.3f, floatArrayOf(0.95f, 0.85f, 0.6f))
                }
                val pts = (0..40).map { i ->
                    val x = -1.8 + i / 40.0 * 3.6
                    val y = -1.2 + exp(-(x + 0.5) * (x + 0.5) * 4) * 1.0 - exp(-(x - 0.8) * (x - 0.8) * 6) * 0.3
                    floatArrayOf(x.toFloat(), y.toFloat(), 0f)
                }
                out += lineDraw(pts, floatArrayOf(0.3f, 0.85f, 1f))
                // v9.9 Lane D 复核返工：t/phase 滑杆原先不驱动任何画面；现 t 驱动动作电位脉冲点沿轴突移动，
                // phase 改变脉冲颜色（与读数区阶段名同口径；安卓 GL 层无 3D 文字，阶段名见读数区）。
                val tt = p("t", 5.0)
                val pulseX = (-1.4 + tt / 10 * 3.2).toFloat()
                val pulseCol = when (phase) {
                    0 -> floatArrayOf(0.7f, 0.5f, 0.95f)
                    1 -> floatArrayOf(1f, 0.3f, 0.3f)
                    2 -> floatArrayOf(1f, 0.6f, 0.2f)
                    else -> floatArrayOf(0.3f, 0.85f, 0.4f)
                }
                dot(pulseX.toDouble(), 0.8, 0.0, pulseCol, 0.16f)
            }
            "ecosystem" -> {
                val lv = p("level", 0.0).toInt()
                val nodes = listOf(
                    Triple(-1.5, 1.0, floatArrayOf(0.2f, 0.8f, 0.3f)),
                    Triple(0.0, 1.0, floatArrayOf(0.3f, 0.7f, 1f)),
                    Triple(1.5, 1.0, floatArrayOf(0.95f, 0.5f, 0.2f)),
                    Triple(0.0, -1.0, floatArrayOf(0.8f, 0.6f, 0.4f))
                )
                for ((i, n) in nodes.withIndex()) {
                    dot(n.first, n.second, 0.0, if (i == lv) n.third else floatArrayOf(0.5f, 0.5f, 0.5f), 0.3f)
                }
                out += arrowDraws(floatArrayOf(-1.2f, 1.0f, 0f), floatArrayOf(-0.3f, 1.0f, 0f), floatArrayOf(1f, 1f, 1f))
                out += arrowDraws(floatArrayOf(0.3f, 1.0f, 0f), floatArrayOf(1.2f, 1.0f, 0f), floatArrayOf(1f, 1f, 1f))
                out += arrowDraws(floatArrayOf(1.5f, 0.7f, 0f), floatArrayOf(0.3f, -0.7f, 0f), floatArrayOf(1f, 1f, 1f))
            }
            "energy-flow" -> {
                val lv = p("level", 0.0).toInt()
                val widths = listOf(2.4f, 1.5f, 0.8f)
                for (i in 0 until 3) {
                    val col = if (i == lv) floatArrayOf(0.95f, 0.6f, 0.15f) else floatArrayOf(0.3f, 0.7f, 1f)
                    b.boxAt(out, 0f, (1.2f - i * 0.8f), 0f, widths[i], 0.6f, 0.8f, col)
                }
            }
            "population" -> {
                val K = p("K", 500.0)
                val jPts = (0..60).map { i ->
                    val tt = i / 60.0 * 10
                    floatArrayOf((tt * 0.4 - 2).toFloat(), (exp(tt * 0.35) * 0.25 - 0.5).toFloat(), 0f)
                }
                val sPts = (0..60).map { i ->
                    val tt = i / 60.0 * 10
                    val sVal = K / (1 + exp(-0.8 * (tt - 5))) / K * 2.2
                    floatArrayOf((tt * 0.4 - 2).toFloat(), (sVal - 0.5).toFloat(), 0f)
                }
                out += lineDraw(jPts, floatArrayOf(0.6f, 0.6f, 0.6f), "fx")
                out += lineDraw(sPts, floatArrayOf(0.3f, 0.85f, 1f))
            }
            "phototropism" -> {
                val light = p("light", 2.0); val t = p("t", 6.0)
                val bend = minOf(light * t * 2.5, 40.0) * PI / 180
                var px = 0.0; var py = -1.5
                var prev = floatArrayOf(0f, -1.5f, 0f)
                for (i in 0 until 3) {
                    val ang = bend * (i + 1) / 3
                    px += sin(ang) * 0.7; py += cos(ang) * 0.7
                    val cur = floatArrayOf(px.toFloat(), py.toFloat(), 0f)
                    rodP(prev, cur, 0.12f, floatArrayOf(0.3f, 0.8f, 0.3f))
                    prev = cur
                }
                dot(px + 0.1, py + 0.2, 0.0, floatArrayOf(1f, 0.85f, 0.3f), 0.18f)
                out += arrowDraws(floatArrayOf(2.0f, 1.5f, 0f), floatArrayOf(0.8f, 0.5f, 0f), floatArrayOf(1f, 0.85f, 0.3f))
                for (i in 0 until 6) dot(0.25, -1.0 + i * 0.35, 0.15, floatArrayOf(0.95f, 0.6f, 0.2f), 0.06f)
                for (i in 0 until 2) dot(-0.25, -0.8 + i * 0.5, 0.15, floatArrayOf(0.95f, 0.6f, 0.2f), 0.06f)
            }
            "protein" -> {
                val t = p("t", 1.0).toInt()
                when (t) {
                    0 -> for (i in 0 until 10) dot(-2.0 + i * 0.45, 0.5, 0.0, floatArrayOf((0.3 + i * 0.05).toFloat(), 0.7f, 1f), 0.14f)
                    1 -> {
                        for (i in 0 until 24) {
                            val a = i * PI / 3
                            dot(cos(a) * 0.7, -1.5 + i * 0.13, sin(a) * 0.7, floatArrayOf(0.95f, 0.6f, 0.2f), 0.12f)
                        }
                        for (i in 0 until 3) {
                            b.boxAt(out, 1.2f, (-0.5f + i * 0.5f), 0f, 1.2f, 0.08f, 0.4f, floatArrayOf(0.3f, 0.7f, 1f))
                        }
                    }
                    else -> for (i in 0 until 16) {
                        val a = i * 1.7
                        dot(cos(a) * (0.4 + (i % 4) * 0.2), -1.0 + i * 0.13, sin(a) * 0.5, floatArrayOf(0.95f, 0.6f, 0.2f), 0.13f)
                    }
                }
            }
        }
        return out
    }
}


// ---------------------------------------------------------------------
// v9.5 Lane 2：真 3D 实时读数（与 iOS True3DReadoutView 同口径；
// Android GL 层无 3D 钉住文字，数字读数一律放下方读数面板）。
// ---------------------------------------------------------------------

/** 真 3D 模型的实时读数行（2 行，与 iOS 同口径）。 */

// ---- bench 公式读数求值器（与 iOS BenchExpr 同语法）----
// expr 只含参数键/prog 与常用函数、四则/乘方(^ 或 **)/比较/三元式；未知变量返回 null。
object BenchExpr {
    fun eval(expr: String, vars: Map<String, Double>): Double? {
        val p = Parser(expr, vars)
        val v = p.parseTernary() ?: return null
        p.skip()
        return if (p.pos >= expr.length && v.isFinite()) v else null
    }

    private class Parser(val s: String, val vars: Map<String, Double>) {
        var pos = 0
        fun skip() { while (pos < s.length && s[pos] == ' ') pos++ }
        fun eat(c: Char): Boolean {
            skip()
            if (pos < s.length && s[pos] == c) { pos++; return true }
            return false
        }
        fun eatWord(w: String): Boolean {
            skip(); val save = pos
            for (c in w) {
                if (pos < s.length && s[pos] == c) pos++ else { pos = save; return false }
            }
            if (pos < s.length && (s[pos].isLetterOrDigit() || s[pos] == '_')) {
                pos = save; return false
            }
            return true
        }
        fun parseTernary(): Double? {
            val a = parseComparison() ?: return null
            if (eatWord("if")) {
                val cond = parseComparison() ?: return null
                if (!eatWord("else")) return null
                val b = parseTernary() ?: return null
                return if (cond != 0.0) a else b
            }
            return a
        }
        fun parseComparison(): Double? {
            var a = parseAdditive() ?: return null
            while (true) {
                skip(); var op: String? = null
                for (cand in listOf(">=", "<=", "==", "!=", ">", "<")) {
                    if (s.startsWith(cand, pos)) { op = cand; pos += cand.length; break }
                }
                if (op == null) return a
                val b = parseAdditive() ?: return null
                a = when (op) {
                    ">=" -> if (a >= b) 1.0 else 0.0
                    "<=" -> if (a <= b) 1.0 else 0.0
                    "==" -> if (a == b) 1.0 else 0.0
                    "!=" -> if (a != b) 1.0 else 0.0
                    ">" -> if (a > b) 1.0 else 0.0
                    else -> if (a < b) 1.0 else 0.0
                }
            }
        }
        fun parseAdditive(): Double? {
            var a = parseMultiplicative() ?: return null
            while (true) {
                if (eat('+')) { val b = parseMultiplicative() ?: return null; a += b }
                else if (eat('-')) { val b = parseMultiplicative() ?: return null; a -= b }
                else return a
            }
        }
        fun parseMultiplicative(): Double? {
            var a = parsePower() ?: return null
            while (true) {
                skip()
                if (pos < s.length && s[pos] == '*' &&
                    !(pos + 1 < s.length && s[pos + 1] == '*')) {
                    pos++; val b = parsePower() ?: return null; a *= b
                } else if (eat('/')) {
                    val b = parsePower() ?: return null
                    if (b == 0.0) return null; a /= b
                } else return a
            }
        }
        fun parsePower(): Double? {
            val a = parseUnary() ?: return null
            skip()
            val isPow = eat('^') || (pos + 1 < s.length && s[pos] == '*' && s[pos + 1] == '*')
            if (isPow) {
                if (pos < s.length && s[pos] == '*') pos += 2
                val b = parsePower() ?: return null
                return Math.pow(a, b)
            }
            return a
        }
        fun parseUnary(): Double? {
            if (eat('-')) return parseUnary()?.let { -it }
            if (eat('+')) return parseUnary()
            return parsePrimary()
        }
        fun parsePrimary(): Double? {
            skip()
            if (pos >= s.length) return null
            if (eat('(')) {
                val v = parseTernary() ?: return null
                if (!eat(')')) return null
                return v
            }
            if (s[pos].isDigit() || s[pos] == '.') {
                val start = pos
                while (pos < s.length && (s[pos].isDigit() || s[pos] == '.')) pos++
                if (pos < s.length && (s[pos] == 'e' || s[pos] == 'E')) {
                    var j = pos + 1
                    if (j < s.length && (s[j] == '+' || s[j] == '-')) j++
                    if (j < s.length && s[j].isDigit()) {
                        pos = j
                        while (pos < s.length && s[pos].isDigit()) pos++
                    }
                }
                return s.substring(start, pos).toDoubleOrNull()
            }
            if (s[pos].isLetter() || s[pos] == '_') {
                val start = pos
                while (pos < s.length && (s[pos].isLetterOrDigit() || s[pos] == '_')) pos++
                val name = s.substring(start, pos)
                if (eat('(')) {
                    val args = ArrayList<Double>()
                    if (!eat(')')) {
                        while (true) {
                            args += parseTernary() ?: return null
                            if (eat(')')) break
                            if (!eat(',')) return null
                        }
                    }
                    return applyFunc(name, args)
                }
                vars[name]?.let { return it }
                if (name == "pi") return Math.PI
                if (name == "e") return Math.E
                return null
            }
            return null
        }
        fun applyFunc(name: String, args: List<Double>): Double? {
            val a = args.firstOrNull() ?: return null
            return when (name) {
                "sqrt" -> if (a >= 0) kotlin.math.sqrt(a) else null
                "abs" -> kotlin.math.abs(a)
                "log10" -> if (a > 0) kotlin.math.log10(a) else null
                "log", "ln" -> if (a > 0) kotlin.math.ln(a) else null
                "exp" -> kotlin.math.exp(a)
                "sin" -> kotlin.math.sin(a)
                "cos" -> kotlin.math.cos(a)
                "tan" -> kotlin.math.tan(a)
                "asin" -> if (kotlin.math.abs(a) <= 1) kotlin.math.asin(a) else null
                "acos" -> if (kotlin.math.abs(a) <= 1) kotlin.math.acos(a) else null
                "atan" -> kotlin.math.atan(a)
                "min" -> args.minOrNull()
                "max" -> args.maxOrNull()
                "floor" -> kotlin.math.floor(a)
                "ceil" -> kotlin.math.ceil(a)
                else -> null
            }
        }
    }
}

/** bench 读数派生占位符（B6 参考式，双端同式）。 */
fun benchDerivedVars(
    model: DemoModel, params: Map<String, Double>, progress: Double
): Map<String, Double> {
    val d = HashMap<String, Double>()
    for (param in model.params) d[param.k] = params[param.k] ?: param.def
    d["prog"] = progress
    d["progPct"] = progress * 100
    d["n2"]?.let { d["n2x2"] = it * 2; d["n2half"] = kotlin.math.floor(it / 2) }
    d["codons"]?.let { d["codonsM1"] = it - 1 }
    d["f2"]?.let {
        val hi = Math.round(it * 3 / 4).toDouble(); d["f2hi"] = hi; d["f2lo"] = it - hi
    }
    if (model.id == "bio-respiration") d["glu"]?.let { d["gluO2"] = it * 6; d["gluCO2"] = it * 6 }
    val input = d["input"]; val eff = d["eff"]
    if (input != null && eff != null) {
        val e = eff / 100
        d["e1"] = Math.round(input * e).toDouble()
        d["e2"] = Math.round(input * e * e).toDouble()
        d["e3"] = Math.round(input * e * e * e).toDouble()
    }
    d["K"]?.let { d["Khalf"] = kotlin.math.floor(it / 2) }
    d["rounds"]?.let { d["dnaCount"] = Math.pow(2.0, it) }
    return d
}

fun benchShowOKReadout(
    show: com.tifen.review.data.BenchShow?, vars: Map<String, Double>
): Boolean {
    if (show == null) return true
    fun ok(k: String?, op: String?, v: Double?): Boolean {
        if (k == null || op == null || v == null) return true
        val x = vars[k] ?: 0.0
        return when (op) {
            ">=" -> x >= v
            "<" -> x < v
            ">" -> x > v
            "<=" -> x <= v
            else -> true
        }
    }
    return ok(show.k, show.op, show.v) && ok(show.k2, show.op2, show.v2) &&
        ok(show.k3, show.op3, show.v3)
}

fun true3DReadouts(model: DemoModel, params: Map<String, Double>, progress: Double): List<String> {
    fun p(k: String, def: Double): Double = params[k] ?: def
    fun f2(v: Double): String = "%.2f".format(v)
    fun f1(v: Double): String = "%.1f".format(v)
    fun f0(v: Double): String = "%.0f".format(v)
    fun fg(v: Double): String = "%g".format(v)
    val shape = model.data.shape ?: ""
    return when (model.data.scene) {
        "field3d" -> {
            val v5 = p("v", 4.0); val B = p("B", 0.6); val E = p("E", 0.0)
            val traj = True3DMath.fieldTrajectory(p("x0", 0.0), p("y0", 0.0), p("theta", 90.0), v5, B, E)
            val idx = min(max((progress * (traj.points.size - 1)).toInt(), 0), traj.points.size - 1)
            val pos = if (traj.points.isEmpty()) floatArrayOf(0f, 0f, 0f) else traj.points[idx]
            val spd = if (traj.speeds.isEmpty()) 0.0 else traj.speeds[idx]
            listOf(
                "回旋半径 r = ${f2(True3DMath.protonRadiusCm(v5, B))} cm",
                "回旋周期 T = ${f0(True3DMath.protonPeriodNs(B))} ns",
                "当前位置 (x, y) = (${f2(pos[0].toDouble())}, ${f2(pos[1].toDouble())})",
                "瞬时速率 v = ${f2(spd / 1e5)} ×10⁵ m/s　电场 E = ${f0(E)} V/m",
                "注：画面轨迹半径为示意比例（已按 0.8–2.5 场景单位钳制），读数为真实值。"
            )
        }
        "sphere3d" -> when (shape) {
            "cuboid" -> {
                val res = True3DMath.cuboidSphere(p("a", 3.0), p("b", 2.0), p("c", 4.0))
                listOf(
                    "外接球 R = ${f2(res.R)}（球心：体对角线中点）",
                    res.rIn?.let { "内切球 r = ${f2(it)}" } ?: "内切球：无（仅正方体有内切球）"
                )
            }
            "tetra" -> {
                val t = True3DMath.tetraSphere(p("a", 2.0))
                listOf(
                    "外接球 R = ${f2(t.R)}　内切球 r = ${f2(t.rIn)}",
                    "R : r = 3 : 1　球心在底面中心上方 h/4 = ${f2(t.h / 4)} 处"
                )
            }
            "cylcone" -> {
                val res = True3DMath.cylConeSphere(p("shape", 0.0), p("r", 1.0), p("h", 3.0))
                listOf(
                    "外接球 R = ${f2(res.R)}",
                    res.rIn?.let { "内切球 r = ${f2(it)}" } ?: "内切球：无（圆柱须 h = 2r）"
                )
            }
            else -> {
                val f = True3DMath.frustumSphere(p("R", 2.0), p("r", 1.0), p("h", 3.0))
                listOf(
                    "外接球 R = ${f2(f.Rs)}　球心距下底 x = ${f2(f.x)}",
                    f.rIn?.let { "内切球 r = ${f2(it)}（母线 l = R+r 时存在）" } ?: "内切球：无（须母线 l = R+r）"
                )
            }
        }
        "groove3d" -> {
            val tl = True3DMath.grooveSimulate(p("v0", 8.0), p("m", 1.0), p("M", 3.0), p("Rg", 1.0))
            val time = progress * tl.duration
            val st = tl.stateAt(time)
            val stage = tl.stageIndex(time)
            val stageName = model.data.phases.getOrNull(stage) ?: ""
            listOf(
                "阶段 ${stage + 1}/7：$stageName",
                "小球 vₓ = ${"%+.2f".format(st.vx)} m/s　v_y = ${"%+.2f".format(st.vy)} m/s　滑块 V = ${"%+.2f".format(st.V)} m/s",
                "系统动量 p = ${f2(p("m", 1.0) * st.vx + p("M", 3.0) * st.V)} kg·m/s（初动量 ${f2(p("m", 1.0) * p("v0", 8.0))}，守恒）　滑块位移 Δx = ${f2(st.s)} m"
            )
        }
        "mitosis3d" -> {
            // v9.26：末期（默认分支）补一句说明：每条染色体 1 条染色单体，避免把“染色单体 46 条”误读为仍有姐妹染色单体。
            val phase = p("phase", 2.0).toInt()
            val m = True3DMath.mitosisReadouts(phase)
            listOf(
                "染色体 ${m.chromosomes} 条　染色单体 ${m.chromatids} 条　DNA ${m.dna}",
                "时期：第 ${phase + 1} 期 / 共 5 期" + if (phase >= 4) "（末期：每条染色体 1 条染色单体）" else ""
            )
        }
        "magnet3d" -> when (shape) {
            "lorentz" -> listOf(
                "回旋半径 r = ${f2(True3DMath.lorentzRadiusCm(p("v", 2.0), p("B", 0.5)))}cm（示意比例）　周期 T = ${f0(True3DMath.protonPeriodNs(p("B", 0.5)))}ns",
                "洛伦兹力 f = qvB，方向指向圆心（左手定则：B 向里、v 向右时 F 向上）"
            )
            "em-induction" -> listOf(
                // BENCHMARK-3D 读数：E=nSΔB/Δt（S=0.01m² 明示）+ 当前插/拔方向
                "感应电动势 E = nSΔB/Δt = ${f2(p("n", 100.0) * 0.01 * p("dBdt", 0.5))}V（n=${f0(p("n", 100.0))}，S=0.01m²，ΔB/Δt=${fg(p("dBdt", 0.5))}T/s）",
                if (progress < 0.5) "磁铁插入：Φ 增大，感应电流俯视逆时针，指针右偏（楞次：增反）"
                else "磁铁拔出：Φ 减小，感应电流反向，指针左偏（楞次：减同）"
            )
            else -> listOf(
                "距导线 r = ${f0(p("r", 5.0))}cm 处 B = ${f1(True3DMath.wireB(p("I", 5.0), p("r", 5.0)))}μT",
                "B = μ₀I/(2πr)，方向由安培定则（右手螺旋）判断：电流向上时磁感线俯视为逆时针"
            )
        }
        "drop3d" -> {
            val ff = True3DMath.freefall(p("h", 20.0), p("g", 9.8))
            val t = progress * ff.t
            listOf(
                "下落时间 t = ${f2(t)}s / ${f2(ff.t)}s　瞬时速度 v = ${f1(p("g", 9.8) * t)}m/s",
                "h = ½gt²，v = gt；落地速度 ${f1(ff.vLand)}m/s（与质量无关）"
            )
        }
        "track3d" -> when (shape) {
            "uacc" -> {
                val (v, x) = True3DMath.uacc(p("v0", 2.0), p("a", 2.0), progress * 4)
                listOf(
                    "t = ${f1(progress * 4)}s　v = v₀+at = ${f1(v)}m/s　x = ${f1(x)}m",
                    "v-t 图斜率 = 加速度 a = ${fg(p("a", 2.0))}m/s²"
                )
            }
            "friction" -> {
                val f = True3DMath.friction(p("mu", 0.4), p("m", 2.0))
                listOf(
                    "摩擦力 f = μN = ${f2(f)}N　拉力 F = ${f0(p("F", 8.0))}N",
                    if (p("F", 8.0) > f) "F > f，木块滑动" else "F ≤ f，木块静止（静摩擦力 = F）"
                )
            }
            "impulse" -> {
                val (I, dv) = True3DMath.impulse(p("F", 10.0), p("dt", 2.0), p("m", 2.0))
                listOf(
                    "冲量 I = FΔt = ${f0(I)}N·s　Δv = I/m = ${f0(dv)}m/s",
                    "F-t 图矩形面积 = 冲量"
                )
            }
            "hooke" -> listOf(
                "弹力 F = kx = ${f0(True3DMath.hookeForce(p("k", 100.0), p("x", 0.2)))}N",
                "弹性限度内，弹力与形变量成正比"
            )
            "energy" -> {
                val (v, E) = True3DMath.mechEnergy(p("m", 2.0), p("h", 5.0))
                listOf(
                    "落地速度 v = √(2gh) = ${f1(v)}m/s　mgh = ${f0(E)}J",
                    "动能与势能互化，总机械能守恒"
                )
            }
            else -> listOf(
                "加速度 a = F/m = ${f1(True3DMath.newtonAcc(p("F", 10.0), p("m", 2.0)))}m/s²",
                "a 与 F 成正比、与 m 成反比"
            )
        }
        "piston3d" -> when (shape) {
            "adiabatic" -> {
                val v1 = p("V", 2.0); val v2 = v1 * 2; val p1 = p("p", 100.0)
                val p2 = p1 * (v1 / v2).pow(1.4)
                listOf(
                    "绝热膨胀到 2V：p₂ = p₁(V₁/V₂)^γ = ${f1(p2)}kPa（γ = 1.4）",
                    "绝热过程 Q = 0，ΔU = W（内能减少、温度降低）"
                )
            }
            "carnot" -> {
                val eta = True3DMath.carnotEta(p("TH", 600.0), p("TC", 300.0))
                listOf(
                    "卡诺效率 η = 1 − T_C/T_H = ${f0(eta * 100)}%（T_H = ${f0(p("TH", 600.0))}K，T_C = ${f0(p("TC", 300.0))}K）",
                    "卡诺循环：等温膨胀 → 绝热膨胀 → 等温压缩 → 绝热压缩"
                )
            }
            "ideal" -> {
                val P = True3DMath.idealGasP(p("n", 1.0), p("T", 300.0), p("V", 22.4))
                listOf(
                    "pV = nRT：p = ${f1(P)}kPa（n = ${fg(p("n", 1.0))}mol，T = ${f0(p("T", 300.0))}K，V = ${fg(p("V", 22.4))}L）",
                    "等容过程 p ∝ T，p-T 图为过原点的直线"
                )
            }
            "thermo1" -> {
                val dU = p("Q", 200.0) + p("W", -120.0)
                listOf(
                    "ΔU = Q + W = ${f0(p("Q", 200.0))} + (${f0(p("W", -120.0))}) = ${f0(dU)}J",
                    "吸热 Q > 0，W > 0 为外界对气体做功；内能变化 ΔU = ${f0(dU)}J"
                )
            }
            else -> {
                listOf(
                    "pV = ${f0(p("p", 100.0) * p("V", 2.0))}kPa·L（等温，pV = 常量）",
                    "玻意耳定律：温度不变时 p 与 V 成反比"
                )
            }
        }
        "wave3d" -> when (shape) {
            "standing" -> {
                val (lam, f) = True3DMath.standingWave(p("L", 1.0), p("n", 2.0))
                listOf(
                    "波长 λ = 2L/n = ${f2(lam)}m　频率 f = nv/(2L) = ${f0(f)}Hz（v = 100 m/s）",
                    "两端固定：波节在两端，n = ${f0(p("n", 2.0))} 时有 ${p("n", 2.0).toInt() + 1} 个波节"
                )
            }
            "interference" -> {
                val dx = True3DMath.interferenceDx(p("L", 30.0), p("lam", 1.0), p("d", 5.0))
                listOf(
                    "条纹间距 Δx = Lλ/d = ${f1(dx)}cm（L = ${f0(p("L", 30.0))}cm，λ = ${fg(p("lam", 1.0))}，d = ${fg(p("d", 5.0))}mm）",
                    "亮纹：Δr = kλ　暗纹：Δr = (2k+1)λ/2"
                )
            }
            "doppler" -> {
                val fFront = True3DMath.dopplerF(p("f0", 800.0), p("vs", 20.0))
                listOf(
                    "前方接收频率 f′ = f₀v/(v−v_s) = ${f0(fFront)}Hz（声源靠近，波长压缩）",
                    "声源远离时 f′ = f₀v/(v+v_s) < f₀，音调变低"
                )
            }
            "harmonic" -> {
                val (omega, vmax) = True3DMath.harmonic(p("T", 2.0), p("A", 0.3))
                listOf(
                    "角频率 ω = 2π/T = ${f2(omega)}rad/s　最大速度 v_max = Aω = ${f2(vmax)}m/s",
                    "x = A sin ωt，平衡位置速度最大、两端速度为零"
                )
            }
            else -> listOf(
                "波长 λ = v/f = ${f2(True3DMath.soundLambda(p("f", 440.0)))}m（v = 340 m/s，f = ${f0(p("f", 440.0))}Hz）",
                "声波是纵波：疏密相间的振动在空气中传播"
            )
        }
        "orbit3d" -> when (shape) {
            "kepler" -> {
                val T = True3DMath.keplerPeriod(p("a", 2.0))
                listOf(
                    "周期 T = √a³ = ${f2(T)} 年（a = ${fg(p("a", 2.0))} AU，太阳在椭圆焦点上）",
                    "开普勒第三定律：T²/a³ = 恒量；近日点速度大、远日点速度小"
                )
            }
            "satellite" -> {
                val v = True3DMath.satelliteV(p("h", 400.0))
                listOf(
                    "环绕速度 v = √(GM/(R+h)) = ${f2(v)}km/s（h = ${f0(p("h", 400.0))}km）",
                    "第一宇宙速度 7.9 km/s；高度越高，环绕速度越小"
                )
            }
            else -> {
                val (F, v) = True3DMath.centripetal(p("m", 1.0), p("w", 3.0), p("r", 1.0))
                val w = p("w", 3.0); val r = p("r", 1.0)
                listOf(
                    "v = ωr = ${f1(v)}m/s（金箭头切向）　aₙ = ω²r = ${f1(w * w * r)}m/s²（青箭头向心）",
                    "F = mω²r = ${f1(F)}N（红箭头）　周期 T = 2π/ω = ${f2(2 * PI / maxOf(w, 0.01))}s；圆锥摆 T 沿绳、mg 竖直向下"
                )
            }
        }
        "vessel3d" -> if (shape == "pressure") {
            val pp = True3DMath.pressure(p("F", 50.0), p("S", 0.05))
            listOf(
                "压强 p = F/S = ${f0(pp)}Pa（F = ${f0(p("F", 50.0))}N，S = ${fg(p("S", 0.05))}m²）",
                "受力面积越小，压强越大（海绵凹陷越深）"
            )
        } else {
            val fb = True3DMath.buoyancy(p("rho", 1.0), p("V", 500.0))
            listOf(
                "浮力 F浮 = ρgV排 = ${f2(fb)}N（ρ = ${fg(p("rho", 1.0))}g/cm³，V排 = ${f0(p("V", 500.0))}cm³）",
                "阿基米德原理：浮力 = 排开液体的重力"
            )
        }
        "decay3d" -> listOf(
            "t = ${f0(progress * 3 * p("T", 5.0))} 时 N = ${f0(True3DMath.decayN(p("N0", 1000.0), progress * 3 * p("T", 5.0), p("T", 5.0)))}",
            "N = N₀(1/2)^(t/T₁/₂)，每过一个半衰期 T₁/₂ = ${f0(p("T", 5.0))}，剩余原子数减半"
        )
        "pendulum3d" -> listOf(
            "周期 T = 2π√(l/g) = ${f2(True3DMath.pendulumT(p("L", 1.0)))}s（l = ${fg(p("L", 1.0))}m，摆角 ${fg(p("theta", 5.0))}°，小摆角近似）",
            "摆长 l = 摆线长 + 小球半径；周期与摆球质量、振幅无关"
        )
        "doubleslit3d" -> listOf(
            "条纹间距 Δx = lλ/d = ${f2(True3DMath.doubleslitDx(p("l", 0.8), p("lam", 600.0), p("d", 0.25)))}mm",
            "光源 → 滤光片 → 单缝 → 双缝 → 遮光筒 → 毛玻璃屏；Δx ∝ lλ、∝ 1/d"
        )
        "collision3d" -> {
            val res = True3DMath.collision(
                p("m1", 2.0), p("m2", 2.0), p("v1", 4.0), p("mode", 0.0)
            )
            if (p("mode", 0.0) < 0.5) listOf(
                "弹性碰撞：v₁′ = ${f2(res.v1p)}m/s　v₂′ = ${f2(res.v2p)}m/s",
                "动量与动能都守恒；m₁ = m₂ 时交换速度"
            ) else listOf(
                "碰后共同速度 V = m₁v₁/(m₁+m₂) = ${f2(res.v1p)}m/s　动能损失 ΔE_k = ${f2(res.dEk)}J",
                "完全非弹性碰撞：动量守恒、动能损失最大，两车粘在一起"
            )
        }
        "solid3d" -> {
            val V = True3DMath.solidVolume(shape, p("a", 3.0), p("b", 3.0), p("h", 2.0), p("R", 3.0), p("r", 2.0), p("h", 4.0))
            when (shape) {
                "tetra" -> {
                    val t = True3DMath.tetraSphere(p("a", 3.0))
                    listOf(
                        "体积 V = √2/12·a³ = ${f2(V)}　外接球 R = ${f2(t.R)}　内切球 r = ${f2(t.rIn)}",
                        "R : r = 3 : 1"
                    )
                }
                "octa" -> listOf(
                    "体积 V = √2/3·a³ = ${f2(V)}",
                    "顶点 6、棱 12、面 8，V−E+F = 2"
                )
                "cone" -> {
                    val l = sqrt(p("r", 2.0) * p("r", 2.0) + p("h", 4.0) * p("h", 4.0))
                    listOf(
                        "体积 V = ⅓πr²h = ${f2(V)}　母线 l = ${f2(l)}",
                        "侧面积 S = πrl"
                    )
                }
                "cylinder" -> listOf(
                    "体积 V = πr²h = ${f2(V)}　侧面积 S = 2πrh = ${f2(2 * PI * p("r", 2.0) * p("h", 4.0))}",
                    "侧面展开为矩形（长 2πr、宽 h）"
                )
                "sphere" -> listOf(
                    "表面积 S = 4πr² = ${f2(4 * PI * p("r", 3.0) * p("r", 3.0))}　体积 V = 4/3πr³ = ${f2(V)}",
                    "球的截面为圆，过球心时为大圆"
                )
                "frustum" -> listOf(
                    "体积 V = ⅓πh(R²+Rr+r²) = ${f2(V)}",
                    "圆台由圆锥截得"
                )
                "cube-section" -> {
                    // BENCHMARK-3D：边数由截平面与 12 棱真实交点决定 3→4→5→6→5→4→3
                    val cc = 0.1 + 1.95 * p("t", 0.5)
                    val sides = when {
                        cc < 0.45 -> 3; cc < 0.7 -> 4; cc < 1.0 -> 5; cc < 1.15 -> 6
                        cc < 1.45 -> 5; cc < 1.7 -> 4; else -> 3
                    }
                    listOf(
                        "截面：$sides 边形（截平面 x+0.7y+0.45z=${f2(cc * p("a", 3.0))}，拖 t 移动；顶点 A–H，截面顶点 P₁…P$sides）",
                        "平面截到几条棱，截面就是几边形（最多六边形）；后角三棱为虚线（被遮挡）"
                    )
                }
                "cylinder-unfold" -> listOf(
                    "侧面积 S = 2πrh = ${f2(2 * PI * p("r", 2.0) * p("h", 3.0))}",
                    "展开图：矩形，长 2πr、宽 h"
                )
                "cone-unfold" -> {
                    val l = sqrt(p("r", 2.0) * p("r", 2.0) + p("h", 3.0) * p("h", 3.0))
                    listOf(
                        "侧面积 S = πrl = ${f2(PI * p("r", 2.0) * l)}　扇形圆心角 θ = ${f0(360 * p("r", 2.0) / l)}°",
                        "展开图：扇形，半径 l、弧长 2πr"
                    )
                }
                "sphere-section" -> listOf(
                    "截面圆半径 r = √(R²−d²) = ${f2(sqrt(max(p("R", 3.0) * p("R", 3.0) - p("d", 1.0) * p("d", 1.0), 0.0)))}",
                    "d = 0 时截面为大圆（半径 R）"
                )
                "prism-tri", "prism-hex" -> listOf(
                    "体积 V = Sh = ${f2(V)}",
                    "棱柱体积 = 底面积 × 高"
                )
                "pyramid-tri", "pyramid-quad" -> listOf(
                    "体积 V = Sh/3 = ${f2(V)}",
                    "棱锥体积是等底等高棱柱的三分之一"
                )
                else -> listOf(
                    "体积 V = abh = ${f2(V)}　体对角线 = ${f2(sqrt(p("a", 3.0) * p("a", 3.0) + p("b", 3.0) * p("b", 3.0) + p("h", 2.0) * p("h", 2.0)))}",
                    "外接球球心为体对角线中点"
                )
            }
        }
        "mol3d" -> {
            val formula = model.data.note ?: model.id
            listOf(
                "分子式：$formula　原子数 ${model.data.atoms.size}　化学键 ${model.data.bonds.size} 条",
                "球棍模型：球 = 原子（CPK 配色），棍 = 共价键（双键/三键为平行双棍/三棍）"
            )
        }
        "circuit3d" -> when (shape) {
            "parallel" -> {
                val res = True3DMath.parallelReadouts(p("U", 6.0), p("R1", 5.0), p("R2", 10.0))
                listOf(
                    "干路电流 I = ${f2(res.I)}A　I₁ = ${f2(res.I1)}A　I₂ = ${f2(res.I2)}A",
                    "并联：各支路电压相等，干路电流 = 各支路电流之和"
                )
            }
            "ohm" -> {
                val res = True3DMath.ohmReadouts(p("U", 6.0), p("R", 10.0), p("Rh", 5.0))
                listOf(
                    "电流 I = U/(R+R_h) = ${f2(res.I)}A　电压表示数 V = IR = ${f2(res.V)}V",
                    "滑动变阻器滑片右移 → 接入电阻变小 → 电流变大"
                )
            }
            "capacitor" -> {
                val res = True3DMath.capacitor(p("C", 100.0), p("U", 6.0))
                listOf(
                    "电荷量 Q = CU = ${f0(res.Q)}μC　储能 E = ½CU² = ${f2(res.eMJ)}mJ",
                    "充电：极板间电场建立；放电：电荷中和，电流反向"
                )
            }
            "transformer" -> {
                val U2 = True3DMath.transformerU2(p("U1", 110.0), p("N1", 200.0), p("N2", 400.0))
                listOf(
                    "副边电压 U₂ = U₁N₂/N₁ = ${f0(U2)}V（N₁ = ${f0(p("N1", 200.0))}，N₂ = ${f0(p("N2", 400.0))}）",
                    "理想变压器：U₁/U₂ = N₁/N₂，功率不变（P₁ = P₂）"
                )
            }
            "ac" -> {
                val em = p("Em", 220.0)
                listOf(
                    "电动势峰值 E_m = ${f0(em)}V　有效值 E = E_m/√2 = ${f0(True3DMath.acEff(em))}V",
                    "线圈匀速转动：e = E_m sin ωt，频率 f = ${f0(p("f", 50.0))}Hz"
                )
            }
            "power" -> {
                val res = True3DMath.power(p("U", 12.0), p("R", 10.0))
                listOf(
                    "电功率 P = U²/R = ${f2(res.P)}W　电流 I = U/R = ${f2(res.I)}A",
                    "灯泡越亮，实际功率越大（亮度 ∝ P）"
                )
            }
            "current" -> listOf(
                "电流 I = U/R = ${f2(p("U", 6.0) / p("R", 10.0))}A",
                "电流表串联在电路中，示数即电路电流"
            )
            else -> {
                val res = True3DMath.seriesReadouts(p("U", 6.0), p("R1", 5.0), p("R2", 10.0))
                listOf(
                    "电流 I = ${f2(res.I)}A　U₁ = ${f2(res.V1)}V　U₂ = ${f2(res.V2)}V",
                    "串联：电流处处相等，总电压 = 各部分电压之和"
                )
            }
        }
        "lens3d" -> when (shape) {
            "refraction" -> {
                val refr = True3DMath.refraction(p("theta", 30.0), p("n", 1.5))
                listOf(
                    "入射角 θ₁ = ${f0(p("theta", 30.0))}°　折射角 θ₂ = ${f1(refr.theta2Deg)}°　临界角 C = ${f1(refr.critDeg)}°",
                    "折射定律：sinθ₁/sinθ₂ = n（n = ${fg(p("n", 1.5))}）"
                )
            }
            "lens" -> {
                val f = p("f", 10.0); val u = p("u", 30.0)
                val img = True3DMath.convexImage(f, u)
                if (u == f) {
                    listOf(
                        "u = f：不成像（像在无穷远）　放大率 m = —（u = ${f0(u)}cm，f = ${f0(f)}cm）",
                        "物在焦点上，出射光为平行光；u > f 成实像，u < f 成虚像"
                    )
                } else {
                    val kind = if (u > f) "实像" else "虚像，物同侧"
                    val vLabel = if (u > f) "v" else "|v|"
                    listOf(
                        "像距 $vLabel = ${f1(kotlin.math.abs(img.v))}cm（$kind）　放大率 m = ${f2(img.m)}（u = ${f0(u)}cm，f = ${f0(f)}cm）",
                        "1/f = 1/u + 1/v；u > 2f 成倒立缩小实像，f < u < 2f 成倒立放大实像，u < f 成正立放大虚像"
                    )
                }
            }
            "reflection" -> listOf(
                "入射角 = 反射角 = ${f0(p("theta", 45.0))}°",
                "反射定律：入射光线、反射光线、法线在同一平面内，入射角 = 反射角"
            )
            "total-reflection" -> {
                val refr = True3DMath.refraction(p("theta", 50.0), p("n", 1.5))
                listOf(
                    "入射角 θ = ${f0(p("theta", 50.0))}°　临界角 C = ${f1(refr.critDeg)}°（n = ${fg(p("n", 1.5))}）",
                    if (p("theta", 50.0) >= refr.critDeg) "θ ≥ C：发生全反射，光全部回到玻璃一侧" else "θ < C：发生折射，折射角 ${f1(refr.theta2Deg)}°"
                )
            }
            "photoelectric" -> {
                val ek = max(0.0, True3DMath.photoEk(p("nu", 8.0), p("W", 2.0)))
                listOf(
                    "最大初动能 E_k = hν − W₀ = ${f2(ek)}eV（ν = ${fg(p("nu", 8.0))}×10¹⁴Hz，W₀ = ${fg(p("W", 2.0))}eV）",
                    if (ek > 0) "hν > W₀：光电子逸出" else "hν ≤ W₀：无光电子逸出（低于极限频率）"
                )
            }
            else -> {
                val img = True3DMath.concaveImage(p("f", 10.0), p("u", 20.0))
                listOf(
                    "像距 v = ${f1(img.v)}cm　放大率 m = ${f2(img.m)}（虚像，正立缩小）",
                    "凹透镜：1/f = 1/u + 1/v（f 取负值），像恒为正立缩小虚像"
                )
            }
        }
        "efield3d" -> if (shape == "efield-lines") {
            val e = True3DMath.pointE(kotlin.math.abs(p("Q", 2.0)), p("r", 0.5))
            listOf(
                "点电荷 Q = ${fg(p("Q", 2.0))}μC　r = ${fg(p("r", 0.5))}m 处 E = ${f1(e)}kV/m",
                if (p("Q", 2.0) >= 0) "正电荷：电场线向外辐射" else "负电荷：电场线向内汇聚"
            )
        } else {
            listOf(
                "场强 E = ${f1(True3DMath.pointE(p("Q", 2.0), p("r", 0.5)))}kV/m（Q = ${fg(p("Q", 2.0))}μC，r = ${fg(p("r", 0.5))}m）",
                "E = kQ/r²，方向沿径向（正电荷向外）"
            )
        }
        // v9.7 Lane 4 复核返工：之前 lattice3d / beaker3d / electro3d / plant3d / curve3d / bio3d / reaction3d
        // 在安卓读数区没有任何分支，112 个模型只剩参数回显；现按 iOS True3DReadoutView 同口径移植。
        "lattice3d" -> {
            val info = True3DMath.latticeInfo(shape)
            val n = p("n", 2.0).toInt()
            listOf(
                "晶胞边长 a = ${info.a}　配位数 ${info.coord}",
                "晶胞内容：${info.cell}　密度 ρ = ${info.rho}",
                "图中为 ${n}×${n}×${n} 个离子位置示意（晶格向三维无限延展）；离子化合物没有单个分子"
            )
        }
        "beaker3d" -> {
            // v9.10 Lane E：c 原先在 10 个烧杯模型里是死参数；滴定终点进程随 NaOH 浓度变化（默认 c=0.5 时仍为 0.95）
            // v9.27：c 兜底按 shape 取数据默认（c=2：h2-burn/photosynthesis/respiration/esterification；
            // c=0.5：fe-cuso4/neutralization/salt-hydrolysis；其余 c=1）；旧版全形状统一 c=1。
            val c = p("c", if (shape == "h2-burn" || shape == "photosynthesis" || shape == "respiration" || shape == "esterification") 2.0 else if (shape == "fe-cuso4" || shape == "neutralization" || shape == "salt-hydrolysis") 0.5 else 1.0)
            val endProg = minOf(0.95, maxOf(0.2, 0.95 * 0.5 / maxOf(c, 0.05)))
            when (shape) {
            "zn-cuso4" -> listOf(
                "Cu²⁺ 剩余浓度 ≈ ${f2(c * (1 - progress))} mol/L　Cu 析出量 ∝ 进程 ${(progress * 100).toInt()}%",
                "Zn + Cu²⁺ = Zn²⁺ + Cu；溶液蓝色变浅说明 Cu²⁺ 减少"
            )
            "fe-cuso4" -> listOf(
                "Cu²⁺ 剩余浓度 ≈ ${f2(c * (1 - progress))} mol/L　溶液由蓝变浅绿（Fe²⁺ 生成）",
                "Fe + Cu²⁺ = Fe²⁺ + Cu"
            )
            "caco3-hcl" -> listOf(
                "CaCO₃ 剩余 ≈ ${f0((1 - progress) * 100)}%　CO₂ 生成量 ∝ 进程 ${(progress * 100).toInt()}%",
                "CaCO₃ + 2H⁺ = Ca²⁺ + H₂O + CO₂↑；石灰水变浑浊检验 CO₂",
                "盐酸浓度 c = ${fg(c)} mol/L：反应速率 ∝ c（示意），浓度加倍、气泡约加倍"
            )
            "al-hcl" -> listOf(
                "Al 剩余 ≈ ${f0((1 - progress) * 100)}%　H₂ 生成量 ∝ 进程 ${(progress * 100).toInt()}%",
                "2Al + 6H⁺ = 2Al³⁺ + 3H₂↑",
                "盐酸浓度 c = ${fg(c)} mol/L：反应速率 ∝ c（示意），浓度加倍、气泡约加倍"
            )
            "mg-hcl" -> listOf(
                "Mg 剩余 ≈ ${f0((1 - progress) * 100)}%　H₂ 生成量 ∝ 进程 ${(progress * 100).toInt()}%",
                "Mg + 2H⁺ = Mg²⁺ + H₂↑；Mg 比 Al 活泼，反应更剧烈",
                "盐酸浓度 c = ${fg(c)} mol/L：反应速率 ∝ c（示意），浓度加倍、气泡约加倍"
            )
            "neutralization" -> listOf(
                if (progress < endProg) "未到滴定终点：溶液仍无色（酸过量）" else "滴定终点：溶液恰变浅红，30 s 不褪色",
                "HCl + NaOH = NaCl + H₂O；酚酞遇碱变红",
                "NaOH 浓度 c = ${fg(c)} mol/L：滴定终点约在进程 ${(endProg * 100).toInt()}%（c 越大终点越早）"
            )
            "h2-burn" -> listOf(
                "氢气燃烧：2H₂ + O₂ = 2H₂O（点燃），淡蓝色火焰",
                "烧杯内壁水雾证明生成了水；点燃前必须验纯",
                "氢气流量 c = ${fg(c)}：火焰大小 ∝ 流量（示意）"
            )
            "photosynthesis" -> listOf(
                "O₂ 生成量 ∝ 光照 × 进程；光合作用：6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂",
                "带火星木条复燃检验 O₂",
                "光照强度 c = ${fg(c)}：O₂ 释放速率 ∝ 光强（示意，光饱和点之前）"
            )
            "respiration" -> listOf(
                "CO₂ 生成量 ∝ 进程；有氧呼吸：C₆H₁₂O₆ + 6O₂ = 6CO₂ + 6H₂O + 能量",
                "澄清石灰水变浑浊检验 CO₂",
                "葡萄糖浓度 c = ${fg(c)}：CO₂ 生成速率 ∝ 浓度（示意）"
            )
            "salt-hydrolysis" -> listOf(
                "CH₃COO⁻ + H₂O ⇌ CH₃COOH + OH⁻；溶液 pH > 7，呈碱性",
                "强碱弱酸盐水解呈碱性；越弱越水解",
                "pH ≈ ${f2(14 + kotlin.math.log10(kotlin.math.sqrt(5.56e-10 * c)))}（c = ${fg(c)} mol/L；Kh = Kw/Ka ≈ 5.6×10⁻¹⁰）"
            )
            "esterification" -> listOf(
                "乙酸乙酯生成量 ∝ 进程 ${(progress * 100).toInt()}%；酯化反应是可逆反应",
                "CH₃COOH + C₂H₅OH ⇌ CH₃COOC₂H₅ + H₂O（浓硫酸、加热）",
                "乙醇:乙酸 = ${fg(c)}:1：酯层相对厚度 ∝ c/(c+1)（示意）"
            )
            "benzene" -> listOf(
                "硝基苯生成量 ∝ 进程 ${(progress * 100).toInt()}%；硝化反应是取代反应",
                "C₆H₆ + HNO₃ → C₆H₅NO₂ + H₂O（浓硫酸、50–60 ℃）",
                "硝酸:硫酸 = ${fg(c)}:1：硝基苯相对生成量 ∝ 配比（示意）"
            )
            "corrosion" -> listOf(
                if (p("t", 0.0) < 0.5) "吸氧腐蚀：2Fe + O₂ + 2H₂O = 2Fe(OH)₂ → 铁锈" else "析氢腐蚀：Fe + 2H⁺ = Fe²⁺ + H₂↑",
                "吸氧腐蚀是钢铁腐蚀的主要形式；防腐：牺牲阳极、涂层"
            )
            else -> listOf("当前：${model.params.joinToString("　") { "${it.label}：${fg(p(it.k, it.def))}" }}")
            }
        }
        "electro3d" -> if (shape == "electrolysis-water") {
            val (h2, o2) = True3DMath.electrolysisGas(progress, p("c", 0.5))
            listOf(
                "H₂ 体积（示意）${f2(h2)}　O₂ 体积（示意）${f2(o2)}　H₂:O₂ = 2:1",
                "阴极：2H⁺ + 2e⁻ = H₂↑；阳极：4OH⁻ − 4e⁻ = 2H₂O + O₂↑"
            )
        } else {
            val t = p("t", 0.0)
            listOf(
                if (t < 0.5) "铜锌原电池：Zn − 2e⁻ = Zn²⁺（负极），Cu²⁺ + 2e⁻ = Cu（正极）"
                else if (t < 1.5) "银锌电池：Zn + Ag₂O + H₂O = Zn(OH)₂ + 2Ag"
                else "氢氧燃料电池：2H₂ + O₂ = 2H₂O，产物只有水",
                "电子走导线，离子走盐桥，共同构成回路"
            )
        }
        "plant3d" -> {
            val stage = minOf(2, (progress * 3).toInt())
            if (shape == "nitric-acid") {
                val stages = listOf(
                    "氧化炉：4NH₃ + 5O₂ = 4NO + 6H₂O（Pt、800 ℃）",
                    "冷却氧化：2NO + O₂ = 2NO₂（红棕色）",
                    "吸收塔：3NO₂ + H₂O = 2HNO₃ + NO"
                )
                listOf("当前阶段：${stages[stage]}", "氨氧化法制硝酸全流程；尾气须循环吸收处理")
            } else {
                val t = p("t", 0.0)
                if (t < 0.5) {
                    val stages = listOf("浓缩氧化：2Br⁻ + Cl₂ = Br₂ + 2Cl⁻", "吹出：热空气吹出 Br₂ 蒸气", "吸收蒸馏：SO₂ 水溶液吸收，再氧化蒸馏得溴")
                    listOf("当前阶段：${stages[stage]}", "海水提溴：氧化 → 吹出 → 吸收 → 蒸馏")
                } else {
                    val stages = listOf("晒盐母液：Mg²⁺ 富集", "沉淀：Mg²⁺ + 2OH⁻ = Mg(OH)₂↓（石灰乳）", "电解：Mg(OH)₂ → MgCl₂ → 电解熔融 MgCl₂ 得 Mg")
                    listOf("当前阶段：${stages[stage]}", "海水提镁：沉淀 → 溶解 → 电解")
                }
            }
        }
        "curve3d" -> when (shape) {
            "func" -> {
                val expr = model.data.expr
                if (expr == null) emptyList()
                else {
                    val pts = mutableListOf<Pair<Double, Double>>()
                    var x = -6.0
                    while (x <= 6.0) {
                        val y = ExprEval.eval(expr, x, params)
                        if (y != null && y.isFinite() && kotlin.math.abs(y) < 50) pts += x to y
                        x += 0.05
                    }
                    val zeros = pts.zipWithNext().filter { (a, b) -> a.second == 0.0 || a.second * b.second < 0 }.map { it.first.first }
                    val extrema = mutableListOf<Pair<Double, Double>>()
                    for (i in 1 until pts.size - 1) {
                        val (_, y0) = pts[i - 1]; val (_, y1) = pts[i]; val (_, y2) = pts[i + 1]
                        if ((y1 > y0 && y1 > y2) || (y1 < y0 && y1 < y2)) extrema += pts[i].first to y1
                    }
                    val z = zeros.joinToString("、") { f2(it) }
                    val e = extrema.take(6).joinToString("、") { "(${f2(it.first)}, ${f2(it.second)})" }
                    listOf(
                        "零点：${if (z.isEmpty()) "无（采样区间内）" else z}　极值点：${if (e.isEmpty()) "无" else e}",
                        "曲线由表达式 $expr 采样绘制；渐近线处断开"
                    )
                }
            }
            "conic-ellipse", "conic-ellipse-focus" -> {
                val a = p("a", 3.0); val b = p("b", 2.0)
                val c = sqrt(maxOf(a * a - b * b, 0.0))
                listOf(
                    "c = √(a²−b²) = ${f2(c)}　焦距 2c = ${f2(2 * c)}　离心率 e = ${f2(if (a > 0) c / a else 0.0)}",
                    "椭圆上任意点到两焦点距离之和为 2a = ${f1(2 * a)}"
                )
            }
            "conic-hyperbola", "conic-hyperbola-asym" -> {
                val a = p("a", 2.0); val b = p("b", 2.0)
                val c = sqrt(a * a + b * b)
                listOf(
                    "c = √(a²+b²) = ${f2(c)}　渐近线 y = ±${f2(b / a)}x　离心率 e = ${f2(c / a)}",
                    "双曲线上任意点到两焦点距离之差的绝对值为 2a = ${f1(2 * a)}"
                )
            }
            "conic-parabola-right", "conic-parabola-left" -> {
                val pp = p("p", 2.0)
                val right = shape == "conic-parabola-right"
                listOf(
                    "焦点 (${if (right) "p/2" else "−p/2"}, 0) = (${f1(if (right) pp / 2 else -pp / 2)}, 0)　准线 x = ${f1(if (right) -pp / 2 else pp / 2)}",
                    "抛物线：到焦点与准线等距，离心率 e = 1"
                )
            }
            "conic-parabola-up", "conic-parabola-focus" -> {
                val pp = p("p", 2.0)
                listOf(
                    "焦点 (0, p/2) = (0, ${f1(pp / 2)})　准线 y = ${f1(-pp / 2)}",
                    "抛物线：到焦点与准线等距，离心率 e = 1"
                )
            }
            "conic-parabola-down" -> {
                val pp = p("p", 2.0)
                listOf(
                    "焦点 (0, −p/2) = (0, ${f1(-pp / 2)})　准线 y = ${f1(pp / 2)}",
                    "抛物线：到焦点与准线等距，离心率 e = 1"
                )
            }
            "conic-circle-std" -> listOf(
                "圆心 (${fg(p("a", 0.0))}, ${fg(p("b", 0.0))})　半径 r = ${fg(p("r", 2.0))}",
                "(x−a)²+(y−b)²=r²"
            )
            "conic-line-circle" -> {
                val r = p("r", 2.0); val d = p("d", 1.0)
                listOf(
                    "d = ${fg(d)}　r = ${fg(r)}　${if (d < r) "d<r：相交" else if (kotlin.math.abs(d - r) < 1e-9) "d=r：相切" else "d>r：相离"}",
                    "直线与圆的位置关系只看 d 与 r 的大小"
                )
            }
            "conic-chord" -> {
                // v9.22：兜底 r 与数据默认一致（math-conic-chord：r=4）；旧版 r=2。
                val r = p("r", 4.0); val d = p("d", 1.0)
                val l = 2 * sqrt(maxOf(r * r - d * d, 0.0))
                listOf(
                    "弦长 l = 2√(r²−d²) = ${f2(l)}　d = ${fg(d)}",
                    "垂径定理：弦心距、半弦、半径构成直角三角形"
                )
            }
            "conic-tangent" -> {
                val r = p("r", 3.0); val k = p("k", 1.0)
                val phi = atan2(-1.0, k)
                listOf(
                    "切点 (${f2(r * cos(phi))}, ${f2(r * sin(phi))})　切线斜率 k = ${fg(k)}",
                    "切线 ⊥ 过切点的半径"
                )
            }
            "conic-line-ellipse" -> {
                // v9.26：兜底与数据默认一致（math-conic-line-ellipse：a=4、b=3、k=0、d=1）；旧版 a=3、b=2、k=0.5。
                val a = p("a", 4.0); val b = p("b", 3.0); val k = p("k", 0.0); val d = p("d", 1.0)
                val A = b * b + a * a * k * k; val B = 2 * a * a * k * d; val C = a * a * (d * d - b * b)
                val disc = B * B - 4 * A * C
                listOf(
                    "判别式 Δ = ${f2(disc)}　${if (disc > 0) "Δ>0：相交（两交点）" else if (kotlin.math.abs(disc) < 1e-9) "Δ=0：相切" else "Δ<0：相离"}",
                    "直线 y=kx+d 与椭圆联立，消元后看 Δ"
                )
            }
            "conic-section" -> {
                val alpha = p("alpha", 30.0); val theta = p("theta", 60.0)
                val typeText = if (theta > 89) "圆" else if (theta > alpha + 0.01) "椭圆" else if (kotlin.math.abs(theta - alpha) < 0.01) "抛物线" else "双曲线"
                val ecc = cos(theta * PI / 180) / cos(alpha * PI / 180)
                listOf(
                    "θ = ${f0(theta)}°　α = ${f0(alpha)}°　截面：$typeText　离心率 e=cosθ/cosα=${f2(ecc)}",
                    "θ>α 椭圆（θ=90° 圆，e<1），θ=α 抛物线（e=1），θ<α 双曲线（e>1）；红点 P 沿真实交线描迹"
                )
            }
            "energy-curve" -> {
                val ea = p("Ea", 100.0); val withCat = p("t", 0.0) >= 0.5
                listOf(
                    "活化能 Ea = ${f0(if (withCat) ea * 0.6 else ea)} kJ/mol（${if (withCat) "有催化剂，降低 40%" else "无催化剂"}）　ΔH = −92 kJ/mol",
                    "催化剂降低活化能，不改变 ΔH 与化学平衡"
                )
            }
            "vector-add" -> {
                val ax = p("ax", 2.0); val ay = p("ay", 1.0); val bx = p("bx", 1.0); val by = p("by", 2.0)
                listOf(
                    "a+b = (${fg(ax + bx)}, ${fg(ay + by)})　|a| = ${f2(sqrt(ax * ax + ay * ay))}　|b| = ${f2(sqrt(bx * bx + by * by))}",
                    "平行四边形法则：对角线即 a+b"
                )
            }
            "vector-coord" -> {
                // v9.7 Lane 4：vector-coord 的数据参数是 x1/y1/x2/y2（与场景同口径），之前读 ax/ay/bx/by 默认值
                val x1 = p("x1", 2.0); val y1 = p("y1", 1.0); val x2 = p("x2", 1.0); val y2 = p("y2", 2.0)
                listOf(
                    "a+b = (${fg(x1 + x2)}, ${fg(y1 + y2)})　|a| = ${f2(sqrt(x1 * x1 + y1 * y1))}　|b| = ${f2(sqrt(x2 * x2 + y2 * y2))}",
                    "平行四边形法则：对角线即 a+b；坐标相加"
                )
            }
            "vector-proj" -> {
                // v9.21：兜底 bx/by 与数据默认一致（math-vector-proj：b=(3,0)）；旧版 (1,2)。
                val ax = p("ax", 2.0); val ay = p("ay", 1.0); val bx = p("bx", 3.0); val by = p("by", 0.0)
                val dotAB = ax * bx + ay * by; val bb = bx * bx + by * by
                listOf(
                    "投影数量 = ${f2(if (bb > 0) dotAB / sqrt(bb) else 0.0)}　a·b = ${f2(dotAB)}",
                    "投影数量 = |a|cosθ；点到直线只用投影法"
                )
            }
            "vector-dot" -> {
                // v9.22：兜底与自身数据默认一致（math-vector-dot：a=(3,0)、b=(2,2)）；v9.21 误写为向量组 (3,0)。
                val ax = p("ax", 3.0); val ay = p("ay", 0.0); val bx = p("bx", 2.0); val by = p("by", 2.0)
                listOf(
                    "a·b = ${f2(ax * bx + ay * by)} = |a||b|cosθ",
                    "a·b = x₁x₂+y₁y₂；垂直时 a·b = 0"
                )
            }
            "vector-angle" -> {
                // v9.22：兜底与自身数据默认一致（math-vector-angle：a=(3,1)、b=(1,3)）；v9.21 误写为向量组 (3,0)。
                val ax = p("ax", 3.0); val ay = p("ay", 1.0); val bx = p("bx", 1.0); val by = p("by", 3.0)
                val dotAB = ax * bx + ay * by
                val ma = sqrt(ax * ax + ay * ay); val mb = sqrt(bx * bx + by * by)
                val cosT = if (ma > 0 && mb > 0) maxOf(-1.0, minOf(1.0, dotAB / (ma * mb))) else 1.0
                listOf(
                    "cosθ = ${f2(cosT)}　θ = ${f1(acos(cosT) * 180 / PI)}°",
                    "0° ≤ θ ≤ 180°；求夹角先求数量积与模长"
                )
            }
            "vector-decomp" -> listOf(
                "a = ${fg(p("x", 2.0))}·e₁ + ${fg(p("y", 1.0))}·e₂",
                "平面向量基本定理：不共线的 e₁、e₂ 表示平面内任一向量"
            )
            "vector-collinear" -> {
                val ax = p("ax", 2.0); val ay = p("ay", 1.0); val k = p("k", 2.0)
                listOf(
                    "b = λa = (${fg(ax * k)}, ${fg(ay * k)})　λ = ${fg(k)}",
                    "b = λa 时两向量共线"
                )
            }
            "chart-sum-geo" -> {
                // v9.27：q/n 兜底与数据默认一致（math-chart-sum-geo：q=2、n=10）；旧版 q=0.5、n=5。
                val a1 = p("a1", 1.0); val q = p("q", 2.0); val n = maxOf(1, p("n", 10.0).toInt())
                listOf(
                    "Sₙ = ${f2(True3DMath.geoSum(a1, q, n))}　a₁ = ${fg(a1)}　q = ${fg(q)}　n = $n",
                    "q≠1 时 Sₙ = a₁(1−qⁿ)/(1−q)"
                )
            }
            "chart-arith-sum" -> {
                // v9.21：兜底 d 与数据默认一致（math-chart-arith-sum：d=1）；旧版 d=2。
                val a1 = p("a1", 1.0); val d = p("d", 1.0); val n = maxOf(1, p("n", 5.0).toInt())
                listOf(
                    "Sₙ = ${f2(True3DMath.arithSum(a1, d, n))}　a₁ = ${fg(a1)}　d = ${fg(d)}　n = $n",
                    "Sₙ = n(a₁+aₙ)/2（倒序相加法）"
                )
            }
            "chart-binomial" -> {
                val n = maxOf(1, p("n", 5.0).toInt()); val pp = p("p", 0.5)
                val kmax = maxOf(0, (n * pp).roundToInt())
                listOf(
                    "P(X=$kmax) = ${"%.3f".format(True3DMath.binomialPMF(n, kmax, pp))}　E(X) = np = ${f1(n * pp)}　D(X) = ${f2(n * pp * (1 - pp))}",
                    "P(X=k) = C(n,k)p^k(1−p)^(n−k)"
                )
            }
            "chart-normal" -> {
                val mu = p("mu", 0.0); val sigma = p("sigma", 1.0)
                listOf(
                    "X ~ N(${fg(mu)}, ${fg(sigma)})²　峰值 f(μ) = ${f2(True3DMath.normalPDF(mu, mu, sigma))}",
                    "μ±σ 内约 68%，μ±2σ 内约 95%，μ±3σ 内约 99.7%"
                )
            }
            "chart-freq", "chart-freq-line" -> {
                val w = p("w", 5.0)
                val gCount = maxOf(3, minOf(10, (25 / w).roundToInt()))
                listOf(
                    "组距 w = ${fg(w)}　组数 $gCount　频率之和 = 1（小矩形面积 = 频率）",
                    "直方图看面积，不是看高度；众数在最高矩形处"
                )
            }
            "chart-median" -> {
                val w = p("w", 1.0)
                val n = maxOf(3, minOf(8, p("n", 5.0).toInt()))
                val freqs: List<Double>
                if (n == 5) {
                    freqs = listOf(0.1, 0.2, 0.4, 0.2, 0.1)
                } else {
                    val weights = (0 until n).map { minOf((it + 1).toDouble(), (n - it).toDouble()) }
                    val s = weights.sum()
                    freqs = weights.map { it / s }
                }
                var cumF = 0.0; var medianData = 0.0; var found = false
                for (i in 0 until n) {
                    val before = cumF
                    cumF += freqs[i]
                    if (!found && cumF >= 0.5) {
                        found = true
                        medianData = (i + (0.5 - before) / freqs[i]) * w
                    }
                }
                listOf(
                    "中位数 ≈ ${f2(medianData)}（组距 w = ${fg(w)}，组数 $n）　面积平分点，左右面积各 0.5",
                    "中位数是累计频率 0.5 对应的横坐标"
                )
            }
            "chart-scatter" -> listOf(
                "相关系数 r = ${fg(p("r", 0.8))}　|r| 越大，线性相关越强",
                "r>0 正相关，r<0 负相关，r≈0 不相关"
            )
            "chart-regression" -> listOf(
                // v9.27：b 兜底与数据默认一致（math-chart-regression：b=0.8）；旧版 b=0.7。
                "回归直线 ŷ = ${f2(p("b", 0.8))}x + ${f2(p("a", 0.0))}　必过样本中心点 (x̄, ȳ)",
                "最小二乘法：残差平方和最小"
            )
            else -> listOf("当前：${model.params.joinToString("　") { "${it.label}：${fg(p(it.k, it.def))}" }}")
        }
        "bio3d" -> when (shape) {
            "dna" -> listOf(
                "已显示 ${minOf(maxOf(p("bp", 10.0).toInt(), 1), p("turns", 2.0).toInt() * 10)} 对碱基对　螺距 3.4 nm / 10 对　直径 2 nm",
                "碱基四色：A 红 T 蓝 G 绿 C 黄；A—T 两条氢键虚线、G—C 三条；橙/紫箭头为两链 5'→3'（反向平行）"
            )
            "dna-replication" -> listOf(
                "半保留复制：每个子代 DNA 一条旧链、一条新链",
                "复制需要模板、原料（脱氧核苷酸）、能量、酶；边解旋边复制"
            )
            "meiosis" -> {
                val phase = p("phase", 0.0).toInt()
                val (c, cd) = True3DMath.meiosisCounts(phase)
                listOf(
                    "染色体 $c 条　染色单体 $cd 条（人体 2n=46，减数分裂后 n=23）",
                    "减数分裂：染色体复制一次，细胞连续分裂两次"
                )
            }
            "population" -> listOf(
                "环境容纳量 K = ${f0(p("K", 500.0))}　时间 t = ${f0(p("t", 5.0))}",
                "S 形曲线：K/2 时增长速率最大；J 形是理想模型"
            )
            "hormone" -> {
                val glu = p("glucose", 5.5)
                listOf(
                    "血糖 ${f1(glu)} mmol/L（正常 3.9–6.1）　${if (glu > 6.1) "偏高：胰岛素分泌增加" else if (glu < 3.9) "偏低：胰高血糖素分泌增加" else "正常范围"}",
                    "胰岛素是唯一降血糖激素；负反馈调节"
                )
            }
            "blood-type" -> listOf(
                "子代：${True3DMath.bloodTypeCross(p("father", 1.0).toInt(), p("mother", 4.0).toInt())}",
                "ABO 血型：IA、IB 对 i 为显性；IAIB 为 AB 型"
            )
            "mendel" -> listOf(
                "F₂ 高茎 : 矮茎 = 3:1　基因型 DD:Dd:dd = 1:2:1",
                "等位基因分离，配子各带一个"
            )
            "energy-flow" -> listOf(
                "生产者 100 → 初级消费者 10–20 → 次级消费者 1–4（示意）　传递效率 10%–20%",
                "能量流动单向、不循环、逐级递减"
            )
            "genetic-code" -> {
                val codons = listOf("AUG：甲硫氨酸（起始）", "UUU：苯丙氨酸", "GCU：丙氨酸", "UAA：终止")
                val idx = minOf(maxOf(p("codon", 0.0).toInt(), 0), 3)
                listOf(
                    "当前密码子 ${codons[idx]}　密码子共 64 种，决定 20 种氨基酸",
                    "起始密码 AUG，终止密码 UAA/UAG/UGA"
                )
            }
            "phototropism" -> {
                val bend = minOf(p("light", 2.0) * p("t", 6.0) * 2.5, 40.0)
                listOf(
                    "弯曲角 ≈ ${f0(bend)}°（示意）　单侧光越强、时间越长，弯曲越明显",
                    "生长素背光侧多，背光侧生长快，胚芽鞘向光弯曲"
                )
            }
            "nerve" -> {
                // v9.9 Lane D：之前 nerve 读数是静态文案，t/phase 滑杆无处体现；现与场景同口径给当前阶段
                val stages = listOf("静息电位：外正内负（约 −70 mV）", "动作电位：Na⁺ 内流，峰值约 +30 mV", "复极化：K⁺ 外流，恢复静息电位", "突触传递：化学信号到下一个神经元")
                val phase = p("phase", 0.0).toInt()
                listOf(
                    "当前：${stages[minOf(maxOf(phase, 0), 3)]}　动作电位进程 t = ${fg(p("t", 5.0))}",
                    "兴奋以电信号传导，突触处以化学信号传递"
                )
            }
            "photosynthesis" -> {
                // v9.9 Lane D：之前 bio3d 读数缺 photosynthesis 分支，phase/light 只回显参数
                val stages = listOf("光反应：类囊体薄膜", "暗反应：叶绿体基质", "产物积累：糖类 + O₂", "光合作用全过程")
                val phase = p("phase", 0.0).toInt()
                listOf(
                    "当前：${stages[minOf(maxOf(phase, 0), 3)]}　光照强度 ${fg(p("light", 2.0))}：O₂ 气泡 ∝ 光强（示意，光饱和点之前）",
                    "左基粒类囊体（光反应：H₂O→O₂+ATP+NADPH）→金/青粒子搬运→右基质卡尔文环（暗反应：CO₂→糖类）"
                )
            }
            "respiration" -> {
                // v9.9 Lane D：之前 bio3d 读数缺 respiration 分支，phase 只回显参数
                val stages = listOf("第一阶段：细胞质基质，葡萄糖 → 丙酮酸", "第二阶段：线粒体基质，丙酮酸 → CO₂", "第三阶段：线粒体内膜，[H] + O₂ → H₂O（放能最多）")
                val phase = p("phase", 0.0).toInt()
                listOf(
                    "当前：${stages[minOf(maxOf(phase, 0), 2)]}",
                    "C₆H₁₂O₆ + 6O₂ = 6CO₂ + 6H₂O + 能量"
                )
            }
            "gene-expression" -> listOf(
                "转录在细胞核，翻译在核糖体；密码子是 mRNA 上三个相邻碱基",
                "DNA → mRNA → 蛋白质"
            )
            "immunity" -> {
                // v9.7 Lane 4：iOS 读数此前也缺 immunity 分支（已补），安卓同步补齐
                val line = p("line", 0.0).toInt()
                val phase = p("phase", 0.0).toInt()
                val stages = if (line == 0) listOf("抗原", "B 细胞", "浆细胞", "抗体") else listOf("抗原", "T 细胞", "效应 T 细胞", "靶细胞裂解")
                listOf(
                    "${if (line == 0) "体液免疫" else "细胞免疫"}：当前 ${stages[minOf(maxOf(phase, 0), 3)]}",
                    "体液免疫主角是抗体，细胞免疫主角是效应 T 细胞；记忆细胞保留免疫记忆"
                )
            }
            "ecosystem" -> {
                // v9.10 Lane E：之前 bio3d 读数缺 ecosystem 分支，level 只回显参数
                val ecoNames = listOf("生产者", "初级消费者", "次级消费者", "分解者")
                val ecoRoles = listOf("光合作用固定太阳能", "植食动物", "肉食动物", "细菌与真菌分解动植物遗体")
                val lv = minOf(maxOf(p("level", 0.0).toInt(), 0), 3)
                listOf(
                    "当前：${ecoNames[lv]}　${ecoRoles[lv]}",
                    "生态系统 = 生物群落 + 非生物环境；能量单向流动、逐级递减"
                )
            }
            "evolution" -> {
                // v9.10 Lane E：之前 bio3d 读数缺 evolution 分支；频率公式与场景曲线同口径（示意）
                val et = p("t", 5.0); val es = p("s", 0.5)
                val freq = 0.5 / (1 + kotlin.math.exp(-es * (et - 5))) + 0.1
                listOf(
                    "A 基因频率 ≈ ${f2(freq)}（t = ${f0(et)} 代，选择强度 s = ${f1(es)}；示意曲线）",
                    "自然选择使有利基因频率定向上升；进化的实质是基因频率的定向改变"
                )
            }
            "protein" -> {
                // v9.10 Lane E：之前 bio3d 读数缺 protein 分支，t 只回显参数
                val proNames = listOf("一级结构：氨基酸序列（肽键连接）", "二级结构：α-螺旋 / β-折叠（氢键维持）", "三级结构：整条链的空间结构")
                val pt = minOf(maxOf(p("t", 1.0).toInt(), 0), 2)
                listOf(
                    "当前：${proNames[pt]}",
                    "结构决定功能；变性破坏空间结构，不破坏肽键"
                )
            }
            else -> listOf("当前：${model.params.joinToString("　") { "${it.label}：${fg(p(it.k, it.def))}" }}")
        }
        "reaction3d" -> {
            // v9.7 Lane 4：之前 reaction3d 读数只有参数回显，现与场景同口径给计算效果（示意）
            when (model.id) {
                "chem-rxn-haber-3d" -> {
                    val t = p("T", 400.0); val pr = p("p", 10.0)
                    val rate = maxOf(0.2, 1.3 - t / 1000) * minOf(1.4, 0.5 + pr / 10)
                    listOf(
                        "NH₃ 相对浓度（示意）≈ ${f0(minOf(100.0, progress * rate * 100))}%　T = ${f0(t)}℃　p = ${fg(pr)} MPa",
                        "放热反应：T↑ 平衡左移，p↑ 平衡右移"
                    )
                }
                "chem-rxn-sulfuric-3d" -> {
                    val t = p("T", 450.0); val c = p("c", 1.0)
                    val conv = exp(-((t - 450) / 250).pow(2)) * minOf(c / 2, 1.0)
                    listOf(
                        "SO₃ 转化率（示意）≈ ${f0(progress * conv * 100)}%　T = ${f0(t)}℃（450℃附近最高）",
                        "接触室催化氧化：2SO₂ + O₂ ⇌ 2SO₃"
                    )
                }
                "chem-rxn-chloralkali-3d" -> listOf(
                    "气体生成速率 ∝ I·c（I = ${fg(p("I", 2.0))} A，c = ${fg(p("c", 1.0))} mol/L）",
                    "阳极：2Cl⁻ − 2e⁻ = Cl₂↑；阴极：2H⁺ + 2e⁻ = H₂↑"
                )
                "chem-rxn-iron-3d" -> {
                    val t = p("T", 1500.0); val ore = p("ore", 2.0)
                    val rate = minOf(2.0, 0.4 + (t - 1200) / 1500 + ore * 0.2)
                    listOf(
                        "铁水生成量（示意）≈ ${f0(minOf(100.0, progress * rate * 100))}%　炉温 ${f0(t)}℃",
                        "高炉炼铁：CO 作还原剂，Fe₂O₃ + 3CO = 2Fe + 3CO₂"
                    )
                }
                "chem-rxn-ammonia-3d" -> listOf(
                    "NH₃ 生成速率（示意）∝ 温度 × 药品质量（m = ${fg(p("m", 10.0))} g）",
                    "2NH₄Cl + Ca(OH)₂ = CaCl₂ + 2NH₃↑ + 2H₂O（加热）"
                )
                else -> { // chem-rxn-ethylene-3d
                    val t = p("T", 170.0)
                    listOf(
                        if (t < 150) "主产物：乙醚（140℃附近，取代反应）" else if (t >= 160) "主产物：乙烯（170℃，消去反应）" else "乙烯/乙醚混合（过渡温区）",
                        "乙醇消去制乙烯须迅速升温到 170℃，温度计水银球浸入液面下"
                    )
                }
            }
        }
        "chembench3d", "biobench3d", "physbench3d", "mathbench3d", "mol-explorer3d" -> {
            // bench 共享定义读数（B1/B6/B3/B45/B7/B8 同口径）：文本行占位符替换 +
            // readoutFormulas 实时求值 + phenomena 现象清单；标注/粒子身份进图例
            val bench = model.data.bench
            if (bench == null) {
                listOf("bench 定义缺失")
            } else {
                val stepCount = max(model.data.steps.size, 1)
                val cur = min((progress * stepCount).toInt(), stepCount - 1)
                val vars = benchDerivedVars(model, params, progress)
                val lines = ArrayList<String>()
                lines += "当前步骤 ${cur + 1}/$stepCount（装置上金色高亮部件即本步）"
                for (r in bench.readouts) {
                    if (!benchShowOKReadout(r.show, vars)) continue
                    var text = r.text
                    for (k in vars.keys.sortedByDescending { it.length }) {
                        text = text.replace("{$k}", "%.4g".format(vars[k] ?: 0.0))
                    }
                    lines += text
                }
                for (f in bench.readoutFormulas) {
                    val v = BenchExpr.eval(f.expr, vars)
                    lines += if (v != null) {
                        val basis = f.basis?.let { "（$it）" } ?: ""
                        "${f.name} = ${"%.4g".format(v)} ${f.unit}$basis"
                    } else "${f.name}：当前参数下无定义（如全反射/定义域外）"
                }
                if (bench.phenomena.isNotEmpty()) {
                    lines += "现象清单："
                    for (ph in bench.phenomena) {
                        lines += if (progress >= ph.at) "☑ ${ph.text}" else "☐ ${ph.text}"
                    }
                }
                val curLabels = bench.labels
                    .filter { benchShowOKReadout(it.show, vars) && (it.step == cur || it.step == -1) }
                    .map { it.text }
                if (curLabels.isNotEmpty()) lines += "本步标注：" + curLabels.joinToString("；")
                val particles = bench.particles
                    .filter { benchShowOKReadout(it.show, vars) }.map { it.label }
                if (particles.isNotEmpty()) lines += "微观粒子：" + particles.joinToString("、")
                lines
            }
        }
        else -> model.params.map { "${it.label}=${"%.2f".format(params[it.k] ?: it.def)}" }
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
    resetNonce: Int = 0,
    // B0 面板外壳：实时读数移入右侧/底部面板时传 false，避免画布下方重复一份
    showReadout: Boolean = true,
    // 全屏横屏：视口铺满剩余空间；showChrome=false 时只留模型视角，
    // 提示文案/数值输入/读数全部收进全屏菜单栏，不占画面。
    viewportModifier: Modifier = Modifier.fillMaxWidth().height(320.dp),
    showChrome: Boolean = true
) {
    var rendererRef by remember { mutableStateOf<True3DRenderer?>(null) }
    var glViewRef by remember { mutableStateOf<GLSurfaceView?>(null) }
    var lastResetNonce by remember { mutableStateOf(0) }
    val context = LocalContext.current
    val lifecycleOwner = LocalLifecycleOwner.current

    // v11：页面不可见/退后台立即 onPause 停 GL 线程，回前台 onResume；
    // 离开组合（切页/全屏切换卸载内联）时 onDispose + AndroidView.onRelease 双保险停渲染。
    DisposableEffect(lifecycleOwner) {
        val observer = LifecycleEventObserver { _, event ->
            when (event) {
                Lifecycle.Event.ON_PAUSE -> glViewRef?.onPause()
                Lifecycle.Event.ON_RESUME -> glViewRef?.onResume()
                else -> Unit
            }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose {
            lifecycleOwner.lifecycle.removeObserver(observer)
            glViewRef?.onPause()
        }
    }

    // v11 热状态自动降档（PowerManager thermal status，API 29+；minSdk 26 守卫）：
    // LIGHT 细节 0.8；MODERATE 30fps+细节 0.6；SEVERE 及以上 20fps+细节 0.45。
    // MSAA 在 EGL 配置创建时定死、运行中改不了，靠帧率+几何降档卸热。
    DisposableEffect(context) {
        fun applyThermal(status: Int) {
            val (intervalNs, scale) = when {
                status >= PowerManager.THERMAL_STATUS_SEVERE -> 50_000_000L to 0.45f
                status >= PowerManager.THERMAL_STATUS_MODERATE -> 33_333_333L to 0.6f
                status >= PowerManager.THERMAL_STATUS_LIGHT -> 16_666_667L to 0.8f
                else -> 16_666_667L to 1f
            }
            True3DQuality.detailScale = scale
            rendererRef?.frameIntervalNs = intervalNs
        }
        var listener: PowerManager.OnThermalStatusChangedListener? = null
        var powerManager: PowerManager? = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            powerManager = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
            powerManager?.let { pm ->
                applyThermal(pm.currentThermalStatus)
                val l = PowerManager.OnThermalStatusChangedListener { status ->
                    applyThermal(status)
                }
                listener = l
                pm.addThermalStatusListener(context.mainExecutor, l)
            }
        }
        onDispose {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                listener?.let { l -> powerManager?.removeThermalStatusListener(l) }
            }
        }
    }

    AndroidView(
        factory = { ctx ->
            GLSurfaceView(ctx).apply {
                setEGLContextClientVersion(2)
                // v11：暂停时保留 EGL 上下文，回前台不重建着色器/几何
                preserveEGLContextOnPause = true
                // v11 MSAA 4x→2x 降 GPU 带宽/发热；创建时已 MODERATE 以上热状态直接关 MSAA。
                // 优先选带采样缓冲的 EGL 配置，不支持时回落默认（无 MSAA）。
                val initialThermal = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    (ctx.getSystemService(Context.POWER_SERVICE) as? PowerManager)
                        ?.currentThermalStatus ?: PowerManager.THERMAL_STATUS_NONE
                } else PowerManager.THERMAL_STATUS_NONE
                val msaaSamples =
                    if (initialThermal >= PowerManager.THERMAL_STATUS_MODERATE) 0 else 2
                setEGLConfigChooser(object : GLSurfaceView.EGLConfigChooser {
                    override fun chooseConfig(egl: EGL10, display: EGLDisplay): EGLConfig? {
                        val attribs = intArrayOf(
                            EGL10.EGL_RED_SIZE, 8, EGL10.EGL_GREEN_SIZE, 8,
                            EGL10.EGL_BLUE_SIZE, 8, EGL10.EGL_ALPHA_SIZE, 8,
                            EGL10.EGL_DEPTH_SIZE, 16, 0x3040, 4, // EGL_RENDERABLE_TYPE=ES2
                            0x3032, if (msaaSamples > 0) 1 else 0, // EGL_SAMPLE_BUFFERS
                            0x3033, msaaSamples, // EGL_SAMPLES
                            EGL10.EGL_NONE
                        )
                        val configs = arrayOfNulls<EGLConfig>(1)
                        val num = IntArray(1)
                        val ok = egl.eglChooseConfig(display, attribs, configs, 1, num)
                        if (ok && num[0] > 0) return configs[0]
                        val fallback = intArrayOf(
                            EGL10.EGL_RED_SIZE, 8, EGL10.EGL_GREEN_SIZE, 8,
                            EGL10.EGL_BLUE_SIZE, 8, EGL10.EGL_ALPHA_SIZE, 8,
                            EGL10.EGL_DEPTH_SIZE, 16, 0x3040, 4,
                            EGL10.EGL_NONE
                        )
                        egl.eglChooseConfig(display, fallback, configs, 1, num)
                        return configs[0]
                    }
                })
                val renderer = True3DRenderer()
                // 创建时已热：帧率直接按热档起步，不等监听回调
                if (initialThermal >= PowerManager.THERMAL_STATUS_SEVERE) {
                    renderer.frameIntervalNs = 50_000_000L
                } else if (initialThermal >= PowerManager.THERMAL_STATUS_MODERATE) {
                    renderer.frameIntervalNs = 33_333_333L
                }
                setRenderer(renderer)
                renderMode = GLSurfaceView.RENDERMODE_CONTINUOUSLY
                rendererRef = renderer
                glViewRef = this
                // B0 手势四修复（审计 §2.3）：俯仰放宽 ±1.45rad、惯性、双指抬起重锚、
                // 双击复位；渲染器状态经 queueEvent 入 GL 线程，消除 UI/GL 竞态。
                var lastX = 0f; var lastY = 0f
                var lastDist = 0f
                var lastMidX = 0f; var lastMidY = 0f
                var downTime = 0L; var downX = 0f; var downY = 0f
                var lastTapTime = 0L
                var velAz = 0f; var velEl = 0f; var lastMoveTime = 0L
                setOnTouchListener { _, ev ->
                    when (ev.actionMasked) {
                        MotionEvent.ACTION_DOWN -> {
                            lastX = ev.x; lastY = ev.y
                            downTime = ev.eventTime; downX = ev.x; downY = ev.y
                            velAz = 0f; velEl = 0f; lastMoveTime = ev.eventTime
                            queueEvent { renderer.velAzimuth = 0f; renderer.velElevation = 0f }
                        }
                        MotionEvent.ACTION_POINTER_DOWN -> {
                            lastDist = 0f
                            lastMidX = (ev.getX(0) + ev.getX(1)) / 2
                            lastMidY = (ev.getY(0) + ev.getY(1)) / 2
                        }
                        MotionEvent.ACTION_POINTER_UP -> {
                            // 双指变单指：以剩余手指重锚，画面不跳
                            val remain = if (ev.actionIndex == 0) 1 else 0
                            if (remain < ev.pointerCount) {
                                lastX = ev.getX(remain); lastY = ev.getY(remain)
                            }
                            lastDist = 0f
                        }
                        MotionEvent.ACTION_MOVE -> {
                            if (ev.pointerCount == 1) {
                                val dAz = -(ev.x - lastX) * 0.01f
                                val dEl = (ev.y - lastY) * 0.008f
                                val dtMs = (ev.eventTime - lastMoveTime).coerceAtLeast(1)
                                velAz = dAz * 1000f / dtMs; velEl = dEl * 1000f / dtMs
                                lastMoveTime = ev.eventTime
                                lastX = ev.x; lastY = ev.y
                                queueEvent {
                                    renderer.azimuth += dAz
                                    renderer.elevation =
                                        (renderer.elevation + dEl).coerceIn(-1.45f, 1.45f)
                                }
                            } else if (ev.pointerCount == 2) {
                                val dx = ev.getX(0) - ev.getX(1)
                                val dy = ev.getY(0) - ev.getY(1)
                                val d = kotlin.math.sqrt(dx * dx + dy * dy)
                                val midX = (ev.getX(0) + ev.getX(1)) / 2
                                val midY = (ev.getY(0) + ev.getY(1)) / 2
                                val dMidX = midX - lastMidX
                                val dMidY = midY - lastMidY
                                val prevDist = lastDist
                                lastDist = d; lastMidX = midX; lastMidY = midY
                                queueEvent {
                                    if (prevDist > 0f && d > 0f) {
                                        renderer.distance =
                                            (renderer.distance * prevDist / d).coerceIn(4f, 24f)
                                    }
                                    val k = renderer.distance * 0.0016f
                                    val cosAz = cos(renderer.azimuth)
                                    val sinAz = sin(renderer.azimuth)
                                    renderer.targetOffX += -dMidX * k * cosAz
                                    renderer.targetOffZ += dMidX * k * sinAz
                                    renderer.targetOffY += dMidY * k
                                }
                            }
                        }
                        MotionEvent.ACTION_UP -> {
                            val isTap = ev.eventTime - downTime < 250 &&
                                kotlin.math.abs(ev.x - downX) < 24 &&
                                kotlin.math.abs(ev.y - downY) < 24
                            if (isTap && ev.eventTime - lastTapTime < 350) {
                                lastTapTime = 0L
                                queueEvent { renderer.resetView() } // 双击复位
                            } else {
                                if (isTap) lastTapTime = ev.eventTime
                                val vAz = velAz.coerceIn(-6f, 6f)
                                val vEl = velEl.coerceIn(-4f, 4f)
                                queueEvent {
                                    renderer.velAzimuth = vAz; renderer.velElevation = vEl
                                }
                            }
                            lastDist = 0f
                        }
                        MotionEvent.ACTION_CANCEL -> { lastDist = 0f }
                    }
                    true
                }
            }
        },
        onRelease = { view -> view.onPause() },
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
        modifier = viewportModifier
    )
    if (!showChrome) return
    Text(
        "真 3D（OpenGL ES PBR 自绘）· 单指拖动旋转，双指缩放/平移，双击复位",
        style = MaterialTheme.typography.bodySmall
    )
    if (showReadout) True3DReadout(model = model, params = params.toMap(), progress = progress, flags = flags)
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

// v9.14 Lane F O2：Android 点位字母行（GL 层无 3D 钉住文字，字母只能落在下方读数面板）。
// 根因：此前 flags.letters 全文件只在 1 处被读（sphere3d 的一句静态提示），其余 26 类场景
// 开关拨动无任何可见效果；数值读数由 flags.numbers 控制，字母内容从未进过读数面板。
// 本函数按场景给出点位字母标注（内容逐项核对过 iOS 同场景 labelNode(kind: .letter)），
// 由 True3DReadout 按 flags.letters 开关显示/隐藏，与数值读数相互独立。
// v9.27：true3DLetterLines 接 live 参数（True3DReadout 传入），供圆锥截面等需按当前参数算文案的形状使用；
// 缺参时回落到模型 params 的 def（即数据默认）。
private fun true3DLetterLines(model: DemoModel, params: Map<String, Double> = emptyMap()): List<String> {
    val shape = model.data.shape ?: ""
    fun pv(k: String, def: Double): Double = params[k] ?: model.params.firstOrNull { it.k == k }?.def ?: def
    return when (model.data.scene) {
        "field3d" -> listOf("点位字母：x、y、z·B（坐标轴），p⁺（质子）、v（速度矢量）、F（洛伦兹力）、E（电场）")
        "sphere3d" -> listOf("点位字母：O（球心）")
        "reaction3d" -> listOf("点位字母：无（装置与试剂名为结构标注）")
        "mitosis3d" -> listOf("点位字母：无（时期名为结构标注）")
        "groove3d" -> listOf("点位字母：x、y、O（坐标系原点），M（滑块质量标识）")
        "circuit3d" -> listOf("点位字母：N、S（交流发电机磁极）")
        "magnet3d" -> listOf("点位字母：N、S（磁极），v（磁铁速度，金箭头），B（磁感线，青箭头），感应电流（金弧箭头），e⁻（导线青点），G（灵敏电流计）")
        "lens3d" -> listOf("点位字母：O（光心），物，阴极 K、阳极 A，e⁻")
        "drop3d" -> listOf("点位字母：无")
        "efield3d" -> listOf("点位字母：+Q（点电荷），q₀（试探电荷）")
        "track3d" -> listOf("点位字母：E_k（动能）、E_p（势能）")
        "piston3d" -> listOf("点位字母：无")
        "wave3d" -> listOf("点位字母：O（平衡位置）")
        "orbit3d" -> listOf("点位字母：O（转盘圆心），v（切向，金），aₙ（向心加速度，青），F（向心力，红），T（绳拉力，沿绳红），mg（重力，绿向下）")
        "vessel3d" -> listOf("点位字母：无")
        "decay3d" -> listOf("点位字母：t（时间）、N（剩余核数）")
        "pendulum3d" -> listOf("点位字母：无")
        "doubleslit3d" -> listOf("点位字母：无")
        "collision3d" -> listOf("点位字母：无")
        "solid3d" -> listOf("点位字母：正方体顶点 A B C D（下底）E F G H（上底），截面顶点 P₁…Pₙ（红点）；S（锥顶），O（球心）")
        "mol3d" -> listOf("点位字母：元素符号（C、H、O、N…，钉在原子球旁）")
        "lattice3d" -> listOf(
            "点位字母：离子符号（" + when (shape) {
                "nacl" -> "Na⁺、Cl⁻"
                "kcl" -> "K⁺、Cl⁻"
                "cao" -> "Ca²⁺、O²⁻"
                "mgo" -> "Mg²⁺、O²⁻"
                "fe2o3" -> "Fe³⁺、O²⁻"
                "caco3" -> "Ca²⁺、CO₃²⁻"
                "graphite" -> "C（层内）"
                "crystal" -> "Cs⁺、Cl⁻ / C（金刚石）"
                else -> "Na⁺、Cl⁻"
            } + "，钉在离子球旁）"
        )
        "beaker3d" -> listOf("点位字母：无（离子/试剂名为结构标注）")
        "electro3d" -> listOf("点位字母：H₂↑（阴极）、O₂↑（阳极）、H⁺、OH⁻，e⁻：负极 → 正极，盐桥 K⁺ / NO₃⁻")
        "plant3d" -> listOf("点位字母：无（流程文字为结构标注）")
        "curve3d" -> if (shape == "conic-section") {
            // v9.27：截面类型文案（与 iOS builder 钉字、两端读数同口径：θ>89° 圆、θ>α 椭圆、θ=α 抛物线（v9.60 复核：容差收至 0.01°，θ=α−5° 为双曲线）、其余双曲线；
            // 默认 θ=60°、α=30° 时为椭圆）。Android GL 无 3D 钉住文字，文案落在此字母行，由「点位字母」开关控制。
            val theta = pv("theta", 60.0); val alpha = pv("alpha", 30.0)
            val typeText = if (theta > 89) "圆" else if (theta > alpha + 0.01) "椭圆" else if (kotlin.math.abs(theta - alpha) < 0.01) "抛物线" else "双曲线"
            listOf("点位字母：截面：$typeText　θ=${"%.0f".format(theta)}° α=${"%.0f".format(alpha)}°")
        } else listOf("点位字母：x、y、z（坐标轴），渐近线等文字标注")
        "bio3d" -> listOf(
            if (shape == "dna") "点位字母：A（红）T（蓝）G（绿）C（黄）碱基半档，氢键虚线 2/3 条，5'→3' 两链反向，磷酸（橙球）—脱氧核糖（紫块）骨架"
            else if (shape == "photosynthesis") "点位字母：叶绿体双层膜，基粒·类囊体（光反应），基质·卡尔文环（暗反应），H₂O 入 / O₂↑ / ATP+NADPH / CO₂ 入 / 糖类出"
            else "点位字母：碱基配对 A—T、G—C；基因型字母（DD、Dd、dd，IA、IB、i）"
        )
        else -> listOf("点位字母：无")
    }
}

@Composable
fun True3DReadout(
    model: DemoModel,
    params: Map<String, Double>,
    progress: Float,
    flags: True3DDisplayFlags = True3DDisplayFlags()
) {
    // v9.14 Lane F O2：数值与字母各自独立开关（与 iOS True3DReadoutView 只关数值不同，
    // Android 字母只能落在读数面板，故字母行也在这里按 flags.letters 显示/隐藏）。
    Column {
        // 数值标注关闭：读数面板只留提示行（画面上的数值标签已由 flags 同步隐藏）。
        if (!flags.numbers) {
            Text("数值标注已关闭——打开「数值标注」查看实时读数。", style = MaterialTheme.typography.bodyMedium)
        } else {
            // v9.6 Lane 2：与 DemoScreen 共用同一份 true3DReadouts()，不再维护第二份旧版 when
            //（旧版只覆盖 Batch 1/2 的 9 个场景，新场景会掉回参数回显，与计算读数不一致）。
            val lines: List<String> = true3DReadouts(model, params, progress.toDouble())
            // 读数含 ½、⅓、√2/12、E_m 等公式，一律走 LatexText 公式规范
            lines.forEach { LatexText(it, style = MaterialTheme.typography.bodyMedium) }
        }
        // 点位字母关闭：只留提示行；打开时显示本场景的点位字母标注（见 true3DLetterLines）。
        if (!flags.letters) {
            Text("点位字母已关闭——打开「点位字母」查看点位标注。", style = MaterialTheme.typography.bodyMedium)
        } else {
            true3DLetterLines(model, params).forEach { LatexText(it, style = MaterialTheme.typography.bodyMedium) }
        }
    }
    Spacer(Modifier.height(4.dp))
}
