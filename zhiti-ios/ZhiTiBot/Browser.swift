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

// MARK: - B站播放：自带播放器/内置浏览器切换，登录长期保留，完整播放控制
final class BiliHolder: ObservableObject {
    weak var webView: WKWebView?
    @Published var blockedText = ""
    func js(_ script: String) { webView?.evaluateJavaScript(script, completionHandler: nil) }
    func setRate(_ r: Double) { js("var v=document.querySelector('video'); if(v){v.playbackRate=\(r)}") }
    func seek(_ delta: Double) { js("var v=document.querySelector('video'); if(v){v.currentTime+=(\(delta))}") }
    func togglePlay() { js("var v=document.querySelector('video'); if(v){v.paused?v.play():v.pause()}") }
    func setLoop(_ on: Bool) { js("var v=document.querySelector('video'); if(v){v.loop=\(on ? "true" : "false")}") }
    func setMute(_ on: Bool) { js("var v=document.querySelector('video'); if(v){v.muted=\(on ? "true" : "false")}") }
    func pip() { js("var v=document.querySelector('video'); if(v&&document.pictureInPictureEnabled){v.requestPictureInPicture()}") }
    func checkBlocked() {
        webView?.evaluateJavaScript("document.body.innerText.slice(0,2000)") { [weak self] r, _ in
            DispatchQueue.main.async {
                let t = (r as? String) ?? ""
                if t.contains("大会员") || t.contains("会员专享") || t.contains("无法播放") || t.contains("付费") {
                    self?.blockedText = "该视频为会员/付费内容，当前账号拿不到播放流，无法播放。可登录大会员账号后重试。"
                } else { self?.blockedText = "" }
            }
        }
    }
}

struct BiliWebView: UIViewRepresentable {
    var url: URL
    var holder: BiliHolder
    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.websiteDataStore = .default() // 登录 Cookie 长期保留
        let wv = WKWebView(frame: .zero, configuration: cfg)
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
        VStack(spacing: 0) {
            Text("登录后状态长期保留，720P/1080P 清晰度按账号权益解锁；会员专享拿不到流会显示无法播放。")
                .font(.caption).foregroundColor(.secondary).padding(10)
            BiliWebView(url: URL(string: "https://passport.bilibili.com/login")!, holder: holder)
        }.navigationTitle("登录B站").navigationBarTitleDisplayMode(.inline)
    }
}

