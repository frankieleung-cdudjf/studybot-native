import SwiftUI
import AVFoundation
import Speech
import PhotosUI
import Vision

@main
struct UyghurApp: App {
    @AppStorage("appearance") var appearance = 0 // 0跟随 1浅 2深
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(appearance == 1 ? .light : appearance == 2 ? .dark : nil)
        }
    }
}

// MARK: - TTS
final class Speaker {
    static let shared = Speaker()
    let synth = AVSpeechSynthesizer()
    func speak(_ text: String, uyghur: Bool, latin: String = "") {
        synth.stopSpeaking(at: .immediate)
        let hasUg = AVSpeechSynthesisVoice.speechVoices().contains { $0.language.hasPrefix("ug") }
        let utterText = uyghur ? (hasUg ? text : latin) : text
        let u = AVSpeechUtterance(string: utterText)
        u.voice = AVSpeechSynthesisVoice(language: uyghur ? (hasUg ? "ug-CN" : "tr-TR") : "zh-CN")
        u.rate = 0.45
        synth.speak(u)
    }
    var uyghurVoiceAvailable: Bool {
        AVSpeechSynthesisVoice.speechVoices().contains { $0.language.hasPrefix("ug") }
    }
}

// MARK: - Speech recognition (Chinese)
final class Recognizer: ObservableObject {
    @Published var text = ""
    @Published var listening = false
    private let engine = AVAudioEngine()
    private var task: SFSpeechRecognitionTask?
    func start(locale: String) {
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            guard status == .authorized, let self else { return }
            DispatchQueue.main.async { self.begin(locale: locale) }
        }
    }
    private func begin(locale: String) {
        guard let rec = SFSpeechRecognizer(locale: Locale(identifier: locale)), rec.isAvailable else {
            text = "此设备语音识别不可用"; return
        }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try? session.setActive(true, options: .notifyOthersOnDeactivation)
        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buf, _ in req.append(buf) }
        engine.prepare()
        try? engine.start()
        listening = true
        task = rec.recognitionTask(with: req) { [weak self] result, error in
            if let r = result { DispatchQueue.main.async { self?.text = r.bestTranscription.formattedString } }
            if error != nil { DispatchQueue.main.async { self?.stop() } }
        }
    }
    func stop() {
        engine.stop(); engine.inputNode.removeTap(onBus: 0)
        task?.cancel(); task = nil; listening = false
    }
}

// MARK: - Store
final class Store: ObservableObject {
    @Published var favorites: [String] = UserDefaults.standard.stringArray(forKey: "favs") ?? []
    @Published var history: [String] = UserDefaults.standard.stringArray(forKey: "hist") ?? []
    func toggleFav(_ id: String) {
        if favorites.contains(id) { favorites.removeAll { $0 == id } } else { favorites.append(id) }
        UserDefaults.standard.set(favorites, forKey: "favs")
    }
    func addHistory(_ s: String) {
        history.removeAll { $0 == s }; history.insert(s, at: 0)
        history = Array(history.prefix(50))
        UserDefaults.standard.set(history, forKey: "hist")
    }
}

