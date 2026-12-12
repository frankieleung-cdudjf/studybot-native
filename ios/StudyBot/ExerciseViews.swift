// StudyBot v9 — 习题：向量库内置可做 + 按需下载包（道数均界面动态计数：向量库取 vector-bank.json 实测，按需下载取 manifest downloadable 各包 count 求和）。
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
                Section(header: Text("内置题库")) {
                    NavigationLink(destination: QuestionListView(title: "向量题库 · 全部 \(store.vectorQuestions.count) 道",
                                                               questions: store.vectorQuestions.map { PracticeQuestion(vector: $0) })) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("向量题库").font(.headline)
                                Text("物理 · 电流与恒定电流 / 电阻 · \(store.vectorQuestions.count) 道（已随包离线）")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(store.vectorQuestions.count) 道").font(.subheadline).foregroundStyle(.secondary)
                        }
                        .frame(minHeight: 44)
                    }
ForEach(vectorChapters.indices, id: \.self) { idx in
let group = vectorChapters[idx]
                        NavigationLink(destination: QuestionListView(title: group.name, questions: group.questions)) {
                            HStack {
                                Text(group.name).font(.subheadline)
                                Spacer()
                                Text("\(group.questions.count) 道").font(.subheadline).foregroundStyle(.secondary)
                            }
                            .frame(minHeight: 44)
                        }
                    }
                }
                Section(header: Text("按需下载（共 \(downloadableCount) 道，GitHub raw）")) {
                    if let manifest = store.manifest {
                        ForEach(manifest.downloadable) { pack in
                            DownloadablePackRow(pack: pack)
                        }
                    } else {
                        Text("题库清单加载失败，请检查 Bundle 数据。").foregroundStyle(.secondary)
                    }
                }
                Section(header: Text("说明")) {
                    Text("其余 \(downloadableCount) 道按 manifest 从 GitHub raw 按需下载到本地后可做；下载管理见“我的 → 下载管理”。18 道第九章三电荷题未动，等用户定夺。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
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

    var body: some View {
        let downloaded = downloads.isDownloaded(id: pack.id)
        let state = downloads.states[pack.id]
        let progress = downloads.progress[pack.id] ?? 0
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(pack.title).font(.headline)
                    Text("\(pack.subject ?? "") · \(pack.chapter ?? "") · \(pack.count ?? 0) 道")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                if downloaded {
                    NavigationLink(destination: DownloadedPackQuestionsView(pack: pack).hideFloatingTabBarOnDetail()) {
                        Text("打开").font(.subheadline)
                    }
                    .buttonStyle(.bordered)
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
                    .buttonStyle(.bordered)
                    .frame(minHeight: 44)
                    .disabled(pack.downloadUrl == nil)
                }
            }
            if state == .downloading {
                Text("下载中 \(Int(progress * 100))%").font(.caption).foregroundStyle(.secondary)
            } else if state == .failed {
                Text("下载失败，可重试。").font(.caption).foregroundStyle(.red)
            } else if pack.downloadUrl == nil {
                Text("该包暂无下载地址。").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

/// 已下载题库包的题目解析（包格式与向量库同形；解析失败时友好提示，不崩溃）。
struct DownloadedPackQuestionsView: View {
    var pack: ManifestPack
    @EnvironmentObject private var downloads: DownloadManager
    @State private var questions: [PracticeQuestion] = []
    @State private var parseError: String?

    var body: some View {
        Group {
            if let parseError {
                EmptyStateView(text: parseError, systemImage: "exclamationmark.triangle")
            } else if questions.isEmpty {
                LoadingView(text: "正在解析题库包…")
            } else {
                QuestionListView(title: pack.title, questions: questions)
            }
        }
        .navigationTitle(pack.title)
        .onAppear(perform: load)
    }

    private func load() {
        guard let record = downloads.record(id: pack.id) else {
            parseError = "找不到已下载的题库包文件。"
            return
        }
        let url = downloads.localURL(for: record)
        guard let data = try? Data(contentsOf: url) else {
            parseError = "题库包文件读取失败，请重新下载。"
            return
        }
        // 先按向量库同形解析，再按通用结构解析
        if let list = try? JSONDecoder().decode([VectorQuestion].self, from: data) {
            questions = list.map { PracticeQuestion(vector: $0) }
            return
        }
        if let list = try? JSONDecoder().decode([PackQuestion].self, from: data) {
            questions = list.compactMap { $0.asPractice }
            if !questions.isEmpty { return }
        }
        parseError = "题库包格式无法解析（非标准题目数组），请重新下载或联系维护者。"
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

    var asPractice: PracticeQuestion? {
        guard let stem, !stem.isEmpty else { return nil }
        return PracticeQuestion(id: id ?? UUID().uuidString, no: nil, subject: subject ?? "",
                                chapter: chapter ?? "", type: type ?? "单选", stem: stem,
                                options: options ?? [], answer: answer ?? "",
                                analysis: analysis ?? "", score: 0, tags: [], source: nil)
    }
}

struct QuestionListView: View {
    var title: String
    var questions: [PracticeQuestion]

    var body: some View {
        List {
            ForEach(questions) { q in
                NavigationLink(destination: QuestionPracticeView(question: q)) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(q.type)
                                .font(.caption)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Color.blue.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                            Text(q.id).font(.caption).foregroundStyle(.secondary)
                        }
                        Text(LatexRenderer.renderMixed(q.stem)).font(.subheadline).lineLimit(2)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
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
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(question.type).font(.subheadline).foregroundStyle(.secondary)
                    Spacer()
                    Text(question.id).font(.caption).foregroundStyle(.secondary)
                }
                Text(LatexRenderer.renderMixed(question.stem)).font(.body)
                if !question.chapter.isEmpty {
                    Text(question.chapter).font(.footnote).foregroundStyle(.secondary)
                }
                // 题图真渲染（2026-12-12 修复：此前只提取文字要点，图依赖题无图可看）
                if let figure = question.figure, !figure.isEmpty {
                    FigureSVGView(svg: figure)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                answerInput
                if submitted {
                    resultSection
                }
                actionRow
                DisclosureGroup("查看解析", isExpanded: $showAnalysis) {
                    Text(question.analysis.isEmpty ? "本题暂无解析。" : LatexRenderer.renderMixed(question.analysis))
                        .font(.subheadline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding()
            .background(GlassBackground())
        }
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
            GeneratedPDFSheet(item: item)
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
                            Text(LatexRenderer.renderMixed(opt)).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(10)
                        .background(selected ? Color.blue.opacity(0.1) : Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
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
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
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
                    .background(Material.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
                    .disabled(submitted && selfMarked != nil)
                if submitted {
                    HStack(spacing: 12) {
                        Button("我答对了") { selfMarked = true; favorites.removeWrongQuestion(question.id) }
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .buttonStyle(GlassProminentButtonStyle())
                        Button("我答错了") { selfMarked = false; favorites.addWrongQuestion(question.id) }
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .buttonStyle(.bordered)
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
                Text(isCorrect == true ? "回答正确" : "回答错误，正确答案：\(question.answer)")
                    .font(.headline)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background((isCorrect == true ? Color.green : Color.red).opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        } else {
            VStack(alignment: .leading, spacing: 6) {
                Text("参考答案").font(.headline)
                Text(question.answer.isEmpty ? "本题暂无参考答案。" : LatexRenderer.renderMixed(question.answer))
                if let mark = selfMarked {
                    Text(mark ? "你已自评：答对了" : "你已自评：答错了，已加入错题集")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(cornerRadius: 12)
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
            .buttonStyle(.bordered)
            Button {
                favorites.toggleWrongQuestion(question.id)
            } label: {
                Label(favorites.wrongQuestionIds.contains(question.id) ? "已在错题集" : "加入错题",
                      systemImage: favorites.wrongQuestionIds.contains(question.id) ? "exclamationmark.circle.fill" : "exclamationmark.circle")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            if submitted {
                Button("再做一次") { reset() }
                    .frame(minHeight: 44)
                    .buttonStyle(.bordered)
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

struct FigureNoteView: View {
    var texts: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("本题配有题图（原图为 SVG，App 内以文字要点呈现）", systemImage: "photo")
                .font(.footnote).foregroundStyle(.secondary)
            ForEach(texts, id: \.self) { t in Text("• \(t)").font(.subheadline) }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 10)
    }
}
