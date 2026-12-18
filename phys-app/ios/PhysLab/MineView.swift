import SwiftUI
import UniformTypeIdentifiers

/// 我的 Tab：收藏 / 学习进度 / JSON 导出导入 / 外观三档 / 工具入口 / 关于。
struct MineView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }

    @AppStorage(AppearanceMode.storageKey) private var appearanceRaw =
        AppearanceMode.system.rawValue
    @State private var exportURL: URL? = nil
    @State private var importing = false
    @State private var alertMessage: String? = nil

    private var favoriteTotal: Int {
        store.favoriteExperiments.count + store.favoriteModels.count
            + store.favoriteCheckpoints.count + store.favoriteFormulas.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                favoritesSection
                LazyVGrid(columns: PhysLayout.columns(regular: isRegular, minimum: 420),
                          alignment: .leading, spacing: 16) {
                    appearanceSection
                        .frame(maxHeight: .infinity, alignment: .top)
                    progressSection
                        .frame(maxHeight: .infinity, alignment: .top)
                    toolsSection
                        .frame(maxHeight: .infinity, alignment: .top)
                    aboutSection
                        .frame(maxHeight: .infinity, alignment: .top)
                }
            }
            .adaptivePage(regularMax: 980)
            .padding(.vertical, 16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("我的")
        .task { prepareExport() }
        .onChange(of: store.favorites) { _, _ in prepareExport() }
        .onChange(of: store.viewed) { _, _ in prepareExport() }
        .onChange(of: appearanceRaw) { _, _ in prepareExport() }
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.json],
                      allowsMultipleSelection: false) { result in
            handleImport(result)
        }
        .alert("进度备份", isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } })) {
            Button("好", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image("LaunchLogo")
                .resizable()
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text("物境PhysX").font(.title2.weight(.bold))
                Text("高中物理 · 看 · 调 · 练")
                    .font(.subheadline).foregroundStyle(.secondary)
                HStack(spacing: 14) {
                    Label("\(favoriteTotal) 收藏", systemImage: "star.fill")
                    Label("\(store.viewed.count) 已学", systemImage: "checkmark.circle.fill")
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.accent)
            }
            Spacer()
        }
        .physCard()
    }

    @ViewBuilder
    private var favoritesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "我的收藏", subtitle: "实验 / 模型 / 考点 / 公式",
                          color: Theme.amber)
            if favoriteTotal == 0 {
                EmptyStateView(icon: "star",
                               title: "还没有收藏",
                               message: "在实验、模型、考点详情页点星标即可收藏到这里。")
                    .physCard()
            } else {
                LazyVGrid(columns: PhysLayout.columns(regular: isRegular,
                                                      minimum: 380),
                          spacing: 12) {
                ForEach(store.favoriteExperiments) { e in
                    NavigationLink(value: e) { ExperimentRow(experiment: e) }
                        .buttonStyle(PressableStyle())
                }
                ForEach(store.favoriteModels) { m in
                    NavigationLink(value: m) { ModelRow(model: m) }
                        .buttonStyle(PressableStyle())
                }
                ForEach(store.favoriteCheckpoints) { cp in
                    NavigationLink(value: cp) { CheckpointRow(checkpoint: cp) }
                        .buttonStyle(PressableStyle())
                }
                ForEach(store.favoriteFormulas) { f in
                    NavigationLink(value: f) { FormulaRow(formula: f) }
                        .buttonStyle(PressableStyle())
                }
                }
            }
        }
    }

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "外观", subtitle: "跟随系统 / 浅色 / 深色三档")
            ForEach(AppearanceMode.allCases, id: \.rawValue) { mode in
                Button { appearanceRaw = mode.rawValue } label: {
                    HStack(spacing: 12) {
                        Image(systemName: mode.icon)
                            .foregroundStyle(Theme.accent)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(mode.label)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.primary)
                            Text(mode.note)
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if appearanceRaw == mode.rawValue {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }
        }
        .physCard()
    }

    private var progressSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "进度备份", subtitle: "JSON 导出 / 导入（导入默认合并，不覆盖）",
                          color: Color(red: 0.15, green: 0.72, blue: 0.40))
            Text("备份包含收藏、已学记录与外观设置，不含任何账号信息。可保存到文件或发给另一台设备导入恢复。")
                .font(.subheadline).foregroundStyle(.secondary)
            HStack(spacing: 12) {
                if let exportURL {
                    ShareLink(item: exportURL) {
                        Label("导出 JSON", systemImage: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                } else {
                    Button { prepareExport() } label: {
                        Label("导出 JSON", systemImage: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                }
                Button { importing = true } label: {
                    Label("导入 JSON", systemImage: "square.and.arrow.down")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .tint(Theme.accent)
            }
        }
        .physCard()
    }

    private var toolsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "工具与资料")
            NavigationLink { FormulasView() } label: {
                entryRow(icon: "function", title: "公式库",
                         subtitle: "\(store.data.formulas.count) 条公式，按分类检索")
            }
            NavigationLink { ConstantsView() } label: {
                entryRow(icon: "number.square.fill", title: "常数表",
                         subtitle: "\(store.data.constants.count) 个常用物理常数")
            }
            NavigationLink { CalculatorToolsView() } label: {
                entryRow(icon: "calculator.fill", title: "计算工具",
                         subtitle: "单摆、纸带、卫星、有效值等 \(CalcTools.all.count) 类")
            }
            NavigationLink { GlobalSearchView() } label: {
                entryRow(icon: "magnifyingglass", title: "全局搜索",
                         subtitle: "实验 / 模型 / 考点 / 公式 / 常数")
            }
            NavigationLink { PhysDiyView() } label: {
                entryRow(icon: "wrench.and.screwdriver.fill",
                         title: "DIY 实验台",
                         subtitle: "69 实验 · 290 槽位 · 选错看真实后果")
            }
        }
        .physCard()
    }

    private func entryRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(Theme.accent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.primary)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .frame(minHeight: 44)
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "关于")
            aboutRow("应用", "物境PhysX（高中物理专项）")
            aboutRow("版本", "\(appVersion)（\(appBuild)）")
            aboutRow("数据", store.usingSampleData
                     ? "内置样本数据"
                     : "正式数据包：考点/实验/模型/公式 + 例题 296 + 考场解析 300 + DIY 69")
            aboutRow("内容", "\(store.data.experiments.count) 个实验 · \(store.data.models.count) 个模型 · \(store.data.allCheckpoints.count) 个考点 · \(store.data.formulas.count) 条公式")
            Text("定位：把抽象变可见、把模型变可调。重点专区——电学双层、复合场、天体圆周、波动单摆。")
                .font(.caption).foregroundStyle(.secondary)
        }
        .physCard()
    }

    private func aboutRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(label)
                .font(.subheadline).foregroundStyle(.secondary)
                .frame(width: 44, alignment: .leading)
            Text(value).font(.subheadline)
            Spacer(minLength: 0)
        }
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }
    private var appBuild: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    // MARK: 导出 / 导入

    private func prepareExport() {
        guard let data = store.exportBackup(appearance: appearanceRaw) else { return }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("physx-progress.json")
        do {
            try data.write(to: url, options: .atomic)
            exportURL = url
        } catch {
            exportURL = nil
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            alertMessage = "导入失败：\(error.localizedDescription)"
        case .success(let urls):
            guard let url = urls.first else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            guard let raw = try? Data(contentsOf: url) else {
                alertMessage = "导入失败：无法读取所选文件，现有数据未改动。"
                return
            }
            if let backup = try? JSONDecoder().decode(ProgressBackup.self, from: raw),
               AppearanceMode(rawValue: backup.appearance) != nil {
                appearanceRaw = backup.appearance
            }
            if let summary = store.importBackup(raw) {
                alertMessage = summary
            } else {
                alertMessage = "导入失败：文件不是物境PhysX进度备份，现有数据未改动。"
            }
        }
    }
}
