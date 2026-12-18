import Foundation

// 付费内容自动过滤：命中即不显示给用户（不绕付费墙，只保留公开免费）
let paidKeywords = ["付费", "vip", "VIP", "会员专享", "会员下载", "积分下载", "充值", "购买后", "付费下载", "开通会员", "付费专栏", "付费阅读", "价格", "￥", "¥"]
func isPaid(_ text: String) -> Bool { paidKeywords.contains { text.localizedCaseInsensitiveContains($0) } }

func stripTags(_ s: String) -> String {
    var t = s.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
    let ents = ["&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&#39;": "'", "&nbsp;": " "]
    for (k, v) in ents { t = t.replacingOccurrences(of: k, with: v) }
    return t.trimmingCharacters(in: .whitespacesAndNewlines)
}

func parseRSS(_ xml: String, source: String, subject: String) -> [Item] {
    var items: [Item] = []
    let pattern = "<item>(.*?)</item>"
    guard let re = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return [] }
    let ns = xml as NSString
    for m in re.matches(in: xml, range: NSRange(location: 0, length: ns.length)) {
        let block = ns.substring(with: m.range(at: 1))
        func field(_ tag: String) -> String {
            guard let r = try? NSRegularExpression(pattern: "<\(tag)>(?:<!\\[CDATA\\[)?(.*?)(?:\\]\\]>)?</\(tag)>", options: [.dotMatchesLineSeparators]),
                  let mm = r.firstMatch(in: block, range: NSRange(location: 0, length: (block as NSString).length)) else { return "" }
            return stripTags((block as NSString).substring(with: mm.range(at: 1)))
        }
        let title = field("title"), link = field("link"), desc = field("description")
        guard !title.isEmpty, link.hasPrefix("http") else { continue }
        if isPaid(title + desc + link) { continue } // 付费自动过滤不显示
        items.append(Item(id: "web-" + link, title: title, source: source,
                          subject: subject == "全部" ? guessSubject(title) : subject,
                          kind: guessKind(title), summary: desc.isEmpty ? "公开来源，点击预览或打开原文" : desc,
                          url: link, year: guessYear(title), province: nil, tags: []))
    }
    return items
}

func guessSubject(_ t: String) -> String {
    for s in ["数学", "英语", "物理", "化学", "生物"] where t.contains(s) { return s }
    if t.contains("导数") || t.contains("圆锥") || t.contains("函数") { return "数学" }
    if t.contains("电场") || t.contains("力学") { return "物理" }
    if t.contains("有机") || t.contains("离子") { return "化学" }
    if t.contains("遗传") || t.contains("细胞") { return "生物" }
    return "综合"
}
func guessKind(_ t: String) -> String {
    if t.contains("答案") || t.contains("解析") { return "答案解析" }
    if t.contains("真题") || t.contains("高考") { return "真题试卷" }
    if t.contains("模拟") { return "模拟试卷" }
    if t.contains(".pdf") || t.lowercased().contains("pdf") { return "文件" }
    return "帖子"
}
func guessYear(_ t: String) -> Int? {
    guard let r = try? NSRegularExpression(pattern: "(20[12][0-9])"),
          let m = r.firstMatch(in: t, range: NSRange(location: 0, length: (t as NSString).length)) else { return nil }
    return Int((t as NSString).substring(with: m.range(at: 1)))
}

func fetchBing(query: String, source: String, subject: String) async -> [Item] {
    var comps = URLComponents(string: "https://www.bing.com/search")!
    comps.queryItems = [URLQueryItem(name: "format", value: "rss"), URLQueryItem(name: "q", value: query), URLQueryItem(name: "count", value: "20")]
    guard let url = comps.url else { return [] }
    var req = URLRequest(url: url, timeoutInterval: 15)
    req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
    guard let (data, _) = try? await URLSession.shared.data(for: req),
          let xml = String(data: data, encoding: .utf8) else { return [] }
    return parseRSS(xml, source: source, subject: subject)
}

