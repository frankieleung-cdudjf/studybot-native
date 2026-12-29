import SwiftUI
import WebKit
import UniformTypeIdentifiers
import PhotosUI
import QuickLook
import UserNotifications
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
                                FeatureRow(icon: "envelope.badge.fill", colors: [.blue, .cyan], title: "未读邮件", badge: store.totalUnread)
                            }.buttonStyle(.plain)
                            divider
                            NavigationLink { ContactsView(importantOnly: true) } label: {
                                FeatureRow(icon: "bookmark.fill", colors: [.orange, .pink], title: "重要联系人", subtitle: "")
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
                                FeatureRow(icon: "person.crop.circle.fill", colors: [.orange, .yellow], title: "通讯录", subtitle: "")
                            }.buttonStyle(.plain)
                            divider
                            Button { tab = 3 } label: {
                                FeatureRow(icon: "doc.text.fill", colors: [.green, .teal], title: "草稿箱", subtitle: "", badge: store.drafts.count)
                            }.buttonStyle(.plain)
                            divider
                            Button { tab = 4 } label: {
                                FeatureRow(icon: "lock.shield.fill", colors: [.purple, .pink], title: "隐私与安全", subtitle: "")
                            }.buttonStyle(.plain)
                        }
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
                if let primary {
                    AccountAvatar(account: primary, size: 52)
                } else {
                    IconBadge(icon: "envelope.fill", colors: [.cyan, .purple], size: 52)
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
                    Text(notifStatus == .denied ? "已关闭" : "新邮件提醒")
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
            SelectableMessageList(messages: messages.sorted { $0.date > $1.date }, emptyText: "这里还没有邮件")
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
            .overlay { if contacts.isEmpty { Text("暂无联系人").foregroundStyle(.secondary) } }
        }
        .navigationTitle(importantOnly ? "重要联系人" : "通讯录").navigationBarTitleDisplayMode(.inline)
    }
}


// MARK: - 账号头像（QQ同步真头像，非QQ彩色首字头像，不请求第三方）

struct AccountAvatar: View {
    @EnvironmentObject var store: MailStore
    let account: MailAccount
    var size: CGFloat = 40
    private var avatarURL: URL? {
        let email = account.email.lowercased().trimmingCharacters(in: .whitespaces)
        if account.provider == .qq, let qq = email.split(separator: "@").first,
           qq.allSatisfy({ $0.isNumber }) {
            return URL(string: "https://q1.qlogo.cn/g?b=qq&nk=\(qq)&s=160")
        }
        return nil
    }
    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [account.provider.color, account.provider.color.opacity(0.55)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            Text(account.brandLetter)
                .font(.system(size: size * 0.42, weight: .bold)).foregroundStyle(.white)
            if let custom = store.customAvatarImage(for: account) {
                Image(uiImage: custom).resizable().scaledToFill()
            } else if let avatarURL {
                AsyncImage(url: avatarURL) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else { Color.clear }
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(.white.opacity(0.35), lineWidth: 0.8))
        .id(store.avatarVersion)
    }
}

struct AccountSwitcherSheet: View {
    @EnvironmentObject var store: MailStore
    @Environment(\.dismiss) private var dismiss
    var onAdd: () -> Void
    var body: some View {
        NavigationStack {
            ZStack {
                MeshBackground()
                ScrollView {
                    VStack(spacing: 12) {
                        row(icon: "tray.full.fill", colors: [.orange, .yellow], title: "统一收件箱",
                            subtitle: "\(store.accounts.count) 个邮箱", badge: store.totalUnread,
                            selected: store.selectedAccountID == nil) {
                            store.selectedAccountID = nil; store.selectedFolder = "INBOX"; dismiss()
                        }
                        ForEach(store.accounts) { account in
                            VStack(spacing: 0) {
                                HStack(spacing: 12) {
                                    AccountAvatar(account: account, size: 46)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(account.label).font(.headline).lineLimit(1)
                                        Text("\(account.provider.name) · \(account.email)")
                                            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                    }
                                    Spacer()
                                    if account.unreadCount > 0 {
                                        Text("\(account.unreadCount)").font(.caption.bold())
                                            .padding(.horizontal, 7).padding(.vertical, 2)
                                            .background(.red, in: Capsule()).foregroundStyle(.white)
                                    }
                                    if store.selectedAccountID == account.id {
                                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.blue)
                                    }
                                }
                                .padding(.horizontal, 14).padding(.top, 12)
                                Divider().padding(.leading, 72).padding(.top, 10)
                                let folders = store.foldersByAccount[account.id] ?? [MailFolder(name: "INBOX")]
                                ForEach(folders) { folder in
                                    Button {
                                        store.selectedAccountID = account.id
                                        store.selectedFolder = folder.name
                                        dismiss()
                                        Task { await store.refresh(account: account) }
                                    } label: {
                                        HStack(spacing: 12) {
                                            IconBadge(icon: folder.icon, colors: folderColors(folder), size: 30)
                                            Text(folder.displayName).foregroundStyle(.primary)
                                            Spacer()
                                            if store.selectedAccountID == account.id && store.selectedFolder == folder.name {
                                                Image(systemName: "checkmark").foregroundStyle(.blue).font(.caption.bold())
                                            }
                                        }
                                        .padding(.horizontal, 14).padding(.vertical, 8)
                                        .contentShape(Rectangle())
                                    }.buttonStyle(.plain)
                                }
                                Color.clear.frame(height: 6)
                            }
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.white.opacity(0.25), lineWidth: 0.8))
                        }
                        Button { dismiss(); onAdd() } label: {
                            HStack(spacing: 12) {
                                IconBadge(icon: "plus", colors: [.blue, .cyan])
                                Text("添加邮箱账号").foregroundStyle(.primary)
                                Spacer()
                            }
                            .padding(14)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        }.buttonStyle(.plain)
                    }
                    .padding()
                }
            }
            .navigationTitle("邮箱账号").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("完成") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
    private func row(icon: String, colors: [Color], title: String, subtitle: String, badge: Int,
                     selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                IconBadge(icon: icon, colors: colors, size: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if badge > 0 {
                    Text("\(badge)").font(.caption.bold()).padding(.horizontal, 7).padding(.vertical, 2)
                        .background(.red, in: Capsule()).foregroundStyle(.white)
                }
                if selected { Image(systemName: "checkmark.circle.fill").foregroundStyle(.blue) }
            }
            .padding(14)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.white.opacity(0.25), lineWidth: 0.8))
        }.buttonStyle(.plain)
    }
}

