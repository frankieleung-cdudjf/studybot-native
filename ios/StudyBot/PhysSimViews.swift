// StudyBot v9 — 物理仿真：平抛 / 弹性碰撞 / 原电池（可交互）+ 通用物理模型读数与动态画布。

import SwiftUI

struct PhysSimView: View {
    var model: DemoModel
    var params: [String: Double]

    var body: some View {
        let sim = model.data.sim ?? ""
        Group {
            switch sim {
            case "projectile":
                ProjectileView(params: params)
            case "collision":
                CollisionView(params: params)
            case "galvanic":
                GalvanicCellView()
            default:
                PhysGenericView(model: model, params: params)
            }
        }
    }
}

// MARK: - 平抛运动

struct ProjectileView: View {
    // BENCHMARK-3D builtin-projectile 平抛：平台桌沿 + 小球 + 发光轨迹/等时频闪点 +
    // vx/vy/v/g 矢量 + x/y 投影虚线 + 标尺 + 实时读数。参数与安卓统一 v0/h/g（spec 同口径）。
    // 旧版坐标双重扣除导致小球落地悬空、t 读数不走，现废弃。
    var params: [String: Double]
    @State private var playing = false
    @State private var playhead: Double = 0 // 暂停时的时刻（s）
    @State private var startDate: Date? = nil

