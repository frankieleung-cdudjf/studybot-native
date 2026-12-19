import AVFoundation
import AVKit
import MediaPlayer
import SwiftUI
import UIKit
import WebKit

// MARK: - 方向锁：全屏才横屏，退出/离开强制恢复竖屏，杜绝整 App 卡横屏
enum OrientationLock {
    static var mask: UIInterfaceOrientationMask = .portrait
    @MainActor static func apply(_ newMask: UIInterfaceOrientationMask) {
        mask = newMask
        guard let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
            ?? UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
        scene.keyWindow?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        let orientations: UIInterfaceOrientationMask = newMask == .landscape ? .landscape : .portrait
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: orientations)) { _ in }
    }
}

// MARK: - B站真实流解析（view 取 cid，playurl 取 mp4 直链，带登录 Cookie）
struct BiliStream {
    var url: URL
    var quality: Int
    var acceptQuality: [Int]
    var cid: Int
    var title: String
}

enum BiliResolveError: LocalizedError {
    case needLogin, memberOnly, failed(String)
    var errorDescription: String? {
        switch self {
        case .needLogin: return "需要登录B站后播放"
        case .memberOnly: return "会员专享，无法播放"
        case .failed(let m): return m
        }
    }
}

let biliQualityNames: [Int: String] = [16: "360P", 32: "480P", 64: "720P", 80: "1080P", 112: "1080P+", 116: "1080P60", 120: "4K"]

func biliCookies() async -> String {
    await withCheckedContinuation { c in
        WKWebsiteDataStore.default().httpCookieStore.getAllCookies { cookies in
            let s = cookies.filter { $0.domain.contains("bilibili") }
                .map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
            c.resume(returning: s)
        }
    }
}

func biliAPI(_ url: URL, cookie: String) async -> [String: Any]? {
    var req = URLRequest(url: url, timeoutInterval: 15)
    req.setValue(webUA, forHTTPHeaderField: "User-Agent")
    req.setValue("https://www.bilibili.com", forHTTPHeaderField: "Referer")
    if !cookie.isEmpty { req.setValue(cookie, forHTTPHeaderField: "Cookie") }
    guard let (data, _) = try? await URLSession.shared.data(for: req),
          let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
    return obj
}

func resolveBiliStream(bvid: String, quality: Int) async throws -> BiliStream {
    let cookie = await biliCookies()
    guard let view = await biliAPI(URL(string: "https://api.bilibili.com/x/web-interface/view?bvid=\(bvid)")!, cookie: cookie),
          let data = view["data"] as? [String: Any],
          let cid = data["cid"] as? Int else {
        throw BiliResolveError.failed("视频信息获取失败")
    }
    let title = data["title"] as? String ?? ""
    if let rights = data["rights"] as? [String: Any], (rights["pay"] as? Int ?? 0) == 1 {
        throw BiliResolveError.memberOnly
    }
    // fnval=1 单文件 mp4 直链，AVPlayer 直接播；qn 为期望清晰度，实际以返回为准
    let playURL = URL(string: "https://api.bilibili.com/x/player/playurl?bvid=\(bvid)&cid=\(cid)&qn=\(quality)&fnval=1&fnver=0&fourk=1")!
    guard let play = await biliAPI(playURL, cookie: cookie) else {
        throw BiliResolveError.failed("播放流获取失败")
    }
    let code = play["code"] as? Int ?? -1
    if code == -10403 || code == -403 { throw BiliResolveError.memberOnly }
    guard code == 0, let pd = play["data"] as? [String: Any],
          let durl = pd["durl"] as? [[String: Any]],
          let first = durl.first, let urlStr = first["url"] as? String,
          let url = URL(string: urlStr) else {
        if cookie.isEmpty { throw BiliResolveError.needLogin }
        throw BiliResolveError.failed("当前账号拿不到播放流，无法播放")
    }
    let accept = (pd["accept_quality"] as? [Int]) ?? [pd["quality"] as? Int ?? quality]
    return BiliStream(url: url, quality: pd["quality"] as? Int ?? quality,
                      acceptQuality: accept, cid: cid, title: title)
}

// MARK: - 弹幕（公开弹幕 XML，真实数据叠加）
struct Danmaku: Identifiable {
    var id = UUID()
    var time: Double
    var text: String
    var lane: Int
}

