import SwiftUI
import SceneKit
import UIKit

// MARK: - 立体周期表 · 真 3D 机械键盘展厅（原创实现）
//
// 背景：上一版 Canvas 2.5D 等距柱被真机批评为「没有机械键盘式立体感、
// 色调质感不高级、PPT 式偷懒」。本文件用 SceneKit 真 3D 重做，仅替换
// AtomHallView 的「立体表」模式，原子舞台（电子层/电子云/轨道）不动。
//
// 几何：118 个元素 = 118 根「键帽柱」。每根由两件共享几何拼成——
//   · 柱身：圆角矩形截面向上收分的锥台（单位高，scale.y 编码指标），
//     侧壁贴一张共享竖向渐变图 × 分类色 multiply，深蓝金属渐变；
//   · 键帽头：固定高度的倒角键帽（裙边外扩 → 侧壁内收 → 倒角 →
//     顶面微凹碟面），顶面贴图集（atlas）一格：序数/符号/中文名 +
//     分类色发光描边。键帽头不随柱高拉伸，倒角比例恒定，是机械
//     键盘质感的关键（整柱等比拉伸会把倒角拉成斜坡）。
// 贴图：全部 118 格顶面拼进一张 2048×1024 图集（16×8 格、每格
//   128px），每元素只克隆一份材质改 contentsTransform 取格，不产生
//   118 张独立贴图；几何只建 2 份（柱身/键帽头）全场共享。
// 光影：PBR 材质（metalness/roughness/clearCoat）+ IBL 环境图
//   （Textures3D/environment_lab.png，缺失回退环境光）+ 唯一方向光
//   阴影（≤1024，采样 8）+ 冷色补光/轮廓光 + HDR/Bloom（随画质档）
//   + 雾效 + SCNFloor 地面反射（均衡/精细档开，流畅/低功耗/发烫关）。
// 性能封顶（降档明说）：帧率 min(RenderSettings.effectiveFPS, 60)，
//   低功耗/发烫自动 30fps；MSAA ≤2x，低功耗/发烫关；阴影图
//   1024（低 LOD 768），低功耗/严重发烫关阴影；地面反射仅
//   均衡/精细且未发烫时开。静止（无自转/惯性/动画）时停渲染循环，
//   离屏 dismantle 释放场景与图集，不后台空转、不常驻内存。
// 外观：展厅是深蓝舞台卡（与实验 3D 舞台同规矩），页面 chrome 与
//   外观三档（跟随系统/浅色/深色）不受影响，不全局锁暗。周期表
//   默认竖屏、横屏仅显式按钮的既有逻辑在 PeriodicTableView，未动。
// 数据：柱高五指标——最外层电子数（AtomConfig）、相对原子质量
//   （chem-data mass，对数压缩）、第一电离能/电负性/原子半径
//   （PeriodicTrendData，与周期表递变色阶同一数据源，0 = 无可靠
//   数据）。缺失元素柱高压到最低档并灰显，读数显示「无可靠数据」，
//   不填假数。

// MARK: 柱高指标

enum SkylineMetric3D: String, CaseIterable {
    case outermost = "最外层电子数"
    case ionization = "第一电离能"
    case electronegativity = "电负性"
    case radius = "原子半径"
    case mass = "相对原子质量"

    var unit: String {
        switch self {
        case .outermost: return "个"
        case .ionization: return "kJ·mol⁻¹"
        case .electronegativity: return "（鲍林）"
        case .radius: return "pm"
        case .mass: return ""
        }
    }

    /// 原始值；nil = 无可靠数据（不填假数）。
    func value(for e: ElementItem) -> Double? {
        switch self {
        case .outermost:
            return Double(AtomConfig.outermostCount(z: e.z))
        case .ionization:
            return PeriodicTrendData.value(PeriodicTrendData.ionization, z: e.z)
        case .electronegativity:
            return PeriodicTrendData.value(PeriodicTrendData.electronegativity, z: e.z)
        case .radius:
            return PeriodicTrendData.value(PeriodicTrendData.radius, z: e.z)
        case .mass:
            return e.mass > 0 ? e.mass : nil
        }
    }

    /// 归一化前的变换：质量跨度 1…294 用对数，电离能用平方根压缩，
    /// 避免个别极值把其余柱压成一排矮桩。
    func transformed(_ v: Double) -> Double {
        switch self {
        case .mass: return log10(max(v, 1))
        case .ionization: return sqrt(max(v, 0))
        default: return v
        }
    }

    func format(_ v: Double) -> String {
        switch self {
        case .outermost: return "\(Int(v)) 个"
        case .ionization: return "\(Int(v.rounded())) kJ·mol⁻¹"
        case .electronegativity: return String(format: "%.2f（鲍林）", v)
        case .radius: return "\(Int(v.rounded())) pm"
        case .mass: return String(format: "%.3f", v)
        }
    }

    var note: String {
        switch self {
        case .outermost:
            return "柱高 = 最外层电子数：主族等于族序数，稀有气体为 8（He 为 2）；同周期自左向右阶梯升高。"
        case .ionization:
            return "柱高 = 第一电离能：同周期总体升高，但 ⅡA>ⅢA、ⅤA>ⅥA 有反常（金色弧线标注 Be>B、Mg>Al、N>O、P>S）——全满/半满亚层更稳定。He 最高。"
        case .electronegativity:
            return "柱高 = 鲍林电负性：同周期自左向右升高、同主族自上而下降低，F 最高（3.98）；稀有气体无可靠数值，灰显压低。Pm、Eu、Tb、Yb 与 103 号以后共 19 个元素的电负性为估算值，只看趋势、勿当实测值记。"
        case .radius:
            return "柱高 = 经验原子半径（pm）：同周期自左向右减小、同主族自上而下增大；超重元素多无可靠数值，灰显压低。"
        case .mass:
            return "柱高按相对原子质量的对数压缩显示（避免重元素柱过高遮挡全表），读数仍为真实相对原子质量。"
        }
    }
}

// MARK: 分类配色（深蓝基调 + 分类色描边/柱身，不用彩虹平涂）

enum SkylinePalette {
    /// (描边辉光色, 柱身 multiply 色, 顶面底色混入色)
    static func colors(for e: ElementItem) -> (glow: UInt32, stem: UInt32, top: UInt32) {
        if (57...71).contains(e.z) { return (0xE879F9, 0x6D28D9, 0x3B1163) }  // 镧系 紫品红
        if (89...103).contains(e.z) { return (0xF472B6, 0x9D2463, 0x4A1030) } // 锕系 玫红
        let group = e.group >= 1 && e.group <= 18
            ? e.group : BuiltinElements.group(forZ: e.z)
        if e.z == 1 { return (0x7DD3FC, 0x1D4ED8, 0x0B2447) }                // 氢 天蓝
        switch group {
        case 1: return (0xFB923C, 0x9A3412, 0x431407)                        // 碱金属 橙铜
        case 2: return (0xFBBF24, 0x92400E, 0x451A03)                        // 碱土金属 琥珀
        case 3...10: return (0x60A5FA, 0x1E40AF, 0x0A1F44)                   // 过渡金属 钢蓝
        case 11, 12: return (0x2DD4BF, 0x0F766E, 0x042F2E)                   // ds 区 青绿
        case 17: return (0x4ADE80, 0x15803D, 0x052E16)                       // 卤素 绿
        case 18: return (0xC4B5FD, 0x6D28D9, 0x2E1065)                       // 稀有气体 薰衣草紫
        default:
            if [5, 14, 32, 33, 51, 52].contains(e.z) {
                return (0xA78BFA, 0x5B21B6, 0x2A0A4A)                         // 类金属 紫
            }
            return (0x38BDF8, 0x0369A1, 0x082F49)                             // p 区非金属/主族 天青
        }
    }

    static let gold: UInt32 = 0xF5C542
    static let missingStem: UInt32 = 0x334155
}

// MARK: - SwiftUI 容器（指标切换 / 控制条 / 读数）

struct PeriodicSkylineStage: View {
    let elements: [ElementItem]
    @Binding var selectedZ: Int
    /// 回到原子舞台（电子层）查看当前元素。
    let onOpenAtom: () -> Void

    @State private var metric: SkylineMetric3D = .outermost
    // 默认不自转：键帽字母在默认视角正向可读（2026-12-16 真机
    // 反馈字母倒置错乱，自转半圈字母必然倒置）；点「自动旋转」才转。
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var autoRotate = false
    @State private var showArcs = true
    @State private var resetToken = 0

    private var pool: [ElementItem] {
        elements.count >= 118 ? elements : BuiltinElements.all
    }
    private var selected: ElementItem {
        pool.first { $0.z == selectedZ } ?? pool[min(max(selectedZ - 1, 0), pool.count - 1)]
    }
    private var missingCount: Int {
        pool.filter { metric.value(for: $0) == nil }.count
    }

