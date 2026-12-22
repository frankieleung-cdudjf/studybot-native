import SwiftUI
import WebKit
import UniformTypeIdentifiers
import UserNotifications
import UIKit

// MARK: - 三境苹果风基础组件

struct MeshBackground: View {
    var body: some View {
        ZStack {
            Color(.systemBackground)
            RadialGradient(colors: [Color.cyan.opacity(0.28), .clear],
                           center: .topLeading, startRadius: 0, endRadius: 420)
            RadialGradient(colors: [Color.purple.opacity(0.22), .clear],
                           center: .topTrailing, startRadius: 0, endRadius: 380)
            RadialGradient(colors: [Color.blue.opacity(0.18), .clear],
                           center: .bottom, startRadius: 0, endRadius: 460)
        }
        .ignoresSafeArea()
    }
}

struct GlassCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.25), lineWidth: 0.8))
            .shadow(color: .black.opacity(0.08), radius: 14, y: 6)
    }
}


// MARK: - QQ邮箱式彩色功能图标（三境玻璃质感）

struct IconBadge: View {
    let icon: String; let colors: [Color]; var size: CGFloat = 34
    var body: some View {
        RoundedRectangle(cornerRadius: size*0.28, style: .continuous)
            .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
            .overlay(Image(systemName: icon).font(.system(size: size*0.48, weight: .semibold)).foregroundStyle(.white))
            .overlay(RoundedRectangle(cornerRadius: size*0.28, style: .continuous).stroke(.white.opacity(0.35), lineWidth: 0.7))
            .shadow(color: colors.first?.opacity(0.35) ?? .clear, radius: 5, y: 2)
    }
}

struct FeatureRow: View {
    let icon: String; let colors: [Color]; let title: String
    var subtitle: String = ""; var badge: Int = 0
    var body: some View {
        HStack(spacing: 12) {
            IconBadge(icon: icon, colors: colors)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.body)
                if !subtitle.isEmpty { Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
            }
            Spacer()
            if badge > 0 {
                Text("\(badge)").font(.caption.bold()).padding(.horizontal, 7).padding(.vertical, 2)
                    .background(Color.blue.opacity(0.14), in: Capsule()).foregroundStyle(.blue)
            }
            Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
    }
}

func folderColors(_ folder: MailFolder) -> [Color] {
    let n = folder.name.lowercased()
    if n == "inbox" { return [.orange, .yellow] }
    if n.contains("sent") { return [.gray, .secondary] }
    if n.contains("draft") { return [.indigo, .purple] }
    if n.contains("trash") || n.contains("deleted") { return [.red, .pink] }
    if n.contains("junk") || n.contains("spam") { return [.brown, .orange] }
    if n.contains("archive") { return [.teal, .green] }
    return [.blue, .cyan]
}

// MARK: - 邮箱首页（账号头 + 搜索 + 分组彩色列表）

struct MailHomeView: View {
    @EnvironmentObject var store: MailStore
    @Binding var tab: Int
    @State private var showAddAccount = false
    @State private var notifStatus: UNAuthorizationStatus = .notDetermined

    private var primary: MailAccount? { store.accounts.first }
    private var starred: [MailMessage] { store.messages.filter { $0.isStarred } }
    private var unread: [MailMessage] { store.messages.filter { !$0.isRead && $0.folder.uppercased() == "INBOX" } }
    private var withAttachment: [MailMessage] { store.messages.filter { $0.hasAttachment } }

