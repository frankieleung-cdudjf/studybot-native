import SwiftUI

// MARK: - 教材规范数学文本排版
// 与教材书籍一模一样：分数真横杠（只覆盖分子分母、居中紧凑）、
// 根号横线全覆盖被开方数、指数右上标、下标右下小字、向量箭头在
// 字母上方；LaTeX 记号（\frac \sqrt \pi \alpha 等）与 $ 定界符
// 一律转成规范符号，绝不把反斜杠、$、^、_ 原样糊在界面上。
// 无记号的纯文本退化为普通 Text（正常换行）。

struct MathText: View {
    var text: String
    var size: CGFloat = 17
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1
    private var scaledSize: CGFloat { min(size * scale, size * 1.6) }
    var weight: Font.Weight = .regular
    var color: Color = .primary

    private var hasMarkup: Bool {
        text.contains("\\") || text.contains("^") || text.contains("_")
            || text.contains("$") || text.contains("√") || text.contains("∛")
    }

    var body: some View {
        if hasMarkup {
            MathFlowLayout(spacing: 2, lineSpacing: 5) {
                ForEach(Array(MathToken.flatten(text).enumerated()),
                        id: \.offset) { _, token in
                    MathTokenView(token: token, size: scaledSize,
                                  weight: weight, color: color)
                }
            }
        } else {
            Text(text)
                .font(.system(size: scaledSize, weight: weight))
                .foregroundStyle(color)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

indirect enum MathToken {
    case text(String)
    case frac([MathToken], [MathToken])
    case sqrt([MathToken], [MathToken]?)   // 被开方数, 根指数
    case sup([MathToken])
    case sub([MathToken])
    case vec([MathToken])
    case overline([MathToken])

    static func flatten(_ s: String) -> [MathToken] {
        var parser = MathParser(chars: Array(s))
        return parser.parseSequence(end: nil).flatMap { token -> [MathToken] in
            if case .text(let t) = token { return chunk(t).map { .text($0) } }
            return [token]
        }
    }

    private static func chunk(_ t: String) -> [String] {
        var out: [String] = []
        var cur = ""
        for ch in t {
            cur.append(ch)
            if "，。；：、,. ;:".contains(ch) || cur.count >= 12 {
                out.append(cur); cur = ""
            }
        }
        if !cur.isEmpty { out.append(cur) }
        return out
    }
}

private struct MathParser {
    var chars: [Character]
    var i: Int = 0

    private static let symbolMap: [String: String] = [
        "ne": "≠", "neq": "≠", "le": "≤", "leq": "≤", "leqslant": "≤",
        "ge": "≥", "geq": "≥", "geqslant": "≥",
        "pi": "π", "alpha": "α", "beta": "β", "gamma": "γ", "Gamma": "Γ",
        "delta": "δ", "Delta": "Δ", "epsilon": "ε", "zeta": "ζ", "eta": "η",
        "theta": "θ", "vartheta": "ϑ", "lambda": "λ", "mu": "μ", "nu": "ν",
        "xi": "ξ", "rho": "ρ", "sigma": "σ", "tau": "τ", "varphi": "φ",
        "phi": "φ", "Phi": "Φ", "chi": "χ", "psi": "ψ", "Psi": "Ψ",
        "omega": "ω", "Omega": "Ω",
        "cdot": "·", "times": "×", "div": "÷", "pm": "±", "mp": "∓",
        "infty": "∞", "Rightarrow": "⇒", "nRightarrow": "⇏",
        "Leftrightarrow": "⇔", "iff": "⇔",
        "rightarrow": "→", "to": "→", "leftarrow": "←",
        "sum": "Σ", "prod": "Π", "int": "∫",
        "in": "∈", "notin": "∉", "cup": "∪", "cap": "∩",
        "subset": "⊂", "subseteq": "⊆", "subsetneqq": "⊊",
        "perp": "⊥", "parallel": "∥", "angle": "∠", "triangle": "△",
        "approx": "≈", "equiv": "≡", "sim": "∼", "cong": "≅",
        "forall": "∀", "exists": "∃", "neg": "¬",
        "emptyset": "∅", "varnothing": "∅", "complement": "∁",
        "mid": "|", "prime": "′", "circ": "∘", "degree": "°",
        "cdots": "…", "ldots": "…", "dots": "…",
        "odot": "⊙", "oplus": "⊕", "otimes": "⊗",
        "sin": "sin", "cos": "cos", "tan": "tan", "cot": "cot",
        "arcsin": "arcsin", "arccos": "arccos", "arctan": "arctan",
        "log": "log", "ln": "ln", "lg": "lg",
        "min": "min", "max": "max", "lim": "lim",
    ]

    private static let blackboardMap: [String: String] = [
        "R": "ℝ", "N": "ℕ", "Z": "ℤ", "Q": "ℚ", "C": "ℂ",
    ]

    mutating func parseSequence(end: Character?) -> [MathToken] {
        var tokens: [MathToken] = []
        var buf = ""
        func flush() {
            if !buf.isEmpty { tokens.append(.text(buf)); buf = "" }
        }
        while i < chars.count {
            let ch = chars[i]
            if let end, ch == end { i += 1; break }
            switch ch {
            case "$":
                i += 1   // $ 定界符不显示
            case "\\":
                flush()
                tokens.append(contentsOf: parseCommand())
            case "^", "_":
                flush()
                i += 1
                let inner = parseScriptArgument()
                tokens.append(ch == "^" ? .sup(inner) : .sub(inner))
            case "{":
                flush()
                i += 1
                tokens.append(contentsOf: parseSequence(end: "}"))
            case "}":
                i += 1   // 残余花括号不显示
            case "√", "∛":
                flush()
                i += 1
                let index: [MathToken]? = ch == "∛" ? [.text("3")] : nil
                tokens.append(.sqrt(parseRadicand(), index))
            default:
                buf.append(ch); i += 1
            }
        }
        flush()
        return tokens
    }

    /// {组} 或单个字符/命令（上标、下标、根号的参数）
    private mutating func parseScriptArgument() -> [MathToken] {
        guard i < chars.count else { return [] }
        if chars[i] == "{" {
            i += 1
            return parseSequence(end: "}")
        }
        if chars[i] == "\\" { return parseCommand() }
        let ch = chars[i]; i += 1
        // 负指数 ^{-1} 已走组；^-1 这类连写把符号与数字一起收
        if (ch == "-" || ch == "−" || ch == "+"), i < chars.count,
           chars[i].isNumber {
            var s = String(ch)
            while i < chars.count, chars[i].isNumber {
                s.append(chars[i]); i += 1
            }
            return [.text(s)]
        }
        return [.text(String(ch))]
    }

    /// √ 后的被开方数：(…) 整组，或字母数字连写（√ab、√16），
    /// 遇 sin/cos/tan/log 等函数名停下（√2sinα 只开 2）。
    private mutating func parseRadicand() -> [MathToken] {
        guard i < chars.count else { return [] }
        if chars[i] == "(" {
            i += 1
            return parseSequence(end: ")")
        }
        if chars[i] == "{" {
            i += 1
            return parseSequence(end: "}")
        }
        var s = ""
        while i < chars.count {
            let ch = chars[i]
            guard ch.isNumber || (ch.isLetter && ch.isASCII)
                    || "αβγδθλμπφω".contains(ch) else { break }
            let rest = String(chars[i...])
            if !s.isEmpty, ["sin", "cos", "tan", "log", "ln"].contains(
                where: { rest.hasPrefix($0) }) { break }
            s.append(ch); i += 1
        }
        if s.isEmpty, i < chars.count {
            s.append(chars[i]); i += 1
        }
        return [.text(s)]
    }

    private mutating func parseGroup() -> [MathToken] {
        guard i < chars.count, chars[i] == "{" else {
            return parseScriptArgument()
        }
        i += 1
        return parseSequence(end: "}")
    }

    private mutating func parseCommand() -> [MathToken] {
        // 调用时 chars[i] == "\\"
        i += 1
        guard i < chars.count else { return [] }
        if !chars[i].isLetter {
            let ch = chars[i]; i += 1
            // \, \; \: \  转空格；\! 不显示；\\ 转空格
            return ch == "!" ? [] : [.text(" ")]
        }
        var word = ""
        while i < chars.count, chars[i].isLetter {
            word.append(chars[i]); i += 1
        }
        switch word {
        case "frac", "dfrac", "tfrac":
            let num = parseGroup()
            let den = parseGroup()
            return [.frac(num, den)]
        case "sqrt":
            var index: [MathToken]? = nil
            if i < chars.count, chars[i] == "[" {
                i += 1
                index = parseSequence(end: "]")
            }
            return [.sqrt(parseGroup(), index)]
        case "overrightarrow", "vec":
            return [.vec(parseGroup())]
        case "overline":
            return [.overline(parseGroup())]
        case "bar":
            let inner = parseGroup()
            if inner.count == 1, case .text(let t) = inner[0], t.count == 1 {
                return [.text(t + "\u{0304}")]   // x̄
            }
            return [.overline(inner)]
        case "hat", "widehat":
            let inner = parseGroup()
            if inner.count == 1, case .text(let t) = inner[0], t.count == 1 {
                return [.text(t + "\u{0302}")]   // x̂
            }
            return inner
        case "text", "mathrm", "mathbf", "mathit", "boldsymbol",
             "operatorname", "mathcal", "mathbb":
            let inner = parseGroup()
            if word == "mathbb", inner.count == 1,
               case .text(let t) = inner[0],
               let mapped = Self.blackboardMap[t] {
                return [.text(mapped)]
            }
            return inner
        case "begin", "end":
            _ = parseGroup()
            return []
        case "left", "right", "big", "bigl", "bigr", "Big", "Bigl",
             "Bigr", "displaystyle", "limits", "nolimits":
            return []
        case "quad":
            return [.text(" ")]
        case "qquad":
            return [.text("  ")]
        default:
            if let mapped = Self.symbolMap[word] {
                return [.text(mapped)]
            }
            return [.text(word)]   // 未知命令只留词本身，不露反斜杠
        }
    }
}

struct MathTokenView: View {
    var token: MathToken
    var size: CGFloat
    var weight: Font.Weight
    var color: Color

    var body: some View {
        switch token {
        case .text(let t):
            Text(t)
                .font(.system(size: size, weight: weight))
                .foregroundStyle(color)
        case .frac(let num, let den):
            VStack(spacing: 1) {
                tokenRow(num, size: size * 0.82)
                Rectangle()
                    .fill(color)
                    .frame(height: max(1, size * 0.06))
                tokenRow(den, size: size * 0.82)
            }
            .fixedSize()
            .padding(.horizontal, 2)
        case .sqrt(let inner, let index):
            HStack(alignment: .center, spacing: 0) {
                if let index {
                    tokenRow(index, size: size * 0.55)
                        .offset(x: size * 0.18, y: -size * 0.42)
                }
                Text("√")
                    .font(.system(size: size * 1.08, weight: weight))
                    .foregroundStyle(color)
                VStack(spacing: 0) {
                    Rectangle()
                        .fill(color)
                        .frame(height: max(1, size * 0.06))
                    tokenRow(inner, size: size * 0.92)
                        .padding(.horizontal, 2)
                }
                .fixedSize()
            }
            .padding(.horizontal, 1)
        case .sup(let inner):
            tokenRow(inner, size: size * 0.68)
                .offset(y: -size * 0.38)
        case .sub(let inner):
            tokenRow(inner, size: size * 0.68)
                .offset(y: size * 0.24)
        case .vec(let inner):
            VStack(spacing: -size * 0.22) {
                Text("→")
                    .font(.system(size: size * 0.72, weight: weight))
                    .foregroundStyle(color)
                tokenRow(inner, size: size)
            }
            .fixedSize()
        case .overline(let inner):
            VStack(spacing: 1) {
                Rectangle()
                    .fill(color)
                    .frame(height: max(1, size * 0.06))
                tokenRow(inner, size: size)
            }
            .fixedSize()
        }
    }

    private func tokenRow(_ tokens: [MathToken], size: CGFloat) -> some View {
        HStack(spacing: 1) {
            ForEach(Array(tokens.enumerated()), id: \.offset) { _, t in
                MathTokenView(token: t, size: size, weight: weight,
                              color: color)
            }
        }
    }
}

/// 简单流式换行布局（分数、根式与文本混排）
struct MathFlowLayout: Layout {
    var spacing: CGFloat = 2
    var lineSpacing: CGFloat = 5

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews,
                      cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 320
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0
        for sub in subviews {
            let s = sub.sizeThatFits(.unspecified)
            if x > 0 && x + s.width > maxWidth {
                x = 0
                y += lineHeight + lineSpacing
                lineHeight = 0
            }
            x += s.width + spacing
            lineHeight = max(lineHeight, s.height)
        }
        return CGSize(width: maxWidth, height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize,
                       subviews: Subviews, cache: inout ()) {
        // 先分行，再按行高居中放置（分数比普通字高）
        var lines: [[Int]] = [[]]
        var x = bounds.minX
        for (idx, sub) in subviews.enumerated() {
            let s = sub.sizeThatFits(.unspecified)
            if x > bounds.minX && x + s.width > bounds.maxX {
                lines.append([])
                x = bounds.minX
            }
            lines[lines.count - 1].append(idx)
            x += s.width + spacing
        }
        var y = bounds.minY
        for line in lines {
            let lineHeight = line
                .map { subviews[$0].sizeThatFits(.unspecified).height }
                .max() ?? 0
            var lx = bounds.minX
            for idx in line {
                let s = subviews[idx].sizeThatFits(.unspecified)
                subviews[idx].place(
                    at: CGPoint(x: lx,
                                y: y + (lineHeight - s.height) / 2),
                    proposal: ProposedViewSize(s))
                lx += s.width + spacing
            }
            y += lineHeight + lineSpacing
        }
    }
}
