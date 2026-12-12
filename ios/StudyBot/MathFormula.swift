// StudyBot v9.1 — 公式渲染（方案 ②：原生 LaTeX → SwiftUI 解析器，不依赖网络 / KaTeX）
// 选型说明：不用 WKWebView + KaTeX——公式列表一次渲染几十条，WebView 又重又闪、
// 离线包还要多带一套 JS；原生解析器零依赖、随包离线、滚动不闪、深浅色自动跟随。
// 与参考实现 /tmp/latex_check.py 同表同规则；兜底规则：渲染结果绝不含裸露 _ \ { }。
// 共用入口（全 App 统一）：
//   - 独立公式：MathFormulaView（分数上下结构、下标/上标 baselineOffset、根号带横线）
//   - 行内/散文：LatexRenderer.renderMixed（$...$ 段与裸 LaTeX 字段转 Unicode 纯文本，可换行）

import SwiftUI

// MARK: - 节点树

enum MathNode: Hashable {
    case text(String)
    case group([MathNode])
    case sub([MathNode])
    case sup([MathNode])
    case fraction([MathNode], [MathNode])
    case sqrt([MathNode])
    case sum([MathNode]?, [MathNode]?)
    case vec([MathNode])
}

// MARK: - 解析器

enum LatexParser {
    /// 反斜杠字符（用 Unicode 标量写法，避免源码里数反斜杠出错）
    static let backslash: Character = "\u{5C}"

    static let greek: [String: String] = [
        "alpha": "α", "beta": "β", "gamma": "γ", "delta": "δ", "epsilon": "ε",
        "varepsilon": "ε", "zeta": "ζ", "eta": "η", "theta": "θ", "vartheta": "ϑ",
        "iota": "ι", "kappa": "κ", "lambda": "λ", "mu": "μ", "nu": "ν", "xi": "ξ",
        "pi": "π", "rho": "ρ", "sigma": "σ", "tau": "τ", "upsilon": "υ",
        "phi": "φ", "varphi": "φ", "chi": "χ", "psi": "ψ", "omega": "ω",
        "Gamma": "Γ", "Delta": "Δ", "Theta": "Θ", "Lambda": "Λ", "Xi": "Ξ",
        "Pi": "Π", "Sigma": "Σ", "Phi": "Φ", "Psi": "Ψ", "Omega": "Ω",
    ]

    static let symbols: [String: String] = [
        "in": "∈", "notin": "∉", "cdot": "·", "times": "×", "div": "÷", "pm": "±",
        "mp": "∓", "leq": "≤", "geq": "≥", "neq": "≠", "approx": "≈", "sim": "∼",
        "simeq": "≃", "iff": "⇔", "implies": "⇒", "perp": "⊥", "parallel": "∥",
        "cdots": "⋯", "ldots": "…", "infty": "∞", "partial": "∂", "nabla": "∇",
        "cup": "∪", "cap": "∩", "subset": "⊂", "supset": "⊃", "subseteq": "⊆",
        "emptyset": "∅", "forall": "∀", "exists": "∃", "rightarrow": "→",
        "leftarrow": "←", "Rightarrow": "⇒", "Leftarrow": "⇐", "to": "→",
        "angle": "∠", "triangle": "△", "degree": "°", "prime": "′",
        // 2026-12-13 字母乱码大修：此前缺 le/ge/dfrac 等常用命令，未知命令被静默
        // 丢弃，$3\\le l\\le3\\sqrt{3}$ 渲染成「3 l3√(3)」。下表与安卓 SYMBOLS 同步，
        // 新增命令须先过 scripts/garbled_text_audit.py 闸门（未知命令拦截入库）。
        "le": "≤", "ge": "≥", "ne": "≠", "leqslant": "≤", "geqslant": "≥",
        "mid": "|", "odot": "⊙", "complement": "∁", "propto": "∝",
        "langle": "⟨", "rangle": "⟩", "neg": "¬", "dots": "…", "cong": "≅",
        "int": "∫", "gg": "≫", "ll": "≪", "bmod": " mod ", "quad": " ", "qquad": "  ",
        "varnothing": "∅", "nmid": "∤", "nparallel": "∦", "because": "∵", "therefore": "∴",
        // \circ 在本题库中只作角度单位（90^\circ），按度数渲染
        "circ": "°",
    ]

