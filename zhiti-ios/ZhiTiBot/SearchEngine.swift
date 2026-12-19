import Foundation
import CryptoKit

// 付费内容自动过滤：命中即不显示给用户（不绕付费墙，只保留公开免费）
let paidKeywords = ["付费", "vip", "会员专享", "会员下载", "积分下载", "充值", "购买后", "付费下载", "开通会员", "付费专栏", "付费阅读", "￥", "¥"]
func isPaid(_ text: String) -> Bool { paidKeywords.contains { text.localizedCaseInsensitiveContains($0) } }

func stripTags(_ s: String) -> String {
    var t = s.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
    let ents = ["&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&#39;": "'", "&nbsp;": " ", "\\u003cem\\u003e": "", "\\u003c/em\\u003e": ""]
    for (k, v) in ents { t = t.replacingOccurrences(of: k, with: v) }
    return t.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        .trimmingCharacters(in: .whitespacesAndNewlines)
}

// MARK: - 相关性硬过滤（整改核心：无关结果一律不显示）
// 核心词 = 查询去掉科目/高考等修饰词后的主体；标题或摘要必须命中核心词或其关键子串
func coreTerms(_ q: String) -> [String] {
    var s = q
    for w in ["数学", "英语", "物理", "化学", "生物", "高考", "真题", "模拟", "试卷", "试题", "题目", "讲解", "视频", "知识点"] {
        s = s.replacingOccurrences(of: w, with: " ")
    }
    let parts = s.split(whereSeparator: { " \t,，。、/".contains($0) }).map(String.init).filter { $0.count >= 2 }
    return parts.isEmpty ? [q.trimmingCharacters(in: .whitespaces)] : parts
}

func relevanceScore(title: String, summary: String, query: String) -> Int {
    let t = title.replacingOccurrences(of: " ", with: "")
    let all = (title + summary).replacingOccurrences(of: " ", with: "")
    var score = 0
    for term in coreTerms(query) {
        let c = term.replacingOccurrences(of: " ", with: "")
        if t.contains(c) { score += 10; continue }
        if all.contains(c) { score += 5; continue }
        // 长词允许关键子串命中（如“测电阻”→“电阻”，“极值点偏移”→“极值点”）
        if c.count >= 3 {
            let sub = String(c.dropFirst())
            if t.contains(sub) { score += 6; continue }
            let sub2 = String(c.dropLast())
            if t.contains(sub2) { score += 6; continue }
        }
        // 二字滑窗命中率
        let chars = Array(c)
        if chars.count >= 4 {
            var hit = 0, total = 0
            for i in 0..<(chars.count - 1) {
                total += 1
                if t.contains(String(chars[i...i + 1])) { hit += 1 }
            }
            if total > 0 && Double(hit) / Double(total) >= 0.6 { score += 4 }
        }
    }
    return score
}
func isRelevant(title: String, summary: String, query: String) -> Bool {
    relevanceScore(title: title, summary: summary, query: query) >= 5
}

// 来源标签只认真实 URL 域名，绝不按查询意图错标
func sourceName(forHost host: String) -> String {
    let h = host.lowercased()
    if h.contains("xiaohongshu") { return "小红书" }
    if h.contains("douyin") { return "抖音" }
    if h.contains("kuaishou") || h.contains("gifshow") { return "快手" }
    if h.contains("zhihu") { return "知乎" }
    if h.contains("tieba.baidu") { return "百度贴吧" }
    if h.contains("wenku.baidu") { return "百度文库" }
    if h.contains("weibo") { return "微博" }
    if h.contains("bilibili") { return "B站" }
    if h.contains("toutiao") { return "今日头条" }
    if h.contains("zxxk") { return "学科网" }
    return "公开网页"
}

func guessSubject(_ t: String) -> String {
    for s in ["数学", "英语", "物理", "化学", "生物"] where t.contains(s) { return s }
    if t.contains("导数") || t.contains("圆锥") || t.contains("函数") || t.contains("极值") { return "数学" }
    if t.contains("电场") || t.contains("力学") || t.contains("电阻") || t.contains("电路") { return "物理" }
    if t.contains("有机") || t.contains("离子") { return "化学" }
    if t.contains("遗传") || t.contains("细胞") { return "生物" }
    return "综合"
}
func guessKind(_ t: String) -> String {
    if t.contains("答案") || t.contains("解析") { return "答案解析" }
    if t.contains("真题") || t.contains("高考") { return "真题试卷" }
    if t.contains("模拟") { return "模拟试卷" }
    if t.lowercased().contains("pdf") || t.contains("讲义") || t.contains("课件") { return "文件" }
    return "帖子"
}
func guessYear(_ t: String) -> Int? {
    guard let r = try? NSRegularExpression(pattern: "(20[12][0-9])"),
          let m = r.firstMatch(in: t, range: NSRange(location: 0, length: (t as NSString).length)) else { return nil }
    return Int((t as NSString).substring(with: m.range(at: 1)))
}

