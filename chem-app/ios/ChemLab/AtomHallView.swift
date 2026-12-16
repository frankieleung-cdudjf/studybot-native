import SwiftUI

// MARK: - 原子结构展厅（周期表扩充功能，原创实现）
//
// 入口：周期表页「原子结构展厅」按钮 / 元素详情「在展厅中打开」。
// 渲染选型：SwiftUI Canvas 自绘（点云/轨道环/等距柱体），不复用 SceneKit
// 真 3D 引擎——展厅是概率点云与示意轨道，Canvas 帧成本可控、封顶明确，
// 且不与实验装置的 PBR 场景抢资源。深蓝舞台是展厅卡片，浅色模式下也只是
// 一张深色卡，不全局锁暗；外观三档（跟随系统/浅色/深色）不受影响。
// 性能封顶（降档明说）：电子层动画 60fps 封顶，电子云/轨道形状 30fps 封顶；
// 点云 ≤1600 点、原子核球簇 ≤90 球（按质子/中子比例抽样）；可暂停，
// 离屏（切走页面/进后台）自动停表，避免发热。

// MARK: 电子排布引擎（构造原理 Madelung + 已知例外）

struct AtomSubshell: Identifiable {
    var n: Int            // 主量子数（电子层）
    var letter: String    // s / p / d / f
    var count: Int        // 该能级电子数
    var capacity: Int
    var id: String { "\(n)\(letter)" }
    var orbitals: Int { capacity / 2 }
}

enum AtomConfig {
    /// 填充顺序（能级交错）：1s 2s 2p 3s 3p 4s 3d 4p 5s 4d 5p 6s 4f 5d 6p 7s 5f 6d 7p
    private static let fillOrder: [(Int, String, Int)] = [
        (1, "s", 2), (2, "s", 2), (2, "p", 6), (3, "s", 2), (3, "p", 6),
        (4, "s", 2), (3, "d", 10), (4, "p", 6), (5, "s", 2), (4, "d", 10),
        (5, "p", 6), (6, "s", 2), (4, "f", 14), (5, "d", 10), (6, "p", 6),
        (7, "s", 2), (5, "f", 14), (6, "d", 10), (7, "p", 6),
    ]

    /// 基态例外（半满/全满优先等）：覆盖对应能级电子数。
    /// 已与 chem-data 118 元素 shellConfig 逐一核对一致（层和 = Z）。
    private static let exceptions: [Int: [String: Int]] = [
        24: ["4s": 1, "3d": 5],          // Cr
        29: ["4s": 1, "3d": 10],         // Cu
        41: ["5s": 1, "4d": 4],          // Nb
        42: ["5s": 1, "4d": 5],          // Mo
        44: ["5s": 1, "4d": 7],          // Ru
        45: ["5s": 1, "4d": 8],          // Rh
        46: ["5s": 0, "4d": 10],         // Pd
        47: ["5s": 1, "4d": 10],         // Ag
        57: ["6s": 2, "4f": 0, "5d": 1], // La
        58: ["6s": 2, "4f": 1, "5d": 1], // Ce
        64: ["6s": 2, "4f": 7, "5d": 1], // Gd
        78: ["6s": 1, "5d": 9],          // Pt
        79: ["6s": 1, "5d": 10],         // Au
        89: ["7s": 2, "5f": 0, "6d": 1], // Ac
        90: ["7s": 2, "5f": 0, "6d": 2], // Th
        91: ["7s": 2, "5f": 2, "6d": 1], // Pa
        92: ["7s": 2, "5f": 3, "6d": 1], // U
        93: ["7s": 2, "5f": 4, "6d": 1], // Np
        96: ["7s": 2, "5f": 7, "6d": 1], // Cm
        103: ["7s": 2, "5f": 14, "6d": 0, "7p": 1], // Lr（预测）
    ]

    private static let letterOrder = ["s": 0, "p": 1, "d": 2, "f": 3]

    /// 全部占据能级，按 (n, s<p<d<f) 排序（书写顺序）。
    static func subshells(z: Int) -> [AtomSubshell] {
        var counts: [String: Int] = [:]
        var left = z
        for (n, letter, cap) in fillOrder {
            if left <= 0 { break }
            let take = min(cap, left)
            counts["\(n)\(letter)"] = take
            left -= take
        }
        if let override = exceptions[z] {
            for (key, value) in override { counts[key] = value }
        }
        var result: [AtomSubshell] = []
        for (n, letter, cap) in fillOrder {
            let c = counts["\(n)\(letter)"] ?? 0
            if c > 0 {
                result.append(AtomSubshell(n: n, letter: letter,
                                           count: c, capacity: cap))
            }
        }
        return result.sorted {
            $0.n != $1.n ? $0.n < $1.n
                : (letterOrder[$0.letter] ?? 0) < (letterOrder[$1.letter] ?? 0)
        }
    }

    /// 各电子层电子数（K, L, M, …），下标 0 = K 层。
    static func shells(z: Int) -> [Int] {
        var byLayer: [Int: Int] = [:]
        for sub in subshells(z: z) { byLayer[sub.n, default: 0] += sub.count }
        guard let maxN = byLayer.keys.max() else { return [] }
        return (1...maxN).map { byLayer[$0] ?? 0 }
    }

    static let shellNames = ["K", "L", "M", "N", "O", "P", "Q"]

    static func shellText(z: Int) -> String {
        shells(z: z).enumerated()
            .map { "\(shellNames[min($0.offset, 6)])\($0.element)" }
            .joined(separator: " ")
    }

    /// 完整电子排布式（上标），如 Fe：1s²2s²2p⁶3s²3p⁶3d⁶4s²
    static func configText(z: Int) -> String {
        subshells(z: z)
            .map { "\($0.n)\($0.letter)\(BuiltinElements.superscript($0.count))" }
            .joined()
    }

    /// 稀有气体简式，如 Fe：[Ar] 3d⁶4s²；无合适内芯时返回完整式。
    static func nobleCoreText(z: Int) -> String {
        let cores: [(Int, String)] = [(2, "He"), (10, "Ne"), (18, "Ar"),
                                      (36, "Kr"), (54, "Xe"), (86, "Rn")]
        guard let core = cores.last(where: { $0.0 < z }) else {
            return configText(z: z)
        }
        let coreKeys = Set(subshells(z: core.0).map { $0.id })
        let rest = subshells(z: z).filter { !coreKeys.contains($0.id) }
        let tail = rest
            .map { "\($0.n)\($0.letter)\(BuiltinElements.superscript($0.count))" }
            .joined()
        return tail.isEmpty ? configText(z: z) : "[\(core.1)] \(tail)"
    }

