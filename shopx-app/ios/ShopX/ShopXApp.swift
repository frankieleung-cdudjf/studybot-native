import SwiftUI
import WebKit
import LocalAuthentication

struct Platform: Identifiable, Hashable {
    let id: String; let name: String; let color: Color; let icon: String
    let home: String; let search: String; let orders: String; let appScheme: String; let note: String
}
let platforms: [Platform] = [
    .init(id:"meituan",name:"美团",color:.yellow,icon:"takeoutbag.and.cup.and.straw.fill",home:"https://i.meituan.com/",search:"https://i.meituan.com/s/%@",orders:"https://i.meituan.com/orders",appScheme:"imeituan://",note:"外卖团购"),
    .init(id:"jd",name:"京东",color:.red,icon:"cart.fill",home:"https://m.jd.com/",search:"https://so.m.jd.com/ware/search.action?keyword=%@",orders:"https://wqs.jd.com/order/orderlist_merge.shtml",appScheme:"openApp.jdMobile://",note:"壳内下单支付"),
    .init(id:"taobao",name:"淘宝",color:.orange,icon:"bag.fill",home:"https://www.taobao.com/",search:"https://s.taobao.com/search?q=%@",orders:"https://buyertrade.taobao.com/trade/itemlist/list_bought_items.htm",appScheme:"taobao://",note:"下单转支付宝"),
    .init(id:"dewu",name:"得物",color:.green,icon:"shoe.fill",home:"https://www.dewu.com/",search:"https://www.dewu.com/",orders:"https://www.dewu.com/",appScheme:"dewu://",note:"入口跳转"),
    .init(id:"pdd",name:"拼多多",color:.pink,icon:"tag.fill",home:"https://mobile.yangkeduo.com/",search:"https://mobile.yangkeduo.com/search_result.html?search_key=%@",orders:"https://mobile.yangkeduo.com/orders.html",appScheme:"pinduoduo://",note:"浏览为主"),
    .init(id:"xianyu",name:"闲鱼",color:.orange,icon:"fish.fill",home:"https://www.goofish.com/",search:"https://www.goofish.com/search?q=%@",orders:"https://www.goofish.com/",appScheme:"fleamarket://",note:"付款回App"),
]
func enc(_ s:String)->String{ s.addingPercentEncoding(withAllowedCharacters:.urlQueryAllowed) ?? s }

final class WebStore: NSObject, ObservableObject, WKNavigationDelegate {
    static let shared = WebStore()
    var views: [String:WKWebView] = [:]
    @Published var titles: [String:String] = [:]
    @Published var progress: Double = 0
    func view(for p:Platform)->WKWebView{
        if let v=views[p.id]{return v}
        let cfg=WKWebViewConfiguration()
        cfg.websiteDataStore = .default() // iOS16降档:共享存储,域名天然隔离Cookie
        cfg.allowsInlineMediaPlayback=true
        let js="var s=document.createElement('style');s.innerHTML='[class*=open-app],[class*=download-app],[id*=openApp]{display:none!important}';document.head.appendChild(s);"
        cfg.userContentController.addUserScript(WKUserScript(source:js,injectionTime:.atDocumentEnd,forMainFrameOnly:false))
        let v=WKWebView(frame:.zero,configuration:cfg)
        v.navigationDelegate=self; v.allowsBackForwardNavigationGestures=true
        v.customUserAgent="Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1"
        if let u=URL(string:p.home){v.load(URLRequest(url:u))}
        views[p.id]=v; return v
    }
    func load(_ p:Platform,_ url:String){ if let u=URL(string:url){ view(for:p).load(URLRequest(url:u)) } }
    func webView(_ w:WKWebView,decidePolicyFor action:WKNavigationAction,decisionHandler:@escaping(WKNavigationActionPolicy)->Void){
        guard let u=action.request.url, let scheme=u.scheme?.lowercased() else {decisionHandler(.allow);return}
        if ["http","https","about","data","blob"].contains(scheme){decisionHandler(.allow);return}
        // 支付/官方App外跳放行
        UIApplication.shared.open(u,options:[:],completionHandler:nil)
        decisionHandler(.cancel)
    }
    func webView(_ w:WKWebView,didFinish navigation:WKNavigation!){
        for (k,v) in views where v===w { titles[k]=w.title ?? "" }
        if let t=w.title,!t.isEmpty{ Recent.add(t,w.url?.absoluteString ?? "") }
    }
}
struct WebView: UIViewRepresentable{
    let platform:Platform
    func makeUIView(context:Context)->WKWebView{ WebStore.shared.view(for:platform) }
    func updateUIView(_ v:WKWebView,context:Context){}
}
struct RecentItem:Codable,Identifiable{var id=UUID();var title:String;var url:String;var date=Date()}
enum Recent{
    static func all()->[RecentItem]{ (try? JSONDecoder().decode([RecentItem].self,from:UserDefaults.standard.data(forKey:"recent") ?? Data())) ?? [] }
    static func add(_ t:String,_ u:String){ var a=all().filter{$0.url != u}; a.insert(.init(title:t,url:u),at:0); UserDefaults.standard.set(try? JSONEncoder().encode(Array(a.prefix(20))),forKey:"recent") }
}
struct Fav:Codable,Identifiable{var id=UUID();var title:String;var url:String;var note:String=""}
struct PriceRec:Codable,Identifiable{var id=UUID();var keyword:String;var platform:String;var price:Double;var ship:Double=0;var note:String=""}
struct Memo:Codable,Identifiable{var id=UUID();var platform:String;var title:String;var amount:String;var status:String="待收货"}
final class LocalStore:ObservableObject{
    @Published var favs:[Fav]=[]; @Published var prices:[PriceRec]=[]; @Published var memos:[Memo]=[]
    init(){load()}
    func load(){
        favs=(try? JSONDecoder().decode([Fav].self,from:UserDefaults.standard.data(forKey:"favs") ?? Data())) ?? []
        prices=(try? JSONDecoder().decode([PriceRec].self,from:UserDefaults.standard.data(forKey:"prices") ?? Data())) ?? []
        memos=(try? JSONDecoder().decode([Memo].self,from:UserDefaults.standard.data(forKey:"memos") ?? Data())) ?? []
    }
    func save(){
        UserDefaults.standard.set(try? JSONEncoder().encode(favs),forKey:"favs")
        UserDefaults.standard.set(try? JSONEncoder().encode(prices),forKey:"prices")
        UserDefaults.standard.set(try? JSONEncoder().encode(memos),forKey:"memos")
    }
}