func fetchDanmaku(cid: Int) async -> [Danmaku] {
    guard let url = URL(string: "https://comment.bilibili.com/\(cid).xml") else { return [] }
    var req = URLRequest(url: url, timeoutInterval: 15)
    req.setValue(webUA, forHTTPHeaderField: "User-Agent")
    guard let (data, _) = try? await URLSession.shared.data(for: req),
          let xml = String(data: data, encoding: .utf8) else { return [] }
    var out: [Danmaku] = []
    let pattern = "<d p=\"([0-9.]+),([0-9]+),[^\"]*\">([^<]+)</d>"
    guard let re = try? NSRegularExpression(pattern: pattern) else { return [] }
    let ns = xml as NSString
    for m in re.matches(in: xml, range: NSRange(location: 0, length: ns.length)) {
        let mode = Int(ns.substring(with: m.range(at: 2))) ?? 1
        guard mode <= 3, let t = Double(ns.substring(with: m.range(at: 1))) else { continue }
        let text = stripTags(ns.substring(with: m.range(at: 3)))
        if text.isEmpty || text.count > 40 { continue }
        out.append(Danmaku(time: t, text: text, lane: out.count % 5))
        if out.count >= 1500 { break }
    }
    return out.sorted { $0.time < $1.time }
}

// MARK: - 原生播放器（AVPlayer 真流，非网页壳）
@MainActor
final class NativePlayerModel: ObservableObject {
    @Published var player: AVPlayer?
    @Published var playing = false
    @Published var current: Double = 0
    @Published var duration: Double = 0
    @Published var buffered: Double = 0
    @Published var rate: Float = 1.0
    @Published var errorText = ""
    @Published var loading = true
    @Published var danmaku: [Danmaku] = []
    @Published var quality = 64
    @Published var acceptQuality: [Int] = []
    var title = ""
    private var timeObs: Any?
    private var statusObs: NSKeyValueObservation?
    weak var playerLayer: AVPlayerLayer?
    var pipController: AVPictureInPictureController?

    func load(url: URL, headers: [String: String] = [:], title: String) {
        self.title = title
        loading = true; errorText = ""
        let asset: AVURLAsset
        if headers.isEmpty { asset = AVURLAsset(url: url) }
        else { asset = AVURLAsset(url: url, options: ["AVURLAssetHTTPHeaderFieldsKey": headers]) }
        let item = AVPlayerItem(asset: asset)
        item.preferredForwardBufferDuration = 8
        let p = AVPlayer(playerItem: item)
        p.rate = rate
        player = p
        statusObs = item.observe(\.status) { [weak self] it, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                if it.status == .readyToPlay {
                    self.loading = false
                    self.duration = it.duration.seconds.isFinite ? it.duration.seconds : 0
                    self.play()
                } else if it.status == .failed {
                    self.loading = false
                    self.errorText = "无法播放"
                }
            }
        }
        timeObs = p.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.25, preferredTimescale: 600), queue: .main) { [weak self] t in
            guard let self else { return }
            self.current = t.seconds
            if let ranges = self.player?.currentItem?.loadedTimeRanges,
               let last = ranges.last?.timeRangeValue {
                self.buffered = last.start.seconds + last.duration.seconds
            }
            self.updateNowPlaying()
        }
        setupRemote()
    }

    func loadBili(bvid: String, title: String, quality: Int) async {
        loading = true; errorText = ""
        do {
            let stream = try await resolveBiliStream(bvid: bvid, quality: quality)
            self.quality = stream.quality
            acceptQuality = stream.acceptQuality
            let cookie = await biliCookies()
            var headers = ["Referer": "https://www.bilibili.com", "User-Agent": webUA]
            if !cookie.isEmpty { headers["Cookie"] = cookie }
            load(url: stream.url, headers: headers, title: stream.title.isEmpty ? title : stream.title)
            danmaku = await fetchDanmaku(cid: stream.cid)
        } catch {
            loading = false
            errorText = (error as? LocalizedError)?.errorDescription ?? "无法播放"
        }
    }

    func play() { player?.rate = rate; playing = true }
    func pause() { player?.pause(); playing = false }
    func toggle() { playing ? pause() : play() }
    func seek(to sec: Double) {
        player?.seek(to: CMTime(seconds: max(0, sec), preferredTimescale: 600),
                     toleranceBefore: .zero, toleranceAfter: .zero)
        current = max(0, sec)
    }
    func setRate(_ r: Float) {
        rate = r
        if playing { player?.rate = r }
    }
    func teardown() {
        if let timeObs { player?.removeTimeObserver(timeObs) }
        timeObs = nil; statusObs = nil
        player?.pause(); player = nil
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }
    private func setupRemote() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in self?.play(); return .success }
        center.pauseCommand.addTarget { [weak self] _ in self?.pause(); return .success }
        center.skipForwardCommand.preferredIntervals = [15]
        center.skipForwardCommand.addTarget { [weak self] _ in self?.seek(to: (self?.current ?? 0) + 15); return .success }
        center.skipBackwardCommand.preferredIntervals = [15]
        center.skipBackwardCommand.addTarget { [weak self] _ in self?.seek(to: (self?.current ?? 0) - 15); return .success }
    }
    private func updateNowPlaying() {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: title,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: current,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyPlaybackRate: playing ? rate : 0
        ]
    }
}

