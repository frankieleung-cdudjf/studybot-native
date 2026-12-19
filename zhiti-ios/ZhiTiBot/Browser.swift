import MediaPlayer
import AVFoundation
import SwiftUI
import WebKit
import PDFKit

struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: items, applicationActivities: nil) }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

// MARK: - 嗅探到的媒体
struct SniffedAsset: Identifiable, Hashable {
    var url: String
    var kind: String // 视频 / 图片 / 文件
    var name: String
    var id: String { url }
    var isHLS: Bool { url.lowercased().contains(".m3u8") }
}

func sniffKind(_ url: String) -> String? {
    let u = url.lowercased()
    let path = u.split(separator: "?").first.map(String.init) ?? u
    if [".mp4", ".m3u8", ".mov", ".webm", ".mkv", ".flv"].contains(where: { path.hasSuffix($0) })
        || u.contains(".m3u8") || u.contains("videoplayback") { return "视频" }
    if [".jpg", ".jpeg", ".png", ".webp", ".gif", ".heic"].contains(where: { path.hasSuffix($0) }) { return "图片" }
    if [".pdf", ".docx", ".doc", ".pptx", ".ppt", ".xlsx", ".zip"].contains(where: { path.hasSuffix($0) }) { return "文件" }
    return nil
}

func assetDisplayName(_ url: String, kind: String, index: Int) -> String {
    let raw = URL(string: url)?.lastPathComponent ?? ""
    let decoded = raw.removingPercentEncoding ?? raw
    let cleaned = cleanText(decoded)
    // 乱码/哈希文件名不外露，给干净名字
    let hashLike = cleaned.count > 28 && cleaned.range(of: "^[A-Za-z0-9._-]+$", options: .regularExpression) != nil
    if cleaned.isEmpty || hashLike || cleaned.count < 4 {
        let ext = (decoded as NSString).pathExtension
        return "\(kind) \(index + 1)" + (ext.isEmpty ? "" : ".\(ext)")
    }
    return cleaned
}

// MARK: - 下载器（视频/图片/文件进软件下载库，HLS 用系统离线下载）
@MainActor
final class SniffDownloader: NSObject, ObservableObject, AVAssetDownloadDelegate {
    static let shared = SniffDownloader()
    @Published var progress: [String: Double] = [:]
    private var hlsSession: AVAssetDownloadURLSession?

    func download(url: URL, title: String, store: Store,
                  headers: [String: String] = [:], ext: String? = nil) async {
        let kind = sniffKind(url.absoluteString) ?? "文件"
        if kind == "视频" && url.absoluteString.lowercased().contains(".m3u8") {
            downloadHLS(url: url, title: title, store: store, headers: headers)
            return
        }
        store.toast = "正在下载…"
        var req = URLRequest(url: url, timeoutInterval: 120)
        req.setValue(webUA, forHTTPHeaderField: "User-Agent")
        for (k, v) in headers { req.setValue(v, forHTTPHeaderField: k) }
        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            if let http = resp as? HTTPURLResponse, http.statusCode >= 400 {
                store.toast = "下载失败（\(http.statusCode)）"; return
            }
            if data.count < 1024 { store.toast = "下载失败，文件为空"; return }
            let e = ext ?? (url.pathExtension.isEmpty ? defaultExt(kind, resp: resp) : url.pathExtension)
            let dest = uniqueURL(store.downloadDir, store.sanitize(title) + "." + e)
            try data.write(to: dest)
            store.refreshDownloads()
            store.toast = "已下载到收藏页"
        } catch {
            store.toast = "下载失败"
        }
    }

    func defaultExt(_ kind: String, resp: URLResponse) -> String {
        let mime = resp.mimeType ?? ""
        if mime.contains("mp4") { return "mp4" }
        if mime.contains("pdf") { return "pdf" }
        if mime.contains("jpeg") { return "jpg" }
        if mime.contains("png") { return "png" }
        return kind == "视频" ? "mp4" : (kind == "图片" ? "jpg" : "bin")
    }

    func uniqueURL(_ dir: URL, _ name: String) -> URL {
        var dest = dir.appendingPathComponent(name)
        var i = 2
        while FileManager.default.fileExists(atPath: dest.path) {
            let base = (name as NSString).deletingPathExtension
            let ext = (name as NSString).pathExtension
            dest = dir.appendingPathComponent("\(base) \(i).\(ext)")
            i += 1
        }
        return dest
    }

    private func downloadHLS(url: URL, title: String, store: Store, headers: [String: String]) {
        if hlsSession == nil {
            let cfg = URLSessionConfiguration.background(withIdentifier: "zhiti.hls.download")
            hlsSession = AVAssetDownloadURLSession(configuration: cfg,
                                                   assetDownloadDelegate: self,
                                                   delegateQueue: .main)
        }
        let asset = headers.isEmpty ? AVURLAsset(url: url)
            : AVURLAsset(url: url, options: ["AVURLAssetHTTPHeaderFieldsKey": headers])
        guard let task = hlsSession?.makeAssetDownloadTask(
            asset: asset, assetTitle: title, assetArtworkData: nil, options: nil) else {
            store.toast = "无法下载该视频"; return
        }
        task.taskDescription = title
        progress[title] = 0
        task.resume()
        store.toast = "正在下载视频…"
    }

    func urlSession(_ session: URLSession, assetDownloadTask: AVAssetDownloadTask,
                    didFinishDownloadingTo location: URL) {
        let title = assetDownloadTask.taskDescription ?? "视频"
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Downloads")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dest = uniqueURL(dir, title + ".movpkg")
        try? FileManager.default.moveItem(at: location, to: dest)
        progress[title] = nil
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let t = task.taskDescription { progress[t] = nil }
    }
}

