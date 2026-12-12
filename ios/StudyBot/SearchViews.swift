// StudyBot v9 — 搜索：真题库搜索（本地模糊搜 papers-index，条数以该文件实测为准、界面动态计数）、
// 每行下载（进度 / 暂停 / 续传 / 删除）、试卷预览（有结构化数据本地整卷预览、
// 题目/答案分离切换；无结构化有直链走在线 PDFKit；两者皆无给来源页引导）、
// 真题演练入口（index.json 增量加载，倒计时 + 粉笔式作答 + 客观题自动判分 + 答案默认折叠）、
// 考点匹配（分词 + 子串 + 同义词 + 兜底，批量选、一键生成套题 PDF）。

import SwiftUI
import PDFKit
import Combine

struct SearchView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var downloads: DownloadManager
    @EnvironmentObject private var favorites: FavoritesStore
    @State private var query = ""
    @State private var subjectFilter = "全部"
    @State private var kindFilter = "全部"
    @State private var yearFilter = "全部"
    @State private var previewEntry: PaperIndexEntry?
    @State private var showExamList = false
    @State private var showTopicMatch = false

    var years: [String] {
        var y = ["全部"]
        y += Array(Set(store.papers.map { String($0.year) })).sorted(by: >)
        return y
    }

    var subjects: [String] {
        var s = ["全部"]
        s += Array(Set(store.papers.map { $0.subject })).sorted()
        return s
    }

    var filtered: [PaperIndexEntry] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return store.papers.filter { e in
            if subjectFilter != "全部" && e.subject != subjectFilter { return false }
            if kindFilter != "全部" && (kindFilter == "试卷" ? e.kind != "paper" : e.kind != "answer") { return false }
            if yearFilter != "全部" && String(e.year) != yearFilter { return false }
            guard !q.isEmpty else { return true }
            return String(e.year).contains(q) || e.province.contains(q) || e.subject.contains(q)
                || e.filename.contains(q) || e.id.contains(q)
        }
        .sorted { ($0.year, $0.id) > ($1.year, $1.id) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    TextField("搜索真题：年份 / 省份 / 科目 / 关键词", text: $query)
                        .glassField()
                    HStack(spacing: 8) {
                        Picker("科目", selection: $subjectFilter) {
                            ForEach(subjects, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        Picker("类型", selection: $kindFilter) {
                            ForEach(["全部", "试卷", "答案"], id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        Picker("年份", selection: $yearFilter) {
                            ForEach(years, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        Spacer()
                    }
                    HStack(spacing: 12) {
                        Button { showExamList = true } label: {
                            Label("真题演练", systemImage: "timer")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(GlassProminentButtonStyle())
                        Button { showTopicMatch = true } label: {
                            Label("考点匹配出题", systemImage: "list.bullet.rectangle")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.bordered)
                    }
                    Text("真题库：\(store.papers.filter { $0.kind == "paper" && $0.examType != "mock" }.count) 套试卷（\(store.papers.filter { $0.examType != "mock" }.count) 条索引，试卷与答案分离），模拟卷库：\(store.papers.filter { $0.kind == "paper" && $0.examType == "mock" }.count) 套（\(store.papers.filter { $0.examType == "mock" }.count) 条索引）；预览无需下载：有结构化数据的本地整卷预览（题目/答案可切换），其余有直链的在线预览，可预览 \(store.papers.filter { store.previewPaperByEntryId[$0.id] != nil || $0.url != nil }.count)/\(store.papers.count) 条；结构化可演练 \(store.structuredPapers.count) 套 / \(store.structuredPapers.reduce(0) { $0 + $1.questions.count }) 题。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding()
                List {
                    if filtered.isEmpty {
                        EmptyStateView(text: "没有找到相关试卷，换个关键词试试", systemImage: "doc.text.magnifyingglass")
                    }
                    ForEach(filtered) { entry in
                        PaperRowView(entry: entry, onPreview: { previewEntry = entry })
                            .listRowBackground(Color.clear)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .tabBarAutoHide()
                .floatingTabClearance()
            }
            .background(GlassBackground())
            .navigationTitle("搜索")
            .glassNavBar()
            .sheet(item: $previewEntry) { entry in
                NavigationStack {
                    PaperPreviewView(entry: entry)
                        .navigationTitle(entry.filename)
                        .navigationBarTitleDisplayMode(.inline)
                }
            }
            .sheet(isPresented: $showExamList) { ExamListView() }
            .sheet(isPresented: $showTopicMatch) { TopicMatchView() }
        }
    }
}

struct PaperRowView: View {
    var entry: PaperIndexEntry
    var onPreview: () -> Void
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var downloads: DownloadManager
    @EnvironmentObject private var favorites: FavoritesStore

    /// 预览按钮文案按数据如实区分：本地整卷 / 在线原卷 / 暂无预览（点开看引导）。
    private var previewLabel: String {
        if store.previewStructuredPaper(for: entry) != nil { return "预览整卷" }
        if entry.url != nil { return "在线预览" }
        return "预览说明"
    }

    var body: some View {
        let downloaded = downloads.isDownloaded(id: entry.id)
        let state = downloads.states[entry.id]
        let progress = downloads.progress[entry.id] ?? 0
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(entry.year)年\(entry.province)\(entry.subject)\(entry.kind == "paper" ? "试卷" : "答案解析")")
                        .font(.headline)
                    Text(entry.filename)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 8) {
                        if let size = entry.size {
                            Text(ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file))
                        }
                        if let d = entry.duration { Text("时长 \(d) 分钟") }
                        if let s = entry.structure {
                            Text("客观 \(s.objective ?? 0) · 主观 \(s.subjective ?? 0)")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    favorites.toggleFavoritePaper(entry.id)
                } label: {
                    Image(systemName: favorites.favoritePaperIds.contains(entry.id) ? "star.fill" : "star")
                        .foregroundStyle(favorites.favoritePaperIds.contains(entry.id) ? .yellow : .secondary)
                }
                .frame(minWidth: 44, minHeight: 44)
                .buttonStyle(.plain)
            }
            HStack(spacing: 8) {
                Button(previewLabel) { onPreview() }
                    .buttonStyle(.bordered)
                    .frame(minHeight: 44)
                if downloaded {
                    if let record = downloads.record(id: entry.id) {
                        NavigationLink(destination: LocalPDFView(url: downloads.localURL(for: record), title: entry.filename)) {
                            Text("打开已下载")
                        }
                        .buttonStyle(.bordered)
                    }
                    Button(role: .destructive) { downloads.deleteDownload(id: entry.id) } label: {
                        Text("删除")
                    }
                    .buttonStyle(.bordered)
                    .frame(minHeight: 44)
                } else if state == .downloading {
                    ProgressView(value: progress).frame(width: 80)
                    Text("\(Int(progress * 100))%").font(.caption).foregroundStyle(.secondary)
                    Button("暂停") { downloads.pauseDownload(id: entry.id) }
                        .buttonStyle(.bordered)
                        .frame(minHeight: 44)
                } else if entry.url != nil {
                    Button(state == .paused ? "继续下载" : "下载") {
                        guard let url = entry.url else { return }
                        downloads.startDownload(id: entry.id, title: entry.filename, group: "真题",
                                                filename: entry.filename, urlString: url, size: entry.size)
                    }
                    .buttonStyle(GlassProminentButtonStyle())
                    .frame(minHeight: 44)
                } else {
                    // 无原卷直链时不放一个点了没反应的下载按钮，如实说明去向。
                    Text(store.previewStructuredPaper(for: entry) != nil
                         ? "原卷无直链，点「预览整卷」本地看题"
                         : "原卷无直链，点「预览说明」看来源页")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            if state == .failed {
                Text("下载失败，可重试。").font(.caption).foregroundStyle(.red)
            }
        }
        .padding(.vertical, 6)
    }
}

// MARK: - PDF 预览（PDFKit）

struct PDFKitView: UIViewRepresentable {
    var document: PDFDocument?

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        if uiView.document !== document { uiView.document = document }
    }
}

struct LocalPDFView: View {
    var url: URL
    var title: String
    @State private var document: PDFDocument?
    @State private var failed = false

    var body: some View {
        Group {
            if let document {
                PDFKitView(document: document)
            } else if failed {
                // 异常防护：文件损坏 / 格式不支持时 PDFDocument(url:) 返回 nil，
                // 不能一直停在“正在打开 PDF…”——给友好提示，不崩溃。
                EmptyStateView(text: "该 PDF 文件损坏或格式不支持，无法打开。", systemImage: "exclamationmark.triangle")
            } else {
                LoadingView(text: "正在打开 PDF…")
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            document = PDFDocument(url: url)
            if document == nil { failed = true }
        }
        .hideFloatingTabBarOnDetail()
    }
}

struct OnlinePDFView: View {
    var entry: PaperIndexEntry
    @State private var document: PDFDocument?
    @State private var errorText: String?
    @State private var isLoading = true

    var body: some View {
        Group {
            if isLoading {
                LoadingView(text: "正在加载在线预览…")
            } else if let document {
                PDFKitView(document: document)
            } else {
                EmptyStateView(text: errorText ?? "在线预览加载失败，可改用下载后打开。", systemImage: "exclamationmark.triangle")
            }
        }
        .task { await load() }
    }

    private func load() async {
        guard let urlString = entry.url, let url = URL(string: urlString) else {
            // 正常路径已由 PaperPreviewView 分流（本地整卷/来源页引导），此处仅防御。
            errorText = "这套试卷没有可直达的在线地址，也暂无本地结构化数据，暂时无法在 App 内预览。可返回列表查看来源说明，或换一套试卷。"
            isLoading = false
            return
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            await MainActor.run {
                document = PDFDocument(data: data)
                if document == nil { errorText = "PDF 数据无法解析，可改用下载后打开。" }
                isLoading = false
            }
        } catch {
            await MainActor.run {
                errorText = "在线预览加载失败：\(error.localizedDescription)，可改用下载后打开。"
                isLoading = false
            }
        }
    }
}

// MARK: - 试卷预览分流（本地整卷 / 在线原卷 / 来源页引导）

/// 预览入口分流：有结构化数据 -> 本地整卷（离线、题目答案分离）；
/// 无结构化有直链 -> 在线原卷 PDF；两者皆无 -> 明确说明 + 来源页引导，
/// 不再只弹一句「该试卷没有在线地址」。
struct PaperPreviewView: View {
    var entry: PaperIndexEntry
    @EnvironmentObject private var store: DataStore

    var body: some View {
        if let sp = store.previewStructuredPaper(for: entry) {
            StructuredPaperPreviewView(entry: entry, paperFile: sp)
        } else if entry.url != nil {
            OnlinePDFView(entry: entry)
        } else {
            NoPreviewGuideView(entry: entry)
        }
    }
}

/// 本地整卷预览：题目与答案解析分离、顶部切换（答案条目默认打开答案页，
/// 避免做题时误看答案）；有原卷直链时另有「原卷」页在线看 PDF。
/// 题图 figure 以 FigureSVGView 真渲染，与演练/匹配页一致。
struct StructuredPaperPreviewView: View {
    var entry: PaperIndexEntry
    var paperFile: StructuredPaperFile
    @State private var mode: Int

    init(entry: PaperIndexEntry, paperFile: StructuredPaperFile) {
        self.entry = entry
        self.paperFile = paperFile
        _mode = State(initialValue: entry.kind == "answer" ? 1 : 0)
    }

    private var hasOnline: Bool { entry.url != nil }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("\(paperFile.paper.year)年\(paperFile.paper.province)\(paperFile.paper.subject) · 本地整卷预览（共 \(paperFile.questions.count) 题\(paperFile.paper.duration > 0 ? " · 时长 \(paperFile.paper.duration) 分钟" : "")\(paperFile.paper.totalScore > 0 ? " · 满分 \(formatNumber(paperFile.paper.totalScore)) 分" : "")）")
                    .font(.subheadline).foregroundStyle(.secondary)
                if let note = paperFile.answerNote, !note.isEmpty {
                    Text(note).font(.footnote).foregroundStyle(.secondary)
                }
                Picker("预览内容", selection: $mode) {
                    Text("题目").tag(0)
                    Text("答案解析").tag(1)
                    if hasOnline { Text("原卷").tag(2) }
                }
                .pickerStyle(.segmented)
            }
            .padding()
            if mode == 2 && hasOnline {
                OnlinePDFView(entry: entry)
            } else {
                List {
                    ForEach(paperFile.questions) { q in
                        StructuredPreviewQuestionRow(question: q, showAnswer: mode == 1)
                            .listRowBackground(Color.clear)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .background(GlassBackground())
    }
}

struct StructuredPreviewQuestionRow: View {
    var question: BankQuestion
    var showAnswer: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("第 \(question.no) 题 · \(question.type) · \(formatNumber(question.score)) 分\(question.elective == true ? " · 选考（二选一，只计一道）" : "")")
                .font(.subheadline).foregroundStyle(.secondary)
            if showAnswer {
                Text("答案：\((question.answer ?? "").isEmpty ? "见解析" : LatexRenderer.renderMixed(question.answer ?? ""))")
                    .font(.body)
                if let analysis = question.analysis, !analysis.isEmpty {
                    Text(LatexRenderer.renderMixed(analysis))
                        .font(.subheadline).foregroundStyle(.secondary)
                } else if (question.answer ?? "").isEmpty {
                    Text("本题暂无参考答案与解析。")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                if let figure = question.figure, !figure.isEmpty {
                    FigureSVGView(svg: figure)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            } else {
                Text(LatexRenderer.renderMixed(question.stem)).font(.body)
                if let figure = question.figure, !figure.isEmpty {
                    FigureSVGView(svg: figure)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                ForEach(question.options ?? [], id: \.self) { opt in
                    Text(LatexRenderer.renderMixed(opt)).font(.body)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(.vertical, 6)
    }
}

/// 两者皆无（未结构化 + 无直链）：说清原因并给可走的路——来源页免费下载、
/// 或先用考点匹配/其他试卷，不假装能在 App 内预览。
struct NoPreviewGuideView: View {
    var entry: PaperIndexEntry

    private var sourceURL: URL? {
        guard let s = entry.sourceUrl, s.hasPrefix("http") else { return nil }
        return URL(string: s)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Label("这套试卷暂时无法在 App 内预览", systemImage: "doc.text.magnifyingglass")
                    .font(.headline)
                Text("原因：它还没有拆成题级结构化数据（无法本地整卷预览），也没有可直达的在线 PDF 地址（无法在线打开原卷）。这不是网络问题，换网络或重试都不会出现预览。")
                    .font(.subheadline).foregroundStyle(.secondary)
                if let source = entry.source, !source.isEmpty {
                    Text("来源：\(source)\(entry.credibility.map { "（\($0)）" } ?? "")")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                if let note = entry.note, !note.isEmpty {
                    Text(note).font(.footnote).foregroundStyle(.secondary)
                }
                if let url = sourceURL {
                    Link(destination: url) {
                        Label("打开来源页（免费下载原卷）", systemImage: "safari")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(GlassProminentButtonStyle())
                    Text("来源页在浏览器打开；下载到的文件可在「教材」或系统「文件」中查看。")
                        .font(.footnote).foregroundStyle(.secondary)
                } else if let s = entry.sourceUrl, !s.isEmpty {
                    Text("来源说明：\(s)").font(.footnote).foregroundStyle(.secondary)
                }
                Text("也可以先用同科目其他可预览的试卷，或在「考点匹配出题」里按考点练同类题；这套卷结构化入库后会自动变成可本地预览。")
                    .font(.footnote).foregroundStyle(.secondary)
                Spacer()
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(GlassBackground())
    }
}

// MARK: - 真题演练

struct ExamListView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.dismiss) private var dismiss

    /// 真题结构化目标套数（口径见 shared-data/papers-structured/PENDING.md：5 科数英物化生）。
    /// papers-index 中非模拟卷试卷条目比目标多 1 套（2024 浙江 1 月化学，目标内计 6 月卷），
    /// 故未结构化数按目标口径动态计算，不直接用索引条目数相减。
    private var unstructuredCount: Int { max(0, 211 - store.structuredPapers.count) }

    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("已结构化 · 可演练（\(store.structuredPapers.count) 套 / \(store.structuredPapers.reduce(0) { $0 + $1.questions.count }) 题）")) {
                    ForEach(store.structuredPapers, id: \.paper.id) { sp in
                        NavigationLink(destination: ExamView(paperFile: sp)) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(sp.paper.year)年\(sp.paper.province)\(sp.paper.subject)")
                                    .font(.headline)
                                Text("\(sp.questions.count) 题 · 满分 \(Int(sp.paper.totalScore)) 分 · 时长 \(sp.paper.duration) 分钟")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                            .frame(minHeight: 44)
                        }
                    }
                }
                Section(header: Text("说明")) {
                    Text("其余 \(unstructuredCount) 套（目标 211 套中尚未结构化）仅有 PDF，暂不支持在线演练，可下载 PDF 或在线预览后自行作答。客观题交卷后自动判分，主观题交卷后自评得分。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .background(GlassBackground())
            .navigationTitle("真题演练")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}

struct ExamView: View {
    var paperFile: StructuredPaperFile
    @EnvironmentObject private var favorites: FavoritesStore
    @State private var answers: [String: String] = [:]
    @State private var multiAnswers: [String: Set<String>] = [:]
    @State private var submitted = false
    @State private var selfMarks: [String: Bool] = [:]
    @State private var remaining: Int
    @State private var timerCancellable: AnyCancellable?
    @State private var showSubmitConfirm = false
    @State private var timeUp = false

    init(paperFile: StructuredPaperFile) {
        self.paperFile = paperFile
        _remaining = State(initialValue: paperFile.paper.duration * 60)
    }

    var questions: [PracticeQuestion] {
        paperFile.questions.map { PracticeQuestion(bank: $0, chapter: "") }
    }

    var objectiveScore: Double {
        questions.filter { $0.isObjective && !$0.elective }.reduce(0) { total, q in
            total + earnedScore(for: q)
        } + (questions.filter { $0.isObjective && $0.elective }.map { earnedScore(for: $0) }.max() ?? 0)
    }

    var subjectiveScore: Double {
        questions.filter { !$0.isObjective && !$0.elective }.reduce(0) { total, q in
            total + earnedScore(for: q)
        } + (questions.filter { !$0.isObjective && $0.elective }.map { earnedScore(for: $0) }.max() ?? 0)
    }

    /// 单题得分（客观题自动判分，主观题按自评）。选考题由调用方只取最高一道。
    private func earnedScore(for q: PracticeQuestion) -> Double {
        if q.isObjective {
            let user = userAnswer(for: q)
            return q.grade(userAnswer: user) ? q.score : 0
        }
        return (selfMarks[q.id] == true) ? q.score : 0
    }

    /// 选考题说明（取首条 electiveNote，如“Q22 与 Q23 为两道 10 分选考题，考试只计其中一道”）。
    var electiveNote: String? {
        paperFile.questions.compactMap { $0.electiveNote }.first
    }

    var hasElective: Bool { questions.contains { $0.elective } }

    var totalScore: Double { objectiveScore + subjectiveScore }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "timer")
                Text("剩余 \(remaining / 60):\(String(format: "%02d", remaining % 60))")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(remaining <= 300 ? .red : .primary)
                Spacer()
                Text("满分 \(Int(paperFile.paper.totalScore)) 分")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            .padding()
            .background(Material.regularMaterial)
            List {
                if submitted {
                    Section {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("得分：\(formatNumber(totalScore)) / \(Int(paperFile.paper.totalScore))")
                                .font(.title3.bold())
                            Text("客观题 \(formatNumber(objectiveScore)) 分（自动判分）· 主观题 \(formatNumber(subjectiveScore)) 分（自评）")
                                .font(.subheadline).foregroundStyle(.secondary)
                            if hasElective, let note = electiveNote {
                                Text(note)
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                            Text("主观题请逐题对照答案自评：点“得分”或“不得分”。")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
                ForEach(questions) { q in
                    ExamQuestionRow(question: q, answers: $answers, multiAnswers: $multiAnswers,
                                    submitted: submitted, selfMark: Binding(
                                        get: { selfMarks[q.id] },
                                        set: { selfMarks[q.id] = $0 }
                                    ))
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            if !submitted {
                Button("交卷") { showSubmitConfirm = true }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .buttonStyle(GlassProminentButtonStyle())
                    .padding()
            }
        }
        .background(GlassBackground())
        .navigationTitle("\(paperFile.paper.year)年\(paperFile.paper.province)\(paperFile.paper.subject)")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { startTimer() }
        .onDisappear { timerCancellable?.cancel() }
        .alert("确认交卷？", isPresented: $showSubmitConfirm) {
            Button("交卷", role: .destructive) { submit() }
            Button("继续做题", role: .cancel) {}
        } message: {
            let answered = questions.filter { !userAnswer(for: $0).isEmpty }.count
            Text("已作答 \(answered)/\(questions.count) 题，交卷后可查看得分与解析。")
        }
        .alert("时间到，已自动交卷", isPresented: $timeUp) {
            Button("查看得分", role: .cancel) {}
        }
        .hideFloatingTabBarOnDetail()
    }

    private func userAnswer(for q: PracticeQuestion) -> String {
        if q.type.contains("多选") { return (multiAnswers[q.id] ?? []).sorted().joined() }
        return answers[q.id] ?? ""
    }

    private func startTimer() {
        timerCancellable?.cancel()
        timerCancellable = Timer.publish(every: 1, on: .main, in: .common).autoconnect().sink { _ in
            if submitted { return }
            if remaining > 0 {
                remaining -= 1
            } else {
                submit()
                timeUp = true
            }
        }
    }

    private func submit() {
        submitted = true
        timerCancellable?.cancel()
        // 答错的客观题自动进错题集
        for q in questions where q.isObjective {
            if !q.grade(userAnswer: userAnswer(for: q)) {
                favorites.addWrongQuestion(q.id)
            }
        }
    }
}

struct ExamQuestionRow: View {
    var question: PracticeQuestion
    @Binding var answers: [String: String]
    @Binding var multiAnswers: [String: Set<String>]
    var submitted: Bool
    @Binding var selfMark: Bool?
    @State private var showAnswer = false

    @ViewBuilder
    private func scoreButton(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        if selected {
            Button(title, action: action)
                .frame(maxWidth: .infinity, minHeight: 44)
                .buttonStyle(GlassProminentButtonStyle())
        } else {
            Button(title, action: action)
                .frame(maxWidth: .infinity, minHeight: 44)
                .buttonStyle(.bordered)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("第 \(question.no ?? 0) 题 · \(question.type) · \(formatNumber(question.score)) 分\(question.elective ? " · 选考（二选一，只计一道）" : "")")
                    .font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                if submitted && question.isObjective {
                    let ok = question.grade(userAnswer: userAnswer)
                    Image(systemName: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(ok ? .green : .red)
                }
            }
            // v9.1：题干可能含 $...$ 行内公式，转 Unicode 后再显示，不露 LaTeX 源码
            Text(LatexRenderer.renderMixed(question.stem)).font(.body)
            if let figure = question.figure, !figure.isEmpty {
                FigureSVGView(svg: figure)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            if question.isChoice {
                ForEach(question.options, id: \.self) { opt in
                    let letter = String(opt.prefix(1))
                    if question.type.contains("多选") {
                        let selected = multiAnswers[question.id]?.contains(letter) == true
                        Button {
                            var set = multiAnswers[question.id] ?? []
                            if selected { set.remove(letter) } else { set.insert(letter) }
                            multiAnswers[question.id] = set
                        } label: {
                            optionLabel(opt, selected: selected)
                        }
                        .buttonStyle(.plain)
                        .disabled(submitted)
                    } else {
                        let selected = answers[question.id] == letter
                        Button { answers[question.id] = letter } label: {
                            optionLabel(opt, selected: selected)
                        }
                        .buttonStyle(.plain)
                        .disabled(submitted)
                    }
                }
            } else if question.isFill {
                TextField("填空作答", text: Binding(
                    get: { answers[question.id] ?? "" },
                    set: { answers[question.id] = $0 }
                ))
                .glassField()
                .disabled(submitted)
            } else {
                TextEditor(text: Binding(
                    get: { answers[question.id] ?? "" },
                    set: { answers[question.id] = $0 }
                ))
                .frame(minHeight: 80)
                .padding(6)
                .background(Material.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
                .disabled(submitted)
                if submitted {
                    HStack(spacing: 12) {
                        scoreButton(title: "得分", selected: selfMark == true) { selfMark = true }
                        scoreButton(title: "不得分", selected: selfMark == false) { selfMark = false }
                    }
                }
            }
            // 每题查看答案默认折叠，点击展开
            DisclosureGroup("查看答案", isExpanded: $showAnswer) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("答案：\(question.answer.isEmpty ? "见解析" : LatexRenderer.renderMixed(question.answer))")
                    if !question.analysis.isEmpty {
                        Text(LatexRenderer.renderMixed(question.analysis)).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 4)
            }
        }
        .padding(.vertical, 6)
    }

    private var userAnswer: String {
        if question.type.contains("多选") { return (multiAnswers[question.id] ?? []).sorted().joined() }
        return answers[question.id] ?? ""
    }

    private func optionLabel(_ opt: String, selected: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(selected ? .blue : .secondary)
            Text(LatexRenderer.renderMixed(opt)).frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .background(selected ? Color.blue.opacity(0.1) : Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .frame(minHeight: 44)
    }
}

// MARK: - 考点匹配出题

struct TopicMatchView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var favorites: FavoritesStore
    @Environment(\.dismiss) private var dismiss
    @State private var keyword = ""
    @State private var results: [(question: PracticeQuestion, score: Int)] = []
    @State private var hasSearched = false
    @State private var selectedIds: Set<String> = []
    @State private var setName = ""
    @State private var showSaveResult = false
    @State private var saveMessage = ""
    /// 刚生成的 PDF（单题或套卷）：弹出面板供打开预览 / 分享 / 保存到文件。
    @State private var generatedItem: GeneratedPDFItem?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(spacing: 10) {
                    TextField("输入考点关键词，例如：异面直线夹角、椭圆动点、弦长", text: $keyword)
                        .glassField()
                    Button("匹配题目") {
                        results = matchQuestions(keyword: keyword, pool: store.allPracticeQuestions)
                        // 换关键词重搜：清掉上一轮已选，避免已选数与新结果对不上。
                        selectedIds.removeAll()
                        hasSearched = true
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .buttonStyle(GlassProminentButtonStyle())
                    .disabled(keyword.trimmingCharacters(in: .whitespaces).isEmpty)
                    Text("匹配范围：向量库 \(store.vectorQuestions.count) 道 + 结构化真题 \(store.structuredPapers.reduce(0) { $0 + $1.questions.count }) 题 + 结构化模拟卷 \(store.mockPapers.reduce(0) { $0 + $1.questions.count }) 题（共 \(store.allPracticeQuestions.count) 道可匹配题）；仅结构化拆成题级数据的真题与模拟卷进匹配池，仅有 PDF 的不算。分词 + 子串 + 同义词，0 命中时给出兜底推荐。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding()
                if hasSearched {
                    HStack {
                        Text("共匹配 \(results.count) 题，已选 \(selectedIds.count) 题")
                            .font(.subheadline).foregroundStyle(.secondary)
                        Spacer()
                        Button(selectedIds.count == results.count ? "取消全选" : "全选") {
                            if selectedIds.count == results.count {
                                selectedIds.removeAll()
                            } else {
                                selectedIds = Set(results.map { $0.question.id })
                            }
                        }
                        .frame(minHeight: 44)
                    }
                    .padding(.horizontal)
                }
                List {
                    if hasSearched && results.isEmpty {
                        EmptyStateView(text: "没有匹配到题目，换个关键词试试", systemImage: "magnifyingglass")
                    }
ForEach(results.indices, id: \.self) { rIdx in
let item = results[rIdx]
let q = item.question
                        let selected = selectedIds.contains(q.id)
                        HStack(alignment: .top, spacing: 10) {
                            Button {
                                if selected { selectedIds.remove(q.id) } else { selectedIds.insert(q.id) }
                            } label: {
                                Image(systemName: selected ? "checkmark.square.fill" : "square")
                                    .foregroundStyle(selected ? .blue : .secondary)
                                    .font(.title3)
                            }
                            .buttonStyle(.plain)
                            .frame(minWidth: 44, minHeight: 44)
                            NavigationLink(destination: QuestionPracticeView(question: q)) {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(q.type).font(.caption).foregroundStyle(.secondary)
                                        Text(q.id).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Text(LatexRenderer.renderMixed(q.stem)).font(.subheadline).lineLimit(3)
                                    Text("点开预览：题干 / 选项 / 立即看解析")
                                        .font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                            // 单题下载成 PDF（生成后可分享 / 保存到文件，并归入合成套题）
                            // 下方小字为引用次数（v9.52）：单题/套卷生成成功 +1，预览不计。
                            VStack(alignment: .trailing, spacing: 2) {
                                Button {
                                    generateSingle(q)
                                } label: {
                                    VStack(spacing: 2) {
                                        Image(systemName: "arrow.down.doc")
                                        Text("单题PDF").font(.caption2)
                                    }
                                }
                                .buttonStyle(.plain)
                                .frame(minWidth: 52, minHeight: 44)
                                .accessibilityLabel("把这道题下载成 PDF")
                                Text(favorites.refCountLabel(for: q.id))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                    .accessibilityLabel(favorites.refCountLabel(for: q.id))
                            }
                            .frame(width: 72, alignment: .trailing)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.plain)
                if !selectedIds.isEmpty {
                    VStack(spacing: 8) {
                        TextField("套题名称（可重命名）", text: $setName)
                            .glassField()
                        Button("生成套卷 PDF（已选 \(selectedIds.count) 题）") {
                            generateSet()
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .buttonStyle(GlassProminentButtonStyle())
                    }
                    .padding()
                } else if hasSearched && !results.isEmpty {
                    Text("勾选多道题后，这里会出现「生成套卷」按钮；单题可点右侧「单题PDF」直接下载。")
                        .font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal).padding(.vertical, 8)
                }
            }
            .background(GlassBackground())
            .navigationTitle("考点匹配出题")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .alert("合成套题", isPresented: $showSaveResult) {
                Button("好的", role: .cancel) {}
            } message: {
                Text(saveMessage)
            }
            .sheet(item: $generatedItem) { item in
                GeneratedPDFSheet(item: item)
            }
            .onAppear {
                setName = "考点匹配套题"
            }
        }
    }

    private func generateSet() {
        let chosen = results.map { $0.question }.filter { selectedIds.contains($0.id) }
        guard !chosen.isEmpty else { return }
        let name = setName.trimmingCharacters(in: .whitespaces).isEmpty ? "考点匹配套题" : setName
        registerPDF(name: name, questions: chosen)
    }

    /// 单题 PDF：标题带题型与题目 id，生成后同样归入「我的 → 合成套题」便于找回。
    private func generateSingle(_ q: PracticeQuestion) {
        registerPDF(name: "单题-\(q.type)-\(q.id)", questions: [q])
    }

    private func registerPDF(name: String, questions: [PracticeQuestion]) {
        guard let url = PDFBuilder.makeQuestionsPDF(title: name, questions: questions) else {
            saveMessage = "PDF 生成失败，请重试。"
            showSaveResult = true
            return
        }
        let set = GeneratedSet(id: UUID().uuidString, name: name,
                               questionIds: questions.map { $0.id },
                               createdAt: Date(), filename: url.lastPathComponent)
        favorites.addGeneratedSet(set)
        // 引用计数（v9.52）：单题与套卷共用此成功入口，被引用每题 +1；失败走 guard 不到此。
        favorites.recordQuestionReferences(ids: questions.map { $0.id })
        // 生成成功直接弹出面板：打开预览 / 分享到其他应用 / 保存到「文件」。
        generatedItem = GeneratedPDFItem(url: url, name: name, count: questions.count)
    }
}

/// 刚生成的 PDF（单题或套卷），供分享面板使用。
struct GeneratedPDFItem: Identifiable {
    let id = UUID()
    var url: URL
    var name: String
    var count: Int
}

/// 生成成功面板：本地已存入「我的 → 合成套题」，这里可立即预览、分享或保存到文件。
struct GeneratedPDFSheet: View {
    var item: GeneratedPDFItem
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Label("PDF 已生成", systemImage: "checkmark.circle.fill")
                    .font(.headline).foregroundStyle(.green)
                Text("“\(item.name)”（\(item.count) 题）已存入「我的 → 合成套题」，本地文件：\(item.url.lastPathComponent)")
                    .font(.subheadline).foregroundStyle(.secondary)
                NavigationLink(destination: LocalPDFView(url: item.url, title: item.name)) {
                    Label("打开预览", systemImage: "doc.text.magnifyingglass")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                // ShareLink 系统分享面板含「存储到文件」与各 App 分享，一并覆盖保存与分享。
                ShareLink(item: item.url) {
                    Label("分享 / 保存到文件", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(GlassProminentButtonStyle())
                Spacer()
            }
            .padding()
            .navigationTitle("合成套题")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