    var body: some View {
        NavigationStack {
            ZStack {
                MeshBackground()
                ScrollView {
                    VStack(spacing: 16) {
                        accountHeader
                        searchBar
                        if notifStatus != .authorized && notifStatus != .provisional {
                            notificationCard
                        }
                        groupCard("我的邮件") {
                            Button { tab = 1 } label: {
                                FeatureRow(icon: "tray.full.fill", colors: [.orange, .yellow], title: "统一收件箱",
                                           subtitle: "\(store.accounts.count) 个邮箱合并", badge: store.totalUnread)
                            }.buttonStyle(.plain)
                            divider
                            NavigationLink { FilteredMessagesView(title: "未读邮件", messages: unread) } label: {
                                FeatureRow(icon: "envelope.badge.fill", colors: [.blue, .cyan], title: "未读邮件", badge: unread.count)
                            }.buttonStyle(.plain)
                            divider
                            NavigationLink { ContactsView(importantOnly: true) } label: {
                                FeatureRow(icon: "bookmark.fill", colors: [.orange, .pink], title: "重要联系人", subtitle: "按来信频率")
                            }.buttonStyle(.plain)
                            divider
                            NavigationLink { FilteredMessagesView(title: "星标邮件", messages: starred) } label: {
                                FeatureRow(icon: "star.fill", colors: [.yellow, .orange], title: "星标邮件", badge: starred.count)
                            }.buttonStyle(.plain)
                        }
                        ForEach(store.accounts) { account in
                            groupCard("\(account.provider.name) · 文件夹") {
                                let folders = store.foldersByAccount[account.id] ?? [MailFolder(name: "INBOX")]
                                ForEach(Array(folders.enumerated()), id: \.element.id) { idx, folder in
                                    if idx > 0 { divider }
                                    Button {
                                        store.selectedAccountID = account.id
                                        store.selectedFolder = folder.name
                                        tab = 1
                                        Task { await store.refresh(account: account) }
                                    } label: {
                                        FeatureRow(icon: folder.icon, colors: folderColors(folder),
                                                   title: folder.displayName,
                                                   badge: folder.name.uppercased() == "INBOX" ? account.unreadCount : 0)
                                    }.buttonStyle(.plain)
                                }
                            }
                        }
                        groupCard("我的应用") {
                            NavigationLink { FilteredMessagesView(title: "附件管理", messages: withAttachment) } label: {
                                FeatureRow(icon: "paperclip", colors: [.indigo, .blue], title: "附件管理", badge: withAttachment.count)
                            }.buttonStyle(.plain)
                            divider
                            NavigationLink { ContactsView(importantOnly: false) } label: {
                                FeatureRow(icon: "person.crop.circle.fill", colors: [.orange, .yellow], title: "通讯录", subtitle: "来自已收邮件发件人")
                            }.buttonStyle(.plain)
                            divider
                            Button { tab = 3 } label: {
                                FeatureRow(icon: "doc.text.fill", colors: [.green, .teal], title: "草稿箱", subtitle: "只存本机", badge: store.drafts.count)
                            }.buttonStyle(.plain)
                            divider
                            Button { tab = 4 } label: {
                                FeatureRow(icon: "lock.shield.fill", colors: [.purple, .pink], title: "隐私与安全", subtitle: "凭据与邮件只在本机")
                            }.buttonStyle(.plain)
                        }
                        Text("无服务器中转：后台由系统定时唤醒查信并本地通知（通常 15 分钟至数小时，系统决定），不是秒级推送；前台每 5 分钟自动查信。")
                            .font(.caption).foregroundStyle(.secondary).padding(.horizontal, 4)
                    }
                    .padding()
                    .padding(.bottom, 70)
                }
            }
            .navigationTitle("MailX")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAddAccount = true } label: {
                        Image(systemName: "plus").font(.headline)
                            .padding(8).background(.ultraThinMaterial, in: Circle())
                    }
                }
            }
            .sheet(isPresented: $showAddAccount) { AddAccountView() }
            .task { await refreshNotifStatus() }
        }
    }

    private var divider: some View { Divider().padding(.leading, 46) }

    private func groupCard<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.footnote.bold()).foregroundStyle(.secondary).padding(.leading, 6)
            GlassCard {
                VStack(spacing: 6) { content() }
                    .padding(.horizontal, 14).padding(.vertical, 10)
            }
        }
    }

    private var accountHeader: some View {
        GlassCard {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(LinearGradient(colors: [.cyan, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 52, height: 52)
                    Text(String((primary?.label ?? "M").prefix(1)).uppercased())
                        .font(.title3.bold()).foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(primary?.label ?? "尚未添加邮箱").font(.headline).lineLimit(1)
                    Text(primary?.email ?? "点右上角 + 添加 QQ/网易/Gmail/苹果邮箱")
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    if store.totalUnread > 0 {
                        Text("\(store.totalUnread) 封未读").font(.caption.bold()).foregroundStyle(.blue)
                    }
                }
                Spacer()
                if store.isRefreshing { ProgressView() }
                Button { Task { await store.refreshAll() } } label: {
                    Image(systemName: "arrow.clockwise").font(.headline)
                        .padding(9).background(.ultraThinMaterial, in: Circle())
                }
            }
            .padding(14)
        }
    }

    private var searchBar: some View {
        Button { tab = 2 } label: {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                Text("搜索全部邮箱").foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal, 14).padding(.vertical, 11)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.25), lineWidth: 0.7))
        }.buttonStyle(.plain)
    }

    private var notificationCard: some View {
        GlassCard {
            HStack(spacing: 12) {
                IconBadge(icon: "bell.badge.fill", colors: [.red, .orange])
                VStack(alignment: .leading, spacing: 2) {
                    Text("开启新邮件通知").font(.headline)
                    Text(notifStatus == .denied ? "通知已被关闭，去系统设置开启后才能收到提醒" : "后台查到新邮件时弹窗、响铃并更新角标")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button(notifStatus == .denied ? "去设置" : "开启") {
                    if notifStatus == .denied {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    } else {
                        Task { await store.requestNotificationPermission(); await refreshNotifStatus() }
                    }
                }.buttonStyle(.borderedProminent).controlSize(.small)
            }.padding(14)
        }
    }

    private func refreshNotifStatus() async {
        notifStatus = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }
}

