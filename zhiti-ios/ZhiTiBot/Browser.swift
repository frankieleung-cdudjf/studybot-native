import SwiftUI
import WebKit
import PDFKit

struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: items, applicationActivities: nil) }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

final class WebHolder: ObservableObject {
    @Published var assets: [String] = []
    @Published var extracting = false
    weak var webView: WKWebView?
    func extract() {
        extracting = true
        let js = """
        (function(){var out=[];document.querySelectorAll('img').forEach(function(i){var s=i.currentSrc||i.src;if(s&&s.startsWith('http')&&i.naturalWidth>200)out.push(s)});document.querySelectorAll('a[href]').forEach(function(a){var h=a.href;if(/\\.(pdf|docx?|pptx?|zip)(\\?|$)/i.test(h))out.push(h)});return Array.from(new Set(out)).slice(0,60).join('\\n')})()
        """
        webView?.evaluateJavaScript(js) { [weak self] result, _ in
            DispatchQueue.main.async {
                self?.extracting = false
                if let s = result as? String {
                    self?.assets = s.split(separator: "\n").map(String.init).filter { !isPaid($0) }
                }
            }
        }
    }
}

struct WebView: UIViewRepresentable {
    var url: URL
    var holder: WebHolder
    func makeUIView(context: Context) -> WKWebView {
        let wv = WKWebView()
        wv.allowsBackForwardNavigationGestures = true
        holder.webView = wv
        wv.load(URLRequest(url: url))
        return wv
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

// 内置浏览器 + 悬浮解析下载：一键提取公开图片/文件，多选打包
struct BrowserView: View {
    @EnvironmentObject var store: Store
    var item: Item
    @StateObject var holder = WebHolder()
    @State var showAssets = false
    @State var selected: Set<String> = []
    @State var shareURLs: [URL] = []
    @State var packing = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            if let url = URL(string: item.url) { WebView(url: url, holder: holder).ignoresSafeArea(edges: .bottom) }
            Button {
                holder.extract()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { showAssets = true }
            } label: {
                HStack(spacing: 6) {
                    if holder.extracting { ProgressView().tint(.white) } else { Image(systemName: "arrow.down.circle.fill") }
                    Text("解析下载").fontWeight(.semibold)
                }
                .foregroundColor(.white).padding(.horizontal, 18).padding(.vertical, 13)
                .background(Capsule().fill(Color.blue.gradient))
                .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
            }
            .padding(.trailing, 18).padding(.bottom, 28)
        }
        .navigationTitle(item.source).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { store.toggleFav(item) } label: { Image(systemName: store.isFav(item) ? "star.fill" : "star") }
            }
        }
        .sheet(isPresented: $showAssets) { assetsSheet }
        .sheet(isPresented: Binding(get: { !shareURLs.isEmpty }, set: { if !$0 { shareURLs = [] } })) {
            ShareSheet(items: shareURLs)
        }
    }

    var assetsSheet: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if holder.assets.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "photo.on.rectangle.angled").font(.largeTitle).foregroundColor(.secondary)
                        Text("本页未解析到公开图片/文件\n可等页面加载完再点悬浮按钮，或用系统分享打开原文").multilineTextAlignment(.center).foregroundColor(.secondary)
                    }.padding(30)
                } else {
                    List(holder.assets, id: \.self) { a in
                        HStack(spacing: 12) {
                            Image(systemName: selected.contains(a) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(selected.contains(a) ? .blue : .secondary).font(.title3)
                            if a.lowercased().contains(".pdf") || a.lowercased().contains(".doc") {
                                Image(systemName: "doc.richtext").font(.title2).foregroundColor(.red)
                            } else {
                                AsyncImage(url: URL(string: a)) { img in img.resizable().scaledToFill() } placeholder: { Color.gray.opacity(0.2) }
                                    .frame(width: 56, height: 56).clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            Text(URL(string: a)?.lastPathComponent ?? a).lineLimit(2).font(.footnote)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { if selected.contains(a) { selected.remove(a) } else { selected.insert(a) } }
                    }
                }
                HStack(spacing: 12) {
                    Button(selected.count == holder.assets.count && !holder.assets.isEmpty ? "取消全选" : "全选") {
                        selected = selected.count == holder.assets.count ? [] : Set(holder.assets)
                    }.buttonStyle(.bordered)
                    Button { Task { await pack() } } label: {
                        if packing { ProgressView() } else { Text("一键下载打包（\(selected.count)）") }
                    }.buttonStyle(.borderedProminent).disabled(selected.isEmpty || packing)
                }.padding()
            }
            .navigationTitle("解析到的公开内容").navigationBarTitleDisplayMode(.inline)
        }.presentationDetents([.medium, .large])
    }

    func pack() async {
        packing = true
        var images: [UIImage] = []
        var files: [URL] = []
        for a in selected {
            guard let url = URL(string: a), let (data, _) = try? await URLSession.shared.data(from: url) else { continue }
            if let img = UIImage(data: data) { images.append(img) }
            else {
                let dest = store.downloadDir.appendingPathComponent(url.lastPathComponent.isEmpty ? "file.bin" : url.lastPathComponent)
                try? data.write(to: dest); files.append(dest)
            }
        }
        if !images.isEmpty, let pdf = makeImagesPDF(images: images, title: item.title) {
            let dest = store.downloadDir.appendingPathComponent(store.sanitize(item.title) + "-打包.pdf")
            try? pdf.write(to: dest); files.insert(dest, at: 0)
        }
        store.refreshDownloads()
        packing = false; showAssets = false
        store.toast = files.isEmpty ? "打包失败，公开内容可能已失效" : "已打包 \(files.count) 个文件"
        shareURLs = files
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
            (title as NSString).draw(at: CGPoint(x: 20, y: 18), withAttributes: [.font: UIFont.systemFont(ofSize: 11), .foregroundColor: UIColor.gray])
        }
    }
}