// MARK: - 主界面

struct ContentView: View {
    @EnvironmentObject var store: MailStore
    @AppStorage("appearance") private var appearanceRaw = AppearanceMode.system.rawValue
    @AppStorage("faceIDLock") private var faceIDLock = false
    @State private var tab: Int = {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-MailXDemoSettings") { return 4 }
        if args.contains("-MailXDemoMailbox") { return 0 }
        return 1
    }()
    @State private var unlocked = false
    @State private var showCompose = false

    var body: some View {
        ZStack {
            MeshBackground()
            if faceIDLock && !unlocked {
                lockView
            } else {
                ZStack {
                    MailHomeView(tab: $tab).opacity(tab == 0 ? 1 : 0).allowsHitTesting(tab == 0)
                    InboxView().opacity(tab == 1 ? 1 : 0).allowsHitTesting(tab == 1)
                    SearchView().opacity(tab == 2 ? 1 : 0).allowsHitTesting(tab == 2)
                    ComposeEntryView(showCompose: $showCompose).opacity(tab == 3 ? 1 : 0).allowsHitTesting(tab == 3)
                    SettingsView().opacity(tab == 4 ? 1 : 0).allowsHitTesting(tab == 4)
                }
                .padding(.bottom, store.detailOpen ? 0 : 78)
                .overlay(alignment: .bottom) {
                    if !store.detailOpen { capsuleTabBar }
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.85), value: store.detailOpen)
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
                unlocked = await BiometricLock.authenticate(reason: "解锁 MailX")
            } else {
                unlocked = true
            }
            if ProcessInfo.processInfo.arguments.contains("-MailXDemo") { return }
            await store.refreshAll(light: true)
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 45 * 1_000_000_000)
                await store.refreshAll(light: true)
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

    private var capsuleTabBar: some View {
        let items: [(String, String)] = [("envelope.fill", "邮箱"), ("tray.full.fill", "收件箱"),
                                         ("magnifyingglass", "搜索"), ("square.and.pencil", "写信"),
                                         ("person.crop.circle.fill", "我的")]
        return HStack(spacing: 2) {
            ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { tab = idx }
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: item.0).font(.system(size: 19, weight: .semibold))
                        Text(item.1).font(.caption2)
                    }
                    .foregroundStyle(tab == idx ? Color.blue : Color.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(tab == idx ? Color.blue.opacity(0.14) : Color.clear, in: Capsule())
                    .overlay(alignment: .topTrailing) {
                        if idx == 1 && store.totalUnread > 0 {
                            Text(store.totalUnread > 99 ? "99+" : "\(store.totalUnread)")
                                .font(.caption2.bold()).foregroundStyle(.white)
                                .padding(.horizontal, 5).padding(.vertical, 1)
                                .background(.red, in: Capsule())
                                .offset(x: -8, y: -2)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 0.8))
        .shadow(color: .black.opacity(0.16), radius: 18, y: 8)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private var lockView: some View {
        VStack(spacing: 18) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 54))
                .foregroundStyle(.cyan)
            Text("MailX 已锁定").font(.title2.bold())
            Text("邮件与凭据只保存在本机").foregroundStyle(.secondary)
            Button("用 Face ID 解锁") {
                Task { unlocked = await BiometricLock.authenticate(reason: "解锁 MailX") }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}


// MARK: - 邮件列表（双指滑动批量选择 + 左右滑已读/未读/删除）

/// 双指滑动选择：给底层 UITableView 装一个双指 pan，滑动经过的行直接选中，
/// 同时回调进入选择状态。单指滚动不受影响（滚动手势限定单指）。
struct TwoFingerSelectInstaller: UIViewRepresentable {
    var headerRowCount: Int
    var onBegin: () -> Void
    var onSelectRows: (Set<Int>) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }
    func makeUIView(context: Context) -> UIView {
        let v = UIView()
        v.isUserInteractionEnabled = false
        context.coordinator.hostView = v
        DispatchQueue.main.async { context.coordinator.installIfNeeded() }
        return v
    }
    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.parent = self
        DispatchQueue.main.async { context.coordinator.installIfNeeded() }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var parent: TwoFingerSelectInstaller
        weak var hostView: UIView?
        weak var tableView: UITableView?
        var installed = false
        var dragRows: Set<Int> = []
        init(parent: TwoFingerSelectInstaller) { self.parent = parent }

