import Foundation

/// 化学式解析与摩尔质量计算。
/// 支持：括号嵌套 Ca(OH)2、Fe2(SO4)3；结晶水 CuSO4·5H2O（·/•/. 均可）；
/// 中括号 K4[Fe(CN)6]；下标 Unicode 数字自动归一；首项系数 2H2O。
struct MolarResult {
    struct Part: Identifiable {
        var symbol: String
        var name: String
        var count: Int
        var atomicMass: Double
        var contribution: Double
        var fraction: Double
        var id: String { symbol }
    }
    var formula: String
    var totalMass: Double
    var parts: [Part]
}

enum FormulaError: Error, LocalizedError {
    case empty
    case unknownElement(String)
    case unbalancedBracket
    case unexpected(String)
    case zeroCount

    var errorDescription: String? {
        switch self {
        case .empty:
            return "先输入一个化学式试试，比如 Ca(OH)2 或 CuSO4·5H2O。"
        case .unknownElement(let s):
            return "不认识元素符号「\(s)」，检查一下大小写：第一个字母大写、第二个字母小写，如 Na、Cl、Fe。"
        case .unbalancedBracket:
            return "括号没有配对，检查一下 ( ) 或 [ ] 是否成对出现。"
        case .unexpected(let s):
            return "这里出现了看不懂的字符「\(s)」，化学式里只能有元素符号、数字、括号和结晶水的「·」。"
        case .zeroCount:
            return "下标不能是 0，不写的下标默认就是 1。"
        }
    }
}

struct FormulaParser {
    /// symbol -> (中文名, 相对原子质量)
    let table: [String: (name: String, mass: Double)]

    init(elements: [ElementItem]) {
        var t: [String: (String, Double)] = [:]
        for e in BuiltinElements.all { t[e.symbol] = (e.name, e.mass) }
        for e in elements where e.mass > 0 && !e.symbol.isEmpty {
            t[e.symbol] = (e.name.isEmpty ? (t[e.symbol]?.0 ?? "") : e.name, e.mass)
        }
        table = t
    }

    func parse(_ raw: String) throws -> MolarResult {
        let normalized = Self.normalize(raw)
        guard !normalized.isEmpty else { throw FormulaError.empty }
        var scanner = Scanner(chars: Array(normalized), table: table)
        let counts = try scanner.parseFormula(topLevel: true)
        guard scanner.atEnd else {
            throw FormulaError.unexpected(String(scanner.peek() ?? " "))
        }
        guard !counts.isEmpty else { throw FormulaError.empty }

        var total = 0.0
        for (symbol, count) in counts {
            guard let info = table[symbol] else { throw FormulaError.unknownElement(symbol) }
            total += info.mass * Double(count)
        }
        // 保持化学式中首次出现的顺序
        var parts: [MolarResult.Part] = []
        for symbol in scanner.order {
            guard let count = counts[symbol], let info = table[symbol] else { continue }
            let contribution = info.mass * Double(count)
            parts.append(MolarResult.Part(
                symbol: symbol, name: info.name, count: count,
                atomicMass: info.mass, contribution: contribution,
                fraction: total > 0 ? contribution / total : 0))
        }
        return MolarResult(formula: normalized, totalMass: total, parts: parts)
    }

    /// 下标数字/全角字符/各种圆点归一成普通写法。
    static func normalize(_ raw: String) -> String {
        let subscripts: [Character: Character] = [
            "₀": "0", "₁": "1", "₂": "2", "₃": "3", "₄": "4",
            "₅": "5", "₆": "6", "₇": "7", "₈": "8", "₉": "9",
            "（": "(", "）": ")", "［": "[", "］": "]",
            "•": "·", "・": "·", "．": "·",
        ]
        var out = ""
        for ch in raw.trimmingCharacters(in: .whitespacesAndNewlines) {
            if ch == " " || ch == "\t" { continue }
            out.append(subscripts[ch] ?? ch)
        }
        return out
    }

    private struct Scanner {
        var chars: [Character]
        var pos = 0
        let table: [String: (name: String, mass: Double)]
        var order: [String] = []

        var atEnd: Bool { pos >= chars.count }
        func peek() -> Character? { atEnd ? nil : chars[pos] }