    var body: some View {
        VStack(spacing: 10) {
            metricChips
            ZStack(alignment: .topLeading) {
                SkylineSceneView(elements: pool,
                                 metric: metric,
                                 selectedZ: selectedZ,
                                 autoRotate: autoRotate,
                                 showArcs: showArcs,
                                 resetToken: resetToken,
                                 onSelect: { z in
                                     withAnimation(.spring(response: 0.35,
                                                           dampingFraction: 0.85)) {
                                         selectedZ = z
                                     }
                                 },
                                 onOpenAtom: onOpenAtom)
                    .frame(height: sizeClass == .regular ? 640 : 460)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.white.opacity(0.14), lineWidth: 1))
                titleBadge.padding(12)
            }
            controlBar
            readoutCard
            Text(metric.note
                 + (missingCount > 0 ? " 本指标 \(missingCount) 个元素无可靠数据，已灰显压低、不填假数。" : "")
                 + " 拖动 360° 旋转（俯仰 ±80°、带惯性，拖动后自动旋转暂停、复位恢复）、捏合缩放，点键帽选中并升起，双击或点「看原子结构」回电子层舞台。")
                .font(.footnote).foregroundStyle(.secondary).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(qualityNote)
                .font(.caption2).foregroundStyle(.tertiary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var titleBadge: some View {
        HStack(spacing: 8) {
            Text(selected.symbol)
                .font(.system(size: 26, weight: .bold, design: .rounded))
            VStack(alignment: .leading, spacing: 0) {
                Text("\(selected.z) 号 · \(selected.name)")
                    .font(.subheadline.weight(.bold))
                Text("立体周期表 · \(metric.rawValue)")
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.75))
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.35), in: Capsule())
        .allowsHitTesting(false)
        // 大字体封顶：徽章是舞台浮层，AX 档不许膨胀遮挡 3D（截图关实测）
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private var metricChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SkylineMetric3D.allCases, id: \.self) { item in
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            metric = item
                        }
                    } label: {
                        Text(item.rawValue)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(metric == item ? Color.white : Color.primary)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .background(metric == item
                                        ? AnyShapeStyle(Theme.heroGradient)
                                        : AnyShapeStyle(Theme.card),
                                        in: Capsule())
                            .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: 1))
                    }
                    .buttonStyle(PressableStyle(scale: 0.94))
                    .accessibilityLabel("柱高指标 \(item.rawValue)")
                    .accessibilityAddTraits(metric == item ? [.isSelected] : [])
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 2)
        }
    }

    private var controlBar: some View {
        HStack(spacing: 10) {
            Button {
                autoRotate.toggle()
            } label: {
                Label(autoRotate ? "暂停旋转" : "自动旋转",
                      systemImage: autoRotate ? "pause.fill" : "play.fill")
                    .font(.subheadline.weight(.bold))
                    .frame(minHeight: 44)
            }
            .accessibilityLabel(autoRotate ? "暂停自动旋转" : "开始自动旋转")
            Button {
                resetToken += 1
            } label: {
                Label("复位视角", systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.bold))
                    .frame(minHeight: 44)
            }
            if metric == .ionization {
                Toggle(isOn: $showArcs) {
                    Label("反常弧线", systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                        .font(.subheadline.weight(.bold))
                }
                .toggleStyle(.switch)
                .fixedSize()
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .background(Color(red: 0.03, green: 0.07, blue: 0.16),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var readoutCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(selected.symbol) · \(selected.name)（\(selected.z) 号）")
                    .font(.headline)
                Text(positionText)
                    .font(.caption).foregroundStyle(.secondary)
                Text(valueText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.teal)
            }
            Spacer(minLength: 0)
            Button(action: onOpenAtom) {
                Label("看原子结构", systemImage: "atom")
                    .font(.subheadline.weight(.bold))
                    .frame(minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel("回到电子层舞台查看\(selected.name)原子结构")
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(Theme.cardStroke, lineWidth: 1))
    }

    private var positionText: String {
        if (57...71).contains(selected.z) { return "第六周期 · 镧系（f 区）" }
        if (89...103).contains(selected.z) { return "第七周期 · 锕系（f 区）" }
        let period = BuiltinElements.period(forZ: selected.z)
        let group = BuiltinElements.group(forZ: selected.z)
        return "第 \(period) 周期 · \(PeriodicTableView.groupLabel(group)) 族 · \(selected.category)"
    }

    private var valueText: String {
        if let v = metric.value(for: selected) {
            return "\(metric.rawValue)：\(metric.format(v))"
        }
        return "\(metric.rawValue)：无可靠数据"
    }

    /// 降档明说：当前画质档下阴影/反射/抗锯齿/帧率的实际取值。
    private var qualityNote: String {
        let r = RenderSettings.shared
        let shadow = r.effectiveShadows
            ? "阴影 \(Int(min(r.shadowMapSize, 1024)))"
            : "阴影关（低功耗/发烫降档）"
        let reflection = SkylineQuality.reflectionEnabled
            ? "地面反射开" : "地面反射关（流畅/低功耗/发烫降档）"
        let aa = r.antialiasingCap >= 2 ? "MSAA 2x" : "抗锯齿关（降档）"
        return "渲染档位（\(r.quality.rawValue)）：\(r.effectiveFPS)fps 封顶 · \(aa) · \(shadow) · \(reflection)。"
            + (r.thermalNote.isEmpty ? "" : r.thermalNote)
    }
}

/// 与 RenderSettings 联动的降档判定（反射最吃填充率，单独门控）。
enum SkylineQuality {
    static var reflectionEnabled: Bool {
        let r = RenderSettings.shared
        guard r.effectiveShadows else { return false }
        switch r.quality {
        case .balanced, .fine: return true
        case .smooth, .lowPower: return false
        }
    }
}

// MARK: - 键帽几何（共享几何：柱身 1 份 + 键帽头 1 份，118 元素共用）

enum SkylineGeometry {
    /// 圆角矩形截面环：返回 (x, z, nx, nz) 序列（法线水平分量）。
    /// 每角 4 段圆弧 + 直边端点，环点数恒定，不同环可直接连三角带。
    static func roundedRing(half: Double, corner: Double)
        -> [(x: Double, z: Double, nx: Double, nz: Double)] {
        let c = half - corner
        let centers: [(Double, Double, Double)] = [
            (c, c, 0), (-c, c, Double.pi / 2),
            (-c, -c, Double.pi), (c, -c, 3 * Double.pi / 2),
        ]
        var pts: [(Double, Double, Double, Double)] = []
        for (cx, cz, start) in centers {
            for i in 0...4 {
                let a = start + Double(i) / 4 * Double.pi / 2
                let nx = cos(a), nz = sin(a)
                pts.append((cx + corner * nx, cz + corner * nz, nx, nz))
            }
        }
        return pts
    }

    /// 由截面环序列扫掠成几何。rings: (y, half, corner, 法线倾斜)；
    /// 法线倾斜 = 法线 y 分量权重（倒角面向上、碟面朝上、侧壁水平）。
    /// uvMode: .side 竖向渐变（u 沿周长、v 沿高）；.top 顶面贴图
    /// （u/v 由 x/z 映射，符号朝向观看者可读）。
    enum UVMode { case side, top }
    static func sweepData(rings: [(y: Double, half: Double, corner: Double, tilt: Double)],
                          uvMode: UVMode, topHalf: Double = 0.252,
                          capCenterY: Double? = nil)
        -> (vertices: [SCNVector3], normals: [SCNVector3],
            uvs: [CGPoint], indices: [UInt32]) {
        var vertices: [SCNVector3] = []
        var normals: [SCNVector3] = []
        var uvs: [CGPoint] = []
        var ringStart: [Int] = []
        for ring in rings {
            ringStart.append(vertices.count)
            let pts = roundedRing(half: ring.half, corner: ring.corner)
            for (i, p) in pts.enumerated() {
                vertices.append(v3(p.x, ring.y, p.z))
                let len = max(hypot(1, ring.tilt), 1e-9)
                normals.append(v3(p.nx / len, ring.tilt / len, p.nz / len))
                switch uvMode {
                case .side:
                    uvs.append(CGPoint(x: CGFloat(i) / CGFloat(pts.count),
                                       y: CGFloat(ring.y)))
                case .top:
                    // SceneKit 的 UIImage 纹理 v 原点在图顶（v=0 为
                    // 图顶行），默认相机在 +z 向 -z 看：纹理左缘须落
                    // x=-topHalf（u 随 x 增）、纹理顶缘须落远侧
                    // z=-topHalf（v 随 z 增），符号才正读。旧版
                    // u/v 双取负 = 旋转 180° 倒置（2026-12-17 真机
                    // 截图字母全倒）；更早 u 正 v 负 = 左右镜像。
                    uvs.append(CGPoint(
                        x: CGFloat(0.5 + p.x / (2 * topHalf)),
                        y: CGFloat(0.5 + p.z / (2 * topHalf))))
                }
            }
        }
        let perRing = roundedRing(half: 1, corner: 0.2).count
        var indices: [UInt32] = []
        for r in 0..<(rings.count - 1) {
            let a0 = ringStart[r], b0 = ringStart[r + 1]
            for i in 0..<perRing {
                let j = (i + 1) % perRing
                indices.append(contentsOf: [
                    UInt32(a0 + i), UInt32(b0 + i), UInt32(a0 + j),
                    UInt32(a0 + j), UInt32(b0 + i), UInt32(b0 + j),
                ])
            }
        }
        if let capY = capCenterY {
            // 碟面中心点扇形收口
            let centerIndex = vertices.count
            vertices.append(v3(0, capY, 0))
            normals.append(v3(0, 1, 0))
            uvs.append(CGPoint(x: 0.5, y: 0.5))
            let last = ringStart[rings.count - 1]
            for i in 0..<perRing {
                let j = (i + 1) % perRing
                indices.append(contentsOf: [
                    UInt32(last + i), UInt32(centerIndex), UInt32(last + j),
                ])
            }
        }
        return (vertices, normals, uvs, indices)
    }

    static func sweep(rings: [(y: Double, half: Double, corner: Double, tilt: Double)],
                      uvMode: UVMode, topHalf: Double = 0.252,
                      capCenterY: Double? = nil) -> SCNGeometry {
        let data = sweepData(rings: rings, uvMode: uvMode,
                             topHalf: topHalf, capCenterY: capCenterY)
        return SCNGeometry(
            sources: [SCNGeometrySource(vertices: data.vertices),
                      SCNGeometrySource(normals: data.normals),
                      SCNGeometrySource(textureCoordinates: data.uvs)],
            elements: [SCNGeometryElement(indices: data.indices,
                                          primitiveType: .triangles)])
    }

    /// 柱身：单位高锥台，底宽 0.48 → 顶宽 0.40，向上收分；
    /// scale.y 编码指标高度。顶部收进键帽裙边之下，不露接缝。
    static func stemGeometry() -> SCNGeometry {
        sweep(rings: [
            (y: 0.00, half: 0.245, corner: 0.050, tilt: -0.15),
            (y: 0.06, half: 0.242, corner: 0.050, tilt: 0.10),
            (y: 0.55, half: 0.222, corner: 0.046, tilt: 0.16),
            (y: 0.94, half: 0.205, corner: 0.042, tilt: 0.20),
            (y: 1.00, half: 0.200, corner: 0.040, tilt: 0.25),
        ], uvMode: .side)
    }

    /// 键帽头合并几何：侧面+倒角（材质 0）与碟面顶（材质 1）两个
    /// element 一次绘制，118 个键帽少 118 次 draw call。
    static func capGeometry() -> SCNGeometry {
        let side = sweepData(rings: [
            (y: 0.000, half: 0.282, corner: 0.055, tilt: -0.35),
            (y: 0.045, half: 0.300, corner: 0.065, tilt: 0.05),
            (y: 0.105, half: 0.294, corner: 0.062, tilt: 0.18),
            (y: 0.165, half: 0.270, corner: 0.056, tilt: 0.38),
            (y: 0.205, half: 0.252, corner: 0.050, tilt: 0.85),
            (y: 0.235, half: 0.232, corner: 0.046, tilt: 1.60),
        ], uvMode: .side)
        let top = sweepData(rings: [
            (y: 0.235, half: 0.232, corner: 0.046, tilt: 2.2),
            (y: 0.228, half: 0.192, corner: 0.040, tilt: 3.0),
            (y: 0.219, half: 0.138, corner: 0.034, tilt: 4.0),
            (y: 0.213, half: 0.078, corner: 0.028, tilt: 5.0),
        ], uvMode: .top, capCenterY: 0.210)
        let offset = UInt32(side.vertices.count)
        return SCNGeometry(
            sources: [SCNGeometrySource(vertices: side.vertices + top.vertices),
                      SCNGeometrySource(normals: side.normals + top.normals),
                      SCNGeometrySource(textureCoordinates: side.uvs + top.uvs)],
            elements: [
                SCNGeometryElement(indices: side.indices, primitiveType: .triangles),
                SCNGeometryElement(indices: top.indices.map { $0 + offset },
                                   primitiveType: .triangles),
            ])
    }

    /// 金色选中框：沿键帽顶缘的圆角矩形管线（复用 GeoCache.tube）。
    static func selectionFrameGeometry() -> SCNGeometry {
        let pts = roundedRing(half: 0.262, corner: 0.055)
            .map { Vec3(x: $0.x, y: 0, z: $0.z) }
        return GeoCache.tube(points: pts + [pts[0]], radius: 0.013,
                             radial: 10, smooth: false)
    }
}

// MARK: - 贴图生成（图集 / 渐变 / 背景 / 标签牌，全部程序化原创）

enum SkylineTextures {
    static let atlasCols = 16
    static let atlasRows = 8
    static let cellPx: CGFloat = 128

    /// 118 格顶面图集：深蓝碟面 + 分类色发光描边 + 序数/符号/中文名。
    /// 一张 2048×1024 纹理全场共享（约 8MB 显存），不逐元素建图。
    static func makeAtlas(elements: [ElementItem]) -> UIImage {
        let size = CGSize(width: CGFloat(atlasCols) * cellPx,
                          height: CGFloat(atlasRows) * cellPx)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setFillColor(uiColor(0x050B18).cgColor)
            cg.fill(CGRect(origin: .zero, size: size))
            for e in elements where e.z >= 1 && e.z <= 118 {
                let idx = e.z - 1
                let origin = CGPoint(x: CGFloat(idx % atlasCols) * cellPx,
                                     y: CGFloat(idx / atlasCols) * cellPx)
                drawCell(e, origin: origin, cg: cg)
            }
        }
    }

    private static func drawCell(_ e: ElementItem, origin: CGPoint, cg: CGContext) {
        let palette = SkylinePalette.colors(for: e)
        let cell = CGRect(origin: origin,
                          size: CGSize(width: cellPx, height: cellPx))
        let inset = cell.insetBy(dx: 3, dy: 3)
        let path = UIBezierPath(roundedRect: inset, cornerRadius: 18)
        // 碟面底：中心微亮、边缘压暗（凹面受光感）+ 分类色混入
        cg.saveGState()
        path.addClip()
        let base = uiColor(palette.top)
        let center = blend(base, with: uiColor(0x1E3A5F), ratio: 0.55)
        let colors = [center.cgColor, base.cgColor,
                      uiColor(0x030814).cgColor] as CFArray
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: colors, locations: [0, 0.62, 1]) {
            cg.drawRadialGradient(
                grad,
                startCenter: CGPoint(x: cell.midX, y: cell.midY - 8),
                startRadius: 4,
                endCenter: CGPoint(x: cell.midX, y: cell.midY),
                endRadius: cellPx * 0.72, options: [])
        }
        // 顶部高光带（倒角反光）
        cg.setFillColor(UIColor.white.withAlphaComponent(0.10).cgColor)
        cg.fill(CGRect(x: inset.minX, y: inset.minY,
                       width: inset.width, height: 16))
        cg.restoreGState()
        // 发光描边：外辉光 + 内实线
        let glow = uiColor(palette.glow)
        cg.setStrokeColor(glow.withAlphaComponent(0.35).cgColor)
        cg.setLineWidth(7)
        cg.addPath(UIBezierPath(roundedRect: inset.insetBy(dx: 2, dy: 2),
                                cornerRadius: 16).cgPath)
        cg.strokePath()
        cg.setStrokeColor(glow.cgColor)
        cg.setLineWidth(2.6)
        cg.addPath(UIBezierPath(roundedRect: inset.insetBy(dx: 3, dy: 3),
                                cornerRadius: 15).cgPath)
        cg.strokePath()
        // 文字：序数左上、符号居中、中文名底部；全部留边不裁切
        drawText("\(e.z)",
                 font: .systemFont(ofSize: 19, weight: .semibold),
                 color: glow.withAlphaComponent(0.95),
                 in: CGRect(x: cell.minX + 10, y: cell.minY + 7,
                            width: 44, height: 24),
                 alignment: .left)
        let symbolFontSize: CGFloat = e.symbol.count > 1 ? 52 : 60
        drawText(e.symbol,
                 font: .systemFont(ofSize: symbolFontSize, weight: .bold),
                 color: .white,
                 in: CGRect(x: cell.minX + 6, y: cell.minY + 26,
                            width: cellPx - 12, height: 66),
                 alignment: .center)
        drawText(e.name,
                 font: .systemFont(ofSize: 23, weight: .semibold),
                 color: UIColor.white.withAlphaComponent(0.88),
                 in: CGRect(x: cell.minX + 6, y: cell.maxY - 36,
                            width: cellPx - 12, height: 30),
                 alignment: .center)
    }

    static func drawText(_ text: String, font: UIFont, color: UIColor,
                         in rect: CGRect, alignment: NSTextAlignment) {
        let style = NSMutableParagraphStyle()
        style.alignment = alignment
        style.lineBreakMode = .byClipping
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font, .foregroundColor: color, .paragraphStyle: style,
        ]
        (text as NSString).draw(in: rect, withAttributes: attrs)
    }

    static func blend(_ a: UIColor, with b: UIColor, ratio: CGFloat) -> UIColor {
        var ar: CGFloat = 0, ag: CGFloat = 0, ab: CGFloat = 0, aa: CGFloat = 0
        var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0, ba: CGFloat = 0
        a.getRed(&ar, green: &ag, blue: &ab, alpha: &aa)
        b.getRed(&br, green: &bg, blue: &bb, alpha: &ba)
        return UIColor(red: ar + (br - ar) * ratio,
                       green: ag + (bg - ag) * ratio,
                       blue: ab + (bb - ab) * ratio, alpha: 1)
    }

    /// 柱身竖向渐变（白→灰，multiply 分类色后成深蓝金属渐变）：
    /// 底部暗、近键帽处亮，模拟展厅顶光。
    static func makeStemGradient() -> UIImage {
        let size = CGSize(width: 32, height: 256)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let colors = [uiColor(0x2A3444).cgColor,
                          uiColor(0x5B6B82).cgColor,
                          uiColor(0x9FB2C8).cgColor,
                          uiColor(0xD7E3F2).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: colors, locations: [0, 0.45, 0.82, 1]) {
                // 纹理 v=0 在图底：柱底对应图片底部
                cg.drawLinearGradient(grad,
                                      start: CGPoint(x: 0, y: size.height),
                                      end: CGPoint(x: 0, y: 0), options: [])
            }
        }
    }

    /// 展厅背景：深海蓝径向辉光 + 远景光带 + 星点（原创绘制）。
    static func makeBackdrop() -> UIImage {
        let size = CGSize(width: 1024, height: 1024)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let colors = [uiColor(0x0B2A52).cgColor,
                          uiColor(0x061831).cgColor,
                          uiColor(0x02060F).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: colors, locations: [0, 0.55, 1]) {
                cg.drawRadialGradient(
                    grad,
                    startCenter: CGPoint(x: size.width / 2, y: size.height * 0.42),
                    startRadius: 40,
                    endCenter: CGPoint(x: size.width / 2, y: size.height * 0.5),
                    endRadius: size.width * 0.78, options: [])
            }
            // 远景水平光带（展厅灯带倒影感）
            for (y, alpha) in [(0.30, 0.20), (0.38, 0.12), (0.66, 0.10)] {
                cg.setFillColor(uiColor(0x38BDF8).withAlphaComponent(CGFloat(alpha)).cgColor)
                cg.fill(CGRect(x: 0, y: size.height * CGFloat(y),
                               width: size.width, height: 2))
            }
            // 星点（确定性伪随机，不闪烁）
            var rng = AtomRNG(seed: 20261216)
            for _ in 0..<220 {
                let x = rng.next() * Double(size.width)
                let y = rng.next() * Double(size.height) * 0.75
                let r = 0.6 + rng.next() * 1.6
                cg.setFillColor(UIColor.white
                    .withAlphaComponent(CGFloat(0.10 + rng.next() * 0.4)).cgColor)
                cg.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
            }
        }
    }

    /// 选中元素浮牌 / 弧线标签（按需生成一张小图，旧图随节点释放）。
    static func makePlate(title: String, subtitle: String,
                          accent: UInt32) -> UIImage {
        let size = CGSize(width: 512, height: 168)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 4, dy: 4)
            let path = UIBezierPath(roundedRect: rect, cornerRadius: 34)
            cg.setFillColor(uiColor(0x04101F).withAlphaComponent(0.88).cgColor)
            cg.addPath(path.cgPath); cg.fillPath()
            cg.setStrokeColor(uiColor(accent).cgColor)
            cg.setLineWidth(4)
            cg.addPath(path.cgPath); cg.strokePath()
            drawText(title,
                     font: .systemFont(ofSize: 58, weight: .bold),
                     color: .white,
                     in: CGRect(x: 24, y: 22, width: size.width - 48, height: 74),
                     alignment: .center)
            drawText(subtitle,
                     font: .systemFont(ofSize: 40, weight: .semibold),
                     color: uiColor(accent),
                     in: CGRect(x: 24, y: 100, width: size.width - 48, height: 54),
                     alignment: .center)
        }
    }
}

