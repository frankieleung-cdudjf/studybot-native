import Foundation

/// 计算工具箱引擎（纯逻辑，无 UI）：方程式配平/离子检查、pH、浓度/稀释、
/// 平衡常数/转化率、溶解度/沉淀、滴定、气体摩尔体积、氧化还原电子转移。
/// 与 Android 端 ChemCalculators.kt 同算法、同口径。所有错误均为中文友好提示。

struct CalcOutcome {
    var headline: String
    var subheadline: String
    var steps: [String]
    var warnings: [String] = []
}

struct CalcFailure: Error {
    let message: String
}

enum ChemCalc {

    // MARK: - 数字格式化与解析

    private static let superscripts: [Character: Character] = [
        "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴",
        "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹", "-": "⁻",
    ]

    /// 通用格式化：常规量级 4 位有效数字，极大/极小用 ×10ⁿ 科学计数。
    static func fmt(_ v: Double) -> String {
        if v == 0 { return "0" }
        let a = abs(v)
        if a >= 100_000 || a < 0.001 {
            let exp = Int(floor(log10(a)))
            var mantissa = v / pow(10.0, Double(exp))
            // 尾数四舍五入到 10 时进位
            if abs(mantissa) >= 9.995 { mantissa /= 10; return sci(mantissa, exp + 1) }
            return sci(mantissa, exp)
        }
        var s = String(format: "%.4g", v)
        if s.contains("e") { s = String(format: "%.4f", v) }
        return s
    }

    private static func sci(_ mantissa: Double, _ exp: Int) -> String {
        var m = String(format: "%.2f", mantissa)
        while m.hasSuffix("0") { m.removeLast() }
        if m.hasSuffix(".") { m.removeLast() }
        let e = String(exp).map { superscripts[$0] ?? $0 }
        return "\(m)×10\(String(e))"
    }

    static func fixed(_ v: Double, _ digits: Int = 2) -> String {
        String(format: "%.\(digits)f", v)
    }

    /// 解析用户输入：支持 1.8e-5、1.8×10^-5、1.8×10⁻⁵、全角数字、百分号由调用方处理。
    static func parseNum(_ raw: String, field: String) throws -> Double {
        var s = raw.trimmingCharacters(in: .whitespaces)
        let fullWidth: [Character: Character] = [
            "０": "0", "１": "1", "２": "2", "３": "3", "４": "4",
            "５": "5", "６": "6", "７": "7", "８": "8", "９": "9",
            "．": ".", "－": "-", "＋": "+", "，": ".",
            "⁻": "-", "⁰": "0", "¹": "1", "²": "2", "³": "3", "⁴": "4",
            "⁵": "5", "⁶": "6", "⁷": "7", "⁸": "8", "⁹": "9",
        ]
        s = String(s.map { fullWidth[$0] ?? $0 })
        s = s.replacingOccurrences(of: " ", with: "")
        for marker in ["×10^", "x10^", "X10^", "*10^", "×10", "x10", "*10"] {
            s = s.replacingOccurrences(of: marker, with: "e")
        }
        s = s.replacingOccurrences(of: "^", with: "")
        guard !s.isEmpty, let value = Double(s), value.isFinite else {
            throw CalcFailure(message: "「\(field)」不是有效数字，请填如 0.10、25 或 1.8e-5 这样的数。")
        }
        return value
    }

    static func req(_ v: [String: String], _ key: String, _ field: String) throws -> Double {
        let raw = (v[key] ?? "").trimmingCharacters(in: .whitespaces)
        guard !raw.isEmpty else {
            throw CalcFailure(message: "请填写「\(field)」，这一项不能空着。")
        }
        return try parseNum(raw, field: field)
    }

    static func pos(_ v: [String: String], _ key: String, _ field: String) throws -> Double {
        let value = try req(v, key, field)
        guard value > 0 else {
            throw CalcFailure(message: "「\(field)」必须大于 0，填 \(fmt(value)) 算不下去，检查一下单位或数值。")
        }
        return value
    }

    static func opt(_ v: [String: String], _ key: String, _ field: String) throws -> Double? {
        let raw = (v[key] ?? "").trimmingCharacters(in: .whitespaces)
        if raw.isEmpty { return nil }
        return try parseNum(raw, field: field)
    }

    static func gcd(_ a: Int, _ b: Int) -> Int {
        var x = abs(a), y = abs(b)
        while y != 0 { (x, y) = (y, x % y) }
        return max(x, 1)
    }

    static func lcm(_ a: Int, _ b: Int) -> Int { a / gcd(a, b) * b }

    // MARK: - 1. 方程式配平 / 离子方程式检查

    struct Species {
        var display: String          // 不含系数的写法，如 Fe3O4、SO4^2-
        var inputCoeff: Int
        var atoms: [String: Int]
        var charge: Int
    }

    static func balance(input: String, ionCheck: Bool, known: Set<String>) throws -> CalcOutcome {
        let (left, right, reversible) = try parseEquation(input, known: known)
        let arrow = reversible ? "⇌" : "="
        if ionCheck {
            return checkIonic(left: left, right: right, arrow: arrow)
        }
        let species = left + right
        let elements = orderedElements(species)
        let hasCharge = species.contains { $0.charge != 0 }
        var rows: [[Fraction]] = elements.map { el in
            species.enumerated().map { i, sp in
                Fraction((i < left.count ? 1 : -1) * (sp.atoms[el] ?? 0))
            }
        }
        if hasCharge {
            rows.append(species.enumerated().map { i, sp in
                Fraction((i < left.count ? 1 : -1) * sp.charge)
            })
        }
        let solution = try nullspace(rows: rows, cols: species.count)
        var coeffs = solution.map { $0.num }
        let g = coeffs.reduce(0) { gcd($0, $1) }
        if g > 1 { coeffs = coeffs.map { $0 / g } }

        let leftText = zip(coeffs.prefix(left.count), left)
            .map { coeffText($0.0, $0.1.display) }.joined(separator: " + ")
        let rightText = zip(coeffs.suffix(right.count), right)
            .map { coeffText($0.0, $0.1.display) }.joined(separator: " + ")
        let equation = "\(leftText) \(arrow) \(rightText)"

        let letters = species.indices.map { String(UnicodeScalar(UInt8(97 + $0 % 26))) }
        var steps: [String] = []
        steps.append("设系数：\(zip(letters, species).map { "\($0.0)·\($0.1.display)" }.joined(separator: " + "))（左右按原顺序）。")
        for el in elements {
            let l = zip(letters.prefix(left.count), left)
                .filter { ($0.1.atoms[el] ?? 0) > 0 }
                .map { ($0.1.atoms[el] ?? 0) == 1 ? $0.0 : "\($0.1.atoms[el] ?? 0)\($0.0)" }
                .joined(separator: " + ")
            let r = zip(letters.suffix(right.count), right)
                .filter { ($0.1.atoms[el] ?? 0) > 0 }
                .map { ($0.1.atoms[el] ?? 0) == 1 ? $0.0 : "\($0.1.atoms[el] ?? 0)\($0.0)" }
                .joined(separator: " + ")
            steps.append("\(el) 原子守恒：\(l.isEmpty ? "0" : l) = \(r.isEmpty ? "0" : r)")
        }
        if hasCharge {
            steps.append("电荷守恒：左边总电荷 = 右边总电荷（离子方程式必须同时满足）。")
        }
        steps.append("解得最小整数比 \(letters.joined(separator: " : ")) = \(coeffs.map(String.init).joined(separator: " : "))。")
        for el in elements {
            let l = zip(coeffs.prefix(left.count), left).reduce(0) { $0 + $1.0 * ($1.1.atoms[el] ?? 0) }
            let r = zip(coeffs.suffix(right.count), right).reduce(0) { $0 + $1.0 * ($1.1.atoms[el] ?? 0) }
            steps.append("验算 \(el)：左边 \(l) 个 = 右边 \(r) 个 ✓")
        }
        let already = zip(coeffs, species).allSatisfy { $0.0 == $0.1.inputCoeff }
        return CalcOutcome(
            headline: equation,
            subheadline: already ? "你写的系数已经配平 ✓" : "配平完成（系数已化为最简整数比）",
            steps: steps,
            warnings: hasCharge ? ["含离子时已同时按电荷守恒配平；写离子方程式别忘了查「拆与不拆」。"] : [])
    }