@main struct ShopXApp:App{
    @AppStorage("appearance") var appearance=0
    var body:some Scene{ WindowGroup{ ContentView().preferredColorScheme(appearance==1 ? .light : appearance==2 ? .dark : nil) } }
}

struct ContentView:View{
    @State var tab=0; @State var current=platforms[1]
    @StateObject var store=LocalStore()
    @AppStorage("faceLock") var faceLock=false
    @State var unlocked=true
    var body:some View{
        ZStack{
            LinearGradient(colors:[Color.blue.opacity(0.18),Color.purple.opacity(0.15),Color.orange.opacity(0.12)],startPoint:.topLeading,endPoint:.bottomTrailing).ignoresSafeArea()
            VStack(spacing:0){
                Group{
                    if tab==0{HomeView(tab:$tab,current:$current,store:store)}
                    else if tab==1{PlatformView(current:$current,store:store)}
                    else if tab==2{CompareView(tab:$tab,current:$current,store:store)}
                    else if tab==3{OrdersView(tab:$tab,current:$current,store:store)}
                    else{MineView(store:store,tab:$tab,current:$current)}
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
                capsuleTab
            }
            if !unlocked{
                VStack(spacing:16){Image(systemName:"lock.fill").font(.largeTitle);Text("购境 ShopX 已锁定");Button("解锁"){auth()}.buttonStyle(.borderedProminent)}
                .frame(maxWidth:.infinity,maxHeight:.infinity).background(.ultraThinMaterial)
            }
        }.onAppear{ if faceLock{unlocked=false;auth()} }
    }
    func auth(){
        let ctx=LAContext(); var err:NSError?
        if ctx.canEvaluatePolicy(.deviceOwnerAuthentication,error:&err){
            ctx.evaluatePolicy(.deviceOwnerAuthentication,localizedReason:"解锁购境 ShopX"){ok,_ in DispatchQueue.main.async{unlocked=ok}}
        } else { unlocked=true }
    }
    var capsuleTab:some View{
        HStack{
            ForEach(Array([("首页","house.fill"),("平台","square.grid.2x2.fill"),("比价","magnifyingglass"),("订单","shippingbox.fill"),("我的","person.fill")].enumerated()),id:\.offset){i,item in
                Button{withAnimation(.spring(response:0.35,dampingFraction:0.8)){tab=i}}label:{
                    VStack(spacing:2){Image(systemName:item.1);Text(item.0).font(.caption2)}
                    .foregroundColor(tab==i ? .white : .primary)
                    .padding(.vertical,7).frame(maxWidth:.infinity)
                    .background(tab==i ? Color.blue : Color.clear).clipShape(Capsule())
                }
            }
        }.padding(6).background(.ultraThinMaterial).clipShape(Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.35)))
        .shadow(radius:10).padding(.horizontal,14).padding(.bottom,6)
    }
}

