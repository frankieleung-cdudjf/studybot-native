import SwiftUI
import WebKit
import UniformTypeIdentifiers
import UserNotifications

struct MeshBackground: View {
    var body: some View {
        ZStack {
            Color(nsColor: .windowBackgroundColor)
            RadialGradient(colors: [Color.cyan.opacity(0.24), .clear], center: .topLeading, startRadius: 0, endRadius: 520)
            RadialGradient(colors: [Color.purple.opacity(0.20), .clear], center: .topTrailing, startRadius: 0, endRadius: 460)
            RadialGradient(colors: [Color.blue.opacity(0.14), .clear], center: .bottom, startRadius: 0, endRadius: 560)
        }.ignoresSafeArea()
    }
}

struct AccountAvatar: View {
    @EnvironmentObject var store: MailStore
    let account: MailAccount
    var size: CGFloat = 30
    var body: some View {
        Group {
            if let img = store.customAvatarImage(for: account) {
                Image(nsImage: img).resizable().scaledToFill()
            } else {
                ZStack {
                    LinearGradient(colors: [account.provider.color, account.provider.color.opacity(0.55)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    Text(account.brandLetter).font(.system(size: size * 0.44, weight: .bold)).foregroundStyle(.white)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .id(store.avatarVersion)
    }
}

struct SenderAvatar: View {
    let message: MailMessage
    var size: CGFloat = 38
    private var domain: String { message.fromEmail.split(separator: "@").last.map(String.init)?.lowercased() ?? "" }
    private var brand: (letter: String, colors: [Color], icon: String?)? {
        let name = message.from.lowercased()
        if name.contains("dropbox") { return ("", [.blue, .cyan], "shippingbox.fill") }
        if name.contains("steam") { return ("", [.indigo, .black], "gamecontroller.fill") }
        if name.contains("openai") { return ("", [.teal, .green], "sparkles") }
        let table: [(String, String, [Color], String?)] = [
            ("github", "G", [.black, .gray], nil), ("gitlab", "G", [.orange, .red], nil),
            ("qq.com", "Q", [.blue, .cyan], nil), ("tencent", "腾", [.blue, .indigo], nil),
            ("163.com", "网", [.red, .orange], nil), ("126.com", "网", [.red, .pink], nil),
            ("google", "G", [.red, .orange], nil), ("gmail", "G", [.red, .yellow], "envelope.fill"),
            ("apple", "", [.gray, .black], "apple.logo"), ("icloud", "", [.cyan, .blue], "cloud.fill"),
            ("microsoft", "M", [.blue, .teal], nil), ("outlook", "O", [.blue, .indigo], nil),
            ("amazon", "a", [.orange, .yellow], nil), ("taobao", "淘", [.orange, .red], nil),
            ("alipay", "支", [.blue, .cyan], nil), ("jd.com", "京", [.red, .pink], nil),
            ("bilibili", "B", [.pink, .purple], "play.tv.fill"), ("zhihu", "知", [.blue, .cyan], nil),
            ("weibo", "微", [.red, .orange], nil), ("paypal", "P", [.blue, .indigo], nil),
            ("netflix", "N", [.red, .black], nil), ("spotify", "S", [.green, .teal], "music.note"),
            ("youtube", "", [.red, .pink], "play.fill"), ("x.com", "X", [.black, .gray], nil),
            ("facebook", "f", [.blue, .indigo], nil), ("instagram", "", [.purple, .pink], "camera.fill"),
            ("dropbox", "", [.blue, .cyan], "shippingbox.fill"), ("notion", "N", [.black, .gray], nil),
            ("steam", "", [.indigo, .black], "gamecontroller.fill"), ("baidu", "百", [.blue, .indigo], nil),
            ("icbc", "工", [.red, .orange], nil), ("ccb", "建", [.blue, .indigo], nil),
            ("cmbchina", "招", [.red, .orange], nil)
        ]
        for row in table where domain.contains(row.0) { return (row.1, row.2, row.3) }
        return nil
    }
    private var qqNumber: String? {
        let local = message.fromEmail.split(separator: "@").first.map(String.init) ?? ""
        return (domain == "qq.com" && !local.isEmpty && local.allSatisfy { $0.isNumber }) ? local : nil
    }
    var body: some View {
        ZStack {
            if let qqNumber, let url = URL(string: "https://q1.qlogo.cn/g?b=qq&nk=\(qqNumber)&s=100") {
                AsyncImage(url: url) { phase in
                    if let image = phase.image { image.resizable().scaledToFill() } else { fallback }
                }
            } else { fallback }
            if !message.isRead {
                Circle().fill(.blue).frame(width: 9, height: 9)
                    .overlay(Circle().stroke(Color(nsColor: .windowBackgroundColor), lineWidth: 1.5))
                    .offset(x: size * 0.38, y: -size * 0.38)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
    private var fallback: some View {
        let palette: [[Color]] = [[.blue, .cyan], [.purple, .pink], [.orange, .red], [.green, .teal], [.indigo, .purple], [.pink, .orange]]
        let colors = brand?.colors ?? palette[abs(domain.hashValue) % palette.count]
        return ZStack {
            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            if let icon = brand?.icon {
                Image(systemName: icon).font(.system(size: size * 0.42, weight: .semibold)).foregroundStyle(.white)
            } else {
                Text(brand?.letter ?? String(message.from.prefix(1)).uppercased())
                    .font(.system(size: size * 0.42, weight: .bold)).foregroundStyle(.white)
            }
        }
    }
}

func cleanPreview(_ message: MailMessage) -> String {
    var text = MIME.makePreview(fromRaw: message.preview)
    if text.isEmpty { text = MIME.makePreview(fromRaw: message.bodyText) }
    return text.isEmpty ? "（无预览）" : text
}

func relativeDate(_ date: Date) -> String {
    if date == .distantPast { return "" }
    let cal = Calendar.current
    if cal.isDateInToday(date) { return date.formatted(date: .omitted, time: .shortened) }
    if cal.isDateInYesterday(date) { return "昨天" }
    if cal.isDate(date, equalTo: Date(), toGranularity: .year) { return date.formatted(.dateTime.month().day()) }
    return date.formatted(date: .numeric, time: .omitted)
}

struct MacContentView: View {
    @EnvironmentObject var store: MailStore
    @Binding var selection: Set<String>
    @Binding var composeDraft: Draft?
    @Binding var showAddAccount: Bool
    let searchFocusToken: Int

    @State private var searchText = ""
    @State private var searchResults: [MailMessage]? = nil
    @State private var searching = false
    @FocusState private var searchFocused: Bool
    @AppStorage("lockEnabled") private var lockEnabled = false
    @State private var unlocked = false
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    private var visible: [MailMessage] { searchResults ?? store.visibleMessages() }
    private var selectedMessage: MailMessage? {
        guard selection.count == 1, let id = selection.first else { return nil }
        return store.messages.first { $0.id == id } ?? searchResults?.first { $0.id == id }
    }
    private var title: String {
        if searchResults != nil { return "搜索结果" }
        if let id = store.selectedAccountID, let acc = store.accounts.first(where: { $0.id == id }) {
            let folder = (store.foldersByAccount[id] ?? []).first { $0.name == store.selectedFolder }
            return "\(acc.label) · \(folder?.displayName ?? store.selectedFolder)"
        }
        return "统一收件箱"
    }

    var body: some View {
        Group {
            if lockEnabled && !unlocked {
                lockScreen
            } else if store.accounts.isEmpty && !demoMode {
                welcome
            } else {
                splitView
            }
        }
        .background(MeshBackground())
        .sheet(item: $composeDraft) { draft in
            MacComposeView(draft: draft).environmentObject(store)
        }
        .sheet(isPresented: $showAddAccount) {
            MacAddAccountView().environmentObject(store)
        }
        .alert("出错了", isPresented: Binding(get: { store.errorMessage != nil },
                                              set: { if !$0 { store.errorMessage = nil } })) {
            Button("好") { store.errorMessage = nil }
        } message: { Text(store.errorMessage ?? "") }
        .overlay(alignment: .top) {
            if let banner = store.newMailBanner {
                HStack(spacing: 10) {
                    Image(systemName: "envelope.badge.fill").foregroundStyle(.cyan)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(banner.title).font(.subheadline.bold())
                        Text(banner.body).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(.ultraThinMaterial, in: Capsule())
                .shadow(color: .black.opacity(0.18), radius: 16, y: 6)
                .padding(.top, 10)
            }
        }
        .task {
            await store.requestNotificationPermission()
            if lockEnabled && !unlocked {
                unlocked = await BiometricLock.authenticate(reason: "解锁 MailX，保护你的邮件隐私")
            } else { unlocked = true }
            await store.refreshAll()
        }
        .task {
            // 分钟级轮询兜底（IDLE 不支持的服务器也在一分钟内提醒）
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 60_000_000_000)
                if !Task.isCancelled { await store.refreshAll(light: true) }
            }
        }
        .task(id: store.accounts.map(\.id)) {
            await store.idleLoop()
        }
        .onChange(of: searchFocusToken) { _, _ in searchFocused = true }
    }

    private var demoMode: Bool { ProcessInfo.processInfo.arguments.contains("-MailXDemo") }

    private var lockScreen: some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.shield.fill").font(.system(size: 52)).foregroundStyle(.cyan)
            Text("MailX 已锁定").font(.title2.bold())
            Button("用 Touch ID / 密码解锁") {
                Task { unlocked = await BiometricLock.authenticate(reason: "解锁 MailX，保护你的邮件隐私") }
            }.buttonStyle(.borderedProminent)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var welcome: some View {
        VStack(spacing: 18) {
            Image(systemName: "envelope.fill").font(.system(size: 56)).foregroundStyle(.cyan)
            Text("MailX").font(.largeTitle.bold())
            Text("聚合 QQ、网易、Gmail、苹果邮箱\n凭据只存本机 Keychain，邮件本机加密，不上传")
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
            Button("添加邮箱账号") { showAddAccount = true }
                .buttonStyle(.borderedProminent).controlSize(.large)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var splitView: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            sidebar
                .navigationSplitViewColumnWidth(min: 210, ideal: 250, max: 330)
        } content: {
            messageList
                .navigationSplitViewColumnWidth(min: 320, ideal: 400, max: 560)
        } detail: {
            if let message = selectedMessage {
                MacDetailView(message: message, composeDraft: $composeDraft)
                    .id(message.id)
            } else if selection.count > 1 {
                VStack(spacing: 12) {
                    Image(systemName: "envelope.open.fill").font(.system(size: 44)).foregroundStyle(.secondary)
                    Text("已选 \(selection.count) 封邮件").font(.title3.bold())
                    HStack {
                        Button("全部已读") {
                            let targets = store.messages.filter { selection.contains($0.id) }
                            Task { await store.markAllRead(targets) }
                        }
                        Button("全部删除", role: .destructive) {
                            let targets = store.messages.filter { selection.contains($0.id) }
                            selection.removeAll()
                            Task { await store.deleteAll(targets) }
                        }
                    }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "envelope.fill").font(.system(size: 44)).foregroundStyle(.secondary)
                    Text("选择一封邮件").foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle(title)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if store.isRefreshing { ProgressView().controlSize(.small) }
                Button { Task { await store.refreshAll() } } label: { Image(systemName: "arrow.clockwise") }
                    .help("刷新")
                Button { composeDraft = Draft(accountID: store.selectedAccountID ?? store.accounts.first?.id) } label: {
                    Image(systemName: "square.and.pencil")
                }.help("写邮件 ⌘N")
            }
        }
    }

    private var sidebar: some View {
        List {
            Section("邮箱") {
                Button {
                    store.selectedAccountID = nil; store.selectedFolder = "INBOX"; searchResults = nil; selection.removeAll()
                } label: {
                    HStack {
                        Image(systemName: "tray.2.fill").foregroundStyle(.cyan)
                        Text("统一收件箱")
                        Spacer()
                        if store.totalUnread > 0 { badge(store.totalUnread) }
                    }
                }
                .buttonStyle(.plain)
                .listRowBackground(store.selectedAccountID == nil && searchResults == nil ? Color.accentColor.opacity(0.16) : Color.clear)
            }
            ForEach(store.accounts) { account in
                Section {
                    ForEach(store.foldersByAccount[account.id] ?? [MailFolder(name: "INBOX")]) { folder in
                        Button {
                            store.selectedAccountID = account.id
                            store.selectedFolder = folder.name
                            searchResults = nil; selection.removeAll()
                            Task { await store.refresh(account: account) }
                        } label: {
                            HStack {
                                Image(systemName: folder.icon).foregroundStyle(account.provider.color)
                                Text(folder.displayName)
                                Spacer()
                                if folder.name.uppercased() == "INBOX" && account.unreadCount > 0 { badge(account.unreadCount) }
                            }
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(store.selectedAccountID == account.id && store.selectedFolder == folder.name && searchResults == nil
                                           ? Color.accentColor.opacity(0.16) : Color.clear)
                        .onDrop(of: [.text], isTargeted: nil) { providers in
                            handleDrop(providers, to: folder.name, accountID: account.id)
                        }
                    }
                } header: {
                    HStack(spacing: 7) {
                        AccountAvatar(account: account, size: 22)
                        Text(account.label).lineLimit(1)
                        if !account.lastSyncOK && account.lastSyncAt != nil {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange).font(.caption)
                        }
                    }
                    .contextMenu {
                        Button("刷新此账号") { Task { await store.refresh(account: account) } }
                        Button(account.notifyEnabled ? "关闭此账号通知" : "开启此账号通知") {
                            if let idx = store.accounts.firstIndex(where: { $0.id == account.id }) {
                                store.accounts[idx].notifyEnabled.toggle(); store.persist()
                            }
                        }
                        Divider()
                        Button("移除账号", role: .destructive) { store.removeAccount(account) }
                    }
                }
            }
            Section {
                Button { showAddAccount = true } label: {
                    Label("添加邮箱账号", systemImage: "plus.circle.fill")
                }.buttonStyle(.plain)
                SettingsLink { Label("设置", systemImage: "gearshape.fill") }
            }
            if let last = store.lastRefresh {
                Section {
                    Text("上次同步 \(last.formatted(date: .omitted, time: .shortened))")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .listStyle(.sidebar)
    }

    private func badge(_ count: Int) -> some View {
        Text("\(count)").font(.caption.bold()).foregroundStyle(.white)
            .padding(.horizontal, 7).padding(.vertical, 1)
            .background(.red, in: Capsule())
    }

    private func handleDrop(_ providers: [NSItemProvider], to folder: String, accountID: UUID) -> Bool {
        guard let provider = providers.first else { return false }
        _ = provider.loadObject(ofClass: NSString.self) { object, _ in
            guard let id = object as? String else { return }
            Task { @MainActor in
                if let message = store.messages.first(where: { $0.id == id }), message.accountID == accountID {
                    await store.move(message, to: folder)
                    selection.remove(id)
                }
            }
        }
        return true
    }

    private var messageList: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("搜索主题、发件人、正文", text: $searchText)
                    .textFieldStyle(.plain)
                    .focused($searchFocused)
                    .onSubmit { runSearch() }
                if searching { ProgressView().controlSize(.small) }
                if searchResults != nil {
                    Button("清除") { searchResults = nil; searchText = "" }.buttonStyle(.plain).font(.caption)
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(.ultraThinMaterial)
            Divider()
            List(selection: $selection) {
                ForEach(grouped, id: \.0) { group in
                    Section(group.0) {
                        ForEach(group.1) { message in
                            MacMessageRow(message: message)
                                .tag(message.id)
                                .draggable(message.id)
                                .contextMenu { rowMenu(message) }
                        }
                    }
                }
                if visible.isEmpty {
                    Text(searchResults != nil ? "没有找到相关邮件" : "这里还没有邮件，点右上角刷新试试")
                        .foregroundStyle(.secondary)
                }
            }
            .listStyle(.inset)
        }
    }

    private var grouped: [(String, [MailMessage])] {
        let cal = Calendar.current
        var today: [MailMessage] = [], yesterday: [MailMessage] = [], earlier: [MailMessage] = []
        for m in visible {
            if cal.isDateInToday(m.date) { today.append(m) }
            else if cal.isDateInYesterday(m.date) { yesterday.append(m) }
            else { earlier.append(m) }
        }
        return [("今天", today), ("昨天", yesterday), ("更早", earlier)].filter { !$0.1.isEmpty }
    }

    @ViewBuilder
    private func rowMenu(_ message: MailMessage) -> some View {
        Button(message.isRead ? "标为未读" : "标为已读") { Task { await store.markRead(message, read: !message.isRead) } }
        Button(message.isStarred ? "取消星标" : "星标") { Task { await store.toggleStar(message) } }
        if let account = store.accounts.first(where: { $0.id == message.accountID }),
           let folders = store.foldersByAccount[account.id], !folders.isEmpty {
            Menu("移动到") {
                ForEach(folders) { folder in
                    Button(folder.displayName) { Task { await store.move(message, to: folder.name) } }
                }
            }
        }
        Divider()
        Button("删除", role: .destructive) {
            selection.remove(message.id)
            Task { await store.delete(message) }
        }
    }

    private func runSearch() {
        let keyword = searchText.trimmingCharacters(in: .whitespaces)
        guard !keyword.isEmpty else { searchResults = nil; return }
        searching = true
        Task {
            searchResults = await store.search(keyword: keyword)
            searching = false
            selection.removeAll()
        }
    }
}

struct MacMessageRow: View {
    @EnvironmentObject var store: MailStore
    let message: MailMessage
    private var account: MailAccount? { store.accounts.first { $0.id == message.accountID } }
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            SenderAvatar(message: message)
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(message.from).font(message.isRead ? .body : .body.bold()).lineLimit(1)
                    if message.isStarred { Image(systemName: "star.fill").foregroundStyle(.orange).font(.caption) }
                    Spacer()
                    Text(relativeDate(message.date)).font(.caption).foregroundStyle(.secondary)
                }
                Text(message.subject).font(message.isRead ? .subheadline : .subheadline.bold()).lineLimit(1)
                HStack(spacing: 6) {
                    if let account {
                        Text(account.provider.name).font(.caption2.bold())
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(account.provider.color.opacity(0.15), in: Capsule())
                            .foregroundStyle(account.provider.color)
                    }
                    if message.hasAttachment {
                        Image(systemName: "paperclip").font(.caption2).foregroundStyle(.secondary)
                    }
                    if let code = message.verificationCode {
                        Button { copyToPasteboard(code) } label: {
                            Label(code, systemImage: "doc.on.doc").font(.caption.bold())
                                .padding(.horizontal, 7).padding(.vertical, 2)
                                .background(Color.orange.opacity(0.18), in: Capsule())
                                .foregroundStyle(.orange)
                        }.buttonStyle(.plain).help("复制验证码")
                    }
                    Text(cleanPreview(message)).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