    static let blackboard: [String: String] = [
        "N": "ℕ", "Z": "ℤ", "Q": "ℚ", "R": "ℝ", "C": "ℂ",
    ]

    static let words: Set<String> = [
        "sin", "cos", "tan", "cot", "sec", "csc", "log", "ln", "lg", "lim",
        "max", "min", "exp", "arcsin", "arccos", "arctan",
    ]

    /// 解析：先把 JSON 双重转义残留的双反斜杠归一为单反斜杠（向量库 $...$ 段有此情况）。
    static func parse(_ raw: String) -> [MathNode] {
        var s = raw
        let double = String([backslash, backslash])
        let single = String(backslash)
        while s.contains(double) { s = s.replacingOccurrences(of: double, with: single) }
        var parser = Parser(Array(s))
        return parser.parse()
    }

    struct Parser {
        var chars: [Character]
        var i: Int = 0
        var inCases = false

        init(_ chars: [Character]) { self.chars = chars }

        mutating func parse(stop: Character? = nil) -> [MathNode] {
            var out: [MathNode] = []
            while i < chars.count {
                let c = chars[i]
                if let stop, c == stop { i += 1; return out }
                if c == LatexParser.backslash {
                    out.append(contentsOf: command())
                } else if c == "{" {
                    i += 1
                    out.append(.group(parse(stop: "}")))
                } else if c == "_" {
                    i += 1
                    out.append(.sub(scriptArg()))
                } else if c == "^" {
                    i += 1
                    out.append(.sup(scriptArg()))
                } else if c == "'" {
                    i += 1
                    out.append(.text("′"))
                } else if c == "&" && inCases {
                    i += 1
                    out.append(.text("，"))
                } else {
                    i += 1
                    out.append(.text(String(c)))
                }
            }
            return out
        }

        /// 上/下标参数：{...} 分组、\命令（如 ^\circ、_\text{甲}）、单个字符
        mutating func scriptArg() -> [MathNode] {
            if i < chars.count, chars[i] == "{" {
                i += 1
                return parse(stop: "}")
            }
            if i < chars.count, chars[i] == LatexParser.backslash {
                return command()
            }
            if i < chars.count {
                let ch = chars[i]
                i += 1
                return [.text(String(ch))]
            }
            return []
        }

        mutating func braced() -> [MathNode] {
            if i < chars.count, chars[i] == "{" {
                i += 1
                return parse(stop: "}")
            }
            return scriptArg()
        }

        mutating func command() -> [MathNode] {
            i += 1 // 跳过反斜杠
            guard i < chars.count else { return [] }
            let c = chars[i]
            if !c.isLetter {
                i += 1
                if c == "," || c == ";" || c == ":" || c == " " { return [.text(" ")] }
                if c == "{" || c == "}" { return [.text(String(c))] }
                if c == LatexParser.backslash { return [.text(inCases ? "；" : " ")] }
                return [.text(String(c))]
            }
            let start = i
            while i < chars.count, chars[i].isLetter { i += 1 }
            let name = String(chars[start..<i])
            switch name {
            case "frac", "dfrac", "tfrac", "cfrac":
                return [.fraction(braced(), braced())]
            case "sqrt":
                var index = ""
                if i < chars.count, chars[i] == "[" {
                    i += 1
                    while i < chars.count, chars[i] != "]" {
                        index.append(chars[i]); i += 1
                    }
                    if i < chars.count { i += 1 }
                }
                let root = MathNode.sqrt(braced())
                if index.isEmpty || index == "2" { return [root] }
                // 三次根等：指数以 Unicode 上标前置（³√），不再静默丢弃
                let sup: [Character: Character] = LatexRenderer.supMap
                let idx = String(index.map { sup[$0] ?? $0 })
                return [.text(idx), root]
            case "bar", "overline":
                return [.group(braced()), .text("\u{304}")]
            case "hat", "widehat":
                return [.group(braced()), .text("\u{302}")]
            case "binom":
                let n = braced(); let k = braced()
                return [.text("C"), .sub(k), .sup(n)]
            case "begin":
                _ = braced(); inCases = true
                return [.text("{")]
            case "end":
                _ = braced(); inCases = false
                return [.text("}")]
            case "sum":
                var sub: [MathNode]?
                var sup: [MathNode]?
                if i < chars.count, chars[i] == "_" { i += 1; sub = scriptArg() }
                if i < chars.count, chars[i] == "^" { i += 1; sup = scriptArg() }
                return [.sum(sub, sup)]
            case "vec", "overrightarrow":
                return [.vec(braced())]
            case "text", "mathrm", "mathbf", "mathit", "boldsymbol", "mathcal",
                 "operatorname", "textbf", "textit":
                return [.group(braced())]
            case "mathbb":
                let arg = braced()
                let txt = LatexRenderer.plain(nodes: arg)
                return [.text(LatexParser.blackboard[txt] ?? txt)]
            case "left", "right":
                return [] // 定界符本身随后作为普通字符出现
            case "displaystyle", "textstyle", "limits", "nolimits":
                return []
            default:
                if let g = LatexParser.greek[name] { return [.text(g)] }
                if let s = LatexParser.symbols[name] { return [.text(s)] }
                if LatexParser.words.contains(name) { return [.text(name)] }
                return [] // 未知命令直接丢弃命令名，绝不把反斜杠漏到界面上
            }
        }
    }
}

