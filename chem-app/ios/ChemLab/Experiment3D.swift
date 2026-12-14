import SwiftUI

// MARK: - 全部实验 3D 装置引擎
// 111 条实验逐条配置（Experiment3DCatalog）+ 按 chem-data.json 的 apparatus 逐件建模：
// 每件仪器/药品都生成真实三维形体（车削回转体/盒体/管路/电极…），自由视角旋转缩放，
// 步骤动画高亮当前仪器，现象粒子（气泡/沉淀/晶体/火花/光束/电子离子流…）随进度演化。

struct ExperimentSceneConfig {
    var template: String; var phenomenon: String
    var colorStart: UInt32; var colorEnd: UInt32
    var particleLabel: String
    var paramName: String; var paramUnit: String
    var paramMin: Double; var paramMax: Double; var paramDefault: Double
}

enum ApparatusKind: String {
    case beaker, testTube, conical, roundFlask, distillFlask, volumetric, burette
    case funnel, sepFunnel, gasJar, bottle, condenser, lamp, stand, balance
    case crucible, dish, thermometer, meter, dropper, cell, electrode, power
    case tube, waterBath, mortar, card, modelBalls, tool, solidPile, wire
}

func apparatusKind(_ name: String) -> ApparatusKind {
    let n = name
    if n.contains("滴定管") { return .burette }
    if n.contains("容量瓶") { return .volumetric }
    if n.contains("蒸馏烧瓶") || n.contains("蒸馏装置") { return .distillFlask }
    if n.contains("圆底烧瓶") || n.contains("烧瓶") { return .roundFlask }
    if n.contains("锥形瓶") { return .conical }
    if n.contains("冷凝管") { return .condenser }
    if n.contains("分液漏斗") { return .sepFunnel }
    if n.contains("漏斗") { return .funnel }
    if n.contains("集气瓶") { return .gasJar }
    if n.contains("试管") || n.contains("U形管") || n.contains("燃烧管") || n.contains("吸收管") || n.contains("量气管") { return .testTube }
    if n.contains("烧杯") || n.contains("水槽") || n.contains("层析缸") { return .beaker }
    if n.contains("酒精灯") || n.contains("喷灯") || n.contains("光源") || n.contains("激光") { return .lamp }
    if n.contains("铁架台") { return .stand }
    if n.contains("天平") || n.contains("秒表") || n.contains("计算器") { return .balance }
    if n.contains("坩埚") { return .crucible }
    if n.contains("蒸发皿") { return .dish }
    if n.contains("温度计") || n.contains("密度计") { return .thermometer }
    if n.contains("pH计") || n.contains("电流表") || n.contains("电压表") || n.contains("量热计") || n.contains("电解器") || n.contains("演示器") || n.contains("蓄电池") || n.contains("发生器") { return .meter }
    if n.contains("滴管") || n.contains("移液管") || n.contains("量筒") || n.contains("毛细管") || n.contains("注射器") { return .dropper }
    if n.contains("电解槽") || n.contains("平衡球") || n.contains("平衡体系") { return .cell }
    if n.contains("电极") || n.contains("锌片") || n.contains("铜片") || n.contains("铁片") || n.contains("铜板") || n.contains("粗铜") || n.contains("铂丝") || n.contains("铁丝") || n.contains("铜丝") || n.contains("镁条") || n.contains("铁钉") { return .electrode }
    if n.contains("电源") || n.contains("充电器") || n.contains("风扇") { return .power }
    if n.contains("导管") || n.contains("导线") { return .tube }
    if n.contains("水浴") || n.contains("热水") || n.contains("冰水") { return .waterBath }
    if n.contains("研钵") { return .mortar }
    if n.contains("资料") || n.contains("图表") || n.contains("流程图") || n.contains("数据") || n.contains("卡片") || n.contains("纸笔") || n.contains("谱图") || n.contains("比色卡") || n.contains("试纸") || n.contains("滤纸") || n.contains("纱布") || n.contains("棉花") { return .card }
    if n.contains("模型") || n.contains("球棍") || n.contains("气球") || n.contains("晶胞") { return .modelBalls }
    if n.contains("镊子") || n.contains("小刀") || n.contains("玻璃棒") || n.contains("搅拌棒") || n.contains("坩埚钳") || n.contains("砂纸") || n.contains("铅笔") || n.contains("木条") || n.contains("泥三角") || n.contains("沸石") || n.contains("碎瓷片") || n.contains("干燥剂") || n.contains("布条") || n.contains("钴玻璃") { return .tool }
    if n.contains("粉") || n.contains("固体") || n.contains("晶体") || n.contains("颗粒") || n.contains("锌粒") || n.contains("大理石") || n.contains("电石") || n.contains("海带") || n.contains("沙") || n.contains("样品") || n.contains("铝片") || n.contains("铜片") { return .solidPile }
    return .bottle
}

struct SceneComponent: Identifiable {
    var id: Int; var name: String; var kind: ApparatusKind; var pos: Vec3; var scale: Double
    var isMain: Bool
}

func buildSceneComponents(_ item: Experiment) -> [SceneComponent] {
    let names = item.apparatus.isEmpty ? ["烧杯", "试管", "酒精灯"] : item.apparatus
    let kinds = names.map(apparatusKind)
    let vesselKinds: [ApparatusKind] = [.beaker, .conical, .roundFlask, .distillFlask, .cell, .testTube, .gasJar, .volumetric]
    let mainIdx = kinds.firstIndex(where: { vesselKinds.contains($0) }) ?? 0
    var comps: [SceneComponent] = []
    var slot = 0
    let others = max(names.count - 1, 1)
    for (i, name) in names.enumerated() {
        if i == mainIdx {
            comps.append(SceneComponent(id: i, name: name, kind: kinds[i],
                                        pos: Vec3(x: -0.55, y: -1.45, z: 0.15), scale: 1.25, isMain: true))
        } else {
            // 其余仪器沿实验台弧线排布（后排略高、错开深度，避免遮挡主反应器）
            let t = others <= 1 ? 0.5 : Double(slot) / Double(others - 1)
            let x = -3.1 + t * 6.4
            let back = slot % 2 == 0
            let z = back ? -1.15 : 0.95
            let y = -1.45 + (back ? 0.12 : 0)
            // 主反应器附近留空
            let adjX = abs(x + 0.55) < 1.15 ? x + (x < -0.55 ? -1.15 : 1.15) : x
            comps.append(SceneComponent(id: i, name: name, kind: kinds[i],
                                        pos: Vec3(x: adjX, y: y, z: z), scale: 0.82, isMain: false))
            slot += 1
        }
    }
    return comps
}

// MARK: 三维面片构建器

struct Face3 { var pts: [Vec3]; var hex: UInt32; var alpha: Double; var strokeAlpha: Double = 0.25 }