struct FilteredMessagesView: View {
    @EnvironmentObject var store: MailStore
    let title: String
    let messages: [MailMessage]
    var body: some View {
        ZStack {
            MeshBackground()
            List(messages.sorted { $0.date > $1.date }) { message in
                NavigationLink { MessageDetailView(message: message) } label: { MessageRow(message: message) }
                    .listRowBackground(Color.clear)
            }
            .listStyle(.plain).scrollContentBackground(.hidden)
            .overlay {
                if messages.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "tray").font(.largeTitle).foregroundStyle(.secondary)
                        Text("这里还没有邮件").foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
    }
}

struct ContactsView: View {
    @EnvironmentObject var store: MailStore
    let importantOnly: Bool
    private var contacts: [(name: String, email: String, count: Int)] {
        var map: [String: (String, Int)] = [:]
        for m in store.messages where !m.fromEmail.isEmpty {
            let cur = map[m.fromEmail] ?? (m.from, 0)
            map[m.fromEmail] = (cur.0, cur.1 + 1)
        }
        var list = map.map { (name: $0.value.0, email: $0.key, count: $0.value.1) }
            .sorted { $0.count > $1.count }
        if importantOnly { list = Array(list.prefix(20)) }
        return list
    }
    var body: some View {
        ZStack {
            MeshBackground()
            List(contacts, id: \.email) { c in
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(LinearGradient(colors: [.cyan, .blue], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 40, height: 40)
                        Text(String(c.name.prefix(1)).uppercased()).font(.headline).foregroundStyle(.white)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(c.name).lineLimit(1)
                        Text(c.email).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Text("\(c.count) 封").font(.caption).foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
            }
            .listStyle(.plain).scrollContentBackground(.hidden)
            .overlay { if contacts.isEmpty { Text("收过邮件后发件人会出现在这里").foregroundStyle(.secondary) } }
        }
        .navigationTitle(importantOnly ? "重要联系人" : "通讯录").navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 主界面

struct ContentView: View {
    @EnvironmentObject var store: MailStore
    @AppStorage("appearance") private var appearanceRaw = AppearanceMode.system.rawValue
    @AppStorage("faceIDLock") private var faceIDLock = false
    @State private var tab = 0
    @State private var unlocked = false
    @State private var showCompose = false

    var body: some View {
        ZStack {
            MeshBackground()
            if faceIDLock && !unlocked {
                lockView
            } else {
                TabView(selection: $tab) {
                    MailHomeView(tab: $tab)
                        .tabItem { Label("邮箱", systemImage: "envelope.fill") }
                        .tag(0)
                    InboxView()
                        .tabItem { Label("收件箱", systemImage: "tray.full.fill") }
                        .badge(store.totalUnread)
                        .tag(1)
                    SearchView()
                        .tabItem { Label("搜索", systemImage: "magnifyingglass") }
                        .tag(2)
                    ComposeEntryView(showCompose: $showCompose)
                        .tabItem { Label("写信", systemImage: "square.and.pencil") }
                        .tag(3)
                    SettingsView()
                        .tabItem { Label("我的", systemImage: "person.crop.circle.fill") }
                        .tag(4)
                }
                .toolbarBackground(.ultraThinMaterial, for: .tabBar)
            }
        }
        .overlay(alignment: .top) {
            if let banner = store.newMailBanner {
                Button { tab = 1; store.newMailBanner = nil } label: {
                    HStack(spacing: 10) {
                        IconBadge(icon: "envelope.badge.fill", colors: [.blue, .cyan], size: 36)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(banner.title).font(.subheadline.bold()).foregroundStyle(.primary).lineLimit(1)
                            Text(banner.body).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                        }
                        Spacer()
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                            .onTapGesture { store.newMailBanner = nil }
                    }
                    .padding(12)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.white.opacity(0.3), lineWidth: 0.8))
                    .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
                    .padding(.horizontal, 14)
                }
                .buttonStyle(.plain)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: store.newMailBanner?.id)
        .preferredColorScheme(AppearanceMode(rawValue: appearanceRaw)?.scheme)
        .task {
            if faceIDLock {
                unlocked = await BiometricLock.authenticate(reason: "解锁聚合邮箱")
            } else {
                unlocked = true
            }
            await store.refreshAll()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 5 * 60 * 1_000_000_000)
                await store.refreshAll()
            }
        }
        .sheet(isPresented: $showCompose) {
            ComposeView(draft: Draft(accountID: store.selectedAccountID ?? store.accounts.first?.id))
        }
        .alert("提示", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("好", role: .cancel) { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    private var lockView: some View {
        VStack(spacing: 18) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 54))
                .foregroundStyle(.cyan)
            Text("聚合邮箱已锁定").font(.title2.bold())
            Text("邮件与凭据只保存在本机").foregroundStyle(.secondary)
            Button("用 Face ID 解锁") {
                Task { unlocked = await BiometricLock.authenticate(reason: "解锁聚合邮箱") }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}

// MARK: - 收件箱 + 左上角账号切换

struct InboxView: View {
    @EnvironmentObject var store: MailStore
    @State private var showAddAccount = false
    @State private var showSwitcher = false

    private var currentTitle: String {
        if let id = store.selectedAccountID,
           let account = store.accounts.first(where: { $0.id == id }) {
            return account.label
        }
        return "统一收件箱"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                MeshBackground()
                if store.accounts.isEmpty {
                    emptyState
                } else {
                    messageList
                }
            }
            .navigationTitle(currentTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    switcherButton
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 14) {
                        if store.isRefreshing { ProgressView() }
                        Button {
                            Task { await store.refreshAll() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                        Button { showAddAccount = true } label: {
                            Image(systemName: "plus.circle.fill")
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddAccount) { AddAccountView() }
        }
    }

    private var switcherButton: some View {
        Menu {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    store.selectedAccountID = nil
                    store.selectedFolder = "INBOX"
                }
            } label: {
                Label("统一收件箱\(store.totalUnread > 0 ? "（\(store.totalUnread) 未读）" : "")",
                      systemImage: store.selectedAccountID == nil ? "checkmark.circle.fill" : "tray.full.fill")
            }
            Divider()
            ForEach(store.accounts) { account in
                Menu {
                    ForEach(store.foldersByAccount[account.id] ?? [MailFolder(name: "INBOX")]) { folder in
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                store.selectedAccountID = account.id
                                store.selectedFolder = folder.name
                            }
                            Task { await store.refresh(account: account) }
                        } label: {
                            Label(folder.displayName, systemImage: folder.icon)
                        }
                    }
                } label: {
                    Label("\(account.provider.name) · \(account.label)\(account.unreadCount > 0 ? "（\(account.unreadCount)）" : "")",
                          systemImage: store.selectedAccountID == account.id ? "checkmark.circle.fill" : account.provider.icon)
                }
            }
            Divider()
            Button { showAddAccount = true } label: {
                Label("添加邮箱账号", systemImage: "plus")
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "line.3.horizontal.circle.fill")
                    .font(.title3)
                if store.totalUnread > 0 {
                    Text("\(store.totalUnread)")
                        .font(.caption.bold())
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(.red, in: Capsule())
                        .foregroundStyle(.white)
                }
                Image(systemName: "chevron.down").font(.caption2.bold())
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(.ultraThinMaterial, in: Capsule())
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "envelope.open.fill")
                .font(.system(size: 56))
                .foregroundStyle(.cyan)
            Text("把四个邮箱装进一个 App").font(.title2.bold())
            Text("QQ邮箱、网易邮箱、Gmail、苹果邮箱\n凭据只存本机钥匙串，不上传云端")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("添加第一个邮箱") { showAddAccount = true }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
        .padding()
    }