// MARK: - 纯文本渲染（Unicode 下标/上标，用于可换行的散文与条件/备注）

enum LatexRenderer {
    static let subMap: [Character: Character] = [
        "0": "₀", "1": "₁", "2": "₂", "3": "₃", "4": "₄", "5": "₅", "6": "₆", "7": "₇", "8": "₈", "9": "₉",
        "+": "₊", "-": "₋", "=": "₌", "(": "₍", ")": "₎",
        "a": "ₐ", "e": "ₑ", "h": "ₕ", "i": "ᵢ", "k": "ₖ", "l": "ₗ", "m": "ₘ",
        "n": "ₙ", "o": "ₒ", "p": "ₚ", "r": "ᵣ", "s": "ₛ", "t": "ₜ", "u": "ᵤ", "v": "ᵥ", "x": "ₓ",
    ]

    static let supMap: [Character: Character] = [
        "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴", "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹",
        "+": "⁺", "-": "⁻", "=": "⁼", "(": "⁽", ")": "⁾",
        "a": "ᵃ", "b": "ᵇ", "c": "ᶜ", "d": "ᵈ", "e": "ᵉ", "f": "ᶠ", "g": "ᵍ", "h": "ʰ",
        "i": "ⁱ", "j": "ʲ", "k": "ᵏ", "l": "ˡ", "m": "ᵐ", "n": "ⁿ", "o": "ᵒ", "p": "ᵖ",
        "r": "ʳ", "s": "ˢ", "t": "ᵗ", "u": "ᵘ", "v": "ᵛ", "w": "ʷ", "x": "ˣ", "y": "ʸ", "z": "ᶻ",
    ]

    static let combiningArrow = "\u{20D7}"

    static func plain(_ latex: String) -> String {
        plain(nodes: LatexParser.parse(latex))
    }

    static func plain(nodes: [MathNode]) -> String {
        var out = ""
        for node in nodes {
            switch node {
            case .text(let s):
                out += s
            case .group(let children):
                out += plain(nodes: children)
            case .sub(let children):
                out += scriptText(children, map: subMap, open: "₍", close: "₎")
            case .sup(let children):
                // 度数符号本身已是上标形态，不再套 ⁽⁾
                let raw = plain(nodes: children)
                out += (raw == "°") ? "°" : scriptText(children, map: supMap, open: "⁽", close: "⁾")
            case .fraction(let num, let den):
                out += "(" + plain(nodes: num) + ")/(" + plain(nodes: den) + ")"
            case .sqrt(let children):
                let inner = plain(nodes: children)
                // 简单被开方数不带括号：√3 而非 √(3)（Victoria 截图乱码类）；
                // 复合式保留括号标明范围：√(2gh)
                let simple = inner.range(
                    of: "^[0-9]+(\\.[0-9]+)?$|^[A-Za-zα-ωΑ-Ω]$",
                    options: .regularExpression) != nil
                out += simple ? "√" + inner : "√(" + inner + ")"
            case .sum(let sub, let sup):
                out += "∑"
                if let sub { out += scriptText(sub, map: subMap, open: "₍", close: "₎") }
                if let sup { out += scriptText(sup, map: supMap, open: "⁽", close: "⁾") }
            case .vec(let children):
                let txt = plain(nodes: children)
                out += txt.isEmpty ? txt : txt + combiningArrow
            }
        }
        return out
    }