struct SceneBuilder {
    var faces: [Face3] = []
    mutating func lathe(center: Vec3, profile: [(Double, Double)], hex: UInt32, alpha: Double, seg: Int = 22) {
        for s in 0..<seg {
            let a0 = Double(s) / Double(seg) * 2 * .pi
            let a1 = Double(s + 1) / Double(seg) * 2 * .pi
            for i in 0..<(profile.count - 1) {
                let (r0, y0) = profile[i]; let (r1, y1) = profile[i + 1]
                let pts = [
                    Vec3(x: center.x + r0 * cos(a0), y: center.y + y0, z: center.z + r0 * sin(a0)),
                    Vec3(x: center.x + r1 * cos(a0), y: center.y + y1, z: center.z + r1 * sin(a0)),
                    Vec3(x: center.x + r1 * cos(a1), y: center.y + y1, z: center.z + r1 * sin(a1)),
                    Vec3(x: center.x + r0 * cos(a1), y: center.y + y0, z: center.z + r0 * sin(a1)),
                ]
                faces.append(Face3(pts: pts, hex: hex, alpha: alpha))
            }
        }
    }
    mutating func box(center: Vec3, size: Vec3, hex: UInt32, alpha: Double) {
        let dx = size.x / 2, dy = size.y / 2, dz = size.z / 2
        let c = [Vec3(x:-dx,y:-dy,z:-dz),Vec3(x:dx,y:-dy,z:-dz),Vec3(x:dx,y:dy,z:-dz),Vec3(x:-dx,y:dy,z:-dz),
                 Vec3(x:-dx,y:-dy,z:dz),Vec3(x:dx,y:-dy,z:dz),Vec3(x:dx,y:dy,z:dz),Vec3(x:-dx,y:dy,z:dz)]
            .map { $0 + center }
        for idx in [[0,1,2,3],[5,4,7,6],[4,0,3,7],[1,5,6,2],[3,2,6,7],[4,5,1,0]] {
            faces.append(Face3(pts: idx.map { c[$0] }, hex: hex, alpha: alpha))
        }
    }
    mutating func cylinderBetween(_ a: Vec3, _ b: Vec3, r: Double, hex: UInt32, alpha: Double, seg: Int = 14) {
        let axis = (b - a).normalized
        let ref = abs(axis.y) > 0.9 ? Vec3(x: 1, y: 0, z: 0) : Vec3(x: 0, y: 1, z: 0)
        let u = axis.cross(ref).normalized
        let v = axis.cross(u).normalized
        for s in 0..<seg {
            let a0 = Double(s) / Double(seg) * 2 * .pi
            let a1 = Double(s + 1) / Double(seg) * 2 * .pi
            func pt(_ base: Vec3, _ ang: Double) -> Vec3 {
                base + u * (r * cos(ang)) + v * (r * sin(ang))
            }
            faces.append(Face3(pts: [pt(a, a0), pt(b, a0), pt(b, a1), pt(a, a1)], hex: hex, alpha: alpha))
        }
    }
    mutating func sphere(center: Vec3, r: Double, hex: UInt32, alpha: Double) {
        var profile: [(Double, Double)] = []
        for i in 0...10 {
            let t = Double(i) / 10 * .pi
            profile.append((max(r * sin(t), 0.001), -r * cos(t)))
        }
        lathe(center: center, profile: profile, hex: hex, alpha: alpha, seg: 20)
    }
    mutating func tubePath(_ points: [Vec3], r: Double, hex: UInt32, alpha: Double) {
        for i in 0..<(points.count - 1) {
            cylinderBetween(points[i], points[i + 1], r: r, hex: hex, alpha: alpha, seg: 12)
            sphere(center: points[i + 1], r: r, hex: hex, alpha: alpha)
        }
    }
}

let glassHex: UInt32 = 0xBFEFFF
let metalHex: UInt32 = 0x9FB3C8
let darkHex: UInt32 = 0x1E3A44

