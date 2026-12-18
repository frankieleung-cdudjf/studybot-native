import SwiftUI
import UIKit
import Photos
import PDFKit
import Vision
import UniformTypeIdentifiers

// MARK: - 数境 MathX 思维导图（线G）
// 入口：考点 Tab「思维导图」+ 首页紧凑入口（不占首页大片）。
// 册 → 章 → 节（模块）→ 考点 一二三级多选，生成大括号式 / 树状式
// 两种布局可切换；节点含核心结论 / 公式 / 易错点，可展开折叠、
// 缩放平移、全屏；导出 PDF 与图片：保存相册（权限申请）、系统分享
// 用其他应用打开、本地「已生成」列表可预览 / 重命名 / 删除。
// 公式两轮检验：①生成前数据校验 + 自动规范化（去 $、横杠分数、
// 根号横线、上标下标），符号零乱码零 $；②导出渲染后 Vision OCR
// 回读，检查渲染图里无 $ / 无 frac 字样 / 无乱码符号。

// MARK: - 公式规范化与校验（第一轮：生成前数据校验）

enum MindMapNotation {
    /// 已知可渲染命令；其余反斜杠命令视为待规范化问题
    static let knownCommands: Set<String> = ["frac", "sqrt", "log", "ln"]

    struct Report {
        var textCount = 0
        var dollarCount = 0
        var unknownCommands: [String] = []
        var unbalanced = 0
        var slashFractions = 0
        var garbled = 0
        var isClean: Bool {
            unknownCommands.isEmpty && unbalanced == 0
                && slashFractions == 0 && garbled == 0
        }
        var summary: String {
            if isClean {
                return "公式校验通过：\(textCount) 条文本，规范化去除定界符共 \(dollarCount) 个，乱码 0"
            }
            return "公式校验发现问题：未知命令 \(unknownCommands.count) 处、括号不配平 \(unbalanced) 条、斜线分数 \(slashFractions) 处、乱码 \(garbled) 处（已自动规范化可处理部分）"
        }
    }

    static func validate(_ texts: [String]) -> Report {
        var report = Report()
        report.textCount = texts.count
        for text in texts {
            report.dollarCount += text.filter { $0 == "$" }.count
            if text.contains("\u{FFFD}") { report.garbled += 1 }
            if text.unicodeScalars.contains(where: {
                $0.value < 0x20 && $0.value != 0x0A
            }) { report.garbled += 1 }
            var depth = 0
            var balanced = true
            for ch in text {
                if ch == "{" { depth += 1 }
                if ch == "}" {
                    depth -= 1
                    if depth < 0 { balanced = false }
                }
            }
            if !balanced || depth != 0 { report.unbalanced += 1 }
            // 反斜杠命令扫描
            let chars = Array(text)
            var i = 0
            while i < chars.count {
                if chars[i] == "\\" {
                    var j = i + 1
                    var word = ""
                    while j < chars.count, chars[j].isLetter {
                        word.append(chars[j]); j += 1
                    }
                    if !word.isEmpty, !knownCommands.contains(word),
                       !report.unknownCommands.contains(word) {
                        report.unknownCommands.append(word)
                    }
                    i = max(j, i + 1)
                } else { i += 1 }
            }
            // 斜线分数 数字/数字（教材规范须横杠分数）
            if text.range(of: #"(?<![\w/])\d+\s*/\s*\d+(?![\w/])"#,
                          options: .regularExpression) != nil {
                report.slashFractions += 1
            }
        }
        return report
    }

    /// 规范化：去 $；\log → log；其余交给 MindMapText 解析
    /// （\frac 横杠分数、\sqrt 根号横线、^ 上标、_ 下标）。
    static func normalize(_ raw: String) -> String {
        raw.replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: "\\log", with: "log")
            .replacingOccurrences(of: "\\ln", with: "ln")
    }
}

// MARK: - 思维导图公式文本（横杠分数 / 根号横线 / 上下标）

indirect enum MMToken {
    case text(String)
    case frac([MMToken], [MMToken])
    case sqrt(index: [MMToken]?, body: [MMToken])
    case sup([MMToken])
    case sub([MMToken])
}

struct MMParser {
    let chars: [Character]
    var pos = 0

    mutating func parse(stopAtBrace: Bool) -> [MMToken] {
        var tokens: [MMToken] = []
        var buf = ""
        func flush() {
            if !buf.isEmpty { tokens.append(.text(buf)); buf = "" }
        }
        while pos < chars.count {
            let ch = chars[pos]
            if stopAtBrace, ch == "}" { pos += 1; break }
            if match("\\frac{") {
                flush(); pos += 6
                let num = parse(stopAtBrace: true)
                var den: [MMToken] = []
                if pos < chars.count, chars[pos] == "{" {
                    pos += 1
                    den = parse(stopAtBrace: true)
                }
                tokens.append(.frac(num, den))
            } else if match("\\sqrt") {
                flush(); pos += 5
                var index: [MMToken]? = nil
                if pos < chars.count, chars[pos] == "[" {
                    pos += 1
                    var inner = ""
                    while pos < chars.count, chars[pos] != "]" {
                        inner.append(chars[pos]); pos += 1
                    }
                    if pos < chars.count { pos += 1 }
                    var sub = MMParser(chars: Array(inner))
                    index = sub.parse(stopAtBrace: false)
                }
                var body: [MMToken] = []
                if pos < chars.count, chars[pos] == "{" {
                    pos += 1
                    body = parse(stopAtBrace: true)
                }
                tokens.append(.sqrt(index: index, body: body))
            } else if ch == "^" || ch == "_" {
                flush(); pos += 1
                var inner: [MMToken] = []
                if pos < chars.count, chars[pos] == "{" {
                    pos += 1
                    inner = parse(stopAtBrace: true)
                } else if pos < chars.count {
                    // 单字符上下标；括号组 (x+1) 整组作上标
                    if chars[pos] == "(" {
                        var depth = 0
                        var group = ""
                        while pos < chars.count {
                            let c = chars[pos]
                            group.append(c); pos += 1
                            if c == "(" { depth += 1 }
                            if c == ")" {
                                depth -= 1
                                if depth == 0 { break }
                            }
                        }
                        var sub = MMParser(chars: Array(group))
                        inner = sub.parse(stopAtBrace: false)
                    } else {
                        inner = [.text(String(chars[pos]))]
                        pos += 1
                    }
                }
                tokens.append(ch == "^" ? .sup(inner) : .sub(inner))
            } else if ch == "\\" {
                // 未知命令：去掉反斜杠只留词（校验环节已报告）
                pos += 1
                while pos < chars.count, chars[pos].isLetter {
                    buf.append(chars[pos]); pos += 1
                }
            } else {
                buf.append(ch); pos += 1
            }
        }
        flush()
        return tokens
    }

    private func match(_ pattern: String) -> Bool {
        let pat = Array(pattern)
        guard pos + pat.count <= chars.count else { return false }
        for k in 0..<pat.count where chars[pos + k] != pat[k] { return false }
        return true
    }
}

enum MMTextMeasure {
    static func tokens(_ raw: String) -> [MMToken] {
        var parser = MMParser(chars: Array(MindMapNotation.normalize(raw)))
        return parser.parse(stopAtBrace: false)
    }

    /// 估算单行宽度（pt），用于节点高度预估；宁宽勿窄防重叠
    static func width(_ tokens: [MMToken], size: CGFloat) -> CGFloat {
        tokens.reduce(0) { sum, token in sum + width(token, size: size) }
    }

    private static func width(_ token: MMToken, size: CGFloat) -> CGFloat {
        switch token {
        case .text(let t):
            return t.reduce(0) { sum, ch in
                if ch == " " { return sum + size * 0.32 }
                if ch.unicodeScalars.contains(where: { $0.value > 0x2E7F }) {
                    return sum + size * 1.02
                }
                return sum + size * 0.56
            }
        case .frac(let num, let den):
            return max(width(num, size: size * 0.82),
                       width(den, size: size * 0.82)) + 8
        case .sqrt(let index, let body):
            let idx = index.map { width($0, size: size * 0.62) } ?? 0
            return idx + size * 0.72 + width(body, size: size) + 4
        case .sup(let inner), .sub(let inner):
            return width(inner, size: size * 0.72) + 2
        }
    }