    /// 无 Unicode 下标/上标的字符（如 q、甲）用 ₍₎ / ⁽⁾ 包裹，不丢失上下标信息
    private static func scriptText(_ nodes: [MathNode], map: [Character: Character],
                                   open: String, close: String) -> String {
        let raw = plain(nodes: nodes)
        var out = ""
        for ch in raw {
            if ch == " " { out += " "; continue }
            if let mapped = map[ch] { out += String(mapped) } else { out += open + String(ch) + close }
        }
        return out
    }

    /// HTML 实体解码（防御层）：数据层已由闸门脚本拦截实体，此处保证任何
    /// 残留实体（如 SVG 文本 B&#x27;）在界面/PDF 上也不以乱码呈现。
    static func decodeEntities(_ s: String) -> String {
        guard s.contains("&") else { return s }
        var out = s
        let named: [(String, String)] = [
            ("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&apos;", "′"),
            ("&nbsp;", " "), ("&le;", "≤"), ("&ge;", "≥"), ("&ne;", "≠"),
            ("&times;", "×"), ("&divide;", "÷"), ("&plusmn;", "±"),
            ("&deg;", "°"), ("&prime;", "′"), ("&middot;", "·"),
            ("&hellip;", "…"), ("&amp;", "&"),
        ]
        for (k, v) in named { out = out.replacingOccurrences(of: k, with: v) }
        // 数字实体 &#x27; / &#39;：撇号统一为数学撇 ′，其余按码点解码
        if let re = try? NSRegularExpression(
            pattern: "&#(x[0-9a-fA-F]+|[0-9]+);") {
            var result = ""
            var last = out.startIndex
            let ns = out as NSString
            for m in re.matches(in: out, range: NSRange(location: 0, length: ns.length)) {
                guard let r = Range(m.range, in: out),
                      let gr = Range(m.range(at: 1), in: out) else { continue }
                result += out[last..<r.lowerBound]
                let body = String(out[gr])
                let code = body.hasPrefix("x")
                    ? UInt32(body.dropFirst(), radix: 16) : UInt32(body)
                if code == 39 {
                    result += "′"
                } else if let code, let scalar = Unicode.Scalar(code) {
                    result += String(Character(scalar))
                }
                last = r.upperBound
            }
            if last < out.endIndex { result += out[last...] }
            out = result
        }
        return out
    }

    /// 散文混排：$...$ 段按公式转；其余段含反斜杠或 _ / ^ 记号时整段按公式转，否则原文。
    static func renderMixed(_ s: String) -> String {
        guard !s.isEmpty else { return "" }
        let parts = decodeEntities(s).components(separatedBy: "$")
        var out = ""
        for (idx, seg) in parts.enumerated() {
            if idx % 2 == 1 {
                out += plain(seg)
            } else if seg.contains(LatexParser.backslash) || seg.contains("^")
                        || segContainsSubscript(seg) {
                out += plain(seg)
            } else {
                out += seg
            }
        }
        // 独立变量 l 显示为 ℓ，与大写 I / 数字 1 彻底区分（侧棱长为 ℓ）
        return out.replacingOccurrences(
            of: "(?<![A-Za-z])l(?![A-Za-z])", with: "ℓ",
            options: .regularExpression)
    }

    private static func segContainsSubscript(_ seg: String) -> Bool {
        let chars = Array(seg)
        for (idx, ch) in chars.enumerated() where ch == "_" {
            if idx + 1 < chars.count {
                let next = chars[idx + 1]
                if next.isLetter || next.isNumber || next == "{" { return true }
            }
        }
        return false
    }