extension SceneBuilder {
    /// 单件仪器建模（细节：刻度环、磨口、瓶塞、夹持、弯月面、标签带、电极板、导线…)
    mutating func apparatus(_ comp: SceneComponent, liquidHex: UInt32, fill: Double, time: Double, heating: Bool) {
        let p = comp.pos; let s = comp.scale
        func prof(_ pts: [(Double, Double)]) -> [(Double, Double)] { pts.map { ($0.0 * s, $0.1 * s) } }
        func liquid(radius: Double, baseY: Double, height: Double) {
            let h = max(height * fill, 0.02)
            lathe(center: Vec3(x: p.x, y: p.y + baseY * s, z: p.z),
                  profile: prof([(0.01, 0), (radius, 0), (radius, h / s), (0.01, h / s)]),
                  hex: liquidHex, alpha: 0.82)
            // 弯月面高光环
            lathe(center: Vec3(x: p.x, y: p.y + (baseY + h / s) * s, z: p.z),
                  profile: prof([(radius * 0.92, 0), (radius, 0.035)]), hex: 0xFFFFFF, alpha: 0.5)
        }
        func graduations(radius: Double, y0: Double, y1: Double, count: Int) {
            for i in 0...count {
                let y = y0 + (y1 - y0) * Double(i) / Double(count)
                lathe(center: Vec3(x: p.x, y: p.y + y * s, z: p.z),
                      profile: prof([(radius, 0), (radius * 1.02, 0.018)]), hex: 0xFFFFFF, alpha: 0.55, seg: 22)
            }
        }
        switch comp.kind {
        case .beaker, .gasJar:
            lathe(center: p, profile: prof([(0.01,0),(0.62,0),(0.66,0.06),(0.66,1.25),(0.70,1.32)]), hex: glassHex, alpha: 0.30)
            liquid(radius: 0.60, baseY: 0.05, height: 0.95 * s)
            graduations(radius: 0.665, y0: 0.3, y1: 1.15, count: 5)
            if comp.kind == .gasJar { // 毛玻璃盖片
                box(center: Vec3(x: p.x, y: p.y + 1.38 * s, z: p.z), size: Vec3(x: 1.5*s, y: 0.06*s, z: 1.5*s), hex: 0xE2E8F0, alpha: 0.75)
            }
        case .testTube:
            lathe(center: p, profile: prof([(0.01,0.02),(0.22,0.05),(0.30,0.22),(0.30,1.55),(0.34,1.62)]), hex: glassHex, alpha: 0.30)
            liquid(radius: 0.26, baseY: 0.10, height: 0.85 * s)
        case .conical:
            lathe(center: p, profile: prof([(0.01,0),(0.68,0),(0.70,0.08),(0.30,1.05),(0.30,1.45),(0.34,1.52)]), hex: glassHex, alpha: 0.30)
            liquid(radius: 0.58, baseY: 0.05, height: 0.55 * s)
            graduations(radius: 0.55, y0: 0.25, y1: 0.75, count: 3)
        case .roundFlask, .distillFlask:
            sphere(center: Vec3(x: p.x, y: p.y + 0.68 * s, z: p.z), r: 0.68 * s, hex: glassHex, alpha: 0.28)
            lathe(center: Vec3(x: p.x, y: p.y + 1.15 * s, z: p.z),
                  profile: prof([(0.24,0),(0.24,0.75),(0.28,0.82)]), hex: glassHex, alpha: 0.32)
            liquid(radius: 0.52, baseY: 0.12, height: 0.55 * s)
            // 磨口塞
            lathe(center: Vec3(x: p.x, y: p.y + 1.88 * s, z: p.z),
                  profile: prof([(0.20,0),(0.26,0.16),(0.30,0.22)]), hex: 0xF59E0B, alpha: 0.9)
            if comp.kind == .distillFlask { // 蒸馏支管
                tubePath([Vec3(x: p.x + 0.22*s, y: p.y + 1.55*s, z: p.z),
                          Vec3(x: p.x + 0.85*s, y: p.y + 1.25*s, z: p.z),
                          Vec3(x: p.x + 1.15*s, y: p.y + 0.85*s, z: p.z)], r: 0.11 * s, hex: glassHex, alpha: 0.4)
            }
        case .volumetric:
            sphere(center: Vec3(x: p.x, y: p.y + 0.55 * s, z: p.z), r: 0.60 * s, hex: glassHex, alpha: 0.28)
            lathe(center: Vec3(x: p.x, y: p.y + 0.95 * s, z: p.z),
                  profile: prof([(0.17,0),(0.17,1.25),(0.21,1.32)]), hex: glassHex, alpha: 0.32)
            liquid(radius: 0.48, baseY: 0.08, height: 0.75 * s)
            graduations(radius: 0.175, y0: 1.95, y1: 1.95, count: 0) // 刻度线（定容标线）
            lathe(center: Vec3(x: p.x, y: p.y + 2.28 * s, z: p.z),
                  profile: prof([(0.14,0),(0.20,0.14)]), hex: 0x14B8A6, alpha: 0.95)
        case .burette:
            lathe(center: p, profile: prof([(0.02,0),(0.05,0.28),(0.13,0.42),(0.13,2.35),(0.16,2.42)]), hex: glassHex, alpha: 0.34)
            liquid(radius: 0.10, baseY: 0.45, height: 1.55 * s)
            graduations(radius: 0.135, y0: 0.6, y1: 2.25, count: 9)
            box(center: Vec3(x: p.x + 0.20*s, y: p.y + 0.38*s, z: p.z),
                size: Vec3(x: 0.34*s, y: 0.10*s, z: 0.12*s), hex: 0xF59E0B, alpha: 0.95) // 活塞
        case .funnel, .sepFunnel:
            if comp.kind == .sepFunnel {
                sphere(center: Vec3(x: p.x, y: p.y + 1.05 * s, z: p.z), r: 0.48 * s, hex: glassHex, alpha: 0.30)
                liquid(radius: 0.38, baseY: 0.70, height: 0.45 * s)
                lathe(center: Vec3(x: p.x, y: p.y + 1.45 * s, z: p.z),
                      profile: prof([(0.15,0),(0.15,0.35),(0.19,0.42)]), hex: glassHex, alpha: 0.34)
            } else {
                lathe(center: Vec3(x: p.x, y: p.y + 0.55 * s, z: p.z),
                      profile: prof([(0.10,0),(0.62,0.75),(0.66,0.82)]), hex: glassHex, alpha: 0.32)
                // 滤纸锥
                lathe(center: Vec3(x: p.x, y: p.y + 0.62 * s, z: p.z),
                      profile: prof([(0.08,0),(0.52,0.62)]), hex: 0xFFFFFF, alpha: 0.85)
            }
            cylinderBetween(Vec3(x: p.x, y: p.y, z: p.z), Vec3(x: p.x, y: p.y + 0.62 * s, z: p.z),
                            r: 0.07 * s, hex: glassHex, alpha: 0.45)
            box(center: Vec3(x: p.x + 0.16*s, y: p.y + 0.55*s, z: p.z),
                size: Vec3(x: 0.28*s, y: 0.09*s, z: 0.11*s), hex: 0x14B8A6, alpha: 0.95)
        case .bottle:
            lathe(center: p, profile: prof([(0.01,0),(0.42,0),(0.45,0.08),(0.45,0.95),(0.20,1.18),(0.20,1.42),(0.24,1.48)]),
                  hex: glassHex, alpha: 0.34)
            liquid(radius: 0.40, baseY: 0.05, height: 0.70 * s)
            lathe(center: Vec3(x: p.x, y: p.y + 0.42 * s, z: p.z),
                  profile: prof([(0.46,0),(0.46,0.38)]), hex: 0xFFFFFF, alpha: 0.88) // 标签带
            lathe(center: Vec3(x: p.x, y: p.y + 1.42 * s, z: p.z),
                  profile: prof([(0.22,0),(0.24,0.18)]), hex: 0x0F766E, alpha: 0.95) // 瓶盖
        case .condenser:
            let a = Vec3(x: p.x - 0.75*s, y: p.y + 1.55*s, z: p.z)
            let b = Vec3(x: p.x + 0.85*s, y: p.y + 0.45*s, z: p.z)
            cylinderBetween(a, b, r: 0.30 * s, hex: glassHex, alpha: 0.30, seg: 18)
            cylinderBetween(a, b, r: 0.13 * s, hex: 0x7DD3FC, alpha: 0.55, seg: 14) // 内管
            cylinderBetween(Vec3(x: p.x + 0.55*s, y: p.y + 0.62*s, z: p.z),
                            Vec3(x: p.x + 0.55*s, y: p.y + 0.05*s, z: p.z), r: 0.08*s, hex: glassHex, alpha: 0.5) // 进水口
            cylinderBetween(Vec3(x: p.x - 0.45*s, y: p.y + 1.42*s, z: p.z),
                            Vec3(x: p.x - 0.45*s, y: p.y + 1.95*s, z: p.z), r: 0.08*s, hex: glassHex, alpha: 0.5) // 出水口
        case .lamp:
            lathe(center: p, profile: prof([(0.01,0),(0.48,0),(0.52,0.10),(0.38,0.55),(0.20,0.68),(0.20,0.82)]),
                  hex: 0x38BDF8, alpha: 0.55)
            cylinderBetween(Vec3(x: p.x, y: p.y + 0.78*s, z: p.z), Vec3(x: p.x, y: p.y + 0.98*s, z: p.z),
                            r: 0.07*s, hex: 0x334155, alpha: 1)
            if heating {
                let flick = 1 + 0.14 * sin(time * 11 + Double(comp.id))
                lathe(center: Vec3(x: p.x, y: p.y + 0.95*s, z: p.z),
                      profile: prof([(0.20,0),(0.24,0.28*flick),(0.10,0.72*flick),(0.01,1.02*flick)]),
                      hex: 0xF97316, alpha: 0.78)
                lathe(center: Vec3(x: p.x, y: p.y + 0.95*s, z: p.z),
                      profile: prof([(0.11,0),(0.13,0.22*flick),(0.04,0.52*flick),(0.01,0.70*flick)]),
                      hex: 0xFDE68A, alpha: 0.9)
                lathe(center: Vec3(x: p.x, y: p.y + 0.95*s, z: p.z),
                      profile: prof([(0.05,0),(0.05,0.18*flick),(0.01,0.30*flick)]),
                      hex: 0x38BDF8, alpha: 0.9)
            }
        case .stand:
            box(center: Vec3(x: p.x, y: p.y + 0.06*s, z: p.z), size: Vec3(x: 1.15*s, y: 0.12*s, z: 0.72*s), hex: darkHex, alpha: 1)
            cylinderBetween(Vec3(x: p.x - 0.42*s, y: p.y, z: p.z), Vec3(x: p.x - 0.42*s, y: p.y + 2.35*s, z: p.z),
                            r: 0.055*s, hex: metalHex, alpha: 1)
            cylinderBetween(Vec3(x: p.x - 0.42*s, y: p.y + 1.85*s, z: p.z), Vec3(x: p.x + 0.55*s, y: p.y + 1.85*s, z: p.z),
                            r: 0.045*s, hex: metalHex, alpha: 1) // 夹持横杆
            lathe(center: Vec3(x: p.x + 0.55*s, y: p.y + 1.82*s, z: p.z),
                  profile: prof([(0.34,0),(0.36,0.07)]), hex: metalHex, alpha: 0.9) // 铁圈
            box(center: Vec3(x: p.x - 0.42*s, y: p.y + 1.85*s, z: p.z), size: Vec3(x: 0.20*s, y: 0.20*s, z: 0.20*s), hex: 0xF59E0B, alpha: 1)
        case .balance:
            box(center: Vec3(x: p.x, y: p.y + 0.28*s, z: p.z), size: Vec3(x: 1.25*s, y: 0.56*s, z: 0.95*s), hex: 0xE2E8F0, alpha: 1)
            lathe(center: Vec3(x: p.x - 0.25*s, y: p.y + 0.58*s, z: p.z),
                  profile: prof([(0.38,0),(0.40,0.08)]), hex: metalHex, alpha: 1)
            box(center: Vec3(x: p.x + 0.34*s, y: p.y + 0.34*s, z: p.z + 0.49*s),
                size: Vec3(x: 0.42*s, y: 0.22*s, z: 0.03*s), hex: 0x0F766E, alpha: 1) // 显示屏
        case .crucible:
            lathe(center: p, profile: prof([(0.01,0),(0.34,0),(0.46,0.55),(0.50,0.62)]), hex: 0xF8FAFC, alpha: 0.95)
            lathe(center: Vec3(x: p.x, y: p.y + 0.60*s, z: p.z),
                  profile: prof([(0.50,0),(0.52,0.08),(0.20,0.16)]), hex: 0xE2E8F0, alpha: 0.95)
            if heating { sphere(center: Vec3(x: p.x, y: p.y + 0.30*s, z: p.z), r: 0.30*s, hex: 0xF97316, alpha: 0.45) }
        case .dish:
            lathe(center: p, profile: prof([(0.01,0),(0.42,0),(0.72,0.34),(0.76,0.40)]), hex: 0xF8FAFC, alpha: 0.92)
            liquid(radius: 0.55, baseY: 0.06, height: 0.20 * s)
        case .thermometer:
            cylinderBetween(Vec3(x: p.x, y: p.y + 0.15*s, z: p.z), Vec3(x: p.x, y: p.y + 1.95*s, z: p.z),
                            r: 0.07*s, hex: glassHex, alpha: 0.5)
            sphere(center: Vec3(x: p.x, y: p.y + 0.14*s, z: p.z), r: 0.13*s, hex: 0xDC2626, alpha: 0.95)
            cylinderBetween(Vec3(x: p.x, y: p.y + 0.15*s, z: p.z), Vec3(x: p.x, y: p.y + (0.6 + fill)*s, z: p.z),
                            r: 0.03*s, hex: 0xDC2626, alpha: 1)
            graduations(radius: 0.075, y0: 0.5, y1: 1.8, count: 7)
        case .meter:
            box(center: Vec3(x: p.x, y: p.y + 0.55*s, z: p.z), size: Vec3(x: 1.05*s, y: 1.10*s, z: 0.62*s), hex: 0x164E63, alpha: 1)
            box(center: Vec3(x: p.x, y: p.y + 0.78*s, z: p.z + 0.33*s),
                size: Vec3(x: 0.72*s, y: 0.42*s, z: 0.03*s), hex: 0xA5F3FC, alpha: 1)
            cylinderBetween(Vec3(x: p.x + 0.30*s, y: p.y + 0.55*s, z: p.z + 0.33*s),
                            Vec3(x: p.x + 0.30*s, y: p.y + 0.10*s, z: p.z + 0.33*s), r: 0.035*s, hex: 0xF59E0B, alpha: 1)
        case .dropper:
            cylinderBetween(Vec3(x: p.x, y: p.y + 0.05*s, z: p.z), Vec3(x: p.x, y: p.y + 1.45*s, z: p.z),
                            r: 0.06*s, hex: glassHex, alpha: 0.5)
            sphere(center: Vec3(x: p.x, y: p.y + 1.62*s, z: p.z), r: 0.20*s, hex: 0xDC2626, alpha: 0.9)
            liquid(radius: 0.045, baseY: 0.15, height: 0.8 * s)
        case .cell:
            box(center: Vec3(x: p.x, y: p.y + 0.62*s, z: p.z), size: Vec3(x: 1.45*s, y: 1.24*s, z: 0.95*s), hex: glassHex, alpha: 0.28)
            box(center: Vec3(x: p.x, y: p.y + 0.42*s, z: p.z), size: Vec3(x: 1.32*s, y: 0.78*s, z: 0.82*s), hex: liquidHex, alpha: 0.75)
            box(center: Vec3(x: p.x - 0.42*s, y: p.y + 0.95*s, z: p.z), size: Vec3(x: 0.14*s, y: 1.15*s, z: 0.62*s), hex: 0x94A3B8, alpha: 1)
            box(center: Vec3(x: p.x + 0.42*s, y: p.y + 0.95*s, z: p.z), size: Vec3(x: 0.14*s, y: 1.15*s, z: 0.62*s), hex: 0xD97706, alpha: 1)
        case .electrode:
            box(center: Vec3(x: p.x, y: p.y + 0.75*s, z: p.z), size: Vec3(x: 0.42*s, y: 1.50*s, z: 0.10*s),
                hex: comp.name.contains("铜") ? 0xD97706 : (comp.name.contains("锌") ? 0x94A3B8 : 0x475569), alpha: 1)
        case .power:
            box(center: Vec3(x: p.x, y: p.y + 0.42*s, z: p.z), size: Vec3(x: 1.15*s, y: 0.84*s, z: 0.72*s), hex: 0x1F2937, alpha: 1)
            sphere(center: Vec3(x: p.x - 0.28*s, y: p.y + 0.92*s, z: p.z), r: 0.11*s, hex: 0xDC2626, alpha: 1)
            sphere(center: Vec3(x: p.x + 0.28*s, y: p.y + 0.92*s, z: p.z), r: 0.11*s, hex: 0x111827, alpha: 1)
        case .tube, .wire:
            tubePath([Vec3(x: p.x - 0.65*s, y: p.y + 0.25*s, z: p.z),
                      Vec3(x: p.x - 0.30*s, y: p.y + 1.05*s, z: p.z),
                      Vec3(x: p.x + 0.35*s, y: p.y + 1.15*s, z: p.z),
                      Vec3(x: p.x + 0.70*s, y: p.y + 0.35*s, z: p.z)],
                     r: 0.075*s, hex: glassHex, alpha: 0.55)
        case .waterBath:
            lathe(center: p, profile: prof([(0.01,0),(0.78,0),(0.82,0.08),(0.82,0.85),(0.86,0.92)]), hex: metalHex, alpha: 0.85)
            liquid(radius: 0.74, baseY: 0.08, height: 0.62 * s)
            if heating {
                for i in 0..<5 {
                    let ph = (time * 0.35 + Double(i) * 0.21).truncatingRemainder(dividingBy: 1)
                    sphere(center: Vec3(x: p.x + sin(Double(i) * 2.4) * 0.4*s, y: p.y + (0.95 + ph * 0.7)*s, z: p.z),
                           r: (0.10 + ph * 0.12)*s, hex: 0xFFFFFF, alpha: 0.35 * (1 - ph))
                }
            }
        case .mortar:
            lathe(center: p, profile: prof([(0.01,0),(0.45,0),(0.68,0.42),(0.72,0.50)]), hex: 0xE2E8F0, alpha: 0.95)
            cylinderBetween(Vec3(x: p.x + 0.15*s, y: p.y + 0.35*s, z: p.z),
                            Vec3(x: p.x + 0.62*s, y: p.y + 1.05*s, z: p.z), r: 0.09*s, hex: 0xCBD5E1, alpha: 1)
        case .card:
            box(center: Vec3(x: p.x, y: p.y + 0.72*s, z: p.z), size: Vec3(x: 0.95*s, y: 1.35*s, z: 0.05*s), hex: 0xF8FAFC, alpha: 0.96)
            for i in 0..<4 {
                box(center: Vec3(x: p.x, y: p.y + (1.12 - Double(i) * 0.24)*s, z: p.z + 0.04*s),
                    size: Vec3(x: 0.68*s, y: 0.07*s, z: 0.02*s), hex: 0x14B8A6, alpha: 0.9)
            }
        case .modelBalls:
            let cols: [UInt32] = [0xDC2626, 0x2563EB, 0xF8FAFC, 0x334155, 0xFACC15]
            let pts = [Vec3(x:0,y:0.75,z:0), Vec3(x:-0.55,y:0.35,z:0.25), Vec3(x:0.55,y:0.35,z:0.25),
                       Vec3(x:0,y:0.35,z:-0.55), Vec3(x:0.35,y:1.15,z:-0.2)]
            for (i, q) in pts.enumerated() {
                sphere(center: p + q * s, r: 0.26*s, hex: cols[i % cols.count], alpha: 1)
                if i > 0 { cylinderBetween(p + pts[0] * s, p + q * s, r: 0.05*s, hex: 0xE2E8F0, alpha: 1) }
            }
        case .tool:
            cylinderBetween(Vec3(x: p.x - 0.5*s, y: p.y + 0.25*s, z: p.z),
                            Vec3(x: p.x + 0.55*s, y: p.y + 1.05*s, z: p.z), r: 0.06*s, hex: metalHex, alpha: 1)
            box(center: Vec3(x: p.x + 0.58*s, y: p.y + 1.08*s, z: p.z),
                size: Vec3(x: 0.30*s, y: 0.16*s, z: 0.08*s), hex: 0xF59E0B, alpha: 1)
        case .solidPile:
            lathe(center: p, profile: prof([(0.62,0),(0.40,0.34),(0.12,0.62),(0.01,0.72)]), hex: liquidHex, alpha: 0.95)
            for i in 0..<7 {
                let ang = Double(i) * 2.4
                sphere(center: Vec3(x: p.x + cos(ang) * 0.38*s, y: p.y + 0.16*s, z: p.z + sin(ang) * 0.38*s),
                       r: 0.13*s, hex: liquidHex, alpha: 1)
            }
        }
    }
}

