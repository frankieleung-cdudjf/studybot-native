import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - 模型本地优化（防发烫 / 防闪退）：画质分档 + 帧率上限 + 纹理降采样
//        + LOD + 低功耗模式 + 内存释放 + 解析/模型缓存，设置页可调。
//
// 生效路径：True3DEngine 的贴图加载（降采样）、几何段数（LOD）、粒子出生率、
// 阴影贴图、HDR/Bloom、SCNView 帧率与抗锯齿全部读取 RenderSettings.shared；
// 设备发烫（thermalState serious/critical）时自动再降一档，防发烫优先。

enum RenderQuality: String, CaseIterable {
    case smooth = "流畅"
    case balanced = "均衡"
    case fine = "精细"
    case lowPower = "低功耗"

    var note: String {
        switch self {
        case .smooth: return "60 帧 · 纹理上限 1024 · 低 LOD，适合长时间刷题看模型"
        case .balanced: return "60 帧 · 纹理上限 2048 高清 · 中 LOD，默认推荐"
        case .fine: return "60 帧上限 · 纹理上限 4096 吃满高清资产 · 高 LOD，画面最细腻"
        case .lowPower: return "30 帧 · 纹理上限 1024 · 粒子与阴影大幅削减，最省电防发烫"
        }
    }
}

final class RenderSettings: ObservableObject {
    static let shared = RenderSettings()

    @Published var quality: RenderQuality {
        didSet { persist(); clearRenderCaches() }
    }
    /// 帧率上限覆盖（0 = 跟随画质档；30 / 60，硬上限 60）
    @Published var fpsCap: Int { didSet { persist() } }
    /// 纹理上限覆盖（0 = 跟随画质档；0.5→1024 / 0.75→2048 / 1.0→4096，
    /// 存档值沿用旧比例以兼容已保存设置，语义为长边上限档位）
    @Published var textureScale: Double {
        didSet { persist(); clearRenderCaches() }
    }
    /// LOD 覆盖（-1 = 跟随画质档；0 低 / 1 中 / 2 高）
    @Published var lodLevel: Int {
        didSet { persist(); clearRenderCaches() }
    }
    @Published var lowPowerMode: Bool { didSet { persist() } }
    @Published var shadowsEnabled: Bool { didSet { persist() } }
    @Published private(set) var thermalNote: String = ""

    private enum Keys {
        static let quality = "chem.render.quality"
        static let fpsCap = "chem.render.fpsCap"
        static let textureScale = "chem.render.textureScale"
        static let lodLevel = "chem.render.lodLevel"
        static let lowPower = "chem.render.lowPower"
        static let shadows = "chem.render.shadows"
    }

