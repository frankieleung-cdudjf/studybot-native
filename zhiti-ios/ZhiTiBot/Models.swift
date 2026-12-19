import SwiftUI
import Foundation

// 显示文本清洗：去 HTML/实体/控制符/JSON 残片，乱码不外露
func cleanText(_ raw: String) -> String {
    var t = raw
    t = t.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
    let ents = ["&amp;":"&","&lt;":"<","&gt;":">","&quot;":"\"","&#39;":"'","&nbsp;":" ",
                "&middot;":"·","&hellip;":"…","&mdash;":"—","\\u003c":"<","\\u003e":">","\\u0026":"&"]
    for (k,v) in ents { t = t.replacingOccurrences(of: k, with: v) }
    t = t.replacingOccurrences(of: "&#\\d+;", with: " ", options: .regularExpression)
    t = String(t.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) || $0 == "\n" })
    t = t.replacingOccurrences(of: "[\\[\\]{}]", with: " ", options: .regularExpression)
    t = t.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
    return t.trimmingCharacters(in: .whitespacesAndNewlines)
}

struct OfflinePaper: Decodable, Identifiable {
    var id: String
    var filename: String
    var title: String
    var subject: String
    var kind: String
    var year: Int?
    var province: String?
    var bytes: Int
}

struct Item: Identifiable, Codable, Hashable {
    var id: String
    var title: String
    var source: String
    var subject: String
    var kind: String
    var summary: String
    var url: String
    var year: Int?
    var province: String?
    var tags: [String]
    var cover: String? = nil
    var bvid: String? = nil
    var isLocal: Bool { source == "StudyBot本地库" || source == "离线真题库" }
    var isOffline: Bool { source == "离线真题库" }
    var isPDF: Bool { url.lowercased().contains(".pdf") }
    var isImage: Bool {
        let u = url.lowercased()
        return u.contains(".jpg") || u.contains(".jpeg") || u.contains(".png") || u.contains(".webp")
    }
}

struct LocalPaper: Decodable {
    var id: String
    var filename: String
    var kind: String
    var province: String?
    var subject: String
    var url: String?
    var sourceUrl: String?
    var year: Int?
    var note: String?
    var link: String { url ?? sourceUrl ?? "" }
}

let subjects = ["全部", "数学", "英语", "物理", "化学", "生物"]
let subjectColors: [String: Color] = [
    "数学": .blue, "英语": .purple, "物理": .orange, "化学": .green, "生物": .teal
]
let hotPoints: [String: [String]] = [
    "数学": ["导数隐零点", "圆锥曲线弦长", "外接球", "数列求和", "三角函数图像", "概率分布列"],
    "英语": ["阅读理解", "完形填空", "七选五", "语法填空", "读后续写", "应用文写作"],
    "物理": ["电动势", "电磁感应", "带电粒子磁场", "天体运动", "单摆周期", "交流电有效值"],
    "化学": ["盐类水解", "电化学", "工业流程题", "有机推断", "化学平衡移动", "离子共存"],
    "生物": ["遗传推断", "光合作用", "稳态调节", "基因工程", "生态系统", "细胞呼吸"]
]

struct SourceDef: Identifiable, Hashable {
    var id: String { name }
    var name: String
    var domain: String
    var icon: String
}
let sourceDefs: [SourceDef] = [
    .init(name: "公开网页", domain: "", icon: "globe"),
    .init(name: "小红书", domain: "xiaohongshu.com", icon: "book.pages"),
    .init(name: "抖音", domain: "douyin.com", icon: "music.note"),
    .init(name: "快手", domain: "kuaishou.com", icon: "play.rectangle"),
    .init(name: "知乎", domain: "zhihu.com", icon: "text.bubble"),
    .init(name: "百度贴吧", domain: "tieba.baidu.com", icon: "person.2"),
    .init(name: "百度文库", domain: "wenku.baidu.com", icon: "doc.text"),
    .init(name: "微博", domain: "weibo.com", icon: "at"),
    .init(name: "B站", domain: "bilibili.com", icon: "play.tv")
]

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system = "跟随系统", light = "浅色", dark = "深色"
    var id: String { rawValue }
    var scheme: ColorScheme? {
        switch self { case .system: return nil; case .light: return .light; case .dark: return .dark }
    }
}

@MainActor
final class Store: ObservableObject {
    @Published var tab = 0
    @Published var query = ""
    @Published var subject = "全部"
    @Published var mode = 0 // 0知识点 1帖子文件 2拍照
    @Published var results: [Item] = []
    @Published var searching = false
    @Published var statusText = ""
    @Published var sourceStatus: [String: String] = [:]
    @Published var enabledSources: Set<String> = Set(sourceDefs.map { $0.name })
    @Published var favorites: [Item] = []
    @Published var history: [String] = []
    @Published var appearance: AppearanceMode = .system
    @Published var downloads: [URL] = []
    @Published var biliPlayerMode: String = UserDefaults.standard.string(forKey: "biliPlayerMode") ?? "自带播放器"
    @Published var toast = ""
    var localPapers: [LocalPaper] = []
    var offlinePapers: [OfflinePaper] = []
    var offlineBytes: Int { offlinePapers.reduce(0) { $0 + $1.bytes } }