let webUA = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
func fetchHTML(_ url: URL, referer: String? = nil) async -> String? {
    var req = URLRequest(url: url, timeoutInterval: 20)
    req.setValue(webUA, forHTTPHeaderField: "User-Agent")
    req.setValue("zh-CN,zh;q=0.9", forHTTPHeaderField: "Accept-Language")
    if let referer { req.setValue(referer, forHTTPHeaderField: "Referer") }
    guard let (data, resp) = try? await URLSession.shared.data(for: req),
          (resp as? HTTPURLResponse)?.statusCode ?? 200 < 400 else { return nil }
    return String(data: data, encoding: .utf8)
}

// 封面校验：头像/图标/logo 不当封面，灰占位不如无封面走彩色图标
func validCover(_ raw: String?) -> String? {
    guard let raw, raw.hasPrefix("http") else { return nil }
    let u = raw.lowercased()
    if u.contains("avatar") || u.contains("/icon") || u.contains("logo") || u.contains("favicon") { return nil }
    return raw
}

// MARK: - 头条搜索聚合（大陆可达、相关性实测好；结果按真实域名标注来源，带封面）
func fetchToutiao(keyword: String, subject: String, query: String) async -> [Item] {
    var comps = URLComponents(string: "https://so.toutiao.com/search")!
    comps.queryItems = [URLQueryItem(name: "keyword", value: keyword)]
    guard let url = comps.url, let html = await fetchHTML(url) else { return [] }
    return parseToutiao(html, subject: subject, query: query)
}

func parseToutiao(_ html: String, subject: String, query: String) -> [Item] {
    guard let re = try? NSRegularExpression(pattern: "<a[^>]+href=\"(/search/jump\\?[^\"]+)\"[^>]*>(.*?)</a>",
                                            options: [.dotMatchesLineSeparators]) else { return [] }
    let ns = html as NSString
    var covers: [String: String] = [:]
    var rows: [(target: String, title: String)] = []
    for m in re.matches(in: html, range: NSRange(location: 0, length: ns.length)) {
        let href = stripTags(ns.substring(with: m.range(at: 1))).replacingOccurrences(of: " ", with: "")
        let inner = ns.substring(with: m.range(at: 2))
        guard let qc = URLComponents(string: "https://so.toutiao.com" + href),
              let target = qc.queryItems?.first(where: { $0.name == "url" })?.value,
              target.hasPrefix("http") else { continue }
        if let imgRe = try? NSRegularExpression(pattern: "<img[^>]+src=\"([^\"]+)\""),
           let im = imgRe.firstMatch(in: inner, range: NSRange(location: 0, length: (inner as NSString).length)) {
            var src = (inner as NSString).substring(with: im.range(at: 1))
            if src.hasPrefix("//") { src = "https:" + src }
            if covers[target] == nil { covers[target] = src }
        }
        let title = cleanDisplayTitle(stripTags(inner))
        if title.count >= 4 { rows.append((target, title)) }
    }
    var seen = Set<String>(); var out: [Item] = []
    for row in rows {
        if seen.contains(row.target) { continue }
        seen.insert(row.target)
        let host = URL(string: row.target)?.host ?? ""
        let src = sourceName(forHost: host)
        guard isRelevant(title: row.title, summary: "", query: query) else { continue }
        if isPaid(row.title) || isJuniorContent(row.title) { continue }
        let bvid = row.target.range(of: "BV[0-9A-Za-z]+", options: .regularExpression)
            .map { String(row.target[$0]) }
        out.append(Item(id: "tt-" + row.target, title: row.title, source: src,
                        subject: subject == "全部" ? guessSubject(row.title) : subject,
                        // 视频只归 B站；小红书/抖音等一律图片/文件帖子
                        kind: src == "B站" ? "视频讲解" : (src == "小红书" || src == "抖音" ? "图片帖子" : guessKind(row.title)),
                        summary: "",
                        url: row.target, year: guessYear(row.title), province: nil, tags: [],
                        cover: validCover(covers[row.target]), bvid: bvid))
    }
    return out
}

// MARK: - B站 WBI 签名搜索（带 buvid 设备标识，封面+标题+UP主+时长）
struct BiliResp: Decodable { struct D: Decodable { var result: [V]? }; struct V: Decodable {
    var title: String?; var pic: String?; var bvid: String?; var author: String?
    var duration: String?; var play: Int?; var description: String?
}; var data: D? }
struct BiliSpi: Decodable { struct D: Decodable { var b_3: String; var b_4: String }; var data: D? }
struct BiliNav: Decodable { struct D: Decodable { struct W: Decodable { var img_url: String; var sub_url: String }
    var wbi_img: W }; var data: D? }