struct HomeView:View{
    @Binding var tab:Int; @Binding var current:Platform; @ObservedObject var store:LocalStore
    @State var keyword=""
    var body:some View{
        ScrollView{
            VStack(alignment:.leading,spacing:16){
                HStack{Text("购境 ShopX").font(.largeTitle.bold());Spacer();Image(systemName:"truck.box.fill").font(.title).foregroundColor(.blue)}
                HStack{
                    TextField("搜商品，六家一起比",text:$keyword).textFieldStyle(.roundedBorder)
                    Button("比价"){tab=2}.buttonStyle(.borderedProminent)
                }
                Text("六平台").font(.headline)
                LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible()),GridItem(.flexible())],spacing:12){
                    ForEach(platforms){p in
                        Button{current=p;tab=1}label:{
                            VStack(spacing:8){Image(systemName:p.icon).font(.title).foregroundColor(p.color);Text(p.name).bold();Text(p.note).font(.caption2).foregroundColor(.secondary)}
                            .frame(maxWidth:.infinity).padding(.vertical,16).background(.ultraThinMaterial).cornerRadius(18)
                        }.buttonStyle(.plain)
                    }
                }
                Text("外卖").font(.headline)
                HStack(spacing:12){
                    waimai("美团外卖","takeoutbag.and.cup.and.straw.fill",.yellow,platforms[0],"https://i.meituan.com/")
                    waimai("淘宝闪购","bolt.fill",.orange,platforms[2],"https://www.taobao.com/")
                    waimai("京东秒送","timer",.red,platforms[1],"https://m.jd.com/")
                }
                Text("快捷").font(.headline)
                HStack(spacing:12){
                    shortcut("订单","shippingbox.fill"){tab=3}
                    shortcut("收藏","star.fill"){tab=4}
                    shortcut("比价","chart.bar.fill"){tab=2}
                    shortcut("物流","truck.box.fill"){tab=3}
                }
                if !Recent.all().isEmpty{
                    HStack{Text("最近浏览").font(.headline);Spacer();Button("清空"){UserDefaults.standard.removeObject(forKey:"recent")}.font(.caption)}
                    ForEach(Recent.all().prefix(5)){r in Text(r.title).font(.subheadline).lineLimit(1)}
                }
                Text("京东淘宝美团壳内下单支付；拼多多闲鱼付款跳官方App；得物仅入口。").font(.caption).foregroundColor(.secondary)
            }.padding()
        }
    }
    func waimai(_ t:String,_ icon:String,_ c:Color,_ p:Platform,_ url:String)->some View{
        Button{current=p;WebStore.shared.load(p,url);tab=1}label:{
            VStack(spacing:6){Image(systemName:icon).foregroundColor(c);Text(t).font(.caption).bold()}
            .frame(maxWidth:.infinity).padding(.vertical,14).background(.ultraThinMaterial).cornerRadius(16)
        }.buttonStyle(.plain)
    }
    func shortcut(_ t:String,_ icon:String,_ act:@escaping()->Void)->some View{
        Button(action:act){VStack(spacing:6){Image(systemName:icon);Text(t).font(.caption)}.frame(maxWidth:.infinity).padding(.vertical,12).background(.ultraThinMaterial).cornerRadius(16)}.buttonStyle(.plain)
    }
}