// MARK: - 网页嗅探：注入脚本持续抓当前页视频/图片/文件
final class WebHolder: NSObject, ObservableObject, WKScriptMessageHandler, WKNavigationDelegate {
    @Published var assets: [SniffedAsset] = []
    @Published var pageTitle = ""
    @Published var blockedDataPage = false
    var imageFileOnly = false // 小红书/抖音：只嗅图片/文件，视频不进列表
    weak var webView: WKWebView?
    private var seen = Set<String>()

    func add(_ url: String) {
        guard url.hasPrefix("http"), !seen.contains(url), let kind = sniffKind(url) else { return }
        if imageFileOnly && kind == "视频" { return }
        let low = url.lowercased()
        if low.contains("avatar") || low.contains("/icon") || low.contains("logo") { return }
        if isPaid(url) { return }
        seen.insert(url)
        let idx = assets.filter { $0.kind == kind }.count
        DispatchQueue.main.async {
            self.assets.append(SniffedAsset(url: url, kind: kind,
                                            name: assetDisplayName(url, kind: kind, index: idx)))
            // 主力站图片最前；其他页视频最前
            let rank: [String: Int] = self.imageFileOnly
                ? ["图片": 0, "文件": 1, "视频": 2] : ["视频": 0, "图片": 1, "文件": 2]
            self.assets.sort { (rank[$0.kind] ?? 3) < (rank[$1.kind] ?? 3) }
        }
    }

    func userContentController(_ ucc: WKUserContentController, didReceive message: WKScriptMessage) {
        if let urls = message.body as? [String] { urls.forEach { add($0) } }
        else if let s = message.body as? String { add(s) }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        pageTitle = cleanText(webView.title ?? "")
        scan()
    }
    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        // 数据接口页（JSON 原文）拦截，不喷乱码给用户
        if navigationResponse.isForMainFrame,
           let mime = navigationResponse.response.mimeType,
           mime.contains("json") {
            DispatchQueue.main.async { self.blockedDataPage = true }
            decisionHandler(.cancel)
            return
        }
        if let url = navigationResponse.response.url?.absoluteString,
           let mime = navigationResponse.response.mimeType,
           mime.hasPrefix("video/") || mime == "application/pdf"
            || mime.contains("mpegurl") {
            add(url)
        }
        decisionHandler(.allow)
    }

    func scan() {
        webView?.evaluateJavaScript("window.__zhitiScan && window.__zhitiScan()") { _, _ in }
    }

    static var sniffScript: String {
        """
        (function(){
          if (window.__zhitiHooked) return; window.__zhitiHooked = true;
          function report(u){ try{ if(u && typeof u==='string' && u.indexOf('http')===0)
            window.webkit.messageHandlers.sniff.postMessage([u]); }catch(e){} }
          function scan(){
            document.querySelectorAll('video,source').forEach(function(v){
              report(v.currentSrc||v.src);
              if(v.srcObject) {}
            });
            document.querySelectorAll('img').forEach(function(i){
              var s=i.currentSrc||i.getAttribute('data-src')||i.src;
              if(i.srcset){
                var parts=i.srcset.split(',').map(function(x){return x.trim().split(' ')[0];});
                if(parts.length) s=parts[parts.length-1];
              }
              if(s && (i.naturalWidth>200 || i.width>200 || !i.naturalWidth)) report(s);
            });
            document.querySelectorAll('[style*=background]').forEach(function(el){
              var m=(el.style.backgroundImage||'').match(/url\\(["']?(https?:[^"')]+)["']?\\)/);
              if(m) report(m[1]);
            });
            document.querySelectorAll('a[href]').forEach(function(a){ report(a.href); });
            try{
              performance.getEntriesByType('resource').forEach(function(r){ report(r.name); });
            }catch(e){}
          }
          window.__zhitiScan = scan;
          var ofetch = window.fetch;
          if (ofetch) window.fetch = function(){
            try{ report(typeof arguments[0]==='string' ? arguments[0] : arguments[0].url); }catch(e){}
            return ofetch.apply(this, arguments);
          };
          var oopen = XMLHttpRequest.prototype.open;
          XMLHttpRequest.prototype.open = function(m,u){ report(u); return oopen.apply(this, arguments); };
          new MutationObserver(function(){ scan(); }).observe(document.documentElement,{childList:true,subtree:true});
          setInterval(scan, 2500);
          scan();
        })();
        """
    }
}