    /// 含分数 / 根式时行高放大
    static func lineHeightFactor(_ tokens: [MMToken]) -> CGFloat {
        for token in tokens {
            switch token {
            case .frac: return 1.9
            case .sqrt(_, let body):
                if lineHeightFactor(body) > 1.2 { return 1.7 }
            case .sup(let inner), .sub(let inner):
                if lineHeightFactor(inner) > 1.2 { return 1.8 }
            case .text: break
            }
        }
        return 1.0
    }

    /// 文本在给定宽度内预估高度
    static func height(_ raw: String, size: CGFloat, width avail: CGFloat) -> CGFloat {
        let toks = tokens(raw)
        let w = width(toks, size: size) * 1.18
        let lines = max(1, Int(ceil(w / max(avail, 40))))
        return CGFloat(lines) * size * 1.42 * lineHeightFactor(toks)
    }
}

struct MindMapText: View {
    var text: String
    var size: CGFloat = 14
    var weight: Font.Weight = .regular
    var color: Color = .primary

    var body: some View {
        let toks = MMTextMeasure.tokens(text)
        MathFlowLayout(spacing: 1, lineSpacing: 4) {
            ForEach(Array(flatten(toks).enumerated()), id: \.offset) { _, token in
                MMTokenView(token: token, size: size, weight: weight, color: color)
            }
        }
    }

    /// 长文本切块让流式布局可换行
    private func flatten(_ tokens: [MMToken]) -> [MMToken] {
        tokens.flatMap { token -> [MMToken] in
            guard case .text(let t) = token else { return [token] }
            var out: [MMToken] = []
            var cur = ""
            for ch in t {
                cur.append(ch)
                if "，。；：、,. ;:）)】".contains(ch) || cur.count >= 6 {
                    out.append(.text(cur)); cur = ""
                }
            }
            if !cur.isEmpty { out.append(.text(cur)) }
            return out
        }
    }
}

struct MMTokenView: View {
    var token: MMToken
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
            // 横杠分数：分子在上分母在下，横线只覆盖较宽者居中紧凑
            VStack(spacing: 1) {
                HStack(spacing: 1) {
                    ForEach(Array(num.enumerated()), id: \.offset) { _, t in
                        MMTokenView(token: t, size: size * 0.82,
                                    weight: weight, color: color)
                    }
                }
                Rectangle().fill(color)
                    .frame(height: max(1, size * 0.07))
                HStack(spacing: 1) {
                    ForEach(Array(den.enumerated()), id: \.offset) { _, t in
                        MMTokenView(token: t, size: size * 0.82,
                                    weight: weight, color: color)
                    }
                }
            }
            .fixedSize()
            .padding(.horizontal, 2)
        case .sqrt(let index, let body):
            // 根号：√ + 被开方数上方横线覆盖全部（教材规范）
            HStack(alignment: .top, spacing: 0) {
                if let index {
                    HStack(spacing: 0) {
                        ForEach(Array(index.enumerated()), id: \.offset) { _, t in
                            MMTokenView(token: t, size: size * 0.62,
                                        weight: weight, color: color)
                        }
                    }
                    .offset(x: 3, y: 1)
                }
                Text("√")
                    .font(.system(size: size * 1.08, weight: weight))
                    .foregroundStyle(color)
                HStack(spacing: 1) {
                    ForEach(Array(body.enumerated()), id: \.offset) { _, t in
                        MMTokenView(token: t, size: size,
                                    weight: weight, color: color)
                    }
                }
                .padding(.top, 2)
                .overlay(alignment: .top) {
                    Rectangle().fill(color)
                        .frame(height: max(1, size * 0.07))
                }
            }
            .fixedSize()
        case .sup(let inner):
            HStack(spacing: 0) {
                ForEach(Array(inner.enumerated()), id: \.offset) { _, t in
                    MMTokenView(token: t, size: size * 0.72,
                                weight: weight, color: color)
                }
            }
            .fixedSize()
            .offset(y: -size * 0.38)
        case .sub(let inner):
            HStack(spacing: 0) {
                ForEach(Array(inner.enumerated()), id: \.offset) { _, t in
                    MMTokenView(token: t, size: size * 0.72,
                                weight: weight, color: color)
                }
            }
            .fixedSize()
            .offset(y: size * 0.22)
        }
    }
}

// MARK: - 册 / 章 / 节 / 考点层级（五册 18 章 91 节 463 考点）

struct MMChapter: Identifiable {
    var id: String { book + "|" + chapter }
    var book: String
    var chapter: String
    var modules: [ContentModule]
    var subPointCount: Int { modules.reduce(0) { $0 + $1.subPoints.count } }
}

struct MMBook: Identifiable {
    var id: String { name }
    var name: String
    var chapters: [MMChapter]
    var moduleCount: Int { chapters.reduce(0) { $0 + $1.modules.count } }
    var subPointCount: Int { chapters.reduce(0) { $0 + $1.subPointCount } }
}

enum MindMapData {
    /// 按 math-data.json 原序分组：册 → 章 → 节（模块）→ 考点
    static let books: [MMBook] = {
        var order: [String] = []
        var grouped: [String: [String: [ContentModule]]] = [:]
        var chapterOrder: [String: [String]] = [:]
        for module in MathContentStore.modules {
            if grouped[module.book] == nil {
                order.append(module.book)
                grouped[module.book] = [:]
                chapterOrder[module.book] = []
            }
            if grouped[module.book]?[module.chapter] == nil {
                chapterOrder[module.book]?.append(module.chapter)
                grouped[module.book]?[module.chapter] = []
            }
            grouped[module.book]?[module.chapter]?.append(module)
        }
        return order.map { book in
            MMBook(name: book, chapters: (chapterOrder[book] ?? []).map { chapter in
                MMChapter(book: book, chapter: chapter,
                          modules: grouped[book]?[chapter] ?? [])
            })
        }
    }()

    static func allSubPointIDs(in modules: [ContentModule]) -> [String] {
        modules.flatMap { $0.subPoints.map { $0.id } }
    }
}

// MARK: - 导图节点树

enum MMLayoutKind: String, CaseIterable, Identifiable {
    case brace = "大括号式"
    case tree = "树状式"
    var id: String { rawValue }
}

struct MMDetailLine: Identifiable {
    var id = UUID()
    var label: String
    var text: String
    var kind: Kind
    enum Kind { case core, formula, pitfall }
}

struct MMNode: Identifiable {
    var id: String
    var title: String
    var subtitle: String = ""
    var depth: Int
    /// 宽度档位：单册/单章省层级后 depth 变小，宽度仍按原层级
    var widthDepth: Int? = nil
    var detail: [MMDetailLine] = []
    var children: [MMNode] = []
    var descendantCount: Int {
        children.reduce(0) { $0 + 1 + $1.descendantCount }
    }
}

struct MMOptions {
    var showCore = true
    var showFormulas = true
    var showPitfalls = true
}