    init() {
        loadLocal()
        if let d = UserDefaults.standard.data(forKey: "favorites"),
           let v = try? JSONDecoder().decode([Item].self, from: d) { favorites = v }
        history = UserDefaults.standard.stringArray(forKey: "history") ?? []
        if let a = UserDefaults.standard.string(forKey: "appearance"),
           let m = AppearanceMode(rawValue: a) { appearance = m }
        refreshDownloads()
        results = localSearch(q: "", subject: "全部").prefix(30).map { $0 }
    }

    func loadLocal() {
        if let url = Bundle.main.url(forResource: "papers-index", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let v = try? JSONDecoder().decode([LocalPaper].self, from: data) { localPapers = v }
        if let url = Bundle.main.url(forResource: "offline-manifest", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let v = try? JSONDecoder().decode([OfflinePaper].self, from: data) { offlinePapers = v }
    }

    func offlineURL(_ item: Item) -> URL? {
        guard item.isOffline else { return nil }
        return Bundle.main.url(forResource: item.id, withExtension: "pdf", subdirectory: "offline-papers")
    }

    func offlineSearch(q: String, subject: String) -> [Item] {
        offlinePapers.compactMap { p -> Item? in
            if subject != "全部" && p.subject != subject { return nil }
            let hay = "\(p.title) \(p.subject) \(p.province ?? "") \(p.year ?? 0)"
            if !q.isEmpty && !hay.localizedCaseInsensitiveContains(q)
                && !coreTerms(q).contains(where: { hay.contains($0) }) { return nil }
            return Item(id: p.id, title: cleanText(p.title), source: "离线真题库",
                        subject: p.subject,
                        kind: p.kind == "answer" ? "答案解析" : "真题试卷",
                        summary: "\(p.year ?? 0) · \(p.province ?? "") · \(ByteCountFormatter.string(fromByteCount: Int64(p.bytes), countStyle: .file))",
                        url: "offline://\(p.id).pdf", year: p.year, province: p.province,
                        tags: ["离线"])
        }
    }

    func localSearch(q: String, subject: String) -> [Item] {
        let tokens = q.split(separator: " ").map(String.init).filter { !$0.isEmpty }
        return localPapers.compactMap { p -> Item? in
            if subject != "全部" && p.subject != subject { return nil }
            let hay = "\(p.filename) \(p.subject) \(p.province ?? "") \(p.year ?? 0) \(p.kind == "answer" ? "答案解析" : "试卷真题")"
            if !tokens.isEmpty && !tokens.allSatisfy({ hay.localizedCaseInsensitiveContains($0) || q.localizedCaseInsensitiveContains($0) && hay.contains($0) }) {
                // 宽松匹配：任一词命中即可，但整词优先排序在调用方处理
                if !tokens.contains(where: { hay.localizedCaseInsensitiveContains($0) }) { return nil }
            }
            return Item(id: "local-" + p.id,
                        title: cleanText(p.filename.replacingOccurrences(of: ".pdf", with: "")),
                        source: "StudyBot本地库", subject: p.subject,
                        kind: p.kind == "answer" ? "答案解析" : "真题试卷",
                        summary: "\(p.year ?? 0) · \(p.province ?? "") · \(p.subject)",
                        url: p.link, year: p.year, province: p.province,
                        tags: [p.subject, p.province ?? "", p.kind == "answer" ? "答案" : "试卷"].filter { !$0.isEmpty })
        }
    }

    func toggleFav(_ item: Item) {
        if let i = favorites.firstIndex(where: { $0.id == item.id }) { favorites.remove(at: i); toast = "已取消收藏" }
        else { favorites.insert(item, at: 0); toast = "已收藏" }
        if let d = try? JSONEncoder().encode(favorites) { UserDefaults.standard.set(d, forKey: "favorites") }
    }
    func isFav(_ item: Item) -> Bool { favorites.contains { $0.id == item.id } }

    func addHistory(_ q: String) {
        let t = q.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        history.removeAll { $0 == t }; history.insert(t, at: 0)
        history = Array(history.prefix(30))
        UserDefaults.standard.set(history, forKey: "history")
    }

    var downloadDir: URL {
        let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Downloads")
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }
    func refreshDownloads() {
        let files = (try? FileManager.default.contentsOfDirectory(at: downloadDir, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        downloads = files.sorted { (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast >
                                   (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast }
    }

    func download(_ item: Item) async {
        if let local = offlineURL(item) {
            let dest = SniffDownloader.shared.uniqueURL(downloadDir, sanitize(item.title) + ".pdf")
            do { try FileManager.default.copyItem(at: local, to: dest)
                 refreshDownloads(); toast = "已下载到收藏页" }
            catch { toast = "下载失败" }
            return
        }
        guard let url = URL(string: item.url) else { toast = "链接无效"; return }
        toast = "正在下载…"
        do {
            let (data, resp) = try await URLSession.shared.data(from: url)
            if let http = resp as? HTTPURLResponse, http.statusCode >= 400 { toast = "下载失败（\(http.statusCode)）"; return }
            let ext = url.pathExtension.isEmpty ? "bin" : url.pathExtension
            let name = sanitize(item.title) + "." + ext
            let dest = downloadDir.appendingPathComponent(name)
            try data.write(to: dest)
            refreshDownloads(); toast = "已下载到收藏页"
        } catch { toast = "下载失败" }
    }

    func sanitize(_ s: String) -> String {
        String(cleanText(s).map { "/\\:*?\"<>|".contains($0) ? "_" : $0 }).prefix(60).description
    }
}