    private static func coeffText(_ coeff: Int, _ display: String) -> String {
        coeff == 1 ? display : "\(coeff)\(display)"
    }

    private static func checkIonic(left: [Species], right: [Species], arrow: String) -> CalcOutcome {
        let elements = orderedElements(left + right)
        var steps: [String] = []
        var problems: [String] = []
        for el in elements {
            let l = left.reduce(0) { $0 + $1.inputCoeff * ($1.atoms[el] ?? 0) }
            let r = right.reduce(0) { $0 + $1.inputCoeff * ($1.atoms[el] ?? 0) }
            if l == r {
                steps.append("\(el) 原子：左边 \(l) 个 = 右边 \(r) 个 ✓")
            } else {
                steps.append("\(el) 原子：左边 \(l) 个 ≠ 右边 \(r) 个 ✗（差 \(abs(l - r)) 个）")
                problems.append("\(el) 原子不守恒")
            }
        }
        let chargeL = left.reduce(0) { $0 + $1.inputCoeff * $1.charge }
        let chargeR = right.reduce(0) { $0 + $1.inputCoeff * $1.charge }
        if chargeL == chargeR {
            steps.append("电荷：左边总电荷 \(signed(chargeL)) = 右边 \(signed(chargeR)) ✓")
        } else {
            steps.append("电荷：左边总电荷 \(signed(chargeL)) ≠ 右边 \(signed(chargeR)) ✗")
            problems.append("电荷不守恒")
        }
        // 旁观离子：两边都出现的同种离子
        let leftIons = Set(left.filter { $0.charge != 0 }.map { $0.display })
        let rightIons = Set(right.filter { $0.charge != 0 }.map { $0.display })
        var warnings: [String] = []
        for ion in leftIons.intersection(rightIons).sorted() {
            warnings.append("两边都有 \(ion)，是旁观离子，离子方程式里应约去。")
        }
        // 不拆物质提醒
        let keepMolecular: [String: String] = [
            "CH3COOH": "弱酸", "NH3·H2O": "弱碱", "H2O": "弱电解质",
            "BaSO4": "难溶盐", "CaCO3": "难溶盐", "AgCl": "难溶盐",
            "BaCO3": "难溶盐", "Mg(OH)2": "难溶碱", "Fe(OH)3": "难溶碱",
            "Cu(OH)2": "难溶碱", "CO2": "气体氧化物", "SO2": "气体氧化物",
        ]
        for sp in left + right where sp.charge == 0 {
            if let kind = keepMolecular[sp.display] {
                steps.append("「拆与不拆」：\(sp.display) 是\(kind)，保留化学式、不拆成离子 ✓")
            }
        }
        let equation = (left.map { coeffText($0.inputCoeff, $0.display) }.joined(separator: " + "))
            + " \(arrow) "
            + (right.map { coeffText($0.inputCoeff, $0.display) }.joined(separator: " + "))
        if problems.isEmpty {
            return CalcOutcome(headline: "✓ 原子与电荷均守恒",
                               subheadline: equation, steps: steps, warnings: warnings)
        }
        return CalcOutcome(headline: "✗ \(problems.joined(separator: "、"))",
                           subheadline: "\(equation) —— 切到「配平」可自动求正确系数",
                           steps: steps, warnings: warnings)
    }

    private static func signed(_ v: Int) -> String { v > 0 ? "+\(v)" : "\(v)" }

    private static func orderedElements(_ species: [Species]) -> [String] {
        var seen: [String] = []
        for sp in species {
            for el in sp.atoms.keys.sorted() where !seen.contains(el) { seen.append(el) }
        }
        return seen
    }

    static func parseEquation(_ input: String, known: Set<String>) throws
        -> (left: [Species], right: [Species], reversible: Bool) {
        var s = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else {
            throw CalcFailure(message: "先输入方程式，如 Fe + O2 = Fe3O4，或离子式 Ba2+ + SO4^2- = BaSO4。")
        }
        let reversible = s.contains("⇌") || s.contains("<=>") || s.contains("<->")
        for arrow in ["<=>", "<->", "->", "→", "⟶", "⇌", "＝"] {
            s = s.replacingOccurrences(of: arrow, with: "=")
        }
        let sides = s.components(separatedBy: "=")
        guard sides.count == 2 else {
            throw CalcFailure(message: "方程式要用一个 =（或 →、⇌）分隔反应物和生成物，如 H2 + O2 = H2O。")
        }
        let left = try splitSpecies(sides[0], known: known)
        let right = try splitSpecies(sides[1], known: known)
        guard !left.isEmpty, !right.isEmpty else {
            throw CalcFailure(message: "等号两边都要有物质，检查一下是不是漏写了。")
        }
        return (left, right, reversible)
    }

    private static func splitSpecies(_ side: String, known: Set<String>) throws -> [Species] {
        let trimmed = side.trimmingCharacters(in: .whitespaces)
        var tokens: [String]
        if trimmed.contains(" + ") {
            tokens = trimmed.components(separatedBy: " + ")
        } else if trimmed.contains("^") && trimmed.contains("+") {
            throw CalcFailure(message: "离子方程式请在物质之间的 + 两边加空格，如 Ba2+ + SO4^2-，免得和电荷的 + 混淆。")
        } else {
            tokens = trimmed.components(separatedBy: "+")
        }
        return try tokens.map { try parseSpecies($0, known: known) }
    }

    private static func parseSpecies(_ token: String, known: Set<String>) throws -> Species {
        var t = token.trimmingCharacters(in: .whitespaces)
        for suffix in ["(aq)", "(s)", "(l)", "(g)", "（aq）", "（s）", "（l）", "（g）", "↑", "↓"] {
            if t.hasSuffix(suffix) { t = String(t.dropLast(suffix.count)) }
        }
        t = t.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else {
            throw CalcFailure(message: "有一个物质是空的，检查 + 号两边是不是漏写了化学式。")
        }
        // 首项系数
        var coeff = 1
        var rest = t
        let digits = t.prefix { $0.isNumber }
        if !digits.isEmpty, digits.count < t.count {
            coeff = Int(digits) ?? 1
            guard coeff > 0 else {
                throw CalcFailure(message: "系数不能是 0，不写的系数默认就是 1。")
            }
            rest = String(t.dropFirst(digits.count))
        }
        if rest == "e-" || rest == "e^-" || rest == "e" {
            return Species(display: "e-", inputCoeff: coeff, atoms: [:], charge: -1)
        }
        // 电荷：SO4^2- / NH4^+ / Ba2+ / OH- / H+
        var formula = rest
        var charge = 0
        if let caret = rest.firstIndex(of: "^") {
            formula = String(rest[..<caret])
            let tail = String(rest[rest.index(after: caret)...])
            charge = try parseCharge(tail, token: t)
        } else if rest.hasSuffix("+") || rest.hasSuffix("-") {
            let sign = rest.hasSuffix("+") ? 1 : -1
            let body = String(rest.dropLast())
            // 单元素离子 Ba2+、Fe3+：末位数字是电荷数；NH4+、OH- 末位是下标/字母，电荷为 1
            if let last = body.last, last.isNumber {
                let head = String(body.dropLast())
                let isSingleElement = head.count == 1 && head.first!.isUppercase
                    || head.count == 2 && head.first!.isUppercase && head.last!.isLowercase
                if isSingleElement, known.isEmpty || known.contains(head) {
                    formula = head
                    charge = sign * (Int(String(last)) ?? 1)
                } else {
                    formula = body
                    charge = sign
                }
            } else {
                formula = body
                charge = sign
            }
        }
        let atoms = try parseAtoms(formula, known: known)
        let display = charge == 0 ? formula : rest
        return Species(display: display, inputCoeff: coeff, atoms: atoms, charge: charge)
    }