struct BiliPlayerView: View {
    @EnvironmentObject var store: Store
    var item: Item
    @StateObject var holder = BiliHolder()
    @State var danmaku = true
    @State var mode = ""
    @State var locked = false
    @State var speed: Double = 1.0
    @State var clarity = "高清"
    @State var aspect: CGFloat = 16.0/9.0
    @State var loop = false
    @State var muted = false
    @State var showLogin = false
    @State var gestureHint = ""
    @State var reloadTick = 0
    var bvid: String {
        if let b = item.bvid { return b }
        if let r = item.url.range(of: "BV[0-9A-Za-z]+", options: .regularExpression) { return String(item.url[r]) }
        return ""
    }
    var playURL: URL {
        if mode == "内置浏览器" || bvid.isEmpty {
            return URL(string: item.url) ?? URL(string: "https://www.bilibili.com")!
        }
        let hq = clarity == "流畅" ? 0 : 1
        return URL(string: "https://player.bilibili.com/player.html?bvid=\(bvid)&page=1&high_quality=\(hq)&danmaku=\(danmaku ? 1 : 0)&autoplay=1&t=\(reloadTick)")!
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ZStack {
                    BiliWebView(url: playURL, holder: holder)
                        .aspectRatio(aspect, contentMode: .fit).background(Color.black)
                    // 手势层：左滑亮度/右滑音量/横滑快进退/长按倍速/双击暂停；锁定时只留解锁
                    Color.clear.contentShape(Rectangle())
                        .gesture(locked ? nil : DragGesture(minimumDistance: 24).onEnded { v in
                            let dx = v.translation.width, dy = v.translation.height
                            if abs(dx) > abs(dy) {
                                let sec = Double(dx / 6)
                                holder.seek(sec); hint(sec >= 0 ? "快进 \(Int(sec)) 秒" : "快退 \(Int(-sec)) 秒")
                            } else if v.startLocation.x < 180 {
                                UIScreen.main.brightness = min(1, max(0, UIScreen.main.brightness - dy / 400))
                                hint("亮度 \(Int(UIScreen.main.brightness * 100))%")
                            } else {
                                setVolume(delta: Float(-dy / 400)); hint("音量调节")
                            }
                        })
                        .onLongPressGesture(minimumDuration: 0.4, pressing: { pressing in
                            if locked { return }
                            holder.setRate(pressing ? 2.0 : speed); if pressing { hint("2.0 倍速播放中") }
                        }) {}
                        .onTapGesture(count: 2) { if !locked { holder.togglePlay(); hint("播放/暂停") } }
                    if locked {
                        VStack { Spacer(); HStack {
                            Button { locked = false } label: { Image(systemName: "lock.fill").padding(12).background(Circle().fill(Color.black.opacity(0.55))).foregroundColor(.white) }
                            Spacer() }.padding(12) }
                    }
                    if !gestureHint.isEmpty {
                        Text(gestureHint).font(.subheadline).fontWeight(.semibold).foregroundColor(.white)
                            .padding(.horizontal, 14).padding(.vertical, 8).background(Capsule().fill(Color.black.opacity(0.65)))
                    }
                    if !holder.blockedText.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill").font(.largeTitle).foregroundColor(.orange)
                            Text(holder.blockedText).multilineTextAlignment(.center).foregroundColor(.white).font(.subheadline)
                            Button("登录B站账号") { showLogin = true }.buttonStyle(.borderedProminent)
                        }.padding(20).background(RoundedRectangle(cornerRadius: 18).fill(Color.black.opacity(0.78))).padding()
                    }
                }
                Text(item.title).font(.headline)
                Text(item.summary).font(.caption).foregroundColor(.secondary)
                Picker("播放方式", selection: $mode) {
                    Text("自带播放器").tag("自带播放器"); Text("内置浏览器").tag("内置浏览器")
                }.pickerStyle(.segmented)
                // 完整控制条
                HStack(spacing: 14) {
                    ctrl(locked ? "lock.fill" : "lock.open", locked ? "已锁定" : "锁定") { locked.toggle() }
                    ctrl("gobackward.10", "快退") { holder.seek(-10) }
                    ctrl("playpause.fill", "播放暂停") { holder.togglePlay() }
                    ctrl("goforward.10", "快进") { holder.seek(10) }
                    ctrl("rectangle.on.rectangle", "小窗") { holder.pip(); hint("已请求画中画小窗") }
                    ctrl("arrow.up.left.and.arrow.down.right", "横屏全屏") { landscape() }
                }
                HStack(spacing: 14) {
                    ctrl(loop ? "repeat.1" : "repeat", "循环") { loop.toggle(); holder.setLoop(loop) }
                    ctrl(muted ? "speaker.slash.fill" : "speaker.wave.2.fill", "静音") { muted.toggle(); holder.setMute(muted) }
                    ctrl("person.crop.circle", "登录B站") { showLogin = true }
                    ctrl(store.isFav(item) ? "star.fill" : "star", "收藏") { store.toggleFav(item) }
                    ctrl("arrow.clockwise", "刷新") { reloadTick += 1 }
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack { Text("倍速 \(String(format: "%.2f", speed))x").fontWeight(.semibold); Spacer()
                        ForEach([0.5, 1.0, 1.5, 2.0, 3.0], id: \.self) { r in
                            Button("\(r, specifier: "%.1f")x") { speed = r; holder.setRate(r) }.font(.caption).buttonStyle(.bordered)
                        } }
                    Slider(value: $speed, in: 0.25...3.0, step: 0.05) { _ in holder.setRate(speed) }
                    Text("自定义倍速拖动滑杆；长按画面临时 2 倍速，松手恢复。").font(.caption).foregroundColor(.secondary)
                }
                HStack(spacing: 10) {
                    Text("清晰度").fontWeight(.semibold)
                    ForEach(["流畅", "高清", "720P", "1080P"], id: \.self) { c in
                        Button(c) { clarity = c; reloadTick += 1; hint("清晰度 \(c)（登录后按权益解锁）") }
                            .font(.caption).padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Capsule().fill(clarity == c ? Color.blue : Color(.secondarySystemGroupedBackground)))
                            .foregroundColor(clarity == c ? .white : .primary)
                    }
                }
                HStack(spacing: 10) {
                    Text("画面尺寸").fontWeight(.semibold)
                    Button("16:9") { aspect = 16.0/9.0 }.buttonStyle(.bordered)
                    Button("4:3") { aspect = 4.0/3.0 }.buttonStyle(.bordered)
                    Button("铺满") { aspect = 19.5/9.0 }.buttonStyle(.bordered)
                    Toggle("弹幕", isOn: $danmaku).disabled(mode == "内置浏览器")
                }
                Text("手势：左侧上下滑亮度、右侧上下滑音量、横滑快进快退、双击暂停、长按倍速。后台播放：切后台后用系统控制中心/小窗继续；登录状态长期保留。")
                    .font(.caption).foregroundColor(.secondary)
            }.padding().padding(.bottom, 92)
        }
        .navigationTitle("B站视频").navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showLogin) { NavigationStack { BiliLoginView() } }
        .onAppear {
            if mode.isEmpty { mode = store.biliPlayerMode }
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
            try? AVAudioSession.sharedInstance().setActive(true)
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) { holder.checkBlocked() }
        }
        .onChange(of: mode) { _, _ in DispatchQueue.main.asyncAfter(deadline: .now() + 4) { holder.checkBlocked() } }
    }
    func ctrl(_ icon: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { VStack(spacing: 3) { Image(systemName: icon); Text(label).font(.caption2) }.frame(maxWidth: .infinity) }
            .buttonStyle(.plain).foregroundColor(.primary)
    }
    func hint(_ t: String) {
        gestureHint = t
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { gestureHint = "" }
    }
    func setVolume(delta: Float) {
        let view = MPVolumeView(frame: .zero)
        if let slider = view.subviews.compactMap({ $0 as? UISlider }).first {
            slider.value = min(1, max(0, slider.value + delta))
        }
    }
    func landscape() {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: .landscape)) { _ in }
        holder.js("var v=document.querySelector('video'); if(v&&v.webkitEnterFullscreen){v.webkitEnterFullscreen()}")
    }
}
