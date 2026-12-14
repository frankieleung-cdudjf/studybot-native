// StudyBot v9.1 — 公式渲染（方案 ②：原生 LaTeX → SwiftUI 解析器，不依赖网络 / KaTeX）
// 选型说明：不用 WKWebView + KaTeX——公式列表一次渲染几十条，WebView 又重又闪、
// 离线包还要多带一套 JS；原生解析器零依赖、随包离线、滚动不闪、深浅色自动跟随。
// 与参考实现 /tmp/latex_check.py 同表同规则；兜底规则：渲染结果绝不含裸露 _ \ { }。
// 共用入口（全 App 统一）：
//   - 独立公式：MathFormulaView（分数上下结构、下标/上标 baselineOffset、根号带横线）
//   - 行内/散文：RichMathText（散文与 $...$ 公式混排流式换行，分数上下结构、
//     向量箭头、cases 方程组大括号多行；纯文本斜杠分数自动转上下结构）
//   - 纯文本兜底：LatexRenderer.renderMixed（列表截断行/PDF/无障碍，分数上标⁄下标式）

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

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
    /// \begin{cases} 方程组/分段函数：每行一组节点，渲染为大括号多行
    case cases([[MathNode]])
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
        // 2026-12-14 全局符号整改：化学箭头/可逆/气体沉淀、ℓ、≡ 等此前
        // 不在表内被静默丢弃（\\xrightarrow 条件、\\rightleftharpoons、
        // \\uparrow/\\downarrow、\\ell、\\equiv 共百余处）。与安卓同步。
        "ell": "ℓ", "equiv": "≡", "uparrow": "↑", "downarrow": "↓",
        "rightleftharpoons": "⇌", "colon": ":", "frown": "⌒",
        "cdotp": "·", "gets": "←", "mapsto": "↦", "ast": "*", "star": "⋆",
        "oplus": "⊕", "otimes": "⊗", "wedge": "∧", "vee": "∨",
        "land": "∧", "lor": "∨", "ni": "∋", "setminus": "∖",
        "smallsetminus": "∖",
    ]

    static let blackboard: [String: String] = [
        "N": "ℕ", "Z": "ℤ", "Q": "ℚ", "R": "ℝ", "C": "ℂ",
    ]

    static let words: Set<String> = [
        "sin", "cos", "tan", "cot", "sec", "csc", "log", "ln", "lg", "lim",
        "max", "min", "exp", "arcsin", "arccos", "arctan",
    ]

    static let structuralCommands: Set<String> = [
        "frac", "dfrac", "tfrac", "cfrac", "sqrt", "bar", "overline", "hat",
        "widehat", "binom", "begin", "end", "sum", "vec", "overrightarrow",
        "text", "mathrm", "mathbf", "mathit", "boldsymbol", "mathcal",
        "operatorname", "textbf", "textit", "mathbb", "left", "right",
        "displaystyle", "textstyle", "limits", "nolimits",
        "xrightarrow", "xrightleftharpoons", "xlongequal", "overset",
        "ddot", "pmod", "underline", "tilde", "widetilde",
    ]

    static func isKnownCommand(_ name: String) -> Bool {
        structuralCommands.contains(name) || greek[name] != nil
            || symbols[name] != nil || words.contains(name)
    }

    /// 解析。不再全局把双反斜杠折叠为单反斜杠：cases 的行分隔符本身就是
    /// 双反斜杠，折叠会把方程组多行并成一行。JSON 双重转义残留的
    /// 双反斜杠+已知命令（如 \\frac、\\begin）在 command() 里识别归一；
    /// 双反斜杠+未知词按换行/行分隔处理。
    static func parse(_ raw: String) -> [MathNode] {
        var parser = Parser(Array(raw))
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
                out.append(contentsOf: parseOne())
            }
            return out
        }

        /// 解析一个记号（命令/分组/上下标/单字符），调用方保证 i < chars.count
        mutating func parseOne() -> [MathNode] {
            let c = chars[i]
            if c == LatexParser.backslash {
                return command()
            } else if c == "{" {
                i += 1
                return [.group(parse(stop: "}"))]
            } else if c == "_" {
                i += 1
                return [.sub(scriptArg())]
            } else if c == "^" {
                i += 1
                return [.sup(scriptArg())]
            } else if c == "'" {
                i += 1
                return [.text("′")]
            } else if c == "&" && inCases {
                i += 1
                return [.text("，")]
            } else {
                i += 1
                return [.text(String(c))]
            }
        }

        /// 从 index 起连续字母组成的词（命令名探查，不移动 i）
        func wordAfter(_ index: Int) -> String {
            var j = index
            while j < chars.count, chars[j].isLetter { j += 1 }
            return j > index ? String(chars[index..<j]) : ""
        }

        /// 当前位置是否为 \\end / \end（cases 结束，双重转义兼容）
        func isEndCommandAhead() -> Bool {
            guard i < chars.count, chars[i] == LatexParser.backslash else { return false }
            var j = i + 1
            if j < chars.count, chars[j] == LatexParser.backslash { j += 1 }
            return wordAfter(j) == "end"
        }

        mutating func consumeEndCommand() {
            if i + 1 < chars.count, chars[i + 1] == LatexParser.backslash { i += 1 }
            _ = command()
        }

        /// 当前位置是否为 cases 行分隔符：双反斜杠且其后不是已知命令
        /// （双反斜杠+已知命令是双重转义的单命令，如 \\frac，不是换行）
        func isRowSeparatorAhead() -> Bool {
            guard i + 1 < chars.count, chars[i] == LatexParser.backslash,
                  chars[i + 1] == LatexParser.backslash else { return false }
            return !LatexParser.isKnownCommand(wordAfter(i + 2))
        }

        /// \begin{cases} ... \end{cases}：按行分隔符切行，& 对齐符转间距。
        /// 双重转义数据行分隔为四反斜杠，会切出空行，末尾统一过滤。
        mutating func parseCasesRows() -> [[MathNode]] {
            let savedInCases = inCases
            inCases = true
            var rows: [[MathNode]] = []
            var current: [MathNode] = []
            while i < chars.count {
                if isEndCommandAhead() {
                    consumeEndCommand()
                    break
                }
                if isRowSeparatorAhead() {
                    i += 2
                    rows.append(current)
                    current = []
                    skipRowSpacingArg()
                    continue
                }
                if chars[i] == "&" {
                    i += 1
                    current.append(.text("   "))
                    continue
                }
                current.append(contentsOf: parseOne())
            }
            rows.append(current)
            inCases = savedInCases
            let cleaned = rows.filter {
                !LatexRenderer.plain(nodes: $0)
                    .trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
            return cleaned.isEmpty ? [[]] : cleaned
        }

        /// 行分隔后可选的间距参数 \\[6pt]；只跳过明确的尺寸写法，
        /// 避免误吃下一行开头的区间 [0,1]。
        mutating func skipRowSpacingArg() {
            guard i < chars.count, chars[i] == "[" else { return }
            var j = i + 1
            var body = ""
            while j < chars.count, chars[j] != "]" {
                body.append(chars[j])
                j += 1
            }
            guard j < chars.count else { return }
            let isDimension = body.contains("pt") || body.contains("em")
                || body.contains("ex")
            let allowed = Set<Character>("0123456789.ptemx ")
            if isDimension, body.allSatisfy({ allowed.contains($0) }) {
                i = j + 1
            }
        }

        /// 上/下标参数：{...} 分组、(...) 平衡括号组（^(1/2)、^(-2x)、
        /// log_(1/2)、log_(0.5)——题库大量此写法，此前只吃 "(" 一个字符，
        /// 余下 "1/2)" 全落基线错位）、带符号小数/整数（2^2.1、x^-1、
        /// a_12，此前只吃首字符成 2².1）、\命令、单个字符。
        /// 括号组外层括号在上下标位置不再保留（2^(1/2) → 2 的 1/2 次方
        /// 上标内分数横杠结构，log_(1/2) → log 下标分数）。
        mutating func scriptArg() -> [MathNode] {
            if i < chars.count, chars[i] == "{" {
                i += 1
                return parse(stop: "}")
            }
            if i < chars.count, chars[i] == "(" {
                var depth = 0
                var j = i
                while j < chars.count {
                    if chars[j] == "(" { depth += 1 }
                    if chars[j] == ")" {
                        depth -= 1
                        if depth == 0 { break }
                    }
                    j += 1
                }
                if j < chars.count, depth == 0, j > i + 1 {
                    let inner = String(chars[(i + 1)..<j])
                    i = j + 1
                    return LatexParser.parse(inner)
                }
            }
            if i < chars.count, chars[i] == LatexParser.backslash {
                return command()
            }
            // 带符号数：^-2.1 / ^2.1 / _12 / ^-x（符号+单字母）整段入上下标；
            // 小数点只在后跟数字时吃（x^2. 句末句点不入指数）。
            if i < chars.count {
                var j = i
                if chars[j] == "-" || chars[j] == "+" || chars[j] == "−" { j += 1 }
                if j < chars.count, chars[j].isNumber {
                    while j < chars.count, chars[j].isNumber { j += 1 }
                    if j + 1 < chars.count, chars[j] == ".",
                       chars[j + 1].isNumber {
                        j += 1
                        while j < chars.count, chars[j].isNumber { j += 1 }
                    }
                    let num = String(chars[i..<j])
                    i = j
                    return num.map { MathNode.text(String($0)) }
                }
                if j > i, j < chars.count, chars[j].isLetter {
                    let txt = String(chars[i...j])
                    i = j + 1
                    return txt.map { MathNode.text(String($0)) }
                }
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
                if c == LatexParser.backslash {
                    // 双反斜杠+已知命令 = 双重转义残留，归一为单命令继续解析；
                    // 其余双反斜杠是换行（cases 内由 parseCasesRows 先行切行）
                    if LatexParser.isKnownCommand(wordAfter(i + 1)) {
                        return command()
                    }
                    i += 1
                    return [.text(inCases ? "；" : " ")]
                }
                i += 1
                if c == "," || c == ";" || c == ":" || c == " " { return [.text(" ")] }
                if c == "{" || c == "}" { return [.text(String(c))] }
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
            case "tilde", "widetilde":
                return [.group(braced()), .text("\u{303}")]
            case "ddot":
                return [.group(braced()), .text("\u{308}")]
            case "underline":
                return [.group(braced())]
            case "overset":
                // \overset{⌒}{AC} 弧、\overset{··}{O} 电子式：上置小字+主体
                let over = braced()
                return [.sup(over), .group(braced())]
            case "xrightarrow", "xrightleftharpoons", "xlongequal":
                // 化学条件箭头 \xrightarrow[下]{上}：条件作箭头上下标，
                // 不再丢弃命令与条件（催化剂/电解/加热等）
                var below: [MathNode] = []
                if i < chars.count, chars[i] == "[" {
                    i += 1
                    var depth = 1
                    var body = ""
                    while i < chars.count, depth > 0 {
                        if chars[i] == "[" { depth += 1 }
                        if chars[i] == "]" { depth -= 1; if depth == 0 { break } }
                        body.append(chars[i]); i += 1
                    }
                    if i < chars.count { i += 1 }
                    below = LatexParser.parse(body)
                }
                let above = braced()
                let arrow = name == "xrightarrow" ? "⟶"
                    : (name == "xrightleftharpoons" ? "⇌" : "=")
                var nodes: [MathNode] = [.text(arrow)]
                if !above.isEmpty { nodes.append(.sup(above)) }
                if !below.isEmpty { nodes.append(.sub(below)) }
                return nodes
            case "pmod":
                return [.text(" (mod "), .group(braced()), .text(")")]
            case "binom":
                let n = braced(); let k = braced()
                return [.text("C"), .sub(k), .sup(n)]
            case "begin":
                let env = LatexRenderer.plain(nodes: braced())
                    .trimmingCharacters(in: .whitespaces)
                if env == "cases" {
                    return [.cases(parseCasesRows())]
                }
                inCases = true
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
        ".": "˙", "/": "⁄",
        "r": "ʳ", "s": "ˢ", "t": "ᵗ", "u": "ᵘ", "v": "ᵛ", "w": "ʷ", "x": "ˣ", "y": "ʸ", "z": "ᶻ",
    ]

    static let combiningArrow = "\u{20D7}"

    static func plain(_ latex: String) -> String {
        // 先走与富排版同一套规范化（½→分数、2^2.1/^(1/2)/log_(1/2)
        // 上下标、分数/小数底数括号、√ 覆盖），再降为上标⁄下标纯文本，
        // 保证列表/PDF 兜底/无障碍与 RichMathText 口径一致。
        plain(nodes: convertingSlashFractions(LatexParser.parse(latex), prose: false))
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
                // 纯文本分数：上标⁄下标式（¹⁄₂、ᵃ⁺ᵇ⁄c₊d），不再 (a)/(b) 斜杠式；
                // 无 Unicode 上/下标形态的字符（如分母 c）原样保留在 ⁄ 两侧
                out += scriptSide(num, map: supMap, isSup: true) + "⁄"
                    + scriptSide(den, map: subMap, isSup: false)
            case .sqrt(let children):
                let inner = plain(nodes: children)
                out += inner.count <= 1 ? "√" + inner : "√(" + inner + ")"
        case .sum(let sub, let sup):
                out += "∑"
                if let sub { out += scriptText(sub, map: subMap, open: "₍", close: "₎") }
                if let sup { out += scriptText(sup, map: supMap, open: "⁽", close: "⁾") }
            case .vec(let children):
                let txt = plain(nodes: children)
                out += txt.isEmpty ? txt : txt + combiningArrow
            case .cases(let rows):
                out += "{" + rows.map { plain(nodes: $0) }.joined(separator: "；") + "}"
            }
        }
        return out
    }

    /// 分数一侧转上标/下标字符；无对应形态的字符原样保留（不套 ₍₎ 括号）
    private static func scriptSide(_ nodes: [MathNode],
                                   map: [Character: Character],
                                   isSup: Bool) -> String {
        // 分子里的下标数字（x₁/2）转上标形态，分母里的上标数字反之
        let cross: [Character: Character] = isSup
            ? ["₀": "⁰", "₁": "¹", "₂": "²", "₃": "³", "₄": "⁴", "₅": "⁵",
               "₆": "⁶", "₇": "⁷", "₈": "⁸", "₉": "⁹", "₊": "⁺", "₋": "⁻",
               "₍": "⁽", "₎": "⁾"]
            : ["⁰": "₀", "¹": "₁", "²": "₂", "³": "₃", "⁴": "₄", "⁵": "₅",
               "⁶": "₆", "⁷": "₇", "⁸": "₈", "⁹": "₉", "⁺": "₊", "⁻": "₋",
               "⁽": "₍", "⁾": "₎"]
        var out = ""
        for ch in plain(nodes: nodes) {
            if let mapped = map[ch] ?? cross[ch] {
                out += String(mapped)
            } else {
                out += String(ch)
            }
        }
        return out
    }

    /// 无 Unicode 下标/上标的字符（如 q、甲）用 ₍₎ / ⁽⁾ 包裹，不丢失上下标信息
    private static func scriptText(_ nodes: [MathNode], map: [Character: Character],
                                   open: String, close: String) -> String {
        let raw = plain(nodes: nodes)
        // 上下标内含分数/根号/方程组时无 Unicode 形态，写 ^(¹⁄₂)/_(¹⁄₂)
        // 明确范围，绝不逐字套 ⁽⁾ 成 ⁽¹⁾⁽⁄⁾⁽²⁾ 乱码。
        let structural = nodes.contains { node in
            switch node {
            case .fraction, .sqrt, .cases, .sum: return true
            default: return false
            }
        }
        if structural {
            return (open == "⁽" ? "^(" : "_(") + raw + ")"
        }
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
                // 纯文本段同样全量规范化：斜杠分数/½⅓¼ 转上标⁄下标式、
                // 2²·¹ 指数小数点归位、√ 覆盖；单位 m/s、km/h、mol/L
                // 等保留斜杠（见 convertingSlashFractions 的单位排除表）。
                out += plain(nodes: convertingSlashFractions(
                    seg.map { MathNode.text(String($0)) }, prose: true))
            }
        }
        // 独立变量 l 显示为 ℓ，与大写 I / 数字 1 彻底区分（侧棱长为 ℓ）
        guard out.contains("l") else { return out }
        return out.replacingOccurrences(
            of: "(?<![A-Za-z])l(?![A-Za-z])", with: "ℓ",
            options: .regularExpression)
    }

    static func segContainsSubscript(_ seg: String) -> Bool {
        let chars = Array(seg)
        for (idx, ch) in chars.enumerated() where ch == "_" {
            if idx + 1 < chars.count {
                let next = chars[idx + 1]
                if next.isLetter || next.isNumber || next == "{" { return true }
            }
        }
        return false
    }

    // MARK: 斜杠分数自动转上下结构

    /// 纯文本串里的斜杠分数转上标⁄下标式（节点层转换后走 plain）。
    static func slashConvertedPlain(_ s: String, prose: Bool) -> String {
        guard s.contains("/") else { return s }
        let nodes = s.map { MathNode.text(String($0)) }
        return plain(nodes: convertingSlashFractions(nodes, prose: prose))
    }

    /// 把节点序列中的斜杠分数（1/2、√3/2、x/y、(a+b)/(c+d)、f(x)/g(x)）
    /// 转成 .fraction 节点，RichMathText 据此渲染上下结构，plain 据此渲染
    /// 上标⁄下标式。排除：单位（m/s、km/h、mol/L 等）、散文中的英文词组
    /// （and/or）、散文日期链（2026/12/13）、两侧带空格的斜杠（DeepSeek / 豆包）。
    /// prose=true 为散文口径（更保守）；公式段内口径放宽（sinx/cosx 也转）。
    static func convertingSlashFractions(_ nodes: [MathNode], prose: Bool) -> [MathNode] {
        // 全局公式规范化入口（RichMathText / MathFormulaView / renderMixed /
        // PDF 绘制器共用，改一处全覆盖）：
        // ① 递归子节点 ② Unicode 分数字符 ½⅓¼… 与 ¹⁄₂ 式 → .fraction
        // ③ Unicode 上/下标串（x²、2²·¹、v₀、log₂、Zn²⁺）→ .sup/.sub
        //    真上下角（小字抬升/沉降，不再靠字形自带位置错位）
        // ④ √ 文本 → 带横线根号节点（覆盖被开方数，含 √½、√x²）
        // ⑤ 斜杠分数 → .fraction 横杠上下结构（单位/日期/英文词组排除）
        // ⑥ 分数/小数作幂底数补小括号：(½)²、(0.5)ˣ（已有括号不重复）
        var result: [MathNode] = nodes.flatMap { node -> [MathNode] in
            switch node {
            case .group(let c): return [.group(convertingSlashFractions(c, prose: prose))]
            case .sub(let c): return [.sub(convertingSlashFractions(c, prose: prose))]
            case .sup(let c): return [.sup(convertingSlashFractions(c, prose: prose))]
            case .fraction(let n, let d):
                return [.fraction(convertingSlashFractions(n, prose: prose),
                                  convertingSlashFractions(d, prose: prose))]
            case .sqrt(let c): return [.sqrt(convertingSlashFractions(c, prose: prose))]
            case .vec(let c): return [.vec(convertingSlashFractions(c, prose: prose))]
            case .cases(let rows):
                return [.cases(rows.map { convertingSlashFractions($0, prose: prose) })]
            case .sum(let sub, let sup):
                return [.sum(sub.map { convertingSlashFractions($0, prose: prose) },
                             sup.map { convertingSlashFractions($0, prose: prose) })]
            case .text(let t):
                // 拆单字，后续各步按字扫描（"log"/脚本数字等合并文本同理）
                return t.map { MathNode.text(String($0)) }
            }
        }
        result = expandingUnicodeFractions(result)
        result = convertingUnicodeScripts(result)
        result = convertingSqrtText(result, prose: prose)
        var i = 0
        while i < result.count {
            if result[i] == .text("/") || result[i] == .text("⁄")
                || result[i] == .text("∕") {
                if result[i] != .text("/") { result[i] = .text("/") }
                if let replacement = slashReplacement(in: result, slash: i, prose: prose) {
                    result.replaceSubrange(replacement.range, with: [replacement.node])
                    i = replacement.range.lowerBound + 1
                    continue
                }
            }
            i += 1
        }
        result = wrappingPowerBases(result)
        return result
    }

    /// Unicode 分数字符 → .fraction（横杠上下结构）；¹⁄₂ 式
    /// （上标串+分数斜杠 U+2044+下标串）同样还原为分数节点。
    private static let vulgarFractions: [Character: (String, String)] = [
        "¼": ("1", "4"), "½": ("1", "2"), "¾": ("3", "4"),
        "⅐": ("1", "7"), "⅑": ("1", "9"), "⅒": ("1", "10"),
        "⅓": ("1", "3"), "⅔": ("2", "3"),
        "⅕": ("1", "5"), "⅖": ("2", "5"), "⅗": ("3", "5"), "⅘": ("4", "5"),
        "⅙": ("1", "6"), "⅚": ("5", "6"),
        "⅛": ("1", "8"), "⅜": ("3", "8"), "⅝": ("5", "8"), "⅞": ("7", "8"),
        "↉": ("0", "3"),
    ]

    private static func fractionNode(_ num: String, _ den: String) -> MathNode {
        .fraction(num.map { MathNode.text(String($0)) },
                  den.map { MathNode.text(String($0)) })
    }

    private static func expandingUnicodeFractions(_ nodes: [MathNode]) -> [MathNode] {
        var out: [MathNode] = []
        var i = 0
        while i < nodes.count {
            // ¹⁄₂ / ⁻¹⁄₂ 式：上标串 + ⁄ + 下标串
            if let first = textValue(nodes[i]), first.count == 1,
               let fc = first.first, supGlyphToChar[fc] != nil {
                var j = i
                var num = ""
                while j < nodes.count, let t = textValue(nodes[j]), t.count == 1,
                      let c = t.first, let plain = supGlyphToChar[c] {
                    num.append(plain); j += 1
                }
                if j < nodes.count, textValue(nodes[j]) == "⁄",
                   j + 1 < nodes.count,
                   let t = textValue(nodes[j + 1]), t.count == 1,
                   let c = t.first, subGlyphToChar[c] != nil {
                    var k = j + 1
                    var den = ""
                    while k < nodes.count, let t2 = textValue(nodes[k]),
                          t2.count == 1, let c2 = t2.first,
                          let plain = subGlyphToChar[c2] {
                        den.append(plain); k += 1
                    }
                    out.append(fractionNode(num, den))
                    i = k
                    continue
                }
            }
            if let t = textValue(nodes[i]), t.count == 1, let c = t.first,
               let (num, den) = vulgarFractions[c] {
                out.append(fractionNode(num, den))
                i += 1
                continue
            }
            out.append(nodes[i])
            i += 1
        }
        return out
    }

    /// Unicode 上/下标字形 → 普通字符（与 supMap/subMap 互逆，另含 ˙→.）
    private static let supGlyphToChar: [Character: Character] = [
        "⁰": "0", "¹": "1", "²": "2", "³": "3", "⁴": "4", "⁵": "5",
        "⁶": "6", "⁷": "7", "⁸": "8", "⁹": "9", "⁺": "+", "⁻": "-",
        "⁼": "=", "⁽": "(", "⁾": ")", "˙": ".",
        "ᵃ": "a", "ᵇ": "b", "ᶜ": "c", "ᵈ": "d", "ᵉ": "e", "ᶠ": "f",
        "ᵍ": "g", "ʰ": "h", "ⁱ": "i", "ʲ": "j", "ᵏ": "k", "ˡ": "l",
        "ᵐ": "m", "ⁿ": "n", "ᵒ": "o", "ᵖ": "p", "ʳ": "r", "ˢ": "s",
        "ᵗ": "t", "ᵘ": "u", "ᵛ": "v", "ʷ": "w", "ˣ": "x", "ʸ": "y", "ᶻ": "z",
    ]
    private static let subGlyphToChar: [Character: Character] = [
        "₀": "0", "₁": "1", "₂": "2", "₃": "3", "₄": "4", "₅": "5",
        "₆": "6", "₇": "7", "₈": "8", "₉": "9", "₊": "+", "₋": "-",
        "₌": "=", "₍": "(", "₎": ")",
        "ₐ": "a", "ₑ": "e", "ₕ": "h", "ᵢ": "i", "ⱼ": "j", "ₖ": "k",
        "ₗ": "l", "ₘ": "m", "ₙ": "n", "ₒ": "o", "ₚ": "p", "ᵣ": "r",
        "ₛ": "s", "ₜ": "t", "ᵤ": "u", "ᵥ": "v", "ₓ": "x",
    ]

    /// Unicode 上/下标串 → .sup/.sub 节点：2²·¹ 中间的 · 是指数小数点
    /// （上标数字·上标数字），归入上标成 2 的 2.1 次方，不再基线错位；
    /// x²、eˣ、10⁻³、v₀、aₙ、log₂、H₂O、Zn²⁺ 同理真上下角。
    private static func convertingUnicodeScripts(_ nodes: [MathNode]) -> [MathNode] {
        var out: [MathNode] = []
        var i = 0
        while i < nodes.count {
            var consumed = false
            for (map, isSup) in [(supGlyphToChar, true), (subGlyphToChar, false)] {
                guard let t = textValue(nodes[i]), t.count == 1,
                      let c = t.first, map[c] != nil else { continue }
                var j = i
                var body: [MathNode] = []
                while j < nodes.count {
                    if let t2 = textValue(nodes[j]), t2.count == 1,
                       let c2 = t2.first, let plain = map[c2] {
                        body.append(.text(String(plain)))
                        j += 1
                        continue
                    }
                    if (textValue(nodes[j]) == "·" || textValue(nodes[j]) == "."),
                       j + 1 < nodes.count,
                       let t3 = textValue(nodes[j + 1]), t3.count == 1,
                       let c3 = t3.first, map[c3] != nil,
                       let last = body.last, case .text(let lt) = last,
                       lt.first?.isNumber == true {
                        body.append(.text("."))
                        j += 1
                        continue
                    }
                    break
                }
                out.append(isSup ? .sup(body) : .sub(body))
                i = j
                consumed = true
                break
            }
            if !consumed {
                out.append(nodes[i])
                i += 1
            }
        }
        return out
    }

    /// 分数/小数作幂底数补小括号：½²→(½)²、\frac{1}{2}^2→(1/2 横杠)²、
    /// 0.5ˣ→(0.5)ˣ、2.1²→(2.1)²。已有括号包住（(½)²）不重复；
    /// 整数/字母底数（2²、x²）不加。log 下标分数不属幂底数，不加。
    private static func wrappingPowerBases(_ nodes: [MathNode]) -> [MathNode] {
        var out: [MathNode] = []
        var i = 0
        while i < nodes.count {
            // 分数节点紧跟上标
            if case .fraction = nodes[i], i + 1 < nodes.count,
               case .sup = nodes[i + 1],
               !(out.last == .text("(")) {
                out.append(.text("("))
                out.append(nodes[i])
                out.append(.text(")"))
                i += 1
                continue
            }
            // 小数（数字串.数字串）紧跟上标：整段小数作底数
            if let t = textValue(nodes[i]), t.count == 1,
               let c = t.first, c.isNumber {
                var j = i
                var seenDot = false
                var digitsAfterDot = false
                while j < nodes.count, let t2 = textValue(nodes[j]),
                      t2.count == 1, let c2 = t2.first,
                      c2.isNumber || (c2 == "." && !seenDot) {
                    if c2 == "." { seenDot = true }
                    else if seenDot { digitsAfterDot = true }
                    j += 1
                }
                if seenDot, digitsAfterDot, j < nodes.count,
                   case .sup = nodes[j],
                   !(out.last == .text("(")) {
                    out.append(.text("("))
                    out.append(contentsOf: nodes[i..<j])
                    out.append(.text(")"))
                    i = j
                    continue
                }
            }
            out.append(nodes[i])
            i += 1
        }
        return out
    }

    /// 纯文本根号转真根号节点（带横线）：√3、√x₁、√(a+b)。
    /// 数字只吃数字串（√3x = √3·x），字母只吃单字母+下标符号。
    private static func convertingSqrtText(_ nodes: [MathNode], prose: Bool) -> [MathNode] {
        var out: [MathNode] = []
        var i = 0
        while i < nodes.count {
            if textValue(nodes[i]) == "√", i + 1 < nodes.count {
                // √½、√(横杠分数)：分数整体作被开方数，横线覆盖全部分数
                if case .fraction = nodes[i + 1] {
                    out.append(.sqrt([nodes[i + 1]]))
                    i += 2
                    continue
                }
                if textValue(nodes[i + 1]) == "(",
                   let close = matchingCloseParen(nodes, open: i + 1),
                   close > i + 1 {
                    out.append(.sqrt(convertingSlashFractions(
                        Array(nodes[(i + 2)..<close]), prose: prose)))
                    i = close + 1
                    continue
                }
                if let first = textValue(nodes[i + 1]), first.count == 1,
                   let c = first.first, isTokenChar(c) {
                    var end = i + 1
                    if c.isNumber {
                        while end + 1 < nodes.count,
                              let next = textValue(nodes[end + 1]),
                              next.count == 1, let nc = next.first,
                              nc.isNumber || nc == "." {
                            end += 1
                        }
                        while end > i + 1, textValue(nodes[end]) == "." {
                            end -= 1
                        }
                    } else {
                        while end + 1 < nodes.count,
                              let next = textValue(nodes[end + 1]),
                              next.count == 1,
                              "₀₁₂₃₄₅₆₇₈₉₊₋".contains(next) {
                            end += 1
                        }
                    }
                    var radicand = Array(nodes[(i + 1)...end])
                    // √x²、√2²：无括号写法上标属被开方数，横线一并覆盖；
                    // (√x)² 的括号写法不在此列（上标跟在 ")" 后）。
                    if end + 1 < nodes.count {
                        switch nodes[end + 1] {
                        case .sup, .sub:
                            radicand.append(nodes[end + 1])
                            end += 1
                        default:
                            break
                        }
                    }
                    out.append(.sqrt(radicand))
                    i = end + 1
                    continue
                }
            }
            out.append(nodes[i])
            i += 1
        }
        return out
    }

    private static func textValue(_ node: MathNode) -> String? {
        if case .text(let s) = node { return s }
        return nil
    }

    private static func isTokenChar(_ c: Character) -> Bool {
        if c.isASCII { return c.isLetter || c.isNumber || c == "." }
        if let scalar = c.unicodeScalars.first,
           (0x370...0x3FF).contains(Int(scalar.value)) { return true }
        return "√ℓ∞′⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁼⁽⁾₀₁₂₃₄₅₆₇₈₉₊₋₌₍₎ₐₑₕᵢⱼₖₗₘₙₒₚᵣₛₜᵤᵥₓ".contains(c)
    }

    private static func isTokenNode(_ node: MathNode) -> Bool {
        guard let s = textValue(node), s.count == 1, let c = s.first else { return false }
        return isTokenChar(c)
    }

    private static func isScriptNode(_ node: MathNode) -> Bool {
        switch node {
        case .sub, .sup: return true
        default: return false
        }
    }

    private static func isStructuralNode(_ node: MathNode) -> Bool {
        switch node {
        case .fraction, .sqrt, .vec, .sum, .group, .cases: return true
        default: return false
        }
    }

    private static func matchingOpenParen(_ nodes: [MathNode], close: Int) -> Int? {
        var depth = 0
        var j = close
        while j >= 0 {
            if textValue(nodes[j]) == ")" { depth += 1 }
            if textValue(nodes[j]) == "(" {
                depth -= 1
                if depth == 0 { return j }
            }
            j -= 1
        }
        return nil
    }

    private static func matchingCloseParen(_ nodes: [MathNode], open: Int) -> Int? {
        var depth = 0
        var j = open
        while j < nodes.count {
            if textValue(nodes[j]) == "(" { depth += 1 }
            if textValue(nodes[j]) == ")" {
                depth -= 1
                if depth == 0 { return j }
            }
            j += 1
        }
        return nil
    }

    /// 单位对（分子/分母）：这些斜杠是单位写法，不是分数，保留斜杠
    private static let unitPairs: Set<String> = [
        "m/s", "km/h", "km/s", "cm/s", "mm/s", "m/min", "rad/s", "r/min",
        "mol/L", "mol/kg", "g/mol", "kg/mol", "L/mol", "mL/mol", "J/mol",
        "kJ/mol", "N/m", "N/kg", "J/kg", "g/L", "mg/L", "kg/m", "g/cm",
        "W/m", "A/m", "C/kg", "V/m", "Pa/s", "mol/m",
    ]

    private static func baseUnit(_ s: String) -> String {
        var t = s
        while let last = t.last, "²³⁴⁻¹⁰".contains(last) { t.removeLast() }
        return t
    }

    private static func slashReplacement(
        in nodes: [MathNode], slash: Int, prose: Bool
    ) -> (range: Range<Int>, node: MathNode)? {
        guard slash > 0, slash + 1 < nodes.count else { return nil }

        // ---- 分子范围 ----
        let lhsEnd = slash - 1
        var lhsStart: Int
        var lhsNodes: [MathNode]
        if textValue(nodes[lhsEnd]) == ")" {
            guard let open = matchingOpenParen(nodes, close: lhsEnd), open < lhsEnd
            else { return nil }
            var start = open
            // f(x)/…、2(a+b)/…：括号前的函数名/系数属于分子
            while start > 0, isTokenNode(nodes[start - 1]),
                  textValue(nodes[start - 1]) != "." {
                start -= 1
            }
            lhsStart = start
            lhsNodes = start < open
                ? Array(nodes[start...lhsEnd])
                : Array(nodes[(open + 1)..<lhsEnd])
        } else if isTokenNode(nodes[lhsEnd]) || isScriptNode(nodes[lhsEnd])
                    || isStructuralNode(nodes[lhsEnd]) {
            if textValue(nodes[lhsEnd]) == "." { return nil }
            var start = lhsEnd
            while start > 0 {
                let prev = nodes[start - 1]
                if isTokenNode(prev) || isScriptNode(prev) || isStructuralNode(prev) {
                    start -= 1
                } else {
                    break
                }
            }
            lhsStart = start
            lhsNodes = Array(nodes[start...lhsEnd])
        } else {
            return nil
        }

        // ---- 分母范围 ----
        var rhsStart = slash + 1
        var signNodes: [MathNode] = []
        if textValue(nodes[rhsStart]) == "-" || textValue(nodes[rhsStart]) == "+" {
            guard rhsStart + 1 < nodes.count else { return nil }
            signNodes = [nodes[rhsStart]]
            rhsStart += 1
        }
        var rhsEnd: Int
        var rhsNodes: [MathNode]
        if textValue(nodes[rhsStart]) == "(" {
            guard let close = matchingCloseParen(nodes, open: rhsStart), close > rhsStart
            else { return nil }
            rhsEnd = close
            rhsNodes = signNodes + Array(nodes[(rhsStart + 1)..<close])
        } else if isTokenNode(nodes[rhsStart]) || isStructuralNode(nodes[rhsStart]) {
            var end = rhsStart
            while end + 1 < nodes.count {
                let next = nodes[end + 1]
                if isTokenNode(next) || isScriptNode(next) || isStructuralNode(next) {
                    end += 1
                } else {
                    break
                }
            }
            // …/g(x)、…/2(x+1)：分母的函数调用/括号因子一并纳入
            if end + 1 < nodes.count, textValue(nodes[end + 1]) == "(",
               let close = matchingCloseParen(nodes, open: end + 1) {
                end = close
            }
            rhsEnd = end
            rhsNodes = signNodes + Array(nodes[rhsStart...end])
            // 句末句点不属于分母（“结果是 1/2。”）
            while rhsNodes.count > 1, textValue(rhsNodes[rhsNodes.count - 1]) == "." {
                rhsNodes.removeLast()
                rhsEnd -= 1
            }
        } else {
            return nil
        }

        // ---- 校验 ----
        let lhsPlain = plain(nodes: lhsNodes)
            .trimmingCharacters(in: .whitespaces)
        let rhsPlain = plain(nodes: rhsNodes)
            .trimmingCharacters(in: .whitespaces)
        guard !lhsPlain.isEmpty, !rhsPlain.isEmpty,
              lhsPlain != ".", rhsPlain != "." else { return nil }
        // 散文日期/选项链 2026/12/13、A/B/C 不转
        if prose {
            if lhsStart > 0, textValue(nodes[lhsStart - 1]) == "/" { return nil }
            if rhsEnd + 1 < nodes.count, textValue(nodes[rhsEnd + 1]) == "/" {
                return nil
            }
        }
        // 单位保留斜杠：m/s、km/h、mol/L、m/s²，以及 10m/s、5km/h 这类带数值单位
        let lhsBase = baseUnit(lhsPlain)
        let rhsBase = baseUnit(rhsPlain)
        if unitPairs.contains(lhsBase + "/" + rhsBase) { return nil }
        let unitSuffixes = ["km", "cm", "mm", "mol", "mL", "kg", "mg", "rad",
                            "min", "m", "s", "h", "L", "g", "J", "N", "W", "A", "V"]
        let rhsUnits: Set<String> = ["s", "h", "min", "L", "mol", "m", "cm",
                                     "mm", "km", "kg", "g"]
        if rhsUnits.contains(rhsBase) {
            for suffix in unitSuffixes where lhsPlain.hasSuffix(suffix) {
                let prefix = lhsPlain.dropLast(suffix.count)
                if let last = prefix.last, last.isNumber { return nil }
            }
        }
        // 散文英文词组 and/or、true/false 不转；AB/CD、sin/cos 例外
        if prose {
            let lhsWord = lhsPlain.allSatisfy { $0.isASCII && $0.isLetter }
            let rhsWord = rhsPlain.allSatisfy { $0.isASCII && $0.isLetter }
            if lhsWord, rhsWord, lhsPlain.count > 1, rhsPlain.count > 1 {
                let bothUpperShort = lhsPlain.count <= 3 && rhsPlain.count <= 3
                    && lhsPlain.allSatisfy { $0.isUppercase }
                    && rhsPlain.allSatisfy { $0.isUppercase }
                let funcs: Set<String> = ["sin", "cos", "tan", "log", "ln", "lg"]
                if !bothUpperShort, !funcs.contains(lhsPlain) { return nil }
            }
        }
        return (lhsStart..<(rhsEnd + 1), .fraction(lhsNodes, rhsNodes))
    }

    /// 独立变量 l 显示为 ℓ，与大写 I / 数字 1 彻底区分（侧棱长为 ℓ）
    static func replacingStandaloneL(_ nodes: [MathNode]) -> [MathNode] {
        var out: [MathNode] = []
        for (idx, node) in nodes.enumerated() {
            switch node {
            case .text("l"):
                let prevIsLetter: Bool = {
                    guard idx > 0, case .text(let s) = nodes[idx - 1],
                          let c = s.last else { return false }
                    return c.isASCII && c.isLetter
                }()
                let nextIsLetter: Bool = {
                    guard idx + 1 < nodes.count, case .text(let s) = nodes[idx + 1],
                          let c = s.first else { return false }
                    return c.isASCII && c.isLetter
                }()
                out.append(.text(prevIsLetter || nextIsLetter ? "l" : "ℓ"))
            case .group(let c):
                out.append(.group(replacingStandaloneL(c)))
            case .sub(let c):
                out.append(.sub(replacingStandaloneL(c)))
            case .sup(let c):
                out.append(.sup(replacingStandaloneL(c)))
            case .fraction(let n, let d):
                out.append(.fraction(replacingStandaloneL(n), replacingStandaloneL(d)))
            case .sqrt(let c):
                out.append(.sqrt(replacingStandaloneL(c)))
            case .vec(let c):
                out.append(.vec(replacingStandaloneL(c)))
            case .cases(let rows):
                out.append(.cases(rows.map { replacingStandaloneL($0) }))
            case .text, .sum:
                out.append(node)
            }
        }
        return out
    }

    /// 题图 SVG 内 <text> 标签公式规范化（图示调用点）：½/1/2/x^2/log_2
    /// 等经 renderMixed 降为上标⁄下标式（SVG 单行标签无法上下结构，
    /// 但绝不留斜杠分数/裸记号）；结果重新 XML 转义防破坏 SVG。
    static func normalizingSVGTextLabels(_ svg: String) -> String {
        guard svg.contains("<text"),
              let re = try? NSRegularExpression(
                pattern: "(<text\\b[^>]*>)([^<]*)(</text>)") else { return svg }
        let ns = svg as NSString
        var out = ""
        var last = 0
        for m in re.matches(in: svg, range: NSRange(location: 0, length: ns.length)) {
            out += ns.substring(with: NSRange(location: last,
                                              length: m.range.location - last))
            let raw = ns.substring(with: m.range(at: 2))
            let rendered = renderMixed(raw)
                .replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
            out += ns.substring(with: m.range(at: 1)) + rendered
                + ns.substring(with: m.range(at: 3))
            last = m.range.location + m.range.length
        }
        out += ns.substring(from: last)
        return out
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
        let nodes = LatexRenderer.replacingStandaloneL(
            LatexRenderer.convertingSlashFractions(LatexParser.parse(latex), prose: false))
        return HStack(alignment: .center, spacing: 0) {
            ForEach(Array(nodes.enumerated()), id: \.offset) { _, node in
                MathNodeView(node: node, fontSize: fontSize)
            }
        }
    }
}