// MARK: 实验 3D 场景画布

struct ExperimentSceneCanvas: View {
    var item: Experiment
    var config: ExperimentSceneConfig
    var yaw: Double; var pitch: Double; var zoom: Double
    var progress: Double; var time: Double
    var activeIndex: Int; var showLabels: Bool
    var paramValue: Double; var amount: Double

    var body: some View {
        Canvas { ctx, size in
            let comps = buildSceneComponents(item)
            let proj = Projector(yaw: yaw, pitch: pitch,
                                 scale: Double(min(size.width, size.height)) * 0.115 * zoom,
                                 center: CGPoint(x: size.width / 2, y: size.height * 0.56))
            var b = SceneBuilder()
            // 实验台 + 背景网格墙
            b.box(center: Vec3(x: 0, y: -1.62, z: 0), size: Vec3(x: 7.6, y: 0.22, z: 4.6), hex: 0x0B2E35, alpha: 1)
            b.box(center: Vec3(x: 0, y: -1.48, z: 0), size: Vec3(x: 7.6, y: 0.06, z: 4.6), hex: 0x115E59, alpha: 0.9)
            let heating = config.template == "heating" || config.template == "distillation"
                || item.apparatus.contains(where: { $0.contains("酒精灯") || $0.contains("喷灯") })
            let liquidHex = lerpHex(config.colorStart, config.colorEnd, progress)
            for comp in comps {
                let fill = comp.isMain ? 0.35 + 0.5 * progress : 0.55
                b.apparatus(comp, liquidHex: comp.isMain ? liquidHex : config.colorStart,
                            fill: fill, time: time, heating: heating && progress > 0.05)
            }
            // 连接管路：主反应器 → 右侧集气/接收装置（气体流动路径）
            if let main = comps.first(where: { $0.isMain }) {
                let target = comps.first(where: { $0.kind == .gasJar || $0.kind == .conical && !$0.isMain })
                    ?? comps.last
                if let t = target, t.id != main.id,
                   ["gasPrep", "distillation", "extraction"].contains(config.template) {
                    b.tubePath([Vec3(x: main.pos.x + 0.3, y: main.pos.y + 1.95, z: main.pos.z),
                                Vec3(x: (main.pos.x + t.pos.x) / 2, y: main.pos.y + 2.45, z: (main.pos.z + t.pos.z) / 2),
                                Vec3(x: t.pos.x, y: t.pos.y + 1.55, z: t.pos.z)],
                               r: 0.07, hex: glassHex, alpha: 0.55)
                }
                // 电化学导线 + 电子流
                if config.template == "galvanic" || config.template == "electrolysis" {
                    b.tubePath([Vec3(x: main.pos.x - 0.55, y: main.pos.y + 1.75, z: main.pos.z),
                                Vec3(x: main.pos.x, y: main.pos.y + 2.55, z: main.pos.z),
                                Vec3(x: main.pos.x + 0.55, y: main.pos.y + 1.75, z: main.pos.z)],
                               r: 0.045, hex: 0xF59E0B, alpha: 1)
                }
            }
            // 深度排序绘制全部面片（光照：按面法向与光源方向明暗）
            let light = Vec3(x: -0.45, y: 0.8, z: 0.65).normalized
            let drawn = b.faces.map { face -> (pts: [CGPoint], depth: Double, hex: UInt32, alpha: Double, shade: Double) in
                let ps = face.pts.map { proj.project($0) }
                let depth = ps.map(\.depth).reduce(0, +) / Double(max(ps.count, 1))
                var shade = 0.82
                if face.pts.count >= 3 {
                    let n = (face.pts[1] - face.pts[0]).cross(face.pts[2] - face.pts[0]).normalized
                    shade = 0.62 + 0.55 * abs(n.dot(light))
                }
                return (ps.map(\.point), depth, face.hex, face.alpha, shade)
            }.sorted { $0.depth < $1.depth }
            for f in drawn {
                var path = Path()
                guard let first = f.pts.first else { continue }
                path.move(to: first)
                for pt in f.pts.dropFirst() { path.addLine(to: pt) }
                path.closeSubpath()
                let base = hexColor(f.hex)
                ctx.fill(path, with: .color(base.opacity(f.alpha * min(f.shade, 1.12))))
                ctx.stroke(path, with: .color(Color.white.opacity(0.10)), lineWidth: 0.6)
            }
            // 现象粒子层
            drawPhenomenon(ctx: &ctx, proj: proj, comps: comps, liquidHex: liquidHex)
            // 当前步骤仪器高亮环 + 标签（引线）
            for comp in comps {
                let basePt = proj.project(Vec3(x: comp.pos.x, y: comp.pos.y + 0.03, z: comp.pos.z)).point
                if comp.id == activeIndex {
                    let r = 52 * zoom * comp.scale
                    ctx.stroke(Path(ellipseIn: CGRect(x: basePt.x - r, y: basePt.y - r * 0.28,
                                                      width: r * 2, height: r * 0.56)),
                               with: .color(Theme.amber), style: StrokeStyle(lineWidth: 2.6, dash: [7, 5]))
                }
                if showLabels {
                    let top = proj.project(Vec3(x: comp.pos.x, y: comp.pos.y + 2.15 * comp.scale, z: comp.pos.z)).point
                    var line = Path(); line.move(to: CGPoint(x: top.x, y: top.y + 12))
                    line.addLine(to: CGPoint(x: basePt.x, y: basePt.y - 30 * comp.scale))
                    ctx.stroke(line, with: .color(Theme.mint.opacity(0.45)), lineWidth: 1)
                    ctx.draw(Text(comp.name)
                                .font(.system(size: comp.id == activeIndex ? 12 : 10.5,
                                              weight: comp.id == activeIndex ? .bold : .semibold))
                                .foregroundStyle(comp.id == activeIndex ? Theme.amber : Color.white.opacity(0.92)),
                             at: top, anchor: .center)
                }
            }
        }
    }

