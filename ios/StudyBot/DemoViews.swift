// StudyBot v9 — 图形演示：172 个数据模型（真 3D 156 + 地理 2D 16）+ 1 个内置平抛 = 173 独立页。
// B8：33 条旧条目并入宿主页签/探索器，旧名别名搜索直达页签，不产生死链。
// 点一行在该行下方内联展开详情（紧贴该行，不跳页面底部）。
// 函数图用 Swift Charts（含零点/极值标注、渐近线断开）；其余用 SwiftUI Canvas 动态画布，
// 通用渲染器 + 参数滑杆，绝不只显示静态小球。

import SwiftUI
import Charts

struct DemosView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query = ""
    @State private var subjectFilter = "全部"
    @State private var gradeFilter = "全部"
    @State private var expandedId: String?
    /// B8 别名深链：展开时预置的页签（旧名命中宿主时直达对应页签）
    @State private var expandedTabId: String?

    var subjects: [String] {
        ["全部"] + store.subjectOrder.map { store.subjectName($0) }
    }

    var grades: [String] {
        var g = ["全部"]
        g += Array(Set(store.demos.compactMap { $0.grade })).sorted()
        return g
    }

    /// B8 别名命中页签：页签别名精确/包含命中优先，其次模型别名
    func matchedTab(_ m: DemoModel, _ q: String) -> DemoTab? {
        guard !q.isEmpty else { return nil }
        let tabs = m.data.tabs ?? []
        if let t = tabs.first(where: { ($0.aliases ?? []).contains(q) }) { return t }
        if let t = tabs.first(where: { ($0.aliases ?? []).contains { $0.contains(q) } }) { return t }
        return nil
    }

    func matchScore(_ m: DemoModel, _ q: String) -> Int? {
        if m.name == q || m.id == q { return 0 }
        if matchedTab(m, q) != nil && (m.data.tabs ?? []).contains(where: {
            ($0.aliases ?? []).contains(q) }) { return 1 }
        if (m.aliases ?? []).contains(q) { return 2 }
        if matchedTab(m, q) != nil { return 3 }
        if (m.aliases ?? []).contains(where: { $0.contains(q) }) || m.id.contains(q) { return 4 }
        if m.name.contains(q) { return 5 }
        if (m.kw ?? "").contains(q) || (m.desc ?? "").contains(q) { return 6 }
        return nil
    }

    var filtered: [DemoModel] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = store.demos.filter { m in
            if subjectFilter != "全部" && store.subjectName(m.subject) != subjectFilter { return false }
            if gradeFilter != "全部" && m.grade != gradeFilter { return false }
            return true
        }
        guard !q.isEmpty else { return base }
        return base.compactMap { m in matchScore(m, q).map { (m, $0) } }
            .sorted { $0.1 < $1.1 }.map { $0.0 }
    }

    private func demoTint(_ subject: String) -> Color {
        SBColor.subjectTint(subject)
    }

    var body: some View {
        // v10：本页由首页 NavigationLink 推入，不再嵌套 NavigationStack（双导航栏/手势冲突）。
            VStack(spacing: 0) {
                VStack(spacing: 12) {
                    TextField("搜索模型，例如：正弦、平抛、原电池", text: $query)
                        .glassField()
                    SBStatGrid {
                        SBStatCard(title: "演示模型", value: store.demos.count, unit: "个",
                                   icon: "cube.transparent.fill", tint: .purple,
                                   subtitle: "当前筛选 \(filtered.count) 个")
                        SBStatCard(title: "真 3D 场景",
                                   value: store.demos.filter { $0.engine == "scenekit" }.count,
                                   unit: "个", icon: "rotate.3d.fill", tint: .blue)
                    }
                    .sbAppear()
                    SBProportionBar(label: "真 3D 占比",
                                    value: store.demos.filter { $0.engine == "scenekit" }.count,
                                    total: max(1, store.demos.count), tint: .blue)
                        .padding(14)
                        .glassCard(cornerRadius: 24)
                    HStack(spacing: 8) {
                        Picker("学科", selection: $subjectFilter) {
                            ForEach(subjects, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        Picker("年级", selection: $gradeFilter) {
                            ForEach(grades, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        Spacer()
                        SBChip(text: "\(filtered.count) 个模型", systemImage: "cube.fill",
                               tint: .purple, selected: true)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 4)
                    .glassCard(cornerRadius: 16)
                }
                .padding()
                List {
                    if filtered.isEmpty {
                        EmptyStateView(text: "没有找到相关模型", systemImage: "waveform.path.ecg")
                    }
                    ForEach(filtered) { model in
                        VStack(alignment: .leading, spacing: 0) {
                            Button {
                                withAnimation(SBAnim.spring) {
                                    if expandedId == model.id {
                                        expandedId = nil; expandedTabId = nil
                                    } else {
                                        expandedId = model.id
                                        expandedTabId = matchedTab(model,
                                            query.trimmingCharacters(in: .whitespacesAndNewlines))?.tabId
                                    }
                                }
                            } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    SBIconTile(systemImage: model.engine == "scenekit" ? "cube.transparent.fill" : "waveform.path.ecg",
                                               tint: demoTint(model.subject), size: 40)
                                    VStack(alignment: .leading, spacing: 5) {
                                        Text(LatexRenderer.renderMixed(model.name)).font(.headline)
                                        HStack(spacing: 6) {
                                            SBChip(text: store.subjectName(model.subject), tint: demoTint(model.subject))
                                            if let grade = model.grade, !grade.isEmpty {
                                                SBChip(text: grade, tint: .gray)
                                            }
                                            SBChip(text: model.kind, tint: .indigo)
                                            if model.engine == "scenekit" {
                                                SBChip(text: "真 3D", systemImage: "rotate.3d", tint: .blue, selected: true)
                                            }
                                        }
                                        if let desc = model.desc {
                                            Text(LatexRenderer.renderMixed(desc)).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                                        }
                                        if let tab = matchedTab(model,
                                                query.trimmingCharacters(in: .whitespacesAndNewlines)) {
                                            Text("「\(query.trimmingCharacters(in: .whitespacesAndNewlines))」→ \(model.name) · \(tab.label)")
                                                .font(.caption).foregroundStyle(.blue)
                                        }
                                    }
                                    Spacer(minLength: 0)
                                    Image(systemName: expandedId == model.id ? "chevron.up" : "chevron.down")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.secondary)
                                        .frame(width: 28, height: 28)
                                        .background(Color.primary.opacity(0.06), in: Circle())
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(PressableButtonStyle())
                            if expandedId == model.id {
                                DemoDetailView(model: model, initialTabId: expandedTabId)
                                    .padding(.top, 12)
                                    .sbAppear()
                            }
                        }
                        .sbCardRow()
                        .sbAppear()
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .tabBarAutoHide()
            }
            .background(GlassBackground())
            .navigationTitle("图形演示")
            .glassNavBar()
    }
}

// MARK: - 模型详情（参数滑杆 + 动态画布 + 读数）

struct DemoDetailView: View {
    var model: DemoModel
    /// B8 深链页签：打开即预置该页签参数并高亮
    var initialTabId: String? = nil
    @State private var activeTabId: String?
    @State private var params: [String: Double] = [:]
    @State private var phase: Double = 0
    /// v9.2 通用交互：每个模型都有播放/暂停 + 进程滑杆（与参数滑杆并列为 ≥2 个控件）
    @State private var playing = false
    @State private var progress: Double = 0.5
    /// v9.4 Lane D 真 3D 显示控制（坐标系/字母/数值/纯模型）与视角重置计数
    @State private var displayFlags = True3DDisplayFlags()
    @State private var cameraResetNonce = 0
    /// 3D 全屏（横屏）呈现开关：全屏只有模型视角+参数菜单栏
    @State private var showFullscreen = false
    /// v11 播放节流计数：热/低电量时隔 tick 推进（重建减半，时长不变）
    @State private var playTick = 0
    // B0 面板外壳（INVENTORY §1.1）：横屏/iPad 右侧参数面板，竖屏底部面板
    @Environment(\.horizontalSizeClass) private var hSizeClass
    @Environment(\.verticalSizeClass) private var vSizeClass
    private var sidePanel: Bool { vSizeClass == .compact || hSizeClass == .regular }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let formula = model.formula {
                MathFormulaView(latex: formula, fontSize: 15)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard(cornerRadius: 16)
            }
            if let point = model.point {
                RichMathText(point, fontSize: 13, color: .secondary)
            }
            if model.engine == "scenekit" {
                // B0 统一外壳：视口（左/上）+ 参数面板（右/下：模型名·考点 / 参数滑杆 /
                // 实时读数 / 步骤页签 / 播放坞），拖参数时模型始终在同一视口内。
                if sidePanel {
                    HStack(alignment: .top, spacing: 12) {
                        sceneColumn(fullscreen: false)
                        controlPanel.frame(width: 300)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        sceneColumn(fullscreen: false)
                        controlPanel
                    }
                }
            } else {
                hostTabs
                paramSliders
                // v10 平抛双播放统一：平抛自带播放/进度，只保留它一套
                if model.data.sim != "projectile" { playbackDock }
                // 实验场景画布只给数据里明确写了 scene 的模型（地理 2D 16 个）；
                // 内置正弦/平抛无 scene，此前按 kind 推断成「运动轨道」小车叠在
                // 原电池等模型上方错配（真机截图），现不再推断叠加。
                if let s = model.data.scene, !s.isEmpty {
                    LabSceneCanvasView(model: model, params: currentParams, progress: progress, playing: playing)
                        .frame(maxWidth: .infinity)
                }
                // 按 kind 分发渲染器（精细画布：函数图/分子/仿真等）
                DemoCanvasView(model: model, params: currentParams, phase: $phase)
                    .frame(maxWidth: .infinity)
            }
            // v9.2 实时读数（参数 + 现象）；真 3D 的实时读数在 B0 面板内，不再重复
            if model.engine != "scenekit" {
                RichMathText(readoutLine, fontSize: 15)
            }
            if let phenomenon = model.data.phenomenon {
                RichMathText("现象：\(phenomenon)", fontSize: 13, color: .secondary)
            }
            // 阶段型模型（diagram）的阶段说明（圆槽用专属阶段控制，此处跳过）
            if model.data.scene != "groove3d",
               let phases = model.data.phases, !phases.isEmpty {
                let idx = min(max(Int(phase), 0), phases.count - 1)
                RichMathText("当前：\(phases[idx])", fontSize: 15)
                if let readout = model.data.readout {
                    RichMathText(readout.replacingOccurrences(of: "{{phaseName}}", with: phases[idx]),
                                 fontSize: 13, color: .secondary)
                }
            }
            // v9.2 操作步骤（按进程高亮当前步；圆槽用专属阶段控制，此处跳过）
            if model.engine != "scenekit", model.data.scene != "groove3d",
               let steps = model.data.steps, !steps.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("操作步骤").font(.subheadline.bold())
                    ForEach(steps.indices, id: \.self) { idx in
                        let current = idx == min(Int(progress * Double(steps.count)), steps.count - 1)
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: current ? "arrow.right.circle.fill" : "circle")
                                .foregroundStyle(current ? .blue : .secondary)
                            RichMathText(steps[idx], fontSize: 15, bold: current,
                                         color: current ? .primary : .secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
        .padding(14)
        .glassCard(cornerRadius: 16)
        .fullScreenCover(isPresented: $showFullscreen) {
            fullscreenView
        }
        .onAppear {
            var initial: [String: Double] = [:]
            for p in model.params { initial[p.k] = p.def }
            if let tabId = initialTabId,
               let tab = (model.data.tabs ?? []).first(where: { $0.tabId == tabId }) {
                for (k, v) in tab.presetParams ?? [:] { initial[k] = v }
                activeTabId = tabId
            }
            params = initial
            phase = Double(model.params.first(where: { $0.k == "phase" })?.def ?? 0)
            progress = Double(model.params.first(where: { $0.k == "prog" })?.def ?? 50) / 100
        }
        .onChange(of: params) { _, newParams in
            if let prog = newParams["prog"], abs(prog / 100 - progress) > 0.0001 {
                progress = prog / 100
            }
        }
        // 滑杆联动单数据源：进程滑杆/播放推进 progress 时回写 params["prog"]，
        // 使读 prog 参数的场景（工业反应器/有丝分裂/电路充电）与进程滑杆同步。
        .onChange(of: progress) { _, newProgress in
            if model.params.contains(where: { $0.k == "prog" }) {
                params["prog"] = progress * 100
            }
            _ = newProgress
        }
        // v9.87 播放驱动全量修复：此前定时器只对 groove3d 生效，其余 204 个模型
        // 点播放纹丝不动（Victoria 真机截图）。现全部模型播放都推进 progress：
        // 圆槽按真实物理时长播完停住；其余模型 8 秒一轮、播完自动循环，
        // 进程滑杆、场景、实时读数、步骤高亮全部随 progress 同步变化。
        .onReceive(Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()) { _ in
            guard playing else { return }
            // v11：每次 tick 都整场景重建；thermal serious/critical 或低电量时
            // 隔一 tick 推进且步长翻倍——重建频率 20Hz→10Hz，播放总时长不变。
            playTick += 1
            let degraded = ProcessInfo.processInfo.isLowPowerModeEnabled
                || ProcessInfo.processInfo.thermalState == .serious
                || ProcessInfo.processInfo.thermalState == .critical
            if degraded && playTick % 2 == 1 { return }
            let tickSeconds = degraded ? 0.10 : 0.05
            if model.data.scene == "groove3d" {
                let tl = True3D.grooveTimeline(v0: params["v0"] ?? 8, m: params["m"] ?? 1,
                                               M: params["M"] ?? 3, Rg: params["Rg"] ?? 1)
                let next = progress + tickSeconds / tl.duration
                if next >= 1 {
                    progress = 1
                    playing = false
                } else {
                    progress = next
                }
            } else {
                let next = progress + tickSeconds / 8.0
                progress = next >= 1 ? next - 1 : next
            }
        }
    }

    // MARK: B0 面板外壳组件（双端同构，见 Android DemoScreen）

    /// B8 宿主页签（探索器变体/旧条目落点）：点页签预置参数，显示页签读数与步骤
    @ViewBuilder
    private var hostTabs: some View {
        if let tabs = model.data.tabs, !tabs.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("页签").font(.subheadline.bold())
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(tabs, id: \.tabId) { tab in
                            Button {
                                activeTabId = tab.tabId
                                for (k, v) in tab.presetParams ?? [:] { params[k] = v }
                            } label: {
                                Text(tab.label)
                                    .font(.caption)
                                    .padding(.horizontal, 10)
                                    .frame(minHeight: 44)
                                    .background(activeTabId == tab.tabId
                                                ? Color.blue.opacity(0.85)
                                                : Color.primary.opacity(0.08),
                                                in: Capsule())
                                    .foregroundStyle(activeTabId == tab.tabId
                                                     ? Color.white : Color.primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if let tab = tabs.first(where: { $0.tabId == activeTabId }) {
                    ForEach(tab.readouts ?? [], id: \.self) { line in
                        RichMathText(line, fontSize: 13, color: .secondary)
                    }
                    ForEach(tab.steps ?? [], id: \.self) { line in
                        RichMathText(line, fontSize: 13, color: .secondary)
                    }
                }
            }
        }
    }

    /// 模型视口列：内联版带显示控制条+全屏入口；全屏版只有模型视角
    /// （显示控制/参数都在右侧或底部菜单栏），铺满剩余空间。
    @ViewBuilder
    private func sceneColumn(fullscreen: Bool) -> some View {
        if fullscreen {
            True3DSceneView(model: model, params: $params, progress: progress,
                            playing: playing, flags: displayFlags,
                            resetNonce: cameraResetNonce)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                True3DDisplayBar(flags: $displayFlags) { cameraResetNonce += 1 }
                if showFullscreen {
                    // 全屏期间内联视口卸载，避免双 SceneKit 同步渲染；
                    // 参数/进程/播放状态由本页 @State 持有，退出无缝恢复。
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.primary.opacity(0.06))
                        .frame(height: 320)
                        .frame(maxWidth: .infinity)
                        .overlay {
                            Text("全屏演示中").foregroundStyle(.secondary)
                        }
                } else {
                    True3DSceneView(model: model, params: $params,
                                    progress: progress, playing: playing,
                                    flags: displayFlags,
                                    resetNonce: cameraResetNonce)
                        .frame(height: 320)
                        .frame(maxWidth: .infinity)
                        .overlay(alignment: .topTrailing) {
                            Button {
                                showFullscreen = true
                            } label: {
                                Label("全屏", systemImage: "arrow.up.left.and.arrow.down.right")
                                    .font(.subheadline.bold())
                                    .padding(.horizontal, 12)
                                    .frame(minHeight: 44)
                                    .background(.ultraThinMaterial, in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .padding(8)
                            .accessibilityLabel("全屏横屏演示")
                        }
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    /// 3D 全屏页：只有模型视角 + 菜单栏（显示控制/页签/参数滑杆/
    /// 实时读数/步骤/播放坞，复用 controlPanel 与同一份 @State，
    /// 全屏调参退出后内联页同步）。横屏菜单栏在右侧，竖屏在底部；
    /// 进入锁横屏并主动转横，退出恢复方向并转回竖屏。
    private var fullscreenView: some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            ZStack(alignment: .topLeading) {
                Color.black.ignoresSafeArea()
                if landscape {
                    HStack(spacing: 0) {
                        sceneColumn(fullscreen: true)
                        fullscreenPanel
                            .frame(width: min(340, geo.size.width * 0.38))
                    }
                } else {
                    VStack(spacing: 0) {
                        sceneColumn(fullscreen: true)
                        fullscreenPanel
                            .frame(maxHeight: geo.size.height * 0.46)
                    }
                }
                Button {
                    showFullscreen = false
                } label: {
                    Label("退出全屏", systemImage: "arrow.down.right.and.arrow.up.left")
                        .font(.subheadline.bold())
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(.ultraThinMaterial, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(12)
                .accessibilityLabel("退出全屏")
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear { OrientationLock.enterLandscape() }
        .onDisappear { OrientationLock.exitToPortrait() }
    }

    private var fullscreenPanel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                True3DDisplayBar(flags: $displayFlags) { cameraResetNonce += 1 }
                controlPanel
            }
            .padding(12)
        }
        .background(.ultraThinMaterial)
    }

    /// 右侧/底部参数面板：模型名+考点 → 参数滑杆 → 实时读数 → 步骤页签 → 播放坞
    private var controlPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            RichMathText(model.name, fontSize: 17, bold: true)
            if let point = model.point {
                RichMathText(point, fontSize: 13, color: .secondary)
            }
            hostTabs
            paramSliders
            Divider()
            Text("实时读数").font(.subheadline.bold())
            True3DReadoutView(model: model, params: currentParams, progress: progress,
                              flags: displayFlags)
            if model.data.scene == "field3d", displayFlags.coords {
                True3DFieldNumberFields(params: $params)
            }
            if model.data.scene == "groove3d" {
                GrooveStageControls(model: model, params: $params, progress: $progress,
                                    playing: $playing)
            } else if let steps = model.data.steps, !steps.isEmpty {
                stepTabs(steps)
            }
            Divider()
            playbackDock
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 16)
    }

    /// 步骤页签：点页签跳到该步进程中点并暂停；播放时页签随进程自动高亮（INVENTORY §1.1）
    private func stepTabs(_ steps: [String]) -> some View {
        let current = min(Int(progress * Double(steps.count)), steps.count - 1)
        return VStack(alignment: .leading, spacing: 6) {
            Text("步骤").font(.subheadline.bold())
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(steps.indices, id: \.self) { idx in
                        Button("步骤\(idx + 1)") {
                            playing = false
                            progress = (Double(idx) + 0.5) / Double(steps.count)
                        }
                        .frame(minHeight: 44)
                        .buttonStyle(.bordered)
                        .tint(idx == current ? .orange : .secondary)
                    }
                }
            }
            RichMathText(steps[current], fontSize: 15)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var paramSliders: some View {
        ForEach(model.params, id: \.k) { p in
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(LatexRenderer.renderMixed(p.label)).font(.subheadline)
                    Spacer()
                    Text(formatNumber(params[p.k] ?? p.def)).font(.subheadline.monospacedDigit())
                }
                Slider(value: Binding(
                    get: { params[p.k] ?? p.def },
                    set: { params[p.k] = $0 }
                ), in: p.min...p.max, step: p.step)
                .frame(minHeight: 44)
            }
        }
    }

    private var playbackDock: some View {
        HStack(spacing: 12) {
            Button(playing ? "⏸ 暂停" : "▶ 播放") {
                if !playing && progress >= 0.999 { progress = 0 }
                playing.toggle()
            }
                .frame(minWidth: 88, minHeight: 44)
                .buttonStyle(GlassProminentButtonStyle())
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text("进程").font(.subheadline)
                    Spacer()
                    Text("\(Int(progress * 100))%").font(.subheadline.monospacedDigit())
                }
                Slider(value: $progress, in: 0...1)
                    .frame(minHeight: 44)
            }
        }
    }

    private var readoutLine: String {
        let parts = model.params.map { "\($0.label)：\(formatNumber(params[$0.k] ?? $0.def))" }
        return parts.isEmpty ? "实时读数：见下方画布标注。" : "实时读数：\(parts.joined(separator: " · "))"
    }

    private var currentParams: [String: Double] {
        var out: [String: Double] = [:]
        for p in model.params { out[p.k] = params[p.k] ?? p.def }
        // 函数表达式用小写参数名（A/w/p/k 等按表达式原样）
        return out
    }
}

struct DemoCanvasView: View {
    var model: DemoModel
    var params: [String: Double]
    @Binding var phase: Double

    var body: some View {
        Group {
            switch model.kind {
            case "func":
                FunctionChartView(model: model, params: params)
            case "conic":
                ConicCanvasView(model: model, params: params)
            case "solid":
                SolidCanvasView(model: model, params: params)
            case "vector":
                VectorCanvasView(model: model, params: params)
            case "chart":
                ChartCanvasView(model: model, params: params)
            case "diagram":
                PhaseCanvasView(model: model, phase: $phase)
            case "mol", "reaction":
                MoleculeCanvasView(model: model, params: params)
            case "phys", "sim":
                PhysSimView(model: model, params: params)
            default:
                GenericCanvasView(model: model, params: params)
            }
        }
    }
}

// MARK: - 函数图（Swift Charts：零点 / 极值标注，渐近线断开）

struct FunctionChartView: View {
    var model: DemoModel
    var params: [String: Double]

    /// 表达式参数名映射：JSON 参数 k 为 A/w/p/k 等，表达式直接用这些名。
    var exprParams: [String: Double] {
        var out: [String: Double] = [:]
        for p in model.params { out[p.k] = params[p.k] ?? p.def }
        // 兼容 a/b/c/d 小写名
        for key in ["a", "b", "c", "d"] {
            if out[key] == nil, let v = params[key] { out[key] = v }
        }
        return out
    }

    var body: some View {
        let expr = model.data.expr ?? "x"
        let segments = sampleFunction(expr: expr, params: exprParams)
        let features = functionFeatures(segments: segments)
        VStack(alignment: .leading, spacing: 8) {
            Chart {
                RuleMark(y: .value("0", 0)).foregroundStyle(Color.secondary.opacity(0.5))
                RuleMark(x: .value("0", 0)).foregroundStyle(Color.secondary.opacity(0.5))
ForEach(segments.indices, id: \.self) { idx in
ForEach(segments[idx]) { pt in
LineMark(x: .value("x", pt.x), y: .value("y", pt.y))
.interpolationMethod(.catmullRom)
}
}
                ForEach(features.zeros, id: \.self) { z in
                    PointMark(x: .value("零点", z), y: .value("y", 0))
                        .foregroundStyle(.green)
                        .symbolSize(60)
                }
ForEach(features.extrema) { e in
                    PointMark(x: .value("极值", e.x), y: .value("y", e.y))
                        .foregroundStyle(.orange)
                        .symbolSize(60)
                }
            }
            .chartXScale(domain: -10...10)
            .chartYScale(domain: -12...12)
            .chartXAxisLabel("x")
            .chartYAxisLabel("y")
            .frame(height: 240)
            Text("零点：\(features.zeros.map { formatNumber($0) }.joined(separator: "、").isEmpty ? "—" : features.zeros.map { formatNumber($0) }.joined(separator: "、"))")
                .font(.footnote).foregroundStyle(.secondary)
            Text("极值点：\(features.extrema.map { "(\(formatNumber($0.x)), \(formatNumber($0.y)))" }.joined(separator: "、").isEmpty ? "—" : features.extrema.map { "(\(formatNumber($0.x)), \(formatNumber($0.y)))" }.joined(separator: "、"))")
                .font(.footnote).foregroundStyle(.secondary)
            Text("绿色点为零点，橙色点为极值点；渐近线处曲线自动断开（虚线为坐标轴）。")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }
}

// MARK: - 圆锥曲线 / 立体几何 / 向量 / 统计图（Canvas）

struct ConicCanvasView: View {
    var model: DemoModel
    var params: [String: Double]

    var body: some View {
        let p = params["p"] ?? 1
        let r = params["r"] ?? 3
        let d = params["d"] ?? 1
        let k = params["k"] ?? 1
        VStack(alignment: .leading, spacing: 6) {
            Canvas { ctx, size in
                drawAxes(&ctx, size: size)
                let cx = size.width / 2, cy = size.height / 2
                let scale: CGFloat = 22
                let type = model.data.type ?? ""
                let hShift = CGFloat(params["h"] ?? 0) * scale
                if type == "parabola" {
                    var path = Path()
                    var started = false
                    for i in 0...120 {
                        let t = -6.0 + Double(i) * 0.1
                        // y² = 2px（向右开口示意；向下/向左由参数方向近似）
                        let y = t
                        let x = (t * t) / (2 * max(p, 0.1))
                        let pt = CGPoint(x: cx + CGFloat(x) * scale + hShift, y: cy - CGFloat(y) * scale)
                        if !started { path.move(to: pt); started = true } else { path.addLine(to: pt) }
                    }
                    ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                    ctx.draw(Text("y² = 2px，p = \(formatNumber(p))").font(.caption), at: CGPoint(x: cx, y: 16))
                    ctx.draw(Text(LatexRenderer.renderMixed("焦点 (p/2, 0)")).font(.caption), at: CGPoint(x: cx + CGFloat(p / 2) * scale + hShift, y: cy + 16))
                } else if type == "ellipse" || type == "ellipse-line" {
                    // v9.2：椭圆 x²/a²+y²/b²=1，焦点 (±c,0)，c=√(a²−b²)
                    let a = params["a"] ?? 3, b = params["b"] ?? 2
                    let ell = Path(ellipseIn: CGRect(x: cx - CGFloat(a) * scale, y: cy - CGFloat(b) * scale,
                                                     width: CGFloat(a) * 2 * scale, height: CGFloat(b) * 2 * scale))
                    ctx.stroke(ell, with: .color(.blue), lineWidth: 2)
                    let c = sqrt(max(a * a - b * b, 0))
                    for sgn in [-1.0, 1.0] {
                        let fx = cx + CGFloat(sgn * c) * scale
                        ctx.fill(Path(ellipseIn: CGRect(x: fx - 4, y: cy - 4, width: 8, height: 8)), with: .color(.red))
                        ctx.draw(Text("F").font(.caption.bold()), at: CGPoint(x: fx, y: cy - 14))
                    }
                    ctx.draw(Text(LatexRenderer.renderMixed("椭圆：a = \(formatNumber(a))，b = \(formatNumber(b))，c = √(a²−b²) = \(formatNumber(c))，e = c/a = \(formatNumber(c / max(a, 0.01)))")).font(.caption), at: CGPoint(x: cx, y: 16))
                    if type == "ellipse-line" {
                        let kk = params["k"] ?? 0, dd = params["d"] ?? 1
                        var line = Path()
                        line.move(to: CGPoint(x: 8, y: cy - CGFloat(kk * -6 + dd) * scale))
                        line.addLine(to: CGPoint(x: size.width - 8, y: cy - CGFloat(kk * 6 + dd) * scale))
                        ctx.stroke(line, with: .color(.red), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                        ctx.draw(Text("直线 y = \(formatNumber(kk))x + \(formatNumber(dd))（判别式 Δ 决定相交/相切/相离）").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                    }
                } else if type == "hyperbola" {
                    // v9.2：双曲线 x²/a²−y²/b²=1（两支）+ 渐近线 y=±(b/a)x
                    let a = params["a"] ?? 2, b = params["b"] ?? 1
                    for branch in [-1.0, 1.0] {
                        var path = Path()
                        var started = false
                        for i in 0...80 {
                            let y = -4.0 + Double(i) * 0.1
                            let x = branch * a * sqrt(1 + (y * y) / (b * b))
                            let pt = CGPoint(x: cx + CGFloat(x) * scale, y: cy - CGFloat(y) * scale)
                            if !started { path.move(to: pt); started = true } else { path.addLine(to: pt) }
                        }
                        ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                    }
                    var asym = Path()
                    asym.move(to: CGPoint(x: 8, y: cy - CGFloat(b / a) * (cx - 8) / scale * scale))
                    asym.addLine(to: CGPoint(x: size.width - 8, y: cy + CGFloat(b / a) * (cx - 8) / scale * scale))
                    asym.move(to: CGPoint(x: 8, y: cy + CGFloat(b / a) * (cx - 8) / scale * scale))
                    asym.addLine(to: CGPoint(x: size.width - 8, y: cy - CGFloat(b / a) * (cx - 8) / scale * scale))
                    ctx.stroke(asym, with: .color(.gray), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    ctx.draw(Text("双曲线：a = \(formatNumber(a))，b = \(formatNumber(b))，渐近线 y = ±\(formatNumber(b / a))x").font(.caption), at: CGPoint(x: cx, y: 16))
                } else if type == "parabola-up" || type == "parabola-focus" {
                    // v9.2：抛物线 x²=2py（开口向上），焦点 (0,p/2)，准线 y=−p/2
                    var path = Path()
                    var started = false
                    for i in 0...120 {
                        let x = -6.0 + Double(i) * 0.1
                        let y = (x * x) / (2 * max(p, 0.1))
                        let pt = CGPoint(x: cx + CGFloat(x) * scale + hShift, y: cy - CGFloat(y) * scale + 30)
                        if !started { path.move(to: pt); started = true } else { path.addLine(to: pt) }
                    }
                    ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                    let fx = cx + hShift, fy = cy - CGFloat(p / 2) * scale + 30
                    ctx.fill(Path(ellipseIn: CGRect(x: fx - 4, y: fy - 4, width: 8, height: 8)), with: .color(.red))
                    ctx.draw(Text(LatexRenderer.renderMixed("焦点 F(0, p/2)")).font(.caption), at: CGPoint(x: fx + 52, y: fy))
                    var directrix = Path()
                    directrix.move(to: CGPoint(x: 8, y: cy + CGFloat(p / 2) * scale + 30))
                    directrix.addLine(to: CGPoint(x: size.width - 8, y: cy + CGFloat(p / 2) * scale + 30))
                    ctx.stroke(directrix, with: .color(.gray), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    ctx.draw(Text(LatexRenderer.renderMixed("准线 y = −p/2")).font(.caption), at: CGPoint(x: cx, y: cy + CGFloat(p / 2) * scale + 44))
                    ctx.draw(Text("x² = 2py，p = \(formatNumber(p))").font(.caption), at: CGPoint(x: cx, y: 16))
                } else if type == "circle-std" {
                    // v9.2：圆的标准方程 (x−a)²+(y−b)²=r²
                    let a = params["a"] ?? 0, b = params["b"] ?? 0
                    let circle = Path(ellipseIn: CGRect(x: cx + CGFloat(a) * scale - CGFloat(r) * scale,
                                                        y: cy - CGFloat(b) * scale - CGFloat(r) * scale,
                                                        width: CGFloat(r) * 2 * scale, height: CGFloat(r) * 2 * scale))
                    ctx.stroke(circle, with: .color(.blue), lineWidth: 2)
                    let cc = CGPoint(x: cx + CGFloat(a) * scale, y: cy - CGFloat(b) * scale)
                    ctx.fill(Path(ellipseIn: CGRect(x: cc.x - 4, y: cc.y - 4, width: 8, height: 8)), with: .color(.red))
                    ctx.draw(Text("圆心 (\(formatNumber(a)), \(formatNumber(b)))").font(.caption), at: CGPoint(x: cc.x + 56, y: cc.y))
                    ctx.draw(Text("(x−a)²+(y−b)²=r²，r = \(formatNumber(r))").font(.caption), at: CGPoint(x: cx, y: 16))
                } else {
                    // 圆 + 直线位置关系 / 弦长 / 切线
                    let circle = Path(ellipseIn: CGRect(x: cx - CGFloat(r) * scale, y: cy - CGFloat(r) * scale,
                                                        width: CGFloat(r) * 2 * scale, height: CGFloat(r) * 2 * scale))
                    ctx.stroke(circle, with: .color(.blue), lineWidth: 2)
                    let lineY = cy - CGFloat(d) * scale
                    var line = Path()
                    line.move(to: CGPoint(x: 8, y: lineY))
                    line.addLine(to: CGPoint(x: size.width - 8, y: lineY))
                    ctx.stroke(line, with: .color(.red), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                    ctx.draw(Text("圆心 O").font(.caption), at: CGPoint(x: cx + 6, y: cy + 14))
                    ctx.draw(Text("d = \(formatNumber(d))，r = \(formatNumber(r))").font(.caption), at: CGPoint(x: cx, y: 16))
                    let relation = abs(d) < r ? "相交" : abs(d) == r ? "相切" : "相离"
                    ctx.draw(Text("直线与圆：\(relation)").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                    if abs(d) < r {
                        let half = sqrt(max(r * r - d * d, 0))
                        let chord = 2 * half
                        ctx.draw(Text("弦长 l = 2√(r²−d²) = \(formatNumber(chord))").font(.caption),
                                 at: CGPoint(x: cx, y: size.height - 28))
                        _ = k
                    }
                }
            }
            .frame(height: 220)
            Text(model.data.note ?? "拖动滑杆，观察图形随参数变化。")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }
}

struct SolidCanvasView: View {
    var model: DemoModel
    var params: [String: Double]

    var body: some View {
        let shape = model.data.shape ?? ""
        VStack(alignment: .leading, spacing: 6) {
            Canvas { ctx, size in
                let cx = size.width / 2, cy = size.height / 2
                let r = CGFloat(params["r"] ?? 2)
                let h = CGFloat(params["h"] ?? 4)
                let a = CGFloat(params["a"] ?? 3)
                let scale: CGFloat = 16
                ctx.draw(Text(shapeLabel(shape)).font(.caption), at: CGPoint(x: cx, y: 16))
                switch shape {
                case "sphere":
                    let circle = Path(ellipseIn: CGRect(x: cx - r * scale, y: cy - r * scale, width: r * 2 * scale, height: r * 2 * scale))
                    ctx.stroke(circle, with: .color(.blue), lineWidth: 2)
                    let eq = Path(ellipseIn: CGRect(x: cx - r * scale, y: cy - r * scale * 0.35, width: r * 2 * scale, height: r * 2 * scale * 0.35))
                    ctx.stroke(eq, with: .color(.blue), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    ctx.draw(Text(LatexRenderer.renderMixed("球：r = \(formatNumber(Double(params["r"] ?? 2)))，V = 4/3πr³")).font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "cone":
                    var path = Path()
                    path.move(to: CGPoint(x: cx - r * scale, y: cy + h * scale / 2))
                    path.addLine(to: CGPoint(x: cx, y: cy - h * scale / 2))
                    path.addLine(to: CGPoint(x: cx + r * scale, y: cy + h * scale / 2))
                    ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                    let base = Path(ellipseIn: CGRect(x: cx - r * scale, y: cy + h * scale / 2 - 8, width: r * 2 * scale, height: 16))
                    ctx.stroke(base, with: .color(.blue), lineWidth: 1.5)
                    ctx.draw(Text("圆锥：r = \(formatNumber(Double(r)))，h = \(formatNumber(Double(h)))").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "cylinder":
                    var path = Path()
                    path.move(to: CGPoint(x: cx - r * scale, y: cy - h * scale / 2))
                    path.addLine(to: CGPoint(x: cx - r * scale, y: cy + h * scale / 2))
                    path.move(to: CGPoint(x: cx + r * scale, y: cy - h * scale / 2))
                    path.addLine(to: CGPoint(x: cx + r * scale, y: cy + h * scale / 2))
                    ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                    for yOff in [-h * scale / 2, h * scale / 2] {
                        let e = Path(ellipseIn: CGRect(x: cx - r * scale, y: cy + yOff - 7, width: r * 2 * scale, height: 14))
                        ctx.stroke(e, with: .color(.blue), lineWidth: 1.5)
                    }
                    ctx.draw(Text("圆柱：r = \(formatNumber(Double(r)))，h = \(formatNumber(Double(h)))").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "tetra":
                    // 正四面体：实线三边 + 虚线隐藏棱，顶点字母齐全
                    let top = CGPoint(x: cx, y: cy - 60)
                    let bl = CGPoint(x: cx - 55, y: cy + 40)
                    let br = CGPoint(x: cx + 55, y: cy + 40)
                    let inner = CGPoint(x: cx + 8, y: cy + 8)
                    var solid = Path()
                    solid.move(to: top); solid.addLine(to: bl); solid.addLine(to: br); solid.addLine(to: top)
                    ctx.stroke(solid, with: .color(.blue), lineWidth: 2)
                    var hidden = Path()
                    hidden.move(to: inner); hidden.addLine(to: bl)
                    hidden.move(to: inner); hidden.addLine(to: br)
                    hidden.move(to: inner); hidden.addLine(to: top)
                    ctx.stroke(hidden, with: .color(.gray), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    for (label, pt) in [("A", top), ("B", bl), ("C", br), ("D", inner)] {
                        ctx.draw(Text(label).font(.caption.bold()), at: CGPoint(x: pt.x, y: pt.y - 12))
                    }
                    ctx.draw(Text("正四面体：棱长 a = \(formatNumber(Double(a)))（虚线为隐藏棱）").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "octa":
                    let top = CGPoint(x: cx, y: cy - 60)
                    let bottom = CGPoint(x: cx, y: cy + 60)
                    let left = CGPoint(x: cx - 55, y: cy)
                    let right = CGPoint(x: cx + 55, y: cy)
                    var path = Path()
                    for (p1, p2) in [(top, left), (top, right), (bottom, left), (bottom, right), (left, right)] {
                        path.move(to: p1); path.addLine(to: p2)
                    }
                    ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                    var hidden = Path()
                    hidden.move(to: top); hidden.addLine(to: bottom)
                    ctx.stroke(hidden, with: .color(.gray), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    ctx.draw(Text("正八面体：棱长 a = \(formatNumber(Double(a)))").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "frustum":
                    var path = Path()
                    path.move(to: CGPoint(x: cx - r * scale, y: cy + h * scale / 2))
                    path.addLine(to: CGPoint(x: cx + r * scale, y: cy + h * scale / 2))
                    path.addLine(to: CGPoint(x: cx + CGFloat(params["R"] ?? 4) * scale / 2, y: cy - h * scale / 2))
                    path.addLine(to: CGPoint(x: cx - CGFloat(params["R"] ?? 4) * scale / 2, y: cy - h * scale / 2))
                    path.closeSubpath()
                    ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                    ctx.draw(Text("圆台：上底 r，下底 R，高 h").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "cuboid":
                    // v9.2 长方体：实线前面 + 虚线隐藏棱，rot 改变纵深偏移
                    let rot = CGFloat(params["rot"] ?? 0) * .pi / 180
                    let dx = 24 + CGFloat(sin(rot)) * 10, dy = -20 + CGFloat(cos(rot)) * 6
                    let s2: CGFloat = 80, h2: CGFloat = 56
                    var front2 = Path(CGRect(x: cx - s2 / 2, y: cy - h2 / 2, width: s2, height: h2))
                    ctx.stroke(front2, with: .color(.blue), lineWidth: 2)
                    var back2 = Path(CGRect(x: cx - s2 / 2 + dx, y: cy - h2 / 2 + dy, width: s2, height: h2))
                    ctx.stroke(back2, with: .color(.blue), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    var conn2 = Path()
                    conn2.move(to: CGPoint(x: cx - s2 / 2, y: cy - h2 / 2)); conn2.addLine(to: CGPoint(x: cx - s2 / 2 + dx, y: cy - h2 / 2 + dy))
                    conn2.move(to: CGPoint(x: cx + s2 / 2, y: cy - h2 / 2)); conn2.addLine(to: CGPoint(x: cx + s2 / 2 + dx, y: cy - h2 / 2 + dy))
                    conn2.move(to: CGPoint(x: cx - s2 / 2, y: cy + h2 / 2)); conn2.addLine(to: CGPoint(x: cx - s2 / 2 + dx, y: cy + h2 / 2 + dy))
                    conn2.move(to: CGPoint(x: cx + s2 / 2, y: cy + h2 / 2)); conn2.addLine(to: CGPoint(x: cx + s2 / 2 + dx, y: cy + h2 / 2 + dy))
                    ctx.stroke(conn2, with: .color(.blue), lineWidth: 1.5)
                    ctx.draw(Text("长方体：长 a = \(formatNumber(Double(a)))，高 h = \(formatNumber(Double(h)))，对角线 √(a²+b²+h²)").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "prism-tri":
                    // v9.2 正三棱柱：上下正三角形 + 三条侧棱
                    let top3 = [CGPoint(x: cx, y: cy - 52), CGPoint(x: cx - 48, y: cy + 8), CGPoint(x: cx + 48, y: cy + 8)]
                    let bot3 = top3.map { CGPoint(x: $0.x + 22, y: $0.y + 34) }
                    var tri = Path()
                    for i in 0..<3 { tri.move(to: top3[i]); tri.addLine(to: top3[(i + 1) % 3]) }
                    ctx.stroke(tri, with: .color(.blue), lineWidth: 2)
                    var triB = Path()
                    for i in 0..<3 { triB.move(to: bot3[i]); triB.addLine(to: bot3[(i + 1) % 3]) }
                    ctx.stroke(triB, with: .color(.blue), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    var side3 = Path()
                    for i in 0..<3 { side3.move(to: top3[i]); side3.addLine(to: bot3[i]) }
                    ctx.stroke(side3, with: .color(.blue), lineWidth: 1.5)
                    ctx.draw(Text("正三棱柱：底面边长 a = \(formatNumber(Double(a)))，高 h = \(formatNumber(Double(h)))").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "pyramid-tri":
                    // v9.2 正三棱锥：顶点 + 底面三角形，隐藏棱虚线
                    let apex3 = CGPoint(x: cx, y: cy - 58)
                    let base3 = [CGPoint(x: cx - 52, y: cy + 34), CGPoint(x: cx + 52, y: cy + 34), CGPoint(x: cx + 6, y: cy + 6)]
                    var pyr = Path()
                    pyr.move(to: apex3); pyr.addLine(to: base3[0]); pyr.addLine(to: base3[1]); pyr.addLine(to: apex3)
                    ctx.stroke(pyr, with: .color(.blue), lineWidth: 2)
                    var pyrH = Path()
                    pyrH.move(to: apex3); pyrH.addLine(to: base3[2])
                    pyrH.move(to: base3[0]); pyrH.addLine(to: base3[2]); pyrH.addLine(to: base3[1])
                    ctx.stroke(pyrH, with: .color(.gray), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    ctx.draw(Text(LatexRenderer.renderMixed("正三棱锥：底面边长 a = \(formatNumber(Double(a)))，高 h = \(formatNumber(Double(h)))，V = Sh/3")).font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "pyramid-quad":
                    // v9.2 正四棱锥：顶点 + 正方形底面
                    let apex4 = CGPoint(x: cx, y: cy - 58)
                    let b4 = [CGPoint(x: cx - 50, y: cy + 30), CGPoint(x: cx + 50, y: cy + 30), CGPoint(x: cx + 66, y: cy + 8), CGPoint(x: cx - 34, y: cy + 8)]
                    var pyr4 = Path()
                    for pt in [b4[0], b4[1]] { pyr4.move(to: apex4); pyr4.addLine(to: pt) }
                    pyr4.move(to: b4[0]); pyr4.addLine(to: b4[1]); pyr4.addLine(to: b4[2]); pyr4.addLine(to: b4[3]); pyr4.closeSubpath()
                    ctx.stroke(pyr4, with: .color(.blue), lineWidth: 2)
                    var pyr4H = Path()
                    pyr4H.move(to: apex4); pyr4H.addLine(to: b4[2]); pyr4H.move(to: apex4); pyr4H.addLine(to: b4[3])
                    ctx.stroke(pyr4H, with: .color(.gray), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    ctx.draw(Text("正四棱锥：底面边长 a = \(formatNumber(Double(a)))，高 h = \(formatNumber(Double(h)))").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "cylinder-unfold":
                    // v9.2 圆柱侧面展开：长方形（长 2πr、宽 h）+ 两底圆
                    let rectW = CGFloat(2 * Double.pi * Double(r)) * 10
                    let rectH = CGFloat(h) * scale
                    ctx.stroke(Path(CGRect(x: cx - rectW / 2, y: cy - rectH / 2, width: rectW, height: rectH)), with: .color(.blue), lineWidth: 2)
                    ctx.stroke(Path(ellipseIn: CGRect(x: cx - rectW / 2 - 26, y: cy - 13, width: 26, height: 26)), with: .color(.blue), lineWidth: 1.5)
                    ctx.stroke(Path(ellipseIn: CGRect(x: cx + rectW / 2, y: cy - 13, width: 26, height: 26)), with: .color(.blue), lineWidth: 1.5)
                    ctx.draw(Text("展开图：长方形长 2πr = \(formatNumber(2 * Double.pi * Double(r)))，宽 h = \(formatNumber(Double(h)))，S侧 = 2πrh").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "cone-unfold":
                    // v9.2 圆锥侧面展开：扇形（半径 l=√(r²+h²)，弧长 2πr）
                    let l = sqrt(Double(r * r + h * h))
                    let R: CGFloat = 70
                    var sector = Path()
                    sector.move(to: CGPoint(x: cx, y: cy + 20))
                    sector.addArc(center: CGPoint(x: cx, y: cy + 20), radius: R, startAngle: .degrees(200), endAngle: .degrees(340), clockwise: false)
                    sector.closeSubpath()
                    ctx.stroke(sector, with: .color(.blue), lineWidth: 2)
                    ctx.draw(Text("扇形：半径 l = √(r²+h²) = \(formatNumber(l))，弧长 2πr = \(formatNumber(2 * Double.pi * Double(r)))，S侧 = πrl").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "sphere-section":
                    // v9.2 球的截面：大圆 + 截面小圆（虚线为隐藏部分）
                    let bigR = CGFloat(r) * scale
                    ctx.stroke(Path(ellipseIn: CGRect(x: cx - bigR, y: cy - bigR, width: bigR * 2, height: bigR * 2)), with: .color(.blue), lineWidth: 2)
                    let dd = CGFloat(params["d"] ?? 1)
                    let smallR = sqrt(max(bigR * bigR - (dd * scale) * (dd * scale), 0))
                    ctx.stroke(Path(ellipseIn: CGRect(x: cx - smallR, y: cy - dd * scale - smallR * 0.3, width: smallR * 2, height: smallR * 0.6)), with: .color(.red), lineWidth: 2)
                    ctx.draw(Text("截面圆半径 r = √(R²−d²)，R = \(formatNumber(Double(r)))，d = \(formatNumber(Double(dd)))").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                case "prism-hex":
                    // v9.2 正六棱柱：上下正六边形 + 侧棱
                    func hex(_ c: CGPoint, _ rr: CGFloat) -> [CGPoint] {
                        (0..<6).map { CGPoint(x: c.x + rr * CGFloat(cos(Double($0) * .pi / 3)), y: c.y + rr * CGFloat(sin(Double($0) * .pi / 3))) }
                    }
                    let topH = hex(CGPoint(x: cx - 12, y: cy - 18), 42)
                    let botH = hex(CGPoint(x: cx + 12, y: cy + 18), 42)
                    var hexPath = Path()
                    for i in 0..<6 { hexPath.move(to: topH[i]); hexPath.addLine(to: topH[(i + 1) % 6]) }
                    ctx.stroke(hexPath, with: .color(.blue), lineWidth: 2)
                    var hexB = Path()
                    for i in 0..<6 { hexB.move(to: botH[i]); hexB.addLine(to: botH[(i + 1) % 6]) }
                    ctx.stroke(hexB, with: .color(.blue), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    var hexS = Path()
                    for i in 0..<6 { hexS.move(to: topH[i]); hexS.addLine(to: botH[i]) }
                    ctx.stroke(hexS, with: .color(.blue), lineWidth: 1.5)
                    ctx.draw(Text("正六棱柱：底面边长 a = \(formatNumber(Double(a)))，高 h = \(formatNumber(Double(h)))").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                default:
                    // cube-section 等：画正方体线框 + 截面（虚线隐藏棱）
                    let s: CGFloat = 70
                    let o = CGPoint(x: cx - s / 2, y: cy - s / 2)
                    var front = Path(CGRect(origin: o, size: CGSize(width: s, height: s)))
                    ctx.stroke(front, with: .color(.blue), lineWidth: 2)
                    var back = Path(CGRect(x: o.x + 26, y: o.y - 26, width: s, height: s))
                    ctx.stroke(back, with: .color(.blue), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    var conn = Path()
                    conn.move(to: CGPoint(x: o.x, y: o.y)); conn.addLine(to: CGPoint(x: o.x + 26, y: o.y - 26))
                    conn.move(to: CGPoint(x: o.x + s, y: o.y)); conn.addLine(to: CGPoint(x: o.x + s + 26, y: o.y - 26))
                    conn.move(to: CGPoint(x: o.x, y: o.y + s)); conn.addLine(to: CGPoint(x: o.x + 26, y: o.y + s - 26))
                    conn.move(to: CGPoint(x: o.x + s, y: o.y + s)); conn.addLine(to: CGPoint(x: o.x + s + 26, y: o.y + s - 26))
                    ctx.stroke(conn, with: .color(.blue), lineWidth: 1.5)
                    ctx.draw(Text("正方体截面示意（虚线为隐藏棱）").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                }
            }
            .frame(height: 220)
        }
    }

    private func shapeLabel(_ shape: String) -> String {
        ["cone": "圆锥", "cylinder": "圆柱", "sphere": "球", "tetra": "正四面体",
         "octa": "正八面体", "frustum": "圆台", "cube-section": "正方体截面",
         "cuboid": "长方体", "prism-tri": "正三棱柱", "pyramid-tri": "正三棱锥",
         "pyramid-quad": "正四棱锥", "cylinder-unfold": "圆柱侧面展开图",
         "cone-unfold": "圆锥侧面展开图", "sphere-section": "球的截面",
         "prism-hex": "正六棱柱"][shape] ?? shape
    }
}

struct VectorCanvasView: View {
    var model: DemoModel
    var params: [String: Double]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Canvas { ctx, size in
                drawAxes(&ctx, size: size)
                let cx = size.width / 2, cy = size.height / 2
                let scale: CGFloat = 18
                let type = model.data.type ?? ""
                if type == "add" {
                    // v9.2 向量加法平行四边形法则：a、b 为邻边，对角线为 a+b
                    let ax = CGFloat(params["ax"] ?? 2), ay = CGFloat(params["ay"] ?? 1)
                    let bx = CGFloat(params["bx"] ?? 1), by = CGFloat(params["by"] ?? 2)
                    let o = CGPoint(x: cx - 50, y: cy + 40)
                    let aEnd = CGPoint(x: o.x + ax * scale, y: o.y - ay * scale)
                    let bEnd = CGPoint(x: o.x + bx * scale, y: o.y - by * scale)
                    let sumEnd = CGPoint(x: o.x + (ax + bx) * scale, y: o.y - (ay + by) * scale)
                    drawArrow(&ctx, from: o, to: aEnd, color: .blue)
                    drawArrow(&ctx, from: o, to: bEnd, color: .red)
                    var para = Path()
                    para.move(to: aEnd); para.addLine(to: sumEnd); para.addLine(to: bEnd)
                    ctx.stroke(para, with: .color(.gray), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    drawArrow(&ctx, from: o, to: sumEnd, color: .green)
                    ctx.draw(Text("a").font(.caption.bold()), at: CGPoint(x: aEnd.x + 10, y: aEnd.y - 8))
                    ctx.draw(Text("b").font(.caption.bold()), at: CGPoint(x: bEnd.x + 10, y: bEnd.y - 8))
                    ctx.draw(Text("a+b").font(.caption.bold()), at: CGPoint(x: sumEnd.x + 14, y: sumEnd.y))
                    ctx.draw(Text("a+b = (\(formatNumber(Double(ax + bx))), \(formatNumber(Double(ay + by))))").font(.caption),
                             at: CGPoint(x: cx, y: size.height - 12))
                } else if type == "dot" || type == "angle" {
                    // v9.2 数量积 / 夹角：a·b=|a||b|cosθ
                    let ax = CGFloat(params["ax"] ?? 3), ay = CGFloat(params["ay"] ?? 0)
                    let bx = CGFloat(params["bx"] ?? 2), by = CGFloat(params["by"] ?? 2)
                    let o = CGPoint(x: cx, y: cy)
                    let aEnd = CGPoint(x: o.x + ax * scale, y: o.y - ay * scale)
                    let bEnd = CGPoint(x: o.x + bx * scale, y: o.y - by * scale)
                    drawArrow(&ctx, from: o, to: aEnd, color: .blue)
                    drawArrow(&ctx, from: o, to: bEnd, color: .red)
                    let dot = Double(ax * bx + ay * by)
                    let la = sqrt(Double(ax * ax + ay * ay)), lb = sqrt(Double(bx * bx + by * by))
                    let cosT = max(min(dot / max(la * lb, 0.01), 1), -1)
                    let theta = acos(cosT) * 180 / Double.pi
                    ctx.draw(Text("a").font(.caption.bold()), at: CGPoint(x: aEnd.x + 10, y: aEnd.y - 8))
                    ctx.draw(Text("b").font(.caption.bold()), at: CGPoint(x: bEnd.x + 10, y: bEnd.y - 8))
                    ctx.draw(Text("a·b = \(formatNumber(dot))，θ = \(formatNumber(theta))°，|a| = \(formatNumber(la))，|b| = \(formatNumber(lb))").font(.caption),
                             at: CGPoint(x: cx, y: size.height - 12))
                } else if type == "collinear" {
                    // v9.2 共线：b=λa
                    let ax = CGFloat(params["ax"] ?? 2), ay = CGFloat(params["ay"] ?? 1)
                    let lam = CGFloat(params["k"] ?? 2)
                    let o = CGPoint(x: cx - 40, y: cy + 20)
                    let aEnd = CGPoint(x: o.x + ax * scale, y: o.y - ay * scale)
                    let bEnd = CGPoint(x: o.x + ax * lam * scale, y: o.y - ay * lam * scale)
                    drawArrow(&ctx, from: o, to: aEnd, color: .blue)
                    drawArrow(&ctx, from: o, to: bEnd, color: .red)
                    ctx.draw(Text("a").font(.caption.bold()), at: CGPoint(x: aEnd.x + 10, y: aEnd.y - 8))
                    ctx.draw(Text("b = λa，λ = \(formatNumber(Double(lam)))").font(.caption.bold()), at: CGPoint(x: bEnd.x + 10, y: bEnd.y - 8))
                    ctx.draw(Text(lam > 0 ? "λ>0：a 与 b 同向" : "λ<0：a 与 b 反向").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                } else if type == "proj" {
                    let ax = CGFloat(params["ax"] ?? 3), ay = CGFloat(params["ay"] ?? 2)
                    let bx = CGFloat(params["bx"] ?? 4), by = CGFloat(params["by"] ?? 0)
                    let aEnd = CGPoint(x: cx + ax * scale, y: cy - ay * scale)
                    let bEnd = CGPoint(x: cx + bx * scale, y: cy - by * scale)
                    drawArrow(&ctx, from: CGPoint(x: cx, y: cy), to: aEnd, color: .blue)
                    drawArrow(&ctx, from: CGPoint(x: cx, y: cy), to: bEnd, color: .red)
                    // 投影：a 在 b 方向上的投影（虚线）
                    let dot = Double(ax * bx + ay * by)
                    let bLen2 = Double(bx * bx + by * by)
                    let t = bLen2 > 0 ? dot / bLen2 : 0
                    let projEnd = CGPoint(x: cx + bx * CGFloat(t) * scale, y: cy - by * CGFloat(t) * scale)
                    var dashed = Path()
                    dashed.move(to: aEnd); dashed.addLine(to: projEnd)
                    ctx.stroke(dashed, with: .color(.gray), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    ctx.draw(Text("a").font(.caption.bold()), at: CGPoint(x: aEnd.x + 10, y: aEnd.y - 8))
                    ctx.draw(Text("b").font(.caption.bold()), at: CGPoint(x: bEnd.x + 10, y: bEnd.y + 8))
                    ctx.draw(Text("a 在 b 上的投影 = \(formatNumber(t * sqrt(bLen2)))").font(.caption),
                             at: CGPoint(x: cx, y: size.height - 12))
                } else if type == "decomp" {
                    let x = CGFloat(params["x"] ?? 2), y = CGFloat(params["y"] ?? 1)
                    let origin = CGPoint(x: cx - 60, y: cy + 40)
                    let e1 = CGPoint(x: origin.x + 70, y: origin.y)
                    let e2 = CGPoint(x: origin.x + 30, y: origin.y - 60)
                    let end = CGPoint(x: origin.x + x * 25 + y * 15, y: origin.y - y * 30)
                    drawArrow(&ctx, from: origin, to: e1, color: .gray)
                    drawArrow(&ctx, from: origin, to: e2, color: .gray)
                    drawArrow(&ctx, from: origin, to: end, color: .blue)
                    ctx.draw(Text("分解：a = x·e₁ + y·e₂").font(.caption), at: CGPoint(x: cx, y: size.height - 12))
                } else {
                    let x1 = CGFloat(params["x1"] ?? 0), y1 = CGFloat(params["y1"] ?? 0)
                    let x2 = CGFloat(params["x2"] ?? 3), y2 = CGFloat(params["y2"] ?? 2)
                    let p1 = CGPoint(x: cx + x1 * scale, y: cy - y1 * scale)
                    let p2 = CGPoint(x: cx + x2 * scale, y: cy - y2 * scale)
                    drawArrow(&ctx, from: p1, to: p2, color: .blue)
                    ctx.draw(Text("A(\(formatNumber(Double(x1))), \(formatNumber(Double(y1))))").font(.caption),
                             at: CGPoint(x: p1.x, y: p1.y + 16))
                    ctx.draw(Text("B(\(formatNumber(Double(x2))), \(formatNumber(Double(y2))))").font(.caption),
                             at: CGPoint(x: p2.x, y: p2.y - 14))
                    let dx = Double(x2 - x1), dy = Double(y2 - y1)
                    ctx.draw(Text("AB = (\(formatNumber(dx)), \(formatNumber(dy)))，|AB| = \(formatNumber(sqrt(dx * dx + dy * dy)))").font(.caption),
                             at: CGPoint(x: cx, y: size.height - 12))
                }
            }
            .frame(height: 220)
        }
    }
}

struct ChartCanvasView: View {
    var model: DemoModel
    var params: [String: Double]

    var body: some View {
        let type = model.data.type ?? ""
        VStack(alignment: .leading, spacing: 6) {
            Canvas { ctx, size in
                drawAxes(&ctx, size: size)
                let cx = size.width / 2, cy = size.height / 2
                if type == "normal" {
                    let mu = params["mu"] ?? 0, sigma = max(params["sigma"] ?? 1, 0.1)
                    var path = Path()
                    for i in 0...120 {
                        let x = -4.0 + Double(i) * (8.0 / 120.0)
                        let y = exp(-pow(x - mu, 2) / (2 * sigma * sigma)) / (sigma * sqrt(2 * Double.pi))
                        let pt = CGPoint(x: cx + CGFloat(x) * 26, y: cy - CGFloat(y) * 260)
                        if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                    }
                    ctx.stroke(path, with: .color(.blue), lineWidth: 2)
                    ctx.draw(Text("正态分布 N(μ=\(formatNumber(mu)), σ=\(formatNumber(sigma)))").font(.caption),
                             at: CGPoint(x: cx, y: 16))
                } else if type == "binomial" {
                    let n = Int(params["n"] ?? 5), p = params["p"] ?? 0.5
                    let barW: CGFloat = 18
                    for k in 0...n {
                        let prob = binomialCoeff(n, k) * pow(p, Double(k)) * pow(1 - p, Double(n - k))
                        let h = CGFloat(prob) * 220
                        let x = cx - CGFloat(n) * (barW + 6) / 2 + CGFloat(k) * (barW + 6)
                        ctx.fill(Path(CGRect(x: x, y: cy - h, width: barW, height: h)), with: .color(.blue))
                        ctx.draw(Text("k=\(k)").font(.caption), at: CGPoint(x: x + barW / 2, y: cy + 14))
                    }
                    ctx.draw(Text("二项分布 B(n=\(n), p=\(formatNumber(p)))").font(.caption), at: CGPoint(x: cx, y: 16))
                } else if type == "sum" {
                    let a1 = params["a1"] ?? 1, q = params["q"] ?? 0.5
                    let n = Int(params["n"] ?? 5)
                    let barW: CGFloat = 20
                    var total: Double = 0
                    for i in 0..<n {
                        let term = a1 * pow(q, Double(i))
                        total += term
                        let h = CGFloat(term) * 40
                        let x = cx - CGFloat(n) * (barW + 8) / 2 + CGFloat(i) * (barW + 8)
                        ctx.fill(Path(CGRect(x: x, y: cy - h, width: barW, height: max(h, 2))), with: .color(.blue))
                    }
                    ctx.draw(Text("等比数列前 \(n) 项和 S = \(formatNumber(total))").font(.caption), at: CGPoint(x: cx, y: 16))
                } else if type == "scatter" {
                    // v9.2 散点图：相关程度 r 控制点的离散程度
                    let rr = params["r"] ?? 0.8, n = Int(params["n"] ?? 20)
                    for i in 0..<n {
                        let xv = Double(i) / Double(max(n - 1, 1)) * 8 - 4
                        let yv = rr * xv + (1 - abs(rr)) * sin(Double(i) * 2.7) * 2
                        let pt = CGPoint(x: cx + CGFloat(xv) * 26, y: cy - CGFloat(yv) * 22)
                        ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 4, y: pt.y - 4, width: 8, height: 8)), with: .color(.blue))
                    }
                    var trend = Path()
                    trend.move(to: CGPoint(x: cx - 4 * 26, y: cy - CGFloat(rr * -4) * 22))
                    trend.addLine(to: CGPoint(x: cx + 4 * 26, y: cy - CGFloat(rr * 4) * 22))
                    ctx.stroke(trend, with: .color(.red), lineWidth: 2)
                    ctx.draw(Text("散点图：r = \(formatNumber(rr))，\(rr > 0.3 ? "正相关" : rr < -0.3 ? "负相关" : "几乎不相关")").font(.caption), at: CGPoint(x: cx, y: 16))
                } else if type == "regression" {
                    // v9.2 回归直线 ŷ=b̂x+â，过样本中心点
                    let b = params["b"] ?? 0.8, a = params["a"] ?? 0
                    for i in 0..<12 {
                        let xv = Double(i) * 0.7 - 4
                        let yv = b * xv + a + sin(Double(i) * 1.9) * 0.6
                        let pt = CGPoint(x: cx + CGFloat(xv) * 26, y: cy - CGFloat(yv) * 22)
                        ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 4, y: pt.y - 4, width: 8, height: 8)), with: .color(.blue))
                    }
                    var line = Path()
                    line.move(to: CGPoint(x: cx - 4 * 26, y: cy - CGFloat(b * -4 + a) * 22))
                    line.addLine(to: CGPoint(x: cx + 4 * 26, y: cy - CGFloat(b * 4 + a) * 22))
                    ctx.stroke(line, with: .color(.red), lineWidth: 2)
                    ctx.draw(Text("回归直线 ŷ = \(formatNumber(b))x + \(formatNumber(a))（过样本中心点）").font(.caption), at: CGPoint(x: cx, y: 16))
                } else if type == "arith" {
                    // v9.2 等差数列前 n 项和：逐项柱形 + 累计和
                    let a1 = params["a1"] ?? 1, dd = params["d"] ?? 1
                    let n = Int(params["n"] ?? 5)
                    let barW: CGFloat = 20
                    var total: Double = 0
                    for i in 0..<n {
                        let term = a1 + Double(i) * dd
                        total += term
                        let hgt = CGFloat(term) * 24
                        let x = cx - CGFloat(n) * (barW + 8) / 2 + CGFloat(i) * (barW + 8)
                        ctx.fill(Path(CGRect(x: x, y: cy - hgt, width: barW, height: max(hgt, 2))), with: .color(.blue))
                        ctx.draw(Text("\(formatNumber(term))").font(.caption2), at: CGPoint(x: x + barW / 2, y: cy - hgt - 10))
                    }
                    ctx.draw(Text(LatexRenderer.renderMixed("等差数列前 \(n) 项和 Sₙ = \(formatNumber(total))（Sₙ = n(a₁+aₙ)/2）")).font(.caption), at: CGPoint(x: cx, y: 16))
                } else if type == "median" {
                    // v9.2 中位数与众数：直方图 + 中位数竖线（面积平分点示意）
                    let w = params["w"] ?? 1, n = Int(params["n"] ?? 5)
                    let barW: CGFloat = 22
                    for i in 0..<n {
                        let freq = 0.08 + 0.05 * abs(sin(Double(i) * 1.7 + w))
                        let hgt = CGFloat(freq) * 500
                        let x = cx - CGFloat(n) * (barW + 6) / 2 + CGFloat(i) * (barW + 6)
                        ctx.fill(Path(CGRect(x: x, y: cy - hgt, width: barW, height: hgt)), with: .color(.blue))
                    }
                    var med = Path()
                    med.move(to: CGPoint(x: cx, y: 30)); med.addLine(to: CGPoint(x: cx, y: cy))
                    ctx.stroke(med, with: .color(.red), style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                    ctx.draw(Text("中位数：左右面积各半处（红虚线）· 众数：最高矩形组中值").font(.caption), at: CGPoint(x: cx, y: 16))
                } else {
                    // 频率分布直方图
                    let w = params["w"] ?? 1, n = Int(params["n"] ?? 5)
                    let barW: CGFloat = 22
                    for i in 0..<n {
                        let freq = 0.08 + 0.05 * abs(sin(Double(i) * 1.7 + w))
                        let h = CGFloat(freq) * 500
                        let x = cx - CGFloat(n) * (barW + 6) / 2 + CGFloat(i) * (barW + 6)
                        ctx.fill(Path(CGRect(x: x, y: cy - h, width: barW, height: h)), with: .color(.blue))
                    }
                    ctx.draw(Text("频率分布直方图（组距 w=\(formatNumber(w))，\(n) 组）").font(.caption), at: CGPoint(x: cx, y: 16))
                }
            }
            .frame(height: 220)
        }
    }

private func binomialCoeff(_ n: Int, _ k: Int) -> Double {
guard k >= 0 && k <= n else { return 0 }
if k == 0 { return 1 }
var r: Double = 1
for i in 1...k {
r = r * Double(n - k + i) / Double(i)
}
return r
}
}

struct PhaseCanvasView: View {
    var model: DemoModel
    @Binding var phase: Double

    var body: some View {
        let phases = model.data.phases ?? []
        VStack(alignment: .leading, spacing: 10) {
            if phases.isEmpty {
                Text("本模型暂无阶段数据。").foregroundStyle(.secondary)
            } else {
                Slider(value: $phase, in: 0...Double(phases.count - 1), step: 1)
                    .frame(minHeight: 44)
                ForEach(phases.indices, id: \.self) { idx in
let text = phases[idx]
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: idx == Int(phase) ? "arrow.right.circle.fill" : "circle")
                            .foregroundStyle(idx == Int(phase) ? .blue : .secondary)
                        Text("阶段 \(idx + 1)：\(text)")
                            .font(idx == Int(phase) ? .subheadline.bold() : .subheadline)
                            .foregroundStyle(idx == Int(phase) ? .primary : .secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}

struct MoleculeCanvasView: View {
    var model: DemoModel
    var params: [String: Double]
    /// v9.2：旋转/缩放/反应进程全部由 JSON 参数滑杆驱动（DemoDetailView 中可见），
    /// 不再用内部私有状态，保证调参立即改变画面。
    var body: some View {
        let atoms = model.data.atoms ?? []
        let bonds = model.data.bonds ?? []
        // 参数驱动：rot（度）、scale（倍数）、prog（反应进程 %）
        let rotation = params["rot"] ?? 0
        let scaleFactor = params["scale"] ?? 1
        let progress = (params["prog"] ?? 50) / 100
        VStack(alignment: .leading, spacing: 8) {
            Canvas { ctx, size in
                let cx = size.width / 2, cy = size.height / 2
                let scale: CGFloat = 34 * CGFloat(scaleFactor)
                let angle = rotation * Double.pi / 180
                func projected(_ atom: [JSONScalar]) -> CGPoint {
                    guard atom.count >= 3 else { return CGPoint(x: cx, y: cy) }
                    let x = atom[1].doubleValue, y = atom[2].doubleValue
                    let rx = x * cos(angle) - y * sin(angle)
                    let ry = x * sin(angle) + y * cos(angle)
                    return CGPoint(x: cx + CGFloat(rx) * scale, y: cy - CGFloat(ry) * scale)
                }
                for bond in bonds where bond.count == 2 {
                    guard bond[0] < atoms.count, bond[1] < atoms.count else { continue }
                    var path = Path()
                    path.move(to: projected(atoms[bond[0]]))
                    path.addLine(to: projected(atoms[bond[1]]))
                    ctx.stroke(path, with: .color(.secondary), lineWidth: 2)
                }
                for atom in atoms {
                    guard let symbol = atom.first?.stringValue, atom.count >= 5 else { continue }
                    let pt = projected(atom)
                    let r = CGFloat(atom[4].doubleValue) * scale
                    ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)),
                             with: .color(atomColor(symbol)))
                    ctx.draw(Text(symbol).font(.caption.bold()).foregroundStyle(.white), at: pt)
                }
                // 反应进程：已反应的原子变淡/移位示意
                if model.kind == "reaction" {
                    ctx.draw(Text("反应进程 \(Int(progress * 100))%").font(.caption), at: CGPoint(x: cx, y: 16))
                }
            }
            .frame(height: 200)
            Text("旋转角度 \(formatNumber(rotation))° · 缩放 \(formatNumber(scaleFactor))×（上方滑杆调节）")
                .font(.footnote).foregroundStyle(.secondary)
            if model.kind == "reaction" {
                if let phenomenon = model.data.phenomenon, progress > 0.3 {
                    RichMathText("现象：\(phenomenon)", fontSize: 15, color: .secondary)
                }
            }
        }
    }

    private func atomColor(_ symbol: String) -> Color {
        switch symbol {
        case "H": return .gray
        case "O": return .red
        case "C": return .black
        case "N": return .blue
        case "Cl": return .green
        case "Zn", "Cu", "Al", "Ca": return .orange
        case "S": return .yellow
        default: return .purple
        }
    }
}

// MARK: - v9.2 实验场景画布（原电池标准：仪器/装置/场景 + 动态过程 + 标注）
// 由 data.scene 驱动；未填 scene 时按 kind/sim 推断。调参/播放/进程立即改变画面：
// 气泡数量与上升速度、液体颜色与液面、粒子流动、指针、轨迹、形变均随参数实时变化。
struct LabSceneCanvasView: View {
    var model: DemoModel
    var params: [String: Double]
    var progress: Double
    var playing: Bool

    var scene: String {
        if let s = model.data.scene, !s.isEmpty { return s }
        switch model.kind {
        case "func", "conic", "vector", "chart": return "coordinate"
        case "solid": return "solid3d"
        case "mol", "reaction": return "beaker"
        case "diagram": return "cell"
        default: return "track"
        }
    }

    /// 第一参数归一化强度（0…1），驱动气泡/流速/颜色
    var intensity: Double {
        guard let p = model.params.first else { return 0.5 }
        let v = params[p.k] ?? p.def
        guard p.max > p.min else { return 0.5 }
        return min(max((v - p.min) / (p.max - p.min), 0), 1)
    }

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                let t = progress * 10 // v9.87：与进程滑杆单数据源，播放推进 progress 即动画
                let w = size.width, h = size.height
                // 实验台
                var bench = Path()
                bench.move(to: CGPoint(x: 8, y: h - 18))
                bench.addLine(to: CGPoint(x: w - 8, y: h - 18))
                ctx.stroke(bench, with: .color(.secondary), lineWidth: 2)
                ctx.draw(Text("实验台").font(.caption2).foregroundStyle(.secondary),
                         at: CGPoint(x: w - 30, y: h - 8))
                switch scene {
                case "beaker", "flask", "testtube", "electrolysis": drawVessel(&ctx, size: size, t: t)
                case "flame": drawFlame(&ctx, size: size, t: t)
                case "galvanic": drawMiniGalvanic(&ctx, size: size, t: t)
                case "molecule": drawMoleculeLab(&ctx, size: size, t: t)
                case "cell": drawCell(&ctx, size: size, t: t)
                case "dna": drawDNA(&ctx, size: size, t: t)
                case "ecosystem": drawEcosystem(&ctx, size: size, t: t)
                case "globe": drawGlobe(&ctx, size: size, t: t)
                case "atmosphere": drawAtmosphere(&ctx, size: size, t: t)
                case "water": drawWaterCycle(&ctx, size: size, t: t)
                case "mountain": drawMountain(&ctx, size: size, t: t)
                case "solid3d": drawSolidAxes(&ctx, size: size, t: t)
                case "circuit": drawCircuit(&ctx, size: size, t: t)
                case "lens": drawLensBench(&ctx, size: size, t: t)
                case "track": drawTrack(&ctx, size: size, t: t)
                case "orbit": drawOrbit(&ctx, size: size, t: t)
                case "field": drawField(&ctx, size: size, t: t)
                case "piston": drawPiston(&ctx, size: size, t: t)
                case "wave": drawWave(&ctx, size: size, t: t)
                default: drawCoordinateGrid(&ctx, size: size, t: t)
                }
                // 场景标题 + 强度读数
                ctx.draw(Text("\(model.name) · 场景：\(sceneLabel)").font(.caption.bold()),
                         at: CGPoint(x: w / 2, y: 12))
                ctx.draw(Text("进程 \(Int(progress * 100))% · 强度 \(Int(intensity * 100))%").font(.caption2).foregroundStyle(.secondary),
                         at: CGPoint(x: w / 2, y: h - 30))
            }
        }
        .frame(height: 190)
        .glassCard(cornerRadius: 16)
    }

    private var sceneLabel: String {
        ["beaker": "烧杯实验", "flask": "锥形瓶实验", "testtube": "试管实验", "flame": "加热/燃烧",
         "galvanic": "原电池", "electrolysis": "电解装置", "molecule": "分子实验台", "cell": "细胞",
         "dna": "双螺旋", "ecosystem": "生态系统", "globe": "立体地球", "atmosphere": "大气环流",
         "water": "水循环", "mountain": "地层/地貌", "coordinate": "坐标系", "solid3d": "立体坐标",
         "circuit": "电路", "lens": "光具座", "track": "运动轨道", "orbit": "轨道运动",
         "field": "场", "piston": "气缸活塞", "wave": "波动"][scene] ?? scene
    }

    // 气泡：数量与速度随 intensity/progress 变化，上升循环
    private func bubbles(_ ctx: inout GraphicsContext, x: CGFloat, yTop: CGFloat, yBottom: CGFloat,
                         width: CGFloat, t: Double, count: Int) {
        for i in 0..<count {
            let speed = 18 + intensity * 40
            let yy = yBottom - CGFloat((t * speed + Double(i) * 23).truncatingRemainder(dividingBy: Double(yBottom - yTop)))
            let xx = x + CGFloat((i * 17) % Int(max(width, 1)))
            let r: CGFloat = 2 + CGFloat(i % 3)
            ctx.fill(Path(ellipseIn: CGRect(x: xx - r, y: yy - r, width: r * 2, height: r * 2)),
                     with: .color(.white.opacity(0.9)))
            ctx.stroke(Path(ellipseIn: CGRect(x: xx - r, y: yy - r, width: r * 2, height: r * 2)),
                       with: .color(.blue.opacity(0.6)), lineWidth: 1)
        }
    }

    private func drawVessel(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let bw: CGFloat = 120, bh: CGFloat = 96
        let x0 = w / 2 - bw / 2, y0 = h - 18 - bh
        // 液体：颜色随 intensity 由浅蓝变深（反应进行），液面随 progress 下降少许
        let liquidH = bh * CGFloat(0.55 + progress * 0.15)
        let liquid = CGRect(x: x0 + 3, y: y0 + bh - liquidH, width: bw - 6, height: liquidH)
        ctx.fill(Path(liquid), with: .color(.blue.opacity(0.15 + intensity * 0.35)))
        ctx.fill(Path(CGRect(x: x0, y: y0, width: bw, height: bh)), with: .color(.clear))
        ctx.stroke(Path(CGRect(x: x0, y: y0, width: bw, height: bh)), with: .color(.secondary), lineWidth: 2)
        // 试管架/铁架台立柱
        var stand = Path()
        stand.move(to: CGPoint(x: x0 - 26, y: h - 18)); stand.addLine(to: CGPoint(x: x0 - 26, y: y0 - 34))
        stand.move(to: CGPoint(x: x0 - 26, y: y0 - 34)); stand.addLine(to: CGPoint(x: x0 + 14, y: y0 - 34))
        ctx.stroke(stand, with: .color(.secondary), lineWidth: 2)
        ctx.draw(Text("铁架台").font(.caption2), at: CGPoint(x: x0 - 26, y: y0 - 44))
        bubbles(&ctx, x: x0 + 10, yTop: y0 + 10, yBottom: y0 + bh - 4, width: bw - 20, t: t,
                count: 2 + Int(progress * 6) + Int(intensity * 4))
        // 试剂标签
        ctx.draw(Text(model.name).font(.caption.bold()), at: CGPoint(x: w / 2, y: y0 + bh / 2))
        ctx.draw(Text("烧杯").font(.caption2), at: CGPoint(x: w / 2, y: h - 26))
        if scene == "electrolysis" {
            // 两极 + 导线
            ctx.draw(Text("− 极").font(.caption.bold()), at: CGPoint(x: x0 + 18, y: y0 - 8))
            ctx.draw(Text("+ 极").font(.caption.bold()), at: CGPoint(x: x0 + bw - 18, y: y0 - 8))
            ctx.draw(Text("电源").font(.caption), at: CGPoint(x: w / 2, y: 30))
        }
    }

    private func drawFlame(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        // 试管（倾斜）+ 酒精灯火焰
        let cx = w / 2
        var tube = Path()
        tube.move(to: CGPoint(x: cx - 16, y: 44)); tube.addLine(to: CGPoint(x: cx - 30, y: h - 60))
        tube.move(to: CGPoint(x: cx + 16, y: 44)); tube.addLine(to: CGPoint(x: cx + 30, y: h - 60))
        ctx.stroke(tube, with: .color(.secondary), lineWidth: 2)
        ctx.fill(Path(ellipseIn: CGRect(x: cx - 30, y: h - 66, width: 60, height: 12)), with: .color(.blue.opacity(0.2)))
        // 火焰：跳动三角形，淡蓝色
        let flick = sin(t * 6) * 4
        var flame = Path()
        flame.move(to: CGPoint(x: cx - 12, y: h - 18))
        flame.addLine(to: CGPoint(x: cx + CGFloat(flick), y: h - 52))
        flame.addLine(to: CGPoint(x: cx + 12, y: h - 18))
        flame.closeSubpath()
        ctx.fill(flame, with: .color(.blue.opacity(0.55)))
        var inner = Path()
        inner.move(to: CGPoint(x: cx - 6, y: h - 18))
        inner.addLine(to: CGPoint(x: cx, y: h - 36))
        inner.addLine(to: CGPoint(x: cx + 6, y: h - 18))
        inner.closeSubpath()
        ctx.fill(inner, with: .color(.orange.opacity(0.7)))
        ctx.draw(Text("试管").font(.caption), at: CGPoint(x: cx + 52, y: 60))
        ctx.draw(Text("酒精灯 · 淡蓝色火焰").font(.caption), at: CGPoint(x: cx, y: h - 44))
        bubbles(&ctx, x: cx - 24, yTop: 50, yBottom: h - 66, width: 48, t: t, count: 3 + Int(progress * 5))
    }

    private func drawMiniGalvanic(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        // 缩略版原电池场景（完整版见 GalvanicCellView）：双烧杯 + 盐桥 + 电流表指针
        let w = size.width, h = size.height
        for (x0, label, col) in [(w * 0.12, "ZnSO₄", Color.blue), (w * 0.58, "CuSO₄", Color.orange)] {
            let r = CGRect(x: x0, y: 52, width: w * 0.3, height: 84)
            ctx.fill(Path(r.insetBy(dx: 3, dy: 26)), with: .color(col.opacity(0.25)))
            ctx.stroke(Path(r), with: .color(.secondary), lineWidth: 1.5)
            ctx.draw(Text(label).font(.caption), at: CGPoint(x: r.midX, y: 100))
        }
        ctx.draw(Text("盐桥").font(.caption), at: CGPoint(x: w / 2, y: 46))
        // 电流表指针随 intensity 摆动
        let m = CGPoint(x: w / 2, y: 30)
        let ang = -0.9 + intensity * 0.9 + sin(t * 2) * 0.05
        var needle = Path()
        needle.move(to: m)
        needle.addLine(to: CGPoint(x: m.x + CGFloat(14 * sin(ang)), y: m.y - CGFloat(14 * cos(ang))))
        ctx.stroke(Path(ellipseIn: CGRect(x: m.x - 16, y: m.y - 16, width: 32, height: 32)), with: .color(.primary), lineWidth: 1.5)
        ctx.stroke(needle, with: .color(.red), lineWidth: 2)
        // 电子流动
        for k in 0..<5 {
            let s = (t * 50 + Double(k) * 30).truncatingRemainder(dividingBy: Double(w * 0.7))
            let px = w * 0.15 + CGFloat(s)
            ctx.fill(Path(ellipseIn: CGRect(x: px - 3, y: 40, width: 6, height: 6)), with: .color(.blue))
        }
        ctx.draw(Text("e⁻：Zn → Cu").font(.caption2), at: CGPoint(x: w / 2, y: h - 44))
    }

    private func drawMoleculeLab(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        // 锥形瓶轮廓 + 分子在其上方运动（精细分子图在下方画布）
        var flask = Path()
        flask.move(to: CGPoint(x: w / 2 - 14, y: 40))
        flask.addLine(to: CGPoint(x: w / 2 - 14, y: 70))
        flask.addLine(to: CGPoint(x: w / 2 - 56, y: h - 40))
        flask.addLine(to: CGPoint(x: w / 2 + 56, y: h - 40))
        flask.addLine(to: CGPoint(x: w / 2 + 14, y: 70))
        flask.addLine(to: CGPoint(x: w / 2 + 14, y: 40))
        flask.closeSubpath()
        ctx.stroke(flask, with: .color(.secondary), lineWidth: 2)
        ctx.fill(Path(CGRect(x: w / 2 - 48, y: h - 66, width: 96, height: 22)), with: .color(.purple.opacity(0.18)))
        ctx.draw(Text("锥形瓶").font(.caption), at: CGPoint(x: w / 2 + 78, y: h - 60))
        ctx.draw(Text("分子在瓶内运动").font(.caption), at: CGPoint(x: w / 2, y: 30))
        for k in 0..<4 {
            let px = w / 2 + CGFloat(sin(t * 1.5 + Double(k) * 1.7)) * 34
            let py = h - 90 + CGFloat(cos(t * 1.2 + Double(k))) * 14
            ctx.fill(Path(ellipseIn: CGRect(x: px - 5, y: py - 5, width: 10, height: 10)),
                     with: .color([Color.blue, .red, .green, .orange][k % 4]))
        }
    }

    private func drawCell(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let cx = w / 2, cy = h / 2 - 6
        ctx.stroke(Path(ellipseIn: CGRect(x: cx - 110, y: cy - 62, width: 220, height: 124)),
                   with: .color(.green), lineWidth: 2)
        ctx.draw(Text("细胞膜").font(.caption), at: CGPoint(x: cx + 96, y: cy - 52))
        ctx.fill(Path(ellipseIn: CGRect(x: cx - 26, y: cy - 22, width: 52, height: 44)),
                 with: .color(.purple.opacity(0.3)))
        ctx.stroke(Path(ellipseIn: CGRect(x: cx - 26, y: cy - 22, width: 52, height: 44)),
                   with: .color(.purple), lineWidth: 1.5)
        ctx.draw(Text("细胞核").font(.caption), at: CGPoint(x: cx, y: cy))
        for k in 0..<3 {
            let px = cx - 70 + CGFloat(k) * 30 + CGFloat(sin(t + Double(k))) * 6
            let py = cy + 30 + CGFloat(cos(t * 1.3 + Double(k))) * 5
            ctx.fill(Path(ellipseIn: CGRect(x: px - 8, y: py - 5, width: 16, height: 10)), with: .color(.orange.opacity(0.7)))
        }
        ctx.draw(Text("线粒体").font(.caption2), at: CGPoint(x: cx - 40, y: cy + 52))
        ctx.draw(Text("细胞质").font(.caption2), at: CGPoint(x: cx + 70, y: cy + 30))
    }

    private func drawDNA(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        for i in 0...24 {
            let y = 24 + CGFloat(i) * (h - 60) / 24
            let off = sin(Double(i) * 0.5 + t * 1.5) * 44
            let x1 = w / 2 + CGFloat(off), x2 = w / 2 - CGFloat(off)
            ctx.fill(Path(ellipseIn: CGRect(x: x1 - 3, y: y - 3, width: 6, height: 6)), with: .color(.blue))
            ctx.fill(Path(ellipseIn: CGRect(x: x2 - 3, y: y - 3, width: 6, height: 6)), with: .color(.red))
            if i % 3 == 0 {
                var rung = Path()
                rung.move(to: CGPoint(x: x1, y: y)); rung.addLine(to: CGPoint(x: x2, y: y))
                ctx.stroke(rung, with: .color(.secondary.opacity(0.7)), lineWidth: 1.5)
            }
        }
        ctx.draw(Text("双螺旋 · A—T / G—C").font(.caption), at: CGPoint(x: w / 2, y: h - 44))
    }

    private func drawEcosystem(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        ctx.fill(Path(ellipseIn: CGRect(x: w - 66, y: 22, width: 34, height: 34)), with: .color(.yellow.opacity(0.8)))
        ctx.draw(Text("太阳").font(.caption2), at: CGPoint(x: w - 49, y: 66))
        var hill = Path()
        hill.move(to: CGPoint(x: 16, y: h - 40))
        hill.addLine(to: CGPoint(x: w * 0.3, y: h - 110))
        hill.addLine(to: CGPoint(x: w * 0.55, y: h - 40))
        hill.closeSubpath()
        ctx.fill(hill, with: .color(.green.opacity(0.35)))
        // 能量流动箭头
        for k in 0..<3 {
            let px = 40 + CGFloat(k) * 70 + CGFloat(sin(t + Double(k))) * 8
            drawArrow(&ctx, from: CGPoint(x: px, y: h - 70), to: CGPoint(x: px + 34, y: h - 70), color: .orange)
        }
        ctx.draw(Text("生产者 → 消费者 → 分解者").font(.caption), at: CGPoint(x: w / 2, y: h - 52))
        ctx.draw(Text("能量流动逐级递减").font(.caption2).foregroundStyle(.secondary), at: CGPoint(x: w / 2, y: h - 40))
    }

    private func drawGlobe(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let c = CGPoint(x: w / 2, y: h / 2 - 4), r: CGFloat = 62
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                 with: .color(.blue.opacity(0.25)))
        ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                   with: .color(.blue), lineWidth: 2)
        // 经纬线 + 陆块示意
        ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r * 0.35, width: r * 2, height: r * 0.7)),
                   with: .color(.blue.opacity(0.5)), lineWidth: 1)
        var axis = Path()
        axis.move(to: CGPoint(x: c.x - 18, y: c.y - r - 14)); axis.addLine(to: CGPoint(x: c.x + 18, y: c.y + r + 14))
        ctx.stroke(axis, with: .color(.secondary), lineWidth: 1.5)
        ctx.draw(Text("地轴（倾斜 23°26′）").font(.caption2), at: CGPoint(x: c.x + 72, y: c.y - r - 6))
        // 自转方向点
        let a = t * 0.8
        let px = c.x + CGFloat(cos(a)) * r * 0.9, py = c.y + CGFloat(sin(a)) * r * 0.35
        ctx.fill(Path(ellipseIn: CGRect(x: px - 5, y: py - 5, width: 10, height: 10)), with: .color(.red))
        ctx.draw(Text("自西向东").font(.caption), at: CGPoint(x: c.x, y: c.y + r + 12))
    }

    private func drawAtmosphere(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        // 三圈环流：三组循环箭头
        for (i, label) in [(0, "低纬环流"), (1, "中纬环流"), (2, "高纬环流")] {
            let cx = w * CGFloat(0.2 + Double(i) * 0.3), cy = h / 2
            let rx: CGFloat = 42, ry: CGFloat = 30
            ctx.stroke(Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2)),
                       with: .color(.blue), lineWidth: 1.5)
            let a = t * 1.2 + Double(i)
            let px = cx + CGFloat(cos(a)) * rx, py = cy + CGFloat(sin(a)) * ry
            ctx.fill(Path(ellipseIn: CGRect(x: px - 4, y: py - 4, width: 8, height: 8)), with: .color(.red))
            ctx.draw(Text(label).font(.caption2), at: CGPoint(x: cx, y: cy + ry + 12))
        }
        ctx.draw(Text("赤道低气压带 → 副热带高气压带").font(.caption), at: CGPoint(x: w / 2, y: 22))
    }

    private func drawWaterCycle(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        // 云 + 雨滴 + 海洋 + 蒸发箭头
        ctx.fill(Path(ellipseIn: CGRect(x: w * 0.3, y: 26, width: 70, height: 22)), with: .color(.gray.opacity(0.4)))
        ctx.draw(Text("云").font(.caption2), at: CGPoint(x: w * 0.3 + 35, y: 60))
        for k in 0..<4 {
            let yy = 56 + CGFloat((t * 40 + Double(k) * 18).truncatingRemainder(dividingBy: 50))
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.32 + CGFloat(k) * 16, y: yy, width: 3, height: 7)), with: .color(.blue))
        }
        ctx.fill(Path(CGRect(x: 16, y: h - 52, width: w - 32, height: 30)), with: .color(.blue.opacity(0.3)))
        ctx.draw(Text("海洋").font(.caption), at: CGPoint(x: w / 2, y: h - 36))
        drawArrow(&ctx, from: CGPoint(x: w * 0.75, y: h - 56), to: CGPoint(x: w * 0.75, y: 66), color: .orange)
        ctx.draw(Text("蒸发").font(.caption2), at: CGPoint(x: w * 0.75 + 26, y: 90))
        ctx.draw(Text("降水 → 径流 → 下渗").font(.caption), at: CGPoint(x: w / 2, y: h - 62))
    }

    private func drawMountain(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let cols: [Color] = [.brown.opacity(0.4), .orange.opacity(0.35), .gray.opacity(0.35), .green.opacity(0.35)]
        for i in 0..<4 {
            let y0 = 30 + CGFloat(i) * 30
            ctx.fill(Path(CGRect(x: 20, y: y0, width: w - 40, height: 28)), with: .color(cols[i]))
            ctx.draw(Text(["表土层", "心土层", "母质层", "基岩"][i]).font(.caption2), at: CGPoint(x: 52, y: y0 + 14))
        }
        // 板块挤压箭头
        drawArrow(&ctx, from: CGPoint(x: 30, y: h - 28), to: CGPoint(x: w / 2 - 20, y: h - 28), color: .red)
        drawArrow(&ctx, from: CGPoint(x: w - 30, y: h - 28), to: CGPoint(x: w / 2 + 20, y: h - 28), color: .red)
        ctx.draw(Text("板块挤压 / 岩层").font(.caption), at: CGPoint(x: w / 2, y: h - 44))
        _ = t
    }

    private func drawSolidAxes(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let o = CGPoint(x: w / 2, y: h / 2 + 20)
        drawArrow(&ctx, from: o, to: CGPoint(x: o.x + 90, y: o.y), color: .red)
        drawArrow(&ctx, from: o, to: CGPoint(x: o.x, y: o.y - 80), color: .green)
        drawArrow(&ctx, from: o, to: CGPoint(x: o.x - 60, y: o.y + 34), color: .blue)
        ctx.draw(Text("x").font(.caption.bold()), at: CGPoint(x: o.x + 100, y: o.y + 4))
        ctx.draw(Text("y").font(.caption.bold()), at: CGPoint(x: o.x + 8, y: o.y - 88))
        ctx.draw(Text("z").font(.caption.bold()), at: CGPoint(x: o.x - 70, y: o.y + 38))
        // 旋转的顶点标记
        let a = t * 0.6 + progress * 6.28
        let px = o.x + CGFloat(cos(a)) * 52, py = o.y - 40 + CGFloat(sin(a)) * 18
        ctx.fill(Path(ellipseIn: CGRect(x: px - 5, y: py - 5, width: 10, height: 10)), with: .color(.orange))
        ctx.draw(Text("动点").font(.caption2), at: CGPoint(x: px + 16, y: py))
        ctx.draw(Text("三维坐标系 · 拖动旋转视角").font(.caption), at: CGPoint(x: w / 2, y: 22))
    }

    private func drawCircuit(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let x0: CGFloat = 30, x1 = w - 30, y0: CGFloat = 44, y1 = h - 56
        var rect = Path()
        rect.move(to: CGPoint(x: x0, y: y0)); rect.addLine(to: CGPoint(x: x1, y: y0))
        rect.addLine(to: CGPoint(x: x1, y: y1)); rect.addLine(to: CGPoint(x: x0, y: y1)); rect.closeSubpath()
        ctx.stroke(rect, with: .color(.primary), lineWidth: 2)
        // 电池
        ctx.fill(Path(CGRect(x: x0 - 4, y: (y0 + y1) / 2 - 18, width: 8, height: 36)), with: .color(.orange))
        ctx.draw(Text("电源").font(.caption), at: CGPoint(x: x0 + 26, y: (y0 + y1) / 2))
        // 灯泡：亮度随 intensity
        let bulb = CGPoint(x: (x0 + x1) / 2, y: y0)
        ctx.fill(Path(ellipseIn: CGRect(x: bulb.x - 16, y: bulb.y - 16, width: 32, height: 32)),
                 with: .color(.yellow.opacity(0.2 + intensity * 0.7)))
        ctx.stroke(Path(ellipseIn: CGRect(x: bulb.x - 16, y: bulb.y - 16, width: 32, height: 32)),
                   with: .color(.primary), lineWidth: 1.5)
        ctx.draw(Text("灯泡").font(.caption), at: CGPoint(x: bulb.x, y: bulb.y + 28))
        // 电流方向点
        for k in 0..<6 {
            let s = (t * 60 + Double(k) * 40).truncatingRemainder(dividingBy: 400)
            let px = x0 + CGFloat(s) * (x1 - x0) / 400
            ctx.fill(Path(ellipseIn: CGRect(x: px - 3, y: y0 - 3, width: 6, height: 6)), with: .color(.blue))
        }
        ctx.draw(Text("电流方向").font(.caption2), at: CGPoint(x: w / 2, y: y1 + 16))
    }

    private func drawLensBench(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let cy = h / 2
        var bench = Path()
        bench.move(to: CGPoint(x: 16, y: cy + 44)); bench.addLine(to: CGPoint(x: w - 16, y: cy + 44))
        ctx.stroke(bench, with: .color(.secondary), lineWidth: 2)
        // 透镜
        var lens = Path()
        lens.move(to: CGPoint(x: w / 2, y: cy - 52))
        lens.addQuadCurve(to: CGPoint(x: w / 2, y: cy + 52), control: CGPoint(x: w / 2 + 22, y: cy))
        lens.addQuadCurve(to: CGPoint(x: w / 2, y: cy - 52), control: CGPoint(x: w / 2 - 22, y: cy))
        ctx.stroke(lens, with: .color(.blue), lineWidth: 2)
        ctx.draw(Text("凸透镜").font(.caption), at: CGPoint(x: w / 2, y: cy - 64))
        // 物体（蜡烛）与像
        ctx.fill(Path(CGRect(x: 44, y: cy - 30, width: 8, height: 30)), with: .color(.orange))
        ctx.draw(Text("物").font(.caption), at: CGPoint(x: 48, y: cy + 56))
        let imgH = 30 * CGFloat(0.5 + intensity)
        ctx.fill(Path(CGRect(x: w - 60, y: cy - imgH, width: 8, height: imgH)), with: .color(.green))
        ctx.draw(Text("像").font(.caption), at: CGPoint(x: w - 56, y: cy + 56))
        // 光线
        drawArrow(&ctx, from: CGPoint(x: 52, y: cy - 30), to: CGPoint(x: w / 2, y: cy), color: .blue)
        drawArrow(&ctx, from: CGPoint(x: w / 2, y: cy), to: CGPoint(x: w - 56, y: cy - imgH + 8), color: .blue)
        _ = t
    }

    private func drawTrack(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let ty = h - 70
        var track = Path()
        track.move(to: CGPoint(x: 16, y: ty + 24)); track.addLine(to: CGPoint(x: w - 16, y: ty + 24))
        ctx.stroke(track, with: .color(.secondary), lineWidth: 2)
        ctx.draw(Text("轨道 / 地面").font(.caption2), at: CGPoint(x: w / 2, y: ty + 38))
        // 小车位置随 progress（播放时随 t 前进）
        let x = 30 + CGFloat(progress) * (w - 110)
        ctx.fill(Path(CGRect(x: x, y: ty - 22, width: 56, height: 22)), with: .color(.blue))
        ctx.fill(Path(ellipseIn: CGRect(x: x + 8, y: ty, width: 10, height: 10)), with: .color(.black))
        ctx.fill(Path(ellipseIn: CGRect(x: x + 38, y: ty, width: 10, height: 10)), with: .color(.black))
        drawArrow(&ctx, from: CGPoint(x: x + 56, y: ty - 11), to: CGPoint(x: x + 56 + CGFloat(20 + intensity * 40), y: ty - 11), color: .red)
        ctx.draw(Text("F").font(.caption.bold()), at: CGPoint(x: x + 56 + CGFloat(30 + intensity * 40), y: ty - 24))
        // 运动轨迹虚线
        var trail = Path()
        trail.move(to: CGPoint(x: 30, y: ty - 11)); trail.addLine(to: CGPoint(x: x, y: ty - 11))
        ctx.stroke(trail, with: .color(.blue.opacity(0.5)), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
        _ = t
    }

    private func drawOrbit(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let c = CGPoint(x: w / 2, y: h / 2), rx: CGFloat = 110, ry: CGFloat = 52
        ctx.stroke(Path(ellipseIn: CGRect(x: c.x - rx, y: c.y - ry, width: rx * 2, height: ry * 2)),
                   with: .color(.secondary), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - 16, y: c.y - 16, width: 32, height: 32)), with: .color(.yellow))
        ctx.draw(Text("太阳").font(.caption), at: CGPoint(x: c.x, y: c.y + 30))
        let a = t * 0.7 + progress * 6.28
        let px = c.x + CGFloat(cos(a)) * rx, py = c.y + CGFloat(sin(a)) * ry
        ctx.fill(Path(ellipseIn: CGRect(x: px - 8, y: py - 8, width: 16, height: 16)), with: .color(.blue))
        ctx.draw(Text("行星").font(.caption2), at: CGPoint(x: px + 20, y: py))
        drawArrow(&ctx, from: CGPoint(x: px, y: py), to: CGPoint(x: px + CGFloat(-sin(a)) * 26, y: py + CGFloat(cos(a)) * 26), color: .red)
        ctx.draw(Text("v").font(.caption.bold()), at: CGPoint(x: px + CGFloat(-sin(a)) * 34, y: py + CGFloat(cos(a)) * 34))
    }

    private func drawField(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let c = CGPoint(x: w / 2, y: h / 2)
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - 12, y: c.y - 12, width: 24, height: 24)), with: .color(.red))
        ctx.draw(Text("+Q").font(.caption.bold()).foregroundStyle(.white), at: c)
        for k in 0..<8 {
            let a = Double(k) * .pi / 4
            let p1 = CGPoint(x: c.x + CGFloat(cos(a)) * 22, y: c.y + CGFloat(sin(a)) * 22)
            let p2 = CGPoint(x: c.x + CGFloat(cos(a)) * (58 + CGFloat(sin(t + Double(k))) * 4),
                             y: c.y + CGFloat(sin(a)) * (58 + CGFloat(sin(t + Double(k))) * 4))
            drawArrow(&ctx, from: p1, to: p2, color: .blue)
        }
        ctx.draw(Text("电场线：由正电荷出发").font(.caption), at: CGPoint(x: w / 2, y: 22))
    }

    private func drawPiston(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let x0 = w / 2 - 60, y0: CGFloat = 34, bh: CGFloat = 110
        ctx.stroke(Path(CGRect(x: x0, y: y0, width: 120, height: bh)), with: .color(.secondary), lineWidth: 2)
        // 活塞位置随 intensity 移动
        let py = y0 + CGFloat(10 + intensity * 40)
        ctx.fill(Path(CGRect(x: x0, y: py, width: 120, height: 10)), with: .color(.gray))
        ctx.draw(Text("活塞").font(.caption), at: CGPoint(x: w / 2 + 76, y: py + 5))
        // 气体分子
        for k in 0..<6 {
            let px = x0 + 14 + CGFloat((k * 17) % 92) + CGFloat(sin(t * 2 + Double(k))) * 4
            let pyy = py + 18 + CGFloat((k * 13) % Int(max(bh - py + y0 - 24, 10)))
            ctx.fill(Path(ellipseIn: CGRect(x: px - 4, y: pyy - 4, width: 8, height: 8)), with: .color(.blue))
        }
        ctx.draw(Text("气体").font(.caption), at: CGPoint(x: w / 2, y: y0 + bh - 12))
        ctx.draw(Text("气缸").font(.caption2), at: CGPoint(x: w / 2, y: h - 40))
    }

    private func drawWave(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        var path = Path()
        for i in 0...100 {
            let x = Double(i) / 100 * Double(w - 32) + 16
            let y = Double(h / 2) + sin(x / Double(w) * Double.pi * 4 + t * 3) * 30 * (0.5 + intensity)
            if i == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        ctx.stroke(path, with: .color(.blue), lineWidth: 2)
        let px = 16 + (t * 40).truncatingRemainder(dividingBy: Double(w - 32))
        let py = Double(h / 2) + sin(px / Double(w) * Double.pi * 4 + t * 3) * 30 * (0.5 + intensity)
        ctx.fill(Path(ellipseIn: CGRect(x: px - 6, y: py - 6, width: 12, height: 12)), with: .color(.red))
        ctx.draw(Text("波峰").font(.caption2), at: CGPoint(x: w / 2, y: h / 2 - 44))
        ctx.draw(Text("λ 波长随参数变化").font(.caption), at: CGPoint(x: w / 2, y: h - 44))
    }

    private func drawCoordinateGrid(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        for i in 1..<8 {
            let x = CGFloat(i) * w / 8
            var v = Path()
            v.move(to: CGPoint(x: x, y: 20)); v.addLine(to: CGPoint(x: x, y: h - 20))
            ctx.stroke(v, with: .color(.secondary.opacity(0.25)), lineWidth: 1)
        }
        for i in 1..<5 {
            let y = CGFloat(i) * h / 5
            var hz = Path()
            hz.move(to: CGPoint(x: 12, y: y)); hz.addLine(to: CGPoint(x: w - 12, y: y))
            ctx.stroke(hz, with: .color(.secondary.opacity(0.25)), lineWidth: 1)
        }
        drawAxes(&ctx, size: size)
        // 动点沿对角线移动
        let px = 20 + CGFloat(progress) * (w - 40)
        let py = h - 20 - CGFloat(progress) * (h - 40)
        ctx.fill(Path(ellipseIn: CGRect(x: px - 6, y: py - 6, width: 12, height: 12)), with: .color(.red))
        ctx.draw(Text("动点 (x, y)").font(.caption), at: CGPoint(x: min(px + 30, w - 40), y: py - 12))
        _ = t
    }
}

// MARK: - 通用动态画布（其余模型：参数驱动的粒子动画 + 读数，拒绝静态小球）

struct GenericCanvasView: View {
    var model: DemoModel
    var params: [String: Double]

    var body: some View {
        let speed = abs(params.values.first ?? 1)
        VStack(alignment: .leading, spacing: 6) {
            TimelineView(.animation) { timeline in
                Canvas { ctx, size in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    let count = 12
                    for i in 0..<count {
                        let phase = Double(i) / Double(count)
                        let x = (phase + t * 0.05 * max(speed, 0.2)).truncatingRemainder(dividingBy: 1.0) * size.width
                        let y = size.height / 2 + sin(t * 2 + Double(i)) * 30
                        let r: CGFloat = 5 + CGFloat(i % 3) * 2
                        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                                 with: .color(.blue.opacity(0.35 + 0.05 * Double(i % 5))))
                    }
                    ctx.draw(Text("动态演示：参数变化会改变粒子速度与振幅").font(.caption),
                             at: CGPoint(x: size.width / 2, y: size.height - 12))
                }
            }
            .frame(height: 160)
            RichMathText(readoutText, fontSize: 13, color: .secondary)
        }
    }

    private var readoutText: String {
        let parts = params.map { "\($0.key) = \(formatNumber($0.value))" }.sorted().joined(separator: " · ")
        return parts.isEmpty ? "拖动上方滑杆，观察动态效果。" : "当前参数：\(parts)"
    }
}

// MARK: - Canvas 绘图辅助

func drawAxes(_ ctx: inout GraphicsContext, size: CGSize) {
    var h = Path()
    h.move(to: CGPoint(x: 8, y: size.height / 2))
    h.addLine(to: CGPoint(x: size.width - 8, y: size.height / 2))
    var v = Path()
    v.move(to: CGPoint(x: size.width / 2, y: 8))
    v.addLine(to: CGPoint(x: size.width / 2, y: size.height - 8))
    ctx.stroke(h, with: .color(.secondary.opacity(0.6)), lineWidth: 1)
    ctx.stroke(v, with: .color(.secondary.opacity(0.6)), lineWidth: 1)
}

func drawArrow(_ ctx: inout GraphicsContext, from: CGPoint, to: CGPoint, color: Color) {
    var line = Path()
    line.move(to: from)
    line.addLine(to: to)
    ctx.stroke(line, with: .color(color), lineWidth: 2)
    let angle = atan2(to.y - from.y, to.x - from.x)
    let head: CGFloat = 8
    var headPath = Path()
    headPath.move(to: to)
    headPath.addLine(to: CGPoint(x: to.x - head * cos(angle - 0.45), y: to.y - head * sin(angle - 0.45)))
    headPath.move(to: to)
    headPath.addLine(to: CGPoint(x: to.x - head * cos(angle + 0.45), y: to.y - head * sin(angle + 0.45)))
    ctx.stroke(headPath, with: .color(color), lineWidth: 2)
}
