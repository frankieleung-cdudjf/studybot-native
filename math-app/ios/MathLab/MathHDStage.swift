import SceneKit
import SwiftUI
import UIKit

// MARK: - 线A 高清资产上台（集成接线）
// 81 件逐件建模 OBJ + 100 套 PBR 四图 + 9 环境随包入 MathXAssets，
// 经 MathHD.modelNode 真正加载进 SceneKit 舞台（不是只拷入凑包体）：
//  · 模型/专题详情页下方「高清模型」面板按 id 映射加载对应 HD 件；
//  · 模型页「高清展厅」可逐件打开全部 81 件；
//  · 按场景只加载当前模型与其材质，离屏释放缓存。
// 降档明说：均衡档 60fps 封顶 + MSAA 2x + 阴影 1024；高清档
// MSAA 4x + 阴影 2048，仍 60fps 封顶防发热；贴图按需加载、
// 系统按显示尺寸降采样解码（资产文件不缩水）。

/// 展厅显示名：模型与环境一律中文名，不把英文资产名给用户看
enum MathHDDisplayName {
    static func model(_ name: String) -> String {
        models[name] ?? "立体模型"
    }
    static func environment(_ name: String) -> String {
        environments[name] ?? "环境"
    }
    private static let models: [String: String] = [
        "abacus": "算盘", "calculator": "计算器",
        "catenoid": "悬链面", "chalk_and_board": "黑板与粉笔",
        "circumscribed_sphere_tetrahedron": "四面体外接球", "coin_stack": "硬币叠",
        "compass_instrument": "圆规", "cone": "圆锥",
        "cone_frustum": "圆台", "cone_net": "圆锥展开图",
        "conic_section_ellipse": "圆锥截面 · 椭圆", "conic_section_hyperbola": "圆锥截面 · 双曲线",
        "conic_section_parabola": "圆锥截面 · 抛物线", "coordinate_axes_3d": "空间坐标轴",
        "coordinate_stage": "坐标舞台", "cube": "正方体",
        "cube_inscribed_sphere": "正方体内切球", "cube_net": "正方体展开图",
        "cube_section_hexagon": "正方体六边形截面", "cuboctahedron": "立方八面体",
        "cuboid": "长方体", "cuboid_circumscribed_sphere": "长方体外接球",
        "cylinder": "圆柱", "cylinder_net": "圆柱展开图",
        "cylinder_oblique_section": "圆柱斜截面", "dice_pair": "骰子",
        "dihedral_angle_rig": "二面角演示架", "dodecahedron": "正十二面体",
        "double_cone": "双圆锥", "ellipse_string_rig": "椭圆细绳画法架",
        "ellipsoid": "椭球", "exhibition_hall": "数学展厅",
        "exponential_surface": "指数曲面", "function_plotter_stage": "函数绘图台",
        "galton_board": "高尔顿板", "gaussian_surface": "正态分布曲面",
        "geoboard_rig": "钉板", "helix_curve": "螺旋线",
        "hemisphere": "半球", "hexagonal_prism": "六棱柱",
        "hyperbola_zipper_rig": "双曲线拉链画法架", "hyperboloid": "双曲面",
        "icosahedron": "正二十面体", "inscribed_sphere_tetrahedron": "四面体内切球",
        "line_plane_angle_rig": "线面角演示架", "material_sample_wall": "材质样品墙",
        "mobius_strip": "莫比乌斯带", "monkey_saddle": "猴鞍面",
        "oblique_prism": "斜棱柱", "octahedron": "正八面体",
        "opposite_edges_tetrahedron": "对棱四面体", "parabola_focus_rig": "抛物线焦点演示架",
        "paraboloid": "抛物面", "pentagonal_prism": "五棱柱",
        "prism_circumscribed_sphere": "棱柱外接球", "protractor_instrument": "量角器",
        "pyramid_circumscribed_sphere": "棱锥外接球", "pyramid_net": "棱锥展开图",
        "regular_tetrahedron": "正四面体", "right_angle_tetrahedron": "墙角四面体",
        "ripple_surface": "波纹曲面", "ruler_instrument": "直尺",
        "saddle_surface": "鞍面", "set_square_pair": "三角板",
        "sin_surface": "正弦曲面", "skew_lines_rig": "异面直线演示架",
        "sphere": "球", "sphere_section": "球的截面",
        "sphere_tangent_plane": "球的切平面", "spinner_wheel": "转盘",
        "square_frustum": "四棱台", "square_pyramid": "四棱锥",
        "tangram_set": "七巧板", "three_perpendiculars_rig": "三垂线演示架",
        "torus": "圆环面", "triangular_bipyramid": "三角双锥",
        "triangular_frustum": "三棱台", "triangular_prism": "三棱柱",
        "triangular_pyramid": "三棱锥", "unit_circle": "单位圆",
        "vector_arrows_set": "向量箭头组",
    ]
    private static let environments: [String: String] = [
        "env_aurora": "极光夜", "env_chalk_classroom": "黑板教室",
        "env_dark_theatre": "暗剧场", "env_daylight_studio": "日光工作室",
        "env_hall_blue": "蓝展厅", "env_library_warm": "暖色书房",
        "env_sunset_hall": "落日展厅", "stage_backdrop": "舞台背景",
        "starfield_math": "星空星座",
    ]
}

