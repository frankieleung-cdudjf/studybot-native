import Foundation

// MARK: - 钻进视角（相机钻进电极 / 主反应器纳米视角）
// 参考「看见化学·电化学」交互：左侧「钻进锌片 / 钻进铜片」按钮、电极标签
// 「锌片 钻进去›」可点，相机沿平滑路径推近、穿过玻璃落到电极表面微观
// 世界（晶格、原子失电子、阳离子进入溶液、H⁺ 得电子成 H₂ 气泡），再
// 「返回宏观」反向拉回。本文件只放纯逻辑：目标解析（身份命名）+ 相机
// 路径状态机；场景节点与 SwiftUI 按钮在 DiyLab，相机应用在
// SceneControllers3D 的 ChemSceneController（小而独立，便于与组装线合并）。
//
// 身份约定（与 MicroSceneController 现有布景/轨迹严格一致，不另起炉灶）：
//   左极板 x=-2.05（锌色）= 氧化极：dissolve 粒子由此离开晶格、
//     electronWire 由此出发、toAnode 粒子向此迁移；
//   右极板 x=+2.05（铜色）= 还原极：toCathode 粒子向此迁移并得电子。
//   原电池/蓄电池/燃料电池叫负极/正极，电解叫阳极/阴极（左阳右阴）。
//   充放电反接时粒子相位反向（现有 tick），钻进强调粒子（气泡/沉积/
//   电子离开）侧别随 reversed 同步翻转，断开导线时相位冻结。

/// 钻进目标：左电极 / 右电极 / 主反应器内部（非电化学）
enum DiveTarget: String, Equatable {
    case leftElectrode, rightElectrode, reactor
    /// 目标表面焦点（微观场景坐标，orbit 中心切到这里）
    var focus: Vec3 {
        switch self {
        case .leftElectrode: return Vec3(x: -1.82, y: -0.05, z: 0)
        case .rightElectrode: return Vec3(x: 1.82, y: -0.05, z: 0)
        case .reactor: return Vec3(x: 0, y: -0.15, z: 0)
        }
    }
    /// 钻进落点相机位置：已穿过玻璃（水平半径 < 玻璃半径 2.62，
    /// 在溶液内部），距表面约 3.0，晶格球阵与表面粒子充满画面
    var cameraPosition: Vec3 {
        switch self {
        case .leftElectrode: return Vec3(x: 0.15, y: 0.45, z: 2.25)
        case .rightElectrode: return Vec3(x: -0.15, y: 0.45, z: 2.25)
        case .reactor: return Vec3(x: 0.65, y: 0.55, z: 2.35)
        }
    }
    /// 3D 电极标签牌世界坐标（与 buildPlates 标签位置一致，供点按投影判定）
    var labelPosition: Vec3? {
        switch self {
        case .leftElectrode: return Vec3(x: -2.05, y: 1.92, z: 0)
        case .rightElectrode: return Vec3(x: 2.05, y: 1.92, z: 0)
        case .reactor: return nil
        }
    }
}

/// 单个钻进目标的身份信息（按钮文案与表面解说同源，不各说各话）
struct DiveTargetInfo {
    var target: DiveTarget
    var name: String        // 具体名：锌片 / 铜片 / 石墨电极 / 主反应器
    var role: String        // 负极 / 正极 / 阳极 / 阴极 / 溶液内部
    var detail: String      // 表面发生什么：失电子氧化，阳离子进入溶液…
    var buttonTitle: String { "钻进\(name)" }
    var chipTitle: String { "\(name) 钻进去" }
    var caption: String {
        target == .reactor ? "\(name)内部 · \(detail)"
            : "\(name)表面（\(role)）· \(detail)"
    }
}

/// 一个实验的钻进方案：电化学双电极，非电化学单反应器
struct DivePlan {
    var infos: [DiveTargetInfo]
    var isElectroDive: Bool
    /// 锂电池（隔膜两侧 Li⁺ 来回）：当前 111 实验无锂电池条目，
    /// 解析路径保留，数据出现时自动给出隔膜与 Li⁺ 解说
    var isLithium: Bool
    func info(for target: DiveTarget) -> DiveTargetInfo? {
        infos.first { $0.target == target }
    }
}