func biliSignedItems(keyword: String, subject: String, query: String) async -> [Item] {
    let headers = ["User-Agent": webUA, "Referer": "https://search.bilibili.com/"]
    func get(_ u: URL, cookie: String? = nil) async -> Data? {
        var req = URLRequest(url: u, timeoutInterval: 15)
        for (k, v) in headers { req.setValue(v, forHTTPHeaderField: k) }
        if let cookie { req.setValue(cookie, forHTTPHeaderField: "Cookie") }
        return try? await URLSession.shared.data(for: req).0
    }
    guard let spiData = await get(URL(string: "https://api.bilibili.com/x/frontend/finger/spi")!),
          let spi = try? JSONDecoder().decode(BiliSpi.self, from: spiData), let sd = spi.data else { return [] }
    let cookie = "buvid3=\(sd.b_3); buvid4=\(sd.b_4)"
    guard let navData = await get(URL(string: "https://api.bilibili.com/x/web-interface/nav")!, cookie: cookie),
          let nav = try? JSONDecoder().decode(BiliNav.self, from: navData), let nd = nav.data else { return [] }
    func key(_ u: String) -> String { String(u.split(separator: "/").last?.split(separator: ".").first ?? "") }
    let raw = key(nd.wbi_img.img_url) + key(nd.wbi_img.sub_url)
    let tab = [46,47,18,2,53,8,23,32,15,35,10,31,58,3,45,35,27,43,5,49,33,9,42,19,29,28,14,39,12,38,41,13,37,48,7,16,24,55,40,61,26,17,0,1,60,51,30,4,22,25,54,21,56,59,6,63,57,62,11,36,20,34,44,52]
    let chars = Array(raw)
    guard chars.count > 63 else { return [] }
    let mixin = String(tab.map { chars[$0] }.prefix(32))
    var params: [(String, String)] = [("keyword", keyword), ("order", "totalrank"), ("page", "1"),
                                      ("search_type", "video"), ("wts", String(Int(Date().timeIntervalSince1970)))]
    let qs = params.map { "\($0.0)=\($0.1.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? $0.1)" }
        .joined(separator: "&")
    let rid = Insecure.MD5.hash(data: Data((qs + mixin).utf8)).map { String(format: "%02x", $0) }.joined()
    params.append(("w_rid", rid))
    var comps = URLComponents(string: "https://api.bilibili.com/x/web-interface/search/type")!
    comps.queryItems = params.map { URLQueryItem(name: $0.0, value: $0.1) }
    guard let url = comps.url, let data = await get(url, cookie: cookie),
          let resp = try? JSONDecoder().decode(BiliResp.self, from: data),
          let vids = resp.data?.result else { return [] }
    return vids.compactMap { v in
        guard let bvid = v.bvid, let rawTitle = v.title else { return nil }
        let title = cleanText(stripTags(rawTitle))
        let desc = cleanText(v.description ?? "")
        guard isRelevant(title: title, summary: desc, query: query) else { return nil }
        if isPaid(title + desc) || title.contains("充电专属") || isJuniorContent(title) { return nil }
        var pic = v.pic ?? ""
        if pic.hasPrefix("//") { pic = "https:" + pic }
        return Item(id: "bili-" + bvid, title: title, source: "B站",
                    subject: subject == "全部" ? guessSubject(title) : subject,
                    kind: "视频讲解",
                    summary: [v.author ?? "", v.duration ?? "",
                              (v.play ?? 0) >= 10000 ? String(format: "%.1f万播放", Double(v.play ?? 0) / 10000.0)
                                                     : ((v.play ?? 0) > 0 ? "\(v.play ?? 0)播放" : "")]
                        .filter { !$0.isEmpty }.joined(separator: " · "),
                    url: "https://www.bilibili.com/video/\(bvid)",
                    year: guessYear(title), province: nil, tags: ["B站视频"],
                    cover: validCover(pic.isEmpty ? nil : pic), bvid: bvid)
    }
}

extension Store {
    // 内容类型开关过滤：图片帖子 / 文件试卷 / B站视频
    func passesTypeSwitches(_ it: Item) -> Bool {
        if seniorOnly && isJuniorContent(it.title) { return false }
        if it.isVideo { return showVideos }
        if it.kind == "图片帖子" || it.isImage { return showImages }
        return showFiles
    }