        /// formula := segment (· segment)*   —— 顶层才允许结晶水圆点
        mutating func parseFormula(topLevel: Bool) throws -> [String: Int] {
            var total: [String: Int] = [:]
            var first = true
            while !atEnd {
                if let ch = peek(), ch == ")" || ch == "]" { break }
                if let ch = peek(), ch == "·" || ch == "." {
                    guard topLevel, !first else {
                        throw FormulaError.unexpected(String(ch))
                    }
                    pos += 1
                    guard !atEnd else { throw FormulaError.unexpected("·") }
                    let seg = try parseSegment()
                    merge(&total, seg, times: 1)
                    continue
                }
                let seg = try parseSegment()
                merge(&total, seg, times: 1)
                first = false
            }
            return total
        }

        /// segment := [系数] unit+
        mutating func parseSegment() throws -> [String: Int] {
            let coefficient = try parseCount(required: false) ?? 1
            var total: [String: Int] = [:]
            var units = 0
            while let ch = peek() {
                if ch == ")" || ch == "]" || ch == "·" || ch == "." { break }
                let unit = try parseUnit()
                merge(&total, unit, times: 1)
                units += 1
            }
            guard units > 0 else {
                throw FormulaError.unexpected(peek().map(String.init) ?? "结尾")
            }
            if coefficient != 1 {
                for k in total.keys { total[k]! *= coefficient }
            }
            return total
        }

        /// unit := 元素[下标] | (formula)[下标] | [formula][下标]
        mutating func parseUnit() throws -> [String: Int] {
            guard let ch = peek() else { throw FormulaError.unexpected("结尾") }
            if ch == "(" || ch == "[" {
                let close: Character = ch == "(" ? ")" : "]"
                pos += 1
                let inner = try parseFormula(topLevel: false)
                guard peek() == close else { throw FormulaError.unbalancedBracket }
                guard !inner.isEmpty else { throw FormulaError.unexpected("()") }
                pos += 1
                let times = try parseCount(required: false) ?? 1
                var out: [String: Int] = [:]
                merge(&out, inner, times: times)
                return out
            }
            guard ch.isLetter, ch.isUppercase else {
                throw FormulaError.unexpected(String(ch))
            }
            var symbol = String(ch)
            pos += 1
            if let next = peek(), next.isLetter, next.isLowercase {
                symbol.append(next)
                pos += 1
            }
            guard table[symbol] != nil else {
                // 可能是单字母元素后跟小写误写，给出友好提示
                throw FormulaError.unknownElement(symbol)
            }
            if !order.contains(symbol) { order.append(symbol) }
            let count = try parseCount(required: false) ?? 1
            return [symbol: count]
        }

        mutating func parseCount(required: Bool) throws -> Int? {
            var digits = ""
            while let ch = peek(), ch.isNumber {
                digits.append(ch)
                pos += 1
            }
            if digits.isEmpty {
                if required { throw FormulaError.unexpected(peek().map(String.init) ?? "结尾") }
                return nil
            }
            guard let value = Int(digits) else { throw FormulaError.unexpected(digits) }
            guard value > 0 else { throw FormulaError.zeroCount }
            return value
        }

        func merge(_ into: inout [String: Int], _ from: [String: Int], times: Int) {
            for (k, v) in from { into[k, default: 0] += v * times }
        }
    }
}

/// 把普通写法化学式转成下标显示：Ca(OH)2 -> Ca(OH)₂，方程式里的系数保持原样。
func subscriptedFormula(_ formula: String) -> String {
    let subs: [Character: Character] = [
        "0": "₀", "1": "₁", "2": "₂", "3": "₃", "4": "₄",
        "5": "₅", "6": "₆", "7": "₇", "8": "₈", "9": "₉",
    ]
    var out = ""
    var prev: Character? = nil
    for ch in formula {
        if ch.isNumber, let p = prev, p.isLetter || p == ")" || p == "]" || subs.values.contains(p) {
            out.append(subs[ch] ?? ch)
            prev = subs[ch] ?? ch
        } else {
            out.append(ch)
            prev = ch
        }
    }
    return out
}