    private static func parseCharge(_ tail: String, token: String) throws -> Int {
        guard tail.hasSuffix("+") || tail.hasSuffix("-") else {
            throw CalcFailure(message: "「\(token)」的电荷写法不对，应写成 SO4^2-、NH4^+ 这样（数字在 ^ 后、正负号在最后）。")
        }
        let sign = tail.hasSuffix("+") ? 1 : -1
        let numPart = String(tail.dropLast())
        if numPart.isEmpty { return sign }
        guard let n = Int(numPart), n > 0, n <= 8 else {
            throw CalcFailure(message: "「\(token)」的电荷数看不懂，离子电荷一般是 1~4，如 Fe3+、SO4^2-。")
        }
        return sign * n
    }

    /// 化学式 → 原子计数（括号、结晶水 ·、方括号）。
    static func parseAtoms(_ formula: String, known: Set<String>) throws -> [String: Int] {
        let normalized = FormulaParser.normalize(formula)
        guard !normalized.isEmpty else {
            throw CalcFailure(message: "化学式是空的，检查一下。")
        }
        var scanner = AtomScanner(chars: Array(normalized), known: known)
        let counts = try scanner.parseTop()
        guard scanner.atEnd else {
            throw CalcFailure(message: "化学式「\(formula)」里有看不懂的字符「\(scanner.peek() ?? " ")」，只能写元素符号、数字、括号和结晶水的「·」。")
        }
        guard !counts.isEmpty else {
            throw CalcFailure(message: "化学式「\(formula)」不完整，检查一下。")
        }
        return counts
    }

    private struct AtomScanner {
        var chars: [Character]
        var pos = 0
        let known: Set<String>
        var atEnd: Bool { pos >= chars.count }
        func peek() -> Character? { atEnd ? nil : chars[pos] }

        mutating func parseTop() throws -> [String: Int] {
            var total: [String: Int] = [:]
            var first = true
            while !atEnd {
                if let ch = peek(), ch == ")" || ch == "]" { break }
                if let ch = peek(), ch == "·" || ch == "." {
                    guard !first else { throw CalcFailure(message: "结晶水的「·」不能写在化学式开头。") }
                    pos += 1
                    guard !atEnd else {
                        throw CalcFailure(message: "结晶水符号后缺少化学式，如 CuSO4·5H2O。")
                    }
                    merge(&total, try parseSegment(), times: 1)
                    continue
                }
                merge(&total, try parseSegment(), times: 1)
                first = false
            }
            return total
        }

        mutating func parseSegment() throws -> [String: Int] {
            let coefficient = try parseCount() ?? 1
            var total: [String: Int] = [:]
            var units = 0
            while let ch = peek() {
                if ch == ")" || ch == "]" || ch == "·" || ch == "." { break }
                merge(&total, try parseUnit(), times: 1)
                units += 1
            }
            guard units > 0 else {
                throw CalcFailure(message: "化学式不完整，「\(peek().map(String.init) ?? "结尾")」处少了元素符号。")
            }
            if coefficient != 1 {
                for k in total.keys { total[k]! *= coefficient }
            }
            return total
        }

        mutating func parseUnit() throws -> [String: Int] {
            guard let ch = peek() else { throw CalcFailure(message: "化学式在结尾处不完整。") }
            if ch == "(" || ch == "[" {
                let close: Character = ch == "(" ? ")" : "]"
                pos += 1
                let inner = try parseTop()
                guard peek() == close else {
                    throw CalcFailure(message: "括号没有配对，检查 ( ) 或 [ ] 是否成对。")
                }
                guard !inner.isEmpty else { throw CalcFailure(message: "括号里是空的，检查化学式。") }
                pos += 1
                let times = try parseCount() ?? 1
                var out: [String: Int] = [:]
                merge(&out, inner, times: times)
                return out
            }
            guard ch.isLetter, ch.isUppercase else {
                throw CalcFailure(message: "元素符号首字母要大写，「\(ch)」这里写错了（如 Na、Cl、Fe）。")
            }
            var symbol = String(ch)
            pos += 1
            if let next = peek(), next.isLetter, next.isLowercase {
                // 优先两位符号，不认识再退回一位（如 CO 中 O 不是小写，不受影响）
                if known.isEmpty || known.contains(symbol + String(next)) {
                    symbol.append(next)
                    pos += 1
                } else if !known.contains(symbol) {
                    throw CalcFailure(message: "不认识元素符号「\(symbol)\(next)」，检查大小写：首字母大写、第二个字母小写。")
                }
            }
            if !known.isEmpty, !known.contains(symbol) {
                throw CalcFailure(message: "不认识元素符号「\(symbol)」，检查一下是不是写错了。")
            }
            let count = try parseCount() ?? 1
            return [symbol: count]
        }

        mutating func parseCount() throws -> Int? {
            var digits = ""
            while let ch = peek(), ch.isNumber {
                digits.append(ch)
                pos += 1
            }
            if digits.isEmpty { return nil }
            guard let value = Int(digits), value > 0, value <= 999 else {
                throw CalcFailure(message: "下标「\(digits)」不对，下标是正整数、不写默认 1。")
            }
            return value
        }

        func merge(_ into: inout [String: Int], _ from: [String: Int], times: Int) {
            for (k, v) in from { into[k, default: 0] += v * times }
        }
    }

    // MARK: 有理数与零空间（精确配平，不用浮点凑数）

    struct Fraction: Equatable {
        var num: Int
        var den: Int
        init(_ n: Int, _ d: Int = 1) {
            if n == 0 { num = 0; den = 1; return }
            var nn = n, dd = d
            if dd < 0 { nn = -nn; dd = -dd }
            let g = ChemCalc.gcd(nn, dd)
            num = nn / g
            den = dd / g
        }
        var isZero: Bool { num == 0 }
        static func + (a: Fraction, b: Fraction) -> Fraction {
            Fraction(a.num * b.den + b.num * a.den, a.den * b.den)
        }
        static func - (a: Fraction, b: Fraction) -> Fraction {
            Fraction(a.num * b.den - b.num * a.den, a.den * b.den)
        }
        static func * (a: Fraction, b: Fraction) -> Fraction {
            Fraction(a.num * b.num, a.den * b.den)
        }
        static func / (a: Fraction, b: Fraction) -> Fraction {
            Fraction(a.num * b.den, a.den * b.num)
        }
        static prefix func - (a: Fraction) -> Fraction { Fraction(-a.num, a.den) }
    }