struct MathNodeView: View {
    var node: MathNode
    var fontSize: CGFloat
    var weight: Font.Weight = .regular
    var color: Color = .primary

    var body: some View {
        switch node {
        case .text(let s):
            Text(s).font(.system(size: fontSize, weight: weight))
                .foregroundStyle(color)
        case .group(let children):
            HStack(spacing: 0) {
                ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                    MathNodeView(node: child, fontSize: fontSize,
                                 weight: weight, color: color)
                }
            }
        case .sub(let children):
            HStack(spacing: 0) {
                ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                    MathNodeView(node: child, fontSize: fontSize * 0.7,
                                 weight: weight, color: color)
                }
            }
            .baselineOffset(-fontSize * 0.25)
        case .sup(let children):
            // 度数符号本身已是上标形态，不再抬升
            if LatexRenderer.plain(nodes: children) == "°" {
                Text("°").font(.system(size: fontSize, weight: weight))
                    .foregroundStyle(color)
            } else {
                HStack(spacing: 0) {
                    ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                        MathNodeView(node: child, fontSize: fontSize * 0.7,
                                     weight: weight, color: color)
                    }
                }
                .baselineOffset(fontSize * 0.35)
            }
        case .fraction(let num, let den):
            // 横线只覆盖分子/分母较宽者：不用贪婪 Rectangle 撑满整行，
            // 以 VStack 自身宽度（=较宽一行）为横线长度，居中紧凑。禁斜杠式。
            // v10：横杠作 VStack 中间行（嵌套分数分子/分母不等高时 overlay 居中会错位）；
            // 横杠宽度由 VStack 固有宽（分子/分母较宽者）决定，只覆盖分子分母。
            VStack(spacing: 2) {
                HStack(spacing: 0) {
                    ForEach(Array(num.enumerated()), id: \.offset) { _, child in
                        MathNodeView(node: child, fontSize: fontSize * 0.85,
                                     weight: weight, color: color)
                    }
                }
                .frame(minHeight: fontSize * 0.98)
                Rectangle().fill(color).frame(height: 1)
                HStack(spacing: 0) {
                    ForEach(Array(den.enumerated()), id: \.offset) { _, child in
                        MathNodeView(node: child, fontSize: fontSize * 0.85,
                                     weight: weight, color: color)
                    }
                }
                .frame(minHeight: fontSize * 0.98)
            }
            .padding(.horizontal, 3)
            .fixedSize(horizontal: true, vertical: false)
        case .sqrt(let children):
            // 根号带横线且横线覆盖全部被开方数：√ 字形按内容高度放大
            HStack(alignment: .center, spacing: 0) {
                Text("√").font(.system(size: fontSize * Self.sqrtGlyphScale(children), weight: weight))
                    .foregroundStyle(color).fixedSize()
                HStack(spacing: 0) {
                    ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                        MathNodeView(node: child, fontSize: fontSize,
                                     weight: weight, color: color)
                    }
                }
                .padding(.top, 2)
                .overlay(alignment: .top) {
                    Rectangle().fill(color).frame(height: 1)
                }
                .fixedSize(horizontal: true, vertical: false)
            }
        case .sum(let sub, let sup):
            HStack(alignment: .center, spacing: 1) {
                VStack(spacing: 0) {
                    if let sup {
                        HStack(spacing: 0) {
                            ForEach(Array(sup.enumerated()), id: \.offset) { _, child in
                                MathNodeView(node: child, fontSize: fontSize * 0.62,
                                             weight: weight, color: color)
                            }
                        }
                    }
                    Text("∑").font(.system(size: fontSize, weight: weight))
                        .foregroundStyle(color)
                    if let sub {
                        HStack(spacing: 0) {
                            ForEach(Array(sub.enumerated()), id: \.offset) { _, child in
                                MathNodeView(node: child, fontSize: fontSize * 0.62,
                                             weight: weight, color: color)
                            }
                        }
                    }
                }
            }
        case .vec(let children):
            // 向量箭头：字母上方居中箭头（\vec{a} / \overrightarrow{AB} 同式），
            // 不再用组合箭头只压在最后一个字母上
            HStack(spacing: 0) {
                ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                    MathNodeView(node: child, fontSize: fontSize,
                                 weight: weight, color: color)
                }
            }
            .padding(.top, fontSize * 0.34)
            .overlay(alignment: .top) {
                Text("→").font(.system(size: fontSize * 0.8, weight: weight))
                    .foregroundStyle(color)
                    .fixedSize()
            }
            .fixedSize(horizontal: true, vertical: false)
        case .cases(let rows):
            // 方程组/分段函数：左侧大括号（按行数放大）+ 多行左对齐
            HStack(alignment: .center, spacing: 2) {
                Text("{")
                    .font(.system(size: fontSize * CGFloat(max(1, rows.count)) * 1.02,
                                  weight: weight))
                    .foregroundStyle(color)
                    .fixedSize()
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                        HStack(spacing: 0) {
                            if row.isEmpty {
                                Text(" ").font(.system(size: fontSize * 0.92))
                            }
                            ForEach(Array(row.enumerated()), id: \.offset) { _, child in
                                MathNodeView(node: child, fontSize: fontSize * 0.92,
                                             weight: weight, color: color)
                            }
                        }
                    }
                }
            }
            .fixedSize(horizontal: true, vertical: false)
        }
    }
    /// 被开方数高度系数：分数/方程组最高，上下标次之，普通字符 1.12
    private static func sqrtGlyphScale(_ nodes: [MathNode]) -> CGFloat {
        var scale: CGFloat = 1.12
        for node in nodes {
            switch node {
            case .fraction, .cases:
                scale = max(scale, 1.95)
            case .sup, .sub, .sqrt, .sum:
                scale = max(scale, 1.45)
            case .group(let c), .vec(let c):
                scale = max(scale, sqrtGlyphScale(c))
            case .text:
                break
            }
        }
        return scale
    }
}