enum MindMapBuilder {
    /// 由已选考点 id 建树；未选中的节 / 章 / 册不入图。
    /// 公式挂节节点，核心结论与易错点挂考点节点。
    static func build(title: String, selected: Set<String>,
                      options: MMOptions) -> MMNode {
        var bookNodes: [MMNode] = []
        for book in MindMapData.books {
            var chapterNodes: [MMNode] = []
            for chapter in book.chapters {
                var moduleNodes: [MMNode] = []
                for module in chapter.modules {
                    let chosen = module.subPoints.filter { selected.contains($0.id) }
                    if chosen.isEmpty { continue }
                    let subNodes = chosen.map { sp -> MMNode in
                        var detail: [MMDetailLine] = []
                        if options.showCore {
                            for line in sp.fivePart.core {
                                detail.append(MMDetailLine(
                                    label: "核心", text: line, kind: .core))
                            }
                        }
                        if options.showPitfalls {
                            for line in sp.fivePart.pitfalls {
                                detail.append(MMDetailLine(
                                    label: "易错", text: line, kind: .pitfall))
                            }
                        }
                        return MMNode(id: "sp-" + sp.id, title: sp.name,
                                      depth: 4, detail: detail)
                    }
                    var moduleDetail: [MMDetailLine] = []
                    if options.showFormulas {
                        for formula in module.formulas {
                            moduleDetail.append(MMDetailLine(
                                label: "公式", text: formula, kind: .formula))
                        }
                    }
                    moduleNodes.append(MMNode(
                        id: "mod-" + module.id, title: module.name,
                        subtitle: module.frequency.isEmpty
                            ? "\(chosen.count) 个考点"
                            : "\(module.frequency) · \(chosen.count) 个考点",
                        depth: 3, detail: moduleDetail, children: subNodes))
                }
                if !moduleNodes.isEmpty {
                    chapterNodes.append(MMNode(
                        id: "ch-" + chapter.id, title: chapter.chapter,
                        subtitle: "\(moduleNodes.count) 节",
                        depth: 2, children: moduleNodes))
                }
            }
            if !chapterNodes.isEmpty {
                bookNodes.append(MMNode(
                    id: "book-" + book.name, title: book.name,
                    subtitle: "\(chapterNodes.count) 章",
                    depth: 1, children: chapterNodes))
            }
        }
        // 单册单章时省去冗余层级，图面更紧凑
        var children = bookNodes
        if bookNodes.count == 1, bookNodes[0].children.count == 1 {
            children = bookNodes[0].children[0].children
            children = children.map { node in
                var copy = node
                copy.widthDepth = node.depth
                copy.depth = 1
                copy.children = node.children.map { sub in
                    var s = sub
                    s.widthDepth = sub.depth
                    s.depth = 2
                    return s
                }
                return copy
            }
        } else if bookNodes.count == 1 {
            children = bookNodes[0].children
            children = children.map { node in
                var copy = node
                copy.widthDepth = node.depth
                copy.depth = 1
                copy.children = node.children.map { mod in
                    var m = mod
                    m.widthDepth = mod.depth
                    m.depth = 2
                    m.children = mod.children.map { sub in
                        var s = sub
                        s.widthDepth = sub.depth
                        s.depth = 3
                        return s
                    }
                    return m
                }
                return copy
            }
        }
        return MMNode(id: "root", title: title,
                      subtitle: "已选 \(selected.count) 个考点",
                      depth: 0, children: children)
    }

    /// 选中范围内的全部待渲染文本（生成前校验用）
    static func texts(selected: Set<String>, options: MMOptions) -> [String] {
        var out: [String] = []
        for module in MathContentStore.modules {
            let chosen = module.subPoints.filter { selected.contains($0.id) }
            if chosen.isEmpty { continue }
            if options.showFormulas { out += module.formulas }
            for sp in chosen {
                if options.showCore { out += sp.fivePart.core }
                if options.showPitfalls { out += sp.fivePart.pitfalls }
            }
        }
        return out
    }

    static func suggestedTitle(selected: Set<String>) -> String {
        var books: [String] = []
        var chapters: [String] = []
        var modules: [String] = []
        for module in MathContentStore.modules
        where module.subPoints.contains(where: { selected.contains($0.id) }) {
            if !books.contains(module.book) { books.append(module.book) }
            let ch = module.book + module.chapter
            if !chapters.contains(ch) { chapters.append(ch) }
            modules.append(module.name)
        }
        if modules.count == 1 { return modules[0] + "思维导图" }
        if chapters.count == 1 { return chapters[0] + "思维导图" }
        if books.count == 1 { return books[0] + "思维导图" }
        return "高中数学思维导图"
    }
}

// MARK: - 布局引擎（大括号 / 树状共用 tidy 布局，连接线不同）

struct MMLayout {
    var frames: [String: CGRect] = [:]
    var visibleIDs: [String] = []
    var size: CGSize = .zero
    var kind: MMLayoutKind = .brace
    var collapsed: Set<String> = []
}

enum MindMapLayoutEngine {
    static let columnWidths: [CGFloat] = [196, 176, 176, 252, 330]
    static func nodeWidth(depth: Int) -> CGFloat {
        columnWidths[min(max(depth, 0), columnWidths.count - 1)]
    }
    static func titleSize(depth: Int) -> CGFloat {
        [19, 17, 16, 16, 15][min(max(depth, 0), 4)]
    }

    static func nodeHeight(_ node: MMNode) -> CGFloat {
        let widthDepth = node.widthDepth ?? node.depth
        let width = nodeWidth(depth: widthDepth) - 24
        var height: CGFloat = 28
        height += MMTextMeasure.height(node.title,
                                       size: titleSize(depth: widthDepth),
                                       width: width)
        if !node.subtitle.isEmpty { height += 20 }
        for line in node.detail {
            height += 6
            height += MMTextMeasure.height(line.text, size: 13,
                                           width: width - 40)
        }
        return max(height, 52)
    }

    static func layout(root: MMNode, kind: MMLayoutKind,
                       collapsed: Set<String>) -> MMLayout {
        var result = MMLayout(kind: kind, collapsed: collapsed)
        let gapX: CGFloat = kind == .brace ? 72 : 58
        let gapY: CGFloat = 14
        let maxDepth = maxDepthOf(root, collapsed: collapsed)
        var levelWidths: [Int: CGFloat] = [:]
        func collectWidths(_ node: MMNode) {
            let w = nodeWidth(depth: node.widthDepth ?? node.depth)
            levelWidths[node.depth] = max(levelWidths[node.depth] ?? 0, w)
            if !collapsed.contains(node.id) {
                node.children.forEach(collectWidths)
            }
        }
        collectWidths(root)
        var columnX: [CGFloat] = []
        var x: CGFloat = 28
        for depth in 0...maxDepth {
            columnX.append(x)
            x += (levelWidths[depth] ?? nodeWidth(depth: depth)) + gapX
        }
        let totalWidth = x - gapX + 28

        // 后序：子树总高
        func subtreeHeight(_ node: MMNode) -> CGFloat {
            let own = nodeHeight(node)
            if collapsed.contains(node.id) || node.children.isEmpty {
                return own
            }
            let kids = node.children.map(subtreeHeight)
            let block = kids.reduce(0, +) + gapY * CGFloat(kids.count - 1)
            return max(own, block)
        }

        func place(_ node: MMNode, top: CGFloat) {
            let height = subtreeHeight(node)
            let own = nodeHeight(node)
            let centerY = top + height / 2
            let frame = CGRect(x: columnX[min(node.depth, maxDepth)],
                               y: centerY - own / 2,
                               width: nodeWidth(depth: node.widthDepth
                                                ?? node.depth),
                               height: own)
            result.frames[node.id] = frame
            result.visibleIDs.append(node.id)
            if collapsed.contains(node.id) { return }
            let kids = node.children
            if kids.isEmpty { return }
            let block = kids.map(subtreeHeight).reduce(0, +)
                + gapY * CGFloat(kids.count - 1)
            var childTop = centerY - block / 2
            for child in kids {
                place(child, top: childTop)
                childTop += subtreeHeight(child) + gapY
            }
        }

        let totalHeight = subtreeHeight(root) + 56
        place(root, top: 28)
        result.size = CGSize(width: totalWidth, height: totalHeight)
        return result
    }

    private static func maxDepthOf(_ node: MMNode,
                                   collapsed: Set<String>) -> Int {
        if collapsed.contains(node.id) || node.children.isEmpty {
            return node.depth
        }
        return node.children.map { maxDepthOf($0, collapsed: collapsed) }
            .max() ?? node.depth
    }

    static func nodeMap(_ root: MMNode) -> [String: MMNode] {
        var map: [String: MMNode] = [:]
        func walk(_ node: MMNode) {
            map[node.id] = node
            node.children.forEach(walk)
        }
        walk(root)
        return map
    }
}

// MARK: - 导图画布（交互与导出共用同一渲染，保证所见即所得）

struct MMCanvasView: View {
    var root: MMNode
    var layout: MMLayout
    var interactive: Bool
    var onToggle: ((String) -> Void)? = nil

    private var nodes: [String: MMNode] { MindMapLayoutEngine.nodeMap(root) }

