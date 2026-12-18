import SwiftUI
import SceneKit
import UIKit

// MARK: - 物境 PhysX 步骤 3D 演出（线C）
//
// v1 问题：步骤详情靠标题模糊匹配只命中 52/91，且是文字播放器。
// 线C：phys-steps.json v2 按实验 id 直达 91/91（+DIY 69），每步在
// 真 3D 舞台上逐帧演出——器材自演自动化（机械臂/夹具升降/悬浮工具/
// 台面点火机构，无大手），不看文字也能看懂全过程；时间轴可暂停、
// 拖进度 scrub、单步、重播、调速；参数滑杆与演出联动（scrub 进度
// 不丢、调节步自动扫参）。场景现象由步骤动作门控：组装/接线时现象
// 未启动，释放/点火步才开始运动，测量/读数步放慢并出数据面板。

// MARK: - 数据（phys-steps.json v2，id 直达）

struct PhysStepTimelineEntry {
    var topic: String
    var sceneKind: String
    var steps: [PhysStep]
}

enum PhysStepTimelineStore {
    private struct File: Decodable {
        struct Item: Decodable {
            var experimentId: String
            var experimentTopic: String
            var sceneKind: String?
            var steps: [PhysStep]
        }
        var experiments: [Item]
    }

    static let byId: [String: PhysStepTimelineEntry] = {
        guard let url = Bundle.main.url(forResource: "phys-steps",
                                        withExtension: "json"),
              let raw = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(File.self, from: raw)
        else { return [:] }
        var map: [String: PhysStepTimelineEntry] = [:]
        for item in decoded.experiments where !item.steps.isEmpty {
            map[item.experimentId] = PhysStepTimelineEntry(
                topic: item.experimentTopic,
                sceneKind: item.sceneKind ?? "",
                steps: item.steps)
        }
        return map
    }()

    static func entry(for id: String) -> PhysStepTimelineEntry? {
        byId[id]
    }

    /// 数据缺失兜底：由实验文字步骤合成演出步，保证任何实验都有 3D 演出
    static func synthesized(title: String, apparatus: [String],
                            textSteps: [String]) -> [PhysStep] {
        let actions = ["assemble", "adjust", "release", "measure", "read"]
        let base = textSteps.isEmpty
            ? ["组装器材", "调节参数", "启动现象", "测量记录", "读数分析"]
            : textSteps
        return base.enumerated().map { i, text in
            let action = actions[min(i, actions.count - 1)]
            return PhysStep(
                title: text, action: action, description: text,
                cameraHint: PhysStepAction.cameraHint(action),
                automation: PhysStepAction.automation(action),
                duration: PhysStepAction.duration(action),
                narration: "",
                focus: apparatus.indices.contains(i)
                    ? apparatus[i] : (apparatus.first ?? title))
        }
    }
}

enum PhysStepAction {
    static func name(_ action: String) -> String {
        switch action {
        case "assemble": return "组装就位"
        case "connect": return "接线连接"
        case "adjust": return "调节机构"
        case "clampLift": return "夹具升降"
        case "pour": return "倾倒液体"
        case "weigh": return "称量"
        case "release": return "释放运动"
        case "ignite": return "点火启动"
        case "observe": return "现象观察"
        case "swap": return "换条件对比"
        case "measure": return "测量"
        case "read": return "读数"
        case "graph": return "作图分析"
        default: return "演示"
        }
    }

    static func automationName(_ raw: String) -> String {
        switch raw {
        case "roboticArm": return "机械臂夹具"
        case "hoverTool": return "悬浮工具"
        default: return "器材自演"
        }
    }

    static func automation(_ action: String) -> String {
        switch action {
        case "assemble", "connect", "clampLift", "swap":
            return "roboticArm"
        case "adjust", "measure", "graph", "weigh":
            return "hoverTool"
        default: return "selfActing"
        }
    }

    static func duration(_ action: String) -> Double {
        switch action {
        case "assemble": return 4.2
        case "observe": return 4.6
        case "release": return 4.4
        case "read", "ignite": return 3.6
        default: return 4.0
        }
    }

    static func cameraHint(_ action: String) -> String {
        switch action {
        case "assemble": return "全景缓推：器材自入画就位"
        case "connect": return "特写接线柱：导线自吸附锁紧"
        case "adjust": return "侧面特写：调节机构自转自滑"
        case "clampLift": return "夹具升降特写：器材被稳稳送达"
        case "pour": return "俯角：液体自流，液面变化可见"
        case "weigh": return "俯角特写：天平指针趋稳"
        case "release": return "跟随镜头：运动体轨迹全程"
        case "ignite": return "中景：开关自合，现象开始"
        case "observe": return "定镜观察：现象与轨迹同框"
        case "swap": return "横移镜头：换条件前后对照"
        case "measure": return "推近读数面：刻度与指针放大"
        case "read": return "定格特写：读数与公式同框"
        case "graph": return "拉远至数据面板：描点拟合成图"
        default: return "全景"
        }
    }

    /// 场景现象时钟速率：组装/接线现象未启动，释放/点火全速，
    /// 测量放慢，读数/作图近乎定格（因果门控，不看文字也懂顺序）
    static func sceneRate(_ action: String) -> Double {
        switch action {
        case "assemble", "connect": return 0.05
        case "clampLift", "weigh": return 0.10
        case "adjust": return 0.15
        case "pour": return 0.30
        case "measure": return 0.55
        case "swap": return 0.90
        case "read", "graph": return 0.02
        default: return 1.0   // release / ignite / observe
        }
    }

    static func color(_ action: String) -> UInt32 {
        switch action {
        case "assemble": return 0x4DABF7
        case "connect": return 0xFFD43B
        case "adjust": return 0xFFA94D
        case "clampLift": return 0x63E6BE
        case "pour": return 0x4DABF7
        case "weigh": return 0xE599F7
        case "release": return 0x51CF66
        case "ignite": return 0xFF6B6B
        case "observe": return 0x22D3EE
        case "swap": return 0x9775FA
        case "measure": return 0xFFE066
        case "read": return 0xA5D8FF
        case "graph": return 0x69DB7C
        default: return 0xE8F4FF
        }
    }

    static func cameraGoal(_ action: String) -> PhysCameraGoal {
        switch action {
        case "connect": return .init(yaw: 0.90, pitch: 0.34, distance: 10.0)
        case "adjust": return .init(yaw: -0.60, pitch: 0.48, distance: 9.8)
        case "clampLift": return .init(yaw: 0.55, pitch: 0.50, distance: 10.2)
        case "pour": return .init(yaw: 0.80, pitch: 0.45, distance: 10.2)
        case "weigh": return .init(yaw: -0.70, pitch: 0.42, distance: 10.2)
        case "release": return .init(yaw: 0.35, pitch: 0.38, distance: 11.2)
        case "ignite": return .init(yaw: 0.70, pitch: 0.36, distance: 10.2)
        case "swap": return .init(yaw: -0.90, pitch: 0.40, distance: 10.6)
        case "measure": return .init(yaw: -0.45, pitch: 0.52, distance: 9.8)
        case "read": return .init(yaw: 0.15, pitch: 0.32, distance: 10.0)
        case "graph": return .init(yaw: 0.10, pitch: 0.32, distance: 9.6)
        default: return .init(yaw: 0.52, pitch: 0.40, distance: 11.5)
        }
    }
}

struct PhysCameraGoal {
    var yaw: Double
    var pitch: Double
    var distance: Double
}

struct PhysStepOverlayState {
    var action: String
    var focus: String
    var stepIndex: Int
    var progress: Double
}

// MARK: - 步骤演出播放器

