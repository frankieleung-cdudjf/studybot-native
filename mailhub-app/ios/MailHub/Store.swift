import Foundation
import SwiftUI
import UserNotifications
#if os(macOS)
import AppKit
#else
import UIKit
#endif

struct PersistedState: Codable {
    var accounts: [MailAccount] = []
    var messages: [MailMessage] = []
    var drafts: [Draft] = []
    var favorites: [String] = []
}

@MainActor
final class MailStore: ObservableObject {
    @Published var accounts: [MailAccount] = []
    @Published var messages: [MailMessage] = []
    @Published var drafts: [Draft] = []
    @Published var foldersByAccount: [UUID: [MailFolder]] = [:]
    @Published var selectedAccountID: UUID? = nil // nil = 统一收件箱
    @Published var selectedFolder: String = "INBOX"
    @Published var isRefreshing = false
    @Published var errorMessage: String?
    @Published var lastRefresh: Date?
    @Published var newMailBanner: NewMailBanner?

    struct NewMailBanner: Identifiable, Equatable {
        var id = UUID(); var title: String; var body: String
    }

    func requestNotificationPermission() async {
        _ = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .badge, .sound])
        updateBadge()
    }

    func updateBadge() {
        let count = totalUnread
        #if os(macOS)
        NSApp.dockTile.badgeLabel = count > 0 ? "\(count)" : nil
        #else
        Task { try? await UNUserNotificationCenter.current().setBadgeCount(count) }
        #endif
    }

    func sendTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "MailX 测试通知"
        content.body = "通知链路正常：后台查到新邮件时会这样提醒你。"
        content.sound = .default
        content.badge = NSNumber(value: totalUnread)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }

    @Published var avatarVersion = 0
    @Published var detailOpen = false

    init() {
        if ProcessInfo.processInfo.arguments.contains("-MailXDemo") {
            seedDemo()
            return
        }
        if let state = EncryptedCache.load(PersistedState.self) {
            accounts = state.accounts
            // 旧缓存预览/主题再清洗一遍，乱码不进列表
            messages = state.messages.map { msg in
                var m = msg
                m.preview = MIME.sanitizePreview(m.preview)
                m.subject = MIME.cleanHeaderText(m.subject)
                return m
            }
            drafts = state.drafts
            // 迁移：旧缓存是 complete 文件保护，锁屏后台不可读。
            // 能读到说明已解锁，立即以 untilFirstUserAuthentication 重写；
            // 读不到（锁屏旧缓存）时绝不 persist，避免空状态覆盖真缓存。
            persist()
        }
    }

    private func seedDemo() {
        let qq = MailAccount(provider: .qq, email: "demo@qq.com", imapHost: "imap.qq.com",
                             smtpHost: "smtp.qq.com", unreadCount: 2,
                             lastSyncAt: Date(), lastSyncOK: true)
        let ne = MailAccount(provider: .netease, email: "demo@163.com", imapHost: "imap.163.com",
                             smtpHost: "smtp.163.com", unreadCount: 1,
                             lastSyncAt: Date().addingTimeInterval(-3600), lastSyncOK: true)
        let ic = MailAccount(provider: .icloud, email: "demo@icloud.com", imapHost: "imap.mail.me.com",
                             smtpHost: "smtp.mail.me.com", unreadCount: 0,
                             lastSyncAt: Date().addingTimeInterval(-7200), lastSyncOK: true)
        accounts = [qq, ne, ic]
        let now = Date()
        func msg(_ acc: MailAccount, _ uid: Int, _ from: String, _ email: String,
                 _ subject: String, _ preview: String, _ hoursAgo: Double,
                 read: Bool = false, star: Bool = false, att: Bool = false) -> MailMessage {
            var m = MailMessage(accountID: acc.id, folder: "INBOX", uid: uid, from: from,
                                fromEmail: email, to: acc.email, subject: subject,
                                date: now.addingTimeInterval(-hoursAgo * 3600), preview: preview,
                                isRead: read, isStarred: star, hasAttachment: att)
            m.bodyText = preview + "\n\n这是演示正文，用于界面核对。邮件详情无框铺满，底部只有一条操作栏。"
            m.bodyLoaded = true
            m.verificationCode = MIME.verificationCode(subject: subject, body: preview)
            return m
        }
        messages = [
            msg(qq, 1, "Steam Team", "noreply@steampowered.com", "Steam 上有新的登录操作",
                MIME.previewSelfTest()[1], 0.2, star: true),
            msg(qq, 2, "Dropbox", "no-reply@dropbox.com", "服务条款及隐私政策更新",
                "我们更新了服务条款，请查阅主要变更内容。", 1.5, att: true),
            msg(ne, 3, "网易邮箱", "notice@163.com", "账号安全提醒",
                "您的邮箱在新设备登录，请确认是否本人操作。", 3),
            msg(ic, 4, "Apple", "no_reply@email.apple.com", "您的收据",
                "感谢您的购买，收据详情如下。", 26, read: true),
            msg(qq, 5, "GitHub", "notifications@github.com", "[repo] 新的提交通知",
                MIME.previewSelfTest()[0], 5),
            msg(ne, 7, "网易邮箱", "notice@163.com", "登录验证码",
                "您的验证码是 482913，5 分钟内有效，请勿泄露。", 0.05),
            msg(qq, 6, "QQ邮箱", "mail@qq.com", "微信里的重要资料，转发即可永久保存",
                "把重要文件转发到邮箱，随时随地查看。", 50, read: true)
        ]
        foldersByAccount = Dictionary(uniqueKeysWithValues: accounts.map {
            ($0.id, [MailFolder(name: "INBOX"), MailFolder(name: "Sent"), MailFolder(name: "Trash")])
        })
        lastRefresh = now
    }

    func persist() {
        // 缓存只留最近 300 封头信息与已读正文，本机加密
        let trimmed = Array(messages.sorted { $0.date > $1.date }.prefix(300))
        EncryptedCache.save(PersistedState(accounts: accounts, messages: trimmed, drafts: drafts))
    }

    func credential(for account: MailAccount) -> String? {
        KeychainStore.read(account: account.id.uuidString)
    }

    func addAccount(_ account: MailAccount, credential: String) async throws {
        // 先验证登录再保存
        let client = IMAPClient()
        try await client.login(account: account, credential: credential)
        await client.logout()
        KeychainStore.save(credential, account: account.id.uuidString)
        accounts.removeAll { $0.email.lowercased() == account.email.lowercased() && $0.provider == account.provider }
        accounts.append(account)
        persist()
        await refresh(account: account)
    }

    func removeAccount(_ account: MailAccount) {
        KeychainStore.delete(account: account.id.uuidString)
        accounts.removeAll { $0.id == account.id }
        messages.removeAll { $0.accountID == account.id }
        if selectedAccountID == account.id { selectedAccountID = nil }
        persist()
    }

    var totalUnread: Int { accounts.reduce(0) { $0 + $1.unreadCount } }

    func visibleMessages() -> [MailMessage] {
        var list = messages
        if let selectedAccountID {
            list = list.filter { $0.accountID == selectedAccountID && $0.folder == selectedFolder }
        } else {
            list = list.filter { $0.folder.uppercased() == "INBOX" }
        }
        return list.sorted { $0.date > $1.date }
    }

    func refreshAll(light: Bool = false) async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        // 多账号并行查信：网络等待互不阻塞，后台短窗口内全部查完
        await withTaskGroup(of: Void.self) { group in
            for account in accounts {
                group.addTask { @MainActor in
                    await self.refresh(account: account, silent: true, light: light)
                }
            }
        }
        lastRefresh = Date()
        persist()
    }

    func refresh(account: MailAccount, silent: Bool = false, light: Bool = false) async {
        guard let credential = credential(for: account) else { return }
        let client = IMAPClient()
        do {
            try await client.login(account: account, credential: credential)
            if !light {
                foldersByAccount[account.id] = try await client.listFolders()
            }
            let folder = (selectedAccountID == account.id) ? selectedFolder : "INBOX"
            let fetched = try await client.fetchHeaders(account: account, folder: folder, limit: light ? 20 : 50)
            let unseen = try await client.unseenCount(folder: "INBOX")
            await client.logout()
            let oldIDs = Set(messages.filter { $0.accountID == account.id && $0.folder == folder }.map { $0.uid })
            let newOnes = fetched.filter { !oldIDs.contains($0.uid) && !$0.isRead }
            // 保留已加载正文
            let loadedBodies = Dictionary(uniqueKeysWithValues: messages.filter { $0.bodyLoaded }.map { ($0.id, $0) })
            messages.removeAll { $0.accountID == account.id && $0.folder == folder }
            messages.append(contentsOf: fetched.map { msg in
                if let old = loadedBodies[msg.id] {
                    var merged = msg
                    merged.bodyText = old.bodyText
                    merged.bodyHTML = old.bodyHTML
                    merged.attachments = old.attachments
                    merged.bodyLoaded = true
                    merged.hasAttachment = old.hasAttachment || !old.attachments.isEmpty
                    return merged
                }
                return msg
            })
            if let idx = accounts.firstIndex(where: { $0.id == account.id }) {
                accounts[idx].unreadCount = unseen
                accounts[idx].lastSyncAt = Date()
                accounts[idx].lastSyncOK = true
            }
            // 有历史基线才通知（首次同步不刷屏）；后台新实例 lastRefresh 为 nil，
            // 以账号上次同步时间/缓存为准，避免后台查到新邮件却不弹
            let hadBaseline = !oldIDs.isEmpty || account.lastSyncAt != nil
            if account.notifyEnabled, !newOnes.isEmpty, hadBaseline {
                notify(account: account, messages: newOnes)
            }
            updateBadge()
            persist()
        } catch {
            await client.logout()
            if let idx = accounts.firstIndex(where: { $0.id == account.id }) {
                accounts[idx].lastSyncAt = Date()
                accounts[idx].lastSyncOK = false
            }
            if !silent { errorMessage = "\(account.label)：\(error.localizedDescription)" }
        }
    }

    private func notify(account: MailAccount, messages: [MailMessage]) {
        let content = UNMutableNotificationContent()
        content.title = "\(account.provider.name) · \(account.label)"
        let showPreview = UserDefaults.standard.object(forKey: "notifyPreview") as? Bool ?? true
        if !showPreview {
            content.body = "收到新邮件"
        } else if messages.count == 1, let first = messages.first {
            if let code = first.verificationCode {
                content.title = "验证码 \(code)"
                content.body = "\(first.from) · \(first.subject)"
            } else {
                let summary = MIME.sanitizePreview(first.preview)
                content.body = summary.isEmpty
                    ? "\(first.from)：\(first.subject)"
                    : "\(first.from)：\(first.subject)\n\(summary)"
            }
        } else if let coded = messages.first(where: { $0.verificationCode != nil }),
                  let code = coded.verificationCode {
            content.title = "验证码 \(code)"
            content.body = "\(coded.from) · 另有 \(messages.count - 1) 封新邮件"
        } else {
            content.body = "收到 \(messages.count) 封新邮件"
        }
        content.sound = .default
        content.badge = NSNumber(value: totalUnread)
        #if os(macOS)
        let appActive = NSApp.isActive
        #else
        let appActive = UIApplication.shared.applicationState == .active
        #endif
        if appActive {
            newMailBanner = NewMailBanner(title: content.title, body: content.body)
            let bannerID = newMailBanner?.id
            Task {
                try? await Task.sleep(nanoseconds: 6_000_000_000)
                if self.newMailBanner?.id == bannerID { self.newMailBanner = nil }
            }
        }
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    func loadBody(_ message: MailMessage) async -> MailMessage {
        if message.bodyLoaded { return message }
        guard let account = accounts.first(where: { $0.id == message.accountID }),
              let credential = credential(for: account) else { return message }
        let client = IMAPClient()
        do {
            try await client.login(account: account, credential: credential)
            let parsed = try await client.fetchBody(account: account, folder: message.folder, uid: message.uid)
            await client.logout()
            var updated = message
            updated.bodyText = parsed.text
            updated.bodyHTML = parsed.html
            updated.attachments = parsed.attachments
            updated.hasAttachment = !parsed.attachments.isEmpty
            updated.bodyLoaded = true
            if !message.isRead, message.folder.uppercased() == "INBOX",
               let aidx = accounts.firstIndex(where: { $0.id == message.accountID }) {
                accounts[aidx].unreadCount = max(0, accounts[aidx].unreadCount - 1)
            }
            updated.isRead = true
            if let idx = messages.firstIndex(where: { $0.id == message.id }) {
                messages[idx] = updated
            }
            persist()
            // 同步已读到服务器
            Task { await self.markRead(updated, read: true) }
            return updated
        } catch {
            await client.logout()
            errorMessage = error.localizedDescription
            return message
        }
    }

    private func adjustUnread(forRemoved message: MailMessage) {
        let current = messages.first(where: { $0.id == message.id }) ?? message
        if !current.isRead, current.folder.uppercased() == "INBOX",
           let aidx = accounts.firstIndex(where: { $0.id == message.accountID }) {
            accounts[aidx].unreadCount = max(0, accounts[aidx].unreadCount - 1)
            updateBadge()
        }
    }

    func markRead(_ message: MailMessage, read: Bool) async {
        let wasRead = messages.first(where: { $0.id == message.id })?.isRead ?? message.isRead
        if let idx = messages.firstIndex(where: { $0.id == message.id }) {
            messages[idx].isRead = read
        }
        // 本地立刻同步账号未读数，所有角标（Tab/首页/账号列表/桌面）同源一致，不等下次刷新跳变
        if wasRead != read, message.folder.uppercased() == "INBOX",
           let aidx = accounts.firstIndex(where: { $0.id == message.accountID }) {
            accounts[aidx].unreadCount = max(0, accounts[aidx].unreadCount + (read ? -1 : 1))
        }
        guard let account = accounts.first(where: { $0.id == message.accountID }),
              let credential = credential(for: account) else { return }
        let client = IMAPClient()
        try? await client.login(account: account, credential: credential)
        try? await client.setFlag(folder: message.folder, uid: message.uid, flag: "\\Seen", add: read)
        await client.logout()
        persist()
        updateBadge()
    }

    func toggleStar(_ message: MailMessage) async {
        let newValue = !message.isStarred
        if let idx = messages.firstIndex(where: { $0.id == message.id }) {
            messages[idx].isStarred = newValue
        }
        guard let account = accounts.first(where: { $0.id == message.accountID }),
              let credential = credential(for: account) else { return }
        let client = IMAPClient()
        try? await client.login(account: account, credential: credential)
        try? await client.setFlag(folder: message.folder, uid: message.uid, flag: "\\Flagged", add: newValue)
        await client.logout()
        persist()
    }

    func delete(_ message: MailMessage) async {
        adjustUnread(forRemoved: message)
        messages.removeAll { $0.id == message.id }
        persist()
        guard let account = accounts.first(where: { $0.id == message.accountID }),
              let credential = credential(for: account) else { return }
        let client = IMAPClient()
        try? await client.login(account: account, credential: credential)
        // 优先移到垃圾箱，找不到才直接删除
        let folders = foldersByAccount[account.id] ?? []
        if let trash = folders.first(where: { $0.displayName == "垃圾箱" }),
           message.folder != trash.name {
            try? await client.move(folder: message.folder, uid: message.uid, to: trash.name)
        } else {
            try? await client.delete(folder: message.folder, uid: message.uid)
        }
        await client.logout()
    }

    func archive(_ message: MailMessage) async {
        guard let account = accounts.first(where: { $0.id == message.accountID }),
              let credential = credential(for: account) else { return }
        let folders = foldersByAccount[account.id] ?? []
        guard let archive = folders.first(where: { $0.displayName == "归档" }) else {
            errorMessage = "该邮箱没有归档文件夹"
            return
        }
        adjustUnread(forRemoved: message)
        messages.removeAll { $0.id == message.id }
        persist()
        let client = IMAPClient()
        try? await client.login(account: account, credential: credential)
        try? await client.move(folder: message.folder, uid: message.uid, to: archive.name)
        await client.logout()
    }


    /// 批量全部已读：本地立刻同步未读角标，服务器按账号合并一次登录逐封打已读标记
    func markAllRead(_ targets: [MailMessage]) async {
        let unread = targets.filter { m in
            !(messages.first(where: { $0.id == m.id })?.isRead ?? m.isRead)
        }
        for m in unread {
            if let idx = messages.firstIndex(where: { $0.id == m.id }) {
                messages[idx].isRead = true
            }
            if m.folder.uppercased() == "INBOX",
               let aidx = accounts.firstIndex(where: { $0.id == m.accountID }) {
                accounts[aidx].unreadCount = max(0, accounts[aidx].unreadCount - 1)
            }
        }
        persist(); updateBadge()
        for (accountID, group) in Dictionary(grouping: unread, by: \.accountID) {
            guard let account = accounts.first(where: { $0.id == accountID }),
                  let credential = credential(for: account) else { continue }
            let client = IMAPClient()
            try? await client.login(account: account, credential: credential)
            for m in group {
                try? await client.setFlag(folder: m.folder, uid: m.uid, flag: "\\Seen", add: true)
            }
            await client.logout()
        }
    }

    /// 批量全部删除：本地立刻移除并同步角标，服务器按账号合并一次登录逐封移垃圾箱/删除
    func deleteAll(_ targets: [MailMessage]) async {
        for m in targets { adjustUnread(forRemoved: m) }
        let ids = Set(targets.map(\.id))
        messages.removeAll { ids.contains($0.id) }
        persist(); updateBadge()
        for (accountID, group) in Dictionary(grouping: targets, by: \.accountID) {
            guard let account = accounts.first(where: { $0.id == accountID }),
                  let credential = credential(for: account) else { continue }
            let folders = foldersByAccount[account.id] ?? []
            let trash = folders.first(where: { $0.displayName == "垃圾箱" })
            let client = IMAPClient()
            try? await client.login(account: account, credential: credential)
            for m in group {
                if let trash, m.folder != trash.name {
                    try? await client.move(folder: m.folder, uid: m.uid, to: trash.name)
                } else {
                    try? await client.delete(folder: m.folder, uid: m.uid)
                }
            }
            await client.logout()
        }
    }

    func search(keyword: String) async -> [MailMessage] {
        let trimmed = keyword.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }
        // 本地缓存先行
        var results = messages.filter {
            $0.subject.localizedCaseInsensitiveContains(trimmed)
                || $0.from.localizedCaseInsensitiveContains(trimmed)
                || $0.preview.localizedCaseInsensitiveContains(trimmed)
                || $0.bodyText.localizedCaseInsensitiveContains(trimmed)
                || $0.fromEmail.localizedCaseInsensitiveContains(trimmed)
        }
        // 服务器搜索补全
        for account in accounts {
            guard let credential = credential(for: account) else { continue }
            let client = IMAPClient()
            do {
                try await client.login(account: account, credential: credential)
                let found = try await client.search(account: account, folder: "INBOX", keyword: trimmed)
                await client.logout()
                for msg in found where !results.contains(where: { $0.id == msg.id }) {
                    results.append(msg)
                }
            } catch {
                await client.logout()
            }
        }
        return results.sorted { $0.date > $1.date }
    }

    func send(account: MailAccount, to: [String], cc: [String], subject: String,
              body: String, attachments: [Attachment]) async throws {
        guard let credential = credential(for: account) else { throw MailError.auth }
        let client = SMTPClient()
        try await client.send(account: account, credential: credential, to: to, cc: cc,
                              subject: subject, body: body, attachments: attachments)
    }

    func move(_ message: MailMessage, to destination: String) async {
        guard let account = accounts.first(where: { $0.id == message.accountID }),
              let credential = credential(for: account) else { return }
        messages.removeAll { $0.id == message.id }
        persist()
        let client = IMAPClient()
        try? await client.login(account: account, credential: credential)
        try? await client.move(folder: message.folder, uid: message.uid, to: destination)
        await client.logout()
    }

    // MARK: 自定义头像（只存本机沙盒，不上传）

    private func avatarURL(for accountID: UUID) -> URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("avatars", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("\(accountID.uuidString).jpg")
    }

    #if os(macOS)
    func setCustomAvatarData(_ data: Data, for account: MailAccount) {
        guard let image = NSImage(data: data) else { return }
        let side = min(image.size.width, image.size.height)
        let crop = NSRect(x: (image.size.width - side) / 2, y: (image.size.height - side) / 2, width: side, height: side)
        let target = NSSize(width: 512, height: 512)
        let resized = NSImage(size: target)
        resized.lockFocus()
        image.draw(in: NSRect(origin: .zero, size: target), from: crop, operation: .copy, fraction: 1)
        resized.unlockFocus()
        guard let tiff = resized.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let jpeg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.85]) else { return }
        try? jpeg.write(to: avatarURL(for: account.id), options: [.atomic])
        if let idx = accounts.firstIndex(where: { $0.id == account.id }) { accounts[idx].hasCustomAvatar = true }
        avatarVersion += 1
        persist()
    }
    func customAvatarImage(for account: MailAccount) -> NSImage? {
        guard account.hasCustomAvatar else { return nil }
        return NSImage(contentsOf: avatarURL(for: account.id))
    }
    #else
    func setCustomAvatar(_ image: UIImage, for account: MailAccount) {
        let side = min(image.size.width, image.size.height)
        let crop = CGRect(x: (image.size.width - side) / 2, y: (image.size.height - side) / 2,
                          width: side, height: side)
        var final = image
        if let cg = image.cgImage?.cropping(to: crop) {
            final = UIImage(cgImage: cg, scale: image.scale, orientation: image.imageOrientation)
        }
        let target = CGSize(width: 512, height: 512)
        let renderer = UIGraphicsImageRenderer(size: target)
        let resized = renderer.image { _ in final.draw(in: CGRect(origin: .zero, size: target)) }
        guard let data = resized.jpegData(compressionQuality: 0.85) else { return }
        try? data.write(to: avatarURL(for: account.id), options: [.atomic, .completeFileProtection])
        if let idx = accounts.firstIndex(where: { $0.id == account.id }) {
            accounts[idx].hasCustomAvatar = true
        }
        avatarVersion += 1
        persist()
    }
    func customAvatarImage(for account: MailAccount) -> UIImage? {
        guard account.hasCustomAvatar else { return nil }
        return UIImage(contentsOfFile: avatarURL(for: account.id).path)
    }
    #endif

    func removeCustomAvatar(for account: MailAccount) {
        try? FileManager.default.removeItem(at: avatarURL(for: account.id))
        if let idx = accounts.firstIndex(where: { $0.id == account.id }) {
            accounts[idx].hasCustomAvatar = false
        }
        avatarVersion += 1
        persist()
    }

    /// IMAP IDLE 长连接：服务器有新邮件立即刷新；不支持 IDLE 的服务器回退到外层轮询。
    func idleLoop() async {
        while !Task.isCancelled {
            let snapshot = accounts
            if snapshot.isEmpty { try? await Task.sleep(nanoseconds: 30_000_000_000); continue }
            await withTaskGroup(of: Void.self) { group in
                for account in snapshot {
                    group.addTask { @MainActor in
                        guard let credential = self.credential(for: account) else { return }
                        let client = IMAPClient()
                        let changed = await client.idleOnce(account: account, credential: credential, seconds: 240)
                        if changed { await self.refresh(account: account, silent: true, light: true) }
                    }
                }
            }
        }
    }

    func saveDraft(_ draft: Draft) {
        var d = draft
        d.updatedAt = Date()
        if let idx = drafts.firstIndex(where: { $0.id == d.id }) {
            drafts[idx] = d
        } else {
            drafts.insert(d, at: 0)
        }
        persist()
    }

    func deleteDraft(_ draft: Draft) {
        drafts.removeAll { $0.id == draft.id }
        persist()
    }
}
