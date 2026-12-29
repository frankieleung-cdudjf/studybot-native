import SwiftUI
import UserNotifications
import AppKit

final class MacNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound, .badge]
    }
}

@main
struct MailXMacApp: App {
    private let notificationDelegate = MacNotificationDelegate()
    @StateObject private var store = MailStore()
    @State private var selection: Set<String> = []
    @State private var composeDraft: Draft? = nil
    @State private var showAddAccount = false
    @State private var searchFocusToken = 0
    @AppStorage("appearanceMode") private var appearanceRaw = AppearanceMode.system.rawValue

    init() {
        UNUserNotificationCenter.current().delegate = notificationDelegate
    }

    private var selectedMessage: MailMessage? {
        guard let id = selection.first else { return nil }
        return store.messages.first { $0.id == id }
    }

    var body: some Scene {
        WindowGroup("MailX") {
            MacContentView(selection: $selection, composeDraft: $composeDraft,
                           showAddAccount: $showAddAccount, searchFocusToken: searchFocusToken)
                .environmentObject(store)
                .preferredColorScheme(AppearanceMode(rawValue: appearanceRaw)?.scheme)
                .frame(minWidth: 980, minHeight: 620)
        }
        .defaultSize(width: 1280, height: 800)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("写邮件") { composeDraft = Draft(accountID: store.selectedAccountID ?? store.accounts.first?.id) }
                    .keyboardShortcut("n", modifiers: .command)
                Button("添加邮箱账号") { showAddAccount = true }
                    .keyboardShortcut("n", modifiers: [.command, .shift])
            }
            CommandMenu("邮件") {
                Button("刷新") { Task { await store.refreshAll() } }
                    .keyboardShortcut("r", modifiers: [.command, .shift])
                Divider()
                Button("回复") { reply(all: false) }
                    .keyboardShortcut("r", modifiers: .command)
                    .disabled(selectedMessage == nil)
                Button("全部回复") { reply(all: true) }
                    .keyboardShortcut("r", modifiers: [.command, .option])
                    .disabled(selectedMessage == nil)
                Button("转发") { forward() }
                    .keyboardShortcut("f", modifiers: [.command, .shift])
                    .disabled(selectedMessage == nil)
                Divider()
                Button(selectedMessage?.isRead == true ? "标为未读" : "标为已读") {
                    if let m = selectedMessage { Task { await store.markRead(m, read: !m.isRead) } }
                }
                .keyboardShortcut("u", modifiers: [.command, .shift])
                .disabled(selectedMessage == nil)
                Button(selectedMessage?.isStarred == true ? "取消星标" : "星标") {
                    if let m = selectedMessage { Task { await store.toggleStar(m) } }
                }
                .keyboardShortcut("l", modifiers: [.command, .shift])
                .disabled(selectedMessage == nil)
                Button("删除") { deleteSelected() }
                    .keyboardShortcut(.delete, modifiers: .command)
                    .disabled(selection.isEmpty)
                Button("预览附件") { previewAttachment() }
                    .keyboardShortcut(.space, modifiers: [])
                    .disabled(selectedMessage?.attachments.isEmpty ?? true)
                Divider()
                Button("搜索邮件") { searchFocusToken += 1 }
                    .keyboardShortcut("f", modifiers: .command)
            }
            CommandMenu("账号") {
                Button("统一收件箱") { store.selectedAccountID = nil; store.selectedFolder = "INBOX" }
                    .keyboardShortcut("0", modifiers: .command)
                ForEach(Array(store.accounts.prefix(4).enumerated()), id: \.element.id) { idx, account in
                    Button(account.label) {
                        store.selectedAccountID = account.id
                        store.selectedFolder = "INBOX"
                    }
                    .keyboardShortcut(KeyEquivalent(Character("\(idx + 1)")), modifiers: .command)
                }
            }
        }

        Settings {
            MacSettingsView()
                .environmentObject(store)
                .preferredColorScheme(AppearanceMode(rawValue: appearanceRaw)?.scheme)
                .frame(width: 560, height: 520)
        }
    }

    private func reply(all: Bool) {
        guard let m = selectedMessage else { return }
        var cc = ""
        if all {
            let others = m.to.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty && !$0.localizedCaseInsensitiveContains(m.fromEmail) }
            cc = others.joined(separator: ", ")
        }
        composeDraft = Draft(accountID: m.accountID, to: m.fromEmail, cc: cc,
                             subject: m.subject.hasPrefix("Re:") ? m.subject : "Re: \(m.subject)",
                             body: "\n\n--- 原邮件 ---\n\(m.bodyText)")
    }

    private func forward() {
        guard let m = selectedMessage else { return }
        composeDraft = Draft(accountID: m.accountID,
                             subject: "Fwd: \(m.subject)",
                             body: "\n\n--- 转发邮件 ---\n发件人：\(m.from) <\(m.fromEmail)>\n\(m.bodyText)")
    }

    private func deleteSelected() {
        let targets = store.messages.filter { selection.contains($0.id) }
        selection.removeAll()
        Task { await store.deleteAll(targets) }
    }

    private func previewAttachment() {
        guard let att = selectedMessage?.attachments.first else { return }
        AttachmentHelper.preview(att)
    }
}

enum AttachmentHelper {
    static func tempURL(_ att: Attachment) -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("MailX", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent(att.filename)
        try? att.data.write(to: url)
        return url
    }
    static func preview(_ att: Attachment) {
        NSWorkspace.shared.open(tempURL(att))
    }
    static func save(_ att: Attachment) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = att.filename
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? att.data.write(to: url)
        }
    }
}

func copyToPasteboard(_ text: String) {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(text, forType: .string)
}
