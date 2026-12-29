import SwiftUI
import WebKit
import UniformTypeIdentifiers
import UserNotifications

struct MacHTMLView: NSViewRepresentable {
    let html: String
    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        let view = WKWebView(frame: .zero, configuration: config)
        view.setValue(false, forKey: "drawsBackground")
        return view
    }
    func updateNSView(_ view: WKWebView, context: Context) {
        guard context.coordinator.lastHTML != html else { return }
        context.coordinator.lastHTML = html
        let wrapped = """
        <html><head><meta charset="utf-8">
        <style>
        :root{color-scheme:light dark}
        body{font-family:-apple-system;font-size:15px;line-height:1.65;color:CanvasText;background:transparent;word-break:break-word;margin:0;padding:4px}
        img{max-width:100%!important;height:auto!important}
        table{max-width:100%!important;border-collapse:collapse}
        pre{white-space:pre-wrap;word-break:break-word}
        a{color:#0a84ff}
        </style></head><body>\(html)</body></html>
        """
        view.loadHTMLString(wrapped, baseURL: nil)
    }
    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator { var lastHTML = "" }
}

struct MacDetailView: View {
    @EnvironmentObject var store: MailStore
    @State var message: MailMessage
    @Binding var composeDraft: Draft?
    @State private var loading = true
    @State private var showTranslation = false
    @State private var copied = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(message.subject.isEmpty ? "（无主题）" : message.subject)
                    .font(.title2.bold()).textSelection(.enabled)
                HStack(spacing: 10) {
                    SenderAvatar(message: message, size: 44)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(message.from).font(.headline).lineLimit(1)
                        Text(message.fromEmail).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Text(message.date.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Text("收件人：\(message.to)").font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                if let code = message.verificationCode {
                    Button { copyToPasteboard(code); copied = true } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("验证码").font(.caption).foregroundStyle(.secondary)
                                Text(code).font(.title.bold().monospaced()).foregroundStyle(.orange)
                            }
                            Spacer()
                            Label(copied ? "已复制" : "复制", systemImage: copied ? "checkmark" : "doc.on.doc")
                                .font(.headline)
                        }
                        .padding()
                        .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }.buttonStyle(.plain)
                }
                Divider()
                if !loading, let summary = humanSummary {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("摘要", systemImage: "text.quote").font(.subheadline.bold()).foregroundStyle(.cyan)
                        Text(summary).font(.subheadline).textSelection(.enabled)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                if loading {
                    HStack { Spacer(); ProgressView("正在读取正文…"); Spacer() }.padding(.vertical, 50)
                } else if showTranslation {
                    let source = message.bodyText.isEmpty ? MIME.stripHTML(message.bodyHTML) : message.bodyText
                    let result = LocalTranslate.translateToChinese(source)
                    Text(result.text.isEmpty ? "（无正文）" : result.text)
                        .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                    Text("本机翻译 · 覆盖约 \(Int(result.coverage * 100))% · 正文未上传")
                        .font(.caption2).foregroundStyle(.secondary)
                } else if !message.bodyHTML.isEmpty {
                    MacHTMLView(html: message.bodyHTML).frame(minHeight: 520)
                } else {
                    Text(message.bodyText.isEmpty ? "（无正文）" : message.bodyText)
                        .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                }
                if !loading && !message.attachments.isEmpty {
                    Divider()
                    Text("附件 \(message.attachments.count) 个").font(.headline)
                    ForEach(message.attachments) { att in
                        HStack {
                            Image(systemName: "doc.fill").foregroundStyle(.cyan)
                            VStack(alignment: .leading) {
                                Text(att.filename).lineLimit(1)
                                Text(att.sizeText).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("预览") { AttachmentHelper.preview(att) }
                            Button("保存") { AttachmentHelper.save(att) }
                        }
                        .padding(10)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }
            .padding(22)
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button { reply(all: false) } label: { Image(systemName: "arrowshape.turn.up.left") }.help("回复 ⌘R")
                Button { reply(all: true) } label: { Image(systemName: "arrowshape.turn.up.left.2") }.help("全部回复")
                Button { forward() } label: { Image(systemName: "arrowshape.turn.up.right") }.help("转发")
                Button { Task { await store.toggleStar(message); message.isStarred.toggle() } } label: {
                    Image(systemName: message.isStarred ? "star.fill" : "star")
                }.help("星标")
                Button { showTranslation.toggle() } label: { Image(systemName: "character.bubble") }
                    .help(showTranslation ? "查看原文" : "本机翻译")
                Button(role: .destructive) { Task { await store.delete(message) } } label: {
                    Image(systemName: "trash")
                }.help("删除 ⌘⌫")
            }
        }
        .task {
            message = await store.loadBody(message)
            loading = false
        }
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

    private func reply(all: Bool) {
        var cc = ""
        if all {
            cc = message.to.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty && !$0.localizedCaseInsensitiveContains(message.fromEmail) }
                .joined(separator: ", ")
        }
        composeDraft = Draft(accountID: message.accountID, to: message.fromEmail, cc: cc,
                             subject: message.subject.hasPrefix("Re:") ? message.subject : "Re: \(message.subject)",
                             body: "\n\n--- 原邮件 ---\n\(message.bodyText)")
    }
    private func forward() {
        composeDraft = Draft(accountID: message.accountID,
                             subject: "Fwd: \(message.subject)",
                             body: "\n\n--- 转发邮件 ---\n发件人：\(message.from) <\(message.fromEmail)>\n\(message.bodyText)")
    }
}