    private func seeded(_ i: Int, _ salt: Double) -> Double {
        let v = sin(Double(i) * 127.1 + salt * 311.7) * 43758.5453
        return v - floor(v)
    }

    private func drawPhenomenon(ctx: inout GraphicsContext, proj: Projector,
                                comps: [SceneComponent], liquidHex: UInt32) {
        guard let main = comps.first(where: { $0.isMain }) else { return }
        let intensity = 0.25 + 0.75 * progress
        let count = Int(46 * intensity * (0.6 + amount / 30))
        let cx = main.pos.x, cz = main.pos.z, baseY = main.pos.y
        for i in 0..<max(count, 6) {
            let r1 = seeded(i, 1), r2 = seeded(i, 2), r3 = seeded(i, 3)
            let phase = (time * (0.25 + r3 * 0.4) + r1).truncatingRemainder(dividingBy: 1)
            var pos = Vec3(x: cx + (r1 - 0.5) * 0.85, y: baseY + 0.25 + phase * 1.05, z: cz + (r2 - 0.5) * 0.7)
            var radius = 3.5 + r3 * 4
            var color = Color.white.opacity(0.75)
            switch config.phenomenon {
            case "bubbles":
                radius = 2.5 + phase * 5; color = Color.white.opacity(0.85 - phase * 0.4)
            case "precipitate":
                pos.y = baseY + 1.25 - phase * 1.0
                if phase > 0.85 { pos.y = baseY + 0.18 + r2 * 0.15 }
                color = hexColor(config.colorEnd).opacity(0.95); radius = 3 + r3 * 3
            case "crystals":
                pos.y = baseY + 0.16 + r2 * 0.35 * progress
                color = hexColor(config.colorEnd).opacity(0.95); radius = 3 + progress * 5 * r3
            case "sparks":
                let ang = r1 * 2 * .pi
                pos = Vec3(x: cx + cos(ang) * phase * 1.5, y: baseY + 1.0 + phase * 1.3 - phase * phase * 1.6,
                           z: cz + sin(ang) * phase * 1.1)
                color = Color.orange.opacity(1 - phase); radius = 3.5 - phase * 2
            case "smoke":
                pos.y = baseY + 1.5 + phase * 1.5; radius = 7 + phase * 16
                color = Color.white.opacity(0.30 * (1 - phase))
            case "mirror":
                pos = Vec3(x: cx + cos(r1 * 2 * .pi) * 0.42, y: baseY + 0.3 + r2 * 1.0, z: cz + 0.30)
                color = Color(white: 0.95).opacity(0.9); radius = 3 + r3 * 3
            case "layers":
                pos.y = baseY + (i % 2 == 0 ? 0.35 + r2 * 0.3 : 0.85 + r2 * 0.3)
                color = hexColor(i % 2 == 0 ? config.colorStart : config.colorEnd).opacity(0.9)
            case "flameColor":
                pos = Vec3(x: cx + (r1 - 0.5) * 0.5, y: baseY + 1.1 + phase * 1.1, z: cz)
                color = hexColor(config.colorEnd).opacity(0.85 * (1 - phase)); radius = 6 + phase * 10
            case "beam":
                pos = Vec3(x: cx - 1.6 + phase * 3.2, y: baseY + 0.85 + (r2 - 0.5) * 0.18, z: cz + (r3 - 0.5) * 0.3)
                color = Color.red.opacity(0.9); radius = 2.6
            default: // colorChange 等：旋涡扩散
                let ang = r1 * 2 * .pi + time * 0.9
                pos = Vec3(x: cx + cos(ang) * (0.15 + r2 * 0.38), y: baseY + 0.3 + phase * 0.95,
                           z: cz + sin(ang) * (0.15 + r2 * 0.3))
                color = hexColor(liquidHex).opacity(0.95); radius = 3.5 + r3 * 3.5
            }
            let pt = proj.project(pos).point
            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - radius, y: pt.y - radius,
                                            width: radius * 2, height: radius * 2)),
                     with: .color(color))
            if config.phenomenon == "crystals" {
                ctx.stroke(Path(ellipseIn: CGRect(x: pt.x - radius, y: pt.y - radius,
                                                  width: radius * 2, height: radius * 2)),
                           with: .color(.white.opacity(0.7)), lineWidth: 0.8)
            }
        }
        // 丁达尔光束
        if config.phenomenon == "beam" {
            let a = proj.project(Vec3(x: cx - 2.2, y: baseY + 0.9, z: cz)).point
            let bpt = proj.project(Vec3(x: cx + 1.8, y: baseY + 0.8, z: cz)).point
            var p = Path(); p.move(to: a); p.addLine(to: bpt)
            ctx.stroke(p, with: .color(Color.red.opacity(0.55)), lineWidth: 7)
            ctx.stroke(p, with: .color(Color.red.opacity(0.95)), lineWidth: 2.2)
        }
        // 电化学：电子沿导线、离子向两极迁移（带 +/− 标注）
        if config.template == "galvanic" || config.template == "electrolysis" {
            for i in 0..<10 {
                let t = (time * 0.45 + Double(i) / 10).truncatingRemainder(dividingBy: 1)
                let ang = .pi * (1 - t)
                let pos = Vec3(x: cx + cos(ang) * 0.55, y: baseY + 1.78 + sin(ang) * 0.72, z: cz)
                let pt = proj.project(pos).point
                ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 5, y: pt.y - 5, width: 10, height: 10)),
                         with: .color(Theme.amber))
                ctx.draw(Text("e⁻").font(.system(size: 8, weight: .bold)).foregroundStyle(.black),
                         at: pt, anchor: .center)
            }
            for i in 0..<12 {
                let t = (time * 0.3 + seeded(i, 7)).truncatingRemainder(dividingBy: 1)
                let toLeft = i % 2 == 0
                let x = cx + (toLeft ? (0.45 - t * 0.9) : (-0.45 + t * 0.9))
                let pos = Vec3(x: x, y: baseY + 0.45 + seeded(i, 8) * 0.75, z: cz + (seeded(i, 9) - 0.5) * 0.5)
                let pt = proj.project(pos).point
                ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 7, y: pt.y - 7, width: 14, height: 14)),
                         with: .color(toLeft ? Color.blue.opacity(0.9) : Color.red.opacity(0.9)))
                ctx.draw(Text(toLeft ? "+" : "−").font(.system(size: 10, weight: .bold)).foregroundStyle(.white),
                         at: pt, anchor: .center)
            }
        }
        // 气体分子沿导管
        if config.template == "gasPrep" || config.template == "distillation" {
            for i in 0..<9 {
                let t = (time * 0.35 + Double(i) / 9).truncatingRemainder(dividingBy: 1)
                let pos = Vec3(x: cx + 0.3 + t * 2.6, y: baseY + 2.0 + sin(t * .pi) * 0.45, z: cz)
                let pt = proj.project(pos).point
                ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 4.5, y: pt.y - 4.5, width: 9, height: 9)),
                         with: .color(hexColor(config.colorEnd).opacity(0.9)))
            }
        }
    }
}

