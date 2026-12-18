import SwiftUI
import SceneKit
import UIKit

// MARK: - 物境 PhysX 真 3D 参数化物理场景引擎（单文件自包含，集成时整文件拷入）
//
// 公开接口：PhysSceneView(sceneKind:params:dualView:)
//   · sceneKind 见 PhysSceneCatalog.titles（26 种 + 未知 kind 通用展台不崩）
//   · params 为初始参数（key 见各场景 PhysParamSpec，越界自动钳制，
//     缺失用默认值）；内部 @State 滑杆实时改参数 → 重算轨迹/几何/读数
//   · dualView = true 时显示「宏观装置 ↔ 微观粒子/场线/分离视角」切换钮
//     （各场景双视角含义见 PhysSceneCatalog.microNames）
//
// 质感对齐化境 ChemX 立体周期表标杆并继承其真机教训：
//   · 程序化 PBR（金属/玻璃/木质/铜/橡胶）+ 程序生成环境贴图 IBL，
//     无任何外部资产依赖；曝光封顶防容器白曝光，Bloom 只给自发光起辉
//   · 深蓝展台 + 反射地面（SCNFloor reflectivity）+ 发光轨迹管线
//   · 标签为 billboard sprite（生成纹理），任意角度正读、永不镜像；
//     不用 SCNText（背面镜像/字体缺字风险，化境键帽乱码教训）
//   · 自研轨道相机：yaw 360° 无钳制、pitch ±80°、惯性、捏合缩放、
//     双指平移、双击复位（不用 allowsCameraControl，其俯仰钳制曾致
//     「360 旋转受阻」）
//   · 降档明说：60fps 封顶、MSAA 2x 封顶、阴影图 1024/8 采样、
//     单投影光、粒子/场线节点数设预算 —— 防发烫闪退，效果不缩水
//   · 无大手：一切动作由夹具/支架/电机/场本身演出

// MARK: - 公开接口

struct PhysSceneView: View {
    let sceneKind: String
    let initialParams: [String: Double]
    let dualView: Bool

    @State private var values: [String: Double]
    @State private var micro = false
    @State private var showVectors = true
    @State private var showLabels = true
    @State private var playing = true
    @State private var speed = 1.0
    @State private var resetToken = 0
    @State private var cameraToken = 0
    @State private var showControls = true
    // iPadOS 适配：以 sizeClass + 实测容器宽度决定并排/堆叠，
    // 分屏窄窗（compact 或宽度不足）自动回落手机堆叠布局
    @Environment(\.horizontalSizeClass) private var hSize
    @State private var containerWidth: CGFloat = 0
    private var isRegular: Bool { hSize == .regular }
    private var sideBySide: Bool { isRegular && containerWidth >= 880 }

    init(sceneKind: String,
         params: [String: Double] = [:],
         dualView: Bool = false) {
        self.sceneKind = sceneKind
        self.initialParams = params
        self.dualView = dualView
        _values = State(initialValue:
            PhysSceneCatalog.mergedValues(kind: sceneKind, params: params))
    }

    private var specs: [PhysParamSpec] {
        PhysSceneCatalog.specs(for: sceneKind)
    }
    private var title: String {
        PhysSceneCatalog.titles[sceneKind] ?? PhysCatalogB.titles[sceneKind] ?? "物理实验展台"
    }
    private var microName: String {
        PhysSceneCatalog.microNames[sceneKind] ?? PhysCatalogB.microNames[sceneKind] ?? "微观视角"
    }

    var body: some View {
        Group {
            if sideBySide {
                // iPad 横屏/大窗：3D 舞台显著放大，参数/读数面板贴右侧并排
                HStack(spacing: 0) {
                    stage
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    if showControls {
                        controlPanel(sideBySide: true)
                            .frame(width: 352)
                    }
                }
                .frame(height: 660)
            } else if isRegular {
                // iPad 竖屏/中窗：舞台放大，参数面板紧贴舞台下方
                VStack(spacing: 0) {
                    stage.frame(height: 540)
                    if showControls { controlPanel(sideBySide: false) }
                }
            } else {
                VStack(spacing: 0) {
                    stage
                    if showControls { controlPanel(sideBySide: false) }
                }
            }
        }
        // iOS 16 等价回落：onGeometryChange 为 iOS 18 API，
        // 改用 GeometryReader 背景测宽（效果相同：容器宽度驱动并排/堆叠）
        .background(GeometryReader { geo in
            Color.clear
                .onAppear { containerWidth = geo.size.width }
                .onChange(of: geo.size.width) { containerWidth = $0 }
        })
        .onChange(of: sceneKind) { _ in
            values = PhysSceneCatalog.mergedValues(
                kind: sceneKind, params: initialParams)
            micro = false
            resetToken += 1
        }
    }

