// StudyBot v11 — 习题：向量库 119 + 15 个题库包 8996 道全部随包内置
// （Resources/exercise-packs/，共 9115 道离线可做）。旧版按需下载后打不开
// （下载/解析链路脆弱），v11 根治为内置，下载仅作内置文件缺失时的兜底。
// 道数界面动态计数：向量库取 vector-bank.json 实测，题库包取 manifest 求和。
// 作答：单选点选 / 多选 / 判断 / 填空输入 / 解答自评；判分、完整解析折叠展开、
// 收藏与错题写入本地（“我的”可查可展开）。

import SwiftUI

struct ExercisesView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var downloads: DownloadManager
    @State private var showDownloadError = false

    /// 按需下载题数：manifest downloadable 各包 count 求和（不含内置向量库）。
    var downloadableCount: Int {
        store.manifest?.downloadable.reduce(0) { $0 + ($1.count ?? 0) } ?? 0
    }

    var vectorChapters: [(name: String, questions: [PracticeQuestion])] {
        let qs = store.vectorQuestions.map { PracticeQuestion(vector: $0) }
        var order: [String] = []
        var map: [String: [PracticeQuestion]] = [:]
        for q in qs {
            if map[q.chapter] == nil { map[q.chapter] = []; order.append(q.chapter) }
            map[q.chapter]?.append(q)
        }
        return order.map { (name: $0, questions: map[$0] ?? []) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    SBStatGrid {
                        SBStatCard(title: "内置题库", value: store.vectorQuestions.count, unit: "道",
                                   icon: "books.vertical.fill", tint: .blue,
                                   subtitle: "已随包离线，可直接做")
                        SBStatCard(title: "题库包", value: downloadableCount, unit: "道",
                                   icon: "shippingbox.fill", tint: .indigo,
                                   subtitle: "\(store.manifest?.downloadable.count ?? 0) 个包 · 已随包内置")
                    }
                    .sbAppear()
                    SBProportionBar(label: "向量库占比（向量库 / 全部可做）",
                                    value: store.vectorQuestions.count,
                                    total: max(1, store.vectorQuestions.count + downloadableCount),
                                    tint: .blue)
                        .padding(14)
                        .glassCard(cornerRadius: 24)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                Section(header: SBSectionHeader(title: "内置题库")) {
                    NavigationLink(destination: QuestionListView(title: "向量题库 · 全部 \(store.vectorQuestions.count) 道",
                                                               questions: store.vectorQuestions.map { PracticeQuestion(vector: $0) })) {
                        SBGroupedRow(icon: "bolt.fill", title: "向量题库",
                                     subtitle: "物理 · 电流与恒定电流 / 电阻（已随包离线）",
                                     detail: "\(store.vectorQuestions.count) 道", tint: .orange)
                    }
ForEach(vectorChapters.indices, id: \.self) { idx in
let group = vectorChapters[idx]
                        NavigationLink(destination: QuestionListView(title: group.name, questions: group.questions)) {
                            SBGroupedRow(icon: "list.bullet.rectangle.fill", title: group.name,
                                         detail: "\(group.questions.count) 道", tint: .blue)
                        }
                    }
                }
                Section(header: SBSectionHeader(title: "题库包", subtitle: "共 \(downloadableCount) 道 · 已随包内置，离线直接打开")) {
                    if let manifest = store.manifest {
                        ForEach(manifest.downloadable) { pack in
                            DownloadablePackRow(pack: pack)
                        }
                    } else {
                        Text("题库清单加载失败，请检查 Bundle 数据。").foregroundStyle(.secondary)
                    }
                }
                Section(header: SBSectionHeader(title: "说明")) {
                    Text("全部 \(store.vectorQuestions.count + downloadableCount) 道（向量库 \(store.vectorQuestions.count) + 题库包 \(downloadableCount)）已随 App 内置，无需下载、离线可做。18 道第九章三电荷题未动，等用户定夺。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .tabBarAutoHide()
            .floatingTabClearance()
            .background(GlassBackground())
            .navigationTitle("习题")
            .glassNavBar()
            .alert("下载失败", isPresented: $showDownloadError) {
                Button("好的", role: .cancel) {}
            } message: {
                Text(downloads.errorMessage ?? "未知错误")
            }
            .onChange(of: downloads.errorMessage) { _, newValue in
                if newValue != nil { showDownloadError = true }
            }
        }
    }
}

struct DownloadablePackRow: View {
    var pack: ManifestPack
    @EnvironmentObject private var downloads: DownloadManager

    /// v11：manifest 标 bundled 且 Bundle 内确有文件 → 直接打开，不走下载。
    /// 旧版已下载的坏包文件不再被读（内置优先），不影响打开。
    var isBundled: Bool {
        pack.bundled == true && BundledPackStore.url(id: pack.id) != nil
    }

    var body: some View {
        let downloaded = downloads.isDownloaded(id: pack.id)
        let state = downloads.states[pack.id]
        let progress = downloads.progress[pack.id] ?? 0
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                SBIconTile(systemImage: "arrow.down.doc.fill", tint: .indigo)
                VStack(alignment: .leading, spacing: 4) {
                    Text(pack.title).font(.headline).lineLimit(1)
                    HStack(spacing: 6) {
                        if let subject = pack.subject, !subject.isEmpty {
                            SBChip(text: subject, tint: .blue)
                        }
                        if let chapter = pack.chapter, !chapter.isEmpty {
                            SBChip(text: chapter, tint: .purple)
                        }
                        SBChip(text: "\(pack.count ?? 0) 道", systemImage: "list.number", tint: .teal)
                        if isBundled {
                            SBChip(text: "已内置", systemImage: "checkmark.circle.fill", tint: .green)
                        }
                    }
                }
                Spacer()
                if isBundled {
                    NavigationLink(destination: DownloadedPackQuestionsView(pack: pack).hideFloatingTabBarOnDetail()) {
                        Text("打开").font(.subheadline)
                    }
                    .buttonStyle(SBGlassCapsuleButtonStyle())
                    .frame(minHeight: 44)
                } else if downloaded {
                    NavigationLink(destination: DownloadedPackQuestionsView(pack: pack).hideFloatingTabBarOnDetail()) {
                        Text("打开").font(.subheadline)
                    }
                    .buttonStyle(SBGlassCapsuleButtonStyle())
                    Button(role: .destructive) { downloads.deleteDownload(id: pack.id) } label: {
                        Image(systemName: "trash")
                    }
                    .frame(minWidth: 44, minHeight: 44)
                } else if state == .downloading {
                    VStack(spacing: 4) {
                        ProgressView(value: progress)
                            .frame(width: 90)
                        Button("暂停") { downloads.pauseDownload(id: pack.id) }
                            .font(.caption)
                    }
                } else {
                    Button(state == .paused ? "继续下载" : "下载") {
                        guard let url = pack.downloadUrl else { return }
                        downloads.startDownload(id: pack.id, title: pack.title, group: "题库",
                                                filename: "\(pack.id).json", urlString: url, size: pack.bytes)
                    }
                    .buttonStyle(SBGlassCapsuleButtonStyle())
                    .frame(minHeight: 44)
                    .disabled(pack.downloadUrl == nil)
                }
            }
            if state == .downloading {
                SBProportionBar(label: "下载进度", value: Int(progress * 100), total: 100,
                                tint: .blue, valueText: "\(Int(progress * 100))%")
            } else if state == .failed {
                Text("下载失败，可重试。").font(.caption).foregroundStyle(.red)
            } else if pack.downloadUrl == nil {
                Text("该包暂无下载地址。").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

/// 题库包题目解析（v11：优先读随包内置 exercise-packs/<id>.json，
/// 已下载文件仅兜底；解析在后台线程做，大包 1608 题不卡主线程）。
struct DownloadedPackQuestionsView: View {
    var pack: ManifestPack
    @EnvironmentObject private var downloads: DownloadManager
    @State private var questions: [PracticeQuestion] = []
    @State private var parseError: String?
    @State private var isLoading = true

    var body: some View {
        Group {
            if let parseError {
                VStack(spacing: 16) {
                    EmptyStateView(text: parseError, systemImage: "exclamationmark.triangle")
                    if let url = pack.downloadUrl {
                        Button("重新下载该题库包") {
                            downloads.deleteDownload(id: pack.id)
                            downloads.startDownload(id: pack.id, title: pack.title, group: "题库",
                                                    filename: "\(pack.id).json", urlString: url, size: pack.bytes)
                        }
                        .buttonStyle(SBGlassCapsuleButtonStyle())
                        .frame(minHeight: 44)
                    }
                }
            } else if isLoading {
                LoadingView(text: "正在解析题库包（\(pack.count ?? 0) 道）…")
            } else {
                QuestionListView(title: pack.title, questions: questions)
            }
        }
        .background(GlassBackground())
        .navigationTitle(pack.title)
        .task { await load() }
    }

    @MainActor
    private func load() async {
        guard questions.isEmpty, parseError == nil else { isLoading = false; return }
        // 候选文件顺序：随包内置 → 已下载兜底。旧坏包排在内置之后，永不遮挡。
        var candidates: [URL] = []
        if let bundled = BundledPackStore.url(id: pack.id) { candidates.append(bundled) }
        if let record = downloads.record(id: pack.id) {
            candidates.append(downloads.localURL(for: record))
        }
        guard !candidates.isEmpty else {
            isLoading = false
            parseError = "题库包文件不在本地（可能被清理），点下方重新下载即可。"
            return
        }
        // 后台线程读文件+解析（最大包约 6MB / 1608 题），主线程只接结果
        let parsed = await Task.detached(priority: .userInitiated) {
            BundledPackStore.parse(candidates: candidates)
        }.value
        isLoading = false
        if let parsed, !parsed.isEmpty {
            questions = parsed
        } else {
            parseError = "题库包格式无法解析（非标准题目数组），请重新下载或联系维护者。"
        }
    }
}

/// v11 随包内置题库包定位与解析（Resources/exercise-packs/<id>.json）。
enum BundledPackStore {
    static func url(id: String) -> URL? {
        Bundle.main.url(forResource: id, withExtension: "json",
                        subdirectory: "exercise-packs")
    }

    /// 依次尝试候选文件；先按向量库同形解析，再按通用结构解析。
    /// 空数组（如旧 chitoh 0 题包 "[]")视为失败继续试下一个，不无限转圈。
    static func parse(candidates: [URL]) -> [PracticeQuestion]? {
        for url in candidates {
            guard let data = try? Data(contentsOf: url) else { continue }
            if let list = try? JSONDecoder().decode([VectorQuestion].self, from: data),
               !list.isEmpty {
                return list.map { PracticeQuestion(vector: $0) }
            }
            if let list = try? JSONDecoder().decode([PackQuestion].self, from: data) {
                let mapped = list.compactMap { $0.asPractice }
                if !mapped.isEmpty { return mapped }
            }
        }
        return nil
    }
}

struct PackQuestion: Decodable {
    var id: String?
    var subject: String?
    var chapter: String?
    var type: String?
    var stem: String?
    var options: [String]?
    var answer: String?
    var analysis: String?
    /// v11：题图 SVG（15 包中 2721 题带图，旧版丢弃导致图依赖题无图）
    var figure: String?
    var figureNote: String?
    var source: String?

    var asPractice: PracticeQuestion? {
        guard let stem, !stem.isEmpty else { return nil }
        return PracticeQuestion(id: id ?? UUID().uuidString, no: nil, subject: subject ?? "",
                                chapter: chapter ?? "", type: type ?? "单选", stem: stem,
                                options: options ?? [], answer: answer ?? "",
                                analysis: analysis ?? "", score: 0, tags: [],
                                source: source, figure: figure, figureNote: figureNote)
    }
}

struct QuestionListView: View {
    var title: String
    var questions: [PracticeQuestion]
    /// v11 分页：首屏 100 题，点「加载更多」逐页追加。最大包 1608 题，
    /// 一次全量建行（每行含公式渲染）会卡死/闪退；小列表不受影响。
    @State private var visibleCount = 100
    private var visibleQuestions: [PracticeQuestion] {
        Array(questions.prefix(visibleCount))
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 8) {
                    SBChip(text: "共 \(questions.count) 题", systemImage: "list.number",
                           tint: .blue, selected: true)
                    SBChip(text: "客观 \(questions.filter { $0.isObjective }.count) 题", tint: .teal)
                    SBChip(text: "主观 \(questions.filter { !$0.isObjective }.count) 题", tint: .orange)
                    if visibleCount < questions.count {
                        SBChip(text: "已显示 \(visibleQuestions.count)/\(questions.count)", tint: .purple)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .glassCard(cornerRadius: 16)
            }
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 2, trailing: 16))
            ForEach(visibleQuestions) { q in
                NavigationLink(destination: QuestionPracticeView(question: q)) {
                    HStack(alignment: .top, spacing: 12) {
                        SBIconTile(systemImage: "questionmark.circle.fill", tint: .blue, size: 34)
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 6) {
                                SBChip(text: q.type, tint: .indigo)
                                Text(q.id).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }
                            // 列表截断行保留 Text：RichMathText 流式布局无 lineLimit 语义；
                            // renderMixed 分数已是上标⁄下标式，无斜杠分数，点开详情富排版
                            Text(LatexRenderer.renderMixed(q.stem)).font(.subheadline).lineLimit(2)
                            if !q.chapter.isEmpty {
                                Text(q.chapter).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
                    }
                    .sbCardRow()
                    .sbAppear()
                }
                .buttonStyle(PressableButtonStyle())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            }
            if visibleCount < questions.count {
                Section {
                    Button {
                        visibleCount = min(visibleCount + 100, questions.count)
                    } label: {
                        Label("加载更多（还剩 \(questions.count - visibleCount) 题）",
                              systemImage: "chevron.down.circle.fill")
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(SBGlassCapsuleButtonStyle())
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 16, trailing: 16))
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(GlassBackground())
        .navigationTitle(title)
        .hideFloatingTabBarOnDetail()
    }
}

// MARK: - 单题作答

struct QuestionPracticeView: View {
    var question: PracticeQuestion
    @EnvironmentObject private var favorites: FavoritesStore
    @State private var selectedOptions: Set<String> = []
    @State private var fillAnswer = ""
    @State private var freeAnswer = ""
    @State private var submitted = false
    @State private var isCorrect: Bool?
    @State private var showAnalysis = false
    @State private var selfMarked: Bool?
    /// 单题 PDF 导出（v9.50）：生成后弹出分享/保存面板，并归入合成套题。
    @State private var generatedItem: GeneratedPDFItem?
    @State private var showExportFailed = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SBDetailHeader(title: question.chapter.isEmpty ? "做题" : question.chapter,
                               subtitle: "\(question.type) · \(question.id)",
                               icon: "pencil.and.list.clipboard", tint: .indigo, badge: "做题")
                    .sbAppear()
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        SBChip(text: question.type, tint: .indigo, selected: true)
                        if question.score > 0 {
                            SBChip(text: "\(formatNumber(question.score)) 分",
                                   systemImage: "target", tint: .orange)
                        }
                        Spacer(minLength: 0)
                    }
                    RichMathText(question.stem, fontSize: 17)
                }
                .sbCardRow()
                .sbAppear(0.05)
                // 题图真渲染（2026-12-12 修复：此前只提取文字要点，图依赖题无图可看）
                if let figure = question.figure, !figure.isEmpty {
                    FigureSVGView(svg: figure)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                if let note = question.figureNote, !note.isEmpty { FigureNoteView(text: note) }
                answerInput
                if submitted {
                    resultSection
                }
                actionRow
                VStack(alignment: .leading, spacing: 6) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { showAnalysis.toggle() }
                    } label: {
                        HStack {
                            Text(showAnalysis ? "收起解析" : "查看解析")
                            Spacer()
                            Image(systemName: showAnalysis ? "chevron.up" : "chevron.down")
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if showAnalysis {
                        RichMathText(question.analysis.isEmpty ? "本题暂无解析。" : question.analysis,
                                     fontSize: 15)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 4)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard(cornerRadius: 24)
            }
            .padding()
        }
        .background(GlassBackground())
        .navigationTitle("做题")
        .navigationBarTitleDisplayMode(.inline)
        .hideFloatingTabBarOnDetail()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    exportSinglePDF()
                } label: {
                    Label("导出PDF", systemImage: "arrow.down.doc")
                }
                .accessibilityLabel("把这道题下载成 PDF")
            }
        }
        .sheet(item: $generatedItem) { item in
            GeneratedPDFSheet(item: item).sbSheetStyle()
        }
        .alert("导出失败", isPresented: $showExportFailed) {
            Button("好的", role: .cancel) {}
        } message: {
            Text("PDF 生成失败，请重试。")
        }
    }

    private func exportSinglePDF() {
        let name = "单题-\(question.type)-\(question.id)"
        guard let url = PDFBuilder.makeQuestionsPDF(title: name, questions: [question]) else {
            showExportFailed = true
            return
        }
        favorites.addGeneratedSet(GeneratedSet(
            id: UUID().uuidString, name: name, questionIds: [question.id],
            createdAt: Date(), filename: url.lastPathComponent))
        // 引用计数（v9.52）：预览页导出单题 PDF 成功同样计 1 次（失败走 guard 不到此）。
        favorites.recordQuestionReferences(ids: [question.id])
        generatedItem = GeneratedPDFItem(url: url, name: name, count: 1)
    }

    @ViewBuilder
    private var answerInput: some View {
        if question.isChoice {
            VStack(spacing: 8) {
                ForEach(question.options, id: \.self) { opt in
                    let letter = String(opt.prefix(1))
                    let selected = selectedOptions.contains(letter)
                    Button {
                        if question.type.contains("多选") {
                            if selected { selectedOptions.remove(letter) } else { selectedOptions.insert(letter) }
                        } else {
                            selectedOptions = [letter]
                        }
                    } label: {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(selected ? .blue : .secondary)
                            RichMathText(opt, fontSize: 17).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(10)
                        .background(selected ? Color.blue.opacity(0.1) : Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(PressableButtonStyle())
                    .frame(minHeight: 44)
                    .disabled(submitted)
                }
            }
        } else if question.isJudge {
            HStack(spacing: 12) {
                ForEach(["对", "错"], id: \.self) { choice in
                    let selected = selectedOptions.contains(choice)
                    Button {
                        selectedOptions = [choice]
                    } label: {
                        Text(choice)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(selected ? Color.blue.opacity(0.15) : Color(.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(PressableButtonStyle())
                    .disabled(submitted)
                }
            }
        } else if question.isFill {
            TextField("在此输入答案", text: $fillAnswer)
                .glassField()
                .disabled(submitted)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text("主观题：先在下方作答，再核对参考答案并自评。")
                    .font(.footnote).foregroundStyle(.secondary)
                TextEditor(text: $freeAnswer)
                    .frame(minHeight: 120)
                    .padding(8)
                    .background(Material.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .disabled(submitted && selfMarked != nil)
                if submitted {
                    HStack(spacing: 12) {
                        Button("我答对了") { selfMarked = true; favorites.removeWrongQuestion(question.id) }
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .buttonStyle(GlassProminentButtonStyle())
                        Button("我答错了") { selfMarked = false; favorites.addWrongQuestion(question.id) }
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .buttonStyle(SBGlassCapsuleButtonStyle())
                    }
                }
            }
        }
        if !submitted {
            Button(question.isObjective ? "提交判分" : "核对答案") {
                submit()
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .buttonStyle(GlassProminentButtonStyle())
            .disabled(!canSubmit)
        }
    }

    private var canSubmit: Bool {
        if question.isChoice || question.isJudge { return !selectedOptions.isEmpty }
        if question.isFill { return !fillAnswer.trimmingCharacters(in: .whitespaces).isEmpty }
        return !freeAnswer.trimmingCharacters(in: .whitespaces).isEmpty
    }

    @ViewBuilder
    private var resultSection: some View {
        if question.isObjective {
            HStack(spacing: 8) {
                Image(systemName: isCorrect == true ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(isCorrect == true ? .green : .red)
                RichMathText(isCorrect == true ? "回答正确" : "回答错误，正确答案：\(question.answer)",
                             fontSize: 17, bold: true)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background((isCorrect == true ? Color.green : Color.red).opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        } else {
            VStack(alignment: .leading, spacing: 6) {
                Text("参考答案").font(.headline)
                RichMathText(question.answer.isEmpty ? "本题暂无参考答案。" : question.answer,
                             fontSize: 17)
                if let mark = selfMarked {
                    Text(mark ? "你已自评：答对了" : "你已自评：答错了，已加入错题集")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(cornerRadius: 24)
        }
    }

    private var actionRow: some View {
        HStack(spacing: 12) {
            Button {
                favorites.toggleFavoriteQuestion(question.id)
            } label: {
                Label(favorites.favoriteQuestionIds.contains(question.id) ? "已收藏" : "收藏",
                      systemImage: favorites.favoriteQuestionIds.contains(question.id) ? "star.fill" : "star")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(SBGlassCapsuleButtonStyle())
            Button {
                favorites.toggleWrongQuestion(question.id)
            } label: {
                Label(favorites.wrongQuestionIds.contains(question.id) ? "已在错题集" : "加入错题",
                      systemImage: favorites.wrongQuestionIds.contains(question.id) ? "exclamationmark.circle.fill" : "exclamationmark.circle")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(SBGlassCapsuleButtonStyle())
            if submitted {
                Button("再做一次") { reset() }
                    .frame(minHeight: 44)
                    .buttonStyle(SBGlassCapsuleButtonStyle())
            }
        }
    }

    private func submit() {
        if question.isObjective {
            let user = question.isFill ? fillAnswer : selectedOptions.sorted().joined()
            isCorrect = question.grade(userAnswer: user)
            if isCorrect == false { favorites.addWrongQuestion(question.id) }
            if isCorrect == true { favorites.removeWrongQuestion(question.id) }
        }
        submitted = true
        showAnalysis = true
    }

    private func reset() {
        selectedOptions = []
        fillAnswer = ""
        freeAnswer = ""
        submitted = false
        isCorrect = nil
        showAnalysis = false
        selfMarked = nil
    }
}

/// 缺图/缺材料说明（图随题走：有图直接显示，无图在此明示原因，不写「见原卷」）。
struct FigureNoteView: View {
    var text: String
    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "photo").foregroundStyle(.secondary)
            RichMathText(text, fontSize: 13, color: .secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 16)
    }
}