struct PlatformView:View{
    @Binding var current:Platform; @ObservedObject var store:LocalStore
    @State var desktop=false
    var body:some View{
        VStack(spacing:0){
            ScrollView(.horizontal,showsIndicators:false){
                HStack(spacing:8){
                    ForEach(platforms){p in
                        Button{withAnimation(.spring()){current=p}}label:{
                            HStack(spacing:4){Image(systemName:p.icon);Text(p.name)}
                            .padding(.horizontal,14).padding(.vertical,8)
                            .background(current.id==p.id ? p.color : Color.gray.opacity(0.15))
                            .foregroundColor(current.id==p.id ? .white : .primary).clipShape(Capsule())
                        }
                    }
                }.padding(.horizontal,12).padding(.vertical,8)
            }
            if current.id=="dewu"{
                VStack(spacing:14){
                    Image(systemName:"shoe.fill").font(.system(size:54)).foregroundColor(.green)
                    Text("得物无网页商城").font(.headline)
                    Text("壳内保留入口，购买在得物 App 内完成。").foregroundColor(.secondary)
                    Button("打开得物 App"){openApp(current)}.buttonStyle(.borderedProminent)
                    Button("打开得物官网"){WebStore.shared.load(current,current.home)}.buttonStyle(.bordered)
                }.padding().background(.ultraThinMaterial).cornerRadius(20).padding()
            }
            WebView(platform:current).id(current.id)
            HStack(spacing:18){
                Button{WebStore.shared.view(for:current).goBack()}label:{Image(systemName:"chevron.left")}
                Button{WebStore.shared.view(for:current).goForward()}label:{Image(systemName:"chevron.right")}
                Button{WebStore.shared.view(for:current).reload()}label:{Image(systemName:"arrow.clockwise")}
                Button{WebStore.shared.load(current,current.home)}label:{Image(systemName:"house")}
                Button{
                    let v=WebStore.shared.view(for:current); desktop.toggle()
                    v.customUserAgent = desktop ? "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 Safari/605.1.15" : "Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 Mobile/15E148 Safari/604.1"
                    v.reload()
                }label:{Image(systemName:desktop ? "iphone" : "desktopcomputer")}
                Button{
                    let v=WebStore.shared.view(for:current)
                    store.favs.insert(Fav(title:v.title ?? current.name,url:v.url?.absoluteString ?? current.home),at:0);store.save()
                }label:{Image(systemName:"star")}
                Button{openApp(current)}label:{Image(systemName:"arrow.up.forward.app")}
            }.padding(.horizontal,16).padding(.vertical,9).background(.ultraThinMaterial).clipShape(Capsule()).padding(.bottom,4)
        }
    }
    func openApp(_ p:Platform){ if let u=URL(string:p.appScheme){UIApplication.shared.open(u,options:[:],completionHandler:nil)} }
}

struct CompareView:View{
    @Binding var tab:Int; @Binding var current:Platform; @ObservedObject var store:LocalStore
    @State var keyword=""; @State var selected:Set<String>=Set(platforms.map{$0.id})
    @State var priceText=""; @State var pricePlatform="京东"
    var body:some View{
        ScrollView{
            VStack(alignment:.leading,spacing:14){
                Text("比价").font(.largeTitle.bold())
                HStack{TextField("商品关键词",text:$keyword).textFieldStyle(.roundedBorder)}
                LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible()),GridItem(.flexible())],spacing:8){
                    ForEach(platforms){p in
                        Button{
                            if selected.contains(p.id){selected.remove(p.id)}else{selected.insert(p.id)}
                            current=p
                            if !keyword.isEmpty{WebStore.shared.load(p,String(format:p.search,enc(keyword)));tab=1}
                        }label:{
                            Text(p.name).padding(.vertical,9).frame(maxWidth:.infinity)
                            .background(selected.contains(p.id) ? p.color : Color.gray.opacity(0.15))
                            .foregroundColor(selected.contains(p.id) ? .white : .primary).clipShape(Capsule())
                        }
                    }
                }
                Text("点平台即分发搜索看结果，手动记价对比。").font(.caption).foregroundColor(.secondary)
                Divider()
                Text("记一笔").font(.headline)
                Picker("平台",selection:$pricePlatform){ForEach(platforms){p in Text(p.name).tag(p.name)}}
                HStack{TextField("价格",text:$priceText).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
                    Button("保存"){if let v=Double(priceText){store.prices.insert(PriceRec(keyword:keyword.isEmpty ? "未命名":keyword,platform:pricePlatform,price:v),at:0);store.save();priceText=""}}.buttonStyle(.borderedProminent)}
                ForEach(store.prices){r in
                    HStack{Text(r.keyword);Spacer();Text(r.platform);Text(String(format:"¥%.2f",r.price)).bold()
                        .foregroundColor(r.price==(store.prices.filter{$0.keyword==r.keyword}.map{$0.price}.min() ?? r.price) ? .green : .primary)}
                    .padding(10).background(.ultraThinMaterial).cornerRadius(12)
                    .onLongPressGesture{store.prices.removeAll{$0.id==r.id};store.save()}
                }
            }.padding()
        }
    }
}

