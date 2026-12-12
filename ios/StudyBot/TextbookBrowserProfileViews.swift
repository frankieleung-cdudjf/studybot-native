// StudyBot v9 — 教材（书架 + PDF 阅读器）/ 内置浏览器（SFSafariViewController，
// 不用 iframe/WKWebView 嵌 Bing/百度）/ 我的（收藏 / 错题 / 试卷收藏 / 合成套题 /
// 下载管理 / 设置独立页；打卡、目标、成就等已删除功能不出现）。

import SwiftUI
import Foundation
import UIKit
import SafariServices
import UniformTypeIdentifiers
import PDFKit

// MARK: - 教材

struct TextbookView: View {
    @EnvironmentObject private var favorites: FavoritesStore
    @State private var showPicker = false
    @State private var importMessage: String?
    @State private var showImportAlert = false

    var body: some View {
        NavigationStack {
            List {
                if favorites.textbooks.isEmpty {
                    EmptyStateView(text: "书架还是空的，点右上角导入 PDF / Word 教材", systemImage: "books.vertical")
                }
                ForEach(favorites.textbooks) { tb in
                    HStack {
                        Image(systemName: tb.filename.lowercased().hasSuffix(".pdf") ? "doc.fill" : "doc.text.fill")
                            .foregroundStyle(.blue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tb.name).font(.headline).lineLimit(1)
                            Text("\(ByteCountFormatter.string(fromByteCount: Int64(tb.size), countStyle: .file)) · \(DateFormatter.localizedString(from: tb.importedAt, dateStyle: .short, timeStyle: .none))")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if tb.filename.lowercased().hasSuffix(".pdf") {
                            NavigationLink(destination: LocalPDFView(
                                url: favorites.documentsURL().appendingPathComponent("Textbooks/\(tb.filename)"),
                                title: tb.name)) {
                                Text("阅读").font(.subheadline)
                            }
                            .buttonStyle(.bordered)
                        } else {
                            ShareLink(item: favorites.documentsURL().appendingPathComponent("Textbooks/\(tb.filename)")) {
                                Text("用其他应用打开").font(.subheadline)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .swipeActions {
                        Button(role: .destructive) { favorites.removeTextbook(tb.id) } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
                    .frame(minHeight: 44)
                }
                Section(header: Text("说明")) {
                    Text("支持导入 PDF 与 Word（.doc/.docx）；PDF 在 App 内阅读（目录/搜索/缩放仅在阅读器内允许），Word 文件请用其他应用打开。导入异常会友好提示，不会闪退。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .tabBarAutoHide()
            .floatingTabClearance()
            .background(GlassBackground())
            .navigationTitle("教材")
            .glassNavBar()
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showPicker = true } label: {
                        Label("导入", systemImage: "plus")
                    }
                    .frame(minWidth: 44, minHeight: 44)
                }
            }
            .sheet(isPresented: $showPicker) {
                DocumentPickerView { url, error in
                    if let error {
                        importMessage = error
                        showImportAlert = true
                        return
                    }
                    guard let url else { return }
                    importFile(url: url)
                }
            }
            .alert("导入提示", isPresented: $showImportAlert) {
                Button("好的", role: .cancel) {}
            } message: {
                Text(importMessage ?? "")
            }
        }
    }

    private func importFile(url: URL) {
        // 异常防护：文件过大（>100MB）直接友好提示，不复制、不崩溃。
        let sourceSize = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
        if sourceSize > 100 * 1024 * 1024 {
            importMessage = "文件过大（约 \(sourceSize / 1024 / 1024)MB），超过 100MB 上限，请换一个较小的文件重试。"
            showImportAlert = true
            return
        }
        let dir = favorites.documentsURL().appendingPathComponent("Textbooks")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dest = dir.appendingPathComponent(url.lastPathComponent)
        do {
            if FileManager.default.fileExists(atPath: dest.path) {
                try FileManager.default.removeItem(at: dest)
            }
            try FileManager.default.copyItem(at: url, to: dest)
            let size = (try? FileManager.default.attributesOfItem(atPath: dest.path)[.size] as? Int) ?? 0
            favorites.addTextbook(TextbookFile(id: UUID().uuidString, name: url.lastPathComponent,
                                               filename: url.lastPathComponent, size: size, importedAt: Date()))
        } catch {
            importMessage = "导入失败：\(error.localizedDescription)，请换一个文件重试。"
            showImportAlert = true
        }
    }
}

struct DocumentPickerView: UIViewControllerRepresentable {
    var onPick: (URL?, String?) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        var types: [UTType] = [UTType.pdf]
        types += ["doc", "docx", "txt"].compactMap { UTType(filenameExtension: $0) }
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: DocumentPickerView
        init(_ parent: DocumentPickerView) { self.parent = parent }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            parent.onPick(urls.first, nil)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.onPick(nil, nil)
        }
    }
}

// MARK: - 内置浏览器（SFSafariViewController）

final class BrowserHistoryStore: ObservableObject {
    @Published var history: [BrowserHistoryEntry] = []
    @Published var favorites: [String] = []
    @Published var tabs: [String] = []
    private let defaults = UserDefaults.standard

    init() {
        if let d = defaults.data(forKey: "browserHistory"),
           let v = try? JSONDecoder().decode([BrowserHistoryEntry].self, from: d) { history = v }
        favorites = defaults.stringArray(forKey: "browserFavorites") ?? []
        tabs = defaults.stringArray(forKey: "browserTabs") ?? []
    }

    private func save() {
        defaults.set(try? JSONEncoder().encode(history), forKey: "browserHistory")
        defaults.set(favorites, forKey: "browserFavorites")
        defaults.set(tabs, forKey: "browserTabs")
    }

    func visit(_ urlString: String) {
        history.removeAll { $0.url == urlString }
        history.insert(BrowserHistoryEntry(url: urlString, date: Date()), at: 0)
        history = Array(history.prefix(50))
        if !tabs.contains(urlString) { tabs.append(urlString) }
        save()
    }

    func toggleFavorite(_ urlString: String) {
        if favorites.contains(urlString) { favorites.removeAll { $0 == urlString } }
        else { favorites.append(urlString) }
        save()
    }

    func closeTab(_ urlString: String) {
        tabs.removeAll { $0 == urlString }
        save()
    }

    func clearHistory() { history.removeAll(); save() }
}

struct BrowserHistoryEntry: Codable, Identifiable, Hashable {
    var id: String { url }
    var url: String
    var date: Date
}

struct BrowserHomeView: View {
    @EnvironmentObject private var downloads: DownloadManager
    @StateObject private var historyStore = BrowserHistoryStore()
    @State private var address = ""
    @State private var engine = (UserDefaults.standard.string(forKey: "browserSearchEngine") == "baidu" ? "百度" : "Bing")
    @State private var safariURL: URL?
    @State private var fileURL = ""
    @State private var downloadMessage: String?
    @State private var showDownloadAlert = false

    var body: some View {
        List {
            Section(header: Text("地址栏")) {
                TextField("输入网址或搜索关键词", text: $address)
                    .glassField()
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                Picker("默认搜索引擎", selection: $engine) {
                    Text("Bing").tag("Bing")
                    Text("百度").tag("百度")
                }
                .pickerStyle(.segmented)
                .onChange(of: engine) { _, newValue in
                    UserDefaults.standard.set(newValue == "百度" ? "baidu" : "bing", forKey: "browserSearchEngine")
                }
                Button("打开") { openAddress() }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .buttonStyle(GlassProminentButtonStyle())
                    .disabled(address.trimmingCharacters(in: .whitespaces).isEmpty)
                Text("在 App 内用系统浏览器打开（SFSafariViewController）：视频全屏 / 横屏 / 倍速由系统提供；Bing / 百度结果页不再被 X-Frame-Options 拦截。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section(header: Text("文件下载")) {
                TextField("粘贴文件直链（如 PDF / 安装包）", text: $fileURL)
                    .glassField()
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                Button("下载到下载管理（浏览器分组）") {
                    downloadFile()
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .buttonStyle(.bordered)
                .disabled(fileURL.trimmingCharacters(in: .whitespaces).isEmpty)
                Text("浏览器下载走下载管理单独列“浏览器下载”，支持暂停、续传、分享、导出。DRM 加密 / 付费平台视频不支持下载离线。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if !historyStore.tabs.isEmpty {
                Section(header: Text("多标签")) {
                    ForEach(historyStore.tabs, id: \.self) { urlString in
                        HStack {
                            Button(urlString) { openURLString(urlString) }
                                .lineLimit(1)
                                .frame(minHeight: 44)
                            Spacer()
                            Button { historyStore.closeTab(urlString) } label: {
                                Image(systemName: "xmark")
                            }
                            .frame(minWidth: 44, minHeight: 44)
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            if !historyStore.favorites.isEmpty {
                Section(header: Text("收藏")) {
                    ForEach(historyStore.favorites, id: \.self) { urlString in
                        Button(urlString) { openURLString(urlString) }
                            .lineLimit(1)
                            .frame(minHeight: 44)
                    }
                }
            }
            if !historyStore.history.isEmpty {
                Section(header: Text("历史")) {
                    ForEach(historyStore.history.prefix(20)) { entry in
                        HStack {
                            Button(entry.url) { openURLString(entry.url) }
                                .lineLimit(1)
                                .frame(minHeight: 44)
                            Spacer()
                            Button { historyStore.toggleFavorite(entry.url) } label: {
                                Image(systemName: historyStore.favorites.contains(entry.url) ? "star.fill" : "star")
                            }
                            .frame(minWidth: 44, minHeight: 44)
                            .buttonStyle(.plain)
                        }
                    }
                    Button("清除历史", role: .destructive) { historyStore.clearHistory() }
                        .frame(minHeight: 44)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(GlassBackground())
        .navigationTitle("内置浏览器")
        .glassNavBar()
        .sheet(item: $safariURL) { url in
            SafariView(url: url)
                .ignoresSafeArea()
        }
        .alert("下载", isPresented: $showDownloadAlert) {
            Button("好的", role: .cancel) {}
        } message: {
            Text(downloadMessage ?? "")
        }
        .hideFloatingTabBarOnDetail()
    }

    private func openAddress() {
        let text = address.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.contains(".") && !text.contains(" ") {
            let normalized = text.hasPrefix("http") ? text : "https://\(text)"
            openURLString(normalized)
        } else {
            let q = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? text
            let searchURL = engine == "Bing"
                ? "https://www.bing.com/search?q=\(q)"
                : "https://www.baidu.com/s?wd=\(q)"
            openURLString(searchURL)
        }
    }

    private func openURLString(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
        historyStore.visit(urlString)
        safariURL = url
    }

    private func downloadFile() {
        let text = fileURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: text) else {
            downloadMessage = "下载地址无效，请检查链接。"
            showDownloadAlert = true
            return
        }
        let filename = url.lastPathComponent.isEmpty ? "download-\(Int(Date().timeIntervalSince1970))" : url.lastPathComponent
        downloads.startDownload(id: "browser-\(text.hashValue)", title: filename, group: "浏览器",
                                filename: filename, urlString: text)
        downloadMessage = "已开始下载“\(filename)”，可在“我的 → 下载管理 → 浏览器”查看进度。"
        showDownloadAlert = true
    }
}

extension URL: Identifiable {
    public var id: String { absoluteString }
}

struct SafariView: UIViewControllerRepresentable {
    var url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

// MARK: - 我的

struct ProfileView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var downloads: DownloadManager

    // 关于页计数一律运行时动态读取随包数据（DataStore 已加载的 Bundle JSON），
    // 不再写死数字，避免题库/索引增量入库后关于页条数过期。
    private var moduleCount: Int { store.catalog?.modules.count ?? 0 }
    private var pointCount: Int { store.catalog?.modules.reduce(0) { $0 + $1.points.count } ?? 0 }
    private var dataDemoCount: Int { store.demos.filter { !$0.id.hasPrefix("builtin-") }.count }
    private var true3DDemoCount: Int { store.demos.filter { $0.engine == "scenekit" }.count }
    private var geoDemoCount: Int { store.demos.filter { $0.subject == "geo" }.count }
    private var builtinDemoCount: Int { store.demos.filter { $0.id.hasPrefix("builtin-") }.count }

    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("学习")) {
                    NavigationLink(destination: SavedQuestionsView(title: "收藏集", ids: Array(favorites.favoriteQuestionIds))) {
                        ProfileRowView(icon: "star.fill", title: "收藏集", detail: "\(favorites.favoriteQuestionIds.count) 题")
                    }
                    NavigationLink(destination: SavedQuestionsView(title: "错题集", ids: Array(favorites.wrongQuestionIds))) {
                        ProfileRowView(icon: "exclamationmark.circle.fill", title: "错题集", detail: "\(favorites.wrongQuestionIds.count) 题")
                    }
                    NavigationLink(destination: SavedPapersView()) {
                        ProfileRowView(icon: "doc.text.fill", title: "试卷收藏", detail: "\(favorites.favoritePaperIds.count) 套")
                    }
                    NavigationLink(destination: GeneratedSetsView()) {
                        ProfileRowView(icon: "doc.on.doc.fill", title: "合成套题", detail: "\(favorites.generatedSets.count) 套")
                    }
                }
                Section(header: Text("下载管理")) {
                    NavigationLink(destination: DownloadsView()) {
                        ProfileRowView(icon: "arrow.down.circle.fill", title: "下载管理",
                                       detail: "题库 \(downloads.records.filter { $0.group == "题库" }.count) · 真题 \(downloads.records.filter { $0.group == "真题" }.count) · 浏览器 \(downloads.records.filter { $0.group == "浏览器" }.count)")
                    }
                }
                Section(header: Text("设置")) {
                    NavigationLink(destination: SettingsView()) {
                        ProfileRowView(icon: "gearshape.fill", title: "设置", detail: "API Key / 关于")
                    }
                }
                Section(header: Text("关于")) {
                    Text("StudyBot v9 原生版（iOS SwiftUI）。复习目录 \(moduleCount) 模块 / \(pointCount) 考点，公式 \(store.formulas.count) 条，演示模型 \(dataDemoCount) 个数据模型（真 3D \(true3DDemoCount) + 地理 2D \(geoDemoCount)）+ \(builtinDemoCount) 个内置模型，结构化真题 \(store.structuredPapers.count) 套 / \(store.structuredPapers.reduce(0) { $0 + $1.questions.count }) 题，真题索引 \(store.papers.count) 条。数据全部来自随包 Bundle，学习记录只存本机。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .tabBarAutoHide()
            .floatingTabClearance()
            .background(GlassBackground())
            .navigationTitle("我的")
            .glassNavBar()
        }
    }
}

struct ProfileRowView: View {
    var icon: String
    var title: String
    var detail: String
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(.blue).frame(width: 24)
            Text(title)
            Spacer()
            Text(detail).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(minHeight: 44)
    }
}

struct SavedQuestionsView: View {
    var title: String
    var ids: [String]
    @EnvironmentObject private var store: DataStore

    var questions: [PracticeQuestion] {
        let all = store.allPracticeQuestions
        return ids.compactMap { id in all.first { $0.id == id } }
    }

    var body: some View {
        Group {
            if questions.isEmpty {
                EmptyStateView(text: title == "错题集" ? "错题集还是空的，做错的题会自动进来" : "还没有收藏题目，去习题里点星标收藏", systemImage: "star")
            } else {
                QuestionListView(title: title, questions: questions)
            }
        }
        .navigationTitle(title)
        .hideFloatingTabBarOnDetail()
    }
}

struct SavedPapersView: View {
@EnvironmentObject private var store: DataStore
@EnvironmentObject private var favorites: FavoritesStore
@State private var previewEntry: PaperIndexEntry?

    var papers: [PaperIndexEntry] {
        store.papers.filter { favorites.favoritePaperIds.contains($0.id) }
            .sorted { ($0.year, $0.id) > ($1.year, $1.id) }
    }

    var body: some View {
        List {
            if papers.isEmpty {
                EmptyStateView(text: "还没有收藏试卷，去搜索页点星标收藏", systemImage: "doc.text")
            }
ForEach(papers) { entry in
PaperRowView(entry: entry, onPreview: { previewEntry = entry })
}
}
        .scrollContentBackground(.hidden)
        .background(GlassBackground())
        .navigationTitle("试卷收藏")
.sheet(item: $previewEntry) { entry in
NavigationStack {
OnlinePDFView(entry: entry)
.navigationTitle(entry.filename)
.navigationBarTitleDisplayMode(.inline)
}
}
.hideFloatingTabBarOnDetail()
}
}

struct GeneratedSetsView: View {
    @EnvironmentObject private var favorites: FavoritesStore

    var body: some View {
        List {
            if favorites.generatedSets.isEmpty {
                EmptyStateView(text: "还没有合成套题，去搜索页用考点匹配生成", systemImage: "doc.on.doc")
            }
            ForEach(favorites.generatedSets) { set in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(set.name).font(.headline)
                        Text("\(set.questionIds.count) 题 · \(DateFormatter.localizedString(from: set.createdAt, dateStyle: .short, timeStyle: .short))")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if let url = favorites.generatedSetsURL(filename: set.filename) {
                        NavigationLink(destination: LocalPDFView(url: url, title: set.name)) {
                            Text("打开").font(.subheadline)
                        }
                        .buttonStyle(.bordered)
                        // 系统分享面板含「存储到文件」：本地保存与分享到其他应用都在这里。
                        ShareLink(item: url) {
                            Label("分享/保存", systemImage: "square.and.arrow.up")
                                .font(.subheadline)
                        }
                        .frame(minHeight: 44)
                        .buttonStyle(.bordered)
                    }
                }
                .swipeActions {
                    Button(role: .destructive) { favorites.removeGeneratedSet(set.id) } label: {
                        Label("删除", systemImage: "trash")
                    }
                }
                .frame(minHeight: 44)
            }
        }
        .scrollContentBackground(.hidden)
        .background(GlassBackground())
        .navigationTitle("合成套题")
        .hideFloatingTabBarOnDetail()
    }
}

struct DownloadsView: View {
    @EnvironmentObject private var downloads: DownloadManager

    var body: some View {
        List {
            ForEach(["题库", "真题", "浏览器"], id: \.self) { group in
                Section(header: Text(group)) {
                    let items = downloads.records.filter { $0.group == group }
                    if items.isEmpty {
                        Text("暂无下载").foregroundStyle(.secondary).font(.subheadline)
                    }
                    ForEach(items) { record in
                        DownloadRecordRow(record: record)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(GlassBackground())
        .navigationTitle("下载管理")
        .hideFloatingTabBarOnDetail()
    }
}

struct DownloadRecordRow: View {
    var record: DownloadRecord
    @EnvironmentObject private var downloads: DownloadManager

    var body: some View {
        let state = downloads.states[record.id]
        let progress = downloads.progress[record.id] ?? 0
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(record.title).font(.headline).lineLimit(1)
                    Text("\(record.group)\(record.size.map { " · " + ByteCountFormatter.string(fromByteCount: Int64($0), countStyle: .file) } ?? "")")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if state == .done {
                    if record.filename.lowercased().hasSuffix(".pdf") {
                        NavigationLink(destination: LocalPDFView(url: downloads.localURL(for: record), title: record.title)) {
                            Text("打开").font(.subheadline)
                        }
                        .buttonStyle(.bordered)
                    }
                    ShareLink(item: downloads.localURL(for: record)) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .frame(minWidth: 44, minHeight: 44)
                    .buttonStyle(.bordered)
                }
                Button(role: .destructive) { downloads.deleteDownload(id: record.id) } label: {
                    Image(systemName: "trash")
                }
                .frame(minWidth: 44, minHeight: 44)
            }
            if state == .downloading {
                ProgressView(value: progress)
                Text("下载中 \(Int(progress * 100))%").font(.caption).foregroundStyle(.secondary)
            } else if state == .paused {
                Text("已暂停，可在原位置继续下载。").font(.caption).foregroundStyle(.secondary)
            } else if state == .failed {
                Text("下载失败，可在原位置重试。").font(.caption).foregroundStyle(.red)
            } else if state == .done {
                Text("已下载完成").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 设置（独立页，与“我的”页彻底隔离）

struct SettingsView: View {
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var downloads: DownloadManager
    @State private var showClearConfirm = false
    @State private var showCleared = false
    // v9.52 备份与恢复
    @State private var exportedBackupURL: URL?
    @State private var showBackupImporter = false
    @State private var pendingBackup: BackupFile?
    @State private var backupMessage: String?
    @State private var showBackupMessage = false

    // 版本号运行时读 Bundle（Info.plist 的 CFBundleShortVersionString / CFBundleVersion），不写死。
    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "未知"
    }
    private var appBuild: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "未知"
    }

    var body: some View {
        List {
            Section(header: Text("拍照解题")) {
                Picker("服务商", selection: $favorites.apiProvider) {
                    Text("DeepSeek").tag("DeepSeek")
                    Text("豆包").tag("豆包")
                }
                .pickerStyle(.segmented)
SecureField("API Key（仅保存在本机）", text: $favorites.apiKey)
.frame(minHeight: 44)
.autocapitalization(.none)
.disableAutocorrection(true)
.onChange(of: favorites.apiKey) { _, _ in favorites.saveApiSettings() }
.onChange(of: favorites.apiProvider) { _, _ in favorites.saveApiSettings() }
                TextField("模型 / 接入点（可空，默认 \(FavoritesStore.defaultModel(for: favorites.apiProvider)))", text: $favorites.apiModel)
                    .frame(minHeight: 44)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .onChange(of: favorites.apiModel) { _, _ in favorites.saveApiSettings() }
                Text("Key 与模型只保存在本机 UserDefaults，不会上传到任何服务器。DeepSeek 用 deepseek-chat（纯文字，靠本机 OCR 识别题干）；豆包默认用视觉模型直接看图，若在火山引擎方舟建了推理接入点，请把接入点 ID（ep-…）填在上面。未填 Key 时拍照解题会明确提示去设置填写，不会假装已解出。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section(header: Text("备份与恢复")) {
                Text("导出 JSON 备份本机数据：学习进度（已学模块）、错题、收藏、试卷收藏、引用次数、合成套题、演练记录、浏览器收藏/历史与设置项。备份不含 API Key、密码、验证码等任何密钥；教材、下载文件与合成套题 PDF 本身不在备份内，仅含记录。")
                    .font(.footnote).foregroundStyle(.secondary)
                Button("导出备份（JSON）") {
                    do {
                        exportedBackupURL = try BackupStore.exportToFile(favorites: favorites, downloads: downloads)
                        backupMessage = "备份已生成：\(exportedBackupURL?.lastPathComponent ?? "")。点下方「保存/分享备份文件」存到文件或其他应用。"
                    } catch {
                        backupMessage = "导出失败：\(error.localizedDescription)"
                    }
                    showBackupMessage = true
                }
                .frame(minHeight: 44)
                if let url = exportedBackupURL {
                    ShareLink(item: url) {
                        Label("保存/分享备份文件", systemImage: "square.and.arrow.up")
                    }
                    .frame(minHeight: 44)
                }
                Button("导入备份（JSON）") { showBackupImporter = true }
                    .frame(minHeight: 44)
                Text("导入先校验格式、版本与 checksum 并展示摘要，确认后才恢复。默认合并：集合并集去重、数值取最大值（如引用次数）、时间取较新；覆盖为备选，覆盖前会自动备份当前数据。导入不会改动本机 API Key。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section(header: Text("数据")) {
                Button("清除收藏与错题记录", role: .destructive) { showClearConfirm = true }
                    .frame(minHeight: 44)
                Text("清除后收藏集、错题集与已学进度将清空，已下载的文件不受影响。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section(header: Text("关于")) {
                Text("StudyBot v\(appVersion)（构建 \(appBuild)）· iOS 18+ · SwiftUI 原生。Bundle ID：com.tifen.review。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .scrollContentBackground(.hidden)
        .background(GlassBackground())
        .navigationTitle("设置")
        .hideFloatingTabBarOnDetail()
        .alert("确认清除？", isPresented: $showClearConfirm) {
Button("清除", role: .destructive) {
favorites.clearLearningRecords()
showCleared = true
}
            Button("取消", role: .cancel) {}
        } message: {
            Text("收藏、错题与已学进度将被清空，此操作不可恢复。")
        }
        .alert("已清除", isPresented: $showCleared) {
            Button("好的", role: .cancel) {}
        }
        .fileImporter(isPresented: $showBackupImporter,
                      allowedContentTypes: [.json],
                      allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                do {
                    let raw = try Data(contentsOf: url)
                    pendingBackup = try BackupEngine.parseAndValidate(raw)
                } catch let e as BackupError {
                    backupMessage = e.errorDescription
                    showBackupMessage = true
                } catch {
                    backupMessage = "读取备份文件失败：\(error.localizedDescription)，现有数据未改动。"
                    showBackupMessage = true
                }
            case .failure(let error):
                backupMessage = "选择文件失败：\(error.localizedDescription)，现有数据未改动。"
                showBackupMessage = true
            }
        }
        .confirmationDialog(
            pendingBackup.map { "导入备份？导出于 \($0.exportedAt)（\($0.platform) · App \($0.appVersion)）" } ?? "导入备份？",
            isPresented: Binding(get: { pendingBackup != nil },
                                 set: { if !$0 { pendingBackup = nil } }),
            titleVisibility: .visible
        ) {
            Button("合并恢复（推荐）") { restorePending(mode: .merge) }
            Button("覆盖恢复", role: .destructive) { restorePending(mode: .overwrite) }
            Button("取消", role: .cancel) { pendingBackup = nil }
        } message: {
            Text(pendingBackup.map { backupSummaryText($0) } ?? "")
        }
        .alert("备份与恢复", isPresented: $showBackupMessage) {
            Button("好的", role: .cancel) {}
        } message: {
            Text(backupMessage ?? "")
        }
    }

    private func backupSummaryText(_ f: BackupFile) -> String {
        let s = f.summary
        return "收藏 \(s.favoriteQuestions) 题 · 错题 \(s.wrongQuestions) 题 · 试卷收藏 \(s.favoritePapers) 套 · 已学模块 \(s.studiedModules) 个 · 引用计数 \(s.questionRefCounts) 题 · 合成套题 \(s.generatedSets) 套 · 教材记录 \(s.textbooks) 本 · 下载记录 \(s.downloadRecords) 条 · 演练记录 \(s.drillRecords) 条 · 浏览器历史 \(s.browserHistory) 条。备份不含 API Key。合并为默认（去重取最大值）；覆盖前会自动备份当前数据。"
    }

    private func restorePending(mode: BackupRestoreMode) {
        guard let pending = pendingBackup else { return }
        pendingBackup = nil
        let snapshot = BackupStore.currentData(favorites: favorites, downloads: downloads)
        do {
            var autoBackupName = ""
            if mode == .overwrite {
                let url = try BackupStore.exportToFile(
                    favorites: favorites, downloads: downloads, prefix: "StudyBot覆盖前自动备份")
                autoBackupName = url.lastPathComponent
                exportedBackupURL = url
            }
            let target = mode == .merge
                ? BackupEngine.merge(current: snapshot, imported: pending.data)
                : pending.data
            try BackupStore.apply(target, favorites: favorites, downloads: downloads, snapshot: snapshot)
            backupMessage = mode == .merge
                ? "合并恢复完成：已去重合并，数值取最大值、时间取较新。本机 API Key 未改动。"
                : "覆盖恢复完成。覆盖前当前数据已自动备份为 \(autoBackupName)（可在上方保存/分享）。本机 API Key 未改动。"
        } catch let e as BackupError {
            backupMessage = e.errorDescription
        } catch {
            backupMessage = "恢复失败：\(error.localizedDescription)。已尝试回滚到导入前数据。"
        }
        showBackupMessage = true
    }
}