// MARK: - Translation engine
struct Result { var ug: String; var latin: String; var homophone: String; var note: String }
func translate(_ input: String, zhToUg: Bool) -> Result {
    let q = input.trimmingCharacters(in: .whitespacesAndNewlines)
    if q.isEmpty { return Result(ug: "", latin: "", homophone: "", note: "") }
    if zhToUg {
        if let p = allPhrases.first(where: { $0.zh == q }) {
            return Result(ug: p.ug, latin: p.latin, homophone: p.homophone, note: "场景短语库精确匹配")
        }
        // word-by-word拼句 (longest match)
        var rest = q; var ugs: [String] = []; var lats: [String] = []; var matched = 0
        let sorted = wordDict.sorted { $0.0.count > $1.0.count }
        while !rest.isEmpty {
            if let w = sorted.first(where: { rest.hasPrefix($0.0) }) {
                ugs.append(w.1); lats.append(w.2); matched += w.0.count
                rest = String(rest.dropFirst(w.0.count))
            } else { rest = String(rest.dropFirst()) }
        }
        if matched >= max(1, q.count / 2) && !ugs.isEmpty {
            return Result(ug: ugs.joined(separator: " "), latin: lats.joined(separator: " "),
                          homophone: "", note: "词典拼句（逐词对应，语序可能需调整，仅供参考）")
        }
        let similar = allPhrases.filter { $0.zh.contains(q) || q.contains($0.zh) }.prefix(3).map { $0.zh }
        return Result(ug: "", latin: "", homophone: "",
                      note: "未收录：短语库暂无此句，不编造译文。" + (similar.isEmpty ? "可到场景短语里找相近说法。" : "相近说法：" + similar.joined(separator: "、")))
    } else {
        if let p = allPhrases.first(where: { $0.ug == q || $0.latin.lowercased() == q.lowercased() }) {
            return Result(ug: p.zh, latin: p.latin, homophone: p.homophone, note: "场景短语库精确匹配")
        }
        let similar = allPhrases.filter { $0.ug.contains(q) }.prefix(3).map { $0.zh }
        return Result(ug: "", latin: "", homophone: "",
                      note: "未收录：短语库暂无此句，不编造译文。" + (similar.isEmpty ? "" : "相近意思：" + similar.joined(separator: "、")))
    }
}

// MARK: - 三境苹果风: mesh渐变 + 液态玻璃
struct MeshBackground: View {
    var body: some View {
        if #available(iOS 18.0, *) {
            MeshGradient(width: 3, height: 3,
                points: [[0,0],[0.5,0],[1,0],[0,0.5],[0.5,0.5],[1,0.5],[0,1],[0.5,1],[1,1]],
                colors: [.teal.opacity(0.35), .cyan.opacity(0.25), .indigo.opacity(0.3),
                         .mint.opacity(0.2), Color(.systemBackground), .purple.opacity(0.18),
                         .blue.opacity(0.25), .teal.opacity(0.18), .orange.opacity(0.15)])
            .ignoresSafeArea()
        } else {
            LinearGradient(colors: [.teal.opacity(0.28), Color(.systemBackground), .indigo.opacity(0.22)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            .ignoresSafeArea()
        }
    }
}
extension View {
    func glassCard() -> some View {
        self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(.white.opacity(0.25), lineWidth: 0.7))
            .shadow(color: .black.opacity(0.08), radius: 14, y: 5)
    }
}
// MARK: - UI
struct ContentView: View {
    @State var tab = 0
    @StateObject var store = Store()
    var body: some View {
        ZStack(alignment: .bottom) {
            MeshBackground()
            Group {
                if tab == 0 { TranslateView(store: store) }
                else if tab == 1 { CameraView() }
                else { ConversationView(store: store) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // 胶囊 Tab
            HStack(spacing: 4) {
                tabButton(0, "翻译", "character.bubble")
                tabButton(1, "相机", "camera")
                tabButton(2, "对话", "person.2")
            }
            .padding(6)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.35), lineWidth: 0.8))
            .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
            .padding(.bottom, 10)
        }
    }
    func tabButton(_ i: Int, _ title: String, _ icon: String) -> some View {
        Button { withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) { tab = i } } label: {
            VStack(spacing: 2) {
                Image(systemName: icon).font(.title3)
                Text(title).font(.caption2)
            }
            .frame(width: 86, height: 52)
            .foregroundStyle(tab == i ? Color.teal : Color.primary)
            .background(tab == i ? Color.teal.opacity(0.15) : Color.clear, in: Capsule())
        }
    }
}

