import SwiftUI
import PhotosUI
import Vision
import UIKit

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content.padding(16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.primary.opacity(0.07)))
            .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
    }
}

// 封面加载：带 UA/Referer 防盗链，失败回落彩色图标，不留灰占位
final class CoverCache {
    static let shared = NSCache<NSString, UIImage>()
}
struct CoverImage: View {
    var urlString: String
    var source: String
    @State var image: UIImage?
    @State var failed = false
    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else if failed {
                LinearGradient(colors: [.blue.opacity(0.55), .purple.opacity(0.55)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .overlay(Image(systemName: "photo").foregroundColor(.white))
            } else {
                LinearGradient(colors: [.blue.opacity(0.25), .cyan.opacity(0.25)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .overlay(ProgressView().tint(.white))
            }
        }
        .task(id: urlString) { await load() }
    }
    func load() async {
        if let hit = CoverCache.shared.object(forKey: urlString as NSString) { image = hit; return }
        guard let url = URL(string: urlString) else { failed = true; return }
        var req = URLRequest(url: url, timeoutInterval: 15)
        req.setValue(webUA, forHTTPHeaderField: "User-Agent")
        let referer: String
        switch source {
        case "小红书": referer = "https://www.xiaohongshu.com/"
        case "抖音": referer = "https://www.douyin.com/"
        case "B站": referer = "https://www.bilibili.com/"
        default: referer = "https://www.toutiao.com/"
        }
        req.setValue(referer, forHTTPHeaderField: "Referer")
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode ?? 200 < 400,
              let img = UIImage(data: data) else { failed = true; return }
        CoverCache.shared.setObject(img, forKey: urlString as NSString)
        image = img
    }
}

struct ItemRow: View {
    @EnvironmentObject var store: Store
    var item: Item
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if let cover = item.cover {
                CoverImage(urlString: cover, source: item.source)
                    .frame(width: 96, height: 64).clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay {
                        if item.isVideo {
                            Image(systemName: "play.circle.fill").foregroundColor(.white).font(.title2).shadow(radius: 4)
                        }
                    }
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 14).fill((subjectColors[item.subject] ?? .blue).gradient)
                    Image(systemName: item.isPDF ? "doc.richtext" : (item.isLocal ? "books.vertical" : "doc.text.magnifyingglass"))
                        .foregroundColor(.white).font(.title3)
                }.frame(width: 52, height: 52)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(cleanDisplayTitle(item.title)).font(.subheadline).fontWeight(.semibold).lineLimit(2)
                if !item.summary.isEmpty && item.summary != item.source {
                    Text(cleanText(item.summary)).font(.caption).foregroundColor(.secondary).lineLimit(2)
                }
                HStack(spacing: 6) {
                    badge(item.source, .blue); badge(item.subject, subjectColors[item.subject] ?? .gray); badge(item.kind, .orange)
                    Spacer()
                    Button { store.toggleFav(item) } label: {
                        Image(systemName: store.isFav(item) ? "star.fill" : "star").foregroundColor(.yellow)
                    }.buttonStyle(.plain)
                }
            }
        }.padding(.vertical, 6).frame(minHeight: 76, alignment: .top)
    }
    func badge(_ t: String, _ c: Color) -> some View {
        Text(t).font(.caption2).padding(.horizontal, 7).padding(.vertical, 3)
            .background(Capsule().fill(c.opacity(0.15))).foregroundColor(c)
    }
}