struct PhysStepStageView: View {
    var experimentId: String
    var title: String
    var sceneKind: String
    var apparatus: [String] = []
    var textSteps: [String] = []
    /// 截图路由用：初始进度比例（0...1）
    var initialFraction: Double = 0

    @State private var playhead: Double = 0
    @State private var playing = false
    @State private var speed = 1.0
    @State private var values: [String: Double] = [:]
    @State private var touchedParams: Set<String> = []
    @State private var cameraToken = 0
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }
    @State private var scrubbing = false
    @State private var wasPlayingBeforeScrub = false
    @State private var showParams = true

    private var steps: [PhysStep] {
        if let entry = PhysStepTimelineStore.entry(for: experimentId) {
            return entry.steps
        }
        return PhysStepTimelineStore.synthesized(
            title: title, apparatus: apparatus, textSteps: textSteps)
    }

    private var mappedKind: String {
        PhysSceneMap.mapped(sceneKind, title: title)
    }

    private var total: Double {
        max(steps.reduce(0) { $0 + $1.duration }, 0.1)
    }

    /// 当前步下标与步内进度（playhead 的纯函数，scrub 安全）
    private var cursor: (index: Int, progress: Double, stepStart: Double) {
        var acc = 0.0
        for (i, step) in steps.enumerated() {
            if playhead < acc + step.duration || i == steps.count - 1 {
                let p = step.duration > 0
                    ? min(max((playhead - acc) / step.duration, 0), 1) : 1
                return (i, p, acc)
            }
            acc += step.duration
        }
        return (0, 0, 0)
    }

    private var currentStep: PhysStep { steps[cursor.index] }

    /// 现象时钟：按动作速率积分（组装时冻结、释放时全速、读数定格）
    private var sceneTime: Double {
        var t = 0.0
        var acc = 0.0
        for step in steps {
            let rate = PhysStepAction.sceneRate(step.action)
            if playhead <= acc + step.duration {
                t += max(playhead - acc, 0) * rate
                return t
            }
            t += step.duration * rate
            acc += step.duration
        }
        return t
    }

    private var specs: [PhysParamSpec] {
        PhysSceneCatalog.specs(for: mappedKind)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            stage
            timeline
            controls
            stepChips
            stepText
            paramLinkage
        }
        .physCard()
        .onAppear {
            if values.isEmpty {
                values = PhysSceneCatalog.mergedValues(
                    kind: mappedKind, params: [:])
            }
            if playhead == 0, initialFraction > 0 {
                playhead = total * min(max(initialFraction, 0), 1)
            }
            cameraToken += 1
        }
        .onChange(of: cursor.index) { _ in
            cameraToken += 1
        }
        .task(id: playing) {
            guard playing else { return }
            var last = Date()
            while playing {
                try? await Task.sleep(nanoseconds: 33_000_000)
                if !playing { break }
                let now = Date()
                let dt = now.timeIntervalSince(last)
                last = now
                playhead = min(playhead + dt * speed, total)
                autoSweepAdjustParam()
                if playhead >= total { playing = false }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 6) {
            SectionHeader(
                title: "步骤 3D 演出",
                subtitle: "共 \(steps.count) 步 · 器材自演自动化，无大手",
                color: Color(red: 0.05, green: 0.62, blue: 0.75))
            Spacer(minLength: 0)
            TagPill(text: "第 \(cursor.index + 1)/\(steps.count) 步",
                    color: Theme.accent)
        }
    }

    private var stage: some View {
        ZStack(alignment: .topLeading) {
            PhysSceneCanvas(
                kind: mappedKind,
                values: values.isEmpty
                    ? PhysSceneCatalog.mergedValues(kind: mappedKind,
                                                    params: [:])
                    : values,
                micro: false,
                showVectors: true,
                showLabels: true,
                playing: false,
                speed: 1,
                resetToken: 0,
                cameraToken: 0,
                scrubTime: sceneTime,
                stepOverlay: PhysStepOverlayState(
                    action: currentStep.action,
                    focus: currentStep.focus ?? title,
                    stepIndex: cursor.index,
                    progress: cursor.progress),
                cameraGoal: PhysStepAction.cameraGoal(currentStep.action),
                cameraGoalToken: cameraToken,
                continuousRendering: false)
                .frame(height: isRegular ? 560 : 340)
            VStack(alignment: .leading, spacing: 4) {
                Text(currentStep.title)
                    .font(isRegular ? .headline : .subheadline.bold())
                    .foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text("\(PhysStepAction.name(currentStep.action)) · "
                     + PhysStepAction.automationName(currentStep.automation)
                     + " · 焦点：\(currentStep.focus ?? title)")
                    .font(.caption2).foregroundStyle(.cyan.opacity(0.92))
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(.black.opacity(0.45),
                        in: RoundedRectangle(cornerRadius: 10))
            .padding(10)
            VStack {
                Spacer()
                HStack {
                    Text("拖动 360° 旋转 · 捏合缩放 · 双击复位")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.75))
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(.black.opacity(0.35), in: Capsule())
                    Spacer()
                    Text("\(timeText(playhead)) / \(timeText(total))")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(.black.opacity(0.35), in: Capsule())
                }
            }
            .padding(10)
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.corner,
                                    style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .stroke(Theme.cardStroke, lineWidth: 1))
        .dynamicTypeSize(...DynamicTypeSize.large)
    }

    private var timeline: some View {
        VStack(spacing: 2) {
            Slider(value: Binding(
                get: { playhead },
                set: { playhead = min(max($0, 0), total) }),
                   in: 0...total,
                   onEditingChanged: { editing in
                       scrubbing = editing
                       if editing {
                           wasPlayingBeforeScrub = playing
                           playing = false
                       } else if wasPlayingBeforeScrub
                                    && playhead < total {
                           playing = true
                       }
                   })
                .tint(Theme.accent)
                .accessibilityLabel("演出进度")
            // 步刻度：每步一段，当前步高亮
            HStack(spacing: 3) {
                ForEach(Array(steps.enumerated()), id: \.offset) { i, _ in
                    Capsule()
                        .fill(i == cursor.index
                              ? Theme.accent
                              : Color.secondary.opacity(0.30))
                        .frame(height: 4)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    private var controls: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                controlButton("上一步", icon: "backward.end.fill") {
                    jumpToStep(cursor.index - 1)
                }
                Button {
                    if playhead >= total { playhead = 0 }
                    playing.toggle()
                } label: {
                    Label(playing ? "暂停" : "播放",
                          systemImage: playing ? "pause.fill" : "play.fill")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                controlButton("下一步", icon: "forward.end.fill") {
                    jumpToStep(cursor.index + 1)
                }
            }
            HStack(spacing: 8) {
                controlButton("重播", icon: "arrow.counterclockwise") {
                    playhead = 0
                    playing = true
                }
                Spacer(minLength: 0)
                Text("速度").font(.caption).foregroundStyle(.secondary)
                Picker("速度", selection: $speed) {
                    Text("0.5×").tag(0.5)
                    Text("1×").tag(1.0)
                    Text("2×").tag(2.0)
                }
                .pickerStyle(.segmented)
                .frame(width: isRegular ? 210 : 150, height: 44)
                .accessibilityLabel("播放速度")
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.large)
    }

    private func controlButton(_ text: String, icon: String,
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(text, systemImage: icon)
                .font(.caption.bold())
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .frame(minHeight: 44)
        }
        .buttonStyle(.bordered)
    }

    private var stepChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(Array(steps.enumerated()), id: \.offset) { i, step in
                    Button {
                        jumpToStep(i)
                    } label: {
                        Text("\(i + 1) \(step.title)")
                            .font(.caption.weight(
                                i == cursor.index ? .bold : .regular))
                            .lineLimit(1)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .background(
                                i == cursor.index
                                    ? Theme.accent
                                    : Color.secondary.opacity(0.14),
                                in: Capsule())
                            .foregroundStyle(
                                i == cursor.index ? Color.white : Color.primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private var stepText: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(currentStep.description).font(.subheadline)
            if !currentStep.narration.isEmpty {
                Text(currentStep.narration)
                    .font(.caption).foregroundStyle(.secondary)
            }
            Label(currentStep.cameraHint, systemImage: "video.fill")
                .font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// 参数联动：滑杆实时改参数→场景与读数在同一演出进度上重算；
    /// 调节步自动扫第一个参数（用户动过则不抢）
    private var paramLinkage: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    showParams.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "slider.horizontal.3")
                    Text("参数联动").font(.subheadline.bold())
                    Text("拖滑杆，演出与读数同步变")
                        .font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: showParams
                          ? "chevron.up" : "chevron.down")
                        .font(.caption.bold())
                }
                .frame(minHeight: 44)
                .foregroundStyle(Color.primary)
            }
            .buttonStyle(.plain)
            if showParams {
                readoutGrid
                LazyVGrid(columns: PhysLayout.columns(regular: isRegular,
                                                      minimum: 320),
                          spacing: 12) {
                ForEach(specs) { spec in
                    paramSlider(spec)
                }
                }
                if let formula = PhysSceneCatalog.formulas[mappedKind] {
                    Text(formula)
                        .font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.large)
    }

    private var readoutGrid: some View {
        let items = PhysSceneCatalog.readouts(
            kind: mappedKind, values: values, micro: false)
        return LazyVGrid(
            columns: [GridItem(.adaptive(minimum: isRegular ? 128 : 104,
                                         maximum: isRegular ? 200 : 150),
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

    private func paramSlider(_ spec: PhysParamSpec) -> some View {
        let isAdjustTarget = currentStep.action == "adjust"
            && specs.first?.key == spec.key
            && !touchedParams.contains(spec.key)
        return VStack(spacing: 2) {
            HStack {
                Text(spec.label).font(.caption)
                if isAdjustTarget {
                    TagPill(text: "本步调节中", color: Theme.amber)
                }
                Spacer()
                Text(physFmt(values[spec.key] ?? spec.def, spec.decimals)
                     + " " + spec.unit)
                    .font(.caption.bold().monospacedDigit())
                    .foregroundStyle(Theme.accent)
            }
            Slider(value: Binding(
                get: { values[spec.key] ?? spec.def },
                set: {
                    values[spec.key] = $0
                    touchedParams.insert(spec.key)
                }),
                   in: spec.min...spec.max, step: spec.step)
                .tint(isAdjustTarget ? Theme.amber : Theme.accent)
        }
        .padding(isAdjustTarget ? 8 : 0)
        .background(
            isAdjustTarget ? Theme.amber.opacity(0.10) : Color.clear,
            in: RoundedRectangle(cornerRadius: 10))
    }

    private func jumpToStep(_ index: Int) {
        let clamped = min(max(index, 0), steps.count - 1)
        var acc = 0.0
        for i in 0..<clamped { acc += steps[i].duration }
        playhead = acc + 0.001
        PhysHaptics.tap()
    }

    /// 调节步自动扫参：第一个参数从偏低扫回默认值，读数同步跳动
    private func autoSweepAdjustParam() {
        guard currentStep.action == "adjust",
              let spec = specs.first,
              !touchedParams.contains(spec.key) else { return }
        let start = max(spec.min, spec.def - 0.35 * (spec.max - spec.min))
        let p = min(max((cursor.progress - 0.2) / 0.65, 0), 1)
        let eased = p * p * (3 - 2 * p)
        let target = start + (spec.def - start) * eased
        if abs((values[spec.key] ?? spec.def) - target)
            > max(spec.step, (spec.max - spec.min) / 60) {
            values[spec.key] = target
        }
    }

    private func timeText(_ t: Double) -> String {
        let totalSeconds = Int(t.rounded())
        return String(format: "%d:%02d", totalSeconds / 60,
                      totalSeconds % 60)
    }
}

// MARK: - 自动化 rig（机械臂/夹具/悬浮工具/点火机构，无大手）
//
// 全部变换是步内进度 progress 的纯函数：拖进度前后 scrub 逐帧成立，
// 暂停定格即当前帧。焦点环+聚光锥+焦点器材标签（billboard 正读）
// 让观众不看文字也知道这一步在对什么做什么。

final class PhysStepRig {
    let root: SCNNode
    private let updateClosure: (Double) -> Void

    init(state: PhysStepOverlayState) {
        let b = PhysBuilder(values: [:], micro: false)
        let hex = PhysStepAction.color(state.action)
        // 焦点环 + 聚光锥 + 焦点标签（每步都在，颜色随动作）
        let ring = b.torus(2.25, 0.035, PhysMat.glow(hex, alpha: 0.85),
                           at: pv(0, -1.80, 0.35), rot: pv(Double.pi / 2, 0, 0))
        let coneGeo = SCNCone(topRadius: 0.35, bottomRadius: 2.3,
                              height: 5.0)
        coneGeo.radialSegmentCount = 40
        coneGeo.firstMaterial = PhysMat.glow(hex, alpha: 0.07)
        let cone = SCNNode(geometry: coneGeo)
        cone.position = pv(0, 0.7, 0.35)
        cone.renderingOrder = -5
        b.add(cone)
        b.lab(state.focus, at: pv(0, 2.62, 0.2), hex: hex, scale: 1.02)

        let arm = PhysRobotArm(b)
        let hover = PhysHoverTool(b, hex: hex)
        var actionUpdate: (Double) -> Void = { _ in }
        switch state.action {
        case "assemble":
            actionUpdate = Self.assemble(b, arm: arm, hover: hover)
        case "connect":
            actionUpdate = Self.connect(b, arm: arm, hover: hover)
        case "adjust":
            actionUpdate = Self.adjust(b, arm: arm, hover: hover, hex: hex)
        case "clampLift":
            actionUpdate = Self.clampLift(b, arm: arm, hover: hover)
        case "pour":
            actionUpdate = Self.pour(b, arm: arm, hover: hover)
        case "weigh":
            actionUpdate = Self.weigh(b, arm: arm, hover: hover)
        case "release":
            actionUpdate = Self.release(b, arm: arm, hover: hover, hex: hex)
        case "ignite":
            actionUpdate = Self.ignite(b, arm: arm, hover: hover)
        case "swap":
            actionUpdate = Self.swap(b, arm: arm, hover: hover)
        case "measure":
            actionUpdate = Self.measure(b, arm: arm, hover: hover, hex: hex)
        case "read", "graph":
            actionUpdate = Self.panel(b, arm: arm, hover: hover, hex: hex,
                                      big: state.action == "graph")
        default: // observe
            actionUpdate = Self.observe(b, arm: arm, hover: hover, hex: hex)
        }
        root = b.root
        updateClosure = { p in
            let pulse = 1 + 0.035 * sin(p * Double.pi * 4)
            ring.scale = SCNVector3(Float(pulse), Float(pulse), 1)
            cone.opacity = CGFloat(0.55 + 0.45 * sin(p * Double.pi))
            actionUpdate(p)
        }
        updateClosure(0)
    }

    func update(progress: Double) {
        updateClosure(min(max(progress, 0), 1))
    }

    // MARK: 进度工具（纯函数）

    static func seg(_ p: Double, _ a: Double, _ b: Double) -> Double {
        let t = min(max((p - a) / max(b - a, 1e-6), 0), 1)
        return t * t * (3 - 2 * t)
    }

    static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * t
    }

    static func lerpPos(_ a: SCNVector3, _ b: SCNVector3,
                        _ t: Double, lift: Double = 0) -> SCNVector3 {
        pv(lerp(Double(a.x), Double(b.x), t),
           lerp(Double(a.y), Double(b.y), t) + lift * sin(t * Double.pi),
           lerp(Double(a.z), Double(b.z), t))
    }

    /// 前排小器材模块（组装/换条件/夹具搬运共用）
    static func module(_ b: PhysBuilder, kind: Int,
                       hex: UInt32) -> SCNNode {
        let g = SCNNode()
        _ = b.box(0.72, 0.10, 0.56, PhysMat.darkMetal,
                  at: pv(0, 0.05, 0), chamfer: 0.03, to: g)
        switch kind % 3 {
        case 0: // 仪器盒 + 表盘
            _ = b.box(0.62, 0.52, 0.46,
                      PhysMat.pbr(0x2B4A73, roughness: 0.35, metalness: 0.4),
                      at: pv(0, 0.36, 0), chamfer: 0.05, to: g)
            _ = b.cyl(0.16, 0.04, PhysMat.whitePlastic,
                      at: pv(0, 0.40, 0.25), rot: pv(Double.pi / 2, 0, 0),
                      to: g)
            _ = b.sphere(0.055, PhysMat.glow(hex), at: pv(0.2, 0.68, 0.1),
                         to: g)
        case 1: // 玻璃罐 + 液体
            _ = b.cyl(0.24, 0.62, PhysMat.glass(0xBFE6F5, alpha: 0.22),
                      at: pv(0, 0.41, 0), to: g)
            _ = b.cyl(0.21, 0.34, PhysMat.glow(hex, alpha: 0.75),
                      at: pv(0, 0.27, 0), to: g)
            _ = b.cyl(0.10, 0.16, PhysMat.brass, at: pv(0, 0.80, 0), to: g)
        default: // 支架球
            _ = b.cyl(0.035, 0.62, PhysMat.steel, at: pv(0, 0.41, 0), to: g)
            _ = b.sphere(0.23, PhysMat.brushed(hex), at: pv(0, 0.82, 0),
                         to: g)
        }
        b.add(g)
        return g
    }

    // MARK: 各动作编排

    private static func assemble(_ b: PhysBuilder, arm: PhysRobotArm,
                                 hover: PhysHoverTool)
        -> (Double) -> Void {
        let hexes: [UInt32] = [0x4DABF7, 0xFFD43B, 0x51CF66]
        let starts = [pv(-4.6, 0.9, 2.6), pv(0, 1.7, 3.1), pv(4.6, 0.9, 2.6)]
        let ends = [pv(-2.35, -1.84, 2.05), pv(0, -1.84, 2.25),
                    pv(2.35, -1.84, 2.05)]
        let modules = (0..<3).map { module(b, kind: $0, hex: hexes[$0]) }
        return { p in
            for i in 0..<3 {
                let t = seg(p, 0.06 + Double(i) * 0.16,
                            0.52 + Double(i) * 0.16)
                modules[i].position = lerpPos(starts[i], ends[i], t,
                                              lift: 0.55)
                modules[i].eulerAngles.y = Float((1 - t) * 0.7)
                let squash = 1 - 0.10 * sin(seg(p, 0.52 + Double(i) * 0.16,
                                                0.66 + Double(i) * 0.16)
                                             * Double.pi)
                modules[i].scale = SCNVector3(1, Float(squash), 1)
            }
            // 机械臂护送第三个模块，落位后收回
            let t3 = seg(p, 0.38, 0.84)
            let guide = lerpPos(starts[2], ends[2], t3, lift: 0.55)
            let grip = pvAdd(guide, pv(0, 0.95, 0))
            let retract = seg(p, 0.86, 1.0)
            arm.pose(grip: lerpPos(grip, arm.parkGrip, retract),
                     open: 0.25 + 0.75 * seg(p, 0.80, 0.90))
            hover.park(p)
        }
    }

    private static func connect(_ b: PhysBuilder, arm: PhysRobotArm,
                                hover: PhysHoverTool)
        -> (Double) -> Void {
        // 两接线柱 + 红黑插头飞入 + 导线生长 + 锁紧光环
        let posts = [pv(-2.5, -1.84, 2.0), pv(2.5, -1.84, 2.0)]
        let sources = [pv(-4.4, -1.55, 2.9), pv(4.4, -1.55, 2.9)]
        let hexes: [UInt32] = [0xFF6B6B, 0x343A40]
        var plugs: [SCNNode] = []
        var cables: [SCNNode] = []
        var rings: [SCNMaterial] = []
        for i in 0..<2 {
            _ = b.box(0.55, 0.5, 0.55, PhysMat.darkMetal,
                      at: pvAdd(posts[i], pv(0, 0.25, 0)), chamfer: 0.05)
            _ = b.cyl(0.09, 0.34, PhysMat.brass,
                      at: pvAdd(posts[i], pv(0, 0.66, 0)))
            let ringMat = PhysMat.glowUnique(0x51CF66)
            ringMat.emission.intensity = 0.05
            rings.append(ringMat)
            _ = b.torus(0.24, 0.03, ringMat,
                        at: pvAdd(posts[i], pv(0, 0.86, 0)),
                        rot: pv(Double.pi / 2, 0, 0))
            _ = b.box(0.7, 0.55, 0.6,
                      PhysMat.pbr(0x2B4A73, roughness: 0.4, metalness: 0.35),
                      at: sources[i], chamfer: 0.05)
            let plug = SCNNode()
            _ = b.cyl(0.10, 0.34, PhysMat.pbr(hexes[i], roughness: 0.4),
                      at: pv(0, 0, 0), to: plug)
            _ = b.cyl(0.045, 0.22, PhysMat.brass, at: pv(0, -0.26, 0),
                      to: plug)
            b.add(plug)
            plugs.append(plug)
            cables.append(b.rod(from: sources[i], to: sources[i], r: 0.035,
                                PhysMat.pbr(hexes[i], roughness: 0.55)))
        }
        b.lab("+", at: pvAdd(posts[0], pv(0, 1.35, 0)), hex: 0xFF6B6B)
        b.lab("−", at: pvAdd(posts[1], pv(0, 1.35, 0)), hex: 0xE8F4FF)
        return { p in
            for i in 0..<2 {
                let t = seg(p, 0.08 + Double(i) * 0.30,
                            0.48 + Double(i) * 0.30)
                let from = pvAdd(sources[i], pv(0, 0.75, 0))
                let to = pvAdd(posts[i], pv(0, 1.02, 0))
                plugs[i].position = lerpPos(from, to, t, lift: 0.8)
                plugs[i].eulerAngles.z = Float((1 - t) * 0.5)
                b.setRod(cables[i], from: pvAdd(sources[i], pv(0, 0.3, 0)),
                         to: plugs[i].position, r: 0.035)
                rings[i].emission.intensity = CGFloat(
                    0.05 + 1.5 * seg(p, 0.48 + Double(i) * 0.30,
                                     0.58 + Double(i) * 0.30))
            }
            let guide = plugs[1].position
            let retract = seg(p, 0.88, 1.0)
            arm.pose(grip: lerpPos(pvAdd(guide, pv(0, 0.42, 0)),
                                   arm.parkGrip, retract),
                     open: 0.3 + 0.7 * seg(p, 0.82, 0.92))
            hover.park(p)
        }
    }

    private static func adjust(_ b: PhysBuilder, arm: PhysRobotArm,
                               hover: PhysHoverTool, hex: UInt32)
        -> (Double) -> Void {
        // 悬浮调节盘：刻度点逐个点亮 + 指针扫过 + 机械臂螺丝刀旋动
        let center = pv(0, 0.55, 2.0)
        _ = b.torus(0.78, 0.055, PhysMat.darkMetal, at: center)
        _ = b.cyl(0.16, 0.14, PhysMat.brass, at: center,
                  rot: pv(Double.pi / 2, 0, 0))
        var ticks: [SCNNode] = []
        for i in 0..<13 {
            let a = Double.pi * 0.75 - Double(i) / 12 * Double.pi * 1.5
            ticks.append(b.sphere(
                0.045, PhysMat.glow(hex),
                at: pvAdd(center, pv(0.62 * cos(a), 0.62 * sin(a), 0.06))))
        }
        let needle = SCNNode()
        needle.position = pvAdd(center, pv(0, 0, 0.10))
        _ = b.box(0.05, 0.58, 0.03, PhysMat.glow(0xFF6B6B),
                  at: pv(0, 0.24, 0), to: needle)
        b.add(needle)
        let driver = SCNNode()
        _ = b.cyl(0.07, 0.42, PhysMat.redPlastic, at: pv(0, 0.35, 0),
                  to: driver)
        _ = b.cyl(0.028, 0.5, PhysMat.steel, at: pv(0, -0.1, 0), to: driver)
        b.add(driver)
        return { p in
            let t = seg(p, 0.18, 0.86)
            let angle = lerp(Double.pi * 0.75, -Double.pi * 0.75, t)
            needle.eulerAngles.z = Float(angle - Double.pi / 2)
            for (i, tick) in ticks.enumerated() {
                let lit = Double(i) / 12 <= t
                let s: Float = lit ? 1.5 : 0.7
                tick.scale = SCNVector3(s, s, s)
                tick.opacity = lit ? 1 : 0.35
            }
            driver.position = pvAdd(center, pv(0, 0, 0.55))
            driver.eulerAngles = pv(Double.pi / 2, 0,
                                    t * Double.pi * 4)
            arm.pose(grip: pvAdd(center, pv(0, 0.55, 0.85)), open: 0.15)
            hover.move(to: pvAdd(center, pv(-1.5, 0.9, 0.3)), p: p)
        }
    }

    private static func clampLift(_ b: PhysBuilder, arm: PhysRobotArm,
                                  hover: PhysHoverTool)
        -> (Double) -> Void {
        // 龙门夹具：小车横移 + 吊钩升降搬运模块
        for x in [-2.9, 2.9] {
            _ = b.box(0.16, 3.1, 0.16, PhysMat.darkMetal,
                      at: pv(x, -0.3, 1.55), chamfer: 0.03)
            _ = b.box(0.6, 0.1, 0.6, PhysMat.darkMetal,
                      at: pv(x, -1.79, 1.55), chamfer: 0.03)
        }
        _ = b.box(6.1, 0.18, 0.22, PhysMat.steel, at: pv(0, 1.32, 1.55),
                  chamfer: 0.03)
        let carriage = b.box(0.55, 0.34, 0.4, PhysMat.brass,
                             at: pv(-1.9, 1.12, 1.55), chamfer: 0.04)
        let cable = b.rod(from: pv(-1.9, 1.0, 1.55), to: pv(-1.9, 0.2, 1.55),
                          r: 0.022, PhysMat.steel)
        let hook = SCNNode()
        _ = b.box(0.5, 0.09, 0.4, PhysMat.darkMetal, at: pv(0, 0, 0),
                  to: hook)
        for dx in [-0.3, 0.3] {
            _ = b.box(0.07, 0.42, 0.3, PhysMat.steel,
                      at: pv(dx, -0.24, 0), to: hook)
        }
        b.add(hook)
        let cargo = module(b, kind: 0, hex: 0x63E6BE)
        return { p in
            let lower = seg(p, 0.10, 0.34)
            let lift = seg(p, 0.40, 0.56)
            let travel = seg(p, 0.56, 0.82)
            let drop = seg(p, 0.84, 0.97)
            let x = lerp(-1.9, 1.9, travel)
            let hookY = lerp(0.55, -0.95, lower)
                + lift * 1.45 - drop * 1.45
            carriage.position = pv(x, 1.12, 1.55)
            hook.position = pv(x, hookY, 1.55)
            b.setRod(cable, from: pv(x, 0.98, 1.55),
                     to: pv(x, hookY + 0.05, 1.55), r: 0.022)
            // 货物：被夹住后随钩走，落位后停在右侧
            let cargoY = p < 0.36 ? -1.84
                : hookY - 0.90
            cargo.position = pv(p < 0.36 ? -1.9 : x,
                                max(cargoY, -1.84), 1.55)
            arm.park(p)
            hover.move(to: pv(x, 1.95, 1.9), p: p)
        }
    }

    private static func pour(_ b: PhysBuilder, arm: PhysRobotArm,
                             hover: PhysHoverTool)
        -> (Double) -> Void {
        // 支架倾倒：源容器倾斜、液流、接收液面上升（无手）
        let srcPivot = SCNNode()
        srcPivot.position = pv(-1.5, -0.55, 1.9)
        _ = b.cyl(0.34, 0.85, PhysMat.glass(0xBFE6F5, alpha: 0.22),
                  at: pv(0, 0, 0), to: srcPivot)
        let srcLiquid = b.cyl(0.30, 0.55, PhysMat.glow(0x4DABF7, alpha: 0.8),
                              at: pv(0, -0.1, 0), to: srcPivot)
        b.add(srcPivot)
        _ = b.box(0.12, 1.3, 0.12, PhysMat.darkMetal,
                  at: pv(-1.95, -1.2, 1.9), chamfer: 0.02)
        _ = b.rod(from: pv(-1.95, -0.55, 1.9), to: pv(-1.5, -0.55, 1.9),
                  r: 0.035, PhysMat.steel)
        _ = b.cyl(0.42, 0.95, PhysMat.glass(0xBFE6F5, alpha: 0.22),
                  at: pv(0.7, -1.37, 1.9))
        let dstLiquid = b.cyl(0.38, 1, PhysMat.glow(0x4DABF7, alpha: 0.8),
                              at: pv(0.7, -1.8, 1.9))
        let stream = b.rod(from: pv(0, 0, 0), to: pv(0, 0, 0), r: 0.03,
                           PhysMat.glow(0x74C0FC, alpha: 0.9))
        return { p in
            let tilt = seg(p, 0.22, 0.52) - seg(p, 0.82, 0.98)
            srcPivot.eulerAngles.z = Float(-tilt * 0.98)
            let flow = seg(p, 0.42, 0.55) - seg(p, 0.78, 0.90)
            let poured = seg(p, 0.45, 0.85)
            srcLiquid.scale = SCNVector3(1, Float(1 - poured * 0.75), 1)
            srcLiquid.position.y = Float(-0.1 - poured * 0.2)
            let h = 0.06 + poured * 0.62
            dstLiquid.scale = SCNVector3(1, Float(h), 1)
            dstLiquid.position.y = Float(-1.82 + h / 2)
            let lip = pv(-1.5 + 0.85 * sin(tilt * 0.98),
                         -0.55 + 0.42 * cos(tilt * 0.98), 1.9)
            stream.isHidden = flow <= 0.02
            b.setRod(stream, from: lip, to: pv(0.7, -1.82 + h, 1.9),
                     r: 0.03 * max(flow, 0.01))
            arm.pose(grip: pvAdd(srcPivot.position, pv(-0.55, 0.35, 0.2)),
                     open: 0.2)
            hover.park(p)
        }
    }

    private static func weigh(_ b: PhysBuilder, arm: PhysRobotArm,
                              hover: PhysHoverTool)
        -> (Double) -> Void {
        // 天平：横梁衰减摆动趋稳，砝码逐个落入左盘
        _ = b.box(0.7, 0.1, 0.5, PhysMat.darkMetal, at: pv(0, -1.79, 1.9),
                  chamfer: 0.03)
        _ = b.cyl(0.045, 1.5, PhysMat.brass, at: pv(0, -1.0, 1.9))
        let beam = SCNNode()
        beam.position = pv(0, -0.22, 1.9)
        _ = b.box(2.6, 0.06, 0.08, PhysMat.brass, at: pv(0, 0, 0), to: beam)
        _ = b.box(0.035, 0.55, 0.035, PhysMat.glow(0xFF6B6B),
                  at: pv(0, -0.3, 0.06), to: beam)
        b.add(beam)
        var pans: [SCNNode] = []
        for dx in [-1.25, 1.25] {
            let pan = SCNNode()
            _ = b.rod(from: pv(0, 0, 0), to: pv(-0.22, -0.55, 0),
                      r: 0.014, PhysMat.steel, to: pan)
            _ = b.rod(from: pv(0, 0, 0), to: pv(0.22, -0.55, 0),
                      r: 0.014, PhysMat.steel, to: pan)
            _ = b.cyl(0.34, 0.05, PhysMat.brushed(0xC7D2DE),
                      at: pv(0, -0.58, 0), to: pan)
            pan.position = pv(dx, -0.22, 1.9)
            b.add(pan)
            pans.append(pan)
        }
        let cargo = b.sphere(0.24, PhysMat.brushed(0xE599F7),
                             at: pv(1.25, -0.62, 1.9))
        var weights: [SCNNode] = []
        for i in 0..<3 {
            weights.append(b.cyl(0.13 - Double(i) * 0.025, 0.16,
                                 PhysMat.darkMetal,
                                 at: pv(-1.25, 0.6, 1.9)))
        }
        return { p in
            let settle = seg(p, 0.15, 0.95)
            let swing = 0.16 * (1 - settle)
                * sin(p * Double.pi * 7)
            beam.eulerAngles.z = Float(swing)
            for (i, pan) in pans.enumerated() {
                let dx = i == 0 ? -1.25 : 1.25
                pan.position = pv(dx * cos(swing),
                                  -0.22 + dx * sin(swing), 1.9)
            }
            cargo.position = pv(1.25 * cos(swing),
                                -0.62 + 1.25 * sin(swing), 1.9)
            for (i, w) in weights.enumerated() {
                let t = seg(p, 0.12 + Double(i) * 0.2,
                            0.34 + Double(i) * 0.2)
                let panY = -0.22 - 1.25 * sin(swing) - 0.45
                w.position = pv(-1.25 * cos(swing),
                                lerp(0.7, panY + Double(i) * 0.15, t),
                                1.9)
            }
            arm.park(p)
            hover.move(to: pv(0, 0.65, 2.2), p: p)
        }
    }

    private static func release(_ b: PhysBuilder, arm: PhysRobotArm,
                                hover: PhysHoverTool, hex: UInt32)
        -> (Double) -> Void {
        // 挡门抬起 + 倒计时环收缩 + 轨迹弧逐点点亮
        let gate = b.box(1.5, 1.15, 0.09,
                         PhysMat.glow(0xFFA94D, alpha: 0.55),
                         at: pv(-1.7, -1.25, 1.7), chamfer: 0.03)
        for dx in [-0.85, 0.85] {
            _ = b.box(0.1, 1.7, 0.1, PhysMat.darkMetal,
                      at: pv(-1.7 + dx, -1.0, 1.7), chamfer: 0.02)
        }
        let countdown = b.torus(0.55, 0.045, PhysMat.glow(0xFFD43B),
                                at: pv(-1.7, 0.15, 1.7))
        var dots: [SCNNode] = []
        for i in 0..<22 {
            let t = Double(i) / 21
            dots.append(b.sphere(
                0.055, PhysMat.glow(hex),
                at: pv(-1.7 + t * 4.6,
                       -1.55 + sin(t * Double.pi) * 1.9 - t * t * 0.4,
                       1.7)))
        }
        let flashMat = PhysMat.glowUnique(0x51CF66)
        let flash = b.sphere(0.3, flashMat, at: pv(-1.7, -1.2, 1.7))
        return { p in
            let open = seg(p, 0.34, 0.58)
            gate.position.y = Float(-1.25 + open * 1.25)
            gate.opacity = CGFloat(1 - open * 0.75)
            let shrink = 1 - seg(p, 0.05, 0.42) * 0.72
            countdown.scale = SCNVector3(Float(shrink), Float(shrink), 1)
            countdown.opacity = CGFloat(1 - seg(p, 0.42, 0.55))
            let drawn = seg(p, 0.45, 0.97)
            for (i, dot) in dots.enumerated() {
                let on = Double(i) / 21 <= drawn
                let s: Float = on ? 1 : 0.25
                dot.scale = SCNVector3(s, s, s)
                dot.opacity = on ? 1 : 0.25
            }
            let f = seg(p, 0.42, 0.52) - seg(p, 0.52, 0.72)
            flash.scale = SCNVector3(Float(0.4 + f * 1.6),
                                     Float(0.4 + f * 1.6), 1)
            flash.opacity = CGFloat(max(f, 0))
            arm.pose(grip: pv(-1.7, 0.55 + open * 0.5, 2.15), open: 0.4)
            hover.park(p)
        }
    }

    private static func ignite(_ b: PhysBuilder, arm: PhysRobotArm,
                               hover: PhysHoverTool)
        -> (Double) -> Void {
        // 台面点火机构：开关自合 + 火焰锥生长 + 火花粒子（确定性）
        _ = b.box(0.85, 0.5, 0.6, PhysMat.darkMetal,
                  at: pv(2.3, -1.59, 2.0), chamfer: 0.05)
        let lever = SCNNode()
        lever.position = pv(2.3, -1.32, 2.0)
        _ = b.cyl(0.035, 0.62, PhysMat.steel, at: pv(0, 0.3, 0), to: lever)
        _ = b.sphere(0.09, PhysMat.redPlastic, at: pv(0, 0.62, 0),
                     to: lever)
        b.add(lever)
        let lampMat = PhysMat.glowUnique(0xFFD43B)
        lampMat.emission.intensity = 0.05
        _ = b.sphere(0.13, lampMat, at: pv(2.3, -1.05, 2.0))
        _ = b.cyl(0.30, 0.18, PhysMat.brass, at: pv(-0.6, -1.75, 2.0))
        let flameMat = PhysMat.glowUnique(0xFF922B)
        let flame = b.cone(0.26, 0.02, 0.95, flameMat,
                           at: pv(-0.6, -1.2, 2.0))
        var sparks: [SCNNode] = []
        for _ in 0..<18 {
            sparks.append(b.sphere(0.032, PhysMat.glow(0xFFD43B),
                                   at: pv(-0.6, -1.6, 2.0)))
        }
        return { p in
            let flip = seg(p, 0.28, 0.48)
            lever.eulerAngles.z = Float(lerp(0.62, -0.62, flip))
            lampMat.emission.intensity = CGFloat(0.05 + flip * 1.8)
            let grow = seg(p, 0.48, 0.72)
            let flicker = 1 + 0.10 * sin(p * 46)
            flame.scale = SCNVector3(Float(grow * flicker),
                                     Float(grow * (2 - flicker)), 1)
            flame.opacity = CGFloat(grow)
            flameMat.emission.intensity = CGFloat(0.4 + grow * 1.4)
            for (i, spark) in sparks.enumerated() {
                let seed = Double(i) * 2.39996
                let life = (p * 2.2 + Double(i) / 18)
                    .truncatingRemainder(dividingBy: 1)
                let on = grow > 0.1
                spark.isHidden = !on
                spark.position = pv(
                    -0.6 + cos(seed) * 0.34 * life,
                    -1.62 + life * 1.15 - life * life * 0.35,
                    2.0 + sin(seed) * 0.30 * life)
                let s = Float((1 - life) * grow)
                spark.scale = SCNVector3(s, s, s)
            }
            arm.pose(grip: pv(2.3, -0.55, 2.45), open: 0.25)
            hover.park(p)
        }
    }

    private static func swap(_ b: PhysBuilder, arm: PhysRobotArm,
                             hover: PhysHoverTool)
        -> (Double) -> Void {
        // 换条件：旧模块弧线退出、新模块弧线进入（前后对照）
        let oldModule = module(b, kind: 0, hex: 0x9775FA)
        let newModule = module(b, kind: 2, hex: 0x51CF66)
        b.lab("旧条件", at: pv(-2.2, -0.55, 2.3), hex: 0x9775FA, scale: 0.8)
        b.lab("新条件", at: pv(2.2, -0.55, 2.3), hex: 0x51CF66, scale: 0.8)
        let left = pv(-2.2, -1.84, 2.05), right = pv(2.2, -1.84, 2.05)
        let back = pv(0, -1.84, -2.3)
        return { p in
            let t = seg(p, 0.16, 0.84)
            // 旧：左→后（退场变暗），新：右→左（上台）
            oldModule.position = lerpPos(left, back, t, lift: 0.7)
            oldModule.opacity = CGFloat(1 - t * 0.55)
            newModule.position = lerpPos(right, left, t, lift: 1.0)
            let guide = newModule.position
            let retract = seg(p, 0.86, 1.0)
            arm.pose(grip: lerpPos(pvAdd(guide, pv(0, 1.0, 0)),
                                   arm.parkGrip, retract),
                     open: 0.25 + 0.75 * seg(p, 0.82, 0.92))
            hover.park(p)
        }
    }

    private static func measure(_ b: PhysBuilder, arm: PhysRobotArm,
                                hover: PhysHoverTool, hex: UInt32)
        -> (Double) -> Void {
        // 放大镜横扫 + 扫描面 + 数据柱逐根升起
        let lens = SCNNode()
        _ = b.torus(0.52, 0.05, PhysMat.brass, at: pv(0, 0, 0), to: lens)
        _ = b.cyl(0.48, 0.02, PhysMat.glass(0xBFE6F5, alpha: 0.16),
                  at: pv(0, 0, 0), rot: pv(Double.pi / 2, 0, 0), to: lens)
        _ = b.cyl(0.045, 0.62, PhysMat.wood(), at: pv(0.42, -0.55, 0),
                  rot: pv(0, 0, 0.7), to: lens)
        b.add(lens)
        let scan = b.box(0.03, 1.7, 1.5, PhysMat.glow(hex, alpha: 0.30),
                         at: pv(-2.4, -0.95, 1.2), chamfer: 0)
        var bars: [SCNNode] = []
        let heights = [0.5, 0.85, 0.65, 1.1, 0.95, 1.35]
        for i in 0..<6 {
            bars.append(b.box(0.26, 1, 0.26, PhysMat.glow(hex, alpha: 0.9),
                              at: pv(-3.6 + Double(i) * 0.42, -1.84, -1.7),
                              chamfer: 0.02))
        }
        b.lab("数据", at: pv(-2.55, 0.15, -1.7), hex: hex, scale: 0.85)
        return { p in
            let sweep = seg(p, 0.12, 0.88)
            let x = lerp(-2.4, 2.4, sweep)
            lens.position = pv(x, -0.55 + 0.18 * sin(p * Double.pi * 3),
                               1.85)
            scan.position.x = Float(x)
            scan.opacity = CGFloat(0.35 + 0.65 * sin(p * Double.pi))
            for (i, bar) in bars.enumerated() {
                let t = seg(p, 0.18 + Double(i) * 0.11,
                            0.42 + Double(i) * 0.11)
                let h = max(heights[i] * t, 0.02)
                bar.scale = SCNVector3(1, Float(h), 1)
                bar.position.y = Float(-1.84 + h / 2)
            }
            arm.park(p)
            hover.move(to: pv(x, 0.75, 2.1), p: p)
        }
    }

    private static func panel(_ b: PhysBuilder, arm: PhysRobotArm,
                              hover: PhysHoverTool, hex: UInt32,
                              big: Bool)
        -> (Double) -> Void {
        // 数据面板升起：坐标轴 + 曲线逐点描出 + 斜率线 + 读数点
        let panelNode = SCNNode()
        let w = big ? 3.6 : 3.0, h = big ? 2.2 : 1.85
        _ = b.box(w + 0.24, h + 0.24, 0.08,
                  PhysMat.pbr(0x0D2247, roughness: 0.3, metalness: 0.4),
                  at: pv(0, 0, -0.05), chamfer: 0.05, to: panelNode)
        _ = b.rod(from: pv(-w / 2, -h / 2, 0.03), to: pv(w / 2, -h / 2, 0.03),
                  r: 0.02, PhysMat.glow(0xE8F4FF, alpha: 0.9), to: panelNode)
        _ = b.rod(from: pv(-w / 2, -h / 2, 0.03), to: pv(-w / 2, h / 2, 0.03),
                  r: 0.02, PhysMat.glow(0xE8F4FF, alpha: 0.9), to: panelNode)
        var dots: [SCNNode] = []
        for i in 0..<20 {
            let t = Double(i) / 19
            dots.append(b.sphere(
                0.055, PhysMat.glow(hex),
                at: pv(-w / 2 + t * w,
                       -h / 2 + (0.12 + 0.76 * t * t) * h, 0.06),
                to: panelNode))
        }
        let slope = b.rod(from: pv(-w / 2, -h / 2 + 0.12 * h, 0.06),
                          to: pv(w / 2, -h / 2 + 0.88 * h, 0.06),
                          r: 0.022, PhysMat.glow(0xFFD43B, alpha: 0.95),
                          to: panelNode)
        let readout = b.sphere(0.11, PhysMat.glow(0xFF6B6B),
                               at: pv(w / 2, -h / 2 + 0.88 * h, 0.1),
                               to: panelNode)
        panelNode.position = pv(0, -2.6, -2.35)
        panelNode.eulerAngles.y = -0.10
        b.add(panelNode)
        b.lab(big ? "描点拟合" : "读数定格",
              at: pv(0, 1.95, -2.2), hex: hex, scale: 0.9)
        return { p in
            let rise = seg(p, 0.05, 0.38)
            panelNode.position.y = Float(lerp(-2.6, 0.35, rise))
            let drawn = seg(p, 0.35, 0.88)
            for (i, dot) in dots.enumerated() {
                let on = Double(i) / 19 <= drawn
                let s: Float = on ? 1.25 : 0.3
                dot.scale = SCNVector3(s, s, s)
                dot.opacity = on ? 1 : 0.3
            }
            slope.opacity = CGFloat(seg(p, 0.80, 0.95))
            let pulse = 1 + 0.35 * sin(p * Double.pi * 6)
                * seg(p, 0.85, 1.0)
            readout.scale = SCNVector3(Float(pulse), Float(pulse), 1)
            arm.park(p)
            hover.move(to: pv(2.1, 1.35, -1.4), p: p)
        }
    }

    private static func observe(_ b: PhysBuilder, arm: PhysRobotArm,
                                hover: PhysHoverTool, hex: UInt32)
        -> (Double) -> Void {
        // 取景框四角收拢 + 现象箭头脉冲，机械臂退到一旁
        let signX: [Double] = [-1, 1, -1, 1]
        let signY: [Double] = [1, 1, -1, -1]
        var corners: [SCNNode] = []
        for i in 0..<4 {
            let sx: Double = signX[i]
            let sy: Double = signY[i]
            let corner = SCNNode()
            _ = b.box(0.55, 0.07, 0.07, PhysMat.glow(hex),
                      at: pv(-sx * 0.24, 0, 0), to: corner)
            _ = b.box(0.07, 0.55, 0.07, PhysMat.glow(hex),
                      at: pv(0, -sy * 0.24, 0), to: corner)
            corner.position = pv(sx * 3.4, sy * 1.9, 1.9)
            b.add(corner)
            corners.append(corner)
        }
        var arrows: [SCNNode] = []
        for i in 0..<3 {
            let arrow = b.makeArrow(length: 0.85, hex: hex, r: 0.04)
            arrow.position = pv(-1.6 + Double(i) * 1.6, -1.55, 1.9)
            b.vectors.addChildNode(arrow)
            arrows.append(arrow)
        }
        let update: (Double) -> Void = { (p: Double) in
            let frame: Double = seg(p, 0.08, 0.45)
            let halfW: Double = lerp(3.4, 2.55, frame)
            let halfH: Double = lerp(1.9, 1.45, frame)
            for i in corners.indices {
                let cx: Double = signX[i] * halfW
                let cy: Double = 0.15 + signY[i] * halfH
                corners[i].position = pv(cx, cy, 1.9)
            }
            for i in arrows.indices {
                let phase: Double = p * Double.pi * 5 + Double(i) * 1.1
                let pulse: Double = 0.75 + 0.45 * (0.5 + 0.5 * sin(phase))
                arrows[i].scale = SCNVector3(1, Float(pulse), 1)
                arrows[i].position.y = Float(-1.55 + 0.12 * sin(phase))
            }
            arm.park(p)
            hover.move(to: pv(0, 2.15, 1.2), p: p)
        }
        return update
    }
}

// MARK: - 机械臂（两连杆 IK，夹爪开合）

final class PhysRobotArm {
    private let b: PhysBuilder
    private let shoulder = pv(4.05, -0.72, -1.55)
    private let upper: SCNNode
    private let fore: SCNNode
    private let elbowBall: SCNNode
    private let wrist: SCNNode
    private let fingerL: SCNNode
    private let fingerR: SCNNode
    let parkGrip = pv(3.55, 0.55, -0.7)

    init(_ b: PhysBuilder) {
        self.b = b
        _ = b.cyl(0.42, 0.22, PhysMat.darkMetal, at: pv(4.05, -1.73, -1.55))
        _ = b.cyl(0.20, 0.95, PhysMat.pbr(0x2B4A73, roughness: 0.35,
                                          metalness: 0.5),
                  at: pv(4.05, -1.18, -1.55))
        _ = b.sphere(0.24, PhysMat.brass, at: shoulder)
        upper = b.rod(from: shoulder, to: shoulder, r: 0.11,
                      PhysMat.pbr(0x3E6FB0, roughness: 0.32, metalness: 0.55))
        fore = b.rod(from: shoulder, to: shoulder, r: 0.085,
                     PhysMat.pbr(0x5B8CC0, roughness: 0.32, metalness: 0.55))
        elbowBall = b.sphere(0.17, PhysMat.brass, at: shoulder)
        wrist = b.sphere(0.13, PhysMat.darkMetal, at: parkGrip)
        fingerL = b.box(0.07, 0.42, 0.16, PhysMat.steel, at: parkGrip,
                        chamfer: 0.02)
        fingerR = b.box(0.07, 0.42, 0.16, PhysMat.steel, at: parkGrip,
                        chamfer: 0.02)
        pose(grip: parkGrip, open: 0.6)
    }

    func park(_ p: Double) {
        pose(grip: parkGrip, open: 0.6)
    }

    /// grip=夹爪中心目标，open=0 闭合 1 张开
    func pose(grip: SCNVector3, open: Double) {
        let l1 = 1.85, l2 = 1.75
        var toTarget = pvSub(grip, shoulder)
        var dist = Double(pvLen(toTarget))
        let maxReach = l1 + l2 - 0.05
        if dist > maxReach {
            toTarget = pvScale(toTarget, Float(maxReach / dist))
            dist = maxReach
        }
        if dist < 0.4 {
            toTarget = pvScale(pvNorm(toTarget), 0.4)
            dist = 0.4
        }
        let target = pvAdd(shoulder, toTarget)
        let dir = pvNorm(toTarget)
        // 肘部：余弦定理 + 朝上后方弯折
        let cosA = physClamp((l1 * l1 + dist * dist - l2 * l2)
                             / (2 * l1 * dist), -1, 1)
        let along = l1 * cosA
        let height = l1 * sqrt(max(1 - cosA * cosA, 0))
        var bend = pvCross(dir, pv(0, 0, 1))
        if pvLen(bend) < 0.05 { bend = pv(0, 1, 0) }
        bend = pvNorm(bend)
        if bend.y < 0 { bend = pvScale(bend, -1) }
        let elbow = pvAdd(pvAdd(shoulder, pvScale(dir, Float(along))),
                          pvScale(bend, Float(height)))
        b.setRod(upper, from: shoulder, to: elbow, r: 0.11)
        b.setRod(fore, from: elbow, to: target, r: 0.085)
        elbowBall.position = elbow
        wrist.position = target
        let gap = Float(0.10 + open * 0.20)
        fingerL.position = pvAdd(target, SCNVector3(-gap, -0.24, 0))
        fingerR.position = pvAdd(target, SCNVector3(gap, -0.24, 0))
        fingerL.eulerAngles.z = Float(open * 0.18)
        fingerR.eulerAngles.z = Float(-open * 0.18)
    }
}

// MARK: - 悬浮工具（光环 + 光锥 + 核心）

final class PhysHoverTool {
    private let group = SCNNode()
    private let ring: SCNNode
    private let core: SCNNode
    private let parkPos = pv(-3.9, 1.35, -1.2)

    init(_ b: PhysBuilder, hex: UInt32) {
        ring = b.torus(0.34, 0.045, PhysMat.glow(hex), at: pv(0, 0, 0),
                       rot: pv(Double.pi / 2, 0, 0), to: group)
        core = b.sphere(0.13, PhysMat.glow(0xE8F4FF), at: pv(0, 0, 0),
                        to: group)
        let beamGeo = SCNCone(topRadius: 0.05, bottomRadius: 0.34,
                              height: 0.85)
        beamGeo.radialSegmentCount = 28
        beamGeo.firstMaterial = PhysMat.glow(hex, alpha: 0.20)
        let beam = SCNNode(geometry: beamGeo)
        beam.position = pv(0, -0.5, 0)
        group.addChildNode(beam)
        group.position = parkPos
        b.add(group)
    }

    func park(_ p: Double) {
        move(to: parkPos, p: p)
    }

    func move(to pos: SCNVector3, p: Double) {
        group.position = pvAdd(pos, pv(0, 0.07 * sin(p * Double.pi * 6), 0))
        ring.eulerAngles.y = Float(p * Double.pi * 3)
        let pulse = 1 + 0.18 * sin(p * Double.pi * 8)
        core.scale = SCNVector3(Float(pulse), Float(pulse), Float(pulse))
    }
}