struct TranslateView: View {
    @ObservedObject var store: Store
    @AppStorage("appearance") var appearance = 0
    @State var zhToUg = true
    @State var input = ""
    @State var result = Result(ug: "", latin: "", homophone: "", note: "")
    @State var scene = "全部"
    @State var search = ""
    @StateObject var rec = Recognizer()
    @State var showSettings = false
    var filtered: [Phrase] {
        allPhrases.filter { (scene == "全部" || $0.scene == scene) &&
            (search.isEmpty || $0.zh.contains(search) || $0.latin.contains(search.lowercased())) }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // 上卡
                    VStack(alignment: .leading, spacing: 8) {
                        Text(zhToUg ? "简体中文" : "维吾尔语 ئۇيغۇرچە").font(.subheadline).foregroundStyle(.teal).bold()
                        TextField(zhToUg ? "输入中文" : "维文或拉丁转写", text: $input, axis: .vertical)
                            .font(.title3).lineLimit(3)
                            .environment(\.layoutDirection, zhToUg ? .leftToRight : .rightToLeft)
                        HStack {
                            Button { Speaker.shared.speak(input, uyghur: !zhToUg, latin: input) } label: { Image(systemName: "play.circle.fill").font(.title2) }
                            Spacer()
                            Button {
                                if rec.listening { rec.stop(); input = rec.text; doTranslate() }
                                else { rec.text = ""; rec.start(locale: "zh-CN") }
                            } label: {
                                Image(systemName: rec.listening ? "stop.circle.fill" : "mic.circle.fill")
                                    .font(.title2).foregroundStyle(rec.listening ? .red : .teal)
                            }
                            Button("翻译") { doTranslate() }.buttonStyle(.borderedProminent).tint(.teal)
                        }
                        if rec.listening { Text(rec.text.isEmpty ? "正在听…说完点停止" : rec.text).font(.footnote).foregroundStyle(.secondary) }
                    }
                    .padding().glassCard()
                    // 互换
                    Button { withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { zhToUg.toggle() }; swap(&input, &result.ug); result = Result(ug: "", latin: "", homophone: "", note: "") } label: {
                        Image(systemName: "arrow.up.arrow.down").padding(10)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    // 下卡
                    VStack(alignment: .leading, spacing: 8) {
                        Text(zhToUg ? "维吾尔语 ئۇيغۇرچە" : "简体中文").font(.subheadline).foregroundStyle(.teal).bold()
                        if result.ug.isEmpty {
                            Text(result.note.isEmpty ? "译文" : result.note).font(.title3).foregroundStyle(.secondary)
                        } else {
                            Text(result.ug).font(.title2)
                                .environment(\.layoutDirection, zhToUg ? .rightToLeft : .leftToRight)
                                .frame(maxWidth: .infinity, alignment: zhToUg ? .trailing : .leading)
                            if !result.latin.isEmpty { Text("发音：\(result.latin)").font(.callout).foregroundStyle(.secondary) }
                            if !result.homophone.isEmpty { Text("谐音：\(result.homophone)").font(.callout).foregroundStyle(.secondary) }
                            Text(result.note).font(.caption).foregroundStyle(.secondary)
                            HStack {
                                Button { Speaker.shared.speak(result.ug, uyghur: zhToUg, latin: result.latin) } label: { Image(systemName: "play.circle.fill").font(.title2).foregroundStyle(.teal) }
                                Button { UIPasteboard.general.string = result.ug } label: { Image(systemName: "doc.on.doc") }
                                Spacer()
                                if !Speaker.shared.uyghurVoiceAvailable && zhToUg {
                                    Text("本机无维语语音，朗读用转写近似").font(.caption2).foregroundStyle(.orange)
                                }
                            }
                        }
                    }
                    .padding().glassCard()
                    // 场景短语
                    HStack {
                        Text("生活场景短语").font(.headline); Spacer()
                        Text("\(allPhrases.count) 条").font(.caption).foregroundStyle(.secondary)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(["全部"] + scenes, id: \.self) { s in
                                Button(s) { withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { scene = s } }
                                    .padding(.horizontal, 14).padding(.vertical, 7)
                                    .background(scene == s ? Color.teal : Color(.tertiarySystemFill), in: Capsule())
                                    .foregroundStyle(scene == s ? .white : .primary)
                            }
                        }
                    }
                    TextField("搜索短语（中文或发音）", text: $search)
                        .padding(10).background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12))
                    ForEach(filtered) { p in PhraseRow(p: p, store: store) }
                    if !store.history.isEmpty {
                        HStack { Text("历史").font(.headline); Spacer()
                            Button("清空") { store.history = []; UserDefaults.standard.removeObject(forKey: "hist") }.font(.caption) }
                        ForEach(store.history.prefix(10), id: \.self) { h in
                            Button(h) { input = h; zhToUg = true; doTranslate() }
                                .frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(.primary)
                        }
                    }
                    Spacer(minLength: 90)
                }
                .padding()
            }
            .navigationTitle("Wtranslater")
            .toolbar {
                Button { showSettings = true } label: { Image(systemName: "gearshape") }
            }
            .sheet(isPresented: $showSettings) {
                Form {
                    Picker("外观", selection: $appearance) {
                        Text("跟随系统").tag(0); Text("浅色").tag(1); Text("深色").tag(2)
                    }
                    Section("说明") {
                        Text("短语库 \(allPhrases.count) 条、词典 \(wordDict.count) 词，覆盖 \(scenes.count) 个生活场景。未收录句子明说不编造。维语朗读依赖系统语音，无维语语音时用拉丁转写近似朗读。")
                            .font(.footnote)
                    }
                }
            }
        }
    }
    func doTranslate() {
        result = translate(input, zhToUg: zhToUg)
        if !input.isEmpty { store.addHistory(input) }
    }
}