    /// 解齐次方程组，返回化为整数的唯一（差常数倍）解。
    private static func nullspace(rows input: [[Fraction]], cols: Int) throws -> [Fraction] {
        var a = input
        var pivotCols: [Int] = []
        var r = 0
        for c in 0..<cols where r < a.count {
            guard let pivot = (r..<a.count).first(where: { !a[$0][c].isZero }) else { continue }
            a.swapAt(r, pivot)
            let pivotValue = a[r][c]
            for j in 0..<cols { a[r][j] = a[r][j] / pivotValue }
            for i in 0..<a.count where i != r && !a[i][c].isZero {
                let factor = a[i][c]
                for j in 0..<cols { a[i][j] = a[i][j] - factor * a[r][j] }
            }
            pivotCols.append(c)
            r += 1
        }
        let freeCols = (0..<cols).filter { !pivotCols.contains($0) }
        if freeCols.isEmpty {
            throw CalcFailure(message: "这组物质配不平：左右元素种类或个数对不上。检查有没有写错化学式、漏写生成物（如 H2O、CO2）。")
        }
        if freeCols.count > 1 {
            throw CalcFailure(message: "这个方程式有无穷多组系数（欠定），多半混入了不参加反应的物质，或其实是两个反应叠在一起。删掉无关物质再试。")
        }
        let free = freeCols[0]
        var solution = [Fraction](repeating: Fraction(0), count: cols)
        solution[free] = Fraction(1)
        for (row, col) in pivotCols.enumerated() {
            solution[col] = -a[row][free]
        }
        if solution.contains(where: { $0.num <= 0 }) {
            throw CalcFailure(message: "解出的系数有负数或 0，说明有物质写反了边、或多写了不参加反应的物质。检查反应物/生成物有没有放错。")
        }
        let scale = solution.reduce(1) { lcm($0, $1.den) }
        return solution.map { Fraction($0.num * scale / $0.den) }
    }
}

// MARK: - 2~8. 数值型计算器

extension ChemCalc {

    private static func phOutcome(cH: Double, steps: [String], warnings: [String] = []) -> CalcOutcome {
        let ph = -log10(cH)
        let cOH = 1e-14 / cH
        let nature = ph < 6.95 ? "酸性" : (ph > 7.05 ? "碱性" : "接近中性")
        var all = steps
        all.append("pH = -lg c(H+) = -lg(\(fmt(cH))) = \(fixed(ph))")
        all.append("25℃ 时 Kw = c(H+)·c(OH-) = 1.0×10^-14，故 c(OH-) = \(fmt(cOH)) mol/L，pOH = \(fixed(14 - ph))。")
        return CalcOutcome(headline: "pH = \(fixed(ph))",
                           subheadline: "\(nature) · c(H+) = \(fmt(cH)) mol/L · c(OH-) = \(fmt(cOH)) mol/L",
                           steps: all, warnings: warnings)
    }

    /// mode: 0 强酸 1 强碱 2 弱酸 3 弱碱 4 已知 pH 5 强酸强碱混合
    static func ph(mode: Int, v: [String: String]) throws -> CalcOutcome {
        switch mode {
        case 0, 1:
            let c = try pos(v, "c", mode == 0 ? "酸的浓度" : "碱的浓度")
            let n = try pos(v, "n", mode == 0 ? "每分子电离出的 H+ 个数" : "每分子电离出的 OH- 个数")
            guard n == n.rounded(), n <= 4 else {
                throw CalcFailure(message: "「电离个数」应是 1~4 的整数：一元酸/碱填 1，H2SO4、Ca(OH)2 填 2。")
            }
            let ion = c * n
            // 极稀时考虑水的电离：x² - c·x - Kw = 0
            let x = (ion + sqrt(ion * ion + 4e-14)) / 2
            var steps = [mode == 0
                ? "强酸完全电离：c(H+) = \(fmt(n)) × \(fmt(c)) mol/L = \(fmt(ion)) mol/L。"
                : "强碱完全电离：c(OH-) = \(fmt(n)) × \(fmt(c)) mol/L = \(fmt(ion)) mol/L。"]
            var warnings: [String] = []
            if ion < 1e-6 {
                steps.append("浓度极稀，不能忽略水的电离：由 c(H+)·c(OH-) = Kw 解得实际离子浓度 \(fmt(x)) mol/L。")
                warnings.append("酸再稀 pH 也不会超过 7（碱再稀不会低于 7），这是高考常设的陷阱。")
            }
            if mode == 0 {
                return phOutcome(cH: x, steps: steps, warnings: warnings)
            }
            steps.append("c(H+) = Kw / c(OH-) = 1.0×10^-14 / \(fmt(x)) = \(fmt(1e-14 / x)) mol/L。")
            return phOutcome(cH: 1e-14 / x, steps: steps, warnings: warnings)
        case 2, 3:
            let c = try pos(v, "c", mode == 2 ? "弱酸浓度" : "弱碱浓度")
            let k = try pos(v, "k", mode == 2 ? "电离常数 Ka" : "电离常数 Kb")
            guard k < 1 else {
                throw CalcFailure(message: "Ka/Kb 一般远小于 1（如醋酸 1.8e-5），你填的 \(fmt(k)) 太大了，检查科学计数写法。")
            }
            // x² + Kx - Kc = 0 精确解
            let x = (-k + sqrt(k * k + 4 * k * c)) / 2
            let approx = sqrt(k * c)
            let alpha = x / c * 100
            var steps = [
                mode == 2 ? "设电离出的 c(H+) = x mol/L，则 Ka = x²/(c-x)。" : "设电离出的 c(OH-) = x mol/L，则 Kb = x²/(c-x)。",
                "代入 \(mode == 2 ? "Ka" : "Kb") = \(fmt(k))、c = \(fmt(c)) mol/L，解得 x = \(fmt(x)) mol/L。",
                "电离度 α = x/c × 100% = \(fixed(alpha))%（浓度越稀，电离度越大）。",
            ]
            var warnings: [String] = []
            if c / k >= 400 {
                steps.append("c/K = \(fmt(c / k)) ≥ 400，可用近似式 x ≈ √(K·c) = \(fmt(approx)) mol/L，与精确解一致。")
            } else {
                warnings.append("c/K < 400，近似式 √(K·c) 误差偏大，这里用的是精确解，考试注意判断条件。")
            }
            if mode == 2 {
                return phOutcome(cH: x, steps: steps, warnings: warnings)
            }
            steps.append("c(H+) = Kw / c(OH-) = \(fmt(1e-14 / x)) mol/L。")
            return phOutcome(cH: 1e-14 / x, steps: steps, warnings: warnings)
        case 4:
            let ph = try req(v, "ph", "pH")
            guard ph >= -1, ph <= 15 else {
                throw CalcFailure(message: "pH 一般在 0~14 之间，你填的 \(fmt(ph)) 超出常用范围，检查一下。")
            }
            let cH = pow(10.0, -ph)
            return phOutcome(cH: cH, steps: [
                "c(H+) = 10^-pH = 10^-\(fmt(ph)) = \(fmt(cH)) mol/L。",
                "pH 每减小 1，c(H+) 增大到原来的 10 倍；pH 相差 2，就是 100 倍。",
            ])
        default:
            let ca = try pos(v, "ca", "强酸浓度")
            let va = try pos(v, "va", "强酸体积")
            let cb = try pos(v, "cb", "强碱浓度")
            let vb = try pos(v, "vb", "强碱体积")
            let nH = ca * va / 1000
            let nOH = cb * vb / 1000
            let totalV = (va + vb) / 1000
            var steps = [
                "n(H+) = \(fmt(ca)) mol/L × \(fmt(va)) mL = \(fmt(nH)) mol；n(OH-) = \(fmt(cb)) mol/L × \(fmt(vb)) mL = \(fmt(nOH)) mol。",
                "先中和：H+ + OH- = H2O，混合后总体积 \(fmt(va + vb)) mL。",
            ]
            if abs(nH - nOH) < 1e-12 {
                steps.append("n(H+) = n(OH-)，恰好完全中和。")
                return phOutcome(cH: 1e-7, steps: steps)
            }
            if nH > nOH {
                let cH = (nH - nOH) / totalV
                steps.append("酸过量：剩余 c(H+) = (\(fmt(nH)) - \(fmt(nOH))) mol / \(fmt(totalV)) L = \(fmt(cH)) mol/L。")
                return phOutcome(cH: cH, steps: steps,
                                 warnings: ["混合 pH 不能把两个 pH 直接平均，必须先算物质的量、再除以总体积。"])
            }
            let cOH = (nOH - nH) / totalV
            steps.append("碱过量：剩余 c(OH-) = (\(fmt(nOH)) - \(fmt(nH))) mol / \(fmt(totalV)) L = \(fmt(cOH)) mol/L。")
            steps.append("c(H+) = Kw / c(OH-) = \(fmt(1e-14 / cOH)) mol/L。")
            return phOutcome(cH: 1e-14 / cOH, steps: steps,
                             warnings: ["混合 pH 不能把两个 pH 直接平均，必须先算物质的量、再除以总体积。"])
        }
    }