// MARK: 单个实验 3D 页（步骤动画 + 参数 + 实时读数）

struct Experiment3DView: View {
    var item: Experiment
    @State private var yaw = 0.55; @State private var pitch = 0.42
    @State private var dragYaw = 0.55; @State private var dragPitch = 0.42
    @State private var zoom = 1.0; @State private var baseZoom = 1.0
    @State private var step = 0
    @State private var playing = false
    @State private var progress = 0.15
    @State private var showLabels = true
    @State private var autoRotate = false
    @State private var param: Double = 0
    @State private var amount = 15.0
    @State private var speed = 1.0

    private var config: ExperimentSceneConfig {
        Experiment3DCatalog.configs[item.id] ?? ExperimentSceneConfig(
            template: "testTube", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9,
            particleLabel: "反应粒子", paramName: "温度", paramUnit: "℃",
            paramMin: 20, paramMax: 100, paramDefault: 40)
    }
    private var steps: [String] { item.steps.isEmpty ? ["观察装置", "进行反应", "记录现象"] : item.steps }
    private var activeIndex: Int {
        let n = max(item.apparatus.count, 1)
        return min(n - 1, step * n / max(steps.count, 1))
    }
    private var relativeRate: Double {
        let tempFactor = config.paramUnit == "℃" ? pow(2.0, (param - 25) / 10) : 1 + param
        return tempFactor * (0.5 + amount / 20)
    }
    private var templateReadout: (String, String) {
        switch config.template {
        case "titration":
            let ph = param < 20 ? 1.5 + param / 20 * 4 : (param < 21 ? 7.0 : 9 + (param - 21) / 19 * 3.5)
            return ("溶液 pH（估算）", String(format: "%.2f", ph))
        case "galvanic": return ("电动势 E（估算）", String(format: "%.2f V", 0.76 + 0.35 * progress))
        case "electrolysis": return ("析出量（相对）", String(format: "%.2f g", param * progress * amount / 10))
        case "gasPrep": return ("收集气体（估算）", String(format: "%.0f mL", 280 * progress * (0.5 + amount / 30)))
        case "equilibrium": return ("平衡移动", progress < 0.4 ? "正向进行中" : (progress < 0.85 ? "接近平衡" : "已达新平衡"))
        case "rate": return ("相对速率", String(format: "%.1f×", relativeRate))
        case "calorimetry": return ("温度变化 ΔT", String(format: "%.1f ℃", progress * amount * 0.42))
        case "flame": return ("焰色", item.phenomena.isEmpty ? "观察火焰颜色" : "见现象说明")
        default: return ("反应进度", "\(Int(progress * 100))%")
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
                    let t = tl.date.timeIntervalSinceReferenceDate
                    ZStack(alignment: .topLeading) {
                        ExperimentSceneCanvas(item: item, config: config,
                                              yaw: yaw + (autoRotate ? t * 0.35 : 0), pitch: pitch,
                                              zoom: zoom, progress: progress, time: t,
                                              activeIndex: activeIndex, showLabels: showLabels,
                                              paramValue: param, amount: amount)
                            .frame(height: 400)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.name).font(.headline).foregroundStyle(.white)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("\(item.category) · 3D 装置（\(item.apparatus.count) 件仪器/药品逐件建模）")
                                .font(.caption.weight(.semibold)).foregroundStyle(Theme.mint)
                        }.padding(14)
                        VStack {
                            Spacer()
                            HStack {
                                Label(config.particleLabel, systemImage: "atom")
                                    .font(.caption2.weight(.bold)).foregroundStyle(.white.opacity(0.9))
                                Spacer()
                                Text("步骤 \(step + 1)/\(steps.count)")
                                    .font(.caption2.weight(.bold)).foregroundStyle(Theme.amber)
                            }.padding(12)
                        }
                    }
                    .background(LinearGradient(colors: [Color(red: 0.01, green: 0.09, blue: 0.12),
                                                        Color(red: 0.02, green: 0.20, blue: 0.22)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(Theme.teal.opacity(0.35), lineWidth: 1))
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 2)
                        .onChanged { v in
                            autoRotate = false
                            yaw = dragYaw + Double(v.translation.width) * 0.011
                            pitch = min(max(dragPitch + Double(v.translation.height) * 0.009, -0.25), 1.25)
                        }
                        .onEnded { _ in dragYaw = yaw; dragPitch = pitch })
                    .simultaneousGesture(MagnificationGesture()
                        .onChanged { v in zoom = min(max(baseZoom * Double(v), 0.55), 2.8) }
                        .onEnded { _ in baseZoom = zoom })
                }

                // 步骤引导
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("步骤引导", systemImage: "list.number")
                            .font(.headline).foregroundStyle(Theme.teal)
                        Spacer()
                        Button {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { playing.toggle() }
                        } label: {
                            Label(playing ? "暂停动画" : "播放步骤动画",
                                  systemImage: playing ? "pause.fill" : "play.fill")
                                .font(.caption.weight(.bold)).foregroundStyle(.white)
                                .padding(.horizontal, 14).frame(minHeight: 44)
                                .background(Theme.heroGradient, in: Capsule())
                        }.buttonStyle(PressableStyle(scale: 0.93))
                    }
                    Text("\(step + 1). \(steps[min(step, steps.count - 1)])")
                        .font(.body.weight(.semibold)).lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                        .transition(.opacity)
                    HStack(spacing: 10) {
                        stepButton("上一步", "chevron.left") {
                            step = max(0, step - 1); syncProgress()
                        }
                        Slider(value: Binding(get: { Double(step) },
                                              set: { step = Int($0.rounded()); syncProgress() }),
                               in: 0...Double(max(steps.count - 1, 1)), step: 1).tint(Theme.teal)
                        stepButton("下一步", "chevron.right") {
                            step = min(steps.count - 1, step + 1); syncProgress()
                        }
                    }
                    ProgressView(value: progress).tint(Theme.teal)
                }.chemCard()

                // 参数与读数
                VStack(alignment: .leading, spacing: 12) {
                    Label("参数调节 · 实时读数", systemImage: "slider.horizontal.3")
                        .font(.headline).foregroundStyle(Theme.teal)
                    sliderRow(config.paramName, value: $param,
                              range: config.paramMin...config.paramMax,
                              text: String(format: "%.1f %@", param, config.paramUnit))
                    sliderRow("试剂用量 / 浓度", value: $amount, range: 1...30,
                              text: String(format: "%.0f mL·相对", amount))
                    sliderRow("动画速度", value: $speed, range: 0.3...2.5,
                              text: String(format: "%.1f×", speed))
                    HStack(spacing: 10) {
                        readoutChip(templateReadout.0, templateReadout.1)
                        readoutChip("相对速率", String(format: "%.1f×", relativeRate))
                        readoutChip("反应进度", "\(Int(progress * 100))%")
                    }
                    HStack(spacing: 10) {
                        toggleChip("仪器标注", $showLabels)
                        toggleChip("自动旋转", $autoRotate)
                        Button {
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                                yaw = 0.55; dragYaw = 0.55; pitch = 0.42; dragPitch = 0.42
                                zoom = 1; baseZoom = 1
                            }
                        } label: {
                            Text("复位视角").font(.caption.weight(.bold))
                                .padding(.horizontal, 12).frame(minHeight: 44)
                                .background(Theme.card, in: Capsule())
                                .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: 1))
                        }.buttonStyle(PressableStyle(scale: 0.92))
                    }
                }.chemCard()

                DetailSection(title: "实验现象（粒子/颜色标注对应）", icon: "eye", text: item.phenomena)
                DetailSection(title: "实验原理", icon: "lightbulb", text: item.principle)
                BulletSection(title: "高考考点", icon: "target", items: item.examPoints)
                DetailSection(title: "安全提示", icon: "shield.lefthalf.filled", text: item.safety)
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: step)
        }
        .pageBackground()
        .navigationTitle("3D 虚拟实验")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if param == 0 { param = config.paramDefault } }
        .task(id: playing) {
            guard playing else { return }
            while playing && !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 90_000_000)
                progress += 0.012 * speed
                if progress >= 1 {
                    progress = 1
                    if step < steps.count - 1 {
                        step += 1
                        progress = Double(step) / Double(max(steps.count, 1))
                    } else { playing = false }
                }
            }
        }
    }

    private func syncProgress() {
        progress = steps.count <= 1 ? 0.6 : 0.12 + 0.83 * Double(step) / Double(steps.count - 1)
    }
    private func stepButton(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { action() }
        } label: {
            Label(title, systemImage: icon).font(.caption.weight(.bold))
                .padding(.horizontal, 10).frame(minHeight: 44)
                .background(Theme.teal.opacity(0.14), in: Capsule())
        }.buttonStyle(PressableStyle(scale: 0.92))
    }
    private func sliderRow(_ title: String, value: Binding<Double>,
                           range: ClosedRange<Double>, text: String) -> some View {
        HStack(spacing: 10) {
            Text(title).font(.subheadline.weight(.semibold)).frame(width: 108, alignment: .leading)
            Slider(value: value, in: range).tint(Theme.teal)
            Text(text).font(.caption.monospacedDigit().weight(.bold))
                .frame(width: 86, alignment: .trailing)
        }
    }
    private func readoutChip(_ k: String, _ v: String) -> some View {
        VStack(spacing: 3) {
            Text(v).font(.subheadline.bold()).foregroundStyle(Theme.teal).lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(k).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 10)
        .background(Theme.teal.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
    private func toggleChip(_ title: String, _ binding: Binding<Bool>) -> some View {
        Button {
            withAnimation(.spring(response: 0.38, dampingFraction: 0.7)) { binding.wrappedValue.toggle() }
        } label: {
            Text(title).font(.caption.weight(.bold))
                .foregroundStyle(binding.wrappedValue ? Color.white : Color.primary)
                .padding(.horizontal, 12).frame(minHeight: 44)
                .background(binding.wrappedValue ? AnyShapeStyle(Theme.heroGradient) : AnyShapeStyle(Theme.card),
                            in: Capsule())
                .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: 1))
        }.buttonStyle(PressableStyle(scale: 0.92))
    }
}