struct DetailView: View {
    @EnvironmentObject var store: Store
    var item: Item
    @State var shareURLs: [URL] = []
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(cleanDisplayTitle(item.title)).font(.title3).fontWeight(.bold)
                HStack(spacing: 6) {
                    Text(item.source).badgeStyle(.blue); Text(item.subject).badgeStyle(.purple)
                    Text(item.kind).badgeStyle(.orange)
                }
                if let cover = item.cover {
                    CoverImage(urlString: cover, source: item.source)
                        .frame(height: 220).clipShape(RoundedRectangle(cornerRadius: 16))
                }
                if item.source == "B站" {
                    NavigationLink { NativePlayerView(item: item) } label: {
                        Label("播放", systemImage: "play.tv.fill").frame(maxWidth: .infinity)
                    }.buttonStyle(.borderedProminent)
                }
                if let local = store.offlineURL(item) {
                    PDFPreview(url: local).frame(height: 560).clipShape(RoundedRectangle(cornerRadius: 16))
                } else if item.isPDF, let url = URL(string: item.url) {
                    PDFPreview(url: url).frame(height: 480).clipShape(RoundedRectangle(cornerRadius: 16))
                } else if item.isImage, let url = URL(string: item.url) {
                    AsyncImage(url: url) { img in img.resizable().scaledToFit() } placeholder: { ProgressView() }
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                if !item.summary.isEmpty && item.summary != item.source {
                    Text(cleanText(item.summary)).foregroundColor(.secondary)
                }
                if item.isMock && !item.tags.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("考点").fontWeight(.bold)
                        FlowChips(items: item.tags) { _ in }
                    }
                }
                VStack(spacing: 10) {
                    if !item.isOffline && !item.isMock {
                        NavigationLink { BrowserView(item: item) } label: {
                            Label(item.source == "小红书" || item.source == "抖音"
                                  ? "打开帖子 · 预览下载图片/文件" : "打开原文",
                                  systemImage: "safari").frame(maxWidth: .infinity)
                        }.buttonStyle(.borderedProminent)
                    }
                    HStack(spacing: 10) {
                        if !item.isMock {
                            Button { Task { await store.download(item) } } label: { Label("下载", systemImage: "arrow.down.circle").frame(maxWidth: .infinity) }.buttonStyle(.bordered)
                        }
                        Button { store.toggleFav(item) } label: { Label(store.isFav(item) ? "已收藏" : "收藏", systemImage: "star").frame(maxWidth: .infinity) }.buttonStyle(.bordered)
                        Button { if let local = store.offlineURL(item) { shareURLs = [local] } else if let u = URL(string: item.url) { shareURLs = [u] } } label: { Label("分享", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }.buttonStyle(.bordered)
                    }
                }
            }.padding().padding(.bottom, 92)
        }
        .navigationTitle("详情").navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: Binding(get: { !shareURLs.isEmpty }, set: { if !$0 { shareURLs = [] } })) { ShareSheet(items: shareURLs) }
    }
}
extension Text {
    func badgeStyle(_ c: Color) -> some View {
        self.font(.caption).padding(.horizontal, 9).padding(.vertical, 4)
            .background(Capsule().fill(c.opacity(0.15))).foregroundColor(c)
    }
}

struct HomeView: View {
    @EnvironmentObject var store: Store
    @State var hotSubject = "数学"
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("智题引擎Bot").font(.largeTitle).fontWeight(.bold)
                            .foregroundStyle(LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing))
                        HStack(spacing: 8) {
                            platformChip("小红书图片", "book.pages", .red) {
                                store.setSource("小红书", true); store.showImages = true; store.saveSwitches(); store.tab = 1
                            }
                            platformChip("抖音图文", "music.note", .primary) {
                                store.setSource("抖音", true); store.showImages = true; store.saveSwitches(); store.tab = 1
                            }
                            platformChip("B站视频", "play.tv", .pink) {
                                store.setSource("B站", true); store.showVideos = true; store.saveSwitches(); store.tab = 1
                            }
                        }
                    }
                    Button { store.tab = 1 } label: {
                        HStack { Image(systemName: "magnifyingglass"); Text("知识点 / 帖子名 / 文件名").foregroundColor(.secondary); Spacer() }
                            .padding(14).background(Capsule().fill(Color(.secondarySystemGroupedBackground)))
                    }.buttonStyle(.plain)
                    HStack(spacing: 10) {
                        ForEach(["数学", "英语", "物理", "化学", "生物"], id: \.self) { s in
                            Button { store.subject = s; hotSubject = s; store.tab = 1 } label: {
                                VStack(spacing: 6) {
                                    Image(systemName: icon(s)).font(.title3)
                                    Text(s).font(.caption).fontWeight(.semibold)
                                }.frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(RoundedRectangle(cornerRadius: 18).fill((subjectColors[s] ?? .blue).opacity(0.14)))
                                .foregroundColor(subjectColors[s] ?? .blue)
                            }.buttonStyle(.plain)
                        }
                    }
                    HStack(spacing: 10) {
                        quick("拍照搜同款", "camera.viewfinder") { store.mode = 2; store.tab = 1 }
                        quick("真题专区", "doc.richtext") { store.query = "高考真题试卷"; store.tab = 1; Task { await store.runSearch() } }
                        quick("模拟专区", "doc.on.doc") { store.query = "模拟试卷"; store.tab = 1; Task { await store.runSearch() } }
                    }
                    Card { VStack(alignment: .leading, spacing: 12) {
                        HStack { Text("热门知识点").fontWeight(.bold); Spacer()
                            Picker("", selection: $hotSubject) { ForEach(["数学", "英语", "物理", "化学", "生物"], id: \.self) { Text($0) } }.pickerStyle(.menu) }
                        FlowChips(items: hotPoints[hotSubject] ?? []) { p in
                            store.subject = hotSubject; store.query = p; store.mode = 0; store.tab = 1
                            Task { await store.runSearch() }
                        }
                    } }
                    if !store.history.isEmpty {
                        Card { VStack(alignment: .leading, spacing: 10) {
                            HStack { Text("最近搜索").fontWeight(.bold); Spacer()
                                Button("清空") { store.history = []; UserDefaults.standard.set([String](), forKey: "history") }.font(.caption) }
                            FlowChips(items: Array(store.history.prefix(8))) { p in store.query = p; store.tab = 1; Task { await store.runSearch() } }
                        } }
                    }
                    HStack(spacing: 10) {
                        statCard("离线真题", "\(store.offlinePapers.count) 份")
                        statCard("真题/模拟", "\(store.localPapers.count)/\(store.mockPapers.count)")
                        statCard("收藏", "\(store.favorites.count)")
                    }
                }.padding().padding(.bottom, 92)
            }
            .navigationTitle("首页").navigationBarTitleDisplayMode(.inline)
        }
    }
    func platformChip(_ t: String, _ icon: String, _ color: Color, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(t, systemImage: icon).font(.caption).fontWeight(.semibold)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(Color.primary.opacity(0.08)))
                .foregroundColor(color)
        }.buttonStyle(.plain)
    }
    func statCard(_ t: String, _ v: String) -> some View {
        VStack(spacing: 4) { Text(v).font(.headline); Text(t).font(.caption).foregroundColor(.secondary) }
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground)))
    }
    func icon(_ s: String) -> String { ["数学": "function", "英语": "character.book.closed", "物理": "atom", "化学": "flask", "生物": "leaf"][s] ?? "book" }
    func quick(_ t: String, _ i: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) { VStack(spacing: 6) { Image(systemName: i).font(.title3); Text(t).font(.caption).fontWeight(.semibold) }
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground))) }.buttonStyle(.plain)
    }
}