struct WebView: UIViewRepresentable {
    var url: URL
    var holder: WebHolder
    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.websiteDataStore = .default()
        cfg.userContentController.add(holder, name: "sniff")
        cfg.userContentController.addUserScript(WKUserScript(
            source: WebHolder.sniffScript, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        cfg.userContentController.addUserScript(WKUserScript(
            source: WebHolder.sniffScript, injectionTime: .atDocumentEnd, forMainFrameOnly: false))
        let wv = WKWebView(frame: .zero, configuration: cfg)
        wv.customUserAgent = webUA
        wv.allowsBackForwardNavigationGestures = true
        wv.navigationDelegate = holder
        holder.webView = wv
        wv.load(URLRequest(url: url))
        return wv
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

// MARK: - 内置浏览器 + 可拖动悬浮下载球
struct BrowserView: View {
    @EnvironmentObject var store: Store
    var item: Item
    @StateObject var holder = WebHolder()
    @State var showAssets = false
    @State var selected: Set<String> = []
    @State var shareURLs: [URL] = []
    @State var packing = false
    @State var ballPos: CGPoint? = nil
    @State var playAsset: SniffedAsset? = nil
    @State var previewAsset: SniffedAsset? = nil

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let url = URL(string: item.url) {
                    WebView(url: url, holder: holder).ignoresSafeArea(edges: .bottom)
                }
                if holder.blockedDataPage {
                    VStack(spacing: 14) {
                        Image(systemName: "doc.text.magnifyingglass").font(.largeTitle).foregroundColor(.secondary)
                        Text("该链接是数据接口，无法直接预览").fontWeight(.semibold)
                        Button("返回") { holder.blockedDataPage = false; holder.webView?.goBack() }
                            .buttonStyle(.borderedProminent)
                    }
                    .padding(28)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24))
                    .padding(.horizontal, 32)
                }
                floatingBall(geo: geo)
            }
        }
        .navigationTitle(item.source).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 16) {
                    Button { holder.webView?.goBack() } label: { Image(systemName: "chevron.left") }
                    Button { holder.webView?.reload() } label: { Image(systemName: "arrow.clockwise") }
                    Button { store.toggleFav(item) } label: {
                        Image(systemName: store.isFav(item) ? "star.fill" : "star")
                    }
                }
            }
        }
        .sheet(isPresented: $showAssets) { assetsSheet }
        .sheet(isPresented: Binding(get: { !shareURLs.isEmpty }, set: { if !$0 { shareURLs = [] } })) {
            ShareSheet(items: shareURLs)
        }
        .navigationDestination(item: $playAsset) { asset in
            NativePlayerView(item: item, directURL: URL(string: asset.url))
        }
        .sheet(item: $previewAsset) { asset in
            NavigationStack {
                ScrollView {
                    VStack(spacing: 16) {
                        CoverImage(urlString: asset.url, source: item.source)
                            .frame(maxWidth: .infinity).frame(height: 520)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                        HStack(spacing: 12) {
                            Button { Task { await downloadOne(asset) } } label: {
                                Label("下载到软件", systemImage: "arrow.down.circle")
                            }.buttonStyle(.borderedProminent)
                            Button { if let u = URL(string: asset.url) { shareURLs = [u] } } label: {
                                Label("分享", systemImage: "square.and.arrow.up")
                            }.buttonStyle(.bordered)
                        }
                    }.padding()
                }
                .navigationTitle("图片预览").navigationBarTitleDisplayMode(.inline)
            }
        }
        .onAppear {
            holder.imageFileOnly = (item.source == "小红书" || item.source == "抖音")
        }
    }

    func floatingBall(geo: GeometryProxy) -> some View {
        let def = CGPoint(x: geo.size.width - 52, y: geo.size.height - 150)
        let pos = ballPos ?? def
        return ZStack {
            Circle().fill(Color.blue.gradient)
                .frame(width: 58, height: 58)
                .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
            Image(systemName: "arrow.down.to.line").font(.title3).fontWeight(.bold).foregroundColor(.white)
            if !holder.assets.isEmpty {
                Text("\(holder.assets.count)").font(.caption2).fontWeight(.bold).foregroundColor(.white)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Capsule().fill(Color.red))
                    .offset(x: 22, y: -22)
            }
        }
        .position(pos)
        .gesture(
            DragGesture(minimumDistance: 6)
                .onChanged { v in ballPos = v.location }
                .onEnded { v in
                    // 贴边吸附
                    let x = v.location.x < geo.size.width / 2 ? 44 : geo.size.width - 44
                    let y = min(max(v.location.y, 70), geo.size.height - 70)
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        ballPos = CGPoint(x: x, y: y)
                    }
                }
        )
        .onTapGesture {
            holder.scan()
            showAssets = true
        }
    }

    var assetsSheet: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if holder.assets.isEmpty {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text(holder.imageFileOnly ? "正在嗅探本页图片、文件…" : "正在嗅探本页视频、图片、文件…").foregroundColor(.secondary)
                    }.padding(30)
                } else {
                    List {
                        ForEach(holder.imageFileOnly ? ["图片", "文件"] : ["视频", "图片", "文件"], id: \.self) { kind in
                            let rows = holder.assets.filter { $0.kind == kind }
                            if !rows.isEmpty {
                                Section("\(kind)（\(rows.count)）") {
                                    ForEach(rows) { a in assetRow(a) }
                                }
                            }
                        }
                    }
                }
                HStack(spacing: 12) {
                    Button(selected.count == holder.assets.count && !holder.assets.isEmpty ? "取消全选" : "全选") {
                        selected = selected.count == holder.assets.count ? [] : Set(holder.assets.map { $0.id })
                    }.buttonStyle(.bordered)
                    Button { Task { await pack() } } label: {
                        if packing { ProgressView() } else { Text("下载选中（\(selected.count)）") }
                    }.buttonStyle(.borderedProminent).disabled(selected.isEmpty || packing)
                }.padding()
            }
            .navigationTitle("本页内容").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("重新嗅探") { holder.scan() }
                }
            }
        }.presentationDetents([.medium, .large])
    }

    func assetRow(_ a: SniffedAsset) -> some View {
        HStack(spacing: 12) {
            Image(systemName: selected.contains(a.id) ? "checkmark.circle.fill" : "circle")
                .foregroundColor(selected.contains(a.id) ? .blue : .secondary).font(.title3)
                .onTapGesture { toggle(a) }
            if a.kind == "图片" {
                CoverImage(urlString: a.url, source: item.source)
                    .frame(width: 56, height: 56).clipShape(RoundedRectangle(cornerRadius: 10))
                    .onTapGesture { previewAsset = a }
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill((a.kind == "视频" ? Color.purple : Color.red).opacity(0.15))
                    Image(systemName: a.kind == "视频" ? "play.rectangle.fill" : "doc.richtext")
                        .foregroundColor(a.kind == "视频" ? .purple : .red).font(.title3)
                }.frame(width: 56, height: 56)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(a.name).lineLimit(2).font(.subheadline)
                Text(a.isHLS ? "视频流" : a.kind).font(.caption).foregroundColor(.secondary)
            }
            Spacer()
            if a.kind == "视频" {
                Button {
                    showAssets = false
                    playAsset = a
                } label: {
                    Image(systemName: "play.circle.fill").font(.title2).foregroundColor(.blue)
                }.buttonStyle(.plain)
            }
            Button {
                Task { await downloadOne(a) }
            } label: {
                Image(systemName: "arrow.down.circle").font(.title2)
            }.buttonStyle(.plain)
        }
        .contentShape(Rectangle())
        .onTapGesture { toggle(a) }
    }

    func toggle(_ a: SniffedAsset) {
        if selected.contains(a.id) { selected.remove(a.id) } else { selected.insert(a.id) }
    }

    func downloadOne(_ a: SniffedAsset) async {
        guard let url = URL(string: a.url) else { return }
        let title = a.kind == "视频" ? cleanText(item.title) : (a.name as NSString).deletingPathExtension
        await SniffDownloader.shared.download(url: url, title: title, store: store)
    }

    func pack() async {
        packing = true
        var images: [UIImage] = []
        var files: [URL] = []
        for a in holder.assets where selected.contains(a.id) {
            guard let url = URL(string: a.url) else { continue }
            if a.kind == "图片" {
                if let (data, _) = try? await URLSession.shared.data(from: url),
                   let img = UIImage(data: data) { images.append(img) }
            } else {
                await downloadOne(a)
            }
        }
        if !images.isEmpty, let pdf = makeImagesPDF(images: images, title: cleanText(item.title)) {
            let dest = SniffDownloader.shared.uniqueURL(store.downloadDir,
                                                        store.sanitize(item.title) + "-打包.pdf")
            try? pdf.write(to: dest); files.append(dest)
        }
        store.refreshDownloads()
        packing = false; showAssets = false
        store.toast = "已下载到收藏页"
        if !files.isEmpty { shareURLs = files }
    }
}