struct PhraseRow: View {
    let p: Phrase
    @ObservedObject var store: Store
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(p.zh).font(.body)
                Text(p.ug).font(.title3)
                    .environment(\.layoutDirection, .rightToLeft)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                Text("\(p.latin) · 谐音 \(p.homophone)").font(.caption).foregroundStyle(.secondary)
                Text(p.scene).font(.caption2).foregroundStyle(.teal)
            }
            VStack(spacing: 10) {
                Button { Speaker.shared.speak(p.ug, uyghur: true, latin: p.latin) } label: {
                    Image(systemName: "play.circle.fill").font(.title2).foregroundStyle(.teal) }
                Button { store.toggleFav(p.id) } label: {
                    Image(systemName: store.favorites.contains(p.id) ? "star.fill" : "star")
                        .foregroundStyle(.orange) }
            }
        }
        .padding().glassCard()
    }
}

struct ConversationView: View {
    @ObservedObject var store: Store
    @StateObject var rec = Recognizer()
    @State var bubbles: [(Bool, String, String)] = [] // zhSide, main, sub
    @State var pickScene = "问候"
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(Array(bubbles.enumerated()), id: \.offset) { _, b in
                            HStack {
                                if b.0 { Spacer() }
                                VStack(alignment: b.0 ? .trailing : .leading) {
                                    Text(b.1).font(.title3)
                                    if !b.2.isEmpty { Text(b.2).font(.caption).foregroundStyle(.secondary) }
                                }
                                .padding(12)
                                .background(b.0 ? Color.teal.opacity(0.18) : Color(.secondarySystemBackground),
                                            in: RoundedRectangle(cornerRadius: 18))
                                if !b.0 { Spacer() }
                            }
                        }
                        if bubbles.isEmpty {
                            Text("对话模式：一方说中文点左下麦克风，另一方从下方选维语常用句点读，双方轮流。")
                                .font(.footnote).foregroundStyle(.secondary).padding()
                        }
                    }.padding()
                }
                Picker("场景", selection: $pickScene) { ForEach(scenes, id: \.self) { Text($0) } }
                    .pickerStyle(.menu)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(allPhrases.filter { $0.scene == pickScene }) { p in
                            Button {
                                bubbles.append((false, p.ug, "\(p.zh) · \(p.latin)"))
                                Speaker.shared.speak(p.ug, uyghur: true, latin: p.latin)
                            } label: {
                                VStack { Text(p.zh).font(.caption); Text(p.ug) }
                                    .padding(10).background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 14))
                            }.foregroundStyle(.primary)
                        }
                    }.padding(.horizontal)
                }
                HStack(spacing: 16) {
                    Button {
                        if rec.listening {
                            rec.stop()
                            let r = translate(rec.text, zhToUg: true)
                            bubbles.append((true, rec.text, r.ug.isEmpty ? r.note : "\(r.ug) · \(r.latin)"))
                            if !r.ug.isEmpty { Speaker.shared.speak(r.ug, uyghur: true, latin: r.latin) }
                        } else { rec.text = ""; rec.start(locale: "zh-CN") }
                    } label: {
                        Label(rec.listening ? "停止并翻译" : "说中文", systemImage: "mic.fill")
                            .frame(maxWidth: .infinity).padding()
                            .background(rec.listening ? Color.red : Color.teal, in: Capsule())
                            .foregroundStyle(.white)
                    }
                    Button { bubbles = [] } label: { Image(systemName: "trash").padding() }
                }.padding(.horizontal)
                if rec.listening { Text(rec.text.isEmpty ? "正在听…" : rec.text).font(.footnote) }
                Spacer(minLength: 80)
            }
            .navigationTitle("对话")
        }
    }
}

