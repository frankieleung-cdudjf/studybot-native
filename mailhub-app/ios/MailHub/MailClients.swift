import Foundation
import Network

enum MailError: LocalizedError {
    case connection(String)
    case server(String)
    case auth
    var errorDescription: String? {
        switch self {
        case .connection(let s): return "连接失败：\(s)"
        case .server(let s): return "服务器返回：\(s)"
        case .auth: return "登录失败，请检查邮箱地址与授权码（不是登录密码）。"
        }
    }
}

/// TLS 直连邮箱官方服务器。零第三方 SDK、零中转服务器。
final class TLSConnection {
    private var connection: NWConnection?
    private var buffer = Data()
    private let queue = DispatchQueue(label: "mailhub.tls")

    func connect(host: String, port: Int) async throws {
        let params = NWParameters(tls: NWProtocolTLS.Options())
        let conn = NWConnection(host: NWEndpoint.Host(host),
                                port: NWEndpoint.Port(rawValue: UInt16(port)) ?? 993,
                                using: params)
        connection = conn
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            var resumed = false
            conn.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    if !resumed { resumed = true; cont.resume() }
                case .failed(let error):
                    if !resumed { resumed = true; cont.resume(throwing: MailError.connection(error.localizedDescription)) }
                case .waiting(let error):
                    if !resumed { resumed = true; cont.resume(throwing: MailError.connection(error.localizedDescription)) }
                default: break
                }
            }
            conn.start(queue: queue)
        }
    }

    func send(_ text: String) async throws {
        guard let conn = connection else { throw MailError.connection("未连接") }
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            conn.send(content: Data(text.utf8), completion: .contentProcessed { error in
                if let error { cont.resume(throwing: MailError.connection(error.localizedDescription)) }
                else { cont.resume() }
            })
        }
    }

    /// 读取直到 predicate 返回 true 或超时。
    func readUntil(timeout: TimeInterval = 30, predicate: (String) -> Bool) async throws -> String {
        guard let conn = connection else { throw MailError.connection("未连接") }
        let deadline = Date().addingTimeInterval(timeout)
        while true {
            if let text = String(data: buffer, encoding: .utf8) ?? String(data: buffer, encoding: .isoLatin1),
               predicate(text) {
                let result = text
                buffer = Data()
                return result
            }
            if Date() > deadline {
                let text = String(data: buffer, encoding: .utf8) ?? ""
                buffer = Data()
                if text.isEmpty { throw MailError.connection("服务器响应超时") }
                return text
            }
            let chunk: Data = try await withCheckedThrowingContinuation { cont in
                conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, isComplete, error in
                    if let error {
                        cont.resume(throwing: MailError.connection(error.localizedDescription))
                    } else if let data, !data.isEmpty {
                        cont.resume(returning: data)
                    } else if isComplete {
                        cont.resume(throwing: MailError.connection("连接已关闭"))
                    } else {
                        cont.resume(returning: Data())
                    }
                }
            }
            buffer.append(chunk)
        }
    }

    func close() {
        connection?.cancel()
        connection = nil
    }
}

final class IMAPClient {
    private let conn = TLSConnection()
    private var tagCounter = 0
    private func nextTag() -> String { tagCounter += 1; return "A\(tagCounter)" }