    var v0: Double { params["v0"] ?? 10 }
    var h: Double { params["h"] ?? 10 }
    var g: Double { params["g"] ?? 10 }
    var flightTime: Double { sqrt(2 * h / max(g, 0.1)) }
    var range: Double { v0 * flightTime }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TimelineView(.animation) { timeline in
                Canvas { ctx, size in
                    let tNow: Double
                    if playing, let sd = startDate {
                        tNow = min(timeline.date.timeIntervalSince(sd), flightTime)
                    } else { tNow = min(playhead, flightTime) }
                    let groundY = size.height - 34
                    let originX: CGFloat = 64
                    let scale = min((size.width - originX - 30) / CGFloat(max(range, 1)),
                                    (size.height - 84) / CGFloat(max(h, 1)))
                    func pt(_ x: Double, _ yUp: Double) -> CGPoint {
                        CGPoint(x: originX + CGFloat(x) * scale, y: groundY - CGFloat(yUp) * scale)
                    }
                    // 地面 + 斜纹
                    var ground = Path()
                    ground.move(to: CGPoint(x: 8, y: groundY))
                    ground.addLine(to: CGPoint(x: size.width - 8, y: groundY))
                    ctx.stroke(ground, with: .color(.secondary), lineWidth: 2)
                    for i in 0..<14 {
                        let gx = 16 + CGFloat(i) * (size.width - 32) / 14
                        var hatch = Path()
                        hatch.move(to: CGPoint(x: gx, y: groundY))
                        hatch.addLine(to: CGPoint(x: gx - 7, y: groundY + 9))
                        ctx.stroke(hatch, with: .color(.secondary.opacity(0.6)), lineWidth: 1)
                    }
                    // 平台（桌体+桌沿）与竖直标尺 h
                    let platTop = pt(0, h)
                    ctx.fill(Path(CGRect(x: 14, y: platTop.y, width: originX - 14, height: 8)),
                             with: .color(.brown))
                    ctx.fill(Path(CGRect(x: 20, y: platTop.y + 8, width: 8, height: groundY - platTop.y - 8)),
                             with: .color(.brown.opacity(0.7)))
                    ctx.draw(Text("平台 h=\(formatNumber(h))m").font(.caption2),
                             at: CGPoint(x: 34, y: platTop.y - 12))
                    var ruler = Path()
                    ruler.move(to: CGPoint(x: originX - 8, y: platTop.y))
                    ruler.addLine(to: CGPoint(x: originX - 8, y: groundY))
                    ctx.stroke(ruler, with: .color(.secondary),
                               style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    // 全轨迹（淡）+ 已走轨迹（发光粗线）
                    func trajPath(upTo tt: Double) -> Path {
                        var path = Path()
                        let steps = max(2, Int(tt / flightTime * 100))
                        for i in 0...steps {
                            let ti = tt * Double(i) / Double(steps)
                            let p = pt(v0 * ti, h - 0.5 * g * ti * ti)
                            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                        }
                        return path
                    }
                    ctx.stroke(trajPath(upTo: flightTime), with: .color(.blue.opacity(0.35)),
                               style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                    ctx.stroke(trajPath(upTo: tNow), with: .color(.orange), lineWidth: 3.5)
                    // 等时频闪点（每 T/8 一个，看水平等距、竖直间距增大）
                    for i in 0...8 {
                        let ti = flightTime * Double(i) / 8
                        let p = pt(v0 * ti, h - 0.5 * g * ti * ti)
                        ctx.fill(Path(ellipseIn: CGRect(x: p.x - 3.5, y: p.y - 3.5, width: 7, height: 7)),
                                 with: .color(.blue.opacity(0.75)))
                    }
                    // 小球（带高光）+ 投影虚线到地面/平台高度线
                    let bx = v0 * tNow, drop = 0.5 * g * tNow * tNow
                    let ball = pt(bx, h - drop)
                    var projV = Path(); projV.move(to: ball); projV.addLine(to: CGPoint(x: ball.x, y: groundY))
                    ctx.stroke(projV, with: .color(.secondary.opacity(0.7)),
                               style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    var projH = Path(); projH.move(to: ball); projH.addLine(to: CGPoint(x: originX, y: ball.y))
                    ctx.stroke(projH, with: .color(.secondary.opacity(0.7)),
                               style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    ctx.fill(Path(ellipseIn: CGRect(x: ball.x - 9, y: ball.y - 9, width: 18, height: 18)),
                             with: .color(.red))
                    ctx.fill(Path(ellipseIn: CGRect(x: ball.x - 5, y: ball.y - 6, width: 6, height: 6)),
                             with: .color(.white.opacity(0.85)))
                    // 矢量：vx 水平恒定 / vy 竖直增大 / v 合速度 / g 向下
                    let vx = v0, vy = g * tNow
                    let vScale: CGFloat = 3.2
                    func arrow(_ from: CGPoint, _ dx: CGFloat, _ dy: CGFloat,
                               _ color: Color, _ label: String) {
                        let to = CGPoint(x: from.x + dx, y: from.y + dy)
                        var p = Path(); p.move(to: from); p.addLine(to: to)
                        ctx.stroke(p, with: .color(color), lineWidth: 2.5)
                        let ang = atan2(dy, dx)
                        for sgn in [CGFloat(2.65), CGFloat(-2.65)] {
                            var head = Path(); head.move(to: to)
                            head.addLine(to: CGPoint(x: to.x + 9 * cos(ang + sgn),
                                                     y: to.y + 9 * sin(ang + sgn)))
                            ctx.stroke(head, with: .color(color), lineWidth: 2.5)
                        }
                        ctx.draw(Text(label).font(.caption.bold()).foregroundStyle(color),
                                 at: CGPoint(x: to.x + 12, y: to.y - 4))
                    }
                    arrow(ball, CGFloat(vx) * vScale, 0, .orange, "vx")
                    if vy > 0.3 { arrow(ball, 0, CGFloat(vy) * vScale, .blue, "vy") }
                    arrow(ball, CGFloat(vx) * vScale, CGFloat(vy) * vScale, .red, "v")
                    arrow(CGPoint(x: ball.x - 22, y: ball.y), 0, 30, .green, "g")
                    // 落点标记 + 射程标注
                    let land = pt(range, 0)
                    ctx.fill(Path(ellipseIn: CGRect(x: land.x - 4, y: groundY - 4, width: 8, height: 8)),
                             with: .color(.green))
                    ctx.draw(Text("落点 R=\(formatNumber(range))m").font(.caption2),
                             at: CGPoint(x: land.x - 18, y: groundY + 20))
                    let speed = sqrt(vx * vx + vy * vy)
                    let angDeg = atan2(vy, vx) * 180 / Double.pi
                    ctx.draw(Text("t=\(String(format: "%.2f", tNow))s  x=\(String(format: "%.1f", bx))m  下落=\(String(format: "%.1f", drop))m")
                        .font(.caption.monospacedDigit()), at: CGPoint(x: size.width / 2, y: 14))
                    ctx.draw(Text("vx=\(String(format: "%.1f", vx))  vy=\(String(format: "%.1f", vy))  |v|=\(String(format: "%.1f", speed))m/s  偏角=\(String(format: "%.0f", angDeg))°")
                        .font(.caption.monospacedDigit()), at: CGPoint(x: size.width / 2, y: 32))
                }
            }
            .frame(height: 250)
            HStack(spacing: 12) {
                Button(playing ? "暂停" : "播放") {
                    if playing {
                        if let sd = startDate {
                            playhead = min(Date().timeIntervalSince(sd), flightTime)
                        }
                        playing = false; startDate = nil
                    } else {
                        if playhead >= flightTime - 0.001 { playhead = 0 }
                        startDate = Date().addingTimeInterval(-playhead)
                        playing = true
                    }
                }
                .frame(minWidth: 80, minHeight: 44)
                .buttonStyle(GlassProminentButtonStyle())
                Button("重置") { playing = false; startDate = nil; playhead = 0 }
                    .frame(minHeight: 44)
                    .buttonStyle(.bordered)
                Spacer()
                Text("T=\(String(format: "%.2f", flightTime))s").font(.subheadline.monospacedDigit())
            }
            Slider(value: $playhead, in: 0...max(flightTime, 0.01)) { editing in
                if editing { playing = false; startDate = nil }
            }
            Text("水平方向匀速（vx=v₀ 不变，等时频闪点水平等距）；竖直方向自由落体（vy=gt，间距越来越大）。轨迹是抛物线。")
                .font(.footnote).foregroundStyle(.secondary)
        }
        .onChange(of: params) { _, _ in playing = false; startDate = nil; playhead = 0 }
    }
}

// MARK: - 弹性碰撞

struct CollisionView: View {
    var params: [String: Double]
    @State private var playing = false

    var m1: Double { params["m1"] ?? 2 }
    var m2: Double { params["m2"] ?? 1 }
    var v1: Double { params["v1"] ?? 5 }
    var v2: Double { params["v2"] ?? 0 }

    var v1p: Double { ((m1 - m2) * v1 + 2 * m2 * v2) / (m1 + m2) }
    var v2p: Double { ((m2 - m1) * v2 + 2 * m1 * v1) / (m1 + m2) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TimelineView(.animation) { timeline in
                Canvas { ctx, size in
                    let cycle: Double = 4
                    let t = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycle)
                    let phase = t / cycle
                    let cx = size.width / 2
                    let trackY = size.height / 2
                    var track = Path()
                    track.move(to: CGPoint(x: 12, y: trackY + 26))
                    track.addLine(to: CGPoint(x: size.width - 12, y: trackY + 26))
                    ctx.stroke(track, with: .color(.secondary), lineWidth: 2)
                    // 碰撞发生在 phase=0.5；之前按原速度靠近，之后按碰后速度分离
                    let r1: CGFloat = 14 + CGFloat(m1) * 2
                    let r2: CGFloat = 14 + CGFloat(m2) * 2
                    let x1: CGFloat
                    let x2: CGFloat
                    if phase < 0.5 {
                        let k = CGFloat(phase / 0.5)
                        x1 = cx - 110 + k * 78 + CGFloat(v1) * k * 4
                        x2 = cx + 110 - k * 78 + CGFloat(v2) * k * 4
                    } else {
                        let k = CGFloat((phase - 0.5) / 0.5)
                        x1 = cx - 32 + CGFloat(v1p) * k * 10
                        x2 = cx + 32 + CGFloat(v2p) * k * 10
                    }
                    let animating = playing
                    let px1 = animating ? x1 : cx - 110
                    let px2 = animating ? x2 : cx + 110
                    ctx.fill(Path(ellipseIn: CGRect(x: px1 - r1, y: trackY - r1, width: r1 * 2, height: r1 * 2)), with: .color(.blue))
                    ctx.fill(Path(ellipseIn: CGRect(x: px2 - r2, y: trackY - r2, width: r2 * 2, height: r2 * 2)), with: .color(.red))
                    ctx.draw(Text("m₁").font(.caption.bold()).foregroundStyle(.white), at: CGPoint(x: px1, y: trackY))
                    ctx.draw(Text("m₂").font(.caption.bold()).foregroundStyle(.white), at: CGPoint(x: px2, y: trackY))
                    ctx.draw(Text(phase < 0.5 ? "碰撞前：v₁=\(formatNumber(v1))，v₂=\(formatNumber(v2))" : "碰撞后：v₁′=\(formatNumber(v1p))，v₂′=\(formatNumber(v2p))").font(.caption),
                             at: CGPoint(x: cx, y: 16))
                }
            }
            .frame(height: 170)
            HStack(spacing: 12) {
                Button(playing ? "暂停" : "播放碰撞") { playing.toggle() }
                    .frame(minHeight: 44)
                    .buttonStyle(GlassProminentButtonStyle())
                Spacer()
            }
            Text("碰后速度：v₁′ = \(formatNumber(v1p)) m/s，v₂′ = \(formatNumber(v2p)) m/s（动量与动能同时守恒）")
                .font(.footnote).foregroundStyle(.secondary)
            Text("m₁=m₂ 时交换速度；m₁≫m₂ 时 m₁ 几乎原速前进，m₂ 以近 2v₁ 弹开。")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }
}

// MARK: - 原电池（锌铜原电池，可点开关）

struct GalvanicCellView: View {
    @State private var closed = true

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TimelineView(.animation) { timeline in
                Canvas { ctx, size in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    let w = size.width
                    // 烧杯
                    let leftBeaker = CGRect(x: 16, y: 96, width: 110, height: 110)
                    let rightBeaker = CGRect(x: w - 126, y: 96, width: 110, height: 110)
                    // 溶液
                    ctx.fill(Path(leftBeaker.insetBy(dx: 3, dy: 30)), with: .color(.blue.opacity(0.15)))
                    ctx.fill(Path(rightBeaker.insetBy(dx: 3, dy: 30)), with: .color(.blue.opacity(0.3)))
                    ctx.stroke(Path(leftBeaker), with: .color(.secondary), lineWidth: 1.5)
                    ctx.stroke(Path(rightBeaker), with: .color(.secondary), lineWidth: 1.5)
                    // 电极
                    let znBar = CGRect(x: leftBeaker.midX - 10, y: 60, width: 20, height: 120)
                    let cuBar = CGRect(x: rightBeaker.midX - 10, y: 60, width: 20, height: 120)
                    ctx.fill(Path(znBar), with: .color(.gray))
                    ctx.fill(Path(cuBar), with: .color(.orange))
                    // 盐桥
                    var bridge = Path()
                    bridge.move(to: CGPoint(x: leftBeaker.maxX - 8, y: 96))
                    bridge.addLine(to: CGPoint(x: leftBeaker.maxX - 8, y: 66))
                    bridge.addLine(to: CGPoint(x: rightBeaker.minX + 8, y: 66))
                    bridge.addLine(to: CGPoint(x: rightBeaker.minX + 8, y: 96))
                    ctx.stroke(bridge, with: .color(.green), lineWidth: 8)
                    // 导线
                    var wire = Path()
                    wire.move(to: CGPoint(x: znBar.midX, y: 60))
                    wire.addLine(to: CGPoint(x: znBar.midX, y: 30))
                    wire.addLine(to: CGPoint(x: w / 2 - 46, y: 30))
                    wire.move(to: CGPoint(x: w / 2 + 46, y: 30))
                    wire.addLine(to: CGPoint(x: cuBar.midX, y: 30))
                    wire.addLine(to: CGPoint(x: cuBar.midX, y: 60))
                    ctx.stroke(wire, with: .color(.primary), lineWidth: 2)
                    // 电流表
                    let meter = CGPoint(x: w / 2 + 46, y: 30)
                    ctx.fill(Path(ellipseIn: CGRect(x: meter.x - 20, y: meter.y - 20, width: 40, height: 40)),
                             with: .color(Color(.systemBackground)))
                    ctx.stroke(Path(ellipseIn: CGRect(x: meter.x - 20, y: meter.y - 20, width: 40, height: 40)),
                               with: .color(.primary), lineWidth: 1.5)
                    let needleAngle: Double = closed ? -0.5 + sin(t * 2.5) * 0.04 : -1.1
                    let needleEnd = CGPoint(x: meter.x + CGFloat(15 * sin(needleAngle)),
                                            y: meter.y - CGFloat(15 * cos(needleAngle)))
                    var needle = Path()
                    needle.move(to: meter)
                    needle.addLine(to: needleEnd)
                    ctx.stroke(needle, with: .color(.red), lineWidth: 2)
                    ctx.draw(Text("A").font(.caption.bold()), at: CGPoint(x: meter.x, y: meter.y + 12))
                    // 开关（断开时留缺口）
                    if !closed {
                        ctx.fill(Path(CGRect(x: w / 2 - 46, y: 22, width: 92, height: 16)), with: .color(Color(.systemBackground)))
                        var gap = Path()
                        gap.move(to: CGPoint(x: w / 2 - 46, y: 30))
                        gap.addLine(to: CGPoint(x: w / 2 - 14, y: 18))
                        ctx.stroke(gap, with: .color(.primary), lineWidth: 2)
                        ctx.draw(Text("开关断开").font(.caption).foregroundStyle(.red),
                                 at: CGPoint(x: w / 2, y: 52))
                    }
                    // 电子流动（闭合时沿导线 Zn → Cu）
                    if closed {
                        let pts: [CGPoint] = [
                            CGPoint(x: znBar.midX, y: 58), CGPoint(x: znBar.midX, y: 30),
                            CGPoint(x: w / 2 - 46, y: 30), CGPoint(x: w / 2 + 46, y: 30),
                            CGPoint(x: cuBar.midX, y: 30), CGPoint(x: cuBar.midX, y: 58)
                        ]
                        var total: CGFloat = 0
                        var segLens: [CGFloat] = []
                        for i in 0..<(pts.count - 1) {
                            let len = hypot(pts[i + 1].x - pts[i].x, pts[i + 1].y - pts[i].y)
                            segLens.append(len); total += len
                        }
                        for k in 0..<6 {
                            let s = (t * 60 + Double(k) * 40).truncatingRemainder(dividingBy: Double(total))
                            var remaining = CGFloat(s)
                            var pos = pts[0]
                            for i in 0..<(pts.count - 1) {
                                if remaining <= segLens[i] {
                                    let f = remaining / segLens[i]
                                    pos = CGPoint(x: pts[i].x + (pts[i + 1].x - pts[i].x) * f,
                                                  y: pts[i].y + (pts[i + 1].y - pts[i].y) * f)
                                    break
                                }
                                remaining -= segLens[i]
                                pos = pts[i + 1]
                            }
                            ctx.fill(Path(ellipseIn: CGRect(x: pos.x - 4, y: pos.y - 4, width: 8, height: 8)),
                                     with: .color(.blue))
                            ctx.draw(Text("e⁻").font(.caption2), at: CGPoint(x: pos.x, y: pos.y - 10))
                        }
                        // 离子移动：Zn²⁺ 进入溶液（上浮），Cu²⁺ 移向铜片（下沉）
                        for k in 0..<4 {
                            let yy = 150 + CGFloat(sin(t * 1.5 + Double(k) * 1.3)) * 6
                            ctx.draw(Text("Zn²⁺").font(.caption2).foregroundStyle(.blue),
                                     at: CGPoint(x: leftBeaker.midX - 24 + CGFloat(k % 2) * 40, y: yy + CGFloat(k) * 8))
                            let cy = 150 + CGFloat(sin(t * 1.5 + Double(k) * 1.1 + 2)) * 6
                            ctx.draw(Text("Cu²⁺").font(.caption2).foregroundStyle(.orange),
                                     at: CGPoint(x: rightBeaker.midX - 20 + CGFloat(k % 2) * 36, y: cy + CGFloat(k) * 8))
                        }
                    }
                    // 标注
                    ctx.draw(Text("Zn（−）负极").font(.caption.bold()), at: CGPoint(x: leftBeaker.midX, y: 222))
                    ctx.draw(Text("Cu（+）正极").font(.caption.bold()), at: CGPoint(x: rightBeaker.midX, y: 222))
                    ctx.draw(Text("ZnSO₄").font(.caption), at: CGPoint(x: leftBeaker.midX, y: 132))
                    ctx.draw(Text("CuSO₄").font(.caption), at: CGPoint(x: rightBeaker.midX, y: 132))
                    ctx.draw(Text("盐桥").font(.caption), at: CGPoint(x: w / 2, y: 58))
                }
            }
            .frame(height: 240)
            HStack(spacing: 12) {
                Button(closed ? "断开开关" : "闭合开关") {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { closed.toggle() }
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .buttonStyle(GlassProminentButtonStyle())
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("实时读数：电动势 E ≈ 1.10 V · 电流 I = \(closed ? "0.55 A（指针偏转）" : "0 A（指针回零）")")
                    .font(.subheadline)
                Text("① 锌片失电子：Zn − 2e⁻ = Zn²⁺（负极，电子流出）")
                Text("② 电子经导线流向铜片，电流表指针偏转")
                Text("③ 铜片得电子：Cu²⁺ + 2e⁻ = Cu（正极，铜析出）")
                Text("④ 盐桥中离子定向移动，保持溶液电中性")
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
    }
}

// MARK: - 通用物理模型：按 sim 计算读数 + 动态画布

struct PhysGenericView: View {
    var model: DemoModel
    var params: [String: Double]