        func installIfNeeded() {
            guard !installed, let host = hostView, let window = host.window else { return }
            guard let table = findTableView(in: window) else { return }
            tableView = table
            table.panGestureRecognizer.maximumNumberOfTouches = 1
            let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
            pan.minimumNumberOfTouches = 2
            pan.maximumNumberOfTouches = 2
            pan.delegate = self
            pan.cancelsTouchesInView = false
            table.addGestureRecognizer(pan)
            installed = true
        }
        private func findTableView(in view: UIView) -> UITableView? {
            if let t = view as? UITableView { return t }
            for sub in view.subviews {
                if let t = findTableView(in: sub) { return t }
            }
            return nil
        }
        func gestureRecognizer(_ g: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
        @objc func handlePan(_ pan: UIPanGestureRecognizer) {
            guard let table = tableView else { return }
            switch pan.state {
            case .began:
                dragRows = []
                parent.onBegin()
                select(at: pan.location(in: table), table: table)
            case .changed:
                select(at: pan.location(in: table), table: table)
            default:
                break
            }
        }
        private func select(at point: CGPoint, table: UITableView) {
            guard let indexPath = table.indexPathForRow(at: point) else { return }
            let row = indexPath.section * 10000 + indexPath.row
            guard indexPath.row >= 0 else { return }
            if dragRows.insert(row).inserted {
                parent.onSelectRows(dragRows)
            }
        }
    }
}

struct SelectableMessageList: View {
    @EnvironmentObject var store: MailStore
    let messages: [MailMessage]
    var headerText: String? = nil
    var emptyText: String = "暂无邮件"

    @State private var selection: Set<String> = []
    @State private var editMode: EditMode = .inactive
    @State private var confirmDeleteSelected = false
    @State private var deletedIDs: Set<String> = []
    @State private var readOverrides: [String: Bool] = [:]
    @State private var demoDetail: MailMessage?

    private var visible: [MailMessage] {
        messages.filter { !deletedIDs.contains($0.id) }.map { msg in
            var m = store.messages.first(where: { $0.id == msg.id }) ?? msg
            if let r = readOverrides[msg.id] { m.isRead = r }
            return m
        }
    }
    private var selectedMessages: [MailMessage] {
        visible.filter { selection.contains($0.id) }
    }
    private var groups: [(String, [MailMessage])] {
        let cal = Calendar.current
        var today: [MailMessage] = [], yesterday: [MailMessage] = [], earlier: [MailMessage] = []
        for m in visible {
            if cal.isDateInToday(m.date) { today.append(m) }
            else if cal.isDateInYesterday(m.date) { yesterday.append(m) }
            else { earlier.append(m) }
        }
        var result: [(String, [MailMessage])] = []
        result += [("今天", today), ("昨天", yesterday), ("更早", earlier)].filter { !$0.1.isEmpty }
        return result
    }
    @ViewBuilder
    private func contextMenu(_ message: MailMessage) -> some View {
        Button {
            toggleRead(message)
        } label: {
            Label(message.isRead ? "标为未读" : "标为已读",
                  systemImage: message.isRead ? "envelope.badge" : "envelope.open")
        }
        Button {
            Task { await store.toggleStar(message) }
        } label: {
            Label(message.isStarred ? "取消星标" : "星标", systemImage: "star")
        }
        if let account = store.accounts.first(where: { $0.id == message.accountID }) {
            Menu {
                ForEach(store.foldersByAccount[account.id] ?? [MailFolder(name: "INBOX")]) { folder in
                    Button(folder.displayName) {
                        Task { await store.move(message, to: folder.name) }
                    }
                }
            } label: {
                Label("移动到", systemImage: "folder")
            }
        }
        Button(role: .destructive) {
            deleteOne(message)
        } label: {
            Label("删除", systemImage: "trash")
        }
    }