struct MacComposeView: View {
    @EnvironmentObject var store: MailStore
    @Environment(\.dismiss) private var dismiss
    @State var draft: Draft
    @State private var attachments: [Attachment] = []
    @State private var sending = false
    @State private var showFileImporter = false
    @State private var dropTargeted = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("取消") { dismiss() }
                Spacer()
                Text("写邮件").font(.headline)
                Spacer()
                Button("存草稿") { store.saveDraft(draft); dismiss() }
                Button(sending ? "发送中…" : "发送") { send() }
                    .buttonStyle(.borderedProminent)
                    .disabled(sending || draft.to.trimmingCharacters(in: .whitespaces).isEmpty || draft.accountID == nil)
                    .keyboardShortcut(.return, modifiers: .command)
            }.padding(14)
            Divider()
            Form {
                Picker("发件账号", selection: $draft.accountID) {
                    ForEach(store.accounts) { account in
                        Text(account.label).tag(Optional(account.id))
                    }
                }
                TextField("收件人（多个用逗号分隔）", text: $draft.to)
                TextField("抄送", text: $draft.cc)
                TextField("主题", text: $draft.subject)
            }.formStyle(.grouped).frame(height: 190)
            TextEditor(text: $draft.body)
                .font(.body)
                .padding(10)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(dropTargeted ? Color.accentColor : Color.secondary.opacity(0.25)))
                .padding(.horizontal, 14)
                .onDrop(of: [.fileURL], isTargeted: $dropTargeted) { providers in
                    loadDropped(providers); return true
                }
            if !attachments.isEmpty {
                ScrollView(.horizontal) {
                    HStack {
                        ForEach(attachments) { att in
                            HStack(spacing: 6) {
                                Image(systemName: "paperclip")
                                Text(att.filename).lineLimit(1)
                                Text(att.sizeText).foregroundStyle(.secondary)
                                Button { attachments.removeAll { $0.id == att.id } } label: {
                                    Image(systemName: "xmark.circle.fill")
                                }.buttonStyle(.plain)
                            }
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(.ultraThinMaterial, in: Capsule())
                        }
                    }.padding(.horizontal, 14)
                }.frame(height: 42)
            }
            HStack {
                Button { showFileImporter = true } label: { Label("添加附件", systemImage: "paperclip") }
                Text("也可把文件拖到正文区").font(.caption).foregroundStyle(.secondary)
                Spacer()
            }.padding(14)
        }
        .frame(width: 720, height: 620)
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.item], allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { urls.forEach { addAttachment(url: $0) } }
        }
        .onAppear {
            if draft.accountID == nil { draft.accountID = store.accounts.first?.id }
            if let id = draft.accountID, let acc = store.accounts.first(where: { $0.id == id }),
               !acc.signature.isEmpty, draft.body.isEmpty {
                draft.body = "\n\n\(acc.signature)"
            }
        }
    }

    private func loadDropped(_ providers: [NSItemProvider]) {
        for provider in providers {
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                if let url { Task { @MainActor in addAttachment(url: url) } }
            }
        }
    }
    private func addAttachment(url: URL) {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { return }
        let mime = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
        attachments.append(Attachment(filename: url.lastPathComponent, mimeType: mime, data: data))
    }
    private func send() {
        guard let id = draft.accountID, let account = store.accounts.first(where: { $0.id == id }) else { return }
        sending = true
        Task {
            do {
                let to = draft.to.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                let cc = draft.cc.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                try await store.send(account: account, to: to, cc: cc, subject: draft.subject,
                                     body: draft.body, attachments: attachments)
                store.deleteDraft(draft)
                dismiss()
            } catch {
                store.errorMessage = error.localizedDescription
            }
            sending = false
        }
    }
}

