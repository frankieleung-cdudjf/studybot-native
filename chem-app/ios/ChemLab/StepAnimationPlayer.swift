import SwiftUI

// MARK: - 步骤动画播放器（模型下方: 页签/拖动/单步/重播/参数/读数）
//
// 标注引线只在模型内留短标(动作名), 步骤解说、现象与方程式对应、
// 参数联动读数、性能档位全部在本卡呈现, 不堆模型内拥挤文字。
// 绑定实验页既有 progress/step/playing/speed 状态, 拖动进度与
// 单步前进后退严格由编排帧决定画面(暂停冻结、重播归零)。

struct StepAnimationPlayerView: View {
    var item: Experiment
    var config: ExperimentSceneConfig
    var equations: [EquationItem]
    @Binding var progress: Double
    @Binding var step: Int
    @Binding var playing: Bool
    @Binding var speed: Double
    var paramValue: Double
    var amount: Double
    var outcome: StepAnimationOutcome = .correct
    var onJumpStep: (Int) -> Void

    private var choreography: StepChoreographyExperiment {
        StepChoreographyStore.choreography(for: item, config: config)
    }
    private var params: StepAnimationParameters {
        StepAnimationParameters.make(config: config,
                                     paramValue: paramValue, amount: amount)
    }
    private var frame: StepAnimationFrame {
        StepAnimationEngine.frame(choreography: choreography,
                                  progress: progress, parameters: params,
                                  outcome: outcome)
    }
    private var currentStep: StepChoreographyStep? {
        choreography.steps.indices.contains(frame.stepIndex)
            ? choreography.steps[frame.stepIndex] : nil
    }
    private var budget: StepAnimationBudget { .current() }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            stepTabs
            if let current = currentStep {
                captionBlock(current)
            }
            scrubber
            transportControls
            readoutRow
            Text(budget.note)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .chemCard()
        .accessibilityElement(children: .contain)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Label("步骤全可视化动画", systemImage: "play.rectangle.on.rectangle")
                .font(.headline).foregroundStyle(Theme.teal)
            Spacer()
            TagChip(text: "\(choreography.steps.count) 步 · "
                    + String(format: "%.0f 秒", choreography.totalDuration))
        }
    }

    /// 步骤页签: 横向滚动芯片, 当前步高亮, 点按跳步(落该步中段)
    private var stepTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(choreography.steps) { s in
                    Button {
                        playing = false
                        step = s.index
                        onJumpStep(s.index)
                    } label: {
                        VStack(spacing: 3) {
                            Text("第\(s.index + 1)步")
                                .font(.caption2.weight(.bold))
                            Text(s.actionName)
                                .font(.caption.weight(.semibold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(s.index == frame.stepIndex
                                         ? Color.white : Color.primary)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 52)
                        .background(
                            s.index == frame.stepIndex
                                ? AnyShapeStyle(Theme.heroGradient)
                                : AnyShapeStyle(Theme.cardMuted),
                            in: RoundedRectangle(cornerRadius: 14,
                                                 style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14,
                                                  style: .continuous)
                            .stroke(s.index == frame.stepIndex
                                    ? Color.clear : Theme.cardStroke,
                                    lineWidth: 1))
                        .contentShape(RoundedRectangle(cornerRadius: 14,
                                                       style: .continuous))
                    }
                    .buttonStyle(PressableStyle(scale: 0.96))
                    .accessibilityLabel("第\(s.index + 1)步 \(s.actionName)：\(s.text)")
                    .accessibilityAddTraits(
                        s.index == frame.stepIndex ? [.isSelected] : [])
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func captionBlock(_ current: StepChoreographyStep) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(current.text)
                .font(.body.weight(.semibold))
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
            Text(frame.caption)
                .font(.subheadline)
                .foregroundStyle(frame.isWrong ? Theme.amber : .secondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                TagChip(text: "动作 · \(current.actionName)")
                TagChip(text: "现象 · \(current.phenomenonName)",
                        tint: Theme.amber)
                TagChip(text: "器材 · \(current.actor)", tint: Color.blue)
            }
            // 自动化替代演出明示(器材自演/悬浮工具/小型机械臂/
            // 悬浮点火/全链自流转), 不冒充真人操作
            TagChip(text: "演出 · \(frame.subAction.automation.label)",
                    tint: Theme.teal)
            if current.equationIndex >= 0,
               equations.indices.contains(current.equationIndex) {
                let eq = equations[current.equationIndex]
                VStack(alignment: .leading, spacing: 3) {
                    Text("本步对应方程式")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.teal)
                    ChemText(text: eq.equation, size: 16, weight: .semibold)
                    if !eq.note.isEmpty {
                        Text(eq.note)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.teal.opacity(0.07),
                            in: RoundedRectangle(cornerRadius: 12,
                                                 style: .continuous))
            }
            // 步内进度细条: 子动作(先点燃再加热等)切换可见
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.cardMuted)
                    Capsule().fill(Theme.heroGradient)
                        .frame(width: geo.size.width
                               * CGFloat(frame.stepProgress))
                }
            }
            .frame(height: 6)
            .accessibilityLabel("本步进度 \(Int(frame.stepProgress * 100))%")
        }
    }

    /// 全程拖动进度: 拖到哪演到哪, 暂停状态下逐帧可查
    private var scrubber: some View {
        VStack(spacing: 4) {
            Slider(value: Binding(
                get: { progress },
                set: { newValue in
                    progress = min(max(newValue, 0), 1)
                    step = choreography.locate(progress: progress).step
                }), in: 0...1)
                .tint(Theme.teal)
                .accessibilityLabel("动画进度")
                .accessibilityValue("\(Int(progress * 100))%")
            HStack {
                Text(String(format: "%.1f 秒",
                            progress * choreography.totalDuration))
                Spacer()
                Text("第 \(frame.stepIndex + 1)/\(choreography.steps.count) 步")
                Spacer()
                Text(String(format: "共 %.0f 秒", choreography.totalDuration))
            }
            .font(.caption2.monospacedDigit())
            .foregroundStyle(.secondary)
        }
    }

    private var transportControls: some View {
        HStack(spacing: 10) {
            transportButton(icon: "backward.end.fill", label: "上一步") {
                playing = false
                let prev = max(frame.stepIndex - 1, 0)
                step = prev
                onJumpStep(prev)
            }
            Button {
                if !playing, progress >= 1 { progress = 0; step = 0 }
                playing.toggle()
            } label: {
                Label(playing ? "暂停" : "播放",
                      systemImage: playing ? "pause.fill" : "play.fill")
                    .font(.headline).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Theme.heroGradient, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(PressableStyle(scale: 0.96))
            .accessibilityLabel(playing ? "暂停动画" : "播放动画")
            transportButton(icon: "forward.end.fill", label: "下一步") {
                playing = false
                let next = min(frame.stepIndex + 1,
                               choreography.steps.count - 1)
                step = next
                onJumpStep(next)
            }
            transportButton(icon: "arrow.counterclockwise", label: "重播") {
                progress = 0
                step = 0
                playing = true
            }
        }
    }

    private func transportButton(icon: String, label: String,
                                 action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(Theme.teal)
                .frame(width: 52, height: 52)
                .background(Theme.cardMuted, in: Circle())
                .overlay(Circle().stroke(Theme.cardStroke, lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(PressableStyle(scale: 0.93))
        .accessibilityLabel(label)
    }

    /// 参数联动读数: 浓度/温度/电压改变, 速率与现象强度真实变化
    private var readoutRow: some View {
        let p = params
        let items: [(String, String)] = [
            ("相对速率", String(format: "%.1f×", p.rateFactor)),
            ("现象强度", "\(Int(frame.phenomenonIntensity * 100))%"),
            ("温度", String(format: "%.0f ℃", p.temperatureC)),
            ("电压", String(format: "%.1f V", p.voltage)),
        ]
        return LazyVGrid(
            columns: [GridItem(.flexible()), GridItem(.flexible()),
                      GridItem(.flexible()), GridItem(.flexible())],
            spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                VStack(spacing: 2) {
                    Text(item.1)
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(Theme.teal)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(item.0)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Theme.cardMuted.opacity(0.65),
                            in: RoundedRectangle(cornerRadius: 12,
                                                 style: .continuous))
            }
        }
    }
}