// MARK: - SceneKit 场景（UIViewRepresentable + Coordinator）

struct SkylineSceneView: UIViewRepresentable {
    let elements: [ElementItem]
    let metric: SkylineMetric3D
    let selectedZ: Int
    let autoRotate: Bool
    let showArcs: Bool
    let resetToken: Int
    let onSelect: (Int) -> Void
    let onOpenAtom: () -> Void

    func makeCoordinator() -> SkylineCoordinator {
        SkylineCoordinator(elements: elements, onSelect: onSelect,
                           onOpenAtom: onOpenAtom)
    }

    func makeUIView(context: Context) -> SCNView {
        context.coordinator.makeView(metric: metric, selectedZ: selectedZ,
                                     autoRotate: autoRotate, showArcs: showArcs)
    }

    func updateUIView(_ view: SCNView, context: Context) {
        context.coordinator.linkScrollIfNeeded(view: view)
        if view.bounds.height > 1 {
            context.coordinator.adaptViewport(
                aspect: Double(view.bounds.width / view.bounds.height))
        }
        context.coordinator.update(metric: metric, selectedZ: selectedZ,
                                   autoRotate: autoRotate, showArcs: showArcs,
                                   resetToken: resetToken)
    }

    static func dismantleUIView(_ view: SCNView, coordinator: SkylineCoordinator) {
        coordinator.teardown(view: view)   // 离屏释放场景/图集/手势
    }
}