    var body: some View {
        let map = nodes
        return ZStack(alignment: .topLeading) {
            connectors
            ForEach(layout.visibleIDs, id: \.self) { id in
                if let node = map[id], let frame = layout.frames[id] {
                    MMNodeCard(node: node,
                               collapsed: layout.collapsed.contains(id),
                               interactive: interactive) {
                        onToggle?(id)
                    }
                    .frame(width: frame.width, height: frame.height)
                    .offset(x: frame.minX, y: frame.minY)
                }
            }
        }
        .frame(width: layout.size.width, height: layout.size.height,
               alignment: .topLeading)
    }

    private var connectors: some View {
        Canvas { context, _ in
            let map = nodes
            for id in layout.visibleIDs {
                guard let node = map[id],
                      !layout.collapsed.contains(id),
                      !node.children.isEmpty,
                      let parent = layout.frames[id] else { continue }
                let childFrames = node.children.compactMap {
                    layout.frames[$0.id]
                }
                if childFrames.isEmpty { continue }
                let color = MMNodeCard.accent(depth: node.depth)
                if layout.kind == .tree {
                    for child in childFrames {
                        var path = Path()
                        let start = CGPoint(x: parent.maxX, y: parent.midY)
                        let end = CGPoint(x: child.minX, y: child.midY)
                        let bend = max(24, (end.x - start.x) * 0.5)
                        path.move(to: start)
                        path.addCurve(
                            to: end,
                            control1: CGPoint(x: start.x + bend, y: start.y),
                            control2: CGPoint(x: end.x - bend, y: end.y))
                        context.stroke(path,
                                       with: .color(color.opacity(0.55)),
                                       lineWidth: 2)
                        context.fill(
                            Path(ellipseIn: CGRect(x: end.x - 3,
                                                   y: end.y - 3,
                                                   width: 6, height: 6)),
                            with: .color(color))
                    }
                } else {
                    // 大括号式：父节点 → 括号尖 → 括号体 → 各子节点
                    let braceX = parent.maxX + 16
                    let braceW: CGFloat = 26
                    let top = childFrames.map { $0.midY }.min() ?? parent.midY
                    let bottom = childFrames.map { $0.midY }.max() ?? parent.midY
                    var link = Path()
                    link.move(to: CGPoint(x: parent.maxX, y: parent.midY))
                    link.addLine(to: CGPoint(x: braceX, y: (top + bottom) / 2))
                    context.stroke(link, with: .color(color.opacity(0.7)),
                                   lineWidth: 2.2)
                    context.stroke(
                        Self.bracePath(x: braceX, top: top, bottom: bottom,
                                       width: braceW),
                        with: .color(color),
                        style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
                    for child in childFrames {
                        var tick = Path()
                        tick.move(to: CGPoint(x: braceX + braceW,
                                              y: child.midY))
                        tick.addLine(to: CGPoint(x: child.minX,
                                                 y: child.midY))
                        context.stroke(tick,
                                       with: .color(color.opacity(0.55)),
                                       lineWidth: 1.8)
                    }
                }
            }
        }
        .frame(width: layout.size.width, height: layout.size.height)
    }

    /// 左尖大括号 { 路径：上下钩 + 中脊 + 左向尖
    static func bracePath(x: CGFloat, top: CGFloat, bottom: CGFloat,
                          width w: CGFloat) -> Path {
        let height = max(bottom - top, 36)
        let t = (top + bottom) / 2 - height / 2
        let b = t + height
        let mid = (t + b) / 2
        let arm = min(20, height * 0.16)
        let spineX = x + w * 0.52
        var path = Path()
        path.move(to: CGPoint(x: x + w, y: t))
        path.addCurve(to: CGPoint(x: spineX, y: t + arm * 1.5),
                      control1: CGPoint(x: x + w * 0.35, y: t),
                      control2: CGPoint(x: spineX, y: t + arm * 0.4))
        path.addLine(to: CGPoint(x: spineX, y: mid - arm))
        path.addCurve(to: CGPoint(x: x, y: mid),
                      control1: CGPoint(x: spineX, y: mid - arm * 0.35),
                      control2: CGPoint(x: x + w * 0.28, y: mid - arm * 0.28))
        path.addCurve(to: CGPoint(x: spineX, y: mid + arm),
                      control1: CGPoint(x: x + w * 0.28, y: mid + arm * 0.28),
                      control2: CGPoint(x: spineX, y: mid + arm * 0.35))
        path.addLine(to: CGPoint(x: spineX, y: b - arm * 1.5))
        path.addCurve(to: CGPoint(x: x + w, y: b),
                      control1: CGPoint(x: spineX, y: b - arm * 0.4),
                      control2: CGPoint(x: x + w * 0.35, y: b))
        return path
    }
}

struct MMNodeCard: View {
    var node: MMNode
    var collapsed: Bool
    var interactive: Bool
    var onToggle: () -> Void

    static func accent(depth: Int) -> Color {
        [Theme.violet, Theme.indigo, Theme.cyan,
         Color(red: 0.95, green: 0.45, blue: 0.20), Theme.mint][
            min(max(depth, 0), 4)]
    }