enum DiveResolver {
    /// 由实验 + 场景配置 + 微观数据解析钻进方案。
    /// 具体电极名优先取微观粒子 from/to 身份标签（与画面粒子同源，
    /// 如牺牲阳极里左极是锌片而非仪器清单排第一的铁片），
    /// 其次仪器清单，最后回退负极/正极（阳极/阴极）通用名。
    static func plan(item: Experiment, config: ExperimentSceneConfig,
                     micro: DiyMicro) -> DivePlan {
        let apparatusText = item.apparatus.joined(separator: " ")
        let microText = micro.title + micro.latticeLabel
            + micro.particles.map { $0.label + $0.fromLabel + $0.toLabel }
                .joined(separator: " ")
        let isLithium = item.name.contains("锂") || apparatusText.contains("锂")
            || microText.contains("Li⁺") || microText.contains("锂")
        let electrodeLike = ["电极", "锌片", "铜片", "铁片", "铜板", "粗铜",
                             "铁钉", "电池", "电解器", "演示器"]
            .contains { apparatusText.contains($0) }
        let electro = DiyLabStore.isElectro(item, config: config)
            && (item.category == "电化学" || electrodeLike || isLithium)
        guard electro else {
            let vessel = item.apparatus.first { name in
                ["烧杯", "试管", "锥形瓶", "烧瓶", "电解槽", "水槽", "集气瓶"]
                    .contains { name.contains($0) }
            }
            return DivePlan(infos: [DiveTargetInfo(
                target: .reactor,
                name: vessel.map { "主反应器（\($0)）" } ?? "主反应器",
                role: "溶液内部",
                detail: "看溶液内粒子碰撞、扩散与转化")],
                isElectroDive: false, isLithium: false)
        }
        // 蓄电池/燃料电池/原电池：负极/正极；电解：阳极/阴极
        let batteryLike = config.template == "galvanic" || isLithium
            || ["蓄电池", "燃料电池", "原电池", "充放电"]
                .contains { item.name.contains($0) }
        let leftRole = batteryLike ? "负极" : "阳极"
        let rightRole = batteryLike ? "正极" : "阴极"
        let leftName = electrodeName(
            candidates: [particleLabel(micro, trajectory: "dissolve",
                                       from: true),
                         particleLabel(micro, trajectory: "electronWire",
                                       from: true),
                         particleLabel(micro, trajectory: "react",
                                       from: true)],
            apparatus: item.apparatus, role: leftRole)
        let rightName = electrodeName(
            candidates: [particleLabel(micro, trajectory: "toCathode",
                                       from: false),
                         particleLabel(micro, trajectory: "electronWire",
                                       from: false),
                         particleLabel(micro, trajectory: "precipitate",
                                       from: true)],
            apparatus: item.apparatus, role: rightRole)
        let dissolve = micro.particles.first { $0.trajectory == "dissolve" }
        let cation = micro.particles.first { $0.trajectory == "toCathode" }
        let leftDetail = isLithium
            ? "Li⁺ 脱出经隔膜向正极迁移，电子走外电路"
            : "失电子氧化\(dissolve.map { "，\($0.label) 进入溶液" } ?? "，阳离子进入溶液")"
        let rightDetail = isLithium
            ? "Li⁺ 穿过隔膜嵌入，得电子还原"
            : "得电子还原\(cation.map { "，\($0.label) 在此放电" } ?? "")"
        // 两极同名（如双石墨电极）时带角色区分，按钮不重名
        let leftDisplay = leftName == rightName
            ? "\(leftName)·\(leftRole)" : leftName
        let rightDisplay = leftName == rightName
            ? "\(rightName)·\(rightRole)" : rightName
        return DivePlan(infos: [
            DiveTargetInfo(target: .leftElectrode, name: leftDisplay,
                           role: leftRole, detail: leftDetail),
            DiveTargetInfo(target: .rightElectrode, name: rightDisplay,
                           role: rightRole, detail: rightDetail),
        ], isElectroDive: true, isLithium: isLithium)
    }

    /// 全屏等无实验上下文入口的通用方案（只用微观身份，不编造具体名）
    static func genericPlan(isElectro: Bool, micro: DiyMicro) -> DivePlan {
        guard isElectro else {
            return DivePlan(infos: [DiveTargetInfo(
                target: .reactor, name: "主反应器", role: "溶液内部",
                detail: "看溶液内粒子碰撞、扩散与转化")],
                isElectroDive: false, isLithium: false)
        }
        return DivePlan(infos: [
            DiveTargetInfo(target: .leftElectrode, name: "负极",
                           role: "负极", detail: "失电子氧化，阳离子进入溶液"),
            DiveTargetInfo(target: .rightElectrode, name: "正极",
                           role: "正极", detail: "得电子还原"),
        ], isElectroDive: true, isLithium: false)
    }

