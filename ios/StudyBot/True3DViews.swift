import SwiftUI
import SceneKit

// MARK: - v9.3 Lane D 真 3D（SceneKit，原生系统框架，无外部库）
//
// 渲染标准对照演示空间 zhen-3dmo-xing-xiao-guo-yan-shi（Three.js 样板）：
// 深色舞台、轨道旋转 + 缩放、标注钉在零件上、参数即时驱动画面、实时读数 + 现象 + 方程式。
// 本文件把同一标准搬进原生 SceneKit：SCNView 自带轨道相机（allowsCameraControl），
// 材质用 MeshStandard 系（SCNMaterial：漫反射 + 粗糙度 + 金属度 + 透明玻璃），
// 标注用 SCNText 钉在节点上，轨迹/半径/球心全部由参数实时算出。
// engine == "scenekit" 的模型走这里；旧 172 条（engine 为空）继续走 2D Canvas，不受影响。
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
}

// MARK: - 场景搭建小工具

private func mat(_ color: UIColor, roughness: CGFloat = 0.4, metalness: CGFloat = 0.1,
                 alpha: CGFloat = 1) -> SCNMaterial {
    let m = SCNMaterial()
    m.diffuse.contents = color
    m.roughness.contents = roughness
    m.metalness.contents = metalness
    m.transparency = alpha
    return m
}

private func sphereNode(r: CGFloat, color: UIColor, alpha: CGFloat = 1) -> SCNNode {
    let n = SCNNode(geometry: SCNSphere(radius: r))
    n.geometry?.firstMaterial = mat(color, alpha: alpha)
    return n
}

private func cylinderNode(r: CGFloat, h: CGFloat, color: UIColor, alpha: CGFloat = 1) -> SCNNode {
    let n = SCNNode(geometry: SCNCylinder(radius: r, height: h))
    n.geometry?.firstMaterial = mat(color, roughness: 0.35, alpha: alpha)
    return n
}

private func boxNode(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat, color: UIColor,
                     alpha: CGFloat = 1) -> SCNNode {
    let n = SCNNode(geometry: SCNBox(width: x, height: y, length: z, chamferRadius: 0))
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
    let t = SCNText(string: text, extrusionDepth: 0.01)
    t.font = UIFont.boldSystemFont(ofSize: size)
    t.firstMaterial = mat(color, roughness: 0.3)
    t.firstMaterial?.lightingModel = .constant
    let n = SCNNode(geometry: t)
    n.scale = SCNVector3(1, 1, 1)
    n.name = "lbl-" + kind.rawValue
    return n
}

private func arrowNode(from a: SCNVector3, to b: SCNVector3, color: UIColor) -> SCNNode {
    let g = SCNNode()
    g.name = "fx" // 矢量箭头：纯模型时隐藏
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
        return (SCNVector3(5.4, 4.9, 7.2), SCNVector3(0, 0.7, 0))
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.allowsCameraControl = true
        view.autoenablesDefaultLighting = false
        view.backgroundColor = UIColor(red: 0.06, green: 0.11, blue: 0.14, alpha: 1) // 演示空间舞台色 #101c24
        view.scene = SCNScene()
        view.delegate = context.coordinator
        // 灯光：主光 + 环境光 + 青色轮廓光（与演示空间三光源一致）
        let key = SCNLight(); key.type = .directional; key.intensity = 900
        let keyNode = SCNNode(); keyNode.light = key
        keyNode.position = SCNVector3(6, 9, 5); keyNode.look(at: SCNVector3Zero)
        view.scene?.rootNode.addChildNode(keyNode)
        let amb = SCNLight(); amb.type = .ambient; amb.intensity = 350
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
        let defCam = Self.defaultCamera(for: model.data.scene ?? "")
        cam.position = defCam.position
        cam.look(at: defCam.target)
        view.scene?.rootNode.addChildNode(cam)
        view.pointOfView = cam
        context.coordinator.cameraNode = cam
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        guard let scene = view.scene else { return }
        context.coordinator.content?.removeFromParentNode()
        context.coordinator.edgeNodes = []
        let (content, center) = buildContent()
        applyDisplayFlags(content, flags: flags)
        context.coordinator.content = content
        context.coordinator.solidCenter = center
        scene.rootNode.addChildNode(content)
        // 场景切换时恢复该场景的默认机位（只在切入时调一次，不干扰用户手动旋转）；
        // "重置视角"按钮（resetNonce 变化）同样恢复默认机位。
        let sceneKey = model.id + (model.data.scene ?? "")
        if context.coordinator.sceneKey != sceneKey {
            context.coordinator.sceneKey = sceneKey
            let defCam = Self.defaultCamera(for: model.data.scene ?? "")
            context.coordinator.cameraNode?.position = defCam.position
            context.coordinator.cameraNode?.look(at: defCam.target)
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

    private func buildContent() -> (SCNNode, SCNVector3) {
        switch model.data.scene ?? "" {
        case "field3d": return (buildField(), SCNVector3(0, 0.7, 0))
        case "sphere3d": return buildSphere()
        case "reaction3d": return (buildReaction(), SCNVector3(0, 1.5, 0))
        case "mitosis3d": return (buildMitosis(), SCNVector3(0, 0, 0))
        case "groove3d": return (buildGroove(), SCNVector3(0, 0.7, 0))
        default: return (SCNNode(), SCNVector3(0, 0.7, 0))
        }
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
            // 圆台：上下底圆柱 + 侧面用圆锥台（SCNCylinder 支持 topRadius/bottomRadius）
            let body = SCNNode(geometry: SCNCylinder(topRadius: CGFloat(r) * s,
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
        // 气泡：数量随进程增加，高度不超过液面
        let bubbleCount = Int(prog * 12)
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
        return g
    }

    // ---- 有丝分裂：6 条示意染色体（实际 46 条见读数），按时期排布 ----
    private func buildMitosis() -> SCNNode {
        let g = SCNNode()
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

    // MARK: - Coordinator（每帧按相机位置切换棱的虚实）

    class Coordinator: NSObject, SCNSceneRendererDelegate {
        var content: SCNNode?
        var cameraNode: SCNNode?
        var sceneKey = ""
        var lastResetNonce = 0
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

struct True3DReadoutView: View {
    var model: DemoModel
    var params: [String: Double]
    var progress: Double
    /// v9.4 Lane D 显示控制：数值标注关闭时，读数面板只留提示行。
    var flags: True3DDisplayFlags = True3DDisplayFlags()

    private func p(_ k: String, _ def: Double) -> Double { params[k] ?? def }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(readouts, id: \.self) { line in
                Text(line).font(.subheadline.monospacedDigit())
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
            let m = True3D.mitosisReadouts(phase: Int(p("phase", 2)))
            return ["染色体 \(m.chromosomes) 条　染色单体 \(m.chromatids) 条　DNA \(m.dna)",
                    "时期：第 \(Int(p("phase", 2)) + 1) 期 / 共 5 期"]
        default: // reaction3d：参数回显 + 进程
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