struct PlayerLayerView: UIViewRepresentable {
    var model: NativePlayerModel
    var fill: Bool
    func makeUIView(context: Context) -> PlayerUIView {
        let v = PlayerUIView()
        v.playerLayer.player = model.player
        model.playerLayer = v.playerLayer
        return v
    }
    func updateUIView(_ v: PlayerUIView, context: Context) {
        if v.playerLayer.player !== model.player { v.playerLayer.player = model.player }
        model.playerLayer = v.playerLayer
        v.playerLayer.videoGravity = fill ? .resizeAspectFill : .resizeAspect
    }
}
final class PlayerUIView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}

struct NativePlayerView: View {
    @EnvironmentObject var store: Store
    var item: Item
    var directURL: URL? = nil
    @StateObject var model = NativePlayerModel()
    @State var locked = false
    @State var showControls = true
    @State var danmakuOn = true
    @State var fillScreen = false
    @State var hint = ""
    @State var showLogin = false
    @State var useWeb = false
    @State var scrubbing = false
    @State var scrubValue: Double = 0
    @State var isFullscreen = false
    @Environment(\.dismiss) var dismiss

    var bvid: String {
        if let b = item.bvid { return b }
        if let r = item.url.range(of: "BV[0-9A-Za-z]+", options: .regularExpression) { return String(item.url[r]) }
        return ""
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Color.black
                if useWeb {
                    BiliWebView(url: URL(string: item.url) ?? URL(string: "https://www.bilibili.com")!,
                                holder: BiliHolder())
                } else {
                    PlayerLayerView(model: model, fill: fillScreen)
                    if danmakuOn && !model.danmaku.isEmpty { danmakuOverlay }
                    gestureLayer
                    if model.loading { ProgressView().tint(.white).scaleEffect(1.4) }
                    if !model.errorText.isEmpty { errorOverlay }
                    if !hint.isEmpty {
                        Text(hint).font(.subheadline).fontWeight(.semibold).foregroundColor(.white)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(Capsule().fill(Color.black.opacity(0.65)))
                    }
                    if locked {
                        VStack { Spacer(); HStack {
                            Button { locked = false } label: {
                                Image(systemName: "lock.fill").padding(12)
                                    .background(Circle().fill(Color.black.opacity(0.55))).foregroundColor(.white)
                            }
                            Spacer()
                        }.padding(12) }
                    } else if showControls && model.errorText.isEmpty {
                        controlsOverlay
                    }
                }
            }
            .aspectRatio(16.0 / 9.0, contentMode: .fit)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(cleanText(item.title)).font(.headline)
                    HStack(spacing: 10) {
                        Button { store.toggleFav(item) } label: {
                            Label(store.isFav(item) ? "已收藏" : "收藏", systemImage: store.isFav(item) ? "star.fill" : "star")
                        }.buttonStyle(.bordered)
                        Button { Task { await downloadCurrent() } } label: {
                            Label("下载视频", systemImage: "arrow.down.circle")
                        }.buttonStyle(.bordered)
                        Spacer()
                        Picker("", selection: $useWeb) {
                            Text("智题播放器").tag(false)
                            Text("B站网页").tag(true)
                        }.pickerStyle(.segmented).frame(width: 200)
                    }
                    if !useWeb {
                        HStack(spacing: 8) {
                            Text("倍速").fontWeight(.semibold)
                            ForEach([Float(0.5), 0.75, 1.0, 1.25, 1.5, 2.0, 3.0], id: \.self) { r in
                                Button(String(format: "%gx", Double(r))) { model.setRate(r) }
                                    .font(.caption).padding(.horizontal, 9).padding(.vertical, 6)
                                    .background(Capsule().fill(model.rate == r ? Color.blue : Color(.secondarySystemGroupedBackground)))
                                    .foregroundColor(model.rate == r ? .white : .primary)
                            }
                        }
                        Slider(value: Binding(get: { Double(model.rate) },
                                              set: { model.setRate(Float($0)) }), in: 0.25...3.0, step: 0.05)
                        if !model.acceptQuality.isEmpty {
                            HStack(spacing: 8) {
                                Text("清晰度").fontWeight(.semibold)
                                ForEach(model.acceptQuality, id: \.self) { q in
                                    Button(biliQualityNames[q] ?? "\(q)") {
                                        Task { await model.loadBili(bvid: bvid, title: item.title, quality: q) }
                                    }
                                    .font(.caption).padding(.horizontal, 10).padding(.vertical, 6)
                                    .background(Capsule().fill(model.quality == q ? Color.blue : Color(.secondarySystemGroupedBackground)))
                                    .foregroundColor(model.quality == q ? .white : .primary)
                                }
                            }
                        }
                        HStack(spacing: 16) {
                            Toggle("弹幕", isOn: $danmakuOn)
                            Toggle("铺满", isOn: $fillScreen)
                            Button { showLogin = true } label: { Label("登录B站", systemImage: "person.crop.circle") }
                        }
                    }
                }.padding().padding(.bottom, 92)
            }
        }
        .navigationTitle("播放").navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showLogin) { NavigationStack { BiliLoginView() } }
        .fullScreenCover(isPresented: $isFullscreen, onDismiss: {
            OrientationLock.apply(.portrait)
        }) {
            ZStack {
                Color.black.ignoresSafeArea()
                PlayerLayerView(model: model, fill: fillScreen).ignoresSafeArea()
                if danmakuOn && !model.danmaku.isEmpty { danmakuOverlay }
                gestureLayer
                if model.loading { ProgressView().tint(.white).scaleEffect(1.4) }
                if !hint.isEmpty {
                    Text(hint).font(.subheadline).fontWeight(.semibold).foregroundColor(.white)
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(Capsule().fill(Color.black.opacity(0.65)))
                }
                VStack {
                    HStack {
                        Button { exitFullscreen() } label: {
                            Image(systemName: "arrow.down.right.and.arrow.up.left")
                                .font(.title3).foregroundColor(.white)
                                .padding(12).background(Circle().fill(Color.black.opacity(0.55)))
                        }
                        Text(cleanDisplayTitle(item.title)).font(.subheadline).fontWeight(.semibold)
                            .foregroundColor(.white).lineLimit(1)
                        Spacer()
                    }.padding(.horizontal, 16).padding(.top, 10)
                    Spacer()
                }
                if locked {
                    VStack { Spacer(); HStack {
                        Button { locked = false } label: {
                            Image(systemName: "lock.fill").padding(12)
                                .background(Circle().fill(Color.black.opacity(0.55))).foregroundColor(.white)
                        }
                        Spacer()
                    }.padding(12) }
                } else if showControls && model.errorText.isEmpty {
                    controlsOverlay
                }
            }
            .statusBarHidden(true)
            .onAppear { OrientationLock.apply(.landscape) }
        }
        .onAppear {
            OrientationLock.apply(.portrait)
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
            try? AVAudioSession.sharedInstance().setActive(true)
            if store.biliPlayerMode == "内置浏览器" && directURL == nil { useWeb = true }
            Task { await start() }
        }
        .onDisappear { OrientationLock.apply(.portrait); model.teardown() }
    }

    func start() async {
        if let directURL {
            model.load(url: directURL, title: item.title)
        } else if !bvid.isEmpty {
            await model.loadBili(bvid: bvid, title: item.title, quality: 64)
        } else if let u = URL(string: item.url) {
            model.load(url: u, title: item.title)
        }
    }

    func downloadCurrent() async {
        // B站直链带时效与防盗链，用解析到的流地址+请求头下载到软件内
        guard !bvid.isEmpty else {
            if let directURL { await SniffDownloader.shared.download(url: directURL, title: item.title, store: store) }
            return
        }
        do {
            let stream = try await resolveBiliStream(bvid: bvid, quality: model.quality)
            let cookie = await biliCookies()
            var headers = ["Referer": "https://www.bilibili.com", "User-Agent": webUA]
            if !cookie.isEmpty { headers["Cookie"] = cookie }
            await SniffDownloader.shared.download(url: stream.url, title: cleanText(item.title),
                                                 store: store, headers: headers, ext: "mp4")
        } catch {
            store.toast = (error as? LocalizedError)?.errorDescription ?? "无法下载"
        }
    }

    var danmakuOverlay: some View {
        GeometryReader { geo in
            let now = model.current
            ForEach(model.danmaku.filter { $0.time <= now && now - $0.time < 8 }) { d in
                let progress = (now - d.time) / 8.0
                Text(d.text).font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
                    .shadow(color: .black, radius: 2)
                    .fixedSize()
                    .position(x: geo.size.width * (1.05 - progress * 1.25),
                              y: 24 + CGFloat(d.lane) * 22)
            }
        }.allowsHitTesting(false)
    }

    var gestureLayer: some View {
        Color.clear.contentShape(Rectangle())
            .gesture(locked ? nil : DragGesture(minimumDistance: 24).onEnded { v in
                let dx = v.translation.width, dy = v.translation.height
                if abs(dx) > abs(dy) {
                    let sec = Double(dx / 5)
                    model.seek(to: model.current + sec)
                    showHint(sec >= 0 ? "快进 \(Int(sec)) 秒" : "快退 \(Int(-sec)) 秒")
                } else if v.startLocation.x < 180 {
                    UIScreen.main.brightness = min(1, max(0, UIScreen.main.brightness - dy / 400))
                    showHint("亮度 \(Int(UIScreen.main.brightness * 100))%")
                } else {
                    setVolume(delta: Float(-dy / 400)); showHint("音量")
                }
            })
            .onLongPressGesture(minimumDuration: 0.4, pressing: { pressing in
                if locked { return }
                if pressing { model.player?.rate = 2.0; showHint("2.0 倍速") }
                else if model.playing { model.player?.rate = model.rate }
            }) {}
            .onTapGesture(count: 2) { if !locked { model.toggle() } }
            .onTapGesture(count: 1) { withAnimation { showControls.toggle() } }
    }

    var controlsOverlay: some View {
        VStack {
            Spacer()
            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    Text(timeText(scrubbing ? scrubValue : model.current)).font(.caption).foregroundColor(.white)
                    Slider(value: Binding(get: { scrubbing ? scrubValue : model.current },
                                          set: { scrubValue = $0 }),
                           in: 0...max(model.duration, 1)) { editing in
                        scrubbing = editing
                        if !editing { model.seek(to: scrubValue) }
                    }.tint(.blue)
                    Text(timeText(model.duration)).font(.caption).foregroundColor(.white)
                }
                HStack(spacing: 22) {
                    ctrl(locked ? "lock.fill" : "lock.open") { locked = true }
                    ctrl("gobackward.15") { model.seek(to: model.current - 15) }
                    Button { model.toggle() } label: {
                        Image(systemName: model.playing ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 44)).foregroundColor(.white)
                    }
                    ctrl("goforward.15") { model.seek(to: model.current + 15) }
                    ctrl("rectangle.on.rectangle") { startPiP() }
                    ctrl(isFullscreen ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right") { isFullscreen ? exitFullscreen() : landscape() }
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .top, endPoint: .bottom))
        }
    }

    var errorOverlay: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill").font(.largeTitle).foregroundColor(.orange)
            Text(model.errorText).font(.headline).foregroundColor(.white)
            HStack(spacing: 12) {
                Button("登录B站") { showLogin = true }.buttonStyle(.borderedProminent)
                Button("网页播放") { useWeb = true }.buttonStyle(.bordered).tint(.white)
                Button("重试") { Task { await start() } }.buttonStyle(.bordered).tint(.white)
            }
        }.padding(20)
    }

    func ctrl(_ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: icon).font(.title3).foregroundColor(.white) }
    }
    func showHint(_ t: String) {
        hint = t
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) { hint = "" }
    }
    func timeText(_ s: Double) -> String {
        guard s.isFinite, s >= 0 else { return "00:00" }
        let t = Int(s)
        return t >= 3600 ? String(format: "%d:%02d:%02d", t / 3600, t % 3600 / 60, t % 60)
                         : String(format: "%02d:%02d", t / 60, t % 60)
    }
    func setVolume(delta: Float) {
        let view = MPVolumeView(frame: .zero)
        if let slider = view.subviews.compactMap({ $0 as? UISlider }).first {
            slider.value = min(1, max(0, slider.value + delta))
        }
    }
    func startPiP() {
        guard let layer = model.playerLayer,
              AVPictureInPictureController.isPictureInPictureSupported(),
              let pip = AVPictureInPictureController(playerLayer: layer) else {
            showHint("小窗不可用"); return
        }
        pip.canStartPictureInPictureAutomaticallyFromInline = true
        model.pipController = pip // 保留引用，否则小窗立刻失效
        pip.startPictureInPicture()
    }
    func landscape() {
        // 真全屏：全屏层 + 横屏；退出走 exitFullscreen 恢复竖屏
        isFullscreen = true
    }
    func exitFullscreen() {
        isFullscreen = false
        OrientationLock.apply(.portrait)
    }
}