    private init() {
        let d = UserDefaults.standard
        quality = RenderQuality(rawValue: d.string(forKey: Keys.quality) ?? "")
            ?? .balanced
        fpsCap = d.integer(forKey: Keys.fpsCap)
        textureScale = d.double(forKey: Keys.textureScale)
        lodLevel = d.object(forKey: Keys.lodLevel) == nil
            ? -1 : d.integer(forKey: Keys.lodLevel)
        lowPowerMode = d.bool(forKey: Keys.lowPower)
        shadowsEnabled = d.object(forKey: Keys.shadows) == nil
            ? true : d.bool(forKey: Keys.shadows)
        updateThermalNote()
        NotificationCenter.default.addObserver(
            forName: ProcessInfo.thermalStateDidChangeNotification,
            object: nil, queue: .main) { [weak self] _ in
            self?.updateThermalNote()
            self?.objectWillChange.send()
        }
        // 内存警告时主动释放贴图/材质/几何/解析缓存，防闪退
        NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil, queue: .main) { _ in
            Chem3D.clearAllCaches()
        }
    }

    private func persist() {
        let d = UserDefaults.standard
        d.set(quality.rawValue, forKey: Keys.quality)
        d.set(fpsCap, forKey: Keys.fpsCap)
        d.set(textureScale, forKey: Keys.textureScale)
        d.set(lodLevel, forKey: Keys.lodLevel)
        d.set(lowPowerMode, forKey: Keys.lowPower)
        d.set(shadowsEnabled, forKey: Keys.shadows)
    }

    private func updateThermalNote() {
        switch ProcessInfo.processInfo.thermalState {
        case .serious:
            thermalNote = "设备温度偏高，已自动降帧、纹理封顶 1024 并削减粒子防发烫。"
        case .critical:
            thermalNote = "设备温度过高，已自动切到最低渲染负载（纹理封顶 512）防发烫。"
        default:
            thermalNote = ""
        }
    }

    private var thermalLevel: Int {
        switch ProcessInfo.processInfo.thermalState {
        case .critical: return 2
        case .serious: return 1
        default: return 0
        }
    }
    private var powerSaving: Bool {
        lowPowerMode || quality == .lowPower
            || ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    // MARK: 生效参数（画质档 → 单项覆盖 → 低功耗/发烫再降档）

    var effectiveFPS: Int {
        var fps: Int
        if fpsCap > 0 {
            fps = fpsCap
        } else {
            switch quality {
            case .smooth, .balanced: fps = 60
            case .fine: fps = 60
            case .lowPower: fps = 30
            }
        }
        if powerSaving { fps = min(fps, 30) }
        if thermalLevel >= 1 { fps = min(fps, 30) }
        // 硬上限 60 帧：CG 质感靠材质/光影而非高刷，防发烫优先
        return min(fps, 60)
    }

    /// 纹理降采样目标边长（px，长边上限）：吃满高清资产——
    /// 精细 4096 / 均衡（默认）2048 / 流畅 1024 / 低功耗 1024；
    /// 单项覆盖 0.5→1024、0.75→2048、1.0→4096（存档兼容旧比例）。
    /// 封顶红线：低功耗封顶 1024、发烫 serious 封顶 1024、
    /// critical 封顶 512（覆盖与画质档都不得突破）。
    var textureMaxDimension: CGFloat {
        var cap: CGFloat
        if textureScale > 0 {
            cap = textureScale <= 0.5 ? 1024 : (textureScale < 1 ? 2048 : 4096)
        } else {
            switch quality {
            case .smooth, .lowPower: cap = 1024
            case .balanced: cap = 2048
            case .fine: cap = 4096
            }
        }
        if powerSaving { cap = min(cap, 1024) }
        if thermalLevel == 1 { cap = min(cap, 1024) }
        if thermalLevel >= 2 { cap = min(cap, 512) }
        return cap
    }
    /// 环境 IBL 图上限：豁免普通纹理降采样保暗场层次——均衡档保
    /// 2048、精细档 4096x2048 环境图吃满 4096；但低功耗/发烫封顶
    /// 不豁免（与 textureMaxDimension 同红线）。
    var environmentTextureMaxDimension: CGFloat {
        var cap = max(textureMaxDimension, 2048)
        if powerSaving { cap = min(cap, 1024) }
        if thermalLevel == 1 { cap = min(cap, 1024) }
        if thermalLevel >= 2 { cap = min(cap, 512) }
        return cap
    }
    /// 生效纹理上限占 4096 原始资产的比例（设置页展示/旧调用兼容）
    var effectiveTextureScale: Double {
        Double(textureMaxDimension) / 4096
    }

    var effectiveLOD: Int {
        var lod = lodLevel >= 0 ? lodLevel : {
            switch quality {
            case .smooth, .lowPower: return 0
            case .balanced: return 1
            case .fine: return 2
            }
        }()
        if powerSaving { lod = min(lod, 0) }
        if thermalLevel >= 2 { lod = 0 }
        return lod
    }
    /// 几何段数缩放（LOD）
    var segmentScale: Double {
        switch effectiveLOD {
        case 0: return 0.45
        case 1: return 0.72
        default: return 1.0
        }
    }
    /// 粒子出生率缩放
    var particleScale: Double {
        var scale: Double
        switch quality {
        case .smooth: scale = 0.55
        case .balanced: scale = 0.8
        case .fine: scale = 1.0
        case .lowPower: scale = 0.35
        }
        if powerSaving { scale = min(scale, 0.35) }
        if thermalLevel == 1 { scale *= 0.6 }
        if thermalLevel >= 2 { scale *= 0.4 }
        return scale
    }
    var effectiveShadows: Bool {
        shadowsEnabled && !powerSaving && thermalLevel < 2
    }
    var shadowMapSize: CGFloat {
        // 1024 封顶 + 接触阴影贴图补层次，不用 2048 大阴影图换发热
        effectiveLOD == 0 ? 768 : 1024
    }
    /// 抗锯齿档位上限（0 关 / 2，封顶 2x 防发烫）
    var antialiasingCap: Int {
        if powerSaving || thermalLevel >= 1 { return 0 }
        switch quality {
        case .smooth, .balanced, .fine: return 2
        case .lowPower: return 0
        }
    }
    var hdrEnabled: Bool { !powerSaving && thermalLevel == 0 }
    /// 定制着色器（玻璃/液体/拉丝金属/表盘）开关：每像素少量
    /// pow/sin 无新增采样，serious 发烫保留保质感；critical
    /// 发烫时新建材质不再挂着色器（与 HDR/Bloom 同降档线）。
    /// 已建材质不热切换，画质/温度恢复后清缓存重建时生效。
    var shaderEffectsEnabled: Bool { thermalLevel < 2 }

    func clearRenderCaches() {
        Chem3D.clearAllCaches()
    }
}