struct FlowChips: View {
    var items: [String]; var tap: (String) -> Void
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { p in
                Button(p) { tap(p) }.font(.subheadline).lineLimit(1).padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Capsule().fill(Color.blue.opacity(0.12))).foregroundColor(.blue)
            }
        }
    }
}

struct SearchView: View {
    @EnvironmentObject var store: Store
    @State var photoItem: PhotosPickerItem?
    @State var ocrText = ""
    @State var showCamera = false
    @State var showFilters = false
    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                Picker("", selection: $store.mode) {
                    Text("知识点").tag(0); Text("帖子/文件").tag(1); Text("拍照搜同款").tag(2)
                }.pickerStyle(.segmented).padding(.horizontal)
                if store.mode == 2 {
                    Card { VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            PhotosPicker(selection: $photoItem, matching: .images) { Label("相册选图", systemImage: "photo") }.buttonStyle(.borderedProminent)
                            Button { showCamera = true } label: { Label("拍照", systemImage: "camera") }.buttonStyle(.bordered)
                        }
                        if !ocrText.isEmpty { Text("识别：\(ocrText)").font(.caption).lineLimit(3) }
                    } }.padding(.horizontal)
                } else {
                    HStack(spacing: 8) {
                        HStack { Image(systemName: "magnifyingglass").foregroundColor(.secondary)
                            TextField(store.mode == 0 ? "知识点" : "帖子或文件名", text: $store.query)
                                .submitLabel(.search).onSubmit { Task { await store.runSearch() } }
                        }.padding(12).background(Capsule().fill(Color(.secondarySystemGroupedBackground)))
                        Button { withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { showFilters.toggle() } } label: {
                            Image(systemName: "slider.horizontal.3")
                        }.buttonStyle(.bordered)
                        Button("嗅探") { Task { await store.runSearch() } }.buttonStyle(.borderedProminent).disabled(store.searching)
                    }.padding(.horizontal)
                }
                // 科目快选
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(subjects, id: \.self) { s in
                            Button(s) { store.subject = s }.font(.subheadline).fontWeight(store.subject == s ? .bold : .regular)
                                .padding(.horizontal, 14).padding(.vertical, 7)
                                .background(Capsule().fill(store.subject == s ? Color.blue : Color(.secondarySystemGroupedBackground)))
                                .foregroundColor(store.subject == s ? .white : .primary)
                        }
                    }.padding(.horizontal)
                }
                if showFilters { filterPanel }
                if store.searching { HStack { ProgressView(); Text(store.statusText).font(.caption).foregroundColor(.secondary) } }
                else if !store.statusText.isEmpty { Text(store.statusText).font(.caption).foregroundColor(.secondary).padding(.horizontal) }
                if !store.sourceStatus.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(store.sourceStatus.sorted { $0.key < $1.key }, id: \.key) { kv in
                                Text("\(kv.key) \(kv.value)")
                                    .font(.caption2).padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(Capsule().fill(Color.blue.opacity(0.10))).foregroundColor(.blue)
                            }
                        }.padding(.horizontal)
                    }
                }
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(store.results) { item in
                            NavigationLink { DetailView(item: item) } label: {
                                HStack(spacing: 4) {
                                    ItemRow(item: item)
                                    Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                }
                                .padding(.horizontal).contentShape(Rectangle())
                            }.buttonStyle(.plain)
                            Divider().padding(.leading, 124)
                        }
                        if store.results.isEmpty && !store.searching {
                            Text("暂无结果").foregroundColor(.secondary).padding(.top, 40)
                        }
                    }
                }.padding(.bottom, 84)
            }
            .navigationTitle("搜索").navigationBarTitleDisplayMode(.inline)
            .onChange(of: photoItem) { _, new in
                guard let new else { return }
                Task {
                    if let data = try? await new.loadTransferable(type: Data.self), let img = UIImage(data: data) { recognize(img) }
                }
            }
            .sheet(isPresented: $showCamera) { CameraPicker { img in recognize(img) } }
        }
    }

    // 详细开关：平台 / StudyBot题库 / 内容类型 / 学段
    var filterPanel: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Text("平台").fontWeight(.bold)
                ForEach(sourceDefs) { d in
                    Toggle(isOn: Binding(get: { store.enabledSources.contains(d.name) },
                                         set: { store.setSource(d.name, $0) })) {
                        HStack(spacing: 8) {
                            Label(d.name, systemImage: d.icon)
                            Text(d.role).font(.caption).foregroundColor(.secondary)
                        }
                    }
                }
                Divider()
                Text("StudyBot 题库").fontWeight(.bold)
                Toggle("真题题库（\(store.localPapers.count) 份）", isOn: $store.includeRealBank)
                Toggle("模拟题库（\(store.mockPapers.count) 份）", isOn: $store.includeMockBank)
                Toggle("离线真题（\(store.offlinePapers.count) 份）", isOn: $store.includeOffline)
                Divider()
                Text("内容").fontWeight(.bold)
                Toggle("图片帖子（小红书/抖音主力）", isOn: $store.showImages)
                Toggle("文件/试卷", isOn: $store.showFiles)
                Toggle("B站视频", isOn: $store.showVideos)
                Toggle("只看高中/高考", isOn: $store.seniorOnly)
            }
            .onChange(of: store.includeRealBank) { _, _ in store.saveSwitches() }
            .onChange(of: store.includeMockBank) { _, _ in store.saveSwitches() }
            .onChange(of: store.includeOffline) { _, _ in store.saveSwitches() }
            .onChange(of: store.showImages) { _, _ in store.saveSwitches() }
            .onChange(of: store.showFiles) { _, _ in store.saveSwitches() }
            .onChange(of: store.showVideos) { _, _ in store.saveSwitches() }
            .onChange(of: store.seniorOnly) { _, _ in store.saveSwitches() }
        }
        .padding(.horizontal)
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    func recognize(_ img: UIImage) {
        guard let cg = img.cgImage else { return }
        let req = VNRecognizeTextRequest { request, _ in
            let text = (request.results as? [VNRecognizedTextObservation] ?? [])
                .compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
            DispatchQueue.main.async {
                ocrText = text
                store.query = String(text.prefix(40))
                store.mode = 0
                Task { await store.runSearch() }
            }
        }
        req.recognitionLanguages = ["zh-Hans", "en-US"]; req.recognitionLevel = .accurate
        DispatchQueue.global(qos: .userInitiated).async { try? VNImageRequestHandler(cgImage: cg).perform([req]) }
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    var done: (UIImage) -> Void
    @Environment(\.dismiss) var dismiss
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController(); p.sourceType = .camera; p.delegate = context.coordinator; return p
    }
    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coord { Coord(self) }
    final class Coord: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        var parent: CameraPicker; init(_ p: CameraPicker) { parent = p }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage { parent.done(img) }
            parent.dismiss()
        }
    }
}