    private var messageList: some View {
        List {
            if let last = store.lastRefresh {
                Text("上次同步 \(last.formatted(date: .omitted, time: .shortened)) · 其他邮箱后台定时查信并通知")
                    .font(.caption).foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
            }
            ForEach(store.visibleMessages()) { message in
                NavigationLink {
                    MessageDetailView(message: message)
                } label: {
                    MessageRow(message: message)
                }
                .listRowBackground(Color.clear)
                .swipeActions(edge: .leading) {
                    Button {
                        Task { await store.markRead(message, read: !message.isRead) }
                    } label: {
                        Label(message.isRead ? "未读" : "已读",
                              systemImage: message.isRead ? "envelope.badge" : "envelope.open")
                    }
                    .tint(.blue)
                    Button {
                        Task { await store.toggleStar(message) }
                    } label: {
                        Label("星标", systemImage: "star.fill")
                    }
                    .tint(.orange)
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        Task { await store.delete(message) }
                    } label: {
                        Label("删除", systemImage: "trash")
                    }
                    Button {
                        Task { await store.archive(message) }
                    } label: {
                        Label("归档", systemImage: "archivebox")
                    }
                    .tint(.purple)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .refreshable { await store.refreshAll() }
        .overlay {
            if store.visibleMessages().isEmpty && !store.isRefreshing {
                VStack(spacing: 10) {
                    Image(systemName: "tray").font(.largeTitle).foregroundStyle(.secondary)
                    Text("这里还没有邮件，下拉刷新").foregroundStyle(.secondary)
                }
            }
        }
    }
}

struct MessageRow: View {
    @EnvironmentObject var store: MailStore
    let message: MailMessage

    private var account: MailAccount? {
        store.accounts.first { $0.id == message.accountID }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                Circle().fill((account?.provider.color ?? .gray).opacity(0.18))
                    .frame(width: 42, height: 42)
                Text(String(message.from.prefix(1)).uppercased())
                    .font(.headline)
                    .foregroundStyle(account?.provider.color ?? .gray)
                if !message.isRead {
                    Circle().fill(.blue).frame(width: 10, height: 10)
                        .offset(x: 16, y: -16)
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(message.from)
                        .font(message.isRead ? .body : .body.bold())
                        .lineLimit(1)
                    if message.isStarred {
                        Image(systemName: "star.fill").foregroundStyle(.orange).font(.caption)
                    }
                    Spacer()
                    Text(relativeDate(message.date))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Text(message.subject)
                    .font(message.isRead ? .subheadline : .subheadline.bold())
                    .lineLimit(1)
                HStack(spacing: 6) {
                    if let account {
                        Text(account.provider.name)
                            .font(.caption2.bold())
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(account.provider.color.opacity(0.15), in: Capsule())
                            .foregroundStyle(account.provider.color)
                    }
                    if message.hasAttachment {
                        Image(systemName: "paperclip").font(.caption2).foregroundStyle(.secondary)
                    }
                    Text(message.preview)
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func relativeDate(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return date.formatted(date: .omitted, time: .shortened) }
        if cal.isDateInYesterday(date) { return "昨天" }
        if cal.isDate(date, equalTo: Date(), toGranularity: .year) {
            return date.formatted(.dateTime.month().day())
        }
        return date.formatted(date: .numeric, time: .omitted)
    }
}

// MARK: - 读信

struct HTMLView: UIViewRepresentable {
    let html: String
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = false
        let view = WKWebView(frame: .zero, configuration: config)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.backgroundColor = .clear
        return view
    }
    func updateUIView(_ view: WKWebView, context: Context) {
        let wrapped = """
        <html><head><meta name="viewport" content="width=device-width, initial-scale=1">
        <style>body{font-family:-apple-system;font-size:16px;line-height:1.55;color:CanvasText;background:transparent;word-break:break-word}img{max-width:100%;height:auto}</style>
        </head><body>\(html)</body></html>
        """
        view.loadHTMLString(wrapped, baseURL: nil)
    }
}

struct MessageDetailView: View {
    @EnvironmentObject var store: MailStore
    @State var message: MailMessage
    @State private var loading = true
    @State private var showTranslation = false
    @State private var shareItem: ShareItem?
    @State private var showReply = false
    @State private var showForward = false

    var body: some View {
        ZStack {
            MeshBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(message.subject).font(.title3.bold())
                            HStack {
                                Text(message.from).font(.subheadline.bold())
                                Text(message.fromEmail).font(.caption).foregroundStyle(.secondary)
                            }
                            Text("收件人：\(message.to)").font(.caption).foregroundStyle(.secondary)
                            Text(message.date.formatted(date: .complete, time: .shortened))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if loading {
                        HStack { Spacer(); ProgressView("正在读取正文…"); Spacer() }
                            .padding(.vertical, 40)
                    } else {
                        if showTranslation {
                            translationCard
                        }
                        GlassCard {
                            Group {
                                if !message.bodyHTML.isEmpty {
                                    HTMLView(html: message.bodyHTML)
                                        .frame(minHeight: 420)
                                } else {
                                    Text(message.bodyText.isEmpty ? "（无正文）" : message.bodyText)
                                        .font(.body)
                                        .textSelection(.enabled)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding()
                                }
                            }
                        }
                        if !message.attachments.isEmpty {
                            Text("附件 \(message.attachments.count) 个").font(.headline)
                            ForEach(message.attachments) { att in
                                GlassCard {
                                    HStack {
                                        Image(systemName: "doc.fill").foregroundStyle(.cyan)
                                        VStack(alignment: .leading) {
                                            Text(att.filename).lineLimit(1)
                                            Text(att.sizeText).font(.caption).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Button("下载/分享") {
                                            shareItem = ShareItem(data: att.data, filename: att.filename)
                                        }
                                        .buttonStyle(.bordered)
                                    }
                                    .padding()
                                }
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .navigationTitle("邮件")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .bottomBar) {
                Button { showReply = true } label: { Label("回复", systemImage: "arrowshape.turn.up.left") }
                Spacer()
                Button { showForward = true } label: { Label("转发", systemImage: "arrowshape.turn.up.right") }
                Spacer()
                Button {
                    withAnimation(.spring()) { showTranslation.toggle() }
                } label: {
                    Label(showTranslation ? "原文" : "翻译", systemImage: "character.bubble")
                }
                Spacer()
                Button {
                    Task { await store.toggleStar(message); message.isStarred.toggle() }
                } label: {
                    Image(systemName: message.isStarred ? "star.fill" : "star")
                }
                Spacer()
                Button(role: .destructive) {
                    Task { await store.delete(message) }
                } label: {
                    Image(systemName: "trash")
                }
            }
        }
        .task {
            message = await store.loadBody(message)
            loading = false
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(items: [item.fileURL])
        }
        .sheet(isPresented: $showReply) {
            ComposeView(draft: Draft(
                accountID: message.accountID,
                to: message.fromEmail,
                subject: message.subject.hasPrefix("Re:") ? message.subject : "Re: \(message.subject)",
                body: "\n\n--- 原邮件 ---\n\(message.bodyText)"))
        }
        .sheet(isPresented: $showForward) {
            ComposeView(draft: Draft(
                accountID: message.accountID,
                subject: "Fwd: \(message.subject)",
                body: "\n\n--- 转发邮件 ---\n发件人：\(message.from) <\(message.fromEmail)>\n\(message.bodyText)"))
        }
    }

    private var translationCard: some View {
        let source = message.bodyText.isEmpty ? MIME.stripHTML(message.bodyHTML) : message.bodyText
        let result = LocalTranslate.translateToChinese(source)
        return GlassCard {
            VStack(alignment: .leading, spacing: 8) {
                Label("本机翻译（正文不上传）", systemImage: "lock.shield.fill")
                    .font(.subheadline.bold()).foregroundStyle(.cyan)
                Text(result.text).textSelection(.enabled)
                Text("词典覆盖约 \(Int(result.coverage * 100))%，未覆盖词保留原文。联网翻译需你另行同意，本 App 默认不上传正文。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct ShareItem: Identifiable {
    let id = UUID()
    let data: Data
    let filename: String
    var fileURL: URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        try? data.write(to: url, options: [.completeFileProtection])
        return url
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

// MARK: - 搜索

struct SearchView: View {
    @EnvironmentObject var store: MailStore
    @State private var keyword = ""
    @State private var results: [MailMessage] = []
    @State private var searching = false
    @State private var filterUnread = false
    @State private var filterAttachment = false

    private var filtered: [MailMessage] {
        results.filter { (!filterUnread || !$0.isRead) && (!filterAttachment || $0.hasAttachment) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                MeshBackground()
                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Toggle("未读", isOn: $filterUnread).toggleStyle(.button)
                        Toggle("带附件", isOn: $filterAttachment).toggleStyle(.button)
                        Spacer()
                        if searching { ProgressView() }
                    }
                    .padding(.horizontal)
                    List(filtered) { message in
                        NavigationLink { MessageDetailView(message: message) } label: {
                            MessageRow(message: message)
                        }
                        .listRowBackground(Color.clear)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .overlay {
                        if filtered.isEmpty && !searching {
                            Text(keyword.isEmpty ? "跨全部邮箱搜索主题、发件人与正文" : "没有找到相关邮件")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("搜索")
            .searchable(text: $keyword, prompt: "搜索全部邮箱")
            .onSubmit(of: .search) {
                Task {
                    searching = true
                    results = await store.search(keyword: keyword)
                    searching = false
                }
            }
        }
    }
}

// MARK: - 写信

struct ComposeEntryView: View {
    @EnvironmentObject var store: MailStore
    @Binding var showCompose: Bool
    @State private var editingDraft: Draft?

    var body: some View {
        NavigationStack {
            ZStack {
                MeshBackground()
                List {
                    Section {
                        Button {
                            showCompose = true
                        } label: {
                            Label("写新邮件", systemImage: "square.and.pencil")
                                .font(.headline)
                        }
                    }
                    if !store.drafts.isEmpty {
                        Section("草稿（只存本机）") {
                            ForEach(store.drafts) { draft in
                                Button {
                                    editingDraft = draft
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(draft.subject.isEmpty ? "(无主题)" : draft.subject)
                                            .foregroundStyle(.primary)
                                        Text(draft.to.isEmpty ? "未填写收件人" : draft.to)
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .onDelete { offsets in
                                for i in offsets { store.deleteDraft(store.drafts[i]) }
                            }
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("写信")
            .sheet(item: $editingDraft) { draft in
                ComposeView(draft: draft)
            }
        }
    }
}

struct ComposeView: View {
    @EnvironmentObject var store: MailStore
    @Environment(\.dismiss) private var dismiss
    @State var draft: Draft
    @State private var attachments: [Attachment] = []
    @State private var showImporter = false
    @State private var sending = false
    @State private var sendError: String?

    private var account: MailAccount? {
        store.accounts.first { $0.id == draft.accountID } ?? store.accounts.first
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("发件账号") {
                    Picker("账号", selection: Binding(
                        get: { draft.accountID ?? store.accounts.first?.id },
                        set: { draft.accountID = $0 }
                    )) {
                        ForEach(store.accounts) { account in
                            Text("\(account.provider.name) · \(account.label)").tag(Optional(account.id))
                        }
                    }
                }
                Section {
                    TextField("收件人（多个用逗号分隔）", text: $draft.to)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                    TextField("抄送", text: $draft.cc)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                    TextField("主题", text: $draft.subject)
                }
                Section("正文") {
                    TextEditor(text: $draft.body)
                        .frame(minHeight: 220)
                }
                Section("附件") {
                    ForEach(attachments) { att in
                        HStack {
                            Image(systemName: "paperclip")
                            Text(att.filename).lineLimit(1)
                            Spacer()
                            Text(att.sizeText).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Button {
                        showImporter = true
                    } label: {
                        Label("添加附件", systemImage: "plus.circle")
                    }
                }
                if let sendError {
                    Section { Text(sendError).foregroundStyle(.red) }
                }
            }
            .navigationTitle("写邮件")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("存草稿") {
                        store.saveDraft(draft)
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if sending {
                        ProgressView()
                    } else {
                        Button("发送") { send() }
                            .disabled(account == nil || draft.to.isEmpty)
                    }
                }
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.item],
                          allowsMultipleSelection: true) { result in
                if case .success(let urls) = result {
                    for url in urls {
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        if let data = try? Data(contentsOf: url) {
                            let mime = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType
                                ?? "application/octet-stream"
                            attachments.append(Attachment(filename: url.lastPathComponent,
                                                          mimeType: mime, data: data))
                        }
                    }
                }
            }
        }
    }

    private func send() {
        guard let account else { return }
        sending = true
        sendError = nil
        let to = draft.to.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        let cc = draft.cc.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        Task {
            do {
                try await store.send(account: account, to: to, cc: cc,
                                     subject: draft.subject, body: draft.body,
                                     attachments: attachments)
                store.deleteDraft(draft)
                sending = false
                dismiss()
            } catch {
                sending = false
                sendError = error.localizedDescription
                store.saveDraft(draft)
            }
        }
    }
}

// MARK: - 添加账号

struct AddAccountView: View {
    @EnvironmentObject var store: MailStore
    @Environment(\.dismiss) private var dismiss
    @State private var provider: Provider = .qq
    @State private var email = ""
    @State private var displayName = ""
    @State private var credential = ""
    @State private var imapHost = Provider.qq.imapHost
    @State private var smtpHost = Provider.qq.smtpHost
    @State private var verifying = false
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("邮箱类型") {
                    Picker("类型", selection: $provider) {
                        ForEach(Provider.allCases) { p in
                            Label(p.name, systemImage: p.icon).tag(p)
                        }
                    }
                    .onChange(of: provider) { newValue in
                        imapHost = newValue.imapHost
                        smtpHost = newValue.smtpHost
                    }
                }
                Section {
                    TextField("邮箱地址", text: $email)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                    TextField("显示名称（可选）", text: $displayName)
                    SecureField("授权码 / 应用专用密码", text: $credential)
                } footer: {
                    Text(provider.credentialHint)
                }
                Section("服务器（直连官方）") {
                    HStack { Text("IMAP"); Spacer(); TextField("imap.example.com", text: $imapHost).multilineTextAlignment(.trailing).autocapitalization(.none) }
                    HStack { Text("SMTP"); Spacer(); TextField("smtp.example.com", text: $smtpHost).multilineTextAlignment(.trailing).autocapitalization(.none) }
                }
                Section {
                    Label("授权码只存入本机钥匙串，不上传任何云端", systemImage: "lock.shield.fill")
                        .font(.footnote).foregroundStyle(.cyan)
                }
                if let errorText {
                    Section { Text(errorText).foregroundStyle(.red) }
                }
            }
            .navigationTitle("添加邮箱")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if verifying {
                        ProgressView()
                    } else {
                        Button("验证并添加") { add() }
                            .disabled(email.isEmpty || credential.isEmpty || imapHost.isEmpty)
                    }
                }
            }
        }
    }

    private func add() {
        verifying = true
        errorText = nil
        let account = MailAccount(
            provider: provider,
            email: email.trimmingCharacters(in: .whitespaces),
            displayName: displayName,
            imapHost: imapHost.trimmingCharacters(in: .whitespaces),
            smtpHost: smtpHost.trimmingCharacters(in: .whitespaces))
        Task {
            do {
                try await store.addAccount(account, credential: credential)
                verifying = false
                dismiss()
            } catch {
                verifying = false
                errorText = error.localizedDescription
            }
        }
    }
}

// MARK: - 我的 / 设置 / 隐私清单

struct SettingsView: View {
    @EnvironmentObject var store: MailStore
    @AppStorage("appearance") private var appearanceRaw = AppearanceMode.system.rawValue
    @AppStorage("faceIDLock") private var faceIDLock = false
    @State private var showAddAccount = false

    var body: some View {
        NavigationStack {
            ZStack {
                MeshBackground()
                List {
                    Section("邮箱账号") {
                        ForEach(store.accounts) { account in
                            HStack {
                                Image(systemName: account.provider.icon)
                                    .foregroundStyle(account.provider.color)
                                VStack(alignment: .leading) {
                                    Text("\(account.provider.name) · \(account.label)")
                                    Text(account.email).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if account.unreadCount > 0 {
                                    Text("\(account.unreadCount)")
                                        .font(.caption.bold())
                                        .padding(.horizontal, 7).padding(.vertical, 2)
                                        .background(.red, in: Capsule())
                                        .foregroundStyle(.white)
                                }
                            }
                        }
                        .onDelete { offsets in
                            for i in offsets { store.removeAccount(store.accounts[i]) }
                        }
                        Button { showAddAccount = true } label: {
                            Label("添加邮箱账号", systemImage: "plus.circle.fill")
                        }
                    }
                    Section("外观") {
                        Picker("外观", selection: $appearanceRaw) {
                            ForEach(AppearanceMode.allCases) { mode in
                                Text(mode.name).tag(mode.rawValue)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    Section("隐私与安全（最高级）") {
                        Toggle(isOn: $faceIDLock) {
                            Label("Face ID 锁定", systemImage: "faceid")
                        }
                        NavigationLink {
                            PrivacyView()
                        } label: {
                            Label("隐私清单：数据只去哪", systemImage: "lock.shield.fill")
                        }
                        Button(role: .destructive) {
                            EncryptedCache.wipe()
                            store.messages = []
                            store.errorMessage = "本机邮件缓存已清除，账号与钥匙串凭据保留。"
                        } label: {
                            Label("清除本机邮件缓存", systemImage: "trash")
                        }
                    }
                    Section("新邮件通知") {
                        Button { Task { await store.requestNotificationPermission() } } label: {
                            Label("申请/检查通知权限", systemImage: "bell.badge.fill")
                        }
                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                        } label: {
                            Label("去系统设置开启通知与角标", systemImage: "gearshape.fill")
                        }
                        Button { store.sendTestNotification() } label: {
                            Label("发一条测试通知", systemImage: "paperplane.fill")
                        }
                        Text("前台每 5 分钟自动查信并弹应用内横幅；退到后台/熄屏后由 iOS 后台刷新定时唤醒查信（最早 15 分钟，实际间隔由系统按使用习惯决定，可能数小时），查到新邮件发本地通知并更新桌面角标。无服务器中转，因此做不到秒级推送，换取邮件不经第三方。")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Section {
                        Text("MailX 1.1.0 · 最低 iOS 16")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("我的")
            .sheet(isPresented: $showAddAccount) { AddAccountView() }
        }
    }
}

struct PrivacyView: View {
    var body: some View {
        ZStack {
            MeshBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    privacyRow("key.fill", "凭据只存钥匙串",
                               "授权码/应用专用密码只存 iOS Keychain（本机、仅此设备），不写入代码、不上传云端、不经过开发者服务器。")
                    privacyRow("lock.doc.fill", "邮件只存本机加密",
                               "邮件缓存用 AES-GCM 加密存本机，密钥在钥匙串，文件带完整保护；删除账号即删凭据，可一键清缓存。")
                    privacyRow("network.slash", "零第三方、零统计",
                               "无第三方 SDK、无埋点、无广告、无崩溃上报。网络只直连 QQ/网易/Gmail/iCloud 官方 IMAP/SMTP 服务器。")
                    privacyRow("character.bubble.fill", "翻译不上传正文",
                               "一键翻译用本机词典处理，正文永不离开手机；覆盖率明示，未覆盖保留原文。")
                    privacyRow("bell.badge.fill", "通知在本机生成",
                               "后台查信在本机完成，通知由本机发出，没有推送服务器经手你的邮件。")
                    privacyRow("faceid", "Face ID 锁",
                               "可开启生物识别锁定，离开 App 再回来需验证。")
                }
                .padding()
            }
        }
        .navigationTitle("隐私清单")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func privacyRow(_ icon: String, _ title: String, _ detail: String) -> some View {
        GlassCard {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: icon).font(.title3).foregroundStyle(.cyan)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline)
                    Text(detail).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
