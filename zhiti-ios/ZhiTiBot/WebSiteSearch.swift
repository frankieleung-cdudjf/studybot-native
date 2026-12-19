import Foundation
import WebKit

// 各站原生搜索页提取：用站内搜索的真实结果（封面+标题），
// 持久 Cookie（用户登录状态保留），提取后过相关性+域名双校验，绝不冒充来源。
@MainActor
final class WebSiteSearch: NSObject, WKNavigationDelegate {
    static let shared = WebSiteSearch()
    private var webView: WKWebView?
    private var continuation: CheckedContinuation<Void, Never>?

    private func searchURL(source: String, keyword: String) -> URL? {
        let k = keyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? keyword
        let s: String
        switch source {
        case "小红书": s = "https://www.xiaohongshu.com/search_result?keyword=\(k)&type=51"
        case "抖音": s = "https://www.douyin.com/search/\(k)?type=general"
        case "快手": s = "https://www.kuaishou.com/search/video?searchKey=\(k)"
        case "知乎": s = "https://www.zhihu.com/search?type=content&q=\(k)"
        case "百度贴吧": s = "https://tieba.baidu.com/f/search/res?ie=utf-8&qw=\(k)"
        case "百度文库": s = "https://wenku.baidu.com/search?word=\(k)"
        case "微博": s = "https://s.weibo.com/weibo?q=\(k)"
        case "B站": s = "https://search.bilibili.com/all?keyword=\(k)"
        default: return nil
        }
        return URL(string: s)
    }

    // 内容页路径特征：只收帖子/视频/文档详情链接，不收导航页
    private func isContentURL(source: String, url: String) -> Bool {
        let u = url.lowercased()
        switch source {
        case "小红书": return u.contains("/explore/") || u.contains("/discovery/item/")
        case "抖音": return u.contains("/video/") || u.contains("/note/")
        case "快手": return u.contains("/short-video/") || u.contains("/fw/photo/")
        case "知乎": return u.contains("/question/") || u.contains("/p/") || u.contains("/zvideo/")
        case "百度贴吧": return u.contains("/p/")
        case "百度文库": return u.contains("/view/") || u.contains("/link?url=")
        case "微博": return u.contains("weibo.com/") && (u.contains("/status/") || u.range(of: "weibo\\.com/[0-9]+/[A-Za-z0-9]+", options: .regularExpression) != nil)
        case "B站": return u.contains("/video/bv")
        default: return false
        }
    }

    func search(source: String, keyword: String, subject: String) async -> [Item] {
        guard let url = searchURL(source: source, keyword: keyword) else { return [] }
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default() // 登录状态长期保留
        let wv = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 844), configuration: config)
        wv.customUserAgent = webUA
        wv.navigationDelegate = self
        webView = wv
        var req = URLRequest(url: url, timeoutInterval: 20)
        req.setValue(webUA, forHTTPHeaderField: "User-Agent")
        wv.load(req)
        await waitLoad(timeout: 12)
        // 给站内 JS 渲染时间并滚动触发懒加载
        try? await Task.sleep(nanoseconds: 2_500_000_000)
        _ = try? await wv.evaluateJavaScript("window.scrollTo(0, document.body.scrollHeight*0.6)")
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        let js = """
        (function(){
          var out=[], seen={};
          document.querySelectorAll('a[href]').forEach(function(a){
            var href=a.href||''; if(!href.startsWith('http')||seen[href]) return;
            var img=a.querySelector('img');
            var cover=img?(img.currentSrc||img.src||''):'';
            var title=(a.innerText||a.getAttribute('aria-label')||a.title||'').replace(/\\s+/g,' ').trim();
            if(title.length<4 && img && img.alt) title=img.alt.trim();
            if(title.length<4) return;
            seen[href]=1;
            out.push({url:href,title:title.slice(0,120),cover:cover});
          });
          return JSON.stringify(out.slice(0,120));
        })()
        """
        var raw: [[String: String]] = []
        if let s = try? await wv.evaluateJavaScript(js) as? String,
           let data = s.data(using: .utf8),
           let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: String]] {
            raw = arr
        }
        webView = nil
        var out: [Item] = []
        for r in raw {
            guard let u = r["url"], let rawTitle = r["title"] else { continue }
            let title = cleanText(rawTitle)
            let host = URL(string: u)?.host ?? ""
            // 域名与来源必须一致 + 内容页路径 + 相关性，三重校验
            guard sourceName(forHost: host) == source, isContentURL(source: source, url: u) else { continue }
            guard isRelevant(title: title, summary: "", query: keyword) else { continue }
            if isPaid(title) { continue }
            var cover = r["cover"] ?? ""
            if cover.hasPrefix("//") { cover = "https:" + cover }
            let bvid = u.range(of: "BV[0-9A-Za-z]+", options: .regularExpression).map { String(u[$0]) }
            out.append(Item(id: "site-" + u, title: title, source: source,
                            subject: subject == "全部" ? guessSubject(title) : subject,
                            kind: (source == "B站" || source == "抖音" || source == "快手") ? "视频讲解" : guessKind(title),
                            summary: source,
                            url: u, year: guessYear(title), province: nil, tags: [],
                            cover: cover.isEmpty ? nil : cover, bvid: bvid))
            if out.count >= 20 { break }
        }
        return out
    }

    private func waitLoad(timeout: Double) async {
        await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
            continuation = c
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
                self.resumeOnce()
            }
        }
    }
    private func resumeOnce() {
        continuation?.resume()
        continuation = nil
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { resumeOnce() }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { resumeOnce() }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { resumeOnce() }
}
