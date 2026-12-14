import SwiftUI
import SceneKit

// MARK: - v9.3 Lane D 真 3D（SceneKit，原生系统框架，无外部库）
//
// 渲染标准对照演示空间 zhen-3dmo-xing-xiao-guo-yan-shi（Three.js 样板）：
// 深色舞台、轨道旋转 + 缩放、标注钉在零件上、参数即时驱动画面、实时读数 + 现象 + 方程式。
// 本文件把同一标准搬进原生 SceneKit：SCNView 自带轨道相机（allowsCameraControl），
// 材质用 MeshStandard 系（SCNMaterial：漫反射 + 粗糙度 + 金属度 + 透明玻璃），
// 标注用 SCNText 钉在节点上，轨迹/半径/球心全部由参数实时算出。
// engine == "scenekit" 的模型走这里；engine 为空的地理 2D 模型继续走 2D Canvas，不受影响（个数以 demo-packs 实测为准）。
// 地理 16 个模型不在真 3D 范围内（用户 2026-12-11 修正：地理保留 2D）。

// MARK: - 纯函数（读数与场景共用；公式与 Android True3DMath / 校验脚本一致）

enum True3D {
    static let protonQ = 1.602e-19   // C
    static let protonM = 1.673e-27   // kg
    static let g = 9.8

    /// 质子回旋半径（cm）：r = mv/qB，v 以 ×10⁵ m/s 计
    static func protonRadiusCm(v5: Double, B: Double) -> Double {
        guard B > 0 else { return 0 }
        return 100 * protonM * (v5 * 1e5) / (protonQ * B)
    }

    /// 质子回旋周期（ns）：T = 2πm/qB
    static func protonPeriodNs(B: Double) -> Double {
        guard B > 0 else { return 0 }
        return 2 * Double.pi * protonM / (protonQ * B) * 1e9
    }

    /// 复合场轨迹：洛伦兹力 + 电场力，Boris 算法数值积分（带电粒子模拟的标准算法，
    /// 能量守恒、无人工螺旋；720 步回旋半径误差 <1%）。B 沿 +z，E 沿 +x。
    /// 返回场景坐标点列与每点速度（m/s）。叠加电场后导引中心沿 E×B 方向漂移
    ///（E 沿 +x、B 沿 +z 时漂移沿 −y，与电场方向垂直——不是沿电场方向）。
    static func fieldTrajectory(x0: Double, y0: Double, thetaDeg: Double,
                                v5: Double, B: Double, E: Double,
                                steps: Int = 720) -> (points: [SCNVector3], speeds: [Double]) {
        let v = v5 * 1e5
        let theta = thetaDeg * Double.pi / 180
        var px = 0.0, py = 0.0
        var vx = v * cos(theta), vy = v * sin(theta)
        let omega = protonQ * B / protonM
        let period = 2 * Double.pi / max(omega, 1e-12)
        let dt = 2 * period / Double(steps)
        // 场景比例：真实半径 r 对应场景半径（与演示空间一致的截断区间）
        let rReal = protonM * v / (protonQ * B)
        let rScene = min(max(0.34 * v5 / B, 0.8), 2.5)
        let k = rScene / max(rReal, 1e-12)
        // Boris：t = tan(ω·dt/2) 沿 z，s = 2t/(1+t²)
        let t = tan(omega * dt / 2)
        let s = 2 * t / (1 + t * t)
        let qmdt2 = (protonQ / protonM) * (dt / 2)
        var points: [SCNVector3] = []
        var speeds: [Double] = []
        for _ in 0..<steps {
            points.append(SCNVector3(Float(x0 + px * k), Float(y0 + py * k), 0))
            speeds.append(hypot(vx, vy))
            // v⁻ = v + (qE/m)(dt/2)，E 沿 x
            let vmx = vx + qmdt2 * E, vmy = vy
            // v′ = v⁻ + v⁻ × t（t 沿 z）
            let vpx = vmx + vmy * t, vpy = vmy - vmx * t
            // v⁺ = v⁻ + v′ × s
            vx = vmx + vpy * s + qmdt2 * E
            vy = vmy - vpx * s
            px += vx * dt
            py += vy * dt
        }
        return (points, speeds)
    }

    /// 长方体：外接球半径；仅正方体有内切球
    static func cuboidSphere(a: Double, b: Double, c: Double) -> (R: Double, rIn: Double?) {
        let R = 0.5 * sqrt(a * a + b * b + c * c)
        let rIn = (a == b && b == c) ? a / 2 : nil
        return (R, rIn)
    }

    /// 正四面体：R = a√6/4，r = a√6/12，球心在底面中心上方 h/4
    static func tetraSphere(a: Double) -> (R: Double, rIn: Double, h: Double) {
        (a * sqrt(6) / 4, a * sqrt(6) / 12, a * sqrt(2.0 / 3.0))
    }

    /// 圆柱（shape 0）/ 圆锥（shape 1）：外接球半径与内切球半径（nil = 不存在）
    static func cylConeSphere(shape: Double, r: Double, h: Double) -> (R: Double, rIn: Double?) {
        if shape < 0.5 {
            let R = sqrt(r * r + (h / 2) * (h / 2))
            let rIn = abs(h - 2 * r) < 0.05 ? r : nil
            return (R, rIn)
        }
        let R = (r * r + h * h) / (2 * h)
        let rIn = r * h / (r + sqrt(r * r + h * h))
        return (R, rIn)
    }

    /// 圆台 / 正四棱台（R、r 为上下底外接圆半径）：球心距下底 x，外接球半径，内切球半径
    static func frustumSphere(R: Double, r: Double, h: Double) -> (x: Double, Rs: Double, rIn: Double?) {
        let x = (r * r - R * R + h * h) / (2 * h)
        let Rs = sqrt(R * R + x * x)
        let slant = sqrt((R - r) * (R - r) + h * h)
        let rIn = abs(slant - (R + r)) < 0.05 ? h / 2 : nil
        return (x, Rs, rIn)
    }

    /// 串联：I = U/(R1+R2)，V1 = I·R1，V2 = I·R2（电流处处相等，电压按电阻分配）
    static func seriesReadouts(U: Double, R1: Double, R2: Double)
        -> (I: Double, V1: Double, V2: Double) {
        let I = U / (R1 + R2)
        return (I, I * R1, I * R2)
    }

    /// 并联：I1 = U/R1，I2 = U/R2，I = I1+I2（各支路电压相等，电流与电阻成反比）
    static func parallelReadouts(U: Double, R1: Double, R2: Double)
        -> (I: Double, I1: Double, I2: Double) {
        (U / R1 + U / R2, U / R1, U / R2)
    }

    /// 欧姆定律实验：I = U/(R+Rh)，V = I·R（Rh 为滑动变阻器接入值）
    static func ohmReadouts(U: Double, R: Double, Rh: Double) -> (I: Double, V: Double) {
        let I = U / (R + Rh)
        return (I, I * R)
    }

    /// 通电直导线磁场：B = μ₀I/(2πr)（μ₀ = 4π×10⁻⁷）
    static func wireB(I: Double, rCm: Double) -> Double {
        guard rCm > 0 else { return 0 }
        return 4 * Double.pi * 1e-7 * I / (2 * Double.pi * rCm / 100) * 1e6 // μT
    }

    /// 洛伦兹力圆周运动：质子 r = mv/qB（cm），T = 2πm/qB（ns），与复合场同口径
    static func lorentzRadiusCm(v5: Double, B: Double) -> Double { protonRadiusCm(v5: v5, B: B) }

    /// 凹透镜成像（f 取负值；带符号约定：m = +|v|/u，正立为正）：v = uf/(u−f)，|v| = u|f|/(u+|f|)，恒为正立缩小虚像
    static func concaveImage(fAbs: Double, u: Double) -> (v: Double, m: Double) {
        let v = u * (-fAbs) / (u + fAbs)
        return (v, abs(v) / u)
    }

    /// 折射定律：θ₂ = asin(sinθ₁/n)；临界角 C = asin(1/n)
    static func refraction(theta1Deg: Double, n: Double) -> (theta2Deg: Double, critDeg: Double) {
        let t2 = asin(min(max(sin(theta1Deg * Double.pi / 180) / n, -1), 1)) * 180 / Double.pi
        return (t2, asin(min(1 / n, 1)) * 180 / Double.pi)
    }

    /// 自由落体：t = √(2h/g)，v = gt，落地速度 v = √(2gh)
    static func freefall(h: Double, g: Double) -> (t: Double, vLand: Double) {
        (sqrt(2 * h / g), sqrt(2 * g * h))
    }

    /// 点电荷电场：E = kQ/r²（Q 以 μC 计，r 以 m 计，E 以 kV/m 计）
    static func pointE(Q_uC: Double, r: Double) -> Double {
        guard r > 0 else { return 0 }
        return 9.0e9 * Q_uC * 1e-6 / (r * r) / 1000
    }

    // MARK: v9.5 Lane 2 Batch 3/4 公式集（与 Batch 3/4 校验脚本同口径，默认参数已独立验算）
    /// 牛顿第二定律：a = F/m
    static func newtonAcc(F: Double, m: Double) -> Double { m > 0 ? F / m : 0 }
    /// 匀变速：v = v₀+at，x = v₀t+½at²
    static func uacc(v0: Double, a: Double, t: Double) -> (v: Double, x: Double) {
        (v0 + a * t, v0 * t + 0.5 * a * t * t)
    }
    /// 摩擦力：f = μN = μmg
    static func friction(mu: Double, m: Double) -> Double { mu * m * g }
    /// 动量定理：I = FΔt，Δv = I/m
    static func impulse(F: Double, dt: Double, m: Double) -> (I: Double, dv: Double) {
        (F * dt, m > 0 ? F * dt / m : 0)
    }
    /// 胡克定律：F = kx
    static func hookeForce(k: Double, x: Double) -> Double { k * x }
    /// 机械能守恒：v = √(2gh)，E = mgh
    static func mechEnergy(m: Double, h: Double) -> (v: Double, E: Double) {
        (sqrt(2 * g * h), m * g * h)
    }
    /// 卡诺效率：η = 1 − T_C/T_H
    static func carnotEta(TH: Double, TC: Double) -> Double { TH > 0 ? 1 - TC / TH : 0 }
    /// 理想气体：p = nRT/V（V 以 L 计，p 以 kPa 计）
    static func idealGasP(n: Double, T: Double, V_L: Double) -> Double {
        V_L > 0 ? n * 8.314 * T / V_L : 0
    }
    /// 声波波长：λ = v/f（v = 340 m/s）
    static func soundLambda(f: Double) -> Double { f > 0 ? 340 / f : 0 }
    /// 驻波：λ = 2L/n，f = nv/(2L)（v 为弦上波速，默认 100 m/s）
    static func standingWave(L: Double, n: Double, v: Double = 100) -> (lambda: Double, f: Double) {
        n > 0 ? (2 * L / n, n * v / (2 * L)) : (0, 0)
    }
    /// 波的干涉条纹间距：Δx = Lλ/d
    static func interferenceDx(L: Double, lam: Double, d: Double) -> Double {
        d > 0 ? L * lam / d : 0
    }
    /// 多普勒效应（波源靠近）：f′ = f₀·v/(v−v_s)
    static func dopplerF(f0: Double, vs: Double, v: Double = 340) -> Double {
        v - vs != 0 ? f0 * v / (v - vs) : 0
    }
    /// 简谐运动：ω = 2π/T，v_max = Aω
    static func harmonic(T: Double, A: Double) -> (omega: Double, vmax: Double) {
        let w = T > 0 ? 2 * Double.pi / T : 0
        return (w, A * w)
    }
    /// 向心力：F = mω²r，v = ωr
    static func centripetal(m: Double, w: Double, r: Double) -> (F: Double, v: Double) {
        (m * w * w * r, w * r)
    }
    /// 开普勒第三定律：T = √a³（a 以 AU 计，T 以年计）
    static func keplerPeriod(aAU: Double) -> Double { sqrt(aAU * aAU * aAU) }
    /// 卫星速度：v = √(GM/(R+h))（km/s）
    static func satelliteV(hKm: Double) -> Double {
        sqrt(3.986e14 / ((6371 + hKm) * 1000)) / 1000
    }
    /// 浮力：F = ρgV（ρ 以 g/cm³ 计，V 以 cm³ 计）
    static func buoyancy(rho: Double, Vcm3: Double) -> Double { rho * Vcm3 * g * 1e-3 }
    /// 压强：p = F/S（Pa）
    static func pressure(F: Double, S: Double) -> Double { S > 0 ? F / S : 0 }
    /// 电容器：Q = CU（μC），E = ½CU²（mJ；C 以 μF 计）
    static func capacitor(C_uF: Double, U: Double) -> (Q: Double, E_mJ: Double) {
        (C_uF * U, 0.5 * C_uF * U * U / 1000)
    }
    /// 变压器：U₂ = U₁·n₂/n₁
    static func transformerU2(U1: Double, N1: Double, N2: Double) -> Double {
        N1 > 0 ? U1 * N2 / N1 : 0
    }
    /// 交流电有效值：E = E_m/√2
    static func acEff(Em: Double) -> Double { Em / sqrt(2) }
    /// 电功率：P = U²/R，I = U/R
    static func power(U: Double, R: Double) -> (P: Double, I: Double) {
        R > 0 ? (U * U / R, U / R) : (0, 0)
    }
    /// 凸透镜成像（带符号约定：u、v 取正值距离；m = −v/u，倒立为负、正立为正）：v = uf/(u−f)（u>f 时为实像）
    static func convexImage(f: Double, u: Double) -> (v: Double, m: Double) {
        guard u != f else { return (Double.infinity, 0) }
        let v = u * f / (u - f)
        return (v, -v / u)
    }
    /// 光电效应：E_k = hν − W₀（ν 以 ×10¹⁴ Hz 计，h = 4.136×10⁻¹⁵ eV·s）
    static func photoEk(nu14: Double, W_eV: Double) -> Double { nu14 * 1e14 * 4.136e-15 - W_eV }
    /// 放射性衰变：N = N₀·(1/2)^(t/T½)
    static func decayN(N0: Double, t: Double, Thalf: Double) -> Double {
        Thalf > 0 ? N0 * pow(0.5, t / Thalf) : 0
    }
    /// 单摆周期：T = 2π√(l/g)
    static func pendulumT(L: Double) -> Double { 2 * Double.pi * sqrt(L / g) }
    /// 双缝干涉条纹间距：Δx = lλ/d（l 以 m、λ 以 nm、d 以 mm 计，Δx 以 mm 计）
    static func doubleslitDx(l: Double, lamNm: Double, dMm: Double) -> Double {
        dMm > 0 ? l * lamNm * 1e-9 / (dMm * 1e-3) * 1000 : 0
    }
    /// 对心碰撞：弹性 v₁′=(m₁−m₂)v₁/(m₁+m₂)、v₂′=2m₁v₁/(m₁+m₂)；
    /// 完全非弹性共速 V=m₁v₁/(m₁+m₂)，动能损失 ΔE_k
    static func collision(m1: Double, m2: Double, v1: Double, mode: Double)
        -> (v1p: Double, v2p: Double, dEk: Double) {
        let s = m1 + m2
        if mode < 0.5 {
            let a = (m1 - m2) / s * v1, b = 2 * m1 / s * v1
            return (a, b, 0)
        }
        let V = m1 * v1 / s
        return (V, V, 0.5 * m1 * v1 * v1 - 0.5 * s * V * V)
    }
    /// 立体几何体积：正四面体 √2/12·a³；正八面体 √2/3·a³；圆锥 ⅓πr²h；
    /// 圆柱 πr²h；球 4/3πr³；圆台 ⅓πh(R²+Rr+r²)；球截面 r=√(R²−d²)
    static func solidVolume(shape: String, a: Double, b: Double, c: Double,
                            R: Double, r: Double, h: Double) -> Double {
        switch shape {
        case "tetra": return sqrt(2) / 12 * a * a * a
        case "octa": return sqrt(2) / 3 * a * a * a
        case "cone": return Double.pi * r * r * h / 3
        case "cylinder": return Double.pi * r * r * h
        case "sphere": return 4 / 3 * Double.pi * r * r * r
        case "frustum": return Double.pi * h * (R * R + R * r + r * r) / 3
        case "cuboid": return a * b * c
        case "prism-tri": return sqrt(3) / 4 * a * a * h
        case "prism-hex": return 3 * sqrt(3) / 2 * a * a * h
        case "pyramid-tri": return sqrt(3) / 4 * a * a * h / 3
        case "pyramid-quad": return a * a * h / 3
        default: return 0
        }
    }
    /// 分子 CPK 配色（元素 → RGB）
    static func cpkColor(_ el: String) -> (Double, Double, Double) {
        switch el {
        case "H": return (1, 1, 1)
        case "C": return (0.25, 0.25, 0.25)
        case "O": return (1, 0.2, 0.2)
        case "N": return (0.2, 0.35, 1)
        case "Cl": return (0.2, 0.85, 0.2)
        case "S": return (1, 0.85, 0.2)
        case "P": return (1, 0.55, 0.1)
        default: return (0.6, 0.6, 0.6)
        }
    }
    /// 分子原子半径（场景单位，按共价半径比例）
    static func cpkRadius(_ el: String) -> Double {
        switch el {
        case "H": return 0.22
        case "C": return 0.34
        case "O": return 0.32
        case "N": return 0.32
        case "Cl": return 0.42
        case "S": return 0.42
        case "P": return 0.42
        default: return 0.34
        }
    }

    /// 小球 + 光滑圆槽：共同速度、最大高度、是否冲出槽口（解析锚点）
    static func grooveReadouts(v0: Double, m: Double, M: Double, Rg: Double)
        -> (V1: Double, hMax: Double, leavesGroove: Bool) {
        let V1 = m * v0 / (m + M)
        let hMax = v0 * v0 / (2 * g) * M / (m + M)
        return (V1, hMax, hMax >= Rg)
    }

    // MARK: 圆槽真实约束动力学（v94-groove；与校验脚本 groove-verify.py 同一套算法）
    //
    // 几何（地面系，米）：弧半径 R，弧底 B 地面坐标 S，圆心 C=(S, R)；
    // 球在弧上用角 φ（φ=0 弧底，φ=90° 弧口，弧口切线竖直）：
    //   球心 x = S + R·sinφ，y = R·(1−cosφ)。
    // 水平动量守恒：V = (m·v₀ − m·R·cosφ·φ̇)/(m+M)。
    // 弧面约束拉格朗日方程：
    //   φ̈ = [ −(m/(m+M))·sinφ·cosφ·φ̇² − (g/R)·sinφ ] / [ 1 − (m/(m+M))·cos²φ ]。
    // RK4（dt=0.0005 s）积弧面段；离口后抛体用解析解（飞行时长 T=2·v_y/g，
    // 落回点恰好在弧口）；最高点定格 0.4 s、末段 0.9 s。
    // 质点模型：球心在半径 R 的弧上；渲染时球心沿同一 φ 向圆心偏置球半径
    // rb=0.12 m（水平段渲染 y=rb），使球面贴合轨道，锚点数值不受影响。
    static let grooveDt = 0.0005
    static let grooveBallR = 0.12
    static let grooveX0 = -2.2

    struct GrooveSample {
        var t: Double
        var bx: Double; var by: Double   // 球心（质点模型，水平段 y=0）
        var vx: Double; var vy: Double
        var s: Double                    // 弧底 B 的地面坐标（滑块位置）
        var V: Double                    // 滑块速度
        var phi: Double                  // 在弧上时为角 φ（弧度），否则 −1
        var phase: Int                   // 0 接近 / 1 弧面 / 2 最高点定格 / 3 空中 / 4 分离后
    }

    struct GrooveTimeline {
        var samples: [GrooveSample]
        var duration: Double
        var hasExit: Bool
        var stageStarts: [Double]        // 8 个边界（秒）：7 阶段 + 终点
        var v1: Double                   // 共速 m·v₀/(m+M)
        var hMax: Double
        var vyExit: Double               // 离口竖直速度（无离口时为 0）
        var apexY: Double                // 空中最高点高度（无离口时为 0）
        var vxFinal: Double; var vFinal: Double
        var tContact: Double; var tTurn: Double?
        var tExit: Double?; var tApex: Double?; var tReentry: Double?; var tSep: Double

        /// 线性插值取任意时刻的状态（progress 驱动渲染与读数）。
        func state(at time: Double) -> GrooveSample {
            guard !samples.isEmpty else {
                return GrooveSample(t: 0, bx: True3D.grooveX0, by: 0, vx: 0, vy: 0,
                                    s: 0, V: 0, phi: -1, phase: 0)
            }
            let t = min(max(time, 0), duration)
            var lo = 0, hi = samples.count - 1
            while lo < hi {
                let mid = (lo + hi + 1) / 2
                if samples[mid].t <= t { lo = mid } else { hi = mid - 1 }
            }
            let a = samples[lo]
            guard lo + 1 < samples.count else { return a }
            let b = samples[lo + 1]
            let span = b.t - a.t
            guard span > 1e-12 else { return a }
            let f = (t - a.t) / span
            func lerp(_ x: Double, _ y: Double) -> Double { x + (y - x) * f }
            return GrooveSample(
                t: t, bx: lerp(a.bx, b.bx), by: lerp(a.by, b.by),
                vx: lerp(a.vx, b.vx), vy: lerp(a.vy, b.vy),
                s: lerp(a.s, b.s), V: lerp(a.V, b.V),
                phi: (a.phi >= 0 && b.phi >= 0) ? lerp(a.phi, b.phi) : a.phi,
                phase: a.phase)
        }

        /// 当前阶段下标 0...6（阶段名见 JSON data.phases）。
        func stageIndex(at time: Double) -> Int {
            let t = min(max(time, 0), duration)
            for i in 0..<7 where t < stageStarts[i + 1] { return i }
            return 6
        }
    }

    private static var grooveCacheKey = ""
    private static var grooveCache: GrooveTimeline?

    /// 弧面约束角加速度（与 groove-verify.py 的 phiddot 逐行对应）。
    static func groovePhiDotDot(phi: Double, phidot: Double, m: Double, M: Double,
                                R: Double) -> Double {
        let mu = m / (m + M)
        let num = -mu * sin(phi) * cos(phi) * phidot * phidot - (g / R) * sin(phi)
        let den = 1 - mu * cos(phi) * cos(phi)
        return num / den
    }

    /// 动量守恒给出的滑块速度。
    static func grooveV(phi: Double, phidot: Double, v0: Double, m: Double, M: Double,
                        R: Double) -> Double {
        (m * v0 - m * R * cos(phi) * phidot) / (m + M)
    }

    /// 全过程时间线（参数变化时重算；同一参数缓存一次）。
    static func grooveTimeline(v0: Double, m: Double, M: Double, Rg: Double) -> GrooveTimeline {
        let key = "\(v0)/\(m)/\(M)/\(Rg)"
        if key == grooveCacheKey, let cached = grooveCache { return cached }
        let R = Rg
        let dt = grooveDt
        let ro = grooveReadouts(v0: v0, m: m, M: M, Rg: Rg)
        var samples: [GrooveSample] = []
        var t = 0.0
        // ---- 阶段 A：水平接近 ----
        var bx = grooveX0, by = 0.0
        var S = 0.0
        while bx < S {
            samples.append(GrooveSample(t: t, bx: bx, by: by, vx: v0, vy: 0, s: S, V: 0,
                                        phi: -1, phase: 0))
            bx += v0 * dt
            t += dt
        }
        let tContact = t
        // ---- 阶段 B/C：弧面 + 抛体 ----
        var phi = 0.0, phidot = v0 / R
        var exited = false
        var tTurn: Double? = nil
        var tExit: Double? = nil, tApex: Double? = nil, tReentry: Double? = nil
        var vyExit = 0.0, apexY = 0.0
        var vxFinal = 0.0, vFinal = 0.0, tSep = 0.0
        outer: while true {
            func deriv(_ ph: Double, _ pd: Double) -> (Double, Double, Double) {
                (pd, groovePhiDotDot(phi: ph, phidot: pd, m: m, M: M, R: R),
                 grooveV(phi: ph, phidot: pd, v0: v0, m: m, M: M, R: R))
            }
            let k1 = deriv(phi, phidot)
            let k2 = deriv(phi + 0.5 * dt * k1.0, phidot + 0.5 * dt * k1.1)
            let k3 = deriv(phi + 0.5 * dt * k2.0, phidot + 0.5 * dt * k2.1)
            let k4 = deriv(phi + dt * k3.0, phidot + dt * k3.1)
            let phiN = phi + dt / 6 * (k1.0 + 2 * k2.0 + 2 * k3.0 + k4.0)
            let phidotN = phidot + dt / 6 * (k1.1 + 2 * k2.1 + 2 * k3.1 + k4.1)
            let sN = S + dt / 6 * (k1.2 + 2 * k2.2 + 2 * k3.2 + k4.2)
            let prevPhidot = phidot
            phi = phiN; phidot = phidotN; S = sN
            t += dt
            // 事件边界处先钳制 φ 再算 V（离口时 V 精确等于共速值）。
            if phi >= Double.pi / 2 && phidot > 0 { phi = Double.pi / 2 }
            if phi <= 0 && phidot < 0 { phi = 0 }
            let V = grooveV(phi: phi, phidot: phidot, v0: v0, m: m, M: M, R: R)
            bx = S + R * sin(phi)
            by = R * (1 - cos(phi))
            let vx = V + R * cos(phi) * phidot
            let vy = R * sin(phi) * phidot
            samples.append(GrooveSample(t: t, bx: bx, by: by, vx: vx, vy: vy, s: S, V: V,
                                        phi: phi, phase: 1))
            // 转向（最高点，不离口）：定格 0.4 s 后继续下滑
            if !exited && prevPhidot > 0 && phidot <= 0 {
                tTurn = t
                let dwellSteps = Int(0.4 / dt)
                for _ in 0..<dwellSteps {
                    t += dt
                    samples.append(GrooveSample(t: t, bx: bx, by: by, vx: vx, vy: vy, s: S,
                                                V: V, phi: phi, phase: 2))
                }
            }
            // 离口：抛体解析解
            if phi >= Double.pi / 2 && phidot > 0 {
                tExit = t
                vyExit = R * phidot
                exited = true
                let vxF = V, vyF = vyExit
                let bxExit = bx, sExit = S
                let tauEnd = 2 * vyF / g
                var tau = 0.0
                while true {
                    tau = min(tau + dt, tauEnd)
                    t += dt
                    let vyNow = vyF - g * tau
                    bx = bxExit + vxF * tau
                    by = R + vyF * tau - 0.5 * g * tau * tau
                    S = sExit + V * tau
                    if tApex == nil && vyNow <= 0 {
                        tApex = t
                        apexY = by
                    }
                    samples.append(GrooveSample(t: t, bx: bx, by: by, vx: vxF, vy: vyNow,
                                                s: S, V: V, phi: -1, phase: 3))
                    if tau >= tauEnd { break }
                }
                tReentry = t
                phi = Double.pi / 2
                phidot = -vyF / R
                continue
            }
            // 回到底部：分离
            if exited || tTurn != nil {
                if phi <= 0 && phidot < 0 {
                    vxFinal = V + R * phidot
                    vFinal = V
                    tSep = t
                    break outer
                }
            }
        }
        // ---- 阶段 D：分离后各自匀速 0.9 s ----
        let tEnd = tSep + 0.9
        while t < tEnd {
            bx += vxFinal * dt
            S += vFinal * dt
            t += dt
            samples.append(GrooveSample(t: t, bx: bx, by: 0, vx: vxFinal, vy: 0, s: S,
                                        V: vFinal, phi: -1, phase: 4))
        }
        let duration = t
        let stageStarts: [Double]
        if exited {
            stageStarts = [0, tContact, tExit ?? 0, (tExit ?? 0) + 0.12, tApex ?? 0,
                           tReentry ?? 0, tSep, duration]
        } else {
            let turn = tTurn ?? tContact
            stageStarts = [0, tContact, turn, turn + 0.4, turn + 0.4, turn + 0.4, tSep, duration]
        }
        let timeline = GrooveTimeline(
            samples: samples, duration: duration, hasExit: exited,
            stageStarts: stageStarts, v1: ro.V1, hMax: ro.hMax, vyExit: vyExit, apexY: apexY,
            vxFinal: vxFinal, vFinal: vFinal, tContact: tContact, tTurn: tTurn,
            tExit: tExit, tApex: tApex, tReentry: tReentry, tSep: tSep)
        grooveCacheKey = key
        grooveCache = timeline
        return timeline
    }

    /// 渲染用球心（球面贴合轨道的偏置；phi<0 时为水平段，y=球半径）。
    static func grooveRenderBall(_ sample: GrooveSample, R: Double) -> (x: Double, y: Double) {
        if sample.phi >= 0 {
            let r = R - grooveBallR
            return (sample.s + r * sin(sample.phi), R - r * cos(sample.phi))
        }
        return (sample.bx, grooveBallR)
    }

    /// 有丝分裂：时期 →（染色体数，染色单体数，DNA 含量）
    static func mitosisReadouts(phase: Int) -> (chromosomes: Int, chromatids: Int, dna: String) {
        switch phase {
        case 0: return (46, 92, "2C→4C")
        case 1: return (46, 92, "4C")
        case 2: return (46, 92, "4C")
        case 3: return (92, 0, "4C")
        default: return (46, 46, "2C（每子细胞）")
        }
    }
    // MARK: - v9.6 Lane 2 Batch 5/6/7 纯函数（与 Android True3DMath 同口径）
    /// 晶格信息：晶胞边长 / 配位数 / 晶胞内容 / 密度（公开晶体结构表核对：
    /// NaCl 563、KCl 629、MgO 421、CaO 481、CsCl 412、金刚石 357、石墨层间距 335 pm）
    static func latticeInfo(shape: String) -> (a: String, coord: Int, cell: String, rho: String) {
        switch shape {
        case "nacl": return ("563 pm", 6, "Na⁺ 4、Cl⁻ 4", "2.16 g/cm³")
        case "kcl": return ("629 pm", 6, "K⁺ 4、Cl⁻ 4", "1.98 g/cm³")
        case "cao": return ("481 pm", 6, "Ca²⁺ 4、O²⁻ 4", "3.34 g/cm³")
        case "mgo": return ("421 pm", 6, "Mg²⁺ 4、O²⁻ 4", "3.58 g/cm³")
        case "fe2o3": return ("a=503 pm、c=1375 pm", 6, "Fe³⁺:O²⁻ = 2:3", "5.26 g/cm³")
        case "caco3": return ("方解石", 6, "Ca²⁺:CO₃²⁻ = 1:1", "2.71 g/cm³")
        case "graphite": return ("层间距 335 pm", 3, "层内 C—C 142 pm", "2.26 g/cm³")
        case "crystal": return ("CsCl 412 pm / 金刚石 357 pm", 8, "CsCl 配位 8；金刚石配位 4", "3.99 / 3.51 g/cm³")
        default: return ("—", 6, "—", "—")
        }
    }
    /// 电解水：示意通电量 ∝ 电流 × 进程；H₂:O₂ 体积比恒为 2:1
    static func electrolysisGas(progress: Double, current: Double) -> (h2: Double, o2: Double) {
        let total = current * progress
        return (2 * total / 3, total / 3)
    }
    static func normalPDF(x: Double, mu: Double, sigma: Double) -> Double {
        guard sigma > 0 else { return 0 }
        let z = (x - mu) / sigma
        return exp(-z * z / 2) / (sigma * sqrt(2 * Double.pi))
    }
    static func factorial(_ n: Int) -> Double { n <= 1 ? 1 : (2...n).map(Double.init).reduce(1, *) }
    static func binomialPMF(n: Int, k: Int, p: Double) -> Double {
        guard n >= 0, k >= 0, k <= n, p >= 0, p <= 1 else { return 0 }
        return factorial(n) / (factorial(k) * factorial(n - k)) * pow(p, Double(k)) * pow(1 - p, Double(n - k))
    }
    static func geoSum(a1: Double, q: Double, n: Int) -> Double {
        if n <= 0 { return 0 }
        if abs(q - 1) < 1e-9 { return a1 * Double(n) }
        return a1 * (1 - pow(q, Double(n))) / (1 - q)
    }
    static func arithSum(a1: Double, d: Double, n: Int) -> Double {
        Double(n) * (2 * a1 + Double(n - 1) * d) / 2
    }
    /// 减数分裂各时期染色体数（人体 2n=46；phase 与 bio-meiosis 的 phases 对应）
    static func meiosisCounts(phase: Int) -> (chrom: Int, chromatids: Int) {
        switch phase {
        case 0: return (46, 92)   // 间期（复制后）
        case 1: return (46, 92)   // 减一前期：联会
        case 2: return (46, 92)   // 减一后期：同源染色体分离
        case 3: return (23, 46)   // 减一末期：2 个次级精母细胞（每个）
        case 4: return (23, 46)   // 减二中期
        case 5: return (46, 0)    // 减二后期：着丝粒分裂（每个次级精母细胞内计数）
        default: return (23, 0)   // 末期：4 个精细胞，各 n=23
        }
    }
    /// 血型棋盘格：父本/母本基因型代号 → 子代基因型与表现型比例
    static func bloodTypeCross(father: Int, mother: Int) -> String {
        let genes = [["IA", "IA"], ["IA", "i"], ["IB", "IB"], ["IB", "i"], ["i", "i"]]
        guard father >= 0, father < genes.count, mother >= 0, mother < genes.count else { return "—" }
        var counts: [String: Int] = [:]
        for g1 in genes[father] {
            for g2 in genes[mother] {
                let pair = [g1, g2].sorted().joined(separator: "")
                counts[pair, default: 0] += 1
            }
        }
        func pheno(_ g: String) -> String {
            if g.contains("IA") && g.contains("IB") { return "AB" }
            if g.contains("IA") { return "A" }
            if g.contains("IB") { return "B" }
            return "O"
        }
        var ph: [String: Int] = [:]
        for (g, c) in counts { ph[pheno(g), default: 0] += c }
        let parts = ph.sorted(by: { $0.key < $1.key }).map { "\($0.key)型 \($0.value)/4" }
        return parts.joined(separator: "、")
    }
}


// MARK: - 场景搭建小工具

// B0 引擎点亮（ENGINE-UPGRADE §4.2 P0）：材质工厂统一切 .physicallyBased，
// 此前默认 .blinn 下 roughness/metalness 是死代码（审计 §1.1）。半透明件按玻璃/液体
// 处理：低粗糙度 + 菲涅尔边缘高光 + 双面 + 不写深度（避免玻璃套液体排序穿插，§7）。
// 颜色/参数口径不变，只改"怎么画"。
private func mat(_ color: UIColor, roughness: CGFloat = 0.4, metalness: CGFloat = 0.1,
                 alpha: CGFloat = 1) -> SCNMaterial {
    let m = SCNMaterial()
    m.lightingModel = .physicallyBased
    m.diffuse.contents = color
    m.roughness.contents = alpha < 1 ? min(roughness, 0.12) : roughness
    m.metalness.contents = alpha < 1 ? 0 : metalness
    m.transparency = alpha
    if alpha < 1 {
        m.isDoubleSided = true
        m.writesToDepthBuffer = false
        m.fresnelExponent = 2.0
        m.blendMode = .alpha
    }
    return m
}

/// B0 程序化 IBL 环境图（equirect 512×256）：深蓝舞台渐变 + 主光窗亮面 + 青色侧光带。
/// 金属/玻璃靠它出环境反射层次；零打包资源、离线可用（审计 §4.2-2、§8）。
private func b0EnvironmentImage() -> UIImage {
    let size = CGSize(width: 512, height: 256)
    let renderer = UIGraphicsImageRenderer(size: size)
    return renderer.image { ctx in
        let cg = ctx.cgContext
        let space = CGColorSpaceCreateDeviceRGB()
        let colors = [UIColor(red: 0.03, green: 0.06, blue: 0.10, alpha: 1).cgColor,
                      UIColor(red: 0.10, green: 0.20, blue: 0.30, alpha: 1).cgColor,
                      UIColor(red: 0.05, green: 0.09, blue: 0.13, alpha: 1).cgColor] as CFArray
        if let grad = CGGradient(colorsSpace: space, colors: colors, locations: [0, 0.45, 1]) {
            cg.drawLinearGradient(grad, start: CGPoint(x: 0, y: size.height),
                                  end: CGPoint(x: 0, y: 0), options: [])
        }
        // 主光窗（与主光方向同侧的亮面，金属高光来源）
        cg.setFillColor(UIColor(white: 1, alpha: 0.95).cgColor)
        cg.fillEllipse(in: CGRect(x: 300, y: 28, width: 130, height: 74))
        cg.setFillColor(UIColor(white: 1, alpha: 0.35).cgColor)
        cg.fillEllipse(in: CGRect(x: 282, y: 16, width: 166, height: 98))
        // 青色轮廓光带（与 rim 光同侧）
        cg.setFillColor(UIColor(red: 0.35, green: 0.75, blue: 0.85, alpha: 0.55).cgColor)
        cg.fill(CGRect(x: 36, y: 60, width: 26, height: 120))
        // 地面微反光带
        cg.setFillColor(UIColor(red: 0.16, green: 0.26, blue: 0.34, alpha: 0.6).cgColor)
        cg.fill(CGRect(x: 0, y: 218, width: size.width, height: 38))
    }
}

private func sphereNode(r: CGFloat, color: UIColor, alpha: CGFloat = 1) -> SCNNode {
    let geo = SCNSphere(radius: r)
    geo.segmentCount = 48 // B0：INVENTORY §1.2 球 48 段（此前系统默认）
    let n = SCNNode(geometry: geo)
    n.geometry?.firstMaterial = mat(color, alpha: alpha)
    return n
}

private func cylinderNode(r: CGFloat, h: CGFloat, color: UIColor, alpha: CGFloat = 1) -> SCNNode {
    let geo = SCNCylinder(radius: r, height: h)
    geo.radialSegmentCount = 48 // B0：圆柱 48 段
    geo.heightSegmentCount = 1
    let n = SCNNode(geometry: geo)
    n.geometry?.firstMaterial = mat(color, roughness: 0.35, alpha: alpha)
    return n
}

private func boxNode(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat, color: UIColor,
                     alpha: CGFloat = 1) -> SCNNode {
    // B0 盒倒角：最小边 4%（上限 0.03），硬边出高光过渡，去廉价感（审计 §1.1）
    let chamfer = min(min(x, y), z) * 0.04
    let geo = SCNBox(width: x, height: y, length: z, chamferRadius: min(chamfer, 0.03))
    geo.chamferSegmentCount = 2
    let n = SCNNode(geometry: geo)
    n.geometry?.firstMaterial = mat(color, alpha: alpha)
    return n
}

/// 把 +Y 轴旋转到 dir 方向的四元数（圆柱 / 圆锥的轴线就是 Y 轴）
private func quatFromY(to dir: SCNVector3) -> SCNQuaternion {
    let len = sqrt(dir.x * dir.x + dir.y * dir.y + dir.z * dir.z)
    guard len > 1e-9 else { return SCNQuaternion(0, 0, 0, 1) }
    let d = SCNVector3(dir.x / len, dir.y / len, dir.z / len)
    let dot = d.y // (0,1,0)·d
    if dot > 0.9999 { return SCNQuaternion(0, 0, 0, 1) }
    if dot < -0.9999 { return SCNQuaternion(1, 0, 0, Float.pi) }
    // 旋转轴 = Y × d = (d.z, 0, −d.x)
    let ax = SCNVector3(d.z, 0, -d.x)
    let angle = acos(max(-1, min(1, dot)))
    let s = sin(angle / 2)
    let alen = sqrt(ax.x * ax.x + ax.z * ax.z)
    return SCNQuaternion(ax.x / alen * s, 0, ax.z / alen * s, cos(angle / 2))
}

/// 两点之间的细圆柱（棱 / 纺锤丝 / 轴线）；edge=true 时记为“立体棱”，供虚实切换
private func rodNode(from a: SCNVector3, to b: SCNVector3, r: CGFloat,
                     color: UIColor, alpha: CGFloat = 1, edge: Bool = false) -> SCNNode {
    let dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z
    let len = sqrt(dx * dx + dy * dy + dz * dz)
    let n = cylinderNode(r: r, h: CGFloat(len), color: color, alpha: alpha)
    n.position = SCNVector3((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2)
    n.orientation = quatFromY(to: SCNVector3(dx, dy, dz))
    if edge { n.name = "edge" }
    return n
}

/// 折线（轨迹 / 坐标轴）：SCNGeometry .line
private func lineNode(points: [SCNVector3], color: UIColor, name: String? = nil) -> SCNNode {
    guard points.count >= 2 else { return SCNNode() }
    let src = SCNGeometrySource(vertices: points)
    var idx: [UInt32] = []
    for i in 0..<(points.count - 1) { idx += [UInt32(i), UInt32(i + 1)] }
    let el = SCNGeometryElement(indices: idx, primitiveType: .line)
    let geo = SCNGeometry(sources: [src], elements: [el])
    geo.firstMaterial = mat(color, roughness: 0.2)
    geo.firstMaterial?.lightingModel = .constant
    let n = SCNNode(geometry: geo)
    n.name = name
    return n
}

/// 钉在零件上的文字标注（演示空间 CSS2D 标注的 SceneKit 对应物）
private func labelNode(_ text: String, size: CGFloat = 0.16,
                       color: UIColor = .white,
                       kind: True3DLabelKind = .other) -> SCNNode {
    // 标注公式规范化：½/1/2/E_m/U₁/U₂ 等降为上标⁄下标式（SCNText
    // 单行无法上下结构，但不留斜杠分数/裸下划线），与全局口径一致。
    let t = SCNText(string: LatexRenderer.renderMixed(text), extrusionDepth: 0.01)
    t.font = UIFont.boldSystemFont(ofSize: size)
    t.firstMaterial = mat(color, roughness: 0.3)
    t.firstMaterial?.lightingModel = .constant
    let n = SCNNode(geometry: t)
    n.scale = SCNVector3(1, 1, 1)
    n.name = "lbl-" + kind.rawValue
    // 标注重叠/可读性清理：以文字中心为锚点（此前左下角锚点，长标签
    // 向右压住相邻标注）+ 广告牌约束始终面向相机（旋转 360° 不再
    // 看到镜像/侧边文字）。
    let bb = n.boundingBox
    n.pivot = SCNMatrix4MakeTranslation((bb.min.x + bb.max.x) / 2,
                                        (bb.min.y + bb.max.y) / 2, 0)
    let billboard = SCNBillboardConstraint()
    billboard.freeAxes = .all
    n.constraints = [billboard]
    return n
}

/// 矢量箭头：默认 name == "fx"（纯模型时隐藏）；光线/电场线等模型本体传 name: nil。
private func arrowNode(from a: SCNVector3, to b: SCNVector3, color: UIColor,
                       name: String? = "fx") -> SCNNode {
    let g = SCNNode()
    g.name = name
    g.addChildNode(rodNode(from: a, to: b, r: 0.03, color: color))
    let dir = SCNVector3(b.x - a.x, b.y - a.y, b.z - a.z)
    let len = sqrt(dir.x * dir.x + dir.y * dir.y + dir.z * dir.z)
    let cone = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: 0.09, height: 0.28))
    cone.geometry?.firstMaterial = mat(color)
    cone.position = SCNVector3(b.x - dir.x / len * 0.14, b.y - dir.y / len * 0.14,
                               b.z - dir.z / len * 0.14)
    cone.orientation = quatFromY(to: dir)
    g.addChildNode(cone)
    return g
}


// MARK: - BENCHMARK-3D 精细化标杆小工具（共享定义 shared-data/demo-packs/benchmark-3d-spec.json）
// 差学生看懂标准：真实物体 + 发光轨迹 + 矢量箭头带字母 + 实时读数；虚线用分段杆实现（课本虚实线）。
/// 虚线段（隐藏棱/准线/投影线）：沿 a→b 切成短杆，间隔留空。
private func dashedRodNode(from a: SCNVector3, to b: SCNVector3, r: CGFloat = 0.018,
                           color: UIColor, name: String? = "fx") -> SCNNode {
    let g = SCNNode(); g.name = name
    let dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z
    let len = sqrt(dx * dx + dy * dy + dz * dz)
    guard len > 1e-6 else { return g }
    let dash: Float = 0.11, gap: Float = 0.07
    var d: Float = 0
    while d < len {
        let e = min(d + dash, len)
        g.addChildNode(rodNode(from: SCNVector3(a.x + dx * d / len, a.y + dy * d / len, a.z + dz * d / len),
                               to: SCNVector3(a.x + dx * e / len, a.y + dy * e / len, a.z + dz * e / len),
                               r: r, color: color))
        d = e + gap
    }
    return g
}

/// 发光轨迹：粗杆折线（constant 光照不受舞台光影响，看起来在发光）。
private func glowTrailNode(points: [SCNVector3], r: CGFloat = 0.035, color: UIColor) -> SCNNode {
    let g = SCNNode(); g.name = "fx"
    guard points.count >= 2 else { return g }
    for i in 0..<(points.count - 1) {
        let seg = rodNode(from: points[i], to: points[i + 1], r: r, color: color)
        seg.geometry?.firstMaterial?.lightingModel = .constant
        seg.geometry?.firstMaterial?.emission.contents = color
        g.addChildNode(seg)
    }
    return g
}

/// 多边形填充（截面）：以质心为扇心三角化，半透明。
private func polygonFillNode(points: [SCNVector3], color: UIColor, alpha: CGFloat = 0.45) -> SCNNode {
    guard points.count >= 3 else { return SCNNode() }
    var c = SCNVector3(0, 0, 0)
    for pt in points { c.x += pt.x; c.y += pt.y; c.z += pt.z }
    let n = Float(points.count)
    c = SCNVector3(c.x / n, c.y / n, c.z / n)
    var verts: [SCNVector3] = [c] + points
    var idx: [UInt32] = []
    for i in 0..<points.count {
        idx += [0, UInt32(i + 1), UInt32((i + 1) % points.count + 1)]
    }
    let geo = SCNGeometry(sources: [SCNGeometrySource(vertices: verts)],
                          elements: [SCNGeometryElement(indices: idx, primitiveType: .triangles)])
    geo.firstMaterial = mat(color, alpha: alpha)
    geo.firstMaterial?.isDoubleSided = true
    let node = SCNNode(geometry: geo)
    node.name = "fx"
    return node
}

/// 带字母的矢量箭头（v/F/a/mg/T/B…）：箭头 + 末端字母，字母走点位字母开关。
private func vectorLabelNode(from a: SCNVector3, to b: SCNVector3, text: String,
                             color: UIColor) -> SCNNode {
    let g = SCNNode()
    g.addChildNode(arrowNode(from: a, to: b, color: color))
    let l = labelNode(text, size: 0.14, color: color, kind: .letter)
    l.position = SCNVector3(b.x + 0.08, b.y + 0.08, b.z)
    g.addChildNode(l)
    return g
}

// MARK: - 真 3D 显示控制（v9.4 Lane D：照搬演示空间 displaybar）
//
// 演示空间标准：坐标系默认关（需要再开，可输坐标换情况）、点位字母与数值标注
// 各自独立开关、纯模型一键全关（坐标+字母+数值+轨迹/箭头一起关掉，只剩模型本身）。
// 开关状态由详情页持有（@State），经 True3DSceneView / True3DReadoutView 传入，
// 场景在 updateUIView 重建时按 flags 过滤节点；读数面板在数值关闭时只留提示行。
struct True3DDisplayFlags {
    var coords = false   // 坐标系：默认关
    var letters = true   // 点位字母（O/O₁/M/A–H 等）：默认开
    var numbers = true   // 数值标注（R=…/速度读数/标尺数字等）：默认开
    var pure = false     // 纯模型：一键全关
}

/// 标注种类：labelNode 打上 kind 后由 applyDisplayFlags 按开关过滤。
enum True3DLabelKind: String {
    case letter  // 点位字母：O、O₁、M、A–H、x/y/z、v、F、e⁻ 等
    case number  // 数值标注：R=2.50、vₓ=+1.00 m/s、标尺 0–5、进程 50% 等
    case other   // 结构标注：装置名、试剂名、时期名、"初始位置" 等（纯模型时才隐藏）
}

struct True3DDisplayBar: View {
    @Binding var flags: True3DDisplayFlags
    /// v9.4 视角纠正：点"重置视角"恢复默认斜视角（见 True3DSceneView.defaultCamera）。
    var onResetCamera: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("显示控制（全模型通用）").font(.subheadline.bold())
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ToggleButton(title: "坐标系：\(flags.coords ? "开" : "关")",
                                 on: flags.coords) { flags.coords.toggle() }
                    ToggleButton(title: "点位字母：\(flags.letters ? "开" : "关")",
                                 on: flags.letters) { flags.letters.toggle() }
                    ToggleButton(title: "数值标注：\(flags.numbers ? "开" : "关")",
                                 on: flags.numbers) { flags.numbers.toggle() }
                    ToggleButton(title: flags.pure ? "纯模型：开（点此恢复）" : "纯模型：一键全关",
                                 on: flags.pure) { flags.pure.toggle() }
                    if let onResetCamera {
                        Button("重置视角", action: onResetCamera)
                            .frame(minHeight: 44)
                            .buttonStyle(.bordered)
                    }
                }
            }
            Text("坐标系默认关——需要时再开，避免和虚实线、电场线、磁感线混在一起；开着时可在下方输入坐标换一种情况。字母与数值可各自关闭；「纯模型」把坐标、字母、数值、轨迹与箭头一起关掉，只剩模型本身。")
                .font(.caption).foregroundStyle(.secondary)
            Text("视角：默认 3D 斜视角（带透视纵深），单指旋转、双指缩放、双指拖动平移，可 360° 自由看全过程——不是固定俯视。")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private struct ToggleButton: View {
        var title: String
        var on: Bool
        var action: () -> Void
        var body: some View {
            Button(title, action: action)
                .frame(minHeight: 44)
                .buttonStyle(.bordered)
                .tint(on ? .blue : .secondary)
        }
    }
}

// MARK: - SceneKit 视图

/// v11 渲染质量分档（治全屏发热闪退）：旧默认 120fps + MSAA 4x + 2048 阴影
/// 16 采样 + HDR 全开，ProMotion 全屏长时间渲染必然热降频甚至被系统杀。
/// 现默认档 60fps + MSAA 2x + 1024 阴影 8 采样；热状态 serious/critical、
/// 低电量模式、内存警告时自动降档（帧率/MSAA/阴影/HDR/粒子出生率），
/// 状态恢复后自动升回。视觉差异主要在边缘锯齿与阴影柔和度，可接受。
enum True3DRenderQuality {
    case high    // nominal/fair 且非低电量
    case medium  // 低电量，或 fair 且低电量
    case low     // thermal serious
    case minimal // thermal critical 或收到内存警告

    var fps: Int {
        switch self { case .high: return 60; case .medium, .low: return 30; case .minimal: return 20 }
    }
    var antialiasing: SCNAntialiasingMode {
        switch self { case .high: return .multisampling2X; default: return .none }
    }
    var shadowMapSize: CGFloat {
        switch self { case .high, .medium: return 1024; case .low: return 512; case .minimal: return 512 }
    }
    var shadowSampleCount: Int {
        switch self { case .high: return 8; case .medium: return 4; case .low: return 2; case .minimal: return 1 }
    }
    var castsShadow: Bool { self != .minimal }
    var wantsHDR: Bool { self == .high }
    /// 粒子出生率缩放（相对场景构建时的原始 birthRate）
    var particleScale: CGFloat {
        switch self { case .high: return 1; case .medium: return 0.6; case .low: return 0.35; case .minimal: return 0.15 }
    }

    static func current(memoryDegraded: Bool) -> True3DRenderQuality {
        if memoryDegraded { return .minimal }
        switch ProcessInfo.processInfo.thermalState {
        case .critical: return .minimal
        case .serious: return .low
        case .fair, .nominal:
            return ProcessInfo.processInfo.isLowPowerModeEnabled ? .medium : .high
        @unknown default:
            return ProcessInfo.processInfo.isLowPowerModeEnabled ? .medium : .high
        }
    }
}

struct True3DSceneView: UIViewRepresentable {
    var model: DemoModel
    @Binding var params: [String: Double]
    var progress: Double
    var playing: Bool
    /// v9.4 Lane D 显示控制（坐标系/字母/数值/纯模型），由详情页持有。
    var flags: True3DDisplayFlags = True3DDisplayFlags()
    /// v9.4 视角纠正：详情页"重置视角"按钮每点一次 +1，updateUIView 恢复默认机位。
    var resetNonce: Int = 0

    /// 默认机位（2026-12-11 用户纠正"上帝视角"后定）：
    /// 正常的 3D 斜视角（带透视、有纵深），不是固定俯视；"上帝视角"只指"能完整
    /// 看到全运动过程、不被遮挡"。方位角 30–45°、俯仰角 20–35°，与 Android
    /// True3DRenderer（azimuth 0.6 rad ≈ 34°、elevation 0.44 rad ≈ 25°）同口径。
    /// 默认机位方位角 36.9°、俯仰角 25.0°；圆槽 35.4° / 25.0°（平台更宽，拉远）。
    static func defaultCamera(for scene: String) -> (position: SCNVector3, target: SCNVector3) {
        if scene == "groove3d" {
            return (SCNVector3(6.2, 5.9, 8.6), SCNVector3(0.1, 1.0, 0))
        }
        if ["chembench3d", "biobench3d", "physbench3d", "mathbench3d", "mol-explorer3d"].contains(scene) {
            // bench 共享定义装置横向展开，机位拉远保证整套装置入画（B0 外壳同口径）
            return (SCNVector3(6.6, 5.6, 8.8), SCNVector3(0, 1.55, 0))
        }
        return (SCNVector3(5.4, 4.9, 7.2), SCNVector3(0, 0.7, 0))
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.allowsCameraControl = true
        view.autoenablesDefaultLighting = false
        // v11：默认 60fps + MSAA 2x（旧 120fps+4x 是发热闪退主因），
        // 具体档位由 Coordinator.applyQuality 按热状态/低电量动态调整。
        view.antialiasingMode = .multisampling2X
        view.preferredFramesPerSecond = 60
        view.rendersContinuously = true
        view.backgroundColor = UIColor(red: 0.06, green: 0.11, blue: 0.14, alpha: 1) // 演示空间舞台色 #101c24
        view.scene = SCNScene()
        view.delegate = context.coordinator
        // B0 程序化 IBL：PBR 金属/玻璃的环境反射来源（审计 §4.2-2）
        view.scene?.lightingEnvironment.contents = b0EnvironmentImage()
        view.scene?.lightingEnvironment.intensity = 0.6
        // 相机约束：俯仰角钳制防翻转（距离约束挂相机节点，见下）
        view.defaultCameraController.minimumVerticalAngle = -85
        view.defaultCameraController.maximumVerticalAngle = 85
        view.defaultCameraController.inertiaEnabled = true
        // 灯光：主光（投阴影）+ 环境光（B0 降至 170，暗部交 IBL）+ 青色轮廓光
        let key = SCNLight(); key.type = .directional; key.intensity = 900
        key.castsShadow = true
        key.shadowMode = .deferred
        key.shadowRadius = 4
        key.shadowSampleCount = 8
        key.shadowMapSize = CGSize(width: 1024, height: 1024)
        key.shadowColor = UIColor(white: 0, alpha: 0.45)
        key.shadowBias = 0.5
        key.orthographicScale = 7
        key.zNear = 1; key.zFar = 30
        let keyNode = SCNNode(); keyNode.light = key
        keyNode.position = SCNVector3(6, 9, 5); keyNode.look(at: SCNVector3Zero)
        view.scene?.rootNode.addChildNode(keyNode)
        let amb = SCNLight(); amb.type = .ambient; amb.intensity = 170
        let ambNode = SCNNode(); ambNode.light = amb
        view.scene?.rootNode.addChildNode(ambNode)
        let rim = SCNLight(); rim.type = .directional; rim.intensity = 350
        rim.color = UIColor(red: 0.5, green: 0.83, blue: 0.87, alpha: 1)
        let rimNode = SCNNode(); rimNode.light = rim
        rimNode.position = SCNVector3(-7, 4, -6); rimNode.look(at: SCNVector3Zero)
        view.scene?.rootNode.addChildNode(rimNode)
        // 相机（默认 3D 斜视角；SceneKit allowsCameraControl 提供 360° 旋转 +
        // 双指缩放 + 双指拖动平移，用户可从任意角度看全过程）
        let cam = SCNNode(); cam.camera = SCNCamera()
        cam.camera?.fieldOfView = 42
        cam.camera?.wantsHDR = true // 高档开（发光轨迹不过曝）；降档时关，见 applyQuality
        cam.camera?.zNear = 0.1; cam.camera?.zFar = 100
        let defCam = Self.defaultCamera(for: model.data.scene ?? "")
        cam.position = defCam.position
        cam.look(at: defCam.target)
        view.scene?.rootNode.addChildNode(cam)
        view.pointOfView = cam
        context.coordinator.cameraNode = cam
        // B0 相机距离约束：防拖进模型内部/拉到极远（审计 §1.3）；目标锚点随场景切换更新
        let anchor = SCNNode(); anchor.position = defCam.target
        view.scene?.rootNode.addChildNode(anchor)
        let distConstraint = SCNDistanceConstraint(target: anchor)
        distConstraint.minimumDistance = 3.5
        distConstraint.maximumDistance = 26
        cam.constraints = [distConstraint]
        context.coordinator.cameraAnchor = anchor
        context.coordinator.keyLight = key
        context.coordinator.attach(to: view)
        return view
    }

    /// v11：视图消失即暂停渲染并释放场景（旧版只靠 SwiftUI 卸载，
    /// 全屏退出/切 Tab 后 SceneKit 资源与持续渲染可能残留继续发热）。
    static func dismantleUIView(_ view: SCNView, coordinator: Coordinator) {
        coordinator.detach()
        view.isPlaying = false
        view.rendersContinuously = false
        view.delegate = nil
        view.scene = nil
    }

    func updateUIView(_ view: SCNView, context: Context) {
        guard let scene = view.scene else { return }
        // v11：输入签名未变时跳过整场景重建。旧版父视图任何 @State 变化
        // （面板展开、读数刷新等）都会把整个场景拆了重搭，CPU/GPU 双烧；
        // 播放时 progress 每 0.05s 变一次是必要重建，其余一律跳过。
        let signature = buildSignature()
        if context.coordinator.lastBuildSignature == signature {
            context.coordinator.applyQuality()
            return
        }
        context.coordinator.lastBuildSignature = signature
        context.coordinator.content?.removeFromParentNode()
        context.coordinator.edgeNodes = []
        let (content, center) = buildContent()
        b0InstallShadowCatcher(content) // B0 承影地面 + 投影体注册（须在 overlay 前算包围盒）
        content.addChildNode(buildProgressOverlay())
        applyDisplayFlags(content, flags: flags)
        context.coordinator.content = content
        context.coordinator.solidCenter = center
        scene.rootNode.addChildNode(content)
        declutterLabels(content)
        // 场景切换时恢复该场景的默认机位（只在切入时调一次，不干扰用户手动旋转）；
        // "重置视角"按钮（resetNonce 变化）同样恢复默认机位。
        let sceneKey = model.id + (model.data.scene ?? "")
        if context.coordinator.sceneKey != sceneKey {
            context.coordinator.sceneKey = sceneKey
            let defCam = Self.defaultCamera(for: model.data.scene ?? "")
            context.coordinator.cameraNode?.position = defCam.position
            context.coordinator.cameraNode?.look(at: defCam.target)
            context.coordinator.cameraAnchor?.position = defCam.target
        }
        if context.coordinator.lastResetNonce != resetNonce {
            context.coordinator.lastResetNonce = resetNonce
            let defCam = Self.defaultCamera(for: model.data.scene ?? "")
            context.coordinator.cameraNode?.position = defCam.position
            context.coordinator.cameraNode?.look(at: defCam.target)
        }
        // 注册立体棱（name == "edge"）：Coordinator 每帧按相机位置切换虚实
        content.enumerateChildNodes { node, _ in
            if node.name == "edge" {
                context.coordinator.edgeNodes.append((node: node, mid: node.position))
            }
        }
        // 新内容入场后按当前档位缩放粒子出生率等（降档状态跨重建保持）
        context.coordinator.applyQuality()
    }

    private func buildSignature() -> String {
        let paramPart = params.keys.sorted()
            .map { "\($0)=\(params[$0] ?? 0)" }.joined(separator: ",")
        return [model.id, model.data.scene ?? "", paramPart,
                String(progress), String(playing),
                String(flags.coords), String(flags.letters),
                String(flags.numbers), String(flags.pure),
                String(resetNonce)].joined(separator: "|")
    }

    private func p(_ k: String, _ def: Double) -> Double { params[k] ?? def }

    /// 按显示开关过滤节点：name 以 "lbl-"/"coords"/"fx" 标记的节点（或其子孙）
    /// 按开关隐藏；未标记的模型本体（立体、球、反应器、滑块、棱 "edge"）永远保留。
    /// 纯模型时坐标、字母、数值、轨迹与箭头全部隐藏，只剩模型本身。
    private func applyDisplayFlags(_ root: SCNNode, flags: True3DDisplayFlags) {
        root.enumerateChildNodes { node, _ in
            guard let name = node.name else { return }
            if flags.pure {
                if name.hasPrefix("lbl-") || name == "coords" || name == "fx" {
                    node.isHidden = true
                }
                return
            }
            switch name {
            case "coords": node.isHidden = !flags.coords
            case "lbl-letter": node.isHidden = !flags.letters
            case "lbl-number": node.isHidden = !flags.numbers
            default: break
            }
        }
    }

    /// 标注重叠清理（力所能及）：同文案近距离重复标注隐藏其一；
    /// 不同标注锚点过近时低优先级（数值/结构）逐级上移避让，
    /// 仍重叠则隐藏低优先级标注，点位字母永远保留。
    /// 锚点已居中+广告牌（见 labelNode），此处只处理锚点碰撞。
    private func declutterLabels(_ root: SCNNode) {
        var labels: [(node: SCNNode, priority: Int, text: String)] = []
        root.enumerateChildNodes { node, _ in
            guard let name = node.name, name.hasPrefix("lbl-"),
                  !node.isHidden else { return }
            var ancestor = node.parent
            while let a = ancestor {
                if a.isHidden { return }
                ancestor = a.parent
            }
            let priority = name == "lbl-letter" ? 0 : (name == "lbl-number" ? 1 : 2)
            let text = (node.geometry as? SCNText)?.string as? String ?? ""
            labels.append((node, priority, text))
        }
        labels.sort { $0.priority < $1.priority }
        var placed: [(pos: SCNVector3, text: String)] = []
        for label in labels {
            var pos = label.node.worldPosition
            func collides(_ p: SCNVector3) -> Bool {
                placed.contains { other in
                    let dx = p.x - other.pos.x
                    let dy = p.y - other.pos.y
                    let dz = p.z - other.pos.z
                    let sameText = !label.text.isEmpty && label.text == other.text
                    let threshold: Float = sameText ? 0.45 : 0.30
                    return dx * dx + dy * dy + dz * dz < threshold * threshold
                }
            }
            if collides(pos) {
                let duplicate = placed.contains { other in
                    guard !label.text.isEmpty, other.text == label.text
                    else { return false }
                    let dx = pos.x - other.pos.x
                    let dy = pos.y - other.pos.y
                    let dz = pos.z - other.pos.z
                    return dx * dx + dy * dy + dz * dz < 0.45 * 0.45
                }
                if duplicate || label.priority == 0 {
                    if duplicate { label.node.isHidden = true; continue }
                } else {
                    var resolved = false
                    for step in 1...3 {
                        let shifted = SCNVector3(pos.x,
                                                 pos.y + Float(step) * 0.24,
                                                 pos.z)
                        if !collides(shifted) {
                            label.node.position.y += Float(step) * 0.24
                            pos = shifted
                            resolved = true
                            break
                        }
                    }
                    if !resolved {
                        label.node.isHidden = true
                        continue
                    }
                }
            }
            placed.append((pos, label.text))
        }
    }

    /// B0 阴影承影：场景最低点下方放 .shadowOnly 地面（只收影不显形，保留舞台纯色），
    /// 不透明零件投影、半透明玻璃/标签/轨迹不投（审计 §4.2-3、§7 排序分层）。
    private func b0InstallShadowCatcher(_ content: SCNNode) {
        let bb = content.boundingBox
        var groundY: Float = -0.02
        if bb.max.y > bb.min.y { // 包围盒有效时贴场景底部，钳制防个别远点拉偏
            groundY = min(max(bb.min.y - 0.01, -2.6), 0.05)
        }
        let plane = SCNPlane(width: 40, height: 40)
        let gm = SCNMaterial()
        gm.lightingModel = .shadowOnly
        gm.diffuse.contents = UIColor.white
        gm.writesToDepthBuffer = false
        plane.firstMaterial = gm
        let ground = SCNNode(geometry: plane)
        ground.name = "b0-ground"
        ground.eulerAngles.x = -Float.pi / 2
        ground.position = SCNVector3(0, groundY, 0)
        ground.renderingOrder = -10
        ground.castsShadow = false
        content.addChildNode(ground)
        content.enumerateChildNodes { node, _ in
            guard node !== ground, let geo = node.geometry else { return }
            if let name = node.name, name.hasPrefix("lbl-") {
                node.renderingOrder = 20 // 标签永远压在玻璃/轨迹之上
                return
            }
            let alpha = geo.firstMaterial?.transparency ?? 1
            node.castsShadow = alpha >= 0.9
            if alpha < 1 { node.renderingOrder = max(node.renderingOrder, 10) } // 玻璃后画
        }
    }

    private func buildContent() -> (SCNNode, SCNVector3) {
        switch model.data.scene ?? "" {
        case "field3d": return (buildField(), SCNVector3(0, 0.7, 0))
        case "sphere3d": return buildSphere()
        case "reaction3d": return (buildReaction(), SCNVector3(0, 1.5, 0))
        case "mitosis3d": return (buildMitosis(), SCNVector3(0, 0, 0))
        case "groove3d": return (buildGroove(), SCNVector3(0, 0.7, 0))
        // v9.4 Lane D P0 返工：电路 / 磁场 / 透镜与折射 / 自由落体 / 点电荷电场
        case "circuit3d": return (buildCircuit(), SCNVector3(0, 0, 0))
        case "magnet3d": return (buildMagnet(), SCNVector3(0, 0, 0))
        case "lens3d": return (buildLens(), SCNVector3(0, 0, 0))
        case "drop3d": return (buildDrop(), SCNVector3(0, 1.0, 0))
        case "efield3d": return (buildEfield(), SCNVector3(0, 0, 0))
        // v9.5 Lane 2 Batch 3/4：轨道/活塞/波/轨道天体/容器/衰变/单摆/双缝/碰撞/立体几何/分子
        case "track3d": return (buildTrack(), SCNVector3(0, 0.5, 0))
        case "piston3d": return (buildPiston(), SCNVector3(0, 1.0, 0))
        case "wave3d": return (buildWave(), SCNVector3(0, 0.5, 0))
        case "orbit3d": return (buildOrbit(), SCNVector3(0, 0.5, 0))
        case "vessel3d": return (buildVessel(), SCNVector3(0, 0.8, 0))
        case "decay3d": return (buildDecay(), SCNVector3(0, 0.8, 0))
        case "pendulum3d": return (buildPendulum(), SCNVector3(0, 1.2, 0))
        case "doubleslit3d": return (buildDoubleslit(), SCNVector3(0, 0.8, 0))
        case "collision3d": return (buildCollision(), SCNVector3(0, 0.5, 0))
        case "solid3d": return (buildSolid(), SCNVector3(0, 1.0, 0))
        case "mol3d": return (buildMol(), SCNVector3(0, 0, 0))
        // v9.6 Lane 2 Batch 5/6/7：晶格 / 烧杯 / 电解 / 工业流程 / 数学曲线 / 生物
        case "lattice3d": return (buildLattice(), SCNVector3(0, 0.5, 0))
        case "beaker3d": return (buildBeaker(), SCNVector3(0, 1.2, 0))
        case "electro3d": return (buildElectro(), SCNVector3(0, 1.2, 0))
        case "chembench3d", "biobench3d", "physbench3d", "mathbench3d", "mol-explorer3d":
            // 通用 bench 解释器：B1 化学/B6 生物/B3+B45 物理/B7 数学/B8 探索器同走共享定义
            return (buildChemBench(), SCNVector3(0, 1.55, 0))
        case "plant3d": return (buildPlant(), SCNVector3(0, 1.1, 0))
        case "curve3d": return (buildCurve(), SCNVector3(0, 0.5, 0))
        case "bio3d": return (buildBio(), SCNVector3(0, 0.5, 0))
        default: return (SCNNode(), SCNVector3(0, 0.7, 0))
        }
    }


    /// v9.87 进程动态层：审计发现 110/185 个模型的场景构建不引用 progress
    /// （curve51/bio19/mol17/lattice8/piston5/sphere4/efield2/vessel2/decay1/
    /// doubleslit1 全静态，solid 安卓端静态），加上播放驱动此前只对圆槽生效，
    /// Victoria 真机看到"播放无动静、化学静止仪器"。本层按场景类别叠加随
    /// progress 连续变化的现象（播放/拖滑杆都动），标注走 lbl-letter/fx，
    /// 坐标/字母/数值/纯模型开关与 360° 旋转缩放照常生效：
    /// 化学=气泡上升+沉淀层增厚+气体逸出+电子/离子流；数学=动点描迹+截面扫掠；
    /// 生物=粒子沿螺旋/路径流动；物理=分子热运动/试探电荷/光子/衰变核减少等。
    private func buildProgressOverlay() -> SCNNode {
        let g = SCNNode()
        // BENCHMARK-3D：7 标杆的动态已在各自 builder 内真实实现（轨迹/粒子/动点与物体同位），
        // 通用 overlay 的悬空进度点/扫描线对它们是假动态，必须跳过，避免偷工减料观感。
        let benchmarkShapes: Set<String> = ["centripetal", "em-induction", "dna",
                                            "photosynthesis", "conic-section", "cube-section"]
        if benchmarkShapes.contains(model.data.shape ?? "") { return g }
        if ["chembench3d", "biobench3d", "physbench3d", "mathbench3d", "mol-explorer3d"].contains(model.data.scene ?? "") { return g }
        let t = progress
        func frac(_ x: Double) -> Double { x - floor(x) }
        func dot(_ x: Double, _ y: Double, _ z: Double, _ r: CGFloat,
                 _ c: UIColor, alpha: CGFloat = 1) {
            let d = sphereNode(r: r, color: c, alpha: alpha)
            // v9.87 复核发现1：overlay 粒子须标 fx，纯模型开关才能一并隐藏
            d.name = "fx"
            d.position = SCNVector3(Float(x), Float(y), Float(z)); g.addChildNode(d)
        }
        func lbl(_ text: String, _ x: Double, _ y: Double, _ z: Double = 0) {
            let l = labelNode(text, size: 0.13, kind: .letter)
            l.position = SCNVector3(Float(x), Float(y), Float(z)); g.addChildNode(l)
        }
        let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
        let cyan = UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1)
        switch model.data.scene ?? "" {
        case "beaker3d", "reaction3d", "electro3d", "plant3d":
            // 气泡连续上升（位置随进程循环，不再只是数量增减的跳变）
            for i in 0..<10 {
                let a = Double(i) * 2.4
                let y = 0.25 + frac(t * 1.6 + Double(i) / 10) * 1.9
                dot(0.62 * cos(a), y, 0.62 * sin(a), 0.065, .white, alpha: 0.8)
            }
            // 沉淀/产物层随进程增厚 + 液面上方气体逸出
            let sedH = CGFloat(0.04 + t * 0.34)
            let sed = cylinderNode(r: 1.02, h: sedH,
                                   color: UIColor(red: 0.95, green: 0.62, blue: 0.2, alpha: 1), alpha: 0.9)
            sed.name = "fx"  // v9.87 复核发现1：沉淀层同标 fx
            sed.position = SCNVector3(0, sedH / 2 + 0.02, 0); g.addChildNode(sed)
            for i in 0..<6 {
                let a = Double(i) * 1.7
                dot(0.45 * cos(a), 2.55 + frac(t * 1.2 + Double(i) / 6) * 0.95,
                    0.45 * sin(a), 0.07, cyan, alpha: 0.75)
            }
            // 电子/离子流：带电粒子沿水平方向定向移动（身份标注）
            for i in 0..<5 {
                let x = -1.0 + frac(t * 1.4 + Double(i) / 5) * 2.0
                dot(x, 1.15, 0.78, 0.055, cyan)
            }
            lbl(model.data.scene == "electro3d" ? "e⁻/离子定向移动 · 气体↑"
                : "气泡↑ · 沉淀生成 · 气体逸出", -1.55, 3.35)
        case "mol3d", "lattice3d":
            // v10：石墨/金刚石/共价晶格不是离子晶体，不画离子迁移（概念错误）；
            // 只保留电子云示意与层间/键合标注。
            if model.data.scene == "lattice3d" &&
                ["graphite", "diamond", "crystal"].contains(model.data.shape ?? "") {
                for i in 0..<6 {
                    let a = (t * 2 + Double(i) / 6) * 2 * Double.pi
                    dot(1.65 * cos(a), 0.55 * sin(a), 1.65 * sin(a), 0.07, cyan)
                }
                lbl(model.data.shape == "graphite" ? "层间范德华力 · 层内共价键"
                    : "共价键三维网状结构", -1.5, 2.1)
                break
            }
            // 电子绕核运动 + 离子迁移（微观粒子有身份、有轨迹）
            for i in 0..<6 {
                let a = (t * 2 + Double(i) / 6) * 2 * Double.pi
                dot(1.65 * cos(a), 0.55 * sin(a), 1.65 * sin(a), 0.07, cyan)
            }
            for i in 0..<4 {
                let x = -1.5 + frac(t + Double(i) / 4) * 3.0
                dot(x, -1.35, 0.6, 0.08, gold)
            }
            lbl(model.data.scene == "mol3d" ? "e⁻ 绕核运动" : "离子迁移 →", -1.5, 2.1)
        case "curve3d":
            // 动点 P 沿曲线描迹（函数按表达式求值，圆锥曲线按参数方程，其余扫描线）
            let shape = model.data.shape ?? "func"
            let sc = 0.42
            var px = -5 + 10 * t, py = 0.0
            if shape == "func", let expr = model.data.expr {
                py = evalExpr(expr, x: px, params: params) ?? 0
                py = max(-6, min(6, py))
            } else if shape.contains("ellipse") {
                let a = p("a", 3), b = p("b", 2), th = t * 2 * Double.pi
                px = a * cos(th); py = b * sin(th)
                let c = sqrt(max(a * a - b * b, 0))
                g.addChildNode(lineNode(points: [SCNVector3(Float(-c * sc), 0, 0),
                                                 SCNVector3(Float(px * sc), Float(py * sc), 0)],
                                        color: gold, name: "fx"))
                g.addChildNode(lineNode(points: [SCNVector3(Float(c * sc), 0, 0),
                                                 SCNVector3(Float(px * sc), Float(py * sc), 0)],
                                        color: gold, name: "fx"))
            } else if shape.contains("circle") || shape.contains("chord") || shape.contains("tangent") {
                let r = p("r", 2), th = t * 2 * Double.pi
                px = p("a", 0) + r * cos(th); py = p("b", 0) + r * sin(th)
            } else if shape.contains("parabola") {
                let pp = max(p("p", 2), 0.2); let u = -4 + 8 * t
                if shape.contains("left") { px = -u * u / (2 * pp); py = u }
                else if shape.contains("right") { px = u * u / (2 * pp); py = u }
                else if shape.contains("down") { px = u; py = -u * u / (2 * pp) }
                else { px = u; py = u * u / (2 * pp) }
            } else if shape.contains("hyperbola") {
                let a = p("a", 2), b = p("b", 2), u = -1.6 + 3.2 * t
                px = a * cosh(u); py = b * sinh(u)
            } else {
                // 向量/统计等：扫描线 + 动点沿 x 轴推进，读数随进程变
                g.addChildNode(lineNode(points: [SCNVector3(Float(px * sc), -2.6, 0),
                                                 SCNVector3(Float(px * sc), 2.6, 0)],
                                        color: gold, name: "fx"))
                py = 2.2 * sin(t * 2 * Double.pi)
            }
            dot(px * sc, py * sc, 0.12, 0.13, UIColor(red: 1, green: 0.36, blue: 0.36, alpha: 1))
            lbl(String(format: "动点 P(%.1f, %.1f)", px, py), px * sc - 0.4, py * sc + 0.42, 0.12)
        case "solid3d", "sphere3d":
            // 截面平面沿高度扫掠 + 球面动点（截面圆半径随进程变化）
            let y = 0.25 + t * 2.1
            let plane = boxNode(3.4, 0.04, 3.4, color: gold, alpha: 0.35)
            plane.position = SCNVector3(0, Float(y), 0); plane.name = "fx"; g.addChildNode(plane)
            let th = t * 2 * Double.pi
            dot(1.45 * cos(th), y, 1.45 * sin(th), 0.11,
                UIColor(red: 1, green: 0.36, blue: 0.36, alpha: 1))
            lbl("截面扫掠", -1.7, y + 0.3)
        case "bio3d", "mitosis3d":
            // 物质/能量粒子沿螺旋路径流动（DNA/转录/运输/能量流动通用动态）
            for i in 0..<12 {
                let f = frac(t * 1.3 + Double(i) / 12)
                let a = f * 4 * Double.pi
                dot(1.15 * cos(a), -1.2 + f * 3.0, 1.15 * sin(a), 0.075,
                    i % 2 == 0 ? gold : cyan)
            }
            lbl("物质/能量流动 →", -1.55, 2.35)
        case "piston3d":
            // 气体分子热运动（缸内位置随进程循环，撞击活塞示意）
            for i in 0..<12 {
                let a = Double(i) * 2.4
                let y = 0.3 + frac(t * (1.1 + Double(i % 3) * 0.35) + Double(i) / 12) * 1.7
                dot(-1.2 + 0.62 * cos(a + t * 3), y, 0.62 * sin(a + t * 3), 0.07,
                    UIColor(red: 1, green: 0.6, blue: 0.3, alpha: 1))
            }
            lbl("气体分子热运动", -2.5, 3.15)
        case "efield3d", "field3d", "magnet3d", "circuit3d":
            // 试探电荷/电子沿场线定向移动
            for i in 0..<6 {
                let f = frac(t * 1.5 + Double(i) / 6)
                dot(-2.2 + f * 4.4, 0.9 * sin(f * 2 * Double.pi), 0.85, 0.07, cyan)
            }
            lbl(model.data.scene == "circuit3d" ? "e⁻ 定向移动" : "试探电荷 q 运动", -1.55, 2.2, 0.85)
        case "vessel3d":
            for i in 0..<8 {
                let a = Double(i) * 2.4
                dot(0.55 * cos(a), 0.35 + frac(t * 1.4 + Double(i) / 8) * 1.15,
                    0.55 * sin(a), 0.06, cyan, alpha: 0.8)
            }
            lbl("液体/气体粒子运动", -1.55, 2.35)
        case "decay3d":
            // 未衰变核数量随进程减少（半衰期直观化）
            let alive = max(1, Int((1 - t) * 16))
            for i in 0..<alive {
                dot(-1.9 + Double(i % 4) * 0.42, 2.15 + Double(i / 4) * 0.42, 0.7,
                    0.11, UIColor(red: 1, green: 0.5, blue: 0.25, alpha: 1))
            }
            lbl("未衰变核减少", -2.0, 3.15, 0.7)
        case "doubleslit3d", "lens3d", "wave3d":
            // 光子/波前沿传播方向推进
            for i in 0..<7 {
                let f = frac(t * 1.6 + Double(i) / 7)
                dot(-2.4 + f * 4.8, 0.55 * sin(f * 6 * Double.pi), 0.8, 0.065, gold)
            }
            lbl(model.data.scene == "wave3d" ? "波前传播 →" : "光子传播 →", -1.55, 2.15, 0.8)
        case "track3d", "orbit3d", "drop3d", "pendulum3d", "collision3d", "groove3d":
            // 轨迹辉光点沿进程推进（与本体运动同步的进度标记）
            let f = t
            dot(-2.3 + f * 4.6, 2.55, 0.9, 0.09, gold)
            g.addChildNode(lineNode(points: [SCNVector3(-2.3, 2.55, 0.9),
                                             SCNVector3(Float(-2.3 + f * 4.6), 2.55, 0.9)],
                                    color: gold, name: "fx"))
            lbl("进程 \(Int(t * 100))%", -2.3, 2.85, 0.9)
        default:
            break
        }
        return g
    }

    // ---- 复合场：坐标系 + B/E 矢量 + 数值积分轨迹 + 运动粒子 ----
    private func buildField() -> SCNNode {
        let g = SCNNode()
        let x0 = p("x0", 0), y0 = p("y0", 0), theta = p("theta", 90)
        let v5 = p("v", 4), B = p("B", 0.6), E = p("E", 0)
        // 坐标系（成组，name == "coords"，由坐标系开关控制；默认关）
        let coords = SCNNode(); coords.name = "coords"
        coords.addChildNode(lineNode(points: [SCNVector3(-4, 0, 0), SCNVector3(4, 0, 0)],
                                     color: .lightGray))
        coords.addChildNode(lineNode(points: [SCNVector3(0, -4, 0), SCNVector3(0, 4, 0)],
                                     color: .lightGray))
        coords.addChildNode(lineNode(points: [SCNVector3(0, 0, -4), SCNVector3(0, 0, 4)],
                                     color: .lightGray))
        let lx = labelNode("x", kind: .letter); lx.position = SCNVector3(4.2, 0, 0)
        coords.addChildNode(lx)
        let ly = labelNode("y", kind: .letter); ly.position = SCNVector3(0, 4.2, 0)
        coords.addChildNode(ly)
        let lz = labelNode("z · B", kind: .letter); lz.position = SCNVector3(0, 0, 4.2)
        coords.addChildNode(lz)
        g.addChildNode(coords)
        // B 沿 +z（蓝色箭头阵列），E 沿 +x（红色箭头，仅 E≠0）
        for i in -2...2 {
            g.addChildNode(arrowNode(from: SCNVector3(Float(i), -2.5, -1.5),
                                     to: SCNVector3(Float(i), -2.5, 0.5),
                                     color: UIColor(red: 0.41, green: 0.78, blue: 0.84, alpha: 1)))
        }
        if abs(E) > 1 {
            let dir: Float = E > 0 ? 1 : -1
            g.addChildNode(arrowNode(from: SCNVector3(-3 * dir, 2.5, 0),
                                     to: SCNVector3(-1 * dir, 2.5, 0), color: .systemRed))
            let le = labelNode("E", kind: .letter); le.position = SCNVector3(-3.4 * dir, 2.5, 0)
            g.addChildNode(le)
        }
        // 轨迹（实时数值积分；画面半径为示意比例——见读数面板注，复核报告 §3.1 第 4 点）
        let traj = True3D.fieldTrajectory(x0: x0, y0: y0, thetaDeg: theta, v5: v5, B: B, E: E)
        g.addChildNode(lineNode(points: traj.points,
                                color: UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1),
                                name: "fx"))
        // 入射点标记 + 当前位置粒子（进程驱动）
        let start = sphereNode(r: 0.09, color: .white)
        start.position = SCNVector3(Float(x0), Float(y0), 0)
        g.addChildNode(start)
        let ls = labelNode("入射点"); ls.position = SCNVector3(Float(x0) + 0.15, Float(y0) + 0.15, 0)
        g.addChildNode(ls)
        let idx = min(max(Int(progress * Double(max(traj.points.count - 1, 0))), 0),
                      max(traj.points.count - 1, 0))
        if !traj.points.isEmpty {
            let ball = sphereNode(r: 0.14, color: UIColor(red: 1, green: 0.36, blue: 0.36, alpha: 1))
            ball.position = traj.points[idx]
            g.addChildNode(ball)
            // 粒子身份：质子 p⁺（字母标注）+ 速度矢量 v 与洛伦兹力矢量 F（F = qv×B，
            // B 沿 +z 时 F 方向为 v 逆时针转 90°；箭头为 fx，纯模型时隐藏）
            let lp = labelNode("p⁺", kind: .letter)
            lp.position = SCNVector3(traj.points[idx].x + 0.22, traj.points[idx].y + 0.22, 0)
            g.addChildNode(lp)
            let nxt = traj.points[min(idx + 1, traj.points.count - 1)]
            let cur = traj.points[idx]
            var vx = nxt.x - cur.x, vy = nxt.y - cur.y
            let vl = sqrt(vx * vx + vy * vy)
            if vl > 1e-6 {
                vx /= vl; vy /= vl
                let vt = SCNVector3(cur.x + vx * 0.9, cur.y + vy * 0.9, 0)
                g.addChildNode(arrowNode(from: cur, to: vt,
                                         color: UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)))
                let lv = labelNode("v", kind: .letter)
                lv.position = SCNVector3(vt.x + 0.12, vt.y + 0.12, 0)
                g.addChildNode(lv)
                // F_L 沿 (−vy, vx)（v×ẑ 的方向取反号约定见 Boris：F = q(v×B)，B 沿 +z）
                let ft = SCNVector3(cur.x - vy * 0.9, cur.y + vx * 0.9, 0)
                g.addChildNode(arrowNode(from: cur, to: ft, color: .systemRed))
                let lf = labelNode("F", kind: .letter)
                lf.position = SCNVector3(ft.x + 0.12, ft.y + 0.12, 0)
                g.addChildNode(lf)
            }
        }
        return g
    }

    // ---- 球类：立体 + 外接/内切球（半透明）+ 顶点字母 + 球心 ----
    // 读数用真实尺寸（True3D 纯函数）；场景里的立体按 k 缩放，外接/内切球半径同步乘 k。
    private func buildSphere() -> (SCNNode, SCNVector3) {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let shape = model.data.shape ?? ""
        let solidColor = UIColor(red: 0.11, green: 0.60, blue: 0.67, alpha: 1)
        let glassColor = UIColor(red: 0.62, green: 0.84, blue: 0.91, alpha: 1)
        var R = 0.0, rIn: Double? = nil, center = SCNVector3(0, 0, 0), k: CGFloat = 0.9
        switch shape {
        case "cuboid":
            let a = p("a", 3), b = p("b", 2), c = p("c", 4)
            center = cuboid(a: a, b: b, c: c, color: solidColor, parent: g)
            R = True3D.cuboidSphere(a: a, b: b, c: c).R
            rIn = True3D.cuboidSphere(a: a, b: b, c: c).rIn
            k = 0.9
        case "tetra":
            let a = p("a", 2)
            let t = tetra(a: a, color: solidColor, parent: g)
            center = t.center; R = t.R; rIn = t.rIn
            k = 1.1
        case "cylcone":
            let sh = p("shape", 0), r = p("r", 1), h = p("h", 3)
            center = cylCone(shape: sh, r: r, h: h, color: solidColor, parent: g)
            R = True3D.cylConeSphere(shape: sh, r: r, h: h).R
            rIn = True3D.cylConeSphere(shape: sh, r: r, h: h).rIn
            k = 0.9
        default: // frustum
            let sh = p("shape", 0), Rb = p("R", 2), rt = p("r", 1), h = p("h", 3)
            let f = frustum(shape: sh, R: Rb, r: rt, h: h, color: solidColor, parent: g)
            center = f.center; R = f.Rs; rIn = f.rIn
            k = 0.9
        }
        // 外接球（半透明）+ 球心 O
        let outer = sphereNode(r: CGFloat(R) * k, color: glassColor, alpha: 0.22)
        outer.position = center
        g.addChildNode(outer)
        let o = sphereNode(r: 0.06, color: .white); o.position = center; g.addChildNode(o)
        // 球心字母 O 与数值 R 各自独立标注（可各自开关）
        let lo = labelNode("O", kind: .letter)
        lo.position = SCNVector3(center.x + 0.15, center.y + 0.15, center.z)
        g.addChildNode(lo)
        let lrn = labelNode("R=\(String(format: "%.2f", R))", kind: .number)
        lrn.position = SCNVector3(center.x + 0.55, center.y + 0.15, center.z)
        g.addChildNode(lrn)
        if let ri = rIn {
            let inner = sphereNode(r: CGFloat(ri) * k,
                                   color: UIColor(red: 1, green: 0.55, blue: 0.2, alpha: 1),
                                   alpha: 0.35)
            inner.position = center
            g.addChildNode(inner)
            let li = labelNode("内切 r=\(String(format: "%.2f", ri))", kind: .number)
            li.position = SCNVector3(center.x + 0.15, center.y - 0.35, center.z)
            g.addChildNode(li)
        }
        // v9.9 Lane D 复核返工：同 buildSolid，rot 绕 Y 轴整体旋转（外接球球心在 Y 轴上，旋转后位置不变）。
        g.eulerAngles = SCNVector3(0, Float(p("rot", 0) * Double.pi / 180), 0)
        return (g, center)
    }

    /// 长方体：返回体心；顶点字母 A–H，棱用细杆（虚实由 Coordinator 每帧按相机判定）
    private func cuboid(a: Double, b: Double, c: Double, color: UIColor,
                        parent: SCNNode) -> SCNVector3 {
        let s: CGFloat = 0.9 // 场景缩放
        let box = boxNode(CGFloat(a) * s, CGFloat(c) * s, CGFloat(b) * s, color: color, alpha: 0.85)
        box.position = SCNVector3(0, CGFloat(c) * s / 2, 0)
        parent.addChildNode(box)
        let hx = Float(a) * Float(s) / 2, hz = Float(b) * Float(s) / 2, hy = Float(c) * Float(s)
        let verts: [(SCNVector3, String)] = [
            (SCNVector3(-hx, 0, -hz), "A"), (SCNVector3(hx, 0, -hz), "B"),
            (SCNVector3(hx, 0, hz), "C"), (SCNVector3(-hx, 0, hz), "D"),
            (SCNVector3(-hx, hy, -hz), "E"), (SCNVector3(hx, hy, -hz), "F"),
            (SCNVector3(hx, hy, hz), "G"), (SCNVector3(-hx, hy, hz), "H")]
        for (v, name) in verts {
            let l = labelNode(name, kind: .letter)
            l.position = SCNVector3(v.x * 1.12, v.y + 0.12, v.z * 1.12)
            parent.addChildNode(l)
        }
        let edges: [(Int, Int)] = [(0, 1), (1, 2), (2, 3), (3, 0), (4, 5), (5, 6), (6, 7), (7, 4),
                                    (0, 4), (1, 5), (2, 6), (3, 7)]
        for (i, j) in edges {
            parent.addChildNode(rodNode(from: verts[i].0, to: verts[j].0, r: 0.02,
                                        color: .white, edge: true))
        }
        return SCNVector3(0, hy / 2, 0)
    }

    /// 正四面体：底面中心在原点，顶点在上方；返回（球心，R，r）
    private func tetra(a: Double, color: UIColor, parent: SCNNode)
        -> (center: SCNVector3, R: Double, rIn: Double) {
        let s = True3D.tetraSphere(a: a)
        let h = s.h, scale: CGFloat = 1.1
        // 底面为边长 a 的等边三角形，外接圆半径 a/√3；顶点在底面中心正上方 h 处
        let rb = a / sqrt(3)
        let A = SCNVector3(0, Float(h) * Float(scale), 0)
        let B = SCNVector3(Float(rb * scale), 0, 0)
        let C = SCNVector3(Float(-rb * scale / 2), 0, Float(rb * scale * sqrt(3) / 2))
        let D = SCNVector3(Float(-rb * scale / 2), 0, Float(-rb * scale * sqrt(3) / 2))
        let verts: [(SCNVector3, String)] = [(A, "A"), (B, "B"), (C, "C"), (D, "D")]
        for (i, j) in [(0, 1), (0, 2), (0, 3), (1, 2), (2, 3), (3, 1)] {
            parent.addChildNode(rodNode(from: verts[i].0, to: verts[j].0, r: 0.02,
                                        color: .white, edge: true))
        }
        for (v, name) in verts {
            let l = labelNode(name, kind: .letter)
            l.position = SCNVector3(v.x * 1.15, v.y + 0.12, v.z * 1.15)
            parent.addChildNode(l)
        }
        // 底面填充（半透明，便于看清立体）
        let base = SCNNode(geometry: SCNPlane(width: CGFloat(rb * 2 * scale),
                                              height: CGFloat(rb * 2 * scale)))
        base.geometry?.firstMaterial = mat(color, alpha: 0.12)
        base.position = SCNVector3(0, 0.01, 0)
        base.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        parent.addChildNode(base)
        // 球心在底面中心上方 h/4
        let center = SCNVector3(0, Float(h / 4) * Float(scale), 0)
        return (center, s.R, s.rIn)
    }

    /// 圆柱 / 圆锥：返回轴线中点（圆柱）或球心所在轴线点
    private func cylCone(shape: Double, r: Double, h: Double, color: UIColor,
                         parent: SCNNode) -> SCNVector3 {
        let s: CGFloat = 0.9
        let y0: CGFloat = 0, y1 = CGFloat(h) * s
        if shape < 0.5 {
            let cyl = cylinderNode(r: CGFloat(r) * s, h: CGFloat(h) * s, color: color, alpha: 0.85)
            cyl.position = SCNVector3(0, (y0 + y1) / 2, 0)
            parent.addChildNode(cyl)
            let lo = labelNode("O", kind: .letter)
            lo.position = SCNVector3(CGFloat(r) * s + 0.2, (y0 + y1) / 2, 0)
            parent.addChildNode(lo)
            return SCNVector3(0, (y0 + y1) / 2, 0)
        }
        let cone = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: CGFloat(r) * s,
                                             height: CGFloat(h) * s))
        cone.geometry?.firstMaterial = mat(color, alpha: 0.85)
        cone.position = SCNVector3(0, (y0 + y1) / 2, 0)
        parent.addChildNode(cone)
        let R = True3D.cylConeSphere(shape: 1, r: r, h: h).R
        // 圆锥外接球心在轴线上，距底面 (h − R) 处
        let cy = CGFloat(h - R) * s
        let lo = labelNode("O", kind: .letter)
        lo.position = SCNVector3(CGFloat(r) * s + 0.2, cy, 0)
        parent.addChildNode(lo)
        return SCNVector3(0, cy, 0)
    }

    /// 圆台 / 正四棱台：返回（球心，Rs，rIn）
    private func frustum(shape: Double, R: Double, r: Double, h: Double, color: UIColor,
                         parent: SCNNode) -> (center: SCNVector3, Rs: Double, rIn: Double?) {
        let s: CGFloat = 0.9
        let f = True3D.frustumSphere(R: R, r: r, h: h)
        let y0: CGFloat = 0, y1 = CGFloat(h) * s
        if shape < 0.5 {
            // 圆台：上下底圆柱 + 侧面用圆锥台（SCNCone 支持 topRadius/bottomRadius）
            let body = SCNNode(geometry: SCNCone(topRadius: CGFloat(r) * s,
                                                  bottomRadius: CGFloat(R) * s,
                                                  height: CGFloat(h) * s))
            body.geometry?.firstMaterial = mat(color, alpha: 0.85)
            body.position = SCNVector3(0, (y0 + y1) / 2, 0)
            parent.addChildNode(body)
        } else {
            // 正四棱台：底面外接圆半径 R → 边长 R√2；用 4 个梯形面示意（底面框 + 棱）
            let aBot = CGFloat(R * sqrt(2)) * s, aTop = CGFloat(r * sqrt(2)) * s
            let hb = aBot / 2, ht = aTop / 2
            let bot: [(SCNVector3, String)] = [
                (SCNVector3(-hb, 0, -hb), "A"), (SCNVector3(hb, 0, -hb), "B"),
                (SCNVector3(hb, 0, hb), "C"), (SCNVector3(-hb, 0, hb), "D")]
            let top: [(SCNVector3, String)] = [
                (SCNVector3(-ht, y1, -ht), "A₁"), (SCNVector3(ht, y1, -ht), "B₁"),
                (SCNVector3(ht, y1, ht), "C₁"), (SCNVector3(-ht, y1, ht), "D₁")]
            for (i, j) in [(0, 1), (1, 2), (2, 3), (3, 0)] {
                parent.addChildNode(rodNode(from: bot[i].0, to: bot[j].0, r: 0.02, color: .white, edge: true))
                parent.addChildNode(rodNode(from: top[i].0, to: top[j].0, r: 0.02, color: .white, edge: true))
            }
            for i in 0..<4 {
                parent.addChildNode(rodNode(from: bot[i].0, to: top[i].0, r: 0.02, color: .white, edge: true))
            }
            for (v, name) in bot + top {
                let l = labelNode(name, kind: .letter)
                l.position = SCNVector3(v.x * 1.12, v.y + 0.12, v.z * 1.12)
                parent.addChildNode(l)
            }
        }
        let center = SCNVector3(0, CGFloat(f.x) * s, 0)
        return (center, f.Rs, f.rIn)
    }

    // ---- 化学反应：通用装置（反应器 + 液体 + 气泡 + 试剂标注），进程驱动 ----
    private func buildReaction() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let prog = p("prog", 50) / 100
        // 反应器主体（玻璃：半透明）+ 液体（颜色按反应区分）
        let liquidColor: UIColor
        switch model.id {
        case "chem-rxn-haber-3d": liquidColor = UIColor(red: 0.2, green: 0.55, blue: 0.85, alpha: 1)
        case "chem-rxn-sulfuric-3d": liquidColor = UIColor(red: 0.85, green: 0.6, blue: 0.15, alpha: 1)
        case "chem-rxn-chloralkali-3d": liquidColor = UIColor(red: 0.15, green: 0.75, blue: 0.55, alpha: 1)
        case "chem-rxn-iron-3d": liquidColor = UIColor(red: 0.85, green: 0.3, blue: 0.15, alpha: 1)
        case "chem-rxn-ammonia-3d": liquidColor = UIColor(red: 0.6, green: 0.75, blue: 0.9, alpha: 1)
        default: liquidColor = UIColor(red: 0.5, green: 0.7, blue: 0.95, alpha: 1)
        }
        let glass = cylinderNode(r: 1.1, h: 3.0, color: .white, alpha: 0.14)
        glass.position = SCNVector3(0, 1.5, 0)
        g.addChildNode(glass)
        // 液面随进程上升（产物量示意）
        let liquidH = 0.6 + 1.6 * CGFloat(prog)
        let liquid = cylinderNode(r: 1.0, h: liquidH, color: liquidColor, alpha: 0.8)
        liquid.position = SCNVector3(0, liquidH / 2, 0)
        g.addChildNode(liquid)
        // v9.7 Lane 4 复核返工：步骤②③承诺调 T/p/c/I/ore/m/V 能看到效果，但原来只读 prog，
        // 其余滑杆拖了画面纹丝不动。现按模型给速率因子 rate（示意），驱动气泡数，并加一行效果标注。
        let rate: Double
        let effect: String
        switch model.id {
        case "chem-rxn-haber-3d":
            let T = p("T", 400), pr = p("p", 10)
            // 放热反应：T 越高平衡越左移；p 越高平衡越右移（示意因子）
            rate = max(0.2, 1.3 - T / 1000) * min(1.4, 0.5 + pr / 10)
            effect = String(format: "NH₃ 相对浓度（示意）≈ %.0f%%（T↑左移、p↑右移）", min(100, prog * rate * 100))
        case "chem-rxn-sulfuric-3d":
            let T = p("T", 450), c = p("c", 1)
            let conv = exp(-pow((T - 450) / 250, 2)) * min(c / 2, 1)
            rate = 0.3 + conv
            effect = String(format: "SO₃ 转化率（示意）≈ %.0f%%（450℃附近最高）", prog * conv * 100)
        case "chem-rxn-chloralkali-3d":
            let I = p("I", 2), c = p("c", 1)
            rate = min(2.0, 0.4 + I * 0.4 + c * 0.2)
            effect = String(format: "气体生成速率 ∝ I·c（I=%.1f A，c=%.1f mol/L）", I, c)
        case "chem-rxn-iron-3d":
            let T = p("T", 1500), ore = p("ore", 2)
            rate = min(2.0, 0.4 + (T - 1200) / 1500 + ore * 0.2)
            effect = String(format: "铁水生成量（示意）≈ %.0f%%（炉温 %.0f℃，矿石配比 %.0f）", min(100, prog * rate * 100), T, ore)
        case "chem-rxn-ammonia-3d":
            let T = p("T", 200), m = p("m", 10)
            rate = min(2.0, 0.4 + T / 400 + m / 25)
            effect = String(format: "NH₃ 生成速率（示意）∝ 温度 × 药品质量（m=%.0f g）", m)
        default: // chem-rxn-ethylene-3d
            let T = p("T", 170), V = p("V", 20)
            rate = min(2.0, 0.5 + V / 25)
            effect = T < 150 ? "主产物：乙醚（140℃附近）" : (T >= 160 ? "主产物：乙烯（170℃）" : "乙烯/乙醚混合")
        }
        // 气泡：数量随进程 × 速率因子增加，高度不超过液面
        let bubbleCount = Int(prog * 12 * rate)
        for i in 0..<bubbleCount {
            let ang = Double(i) * 2.4
            let bub = sphereNode(r: 0.07, color: .white, alpha: 0.75)
            bub.position = SCNVector3(Float(0.7 * cos(ang)),
                                      Float(min(0.4 + Double(i) * 0.18, Double(liquidH) - 0.15)),
                                      Float(0.7 * sin(ang)))
            g.addChildNode(bub)
        }
        // 顶部冷凝管 / 导管示意
        g.addChildNode(rodNode(from: SCNVector3(0, 3.0, 0), to: SCNVector3(1.6, 3.6, 0),
                               r: 0.06, color: .lightGray))
        // 标注：装置 + 试剂
        if let app = model.data.apparatus {
            let la = labelNode(app, kind: .other)
            la.position = SCNVector3(-1.6, 3.4, 0); g.addChildNode(la)
        }
        if let reagents = model.data.reagents {
            for (i, r) in reagents.prefix(3).enumerated() {
                let l = labelNode(r, kind: .other)
                l.position = SCNVector3(1.4, Float(2.2 - Double(i) * 0.5), 0)
                g.addChildNode(l)
            }
        }
        let lp = labelNode("进程 \(Int(prog * 100))%", kind: .number)
        lp.position = SCNVector3(-1.6, 0.4, 0)
        g.addChildNode(lp)
        let le = labelNode(effect, size: 0.12, kind: .number)
        le.position = SCNVector3(-1.6, 0.0, 0)
        g.addChildNode(le)
        return g
    }

    // ---- 有丝分裂：6 条示意染色体（实际 46 条见读数），按时期排布 ----
    private func buildMitosis() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 2.6))
        let phase = Int(p("phase", 2))
        let prog = p("prog", 50) / 100
        // 细胞轮廓（半透明球）+ 两极
        let cell = sphereNode(r: 2.2, color: UIColor(red: 0.4, green: 0.7, blue: 0.9, alpha: 1),
                              alpha: 0.10)
        g.addChildNode(cell)
        let poleL = sphereNode(r: 0.12, color: .systemYellow)
        poleL.position = SCNVector3(-1.9, 0, 0); g.addChildNode(poleL)
        let poleR = sphereNode(r: 0.12, color: .systemYellow)
        poleR.position = SCNVector3(1.9, 0, 0); g.addChildNode(poleR)
        // 6 条示意染色体（X 形：两根短杆交叉），按时期排布
        let n = 6
        for i in 0..<n {
            let ang = Double(i) / Double(n) * 2 * Double.pi
            var pos: SCNVector3
            switch phase {
            case 0: // 间期：散在核内（染色质态，示意为小点）
                pos = SCNVector3(Float(0.9 * cos(ang)), Float(0.7 * sin(ang * 1.7)), Float(0.5 * sin(ang)))
            case 1: // 前期：凝缩，散在
                pos = SCNVector3(Float(1.2 * cos(ang)), Float(1.0 * sin(ang)), Float(0.6 * sin(ang * 2)))
            case 2: // 中期：着丝粒排赤道板（x=0 平面）
                pos = SCNVector3(0, Float(1.1 * sin(ang)), Float(1.1 * cos(ang)))
            case 3: // 后期：两组移向两极（进程驱动分离程度）
                let side: Float = i % 2 == 0 ? -1 : 1
                pos = SCNVector3(side * Float(0.3 + 1.2 * prog),
                                 Float(1.0 * sin(ang)), Float(1.0 * cos(ang)))
            default: // 末期：两簇在两极附近
                let side: Float = i % 2 == 0 ? -1 : 1
                pos = SCNVector3(side * 1.5, Float(0.5 * sin(ang)), Float(0.5 * cos(ang)))
            }
            let chrom = chromosomeNode(color: phase == 3
                ? UIColor(red: 1, green: 0.45, blue: 0.35, alpha: 1)
                : UIColor(red: 0.75, green: 0.45, blue: 0.95, alpha: 1))
            chrom.position = pos
            g.addChildNode(chrom)
            // 纺锤丝（两极 → 染色体），中期以后可见
            if phase >= 1 {
                g.addChildNode(rodNode(from: SCNVector3(-1.9, 0, 0), to: pos, r: 0.012,
                                       color: .lightGray, alpha: 0.6))
                g.addChildNode(rodNode(from: SCNVector3(1.9, 0, 0), to: pos, r: 0.012,
                                       color: .lightGray, alpha: 0.6))
            }
        }
        let phases = ["间期", "前期", "中期", "后期", "末期"]
        let lp = labelNode(phases[min(max(phase, 0), 4)], kind: .other)
        lp.position = SCNVector3(0, 2.6, 0)
        g.addChildNode(lp)
        return g
    }

    /// 一条 X 形染色体（两根交叉短杆）
    private func chromosomeNode(color: UIColor) -> SCNNode {
        let g = SCNNode()
        g.addChildNode(rodNode(from: SCNVector3(-0.16, -0.16, 0), to: SCNVector3(0.16, 0.16, 0),
                               r: 0.045, color: color))
        g.addChildNode(rodNode(from: SCNVector3(-0.16, 0.16, 0), to: SCNVector3(0.16, -0.16, 0),
                               r: 0.045, color: color))
        return g
    }

    // ---- 小球 + 光滑圆槽（v94-groove 重做）：实心四分之一圆弧滑块 + 标尺平台 ----
    // 参照：抖音 @物理模型可视化《小球与弧面滑块》。
    // 旧实现是悬空蓝色 U 形管（小球串拼成的圆弧、无实体滑块、无平台标尺），已废弃。
    // 新实现：时间线由真实约束动力学数值积分算出（True3D.grooveTimeline），
    // 场景只做渲染——滑块为实心挤出体（圆弧面 + 竖直背板 + 底座滑轨线），
    // 青绿色实体 + 金色弧边 + 深色背板 + 螺钉 + 侧面 M；铜色小球；金色发光轨迹留痕。
    private func buildGroove() -> SCNNode {
        let g = SCNNode()
        let v0 = p("v0", 8), m = p("m", 1), M = p("M", 3), Rg = p("Rg", 1)
        let tl = True3D.grooveTimeline(v0: v0, m: m, M: M, Rg: Rg)
        let R = Rg
        let time = progress * tl.duration
        let st = tl.state(at: time)
        let stage = tl.stageIndex(at: time)
        let rb = True3D.grooveBallR
        let teal = UIColor(red: 0.13, green: 0.62, blue: 0.60, alpha: 1)   // 青绿实体
        let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)     // 金色包边 / 轨迹
        let darkPlate = UIColor(red: 0.10, green: 0.16, blue: 0.22, alpha: 1)
        let copper = UIColor(red: 0.85, green: 0.55, blue: 0.25, alpha: 1) // 铜色小球
        let pink = UIColor(red: 1, green: 0.55, blue: 0.75, alpha: 1)     // 滑块速度标签
        let s = Float(st.s)

        // ---- 光滑水平平台（带标尺刻度、初始位置标记）----
        let ground = boxNode(7.6, 0.12, 2.6, color: UIColor(red: 0.16, green: 0.22, blue: 0.26, alpha: 1))
        ground.position = SCNVector3(-0.4, -0.06, 0)
        g.addChildNode(ground)
        let ruler = boxNode(7.0, 0.015, 0.16, color: UIColor(red: 0.05, green: 0.08, blue: 0.11, alpha: 1))
        ruler.position = SCNVector3(-0.4, 0.008, 1.08)
        g.addChildNode(ruler)
        for k in 0...14 {
            let tick = boxNode(0.02, 0.02, 0.10, color: .white)
            tick.position = SCNVector3(Float(-3.4 + Double(k) * 0.5), 0.02, 1.08)
            g.addChildNode(tick)
        }
        for k in 0...5 { // 米数：0 对准小球初始位置
            let num = labelNode("\(k)", size: 0.11, color: .lightGray, kind: .number)
            num.position = SCNVector3(Float(True3D.grooveX0 + Double(k)) - 0.04, 0.03, 1.24)
            g.addChildNode(num)
        }
        // 坐标系（成组，name == "coords"，由坐标系开关控制；默认关）：
        // 原点在小球初始位置的地面点，x 向右、y 向上；标尺本身是模型的一部分，不进组。
        let coords = SCNNode(); coords.name = "coords"
        coords.addChildNode(lineNode(points: [SCNVector3(Float(True3D.grooveX0), 0, 0),
                                              SCNVector3(Float(True3D.grooveX0) + 3.4, 0, 0)],
                                     color: .lightGray))
        coords.addChildNode(lineNode(points: [SCNVector3(Float(True3D.grooveX0), 0, 0),
                                              SCNVector3(Float(True3D.grooveX0), 3.2, 0)],
                                     color: .lightGray))
        let gx = labelNode("x", kind: .letter)
        gx.position = SCNVector3(Float(True3D.grooveX0) + 3.55, 0, 0); coords.addChildNode(gx)
        let gy = labelNode("y", kind: .letter)
        gy.position = SCNVector3(Float(True3D.grooveX0), 3.35, 0); coords.addChildNode(gy)
        let go = labelNode("O", kind: .letter)
        go.position = SCNVector3(Float(True3D.grooveX0) - 0.25, 0.12, 0); coords.addChildNode(go)
        g.addChildNode(coords)
        // 初始位置标记
        g.addChildNode(rodNode(from: SCNVector3(Float(True3D.grooveX0), 0, 0.9),
                               to: SCNVector3(Float(True3D.grooveX0), 0.35, 0.9),
                               r: 0.015, color: .white))
        let lStart = labelNode("初始位置", size: 0.12, kind: .other)
        lStart.position = SCNVector3(Float(True3D.grooveX0) - 0.3, 0.42, 0.9)
        g.addChildNode(lStart)
        // 底座滑轨线（滑块沿此线滑动）
        g.addChildNode(lineNode(points: [SCNVector3(-0.15, 0.015, 0),
                                         SCNVector3(Float(R) + 1.2, 0.015, 0)],
                                color: UIColor(white: 1, alpha: 0.25)))
        // 滑块位移（粉色线：初始弧底 → 当前弧底）
        if st.s > 0.02 {
            g.addChildNode(lineNode(points: [SCNVector3(0, 0.02, 0.95),
                                             SCNVector3(s, 0.02, 0.95)], color: pink,
                                    name: "fx"))
        }

        // ---- 实心滑块：四分之一圆弧凹面（凹面朝左上）+ 竖直背板 + 底座 ----
        let block = SCNNode()
        block.position = SCNVector3(s, 0, 0)
        let path = UIBezierPath()
        path.move(to: CGPoint(x: 0, y: 0))
        for i in 0...16 {
            let a = Double(i) / 16 * Double.pi / 2
            path.addLine(to: CGPoint(x: R * sin(a), y: R * (1 - cos(a))))
        }
        path.addLine(to: CGPoint(x: R + 0.18, y: R))
        path.addLine(to: CGPoint(x: R + 0.18, y: 0))
        path.close()
        let shape = SCNShape(path: path, extrusionDepth: 0.9)
        shape.firstMaterial = mat(teal, roughness: 0.35, metalness: 0.15)
        let shapeNode = SCNNode(geometry: shape)
        shapeNode.position.z = -0.45
        block.addChildNode(shapeNode)
        // 顶部银色盖板
        let cap = boxNode(0.26, 0.12, 0.94, color: UIColor(red: 0.75, green: 0.78, blue: 0.82, alpha: 1))
        cap.position = SCNVector3(Float(R) + 0.08, Float(R) + 0.06, 0)
        block.addChildNode(cap)
        // 竖直背板（深色，带螺钉）
        let plate = boxNode(0.14, CGFloat(R) - 0.1, 0.04, color: darkPlate)
        plate.position = SCNVector3(Float(R) + 0.10, Float(R) / 2, 0.47)
        block.addChildNode(plate)
        for fy in [0.25, 0.5, 0.75] {
            let screw = cylinderNode(r: 0.035, h: 0.03, color: UIColor(white: 0.6, alpha: 1))
            screw.position = SCNVector3(Float(R) + 0.10, Float(R * fy), 0.50)
            screw.eulerAngles = SCNVector3(Float.pi / 2, 0, 0)
            block.addChildNode(screw)
        }
        // 侧面大写 M（滑块质量标识，点位字母）
        let lm = labelNode("M", size: 0.22, color: .white, kind: .letter)
        lm.position = SCNVector3(Float(R) * 0.42, Float(R) * 0.30, 0.47)
        block.addChildNode(lm)
        // 金色弧边包边
        for i in 0...16 {
            let a = Double(i) / 16 * Double.pi / 2
            let bead = sphereNode(r: 0.03, color: gold)
            bead.position = SCNVector3(Float((R + 0.02) * sin(a)),
                                       Float(R - (R + 0.02) * cos(a)), 0.47)
            block.addChildNode(bead)
        }
        g.addChildNode(block)

        // ---- 铜色小球（球面贴合轨道的偏置渲染位置）----
        let (renderX, renderY) = True3D.grooveRenderBall(st, R: R)
        let ball = sphereNode(r: CGFloat(rb), color: copper)
        ball.geometry?.firstMaterial?.metalness.contents = 0.7
        ball.geometry?.firstMaterial?.roughness.contents = 0.25
        ball.position = SCNVector3(Float(renderX), Float(renderY), 0)
        g.addChildNode(ball)

        // ---- 金色发光轨迹（球心对地轨迹，全程留痕）----
        let idx = min(max(Int(time / True3D.grooveDt), 0), tl.samples.count - 1)
        var trailPts: [SCNVector3] = []
        for i in stride(from: 0, through: idx, by: 3) {
            let smp = tl.samples[i]
            let (tx, ty) = True3D.grooveRenderBall(smp, R: R)
            trailPts.append(SCNVector3(Float(tx), Float(ty), 0))
        }
        if trailPts.count >= 2 {
            g.addChildNode(lineNode(points: trailPts, color: gold, name: "fx"))
        }
        // 空中最高点标记（飞出后）
        if tl.hasExit, let tApex = tl.tApex, time >= tApex,
           let apex = tl.samples.first(where: { $0.phase == 3 && $0.vy <= 0 }) {
            let mark = sphereNode(r: 0.07, color: .white)
            mark.position = SCNVector3(Float(apex.bx), Float(apex.by + rb), 0)
            g.addChildNode(mark)
            let la = labelNode("空中最高点 \(String(format: "%.2f", tl.apexY)) m", size: 0.13,
                               kind: .number)
            la.position = SCNVector3(Float(apex.bx) + 0.15, Float(apex.by + rb) + 0.3, 0)
            g.addChildNode(la)
        }

        // ---- 实时速度标签（跟随运动）+ 右上角常驻初速度 ----
        let lb = labelNode("小球 vₓ \(String(format: "%+.2f", st.vx)) m/s", size: 0.13,
                           kind: .number)
        lb.position = SCNVector3(Float(renderX) + 0.3, Float(renderY) + 0.35, 0)
        g.addChildNode(lb)
        let lg = labelNode("滑块 V \(String(format: "%+.2f", st.V)) m/s", size: 0.13,
                           color: pink, kind: .number)
        lg.position = SCNVector3(s + Float(R) * 0.5, Float(R) + 0.75, 0)
        g.addChildNode(lg)
        let lv0 = labelNode("小球初速度 \(String(format: "%.1f", v0)) m/s", size: 0.14,
                            color: gold, kind: .number)
        lv0.position = SCNVector3(2.3, 3.15, 0)
        g.addChildNode(lv0)
        // 共速提示（飞出瞬间 / 最高点定格）
        if stage == 2 || stage == 3 {
            let lc = labelNode("水平共速", size: 0.15, color: gold, kind: .other)
            lc.position = SCNVector3(s + Float(R) + 0.25, Float(R) + 0.35, 0)
            g.addChildNode(lc)
        }
        return g
    }


    // MARK: - v9.4 Lane D P0 返工（复核报告 §5.1；参照：人教版必修三/选必一/选必二标准实验图）
    //
    // 返工原则：装置按课本标准实验画（不再共用 2D 通用模板），读数由公式实时算出，
    // 电子/磁感线/光线有身份、有轨迹、有标注；开关（坐标系/字母/数值/纯模型）与
    // Batch 1 同一套：labelNode kind、coords 成组、轨迹/箭头 name == "fx"。

    /// 矩形回路上的点（t ∈ [0,1) 沿周长线性插值），供电子流定位。
    private func loopPoint(corners: [SCNVector3], t: Double) -> SCNVector3 {
        guard corners.count >= 2 else { return SCNVector3Zero }
        var segs: [(Double, SCNVector3, SCNVector3)] = []
        var total = 0.0
        for i in 0..<corners.count {
            let a = corners[i], b = corners[(i + 1) % corners.count]
            let len = Double(sqrt((b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y)))
            segs.append((len, a, b)); total += len
        }
        var d = (t.truncatingRemainder(dividingBy: 1)) * total
        for (len, a, b) in segs {
            if d <= len || len == segs.last?.0 {
                let f = len > 0 ? min(max(d / len, 0), 1) : 0
                return SCNVector3(a.x + (b.x - a.x) * Float(f), a.y + (b.y - a.y) * Float(f), 0)
            }
            d -= len
        }
        return corners[0]
    }

    /// 电阻：陶瓷圆柱 + 色环 + 阻值标注（沿 x 方向放置，中心在 c）。
    private func resistorNode(center c: SCNVector3, label: String, value: String,
                             color: UIColor = UIColor(red: 0.85, green: 0.65, blue: 0.4, alpha: 1))
        -> SCNNode {
        let g = SCNNode()
        let body = cylinderNode(r: 0.16, h: 0.7, color: color)
        body.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
        g.addChildNode(body)
        for dx in [-0.18, 0.0, 0.18] {
            let band = cylinderNode(r: 0.165, h: 0.05,
                                    color: UIColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1))
            band.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
            band.position = SCNVector3(Float(dx), 0, 0)
            g.addChildNode(band)
        }
        let l1 = labelNode(label, size: 0.14, kind: .letter)
        l1.position = SCNVector3(-0.1, 0.28, 0); g.addChildNode(l1)
        let l2 = labelNode(value, size: 0.13, kind: .number)
        l2.position = SCNVector3(-0.1, -0.42, 0); g.addChildNode(l2)
        g.position = c
        return g
    }

    /// 电池：竖直圆柱（上 + 下 −），中心在 c。
    private func batteryNode(center c: SCNVector3, voltage: String) -> SCNNode {
        let g = SCNNode()
        let body = cylinderNode(r: 0.26, h: 1.1,
                                color: UIColor(red: 0.75, green: 0.55, blue: 0.2, alpha: 1))
        g.addChildNode(body)
        let cap = cylinderNode(r: 0.12, h: 0.16, color: .lightGray)
        cap.position = SCNVector3(0, 0.62, 0); g.addChildNode(cap)
        let lp = labelNode("＋", size: 0.16, kind: .letter)
        lp.position = SCNVector3(0.34, 0.5, 0); g.addChildNode(lp)
        let lm = labelNode("－", size: 0.16, kind: .letter)
        lm.position = SCNVector3(0.34, -0.6, 0); g.addChildNode(lm)
        let lv = labelNode(voltage, size: 0.13, kind: .number)
        lv.position = SCNVector3(-0.5, 0.1, 0); g.addChildNode(lv)
        g.position = c
        return g
    }

    /// 电表：表盘圆柱（面向相机）+ 指针（按 reading/maxReading 偏转）+ 读数标注。
    private func meterNode(center c: SCNVector3, symbol: String, reading: String,
                          frac: Double) -> SCNNode {
        let g = SCNNode()
        let dial = cylinderNode(r: 0.34, h: 0.1, color: UIColor(white: 0.92, alpha: 1))
        dial.eulerAngles = SCNVector3(Float.pi / 2, 0, 0)
        g.addChildNode(dial)
        let ang = Float(-0.7 + 1.4 * min(max(frac, 0), 1)) // −40°…+40°
        let needle = boxNode(0.03, 0.26, 0.02, color: .systemRed)
        needle.position = SCNVector3(0, 0.1, 0.07)
        needle.eulerAngles = SCNVector3(0, 0, -ang)
        // 针绕表盘中心转：把针放进以中心为原点的容器再旋转
        let pivot = SCNNode()
        pivot.addChildNode(needle)
        pivot.eulerAngles = SCNVector3(0, 0, -ang)
        needle.position = SCNVector3(0, 0.13, 0.07)
        needle.eulerAngles = SCNVector3(0, 0, 0)
        g.addChildNode(pivot)
        let ls = labelNode(symbol, size: 0.15, kind: .letter)
        ls.position = SCNVector3(-0.08, -0.52, 0); g.addChildNode(ls)
        let lr = labelNode(reading, size: 0.12, kind: .number)
        lr.position = SCNVector3(-0.45, 0.42, 0); g.addChildNode(lr)
        g.position = c
        return g
    }

    /// 开关：导线断口 + 闭合闸刀（闭合态）。
    private func switchNode(center c: SCNVector3) -> SCNNode {
        let g = SCNNode()
        let b1 = boxNode(0.1, 0.3, 0.1, color: .lightGray)
        b1.position = SCNVector3(-0.28, 0, 0); g.addChildNode(b1)
        let b2 = boxNode(0.1, 0.3, 0.1, color: .lightGray)
        b2.position = SCNVector3(0.28, 0, 0); g.addChildNode(b2)
        g.addChildNode(rodNode(from: SCNVector3(-0.28, 0.12, 0), to: SCNVector3(0.28, 0.12, 0),
                               r: 0.03, color: UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)))
        g.position = c
        return g
    }

    /// 导线：沿折线走的铜色杆（r=0.045）。
    private func wireNode(points: [SCNVector3]) -> SCNNode {
        let g = SCNNode()
        for i in 0..<(points.count - 1) {
            g.addChildNode(rodNode(from: points[i], to: points[i + 1], r: 0.045,
                                   color: UIColor(red: 0.85, green: 0.6, blue: 0.25, alpha: 1)))
        }
        return g
    }

    /// 电子流：沿回路运动的金色小球（常规电流方向，与电子实际运动反向，课本约定画电流方向）。
    private func electronFlow(parent g: SCNNode, corners: [SCNVector3], count: Int) {
        for i in 0..<count {
            let t = progress * 0.6 + Double(i) / Double(count)
            let bead = sphereNode(r: 0.06, color: UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1))
            bead.position = loopPoint(corners: corners, t: t)
            g.addChildNode(bead)
        }
    }

    // ---- 电路 3D：串联 / 并联 / 欧姆定律实验（人教版必修三标准电路图） ----
    private func buildCircuit() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let shape = model.data.shape ?? "series"
        let U = p("U", 6)
        let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
        switch shape {
        case "parallel":
            let R1 = p("R1", 5), R2 = p("R2", 10)
            let (I, I1, I2) = True3D.parallelReadouts(U: U, R1: R1, R2: R2)
            // 主干：左竖直（电池）+ 右竖直；两条支路（上/下水平）
            g.addChildNode(wireNode(points: [SCNVector3(-2.6, 1.2, 0), SCNVector3(-2.6, -1.2, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(2.6, 1.2, 0), SCNVector3(2.6, -1.2, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(-2.6, 1.2, 0), SCNVector3(2.6, 1.2, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(-2.6, -1.2, 0), SCNVector3(2.6, -1.2, 0)]))
            g.addChildNode(batteryNode(center: SCNVector3(-2.6, 0, 0),
                                       voltage: "U=\(String(format: "%.0f", U))V"))
            g.addChildNode(resistorNode(center: SCNVector3(-0.8, 1.2, 0), label: "R₁",
                                        value: "\(String(format: "%g", R1))Ω"))
            g.addChildNode(resistorNode(center: SCNVector3(-0.8, -1.2, 0), label: "R₂",
                                        value: "\(String(format: "%g", R2))Ω"))
            g.addChildNode(meterNode(center: SCNVector3(0.9, 1.2, 0), symbol: "A₁",
                                     reading: "I₁=\(String(format: "%.2f", I1))A",
                                     frac: I1 / 2.0))
            g.addChildNode(meterNode(center: SCNVector3(0.9, -1.2, 0), symbol: "A₂",
                                     reading: "I₂=\(String(format: "%.2f", I2))A",
                                     frac: I2 / 2.0))
            // 电压表跨接在并联段两端（两支路电压相等）
            g.addChildNode(wireNode(points: [SCNVector3(1.9, 1.2, 0), SCNVector3(1.9, 0.55, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(1.9, -1.2, 0), SCNVector3(1.9, -0.55, 0)]))
            g.addChildNode(meterNode(center: SCNVector3(1.9, 0, 0), symbol: "V",
                                     reading: "U=\(String(format: "%.0f", U))V", frac: U / 12.0))
            let lI = labelNode("干路 I=\(String(format: "%.2f", I))A", size: 0.13, kind: .number)
            lI.position = SCNVector3(-2.6, -1.75, 0); g.addChildNode(lI)
            electronFlow(parent: g, corners: [
                SCNVector3(-2.6, 1.2, 0), SCNVector3(2.6, 1.2, 0),
                SCNVector3(2.6, -1.2, 0), SCNVector3(-2.6, -1.2, 0)], count: 8)
        case "ohm":
            let R = p("R", 10), Rh = p("Rh", 5)
            let (I, V) = True3D.ohmReadouts(U: U, R: R, Rh: Rh)
            g.addChildNode(wireNode(points: [SCNVector3(-2.6, 1.6, 0), SCNVector3(2.6, 1.6, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(2.6, 1.6, 0), SCNVector3(2.6, -1.6, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(2.6, -1.6, 0), SCNVector3(-2.6, -1.6, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(-2.6, -1.6, 0), SCNVector3(-2.6, 1.6, 0)]))
            g.addChildNode(batteryNode(center: SCNVector3(-2.6, 0, 0),
                                       voltage: "U=\(String(format: "%.0f", U))V"))
            g.addChildNode(switchNode(center: SCNVector3(-1.7, 1.6, 0)))
            // 滑动变阻器：线圈（5 个小圆环）+ 滑片（位置随 Rh 变化）
            let coil = SCNNode()
            for i in 0..<5 {
                let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.16, pipeRadius: 0.045))
                ring.geometry?.firstMaterial = mat(UIColor(red: 0.7, green: 0.7, blue: 0.75, alpha: 1))
                ring.position = SCNVector3(Float(-0.8 + Double(i) * 0.2), 1.6, 0)
                coil.addChildNode(ring)
            }
            g.addChildNode(coil)
            let sliderX = -0.8 + 0.8 * (1 - Rh / 20.0)
            g.addChildNode(boxNode(0.1, 0.42, 0.1,
                                   color: UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)))
            g.childNodes.last?.position = SCNVector3(Float(sliderX), 1.6, 0)
            let lRh = labelNode("滑动变阻器 \(String(format: "%g", Rh))Ω", size: 0.12, kind: .number)
            lRh.position = SCNVector3(-1.1, 2.0, 0); g.addChildNode(lRh)
            g.addChildNode(resistorNode(center: SCNVector3(1.0, 1.6, 0), label: "R",
                                        value: "\(String(format: "%g", R))Ω"))
            g.addChildNode(meterNode(center: SCNVector3(0, -1.6, 0), symbol: "A",
                                     reading: "I=\(String(format: "%.2f", I))A", frac: I / 1.5))
            // 电压表并联在定值电阻两端
            g.addChildNode(wireNode(points: [SCNVector3(0.55, 1.6, 0), SCNVector3(0.55, 2.35, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(1.45, 1.6, 0), SCNVector3(1.45, 2.35, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(0.55, 2.35, 0), SCNVector3(1.45, 2.35, 0)]))
            g.addChildNode(meterNode(center: SCNVector3(1.0, 2.35, 0), symbol: "V",
                                     reading: "U_R=\(String(format: "%.2f", V))V", frac: V / 6.0))
            electronFlow(parent: g, corners: [
                SCNVector3(-2.6, 1.6, 0), SCNVector3(2.6, 1.6, 0),
                SCNVector3(2.6, -1.6, 0), SCNVector3(-2.6, -1.6, 0)], count: 8)
        case "capacitor":
            let C = p("C", 100), prog = p("prog", 50) / 100
            let (Q, E) = True3D.capacitor(C_uF: C, U: U)
            // 两极板（竖直）+ 介质 + 充放电电路
            for (px, sign) in [(-0.55, "＋"), (0.55, "－")] {
                let plate = boxNode(0.12, 2.0, 1.4, color: UIColor(red: 0.75, green: 0.78, blue: 0.82, alpha: 1))
                plate.position = SCNVector3(Float(px), 0, 0); g.addChildNode(plate)
                let ls = labelNode(sign, size: 0.16, kind: .letter)
                ls.position = SCNVector3(Float(px) - 0.1, 1.25, 0); g.addChildNode(ls)
            }
            let diel = boxNode(0.98, 1.7, 1.2, color: UIColor(red: 0.6, green: 0.8, blue: 0.9, alpha: 1), alpha: 0.3)
            diel.position = SCNVector3(0, 0, 0); g.addChildNode(diel)
            let ld = labelNode("介质", size: 0.11, kind: .other)
            ld.position = SCNVector3(-0.25, -1.25, 0); g.addChildNode(ld)
            // 充电量随进程：极板间电荷点数量
            for i in 0..<Int(prog * 8) {
                let dot = sphereNode(r: 0.06, color: UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1))
                dot.position = SCNVector3(-0.45, Float(-0.8 + Double(i % 4) * 0.5), Float(i < 4 ? 0.5 : -0.5))
                g.addChildNode(dot)
            }
            g.addChildNode(wireNode(points: [SCNVector3(-0.55, -1.0, 0), SCNVector3(-2.6, -1.0, 0),
                                             SCNVector3(-2.6, 1.6, 0), SCNVector3(0.55, 1.6, 0),
                                             SCNVector3(0.55, 1.0, 0)]))
            g.addChildNode(batteryNode(center: SCNVector3(-2.6, 0.3, 0),
                                       voltage: "U=\(String(format: "%.0f", U))V"))
            g.addChildNode(meterNode(center: SCNVector3(0, 1.6, 0), symbol: "V",
                                     reading: "U_C=\(String(format: "%.1f", U * prog))V", frac: prog))
            let lq = labelNode("Q=CU=\(String(format: "%.0f", Q))μC　E=½CU²=\(String(format: "%.1f", E))mJ",
                               size: 0.12, kind: .number)
            lq.position = SCNVector3(-2.2, 2.1, 0); g.addChildNode(lq)
        case "transformer":
            let N1 = p("N1", 200), N2 = p("N2", 400), U1 = p("U1", 110)
            let U2 = True3D.transformerU2(U1: U1, N1: N1, N2: N2)
            // 闭合铁芯（矩形框）+ 原副线圈（圆环）
            let core = UIColor(red: 0.45, green: 0.48, blue: 0.52, alpha: 1)
            for (x, y, w, h) in [(-1.6, 0, 0.35, 3.0), (1.6, 0, 0.35, 3.0),
                                 (0, 1.5, 3.55, 0.35), (0, -1.5, 3.55, 0.35)] as [(Double, Double, Double, Double)] {
                let bar = boxNode(CGFloat(w), CGFloat(h), 0.35, color: core)
                bar.position = SCNVector3(Float(x), Float(y), 0); g.addChildNode(bar)
            }
            for (cx, n) in [(-1.6, Int(N1 / 50)), (1.6, Int(N2 / 50))] {
                for i in 0..<min(n, 8) {
                    let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.3, pipeRadius: 0.06))
                    ring.geometry?.firstMaterial = mat(UIColor(red: 0.85, green: 0.6, blue: 0.25, alpha: 1))
                    ring.position = SCNVector3(Float(cx), Float(-1.0 + Double(i) * 0.28), 0)
                    g.addChildNode(ring)
                }
            }
            let l1 = labelNode("原线圈 n₁=\(String(format: "%.0f", N1))", size: 0.12, kind: .number)
            l1.position = SCNVector3(-2.6, -1.6, 0); g.addChildNode(l1)
            let l2 = labelNode("副线圈 n₂=\(String(format: "%.0f", N2))", size: 0.12, kind: .number)
            l2.position = SCNVector3(0.9, -1.6, 0); g.addChildNode(l2)
            g.addChildNode(meterNode(center: SCNVector3(-1.6, 2.0, 0), symbol: "V₁",
                                     reading: "U₁=\(String(format: "%.0f", U1))V", frac: U1 / 220))
            g.addChildNode(meterNode(center: SCNVector3(1.6, 2.0, 0), symbol: "V₂",
                                     reading: "U₂=\(String(format: "%.0f", U2))V", frac: min(U2 / 220, 1)))
            let lr = labelNode("U₁/U₂=n₁/n₂=\(String(format: "%.2f", N1 / N2))",
                               size: 0.12, kind: .number)
            lr.position = SCNVector3(-1.0, 2.45, 0); g.addChildNode(lr)
        case "ac":
            let f = p("f", 50), Em = p("Em", 220)
            let eff = True3D.acEff(Em: Em)
            // 旋转线圈（矩形框，随进程旋转）+ 磁极 N/S + e-t 正弦曲线
            let coil = SCNNode()
            for (x, y, w, h) in [(-0.9, 0, 0.08, 1.8), (0.9, 0, 0.08, 1.8),
                                 (0, 0.9, 1.88, 0.08), (0, -0.9, 1.88, 0.08)] as [(Double, Double, Double, Double)] {
                let bar = boxNode(CGFloat(w), CGFloat(h), 0.08, color: gold)
                bar.position = SCNVector3(Float(x), Float(y), 0); coil.addChildNode(bar)
            }
            coil.eulerAngles = SCNVector3(0, 0, Float(progress * 2 * Double.pi))
            coil.position = SCNVector3(-1.2, 0.6, 0)
            g.addChildNode(coil)
            let nPole = boxNode(0.3, 1.6, 0.5, color: UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1))
            nPole.position = SCNVector3(-1.2, 2.0, 0); g.addChildNode(nPole)
            let ln = labelNode("N", kind: .letter)
            ln.position = SCNVector3(-1.35, 2.0, 0.3); g.addChildNode(ln)
            let sPole = boxNode(0.3, 1.6, 0.5, color: UIColor(red: 0.3, green: 0.6, blue: 1, alpha: 1))
            sPole.position = SCNVector3(-1.2, -0.8, 0); g.addChildNode(sPole)
            let ls = labelNode("S", kind: .letter)
            ls.position = SCNVector3(-1.35, -0.8, 0.3); g.addChildNode(ls)
            var sine: [SCNVector3] = []
            for i in 0...40 {
                let ff = Double(i) / 40
                sine.append(SCNVector3(Float(0.8 + ff * 2.2), Float(0.6 + sin(ff * 2 * Double.pi) * 0.8), -0.5))
            }
            g.addChildNode(lineNode(points: sine, color: gold, name: "fx"))
            let le = labelNode("e=E_m·sin ωt　E_m=\(String(format: "%.0f", Em))V　有效值 \(String(format: "%.0f", eff))V",
                               size: 0.12, kind: .number)
            le.position = SCNVector3(0.6, 1.9, -0.5); g.addChildNode(le)
            let lf = labelNode("f=\(String(format: "%.0f", f))Hz", size: 0.12, kind: .number)
            lf.position = SCNVector3(0.6, -0.7, -0.5); g.addChildNode(lf)
        case "power":
            let (P, I) = True3D.power(U: U, R: p("R", 10))
            g.addChildNode(wireNode(points: [SCNVector3(-2.6, 1.6, 0), SCNVector3(2.6, 1.6, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(2.6, 1.6, 0), SCNVector3(2.6, -1.6, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(2.6, -1.6, 0), SCNVector3(-2.6, -1.6, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(-2.6, -1.6, 0), SCNVector3(-2.6, 1.6, 0)]))
            g.addChildNode(batteryNode(center: SCNVector3(-2.6, 0, 0),
                                       voltage: "U=\(String(format: "%.0f", U))V"))
            g.addChildNode(switchNode(center: SCNVector3(-1.7, 1.6, 0)))
            // 定值电阻（发热：红色光晕球，亮度随 P 变）
            g.addChildNode(resistorNode(center: SCNVector3(0, 1.6, 0), label: "R",
                                        value: "\(String(format: "%g", p("R", 10)))Ω"))
            let glow = sphereNode(r: CGFloat(0.2 + min(P / 30, 0.4)),
                                  color: UIColor(red: 1, green: 0.3, blue: 0.15, alpha: 1),
                                  alpha: CGFloat(0.35 + min(P / 40, 0.5)))
            glow.position = SCNVector3(0, 1.6, 0); g.addChildNode(glow)
            g.addChildNode(meterNode(center: SCNVector3(0, -1.6, 0), symbol: "A",
                                     reading: "I=\(String(format: "%.2f", I))A", frac: I / 2.0))
            g.addChildNode(meterNode(center: SCNVector3(1.6, -1.6, 0), symbol: "V",
                                     reading: "U=\(String(format: "%.0f", U))V", frac: U / 24.0))
            let lp = labelNode("P=UI=\(String(format: "%.1f", P))W（电阻发热）", size: 0.13, kind: .number)
            lp.position = SCNVector3(-1.6, 2.2, 0); g.addChildNode(lp)
            electronFlow(parent: g, corners: [
                SCNVector3(-2.6, 1.6, 0), SCNVector3(2.6, 1.6, 0),
                SCNVector3(2.6, -1.6, 0), SCNVector3(-2.6, -1.6, 0)], count: 8)
        case "current":
            let R = p("R", 10)
            let I = U / R
            g.addChildNode(wireNode(points: [SCNVector3(-2.6, 1.6, 0), SCNVector3(2.6, 1.6, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(2.6, 1.6, 0), SCNVector3(2.6, -1.6, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(2.6, -1.6, 0), SCNVector3(-2.6, -1.6, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(-2.6, -1.6, 0), SCNVector3(-2.6, 1.6, 0)]))
            g.addChildNode(batteryNode(center: SCNVector3(-2.6, 0, 0),
                                       voltage: "U=\(String(format: "%.0f", U))V"))
            g.addChildNode(switchNode(center: SCNVector3(-1.7, 1.6, 0)))
            g.addChildNode(resistorNode(center: SCNVector3(0.6, 1.6, 0), label: "R",
                                        value: "\(String(format: "%g", R))Ω"))
            g.addChildNode(meterNode(center: SCNVector3(0, -1.6, 0), symbol: "A",
                                     reading: "I=\(String(format: "%.2f", I))A", frac: I / 1.5))
            electronFlow(parent: g, corners: [
                SCNVector3(-2.6, 1.6, 0), SCNVector3(2.6, 1.6, 0),
                SCNVector3(2.6, -1.6, 0), SCNVector3(-2.6, -1.6, 0)], count: 10)
            let li = labelNode("电流：电荷定向移动（常规电流方向）", size: 0.12, kind: .other)
            li.position = SCNVector3(-2.2, 2.1, 0); g.addChildNode(li)
        default: // series
            let R1 = p("R1", 5), R2 = p("R2", 10)
            let (I, V1, V2) = True3D.seriesReadouts(U: U, R1: R1, R2: R2)
            g.addChildNode(wireNode(points: [SCNVector3(-2.6, 1.6, 0), SCNVector3(2.6, 1.6, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(2.6, 1.6, 0), SCNVector3(2.6, -1.6, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(2.6, -1.6, 0), SCNVector3(-2.6, -1.6, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(-2.6, -1.6, 0), SCNVector3(-2.6, 1.6, 0)]))
            g.addChildNode(batteryNode(center: SCNVector3(-2.6, 0, 0),
                                       voltage: "U=\(String(format: "%.0f", U))V"))
            g.addChildNode(switchNode(center: SCNVector3(-1.9, 1.6, 0)))
            g.addChildNode(resistorNode(center: SCNVector3(-0.7, 1.6, 0), label: "R₁",
                                        value: "\(String(format: "%g", R1))Ω"))
            g.addChildNode(resistorNode(center: SCNVector3(0.9, 1.6, 0), label: "R₂",
                                        value: "\(String(format: "%g", R2))Ω"))
            g.addChildNode(meterNode(center: SCNVector3(0, -1.6, 0), symbol: "A",
                                     reading: "I=\(String(format: "%.2f", I))A", frac: I / 1.5))
            // 两电压表各并联在一个电阻两端（电压按电阻分配）
            g.addChildNode(wireNode(points: [SCNVector3(-1.15, 1.6, 0), SCNVector3(-1.15, 2.35, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(-0.25, 1.6, 0), SCNVector3(-0.25, 2.35, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(-1.15, 2.35, 0), SCNVector3(-0.25, 2.35, 0)]))
            g.addChildNode(meterNode(center: SCNVector3(-0.7, 2.35, 0), symbol: "V₁",
                                     reading: "U₁=\(String(format: "%.2f", V1))V", frac: V1 / 6.0))
            g.addChildNode(wireNode(points: [SCNVector3(0.45, 1.6, 0), SCNVector3(0.45, 2.35, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(1.35, 1.6, 0), SCNVector3(1.35, 2.35, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(0.45, 2.35, 0), SCNVector3(1.35, 2.35, 0)]))
            g.addChildNode(meterNode(center: SCNVector3(0.9, 2.35, 0), symbol: "V₂",
                                     reading: "U₂=\(String(format: "%.2f", V2))V", frac: V2 / 6.0))
            electronFlow(parent: g, corners: [
                SCNVector3(-2.6, 1.6, 0), SCNVector3(2.6, 1.6, 0),
                SCNVector3(2.6, -1.6, 0), SCNVector3(-2.6, -1.6, 0)], count: 8)
        }
        _ = gold
        return g
    }

    // ---- 磁场 3D：通电直导线磁场 / 洛伦兹力 / 电磁感应（人教版必修三·选必一/二） ----
    private func buildMagnet() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let shape = model.data.shape ?? "bfield"
        switch shape {
        case "lorentz":
            // B 垂直纸面向里（× 阵列），质子沿 +x 入射，洛伦兹力指向圆心
            let v5 = p("v", 2), B = p("B", 0.5)
            let rReal = True3D.lorentzRadiusCm(v5: v5, B: B)
            let rScene = min(max(0.34 * v5 / B, 0.8), 2.5)
            let x0 = -2.6, y0 = -0.6
            let cx = x0, cy = y0 + rScene // 圆心在入射点正上方（F = qv×B，B 向里时 F 向上）
            for ix in -3...3 {
                for iy in -2...2 {
                    let cross = SCNNode()
                    cross.addChildNode(rodNode(from: SCNVector3(Float(ix) * 0.8 - 0.09, Float(iy) * 0.8 - 0.09, -0.6),
                                               to: SCNVector3(Float(ix) * 0.8 + 0.09, Float(iy) * 0.8 + 0.09, -0.6),
                                               r: 0.02, color: UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1)))
                    cross.addChildNode(rodNode(from: SCNVector3(Float(ix) * 0.8 - 0.09, Float(iy) * 0.8 + 0.09, -0.6),
                                               to: SCNVector3(Float(ix) * 0.8 + 0.09, Float(iy) * 0.8 - 0.09, -0.6),
                                               r: 0.02, color: UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1)))
                    g.addChildNode(cross)
                }
            }
            let lB = labelNode("B ×（垂直纸面向里）", size: 0.14, kind: .letter)
            lB.position = SCNVector3(-2.9, 2.3, -0.6); g.addChildNode(lB)
            // 圆形轨迹（金色发光，示意比例）+ 圆心 O
            var pts: [SCNVector3] = []
            for i in 0...72 {
                let a = Double(i) / 72 * 2 * Double.pi
                pts.append(SCNVector3(Float(cx + rScene * cos(a)), Float(cy + rScene * sin(a)), 0))
            }
            g.addChildNode(lineNode(points: pts, color: UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1),
                                  name: "fx"))
            let oc = sphereNode(r: 0.06, color: .white)
            oc.position = SCNVector3(Float(cx), Float(cy), 0); g.addChildNode(oc)
            let lo = labelNode("O", kind: .letter)
            lo.position = SCNVector3(Float(cx) + 0.15, Float(cy) + 0.15, 0); g.addChildNode(lo)
            // 粒子（进程驱动沿圆周运动）+ 速度矢量 v（切向）+ 洛伦兹力 F（指向圆心）
            let ang = -Double.pi / 2 + progress * 2 * Double.pi
            let px = cx + rScene * cos(ang), py = cy + rScene * sin(ang)
            let ball = sphereNode(r: 0.14, color: UIColor(red: 1, green: 0.36, blue: 0.36, alpha: 1))
            ball.position = SCNVector3(Float(px), Float(py), 0); g.addChildNode(ball)
            let lp = labelNode("p⁺", kind: .letter)
            lp.position = SCNVector3(Float(px) + 0.2, Float(py) + 0.2, 0); g.addChildNode(lp)
            let tx = -sin(ang), ty = cos(ang) // 切向（逆时针）
            g.addChildNode(arrowNode(from: SCNVector3(Float(px), Float(py), 0),
                                     to: SCNVector3(Float(px + tx * 0.9), Float(py + ty * 0.9), 0),
                                     color: UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)))
            let lv = labelNode("v", kind: .letter)
            lv.position = SCNVector3(Float(px + tx * 1.05), Float(py + ty * 1.05), 0)
            g.addChildNode(lv)
            g.addChildNode(arrowNode(from: SCNVector3(Float(px), Float(py), 0),
                                     to: SCNVector3(Float(cx), Float(cy), 0),
                                     color: .systemRed))
            let lf = labelNode("F（洛伦兹力）", size: 0.13, kind: .letter)
            lf.position = SCNVector3(Float((px + cx) / 2 + 0.15), Float((py + cy) / 2 + 0.15), 0)
            g.addChildNode(lf)
            let lr = labelNode("r=\(String(format: "%.2f", rReal))cm（示意比例）", size: 0.12,
                               kind: .number)
            lr.position = SCNVector3(Float(cx) - 0.9, Float(cy) - Float(rScene) - 0.5, 0)
            g.addChildNode(lr)
        case "em-induction":
            // BENCHMARK-3D phys-em-induction：条形磁铁 + 螺线管(骨架+螺旋绕组) + 导线 + 灵敏电流计
            // 磁感线带箭头穿过线圈、感应电流弧箭头随插拔翻转、电子沿导线流、E 实时读数（S=0.01m² 明示）
            let n = p("n", 100), dBdt = p("dBdt", 0.5)
            let coilArea = 0.01 // m²（100 cm²，读数面板明示，不偷换）
            let emf = n * coilArea * dBdt
            let tri = progress < 0.5 ? progress * 2 : 2 - 2 * progress
            let approaching = progress < 0.5
            let magX = -3.3 + 1.7 * tri
            let copper = UIColor(red: 0.85, green: 0.6, blue: 0.25, alpha: 1)
            let cyan = UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1)
            let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
            let bench = boxNode(7.6, 0.12, 2.2, color: UIColor(white: 0.32, alpha: 1))
            bench.position = SCNVector3(0, -1.05, 0); g.addChildNode(bench)
            let former = cylinderNode(r: 0.52, h: 1.7, color: UIColor(white: 0.9, alpha: 0.22))
            former.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
            former.position = SCNVector3(0.75, 0, 0); g.addChildNode(former)
            var helix: [SCNVector3] = []
            for i in 0...160 {
                let f = Double(i) / 160
                let a = f * 8 * 2 * Double.pi
                helix.append(SCNVector3(Float(f * 1.5), Float(0.58 * cos(a)), Float(0.58 * sin(a))))
            }
            g.addChildNode(glowTrailNode(points: helix, r: 0.032, color: copper))
            for ex in [Float(-0.05), Float(1.55)] {
                let flange = cylinderNode(r: 0.72, h: 0.07, color: UIColor(red: 0.35, green: 0.4, blue: 0.5, alpha: 1))
                flange.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
                flange.position = SCNVector3(ex, 0, 0); g.addChildNode(flange)
            }
            let lc = labelNode("线圈 n=\(String(format: "%.0f", n))匝", size: 0.13, kind: .number)
            lc.position = SCNVector3(0.15, -0.95, 0); g.addChildNode(lc)
            let dirSign: Double = approaching ? 1 : -1
            for ringX in [0.35, 0.75, 1.15] {
                let a0 = 0.6, a1 = a0 + dirSign * 1.5
                let pA = SCNVector3(Float(ringX), Float(0.72 * cos(a0)), Float(0.72 * sin(a0)))
                let pB = SCNVector3(Float(ringX), Float(0.72 * cos(a1)), Float(0.72 * sin(a1)))
                g.addChildNode(arrowNode(from: pA, to: pB, color: gold))
            }
            let li = labelNode(approaching ? "感应电流（俯视逆时针）" : "感应电流反向（俯视顺时针）",
                               size: 0.12, kind: .letter)
            li.position = SCNVector3(-0.2, 1.05, 0); g.addChildNode(li)
            let magN = boxNode(0.7, 0.5, 0.5, color: UIColor(red: 0.85, green: 0.25, blue: 0.25, alpha: 1))
            magN.position = SCNVector3(Float(magX) + 0.35, 0, 0); g.addChildNode(magN)
            let magS = boxNode(0.7, 0.5, 0.5, color: UIColor(red: 0.25, green: 0.45, blue: 0.85, alpha: 1))
            magS.position = SCNVector3(Float(magX) - 0.35, 0, 0); g.addChildNode(magS)
            let ln = labelNode("N", kind: .letter); ln.position = SCNVector3(Float(magX) + 0.55, 0.35, 0); g.addChildNode(ln)
            let ls = labelNode("S", kind: .letter); ls.position = SCNVector3(Float(magX) - 0.8, 0.35, 0); g.addChildNode(ls)
            g.addChildNode(vectorLabelNode(from: SCNVector3(Float(magX), 0.55, 0),
                to: SCNVector3(Float(magX) + (approaching ? 0.9 : -0.9), 0.55, 0),
                text: "v", color: gold))
            let lm = labelNode(approaching ? "磁铁插入 → 穿过线圈的磁通量 Φ 增大"
                                           : "磁铁拔出 → 磁通量 Φ 减小",
                               size: 0.13, kind: .other)
            lm.position = SCNVector3(Float(magX) - 1.1, 1.05, 0); g.addChildNode(lm)
            for k in 0..<5 {
                let a0 = Double(k) * 0.28 - 0.56
                var arcPts: [SCNVector3] = []
                for i in 0...16 {
                    let f = Double(i) / 16
                    arcPts.append(SCNVector3(Float(magX + 0.7 + f * 2.1),
                                             Float(a0 * (1 - f * 0.55) + sin(f * Double.pi) * a0 * 0.4),
                                             Float(a0 * 0.6 * (1 - f))))
                }
                g.addChildNode(lineNode(points: arcPts, color: cyan, name: "fx"))
                g.addChildNode(arrowNode(from: arcPts[10], to: arcPts[12], color: cyan))
            }
            let lB = labelNode("B", kind: .letter)
            lB.position = SCNVector3(Float(magX) + 1.55, 0.75, 0); g.addChildNode(lB)
            g.addChildNode(wireNode(points: [SCNVector3(1.55, 0.35, 0), SCNVector3(2.55, 0.35, 0), SCNVector3(2.55, 1.05, 0)]))
            g.addChildNode(wireNode(points: [SCNVector3(1.55, -0.35, 0), SCNVector3(2.55, -0.35, 0), SCNVector3(2.55, 0.65, 0)]))
            for i in 0..<6 {
                let f = (progress * 2 + Double(i) / 6).truncatingRemainder(dividingBy: 1)
                let ff = approaching ? f : 1 - f
                let e = sphereNode(r: 0.055, color: cyan); e.name = "fx"
                e.position = SCNVector3(Float(1.6 + ff * 0.9), 0.35, 0); g.addChildNode(e)
            }
            let le = labelNode("e⁻", size: 0.12, kind: .letter)
            le.position = SCNVector3(1.95, 0.55, 0); g.addChildNode(le)
            let deflect = (approaching ? 1.0 : -1.0) * min(max(emf / 1.0, 0), 1)
            g.addChildNode(meterNode(center: SCNVector3(2.55, 1.4, 0), symbol: "G",
                                     reading: "灵敏电流计",
                                     frac: 0.5 + 0.5 * deflect))
            for tick in -2...2 {
                let ta = Double(tick) * 0.35
                g.addChildNode(rodNode(from: SCNVector3(2.55 + Float(0.26 * sin(ta)), 1.4 + Float(0.26 * cos(ta)), 0.08),
                                       to: SCNVector3(2.55 + Float(0.32 * sin(ta)), 1.4 + Float(0.32 * cos(ta)), 0.08),
                                       r: 0.012, color: UIColor(white: 0.25, alpha: 1)))
            }
            let lE = labelNode(String(format: "E=nSΔB/Δt=%.2fV（S=0.01m²）", emf), size: 0.13, kind: .number)
            lE.position = SCNVector3(1.35, -1.35, 0); g.addChildNode(lE)
        default: // bfield：通电直导线磁场（同心圆 + 右手螺旋）
            let I = p("I", 5), rCm = p("r", 5)
            let B = True3D.wireB(I: I, rCm: rCm)
            // 直导线（竖直铜杆，电流向上）+ 电流箭头
            g.addChildNode(cylinderNode(r: 0.12, h: 4.2,
                                        color: UIColor(red: 0.85, green: 0.6, blue: 0.25, alpha: 1)))
            g.addChildNode(arrowNode(from: SCNVector3(0.35, -1.6, 0), to: SCNVector3(0.35, 1.6, 0),
                                     color: UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)))
            let li = labelNode("I（电流向上）", size: 0.13, kind: .letter)
            li.position = SCNVector3(0.55, 1.7, 0); g.addChildNode(li)
            // 同心圆磁感线（水平面 x-z 平面，俯视看为逆时针——右手螺旋：电流向上时
            // 上方看去磁场为逆时针）
            for R in [0.9, 1.6, 2.3] {
                var pts: [SCNVector3] = []
                for i in 0...48 {
                    let a = Double(i) / 48 * 2 * Double.pi
                    pts.append(SCNVector3(Float(R * cos(a)), 0, Float(R * sin(a))))
                }
                g.addChildNode(lineNode(points: pts,
                                        color: UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1)))
                // 该圆上的切向箭头（逆时针方向）
                let a = Double.pi / 4
                let px = R * cos(a), pz = R * sin(a)
                let tx = -sin(a), tz = cos(a)
                g.addChildNode(arrowNode(from: SCNVector3(Float(px), 0, Float(pz)),
                                         to: SCNVector3(Float(px + tx * 0.45), 0,
                                                      Float(pz + tz * 0.45)),
                                         color: UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1)))
            }
            // 探点：距导线 r 处的磁场（切向箭头 + 读数）
            let rr = 0.45 + rCm / 100 * 9.0 // r=1…10cm → 场景 0.54…1.35
            let probe = sphereNode(r: 0.09, color: .white)
            probe.position = SCNVector3(Float(rr), 0, 0); g.addChildNode(probe)
            g.addChildNode(arrowNode(from: SCNVector3(Float(rr), 0, 0),
                                     to: SCNVector3(Float(rr), 0, 0.8),
                                     color: UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)))
            let lb = labelNode("B=\(String(format: "%.1f", B))μT", size: 0.13, kind: .number)
            lb.position = SCNVector3(Float(rr) + 0.2, 0.3, 0.6); g.addChildNode(lb)
            let lr2 = labelNode("r=\(String(format: "%.0f", rCm))cm", size: 0.12, kind: .number)
            lr2.position = SCNVector3(Float(rr / 2) - 0.2, 0.15, 0.35); g.addChildNode(lr2)
        }
        return g
    }


    // ---- 透镜与折射 3D：凹透镜成像 / 折射定律（人教版选必一 4.1 光的折射） ----
    private func buildLens() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let shape = model.data.shape ?? "concave"
        let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
        let blue = UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1)
        if shape == "refraction" {
            // 两种介质分界面（空气在上、玻璃在下）+ 入射/折射光线 + 法线
            let theta1 = p("theta", 30), n = p("n", 1.5)
            let (theta2, crit) = True3D.refraction(theta1Deg: theta1, n: n)
            // 玻璃半空间（半透明蓝）+ 界面线
            let glass = boxNode(6.4, 1.7, 0.1, color: UIColor(red: 0.3, green: 0.6, blue: 0.9, alpha: 1),
                                alpha: 0.35)
            glass.position = SCNVector3(0, -0.85, 0); g.addChildNode(glass)
            g.addChildNode(lineNode(points: [SCNVector3(-3.2, 0, 0), SCNVector3(3.2, 0, 0)],
                                    color: .white))
            // 法线（竖直虚线感：半透明细杆）
            g.addChildNode(rodNode(from: SCNVector3(0, 2.4, 0), to: SCNVector3(0, -1.6, 0),
                                   r: 0.015, color: UIColor(white: 1, alpha: 0.45)))
            let ln = labelNode("法线", size: 0.12, kind: .other)
            ln.position = SCNVector3(0.15, 2.2, 0); g.addChildNode(ln)
            let t1 = theta1 * Double.pi / 180, t2 = theta2 * Double.pi / 180
            let inStart = SCNVector3(Float(-2.2 * sin(t1)), Float(2.2 * cos(t1)), 0)
            let outEnd = SCNVector3(Float(2.0 * sin(t2)), Float(-2.0 * cos(t2)), 0)
            g.addChildNode(arrowNode(from: inStart, to: SCNVector3(0, 0, 0), color: gold,
                                     name: nil))
            g.addChildNode(arrowNode(from: SCNVector3(0, 0, 0), to: outEnd,
                                     color: UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1),
                                     name: nil))
            // 角度弧（半径 0.7）+ 角度标注
            var arc1: [SCNVector3] = []
            for i in 0...12 {
                let a = Double(i) / 12 * t1
                arc1.append(SCNVector3(Float(-0.7 * sin(a)), Float(0.7 * cos(a)), 0))
            }
            g.addChildNode(lineNode(points: arc1, color: gold))
            var arc2: [SCNVector3] = []
            for i in 0...12 {
                let a = Double(i) / 12 * t2
                arc2.append(SCNVector3(Float(0.7 * sin(a)), Float(-0.7 * cos(a)), 0))
            }
            g.addChildNode(lineNode(points: arc2,
                                    color: UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1)))
            let l1 = labelNode("θ₁=\(String(format: "%.0f", theta1))°", size: 0.13, kind: .number)
            l1.position = SCNVector3(-1.25, 1.35, 0); g.addChildNode(l1)
            let l2 = labelNode("θ₂=\(String(format: "%.1f", theta2))°", size: 0.13, kind: .number)
            l2.position = SCNVector3(1.05, -1.15, 0); g.addChildNode(l2)
            let la = labelNode("空气 n=1", size: 0.12, kind: .other)
            la.position = SCNVector3(-2.7, 1.9, 0); g.addChildNode(la)
            let lg = labelNode("玻璃 n=\(String(format: "%g", n))", size: 0.12, kind: .other)
            lg.position = SCNVector3(-2.7, -1.35, 0); g.addChildNode(lg)
            let lc = labelNode("临界角 C=\(String(format: "%.1f", crit))°", size: 0.12, kind: .number)
            lc.position = SCNVector3(1.3, 1.9, 0); g.addChildNode(lc)
            return g
        }
        if shape == "lens" {
            // 凸透镜成像：双凸透镜 + 蜡烛 + 光屏实像，像高按成像公式算
            let f = p("f", 10), u = p("u", 30)
            let (v, m) = True3D.convexImage(f: f, u: u)
            let sc: CGFloat = 0.07
            let uS = CGFloat(u) * sc, fS = CGFloat(f) * sc, vS = CGFloat(v) * sc
            let objH: CGFloat = 0.9
            g.addChildNode(lineNode(points: [SCNVector3(-3.4, 0, 0), SCNVector3(3.4, 0, 0)],
                                    color: .lightGray))
            // 双凸透镜（两段圆弧挤出）
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 0, y: -1.4))
            path.addQuadCurve(to: CGPoint(x: 0, y: 1.4), controlPoint: CGPoint(x: 0.35, y: 0))
            path.addQuadCurve(to: CGPoint(x: 0, y: -1.4), controlPoint: CGPoint(x: -0.35, y: 0))
            path.close()
            let lensShape = SCNShape(path: path, extrusionDepth: 0.3)
            lensShape.firstMaterial = mat(UIColor(red: 0.62, green: 0.84, blue: 0.91, alpha: 1),
                                          roughness: 0.15, metalness: 0.05, alpha: 0.55)
            let lensNode = SCNNode(geometry: lensShape)
            lensNode.position = SCNVector3(0, 0, -0.15)
            g.addChildNode(lensNode)
            for (fx, name) in [(-fS, "F"), (fS, "F′"), (-2 * fS, "2F"), (2 * fS, "2F′")] {
                let tick = boxNode(0.02, 0.22, 0.02, color: .white)
                tick.position = SCNVector3(Float(fx), 0, 0); g.addChildNode(tick)
                let lf = labelNode(name, kind: .letter)
                lf.position = SCNVector3(Float(fx) - 0.06, -0.35, 0); g.addChildNode(lf)
            }
            let candle = cylinderNode(r: 0.09, h: objH, color: UIColor(white: 0.95, alpha: 1))
            candle.position = SCNVector3(Float(-uS), Float(objH / 2), 0); g.addChildNode(candle)
            let flame = sphereNode(r: 0.09, color: UIColor(red: 1, green: 0.6, blue: 0.15, alpha: 1))
            flame.position = SCNVector3(Float(-uS), Float(objH + 0.1), 0); g.addChildNode(flame)
            let imgH = objH * CGFloat(m)
            let img = cylinderNode(r: 0.07, h: imgH, color: UIColor(red: 1, green: 0.6, blue: 0.3, alpha: 1))
            img.position = SCNVector3(Float(vS), Float(imgH / 2), 0); g.addChildNode(img)
            let li = labelNode("实像（倒立缩小）", size: 0.12, kind: .other)
            li.position = SCNVector3(Float(vS) - 0.5, Float(imgH + 0.25), 0); g.addChildNode(li)
            let topY = Float(objH)
            // ① 平行光线 → 过像方焦点 F′；② 过光心 O 直进；③ 过物方焦点 F → 平行射出
            g.addChildNode(lineNode(points: [SCNVector3(Float(-uS), topY, 0), SCNVector3(0, topY, 0)], color: gold))
            let slope1 = (0 - topY) / (Float(fS) - 0)
            g.addChildNode(arrowNode(from: SCNVector3(0, topY, 0),
                                     to: SCNVector3(2.6, topY + slope1 * 2.6, 0), color: gold, name: nil))
            let slope3 = (0 - topY) / (0 - Float(-uS))
            g.addChildNode(arrowNode(from: SCNVector3(Float(-uS), topY, 0),
                                     to: SCNVector3(2.6, Float(topY) + slope3 * (2.6 + Float(uS)), 0),
                                     color: gold, name: nil))
            let yAtLens = topY + (0 - topY) / (Float(uS) + Float(fS)) * Float(uS)
            g.addChildNode(lineNode(points: [SCNVector3(Float(-uS), topY, 0), SCNVector3(0, yAtLens, 0)], color: gold))
            g.addChildNode(arrowNode(from: SCNVector3(0, yAtLens, 0), to: SCNVector3(2.6, yAtLens, 0), color: gold, name: nil))
            let lu = labelNode("u=\(String(format: "%.0f", u))cm　v=\(String(format: "%.1f", v))cm　m=\(String(format: "%.2f", m))",
                               size: 0.12, kind: .number)
            lu.position = SCNVector3(-2.6, -0.7, 0); g.addChildNode(lu)
            return g
        }
        if shape == "reflection" {
            // 平面镜反射：镜面 + 法线 + 入射/反射光线 + 物像对称虚线
            let theta = p("theta", 45)
            let t = theta * Double.pi / 180
            let mirror = boxNode(0.1, 3.2, 1.2, color: UIColor(red: 0.75, green: 0.8, blue: 0.85, alpha: 1))
            mirror.position = SCNVector3(0, 0.6, 0); g.addChildNode(mirror)
            let lm = labelNode("平面镜", size: 0.12, kind: .other)
            lm.position = SCNVector3(-0.1, 2.4, 0); g.addChildNode(lm)
            g.addChildNode(rodNode(from: SCNVector3(-2.2, 0.6, 0), to: SCNVector3(2.2, 0.6, 0),
                                   r: 0.015, color: UIColor(white: 1, alpha: 0.45)))
            let ln = labelNode("法线", size: 0.12, kind: .other)
            ln.position = SCNVector3(0.15, 0.75, 0); g.addChildNode(ln)
            let inStart = SCNVector3(Float(-2.0 * sin(t)), Float(0.6 + 2.0 * cos(t)), 0)
            g.addChildNode(arrowNode(from: inStart, to: SCNVector3(0, 0.6, 0), color: gold, name: nil))
            let outEnd = SCNVector3(Float(2.0 * sin(t)), Float(0.6 + 2.0 * cos(t)), 0)
            g.addChildNode(arrowNode(from: SCNVector3(0, 0.6, 0), to: outEnd,
                                     color: UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1), name: nil))
            // 物与像（镜后虚像，虚线）
            let obj = cylinderNode(r: 0.09, h: 0.9, color: UIColor(white: 0.95, alpha: 1))
            obj.position = SCNVector3(-1.2, 1.05, 0); g.addChildNode(obj)
            let lo = labelNode("物", size: 0.12, kind: .letter)
            lo.position = SCNVector3(-1.35, 1.65, 0); g.addChildNode(lo)
            let img = cylinderNode(r: 0.07, h: 0.9, color: UIColor(red: 1, green: 0.6, blue: 0.3, alpha: 1), alpha: 0.5)
            img.position = SCNVector3(1.2, 1.05, 0); g.addChildNode(img)
            let li = labelNode("像（虚像，对称）", size: 0.12, kind: .other)
            li.position = SCNVector3(0.8, 1.65, 0); g.addChildNode(li)
            g.addChildNode(rodNode(from: SCNVector3(-1.2, 0.6, 0), to: SCNVector3(1.2, 0.6, 0),
                                   r: 0.012, color: UIColor(white: 1, alpha: 0.45)))
            let la = labelNode("θ入=θ反=\(String(format: "%.0f", theta))°", size: 0.13, kind: .number)
            la.position = SCNVector3(-2.2, -0.7, 0); g.addChildNode(la)
            return g
        }
        if shape == "total-reflection" {
            // 全反射：半圆形玻璃砖，光从玻璃射向空气
            let n = p("n", 1.5), theta = p("theta", 50)
            let (_, crit) = True3D.refraction(theta1Deg: theta, n: n)
            let total = theta >= crit
            let t = theta * Double.pi / 180
            // 半圆玻璃砖（半透明半圆柱：与下方弧线同口径的上半圆，UIBezierPath 折线描出，
            // SCNCylinder 没有 topRadius/bottomRadius 初始化器，不能当截锥用）
            let domePath = UIBezierPath()
            domePath.move(to: CGPoint(x: 1.6, y: 0))
            for i in 1...24 {
                let a = Double(i) / 24 * Double.pi
                domePath.addLine(to: CGPoint(x: 1.6 * cos(a), y: 1.6 * sin(a)))
            }
            domePath.close()
            let domeShape = SCNShape(path: domePath, extrusionDepth: 0.1)
            domeShape.firstMaterial = mat(UIColor(red: 0.3, green: 0.6, blue: 0.9, alpha: 1), alpha: 0.35)
            let dome = SCNNode(geometry: domeShape)
            dome.position = SCNVector3(0, 0, -0.05); g.addChildNode(dome)
            var arc: [SCNVector3] = []
            for i in 0...24 {
                let a = Double(i) / 24 * Double.pi
                arc.append(SCNVector3(Float(1.6 * cos(a)), Float(1.6 * sin(a)), 0))
            }
            g.addChildNode(lineNode(points: arc, color: blue, name: nil))
            let lg = labelNode("玻璃 n=\(String(format: "%g", n))", size: 0.12, kind: .other)
            lg.position = SCNVector3(-1.5, 1.0, 0); g.addChildNode(lg)
            let la = labelNode("空气", size: 0.12, kind: .other)
            la.position = SCNVector3(-1.5, -0.6, 0); g.addChildNode(la)
            // 入射光线（从圆心向界面）
            g.addChildNode(arrowNode(from: SCNVector3(0, 0, 0),
                                     to: SCNVector3(Float(1.6 * sin(t)), Float(1.6 * cos(t)), 0),
                                     color: gold, name: nil))
            if total {
                // 全反射：只有反射光
                g.addChildNode(arrowNode(from: SCNVector3(Float(1.6 * sin(t)), Float(1.6 * cos(t)), 0),
                                         to: SCNVector3(Float(1.6 * sin(t) + 1.4 * sin(t)), Float(1.6 * cos(t) - 1.4 * cos(t)), 0),
                                         color: UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1), name: nil))
                let lT = labelNode("θ≥C，全反射（无折射光）", size: 0.12, kind: .other)
                lT.position = SCNVector3(-1.8, 2.0, 0); g.addChildNode(lT)
            } else {
                let (t2, _) = True3D.refraction(theta1Deg: theta, n: n)
                let t2r = t2 * Double.pi / 180
                g.addChildNode(arrowNode(from: SCNVector3(Float(1.6 * sin(t)), Float(1.6 * cos(t)), 0),
                                         to: SCNVector3(Float(1.6 * sin(t) + 1.4 * sin(t2r)), Float(1.6 * cos(t) + 1.4 * cos(t2r)), 0),
                                         color: UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1), name: nil))
                let lR = labelNode("θ<C：有折射光，θ₂=\(String(format: "%.1f", t2))°", size: 0.12, kind: .number)
                lR.position = SCNVector3(-1.8, 2.0, 0); g.addChildNode(lR)
            }
            let lc = labelNode("临界角 C=\(String(format: "%.1f", crit))°", size: 0.13, kind: .number)
            lc.position = SCNVector3(-1.8, -1.0, 0); g.addChildNode(lc)
            return g
        }
        if shape == "photoelectric" {
            // 光电效应：光电管（阴极/阳极）+ 电流表 + 入射光
            let nu = p("nu", 8), W = p("W", 2)
            let ek = True3D.photoEk(nu14: nu, W_eV: W)
            let hasCurrent = ek > 0
            // 光电管玻璃壳
            let tube = cylinderNode(r: 0.9, h: 2.4, color: UIColor(red: 0.6, green: 0.8, blue: 0.9, alpha: 1), alpha: 0.18)
            tube.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
            tube.position = SCNVector3(0, 0.6, 0); g.addChildNode(tube)
            let cathode = boxNode(0.1, 1.2, 1.2, color: UIColor(red: 0.85, green: 0.5, blue: 0.2, alpha: 1))
            cathode.position = SCNVector3(-1.0, 0.6, 0); g.addChildNode(cathode)
            let lk = labelNode("阴极 K", size: 0.12, kind: .letter)
            lk.position = SCNVector3(-1.3, 1.5, 0); g.addChildNode(lk)
            let anode = boxNode(0.1, 1.2, 1.2, color: UIColor(red: 0.7, green: 0.72, blue: 0.75, alpha: 1))
            anode.position = SCNVector3(1.0, 0.6, 0); g.addChildNode(anode)
            let la = labelNode("阳极 A", size: 0.12, kind: .letter)
            la.position = SCNVector3(0.85, 1.5, 0); g.addChildNode(la)
            // 入射光（金色箭头）+ 光电子（有电流时才有）
            for i in 0..<3 {
                g.addChildNode(arrowNode(from: SCNVector3(-2.6, Float(0.2 + Double(i) * 0.4), 0),
                                         to: SCNVector3(-1.1, Float(0.2 + Double(i) * 0.4), 0),
                                         color: gold, name: nil))
            }
            let ll = labelNode("入射光 ν=\(String(format: "%.1f", nu))×10¹⁴Hz", size: 0.12, kind: .number)
            ll.position = SCNVector3(-2.9, 1.7, 0); g.addChildNode(ll)
            if hasCurrent {
                for i in 0..<5 {
                    let f = progress * 0.6 + Double(i) / 5
                    let dot = sphereNode(r: 0.06, color: UIColor(red: 0.3, green: 0.6, blue: 1, alpha: 1))
                    dot.position = SCNVector3(Float(-0.9 + f.truncatingRemainder(dividingBy: 1) * 1.8), 0.6, 0)
                    g.addChildNode(dot)
                }
                let le = labelNode("e⁻", size: 0.12, kind: .letter)
                le.position = SCNVector3(0.3, 0.9, 0); g.addChildNode(le)
            }
            let lek = labelNode(hasCurrent
                ? "E_k=hν−W₀=\(String(format: "%.2f", ek))eV，有光电流"
                : "hν<W₀，无光电子（截止频率以下）", size: 0.12, kind: .number)
            lek.position = SCNVector3(-1.8, -0.9, 0); g.addChildNode(lek)
            return g
        }
        // 凹透镜成像：边缘厚、中间薄（双凹）；像恒为正立缩小虚像（物在同侧）
        let fAbs = p("f", 10), u = p("u", 20)
        let (v, m) = True3D.concaveImage(fAbs: fAbs, u: u)
        let sc: CGFloat = 0.09 // 1 cm = 0.09 场景单位
        let uS = CGFloat(u) * sc, fS = CGFloat(fAbs) * sc, vS = CGFloat(abs(v)) * sc
        let objH: CGFloat = 0.9
        // 主光轴
        g.addChildNode(lineNode(points: [SCNVector3(-3.4, 0, 0), SCNVector3(3.4, 0, 0)],
                                color: .lightGray))
        // 凹透镜体（双凹轮廓挤出：中心厚 0.06、边缘厚 0.30，高 ±1.4）
        let path = UIBezierPath()
        path.move(to: CGPoint(x: -0.15, y: -1.4))
        path.addQuadCurve(to: CGPoint(x: -0.15, y: 1.4),
                          controlPoint: CGPoint(x: 0.03, y: 0))
        path.addLine(to: CGPoint(x: 0.15, y: 1.4))
        path.addQuadCurve(to: CGPoint(x: 0.15, y: -1.4),
                          controlPoint: CGPoint(x: -0.03, y: 0))
        path.close()
        let lensShape = SCNShape(path: path, extrusionDepth: 0.3)
        lensShape.firstMaterial = mat(UIColor(red: 0.62, green: 0.84, blue: 0.91, alpha: 1),
                                      roughness: 0.15, metalness: 0.05, alpha: 0.55)
        let lensNode = SCNNode(geometry: lensShape)
        lensNode.position = SCNVector3(0, 0, -0.15)
        g.addChildNode(lensNode)
        let lo = labelNode("O", kind: .letter)
        lo.position = SCNVector3(0.18, 0.18, 0); g.addChildNode(lo)
        // 焦点 F（物方）与 F′（像方）刻度
        for (fx, name) in [(-fS, "F"), (fS, "F′")] {
            let tick = boxNode(0.02, 0.22, 0.02, color: .white)
            tick.position = SCNVector3(Float(fx), 0, 0); g.addChildNode(tick)
            let lf = labelNode(name, kind: .letter)
            lf.position = SCNVector3(Float(fx) - 0.06, -0.35, 0); g.addChildNode(lf)
        }
        // 物：蜡烛（圆柱 + 火焰）+ 虚像（半透明、缩小、正立，同侧）
        let candle = cylinderNode(r: 0.09, h: objH, color: UIColor(white: 0.95, alpha: 1))
        candle.position = SCNVector3(Float(-uS), Float(objH) / 2, 0); g.addChildNode(candle)
        let flame = sphereNode(r: 0.09, color: UIColor(red: 1, green: 0.6, blue: 0.15, alpha: 1))
        flame.position = SCNVector3(Float(-uS), Float(objH) + 0.1, 0); g.addChildNode(flame)
        let imgH = objH * CGFloat(m)
        let img = cylinderNode(r: 0.07, h: imgH,
                               color: UIColor(red: 1, green: 0.6, blue: 0.3, alpha: 1), alpha: 0.55)
        img.position = SCNVector3(Float(-vS), Float(imgH) / 2, 0); g.addChildNode(img)
        let li = labelNode("虚像（正立缩小）", size: 0.12, kind: .other)
        li.position = SCNVector3(Float(-vS) - 0.55, Float(imgH) + 0.25, 0); g.addChildNode(li)
        // 三条特殊光线：① 平行光 → 折射后反向延长线过物方焦点 F；
        // ② 射向像方焦点 F′ → 折射后平行；③ 过光心 O 直进
        let topY = Float(objH)
        // ①
        g.addChildNode(lineNode(points: [SCNVector3(Float(-uS), topY, 0), SCNVector3(0, topY, 0)],
                                color: gold))
        let slope1 = (topY - 0) / (0 - Float(-fS)) // 从 (0, topY) 背向 F 的发散方向
        let end1 = SCNVector3(2.6, topY + slope1 * 2.6, 0)
        g.addChildNode(arrowNode(from: SCNVector3(0, topY, 0), to: end1, color: gold,
                                 name: nil))
        g.addChildNode(rodNode(from: SCNVector3(0, topY, 0), to: SCNVector3(Float(-fS), 0, 0),
                               r: 0.012, color: UIColor(white: 1, alpha: 0.45)))
        // ②
        let yAtLens = topY + (0 - topY) / (Float(fS) + Float(uS)) * Float(uS)
        g.addChildNode(lineNode(points: [SCNVector3(Float(-uS), topY, 0),
                                         SCNVector3(0, yAtLens, 0)], color: gold))
        g.addChildNode(arrowNode(from: SCNVector3(0, yAtLens, 0),
                                 to: SCNVector3(2.6, yAtLens, 0), color: gold, name: nil))
        // ③
        let slope3 = (0 - topY) / (0 - Float(-uS))
        g.addChildNode(arrowNode(from: SCNVector3(Float(-uS), topY, 0),
                                 to: SCNVector3(2.6, Float(topY) + slope3 * (2.6 + Float(uS)), 0),
                                 color: gold, name: nil))
        let lu = labelNode("u=\(String(format: "%.0f", u))cm", size: 0.12, kind: .number)
        lu.position = SCNVector3(Float(-uS), -0.55, 0); g.addChildNode(lu)
        let lv = labelNode("|v|=\(String(format: "%.1f", abs(v)))cm", size: 0.12, kind: .number)
        lv.position = SCNVector3(Float(-vS) - 0.3, -0.55, 0); g.addChildNode(lv)
        return g
    }

    // ---- 自由落体 3D：竖直下落 + 高度标尺 + g 标注（人教版必修一 2.4） ----
    private func buildDrop() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let h = p("h", 20), gAcc = p("g", 9.8)
        let (tTotal, vLand) = True3D.freefall(h: h, g: gAcc)
        let sc = 3.2 / max(h, 1) // 场景高度 3.2 对应 h 米
        // 标尺（左）+ 地面
        let ruler = boxNode(0.28, CGFloat(3.2), 0.1, color: UIColor(red: 0.05, green: 0.08, blue: 0.11, alpha: 1))
        ruler.position = SCNVector3(-1.3, 1.6, 0); g.addChildNode(ruler)
        let meters = Int(h)
        for k in 0...meters {
            let y = CGFloat(k) * CGFloat(sc)
            let tick = boxNode(0.3, 0.02, 0.12, color: .white)
            tick.position = SCNVector3(-1.3, y, 0); g.addChildNode(tick)
            if k % 5 == 0 || k == meters {
                let num = labelNode("\(k)m", size: 0.11, color: .lightGray, kind: .number)
                num.position = SCNVector3(-1.85, y, 0); g.addChildNode(num)
            }
        }
        g.addChildNode(boxNode(4.4, 0.1, 1.6, color: UIColor(red: 0.16, green: 0.22, blue: 0.26, alpha: 1)))
        g.childNodes.last?.position = SCNVector3(0.4, -0.05, 0)
        // 下落轨迹（虚线感：等距小点）+ 小球（进程驱动：y = h − ½gt²）
        let t = progress * tTotal
        let yNow = max(h - 0.5 * gAcc * t * t, 0)
        let vNow = gAcc * t
        let nDots = 12
        for i in 0..<nDots {
            let ti = Double(i) / Double(nDots) * tTotal
            let yi = max(h - 0.5 * gAcc * ti * ti, 0)
            let dot = sphereNode(r: 0.045, color: UIColor(white: 1, alpha: 0.5))
            dot.position = SCNVector3(0.4, Float(yi * sc), 0)
            g.addChildNode(dot)
        }
        let ball = sphereNode(r: 0.16, color: UIColor(red: 1, green: 0.55, blue: 0.25, alpha: 1))
        ball.position = SCNVector3(0.4, Float(yNow * sc), 0); g.addChildNode(ball)
        // 轨迹留痕（金色竖线，从起点到当前球位）
        g.addChildNode(lineNode(points: [SCNVector3(0.4, Float(h * sc), 0),
                                         SCNVector3(0.4, Float(yNow * sc), 0)],
                                color: UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1),
                                name: "fx"))
        let lv = labelNode("v=\(String(format: "%.1f", vNow))m/s", size: 0.13, kind: .number)
        lv.position = SCNVector3(0.75, Float(yNow * sc) + 0.25, 0); g.addChildNode(lv)
        let lt = labelNode("t=\(String(format: "%.2f", t))s", size: 0.13, kind: .number)
        lt.position = SCNVector3(0.75, Float(yNow * sc) - 0.25, 0); g.addChildNode(lt)
        let lh = labelNode("h=\(String(format: "%.0f", h))m　g=\(String(format: "%g", gAcc))m/s²",
                           size: 0.13, kind: .number)
        lh.position = SCNVector3(-0.6, 3.45, 0); g.addChildNode(lh)
        if progress >= 0.999 {
            let ll = labelNode("落地速度 \(String(format: "%.1f", vLand))m/s", size: 0.13, kind: .number)
            ll.position = SCNVector3(0.75, 0.35, 0); g.addChildNode(ll)
        }
        return g
    }

    // ---- 点电荷电场 3D：+Q 径向电场线 + 试探电荷（复核报告唯一"通过"项，原样迁移） ----
    private func buildEfield() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let shape = model.data.shape ?? ""
        if shape == "efield-lines" {
            // 电场线：电荷符号生效（+Q 向外辐射、−Q 向内收敛）+ 等势面同心圆
            let Q = p("Q", 2), r = p("r", 0.5)
            let positive = Q >= 0
            let E = True3D.pointE(Q_uC: abs(Q), r: r)
            let qBall = sphereNode(r: 0.3, color: positive
                ? UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1)
                : UIColor(red: 0.3, green: 0.6, blue: 1, alpha: 1))
            g.addChildNode(qBall)
            let lq = labelNode(positive ? "+Q" : "−Q", kind: .letter)
            lq.position = SCNVector3(0.42, 0.3, 0); g.addChildNode(lq)
            let dirs: [(Double, Double, Double)] = [
                (1, 0, 0), (0.5, 0.866, 0), (-0.5, 0.866, 0), (-1, 0, 0),
                (-0.5, -0.866, 0), (0.5, -0.866, 0), (0, 0, 1), (0, 0, -1)]
            for (dx, dy, dz) in dirs {
                let a = SCNVector3(Float(dx * 0.45), Float(dy * 0.45), Float(dz * 0.45))
                let b = SCNVector3(Float(dx * 2.1), Float(dy * 2.1), Float(dz * 2.1))
                // +Q：箭头向外；−Q：箭头向内
                let (from, to) = positive ? (a, b) : (b, a)
                g.addChildNode(arrowNode(from: from, to: to,
                                         color: positive
                                            ? UIColor(red: 1, green: 0.4, blue: 0.4, alpha: 1)
                                            : UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1),
                                         name: nil))
            }
            for R in [1.2, 2.0] {
                var pts: [SCNVector3] = []
                for i in 0...48 {
                    let a = Double(i) / 48 * 2 * Double.pi
                    pts.append(SCNVector3(Float(R * cos(a)), Float(R * sin(a)), 0))
                }
                g.addChildNode(lineNode(points: pts,
                                        color: UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 0.5)))
            }
            let le = labelNode("E=\(String(format: "%.0f", E))kV/m", size: 0.13, kind: .number)
            le.position = SCNVector3(-1.2, 2.4, 0); g.addChildNode(le)
            let ld = labelNode(positive ? "+Q 电场线向外辐射" : "−Q 电场线向内收敛",
                               size: 0.12, kind: .other)
            ld.position = SCNVector3(-1.2, -2.4, 0); g.addChildNode(ld)
            return g
        }
        let Q = p("Q", 2), r = p("r", 0.5)
        let E = True3D.pointE(Q_uC: Q, r: r)
        // 中心 +Q
        let qBall = sphereNode(r: 0.3, color: UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1))
        g.addChildNode(qBall)
        let lq = labelNode("+Q", kind: .letter)
        lq.position = SCNVector3(0.42, 0.3, 0); g.addChildNode(lq)
        // 径向电场线（8 个方向，x-y 平面 6 支 + z 轴 2 支）+ 箭头（向外辐射）
        let dirs: [(Double, Double, Double)] = [
            (1, 0, 0), (0.5, 0.866, 0), (-0.5, 0.866, 0), (-1, 0, 0),
            (-0.5, -0.866, 0), (0.5, -0.866, 0), (0, 0, 1), (0, 0, -1)]
        for (dx, dy, dz) in dirs {
            let a = SCNVector3(Float(dx * 0.45), Float(dy * 0.45), Float(dz * 0.45))
            let b = SCNVector3(Float(dx * 2.1), Float(dy * 2.1), Float(dz * 2.1))
            g.addChildNode(arrowNode(from: a, to: b,
                                     color: UIColor(red: 1, green: 0.4, blue: 0.4, alpha: 1),
                                     name: nil))
        }
        // 等势面（两个同心圆环，示意）
        for R in [1.2, 2.0] {
            var pts: [SCNVector3] = []
            for i in 0...48 {
                let a = Double(i) / 48 * 2 * Double.pi
                pts.append(SCNVector3(Float(R * cos(a)), Float(R * sin(a)), 0))
            }
            g.addChildNode(lineNode(points: pts,
                                    color: UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 0.5)))
        }
        // 试探电荷 q₀（距中心 r 米 → 场景 0.9 + r·1.4）+ 该点场强矢量
        let rS = 0.9 + r * 1.4
        let probe = sphereNode(r: 0.12, color: UIColor(red: 0.3, green: 0.6, blue: 1, alpha: 1))
        probe.position = SCNVector3(Float(rS), 0, 0); g.addChildNode(probe)
        let lq0 = labelNode("q₀", kind: .letter)
        lq0.position = SCNVector3(Float(rS) + 0.15, 0.2, 0); g.addChildNode(lq0)
        let eLen = min(max(E / 50, 0.4), 1.2)
        g.addChildNode(arrowNode(from: SCNVector3(Float(rS), 0, 0),
                                 to: SCNVector3(Float(rS + eLen), 0, 0),
                                 color: UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1),
                                 name: nil))
        let le = labelNode("E=\(String(format: "%.0f", E))kV/m", size: 0.13, kind: .number)
        le.position = SCNVector3(Float(rS) + 0.1, 0.45, 0); g.addChildNode(le)
        let lr = labelNode("r=\(String(format: "%g", r))m", size: 0.12, kind: .number)
        lr.position = SCNVector3(Float(rS / 2) - 0.2, 0.2, 0); g.addChildNode(lr)
        return g
    }

    // ---- 轨道 3D：牛顿第二定律 / 匀变速 / 摩擦力 / 动量定理 / 胡克定律 / 机械能守恒 ----
    private func buildTrack() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let shape = model.data.shape ?? "newton"
        let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
        let steel = UIColor(red: 0.75, green: 0.78, blue: 0.82, alpha: 1)
        // 水平轨道（长 6.4）+ 地面 + 刻度标尺
        let rail = boxNode(6.4, 0.12, 0.7, color: UIColor(red: 0.16, green: 0.22, blue: 0.26, alpha: 1))
        rail.position = SCNVector3(0, 0.06, 0); g.addChildNode(rail)
        for k in stride(from: -3.0, through: 3.0, by: 1.0) {
            let tick = boxNode(0.03, 0.16, 0.72, color: .white)
            tick.position = SCNVector3(Float(k), 0.14, 0); g.addChildNode(tick)
            let ln = labelNode("\(Int(k + 3))m", size: 0.1, color: .lightGray, kind: .number)
            ln.position = SCNVector3(Float(k) - 0.12, -0.35, 0.4); g.addChildNode(ln)
        }
        func cart(x: Float, rough: Bool = false) -> SCNNode {
            let c = SCNNode()
            let body = boxNode(0.7, 0.4, 0.6, color: UIColor(red: 0.2, green: 0.55, blue: 0.85, alpha: 1))
            body.position = SCNVector3(0, 0.32, 0); c.addChildNode(body)
            for (wx, wz) in [(-0.22, 0.31), (0.22, 0.31), (-0.22, -0.31), (0.22, -0.31)] {
                let w = sphereNode(r: 0.09, color: UIColor(white: 0.15, alpha: 1))
                w.position = SCNVector3(Float(wx), 0.12, Float(wz)); c.addChildNode(w)
            }
            if rough { // 粗糙面：颗粒纹理（小凸点）
                for i in 0..<8 {
                    let dot = sphereNode(r: 0.035, color: UIColor(red: 0.6, green: 0.5, blue: 0.35, alpha: 1))
                    dot.position = SCNVector3(Float(-0.3 + Double(i % 4) * 0.2), 0.13, Float(i < 4 ? 0.36 : -0.36))
                    c.addChildNode(dot)
                }
            }
            c.position = SCNVector3(x, 0, 0)
            return c
        }
        switch shape {
        case "uacc":
            let v0 = p("v0", 2), a = p("a", 2)
            let t = progress * 4
            let (v, x) = True3D.uacc(v0: v0, a: a, t: t)
            let xS = Float(-2.8 + min(x, 5.6))
            g.addChildNode(cart(x: xS))
            g.addChildNode(arrowNode(from: SCNVector3(xS, 0.55, 0),
                                     to: SCNVector3(xS + Float(min(v * 0.25, 1.2)), 0.55, 0),
                                     color: gold))
            let lv = labelNode("v=\(String(format: "%.1f", v))m/s", size: 0.13, kind: .number)
            lv.position = SCNVector3(xS + 0.1, 0.85, 0); g.addChildNode(lv)
            // 打点计时器纸带：点迹间距均匀增大 + v-t 图（右上）
            for i in 0...10 {
                let ti = Double(i) * 0.4
                let xi = v0 * ti + 0.5 * a * ti * ti
                let dot = sphereNode(r: 0.04, color: UIColor(white: 1, alpha: 0.7))
                dot.position = SCNVector3(Float(-2.8 + min(xi, 5.6)), 0.02, -0.45)
                g.addChildNode(dot)
            }
            var vt: [SCNVector3] = []
            for i in 0...20 {
                let ti = Double(i) / 20 * 4
                vt.append(SCNVector3(Float(1.6 + ti * 0.28), Float(1.6 + (v0 + a * ti) * 0.18), -0.8))
            }
            g.addChildNode(lineNode(points: vt, color: gold, name: "fx"))
            let lvt = labelNode("v-t 图（斜率=a）", size: 0.11, kind: .other)
            lvt.position = SCNVector3(1.6, 2.6, -0.8); g.addChildNode(lvt)
        case "friction":
            let F = p("F", 8), mu = p("mu", 0.4), m = p("m", 2)
            let f = True3D.friction(mu: mu, m: m)
            let moving = F > f
            let xS = Float(-1.2 + (moving ? progress * 2.4 : 0))
            // 粗糙面（颗粒纹理条带）
            let rough = boxNode(3.2, 0.05, 0.72, color: UIColor(red: 0.45, green: 0.35, blue: 0.22, alpha: 1))
            rough.position = SCNVector3(-1.2, 0.15, 0); g.addChildNode(rough)
            g.addChildNode(cart(x: xS, rough: true))
            g.addChildNode(arrowNode(from: SCNVector3(xS + 0.4, 0.5, 0),
                                     to: SCNVector3(xS + 1.3, 0.5, 0), color: gold))
            let lf = labelNode("F=\(String(format: "%.0f", F))N", size: 0.13, kind: .number)
            lf.position = SCNVector3(xS + 0.9, 0.75, 0); g.addChildNode(lf)
            g.addChildNode(arrowNode(from: SCNVector3(xS - 0.4, 0.5, 0),
                                     to: SCNVector3(xS - 1.3, 0.5, 0),
                                     color: UIColor(red: 1, green: 0.4, blue: 0.4, alpha: 1)))
            let lfr = labelNode("f=\(String(format: "%.2f", f))N", size: 0.13, kind: .number)
            lfr.position = SCNVector3(xS - 1.5, 0.75, 0); g.addChildNode(lfr)
            let ln = labelNode("N=mg=\(String(format: "%.0f", m * 9.8))N", size: 0.12, kind: .number)
            ln.position = SCNVector3(xS - 0.3, -0.55, 0.4); g.addChildNode(ln)
            let lm = labelNode(moving ? "F>f，木块滑动" : "F≤f，木块静止", size: 0.12, kind: .other)
            lm.position = SCNVector3(-2.5, 1.6, 0); g.addChildNode(lm)
        case "impulse":
            let F = p("F", 10), dt = p("dt", 2), m = p("m", 2)
            let (I, dv) = True3D.impulse(F: F, dt: dt, m: m)
            let xS = Float(-2.2 + progress * 3.2)
            g.addChildNode(cart(x: xS))
            g.addChildNode(arrowNode(from: SCNVector3(xS, 0.55, 0),
                                     to: SCNVector3(xS + 1.0, 0.55, 0), color: gold))
            let lF = labelNode("F=\(String(format: "%.0f", F))N", size: 0.13, kind: .number)
            lF.position = SCNVector3(xS + 0.3, 0.85, 0); g.addChildNode(lF)
            // F-t 图（矩形，面积=冲量）
            let bar = boxNode(CGFloat(dt * 0.5), CGFloat(F * 0.08), 0.1,
                              color: UIColor(red: 0.2, green: 0.6, blue: 0.85, alpha: 0.8))
            bar.position = SCNVector3(Float(1.8), Float(F * 0.04 + 1.4), -0.8)
            g.addChildNode(bar)
            let lI = labelNode("I=FΔt=\(String(format: "%.0f", I))N·s", size: 0.12, kind: .number)
            lI.position = SCNVector3(1.2, 1.4 + Float(F * 0.08) + 0.2, -0.8); g.addChildNode(lI)
            let ldv = labelNode("Δv=\(String(format: "%.0f", dv))m/s", size: 0.13, kind: .number)
            ldv.position = SCNVector3(-2.5, 1.6, 0); g.addChildNode(ldv)
        case "hooke":
            let k = p("k", 100), x = p("x", 0.2)
            let F = True3D.hookeForce(k: k, x: x)
            // 弹簧（正弦波形线）+ 刻度标尺 + 拉力箭头
            var spring: [SCNVector3] = []
            let xEnd = -2.2 + Float(x * 4)
            for i in 0...40 {
                let f = Double(i) / 40
                spring.append(SCNVector3(Float(-2.2 + Double(xEnd + 2.2) * f),
                                         Float(0.55 + 0.18 * sin(f * 8 * Double.pi)), 0))
            }
            g.addChildNode(lineNode(points: spring, color: steel))
            let anchor = boxNode(0.15, 1.0, 0.7, color: UIColor(red: 0.3, green: 0.35, blue: 0.4, alpha: 1))
            anchor.position = SCNVector3(-2.35, 0.55, 0); g.addChildNode(anchor)
            let block = boxNode(0.5, 0.5, 0.6, color: UIColor(red: 0.85, green: 0.5, blue: 0.2, alpha: 1))
            block.position = SCNVector3(xEnd + 0.25, 0.55, 0); g.addChildNode(block)
            g.addChildNode(arrowNode(from: SCNVector3(xEnd + 0.55, 0.55, 0),
                                     to: SCNVector3(xEnd + 1.3, 0.55, 0), color: gold))
            let lF = labelNode("F=kx=\(String(format: "%.0f", F))N", size: 0.13, kind: .number)
            lF.position = SCNVector3(xEnd + 0.6, 0.95, 0); g.addChildNode(lF)
            let lx = labelNode("x=\(String(format: "%.2f", x))m", size: 0.13, kind: .number)
            lx.position = SCNVector3(-1.2, 1.35, 0); g.addChildNode(lx)
            let l0 = labelNode("原长位置 0", size: 0.11, kind: .other)
            l0.position = SCNVector3(-2.2, -0.35, 0.4); g.addChildNode(l0)
        case "energy":
            let m = p("m", 2), h = p("h", 5)
            let (v, E) = True3D.mechEnergy(m: m, h: h)
            // 斜面（倾斜长板）+ 小球下滑（进程驱动）+ 动能/势能条
            let slope = boxNode(4.6, 0.12, 0.7, color: UIColor(red: 0.2, green: 0.55, blue: 0.85, alpha: 1))
            slope.position = SCNVector3(-0.6, 1.15, 0)
            slope.eulerAngles = SCNVector3(0, 0, -0.42)
            g.addChildNode(slope)
            let t = progress
            let bx = Float(-2.4 + 3.6 * t), by = Float(2.1 - 1.9 * t)
            let ball = sphereNode(r: 0.18, color: UIColor(red: 1, green: 0.55, blue: 0.25, alpha: 1))
            ball.position = SCNVector3(bx, by, 0); g.addChildNode(ball)
            let hh = labelNode("h=\(String(format: "%.0f", h))m", size: 0.13, kind: .number)
            hh.position = SCNVector3(-2.9, 2.3, 0); g.addChildNode(hh)
            let ek = boxNode(0.3, CGFloat(0.4 + 1.6 * t), 0.3,
                             color: UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1))
            ek.position = SCNVector3(2.3, Float(0.2 + 0.8 * t), -0.8); g.addChildNode(ek)
            let ep = boxNode(0.3, CGFloat(0.4 + 1.6 * (1 - t)), 0.3,
                             color: UIColor(red: 0.3, green: 0.7, blue: 0.9, alpha: 1))
            ep.position = SCNVector3(1.8, Float(0.2 + 0.8 * (1 - t)), -0.8); g.addChildNode(ep)
            let lek = labelNode("E_k", size: 0.12, kind: .letter)
            lek.position = SCNVector3(2.15, 2.2, -0.8); g.addChildNode(lek)
            let lep = labelNode("E_p", size: 0.12, kind: .letter)
            lep.position = SCNVector3(1.65, 2.2, -0.8); g.addChildNode(lep)
            let lv = labelNode("落地 v=\(String(format: "%.1f", v))m/s　mgh=\(String(format: "%.0f", E))J",
                               size: 0.12, kind: .number)
            lv.position = SCNVector3(-1.5, -0.6, 0.4); g.addChildNode(lv)
        default: // newton
            let F = p("F", 10), m = p("m", 2)
            let a = True3D.newtonAcc(F: F, m: m)
            let t = progress * 4
            let x = 0.5 * a * t * t
            let xS = Float(-2.6 + min(x, 5.2))
            g.addChildNode(cart(x: xS))
            // 定滑轮 + 砝码盘（右侧）+ 打点计时器（左侧）
            let pulley = sphereNode(r: 0.16, color: steel)
            pulley.position = SCNVector3(3.1, 0.9, 0); g.addChildNode(pulley)
            g.addChildNode(rodNode(from: SCNVector3(Float(xS) + 0.35, 0.35, 0),
                                   to: SCNVector3(3.1, 0.9, 0), r: 0.02, color: steel))
            let pan = boxNode(0.5, 0.08, 0.5, color: UIColor(red: 0.85, green: 0.5, blue: 0.2, alpha: 1))
            pan.position = SCNVector3(3.1, 0.3, 0); g.addChildNode(pan)
            let timer = boxNode(0.4, 0.35, 0.5, color: UIColor(red: 0.3, green: 0.35, blue: 0.4, alpha: 1))
            timer.position = SCNVector3(-2.9, 0.3, 0); g.addChildNode(timer)
            let lt = labelNode("打点计时器", size: 0.11, kind: .other)
            lt.position = SCNVector3(-3.2, 0.75, 0); g.addChildNode(lt)
            g.addChildNode(arrowNode(from: SCNVector3(xS, 0.6, 0),
                                     to: SCNVector3(xS + 1.0, 0.6, 0), color: gold))
            let lF = labelNode("F=\(String(format: "%.0f", F))N", size: 0.13, kind: .number)
            lF.position = SCNVector3(xS + 0.2, 0.9, 0); g.addChildNode(lF)
            let la = labelNode("a=F/m=\(String(format: "%.1f", a))m/s²", size: 0.13, kind: .number)
            la.position = SCNVector3(-2.5, 1.6, 0); g.addChildNode(la)
        }
        return g
    }

    // ---- 活塞 3D：等温 / 绝热 / 卡诺 / 理想气体 / 热力学第一定律 ----
    private func buildPiston() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let shape = model.data.shape ?? "pv"
        let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
        // 透明气缸（圆柱壳示意：半透明圆柱 + 底座）+ 活塞
        let V = p("V", 2)
        let pistonY = Float(0.6 + V * 0.45)
        let cyl = cylinderNode(r: 1.0, h: 3.2, color: UIColor(red: 0.6, green: 0.8, blue: 0.9, alpha: 1), alpha: 0.18)
        cyl.position = SCNVector3(-1.2, 1.6, 0); g.addChildNode(cyl)
        let piston = cylinderNode(r: 1.05, h: 0.18, color: UIColor(red: 0.7, green: 0.72, blue: 0.75, alpha: 1))
        piston.position = SCNVector3(-1.2, pistonY, 0); g.addChildNode(piston)
        let rod = cylinderNode(r: 0.09, h: 1.2, color: UIColor(red: 0.75, green: 0.78, blue: 0.82, alpha: 1))
        rod.position = SCNVector3(-1.2, pistonY + 0.65, 0); g.addChildNode(rod)
        let base = boxNode(2.6, 0.15, 2.2, color: UIColor(red: 0.16, green: 0.22, blue: 0.26, alpha: 1))
        base.position = SCNVector3(-1.2, 0.07, 0); g.addChildNode(base)
        // 气体分子（进程驱动：数量随 V 变）
        let nMol = Int(6 + V * 4)
        for i in 0..<nMol {
            let ang = Double(i) * 2.4
            let rr = 0.3 + 0.5 * abs(sin(Double(i) * 1.7))
            let yy = 0.3 + (Double(pistonY) - 0.4) * (0.15 + 0.7 * abs(cos(Double(i) * 2.1)))
            let mol = sphereNode(r: 0.07, color: UIColor(red: 1, green: 0.6, blue: 0.3, alpha: 1))
            mol.position = SCNVector3(Float(-1.2 + rr * cos(ang)), Float(yy), Float(rr * sin(ang)))
            g.addChildNode(mol)
        }
        switch shape {
        case "adiabatic":
            // 绝热层：隔热材料包裹（黄色斜纹框）
            let ins = boxNode(2.5, 3.0, 2.4, color: UIColor(red: 0.85, green: 0.65, blue: 0.2, alpha: 1), alpha: 0.25)
            ins.position = SCNVector3(-1.2, 1.6, 0); g.addChildNode(ins)
            let li = labelNode("绝热层（Q=0）", size: 0.13, kind: .other)
            li.position = SCNVector3(-2.6, 3.3, 0); g.addChildNode(li)
            let lw = labelNode("ΔU=W：压缩→内能增，膨胀→内能减", size: 0.12, kind: .other)
            lw.position = SCNVector3(-2.6, -0.5, 0.4); g.addChildNode(lw)
        case "carnot":
            let TH = p("TH", 600), TC = p("TC", 300)
            let eta = True3D.carnotEta(TH: TH, TC: TC)
            // 高低温双热源 + p-V 循环图（右上：四段闭合曲线）
            let hot = boxNode(1.6, 0.3, 1.2, color: UIColor(red: 1, green: 0.35, blue: 0.2, alpha: 1))
            hot.position = SCNVector3(-1.2, 3.6, 0); g.addChildNode(hot)
            let lh = labelNode("高温热源 T_H=\(String(format: "%.0f", TH))K", size: 0.12, kind: .number)
            lh.position = SCNVector3(-2.4, 3.95, 0); g.addChildNode(lh)
            let cold = boxNode(1.6, 0.3, 1.2, color: UIColor(red: 0.3, green: 0.6, blue: 1, alpha: 1))
            cold.position = SCNVector3(-1.2, -0.25, 0); g.addChildNode(cold)
            let lc = labelNode("低温热源 T_C=\(String(format: "%.0f", TC))K", size: 0.12, kind: .number)
            lc.position = SCNVector3(-2.4, -0.6, 0.4); g.addChildNode(lc)
            var loop: [SCNVector3] = []
            for i in 0...40 {
                let f = Double(i) / 40 * 2 * Double.pi
                loop.append(SCNVector3(Float(1.8 + 0.9 * cos(f)), Float(1.8 + 0.55 * sin(f) - 0.25 * sin(2 * f)), -0.8))
            }
            g.addChildNode(lineNode(points: loop, color: gold, name: "fx"))
            let le = labelNode("η=1−T_C/T_H=\(String(format: "%.0f", eta * 100))%", size: 0.13, kind: .number)
            le.position = SCNVector3(1.0, 2.9, -0.8); g.addChildNode(le)
            let lph = labelNode("①等温膨胀 ②绝热膨胀 ③等温压缩 ④绝热压缩", size: 0.11, kind: .other)
            lph.position = SCNVector3(0.2, 0.6, -0.8); g.addChildNode(lph)
        case "ideal":
            let n = p("n", 1), T = p("T", 300)
            let pV = True3D.idealGasP(n: n, T: T, V_L: V)
            let lp = labelNode("p=\(String(format: "%.0f", pV))kPa", size: 0.13, kind: .number)
            lp.position = SCNVector3(0.6, 2.6, 0); g.addChildNode(lp)
            let lt = labelNode("T=\(String(format: "%.0f", T))K　n=\(String(format: "%g", n))mol", size: 0.13, kind: .number)
            lt.position = SCNVector3(0.6, 2.2, 0); g.addChildNode(lt)
            let lv = labelNode("V=\(String(format: "%.1f", V))L　pV/T=nR", size: 0.12, kind: .number)
            lv.position = SCNVector3(0.6, 1.8, 0); g.addChildNode(lv)
        case "thermo1":
            let Q = p("Q", 200), W = p("W", -120)
            let dU = Q + W
            // Q 箭头（入）与 W 箭头（出：气体对外做功时 W<0，即外界对气体做功为负）
            g.addChildNode(arrowNode(from: SCNVector3(1.2, 2.6, 0),
                                     to: SCNVector3(-0.3, 2.2, 0),
                                     color: UIColor(red: 1, green: 0.4, blue: 0.2, alpha: 1)))
            let lq = labelNode("Q=\(String(format: "%.0f", Q))J（吸热）", size: 0.12, kind: .number)
            lq.position = SCNVector3(1.3, 2.9, 0); g.addChildNode(lq)
            g.addChildNode(arrowNode(from: SCNVector3(-1.2, pistonY + 1.3, 0),
                                     to: SCNVector3(-1.2, pistonY + 2.0, 0), color: gold))
            let lw = labelNode("W=\(String(format: "%.0f", W))J（外界对气体做功）", size: 0.12, kind: .number)
            lw.position = SCNVector3(-0.9, pistonY + 2.1, 0); g.addChildNode(lw)
            let lu = labelNode("ΔU=Q+W=\(String(format: "%.0f", dU))J", size: 0.13, kind: .number)
            lu.position = SCNVector3(0.6, 1.2, 0); g.addChildNode(lu)
        default: // pv 等温
            let p = p("p", 100)
            let lp = labelNode("p=\(String(format: "%.0f", p))kPa", size: 0.13, kind: .number)
            lp.position = SCNVector3(0.6, 2.6, 0); g.addChildNode(lp)
            let lvv = labelNode("V=\(String(format: "%.1f", V))L　pV=\(String(format: "%.0f", p * V))kPa·L",
                                size: 0.12, kind: .number)
            lvv.position = SCNVector3(0.6, 2.2, 0); g.addChildNode(lvv)
            var iso: [SCNVector3] = []
            for i in 0...20 {
                let vv = 1.0 + Double(i) / 20 * 4
                iso.append(SCNVector3(Float(0.8 + vv * 0.35), Float(2.6 - (p * V / vv) * 0.008), -0.8))
            }
            g.addChildNode(lineNode(points: iso, color: gold, name: "fx"))
            let li = labelNode("等温线 pV=C（双曲线）", size: 0.11, kind: .other)
            li.position = SCNVector3(0.8, 1.0, -0.8); g.addChildNode(li)
        }
        return g
    }

    // ---- 波 3D：声波 / 驻波 / 干涉 / 多普勒 / 简谐运动 ----
    private func buildWave() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let shape = model.data.shape ?? "sound"
        let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
        let blue = UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1)
        switch shape {
        case "standing":
            let L = p("L", 1), n = p("n", 2)
            let (lam, f) = True3D.standingWave(L: L, n: n)
            // 两端固定弦 + 驻波包络（振幅随 x 变，波节处为零）
            g.addChildNode(rodNode(from: SCNVector3(-2.4, 1.2, 0), to: SCNVector3(2.4, 1.2, 0),
                                   r: 0.02, color: .white))
            let t = progress * 2 * Double.pi
            var wave: [SCNVector3] = []
            for i in 0...60 {
                let f0 = Double(i) / 60
                let x = -2.4 + f0 * 4.8
                let y = 1.2 + 0.8 * sin(n * Double.pi * f0) * cos(t)
                wave.append(SCNVector3(Float(x), Float(y), 0))
            }
            g.addChildNode(lineNode(points: wave, color: gold, name: "fx"))
            for k in 0...Int(n) {
                let x = -2.4 + Double(k) / n * 4.8
                let node = sphereNode(r: 0.06, color: .white)
                node.position = SCNVector3(Float(x), 1.2, 0); g.addChildNode(node)
                let ln = labelNode("波节", size: 0.11, kind: .other)
                ln.position = SCNVector3(Float(x) - 0.15, 0.85, 0); g.addChildNode(ln)
            }
            let lm = labelNode("波腹（振幅最大）", size: 0.11, kind: .other)
            lm.position = SCNVector3(-0.3, 2.25, 0); g.addChildNode(lm)
            let lr = labelNode("λ=\(String(format: "%.2f", lam))m　f=\(String(format: "%.0f", f))Hz　n=\(String(format: "%.0f", n))",
                               size: 0.12, kind: .number)
            lr.position = SCNVector3(-2.4, 0.3, 0); g.addChildNode(lr)
        case "interference":
            let lam = p("lam", 1), d = p("d", 5), L = p("L", 30)
            let dx = True3D.interferenceDx(L: L, lam: lam, d: d)
            // 双波源 + 同心波纹 + 加强/减弱条纹
            for (sx, name) in [(-1.2, "S₁"), (1.2, "S₂")] {
                let src = sphereNode(r: 0.14, color: UIColor(red: 1, green: 0.4, blue: 0.4, alpha: 1))
                src.position = SCNVector3(Float(sx), -1.4, 0); g.addChildNode(src)
                let ls = labelNode(name, kind: .letter)
                ls.position = SCNVector3(Float(sx) - 0.1, -1.85, 0); g.addChildNode(ls)
                for k in 1...4 {
                    var ring: [SCNVector3] = []
                    let rr = Double(k) * 0.45 * (0.6 + progress * 0.4)
                    for i in 0...36 {
                        let a = Double(i) / 36 * 2 * Double.pi
                        ring.append(SCNVector3(Float(sx) + Float(rr * cos(a)), Float(-1.4 + rr * sin(a)), 0))
                    }
                    g.addChildNode(lineNode(points: ring, color: blue))
                }
            }
            for k in -2...2 {
                let x = Float(k) * 0.55
                let bar = boxNode(0.08, 2.2, 0.08,
                                  color: k % 2 == 0 ? gold : UIColor(red: 0.3, green: 0.5, blue: 0.8, alpha: 1),
                                  alpha: 0.7)
                bar.position = SCNVector3(x, 1.0, -0.6); g.addChildNode(bar)
            }
            let lb = labelNode("亮纹：Δr=kλ　暗纹：Δr=(2k+1)λ/2", size: 0.12, kind: .other)
            lb.position = SCNVector3(-1.6, 2.35, -0.6); g.addChildNode(lb)
            let ldx = labelNode("条纹间距 Δx=\(String(format: "%.1f", dx))cm", size: 0.12, kind: .number)
            ldx.position = SCNVector3(-1.6, -0.2, -0.6); g.addChildNode(ldx)
        case "doppler":
            let f0 = p("f0", 800), vs = p("vs", 20)
            let f2 = True3D.dopplerF(f0: f0, vs: vs)
            // 运动波源 + 前密后疏的波前
            let sx = Float(-1.5 + progress * 2.0)
            let src = sphereNode(r: 0.16, color: UIColor(red: 1, green: 0.4, blue: 0.4, alpha: 1))
            src.position = SCNVector3(sx, 0.8, 0); g.addChildNode(src)
            g.addChildNode(arrowNode(from: SCNVector3(sx, 0.8, 0),
                                     to: SCNVector3(sx + 0.9, 0.8, 0), color: gold))
            let lv = labelNode("v_s=\(String(format: "%.0f", vs))m/s", size: 0.12, kind: .number)
            lv.position = SCNVector3(sx - 0.2, 1.3, 0); g.addChildNode(lv)
            for k in 1...6 {
                var ring: [SCNVector3] = []
                let rr = Double(k) * 0.42
                let cx = Double(sx) - Double(k) * 0.12 // 波前中心滞后：前方密、后方疏
                for i in 0...36 {
                    let a = Double(i) / 36 * 2 * Double.pi
                    ring.append(SCNVector3(Float(cx + rr * cos(a)), Float(0.8 + rr * sin(a)), 0))
                }
                g.addChildNode(lineNode(points: ring, color: blue))
            }
            let lf = labelNode("靠近时 f′=\(String(format: "%.0f", f2))Hz（变高）", size: 0.12, kind: .number)
            lf.position = SCNVector3(-2.4, -1.6, 0); g.addChildNode(lf)
        case "harmonic":
            let A = p("A", 0.3), T = p("T", 2)
            let (omega, vmax) = True3D.harmonic(T: T, A: A)
            let t = progress * T
            let x = A * sin(omega * t)
            // 弹簧振子（水平）+ 平衡位置 + 振幅标尺 + x-t 曲线
            var spring: [SCNVector3] = []
            let xS = Float(x * 3)
            for i in 0...32 {
                let f = Double(i) / 32
                spring.append(SCNVector3(Float(-2.6 + (Double(xS) + 2.6) * f),
                                         Float(1.2 + 0.15 * sin(f * 8 * Double.pi)), 0))
            }
            g.addChildNode(lineNode(points: spring, color: .white))
            let ball = sphereNode(r: 0.2, color: UIColor(red: 1, green: 0.55, blue: 0.25, alpha: 1))
            ball.position = SCNVector3(xS + 0.25, 1.2, 0); g.addChildNode(ball)
            let rod2 = boxNode(4.8, 0.06, 0.3, color: UIColor(red: 0.3, green: 0.35, blue: 0.4, alpha: 1))
            rod2.position = SCNVector3(0, 1.0, 0); g.addChildNode(rod2)
            let lo = labelNode("O（平衡位置）", size: 0.12, kind: .letter)
            lo.position = SCNVector3(-0.2, 0.7, 0); g.addChildNode(lo)
            let la = labelNode("A=\(String(format: "%.2f", A))m", size: 0.12, kind: .number)
            la.position = SCNVector3(Float(A * 3) + 0.3, 1.6, 0); g.addChildNode(la)
            var xt: [SCNVector3] = []
            for i in 0...40 {
                let f = Double(i) / 40
                xt.append(SCNVector3(Float(-2.4 + f * 4.8), Float(-0.6 + A * 3 * sin(omega * f * T)), 0))
            }
            g.addChildNode(lineNode(points: xt, color: gold, name: "fx"))
            let lx = labelNode("x-t 曲线（正弦）　v_max=\(String(format: "%.2f", vmax))m/s",
                               size: 0.12, kind: .number)
            lx.position = SCNVector3(-2.4, -1.7, 0); g.addChildNode(lx)
        default: // sound
            let f = p("f", 440)
            let lam = True3D.soundLambda(f: f)
            // 扬声器 + 扩散波前环 + 空气分子疏密部
            let cone = SCNNode(geometry: SCNCone(topRadius: 0.15, bottomRadius: 0.7, height: 0.6))
            cone.geometry?.firstMaterial = mat(UIColor(red: 0.3, green: 0.35, blue: 0.4, alpha: 1))
            cone.position = SCNVector3(-2.2, 0.8, 0)
            cone.eulerAngles = SCNVector3(0, 0, -Float.pi / 2)
            g.addChildNode(cone)
            let ls = labelNode("扬声器（声源）", size: 0.12, kind: .other)
            ls.position = SCNVector3(-2.9, 1.6, 0); g.addChildNode(ls)
            for k in 1...4 {
                var ring: [SCNVector3] = []
                let rr = Double(k) * 0.55 * (0.7 + progress * 0.3)
                for i in 0...36 {
                    let a = Double(i) / 36 * 2 * Double.pi
                    ring.append(SCNVector3(Float(-1.4 + rr * cos(a)), Float(0.8 + rr * sin(a)), 0))
                }
                g.addChildNode(lineNode(points: ring, color: blue))
            }
            for i in 0..<14 {
                let xx = -1.0 + Double(i) * 0.32
                let dense = sin(xx * 6) > 0
                let mol = sphereNode(r: 0.05, color: dense ? gold : UIColor(white: 1, alpha: 0.5))
                mol.position = SCNVector3(Float(xx), 0.8 + Float((i % 3 - 1)) * 0.25, 0)
                g.addChildNode(mol)
            }
            let lm = labelNode("疏密相间（纵波）", size: 0.12, kind: .other)
            lm.position = SCNVector3(-0.5, 1.9, 0); g.addChildNode(lm)
            let ll = labelNode("f=\(String(format: "%.0f", f))Hz　λ=v/f=\(String(format: "%.2f", lam))m",
                               size: 0.12, kind: .number)
            ll.position = SCNVector3(-2.4, -1.2, 0); g.addChildNode(ll)
        }
        return g
    }

    // ---- 轨道天体 3D：向心力 / 开普勒 / 卫星 ----
    private func buildOrbit() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let shape = model.data.shape ?? "centripetal"
        let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
        switch shape {
        case "kepler":
            let a = p("a", 2), e = p("e", 0.5)
            let T = True3D.keplerPeriod(aAU: a)
            // 椭圆轨道（太阳在焦点上）+ 行星 + 扫掠面积
            let aS = 2.2, bS = aS * sqrt(1 - e * e), cS = aS * e
            var orbit: [SCNVector3] = []
            for i in 0...72 {
                let f = Double(i) / 72 * 2 * Double.pi
                orbit.append(SCNVector3(Float(aS * cos(f)), Float(bS * sin(f)), 0))
            }
            g.addChildNode(lineNode(points: orbit, color: gold, name: "fx"))
            let sun = sphereNode(r: 0.35, color: UIColor(red: 1, green: 0.75, blue: 0.2, alpha: 1))
            sun.position = SCNVector3(Float(cS), 0, 0); g.addChildNode(sun)
            let lsu = labelNode("太阳（焦点）", size: 0.12, kind: .letter)
            lsu.position = SCNVector3(Float(cS) - 0.5, -0.6, 0); g.addChildNode(lsu)
            let th = progress * 2 * Double.pi
            let px = aS * cos(th), py = bS * sin(th)
            let planet = sphereNode(r: 0.16, color: UIColor(red: 0.3, green: 0.6, blue: 1, alpha: 1))
            planet.position = SCNVector3(Float(px), Float(py), 0); g.addChildNode(planet)
            // 扫掠面积（太阳—行星连线扇形示意：两条半径）
            g.addChildNode(rodNode(from: SCNVector3(Float(cS), 0, 0),
                                   to: SCNVector3(Float(px), Float(py), 0),
                                   r: 0.015, color: UIColor(white: 1, alpha: 0.5)))
            let lt = labelNode("a=\(String(format: "%.1f", a))AU　T=√a³=\(String(format: "%.2f", T))年",
                               size: 0.12, kind: .number)
            lt.position = SCNVector3(-2.2, -1.8, 0); g.addChildNode(lt)
            let la = labelNode("近日点快、远日点慢（面积定律）", size: 0.12, kind: .other)
            la.position = SCNVector3(-2.2, 2.2, 0); g.addChildNode(la)
        case "satellite":
            let h = p("h", 400)
            let v = True3D.satelliteV(hKm: h)
            let earth = sphereNode(r: 1.0, color: UIColor(red: 0.2, green: 0.55, blue: 0.9, alpha: 1))
            g.addChildNode(earth)
            let le = labelNode("地球", size: 0.13, kind: .letter)
            le.position = SCNVector3(-0.3, -1.4, 0); g.addChildNode(le)
            let rO = 1.0 + h / 400 * 1.2
            var orbit: [SCNVector3] = []
            for i in 0...72 {
                let f = Double(i) / 72 * 2 * Double.pi
                orbit.append(SCNVector3(Float(rO * cos(f)), Float(rO * sin(f)), 0))
            }
            g.addChildNode(lineNode(points: orbit, color: gold, name: "fx"))
            let th = progress * 2 * Double.pi
            let sat = boxNode(0.28, 0.2, 0.2, color: UIColor(red: 0.85, green: 0.85, blue: 0.9, alpha: 1))
            sat.position = SCNVector3(Float(rO * cos(th)), Float(rO * sin(th)), 0)
            g.addChildNode(sat)
            let tx = -sin(th), ty = cos(th)
            let satPos = SCNVector3(Float(rO * cos(th)), Float(rO * sin(th)), 0)
            let tanPos = SCNVector3(Float(rO * cos(th) + tx * 0.8), Float(rO * sin(th) + ty * 0.8), 0)
            g.addChildNode(arrowNode(from: satPos, to: tanPos, color: gold))
            let lv = labelNode("v=\(String(format: "%.2f", v))km/s", size: 0.13, kind: .number)
            lv.position = SCNVector3(Float(rO * cos(th)) - 0.4, Float(rO * sin(th)) + 0.5, 0)
            g.addChildNode(lv)
            let lh = labelNode("h=\(String(format: "%.0f", h))km　第一宇宙速度 7.9km/s",
                               size: 0.12, kind: .number)
            lh.position = SCNVector3(-2.2, -2.2, 0); g.addChildNode(lh)
        default: // BENCHMARK-3D phys-centripetal 圆周运动：转盘+绳+物块 / 圆锥摆支架+摆球
            // 真实物体 + 发光圆轨迹与已走弧 + v/a_n/F/T/mg 矢量带字母 + 实时读数（spec 同口径）
            let m = p("m", 1), r = p("r", 1), w = p("w", 3)
            let (F, v) = True3D.centripetal(m: m, w: w, r: r)
            let aN = w * w * r, period = 2 * Double.pi / max(w, 0.01)
            let red = UIColor(red: 1, green: 0.36, blue: 0.36, alpha: 1)
            let cyan = UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1)
            // 左：转盘（盘面+盘沿+中心轴+支柱）上物块被绳拉着转
            let discC = SCNVector3(-1.55, 0.1, 0)
            let disc = cylinderNode(r: 1.35, h: 0.12, color: UIColor(red: 0.3, green: 0.35, blue: 0.4, alpha: 1))
            disc.position = discC; g.addChildNode(disc)
            let rim = SCNNode(geometry: SCNTorus(ringRadius: 1.35, pipeRadius: 0.045))
            rim.geometry?.firstMaterial = mat(UIColor(red: 0.55, green: 0.6, blue: 0.68, alpha: 1))
            rim.position = SCNVector3(discC.x, 0.16, 0); rim.eulerAngles = SCNVector3(Float.pi / 2, 0, 0)
            g.addChildNode(rim)
            let post = cylinderNode(r: 0.07, h: 0.85, color: .lightGray)
            post.position = SCNVector3(discC.x, 0.45, 0); g.addChildNode(post)
            let leg = cylinderNode(r: 0.16, h: 0.55, color: UIColor(white: 0.35, alpha: 1))
            leg.position = SCNVector3(discC.x, -0.25, 0); g.addChildNode(leg)
            let rScene = Float(min(max(r, 0.4), 1.25))
            var orbitPts: [SCNVector3] = []
            for i in 0...72 {
                let f = Double(i) / 72 * 2 * Double.pi
                orbitPts.append(SCNVector3(discC.x + rScene * Float(cos(f)), 0.34, rScene * Float(sin(f))))
            }
            g.addChildNode(glowTrailNode(points: orbitPts, r: 0.02, color: gold))
            let th = progress * 2 * Double.pi
            var walked: [SCNVector3] = []
            let steps = max(2, Int(progress * 72))
            for i in 0...steps {
                let f = Double(i) / 72 * 2 * Double.pi
                walked.append(SCNVector3(discC.x + rScene * Float(cos(f)), 0.34, rScene * Float(sin(f))))
            }
            g.addChildNode(glowTrailNode(points: walked, r: 0.045, color: red))
            let bx = discC.x + rScene * Float(cos(th)), bz = rScene * Float(sin(th))
            let block = boxNode(0.34, 0.3, 0.34, color: UIColor(red: 1, green: 0.55, blue: 0.25, alpha: 1))
            block.position = SCNVector3(bx, 0.34, bz); block.eulerAngles = SCNVector3(0, Float(-th), 0)
            g.addChildNode(block)
            // 绳（中心轴→物块，粗白杆）+ 半径虚线标注 r
            g.addChildNode(rodNode(from: SCNVector3(discC.x, 0.4, 0), to: SCNVector3(bx, 0.4, bz),
                                   r: 0.028, color: .white))
            let lO = labelNode("O", kind: .letter); lO.position = SCNVector3(discC.x - 0.25, 0.95, 0); g.addChildNode(lO)
            let lr = labelNode(String(format: "r=%.2fm", r), size: 0.12, kind: .number)
            lr.position = SCNVector3((discC.x + bx) / 2, 0.62, bz / 2); g.addChildNode(lr)
            // 矢量：v 切向（金）/ a_n 向心（青，短）/ F 向心（红，长）——方向同、含义不同，分开画
            let tx = Float(-sin(th)), tz = Float(cos(th))
            let bPos = SCNVector3(bx, 0.5, bz)
            g.addChildNode(vectorLabelNode(from: bPos,
                to: SCNVector3(bx + tx * 0.85, 0.5, bz + tz * 0.85), text: "v", color: gold))
            let inX = -Float(cos(th)), inZ = -Float(sin(th))
            g.addChildNode(vectorLabelNode(from: bPos,
                to: SCNVector3(bx + inX * 0.55, 0.72, bz + inZ * 0.55), text: "aₙ", color: cyan))
            g.addChildNode(vectorLabelNode(from: SCNVector3(bx, 0.28, bz),
                to: SCNVector3(bx + inX * 0.95, 0.28, bz + inZ * 0.95), text: "F", color: red))
            let lt = labelNode("转盘：绳拉力提供向心力", size: 0.12, kind: .other)
            lt.position = SCNVector3(-2.9, -0.75, 0); g.addChildNode(lt)
            // 右：圆锥摆（支架横杆+悬点+绳+摆球+发光圆轨迹+轴线虚线）
            let pivot = SCNVector3(1.55, 2.35, 0)
            let stand = cylinderNode(r: 0.06, h: 2.9, color: .lightGray)
            stand.position = SCNVector3(2.55, 0.9, 0); g.addChildNode(stand)
            g.addChildNode(rodNode(from: SCNVector3(2.55, 2.35, 0), to: pivot, r: 0.045, color: .lightGray))
            let base = cylinderNode(r: 0.42, h: 0.1, color: UIColor(white: 0.35, alpha: 1))
            base.position = SCNVector3(2.55, -0.55, 0); g.addChildNode(base)
            let L: Double = 1.7
            let theta = atan(r / 1.2)
            let bobR = Float(L * sin(theta)), bobY = Float(2.35 - L * cos(theta))
            let px2 = pivot.x + bobR * Float(cos(th)), pz2 = bobR * Float(sin(th))
            var bobOrbit: [SCNVector3] = []
            for i in 0...72 {
                let f = Double(i) / 72 * 2 * Double.pi
                bobOrbit.append(SCNVector3(pivot.x + bobR * Float(cos(f)), bobY, bobR * Float(sin(f))))
            }
            g.addChildNode(glowTrailNode(points: bobOrbit, r: 0.022, color: cyan))
            g.addChildNode(dashedRodNode(from: pivot, to: SCNVector3(pivot.x, bobY, 0),
                                         color: UIColor(white: 0.85, alpha: 1)))
            g.addChildNode(rodNode(from: pivot, to: SCNVector3(px2, bobY, pz2), r: 0.025, color: .white))
            let bob = sphereNode(r: 0.17, color: UIColor(red: 1, green: 0.55, blue: 0.25, alpha: 1))
            bob.position = SCNVector3(px2, bobY, pz2); g.addChildNode(bob)
            let bobPos = SCNVector3(px2, bobY, pz2)
            g.addChildNode(vectorLabelNode(from: bobPos,
                to: SCNVector3(px2 + tx * 0.8, bobY, pz2 + tz * 0.8), text: "v", color: gold))
            g.addChildNode(vectorLabelNode(from: bobPos,
                to: SCNVector3(px2, bobY - 0.85, pz2), text: "mg",
                color: UIColor(red: 0.4, green: 0.9, blue: 0.4, alpha: 1)))
            // 绳拉力 T 沿绳向上（与 mg 合成水平向心力）
            let tDir = SCNVector3(pivot.x - px2, pivot.y - bobY, -pz2)
            let tLen = sqrt(tDir.x * tDir.x + tDir.y * tDir.y + tDir.z * tDir.z)
            g.addChildNode(vectorLabelNode(from: bobPos,
                to: SCNVector3(px2 + tDir.x / tLen * 0.95, bobY + tDir.y / tLen * 0.95,
                               pz2 + tDir.z / tLen * 0.95), text: "T", color: red))
            let lc = labelNode("圆锥摆", size: 0.12, kind: .other)
            lc.position = SCNVector3(1.15, 2.75, 0); g.addChildNode(lc)
            let lRead = labelNode(String(format: "v=ωr=%.1fm/s  aₙ=ω²r=%.1fm/s²  F=mω²r=%.1fN  T=%.2fs  θ=%.0f°",
                                         v, aN, F, period, theta * 180 / Double.pi),
                                  size: 0.12, kind: .number)
            lRead.position = SCNVector3(-2.9, 3.05, 0); g.addChildNode(lRead)
        }
        return g
    }

    // ---- 容器 3D：浮力 / 压强 ----
    private func buildVessel() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let shape = model.data.shape ?? "buoyancy"
        let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
        if shape == "pressure" {
            let F = p("F", 50), S = p("S", 0.05)
            let pp = True3D.pressure(F: F, S: S)
            // 海绵 + 砝码（凹陷深度随 p 变）
            let depth = min(max(pp / 1000 * 0.25, 0.05), 0.6)
            let sponge = boxNode(2.4, 0.7, 1.4, color: UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1))
            sponge.position = SCNVector3(0, 0.35 - Float(depth) / 2, 0); g.addChildNode(sponge)
            let w = boxNode(CGFloat(S * 20), 0.5, 1.0, color: UIColor(red: 0.4, green: 0.45, blue: 0.5, alpha: 1))
            w.position = SCNVector3(0, 0.7 - Float(depth) + 0.25, 0); g.addChildNode(w)
            let lF = labelNode("F=\(String(format: "%.0f", F))N　S=\(String(format: "%.2f", S))m²",
                               size: 0.13, kind: .number)
            lF.position = SCNVector3(-1.4, 1.8, 0); g.addChildNode(lF)
            let lp = labelNode("p=F/S=\(String(format: "%.0f", pp))Pa", size: 0.13, kind: .number)
            lp.position = SCNVector3(-1.4, 1.4, 0); g.addChildNode(lp)
            let ld = labelNode("海绵凹陷越深，压强越大", size: 0.12, kind: .other)
            ld.position = SCNVector3(-1.4, -0.6, 0); g.addChildNode(ld)
            return g
        }
        // 浮力：烧杯 + 液体 + 浸入物体 + 弹簧测力计
        let rho = p("rho", 1.0), V = p("V", 500)
        let fb = True3D.buoyancy(rho: rho, Vcm3: V)
        let beaker = cylinderNode(r: 1.1, h: 2.2, color: UIColor(red: 0.6, green: 0.8, blue: 0.9, alpha: 1), alpha: 0.2)
        beaker.position = SCNVector3(0, 1.1, 0); g.addChildNode(beaker)
        let liquid = cylinderNode(r: 1.0, h: 1.4, color: UIColor(red: 0.2, green: 0.55, blue: 0.9, alpha: 1), alpha: 0.6)
        liquid.position = SCNVector3(0, 0.7, 0); g.addChildNode(liquid)
        let obj = boxNode(0.7, 0.7, 0.7, color: UIColor(red: 0.85, green: 0.5, blue: 0.2, alpha: 1))
        obj.position = SCNVector3(0, 1.1, 0); g.addChildNode(obj)
        // 弹簧测力计（上方）
        let scale = boxNode(0.3, 0.8, 0.2, color: UIColor(white: 0.92, alpha: 1))
        scale.position = SCNVector3(0, 2.9, 0); g.addChildNode(scale)
        g.addChildNode(rodNode(from: SCNVector3(0, 2.5, 0), to: SCNVector3(0, 1.45, 0),
                               r: 0.02, color: .white))
        let lf = labelNode("F浮=ρgV排=\(String(format: "%.1f", fb))N", size: 0.13, kind: .number)
        lf.position = SCNVector3(1.4, 1.6, 0); g.addChildNode(lf)
        g.addChildNode(arrowNode(from: SCNVector3(0, 0.75, 0), to: SCNVector3(0, 1.5, 0), color: gold))
        let lu = labelNode("浮力向上", size: 0.12, kind: .other)
        lu.position = SCNVector3(0.5, 1.1, 0); g.addChildNode(lu)
        let lv = labelNode("V排=\(String(format: "%.0f", V))cm³　ρ=\(String(format: "%g", rho))g/cm³",
                           size: 0.12, kind: .number)
        lv.position = SCNVector3(-1.8, 0.3, 0); g.addChildNode(lv)
        return g
    }

    // ---- 衰变 3D：N-t 指数衰减曲线 + 半衰期标记 + 衰变链 ----
    private func buildDecay() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let N0 = p("N0", 1000), T = p("T", 5)
        let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
        // 坐标轴
        g.addChildNode(lineNode(points: [SCNVector3(-2.6, -1.2, 0), SCNVector3(2.6, -1.2, 0)],
                                color: .lightGray))
        g.addChildNode(lineNode(points: [SCNVector3(-2.6, -1.2, 0), SCNVector3(-2.6, 2.4, 0)],
                                color: .lightGray))
        let lx = labelNode("t", size: 0.13, kind: .letter)
        lx.position = SCNVector3(2.7, -1.2, 0); g.addChildNode(lx)
        let ly = labelNode("N", size: 0.13, kind: .letter)
        ly.position = SCNVector3(-2.6, 2.6, 0); g.addChildNode(ly)
        // N-t 曲线
        var curve: [SCNVector3] = []
        for i in 0...40 {
            let t = Double(i) / 40 * 3 * T
            let N = True3D.decayN(N0: N0, t: t, Thalf: T)
            curve.append(SCNVector3(Float(-2.4 + t / (3 * T) * 4.6), Float(-1.2 + N / N0 * 3.2), 0))
        }
        g.addChildNode(lineNode(points: curve, color: gold, name: "fx"))
        // 半衰期标记
        for k in 1...2 {
            let t = Double(k) * T
            let N = True3D.decayN(N0: N0, t: t, Thalf: T)
            let x = Float(-2.4 + t / (3 * T) * 4.6), y = Float(-1.2 + N / N0 * 3.2)
            g.addChildNode(rodNode(from: SCNVector3(x, -1.2, 0), to: SCNVector3(x, y, 0),
                                   r: 0.012, color: UIColor(white: 1, alpha: 0.45)))
            let lm = labelNode("T½×\(k)：N=\(String(format: "%.0f", N))", size: 0.11, kind: .number)
            lm.position = SCNVector3(x - 0.5, y + 0.2, 0); g.addChildNode(lm)
        }
        let lt = labelNode("N=N₀·(1/2)^(t/T½)　T½=\(String(format: "%.0f", T))",
                           size: 0.12, kind: .number)
        lt.position = SCNVector3(-2.4, -1.7, 0); g.addChildNode(lt)
        // 衰变链（右上）：母核 → 子核
        let m1 = sphereNode(r: 0.22, color: UIColor(red: 1, green: 0.4, blue: 0.4, alpha: 1))
        m1.position = SCNVector3(1.6, 2.0, -0.8); g.addChildNode(m1)
        let lm1 = labelNode("母核", size: 0.11, kind: .other)
        lm1.position = SCNVector3(1.35, 1.6, -0.8); g.addChildNode(lm1)
        g.addChildNode(arrowNode(from: SCNVector3(1.9, 2.0, -0.8), to: SCNVector3(2.4, 2.0, -0.8),
                                 color: gold, name: nil))
        let m2 = sphereNode(r: 0.18, color: UIColor(red: 0.3, green: 0.6, blue: 1, alpha: 1))
        m2.position = SCNVector3(2.7, 2.0, -0.8); g.addChildNode(m2)
        let lm2 = labelNode("子核", size: 0.11, kind: .other)
        lm2.position = SCNVector3(2.55, 1.6, -0.8); g.addChildNode(lm2)
        return g
    }

    // ---- 单摆 3D：支架 + 细线 + 金属小球，摆角很小（≤10°）时近似简谐运动 ----
    private func buildPendulum() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let L = p("L", 1), theta0 = p("theta", 5)
        let T = True3D.pendulumT(L: L)
        let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
        let lS = Float(L) * 1.4 // 场景摆长
        // 支架
        let pole = boxNode(0.12, 3.4, 0.12, color: UIColor(red: 0.4, green: 0.45, blue: 0.5, alpha: 1))
        pole.position = SCNVector3(-1.6, 1.7, 0); g.addChildNode(pole)
        let arm = boxNode(1.7, 0.1, 0.1, color: UIColor(red: 0.4, green: 0.45, blue: 0.5, alpha: 1))
        arm.position = SCNVector3(-0.8, 3.35, 0); g.addChildNode(arm)
        let base = boxNode(1.2, 0.12, 0.8, color: UIColor(red: 0.3, green: 0.35, blue: 0.4, alpha: 1))
        base.position = SCNVector3(-1.6, 0.06, 0); g.addChildNode(base)
        // 摆角（进程驱动：θ = θ₀·cos(2πt/T)，t = progress·T）
        let t = progress * T
        let th = theta0 * Double.pi / 180 * cos(2 * Double.pi * t / T)
        let ox: Float = 0, oy: Float = 3.3
        let bx = ox + lS * Float(sin(th)), by = oy - lS * Float(cos(th))
        g.addChildNode(rodNode(from: SCNVector3(ox, oy, 0), to: SCNVector3(bx, by, 0),
                               r: 0.02, color: .white))
        let bob = sphereNode(r: 0.18, color: UIColor(red: 1, green: 0.55, blue: 0.25, alpha: 1))
        bob.position = SCNVector3(bx, by, 0); g.addChildNode(bob)
        // 摆角弧线 + 标注
        var arc: [SCNVector3] = []
        for i in 0...12 {
            let a = Double(i) / 12 * theta0 * Double.pi / 180
            arc.append(SCNVector3(ox + Float(0.8 * sin(a)), oy - Float(0.8 * cos(a)), 0))
        }
        g.addChildNode(lineNode(points: arc, color: gold))
        let lt = labelNode("θ₀=\(String(format: "%.0f", theta0))°", size: 0.12, kind: .number)
        lt.position = SCNVector3(0.5, 2.9, 0); g.addChildNode(lt)
        let lL = labelNode("l=\(String(format: "%.1f", L))m（悬点到球心）", size: 0.12, kind: .number)
        lL.position = SCNVector3(0.6, 2.4, 0); g.addChildNode(lL)
        let lT = labelNode("T=2π√(l/g)=\(String(format: "%.2f", T))s", size: 0.13, kind: .number)
        lT.position = SCNVector3(-1.6, -0.5, 0); g.addChildNode(lT)
        let lN = labelNode("摆角很小（≤10°）时近似做简谐运动", size: 0.11, kind: .other)
        lN.position = SCNVector3(-1.6, -0.85, 0); g.addChildNode(lN)
        return g
    }

    // ---- 双缝干涉 3D：光具座（光源→滤光片→单缝→双缝→遮光筒→毛玻璃屏） ----
    private func buildDoubleslit() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let lam = p("lam", 600), d = p("d", 0.25), l = p("l", 0.8)
        let dx = True3D.doubleslitDx(l: l, lamNm: lam, dMm: d)
        let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
        // 光具座
        let bench = boxNode(6.4, 0.1, 0.6, color: UIColor(red: 0.3, green: 0.35, blue: 0.4, alpha: 1))
        bench.position = SCNVector3(0, -0.6, 0); g.addChildNode(bench)
        // 光源
        let src = sphereNode(r: 0.18, color: UIColor(red: 1, green: 0.9, blue: 0.5, alpha: 1))
        src.position = SCNVector3(-3.0, 0.6, 0); g.addChildNode(src)
        let ls = labelNode("光源", size: 0.11, kind: .other)
        ls.position = SCNVector3(-3.2, 1.0, 0); g.addChildNode(ls)
        // 滤光片
        let filt = boxNode(0.08, 0.9, 0.9, color: UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1), alpha: 0.6)
        filt.position = SCNVector3(-2.3, 0.6, 0); g.addChildNode(filt)
        let lf = labelNode("滤光片", size: 0.11, kind: .other)
        lf.position = SCNVector3(-2.55, 1.25, 0); g.addChildNode(lf)
        // 单缝
        let s1 = boxNode(0.08, 0.9, 0.9, color: UIColor(red: 0.5, green: 0.55, blue: 0.6, alpha: 1))
        s1.position = SCNVector3(-1.6, 0.6, 0); g.addChildNode(s1)
        let l1 = labelNode("单缝", size: 0.11, kind: .other)
        l1.position = SCNVector3(-1.75, 1.25, 0); g.addChildNode(l1)
        // 双缝 S₁/S₂
        for (dz, name) in [(-0.12, "S₁"), (0.12, "S₂")] {
            let slit = boxNode(0.08, 0.9, 0.08, color: UIColor(red: 0.7, green: 0.75, blue: 0.8, alpha: 1))
            slit.position = SCNVector3(-0.9, 0.6, Float(dz)); g.addChildNode(slit)
            let l = labelNode(name, kind: .letter)
            l.position = SCNVector3(-0.9, 1.25, Float(dz) - 0.05); g.addChildNode(l)
        }
        let ld = labelNode("d=\(String(format: "%.2f", d))mm", size: 0.11, kind: .number)
        ld.position = SCNVector3(-0.9, -1.0, 0); g.addChildNode(ld)
        // 遮光筒（半透明管）
        let tube = cylinderNode(r: 0.45, h: 2.2, color: UIColor(red: 0.2, green: 0.25, blue: 0.3, alpha: 1), alpha: 0.4)
        tube.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
        tube.position = SCNVector3(0.6, 0.6, 0); g.addChildNode(tube)
        // 毛玻璃屏 + 明暗条纹（中央亮纹 + 两侧等距）
        let screen = boxNode(0.1, 2.2, 1.8, color: UIColor(white: 0.92, alpha: 1))
        screen.position = SCNVector3(2.2, 0.6, 0); g.addChildNode(screen)
        for k in -4...4 {
            let bright = k % 2 == 0
            let stripe = boxNode(0.02, 2.0, 0.09,
                                 color: bright ? gold : UIColor(red: 0.15, green: 0.2, blue: 0.28, alpha: 1),
                                 alpha: bright ? 1 : 0.9)
            stripe.position = SCNVector3(2.26, 0.6, Float(k) * Float(dx) * 0.22)
            g.addChildNode(stripe)
        }
        let lsc = labelNode("毛玻璃屏", size: 0.11, kind: .other)
        lsc.position = SCNVector3(1.9, 1.95, 0); g.addChildNode(lsc)
        let l0 = labelNode("中央亮纹", size: 0.11, kind: .other)
        l0.position = SCNVector3(2.3, -0.7, 0); g.addChildNode(l0)
        let ldx = labelNode("Δx=lλ/d=\(String(format: "%.2f", dx))mm", size: 0.13, kind: .number)
        ldx.position = SCNVector3(0.2, 2.0, 0); g.addChildNode(ldx)
        return g
    }

    // ---- 碰撞 3D：光滑轨道两小车对心碰撞（弹性 / 完全非弹性） ----
    private func buildCollision() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let m1 = p("m1", 2), m2 = p("m2", 2), v1 = p("v1", 4), mode = p("mode", 0)
        let (v1p, v2p, dEk) = True3D.collision(m1: m1, m2: m2, v1: v1, mode: mode)
        let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
        let elastic = mode < 0.5
        // 轨道 + 标尺
        let rail = boxNode(6.4, 0.12, 0.7, color: UIColor(red: 0.16, green: 0.22, blue: 0.26, alpha: 1))
        rail.position = SCNVector3(0, 0.06, 0); g.addChildNode(rail)
        // 进程：0–0.4 接近，0.4 碰撞，0.4–1 分离
        let t = progress
        let x1: Float, x2: Float
        if t < 0.4 {
            let f = t / 0.4
            x1 = Float(-2.4 + f * 1.6); x2 = 0.4
        } else {
            let f = (t - 0.4) / 0.6
            x1 = Float(-0.8 + v1p * 0.35 * f); x2 = Float(0.4 + v2p * 0.35 * f)
        }
        func cart(x: Float, color: UIColor, label: String, m: Double) -> SCNNode {
            let c = SCNNode()
            let body = boxNode(0.7, 0.4, 0.6, color: color)
            body.position = SCNVector3(0, 0.32, 0); c.addChildNode(body)
            for (wx, wz) in [(-0.22, 0.31), (0.22, 0.31), (-0.22, -0.31), (0.22, -0.31)] {
                let w = sphereNode(r: 0.09, color: UIColor(white: 0.15, alpha: 1))
                w.position = SCNVector3(Float(wx), 0.12, Float(wz)); c.addChildNode(w)
            }
            let l = labelNode("\(label) m=\(String(format: "%g", m))kg", size: 0.12, kind: .letter)
            l.position = SCNVector3(-0.3, 0.65, 0); c.addChildNode(l)
            c.position = SCNVector3(x, 0, 0)
            return c
        }
        g.addChildNode(cart(x: x1, color: UIColor(red: 0.2, green: 0.55, blue: 0.85, alpha: 1), label: "m₁", m: m1))
        g.addChildNode(cart(x: x2, color: UIColor(red: 1, green: 0.55, blue: 0.25, alpha: 1), label: "m₂", m: m2))
        // 碰前/碰后速度箭头
        if t < 0.4 {
            g.addChildNode(arrowNode(from: SCNVector3(x1, 0.55, 0),
                                     to: SCNVector3(x1 + Float(v1 * 0.2), 0.55, 0), color: gold))
            let lv = labelNode("v₁=\(String(format: "%.1f", v1))m/s", size: 0.12, kind: .number)
            lv.position = SCNVector3(x1, 0.9, 0); g.addChildNode(lv)
        } else {
            g.addChildNode(arrowNode(from: SCNVector3(x1, 0.55, 0),
                                     to: SCNVector3(x1 + Float(v1p * 0.2), 0.55, 0), color: gold))
            g.addChildNode(arrowNode(from: SCNVector3(x2, 0.55, 0),
                                     to: SCNVector3(x2 + Float(v2p * 0.2), 0.55, 0),
                                     color: UIColor(red: 1, green: 0.4, blue: 0.4, alpha: 1)))
            let lv = labelNode("v₁′=\(String(format: "%.2f", v1p))　v₂′=\(String(format: "%.2f", v2p))m/s",
                               size: 0.12, kind: .number)
            lv.position = SCNVector3(-1.5, 1.4, 0); g.addChildNode(lv)
        }
        let lm = labelNode(elastic ? "弹性碰撞：动量与动能双守恒" : "完全非弹性：碰后共速，动能损失 \(String(format: "%.1f", dEk))J",
                           size: 0.12, kind: .other)
        lm.position = SCNVector3(-2.4, 1.9, 0); g.addChildNode(lm)
        return g
    }

    // ---- 立体几何 3D（Batch 4）：15 个，顶点字母 + 隐藏棱虚实 + 体积读数 ----
    private func buildSolid() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let shape = model.data.shape ?? "cuboid"
        let solidColor = UIColor(red: 0.11, green: 0.60, blue: 0.67, alpha: 1)
        let glassColor = UIColor(red: 0.62, green: 0.84, blue: 0.91, alpha: 1)
        let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
        func polyEdges(_ verts: [SCNVector3], _ edges: [(Int, Int)], labels: [String]) {
            for (i, j) in edges {
                g.addChildNode(rodNode(from: verts[i], to: verts[j], r: 0.02,
                                       color: .white, edge: true))
            }
            for (i, v) in verts.enumerated() {
                let s = sphereNode(r: 0.05, color: .white)
                s.position = v; g.addChildNode(s)
                let l = labelNode(labels[i], kind: .letter)
                l.position = SCNVector3(v.x * 1.12 + 0.05, v.y + 0.12, v.z * 1.12)
                g.addChildNode(l)
            }
        }
        func triVerts(a: Double, y: CGFloat) -> [SCNVector3] {
            let rb = a / sqrt(3)
            return [SCNVector3(Float(rb), Float(y), 0),
                    SCNVector3(Float(-rb / 2), Float(y), Float(rb * sqrt(3) / 2)),
                    SCNVector3(Float(-rb / 2), Float(y), Float(-rb * sqrt(3) / 2))]
        }
        switch shape {
        case "cone":
            let r = p("r", 2), h = p("h", 4)
            let cone = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: CGFloat(r) * 0.9,
                                                 height: CGFloat(h) * 0.9))
            cone.geometry?.firstMaterial = mat(solidColor, alpha: 0.85)
            cone.position = SCNVector3(0, CGFloat(h) * 0.45, 0); g.addChildNode(cone)
            let ls = labelNode("S", kind: .letter)
            ls.position = SCNVector3(0.15, CGFloat(h) * 0.9 + 0.15, 0); g.addChildNode(ls)
            let lO = labelNode("O", kind: .letter)
            lO.position = SCNVector3(CGFloat(r) * 0.9 + 0.2, 0.15, 0); g.addChildNode(lO)
            let ll = labelNode("l=√(r²+h²)=\(String(format: "%.2f", sqrt(r * r + h * h)))",
                               size: 0.12, kind: .number)
            ll.position = SCNVector3(-2.0, 0.4, 0); g.addChildNode(ll)
        case "cylinder":
            let r = p("r", 2), h = p("h", 4)
            let cyl = cylinderNode(r: CGFloat(r) * 0.9, h: CGFloat(h) * 0.9, color: solidColor, alpha: 0.85)
            cyl.position = SCNVector3(0, CGFloat(h) * 0.45, 0); g.addChildNode(cyl)
            let lO = labelNode("O", kind: .letter)
            lO.position = SCNVector3(CGFloat(r) * 0.9 + 0.2, CGFloat(h) * 0.45, 0); g.addChildNode(lO)
            let lr = labelNode("r=\(String(format: "%g", r))　h=\(String(format: "%g", h))",
                               size: 0.12, kind: .number)
            lr.position = SCNVector3(-1.6, -0.4, 0); g.addChildNode(lr)
        case "sphere":
            let r = p("r", 3)
            let sph = sphereNode(r: CGFloat(r) * 0.9, color: glassColor, alpha: 0.75)
            g.addChildNode(sph)
            let lO = labelNode("O", kind: .letter)
            lO.position = SCNVector3(0.15, 0.15, 0); g.addChildNode(lO)
            let lr = labelNode("R=\(String(format: "%g", r))", size: 0.13, kind: .number)
            lr.position = SCNVector3(CGFloat(r) * 0.9 + 0.1, 0.3, 0); g.addChildNode(lr)
            g.addChildNode(rodNode(from: SCNVector3(0, 0, 0),
                                   to: SCNVector3(Float(r) * 0.9, 0, 0), r: 0.02, color: .white))
        case "tetra":
            let a = p("a", 3)
            _ = tetra(a: a, color: solidColor, parent: g)
        case "octa":
            let a = p("a", 3)
            let d = Float(a / sqrt(2)) * 0.9
            let verts = [SCNVector3(d, 0, 0), SCNVector3(-d, 0, 0), SCNVector3(0, d, 0),
                         SCNVector3(0, -d, 0), SCNVector3(0, 0, d), SCNVector3(0, 0, -d)]
            var edges: [(Int, Int)] = []
            for i in 0..<6 { for j in (i + 1)..<6 { if !(i == 0 && j == 1) && !(i == 2 && j == 3) && !(i == 4 && j == 5) { edges.append((i, j)) } } }
            polyEdges(verts, edges, labels: ["A", "B", "C", "D", "E", "F"])
            let lO = labelNode("O（中心）", size: 0.12, kind: .letter)
            lO.position = SCNVector3(0.2, 0.2, 0); g.addChildNode(lO)
        case "frustum":
            let R = p("R", 3), r = p("r", 1), h = p("h", 3)
            _ = frustum(shape: 0, R: R, r: r, h: h, color: solidColor, parent: g)
        case "cube-section":
            // BENCHMARK-3D math-solid-cube-section：截平面 x+0.7y+0.45z=c 与正方体 12 条棱的真实交点
            // 连成截面多边形（填充+发光边+顶点 Pᵢ），A–H 字母齐全，远侧棱由 Coordinator 变淡（虚实）。
            // 旧版悬空正多边形冒充截面（边数靠 t 硬凑），现废弃。t: c=(0.1+1.95t)a，边数真实 3→4→5→6→5→4→3。
            let a = p("a", 3), t = p("t", 0.5)
            _ = cuboid(a: a, b: a, c: a, color: solidColor, parent: g)
            let s9 = 0.9 // 与 cuboid() 场景缩放一致；立方体 x,z∈[-a·s/2,a·s/2]，y∈[0,a·s]
            let half = a * s9 / 2, top = a * s9
            // 数学坐标 u=x+half, v=y, w=z+half ∈[0,a·s]；平面 u+0.7v+0.45w=cScene（非对称法向才有 4/5 边形）
            let cScene = (0.1 + 1.95 * t) * a * s9
            let verts: [(Double, Double, Double)] = [
                (0, 0, 0), (a * s9, 0, 0), (a * s9, 0, a * s9), (0, 0, a * s9),
                (0, top, 0), (a * s9, top, 0), (a * s9, top, a * s9), (0, top, a * s9)]
            let edges: [(Int, Int)] = [(0, 1), (1, 2), (2, 3), (3, 0), (4, 5), (5, 6), (6, 7), (7, 4),
                                        (0, 4), (1, 5), (2, 6), (3, 7)]
            var hits: [SCNVector3] = []
            for (i, j) in edges {
                let A = verts[i], B = verts[j]
                let dA = A.0 + 0.7 * A.1 + 0.45 * A.2 - cScene, dB = B.0 + 0.7 * B.1 + 0.45 * B.2 - cScene
                if dA == 0 && dB == 0 { continue }
                if (dA < 0 && dB > 0) || (dA > 0 && dB < 0) {
                    let f = dA / (dA - dB)
                    hits.append(SCNVector3(Float(A.0 + (B.0 - A.0) * f - half),
                                           Float(A.1 + (B.1 - A.1) * f),
                                           Float(A.2 + (B.2 - A.2) * f - half)))
                } else if dA == 0 {
                    hits.append(SCNVector3(Float(A.0 - half), Float(A.1), Float(A.2 - half)))
                }
            }
            // 去重 + 按截面平面内方位角排序
            var uniq: [SCNVector3] = []
            for hpt in hits where !uniq.contains(where: {
                abs($0.x - hpt.x) < 0.001 && abs($0.y - hpt.y) < 0.001 && abs($0.z - hpt.z) < 0.001 }) {
                uniq.append(hpt)
            }
            if uniq.count >= 3 {
                var cen = SCNVector3(0, 0, 0)
                for hpt in uniq { cen.x += hpt.x; cen.y += hpt.y; cen.z += hpt.z }
                let nn = Float(uniq.count)
                cen = SCNVector3(cen.x / nn, cen.y / nn, cen.z / nn)
                // 面内正交基：e1=(0.45,0,-1)（⊥法向），e2=n×e1=( -0.7, 1.2025, -0.315 )
                uniq.sort {
                    func ang(_ q: SCNVector3) -> Double {
                        let dx = Double(q.x - cen.x), dy = Double(q.y - cen.y), dz = Double(q.z - cen.z)
                        return atan2(-0.7 * dx + 1.2025 * dy - 0.315 * dz, 0.45 * dx - dz)
                    }
                    return ang($0) < ang($1)
                }
                g.addChildNode(polygonFillNode(points: uniq, color: gold, alpha: 0.5))
                g.addChildNode(glowTrailNode(points: uniq + [uniq[0]], r: 0.04, color: gold))
                for (i, hpt) in uniq.enumerated() {
                    let pd = sphereNode(r: 0.07, color: UIColor(red: 1, green: 0.4, blue: 0.3, alpha: 1))
                    pd.position = hpt; g.addChildNode(pd)
                    let pl = labelNode("P\(i + 1)", size: 0.11, kind: .letter)
                    pl.position = SCNVector3(hpt.x * 1.15, hpt.y + 0.14, hpt.z * 1.15); g.addChildNode(pl)
                }
                // 截面面积（扇形三角化，场景单位换算回数学单位 ÷s²）
                var area = 0.0
                for i in 0..<uniq.count {
                    let A = uniq[i], B = uniq[(i + 1) % uniq.count]
                    let ux = Double(A.x - cen.x), uy = Double(A.y - cen.y), uz = Double(A.z - cen.z)
                    let vx = Double(B.x - cen.x), vy = Double(B.y - cen.y), vz = Double(B.z - cen.z)
                    let cx = uy * vz - uz * vy, cy = uz * vx - ux * vz, cz = ux * vy - uy * vx
                    area += 0.5 * sqrt(cx * cx + cy * cy + cz * cz)
                }
                area /= (s9 * s9)
                let ln = labelNode(String(format: "截面：%d 边形 · 面积 %.2f", uniq.count, area),
                                   size: 0.13, kind: .number)
                ln.position = SCNVector3(-1.5, Float(top) + 0.55, 0); g.addChildNode(ln)
                let lp2 = labelNode(String(format: "截平面 x+0.7y+0.45z=%.2f（拖 t 移动）", cScene / s9),
                                    size: 0.12, kind: .number)
                lp2.position = SCNVector3(-1.5, -0.55, 0); g.addChildNode(lp2)
            }
        case "cuboid":
            let a = p("a", 3), b = p("b", 3), h = p("h", 2)
            _ = cuboid(a: a, b: b, c: h, color: solidColor, parent: g)
        case "prism-tri":
            let a = p("a", 3), h = p("h", 4)
            let bot = triVerts(a: a, y: 0), top = triVerts(a: a, y: CGFloat(h) * 0.9)
            polyEdges(bot + top, [(0, 1), (1, 2), (2, 0), (3, 4), (4, 5), (5, 3), (0, 3), (1, 4), (2, 5)],
                      labels: ["A", "B", "C", "A₁", "B₁", "C₁"])
        case "pyramid-tri":
            let a = p("a", 3), h = p("h", 3)
            let bot = triVerts(a: a, y: 0)
            let apex = SCNVector3(0, Float(h) * 0.9, 0)
            polyEdges(bot + [apex], [(0, 1), (1, 2), (2, 0), (0, 3), (1, 3), (2, 3)],
                      labels: ["A", "B", "C", "S"])
        case "pyramid-quad":
            let a = p("a", 3), h = p("h", 4)
            let s = Float(a) * 0.45
            let bot = [SCNVector3(-s, 0, -s), SCNVector3(s, 0, -s), SCNVector3(s, 0, s), SCNVector3(-s, 0, s)]
            let apex = SCNVector3(0, Float(h) * 0.9, 0)
            polyEdges(bot + [apex], [(0, 1), (1, 2), (2, 3), (3, 0), (0, 4), (1, 4), (2, 4), (3, 4)],
                      labels: ["A", "B", "C", "D", "S"])
        case "cylinder-unfold":
            let r = p("r", 2), h = p("h", 3)
            // 展开的矩形（长 2πr、宽 h）+ 进程驱动的卷起示意
            let w = CGFloat(2 * Double.pi * r) * 0.45, hh = CGFloat(h) * 0.9
            let rect = boxNode(w, hh, 0.05, color: glassColor, alpha: 0.7)
            rect.position = SCNVector3(0, hh / 2, 0)
            rect.eulerAngles = SCNVector3(0, Float((1 - progress) * 0.9), 0)
            g.addChildNode(rect)
            let lr = labelNode("长 2πr=\(String(format: "%.2f", 2 * Double.pi * r))　宽 h=\(String(format: "%g", h))",
                               size: 0.12, kind: .number)
            lr.position = SCNVector3(-1.4, -0.5, 0); g.addChildNode(lr)
            let cyl = cylinderNode(r: CGFloat(r) * 0.9, h: CGFloat(h) * 0.9, color: solidColor, alpha: 0.25)
            cyl.position = SCNVector3(Float(w / 2) + 1.6, Float(hh / 2), 0); g.addChildNode(cyl)
        case "cone-unfold":
            let r = p("r", 2), h = p("h", 3)
            let l = sqrt(r * r + h * h)
            let theta = 2 * Double.pi * r / l // 扇形圆心角（弧度）
            var sec: [SCNVector3] = [SCNVector3(0, 0, 0)]
            for i in 0...24 {
                let a = Double(i) / 24 * theta
                sec.append(SCNVector3(Float(l * 0.9 * cos(a)), Float(l * 0.9 * sin(a)), 0))
            }
            sec.append(SCNVector3(0, 0, 0))
            g.addChildNode(lineNode(points: sec, color: gold, name: "fx"))
            let lt = labelNode("扇形圆心角 θ=2πr/l=\(String(format: "%.0f", theta * 180 / Double.pi))°",
                               size: 0.12, kind: .number)
            lt.position = SCNVector3(-1.2, Float(l) * 0.9 + 0.3, 0); g.addChildNode(lt)
            let ll = labelNode("半径 l=\(String(format: "%.2f", l))　弧长 2πr", size: 0.12, kind: .number)
            ll.position = SCNVector3(-1.2, -0.5, 0); g.addChildNode(ll)
        case "sphere-section":
            let R = p("R", 3), d = p("d", 1)
            let sph = sphereNode(r: CGFloat(R) * 0.9, color: glassColor, alpha: 0.5)
            g.addChildNode(sph)
            let rr = sqrt(max(R * R - d * d, 0))
            var circ: [SCNVector3] = []
            for i in 0...48 {
                let a = Double(i) / 48 * 2 * Double.pi
                circ.append(SCNVector3(Float(rr * 0.9 * cos(a)), Float(d) * 0.9, Float(rr * 0.9 * sin(a))))
            }
            g.addChildNode(lineNode(points: circ, color: UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1), name: "fx"))
            let lr = labelNode("截面圆 r=√(R²−d²)=\(String(format: "%.2f", rr))", size: 0.12, kind: .number)
            lr.position = SCNVector3(0, Float(d) * 0.9 + 0.3, 0); g.addChildNode(lr)
            let lO = labelNode("O", kind: .letter)
            lO.position = SCNVector3(0.15, 0.15, 0); g.addChildNode(lO)
        default: // prism-hex
            let a = p("a", 2), h = p("h", 4)
            func hexVerts(y: CGFloat) -> [SCNVector3] {
                (0..<6).map { k in
                    let f = Double(k) / 6 * 2 * Double.pi
                    return SCNVector3(Float(a * 0.9 * cos(f)), Float(y), Float(a * 0.9 * sin(f)))
                }
            }
            let bot = hexVerts(y: 0), top = hexVerts(y: CGFloat(h) * 0.9)
            var edges: [(Int, Int)] = []
            for k in 0..<6 {
                edges.append((k, (k + 1) % 6)); edges.append((k + 6, (k + 1) % 6 + 6)); edges.append((k, k + 6))
            }
            polyEdges(bot + top, edges, labels: ["A", "B", "C", "D", "E", "F", "A₁", "B₁", "C₁", "D₁", "E₁", "F₁"])
        }
        // v9.9 Lane D 复核返工：rot（视角旋转）滑杆原先在 buildSolid/buildSphere 里完全不读，
        // 8 个带 rot 参数的模型拖了没反应；现绕 Y 轴整体旋转（与 mol3d/lattice3d/dna 同口径）。
        g.eulerAngles = SCNVector3(0, Float(p("rot", 0) * Double.pi / 180), 0)
        return g
    }

    // ---- 分子 3D（Batch 4）：球棍模型，数据驱动（atoms/bonds），CPK 配色 ----
    private func buildMol() -> SCNNode {
        let g = SCNNode()
        let rot = p("rot", 0) * Double.pi / 180
        let scale = p("scale", 1)
        let inner = SCNNode()
        inner.eulerAngles = SCNVector3(0, Float(rot), 0)
        inner.scale = SCNVector3(Float(scale), Float(scale), Float(scale))
        g.addChildNode(inner)
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；放进 inner，随分子旋转/缩放，与 lattice3d 同口径）
        inner.addChildNode(axesNode(len: 2.6))
        guard let atoms = model.data.atoms, !atoms.isEmpty else { return g }
        var pos: [SCNVector3] = []
        for at in atoms {
            guard at.count >= 4 else { continue }
            let el = at[0].stringValue
            let p3 = SCNVector3(Float(at[1].doubleValue), Float(at[2].doubleValue), Float(at[3].doubleValue))
            pos.append(p3)
            let (cr, cg, cb) = True3D.cpkColor(el)
            let ball = sphereNode(r: CGFloat(True3D.cpkRadius(el)),
                                  color: UIColor(red: CGFloat(cr), green: CGFloat(cg), blue: CGFloat(cb), alpha: 1))
            ball.position = p3; inner.addChildNode(ball)
            let l = labelNode(el, size: 0.14, kind: .letter)
            l.position = SCNVector3(p3.x + 0.18, p3.y + 0.18, p3.z); inner.addChildNode(l)
        }
        if let bonds = model.data.bonds {
            for b in bonds where b.count >= 3 {
                let i = b[0], j = b[1], order = b[2]
                guard i >= 0, j >= 0, i < pos.count, j < pos.count else { continue }
                let a = pos[i], c = pos[j]
                let dir = SCNVector3(c.x - a.x, c.y - a.y, c.z - a.z)
                let len = sqrt(dir.x * dir.x + dir.y * dir.y + dir.z * dir.z)
                guard len > 1e-6 else { continue }
                // 垂直偏移方向（双键/三键平行棍）
                var perp = SCNVector3(-dir.y, dir.x, 0)
                let plen = sqrt(perp.x * perp.x + perp.y * perp.y)
                if plen < 1e-6 { perp = SCNVector3(1, 0, 0) } else { perp = SCNVector3(perp.x / plen, perp.y / plen, 0) }
                if order == 0 {
                    // 氢键（虚线）：沿键方向画 3 段短棍，中间留空
                    for seg in 0..<3 {
                        let t0 = Float(seg) * 0.32, t1 = t0 + 0.2
                        let a3 = SCNVector3(a.x + dir.x * t0, a.y + dir.y * t0, a.z + dir.z * t0)
                        let c3 = SCNVector3(a.x + dir.x * t1, a.y + dir.y * t1, a.z + dir.z * t1)
                        inner.addChildNode(rodNode(from: a3, to: c3, r: 0.035, color: UIColor(white: 0.7, alpha: 1)))
                    }
                    continue
                }
                let offs: [Float] = order == 1 ? [0] : (order == 2 ? [-0.09, 0.09] : [-0.14, 0, 0.14])
                for off in offs {
                    let a2 = SCNVector3(a.x + perp.x * off, a.y + perp.y * off, a.z + perp.z * off)
                    let c2 = SCNVector3(c.x + perp.x * off, c.y + perp.y * off, c.z + perp.z * off)
                    inner.addChildNode(rodNode(from: a2, to: c2, r: 0.05, color: UIColor(white: 0.85, alpha: 1)))
                }
            }
        }
        return g
    }

    // MARK: - v9.6 Lane 2 Batch 5/6/7 新场景

    /// 3D 坐标架（成组，name == "coords"，坐标系开关控制，默认关）
    private func axesNode(len: CGFloat = 3.4, zLabel: String = "z") -> SCNNode {
        let c = SCNNode(); c.name = "coords"
        c.addChildNode(lineNode(points: [SCNVector3(-Float(len), 0, 0), SCNVector3(Float(len), 0, 0)], color: .lightGray))
        c.addChildNode(lineNode(points: [SCNVector3(0, -Float(len), 0), SCNVector3(0, Float(len), 0)], color: .lightGray))
        c.addChildNode(lineNode(points: [SCNVector3(0, 0, -Float(len)), SCNVector3(0, 0, Float(len))], color: .lightGray))
        let lx = labelNode("x", kind: .letter); lx.position = SCNVector3(Float(len) + 0.2, 0, 0); c.addChildNode(lx)
        let ly = labelNode("y", kind: .letter); ly.position = SCNVector3(0, Float(len) + 0.2, 0); c.addChildNode(ly)
        let lz = labelNode(zLabel, kind: .letter); lz.position = SCNVector3(0, 0, Float(len) + 0.2); c.addChildNode(lz)
        return c
    }

    private func ionColor(_ ion: String) -> UIColor {
        switch ion {
        case "Na+": return UIColor(red: 0.62, green: 0.45, blue: 0.95, alpha: 1)
        case "Cl-": return UIColor(red: 0.2, green: 0.85, blue: 0.2, alpha: 1)
        case "K+": return UIColor(red: 0.75, green: 0.55, blue: 1, alpha: 1)
        case "Ca2+": return UIColor(red: 1, green: 0.6, blue: 0.1, alpha: 1)
        case "O2-": return UIColor(red: 1, green: 0.2, blue: 0.2, alpha: 1)
        case "Mg2+": return UIColor(red: 0.1, green: 0.8, blue: 0.8, alpha: 1)
        case "Fe3+": return UIColor(red: 0.65, green: 0.35, blue: 0.15, alpha: 1)
        case "Cs+": return UIColor(red: 0.85, green: 0.65, blue: 1, alpha: 1)
        case "C": return UIColor(white: 0.25, alpha: 1)
        default: return .white
        }
    }

    // ---- 晶格：离子化合物画成晶格（返工：画成单个“分子”是概念错误）----
    private func buildLattice() -> SCNNode {
        let g = SCNNode()
        // B8 NaCl 型晶胞对比器：variant 页签切 NaCl/KCl/CaO/MgO（离子色/标签随变体）
        let shape = model.id == "chem-nacl"
            ? ["nacl", "kcl", "cao", "mgo"][min(max(Int(p("variant", 0)), 0), 3)]
            : (model.data.shape ?? "nacl")
        let n = max(2, Int(p("n", 2)))
        let rot = p("rot", 0) * Double.pi / 180
        let inner = SCNNode(); inner.eulerAngles = SCNVector3(0, Float(rot), 0); g.addChildNode(inner)
        inner.addChildNode(axesNode(len: 3.2))
        func ion(_ x: Double, _ y: Double, _ z: Double, r: Double, color: UIColor, label: String?) {
            let s = sphereNode(r: CGFloat(r), color: color)
            s.position = SCNVector3(Float(x), Float(y), Float(z)); inner.addChildNode(s)
            if let lb = label {
                let l = labelNode(lb, size: 0.13, kind: .letter)
                l.position = SCNVector3(Float(x) + 0.24, Float(y) + 0.24, Float(z)); inner.addChildNode(l)
            }
        }
        func numLabel(_ text: String, _ x: Double, _ y: Double, _ z: Double) {
            let l = labelNode(text, size: 0.13, kind: .number)
            l.position = SCNVector3(Float(x), Float(y), Float(z)); inner.addChildNode(l)
        }
        switch shape {
        case "nacl", "kcl", "cao", "mgo":
            // NaCl 型：阴阳离子交替的面心立方，间距 d，n×n×n 个晶胞示意
            let (cat, an, catL, anL): (UIColor, UIColor, String, String)
            switch shape {
            case "kcl": (cat, an, catL, anL) = (ionColor("K+"), ionColor("Cl-"), "K⁺", "Cl⁻")
            case "cao": (cat, an, catL, anL) = (ionColor("Ca2+"), ionColor("O2-"), "Ca²⁺", "O²⁻")
            case "mgo": (cat, an, catL, anL) = (ionColor("Mg2+"), ionColor("O2-"), "Mg²⁺", "O²⁻")
            default: (cat, an, catL, anL) = (ionColor("Na+"), ionColor("Cl-"), "Na⁺", "Cl⁻")
            }
            let d = 0.85, o = -d * Double(n - 1) / 2
            for i in 0..<n { for j in 0..<n { for k in 0..<n {
                let isCat = (i + j + k) % 2 == 0
                let lb: String? = (i == 0 && j == 0 && k == 0) ? catL : ((i == 1 && j == 0 && k == 0) ? anL : nil)
                ion(o + Double(i) * d, o + Double(j) * d, o + Double(k) * d,
                    r: isCat ? 0.24 : 0.3, color: isCat ? cat : an, label: lb)
            }}}
            numLabel("配位数 6", 0, d * Double(n - 1) / 2 + 0.7, 0)
        case "fe2o3":
            // 赤铁矿示意：两层 O²⁻（三角形排布）+ 层间 Fe³⁺，Fe:O = 4:6 = 2:3
            for layer in 0..<2 {
                let y = layer == 0 ? -0.7 : 0.7
                for i in 0..<3 {
                    let a = Double(i) * 2 * Double.pi / 3 + Double(layer) * Double.pi / 3
                    ion(cos(a) * 1.1, y, sin(a) * 1.1, r: 0.3, color: ionColor("O2-"),
                        label: (layer == 0 && i == 0) ? "O²⁻" : nil)
                }
            }
            for i in 0..<4 {
                let a = Double(i) * Double.pi / 2 + Double.pi / 4
                ion(cos(a) * 0.55, 0, sin(a) * 0.55, r: 0.24, color: ionColor("Fe3+"),
                    label: i == 0 ? "Fe³⁺" : nil)
            }
            numLabel("Fe³⁺:O²⁻ = 2:3", 0, 1.6, 0)
        case "caco3":
            // 方解石示意：Ca²⁺ 与平面三角形 CO₃²⁻ 交替
            for ix in 0..<2 { for iz in 0..<2 {
                let x = Double(ix) * 1.8 - 0.9, z = Double(iz) * 1.8 - 0.9
                ion(x, 0, z, r: 0.26, color: ionColor("Ca2+"), label: (ix == 0 && iz == 0) ? "Ca²⁺" : nil)
                let y = (ix + iz) % 2 == 0 ? 1.1 : -1.1
                let c = sphereNode(r: 0.16, color: ionColor("C"))
                c.position = SCNVector3(Float(x), Float(y), Float(z)); inner.addChildNode(c)
                for i in 0..<3 {
                    let a = Double(i) * 2 * Double.pi / 3
                    let ox = x + cos(a) * 0.42, oz = z + sin(a) * 0.42
                    ion(ox, y, oz, r: 0.2, color: ionColor("O2-"), label: nil)
                    inner.addChildNode(rodNode(from: SCNVector3(Float(x), Float(y), Float(z)),
                                               to: SCNVector3(Float(ox), Float(y), Float(oz)),
                                               r: 0.04, color: .white))
                }
                if ix == 0 && iz == 0 {
                    let l = labelNode("CO₃²⁻", size: 0.13, kind: .letter)
                    l.position = SCNVector3(Float(x) + 0.3, Float(y) + 0.3, Float(z)); inner.addChildNode(l)
                }
            }}
            numLabel("CO₃²⁻ 平面三角形", 0, 1.9, 0)
        case "graphite":
            // 石墨：两层六边形碳网，层间距示意
            for layer in 0..<2 {
                let y = layer == 0 ? -0.85 : 0.85
                var pts: [SCNVector3] = []
                for i in 0..<6 {
                    let a = Double(i) * Double.pi / 3
                    let pt = SCNVector3(Float(cos(a) * 1.0), Float(y), Float(sin(a) * 1.0))
                    pts.append(pt)
                    ion(Double(pt.x), y, Double(pt.z), r: 0.22, color: ionColor("C"),
                        label: (layer == 0 && i == 0) ? "C" : nil)
                }
                for i in 0..<6 {
                    inner.addChildNode(rodNode(from: pts[i], to: pts[(i + 1) % 6], r: 0.04, color: .white))
                }
            }
            inner.addChildNode(rodNode(from: SCNVector3(1.0, -0.85, 0), to: SCNVector3(1.0, 0.85, 0),
                                       r: 0.02, color: .lightGray))
            numLabel("层间距 335 pm", 1.5, 0, 0)
        default: // crystal：t=0 CsCl，t=1 金刚石
            if p("t", 0) < 0.5 {
                for ix in 0..<2 { for iy in 0..<2 { for iz in 0..<2 {
                    let x = Double(ix) * 1.8 - 0.9, y = Double(iy) * 1.8 - 0.9, z = Double(iz) * 1.8 - 0.9
                    ion(x, y, z, r: 0.26, color: ionColor("Cl-"),
                        label: (ix == 0 && iy == 0 && iz == 0) ? "Cl⁻" : nil)
                    inner.addChildNode(rodNode(from: SCNVector3(Float(x), Float(y), Float(z)),
                                               to: SCNVector3(0, 0, 0), r: 0.02, color: .white))
                }}}
                ion(0, 0, 0, r: 0.3, color: ionColor("Cs+"), label: "Cs⁺")
                numLabel("配位数 8", 0, 1.7, 0)
            } else {
                // 金刚石：立方体顶点 + 4 个体内碳，正四面体配位
                for ix in 0..<2 { for iy in 0..<2 { for iz in 0..<2 {
                    let x = Double(ix) * 1.8 - 0.9, y = Double(iy) * 1.8 - 0.9, z = Double(iz) * 1.8 - 0.9
                    ion(x, y, z, r: 0.22, color: ionColor("C"), label: nil)
                }}}
                let inners = [(0.45, 0.45, 0.45), (0.45, -0.45, -0.45), (-0.45, 0.45, -0.45), (-0.45, -0.45, 0.45)]
                for (idx, q) in inners.enumerated() {
                    ion(q.0, q.1, q.2, r: 0.22, color: ionColor("C"), label: idx == 0 ? "C" : nil)
                    // 与最近的顶点成键（示意：连向同号角）
                    let vx = q.0 > 0 ? 0.9 : -0.9, vy = q.1 > 0 ? 0.9 : -0.9, vz = q.2 > 0 ? 0.9 : -0.9
                    inner.addChildNode(rodNode(from: SCNVector3(Float(q.0), Float(q.1), Float(q.2)),
                                               to: SCNVector3(Float(vx), Float(vy), Float(vz)),
                                               r: 0.04, color: .white))
                }
                numLabel("配位数 4 · C—C 154 pm", 0, 1.7, 0)
            }
        }
        return g
    }

    // ---- 烧杯/试管反应：溶液颜色随进程变 + 气泡 + 金属条 + 离子标注 ----
    private func buildBeaker() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let shape = model.data.shape ?? "zn-cuso4"
        let prog = progress
        // v9.10 Lane E：c（浓度/流量/光照）原先在 10 个烧杯模型里是死参数（场景与读数都不读）；
        // 现按默认值归一接线（默认画面与默认读数不变）：酸类 c/1、滴定与水解 c/0.5、其余 c/2。
        let cRate: Double = {
            switch shape {
            case "caco3-hcl", "al-hcl", "mg-hcl", "benzene": return p("c", 1)
            case "neutralization", "salt-hydrolysis": return p("c", 0.5) / 0.5
            default: return p("c", 2) / 2
            }
        }()
        // 滴定终点进程（仅 neutralization）：NaOH 浓度加倍，终点约提前一半；默认 c=0.5 时仍为 0.95
        let endProg = min(0.95, max(0.2, 0.95 * 0.5 / max(p("c", 0.5), 0.05)))
        let colorT = shape == "neutralization" ? min(1.0, prog / endProg) : prog
        // 溶液颜色（起始 → 终了），按 shape
        let (c0, c1): (UIColor, UIColor)
        switch shape {
        case "zn-cuso4", "fe-cuso4": c0 = UIColor(red: 0.15, green: 0.45, blue: 0.95, alpha: 1); c1 = UIColor(red: 0.75, green: 0.85, blue: 0.9, alpha: 1)
        case "neutralization": c0 = UIColor(white: 0.95, alpha: 1); c1 = UIColor(red: 0.95, green: 0.5, blue: 0.65, alpha: 1)
        case "photosynthesis": c0 = UIColor(red: 0.5, green: 0.85, blue: 0.95, alpha: 1); c1 = UIColor(red: 0.5, green: 0.85, blue: 0.95, alpha: 1)
        case "esterification", "benzene": c0 = UIColor(white: 0.95, alpha: 1); c1 = UIColor(red: 0.95, green: 0.8, blue: 0.3, alpha: 1)
        default: c0 = UIColor(white: 0.95, alpha: 1); c1 = UIColor(white: 0.95, alpha: 1)
        }
        func mix(_ a: UIColor, _ b: UIColor, _ t: CGFloat) -> UIColor {
            var ar: CGFloat = 0, ag: CGFloat = 0, ab: CGFloat = 0, aa: CGFloat = 0
            var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0, ba: CGFloat = 0
            a.getRed(&ar, green: &ag, blue: &ab, alpha: &aa)
            b.getRed(&br, green: &bg, blue: &bb, alpha: &ba)
            return UIColor(red: ar + (br - ar) * t, green: ag + (bg - ag) * t,
                           blue: ab + (bb - ab) * t, alpha: 1)
        }
        // 烧杯玻璃（透明）+ 溶液
        let glass = cylinderNode(r: 1.3, h: 2.4, color: UIColor(white: 0.9, alpha: 1), alpha: 0.16)
        glass.position = SCNVector3(0, 1.2, 0); g.addChildNode(glass)
        let sol = cylinderNode(r: 1.15, h: 1.6, color: mix(c0, c1, CGFloat(colorT)), alpha: 0.85)
        sol.position = SCNVector3(0, 0.85, 0); g.addChildNode(sol)
        // 金属条 / 固体
        switch shape {
        case "zn-cuso4", "fe-cuso4":
            let strip = boxNode(0.18, 1.4, 0.08, color: shape == "zn-cuso4" ? UIColor(white: 0.75, alpha: 1) : UIColor(white: 0.5, alpha: 1))
            strip.position = SCNVector3(-0.6, 1.3, 0.7); strip.eulerAngles = SCNVector3(0, 0, 0.15); g.addChildNode(strip)
            // 析出的红色铜（随进程长大）
            let cu = sphereNode(r: CGFloat(0.08 + prog * 0.22), color: UIColor(red: 0.85, green: 0.35, blue: 0.15, alpha: 1))
            cu.position = SCNVector3(-0.6, 0.7, 0.7); g.addChildNode(cu)
            let l = labelNode(shape == "zn-cuso4" ? "Zn 片 + Cu 析出" : "Fe 钉 + Cu 析出", size: 0.13)
            l.position = SCNVector3(-1.3, 2.6, 0); g.addChildNode(l)
        case "caco3-hcl", "al-hcl", "mg-hcl":
            let solid = boxNode(0.5, 0.3, 0.4, color: UIColor(white: 0.85, alpha: 1))
            solid.position = SCNVector3(0, CGFloat(0.25 + (1 - prog) * 0.2), 0); g.addChildNode(solid)
            let l = labelNode(shape == "caco3-hcl" ? "CaCO₃ 固体" : (shape == "al-hcl" ? "Al 片" : "Mg 条"), size: 0.13)
            l.position = SCNVector3(-1.3, 2.6, 0); g.addChildNode(l)
        case "neutralization":
            let bur = cylinderNode(r: 0.09, h: 1.6, color: UIColor(white: 0.9, alpha: 1), alpha: 0.5)
            bur.position = SCNVector3(0.9, 3.0, 0); g.addChildNode(bur)
            let l = labelNode("滴定管 NaOH", size: 0.13); l.position = SCNVector3(0.4, 3.9, 0); g.addChildNode(l)
        case "h2-burn":
            // 淡蓝色火焰（圆锥）+ 上方干冷烧杯壁水雾；火焰高度随氢气流量 c 变化（默认 c=2 时不变）
            let flame = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: 0.35, height: 1.2))
            flame.geometry?.firstMaterial = mat(UIColor(red: 0.5, green: 0.75, blue: 1, alpha: 1))
            flame.position = SCNVector3(0, 0.9, 0)
            flame.scale = SCNVector3(1, Float(0.7 + 0.3 * cRate), 1)
            g.addChildNode(flame)
            for i in 0..<max(1, Int(prog * 6)) {
                let drop = sphereNode(r: 0.06, color: UIColor(red: 0.7, green: 0.9, blue: 1, alpha: 1))
                drop.position = SCNVector3(Float(-0.5 + Double(i) * 0.2), 2.6, 0.9); g.addChildNode(drop)
            }
            let l = labelNode("淡蓝色火焰 · 烧杯壁水雾", size: 0.13); l.position = SCNVector3(-1.3, 3.1, 0); g.addChildNode(l)
        case "photosynthesis":
            for i in 0..<3 {
                let leaf = boxNode(0.08, 0.9, 0.3, color: UIColor(red: 0.15, green: 0.7, blue: 0.3, alpha: 1))
                leaf.position = SCNVector3(Float(-0.5 + Double(i) * 0.5), 1.0, 0); leaf.eulerAngles = SCNVector3(0, 0, 0.2); g.addChildNode(leaf)
            }
            let l = labelNode("水草 + 光照 → O₂", size: 0.13); l.position = SCNVector3(-1.3, 2.6, 0); g.addChildNode(l)
        case "corrosion":
            let nail = rodNode(from: SCNVector3(-0.5, 0.3, 0.5), to: SCNVector3(0.5, 1.6, 0.5), r: 0.09, color: UIColor(white: 0.55, alpha: 1))
            g.addChildNode(nail)
            for i in 0..<max(1, Int(prog * 5)) {
                let rust = sphereNode(r: 0.09, color: UIColor(red: 0.6, green: 0.3, blue: 0.1, alpha: 1))
                rust.position = SCNVector3(Float(-0.3 + Double(i) * 0.18), Float(0.7 + Double(i) * 0.14), 0.5); g.addChildNode(rust)
            }
            let l = labelNode(p("t", 0) < 0.5 ? "吸氧腐蚀：铁锈" : "析氢腐蚀：H₂ 气泡", size: 0.13)
            l.position = SCNVector3(-1.3, 2.6, 0); g.addChildNode(l)
        case "salt-hydrolysis":
            // v9.10 Lane E：OH⁻ 示意点数随浓度 c 变化（默认 c=0.5 时 3 个）
            for i in 0..<max(1, Int(p("c", 0.5) * 6)) {
                let oh = sphereNode(r: 0.07, color: UIColor(red: 0.6, green: 0.5, blue: 0.95, alpha: 1))
                oh.position = SCNVector3(Float(-0.6 + Double(i % 3) * 0.6), Float(0.6 + Double(i / 3) * 0.5), 0.3); g.addChildNode(oh)
            }
            let l = labelNode("OH⁻（水解产生，随浓度变多）", size: 0.13); l.position = SCNVector3(-1.3, 2.6, 0); g.addChildNode(l)
        default: break
        }
        // 气泡（产气反应：气泡数随进程与浓度/流量/光照增加，位置确定性分布；默认 c 时与旧版一致）
        let gasShapes: Set<String> = ["caco3-hcl", "al-hcl", "mg-hcl", "photosynthesis", "respiration", "h2-burn"]
        if gasShapes.contains(shape) || (shape == "corrosion" && p("t", 0) >= 0.5) {
            let nB = min(24, max(1, Int(prog * 8 * cRate)))
            for i in 0..<nB {
                let b = sphereNode(r: 0.07, color: UIColor(white: 1, alpha: 1), alpha: 0.7)
                let ang = Double(i) * 2.4
                b.position = SCNVector3(Float(cos(ang) * 0.7), Float(0.5 + prog * 1.2 + Double(i % 3) * 0.3), Float(sin(ang) * 0.7))
                g.addChildNode(b)
            }
            let gl = labelNode(shape == "photosynthesis" ? "O₂↑" : (shape == "respiration" ? "CO₂↑" : "气体↑"), size: 0.13, kind: .letter)
            gl.position = SCNVector3(1.0, 2.2, 0); g.addChildNode(gl)
        }
        // 酯化/硝化：分层（上层油状物随进程出现；厚度随配比 c 变化，默认 c 时与旧版一致）
        if shape == "esterification" || shape == "benzene" {
            let layerF: Double = shape == "esterification"
                ? (p("c", 2) / (p("c", 2) + 1)) / (2.0 / 3.0) : p("c", 1)
            let top = cylinderNode(r: 1.15, h: CGFloat(0.25 + prog * 0.3 * layerF),
                                   color: UIColor(red: 0.95, green: 0.8, blue: 0.3, alpha: 1), alpha: 0.9)
            top.position = SCNVector3(0, 1.55, 0); g.addChildNode(top)
            let l = labelNode(shape == "esterification" ? "上层：乙酸乙酯（油状）" : "下层：硝基苯（黄色油状）", size: 0.13)
            l.position = SCNVector3(-1.3, 2.6, 0); g.addChildNode(l)
        }
        // 离子身份标注（微观标准：离子带电荷标注）
        let ionText: String
        switch shape {
        case "zn-cuso4": ionText = "Zn²⁺ / Cu²⁺ / SO₄²⁻"
        case "fe-cuso4": ionText = "Fe²⁺ / Cu²⁺ / SO₄²⁻"
        case "caco3-hcl": ionText = "Ca²⁺ / H⁺ / CO₃²⁻"
        case "neutralization": ionText = "H⁺ + OH⁻ → H₂O"
        case "salt-hydrolysis": ionText = "CH₃COO⁻ + H₂O ⇌ CH₃COOH + OH⁻"
        case "photosynthesis": ionText = "CO₂ + H₂O → O₂"
        case "respiration": ionText = "C₆H₁₂O₆ + O₂ → CO₂ + H₂O"
        default: ionText = ""
        }
        if !ionText.isEmpty {
            let il = labelNode(ionText, size: 0.12, kind: .letter)
            il.position = SCNVector3(-1.3, -0.4, 0); g.addChildNode(il)
        }
        return g
    }

    // ---- 电解/原电池：电极 + 离子移动轨迹 + 电子流 ----
    private func buildElectro() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let shape = model.data.shape ?? "electrolysis-water"
        let prog = progress
        // 电解槽（透明）+ 溶液
        let cell = boxNode(2.6, 1.8, 1.2, color: UIColor(white: 0.9, alpha: 1), alpha: 0.14)
        cell.position = SCNVector3(0, 0.9, 0); g.addChildNode(cell)
        let sol = boxNode(2.4, 1.2, 1.0, color: UIColor(red: 0.6, green: 0.85, blue: 1, alpha: 1), alpha: 0.5)
        sol.position = SCNVector3(0, 0.65, 0); g.addChildNode(sol)
        if shape == "electrolysis-water" {
            // 两电极 + 电源
            for (x, name) in [(-0.9, "阴极 (−)"), (0.9, "阳极 (+)")] {
                let plate = boxNode(0.12, 1.5, 0.8, color: UIColor(white: 0.5, alpha: 1))
                plate.position = SCNVector3(Float(x), 1.2, 0); g.addChildNode(plate)
                let l = labelNode(name, size: 0.13); l.position = SCNVector3(Float(x) - 0.3, 2.2, 0); g.addChildNode(l)
            }
            let bat = boxNode(0.7, 0.5, 0.4, color: UIColor(red: 0.9, green: 0.3, blue: 0.2, alpha: 1))
            bat.position = SCNVector3(0, 2.6, 0); g.addChildNode(bat)
            let bl = labelNode("直流电源", size: 0.13); bl.position = SCNVector3(-0.4, 3.0, 0); g.addChildNode(bl)
            // 气泡：阴极 H₂ 是阳极 O₂ 的 2 倍
            for i in 0..<max(1, Int(prog * 8)) {
                let b = sphereNode(r: 0.07, color: .white, alpha: 0.75)
                b.position = SCNVector3(-0.9, Float(0.4 + Double(i % 4) * 0.3), 0.5); g.addChildNode(b)
            }
            for i in 0..<max(1, Int(prog * 4)) {
                let b = sphereNode(r: 0.07, color: .white, alpha: 0.75)
                b.position = SCNVector3(0.9, Float(0.4 + Double(i % 4) * 0.3), 0.5); g.addChildNode(b)
            }
            let hl = labelNode("H₂↑（阴极，多）", size: 0.13, kind: .letter); hl.position = SCNVector3(-1.5, 2.2, 0); g.addChildNode(hl)
            let ol = labelNode("O₂↑（阳极，少）", size: 0.13, kind: .letter); ol.position = SCNVector3(0.7, 2.2, 0); g.addChildNode(ol)
            // 微观离子移动：H⁺ 移向阴极、OH⁻ 移向阳极（位置随进程移动，箭头 fx）
            let hx = -0.9 + (1 - prog) * 0.8
            g.addChildNode(arrowNode(from: SCNVector3(Float(hx), 0.6, 0.6), to: SCNVector3(-0.9, 0.6, 0.6), color: .cyan))
            let hpl = labelNode("H⁺", size: 0.13, kind: .letter); hpl.position = SCNVector3(Float(hx), 0.85, 0.6); g.addChildNode(hpl)
            let ox = 0.9 - (1 - prog) * 0.8
            g.addChildNode(arrowNode(from: SCNVector3(Float(ox), 1.1, 0.6), to: SCNVector3(0.9, 1.1, 0.6), color: UIColor(red: 1, green: 0.6, blue: 0.6, alpha: 1)))
            let ohl = labelNode("OH⁻", size: 0.13, kind: .letter); ohl.position = SCNVector3(Float(ox), 1.35, 0.6); g.addChildNode(ohl)
        } else {
            // 原电池系列：t=0 铜锌 / 1 银锌 / 2 氢氧燃料电池
            let t = p("t", 0)
            let (negL, posL): (String, String) = t < 0.5 ? ("Zn 负极" , "Cu 正极") : (t < 1.5 ? ("Zn 负极", "Ag 正极") : ("H₂ 负极", "O₂ 正极"))
            for (x, name, col) in [(-0.9, negL, UIColor(white: 0.75, alpha: 1)), (0.9, posL, UIColor(red: 0.85, green: 0.4, blue: 0.2, alpha: 1))] {
                let plate = boxNode(0.12, 1.5, 0.8, color: col)
                plate.position = SCNVector3(Float(x), 1.2, 0); g.addChildNode(plate)
                let l = labelNode(name, size: 0.13); l.position = SCNVector3(Float(x) - 0.35, 2.2, 0); g.addChildNode(l)
            }
            // 导线 + 用电器（灯泡示意）+ 电子流 e⁻
            g.addChildNode(rodNode(from: SCNVector3(-0.9, 2.0, 0), to: SCNVector3(0.9, 2.0, 0), r: 0.04, color: UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1)))
            let bulb = sphereNode(r: 0.22, color: UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1))
            bulb.position = SCNVector3(0, 2.0, 0); g.addChildNode(bulb)
            for i in 0..<5 {
                let e = sphereNode(r: 0.06, color: .cyan)
                let fx = -0.9 + (prog + Double(i) * 0.2).truncatingRemainder(dividingBy: 1.0) * 1.8
                e.position = SCNVector3(Float(fx), 2.0, 0); g.addChildNode(e)
            }
            let el = labelNode("e⁻：负极 → 正极", size: 0.13, kind: .letter); el.position = SCNVector3(-0.7, 2.5, 0); g.addChildNode(el)
            // 盐桥（U 形管示意）+ 离子
            g.addChildNode(rodNode(from: SCNVector3(-0.4, 0.3, -0.55), to: SCNVector3(0.4, 0.3, -0.55), r: 0.08, color: UIColor(red: 0.7, green: 0.9, blue: 1, alpha: 1)))
            let sl = labelNode("盐桥 K⁺ / NO₃⁻", size: 0.13, kind: .letter); sl.position = SCNVector3(-0.5, -0.3, -0.55); g.addChildNode(sl)
            if t >= 1.5 {
                let fl = labelNode("燃料电池：2H₂ + O₂ = 2H₂O", size: 0.13); fl.position = SCNVector3(-1.2, 2.9, 0); g.addChildNode(fl)
            }
        }
        return g
    }


    // ---- 化学标杆 chembench3d：共享定义通用解释器 ----
    // 装置/材质/微观粒子/标注/读数全部来自 demo-chem-benchmark.json 的 bench 字段
    // （与 Android 字节一致）；本函数只负责把定义翻译成 SceneKit 节点。
    // 当前步骤的部件加金色自发光高亮、标注变金色，与下方步骤文案同步；
    // 坐标/字母/数值/纯模型开关照常生效（标注走 lbl-*、轨迹与引线走 fx）。
    private func benchShowOK(_ show: BenchShow?) -> Bool {
        guard let show else { return true }
        func ok(_ k: String?, _ op: String?, _ v: Double?) -> Bool {
            guard let k, let op, let v else { return true }
            let x = p(k, 0)
            switch op {
            case ">=": return x >= v
            case "<": return x < v
            case ">": return x > v
            case "<=": return x <= v
            default: return true
            }
        }
        return ok(show.k, show.op, show.v) && ok(show.k2, show.op2, show.v2)
            && ok(show.k3, show.op3, show.v3)
    }

    private func benchColor(_ c: [Double], alpha: CGFloat = 1) -> UIColor {
        UIColor(red: CGFloat(c.indices.contains(0) ? c[0] : 1),
                green: CGFloat(c.indices.contains(1) ? c[1] : 1),
                blue: CGFloat(c.indices.contains(2) ? c[2] : 1), alpha: alpha)
    }

    private func benchMaterial(_ part: BenchPart, color: [Double], alpha: Double,
                               highlight: Bool) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased // B0：标杆材质预设同走 PBR（flame/gas 下方改 constant）
        m.diffuse.contents = benchColor(color)
        m.transparency = CGFloat(alpha)
        if alpha < 1 { m.writesToDepthBuffer = false; m.fresnelExponent = 2.0 }
        // v10 材质再分配：flame 此前被滥用到球/盒/杆等实体（constant 自发光=平面假感）；
        // 只保留给锥形真火焰与细杆轨迹/场线，其余实体降为 plastic PBR 有光影。
        let effectiveMat = (part.mat == "flame" && part.type != "cone" && part.type != "rod")
            ? "plastic" : part.mat
        switch effectiveMat {
        case "glass":
            m.roughness.contents = 0.08; m.metalness.contents = 0.0
            m.isDoubleSided = true
        case "liquid":
            m.roughness.contents = 0.10; m.metalness.contents = 0.0
        case "metal":
            m.roughness.contents = 0.22; m.metalness.contents = 0.9
        case "rubber":
            m.roughness.contents = 0.9; m.metalness.contents = 0.0
        case "ceramic":
            m.roughness.contents = 0.30; m.metalness.contents = 0.0
        case "flame", "gas":
            m.lightingModel = .constant
            m.emission.contents = benchColor(color)
            m.isDoubleSided = true
        default: // plastic
            m.roughness.contents = 0.42; m.metalness.contents = 0.05
        }
        if highlight && effectiveMat != "glass" {
            m.emission.contents = UIColor(red: 0.45, green: 0.32, blue: 0.05, alpha: 1)
        }
        return m
    }

    private func buildChemBench() -> SCNNode {
        let g = SCNNode()
        g.addChildNode(axesNode(len: 3.4))
        guard let bench = model.data.bench else { return g }
        let prog = progress
        let stepCount = max(model.data.steps?.count ?? 1, 1)
        let curStep = min(Int(prog * Double(stepCount)), stepCount - 1)
        func v3(_ a: [Double]?) -> SCNVector3 {
            guard let a, a.count >= 3 else { return SCNVector3Zero }
            return SCNVector3(Float(a[0]), Float(a[1]), Float(a[2]))
        }
        // ---- 部件 ----
        for part in bench.parts where benchShowOK(part.show) {
            var pos = part.pos ?? [0, 0, 0]
            var scale = part.scale ?? [1, 1, 1]
            var alpha = part.alpha
            var color = part.color
            var size = part.size ?? []
            var needleDeg: Double? = nil
            var moveOff = [0.0, 0.0, 0.0]
            if let a = part.anim, a.kind == "move", let d = a.delta, d.count >= 3 {
                let u = min(max((prog - a.t0) / max(a.t1 - a.t0, 1e-9), 0), 1)
                moveOff = [d[0] * u, d[1] * u, d[2] * u]
                if pos.count >= 3 { pos = [pos[0] + moveOff[0], pos[1] + moveOff[1], pos[2] + moveOff[2]] }
            }
            if let a = part.anim {
                let u = min(max((prog - a.t0) / max(a.t1 - a.t0, 1e-9), 0), 1)
                switch a.kind {
                case "grow", "shrink":
                    let f = (a.from ?? 1) + ((a.to ?? 1) - (a.from ?? 1)) * u
                    scale = scale.map { $0 * f }
                case "growFade":
                    let f = (a.from ?? 1) + ((a.to ?? 1) - (a.from ?? 1)) * u
                    scale = scale.map { $0 * f }
                    alpha = (a.alphaFrom ?? alpha) + ((a.alphaTo ?? alpha) - (a.alphaFrom ?? alpha)) * u
                case "fade":
                    alpha = (a.from ?? alpha) + ((a.to ?? alpha) - (a.from ?? alpha)) * u
                case "level": // 底锚定：液面升降
                    let h = (a.from ?? 0) + ((a.to ?? 0) - (a.from ?? 0)) * u
                    if size.count >= 3 { size[2] = h }
                    if pos.count >= 2 { pos[1] = (a.base ?? 0) + h / 2 }
                case "levelTop": // 顶锚定：气柱自上而下生长
                    let h = (a.from ?? 0) + ((a.to ?? 0) - (a.from ?? 0)) * u
                    if size.count >= 3 { size[2] = h }
                    if pos.count >= 2 { pos[1] = (a.top ?? 0) - h / 2 }
                case "flame":
                    let f = 0.85 + 0.3 * abs(sin(prog * 40 + (pos.first ?? 0) * 7))
                    if scale.count >= 2 { scale[1] *= f }
                    if pos.count >= 2 { pos[1] += (f - 1) * 0.2 }
                case "orbit": // 钠球在液面游动并缩小
                    let c = a.center ?? pos
                    let th = u * (a.turns ?? 1) * 2 * Double.pi
                    let r = a.radius ?? 0.5
                    pos = [c[0] + r * cos(th), c[1] + 0.03 * sin(th * 3), c[2] + r * 0.55 * sin(th)]
                    let f = (a.shrinkFrom ?? 1) + ((a.shrinkTo ?? 1) - (a.shrinkFrom ?? 1)) * u
                    scale = scale.map { $0 * f }
                case "needle":
                    needleDeg = (a.from ?? 0) + ((a.to ?? 0) - (a.from ?? 0)) * u
                case "colorTo":
                    if let c2 = a.color2 {
                        // 拆步并标注类型：原单表达式触发编译器 type-check 超时（CI 红）
                        var mixed: [Double] = []
                        for i in 0..<3 {
                            let from: Double = color.indices.contains(i) ? color[i] : 1
                            let to: Double = c2.indices.contains(i) ? c2[i] : 1
                            mixed.append(from + (to - from) * u)
                        }
                        color = mixed
                    }
                default: break
                }
            }
            let highlight = part.step == curStep
            let node = SCNNode()
            switch part.type {
            case "box":
                guard size.count >= 3 else { continue }
                node.geometry = SCNBox(width: CGFloat(size[0]), height: CGFloat(size[1]),
                                       length: CGFloat(size[2]), chamferRadius: 0.01)
            case "cyl":
                guard size.count >= 3 else { continue }
                let geo = SCNCone(topRadius: CGFloat(size[0]), bottomRadius: CGFloat(size[1]),
                                   height: CGFloat(size[2]))
                geo.radialSegmentCount = 48
                node.geometry = geo
            case "cone":
                guard size.count >= 2 else { continue }
                node.geometry = SCNCone(topRadius: 0, bottomRadius: CGFloat(size[0]),
                                        height: CGFloat(size[1]))
            case "sphere":
                guard size.count >= 1 else { continue }
                let geo = SCNSphere(radius: CGFloat(size[0])); geo.segmentCount = 48
                node.geometry = geo
            case "torus":
                guard size.count >= 2 else { continue }
                // 规格约定：torus 默认环在 XY 平面；SCNTorus 环在 XZ 平面，先转 90° 对齐
                let geo = SCNTorus(ringRadius: CGFloat(size[0]), pipeRadius: CGFloat(size[1]))
                geo.ringSegmentCount = 48; geo.pipeSegmentCount = 24
                node.geometry = geo
                node.eulerAngles = SCNVector3(Float.pi / 2, 0, 0)
            case "rod":
                var a = v3(part.from), b = v3(part.to)
                a = SCNVector3(a.x + Float(moveOff[0]), a.y + Float(moveOff[1]), a.z + Float(moveOff[2]))
                b = SCNVector3(b.x + Float(moveOff[0]), b.y + Float(moveOff[1]), b.z + Float(moveOff[2]))
                if let deg = needleDeg, let pivot = part.anim?.pivot, pivot.count >= 3 {
                    let th = deg * Double.pi / 180
                    func rotZ(_ q: SCNVector3) -> SCNVector3 {
                        let dx = Double(q.x) - pivot[0], dy = Double(q.y) - pivot[1]
                        return SCNVector3(Float(pivot[0] + dx * cos(th) - dy * sin(th)),
                                          Float(pivot[1] + dx * sin(th) + dy * cos(th)), q.z)
                    }
                    a = rotZ(a); b = rotZ(b)
                }
                let rod = rodNode(from: a, to: b, r: CGFloat(size.first ?? 0.04),
                                  color: benchColor(color), alpha: CGFloat(alpha))
                rod.geometry?.firstMaterial = benchMaterial(part, color: color, alpha: alpha,
                                                            highlight: highlight)
                g.addChildNode(rod)
                continue
            case "face":
                // 数学面片（B7 立体几何面）：多边形扇形三角化，双面半透明
                guard let pts = part.points, pts.count >= 3 else { continue }
                let verts = pts.map { v3($0) }
                var idx: [Int32] = []
                for i in 1..<(verts.count - 1) { idx += [0, Int32(i), Int32(i + 1)] }
                let src = SCNGeometrySource(vertices: verts)
                let el = SCNGeometryElement(indices: idx, primitiveType: .triangles)
                let geo = SCNGeometry(sources: [src], elements: [el])
                let m = benchMaterial(part, color: color, alpha: alpha, highlight: highlight)
                m.isDoubleSided = true
                geo.firstMaterial = m
                let fn = SCNNode(geometry: geo)
                fn.position = SCNVector3(Float(moveOff[0]), Float(moveOff[1]), Float(moveOff[2]))
                g.addChildNode(fn)
                continue
            case "tube":
                guard let rawPts = part.points, rawPts.count >= 2 else { continue }
                let pts = rawPts.map { [$0[0] + moveOff[0], $0[1] + moveOff[1], $0[2] + moveOff[2]] }
                let m = benchMaterial(part, color: color, alpha: alpha, highlight: highlight)
                for i in 0..<(pts.count - 1) {
                    let seg = rodNode(from: v3(pts[i]), to: v3(pts[i + 1]),
                                      r: CGFloat(size.first ?? 0.05),
                                      color: benchColor(color), alpha: CGFloat(alpha))
                    seg.geometry?.firstMaterial = m
                    g.addChildNode(seg)
                    let joint = sphereNode(r: CGFloat(size.first ?? 0.05),
                                           color: benchColor(color), alpha: CGFloat(alpha))
                    joint.geometry?.firstMaterial = m
                    joint.position = v3(pts[i + 1])
                    g.addChildNode(joint)
                }
                continue
            default:
                continue
            }
            node.geometry?.firstMaterial = benchMaterial(part, color: color, alpha: alpha,
                                                         highlight: highlight)
            node.position = v3(pos)
            node.scale = SCNVector3(Float(scale.indices.contains(0) ? scale[0] : 1),
                                    Float(scale.indices.contains(1) ? scale[1] : 1),
                                    Float(scale.indices.contains(2) ? scale[2] : 1))
            if let rot = part.rot, rot.count >= 3 {
                // torus 已预转 90°，规格 rot 在其基础上叠加
                let baseX: Float = part.type == "torus" ? Float.pi / 2 : 0
                node.eulerAngles = SCNVector3(baseX + Float(rot[0] * Double.pi / 180),
                                              Float(rot[1] * Double.pi / 180),
                                              Float(rot[2] * Double.pi / 180))
            }
            g.addChildNode(node)
        }
        // ---- 微观粒子流（电子/离子/分子/气泡，沿轨迹随进程移动）----
        for ps in bench.particles where benchShowOK(ps.show) {
            if let gate = ps.gate, gate.count >= 2, prog < gate[0] || prog > gate[1] { continue }
            let pts = ps.path.map { v3($0) }
            guard pts.count >= 2 else { continue }
            if ps.trail {
                let trail = lineNode(points: pts, color: benchColor(ps.color), name: "fx")
                trail.geometry?.firstMaterial?.transparency = 0.35
                g.addChildNode(trail)
            }
            // 轨迹弧长参数化
            var lens: [Double] = []
            var total = 0.0
            for i in 0..<(pts.count - 1) {
                let dx = Double(pts[i + 1].x - pts[i].x), dy = Double(pts[i + 1].y - pts[i].y)
                let dz = Double(pts[i + 1].z - pts[i].z)
                let l = sqrt(dx * dx + dy * dy + dz * dz)
                lens.append(l); total += l
            }
            func pathPos(_ f: Double) -> SCNVector3 {
                var d = (f - floor(f)) * total
                for i in 0..<lens.count {
                    if d <= lens[i] || i == lens.count - 1 {
                        let t = Float(d / max(lens[i], 1e-9))
                        return SCNVector3(pts[i].x + (pts[i + 1].x - pts[i].x) * t,
                                          pts[i].y + (pts[i + 1].y - pts[i].y) * t,
                                          pts[i].z + (pts[i + 1].z - pts[i].z) * t)
                    }
                    d -= lens[i]
                }
                return pts[pts.count - 1]
            }
            for i in 0..<max(ps.count, 0) {
                var c = pathPos(prog * ps.speed + Double(i) / Double(max(ps.count, 1)))
                if ps.jitter > 0 {
                    c.x += Float(ps.jitter * sin(Double(i) * 2.4 + prog * 9))
                    c.z += Float(ps.jitter * 0.6 * cos(Double(i) * 1.7))
                }
                if let atoms = ps.atoms {
                    // 球棍分子：原子球 + 键杆
                    for at in atoms {
                        let s = sphereNode(r: CGFloat(at.r), color: benchColor(at.color), alpha: 0.95)
                        s.position = SCNVector3(c.x + Float(at.off.indices.contains(0) ? at.off[0] : 0),
                                                c.y + Float(at.off.indices.contains(1) ? at.off[1] : 0),
                                                c.z + Float(at.off.indices.contains(2) ? at.off[2] : 0))
                        g.addChildNode(s)
                    }
                    for bond in ps.bonds ?? [] where bond.count >= 2
                        && atoms.indices.contains(bond[0]) && atoms.indices.contains(bond[1]) {
                        let a = atoms[bond[0]].off, b = atoms[bond[1]].off
                        g.addChildNode(rodNode(
                            from: SCNVector3(c.x + Float(a[0]), c.y + Float(a[1]), c.z + Float(a[2])),
                            to: SCNVector3(c.x + Float(b[0]), c.y + Float(b[1]), c.z + Float(b[2])),
                            r: 0.022, color: .white, alpha: 0.85))
                    }
                } else {
                    let s = sphereNode(r: CGFloat(ps.r), color: benchColor(ps.color),
                                       alpha: CGFloat(ps.alpha))
                    s.position = c
                    g.addChildNode(s)
                }
            }
            // 粒子身份标注：钉在轨迹中点上方（静态，避免随粒子移动互相重叠）
            let mid = pathPos(0.5)
            let pl = labelNode(ps.label, size: 0.115,
                               color: ps.step == curStep
                                   ? UIColor(red: 1, green: 0.88, blue: 0.5, alpha: 1) : .white,
                               kind: .letter)
            pl.position = SCNVector3(mid.x - 0.18, mid.y + 0.24, mid.z + 0.3)
            g.addChildNode(pl)
        }
        // ---- 装置标注 + 引线（当前步金色，其余半透明）----
        for l in bench.labels where benchShowOK(l.show) {
            let kind: True3DLabelKind = l.kind == "letter" ? .letter
                : (l.kind == "number" ? .number : .other)
            let on = l.step == -1 || l.step == curStep
            let col = l.step == curStep
                ? UIColor(red: 1, green: 0.88, blue: 0.5, alpha: 1)
                : UIColor(white: 1, alpha: on ? 1 : 0.45)
            let node = labelNode(l.text, size: CGFloat(l.size), color: col, kind: kind)
            node.position = v3(l.pos)
            g.addChildNode(node)
            if let leader = l.leader {
                let line = lineNode(points: [v3(l.pos), v3(leader)],
                                    color: UIColor(white: 1, alpha: 0.5), name: "fx")
                line.geometry?.firstMaterial?.transparency = 0.5
                g.addChildNode(line)
            }
        }
        return g
    }

    // ---- 工业流程：塔器 + 管线 + 阶段高亮 ----
    private func buildPlant() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O1：坐标系开关推广到全部场景（默认关；与 field3d/groove3d/lattice3d/curve3d/bio3d 同口径）
        g.addChildNode(axesNode(len: 3.4))
        let shape = model.data.shape ?? "nitric-acid"
        let stage = min(2, Int(progress * 3))
        let towers = shape == "nitric-acid"
            ? ["氧化炉", "冷却氧化", "吸收塔"]
            : (p("t", 0) < 0.5 ? ["浓缩氧化", "吹出 Br₂", "吸收蒸馏"] : ["晒盐母液", "沉淀 Mg(OH)₂", "电解 MgCl₂"])
        for i in 0..<3 {
            let x = Double(i) * 1.9 - 1.9
            let tower = cylinderNode(r: 0.55, h: 2.0, color: i == stage ? UIColor(red: 0.95, green: 0.6, blue: 0.15, alpha: 1) : UIColor(white: 0.55, alpha: 1))
            tower.position = SCNVector3(Float(x), 1.1, 0); g.addChildNode(tower)
            let l = labelNode("\(i + 1). \(towers[i])", size: 0.13)
            l.position = SCNVector3(Float(x) - 0.5, 2.5, 0); g.addChildNode(l)
            if i < 2 {
                g.addChildNode(arrowNode(from: SCNVector3(Float(x) + 0.6, 1.1, 0),
                                         to: SCNVector3(Float(x) + 1.3, 1.1, 0),
                                         color: UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1)))
            }
        }
        let note = shape == "nitric-acid" ? "NH₃ → NO → NO₂ → HNO₃" : (p("t", 0) < 0.5 ? "Br⁻ → Br₂ → Br₂（提溴）" : "Mg²⁺ → Mg(OH)₂ → Mg（提镁）")
        let nl = labelNode(note, size: 0.13, kind: .letter); nl.position = SCNVector3(-1.4, -0.5, 0); g.addChildNode(nl)
        return g
    }

    // ---- 数学曲线 3D：平面曲线画在 3D 坐标面上（z=0），发光管状线 + 关键点标注 ----
    private func buildCurve() -> SCNNode {
        let g = SCNNode()
        let shape = model.data.shape ?? "func"
        let s: CGFloat = 0.42 // 数学单位 → 场景单位
        func M(_ x: Double, _ y: Double) -> SCNVector3 { SCNVector3(Float(x * Double(s)), Float(y * Double(s)), 0) }
        func M3(_ x: Double, _ y: Double, _ z: Double) -> SCNVector3 { SCNVector3(Float(x * Double(s)), Float(y * Double(s)), Float(z * Double(s))) }
        g.addChildNode(axesNode(len: 3.4))
        func curveLine(_ pts: [SCNVector3], color: UIColor, name: String? = nil) {
            guard pts.count >= 2 else { return }
            g.addChildNode(lineNode(points: pts, color: color, name: name))
        }
        func dot(_ pt: SCNVector3, color: UIColor, r: CGFloat = 0.09) {
            let d = sphereNode(r: r, color: color); d.position = pt; g.addChildNode(d)
        }
        func lbl(_ text: String, _ pt: SCNVector3, kind: True3DLabelKind = .letter, size: CGFloat = 0.13) {
            let l = labelNode(text, size: size, kind: kind)
            l.position = SCNVector3(pt.x + 0.15, pt.y + 0.15, pt.z); g.addChildNode(l)
        }
        switch shape {
        case "func":
            if let expr = model.data.expr {
                let segs = sampleFunction(expr: expr, params: params, xRange: -6...6, steps: 240)
                for seg in segs { curveLine(seg.map { M($0.x, $0.y) }, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1)) }
                let feats = functionFeatures(segments: segs)
                for zx in feats.zeros { dot(M(zx, 0), color: .green); lbl(String(format: "零点 %.2f", zx), M(zx, 0), kind: .number) }
                for ex in feats.extrema { dot(M(ex.x, ex.y), color: .orange); lbl(String(format: "(%.2f, %.2f)", ex.x, ex.y), M(ex.x, ex.y), kind: .number) }
                // 渐近线（竖直）：从表达式里找分母为零的近似位置——用采样断点处标出
                if segs.count >= 2 {
                    let brk = ((segs[0].last?.x ?? 0) + (segs[1].first?.x ?? 0)) / 2
                    curveLine([M(brk, -6), M(brk, 6)], color: UIColor(white: 0.7, alpha: 1), name: "fx")
                    lbl("渐近线", M(brk, 5.5), kind: .letter)
                }
            }
        case "conic-ellipse", "conic-ellipse-focus":
            let a = p("a", 3), b = p("b", 2)
            var pts: [SCNVector3] = []
            for i in 0...120 { let t = Double(i) / 120 * 2 * Double.pi; pts.append(M(a * cos(t), b * sin(t))) }
            curveLine(pts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1))
            let c = sqrt(max(a * a - b * b, 0))
            dot(M(c, 0), color: .red); lbl("F₂", M(c, 0))
            dot(M(-c, 0), color: .red); lbl("F₁", M(-c, 0))
            // BENCHMARK-3D math-conic-ellipse（圆锥曲线标杆伴随）：顶点字母齐全 + 长短轴虚线 + 准线虚线
            dot(M(a, 0), color: .white); lbl("A₂", M(a, 0))
            dot(M(-a, 0), color: .white); lbl("A₁", M(-a, 0))
            dot(M(0, b), color: .white); lbl("B₂", M(0, b))
            dot(M(0, -b), color: .white); lbl("B₁", M(0, -b))
            dot(M(0, 0), color: .white); lbl("O", M(0, 0))
            g.addChildNode(dashedRodNode(from: M(-a, 0), to: M(a, 0), color: UIColor(white: 0.8, alpha: 1)))
            g.addChildNode(dashedRodNode(from: M(0, -b), to: M(0, b), color: UIColor(white: 0.8, alpha: 1)))
            let ecc = a > 0 ? c / a : 0
            if ecc > 0.01 {
                let dx = a / ecc // 准线 x=±a²/c=±a/e
                g.addChildNode(dashedRodNode(from: M(dx, -b - 1), to: M(dx, b + 1),
                                             color: UIColor(red: 1, green: 0.8, blue: 0.25, alpha: 1)))
                g.addChildNode(dashedRodNode(from: M(-dx, -b - 1), to: M(-dx, b + 1),
                                             color: UIColor(red: 1, green: 0.8, blue: 0.25, alpha: 1)))
                lbl("准线 x=a²/c", M(dx, b + 1.1))
                lbl("准线 x=−a²/c", M(-dx - 2.2, b + 1.1))
            }
            lbl(String(format: "c=%.2f e=c/a=%.2f |PF₁|+|PF₂|=2a=%.1f", c, ecc, 2 * a),
                M(-a, -b - 1.1), kind: .number)
        case "conic-hyperbola", "conic-hyperbola-asym":
            let a = p("a", 2), b = p("b", 2)
            for sgn in [-1.0, 1.0] {
                var pts: [SCNVector3] = []
                for i in 0...60 {
                    let x = a + Double(i) / 60 * 4
                    let y = b * sqrt(max(x * x / (a * a) - 1, 0))
                    pts.append(M(sgn * x, y))
                }
                curveLine(pts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1))
                var pts2: [SCNVector3] = []
                for i in 0...60 {
                    let x = a + Double(i) / 60 * 4
                    let y = b * sqrt(max(x * x / (a * a) - 1, 0))
                    pts2.append(M(sgn * x, -y))
                }
                curveLine(pts2, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1))
            }
            curveLine([M(-6, -6 * b / a), M(6, 6 * b / a)], color: UIColor(white: 0.7, alpha: 1), name: "fx")
            curveLine([M(-6, 6 * b / a), M(6, -6 * b / a)], color: UIColor(white: 0.7, alpha: 1), name: "fx")
            lbl("渐近线 y=±(b/a)x", M(3.5, 3.5 * b / a), kind: .letter)
            let c = sqrt(a * a + b * b)
            dot(M(c, 0), color: .red); lbl("F₂", M(c, 0))
        case "conic-parabola-right":
            let pp = p("p", 2)
            var pts: [SCNVector3] = []
            for i in 0...80 { let y = -4 + Double(i) / 80 * 8; pts.append(M(y * y / (2 * pp), y)) }
            curveLine(pts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1))
            dot(M(pp / 2, 0), color: .red); lbl("焦点 (p/2, 0)", M(pp / 2, 0))
            curveLine([M(-pp / 2, -4), M(-pp / 2, 4)], color: UIColor(white: 0.7, alpha: 1), name: "fx")
            lbl("准线 x=−p/2", M(-pp / 2, 4.5), kind: .letter)
        case "conic-parabola-left":
            let pp = p("p", 2)
            var pts: [SCNVector3] = []
            for i in 0...80 { let y = -4 + Double(i) / 80 * 8; pts.append(M(-y * y / (2 * pp), y)) }
            curveLine(pts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1))
            dot(M(-pp / 2, 0), color: .red); lbl("焦点 (−p/2, 0)", M(-pp / 2, 0))
            curveLine([M(pp / 2, -4), M(pp / 2, 4)], color: UIColor(white: 0.7, alpha: 1), name: "fx")
            lbl("准线 x=p/2", M(pp / 2, 4.5), kind: .letter)
        case "conic-parabola-up", "conic-parabola-focus":
            let pp = p("p", 2)
            var pts: [SCNVector3] = []
            for i in 0...80 { let x = -4 + Double(i) / 80 * 8; pts.append(M(x, x * x / (2 * pp))) }
            curveLine(pts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1))
            dot(M(0, pp / 2), color: .red); lbl("焦点 (0, p/2)", M(0, pp / 2))
            curveLine([M(-6, -pp / 2), M(6, -pp / 2)], color: UIColor(white: 0.7, alpha: 1), name: "fx")
            lbl("准线 y=−p/2", M(3, -pp / 2), kind: .letter)
        case "conic-parabola-down":
            let pp = p("p", 2)
            var pts: [SCNVector3] = []
            for i in 0...80 { let x = -4 + Double(i) / 80 * 8; pts.append(M(x, -x * x / (2 * pp))) }
            curveLine(pts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1))
            dot(M(0, -pp / 2), color: .red); lbl("焦点 (0, −p/2)", M(0, -pp / 2))
            curveLine([M(-6, pp / 2), M(6, pp / 2)], color: UIColor(white: 0.7, alpha: 1), name: "fx")
            lbl("准线 y=p/2", M(3, pp / 2), kind: .letter)
        case "conic-circle-std":
            let r = p("r", 2), a = p("a", 0), b = p("b", 0)
            var pts: [SCNVector3] = []
            for i in 0...120 { let t = Double(i) / 120 * 2 * Double.pi; pts.append(M(a + r * cos(t), b + r * sin(t))) }
            curveLine(pts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1))
            dot(M(a, b), color: .red); lbl(String(format: "圆心 (%.1f, %.1f)", a, b), M(a, b))
            lbl(String(format: "r=%.1f", r), M(a + r, b), kind: .number)
        case "conic-line-circle":
            let r = p("r", 2), d = p("d", 1)
            var pts: [SCNVector3] = []
            for i in 0...120 { let t = Double(i) / 120 * 2 * Double.pi; pts.append(M(r * cos(t), r * sin(t))) }
            curveLine(pts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1))
            curveLine([M(-5, d), M(5, d)], color: UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1))
            lbl(d < r ? "相交" : (abs(d - r) < 1e-9 ? "相切" : "相离"), M(4, d), kind: .number)
            lbl(String(format: "d=%.1f r=%.1f", d, r), M(-4, d + 0.8), kind: .number)
        case "conic-chord":
            // v9.22：兜底 r 与数据默认一致（math-conic-chord：r=4）；旧版 r=2。
            let r = p("r", 4), d = p("d", 1)
            var pts: [SCNVector3] = []
            for i in 0...120 { let t = Double(i) / 120 * 2 * Double.pi; pts.append(M(r * cos(t), r * sin(t))) }
            curveLine(pts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1))
            let half = sqrt(max(r * r - d * d, 0))
            curveLine([M(-half, d), M(half, d)], color: UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1))
            dot(M(-half, d), color: .red); dot(M(half, d), color: .red)
            lbl(String(format: "弦长 l=%.2f", 2 * half), M(0, d + 0.8), kind: .number)
        case "conic-tangent":
            // v9.27：r 兜底与数据默认一致（math-conic-tangent：r=3）；旧版 r=2。
            let r = p("r", 3), k = p("k", 1)
            var pts: [SCNVector3] = []
            for i in 0...120 { let t = Double(i) / 120 * 2 * Double.pi; pts.append(M(r * cos(t), r * sin(t))) }
            curveLine(pts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1))
            let phi = atan2(-1, k)
            let tx = r * cos(phi), ty = r * sin(phi)
            dot(M(tx, ty), color: .red); lbl("切点", M(tx, ty))
            // 切线方向与半径垂直：方向 (−sinφ, cosφ)
            let dx = -sin(phi), dy = cos(phi)
            curveLine([M(tx - dx * 3, ty - dy * 3), M(tx + dx * 3, ty + dy * 3)],
                      color: UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1))
            g.addChildNode(rodNode(from: M(0, 0), to: M(tx, ty), r: 0.02, color: .white))
            lbl("切线 ⊥ 半径", M(tx + 1.5, ty + 1), kind: .letter)
        case "conic-line-ellipse":
            // v9.26：兜底与数据默认一致（math-conic-line-ellipse：a=4、b=3、k=0、d=1）；旧版 a=3、b=2、k=0.5。
            let a = p("a", 4), b = p("b", 3), k = p("k", 0), d = p("d", 1)
            var pts: [SCNVector3] = []
            for i in 0...120 { let t = Double(i) / 120 * 2 * Double.pi; pts.append(M(a * cos(t), b * sin(t))) }
            curveLine(pts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1))
            curveLine([M(-5, -5 * k + d), M(5, 5 * k + d)], color: UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1))
            // 联立判别式：(b²+a²k²)x²+2a²kd x+a²(d²−b²)=0
            let A = b * b + a * a * k * k, B = 2 * a * a * k * d, C = a * a * (d * d - b * b)
            let disc = B * B - 4 * A * C
            lbl(disc > 0 ? "Δ>0 相交" : (abs(disc) < 1e-9 ? "Δ=0 相切" : "Δ<0 相离"), M(3, 3.5), kind: .number)
            lbl(String(format: "Δ=%.2f", disc), M(3, 2.8), kind: .number)
        case "conic-section":
            // BENCHMARK-3D math-conic-section：双圆锥（半顶角 α 决定锥面）+ 切割平面 +
            // 平面与锥面的真实交线（逐条母线求交，发光描出）+ 动点 P 沿交线描迹 + 离心率读数。
            // 旧版只有固定半径单圆锥+斜板、没有截面曲线，是假截面，现废弃。
            let alphaDeg = p("alpha", 30), thetaDeg = p("theta", 60)
            let alpha = alphaDeg * Double.pi / 180, theta = thetaDeg * Double.pi / 180
            let coneH = 2.6, coneR = coneH * tan(alpha)
            let coneCol = UIColor(red: 0.4, green: 0.7, blue: 1, alpha: 1)
            for sgn in [1.0, -1.0] {
                let cone = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: CGFloat(coneR),
                                                     height: CGFloat(coneH)))
                cone.geometry?.firstMaterial = mat(coneCol, alpha: 0.4)
                cone.geometry?.firstMaterial?.isDoubleSided = true
                cone.position = SCNVector3(0, Float(sgn * coneH / 2) + 0.6, 0)
                if sgn < 0 { cone.eulerAngles = SCNVector3(Float.pi, 0, 0) }
                g.addChildNode(cone)
            }
            let apex = SCNVector3(0, 0.6, 0)
            let apexDot = sphereNode(r: 0.07, color: .white); apexDot.position = apex; g.addChildNode(apexDot)
            lbl("顶点", SCNVector3(0.15, 0.6, 0))
            // 轴线虚线 + 两条母线（示 α）
            g.addChildNode(dashedRodNode(from: SCNVector3(0, -2.4, 0), to: SCNVector3(0, 3.6, 0),
                                         color: UIColor(white: 0.85, alpha: 1)))
            lbl("轴线", SCNVector3(0.1, 3.55, 0))
            g.addChildNode(rodNode(from: apex,
                                   to: SCNVector3(Float(coneR), Float(0.6 + coneH), 0),
                                   r: 0.02, color: .white))
            lbl("母线 α=\(String(format: "%.0f", alphaDeg))°", SCNVector3(Float(coneR) - 0.4, 3.35, 0), kind: .number)
            // 切割平面：与轴线夹角 θ，过轴线上 y=1.7 处；法向量在 x-y 平面内
            // 平面方向向量 u=(sinθ, cosθ,0)（与轴夹角 θ），法向 n=(cosθ,-sinθ,0)
            let planeY = 1.7
            let nrm = (x: cos(theta), y: -sin(theta))
            let plane = boxNode(4.6, 0.05, 3.4, color: UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1), alpha: 0.45)
            plane.position = SCNVector3(0, Float(planeY), 0)
            plane.eulerAngles = SCNVector3(0, 0, Float(Double.pi / 2 - theta))
            g.addChildNode(plane)
            lbl("切割平面 θ=\(String(format: "%.0f", thetaDeg))°", SCNVector3(-2.5, Float(planeY) + 0.55, 0), kind: .number)
            // 真实交线：母线方向 d=(sinα·cosφ, ±cosα, sinα·sinφ)，交点 s·d+apex，n·(P-(0,planeY,0))=0
            var sectionPts: [SCNVector3] = []
            for i in 0...180 {
                let phi = Double(i) / 180 * 2 * Double.pi
                for sgn in [1.0, -1.0] {
                    let dx = sin(alpha) * cos(phi), dy = sgn * cos(alpha)
                    let denom = nrm.x * dx + nrm.y * dy
                    if abs(denom) < 1e-6 { continue }
                    let sc2 = nrm.y * (planeY - 0.6) / denom
                    if sc2 <= 0.05 || sc2 > 6 { continue }
                    sectionPts.append(SCNVector3(Float(sc2 * dx),
                                                 Float(0.6 + sc2 * dy),
                                                 Float(sc2 * sin(alpha) * sin(phi))))
                }
            }
            // 按方位角排序连成曲线（椭圆/圆为闭合环；抛物线/双曲线为开放支，断点处不连粗杆）
            sectionPts.sort { atan2(Double($0.z), Double($0.x)) < atan2(Double($1.z), Double($1.x)) }
            var segPts: [SCNVector3] = []
            func flushSeg() {
                if segPts.count >= 2 {
                    g.addChildNode(glowTrailNode(points: segPts, r: 0.04,
                        color: UIColor(red: 1, green: 0.45, blue: 0.3, alpha: 1)))
                }
                segPts = []
            }
            for pt in sectionPts {
                if let last = segPts.last {
                    let ddx = pt.x - last.x, ddy = pt.y - last.y, ddz = pt.z - last.z
                    if sqrt(ddx * ddx + ddy * ddy + ddz * ddz) > 0.85 { flushSeg() }
                }
                segPts.append(pt)
            }
            flushSeg()
            // 动点 P 沿交线描迹（进程驱动）
            if !sectionPts.isEmpty {
                let idx = min(sectionPts.count - 1, max(0, Int(progress * Double(sectionPts.count - 1))))
                let pp = sectionPts[idx]
                let pdot = sphereNode(r: 0.11, color: UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1))
                pdot.position = pp; pdot.name = "fx"; g.addChildNode(pdot)
                lbl("动点 P", SCNVector3(pp.x + 0.15, pp.y + 0.15, pp.z))
            }
            let ecc = cos(theta) / cos(alpha)
            let typeText: String
            if thetaDeg >= 89.9 { typeText = "圆" }
            else if theta > alpha + 0.001 { typeText = "椭圆" }
            else if abs(theta - alpha) <= 0.001 { typeText = "抛物线" }
            else { typeText = "双曲线" }
            lbl("截面：\(typeText)", SCNVector3(-0.6, 4.05, 0), kind: .number, size: 0.17)
            lbl(String(format: "离心率 e=cosθ/cosα=%.2f（e<1椭圆 e=1抛物线 e>1双曲线）", ecc),
                SCNVector3(-2.7, -2.75, 0), kind: .number)
        case "energy-curve":
            // 活化能曲线：反应进程 → 能量；无催化剂峰高，有催化剂峰低
            let ea = p("Ea", 100), withCat = p("t", 0) >= 0.5
            func hump(_ x: Double, _ pk: Double) -> Double {
                // 反应物 0 → 峰顶 pk（x=3）→ 生成物 −92（x=6），高斯峰 + 线性下降
                pk * exp(-pow(x - 3, 2) / 2) - 92 * (x / 6) * (x / 6)
            }
            for (pk, col, dashed) in [(ea, UIColor(white: 0.7, alpha: 1), false), (ea * 0.6, UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1), true)] as [(Double, UIColor, Bool)] {
                var pts: [SCNVector3] = []
                for i in 0...80 { let x = Double(i) / 80 * 6; pts.append(M(x - 3, hump(x, pk) / 40)) }
                curveLine(pts, color: col, name: dashed ? "fx" : nil)
            }
            lbl(withCat ? "有催化剂：Ea 降低" : "无催化剂", M(0, 2.2), kind: .number)
            lbl(String(format: "Ea=%.0f kJ/mol", withCat ? ea * 0.6 : ea), M(0, 1.6), kind: .number)
            lbl("ΔH=−92 kJ/mol", M(2.5, -2.0), kind: .number)
        case "vector-add", "vector-proj", "vector-dot", "vector-angle", "vector-coord", "vector-decomp", "vector-collinear":
            // v9.7 Lane 4 复核返工：
            // ① vector-coord 的数据参数是 x1/y1/x2/y2，之前读 ax/ay/bx/by 默认值，四个分量滑杆拖了没反应；
            // ② vector-decomp 外层又画了一支青色 a 箭头，与内层绿色分解向量 a 重叠；
            // ③ vector-collinear 外层又画了一支橙色 b 箭头，与内层 b=λa 箭头重叠。两处外层箭头现按形状抑制。
            let (ax, ay, bx, by): (Double, Double, Double, Double)
            if shape == "vector-coord" {
                (ax, ay, bx, by) = (p("x1", 2), p("y1", 1), p("x2", 1), p("y2", 2))
            } else {
                // v9.22：兜底按形状取各模型自身数据默认（缺参时画面与读数一致）；旧版全形状 (2,1)/(1,2)。
                let def: (Double, Double, Double, Double)
                switch shape {
                case "vector-proj": def = (2, 1, 3, 0)   // math-vector-proj：a=(2,1)、b=(3,0)
                case "vector-dot": def = (3, 0, 2, 2)    // math-vector-dot：a=(3,0)、b=(2,2)
                case "vector-angle": def = (3, 1, 1, 3)  // math-vector-angle：a=(3,1)、b=(1,3)
                default: def = (2, 1, 1, 2)              // vector-add / collinear / decomp
                }
                (ax, ay, bx, by) = (p("ax", def.0), p("ay", def.1), p("bx", def.2), p("by", def.3))
            }
            let a = M(ax, ay), b = M(bx, by), o = M(0, 0)
            if shape != "vector-decomp" {
                g.addChildNode(arrowNode(from: o, to: a, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1)))
                lbl("a", a)
            }
            if shape != "vector-decomp" && shape != "vector-collinear" {
                g.addChildNode(arrowNode(from: o, to: b, color: UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1)))
                lbl("b", b)
            }
            switch shape {
            case "vector-add", "vector-coord":
                let sum = M(ax + bx, ay + by)
                g.addChildNode(arrowNode(from: o, to: sum, color: .green))
                lbl("a+b", sum)
                // 平行四边形（虚线边）
                curveLine([a, sum], color: UIColor(white: 0.7, alpha: 1), name: "fx")
                curveLine([b, sum], color: UIColor(white: 0.7, alpha: 1), name: "fx")
            case "vector-proj":
                let dotAB = ax * bx + ay * by, bb = bx * bx + by * by
                let t = bb > 0 ? dotAB / bb : 0
                let foot = M(bx * t, by * t)
                g.addChildNode(arrowNode(from: o, to: foot, color: .green))
                lbl("投影", foot)
                curveLine([a, foot], color: UIColor(white: 0.7, alpha: 1), name: "fx")
                lbl(String(format: "投影数量 %.2f", bb > 0 ? dotAB / sqrt(bb) : 0), M(0, -1.2), kind: .number)
            case "vector-dot":
                let dotAB = ax * bx + ay * by
                lbl(String(format: "a·b=%.2f", dotAB), M(0, -1.2), kind: .number)
            case "vector-angle":
                let dotAB = ax * bx + ay * by
                let ma = sqrt(ax * ax + ay * ay), mb = sqrt(bx * bx + by * by)
                let cosT = (ma > 0 && mb > 0) ? max(-1, min(1, dotAB / (ma * mb))) : 1
                lbl(String(format: "θ=%.1f°", acos(cosT) * 180 / Double.pi), M(1.5, 1.5), kind: .number)
            case "vector-decomp":
                let x = p("x", 2), y = p("y", 1)
                let e1 = M(2, 0), e2 = M(0, 2)
                g.addChildNode(arrowNode(from: o, to: e1, color: UIColor(white: 0.7, alpha: 1)))
                lbl("e₁", e1)
                g.addChildNode(arrowNode(from: o, to: e2, color: UIColor(white: 0.7, alpha: 1)))
                lbl("e₂", e2)
                let avec = M(x, y)
                g.addChildNode(arrowNode(from: o, to: avec, color: .green))
                lbl("a", avec)
                curveLine([M(x, 0), avec], color: UIColor(white: 0.7, alpha: 1), name: "fx")
                curveLine([M(0, y), avec], color: UIColor(white: 0.7, alpha: 1), name: "fx")
                lbl(String(format: "a=%.0f·e₁+%.0f·e₂", x, y), M(0, -1.2), kind: .number)
            case "vector-collinear":
                let k = p("k", 2)
                let bv = M(ax * k, ay * k)
                g.addChildNode(arrowNode(from: o, to: bv, color: UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1)))
                lbl("b=λa", bv)
                lbl(String(format: "λ=%.1f", k), M(0, -1.2), kind: .number)
            default: break
            }
        case "chart-sum-geo", "chart-arith-sum":
            let isGeo = shape == "chart-sum-geo"
            // v9.27：n 兜底按 shape 取数据默认（等比 math-chart-sum-geo：n=10；等差 math-chart-arith-sum：n=5）；旧版两形状统一 n=5。
            let n = max(1, Int(p("n", isGeo ? 10 : 5)))
            let a1 = p("a1", 1)
            var cum = 0.0
            for i in 0..<n {
                // v9.27：q 兜底与数据默认一致（math-chart-sum-geo：q=2）；旧版 q=0.5。
                let term = isGeo ? a1 * pow(p("q", 2), Double(i)) : a1 + p("d", 1) * Double(i)
                cum += term
                let h = max(term * 0.35, 0.05)
                let bar = boxNode(0.45, CGFloat(h), 0.45, color: UIColor(red: 0.3, green: 0.7, blue: 1, alpha: 1))
                bar.position = SCNVector3(Float(Double(i - n / 2) * 0.7), Float(h / 2), 0); g.addChildNode(bar)
                lbl(String(format: "%.1f", term), SCNVector3(Float(Double(i - n / 2) * 0.7), Float(h + 0.25), 0), kind: .number, size: 0.11)
            }
            // v9.22：等差和兜底 d 与数据默认一致（math-chart-arith-sum：d=1）；旧版 d=2。
            // v9.27：等比 q 兜底与数据默认一致（math-chart-sum-geo：q=2）；旧版 q=0.5。
            let sum = isGeo ? True3D.geoSum(a1: a1, q: p("q", 2), n: n) : True3D.arithSum(a1: a1, d: p("d", 1), n: n)
            lbl(String(format: "Sₙ=%.2f", sum), SCNVector3(0, 3.0, 0), kind: .number)
        case "chart-binomial":
            let n = max(1, Int(p("n", 5))), pp = p("p", 0.5)
            for k in 0...n {
                let pmf = True3D.binomialPMF(n: n, k: k, p: pp)
                let h = max(pmf * 8, 0.05)
                let bar = boxNode(0.45, CGFloat(h), 0.45, color: UIColor(red: 0.3, green: 0.7, blue: 1, alpha: 1))
                bar.position = SCNVector3(Float(Double(k - n / 2) * 0.7), Float(h / 2), 0); g.addChildNode(bar)
                lbl(String(format: "%.2f", pmf), SCNVector3(Float(Double(k - n / 2) * 0.7), Float(h + 0.25), 0), kind: .number, size: 0.11)
            }
            lbl(String(format: "E=np=%.1f", Double(n) * pp), SCNVector3(0, 3.0, 0), kind: .number)
        case "chart-normal":
            let mu = p("mu", 0), sigma = p("sigma", 1)
            var pts: [SCNVector3] = []
            for i in 0...120 {
                let x = mu - 4 * sigma + Double(i) / 120 * 8 * sigma
                pts.append(M(x, True3D.normalPDF(x: x, mu: mu, sigma: sigma) * 6))
            }
            curveLine(pts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1))
            curveLine([M(mu - sigma, 0), M(mu - sigma, True3D.normalPDF(x: mu - sigma, mu: mu, sigma: sigma) * 6)],
                      color: UIColor(white: 0.7, alpha: 1), name: "fx")
            curveLine([M(mu + sigma, 0), M(mu + sigma, True3D.normalPDF(x: mu + sigma, mu: mu, sigma: sigma) * 6)],
                      color: UIColor(white: 0.7, alpha: 1), name: "fx")
            lbl(String(format: "μ=%.1f σ=%.1f", mu, sigma), M(mu, 2.6), kind: .number)
        case "chart-freq", "chart-freq-line", "chart-median":
            // v9.9 Lane D 复核返工：w（组距）滑杆原先不读，组数/形状写死 5 组；步骤②承诺“拖组距：
            // 组数变化，形状跟着变”。现组数由 w 驱动（freq/freq-line：组数 = clamp(round(25/w),3,10)，
            // w=5 时仍为 5 组，默认画面不变；median：组数 = n，w 驱动中位数数据值），频率为示意分布，面积和为 1。
            let w = p("w", shape == "chart-median" ? 1 : 5)
            let gCount: Int
            if shape == "chart-median" {
                gCount = max(3, min(8, Int(p("n", 5))))
            } else {
                gCount = max(3, min(10, Int((25 / w).rounded())))
            }
            let freqs: [Double]
            if gCount == 5 {
                freqs = [0.1, 0.2, 0.4, 0.2, 0.1]
            } else {
                let weights = (0..<gCount).map { min(Double($0 + 1), Double(gCount - $0)) }
                let wSum = weights.reduce(0, +)
                freqs = weights.map { $0 / wSum }
            }
            let spacing = 3.75 / Double(gCount)
            let barW = min(0.6, spacing * 0.8)
            var midPts: [SCNVector3] = []
            var cumF = 0.0
            var medianX = 0.0
            var medianData = 0.0
            var medianFound = false
            for i in 0..<gCount {
                let h = freqs[i] * 6
                let x = (Double(i) - Double(gCount - 1) / 2) * spacing
                let bar = boxNode(CGFloat(barW), CGFloat(h), 0.45, color: UIColor(red: 0.3, green: 0.7, blue: 1, alpha: 1))
                bar.position = SCNVector3(Float(x), Float(h / 2), 0); g.addChildNode(bar)
                lbl(String(format: "%.2f", freqs[i]), SCNVector3(Float(x), Float(h + 0.25), 0), kind: .number, size: 0.11)
                midPts.append(SCNVector3(Float(x), Float(h / 2), 0))
                let before = cumF
                cumF += freqs[i]
                if !medianFound && cumF >= 0.5 {
                    medianFound = true
                    medianX = x
                    medianData = (Double(i) + (0.5 - before) / freqs[i]) * w
                }
            }
            if shape == "chart-freq-line" { curveLine(midPts, color: UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1)) }
            if shape == "chart-median" {
                curveLine([SCNVector3(Float(medianX), 0, 0), SCNVector3(Float(medianX), 3, 0)],
                          color: UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1), name: "fx")
                lbl("中位数（面积平分点）", SCNVector3(Float(medianX), 3.2, 0), kind: .letter)
                lbl(String(format: "中位数 ≈ %.2f", medianData), SCNVector3(Float(medianX), -0.5, 0), kind: .number)
            }
        case "chart-scatter", "chart-regression":
            let r = p("r", 0.8), n = max(3, Int(p("n", 10)))
            let spread = (1 - abs(r)) * 1.5 + 0.15
            for i in 0..<n {
                let x = -2.5 + Double(i) * 5.0 / Double(max(n - 1, 1))
                let y = x * 0.7 + sin(Double(i) * 2.3) * spread
                dot(M(x, y), color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1), r: 0.07)
            }
            if shape == "chart-regression" {
                // v9.27：b 兜底与数据默认一致（math-chart-regression：b=0.8）；旧版 b=0.7。
                let b = p("b", 0.8), a = p("a", 0)
                curveLine([M(-3, -3 * b + a), M(3, 3 * b + a)], color: UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1))
                lbl(String(format: "ŷ=%.2fx%+.2f", b, a), M(2, 2.5), kind: .number)
            } else {
                lbl(String(format: "r=%.1f", r), M(2, 2.5), kind: .number)
            }
        default:
            break
        }
        return g
    }

    // ---- 生物 3D：DNA/细胞/生态等，染色体数目口径统一（2n=46，复制后 92 条染色单体）----
    private func buildBio() -> SCNNode {
        let g = SCNNode()
        // v9.14 Lane F O3：bio3d 坐标系补齐到全部分支（原只在 evolution/population 两分支，见下删除的两行）
        g.addChildNode(axesNode(len: 2.6))
        let shape = model.data.shape ?? "dna"
        let phase = Int(p("phase", 0))
        func dot(_ x: Double, _ y: Double, _ z: Double, color: UIColor, r: CGFloat = 0.12) {
            let d = sphereNode(r: r, color: color); d.position = SCNVector3(Float(x), Float(y), Float(z)); g.addChildNode(d)
        }
        func lbl(_ text: String, _ x: Double, _ y: Double, _ z: Double = 0, kind: True3DLabelKind = .letter, size: CGFloat = 0.13) {
            let l = labelNode(text, size: size, kind: kind)
            l.position = SCNVector3(Float(x) + 0.15, Float(y) + 0.15, Float(z)); g.addChildNode(l)
        }
        func chrom(_ x: Double, _ y: Double, _ z: Double, color: UIColor) {
            // 染色体（X 形）：两条染色单体交叉
            g.addChildNode(rodNode(from: SCNVector3(Float(x) - 0.18, Float(y) - 0.3, Float(z)),
                                   to: SCNVector3(Float(x) + 0.18, Float(y) + 0.3, Float(z)), r: 0.05, color: color))
            g.addChildNode(rodNode(from: SCNVector3(Float(x) + 0.18, Float(y) - 0.3, Float(z)),
                                   to: SCNVector3(Float(x) - 0.18, Float(y) + 0.3, Float(z)), r: 0.05, color: color))
        }
        switch shape {
        case "dna", "dna-replication":
            // BENCHMARK-3D bio-dna：磷酸(橙球)—脱氧核糖(块)交替骨架在外、四色碱基半档在内、
            // A—T 两条氢键 / G—C 三条氢键虚线、两链 5'→3' 反向箭头、螺距/直径尺寸线、进程逐对高亮
            let turns = Int(p("turns", 2)), bp = max(1, Int(p("bp", 10)))
            let rot = p("rot", 0) * Double.pi / 180
            let inner = SCNNode(); inner.eulerAngles = SCNVector3(0, Float(rot), 0); g.addChildNode(inner)
            let nPairs = min(bp, turns * 10)
            let seq = ["A", "T", "G", "C", "A", "G", "T", "C", "G", "A"]
            let compMap = ["A": "T", "T": "A", "G": "C", "C": "G"]
            let baseColor: [String: UIColor] = [
                "A": UIColor(red: 0.95, green: 0.4, blue: 0.4, alpha: 1),
                "T": UIColor(red: 0.3, green: 0.7, blue: 1, alpha: 1),
                "G": UIColor(red: 0.3, green: 0.85, blue: 0.45, alpha: 1),
                "C": UIColor(red: 1, green: 0.8, blue: 0.25, alpha: 1)]
            let phosphate = UIColor(red: 0.95, green: 0.6, blue: 0.2, alpha: 1)
            let sugar = UIColor(red: 0.75, green: 0.55, blue: 0.95, alpha: 1)
            let highlight = min(nPairs - 1, max(0, Int(progress * Double(nPairs))))
            var prev1: SCNVector3?, prev2: SCNVector3?
            for i in 0..<nPairs {
                let ang = Double(i) * Double.pi / 5 // 每对转 36°
                let y = -2.2 + Double(i) * 0.44
                let p1 = SCNVector3(Float(cos(ang)), Float(y), Float(sin(ang)))
                let p2 = SCNVector3(Float(cos(ang + Double.pi)), Float(y), Float(sin(ang + Double.pi)))
                if let q1 = prev1 { inner.addChildNode(rodNode(from: q1, to: p1, r: 0.04, color: phosphate)) }
                if let q2 = prev2 { inner.addChildNode(rodNode(from: q2, to: p2, r: 0.04, color: sugar)) }
                prev1 = p1; prev2 = p2
                // 骨架交替：磷酸球 + 脱氧核糖块（两链配色互换，示反向平行）
                let ph1 = sphereNode(r: 0.11, color: phosphate); ph1.position = p1; inner.addChildNode(ph1)
                let sg1 = boxNode(0.16, 0.16, 0.16, color: sugar)
                sg1.position = SCNVector3(p1.x * 0.88, p1.y + 0.1, p1.z * 0.88); inner.addChildNode(sg1)
                let ph2 = sphereNode(r: 0.11, color: sugar); ph2.position = p2; inner.addChildNode(ph2)
                let sg2 = boxNode(0.16, 0.16, 0.16, color: phosphate)
                sg2.position = SCNVector3(p2.x * 0.88, p2.y + 0.1, p2.z * 0.88); inner.addChildNode(sg2)
                // 碱基半档：从骨架向中心伸到 0.18 处，中间留氢键区
                let b1 = seq[i % seq.count], b2 = compMap[b1] ?? "T"
                let mid1 = SCNVector3(p1.x * 0.18, p1.y, p1.z * 0.18)
                let mid2 = SCNVector3(p2.x * 0.18, p2.y, p2.z * 0.18)
                let rungR: CGFloat = i == highlight ? 0.085 : 0.055
                inner.addChildNode(rodNode(from: SCNVector3(p1.x * 0.85, p1.y, p1.z * 0.85),
                                           to: mid1, r: rungR, color: baseColor[b1] ?? .white))
                inner.addChildNode(rodNode(from: SCNVector3(p2.x * 0.85, p2.y, p2.z * 0.85),
                                           to: mid2, r: rungR, color: baseColor[b2] ?? .white))
                // 氢键：A—T 两条、G—C 三条白色虚线（沿竖直方向错开）
                let hBonds = (b1 == "A" || b1 == "T") ? 2 : 3
                for hb in 0..<hBonds {
                    let off = Float(Double(hb) - Double(hBonds - 1) / 2) * 0.09
                    inner.addChildNode(dashedRodNode(
                        from: SCNVector3(mid1.x, mid1.y + off, mid1.z),
                        to: SCNVector3(mid2.x, mid2.y + off, mid2.z),
                        r: 0.016, color: .white, name: nil))
                }
                let bl = labelNode("\(b1)—\(b2)", size: i == highlight ? 0.14 : 0.11, kind: .letter)
                bl.position = SCNVector3(0.25, Float(y) + 0.12, 0); inner.addChildNode(bl)
                if i == highlight {
                    let hl = labelNode("氢键 ×\(hBonds)", size: 0.12, kind: .number)
                    hl.position = SCNVector3(-1.15, Float(y) + 0.12, 0); inner.addChildNode(hl)
                }
            }
            // 两链方向箭头：左链 5'→3' 向上、右链 5'→3' 向下（反向平行）
            g.addChildNode(vectorLabelNode(from: SCNVector3(-1.55, -2.2, 0),
                to: SCNVector3(-1.55, 1.8, 0), text: "5'→3'", color: phosphate))
            g.addChildNode(vectorLabelNode(from: SCNVector3(1.55, 1.8, 0),
                to: SCNVector3(1.55, -2.2, 0), text: "5'→3'", color: sugar))
            lbl("磷酸—脱氧核糖骨架（外侧）", -1.6, 2.6)
            lbl("碱基在内侧：A—T（2氢键） G—C（3氢键）", -1.6, 2.2)
            // 螺距尺寸线（10 对 = 一圈 = 3.4nm）与直径标注
            g.addChildNode(dashedRodNode(from: SCNVector3(1.9, -2.2, 0),
                                         to: SCNVector3(1.9, -2.2 + 4.4, 0), color: .lightGray))
            lbl("螺距 3.4nm/10对", 1.95, 0.2, kind: .number)
            lbl(String(format: "直径 2nm · 已显示 %d 对 · 当前第 %d 对", nPairs, highlight + 1),
                -1.6, -2.8, kind: .number)
            if shape == "dna-replication" {
                lbl("复制叉：解旋酶打开双链", 1.2, 2.6)
                lbl("半保留：一条旧链 + 一条新链", 1.2, 2.2)
                let stage = ["解旋", "合成新链", "两个子代 DNA", "完成"][min(phase, 3)]
                lbl("当前：\(stage)", -1.6, -3.2, kind: .number)
            }
        case "gene-expression":
            // DNA → mRNA → 核糖体 → 多肽链
            // v9.7 Lane 4 复核返工：phase 滑杆原先不驱动任何画面（DNA/mRNA/核糖体/多肽全静态），
            // 现按步骤分阶段高亮：0 转录（DNA 行亮）、1 加工（mRNA 行亮）、2 翻译（核糖体 + 多肽亮）、3 全部。
            let dim = UIColor(white: 0.45, alpha: 1)
            let dnaCol = (phase == 0 || phase >= 3) ? UIColor(red: 0.95, green: 0.6, blue: 0.2, alpha: 1) : dim
            let mrnaCol = (phase == 1 || phase >= 3) ? UIColor(red: 0.3, green: 0.85, blue: 0.5, alpha: 1) : dim
            let riboCol = (phase == 2 || phase >= 3) ? UIColor(red: 0.6, green: 0.5, blue: 0.95, alpha: 1) : dim
            let pepCol = (phase == 2 || phase >= 3) ? UIColor(red: 1, green: 0.4, blue: 0.4, alpha: 1) : dim
            for i in 0..<6 {
                dot(-2.0 + Double(i) * 0.3, 1.2, 0, color: dnaCol, r: 0.14)
            }
            lbl("DNA（模板链）", -2.0, 1.7)
            for i in 0..<6 {
                dot(-2.0 + Double(i) * 0.3, 0.2, 0, color: mrnaCol, r: 0.11)
            }
            lbl("mRNA（转录产物）", -2.0, 0.7)
            let ribo = sphereNode(r: 0.45, color: riboCol)
            ribo.position = SCNVector3(1.2, -0.8, 0); g.addChildNode(ribo)
            lbl("核糖体（翻译）", 1.2, -0.2)
            for i in 0..<5 {
                dot(0.4 + Double(i) * 0.3, -1.6, 0, color: pepCol, r: 0.11)
            }
            lbl("多肽链（氨基酸）", 0.4, -2.1)
            lbl("当前：\(["转录", "加工", "翻译", "完成"][min(max(phase, 0), 3)])", -1.9, -2.5, kind: .number)
            g.addChildNode(arrowNode(from: SCNVector3(-1.0, 1.2, 0), to: SCNVector3(-1.0, 0.4, 0), color: .white))
            g.addChildNode(arrowNode(from: SCNVector3(0.0, 0.2, 0), to: SCNVector3(0.8, -0.6, 0), color: .white))
        case "genetic-code":
            let codons = [("AUG", "甲硫氨酸（起始）"), ("UUU", "苯丙氨酸"), ("GCU", "丙氨酸"), ("UAA", "终止")]
            let idx = min(max(Int(p("codon", 0)), 0), 3)
            for i in 0..<4 {
                let box = boxNode(1.1, 0.6, 0.2, color: i == idx ? UIColor(red: 0.95, green: 0.6, blue: 0.15, alpha: 1) : UIColor(white: 0.5, alpha: 1))
                box.position = SCNVector3(Float(Double(i % 2) * 1.4 - 0.7), Float(1.0 - Double(i / 2) * 0.9), 0); g.addChildNode(box)
                lbl(codons[i].0, Double(i % 2) * 1.4 - 0.7, 1.0 - Double(i / 2) * 0.9 + 0.35)
            }
            lbl("当前：\(codons[idx].0) → \(codons[idx].1)", -1.6, -1.2, kind: .number)
            lbl("密码子共 64 种，决定 20 种氨基酸", -1.6, -1.7)
        case "blood-type":
            let f = Int(p("father", 1)), m = Int(p("mother", 4))
            let genes = [["IA", "IA"], ["IA", "i"], ["IB", "IB"], ["IB", "i"], ["i", "i"]]
            let cross = True3D.bloodTypeCross(father: f, mother: m)
            for r in 0..<2 { for c in 0..<2 {
                let box = boxNode(1.0, 0.6, 0.2, color: UIColor(red: 0.3, green: 0.7, blue: 1, alpha: 1))
                box.position = SCNVector3(Float(Double(c) * 1.3 - 0.65), Float(0.8 - Double(r) * 0.9), 0); g.addChildNode(box)
                let g1 = genes[f][c], g2 = genes[m][r]
                lbl("\(g1)\(g2)", Double(c) * 1.3 - 0.65, 0.8 - Double(r) * 0.9 + 0.1)
            }}
            lbl("父：\(genes[f].joined()) 母：\(genes[m].joined())", -1.6, 1.9, kind: .number)
            lbl("子代：\(cross)", -1.6, -1.2, kind: .number)
        case "mendel":
            let bars = [("DD", 1.0), ("Dd", 2.0), ("dd", 1.0)]
            for (i, b) in bars.enumerated() {
                let h = b.1 * 0.9
                let bar = boxNode(0.6, CGFloat(h), 0.5, color: i == 2 ? UIColor(red: 0.9, green: 0.5, blue: 0.3, alpha: 1) : UIColor(red: 0.3, green: 0.7, blue: 1, alpha: 1))
                bar.position = SCNVector3(Float(Double(i - 1) * 1.0), Float(h / 2), 0); g.addChildNode(bar)
                lbl("\(b.0)", Double(i - 1), h + 0.3)
            }
            lbl("F₂ 高 : 矮 = 3:1 · DD:Dd:dd = 1:2:1", -1.6, 2.6, kind: .number)
        case "evolution":
            let t = p("t", 5), s = p("s", 0.5)
            var pts: [SCNVector3] = []
            for i in 0...60 {
                let tt = Double(i) / 60 * 10
                let freq = 0.5 / (1 + exp(-s * (tt - 5))) + 0.1 // 示意：选择强度 s 越大上升越快
                pts.append(SCNVector3(Float(tt * 0.4 - 2), Float(freq * 3 - 0.5), 0))
            }
            g.addChildNode(lineNode(points: pts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1)))
            lbl("基因频率 A（随时间定向改变）", -1.8, 2.4)
            lbl(String(format: "t=%.0f 代 · 选择强度 %.1f", t, s), -1.8, -1.6, kind: .number)
        case "cell":
            let layer = Int(p("layer", 0))
            let membrane = sphereNode(r: 1.8, color: UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1), alpha: layer == 0 ? 0.25 : 0.08)
            membrane.position = SCNVector3(0, 0.5, 0); g.addChildNode(membrane)
            let nuc = sphereNode(r: 0.6, color: UIColor(red: 0.7, green: 0.5, blue: 0.95, alpha: 1))
            nuc.position = SCNVector3(-0.5, 0.8, 0); g.addChildNode(nuc)
            lbl("细胞核", -0.5, 1.6)
            let mito = sphereNode(r: 0.3, color: UIColor(red: 0.95, green: 0.6, blue: 0.2, alpha: 1))
            mito.position = SCNVector3(0.8, 0.2, 0.5); g.addChildNode(mito)
            lbl("线粒体", 0.8, 0.7)
            let er = boxNode(0.9, 0.15, 0.4, color: UIColor(red: 0.3, green: 0.8, blue: 0.5, alpha: 1))
            er.position = SCNVector3(0.3, -0.8, 0); g.addChildNode(er)
            lbl("内质网", 0.3, -0.4)
            let golgi = boxNode(0.7, 0.4, 0.3, color: UIColor(red: 1, green: 0.8, blue: 0.3, alpha: 1))
            golgi.position = SCNVector3(-0.9, -0.7, 0.3); g.addChildNode(golgi)
            lbl("高尔基体", -0.9, -0.2)
            if layer >= 1 { lbl("细胞膜已打开，细胞器可见", -1.6, 2.6) }
            if layer >= 2 { lbl("细胞器分离展示", -1.6, 2.2) }
        case "photosynthesis":
            // BENCHMARK-3D bio-photosynthesis：叶绿体双层膜 + 基粒(类囊体堆叠,光反应) + 基质(暗反应/卡尔文环)
            // 粒子流：光→类囊体、H₂O入、O₂气泡上升、ATP/NADPH 类囊体→基质、CO₂入环、糖类出
            let light = p("light", 2)
            let dimP = UIColor(white: 0.45, alpha: 1)
            let lightCol: UIColor = (phase == 0 || phase >= 3) ? UIColor(red: 0.1, green: 0.55, blue: 0.25, alpha: 1) : dimP
            let darkCol: UIColor = (phase == 1 || phase >= 3) ? UIColor(red: 0.15, green: 0.7, blue: 0.3, alpha: 1) : dimP
            let prodCol: UIColor = (phase == 2 || phase >= 3) ? UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1) : dimP
            let gold = UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1)
            let cyan = UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1)
            // 双层膜：外膜大而淡、内膜小而稍深（结构层次看得见）
            let outer = sphereNode(r: 1.25, color: darkCol, alpha: 0.28)
            outer.scale = SCNVector3(1.5, 0.78, 0.78); outer.position = SCNVector3(0, 0.5, 0); g.addChildNode(outer)
            let innerM = sphereNode(r: 1.12, color: darkCol, alpha: 0.4)
            innerM.scale = SCNVector3(1.5, 0.78, 0.78); innerM.position = SCNVector3(0, 0.5, 0); g.addChildNode(innerM)
            lbl("叶绿体（双层膜）", -1.7, 1.75)
            // 基粒：3 摞类囊体圆盘堆叠（光反应场所），摞间有基质片层连接
            for stack in 0..<3 {
                let sx = -1.15 + Double(stack) * 0.75
                for layer in 0..<4 {
                    let thyl = cylinderNode(r: 0.3, h: 0.09, color: lightCol)
                    thyl.position = SCNVector3(Float(sx), Float(0.35 + Double(layer) * 0.17), 0)
                    g.addChildNode(thyl)
                }
                if stack < 2 {
                    g.addChildNode(rodNode(from: SCNVector3(Float(sx + 0.3), 0.62, 0),
                                           to: SCNVector3(Float(sx + 0.45), 0.62, 0),
                                           r: 0.035, color: lightCol))
                }
            }
            lbl("基粒·类囊体（光反应）", -1.7, -0.05)
            lbl("基质（暗反应）", 0.75, -0.35)
            // 卡尔文循环环（基质右侧）+ 环上动点（进程驱动）
            var ringPts: [SCNVector3] = []
            for i in 0...48 {
                let f = Double(i) / 48 * 2 * Double.pi
                ringPts.append(SCNVector3(Float(1.15 + 0.42 * cos(f)), Float(0.75 + 0.42 * sin(f)), 0.25))
            }
            g.addChildNode(glowTrailNode(points: ringPts, r: 0.025, color: prodCol))
            let ca = progress * 2 * Double.pi
            dot(1.15 + 0.42 * cos(ca), 0.75 + 0.42 * sin(ca), 0.25, color: prodCol, r: 0.09)
            lbl("卡尔文循环", 0.85, 1.45)
            // 太阳 + 光线箭头（光强驱动箭头粗细/数量）
            let sun = sphereNode(r: 0.3, color: gold)
            sun.position = SCNVector3(-2.5, 2.6, 0); g.addChildNode(sun)
            sun.geometry?.firstMaterial?.emission.contents = gold
            lbl("光", -2.5, 3.05)
            for i in 0..<max(1, Int(light)) {
                let off = Double(i) * 0.45
                g.addChildNode(arrowNode(from: SCNVector3(Float(-2.3 + off), 2.4, 0),
                                         to: SCNVector3(Float(-1.2 + off), 1.15, 0), color: gold))
            }
            // H₂O 入（蓝粒子流向类囊体）/ O₂ 出（气泡上升，进程驱动）
            for i in 0..<5 {
                let f = (progress + Double(i) / 5).truncatingRemainder(dividingBy: 1)
                dot(-2.4 + f * 1.3, -0.5 + f * 0.9, 0.3, color: cyan, r: 0.07)
            }
            lbl("H₂O", -2.55, -0.75)
            for i in 0..<max(1, Int(light * 3)) {
                let f = (progress * 1.4 + Double(i) / 6).truncatingRemainder(dividingBy: 1)
                dot(-1.0 + Double(i % 3) * 0.55, 1.15 + f * 1.1, 0.25,
                    color: UIColor(white: 1, alpha: 1), r: 0.075)
            }
            lbl("O₂↑（水光解）", -0.6, 2.45)
            // ATP/NADPH 粒子：类囊体 → 基质卡尔文环（能量载体搬运看得见）
            for i in 0..<6 {
                let f = (progress * 1.2 + Double(i) / 6).truncatingRemainder(dividingBy: 1)
                dot(-0.5 + f * 1.5, 0.95 - sin(f * Double.pi) * 0.35, 0.35,
                    color: i % 2 == 0 ? gold : cyan, r: 0.065)
            }
            lbl("ATP + NADPH →", -0.45, 1.3)
            // CO₂ 入环 + 糖类出
            g.addChildNode(arrowNode(from: SCNVector3(2.6, 1.9, 0), to: SCNVector3(1.55, 1.15, 0.2),
                                     color: cyan))
            lbl("CO₂", 2.45, 2.1)
            g.addChildNode(arrowNode(from: SCNVector3(1.55, 0.35, 0.2), to: SCNVector3(2.6, -0.35, 0),
                                     color: prodCol))
            lbl("糖类", 2.35, -0.6)
            lbl("光反应：H₂O → O₂ + ATP + NADPH", -1.9, -1.25)
            lbl("暗反应：CO₂ → C₃ → 糖类（需 ATP/NADPH）", -1.9, -1.65)
            lbl("当前：\(["光反应", "暗反应", "产物积累", "全过程"][min(max(phase, 0), 3)]) · 光照 \(String(format: "%.0f", light))",
                -1.9, -2.1, kind: .number)
        case "respiration":
            let mito = sphereNode(r: 1.0, color: UIColor(red: 0.95, green: 0.6, blue: 0.2, alpha: 1), alpha: 0.5)
            mito.scale = SCNVector3(1.5, 0.8, 0.8); mito.position = SCNVector3(0, 0.5, 0); g.addChildNode(mito)
            let stages = ["① 细胞质基质：葡萄糖 → 丙酮酸", "② 线粒体基质：丙酮酸 → CO₂", "③ 线粒体内膜：[H]+O₂ → H₂O"]
            for (i, s) in stages.enumerated() {
                let l = labelNode(s, size: 0.12, kind: i == phase ? .number : .other)
                l.position = SCNVector3(-1.9, Float(1.8 - Double(i) * 0.5), 0); g.addChildNode(l)
            }
            lbl("第三阶段放能最多", -1.9, -0.4)
            lbl("C₆H₁₂O₆ + 6O₂ = 6CO₂ + 6H₂O + 能量", -1.9, -0.9, kind: .number)
        case "meiosis":
            let (chromN, chromatidN) = True3D.meiosisCounts(phase: phase)
            // 示意：画 2 对同源染色体（4 条 X），真实数目在读数面板
            let cols: [UIColor] = [UIColor(red: 0.95, green: 0.4, blue: 0.4, alpha: 1), UIColor(red: 0.3, green: 0.7, blue: 1, alpha: 1)]
            for i in 0..<4 {
                chrom(-1.2 + Double(i % 2) * 1.2, 1.2 - Double(i / 2) * 1.2, 0, color: cols[i / 2])
            }
            lbl("示意：2 对同源染色体", -1.8, 2.2)
            lbl("染色体 \(chromN) 条 · 染色单体 \(chromatidN) 条", -1.8, -1.2, kind: .number)
            let stageNames = ["间期：复制", "减一前期：联会", "减一后期：同源染色体分离", "减一末期", "减二中期", "减二后期：着丝粒分裂", "末期：4 个精细胞"]
            lbl("当前：\(stageNames[min(phase, 6)])", -1.8, -1.7)
        case "immunity":
            let line = Int(p("line", 0))
            let nodes = line == 0 ? ["抗原", "B 细胞", "浆细胞", "抗体"] : ["抗原", "T 细胞", "效应 T 细胞", "靶细胞裂解"]
            for (i, n) in nodes.enumerated() {
                dot(-1.8 + Double(i) * 1.2, 0.8, 0, color: i == phase ? UIColor(red: 0.95, green: 0.6, blue: 0.15, alpha: 1) : UIColor(white: 0.6, alpha: 1), r: 0.22)
                lbl(n, -1.8 + Double(i) * 1.2, 1.2)
                if i < 3 {
                    g.addChildNode(arrowNode(from: SCNVector3(Float(-1.8 + Double(i) * 1.2 + 0.25), 0.8, 0),
                                             to: SCNVector3(Float(-1.8 + Double(i + 1) * 1.2 - 0.25), 0.8, 0),
                                             color: .white))
                }
            }
            lbl(line == 0 ? "体液免疫（抗体）" : "细胞免疫（效应 T 细胞）", -1.8, 2.2)
            lbl("记忆细胞：二次应答更快更强", -1.8, -1.2)
        case "hormone":
            let glu = p("glucose", 5.5)
            // v9.7 Lane 4：血糖球半径随血糖值放大（与安卓同口径；默认值 5.5 时 r≈0.3 与原来一致）
            dot(0, 1.2, 0, color: UIColor(red: 1, green: 0.8, blue: 0.3, alpha: 1), r: 0.15 + 0.03 * glu)
            lbl("血糖", 0, 1.7)
            lbl(String(format: "%.1f mmol/L", glu), 0, -0.2, kind: .number)
            dot(-1.6, -0.6, 0, color: UIColor(red: 0.3, green: 0.8, blue: 1, alpha: 1), r: 0.22)
            lbl("胰岛素（降血糖）", -1.6, -1.1)
            dot(1.6, -0.6, 0, color: UIColor(red: 1, green: 0.5, blue: 0.3, alpha: 1), r: 0.22)
            lbl("胰高血糖素（升血糖）", 1.6, -1.1)
            g.addChildNode(arrowNode(from: SCNVector3(0, 0.9, 0), to: SCNVector3(-1.4, -0.4, 0), color: UIColor(red: 0.3, green: 0.8, blue: 1, alpha: 1)))
            g.addChildNode(arrowNode(from: SCNVector3(0, 0.9, 0), to: SCNVector3(1.4, -0.4, 0), color: UIColor(red: 1, green: 0.5, blue: 0.3, alpha: 1)))
            lbl(glu > 6.1 ? "血糖偏高 → 胰岛素分泌增加" : (glu < 3.9 ? "血糖偏低 → 胰高血糖素分泌增加" : "血糖正常 3.9–6.1"), -1.8, 2.4, kind: .number)
        case "nerve":
            dot(-1.8, 0.8, 0, color: UIColor(red: 0.7, green: 0.5, blue: 0.95, alpha: 1), r: 0.4)
            lbl("细胞体", -1.8, 1.4)
            g.addChildNode(rodNode(from: SCNVector3(-1.4, 0.8, 0), to: SCNVector3(1.8, 0.8, 0), r: 0.08, color: UIColor(red: 0.95, green: 0.7, blue: 0.3, alpha: 1)))
            for i in 0..<3 {
                let seg = boxNode(0.4, 0.3, 0.3, color: UIColor(red: 0.95, green: 0.85, blue: 0.6, alpha: 1))
                seg.position = SCNVector3(Float(-0.6 + Double(i) * 0.9), 0.8, 0); g.addChildNode(seg)
            }
            lbl("轴突 + 髓鞘", 0.2, 1.3)
            var pts: [SCNVector3] = []
            for i in 0...40 {
                let x = -1.8 + Double(i) / 40 * 3.6
                let y = -1.2 + exp(-pow(x + 0.5, 2) * 4) * 1.0 - exp(-pow(x - 0.8, 2) * 6) * 0.3
                pts.append(SCNVector3(Float(x), Float(y), 0))
            }
            g.addChildNode(lineNode(points: pts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1)))
            lbl("动作电位（外正内负 → 外负内正 → 恢复）", -1.8, -2.2)
            // v9.9 Lane D 复核返工：t/phase 滑杆原先不驱动任何画面；现 t 驱动动作电位脉冲点沿轴突移动，
            // phase 标出当前阶段（与读数区同口径）。
            let tt = p("t", 5)
            dot(-1.4 + tt / 10 * 3.2, 0.8, 0, color: UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1), r: 0.16)
            lbl("当前：\(["静息", "动作电位", "复极化", "突触传递"][min(max(phase, 0), 3)])", -1.8, -2.6, kind: .number)
        case "ecosystem":
            let lv = Int(p("level", 0))
            let nodes = [("生产者", UIColor(red: 0.2, green: 0.8, blue: 0.3, alpha: 1), -1.5, 1.0),
                         ("初级消费者", UIColor(red: 0.3, green: 0.7, blue: 1, alpha: 1), 0, 1.0),
                         ("次级消费者", UIColor(red: 0.95, green: 0.5, blue: 0.2, alpha: 1), 1.5, 1.0),
                         ("分解者", UIColor(red: 0.8, green: 0.6, blue: 0.4, alpha: 1), 0, -1.0)]
            for (i, n) in nodes.enumerated() {
                dot(n.2, n.3, 0, color: i == lv ? n.1 : UIColor(white: 0.5, alpha: 1), r: 0.3)
                lbl(n.0, n.2, n.3 + 0.4)
            }
            g.addChildNode(arrowNode(from: SCNVector3(-1.2, 1.0, 0), to: SCNVector3(-0.3, 1.0, 0), color: .white))
            g.addChildNode(arrowNode(from: SCNVector3(0.3, 1.0, 0), to: SCNVector3(1.2, 1.0, 0), color: .white))
            g.addChildNode(arrowNode(from: SCNVector3(1.5, 0.7, 0), to: SCNVector3(0.3, -0.7, 0), color: .white))
            lbl("非生物环境：阳光、空气、水、土壤", -1.8, -1.8)
        case "energy-flow":
            let lv = Int(p("level", 0))
            let widths: [Double] = [2.4, 1.5, 0.8]
            let energies = ["生产者 100", "初级消费者 10–20", "次级消费者 1–4"]
            for i in 0..<3 {
                let box = boxNode(CGFloat(widths[i]), 0.6, 0.8,
                                  color: i == lv ? UIColor(red: 0.95, green: 0.6, blue: 0.15, alpha: 1) : UIColor(red: 0.3, green: 0.7, blue: 1, alpha: 1))
                box.position = SCNVector3(0, Float(1.2 - Double(i) * 0.8), 0); g.addChildNode(box)
                lbl(energies[i], widths[i] / 2 + 0.3, 1.2 - Double(i) * 0.8, kind: .number)
            }
            lbl("传递效率 10%–20% · 单向流动、逐级递减", -1.8, 2.2)
        case "population":
            let t = p("t", 5), K = p("K", 500)
            var jPts: [SCNVector3] = [], sPts: [SCNVector3] = []
            for i in 0...60 {
                let tt = Double(i) / 60 * 10
                jPts.append(SCNVector3(Float(tt * 0.4 - 2), Float(exp(tt * 0.35) * 0.25 - 0.5), 0))
                let sVal = K / (1 + exp(-0.8 * (tt - 5))) / K * 2.2
                sPts.append(SCNVector3(Float(tt * 0.4 - 2), Float(sVal - 0.5), 0))
            }
            g.addChildNode(lineNode(points: jPts, color: UIColor(white: 0.6, alpha: 1), name: "fx"))
            g.addChildNode(lineNode(points: sPts, color: UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1)))
            lbl("J 形（理想）", 1.2, 2.2)
            lbl("S 形（现实）", -1.8, 2.2)
            lbl(String(format: "K=%.0f · t=%.0f", K, t), -1.8, -1.6, kind: .number)
        case "phototropism":
            let light = p("light", 2), t = p("t", 6)
            let bend = min(light * t * 2.5, 40) * Double.pi / 180
            // 胚芽鞘：弯曲的杆（3 段折线，弯向光源）
            var px = 0.0, py = -1.5
            var prev = SCNVector3(0, -1.5, 0)
            for i in 0..<3 {
                let ang = bend * Double(i + 1) / 3
                px += sin(ang) * 0.7; py += cos(ang) * 0.7
                let cur = SCNVector3(Float(px), Float(py), 0)
                g.addChildNode(rodNode(from: prev, to: cur, r: 0.12, color: UIColor(red: 0.3, green: 0.8, blue: 0.3, alpha: 1)))
                prev = cur
            }
            dot(px + 0.1, py + 0.2, 0, color: UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1), r: 0.18)
            lbl("胚芽鞘顶端", px + 0.1, py + 0.5)
            g.addChildNode(arrowNode(from: SCNVector3(2.0, 1.5, 0), to: SCNVector3(0.8, 0.5, 0), color: UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1)))
            lbl("单侧光", 2.0, 1.8)
            // 生长素：背光侧多（右侧点多）
            for i in 0..<6 {
                dot(0.25, -1.0 + Double(i) * 0.35, 0.15, color: UIColor(red: 0.95, green: 0.6, blue: 0.2, alpha: 1), r: 0.06)
            }
            for i in 0..<2 {
                dot(-0.25, -0.8 + Double(i) * 0.5, 0.15, color: UIColor(red: 0.95, green: 0.6, blue: 0.2, alpha: 1), r: 0.06)
            }
            lbl("生长素：背光侧多 → 背光侧生长快", -1.8, -2.2)
            lbl(String(format: "弯曲角 ≈%.0f°", bend * 180 / Double.pi), -1.8, 2.2, kind: .number)
        case "protein":
            let t = Int(p("t", 1))
            if t == 0 {
                for i in 0..<10 {
                    dot(-2.0 + Double(i) * 0.45, 0.5, 0, color: UIColor(red: 0.3 + Double(i) * 0.05, green: 0.7, blue: 1, alpha: 1), r: 0.14)
                    lbl("aa\(i + 1)", -2.0 + Double(i) * 0.45, 0.8, kind: .number, size: 0.09)
                }
                lbl("一级结构：氨基酸序列（肽键连接）", -1.8, 1.6)
            } else if t == 1 {
                for i in 0..<24 {
                    let a = Double(i) * Double.pi / 3
                    dot(cos(a) * 0.7, -1.5 + Double(i) * 0.13, sin(a) * 0.7, color: UIColor(red: 0.95, green: 0.6, blue: 0.2, alpha: 1), r: 0.12)
                }
                lbl("二级结构：α-螺旋（氢键维持）", -1.8, 2.2)
                for i in 0..<3 {
                    let sheet = boxNode(1.2, 0.08, 0.4, color: UIColor(red: 0.3, green: 0.7, blue: 1, alpha: 1))
                    sheet.position = SCNVector3(1.2, Float(-0.5 + Double(i) * 0.5), 0); g.addChildNode(sheet)
                }
                lbl("β-折叠", 1.2, 1.3)
            } else {
                for i in 0..<16 {
                    let a = Double(i) * 1.7
                    dot(cos(a) * (0.4 + Double(i % 4) * 0.2), -1.0 + Double(i) * 0.13, sin(a) * 0.5,
                        color: UIColor(red: 0.95, green: 0.6, blue: 0.2, alpha: 1), r: 0.13)
                }
                lbl("三级结构：整条链盘曲折叠", -1.8, 2.2)
                lbl("维系：疏水作用、氢键、盐桥", -1.8, -1.8)
            }
        default:
            break
        }
        return g
    }

    // MARK: - Coordinator（每帧按相机位置切换棱的虚实）

    class Coordinator: NSObject, SCNSceneRendererDelegate {
        var content: SCNNode?
        var cameraNode: SCNNode?
        var cameraAnchor: SCNNode? // B0 距离约束锚点
        var sceneKey = ""
        var lastResetNonce = 0
        // v11 质量分档与生命周期
        weak var scnView: SCNView?
        var keyLight: SCNLight?
        var lastBuildSignature = ""
        private var memoryDegraded = false
        private var observers: [NSObjectProtocol] = []
        /// 粒子系统原始 birthRate（按对象记账，降档缩放不叠乘）
        private var particleBaseRates: [ObjectIdentifier: CGFloat] = [:]

        func attach(to view: SCNView) {
            scnView = view
            let center = NotificationCenter.default
            let qualityChanged: (Notification) -> Void = { [weak self] _ in
                DispatchQueue.main.async { self?.applyQuality() }
            }
            observers.append(center.addObserver(
                forName: ProcessInfo.thermalStateDidChangeNotification,
                object: nil, queue: .main, using: qualityChanged))
            observers.append(center.addObserver(
                forName: Notification.Name.NSProcessInfoPowerStateDidChange,
                object: nil, queue: .main, using: qualityChanged))
            // 切后台暂停渲染（回前台由 applyQuality 恢复）；内存警告降到最低档
            observers.append(center.addObserver(
                forName: UIApplication.didEnterBackgroundNotification,
                object: nil, queue: .main) { [weak self] _ in
                self?.scnView?.isPlaying = false
                self?.scnView?.rendersContinuously = false
            })
            observers.append(center.addObserver(
                forName: UIApplication.willEnterForegroundNotification,
                object: nil, queue: .main, using: qualityChanged))
            observers.append(center.addObserver(
                forName: UIApplication.didReceiveMemoryWarningNotification,
                object: nil, queue: .main) { [weak self] _ in
                self?.memoryDegraded = true
                self?.applyQuality()
            })
            applyQuality()
        }

        func detach() {
            for token in observers { NotificationCenter.default.removeObserver(token) }
            observers = []
            content = nil
            edgeNodes = []
            particleBaseRates = [:]
            scnView = nil
        }

        /// 按热状态/低电量/内存警告应用当前档位；前台才恢复持续渲染。
        func applyQuality() {
            guard let view = scnView else { return }
            let quality = True3DRenderQuality.current(memoryDegraded: memoryDegraded)
            view.preferredFramesPerSecond = quality.fps
            view.antialiasingMode = quality.antialiasing
            if let key = keyLight {
                key.castsShadow = quality.castsShadow
                key.shadowMapSize = CGSize(width: quality.shadowMapSize,
                                           height: quality.shadowMapSize)
                key.shadowSampleCount = quality.shadowSampleCount
            }
            cameraNode?.camera?.wantsHDR = quality.wantsHDR
            // 粒子出生率按档缩放（原始值记账，避免反复降档叠乘到 0）
            view.scene?.rootNode.enumerateChildNodes { node, _ in
                guard let systems = node.particleSystems else { return }
                for system in systems {
                    let id = ObjectIdentifier(system)
                    if particleBaseRates[id] == nil {
                        particleBaseRates[id] = system.birthRate
                    }
                    system.birthRate = (particleBaseRates[id] ?? system.birthRate)
                        * quality.particleScale
                }
            }
            let active = UIApplication.shared.applicationState == .active
            view.rendersContinuously = active
            view.isPlaying = active
        }
        /// （棱节点，棱中点相对立体中心的位置）：虚实判定用
        var edgeNodes: [(node: SCNNode, mid: SCNVector3)] = []
        var solidCenter = SCNVector3(0, 0.7, 0)

        func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
            // 远离相机的棱（被立体遮挡的一侧）变暗变淡，近侧棱保持亮色；
            // SceneKit 无课本式虚线，此处以明暗区分虚实（已知差异，见报告）。
            guard let cam = cameraNode else { return }
            let camPos = cam.position
            for (node, mid) in edgeNodes {
                let dx = mid.x - solidCenter.x, dy = mid.y - solidCenter.y, dz = mid.z - solidCenter.z
                let cx = camPos.x - solidCenter.x, cy = camPos.y - solidCenter.y,
                    cz = camPos.z - solidCenter.z
                let facing = dx * cx + dy * cy + dz * cz > 0
                node.geometry?.firstMaterial?.diffuse.contents =
                    facing ? UIColor.white : UIColor(white: 1, alpha: 0.35)
                node.geometry?.firstMaterial?.transparency = facing ? 1 : 0.45
            }
        }
    }
}

// MARK: - 真 3D 实时读数面板（与场景用同一套纯函数）

// MARK: - bench 公式读数求值器（与 Android BenchExpr 同语法）
// expr 只含参数键/prog 与 min/max/abs/sqrt/log10/log/exp/sin/cos/tan/asin/acos/atan、
// 四则/乘方(^ 或 **)/比较与三元式 `a if cond else b`；未知变量/定义域外返回 nil。
enum BenchExpr {
    static func eval(_ expr: String, vars: [String: Double]) -> Double? {
        var parser = Parser(s: Array(expr), vars: vars)
        guard let v = parser.parseTernary() else { return nil }
        parser.skip()
        return parser.pos >= parser.s.count && v.isFinite ? v : nil
    }

    private struct Parser {
        var s: [Character]
        var vars: [String: Double]
        var pos = 0
        mutating func skip() { while pos < s.count && s[pos] == " " { pos += 1 } }
        mutating func eat(_ c: Character) -> Bool {
            skip()
            if pos < s.count && s[pos] == c { pos += 1; return true }
            return false
        }
        mutating func eatWord(_ w: String) -> Bool {
            skip()
            let save = pos
            for c in w {
                if pos < s.count && s[pos] == c { pos += 1 } else { pos = save; return false }
            }
            if pos < s.count && (s[pos].isLetter || s[pos].isNumber || s[pos] == "_") {
                pos = save; return false
            }
            return true
        }
        mutating func parseTernary() -> Double? {
            guard let a = parseComparison() else { return nil }
            if eatWord("if") {
                guard let cond = parseComparison(), eatWord("else"),
                      let b = parseTernary() else { return nil }
                return cond != 0 ? a : b
            }
            return a
        }
        mutating func parseComparison() -> Double? {
            guard var a = parseAdditive() else { return nil }
            while true {
                skip()
                var op: String? = nil
                for cand in [">=", "<=", "==", "!=", ">", "<"] {
                    let save = pos
                    var ok = true
                    for c in cand {
                        if pos < s.count && s[pos] == c { pos += 1 } else { ok = false; break }
                    }
                    if ok { op = cand; break } else { pos = save }
                }
                guard let op, let b = parseAdditive() else { return a }
                switch op {
                case ">=": a = a >= b ? 1 : 0
                case "<=": a = a <= b ? 1 : 0
                case "==": a = a == b ? 1 : 0
                case "!=": a = a != b ? 1 : 0
                case ">": a = a > b ? 1 : 0
                default: a = a < b ? 1 : 0
                }
            }
        }
        mutating func parseAdditive() -> Double? {
            guard var a = parseMultiplicative() else { return nil }
            while true {
                if eat("+") { guard let b = parseMultiplicative() else { return nil }; a += b }
                else if eat("-") { guard let b = parseMultiplicative() else { return nil }; a -= b }
                else { return a }
            }
        }
        mutating func parseMultiplicative() -> Double? {
            guard var a = parsePower() else { return nil }
            while true {
                skip()
                if pos < s.count && s[pos] == "*" && !(pos + 1 < s.count && s[pos + 1] == "*") {
                    pos += 1
                    guard let b = parsePower() else { return nil }; a *= b
                } else if eat("/") {
                    guard let b = parsePower(), b != 0 else { return nil }; a /= b
                } else { return a }
            }
        }
        mutating func parsePower() -> Double? {
            guard let a = parseUnary() else { return nil }
            skip()
            let isPow = eat("^") || (pos + 1 < s.count && s[pos] == "*" && s[pos + 1] == "*")
            if isPow {
                if pos < s.count && s[pos] == "*" { pos += 2 }
                guard let b = parsePower() else { return nil }
                return pow(a, b)
            }
            return a
        }
        mutating func parseUnary() -> Double? {
            if eat("-") { return parseUnary().map { -$0 } }
            if eat("+") { return parseUnary() }
            return parsePrimary()
        }
        mutating func parsePrimary() -> Double? {
            skip()
            guard pos < s.count else { return nil }
            if eat("(") {
                guard let v = parseTernary(), eat(")") else { return nil }
                return v
            }
            if s[pos].isNumber || s[pos] == "." {
                var text = ""
                while pos < s.count && (s[pos].isNumber || s[pos] == ".") {
                    text.append(s[pos]); pos += 1
                }
                if pos < s.count && (s[pos] == "e" || s[pos] == "E") {
                    var j = pos + 1
                    if j < s.count && (s[j] == "+" || s[j] == "-") { j += 1 }
                    if j < s.count && s[j].isNumber {
                        text.append(s[pos]); pos += 1
                        if pos < s.count && (s[pos] == "+" || s[pos] == "-") {
                            text.append(s[pos]); pos += 1
                        }
                        while pos < s.count && s[pos].isNumber { text.append(s[pos]); pos += 1 }
                    }
                }
                return Double(text)
            }
            if s[pos].isLetter || s[pos] == "_" {
                var name = ""
                while pos < s.count && (s[pos].isLetter || s[pos].isNumber || s[pos] == "_") {
                    name.append(s[pos]); pos += 1
                }
                if eat("(") {
                    var args: [Double] = []
                    if !eat(")") {
                        while true {
                            guard let v = parseTernary() else { return nil }
                            args.append(v)
                            if eat(")") { break }
                            guard eat(",") else { return nil }
                        }
                    }
                    return applyFunc(name, args)
                }
                if let v = vars[name] { return v }
                if name == "pi" { return Double.pi }
                if name == "e" { return exp(1) }
                return nil
            }
            return nil
        }
        func applyFunc(_ name: String, _ args: [Double]) -> Double? {
            guard let a = args.first else { return nil }
            switch name {
            case "sqrt": return a >= 0 ? sqrt(a) : nil
            case "abs": return abs(a)
            case "log10": return a > 0 ? log10(a) : nil
            case "log", "ln": return a > 0 ? log(a) : nil
            case "exp": return exp(a)
            case "sin": return sin(a)
            case "cos": return cos(a)
            case "tan": return tan(a)
            case "asin": return abs(a) <= 1 ? asin(a) : nil
            case "acos": return abs(a) <= 1 ? acos(a) : nil
            case "atan": return atan(a)
            case "min": return args.min()
            case "max": return args.max()
            case "floor": return floor(a)
            case "ceil": return ceil(a)
            default: return nil
            }
        }
    }
}

/// bench 读数派生占位符（B6 参考式，双端同式）：n2x2/n2half/codonsM1/f2hi/f2lo/
/// gluO2/gluCO2/e1/e2/e3/Khalf/dnaCount/progPct
func benchDerivedVars(model: DemoModel, params: [String: Double], progress: Double) -> [String: Double] {
    var d: [String: Double] = [:]
    for param in model.params { d[param.k] = params[param.k] ?? param.def }
    d["prog"] = progress
    d["progPct"] = progress * 100
    if let n2 = d["n2"] { d["n2x2"] = n2 * 2; d["n2half"] = floor(n2 / 2) }
    if let c = d["codons"] { d["codonsM1"] = c - 1 }
    if let f2 = d["f2"] {
        let hi = (f2 * 3 / 4).rounded(); d["f2hi"] = hi; d["f2lo"] = f2 - hi
    }
    if model.id == "bio-respiration", let glu = d["glu"] {
        d["gluO2"] = glu * 6; d["gluCO2"] = glu * 6
    }
    if let input = d["input"], let eff = d["eff"] {
        let e = eff / 100
        d["e1"] = (input * e).rounded(); d["e2"] = (input * e * e).rounded()
        d["e3"] = (input * e * e * e).rounded()
    }
    if let k = d["K"] { d["Khalf"] = floor(k / 2) }
    if let r = d["rounds"] { d["dnaCount"] = pow(2, r) }
    return d
}

func benchShowOKReadout(_ show: BenchShow?, vars: [String: Double]) -> Bool {
    guard let show else { return true }
    func ok(_ k: String?, _ op: String?, _ v: Double?) -> Bool {
        guard let k, let op, let v else { return true }
        let x = vars[k] ?? 0
        switch op {
        case ">=": return x >= v
        case "<": return x < v
        case ">": return x > v
        case "<=": return x <= v
        default: return true
        }
    }
    return ok(show.k, show.op, show.v) && ok(show.k2, show.op2, show.v2)
        && ok(show.k3, show.op3, show.v3)
}

struct True3DReadoutView: View {
    var model: DemoModel
    var params: [String: Double]
    var progress: Double
    /// v9.4 Lane D 显示控制：数值标注关闭时，读数面板只留提示行。
    var flags: True3DDisplayFlags = True3DDisplayFlags()

    private func p(_ k: String, _ def: Double) -> Double { params[k] ?? def }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("进程 \(Int(progress * 100))%（播放/拖动进程滑杆实时变化）")
                .font(.subheadline.monospacedDigit())
            ForEach(readouts, id: \.self) { line in
                RichMathText(line, fontSize: 15)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var readouts: [String] {
        // 数值标注关闭：读数面板只留提示（画面上的数值标签已由 flags 同步隐藏）。
        if !flags.numbers {
            return ["数值标注已关闭——打开「数值标注」查看实时读数。"]
        }
        switch model.data.scene ?? "" {
        case "field3d":
            let v5 = p("v", 4), B = p("B", 0.6), E = p("E", 0)
            let traj = True3D.fieldTrajectory(x0: p("x0", 0), y0: p("y0", 0),
                                              thetaDeg: p("theta", 90), v5: v5, B: B, E: E)
            let idx = min(max(Int(progress * Double(max(traj.points.count - 1, 0))), 0),
                          max(traj.points.count - 1, 0))
            let pos = traj.points.isEmpty ? SCNVector3(0, 0, 0) : traj.points[idx]
            let spd = traj.speeds.isEmpty ? 0 : traj.speeds[idx]
            return [
                "回旋半径 r = \(String(format: "%.2f", True3D.protonRadiusCm(v5: v5, B: B))) cm",
                "回旋周期 T = \(String(format: "%.0f", True3D.protonPeriodNs(B: B))) ns",
                "当前位置 (x, y) = (\(String(format: "%.2f", pos.x)), \(String(format: "%.2f", pos.y)))",
                "瞬时速率 v = \(String(format: "%.2f", spd / 1e5)) ×10⁵ m/s　电场 E = \(String(format: "%.0f", E)) V/m",
                "注：画面轨迹半径为示意比例（已按 0.8–2.5 场景单位钳制），读数为真实值。",
            ]
        case "sphere3d":
            switch model.data.shape ?? "" {
            case "cuboid":
                let (R, rIn) = True3D.cuboidSphere(a: p("a", 3), b: p("b", 2), c: p("c", 4))
                return ["外接球 R = \(String(format: "%.2f", R))（球心：体对角线中点）",
                        rIn.map { "内切球 r = \(String(format: "%.2f", $0))" }
                            ?? "内切球：无（仅正方体有内切球）"]
            case "tetra":
                let t = True3D.tetraSphere(a: p("a", 2))
                return ["外接球 R = \(String(format: "%.2f", t.R))　内切球 r = \(String(format: "%.2f", t.rIn))",
                        "R : r = 3 : 1　球心在底面中心上方 h/4 = \(String(format: "%.2f", t.h / 4)) 处"]
            case "cylcone":
                let (R, rIn) = True3D.cylConeSphere(shape: p("shape", 0), r: p("r", 1), h: p("h", 3))
                return ["外接球 R = \(String(format: "%.2f", R))",
                        rIn.map { "内切球 r = \(String(format: "%.2f", $0))" }
                            ?? "内切球：无（圆柱须 h = 2r）"]
            default:
                let f = True3D.frustumSphere(R: p("R", 2), r: p("r", 1), h: p("h", 3))
                return ["外接球 R = \(String(format: "%.2f", f.Rs))　球心距下底 x = \(String(format: "%.2f", f.x))",
                        f.rIn.map { "内切球 r = \(String(format: "%.2f", $0))（母线 l = R+r 时存在）" }
                            ?? "内切球：无（须母线 l = R+r）"]
            }
        case "groove3d":
            // v94-groove：时间线驱动的实时读数（与场景同一套数值积分结果）。
            let tl = True3D.grooveTimeline(v0: p("v0", 8), m: p("m", 1), M: p("M", 3),
                                           Rg: p("Rg", 1))
            let time = progress * tl.duration
            let st = tl.state(at: time)
            let stage = tl.stageIndex(at: time)
            let stageName = model.data.phases.map { $0[min(stage, $0.count - 1)] } ?? ""
            var lines = [
                "阶段 \(stage + 1)/7：\(stageName)",
                "小球 vₓ = \(String(format: "%+.2f", st.vx)) m/s　v_y = \(String(format: "%+.2f", st.vy)) m/s　滑块 V = \(String(format: "%+.2f", st.V)) m/s",
                "系统动量 p = \(String(format: "%.2f", p("m", 1) * st.vx + p("M", 3) * st.V)) kg·m/s（初动量 \(String(format: "%.2f", p("m", 1) * p("v0", 8)))，守恒）　滑块位移 Δx = \(String(format: "%.2f", st.s)) m",
                "— 金色线：球心对地轨迹　— 粉色线：滑块位移",
            ]
            if stage == 2 || stage == 3 {
                if tl.hasExit {
                    lines.append("水平共速：小球水平速度 \(String(format: "%.2f", st.vx)) m/s / 滑块水平速度 \(String(format: "%.2f", st.V)) m/s / 水平速度相等，小球继续向上")
                } else {
                    lines.append("弧内最高点·共速：小球水平速度 \(String(format: "%.2f", st.vx)) m/s / 滑块水平速度 \(String(format: "%.2f", st.V)) m/s / 竖直速度为零，最大高度 \(String(format: "%.2f", tl.hMax)) m")
                }
            }
            if progress >= 0.999 {
                lines.append("完整对地轨迹·定格回看：末态小球 \(String(format: "%+.2f", tl.vxFinal)) m/s，滑块 \(String(format: "%+.2f", tl.vFinal)) m/s")
            }
            return lines
        case "mitosis3d":
            // v9.26：末期（默认分支）补一句说明：每条染色体 1 条染色单体，避免把“染色单体 46 条”误读为仍有姐妹染色单体。
            // 变量名用 mitoPhase：同 switch 的 bio3d 分支已有 let phase，Swift 同 switch 内重名会报 invalid redeclaration。
            let mitoPhase = Int(p("phase", 2))
            let m = True3D.mitosisReadouts(phase: mitoPhase)
            return ["染色体 \(m.chromosomes) 条　染色单体 \(m.chromatids) 条　DNA \(m.dna)",
                    "时期：第 \(mitoPhase + 1) 期 / 共 5 期" + (mitoPhase >= 4 ? "（末期：每条染色体 1 条染色单体）" : "")]
        case "magnet3d":
            switch model.data.shape ?? "bfield" {
            case "lorentz":
                let v5 = p("v", 2), B = p("B", 0.5)
                return ["回旋半径 r = \(String(format: "%.2f", True3D.lorentzRadiusCm(v5: v5, B: B)))cm（示意比例）　周期 T = \(String(format: "%.0f", True3D.protonPeriodNs(B: B)))ns",
                        "洛伦兹力 f = qvB，方向指向圆心（左手定则：B 向里、v 向右时 F 向上）"]
            case "em-induction":
                // BENCHMARK-3D 读数：E=nSΔB/Δt（S=0.01m² 明示）+ 当前插/拔与电流方向
                let emf = p("n", 100) * 0.01 * p("dBdt", 0.5)
                return ["感应电动势 E = nSΔB/Δt = \(String(format: "%.2f", emf))V（n=\(String(format: "%.0f", p("n", 100)))，S=0.01m²，ΔB/Δt=\(String(format: "%g", p("dBdt", 0.5)))T/s）",
                        progress < 0.5 ? "磁铁插入：磁通量 Φ 增大，感应电流俯视逆时针，指针右偏（楞次定律：增反）"
                                       : "磁铁拔出：磁通量 Φ 减小，感应电流反向，指针左偏（楞次定律：减同）"]
            default:
                return ["距导线 r = \(String(format: "%.0f", p("r", 5)))cm 处 B = \(String(format: "%.1f", True3D.wireB(I: p("I", 5), rCm: p("r", 5))))μT",
                        "B = μ₀I/(2πr)，方向由安培定则（右手螺旋）判断：电流向上时磁感线俯视为逆时针"]
            }
        case "drop3d":
            let (tTotal, vLand) = True3D.freefall(h: p("h", 20), g: p("g", 9.8))
            let t = progress * tTotal
            return ["下落时间 t = \(String(format: "%.2f", t))s / \(String(format: "%.2f", tTotal))s　瞬时速度 v = \(String(format: "%.1f", p("g", 9.8) * t))m/s",
                    "h = ½gt²，v = gt；落地速度 \(String(format: "%.1f", vLand))m/s（与质量无关）"]
        case "track3d":
            switch model.data.shape ?? "newton" {
            case "uacc":
                let (v, x) = True3D.uacc(v0: p("v0", 2), a: p("a", 2), t: progress * 4)
                return ["t = \(String(format: "%.1f", progress * 4))s　v = v₀+at = \(String(format: "%.1f", v))m/s　x = \(String(format: "%.1f", x))m",
                        "v-t 图斜率 = 加速度 a = \(String(format: "%g", p("a", 2)))m/s²"]
            case "friction":
                let f = True3D.friction(mu: p("mu", 0.4), m: p("m", 2))
                return ["摩擦力 f = μN = \(String(format: "%.2f", f))N　拉力 F = \(String(format: "%.0f", p("F", 8)))N",
                        p("F", 8) > f ? "F > f，木块滑动" : "F ≤ f，木块静止（静摩擦力 = F）"]
            case "impulse":
                let (I, dv) = True3D.impulse(F: p("F", 10), dt: p("dt", 2), m: p("m", 2))
                return ["冲量 I = FΔt = \(String(format: "%.0f", I))N·s　Δv = I/m = \(String(format: "%.0f", dv))m/s",
                        "F-t 图矩形面积 = 冲量"]
            case "hooke":
                return ["弹力 F = kx = \(String(format: "%.0f", True3D.hookeForce(k: p("k", 100), x: p("x", 0.2))))N",
                        "弹性限度内，弹力与形变量成正比"]
            case "energy":
                let (v, E) = True3D.mechEnergy(m: p("m", 2), h: p("h", 5))
                return ["落地速度 v = √(2gh) = \(String(format: "%.1f", v))m/s　mgh = \(String(format: "%.0f", E))J",
                        "动能与势能互化，总机械能守恒"]
            default:
                return ["加速度 a = F/m = \(String(format: "%.1f", True3D.newtonAcc(F: p("F", 10), m: p("m", 2))))m/s²",
                        "a 与 F 成正比、与 m 成反比"]
            }
        case "piston3d":
            switch model.data.shape ?? "pv" {
            case "adiabatic":
                let v1 = p("V", 2), p1 = p("p", 100)
                let p2 = p1 * pow(v1 / (2 * v1), 1.4)
                return ["绝热膨胀到 2V：p₂ = p₁(V₁/V₂)^γ = \(String(format: "%.1f", p2))kPa（γ = 1.4）",
                        "绝热：Q = 0，ΔU = W；绝热线比等温线陡"]
            case "carnot":
                let eta = True3D.carnotEta(TH: p("TH", 600), TC: p("TC", 300))
                return ["卡诺效率 η = 1−T_C/T_H = \(String(format: "%.0f", eta * 100))%",
                        "两热源间最高效率；p-V 图包围面积 = 净功"]
            case "ideal":
                return ["p = nRT/V = \(String(format: "%.0f", True3D.idealGasP(n: p("n", 1), T: p("T", 300), V_L: p("V", 22.4))))kPa",
                        "pV/T = nR = 常量"]
            case "thermo1":
                return ["ΔU = Q+W = \(String(format: "%.0f", p("Q", 200))) + (\(String(format: "%.0f", p("W", -120)))) = \(String(format: "%.0f", p("Q", 200) + p("W", -120)))J",
                        "吸热 Q > 0，W > 0 为外界对气体做功"]
            default:
                return ["pV = \(String(format: "%.0f", p("p", 100) * p("V", 2)))kPa·L（等温，pV = 常量）",
                        "玻意耳定律：温度不变时 p 与 V 成反比"]
            }
        case "wave3d":
            switch model.data.shape ?? "sound" {
            case "standing":
                let (lam, f) = True3D.standingWave(L: p("L", 1), n: p("n", 2))
                return ["波长 λ = 2L/n = \(String(format: "%.2f", lam))m　频率 f = \(String(format: "%.0f", f))Hz",
                        "波节处振幅为零，波腹处振幅最大"]
            case "interference":
                return ["条纹间距 Δx = Lλ/d = \(String(format: "%.1f", True3D.interferenceDx(L: p("L", 30), lam: p("lam", 1), d: p("d", 5))))cm",
                        "Δr = kλ 加强、Δr = (2k+1)λ/2 减弱"]
            case "doppler":
                return ["接收频率 f′ = \(String(format: "%.0f", True3D.dopplerF(f0: p("f0", 800), vs: p("vs", 20))))Hz（波源靠近，变高）",
                        "多普勒效应：波源与观察者相对运动所致"]
            case "harmonic":
                let (w, vmax) = True3D.harmonic(T: p("T", 2), A: p("A", 0.3))
                return ["角频率 ω = 2π/T = \(String(format: "%.2f", w))rad/s　最大速度 v_max = Aω = \(String(format: "%.2f", vmax))m/s",
                        "x = A·sin(ωt)，平衡位置速度最大"]
            default:
                return ["波长 λ = v/f = \(String(format: "%.2f", True3D.soundLambda(f: p("f", 440))))m（v = 340 m/s）",
                        "声波是纵波：空气分子疏密相间传播"]
            }
        case "orbit3d":
            switch model.data.shape ?? "centripetal" {
            case "kepler":
                return ["周期 T = √a³ = \(String(format: "%.2f", True3D.keplerPeriod(aAU: p("a", 2))))年",
                        "太阳在椭圆焦点上；相等时间扫过相等面积"]
            case "satellite":
                return ["卫星速度 v = \(String(format: "%.2f", True3D.satelliteV(hKm: p("h", 400))))km/s",
                        "第一宇宙速度 7.9 km/s，第二宇宙速度 11.2 km/s"]
            default:
                let (F, v) = True3D.centripetal(m: p("m", 1), w: p("w", 3), r: p("r", 1))
                let w = p("w", 3), r = p("r", 1)
                return ["v = ωr = \(String(format: "%.1f", v))m/s（切向）　aₙ = ω²r = \(String(format: "%.1f", w * w * r))m/s²（指向圆心）",
                        "F = mω²r = \(String(format: "%.1f", F))N　周期 T = 2π/ω = \(String(format: "%.2f", 2 * Double.pi / max(w, 0.01)))s；向心力只改变速度方向"]
            }
        case "vessel3d":
            if model.data.shape == "pressure" {
                return ["压强 p = F/S = \(String(format: "%.0f", True3D.pressure(F: p("F", 50), S: p("S", 0.05))))Pa",
                        "压力一定时，受力面积越小、压强越大"]
            }
            return ["浮力 F浮 = ρgV排 = \(String(format: "%.1f", True3D.buoyancy(rho: p("rho", 1.0), Vcm3: p("V", 500))))N",
                    "浮力等于排开液体的重力（阿基米德原理）"]
        case "decay3d":
            return ["t = \(String(format: "%.0f", progress * 3 * p("T", 5))) 时 N = \(String(format: "%.0f", True3D.decayN(N0: p("N0", 1000), t: progress * 3 * p("T", 5), Thalf: p("T", 5))))",
                    "每过一个半衰期 T½ = \(String(format: "%.0f", p("T", 5)))，核数减半"]
        case "pendulum3d":
            return ["周期 T = 2π√(l/g) = \(String(format: "%.2f", True3D.pendulumT(L: p("L", 1))))s",
                    "摆角很小（≤10°）时近似做简谐运动；周期与质量、摆角无关"]
        case "doubleslit3d":
            return ["条纹间距 Δx = lλ/d = \(String(format: "%.2f", True3D.doubleslitDx(l: p("l", 0.8), lamNm: p("lam", 600), dMm: p("d", 0.25))))mm",
                    "测 Δx 可算光的波长 λ = d·Δx/l"]
        case "collision3d":
            let (v1p, v2p, dEk) = True3D.collision(m1: p("m1", 2), m2: p("m2", 2), v1: p("v1", 4), mode: p("mode", 0))
            if p("mode", 0) < 0.5 {
                return ["弹性碰撞：v₁′ = \(String(format: "%.2f", v1p))m/s　v₂′ = \(String(format: "%.2f", v2p))m/s",
                        "动量与动能双守恒；等质量时交换速度"]
            }
            return ["完全非弹性：共速 V = \(String(format: "%.2f", v1p))m/s　动能损失 ΔE_k = \(String(format: "%.1f", dEk))J",
                    "动量守恒恒成立，动能损失最大"]
        case "solid3d":
            let shape = model.data.shape ?? "cuboid"
            let V = True3D.solidVolume(shape: shape, a: p("a", 3), b: p("b", 3), c: p("h", 2),
                                       R: p("R", 3), r: p("r", 2), h: p("h", 4))
            switch shape {
            case "tetra":
                let t = True3D.tetraSphere(a: p("a", 3))
                return ["体积 V = √2/12·a³ = \(String(format: "%.2f", V))　外接球 R = \(String(format: "%.2f", t.R))　内切球 r = \(String(format: "%.2f", t.rIn))",
                        "R : r = 3 : 1"]
            case "octa":
                return ["体积 V = √2/3·a³ = \(String(format: "%.2f", V))", "顶点 6、棱 12、面 8，V−E+F = 2"]
            case "cone":
                return ["体积 V = ⅓πr²h = \(String(format: "%.2f", V))　母线 l = \(String(format: "%.2f", sqrt(p("r", 2) * p("r", 2) + p("h", 4) * p("h", 4))))",
                        "侧面积 S = πrl"]
            case "cylinder":
                return ["体积 V = πr²h = \(String(format: "%.2f", V))　侧面积 S = 2πrh = \(String(format: "%.2f", 2 * Double.pi * p("r", 2) * p("h", 4)))",
                        "侧面展开为矩形（长 2πr、宽 h）"]
            case "sphere":
                return ["表面积 S = 4πr² = \(String(format: "%.2f", 4 * Double.pi * p("r", 3) * p("r", 3)))　体积 V = 4/3πr³ = \(String(format: "%.2f", V))",
                        "球的截面为圆，过球心时为大圆"]
            case "frustum":
                return ["体积 V = ⅓πh(R²+Rr+r²) = \(String(format: "%.2f", V))", "圆台由圆锥截得"]
            case "cube-section":
                // BENCHMARK-3D：边数由截平面 x+0.7y+0.45z=c 与 12 棱真实交点决定（3→4→5→6→5→4→3）
                let cc = 0.1 + 1.95 * p("t", 0.5)
                let sideCount = cc < 0.45 ? 3 : (cc < 0.7 ? 4 : (cc < 1.0 ? 5 : (cc < 1.15 ? 6 : (cc < 1.45 ? 5 : (cc < 1.7 ? 4 : 3)))))
                return ["截面：\(sideCount) 边形（截平面 x+0.7y+0.45z=\(String(format: "%.2f", cc * p("a", 3)))，拖 t 移动）",
                        "截面顶点都在棱上：平面截到几条棱，截面就是几边形（最多六边形）"]
            case "cylinder-unfold":
                return ["侧面积 S = 2πrh = \(String(format: "%.2f", 2 * Double.pi * p("r", 2) * p("h", 3)))",
                        "展开图：矩形，长 2πr、宽 h"]
            case "cone-unfold":
                let l = sqrt(p("r", 2) * p("r", 2) + p("h", 3) * p("h", 3))
                return ["侧面积 S = πrl = \(String(format: "%.2f", Double.pi * p("r", 2) * l))　扇形圆心角 θ = \(String(format: "%.0f", 360 * p("r", 2) / l))°",
                        "展开图：扇形，半径 l、弧长 2πr"]
            case "sphere-section":
                return ["截面圆半径 r = √(R²−d²) = \(String(format: "%.2f", sqrt(max(p("R", 3) * p("R", 3) - p("d", 1) * p("d", 1), 0))))",
                        "d = 0 时截面为大圆（半径 R）"]
            case "prism-tri", "prism-hex":
                return ["体积 V = Sh = \(String(format: "%.2f", V))", "棱柱体积 = 底面积 × 高"]
            case "pyramid-tri", "pyramid-quad":
                return ["体积 V = Sh/3 = \(String(format: "%.2f", V))", "棱锥体积是等底等高棱柱的三分之一"]
            default:
                return ["体积 V = abh = \(String(format: "%.2f", V))　体对角线 = \(String(format: "%.2f", sqrt(p("a", 3) * p("a", 3) + p("b", 3) * p("b", 3) + p("h", 2) * p("h", 2))))",
                        "外接球球心为体对角线中点"]
            }
        case "mol3d":
            // v9.10 Lane E：之前 iOS 分子读数只有参数回显（旋转/缩放），现与安卓同口径给分子信息
            let note = model.data.note ?? model.id
            let na = model.data.atoms?.count ?? 0
            let nb = model.data.bonds?.count ?? 0
            return ["分子式：\(note)　原子数 \(na)　化学键 \(nb) 条",
                    "球棍模型：球 = 原子（CPK 配色），棍 = 共价键（双键/三键为平行双棍/三棍）"]
        case "circuit3d":
            let U = p("U", 6)
            switch model.data.shape ?? "series" {
            case "capacitor":
                let (Q, E) = True3D.capacitor(C_uF: p("C", 100), U: U)
                return ["电荷量 Q = CU = \(String(format: "%.0f", Q))μC　电场能 E = ½CU² = \(String(format: "%.1f", E))mJ",
                        "C = Q/U，充电时电压表读数上升"]
            case "transformer":
                return ["副线圈电压 U₂ = \(String(format: "%.0f", True3D.transformerU2(U1: p("U1", 110), N1: p("N1", 200), N2: p("N2", 400))))V",
                        "U₁/U₂ = n₁/n₂（理想变压器）"]
            case "ac":
                return ["峰值 E_m = \(String(format: "%.0f", p("Em", 220)))V　有效值 E = \(String(format: "%.0f", True3D.acEff(Em: p("Em", 220))))V",
                        "e = E_m·sin ωt，中性面时 e = 0"]
            case "power":
                let (P, I) = True3D.power(U: U, R: p("R", 10))
                return ["电流 I = \(String(format: "%.2f", I))A　电功率 P = \(String(format: "%.1f", P))W",
                        "P = UI = U²/R，焦耳热 Q = I²Rt"]
            case "current":
                return ["电流 I = U/R = \(String(format: "%.2f", U / p("R", 10)))A",
                        "电流是电荷的定向移动，电子实际反向"]
            case "parallel":
                let (I, I1, I2) = True3D.parallelReadouts(U: U, R1: p("R1", 5), R2: p("R2", 10))
                return ["总电流 I = \(String(format: "%.2f", I))A　支路 I₁ = \(String(format: "%.2f", I1))A　I₂ = \(String(format: "%.2f", I2))A",
                        "各支路电压相等（= U = \(String(format: "%.0f", U))V），电流与电阻成反比：I₁/I₂ = R₂/R₁"]
            case "ohm":
                let (I, V) = True3D.ohmReadouts(U: U, R: p("R", 10), Rh: p("Rh", 5))
                return ["电流 I = \(String(format: "%.2f", I))A　定值电阻两端电压 U_R = \(String(format: "%.2f", V))V",
                        "I = U/(R+R滑)，滑片移动改变接入电阻，电流与电压同步变化"]
            default: // series
                let (I, V1, V2) = True3D.seriesReadouts(U: U, R1: p("R1", 5), R2: p("R2", 10))
                return ["电流 I = \(String(format: "%.2f", I))A（处处相等）　U₁ = \(String(format: "%.2f", V1))V　U₂ = \(String(format: "%.2f", V2))V",
                        "电压按电阻分配：U₁/U₂ = R₁/R₂，总电阻 R = R₁+R₂ = \(String(format: "%g", p("R1", 5) + p("R2", 10)))Ω"]
            }
        case "lens3d":
            switch model.data.shape ?? "concave" {
            case "lens":
                let f = p("f", 10), u = p("u", 30)
                let (v, m) = True3D.convexImage(f: f, u: u)
                if u == f {
                    return ["u = f：不成像（像在无穷远）　放大率 m = —",
                            "物在焦点上，出射光为平行光；u > f 成实像，u < f 成虚像"]
                }
                let kind = u > f ? "实像" : "虚像，物同侧"
                return ["像距 \(u > f ? "v" : "|v|") = \(String(format: "%.1f", abs(v)))cm（\(kind)）　放大率 m = \(String(format: "%.2f", m))",
                        "u > 2f 成倒立缩小实像，f < u < 2f 成倒立放大实像，u < f 成正立放大虚像"]
            case "reflection":
                return ["反射角 = 入射角 = \(String(format: "%.0f", p("theta", 45)))°",
                        "物像关于镜面对称，像为虚像"]
            case "total-reflection":
                let (_, crit) = True3D.refraction(theta1Deg: p("theta", 50), n: p("n", 1.5))
                return ["临界角 C = \(String(format: "%.1f", crit))°　入射角 θ = \(String(format: "%.0f", p("theta", 50)))°",
                        p("theta", 50) >= crit ? "θ ≥ C，发生全反射" : "θ < C，有折射光"]
            case "photoelectric":
                let ek = True3D.photoEk(nu14: p("nu", 8), W_eV: p("W", 2))
                return ["最大初动能 E_k = hν−W₀ = \(String(format: "%.2f", ek))eV",
                        ek > 0 ? "hν > W₀，有光电流" : "hν ≤ W₀，无光电子"]
            case "refraction":
                let (t2, crit) = True3D.refraction(theta1Deg: p("theta", 30), n: p("n", 1.5))
                return ["入射角 θ₁ = \(String(format: "%.0f", p("theta", 30)))°　折射角 θ₂ = \(String(format: "%.1f", t2))°　n = \(String(format: "%g", p("n", 1.5)))",
                        "n = sinθ₁/sinθ₂；临界角 C = \(String(format: "%.1f", crit))°（光密到光疏、入射角 ≥ C 时全反射）"]
            default: // concave
                let (v, m) = True3D.concaveImage(fAbs: p("f", 10), u: p("u", 20))
                return ["像距 |v| = \(String(format: "%.1f", abs(v)))cm（虚像，物同侧）　放大率 m = \(String(format: "%.2f", m))",
                        "凹透镜：像恒为正立、缩小、虚像；1/f = 1/u + 1/v（f 取负值）"]
            }
        case "efield3d":
            if model.data.shape == "efield-lines" {
                let E = True3D.pointE(Q_uC: abs(p("Q", 2)), r: p("r", 0.5))
                return ["E = kQ/r² = \(String(format: "%.0f", E))kV/m",
                        p("Q", 2) >= 0 ? "+Q 电场线向外辐射" : "−Q 电场线向内收敛；等势面为同心圆"]
            }
            return ["距 +Q r = \(String(format: "%g", p("r", 0.5)))m 处 E = \(String(format: "%.0f", True3D.pointE(Q_uC: p("Q", 2), r: p("r", 0.5))))kV/m",
                    "E = kQ/r²，方向沿径向向外；等势面是以 +Q 为圆心的同心圆"]
        case "lattice3d":
            let info = True3D.latticeInfo(shape: model.data.shape ?? "nacl")
            let n = Int(p("n", 2))
            return ["晶胞边长 a = \(info.a)　配位数 \(info.coord)",
                    "晶胞内容：\(info.cell)　密度 ρ = \(info.rho)",
                    "图中为 \(n)×\(n)×\(n) 个离子位置示意（晶格向三维无限延展）；离子化合物没有单个分子"]
        case "beaker3d":
            let shape = model.data.shape ?? "zn-cuso4"
            // v9.27：c 兜底按 shape 取数据默认（c=2：h2-burn/photosynthesis/respiration/esterification；
            // c=0.5：fe-cuso4/neutralization/salt-hydrolysis；其余 c=1）；旧版全形状统一 c=1。
            let c = p("c", shape == "h2-burn" || shape == "photosynthesis" || shape == "respiration" || shape == "esterification" ? 2 : (shape == "fe-cuso4" || shape == "neutralization" || shape == "salt-hydrolysis" ? 0.5 : 1))
            // v9.10 Lane E：滴定终点进程随 NaOH 浓度 c 变化（默认 c=0.5 时仍为 0.95）；其余形状的 c 见各分支第三行
            let endProg = min(0.95, max(0.2, 0.95 * 0.5 / max(c, 0.05)))
            switch shape {
            case "zn-cuso4":
                return ["Cu²⁺ 剩余浓度 ≈ \(String(format: "%.2f", c * (1 - progress))) mol/L　Cu 析出量 ∝ 进程 \(Int(progress * 100))%",
                        "Zn + Cu²⁺ = Zn²⁺ + Cu；溶液蓝色变浅说明 Cu²⁺ 减少"]
            case "fe-cuso4":
                return ["Cu²⁺ 剩余浓度 ≈ \(String(format: "%.2f", c * (1 - progress))) mol/L　溶液由蓝变浅绿（Fe²⁺ 生成）",
                        "Fe + Cu²⁺ = Fe²⁺ + Cu"]
            case "caco3-hcl":
                return ["CaCO₃ 剩余 ≈ \(String(format: "%.0f", (1 - progress) * 100))%　CO₂ 生成量 ∝ 进程 \(Int(progress * 100))%",
                        "CaCO₃ + 2H⁺ = Ca²⁺ + H₂O + CO₂↑；石灰水变浑浊检验 CO₂",
                        "盐酸浓度 c = \(String(format: "%g", c)) mol/L：反应速率 ∝ c（示意），浓度加倍、气泡约加倍"]
            case "al-hcl":
                return ["Al 剩余 ≈ \(String(format: "%.0f", (1 - progress) * 100))%　H₂ 生成量 ∝ 进程 \(Int(progress * 100))%",
                        "2Al + 6H⁺ = 2Al³⁺ + 3H₂↑",
                        "盐酸浓度 c = \(String(format: "%g", c)) mol/L：反应速率 ∝ c（示意），浓度加倍、气泡约加倍"]
            case "mg-hcl":
                return ["Mg 剩余 ≈ \(String(format: "%.0f", (1 - progress) * 100))%　H₂ 生成量 ∝ 进程 \(Int(progress * 100))%",
                        "Mg + 2H⁺ = Mg²⁺ + H₂↑；Mg 比 Al 活泼，反应更剧烈",
                        "盐酸浓度 c = \(String(format: "%g", c)) mol/L：反应速率 ∝ c（示意），浓度加倍、气泡约加倍"]
            case "neutralization":
                return [progress < endProg ? "未到滴定终点：溶液仍无色（酸过量）" : "滴定终点：溶液恰变浅红，30 s 不褪色",
                        "HCl + NaOH = NaCl + H₂O；酚酞遇碱变红",
                        "NaOH 浓度 c = \(String(format: "%g", c)) mol/L：滴定终点约在进程 \(Int(endProg * 100))%（c 越大终点越早）"]
            case "h2-burn":
                return ["氢气燃烧：2H₂ + O₂ = 2H₂O（点燃），淡蓝色火焰",
                        "烧杯内壁水雾证明生成了水；点燃前必须验纯",
                        "氢气流量 c = \(String(format: "%g", c))：火焰大小 ∝ 流量（示意）"]
            case "photosynthesis":
                return ["O₂ 生成量 ∝ 光照 × 进程；光合作用：6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂",
                        "带火星木条复燃检验 O₂",
                        "光照强度 c = \(String(format: "%g", c))：O₂ 释放速率 ∝ 光强（示意，光饱和点之前）"]
            case "respiration":
                return ["CO₂ 生成量 ∝ 进程；有氧呼吸：C₆H₁₂O₆ + 6O₂ = 6CO₂ + 6H₂O + 能量",
                        "澄清石灰水变浑浊检验 CO₂",
                        "葡萄糖浓度 c = \(String(format: "%g", c))：CO₂ 生成速率 ∝ 浓度（示意）"]
            case "salt-hydrolysis":
                return ["CH₃COO⁻ + H₂O ⇌ CH₃COOH + OH⁻；溶液 pH > 7，呈碱性",
                        "强碱弱酸盐水解呈碱性；越弱越水解",
                        "pH ≈ \(String(format: "%.2f", 14 + log10(sqrt(5.56e-10 * c))))（c = \(String(format: "%g", c)) mol/L；Kh = Kw/Ka ≈ 5.6×10⁻¹⁰）"]
            case "esterification":
                return ["乙酸乙酯生成量 ∝ 进程 \(Int(progress * 100))%；酯化反应是可逆反应",
                        "CH₃COOH + C₂H₅OH ⇌ CH₃COOC₂H₅ + H₂O（浓硫酸、加热）",
                        "乙醇:乙酸 = \(String(format: "%g", c)):1：酯层相对厚度 ∝ c/(c+1)（示意）"]
            case "benzene":
                return ["硝基苯生成量 ∝ 进程 \(Int(progress * 100))%；硝化反应是取代反应",
                        "C₆H₆ + HNO₃ → C₆H₅NO₂ + H₂O（浓硫酸、50–60 ℃）",
                        "硝酸:硫酸 = \(String(format: "%g", c)):1：硝基苯相对生成量 ∝ 配比（示意）"]
            case "corrosion":
                return [p("t", 0) < 0.5 ? "吸氧腐蚀：2Fe + O₂ + 2H₂O = 2Fe(OH)₂ → 铁锈" : "析氢腐蚀：Fe + 2H⁺ = Fe²⁺ + H₂↑",
                        "吸氧腐蚀是钢铁腐蚀的主要形式；防腐：牺牲阳极、涂层"]
            default:
                return ["当前：\(model.params.map { "\($0.label)：\(String(format: "%g", p($0.k, $0.def)))" }.joined(separator: "　"))"]
            }
        case "electro3d":
            if model.data.shape == "electrolysis-water" {
                let (h2, o2) = True3D.electrolysisGas(progress: progress, current: p("c", 0.5))
                return ["H₂ 体积（示意）\(String(format: "%.2f", h2))　O₂ 体积（示意）\(String(format: "%.2f", o2))　H₂:O₂ = 2:1",
                        "阴极：2H⁺ + 2e⁻ = H₂↑；阳极：4OH⁻ − 4e⁻ = 2H₂O + O₂↑"]
            }
            let t = p("t", 0)
            return [t < 0.5 ? "铜锌原电池：Zn − 2e⁻ = Zn²⁺（负极），Cu²⁺ + 2e⁻ = Cu（正极）"
                    : (t < 1.5 ? "银锌电池：Zn + Ag₂O + H₂O = Zn(OH)₂ + 2Ag"
                               : "氢氧燃料电池：2H₂ + O₂ = 2H₂O，产物只有水"),
                    "电子走导线，离子走盐桥，共同构成回路"]
        case "plant3d":
            let stage = min(2, Int(progress * 3))
            if model.data.shape == "nitric-acid" {
                let stages = ["氧化炉：4NH₃ + 5O₂ = 4NO + 6H₂O（Pt、800 ℃）",
                              "冷却氧化：2NO + O₂ = 2NO₂（红棕色）",
                              "吸收塔：3NO₂ + H₂O = 2HNO₃ + NO"]
                return ["当前阶段：\(stages[stage])", "氨氧化法制硝酸全流程；尾气须循环吸收处理"]
            }
            let t = p("t", 0)
            if t < 0.5 {
                let stages = ["浓缩氧化：2Br⁻ + Cl₂ = Br₂ + 2Cl⁻", "吹出：热空气吹出 Br₂ 蒸气", "吸收蒸馏：SO₂ 水溶液吸收，再氧化蒸馏得溴"]
                return ["当前阶段：\(stages[stage])", "海水提溴：氧化 → 吹出 → 吸收 → 蒸馏"]
            }
            let stages = ["晒盐母液：Mg²⁺ 富集", "沉淀：Mg²⁺ + 2OH⁻ = Mg(OH)₂↓（石灰乳）", "电解：Mg(OH)₂ → MgCl₂ → 电解熔融 MgCl₂ 得 Mg"]
            return ["当前阶段：\(stages[stage])", "海水提镁：沉淀 → 溶解 → 电解"]
        case "curve3d":
            let shape = model.data.shape ?? "func"
            switch shape {
            case "func":
                guard let expr = model.data.expr else { return [] }
                let segs = sampleFunction(expr: expr, params: params, xRange: -6...6, steps: 240)
                let feats = functionFeatures(segments: segs)
                let z = feats.zeros.map { String(format: "%.2f", $0) }.joined(separator: "、")
                let e = feats.extrema.map { String(format: "(%.2f, %.2f)", $0.x, $0.y) }.joined(separator: "、")
                return ["零点：\(z.isEmpty ? "无（采样区间内）" : z)　极值点：\(e.isEmpty ? "无" : e)",
                        "曲线由表达式 \(expr) 采样绘制；渐近线处断开"]
            case "conic-ellipse", "conic-ellipse-focus":
                let a = p("a", 3), b = p("b", 2)
                let c = sqrt(max(a * a - b * b, 0))
                return ["c = √(a²−b²) = \(String(format: "%.2f", c))　焦距 2c = \(String(format: "%.2f", 2 * c))　离心率 e = \(String(format: "%.2f", a > 0 ? c / a : 0))",
                        "椭圆上任意点到两焦点距离之和为 2a = \(String(format: "%.1f", 2 * a))"]
            case "conic-hyperbola", "conic-hyperbola-asym":
                let a = p("a", 2), b = p("b", 2)
                let c = sqrt(a * a + b * b)
                return ["c = √(a²+b²) = \(String(format: "%.2f", c))　渐近线 y = ±\(String(format: "%.2f", b / a))x　离心率 e = \(String(format: "%.2f", c / a))",
                        "双曲线上任意点到两焦点距离之差的绝对值为 2a = \(String(format: "%.1f", 2 * a))"]
            case "conic-parabola-right", "conic-parabola-left":
                let pp = p("p", 2)
                return ["焦点 (\(shape == "conic-parabola-right" ? "p/2" : "−p/2"), 0) = (\(String(format: "%.1f", shape == "conic-parabola-right" ? pp / 2 : -pp / 2)), 0)　准线 x = \(String(format: "%.1f", shape == "conic-parabola-right" ? -pp / 2 : pp / 2))",
                        "抛物线：到焦点与准线等距，离心率 e = 1"]
            case "conic-parabola-up", "conic-parabola-focus":
                let pp = p("p", 2)
                return ["焦点 (0, p/2) = (0, \(String(format: "%.1f", pp / 2)))　准线 y = \(String(format: "%.1f", -pp / 2))",
                        "抛物线：到焦点与准线等距，离心率 e = 1"]
            case "conic-parabola-down":
                let pp = p("p", 2)
                return ["焦点 (0, −p/2) = (0, \(String(format: "%.1f", -pp / 2)))　准线 y = \(String(format: "%.1f", pp / 2))",
                        "抛物线：到焦点与准线等距，离心率 e = 1"]
            case "conic-circle-std":
                return ["圆心 (\(String(format: "%g", p("a", 0))), \(String(format: "%g", p("b", 0))))　半径 r = \(String(format: "%g", p("r", 2)))",
                        "(x−a)²+(y−b)²=r²"]
            case "conic-line-circle":
                let r = p("r", 2), d = p("d", 1)
                return ["d = \(String(format: "%g", d))　r = \(String(format: "%g", r))　\(d < r ? "d<r：相交" : (abs(d - r) < 1e-9 ? "d=r：相切" : "d>r：相离"))",
                        "直线与圆的位置关系只看 d 与 r 的大小"]
            case "conic-chord":
                // v9.22：兜底 r 与数据默认一致（math-conic-chord：r=4）；旧版 r=2。
                let r = p("r", 4), d = p("d", 1)
                let l = 2 * sqrt(max(r * r - d * d, 0))
                return ["弦长 l = 2√(r²−d²) = \(String(format: "%.2f", l))　d = \(String(format: "%g", d))",
                        "垂径定理：弦心距、半弦、半径构成直角三角形"]
            case "conic-tangent":
                // v9.27：r 兜底与数据默认一致（math-conic-tangent：r=3）；旧版 r=2。
                let r = p("r", 3), k = p("k", 1)
                let phi = atan2(-1, k)
                return ["切点 (\(String(format: "%.2f", r * cos(phi))), \(String(format: "%.2f", r * sin(phi))))　切线斜率 k = \(String(format: "%g", k))",
                        "切线 ⊥ 过切点的半径"]
            case "conic-line-ellipse":
                // v9.26：兜底与数据默认一致（math-conic-line-ellipse：a=4、b=3、k=0、d=1）；旧版 a=3、b=2、k=0.5。
                let a = p("a", 4), b = p("b", 3), k = p("k", 0), d = p("d", 1)
                let A = b * b + a * a * k * k, B = 2 * a * a * k * d, C = a * a * (d * d - b * b)
                let disc = B * B - 4 * A * C
                return ["判别式 Δ = \(String(format: "%.2f", disc))　\(disc > 0 ? "Δ>0：相交（两交点）" : (abs(disc) < 1e-9 ? "Δ=0：相切" : "Δ<0：相离"))",
                        "直线 y=kx+d 与椭圆联立，消元后看 Δ"]
            case "conic-section":
                let alpha = p("alpha", 30), theta = p("theta", 60)
                let typeText = theta > 89 ? "圆" : (theta > alpha + 0.01 ? "椭圆" : (abs(theta - alpha) < 0.01 ? "抛物线" : "双曲线"))
                let ecc = cos(theta * Double.pi / 180) / cos(alpha * Double.pi / 180)
                return ["θ = \(String(format: "%.0f", theta))°　α = \(String(format: "%.0f", alpha))°　截面：\(typeText)　离心率 e=cosθ/cosα=\(String(format: "%.2f", ecc))",
                        "θ>α 椭圆（θ=90° 圆，e<1），θ=α 抛物线（e=1），θ<α 双曲线（e>1）；动点 P 沿真实交线描迹"]
            case "energy-curve":
                let ea = p("Ea", 100), withCat = p("t", 0) >= 0.5
                return ["活化能 Ea = \(String(format: "%.0f", withCat ? ea * 0.6 : ea)) kJ/mol（\(withCat ? "有催化剂，降低 40%" : "无催化剂")）　ΔH = −92 kJ/mol",
                        "催化剂降低活化能，不改变 ΔH 与化学平衡"]
            case "vector-add":
                let ax = p("ax", 2), ay = p("ay", 1), bx = p("bx", 1), by = p("by", 2)
                return ["a+b = (\(String(format: "%g", ax + bx)), \(String(format: "%g", ay + by)))　|a| = \(String(format: "%.2f", sqrt(ax * ax + ay * ay)))　|b| = \(String(format: "%.2f", sqrt(bx * bx + by * by)))",
                        "平行四边形法则：对角线即 a+b"]
            case "vector-coord":
                // v9.7 Lane 4：vector-coord 的数据参数是 x1/y1/x2/y2（与场景同口径），之前读 ax/ay/bx/by 默认值
                let x1 = p("x1", 2), y1 = p("y1", 1), x2 = p("x2", 1), y2 = p("y2", 2)
                return ["a+b = (\(String(format: "%g", x1 + x2)), \(String(format: "%g", y1 + y2)))　|a| = \(String(format: "%.2f", sqrt(x1 * x1 + y1 * y1)))　|b| = \(String(format: "%.2f", sqrt(x2 * x2 + y2 * y2)))",
                        "平行四边形法则：对角线即 a+b；坐标相加"]
            case "vector-proj":
                // v9.21：兜底 bx/by 与数据默认一致（math-vector-proj：b=(3,0)）；旧版 (1,2)。
                let ax = p("ax", 2), ay = p("ay", 1), bx = p("bx", 3), by = p("by", 0)
                let dotAB = ax * bx + ay * by, bb = bx * bx + by * by
                return ["投影数量 = \(String(format: "%.2f", bb > 0 ? dotAB / sqrt(bb) : 0))　a·b = \(String(format: "%.2f", dotAB))",
                        "投影数量 = |a|cosθ；点到直线只用投影法"]
            case "vector-dot":
                // v9.22：兜底与自身数据默认一致（math-vector-dot：a=(3,0)、b=(2,2)）；v9.21 误写为向量组 (3,0)。
                let ax = p("ax", 3), ay = p("ay", 0), bx = p("bx", 2), by = p("by", 2)
                return ["a·b = \(String(format: "%.2f", ax * bx + ay * by)) = |a||b|cosθ",
                        "a·b = x₁x₂+y₁y₂；垂直时 a·b = 0"]
            case "vector-angle":
                // v9.22：兜底与自身数据默认一致（math-vector-angle：a=(3,1)、b=(1,3)）；v9.21 误写为向量组 (3,0)。
                let ax = p("ax", 3), ay = p("ay", 1), bx = p("bx", 1), by = p("by", 3)
                let dotAB = ax * bx + ay * by
                let ma = sqrt(ax * ax + ay * ay), mb = sqrt(bx * bx + by * by)
                let cosT = (ma > 0 && mb > 0) ? max(-1, min(1, dotAB / (ma * mb))) : 1
                return ["cosθ = \(String(format: "%.2f", cosT))　θ = \(String(format: "%.1f", acos(cosT) * 180 / Double.pi))°",
                        "0° ≤ θ ≤ 180°；求夹角先求数量积与模长"]
            case "vector-decomp":
                return ["a = \(String(format: "%g", p("x", 2)))·e₁ + \(String(format: "%g", p("y", 1)))·e₂",
                        "平面向量基本定理：不共线的 e₁、e₂ 表示平面内任一向量"]
            case "vector-collinear":
                let ax = p("ax", 2), ay = p("ay", 1), k = p("k", 2)
                return ["b = λa = (\(String(format: "%g", ax * k)), \(String(format: "%g", ay * k)))　λ = \(String(format: "%g", k))",
                        "b = λa 时两向量共线"]
            case "chart-sum-geo":
                // v9.27：q/n 兜底与数据默认一致（math-chart-sum-geo：q=2、n=10）；旧版 q=0.5、n=5。
                let a1 = p("a1", 1), q = p("q", 2), n = max(1, Int(p("n", 10)))
                return ["Sₙ = \(String(format: "%.2f", True3D.geoSum(a1: a1, q: q, n: n)))　a₁ = \(String(format: "%g", a1))　q = \(String(format: "%g", q))　n = \(n)",
                        "q≠1 时 Sₙ = a₁(1−qⁿ)/(1−q)"]
            case "chart-arith-sum":
                // v9.21：兜底 d 与数据默认一致（math-chart-arith-sum：d=1）；旧版 d=2。
                let a1 = p("a1", 1), d = p("d", 1), n = max(1, Int(p("n", 5)))
                return ["Sₙ = \(String(format: "%.2f", True3D.arithSum(a1: a1, d: d, n: n)))　a₁ = \(String(format: "%g", a1))　d = \(String(format: "%g", d))　n = \(n)",
                        "Sₙ = n(a₁+aₙ)/2（倒序相加法）"]
            case "chart-binomial":
                let n = max(1, Int(p("n", 5))), pp = p("p", 0.5)
                let kmax = max(0, Int(round(Double(n) * pp)))
                return ["P(X=\(kmax)) = \(String(format: "%.3f", True3D.binomialPMF(n: n, k: kmax, p: pp)))　E(X) = np = \(String(format: "%.1f", Double(n) * pp))　D(X) = \(String(format: "%.2f", Double(n) * pp * (1 - pp)))",
                        "P(X=k) = C(n,k)p^k(1−p)^(n−k)"]
            case "chart-normal":
                let mu = p("mu", 0), sigma = p("sigma", 1)
                return ["X ~ N(\(String(format: "%g", mu)), \(String(format: "%g", sigma))²)　峰值 f(μ) = \(String(format: "%.2f", True3D.normalPDF(x: mu, mu: mu, sigma: sigma)))",
                        "μ±σ 内约 68%，μ±2σ 内约 95%，μ±3σ 内约 99.7%"]
            case "chart-freq", "chart-freq-line":
                let w = p("w", 5)
                let gCount = max(3, min(10, Int((25 / w).rounded())))
                return ["组距 w = \(String(format: "%g", w))　组数 \(gCount)　频率之和 = 1（小矩形面积 = 频率）",
                        "直方图看面积，不是看高度；众数在最高矩形处"]
            case "chart-median":
                let w = p("w", 1), n = max(3, min(8, Int(p("n", 5))))
                let freqs: [Double]
                if n == 5 {
                    freqs = [0.1, 0.2, 0.4, 0.2, 0.1]
                } else {
                    let weights = (0..<n).map { min(Double($0 + 1), Double(n - $0)) }
                    let s = weights.reduce(0, +)
                    freqs = weights.map { $0 / s }
                }
                var cumF = 0.0, medianData = 0.0, found = false
                for i in 0..<n {
                    let before = cumF
                    cumF += freqs[i]
                    if !found && cumF >= 0.5 {
                        found = true
                        medianData = (Double(i) + (0.5 - before) / freqs[i]) * w
                    }
                }
                return ["中位数 ≈ \(String(format: "%.2f", medianData))（组距 w = \(String(format: "%g", w))，组数 \(n)）　面积平分点，左右面积各 0.5",
                        "中位数是累计频率 0.5 对应的横坐标"]
            case "chart-scatter":
                return ["相关系数 r = \(String(format: "%g", p("r", 0.8)))　|r| 越大，线性相关越强",
                        "r>0 正相关，r<0 负相关，r≈0 不相关"]
            case "chart-regression":
                // v9.27：b 兜底与数据默认一致（math-chart-regression：b=0.8）；旧版 b=0.7。
                return ["回归直线 ŷ = \(String(format: "%.2f", p("b", 0.8)))x + \(String(format: "%.2f", p("a", 0)))　必过样本中心点 (x̄, ȳ)",
                        "最小二乘法：残差平方和最小"]
            default:
                return ["当前：\(model.params.map { "\($0.label)：\(String(format: "%g", p($0.k, $0.def)))" }.joined(separator: "　"))"]
            }
        case "bio3d":
            let shape = model.data.shape ?? "dna"
            let phase = Int(p("phase", 0))
            switch shape {
            case "dna":
                return ["已显示 \(min(max(Int(p("bp", 10)), 1), Int(p("turns", 2)) * 10)) 对碱基对　螺距 3.4 nm / 10 对　直径 2 nm",
                        "A—T（2 个氢键）、G—C（3 个氢键）；反向平行双螺旋"]
            case "dna-replication":
                return ["半保留复制：每个子代 DNA 一条旧链、一条新链",
                        "复制需要模板、原料（脱氧核苷酸）、能量、酶；边解旋边复制"]
            case "meiosis":
                let (c, cd) = True3D.meiosisCounts(phase: phase)
                return ["染色体 \(c) 条　染色单体 \(cd) 条（人体 2n=46，减数分裂后 n=23）",
                        "减数分裂：染色体复制一次，细胞连续分裂两次"]
            case "population":
                return ["环境容纳量 K = \(String(format: "%.0f", p("K", 500)))　时间 t = \(String(format: "%.0f", p("t", 5)))",
                        "S 形曲线：K/2 时增长速率最大；J 形是理想模型"]
            case "hormone":
                let glu = p("glucose", 5.5)
                return ["血糖 \(String(format: "%.1f", glu)) mmol/L（正常 3.9–6.1）　\(glu > 6.1 ? "偏高：胰岛素分泌增加" : (glu < 3.9 ? "偏低：胰高血糖素分泌增加" : "正常范围"))",
                        "胰岛素是唯一降血糖激素；负反馈调节"]
            case "blood-type":
                return ["子代：\(True3D.bloodTypeCross(father: Int(p("father", 1)), mother: Int(p("mother", 4))))",
                        "ABO 血型：IA、IB 对 i 为显性；IAIB 为 AB 型"]
            case "mendel":
                return ["F₂ 高茎 : 矮茎 = 3:1　基因型 DD:Dd:dd = 1:2:1",
                        "等位基因分离，配子各带一个"]
            case "energy-flow":
                return ["生产者 100 → 初级消费者 10–20 → 次级消费者 1–4（示意）　传递效率 10%–20%",
                        "能量流动单向、不循环、逐级递减"]
            case "genetic-code":
                let codons = ["AUG：甲硫氨酸（起始）", "UUU：苯丙氨酸", "GCU：丙氨酸", "UAA：终止"]
                let idx = min(max(Int(p("codon", 0)), 0), 3)
                return ["当前密码子 \(codons[idx])　密码子共 64 种，决定 20 种氨基酸",
                        "起始密码 AUG，终止密码 UAA/UAG/UGA"]
            case "phototropism":
                let bend = min(p("light", 2) * p("t", 6) * 2.5, 40)
                return ["弯曲角 ≈ \(String(format: "%.0f", bend))°（示意）　单侧光越强、时间越长，弯曲越明显",
                        "生长素背光侧多，背光侧生长快，胚芽鞘向光弯曲"]
            case "nerve":
                let stages = ["静息电位：外正内负（约 −70 mV）", "动作电位：Na⁺ 内流，峰值约 +30 mV", "复极化：K⁺ 外流，恢复静息电位", "突触传递：化学信号到下一个神经元"]
                return ["当前：\(stages[min(max(phase, 0), 3)])　动作电位进程 t = \(String(format: "%g", p("t", 5)))",
                        "兴奋以电信号传导，突触处以化学信号传递"]
            case "photosynthesis":
                // v9.9 Lane D：之前 bio3d 读数缺 photosynthesis 分支，phase/light 只回显参数
                let stages = ["光反应：类囊体薄膜", "暗反应：叶绿体基质", "产物积累：糖类 + O₂", "光合作用全过程"]
                return ["当前：\(stages[min(max(phase, 0), 3)])　光照强度 \(String(format: "%g", p("light", 2)))：O₂ 释放速率 ∝ 光强（示意，光饱和点之前）",
                        "6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂（光照、叶绿体）"]
            case "respiration":
                // v9.9 Lane D：之前 bio3d 读数缺 respiration 分支，phase 只回显参数
                let stages = ["第一阶段：细胞质基质，葡萄糖 → 丙酮酸", "第二阶段：线粒体基质，丙酮酸 → CO₂", "第三阶段：线粒体内膜，[H] + O₂ → H₂O（放能最多）"]
                return ["当前：\(stages[min(max(phase, 0), 2)])",
                        "C₆H₁₂O₆ + 6O₂ = 6CO₂ + 6H₂O + 能量"]
            case "gene-expression":
                return ["转录在细胞核，翻译在核糖体；密码子是 mRNA 上三个相邻碱基",
                        "DNA → mRNA → 蛋白质"]
            case "immunity":
                // v9.7 Lane 4：之前 bio3d 读数缺 immunity 分支，line/phase 只回显参数
                let line = Int(p("line", 0))
                let stages = line == 0 ? ["抗原", "B 细胞", "浆细胞", "抗体"] : ["抗原", "T 细胞", "效应 T 细胞", "靶细胞裂解"]
                return ["\(line == 0 ? "体液免疫" : "细胞免疫")：当前 \(stages[min(max(phase, 0), 3)])",
                        "体液免疫主角是抗体，细胞免疫主角是效应 T 细胞；记忆细胞保留免疫记忆"]
            case "ecosystem":
                // v9.10 Lane E：之前 bio3d 读数缺 ecosystem 分支，level 只回显参数
                let ecoNames = ["生产者", "初级消费者", "次级消费者", "分解者"]
                let ecoRoles = ["光合作用固定太阳能", "植食动物", "肉食动物", "细菌与真菌分解动植物遗体"]
                let lv = min(max(Int(p("level", 0)), 0), 3)
                return ["当前：\(ecoNames[lv])　\(ecoRoles[lv])",
                        "生态系统 = 生物群落 + 非生物环境；能量单向流动、逐级递减"]
            case "evolution":
                // v9.10 Lane E：之前 bio3d 读数缺 evolution 分支；频率公式与场景曲线同口径（示意）
                let et = p("t", 5), es = p("s", 0.5)
                let freq = 0.5 / (1 + exp(-es * (et - 5))) + 0.1
                return ["A 基因频率 ≈ \(String(format: "%.2f", freq))（t = \(String(format: "%.0f", et)) 代，选择强度 s = \(String(format: "%.1f", es))；示意曲线）",
                        "自然选择使有利基因频率定向上升；进化的实质是基因频率的定向改变"]
            case "protein":
                // v9.10 Lane E：之前 bio3d 读数缺 protein 分支，t 只回显参数
                let proNames = ["一级结构：氨基酸序列（肽键连接）", "二级结构：α-螺旋 / β-折叠（氢键维持）", "三级结构：整条链的空间结构"]
                let pt = min(max(Int(p("t", 1)), 0), 2)
                return ["当前：\(proNames[pt])",
                        "结构决定功能；变性破坏空间结构，不破坏肽键"]
            default:
                return ["当前：\(model.params.map { "\($0.label)：\(String(format: "%g", p($0.k, $0.def)))" }.joined(separator: "　"))"]
            }
        case "reaction3d":
            // v9.7 Lane 4：之前 reaction3d 读数只有参数回显，现与场景同口径给计算效果（示意）
            let prog = progress
            switch model.id {
            case "chem-rxn-haber-3d":
                let T = p("T", 400), pr = p("p", 10)
                let rate = max(0.2, 1.3 - T / 1000) * min(1.4, 0.5 + pr / 10)
                return ["NH₃ 相对浓度（示意）≈ \(String(format: "%.0f", min(100, prog * rate * 100)))%　T = \(String(format: "%.0f", T))℃　p = \(String(format: "%g", pr)) MPa",
                        "放热反应：T↑ 平衡左移，p↑ 平衡右移"]
            case "chem-rxn-sulfuric-3d":
                let T = p("T", 450), c = p("c", 1)
                let conv = exp(-pow((T - 450) / 250, 2)) * min(c / 2, 1)
                return ["SO₃ 转化率（示意）≈ \(String(format: "%.0f", prog * conv * 100))%　T = \(String(format: "%.0f", T))℃（450℃附近最高）",
                        "接触室催化氧化：2SO₂ + O₂ ⇌ 2SO₃"]
            case "chem-rxn-chloralkali-3d":
                return ["气体生成速率 ∝ I·c（I = \(String(format: "%g", p("I", 2))) A，c = \(String(format: "%g", p("c", 1))) mol/L）",
                        "阳极：2Cl⁻ − 2e⁻ = Cl₂↑；阴极：2H⁺ + 2e⁻ = H₂↑"]
            case "chem-rxn-iron-3d":
                let T = p("T", 1500), ore = p("ore", 2)
                let rate = min(2.0, 0.4 + (T - 1200) / 1500 + ore * 0.2)
                return ["铁水生成量（示意）≈ \(String(format: "%.0f", min(100, prog * rate * 100)))%　炉温 \(String(format: "%.0f", T))℃",
                        "高炉炼铁：CO 作还原剂，Fe₂O₃ + 3CO = 2Fe + 3CO₂"]
            case "chem-rxn-ammonia-3d":
                return ["NH₃ 生成速率（示意）∝ 温度 × 药品质量（m = \(String(format: "%g", p("m", 10))) g）",
                        "2NH₄Cl + Ca(OH)₂ = CaCl₂ + 2NH₃↑ + 2H₂O（加热）"]
            default: // chem-rxn-ethylene-3d
                let T = p("T", 170)
                return [T < 150 ? "主产物：乙醚（140℃附近，取代反应）" : (T >= 160 ? "主产物：乙烯（170℃，消去反应）" : "乙烯/乙醚混合（过渡温区）"),
                        "乙醇消去制乙烯须迅速升温到 170℃，温度计水银球浸入液面下"]
            }
        case "chembench3d", "biobench3d", "physbench3d", "mathbench3d", "mol-explorer3d":
            // bench 共享定义读数（B1/B6/B3/B45/B7/B8 同口径）：文本行 {占位符} 替换 +
            // readoutFormulas 实时求值 + phenomena 现象清单随进程点亮
            guard let bench = model.data.bench else { return ["bench 定义缺失"] }
            let stepCount = max(model.data.steps?.count ?? 1, 1)
            let cur = min(Int(progress * Double(stepCount)), stepCount - 1)
            let vars = benchDerivedVars(model: model, params: params, progress: progress)
            var lines = ["当前步骤 \(cur + 1)/\(stepCount)（装置上金色高亮部件即本步）"]
            for r in bench.readouts where benchShowOKReadout(r.show, vars: vars) {
                var text = r.text
                // 长键先替换，避免 {e} 误伤 {e1}
                for k in vars.keys.sorted(by: { $0.count > $1.count }) {
                    text = text.replacingOccurrences(of: "{\(k)}", with: String(format: "%.4g", vars[k] ?? 0))
                }
                lines.append(text)
            }
            for f in bench.readoutFormulas ?? [] {
                if let v = BenchExpr.eval(f.expr, vars: vars) {
                    let basis = f.basis.map { "（\($0)）" } ?? ""
                    lines.append("\(f.name) = \(String(format: "%.4g", v)) \(f.unit)\(basis)")
                } else {
                    lines.append("\(f.name)：当前参数下无定义（如全反射/定义域外）")
                }
            }
            if let phens = bench.phenomena, !phens.isEmpty {
                lines.append("现象清单：")
                for ph in phens {
                    lines.append(progress >= ph.at ? "☑ \(ph.text)" : "☐ \(ph.text)")
                }
            }
            return lines
        default: // 其余场景：参数回显
            guard !model.params.isEmpty else { return [] }
            return ["当前：\(model.params.map { "\($0.label)：\(String(format: "%g", p($0.k, $0.def)))" }.joined(separator: "　"))"]
        }
    }
}

// MARK: - 复合场数值输入（入射点 / 方向 / 速度 / 场强可直接输数字，与滑杆同步）

struct True3DFieldNumberFields: View {
    @Binding var params: [String: Double]
    @State private var texts: [String: String] = [:]

    private let keys: [(String, String)] = [
        ("x0", "入射点 x₀"), ("y0", "入射点 y₀"), ("theta", "方向角 θ°"),
        ("v", "速率 v（×10⁵ m/s）"), ("B", "磁感应强度 B（T）"), ("E", "电场 E（V/m）"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("数值输入（与上方滑杆同步）").font(.subheadline.bold())
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(keys, id: \.0) { key, label in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(label).font(.caption).foregroundStyle(.secondary)
                        TextField(label, text: Binding(
                            get: { texts[key] ?? String(format: "%g", params[key] ?? 0) },
                            set: { new in
                                texts[key] = new
                                if let v = Double(new) { params[key] = v }
                            }
                        ))
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)
                        .frame(minHeight: 44)
                    }
                }
            }
        }
        .onAppear {
            for (key, _) in keys { texts[key] = String(format: "%g", params[key] ?? 0) }
        }
        .onChange(of: params) { _, newParams in
            // 只同步“文本解析值 ≠ 新参数值”的格子，避免打断正在输入的数字（如 "1."）
            for (key, _) in keys {
                if Double(texts[key] ?? "") != newParams[key] {
                    texts[key] = String(format: "%g", newParams[key] ?? 0)
                }
            }
        }
    }
}

// MARK: - 圆槽分阶段控制（v94-groove）：初速度预设 + 阶段跳转

struct GrooveStageControls: View {
    var model: DemoModel
    @Binding var params: [String: Double]
    @Binding var progress: Double
    @Binding var playing: Bool

    private func timeline() -> True3D.GrooveTimeline {
        True3D.grooveTimeline(v0: params["v0"] ?? 8, m: params["m"] ?? 1,
                              M: params["M"] ?? 3, Rg: params["Rg"] ?? 1)
    }

    var body: some View {
        let tl = timeline()
        let stages = Array((model.data.phases ?? []).prefix(7))
        let current = tl.stageIndex(at: progress * tl.duration)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("初速度预设").font(.subheadline)
                ForEach([4.0, 8.0], id: \.self) { v in
                    Button("\(String(format: "%.1f", v)) m/s") {
                        params["v0"] = v
                        progress = 0
                        playing = false
                    }
                    .frame(minHeight: 44)
                    .buttonStyle(.bordered)
                    .tint((params["v0"] ?? 8) == v ? .blue : .secondary)
                }
                Spacer()
                Text("共速 V₁ = \(String(format: "%.2f", tl.v1)) m/s")
                    .font(.subheadline.monospacedDigit())
            }
            // 阶段跳转（无离口时 ④⑤ 为空阶段，不可点）
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(stages.indices, id: \.self) { idx in
                        let start = tl.stageStarts[idx]
                        let end = tl.stageStarts[idx + 1]
                        let enabled = end - start > 1e-9
                        Button("\(idx + 1). \(stages[idx])") {
                            progress = start / tl.duration
                            playing = false
                        }
                        .disabled(!enabled)
                        .frame(minHeight: 44)
                        .buttonStyle(.bordered)
                        .tint(idx == current ? .blue : .secondary)
                        .opacity(enabled ? 1 : 0.4)
                    }
                }
            }
        }
    }
}