    var body: some View {
        let accent = Self.accent(depth: node.depth)
        VStack(alignment: .leading, spacing: 5) {
            MindMapText(
                text: node.title,
                size: MindMapLayoutEngine.titleSize(
                    depth: node.widthDepth ?? node.depth),
                weight: node.depth <= 2 ? .bold : .semibold,
                color: node.depth == 0 ? .white : .primary)
            if !node.subtitle.isEmpty {
                Text(node.subtitle)
                    .font(.caption)
                    .foregroundStyle(node.depth == 0
                                     ? Color.white.opacity(0.85)
                                     : Color.secondary)
            }
            ForEach(node.detail) { line in
                HStack(alignment: .top, spacing: 6) {
                    Text(line.label)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(detailColor(line.kind))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(detailColor(line.kind).opacity(0.14),
                                    in: Capsule())
                        .frame(width: 34, alignment: .leading)
                    MindMapText(text: line.text, size: 13,
                                color: .primary.opacity(0.88))
                }
            }
            if collapsed, !node.children.isEmpty {
                Text("已折叠 \(node.descendantCount) 个节点")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity,
               alignment: .topLeading)
        .background {
            if node.depth == 0 {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.heroGradient)
            } else {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.card)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(accent.opacity(node.depth == 0 ? 0 : 0.45),
                        lineWidth: 1.4))
        .overlay(alignment: .leading) {
            if node.depth > 0 {
                RoundedRectangle(cornerRadius: 3)
                    .fill(accent)
                    .frame(width: 5)
                    .padding(.vertical, 10)
                    .offset(x: -1)
            }
        }
        .shadow(color: .black.opacity(0.08), radius: 6, x: 0, y: 3)
        .overlay(alignment: .trailing) {
            if interactive, !node.children.isEmpty {
                Button(action: onToggle) {
                    Image(systemName: collapsed
                          ? "plus.circle.fill" : "minus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(accent)
                        .background(Circle().fill(Theme.card))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .offset(x: 14)
                .accessibilityLabel(collapsed ? "展开节点" : "折叠节点")
            }
        }
    }

    private func detailColor(_ kind: MMDetailLine.Kind) -> Color {
        switch kind {
        case .core: return Theme.indigo
        case .formula: return Theme.violet
        case .pitfall: return Color(red: 0.92, green: 0.32, blue: 0.28)
        }
    }
}

// MARK: - 导出渲染（图片 / PDF，所见即所得 + 渲染回读第二轮检验）

enum MindMapExporter {
    /// 导出视图：白底浅色，保证打印与相册里清晰
    @MainActor
    static func exportView(root: MMNode, layout: MMLayout) -> some View {
        MMCanvasView(root: root, layout: layout, interactive: false)
            .background(Color.white)
            .environment(\.colorScheme, .light)
    }

    @MainActor
    static func renderPNG(root: MMNode, layout: MMLayout) -> (data: Data, scale: CGFloat)? {
        let renderer = ImageRenderer(content: exportView(root: root, layout: layout))
        let maxDim = max(layout.size.width, layout.size.height)
        // 单边像素上限 9000，整章整册大图自动降采样并在 UI 明说
        let scale = min(2.5, 9000 / max(maxDim, 1))
        renderer.scale = max(scale, 0.2)
        guard let image = renderer.uiImage,
              let data = image.pngData() else { return nil }
        return (data, renderer.scale)
    }

    @MainActor
    static func renderPDF(root: MMNode, layout: MMLayout) -> Data? {
        // PDF 单页上限内等比缩放，文字走矢量绘制不糊
        let maxDim = max(layout.size.width, layout.size.height)
        let fit = min(1, 10000 / max(maxDim, 1))
        let pageSize = CGSize(width: layout.size.width * fit,
                              height: layout.size.height * fit)
        let renderer = ImageRenderer(content: exportView(root: root, layout: layout))
        renderer.proposedSize = ProposedViewSize(layout.size)
        let pdf = UIGraphicsPDFRenderer(
            bounds: CGRect(origin: .zero, size: pageSize))
        return pdf.pdfData { context in
            context.beginPage()
            let cg = context.cgContext
            cg.saveGState()
            cg.scaleBy(x: fit, y: fit)
            renderer.render { _, renderContext in
                renderContext(cg)
            }
            cg.restoreGState()
        }
    }

    /// 第二轮检验：渲染图 OCR 回读，无 $ / 无 frac / 无乱码符号
    static func ocrReadback(pngData: Data, title: String,
                            completion: @escaping (String) -> Void) {
        guard let image = UIImage(data: pngData),
              let cgImage = image.cgImage else {
            completion("渲染回读：图片解码失败，未能回读")
            return
        }
        DispatchQueue.global(qos: .userInitiated).async {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["zh-Hans", "en-US"]
            request.usesLanguageCorrection = false
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
                let text = (request.results ?? [])
                    .compactMap { $0.topCandidates(1).first?.string }
                    .joined(separator: " ")
                var problems: [String] = []
                if text.contains("$") { problems.append("发现定界符残留") }
                if text.lowercased().contains("frac") {
                    problems.append("发现 frac 字样")
                }
                if text.contains("\u{FFFD}") { problems.append("发现乱码符号") }
                let titleHead = String(title.prefix(4))
                let titleFound = titleHead.isEmpty || text.contains(titleHead)
                let message = problems.isEmpty
                    ? "渲染回读校验通过：图中无定界符、无命令字样、无乱码符号"
                        + (titleFound ? "，标题可读" : "（标题 OCR 未命中，请目视确认）")
                    : "渲染回读发现问题：" + problems.joined(separator: "、")
                DispatchQueue.main.async { completion(message) }
            } catch {
                DispatchQueue.main.async {
                    completion("渲染回读未能完成：\(error.localizedDescription)")
                }
            }
        }
    }

    /// 保存图片到相册（仅添加权限，拒绝时引导去设置）
    static func saveToPhotos(pngData: Data,
                             completion: @escaping (Bool, String) -> Void) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            DispatchQueue.main.async {
                switch status {
                case .authorized, .limited:
                    PHPhotoLibrary.shared().performChanges {
                        let request = PHAssetCreationRequest.forAsset()
                        request.addResource(with: .photo, data: pngData,
                                            options: nil)
                    } completionHandler: { success, error in
                        DispatchQueue.main.async {
                            completion(success, success
                                       ? "已保存到相册"
                                       : "保存失败：\(error?.localizedDescription ?? "未知错误")")
                        }
                    }
                case .denied, .restricted:
                    completion(false, "相册权限未开启：请到「设置 → 数境MathX → 照片」允许添加照片后再试")
                default:
                    completion(false, "相册权限状态未知，请重试")
                }
            }
        }
    }
}

/// 系统分享 / 用其他应用打开
struct MMShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items,
                                 applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController,
                                context: Context) {}
}

// MARK: - 本地「已生成」库（文件 + 索引，支持重命名 / 删除）

struct MMSavedItem: Identifiable, Codable {
    var id: String
    var title: String
    var kind: String          // pdf / png
    var layout: String
    var fileName: String
    var nodeCount: Int
    var createdAt: Date
}

final class MindMapLibrary: ObservableObject {
    static let shared = MindMapLibrary()
    @Published private(set) var items: [MMSavedItem] = []

    private var directory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory,
                                            in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("MindMaps", isDirectory: true)
        try? FileManager.default.createDirectory(
            at: dir, withIntermediateDirectories: true)
        return dir
    }
    private var indexURL: URL {
        directory.appendingPathComponent("index.json")
    }

    private init() { reload() }

    func reload() {
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode(
                [MMSavedItem].self, from: data) else {
            items = []
            return
        }
        // 文件已被外部删除的条目自动清理
        items = decoded.filter {
            FileManager.default.fileExists(
                atPath: directory.appendingPathComponent($0.fileName).path)
        }.sorted { $0.createdAt > $1.createdAt }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(items) {
            try? data.write(to: indexURL, options: .atomic)
        }
    }

    func fileURL(_ item: MMSavedItem) -> URL {
        directory.appendingPathComponent(item.fileName)
    }

    @discardableResult
    func save(data: Data, title: String, kind: String,
              layout: MMLayoutKind, nodeCount: Int) -> MMSavedItem? {
        let id = UUID().uuidString
        let safeTitle = Self.sanitized(title)
        let fileName = "\(safeTitle)-\(id.prefix(8)).\(kind)"
        let url = directory.appendingPathComponent(fileName)
        do {
            try data.write(to: url, options: .atomic)
        } catch { return nil }
        let item = MMSavedItem(id: id, title: title, kind: kind,
                               layout: layout.rawValue, fileName: fileName,
                               nodeCount: nodeCount, createdAt: Date())
        items.insert(item, at: 0)
        persist()
        return item
    }

    func rename(_ item: MMSavedItem, to newTitle: String) {
        let trimmed = newTitle.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty,
              let index = items.firstIndex(where: { $0.id == item.id })
        else { return }
        let newFileName = "\(Self.sanitized(trimmed))-\(item.id.prefix(8)).\(item.kind)"
        let oldURL = fileURL(item)
        let newURL = directory.appendingPathComponent(newFileName)
        if newFileName != item.fileName {
            try? FileManager.default.moveItem(at: oldURL, to: newURL)
        }
        items[index].title = trimmed
        items[index].fileName = newFileName
        persist()
    }

    func delete(_ item: MMSavedItem) {
        try? FileManager.default.removeItem(at: fileURL(item))
        items.removeAll { $0.id == item.id }
        persist()
    }

    func fileSizeText(_ item: MMSavedItem) -> String {
        let attrs = try? FileManager.default.attributesOfItem(
            atPath: fileURL(item).path)
        let bytes = (attrs?[.size] as? NSNumber)?.int64Value ?? 0
        if bytes >= 1_000_000 {
            return String(format: "%.1f MB", Double(bytes) / 1_000_000)
        }
        return "\(max(bytes / 1000, 1)) KB"
    }

    static func sanitized(_ title: String) -> String {
        let bad = CharacterSet(charactersIn: "/\\:*?\"<>|")
        let cleaned = title.components(separatedBy: bad).joined(separator: "-")
            .trimmingCharacters(in: .whitespaces)
        return cleaned.isEmpty ? "思维导图" : String(cleaned.prefix(40))
    }
}

// MARK: - 导图查看器（缩放平移 / 展开折叠 / 全屏 / 导出）

struct MindMapViewer: View {
    var root: MMNode
    @Binding var layoutKind: MMLayoutKind
    @Binding var collapsed: Set<String>
    var isFullscreen: Bool = false
    var onClose: (() -> Void)? = nil

    @State private var scale: CGFloat = 0.5
    @State private var lastScale: CGFloat = 0.5
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    @State private var fitted = false
    @State private var showFullscreen = false
    @State private var shareItems: [Any]? = nil
    @State private var alertMessage: String? = nil
    @State private var exporting = false
    @ObservedObject private var library = MindMapLibrary.shared