// MARK: - 学习进度与错题（本地持久化，可 JSON 导入导出）

struct QuestionRecord: Codable, Hashable {
    var attempts: Int = 0
    var correct: Int = 0
    var wrong: Int = 0
    var lastCorrect: Bool = false
    var inWrongBook: Bool = false
    var updatedAt: Double = 0   // 时间戳（秒）
}

final class ProgressStore: ObservableObject {
    static let shared = ProgressStore()

    @Published private(set) var viewedCompounds: Set<String> = []
    @Published private(set) var viewedReactions: Set<String> = []
    @Published private(set) var viewedCheckpoints: Set<String> = []
    @Published private(set) var viewedExperiments: Set<String> = []
    @Published private(set) var questionRecords: [String: QuestionRecord] = [:]

    private enum Keys {
        static let compounds = "chem.progress.compounds"
        static let reactions = "chem.progress.reactions"
        static let checkpoints = "chem.progress.checkpoints"
        static let experiments = "chem.progress.experiments"
        static let questions = "chem.progress.questions"
    }

    private init() {
        viewedCompounds = Self.readSet(Keys.compounds)
        viewedReactions = Self.readSet(Keys.reactions)
        viewedCheckpoints = Self.readSet(Keys.checkpoints)
        viewedExperiments = Self.readSet(Keys.experiments)
        if let raw = UserDefaults.standard.data(forKey: Keys.questions),
           let decoded = try? JSONDecoder().decode(
               [String: QuestionRecord].self, from: raw) {
            questionRecords = decoded
        }
    }

    var wrongQuestionIDs: [String] {
        questionRecords.filter { $0.value.inWrongBook }
            .sorted { $0.value.updatedAt > $1.value.updatedAt }
            .map(\.key)
    }
    var answeredCount: Int { questionRecords.values.reduce(0) { $0 + $1.attempts } }
    var correctCount: Int { questionRecords.values.reduce(0) { $0 + $1.correct } }

    func markViewedCompound(_ id: String) {
        guard viewedCompounds.insert(id).inserted else { return }
        Self.writeSet(viewedCompounds, key: Keys.compounds)
    }
    func markViewedReaction(_ id: String) {
        guard viewedReactions.insert(id).inserted else { return }
        Self.writeSet(viewedReactions, key: Keys.reactions)
    }
    func markViewedCheckpoint(_ name: String) {
        guard viewedCheckpoints.insert(name).inserted else { return }
        Self.writeSet(viewedCheckpoints, key: Keys.checkpoints)
    }
    func markViewedExperiment(_ id: String) {
        guard viewedExperiments.insert(id).inserted else { return }
        Self.writeSet(viewedExperiments, key: Keys.experiments)
    }

    /// 例题作答记录：答错进错题本，答对移出错题本
    func recordAnswer(questionID: String, correct: Bool) {
        var record = questionRecords[questionID] ?? QuestionRecord()
        record.attempts += 1
        if correct {
            record.correct += 1
            record.inWrongBook = false
        } else {
            record.wrong += 1
            record.inWrongBook = true
        }
        record.lastCorrect = correct
        record.updatedAt = Date().timeIntervalSince1970
        questionRecords[questionID] = record
        persistQuestions()
    }

    func removeFromWrongBook(_ questionID: String) {
        guard var record = questionRecords[questionID] else { return }
        record.inWrongBook = false
        questionRecords[questionID] = record
        persistQuestions()
    }
    func clearWrongBook() {
        for key in questionRecords.keys {
            questionRecords[key]?.inWrongBook = false
        }
        persistQuestions()
    }

    private func persistQuestions() {
        if let raw = try? JSONEncoder().encode(questionRecords) {
            UserDefaults.standard.set(raw, forKey: Keys.questions)
        }
    }
    private static func readSet(_ key: String) -> Set<String> {
        guard let raw = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([String].self, from: raw)
        else { return [] }
        return Set(list)
    }
    private static func writeSet(_ set: Set<String>, key: String) {
        if let raw = try? JSONEncoder().encode(Array(set).sorted()) {
            UserDefaults.standard.set(raw, forKey: key)
        }
    }

    // MARK: 备份合并（导入校验后调用）