// 组卷 PDF：题目在前，答案解析统一放末尾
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
                let rect = CGRect(x: 45, y: y, width: page.width - 90, height: 200)
                let h = (text as NSString).boundingRect(with: CGSize(width: rect.width, height: 400), options: .usesLineFragmentOrigin, attributes: attrs, context: nil).height
                if y + h > page.height - 50 { ctx.beginPage(); y = 50 }
                (text as NSString).draw(in: CGRect(x: 45, y: y, width: rect.width, height: h + 4), withAttributes: attrs)
                y += h + 12
            }
        }
        var lines: [(String, CGFloat, Bool)] = [(title, 22, true), ("智题引擎Bot 组卷 · 共 \(questions.count) 份题目", 12, false)]
        for (i, q) in questions.enumerated() {
            lines.append(("\(i + 1). \(q.title)", 14, true))
            lines.append(("\(q.subject) · \(q.kind) · 来源：\(q.source)\n\(q.summary)\n原文：\(q.url)", 11, false))
        }
        drawLines(lines)
        var alines: [(String, CGFloat, Bool)] = [("参考答案与解析（附在末尾）", 20, true)]
        if answers.isEmpty { alines.append(("本卷未收藏对应答案解析，请在搜索中收藏答案后重新组卷。", 12, false)) }
        for (i, a) in answers.enumerated() {
            alines.append(("\(i + 1). \(a.title)", 14, true))
            alines.append(("\(a.summary)\n原文：\(a.url)", 11, false))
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

// MARK: - B站播放：自带播放器（官方嵌入播放器，横屏全屏+弹幕）/ 内置浏览器，设置可切换
struct BiliWebView: UIViewRepresentable {
    var url: URL
    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        let wv = WKWebView(frame: .zero, configuration: cfg)
        wv.scrollView.isScrollEnabled = false
        wv.load(URLRequest(url: url))
        return wv
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {
        if uiView.url != url { uiView.load(URLRequest(url: url)) }
    }
}

struct BiliPlayerView: View {
    @EnvironmentObject var store: Store
    var item: Item
    @State var danmaku = true
    @State var mode = ""
    var bvid: String {
        if let b = item.bvid { return b }
        if let r = item.url.range(of: "BV[0-9A-Za-z]+", options: .regularExpression) { return String(item.url[r]) }
        return ""
    }
    var playURL: URL {
        if mode == "内置浏览器" || bvid.isEmpty {
            return URL(string: item.url) ?? URL(string: "https://www.bilibili.com")!
        }
        return URL(string: "https://player.bilibili.com/player.html?bvid=\(bvid)&page=1&high_quality=1&danmaku=\(danmaku ? 1 : 0)&autoplay=1")!
    }
    var body: some View {
        VStack(spacing: 0) {
            BiliWebView(url: playURL)
                .aspectRatio(16.0/9.0, contentMode: .fit)
                .background(Color.black)
            VStack(alignment: .leading, spacing: 12) {
                Text(item.title).font(.headline)
                Text(item.summary).font(.caption).foregroundColor(.secondary)
                Picker("播放方式", selection: $mode) {
                    Text("自带播放器").tag("自带播放器")
                    Text("内置浏览器").tag("内置浏览器")
                }.pickerStyle(.segmented)
                HStack(spacing: 12) {
                    Toggle("弹幕", isOn: $danmaku).disabled(mode == "内置浏览器")
                    Button { store.toggleFav(item) } label: { Label(store.isFav(item) ? "已收藏" : "收藏", systemImage: "star") }.buttonStyle(.bordered)
                }
                Text("横屏旋转手机即可全屏观看；自带播放器为B站官方嵌入播放器，支持弹幕开关。播放方式可在「我的」设置默认。")
                    .font(.caption).foregroundColor(.secondary)
                Spacer()
            }.padding()
        }
        .navigationTitle("B站视频").navigationBarTitleDisplayMode(.inline)
        .onAppear { if mode.isEmpty { mode = store.biliPlayerMode } }
    }
}