    private var layout: MMLayout {
        MindMapLayoutEngine.layout(root: root, kind: layoutKind,
                                   collapsed: collapsed)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Theme.background.ignoresSafeArea()
                MMCanvasView(root: root, layout: layout, interactive: true) { id in
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                        if collapsed.contains(id) { collapsed.remove(id) }
                        else { collapsed.insert(id) }
                    }
                }
                .scaleEffect(scale)
                .offset(offset)
                .frame(width: geo.size.width, height: geo.size.height)
                .gesture(dragGesture)
                .simultaneousGesture(magnifyGesture)
                .onTapGesture(count: 2) { toggleZoom(in: geo.size) }
                VStack {
                    Picker("布局", selection: $layoutKind) {
                        ForEach(MMLayoutKind.allCases) { kind in
                            Text(kind.rawValue).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 200)
                    .padding(4)
                    .background(.ultraThinMaterial, in: Capsule())
                    Spacer()
                }
                .padding(.top, 10)
                controls(in: geo.size)
            }
            .onAppear { fit(in: geo.size) }
            .onChange(of: geo.size) { newSize in
                // 旋转/分屏/台前调度 resize 后重新适配画布，
                // 不让导图裁切或缩在角落
                fit(in: newSize)
            }
            .onChange(of: layoutKind) { _ in fit(in: geo.size) }
        }
        .navigationTitle(root.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarContent }
        .fullScreenCover(isPresented: $showFullscreen) {
            NavigationStack {
                MindMapViewer(root: root, layoutKind: $layoutKind,
                              collapsed: $collapsed, isFullscreen: true) {
                    showFullscreen = false
                }
            }
        }
        .sheet(isPresented: Binding(
            get: { shareItems != nil },
            set: { if !$0 { shareItems = nil } })) {
            if let shareItems { MMShareSheet(items: shareItems) }
        }
        .alert("思维导图", isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } })) {
            Button("好", role: .cancel) { alertMessage = nil }
            if alertMessage?.contains("设置") == true {
                Button("去设置") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
        } message: {
            Text(alertMessage ?? "")
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if isFullscreen {
            ToolbarItem(placement: .topBarLeading) {
                Button("关闭") { onClose?() }
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button {
                    exportPNGToPhotos()
                } label: { Label("保存图片到相册", systemImage: "photo") }
                Button {
                    exportAndShare(kind: "pdf")
                } label: {
                    Label("导出 PDF · 分享/其他应用打开",
                          systemImage: safeSymbolName("doc.richtext", fallback: "doc.text"))
                }
                Button {
                    exportAndShare(kind: "png")
                } label: {
                    Label("导出图片 · 分享/其他应用打开",
                          systemImage: "square.and.arrow.up")
                }
                Divider()
                Button {
                    saveToLibrary(kind: "pdf")
                } label: { Label("保存 PDF 到「已生成」", systemImage: "tray.and.arrow.down") }
                Button {
                    saveToLibrary(kind: "png")
                } label: { Label("保存图片到「已生成」", systemImage: "tray.and.arrow.down") }
            } label: {
                if exporting {
                    ProgressView()
                } else {
                    Label("导出", systemImage: "square.and.arrow.up")
                }
            }
            .disabled(exporting)
        }
    }

    private func controls(in size: CGSize) -> some View {
        VStack {
            Spacer()
            HStack(spacing: 10) {
                controlButton(icon: "minus.magnifyingglass") {
                    zoom(by: 0.8)
                }
                Text("\(Int(scale * 100))%")
                    .font(.caption.weight(.semibold))
                    .frame(width: 48)
                controlButton(icon: "plus.magnifyingglass") {
                    zoom(by: 1.25)
                }
                controlButton(icon: "arrow.up.left.and.arrow.down.right") {
                    fit(in: size)
                }
                if !isFullscreen {
                    controlButton(icon: safeSymbolName("arrow.up.left.and.arrow.down.right.rectangle", fallback: "arrow.up.left.and.arrow.down.right")) {
                        showFullscreen = true
                    }
                }
                controlButton(icon: "arrow.counterclockwise") {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                        collapsed = []
                    }
                    fit(in: size)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: 1))
            .padding(.bottom, isFullscreen ? 18 : 86)
        }
    }

    private func controlButton(icon: String,
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.violet)
                .frame(width: 40, height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.88))
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                offset = CGSize(
                    width: lastOffset.width + value.translation.width,
                    height: lastOffset.height + value.translation.height)
            }
            .onEnded { _ in lastOffset = offset }
    }

    private var magnifyGesture: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                scale = min(max(lastScale * value, 0.05), 3)
            }
            .onEnded { _ in lastScale = scale }
    }

    private func zoom(by factor: CGFloat) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            scale = min(max(scale * factor, 0.05), 3)
            lastScale = scale
        }
    }

    /// 适应宽度：整章图面很高，按高适应会缩成一条线；
    /// 按宽适应并顶对齐，上下平移阅读，双击再放大。
    private func fitScale(in size: CGSize) -> CGFloat {
        let content = layout.size
        guard content.width > 0, content.height > 0,
              size.width > 10, size.height > 10 else { return 0.5 }
        return min(1, (size.width - 16) / content.width)
    }

    private func fit(in size: CGSize) {
        guard size.width > 10, size.height > 10 else { return }
        let target = fitScale(in: size)
        let renderedHeight = layout.size.height * target
        let topInset: CGFloat = 76
        let dy = topInset - (size.height - renderedHeight) / 2
        withAnimation(.spring(response: 0.45, dampingFraction: 0.88)) {
            scale = target
            lastScale = target
            offset = CGSize(width: 0, height: max(dy, 0))
            lastOffset = offset
        }
        fitted = true
    }

    private func toggleZoom(in size: CGSize) {
        if scale > fitScale(in: size) * 1.4 {
            fit(in: size)
        } else {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                scale = min(max(fitScale(in: size) * 2.2, 0.6), 2)
                lastScale = scale
            }
        }
    }

    // MARK: 导出动作

    @MainActor
    private func makePNG() -> (data: Data, scale: CGFloat)? {
        MindMapExporter.renderPNG(root: root, layout: layout)
    }

    private func exportPNGToPhotos() {
        exporting = true
        Task { @MainActor in
            defer { exporting = false }
            guard let png = makePNG() else {
                alertMessage = "图片渲染失败，请缩小选择范围后重试"
                return
            }
            MindMapExporter.saveToPhotos(pngData: png.data) { _, message in
                MindMapExporter.ocrReadback(
                    pngData: png.data, title: root.title) { readback in
                    alertMessage = message + "\n" + readback
                        + (png.scale < 1
                           ? "\n图面较大已等比缩小导出，建议按章生成更清晰" : "")
                }
            }
        }
    }

    private func exportAndShare(kind: String) {
        exporting = true
        Task { @MainActor in
            defer { exporting = false }
            guard let item = renderAndSave(kind: kind) else {
                alertMessage = "导出失败，请缩小选择范围后重试"
                return
            }
            shareItems = [library.fileURL(item)]
        }
    }

    private func saveToLibrary(kind: String) {
        exporting = true
        Task { @MainActor in
            defer { exporting = false }
            guard let item = renderAndSave(kind: kind) else {
                alertMessage = "保存失败，请缩小选择范围后重试"
                return
            }
            let readbackNote: String
            if kind == "png",
               let data = try? Data(contentsOf: library.fileURL(item)) {
                readbackNote = await withCheckedContinuation { continuation in
                    MindMapExporter.ocrReadback(
                        pngData: data, title: root.title) {
                        continuation.resume(returning: $0)
                    }
                }
            } else {
                readbackNote = "PDF 为矢量文字页，放大不糊"
            }
            alertMessage = "已保存到「已生成」：\(item.title)"
                + "（\(kind.uppercased())）\n" + readbackNote
        }
    }

    @MainActor
    private func renderAndSave(kind: String) -> MMSavedItem? {
        let data: Data?
        if kind == "pdf" {
            data = MindMapExporter.renderPDF(root: root, layout: layout)
        } else {
            data = makePNG()?.data
        }
        guard let data else { return nil }
        return library.save(data: data, title: root.title, kind: kind,
                            layout: layoutKind,
                            nodeCount: layout.visibleIDs.count)
    }
}

// MARK: - 新建导图（册 → 章 → 节 → 考点三级多选）