enum MathHDMapping {
    /// 专题/目录 id → HD 模型名（逐型映射，计数见集成报告）
    static let byTopicID: [String: String] = [
        // 目录经典 22
        "quadratic": "paraboloid", "sine": "sin_surface",
        "exponential": "exponential_surface",
        "logarithm": "function_plotter_stage", "power": "saddle_surface",
        "absolute": "monkey_saddle", "derivative": "ripple_surface",
        "conic-section": "double_cone", "circle": "sphere_section",
        "ellipse": "conic_section_ellipse",
        "hyperbola": "conic_section_hyperbola",
        "parabola": "conic_section_parabola", "prism": "triangular_prism",
        "pyramid": "square_pyramid", "tetrahedron": "regular_tetrahedron",
        "cylinder-cone": "cone",
        "sphere-circum": "cuboid_circumscribed_sphere",
        "sphere-in": "cube_inscribed_sphere",
        "dihedral": "dihedral_angle_rig", "unit-circle": "unit_circle",
        "vector3d": "vector_arrows_set", "normal-curve": "gaussian_surface",
        // 圆锥 13
        "conic-double-cone": "double_cone", "conic-circle": "sphere_section",
        "conic-ellipse": "ellipse_string_rig",
        "conic-hyperbola": "hyperbola_zipper_rig",
        "conic-parabola": "parabola_focus_rig",
        "conic-line": "conic_section_ellipse",
        "conic-midchord": "conic_section_ellipse",
        "conic-fixed-point": "parabola_focus_rig",
        "conic-fixed-value": "ellipse_string_rig",
        "conic-area": "conic_section_parabola",
        "conic-locus": "ellipse_string_rig",
        "conic-eccentricity": "double_cone",
        "conic-focal": "parabola_focus_rig",
        // 立体 22（几何体 + 三棱锥分型）
        "solid-prism": "triangular_prism", "solid-pyramid": "square_pyramid",
        "solid-frustum": "square_frustum", "solid-cylinder": "cylinder",
        "solid-cone": "cone", "solid-cone-frustum": "cone_frustum",
        "solid-sphere": "sphere", "solid-composite": "cuboid",
        "solid-section": "cube_section_hexagon", "solid-unfold": "cube_net",
        "tet-regular": "regular_tetrahedron",
        "tet-regular-pyramid": "triangular_pyramid",
        "tet-corner": "right_angle_tetrahedron",
        "tet-opposite-equal": "opposite_edges_tetrahedron",
        "tet-opposite-perp": "opposite_edges_tetrahedron",
        "tet-side-perp-base": "right_angle_tetrahedron",
        "tet-right-base": "triangular_pyramid",
        "tet-isosceles": "triangular_pyramid",
        "tet-faces-perp": "right_angle_tetrahedron",
        "tet-equal-side": "regular_tetrahedron",
        "tet-midline": "opposite_edges_tetrahedron",
        "tet-prism-cut": "triangular_prism",
        // 外接/内切 14
        "circ-cuboid": "cuboid_circumscribed_sphere",
        "circ-prism": "prism_circumscribed_sphere",
        "circ-regular-pyramid": "pyramid_circumscribed_sphere",
        "circ-corner": "circumscribed_sphere_tetrahedron",
        "circ-opposite-equal": "circumscribed_sphere_tetrahedron",
        "circ-center-locate": "sphere_tangent_plane",
        "circ-section": "sphere_section",
        "circ-cone-cylinder": "cone",
        "insc-volume": "inscribed_sphere_tetrahedron",
        "insc-regular-tetra": "inscribed_sphere_tetrahedron",
        "insc-regular-pyramid": "square_pyramid",
        "insc-cone": "cone", "insc-cylinder": "cylinder",
        "insc-cuboid": "cube_inscribed_sphere",
        // 建系/关系 15
        "coord-build": "coordinate_stage", "coord-points": "coordinate_axes_3d",
        "coord-normal": "vector_arrows_set",
        "coord-line-plane-angle": "line_plane_angle_rig",
        "coord-dihedral": "dihedral_angle_rig",
        "coord-point-plane-dist": "sphere_tangent_plane",
        "coord-point-line-dist": "skew_lines_rig",
        "coord-skew": "skew_lines_rig",
        "coord-vs-geometry": "coordinate_stage",
        "rel-line-line": "skew_lines_rig",
        "rel-line-plane-parallel": "line_plane_angle_rig",
        "rel-plane-plane-parallel": "coordinate_stage",
        "rel-line-plane-perp": "three_perpendiculars_rig",
        "rel-plane-plane-perp": "dihedral_angle_rig",
        "rel-angle-dist": "dihedral_angle_rig",
        // 三角数列向量概率 15
        "trig-unit-circle": "unit_circle", "trig-identity": "unit_circle",
        "trig-triangle-solve": "protractor_instrument",
        "seq-arithmetic": "abacus", "seq-geometric": "coin_stack",
        "seq-sum-methods": "geoboard_rig", "seq-recurrence": "helix_curve",
        "vec-plane": "vector_arrows_set", "vec-space": "vector_arrows_set",
        "prob-counting": "dice_pair", "prob-classical": "spinner_wheel",
        "prob-distribution": "galton_board", "prob-binomial": "galton_board",
        "prob-normal": "gaussian_surface", "prob-stats": "galton_board",
    ]