    private func quote(_ s: String) -> String {
        "\"" + s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    func login(account: MailAccount, credential: String) async throws {
        try await conn.connect(host: account.imapHost, port: account.imapPort)
        _ = try await conn.readUntil { $0.contains("* OK") }
        let tag = nextTag()
        try await conn.send("\(tag) LOGIN \(quote(account.email)) \(quote(credential))\r\n")
        let resp = try await conn.readUntil { $0.contains("\(tag) OK") || $0.contains("\(tag) NO") || $0.contains("\(tag) BAD") }
        guard resp.contains("\(tag) OK") else { throw MailError.auth }
        // 网易等服务商要求 ID 命令，否则可能拒绝后续操作
        let idTag = nextTag()
        try? await conn.send("\(idTag) ID (\"name\" \"MailHub\" \"version\" \"1.0\")\r\n")
        _ = try? await conn.readUntil(timeout: 5) { $0.contains("\(idTag) ") }
    }

    /// IDLE 等待新邮件：返回 true 表示服务器报告变化。超时/不支持返回 false，由轮询兜底。
    func idleOnce(account: MailAccount, credential: String, seconds: TimeInterval) async -> Bool {
        do {
            try await login(account: account, credential: credential)
            _ = try await select(folder: "INBOX")
            let tag = nextTag()
            try await conn.send("\(tag) IDLE\r\n")
            let greeting = try await conn.readUntil(timeout: 10) { $0.contains("+ idling") || $0.contains("\(tag) BAD") || $0.contains("\(tag) NO") }
            guard greeting.contains("+") else { await logout(); return false }
            var changed = false
            do {
                let resp = try await conn.readUntil(timeout: seconds) {
                    $0.contains("EXISTS") || $0.contains("RECENT") || $0.contains("EXPUNGE")
                }
                changed = resp.contains("EXISTS") || resp.contains("RECENT") || resp.contains("EXPUNGE")
            } catch { changed = false }
            try? await conn.send("DONE\r\n")
            _ = try? await conn.readUntil(timeout: 5) { $0.contains("\(tag) OK") }
            await logout()
            return changed
        } catch {
            conn.close()
            return false
        }
    }

    func logout() async {
        let tag = nextTag()
        try? await conn.send("\(tag) LOGOUT\r\n")
        conn.close()
    }

    private func command(_ cmd: String, timeout: TimeInterval = 30) async throws -> String {
        let tag = nextTag()
        try await conn.send("\(tag) \(cmd)\r\n")
        let resp = try await conn.readUntil(timeout: timeout) {
            $0.contains("\(tag) OK") || $0.contains("\(tag) NO") || $0.contains("\(tag) BAD")
        }
        if resp.contains("\(tag) NO") || resp.contains("\(tag) BAD") {
            let line = resp.components(separatedBy: "\r\n").last(where: { $0.contains(tag) }) ?? ""
            throw MailError.server(line)
        }
        return resp
    }

    func listFolders() async throws -> [MailFolder] {
        let resp = try await command("LIST \"\" \"*\"")
        var folders: [MailFolder] = []
        for line in resp.components(separatedBy: "\r\n") where line.hasPrefix("* LIST") {
            // * LIST (\HasNoChildren) "/" "INBOX"
            let quoted = line.components(separatedBy: "\"").filter { !$0.isEmpty }
            if let name = quoted.last, name.count > 1 || name == "INBOX" {
                if !folders.contains(where: { $0.name == name }) {
                    folders.append(MailFolder(name: name))
                }
            }
        }
        if folders.isEmpty { folders = [MailFolder(name: "INBOX")] }
        // INBOX 置顶
        folders.sort { a, b in
            if a.name.uppercased() == "INBOX" { return true }
            if b.name.uppercased() == "INBOX" { return false }
            return a.displayName < b.displayName
        }
        return folders
    }

    func select(folder: String) async throws -> Int {
        let resp = try await command("SELECT \(quote(folder))")
        for line in resp.components(separatedBy: "\r\n") where line.contains("EXISTS") {
            let nums = line.components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap { Int($0) }
            if let n = nums.first { return n }
        }
        return 0
    }

    func unseenCount(folder: String) async throws -> Int {
        _ = try await select(folder: folder)
        let resp = try await command("SEARCH UNSEEN")
        for line in resp.components(separatedBy: "\r\n") where line.hasPrefix("* SEARCH") {
            let ids = line.dropFirst(8).split(separator: " ").compactMap { Int($0) }
            return ids.count
        }
        return 0
    }

    /// 拉取最近 limit 封邮件头（含预览片段）。
    func fetchHeaders(account: MailAccount, folder: String, limit: Int = 50) async throws -> [MailMessage] {
        let total = try await select(folder: folder)
        guard total > 0 else { return [] }
        let start = max(1, total - limit + 1)
        let resp = try await command(
            "FETCH \(start):\(total) (UID FLAGS INTERNALDATE BODYSTRUCTURE BODY.PEEK[HEADER.FIELDS (FROM TO SUBJECT DATE CONTENT-TYPE CONTENT-TRANSFER-ENCODING)] BODY.PEEK[TEXT]<0.6000>)",
            timeout: 60)
        return parseFetch(resp, account: account, folder: folder)
    }

    func search(account: MailAccount, folder: String, keyword: String, limit: Int = 50) async throws -> [MailMessage] {
        _ = try await select(folder: folder)
        let escaped = keyword.replacingOccurrences(of: "\"", with: "")
        let resp = try await command("SEARCH OR OR SUBJECT \"\(escaped)\" FROM \"\(escaped)\" BODY \"\(escaped)\"", timeout: 60)
        var seqs: [Int] = []
        for line in resp.components(separatedBy: "\r\n") where line.hasPrefix("* SEARCH") {
            seqs = line.dropFirst(8).split(separator: " ").compactMap { Int($0) }
        }
        let picked = Array(seqs.suffix(limit))
        guard !picked.isEmpty else { return [] }
        let list = picked.map(String.init).joined(separator: ",")
        let fetchResp = try await command(
            "FETCH \(list) (UID FLAGS INTERNALDATE BODYSTRUCTURE BODY.PEEK[HEADER.FIELDS (FROM TO SUBJECT DATE CONTENT-TYPE CONTENT-TRANSFER-ENCODING)] BODY.PEEK[TEXT]<0.6000>)",
            timeout: 60)
        return parseFetch(fetchResp, account: account, folder: folder)
    }

    /// 提取 IMAP literal：标记后 {n}\r\n 的 n 字节原文，避免把正文分部头当邮件头解析
    private func literal(after marker: String, in block: String) -> String? {
        guard let markerRange = block.range(of: marker) else { return nil }
        let tail = String(block[markerRange.upperBound...])
        guard let brace = tail.range(of: "\\{(\\d+)\\}\\r\\n", options: .regularExpression),
              let count = Int(tail[brace].filter { $0.isNumber }) else { return nil }
        let bytes = Array(String(tail[brace.upperBound...]).utf8)
        return String(bytes: Array(bytes.prefix(count)), encoding: .utf8)
            ?? String(bytes: Array(bytes.prefix(count)), encoding: .isoLatin1)
    }

    private func parseFetch(_ resp: String, account: MailAccount, folder: String) -> [MailMessage] {
        var messages: [MailMessage] = []
        let pattern = "\\* (\\d+) FETCH \\(UID (\\d+) FLAGS \\(([^)]*)\\)"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = resp as NSString
        let matches = regex.matches(in: resp, range: NSRange(location: 0, length: ns.length))
        for (index, m) in matches.enumerated() {
            let uid = Int(ns.substring(with: m.range(at: 2))) ?? 0
            let flags = ns.substring(with: m.range(at: 3))
            let blockStart = m.range.location
            let blockEnd = index + 1 < matches.count ? matches[index + 1].range.location : ns.length
            let block = ns.substring(with: NSRange(location: blockStart, length: blockEnd - blockStart))
            // 只解析 HEADER.FIELDS literal 内的邮件头，正文分部头绝不覆盖
            var headers: [String: String] = [:]
            var currentKey: String?
            let headerText = literal(after: "BODY[HEADER.FIELDS", in: block) ?? ""
            for line in headerText.components(separatedBy: "\r\n") {
                if line.hasPrefix(" ") || line.hasPrefix("\t"), let key = currentKey {
                    headers[key, default: ""] += " " + line.trimmingCharacters(in: .whitespaces)
                } else if let colon = line.firstIndex(of: ":"),
                          ["from", "to", "subject", "date", "content-type", "content-transfer-encoding"].contains(String(line[..<colon]).lowercased()) {
                    let key = String(line[..<colon]).lowercased()
                    headers[key] = String(line[line.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
                    currentKey = key
                }
            }
            var (fromName, fromEmail) = MIME.parseAddress(headers["from"] ?? "")
            if fromEmail.lowercased().hasSuffix("@github.com")
                || fromEmail.lowercased().contains(".github.com") {
                fromName = "GitHub"
            }
            var preview = ""
            if let bodyText = literal(after: "BODY[TEXT]", in: block) {
                preview = MIME.cleanPreview(rawText: bodyText,
                                            contentType: headers["content-type"] ?? "",
                                            transferEncoding: headers["content-transfer-encoding"] ?? "")
            }
            var mailDate = MIME.parseDate(headers["date"] ?? "")
            if mailDate == .distantPast, let r = block.range(of: "INTERNALDATE \"") {
                let rest = String(block[r.upperBound...])
                if let end = rest.firstIndex(of: "\"") {
                    mailDate = MIME.parseInternalDate(String(rest[..<end]))
                }
            }
            let subject = MIME.decodeHeader(headers["subject"] ?? "(无主题)")
            var message = MailMessage(
                accountID: account.id,
                folder: folder,
                uid: uid,
                from: fromName,
                fromEmail: fromEmail,
                to: MIME.decodeHeader(headers["to"] ?? ""),
                subject: subject,
                date: mailDate,
                preview: preview,
                isRead: flags.contains("\\Seen"),
                isStarred: flags.contains("\\Flagged"),
                hasAttachment: block.lowercased().contains("\"attachment\"")
            )
            message.verificationCode = MIME.verificationCode(
                subject: subject,
                body: preview + " " + (literal(after: "BODY[TEXT]", in: block) ?? ""))
            messages.append(message)
        }
        return messages.sorted { $0.date > $1.date }
    }

    func fetchBody(account: MailAccount, folder: String, uid: Int) async throws -> MIME.ParsedBody {
        _ = try await select(folder: folder)
        let resp = try await command("UID FETCH \(uid) (BODY.PEEK[])", timeout: 90)
        // 提取 literal {n}\r\n<raw>
        guard let braceRange = resp.range(of: "\\{\\d+\\}\r\n", options: .regularExpression) else {
            throw MailError.server("正文读取失败")
        }
        var raw = String(resp[braceRange.upperBound...])
        // 去掉尾部 ) 与 tagged OK
        if let tail = raw.range(of: "\r\n)\r\n") {
            raw = String(raw[..<tail.lowerBound])
        }
        return MIME.parse(raw: raw)
    }

    func setFlag(folder: String, uid: Int, flag: String, add: Bool) async throws {
        _ = try await select(folder: folder)
        _ = try await command("UID STORE \(uid) \(add ? "+" : "-")FLAGS (\(flag))")
    }

    func delete(folder: String, uid: Int) async throws {
        _ = try await select(folder: folder)
        _ = try await command("UID STORE \(uid) +FLAGS (\\Deleted)")
        _ = try await command("EXPUNGE")
    }

    func move(folder: String, uid: Int, to destination: String) async throws {
        _ = try await select(folder: folder)
        do {
            _ = try await command("UID MOVE \(uid) \(quote(destination))")
        } catch {
            _ = try await command("UID COPY \(uid) \(quote(destination))")
            try await delete(folder: folder, uid: uid)
        }
    }
}

final class SMTPClient {
    private let conn = TLSConnection()

    func send(account: MailAccount, credential: String, to: [String], cc: [String],
              subject: String, body: String, attachments: [Attachment]) async throws {
        try await conn.connect(host: account.smtpHost, port: account.smtpPort)
        _ = try await conn.readUntil { $0.hasPrefix("220") }
        func step(_ cmd: String, expect: String) async throws -> String {
            try await conn.send(cmd + "\r\n")
            let resp = try await conn.readUntil { text in
                text.components(separatedBy: "\r\n").contains(where: { $0.hasPrefix(expect) || $0.hasPrefix("5") || $0.hasPrefix("4") })
            }
            let last = resp.components(separatedBy: "\r\n").filter { !$0.isEmpty }.last ?? ""
            guard last.hasPrefix(expect) else { throw MailError.server(last) }
            return resp
        }
        _ = try await step("EHLO mailhub.local", expect: "250")
        _ = try await step("AUTH LOGIN", expect: "334")
        _ = try await step(Data(account.email.utf8).base64EncodedString(), expect: "334")
        do {
            _ = try await step(Data(credential.utf8).base64EncodedString(), expect: "235")
        } catch {
            throw MailError.auth
        }
        _ = try await step("MAIL FROM:<\(account.email)>", expect: "250")
        for recipient in to + cc {
            _ = try await step("RCPT TO:<\(recipient)>", expect: "250")
        }
        _ = try await step("DATA", expect: "354")
        let message = buildMessage(account: account, to: to, cc: cc, subject: subject, body: body, attachments: attachments)
        try await conn.send(message + "\r\n.\r\n")
        let resp = try await conn.readUntil { $0.contains("250") || $0.hasPrefix("5") }
        guard resp.contains("250") else { throw MailError.server(resp) }
        try? await conn.send("QUIT\r\n")
        conn.close()
    }

    private func buildMessage(account: MailAccount, to: [String], cc: [String],
                              subject: String, body: String, attachments: [Attachment]) -> String {
        let boundary = "MailHub-\(UUID().uuidString)"
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateFormatter.dateFormat = "EEE, d MMM yyyy HH:mm:ss Z"
        var lines: [String] = []
        let fromName = account.displayName.isEmpty ? account.email : account.displayName
        lines.append("From: \(encodeWord(fromName)) <\(account.email)>")
        lines.append("To: \(to.joined(separator: ", "))")
        if !cc.isEmpty { lines.append("Cc: \(cc.joined(separator: ", "))") }
        lines.append("Subject: \(encodeWord(subject))")
        lines.append("Date: \(dateFormatter.string(from: Date()))")
        lines.append("MIME-Version: 1.0")
        let fullBody = account.signature.isEmpty ? body : body + "\n\n--\n" + account.signature
        if attachments.isEmpty {
            lines.append("Content-Type: text/plain; charset=utf-8")
            lines.append("Content-Transfer-Encoding: base64")
            lines.append("")
            lines.append(Data(fullBody.utf8).base64EncodedString(options: [.lineLength76Characters, .endLineWithCarriageReturn]))
        } else {
            lines.append("Content-Type: multipart/mixed; boundary=\"\(boundary)\"")
            lines.append("")
            lines.append("--\(boundary)")
            lines.append("Content-Type: text/plain; charset=utf-8")
            lines.append("Content-Transfer-Encoding: base64")
            lines.append("")
            lines.append(Data(fullBody.utf8).base64EncodedString(options: [.lineLength76Characters, .endLineWithCarriageReturn]))
            for att in attachments {
                lines.append("--\(boundary)")
                lines.append("Content-Type: \(att.mimeType); name=\"\(att.filename)\"")
                lines.append("Content-Disposition: attachment; filename=\"\(att.filename)\"")
                lines.append("Content-Transfer-Encoding: base64")
                lines.append("")
                lines.append(att.data.base64EncodedString(options: [.lineLength76Characters, .endLineWithCarriageReturn]))
            }
            lines.append("--\(boundary)--")
        }
        return lines.joined(separator: "\r\n")
    }

    private func encodeWord(_ text: String) -> String {
        if text.allSatisfy({ $0.isASCII }) { return text }
        return "=?UTF-8?B?\(Data(text.utf8).base64EncodedString())?="
    }
}