    private var stage: some View {
            ZStack(alignment: .topLeading) {
                PhysSceneCanvas(kind: sceneKind, values: values,
                                micro: micro,
                                showVectors: showVectors,
                                showLabels: showLabels,
                                playing: playing, speed: speed,
                                resetToken: resetToken,
                                cameraToken: cameraToken)
                    .frame(minHeight: 360, maxHeight: .infinity)
                topBar
                VStack {
                    Spacer()
                    HStack(alignment: .bottom) {
                        Text("拖动 360° 旋转 · 捏合缩放 · 双击复位")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.75))
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(.black.opacity(0.35), in: Capsule())
                        Spacer()
                        if dualView { dualToggle }
                    }
                }
                .padding(10)
            }
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(isRegular ? .title3.weight(.semibold) : .headline)
                    .foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.65)
                Text(micro ? microName : "宏观装置视角")
                    .font(.caption2).foregroundStyle(.cyan.opacity(0.9))
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(width: isRegular ? 180 : 104, alignment: .leading)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(.black.opacity(0.42),
                        in: RoundedRectangle(cornerRadius: 10))
            Spacer()
            chip(playing ? "暂停" : "播放",
                 icon: playing ? "pause.fill" : "play.fill",
                 active: playing) { playing.toggle() }
            chip("重演", icon: "arrow.counterclockwise", active: false) {
                resetToken += 1; playing = true
            }
            chip("视角", icon: "scope", active: false) {
                cameraToken += 1
            }
            chip("参数", icon: "slider.horizontal.3",
                 active: showControls) {
                withAnimation(.easeInOut(duration: 0.25)) {
                    showControls.toggle()
                }
            }
        }
        .padding(10)
    }

    private var dualToggle: some View {
        HStack(spacing: 0) {
            dualSegment("宏观", selected: !micro) { micro = false }
            dualSegment(microName, selected: micro) { micro = true }
        }
        .background(.black.opacity(0.45), in: Capsule())
        .overlay(Capsule().strokeBorder(.cyan.opacity(0.55),
                                        lineWidth: 1))
    }

    private func dualSegment(_ text: String, selected: Bool,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(.caption.bold())
                .foregroundStyle(selected ? .black : .white)
                .padding(.horizontal, 12)
                .frame(minHeight: isRegular ? 44 : 30)
                .background(selected ? Color.cyan : Color.clear,
                            in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func chip(_ text: String, icon: String, active: Bool,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(text, systemImage: icon)
                .font(.caption.bold())
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(active ? .black : .white)
                .padding(.horizontal, isRegular ? 12 : 8)
                .frame(minHeight: isRegular ? 44 : 30)
                .background(active ? Color.cyan
                                   : Color.black.opacity(0.42),
                            in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func controlPanel(sideBySide: Bool) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                readoutGrid
                ForEach(specs) { spec in
                    sliderRow(spec)
                }
                Group {
                if isRegular {
                    // 大屏/侧栏：开关与速度分行，触控区充足不挤压
                    HStack(spacing: 20) {
                        Toggle("矢量箭头", isOn: $showVectors)
                        Toggle("标签", isOn: $showLabels)
                    }
                    .frame(minHeight: 44)
                    HStack(spacing: 12) {
                        Text("速度").foregroundStyle(.secondary)
                        Picker("速度", selection: $speed) {
                            Text("0.5×").tag(0.5)
                            Text("1×").tag(1.0)
                            Text("2×").tag(2.0)
                        }
                        .pickerStyle(.segmented)
                        .frame(minHeight: 44)
                    }
                } else {
                    HStack(spacing: 14) {
                        Toggle("矢量箭头", isOn: $showVectors)
                        Toggle("标签", isOn: $showLabels)
                        Spacer()
                        Picker("速度", selection: $speed) {
                            Text("0.5×").tag(0.5)
                            Text("1×").tag(1.0)
                            Text("2×").tag(2.0)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 150)
                    }
                }
                }
                .font(isRegular ? .subheadline : .caption)
                if let formula = PhysSceneCatalog.formulas[sceneKind] ?? PhysCatalogB.formulas[sceneKind] {
                    Text(formula)
                        .font(isRegular ? .subheadline : .caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(isRegular ? 16 : 12)
        }
        .frame(maxHeight: sideBySide ? .infinity : 330)
        .background(.regularMaterial)
    }

    private var readoutGrid: some View {
        let items = PhysSceneCatalog.readouts(
            kind: sceneKind, values: values, micro: micro)
        return LazyVGrid(
            columns: [GridItem(.adaptive(minimum: isRegular ? 112 : 104,
                                         maximum: isRegular ? 170 : 150),
                               spacing: 8)],
            spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { pair in
                VStack(alignment: .leading, spacing: 1) {
                    Text(pair.element.0)
                        .font(isRegular ? .caption : .caption2)
                        .foregroundStyle(.secondary)
                    Text(pair.element.1)
                        .font((isRegular ? Font.headline : Font.subheadline)
                            .bold().monospacedDigit())
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 8)
                .padding(.vertical, isRegular ? 9 : 6)
                .background(Color.primary.opacity(0.06),
                            in: RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    private func sliderRow(_ spec: PhysParamSpec) -> some View {
        VStack(spacing: 2) {
            HStack {
                Text(spec.label).font(isRegular ? .subheadline : .caption)
                Spacer()
                Text(physFmt(values[spec.key] ?? spec.def,
                             spec.decimals) + " " + spec.unit)
                    .font((isRegular ? Font.subheadline : Font.caption)
                        .bold().monospacedDigit())
                    .foregroundStyle(.cyan)
            }
            Slider(value: Binding(
                get: { values[spec.key] ?? spec.def },
                set: { values[spec.key] = $0 }),
                   in: spec.min...spec.max, step: spec.step)
                .tint(.cyan)
        }
    }
}

/// 数值格式化：去尾零风格由 decimals 决定，分值/读数永不出现 100.000
func physFmt(_ v: Double, _ decimals: Int = 2) -> String {
    if !v.isFinite { return "—" }
    return String(format: "%.\(decimals)f", v)
}

// MARK: - 场景目录：参数规格 / 标题 / 公式 / 实时读数（纯函数，与 3D 共用同一套物理）

struct PhysParamSpec: Identifiable {
    var id: String { key }
    let key: String
    let label: String
    let unit: String
    let min: Double
    let max: Double
    let def: Double
    let step: Double
    let decimals: Int
    init(_ key: String, _ label: String, _ unit: String,
         _ min: Double, _ max: Double, _ def: Double,
         step: Double = 0.1, decimals: Int = 1) {
        self.key = key; self.label = label; self.unit = unit
        self.min = min; self.max = max; self.def = def
        self.step = step; self.decimals = decimals
    }
}

enum PhysSceneCatalog {
    static let g = 9.8

    static let titles: [String: String] = [
        "incline": "斜面滑块受力分析",
        "projectile": "平抛 / 斜抛运动",
        "uniformAccel": "匀变速直线运动 · 打点纸带",
        "circular": "圆周运动",
        "orbit": "天体圆轨道",
        "orbitTransfer": "卫星变轨（霍曼转移）",
        "collision": "碰撞与动量守恒",
        "pendulum": "单摆",
        "spring": "弹簧振子",
        "wave": "机械波 · 波长与质点振动",
        "friction": "传送带摩擦",
        "atwood": "连接体（阿特伍德机）",
        "damped": "阻尼振动与共振",
        "circuit": "直流电路 · 电动势与内阻",
        "capacitor": "电容器充放电",
        "electricField": "电场线与等势面",
        "magneticField": "带电粒子在磁场中",
        "compositeField": "复合场 · 速度选择器",
        "induction": "电磁感应 · 楞次定律",
        "acGenerator": "交流发电机",
        "transformer": "变压器与远距离输电",
        "opticsLens": "透镜成像",
        "interference": "双缝干涉",
        "gas": "气体分子热运动",
        "photoelectric": "光电效应",
    ]

    /// 双视角（dualView）下第二视角的名称：宏观装置 ↔ 微观/场/分离视角
    static let microNames: [String: String] = [
        "incline": "接触面微观",
        "projectile": "分运动分离",
        "uniformAccel": "x-t / a-t 图像",
        "circular": "竖直面圆周",
        "orbit": "引力场视角",
        "orbitTransfer": "能量视角",
        "collision": "碰撞微观",
        "pendulum": "质点振动分离",
        "spring": "分子热运动",
        "wave": "纵波 · 振动图像",
        "friction": "摩擦微观",
        "atwood": "隔离法受力图",
        "damped": "能量耗散微观",
        "circuit": "微观电子流",
        "capacitor": "电荷搬运微观",
        "electricField": "试探电荷微观",
        "magneticField": "条形磁铁磁感线",
        "compositeField": "电荷分离微观",
        "induction": "感生电场微观",
        "acGenerator": "线圈电子流",
        "transformer": "磁通耦合微观",
        "opticsLens": "光子流视角",
        "interference": "光子逐个到达",
        "gas": "p-V 图像视角",
        "photoelectric": "光子撞电子微观",
    ]

    static let formulas: [String: String] = [
        "incline": "a = g(sinθ − μcosθ)；N = mgcosθ；f = μN。tanθ ≤ μ 时静止（最大静摩擦近似取 μN）。",
        "projectile": "水平匀速 x = v₀cosθ·t，竖直匀加速 y = h + v₀sinθ·t − ½gt²；落地 vy 与 v 合成。",
        "uniformAccel": "v = v₀ + at，x = v₀t + ½at²；v-t 图像斜率 = a，图线下面积 = 位移；纸带 Δx = aT²。",
        "circular": "v = ωr，a向 = ω²r = v²/r，F向 = mω²r 指向圆心；竖直面绳模型最高点临界 v ≥ √(gr)。",
        "orbit": "万有引力提供向心力：v = √(GM/r)，T = 2π√(r³/GM)，r = R地 + h。半径越大 v 越小、T 越大。",
        "orbitTransfer": "低轨 P 点加速进入椭圆转移轨道，Q 点再加速圆化；加速后最终线速度反而更小（能量视角看总能量升高）。",
        "collision": "动量守恒 m₁v₁+m₂v₂ = m₁v₁′+m₂v₂′；恢复系数 e = (v₂′−v₁′)/(v₁−v₂)，e=1 弹性、e=0 完全非弹性。",
        "pendulum": "T = 2π√(L/g)，与摆球质量无关（等时性）；大摆角修正 T ≈ T₀(1+θ₀²/16)。",
        "spring": "F = −kx，T = 2π√(m/k)，E = ½kA²，动能与势能此消彼长总量守恒。",
        "wave": "v = λf；质点只在平衡位置附近振动、并不随波迁移，波传播的是振动形式与能量。",
        "friction": "相对滑动时 a = μg，同步时间 t = v带/(μg)，相对滑行距离 Δx = v带²/(2μg)。",
        "atwood": "a = (m₂−m₁)g/(m₁+m₂)，绳张力 T = 2m₁m₂g/(m₁+m₂)；隔离法对每个物体单独列牛顿第二定律。",
        "damped": "驱动频率接近固有频率时振幅最大（共振）；阻尼越大峰越低越宽，相位滞后趋于 90°。",
        "circuit": "闭合电路欧姆定律 I = E/(R+r)，路端电压 U = E − Ir；U-I 图像纵截距 = E，斜率绝对值 = r。",
        "capacitor": "C = εᵣS/(4πkd)，Q = CU，板间场强 E = U/d；充电电流由大到小、放电反向。",
        "electricField": "电场线切线方向 = 场强方向，疏密表示强弱；等势面与电场线处处垂直，沿等势面移动电荷电场力不做功。",
        "magneticField": "洛伦兹力 f = qvB 始终垂直于 v，只改变方向不做功；r = mv⊥/(qB)，T = 2πm/(qB) 与 v 无关。",
        "compositeField": "速度选择器 qE = qvB 时直线通过，选出 v = E/B 与电荷正负、质量无关；三场叠加逐力分析。",
        "induction": "感应电动势 e = N·ΔΦ/Δt；楞次定律：感应电流的磁场总阻碍引起它的磁通量变化。",
        "acGenerator": "e = Em·sinωt，Em = NBSω，有效值 E = Em/√2；线圈转到中性面时磁通最大、电动势为零。",
        "transformer": "理想变压器 U₂/U₁ = N₂/N₁，P₁ = P₂；远距离输电先升压减小 I²R 线损、再降压入户。",
        "opticsLens": "1/f = 1/u + 1/v，放大率 m = v/u；u > 2f 缩小实像，f < u < 2f 放大实像，u < f 放大虚像。",
        "interference": "条纹间距 Δx = Lλ/d；光程差为波长整数倍处亮纹、半波长奇数倍处暗纹。",
        "gas": "pV = nRT，压强源于分子频繁碰撞器壁；平均动能 Ēk = 3kT/2 只由温度决定。",
        "photoelectric": "Ek,max = hν − W₀；ν < ν₀ 时无论光多强都不发射，光强只决定光电子数目。",
    ]

    static func specs(for kind: String) -> [PhysParamSpec] {
        switch kind {
        case "incline": return [
            .init("angle", "斜面倾角 θ", "°", 5, 60, 30, step: 1, decimals: 0),
            .init("mu", "动摩擦因数 μ", "", 0, 0.8, 0.2, step: 0.02, decimals: 2),
            .init("mass", "滑块质量 m", "kg", 0.5, 5, 2, step: 0.5),
        ]
        case "projectile": return [
            .init("v0", "初速度 v₀", "m/s", 2, 20, 10, step: 0.5),
            .init("height", "抛出高度 h", "m", 1, 10, 5, step: 0.5),
            .init("angle", "抛射角（0=平抛）", "°", 0, 60, 0, step: 1, decimals: 0),
        ]
        case "uniformAccel": return [
            .init("a", "加速度 a", "m/s²", 0.2, 4, 1.2, step: 0.1),
            .init("v0", "初速度 v₀", "m/s", 0, 4, 0.5, step: 0.1),
        ]
        case "circular": return [
            .init("r", "半径 r", "m", 0.5, 2, 1.2, step: 0.1),
            .init("omega", "角速度 ω", "rad/s", 0.5, 6, 2.5, step: 0.1),
            .init("mass", "小球质量 m", "kg", 0.1, 2, 0.5, step: 0.1),
        ]
        case "orbit": return [
            .init("altitude", "轨道高度 h", "km", 300, 36000, 2000,
                  step: 100, decimals: 0),
            .init("mass", "卫星质量 m", "kg", 100, 5000, 1000,
                  step: 100, decimals: 0),
        ]
        case "orbitTransfer": return [
            .init("h1", "低轨高度", "km", 300, 2000, 400,
                  step: 50, decimals: 0),
            .init("h2", "高轨高度", "km", 2000, 36000, 20200,
                  step: 100, decimals: 0),
        ]
        case "collision": return [
            .init("m1", "小车1质量 m₁", "kg", 0.2, 3, 1, step: 0.1),
            .init("m2", "小车2质量 m₂", "kg", 0.2, 3, 1.5, step: 0.1),
            .init("v1", "小车1速度 v₁", "m/s", 0.5, 5, 3, step: 0.1),
            .init("v2", "小车2速度 v₂", "m/s", -3, 3, -1, step: 0.1),
            .init("e", "恢复系数 e", "", 0, 1, 0.8, step: 0.05, decimals: 2),
        ]
        case "pendulum": return [
            .init("length", "摆长 L", "m", 0.3, 2, 1, step: 0.05, decimals: 2),
            .init("angle", "最大摆角 θ₀", "°", 3, 45, 18, step: 1, decimals: 0),
            .init("mass", "摆球质量 m", "kg", 0.1, 2, 0.5, step: 0.1),
        ]
        case "spring": return [
            .init("k", "劲度系数 k", "N/m", 5, 100, 40, step: 1, decimals: 0),
            .init("mass", "振子质量 m", "kg", 0.1, 2, 0.5, step: 0.1),
            .init("amp", "振幅 A", "m", 0.05, 0.5, 0.3, step: 0.01, decimals: 2),
        ]
        case "wave": return [
            .init("lambda", "波长 λ", "m", 0.6, 3, 1.6, step: 0.1),
            .init("freq", "频率 f", "Hz", 0.2, 3, 1, step: 0.1),
            .init("amp", "振幅 A", "m", 0.05, 0.5, 0.28, step: 0.01, decimals: 2),
        ]
        case "friction": return [
            .init("beltV", "传送带速度", "m/s", 0.5, 6, 3, step: 0.1),
            .init("mu", "摩擦因数 μ", "", 0.05, 0.8, 0.3,
                  step: 0.02, decimals: 2),
            .init("mass", "物块质量 m", "kg", 0.5, 5, 2, step: 0.5),
        ]
        case "atwood": return [
            .init("m1", "左质量 m₁", "kg", 0.2, 5, 1.5, step: 0.1),
            .init("m2", "右质量 m₂", "kg", 0.2, 5, 2.5, step: 0.1),
        ]
        case "damped": return [
            .init("fDrive", "驱动频率 f", "Hz", 0.2, 3, 1, step: 0.05, decimals: 2),
            .init("f0", "固有频率 f₀", "Hz", 0.3, 2.5, 1, step: 0.05, decimals: 2),
            .init("zeta", "阻尼比 ζ", "", 0.02, 0.6, 0.12,
                  step: 0.01, decimals: 2),
        ]
        case "circuit": return [
            .init("emf", "电动势 E", "V", 1.5, 12, 6, step: 0.1),
            .init("r", "内阻 r", "Ω", 0, 3, 1, step: 0.1),
            .init("R", "外电阻 R（滑变）", "Ω", 1, 50, 9, step: 0.5),
        ]
        case "capacitor": return [
            .init("eps", "相对介电常数 εᵣ", "", 1, 10, 4, step: 0.5),
            .init("area", "极板面积 S", "cm²", 20, 400, 200, step: 10, decimals: 0),
            .init("dist", "板距 d", "mm", 0.5, 5, 2, step: 0.1),
            .init("volt", "充电电压 U", "V", 1, 24, 12, step: 0.5),
        ]
        case "electricField": return [
            .init("mode", "模式 0异种 1同种 2匀强", "", 0, 2, 0,
                  step: 1, decimals: 0),
            .init("Q", "电荷量 Q", "μC", 1, 10, 5, step: 0.5),
            .init("dist", "电荷间距 d", "m", 0.4, 2, 1, step: 0.1),
            .init("q", "试探电荷 q", "μC", 0.1, 2, 0.5, step: 0.1),
        ]
        case "magneticField": return [
            .init("B", "磁感应强度 B", "T", 0.1, 2, 0.5, step: 0.05, decimals: 2),
            .init("v", "粒子速度 v", "×10⁶m/s", 0.2, 5, 2, step: 0.1),
            .init("qm", "荷质比 q/m", "×10⁷C/kg", 0.2, 5, 1, step: 0.1),
            .init("pitch", "入射角（与B夹角）", "°", 30, 90, 90,
                  step: 1, decimals: 0),
        ]
        case "compositeField": return [
            .init("v0", "入射速度 v₀", "×10⁵m/s", 0.2, 3, 1, step: 0.05, decimals: 2),
            .init("E", "电场强度 E", "×10⁴V/m", 0.2, 6, 2, step: 0.1),
            .init("B", "磁感应强度 B", "T", 0.05, 0.6, 0.2,
                  step: 0.01, decimals: 2),
            .init("gFactor", "重力计入（0忽略 1计入）", "", 0, 1, 0,
                  step: 1, decimals: 0),
        ]
        case "induction": return [
            .init("speed", "磁铁运动快慢", "×", 0.2, 3, 1, step: 0.1),
            .init("turns", "线圈匝数 N", "匝", 50, 1000, 400,
                  step: 50, decimals: 0),
            .init("B", "磁铁磁场 B", "T", 0.05, 0.6, 0.3,
                  step: 0.05, decimals: 2),
        ]
        case "acGenerator": return [
            .init("B", "磁感应强度 B", "T", 0.1, 1, 0.5, step: 0.05, decimals: 2),
            .init("area", "线圈面积 S", "cm²", 50, 400, 200, step: 10, decimals: 0),
            .init("turns", "匝数 N", "匝", 10, 200, 50, step: 5, decimals: 0),
            .init("freq", "转速频率 f", "Hz", 0.2, 5, 1, step: 0.1),
        ]
        case "transformer": return [
            .init("n1", "原线圈匝数 N₁", "匝", 100, 2000, 1000,
                  step: 50, decimals: 0),
            .init("n2", "副线圈匝数 N₂", "匝", 50, 2000, 250,
                  step: 50, decimals: 0),
            .init("u1", "输入电压 U₁", "V", 12, 380, 220, step: 1, decimals: 0),
            .init("power", "负载功率 P", "W", 10, 2000, 440, step: 10, decimals: 0),
        ]
        case "opticsLens": return [
            .init("f", "焦距 f", "cm", 5, 30, 10, step: 0.5),
            .init("u", "物距 u", "cm", 4, 60, 30, step: 1, decimals: 0),
            .init("h", "物高", "cm", 1, 6, 3, step: 0.5),
        ]
        case "interference": return [
            .init("lambda", "波长 λ", "nm", 380, 760, 550, step: 5, decimals: 0),
            .init("d", "双缝间距 d", "mm", 0.1, 1, 0.25, step: 0.05, decimals: 2),
            .init("L", "缝屏距离 L", "m", 0.3, 3, 1, step: 0.1),
        ]
        case "gas": return [
            .init("temp", "温度 T", "K", 200, 600, 300, step: 10, decimals: 0),
            .init("vol", "体积 V", "L", 1, 5, 2, step: 0.1),
            .init("n", "物质的量 n", "mol", 0.02, 0.2, 0.05,
                  step: 0.01, decimals: 2),
        ]
        case "photoelectric": return [
            .init("freq", "入射光频率 ν", "×10¹⁴Hz", 3, 15, 8, step: 0.1),
            .init("intensity", "光强（相对）", "×", 0.2, 3, 1, step: 0.1),
            .init("work", "逸出功 W₀", "eV", 1.5, 5, 2.3, step: 0.1),
        ]
        default: return PhysCatalogB.specs(for: kind) ?? [
            .init("speed", "演示速度", "×", 0.2, 3, 1, step: 0.1),
        ]
        }
    }

    static func mergedValues(kind: String,
                             params: [String: Double]) -> [String: Double] {
        var out: [String: Double] = [:]
        for spec in specs(for: kind) {
            let raw = params[spec.key] ?? spec.def
            out[spec.key] = min(max(raw, spec.min), spec.max)
        }
        // 保留规格外的传入参数（前向兼容），不生成滑杆
        for (k, v) in params where out[k] == nil { out[k] = v }
        return out
    }

    // MARK: 实时读数（滑杆一动即重算，与 3D 轨迹同一公式）

    static func readouts(kind: String, values: [String: Double],
                         micro: Bool) -> [(String, String)] {
        func p(_ k: String, _ d: Double) -> Double { values[k] ?? d }
        let pi = Double.pi
        switch kind {
        case "incline":
            let th = p("angle", 30) * pi / 180, mu = p("mu", 0.2)
            let m = p("mass", 2)
            let slide = tan(th) > mu
            let a = slide ? g * (sin(th) - mu * cos(th)) : 0
            return [("状态", slide ? "加速下滑" : "静止（tanθ≤μ）"),
                    ("加速度 a", physFmt(a) + " m/s²"),
                    ("支持力 N", physFmt(m * g * cos(th)) + " N"),
                    ("摩擦力 f", physFmt(mu * m * g * cos(th)) + " N"),
                    ("下滑分力", physFmt(m * g * sin(th)) + " N")]
        case "projectile":
            let v0 = p("v0", 10), h = p("height", 5)
            let th = p("angle", 0) * pi / 180
            let vx = v0 * cos(th), vy = v0 * sin(th)
            let t = (vy + sqrt(vy * vy + 2 * g * h)) / g
            let vyEnd = vy - g * t
            return [("飞行时间 t", physFmt(t) + " s"),
                    ("水平射程 x", physFmt(vx * t) + " m"),
                    ("落地 vy", physFmt(abs(vyEnd)) + " m/s"),
                    ("落地速度 v", physFmt(sqrt(vx * vx + vyEnd * vyEnd)) + " m/s")]
        case "uniformAccel":
            let a = p("a", 1.2), v0 = p("v0", 0.5), t = 3.0
            return [("3s 末速度 v", physFmt(v0 + a * t) + " m/s"),
                    ("3s 位移 x", physFmt(v0 * t + 0.5 * a * t * t) + " m"),
                    ("纸带 Δx=aT²（T=0.1s）",
                     physFmt(a * 0.01 * 100) + " cm"),
                    ("平均速度", physFmt(v0 + 0.5 * a * t) + " m/s")]
        case "circular":
            let r = p("r", 1.2), w = p("omega", 2.5), m = p("mass", 0.5)
            if micro {
                let vB = w * r
                let vT2 = vB * vB - 4 * g * r
                let vT = vT2 > 0 ? sqrt(vT2) : 0
                return [("最低点速度", physFmt(vB) + " m/s"),
                        ("最高点速度", physFmt(vT) + " m/s"),
                        ("最高点临界 √(gr)", physFmt(sqrt(g * r)) + " m/s"),
                        ("状态", vT >= sqrt(g * r) ? "完整圆周" : "最高点前脱离轨道"),
                        ("最低点拉力", physFmt(m * g + m * vB * vB / r) + " N")]
            }
            return [("线速度 v=ωr", physFmt(w * r) + " m/s"),
                    ("向心加速度", physFmt(w * w * r) + " m/s²"),
                    ("向心力 F", physFmt(m * w * w * r) + " N"),
                    ("周期 T", physFmt(2 * pi / w) + " s")]
        case "orbit":
            let mu = 398600.0, r = 6371 + p("altitude", 2000)
            let v = sqrt(mu / r)
            return [("轨道半径 r", physFmt(r, 0) + " km"),
                    ("线速度 v", physFmt(v) + " km/s"),
                    ("周期 T", physFmt(2 * pi * sqrt(pow(r, 3) / mu) / 60, 0) + " min"),
                    ("向心加速度", physFmt(v * v / r * 1000) + " m/s²")]
        case "orbitTransfer":
            let mu = 398600.0
            let r1 = 6371 + p("h1", 400), r2 = 6371 + p("h2", 20200)
            let a = (r1 + r2) / 2
            let v1 = sqrt(mu / r1), v2 = sqrt(mu / r2)
            let va = sqrt(mu * (2 / r1 - 1 / a))
            let vb = sqrt(mu * (2 / r2 - 1 / a))
            return [("低轨速度 v₁", physFmt(v1) + " km/s"),
                    ("P 点加速 Δv₁", physFmt(va - v1) + " km/s"),
                    ("Q 点加速 Δv₂", physFmt(v2 - vb) + " km/s"),
                    ("高轨速度 v₂", physFmt(v2) + " km/s"),
                    ("转移时间", physFmt(pi * sqrt(pow(a, 3) / mu) / 3600) + " h"),
                    ("悖论", "两次加速，终速反而更小")]
        case "collision":
            let m1 = p("m1", 1), m2 = p("m2", 1.5)
            let v1 = p("v1", 3), v2 = p("v2", -1), e = p("e", 0.8)
            let v1p = ((m1 - e * m2) * v1 + (1 + e) * m2 * v2) / (m1 + m2)
            let v2p = ((m2 - e * m1) * v2 + (1 + e) * m1 * v1) / (m1 + m2)
            let ek0 = 0.5 * m1 * v1 * v1 + 0.5 * m2 * v2 * v2
            let ek1 = 0.5 * m1 * v1p * v1p + 0.5 * m2 * v2p * v2p
            return [("碰后 v₁′", physFmt(v1p) + " m/s"),
                    ("碰后 v₂′", physFmt(v2p) + " m/s"),
                    ("总动量（守恒）", physFmt(m1 * v1 + m2 * v2) + " kg·m/s"),
                    ("动能损失", physFmt(ek0 - ek1) + " J")]
        case "pendulum":
            let L = p("length", 1), th = p("angle", 18) * pi / 180
            let m = p("mass", 0.5)
            let t0 = 2 * pi * sqrt(L / g)
            return [("周期 T", physFmt(t0 * (1 + th * th / 16), 3) + " s"),
                    ("频率 f", physFmt(1 / t0) + " Hz"),
                    ("最大速度", physFmt(sqrt(2 * g * L * (1 - cos(th)))) + " m/s"),
                    ("最大拉力", physFmt(m * g * (3 - 2 * cos(th))) + " N"),
                    ("与质量", "无关（等时性）")]
        case "spring":
            let k = p("k", 40), m = p("mass", 0.5), amp = p("amp", 0.3)
            let w = sqrt(k / m)
            return [("周期 T", physFmt(2 * pi / w) + " s"),
                    ("最大速度", physFmt(amp * w) + " m/s"),
                    ("最大回复力", physFmt(k * amp) + " N"),
                    ("总能量 E", physFmt(0.5 * k * amp * amp) + " J")]
        case "wave":
            let lam = p("lambda", 1.6), f = p("freq", 1)
            return [("波速 v=λf", physFmt(lam * f) + " m/s"),
                    ("周期 T", physFmt(1 / f) + " s"),
                    ("质点", "只振动，不随波迁移")]
        case "friction":
            let v = p("beltV", 3), mu = p("mu", 0.3)
            return [("加速度 a=μg", physFmt(mu * g) + " m/s²"),
                    ("同步时间", physFmt(v / (mu * g)) + " s"),
                    ("相对滑行 Δx", physFmt(v * v / (2 * mu * g)) + " m"),
                    ("摩擦力方向", "与带速同向（动力）")]
        case "atwood":
            let m1 = p("m1", 1.5), m2 = p("m2", 2.5)
            let a = (m2 - m1) * g / (m1 + m2)
            return [("加速度 a", physFmt(abs(a)) + " m/s²"),
                    ("方向", a > 0 ? "m₂ 下降" : (a < 0 ? "m₁ 下降" : "平衡")),
                    ("绳张力 T", physFmt(2 * m1 * m2 * g / (m1 + m2)) + " N")]
        case "damped":
            let r = p("fDrive", 1) / p("f0", 1), z = p("zeta", 0.12)
            let amp = 1 / sqrt(pow(1 - r * r, 2) + pow(2 * z * r, 2))
            let phase = atan2(2 * z * r, 1 - r * r) * 180 / pi
            return [("频率比 f/f₀", physFmt(r)),
                    ("振幅比 A/A静", physFmt(amp)),
                    ("相位滞后", physFmt(phase, 0) + "°"),
                    ("状态", abs(r - 1) < 0.08 ? "接近共振！" : "受迫振动")]
        case "circuit":
            let emf = p("emf", 6), r = p("r", 1), R = p("R", 9)
            let i = emf / (R + r), u = emf - i * r
            return [("电流 I", physFmt(i) + " A"),
                    ("路端电压 U", physFmt(u) + " V"),
                    ("输出功率", physFmt(u * i) + " W"),
                    ("电源效率", physFmt(R / (R + r) * 100, 0) + "%"),
                    ("U-I 截距/斜率", "E=" + physFmt(emf, 1) + "V，r=" + physFmt(r, 1) + "Ω")]
        case "capacitor":
            let c = 0.885 * p("eps", 4) * p("area", 200) / p("dist", 2)
            let u = p("volt", 12)
            return [("电容 C", physFmt(c, 0) + " pF"),
                    ("电荷量 Q=CU", physFmt(c * u / 1000) + " nC"),
                    ("板间场强 E", physFmt(u / p("dist", 2)) + " V/mm"),
                    ("储能 ½CU²", physFmt(0.5 * c * u * u / 1000) + " nJ")]
        case "electricField":
            let mode = Int(p("mode", 0).rounded())
            let Q = p("Q", 5), d = p("dist", 1), q = p("q", 0.5)
            let k = 9.0e9
            if mode == 2 {
                let e = 200 / d
                return [("模式", "匀强电场（U=200V）"),
                        ("场强 E=U/d", physFmt(e, 0) + " V/m"),
                        ("试探电荷受力", physFmt(q * 1e-6 * e * 1000, 2) + " mN")]
            }
            let eMid = mode == 0
                ? 2 * k * Q * 1e-6 / pow(d / 2, 2) : 0
            return [("模式", mode == 0 ? "等量异种（电偶极）" : "等量同种"),
                    ("中点场强", physFmt(eMid / 1000, 0) + " kV/m"),
                    ("中点受力 F=qE",
                     physFmt(q * 1e-6 * eMid, 3) + " N"),
                    ("等势面", "与电场线处处垂直")]
        case "magneticField":
            let B = p("B", 0.5), v = p("v", 2) * 1e6
            let qm = p("qm", 1) * 1e7
            let pitch = p("pitch", 90) * pi / 180
            let r = v * sin(pitch) / (qm * B)
            let T = 2 * pi / (qm * B)
            return [("轨道半径 r", physFmt(r * 100, 0) + " cm"),
                    ("周期 T", physFmt(T * 1e6) + " μs"),
                    ("螺距", physFmt(v * cos(pitch) * T * 100, 0) + " cm"),
                    ("洛伦兹力做功", "不做功（只改方向）")]
        case "compositeField":
            let v0 = p("v0", 1), E = p("E", 2), B = p("B", 0.2)
            let vSel = E * 1e4 / B / 1e5
            return [("选择速度 E/B", physFmt(vSel) + " ×10⁵m/s"),
                    ("入射 v₀", physFmt(v0) + " ×10⁵m/s"),
                    ("轨迹", abs(v0 - vSel) < 0.03
                        ? "直线通过（qE=qvB）"
                        : (v0 > vSel ? "磁力占优，向磁力侧偏"
                                      : "电力占优，向电力侧偏")),
                    ("与 q、m", "无关")]
        case "induction":
            let eMax = p("turns", 400) * p("B", 0.3) * p("speed", 1) * 0.02
            return [("感应电动势峰值（估算）", physFmt(eMax) + " V"),
                    ("方向", "楞次定律：阻碍磁通变化"),
                    ("磁铁静止时", "e = 0（Φ 不变）")]
        case "acGenerator":
            let B = p("B", 0.5), S = p("area", 200) * 1e-4
            let N = p("turns", 50), f = p("freq", 1)
            let em = N * B * S * 2 * pi * f
            return [("峰值 Em=NBSω", physFmt(em) + " V"),
                    ("有效值 E=Em/√2", physFmt(em / sqrt(2)) + " V"),
                    ("周期 T", physFmt(1 / f) + " s"),
                    ("中性面", "Φ 最大，e = 0")]
        case "transformer":
            let n1 = p("n1", 1000), n2 = p("n2", 250)
            let u1 = p("u1", 220), u2 = u1 * n2 / n1
            let pw = p("power", 440)
            return [("输出电压 U₂", physFmt(u2, 0) + " V"),
                    ("原线圈电流 I₁", physFmt(pw / u1) + " A"),
                    ("副线圈电流 I₂", physFmt(pw / max(u2, 0.1)) + " A"),
                    ("类型", n2 > n1 ? "升压变压器" : "降压变压器")]
        case "opticsLens":
            let f = p("f", 10), u = p("u", 30), h = p("h", 3)
            if abs(u - f) < 0.5 {
                return [("成像", "像在无穷远（u≈f）"),
                        ("应用", "平行光出射")]
            }
            let v = f * u / (u - f), m = abs(v / u)
            let nature = u > 2 * f ? "倒立缩小实像"
                : (u > f ? "倒立放大实像" : "正立放大虚像")
            return [("像距 v", physFmt(v) + " cm"),
                    ("放大率 m", physFmt(m)),
                    ("像高", physFmt(h * m) + " cm"),
                    ("性质", nature)]
        case "interference":
            let dx = p("L", 1) * p("lambda", 550) / (p("d", 0.25) * 1000)
            return [("条纹间距 Δx", physFmt(dx) + " mm"),
                    ("中央亮纹", "光程差 = 0"),
                    ("减小 d / 增大 L", "条纹变宽")]
        case "gas":
            let T = p("temp", 300), V = p("vol", 2), n = p("n", 0.05)
            let pressure = n * 8.314 * T / V
            let vrms = sqrt(3 * 8.314 * T / 0.032)
            return [("压强 p=nRT/V", physFmt(pressure, 0) + " kPa"),
                    ("分子方均根速率（O₂）", physFmt(vrms, 0) + " m/s"),
                    ("平均动能 ∝", "温度 T（与体积无关）")]
        case "photoelectric":
            let nu = p("freq", 8), w0 = p("work", 2.3)
            let ePhoton = 0.4136 * nu
            let ek = ePhoton - w0
            return [("光子能量 hν", physFmt(ePhoton) + " eV"),
                    ("截止频率 ν₀", physFmt(w0 / 0.4136) + " ×10¹⁴Hz"),
                    ("最大初动能", ek > 0 ? physFmt(ek) + " eV" : "无光电子逸出"),
                    ("遏止电压 Uc", ek > 0 ? physFmt(ek) + " V" : "—"),
                    ("光强作用", "只影响光电子数目")]
        default:
            return PhysCatalogB.readouts(kind: kind, values: values,
                                         micro: micro)
                ?? [("场景", kind),
                    ("说明", "通用展台（未知 sceneKind 不崩）")]
        }
    }
}

// MARK: - SCNView 宿主：舞台 / 灯光 / 自研 360° 轨道相机 / 动画时钟

struct PhysSceneCanvas: UIViewRepresentable {
    let kind: String
    let values: [String: Double]
    let micro: Bool
    let showVectors: Bool
    let showLabels: Bool
    let playing: Bool
    let speed: Double
    let resetToken: Int
    let cameraToken: Int
    /// 步骤演出（线C）：非 nil 时 simTime 由外部时间轴驱动（可拖进度
    /// scrub，含 dt 积分场景的子步进积分），playing 不再生效。
    var scrubTime: Double? = nil
    /// 步骤自动化 rig 状态（机械臂/夹具/悬浮工具，见 PhysStepStage.swift）
    var stepOverlay: PhysStepOverlayState? = nil
    /// 步骤镜头编排目标（token 变化时平滑飞过去，用户拖动即取消）
    var cameraGoal: PhysCameraGoal? = nil
    var cameraGoalToken: Int = 0
    /// false=按需渲染（步骤台与主舞台同屏时省电防发热，scrub/手势触发重绘）
    var continuousRendering: Bool = true

    func makeCoordinator() -> PhysSceneCoordinator {
        PhysSceneCoordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.delegate = context.coordinator
        view.rendersContinuously = continuousRendering
        // 降档明说：线A均衡档 60fps 封顶 + MSAA 2x（防发烫，化境红线）；
        // 高清资产全量随包不缩水，降的只是运行时采样/阴影档位。
        PhysHD.applyQuality(.balanced, to: view)
        view.isJitteringEnabled = false
        view.autoenablesDefaultLighting = false
        view.allowsCameraControl = false   // 自研相机，yaw 无钳制
        view.backgroundColor = physColor(0x071426)
        context.coordinator.attach(view)
        context.coordinator.apply(self, force: true)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        context.coordinator.apply(self, force: false)
    }
}

final class PhysSceneCoordinator: NSObject,
    SCNSceneRendererDelegate, UIGestureRecognizerDelegate {
    private var scene = SCNScene()
    private var content = SCNNode()
    private var cameraNode = SCNNode()
    private var vectorsNode: SCNNode?
    private var labelsNode: SCNNode?
    private var ticks: [(Double, Double) -> Void] = []

    private var lastSignature = ""
    private var lastResetToken = -1
    private var lastCameraToken = -1
    private var pendingConfig: PhysSceneCanvas?
    private var buildWork: DispatchWorkItem?
    private var lastBuildAt = Date.distantPast

    private var playing = true
    private var speed = 1.0
    private var simTime = 0.0
    private var lastWall: TimeInterval = 0

    // 步骤演出（线C）：scrub 时间轴 / 自动化 rig / 镜头目标 / 按需渲染
    private weak var hostView: SCNView?
    private var continuousRendering = true
    private var scrubMode = false
    private var overlayNode = SCNNode()
    private var stepRig: PhysStepRig?
    private var lastOverlayKey = ""
    private var cameraGoal: PhysCameraGoal?
    private var lastCameraGoalToken = -1

    // 轨道相机状态：yaw 无钳制（360° 自由），pitch ±80°，距离捏合
    private var yaw = 0.52
    private var pitch = 0.40
    private var distance = 11.5
    private var target = SCNVector3(0, 0.05, 0)
    private var yawVel = 0.0
    private var pitchVel = 0.0
    private var dragging = false

    func attach(_ view: SCNView) {
        hostView = view
        buildStage()
        scene.rootNode.addChildNode(overlayNode)
        view.scene = scene
        view.pointOfView = cameraNode
        let pan = UIPanGestureRecognizer(
            target: self, action: #selector(handlePan(_:)))
        pan.maximumNumberOfTouches = 1
        view.addGestureRecognizer(pan)
        let pan2 = UIPanGestureRecognizer(
            target: self, action: #selector(handlePan2(_:)))
        pan2.minimumNumberOfTouches = 2
        pan2.maximumNumberOfTouches = 2
        pan2.delegate = self
        view.addGestureRecognizer(pan2)
        let pinch = UIPinchGestureRecognizer(
            target: self, action: #selector(handlePinch(_:)))
        pinch.delegate = self
        view.addGestureRecognizer(pinch)
        let tap = UITapGestureRecognizer(
            target: self, action: #selector(handleDoubleTap(_:)))
        tap.numberOfTapsRequired = 2
        view.addGestureRecognizer(tap)
        placeCamera()
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool { true }

    // MARK: 配置应用（参数变化节流重建，滑杆拖动不卡）

    func apply(_ cfg: PhysSceneCanvas, force: Bool) {
        playing = cfg.playing
        speed = cfg.speed
        continuousRendering = cfg.continuousRendering
        scrubMode = cfg.scrubTime != nil
        if cfg.cameraGoalToken != lastCameraGoalToken {
            lastCameraGoalToken = cfg.cameraGoalToken
            if !force, let goal = cfg.cameraGoal {
                cameraGoal = goal
                hostView?.rendersContinuously = true
            }
        }
        applyStepOverlay(cfg.stepOverlay)
        if cfg.cameraToken != lastCameraToken {
            lastCameraToken = cfg.cameraToken
            if !force { resetCamera(animated: true) }
        }
        var rebuild = force
        if cfg.resetToken != lastResetToken {
            lastResetToken = cfg.resetToken
            simTime = 0
            rebuild = true
        }
        let sig = signature(cfg)
        if sig != lastSignature {
            lastSignature = sig
            rebuild = true
        }
        vectorsNode?.isHidden = !cfg.showVectors
        labelsNode?.isHidden = !cfg.showLabels
        if !rebuild, let scrub = cfg.scrubTime {
            integrateTicks(to: scrub)
        }
        if !continuousRendering { hostView?.setNeedsDisplay() }
        guard rebuild else { return }
        pendingConfig = cfg
        let elapsed = Date().timeIntervalSince(lastBuildAt)
        if force || elapsed > 0.045 {
            buildPending()
        } else {
            // 拖动中节流：45ms 后补建，保证停手时场景与读数一致
            buildWork?.cancel()
            let work = DispatchWorkItem { [weak self] in
                self?.buildPending()
            }
            buildWork = work
            DispatchQueue.main.asyncAfter(
                deadline: .now() + 0.05, execute: work)
        }
    }

    private func signature(_ cfg: PhysSceneCanvas) -> String {
        let vals = cfg.values.keys.sorted()
            .map { "\($0)=\(String(format: "%.4f", cfg.values[$0] ?? 0))" }
            .joined(separator: ",")
        return "\(cfg.kind)|\(cfg.micro)|\(vals)"
    }

    private func buildPending() {
        guard let cfg = pendingConfig else { return }
        pendingConfig = nil
        lastBuildAt = Date()
        for child in content.childNodes { child.removeFromParentNode() }
        let builder = PhysBuilder(values: cfg.values, micro: cfg.micro)
        PhysScenes.build(kind: cfg.kind, builder)
        content.addChildNode(builder.root)
        vectorsNode = builder.vectors
        labelsNode = builder.labels
        builder.vectors.isHidden = !cfg.showVectors
        builder.labels.isHidden = !cfg.showLabels
        ticks = builder.ticks
        if let scrub = cfg.scrubTime {
            simTime = 0
            integrateTicks(to: scrub)
        } else {
            runTicks(dt: 0)
        }
        if !continuousRendering { hostView?.setNeedsDisplay() }
    }

    /// scrub 子步进积分：dt 积分场景（竖直圆周 ODE / 气体分子）拖进度
    /// 时按 1/60 子步从当前时刻积到目标时刻，前后拖都成立。
    private func integrateTicks(to target: Double) {
        let delta = target - simTime
        if abs(delta) < 1e-6 {
            simTime = target
            runTicks(dt: 0)
            return
        }
        let steps = min(max(Int(abs(delta) * 60), 1), 1200)
        let h = delta / Double(steps)
        for _ in 0..<steps {
            simTime += h
            runTicks(dt: h)
        }
        simTime = target
    }

    private func applyStepOverlay(_ state: PhysStepOverlayState?) {
        guard let state else {
            if stepRig != nil {
                stepRig = nil
                lastOverlayKey = ""
                for child in overlayNode.childNodes {
                    child.removeFromParentNode()
                }
            }
            return
        }
        let key = "\(state.action)|\(state.focus)|\(state.stepIndex)"
        if key != lastOverlayKey || stepRig == nil {
            lastOverlayKey = key
            for child in overlayNode.childNodes {
                child.removeFromParentNode()
            }
            let rig = PhysStepRig(state: state)
            overlayNode.addChildNode(rig.root)
            stepRig = rig
        }
        stepRig?.update(progress: state.progress)
    }

    // MARK: 动画时钟（渲染线程；只移动节点，不建几何）

    func renderer(_ renderer: SCNSceneRenderer,
                  updateAtTime time: TimeInterval) {
        let dt = lastWall == 0 ? 0 : min(time - lastWall, 0.05)
        lastWall = time
        if playing && !scrubMode {
            simTime += dt * speed
            runTicks(dt: dt * speed)
        }
        if let goal = cameraGoal, !dragging {
            // 步骤镜头编排：指数趋近目标机位（yaw 走最短弧）
            let k = 1 - exp(-3.4 * max(dt, 0.001))
            var dyaw = goal.yaw - yaw
            while dyaw > Double.pi { dyaw -= 2 * Double.pi }
            while dyaw < -Double.pi { dyaw += 2 * Double.pi }
            yaw += dyaw * k
            pitch += (goal.pitch - pitch) * k
            distance += (goal.distance - distance) * k
            placeCamera()
            if abs(dyaw) < 0.004
                && abs(goal.pitch - pitch) < 0.004
                && abs(goal.distance - distance) < 0.03 {
                cameraGoal = nil
                if !continuousRendering {
                    hostView?.rendersContinuously = false
                    hostView?.setNeedsDisplay()
                }
            }
        }
        if !dragging && (abs(yawVel) > 0.001 || abs(pitchVel) > 0.001) {
            yaw += yawVel * dt
            pitch = physClamp(pitch + pitchVel * dt, -1.396, 1.396)
            let decay = exp(-3.2 * dt)
            yawVel *= decay
            pitchVel *= decay
            placeCamera()
            if abs(yawVel) <= 0.001 && abs(pitchVel) <= 0.001
                && !continuousRendering && cameraGoal == nil {
                hostView?.rendersContinuously = false
                hostView?.setNeedsDisplay()
            }
        }
    }

    private func runTicks(dt: Double) {
        let current = ticks
        for tick in current { tick(simTime, dt) }
    }

    // MARK: 相机手势

    @objc private func handlePan(_ gr: UIPanGestureRecognizer) {
        let t = gr.translation(in: gr.view)
        let v = gr.velocity(in: gr.view)
        switch gr.state {
        case .began:
            dragging = true
            cameraGoal = nil
            yawVel = 0; pitchVel = 0
            hostView?.rendersContinuously = true
        case .changed:
            yaw -= Double(t.x) * 0.006
            pitch = physClamp(pitch + Double(t.y) * 0.006,
                              -1.396, 1.396)   // ±80°
            placeCamera()
        case .ended, .cancelled:
            dragging = false
            yawVel = -Double(v.x) * 0.006    // 惯性
            pitchVel = Double(v.y) * 0.006
            if !continuousRendering
                && abs(yawVel) <= 0.001 && abs(pitchVel) <= 0.001 {
                hostView?.rendersContinuously = false
                hostView?.setNeedsDisplay()
            }
        default: break
        }
        gr.setTranslation(.zero, in: gr.view)
    }

    @objc private func handlePan2(_ gr: UIPanGestureRecognizer) {
        let t = gr.translation(in: gr.view)
        if gr.state == .changed {
            // 双指平移注视点（相机右/上方向），钳制防丢场景
            let right = SCNVector3(Float(cos(yaw)), 0, Float(-sin(yaw)))
            let scale = Float(distance) * 0.0016
            target = pvAdd(target, pvScale(right, -Float(t.x) * scale))
            target.y += Float(t.y) * scale
            target.x = physClamp(target.x, -3.5, 3.5)
            target.y = physClamp(target.y, -2, 3)
            target.z = physClamp(target.z, -3.5, 3.5)
            placeCamera()
            if !continuousRendering { hostView?.setNeedsDisplay() }
        }
        gr.setTranslation(.zero, in: gr.view)
    }

    @objc private func handlePinch(_ gr: UIPinchGestureRecognizer) {
        if gr.state == .changed {
            cameraGoal = nil
            distance = physClamp(distance / Double(gr.scale), 4.5, 22)
            placeCamera()
            if !continuousRendering { hostView?.setNeedsDisplay() }
        }
        gr.scale = 1
    }

    @objc private func handleDoubleTap(_ gr: UITapGestureRecognizer) {
        resetCamera(animated: true)
    }

    private func resetCamera(animated: Bool) {
        yawVel = 0; pitchVel = 0
        let apply = {
            self.yaw = 0.52; self.pitch = 0.40
            self.distance = 11.5
            self.target = SCNVector3(0, 0.05, 0)
            self.placeCamera()
        }
        if animated {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.5
            SCNTransaction.animationTimingFunction =
                CAMediaTimingFunction(name: .easeInEaseOut)
            apply()
            SCNTransaction.commit()
        } else { apply() }
    }

    private func placeCamera() {
        let cp = cos(pitch)
        cameraNode.position = SCNVector3(
            target.x + Float(distance * cp * sin(yaw)),
            target.y + Float(distance * sin(pitch)),
            target.z + Float(distance * cp * cos(yaw)))
        cameraNode.look(at: target)
    }

    // MARK: 舞台（深蓝展厅 + 反射地面 + 机械键盘质感展台）

    private func buildStage() {
        // 线A舞台：高清展厅背景 + IBL（资产缺失才回退程序纹理，不白屏）
        if PhysHD.texture("stage_backdrop_albedo") != nil {
            PhysHD.applyStage(to: scene)
        } else {
            scene.background.contents = PhysTextures.stageBackground
            scene.lightingEnvironment.contents = PhysTextures.environment
            scene.lightingEnvironment.intensity = 0.8
            scene.fogColor = physColor(0x0A1E3A)
            scene.fogStartDistance = 18
            scene.fogEndDistance = 42
        }

        let camera = SCNCamera()
        camera.fieldOfView = 40
        camera.zNear = 0.1
        camera.zFar = 90
        PhysHD.applyExposureGuard(to: camera)   // 曝光封顶防白曝光
        cameraNode.camera = camera
        scene.rootNode.addChildNode(cameraNode)

        // 环境光 + 主光（唯一投影光）+ 冷补光 + 轮廓光 + 台面点光
        addLight(type: .ambient, intensity: 250, hex: 0xBFD9F2,
                 pos: SCNVector3(0, 6, 0), shadow: false)
        addLight(type: .directional, intensity: 1150, hex: 0xFFF1DE,
                 pos: SCNVector3(5, 8, 6), shadow: true)
        addLight(type: .directional, intensity: 360, hex: 0x9FC8FF,
                 pos: SCNVector3(-6, 3, 4), shadow: false)
        addLight(type: .directional, intensity: 680, hex: 0x7FE7FF,
                 pos: SCNVector3(-4, 6, -6), shadow: false)
        let accent = SCNLight()
        accent.type = .omni
        accent.intensity = 320
        accent.color = physColor(0x66CCFF)
        accent.attenuationStartDistance = 0.5
        accent.attenuationEndDistance = 9
        let accentNode = SCNNode()
        accentNode.light = accent
        accentNode.position = SCNVector3(0, 3.2, 3)
        scene.rootNode.addChildNode(accentNode)

        // 反射地面
        let floor = SCNFloor()
        floor.reflectivity = 0.22
        floor.reflectionFalloffStart = 0
        floor.reflectionFalloffEnd = 6
        let floorMat = PhysMat.hdTiled("dark_anodized", repeat: 8)
            ?? PhysMat.pbr(0x0B1D38, roughness: 0.32, metalness: 0.25)
        floor.firstMaterial = floorMat
        let floorNode = SCNNode(geometry: floor)
        floorNode.position = SCNVector3(0, -2.22, 0)
        scene.rootNode.addChildNode(floorNode)

        // 展台：倒角厚台面（机械键盘键帽质感）+ 发光收边 + 网格
        let stage = SCNNode()
        let topGeo = SCNBox(width: 10, height: 0.38, length: 6.8,
                            chamferRadius: 0.09)
        // 展台台面走线A深蓝阳极氧化 PBR（对齐化境机械键盘质感）
        topGeo.firstMaterial = PhysMat.hdTiled("dark_anodized", repeat: 5)
            ?? PhysMat.pbr(0x16345E, roughness: 0.36, metalness: 0.38)
        let top = SCNNode(geometry: topGeo)
        top.position = SCNVector3(0, -2.03, 0)
        stage.addChildNode(top)
        let skirtGeo = SCNBox(width: 10.5, height: 0.22, length: 7.3,
                              chamferRadius: 0.08)
        skirtGeo.firstMaterial = PhysMat.hdTiled("rubber_mat", repeat: 6)
            ?? PhysMat.pbr(0x0C2142, roughness: 0.45, metalness: 0.45)
        let skirt = SCNNode(geometry: skirtGeo)
        skirt.position = SCNVector3(0, -2.28, 0)
        stage.addChildNode(skirt)
        let trimMat = PhysMat.glow(0x22D3EE, alpha: 0.9)
        for (w, l, x, z) in [(10.02, 0.05, 0.0, 3.41),
                             (10.02, 0.05, 0.0, -3.41),
                             (0.05, 6.82, 5.01, 0.0),
                             (0.05, 6.82, -5.01, 0.0)] {
            let bar = SCNNode(geometry: SCNBox(
                width: CGFloat(w), height: 0.045,
                length: CGFloat(l), chamferRadius: 0.02))
            bar.geometry?.firstMaterial = trimMat
            bar.position = SCNVector3(Float(x), -1.86, Float(z))
            stage.addChildNode(bar)
        }
        let gridMat = PhysMat.glow(0x2E6FB8, alpha: 0.35)
        for i in -4...4 {
            let line = SCNNode(geometry: SCNBox(
                width: 0.018, height: 0.012, length: 6.4,
                chamferRadius: 0))
            line.geometry?.firstMaterial = gridMat
            line.position = SCNVector3(Float(i), -1.835, 0)
            stage.addChildNode(line)
        }
        for i in -3...3 {
            let line = SCNNode(geometry: SCNBox(
                width: 9.6, height: 0.012, length: 0.018,
                chamferRadius: 0))
            line.geometry?.firstMaterial = gridMat
            line.position = SCNVector3(0, -1.835, Float(i))
            stage.addChildNode(line)
        }
        // 背景中央微辉光（景深感），billboard 永正对相机
        let halo = SCNNode(geometry: SCNPlane(width: 15, height: 15))
        let haloMat = SCNMaterial()
        haloMat.lightingModel = .constant
        haloMat.diffuse.contents = PhysTextures.radialGlow
        haloMat.blendMode = .add
        haloMat.writesToDepthBuffer = false
        haloMat.isDoubleSided = true
        halo.geometry?.firstMaterial = haloMat
        halo.position = SCNVector3(0, 0.6, -7.5)
        halo.renderingOrder = -10
        stage.addChildNode(halo)
        scene.rootNode.addChildNode(stage)
        scene.rootNode.addChildNode(content)
    }

    private func addLight(type: SCNLight.LightType, intensity: CGFloat,
                          hex: UInt32, pos: SCNVector3, shadow: Bool) {
        let light = SCNLight()
        light.type = type
        light.intensity = intensity
        light.color = physColor(hex)
        if shadow {
            light.castsShadow = true
            light.shadowMode = .deferred
            light.shadowMapSize = CGSize(width: 1024, height: 1024)
            light.shadowRadius = 4
            light.shadowBias = 0.004
            light.shadowSampleCount = 8
            light.shadowColor = UIColor(white: 0, alpha: 0.42)
            light.orthographicScale = 7.5
            light.zNear = 1
            light.zFar = 40
        }
        let node = SCNNode()
        node.light = light
        node.position = pos
        if type == .directional {
            node.look(at: SCNVector3(0, -0.4, 0))
        }
        scene.rootNode.addChildNode(node)
    }
}

// MARK: - 基础工具（全部 phys 前缀，避免与 App 其它文件符号冲突）

func physColor(_ hex: UInt32, alpha: CGFloat = 1) -> UIColor {
    UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func physClamp<T: Comparable>(_ v: T, _ lo: T, _ hi: T) -> T {
    min(max(v, lo), hi)
}

func pv(_ x: Double, _ y: Double, _ z: Double) -> SCNVector3 {
    SCNVector3(Float(x), Float(y), Float(z))
}
func pvAdd(_ a: SCNVector3, _ b: SCNVector3) -> SCNVector3 {
    SCNVector3(a.x + b.x, a.y + b.y, a.z + b.z)
}
func pvSub(_ a: SCNVector3, _ b: SCNVector3) -> SCNVector3 {
    SCNVector3(a.x - b.x, a.y - b.y, a.z - b.z)
}
func pvScale(_ a: SCNVector3, _ s: Float) -> SCNVector3 {
    SCNVector3(a.x * s, a.y * s, a.z * s)
}
func pvLen(_ a: SCNVector3) -> Float {
    sqrt(a.x * a.x + a.y * a.y + a.z * a.z)
}
func pvNorm(_ a: SCNVector3) -> SCNVector3 {
    let l = pvLen(a)
    return l < 1e-6 ? SCNVector3(0, 1, 0) : pvScale(a, 1 / l)
}
func pvCross(_ a: SCNVector3, _ b: SCNVector3) -> SCNVector3 {
    SCNVector3(a.y * b.z - a.z * b.y,
               a.z * b.x - a.x * b.z,
               a.x * b.y - a.y * b.x)
}
func pvDot(_ a: SCNVector3, _ b: SCNVector3) -> Float {
    a.x * b.x + a.y * b.y + a.z * b.z
}
/// 把节点本地 +Y 轴对齐到 dir（箭头/杆件定向）
func physOrientY(_ node: SCNNode, _ dir: SCNVector3) {
    let d = pvNorm(dir)
    let up = SCNVector3(0, 1, 0)
    let axis = pvCross(up, d)
    let axisLen = pvLen(axis)
    let dot = physClamp(pvDot(up, d), -1, 1)
    if axisLen < 1e-5 {
        node.rotation = dot > 0 ? SCNVector4(0, 1, 0, 0)
                                : SCNVector4(1, 0, 0, Float.pi)
    } else {
        node.rotation = SCNVector4(axis.x / axisLen, axis.y / axisLen,
                                   axis.z / axisLen, acos(dot))
    }
}

// MARK: - 程序材质与纹理（无外部资产；标量 PBR 防品红/白曝光）

enum PhysMat {
    private static var cache: [String: SCNMaterial] = [:]

    /// 线A高清 PBR 材质（四图齐全）；资产缺失返回 nil 走程序回退，
    /// 绝不以中性灰冒充高清材质（missingAssets 闸门另行核对）。
    static func hd(_ name: String) -> SCNMaterial? {
        guard PhysHD.texture(name + "_albedo") != nil else { return nil }
        return PhysHD.material(name)
    }

    /// 平铺版 HD 材质（舞台/地面大面 UV 0-1 会拉长拉丝纹理，
    /// 克隆材质并对四图统一 contentsTransform 平铺）
    static func hdTiled(_ name: String, repeat r: Float) -> SCNMaterial? {
        guard let base = hd(name),
              let m = base.copy() as? SCNMaterial else { return nil }
        let t = SCNMatrix4MakeScale(r, r, 1)
        for prop in [m.diffuse, m.roughness, m.metalness, m.normal] {
            prop.contentsTransform = t
            prop.wrapS = .repeat
            prop.wrapT = .repeat
        }
        return m
    }

    static func pbr(_ hex: UInt32, roughness: CGFloat = 0.42,
                    metalness: CGFloat = 0.1,
                    alpha: CGFloat = 1) -> SCNMaterial {
        let key = "p\(hex)-\(roughness)-\(metalness)-\(alpha)"
        if let m = cache[key] { return m }
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = physColor(hex, alpha: alpha)
        m.roughness.contents = roughness
        m.metalness.contents = metalness
        if alpha < 1 {
            m.blendMode = .alpha
            m.writesToDepthBuffer = false
        }
        cache[key] = m
        return m
    }

    /// 自发光（轨迹/场线/箭头）：constant 光照 + emission，Bloom 起辉
    static func glow(_ hex: UInt32, alpha: CGFloat = 1) -> SCNMaterial {
        let key = "g\(hex)-\(alpha)"
        if let m = cache[key] { return m }
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = physColor(hex, alpha: alpha)
        m.emission.contents = physColor(hex)
        m.emission.intensity = 0.85
        if alpha < 1 {
            m.blendMode = .alpha
            m.writesToDepthBuffer = false
        }
        cache[key] = m
        return m
    }

    /// 独立自发光材质（灯丝/发光体需逐帧改强度，不走缓存）
    static func glowUnique(_ hex: UInt32) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = physColor(hex)
        m.emission.contents = physColor(hex)
        m.emission.intensity = 1
        return m
    }

    /// 玻璃：低粗糙 + 半透明 + 单面剔除，避免双面叠加发白成实心柱
    static func glass(_ hex: UInt32 = 0xBFE6F5,
                      alpha: CGFloat = 0.20) -> SCNMaterial {
        // 线A玻璃/透镜透明特例（单面剔除防发白）；带色玻璃仍走程序版
        if hex == 0xBFE6F5, let m = hd("glass_clear") { return m }
        let key = "glass\(hex)-\(alpha)"
        if let m = cache[key] { return m }
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = physColor(hex, alpha: alpha)
        m.roughness.contents = CGFloat(0.10)
        m.metalness.contents = CGFloat(0)
        m.fresnelExponent = 2.2
        m.blendMode = .alpha
        m.writesToDepthBuffer = false
        m.isDoubleSided = false
        cache[key] = m
        return m
    }

    static func wood() -> SCNMaterial {
        if let m = hd("wood_bench") { return m }
        if let m = cache["wood"] { return m }
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = PhysTextures.wood
        m.roughness.contents = CGFloat(0.62)
        m.metalness.contents = CGFloat(0)
        cache["wood"] = m
        return m
    }

    static func brushed(_ hex: UInt32) -> SCNMaterial {
        let key = "brush\(hex)"
        if let m = cache[key] { return m }
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = physColor(hex)
        // 线A拉丝钢粗糙度/法线/金属度图（色调仍按场景 hex）
        m.roughness.contents = PhysHD.texture("brushed_steel_roughness")
            ?? PhysTextures.brushedRoughness
        if let n = PhysHD.texture("brushed_steel_normal") {
            m.normal.contents = n
        }
        if let mt = PhysHD.texture("brushed_steel_metalness") {
            m.metalness.contents = mt
        } else {
            m.metalness.contents = CGFloat(0.92)
        }
        cache[key] = m
        return m
    }

    // 常用器材材质（线A高清 PBR 优先，缺失回退程序标量 PBR）
    static var steel: SCNMaterial {
        hd("brushed_steel") ?? brushed(0xC7D2DE)
    }
    static var darkMetal: SCNMaterial {
        hd("dark_anodized")
            ?? pbr(0x2B3648, roughness: 0.38, metalness: 0.85)
    }
    static var copper: SCNMaterial {
        hd("copper") ?? pbr(0xC47B4A, roughness: 0.30, metalness: 0.95)
    }
    static var brass: SCNMaterial {
        hd("brass") ?? pbr(0xD9A441, roughness: 0.28, metalness: 0.95)
    }
    static var rubber: SCNMaterial {
        hd("rubber_mat") ?? pbr(0x1C2129, roughness: 0.9, metalness: 0)
    }
    static var whitePlastic: SCNMaterial {
        hd("white_enamel")
            ?? pbr(0xEEF2F6, roughness: 0.35, metalness: 0.05)
    }
    static var redPlastic: SCNMaterial {
        hd("red_enamel") ?? pbr(0xD63A2F, roughness: 0.38, metalness: 0.05)
    }
    static var bluePlastic: SCNMaterial {
        hd("blue_enamel") ?? pbr(0x2563EB, roughness: 0.38, metalness: 0.05)
    }
}

enum PhysTextures {
    private static var cache: [String: UIImage] = [:]

    private static func make(_ key: String, _ size: CGSize,
                             _ draw: (CGContext, CGSize) -> Void) -> UIImage {
        if let img = cache[key] { return img }
        let img = UIGraphicsImageRenderer(size: size).image { ctx in
            draw(ctx.cgContext, size)
        }
        cache[key] = img
        return img
    }

    /// 深海蓝渐变舞台背景（线A高清展厅图优先）
    static var stageBackground: UIImage {
        if let img = PhysHD.texture("stage_backdrop_albedo") {
            return img
        }
        return make("bg", CGSize(width: 512, height: 512)) { cg, size in
            let colors = [physColor(0x0D2B52).cgColor,
                          physColor(0x071426).cgColor,
                          physColor(0x030A18).cgColor] as CFArray
            let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                  colors: colors, locations: [0, 0.55, 1])!
            cg.drawLinearGradient(
                grad, start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: 0, y: size.height), options: [])
        }
    }

    /// IBL 环境图（线A等距柱状高清图优先，程序图回退）
    static var environment: UIImage {
        if let img = PhysHD.texture("environment_ibl_albedo") {
            return img
        }
        return make("env", CGSize(width: 512, height: 256)) { cg, size in
            let colors = [physColor(0x274B78).cgColor,
                          physColor(0x8FB6D9).cgColor,
                          physColor(0x3A2E22).cgColor,
                          physColor(0x0A1424).cgColor] as CFArray
            let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                  colors: colors,
                                  locations: [0, 0.48, 0.56, 1])!
            cg.drawLinearGradient(
                grad, start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: 0, y: size.height), options: [])
            cg.setFillColor(UIColor(white: 1, alpha: 0.9).cgColor)
            cg.fill(CGRect(x: 60, y: 42, width: 90, height: 26))
            cg.fill(CGRect(x: 330, y: 36, width: 60, height: 20))
            cg.setFillColor(physColor(0x66E0FF, alpha: 0.55).cgColor)
            cg.fill(CGRect(x: 0, y: 118, width: size.width, height: 5))
        }
    }

    static var radialGlow: UIImage {
        make("halo", CGSize(width: 256, height: 256)) { cg, size in
            let colors = [physColor(0x2E7FC4, alpha: 0.5).cgColor,
                          physColor(0x2E7FC4, alpha: 0).cgColor] as CFArray
            let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                  colors: colors, locations: [0, 1])!
            cg.drawRadialGradient(
                grad,
                startCenter: CGPoint(x: 128, y: 128), startRadius: 0,
                endCenter: CGPoint(x: 128, y: 128), endRadius: 128,
                options: [])
        }
    }

    /// 木纹（线A wood_bench 高清图优先，程序年轮回退）
    static var wood: UIImage {
        if let img = PhysHD.texture("wood_bench_albedo") {
            return img
        }
        return make("wood", CGSize(width: 256, height: 256)) { cg, size in
            cg.setFillColor(physColor(0x9A6B3F).cgColor)
            cg.fill(CGRect(origin: .zero, size: size))
            for i in 0..<64 {
                let y = CGFloat(i) * 4
                let shade = 0.5 + 0.5 * sin(Double(i) * 0.9)
                cg.setFillColor(UIColor(
                    red: 0.42 + 0.18 * CGFloat(shade),
                    green: 0.27 + 0.12 * CGFloat(shade),
                    blue: 0.14 + 0.06 * CGFloat(shade),
                    alpha: 0.55).cgColor)
                cg.fill(CGRect(x: 0, y: y, width: size.width, height: 2.4))
            }
            var seed: UInt64 = 42
            for _ in 0..<700 {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let x = CGFloat((seed >> 33) % 256)
                let y = CGFloat((seed >> 11) % 256)
                cg.setFillColor(UIColor(white: 0.25, alpha: 0.16).cgColor)
                cg.fill(CGRect(x: x, y: y, width: 2, height: 1))
            }
        }
    }

    /// 拉丝金属粗糙度图（线A高清图优先，程序横纹回退）
    static var brushedRoughness: UIImage {
        if let img = PhysHD.texture("brushed_steel_roughness") {
            return img
        }
        return make("brush", CGSize(width: 256, height: 256)) { cg, size in
            cg.setFillColor(UIColor(white: 0.34, alpha: 1).cgColor)
            cg.fill(CGRect(origin: .zero, size: size))
            var seed: UInt64 = 7
            for _ in 0..<900 {
                seed = seed &* 2862933555777941757 &+ 3037000493
                let y = CGFloat((seed >> 33) % 256)
                let gray = 0.24 + CGFloat((seed >> 11) % 40) / 100
                cg.setFillColor(UIColor(white: gray, alpha: 0.7).cgColor)
                cg.fill(CGRect(x: 0, y: y, width: size.width, height: 1))
            }
        }
    }

    /// 标签牌纹理：深底圆角 + 亮字，billboard 正读不镜像
    static func label(_ text: String, hex: UInt32) -> UIImage {
        let key = "lab-\(text)-\(hex)"
        if let img = cache[key] { return img }
        let font = UIFont.systemFont(ofSize: 44, weight: .bold)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font, .foregroundColor: physColor(hex)]
        let textSize = (text as NSString).size(withAttributes: attrs)
        let size = CGSize(width: textSize.width + 44,
                          height: textSize.height + 26)
        let img = UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let rect = CGRect(origin: .zero, size: size)
                .insetBy(dx: 2, dy: 2)
            let path = UIBezierPath(roundedRect: rect, cornerRadius: 18)
            cg.setFillColor(UIColor(red: 0.02, green: 0.07, blue: 0.16,
                                    alpha: 0.82).cgColor)
            path.fill()
            cg.setStrokeColor(physColor(hex, alpha: 0.75).cgColor)
            cg.setLineWidth(3)
            path.stroke()
            (text as NSString).draw(
                in: CGRect(x: 22, y: 13, width: textSize.width,
                           height: textSize.height),
                withAttributes: attrs)
        }
        cache[key] = img
        return img
    }

    /// 双缝干涉条纹屏纹理：I ∝ cos²，间距随参数实时重算
    static func fringes(spacingPx: CGFloat, hex: UInt32) -> UIImage {
        let key = "fr-\(Int(spacingPx))-\(hex)"
        if let img = cache[key] { return img }
        let size = CGSize(width: 512, height: 384)
        let base = physColor(hex)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        base.getRed(&r, green: &g, blue: &b, alpha: &a)
        let img = UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            cg.setFillColor(UIColor(white: 0.04, alpha: 1).cgColor)
            cg.fill(CGRect(origin: .zero, size: size))
            let spacing = max(spacingPx, 6)
            for x in stride(from: 0, to: 512, by: 2) {
                let phase = Double(x - 256) / Double(spacing) * Double.pi
                let dxn = Double(x - 256) / 230
                let env = exp(-dxn * dxn)
                let inten = CGFloat(pow(cos(phase), 2) * env)
                cg.setFillColor(UIColor(red: r * inten,
                                        green: g * inten,
                                        blue: b * inten, alpha: 1).cgColor)
                cg.fill(CGRect(x: CGFloat(x), y: 0, width: 2,
                               height: size.height))
            }
        }
        cache[key] = img
        return img
    }

    /// 行星表面（地球走线A earth 高清四图之 albedo，风格化大陆如实标注；
    /// 其它色行星走程序大陆斑块）
    static func planet(_ hex: UInt32) -> UIImage {
        if hex == 0x1B5FA8, let img = PhysHD.texture("earth_albedo") {
            return img
        }
        return make("planet\(hex)", CGSize(width: 512, height: 256)) { cg, size in
            cg.setFillColor(physColor(hex).cgColor)
            cg.fill(CGRect(origin: .zero, size: size))
            var seed: UInt64 = 99
            for _ in 0..<260 {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let x = CGFloat((seed >> 33) % 512)
                let y = 30 + CGFloat((seed >> 11) % 196)
                let rad = 4 + CGFloat((seed >> 5) % 26)
                let green = (seed >> 3) % 3 == 0
                cg.setFillColor((green ? physColor(0x2E8B57, alpha: 0.8)
                                       : physColor(0xC2B280, alpha: 0.75)).cgColor)
                cg.fillEllipse(in: CGRect(x: x, y: y,
                                          width: rad * 2, height: rad))
            }
            cg.setFillColor(UIColor(white: 1, alpha: 0.85).cgColor)
            cg.fill(CGRect(x: 0, y: 0, width: size.width, height: 16))
            cg.fill(CGRect(x: 0, y: size.height - 16,
                           width: size.width, height: 16))
            for _ in 0..<90 {
                seed = seed &* 2862933555777941757 &+ 3037000493
                let x = CGFloat((seed >> 33) % 512)
                let y = CGFloat((seed >> 11) % 256)
                cg.setFillColor(UIColor(white: 1, alpha: 0.35).cgColor)
                cg.fillEllipse(in: CGRect(x: x, y: y, width: 34, height: 7))
            }
        }
    }
}

// MARK: - 场景建造器：几何 / 管线 / 箭头 / 标签 / 图像面板 / 粒子流

final class PhysBuilder {
    let values: [String: Double]
    let micro: Bool
    let root = SCNNode()
    let vectors = SCNNode()
    let labels = SCNNode()
    var ticks: [(Double, Double) -> Void] = []

    init(values: [String: Double], micro: Bool) {
        self.values = values
        self.micro = micro
        root.addChildNode(vectors)
        root.addChildNode(labels)
    }

    func p(_ key: String, _ def: Double) -> Double {
        values[key] ?? def
    }
    func tick(_ f: @escaping (Double, Double) -> Void) { ticks.append(f) }

    @discardableResult
    func add(_ node: SCNNode, to parent: SCNNode? = nil) -> SCNNode {
        (parent ?? root).addChildNode(node)
        return node
    }

    /// 线A逐件建模器材（OBJ 原型克隆，共享几何/高清 PBR 材质）。
    /// 模型原点在底座中心、y=0 为底面；pos 为底座落点（展台面 y=-1.84）。
    /// 资产缺失返回 nil，调用方保留程序器材兜底，不空屏不崩。
    @discardableResult
    func hdModel(_ name: String, at pos: SCNVector3,
                 scale: Double = 0.6, rotY: Double = 0,
                 hide: [String] = []) -> SCNNode? {
        guard let node = PhysHD.modelNode(name) else { return nil }
        node.position = pos
        node.scale = SCNVector3(Float(scale), Float(scale), Float(scale))
        node.eulerAngles = pv(0, rotY, 0)
        if !hide.isEmpty {
            PhysHD.hideGroups(in: node, names: hide)
        }
        add(node)
        return node
    }

    // MARK: 基础几何（高分段：球 48、柱 40，面数拉满不偷懒）

    @discardableResult
    func box(_ w: Double, _ h: Double, _ d: Double, _ mat: SCNMaterial,
             at pos: SCNVector3, rot: SCNVector3 = SCNVector3Zero,
             chamfer: Double = 0.02, to parent: SCNNode? = nil) -> SCNNode {
        let geo = SCNBox(width: CGFloat(w), height: CGFloat(h),
                         length: CGFloat(d),
                         chamferRadius: CGFloat(min(chamfer, min(w, h) / 2.01)))
        geo.firstMaterial = mat
        let n = SCNNode(geometry: geo)
        n.position = pos
        n.eulerAngles = rot
        return add(n, to: parent)
    }

    @discardableResult
    func sphere(_ r: Double, _ mat: SCNMaterial, at pos: SCNVector3,
                scale: SCNVector3 = SCNVector3(1, 1, 1),
                to parent: SCNNode? = nil) -> SCNNode {
        let geo = SCNSphere(radius: CGFloat(r))
        geo.segmentCount = 48
        geo.firstMaterial = mat
        let n = SCNNode(geometry: geo)
        n.position = pos
        n.scale = scale
        return add(n, to: parent)
    }

    @discardableResult
    func cyl(_ r: Double, _ h: Double, _ mat: SCNMaterial,
             at pos: SCNVector3, rot: SCNVector3 = SCNVector3Zero,
             to parent: SCNNode? = nil) -> SCNNode {
        let geo = SCNCylinder(radius: CGFloat(r), height: CGFloat(h))
        geo.radialSegmentCount = 40
        geo.firstMaterial = mat
        let n = SCNNode(geometry: geo)
        n.position = pos
        n.eulerAngles = rot
        return add(n, to: parent)
    }

    @discardableResult
    func cone(_ rBottom: Double, _ rTop: Double, _ h: Double,
              _ mat: SCNMaterial, at pos: SCNVector3,
              rot: SCNVector3 = SCNVector3Zero,
              to parent: SCNNode? = nil) -> SCNNode {
        let geo = SCNCone(topRadius: CGFloat(rTop),
                          bottomRadius: CGFloat(rBottom),
                          height: CGFloat(h))
        geo.radialSegmentCount = 40
        geo.firstMaterial = mat
        let n = SCNNode(geometry: geo)
        n.position = pos
        n.eulerAngles = rot
        return add(n, to: parent)
    }

    @discardableResult
    func torus(_ ring: Double, _ pipe: Double, _ mat: SCNMaterial,
               at pos: SCNVector3, rot: SCNVector3 = SCNVector3Zero,
               to parent: SCNNode? = nil) -> SCNNode {
        let geo = SCNTorus(ringRadius: CGFloat(ring),
                           pipeRadius: CGFloat(pipe))
        geo.ringSegmentCount = 72
        geo.pipeSegmentCount = 20
        geo.firstMaterial = mat
        let n = SCNNode(geometry: geo)
        n.position = pos
        n.eulerAngles = rot
        return add(n, to: parent)
    }

    @discardableResult
    func plane(_ w: Double, _ h: Double, _ mat: SCNMaterial,
               at pos: SCNVector3, rot: SCNVector3 = SCNVector3Zero,
               to parent: SCNNode? = nil) -> SCNNode {
        let geo = SCNPlane(width: CGFloat(w), height: CGFloat(h))
        geo.firstMaterial = mat
        let n = SCNNode(geometry: geo)
        n.position = pos
        n.eulerAngles = rot
        return add(n, to: parent)
    }

    // MARK: 杆 / 管线 / 虚线

    /// 两点间圆杆（单位圆柱缩放，动态杆可 setRod 复用）
    @discardableResult
    func rod(from: SCNVector3, to: SCNVector3, r: Double,
             _ mat: SCNMaterial, to parent: SCNNode? = nil) -> SCNNode {
        let geo = SCNCylinder(radius: 1, height: 1)
        geo.radialSegmentCount = 20
        geo.firstMaterial = mat
        let n = SCNNode(geometry: geo)
        setRod(n, from: from, to: to, r: r)
        return add(n, to: parent)
    }

    func setRod(_ node: SCNNode, from: SCNVector3, to: SCNVector3,
                r: Double) {
        let dir = pvSub(to, from)
        let len = max(pvLen(dir), 1e-5)
        node.position = pvScale(pvAdd(from, to), 0.5)
        node.scale = SCNVector3(Float(r), len, Float(r))
        physOrientY(node, dir)
    }

    /// 沿折线扫掠的发光管（轨迹/场线/导线），接头补球防断口
    func tube(_ points: [SCNVector3], r: Double, _ mat: SCNMaterial,
              to parent: SCNNode? = nil, joints: Bool = true) {
        guard points.count > 1 else { return }
        let group = SCNNode()
        for i in 0..<(points.count - 1) {
            _ = rod(from: points[i], to: points[i + 1], r: r, mat,
                    to: group)
        }
        if joints {
            for pt in points {
                _ = sphere(r, mat, at: pt, to: group)
            }
        }
        add(group, to: parent)
    }

    func dashed(from: SCNVector3, to: SCNVector3, _ mat: SCNMaterial,
                r: Double = 0.016, dash: Double = 0.14) {
        let dir = pvSub(to, from)
        let len = Double(pvLen(dir))
        guard len > 0.01 else { return }
        let unit = pvScale(dir, Float(1 / len))
        var s = 0.0
        while s < len {
            let e = min(s + dash, len)
            _ = rod(from: pvAdd(from, pvScale(unit, Float(s))),
                    to: pvAdd(from, pvScale(unit, Float(e))),
                    r: r, mat)
            s += dash * 1.9
        }
    }

    /// 水平圆环（XZ 平面）
    func ringXZ(center: SCNVector3, radius: Double, pipe: Double,
                _ mat: SCNMaterial, to parent: SCNNode? = nil) {
        _ = torus(radius, pipe, mat, at: center,
                  rot: pv(Double.pi / 2, 0, 0), to: parent)
    }

    /// 圆弧折线点（XY 平面，角度弧度）
    func arcPoints(center: SCNVector3, radius: Double,
                   from a0: Double, to a1: Double,
                   steps: Int = 40) -> [SCNVector3] {
        (0...steps).map { i in
            let a = a0 + (a1 - a0) * Double(i) / Double(steps)
            return pv(Double(center.x) + radius * cos(a),
                      Double(center.y) + radius * sin(a),
                      Double(center.z))
        }
    }

    /// 螺旋线点（轴向 x，弹簧/螺线管）
    func helixX(from x0: Double, to x1: Double, y: Double, z: Double,
                radius: Double, turns: Double,
                stepsPerTurn: Int = 18) -> [SCNVector3] {
        let steps = max(Int(turns * Double(stepsPerTurn)), 8)
        return (0...steps).map { i in
            let t = Double(i) / Double(steps)
            let a = t * turns * 2 * Double.pi
            return pv(x0 + (x1 - x0) * t,
                      y + radius * cos(a), z + radius * sin(a))
        }
    }

    // MARK: 矢量箭头（力/速度/场，可开关）

    /// 沿 +Y 建造的箭头组（原点在尾），动态场景 tick 中定向/缩放
    func makeArrow(length: Double, hex: UInt32,
                   r: Double = 0.045) -> SCNNode {
        let group = SCNNode()
        let mat = PhysMat.glow(hex)
        let shaftLen = max(length - 0.22, length * 0.6)
        _ = cyl(r, shaftLen, mat, at: pv(0, shaftLen / 2, 0), to: group)
        _ = cone(r * 2.6, 0, 0.24, mat,
                 at: pv(0, shaftLen + 0.11, 0), to: group)
        return group
    }

    @discardableResult
    func arrow(from: SCNVector3, dir: SCNVector3, length: Double,
               hex: UInt32, label: String? = nil,
               r: Double = 0.045) -> SCNNode {
        let a = makeArrow(length: length, hex: hex, r: r)
        a.position = from
        physOrientY(a, dir)
        vectors.addChildNode(a)
        if let label {
            let tip = pvAdd(from,
                            pvScale(pvNorm(dir), Float(length + 0.22)))
            lab(label, at: tip, hex: hex, scale: 0.8)
        }
        return a
    }

    // MARK: 标签（billboard sprite，正读不镜像）

    @discardableResult
    func lab(_ text: String, at pos: SCNVector3,
             hex: UInt32 = 0xE8F4FF, scale: Double = 1) -> SCNNode {
        let img = PhysTextures.label(text, hex: hex)
        let aspect = img.size.width / max(img.size.height, 1)
        let h = 0.30 * scale
        let mat = SCNMaterial()
        mat.lightingModel = .constant
        mat.diffuse.contents = img
        mat.blendMode = .alpha
        mat.writesToDepthBuffer = false
        mat.isDoubleSided = true
        let geo = SCNPlane(width: CGFloat(h * Double(aspect)),
                           height: CGFloat(h))
        geo.firstMaterial = mat
        let n = SCNNode(geometry: geo)
        n.position = pos
        n.renderingOrder = 40
        n.constraints = [SCNBillboardConstraint()]
        labels.addChildNode(n)
        return n
    }

    // MARK: 坐标轴 / 支架 / 仪表 / 灯泡

    func axes(at origin: SCNVector3, len: Double = 1.1) {
        arrow(from: origin, dir: pv(1, 0, 0), length: len,
              hex: 0xFF6B6B, label: "x", r: 0.028)
        arrow(from: origin, dir: pv(0, 1, 0), length: len,
              hex: 0x51CF66, label: "y", r: 0.028)
        arrow(from: origin, dir: pv(0, 0, 1), length: len,
              hex: 0x4DABF7, label: "z", r: 0.028)
    }

    /// 铁架台：底座 + 立杆 + 横夹（无大手，器材自演）
    func stand(x: Double, z: Double, height: Double,
               clampTo: SCNVector3? = nil) {
        _ = box(0.9, 0.08, 0.55, PhysMat.darkMetal, at: pv(x, -1.80, z))
        _ = cyl(0.035, height, PhysMat.steel,
                at: pv(x - 0.32, -1.76 + height / 2, z))
        if let clampTo {
            _ = rod(from: pv(x - 0.32, Double(clampTo.y), z),
                    to: clampTo, r: 0.028, PhysMat.steel)
            _ = sphere(0.07, PhysMat.darkMetal,
                       at: pv(x - 0.32, Double(clampTo.y), z))
        }
    }

    /// 电表：线A逐件建模电流表/电压表/灵敏电流计优先（表盘刻度高清图、
    /// 玻璃罩、接线柱、滚花提手俱全），指针按 group 名 needle 以表盘
    /// 中心为枢轴驱动；资产缺失回退程序圆表。返回指针枢轴节点，
    /// tick 转 z 角的既有约定不变（0=指向上，+z 逆时针）。
    func gauge(at pos: SCNVector3, radius: Double, unit: String,
               label: String) -> SCNNode {
        let modelName = (unit.contains("μA") || unit.contains("µA")
                         || label.contains("灵敏"))
            ? "galvanometer"
            : (unit.hasPrefix("V") ? "voltmeter" : "ammeter")
        if let meter = PhysHD.modelNode(modelName) {
            // 表盘直径 1.34 模型单位 → 缩放使表盘半径≈radius，
            // 表盘中心 (0,1.18,0.49) 对齐 pos（导线/标签位置不变）
            let scale = radius * 2 / 1.34
            meter.scale = SCNVector3(Float(scale), Float(scale),
                                     Float(scale))
            meter.position = pv(Double(pos.x),
                                Double(pos.y) - 1.18 * scale,
                                Double(pos.z) - 0.49 * scale)
            add(meter)
            // 悬空表下加支柱落到展台面（实验室自动化叙事，无大手）
            let baseY = Double(meter.position.y)
            if baseY > -1.80 {
                _ = rod(from: pv(Double(pos.x), baseY + 0.02,
                                 Double(pos.z) - 0.25),
                        to: pv(Double(pos.x), -1.84,
                               Double(pos.z) - 0.25),
                        r: 0.035, PhysMat.darkMetal)
                _ = box(0.55, 0.07, 0.45, PhysMat.darkMetal,
                        at: pv(Double(pos.x), -1.80,
                               Double(pos.z) - 0.25))
            }
            lab(unit, at: pvAdd(pos, pv(0, -radius * 0.62, 0.30)),
                hex: 0xFFE066, scale: 0.75)
            lab(label, at: pvAdd(pos, pv(0, radius + 0.55, 0)),
                hex: 0xE8F4FF, scale: 0.85)
            if let needle = PhysHD.pivotGroup(
                in: meter, names: ["needle"],
                pivot: SCNVector3(0, 1.18, 0.52)) {
                return needle
            }
            // needle group 缺失（资产异常）：静态表 + 隐形枢轴兜底不崩
            return SCNNode()
        }
        let group = SCNNode()
        group.position = pos
        _ = cyl(radius, 0.16, PhysMat.darkMetal, at: pv(0, 0, 0),
                rot: pv(Double.pi / 2, 0, 0), to: group)
        _ = cyl(radius * 0.88, 0.03, PhysMat.whitePlastic,
                at: pv(0, 0, 0.085), rot: pv(Double.pi / 2, 0, 0),
                to: group)
        for i in 0...10 {
            let a = Double.pi * 0.75 - Double(i) / 10 * Double.pi * 1.5
            let r1 = radius * 0.68, r2 = radius * 0.80
            _ = rod(from: pv(r1 * cos(a), r1 * sin(a), 0.105),
                    to: pv(r2 * cos(a), r2 * sin(a), 0.105),
                    r: 0.012, PhysMat.rubber, to: group)
        }
        let needle = SCNNode()
        needle.position = pv(0, 0, 0.12)
        _ = box(0.035, radius * 0.72, 0.02, PhysMat.redPlastic,
                at: pv(0, radius * 0.30, 0), to: needle)
        group.addChildNode(needle)
        _ = sphere(0.05, PhysMat.darkMetal, at: pv(0, 0, 0.13),
                   to: group)
        add(group)
        lab(unit, at: pvAdd(pos, pv(0, -radius * 0.45, 0.25)),
            hex: 0xFFE066, scale: 0.75)
        lab(label, at: pvAdd(pos, pv(0, radius + 0.28, 0)),
            hex: 0xE8F4FF, scale: 0.85)
        return needle
    }

    /// 小灯泡：玻璃泡 + 灯丝（返回灯丝材质供 tick 调亮度）
    func bulb(at pos: SCNVector3, scale: Double = 1) -> SCNMaterial {
        let group = SCNNode()
        group.position = pos
        let filament = PhysMat.glowUnique(0xFFD43B)
        _ = torus(0.09 * scale, 0.018 * scale, filament,
                  at: pv(0, 0.05 * scale, 0), to: group)
        _ = sphere(0.24 * scale, PhysMat.glass(0xFFF3BF, alpha: 0.16),
                   at: pv(0, 0.08 * scale, 0), to: group)
        _ = cyl(0.11 * scale, 0.18 * scale, PhysMat.brass,
                at: pv(0, -0.22 * scale, 0), to: group)
        _ = cyl(0.16 * scale, 0.10 * scale, PhysMat.darkMetal,
                at: pv(0, -0.36 * scale, 0), to: group)
        add(group)
        return filament
    }

    // MARK: 图像面板（同步曲线：发电机正弦 / U-I / 共振 / v-t …）

    /// 返回 (面板节点, 数据→面板本地坐标映射, 同步圆点)
    func graph(at pos: SCNVector3, width: Double, height: Double,
               xRange: (Double, Double), yRange: (Double, Double),
               title: String, xLabel: String, yLabel: String,
               curve: [(Double, Double)], hex: UInt32,
               rotY: Double = -0.18)
        -> (node: SCNNode, map: (Double, Double) -> SCNVector3,
            dot: SCNNode) {
        let group = SCNNode()
        group.position = pos
        group.eulerAngles = pv(0, rotY, 0)
        _ = box(width + 0.24, height + 0.24, 0.07,
                PhysMat.pbr(0x0D2247, roughness: 0.3, metalness: 0.4),
                at: pv(0, 0, -0.05), chamfer: 0.04, to: group)
        let map: (Double, Double) -> SCNVector3 = { x, y in
            let fx = (x - xRange.0) / max(xRange.1 - xRange.0, 1e-9)
            let fy = (y - yRange.0) / max(yRange.1 - yRange.0, 1e-9)
            return pv(-width / 2 + physClamp(fx, -0.05, 1.05) * width,
                      -height / 2 + physClamp(fy, -0.05, 1.05) * height,
                      0.06)
        }
        // 网格 + 坐标轴（y=0 / x=0 若在范围内画亮轴）
        let gridMat = PhysMat.glow(0x2E6FB8, alpha: 0.4)
        for i in 0...4 {
            let fx = Double(i) / 4
            _ = rod(from: pv(-width / 2 + fx * width, -height / 2, 0.02),
                    to: pv(-width / 2 + fx * width, height / 2, 0.02),
                    r: 0.008, gridMat, to: group)
            let fy = Double(i) / 4
            _ = rod(from: pv(-width / 2, -height / 2 + fy * height, 0.02),
                    to: pv(width / 2, -height / 2 + fy * height, 0.02),
                    r: 0.008, gridMat, to: group)
        }
        let axisMat = PhysMat.glow(0xE8F4FF, alpha: 0.85)
        if yRange.0 < 0 && yRange.1 > 0 {
            _ = rod(from: map(xRange.0, 0), to: map(xRange.1, 0),
                    r: 0.016, axisMat, to: group)
        }
        if xRange.0 < 0 && xRange.1 > 0 {
            _ = rod(from: map(0, yRange.0), to: map(0, yRange.1),
                    r: 0.016, axisMat, to: group)
        }
        if curve.count > 1 {
            tube(curve.map { map($0.0, $0.1) }, r: 0.026,
                 PhysMat.glow(hex), to: group, joints: false)
        }
        let dot = sphere(0.075, PhysMat.glow(0xFFD43B),
                         at: map(curve.first?.0 ?? xRange.0,
                                 curve.first?.1 ?? yRange.0),
                         to: group)
        add(group)
        lab(title, at: pvAdd(pos, pv(0, height / 2 + 0.42, 0)),
            hex: hex, scale: 0.9)
        lab(xLabel, at: pvAdd(pos, pv(width / 2 + 0.15,
                                      -height / 2 - 0.1, 0)),
            hex: 0xA5D8FF, scale: 0.7)
        lab(yLabel, at: pvAdd(pos, pv(-width / 2 - 0.1,
                                      height / 2 + 0.05, 0)),
            hex: 0xA5D8FF, scale: 0.7)
        return (group, map, dot)
    }

    // MARK: 粒子流 / 分子晶格（微观视角）

    /// 沿折线路径流动的粒子（电子/光子/离子），reverse 反向
    func flow(path: [SCNVector3], count: Int, speed: Double,
              hex: UInt32, r: Double = 0.055, reverse: Bool = false,
              to parent: SCNNode? = nil) {
        guard path.count > 1 else { return }
        var cumulative: [Double] = [0]
        for i in 1..<path.count {
            cumulative.append(cumulative[i - 1]
                + Double(pvLen(pvSub(path[i], path[i - 1]))))
        }
        let total = max(cumulative.last ?? 1, 0.001)
        var dots: [SCNNode] = []
        for _ in 0..<count {
            dots.append(sphere(r, PhysMat.glow(hex), at: path[0],
                               to: parent))
        }
        tick { t, _ in
            for (i, dot) in dots.enumerated() {
                var s = (t * speed + Double(i) / Double(count) * total)
                    .truncatingRemainder(dividingBy: total)
                if reverse { s = total - s }
                dot.position = physPointOnPath(
                    path, cumulative: cumulative, distance: s)
            }
        }
    }

    /// 分子晶格热振动（微观视角：温度越高振幅越大）
    func lattice(center: SCNVector3, size: SCNVector3, spacing: Double,
                 hex: UInt32, amp: Double, r: Double = 0.07) {
        var bases: [SCNVector3] = []
        var nodes: [SCNNode] = []
        var x = -Double(size.x) / 2
        while x <= Double(size.x) / 2 {
            var y = -Double(size.y) / 2
            while y <= Double(size.y) / 2 {
                var z = -Double(size.z) / 2
                while z <= Double(size.z) / 2 {
                    let base = pvAdd(center, pv(x, y, z))
                    bases.append(base)
                    nodes.append(sphere(r, PhysMat.glow(hex, alpha: 0.9),
                                        at: base))
                    z += spacing
                }
                y += spacing
            }
            x += spacing
        }
        tick { t, _ in
            for (i, node) in nodes.enumerated() {
                let ph = Double(i) * 1.37
                node.position = pvAdd(bases[i], pv(
                    amp * sin(t * 7 + ph),
                    amp * sin(t * 8.3 + ph * 1.7),
                    amp * cos(t * 6.1 + ph * 0.6)))
            }
        }
    }

    /// 能量柱（动能/势能/总能，tick 改高度）
    func energyBar(at pos: SCNVector3, hex: UInt32,
                   label: String) -> SCNNode {
        _ = box(0.34, 0.06, 0.34, PhysMat.darkMetal,
                at: pvAdd(pos, pv(0, -0.03, 0)))
        let geo = SCNBox(width: 0.26, height: 1, length: 0.26,
                         chamferRadius: 0.03)
        geo.firstMaterial = PhysMat.glow(hex, alpha: 0.92)
        let bar = SCNNode(geometry: geo)
        bar.position = pos
        add(bar)
        lab(label, at: pvAdd(pos, pv(0, -0.32, 0)), hex: hex, scale: 0.75)
        return bar
    }

    func setBar(_ bar: SCNNode, baseY: Double, height: Double) {
        let h = max(height, 0.02)
        bar.scale = SCNVector3(1, Float(h), 1)
        bar.position.y = Float(baseY + h / 2)
    }
}

func physPointOnPath(_ path: [SCNVector3], cumulative: [Double],
                     distance: Double) -> SCNVector3 {
    guard path.count > 1 else { return path.first ?? SCNVector3Zero }
    var i = 1
    while i < cumulative.count - 1 && cumulative[i] < distance { i += 1 }
    let segLen = max(cumulative[i] - cumulative[i - 1], 1e-6)
    let f = Float(physClamp((distance - cumulative[i - 1]) / segLen, 0, 1))
    return pvAdd(path[i - 1],
                 pvScale(pvSub(path[i], path[i - 1]), f))
}

// MARK: - 场景分发（未知 kind → 通用展台，永不崩）

enum PhysScenes {
    static func build(kind: String, _ b: PhysBuilder) {
        switch kind {
        case "incline": incline(b)
        case "projectile": projectile(b)
        case "uniformAccel": uniformAccel(b)
        case "circular": circular(b)
        case "orbit": orbit(b)
        case "orbitTransfer": orbitTransfer(b)
        case "collision": collision(b)
        case "pendulum": pendulum(b)
        case "spring": spring(b)
        case "wave": wave(b)
        case "friction": friction(b)
        case "atwood": atwood(b)
        case "damped": damped(b)
        case "circuit": circuit(b)
        case "capacitor": capacitor(b)
        case "electricField": electricField(b)
        case "magneticField": magneticField(b)
        case "compositeField": compositeField(b)
        case "induction": induction(b)
        case "acGenerator": acGenerator(b)
        case "transformer": transformer(b)
        case "opticsLens": opticsLens(b)
        case "interference": interference(b)
        case "gas": gas(b)
        case "photoelectric": photoelectric(b)
        default: if !buildB(kind: kind, b) { generic(b, kind: kind) }
        }
    }

    // MARK: 通用展台（未知 sceneKind）

    static func generic(_ b: PhysBuilder, kind: String) {
        b.stand(x: -2.6, z: -0.6, height: 3.2, clampTo: pv(-2.2, 1.2, -0.6))
        b.sphere(0.55, PhysMat.brushed(0x8ECAE6), at: pv(-2.2, 0.45, -0.6))
        b.tube(b.helixX(from: -0.9, to: 0.9, y: 0.2, z: 0.4,
                        radius: 0.42, turns: 7),
               r: 0.045, PhysMat.copper)
        b.box(1.1, 0.8, 0.8, PhysMat.wood(), at: pv(2.3, -1.42, 0.5))
        b.torus(0.62, 0.09, PhysMat.glass(), at: pv(2.3, 0.35, -0.7))
        b.arrow(from: pv(0, -1.2, 1.2), dir: pv(0.6, 1, 0),
                length: 1.5, hex: 0xFFD43B, label: "矢量")
        b.ringXZ(center: pv(0, -1.78, 0), radius: 3.4, pipe: 0.03,
                 PhysMat.glow(0x22D3EE, alpha: 0.7))
        b.lab("通用物理展台", at: pv(0, 2.3, 0), hex: 0x7FE7FF, scale: 1.15)
        b.lab("sceneKind = \(kind)", at: pv(0, 1.82, 0),
              hex: 0xA5D8FF, scale: 0.85)
        let speed = b.p("speed", 1)
        let ball = b.sphere(0.3, PhysMat.glow(0xFFD43B), at: pv(0, 0, 0))
        b.tick { t, _ in
            let a = t * 0.9 * speed
            ball.position = pv(2.6 * cos(a), 0.5 + 0.5 * sin(t * 2 * speed),
                               2.6 * sin(a))
        }
    }

    // MARK: 斜面滑块受力

    static func incline(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("incline_cart", at: pv(-3.8, -1.84, -1.95), scale: 0.62, rotY: 0.25)
        let th = b.p("angle", 30) * Double.pi / 180
        let mu = b.p("mu", 0.2), m = b.p("mass", 2)
        let slide = tan(th) > mu
        let a = slide ? PhysSceneCatalog.g * (sin(th) - mu * cos(th)) : 0
        let len = 5.6
        let dir = pv(cos(th), -sin(th), 0)          // 沿斜面向下
        let nrm = pv(sin(th), cos(th), 0)           // 法向
        let centerY = -1.78 + len / 2 * sin(th)
        let center = pv(-0.55, centerY, 0)
        // 木板 + 金属边轨 + 支架
        b.box(len, 0.16, 1.7, PhysMat.wood(), at: center,
              rot: pv(0, 0, -th), chamfer: 0.03)
        for dz in [-0.82, 0.82] {
            let off = pvAdd(pvScale(nrm, 0.10), pv(0, 0, dz))
            b.rod(from: pvAdd(pvAdd(center, pvScale(dir, Float(-len / 2))), off),
                  to: pvAdd(pvAdd(center, pvScale(dir, Float(len / 2))), off),
                  r: 0.045, PhysMat.steel)
        }
        for s in [-2.2, -0.6, 1.2, 2.5] {
            let topPt = pvAdd(center, pvScale(dir, Float(s)))
            if topPt.y > -1.7 {
                b.rod(from: pv(Double(topPt.x), -1.84, 0.6),
                      to: pv(Double(topPt.x), Double(topPt.y) - 0.1, 0.6),
                      r: 0.04, PhysMat.darkMetal)
                b.rod(from: pv(Double(topPt.x), -1.84, -0.6),
                      to: pv(Double(topPt.x), Double(topPt.y) - 0.1, -0.6),
                      r: 0.04, PhysMat.darkMetal)
            }
        }
        // 量角器弧 + 水平虚线
        let foot = pvAdd(center, pvScale(dir, Float(len / 2)))
        b.tube(b.arcPoints(center: pv(Double(foot.x) - 1.15, -1.84, 0.95),
                           radius: 1.15, from: 0, to: th, steps: 24),
               r: 0.022, PhysMat.glow(0xFFD43B))
        b.dashed(from: pv(Double(foot.x) - 2.5, -1.84, 0.95),
                 to: pv(Double(foot.x) + 0.4, -1.84, 0.95),
                 PhysMat.glow(0xA5D8FF, alpha: 0.8))
        b.lab("θ=\(physFmt(b.p("angle", 30), 0))°",
              at: pv(Double(foot.x) - 0.55, -1.35, 0.95),
              hex: 0xFFD43B, scale: 0.9)
        // 滑块
        let blockMat = b.micro
            ? PhysMat.pbr(0x4DABF7, roughness: 0.3, metalness: 0.2, alpha: 0.55)
            : PhysMat.brushed(0x4DABF7)
        let block = b.box(0.82, 0.82, 0.82, blockMat, at: pv(0, 0, 0),
                          rot: pv(0, 0, -th), chamfer: 0.06)
        let topPt = pvAdd(center, pvScale(dir, Float(-len / 2 + 0.7)))
        func blockPos(_ s: Double) -> SCNVector3 {
            pvAdd(pvAdd(topPt, pvScale(dir, Float(s))),
                  pvScale(nrm, 0.49))
        }
        // 受力矢量（跟随滑块）：mg / N / f / 下滑分力
        let mgLen = 1.3
        let arrows: [(SCNNode, SCNVector3, SCNNode)] = [
            (b.makeArrow(length: mgLen, hex: 0xFF6B6B), pv(0, -1, 0),
             b.lab("mg", at: pv(0, 0, 0), hex: 0xFF6B6B, scale: 0.85)),
            (b.makeArrow(length: mgLen * cos(th), hex: 0x51CF66), nrm,
             b.lab("N", at: pv(0, 0, 0), hex: 0x51CF66, scale: 0.85)),
            (b.makeArrow(length: max(mgLen * mu * cos(th), 0.18),
                         hex: 0xFFA94D),
             pvScale(dir, -1),
             b.lab("f", at: pv(0, 0, 0), hex: 0xFFA94D, scale: 0.85)),
            (b.makeArrow(length: mgLen * sin(th), hex: 0xE599F7, r: 0.032),
             dir,
             b.lab("mg·sinθ", at: pv(0, 0, 0), hex: 0xE599F7, scale: 0.8)),
        ]
        for (node, _, _) in arrows { b.vectors.addChildNode(node) }
        let travel = len - 1.6
        let tTravel = a > 0 ? sqrt(2 * travel / (a * 0.55)) : 1
        b.tick { t, _ in
            let s: Double
            if b.micro || !slide {
                s = 1.5
            } else {
                let phase = t.truncatingRemainder(
                    dividingBy: tTravel + 0.8)
                s = phase < tTravel
                    ? 0.5 * a * 0.55 * phase * phase : travel
            }
            let pos = blockPos(s)
            block.position = pos
            for (node, d, labelNode) in arrows {
                node.position = pos
                physOrientY(node, d)
                labelNode.position = pvAdd(
                    pos, pvScale(pvNorm(d), 1.55))
            }
        }
        // 线A斜面器材（右后：量角器/摩擦面/滑块逐件建模）
        b.hdModel("incline_plane", at: pv(3.7, -1.84, 1.35),
                  scale: 0.62, rotY: -0.5)
        b.lab("m=\(physFmt(m, 1))kg  μ=\(physFmt(mu, 2))",
              at: pv(-3.4, 2.25, 0), hex: 0xA5D8FF)
        b.lab(slide ? "a=\(physFmt(a)) m/s² 加速下滑" : "静止：tanθ ≤ μ",
              at: pv(2.9, 2.25, 0),
              hex: slide ? 0x51CF66 : 0xFFD43B)
        if b.micro {
            // 接触面微观：凹凸啮合 + 分子晶格 + 放大环
            let contact = pvAdd(blockPos(1.5), pvScale(nrm, -0.42))
            for i in 0..<26 {
                let s = -1.1 + Double(i) * 0.088
                let base = pvAdd(contact, pvScale(dir, Float(s)))
                b.sphere(0.055, PhysMat.glow(0xFFA94D),
                         at: pvAdd(base, pv(0, 0, 0.45)))
                b.sphere(0.055, PhysMat.glow(0x4DABF7),
                         at: pvAdd(pvAdd(base, pvScale(nrm, 0.09)),
                                   pv(0, 0, 0.45)))
            }
            b.lattice(center: blockPos(1.5), size: pv(0.6, 0.6, 0.6),
                      spacing: 0.24, hex: 0xA5D8FF, amp: 0.02, r: 0.05)
            b.torus(0.95, 0.035, PhysMat.glow(0xFFD43B),
                    at: pvAdd(contact, pv(0, 0, 0.45)),
                    rot: pv(0, 0, -th))
            b.lab("微观：表面凹凸啮合产生摩擦",
                  at: pvAdd(contact, pv(0, 1.35, 0.5)),
                  hex: 0xFFA94D, scale: 0.9)
        }
    }

    // MARK: 平抛 / 斜抛

    static func projectile(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("projectile_launcher", at: pv(-3.9, -1.84, -1.9), scale: 0.66, rotY: 0.3)
        let v0 = b.p("v0", 10), h = b.p("height", 5)
        let th = b.p("angle", 0) * Double.pi / 180
        let g = PhysSceneCatalog.g
        let vx = v0 * cos(th), vy = v0 * sin(th)
        let tFly = (vy + sqrt(vy * vy + 2 * g * h)) / g
        let range = vx * tFly
        let hMax = h + vy * vy / (2 * g)
        let sx = 7.2 / max(range, 8)
        let sy = 3.3 / max(hMax, 5)
        let x0 = -3.7, groundY = -1.84
        let muzzle = pv(x0, groundY + h * sy, 0)
        func posAt(_ t: Double) -> SCNVector3 {
            pv(x0 + vx * t * sx,
               groundY + (h + vy * t - 0.5 * g * t * t) * sy, 0)
        }
        // 发射台 + 炮管 + 高度标尺
        b.box(1.1, 0.5, 1.1, PhysMat.darkMetal, at: pv(x0, groundY + 0.25, 0))
        b.rod(from: pv(x0, groundY + 0.5, 0),
              to: pv(Double(muzzle.x), Double(muzzle.y) - 0.1, 0),
              r: 0.09, PhysMat.steel)
        let barrel = b.rod(from: muzzle,
                           to: pvAdd(muzzle, pv(cos(th) * 0.95,
                                                sin(th) * 0.95, 0)),
                           r: 0.17, PhysMat.darkMetal)
        _ = barrel
        b.torus(0.19, 0.045, PhysMat.brass,
                at: pvAdd(muzzle, pv(cos(th) * 0.95, sin(th) * 0.95, 0)),
                rot: pv(0, 0, th - Double.pi / 2))
        b.dashed(from: pv(x0 - 0.55, groundY, 0),
                 to: pv(x0 - 0.55, Double(muzzle.y), 0),
                 PhysMat.glow(0xA5D8FF, alpha: 0.8))
        b.lab("h=\(physFmt(h, 1))m", at: pv(x0 - 0.95, Double(muzzle.y) / 2, 0),
              hex: 0xA5D8FF, scale: 0.85)
        // 地面刻度 + 落点靶
        for i in 0...6 {
            let gx = x0 + Double(i) / 6 * range * sx
            b.box(0.03, 0.16, 0.5, PhysMat.glow(0x2E6FB8),
                  at: pv(gx, groundY + 0.08, 0.55))
        }
        let landX = x0 + range * sx
        b.ringXZ(center: pv(landX, groundY + 0.03, 0), radius: 0.42,
                 pipe: 0.035, PhysMat.glow(0xFF6B6B))
        b.ringXZ(center: pv(landX, groundY + 0.03, 0), radius: 0.2,
                 pipe: 0.03, PhysMat.glow(0xFFD43B))
        b.lab("落点 x=\(physFmt(range, 1))m",
              at: pv(landX, groundY + 0.55, 0), hex: 0xFF6B6B, scale: 0.9)
        // 轨迹发光管 + 等时点
        let pts = (0...60).map { posAt(tFly * Double($0) / 60) }
        b.tube(pts, r: 0.028, PhysMat.glow(0xFFD43B), joints: false)
        for i in 0...6 {
            b.sphere(0.06, PhysMat.glow(0xFFF3BF),
                     at: posAt(tFly * Double(i) / 6))
        }
        // 小球 + 分速度矢量 + 投影虚线
        let ball = b.sphere(0.21, PhysMat.brushed(0xFF8787), at: muzzle)
        let arrowVx = b.makeArrow(length: 1.0, hex: 0x51CF66)
        let arrowVy = b.makeArrow(length: 1.0, hex: 0x4DABF7)
        b.vectors.addChildNode(arrowVx)
        b.vectors.addChildNode(arrowVy)
        let labVx = b.lab("vx 不变", at: pv(0, 0, 0), hex: 0x51CF66, scale: 0.8)
        let labVy = b.lab("vy 增大", at: pv(0, 0, 0), hex: 0x4DABF7, scale: 0.8)
        let drop = b.rod(from: muzzle, to: pv(x0, groundY, 0), r: 0.016,
                         PhysMat.glow(0xA5D8FF, alpha: 0.7))
        let shadowDot = b.sphere(0.1, PhysMat.glow(0x4DABF7, alpha: 0.8),
                                 at: pv(x0, groundY + 0.05, 0))
        // 分运动分离幽灵球（双视角）
        var ghostH: SCNNode?, ghostV: SCNNode?
        if b.micro {
            ghostH = b.sphere(0.19, PhysMat.glow(0x51CF66, alpha: 0.75),
                              at: muzzle)
            ghostV = b.sphere(0.19, PhysMat.glow(0x4DABF7, alpha: 0.75),
                              at: muzzle)
            b.dashed(from: pv(x0, Double(muzzle.y), -0.5),
                     to: pv(landX, Double(muzzle.y), -0.5),
                     PhysMat.glow(0x51CF66, alpha: 0.8))
            b.lab("水平：匀速直线", at: pv(0.4, Double(muzzle.y) + 0.45, -0.5),
                  hex: 0x51CF66, scale: 0.9)
            b.lab("竖直：自由落体", at: pv(x0 - 0.2, 0.2, -0.5),
                  hex: 0x4DABF7, scale: 0.9)
        }
        b.tick { t, _ in
            let phase = t.truncatingRemainder(dividingBy: tFly + 0.7)
            let tt = min(phase, tFly)
            let pos = posAt(tt)
            ball.position = pos
            arrowVx.position = pos
            physOrientY(arrowVx, pv(1, 0, 0))
            labVx.position = pvAdd(pos, pv(1.25, 0.15, 0))
            let vyNow = vy - g * tt
            arrowVy.position = pos
            physOrientY(arrowVy, pv(0, vyNow >= 0 ? 1 : -1, 0))
            arrowVy.scale = SCNVector3(
                1, Float(physClamp(abs(vyNow) / 9, 0.15, 1.5)), 1)
            labVy.position = pvAdd(pos, pv(-0.55, vyNow >= 0 ? 1.2 : -1.2, 0))
            b.setRod(drop, from: pos,
                     to: pv(Double(pos.x), groundY, 0), r: 0.016)
            shadowDot.position = pv(Double(pos.x), groundY + 0.05, 0)
            ghostH?.position = pv(x0 + vx * tt * sx, Double(muzzle.y), -0.5)
            ghostV?.position = pv(x0, groundY
                + (h + vy * tt - 0.5 * g * tt * tt) * sy, -0.5)
        }
        b.lab("v₀=\(physFmt(v0, 1))m/s", at: pv(x0 + 0.4, 2.35, 0),
              hex: 0xFFD43B)
    }

    // MARK: 匀变速 + 打点纸带 + v-t 图像同步

    static func uniformAccel(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("stopwatch", at: pv(4.15, -1.84, 1.7), scale: 0.55, rotY: -0.3)
        let a = b.p("a", 1.2), v0 = b.p("v0", 0.5)
        let tEnd = 3.0
        let xEnd = v0 * tEnd + 0.5 * a * tEnd * tEnd
        let sx = 6.2 / max(xEnd, 2)
        let x0 = -3.9, trackY = -1.30
        func cartX(_ t: Double) -> Double {
            x0 + (v0 * t + 0.5 * a * t * t) * sx
        }
        // 线A器材台（后排）：气垫导轨+小车+光电门 / 打点计时器
        b.hdModel("air_track_cart", at: pv(0.4, -1.84, -2.1), scale: 0.62)
        b.hdModel("ticker_timer", at: pv(-3.9, -1.84, -1.9),
                  scale: 0.5, rotY: 0.3)
        // 轨道 + 打点计时器 + 纸带
        b.box(8.6, 0.14, 0.9, PhysMat.darkMetal, at: pv(0, trackY - 0.28, 0.7))
        for i in 0...16 {
            b.box(0.04, 0.05, 0.95, PhysMat.steel,
                  at: pv(-4 + Double(i) * 0.5, trackY - 0.18, 0.7))
        }
        b.box(0.65, 0.55, 0.65, PhysMat.bluePlastic,
              at: pv(x0 - 0.55, trackY + 0.35, 0.7))
        b.lab("打点计时器", at: pv(x0 - 0.55, trackY + 1.0, 0.7),
              hex: 0xA5D8FF, scale: 0.85)
        let tape = b.box(1, 0.02, 0.34, PhysMat.whitePlastic,
                         at: pv(x0, trackY + 0.42, 0.7))
        // 纸带点迹（间距随速度增大：Δx=aT² 的直观证据）
        var tapeDots: [SCNNode] = []
        for _ in 0..<24 {
            tapeDots.append(b.sphere(0.035, PhysMat.glow(0xFF6B6B),
                                     at: pv(x0, trackY + 0.45, 0.7)))
        }
        // 小车
        let cart = SCNNode()
        b.box(0.85, 0.42, 0.62, PhysMat.redPlastic, at: pv(0, 0.32, 0),
              chamfer: 0.06, to: cart)
        b.box(0.5, 0.3, 0.5, PhysMat.brushed(0xFFD43B), at: pv(-0.05, 0.68, 0),
              chamfer: 0.05, to: cart)
        var wheels: [SCNNode] = []
        for (wx, wz) in [(-0.3, 0.34), (0.3, 0.34), (-0.3, -0.34), (0.3, -0.34)] {
            wheels.append(b.cyl(0.16, 0.09, PhysMat.rubber,
                                at: pv(wx, 0.02, wz),
                                rot: pv(Double.pi / 2, 0, 0), to: cart))
        }
        cart.position = pv(x0, trackY, 0.7)
        b.add(cart)
        // 等时频闪幽灵位置
        for i in 0...6 {
            let tt = tEnd * Double(i) / 6
            b.box(0.85, 0.42, 0.62,
                  PhysMat.pbr(0xFF8787, roughness: 0.4, metalness: 0, alpha: 0.28),
                  at: pv(cartX(tt), trackY + 0.32, 0.7), chamfer: 0.06)
            b.lab("\(physFmt(tt, 1))s", at: pv(cartX(tt), trackY - 0.62, 0.7),
                  hex: 0xA5D8FF, scale: 0.65)
        }
        let arrowV = b.makeArrow(length: 1, hex: 0x51CF66)
        b.vectors.addChildNode(arrowV)
        let labV = b.lab("v", at: pv(0, 0, 0), hex: 0x51CF66, scale: 0.85)
        // 图像面板：宏观 v-t（面积=位移），双视角 x-t + a-t
        var graphDot: SCNNode?
        var graphMap: ((Double, Double) -> SCNVector3)?
        var graphValue: (Double) -> Double = { v0 + a * $0 }
        if !b.micro {
            let curve = (0...30).map {
                let tt = tEnd * Double($0) / 30
                return (tt, v0 + a * tt)
            }
            let gr = b.graph(at: pv(1.9, 1.05, -1.5), width: 3.4, height: 2.1,
                             xRange: (0, tEnd), yRange: (0, v0 + a * tEnd * 1.15),
                             title: "v-t 图像（面积=位移）", xLabel: "t/s",
                             yLabel: "v", curve: curve, hex: 0x51CF66)
            graphDot = gr.dot; graphMap = gr.map
            // 面积阴影（梯形面）
            let y0 = gr.map(0, 0), y1 = gr.map(tEnd, 0)
            let c1 = gr.map(tEnd, v0 + a * tEnd), c0 = gr.map(0, v0)
            b.polygon([y0, y1, c1, c0],
                      PhysMat.glow(0x51CF66, alpha: 0.22), to: gr.node)
        } else {
            let curveX = (0...30).map {
                let tt = tEnd * Double($0) / 30
                return (tt, v0 * tt + 0.5 * a * tt * tt)
            }
            let gr = b.graph(at: pv(0.2, 1.05, -1.6), width: 3.2, height: 2.1,
                             xRange: (0, tEnd), yRange: (0, xEnd * 1.1),
                             title: "x-t 图像（斜率=v）", xLabel: "t/s",
                             yLabel: "x", curve: curveX, hex: 0x4DABF7)
            graphDot = gr.dot; graphMap = gr.map
            graphValue = { v0 * $0 + 0.5 * a * $0 * $0 }
            _ = b.graph(at: pv(3.6, 1.05, -1.6), width: 2.0, height: 2.1,
                        xRange: (0, tEnd), yRange: (0, a * 1.6),
                        title: "a-t 图像", xLabel: "t/s", yLabel: "a",
                        curve: [(0, a), (tEnd, a)], hex: 0xFFA94D)
            b.lab("纸带点距 Δx=aT² 恒定增量",
                  at: pv(-2.2, 2.45, 0), hex: 0xFF6B6B, scale: 0.95)
        }
        b.tick { t, _ in
            let phase = t.truncatingRemainder(dividingBy: tEnd + 0.8)
            let tt = min(phase, tEnd)
            let cx = cartX(tt)
            cart.position.x = Float(cx)
            for w in wheels {
                w.eulerAngles.z = Float(-(cx - x0) / 0.16)
            }
            let tapeLen = max(cx - (x0 - 0.2), 0.05)
            tape.scale = SCNVector3(Float(tapeLen), 1, 1)
            tape.position.x = Float(x0 - 0.2 + tapeLen / 2)
            for (i, dot) in tapeDots.enumerated() {
                let ti = tt - Double(i) * 0.1
                if ti < 0 {
                    dot.isHidden = true
                } else {
                    dot.isHidden = false
                    dot.position.x = Float(cartX(ti))
                }
            }
            let vNow = v0 + a * tt
            arrowV.position = pv(cx, trackY + 1.05, 0.7)
            physOrientY(arrowV, pv(1, 0, 0))
            arrowV.scale = SCNVector3(1, Float(0.4 + vNow * 0.22), 1)
            labV.position = pv(cx + 0.7 + vNow * 0.22, trackY + 1.05, 0.7)
            if let dot = graphDot, let map = graphMap {
                dot.position = map(tt, graphValue(tt))
            }
        }
    }

    // MARK: 圆周运动（水平面 / 竖直面双视角）

    static func circular(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("gyroscope", at: pv(4.05, -1.84, -1.85), scale: 0.58, rotY: -0.3)
        let r = b.p("r", 1.2), w = b.p("omega", 2.5), m = b.p("mass", 0.5)
        let g = PhysSceneCatalog.g
        if !b.micro {
            let rv = r * 1.55
            let disc = SCNNode()
            disc.position = pv(0, -1.62, 0)
            b.cyl(rv + 0.75, 0.2, PhysMat.pbr(0x1D4E79, roughness: 0.35,
                                              metalness: 0.5),
                  at: pv(0, 0, 0), to: disc)
            for i in 0..<8 {
                let ang = Double(i) * Double.pi / 4
                b.box(rv + 0.6, 0.05, 0.09, PhysMat.glow(0x2E6FB8, alpha: 0.8),
                      at: pv(cos(ang) * (rv + 0.6) / 2, 0.13,
                             -sin(ang) * (rv + 0.6) / 2),
                      rot: pv(0, ang, 0), to: disc)
            }
            b.add(disc)
            b.cyl(0.09, 1.5, PhysMat.steel, at: pv(0, -0.9, 0))
            b.sphere(0.16, PhysMat.brass, at: pv(0, -0.12, 0))
            b.ringXZ(center: pv(0, -1.28, 0), radius: rv, pipe: 0.028,
                     PhysMat.glow(0xFFD43B))
            let ball = b.sphere(0.3, PhysMat.brushed(0xFF8787), at: pv(rv, -1.28, 0))
            let rope = b.rod(from: pv(0, -0.18, 0), to: pv(rv, -1.28, 0),
                             r: 0.025, PhysMat.whitePlastic)
            let arrowV = b.makeArrow(length: 1.25, hex: 0x51CF66)
            let arrowF = b.makeArrow(length: 1.25, hex: 0xFF6B6B)
            b.vectors.addChildNode(arrowV)
            b.vectors.addChildNode(arrowF)
            let labV = b.lab("v 切线", at: pv(0, 0, 0), hex: 0x51CF66, scale: 0.85)
            let labF = b.lab("F向 指向圆心", at: pv(0, 0, 0), hex: 0xFF6B6B, scale: 0.85)
            b.lab("r=\(physFmt(r, 1))m  ω=\(physFmt(w, 1))rad/s",
                  at: pv(0, 1.15, 0), hex: 0xA5D8FF)
            b.tick { t, _ in
                let ang = t * w * 0.55
                disc.eulerAngles.y = Float(ang)
                let pos = pv(rv * cos(ang), -1.28, -rv * sin(ang))
                ball.position = pos
                b.setRod(rope, from: pv(0, -0.18, 0), to: pos, r: 0.025)
                let tangent = pv(-sin(ang), 0, -cos(ang))
                arrowV.position = pos
                physOrientY(arrowV, tangent)
                labV.position = pvAdd(pos, pvScale(tangent, 1.6))
                let inward = pv(-cos(ang), 0, sin(ang))
                arrowF.position = pos
                physOrientY(arrowF, inward)
                labF.position = pvAdd(pos, pvScale(inward, 1.7))
            }
        } else {
            // 竖直面圆周（绳模型）：轨道环 + 拉力/重力矢量
            let rv = r * 1.35
            let center = pv(0, 0.25, 0)
            b.torus(rv, 0.045, PhysMat.steel, at: center)
            b.torus(rv, 0.02, PhysMat.glow(0xFFD43B, alpha: 0.85), at: center)
            b.stand(x: -rv - 0.5, z: -0.4, height: 3.6,
                    clampTo: pv(-rv, 0.25, -0.1))
            b.stand(x: rv + 0.5, z: -0.4, height: 3.6,
                    clampTo: pv(rv, 0.25, -0.1))
            b.sphere(0.13, PhysMat.brass, at: center)
            let ball = b.sphere(0.3, PhysMat.brushed(0xFF8787),
                                at: pv(0, 0.25 - rv, 0))
            let rope = b.rod(from: center, to: ball.position,
                             r: 0.025, PhysMat.whitePlastic)
            let arrowT = b.makeArrow(length: 1.1, hex: 0xFF6B6B)
            let arrowG = b.makeArrow(length: 0.95, hex: 0x4DABF7)
            let arrowV = b.makeArrow(length: 1.1, hex: 0x51CF66)
            for n in [arrowT, arrowG, arrowV] { b.vectors.addChildNode(n) }
            let labT = b.lab("拉力 T", at: pv(0, 0, 0), hex: 0xFF6B6B, scale: 0.85)
            b.lab("最高点临界 v=√(gr)=\(physFmt(sqrt(g * r)))m/s",
                  at: pv(0, 0.25 + rv + 0.55, 0), hex: 0xFFD43B, scale: 0.95)
            b.lab("最低点拉力最大", at: pv(0, 0.25 - rv - 0.5, 0),
                  hex: 0xA5D8FF, scale: 0.85)
            // 角度 ODE 积分（能量守恒的真实变速圆周）
            var phi = 0.0                 // 与竖直向下方向夹角
            var phiDot = w * r / r        // 最低点角速度 = v/r
            b.tick { _, dt in
                let steps = 4
                let h = min(dt, 0.05) * 0.85 / Double(steps)
                for _ in 0..<steps {
                    phiDot += -(g / r) * sin(phi) * h
                    phi += phiDot * h
                }
                let pos = pv(rv * sin(phi), 0.25 - rv * cos(phi), 0)
                ball.position = pos
                b.setRod(rope, from: center, to: pos, r: 0.025)
                let inward = pvNorm(pvSub(center, pos))
                arrowT.position = pos
                physOrientY(arrowT, inward)
                let vNow = abs(phiDot) * r
                let tension = m * vNow * vNow / r + m * g * cos(phi)
                arrowT.scale = SCNVector3(
                    1, Float(physClamp(tension / (m * g) * 0.45, 0.1, 1.8)), 1)
                labT.position = pvAdd(pos, pvScale(inward, 1.45))
                arrowG.position = pos
                physOrientY(arrowG, pv(0, -1, 0))
                let tangent = pv(cos(phi), sin(phi), 0)
                arrowV.position = pos
                physOrientY(arrowV, pvScale(tangent,
                                            Float(phiDot >= 0 ? 1 : -1)))
                arrowV.scale = SCNVector3(
                    1, Float(physClamp(vNow / 4, 0.2, 1.6)), 1)
            }
        }
    }

    // MARK: 天体圆轨道

    static func starField(_ b: PhysBuilder, count: Int = 130) {
        let geo = SCNSphere(radius: 0.045)
        geo.segmentCount = 8
        geo.firstMaterial = PhysMat.glow(0xE8F4FF, alpha: 0.9)
        var seed: UInt64 = 12345
        func rnd() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double((seed >> 33) % 10000) / 10000
        }
        for _ in 0..<count {
            let theta = rnd() * 2 * Double.pi
            let phi = acos(2 * rnd() - 1)
            let rad = 15 + rnd() * 7
            let n = SCNNode(geometry: geo)
            n.position = pv(rad * sin(phi) * cos(theta),
                            rad * cos(phi) * 0.7,
                            rad * sin(phi) * sin(theta) - 4)
            let s = Float(0.6 + rnd() * 1.5)
            n.scale = SCNVector3(s, s, s)
            b.add(n)
        }
    }

    static func earth(_ b: PhysBuilder, radius: Double,
                      at pos: SCNVector3) {
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = PhysTextures.planet(0x1B5FA8)
        mat.roughness.contents = CGFloat(0.55)
        mat.metalness.contents = CGFloat(0.05)
        let globe = b.sphere(radius, mat, at: pos)
        b.sphere(radius * 1.07, PhysMat.glow(0x4DABF7, alpha: 0.14), at: pos)
        b.tick { t, _ in globe.eulerAngles.y = Float(t * 0.12) }
    }

    static func satellite(_ b: PhysBuilder) -> SCNNode {
        let sat = SCNNode()
        b.box(0.34, 0.34, 0.5, PhysMat.brushed(0xD9A441), at: pv(0, 0, 0),
              chamfer: 0.05, to: sat)
        b.box(1.15, 0.05, 0.42, PhysMat.pbr(0x1D4ED8, roughness: 0.25,
                                           metalness: 0.6),
              at: pv(-0.78, 0, 0), to: sat)
        b.box(1.15, 0.05, 0.42, PhysMat.pbr(0x1D4ED8, roughness: 0.25,
                                           metalness: 0.6),
              at: pv(0.78, 0, 0), to: sat)
        b.cone(0.16, 0.03, 0.22, PhysMat.whitePlastic, at: pv(0, 0, 0.36),
               rot: pv(Double.pi / 2, 0, 0), to: sat)
        b.sphere(0.05, PhysMat.glow(0xFF6B6B), at: pv(0, 0.24, 0), to: sat)
        return sat
    }

    static func orbit(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("satellite_model", at: pv(3.6, -1.84, 1.9), scale: 0.42, rotY: -0.5)
        let alt = b.p("altitude", 2000)
        let rv = 1.75 + 1.45 * log10((6371 + alt) / 6671)
            / log10(42371 / 6671)
        starField(b)
        earth(b, radius: 1.05, at: pv(0, 0.15, 0))
        b.lab("地球", at: pv(0, -1.35, 0), hex: 0x7FE7FF, scale: 0.95)
        let orbitGroup = SCNNode()
        orbitGroup.position = pv(0, 0.15, 0)
        orbitGroup.eulerAngles = pv(0.38, 0, 0.14)
        b.add(orbitGroup)
        b.torus(rv, 0.026, PhysMat.glow(0xFFD43B), at: pv(0, 0, 0),
                rot: pv(Double.pi / 2, 0, 0), to: orbitGroup)
        let sat = satellite(b)
        orbitGroup.addChildNode(sat)
        let arrowV = b.makeArrow(length: 1.15, hex: 0x51CF66)
        let arrowF = b.makeArrow(length: 1.15, hex: 0xFF6B6B)
        orbitGroup.addChildNode(arrowV)
        orbitGroup.addChildNode(arrowF)
        let labV = b.lab("v", at: pv(0, 0, 0), hex: 0x51CF66)
        let labF = b.lab("F引 = F向", at: pv(0, 0, 0), hex: 0xFF6B6B, scale: 0.9)
        let period = 2 * Double.pi * sqrt(pow(6371 + alt, 3) / 398600)
        let visualW = 2 * Double.pi / physClamp(period / 900, 6, 22)
        b.tick { t, _ in
            let ang = t * visualW
            let pos = pv(rv * cos(ang), 0, -rv * sin(ang))
            sat.position = pos
            sat.eulerAngles.y = Float(ang)
            let tangent = pv(-sin(ang), 0, -cos(ang))
            arrowV.position = pos
            physOrientY(arrowV, tangent)
            let inward = pv(-cos(ang), 0, sin(ang))
            arrowF.position = pos
            physOrientY(arrowF, inward)
            // 标签在世界坐标近似跟随（轨道倾角小，足够贴合）
            labV.position = pv(Double(pos.x) + Double(tangent.x) * 1.5,
                               0.15 + Double(pos.z) * -0.36 + 0.4,
                               Double(pos.z) + Double(tangent.z) * 1.5)
            labF.position = pv(Double(pos.x) + Double(inward.x) * 1.6,
                               0.55, Double(pos.z) + Double(inward.z) * 1.6)
        }
        if b.micro {
            // 引力场视角：径向场箭头 + 等势面球壳
            for i in 0..<12 {
                let ang = Double(i) * Double.pi / 6
                for tilt in [-0.7, 0.0, 0.7] {
                    let dirOut = pv(cos(ang) * cos(tilt), sin(tilt),
                                    sin(ang) * cos(tilt))
                    let start = pvAdd(pv(0, 0.15, 0),
                                      pvScale(dirOut, Float(rv + 0.55)))
                    b.arrow(from: start, dir: pvScale(dirOut, -1),
                            length: 0.62, hex: 0xE599F7, r: 0.032)
                }
            }
            for shellR in [1.55, 2.15, 2.75] {
                b.sphere(shellR, PhysMat.glow(0x9775FA, alpha: 0.07),
                         at: pv(0, 0.15, 0))
            }
            b.lab("引力场线指向地心 · 球壳为等势面",
                  at: pv(0, 2.75, 0), hex: 0xE599F7, scale: 0.95)
        }
    }

    // MARK: 卫星变轨（霍曼转移 + 能量视角）

    static func orbitTransfer(_ b: PhysBuilder) {
        let h1 = b.p("h1", 400), h2 = b.p("h2", 20200)
        let r1v = 1.55
        let r2v = 2.1 + 1.5 * log10((6371 + h2) / 8371) / log10(42371 / 8371)
        starField(b)
        earth(b, radius: 0.88, at: pv(0, 0.1, 0))
        // 低轨 / 高轨圆 + 椭圆转移轨道
        func circlePts(_ r: Double) -> [SCNVector3] {
            (0...72).map {
                let a = Double($0) / 72 * 2 * Double.pi
                return pv(r * cos(a), 0.1 + r * sin(a) * 0.82, r * sin(a) * 0.35)
            }
        }
        b.tube(circlePts(r1v), r: 0.024, PhysMat.glow(0x4DABF7), joints: false)
        b.tube(circlePts(r2v), r: 0.024, PhysMat.glow(0x51CF66), joints: false)
        let aE = (r1v + r2v) / 2, cE = (r2v - r1v) / 2
        let bE = sqrt(max(aE * aE - cE * cE, 0.01))
        func ellipsePos(_ eccAnom: Double) -> SCNVector3 {
            let x = -cE + aE * cos(eccAnom)
            let y = bE * sin(eccAnom)
            return pv(x, 0.1 + y * 0.82, y * 0.35)
        }
        b.tube((0...90).map { ellipsePos(Double($0) / 90 * 2 * Double.pi) },
               r: 0.03, PhysMat.glow(0xFFD43B), joints: false)
        let pPoint = ellipsePos(0), qPoint = ellipsePos(Double.pi)
        b.sphere(0.1, PhysMat.glow(0xFF6B6B), at: pPoint)
        b.sphere(0.1, PhysMat.glow(0xFF6B6B), at: qPoint)
        b.arrow(from: pPoint, dir: pv(0, 0.82, 0.35), length: 0.95,
                hex: 0xFF6B6B, label: "P 加速 Δv₁")
        b.arrow(from: qPoint, dir: pv(0, -0.82, -0.35), length: 0.8,
                hex: 0xFF6B6B, label: "Q 加速 Δv₂")
        b.lab("低轨", at: pv(0, 0.1 - r1v * 0.82 - 0.35, 0),
              hex: 0x4DABF7, scale: 0.9)
        b.lab("高轨", at: pv(0, 0.1 + r2v * 0.82 + 0.4, 0),
              hex: 0x51CF66, scale: 0.9)
        b.lab("椭圆转移轨道", at: pv(-cE, 0.1 - bE * 0.82 - 0.42, 0),
              hex: 0xFFD43B, scale: 0.9)
        let sat = satellite(b)
        b.add(sat)
        let ghost = satellite(b)
        ghost.scale = SCNVector3(0.7, 0.7, 0.7)
        ghost.opacity = 0.45
        b.add(ghost)
        // 能量柱（双视角）
        var barEk: SCNNode?, barEp: SCNNode?, barE: SCNNode?
        if b.micro {
            barEk = b.energyBar(at: pv(3.55, -1.6, 0), hex: 0x51CF66,
                                label: "动能")
            barEp = b.energyBar(at: pv(4.15, -1.6, 0), hex: 0x4DABF7,
                                label: "势能")
            barE = b.energyBar(at: pv(4.75, -1.6, 0), hex: 0xFFD43B,
                               label: "总能")
            b.lab("加速后总能量升高，动能反而减小",
                  at: pv(2.6, 2.5, 0), hex: 0xFFD43B, scale: 0.95)
        }
        let mu = 398600.0
        let r1 = 6371 + h1, r2 = 6371 + h2, aKm = (r1 + r2) / 2
        let ecc = (r2 - r1) / (r2 + r1)
        b.tick { t, _ in
            // 开普勒方程求解：近地点快、远地点慢（开普勒第二定律）
            let meanAnom = t * 0.42
            var eccAnom = meanAnom
            for _ in 0..<6 {
                eccAnom -= (eccAnom - ecc * sin(eccAnom) - meanAnom)
                    / (1 - ecc * cos(eccAnom))
            }
            sat.position = ellipsePos(eccAnom)
            sat.eulerAngles.z = Float(eccAnom)
            let ga = t * 0.85
            ghost.position = pv(r1v * cos(ga),
                                0.1 + r1v * sin(ga) * 0.82,
                                r1v * sin(ga) * 0.35)
            if let barEk, let barEp, let barE {
                // 活力公式 v²=μ(2/r−1/a)，能量归一化显示
                let rKm = aKm * (1 - ecc * cos(eccAnom))
                let ek = 0.5 * mu * (2 / rKm - 1 / aKm)
                let ep = -mu / rKm
                let eTot = -mu / (2 * aKm)
                let scale = 1.9 / (mu / r1)
                b.setBar(barEk, baseY: 0.3, height: ek * scale)
                // 势能/总能为负：向下生长
                barEp.scale = SCNVector3(1, Float(abs(ep) * scale), 1)
                barEp.position.y = Float(-1.6 - abs(ep) * scale / 2 + 1.9)
                barE.scale = SCNVector3(1, Float(abs(eTot) * scale), 1)
                barE.position.y = Float(-1.6 - abs(eTot) * scale / 2 + 1.9)
            }
        }
    }

    // MARK: 碰撞与动量守恒

    static func collision(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("newton_cradle", at: pv(-3.75, -1.84, -1.95), scale: 0.62, rotY: 0.25)
        let m1 = b.p("m1", 1), m2 = b.p("m2", 1.5)
        let v1 = b.p("v1", 3), v2 = b.p("v2", -1), e = b.p("e", 0.8)
        let v1p = ((m1 - e * m2) * v1 + (1 + e) * m2 * v2) / (m1 + m2)
        let v2p = ((m2 - e * m1) * v2 + (1 + e) * m1 * v1) / (m1 + m2)
        let trackY = -1.25
        // 线A气垫导轨器材（后排：小车/挡光片/光电门逐件建模）
        b.hdModel("air_track_cart", at: pv(0, -1.84, -2.15), scale: 0.64)
        b.box(9.2, 0.16, 1.0, PhysMat.darkMetal, at: pv(0, trackY - 0.35, 0))
        b.box(9.2, 0.05, 0.12, PhysMat.steel, at: pv(0, trackY - 0.24, 0.32))
        b.box(9.2, 0.05, 0.12, PhysMat.steel, at: pv(0, trackY - 0.24, -0.32))
        for i in 0...18 {
            b.box(0.035, 0.1, 0.7, PhysMat.glow(0x2E6FB8, alpha: 0.8),
                  at: pv(-4.5 + Double(i) * 0.5, trackY - 0.42, 0))
        }
        for gx in [-2.4, 2.4] {
            b.box(0.09, 1.15, 0.09, PhysMat.darkMetal,
                  at: pv(gx, trackY + 0.35, 0.55))
            b.box(0.09, 1.15, 0.09, PhysMat.darkMetal,
                  at: pv(gx, trackY + 0.35, -0.55))
            b.box(0.09, 0.09, 1.2, PhysMat.darkMetal,
                  at: pv(gx, trackY + 0.95, 0))
            b.sphere(0.06, PhysMat.glow(0xFF6B6B), at: pv(gx, trackY + 0.95, 0))
            b.lab("光电门", at: pv(gx, trackY + 1.35, 0),
                  hex: 0xA5D8FF, scale: 0.75)
        }
        func cart(mass: Double, hex: UInt32, flip: Bool) -> SCNNode {
            let group = SCNNode()
            let w = 0.62 + mass * 0.16
            let mat = b.micro
                ? PhysMat.pbr(hex, roughness: 0.35, metalness: 0.2, alpha: 0.5)
                : PhysMat.brushed(hex)
            b.box(w, 0.52, 0.66, mat, at: pv(0, 0.42, 0),
                  chamfer: 0.06, to: group)
            b.box(w * 0.6, 0.22, 0.5, PhysMat.darkMetal,
                  at: pv(0, 0.79, 0), chamfer: 0.04, to: group)
            for (wx, wz) in [(-w / 2 + 0.16, 0.36), (w / 2 - 0.16, 0.36),
                             (-w / 2 + 0.16, -0.36), (w / 2 - 0.16, -0.36)] {
                b.cyl(0.15, 0.09, PhysMat.rubber, at: pv(wx, 0.02, wz),
                      rot: pv(Double.pi / 2, 0, 0), to: group)
            }
            // 弹簧缓冲器
            let dirSign = flip ? -1.0 : 1.0
            b.tube(b.helixX(from: dirSign * w / 2,
                            to: dirSign * (w / 2 + 0.34),
                            y: 0.42, z: 0, radius: 0.13, turns: 4),
                   r: 0.032, PhysMat.steel, to: group)
            group.position = pv(0, trackY, 0)
            b.add(group)
            return group
        }
        let cart1 = cart(mass: m1, hex: 0xFF8787, flip: false)
        let cart2 = cart(mass: m2, hex: 0x63E6BE, flip: true)
        let x10 = -3.4, x20 = 3.0
        let half1 = 0.31 + m1 * 0.08 + 0.34
        let half2 = 0.31 + m2 * 0.08 + 0.34
        let gap = (x20 - half2) - (x10 + half1)
        let closing = v1 - v2
        let speedScale = b.micro ? 0.32 : 0.55
        let tColl = closing > 0.05 ? gap / (closing * speedScale) : -1
        let xc1 = x10 + v1 * speedScale * max(tColl, 0)
        let xc2 = x20 + v2 * speedScale * max(tColl, 0)
        let arrowP1 = b.makeArrow(length: 1, hex: 0xFF8787)
        let arrowP2 = b.makeArrow(length: 1, hex: 0x63E6BE)
        b.vectors.addChildNode(arrowP1)
        b.vectors.addChildNode(arrowP2)
        let lab1 = b.lab("m₁=\(physFmt(m1, 1))kg", at: pv(0, 0, 0),
                         hex: 0xFF8787, scale: 0.9)
        let lab2 = b.lab("m₂=\(physFmt(m2, 1))kg", at: pv(0, 0, 0),
                         hex: 0x63E6BE, scale: 0.9)
        if tColl < 0 {
            b.lab("v₁ ≤ v₂：永不相撞", at: pv(0, 1.9, 0),
                  hex: 0xFFD43B, scale: 1.05)
        } else {
            b.lab("e=\(physFmt(e, 2))  碰后 v₁′=\(physFmt(v1p))  v₂′=\(physFmt(v2p)) m/s",
                  at: pv(0, 2.15, 0), hex: 0xFFD43B, scale: 0.95)
        }
        if b.micro {
            b.lattice(center: pv(0, trackY + 0.42, 0.75),
                      size: pv(1.4, 0.5, 0.1), spacing: 0.26,
                      hex: 0xFFD43B, amp: 0.035, r: 0.055)
            b.lab("微观：弹簧压缩储能再释放（e<1 部分耗散为内能）",
                  at: pv(0, trackY + 1.75, 0.75), hex: 0xFFD43B, scale: 0.9)
        }
        b.tick { t, _ in
            let period = (tColl > 0 ? tColl + 2.4 : 4) + 0.7
            let phase = t.truncatingRemainder(dividingBy: period)
            let tt = min(phase, period - 0.7)
            let x1: Double, x2: Double, pv1: Double, pv2: Double
            if tColl < 0 || tt < tColl {
                x1 = x10 + v1 * speedScale * tt
                x2 = x20 + v2 * speedScale * tt
                pv1 = m1 * v1; pv2 = m2 * v2
            } else {
                let dtc = tt - tColl
                x1 = xc1 + v1p * speedScale * dtc
                x2 = xc2 + v2p * speedScale * dtc
                pv1 = m1 * v1p; pv2 = m2 * v2p
            }
            cart1.position.x = Float(physClamp(x1, -4.4, 4.4))
            cart2.position.x = Float(physClamp(x2, -4.4, 4.4))
            lab1.position = pv(Double(cart1.position.x), trackY + 1.25, 0)
            lab2.position = pv(Double(cart2.position.x), trackY + 1.25, 0)
            for (arrow, x, p) in [(arrowP1, Double(cart1.position.x), pv1),
                                  (arrowP2, Double(cart2.position.x), pv2)] {
                arrow.position = pv(x, trackY + 1.62, 0)
                physOrientY(arrow, pv(p >= 0 ? 1 : -1, 0, 0))
                arrow.scale = SCNVector3(
                    1, Float(physClamp(abs(p) * 0.34, 0.12, 1.7)), 1)
            }
        }
    }

    // MARK: 单摆（等时性 + 质点振动分离双视角）

    static func pendulum(_ b: PhysBuilder) {
        let L = b.p("length", 1), th0 = b.p("angle", 18) * Double.pi / 180
        let m = b.p("mass", 0.5)
        let g = PhysSceneCatalog.g
        let lv = 1.05 + L * 1.2
        let omega = sqrt(g / L)
        let pivotY = 2.0
        func frame(pivotX: Double) {
            b.box(1.5, 0.09, 0.8, PhysMat.darkMetal, at: pv(pivotX, -1.80, -0.35))
            b.cyl(0.04, 3.9, PhysMat.steel, at: pv(pivotX - 0.62, 0.1, -0.35))
            b.cyl(0.04, 3.9, PhysMat.steel, at: pv(pivotX + 0.62, 0.1, -0.35))
            b.rod(from: pv(pivotX - 0.62, pivotY, -0.35),
                  to: pv(pivotX + 0.62, pivotY, -0.35),
                  r: 0.04, PhysMat.steel)
            b.rod(from: pv(pivotX, pivotY, -0.35), to: pv(pivotX, pivotY, 0),
                  r: 0.035, PhysMat.steel)
            b.sphere(0.09, PhysMat.brass, at: pv(pivotX, pivotY, 0))
        }
        let pivotX = b.micro ? -1.9 : -2.3
        frame(pivotX: pivotX)
        b.dashed(from: pv(pivotX, pivotY, 0),
                 to: pv(pivotX, pivotY - lv - 0.5, 0),
                 PhysMat.glow(0xA5D8FF, alpha: 0.75))
        b.tube(b.arcPoints(center: pv(pivotX, pivotY, 0), radius: lv,
                           from: -Double.pi / 2 - th0,
                           to: -Double.pi / 2 + th0, steps: 36),
               r: 0.024, PhysMat.glow(0xFFD43B, alpha: 0.9), joints: false)
        let bobR = 0.24 + m * 0.09
        let bob = b.sphere(bobR, PhysMat.brushed(0xFFD43B),
                           at: pv(pivotX, pivotY - lv, 0))
        let rope = b.rod(from: pv(pivotX, pivotY, 0), to: bob.position,
                         r: 0.02, PhysMat.whitePlastic)
        let arrowV = b.makeArrow(length: 1, hex: 0x51CF66)
        let arrowT = b.makeArrow(length: 1, hex: 0xFF6B6B)
        let arrowG = b.makeArrow(length: 0.95, hex: 0x4DABF7)
        for n in [arrowV, arrowT, arrowG] { b.vectors.addChildNode(n) }
        // 第二摆（质量不同、摆长相同 → 同步，证明等时性）
        var bob2: SCNNode?, rope2: SCNNode?
        if !b.micro {
            frame(pivotX: 0.1)
            bob2 = b.sphere(0.2, PhysMat.brushed(0x63E6BE),
                            at: pv(0.1, pivotY - lv, 0))
            rope2 = b.rod(from: pv(0.1, pivotY, 0), to: bob2!.position,
                          r: 0.02, PhysMat.whitePlastic)
            b.lab("质量不同 · 周期相同", at: pv(-1.1, 2.5, 0),
                  hex: 0x63E6BE, scale: 0.95)
        }
        // 质点振动分离：水平投影点 + 位移标尺
        var projDot: SCNNode?, projLine: SCNNode?, arrowX: SCNNode?
        let rulerY = pivotY - lv - 0.55
        if b.micro {
            b.box(4.6, 0.07, 0.3, PhysMat.darkMetal,
                  at: pv(pivotX, rulerY - 0.12, 0))
            for i in -8...8 {
                b.box(0.03, i == 0 ? 0.3 : 0.16, 0.32,
                      PhysMat.glow(i == 0 ? 0xFFD43B : 0x2E6FB8),
                      at: pv(pivotX + Double(i) * 0.27, rulerY, 0))
            }
            projDot = b.sphere(0.13, PhysMat.glow(0xFF6B6B),
                               at: pv(pivotX, rulerY + 0.18, 0))
            projLine = b.rod(from: bob.position,
                             to: pv(pivotX, rulerY + 0.18, 0), r: 0.016,
                             PhysMat.glow(0xFF6B6B, alpha: 0.8))
            arrowX = b.makeArrow(length: 1, hex: 0xFF6B6B)
            b.vectors.addChildNode(arrowX!)
            b.lab("平衡位置 O", at: pv(pivotX, rulerY - 0.5, 0),
                  hex: 0xFFD43B, scale: 0.85)
            b.lab("摆球投影 = 简谐振动 x=A·sin(ωt)",
                  at: pv(pivotX, 2.55, 0), hex: 0xFF6B6B, scale: 0.95)
        }
        // 同步图像：θ-t（宏观）/ x-t（分离视角）
        let tPeriod = 2 * Double.pi / omega
        let curve = (0...60).map { i -> (Double, Double) in
            let tt = tPeriod * 2 * Double(i) / 60
            return (tt, sin(omega * tt))
        }
        let gr = b.graph(at: pv(3.0, 0.75, -1.3), width: 3.0, height: 2.0,
                         xRange: (0, tPeriod * 2), yRange: (-1.15, 1.15),
                         title: b.micro ? "投影 x-t 图像" : "摆角 θ-t 图像",
                         xLabel: "t", yLabel: b.micro ? "x" : "θ",
                         curve: curve, hex: 0xFFD43B)
        // 线A测量器材（前排两侧）：游标卡尺测摆球直径 / 螺旋测微器
        b.hdModel("vernier_caliper", at: pv(-3.7, -1.84, 1.9),
                  scale: 0.5, rotY: 0.55)
        b.hdModel("micrometer", at: pv(3.85, -1.84, 1.85),
                  scale: 0.5, rotY: -0.55)
        // 线A单摆台器材（后排右侧）：摆球/摆线 group 绕悬点同步摆
        var hdBob: SCNNode?
        if let stand = b.hdModel("pendulum_stand",
                                 at: pv(-4.05, -1.84, -1.85),
                                 scale: 0.62, rotY: 0.3) {
            hdBob = PhysHD.pivotGroup(
                in: stand, names: ["bob", "bob_hook", "string"],
                pivot: SCNVector3(0.75, 3.48, 0))
        }
        b.tick { t, _ in
            let theta = th0 * sin(omega * t)
            hdBob?.eulerAngles.z = Float(theta)
            let pos = pv(pivotX + lv * sin(theta),
                         pivotY - lv * cos(theta), 0)
            bob.position = pos
            b.setRod(rope, from: pv(pivotX, pivotY, 0), to: pos, r: 0.02)
            if let bob2, let rope2 {
                let pos2 = pv(0.1 + lv * sin(theta),
                              pivotY - lv * cos(theta), 0)
                bob2.position = pos2
                b.setRod(rope2, from: pv(0.1, pivotY, 0), to: pos2, r: 0.02)
            }
            let thetaDot = th0 * omega * cos(omega * t)
            let tangent = pv(cos(theta), sin(theta), 0)
            arrowV.position = pos
            physOrientY(arrowV, pvScale(tangent,
                                        Float(thetaDot >= 0 ? 1 : -1)))
            arrowV.scale = SCNVector3(
                1, Float(physClamp(abs(thetaDot) * L / 1.6, 0.12, 1.4)), 1)
            arrowT.position = pos
            physOrientY(arrowT, pv(-sin(theta), cos(theta), 0))
            arrowT.scale = SCNVector3(
                1, Float(physClamp(0.55 + 0.45 * cos(theta), 0.3, 1.1)), 1)
            arrowG.position = pos
            physOrientY(arrowG, pv(0, -1, 0))
            if let projDot, let projLine, let arrowX {
                projDot.position.x = pos.x
                b.setRod(projLine, from: pos,
                         to: pv(Double(pos.x), rulerY + 0.18, 0), r: 0.016)
                let dx = Double(pos.x) - pivotX
                arrowX.position = pv(pivotX, rulerY + 0.45, 0)
                physOrientY(arrowX, pv(dx >= 0 ? 1 : -1, 0, 0))
                arrowX.scale = SCNVector3(1, Float(max(abs(dx), 0.05)), 1)
            }
            let tt = t.truncatingRemainder(dividingBy: tPeriod * 2)
            gr.dot.position = gr.map(tt, sin(omega * tt))
        }
    }
}

// MARK: - 多边形面（图像面积阴影等）

extension PhysBuilder {
    func polygon(_ points: [SCNVector3], _ mat: SCNMaterial,
                 to parent: SCNNode? = nil) {
        guard points.count > 2 else { return }
        var indices: [UInt32] = []
        for i in 1..<(points.count - 1) {
            indices += [0, UInt32(i), UInt32(i + 1)]
        }
        let source = SCNGeometrySource(vertices: points)
        let normal = pvNorm(pvCross(pvSub(points[1], points[0]),
                                    pvSub(points[2], points[0])))
        let normals = SCNGeometrySource(
            normals: Array(repeating: normal, count: points.count))
        let element = SCNGeometryElement(indices: indices,
                                         primitiveType: .triangles)
        let geo = SCNGeometry(sources: [source, normals],
                              elements: [element])
        geo.firstMaterial = mat
        let n = SCNNode(geometry: geo)
        n.renderingOrder = 2
        add(n, to: parent)
    }
}

// MARK: - 振动与波 / 传送带 / 连接体 / 共振

extension PhysScenes {

    static func spring(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("spring_balance", at: pv(4.15, -1.84, -1.7), scale: 0.62, rotY: -0.3)
        let k = b.p("k", 40), m = b.p("mass", 0.5), amp = b.p("amp", 0.3)
        let omega = sqrt(k / m)
        let trackY = -1.15
        b.box(8.8, 0.16, 1.1, PhysMat.darkMetal, at: pv(0, trackY - 0.42, 0))
        b.box(0.35, 1.7, 1.1, PhysMat.darkMetal, at: pv(-3.9, trackY + 0.35, 0))
        b.lab("固定墙", at: pv(-3.9, trackY + 1.5, 0), hex: 0xA5D8FF, scale: 0.85)
        for i in 0...16 {
            b.box(0.035, 0.1, 0.8, PhysMat.glow(0x2E6FB8, alpha: 0.8),
                  at: pv(-4 + Double(i) * 0.5, trackY - 0.3, 0))
        }
        let eqX = 0.6
        b.dashed(from: pv(eqX, trackY - 0.3, 0.65),
                 to: pv(eqX, trackY + 1.5, 0.65),
                 PhysMat.glow(0xFFD43B, alpha: 0.9))
        b.lab("平衡位置 O", at: pv(eqX, trackY + 1.75, 0.65),
              hex: 0xFFD43B, scale: 0.9)
        // 弹簧：螺旋管组，tick 中沿 x 拉伸（线径微变可忽略，降档明说）
        let springGroup = SCNNode()
        springGroup.position = pv(-3.7, trackY + 0.35, 0)
        let restLen = eqX + 3.7 - 0.45
        b.tube(b.helixX(from: 0, to: restLen, y: 0, z: 0,
                        radius: 0.34, turns: 11),
               r: 0.045, PhysMat.copper, to: springGroup)
        b.add(springGroup)
        let blockMat = b.micro
            ? PhysMat.pbr(0x4DABF7, roughness: 0.3, metalness: 0.2, alpha: 0.45)
            : PhysMat.brushed(0x4DABF7)
        let block = SCNNode()
        b.box(0.9, 0.85, 0.85, blockMat, at: pv(0, 0, 0),
              chamfer: 0.07, to: block)
        b.cyl(0.13, 0.1, PhysMat.rubber, at: pv(-0.3, -0.52, 0.45),
              rot: pv(Double.pi / 2, 0, 0), to: block)
        b.cyl(0.13, 0.1, PhysMat.rubber, at: pv(0.3, -0.52, 0.45),
              rot: pv(Double.pi / 2, 0, 0), to: block)
        b.cyl(0.13, 0.1, PhysMat.rubber, at: pv(-0.3, -0.52, -0.45),
              rot: pv(Double.pi / 2, 0, 0), to: block)
        b.cyl(0.13, 0.1, PhysMat.rubber, at: pv(0.3, -0.52, -0.45),
              rot: pv(Double.pi / 2, 0, 0), to: block)
        block.position = pv(eqX, trackY + 0.35, 0)
        b.add(block)
        let ampV = amp * 3.2
        b.lab("A", at: pv(eqX + ampV, trackY - 0.62, 0),
              hex: 0xFF6B6B, scale: 0.9)
        b.box(0.04, 0.35, 0.5, PhysMat.glow(0xFF6B6B),
              at: pv(eqX + ampV, trackY - 0.3, 0))
        b.box(0.04, 0.35, 0.5, PhysMat.glow(0xFF6B6B),
              at: pv(eqX - ampV, trackY - 0.3, 0))
        let arrowF = b.makeArrow(length: 1, hex: 0xFF6B6B)
        let arrowV = b.makeArrow(length: 1, hex: 0x51CF66)
        b.vectors.addChildNode(arrowF)
        b.vectors.addChildNode(arrowV)
        let labF = b.lab("F=−kx", at: pv(0, 0, 0), hex: 0xFF6B6B, scale: 0.9)
        // 能量柱
        let barEk = b.energyBar(at: pv(3.3, -1.6, -0.9), hex: 0x51CF66,
                                label: "动能")
        let barEp = b.energyBar(at: pv(4.0, -1.6, -0.9), hex: 0x4DABF7,
                                label: "势能")
        let barE = b.energyBar(at: pv(4.7, -1.6, -0.9), hex: 0xFFD43B,
                               label: "总能")
        if b.micro {
            b.lattice(center: pv(eqX, trackY + 0.35, 0.95),
                      size: pv(0.8, 0.7, 0.1), spacing: 0.27,
                      hex: 0xA5D8FF, amp: 0.03, r: 0.06)
            b.lab("微观：分子热振动（宏观振动叠加其上）",
                  at: pv(eqX, trackY + 1.35, 0.95), hex: 0xA5D8FF, scale: 0.9)
        }
        // 线A弹簧振子器材（后排）：滑块 group 随振子位移同步
        var hdMass: SCNNode?
        if let osc = b.hdModel("spring_oscillator",
                               at: pv(-0.4, -1.84, -2.15), scale: 0.62) {
            hdMass = PhysHD.groupContainer(
                in: osc, names: ["mass_block", "mass_hook"])
        }
        b.tick { t, _ in
            let x = ampV * cos(omega * t * 0.8)
            hdMass?.position.x = Float(x * 0.55)
            let bx = eqX + x
            block.position.x = Float(bx)
            springGroup.scale.x = Float((bx - 0.45 + 3.7) / restLen)
            let fDir = x >= 0 ? -1.0 : 1.0
            arrowF.position = pv(bx, trackY + 1.15, 0)
            physOrientY(arrowF, pv(fDir, 0, 0))
            arrowF.scale = SCNVector3(
                1, Float(physClamp(abs(x) / ampV * 1.3, 0.08, 1.3)), 1)
            labF.position = pv(bx + fDir * 1.15, trackY + 1.15, 0)
            let vSign = -sin(omega * t * 0.8)
            arrowV.position = pv(bx, trackY + 1.55, 0)
            physOrientY(arrowV, pv(vSign >= 0 ? 1 : -1, 0, 0))
            arrowV.scale = SCNVector3(
                1, Float(physClamp(abs(vSign) * 1.2, 0.08, 1.2)), 1)
            let frac = pow(x / ampV, 2)
            b.setBar(barEp, baseY: -1.6, height: 2.1 * frac)
            b.setBar(barEk, baseY: -1.6, height: 2.1 * (1 - frac))
            b.setBar(barE, baseY: -1.6, height: 2.1)
        }
    }

    // MARK: 机械波（质点振动与波传播分离）

    static func wave(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("tuning_fork", at: pv(-4.0, -1.84, -1.8), scale: 0.6, rotY: 0.3)
        let lambda = b.p("lambda", 1.6), f = b.p("freq", 1)
        let amp = b.p("amp", 0.28)
        let vWave = lambda * f
        let omega = 2 * Double.pi * f
        let kWave = 2 * Double.pi / lambda
        let n = 37
        let xStart = -4.2, dx = 8.4 / Double(n - 1)
        let baseY = 0.15
        let ampV = amp * 2.6
        // 线A水波盘器材（右后）+ 水面 PBR 平面（后排）
        b.hdModel("ripple_tank", at: pv(3.6, -1.84, -2.05),
                  scale: 0.55, rotY: -0.35)
        if let water = PhysMat.hd("water_surface") {
            b.plane(8.6, 1.6, water, at: pv(0, -1.55, -1.55),
                    rot: pv(-Double.pi / 2, 0, 0))
        }
        // 波源振动器
        b.box(0.5, 1.6, 0.8, PhysMat.darkMetal, at: pv(xStart - 0.55, baseY, 0))
        let driver = b.sphere(0.2, PhysMat.glow(0xFFD43B),
                              at: pv(xStart - 0.55, baseY, 0.55))
        b.lab("波源", at: pv(xStart - 0.55, baseY + 1.25, 0),
              hex: 0xFFD43B, scale: 0.9)
        // 质点阵列 + 平衡位置导轨 + 连接线
        var particles: [SCNNode] = []
        var links: [SCNNode] = []
        let highlight = n / 2
        for i in 0..<n {
            let x = xStart + Double(i) * dx
            if !b.micro {
                b.rod(from: pv(x, baseY - ampV - 0.25, -0.35),
                      to: pv(x, baseY + ampV + 0.25, -0.35),
                      r: 0.012, PhysMat.glow(0x2E6FB8, alpha: 0.55))
                b.sphere(0.035, PhysMat.glow(0xA5D8FF, alpha: 0.8),
                         at: pv(x, baseY, -0.35))
            }
            let isHi = i == highlight
            particles.append(b.sphere(
                isHi ? 0.17 : 0.11,
                isHi ? PhysMat.glow(0xFF6B6B) : PhysMat.brushed(0x63E6BE),
                at: pv(x, baseY, 0)))
            if i > 0 {
                links.append(b.rod(from: pv(x - dx, baseY, 0),
                                   to: pv(x, baseY, 0), r: 0.028,
                                   PhysMat.glow(0x22D3EE, alpha: 0.9)))
            }
        }
        let hiX = xStart + Double(highlight) * dx
        // 高亮质点平衡位置十字 + 振动轨迹竖线（证明不随波迁移）
        b.box(0.5, 0.035, 0.035, PhysMat.glow(0xFF6B6B),
              at: pv(hiX, baseY, 0.45))
        b.box(0.035, 0.5, 0.035, PhysMat.glow(0xFF6B6B),
              at: pv(hiX, baseY, 0.45))
        if !b.micro {
            b.rod(from: pv(hiX, baseY - ampV, 0.45),
                  to: pv(hiX, baseY + ampV, 0.45), r: 0.02,
                  PhysMat.glow(0xFF6B6B, alpha: 0.85))
            b.lab("红质点只上下振动", at: pv(hiX, baseY + ampV + 0.85, 0.45),
                  hex: 0xFF6B6B, scale: 0.95)
            b.lab("x 坐标不变 · 不随波迁移", at: pv(hiX, baseY - ampV - 0.75, 0.45),
                  hex: 0xFFD43B, scale: 0.9)
        }
        // 波长括号（跟随波峰移动）+ 传播方向箭头
        let bracket = SCNNode()
        let lambdaV = lambda * 1.55
        b.rod(from: pv(0, 0, 0), to: pv(lambdaV, 0, 0), r: 0.025,
              PhysMat.glow(0xFFD43B), to: bracket)
        b.rod(from: pv(0, -0.16, 0), to: pv(0, 0.16, 0), r: 0.025,
              PhysMat.glow(0xFFD43B), to: bracket)
        b.rod(from: pv(lambdaV, -0.16, 0), to: pv(lambdaV, 0.16, 0),
              r: 0.025, PhysMat.glow(0xFFD43B), to: bracket)
        bracket.position = pv(-2, baseY + ampV + 0.55, 0)
        b.add(bracket)
        let labLambda = b.lab("λ=\(physFmt(lambda, 1))m", at: pv(0, 0, 0),
                              hex: 0xFFD43B, scale: 0.95)
        b.arrow(from: pv(2.6, baseY - ampV - 0.55, 0), dir: pv(1, 0, 0),
                length: 1.5, hex: 0x51CF66,
                label: "波速 v=λf=\(physFmt(vWave, 1))m/s")
        // 双视角：纵波 + 振动图像
        var graphDot: SCNNode?
        var graphMap: ((Double, Double) -> SCNVector3)?
        if b.micro {
            b.lab("纵波：质点沿传播方向振动，疏密相间",
                  at: pv(0, 2.45, 0), hex: 0x63E6BE, scale: 1.0)
            let tPer = 1 / f
            let hiPhase = kWave * (hiX - xStart) / 1.55
            let curve = (0...60).map { i -> (Double, Double) in
                let tt = tPer * 2 * Double(i) / 60
                return (tt, sin(hiPhase - omega * tt))
            }
            let gr = b.graph(at: pv(2.7, -0.95, -1.5), width: 3.0, height: 1.7,
                             xRange: (0, tPer * 2), yRange: (-1.15, 1.15),
                             title: "红质点振动图像 y-t", xLabel: "t",
                             yLabel: "y", curve: curve, hex: 0xFF6B6B)
            graphDot = gr.dot; graphMap = gr.map
        }
        let arrowHi = b.makeArrow(length: 0.8, hex: 0xFF6B6B, r: 0.04)
        b.vectors.addChildNode(arrowHi)
        let omegaTick: Double = omega
        let kWaveTick: Double = kWave
        b.tick { (t: Double, _: Double) in
            let phase: Double = -omegaTick * t * 0.75
            _ = kWaveTick
            var positions: [SCNVector3] = []
            for i in 0..<n {
                let x: Double = xStart + Double(i) * dx
                let yWave: Double = ampV * sin(kWave * (x - xStart) / 1.55 + phase)
                let pos: SCNVector3
                if b.micro {
                    // 纵波：x 方向位移，疏部/密部自然形成
                    pos = pv(x + ampV * 0.55
                             * sin(kWave * (x - xStart) / 1.55 + phase),
                             baseY, 0)
                } else {
                    pos = pv(x, baseY + yWave, 0)
                }
                particles[i].position = pos
                positions.append(pos)
            }
            for i in 0..<links.count {
                b.setRod(links[i], from: positions[i],
                         to: positions[i + 1], r: 0.028)
            }
            let driverY: Double = b.micro ? baseY : baseY + ampV * sin(phase)
            driver.position.y = Float(driverY)
            // 波峰位置（括号跟随）：sin=1 处
            let crestPhase: Double = (Double.pi / 2 - phase)
                .truncatingRemainder(dividingBy: 2 * Double.pi)
            let crestX: Double = xStart + crestPhase / kWave * 1.55
            let bracketX: Double = crestX > 1.2 ? crestX - lambdaV : crestX
            bracket.position.x = Float(physClamp<Double>(bracketX, -4.3, 4.3 - lambdaV))
            labLambda.position = pv(Double(bracket.position.x) + lambdaV / 2,
                                    baseY + ampV + 0.95, 0)
            // 高亮质点振动方向
            let hiPos = positions[highlight]
            let vel: Double = cos(kWave * (hiX - xStart) / 1.55 + phase)
            arrowHi.position = pvAdd(hiPos, pv(0.35, 0, 0.3))
            let arrowDir: SCNVector3 = b.micro
                ? pv(vel >= 0 ? 1.0 : -1.0, 0, 0)
                : pv(0, vel >= 0 ? 1.0 : -1.0, 0)
            physOrientY(arrowHi, arrowDir)
            arrowHi.scale = SCNVector3(
                1, Float(physClamp<Double>(abs(vel), 0.15, 1.0)), 1)
            if let dot = graphDot, let map = graphMap {
                let tPer: Double = 1 / f
                let tt: Double = (t * 0.75).truncatingRemainder(
                    dividingBy: tPer * 2)
                let yHi: Double = sin(kWave * (hiX - xStart) / 1.55
                              - omega * t * 0.75)
                dot.position = map(tt, yHi)
            }
        }
    }

    // MARK: 传送带摩擦

    static func friction(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("balance_scale", at: pv(-3.85, -1.84, -1.9), scale: 0.62, rotY: 0.3)
        b.hdModel("lever_beam", at: pv(3.8, -1.84, -2.0), scale: 0.6, rotY: -0.25)
        let beltV = b.p("beltV", 3), mu = b.p("mu", 0.3)
        let g = PhysSceneCatalog.g
        let a = mu * g
        let beltY = -1.05
        // 机架 + 滚筒 + 皮带
        b.box(8.8, 0.5, 1.5, PhysMat.darkMetal, at: pv(0, beltY - 0.75, 0))
        var rollers: [SCNNode] = []
        for rx in [-3.9, 3.9] {
            let roller = SCNNode()
            roller.position = pv(rx, beltY - 0.18, 0)
            b.cyl(0.34, 1.25, PhysMat.steel, at: pv(0, 0, 0),
                  rot: pv(Double.pi / 2, 0, 0), to: roller)
            for i in 0..<6 {
                let ang = Double(i) * Double.pi / 3
                b.box(0.09, 0.09, 1.28, PhysMat.brass,
                      at: pv(cos(ang) * 0.34, sin(ang) * 0.34, 0), to: roller)
            }
            b.add(roller)
            rollers.append(roller)
            b.box(0.22, 0.9, 0.22, PhysMat.darkMetal,
                  at: pv(rx, beltY - 0.85, 0.75))
            b.box(0.22, 0.9, 0.22, PhysMat.darkMetal,
                  at: pv(rx, beltY - 0.85, -0.75))
        }
        b.box(8.1, 0.1, 1.3, PhysMat.rubber, at: pv(0, beltY - 0.02, 0))
        b.box(8.1, 0.08, 1.3, PhysMat.rubber, at: pv(0, beltY - 0.42, 0))
        // 皮带条纹（随带移动，同步后与物块相对静止一目了然）
        var stripes: [SCNNode] = []
        for i in 0..<14 {
            stripes.append(b.box(0.16, 0.04, 1.32,
                                 PhysMat.glow(0xFFD43B, alpha: 0.85),
                                 at: pv(-3.9 + Double(i) * 0.6,
                                        beltY + 0.05, 0)))
        }
        let motor = b.cyl(0.42, 0.8, PhysMat.bluePlastic,
                          at: pv(3.9, beltY - 0.85, 1.15),
                          rot: pv(Double.pi / 2, 0, 0))
        _ = motor
        b.lab("电机驱动", at: pv(3.9, beltY - 1.55, 1.15),
              hex: 0xA5D8FF, scale: 0.8)
        // 物块
        let blockMat = b.micro
            ? PhysMat.pbr(0xFF8787, roughness: 0.35, metalness: 0.1, alpha: 0.5)
            : PhysMat.wood()
        let block = b.box(0.95, 0.75, 0.9, blockMat,
                          at: pv(-3.4, beltY + 0.42, 0), chamfer: 0.05)
        let arrowF = b.makeArrow(length: 1.2, hex: 0xFFA94D)
        let arrowV = b.makeArrow(length: 1, hex: 0x51CF66)
        b.vectors.addChildNode(arrowF)
        b.vectors.addChildNode(arrowV)
        let labState = b.lab("相对滑动：摩擦力做动力", at: pv(0, 1.9, 0),
                             hex: 0xFFA94D, scale: 1.0)
        b.lab("带速 \(physFmt(beltV, 1))m/s · μ=\(physFmt(mu, 2))",
              at: pv(-3.2, 2.45, 0), hex: 0xA5D8FF, scale: 0.95)
        // 相对滑行痕迹
        let slipMark = b.box(1, 0.03, 0.5, PhysMat.glow(0xFF6B6B, alpha: 0.8),
                             at: pv(-3.4, beltY + 0.08, 0.45))
        if b.micro {
            for i in 0..<22 {
                let x = -1.0 + Double(i) * 0.095
                b.sphere(0.05, PhysMat.glow(0xFFA94D),
                         at: pv(x, beltY + 0.06, 0.85))
                b.sphere(0.05, PhysMat.glow(0xFF8787),
                         at: pv(x + 0.04, beltY + 0.15, 0.85))
            }
            b.lab("微观：接触面凹凸啮合 · 相对滑动方向决定摩擦方向",
                  at: pv(0, beltY + 0.75, 0.85), hex: 0xFFA94D, scale: 0.9)
        }
        let tSync = beltV / a
        let xSync = 0.5 * a * tSync * tSync
        let scaleX = 6.4 / max(xSync + beltV * 1.2, 4)
        let period = tSync + 1.6
        b.tick { t, _ in
            let phase = t.truncatingRemainder(dividingBy: period + 0.7)
            let tt = min(phase, period)
            let dist: Double, synced: Bool
            if tt < tSync {
                dist = 0.5 * a * tt * tt
                synced = false
            } else {
                dist = xSync + beltV * (tt - tSync)
                synced = true
            }
            let bx = -3.4 + dist * scaleX
            block.position.x = Float(physClamp(bx, -3.6, 4.1))
            let beltShift = (beltV * tt * scaleX)
                .truncatingRemainder(dividingBy: 0.6)
            for (i, stripe) in stripes.enumerated() {
                var sx = -3.9 + Double(i) * 0.6 + beltShift
                if sx > 4.0 { sx -= 8.4 }
                stripe.position.x = Float(sx)
            }
            for roller in rollers {
                roller.eulerAngles.z = Float(-beltV * tt * scaleX / 0.34)
            }
            let slip = beltV * min(tt, tSync)
                - 0.5 * a * pow(min(tt, tSync), 2)
            slipMark.scale.x = Float(max(slip * scaleX, 0.02))
            slipMark.position.x = Float(-3.4 + slip * scaleX / 2)
            arrowF.position = pv(Double(block.position.x), beltY + 0.12, 0.75)
            physOrientY(arrowF, pv(1, 0, 0))
            arrowF.scale = SCNVector3(1, synced ? 0.12 : 1, 1)
            arrowV.position = pv(Double(block.position.x), beltY + 1.25, 0)
            physOrientY(arrowV, pv(1, 0, 0))
            let vBlock = min(a * tt, beltV)
            arrowV.scale = SCNVector3(
                1, Float(physClamp(vBlock / beltV * 1.4, 0.1, 1.4)), 1)
            labState.position = pv(Double(block.position.x), 1.55, 0)
        }
    }

    // MARK: 连接体（阿特伍德机 + 隔离法双视角）

    static func atwood(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("pulley_system", at: pv(4.05, -1.84, -1.85), scale: 0.6, rotY: -0.3)
        let m1 = b.p("m1", 1.5), m2 = b.p("m2", 2.5)
        let g = PhysSceneCatalog.g
        let a = (m2 - m1) * g / (m1 + m2)
        let tension = 2 * m1 * m2 * g / (m1 + m2)
        // 龙门架 + 定滑轮
        b.box(0.28, 4.3, 0.28, PhysMat.darkMetal, at: pv(-2.5, 0.3, -0.5))
        b.box(0.28, 4.3, 0.28, PhysMat.darkMetal, at: pv(2.5, 0.3, -0.5))
        b.box(5.3, 0.3, 0.35, PhysMat.darkMetal, at: pv(0, 2.42, -0.5))
        b.box(1.2, 0.1, 0.9, PhysMat.darkMetal, at: pv(-2.5, -1.79, -0.5))
        b.box(1.2, 0.1, 0.9, PhysMat.darkMetal, at: pv(2.5, -1.79, -0.5))
        let pulley = SCNNode()
        pulley.position = pv(0, 1.95, 0)
        b.torus(0.52, 0.09, PhysMat.brass, at: pv(0, 0, 0), to: pulley)
        for i in 0..<4 {
            b.box(0.95, 0.09, 0.09, PhysMat.brass, at: pv(0, 0, 0),
                  rot: pv(0, 0, Double(i) * Double.pi / 4), to: pulley)
        }
        b.cyl(0.12, 0.3, PhysMat.darkMetal, at: pv(0, 0, 0),
              rot: pv(Double.pi / 2, 0, 0), to: pulley)
        b.add(pulley)
        b.rod(from: pv(0, 2.42, -0.5), to: pv(0, 1.95, 0),
              r: 0.05, PhysMat.steel)
        b.lab("定滑轮（只改方向）", at: pv(0, 2.85, 0),
              hex: 0xFFD43B, scale: 0.95)
        // 绳（弧 + 两侧竖直段，动态长度）
        b.tube(b.arcPoints(center: pv(0, 1.95, 0), radius: 0.55,
                           from: 0, to: Double.pi, steps: 24),
               r: 0.028, PhysMat.whitePlastic, joints: false)
        let ropeL = b.rod(from: pv(-0.55, 1.95, 0), to: pv(-0.55, 0, 0),
                          r: 0.028, PhysMat.whitePlastic)
        let ropeR = b.rod(from: pv(0.55, 1.95, 0), to: pv(0.55, 0, 0),
                          r: 0.028, PhysMat.whitePlastic)
        func massBlock(_ m: Double, hex: UInt32, x: Double) -> SCNNode {
            let group = SCNNode()
            let h = 0.5 + m * 0.13
            let mat = b.micro
                ? PhysMat.pbr(hex, roughness: 0.35, metalness: 0.2, alpha: 0.45)
                : PhysMat.brushed(hex)
            b.box(0.85, h, 0.85, mat, at: pv(0, -h / 2, 0),
                  chamfer: 0.06, to: group)
            b.torus(0.14, 0.035, PhysMat.steel, at: pv(0, 0.1, 0),
                    to: group)
            group.position = pv(x, 0.4, 0)
            b.add(group)
            return group
        }
        let blockL = massBlock(m1, hex: 0x4DABF7, x: -0.55)
        let blockR = massBlock(m2, hex: 0xFF8787, x: 0.55)
        let labL = b.lab("m₁=\(physFmt(m1, 1))kg", at: pv(-1.75, 0.4, 0),
                         hex: 0x4DABF7, scale: 0.95)
        let labR = b.lab("m₂=\(physFmt(m2, 1))kg", at: pv(1.75, 0.4, 0),
                         hex: 0xFF8787, scale: 0.95)
        // 受力矢量
        let arrows: [(SCNNode, Bool, Bool)] = [
            (b.makeArrow(length: 1, hex: 0x51CF66), true, true),    // 左 T
            (b.makeArrow(length: 1, hex: 0x4DABF7), true, false),   // 左 mg
            (b.makeArrow(length: 1, hex: 0x51CF66), false, true),   // 右 T
            (b.makeArrow(length: 1, hex: 0xFF8787), false, false),  // 右 mg
        ]
        for (n, _, _) in arrows { b.vectors.addChildNode(n) }
        if b.micro {
            b.lab("隔离法：对 m₁ 列 T−m₁g=m₁a，对 m₂ 列 m₂g−T=m₂a",
                  at: pv(0, -1.55, 0.9), hex: 0xFFD43B, scale: 0.95)
            b.lab("T=\(physFmt(tension, 1))N", at: pv(0, 1.15, 0.9),
                  hex: 0x51CF66, scale: 1.0)
        }
        b.tick { t, _ in
            // 往复演示：位移正弦近似（方向与 a 符号一致），防撞地
            let disp = abs(a) < 0.05 ? 0
                : 0.85 * sin(t * 0.9) * (a > 0 ? 1 : -1)
            let yL = 0.4 + disp
            let yR = 0.4 - disp
            blockL.position.y = Float(yL)
            blockR.position.y = Float(yR)
            pulley.eulerAngles.z = Float(-disp / 0.55)
            b.setRod(ropeL, from: pv(-0.55, 1.95, 0),
                     to: pv(-0.55, yL + 0.15, 0), r: 0.028)
            b.setRod(ropeR, from: pv(0.55, 1.95, 0),
                     to: pv(0.55, yR + 0.15, 0), r: 0.028)
            labL.position.y = Float(yL - 0.3)
            labR.position.y = Float(yR - 0.3)
            let tLen = physClamp(tension / 22, 0.35, 1.25)
            for (node, isLeft, isTension) in arrows {
                let x = isLeft ? -1.15 : 1.15
                let y = isLeft ? yL - 0.35 : yR - 0.35
                node.position = pv(x, y, 0)
                physOrientY(node, pv(0, isTension ? 1 : -1, 0))
                let len = isTension ? tLen
                    : physClamp((isLeft ? m1 : m2) * g / 22, 0.35, 1.4)
                node.scale = SCNVector3(1, Float(len), 1)
            }
        }
    }

    // MARK: 阻尼与共振

    static func damped(_ b: PhysBuilder) {
        let fDrive = b.p("fDrive", 1), f0 = b.p("f0", 1)
        let zeta = b.p("zeta", 0.12)
        let r = fDrive / f0
        let ampRatio = 1 / sqrt(pow(1 - r * r, 2) + pow(2 * zeta * r, 2))
        let phaseLag = atan2(2 * zeta * r, 1 - r * r)
        let trackY = -1.2
        b.box(7.6, 0.16, 1.1, PhysMat.darkMetal, at: pv(-0.4, trackY - 0.42, 0))
        // 驱动电机 + 曲柄（驱动点正弦运动）
        let motor = SCNNode()
        motor.position = pv(-3.85, trackY + 0.35, 0)
        b.cyl(0.48, 0.7, PhysMat.bluePlastic, at: pv(0, 0, 0),
              rot: pv(Double.pi / 2, 0, 0), to: motor)
        let crank = SCNNode()
        crank.position = pv(0, 0, 0.45)
        b.box(0.09, 0.62, 0.09, PhysMat.brass, at: pv(0, 0.26, 0), to: crank)
        b.sphere(0.1, PhysMat.glow(0xFFD43B), at: pv(0, 0.52, 0), to: crank)
        motor.addChildNode(crank)
        b.add(motor)
        b.lab("驱动电机 f=\(physFmt(fDrive, 2))Hz",
              at: pv(-3.85, trackY + 1.35, 0), hex: 0xA5D8FF, scale: 0.9)
        // 弹簧 + 振子 + 阻尼器（活塞筒）
        let eqX = 0.9
        let springGroup = SCNNode()
        springGroup.position = pv(-3.2, trackY + 0.35, 0)
        let restLen = eqX + 3.2 - 0.5
        b.tube(b.helixX(from: 0, to: restLen, y: 0, z: 0,
                        radius: 0.3, turns: 10),
               r: 0.042, PhysMat.copper, to: springGroup)
        b.add(springGroup)
        let block = SCNNode()
        b.box(0.95, 0.85, 0.85, PhysMat.brushed(0x63E6BE), at: pv(0, 0, 0),
              chamfer: 0.07, to: block)
        block.position = pv(eqX, trackY + 0.35, 0)
        b.add(block)
        b.cyl(0.26, 1.1, PhysMat.glass(0xBFE6F5, alpha: 0.3),
              at: pv(2.6, trackY + 0.35, 0), rot: pv(0, 0, Double.pi / 2))
        b.cyl(0.22, 0.9, PhysMat.pbr(0xF59F00, roughness: 0.3, metalness: 0,
                                     alpha: 0.75),
              at: pv(2.6, trackY + 0.35, 0), rot: pv(0, 0, Double.pi / 2))
        let pistonRod = b.rod(from: pv(eqX + 0.5, trackY + 0.35, 0),
                              to: pv(2.6, trackY + 0.35, 0), r: 0.05,
                              PhysMat.steel)
        b.lab("阻尼器", at: pv(2.6, trackY + 1.05, 0),
              hex: 0xFFA94D, scale: 0.85)
        b.lab("f₀=\(physFmt(f0, 2))Hz", at: pv(eqX, trackY + 1.35, 0),
              hex: 0x63E6BE, scale: 0.9)
        // 共振曲线面板 + 工作点
        let curve = (0...60).map { i -> (Double, Double) in
            let rr = 0.1 + Double(i) / 60 * 2.4
            let amp = 1 / sqrt(pow(1 - rr * rr, 2) + pow(2 * zeta * rr, 2))
            return (rr, min(amp, 6))
        }
        let gr = b.graph(at: pv(2.5, 1.35, -1.6), width: 3.2, height: 2.0,
                         xRange: (0.1, 2.5), yRange: (0, 6),
                         title: "共振曲线 A-f", xLabel: "f/f₀",
                         yLabel: "A", curve: curve, hex: 0xFF6B6B)
        gr.dot.position = gr.map(r, min(ampRatio, 6))
        b.lab(abs(r - 1) < 0.08 ? "共振！振幅最大" : "f 偏离 f₀，振幅较小",
              at: pv(-1.6, 2.35, 0),
              hex: abs(r - 1) < 0.08 ? 0xFF6B6B : 0xA5D8FF, scale: 1.05)
        if b.micro {
            // 能量耗散：阻尼液分子 + 热粒子逸出
            b.lattice(center: pv(2.6, trackY + 0.35, 0.85),
                      size: pv(0.9, 0.4, 0.1), spacing: 0.24,
                      hex: 0xFFA94D, amp: 0.05, r: 0.055)
            b.flow(path: [pv(2.6, trackY + 0.7, 0.85),
                          pv(2.9, trackY + 1.6, 0.85),
                          pv(3.4, trackY + 2.2, 0.85)],
                   count: 10, speed: 0.7, hex: 0xFF6B6B, r: 0.05)
            b.lab("微观：机械能 → 内能耗散",
                  at: pv(2.6, trackY + 2.55, 0.85), hex: 0xFFA94D, scale: 0.9)
        }
        let driveAmp = 0.28
        let respAmp = physClamp(driveAmp * ampRatio * 0.55, 0.05, 1.55)
        b.tick { t, _ in
            let w = 2 * Double.pi * fDrive * 0.8
            crank.eulerAngles.z = Float(-w * t)
            let driveX = driveAmp * cos(w * t)
            springGroup.position.x = Float(-3.2 + driveX)
            let x = respAmp * cos(w * t - phaseLag)
            let bx = eqX + x
            block.position.x = Float(bx)
            springGroup.scale.x = Float(
                (bx - 0.5 + 3.2 - driveX) / restLen)
            b.setRod(pistonRod, from: pv(bx + 0.5, trackY + 0.35, 0),
                     to: pv(2.6, trackY + 0.35, 0), r: 0.05)
        }
    }
}

// MARK: - 电学重点：直流电动势 / 电容器 / 电场微观

extension PhysScenes {

    static func circuit(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("knife_switch", at: pv(-3.9, -1.84, 1.7), scale: 0.55, rotY: 0.4)
        b.hdModel("connecting_wires", at: pv(0.6, -1.84, 2.15), scale: 0.55, rotY: 0)
        b.hdModel("multimeter", at: pv(3.95, -1.84, -2.0), scale: 0.52, rotY: -0.35)
        let emf = b.p("emf", 6), rIn = b.p("r", 1), rOut = b.p("R", 9)
        let current = emf / (rOut + rIn)
        let uTerm = emf - current * rIn
        // 实验台面
        b.box(9.4, 0.18, 3.4, PhysMat.pbr(0x14335E, roughness: 0.4,
                                          metalness: 0.35),
              at: pv(0, -1.72, 0), chamfer: 0.05)
        // 回路导线（矩形环，电流方向箭头 + 微观电子流共用路径）
        let loop: [SCNVector3] = [
            pv(-3.3, 0.55, 0), pv(-3.3, 1.55, 0), pv(-1.9, 1.55, 0),
            pv(-0.9, 1.55, 0), pv(0.9, 1.55, 0), pv(2.5, 1.55, 0),
            pv(3.6, 1.55, 0), pv(3.6, -0.75, 0), pv(3.6, -1.35, 0),
            pv(-3.3, -1.35, 0), pv(-3.3, -0.55, 0),
        ]
        // 导线走线A红色 PVC 电缆 PBR（缺失回退铜）
        b.tube(loop, r: 0.045,
               PhysMat.hd("cable_red_pvc") ?? PhysMat.copper,
               joints: false)
        b.arrow(from: pv(-1.6, 1.78, 0), dir: pv(1, 0, 0), length: 0.85,
                hex: 0xFFD43B, label: "电流 I")
        b.arrow(from: pv(1.2, -1.58, 0), dir: pv(-1, 0, 0), length: 0.85,
                hex: 0xFFD43B)
        // 电源（电池组 + 内阻标注）
        let battMat = b.micro
            ? PhysMat.pbr(0x2B3648, roughness: 0.4, metalness: 0.4, alpha: 0.45)
            : PhysMat.darkMetal
        b.box(1.15, 1.5, 0.85, battMat, at: pv(-3.3, -0.05, 0), chamfer: 0.07)
        for i in 0..<3 {
            b.cyl(0.17, 1.15, i == 1 ? PhysMat.copper : PhysMat.steel,
                  at: pv(-3.62 + Double(i) * 0.32, -0.05, 0.48))
            b.cyl(0.07, 0.14, PhysMat.brass,
                  at: pv(-3.62 + Double(i) * 0.32, 0.58, 0.48))
        }
        b.lab("＋", at: pv(-3.3, 0.95, 0.5), hex: 0xFF6B6B, scale: 1.0)
        b.lab("－", at: pv(-3.3, -1.05, 0.5), hex: 0x4DABF7, scale: 1.0)
        b.lab("电源 E=\(physFmt(emf, 1))V  r=\(physFmt(rIn, 1))Ω",
              at: pv(-3.3, -1.62, 0.9), hex: 0xFFD43B, scale: 0.9)
        // 开关
        b.box(0.7, 0.16, 0.5, PhysMat.darkMetal, at: pv(-2.35, 1.42, 0))
        b.rod(from: pv(-2.62, 1.55, 0), to: pv(-2.08, 1.55, 0),
              r: 0.045, PhysMat.brass)
        b.sphere(0.09, PhysMat.brass, at: pv(-2.62, 1.55, 0))
        b.sphere(0.09, PhysMat.brass, at: pv(-2.08, 1.55, 0))
        b.lab("开关", at: pv(-2.35, 1.95, 0), hex: 0xA5D8FF, scale: 0.8)
        // 滑动变阻器（瓷筒 + 电阻丝螺旋 + 滑片随 R 移动）
        b.cyl(0.34, 1.7, PhysMat.whitePlastic, at: pv(0, 1.55, 0),
              rot: pv(0, 0, Double.pi / 2))
        b.tube(b.helixX(from: -0.78, to: 0.78, y: 1.55, z: 0,
                        radius: 0.37, turns: 13),
               r: 0.03, PhysMat.copper, joints: false)
        b.rod(from: pv(-0.95, 2.12, 0), to: pv(0.95, 2.12, 0),
              r: 0.04, PhysMat.steel)
        let sliderFrac = physClamp((rOut - 1) / 49, 0, 1)
        let sliderX = -0.8 + sliderFrac * 1.6
        b.box(0.3, 0.34, 0.55, PhysMat.redPlastic,
              at: pv(sliderX, 2.12, 0), chamfer: 0.05)
        b.rod(from: pv(sliderX, 2.12, 0), to: pv(sliderX, 1.72, 0),
              r: 0.035, PhysMat.brass)
        b.lab("滑动变阻器 R=\(physFmt(rOut, 1))Ω", at: pv(0, 2.62, 0),
              hex: 0xFFA94D, scale: 0.95)
        // 小灯泡（亮度 ∝ 输出功率）
        b.box(0.55, 0.5, 0.55, PhysMat.darkMetal, at: pv(2.5, 1.28, 0))
        let filament = b.bulb(at: pv(2.5, 1.95, 0), scale: 1.25)
        b.lab("小灯泡", at: pv(2.5, 2.62, 0), hex: 0xFFD43B, scale: 0.85)
        // 电流表 / 电压表
        let needleA = b.gauge(at: pv(3.6, -0.15, 0.35), radius: 0.52,
                              unit: "A", label: "电流表")
        let needleV = b.gauge(at: pv(1.15, -0.75, 0.55), radius: 0.46,
                              unit: "V", label: "电压表（测路端电压）")
        b.dashed(from: pv(2.5, 1.55, 0.2), to: pv(1.45, -0.35, 0.55),
                 PhysMat.glow(0x4DABF7, alpha: 0.85))
        b.dashed(from: pv(-3.3, -1.35, 0.2), to: pv(0.85, -1.15, 0.55),
                 PhysMat.glow(0x4DABF7, alpha: 0.85))
        // 线A器材台（后排）：学生电源 + 滑动变阻器，滑片 group 随 R 移动
        b.hdModel("power_supply", at: pv(-3.5, -1.84, -1.95),
                  scale: 0.78, rotY: 0.18)
        if let rheo = b.hdModel("sliding_rheostat",
                                at: pv(0.2, -1.84, -2.0), scale: 0.75) {
            if let slider = PhysHD.groupContainer(
                in: rheo,
                names: ["slider_block", "slider_contact",
                        "slider_grip", "terminal_slider"]) {
                slider.position.x = Float(
                    -0.85 + sliderFrac * 1.7 - 0.35)
            }
        }
        b.hdModel("resistance_box", at: pv(-1.25, -1.84, -2.05),
                  scale: 0.68, rotY: -0.15)
        needleA.eulerAngles.z = Float(
            Double.pi * 0.75 - physClamp(current / 3, 0, 1) * Double.pi * 1.5)
        needleV.eulerAngles.z = Float(
            Double.pi * 0.75 - physClamp(uTerm / 12, 0, 1) * Double.pi * 1.5)
        // U-I 图像同步面板（截距=E，斜率=-r，工作点随 R 移动）
        let iMax = rIn > 0.05 ? emf / rIn : emf / 0.5
        let curve = (0...24).map { i -> (Double, Double) in
            let ii = iMax * Double(i) / 24
            return (ii, max(emf - ii * rIn, 0))
        }
        let gr = b.graph(at: pv(2.45, 0.55, -1.85), width: 2.7, height: 1.9,
                         xRange: (0, iMax), yRange: (0, emf * 1.12),
                         title: "U-I 图像：U=E−Ir", xLabel: "I/A",
                         yLabel: "U/V", curve: curve, hex: 0x51CF66)
        gr.dot.position = gr.map(current, uTerm)
        b.lab("截距=E · 斜率=−r", at: pv(2.45, -0.62, -1.85),
              hex: 0x51CF66, scale: 0.85)
        if b.micro {
            // 微观电子流：与电流方向相反；电源内非静电力搬运电荷
            let closedLoop = loop + [loop[0]]
            b.flow(path: closedLoop, count: 42,
                   speed: 0.55 + current * 0.8, hex: 0x4DABF7,
                   r: 0.065, reverse: true)
            b.lab("电子定向移动（与电流反向）", at: pv(0.2, 0.75, 0.6),
                  hex: 0x4DABF7, scale: 0.95)
            b.lab("漂移速度很慢 · 电场传播近光速",
                  at: pv(0.2, 0.28, 0.6), hex: 0xA5D8FF, scale: 0.85)
            b.arrow(from: pv(-3.3, -0.62, 0.65), dir: pv(0, 1, 0),
                    length: 1.15, hex: 0xE599F7, label: "非静电力")
            b.flow(path: [pv(-3.05, -0.65, 0.65), pv(-3.05, 0.6, 0.65)],
                   count: 6, speed: 0.5, hex: 0xFF6B6B, r: 0.06)
            b.flow(path: [pv(-3.55, 0.6, 0.65), pv(-3.55, -0.65, 0.65)],
                   count: 6, speed: 0.5, hex: 0x4DABF7, r: 0.06)
            b.lab("电源内：化学能 → 电能", at: pv(-3.3, 1.15, 0.9),
                  hex: 0xE599F7, scale: 0.85)
        }
        let powerNorm = physClamp(uTerm * current / 18, 0.04, 1.6)
        b.tick { t, _ in
            filament.emission.intensity = CGFloat(
                powerNorm * (0.94 + 0.06 * sin(t * 23)))
        }
    }

    static func capacitor(_ b: PhysBuilder) {
        let eps = b.p("eps", 4), area = b.p("area", 200)
        let dist = b.p("dist", 2), volt = b.p("volt", 12)
        let plateSize = 1.1 + sqrt(area) / 14
        let gap = 0.55 + dist * 0.42
        let cap = 0.885 * eps * area / dist
        // 极板 + 电介质 + 电荷分布
        let leftX = -gap / 2 - 0.6, rightX = gap / 2 - 0.6
        b.box(0.14, plateSize * 1.7, plateSize * 1.5, PhysMat.brushed(0xFF8787),
              at: pv(leftX, 0.35, 0), chamfer: 0.03)
        b.box(0.14, plateSize * 1.7, plateSize * 1.5, PhysMat.brushed(0x63A4FF),
              at: pv(rightX, 0.35, 0), chamfer: 0.03)
        let dielAlpha = physClamp(0.10 + eps * 0.045, 0.12, 0.55)
        b.box(gap * 0.82, plateSize * 1.55, plateSize * 1.35,
              PhysMat.pbr(0xF59F00, roughness: 0.35, metalness: 0,
                          alpha: CGFloat(dielAlpha)),
              at: pv(-0.6, 0.35, 0), chamfer: 0.03)
        b.lab("电介质 εᵣ=\(physFmt(eps, 1))", at: pv(-0.6, 0.35 + plateSize * 1.05, 0),
              hex: 0xFFA94D, scale: 0.9)
        var chargeDots: [SCNNode] = []
        for row in 0..<5 {
            for col in 0..<4 {
                let y = 0.35 + (Double(row) - 2) * plateSize * 0.32
                let z = (Double(col) - 1.5) * plateSize * 0.34
                chargeDots.append(b.sphere(
                    0.07, PhysMat.glow(0xFF6B6B), at: pv(leftX + 0.13, y, z)))
                chargeDots.append(b.sphere(
                    0.07, PhysMat.glow(0x4DABF7), at: pv(rightX - 0.13, y, z)))
            }
        }
        b.lab("＋＋＋", at: pv(leftX, -1.15, 0), hex: 0xFF6B6B, scale: 0.95)
        b.lab("－－－", at: pv(rightX, -1.15, 0), hex: 0x4DABF7, scale: 0.95)
        // 板间匀强电场箭头
        for row in 0..<3 {
            for col in 0..<3 {
                let y = 0.35 + (Double(row) - 1) * plateSize * 0.5
                let z = (Double(col) - 1) * plateSize * 0.45
                b.arrow(from: pv(leftX + 0.25, y, z), dir: pv(1, 0, 0),
                        length: max(gap - 0.5, 0.3), hex: 0xE599F7, r: 0.03)
            }
        }
        b.lab("E=U/d", at: pv(-0.6, -1.5, 0), hex: 0xE599F7, scale: 0.95)
        // 充电电路：电源 + 开关 + 电流表 + 导线
        b.box(0.95, 1.1, 0.7, PhysMat.darkMetal, at: pv(3.15, -0.85, 0),
              chamfer: 0.06)
        b.lab("电源 \(physFmt(volt, 0))V", at: pv(3.15, -1.62, 0.6),
              hex: 0xFFD43B, scale: 0.9)
        let wirePath: [SCNVector3] = [
            pv(leftX, 0.35 + plateSize * 0.85, 0),
            pv(leftX, 2.15, 0), pv(3.15, 2.15, 0), pv(3.15, -0.3, 0),
        ]
        b.tube(wirePath, r: 0.04, PhysMat.copper, joints: false)
        b.tube([pv(rightX, 0.35 - plateSize * 0.85, 0),
                pv(rightX, -1.45, 0), pv(3.15, -1.45, 0),
                pv(3.15, -1.4, 0)],
               r: 0.04, PhysMat.copper, joints: false)
        // 线A平行板电容器器材（后排左侧），动极板 group 随板距 d 移动
        if let capModel = b.hdModel("capacitor_plates",
                                    at: pv(-3.55, -1.84, -2.0),
                                    scale: 0.58, rotY: 0.25) {
            if let moving = PhysHD.groupContainer(
                in: capModel,
                names: ["moving_plate", "moving_post", "slider"]) {
                moving.position.x = Float(
                    physClamp((dist - 2) * 0.22, -0.35, 0.55))
            }
        }
        let needle = b.gauge(at: pv(1.65, 2.15, 0.3), radius: 0.42,
                             unit: "mA", label: "充电电流")
        // 充电 i-t 指数衰减图像同步
        let curve = (0...50).map { i -> (Double, Double) in
            let tt = Double(i) / 50 * 4
            return (tt, exp(-tt))
        }
        let gr = b.graph(at: pv(2.9, 0.75, -1.8), width: 2.6, height: 1.8,
                         xRange: (0, 4), yRange: (0, 1.12),
                         title: "充电电流 i-t", xLabel: "t/τ",
                         yLabel: "i", curve: curve, hex: 0xFFA94D)
        if b.micro {
            // 电介质极化：偶极子转向
            var dipoles: [SCNNode] = []
            for row in 0..<4 {
                for col in 0..<3 {
                    let group = SCNNode()
                    group.position = pv(-0.6 + (Double(col) - 1) * gap * 0.28,
                                        0.35 + (Double(row) - 1.5) * plateSize * 0.36,
                                        plateSize * 0.85)
                    b.sphere(0.09, PhysMat.glow(0xFF6B6B),
                             at: pv(0.13, 0, 0), to: group)
                    b.sphere(0.09, PhysMat.glow(0x4DABF7),
                             at: pv(-0.13, 0, 0), to: group)
                    b.rod(from: pv(-0.13, 0, 0), to: pv(0.13, 0, 0),
                          r: 0.03, PhysMat.whitePlastic, to: group)
                    b.add(group)
                    dipoles.append(group)
                }
            }
            b.lab("微观：电介质极化，束缚电荷削弱场强",
                  at: pv(-0.6, 2.55, 0.85), hex: 0xFFA94D, scale: 0.95)
            b.flow(path: wirePath, count: 16, speed: 0.8,
                   hex: 0x4DABF7, r: 0.06, reverse: true)
            b.lab("电子搬运：左板失电子带正电",
                  at: pv(0.9, 1.55, 0.7), hex: 0x4DABF7, scale: 0.9)
            b.tick { t, _ in
                for (i, d) in dipoles.enumerated() {
                    d.eulerAngles.z = Float(
                        0.12 * sin(t * 3 + Double(i) * 1.3))
                }
            }
        }
        b.lab("C=\(physFmt(cap, 0))pF", at: pv(-3.5, 2.3, 0),
              hex: 0xFFD43B, scale: 1.0)
        b.tick { t, _ in
            let phase = t.truncatingRemainder(dividingBy: 6)
            let chargeFrac = phase < 4 ? 1 - exp(-phase) : exp(-(phase - 4) * 2)
            let iFrac = phase < 4 ? exp(-phase) : -0.6 * exp(-(phase - 4) * 2)
            for dot in chargeDots {
                let s = Float(0.35 + 0.85 * chargeFrac)
                dot.scale = SCNVector3(s, s, s)
            }
            needle.eulerAngles.z = Float(
                -iFrac * Double.pi * 0.62)
            let gt = min(phase, 4)
            gr.dot.position = gr.map(gt, exp(-gt))
        }
    }

    // MARK: 电场线与等势面（数值积分场线 + marching squares 等势线）

    static func electricField(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("electroscope", at: pv(-4.0, -1.84, 1.5), scale: 0.55, rotY: 0.3)
        let mode = Int(b.p("mode", 0).rounded())
        let Q = b.p("Q", 5), dist = b.p("dist", 1)
        if mode == 2 {
            uniformField(b, dist: dist)
            return
        }
        let dV = 1.7 + dist * 1.5
        // 线A器材台（后排）：平行板电容器 + 学生电源
        b.hdModel("capacitor_plates", at: pv(-3.6, -1.84, -2.1),
                  scale: 0.55, rotY: 0.3)
        b.hdModel("power_supply", at: pv(3.6, -1.84, -2.1),
                  scale: 0.55, rotY: -0.3)
        let charges: [(pos: SCNVector3, sign: Double)] = [
            (pv(-dV / 2, 0.15, 0), 1),
            (pv(dV / 2, 0.15, 0), mode == 0 ? -1 : 1),
        ]
        func eField(_ pt: SCNVector3) -> SCNVector3 {
            var e = SCNVector3Zero
            for c in charges {
                let r = pvSub(pt, c.pos)
                let len = max(Double(pvLen(r)), 0.12)
                e = pvAdd(e, pvScale(r, Float(c.sign / (len * len * len))))
            }
            return e
        }
        func potential(_ pt: SCNVector3) -> Double {
            charges.reduce(0) { sum, c in
                sum + c.sign / max(Double(pvLen(pvSub(pt, c.pos))), 0.12)
            }
        }
        // 电荷球 + 支架 + 正负号
        for c in charges {
            let hex: UInt32 = c.sign > 0 ? 0xFF6B6B : 0x4DABF7
            b.sphere(0.34, PhysMat.brushed(hex), at: c.pos)
            b.sphere(0.46, PhysMat.glow(hex, alpha: 0.20), at: c.pos)
            b.rod(from: pv(Double(c.pos.x), -1.84, 0),
                  to: pv(Double(c.pos.x), Double(c.pos.y) - 0.3, 0),
                  r: 0.04, PhysMat.darkMetal)
            b.lab(c.sign > 0 ? "＋Q" : "－Q",
                  at: pvAdd(c.pos, pv(0, 0.72, 0)), hex: hex, scale: 1.05)
        }
        // 场线积分（3 个含轴平面，立体感）
        func traceLine(seed: SCNVector3) -> [SCNVector3] {
            var pts = [seed]
            var pt = seed
            for _ in 0..<110 {
                let e = eField(pt)
                let len = pvLen(e)
                if len < 1e-5 { break }
                pt = pvAdd(pt, pvScale(e, 0.085 / len))
                pts.append(pt)
                if pvLen(pt) > 4.6 { break }
                if mode == 0
                    && pvLen(pvSub(pt, charges[1].pos)) < 0.38 { break }
            }
            return pts
        }
        var probePath: [SCNVector3] = []
        for (ci, c) in charges.enumerated() where c.sign > 0 {
            for plane in 0..<3 {
                let phi = Double(plane) * Double.pi / 3
                let seedCount = plane == 0 ? 12 : 6
                for i in 0..<seedCount {
                    let alpha = Double(i) / Double(seedCount) * 2 * Double.pi
                        + (plane == 0 ? 0.12 : 0.4)
                    let dir = pv(cos(alpha), sin(alpha) * cos(phi),
                                 sin(alpha) * sin(phi))
                    let seed = pvAdd(c.pos, pvScale(dir, 0.42))
                    let line = traceLine(seed: seed)
                    if line.count > 3 {
                        let sampled = stride(from: 0, to: line.count,
                                             by: 3).map { line[$0] }
                        b.tube(sampled, r: 0.02,
                               PhysMat.glow(0x22D3EE, alpha: 0.92),
                               joints: false)
                        let mid = line[line.count / 2]
                        let tangent = pvNorm(pvSub(
                            line[min(line.count / 2 + 2, line.count - 1)],
                            line[max(line.count / 2 - 2, 0)]))
                        let ah = b.makeArrow(length: 0.34, hex: 0x22D3EE,
                                             r: 0.032)
                        ah.position = mid
                        physOrientY(ah, tangent)
                        b.vectors.addChildNode(ah)
                    }
                    if ci == 0 && plane == 0 && i == 3 {
                        probePath = line
                    }
                }
            }
        }
        // 等势线（XY 平面 marching squares，紫色，与场线垂直）
        let levels: [Double] = mode == 0
            ? [-1.6, -0.8, 0, 0.8, 1.6] : [0.7, 1.2, 2.0]
        let gx0 = -4.2, gx1 = 4.2, gy0 = -2.1, gy1 = 2.5, step = 0.26
        let nx = Int((gx1 - gx0) / step), ny = Int((gy1 - gy0) / step)
        var grid: [[Double]] = []
        for j in 0...ny {
            var row: [Double] = []
            for i in 0...nx {
                row.append(potential(pv(gx0 + Double(i) * step,
                                        gy0 + Double(j) * step, 0)))
            }
            grid.append(row)
        }
        for level in levels {
            let mat = PhysMat.glow(level == 0 ? 0xFFD43B : 0x9775FA,
                                   alpha: 0.85)
            for j in 0..<ny {
                for i in 0..<nx {
                    let corners: [(Double, Double, Double)] = [
                        (gx0 + Double(i) * step, gy0 + Double(j) * step,
                         grid[j][i]),
                        (gx0 + Double(i + 1) * step, gy0 + Double(j) * step,
                         grid[j][i + 1]),
                        (gx0 + Double(i + 1) * step,
                         gy0 + Double(j + 1) * step, grid[j + 1][i + 1]),
                        (gx0 + Double(i) * step, gy0 + Double(j + 1) * step,
                         grid[j + 1][i]),
                    ]
                    var crossings: [SCNVector3] = []
                    for e in 0..<4 {
                        let c0 = corners[e], c1 = corners[(e + 1) % 4]
                        if (c0.2 - level) * (c1.2 - level) < 0 {
                            let f = (level - c0.2) / (c1.2 - c0.2)
                            crossings.append(pv(
                                c0.0 + (c1.0 - c0.0) * f,
                                c0.1 + (c1.1 - c0.1) * f, 0))
                        }
                    }
                    if crossings.count == 2 {
                        b.rod(from: crossings[0], to: crossings[1],
                              r: 0.018, mat)
                    } else if crossings.count == 4 {
                        b.rod(from: crossings[0], to: crossings[1],
                              r: 0.018, mat)
                        b.rod(from: crossings[2], to: crossings[3],
                              r: 0.018, mat)
                    }
                }
            }
        }
        b.lab("电场线（青）", at: pv(-3.6, 2.55, 0), hex: 0x22D3EE, scale: 0.95)
        b.lab(mode == 0 ? "等势线（紫）· 中垂面电势为零（金）" : "等势线（紫）",
              at: pv(2.2, 2.55, 0), hex: 0x9775FA, scale: 0.95)
        // 试探电荷沿场线运动 + 受力箭头 + 电势能柱
        if probePath.count < 4 {
            probePath = [pv(-dV / 2 + 0.5, 0.9, 0), pv(0, 1.1, 0),
                         pv(dV / 2 - 0.5, 0.9, 0)]
        }
        let probe = b.sphere(0.17, PhysMat.glow(0xFFD43B), at: probePath[0])
        let labProbe = b.lab("试探电荷 ＋q", at: pv(0, 0, 0),
                             hex: 0xFFD43B, scale: 0.9)
        let arrowF = b.makeArrow(length: 0.85, hex: 0xFF6B6B)
        b.vectors.addChildNode(arrowF)
        var barEp: SCNNode?
        if b.micro {
            // 场强矢量网格（微观：每点 E 的方向与大小）
            for gx in stride(from: -3.6, through: 3.6, by: 0.9) {
                for gy in stride(from: -1.8, through: 2.2, by: 0.8) {
                    let pt = pv(gx, gy, 0.85)
                    if charges.contains(where: {
                        pvLen(pvSub(pt, $0.pos)) < 0.75 }) { continue }
                    let e = eField(pt)
                    let mag = Double(pvLen(e))
                    b.arrow(from: pt, dir: e,
                            length: physClamp(0.22 + log10(mag + 1) * 0.5,
                                              0.2, 0.72),
                            hex: 0x51CF66, r: 0.028)
                }
            }
            barEp = b.energyBar(at: pv(4.35, -1.6, 0.9), hex: 0xE599F7,
                                label: "电势能")
            b.lab("微观：F=qE 沿场线切线 · 电势能随位置变化",
                  at: pv(0, -1.62, 0.9), hex: 0x51CF66, scale: 0.95)
        }
        var cumulative: [Double] = [0]
        for i in 1..<probePath.count {
            cumulative.append(cumulative[i - 1]
                + Double(pvLen(pvSub(probePath[i], probePath[i - 1]))))
        }
        let totalLen = max(cumulative.last ?? 1, 0.1)
        b.tick { t, _ in
            let s = (t * 0.85).truncatingRemainder(dividingBy: totalLen + 0.6)
            let pos = physPointOnPath(probePath, cumulative: cumulative,
                                      distance: min(s, totalLen))
            probe.position = pos
            labProbe.position = pvAdd(pos, pv(0, 0.48, 0))
            arrowF.position = pos
            physOrientY(arrowF, eField(pos))
            if let barEp {
                let ep = potential(pos)
                b.setBar(barEp, baseY: -1.6,
                         height: physClamp(1.1 + ep * 0.55, 0.08, 2.6))
            }
        }
        _ = Q
    }

    static func uniformField(_ b: PhysBuilder, dist: Double) {
        let gap = 2.2 + dist * 1.6
        let leftX = -gap / 2, rightX = gap / 2
        b.box(0.16, 3.4, 2.6, PhysMat.brushed(0xFF8787),
              at: pv(leftX, 0.3, 0), chamfer: 0.03)
        b.box(0.16, 3.4, 2.6, PhysMat.brushed(0x63A4FF),
              at: pv(rightX, 0.3, 0), chamfer: 0.03)
        for row in 0..<6 {
            for col in 0..<4 {
                let y = -1.15 + Double(row) * 0.58
                let z = -0.95 + Double(col) * 0.63
                b.sphere(0.06, PhysMat.glow(0xFF6B6B),
                         at: pv(leftX + 0.13, y, z))
                b.sphere(0.06, PhysMat.glow(0x4DABF7),
                         at: pv(rightX - 0.13, y, z))
            }
        }
        b.lab("＋极板", at: pv(leftX, 2.35, 0), hex: 0xFF6B6B, scale: 1.0)
        b.lab("－极板", at: pv(rightX, 2.35, 0), hex: 0x4DABF7, scale: 1.0)
        // 匀强场线（平行等距）+ 等势面（半透明平面）
        for row in 0..<4 {
            for col in 0..<3 {
                let y = -0.95 + Double(row) * 0.85
                let z = -0.8 + Double(col) * 0.8
                b.arrow(from: pv(leftX + 0.3, y, z), dir: pv(1, 0, 0),
                        length: gap - 0.6, hex: 0x22D3EE, r: 0.032)
            }
        }
        for i in 1...3 {
            let x = leftX + gap * Double(i) / 4
            b.plane(2.6, 3.4, PhysMat.glow(0x9775FA, alpha: 0.13),
                    at: pv(x, 0.3, 0), rot: pv(0, Double.pi / 2, 0))
            b.lab("等势面", at: pv(x, -1.62, 0), hex: 0x9775FA, scale: 0.8)
        }
        b.lab("匀强电场 E=U/d（U=200V）", at: pv(0, 2.6, 0),
              hex: 0x22D3EE, scale: 1.0)
        // 试探电荷加速穿越
        let probe = b.sphere(0.17, PhysMat.glow(0xFFD43B),
                             at: pv(leftX + 0.4, 0.9, 0))
        let labProbe = b.lab("＋q 加速", at: pv(0, 0, 0),
                             hex: 0xFFD43B, scale: 0.9)
        b.tick { t, _ in
            let phase = t.truncatingRemainder(dividingBy: 2.6)
            let frac = min(phase / 2.2, 1)
            let x = leftX + 0.4 + (gap - 0.8) * frac * frac
            probe.position = pv(x, 0.9, 0)
            labProbe.position = pv(x, 1.42, 0)
        }
        if b.micro {
            b.lattice(center: pv(0, -0.9, 1.15), size: pv(gap * 0.7, 0.7, 0.1),
                      spacing: 0.42, hex: 0xA5D8FF, amp: 0.02, r: 0.05)
            b.lab("微观：板间介质分子（场强处处相同）",
                  at: pv(0, -1.62, 1.15), hex: 0xA5D8FF, scale: 0.9)
        }
    }
}

// MARK: - 磁场 / 复合场 / 电磁感应 / 交流发电机 / 变压器

extension PhysScenes {

    static func magneticField(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("compass", at: pv(4.0, -1.84, 1.6), scale: 0.55, rotY: -0.3)
        if b.micro {
            barMagnet(b)
            return
        }
        let B = b.p("B", 0.5), v = b.p("v", 2), qm = b.p("qm", 1)
        let pitch = b.p("pitch", 90) * Double.pi / 180
        let rPhys = v * 1e6 * sin(pitch) / (qm * 1e7 * B)
        let rv = physClamp(0.65 + rPhys * 2.4, 0.7, 2.0)
        // 线A条形磁铁 + 螺线管器材（后排，N 红 S 蓝磁极贴图）
        b.hdModel("bar_magnet", at: pv(-3.4, -1.84, -2.15),
                  scale: 0.65, rotY: 0.35)
        b.hdModel("solenoid_coil", at: pv(3.5, -1.84, -2.15),
                  scale: 0.55, rotY: -0.3)
        // 匀强磁场区域（半透明体积 + 边框 + × 标记阵列，B 向里）
        b.box(6.4, 3.9, 3.4, PhysMat.glow(0x1D4ED8, alpha: 0.07),
              at: pv(0, 0.1, 0), chamfer: 0.05)
        let edgeMat = PhysMat.glow(0x4DABF7, alpha: 0.8)
        for (x, y) in [(-3.2, -1.85), (3.2, -1.85), (-3.2, 2.05), (3.2, 2.05)] {
            b.rod(from: pv(x, y, -1.7), to: pv(x, y, 1.7), r: 0.03, edgeMat)
        }
        for gx in stride(from: -2.8, through: 2.8, by: 0.8) {
            for gy in stride(from: -1.5, through: 1.8, by: 0.82) {
                b.lab("×", at: pv(gx, gy, -1.62), hex: 0x4DABF7, scale: 0.62)
            }
        }
        b.lab("匀强磁场 B=\(physFmt(B, 2))T（方向向里 ⊗）",
              at: pv(0, 2.5, 0), hex: 0x4DABF7, scale: 1.0)
        // 螺旋/圆周轨迹
        let advance = cos(pitch) * 2.6
        let turns = 2.2
        let helixPts: [SCNVector3] = (0...110).map { i in
            let f = Double(i) / 110
            let ang = f * turns * 2 * Double.pi
            return pv(rv * cos(ang), 0.1 + rv * sin(ang) * 0.88,
                      -advance / 2 + advance * f)
        }
        b.tube(helixPts, r: 0.03, PhysMat.glow(0xFFD43B), joints: false)
        let particle = b.sphere(0.19, PhysMat.glow(0xFF6B6B), at: helixPts[0])
        let labP = b.lab("带电粒子 ＋q", at: pv(0, 0, 0),
                         hex: 0xFF6B6B, scale: 0.9)
        let arrowV = b.makeArrow(length: 1.1, hex: 0x51CF66)
        let arrowF = b.makeArrow(length: 1.1, hex: 0xFF6B6B)
        b.vectors.addChildNode(arrowV)
        b.vectors.addChildNode(arrowF)
        let labV = b.lab("v", at: pv(0, 0, 0), hex: 0x51CF66, scale: 0.9)
        let labF = b.lab("洛伦兹力 f⊥v", at: pv(0, 0, 0),
                         hex: 0xFF6B6B, scale: 0.9)
        b.lab(pitch > 1.45 ? "圆周运动 r=mv/(qB)"
                           : "螺旋运动：垂直分量圆周 + 平行分量匀速",
              at: pv(0, -2.35, 0.9), hex: 0xFFD43B, scale: 0.95)
        // 半径标线
        b.dashed(from: pv(0, 0.1, -advance / 2),
                 to: pv(rv, 0.1, -advance / 2),
                 PhysMat.glow(0xFFD43B, alpha: 0.85))
        b.lab("r", at: pv(rv / 2, 0.42, -advance / 2),
              hex: 0xFFD43B, scale: 0.9)
        var cumulative: [Double] = [0]
        for i in 1..<helixPts.count {
            cumulative.append(cumulative[i - 1]
                + Double(pvLen(pvSub(helixPts[i], helixPts[i - 1]))))
        }
        let totalLen = max(cumulative.last ?? 1, 0.1)
        b.tick { t, _ in
            let s = (t * 2.6).truncatingRemainder(dividingBy: totalLen)
            let pos = physPointOnPath(helixPts, cumulative: cumulative,
                                      distance: s)
            particle.position = pos
            labP.position = pvAdd(pos, pv(0, 0.5, 0))
            let ang = s / totalLen * turns * 2 * Double.pi
            let tangent = pvNorm(pv(-sin(ang), cos(ang) * 0.88,
                                    advance / (turns * 2 * Double.pi * rv)))
            arrowV.position = pos
            physOrientY(arrowV, tangent)
            labV.position = pvAdd(pos, pvScale(tangent, 1.45))
            let inward = pv(-cos(ang), -sin(ang) * 0.88, 0)
            arrowF.position = pos
            physOrientY(arrowF, inward)
            labF.position = pvAdd(pos, pvScale(pvNorm(inward), 1.55))
        }
    }

    static func barMagnet(_ b: PhysBuilder) {
        // 条形磁铁（线A逐件建模，磁极贴图左红 N 右蓝 S，rotY π 使
        // N 极朝 +x 与磁感线/标签一致）+ 磁感线（偶极子场数值积分）
        if b.hdModel("bar_magnet", at: pv(0, -0.37, 0), scale: 1.35,
                     rotY: Double.pi) == nil {
            b.box(1.7, 0.62, 0.62, PhysMat.redPlastic,
                  at: pv(0.85, 0.1, 0), chamfer: 0.05)
            b.box(1.7, 0.62, 0.62, PhysMat.bluePlastic,
                  at: pv(-0.85, 0.1, 0), chamfer: 0.05)
        }
        b.lab("N", at: pv(1.35, 0.1, 0.55), hex: 0xFFFFFF, scale: 1.2)
        b.lab("S", at: pv(-1.35, 0.1, 0.55), hex: 0xFFFFFF, scale: 1.2)
        b.lab("磁感线：外部 N → S，内部 S → N，闭合曲线",
              at: pv(0, 2.55, 0), hex: 0x4DABF7, scale: 1.0)
        func dipoleField(_ pt: SCNVector3) -> SCNVector3 {
            let r = pvSub(pt, pv(0, 0.1, 0))
            let len = max(Double(pvLen(r)), 0.35)
            let m = pv(1, 0, 0)
            let mdotr = Double(pvDot(m, r))
            let term1 = pvScale(r, Float(3 * mdotr / pow(len, 5)))
            let term2 = pvScale(m, Float(1 / pow(len, 3)))
            return pvSub(term1, term2)
        }
        for plane in 0..<3 {
            let phi = Double(plane) * Double.pi / 3
            for i in 0..<10 {
                let alpha = Double(i) / 10 * 2 * Double.pi + 0.3
                let dir = pv(cos(alpha) * 0.55, sin(alpha) * cos(phi),
                             sin(alpha) * sin(phi))
                var pt = pvAdd(pv(1.55, 0.1, 0), pvScale(pvNorm(dir), 0.3))
                var pts = [pt]
                for _ in 0..<130 {
                    let f = dipoleField(pt)
                    let len = pvLen(f)
                    if len < 1e-6 { break }
                    pt = pvAdd(pt, pvScale(f, 0.09 / len))
                    pts.append(pt)
                    if pvLen(pvSub(pt, pv(-1.55, 0.1, 0))) < 0.42 { break }
                    if pvLen(pt) > 5 { break }
                }
                if pts.count > 4 {
                    let sampled = stride(from: 0, to: pts.count, by: 2)
                        .map { pts[$0] }
                    b.tube(sampled, r: 0.022,
                           PhysMat.glow(0x22D3EE, alpha: 0.9), joints: false)
                }
            }
        }
        // 小磁针阵列（指向当地磁场方向）
        for gx in stride(from: -3.2, through: 3.2, by: 1.07) {
            for gy in [-1.55, 1.75] {
                let pt = pv(gx, gy, 0.85)
                let dir = dipoleField(pt)
                b.arrow(from: pvAdd(pt, pvScale(pvNorm(dir), -0.22)),
                        dir: dir, length: 0.44, hex: 0xFF6B6B, r: 0.035)
            }
        }
        b.lab("小磁针 N 极指向 = 磁场方向", at: pv(0, -2.3, 0.85),
              hex: 0xFF6B6B, scale: 0.95)
    }

    // MARK: 复合场 · 速度选择器（三场叠加轨迹数值积分）

    static func compositeField(_ b: PhysBuilder) {
        let v0 = b.p("v0", 1), E = b.p("E", 2), B = b.p("B", 0.2)
        let gOn = b.p("gFactor", 0) > 0.5
        // 极板（上正下负，E 向下）+ B 向里 × 阵列
        b.box(6.6, 0.16, 2.2, PhysMat.brushed(0xFF8787),
              at: pv(0, 1.45, 0), chamfer: 0.03)
        b.box(6.6, 0.16, 2.2, PhysMat.brushed(0x63A4FF),
              at: pv(0, -1.45, 0), chamfer: 0.03)
        b.lab("＋极板", at: pv(-3.6, 1.45, 0), hex: 0xFF6B6B, scale: 0.9)
        b.lab("－极板", at: pv(-3.6, -1.45, 0), hex: 0x4DABF7, scale: 0.9)
        for gx in stride(from: -3.0, through: 3.0, by: 0.75) {
            for gy in stride(from: -1.05, through: 1.05, by: 0.7) {
                b.lab("×", at: pv(gx, gy, -1.05), hex: 0x4DABF7, scale: 0.6)
            }
        }
        b.arrow(from: pv(3.75, 1.1, 0), dir: pv(0, -1, 0), length: 1.5,
                hex: 0xE599F7, label: "E")
        b.lab("B 向里 ⊗", at: pv(3.75, -0.75, 0), hex: 0x4DABF7, scale: 0.9)
        if gOn {
            b.arrow(from: pv(-3.75, 0.8, 0.9), dir: pv(0, -1, 0),
                    length: 1.1, hex: 0xADB5BD, label: "mg")
        }
        // 入射口 / 出射狭缝屏
        b.box(0.14, 1.15, 1.6, PhysMat.darkMetal, at: pv(-3.45, 0.95, 0))
        b.box(0.14, 1.15, 1.6, PhysMat.darkMetal, at: pv(-3.45, -0.95, 0))
        b.box(0.14, 1.15, 1.6, PhysMat.darkMetal, at: pv(3.45, 0.95, 0))
        b.box(0.14, 1.15, 1.6, PhysMat.darkMetal, at: pv(3.45, -0.95, 0))
        b.lab("入射 v₀", at: pv(-3.45, 2.0, 0), hex: 0x51CF66, scale: 0.9)
        b.lab("出射狭缝", at: pv(3.45, 2.0, 0), hex: 0xFFD43B, scale: 0.9)
        // 轨迹积分：ay = −kE·E + kB·B·vx − g，ax = −kB·B·vy
        // kE=0.9，kB=9 时平衡条件恰为 v₀=E/B（×10⁵ m/s 单位）
        var pts: [SCNVector3] = []
        var px = -3.35, py = 0.0, vx = v0 * 1.55, vy = 0.0
        let dt = 0.016
        var hitPlate = false
        for _ in 0..<420 {
            pts.append(pv(px, py, 0))
            // 整体 0.45 缩放只改偏转幅度, 不改平衡条件 v=E/B
            let ax = 0.45 * (-9 * B * vy / 1.55)
            let ay = 0.45 * (-0.9 * E + 9 * B * (vx / 1.55))
                - (gOn ? 0.85 : 0)
            vx += ax * dt
            vy += ay * dt
            px += vx * dt
            py += vy * dt
            if abs(py) > 1.32 { hitPlate = true; break }
            if px > 3.4 { break }
        }
        pts.append(pv(px, py, 0))
        let vSel = E / (10 * B)
        let straight = abs(v0 - vSel) < 0.03 && !gOn
        b.tube(pts, r: 0.032,
               PhysMat.glow(straight ? 0x51CF66 : 0xFFD43B), joints: false)
        b.dashed(from: pv(-3.35, 0, 0.55), to: pv(3.4, 0, 0.55),
                 PhysMat.glow(0xA5D8FF, alpha: 0.7))
        b.lab(straight ? "qE=qvB：直线通过！" :
                (hitPlate ? "偏转打在极板上" : "偏转通过（未对准狭缝）"),
              at: pv(0, 2.5, 0),
              hex: straight ? 0x51CF66 : 0xFFD43B, scale: 1.05)
        b.lab("选择速度 v=E/B=\(physFmt(vSel))×10⁵m/s",
              at: pv(0, -2.05, 0.9), hex: 0xA5D8FF, scale: 0.95)
        let particle = b.sphere(0.18, PhysMat.glow(0xFF6B6B), at: pts[0])
        let arrowE = b.makeArrow(length: 0.95, hex: 0xE599F7)
        let arrowB = b.makeArrow(length: 0.95, hex: 0x51CF66)
        b.vectors.addChildNode(arrowE)
        b.vectors.addChildNode(arrowB)
        let labE = b.lab("qE", at: pv(0, 0, 0), hex: 0xE599F7, scale: 0.85)
        let labB = b.lab("qvB", at: pv(0, 0, 0), hex: 0x51CF66, scale: 0.85)
        if b.micro {
            // 电荷分离微观（磁流体/霍尔）：正负离子反向偏转
            for (sign, hex, yOff) in [(1.0, UInt32(0xFF6B6B), 0.55),
                                      (-1.0, UInt32(0x4DABF7), -0.55)] {
                let path: [SCNVector3] = (0...24).map { i in
                    let f = Double(i) / 24
                    return pv(-3.2 + f * 6.4,
                              sign * (0.15 + 0.95 * f * f) + yOff * 0,
                              1.05)
                }
                b.tube(path, r: 0.02, PhysMat.glow(hex, alpha: 0.75),
                       joints: false)
                b.flow(path: path, count: 9, speed: 1.1, hex: hex, r: 0.07)
            }
            b.lab("微观：正离子偏向一极、负离子偏向另一极（霍尔效应/磁流体发电）",
                  at: pv(0, -2.45, 1.05), hex: 0xFFD43B, scale: 0.9)
        }
        var cumulative: [Double] = [0]
        for i in 1..<pts.count {
            cumulative.append(cumulative[i - 1]
                + Double(pvLen(pvSub(pts[i], pts[i - 1]))))
        }
        let totalLen = max(cumulative.last ?? 1, 0.1)
        b.tick { t, _ in
            let s = (t * 2.2).truncatingRemainder(dividingBy: totalLen + 0.5)
            let pos = physPointOnPath(pts, cumulative: cumulative,
                                      distance: min(s, totalLen))
            particle.position = pos
            arrowE.position = pvAdd(pos, pv(-0.35, 0, 0.45))
            physOrientY(arrowE, pv(0, -1, 0))
            arrowE.scale = SCNVector3(
                1, Float(physClamp(E / 3, 0.25, 1.4)), 1)
            labE.position = pvAdd(pos, pv(-0.35, -1.15, 0.45))
            arrowB.position = pvAdd(pos, pv(0.35, 0, 0.45))
            physOrientY(arrowB, pv(0, 1, 0))
            arrowB.scale = SCNVector3(
                1, Float(physClamp(B * v0 / 0.6, 0.25, 1.4)), 1)
            labB.position = pvAdd(pos, pv(0.35, 1.2, 0.45))
        }
    }

    // MARK: 电磁感应（磁铁-螺线管-灵敏电流计-Φ/e 同步图像）

    static func induction(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("electromagnet", at: pv(-3.9, -1.84, 1.45), scale: 0.62, rotY: 0.35)
        let speed = b.p("speed", 1), turns = b.p("turns", 400)
        let bField = b.p("B", 0.3)
        let coilCenter = pv(1.35, 0.35, 0)
        // 螺线管：玻璃骨架 + 铜线螺旋
        b.cyl(0.82, 2.3, PhysMat.glass(0xBFE6F5, alpha: 0.16),
              at: coilCenter, rot: pv(0, 0, Double.pi / 2))
        let coilPts = b.helixX(from: 0.25, to: 2.45, y: 0.35, z: 0,
                               radius: 0.88, turns: 9)
        b.tube(coilPts, r: 0.045, PhysMat.copper, joints: false)
        b.lab("螺线管 N=\(physFmt(turns, 0))匝",
              at: pv(1.35, 1.75, 0), hex: 0xFFA94D, scale: 0.95)
        b.stand(x: 1.35, z: -0.9, height: 1.6, clampTo: pv(1.35, -0.35, -0.3))
        // 条形磁铁（往复运动，N 极朝向线圈）
        let magnet = SCNNode()
        b.box(0.95, 0.58, 0.58, PhysMat.bluePlastic, at: pv(-0.48, 0, 0),
              chamfer: 0.05, to: magnet)
        b.box(0.95, 0.58, 0.58, PhysMat.redPlastic, at: pv(0.48, 0, 0),
              chamfer: 0.05, to: magnet)
        magnet.position = pv(-2.3, 0.35, 0)
        b.add(magnet)
        let labN = b.lab("N", at: pv(-1.35, 0.35, 0.55),
                         hex: 0xFFFFFF, scale: 1.1)
        let labS = b.lab("S", at: pv(-3.25, 0.35, 0.55),
                         hex: 0xFFFFFF, scale: 1.1)
        // 磁感线束（随磁铁移动的发光线）
        var fieldLines: [SCNNode] = []
        for i in 0..<7 {
            let ang = Double(i) / 7 * 2 * Double.pi
            let y0 = 0.35 + 0.34 * cos(ang), z0 = 0.34 * sin(ang)
            let line = b.rod(from: pv(-1.3, y0, z0),
                             to: pv(0.35, 0.35 + 0.55 * cos(ang),
                                    0.55 * sin(ang)),
                             r: 0.018, PhysMat.glow(0x22D3EE, alpha: 0.8))
            fieldLines.append(line)
        }
        // 线A器材台（后排）：螺线管（26 匝铜绕组）+ 条形磁铁
        b.hdModel("solenoid_coil", at: pv(1.35, -1.84, -2.1), scale: 0.62)
        b.hdModel("bar_magnet", at: pv(-2.7, -1.84, -2.15),
                  scale: 0.6, rotY: 0.3)
        // 灵敏电流计 + 导线
        let needle = b.gauge(at: pv(1.35, -1.05, 0.75), radius: 0.5,
                             unit: "μA", label: "灵敏电流计")
        b.tube([pv(0.35, -0.45, 0.4), pv(0.7, -1.05, 0.75),
                pv(1.0, -1.05, 0.75)], r: 0.035, PhysMat.copper,
               joints: false)
        b.tube([pv(2.4, -0.45, 0.4), pv(2.1, -1.05, 0.75),
                pv(1.7, -1.05, 0.75)], r: 0.035, PhysMat.copper,
               joints: false)
        // Φ-t 与 e-t 同步图像（e = −N·dΦ/dt，斜率最大处 e 最大）
        let omega = 1.5 * speed
        func flux(_ t: Double) -> Double {
            let d = 2.6 - 0.95 * sin(omega * t)
            return 1 / (1 + pow(d / 1.6, 2))
        }
        let tPeriod = 2 * Double.pi / omega
        let curvePhi = (0...60).map { i -> (Double, Double) in
            let tt = tPeriod * Double(i) / 60
            return (tt, flux(tt))
        }
        let gr = b.graph(at: pv(-2.55, 1.55, -1.7), width: 2.9, height: 1.8,
                         xRange: (0, tPeriod), yRange: (-0.85, 0.85),
                         title: "Φ-t（青）与 e-t（红）", xLabel: "t",
                         yLabel: "Φ/e", curve: curvePhi, hex: 0x22D3EE)
        let curveE = (0...60).map { i -> (Double, Double) in
            let tt = tPeriod * Double(i) / 60
            let dPhi = (flux(tt + 0.01) - flux(tt - 0.01)) / 0.02
            return (tt, physClamp(-dPhi * 1.9, -0.82, 0.82))
        }
        b.tube(curveE.map { gr.map($0.0, $0.1) }, r: 0.026,
               PhysMat.glow(0xFF6B6B), to: gr.node, joints: false)
        let dotE = b.sphere(0.07, PhysMat.glow(0xFF6B6B),
                            at: gr.map(0, 0), to: gr.node)
        b.lab("楞次定律：感应电流阻碍磁通变化",
              at: pv(1.35, 2.45, 0), hex: 0xFFD43B, scale: 1.0)
        // 线圈中电子（位移 ∝ Φ，方向随 dΦ/dt 反转）
        var electrons: [SCNNode] = []
        for _ in 0..<26 {
            electrons.append(b.sphere(0.055, PhysMat.glow(0x4DABF7),
                                      at: coilPts[0]))
        }
        var coilCum: [Double] = [0]
        for i in 1..<coilPts.count {
            coilCum.append(coilCum[i - 1]
                + Double(pvLen(pvSub(coilPts[i], coilPts[i - 1]))))
        }
        let coilLen = max(coilCum.last ?? 1, 0.1)
        if b.micro {
            // 感生电场涡旋箭头（绕线圈轴的环形电场）
            for i in 0..<10 {
                let ang = Double(i) / 10 * 2 * Double.pi
                let pos = pv(1.35, 0.35 + 1.18 * cos(ang),
                             1.18 * sin(ang))
                let tangent = pv(0, -sin(ang), cos(ang))
                b.arrow(from: pos, dir: tangent, length: 0.5,
                        hex: 0xE599F7, r: 0.032)
            }
            b.lab("微观：变化磁场激发涡旋电场，驱动电子",
                  at: pv(1.35, -1.95, 0.9), hex: 0xE599F7, scale: 0.95)
        }
        let eScale = physClamp(turns / 400 * bField / 0.3, 0.3, 2.2)
        b.tick { t, _ in
            let mx = -2.3 + 0.95 * sin(omega * t)
            magnet.position.x = Float(mx)
            labN.position.x = Float(mx + 0.95)
            labS.position.x = Float(mx - 0.95)
            for (i, line) in fieldLines.enumerated() {
                let ang = Double(i) / 7 * 2 * Double.pi
                b.setRod(line,
                         from: pv(mx + 1.0, 0.35 + 0.34 * cos(ang),
                                  0.34 * sin(ang)),
                         to: pv(0.35, 0.35 + 0.55 * cos(ang),
                                0.55 * sin(ang)), r: 0.018)
            }
            let dPhi = (flux(t + 0.01) - flux(t - 0.01)) / 0.02
            let emf = -dPhi * eScale
            needle.eulerAngles.z = Float(
                physClamp(emf * 1.15, -1.15, 1.15))
            let tt = t.truncatingRemainder(dividingBy: tPeriod)
            gr.dot.position = gr.map(tt, flux(tt))
            dotE.position = gr.map(tt, physClamp(-dPhi * 1.9, -0.82, 0.82))
            let offset = flux(t) * coilLen * 0.55
            for (i, electron) in electrons.enumerated() {
                let s = (offset + Double(i) / 26 * coilLen)
                    .truncatingRemainder(dividingBy: coilLen)
                electron.position = physPointOnPath(
                    coilPts, cumulative: coilCum, distance: s)
            }
        }
    }

    // MARK: 交流发电机（线圈旋转 ↔ 正弦图像同步）

    static func acGenerator(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("electric_motor", at: pv(-3.9, -1.84, 1.5), scale: 0.62, rotY: 0.4)
        let bField = b.p("B", 0.5), area = b.p("area", 200)
        let turns = b.p("turns", 50), freq = b.p("freq", 1)
        let em = turns * bField * area * 1e-4 * 2 * Double.pi * freq
        // 磁极（N 左 S 右，B 向右）+ 磁场箭头
        b.box(0.85, 2.6, 1.9, PhysMat.redPlastic, at: pv(-2.55, 0.35, 0),
              chamfer: 0.08)
        b.box(0.85, 2.6, 1.9, PhysMat.bluePlastic, at: pv(0.55, 0.35, 0),
              chamfer: 0.08)
        b.lab("N", at: pv(-2.55, 0.35, 1.15), hex: 0xFFFFFF, scale: 1.3)
        b.lab("S", at: pv(0.55, 0.35, 1.15), hex: 0xFFFFFF, scale: 1.3)
        for row in 0..<3 {
            for col in 0..<2 {
                let y = -0.45 + Double(row) * 0.8
                let z = -0.45 + Double(col) * 0.9
                b.arrow(from: pv(-2.05, y, z), dir: pv(1, 0, 0),
                        length: 2.05, hex: 0x4DABF7, r: 0.03)
            }
        }
        b.lab("B", at: pv(-1.0, 1.95, 0), hex: 0x4DABF7, scale: 1.1)
        // 旋转线圈（绕竖直轴，法线 n 初始沿 B → 中性面 Φ 最大）
        let coilGroup = SCNNode()
        coilGroup.position = pv(-1.0, 0.35, 0)
        let coilW = 1.85, coilH = 1.9
        for turn in 0..<3 {
            let off = (Double(turn) - 1) * 0.07
            let frame: [SCNVector3] = [
                pv(off, -coilH / 2, -coilW / 2), pv(off, coilH / 2, -coilW / 2),
                pv(off, coilH / 2, coilW / 2), pv(off, -coilH / 2, coilW / 2),
                pv(off, -coilH / 2, -coilW / 2),
            ]
            b.tube(frame, r: 0.04, PhysMat.copper, to: coilGroup,
                   joints: false)
        }
        b.cyl(0.05, 3.1, PhysMat.steel, at: pv(0, 0, 0), to: coilGroup)
        let normalArrow = b.makeArrow(length: 1.15, hex: 0xFFD43B, r: 0.04)
        normalArrow.position = pv(0, 0, 0)
        physOrientY(normalArrow, pv(1, 0, 0))
        coilGroup.addChildNode(normalArrow)
        b.add(coilGroup)
        let labNormal = b.lab("法线 n", at: pv(0, 0, 0),
                              hex: 0xFFD43B, scale: 0.85)
        // 底座 + 滑环 + 电刷
        b.box(3.6, 0.22, 2.3, PhysMat.darkMetal, at: pv(-1.0, -1.62, 0))
        b.cyl(0.22, 0.16, PhysMat.brass, at: pv(-1.0, -1.28, 0))
        b.cyl(0.22, 0.16, PhysMat.brass, at: pv(-1.0, -1.48, 0))
        b.box(0.3, 0.14, 0.3, PhysMat.rubber, at: pv(-0.68, -1.38, 0))
        b.lab("滑环+电刷", at: pv(-0.15, -1.38, 0.7),
              hex: 0xA5D8FF, scale: 0.8)
        // 外电路灯泡（亮度 |e|）
        b.tube([pv(-0.68, -1.38, 0), pv(1.9, -1.38, 0.6),
                pv(1.9, -0.75, 0.6)], r: 0.04, PhysMat.copper, joints: false)
        let filament = b.bulb(at: pv(1.9, -0.35, 0.6), scale: 1.15)
        // 正弦图像同步面板
        let tPeriod = 1 / freq
        let curve = (0...80).map { i -> (Double, Double) in
            let tt = tPeriod * 2 * Double(i) / 80
            return (tt, em * sin(2 * Double.pi * freq * tt))
        }
        let gr = b.graph(at: pv(3.05, 1.25, -1.55), width: 3.1, height: 2.1,
                         xRange: (0, tPeriod * 2),
                         yRange: (-em * 1.18, em * 1.18),
                         title: "e-t 正弦图像（与线圈同步）", xLabel: "t",
                         yLabel: "e/V", curve: curve, hex: 0xFFD43B)
        let connector = b.rod(from: pv(-1.0, 1.6, 0),
                              to: pv(3.05, 1.25, -1.4), r: 0.016,
                              PhysMat.glow(0xFFD43B, alpha: 0.65))
        let labState = b.lab("线圈旋转 · e=Em·sinθ（中性面 e=0）", at: pv(-1.0, 2.45, 0),
                             hex: 0xFFD43B, scale: 1.0)
        // 线圈电子流（微观）
        var electrons: [SCNNode] = []
        let coilPath: [SCNVector3] = [
            pv(0, -coilH / 2, -coilW / 2), pv(0, coilH / 2, -coilW / 2),
            pv(0, coilH / 2, coilW / 2), pv(0, -coilH / 2, coilW / 2),
            pv(0, -coilH / 2, -coilW / 2),
        ]
        if b.micro {
            for _ in 0..<20 {
                let dot = b.sphere(0.06, PhysMat.glow(0x4DABF7),
                                   at: coilPath[0], to: coilGroup)
                electrons.append(dot)
            }
            b.lab("微观：电子流方向每半周期反转一次",
                  at: pv(1.2, -2.15, 0.9), hex: 0x4DABF7, scale: 0.95)
        }
        var coilCum: [Double] = [0]
        for i in 1..<coilPath.count {
            coilCum.append(coilCum[i - 1]
                + Double(pvLen(pvSub(coilPath[i], coilPath[i - 1]))))
        }
        let coilLen = max(coilCum.last ?? 1, 0.1)
        let omega = 2 * Double.pi * freq * 0.8
        // 线A手摇发电机器材（右前）：线圈/转轴/摇柄 group 绕转轴同步转
        var hdGenCoil: SCNNode?
        if let gen = b.hdModel("generator_model",
                               at: pv(3.15, -1.84, 1.15),
                               scale: 0.68, rotY: -0.55) {
            hdGenCoil = PhysHD.pivotGroup(
                in: gen,
                names: ["coil", "coil2", "shaft", "slip_ring_a",
                        "slip_ring_b", "crank", "crank_grip"],
                pivot: SCNVector3(0, 1.12, 0))
        }
        b.tick { t, _ in
            let theta = omega * t
            coilGroup.eulerAngles.y = Float(theta)
            hdGenCoil?.eulerAngles.z = Float(theta)
            labNormal.position = pv(-1.0 + 1.55 * cos(theta), 0.35,
                                    -1.55 * sin(theta))
            let eNow = em * sin(theta)
            filament.emission.intensity = CGFloat(
                0.08 + abs(eNow) / max(em, 0.01) * 1.5)
            let tt = (theta / (2 * Double.pi * freq))
                .truncatingRemainder(dividingBy: tPeriod * 2)
            gr.dot.position = gr.map(tt, eNow)
            b.setRod(connector, from: pv(-1.0, 1.6, 0),
                     to: pv(3.05 + Double(gr.dot.position.x),
                            1.25 + Double(gr.dot.position.y), -1.45),
                     r: 0.016)
            let nearNeutral = abs(sin(theta)) < 0.22
            let nearPeak = abs(cos(theta)) < 0.22
            labState.position = pv(-1.0, 2.45, 0)
            _ = nearNeutral; _ = nearPeak
            if !electrons.isEmpty {
                let offset = (1 - cos(theta)) * coilLen * 0.16
                for (i, electron) in electrons.enumerated() {
                    let s = (offset + Double(i) / 20 * coilLen)
                        .truncatingRemainder(dividingBy: coilLen)
                    electron.position = physPointOnPath(
                        coilPath, cumulative: coilCum, distance: s)
                }
            }
        }
        b.lab("Em=\(physFmt(em))V  E有效=\(physFmt(em / sqrt(2)))V",
              at: pv(3.05, -0.15, -1.55), hex: 0xFFD43B, scale: 0.95)
    }

    // MARK: 变压器

    static func transformer(_ b: PhysBuilder) {
        let n1 = b.p("n1", 1000), n2 = b.p("n2", 250)
        let u1 = b.p("u1", 220)
        let u2 = u1 * n2 / n1
        // 铁芯（叠片框）
        let coreMat = PhysMat.pbr(0x5B7A99, roughness: 0.42, metalness: 0.8)
        b.box(0.85, 3.3, 0.85, coreMat, at: pv(-1.55, 0.15, 0), chamfer: 0.04)
        b.box(0.85, 3.3, 0.85, coreMat, at: pv(1.55, 0.15, 0), chamfer: 0.04)
        b.box(3.95, 0.85, 0.85, coreMat, at: pv(0, 1.8, 0), chamfer: 0.04)
        b.box(3.95, 0.85, 0.85, coreMat, at: pv(0, -1.5, 0), chamfer: 0.04)
        for i in 0..<7 {
            b.box(3.98, 0.03, 0.88, PhysMat.darkMetal,
                  at: pv(0, -1.85 + Double(i) * 0.11, 0))
        }
        b.lab("铁芯（导磁）", at: pv(0, 2.55, 0), hex: 0xA5D8FF, scale: 0.95)
        // 原/副线圈（匝数视觉比例）
        func winding(centerX: Double, turnsVisual: Double,
                     hex: UInt32) {
            var pts: [SCNVector3] = []
            let steps = Int(turnsVisual * 16)
            for i in 0...steps {
                let f = Double(i) / Double(steps)
                let ang = f * turnsVisual * 2 * Double.pi
                pts.append(pv(centerX + 0.62 * cos(ang),
                              1.05 - f * 1.9, 0.62 * sin(ang)))
            }
            b.tube(pts, r: 0.05, PhysMat.pbr(hex, roughness: 0.3,
                                             metalness: 0.9),
                   joints: false)
        }
        let ratio = physClamp(n2 / n1, 0.15, 3)
        winding(centerX: -1.55, turnsVisual: 9, hex: 0xC47B4A)
        winding(centerX: 1.55, turnsVisual: 9 * ratio, hex: 0xD9A441)
        b.lab("原线圈 N₁=\(physFmt(n1, 0))", at: pv(-1.55, -2.05, 0.9),
              hex: 0xFFA94D, scale: 0.95)
        b.lab("副线圈 N₂=\(physFmt(n2, 0))", at: pv(1.55, -2.05, 0.9),
              hex: 0xFFD43B, scale: 0.95)
        // 磁通环流（发光点沿铁芯回路）
        let fluxPath: [SCNVector3] = [
            pv(-1.55, -1.5, 0.55), pv(-1.55, 1.8, 0.55),
            pv(1.55, 1.8, 0.55), pv(1.55, -1.5, 0.55),
            pv(-1.55, -1.5, 0.55),
        ]
        b.flow(path: fluxPath, count: b.micro ? 34 : 18, speed: 1.6,
               hex: 0x22D3EE, r: 0.065)
        b.lab("交变磁通 Φ", at: pv(0, 0.15, 0.85), hex: 0x22D3EE, scale: 0.95)
        // 线A器材台（后排）：叠片铁芯变压器 + 示波器
        b.hdModel("transformer_core", at: pv(0, -1.84, -2.15),
                  scale: 0.85)
        b.hdModel("oscilloscope", at: pv(-3.95, -1.84, -1.75),
                  scale: 0.58, rotY: 0.35)
        // 输入交流源 + 输出灯泡 + 电压柱
        b.box(0.9, 0.9, 0.7, PhysMat.bluePlastic, at: pv(-3.7, -0.6, 0.6),
              chamfer: 0.08)
        b.lab("交流 U₁=\(physFmt(u1, 0))V", at: pv(-3.7, 0.25, 0.6),
              hex: 0xA5D8FF, scale: 0.95)
        b.tube([pv(-3.7, -0.15, 0.6), pv(-2.3, 0.9, 0.6),
                pv(-2.17, 1.05, 0.3)], r: 0.04, PhysMat.copper,
               joints: false)
        b.tube([pv(-3.7, -1.05, 0.6), pv(-2.3, -0.9, 0.6),
                pv(-2.17, -0.85, 0.3)], r: 0.04, PhysMat.copper,
               joints: false)
        let filament = b.bulb(at: pv(3.7, -0.35, 0.6), scale: 1.2)
        b.tube([pv(2.17, 1.05, 0.3), pv(3.7, 0.45, 0.6),
                pv(3.7, 0.05, 0.6)], r: 0.04, PhysMat.copper,
               joints: false)
        b.tube([pv(2.17, -0.85, 0.3), pv(3.7, -1.15, 0.6)],
               r: 0.04, PhysMat.copper, joints: false)
        b.lab("U₂=\(physFmt(u2, 0))V", at: pv(3.7, 0.75, 0.6),
              hex: 0xFFD43B, scale: 1.0)
        let barU1 = b.energyBar(at: pv(-3.7, -1.6, -0.9), hex: 0x4DABF7,
                                label: "U₁")
        let barU2 = b.energyBar(at: pv(3.7, -1.6, -0.9), hex: 0xFFD43B,
                                label: "U₂")
        let uScale = 2.2 / max(u1, u2, 1)
        b.setBar(barU1, baseY: -1.6, height: u1 * uScale)
        b.setBar(barU2, baseY: -1.6, height: u2 * uScale)
        if b.micro {
            b.lab("微观：原线圈电流 → 铁芯交变磁通 → 副线圈感应电动势",
                  at: pv(0, -2.45, 0.9), hex: 0x22D3EE, scale: 0.92)
            b.flow(path: [pv(-3.7, -0.15, 0.95), pv(-2.3, 0.9, 0.95)],
                   count: 8, speed: 0.9, hex: 0x4DABF7, r: 0.055)
        }
        let glowScale: Double = physClamp(u2 / 220.0, 0.15, 1.4)
        b.tick { (t: Double, _: Double) in
            let flicker: Double = abs(sin(t * 6.3))
            filament.emission.intensity = CGFloat(0.35 + 0.75 * flicker * glowScale)
        }
    }
}

// MARK: - 光学 / 热学 / 原子

extension PhysScenes {

    static func opticsLens(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("convex_lens_set", at: pv(-3.75, -1.84, 1.65), scale: 0.62, rotY: 0.35)
        b.hdModel("triangular_prism", at: pv(3.85, -1.84, 1.7), scale: 0.6, rotY: -0.4)
        let f = b.p("f", 10), u = b.p("u", 30), hObj = b.p("h", 3)
        let scale = 0.085
        let lensX = 0.4
        let objX = lensX - u * scale
        let axisY = -0.35
        // 线A透镜光具座器材（后排：蜡烛/透镜环/光屏逐件建模）
        b.hdModel("optical_bench_lens", at: pv(0, -1.84, -1.95),
                  scale: 0.85)
        b.hdModel("prism_spectrometer", at: pv(3.55, -1.84, -1.9),
                  scale: 0.52, rotY: -0.4)
        // 光具座导轨 + 刻度
        b.box(9.2, 0.16, 0.9, PhysMat.darkMetal, at: pv(0, -1.68, 0))
        for i in 0...18 {
            b.box(0.035, 0.1, 0.7, PhysMat.glow(0x2E6FB8, alpha: 0.85),
                  at: pv(-4.5 + Double(i) * 0.5, -1.56, 0))
        }
        b.dashed(from: pv(-4.4, axisY, 0.55), to: pv(4.4, axisY, 0.55),
                 PhysMat.glow(0xA5D8FF, alpha: 0.7))
        b.lab("主光轴", at: pv(4.15, axisY + 0.35, 0.55),
              hex: 0xA5D8FF, scale: 0.8)
        // 凸透镜（玻璃双凸 + 金属镜框 + 支架）
        let lens = b.sphere(1.05, PhysMat.glass(0xBFE6F5, alpha: 0.30),
                            at: pv(lensX, axisY, 0),
                            scale: SCNVector3(0.22, 1.25, 1.25))
        _ = lens
        b.torus(1.32, 0.06, PhysMat.brass, at: pv(lensX, axisY, 0),
                rot: pv(0, Double.pi / 2, 0))
        b.rod(from: pv(lensX, axisY - 1.3, 0), to: pv(lensX, -1.6, 0),
              r: 0.05, PhysMat.darkMetal)
        b.lab("凸透镜 f=\(physFmt(f, 1))cm", at: pv(lensX, axisY + 1.85, 0),
              hex: 0x7FE7FF, scale: 0.95)
        // 焦点 F / 2F 标记
        for (fx, name) in [(lensX - f * scale, "F"), (lensX + f * scale, "F"),
                           (lensX - 2 * f * scale, "2F"),
                           (lensX + 2 * f * scale, "2F")] {
            b.sphere(0.07, PhysMat.glow(0xFFD43B), at: pv(fx, axisY, 0.55))
            b.lab(name, at: pv(fx, axisY - 0.42, 0.55),
                  hex: 0xFFD43B, scale: 0.8)
        }
        // 物：发光箭头 + 蜡烛
        let hV = hObj * 0.42
        b.cyl(0.14, 0.85, PhysMat.whitePlastic, at: pv(objX, -1.18, 0))
        let flame = b.sphere(0.13, PhysMat.glow(0xFFA94D),
                             at: pv(objX, axisY + hV + 0.12, 0),
                             scale: SCNVector3(0.75, 1.5, 0.75))
        b.arrow(from: pv(objX, axisY, 0), dir: pv(0, 1, 0), length: hV,
                hex: 0xFF6B6B, label: "物")
        b.lab("u=\(physFmt(u, 0))cm", at: pv(objX, -1.95, 0.7),
              hex: 0xFF6B6B, scale: 0.9)
        // 三条特殊光线 + 像
        let objTip = pv(objX, axisY + hV, 0)
        let virtual = u < f
        let vDist = abs(u - f) < 0.5 ? 999.0 : f * u / (u - f)
        let imgX = lensX + vDist * scale
        let imgH = virtual ? hV * abs(vDist / u) : -hV * abs(vDist / u)
        let imgTip = pv(imgX, axisY + imgH, 0)
        let rayMat = PhysMat.glow(0xFFD43B, alpha: 0.95)
        // 1 平行主轴 → 过焦点
        b.tube([objTip, pv(lensX, axisY + hV, 0),
                virtual ? pv(4.3, axisY + hV + (4.3 - lensX)
                             * (hV / (f * scale)), 0)
                        : imgTip],
               r: 0.026, rayMat, joints: false)
        // 2 过光心不偏折
        b.tube([objTip, pv(lensX, axisY, 0),
                virtual ? pv(4.3, axisY - hV * (4.3 - objX)
                             / max(u * scale, 0.1) + hV, 0)
                        : imgTip],
               r: 0.026, PhysMat.glow(0x51CF66), joints: false)
        // 3 过焦点 → 平行（u>f 时）
        if !virtual && abs(vDist) < 200 {
            let lensY3 = axisY + imgH
            b.tube([objTip, pv(lensX, lensY3, 0), imgTip],
                   r: 0.026, PhysMat.glow(0x4DABF7), joints: false)
        }
        if virtual {
            // 虚像：反向延长线虚线 + 放大正立虚像
            b.dashed(from: pv(lensX, axisY + hV, 0), to: imgTip,
                     PhysMat.glow(0xFFD43B, alpha: 0.8))
            b.dashed(from: pv(lensX, axisY, 0), to: imgTip,
                     PhysMat.glow(0x51CF66, alpha: 0.8))
            b.arrow(from: pv(imgX, axisY, 0), dir: pv(0, 1, 0),
                    length: abs(imgH), hex: 0xE599F7, label: "虚像")
            b.lab("u<f：正立放大虚像（放大镜）", at: pv(0, 2.5, 0),
                  hex: 0xE599F7, scale: 1.0)
        } else if abs(vDist) < 200 {
            // 光屏 + 倒立实像
            let screenX = physClamp(imgX, lensX + 0.5, 4.35)
            b.box(0.1, 2.6, 2.0, PhysMat.whitePlastic,
                  at: pv(screenX + 0.12, axisY, 0), chamfer: 0.03)
            b.rod(from: pv(screenX + 0.12, axisY - 1.3, 0),
                  to: pv(screenX + 0.12, -1.6, 0), r: 0.05,
                  PhysMat.darkMetal)
            b.arrow(from: pv(screenX, axisY, 0), dir: pv(0, -1, 0),
                    length: abs(imgH), hex: 0xFF6B6B, label: "实像")
            b.lab("光屏 v=\(physFmt(vDist, 1))cm",
                  at: pv(screenX, axisY + 1.7, 0), hex: 0xFF6B6B, scale: 0.9)
        }
        if b.micro {
            // 光子流沿光线传播
            b.flow(path: [objTip, pv(lensX, axisY + hV, 0),
                          virtual ? pv(4.2, axisY + hV * 1.6, 0) : imgTip],
                   count: 14, speed: 1.6, hex: 0xFFD43B, r: 0.055)
            b.flow(path: [objTip, pv(lensX, axisY, 0),
                          virtual ? pv(4.2, axisY - hV, 0) : imgTip],
                   count: 14, speed: 1.6, hex: 0x51CF66, r: 0.055)
            b.lab("微观：光子流经透镜折射汇聚",
                  at: pv(0, -2.25, 0.9), hex: 0xFFD43B, scale: 0.95)
        }
        b.tick { t, _ in
            flame.scale = SCNVector3(
                0.75, Float(1.5 + 0.18 * sin(t * 11)), 0.75)
        }
    }

    static func interference(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("light_source", at: pv(-4.0, -1.84, 1.6), scale: 0.62, rotY: 0.4)
        let lambda = b.p("lambda", 550), d = b.p("d", 0.25)
        let L = b.p("L", 1)
        let dxMm = L * lambda / (d * 1000)
        // 线A双缝光具座器材（后排：激光器/双缝板/光屏逐件建模）
        b.hdModel("double_slit_bench", at: pv(0, -1.84, -1.95),
                  scale: 0.85)
        // 激光器 + 光束
        let laserHex: UInt32 = lambda < 480 ? 0x4DABF7
            : (lambda < 580 ? 0x51CF66 : 0xFF6B6B)
        b.box(1.15, 0.62, 0.62, PhysMat.darkMetal, at: pv(-3.85, 0.25, 0),
              chamfer: 0.07)
        b.cyl(0.16, 0.35, PhysMat.brass, at: pv(-3.18, 0.25, 0),
              rot: pv(0, 0, Double.pi / 2))
        b.lab("激光 λ=\(physFmt(lambda, 0))nm", at: pv(-3.85, 1.05, 0),
              hex: laserHex, scale: 0.95)
        b.tube([pv(-3.0, 0.25, 0), pv(-1.55, 0.25, 0)], r: 0.045,
               PhysMat.glow(laserHex), joints: false)
        // 双缝板
        b.box(0.14, 2.9, 2.2, PhysMat.darkMetal, at: pv(-1.45, 0.25, 0),
              chamfer: 0.03)
        let slitGap = 0.35 + d * 0.9
        for sy in [-slitGap / 2, slitGap / 2] {
            b.box(0.18, 0.55, 0.09, PhysMat.glow(laserHex),
                  at: pv(-1.45, 0.25 + sy, 0))
        }
        b.lab("双缝 d=\(physFmt(d, 2))mm", at: pv(-1.45, 2.05, 0),
              hex: 0xA5D8FF, scale: 0.95)
        // 缝后扩散光锥（半透明）
        for sy in [-slitGap / 2, slitGap / 2] {
            let coneNode = b.cone(1.05, 0.05, 4.6,
                                  PhysMat.glow(laserHex, alpha: 0.10),
                                  at: pv(0.85, 0.25 + sy * 0.4, 0),
                                  rot: pv(0, 0, Double.pi / 2))
            coneNode.renderingOrder = 5
        }
        // 光屏 + 干涉条纹纹理（间距随参数实时重算）
        let screenX = 3.25
        let spacingPx = physClamp(dxMm * 26, 10, 130)
        let fringeMat = SCNMaterial()
        fringeMat.lightingModel = .constant
        fringeMat.diffuse.contents = PhysTextures.fringes(
            spacingPx: CGFloat(spacingPx), hex: laserHex)
        fringeMat.emission.contents = PhysTextures.fringes(
            spacingPx: CGFloat(spacingPx), hex: laserHex)
        fringeMat.emission.intensity = 0.9
        b.plane(2.5, 2.9, fringeMat, at: pv(screenX, 0.25, 0),
                rot: pv(0, -Double.pi / 2, 0))
        b.box(0.12, 3.1, 2.7, PhysMat.darkMetal, at: pv(screenX + 0.1, 0.25, 0),
              chamfer: 0.03)
        b.lab("光屏 L=\(physFmt(L, 1))m", at: pv(screenX, 2.05, 0),
              hex: 0xA5D8FF, scale: 0.95)
        b.lab("Δx=Lλ/d=\(physFmt(dxMm))mm", at: pv(0.9, 2.45, 0),
              hex: 0xFFD43B, scale: 1.05)
        // 光程差标注线（到屏上一点 P）
        let pPoint = pv(screenX - 0.05, 0.95, 0)
        b.dashed(from: pv(-1.45, 0.25 + slitGap / 2, 0), to: pPoint,
                 PhysMat.glow(0xFFD43B, alpha: 0.9))
        b.dashed(from: pv(-1.45, 0.25 - slitGap / 2, 0), to: pPoint,
                 PhysMat.glow(0x51CF66, alpha: 0.9))
        b.sphere(0.08, PhysMat.glow(0xFFFFFF), at: pPoint)
        b.lab("P：光程差 δ=r₂−r₁", at: pv(1.15, 1.45, 0.7),
              hex: 0xFFD43B, scale: 0.9)
        b.lab("δ=kλ 亮纹 · δ=(k+½)λ 暗纹", at: pv(0.9, -1.95, 0.7),
              hex: 0xA5D8FF, scale: 0.92)
        if b.micro {
            // 光子逐个到达：屏上落点按干涉概率分布累积
            var seed: UInt64 = 2024
            func rnd() -> Double {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return Double((seed >> 33) % 10000) / 10000
            }
            var photonDots: [SCNNode] = []
            for _ in 0..<130 {
                // 拒绝采样：落点密度 ∝ cos²(πy/Δx)
                var y = 0.0
                while true {
                    y = (rnd() - 0.5) * 2.3
                    let prob = pow(cos(Double.pi * y
                                       / max(dxMm * 0.42, 0.12)), 2)
                    if rnd() < prob { break }
                }
                let z = (rnd() - 0.5) * 2.1
                let dot = b.sphere(0.045, PhysMat.glow(0xFFFFFF),
                                   at: pv(screenX - 0.06, 0.25 + y, z))
                dot.isHidden = true
                photonDots.append(dot)
            }
            b.flow(path: [pv(-3.0, 0.25, 0.5), pv(-1.45, 0.25, 0.5),
                          pv(screenX - 0.1, 0.6, 0.5)],
                   count: 10, speed: 1.8, hex: laserHex, r: 0.055)
            b.lab("微观：单个光子落点随机，大量光子形成干涉图样",
                  at: pv(0.4, -2.4, 0.9), hex: 0xE599F7, scale: 0.92)
            b.tick { t, _ in
                let shown = Int(t * 16) % 170
                for (i, dot) in photonDots.enumerated() {
                    dot.isHidden = i >= shown
                }
            }
        }
    }

    // MARK: 气体分子热运动（分子碰撞模拟 + p-V 图像双视角）

    static func gas(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("thermometer", at: pv(-4.0, -1.84, -1.8), scale: 0.55, rotY: 0.3)
        b.hdModel("barometer", at: pv(4.0, -1.84, -1.8), scale: 0.58, rotY: -0.3)
        b.hdModel("graduated_cylinder", at: pv(4.05, -1.84, 1.55), scale: 0.5, rotY: 0)
        let temp = b.p("temp", 300), vol = b.p("vol", 2), nMol = b.p("n", 0.05)
        let boxW = 2.6 + vol * 0.75
        let boxH = 3.1, boxD = 2.6
        let center = pv(-0.9, 0.15, 0)
        // 玻璃容器 + 活塞
        b.box(boxW, boxH, boxD, PhysMat.glass(0xBFE6F5, alpha: 0.10),
              at: center, chamfer: 0.04)
        let edgeMat = PhysMat.steel
        for (ex, ey) in [(-boxW / 2, -boxH / 2), (boxW / 2, -boxH / 2),
                         (-boxW / 2, boxH / 2), (boxW / 2, boxH / 2)] {
            b.rod(from: pv(Double(center.x) + ex, Double(center.y) + ey,
                           -boxD / 2),
                  to: pv(Double(center.x) + ex, Double(center.y) + ey,
                         boxD / 2), r: 0.035, edgeMat)
        }
        let pistonX = Double(center.x) + boxW / 2 - 0.18
        b.box(0.3, boxH - 0.15, boxD - 0.15, PhysMat.brushed(0xFFA94D),
              at: pv(pistonX, Double(center.y), 0), chamfer: 0.04)
        b.rod(from: pv(pistonX + 0.15, Double(center.y), 0),
              to: pv(pistonX + 1.25, Double(center.y), 0),
              r: 0.07, PhysMat.steel)
        b.cyl(0.3, 0.18, PhysMat.darkMetal,
              at: pv(pistonX + 1.35, Double(center.y), 0),
              rot: pv(0, 0, Double.pi / 2))
        b.lab("活塞（V=\(physFmt(vol, 1))L）",
              at: pv(pistonX + 0.6, Double(center.y) + boxH / 2 + 0.45, 0),
              hex: 0xFFA94D, scale: 0.92)
        // 温度计 + 压强表
        b.cyl(0.09, 1.7, PhysMat.glass(), at: pv(-3.85, 0.35, 0.9))
        let mercuryH = physClamp((temp - 200) / 400, 0.08, 1) * 1.45
        b.cyl(0.055, mercuryH, PhysMat.glow(0xFF6B6B),
              at: pv(-3.85, -0.42 + mercuryH / 2, 0.9))
        b.sphere(0.17, PhysMat.glow(0xFF6B6B), at: pv(-3.85, -0.55, 0.9))
        b.lab("T=\(physFmt(temp, 0))K", at: pv(-3.85, 1.55, 0.9),
              hex: 0xFF6B6B, scale: 0.95)
        let pressure = nMol * 8.314 * temp / vol
        let needle = b.gauge(at: pv(3.55, 1.35, 0.7), radius: 0.52,
                             unit: "kPa", label: "压强表")
        needle.eulerAngles.z = Float(
            Double.pi * 0.75
            - physClamp(pressure / 250, 0, 1) * Double.pi * 1.5)
        // 分子模拟（弹性碰撞器壁，速率 ∝ √T，颜色表速率）
        let count = Int(physClamp(nMol * 1100, 26, 85))
        let speedBase = 0.55 + sqrt(temp / 300) * 1.15
        var seed: UInt64 = 777
        func rnd() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double((seed >> 33) % 10000) / 10000
        }
        var positions: [SCNVector3] = []
        var velocities: [SCNVector3] = []
        var molecules: [SCNNode] = []
        let halfW = boxW / 2 - 0.45, halfH = boxH / 2 - 0.18
        let halfD = boxD / 2 - 0.18
        for _ in 0..<count {
            let pos = pv(Double(center.x) + (rnd() * 2 - 1) * halfW,
                         Double(center.y) + (rnd() * 2 - 1) * halfH,
                         (rnd() * 2 - 1) * halfD)
            let theta = rnd() * 2 * Double.pi
            let phi = acos(2 * rnd() - 1)
            let spd = speedBase * (0.55 + rnd() * 0.95)
            velocities.append(pv(spd * sin(phi) * cos(theta),
                                 spd * cos(phi),
                                 spd * sin(phi) * sin(theta)))
            positions.append(pos)
            let hex: UInt32 = spd > speedBase * 1.25 ? 0xFF6B6B
                : (spd > speedBase * 0.85 ? 0xFFD43B : 0x4DABF7)
            molecules.append(b.sphere(0.085, PhysMat.glow(hex), at: pos))
        }
        b.lab("红=快 · 蓝=慢（速率分布）", at: pv(-0.9, 2.25, 0),
              hex: 0xFFD43B, scale: 0.92)
        b.lab("压强源于分子碰撞器壁", at: pv(-0.9, -1.95, 0.9),
              hex: 0xA5D8FF, scale: 0.92)
        if b.micro {
            // p-V 等温线图像 + 工作点
            let curve = (0...40).map { i -> (Double, Double) in
                let vv = 0.7 + Double(i) / 40 * 4.8
                return (vv, nMol * 8.314 * temp / vv)
            }
            let gr = b.graph(at: pv(2.95, -0.75, -1.6), width: 2.8,
                             height: 1.9, xRange: (0.7, 5.5),
                             yRange: (0, nMol * 8.314 * temp / 0.7 * 1.05),
                             title: "p-V 等温线（玻意耳定律）",
                             xLabel: "V/L", yLabel: "p/kPa",
                             curve: curve, hex: 0x51CF66)
            gr.dot.position = gr.map(vol, pressure)
        }
        b.tick { _, dt in
            let h = min(dt, 0.04)
            guard h > 0 else { return }
            for i in 0..<count {
                var pos = positions[i]
                var vel = velocities[i]
                pos = pvAdd(pos, pvScale(vel, Float(h)))
                if abs(Double(pos.x - center.x)) > halfW {
                    vel.x = -vel.x
                    pos.x = center.x + Float(physClamp(
                        Double(pos.x - center.x), -halfW, halfW))
                }
                if abs(Double(pos.y - center.y)) > halfH {
                    vel.y = -vel.y
                    pos.y = center.y + Float(physClamp(
                        Double(pos.y - center.y), -halfH, halfH))
                }
                if abs(Double(pos.z)) > halfD {
                    vel.z = -vel.z
                    pos.z = Float(physClamp(Double(pos.z), -halfD, halfD))
                }
                positions[i] = pos
                velocities[i] = vel
                molecules[i].position = pos
            }
        }
    }

    // MARK: 光电效应

    static func photoelectric(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("led_component", at: pv(3.95, -1.84, 1.65), scale: 0.6, rotY: -0.35)
        let freq = b.p("freq", 8), intensity = b.p("intensity", 1)
        let work = b.p("work", 2.3)
        let ePhoton = 0.4136 * freq
        let ek = ePhoton - work
        let emits = ek > 0
        let lightHex: UInt32 = freq < 5 ? 0xFF6B6B
            : (freq < 7.5 ? 0xFFD43B : 0x9775FA)
        if b.micro {
            photoelectricMicro(b, freq: freq, work: work,
                               lightHex: lightHex, emits: emits)
            return
        }
        // 线A光电管器材（后排左侧）
        b.hdModel("photoelectric_tube", at: pv(-3.3, -1.84, -2.0),
                  scale: 0.6, rotY: 0.3)
        // 真空管 + 阴极板 + 阳极
        b.cyl(1.25, 4.6, PhysMat.glass(0xBFE6F5, alpha: 0.13),
              at: pv(-0.7, 0.35, 0), rot: pv(0, 0, Double.pi / 2))
        b.box(0.16, 1.9, 1.5, PhysMat.brushed(0xD9A441),
              at: pv(-2.15, 0.35, 0), chamfer: 0.03)
        b.lab("阴极 K（逸出功 \(physFmt(work, 1))eV）",
              at: pv(-2.15, 1.85, 0), hex: 0xFFD43B, scale: 0.92)
        b.rod(from: pv(0.85, 0.35, 0), to: pv(0.85, 0.35, 0),
              r: 0.05, PhysMat.steel)
        b.torus(0.55, 0.06, PhysMat.steel, at: pv(0.85, 0.35, 0),
                rot: pv(0, Double.pi / 2, 0))
        b.lab("阳极 A", at: pv(0.85, 1.45, 0), hex: 0xA5D8FF, scale: 0.9)
        b.stand(x: -0.7, z: -1.1, height: 1.1, clampTo: pv(-0.7, -0.75, -0.4))
        // 入射光束（光子流，颜色随频率）
        let beamFrom = pv(-4.15, 1.95, 0.7)
        let beamTo = pv(-2.2, 0.55, 0.25)
        let beam = b.cone(0.55, 0.12, 2.35,
                          PhysMat.glow(lightHex, alpha: 0.16),
                          at: pvScale(pvAdd(beamFrom, beamTo), 0.5))
        physOrientY(beam, pvSub(beamFrom, beamTo))
        beam.renderingOrder = 5
        b.box(0.85, 0.6, 0.6, PhysMat.darkMetal, at: pv(-4.35, 2.1, 0.8),
              chamfer: 0.07)
        b.lab("入射光 ν=\(physFmt(freq, 1))×10¹⁴Hz",
              at: pv(-3.9, 2.75, 0.8), hex: lightHex, scale: 0.95)
        b.flow(path: [beamFrom, beamTo],
               count: Int(physClamp(intensity * 14, 5, 40)),
               speed: 1.7, hex: lightHex, r: 0.06)
        // 光电子（逸出后飞向阳极；低于截止频率则无）
        var electrons: [SCNNode] = []
        if emits {
            for _ in 0..<22 {
                electrons.append(b.sphere(0.065, PhysMat.glow(0x4DABF7),
                                          at: pv(-2.0, 0.35, 0)))
            }
            b.lab("光电子 Ek,max=\(physFmt(ek))eV",
                  at: pv(-0.65, -0.85, 0.8), hex: 0x4DABF7, scale: 0.95)
        } else {
            b.lab("ν<ν₀：无光电子（光再强也没用）",
                  at: pv(-0.65, -0.85, 0.8), hex: 0xFF6B6B, scale: 1.0)
        }
        // 外电路：电源 + 电流表
        b.tube([pv(-2.15, -0.6, 0.5), pv(-2.15, -1.45, 0.7),
                pv(2.6, -1.45, 0.7), pv(2.6, -0.5, 0.7),
                pv(0.85, 0.1, 0.4)], r: 0.038, PhysMat.copper,
               joints: false)
        let needle = b.gauge(at: pv(2.6, 0.35, 0.7), radius: 0.5,
                             unit: "μA", label: "光电流")
        needle.eulerAngles.z = Float(emits
            ? Double.pi * 0.75
                - physClamp(intensity * 0.32, 0, 1) * Double.pi * 1.5
            : Double.pi * 0.75)
        // Ek-ν 图像（斜率=h，截距=-W₀）
        let curve = (0...30).map { i -> (Double, Double) in
            let nu = 3 + Double(i) / 30 * 12
            return (nu, 0.4136 * nu - work)
        }
        let gr = b.graph(at: pv(3.15, 1.65, -1.7), width: 2.7, height: 1.85,
                         xRange: (3, 15), yRange: (-2.2, 4.2),
                         title: "Ek-ν 图像（斜率=h）", xLabel: "ν",
                         yLabel: "Ek/eV", curve: curve, hex: 0x9775FA)
        gr.dot.position = gr.map(freq, ek)
        b.lab("ν₀=\(physFmt(work / 0.4136))×10¹⁴Hz",
              at: pv(3.15, 0.35, -1.7), hex: 0x9775FA, scale: 0.9)
        var seed: UInt64 = 31
        func rnd() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double((seed >> 33) % 10000) / 10000
        }
        let seeds = electrons.map { _ in (rnd(), rnd(), rnd()) }
        b.tick { t, _ in
            for (i, electron) in electrons.enumerated() {
                let (r1, r2, r3) = seeds[i]
                let phase = (t * (0.5 + ek * 0.22) + r1)
                    .truncatingRemainder(dividingBy: 1)
                electron.position = pv(
                    -2.0 + phase * 2.85,
                    0.35 + (r2 - 0.5) * 1.25 * (1 - phase * 0.55),
                    (r3 - 0.5) * 1.05 * (1 - phase * 0.55))
                electron.isHidden = phase > 0.97
            }
        }
    }

    static func photoelectricMicro(_ b: PhysBuilder, freq: Double,
                                   work: Double, lightHex: UInt32,
                                   emits: Bool) {
        // 金属晶格放大 + 光子波包撞击电子
        b.box(3.6, 3.0, 0.5, PhysMat.pbr(0x8A6D3B, roughness: 0.45,
                                         metalness: 0.85),
              at: pv(1.9, 0.15, -0.55), chamfer: 0.05)
        b.lattice(center: pv(1.9, 0.15, 0), size: pv(3.1, 2.5, 0.1),
                  spacing: 0.52, hex: 0xFFD43B, amp: 0.025, r: 0.13)
        b.lab("金属晶格（正离子实）", at: pv(1.9, 2.15, 0),
              hex: 0xFFD43B, scale: 0.95)
        // 自由电子云
        var cloud: [SCNNode] = []
        var seed: UInt64 = 55
        func rnd() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double((seed >> 33) % 10000) / 10000
        }
        for _ in 0..<26 {
            cloud.append(b.sphere(
                0.075, PhysMat.glow(0x4DABF7),
                at: pv(0.5 + rnd() * 2.9, -1.1 + rnd() * 2.5, 0.35)))
        }
        // 光子波包（正弦载波小球串）
        var packet: [SCNNode] = []
        for _ in 0..<12 {
            packet.append(b.sphere(0.09, PhysMat.glow(lightHex),
                                   at: pv(-3.5, 0.6, 0.35)))
        }
        let labPhoton = b.lab("光子 hν=\(physFmt(0.4136 * freq))eV",
                              at: pv(-2.6, 1.65, 0.35), hex: lightHex,
                              scale: 0.95)
        let ejected = b.sphere(0.11, PhysMat.glow(0x4DABF7),
                               at: pv(0.35, 0.6, 0.35))
        let labEject = b.lab(emits ? "电子逸出！Ek=hν−W₀"
                                   : "能量不足，电子无法逸出",
                             at: pv(-1.5, -1.55, 0.6),
                             hex: emits ? 0x51CF66 : 0xFF6B6B, scale: 1.0)
        _ = labEject
        b.arrow(from: pv(-3.9, -0.5, 0.35), dir: pv(1, 0.35, 0),
                length: 1.6, hex: lightHex, label: "入射光")
        b.tick { t, _ in
            let phase = t.truncatingRemainder(dividingBy: 3.2)
            for (i, dot) in packet.enumerated() {
                let x = -3.9 + phase * 1.55 - Double(i) * 0.16
                dot.position = pv(x, 0.6 + 0.22 * sin(
                    Double(i) * 1.1 - t * 14), 0.35)
                dot.isHidden = x > 0.32
            }
            labPhoton.position.x = Float(-3.4 + phase * 1.55)
            if emits && phase > 2.45 {
                let f = (phase - 2.45) / 0.75
                ejected.position = pv(0.35 - f * 2.6, 0.6 + f * 1.15, 0.35)
                ejected.isHidden = false
            } else {
                ejected.position = pv(0.35, 0.6, 0.35)
                ejected.isHidden = !emits
            }
            for (i, dot) in cloud.enumerated() {
                dot.position.y += Float(0.0016 * sin(t * 6 + Double(i)))
            }
        }
    }
}
