import SwiftUI

// MARK: - 线B 场景面板（四开关 + 纯模型 + 复位 + 全屏）与函数双视图 2D 同步图
// 四开关：标注 / 坐标系 / 数值 / 网格；纯模型一键全关（再点恢复）。
// 2D 图像与 3D 场景共用同一函数定义，滑杆拖动同步重画。

struct ScenePanel: View {
    var model: MathModel
    var params: ModelParams
    var fpsCap: Int = 60
    var highQuality: Bool = true
    var height: CGFloat = 380
    /// 参数 Dock（紧贴舞台下方）：描述符 + 双向绑定 + 实时读数。
    /// 详情页把舞台+dock 固定在滚动区外，调参时 3D 始终可见；
    /// 全屏模式底部浮层复用同一 dock。
    var descriptors: [ParamDescriptor] = []
    var paramBinding: ((ParamDescriptor) -> Binding<Double>)? = nil
    var onResetParams: (() -> Void)? = nil
    var readoutLines: [String] = []
    var showPlot: Bool = true
    var compactDock: Bool = false
    /// iPad 横屏宽窗：参数 Dock 右侧并排，舞台与调参同屏；
    /// 竖屏/compact Dock 贴舞台下方（原布局）
    var sideDock: Bool = false
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }

    @State private var options = SceneOptions()
    @State private var savedOptions = SceneOptions()
    @State private var isPure = false
    @State private var resetToken = 0
    @State private var showFullscreen = false

    var body: some View {
        Group {
            if sideDock, !descriptors.isEmpty, let paramBinding {
                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        stageView
                        controlsRow
                        hintText
                        plotSection
                    }
                    .frame(maxWidth: .infinity)
                    ParamDock(descriptors: descriptors,
                              bindingFor: paramBinding,
                              onReset: onResetParams,
                              readoutLines: readoutLines,
                              compact: compactDock)
                        .frame(width: 350)
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    stageView
                    controlsRow
                    dockSection
                    hintText
                    plotSection
                }
            }
        }
        .fullScreenCover(isPresented: $showFullscreen) {
            fullscreenView
        }
    }

    private var stageView: some View {
            ZStack(alignment: .topTrailing) {
                MathScene3DView(model: model, params: params, options: options,
                                fpsCap: fpsCap, highQuality: highQuality,
                                resetToken: resetToken)
                    .frame(height: height)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.corner,
                                                style: .continuous))
                VStack(spacing: 8) {
                    toggleChip(icon: "textformat", title: "标注",
                               isOn: binding(\.showLabels))
                    toggleChip(icon: "rotate.3d", title: "坐标",
                               isOn: binding(\.showAxes))
                    toggleChip(icon: "number", title: "数值",
                               isOn: binding(\.showValues))
                    toggleChip(icon: "grid", title: "网格",
                               isOn: binding(\.showGrid))
                }
                .padding(12)
            }
            .overlay(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .stroke(Theme.cardStroke, lineWidth: 1))
    }

    private var controlsRow: some View {
            HStack(spacing: 10) {
                Button {
                    if isPure {
                        options = savedOptions
                        isPure = false
                    } else {
                        savedOptions = options
                        options = SceneOptions(showLabels: false, showAxes: false,
                                               showValues: false, showGrid: false)
                        isPure = true
                    }
                } label: {
                    Label(isPure ? "恢复标注" : "纯模型",
                          systemImage: isPure ? "eye" : "cube")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .background(Capsule().fill(.ultraThinMaterial))
                }
                .buttonStyle(PressableStyle(scale: 0.94))

                Button {
                    resetToken += 1
                } label: {
                    Label("复位视角", systemImage: "arrow.counterclockwise")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .background(Capsule().fill(.ultraThinMaterial))
                }
                .buttonStyle(PressableStyle(scale: 0.94))

                Button {
                    showFullscreen = true
                } label: {
                    Label("全屏", systemImage: "arrow.up.left.and.arrow.down.right")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .background(Capsule().fill(.ultraThinMaterial))
                }
                .buttonStyle(PressableStyle(scale: 0.94))

                Spacer()
            }
    }

    @ViewBuilder
    private var dockSection: some View {
        if !descriptors.isEmpty, let paramBinding {
            ParamDock(descriptors: descriptors,
                      bindingFor: paramBinding,
                      onReset: onResetParams,
                      readoutLines: readoutLines,
                      compact: compactDock)
        }
    }

    private var hintText: some View {
        Text("拖动 360° 旋转 · 双指缩放 · 参数贴舞台实时变形")
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var plotSection: some View {
        if showPlot,
           let plot = MathPlot2D.plotFunction(model: model, params: params) {
            VStack(alignment: .leading, spacing: 6) {
                Label("2D 图像（与 3D 同步）", systemImage: "chart.xyaxis.line")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.violet)
                MathPlot2DView(function: plot)
                    .frame(height: isRegular ? 260 : 190)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.corner,
                                                style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Theme.corner,
                                              style: .continuous)
                        .stroke(Theme.cardStroke, lineWidth: 1))
            }
        }
    }

    private var fullscreenView: some View {
            ZStack(alignment: .topTrailing) {
                MathScene3DView(model: model, params: params, options: options,
                                fpsCap: fpsCap, highQuality: highQuality,
                                resetToken: resetToken)
                    .ignoresSafeArea()
                Button {
                    showFullscreen = false
                } label: {
                    Label("关闭", systemImage: "xmark.circle.fill")
                        .font(.headline)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .background(Capsule().fill(.ultraThinMaterial))
                }
                .padding(16)
                // 全屏参数入口：底部可折叠浮层，调参时模型始终可见
                if !descriptors.isEmpty, let paramBinding {
                    VStack {
                        Spacer()
                        ParamDock(descriptors: descriptors,
                                  bindingFor: paramBinding,
                                  onReset: onResetParams,
                                  readoutLines: readoutLines,
                                  floating: true)
                            .frame(maxWidth: isRegular ? 680 : .infinity)
                            .padding(.horizontal, 12)
                            .padding(.bottom, 12)
                    }
                }
            }
    }

    private func binding(_ keyPath: WritableKeyPath<SceneOptions, Bool>)
        -> Binding<Bool> {
        Binding(get: { options[keyPath: keyPath] },
                set: { options[keyPath: keyPath] = $0
                       if $0 { isPure = false } })
    }

    private func toggleChip(icon: String, title: String,
                            isOn: Binding<Bool>) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                isOn.wrappedValue.toggle()
            }
        } label: {
            Label(title, systemImage: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isOn.wrappedValue ? Color.white : Color.primary)
                .padding(.horizontal, 12)
                .frame(minHeight: 36)
                .background {
                    if isOn.wrappedValue {
                        Capsule().fill(Theme.heroGradient)
                    } else {
                        Capsule().fill(.ultraThinMaterial)
                    }
                }
        }
        .buttonStyle(PressableStyle(scale: 0.92))
    }
}