    var readouts: [(String, String)] {
        let sim = model.data.sim ?? ""
        func p(_ k: String) -> Double { params[k] ?? 0 }
        switch sim {
        case "newton2": return [("加速度 a = F/m", "\(formatNumber(p("F") / max(p("m"), 0.01))) m/s²")]
        case "centripetal": return [("向心加速度 a = v²/r", "\(formatNumber(p("v") * p("v") / max(p("r"), 0.01))) m/s²")]
        case "kepler": return [("轨道半长轴 a", "\(formatNumber(p("a")))"), ("偏心率 e", "\(formatNumber(p("e")))"), ("T² ∝ a³（开普勒第三定律）", "")]
        case "satellite": return [("环绕速度 v = √(GM/(R+h))", "h = \(formatNumber(p("h"))) km 时 v ≈ \(formatNumber(7.9 * sqrt(6400 / (6400 + max(p("h"), 1))))) km/s")]
        case "efield": return [("场强 E = kQ/r²", "\(formatNumber(9e9 * p("Q") / max(p("r") * p("r"), 0.01))) N/C")]
        case "capacitor": return [("电容 C ∝ S/d", "S = \(formatNumber(p("S")))，d = \(formatNumber(p("d")))")]
        case "current": return [("电流 I = q/t", "\(formatNumber(p("q") / max(p("t"), 0.01))) A")]
        case "ohm": return [("电流 I = U/R", "\(formatNumber(p("U") / max(p("R"), 0.01))) A")]
        case "power": return [("电功率 P = UI", "\(formatNumber(p("U") * p("I"))) W")]
        case "bfield": return [("磁感应强度 B = μ₀I/(2πr)", "\(formatNumber(2e-7 * p("I") / max(p("r"), 0.01))) T")]
        case "lorentz": return [("洛伦兹力 F = qvB（q=1C）", "\(formatNumber(p("v") * p("B"))) N")]
        case "em-induction": return [("感应电动势 E = n·ΔΦ/Δt", "\(formatNumber(p("n") * p("dBdt"))) V")]
        case "lens", "lens-concave":
            let f = p("f"), u = p("u")
            let v = (u - f) != 0 ? f * u / (u - f) : 0
            return [("像距 v = fu/(u−f)", "\(formatNumber(v)) cm"), ("放大率 |v/u|", "\(formatNumber(abs(v / max(u, 0.01))))")]
        case "reflection": return [("反射角 = 入射角", "\(formatNumber(p("theta")))°")]
        case "refraction":
            let t1 = p("theta") * Double.pi / 180
            let t2 = asin(min(max(sin(t1) / max(p("n"), 0.01), -1), 1)) * 180 / Double.pi
            return [("折射角 θ₂ = arcsin(sinθ₁/n)", "\(formatNumber(t2))°")]
        case "total-reflection":
            let c = asin(min(1 / max(p("n"), 1.0), 1)) * 180 / Double.pi
            return [("全反射临界角 C = arcsin(1/n)", "\(formatNumber(c))°"), ("入射角", "\(formatNumber(p("theta")))°")]
        case "photoelectric":
            let ek = 4.136e-15 * p("nu") * 1e15 - p("W0")
            return [("光电子最大初动能 Eₖ = hν − W₀", "\(formatNumber(max(ek, 0))) eV")]
        case "pv": return [("压强 p = C/V", "\(formatNumber(p("C") / max(p("V"), 0.01)))"), ("pV = C（等温）", "")]
        case "adiabatic": return [("内能变化 ΔU = W（绝热 Q=0）", "\(formatNumber(p("W"))) J")]
        case "carnot": return [("卡诺效率 η = 1 − T₂/T₁", "\(formatNumber(max(0, 1 - p("T2") / max(p("T1"), 1)) * 100))%")]
        case "sound": return [("波长 λ = v/f（v=340m/s）", "\(formatNumber(340 / max(p("f"), 1))) m")]
        case "standing-wave": return [("波长 λ = 2L/n", "\(formatNumber(2 * p("L") / max(p("n"), 1))) m")]
        case "buoyancy": return [("浮力 F = ρgV", "\(formatNumber(p("rho") * 9.8 * p("V"))) N")]
        case "pressure": return [("压强 p = F/S", "\(formatNumber(p("F") / max(p("S"), 0.01))) Pa")]
        // v9.2 新增仿真读数
        case "freefall":
            let h = p("h")
            return [("落地时间 t = √(2h/g)", "\(formatNumber(sqrt(2 * h / 9.8))) s"), ("落地速度 v = √(2gh)", "\(formatNumber(sqrt(2 * 9.8 * h))) m/s")]
        case "uniformly-acc":
            return [("2 s 后速度 v = v₀+at", "\(formatNumber(p("v0") + p("a") * 2)) m/s"), ("2 s 内位移 x = v₀t+½at²", "\(formatNumber(p("v0") * 2 + 0.5 * p("a") * 4)) m")]
        case "friction": return [("滑动摩擦力 f = μN", "\(formatNumber(p("mu") * p("N"))) N")]
        case "hooke": return [("弹簧弹力 F = kx", "\(formatNumber(p("k") * p("x"))) N")]
        case "mech-energy": return [("落地速度 v = √(2gh)", "\(formatNumber(sqrt(2 * 9.8 * p("h")))) m/s"), ("机械能 E = mgh", "\(formatNumber(p("m") * 9.8 * p("h"))) J")]
        case "momentum-theorem": return [("冲量 I = Ft", "\(formatNumber(p("F") * p("t"))) N·s"), ("动量变化 Δp = Ft", "\(formatNumber(p("F") * p("t"))) kg·m/s")]
        case "harmonic": return [("周期 T = 2π/ω", "\(formatNumber(2 * Double.pi / max(p("w"), 0.01))) s"), ("振幅 A", "\(formatNumber(p("A"))) m")]
        case "interference": return [("条纹间距 Δx = Lλ/d（L=1 m）", "\(formatNumber(p("lam") / p("d") / 1000)) mm")]
        case "doppler": return [("接收频率 f′ = f·v/(v−vₛ)（v=340 m/s）", "\(formatNumber(p("f") * 340 / max(340 - p("vs"), 1))) Hz")]
        case "ideal-gas": return [("pV = nRT", "\(formatNumber(p("n") * 8.31 * p("T"))) J")]
        case "thermo1": return [("内能变化 ΔU = Q+W", "\(formatNumber(p("Q") + p("W"))) J")]
        case "series": return [("总电阻 R = R₁+R₂", "\(formatNumber(p("R1") + p("R2"))) Ω")]
        case "parallel": return [("总电阻 R = R₁R₂/(R₁+R₂)", "\(formatNumber(p("R1") * p("R2") / max(p("R1") + p("R2"), 0.01))) Ω")]
        case "transformer": return [("副边电压 U₂ = 220·n₂/n₁", "\(formatNumber(220 * p("n2") / max(p("n1"), 1))) V")]
        case "ac": return [("周期 T = 1/f", "\(formatNumber(1 / max(p("f"), 0.01))) s"), ("有效值 U = Uₘ/√2", "\(formatNumber(p("Um") / sqrt(2))) V")]
        case "decay": return [("剩余比例 N/N₀ = (1/2)^(t/T)", "\(formatNumber(pow(0.5, p("t") / max(p("T"), 0.01)) * 100))%")]
        default: return params.map { ("\($0.key)", formatNumber($0.value)) }.sorted { $0.0 < $1.0 }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TimelineView(.animation) { timeline in
                Canvas { ctx, size in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    let sim = model.data.sim ?? ""
                    // v9.2：按 sim 分发专属场景，不再所有模型共用一条正弦波
                    switch sim {
                    case "freefall", "mech-energy":
                        // 自由落体：小球从高度 h 处下落，落地时间由读数给出
                        let h = params["h"] ?? 20
                        let groundY = size.height - 20
                        var ground = Path()
                        ground.move(to: CGPoint(x: 8, y: groundY)); ground.addLine(to: CGPoint(x: size.width - 8, y: groundY))
                        ctx.stroke(ground, with: .color(.secondary), lineWidth: 2)
                        let fallT = sqrt(2 * h / 9.8)
                        let tt = t.truncatingRemainder(dividingBy: max(fallT, 0.1))
                        let fallen = 0.5 * 9.8 * tt * tt
                        let scaleY = (size.height - 50) / CGFloat(max(h, 1))
                        let by = 24 + CGFloat(min(fallen, h)) * scaleY
                        ctx.fill(Path(ellipseIn: CGRect(x: size.width / 2 - 8, y: by - 8, width: 16, height: 16)), with: .color(.red))
                        var trail = Path()
                        trail.move(to: CGPoint(x: size.width / 2, y: 24)); trail.addLine(to: CGPoint(x: size.width / 2, y: by))
                        ctx.stroke(trail, with: .color(.blue), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                        ctx.draw(Text("h = \(formatNumber(h)) m · t = \(formatNumber(tt)) s / 落地 \(formatNumber(fallT)) s").font(.caption),
                                 at: CGPoint(x: size.width / 2, y: 14))
                    case "uniformly-acc", "friction":
                        // 小车在轨道上加速 / 受摩擦减速示意
                        let a = params["a"] ?? params["mu"] ?? 2
                        let x = 30 + CGFloat((t * 12 * max(a, 0.2)).truncatingRemainder(dividingBy: Double(size.width - 100)))
                        let ty = size.height / 2
                        var track = Path()
                        track.move(to: CGPoint(x: 12, y: ty + 22)); track.addLine(to: CGPoint(x: size.width - 12, y: ty + 22))
                        ctx.stroke(track, with: .color(.secondary), lineWidth: 2)
                        ctx.fill(Path(CGRect(x: x, y: ty - 18, width: 52, height: 18)), with: .color(.blue))
                        drawArrow(&ctx, from: CGPoint(x: x + 52, y: ty - 9), to: CGPoint(x: x + 52 + CGFloat(14 + a * 8), y: ty - 9), color: .red)
                        ctx.draw(Text(sim == "friction" ? "摩擦力与运动方向相反" : "匀加速：v 随时间均匀增大").font(.caption),
                                 at: CGPoint(x: size.width / 2, y: 14))
                    case "hooke", "harmonic":
                        // 弹簧振子：弹簧伸缩 + 振子往复运动
                        let amp = CGFloat((params["A"] ?? params["x"] ?? 0.2) * 40)
                        let off = sin(t * 2) * amp
                        let cx = size.width / 2 + off
                        var spring = Path()
                        spring.move(to: CGPoint(x: 16, y: size.height / 2))
                        for i in 0...8 {
                            let sx = 16 + CGFloat(i) * (cx - 16 - 20) / 8
                            let sy = size.height / 2 + (i % 2 == 0 ? -12 : 12)
                            spring.addLine(to: CGPoint(x: sx, y: sy))
                        }
                        spring.addLine(to: CGPoint(x: cx - 20, y: size.height / 2))
                        ctx.stroke(spring, with: .color(.secondary), lineWidth: 2)
                        ctx.fill(Path(CGRect(x: cx - 20, y: size.height / 2 - 18, width: 40, height: 36)), with: .color(.blue))
                        ctx.draw(Text("弹簧振子：F = −kx，x 随时间正弦变化").font(.caption), at: CGPoint(x: size.width / 2, y: 14))
                    case "series", "parallel", "transformer", "ac":
                        // 电路：电源 + 电阻 + 电流点流动
                        let x0: CGFloat = 30, x1 = size.width - 30, y0: CGFloat = 40, y1 = size.height - 40
                        var rect = Path()
                        rect.move(to: CGPoint(x: x0, y: y0)); rect.addLine(to: CGPoint(x: x1, y: y0))
                        rect.addLine(to: CGPoint(x: x1, y: y1)); rect.addLine(to: CGPoint(x: x0, y: y1)); rect.closeSubpath()
                        ctx.stroke(rect, with: .color(.primary), lineWidth: 2)
                        ctx.fill(Path(CGRect(x: (x0 + x1) / 2 - 22, y: y0 - 6, width: 44, height: 12)), with: .color(.orange))
                        ctx.draw(Text("R").font(.caption.bold()), at: CGPoint(x: (x0 + x1) / 2, y: y0 + 20))
                        for k in 0..<5 {
                            let s = (t * 50 + Double(k) * 50).truncatingRemainder(dividingBy: 300)
                            ctx.fill(Path(ellipseIn: CGRect(x: x0 + CGFloat(s) * (x1 - x0) / 300 - 3, y: y0 - 3, width: 6, height: 6)), with: .color(.blue))
                        }
                        ctx.draw(Text(LatexRenderer.renderMixed(sim == "series" ? "串联：电流处处相等" : sim == "parallel" ? "并联：各支路电压相等" : sim == "transformer" ? "变压器：U₁/U₂=n₁/n₂" : "交流电：u=Uₘ·sin(ωt)")).font(.caption),
                                 at: CGPoint(x: size.width / 2, y: 14))
                    case "pv", "adiabatic", "carnot", "ideal-gas", "thermo1":
                        // 气缸活塞：活塞随参数移动，气体分子运动
                        let px0 = size.width / 2 - 60
                        let py = 40 + CGFloat((params["V"] ?? params["n"] ?? 1) * 8)
                        ctx.stroke(Path(CGRect(x: px0, y: 34, width: 120, height: 96)), with: .color(.secondary), lineWidth: 2)
                        ctx.fill(Path(CGRect(x: px0, y: py, width: 120, height: 8)), with: .color(.gray))
                        for k in 0..<5 {
                            let mx = px0 + 14 + CGFloat((k * 19) % 92) + CGFloat(sin(t * 2 + Double(k))) * 3
                            let my = py + 16 + CGFloat((k * 11) % 50)
                            ctx.fill(Path(ellipseIn: CGRect(x: mx - 4, y: my - 4, width: 8, height: 8)), with: .color(.blue))
                        }
                        ctx.draw(Text("气缸 · 活塞").font(.caption), at: CGPoint(x: size.width / 2, y: 14))
                    case "decay":
                        // 衰变：剩余核数柱形随时间指数衰减
                        for i in 0..<6 {
                            let frac = pow(0.5, Double(i))
                            let hgt = CGFloat(frac) * 90
                            let x = size.width / 2 - 90 + CGFloat(i) * 32
                            ctx.fill(Path(CGRect(x: x, y: size.height - 30 - hgt, width: 22, height: hgt)), with: .color(.blue))
                            ctx.draw(Text("\(i)T").font(.caption2), at: CGPoint(x: x + 11, y: size.height - 18))
                        }
                        ctx.draw(Text("每过一个半衰期，剩余核数减半").font(.caption), at: CGPoint(x: size.width / 2, y: 14))
                    default:
                        let freq = max(abs(params.values.first ?? 1), 0.2)
                        var path = Path()
                        for i in 0...120 {
                            let x = Double(i) / 120 * Double(size.width)
                            let y = size.height / 2 + sin(x / size.width * Double.pi * 2 * freq + t * 2) * 34
                            if i == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
                        }
                        ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                        // 运动质点
                        let px = (t * 30 * freq).truncatingRemainder(dividingBy: Double(size.width))
                        let py = size.height / 2 + sin(px / size.width * Double.pi * 2 * freq + t * 2) * 34
                        ctx.fill(Path(ellipseIn: CGRect(x: px - 7, y: py - 7, width: 14, height: 14)), with: .color(.red))
                        ctx.draw(Text("动态画布：波形与质点随参数实时变化").font(.caption),
                                 at: CGPoint(x: size.width / 2, y: size.height - 10))
                    }
                }
            }
            .frame(height: 150)
ForEach(readouts.indices, id: \.self) { rIdx in
let item = readouts[rIdx]
HStack {
RichMathText(item.0, fontSize: 15)
Spacer()
RichMathText(item.1, fontSize: 15)
}
}
        }
    }
}