// MARK: 全部实验 3D 入口（覆盖计数）

struct Experiment3DHubView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query = ""
    @State private var category = "全部"
    private var categories: [String] {
        DataStore.categories(of: store.data.experiments,
                             preferred: ["物质制备与提纯", "性质探究", "检验鉴别", "定量测定", "反应原理", "电化学", "有机实验"],
                             key: { $0.category })
    }
    private var filtered: [Experiment] {
        store.data.experiments.filter {
            (category == "全部" || $0.category == category)
                && DataStore.matches(query, in: [$0.name, $0.category, $0.purpose])
        }
    }
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("课本实验全量 3D 装置").font(.title3.bold()).foregroundStyle(.white)
                    Text("已覆盖 \(Experiment3DCatalog.coveredCount) / \(store.data.experiments.count) 条实验 · 每条按仪器清单逐件建模，自由视角 + 步骤动画 + 现象粒子 + 参数可调")
                        .font(.footnote).foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                CapsuleSearchField(placeholder: "搜实验，如 蒸馏 / 原电池 / 银镜", text: $query)
                ChipRow(options: categories, selection: $category)
                ForEach(Array(filtered.enumerated()), id: \.element.id) { index, item in
                    NavigationLink { Experiment3DView(item: item) } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "cube.transparent.fill")
                                .font(.title3).foregroundStyle(.white)
                                .frame(width: 48, height: 48)
                                .background(Theme.tileGradient(index % 6),
                                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            VStack(alignment: .leading, spacing: 5) {
                                Text(item.name).font(.headline).foregroundStyle(.primary)
                                    .fixedSize(horizontal: false, vertical: true)
                                HStack(spacing: 8) {
                                    TagChip(text: item.category)
                                    TagChip(text: "\(item.apparatus.count) 件仪器", tint: Color.blue)
                                    TagChip(text: "\(item.steps.count) 步动画", tint: Color.orange)
                                }
                            }
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.right").foregroundStyle(.secondary)
                        }
                        .chemCard().contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle())
                    .staggered(index)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .navigationTitle("实验 3D 全量")
        .navigationBarTitleDisplayMode(.inline)
    }
}
// 111 条实验逐条 3D 场景配置：模板/现象/颜色/粒子/可调参数（与 chem-data.json 的 apparatus/steps 联动建模）
enum Experiment3DCatalog {
    static let configs: [String: ExperimentSceneConfig] = [
        "exp-0001": ExperimentSceneConfig(template: "separation", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0002": ExperimentSceneConfig(template: "separation", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0003": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0xDC2626, colorEnd: 0xF59E0B, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0004": ExperimentSceneConfig(template: "heating", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0xEAB308, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0005": ExperimentSceneConfig(template: "flame", phenomenon: "flameColor", colorStart: 0x2563EB, colorEnd: 0x9333EA, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0006": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x84CC16, colorEnd: 0x84CC16, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0007": ExperimentSceneConfig(template: "gasPrep", phenomenon: "colorChange", colorStart: 0x84CC16, colorEnd: 0xF59E0B, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0008": ExperimentSceneConfig(template: "testTube", phenomenon: "bubbles", colorStart: 0x84CC16, colorEnd: 0x0EA5E9, particleLabel: "气体分子聚集成气泡", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0009": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x334155, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0010": ExperimentSceneConfig(template: "gasPrep", phenomenon: "precipitate", colorStart: 0x16A34A, colorEnd: 0x16A34A, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0011": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x84CC16, colorEnd: 0xF59E0B, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0012": ExperimentSceneConfig(template: "testTube", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子聚集成气泡", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0013": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0014": ExperimentSceneConfig(template: "heating", phenomenon: "sparks", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0015": ExperimentSceneConfig(template: "heating", phenomenon: "precipitate", colorStart: 0xDC2626, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0016": ExperimentSceneConfig(template: "extraction", phenomenon: "colorChange", colorStart: 0x92400E, colorEnd: 0x9333EA, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0017": ExperimentSceneConfig(template: "distillation", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0018": ExperimentSceneConfig(template: "separation", phenomenon: "crystals", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0019": ExperimentSceneConfig(template: "separation", phenomenon: "crystals", colorStart: 0x14B8A6, colorEnd: 0x2563EB, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0020": ExperimentSceneConfig(template: "calorimetry", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0021": ExperimentSceneConfig(template: "titration", phenomenon: "colorChange", colorStart: 0xDC2626, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "滴加体积", paramUnit: "mL", paramMin: 0, paramMax: 40, paramDefault: 20),
        "exp-0022": ExperimentSceneConfig(template: "rate", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子聚集成气泡", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0023": ExperimentSceneConfig(template: "rate", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0024": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0xF97316, colorEnd: 0xF59E0B, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0025": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0x92400E, colorEnd: 0x0EA5E9, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0026": ExperimentSceneConfig(template: "equilibrium", phenomenon: "precipitate", colorStart: 0xDC2626, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0027": ExperimentSceneConfig(template: "galvanic", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "e⁻ 电子流 · 阳离子/阴离子迁移", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0028": ExperimentSceneConfig(template: "galvanic", phenomenon: "crystals", colorStart: 0x2563EB, colorEnd: 0x0EA5E9, particleLabel: "e⁻ 电子流 · 阳离子/阴离子迁移", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0029": ExperimentSceneConfig(template: "electrolysis", phenomenon: "bubbles", colorStart: 0x92400E, colorEnd: 0x84CC16, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0030": ExperimentSceneConfig(template: "electrolysis", phenomenon: "bubbles", colorStart: 0xDC2626, colorEnd: 0x84CC16, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0031": ExperimentSceneConfig(template: "electrolysis", phenomenon: "colorChange", colorStart: 0x2563EB, colorEnd: 0x0EA5E9, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0032": ExperimentSceneConfig(template: "electrolysis", phenomenon: "crystals", colorStart: 0x2563EB, colorEnd: 0x0EA5E9, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0033": ExperimentSceneConfig(template: "galvanic", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "e⁻ 电子流 · 阳离子/阴离子迁移", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0034": ExperimentSceneConfig(template: "galvanic", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x2563EB, particleLabel: "e⁻ 电子流 · 阳离子/阴离子迁移", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0035": ExperimentSceneConfig(template: "electrolysis", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0036": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0037": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0xDC2626, colorEnd: 0x0EA5E9, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0038": ExperimentSceneConfig(template: "equilibrium", phenomenon: "precipitate", colorStart: 0x92400E, colorEnd: 0xEAB308, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0039": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0xDC2626, colorEnd: 0xDC2626, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0040": ExperimentSceneConfig(template: "heating", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0041": ExperimentSceneConfig(template: "gasPrep", phenomenon: "layers", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0042": ExperimentSceneConfig(template: "gasPrep", phenomenon: "mirror", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0043": ExperimentSceneConfig(template: "heating", phenomenon: "precipitate", colorStart: 0x2563EB, colorEnd: 0x2563EB, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0044": ExperimentSceneConfig(template: "equilibrium", phenomenon: "mirror", colorStart: 0x92400E, colorEnd: 0x92400E, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0045": ExperimentSceneConfig(template: "heating", phenomenon: "precipitate", colorStart: 0x2563EB, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0046": ExperimentSceneConfig(template: "heating", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0xEAB308, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0047": ExperimentSceneConfig(template: "heating", phenomenon: "crystals", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0048": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x92400E, colorEnd: 0xF59E0B, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0049": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0xEAB308, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0050": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x9333EA, colorEnd: 0x9333EA, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0051": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x9333EA, colorEnd: 0x9333EA, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0052": ExperimentSceneConfig(template: "distillation", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0053": ExperimentSceneConfig(template: "equilibrium", phenomenon: "precipitate", colorStart: 0x9333EA, colorEnd: 0x9333EA, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0054": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0xDC2626, colorEnd: 0x9333EA, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0055": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x334155, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0056": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0057": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0xDC2626, colorEnd: 0xF59E0B, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0058": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0059": ExperimentSceneConfig(template: "gasPrep", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0060": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x2563EB, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0061": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0062": ExperimentSceneConfig(template: "gasPrep", phenomenon: "colorChange", colorStart: 0x92400E, colorEnd: 0x9333EA, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0063": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x92400E, colorEnd: 0xDC2626, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0064": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0xDC2626, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0065": ExperimentSceneConfig(template: "gasPrep", phenomenon: "precipitate", colorStart: 0x2563EB, colorEnd: 0x2563EB, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0066": ExperimentSceneConfig(template: "colloid", phenomenon: "beam", colorStart: 0x2563EB, colorEnd: 0x0EA5E9, particleLabel: "胶粒（1~100 nm）散射光线", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0067": ExperimentSceneConfig(template: "electrolysis", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0068": ExperimentSceneConfig(template: "electrolysis", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0069": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0xDC2626, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0070": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0071": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0072": ExperimentSceneConfig(template: "heating", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子聚集成气泡", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0073": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0074": ExperimentSceneConfig(template: "testTube", phenomenon: "precipitate", colorStart: 0x9333EA, colorEnd: 0xEC4899, particleLabel: "离子结合生成沉淀微粒", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0075": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x9333EA, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0076": ExperimentSceneConfig(template: "gasPrep", phenomenon: "bubbles", colorStart: 0x9333EA, colorEnd: 0xDC2626, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0077": ExperimentSceneConfig(template: "testTube", phenomenon: "mirror", colorStart: 0x92400E, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0078": ExperimentSceneConfig(template: "ph", phenomenon: "colorChange", colorStart: 0xF97316, colorEnd: 0xF59E0B, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0079": ExperimentSceneConfig(template: "ph", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0080": ExperimentSceneConfig(template: "titration", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "滴加体积", paramUnit: "mL", paramMin: 0, paramMax: 40, paramDefault: 20),
        "exp-0081": ExperimentSceneConfig(template: "titration", phenomenon: "colorChange", colorStart: 0x9333EA, colorEnd: 0xF59E0B, particleLabel: "反应粒子碰撞与转化", paramName: "滴加体积", paramUnit: "mL", paramMin: 0, paramMax: 40, paramDefault: 20),
        "exp-0082": ExperimentSceneConfig(template: "titration", phenomenon: "colorChange", colorStart: 0x92400E, colorEnd: 0x2563EB, particleLabel: "反应粒子碰撞与转化", paramName: "滴加体积", paramUnit: "mL", paramMin: 0, paramMax: 40, paramDefault: 20),
        "exp-0083": ExperimentSceneConfig(template: "titration", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "滴加体积", paramUnit: "mL", paramMin: 0, paramMax: 40, paramDefault: 20),
        "exp-0084": ExperimentSceneConfig(template: "calorimetry", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0085": ExperimentSceneConfig(template: "calorimetry", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0086": ExperimentSceneConfig(template: "calorimetry", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0087": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0088": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0089": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0090": ExperimentSceneConfig(template: "equilibrium", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0091": ExperimentSceneConfig(template: "model", phenomenon: "crystals", colorStart: 0x2563EB, colorEnd: 0x2563EB, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0092": ExperimentSceneConfig(template: "separation", phenomenon: "crystals", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0093": ExperimentSceneConfig(template: "chromatography", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0xF97316, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0094": ExperimentSceneConfig(template: "distillation", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "离子结合生成沉淀微粒", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0095": ExperimentSceneConfig(template: "gasPrep", phenomenon: "precipitate", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0096": ExperimentSceneConfig(template: "extraction", phenomenon: "colorChange", colorStart: 0x92400E, colorEnd: 0x9333EA, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0097": ExperimentSceneConfig(template: "gasPrep", phenomenon: "crystals", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "气体分子沿导管流动", paramName: "温度", paramUnit: "℃", paramMin: 20, paramMax: 120, paramDefault: 60),
        "exp-0098": ExperimentSceneConfig(template: "equilibrium", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "正、逆反应粒子动态平衡", paramName: "温度", paramUnit: "℃", paramMin: 0, paramMax: 100, paramDefault: 25),
        "exp-0099": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0100": ExperimentSceneConfig(template: "electrolysis", phenomenon: "bubbles", colorStart: 0x2563EB, colorEnd: 0x0EA5E9, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0101": ExperimentSceneConfig(template: "galvanic", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "e⁻ 电子流 · 阳离子/阴离子迁移", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0102": ExperimentSceneConfig(template: "electrolysis", phenomenon: "bubbles", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "阳离子→阴极 · 阴离子→阳极", paramName: "电压 / 电极电势", paramUnit: "V", paramMin: 0.2, paramMax: 3.0, paramDefault: 1.5),
        "exp-0103": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x334155, colorEnd: 0x0EA5E9, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0104": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0105": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0106": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0107": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0108": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0109": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0110": ExperimentSceneConfig(template: "model", phenomenon: "colorChange", colorStart: 0x14B8A6, colorEnd: 0x0EA5E9, particleLabel: "原子/离子空间排布", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
        "exp-0111": ExperimentSceneConfig(template: "testTube", phenomenon: "colorChange", colorStart: 0x2563EB, colorEnd: 0xF59E0B, particleLabel: "反应粒子碰撞与转化", paramName: "试剂用量", paramUnit: "mL", paramMin: 0, paramMax: 30, paramDefault: 12),
    ]
    static var coveredCount: Int { configs.count }
}