    /// mode: 0 c=n/V 1 稀释(留一空) 2 质量分数→c 3 配制求溶质质量
    static func concentration(mode: Int, v: [String: String]) throws -> CalcOutcome {
        switch mode {
        case 0:
            let n = try pos(v, "n", "溶质的物质的量 n")
            let vol = try pos(v, "vol", "溶液体积 V")
            let c = n / vol
            return CalcOutcome(headline: "c = \(fmt(c)) mol/L",
                               subheadline: "物质的量浓度",
                               steps: ["c = n/V = \(fmt(n)) mol / \(fmt(vol)) L = \(fmt(c)) mol/L。",
                                       "注意 V 是溶液体积（不是溶剂体积），单位必须换成 L。"])
        case 1:
            let c1 = try opt(v, "c1", "稀释前浓度 c1")
            let v1 = try opt(v, "v1", "稀释前体积 V1")
            let c2 = try opt(v, "c2", "稀释后浓度 c2")
            let v2 = try opt(v, "v2", "稀释后体积 V2")
            let blanks = [c1, v1, c2, v2].filter { $0 == nil }.count
            guard blanks == 1 else {
                throw CalcFailure(message: "稀释计算要恰好留空一项（要求的那项），其余三项都填上。你现在空了 \(blanks) 项。")
            }
            for (value, name) in [(c1, "c1"), (v1, "V1"), (c2, "c2"), (v2, "V2")] {
                if let value, value <= 0 {
                    throw CalcFailure(message: "「\(name)」必须大于 0。")
                }
            }
            let names = ["c1（稀释前浓度）", "V1（稀释前体积）", "c2（稀释后浓度）", "V2（稀释后体积）"]
            let units = ["mol/L", "mL", "mol/L", "mL"]
            let values: [Double] = [c1 ?? (c2! * v2! / v1!),
                                    v1 ?? (c2! * v2! / c1!),
                                    c2 ?? (c1! * v1! / v2!),
                                    v2 ?? (c1! * v1! / c2!)]
            let missing = [c1, v1, c2, v2].firstIndex { $0 == nil }!
            var steps = ["稀释前后溶质的物质的量不变：c1V1 = c2V2。",
                         "代入已知量，解得 \(names[missing]) = \(fmt(values[missing])) \(units[missing])。"]
            var warnings: [String] = []
            if values[2] > values[0] {
                warnings.append("算出的 c2 > c1，这不是稀释而是浓缩了，检查数据有没有填反。")
            }
            if missing == 3 {
                steps.append("需加水约 \(fmt(values[3] - values[1])) mL（体积近似相加，实际配制应转移到容量瓶定容到刻度线）。")
            }
            return CalcOutcome(headline: "\(names[missing].prefix(2)) = \(fmt(values[missing])) \(units[missing])",
                               subheadline: "由 c1V1 = c2V2 求得", steps: steps, warnings: warnings)
        case 2:
            let w = try pos(v, "w", "溶质质量分数 w")
            let rho = try pos(v, "rho", "溶液密度 ρ")
            let m = try pos(v, "m", "溶质摩尔质量 M")
            guard w < 100 else {
                throw CalcFailure(message: "质量分数 w 应填百分数的数值且小于 100，如 98% 浓硫酸填 98。")
            }
            let c = 1000 * rho * (w / 100) / m
            return CalcOutcome(headline: "c = \(fmt(c)) mol/L",
                               subheadline: "由质量分数换算的物质的量浓度",
                               steps: ["取 1 L 溶液：质量 = 1000 mL × \(fmt(rho)) g/mL = \(fmt(1000 * rho)) g。",
                                       "溶质质量 = \(fmt(1000 * rho)) g × \(fmt(w))% = \(fmt(10 * rho * w)) g，n = \(fmt(10 * rho * w)) g / \(fmt(m)) g/mol = \(fmt(c)) mol。",
                                       "公式 c = 1000ρw/M（w 用小数）= \(fmt(c)) mol/L。"])
        default:
            let c = try pos(v, "c", "目标浓度 c")
            let vol = try pos(v, "vol", "溶液体积 V")
            let m = try pos(v, "m", "溶质摩尔质量 M")
            let n = c * vol / 1000
            let mass = n * m
            return CalcOutcome(headline: "需称量溶质 \(fmt(mass)) g",
                               subheadline: "n = \(fmt(n)) mol · 配 \(fmt(vol)) mL \(fmt(c)) mol/L 溶液",
                               steps: ["n = cV = \(fmt(c)) mol/L × \(fmt(vol / 1000)) L = \(fmt(n)) mol。",
                                       "m = nM = \(fmt(n)) mol × \(fmt(m)) g/mol = \(fmt(mass)) g。",
                                       "配制步骤：计算 → 称量 → 溶解 → 转移 → 洗涤 → 定容 → 摇匀；容量瓶规格要与体积匹配（如 \(fmt(vol)) mL）。"],
                               warnings: ["若溶质是结晶水合物（如 CuSO4·5H2O），M 要用含结晶水的摩尔质量。"])
        }
    }