    func runSearch() async {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty, !searching else { return }
        searching = true; statusText = "正在嗅探…"
        addHistory(q)
        sourceStatus = [:]
        var all: [Item] = []
        // 1) StudyBot 本地题库（真题/模拟/离线按开关）
        let bank = bankSearch(q: q, subject: subject)
            .filter { isRelevant(title: $0.title, summary: $0.summary + " " + $0.tags.joined(separator: " "), query: q) }
        all += bank
        results = dedupe(all, query: q)
        let subjPrefix = subject == "全部" ? "" : subject + " "
        let seniorPrefix = seniorOnly ? "高考 " : ""
        // 2) 主力：小红书 + 抖音站内提取（图片/文件）与 B站视频、公开网页聚合并行
        statusText = "正在嗅探小红书 · 抖音 · B站…"
        let mainSources = ["小红书", "抖音"].filter { enabledSources.contains($0) }
        let wantBili = enabledSources.contains("B站") && showVideos
        let variants = mode == 1
            ? ["\(seniorPrefix)\(subjPrefix)\(q) 试卷", "\(q)"]
            : ["\(seniorPrefix)\(subjPrefix)\(q)", "\(q) 试题", "\(q)"]
        await withTaskGroup(of: [Item].self) { group in
            for name in mainSources {
                let subj = subject
                group.addTask { await WebSiteSearch.search(source: name, keyword: q, subject: subj) }
            }
            if wantBili {
                let subj = subject
                group.addTask { await biliSignedItems(keyword: seniorPrefix + subjPrefix + q, subject: subj, query: q) }
            }
            for v in variants {
                let subj = subject
                group.addTask { await fetchToutiao(keyword: v, subject: subj, query: q) }
            }
            for await items in group { all += items; results = dedupe(all, query: q) }
        }
        // 3) 底牌站点：仅用户打开开关才搜，不拖慢主力
        let fallback = ["快手", "知乎", "百度贴吧", "百度文库", "微博"]
            .filter { enabledSources.contains($0) }
        if !fallback.isEmpty {
            statusText = "正在嗅探" + fallback.joined(separator: " · ") + "…"
            await withTaskGroup(of: [Item].self) { group in
                for name in fallback {
                    let subj = subject
                    group.addTask { await WebSiteSearch.search(source: name, keyword: q, subject: subj) }
                }
                for await items in group { all += items; results = dedupe(all, query: q) }
            }
        }
        results = dedupe(all, query: q)
        // 真实计数：只报已启用平台与题库，不再一排 0 条
        var counts: [String: String] = [:]
        if includeOffline { counts["离线真题"] = "\(results.filter { $0.source == "离线真题库" }.count)" }
        if includeRealBank { counts["真题题库"] = "\(results.filter { $0.source == "StudyBot本地库" }.count)" }
        if includeMockBank { counts["模拟题库"] = "\(results.filter { $0.source == "StudyBot模拟题库" }.count)" }
        for def in sourceDefs where enabledSources.contains(def.name) {
            let n = results.filter {
                $0.source == def.name
                    || (def.name == "公开网页" && ["公开网页", "今日头条", "学科网"].contains($0.source))
            }.count
            counts[def.name] = "\(n)"
        }
        sourceStatus = counts
        searching = false
        statusText = results.isEmpty ? "无相关命中，试试打开更多平台开关" : "共 \(results.count) 条"
    }

    func dedupe(_ items: [Item], query: String) -> [Item] {
        var seen = Set<String>(); var out: [Item] = []
        for it in items {
            // 平台开关 + 内容类型 + 学段三重过滤
            if !it.isLocal {
                let platformOn = enabledSources.contains(it.source)
                    || (["公开网页", "今日头条", "学科网"].contains(it.source) && enabledSources.contains("公开网页"))
                if !platformOn { continue }
            }
            if !passesTypeSwitches(it) { continue }
            let key = it.url.lowercased()
            if seen.contains(key) { continue }
            seen.insert(key); out.append(it)
        }
        // 排序：小红书/抖音主力 → 本地题库 → B站视频 → 公开网页 → 底牌；同层看相关性与封面
        func tier(_ it: Item) -> Int {
            switch it.source {
            case "小红书", "抖音": return 0
            case "离线真题库", "StudyBot本地库", "StudyBot模拟题库": return 1
            case "B站": return 2
            case "公开网页", "今日头条", "学科网": return 3
            default: return 4
            }
        }
        return out.sorted {
            let ta = tier($0), tb = tier($1)
            if ta != tb { return ta < tb }
            let a = relevanceScore(title: $0.title, summary: $0.summary, query: query) + ($0.cover != nil ? 2 : 0)
            let b = relevanceScore(title: $1.title, summary: $1.summary, query: query) + ($1.cover != nil ? 2 : 0)
            if a != b { return a > b }
            return $0.title < $1.title
        }
    }
}