extension Store {
    func runSearch() async {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return }
        searching = true; statusText = "正在嗅探公开免费来源，付费内容自动过滤…"
        addHistory(q)
        sourceStatus = [:]
        var all: [Item] = []
        // 本地库一路
        let local = localSearch(q: q, subject: subject)
        all += local
        sourceStatus["StudyBot本地库"] = "\(local.count) 条"
        results = all
        // 全网公开聚合：按来源并行
        let base = subject == "全部" ? q : "\(subject) \(q)"
        let suffix = mode == 0 ? " 高考题" : " 试卷"
        await withTaskGroup(of: (String, [Item]).self) { group in
            for def in sourceDefs where enabledSources.contains(def.name) {
                let subj = subject
                group.addTask {
                    if def.name == "B站" {
                        let items = await fetchBilibili(keyword: base, subject: subj)
                        return (def.name, items)
                    }
                    let query = def.domain.isEmpty ? base + suffix : "site:\(def.domain) \(base)"
                    let items = await fetchBing(query: query, source: def.name, subject: subj)
                    return (def.name, items)
                }
            }
            for await (name, items) in group {
                sourceStatus[name] = items.isEmpty ? "无公开命中" : "\(items.count) 条"
                all += items
                results = dedupe(all)
            }
        }
        results = dedupe(all)
        searching = false
        statusText = results.isEmpty ? "没有公开免费命中，换个关键词试试（付费内容已自动过滤）" : "共 \(results.count) 条公开免费结果，付费内容已自动过滤不显示"
    }

    func dedupe(_ items: [Item]) -> [Item] {
        var seen = Set<String>(); var out: [Item] = []
        for it in items {
            let key = it.url.lowercased()
            if seen.contains(key) { continue }
            seen.insert(key); out.append(it)
        }
        return out.sorted { ($0.isLocal ? 0 : 1) < ($1.isLocal ? 0 : 1) }
    }
}


struct BiliResp: Decodable { struct D: Decodable { var result: [V]? }; struct V: Decodable {
    var title: String?; var pic: String?; var bvid: String?; var author: String?
    var duration: String?; var play: Int?; var description: String?
}; var data: D? }

func fetchBilibili(keyword: String, subject: String) async -> [Item] {
    var comps = URLComponents(string: "https://api.bilibili.com/x/web-interface/search/type")!
    comps.queryItems = [URLQueryItem(name: "search_type", value: "video"),
                        URLQueryItem(name: "keyword", value: keyword),
                        URLQueryItem(name: "page", value: "1"),
                        URLQueryItem(name: "order", value: "totalrank")]
    guard let url = comps.url else { return [] }
    var req = URLRequest(url: url, timeoutInterval: 15)
    req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
    req.setValue("https://www.bilibili.com", forHTTPHeaderField: "Referer")
    if let (data, _) = try? await URLSession.shared.data(for: req),
       let resp = try? JSONDecoder().decode(BiliResp.self, from: data),
       let vids = resp.data?.result, !vids.isEmpty {
        return vids.compactMap { v in
            guard let bvid = v.bvid, let raw = v.title else { return nil }
            let title = stripTags(raw)
            let desc = v.description ?? ""
            if isPaid(title + desc) || title.contains("充电专属") { return nil }
            var pic = v.pic ?? ""
            if pic.hasPrefix("//") { pic = "https:" + pic }
            return Item(id: "bili-" + bvid, title: title, source: "B站",
                        subject: subject == "全部" ? guessSubject(title) : subject,
                        kind: "视频讲解",
                        summary: "\(v.author ?? "") · 时长 \(v.duration ?? "") · 播放 \(v.play ?? 0)\n\(desc)",
                        url: "https://www.bilibili.com/video/\(bvid)",
                        year: guessYear(title), province: nil, tags: ["B站视频"],
                        cover: pic.isEmpty ? nil : pic, bvid: bvid)
        }
    }
    // 公开接口被限流时回落公开索引
    return await fetchBing(query: "site:bilibili.com/video \(keyword)", source: "B站", subject: subject)
}