// MARK: - RichMathText：散文与公式混排流式换行
//
// 把整段文本切成原子（中文小块/英文词/运算符/分数/根号/向量/cases 等），
// 用自定义 Layout 贪心流式换行：行内原子垂直居中对齐，分数上下结构、
// 根号横线、向量箭头、方程组大括号都作为不可拆原子参与排版。
// $...$ 段与裸 LaTeX 段（含反斜杠/上下标记号）按公式解析；纯文本段的斜杠分数
// （√3/2、1/2、(a+b)/(c+d)、x/y）自动转上下结构，单位 m/s 等保留斜杠。
// 列表截断行（lineLimit）不走这里：流式布局无截断语义，列表保留
// Text(renderMixed) 且 plain 已无斜杠分数，点开详情即富排版。

struct RichMathText: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    var text: String
    var fontSize: CGFloat

    /// v10 Dynamic Type：按系统字号档缩放（上限 1.6 倍，防公式爆版）。
    private var scaledFontSize: CGFloat {
        let factor: CGFloat
        switch dynamicTypeSize {
        case .xSmall: factor = 0.85
        case .small: factor = 0.92
        case .medium: factor = 0.97
        case .large: factor = 1.0
        case .xLarge: factor = 1.12
        case .xxLarge: factor = 1.24
        case .xxxLarge: factor = 1.36
        default: factor = 1.6 // accessibility 档封顶
        }
        return fontSize * min(factor, 1.6)
    }
    var bold: Bool
    var color: Color

    init(_ text: String, fontSize: CGFloat = 15, bold: Bool = false,
         color: Color = .primary) {
        self.text = text
        self.fontSize = fontSize
        self.bold = bold
        self.color = color
    }

    var body: some View {
        let atoms = RichMathAtomizer.atoms(from: text)
        RichFlowLayout(lineSpacing: max(4, scaledFontSize * 0.35),
                       emptyLineHeight: scaledFontSize * 1.25) {
            ForEach(atoms) { atom in
                atomView(atom)
                    .layoutValue(key: RichSpaceBeforeKey.self,
                                 value: atom.spaceBefore ? scaledFontSize * 0.28 : 0)
                    .layoutValue(key: RichLineBreakKey.self,
                                 value: atom.isLineBreak)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(LatexRenderer.renderMixed(text))
    }

    @ViewBuilder
    private func atomView(_ atom: RichAtom) -> some View {
        switch atom.kind {
        case .text(let s):
            Text(s)
                .font(.system(size: scaledFontSize, weight: bold ? .bold : .regular))
                .foregroundStyle(color)
                .fixedSize(horizontal: true, vertical: false)
        case .node(let node):
            MathNodeView(node: node, fontSize: scaledFontSize,
                         weight: bold ? .bold : .regular, color: color)
        case .lineBreak:
            Color.clear.frame(width: 0, height: 0)
        }
    }
}

private struct RichSpaceBeforeKey: LayoutValueKey {
    static var defaultValue: CGFloat = 0
}

private struct RichLineBreakKey: LayoutValueKey {
    static var defaultValue: Bool = false
}

/// 流式换行布局：贪心装行，原子行内垂直居中（分数中心对齐正文行中心）。
/// 宽度无提案（HStack 内参尺寸量）时单行；宽度有限时按宽换行并返回
/// 实际最宽行宽，配合外层 VStack leading / frame(maxWidth:alignment:)。
private struct RichFlowLayout: Layout {
    var lineSpacing: CGFloat
    var emptyLineHeight: CGFloat

    private struct Item {
        var index: Int
        var size: CGSize
        var spaceBefore: CGFloat
    }

    private struct Line {
        var items: [Item] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews,
                      cache: inout ()) -> CGSize {
        var maxWidth = proposal.width ?? CGFloat.infinity
        if maxWidth <= 1 { maxWidth = CGFloat.infinity }
        let lines = computeLines(maxWidth: maxWidth, subviews: subviews)
        var width: CGFloat = 0
        var height: CGFloat = 0
        for (idx, line) in lines.enumerated() {
            width = max(width, line.width)
            height += line.height
            if idx > 0 { height += lineSpacing }
        }
        if maxWidth.isFinite { width = min(width, maxWidth) }
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize,
                       subviews: Subviews, cache: inout ()) {
        let maxWidth = bounds.width <= 1 ? CGFloat.infinity : bounds.width
        let lines = computeLines(maxWidth: maxWidth, subviews: subviews)
        var y = bounds.minY
        for line in lines {
            var x = bounds.minX
            for (pos, item) in line.items.enumerated() {
                if pos > 0 { x += item.spaceBefore }
                let point = CGPoint(x: x,
                                    y: y + (line.height - item.size.height) / 2)
                subviews[item.index].place(at: point,
                                           proposal: ProposedViewSize(item.size))
                x += item.size.width
            }
            y += line.height + lineSpacing
        }
    }

    private func computeLines(maxWidth: CGFloat, subviews: Subviews) -> [Line] {
        var lines: [Line] = []
        var current = Line()
        for (index, subview) in subviews.enumerated() {
            if subview[RichLineBreakKey.self] {
                if current.items.isEmpty {
                    lines.append(Line(items: [], width: 0, height: emptyLineHeight))
                } else {
                    lines.append(current)
                    current = Line()
                }
                continue
            }
            let size = subview.sizeThatFits(.unspecified)
            let space = subview[RichSpaceBeforeKey.self]
            if !current.items.isEmpty, maxWidth.isFinite,
               current.width + space + size.width > maxWidth {
                lines.append(current)
                current = Line()
            }
            let leadingSpace = current.items.isEmpty ? 0 : space
            current.items.append(Item(index: index, size: size, spaceBefore: space))
            current.width += leadingSpace + size.width
            current.height = max(current.height, size.height)
        }
        if !current.items.isEmpty { lines.append(current) }
        while lines.count > 1, let last = lines.last, last.items.isEmpty {
            lines.removeLast()
        }
        return lines
    }
}

// MARK: - 原子化

struct RichAtom: Identifiable {
    enum Kind {
        case text(String)
        case node(MathNode)
        case lineBreak
    }

    var id: Int
    var kind: Kind
    var spaceBefore: Bool

    var isLineBreak: Bool {
        if case .lineBreak = kind { return true }
        return false
    }
}

enum RichMathAtomizer {
    private enum Piece {
        case text(String)
        case node(MathNode)
    }

    static func atoms(from raw: String) -> [RichAtom] {
        let decoded = LatexRenderer.decodeEntities(raw)
        let parts = decoded.components(separatedBy: "$")
        var builder = AtomBuilder()
        for (idx, seg) in parts.enumerated() {
            if seg.isEmpty { continue }
            let isFormula = idx % 2 == 1
                || seg.contains(LatexParser.backslash)
                || seg.contains("^")
                || LatexRenderer.segContainsSubscript(seg)
            let nodes: [MathNode]
            if isFormula {
                nodes = LatexRenderer.convertingSlashFractions(
                    LatexParser.parse(seg), prose: false)
            } else {
                nodes = LatexRenderer.convertingSlashFractions(
                    seg.map { MathNode.text(String($0)) }, prose: true)
            }
            let cleaned = LatexRenderer.replacingStandaloneL(nodes)
            for piece in pieces(from: cleaned) {
                builder.append(piece: piece)
            }
        }
        return builder.atoms
    }

    /// 节点序列 → 片段：文本合并成串；上下标黏回前一个片段的尾部记号；
    /// 分组摊平（可换行）；分数/根号/向量/cases 等结构节点整块成原子。
    private static func pieces(from nodes: [MathNode]) -> [Piece] {
        var out: [Piece] = []
        func appendText(_ s: String) {
            if s.isEmpty { return }
            if case .text(let prev)? = out.last {
                out[out.count - 1] = .text(prev + s)
            } else {
                out.append(.text(s))
            }
        }
        func appendNode(_ node: MathNode) {
            out.append(.node(node))
        }
        for node in nodes {
            switch node {
            case .text(let s):
                appendText(s)
            case .group(let children):
                for piece in pieces(from: children) {
                    switch piece {
                    case .text(let s): appendText(s)
                    case .node(let n): appendNode(n)
                    }
                }
            case .sub, .sup:
                if case .text(let prev)? = out.last,
                   !prev.trimmingCharacters(in: .whitespaces).isEmpty {
                    let (head, tail) = splitTailToken(prev)
                    if head.isEmpty {
                        out.removeLast()
                    } else {
                        out[out.count - 1] = .text(head)
                    }
                    appendNode(.group([.text(tail), node]))
                } else if case .node(let prev)? = out.last {
                    out[out.count - 1] = .node(.group([prev, node]))
                } else {
                    appendNode(node)
                }
            case .fraction, .sqrt, .vec, .sum, .cases:
                appendNode(node)
            }
        }
        return out
    }

    /// 拆出文本尾部记号作上下标基底：小数整段（0.5ˣ 不拆成 0.+5ˣ）、
    /// 平衡括号组（(a+b)²、(0.5)ˣ）、连续字母数字（log₂ 的 log、x₁ 的 x），
    /// 其余取最后一个字符。
    private static func splitTailToken(_ s: String) -> (head: String, tail: String) {
        let chars = Array(s)
        if chars.last == ")" {
            var depth = 0
            var j = chars.count - 1
            while j >= 0 {
                if chars[j] == ")" { depth += 1 }
                if chars[j] == "(" {
                    depth -= 1
                    if depth == 0 {
                        return (String(chars[0..<j]), String(chars[j..<chars.count]))
                    }
                }
                j -= 1
            }
        }
        var start = chars.count
        var seenDot = false
        while start > 0 {
            let c = chars[start - 1]
            if c.isASCII, c.isLetter || c.isNumber {
                start -= 1
            } else if c == ".", !seenDot, start >= 2,
                      chars[start - 2].isNumber,
                      start < chars.count, chars[start].isNumber {
                seenDot = true
                start -= 1
            } else {
                break
            }
        }
        if start == chars.count {
            start = chars.count - 1
        }
        return (String(chars[0..<start]), String(chars[start..<chars.count]))
    }

    /// 原子构建器：跨片段保留待定空格（spaceBefore）
    private struct AtomBuilder {
        var atoms: [RichAtom] = []
        var pendingSpace = false

        mutating func append(piece: Piece) {
            switch piece {
            case .node(let node):
                atoms.append(RichAtom(id: atoms.count, kind: .node(node),
                                      spaceBefore: pendingSpace))
                pendingSpace = false
            case .text(let s):
                appendText(s)
            }
        }

        private mutating func appendAtom(_ text: String) {
            if text.isEmpty { return }
            atoms.append(RichAtom(id: atoms.count, kind: .text(text),
                                  spaceBefore: pendingSpace))
            pendingSpace = false
        }

        /// 把字符并入上一个文本原子（闭合标点/上标符号不单独成行首）
        private mutating func mergeIntoLast(_ text: String) {
            if let last = atoms.last, case .text(let prev) = last.kind {
                atoms[atoms.count - 1].kind = .text(prev + text)
            } else {
                appendAtom(text)
            }
        }

        private mutating func appendText(_ s: String) {
            let chars = Array(s)
            var i = 0
            var cjkBuffer = ""
            var prefix = ""

            while i < chars.count {
                let c = chars[i]
                if c == "\n" {
                    flushCJK(&cjkBuffer, &prefix)
                    if !prefix.isEmpty {
                        appendAtom(prefix)
                        prefix = ""
                    }
                    atoms.append(RichAtom(id: atoms.count, kind: .lineBreak,
                                          spaceBefore: false))
                    pendingSpace = false
                    i += 1
                } else if c == " " || c == "\t" || c == "\u{3000}" {
                    flushCJK(&cjkBuffer, &prefix)
                    if !prefix.isEmpty {
                        appendAtom(prefix)
                        prefix = ""
                    }
                    pendingSpace = true
                    i += 1
                } else if isCJK(c) {
                    cjkBuffer.append(c)
                    i += 1
                    if cjkBuffer.count >= 3 {
                        flushCJK(&cjkBuffer, &prefix)
                    }
                } else if isWordChar(c) {
                    flushCJK(&cjkBuffer, &prefix)
                    var word = ""
                    while i < chars.count {
                        let w = chars[i]
                        if isWordChar(w) {
                            word.append(w)
                            i += 1
                        } else if w == ".", i + 1 < chars.count,
                                  chars[i + 1].isNumber,
                                  let last = word.last, last.isNumber {
                            word.append(w)
                            i += 1
                        } else {
                            break
                        }
                    }
                    var rest = prefix + word
                    prefix = ""
                    while rest.count > 16 {
                        appendAtom(String(rest.prefix(16)))
                        rest = String(rest.dropFirst(16))
                    }
                    appendAtom(rest)
                } else if "（【《「『(√".contains(c) {
                    // 开括号/根号黏住下一个记号，不单独落在行尾
                    flushCJK(&cjkBuffer, &prefix)
                    prefix.append(c)
                    i += 1
                } else if "，。；：、！？）】》」』%°′".contains(c)
                            || isScriptSymbol(c) {
                    flushCJK(&cjkBuffer, &prefix)
                    if prefix.isEmpty {
                        mergeIntoLast(String(c))
                    } else {
                        appendAtom(prefix + String(c))
                        prefix = ""
                    }
                    i += 1
                } else if (c == "-" || c == "+"), prefix.isEmpty,
                          i + 1 < chars.count, isWordChar(chars[i + 1]),
                          pendingSpace || atoms.isEmpty || lastIsOperator {
                    flushCJK(&cjkBuffer, &prefix)
                    prefix.append(c)
                    i += 1
                } else {
                    flushCJK(&cjkBuffer, &prefix)
                    appendAtom(prefix + String(c))
                    prefix = ""
                    i += 1
                }
            }
            flushCJK(&cjkBuffer, &prefix)
            if !prefix.isEmpty {
                appendAtom(prefix)
            }
        }

        private mutating func flushCJK(_ cjkBuffer: inout String,
                                       _ prefix: inout String) {
            if !cjkBuffer.isEmpty {
                appendAtom(prefix + cjkBuffer)
                prefix = ""
                cjkBuffer = ""
            }
        }

        private var lastIsOperator: Bool {
            guard let last = atoms.last, case .text(let s) = last.kind,
                  let c = s.last else { return false }
            return "=<>≤≥≠≈+-×÷·,;:，。；：、（(".contains(c)
        }

        private func isCJK(_ c: Character) -> Bool {
            guard let scalar = c.unicodeScalars.first else { return false }
            let v = Int(scalar.value)
            return (0x4E00...0x9FFF).contains(v) || (0x3400...0x4DBF).contains(v)
                || (0xF900...0xFAFF).contains(v)
        }

        private func isWordChar(_ c: Character) -> Bool {
            if c.isASCII { return c.isLetter || c.isNumber }
            if let scalar = c.unicodeScalars.first,
               (0x370...0x3FF).contains(Int(scalar.value)) { return true }
            return c == "ℓ" || c == "∞"
        }

        private func isScriptSymbol(_ c: Character) -> Bool {
            "⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁼⁽⁾₀₁₂₃₄₅₆₇₈₉₊₋₌₍₎ₐₑₕᵢⱼₖₗₘₙₒₚᵣₛₜᵤᵥₓ".contains(c)
        }
    }
}

// MARK: - PDF 公式绘制器（与 RichMathText 同一原子/节点口径）
//
// 合成套题/单题 PDF 此前把公式降为 renderMixed 纯文本逐字绘制
// （¹⁄₂ 式），与 App 内横杠上下结构不一致。现 PDF 直接按节点绘制：
// 分数分子/横杠/分母、指数右上角小字、log 下标、根号横线覆盖、
// ½⅓¼ 与斜杠分数先经 convertingSlashFractions 规范化——
// 题目/选项/答案/解析/图注全部经此绘制（Stores.PDFBuilder 调用）。

#if canImport(UIKit)
enum MathPDFDrawer {
    struct Line {
        var atoms: [RichAtom] = []
        var width: CGFloat = 0
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        var height: CGFloat { ascent + descent }
    }

    private struct Metrics {
        var width: CGFloat = 0
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        var height: CGFloat { ascent + descent }
    }

    private static func font(_ size: CGFloat, bold: Bool) -> UIFont {
        bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size)
    }

    /// 按可用宽度贪心折行（原子不可拆：分数/根号整块换行）
    static func lines(text: String, width: CGFloat, fontSize: CGFloat,
                      bold: Bool) -> [Line] {
        let atoms = RichMathAtomizer.atoms(from: text)
        var lines: [Line] = []
        var current = Line()
        func flush(force: Bool = false) {
            if current.atoms.isEmpty {
                if force {
                    lines.append(Line(atoms: [], width: 0,
                                      ascent: fontSize, descent: fontSize * 0.3))
                }
            } else {
                lines.append(current)
            }
            current = Line()
        }
        for atom in atoms {
            if atom.isLineBreak {
                flush(force: true)
                continue
            }
            let m = measure(atom: atom, fontSize: fontSize, bold: bold)
            let space: CGFloat = current.atoms.isEmpty || !atom.spaceBefore
                ? 0 : fontSize * 0.28
            if !current.atoms.isEmpty, current.width + space + m.width > width {
                flush()
            }
            let leading: CGFloat = current.atoms.isEmpty || !atom.spaceBefore
                ? 0 : fontSize * 0.28
            current.atoms.append(atom)
            current.width += leading + m.width
            current.ascent = max(current.ascent, m.ascent)
            current.descent = max(current.descent, m.descent)
        }
        flush()
        return lines.isEmpty
            ? [Line(atoms: [], width: 0, ascent: fontSize, descent: fontSize * 0.3)]
            : lines
    }

    /// 在 origin（行左上角）绘制一行，返回行高
    @discardableResult
    static func draw(line: Line, at origin: CGPoint, fontSize: CGFloat,
                     bold: Bool, color: UIColor) -> CGFloat {
        var x = origin.x
        let baseline = origin.y + line.ascent
        for (idx, atom) in line.atoms.enumerated() {
            if idx > 0, atom.spaceBefore { x += fontSize * 0.28 }
            let m = measure(atom: atom, fontSize: fontSize, bold: bold)
            switch atom.kind {
            case .text(let s):
                drawText(s, x: x, baseline: baseline, fontSize: fontSize,
                         bold: bold, color: color)
            case .node(let node):
                drawNode(node, x: x, baseline: baseline, fontSize: fontSize,
                         bold: bold, color: color)
            case .lineBreak:
                break
            }
            x += m.width
        }
        return line.height
    }

    private static func measure(atom: RichAtom, fontSize: CGFloat,
                                bold: Bool) -> Metrics {
        switch atom.kind {
        case .text(let s):
            return measureText(s, fontSize: fontSize, bold: bold)
        case .node(let node):
            return measure(node: node, fontSize: fontSize, bold: bold)
        case .lineBreak:
            return Metrics()
        }
    }

    private static func measureText(_ s: String, fontSize: CGFloat,
                                    bold: Bool) -> Metrics {
        let f = font(fontSize, bold: bold)
        let w = (s as NSString).size(withAttributes: [.font: f]).width
        return Metrics(width: w, ascent: f.ascender, descent: -f.descender)
    }

    private static func measure(nodes: [MathNode], fontSize: CGFloat,
                                bold: Bool) -> Metrics {
        var out = Metrics()
        for node in nodes {
            let m = measure(node: node, fontSize: fontSize, bold: bold)
            out.width += m.width
            out.ascent = max(out.ascent, m.ascent)
            out.descent = max(out.descent, m.descent)
        }
        if out.ascent == 0 { out.ascent = font(fontSize, bold: bold).ascender }
        if out.descent == 0 { out.descent = -font(fontSize, bold: bold).descender }
        return out
    }

    private static func measure(node: MathNode, fontSize: CGFloat,
                                bold: Bool) -> Metrics {
        switch node {
        case .text(let s):
            return measureText(s, fontSize: fontSize, bold: bold)
        case .group(let children):
            return measure(nodes: children, fontSize: fontSize, bold: bold)
        case .sub(let children):
            let m = measure(nodes: children, fontSize: fontSize * 0.7, bold: bold)
            return Metrics(width: m.width,
                           ascent: max(m.ascent - fontSize * 0.22, fontSize * 0.3),
                           descent: m.descent + fontSize * 0.22)
        case .sup(let children):
            if LatexRenderer.plain(nodes: children) == "°" {
                return measureText("°", fontSize: fontSize, bold: bold)
            }
            let m = measure(nodes: children, fontSize: fontSize * 0.7, bold: bold)
            return Metrics(width: m.width,
                           ascent: m.ascent + fontSize * 0.38,
                           descent: max(m.descent - fontSize * 0.38, 0))
        case .fraction(let num, let den):
            let n = measure(nodes: num, fontSize: fontSize * 0.85, bold: bold)
            let d = measure(nodes: den, fontSize: fontSize * 0.85, bold: bold)
            let axis = fontSize * 0.32
            let gap: CGFloat = 3
            return Metrics(width: max(n.width, d.width) + 6,
                           ascent: axis + gap + n.height,
                           descent: max(gap + d.height - axis, fontSize * 0.3))
        case .sqrt(let children):
            let m = measure(nodes: children, fontSize: fontSize, bold: bold)
            let g = measureText("√", fontSize: fontSize * sqrtScale(children),
                                bold: bold)
            return Metrics(width: g.width + m.width + 2,
                           ascent: max(m.ascent + 4, g.ascent),
                           descent: max(m.descent, g.descent))
        case .vec(let children):
            let m = measure(nodes: children, fontSize: fontSize, bold: bold)
            return Metrics(width: m.width, ascent: m.ascent + fontSize * 0.34,
                           descent: m.descent)
        case .sum(let sub, let sup):
            let g = measureText("∑", fontSize: fontSize, bold: bold)
            let s1 = sup.map { measure(nodes: $0, fontSize: fontSize * 0.62, bold: bold) }
            let s2 = sub.map { measure(nodes: $0, fontSize: fontSize * 0.62, bold: bold) }
            return Metrics(width: max(g.width, s1?.width ?? 0, s2?.width ?? 0),
                           ascent: g.ascent + (s1?.height ?? 0),
                           descent: g.descent + (s2?.height ?? 0))
        case .cases(let rows):
            var w: CGFloat = 0
            var h: CGFloat = 0
            for row in rows {
                let m = measure(nodes: row, fontSize: fontSize * 0.92, bold: bold)
                w = max(w, m.width)
                h += m.height + 3
            }
            let brace = measureText("{", fontSize: fontSize, bold: bold)
            return Metrics(width: brace.width + w + 4,
                           ascent: h * 0.62, descent: h * 0.38)
        }
    }

    private static func sqrtScale(_ nodes: [MathNode]) -> CGFloat {
        var scale: CGFloat = 1.12
        for node in nodes {
            switch node {
            case .fraction, .cases: scale = max(scale, 1.95)
            case .sup, .sub, .sqrt, .sum: scale = max(scale, 1.45)
            case .group(let c), .vec(let c): scale = max(scale, sqrtScale(c))
            case .text: break
            }
        }
        return scale
    }

    private static func drawText(_ s: String, x: CGFloat, baseline: CGFloat,
                                 fontSize: CGFloat, bold: Bool, color: UIColor) {
        let f = font(fontSize, bold: bold)
        (s as NSString).draw(at: CGPoint(x: x, y: baseline - f.ascender),
                             withAttributes: [.font: f, .foregroundColor: color])
    }

    private static func drawNodes(_ nodes: [MathNode], x: CGFloat,
                                  baseline: CGFloat, fontSize: CGFloat,
                                  bold: Bool, color: UIColor) {
        var cx = x
        for node in nodes {
            drawNode(node, x: cx, baseline: baseline, fontSize: fontSize,
                     bold: bold, color: color)
            cx += measure(node: node, fontSize: fontSize, bold: bold).width
        }
    }

    private static func drawLine(from: CGPoint, to: CGPoint, color: UIColor) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        ctx.saveGState()
        color.setStroke()
        ctx.setLineWidth(1)
        ctx.move(to: from)
        ctx.addLine(to: to)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawNode(_ node: MathNode, x: CGFloat,
                                 baseline: CGFloat, fontSize: CGFloat,
                                 bold: Bool, color: UIColor) {
        switch node {
        case .text(let s):
            drawText(s, x: x, baseline: baseline, fontSize: fontSize,
                     bold: bold, color: color)
        case .group(let children):
            drawNodes(children, x: x, baseline: baseline, fontSize: fontSize,
                      bold: bold, color: color)
        case .sub(let children):
            drawNodes(children, x: x, baseline: baseline + fontSize * 0.22,
                      fontSize: fontSize * 0.7, bold: bold, color: color)
        case .sup(let children):
            if LatexRenderer.plain(nodes: children) == "°" {
                drawText("°", x: x, baseline: baseline, fontSize: fontSize,
                         bold: bold, color: color)
            } else {
                drawNodes(children, x: x, baseline: baseline - fontSize * 0.38,
                          fontSize: fontSize * 0.7, bold: bold, color: color)
            }
        case .fraction(let num, let den):
            let total = measure(node: node, fontSize: fontSize, bold: bold)
            let n = measure(nodes: num, fontSize: fontSize * 0.85, bold: bold)
            let d = measure(nodes: den, fontSize: fontSize * 0.85, bold: bold)
            let axis = fontSize * 0.32
            let barY = baseline - axis
            drawLine(from: CGPoint(x: x, y: barY),
                     to: CGPoint(x: x + total.width, y: barY), color: color)
            drawNodes(num, x: x + (total.width - n.width) / 2,
                      baseline: barY - 3 - n.descent,
                      fontSize: fontSize * 0.85, bold: bold, color: color)
            drawNodes(den, x: x + (total.width - d.width) / 2,
                      baseline: barY + 3 + d.ascent,
                      fontSize: fontSize * 0.85, bold: bold, color: color)
        case .sqrt(let children):
            let m = measure(nodes: children, fontSize: fontSize, bold: bold)
            let gSize = fontSize * sqrtScale(children)
            let g = measureText("√", fontSize: gSize, bold: bold)
            let topY = baseline - m.ascent - 3
            drawText("√", x: x, baseline: topY + g.ascent, fontSize: gSize,
                     bold: bold, color: color)
            drawLine(from: CGPoint(x: x + g.width - 2, y: topY),
                     to: CGPoint(x: x + g.width + m.width + 2, y: topY),
                     color: color)
            drawNodes(children, x: x + g.width + 1, baseline: baseline,
                      fontSize: fontSize, bold: bold, color: color)
        case .vec(let children):
            let m = measure(nodes: children, fontSize: fontSize, bold: bold)
            drawNodes(children, x: x, baseline: baseline, fontSize: fontSize,
                      bold: bold, color: color)
            let arrow = measureText("→", fontSize: fontSize * 0.8, bold: bold)
            drawText("→", x: x + max((m.width - arrow.width) / 2, 0),
                     baseline: baseline - m.ascent - fontSize * 0.08,
                     fontSize: fontSize * 0.8, bold: bold, color: color)
        case .sum(let sub, let sup):
            let total = measure(node: node, fontSize: fontSize, bold: bold)
            let g = measureText("∑", fontSize: fontSize, bold: bold)
            drawText("∑", x: x + (total.width - g.width) / 2, baseline: baseline,
                     fontSize: fontSize, bold: bold, color: color)
            if let sup {
                let m = measure(nodes: sup, fontSize: fontSize * 0.62, bold: bold)
                drawNodes(sup, x: x + (total.width - m.width) / 2,
                          baseline: baseline - g.ascent - m.descent,
                          fontSize: fontSize * 0.62, bold: bold, color: color)
            }
            if let sub {
                let m = measure(nodes: sub, fontSize: fontSize * 0.62, bold: bold)
                drawNodes(sub, x: x + (total.width - m.width) / 2,
                          baseline: baseline + g.descent + m.ascent,
                          fontSize: fontSize * 0.62, bold: bold, color: color)
            }
        case .cases(let rows):
            let total = measure(node: node, fontSize: fontSize, bold: bold)
            let braceSize = fontSize * CGFloat(max(1, rows.count)) * 1.02
            drawText("{", x: x, baseline: baseline + total.descent,
                     fontSize: braceSize, bold: bold, color: color)
            let brace = measureText("{", fontSize: fontSize, bold: bold)
            var rowBaseline = baseline - total.ascent
            for row in rows {
                let m = measure(nodes: row, fontSize: fontSize * 0.92, bold: bold)
                rowBaseline += m.ascent
                drawNodes(row, x: x + brace.width + 4, baseline: rowBaseline,
                          fontSize: fontSize * 0.92, bold: bold, color: color)
                rowBaseline += m.descent + 3
            }
        }
    }
}
#endif
