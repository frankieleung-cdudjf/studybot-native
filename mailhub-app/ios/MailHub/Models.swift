import Foundation
import SwiftUI

enum Provider: String, Codable, CaseIterable, Identifiable {
    case qq, netease, gmail, icloud, custom
    var id: String { rawValue }
    var name: String {
        switch self {
        case .qq: return "QQ邮箱"
        case .netease: return "网易邮箱"
        case .gmail: return "Gmail"
        case .icloud: return "苹果邮箱"
        case .custom: return "自定义邮箱"
        }
    }
    var icon: String {
        switch self {
        case .qq: return "envelope.fill"
        case .netease: return "envelope.badge.fill"
        case .gmail: return "g.circle.fill"
        case .icloud: return "cloud.fill"
        case .custom: return "at.circle.fill"
        }
    }
    var color: Color {
        switch self {
        case .qq: return .blue
        case .netease: return .red
        case .gmail: return .orange
        case .icloud: return .cyan
        case .custom: return .purple
        }
    }
    var imapHost: String {
        switch self {
        case .qq: return "imap.qq.com"
        case .netease: return "imap.163.com"
        case .gmail: return "imap.gmail.com"
        case .icloud: return "imap.mail.me.com"
        case .custom: return ""
        }
    }
    var smtpHost: String {
        switch self {
        case .qq: return "smtp.qq.com"
        case .netease: return "smtp.163.com"
        case .gmail: return "smtp.gmail.com"
        case .icloud: return "smtp.mail.me.com"
        case .custom: return ""
        }
    }
    var credentialHint: String {
        switch self {
        case .qq: return "在 QQ邮箱网页版「设置 → 账号 → POP3/IMAP/SMTP」开启 IMAP 后生成授权码，填授权码而不是 QQ 密码。"
        case .netease: return "在网易邮箱「设置 → POP3/SMTP/IMAP」开启 IMAP 并生成客户端授权密码，填授权密码而不是登录密码。126 邮箱请把服务器改为 imap.126.com / smtp.126.com。"
        case .gmail: return "在 Google 账号开启两步验证后生成「应用专用密码」，填应用专用密码。Gmail 服务器在大陆网络下可能无法直连。"
        case .icloud: return "在 appleid.apple.com「登录与安全 → App 专用密码」生成专用密码，填专用密码而不是 Apple ID 密码。"
        case .custom: return "填写邮箱服务商提供的 IMAP/SMTP 服务器与授权码。"
        }
    }
}

struct MailAccount: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var provider: Provider
    var email: String
    var displayName: String = ""
    var imapHost: String
    var imapPort: Int = 993
    var smtpHost: String
    var smtpPort: Int = 465
    var notifyEnabled: Bool = true
    var signature: String = ""
    var unreadCount: Int = 0
    var lastSyncAt: Date? = nil
    var lastSyncOK: Bool = false
    var hasCustomAvatar: Bool = false
    var label: String { displayName.isEmpty ? email : displayName }
    var brandLetter: String {
        switch provider {
        case .qq: return "Q"
        case .netease: return "网"
        case .gmail: return "G"
        case .icloud: return "苹"
        case .custom: return String(email.prefix(1)).uppercased()
        }
    }
}

struct Attachment: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var filename: String
    var mimeType: String
    var data: Data
    var sizeText: String {
        let kb = Double(data.count) / 1024.0
        if kb < 1024 { return String(format: "%.0f KB", kb) }
        return String(format: "%.1f MB", kb / 1024.0)
    }
}

struct MailMessage: Codable, Identifiable, Hashable {
    var id: String { "\(accountID.uuidString)-\(folder)-\(uid)" }
    var accountID: UUID
    var folder: String
    var uid: Int
    var from: String
    var fromEmail: String
    var to: String
    var subject: String
    var date: Date
    var preview: String
    var bodyText: String = ""
    var bodyHTML: String = ""
    var isRead: Bool = false
    var isStarred: Bool = false
    var hasAttachment: Bool = false
    var attachments: [Attachment] = []
    var bodyLoaded: Bool = false
    var verificationCode: String? = nil
}

struct MailFolder: Identifiable, Hashable {
    var id: String { name }
    var name: String
    /// IMAP modified UTF-7 解码后的完整路径（原始 name 仍用于 SELECT 等服务器命令）
    var decodedName: String { Self.decodeIMAPUTF7(name) }
    var displayName: String {
        let decoded = decodedName
        // 嵌套路径只显示最后一级，如 其他文件夹/QQ邮件 -> QQ邮件
        let leaf = decoded.split(separator: "/").last.map(String.init) ?? decoded
        let lower = leaf.lowercased()
        if lower == "inbox" { return "收件箱" }
        if lower.contains("sent") || leaf.contains("已发送") || leaf.contains("发件") { return "已发送" }
        if lower.contains("draft") || leaf.contains("草稿") { return "草稿" }
        if lower.contains("trash") || lower.contains("deleted") || leaf.contains("已删除") { return "垃圾箱" }
        if lower.contains("junk") || lower.contains("spam") || leaf.contains("垃圾邮件") { return "垃圾邮件" }
        if lower.contains("archive") || leaf.contains("归档") { return "归档" }
        return leaf
    }
    var icon: String {
        let leaf = decodedName.split(separator: "/").last.map(String.init) ?? decodedName
        let lower = leaf.lowercased()
        if lower == "inbox" { return "tray.fill" }
        if lower.contains("sent") || leaf.contains("已发送") { return "paperplane.fill" }
        if lower.contains("draft") || leaf.contains("草稿") { return "doc.text.fill" }
        if lower.contains("trash") || lower.contains("deleted") || leaf.contains("已删除") { return "trash.fill" }
        if lower.contains("junk") || lower.contains("spam") || leaf.contains("垃圾邮件") { return "exclamationmark.shield.fill" }
        if lower.contains("archive") || leaf.contains("归档") { return "archivebox.fill" }
        return "folder.fill"
    }
    /// RFC 3501 modified UTF-7：&...- 段为 UTF-16BE 的 modified base64（, 代替 /），&- 表示 &
    static func decodeIMAPUTF7(_ input: String) -> String {
        guard input.contains("&") else { return input }
        var result = ""
        var rest = Substring(input)
        while let amp = rest.firstIndex(of: "&") {
            result += rest[..<amp]
            let after = rest[rest.index(after: amp)...]
            if after.hasPrefix("-") {
                result += "&"
                rest = after.dropFirst()
                continue
            }
            guard let dash = after.firstIndex(of: "-") else {
                result += "&" + after
                rest = ""
                break
            }
            let encoded = String(after[..<dash])
            rest = after[after.index(after: dash)...]
            var b64 = encoded.replacingOccurrences(of: ",", with: "/")
            while b64.count % 4 != 0 { b64 += "=" }
            if let data = Data(base64Encoded: b64),
               let decoded = String(data: data, encoding: .utf16BigEndian) {
                result += decoded
            } else {
                result += "&" + encoded + "-"
            }
        }
        result += rest
        return result
    }
}

struct Draft: Codable, Identifiable {
    var id: UUID = UUID()
    var accountID: UUID?
    var to: String = ""
    var cc: String = ""
    var subject: String = ""
    var body: String = ""
    var updatedAt: Date = Date()
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var name: String {
        switch self { case .system: return "跟随系统"; case .light: return "浅色"; case .dark: return "深色" }
    }
    var scheme: ColorScheme? {
        switch self { case .system: return nil; case .light: return .light; case .dark: return .dark }
    }
}