    /// 兜底校验：渲染结果含裸露 _ \ { } 即不合格
    static func containsRawLatex(_ rendered: String) -> Bool {
        rendered.contains("_") || rendered.contains(LatexParser.backslash)
            || rendered.contains("{") || rendered.contains("}")
    }
}

// MARK: - 富文本公式视图（独立公式用：分数上下结构、真下标/上标）

struct MathFormulaView: View {
    var latex: String
    var fontSize: CGFloat = 17

    var body: some View {
        ViewThatFits(in: .horizontal) {
            formulaRow(fontSize: fontSize)
            formulaRow(fontSize: fontSize * 0.82)
        }
        .accessibilityLabel(LatexRenderer.plain(latex))
    }

    private func formulaRow(fontSize: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 0) {
            ForEach(Array(LatexParser.parse(latex).enumerated()), id: \.offset) { _, node in
                MathNodeView(node: node, fontSize: fontSize)
            }
        }
    }
}

struct MathNodeView: View {
    var node: MathNode
    var fontSize: CGFloat

    var body: some View {
        switch node {
        case .text(let s):
            Text(s).font(.system(size: fontSize))
        case .group(let children):
            HStack(spacing: 0) {
                ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                    MathNodeView(node: child, fontSize: fontSize)
                }
            }
        case .sub(let children):
            HStack(spacing: 0) {
                ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                    MathNodeView(node: child, fontSize: fontSize * 0.7)
                }
            }
            .baselineOffset(-fontSize * 0.25)
        case .sup(let children):
            // 度数符号本身已是上标形态，不再抬升
            if LatexRenderer.plain(nodes: children) == "°" {
                Text("°").font(.system(size: fontSize))
            } else {
                HStack(spacing: 0) {
                    ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                        MathNodeView(node: child, fontSize: fontSize * 0.7)
                    }
                }
                .baselineOffset(fontSize * 0.35)
            }
        case .fraction(let num, let den):
            // 横线只覆盖分子/分母较宽者：不用贪婪 Rectangle 撑满整行，
            // 以 VStack 自身宽度（=较宽一行）为横线长度，居中紧凑。
            VStack(spacing: 3) {
                HStack(spacing: 0) {
                    ForEach(Array(num.enumerated()), id: \.offset) { _, child in
                        MathNodeView(node: child, fontSize: fontSize * 0.85)
                    }
                }
                HStack(spacing: 0) {
                    ForEach(Array(den.enumerated()), id: \.offset) { _, child in
                        MathNodeView(node: child, fontSize: fontSize * 0.85)
                    }
                }
            }
            .padding(.horizontal, 3)
            .overlay(alignment: .center) {
                Rectangle().fill(Color.primary).frame(height: 1)
            }
            .fixedSize(horizontal: true, vertical: false)
        case .sqrt(let children):
            HStack(alignment: .top, spacing: 0) {
                Text("√").font(.system(size: fontSize))
                HStack(spacing: 0) {
                    ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                        MathNodeView(node: child, fontSize: fontSize)
                    }
                }
                .padding(.top, 2)
                .overlay(alignment: .top) {
                    Rectangle().fill(Color.primary).frame(height: 1)
                }
                .fixedSize(horizontal: true, vertical: false)
            }
        case .sum(let sub, let sup):
            HStack(alignment: .center, spacing: 1) {
                VStack(spacing: 0) {
                    if let sup {
                        HStack(spacing: 0) {
                            ForEach(Array(sup.enumerated()), id: \.offset) { _, child in
                                MathNodeView(node: child, fontSize: fontSize * 0.62)
                            }
                        }
                    }
                    Text("∑").font(.system(size: fontSize))
                    if let sub {
                        HStack(spacing: 0) {
                            ForEach(Array(sub.enumerated()), id: \.offset) { _, child in
                                MathNodeView(node: child, fontSize: fontSize * 0.62)
                            }
                        }
                    }
                }
            }
        case .vec(let children):
            Text(LatexRenderer.plain(nodes: children) + LatexRenderer.combiningArrow)
                .font(.system(size: fontSize))
        }
    }
}