    /// mode: 0 由平衡浓度算 K 1 转化率 2 Q 与 K 比较 3 三段式
    static func equilibrium(mode: Int, v: [String: String]) throws -> CalcOutcome {
        switch mode {
        case 0:
            let a = try req(v, "a", "A 的系数 a")
            let b = try req(v, "b", "B 的系数 b")
            let c = try req(v, "c", "C 的系数 c")
            let d = try req(v, "d", "D 的系数 d")
            for (coef, name) in [(a, "a"), (b, "b"), (c, "c"), (d, "d")] where coef < 0 {
                throw CalcFailure(message: "系数「\(name)」不能为负；不参加的物质系数填 0。")
            }
            guard a + b > 0, c + d > 0 else {
                throw CalcFailure(message: "反应物、生成物两边至少各有一种物质，系数不能全填 0。")
            }
            func conc(_ key: String, _ name: String, _ coef: Double) throws -> Double {
                if coef == 0 { return 1 }
                return try pos(v, key, "\(name) 的平衡浓度")
            }
            let ca = try conc("ca", "A", a), cb = try conc("cb", "B", b)
            let cc = try conc("cc", "C", c), cd = try conc("cd", "D", d)
            let numerator = pow(cc, c) * pow(cd, d)
            let denominator = pow(ca, a) * pow(cb, b)
            let k = numerator / denominator
            func term(_ name: String, _ coef: Double, _ value: Double) -> String {
                coef == 0 ? "" : coef == 1 ? "\(fmt(value))" : "\(fmt(value))^\(fmt(coef))"
            }
            let numText = [term("C", c, cc), term("D", d, cd)].filter { !$0.isEmpty }.joined(separator: " × ")
            let denText = [term("A", a, ca), term("B", b, cb)].filter { !$0.isEmpty }.joined(separator: " × ")
            return CalcOutcome(headline: "K = \(fmt(k))",
                               subheadline: "平衡常数（高中计算不写单位）",
                               steps: ["反应 aA + bB ⇌ cC + dD，K = [c(C)^c · c(D)^d] / [c(A)^a · c(B)^b]。",
                                       "代入平衡浓度：K = (\(numText)) / (\(denText)) = \(fmt(k))。",
                                       k > 1e5 ? "K 很大，反应进行得很完全。" : (k < 1e-5 ? "K 很小，反应很难进行。" : "K 大小适中，是可逆程度明显的平衡。")],
                               warnings: ["纯固体、纯液体不写入 K 表达式；K 只与温度有关，与浓度无关。"])
        case 1:
            let n0 = try pos(v, "n0", "起始量")
            let nEq = try req(v, "neq", "平衡时剩余量")
            guard nEq >= 0 else {
                throw CalcFailure(message: "「平衡时剩余量」不能为负。")
            }
            guard nEq <= n0 else {
                throw CalcFailure(message: "平衡时剩余量（\(fmt(nEq))）比起始量（\(fmt(n0))）还大，检查数据：剩余量应小于起始量。")
            }
            let delta = n0 - nEq
            let alpha = delta / n0 * 100
            return CalcOutcome(headline: "转化率 α = \(fixed(alpha))%",
                               subheadline: "已转化 \(fmt(delta))（与起始量同单位）",
                               steps: ["转化量 Δn = 起始量 - 平衡剩余量 = \(fmt(n0)) - \(fmt(nEq)) = \(fmt(delta))。",
                                       "α = Δn/n(起始) × 100% = \(fmt(delta))/\(fmt(n0)) × 100% = \(fixed(alpha))%。",
                                       "增大压强/浓度使平衡移动时，转化率变化要结合勒夏特列原理判断，不能只看 K。"])
        case 2:
            let q = try pos(v, "q", "浓度商 Q")
            let k = try pos(v, "k", "平衡常数 K")
            let ratio = q / k
            let direction: String
            let explain: String
            if abs(ratio - 1) < 1e-9 {
                direction = "已达平衡"
                explain = "Q = K，v(正) = v(逆)，各组分浓度不再变化。"
            } else if q < k {
                direction = "平衡正向移动 →"
                explain = "Q < K，生成物相对偏少，反应向生成物方向进行，直到 Q = K。"
            } else {
                direction = "← 平衡逆向移动"
                explain = "Q > K，生成物相对偏多，反应向反应物方向进行，直到 Q = K。"
            }
            return CalcOutcome(headline: direction,
                               subheadline: "Q = \(fmt(q))，K = \(fmt(k))，Q/K = \(fmt(ratio))",
                               steps: ["Q 的表达式与 K 相同，只是代入任意时刻的浓度。",
                                       explain,
                                       "温度不变时 K 不变；改变浓度/压强只改变 Q，平衡移动到 Q 重新等于 K 为止。"])
        default:
            // 三段式：aA + bB ⇌ cC + dD，给起始浓度与 A 的消耗浓度 x
            let a = try pos(v, "a", "A 的系数 a")
            let b = try req(v, "b", "B 的系数 b")
            let c = try req(v, "c", "C 的系数 c")
            let d = try req(v, "d", "D 的系数 d")
            let ca0 = try pos(v, "ca0", "A 起始浓度")
            let cb0 = b > 0 ? try pos(v, "cb0", "B 起始浓度") : 0
            let cc0 = c > 0 ? try req(v, "cc0", "C 起始浓度") : 0
            let cd0 = d > 0 ? try req(v, "cd0", "D 起始浓度") : 0
            let x = try pos(v, "x", "A 消耗的浓度 x")
            guard x < ca0 else {
                throw CalcFailure(message: "A 消耗的浓度 x（\(fmt(x))）必须小于 A 起始浓度（\(fmt(ca0))），否则 A 就耗完了。")
            }
            let unit = x / a
            let ca = ca0 - x
            let cb = cb0 - b * unit
            let cc = cc0 + c * unit
            let cd = cd0 + d * unit
            guard cb > 0 || b == 0 else {
                throw CalcFailure(message: "按这个 x 算，B 的平衡浓度会变成负数（\(fmt(cb))），说明 B 不够消耗，x 填大了。")
            }
            let k = pow(cc, c) * pow(cd, d) / (pow(ca, a) * (b > 0 ? pow(cb, b) : 1))
            let alpha = x / ca0 * 100
            var steps = ["三段式（浓度 mol/L）：变化量之比 = 系数之比，A 消耗 \(fmt(x))，则每份变化 \(fmt(unit))。"]
            steps.append("A：起始 \(fmt(ca0)) → 变化 -\(fmt(x)) → 平衡 \(fmt(ca))")
            if b > 0 { steps.append("B：起始 \(fmt(cb0)) → 变化 -\(fmt(b * unit)) → 平衡 \(fmt(cb))") }
            if c > 0 { steps.append("C：起始 \(fmt(cc0)) → 变化 +\(fmt(c * unit)) → 平衡 \(fmt(cc))") }
            if d > 0 { steps.append("D：起始 \(fmt(cd0)) → 变化 +\(fmt(d * unit)) → 平衡 \(fmt(cd))") }
            steps.append("K = [生成物浓度幂] / [反应物浓度幂] = \(fmt(k))；A 的转化率 α = \(fmt(x))/\(fmt(ca0)) × 100% = \(fixed(alpha))%。")
            return CalcOutcome(headline: "K = \(fmt(k))，α(A) = \(fixed(alpha))%",
                               subheadline: "平衡浓度：A \(fmt(ca))\(b > 0 ? " · B \(fmt(cb))" : "")\(c > 0 ? " · C \(fmt(cc))" : "")\(d > 0 ? " · D \(fmt(cd))" : "") mol/L",
                               steps: steps,
                               warnings: ["三段式关键：变化量之比等于化学计量数之比；起始量、变化量、平衡量单位要统一（都用浓度或都用物质的量）。"])
        }
    }