    var body: some View {
        List(selection: $selection) {
            if let headerText {
                Text(headerText)
                    .font(.caption).foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 2, leading: 16, bottom: 0, trailing: 16))
                    .listRowSeparator(.hidden)
            }
            ForEach(groups, id: \.0) { title, items in
                Section(title) {
            ForEach(items) { message in
                NavigationLink {
                    MessageDetailView(message: message, siblings: visible)
                } label: {
                    MessageRow(message: message)
                }
                .listRowBackground(Color.clear)
                .contextMenu { contextMenu(message) }
                // 右滑：删除 + 已读/未读（已读邮件右滑为删除+未读）
                .swipeActions(edge: .leading, allowsFullSwipe: false) {
                    Button(role: .destructive) { deleteOne(message) } label: {
                        Label("删除", systemImage: "trash")
                    }
                    Button { toggleRead(message) } label: {
                        Label(message.isRead ? "未读" : "已读",
                              systemImage: message.isRead ? "envelope.badge" : "envelope.open")
                    }
                    .tint(.blue)
                }
                // 左滑：删除 + 已读（已读邮件为删除+未读）
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) { deleteOne(message) } label: {
                        Label("删除", systemImage: "trash")
                    }
                    Button { toggleRead(message) } label: {
                        Label(message.isRead ? "未读" : "已读",
                              systemImage: message.isRead ? "envelope.badge" : "envelope.open")
                    }
                    .tint(.blue)
                }
            }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.editMode, $editMode)
        .background(
            TwoFingerSelectInstaller(headerRowCount: headerText == nil ? 0 : 1,
                                     onBegin: {
                                         if !editMode.isEditing {
                                             withAnimation { editMode = .active }
                                         }
                                     },
                                     onSelectRows: { rows in
                                         var ids: [String] = []
                                         for code in rows {
                                             let section = code / 10000
                                             let row = code % 10000
                                             guard groups.indices.contains(section),
                                                   groups[section].1.indices.contains(row) else { continue }
                                             ids.append(groups[section].1[row].id)
                                         }
                                         selection.formUnion(ids)
                                     })
        )
        .overlay {
            if visible.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "tray").font(.largeTitle).foregroundStyle(.secondary)
                    Text(emptyText).foregroundStyle(.secondary)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if editMode.isEditing { selectionBar }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(editMode.isEditing ? "完成" : "选择") {
                    withAnimation {
                        editMode = editMode.isEditing ? .inactive : .active
                        if !editMode.isEditing { selection = [] }
                    }
                }
            }
        }
        .task {
            if ProcessInfo.processInfo.arguments.contains("-MailXDemoDetail"),
               let first = visible.first {
                store.detailOpen = true
                demoDetail = first
            }
        }
        .sheet(item: $demoDetail) { message in
            NavigationStack { MessageDetailView(message: message, siblings: visible) }
        }
        .confirmationDialog("删除选中的 \(selectedMessages.count) 封邮件？",
                            isPresented: $confirmDeleteSelected, titleVisibility: .visible) {
            Button("全部删除", role: .destructive) { deleteSelected() }
            Button("取消", role: .cancel) {}
        }
    }

    private var selectionBar: some View {
        HStack(spacing: 10) {
            Text("已选 \(selectedMessages.count) 封")
                .font(.subheadline.bold())
            Spacer()
            Button(selection.count == visible.count && !visible.isEmpty ? "取消全选" : "全选") {
                selection = (selection.count == visible.count) ? [] : Set(visible.map(\.id))
            }
            Button {
                markSelectedRead()
            } label: {
                Label("全部已读", systemImage: "envelope.open")
            }
            .disabled(selectedMessages.isEmpty)
            Button(role: .destructive) {
                confirmDeleteSelected = true
            } label: {
                Label("全部删除", systemImage: "trash")
            }
            .disabled(selectedMessages.isEmpty)
        }
        .font(.subheadline)
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 0.8))
        .shadow(color: .black.opacity(0.16), radius: 18, y: 8)
        .padding(.horizontal, 16).padding(.bottom, 8)
    }

    private func toggleRead(_ message: MailMessage) {
        readOverrides[message.id] = !message.isRead
        Task { await store.markRead(message, read: !message.isRead) }
    }
    private func deleteOne(_ message: MailMessage) {
        deletedIDs.insert(message.id)
        selection.remove(message.id)
        Task { await store.delete(message) }
    }
    private func markSelectedRead() {
        let targets = selectedMessages
        for m in targets { readOverrides[m.id] = true }
        Task { await store.markAllRead(targets) }
        withAnimation { editMode = .inactive; selection = [] }
    }
    private func deleteSelected() {
        let targets = selectedMessages
        for m in targets { deletedIDs.insert(m.id) }
        Task { await store.deleteAll(targets) }
        withAnimation { editMode = .inactive; selection = [] }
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
            return store.selectedFolder.uppercased() == "INBOX"
                ? "\(account.provider.name)收件箱"
                : MailFolder(name: store.selectedFolder).displayName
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
                    Button {
                        Task { await store.refreshAll() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.subheadline.weight(.semibold))
                            .opacity(store.isRefreshing ? 0.35 : 1)
                    }
                    .disabled(store.isRefreshing)
                }
            }
            .sheet(isPresented: $showAddAccount) { AddAccountView() }
        }
    }

    private var switcherButton: some View {
        Button { showSwitcher = true } label: {
            HStack(spacing: 6) {
                if let id = store.selectedAccountID,
                   let account = store.accounts.first(where: { $0.id == id }) {
                    AccountAvatar(account: account, size: 28)
                } else if store.accounts.count == 1, let account = store.accounts.first {
                    AccountAvatar(account: account, size: 28)
                } else {
                    HStack(spacing: -8) {
                        ForEach(Array(store.accounts.prefix(3))) { account in
                            AccountAvatar(account: account, size: 26)
                        }
                    }
                }
                if store.totalUnread > 0 {
                    Text("\(store.totalUnread)")
                        .font(.caption.bold())
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(.red, in: Capsule())
                        .foregroundStyle(.white)
                }
                Image(systemName: "chevron.down").font(.caption2.bold())
            }
            .padding(.horizontal, 8).padding(.vertical, 5)
            .background(.ultraThinMaterial, in: Capsule())
        }
        .sheet(isPresented: $showSwitcher) {
            AccountSwitcherSheet { showAddAccount = true }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "envelope.open.fill")
                .font(.system(size: 56))
                .foregroundStyle(.cyan)
            Text("把四个邮箱装进一个 App").font(.title2.bold())
            Text("QQ邮箱 · 网易邮箱 · Gmail · 苹果邮箱")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("添加第一个邮箱") { showAddAccount = true }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
        .padding()
    }

    private var messageList: some View {
        SelectableMessageList(
            messages: store.visibleMessages(),
            headerText: store.lastRefresh.map {
                "上次同步 \($0.formatted(date: .omitted, time: .shortened))"
            },
            emptyText: "暂无邮件")
        .refreshable { await store.refreshAll() }
    }
}