func makeImagesPDF(images: [UIImage], title: String) -> Data? {
    let page = CGRect(x: 0, y: 0, width: 595, height: 842)
    let renderer = UIGraphicsPDFRenderer(bounds: page)
    return renderer.pdfData { ctx in
        for img in images {
            ctx.beginPage()
            let scale = min((page.width - 40) / img.size.width, (page.height - 70) / img.size.height)
            let size = CGSize(width: img.size.width * scale, height: img.size.height * scale)
            img.draw(in: CGRect(x: (page.width - size.width) / 2, y: 50, width: size.width, height: size.height))
            (title as NSString).draw(at: CGPoint(x: 20, y: 18),
                                     withAttributes: [.font: UIFont.systemFont(ofSize: 11),
                                                      .foregroundColor: UIColor.gray])
        }
    }
}

func makeComposePDF(items: [Item], title: String) -> Data {
    let page = CGRect(x: 0, y: 0, width: 595, height: 842)
    let renderer = UIGraphicsPDFRenderer(bounds: page)
    let questions = items.filter { $0.kind != "答案解析" }
    let answers = items.filter { $0.kind == "答案解析" }
    return renderer.pdfData { ctx in
        func drawLines(_ lines: [(String, CGFloat, Bool)]) {
            var y: CGFloat = 50
            ctx.beginPage()
            for (text, size, bold) in lines {
                let font = bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size)
                let attrs: [NSAttributedString.Key: Any] = [.font: font]
                let h = (text as NSString).boundingRect(
                    with: CGSize(width: page.width - 90, height: 400),
                    options: .usesLineFragmentOrigin, attributes: attrs, context: nil).height
                if y + h > page.height - 50 { ctx.beginPage(); y = 50 }
                (text as NSString).draw(in: CGRect(x: 45, y: y, width: page.width - 90, height: h + 4),
                                        withAttributes: attrs)
                y += h + 12
            }
        }
        var lines: [(String, CGFloat, Bool)] = [(title, 22, true), ("共 \(questions.count) 份", 12, false)]
        for (i, q) in questions.enumerated() {
            lines.append(("\(i + 1). \(cleanText(q.title))", 14, true))
            lines.append(("\(q.subject) · \(q.kind) · \(q.source)", 11, false))
        }
        drawLines(lines)
        var alines: [(String, CGFloat, Bool)] = [("参考答案与解析", 20, true)]
        if answers.isEmpty { alines.append(("未收藏对应答案", 12, false)) }
        for (i, a) in answers.enumerated() {
            alines.append(("\(i + 1). \(cleanText(a.title))", 14, true))
        }
        drawLines(alines)
    }
}

