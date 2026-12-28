import Foundation

enum MIME {
    static func decodeHeader(_ raw: String) -> String {
        var result = raw
        // RFC2047 encoded-word: =?charset?B/Q?text?=
        let pattern = "=\\?([^?]+)\\?([BbQq])\\?([^?]*)\\?="
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return raw }
        let ns = result as NSString
        let matches = regex.matches(in: result, range: NSRange(location: 0, length: ns.length)).reversed()
        for m in matches {
            let charset = ns.substring(with: m.range(at: 1)).lowercased()
            let encoding = ns.substring(with: m.range(at: 2)).uppercased()
            let payload = ns.substring(with: m.range(at: 3))
            var data: Data?
            if encoding == "B" {
                data = Data(base64Encoded: payload)
            } else {
                data = decodeQuotedPrintable(payload.replacingOccurrences(of: "_", with: " "))
            }
            if let data, let text = string(from: data, charset: charset) {
                result = (result as NSString).replacingCharacters(in: m.range, with: text)
            }
        }
        return cleanHeaderText(result)
    }

    /// 清理编码软换行造成的空格：CJK 字符之间的空格去掉，多空格合并。
    static func cleanHeaderText(_ raw: String) -> String {
        var s = raw.replacingOccurrences(of: "\r", with: " ").replacingOccurrences(of: "\n", with: " ")
        s = s.replacingOccurrences(of: "([\\u4e00-\\u9fff])\\s+([\\u4e00-\\u9fff])", with: "$1$2", options: .regularExpression)
        s = s.replacingOccurrences(of: "\\s{2,}", with: " ", options: .regularExpression)
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// IMAP modified UTF-7 文件夹名解码。
    static func decodeModifiedUTF7(_ raw: String) -> String {
        var result = ""
        var rest = Substring(raw)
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
            var b64 = String(after[..<dash]).replacingOccurrences(of: ",", with: "/")
            while b64.count % 4 != 0 { b64 += "=" }
            if let data = Data(base64Encoded: b64),
               let text = String(data: data, encoding: .utf16BigEndian) {
                result += text
            } else {
                result += "&" + String(after[...dash])
            }
            rest = after[after.index(after: dash)...]
        }
        result += rest
        return result
    }

    /// 从 BODY[TEXT] 原始片段提取干净纯文本摘要：剥 multipart 边界/分部头，
    /// 解 base64 / quoted-printable，去 HTML 与 MIME 说明句，绝不返回编码原文。
    static func cleanPreview(rawText: String, contentType: String = "", transferEncoding: String = "") -> String {
        var text = rawText
        let lowerCT = contentType.lowercased()
        if lowerCT.hasPrefix("multipart/") || text.contains("This is a multi-part message")
            || text.range(of: "(?m)^--[^\\s]{4,}", options: .regularExpression) != nil {
            text = extractTextPart(fromMultipart: text, boundary: param(contentType, "boundary"))
        } else if transferEncoding.lowercased().contains("base64") {
            let cleaned = text.filter { !$0.isWhitespace }
            if let data = Data(base64Encoded: cleaned),
               let decoded = string(from: data, charset: charset(from: contentType)) {
                text = decoded
            } else { text = "" }
        } else if transferEncoding.lowercased().contains("quoted-printable") {
            text = string(from: decodeQuotedPrintable(text), charset: charset(from: contentType)) ?? ""
        }
        if lowerCT.contains("text/html") || text.contains("<html") || text.contains("<body") {
            text = stripHTML(text)
        }
        return sanitizePreview(text)
    }

    private static func charset(from contentType: String) -> String {
        param(contentType, "charset") ?? "utf-8"
    }

    private static func extractTextPart(fromMultipart raw: String, boundary: String? = nil) -> String {
        // 按 boundary 切分，逐段解析分部头，优先 text/plain，其次 text/html
        var plain = ""
        var html = ""
        let lines = raw.components(separatedBy: "\n")
        var partLines: [String] = []
        func flush() {
            guard !partLines.isEmpty else { return }
            let part = partLines.joined(separator: "\n")
            partLines = []
            let (headers, body) = splitHeaders(part)
            let ct = (headers["content-type"] ?? "").lowercased()
            let transfer = (headers["content-transfer-encoding"] ?? "").lowercased()
            if ct.hasPrefix("multipart/") {
                let nested = extractTextPart(fromMultipart: body, boundary: param(headers["content-type"] ?? "", "boundary"))
                if plain.isEmpty { plain = nested }
                return
            }
            guard ct.hasPrefix("text/") || ct.isEmpty else { return }
            var decoded = body
            if transfer.contains("base64") {
                let cleaned = body.filter { !$0.isWhitespace }
                guard let data = Data(base64Encoded: cleaned),
                      let s = string(from: data, charset: charset(from: ct)) else { return }
                decoded = s
            } else if transfer.contains("quoted-printable") {
                decoded = string(from: decodeQuotedPrintable(body), charset: charset(from: ct)) ?? ""
            }
            if ct.contains("text/html") {
                if html.isEmpty { html = stripHTML(decoded) }
            } else if plain.isEmpty {
                plain = decoded
            }
        }
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            let isBoundary = boundary.map { trimmed == "--" + $0 || trimmed == "--" + $0 + "--" }
                ?? (trimmed.hasPrefix("--") && trimmed.count > 4 && !trimmed.contains(" "))
            if isBoundary {
                flush()
            } else {
                partLines.append(line)
            }
        }
        flush()
        return plain.isEmpty ? html : plain
    }

    /// 最后一道清洗：去掉 MIME 说明句、编码残留、长 URL，压缩空白。
    static func sanitizePreview(_ raw: String) -> String {
        var s = raw
        // 防御：分部边界与分部头绝不进预览
        s = s.replacingOccurrences(of: "(?m)^--[^\\s]+--?\\s*$", with: " ", options: .regularExpression)
        s = s.replacingOccurrences(of: "(?im)^(Content-Type|Content-Transfer-Encoding|Content-Disposition|MIME-Version):[^\\n]*", with: " ", options: .regularExpression)
        s = s.replacingOccurrences(of: "\\[([^\\]]+)\\]\\(https?://[^)]+\\)", with: "$1", options: .regularExpression)
        s = s.replacingOccurrences(of: "This is a multi-part message in MIME format[^.]*\\.?", with: " ", options: [.regularExpression, .caseInsensitive])
        // quoted-printable 残留
        if s.contains("=") {
            let decoded = string(from: decodeQuotedPrintable(s), charset: "utf-8") ?? s
            if !decoded.contains("\u{fffd}") { s = decoded }
        }
        // 纯 base64 长串整段去掉
        s = s.replacingOccurrences(of: "[A-Za-z0-9+/]{40,}={0,2}", with: " ", options: .regularExpression)
        s = s.replacingOccurrences(of: "https?://\\S+", with: " ", options: .regularExpression)
        s = s.replacingOccurrences(of: "[\\r\\n\\t]+", with: " ", options: .regularExpression)
        s = s.replacingOccurrences(of: "\\s{2,}", with: " ", options: .regularExpression)
        s = cleanHeaderText(s)
        if s.count < 2 { return "" }
        return String(s.prefix(120))
    }



    static func string(from data: Data, charset: String) -> String? {
        let cs = charset.lowercased()
        if cs.contains("utf-8") || cs.contains("utf8") { return String(data: data, encoding: .utf8) }
        if cs.contains("gb") {
            let cf = CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue))
            return String(data: data, encoding: String.Encoding(rawValue: cf))
        }
        if cs.contains("iso-8859") || cs.contains("latin") { return String(data: data, encoding: .isoLatin1) }
        if cs.contains("shift") || cs.contains("sjis") { return String(data: data, encoding: .shiftJIS) }
        return String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1)
    }

    static func decodeQuotedPrintable(_ text: String) -> Data {
        var bytes: [UInt8] = []
        let chars = Array(text.utf8)
        var i = 0
        while i < chars.count {
            if chars[i] == 61 { // =
                if i + 2 < chars.count,
                   let hi = hexVal(chars[i + 1]), let lo = hexVal(chars[i + 2]) {
                    bytes.append(UInt8(hi * 16 + lo))
                    i += 3
                    continue
                }
                // soft line break =\r\n or =\n
                var j = i + 1
                while j < chars.count && (chars[j] == 13 || chars[j] == 10) { j += 1 }
                if j > i + 1 { i = j; continue }
            }
            bytes.append(chars[i])
            i += 1
        }
        return Data(bytes)
    }

    private static func hexVal(_ c: UInt8) -> Int? {
        switch c {
        case 48...57: return Int(c - 48)
        case 65...70: return Int(c - 65) + 10
        case 97...102: return Int(c - 97) + 10
        default: return nil
        }
    }

    struct ParsedBody {
        var text: String = ""
        var html: String = ""
        var attachments: [Attachment] = []
    }

    /// 解析 RFC822 原文（headers + body），递归 multipart。
    static func parse(raw: String) -> ParsedBody {
        var out = ParsedBody()
        parsePart(raw, into: &out)
        if out.text.isEmpty && !out.html.isEmpty {
            out.text = stripHTML(out.html)
        }
        return out
    }

    private static func splitHeaders(_ raw: String) -> ([String: String], String) {
        let normalized = raw.replacingOccurrences(of: "\r\n", with: "\n")
        guard let range = normalized.range(of: "\n\n") else { return ([:], normalized) }
        let head = String(normalized[..<range.lowerBound])
        let body = String(normalized[range.upperBound...])
        var headers: [String: String] = [:]
        var currentKey: String?
        for line in head.components(separatedBy: "\n") {
            if line.hasPrefix(" ") || line.hasPrefix("\t"), let key = currentKey {
                headers[key, default: ""] += " " + line.trimmingCharacters(in: .whitespaces)
            } else if let colon = line.firstIndex(of: ":") {
                let key = String(line[..<colon]).lowercased()
                headers[key] = String(line[line.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
                currentKey = key
            }
        }
        return (headers, body)
    }

    private static func param(_ header: String, _ name: String) -> String? {
        // name=value / name="value" / name*=utf-8''%XX
        let pattern = name + "\\*?\\s*=\\s*(\"[^\"]*\"|[^;\\s]+)"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let m = regex.firstMatch(in: header, range: NSRange(header.startIndex..., in: header)),
              let r = Range(m.range(at: 1), in: header) else { return nil }
        var value = String(header[r]).trimmingCharacters(in: CharacterSet(charactersIn: "\""))
        if value.lowercased().hasPrefix("utf-8''") {
            value = String(value.dropFirst(7)).removingPercentEncoding ?? value
        }
        return decodeHeader(value)
    }

    private static func parsePart(_ raw: String, into out: inout ParsedBody) {
        let (headers, body) = splitHeaders(raw)
        let contentType = (headers["content-type"] ?? "text/plain").lowercased()
        let disposition = (headers["content-disposition"] ?? "").lowercased()
        let transfer = (headers["content-transfer-encoding"] ?? "").lowercased()
        let filename = param(headers["content-disposition"] ?? "", "filename")
            ?? param(headers["content-type"] ?? "", "name")

        if contentType.hasPrefix("multipart/"), let boundary = param(headers["content-type"] ?? "", "boundary") {
            let parts = body.components(separatedBy: "--" + boundary)
            for part in parts {
                let trimmed = part.trimmingCharacters(in: CharacterSet(charactersIn: "\r\n-"))
                if trimmed.isEmpty || trimmed == "--" { continue }
                parsePart(part.hasPrefix("\n") || part.hasPrefix("\r") ? String(part.drop(while: { $0 == "\r" || $0 == "\n" })) : part, into: &out)
            }
            return
        }

        let charset = param(headers["content-type"] ?? "", "charset") ?? "utf-8"
        func decodedData() -> Data {
            if transfer.contains("base64") {
                let cleaned = body.filter { !$0.isWhitespace }
                return Data(base64Encoded: cleaned) ?? Data()
            }
            if transfer.contains("quoted-printable") {
                return decodeQuotedPrintable(body)
            }
            return Data(body.utf8)
        }

        if disposition.contains("attachment") || (filename != nil && !contentType.hasPrefix("text/")) {
            let data = decodedData()
            if !data.isEmpty {
                out.attachments.append(Attachment(
                    filename: filename ?? "附件",
                    mimeType: contentType.components(separatedBy: ";").first ?? "application/octet-stream",
                    data: data))
            }
            return
        }
        if contentType.hasPrefix("text/html") {
            if let text = string(from: decodedData(), charset: charset) { out.html = text }
        } else if contentType.hasPrefix("text/") {
            if let text = string(from: decodedData(), charset: charset) { out.text = text }
        } else if let filename {
            let data = decodedData()
            if !data.isEmpty {
                out.attachments.append(Attachment(filename: filename, mimeType: contentType, data: data))
            }
        }
    }

    static func stripHTML(_ html: String) -> String {
        var text = html
        text = text.replacingOccurrences(of: "(?is)<(script|style)[^>]*>.*?</\\1>", with: " ", options: .regularExpression)
        text = text.replacingOccurrences(of: "(?i)<br[^>]*>", with: "\n", options: .regularExpression)
        text = text.replacingOccurrences(of: "(?i)</p>", with: "\n\n", options: .regularExpression)
        text = text.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        let entities = ["&nbsp;": " ", "&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&#39;": "'"]
        for (k, v) in entities { text = text.replacingOccurrences(of: k, with: v) }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 把 BODY[TEXT] 原始片段清洗成真人话摘要：去 literal 标记/MIME 头/边界/base64/QP/HTML/链接
    static func makePreview(fromRaw raw: String) -> String {
        var text = raw
        if let r = text.range(of: "\\{\\d+\\}\r\n", options: .regularExpression) {
            text = String(text[r.upperBound...])
        }
        let isMultipart = text.contains("This is a multi-part message")
            || text.contains("Content-Type: multipart")
            || text.range(of: "\\n--[A-Za-z0-9_=-]{8,}", options: .regularExpression) != nil
        return cleanPreview(rawText: text,
                            contentType: isMultipart ? "multipart/mixed" : "",
                            transferEncoding: "")
    }

    static func parseAddress(_ raw: String) -> (name: String, email: String) {
        let decoded = decodeHeader(raw)
        if let lt = decoded.firstIndex(of: "<"), let gt = decoded.firstIndex(of: ">"), lt < gt {
            let name = String(decoded[..<lt]).trimmingCharacters(in: CharacterSet(charactersIn: " \""))
            let email = String(decoded[decoded.index(after: lt)..<gt])
            return (name.isEmpty ? email : name, email)
        }
        return (decoded, decoded)
    }

    static func parseDate(_ raw: String) -> Date {
        let cleaned = raw.components(separatedBy: "(").first ?? raw
        let formats = [
            "EEE, d MMM yyyy HH:mm:ss Z", "EEE, dd MMM yyyy HH:mm:ss Z",
            "d MMM yyyy HH:mm:ss Z", "EEE, d MMM yyyy HH:mm Z",
            "yyyy-MM-dd HH:mm:ss", "EEE, d MMM yyyy HH:mm:ss"
        ]
        for format in formats {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = format
            if let date = f.date(from: cleaned.trimmingCharacters(in: .whitespaces)) { return date }
        }
        return .distantPast
    }

    static func parseInternalDate(_ raw: String) -> Date {
        for format in ["d-MMM-yyyy HH:mm:ss Z", "dd-MMM-yyyy HH:mm:ss Z"] {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = format
            if let date = f.date(from: raw.trimmingCharacters(in: .whitespaces)) { return date }
        }
        return .distantPast
    }

    /// 本地识别验证码：中英文语境 + 4-8 位数字/字母码，优先关键词附近的码
    static func verificationCode(subject: String, body: String) -> String? {
        let text = subject + "\n" + body
        let keywords = "验证码|校验码|动态码|确认码|安全码|一次性密码|verification code|security code|one-time|OTP|passcode"
        let patterns = [
            "(?:\(keywords))[^0-9A-Za-z]{0,12}([0-9]{4,8})",
            "([0-9]{4,8})[^0-9A-Za-z]{0,12}(?:\(keywords))",
            "(?:\(keywords))[^0-9A-Za-z]{0,12}([A-Za-z0-9]{4,8})",
            "(?i)code[:：\\s]+([0-9]{4,8})",
        ]
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
                  let m = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
                  let r = Range(m.range(at: 1), in: text) else { continue }
            let code = String(text[r])
            // 排除年份/日期类误报
            if code.count == 4, let year = Int(code), (2000...2099).contains(year),
               !text.localizedCaseInsensitiveContains("验证码") { continue }
            return code
        }
        return nil
    }

    /// GitHub / Steam 类邮件结构样本：multipart 分部头不进预览，HTML-only 也能出摘要
    static func previewSelfTest() -> [String] {
        let github = cleanPreview(
            rawText: "--part_123\r\nContent-Type: text/plain; charset=utf-8\r\nContent-Transfer-Encoding: 7bit\r\n\r\n有人推送了新提交，请查看变更。\r\n--part_123\r\nContent-Type: text/html; charset=utf-8\r\n\r\n<p>html 版</p>\r\n--part_123--",
            contentType: "multipart/alternative; boundary=\"part_123\"")
        let steam = cleanPreview(
            rawText: "--b1\r\nContent-Type: text/html; charset=utf-8\r\nContent-Transfer-Encoding: base64\r\n\r\nPHA+5oKo55qEIFN0ZWFtIOW4kOaIt+acieadpeiHquaWsOiuvuWkh+eahOiuv+mXru+8jOWmgumdnuacrOS6uuaTjeS9nOivt+S/ruaUueWvhueggeOAgjwvcD4=\r\n--b1--",
            contentType: "multipart/alternative; boundary=\"b1\"")
        return [github, steam]
    }
}
