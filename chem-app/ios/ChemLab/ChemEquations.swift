import SwiftUI

// MARK: - 方程式规范排版（课本手写规范）
// 条件（△ / 点燃 / 催化剂 / 高温高压…）一律渲染在等号上方，
// 绝不以尾随汉字形式跟在方程式后面；数据里内嵌的条件词会被解析出来上移。

enum EquationParser {
    /// 已知条件词（长词优先匹配，避免「催化剂加热」被拆开）
    static let knownConditions: [String] = [
        "高温高压催化剂", "高温、高压、催化剂", "催化剂加热", "浓硫酸加热",
        "醇溶液加热", "水溶液加热", "熔融通电", "高温高压", "加热加压",
        "催化剂", "浓硫酸", "稀硫酸", "光照", "点燃", "加热", "高温",
        "通电", "放电", "常温", "△", "Δ",
    ]

    struct Parsed {
        var left: String
        var right: String
        var condition: String
        var reversible: Bool
    }

    private static var parseCache: [String: Parsed] = [:]
    static func clearParseCache() { parseCache.removeAll() }

    static func parse(equation raw: String, condition given: String = "") -> Parsed {
        let cacheKey = raw + "|" + given
        if let cached = parseCache[cacheKey] { return cached }
        let result = parseUncached(equation: raw, condition: given)
        if parseCache.count > 1024 { parseCache.removeAll() }
        parseCache[cacheKey] = result
        return result
    }

    private static func parseUncached(equation raw: String, condition given: String = "") -> Parsed {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        for tail in ["。", "；", ";"] where text.hasSuffix(tail) { text.removeLast() }
        var condition = given.trimmingCharacters(in: .whitespaces)

        // 1) 先按等号 / 可逆号 / 箭头切分
        var left = text, right = "", reversible = false
        if let r = text.range(of: "⇌") {
            left = String(text[..<r.lowerBound]); right = String(text[r.upperBound...])
            reversible = true
        } else if let r = text.range(of: "=") {
            left = String(text[..<r.lowerBound]); right = String(text[r.upperBound...])
        } else if let r = text.range(of: "→") {
            left = String(text[..<r.lowerBound]); right = String(text[r.upperBound...])
        } else {
            // 2) 无等号的旧写法：2H₂+O₂ 点燃 2H₂O —— 条件词夹在中间
            for cond in knownConditions {
                if let r = text.range(of: " \(cond) ") {
                    left = String(text[..<r.lowerBound])
                    right = String(text[r.upperBound...])
                    if condition.isEmpty { condition = cond }
                    break
                }
            }
        }

        // 3) 左侧尾部内嵌条件（如 …O₂点燃 = …）上移
        for cond in knownConditions where cond.count > 1 {
            let t = left.trimmingCharacters(in: .whitespaces)
            if t.hasSuffix(cond), t.count > cond.count {
                left = String(t.dropLast(cond.count))
                if condition.isEmpty { condition = cond }
                break
            }
        }
        // 4) 右侧尾随条件汉字一律剥离（绝不尾随），并入条件
        for cond in knownConditions where cond.count > 1 {
            let t = right.trimmingCharacters(in: .whitespaces)
            for suffix in ["（\(cond)）", "(\(cond))", " \(cond)", cond] where t.hasSuffix(suffix) {
                // 仅当剥离后仍有产物、且尾词不是产物本身时才剥
                let stripped = String(t.dropLast(suffix.count))
                    .trimmingCharacters(in: .whitespaces)
                if !stripped.isEmpty {
                    right = stripped
                    if condition.isEmpty { condition = cond }
                }
                break
            }
        }
        if condition == "常温" || condition == "室温" { condition = "" } // 课本不标注
        return Parsed(left: subscriptedFormula(left.trimmingCharacters(in: .whitespaces)),
                      right: subscriptedFormula(right.trimmingCharacters(in: .whitespaces)),
                      condition: displayCondition(condition),
                      reversible: reversible)
    }

    /// 条件显示规范化：加热 → △；复合条件分两行（上：催化剂等，下：△）
    static func displayCondition(_ raw: String) -> String {
        var c = raw.trimmingCharacters(in: .whitespaces)
        if c.isEmpty { return "" }
        if c == "加热" { return "△" }
        if c.hasSuffix("加热"), c.count > 2 {
            let head = String(c.dropLast(2))
            return head + "\n△"
        }
        c = c.replacingOccurrences(of: "加热", with: "△")
        return c
    }
}