/// 发件人品牌头像：QQ 号取真头像，知名品牌用品牌色+标志字母/图标，其余按域名确定性配色首字（不请求第三方）
struct SenderAvatar: View {
    let message: MailMessage
    var size: CGFloat = 42
    private var domain: String {
        message.fromEmail.split(separator: "@").last.map(String.init)?.lowercased() ?? ""
    }
    private var brand: (letter: String, colors: [Color], icon: String?)? {
        let d = domain
        let senderName = message.from.lowercased()
        if senderName.contains("dropbox") { return ("", [.blue, .cyan], "shippingbox.fill") }
        if senderName.contains("steam") { return ("", [.indigo, .black], "gamecontroller.fill") }
        if senderName.contains("openai") { return ("", [.teal, .green], "sparkles") }
        let table: [(String, String, [Color], String?)] = [
            ("github", "G", [.black, .gray], nil),
            ("gitlab", "G", [.orange, .red], nil),
            ("qq.com", "Q", [.blue, .cyan], nil), ("tencent", "腾", [.blue, .indigo], nil),
            ("163.com", "网", [.red, .orange], nil), ("126.com", "网", [.red, .pink], nil),
            ("google", "G", [.red, .orange], nil), ("gmail", "G", [.red, .yellow], "envelope.fill"),
            ("apple", "", [.gray, .black], "apple.logo"), ("icloud", "", [.cyan, .blue], "cloud.fill"),
            ("microsoft", "M", [.blue, .teal], nil), ("outlook", "O", [.blue, .indigo], nil),
            ("amazon", "a", [.orange, .yellow], nil), ("taobao", "淘", [.orange, .red], nil),
            ("alibaba", "阿", [.orange, .red], nil), ("alipay", "支", [.blue, .cyan], nil),
            ("jd.com", "京", [.red, .pink], nil), ("bilibili", "B", [.pink, .purple], "play.tv.fill"),
            ("zhihu", "知", [.blue, .cyan], nil), ("weibo", "微", [.red, .orange], nil),
            ("paypal", "P", [.blue, .indigo], nil), ("netflix", "N", [.red, .black], nil),
            ("spotify", "S", [.green, .teal], "music.note"), ("youtube", "", [.red, .pink], "play.fill"),
            ("twitter", "X", [.black, .gray], nil), ("x.com", "X", [.black, .gray], nil),
            ("facebook", "f", [.blue, .indigo], nil), ("instagram", "", [.purple, .pink], "camera.fill"),
            ("linkedin", "in", [.blue, .cyan], nil), ("dropbox", "", [.blue, .cyan], "shippingbox.fill"),
            ("notion", "N", [.black, .gray], nil), ("steam", "", [.indigo, .black], "gamecontroller.fill"),
            ("douyin", "抖", [.black, .purple], "music.note"), ("xiaohongshu", "红", [.red, .pink], nil),
            ("baidu", "百", [.blue, .indigo], nil), ("sina", "新", [.red, .orange], nil),
            ("sohu", "搜", [.red, .yellow], nil), ("yahoo", "Y", [.purple, .indigo], nil),
            ("bank", "银", [.teal, .green], "building.columns.fill"),
            ("icbc", "工", [.red, .orange], nil), ("ccb", "建", [.blue, .indigo], nil),
            ("abchina", "农", [.green, .teal], nil), ("boc", "中", [.red, .pink], nil),
            ("cmbchina", "招", [.red, .orange], nil),
        ]
        for row in table where d.contains(row.0) { return (row.1, row.2, row.3) }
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
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else { fallback }
                }
            } else { fallback }
            if !message.isRead {
                Circle().fill(.blue).frame(width: 10, height: 10)
                    .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 1.5))
                    .offset(x: size * 0.38, y: -size * 0.38)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
    private var fallback: some View {
        let palette: [[Color]] = [[.blue, .cyan], [.purple, .pink], [.orange, .red],
                                  [.green, .teal], [.indigo, .purple], [.pink, .orange]]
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

struct MessageRow: View {
    @EnvironmentObject var store: MailStore
    let message: MailMessage

    private var account: MailAccount? {
        store.accounts.first { $0.id == message.accountID }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            SenderAvatar(message: message, size: 42)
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
                    if let code = message.verificationCode {
                        Button {
                            UIPasteboard.general.string = code
                        } label: {
                            Label(code, systemImage: "doc.on.doc")
                                .font(.caption.bold())
                                .padding(.horizontal, 7).padding(.vertical, 2)
                                .background(Color.orange.opacity(0.18), in: Capsule())
                                .foregroundStyle(.orange)
                        }
                        .buttonStyle(.plain)
                    }
                    Text(cleanPreview(message))
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func relativeDate(_ date: Date) -> String {
        if date == .distantPast { return "" }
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
    @Binding var height: CGFloat
    func makeCoordinator() -> Coordinator { Coordinator(height: $height) }
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = context.coordinator
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.backgroundColor = .clear
        view.scrollView.isScrollEnabled = false
        view.scrollView.bounces = false
        return view
    }
    func updateUIView(_ view: WKWebView, context: Context) {
        guard context.coordinator.lastHTML != html else { return }
        context.coordinator.lastHTML = html
        let wrapped = """
        <html><head><meta name="viewport" content="width=device-width, initial-scale=1">
        <style>
        :root{color-scheme:light dark}
        body{font-family:-apple-system;font-size:16px;line-height:1.6;color:CanvasText;background:transparent;word-break:break-word;margin:0;padding:0}
        img{max-width:100%!important;height:auto!important}
        table{max-width:100%!important;border-collapse:collapse;display:block;overflow-x:auto}
        td,th{word-break:break-word}
        pre{white-space:pre-wrap;word-break:break-word}
        a{color:#0a84ff}
        *{max-width:100%}
        </style></head><body>\(html)</body></html>
        """
        view.loadHTMLString(wrapped, baseURL: nil)
    }
    final class Coordinator: NSObject, WKNavigationDelegate {
        @Binding var height: CGFloat
        var lastHTML = ""
        init(height: Binding<CGFloat>) { _height = height }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            webView.evaluateJavaScript("Math.max(document.body.scrollHeight, document.documentElement.scrollHeight)") { [weak self] value, _ in
                if let h = value as? CGFloat, h > 0 {
                    DispatchQueue.main.async { self?.height = max(120, h + 8) }
                }
            }
        }
    }
}

struct MessageDetailView: View {
    @EnvironmentObject var store: MailStore
    @Environment(\.dismiss) private var dismiss
    @State var message: MailMessage
    let siblings: [MailMessage]
    @State private var index: Int
    @State private var loading = true
    @State private var showTranslation = false
    @State private var shareItem: ShareItem?
    @State private var previewItem: ShareItem?
    @State private var showShareText = false
    @State private var showReply = false
    @State private var showForward = false
    @State private var htmlHeight: CGFloat = 420

    init(message: MailMessage, siblings: [MailMessage] = []) {
        let sibs = siblings.isEmpty ? [message] : siblings
        _message = State(initialValue: message)
        self.siblings = sibs
        _index = State(initialValue: sibs.firstIndex(where: { $0.id == message.id }) ?? 0)
    }

    var body: some View {
        ZStack {
            MeshBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(message.subject).font(.title3.bold())
                        .frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 10) {
                        SenderAvatar(message: message, size: 44)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(message.from).font(.subheadline.bold()).lineLimit(1)
                            Text(message.fromEmail).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        Spacer()
                        Text(message.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Text("收件人：\(message.to)").font(.caption).foregroundStyle(.secondary)
                    if let code = message.verificationCode {
                        Button { UIPasteboard.general.string = code } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("验证码").font(.caption).foregroundStyle(.secondary)
                                    Text(code).font(.title2.bold().monospaced()).foregroundStyle(.orange)
                                }
                                Spacer()
                                Label("复制", systemImage: "doc.on.doc").font(.subheadline.bold())
                            }
                            .padding()
                            .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                    Divider().opacity(0.35)
                    if !loading, let summary = humanSummary {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 6) {
                                Label("摘要", systemImage: "text.quote")
                                    .font(.subheadline.bold()).foregroundStyle(.cyan)
                                Text(summary).font(.subheadline)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    if loading {
                        HStack { Spacer(); ProgressView("正在读取正文…"); Spacer() }
                            .padding(.vertical, 40)
                    } else if showTranslation {
                        let source = message.bodyText.isEmpty ? MIME.stripHTML(message.bodyHTML) : message.bodyText
                        let result = LocalTranslate.translateToChinese(source)
                        Text(result.text.isEmpty ? "（无正文）" : result.text)
                            .font(.body).textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("本机翻译 · 覆盖约 \(Int(result.coverage * 100))%")
                            .font(.caption2).foregroundStyle(.secondary)
                    } else if !message.bodyHTML.isEmpty {
                        HTMLView(html: message.bodyHTML, height: $htmlHeight)
                            .frame(height: htmlHeight)
                    } else {
                        Text(message.bodyText.isEmpty ? "（无正文）" : message.bodyText)
                            .font(.body).textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if !loading && !message.attachments.isEmpty {
                        Divider().opacity(0.35)
                        Text("附件 \(message.attachments.count) 个").font(.headline)
                        ForEach(message.attachments) { att in
                            HStack {
                                Image(systemName: "doc.fill").foregroundStyle(.cyan)
                                VStack(alignment: .leading) {
                                    Text(att.filename).lineLimit(1)
                                    Text(att.sizeText).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("预览") { previewItem = ShareItem(data: att.data, filename: att.filename) }
                                    .buttonStyle(.bordered)
                                Button("保存") { shareItem = ShareItem(data: att.data, filename: att.filename) }
                                    .buttonStyle(.bordered)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 130)
            }
        }
        .navigationTitle("邮件")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { switchMessage(-1) } label: { Image(systemName: "chevron.up") }
                    .disabled(index <= 0)
                Button { switchMessage(1) } label: { Image(systemName: "chevron.down") }
                    .disabled(index >= siblings.count - 1)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { showTranslation.toggle() }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "character.bubble.fill")
                    Text(showTranslation ? "原文" : "翻译").font(.subheadline.bold())
                }
                .padding(.horizontal, 14).padding(.vertical, 9)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.16), radius: 12, y: 6)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 18)
            .padding(.bottom, 74)
        }
        .overlay(alignment: .bottom) { actionBar }
        .onAppear { store.detailOpen = true }
        .onDisappear { store.detailOpen = false }
        .task {
            message = await store.loadBody(message)
            loading = false
        }
        .sheet(item: $shareItem) { item in ShareSheet(items: [item.fileURL]) }
        .sheet(item: $previewItem) { item in QuickLookView(url: item.fileURL) }
        .sheet(isPresented: $showShareText) {
            ShareSheet(items: ["\(message.subject)\n\n\(message.bodyText.isEmpty ? MIME.stripHTML(message.bodyHTML) : message.bodyText)"])
        }
        .sheet(isPresented: $showReply) {
            ComposeView(draft: Draft(accountID: message.accountID, to: message.fromEmail,
                subject: message.subject.hasPrefix("Re:") ? message.subject : "Re: \(message.subject)",
                body: "\n\n--- 原邮件 ---\n\(message.bodyText)"))
        }
        .sheet(isPresented: $showForward) {
            ComposeView(draft: Draft(accountID: message.accountID,
                subject: "Fwd: \(message.subject)",
                body: "\n\n--- 转发邮件 ---\n发件人：\(message.from) <\(message.fromEmail)>\n\(message.bodyText)"))
        }
    }

    private var actionBar: some View {
        HStack(spacing: 4) {
            barButton("trash", "删除") {
                Task { await store.delete(message); dismiss() }
            }
            barButton("square.and.arrow.up", "分享") { showShareText = true }
            Menu {
                Button { showReply = true } label: { Label("回复", systemImage: "arrowshape.turn.up.left") }
                Button { showForward = true } label: { Label("转发", systemImage: "arrowshape.turn.up.right") }
            } label: {
                barLabel("arrowshape.turn.up.left", "回复转发")
            }
            Menu {
                Button {
                    Task { await store.toggleStar(message); message.isStarred.toggle() }
                } label: { Label(message.isStarred ? "取消星标" : "星标", systemImage: "star") }
                Button {
                    Task { await store.markRead(message, read: false); dismiss() }
                } label: { Label("标为未读", systemImage: "envelope.badge") }
                Button {
                    Task { await store.archive(message); dismiss() }
                } label: { Label("归档", systemImage: "archivebox") }
                Button { showTranslation.toggle() } label: {
                    Label(showTranslation ? "查看原文" : "翻译全文", systemImage: "character.bubble")
                }
            } label: {
                barLabel("ellipsis.circle", "更多")
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 0.8))
        .shadow(color: .black.opacity(0.18), radius: 18, y: 8)
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
    }

    private var humanSummary: String? {
        let source = message.bodyText.isEmpty ? MIME.stripHTML(message.bodyHTML) : message.bodyText
        let cleaned = MIME.sanitizePreview(source)
        guard cleaned.count > 40 else { return nil }
        let sentences = cleaned.components(separatedBy: CharacterSet(charactersIn: "。！？.!?"))
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.count > 6 }
        let picked = sentences.prefix(2).joined(separator: "。")
        return picked.isEmpty ? nil : picked + "。"
    }

    private func barLabel(_ icon: String, _ title: String) -> some View {
        VStack(spacing: 2) {
            Image(systemName: icon).font(.system(size: 18, weight: .semibold))
            Text(title).font(.caption2)
        }
        .foregroundStyle(.primary)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
    }

    private func barButton(_ icon: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { barLabel(icon, title) }.buttonStyle(.plain)
    }

    private func switchMessage(_ delta: Int) {
        let next = index + delta
        guard siblings.indices.contains(next) else { return }
        index = next
        message = siblings[next]
        showTranslation = false
        htmlHeight = 420
        loading = true
        Task {
            message = await store.loadBody(message)
            loading = false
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

struct QuickLookView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }
    func updateUIViewController(_ vc: QLPreviewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(url: url) }
    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        let url: URL
        init(url: URL) { self.url = url }
        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }
        func previewController(_ controller: QLPreviewController,
                               previewItemAt index: Int) -> QLPreviewItem { url as NSURL }
    }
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
                    SelectableMessageList(messages: filtered,
                                          emptyText: keyword.isEmpty ? "跨全部邮箱搜索主题、发件人与正文" : "没有找到相关邮件")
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
                        Section("草稿") {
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
    @State private var avatarTarget: MailAccount?
    @State private var pickerItem: PhotosPickerItem?
    @State private var showPicker = false
    @State private var notificationStatus = "未开启"
    @AppStorage("notifyPreview") private var notifyPreview = true

    var body: some View {
        NavigationStack {
            ZStack {
                MeshBackground()
                List {
                    Section("邮箱账号") {
                        ForEach(store.accounts) { account in
                            HStack(spacing: 12) {
                                Menu {
                                    Button {
                                        avatarTarget = account
                                        showPicker = true
                                    } label: {
                                        Label("从相册选择头像", systemImage: "photo")
                                    }
                                    if account.hasCustomAvatar {
                                        Button(role: .destructive) {
                                            store.removeCustomAvatar(for: account)
                                        } label: {
                                            Label("恢复默认头像", systemImage: "arrow.counterclockwise")
                                        }
                                    }
                                } label: {
                                    ZStack(alignment: .bottomTrailing) {
                                        AccountAvatar(account: account, size: 46)
                                        Image(systemName: "camera.circle.fill")
                                            .font(.system(size: 16))
                                            .foregroundStyle(.white, Color.accentColor)
                                            .offset(x: 3, y: 3)
                                    }
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(account.provider.name) · \(account.label)")
                                        .lineLimit(1)
                                    Text(syncText(account))
                                        .font(.caption).foregroundStyle(.secondary)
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
                    Section("隐私与安全") {
                        Toggle(isOn: $faceIDLock) {
                            Label("Face ID 锁定", systemImage: "faceid")
                        }
                        NavigationLink {
                            PrivacyView()
                        } label: {
                            Label("隐私", systemImage: "lock.shield.fill")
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
                        Button { handleNotificationTap() } label: {
                            HStack {
                                Label("通知", systemImage: "bell.badge.fill")
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text(notificationStatus).foregroundStyle(.secondary)
                                Image(systemName: "chevron.right")
                                    .font(.caption).foregroundStyle(.tertiary)
                            }
                        }
                        HStack {
                            Label("后台刷新", systemImage: "arrow.triangle.2.circlepath")
                            Spacer()
                            Text(backgroundRefreshText).foregroundStyle(.secondary)
                        }
                        if ProcessInfo.processInfo.isLowPowerModeEnabled {
                            Label("低电量模式会推迟新邮件提醒", systemImage: "battery.25percent")
                                .foregroundStyle(.orange)
                        }
                        Toggle(isOn: $notifyPreview) {
                            Label("通知显示发件人与主题", systemImage: "text.bubble")
                        }
                        ForEach(store.accounts) { account in
                            Toggle(isOn: notifyBinding(account)) {
                                Label(account.label, systemImage: "envelope")
                                    .lineLimit(1)
                            }
                        }
                    }
                    Section {
                        Text("MailX 1.4.2")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("我的")
            .sheet(isPresented: $showAddAccount) { AddAccountView() }
            .photosPicker(isPresented: $showPicker, selection: $pickerItem, matching: .images)
            .onChange(of: pickerItem) { item in
                guard let item, let target = avatarTarget else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        store.setCustomAvatar(image, for: target)
                    }
                    pickerItem = nil
                }
            }
            .task { await refreshNotificationStatus() }
            .onReceive(NotificationCenter.default.publisher(
                for: UIApplication.didBecomeActiveNotification)) { _ in
                Task { await refreshNotificationStatus() }
            }
        }
    }

    private var backgroundRefreshText: String {
        switch UIApplication.shared.backgroundRefreshStatus {
        case .available: return "已开启"
        case .denied: return "已关闭"
        case .restricted: return "受限制"
        @unknown default: return "未知"
        }
    }

    private func notifyBinding(_ account: MailAccount) -> Binding<Bool> {
        Binding(
            get: { store.accounts.first(where: { $0.id == account.id })?.notifyEnabled ?? true },
            set: { value in
                if let idx = store.accounts.firstIndex(where: { $0.id == account.id }) {
                    store.accounts[idx].notifyEnabled = value
                    store.persist()
                }
            })
    }

    private func syncText(_ account: MailAccount) -> String {
        guard let date = account.lastSyncAt else { return account.email }
        let time = date.formatted(date: .omitted, time: .shortened)
        return account.lastSyncOK ? "上次同步 \(time)" : "同步失败 · \(time)"
    }

    private func refreshNotificationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            notificationStatus = settings.badgeSetting == .enabled ? "已开启" : "已开启（无角标）"
        case .denied:
            notificationStatus = "已关闭"
        default:
            notificationStatus = "未开启"
        }
    }

    private func handleNotificationTap() {
        Task {
            let center = UNUserNotificationCenter.current()
            let settings = await center.notificationSettings()
            if settings.authorizationStatus == .notDetermined {
                _ = try? await center.requestAuthorization(options: [.alert, .badge, .sound])
                await refreshNotificationStatus()
            } else if let url = URL(string: UIApplication.openSettingsURLString) {
                await UIApplication.shared.open(url)
            }
        }
    }
}

struct PrivacyView: View {
    var body: some View {
        ZStack {
            MeshBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    privacyRow("key.fill", "凭据只存钥匙串", "")
                    privacyRow("lock.doc.fill", "邮件只存本机加密", "")
                    privacyRow("photo.fill", "自定义头像只存本机", "从相册选的头像只存 App 沙盒，不上传。")
                    privacyRow("network.slash", "零第三方、零统计", "")
                    privacyRow("character.bubble.fill", "翻译不上传正文", "")
                    privacyRow("bell.badge.fill", "通知在本机生成", "")
                    privacyRow("faceid", "Face ID 锁", "")
                }
                .padding()
            }
        }
        .navigationTitle("隐私")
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