    /// mode: 0 Ksp→溶解度 s 1 s→Ksp 2 沉淀判断 Qc vs Ksp
    static func solubility(mode: Int, v: [String: String]) throws -> CalcOutcome {
        let m = try pos(v, "m", "阳离子个数 m")
        let n = try pos(v, "n", "阴离子个数 n")
        guard m == m.rounded(), n == n.rounded(), m <= 4, n <= 4 else {
            throw CalcFailure(message: "m、n 是化学式中离子个数，应是 1~4 的整数：AgCl 填 1、1；Mg(OH)2 填 1、2；Fe(OH)3 填 1、3。")
        }
        let mi = Int(m), ni = Int(n)
        switch mode {
        case 0:
            let ksp = try pos(v, "ksp", "溶度积 Ksp")
            // Ksp = (m·s)^m (n·s)^n
            let s = pow(ksp / (pow(m, m) * pow(n, n)), 1.0 / (m + n))
            var steps = ["设溶解度为 s mol/L，则 c(阳离子) = \(mi)s，c(阴离子) = \(ni)s。",
                         "Ksp = (\(mi)s)^\(mi) · (\(ni)s)^\(ni) = \(fmt(ksp))，解得 s = \(fmt(s)) mol/L。"]
            var sub = "饱和溶液中 c(阳离子) = \(fmt(m * s)) mol/L，c(阴离子) = \(fmt(n * s)) mol/L"
            if let molar = try opt(v, "molar", "摩尔质量 M"), molar > 0 {
                steps.append("换算成质量溶解度：\(fmt(s)) mol/L × \(fmt(molar)) g/mol = \(fmt(s * molar)) g/L（约 \(fmt(s * molar / 10)) g/100 mL）。")
                sub += " · 约 \(fmt(s * molar / 10)) g/100 mL"
            }
            return CalcOutcome(headline: "溶解度 s = \(fmt(s)) mol/L", subheadline: sub,
                               steps: steps,
                               warnings: ["同类型（m、n 相同）难溶物可直接比 Ksp 大小判溶解度；不同类型必须先算 s 再比。"])
        case 1:
            let s = try pos(v, "s", "溶解度 s")
            let ksp = pow(m * s, m) * pow(n * s, n)
            return CalcOutcome(headline: "Ksp = \(fmt(ksp))",
                               subheadline: "由溶解度 s = \(fmt(s)) mol/L 求得",
                               steps: ["饱和溶液中 c(阳离子) = \(mi) × \(fmt(s)) = \(fmt(m * s)) mol/L，c(阴离子) = \(ni) × \(fmt(s)) = \(fmt(n * s)) mol/L。",
                                       "Ksp = c(阳离子)^\(mi) · c(阴离子)^\(ni) = \(fmt(ksp))。",
                                       "Ksp 只与温度有关；加同离子会使溶解度减小，但 Ksp 不变。"])
        default:
            let ksp = try pos(v, "ksp", "溶度积 Ksp")
            let cCat = try pos(v, "ccat", "阳离子浓度")
            let cAn = try pos(v, "can", "阴离子浓度")
            let qc = pow(cCat, m) * pow(cAn, n)
            let verdict: String
            let explain: String
            if qc > ksp {
                verdict = "有沉淀生成 ↓"
                explain = "Qc > Ksp，溶液过饱和，析出沉淀直至 Qc = Ksp。"
            } else if qc < ksp {
                verdict = "无沉淀生成"
                explain = "Qc < Ksp，溶液未饱和，若已有沉淀会继续溶解。"
            } else {
                verdict = "恰好饱和"
                explain = "Qc = Ksp，处于沉淀溶解平衡状态。"
            }
            return CalcOutcome(headline: verdict,
                               subheadline: "Qc = \(fmt(qc))，Ksp = \(fmt(ksp))",
                               steps: ["Qc = c(阳离子)^\(mi) · c(阴离子)^\(ni) = \(fmt(cCat))^\(mi) × \(fmt(cAn))^\(ni) = \(fmt(qc))。",
                                       explain,
                                       "判断沉淀完全：残留离子浓度 < 1.0×10^-5 mol/L 时可认为沉淀完全。"],
                               warnings: ["混合两种溶液时离子浓度要先按体积稀释再算 Qc，这是最常见的丢分点。"])
        }
    }

    /// mode: 0 求待测浓度 1 求标准液体积 2 求样品含量/纯度
    static func titration(mode: Int, v: [String: String]) throws -> CalcOutcome {
        let nuStd = try pos(v, "nustd", "标准液的计量数")
        let nuAna = try pos(v, "nuana", "待测物的计量数")
        let ratioNote = "计量关系：n(待测)/\(fmt(nuAna)) = n(标准)/\(fmt(nuStd))（系数比来自配平的方程式）。"
        switch mode {
        case 0:
            let cStd = try pos(v, "cstd", "标准液浓度")
            let vStd = try pos(v, "vstd", "标准液体积")
            let vAna = try pos(v, "vana", "待测液体积")
            let nStd = cStd * vStd / 1000
            let nAna = nStd * nuAna / nuStd
            let cAna = nAna / (vAna / 1000)
            return CalcOutcome(headline: "待测液浓度 c = \(fmt(cAna)) mol/L",
                               subheadline: "n(待测) = \(fmt(nAna)) mol",
                               steps: ["n(标准) = \(fmt(cStd)) mol/L × \(fmt(vStd)) mL = \(fmt(nStd)) mol。",
                                       ratioNote,
                                       "n(待测) = \(fmt(nStd)) × \(fmt(nuAna))/\(fmt(nuStd)) = \(fmt(nAna)) mol。",
                                       "c(待测) = \(fmt(nAna)) mol / \(fmt(vAna / 1000)) L = \(fmt(cAna)) mol/L。"],
                               warnings: ["滴定管读数估读到 0.01 mL；终点判断：指示剂变色且半分钟内不恢复。"])
        case 1:
            let cStd = try pos(v, "cstd", "标准液浓度")
            let cAna = try pos(v, "cana", "待测液浓度")
            let vAna = try pos(v, "vana", "待测液体积")
            let nAna = cAna * vAna / 1000
            let nStd = nAna * nuStd / nuAna
            let vStd = nStd / cStd * 1000
            return CalcOutcome(headline: "需标准液 V = \(fmt(vStd)) mL",
                               subheadline: "理论终点体积",
                               steps: ["n(待测) = \(fmt(cAna)) mol/L × \(fmt(vAna)) mL = \(fmt(nAna)) mol。",
                                       ratioNote,
                                       "n(标准) = \(fmt(nAna)) × \(fmt(nuStd))/\(fmt(nuAna)) = \(fmt(nStd)) mol。",
                                       "V(标准) = n/c = \(fmt(nStd)) mol / \(fmt(cStd)) mol/L = \(fmt(vStd)) mL。"],
                               warnings: vStd > 50 ? ["算出的体积超过 50 mL（一支滴定管量程），实际操作需中途补液或改用更浓的标准液。"] : [])
        default:
            let cStd = try pos(v, "cstd", "标准液浓度")
            let vStd = try pos(v, "vstd", "标准液体积")
            let molar = try pos(v, "molar", "待测物摩尔质量 M")
            let sample = try pos(v, "sample", "样品质量")
            let nStd = cStd * vStd / 1000
            let nAna = nStd * nuAna / nuStd
            let mass = nAna * molar
            let purity = mass / sample * 100
            guard purity <= 100.5 else {
                throw CalcFailure(message: "算出的含量是 \(fixed(purity))%，超过 100% 了。检查计量数之比、样品质量或体积单位（mL）有没有填错。")
            }
            return CalcOutcome(headline: "含量（纯度）= \(fixed(purity))%",
                               subheadline: "待测物质量 \(fmt(mass)) g / 样品 \(fmt(sample)) g",
                               steps: ["n(标准) = \(fmt(cStd)) mol/L × \(fmt(vStd)) mL = \(fmt(nStd)) mol。",
                                       ratioNote,
                                       "n(待测) = \(fmt(nAna)) mol，m(待测) = \(fmt(nAna)) × \(fmt(molar)) g/mol = \(fmt(mass)) g。",
                                       "含量 = \(fmt(mass)) g / \(fmt(sample)) g × 100% = \(fixed(purity))%。"],
                               warnings: ["若样品先配成溶液再取一部分滴定，记得乘上分取倍数（如 250 mL 中取 25 mL，乘 10）。"])
        }
    }