struct PapersView: View {
    @EnvironmentObject var store: Store
    @State var subject = "数学"
    @State var kind = "全部"
    @State var bank = "全部题库"
    var filtered: [Item] {
        var pool: [Item] = []
        if bank == "全部题库" || bank == "离线真题" { pool += store.offlineSearch(q: "", subject: subject) }
        if bank == "全部题库" || bank == "真题题库" { pool += store.localSearch(q: "", subject: subject) }
        if bank == "全部题库" || bank == "模拟题库" { pool += store.mockSearch(q: "", subject: subject) }
        return pool.filter { kind == "全部" || $0.kind == kind }
    }
    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                Picker("", selection: $subject) { ForEach(["数学", "英语", "物理", "化学", "生物"], id: \.self) { Text($0) } }
                    .pickerStyle(.segmented).padding(.horizontal)
                Picker("", selection: $bank) {
                    Text("全部题库").tag("全部题库"); Text("真题").tag("真题题库")
                    Text("模拟").tag("模拟题库"); Text("离线").tag("离线真题")
                }.pickerStyle(.segmented).padding(.horizontal)
                Picker("", selection: $kind) { Text("全部").tag("全部"); Text("真题试卷").tag("真题试卷"); Text("模拟试卷").tag("模拟试卷"); Text("答案解析").tag("答案解析") }
                    .pickerStyle(.segmented).padding(.horizontal)
                Text("\(subject) · \(filtered.count) 份").font(.caption).foregroundColor(.secondary)
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(filtered.prefix(400)) { item in
                            NavigationLink { DetailView(item: item) } label: {
                                HStack(spacing: 4) {
                                    ItemRow(item: item)
                                    Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                }.padding(.horizontal).contentShape(Rectangle())
                            }.buttonStyle(.plain)
                            Divider().padding(.leading, 80)
                        }
                    }
                }.padding(.bottom, 84)
            }.navigationTitle("试卷库").navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct FavoritesView: View {
    @EnvironmentObject var store: Store
    @State var selected: Set<String> = []
    @State var composeTitle = "我的组卷"
    @State var shareURLs: [URL] = []
    var body: some View {
        NavigationStack {
            List {
                Section("收藏（\(store.favorites.count)）") {
                    if store.favorites.isEmpty { Text("暂无收藏").foregroundColor(.secondary) }
                    ForEach(store.favorites) { item in
                        HStack {
                            Image(systemName: selected.contains(item.id) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(selected.contains(item.id) ? .blue : .secondary)
                                .onTapGesture { if selected.contains(item.id) { selected.remove(item.id) } else { selected.insert(item.id) } }
                            NavigationLink { DetailView(item: item) } label: { ItemRow(item: item) }
                        }
                    }.onDelete { idx in idx.forEach { store.toggleFav(store.favorites[$0]) } }
                    HStack { TextField("组卷名称", text: $composeTitle)
                        Button("生成组卷PDF") { compose() }.buttonStyle(.borderedProminent).disabled(selected.isEmpty) }
                }
                Section("下载管理（\(store.downloads.count)）") {
                    if store.downloads.isEmpty { Text("暂无下载").foregroundColor(.secondary) }
                    ForEach(store.downloads, id: \.self) { url in
                        HStack { Image(systemName: downloadIcon(url)).foregroundColor(.red)
                            VStack(alignment: .leading) { Text(cleanText(url.lastPathComponent)).lineLimit(1); Text(sizeText(url)).font(.caption).foregroundColor(.secondary) }
                            Spacer()
                            if isVideoFile(url) {
                                NavigationLink {
                                    NativePlayerView(item: Item(id: url.path, title: url.deletingPathExtension().lastPathComponent,
                                                                source: "下载", subject: "综合", kind: "视频",
                                                                summary: "", url: url.absoluteString,
                                                                year: nil, province: nil, tags: []),
                                                     directURL: url)
                                } label: { Image(systemName: "play.circle.fill").font(.title3) }
                            }
                            Button { shareURLs = [url] } label: { Image(systemName: "square.and.arrow.up") }
                        }
                    }.onDelete { idx in idx.forEach { try? FileManager.default.removeItem(at: store.downloads[$0]) }; store.refreshDownloads() }
                }
            }.padding(.bottom, 84)
            .navigationTitle("收藏").navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: Binding(get: { !shareURLs.isEmpty }, set: { if !$0 { shareURLs = [] } })) { ShareSheet(items: shareURLs) }
        }
    }
    func isVideoFile(_ url: URL) -> Bool {
        ["mp4", "mov", "m4v", "movpkg"].contains(url.pathExtension.lowercased())
    }
    func downloadIcon(_ url: URL) -> String {
        if isVideoFile(url) { return "play.rectangle.fill" }
        if ["jpg", "jpeg", "png", "webp"].contains(url.pathExtension.lowercased()) { return "photo" }
        return "doc.richtext"
    }
    func sizeText(_ url: URL) -> String {
        let s = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
        return ByteCountFormatter.string(fromByteCount: Int64(s), countStyle: .file)
    }
    func compose() {
        let items = store.favorites.filter { selected.contains($0.id) }
        let data = makeComposePDF(items: items, title: composeTitle)
        let dest = store.downloadDir.appendingPathComponent(store.sanitize(composeTitle) + ".pdf")
        try? data.write(to: dest); store.refreshDownloads(); shareURLs = [dest]
        store.toast = "组卷已生成"
    }
}