    /// 外围（价电子层）能级：主族取最外层 ns/np；过渡取 (n−1)d+ns；
    /// f 区取 (n−2)f+(n−1)d+ns。按周期数判定外层 n。
    static func valenceSubshells(z: Int) -> [AtomSubshell] {
        let period = BuiltinElements.period(forZ: z)
        let group = BuiltinElements.group(forZ: z)
        let all = subshells(z: z)
        if (57...71).contains(z) || (89...103).contains(z) {
            return all.filter { $0.n >= period - 2 }
        }
        if (3...12).contains(group), z > 20 {
            return all.filter {
                ($0.letter == "d" && $0.n == period - 1)
                    || ($0.letter == "s" && $0.n == period)
            }
        }
        return all.filter { $0.n == period }
    }

    static func valenceText(z: Int) -> String {
        valenceSubshells(z: z)
            .map { "\($0.n)\($0.letter)\(BuiltinElements.superscript($0.count))" }
            .joined()
    }

    static func valenceCount(z: Int) -> Int {
        valenceSubshells(z: z).reduce(0) { $0 + $1.count }
    }

    /// 最外层电子数（立体周期表柱高与主族性质判定用）。
    static func outermostCount(z: Int) -> Int {
        shells(z: z).last ?? 0
    }

    /// 轨道表示式数据：每个外围能级的轨道方框与箭头（洪特规则先单占后配对）。
    /// 返回 [(能级标签, [每框箭头文本])]，如 3d → ["↑↓","↑","↑","↑","↑"]。
    static func orbitalBoxes(z: Int) -> [(label: String, boxes: [String])] {
        valenceSubshells(z: z).map { sub in
            var boxes = Array(repeating: "", count: sub.orbitals)
            var left = sub.count
            for i in 0..<sub.orbitals where left > 0 {   // 先各单占一个 ↑（自旋平行）
                boxes[i] = "↑"; left -= 1
            }
            for i in 0..<sub.orbitals where left > 0 {   // 再逐个配对 ↓
                boxes[i] = "↑↓"; left -= 1
            }
            return (label: sub.id, boxes: boxes)
        }
    }
}

// MARK: 确定性随机（点云每帧同种子生成，画面不闪烁）

struct AtomRNG {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    mutating func next() -> Double {   // [0, 1)
        state &+= 0x9E3779B97F4A7C15
        var x = state
        x = (x ^ (x >> 30)) &* 0xBF58476D1CE4E5B9
        x = (x ^ (x >> 27)) &* 0x94D049BB133111EB
        x = x ^ (x >> 31)
        return Double(x >> 11) / Double(1 << 53)
    }
}

// MARK: 三维投影（Canvas 自绘用）

struct AtomVec3 {
    var x: Double
    var y: Double
    var z: Double
}

enum AtomProjection {
    /// 绕 Y 轴 yaw、绕 X 轴 pitch 旋转后正交投影；depth 越大越靠前。
    static func project(_ p: AtomVec3, yaw: Double, pitch: Double,
                        scale: Double, center: CGPoint) -> (point: CGPoint, depth: Double) {
        let cy = cos(yaw), sy = sin(yaw)
        let x1 = p.x * cy + p.z * sy
        let z1 = -p.x * sy + p.z * cy
        let cp = cos(pitch), sp = sin(pitch)
        let y2 = p.y * cp - z1 * sp
        let z2 = p.y * sp + z1 * cp
        return (CGPoint(x: center.x + CGFloat(x1 * scale),
                        y: center.y - CGFloat(y2 * scale)), z2)
    }
}

// MARK: - 展厅模式

enum AtomHallMode: String, CaseIterable {
    case shell = "电子层"
    case cloud = "电子云"
    case orbital = "轨道形状"
    case trend = "周期律"
    case skyline = "立体表"

    var icon: String {
        switch self {
        case .shell: return "atom"
        case .cloud: return "cloud.fill"
        case .orbital: return "circle.hexagongrid.fill"
        case .trend: return "chart.line.uptrend.xyaxis"
        case .skyline: return "building.2.fill"
        }
    }

    /// 动画帧率封顶（降档明说）：电子层 60fps，点云类 30fps 防发热。
    var frameInterval: Double {
        switch self {
        case .shell: return 1.0 / 60.0
        case .cloud, .orbital: return 1.0 / 30.0
        case .trend, .skyline: return 1.0 / 30.0
        }
    }

    var note: String {
        switch self {
        case .shell:
            return "电子层模型（玻尔式示意）：电子在分层轨道上绕核运动，便于数清每层电子数；真实电子没有固定轨道，见「电子云」。拖动旋转，捏合缩放。"
        case .cloud:
            return "电子云：小点疏密表示电子在核外空间出现的概率大小，点越密概率越大。它与电子层模型的区别是——电子没有确定轨道，只有概率分布；本图按各层电子数分配点数（封顶 1500 点，30fps 封顶）。"
        case .orbital:
            return "轨道形状是电子云的概率轮廓（约 90% 概率界面示意）：s 球形、p 哑铃形、d 四叶草形。两种颜色表示波函数相位正负，不是电荷正负。点云封顶 1600 点，30fps 封顶。"
        case .trend:
            return "周期律专题：同周期、同主族的递变规律与当前元素在周期表中的位置对照。点条形可切换元素。"
        case .skyline:
            return "立体周期表：118 根柱按周期/族排布，柱高可切换。拖动旋转、捏合缩放，点击柱子选中元素并回到电子层舞台。"
        }
    }
}

enum AtomOrbitalShape: String, CaseIterable {
    case s = "s 球形"
    case p = "p 哑铃形"
    case d = "d 四叶草形"
}

enum AtomSkylineMetric: String, CaseIterable {
    case outermost = "最外层电子数"
    case mass = "相对原子质量"
}

// MARK: - 展厅主视图