struct CameraView: View {
    @State var item: PhotosPickerItem?
    @State var ocrText = ""
    @State var result = Result(ug: "", latin: "", homophone: "", note: "")
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    PhotosPicker(selection: $item, matching: .images) {
                        Label("拍照或选图识别文字", systemImage: "camera.fill")
                            .frame(maxWidth: .infinity).padding()
                            .background(Color.teal, in: Capsule()).foregroundStyle(.white)
                    }
                    Text("说明：系统 OCR 支持中文与英文，维吾尔文阿拉伯字母识别有限；识别出的中文可直接翻译，维文招牌建议对照场景短语或请对方打字。")
                        .font(.footnote).foregroundStyle(.secondary)
                    if !ocrText.isEmpty {
                        Text(ocrText).padding().frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
                        Button("翻译识别文字") { result = translate(ocrText, zhToUg: true) }
                            .buttonStyle(.borderedProminent).tint(.teal)
                        if !result.ug.isEmpty {
                            Text(result.ug).font(.title2)
                            Text("\(result.latin) · \(result.note)").font(.caption).foregroundStyle(.secondary)
                            Button { Speaker.shared.speak(result.ug, uyghur: true, latin: result.latin) } label: {
                                Image(systemName: "play.circle.fill").font(.title).foregroundStyle(.teal) }
                        } else if !result.note.isEmpty {
                            Text(result.note).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 90)
                }.padding()
            }
            .navigationTitle("相机")
            .onChange(of: item) { newItem in
                Task {
                    guard let data = try? await newItem?.loadTransferable(type: Data.self),
                          let img = UIImage(data: data), let cg = img.cgImage else { return }
                    let req = VNRecognizeTextRequest { req, _ in
                        let lines = (req.results as? [VNRecognizedTextObservation] ?? [])
                            .compactMap { $0.topCandidates(1).first?.string }
                        DispatchQueue.main.async { ocrText = lines.joined(separator: "\n") }
                    }
                    req.recognitionLanguages = ["zh-Hans", "en-US"]
                    req.recognitionLevel = .accurate
                    try? VNImageRequestHandler(cgImage: cg).perform([req])
                }
            }
        }
    }
}
