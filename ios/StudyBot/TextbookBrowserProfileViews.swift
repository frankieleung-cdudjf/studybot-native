// StudyBot v9 — 教材（书架 + PDF 阅读器）/ 内置浏览器（SFSafariViewController，
// 不用 iframe/WKWebView 嵌 Bing/百度）/ 我的（收藏 / 错题 / 试卷收藏 / 合成套题 /
// 下载管理 / 设置独立页；打卡、目标、成就等已删除功能不出现）。

import SwiftUI
import Foundation
import UIKit
import SafariServices
import UniformTypeIdentifiers
import PDFKit
import WebKit

// MARK: - 教材

struct TextbookView: View {
    @EnvironmentObject private var favorites: FavoritesStore
    @State private var showPicker = false
    @State private var importMessage: String?
    @State private var showImportAlert = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    SBStatGrid {
                        SBStatCard(title: "教材总数", value: favorites.textbooks.count, unit: "本",
                                   icon: "books.vertical.fill", tint: .blue)
                        SBStatCard(title: "PDF 教材",
                                   value: favorites.textbooks.filter { $0.filename.lowercased().hasSuffix(".pdf") }.count,
                                   unit: "本", icon: "doc.fill", tint: .red,
                                   subtitle: "可在 App 内阅读")
                    }
                    .sbAppear()
                    if !favorites.textbooks.isEmpty {
                        SBProportionBar(
                            label: "PDF 占比",
                            value: favorites.textbooks.filter { $0.filename.lowercased().hasSuffix(".pdf") }.count,
                            total: favorites.textbooks.count, tint: .red)
                            .padding(14)
                            .glassCard(cornerRadius: 24)
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                Section(header: SBSectionHeader(title: "书架")) {
                if favorites.textbooks.isEmpty {
                    EmptyStateView(text: "书架还是空的，点右上角导入 PDF / Word 教材", systemImage: "books.vertical")
                }
                ForEach(favorites.textbooks) { tb in
                    HStack(spacing: 12) {
                        SBIconTile(systemImage: tb.filename.lowercased().hasSuffix(".pdf") ? "doc.fill" : "doc.text.fill",
                                   tint: tb.filename.lowercased().hasSuffix(".pdf") ? .red : .blue)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tb.name).font(.headline).lineLimit(1)
                            HStack(spacing: 6) {
                                SBChip(text: ByteCountFormatter.string(fromByteCount: Int64(tb.size), countStyle: .file),
                                       systemImage: "internaldrive", tint: .gray)
                                SBChip(text: DateFormatter.localizedString(from: tb.importedAt, dateStyle: .short, timeStyle: .none),
                                       systemImage: "calendar", tint: .teal)
                            }
                        }
                        Spacer()
                        if tb.filename.lowercased().hasSuffix(".pdf") {
                            NavigationLink(destination: LocalPDFView(
                                url: favorites.documentsURL().appendingPathComponent("Textbooks/\(tb.filename)"),
                                title: tb.name)) {
                                Text("阅读").font(.subheadline)
                            }
                            .buttonStyle(SBGlassCapsuleButtonStyle())
                        } else {
                            ShareLink(item: favorites.documentsURL().appendingPathComponent("Textbooks/\(tb.filename)")) {
                                Text("用其他应用打开").font(.subheadline)
                            }
                            .buttonStyle(SBGlassCapsuleButtonStyle())
                        }
                    }
                    .swipeActions {
                        Button(role: .destructive) { favorites.removeTextbook(tb.id) } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
                    .contextMenu {
                        Button(role: .destructive) { favorites.removeTextbook(tb.id) } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
                    .frame(minHeight: 44)
                }
                }
                Section(header: SBSectionHeader(title: "说明")) {
                    Text("支持导入 PDF 与 Word（.doc/.docx）；PDF 在 App 内阅读（目录/搜索/缩放仅在阅读器内允许），Word 文件请用其他应用打开。导入异常会友好提示，不会闪退。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .listStyle(.insetGrouped)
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
    @State private var address: String

    /// initialQuery 非空时预填地址栏（如搜集入库的搜索词模板），用户可改词；
    /// 现有无参入口行为不变。
    init(initialQuery: String = "") {
        _address = State(initialValue: initialQuery)
    }
    @State private var engine = (UserDefaults.standard.string(forKey: "browserSearchEngine") == "baidu" ? "百度" : "Bing")
    @State private var safariURL: URL?
    @State private var fileURL = ""
    @State private var downloadMessage: String?
    @State private var showDownloadAlert = false

    var body: some View {
        List {
            Section {
                SBStatGrid {
                    SBStatCard(title: "历史记录", value: historyStore.history.count, unit: "条",
                               icon: "clock.fill", tint: .blue)
                    SBStatCard(title: "浏览器收藏", value: historyStore.favorites.count, unit: "个",
                               icon: "star.fill", tint: .orange,
                               subtitle: "多标签 \(historyStore.tabs.count) 个")
                }
                .sbAppear()
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            Section(header: SBSectionHeader(title: "地址栏")) {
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
                Text(DeviceAdapt.isMac
                     ? "在 App 内置浏览器打开（WKWebView）：前进 / 后退 / 刷新 / 新窗口 / 下载到「下载」文件夹均在 App 内完成。"
                     : "在 App 内用系统浏览器打开（SFSafariViewController）：视频全屏 / 横屏 / 倍速由系统提供；Bing / 百度结果页不再被 X-Frame-Options 拦截。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section(header: SBSectionHeader(title: "文件下载")) {
                TextField("粘贴文件直链（如 PDF / 安装包）", text: $fileURL)
                    .glassField()
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                Button("下载到下载管理（浏览器分组）") {
                    downloadFile()
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .buttonStyle(SBGlassCapsuleButtonStyle())
                .disabled(fileURL.trimmingCharacters(in: .whitespaces).isEmpty)
                Text("浏览器下载走下载管理单独列“浏览器下载”，支持暂停、续传、分享、导出。DRM 加密 / 付费平台视频不支持下载离线。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if !historyStore.tabs.isEmpty {
                Section(header: SBSectionHeader(title: "多标签")) {
                    ForEach(historyStore.tabs, id: \.self) { urlString in
                        HStack(spacing: 12) {
                            SBIconTile(systemImage: "rectangle.on.rectangle.fill", tint: .indigo, size: 32)
                            Button(urlString) { openURLString(urlString) }
                                .lineLimit(1)
                                .frame(minHeight: 44)
                            Spacer()
                            Button { historyStore.closeTab(urlString) } label: {
                                Image(systemName: "xmark")
                            }
                            .frame(minWidth: 44, minHeight: 44)
                            .buttonStyle(PressableButtonStyle())
                        }
                    }
                }
            }
            if !historyStore.favorites.isEmpty {
                Section(header: SBSectionHeader(title: "收藏")) {
                    ForEach(historyStore.favorites, id: \.self) { urlString in
                        HStack(spacing: 12) {
                            SBIconTile(systemImage: "star.fill", tint: .orange, size: 32)
                            Button(urlString) { openURLString(urlString) }
                                .lineLimit(1)
                                .frame(minHeight: 44)
                            Spacer(minLength: 0)
                        }
                    }
                }
            }
            if !historyStore.history.isEmpty {
                Section(header: SBSectionHeader(title: "历史")) {
                    ForEach(historyStore.history) { entry in
                        HStack(spacing: 12) {
                            SBIconTile(systemImage: "globe", tint: .blue, size: 32)
                            Button(entry.url) { openURLString(entry.url) }
                                .lineLimit(1)
                                .frame(minHeight: 44)
                            Spacer()
                            Button { historyStore.toggleFavorite(entry.url) } label: {
                                Image(systemName: historyStore.favorites.contains(entry.url) ? "star.fill" : "star")
                            }
                            .frame(minWidth: 44, minHeight: 44)
                            .buttonStyle(PressableButtonStyle())
                        }
                    }
                    Button("清除历史", role: .destructive) { historyStore.clearHistory() }
                        .frame(minHeight: 44)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(GlassBackground())
        .navigationTitle("内置浏览器")
        .glassNavBar()
        .sheet(item: $safariURL) { url in
            #if targetEnvironment(macCatalyst)
            // SFSafariViewController 在 Catalyst 会跳出到默认浏览器并留空白 sheet，
            // Mac 改用 WKWebView 内置浏览器（功能与手机端一致）。
            MacBrowserView(url: url)
                .frame(minWidth: 900, minHeight: 640)
            #else
            SafariView(url: url)
                .ignoresSafeArea()
                .sbSheetStyle()
            #endif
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
        // v10：hashValue 每启动随机，改 FNV-1a 稳定 hash，重启后记录可对上。
        var fnv: UInt64 = 1469598103934665603
        for b in text.utf8 { fnv = (fnv ^ UInt64(b)) &* 1099511628211 }
        downloads.startDownload(id: "browser-\(String(fnv, radix: 16))", title: filename, group: "浏览器",
                                filename: filename, urlString: text)
        downloadMessage = "已开始下载“\(filename)”，可在“我的 → 下载管理 → 浏览器”查看进度。"
        showDownloadAlert = true
    }
}

extension URL: Identifiable {
    public var id: String { absoluteString }
}


#if targetEnvironment(macCatalyst)
// MARK: - Mac 内置浏览器（WKWebView，前进/后退/刷新/新窗口/下载）
struct MacBrowserView: View {
    var url: URL
    @Environment(\.dismiss) private var dismiss
    @StateObject private var model = MacWebModel()

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button { model.goBack() } label: { Image(systemName: "chevron.left") }
                    .disabled(!model.canGoBack).help("后退")
                Button { model.goForward() } label: { Image(systemName: "chevron.right") }
                    .disabled(!model.canGoForward).help("前进")
                Button { model.reload() } label: { Image(systemName: "arrow.clockwise") }
                    .help("刷新")
                Text(model.currentURL?.absoluteString ?? url.absoluteString)
                    .lineLimit(1).truncationMode(.middle)
                    .font(.callout).foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if model.isLoading { ProgressView().controlSize(.small) }
                Button("在默认浏览器打开") {
                    if let u = model.currentURL { UIApplication.shared.open(u) }
                }
                Button("完成") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(10)
            Divider()
            MacWebView(url: url, model: model)
        }
    }
}

final class MacWebModel: ObservableObject {
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var isLoading = false
    @Published var currentURL: URL?
    weak var webView: WKWebView?
    func goBack() { webView?.goBack() }
    func goForward() { webView?.goForward() }
    func reload() { webView?.reload() }
    func sync() {
        canGoBack = webView?.canGoBack ?? false
        canGoForward = webView?.canGoForward ?? false
        isLoading = webView?.isLoading ?? false
        currentURL = webView?.url
    }
}

struct MacWebView: UIViewRepresentable {
    var url: URL
    @ObservedObject var model: MacWebModel

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Safari/605.1.15"
        model.webView = webView
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
        let model: MacWebModel
        init(model: MacWebModel) { self.model = model }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { model.sync() }
        func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) { model.sync() }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { model.sync() }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { model.sync() }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { model.sync() }

        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if navigationAction.shouldPerformDownload {
                decisionHandler(.download)
            } else {
                decisionHandler(.allow)
            }
        }

        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationResponse: WKNavigationResponse,
                     decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            decisionHandler(navigationResponse.canShowMIMEType ? .allow : .download)
        }

        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction,
                     didBecome download: WKDownload) {
            download.delegate = self
        }

        func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse,
                     didBecome download: WKDownload) {
            download.delegate = self
        }

        // target=_blank 新窗口在同一 WebView 内打开，不跳出 App
        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil, let u = navigationAction.request.url {
                webView.load(URLRequest(url: u))
            }
            return nil
        }

        func download(_ download: WKDownload,
                      decideDestinationUsing response: URLResponse,
                      suggestedFilename: String,
                      completionHandler: @escaping (URL?) -> Void) {
            let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
                ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            var dest = downloads.appendingPathComponent(suggestedFilename)
            var n = 1
            while FileManager.default.fileExists(atPath: dest.path) {
                let ext = dest.pathExtension
                let base = dest.deletingPathExtension().lastPathComponent
                dest = downloads.appendingPathComponent(ext.isEmpty ? "\(base) (\(n))" : "\(base) (\(n)).\(ext)")
                n += 1
            }
            completionHandler(dest)
        }
    }
}
#endif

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

    /// 学习概览占比排行：四类本机记录按数量降序（真实计数，零也如实显示）。
    private var profileRanking: [SBBarItem] {
        [
            SBBarItem(label: "收藏题目", value: favorites.favoriteQuestionIds.count, tint: .orange),
            SBBarItem(label: "错题", value: favorites.wrongQuestionIds.count, tint: .red),
            SBBarItem(label: "试卷收藏", value: favorites.favoritePaperIds.count, tint: .blue),
            SBBarItem(label: "合成套题", value: favorites.generatedSets.count, tint: .indigo),
        ].sorted { $0.value > $1.value }
    }
    private var profileRankingTotal: Int { profileRanking.reduce(0) { $0 + $1.value } }

    var body: some View {
        NavigationStack {
            List {
                Section(header: SBSectionHeader(title: "学习概览",
                                                subtitle: "本机真实学习记录 · 已学模块 \(favorites.studiedModuleIds.count) 个")) {
                    SBStatGrid {
                        SBStatCard(title: "收藏题目", value: favorites.favoriteQuestionIds.count, unit: "题",
                                   icon: "star.fill", tint: .orange)
                        SBStatCard(title: "错题", value: favorites.wrongQuestionIds.count, unit: "题",
                                   icon: "exclamationmark.circle.fill", tint: .red)
                        SBStatCard(title: "试卷收藏", value: favorites.favoritePaperIds.count, unit: "套",
                                   icon: "doc.text.fill", tint: .blue)
                        SBStatCard(title: "合成套题", value: favorites.generatedSets.count, unit: "套",
                                   icon: "doc.on.doc.fill", tint: .indigo,
                                   subtitle: "共 \(favorites.generatedSets.reduce(0) { $0 + $1.questionIds.count }) 题")
                    }
                    .sbAppear()
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                Section(header: SBSectionHeader(title: "学习分布")) {
                    VStack(alignment: .leading, spacing: 12) {
                        SBBarChart(items: [
                            SBBarItem(label: "收藏", value: favorites.favoriteQuestionIds.count, tint: .orange),
                            SBBarItem(label: "错题", value: favorites.wrongQuestionIds.count, tint: .red),
                            SBBarItem(label: "试卷收藏", value: favorites.favoritePaperIds.count, tint: .blue),
                            SBBarItem(label: "合成套题", value: favorites.generatedSets.count, tint: .indigo),
                            SBBarItem(label: "已学模块", value: favorites.studiedModuleIds.count, tint: .teal),
                        ])
                        Divider()
                        Text("占比排行").font(.subheadline.weight(.semibold))
                        ForEach(profileRanking, id: \.label) { item in
                            SBProportionBar(label: item.label, value: item.value,
                                            total: max(1, profileRankingTotal), tint: item.tint)
                        }
                    }
                    .padding(14)
                    .glassCard(cornerRadius: 24)
                    .sbAppear(0.05)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                Section(header: SBSectionHeader(title: "学习")) {
                    NavigationLink(destination: SavedQuestionsView(title: "收藏集", ids: Array(favorites.favoriteQuestionIds))) {
                        ProfileRowView(icon: "star.fill", title: "收藏集", detail: "\(favorites.favoriteQuestionIds.count) 题", tint: .orange)
                    }
                    NavigationLink(destination: SavedQuestionsView(title: "错题集", ids: Array(favorites.wrongQuestionIds))) {
                        ProfileRowView(icon: "exclamationmark.circle.fill", title: "错题集", detail: "\(favorites.wrongQuestionIds.count) 题", tint: .red)
                    }
                    NavigationLink(destination: SavedPapersView()) {
                        ProfileRowView(icon: "doc.text.fill", title: "试卷收藏", detail: "\(favorites.favoritePaperIds.count) 套", tint: .blue)
                    }
                    NavigationLink(destination: GeneratedSetsView()) {
                        ProfileRowView(icon: "doc.on.doc.fill", title: "合成套题", detail: "\(favorites.generatedSets.count) 套", tint: .indigo)
                    }
                }
                Section(header: SBSectionHeader(title: "下载管理")) {
                    NavigationLink(destination: DownloadsView()) {
                        ProfileRowView(icon: "arrow.down.circle.fill", title: "下载管理",
                                       detail: "题库 \(downloads.records.filter { $0.group == "题库" }.count) · 真题 \(downloads.records.filter { $0.group == "真题" }.count) · 浏览器 \(downloads.records.filter { $0.group == "浏览器" }.count)", tint: .teal)
                    }
                }
                Section(header: SBSectionHeader(title: "设置")) {
                    NavigationLink(destination: SettingsView()) {
                        ProfileRowView(icon: "gearshape.fill", title: "设置", detail: "API Key / 关于", tint: .gray)
                    }
                }
                Section(header: SBSectionHeader(title: "关于")) {
                    Text("StudyBot v9 原生版（iOS SwiftUI）。复习目录 \(moduleCount) 模块 / \(pointCount) 考点，公式 \(store.formulas.count) 条，演示模型 \(dataDemoCount) 个数据模型（真 3D \(true3DDemoCount) + 地理 2D \(geoDemoCount)）+ \(builtinDemoCount) 个内置模型，结构化真题 \(store.structuredPapers.count) 套 / \(store.structuredPapers.reduce(0) { $0 + $1.questions.count }) 题，真题索引 \(store.papers.count) 条。数据全部来自随包 Bundle，学习记录只存本机。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .listStyle(.insetGrouped)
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
    var tint: Color = .blue
    var body: some View {
        SBGroupedRow(icon: icon, title: title, detail: detail, tint: tint)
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
        .background(GlassBackground())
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
.listRowBackground(Color.clear)
.listRowSeparator(.hidden)
.listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
}
}
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(GlassBackground())
        .navigationTitle("试卷收藏")
.sheet(item: $previewEntry) { entry in
NavigationStack {
OnlinePDFView(entry: entry)
.navigationTitle(entry.filename)
.navigationBarTitleDisplayMode(.inline)
}
.sbSheetStyle()
}
.hideFloatingTabBarOnDetail()
}
}

struct GeneratedSetsView: View {
    @EnvironmentObject private var favorites: FavoritesStore

    var body: some View {
        List {
            Section {
                SBStatGrid {
                    SBStatCard(title: "合成套题", value: favorites.generatedSets.count, unit: "套",
                               icon: "doc.on.doc.fill", tint: .indigo)
                    SBStatCard(title: "套题总题数",
                               value: favorites.generatedSets.reduce(0) { $0 + $1.questionIds.count },
                               unit: "题", icon: "list.number", tint: .blue)
                }
                .sbAppear()
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            Section(header: SBSectionHeader(title: "全部套题")) {
            if favorites.generatedSets.isEmpty {
                EmptyStateView(text: "还没有合成套题，去搜索页用考点匹配生成", systemImage: "doc.on.doc")
            }
            ForEach(favorites.generatedSets) { set in
                HStack(spacing: 12) {
                    SBIconTile(systemImage: "doc.on.doc.fill", tint: .indigo)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(set.name).font(.headline).lineLimit(1)
                        HStack(spacing: 6) {
                            SBChip(text: "\(set.questionIds.count) 题", systemImage: "list.number", tint: .blue)
                            SBChip(text: DateFormatter.localizedString(from: set.createdAt, dateStyle: .short, timeStyle: .short),
                                   systemImage: "calendar", tint: .teal)
                        }
                    }
                    Spacer()
                    if let url = favorites.generatedSetsURL(filename: set.filename) {
                        NavigationLink(destination: LocalPDFView(url: url, title: set.name)) {
                            Text("打开").font(.subheadline)
                        }
                        .buttonStyle(SBGlassCapsuleButtonStyle())
                        // 系统分享面板含「存储到文件」：本地保存与分享到其他应用都在这里。
                        ShareLink(item: url) {
                            Label("分享/保存", systemImage: "square.and.arrow.up")
                                .font(.subheadline)
                        }
                        .frame(minHeight: 44)
                        .buttonStyle(SBGlassCapsuleButtonStyle())
                    }
                }
                .swipeActions {
                    Button(role: .destructive) { favorites.removeGeneratedSet(set.id) } label: {
                        Label("删除", systemImage: "trash")
                    }
                }
                .contextMenu {
                    Button(role: .destructive) { favorites.removeGeneratedSet(set.id) } label: {
                        Label("删除", systemImage: "trash")
                    }
                }
                .frame(minHeight: 44)
            }
            }
        }
        .listStyle(.insetGrouped)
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
            Section {
                SBStatGrid {
                    SBStatCard(title: "下载记录", value: downloads.records.count, unit: "条",
                               icon: "arrow.down.circle.fill", tint: .teal)
                    SBStatCard(title: "已完成",
                               value: downloads.records.filter { downloads.states[$0.id] == .done }.count,
                               unit: "条", icon: "checkmark.circle.fill", tint: .green)
                }
                .sbAppear()
                if !downloads.records.isEmpty {
                    SBProportionBar(label: "完成占比",
                                    value: downloads.records.filter { downloads.states[$0.id] == .done }.count,
                                    total: downloads.records.count, tint: .green)
                        .padding(14)
                        .glassCard(cornerRadius: 24)
                }
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            ForEach(["题库", "真题", "浏览器", "待入库"], id: \.self) { group in
                Section(header: SBSectionHeader(
                    title: group,
                    subtitle: "\(downloads.records.filter { $0.group == group }.count) 条")) {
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
        .listStyle(.insetGrouped)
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
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                SBIconTile(systemImage: record.group == "浏览器" ? "globe"
                           : (record.group == "真题" ? "doc.text.fill" : "books.vertical.fill"),
                           tint: record.group == "浏览器" ? .indigo
                           : (record.group == "真题" ? .blue : .orange))
                VStack(alignment: .leading, spacing: 4) {
                    Text(record.title).font(.headline).lineLimit(1)
                    HStack(spacing: 6) {
                        SBChip(text: record.group, tint: .teal)
                        if let size = record.size {
                            SBChip(text: ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file),
                                   systemImage: "internaldrive", tint: .gray)
                        }
                    }
                }
                Spacer()
                if state == .downloading {
                    Button("暂停") { downloads.pauseDownload(id: record.id) }
                        .buttonStyle(SBGlassCapsuleButtonStyle()).frame(minHeight: 44)
                } else if state == .paused || state == .failed {
                    if let url = record.url {
                        Button(state == .paused ? "继续" : "重试") {
                            downloads.startDownload(id: record.id, title: record.title,
                                                    group: record.group, filename: record.filename,
                                                    urlString: url, size: record.size)
                        }
                        .buttonStyle(SBGlassCapsuleButtonStyle()).frame(minHeight: 44)
                    }
                }
                if state == .done {
                    if record.filename.lowercased().hasSuffix(".json") {
                        // v10：题库 JSON 在下载管理页也能直接打开做题
                        NavigationLink(destination: DownloadedPackQuestionsView(pack: ManifestPack(
                            id: record.id, title: record.title, subject: nil, chapter: nil,
                            count: nil, structured: nil, file: nil, bytes: record.size,
                            downloadUrl: record.url)).hideFloatingTabBarOnDetail()) {
                            Text("打开").font(.subheadline)
                        }
                        .buttonStyle(SBGlassCapsuleButtonStyle())
                    }
                    if record.filename.lowercased().hasSuffix(".pdf") {
                        NavigationLink(destination: LocalPDFView(url: downloads.localURL(for: record), title: record.title)) {
                            Text("打开").font(.subheadline)
                        }
                        .buttonStyle(SBGlassCapsuleButtonStyle())
                    }
                    ShareLink(item: downloads.localURL(for: record)) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .frame(minWidth: 44, minHeight: 44)
                    .buttonStyle(SBGlassCapsuleButtonStyle())
                }
                Button(role: .destructive) { downloads.deleteDownload(id: record.id) } label: {
                    Image(systemName: "trash")
                }
                .frame(minWidth: 44, minHeight: 44)
            }
            if state == .downloading {
                SBProportionBar(label: "下载进度", value: Int(progress * 100), total: 100,
                                tint: .blue, valueText: "\(Int(progress * 100))%")
            } else if state == .paused {
                Text("已暂停，点右侧「继续」恢复下载。").font(.caption).foregroundStyle(.secondary)
            } else if state == .failed {
                Text("下载失败，点右侧「重试」。").font(.caption).foregroundStyle(.red)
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
            Section(header: SBSectionHeader(title: "拍照解题")) {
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
            Section(header: SBSectionHeader(title: "备份与恢复")) {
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
                .buttonStyle(SBGlassCapsuleButtonStyle())
                .frame(minHeight: 44)
                if let url = exportedBackupURL {
                    ShareLink(item: url) {
                        Label("保存/分享备份文件", systemImage: "square.and.arrow.up")
                    }
                    .frame(minHeight: 44)
                }
                Button("导入备份（JSON）") { showBackupImporter = true }
                    .buttonStyle(SBGlassCapsuleButtonStyle())
                    .frame(minHeight: 44)
                Text("导入先校验格式、版本与 checksum 并展示摘要，确认后才恢复。默认合并：集合并集去重、数值取最大值（如引用次数）、时间取较新；覆盖为备选，覆盖前会自动备份当前数据。导入不会改动本机 API Key。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section(header: SBSectionHeader(title: "数据")) {
                Button("清除收藏与错题记录", role: .destructive) { showClearConfirm = true }
                    .frame(minHeight: 44)
                Text("清除后收藏集、错题集与已学进度将清空，已下载的文件不受影响。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section(header: SBSectionHeader(title: "关于")) {
                Text("StudyBot v\(appVersion)（构建 \(appBuild)）· \(DeviceAdapt.isMac ? "macOS 15+ · Mac Catalyst 与手机端同源" : "iOS 18+ · SwiftUI 原生")。Bundle ID：com.tifen.review。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .listStyle(.insetGrouped)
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