struct MindMapBuilderView: View {
    @State private var selected: Set<String> = []
    @State private var expandedBooks: Set<String> = []
    @State private var expandedChapters: Set<String> = []
    @State private var expandedModules: Set<String> = []
    @State private var query = ""
    @State private var title = ""
    @State private var titleTouched = false
    @State private var options = MMOptions()
    @State private var layoutKind: MMLayoutKind = .brace
    @State private var collapsed: Set<String> = []
    @State private var generatedRoot: MMNode? = nil
    @State private var validationNote = ""

    private var books: [MMBook] { MindMapData.books }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerCard
                optionsCard
                CapsuleSearchField(placeholder: "搜考点定位：外接球 / 导数 / 椭圆",
                                   text: $query)
                selectionTree
                if !validationNote.isEmpty {
                    Label(validationNote, systemImage: "checkmark.shield")
                        .font(.footnote)
                        .foregroundStyle(Theme.mint)
                        .mathCard(padding: 12)
                }
                Color.clear.frame(height: 76)
            }
            .padding(16)
            .readableWidth(1100)
        }
        .pageBackground()
        .safeAreaInset(edge: .bottom) { generateBar }
        .navigationDestination(isPresented: Binding(
            get: { generatedRoot != nil },
            set: { if !$0 { generatedRoot = nil } })) {
            if let generatedRoot {
                MindMapViewer(root: generatedRoot, layoutKind: $layoutKind,
                              collapsed: $collapsed)
            }
        }
        .onAppear {
            if expandedBooks.isEmpty, let first = books.first {
                expandedBooks.insert(first.name)
                if let chapter = first.chapters.first {
                    expandedChapters.insert(chapter.id)
                }
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("按册 / 章 / 节 / 考点多选，生成思维导图",
                  systemImage: "point.3.connected.trianglepath.dotted")
                .font(.headline)
                .foregroundStyle(Theme.violet)
            Text("五册 \(books.reduce(0) { $0 + $1.chapters.count }) 章 · "
                 + "\(MathContentStore.modules.count) 节 · "
                 + "\(MathContentStore.subPoints.count) 个考点；"
                 + "勾选整章或整节，也可逐个考点细选。建议按章生成，图面最清晰。")
                .font(.footnote)
                .foregroundStyle(.secondary)
            TextField("导图标题（留空自动命名）", text: $title)
                .textFieldStyle(.roundedBorder)
                .onChange(of: title) { _ in titleTouched = true }
            HStack(spacing: 10) {
                Button("全选五册") {
                    selected = Set(MathContentStore.subPoints.map { $0.id })
                }
                .buttonStyle(.bordered)
                Button("清空") { selected = [] }
                    .buttonStyle(.bordered)
                Spacer()
                Text("已选 \(selected.count) 个考点")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.violet)
            }
        }
        .mathCard()
    }

    private var optionsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("布局").font(.subheadline.weight(.semibold))
                Spacer()
                Picker("布局", selection: $layoutKind) {
                    ForEach(MMLayoutKind.allCases) { kind in
                        Text(kind.rawValue).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 190)
            }
            HStack(spacing: 12) {
                Toggle("核心", isOn: $options.showCore).fixedSize()
                Toggle("公式", isOn: $options.showFormulas).fixedSize()
                Toggle("易错", isOn: $options.showPitfalls).fixedSize()
                Spacer()
            }
            .font(.subheadline)
            .toggleStyle(.switch)
        }
        .mathCard(padding: 14)
    }

    private var generateBar: some View {
        Button {
            generate()
        } label: {
            Label(selected.isEmpty
                  ? "先勾选章 / 节 / 考点"
                  : "生成思维导图（\(selected.count) 个考点 · \(layoutKind.rawValue)）",
                  systemImage: "wand.and.stars")
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 52)
        }
        .buttonStyle(PressableStyle())
        .background(selected.isEmpty
                    ? AnyShapeStyle(Color.gray.opacity(0.35))
                    : AnyShapeStyle(Theme.heroGradient),
                    in: Capsule())
        .foregroundStyle(.white)
        .disabled(selected.isEmpty)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private func generate() {
        // 第一轮检验：生成前数据校验，问题自动规范化并明说
        let texts = MindMapBuilder.texts(selected: selected, options: options)
        let report = MindMapNotation.validate(texts)
        validationNote = report.summary
        let finalTitle = titleTouched
            && !title.trimmingCharacters(in: .whitespaces).isEmpty
            ? title.trimmingCharacters(in: .whitespaces)
            : MindMapBuilder.suggestedTitle(selected: selected)
        collapsed = []
        generatedRoot = MindMapBuilder.build(
            title: finalTitle, selected: selected, options: options)
    }

    // MARK: 选择树

    private var selectionTree: some View {
        LazyVStack(alignment: .leading, spacing: 12) {
            ForEach(books) { book in
                bookSection(book)
            }
        }
    }

    private func matches(_ sp: ContentSubPoint) -> Bool {
        let q = query.trimmingCharacters(in: .whitespaces)
        return q.isEmpty || sp.name.contains(q) || sp.moduleName.contains(q)
            || sp.keywords.contains(q)
    }

    @ViewBuilder
    private func bookSection(_ book: MMBook) -> some View {
        let bookIDs = book.chapters.flatMap {
            MindMapData.allSubPointIDs(in: $0.modules)
        }
        let searching = !query.trimmingCharacters(in: .whitespaces).isEmpty
        let visibleChapters = book.chapters.filter { chapter in
            !searching || chapter.modules.contains {
                $0.subPoints.contains(where: matches)
            }
        }
        if !visibleChapters.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    checkButton(ids: bookIDs)
                    Button {
                        expandedBooks = toggled(expandedBooks, book.name)
                    } label: {
                        HStack {
                            Text(book.name).font(.headline)
                            TagChip(text: "\(book.chapters.count) 章 · \(book.moduleCount) 节 · \(book.subPointCount) 考点")
                            Spacer()
                            Image(systemName: expandedBooks.contains(book.name)
                                  || searching
                                  ? "chevron.up" : "chevron.down")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                if expandedBooks.contains(book.name) || searching {
                    ForEach(visibleChapters) { chapter in
                        chapterSection(chapter, searching: searching)
                    }
                }
            }
            .mathCard(padding: 14)
        }
    }

    @ViewBuilder
    private func chapterSection(_ chapter: MMChapter,
                                searching: Bool) -> some View {
        let chapterIDs = MindMapData.allSubPointIDs(in: chapter.modules)
        let visibleModules = chapter.modules.filter { module in
            !searching || module.subPoints.contains(where: matches)
        }
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                checkButton(ids: chapterIDs)
                Button {
                    expandedChapters = toggled(expandedChapters, chapter.id)
                } label: {
                    HStack {
                        Text(chapter.chapter)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.indigo)
                        Text("\(chapter.modules.count) 节 · \(chapter.subPointCount) 考点")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Image(systemName: expandedChapters.contains(chapter.id)
                              || searching
                              ? "chevron.up" : "chevron.down")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            if expandedChapters.contains(chapter.id) || searching {
                ForEach(visibleModules) { module in
                    moduleSection(module, searching: searching)
                }
            }
        }
        .padding(.leading, 6)
    }

    @ViewBuilder
    private func moduleSection(_ module: ContentModule,
                               searching: Bool) -> some View {
        let moduleIDs = module.subPoints.map { $0.id }
        let visiblePoints = module.subPoints.filter(matches)
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                checkButton(ids: moduleIDs)
                Button {
                    expandedModules = toggled(expandedModules, module.id)
                } label: {
                    HStack(spacing: 6) {
                        Text(module.name)
                            .font(.subheadline.weight(.semibold))
                            .multilineTextAlignment(.leading)
                        if !module.frequency.isEmpty {
                            TagChip(text: module.frequency, tint: Theme.amber)
                        }
                        Spacer()
                        Text("\(module.subPoints.count) 考点")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Image(systemName: expandedModules.contains(module.id)
                              || searching
                              ? "chevron.up" : "chevron.down")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            if expandedModules.contains(module.id) || searching {
                ForEach(visiblePoints) { sp in
                    HStack(spacing: 8) {
                        checkButton(ids: [sp.id])
                        Text(sp.name)
                            .font(.subheadline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.leading, 26)
                    .frame(minHeight: 40)
                }
            }
        }
        .padding(.leading, 8)
    }

    /// 三态勾选：全选 / 部分 / 未选，点按整组选或清
    private func checkButton(ids: [String]) -> some View {
        let chosen = ids.filter { selected.contains($0) }.count
        let state: String = chosen == 0 ? "square"
            : (chosen == ids.count ? "checkmark.square.fill"
               : "minus.square.fill")
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                if chosen == ids.count {
                    ids.forEach { selected.remove($0) }
                } else {
                    ids.forEach { selected.insert($0) }
                }
            }
        } label: {
            Image(systemName: state)
                .font(.title3)
                .foregroundStyle(chosen == 0 ? Color.secondary : Theme.violet)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.85))
        .accessibilityLabel(chosen == ids.count ? "取消整组选择" : "整组选择")
    }

    private func toggled(_ set: Set<String>, _ key: String) -> Set<String> {
        var copy = set
        if copy.contains(key) { copy.remove(key) }
        else { copy.insert(key) }
        return copy
    }
}