    static func asset(forTopicID id: String) -> String? { byTopicID[id] }
    static var mappedTopicCount: Int { byTopicID.count }
}

/// HD 舞台：加载单件 OBJ（只加载当前模型材质），360° 旋转缩放，
/// 环境 IBL 可切换，缩放滑杆联动。
struct MathHDStageView: UIViewRepresentable {
    var assetName: String
    var scale: Double = 1
    var environment: String = "env_hall_blue"
    var highQuality: Bool = false

    final class Coordinator {
        var stage: Math3D.Stage?
        var loadedKey: String = ""
        var modelRoot: SCNNode?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        let stage = Math3D.makeStage(cameraDistance: 10.5)
        context.coordinator.stage = stage
        Math3D.configure(view, stage: stage, interactive: true,
                         fpsCap: 60, highQuality: highQuality)
        // 均衡档降档明说：MSAA 2x（高清档 4x），60fps 封顶
        MathHD.applyQuality(highQuality ? .high : .balanced, to: view)
        if let camera = stage.cameraNode.camera {
            MathHD.applyExposureGuard(to: camera)
        }
        rebuild(context: context)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        view.preferredFramesPerSecond = 60
        rebuild(context: context)
    }

    private func rebuild(context: Context) {
        guard let stage = context.coordinator.stage else { return }
        let key = "\(assetName)|\(environment)"
        if key != context.coordinator.loadedKey {
            context.coordinator.loadedKey = key
            stage.content.childNodes.forEach { $0.removeFromParentNode() }
            MathHD.applyStage(to: stage.scene, environment: environment)
            if let node = MathHD.modelNode(assetName) {
                let (minB, maxB) = node.boundingBox
                let size = SCNVector3(maxB.x - minB.x, maxB.y - minB.y,
                                      maxB.z - minB.z)
                let maxDim = max(size.x, max(size.y, size.z), 0.001)
                let fit = Float(5.2) / maxDim
                node.scale = SCNVector3(fit, fit, fit)
                node.position = SCNVector3(
                    -(minB.x + maxB.x) / 2 * fit,
                    -(minB.y + maxB.y) / 2 * fit,
                    -(minB.z + maxB.z) / 2 * fit)
                let holder = SCNNode()
                holder.addChildNode(node)
                stage.content.addChildNode(holder)
                context.coordinator.modelRoot = holder
            } else {
                let label = LabelKit.label("模型暂时加载不出来",
                                           at: Vec3(0, 0, 0),
                                           hex: Math3D.roseHex)
                stage.content.addChildNode(label)
                context.coordinator.modelRoot = nil
            }
        }
        let s = Float(min(max(scale, 0.5), 1.6))
        context.coordinator.modelRoot?.scale = SCNVector3(s, s, s)
    }

    static func dismantleUIView(_ view: SCNView, coordinator: Coordinator) {
        view.isPlaying = false
        view.scene = nil
        coordinator.stage = nil
        // 按场景释放贴图/材质缓存，不全量常驻
        MathHD.clearCaches()
    }
}

/// 详情页 HD 面板（有映射才显示）：舞台 + 环境切换 + 缩放滑杆
struct MathHDPanel: View {
    var topicID: String
    @State private var scale: Double = 1
    @State private var environment: String = "env_hall_blue"
    @EnvironmentObject private var store: DataStore