struct MineView: View {
    @EnvironmentObject var store: Store
    @State var shareURLs: [URL] = []
    var body: some View {
        NavigationStack {
            List {
                Section("外观") {
                    Picker("外观", selection: $store.appearance) { ForEach(AppearanceMode.allCases) { Text($0.rawValue).tag($0) } }
                        .pickerStyle(.segmented)
                        .onChange(of: store.appearance) { _, v in UserDefaults.standard.set(v.rawValue, forKey: "appearance") }
                }
                Section("B站播放") {
                    Picker("播放方式", selection: $store.biliPlayerMode) {
                        Text("自带播放器").tag("自带播放器")
                        Text("内置浏览器").tag("内置浏览器")
                    }.pickerStyle(.segmented)
                    .onChange(of: store.biliPlayerMode) { _, v in UserDefaults.standard.set(v, forKey: "biliPlayerMode") }
                    NavigationLink { BiliLoginView() } label: { Label("登录B站", systemImage: "person.crop.circle") }
                }
                Section("平台") {
                    ForEach(sourceDefs) { d in
                        Toggle(isOn: Binding(get: { store.enabledSources.contains(d.name) },
                                             set: { store.setSource(d.name, $0) })) {
                            HStack(spacing: 8) {
                                Label(d.name, systemImage: d.icon)
                                Text(d.role).font(.caption).foregroundColor(.secondary)
                            }
                        }
                    }
                }
                Section("StudyBot 题库") {
                    Toggle("真题题库（\(store.localPapers.count) 份）", isOn: $store.includeRealBank)
                    Toggle("模拟题库（\(store.mockPapers.count) 份）", isOn: $store.includeMockBank)
                    Toggle("离线真题（\(store.offlinePapers.count) 份）", isOn: $store.includeOffline)
                    Toggle("只看高中/高考", isOn: $store.seniorOnly)
                }
                .onChange(of: store.includeRealBank) { _, _ in store.saveSwitches() }
                .onChange(of: store.includeMockBank) { _, _ in store.saveSwitches() }
                .onChange(of: store.includeOffline) { _, _ in store.saveSwitches() }
                .onChange(of: store.seniorOnly) { _, _ in store.saveSwitches() }
                Section("数据") {
                    Button("导出备份") { exportJSON() }
                    Button("清除搜索历史") { store.history = []; UserDefaults.standard.set([String](), forKey: "history"); store.toast = "已清除" }
                    LabeledContent("离线真题", value: "\(store.offlinePapers.count) 份 · \(ByteCountFormatter.string(fromByteCount: Int64(store.offlineBytes), countStyle: .file))")
                    LabeledContent("版本", value: "2.1.0")
                }
            }.padding(.bottom, 84)
            .navigationTitle("我的").navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: Binding(get: { !shareURLs.isEmpty }, set: { if !$0 { shareURLs = [] } })) { ShareSheet(items: shareURLs) }
        }
    }
    func exportJSON() {
        struct Backup: Codable { var favorites: [Item]; var history: [String] }
        if let d = try? JSONEncoder().encode(Backup(favorites: store.favorites, history: store.history)) {
            let dest = store.downloadDir.appendingPathComponent("智题引擎Bot备份.json")
            try? d.write(to: dest); store.refreshDownloads(); shareURLs = [dest]
        }
    }
}