    private static func particleLabel(_ micro: DiyMicro, trajectory: String,
                                      from: Bool) -> String {
        guard let p = micro.particles.first(
            where: { $0.trajectory == trajectory }) else { return "" }
        return from ? p.fromLabel : p.toLabel
    }

    /// 把「锌片（负极）」「铜片表面（正极）」「铁片阴极表面」清洗成具体名；
    /// 清洗后只剩角色词（阴极/阳极/负极/正极/表面…）时回退角色名，
    /// 按钮即「钻进负极 / 钻进正极」，不出现「钻进阴极表面」式废话。
    static func electrodeName(candidates: [String], apparatus: [String],
                              role: String) -> String {
        for raw in candidates where !raw.isEmpty {
            var name = raw
            for cut in ["（", "(", "·", "，", " "] {
                if let r = name.range(of: cut) {
                    name = String(name[..<r.lowerBound])
                }
            }
            for suffix in ["表面", "晶格", "附近", "区"] where name.hasSuffix(suffix) {
                name = String(name.dropLast(suffix.count))
            }
            // 动词/方位残片不是电极名：「向阴极移动」「穿过电解质到
            // 正极区」「铁钉表面水膜」直接弃用该候选
            let junk = ["向", "穿", "经", "进入", "移动", "水膜", "负载",
                        "电解质", "溶液", "表面", "到达", "生成"]
            if junk.contains(where: { name.contains($0) }) { continue }
            // 「铁片阴极」→「铁片」；只剩单字时保留角色：「碳正极」
            for roleWord in ["负极", "正极", "阴极", "阳极"]
            where name.hasSuffix(roleWord)
                && name.count > roleWord.count + 1 {
                name = String(name.dropLast(roleWord.count))
            }
            let generic: Set<String> = ["", "负极", "正极", "阴极", "阳极",
                                        "电源", "溶液", "盐桥", "电极"]
            if !generic.contains(name), name.count >= 2,
               name.count <= 8 { return name }
        }
        // 仪器清单兜底：仅当电极类器材唯一时才用（多件时顺序不可靠，
        // 宁可用角色名「钻进阴极」也不把阳极铜板安到阴极头上）
        let electrodeApparatus = apparatus.filter { name in
            ["片", "板", "钉", "电极"].contains { name.contains($0) }
        }
        if electrodeApparatus.count == 1,
           let hit = electrodeApparatus.first, hit != "电极" {
            return hit
        }
        return role
    }
}

// MARK: - 相机路径状态机（纯逻辑，tick 驱动，可脚本自检）

enum DivePhase: Equatable {
    case idle        // 微观全景 / 宏观（未钻进）
    case divingIn    // 推近穿玻璃中（手势接管禁用）
    case dived       // 已落到表面，自由 orbit（中心=表面焦点）
    case divingOut   // 返回宏观拉回中（手势接管禁用）
}

struct DivePose {
    var position: Vec3
    var focus: Vec3
}

final class DiveCameraRig {
    private(set) var phase: DivePhase = .idle
    private(set) var target: DiveTarget?
    /// 强调粒子/解说可见度 0（全景）→ 1（表面），随过渡平滑
    private(set) var visibility: Double = 0
    var isTransitioning: Bool { phase == .divingIn || phase == .divingOut }

    private var from = DivePose(position: Vec3(x: 0, y: 0, z: 10),
                                focus: Vec3(x: 0, y: 0, z: 0))
    private var control = Vec3(x: 0, y: 1, z: 6)
    private var to = DivePose(position: Vec3(x: 0, y: 0, z: 10),
                              focus: Vec3(x: 0, y: 0, z: 0))
    private var fromVisibility = 0.0
    private var toVisibility = 0.0
    private var elapsed = 0.0
    private var duration = 1.9