/// 单条方程式：左式 —(条件在等号上方)— 右式；过长时横向滚动不挤压
struct EquationText: View {
    var item: EquationItem
    var fontSize: CGFloat = 17
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    var body: some View {
        let p = EquationParser.parse(equation: item.equation, condition: item.condition)
        let size = min(fontSize * scale, fontSize * 1.5)
        // 杜绝横向滚动藏尾（曾出现 2NaCl 只露 2Na）：先逐级缩字号适宽，
        // 仍放不下则等号后换行，方程式永远完整可见、不截断。
        ViewThatFits(in: .horizontal) {
            equationRow(p, size: size)
            equationRow(p, size: size * 0.88)
            equationRow(p, size: size * 0.76)
            equationRow(p, size: size * 0.66)
            VStack(alignment: .leading, spacing: 4) {
                Text(p.left)
                    .font(.system(size: size * 0.82, weight: .semibold, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)
                HStack(alignment: .center, spacing: 8) {
                    equalsSign(condition: p.condition, reversible: p.reversible,
                               size: size * 0.82)
                    if !p.right.isEmpty {
                        Text(p.right)
                            .font(.system(size: size * 0.82, weight: .semibold,
                                          design: .rounded))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText(p))
    }

    private func equationRow(_ p: EquationParser.Parsed, size: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 8) {
            Text(p.left)
                .font(.system(size: size, weight: .semibold, design: .rounded))
                .lineLimit(1)
            equalsSign(condition: p.condition, reversible: p.reversible, size: size)
            if !p.right.isEmpty {
                Text(p.right)
                    .font(.system(size: size, weight: .semibold, design: .rounded))
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 2)
        .fixedSize(horizontal: true, vertical: false)
    }

    private func accessibilityText(_ p: EquationParser.Parsed) -> String {
        let cond = p.condition.isEmpty ? "" : "，条件 \(p.condition.replacingOccurrences(of: "\n", with: " "))"
        return "\(p.left) \(p.reversible ? "可逆生成" : "生成") \(p.right)\(cond)"
    }

    /// 等号：两条横线，条件文字居中置于上方（课本写法）
    private func equalsSign(condition: String, reversible: Bool, size: CGFloat) -> some View {
        let condLines = condition.isEmpty ? [] : condition.split(separator: "\n").map(String.init)
        let longest = condLines.map(\.count).max() ?? 0
        let width = max(38, CGFloat(longest) * size * 0.72 + 14)
        return VStack(spacing: 2) {
            ForEach(Array(condLines.enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(.system(size: size * 0.68, weight: .semibold))
                    .foregroundStyle(Theme.amber)
                    .lineLimit(1)
            }
            if reversible {
                Text("⇌")
                    .font(.system(size: size * 1.05, weight: .bold))
                    .foregroundStyle(Theme.teal)
                    .frame(width: width)
            } else {
                VStack(spacing: max(2.5, size * 0.18)) {
                    Rectangle().frame(width: width, height: max(1.6, size * 0.09))
                    Rectangle().frame(width: width, height: max(1.6, size * 0.09))
                }
                .foregroundStyle(Theme.teal)
                .padding(.vertical, 1)
            }
        }
        .frame(minWidth: width)
    }
}

/// 方程式列表小节（化学 / 离子 / 电极分组，附现象对应）
struct EquationListSection: View {
    var title: String
    var icon: String = "arrow.left.arrow.right"
    var items: [EquationItem]
    var emptyNote: String? = nil

    var body: some View {
        if !items.isEmpty || emptyNote != nil {
            VStack(alignment: .leading, spacing: 12) {
                Label(title, systemImage: icon)
                    .font(.headline).foregroundStyle(Theme.teal)
                if items.isEmpty, let emptyNote {
                    Text(emptyNote).font(.subheadline).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 8) {
                            if !item.kind.isEmpty { TagChip(text: item.kind) }
                            Spacer(minLength: 0)
                        }
                        EquationText(item: item)
                        if !item.note.isEmpty {
                            HStack(alignment: .top, spacing: 6) {
                                Image(systemName: "eye").font(.caption)
                                    .foregroundStyle(Theme.teal).padding(.top, 2)
                                Text(item.note).font(.footnote)
                                    .foregroundStyle(.secondary).lineSpacing(3)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        if !item.kind.contains("离子"), !item.kind.contains("电极") {
                            IonicInlineView(result: IonicEquationResolver.resolve(
                                equation: item.equation, condition: item.condition,
                                type: item.kind))
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.teal.opacity(0.07),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    if index < items.count - 1 { Divider().opacity(0.5) }
                }
            }
            .chemCard()
        }
    }
}

// MARK: - 数据兜底匹配（新字段缺失时用现有 reactions / relatedReactions）

enum EquationResolver {
    static func normalized(_ s: String) -> String {
        FormulaParser.normalize(s).lowercased()
    }

    /// 方程式中的物种集合（去系数、去状态标注后归一）
    static func species(in equation: String) -> Set<String> {
        let p = EquationParser.parse(equation: equation)
        var out = Set<String>()
        for side in [p.left, p.right] {
            for part in side.split(separator: "+") {
                var t = String(part).trimmingCharacters(in: .whitespaces)
                t = t.replacingOccurrences(of: "↑", with: "")
                    .replacingOccurrences(of: "↓", with: "")
                if let r = t.range(of: "(") { t = String(t[..<r.lowerBound]) }
                if let r = t.range(of: "（") { t = String(t[..<r.lowerBound]) }
                while let f = t.first, f.isNumber { t.removeFirst() }
                let n = normalized(t)
                if !n.isEmpty { out.insert(n) }
            }
        }
        return out
    }

    static func dedup(_ items: [EquationItem]) -> [EquationItem] {
        var seen = Set<String>(); var out: [EquationItem] = []
        for item in items {
            let key = normalized(item.equation)
            if !key.isEmpty, !seen.contains(key) {
                seen.insert(key); out.append(item)
            }
        }
        return out
    }

    /// 化合物常见反应：新字段优先；否则 relatedReactions + reactions 按分子式物种匹配
    @MainActor
    static func compoundReactions(_ compound: Compound, store: DataStore,
                                  limit: Int = 12) -> [EquationItem] {
        if !compound.commonReactions.isEmpty {
            return Array(dedup(compound.commonReactions).prefix(limit))
        }
        var items = compound.relatedReactions.map {
            EquationItem(equation: $0, kind: "化学方程式")
        }
        let formula = normalized(compound.formula)
        let matched = store.data.reactions.filter { r in
            species(in: r.equation).contains(formula)
                || (!compound.name.isEmpty && r.description.contains(compound.name))
        }
        items += matched.map {
            EquationItem(equation: $0.equation, condition: $0.condition,
                         note: $0.phenomenon.isEmpty ? $0.description : $0.phenomenon,
                         kind: $0.type.isEmpty ? "化学方程式" : $0.type)
        }
        return Array(dedup(items).prefix(limit))
    }

    /// 化合物离子方程式：新字段优先；否则从 reactions 的 ionicEquation 字段匹配
    @MainActor
    static func compoundIonic(_ compound: Compound, store: DataStore) -> [EquationItem] {
        if !compound.ionicReactions.isEmpty { return dedup(compound.ionicReactions) }
        let formula = normalized(compound.formula)
        return dedup(store.data.reactions.compactMap { r in
            guard !r.ionicEquation.isEmpty,
                  species(in: r.equation).contains(formula) else { return nil }
            return EquationItem(equation: r.ionicEquation, note: r.description,
                                kind: "离子方程式")
        })
    }

    /// 制备兜底：以该化合物为产物的反应（右侧物种含其分子式）
    @MainActor
    static func preparationReactions(_ compound: Compound, store: DataStore) -> [EquationItem] {
        let formula = normalized(compound.formula)
        return Array(dedup(store.data.reactions.compactMap { r in
            let p = EquationParser.parse(equation: r.equation, condition: r.condition)
            guard species(in: p.right).contains(formula) else { return nil }
            return EquationItem(equation: r.equation, condition: r.condition,
                                note: r.description, kind: "制备反应")
        }).prefix(4))
    }
}

// MARK: - 性质文本分区（物理 / 化学）

enum PropertySplitter {
    private static let physicalKeywords = [
        "色", "态", "气味", "密度", "熔点", "沸点", "溶解", "溶于", "挥发",
        "潮解", "硬度", "导电", "导热", "延展", "磁性", "黏", "稠", "油状",
        "晶体", "粉末", "液体", "气体", "固体", "不溶", "微溶", "易溶", "难溶",
    ]

    /// 返回 (物理性质, 化学性质)。新字段优先；否则 appearance + properties 按句分类。
    static func split(_ c: Compound) -> (physical: String, chemical: String) {
        if !c.physicalProperties.isEmpty || !c.chemicalProperties.isEmpty {
            let physical = c.physicalProperties.isEmpty
                ? c.appearance : c.physicalProperties
            let chemical = c.chemicalProperties.isEmpty
                ? c.properties : c.chemicalProperties
            return (physical, chemical)
        }
        var physical: [String] = []
        var chemical: [String] = []
        if !c.appearance.isEmpty { physical.append(c.appearance) }
        let sentences = c.properties
            .components(separatedBy: CharacterSet(charactersIn: "；;。"))
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        for s in sentences {
            if physicalKeywords.contains(where: { s.contains($0) }),
               !s.contains("反应"), !s.contains("氧化"), !s.contains("还原") {
                physical.append(s)
            } else {
                chemical.append(s)
            }
        }
        // 兜底：任一侧为空时把原文放回该侧，避免空分区
        if physical.isEmpty { physical = [c.appearance] }
        if chemical.isEmpty { chemical = [c.properties] }
        return (physical.filter { !$0.isEmpty }.joined(separator: "；"),
                chemical.filter { !$0.isEmpty }.joined(separator: "；"))
    }
}

// MARK: - 实验方程式（新字段优先 → 精选规则 → reactions 匹配 → 物理变化说明）

struct ExperimentEquations {
    var chemical: [EquationItem] = []
    var ionic: [EquationItem] = []
    var physicalNote: String? = nil   // 蒸馏/萃取等无化学方程式时说明
}

enum ExperimentEquationResolver {
    private struct Rule {
        var keywords: [String]
        var chemical: [EquationItem]
        var ionic: [EquationItem] = []
        var physicalNote: String? = nil
    }
    private static func eq(_ e: String, _ c: String = "", _ n: String = "") -> EquationItem {
        EquationItem(equation: e, condition: c, note: n, kind: "化学方程式")
    }
    private static func ion(_ e: String, _ n: String = "") -> EquationItem {
        // 第二参若是条件词则作条件（渲染在等号上方），否则作现象说明
        if EquationParser.knownConditions.contains(n) {
            return EquationItem(equation: e, condition: n, kind: "离子方程式")
        }
        return EquationItem(equation: e, note: n, kind: "离子方程式")
    }
    private static func electrode(_ e: String, _ n: String = "") -> EquationItem {
        EquationItem(equation: e, note: n, kind: "电极反应")
    }

    private static let rules: [Rule] = [
        Rule(keywords: ["粗盐提纯"], chemical: [
            eq("BaCl₂ + Na₂SO₄ = BaSO₄↓ + 2NaCl", "", "生成白色沉淀，除去 SO₄²⁻"),
            eq("Na₂CO₃ + CaCl₂ = CaCO₃↓ + 2NaCl", "", "生成白色沉淀，除去 Ca²⁺ 与过量 Ba²⁺"),
            eq("NaOH + HCl = NaCl + H₂O", "", "盐酸除去过量 NaOH 与 Na₂CO₃")],
            ionic: [ion("Ba²⁺ + SO₄²⁻ = BaSO₄↓"), ion("Ca²⁺ + CO₃²⁻ = CaCO₃↓"),
                    ion("H⁺ + OH⁻ = H₂O")]),
        Rule(keywords: ["钠与水"], chemical: [
            eq("2Na + 2H₂O = 2NaOH + H₂↑", "", "钠浮在水面熔成小球，四处游动，发出嘶嘶声，酚酞变红")],
            ionic: [ion("2Na + 2H₂O = 2Na⁺ + 2OH⁻ + H₂↑")]),
        Rule(keywords: ["钠在空气"], chemical: [
            eq("4Na + O₂ = 2Na₂O", "", "常温切面迅速变暗"),
            eq("2Na + O₂ = Na₂O₂", "加热", "黄色火焰，生成淡黄色固体")]),
        Rule(keywords: ["焰色"], chemical: [], physicalNote: "焰色试验是物理变化（电子跃迁发光），无化学方程式；钠黄色、钾紫色（透过蓝色钴玻璃观察）。"),
        Rule(keywords: ["氯气的实验室制取"], chemical: [
            eq("MnO₂ + 4HCl(浓) = MnCl₂ + Cl₂↑ + 2H₂O", "加热", "产生黄绿色气体"),
            eq("Cl₂ + 2NaOH = NaCl + NaClO + H₂O", "", "尾气吸收")],
            ionic: [ion("MnO₂ + 4H⁺ + 2Cl⁻ = Mn²⁺ + Cl₂↑ + 2H₂O", "加热")]),
        Rule(keywords: ["氯水"], chemical: [
            eq("Cl₂ + H₂O = HCl + HClO", "", "氯水呈浅黄绿色，次氯酸漂白"),
            eq("2HClO = 2HCl + O₂↑", "光照", "久置氯水酸性增强、漂白性消失")],
            ionic: [ion("Cl₂ + H₂O = H⁺ + Cl⁻ + HClO")]),
        Rule(keywords: ["次氯酸"], chemical: [
            eq("2HClO = 2HCl + O₂↑", "光照", "产生气泡，溶液 pH 减小")]),
        Rule(keywords: ["铁与水蒸气"], chemical: [
            eq("3Fe + 4H₂O(g) = Fe₃O₄ + 4H₂", "高温", "生成黑色固体，点燃气体有爆鸣声")]),
        Rule(keywords: ["氢氧化亚铁"], chemical: [
            eq("FeSO₄ + 2NaOH = Fe(OH)₂↓ + Na₂SO₄", "", "白色沉淀迅速变灰绿，最终红褐色"),
            eq("4Fe(OH)₂ + O₂ + 2H₂O = 4Fe(OH)₃", "", "白色→灰绿→红褐色")],
            ionic: [ion("Fe²⁺ + 2OH⁻ = Fe(OH)₂↓")]),
        Rule(keywords: ["三价铁", "亚铁离子"], chemical: [
            eq("FeCl₃ + 3KSCN = Fe(SCN)₃ + 3KCl", "", "溶液变血红色，检验 Fe³⁺"),
            eq("2FeCl₂ + Cl₂ = 2FeCl₃", "", "浅绿色变为棕黄色")],
            ionic: [ion("Fe³⁺ + 3SCN⁻ = Fe(SCN)₃"), ion("2Fe²⁺ + Cl₂ = 2Fe³⁺ + 2Cl⁻")]),
        Rule(keywords: ["铝与氢氧化钠"], chemical: [
            eq("2Al + 2NaOH + 2H₂O = 2NaAlO₂ + 3H₂↑", "", "产生气泡，铝片溶解")],
            ionic: [ion("2Al + 2OH⁻ + 2H₂O = 2AlO₂⁻ + 3H₂↑")]),
        Rule(keywords: ["氧化铝与氢氧化铝", "两性"], chemical: [
            eq("Al(OH)₃ + 3HCl = AlCl₃ + 3H₂O", "", "沉淀溶解"),
            eq("Al(OH)₃ + NaOH = NaAlO₂ + 2H₂O", "", "沉淀溶解，体现两性")],
            ionic: [ion("Al(OH)₃ + 3H⁺ = Al³⁺ + 3H₂O"), ion("Al(OH)₃ + OH⁻ = AlO₂⁻ + 2H₂O")]),
        Rule(keywords: ["铝热"], chemical: [
            eq("2Al + Fe₂O₃ = Al₂O₃ + 2Fe", "高温", "剧烈反应，火花四溅，生成熔融铁")]),
        Rule(keywords: ["碳酸钠与碳酸氢钠"], chemical: [
            eq("2NaHCO₃ = Na₂CO₃ + H₂O + CO₂↑", "加热", "澄清石灰水变浑浊；Na₂CO₃ 受热不分解"),
            eq("NaHCO₃ + HCl = NaCl + H₂O + CO₂↑", "", "与酸反应更剧烈")],
            ionic: [ion("HCO₃⁻ + H⁺ = H₂O + CO₂↑")]),
        Rule(keywords: ["萃取", "分液", "蒸馏", "过滤", "重结晶", "纸层析", "海水淡化", "石油分馏"],
             chemical: [], physicalNote: "本实验为物理分离过程（利用溶解度、沸点或颗粒大小差异），无化学方程式；现象见下方实验现象。"),
        Rule(keywords: ["结晶水含量"], chemical: [
            eq("CuSO₄·5H₂O = CuSO₄ + 5H₂O", "加热", "蓝色晶体变为白色粉末，恒重后由失水量算结晶水个数")]),
        Rule(keywords: ["中和热", "中和滴定", "滴定曲线"], chemical: [
            eq("HCl + NaOH = NaCl + H₂O", "", "酚酞由无色变浅粉红且半分钟不褪色为终点")],
            ionic: [ion("H⁺ + OH⁻ = H₂O")]),
        Rule(keywords: ["反应速率"], chemical: [
            eq("Zn + H₂SO₄ = ZnSO₄ + H₂↑", "", "锌粒表面产生气泡，速率随温度、浓度增大而加快")],
            ionic: [ion("Zn + 2H⁺ = Zn²⁺ + H₂↑")]),
        Rule(keywords: ["重铬酸钾"], chemical: [
            eq("Cr₂O₇²⁻ + H₂O ⇌ 2CrO₄²⁻ + 2H⁺", "", "加酸变橙色（Cr₂O₇²⁻），加碱变黄色（CrO₄²⁻）")],
            ionic: [ion("Cr₂O₇²⁻ + H₂O ⇌ 2CrO₄²⁻ + 2H⁺")]),
        Rule(keywords: ["二氧化氮平衡"], chemical: [
            eq("2NO₂ ⇌ N₂O₄", "", "升温颜色加深（正反应吸热方向为逆向），降温颜色变浅")]),
        Rule(keywords: ["硫氰化钾平衡"], chemical: [
            eq("FeCl₃ + 3KSCN ⇌ Fe(SCN)₃ + 3KCl", "", "加 FeCl₃ 或 KSCN 颜色加深")],
            ionic: [ion("Fe³⁺ + 3SCN⁻ ⇌ Fe(SCN)₃")]),
        Rule(keywords: ["原电池"], chemical: [
            eq("Zn + CuSO₄ = ZnSO₄ + Cu", "", "锌片溶解，铜片上有红色铜析出，电流表偏转")],
            ionic: [electrode("Zn - 2e⁻ = Zn²⁺", "负极（氧化）"),
                    electrode("Cu²⁺ + 2e⁻ = Cu", "正极（还原）"),
                    ion("Zn + Cu²⁺ = Zn²⁺ + Cu", "总反应离子方程式")]),
        Rule(keywords: ["电解氯化铜"], chemical: [
            eq("CuCl₂ = Cu + Cl₂↑", "通电", "阴极析出红色铜，阳极产生黄绿色气体")],
            ionic: [electrode("Cu²⁺ + 2e⁻ = Cu", "阴极"),
                    electrode("2Cl⁻ - 2e⁻ = Cl₂↑", "阳极")]),
        Rule(keywords: ["电解饱和食盐水", "氯碱"], chemical: [
            eq("2NaCl + 2H₂O = 2NaOH + H₂↑ + Cl₂↑", "通电", "阴极区酚酞变红，阳极产生黄绿色气体")],
            ionic: [electrode("2H⁺ + 2e⁻ = H₂↑", "阴极"),
                    electrode("2Cl⁻ - 2e⁻ = Cl₂↑", "阳极")]),
        Rule(keywords: ["电镀", "粗铜精炼", "电解精炼"], chemical: [
            eq("Cu + Cu²⁺ = Cu²⁺ + Cu", "通电", "阳极粗铜溶解、阴极精铜析出，电解质溶液浓度基本不变，阳极泥沉积")],
            ionic: [electrode("Cu - 2e⁻ = Cu²⁺", "阳极（粗铜）"),
                    electrode("Cu²⁺ + 2e⁻ = Cu", "阴极（精铜）")]),
        Rule(keywords: ["金属腐蚀", "牺牲阳极"], chemical: [
            eq("Fe - 2e⁻ = Fe²⁺", "", "钢铁吸氧腐蚀负极反应"),
            eq("O₂ + 2H₂O + 4e⁻ = 4OH⁻", "", "正极反应；牺牲阳极法中锌先被腐蚀")],
            ionic: [ion("2Fe + O₂ + 2H₂O = 2Fe(OH)₂"), ion("4Fe(OH)₂ + O₂ + 2H₂O = 4Fe(OH)₃")]),
        Rule(keywords: ["弱电解质", "电离平衡", "同离子", "缓冲"], chemical: [
            eq("CH₃COOH ⇌ CH₃COO⁻ + H⁺", "", "加醋酸钠抑制电离，pH 增大；稀释电离度增大")],
            ionic: [ion("CH₃COOH ⇌ CH₃COO⁻ + H⁺")]),
        Rule(keywords: ["盐类水解", "水解因素"], chemical: [
            eq("CH₃COONa + H₂O ⇌ CH₃COOH + NaOH", "", "溶液呈碱性，酚酞变红；升温水解程度增大")],
            ionic: [ion("CH₃COO⁻ + H₂O ⇌ CH₃COOH + OH⁻")]),
        Rule(keywords: ["沉淀溶解", "氢氧化镁沉淀转化", "溶度积"], chemical: [
            eq("Mg(OH)₂ + 2NH₄Cl = MgCl₂ + 2NH₃·H₂O", "", "白色沉淀溶解"),
            eq("AgCl + KI = AgI + KCl", "", "白色沉淀转化为黄色沉淀，Ksp 小者更难溶")],
            ionic: [ion("Mg(OH)₂ + 2NH₄⁺ = Mg²⁺ + 2NH₃·H₂O"),
                    ion("AgCl(s) + I⁻ = AgI(s) + Cl⁻")]),
        Rule(keywords: ["乙醇催化氧化"], chemical: [
            eq("2CH₃CH₂OH + O₂ = 2CH₃CHO + 2H₂O", "Cu催化加热", "铜丝变黑后插入乙醇恢复红色，产生刺激性气味")]),
        Rule(keywords: ["乙酸乙酯"], chemical: [
            eq("CH₃COOH + CH₃CH₂OH ⇌ CH₃COOCH₂CH₃ + H₂O", "浓硫酸加热", "饱和碳酸钠溶液上层有无色油状液体，香味")]),
        Rule(keywords: ["银镜"], chemical: [
            eq("CH₃CHO + 2Ag(NH₃)₂OH = CH₃COONH₄ + 2Ag↓ + 3NH₃ + H₂O", "水溶液加热", "试管内壁形成光亮银镜")]),
        Rule(keywords: ["氢氧化铜", "醛基检验"], chemical: [
            eq("CH₃CHO + 2Cu(OH)₂ + NaOH = CH₃COONa + Cu₂O↓ + 3H₂O", "加热", "蓝色悬浊液变为砖红色沉淀")]),
        Rule(keywords: ["淀粉水解"], chemical: [
            eq("(C₆H₁₀O₅)n + nH₂O = nC₆H₁₂O₆", "稀硫酸加热", "水解液加碘不变蓝，加新制 Cu(OH)₂ 加热得砖红色沉淀")]),
        Rule(keywords: ["皂化"], chemical: [
            eq("油脂 + 3NaOH = 高级脂肪酸钠 + 甘油", "加热", "混合液不再分层，盐析后上层为肥皂")]),
        Rule(keywords: ["苯的溴代"], chemical: [
            eq("C₆H₆ + Br₂ = C₆H₅Br + HBr", "催化剂", "溴水褪色，瓶口有白雾，生成油状溴苯")]),
        Rule(keywords: ["苯的硝化"], chemical: [
            eq("C₆H₆ + HNO₃ = C₆H₅NO₂ + H₂O", "浓硫酸加热", "生成淡黄色油状硝基苯，苦杏仁味")]),
        Rule(keywords: ["乙烯的实验室制取"], chemical: [
            eq("CH₃CH₂OH = CH₂=CH₂↑ + H₂O", "浓硫酸加热", "气体使酸性高锰酸钾溶液和溴水褪色")]),
        Rule(keywords: ["乙炔的实验室制取"], chemical: [
            eq("CaC₂ + 2H₂O = Ca(OH)₂ + C₂H₂↑", "", "剧烈反应产生气体，使溴水褪色")]),
        Rule(keywords: ["溴乙烷"], chemical: [
            eq("CH₃CH₂Br + NaOH = CH₃CH₂OH + NaBr", "水溶液加热", "水解；硝酸酸化后加 AgNO₃ 得淡黄色沉淀"),
            eq("CH₃CH₂Br + NaOH = CH₂=CH₂↑ + NaBr + H₂O", "醇溶液加热", "消去生成乙烯")],
            ionic: [ion("Br⁻ + Ag⁺ = AgBr↓", "淡黄色沉淀检验 Br⁻")]),
        Rule(keywords: ["苯酚"], chemical: [
            eq("C₆H₅OH + NaOH = C₆H₅ONa + H₂O", "", "浑浊液变澄清，体现弱酸性"),
            eq("C₆H₅OH + 3Br₂ = C₆H₂Br₃OH↓ + 3HBr", "", "生成白色沉淀，检验苯酚")]),
        Rule(keywords: ["羧酸酸性"], chemical: [
            eq("2CH₃COOH + Na₂CO₃ = 2CH₃COONa + H₂O + CO₂↑", "", "产生气泡，酸性：乙酸 > 碳酸 > 苯酚")],
            ionic: [ion("2CH₃COOH + CO₃²⁻ = 2CH₃COO⁻ + H₂O + CO₂↑")]),
        Rule(keywords: ["酯的水解"], chemical: [
            eq("CH₃COOCH₂CH₃ + H₂O ⇌ CH₃COOH + CH₃CH₂OH", "稀硫酸加热", "酸性条件下可逆水解"),
            eq("CH₃COOCH₂CH₃ + NaOH = CH₃COONa + CH₃CH₂OH", "加热", "碱性条件下水解完全")]),
        Rule(keywords: ["氧气的实验室制取"], chemical: [
            eq("2KMnO₄ = K₂MnO₄ + MnO₂ + O₂↑", "加热", "带火星木条复燃"),
            eq("2H₂O₂ = 2H₂O + O₂↑", "催化剂", "MnO₂ 催化产生气泡")]),
        Rule(keywords: ["二氧化碳的实验室制取"], chemical: [
            eq("CaCO₃ + 2HCl = CaCl₂ + H₂O + CO₂↑", "", "大理石表面产生气泡，澄清石灰水变浑浊")],
            ionic: [ion("CaCO₃ + 2H⁺ = Ca²⁺ + H₂O + CO₂↑")]),
        Rule(keywords: ["氢气的实验室制取"], chemical: [
            eq("Zn + H₂SO₄ = ZnSO₄ + H₂↑", "", "锌粒表面产生气泡，点燃前须验纯")],
            ionic: [ion("Zn + 2H⁺ = Zn²⁺ + H₂↑")]),
        Rule(keywords: ["氨气的实验室制取"], chemical: [
            eq("2NH₄Cl + Ca(OH)₂ = CaCl₂ + 2NH₃↑ + 2H₂O", "加热", "湿润红色石蕊试纸变蓝，向下排空气法收集")],
            ionic: [ion("NH₄⁺ + OH⁻ = NH₃↑ + H₂O", "加热")]),
        Rule(keywords: ["二氧化硫的实验室制取"], chemical: [
            eq("Na₂SO₃ + H₂SO₄(浓) = Na₂SO₄ + H₂O + SO₂↑", "", "品红溶液褪色，加热后恢复红色")]),
        Rule(keywords: ["一氧化氮与二氧化氮"], chemical: [
            eq("3Cu + 8HNO₃(稀) = 3Cu(NO₃)₂ + 2NO↑ + 4H₂O", "", "无色气体遇空气变红棕色"),
            eq("Cu + 4HNO₃(浓) = Cu(NO₃)₂ + 2NO₂↑ + 2H₂O", "", "产生红棕色气体，溶液变蓝绿色")],
            ionic: [ion("3Cu + 8H⁺ + 2NO₃⁻ = 3Cu²⁺ + 2NO↑ + 4H₂O"),
                    ion("Cu + 4H⁺ + 2NO₃⁻ = Cu²⁺ + 2NO₂↑ + 2H₂O")]),
        Rule(keywords: ["氯化氢的实验室制取"], chemical: [
            eq("NaCl + H₂SO₄(浓) = NaHSO₄ + HCl↑", "加热", "瓶口有白雾，湿润蓝色石蕊试纸变红")]),
        Rule(keywords: ["硫化氢"], chemical: [
            eq("FeS + H₂SO₄ = FeSO₄ + H₂S↑", "", "臭鸡蛋气味气体，尾气用 NaOH 吸收")],
            ionic: [ion("FeS + 2H⁺ = Fe²⁺ + H₂S↑")]),
        Rule(keywords: ["胶体"], chemical: [
            eq("FeCl₃ + 3H₂O = Fe(OH)₃(胶体) + 3HCl", "加热", "红褐色液体，激光照射出现光亮通路（丁达尔效应）")],
            ionic: [ion("Fe³⁺ + 3H₂O = Fe(OH)₃(胶体) + 3H⁺", "加热")]),
        Rule(keywords: ["电解水"], chemical: [
            eq("2H₂O = 2H₂↑ + O₂↑", "通电", "负极与正极气体体积比约为 2∶1")],
            ionic: [electrode("2H⁺ + 2e⁻ = H₂↑", "阴极"),
                    electrode("4OH⁻ - 4e⁻ = O₂↑ + 2H₂O", "阳极")]),
        Rule(keywords: ["硫酸根"], chemical: [
            eq("BaCl₂ + Na₂SO₄ = BaSO₄↓ + 2NaCl", "", "先加稀盐酸无现象，再加 BaCl₂ 生成白色沉淀")],
            ionic: [ion("Ba²⁺ + SO₄²⁻ = BaSO₄↓")]),
        Rule(keywords: ["氯离子"], chemical: [
            eq("AgNO₃ + NaCl = AgCl↓ + NaNO₃", "", "硝酸酸化后生成白色沉淀")],
            ionic: [ion("Ag⁺ + Cl⁻ = AgCl↓")]),
        Rule(keywords: ["铵根"], chemical: [
            eq("NH₄Cl + NaOH = NaCl + NH₃↑ + H₂O", "加热", "湿润红色石蕊试纸变蓝")],
            ionic: [ion("NH₄⁺ + OH⁻ = NH₃↑ + H₂O", "加热")]),
        Rule(keywords: ["碳酸根与碳酸氢根"], chemical: [
            eq("Na₂CO₃ + CaCl₂ = CaCO₃↓ + 2NaCl", "", "碳酸钠产生白色沉淀，碳酸氢钠不产生"),
            eq("2NaHCO₃ = Na₂CO₃ + H₂O + CO₂↑", "加热", "碳酸氢钠受热分解")],
            ionic: [ion("Ca²⁺ + CO₃²⁻ = CaCO₃↓")]),
        Rule(keywords: ["高锰酸钾滴定"], chemical: [
            eq("2KMnO₄ + 5H₂C₂O₄ + 3H₂SO₄ = K₂SO₄ + 2MnSO₄ + 10CO₂↑ + 8H₂O", "", "紫红色恰好褪去且半分钟不恢复为终点")],
            ionic: [ion("2MnO₄⁻ + 5H₂C₂O₄ + 6H⁺ = 2Mn²⁺ + 10CO₂↑ + 8H₂O")]),
        Rule(keywords: ["碘量法"], chemical: [
            eq("I₂ + 2Na₂S₂O₃ = 2NaI + Na₂S₄O₆", "", "蓝色恰好褪去为终点")],
            ionic: [ion("I₂ + 2S₂O₃²⁻ = 2I⁻ + S₄O₆²⁻")]),
        Rule(keywords: ["莫尔法"], chemical: [
            eq("AgNO₃ + NaCl = AgCl↓ + NaNO₃", "", "先生成白色 AgCl，终点生成砖红色 Ag₂CrO₄")],
            ionic: [ion("Ag⁺ + Cl⁻ = AgCl↓"), ion("2Ag⁺ + CrO₄²⁻ = Ag₂CrO₄↓")]),
        Rule(keywords: ["合成氨"], chemical: [
            eq("N₂ + 3H₂ ⇌ 2NH₃", "高温高压催化剂", "放热、气体体积减小的可逆反应")]),
        Rule(keywords: ["接触法", "硫酸工业"], chemical: [
            eq("4FeS₂ + 11O₂ = 2Fe₂O₃ + 8SO₂", "高温", "沸腾炉"),
            eq("2SO₂ + O₂ ⇌ 2SO₃", "催化剂加热", "接触室"),
            eq("SO₃ + H₂O = H₂SO₄", "", "吸收塔用 98.3% 浓硫酸吸收")]),
        Rule(keywords: ["侯氏制碱", "海水提镁"], chemical: [
            eq("NaCl + NH₃ + CO₂ + H₂O = NaHCO₃↓ + NH₄Cl", "", "析出碳酸氢钠晶体"),
            eq("2NaHCO₃ = Na₂CO₃ + H₂O + CO₂↑", "加热", "煅烧得纯碱")],
            ionic: [ion("Na⁺ + NH₃ + CO₂ + H₂O = NaHCO₃↓ + NH₄⁺")]),
        Rule(keywords: ["海带提碘"], chemical: [
            eq("2KI + Cl₂ = 2KCl + I₂", "", "淀粉溶液变蓝，萃取后有机层呈紫红色")],
            ionic: [ion("2I⁻ + Cl₂ = I₂ + 2Cl⁻")]),
        Rule(keywords: ["燃料电池"], chemical: [
            eq("2H₂ + O₂ = 2H₂O", "", "氢氧燃料电池总反应")],
            ionic: [electrode("2H₂ - 4e⁻ = 4H⁺", "负极（酸性介质）"),
                    electrode("O₂ + 4H⁺ + 4e⁻ = 2H₂O", "正极（酸性介质）")]),
        Rule(keywords: ["铅酸蓄电池"], chemical: [
            eq("Pb + PbO₂ + 2H₂SO₄ ⇌ 2PbSO₄ + 2H₂O", "", "放电时两极均生成 PbSO₄，电解液密度减小")],
            ionic: [electrode("Pb - 2e⁻ + SO₄²⁻ = PbSO₄", "负极（放电）"),
                    electrode("PbO₂ + 2e⁻ + 4H⁺ + SO₄²⁻ = PbSO₄ + 2H₂O", "正极（放电）")]),
        Rule(keywords: ["蛋白质盐析", "颜色反应"], chemical: [],
             physicalNote: "盐析为物理变化（可逆，加水重新溶解）；变性与颜色反应（双缩脲紫色、浓硝酸黄色）为化学变化，无单一化学方程式。"),
        Rule(keywords: ["配制一定物质的量浓度"], chemical: [],
             physicalNote: "本实验为定量配制（称量、溶解、转移、洗涤、定容、摇匀），无化学方程式；核心关系为 c = n/V，误差分析看定容时俯视/仰视与未洗涤烧杯的影响。"),
        Rule(keywords: ["离子共存"], chemical: [
            eq("BaCl₂ + Na₂SO₄ = BaSO₄↓ + 2NaCl", "", "生成白色沉淀的离子不能大量共存"),
            eq("Na₂CO₃ + 2HCl = 2NaCl + H₂O + CO₂↑", "", "生成气体的离子不能大量共存")],
            ionic: [ion("Ba²⁺ + SO₄²⁻ = BaSO₄↓"), ion("CO₃²⁻ + 2H⁺ = H₂O + CO₂↑"),
                    ion("H⁺ + OH⁻ = H₂O", "生成弱电解质的离子不能大量共存")]),
        Rule(keywords: ["二氧化碳与二氧化硫鉴别"], chemical: [
            eq("SO₂ + Ca(OH)₂ = CaSO₃↓ + H₂O", "", "两者均使澄清石灰水变浑浊，不能据此鉴别"),
            eq("SO₂ + Br₂ + 2H₂O = H₂SO₄ + 2HBr", "", "SO₂ 使溴水（或酸性 KMnO₄、品红）褪色，CO₂ 不能")],
            ionic: [ion("SO₂ + Br₂ + 2H₂O = 4H⁺ + SO₄²⁻ + 2Br⁻")]),
        Rule(keywords: ["甲烷与乙烯鉴别"], chemical: [
            eq("CH₂=CH₂ + Br₂ = CH₂BrCH₂Br", "", "乙烯使溴水褪色，甲烷不能；甲烷光照下与氯气取代")]),
        Rule(keywords: ["葡萄糖蔗糖淀粉"], chemical: [
            eq("CH₂OH(CHOH)₄CHO + 2Cu(OH)₂ + NaOH = CH₂OH(CHOH)₄COONa + Cu₂O↓ + 3H₂O", "加热", "葡萄糖产生砖红色沉淀，蔗糖、淀粉不反应"),
            eq("(C₆H₁₀O₅)n + nH₂O = nC₆H₁₂O₆", "稀硫酸加热", "淀粉水解后加碘不变蓝；淀粉遇碘变蓝")]),
        Rule(keywords: ["燃烧热", "盖斯定律", "焓变与键能"], chemical: [
            eq("CH₄ + 2O₂ = CO₂ + 2H₂O(l)", "", "燃烧热指 1 mol 可燃物完全燃烧生成稳定氧化物放出的热量"),
            eq("C + O₂ = CO₂", "", "盖斯定律：反应热只与始末状态有关，与途径无关")]),
        Rule(keywords: ["催化剂对平衡"], chemical: [
            eq("2SO₂ + O₂ ⇌ 2SO₃", "催化剂加热", "催化剂同等程度加快正逆速率，平衡不移动、转化率不变")]),
        Rule(keywords: ["晶体的制备"], chemical: [
            eq("CuSO₄ + 5H₂O = CuSO₄·5H₂O", "", "蒸发浓缩、冷却结晶、过滤、洗涤、干燥得蓝色晶体")]),
        Rule(keywords: ["燃烧法确定分子式"], chemical: [
            eq("CxHyOz + (x + y/4 − z/2)O₂ = xCO₂ + y/2 H₂O", "点燃", "由 CO₂ 与 H₂O 的量求 C、H 个数，氧由差量求得")]),
        Rule(keywords: ["核磁共振", "质谱法", "同分异构体书写", "官能团转化", "晶体结构模型", "分子空间结构", "氢键与沸点"],
             chemical: [],
             physicalNote: "本实验以谱图识读、模型搭建与结构分析为主，无固定化学方程式；要点见下方实验原理与高考考点。"),
        Rule(keywords: ["配合物颜色"], chemical: [
            eq("CuSO₄ + 4NH₃ = [Cu(NH₃)₄]SO₄", "", "浅蓝色溶液变为深蓝色，生成四氨合铜离子"),
            eq("FeCl₃ + 3KSCN = Fe(SCN)₃ + 3KCl", "", "溶液变血红色")],
            ionic: [ion("Cu²⁺ + 4NH₃ = [Cu(NH₃)₄]²⁺"), ion("Fe³⁺ + 3SCN⁻ = Fe(SCN)₃")]),
        Rule(keywords: ["指示剂", "pH的测定"], chemical: [],
             physicalNote: "指示剂变色源于其电离平衡移动，pH 测定为定量测量，无固定化学方程式；酸碱性判断结合溶液中 H⁺ 浓度。"),
    ]

    @MainActor
    static func resolve(_ item: Experiment, store: DataStore) -> ExperimentEquations {
        var result = ExperimentEquations()
        if !item.equations.isEmpty {
            result.chemical = EquationResolver.dedup(item.equations)
        }
        if !item.ionicEquations.isEmpty {
            result.ionic = EquationResolver.dedup(item.ionicEquations)
        }
        if !result.chemical.isEmpty || !result.ionic.isEmpty { return result }

        for rule in rules where rule.keywords.contains(where: { item.name.contains($0) }) {
            result.chemical = rule.chemical
            result.ionic = rule.ionic
            result.physicalNote = rule.physicalNote
            return result
        }
        // 兜底：按实验名/原理中的物种与 reactions 描述匹配
        let matched = store.data.reactions.filter { r in
            (!r.description.isEmpty && item.principle.contains(r.description))
                || item.name.split(separator: "与").contains { part in
                    part.count >= 2 && r.description.contains(String(part))
                }
        }
        result.chemical = Array(EquationResolver.dedup(matched.map {
            EquationItem(equation: $0.equation, condition: $0.condition,
                         note: $0.description, kind: "化学方程式")
        }).prefix(4))
        if result.chemical.isEmpty {
            result.physicalNote = "本实验以观察、测量与模型分析为主，核心原理见下方实验原理；涉及的反应方程式可在方程式库中按物质名称检索。"
        }
        return result
    }
}