struct MacAddAccountView: View {
    @EnvironmentObject var store: MailStore
    @Environment(\.dismiss) private var dismiss
    @State private var provider: Provider = .qq
    @State private var email = ""
    @State private var credential = ""
    @State private var displayName = ""
    @State private var imapHost = Provider.qq.imapHost
    @State private var smtpHost = Provider.qq.smtpHost
    @State private var adding = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("取消") { dismiss() }
                Spacer(); Text("添加邮箱账号").font(.headline); Spacer()
                Button(adding ? "验证中…" : "添加") { add() }
                    .buttonStyle(.borderedProminent)
                    .disabled(adding || email.isEmpty || credential.isEmpty)
            }.padding(14)
            Divider()
            Form {
                Picker("邮箱类型", selection: $provider) {
                    ForEach(Provider.allCases) { p in Text(p.name).tag(p) }
                }
                .onChange(of: provider) { _, newValue in
                    imapHost = newValue.imapHost; smtpHost = newValue.smtpHost
                }
                TextField("邮箱地址", text: $email)
                SecureField("授权码 / 应用专用密码", text: $credential)
                TextField("显示名称（可选）", text: $displayName)
                TextField("IMAP 服务器", text: $imapHost)
                TextField("SMTP 服务器", text: $smtpHost)
                Text(provider.credentialHint).font(.caption).foregroundStyle(.secondary)
                Text("凭据只存本机 Keychain，直连邮箱官方服务器，不经过任何中转。")
                    .font(.caption).foregroundStyle(.secondary)
            }.formStyle(.grouped)
        }
        .frame(width: 520, height: 520)
    }

    private func add() {
        adding = true
        let account = MailAccount(provider: provider,
                                  email: email.trimmingCharacters(in: .whitespaces),
                                  displayName: displayName.trimmingCharacters(in: .whitespaces),
                                  imapHost: imapHost.trimmingCharacters(in: .whitespaces),
                                  smtpHost: smtpHost.trimmingCharacters(in: .whitespaces))
        Task {
            do {
                try await store.addAccount(account, credential: credential)
                dismiss()
            } catch {
                store.errorMessage = error.localizedDescription
            }
            adding = false
        }
    }
}

struct MacSettingsView: View {
    @EnvironmentObject var store: MailStore
    @AppStorage("appearanceMode") private var appearanceRaw = AppearanceMode.system.rawValue
    @AppStorage("lockEnabled") private var lockEnabled = false
    @AppStorage("notifyPreview") private var notifyPreview = true
    @State private var avatarTarget: MailAccount? = nil
    @State private var showAvatarImporter = false
    @State private var notificationStatus = "检查中…"

    var body: some View {
        Form {
            Section("外观") {
                Picker("外观", selection: $appearanceRaw) {
                    ForEach(AppearanceMode.allCases) { mode in Text(mode.name).tag(mode.rawValue) }
                }.pickerStyle(.segmented)
            }
            Section("隐私与安全") {
                Toggle("Touch ID / 密码锁定", isOn: $lockEnabled)
                Text("凭据只存 Keychain，邮件缓存本机 AES-GCM 加密，零第三方统计、无自建服务器，只直连邮箱官方服务器。翻译在本机完成，正文不上传。")
                    .font(.caption).foregroundStyle(.secondary)
                Button("清除本机邮件缓存", role: .destructive) {
                    store.messages.removeAll()
                    EncryptedCache.wipe()
                    store.persist()
                }
            }
            Section("新邮件通知") {
                HStack { Text("通知状态"); Spacer(); Text(notificationStatus).foregroundStyle(.secondary) }
                Toggle("通知显示主要内容（验证码直接显示）", isOn: $notifyPreview)
                Button("发送测试通知") { store.sendTestNotification() }
                Text("Mac 版用 IMAP IDLE 长连接加每分钟轮询，App 开着时分钟级提醒；完全退出后不查信。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("邮箱账号") {
                if store.accounts.isEmpty { Text("还没有账号").foregroundStyle(.secondary) }
                ForEach(store.accounts) { account in
                    HStack(spacing: 10) {
                        Button {
                            avatarTarget = account; showAvatarImporter = true
                        } label: {
                            ZStack(alignment: .bottomTrailing) {
                                AccountAvatar(account: account, size: 40)
                                Image(systemName: "camera.circle.fill")
                                    .foregroundStyle(.white, .blue).font(.caption)
                            }
                        }.buttonStyle(.plain).help("更换头像（只存本机）")
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(account.provider.name) · \(account.label)").lineLimit(1)
                            Text(account.lastSyncAt.map { "上次同步 \($0.formatted(date: .abbreviated, time: .shortened))" } ?? "尚未同步")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Toggle("通知", isOn: Binding(
                            get: { store.accounts.first(where: { $0.id == account.id })?.notifyEnabled ?? true },
                            set: { value in
                                if let idx = store.accounts.firstIndex(where: { $0.id == account.id }) {
                                    store.accounts[idx].notifyEnabled = value; store.persist()
                                }
                            })).labelsHidden()
                        if account.hasCustomAvatar {
                            Button("恢复默认头像") { store.removeCustomAvatar(for: account) }.font(.caption)
                        }
                        Button("移除", role: .destructive) { store.removeAccount(account) }
                    }
                }
            }
            Section("关于") {
                HStack { Text("MailX macOS"); Spacer(); Text("1.4.2").foregroundStyle(.secondary) }
            }
        }
        .formStyle(.grouped)
        .fileImporter(isPresented: $showAvatarImporter, allowedContentTypes: [.image], allowsMultipleSelection: false) { result in
            guard let account = avatarTarget, case .success(let urls) = result, let url = urls.first else { return }
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }
            if let data = try? Data(contentsOf: url) { store.setCustomAvatarData(data, for: account) }
        }
        .task {
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            switch settings.authorizationStatus {
            case .authorized, .provisional: notificationStatus = "已开启"
            case .denied: notificationStatus = "已关闭（去系统设置开启）"
            case .notDetermined: notificationStatus = "未申请"
            default: notificationStatus = "未知"
            }
        }
    }
}