    /// 开始钻进（或已钻进一极时横移钻进另一极：路径自动抬高拉回再推入）
    func start(to target: DiveTarget, from current: DivePose,
               duration: Double = 1.9) {
        self.target = target
        begin(from: current,
              to: DivePose(position: target.cameraPosition,
                           focus: target.focus),
              duration: duration, phase: .divingIn, visibility: 1)
    }

    /// 返回宏观/全景：反向路径拉回全景位姿
    func startReturn(from current: DivePose, to overview: DivePose,
                     duration: Double = 1.7) {
        begin(from: current, to: overview, duration: duration,
              phase: .divingOut, visibility: 0)
    }

    /// 立即取消（换一杯/重新开始/离页）：回全景态，不留半截过渡
    func cancel() {
        phase = .idle
        target = nil
        visibility = 0
        elapsed = 0
    }

    private func begin(from: DivePose, to: DivePose, duration: Double,
                       phase: DivePhase, visibility: Double) {
        self.from = from
        self.to = to
        self.duration = max(duration, 0.1)
        self.phase = phase
        fromVisibility = self.visibility
        toVisibility = visibility
        elapsed = 0
        // 贝塞尔控制点：中点向前上方抬起，相机从玻璃正面穿入，
        // 不斜切极板/导线；两极横移时抬得更高，先拉回再推入
        let crossSide = from.focus.x * to.focus.x < -0.5
        control = Vec3(
            x: (from.position.x + to.position.x) / 2,
            y: max(from.position.y, to.position.y) + (crossSide ? 1.5 : 0.7),
            z: max(from.position.z, to.position.z) * 0.55
                + (crossSide ? 2.2 : 1.5))
    }

    /// 每帧推进（dt 秒）；过渡中返回当前位姿，否则 nil。
    /// easeInOut 三次曲线：起步慢、穿玻璃时快、落到表面前减速停稳。
    func update(dt: Double) -> DivePose? {
        guard isTransitioning else { return nil }
        elapsed += max(dt, 0)
        let raw = min(elapsed / duration, 1)
        let e = Self.easeInOut(raw)
        visibility = fromVisibility + (toVisibility - fromVisibility) * e
        let position = Self.quadraticBezier(from.position, control,
                                            to.position, e)
        let focus = Vec3(
            x: from.focus.x + (to.focus.x - from.focus.x) * e,
            y: from.focus.y + (to.focus.y - from.focus.y) * e,
            z: from.focus.z + (to.focus.z - from.focus.z) * e)
        if raw >= 1 {
            phase = phase == .divingIn ? .dived : .idle
            if phase == .idle { target = nil }
            visibility = toVisibility
            return to
        }
        return DivePose(position: position, focus: focus)
    }

    /// 过渡进度 0...1（FOV 呼吸等效果用），非过渡时 0
    var transitionProgress: Double {
        isTransitioning ? min(elapsed / duration, 1) : 0
    }

    static func easeInOut(_ t: Double) -> Double {
        let x = min(max(t, 0), 1)
        return x < 0.5 ? 4 * x * x * x
            : 1 - pow(-2 * x + 2, 3) / 2
    }

    static func quadraticBezier(_ a: Vec3, _ c: Vec3, _ b: Vec3,
                                _ t: Double) -> Vec3 {
        let u = 1 - t
        return a * (u * u) + c * (2 * u * t) + b * (t * t)
    }

    /// 近裁面动态调整：贴近表面/玻璃时缩小，避免切面穿帮；
    /// 全景恢复 0.1 保深度精度。distance = 相机到焦点距离。
    static func zNear(distance: Double) -> Double {
        min(max(distance * 0.04, 0.01), 0.1)
    }

    /// 玻璃淡出因子：相机水平半径进入 3.6→2.55 时玻璃渐隐，
    /// 穿壁瞬间已近乎透明，不出现硬切面；拉回时自动恢复。
    static func glassFade(horizontalRadius r: Double) -> Double {
        let t = min(max((r - 2.55) / (3.6 - 2.55), 0), 1)
        return 0.06 + 0.94 * t * t * (3 - 2 * t)
    }

    /// 溶液淡出因子：进入溶液体积后保留三成 tint（水下感），
    /// 不把表面粒子糊在浓色液体里。
    static func liquidFade(horizontalRadius r: Double) -> Double {
        let t = min(max((r - 2.3) / (3.1 - 2.3), 0), 1)
        return 0.30 + 0.70 * t * t * (3 - 2 * t)
    }
}