// MARK: - 思维导图主页（新建 / 已生成）

struct MindMapHomeView: View {
    @State private var segment = "新建导图"
    @ObservedObject private var library = MindMapLibrary.shared

    var body: some View {
        VStack(spacing: 0) {
            ChipRow(options: ["新建导图", "已生成（\(library.items.count)）"],
                    selection: $segment)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .readableWidth(1100)
            if segment == "新建导图" {
                MindMapBuilderView()
            } else {
                MindMapSavedListView()
            }
        }
        .pageBackground()
        .navigationTitle("思维导图")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { library.reload() }
    }
}

// MARK: - 已生成列表（预览 / 分享 / 重命名 / 删除）

struct MindMapSavedListView: View {
    @ObservedObject private var library = MindMapLibrary.shared
    @State private var previewItem: MMSavedItem? = nil
    @State private var renameItem: MMSavedItem? = nil
    @State private var renameText = ""
    @State private var deleteItem: MMSavedItem? = nil
    @State private var shareItems: [Any]? = nil
    @State private var alertMessage: String? = nil

    var body: some View {
        Group {
            if library.items.isEmpty {
                ScrollView {
                    EmptyStateView(
                        icon: "tray",
                        title: "还没有已生成的导图",
                        message: "在「新建导图」勾选章 / 节 / 考点生成后，"
                            + "点右上角导出保存到这里，可分享、重命名或删除。")
                        .padding(.top, 40)
                }
            } else {
                List {
                    ForEach(library.items) { item in
                        row(item)
                            .listRowBackground(Theme.card)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    deleteItem = item
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                                Button {
                                    renameText = item.title
                                    renameItem = item
                                } label: {
                                    Label("重命名", systemImage: "pencil")
                                }
                                .tint(Theme.indigo)
                            }
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .bottomTabClearance()
        .fullScreenCover(item: $previewItem) { item in
            MindMapPreviewView(item: item)
        }
        .sheet(isPresented: Binding(
            get: { shareItems != nil },
            set: { if !$0 { shareItems = nil } })) {
            if let shareItems { MMShareSheet(items: shareItems) }
        }
        .alert("重命名导图", isPresented: Binding(
            get: { renameItem != nil },
            set: { if !$0 { renameItem = nil } })) {
            TextField("新名称", text: $renameText)
            Button("取消", role: .cancel) { renameItem = nil }
            Button("保存") {
                if let renameItem {
                    library.rename(renameItem, to: renameText)
                }
                renameItem = nil
            }
        }
        .confirmationDialog("删除这张导图？文件将从本机移除。",
                            isPresented: Binding(
                                get: { deleteItem != nil },
                                set: { if !$0 { deleteItem = nil } }),
                            titleVisibility: .visible) {
            Button("删除", role: .destructive) {
                if let deleteItem { library.delete(deleteItem) }
                deleteItem = nil
            }
            Button("取消", role: .cancel) { deleteItem = nil }
        }
        .alert("思维导图", isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } })) {
            Button("好", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
    }

    private func row(_ item: MMSavedItem) -> some View {
        HStack(spacing: 12) {
            thumbnail(item)
                .frame(width: 64, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 10,
                                            style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .stroke(Theme.cardStroke, lineWidth: 1))
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                HStack(spacing: 6) {
                    TagChip(text: item.kind.uppercased(),
                            tint: item.kind == "pdf" ? Theme.indigo : Theme.mint)
                    Text("\(item.layout) · \(item.nodeCount) 节点 · \(library.fileSizeText(item))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(item.createdAt.formatted(
                    date: .abbreviated, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Menu {
                Button {
                    previewItem = item
                } label: { Label("预览", systemImage: "eye") }
                Button {
                    shareItems = [library.fileURL(item)]
                } label: {
                    Label("分享 / 其他应用打开",
                          systemImage: "square.and.arrow.up")
                }
                if item.kind == "png" {
                    Button {
                        saveItemToPhotos(item)
                    } label: { Label("保存到相册", systemImage: "photo") }
                }
                Button {
                    renameText = item.title
                    renameItem = item
                } label: { Label("重命名", systemImage: "pencil") }
                Button(role: .destructive) {
                    deleteItem = item
                } label: { Label("删除", systemImage: "trash") }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.title3)
                    .foregroundStyle(Theme.violet)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { previewItem = item }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func thumbnail(_ item: MMSavedItem) -> some View {
        if let image = Self.thumbnailImage(url: library.fileURL(item),
                                           kind: item.kind) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            ZStack {
                Theme.violet.opacity(0.12)
                Image(systemName: item.kind == "pdf"
                      ? safeSymbolName("doc.richtext", fallback: "doc.text") : "photo")
                    .foregroundStyle(Theme.violet)
            }
        }
    }

    static func thumbnailImage(url: URL, kind: String) -> UIImage? {
        if kind == "png" {
            return UIImage(contentsOfFile: url.path)
        }
        guard let document = PDFDocument(url: url),
              let page = document.page(at: 0) else { return nil }
        return page.thumbnail(of: CGSize(width: 256, height: 192),
                              for: .mediaBox)
    }

    private func saveItemToPhotos(_ item: MMSavedItem) {
        guard let data = try? Data(contentsOf: library.fileURL(item)) else {
            alertMessage = "文件读取失败"
            return
        }
        MindMapExporter.saveToPhotos(pngData: data) { _, message in
            alertMessage = message
        }
    }
}

/// 已生成预览：图片可缩放，PDF 用系统阅读器
struct MindMapPreviewView: View {
    var item: MMSavedItem
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var library = MindMapLibrary.shared
    @State private var shareItems: [Any]? = nil

    var body: some View {
        NavigationStack {
            Group {
                if item.kind == "pdf" {
                    MMPDFView(url: library.fileURL(item))
                } else if let image = UIImage(
                    contentsOfFile: library.fileURL(item).path) {
                    ScrollView([.horizontal, .vertical]) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: 1600)
                    }
                    .background(Color.black.opacity(0.92))
                } else {
                    EmptyStateView(icon: "exclamationmark.triangle",
                                   title: "文件不存在",
                                   message: "这张导图的文件已被移除。")
                }
            }
            .navigationTitle(item.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        shareItems = [library.fileURL(item)]
                    } label: {
                        Label("分享", systemImage: "square.and.arrow.up")
                    }
                }
            }
            .sheet(isPresented: Binding(
                get: { shareItems != nil },
                set: { if !$0 { shareItems = nil } })) {
                if let shareItems { MMShareSheet(items: shareItems) }
            }
        }
    }
}

struct MMPDFView: UIViewRepresentable {
    var url: URL
    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.document = PDFDocument(url: url)
        return view
    }
    func updateUIView(_ view: PDFView, context: Context) {
        if view.document == nil {
            view.document = PDFDocument(url: url)
        }
    }
}

// MARK: - CI 截图演示数据（启动参数触发，非真机验收）

enum MindMapSample {
    static func root() -> MMNode {
        let firstChapter = MindMapData.books.first?.chapters.first
        let ids = Set(firstChapter.map {
            MindMapData.allSubPointIDs(in: $0.modules)
        } ?? [])
        return MindMapBuilder.build(
            title: MindMapBuilder.suggestedTitle(selected: ids),
            selected: ids, options: MMOptions())
    }
}