    func applyBackup(_ backup: ProgressBackup, merge: Bool) {
        if merge {
            viewedCompounds.formUnion(backup.progress.viewedCompounds)
            viewedReactions.formUnion(backup.progress.viewedReactions)
            viewedCheckpoints.formUnion(backup.progress.viewedCheckpoints)
            viewedExperiments.formUnion(backup.progress.viewedExperiments)
            for (id, incoming) in backup.questions {
                if let existing = questionRecords[id] {
                    var merged = existing
                    merged.attempts = max(existing.attempts, incoming.attempts)
                    merged.correct = max(existing.correct, incoming.correct)
                    merged.wrong = max(existing.wrong, incoming.wrong)
                    if incoming.updatedAt >= existing.updatedAt {
                        merged.lastCorrect = incoming.lastCorrect
                        merged.inWrongBook = incoming.inWrongBook
                        merged.updatedAt = incoming.updatedAt
                    }
                    questionRecords[id] = merged
                } else {
                    questionRecords[id] = incoming
                }
            }
        } else {
            viewedCompounds = Set(backup.progress.viewedCompounds)
            viewedReactions = Set(backup.progress.viewedReactions)
            viewedCheckpoints = Set(backup.progress.viewedCheckpoints)
            viewedExperiments = Set(backup.progress.viewedExperiments)
            questionRecords = backup.questions
        }
        Self.writeSet(viewedCompounds, key: Keys.compounds)
        Self.writeSet(viewedReactions, key: Keys.reactions)
        Self.writeSet(viewedCheckpoints, key: Keys.checkpoints)
        Self.writeSet(viewedExperiments, key: Keys.experiments)
        persistQuestions()
    }
}

// MARK: - JSON 进度备份（收藏 / 学习进度 / 错题，合并导入校验）

struct ProgressBackup: Codable {
    struct Favorites: Codable {
        var compounds: [String] = []
        var experiments: [String] = []
        var reactions: [String] = []
        var formulas: [String] = []
        var topics: [String] = []
        enum CodingKeys: String, CodingKey {
            case compounds, experiments, reactions, formulas, topics
        }
        init(compounds: [String] = [], experiments: [String] = [],
             reactions: [String] = [], formulas: [String] = [],
             topics: [String] = []) {
            self.compounds = compounds; self.experiments = experiments
            self.reactions = reactions; self.formulas = formulas
            self.topics = topics
        }
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            compounds = try c.decodeIfPresent([String].self, forKey: .compounds) ?? []
            experiments = try c.decodeIfPresent([String].self, forKey: .experiments) ?? []
            reactions = try c.decodeIfPresent([String].self, forKey: .reactions) ?? []
            formulas = try c.decodeIfPresent([String].self, forKey: .formulas) ?? []
            topics = try c.decodeIfPresent([String].self, forKey: .topics) ?? []
        }
    }
    struct Progress: Codable {
        var viewedCompounds: [String] = []
        var viewedReactions: [String] = []
        var viewedCheckpoints: [String] = []
        var viewedExperiments: [String] = []
        enum CodingKeys: String, CodingKey {
            case viewedCompounds, viewedReactions, viewedCheckpoints, viewedExperiments
        }
        init(viewedCompounds: [String] = [], viewedReactions: [String] = [],
             viewedCheckpoints: [String] = [], viewedExperiments: [String] = []) {
            self.viewedCompounds = viewedCompounds
            self.viewedReactions = viewedReactions
            self.viewedCheckpoints = viewedCheckpoints
            self.viewedExperiments = viewedExperiments
        }
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            viewedCompounds = try c.decodeIfPresent([String].self, forKey: .viewedCompounds) ?? []
            viewedReactions = try c.decodeIfPresent([String].self, forKey: .viewedReactions) ?? []
            viewedCheckpoints = try c.decodeIfPresent([String].self, forKey: .viewedCheckpoints) ?? []
            viewedExperiments = try c.decodeIfPresent([String].self, forKey: .viewedExperiments) ?? []
        }
    }
    var app: String = "化境ChemX"
    var version: Int = 1
    var exportedAt: String = ""
    var favorites: Favorites = Favorites()
    var progress: Progress = Progress()
    var questions: [String: QuestionRecord] = [:]

    // 容错解码：旧版/部分备份缺字段时用默认值，不整份拒绝
    enum CodingKeys: String, CodingKey {
        case app, version, exportedAt, favorites, progress, questions
    }
    init(app: String = "化境ChemX", version: Int = 1, exportedAt: String = "",
         favorites: Favorites = Favorites(), progress: Progress = Progress(),
         questions: [String: QuestionRecord] = [:]) {
        self.app = app; self.version = version; self.exportedAt = exportedAt
        self.favorites = favorites; self.progress = progress
        self.questions = questions
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        app = try c.decodeIfPresent(String.self, forKey: .app) ?? ""
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 0
        exportedAt = try c.decodeIfPresent(String.self, forKey: .exportedAt) ?? ""
        favorites = try c.decodeIfPresent(Favorites.self, forKey: .favorites)
            ?? Favorites()
        progress = try c.decodeIfPresent(Progress.self, forKey: .progress)
            ?? Progress()
        questions = try c.decodeIfPresent([String: QuestionRecord].self,
                                          forKey: .questions) ?? [:]
    }

    var summary: String {
        let fav = favorites.compounds.count + favorites.experiments.count
            + favorites.reactions.count + favorites.formulas.count
            + favorites.topics.count
        let viewed = progress.viewedCompounds.count + progress.viewedReactions.count
            + progress.viewedCheckpoints.count + progress.viewedExperiments.count
        let wrong = questions.values.filter(\.inWrongBook).count
        return "收藏 \(fav) 条 · 学习进度 \(viewed) 条 · 例题记录 \(questions.count) 题（错题 \(wrong) 道）"
    }

    /// 导入校验：结构、版本、字段类型与数量上限，损坏文件直接拒绝不破坏现有数据
    static func validate(data: Data) throws -> ProgressBackup {
        let backup: ProgressBackup
        do {
            backup = try JSONDecoder().decode(ProgressBackup.self, from: data)
        } catch {
            throw BackupError.invalid("文件不是化境ChemX 的进度备份 JSON，或已损坏。")
        }
        guard backup.app == "化境ChemX" else {
            throw BackupError.invalid("备份来源不是化境ChemX，已拒绝导入。")
        }
        guard (1...3).contains(backup.version) else {
            throw BackupError.invalid("备份版本 \(backup.version) 不受支持，请更新 App 后再导入。")
        }
        let totalIDs = backup.favorites.compounds.count
            + backup.favorites.experiments.count
            + backup.favorites.reactions.count
            + backup.favorites.formulas.count
            + backup.favorites.topics.count
            + backup.progress.viewedCompounds.count
            + backup.progress.viewedReactions.count
            + backup.progress.viewedCheckpoints.count
            + backup.progress.viewedExperiments.count
            + backup.questions.count
        guard totalIDs <= 100_000 else {
            throw BackupError.invalid("备份条目数量异常（\(totalIDs) 条），已拒绝导入。")
        }
        for record in backup.questions.values {
            guard record.attempts >= 0, record.correct >= 0, record.wrong >= 0,
                  record.correct + record.wrong <= record.attempts + 1000 else {
                throw BackupError.invalid("备份中的例题记录数据异常，已拒绝导入。")
            }
        }
        return backup
    }
}

