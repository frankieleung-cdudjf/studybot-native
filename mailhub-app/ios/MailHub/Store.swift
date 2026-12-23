import Foundation
import SwiftUI
import UserNotifications
import UIKit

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
        Task { try? await UNUserNotificationCenter.current().setBadgeCount(count) }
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

    init() {
        if let state = EncryptedCache.load(PersistedState.self) {
            accounts = state.accounts
            messages = state.messages
            drafts = state.drafts
        }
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

    func refreshAll() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        for account in accounts {
            await refresh(account: account, silent: true)
        }
        lastRefresh = Date()
        persist()
    }

    func refresh(account: MailAccount, silent: Bool = false) async {
        guard let credential = credential(for: account) else { return }
        let client = IMAPClient()
        do {
            try await client.login(account: account, credential: credential)
            let folders = try await client.listFolders()
            foldersByAccount[account.id] = folders
            let folder = (selectedAccountID == account.id) ? selectedFolder : "INBOX"
            let fetched = try await client.fetchHeaders(account: account, folder: folder)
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
            }
            if account.notifyEnabled, !newOnes.isEmpty, !oldIDs.isEmpty || lastRefresh != nil {
                notify(account: account, messages: newOnes)
            }
            updateBadge()
            persist()
        } catch {
            await client.logout()
            if !silent { errorMessage = "\(account.label)：\(error.localizedDescription)" }
        }
    }

    private func notify(account: MailAccount, messages: [MailMessage]) {
        let content = UNMutableNotificationContent()
        content.title = "\(account.provider.name) · \(account.label)"
        if messages.count == 1, let first = messages.first {
            content.body = "\(first.from)：\(first.subject)"
        } else {
            content.body = "收到 \(messages.count) 封新邮件"
        }
        content.sound = .default
        content.badge = NSNumber(value: totalUnread)
        if UIApplication.shared.applicationState == .active {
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