struct OrdersView:View{
    @Binding var tab:Int; @Binding var current:Platform; @ObservedObject var store:LocalStore
    @State var title=""; @State var amount=""; @State var plat="京东"
    var body:some View{
        ScrollView{
            VStack(alignment:.leading,spacing:14){
                Text("订单").font(.largeTitle.bold())
                ForEach(platforms){p in
                    Button{current=p;WebStore.shared.load(p,p.orders);tab=1}label:{
                        HStack{Image(systemName:p.icon).foregroundColor(p.color);Text(p.name+"订单");Spacer();Image(systemName:"chevron.right").foregroundColor(.secondary)}
                        .padding().background(.ultraThinMaterial).cornerRadius(16)
                    }.buttonStyle(.plain)
                }
                Text("壳拿不到实时订单状态，无发货推送；下面是本地备忘。").font(.caption).foregroundColor(.secondary)
                Divider(); Text("订单备忘").font(.headline)
                Picker("平台",selection:$plat){ForEach(platforms){p in Text(p.name).tag(p.name)}}
                TextField("商品",text:$title).textFieldStyle(.roundedBorder)
                HStack{TextField("金额",text:$amount).textFieldStyle(.roundedBorder)
                    Button("添加"){if !title.isEmpty{store.memos.insert(Memo(platform:plat,title:title,amount:amount),at:0);store.save();title="";amount=""}}.buttonStyle(.borderedProminent)}
                ForEach(store.memos){m in
                    HStack{Text(m.platform);Text(m.title);Spacer();Text(m.amount);Text(m.status).foregroundColor(.orange)}
                    .padding(10).background(.ultraThinMaterial).cornerRadius(12)
                    .onLongPressGesture{store.memos.removeAll{$0.id==m.id};store.save()}
                }
            }.padding()
        }
    }
}

struct MineView:View{
    @ObservedObject var store:LocalStore; @Binding var tab:Int; @Binding var current:Platform
    @AppStorage("appearance") var appearance=0
    @AppStorage("faceLock") var faceLock=false
    @State var favTitle=""; @State var favURL=""
    var body:some View{
        ScrollView{
            VStack(alignment:.leading,spacing:14){
                Text("我的").font(.largeTitle.bold())
                Text("收藏夹").font(.headline)
                TextField("标题",text:$favTitle).textFieldStyle(.roundedBorder)
                HStack{TextField("链接",text:$favURL).textFieldStyle(.roundedBorder)
                    Button("粘贴"){favURL=UIPasteboard.general.string ?? ""}
                    Button("添加"){if !favURL.isEmpty{store.favs.insert(Fav(title:favTitle.isEmpty ? favURL:favTitle,url:favURL),at:0);store.save();favTitle="";favURL=""}}.buttonStyle(.borderedProminent)}
                ForEach(store.favs){f in
                    Button{
                        if let p=platforms.first(where:{f.url.contains($0.id) || f.url.contains("jd.com") && $0.id=="jd"}){current=p;WebStore.shared.load(p,f.url);tab=1}
                    }label:{HStack{Image(systemName:"star.fill").foregroundColor(.yellow);Text(f.title).lineLimit(1);Spacer()}.padding(10).background(.ultraThinMaterial).cornerRadius(12)}
                    .buttonStyle(.plain)
                    .onLongPressGesture{store.favs.removeAll{$0.id==f.id};store.save()}
                }
                Divider(); Text("设置").font(.headline)
                Picker("外观",selection:$appearance){Text("跟随").tag(0);Text("浅色").tag(1);Text("深色").tag(2)}.pickerStyle(.segmented)
                Toggle("Face ID 锁",isOn:$faceLock)
                Button("清除全部本地数据",role:.destructive){
                    store.favs=[];store.prices=[];store.memos=[];store.save()
                    WKWebsiteDataStore.default().removeData(ofTypes:WKWebsiteDataStore.allWebsiteDataTypes(),modifiedSince:.distantPast){}
                }
                Divider(); Text("隐私清单").font(.headline)
                Text("无服务器、无统计、无广告。账号密码只在各平台官方网页输入，壳不读取不存储。登录态只存本机，iOS 16 共享网页存储靠域名隔离 Cookie，逐家清除粒度粗。收藏记价备忘只存本机。平台网页自身按其隐私政策收集数据。").font(.subheadline).foregroundColor(.secondary)
                Text("购境 ShopX 1.0.0").font(.caption).foregroundColor(.secondary)
            }.padding()
        }
    }
}