    private static let environments: [(String, String)] = [
        ("env_hall_blue", "蓝展厅"), ("env_chalk_classroom", "黑板教室"),
        ("env_daylight_studio", "日光工作室"), ("env_dark_theatre", "暗剧场"),
        ("env_sunset_hall", "落日展厅"), ("env_aurora", "极光夜"),
        ("env_library_warm", "暖色书房"), ("stage_backdrop", "舞台背景"),
        ("starfield_math", "星空星座"),
    ]

    var body: some View {
        if let asset = MathHDMapping.asset(forTopicID: topicID) {
            VStack(alignment: .leading, spacing: 12) {
                Label("立体模型 · \(MathHDDisplayName.model(asset))", systemImage: "cube.transparent.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.violet)
                MathHDStageView(assetName: asset, scale: scale,
                                environment: environment,
                                highQuality: store.highQuality)
                    .frame(height: 320)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.corner,
                                                style: .continuous))
                HStack(spacing: 10) {
                    Text("缩放").font(.subheadline)
                    Slider(value: $scale, in: 0.6...1.4, step: 0.05)
                        .tint(Theme.violet)
                    Text(fmt(scale))
                        .font(.subheadline.monospacedDigit().weight(.semibold))
                        .foregroundStyle(Theme.cyan)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Self.environments, id: \.0) { env in
                            Button(env.1) { environment = env.0 }
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .frame(minHeight: 36)
                                .background(
                                    environment == env.0
                                        ? AnyShapeStyle(Theme.heroGradient)
                                        : AnyShapeStyle(.ultraThinMaterial),
                                    in: Capsule())
                                .foregroundStyle(environment == env.0
                                                 ? Color.white : Color.primary)
                        }
                    }
                }
                Text("拖动可 360° 旋转，双指缩放；画质与流畅度可在「我的」里调整。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .mathCard()
        }
    }
}

/// 高清展厅：全部 81 件逐件可打开（展厅本体为首件）
struct MathHDHallView: View {
    @State private var query = ""

    private var names: [String] {
        let all = ["exhibition_hall"] + MathHD.modelNames.filter {
            $0 != "exhibition_hall"
        }
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        return q.isEmpty ? all : all.filter {
            MathHDDisplayName.model($0).contains(query)
                || $0.contains(q)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CapsuleSearchField(placeholder: "搜模型：球、圆锥、展厅",
                                   text: $query)
                Text("共 \(MathHD.modelNames.count) 件立体模型 · \(MathHD.materialNames.count) 套材质 · \(MathHD.environmentNames.count) 套环境，点开任意一件即可旋转查看。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                LazyVStack(spacing: 12) {
                    ForEach(Array(names.enumerated()), id: \.element) {
                        index, name in
                        NavigationLink {
                            MathHDDetailView(assetName: name)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: "cube.transparent.fill")
                                    .font(.title2.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 56, height: 56)
                                    .background(
                                        Theme.tileGradient(index),
                                        in: RoundedRectangle(
                                            cornerRadius: 16,
                                            style: .continuous))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(MathHDDisplayName.model(name))
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text(name == "exhibition_hall"
                                         ? "数学展厅 · 8 面图版墙"
                                         : "立体模型 · 可旋转缩放")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .mathCard(padding: 14)
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
            }
            .padding(16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("高清展厅")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MathHDDetailView: View {
    var assetName: String
    @State private var scale: Double = 1
    @State private var environment: String = "env_hall_blue"
    @EnvironmentObject private var store: DataStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MathHDStageView(assetName: assetName, scale: scale,
                                environment: environment,
                                highQuality: store.highQuality)
                    .frame(height: 420)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.corner,
                                                style: .continuous))
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        Text("缩放").font(.subheadline)
                        Slider(value: $scale, in: 0.6...1.4, step: 0.05)
                            .tint(Theme.violet)
                        Text(fmt(scale))
                            .font(.subheadline.monospacedDigit()
                                .weight(.semibold))
                            .foregroundStyle(Theme.cyan)
                    }
                    Picker("环境", selection: $environment) {
                        ForEach(MathHD.environmentNames, id: \.self) { env in
                            Text(MathHDDisplayName.environment(env))
                                .tag(env)
                        }
                    }
                    .pickerStyle(.menu)
                    Text("拖动可 360° 旋转，双指缩放；手机发热时可在「我的」里切到省电档。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .mathCard()
            }
            .padding(16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(MathHDDisplayName.model(assetName))
        .navigationBarTitleDisplayMode(.inline)
    }
}