enum BackupError: LocalizedError {
    case invalid(String)
    var errorDescription: String? {
        switch self {
        case .invalid(let message): return message
        }
    }
}

struct JSONBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

// MARK: - 设置页（画质性能 / 学习进度 / 收藏 / JSON 备份 / 关于）

struct SettingsView: View {
    @EnvironmentObject private var store: DataStore
    @ObservedObject private var render = RenderSettings.shared
    @ObservedObject private var progress = ProgressStore.shared
    @AppStorage(AppearanceMode.storageKey) private var appearanceRaw =
        AppearanceMode.system.rawValue

    @State private var exporting = false
    @State private var importing = false
    @State private var pendingBackup: ProgressBackup? = nil
    @State private var alertMessage: String? = nil
    @State private var cacheMessage: String? = nil

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                appearanceSection.staggered(0)
                qualitySection.staggered(1)
                performanceSection.staggered(2)
                progressSection.staggered(3)
                backupSection.staggered(4)
                aboutSection.staggered(5)
            }
            .readableContentWidth()
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
        .fileExporter(isPresented: $exporting,
                      document: JSONBackupDocument(data: exportData()),
                      contentType: .json,
                      defaultFilename: "化境ChemX-进度备份") { result in
            switch result {
            case .success:
                alertMessage = "进度备份已导出（收藏、学习进度、错题，不含任何账号信息）。"
            case .failure(let error):
                alertMessage = "导出失败：\(error.localizedDescription)"
            }
        }
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.json],
                      allowsMultipleSelection: false) { result in
            handleImport(result)
        }
        .confirmationDialog(
            "导入进度备份",
            isPresented: Binding(get: { pendingBackup != nil },
                                 set: { if !$0 { pendingBackup = nil } }),
            titleVisibility: .visible) {
            Button("合并导入（推荐）") { applyPending(merge: true) }
            Button("覆盖导入", role: .destructive) { applyPending(merge: false) }
            Button("取消", role: .cancel) { pendingBackup = nil }
        } message: {
            Text(pendingBackup.map {
                "校验通过：\($0.summary)。合并导入取并集、数值取较大者，不会丢失现有进度；覆盖导入将以备份替换现有收藏与进度。"
            } ?? "")
        }
        .alert("提示", isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } })) {
            Button("好", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
    }

    // MARK: 外观三档（跟随系统 / 浅色 / 深色）

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("外观", systemImage: chemSymbol("circle.lefthalf.filled"))
                .font(.headline).foregroundStyle(Theme.teal)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(AppearanceMode.allCases, id: \.self) { mode in
                    let selected = appearanceRaw == mode.rawValue
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.78)) {
                            appearanceRaw = mode.rawValue
                        }
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: mode.icon)
                                .font(.title3)
                                .foregroundStyle(selected ? Color.white : Theme.teal)
                            Text(mode.label)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(selected ? Color.white : Color.primary)
                                .lineLimit(1).minimumScaleFactor(0.8)
                            if selected {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.caption).foregroundStyle(.white)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 84)
                        .padding(.vertical, 8)
                        .background(selected
                                    ? AnyShapeStyle(Theme.heroGradient)
                                    : AnyShapeStyle(Theme.cardMuted),
                                    in: RoundedRectangle(cornerRadius: 16,
                                                         style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16,
                                                  style: .continuous)
                            .stroke(selected ? Color.clear : Theme.cardStroke,
                                    lineWidth: 1))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle(scale: 0.96))
                    .accessibilityLabel("外观：\(mode.label)")
                    .accessibilityAddTraits(selected ? [.isSelected] : [])
                }
            }
            Text((AppearanceMode(rawValue: appearanceRaw) ?? .system).note
                 + "。3D 实验舞台保持深色 CG 质感，页面随外观切换。")
                .font(.footnote).foregroundStyle(.secondary).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .chemCard()
    }

    // MARK: 画质分档

    private var qualitySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("3D 画质", systemImage: chemSymbol("cube.transparent.fill"))
                .font(.headline).foregroundStyle(Theme.teal)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(RenderQuality.allCases, id: \.self) { quality in
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.78)) {
                            render.quality = quality
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text(quality.rawValue)
                                    .font(.headline)
                                    .foregroundStyle(render.quality == quality
                                                     ? Color.white : Color.primary)
                                if render.quality == quality {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.white)
                                }
                            }
                            Text(quality.note)
                                .font(.caption)
                                .foregroundStyle(render.quality == quality
                                                 ? Color.white.opacity(0.9)
                                                 : Color.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 76, alignment: .topLeading)
                        .padding(12)
                        .background(render.quality == quality
                                    ? AnyShapeStyle(Theme.heroGradient)
                                    : AnyShapeStyle(Theme.background.opacity(0.6)),
                                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle(scale: 0.96))
                    .accessibilityAddTraits(render.quality == quality ? [.isSelected] : [])
                }
            }
            if !render.thermalNote.isEmpty {
                Label(render.thermalNote, systemImage: chemSymbol("thermometer.sun.fill"))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("当前生效：\(render.effectiveFPS) 帧上限 · 纹理上限 \(Int(render.textureMaxDimension))px · LOD \(["低", "中", "高"][render.effectiveLOD]) · 粒子 \(Int(render.particleScale * 100))% · 阴影\(render.effectiveShadows ? "开" : "关")。切换画质会释放模型缓存，下次打开 3D 时按新档位重建。")
                .font(.footnote).foregroundStyle(.secondary).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .chemCard()
    }

    // MARK: 性能单项

    private var performanceSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("性能与防发烫", systemImage: chemSymbol("gauge.with.dots.needle.33percent"))
                .font(.headline).foregroundStyle(Theme.teal)
                .padding(.bottom, 4)

            settingRow(title: "低功耗模式",
                       subtitle: "强制 30 帧、纹理封顶 1024、削减粒子与阴影") {
                Toggle("", isOn: $render.lowPowerMode).labelsHidden()
            }
            Divider()
            settingRow(title: "阴影",
                       subtitle: "关闭可明显降低 GPU 负载与发热") {
                Toggle("", isOn: $render.shadowsEnabled).labelsHidden()
            }
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                Text("帧率上限").font(.subheadline.weight(.semibold))
                ChipRow(options: ["跟随画质", "30 帧", "60 帧"],
                        selection: fpsBinding)
            }
            .padding(.vertical, 6)
            VStack(alignment: .leading, spacing: 8) {
                Text("纹理上限（长边 px）").font(.subheadline.weight(.semibold))
                ChipRow(options: ["跟随画质", "1024", "2048", "4096 原始"],
                        selection: textureBinding)
            }
            .padding(.vertical, 6)
            VStack(alignment: .leading, spacing: 8) {
                Text("模型 LOD（几何精细度）").font(.subheadline.weight(.semibold))
                ChipRow(options: ["跟随画质", "低", "中", "高"],
                        selection: lodBinding)
            }
            .padding(.vertical, 6)
            Divider()
            Button {
                Chem3D.clearAllCaches()
                cacheMessage = "已释放贴图、材质、几何、OBJ 解析与方程式解析缓存；下次打开 3D 会按需重建。"
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "memorychip").foregroundStyle(Theme.teal)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("释放模型缓存").font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text("内存紧张或切换画质后手动释放，防闪退")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold)).foregroundStyle(.secondary)
                }
                .frame(minHeight: 52).contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.98))
            if let cacheMessage {
                Text(cacheMessage).font(.footnote).foregroundStyle(Theme.teal)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .chemCard()
    }

    private func settingRow<Control: View>(title: String, subtitle: String,
                                           @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(subtitle).font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            control()
        }
        .frame(minHeight: 52)
    }

    private var fpsBinding: Binding<String> {
        Binding(get: {
            switch render.fpsCap {
            case 30: return "30 帧"
            case 60, 120: return "60 帧"  // 旧存档 120 归一到 60
            default: return "跟随画质"
            }
        }, set: { value in
            render.fpsCap = ["30 帧": 30, "60 帧": 60][value] ?? 0
        })
    }
    private var textureBinding: Binding<String> {
        // 存档值沿用旧比例（0.5/0.75/1.0），映射为上限 1024/2048/4096
        Binding(get: {
            switch render.textureScale {
            case 0.5: return "1024"
            case 0.75: return "2048"
            case 1.0: return "4096 原始"
            default: return "跟随画质"
            }
        }, set: { value in
            render.textureScale = ["1024": 0.5, "2048": 0.75,
                                   "4096 原始": 1.0][value] ?? 0
        })
    }
    private var lodBinding: Binding<String> {
        Binding(get: {
            switch render.lodLevel {
            case 0: return "低"
            case 1: return "中"
            case 2: return "高"
            default: return "跟随画质"
            }
        }, set: { value in
            render.lodLevel = ["低": 0, "中": 1, "高": 2][value] ?? -1
        })
    }

    // MARK: 学习进度与收藏

    private var progressSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("学习进度", systemImage: "chart.line.uptrend.xyaxis")
                .font(.headline).foregroundStyle(Theme.teal)
                .padding(.bottom, 4)
            InfoRow(label: "看过的物质", value: "\(progress.viewedCompounds.count) 种")
            Divider()
            InfoRow(label: "看过的反应", value: "\(progress.viewedReactions.count) 条")
            Divider()
            InfoRow(label: "看过的考点", value: "\(progress.viewedCheckpoints.count) 个")
            Divider()
            InfoRow(label: "例题作答",
                    value: "\(progress.answeredCount) 次 · 答对 \(progress.correctCount) 次")
            Divider()
            NavigationLink { WrongQuestionsView() } label: {
                HStack(spacing: 10) {
                    Image(systemName: chemSymbol("exclamationmark.book.closed.fill"))
                        .foregroundStyle(Color.red)
                    Text("错题本").font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Spacer()
                    TagChip(text: "\(progress.wrongQuestionIDs.count) 道",
                            tint: Color.red)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold)).foregroundStyle(.secondary)
                }
                .frame(minHeight: 52).contentShape(Rectangle())
            }.buttonStyle(PressableStyle(scale: 0.98))
            Divider()
            NavigationLink { FavoritesView() } label: {
                HStack(spacing: 10) {
                    Image(systemName: "star.fill").foregroundStyle(Theme.amber)
                    Text("我的收藏（实验 / 方程式 / 化合物 / 专题）")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    TagChip(text: "\(store.favoriteCount) 条")
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold)).foregroundStyle(.secondary)
                }
                .frame(minHeight: 52).contentShape(Rectangle())
            }.buttonStyle(PressableStyle(scale: 0.98))
        }
        .chemCard()
    }

    // MARK: JSON 备份

    private var backupSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("进度备份（JSON）", systemImage: "arrow.up.arrow.down.circle.fill")
                .font(.headline).foregroundStyle(Theme.teal)
            Text("导出收藏、学习进度与错题为 JSON 文件，换机或重装后合并导入恢复。导入先校验文件来源、版本与数据完整性，损坏文件会被拒绝且不破坏现有进度。")
                .font(.footnote).foregroundStyle(.secondary).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                Button { exporting = true } label: {
                    Label("导出 JSON", systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Theme.heroGradient, in: Capsule())
                }.buttonStyle(PressableStyle(scale: 0.97))
                Button { importing = true } label: {
                    Label("导入 JSON", systemImage: "square.and.arrow.down")
                        .font(.subheadline.weight(.bold)).foregroundStyle(Theme.teal)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Theme.teal.opacity(0.13), in: Capsule())
                        .overlay(Capsule().stroke(Theme.teal.opacity(0.4), lineWidth: 1))
                }.buttonStyle(PressableStyle(scale: 0.97))
            }
        }
        .chemCard()
    }

    private var aboutSection: some View {
        NavigationLink { AboutView() } label: {
            HStack(spacing: 12) {
                Image(systemName: "info.circle.fill").foregroundStyle(Theme.teal)
                VStack(alignment: .leading, spacing: 2) {
                    Text("关于化境ChemX").font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("内容规模与功能一览").font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold)).foregroundStyle(.secondary)
            }
            .frame(minHeight: 52).contentShape(Rectangle())
            .chemCard()
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }

    // MARK: 备份读写

    private func exportData() -> Data {
        let formatter = ISO8601DateFormatter()
        let backup = ProgressBackup(
            app: "化境ChemX", version: 1,
            exportedAt: formatter.string(from: Date()),
            favorites: .init(compounds: Array(store.favCompounds).sorted(),
                             experiments: Array(store.favExperiments).sorted(),
                             reactions: Array(store.favReactions).sorted(),
                             formulas: Array(store.favFormulas).sorted(),
                             topics: Array(store.favTopics).sorted()),
            progress: .init(
                viewedCompounds: Array(progress.viewedCompounds).sorted(),
                viewedReactions: Array(progress.viewedReactions).sorted(),
                viewedCheckpoints: Array(progress.viewedCheckpoints).sorted(),
                viewedExperiments: Array(progress.viewedExperiments).sorted()),
            questions: progress.questionRecords)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? encoder.encode(backup)) ?? Data()
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            alertMessage = "导入失败：\(error.localizedDescription)"
        case .success(let urls):
            guard let url = urls.first else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                pendingBackup = try ProgressBackup.validate(data: data)
            } catch {
                alertMessage = error.localizedDescription
            }
        }
    }

    private func applyPending(merge: Bool) {
        guard let backup = pendingBackup else { return }
        store.applyFavorites(backup.favorites, merge: merge)
        progress.applyBackup(backup, merge: merge)
        pendingBackup = nil
        alertMessage = merge
            ? "合并导入完成：\(backup.summary)。"
            : "覆盖导入完成：\(backup.summary)。"
    }
}