struct AtomHallView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var selectedZ: Int
    @State private var mode: AtomHallMode = .shell
    @State private var orbitalShape: AtomOrbitalShape = .p
    @State private var skylineMetric: AtomSkylineMetric = .outermost
    @State private var query = ""

    // 舞台交互状态
    @State private var yaw: Double = 0.6
    @State private var pitch: Double = 0.42
    @State private var zoom: Double = 1
    @State private var dragStartYaw: Double?
    @State private var dragStartPitch: Double?
    @State private var pinchStartZoom: Double?
    @State private var showLabels = true
    @State private var paused = false
    @State private var isVisible = false
    @State private var timeOffset: Double = 0      // 暂停/续播的时间偏移
    @State private var frozenTime: Double?         // 暂停时冻结的动画时刻

    init(initialZ: Int = 26) {
        _selectedZ = State(initialValue: min(max(initialZ, 1), 118))
    }

    private var element: ElementItem {
        store.elements.first { $0.z == selectedZ }
            ?? BuiltinElements.all[selectedZ - 1]
    }

    private var animating: Bool {
        isVisible && !paused && scenePhase == .active
            && mode != .trend && mode != .skyline
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                modePicker
                elementStrip
                if mode == .trend {
                    trendContent
                } else if mode == .skyline {
                    skylineStage
                } else {
                    atomStage
                }
                Text(mode.note)
                    .font(.footnote).foregroundStyle(.secondary).lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                infoCard
                orbitalDiagramCard
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("原子结构展厅")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }   // 离屏停表，不后台空转
    }

    // MARK: 模式分段（原生 Picker）

    private var modePicker: some View {
        Picker("展厅模式", selection: $mode) {
            ForEach(AtomHallMode.allCases, id: \.self) { item in
                Label(item.rawValue, systemImage: item.icon).tag(item)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("展厅模式")
    }

    // MARK: 元素快速切换（搜索 + 横滑条 + 上一/下一）

    private var stripElements: [ElementItem] {
        let all = store.elements
        guard !query.isEmpty else { return all }
        return all.filter {
            DataStore.matches(query, in: [$0.symbol, $0.name, $0.english, "\($0.z)"])
        }
    }

    private var elementStrip: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                CapsuleSearchField(placeholder: "搜元素：符号 / 名称 / 序数", text: $query)
                Button { stepElement(-1) } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("上一个元素")
                Button { stepElement(1) } label: {
                    Image(systemName: "chevron.right")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("下一个元素")
            }
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(stripElements) { item in
                            Button {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    selectedZ = item.z
                                }
                            } label: {
                                VStack(spacing: 0) {
                                    Text("\(item.z)").font(.system(size: 9, weight: .semibold))
                                    Text(item.symbol)
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .lineLimit(1).minimumScaleFactor(0.7)
                                    Text(item.name).font(.system(size: 10))
                                }
                                .foregroundStyle(selectedZ == item.z ? Color.white : Color.primary)
                                .frame(width: 46, height: 52)
                                .background(selectedZ == item.z
                                            ? AnyShapeStyle(Theme.heroGradient)
                                            : AnyShapeStyle(Theme.card),
                                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(Theme.cardStroke, lineWidth: 1))
                            }
                            .buttonStyle(PressableStyle(scale: 0.92))
                            .id(item.z)
                            .accessibilityLabel("\(item.z) 号元素 \(item.name)")
                            .accessibilityAddTraits(selectedZ == item.z ? [.isSelected] : [])
                        }
                        if stripElements.isEmpty {
                            Text("没有匹配的元素").font(.footnote)
                                .foregroundStyle(.secondary).padding(.vertical, 16)
                        }
                    }
                    .padding(.horizontal, 2)
                    .padding(.vertical, 2)
                }
                .onChange(of: selectedZ) { _, newZ in
                    withAnimation(.easeInOut(duration: 0.3)) {
                        proxy.scrollTo(newZ, anchor: .center)
                    }
                }
                .onAppear { proxy.scrollTo(selectedZ, anchor: .center) }
            }
        }
    }

    private func stepElement(_ delta: Int) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            selectedZ = min(max(selectedZ + delta, 1), 118)
        }
    }

    // MARK: 舞台控制条（暂停/复位/标签开关）

    private var stageControls: some View {
        HStack(spacing: 10) {
            Button {
                togglePause()
            } label: {
                Label(paused ? "继续" : "暂停",
                      systemImage: paused ? "play.fill" : "pause.fill")
                    .font(.subheadline.weight(.bold))
                    .frame(minHeight: 44)
            }
            .accessibilityLabel(paused ? "继续动画" : "暂停动画")
            Button {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                    yaw = 0.6; pitch = 0.42; zoom = 1
                }
            } label: {
                Label("复位视角", systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.bold))
                    .frame(minHeight: 44)
            }
            Toggle(isOn: $showLabels) {
                Label("标签引线", systemImage: "tag.fill")
                    .font(.subheadline.weight(.bold))
            }
            .toggleStyle(.switch)
            .fixedSize()
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .background(Color.white.opacity(0.10), in: Capsule())
    }

    private func togglePause() {
        let now = Date().timeIntervalSinceReferenceDate
        if paused {
            // 续播：把偏移补回，动画时刻不跳变
            timeOffset = now - (frozenTime ?? 0)
            frozenTime = nil
            paused = false
        } else {
            frozenTime = now - timeOffset
            paused = true
        }
    }

    private func animationTime(_ date: Date) -> Double {
        if let frozen = frozenTime { return frozen }
        return date.timeIntervalSinceReferenceDate - timeOffset
    }

    // MARK: 拖动旋转 + 捏合缩放（原生手势）

    private var rotateGesture: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                if dragStartYaw == nil {
                    dragStartYaw = yaw
                    dragStartPitch = pitch
                }
                yaw = (dragStartYaw ?? yaw) + Double(value.translation.width) * 0.008
                pitch = min(max((dragStartPitch ?? pitch)
                                + Double(value.translation.height) * 0.006, -1.2), 1.2)
            }
            .onEnded { _ in
                dragStartYaw = nil
                dragStartPitch = nil
            }
    }

    private var pinchGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                if pinchStartZoom == nil { pinchStartZoom = zoom }
                zoom = min(max((pinchStartZoom ?? zoom) * Double(value.magnification),
                               0.55), 2.6)
            }
            .onEnded { _ in pinchStartZoom = nil }
    }

    // MARK: 原子舞台（电子层 / 电子云 / 轨道形状共用深蓝展厅卡）

    private var atomStage: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .topLeading) {
                TimelineView(.animation(minimumInterval: mode.frameInterval,
                                        paused: !animating)) { timeline in
                    Canvas { context, size in
                        drawStage(context: &context, size: size,
                                  time: animationTime(timeline.date))
                    }
                }
                .frame(height: 380)
                .background(stageBackground)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.white.opacity(0.14), lineWidth: 1))
                .gesture(rotateGesture)
                .simultaneousGesture(pinchGesture)
                .accessibilityLabel(stageAccessibilityLabel)

                stageTitleBadge
                    .padding(12)
            }
            if mode == .orbital {
                Picker("轨道形状", selection: $orbitalShape) {
                    ForEach(AtomOrbitalShape.allCases, id: \.self) { shape in
                        Text(shape.rawValue).tag(shape)
                    }
                }
                .pickerStyle(.segmented)
            }
            HStack {
                stageControls
                Spacer(minLength: 0)
            }
            .padding(10)
            .background(Color(red: 0.03, green: 0.07, blue: 0.16),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private var stageBackground: some View {
        LinearGradient(
            colors: [Color(red: 0.02, green: 0.05, blue: 0.14),
                     Color(red: 0.04, green: 0.10, blue: 0.24),
                     Color(red: 0.02, green: 0.04, blue: 0.10)],
            startPoint: .top, endPoint: .bottom)
    }

    private var stageTitleBadge: some View {
        HStack(spacing: 8) {
            Text(element.symbol)
                .font(.system(size: 26, weight: .bold, design: .rounded))
            VStack(alignment: .leading, spacing: 0) {
                Text("\(element.z) 号 · \(element.name)")
                    .font(.subheadline.weight(.bold))
                Text(mode.rawValue + (mode == .orbital ? " · \(orbitalShape.rawValue)" : ""))
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.75))
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.35), in: Capsule())
        .allowsHitTesting(false)
    }

    private var stageAccessibilityLabel: String {
        let shells = AtomConfig.shells(z: selectedZ)
            .map { "\($0)" }.joined(separator: "、")
        return "\(element.name)原子\(mode.rawValue)示意，电子层电子数依次为 \(shells)，可拖动旋转、捏合缩放"
    }

    private static let shellColors: [Color] = [
        Color(red: 0.45, green: 0.85, blue: 1.00),
        Color(red: 0.40, green: 0.95, blue: 0.75),
        Color(red: 0.65, green: 0.90, blue: 0.40),
        Color(red: 1.00, green: 0.85, blue: 0.35),
        Color(red: 1.00, green: 0.65, blue: 0.35),
        Color(red: 1.00, green: 0.50, blue: 0.60),
        Color(red: 0.85, green: 0.60, blue: 1.00),
    ]

    private func drawStage(context: inout GraphicsContext, size: CGSize, time: Double) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2 - 6)
        let baseScale = Double(min(size.width, size.height)) * 0.40 * zoom
        drawBackdrop(context: &context, size: size, center: center)
        switch mode {
        case .shell:
            drawShellModel(context: &context, center: center,
                           scale: baseScale, time: time)
        case .cloud:
            drawElectronCloud(context: &context, center: center,
                              scale: baseScale, time: time)
        case .orbital:
            drawOrbitalCloud(context: &context, center: center,
                             scale: baseScale, time: time)
        case .trend, .skyline:
            break
        }
    }

    /// 展厅底：星点 + 圆形展台光圈
    private func drawBackdrop(context: inout GraphicsContext, size: CGSize, center: CGPoint) {
        var rng = AtomRNG(seed: 20261216)
        for _ in 0..<90 {
            let x = rng.next() * Double(size.width)
            let y = rng.next() * Double(size.height)
            let r = 0.6 + rng.next() * 1.3
            context.fill(
                Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                with: .color(Color.white.opacity(0.10 + rng.next() * 0.30)))
        }
        // 展台：底部椭圆光圈（同心三环）
        let floorY = size.height - 34
        for (i, alpha) in [0.10, 0.20, 0.38].enumerated() {
            let w = size.width * (0.86 - Double(i) * 0.16)
            let h = w * 0.20
            let rect = CGRect(x: center.x - w / 2, y: floorY - h / 2,
                              width: w, height: h)
            context.stroke(Path(ellipseIn: rect),
                           with: .color(Color(red: 0.35, green: 0.75, blue: 1.0)
                               .opacity(alpha)),
                           lineWidth: i == 2 ? 2 : 1.2)
        }
        // 中央辉光
        let glowR = Double(min(size.width, size.height)) * 0.34
        context.fill(
            Path(ellipseIn: CGRect(x: center.x - glowR, y: center.y - glowR,
                                   width: glowR * 2, height: glowR * 2)),
            with: .radialGradient(
                Gradient(colors: [Color(red: 0.25, green: 0.55, blue: 1.0).opacity(0.20),
                                  Color.clear]),
                center: center, startRadius: 0, endRadius: glowR))
    }

    /// 原子核球簇：质子红 / 中子蓝，按比例抽样封顶 90 球（明说示意）。
    private func drawNucleus(context: inout GraphicsContext, center: CGPoint,
                             scale: Double, radius: Double, time: Double) {
        let protons = selectedZ
        let neutrons = max(0, Int(element.mass.rounded()) - selectedZ)
        let total = max(protons + neutrons, 1)
        let drawn = min(total, 90)
        let drawnProtons = max(1, Int((Double(drawn) * Double(protons)
                                       / Double(total)).rounded()))
        var rng = AtomRNG(seed: UInt64(selectedZ) &* 7919 &+ 13)
        var balls: [(point: CGPoint, depth: Double, isProton: Bool, r: Double)] = []
        let clusterR = radius * (0.55 + 0.45 * pow(Double(drawn) / 90.0, 1.0 / 3.0))
        for i in 0..<drawn {
            // 斐波那契球面 + 半径抖动，球簇不重叠成一团
            let t = (Double(i) + 0.5) / Double(drawn)
            let phi = acos(1 - 2 * t)
            let theta = Double(i) * 2.399963 + time * 0.05
            let rr = clusterR * (0.35 + 0.65 * pow(rng.next(), 1.0 / 3.0))
            let p = AtomVec3(x: rr * sin(phi) * cos(theta),
                             y: rr * cos(phi),
                             z: rr * sin(phi) * sin(theta))
            let projected = AtomProjection.project(
                p, yaw: yaw, pitch: pitch, scale: scale, center: center)
            let ballR = max(2.2, scale * 0.028) * (1 + projected.depth * 0.10)
            balls.append((projected.point, projected.depth, i < drawnProtons, ballR))
        }
        for ball in balls.sorted(by: { $0.depth < $1.depth }) {
            let base = ball.isProton
                ? Color(red: 0.92, green: 0.30, blue: 0.32)
                : Color(red: 0.30, green: 0.52, blue: 0.95)
            let rect = CGRect(x: ball.point.x - ball.r, y: ball.point.y - ball.r,
                              width: ball.r * 2, height: ball.r * 2)
            context.fill(Path(ellipseIn: rect), with: .color(base))
            let hi = ball.r * 0.38
            context.fill(
                Path(ellipseIn: CGRect(x: ball.point.x - ball.r * 0.45,
                                       y: ball.point.y - ball.r * 0.55,
                                       width: hi * 2, height: hi * 2)),
                with: .color(Color.white.opacity(0.55)))
        }
        if showLabels {
            let labelPoint = CGPoint(x: center.x + CGFloat(scale * clusterR) + 26,
                                     y: center.y - CGFloat(scale * clusterR) - 14)
            drawLeaderLabel(context: &context,
                            anchor: CGPoint(x: center.x + CGFloat(scale * clusterR * 0.6),
                                            y: center.y - CGFloat(scale * clusterR * 0.6)),
                            labelPoint: labelPoint,
                            text: "原子核 质子\(protons)·中子约\(neutrons)",
                            color: .white)
        }
    }

    private func drawLeaderLabel(context: inout GraphicsContext, anchor: CGPoint,
                                 labelPoint: CGPoint, text: String, color: Color) {
        var line = Path()
        line.move(to: anchor)
        line.addLine(to: CGPoint(x: labelPoint.x - 4, y: labelPoint.y))
        context.stroke(line, with: .color(color.opacity(0.55)), lineWidth: 1)
        context.fill(Path(ellipseIn: CGRect(x: anchor.x - 2, y: anchor.y - 2,
                                            width: 4, height: 4)),
                     with: .color(color.opacity(0.9)))
        context.draw(
            Text(text).font(.system(size: 11, weight: .semibold))
                .foregroundStyle(color),
            at: labelPoint, anchor: .leading)
    }

    /// 电子层模型：分层发光轨道环 + 电子绕行（内层快、外层慢）。
    private func drawShellModel(context: inout GraphicsContext, center: CGPoint,
                                scale: Double, time: Double) {
        let shells = AtomConfig.shells(z: selectedZ)
        let layerCount = max(shells.count, 1)
        // 轨道半径：内层不贴核、外层不超舞台
        func ringRadius(_ layer: Int) -> Double {
            0.22 + 0.78 * Double(layer + 1) / Double(layerCount + 1)
        }
        // 先画全部轨道环
        for (layer, _) in shells.enumerated() {
            let r = ringRadius(layer)
            let tilt = Double(layer) * 0.35       // 各层环面略错开，有立体感
            var path = Path()
            for step in 0...72 {
                let a = Double(step) / 72 * 2 * Double.pi
                let p = AtomVec3(x: r * cos(a),
                                 y: r * sin(a) * sin(tilt) * 0.55,
                                 z: r * sin(a) * cos(tilt))
                let projected = AtomProjection.project(
                    p, yaw: yaw, pitch: pitch, scale: scale, center: center)
                if step == 0 { path.move(to: projected.point) }
                else { path.addLine(to: projected.point) }
            }
            let color = Self.shellColors[min(layer, 6)]
            context.stroke(path, with: .color(color.opacity(0.22)), lineWidth: 4)
            context.stroke(path, with: .color(color.opacity(0.85)), lineWidth: 1.4)
        }
        drawNucleus(context: &context, center: center, scale: scale,
                    radius: 0.16, time: time)
        // 电子：按深度排序绘制，靠前更大更亮
        var electrons: [(point: CGPoint, depth: Double, color: Color)] = []
        for (layer, count) in shells.enumerated() {
            let r = ringRadius(layer)
            let tilt = Double(layer) * 0.35
            let speed = 1.6 / Double(layer + 1)   // 内层绕行更快
            for i in 0..<count {
                let a = time * speed + Double(i) / Double(max(count, 1)) * 2 * Double.pi
                let p = AtomVec3(x: r * cos(a),
                                 y: r * sin(a) * sin(tilt) * 0.55,
                                 z: r * sin(a) * cos(tilt))
                let projected = AtomProjection.project(
                    p, yaw: yaw, pitch: pitch, scale: scale, center: center)
                electrons.append((projected.point, projected.depth,
                                  Self.shellColors[min(layer, 6)]))
            }
        }
        for electron in electrons.sorted(by: { $0.depth < $1.depth }) {
            let r = 4.2 + electron.depth * 1.6
            context.fill(
                Path(ellipseIn: CGRect(x: electron.point.x - r * 2.1,
                                       y: electron.point.y - r * 2.1,
                                       width: r * 4.2, height: r * 4.2)),
                with: .color(electron.color.opacity(0.28)))
            context.fill(
                Path(ellipseIn: CGRect(x: electron.point.x - r,
                                       y: electron.point.y - r,
                                       width: r * 2, height: r * 2)),
                with: .color(electron.color))
            context.fill(
                Path(ellipseIn: CGRect(x: electron.point.x - r * 0.4,
                                       y: electron.point.y - r * 0.4,
                                       width: r * 0.8, height: r * 0.8)),
                with: .color(.white))
        }
        if showLabels {
            for (layer, count) in shells.enumerated() {
                let r = ringRadius(layer)
                let anchor = AtomProjection.project(
                    AtomVec3(x: r, y: 0, z: 0), yaw: yaw, pitch: pitch,
                    scale: scale, center: center).point
                let name = AtomConfig.shellNames[min(layer, 6)]
                drawLeaderLabel(
                    context: &context, anchor: anchor,
                    labelPoint: CGPoint(x: anchor.x + 14,
                                        y: anchor.y - CGFloat(layer) * 2),
                    text: "\(name)层 \(count)e⁻",
                    color: Self.shellColors[min(layer, 6)])
            }
        }
    }

    /// 电子云：按层分配概率点，点密处概率大（封顶 1500 点）。
    private func drawElectronCloud(context: inout GraphicsContext, center: CGPoint,
                                   scale: Double, time: Double) {
        let shells = AtomConfig.shells(z: selectedZ)
        let totalElectrons = max(shells.reduce(0, +), 1)
        let budget = 1500
        var rng = AtomRNG(seed: UInt64(selectedZ) &* 104729 &+ 7)
        var points: [(point: CGPoint, depth: Double, color: Color, alpha: Double)] = []
        for (layer, count) in shells.enumerated() {
            let share = max(30, budget * count / totalElectrons)
            let layerR = 0.20 + 0.80 * Double(layer + 1) / Double(shells.count + 1)
            for _ in 0..<share {
                // 径向：向该层特征半径集中（概率峰），非均匀撒球
                let u = rng.next()
                let r = layerR * (0.45 + 0.55 * pow(u, 0.65))
                let cosTheta = rng.next() * 2 - 1
                let sinTheta = sqrt(max(0, 1 - cosTheta * cosTheta))
                let phi = rng.next() * 2 * Double.pi
                let p = AtomVec3(x: r * sinTheta * cos(phi),
                                 y: r * cosTheta,
                                 z: r * sinTheta * sin(phi))
                let projected = AtomProjection.project(
                    p, yaw: yaw + time * 0.06, pitch: pitch,
                    scale: scale, center: center)
                points.append((projected.point, projected.depth,
                               Self.shellColors[min(layer, 6)],
                               0.25 + 0.55 * rng.next()))
            }
        }
        for item in points.sorted(by: { $0.depth < $1.depth }) {
            let r = 1.1 + max(item.depth, -1) * 0.5
            context.fill(
                Path(ellipseIn: CGRect(x: item.point.x - r, y: item.point.y - r,
                                       width: r * 2, height: r * 2)),
                with: .color(item.color.opacity(item.alpha)))
        }
        drawNucleus(context: &context, center: center, scale: scale,
                    radius: 0.13, time: time)
        if showLabels {
            drawLeaderLabel(
                context: &context,
                anchor: CGPoint(x: center.x + CGFloat(scale * 0.55),
                                y: center.y - CGFloat(scale * 0.45)),
                labelPoint: CGPoint(x: center.x + CGFloat(scale * 0.62),
                                    y: center.y - CGFloat(scale * 0.58)),
                text: "点密 = 出现概率大",
                color: Color(red: 0.65, green: 0.90, blue: 1.0))
        }
    }

    /// 轨道形状点云：s 球 / p 哑铃（沿 z 轴）/ d 四叶草（dxy，xy 平面四瓣）。
    /// 双色 = 波函数相位正负。封顶 1600 点，拒绝采样按 |ψ|² 密度。
    private func drawOrbitalCloud(context: inout GraphicsContext, center: CGPoint,
                                  scale: Double, time: Double) {
        var rng = AtomRNG(seed: UInt64(orbitalShape.rawValue.count) &* 31
                          &+ UInt64(selectedZ))
        var points: [(point: CGPoint, depth: Double, positive: Bool, alpha: Double)] = []
        let target = 1600
        var attempts = 0
        while points.count < target && attempts < target * 14 {
            attempts += 1
            // 随机方向 + 径向分布（峰值在特征半径附近）
            let cosTheta = rng.next() * 2 - 1
            let sinTheta = sqrt(max(0, 1 - cosTheta * cosTheta))
            let phi = rng.next() * 2 * Double.pi
            let dir = AtomVec3(x: sinTheta * cos(phi), y: cosTheta,
                               z: sinTheta * sin(phi))
            let density: Double
            let positive: Bool
            switch orbitalShape {
            case .s:
                density = 1
                positive = true
            case .p:
                density = cosTheta * cosTheta          // 沿轴最密，节面为零
                positive = cosTheta >= 0
            case .d:
                let sin2phi = sin(2 * phi)
                let s2 = sinTheta * sinTheta
                density = s2 * s2 * sin2phi * sin2phi  // 四瓣，轴与对角节面为零
                positive = (dir.x * dir.z) >= 0        // dxy 相位按象限交替
            }
            if rng.next() > density { continue }
            let u = rng.next()
            let r = 0.85 * pow(u, 0.55) * (0.55 + 0.45 * density)
            let p = AtomVec3(x: dir.x * r, y: dir.y * r, z: dir.z * r)
            let projected = AtomProjection.project(
                p, yaw: yaw + time * 0.08, pitch: pitch,
                scale: scale, center: center)
            points.append((projected.point, projected.depth, positive,
                           0.30 + 0.60 * density * rng.next()))
        }
        // 坐标轴
        if showLabels {
            let axes: [(AtomVec3, String)] = [
                (AtomVec3(x: 1.05, y: 0, z: 0), "x"),
                (AtomVec3(x: 0, y: 1.05, z: 0), "y"),
                (AtomVec3(x: 0, y: 0, z: 1.05), "z"),
            ]
            for (end, name) in axes {
                let a = AtomProjection.project(
                    AtomVec3(x: -end.x, y: -end.y, z: -end.z),
                    yaw: yaw + time * 0.08, pitch: pitch,
                    scale: scale, center: center).point
                let b = AtomProjection.project(
                    end, yaw: yaw + time * 0.08, pitch: pitch,
                    scale: scale, center: center).point
                var line = Path()
                line.move(to: a)
                line.addLine(to: b)
                context.stroke(line, with: .color(Color.white.opacity(0.30)),
                               lineWidth: 1)
                context.draw(
                    Text(name).font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.8)),
                    at: b, anchor: .center)
            }
        }
        for item in points.sorted(by: { $0.depth < $1.depth }) {
            let color = item.positive
                ? Color(red: 0.35, green: 0.80, blue: 1.0)
                : Color(red: 1.0, green: 0.55, blue: 0.45)
            let r = 1.2 + max(item.depth, -1) * 0.6
            context.fill(
                Path(ellipseIn: CGRect(x: item.point.x - r, y: item.point.y - r,
                                       width: r * 2, height: r * 2)),
                with: .color(color.opacity(item.alpha)))
        }
        // 核位置小亮点
        context.fill(
            Path(ellipseIn: CGRect(x: center.x - 4, y: center.y - 4,
                                   width: 8, height: 8)),
            with: .color(.white))
        if showLabels {
            let caption: String
            switch orbitalShape {
            case .s: caption = "s 轨道：球形对称，无方向性"
            case .p: caption = "p 轨道：哑铃形，节面过核"
            case .d: caption = "d 轨道：四叶草形，相邻瓣相位相反"
            }
            context.draw(
                Text(caption).font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.9)),
                at: CGPoint(x: center.x, y: center.y + CGFloat(scale) + 22),
                anchor: .center)
        }
    }

    // MARK: 立体周期表（Canvas 等距投影 118 柱）

    /// 元素在立体表中的网格坐标：x = 族列，z = 周期行（镧锕系单独两行）。
    private func skylineGrid(_ e: ElementItem) -> (col: Double, row: Double) {
        if (57...71).contains(e.z) { return (Double(e.z - 54), 9) }
        if (89...103).contains(e.z) { return (Double(e.z - 86), 10) }
        let group = e.group >= 1 && e.group <= 18
            ? e.group : BuiltinElements.group(forZ: e.z)
        let period = e.period >= 1 && e.period <= 7
            ? e.period : BuiltinElements.period(forZ: e.z)
        return (Double(group), Double(period))
    }

    private func skylineHeight(_ e: ElementItem) -> Double {
        switch skylineMetric {
        case .outermost:
            return 0.35 + Double(AtomConfig.outermostCount(z: e.z)) * 0.42
        case .mass:
            // 相对原子质量跨度大，用对数压缩（图注已明说）
            return 0.35 + log10(max(e.mass, 1)) * 1.55
        }
    }

    private func skylineColor(_ e: ElementItem) -> Color {
        if e.z == selectedZ { return Color(red: 1.0, green: 0.80, blue: 0.25) }
        if (57...71).contains(e.z) { return Color(red: 0.85, green: 0.55, blue: 0.90) }
        if (89...103).contains(e.z) { return Color(red: 0.75, green: 0.45, blue: 0.85) }
        let group = e.group >= 1 && e.group <= 18
            ? e.group : BuiltinElements.group(forZ: e.z)
        switch group {
        case 1, 2: return Color(red: 0.95, green: 0.55, blue: 0.50)
        case 3...10: return Color(red: 0.40, green: 0.62, blue: 0.95)
        case 11, 12: return Color(red: 0.35, green: 0.78, blue: 0.82)
        case 18: return Color(red: 0.70, green: 0.62, blue: 0.98)
        default: return Color(red: 0.98, green: 0.78, blue: 0.35)
        }
    }

    private var skylineStage: some View {
        VStack(spacing: 10) {
            Picker("柱高指标", selection: $skylineMetric) {
                ForEach(AtomSkylineMetric.allCases, id: \.self) { metric in
                    Text(metric.rawValue).tag(metric)
                }
            }
            .pickerStyle(.segmented)
            GeometryReader { geo in
                let tops = skylineTops(size: geo.size)
                Canvas { context, size in
                    drawSkyline(context: &context, size: size)
                }
                .background(stageBackground)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.white.opacity(0.14), lineWidth: 1))
                .gesture(rotateGesture)
                .simultaneousGesture(pinchGesture)
                .onTapGesture { location in
                    // 点击最近柱顶选中元素，回到电子层舞台
                    let nearest = tops.min {
                        hypot($0.point.x - location.x, $0.point.y - location.y)
                            < hypot($1.point.x - location.x, $1.point.y - location.y)
                    }
                    if let hit = nearest,
                       hypot(hit.point.x - location.x,
                             hit.point.y - location.y) < 30 {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            selectedZ = hit.z
                            mode = .shell
                        }
                    }
                }
                .accessibilityLabel("立体周期表，118 根柱，柱高为\(skylineMetric.rawValue)，点击柱子选中元素")
            }
            .frame(height: 380)
            HStack {
                stageControls
                Spacer(minLength: 0)
            }
            .padding(10)
            .background(Color(red: 0.03, green: 0.07, blue: 0.16),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            Text(skylineMetric == .mass
                 ? "柱高按相对原子质量的对数压缩显示（避免重元素柱过高）；黄色柱为当前元素 \(element.symbol)。"
                 : "柱高为最外层电子数（主族等于族序数，稀有气体为 8，He 为 2）；黄色柱为当前元素 \(element.symbol)。")
                .font(.footnote).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// 柱顶投影点（点击命中与绘制共用同一套投影参数）。
    private func skylineTops(size: CGSize) -> [(z: Int, point: CGPoint)] {
        let scale = Double(size.width) / 30.0 * zoom
        let center = CGPoint(x: size.width / 2, y: size.height * 0.62)
        return store.elements.map { e in
            let grid = skylineGrid(e)
            let p = AtomVec3(x: grid.col - 9.5,
                             y: skylineHeight(e),
                             z: grid.row - 5.5)
            let projected = AtomProjection.project(
                p, yaw: yaw, pitch: pitch, scale: scale, center: center)
            return (z: e.z, point: projected.point)
        }
    }

    private func drawSkyline(context: inout GraphicsContext, size: CGSize) {
        drawBackdrop(context: &context, size: size,
                     center: CGPoint(x: size.width / 2, y: size.height / 2))
        let scale = Double(size.width) / 30.0 * zoom
        let center = CGPoint(x: size.width / 2, y: size.height * 0.62)
        let half = 0.36   // 柱半宽（网格单位）
        struct Column {
            var element: ElementItem
            var depth: Double
            var corners: [CGPoint]   // 底面 4 角 + 顶面 4 角（投影后）
        }
        var columns: [Column] = []
        for e in store.elements {
            let grid = skylineGrid(e)
            let cx = grid.col - 9.5
            let cz = grid.row - 5.5
            let h = skylineHeight(e)
            let offsets: [(Double, Double)] = [(-half, -half), (half, -half),
                                               (half, half), (-half, half)]
            var corners: [CGPoint] = []
            var depthSum = 0.0
            for y in [0.0, h] {
                for (dx, dz) in offsets {
                    let projected = AtomProjection.project(
                        AtomVec3(x: cx + dx, y: y, z: cz + dz),
                        yaw: yaw, pitch: pitch, scale: scale, center: center)
                    corners.append(projected.point)
                    depthSum += projected.depth
                }
            }
            columns.append(Column(element: e, depth: depthSum / 8, corners: corners))
        }
        // 画家算法：远的先画
        for column in columns.sorted(by: { $0.depth < $1.depth }) {
            let c = column.corners
            let base = skylineColor(column.element)
            func face(_ ctx: inout GraphicsContext, _ indices: [Int], _ color: Color) {
                var path = Path()
                path.move(to: c[indices[0]])
                for i in indices.dropFirst() { path.addLine(to: c[i]) }
                path.closeSubpath()
                ctx.fill(path, with: .color(color))
                ctx.stroke(path, with: .color(Color.black.opacity(0.25)),
                               lineWidth: 0.6)
            }
            face(&context, [0, 1, 5, 4], base.opacity(0.55))   // 前侧面（暗）
            face(&context, [1, 2, 6, 5], base.opacity(0.75))   // 右侧面（中）
            face(&context, [4, 5, 6, 7], base)                 // 顶面（亮）
            if column.element.z == selectedZ {
                let topCenter = CGPoint(
                    x: (c[4].x + c[6].x) / 2, y: (c[4].y + c[6].y) / 2)
                context.draw(
                    Text("\(column.element.symbol) \(column.element.name)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white),
                    at: CGPoint(x: topCenter.x, y: topCenter.y - 16),
                    anchor: .center)
            }
        }
    }

    // MARK: 周期律专题

    private var samePeriod: [ElementItem] {
        let period = BuiltinElements.period(forZ: selectedZ)
        return store.elements.filter {
            BuiltinElements.period(forZ: $0.z) == period
                && !(57...71).contains($0.z) && !(89...103).contains($0.z)
        }
    }

    private var sameGroup: [ElementItem] {
        let group = BuiltinElements.group(forZ: selectedZ)
        return store.elements.filter {
            BuiltinElements.group(forZ: $0.z) == group
                && !(57...71).contains($0.z) && !(89...103).contains($0.z)
        }
    }

    private var trendContent: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Label("同周期（从左到右）", systemImage: "arrow.right")
                    .font(.headline).foregroundStyle(Theme.teal)
                Text("核电荷数增大、电子层数不变，原子核对最外层电子吸引增强：原子半径减小，金属性与单质还原性减弱，非金属性与单质氧化性增强，电负性、第一电离能总体增大（ⅡA>ⅢA、ⅤA>ⅥA 有反常）。最高价氧化物对应水化物酸性增强、碱性减弱。")
                    .font(.subheadline).lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                Label("同主族（从上到下）", systemImage: "arrow.down")
                    .font(.headline).foregroundStyle(Theme.teal)
                Text("电子层数增多、原子半径增大，最外层电子离核更远：金属性与单质还原性增强，非金属性与单质氧化性减弱，电负性、第一电离能减小。")
                    .font(.subheadline).lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                Text(positionSentence)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.teal)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .chemCard()

            trendBars(title: "同周期电负性（鲍林）", elements: samePeriod,
                      table: PeriodicTrendData.electronegativity,
                      format: { String(format: "%.2f", $0) })
            trendBars(title: "同主族原子半径（经验值 pm）", elements: sameGroup,
                      table: PeriodicTrendData.radius,
                      format: { "\(Int($0))" })
            trendBars(title: "同周期第一电离能（kJ·mol⁻¹）", elements: samePeriod,
                      table: PeriodicTrendData.ionization,
                      format: { "\(Int($0))" })
        }
    }

    private var positionSentence: String {
        let period = BuiltinElements.period(forZ: selectedZ)
        let group = BuiltinElements.group(forZ: selectedZ)
        let outermost = AtomConfig.outermostCount(z: selectedZ)
        if (57...71).contains(selectedZ) {
            return "\(element.name)（\(element.symbol)）是镧系元素，位于第六周期、副族 ⅢB 族的 f 区，最外层 \(outermost) 个电子。"
        }
        if (89...103).contains(selectedZ) {
            return "\(element.name)（\(element.symbol)）是锕系元素，位于第七周期、副族 ⅢB 族的 f 区，最外层 \(outermost) 个电子。"
        }
        let zone: String
        switch group {
        case 1, 2: zone = "s 区主族"
        case 3...10: zone = "d 区副族（过渡元素）"
        case 11, 12: zone = "ds 区副族"
        default: zone = "p 区主族"
        }
        return "\(element.name)（\(element.symbol)）位于第 \(period) 周期、\(PeriodicTableView.groupLabel(group)) 族（\(zone)），最外层 \(outermost) 个电子；周期数 = 电子层数，主族序数 = 最外层电子数。"
    }

    private func trendBars(title: String, elements: [ElementItem],
                           table: [Double],
                           format: @escaping (Double) -> String) -> some View {
        let values = elements.compactMap { e -> (ElementItem, Double)? in
            guard let v = PeriodicTrendData.value(table, z: e.z) else { return nil }
            return (e, v)
        }
        let maxValue = values.map { $0.1 }.max() ?? 1
        return VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline).foregroundStyle(Theme.teal)
            if values.isEmpty {
                Text("暂无可靠数据").font(.footnote).foregroundStyle(.secondary)
            }
            ForEach(Array(values.enumerated()), id: \.offset) { entry in
                let pair = entry.element
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        selectedZ = pair.0.z
                    }
                } label: {
                    HStack(spacing: 8) {
                        Text(pair.0.symbol)
                            .font(.subheadline.weight(.bold))
                            .frame(width: 34, alignment: .leading)
                        GeometryReader { geo in
                            Capsule()
                                .fill(pair.0.z == selectedZ
                                      ? AnyShapeStyle(Theme.heroGradient)
                                      : AnyShapeStyle(Theme.teal.opacity(0.35)))
                                .frame(width: max(10, geo.size.width
                                                  * CGFloat(pair.1 / maxValue)))
                        }
                        .frame(height: 14)
                        Text(format(pair.1))
                            .font(.footnote.weight(.semibold))
                            .frame(width: 52, alignment: .trailing)
                    }
                    .frame(minHeight: 32)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle(scale: 0.98))
                .accessibilityLabel("\(pair.0.name) \(format(pair.1))，点选切换到该元素")
            }
        }
        .chemCard()
    }

    // MARK: 元素信息卡

    private var groupValue: Int {
        element.group >= 1 && element.group <= 18
            ? element.group : BuiltinElements.group(forZ: element.z)
    }
    private var periodValue: Int {
        element.period >= 1 && element.period <= 7
            ? element.period : BuiltinElements.period(forZ: element.z)
    }
    private var zoneText: String {
        if (57...71).contains(element.z) { return "f 区 · 镧系" }
        if (89...103).contains(element.z) { return "f 区 · 锕系" }
        switch groupValue {
        case 1, 2: return "s 区 · 主族"
        case 3...10: return "d 区 · 副族"
        case 11, 12: return "ds 区 · 副族"
        default: return "p 区 · 主族"
        }
    }
    private var massText: String {
        element.massText.isEmpty ? formatMass(element.mass) : element.massText
    }
    private var shellSumCheck: String {
        let sum = AtomConfig.shells(z: element.z).reduce(0, +)
        return sum == element.z
            ? "各层电子数之和 = \(sum) = 原子序数 ✓"
            : "各层电子数之和 = \(sum)（与原子序数不一致）"
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Text(element.symbol)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.teal)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(element.name) · \(element.z) 号元素")
                        .font(.title3.weight(.bold))
                    if !element.english.isEmpty {
                        Text(element.english)
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                TagChip(text: zoneText)
            }
            .padding(.bottom, 8)
            InfoRow(label: "相对原子质量", value: massText)
            Divider()
            InfoRow(label: "周期 / 族",
                    value: "第 \(periodValue) 周期 · \(PeriodicTableView.groupLabel(groupValue)) 族")
            Divider()
            InfoRow(label: "电子排布式（简式）",
                    value: element.electronConfig.isEmpty
                        ? AtomConfig.nobleCoreText(z: element.z)
                        : element.electronConfig)
            Divider()
            InfoRow(label: "电子排布式（全式）",
                    value: AtomConfig.configText(z: element.z))
            Divider()
            InfoRow(label: "电子层",
                    value: element.shellConfig.isEmpty
                        ? AtomConfig.shellText(z: element.z)
                        : element.shellConfig)
            Divider()
            InfoRow(label: "价电子排布",
                    value: element.valenceConfig.isEmpty
                        ? AtomConfig.valenceText(z: element.z)
                        : element.valenceConfig)
            Divider()
            InfoRow(label: "价电子数",
                    value: "\(element.valenceElectrons > 0 ? element.valenceElectrons : AtomConfig.valenceCount(z: element.z)) 个（最外层 \(AtomConfig.outermostCount(z: element.z)) 个）")
            Text(shellSumCheck)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.teal)
                .padding(.top, 8)
        }
        .chemCard()
    }

    /// 轨道表示式（外围能级方框 + 箭头，洪特规则）
    private var orbitalDiagramCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("轨道表示式（价电子层）", systemImage: "square.grid.3x1.below.line.grid.1x2")
                .font(.headline).foregroundStyle(Theme.teal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 18) {
                    ForEach(Array(AtomConfig.orbitalBoxes(z: element.z).enumerated()),
                            id: \.offset) { entry in
                        let group = entry.element
                        VStack(spacing: 4) {
                            HStack(spacing: 3) {
                                ForEach(Array(group.boxes.enumerated()), id: \.offset) { pair in
                                    Text(pair.element.isEmpty ? " " : pair.element)
                                        .font(.system(size: 15, weight: .bold))
                                        .frame(width: 34, height: 38)
                                        .overlay(RoundedRectangle(cornerRadius: 4)
                                            .stroke(Theme.teal.opacity(0.6), lineWidth: 1.2))
                                }
                            }
                            Text(group.label)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
            Text("每个方框代表一个轨道，箭头代表电子自旋方向：先单占、后配对（洪特规则），同一轨道内两电子自旋相反（泡利不相容原理）。")
                .font(.footnote).foregroundStyle(.secondary).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .chemCard()
    }
}
