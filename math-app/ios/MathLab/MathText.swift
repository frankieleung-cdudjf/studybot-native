import SwiftUI

// MARK: - 横杠分数文本（解析 \frac{分子}{分母}，手写式上下排版，禁用斜杠）
// 与 ChemX ChemText 同标准：分子在上、分母在下、横线只覆盖分子分母
// 较宽者并居中紧凑；支持嵌套分数。无分数标记时退化为普通 Text。

struct MathText: View {
    var text: String
    var size: CGFloat = 17
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1
    private var scaledSize: CGFloat { min(size * scale, size * 1.6) }
    var weight: Font.Weight = .regular
    var color: Color = .primary

    var body: some View {
        if text.contains("\\frac{") {
            MathFlowLayout(spacing: 2, lineSpacing: 5) {
                ForEach(Array(MathToken.flatten(text).enumerated()), id: \.offset) { _, token in
                    MathTokenView(token: token, size: scaledSize, weight: weight, color: color)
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

    static func flatten(_ s: String) -> [MathToken] {
        parse(Array(s)).flatMap { token -> [MathToken] in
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

    private static func parse(_ chars: [Character]) -> [MathToken] {
        var i = 0
        func parseGroup() -> [MathToken] {
            // 调用时 chars[i] == "{"，消费到配对 "}"
            var tokens: [MathToken] = []
            var buf = ""
            func flush() { if !buf.isEmpty { tokens.append(.text(buf)); buf = "" } }
            i += 1
            while i < chars.count {
                if chars[i] == "}" { i += 1; break }
                if isFracStart(chars, i) {
                    flush()
                    i += 5 // "\frac"
                    let num = parseGroup()
                    let den = parseGroup()
                    tokens.append(.frac(num, den))
                } else {
                    buf.append(chars[i]); i += 1
                }
            }
            flush()
            return tokens
        }
        var tokens: [MathToken] = []
        var buf = ""
        func flush() { if !buf.isEmpty { tokens.append(.text(buf)); buf = "" } }
        while i < chars.count {
            if isFracStart(chars, i) {
                flush()
                i += 5
                let num = parseGroup()
                let den = parseGroup()
                tokens.append(.frac(num, den))
            } else {
                buf.append(chars[i]); i += 1
            }
        }
        flush()
        return tokens
    }

    private static func isFracStart(_ chars: [Character], _ i: Int) -> Bool {
        let pat: [Character] = ["\\", "f", "r", "a", "c", "{"]
        guard i + pat.count <= chars.count else { return false }
        for k in 0..<pat.count where chars[i + k] != pat[k] { return false }
        return true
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
                HStack(spacing: 1) {
                    ForEach(Array(num.enumerated()), id: \.offset) { _, t in
                        MathTokenView(token: t, size: size * 0.82, weight: weight, color: color)
                    }
                }
                Rectangle()
                    .fill(color)
                    .frame(height: max(1, size * 0.06))
                HStack(spacing: 1) {
                    ForEach(Array(den.enumerated()), id: \.offset) { _, t in
                        MathTokenView(token: t, size: size * 0.82, weight: weight, color: color)
                    }
                }
            }
            .fixedSize()
            .padding(.horizontal, 2)
        }
    }
}

/// 简单流式换行布局（分数与文本混排）
struct MathFlowLayout: Layout {
    var spacing: CGFloat = 2
    var lineSpacing: CGFloat = 5

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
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
            let lineHeight = line.map { subviews[$0].sizeThatFits(.unspecified).height }.max() ?? 0
            var lx = bounds.minX
            for idx in line {
                let s = subviews[idx].sizeThatFits(.unspecified)
                subviews[idx].place(at: CGPoint(x: lx, y: y + (lineHeight - s.height) / 2),
                                    proposal: ProposedViewSize(s))
                lx += s.width + spacing
            }
            y += lineHeight + lineSpacing
        }
    }
}