// MARK: - 错题本

struct WrongQuestionsView: View {
    @ObservedObject private var progress = ProgressStore.shared
    @State private var confirmClear = false

    private var wrongQuestions: [ChemQuestion] {
        let byID = Dictionary(uniqueKeysWithValues:
            QuestionStore.shared.questions.map { ($0.id, $0) })
        return progress.wrongQuestionIDs.compactMap { byID[$0] }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("错题本 · \(wrongQuestions.count) 道")
                        .font(.title3.bold()).foregroundStyle(.white)
                    Text("例题答错自动收进这里；重做答对后自动移出。选择题点选后提交判分，解答题展开分步解答后自评。")
                        .font(.footnote).foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient,
                            in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                if wrongQuestions.isEmpty {
                    EmptyStateView(icon: "checkmark.seal",
                                   title: "错题本是空的",
                                   message: "去物质中心、反应详情或考点页做例题，答错的题会自动收进这里。")
                } else {
                    ForEach(wrongQuestions) { question in
                        VStack(spacing: 8) {
                            QuestionCardView(question: question)
                            HStack {
                                if let record = progress.questionRecords[question.id] {
                                    Text("作答 \(record.attempts) 次 · 答错 \(record.wrong) 次")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("移出错题本") {
                                    progress.removeFromWrongBook(question.id)
                                }
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(Theme.teal)
                                .frame(minHeight: 44)
                            }
                        }
                    }
                    Button(role: .destructive) { confirmClear = true } label: {
                        Text("清空错题本")
                            .font(.subheadline.weight(.bold)).foregroundStyle(Color.red)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Color.red.opacity(0.10), in: Capsule())
                    }
                    .buttonStyle(PressableStyle(scale: 0.97))
                }
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85),
                       value: wrongQuestions.map(\.id))
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("错题本")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("清空错题本？", isPresented: $confirmClear,
                            titleVisibility: .visible) {
            Button("清空", role: .destructive) { progress.clearWrongBook() }
            Button("取消", role: .cancel) {}
        } message: {
            Text("只清空错题标记，作答记录与学习进度保留。")
        }
    }
}
