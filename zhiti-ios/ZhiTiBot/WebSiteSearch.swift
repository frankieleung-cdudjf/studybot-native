import Foundation
import WebKit

// 各站原生搜索页提取：主力小红书/抖音只收图片/文件帖子（视频只归 B站），
// 持久 Cookie 保留登录；每次搜索独立实例，可并行；相关性+域名+学段三重校验。
@MainActor
final class WebSiteSearch: NSObject, WKNavigationDelegate {
    private var webView: WKWebView?
    private var continuation: CheckedContinuation<Void, Never>?

    static func search(source: String, keyword: String, subject: String) async -> [Item] {
        let engine = WebSiteSearch()
        return await engine.run(source: source, keyword: keyword, subject: subject)
    }

    private func searchURL(source: String, keyword: String) -> URL? {
        // 高考语境下给主力站加学段词，减少初中混入（结果仍过学段过滤）
        let scoped = (source == "小红书" || source == "抖音") ? "高考 " + keyword : keyword
        let k = scoped.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? scoped
        let s: String
        switch source {
        case "小红书": s = "https://www.xiaohongshu.com/search_result?keyword=\(k)&type=51"
        case "抖音": s = "https://www.douyin.com/search/\(k)?type=note"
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

    private func isContentURL(source: String, url: String) -> Bool {
        let u = url.lowercased()
        switch source {
        case "小红书": return u.contains("/explore/") || u.contains("/discovery/item/")
        case "抖音": return u.contains("/note/") || u.contains("/video/")
        case "快手": return u.contains("/short-video/") || u.contains("/fw/photo/")
        case "知乎": return u.contains("/question/") || u.contains("/p/") || u.contains("/zvideo/")
        case "百度贴吧": return u.contains("/p/")
        case "百度文库": return u.contains("/view/") || u.contains("/link?url=")
        case "微博": return u.contains("weibo.com/") && (u.contains("/status/") || u.range(of: "weibo\\.com/[0-9]+/[A-Za-z0-9]+", options: .regularExpression) != nil)
        case "B站": return u.contains("/video/bv")
        default: return false
        }
    }

    func run(source: String, keyword: String, subject: String) async -> [Item] {
        guard let url = searchURL(source: source, keyword: keyword) else { return [] }
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        let wv = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 844), configuration: config)
        wv.customUserAgent = webUA
        wv.navigationDelegate = self
        webView = wv
        var req = URLRequest(url: url, timeoutInterval: 18)
        req.setValue(webUA, forHTTPHeaderField: "User-Agent")
        wv.load(req)
        await waitLoad(timeout: 9)
        try? await Task.sleep(nanoseconds: 1_800_000_000)
        _ = try? await wv.evaluateJavaScript("window.scrollTo(0, document.body.scrollHeight*0.55)")
        try? await Task.sleep(nanoseconds: 1_100_000_000)
        _ = try? await wv.evaluateJavaScript("window.scrollTo(0, document.body.scrollHeight*0.9)")
        try? await Task.sleep(nanoseconds: 900_000_000)
        let js = """
        (function(){
          var out=[], seen={};
          function bestImg(scope){
            var imgs=scope.querySelectorAll('img'), best='', bestArea=0;
            imgs.forEach(function(i){
              var s=i.currentSrc||i.getAttribute('data-src')||i.src||'';
              if(!s || s.indexOf('data:')===0) return;
              var low=s.toLowerCase();
              if(low.indexOf('avatar')>=0||low.indexOf('/icon')>=0||low.indexOf('logo')>=0) return;
              var area=(i.naturalWidth||i.width||0)*(i.naturalHeight||i.height||0);
              if(area>=bestArea){bestArea=area;best=s;}
            });
            return best;
          }
          document.querySelectorAll('a[href]').forEach(function(a){
            var href=a.href||''; if(href.indexOf('http')!==0||seen[href]) return;
            var card=a.closest('section,article,li,div')||a;
            var cover=bestImg(a)||bestImg(card);
            var titleEl=card.querySelector('[class*=title],[class*=Title],h3,h2');
            var title=((titleEl&&titleEl.innerText)||a.innerText||a.getAttribute('aria-label')||a.title||'')
              .replace(/\\s+/g,' ').trim();
            if(title.length<4){
              var img=a.querySelector('img');
              if(img&&img.alt) title=img.alt.trim();
            }
            if(title.length<4) return;
            seen[href]=1;
            out.push({url:href,title:title.slice(0,140),cover:cover});
          });
          return JSON.stringify(out.slice(0,140));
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
            let title = cleanDisplayTitle(rawTitle)
            let host = URL(string: u)?.host ?? ""
            guard sourceName(forHost: host) == source, isContentURL(source: source, url: u) else { continue }
            guard isRelevant(title: title, summary: "", query: keyword) else { continue }
            if isPaid(title) || isJuniorContent(title) { continue }
            var cover = r["cover"] ?? ""
            if cover.hasPrefix("//") { cover = "https:" + cover }
            let bvid = u.range(of: "BV[0-9A-Za-z]+", options: .regularExpression).map { String(u[$0]) }
            // 主力与底牌一律图片/文件；只有 B站是视频
            let kind: String
            if source == "B站" { kind = "视频讲解" }
            else if source == "百度文库" { kind = "文件" }
            else if source == "小红书" || source == "抖音" { kind = "图片帖子" }
            else { kind = guessKind(title) == "视频讲解" ? "图片帖子" : guessKind(title) }
            out.append(Item(id: "site-" + u, title: title, source: source,
                            subject: subject == "全部" ? guessSubject(title) : subject,
                            kind: kind, summary: "",
                            url: u, year: guessYear(title), province: nil, tags: [],
                            cover: validCover(cover.isEmpty ? nil : cover), bvid: bvid))
            if out.count >= 24 { break }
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