/// 2D 同步图独立小节（详情页放滚动区，舞台+dock 固定区外）
struct ScenePlotSection: View {
    var model: MathModel
    var params: ModelParams
    @Environment(\.horizontalSizeClass) private var hSizeClass

    var body: some View {
        if let plot = MathPlot2D.plotFunction(model: model, params: params) {
            VStack(alignment: .leading, spacing: 6) {
                Label("2D 图像（与 3D 同步）", systemImage: "chart.xyaxis.line")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.violet)
                MathPlot2DView(function: plot)
                    .frame(height: hSizeClass == .regular ? 300 : 190)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.corner,
                                                style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Theme.corner,
                                              style: .continuous)
                        .stroke(Theme.cardStroke, lineWidth: 1))
            }
        }
    }
}

// MARK: - 2D 同步图像

enum MathPlot2D {
    /// 注册表 plot 优先；目录经典模型按 kind 给同一定义
    static func plotFunction(model: MathModel,
                             params p: ModelParams) -> ((Double) -> Double?)? {
        if let spec = MathScenesB.spec(id: model.id), let plot = spec.plot {
            return plot(p)
        }
        switch model.kind {
        case .quadratic:
            return { x in p.a * x * x + p.b * x + p.c }
        case .sine:
            return { x in p.a * sin(p.b * x + p.c) }
        case .exponential:
            return { x in pow(max(p.a, 0.05), x) }
        case .logarithm:
            let base = abs(p.a - 1) < 0.05 ? 1.05 : max(p.a, 0.05)
            return { x in x <= 0 ? nil : log(x) / log(base) }
        case .power:
            return { x in x <= 0 ? nil : pow(x, p.a) }
        case .absolute:
            return { x in p.a * abs(x - p.b) + p.c }
        case .derivative:
            return { x in x * x * x - 3 * x }
        case .normalCurve:
            return { x in
                let z = (x - p.a) / max(p.b, 0.1)
                return exp(-0.5 * z * z) / max(p.b, 0.1)
            }
        case .unitCircle:
            return { x in sin(x) }
        default:
            return nil
        }
    }
}

struct MathPlot2DView: View {
    var function: (Double) -> Double?

    var body: some View {
        Canvas { context, size in
            let xRange = -4.4...4.4
            let yRange = -3.6...3.6
            func point(_ x: Double, _ y: Double) -> CGPoint {
                CGPoint(
                    x: (x - xRange.lowerBound)
                        / (xRange.upperBound - xRange.lowerBound) * size.width,
                    y: size.height
                        - (y - yRange.lowerBound)
                        / (yRange.upperBound - yRange.lowerBound) * size.height)
            }
            // 网格
            var grid = Path()
            for gx in stride(from: -4.0, through: 4.0, by: 1.0) {
                grid.move(to: point(gx, yRange.lowerBound))
                grid.addLine(to: point(gx, yRange.upperBound))
            }
            for gy in stride(from: -3.0, through: 3.0, by: 1.0) {
                grid.move(to: point(xRange.lowerBound, gy))
                grid.addLine(to: point(xRange.upperBound, gy))
            }
            context.stroke(grid, with: .color(.secondary.opacity(0.18)),
                           lineWidth: 0.7)
            // 坐标轴
            var axes = Path()
            axes.move(to: point(xRange.lowerBound, 0))
            axes.addLine(to: point(xRange.upperBound, 0))
            axes.move(to: point(0, yRange.lowerBound))
            axes.addLine(to: point(0, yRange.upperBound))
            context.stroke(axes, with: .color(.secondary.opacity(0.65)),
                           lineWidth: 1.2)
            // 曲线（断点分段）
            var path = Path()
            var penDown = false
            var previousY: Double? = nil
            for i in 0...320 {
                let x = xRange.lowerBound
                    + (xRange.upperBound - xRange.lowerBound) * Double(i) / 320
                guard let y = function(x), y.isFinite,
                      y >= yRange.lowerBound, y <= yRange.upperBound else {
                    penDown = false
                    previousY = nil
                    continue
                }
                if let prev = previousY, abs(y - prev) > 1.6 {
                    penDown = false
                }
                if penDown {
                    path.addLine(to: point(x, y))
                } else {
                    path.move(to: point(x, y))
                    penDown = true
                }
                previousY = y
            }
            context.stroke(path, with: .color(Theme.cyan),
                           style: StrokeStyle(lineWidth: 2.6, lineCap: .round,
                                              lineJoin: .round))
        }
        .background(Color.primary.opacity(0.04))
    }
}