final class SkylineCoordinator: NSObject, SCNSceneRendererDelegate,
                                UIGestureRecognizerDelegate {
    private let elements: [ElementItem]
    private let onSelect: (Int) -> Void
    private let onOpenAtom: () -> Void

    private weak var scnView: SCNView?
    private var scene: SCNScene?
    private var world = SCNNode()          // 展台+键盘（自转对象）
    private var cameraNode = SCNNode()
    private var atlasImage: UIImage?

    private struct Column {
        var element: ElementItem
        var group: SCNNode
        var stem: SCNNode
        var cap: SCNNode
        var topMaterial: SCNMaterial
        var categoryStemMaterial: SCNMaterial
        var missingStemMaterial: SCNMaterial
        var x: Double
        var z: Double
        var height: Double = 0.4
    }
    private var columns: [Int: Column] = [:]
    private var selectionFrame: SCNNode?
    private var selectionPlate: SCNNode?
    private var arcsNode: SCNNode?

    private var metric: SkylineMetric3D = .outermost
    private var selectedZ = 26
    private var autoRotate = true
    private var showArcs = true
    private var lastResetToken = 0

    // 相机轨道状态（自研手势：惯性阻尼 + 边缘返回不抢）
    private var yaw: Double = -0.18
    private var pitch: Double = 0.72       // 俯角（弧度）
    private var distance: Double = 22.5
    private var yawVelocity: Double = 0
    private var pitchVelocity: Double = 0
    private var lastPanTranslation: CGPoint = .zero
    private var lastPinchScale: CGFloat = 1
    private var isDragging = false
    private var lastRenderTime: TimeInterval = 0
    private var idleStopGeneration = 0
    private var panRecognizer: UIPanGestureRecognizer?
    private var scrollLinked = false
    private var hallFadeNodes: [SCNNode] = []  // 俯仰到水平面以下淡出地面/展台
    private var autoRotateSuspended = false    // 用户拖动后暂停自转，复位恢复
    private var homeDistance = 22.5            // 按宽高比适配（见 adaptViewport）
    private var lastAspect = 0.0
    private var hasLaidOut = false

    // 俯仰 ±80°（旧版 0.18…1.25rad = 10°…72° 且只能在水平面
    // 以上，2026-12-16 真机反馈「很多角度扭不过来、受阻」）；
    // 水平 yaw 无钳制 360°；距极点留 10°，look(at:) 不翻转。
    private static let pitchRange = (-1.40, 1.40)
    private static let distanceRange = (10.0, 36.0)
    private static let homeYaw = -0.18
    private static let homePitch = 0.72

    init(elements: [ElementItem], onSelect: @escaping (Int) -> Void,
         onOpenAtom: @escaping () -> Void) {
        self.elements = elements
        self.onSelect = onSelect
        self.onOpenAtom = onOpenAtom
        super.init()
    }

    // MARK: 网格坐标（族列 1…18，周期行 1…7，镧锕系 9/10 行）

    private func gridPosition(_ e: ElementItem) -> (x: Double, z: Double) {
        let pitch = 0.64
        if (57...71).contains(e.z) {
            return ((Double(e.z - 54) - 9.5) * pitch, (9 - 5.5) * pitch + 0.35)
        }
        if (89...103).contains(e.z) {
            return ((Double(e.z - 86) - 9.5) * pitch, (10 - 5.5) * pitch + 0.35)
        }
        let group = e.group >= 1 && e.group <= 18
            ? e.group : BuiltinElements.group(forZ: e.z)
        let period = e.period >= 1 && e.period <= 7
            ? e.period : BuiltinElements.period(forZ: e.z)
        return ((Double(group) - 9.5) * pitch, (Double(period) - 5.5) * pitch)
    }

    private func height(for e: ElementItem, metric: SkylineMetric3D,
                        range: (min: Double, max: Double)) -> Double {
        guard let v = metric.value(for: e) else { return 0.22 }  // 缺失压低灰显
        let t = (metric.transformed(v) - range.min)
            / max(range.max - range.min, 1e-9)
        return 0.38 + 2.25 * pow(min(max(t, 0), 1), 0.85)
    }

    private func valueRange(metric: SkylineMetric3D) -> (min: Double, max: Double) {
        let values = elements.compactMap { metric.value(for: $0) }
            .map { metric.transformed($0) }
        return (values.min() ?? 0, values.max() ?? 1)
    }

    // MARK: 场景搭建

    func makeView(metric: SkylineMetric3D, selectedZ: Int,
                  autoRotate: Bool, showArcs: Bool) -> SCNView {
        self.metric = metric
        self.selectedZ = selectedZ
        self.autoRotate = autoRotate
        self.showArcs = showArcs

        let view = SCNView()
        view.backgroundColor = uiColor(0x02060F)
        view.autoenablesDefaultLighting = false
        view.allowsCameraControl = false   // 自研轨道手势（惯性/边缘避让）
        // 降档明说：MSAA ≤2x、60fps 封顶，均随 RenderSettings 降档
        view.antialiasingMode = RenderSettings.shared.antialiasingCap >= 2
            ? .multisampling2X : .none
        view.preferredFramesPerSecond = min(RenderSettings.shared.effectiveFPS, 60)
        view.isJitteringEnabled = false
        view.delegate = self
        scnView = view

        let scene = buildScene()
        self.scene = scene
        view.scene = scene
        view.pointOfView = cameraNode
        applyCamera(animated: false)
        applyMetric(animated: false)
        applySelection(animated: false)
        rebuildArcs()
        installGestures(on: view)
        view.isPlaying = true
        scheduleIdleStop()
        return view
    }

    private func buildScene() -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = SkylineTextures.makeBackdrop()
        scene.fogColor = uiColor(0x061831)
        scene.fogStartDistance = 26
        scene.fogEndDistance = 55
        scene.fogDensityExponent = 1.4
        if let env = Chem3D.environmentImage {
            scene.lightingEnvironment.contents = env
            scene.lightingEnvironment.intensity = 0.55
        }
        scene.rootNode.addChildNode(world)
        buildLights(into: scene)
        buildCamera(into: scene)
        buildHall()
        buildColumns()
        return scene
    }

    private func buildCamera(into scene: SCNScene) {
        let camera = SCNCamera()
        camera.fieldOfView = 40
        camera.zNear = 0.5
        camera.zFar = 90
        let hdr = RenderSettings.shared.hdrEnabled
        camera.wantsHDR = hdr
        camera.exposureOffset = -0.15
        camera.minimumExposure = -0.7
        camera.maximumExposure = 1.2
        camera.bloomIntensity = hdr ? 0.38 : 0
        camera.bloomThreshold = 0.72
        camera.bloomBlurRadius = 6
        camera.vignettingIntensity = 0.42
        camera.vignettingPower = 0.7
        cameraNode.camera = camera
        scene.rootNode.addChildNode(cameraNode)
    }

    private func buildLights(into scene: SCNScene) {
        // 主光：暖白方向光，唯一投影光（阴影图 ≤1024、采样 8 封顶）
        let key = SCNLight()
        key.type = .directional
        key.intensity = 1150
        key.color = uiColor(0xFFF2DF)
        key.castsShadow = RenderSettings.shared.effectiveShadows
        key.shadowMode = .deferred
        let shadowSize = min(RenderSettings.shared.shadowMapSize, 1024)
        key.shadowMapSize = CGSize(width: shadowSize, height: shadowSize)
        key.shadowRadius = 6
        key.shadowBias = 0.004
        key.shadowSampleCount = 8
        key.shadowColor = UIColor(white: 0, alpha: 0.55)
        key.orthographicScale = 9.5
        key.zNear = 2
        key.zFar = 45
        let keyNode = SCNNode()
        keyNode.light = key
        keyNode.position = v3(7, 14, 6)
        keyNode.look(at: v3(0, 0, 0.4))
        scene.rootNode.addChildNode(keyNode)

        // 冷色补光（无阴影）+ 背后轮廓光（勾键帽倒角边）
        let fill = SCNLight()
        fill.type = .directional
        fill.intensity = 380
        fill.color = uiColor(0x7DD3FC)
        let fillNode = SCNNode()
        fillNode.light = fill
        fillNode.position = v3(-9, 6, 8)
        fillNode.look(at: v3(0, 0, 0))
        scene.rootNode.addChildNode(fillNode)

        let rim = SCNLight()
        rim.type = .directional
        rim.intensity = 620
        rim.color = uiColor(0x38BDF8)
        let rimNode = SCNNode()
        rimNode.light = rim
        rimNode.position = v3(-4, 8, -12)
        rimNode.look(at: v3(0, 0.6, 0))
        scene.rootNode.addChildNode(rimNode)

        // 无 IBL 时环境光兜底，避免 PBR 全黑
        if Chem3D.environmentImage == nil {
            let amb = SCNLight()
            amb.type = .ambient
            amb.intensity = 260
            amb.color = uiColor(0xCFE8FF)
            let ambNode = SCNNode()
            ambNode.light = amb
            scene.rootNode.addChildNode(ambNode)
        }
    }

    /// 蓝色科技展厅：反射地面 + 椭圆展台 + 键盘底座托盘 + 灯带/光柱。
    private func buildHall() {
        // 反射地面（均衡/精细档开；流畅/低功耗/发烫关，降档明说）
        let floor = SCNFloor()
        floor.reflectivity = SkylineQuality.reflectionEnabled ? 0.16 : 0
        floor.reflectionFalloffStart = 2
        floor.reflectionFalloffEnd = 16
        let floorMat = SCNMaterial()
        floorMat.lightingModel = .physicallyBased
        floorMat.diffuse.contents = uiColor(0x04101F)
        floorMat.roughness.contents = 0.32
        floorMat.metalness.contents = 0.55
        floor.firstMaterial = floorMat
        let floorNode = SCNNode(geometry: floor)
        floorNode.position = v3(0, -0.62, 0)
        floorNode.castsShadow = false
        world.addChildNode(floorNode)
        hallFadeNodes.append(floorNode)

        // 椭圆展台圆盘 + 青色光圈
        let plinthMat = pbrMaterial(hex: 0x0A1E38, roughness: 0.28, metalness: 0.72)
        let plinth = SCNCylinder(radius: 8.6, height: 0.42)
        plinth.radialSegmentCount = 72
        let plinthNode = SCNNode(geometry: plinth)
        plinth.firstMaterial = plinthMat
        plinthNode.position = v3(0, -0.41, 0.35)
        plinthNode.scale = v3(1, 1, 0.60)
        plinthNode.castsShadow = false
        world.addChildNode(plinthNode)
        hallFadeNodes.append(plinthNode)

        let ringMat = emissiveMaterial(hex: 0x22D3EE, intensity: 1.5)
        let ring = SCNTorus(ringRadius: 8.6, pipeRadius: 0.035)
        ring.ringSegmentCount = 96
        ring.pipeSegmentCount = 10
        ring.firstMaterial = ringMat
        let ringNode = SCNNode(geometry: ring)
        ringNode.position = v3(0, -0.20, 0.35)
        // torus 本地环面为 XY：本地 y 缩放经 x 轴旋转后成世界 z 椭圆
        ringNode.scale = v3(1, 0.60, 1)
        ringNode.eulerAngles = v3(Double.pi / 2, 0, 0)
        ringNode.castsShadow = false
        world.addChildNode(ringNode)
        hallFadeNodes.append(ringNode)

        // 键盘底座托盘（深蓝金属机身，键帽柱立于其上）
        let trayMat = pbrMaterial(hex: 0x0D2242, roughness: 0.34, metalness: 0.68)
        trayMat.clearCoat.contents = 0.7
        trayMat.clearCoatRoughness.contents = 0.18
        let tray = SCNBox(width: 12.35, height: 0.34, length: 7.55,
                          chamferRadius: 0.10)
        tray.firstMaterial = trayMat
        let trayNode = SCNNode(geometry: tray)
        trayNode.position = v3(0, -0.17, 0.35)
        trayNode.castsShadow = false
        world.addChildNode(trayNode)

        // 托盘顶面内凹面板（键区下沉感）+ 四边发光描边
        let deckMat = pbrMaterial(hex: 0x081831, roughness: 0.42, metalness: 0.60)
        let deck = SCNBox(width: 11.95, height: 0.06, length: 7.15,
                          chamferRadius: 0.05)
        deck.firstMaterial = deckMat
        let deckNode = SCNNode(geometry: deck)
        deckNode.position = v3(0, 0.015, 0.35)
        deckNode.castsShadow = false
        world.addChildNode(deckNode)
        addGlowFrame(width: 12.35, length: 7.55, y: 0.005, z: 0.35,
                     hex: 0x0EA5E9, intensity: 1.1)

        // 背景光带：三道弧形灯带 + 两侧光柱（展厅纵深）
        for (radius, y, alpha) in [(11.5, 3.4, 1.0), (12.6, 4.6, 0.7), (13.8, 5.9, 0.45)] {
            let band = SCNTorus(ringRadius: CGFloat(radius), pipeRadius: 0.045)
            band.ringSegmentCount = 96
            band.pipeSegmentCount = 8
            band.firstMaterial = emissiveMaterial(
                hex: 0x2563EB, intensity: CGFloat(1.15 * alpha))
            let bandNode = SCNNode(geometry: band)
            bandNode.position = v3(0, y - radius, 0.35)
            bandNode.castsShadow = false
            world.addChildNode(bandNode)
        }
        for side in [-1.0, 1.0] {
            let pillar = SCNBox(width: 0.14, height: 6.4, length: 0.14,
                                chamferRadius: 0.04)
            pillar.firstMaterial = emissiveMaterial(hex: 0x22D3EE, intensity: 1.25)
            let pillarNode = SCNNode(geometry: pillar)
            pillarNode.position = v3(side * 7.6, 2.6, -3.6)
            pillarNode.castsShadow = false
            world.addChildNode(pillarNode)
        }
    }

    private func addGlowFrame(width: Double, length: Double, y: Double,
                              z: Double, hex: UInt32, intensity: CGFloat) {
        let hw = width / 2, hl = length / 2
        let corners = [Vec3(x: -hw, y: y, z: z - hl), Vec3(x: hw, y: y, z: z - hl),
                       Vec3(x: hw, y: y, z: z + hl), Vec3(x: -hw, y: y, z: z + hl)]
        let geo = GeoCache.tube(points: corners + [corners[0]], radius: 0.022,
                                radial: 8, smooth: false)
        let node = SCNNode(geometry: GeoCache.withMaterial(
            geo, emissiveMaterial(hex: hex, intensity: intensity)))
        node.castsShadow = false
        world.addChildNode(node)
    }

    private func pbrMaterial(hex: UInt32, roughness: CGFloat,
                             metalness: CGFloat) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = uiColor(hex)
        m.roughness.contents = roughness
        m.metalness.contents = metalness
        m.readsFromDepthBuffer = true
        m.writesToDepthBuffer = true
        if let env = Chem3D.environmentImage {
            m.reflective.contents = env
            m.reflective.intensity = 0.45
        }
        return m
    }

    private func emissiveMaterial(hex: UInt32, intensity: CGFloat) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = uiColor(hex)
        m.emission.contents = uiColor(hex)
        m.emission.intensity = intensity
        m.roughness.contents = 0.35
        m.metalness.contents = 0.1
        return m
    }

    /// 118 根键帽柱：共享几何 + 图集材质克隆 + 分类柱身材质。
    private func buildColumns() {
        let atlas = SkylineTextures.makeAtlas(elements: elements)
        atlasImage = atlas
        let gradient = SkylineTextures.makeStemGradient()
        let stemGeo = SkylineGeometry.stemGeometry()
        let capGeo = SkylineGeometry.capGeometry()

        var stemMaterials: [UInt32: SCNMaterial] = [:]
        func stemMaterial(hex: UInt32) -> SCNMaterial {
            if let cached = stemMaterials[hex] { return cached }
            let m = SCNMaterial()
            m.lightingModel = .physicallyBased
            m.diffuse.contents = gradient
            m.multiply.contents = uiColor(hex)
            m.roughness.contents = 0.36
            m.metalness.contents = 0.66
            m.clearCoat.contents = 0.55
            m.clearCoatRoughness.contents = 0.22
            m.isDoubleSided = true
            if let env = Chem3D.environmentImage {
                m.reflective.contents = env
                m.reflective.intensity = 0.5
            }
            stemMaterials[hex] = m
            return m
        }
        let missingMaterial = stemMaterial(hex: SkylinePalette.missingStem)

        for e in elements where e.z >= 1 && e.z <= 118 {
            let palette = SkylinePalette.colors(for: e)
            let pos = gridPosition(e)
            let group = SCNNode()
            group.name = "skyline_\(e.z)"
            group.position = v3(pos.x, 0.045, pos.z)
            world.addChildNode(group)

            let categoryStem = stemMaterial(hex: palette.stem)
            let stem = SCNNode(geometry: stemGeo)
            stem.geometry = (stemGeo.copy() as? SCNGeometry) ?? stemGeo
            stem.geometry?.firstMaterial = categoryStem
            stem.name = "skyline_\(e.z)"
            stem.castsShadow = true
            group.addChildNode(stem)

            // 键帽头 = 倒角侧面（分类深蓝金属）+ 碟面顶（图集一格）
            let capSideMat = pbrMaterial(hex: palette.top,
                                         roughness: 0.30, metalness: 0.62)
            capSideMat.clearCoat.contents = 0.8
            capSideMat.clearCoatRoughness.contents = 0.14
            capSideMat.isDoubleSided = true
            capSideMat.emission.contents = uiColor(palette.glow)
            capSideMat.emission.intensity = 0.10

            let topMat = SCNMaterial()
            topMat.lightingModel = .physicallyBased
            topMat.diffuse.contents = atlas
            topMat.emission.contents = atlas
            topMat.emission.intensity = 0.52
            topMat.roughness.contents = 0.34
            topMat.metalness.contents = 0.35
            topMat.clearCoat.contents = 0.85
            topMat.clearCoatRoughness.contents = 0.12
            topMat.isDoubleSided = true
            let idx = e.z - 1
            let cellW = 1.0 / CGFloat(SkylineTextures.atlasCols)
            let cellH = 1.0 / CGFloat(SkylineTextures.atlasRows)
            // 图集行 0 在图顶，且 SceneKit UIImage 纹理 v 原点
            // 同在图顶：v 偏移 = 行号 * cellH，不翻转。旧版按
            // v 原点在图底翻转，实际采样行 = 7-行（Fe 位贴 Sg、
            // Ac 位贴 Nb，镜像到图集空格的键帽全黑），即真机
            // 「字母与位置毫不相关」的根因（2026-12-17）。
            let transform = SCNMatrix4MakeTranslation(
                Float(CGFloat(idx % SkylineTextures.atlasCols) * cellW),
                Float(CGFloat(idx / SkylineTextures.atlasCols) * cellH), 0)
            let scaled = SCNMatrix4Scale(transform, Float(cellW),
                                         Float(cellH), 1)
            topMat.diffuse.contentsTransform = scaled
            topMat.emission.contentsTransform = scaled
            for prop in [topMat.diffuse, topMat.emission] {
                prop.wrapS = .clamp
                prop.wrapT = .clamp
                prop.mipFilter = .linear
                prop.minificationFilter = .linear
                prop.magnificationFilter = .linear
            }

            let cap = SCNNode(geometry: capGeo)
            cap.geometry = (capGeo.copy() as? SCNGeometry) ?? capGeo
            cap.geometry?.materials = [capSideMat, topMat]
            cap.name = "skyline_\(e.z)"
            cap.castsShadow = true
            group.addChildNode(cap)

            columns[e.z] = Column(element: e, group: group, stem: stem,
                                  cap: cap, topMaterial: topMat,
                                  categoryStemMaterial: categoryStem,
                                  missingStemMaterial: missingMaterial,
                                  x: pos.x, z: pos.z)
        }
    }

    // MARK: 状态更新

    func update(metric: SkylineMetric3D, selectedZ: Int, autoRotate: Bool,
                showArcs: Bool, resetToken: Int) {
        let metricChanged = metric != self.metric
        let selectionChanged = selectedZ != self.selectedZ
        let arcsChanged = showArcs != self.showArcs
        self.metric = metric
        self.selectedZ = selectedZ
        self.autoRotate = autoRotate
        self.showArcs = showArcs
        if metricChanged {
            applyMetric(animated: true)
            rebuildArcs()
            applySelection(animated: true)   // 选中框/浮牌随新柱高移位
        } else if selectionChanged {
            applySelection(animated: true)
        }
        if arcsChanged && !metricChanged { rebuildArcs() }
        var resetChanged = false
        if resetToken != lastResetToken {
            lastResetToken = resetToken
            resetCamera()
            resetChanged = true
        }
        // 无变化的 SwiftUI 重渲染不唤醒渲染循环（防滚动页面时空转）
        if metricChanged || selectionChanged || arcsChanged || resetChanged
            || (autoRotate && !autoRotateSuspended) {
            wake()
            scheduleIdleStop()
        }
    }

    private func applyMetric(animated: Bool) {
        let range = valueRange(metric: metric)
        let apply = {
            for (z, var column) in Array(self.columns) {
                let h = self.height(for: column.element,
                                    metric: self.metric, range: range)
                column.height = h
                self.columns[z] = column
                column.stem.scale = v3(1, h, 1)
                column.cap.position = v3(0, h - 0.055, 0)
                let missing = self.metric.value(for: column.element) == nil
                column.stem.geometry?.firstMaterial = missing
                    ? column.missingStemMaterial : column.categoryStemMaterial
                column.topMaterial.multiply.contents = missing
                    ? uiColor(0x8A94A6) : UIColor.white
                column.topMaterial.emission.intensity = missing ? 0.22 : 0.52
            }
        }
        if animated {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.75
            SCNTransaction.animationTimingFunction =
                CAMediaTimingFunction(name: .easeInEaseOut)
            apply()
            SCNTransaction.commit()
        } else {
            apply()
        }
    }

    /// 选中：整柱升起 + 金色顶缘框 + 浮牌读数 + 顶面增辉；旧选中落回。
    private func applySelection(animated: Bool) {
        if selectionFrame == nil {
            let frame = SCNNode(geometry: SkylineGeometry.selectionFrameGeometry())
            frame.geometry?.firstMaterial = emissiveMaterial(
                hex: SkylinePalette.gold, intensity: 1.9)
            frame.castsShadow = false
            world.addChildNode(frame)
            selectionFrame = frame
        }
        guard let column = columns[selectedZ] else { return }
        let e = column.element
        let lift = 0.34
        let apply = {
            for (z, col) in self.columns {
                col.group.position.y = Float(0.045 + (z == self.selectedZ ? lift : 0))
                col.topMaterial.emission.intensity =
                    z == self.selectedZ ? 0.95
                    : (self.metric.value(for: col.element) == nil ? 0.22 : 0.52)
            }
            self.selectionFrame?.position = v3(
                column.x, 0.045 + lift + column.height - 0.055 + 0.238, column.z)
        }
        if animated {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.5
            SCNTransaction.animationTimingFunction =
                CAMediaTimingFunction(name: .easeOut)
            apply()
            SCNTransaction.commit()
        } else {
            apply()
        }
        // 浮牌：符号+中文名 / 指标读数，始终面向相机
        selectionPlate?.removeFromParentNode()
        let valueText = metric.value(for: e)
            .map { metric.format($0) } ?? "无可靠数据"
        let plateImage = SkylineTextures.makePlate(
            title: "\(e.symbol) · \(e.name)  \(e.z)号",
            subtitle: "\(metric.rawValue) \(valueText)",
            accent: SkylinePalette.gold)
        let plateGeo = SCNPlane(width: 2.15, height: 0.71)
        let plateMat = SCNMaterial()
        plateMat.lightingModel = .constant
        plateMat.diffuse.contents = plateImage
        plateMat.transparency = 0.97
        plateMat.isDoubleSided = true
        plateMat.readsFromDepthBuffer = true
        plateMat.writesToDepthBuffer = false
        plateGeo.firstMaterial = plateMat
        let plate = SCNNode(geometry: plateGeo)
        plate.position = v3(column.x,
                            0.045 + lift + column.height + 0.78, column.z)
        plate.constraints = [SCNBillboardConstraint()]
        plate.renderingOrder = 40
        plate.castsShadow = false
        world.addChildNode(plate)
        selectionPlate = plate
    }

    /// 反常峰弧线（仅第一电离能）：Be>B、Mg>Al、N>O、P>S。
    /// 金色弧管连接两键帽顶 + 弧顶标签牌，原创绘制。
    private func rebuildArcs() {
        arcsNode?.removeFromParentNode()
        arcsNode = nil
        guard metric == .ionization, showArcs else { return }
        let pairs: [(Int, Int, String)] = [
            (4, 5, "Be > B"), (12, 13, "Mg > Al"),
            (7, 8, "N > O"), (15, 16, "P > S"),
        ]
        let root = SCNNode()
        let arcMat = emissiveMaterial(hex: SkylinePalette.gold, intensity: 1.6)
        for (za, zb, label) in pairs {
            guard let a = columns[za], let b = columns[zb] else { continue }
            let start = Vec3(x: a.x, y: 0.045 + a.height + 0.22, z: a.z)
            let end = Vec3(x: b.x, y: 0.045 + b.height + 0.22, z: b.z)
            let apex = Vec3(x: (a.x + b.x) / 2,
                            y: max(start.y, end.y) + 0.85,
                            z: (a.z + b.z) / 2)
            var points: [Vec3] = []
            for i in 0...20 {
                let t = Double(i) / 20
                let u = 1 - t
                points.append(Vec3(
                    x: u * u * start.x + 2 * u * t * apex.x + t * t * end.x,
                    y: u * u * start.y + 2 * u * t * apex.y + t * t * end.y,
                    z: u * u * start.z + 2 * u * t * apex.z + t * t * end.z))
            }
            let tube = SCNNode(geometry: GeoCache.withMaterial(
                GeoCache.tube(points: points, radius: 0.016,
                              radial: 8, smooth: false), arcMat))
            tube.castsShadow = false
            root.addChildNode(tube)
            for p in [start, end] {
                let dot = SCNSphere(radius: 0.045)
                dot.segmentCount = 16
                dot.firstMaterial = arcMat
                let dotNode = SCNNode(geometry: dot)
                dotNode.position = v3(p.x, p.y, p.z)
                dotNode.castsShadow = false
                root.addChildNode(dotNode)
            }
            let plateImage = SkylineTextures.makePlate(
                title: label, subtitle: "第一电离能反常",
                accent: SkylinePalette.gold)
            let plateGeo = SCNPlane(width: 1.35, height: 0.44)
            let plateMat = SCNMaterial()
            plateMat.lightingModel = .constant
            plateMat.diffuse.contents = plateImage
            plateMat.transparency = 0.96
            plateMat.isDoubleSided = true
            plateMat.readsFromDepthBuffer = true
            plateMat.writesToDepthBuffer = false
            plateGeo.firstMaterial = plateMat
            let plate = SCNNode(geometry: plateGeo)
            plate.position = v3(apex.x, apex.y + 0.34, apex.z)
            plate.constraints = [SCNBillboardConstraint()]
            plate.renderingOrder = 40
            plate.castsShadow = false
            root.addChildNode(plate)
        }
        world.addChildNode(root)
        arcsNode = root
    }

    // MARK: 相机轨道 + 手势（惯性阻尼、捏合、点选、边缘返回避让）

    private func applyCamera(animated: Bool) {
        let target = Vec3(x: 0, y: 0.75, z: 0.35)
        let x = target.x + distance * cos(pitch) * sin(yaw)
        let y = target.y + distance * sin(pitch)
        let z = target.z + distance * cos(pitch) * cos(yaw)
        // 俯仰转到水平面以下时地面/椭圆展台淡出，否则无限地面
        // 整片遮住键帽（托盘本体保留，从下方看是桌体 underside）
        let hallOpacity = CGFloat(min(max((pitch + 0.12) / 0.35, 0), 1))
        let apply = {
            self.cameraNode.position = v3(x, y, z)
            self.cameraNode.look(at: v3(target.x, target.y, target.z))
            for node in self.hallFadeNodes { node.opacity = hallOpacity }
        }
        if animated {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.55
            SCNTransaction.animationTimingFunction =
                CAMediaTimingFunction(name: .easeInEaseOut)
            apply()
            SCNTransaction.commit()
        } else {
            apply()
        }
    }

    /// 宽高比自适应 FOV + 适配距离：旧版固定 FOV40/距离 22.5，
    /// 窄屏横向可视宽仅约 13，托盘 12.35 贴边、选中浮牌与反常
    /// 弧线转到斜角即穿出画面（2026-12-16 真机截图）。包围半径
    /// 7.55（含浮牌/弧顶）完整入画，任意角度不裁切；用户已缩放
    /// 时不抢距离，只更新复位距离。
    func adaptViewport(aspect: Double) {
        guard aspect > 0.2, abs(aspect - lastAspect) > 0.02 else { return }
        lastAspect = aspect
        let base = tan(40.0 * .pi / 360)
        let fov = 2 * atan(base * sqrt(1.0 / aspect)) * 180 / .pi
        let clampedFOV = min(max(fov, 38), 54)
        cameraNode.camera?.fieldOfView = CGFloat(clampedFOV)
        let vHalf = clampedFOV * .pi / 360
        let hHalf = atan(tan(vHalf) * aspect)
        let fit = 7.55 / sin(min(vHalf, hHalf))
        let oldHome = homeDistance
        homeDistance = min(max(fit, 20.0), 30.0)
        if !hasLaidOut || abs(distance - oldHome) < 0.01 {
            distance = homeDistance
            applyCamera(animated: false)
        }
        hasLaidOut = true
    }

    private func resetCamera() {
        yaw = Self.homeYaw
        pitch = Self.homePitch
        distance = homeDistance
        yawVelocity = 0
        pitchVelocity = 0
        autoRotateSuspended = false
        world.eulerAngles = v3(0, 0, 0)
        applyCamera(animated: true)
        wake()
        scheduleIdleStop()
    }

    private func installGestures(on view: SCNView) {
        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.delegate = self
        pan.maximumNumberOfTouches = 1
        view.addGestureRecognizer(pan)
        panRecognizer = pan

        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
        pinch.delegate = self
        view.addGestureRecognizer(pinch)

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        tap.delegate = self
        view.addGestureRecognizer(tap)

        let doubleTap = UITapGestureRecognizer(target: self,
                                               action: #selector(handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        doubleTap.delegate = self
        view.addGestureRecognizer(doubleTap)
        tap.require(toFail: doubleTap)
    }

    /// 左缘 28pt 内不接管触摸，系统边缘返回手势优先；其余区域正常旋转。
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldReceive touch: UITouch) -> Bool {
        guard let view = scnView else { return true }
        let point = touch.location(in: view)
        if point.x < 28 { return false }
        return true
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        // 捏合与拖动可同时；点按不与拖动同时
        let kinds = [gestureRecognizer, other]
        return kinds.contains { $0 is UIPinchGestureRecognizer }
            && kinds.contains { $0 is UIPanGestureRecognizer }
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let view = scnView else { return }
        switch gesture.state {
        case .began:
            isDragging = true
            autoRotateSuspended = true  // 用户定角度后自转不再把表转走
            yawVelocity = 0
            pitchVelocity = 0
            lastPanTranslation = .zero
            wake()
        case .changed:
            let translation = gesture.translation(in: view)
            let dx = Double(translation.x - lastPanTranslation.x)
            let dy = Double(translation.y - lastPanTranslation.y)
            lastPanTranslation = translation
            yaw -= dx * 0.0075
            pitch = min(max(pitch + dy * 0.0055,
                            Self.pitchRange.0), Self.pitchRange.1)
            let velocity = gesture.velocity(in: view)
            yawVelocity = -Double(velocity.x) * 0.0075
            pitchVelocity = Double(velocity.y) * 0.0055
            applyCamera(animated: false)
        case .ended, .cancelled, .failed:
            isDragging = false
            scheduleIdleStop()
        default:
            break
        }
    }

    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        switch gesture.state {
        case .began:
            autoRotateSuspended = true
            lastPinchScale = 1
            wake()
        case .changed:
            let factor = Double(gesture.scale / max(lastPinchScale, 0.01))
            lastPinchScale = gesture.scale
            distance = min(max(distance / factor,
                               Self.distanceRange.0), Self.distanceRange.1)
            applyCamera(animated: false)
        case .ended, .cancelled, .failed:
            scheduleIdleStop()
        default:
            break
        }
    }

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        guard let view = scnView else { return }
        let point = gesture.location(in: view)
        if let z = hitElement(at: point, in: view), z != selectedZ {
            onSelect(z)
        }
    }

    @objc private func handleDoubleTap(_ gesture: UITapGestureRecognizer) {
        guard let view = scnView else { return }
        let point = gesture.location(in: view)
        if let z = hitElement(at: point, in: view) {
            if z != selectedZ { onSelect(z) }
            onOpenAtom()
        }
    }

    private func hitElement(at point: CGPoint, in view: SCNView) -> Int? {
        let hits = view.hitTest(point, options: [
            SCNHitTestOption.rootNode: world,
            SCNHitTestOption.ignoreHiddenNodes: true,
        ])
        for hit in hits {
            var node: SCNNode? = hit.node
            while let current = node {
                if let name = current.name, name.hasPrefix("skyline_"),
                   let z = Int(name.dropFirst("skyline_".count)) {
                    return z
                }
                node = current.parent
            }
        }
        return nil
    }

    // MARK: 渲染循环（自转 + 惯性阻尼；静止停表防发热）

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        let dt = lastRenderTime > 0 ? min(time - lastRenderTime, 0.05) : 0
        lastRenderTime = time
        guard dt > 0, !isDragging else { return }
        var moved = false
        if autoRotate && !autoRotateSuspended {
            world.eulerAngles.y += Float(dt * 0.10)   // 约 63 秒一圈
            moved = true
        }
        if abs(yawVelocity) > 0.02 || abs(pitchVelocity) > 0.02 {
            yaw += yawVelocity * dt
            pitch = min(max(pitch + pitchVelocity * dt,
                            Self.pitchRange.0), Self.pitchRange.1)
            let damping = pow(0.08, dt)   // 指数阻尼，约 1 秒收敛
            yawVelocity *= damping
            pitchVelocity *= damping
            applyCamera(animated: false)
            moved = true
        }
        if !moved && !(autoRotate && !autoRotateSuspended) {
            DispatchQueue.main.async { [weak self] in
                self?.scheduleIdleStop()
            }
        }
    }

    private func wake() {
        idleStopGeneration += 1
        scnView?.isPlaying = true
    }

    /// 无自转、无惯性、无动画时停渲染；有自转则保持（60fps 封顶）。
    private func scheduleIdleStop() {
        idleStopGeneration += 1
        let generation = idleStopGeneration
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { [weak self] in
            guard let self, generation == self.idleStopGeneration else { return }
            if !(self.autoRotate && !self.autoRotateSuspended)
                && !self.isDragging
                && abs(self.yawVelocity) <= 0.02
                && abs(self.pitchVelocity) <= 0.02 {
                self.scnView?.isPlaying = false
                self.lastRenderTime = 0
            }
        }
    }

    /// 场景在页面 ScrollView 内：让页面滚动手势等场景拖动失败后才
    /// 生效，拖动键帽区旋转时页面不跟着滚（地图式交互）；场景外
    /// 区域滚动不受影响。左缘触摸已在 shouldReceive 避让系统返回。
    func linkScrollIfNeeded(view: SCNView) {
        guard !scrollLinked, let pan = panRecognizer else { return }
        var ancestor: UIView? = view.superview
        while let current = ancestor {
            if let scroll = current as? UIScrollView {
                scroll.panGestureRecognizer.require(toFail: pan)
                scrollLinked = true
                return
            }
            ancestor = current.superview
        }
    }

    func teardown(view: SCNView) {
        view.isPlaying = false
        view.delegate = nil
        view.scene = nil
        view.pointOfView = nil
        for recognizer in view.gestureRecognizers ?? [] {
            view.removeGestureRecognizer(recognizer)
        }
        scene = nil
        atlasImage = nil
        columns.removeAll()
        selectionFrame = nil
        selectionPlate = nil
        arcsNode = nil
        scnView = nil
    }
}