struct PDFPreview: UIViewRepresentable {
    var url: URL
    func makeUIView(context: Context) -> PDFView {
        let v = PDFView(); v.autoScales = true
        DispatchQueue.global(qos: .userInitiated).async {
            if let doc = PDFDocument(url: url) { DispatchQueue.main.async { v.document = doc } }
        }
        return v
    }
    func updateUIView(_ uiView: PDFView, context: Context) {}
}

// MARK: - B站网页播放（设置切换的另一模式）+ 登录
final class BiliHolder: ObservableObject {
    weak var webView: WKWebView?
}

struct BiliWebView: UIViewRepresentable {
    var url: URL
    var holder: BiliHolder
    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.websiteDataStore = .default()
        let wv = WKWebView(frame: .zero, configuration: cfg)
        wv.customUserAgent = webUA
        holder.webView = wv
        wv.load(URLRequest(url: url))
        return wv
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {
        if uiView.url != url { uiView.load(URLRequest(url: url)) }
    }
}

struct BiliLoginView: View {
    @StateObject var holder = BiliHolder()
    var body: some View {
        BiliWebView(url: URL(string: "https://passport.bilibili.com/login")!, holder: holder)
            .navigationTitle("登录B站").navigationBarTitleDisplayMode(.inline)
    }
}