    /// mode: 0 标准状况 n↔V 1 理想气体 PV=nRT(留一空) 2 密度求摩尔质量
    static func gas(mode: Int, v: [String: String]) throws -> CalcOutcome {
        switch mode {
        case 0:
            let n = try opt(v, "n", "物质的量 n")
            let vol = try opt(v, "vol", "气体体积 V")
            guard (n == nil) != (vol == nil) else {
                throw CalcFailure(message: "n 和 V 恰好填一个、留空一个（留空的就是要求的那项）。")
            }
            if let n {
                guard n > 0 else { throw CalcFailure(message: "「物质的量 n」必须大于 0。") }
                return CalcOutcome(headline: "V = \(fmt(n * 22.4)) L",
                                   subheadline: "标准状况（0℃、101 kPa）",
                                   steps: ["标准状况下气体摩尔体积 Vm = 22.4 L/mol。",
                                           "V = n·Vm = \(fmt(n)) mol × 22.4 L/mol = \(fmt(n * 22.4)) L。"],
                                   warnings: ["22.4 L/mol 只适用于标准状况下的气体；标况下水、SO3、HF 等不是气体，不能用。"])
            }
            let volume = vol!
            guard volume > 0 else { throw CalcFailure(message: "「气体体积 V」必须大于 0。") }
            return CalcOutcome(headline: "n = \(fmt(volume / 22.4)) mol",
                               subheadline: "标准状况（0℃、101 kPa）",
                               steps: ["n = V/Vm = \(fmt(volume)) L / 22.4 L/mol = \(fmt(volume / 22.4)) mol。",
                                       "若还要求质量：m = nM；求分子数：N = n·NA。"],
                               warnings: ["22.4 L/mol 只适用于标准状况下的气体；常温常压下 Vm 约为 24.5 L/mol。"])
        case 1:
            let p = try opt(v, "p", "压强 P")
            let t = try opt(v, "t", "温度 t")
            let vol = try opt(v, "vol", "体积 V")
            let n = try opt(v, "n", "物质的量 n")
            let blanks = [p, t, vol, n].filter { $0 == nil }.count
            guard blanks == 1 else {
                throw CalcFailure(message: "PV = nRT 要恰好留空一项（要求的那项），其余三项都填上。你现在空了 \(blanks) 项。")
            }
            let r = 8.314
            let tempK = t.map { $0 + 273.15 }
            if let tempK, tempK <= 0 {
                throw CalcFailure(message: "温度不能低于 -273.15℃（绝对零度），检查摄氏温度有没有填错。")
            }
            for (value, name) in [(p, "压强 P"), (vol, "体积 V"), (n, "物质的量 n")] {
                if let value, value <= 0 {
                    throw CalcFailure(message: "「\(name)」必须大于 0。")
                }
            }
            // P 用 kPa、V 用 L 时 R = 8.314 kPa·L/(mol·K)
            let names = ["压强 P", "温度 t", "体积 V", "物质的量 n"]
            let units = ["kPa", "℃", "L", "mol"]
            let pVal = p ?? (n! * r * tempK! / vol!)
            let tVal = t ?? (p! * vol! / (n! * r) - 273.15)
            let vVal = vol ?? (n! * r * tempK! / p!)
            let nVal = n ?? (p! * vol! / (r * tempK!))
            let values = [pVal, tVal, vVal, nVal]
            let missing = [p, t, vol, n].firstIndex { $0 == nil }!
            return CalcOutcome(headline: "\(names[missing]) = \(fmt(values[missing])) \(units[missing])",
                               subheadline: "理想气体状态方程 PV = nRT",
                               steps: ["温度换算：T = t + 273.15 = \(fmt(tVal + 273.15)) K（必须用热力学温度）。",
                                       "P = \(fmt(pVal)) kPa，V = \(fmt(vVal)) L，n = \(fmt(nVal)) mol，R = 8.314 kPa·L/(mol·K)。",
                                       "验算 PV = \(fmt(pVal * vVal))，nRT = \(fmt(nVal * r * (tVal + 273.15)))，两边相等 ✓",
                                       "此状态下气体摩尔体积 Vm = V/n = \(fmt(vVal / nVal)) L/mol。"],
                               warnings: ["同温同压下气体体积比 = 物质的量比（阿伏伽德罗定律），很多题不必代 R。"])
        default:
            let rho = try pos(v, "rho", "气体密度 ρ")
            let vm = try opt(v, "vm", "气体摩尔体积 Vm") ?? 22.4
            guard vm > 0 else { throw CalcFailure(message: "「气体摩尔体积 Vm」必须大于 0，标况填 22.4。") }
            let molar = rho * vm
            return CalcOutcome(headline: "M = \(fmt(molar)) g/mol",
                               subheadline: "由密度求摩尔质量",
                               steps: ["M = ρ·Vm = \(fmt(rho)) g/L × \(fmt(vm)) L/mol = \(fmt(molar)) g/mol。",
                                       "相对密度法：同温同压下 ρ1/ρ2 = M1/M2，对氢气相对密度 D = M/2 = \(fmt(molar / 2))，对空气 D = M/29 = \(fmt(molar / 29))。"])
        }
    }

    /// mode: 0 化合价变化求转移电子 1 电子物质的量与个数 2 氧化剂/还原剂系数比
    static func redox(mode: Int, v: [String: String]) throws -> CalcOutcome {
        switch mode {
        case 0:
            let before = try req(v, "before", "反应前化合价")
            let after = try req(v, "after", "反应后化合价")
            let count = try pos(v, "count", "变价原子个数")
            guard count == count.rounded() else {
                throw CalcFailure(message: "「变价原子个数」应是整数，如 2KMnO4 中 Mn 个数填 2。")
            }
            let delta = after - before
            guard delta != 0 else {
                throw CalcFailure(message: "化合价没变（都是 \(fmt(before))），这个元素没有得失电子，换个变价元素试试。")
            }
            let total = abs(delta) * count
            let isOxidized = delta > 0
            return CalcOutcome(headline: "转移电子 \(fmt(total)) mol（按方程式计量）",
                               subheadline: isOxidized ? "化合价升高，被氧化，作还原剂" : "化合价降低，被还原，作氧化剂",
                               steps: ["每个原子化合价由 \(fmt(before)) 变为 \(fmt(after))，\(isOxidized ? "升高" : "降低") \(fmt(abs(delta))) 价，\(isOxidized ? "失去" : "得到") \(fmt(abs(delta))) 个电子。",
                                       "变价原子共 \(fmt(count)) 个，转移电子总数 = \(fmt(abs(delta))) × \(fmt(count)) = \(fmt(total)) mol（以方程式系数为准）。",
                                       "口诀：升失氧（价升高、失电子、被氧化、是还原剂）；降得还（价降低、得电子、被还原、是氧化剂）。"],
                               warnings: ["氧化剂得电子总数 = 还原剂失电子总数，这是配平氧化还原方程式的核心。"])
        case 1:
            let n = try pos(v, "n", "物质的物质的量")
            let per = try pos(v, "per", "每摩尔物质转移电子数")
            let ne = n * per
            return CalcOutcome(headline: "转移电子 \(fmt(ne)) mol",
                               subheadline: "电子个数 N(e-) = \(fmt(ne * 6.02e23)) 个",
                               steps: ["n(e-) = n(物质) × 每摩尔转移数 = \(fmt(n)) × \(fmt(per)) = \(fmt(ne)) mol。",
                                       "N(e-) = n(e-)·NA = \(fmt(ne)) × 6.02×10^23 = \(fmt(ne * 6.02e23)) 个。",
                                       "注意区分「转移电子数」与「得失电子后所含电子数」，阿伏伽德罗常数题最爱在这里设陷阱。"])
        default:
            let gain = try pos(v, "gain", "氧化剂每分子得电子数")
            let lose = try pos(v, "lose", "还原剂每分子失电子数")
            guard gain == gain.rounded(), lose == lose.rounded(), gain <= 30, lose <= 30 else {
                throw CalcFailure(message: "得/失电子数应是 1~30 的整数（按一个分子或一个离子计）。")
            }
            let g = Int(gain), l = Int(lose)
            let total = lcm(g, l)
            let oxidantCoeff = total / g
            let reductantCoeff = total / l
            return CalcOutcome(headline: "系数比 氧化剂 : 还原剂 = \(oxidantCoeff) : \(reductantCoeff)",
                               subheadline: "共转移电子 \(total) mol（按最小公倍数）",
                               steps: ["得失电子最小公倍数 = lcm(\(g), \(l)) = \(total)。",
                                       "氧化剂系数 = \(total)/\(g) = \(oxidantCoeff)；还原剂系数 = \(total)/\(l) = \(reductantCoeff)。",
                                       "再用观察法配平其他物质，最后查原子守恒与电荷守恒（离子方程式）。"],
                               warnings: ["同一种物质既作氧化剂又作还原剂（歧化）或既是还原剂又是酸时，系数要分开算再相加。"])
        }
    }
}
