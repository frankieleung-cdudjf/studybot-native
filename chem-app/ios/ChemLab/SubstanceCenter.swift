import SwiftUI

// MARK: - 物质中心：化学式 / 中文名 / 俗名搜索直达，以该物质为中心的全部反应
//
// 搜索排序：化学式/中文名/俗名精确命中 > 前缀 > 包含 > 英文名 > 类别 > 性质文本。
// 俗名表为内置精选（数据文件若带 aliases 字段会合并）；
// 反应分组：制备该物质 / 作反应物 / 作产物，按方程式左右物种判定，
// 另以 relatedReactions 与描述提及兜底，保证冷门物质也有反应全景。

enum SubstanceAliases {
    /// 中文名 → 俗名/别名（高中常见俗名，搜俗名直达物质中心）
    static let table: [String: [String]] = [
        "碳酸钠": ["纯碱", "苏打", "口碱"],
        "碳酸氢钠": ["小苏打", "重曹"],
        "氢氧化钠": ["烧碱", "火碱", "苛性钠"],
        "氢氧化钾": ["苛性钾"],
        "氢氧化钙": ["熟石灰", "消石灰"],
        "氧化钙": ["生石灰"],
        "碳酸钙": ["石灰石", "大理石", "方解石"],
        "硫酸铜": ["胆矾原料"],
        "五水硫酸铜": ["胆矾", "蓝矾"],
        "硫酸亚铁": ["绿矾原料"],
        "明矾": ["白矾"],
        "氯化钠": ["食盐"],
        "乙醇": ["酒精"],
        "乙酸": ["醋酸", "冰醋酸"],
        "甲醇": ["木精", "木醇"],
        "甲醛": ["蚁醛", "福尔马林"],
        "甲烷": ["沼气", "天然气主要成分"],
        "氨水(一水合氨)": ["氨水", "一水合氨"],
        "过氧化氢": ["双氧水"],
        "盐酸": ["氢氯酸"],
        "氢氟酸": ["氟化氢水溶液"],
        "二氧化硅": ["石英", "水晶", "沙子主要成分"],
        "硅酸钠": ["水玻璃", "泡花碱"],
        "氧化铁": ["铁红"],
        "四氧化三铁": ["磁性氧化铁", "磁铁矿主要成分"],
        "碱式碳酸铜": ["铜绿", "孔雀石"],
        "电石(碳化钙)": ["电石", "碳化钙"],
        "氯仿(三氯甲烷)": ["氯仿", "三氯甲烷"],
        "甘油(丙三醇)": ["甘油", "丙三醇"],
        "草酸(乙二酸)": ["草酸", "乙二酸"],
        "软脂酸(棕榈酸)": ["软脂酸", "棕榈酸"],
        "维生素C(抗坏血酸)": ["维生素C", "抗坏血酸"],
        "阿司匹林(乙酰水杨酸)": ["阿司匹林", "乙酰水杨酸"],
        "三氧化二铝(刚玉)": ["刚玉", "氧化铝"],
        "过磷酸钙(普钙)": ["过磷酸钙", "普钙"],
        "磷(白磷)": ["白磷", "黄磷"],
        "磷(红磷)": ["红磷", "赤磷"],
        "碳(金刚石)": ["金刚石", "钻石"],
        "碳(石墨)": ["石墨"],
        "汞": ["水银"],
        "硫": ["硫磺"],
        "硝酸钾": ["火硝", "硝石"],
        "氯酸钾": ["白药"],
        "高锰酸钾": ["灰锰氧"],
        "次氯酸钙": ["漂白粉有效成分"],
        "硫代硫酸钠": ["海波", "大苏打"],
        "亚硝酸钠": ["工业盐"],
        "氯化铵": ["硇砂"],
        "碳酸氢铵": ["碳铵"],
        "硫酸铵": ["硫铵", "肥田粉"],
        "硝酸铵": ["硝铵"],
        "尿素": ["碳酰二胺"],
        "葡萄糖": ["血糖"],
        "蔗糖": ["白糖", "砂糖"],
        "苯酚": ["石炭酸"],
        "丙酮": ["二甲基酮"],
        "四氯化碳": ["四氯甲烷"],
        "乙醚": ["二乙醚"],
        "硝基苯": ["苦杏仁油"],
        "三硝基甲苯(TNT)": ["TNT", "梯恩梯"],
        "冰晶石": ["六氟铝酸钠"],
        "硼砂": ["四硼酸钠"],
        "氧化镁": ["苦土"],
        "氢氧化镁": ["镁乳"],
        "硫酸钡": ["重晶石", "钡餐"],
        "氯化钡": ["氯化钡"],
        "氟化钙": ["萤石"],
        "硫化氢": ["臭鸡蛋气体"],
        "一氧化碳": ["煤气主要成分"],
        "二氧化碳": ["碳酸气", "干冰"],
        "臭氧": ["三原子氧"],
        "水": ["氧化氢"],
        "铁氰化钾": ["赤血盐"],
        "亚铁氰化钾": ["黄血盐"],
        "硫氰化钾": ["硫氰酸钾"],
        "重铬酸钾": ["红矾钾"],
        "醋酸铅": ["乙酸铅"],
        "油酸钠(肥皂主要成分)": ["肥皂主要成分"],
        "氨基酸(甘氨酸)": ["甘氨酸"],
    ]

    /// 化学式写法变体（结构简式 ↔ 分子式），用于反应物种匹配
    static let formulaVariants: [String: [String]] = [
        "乙醇": ["C2H6O", "C2H5OH", "CH3CH2OH"],
        "甲醇": ["CH4O", "CH3OH"],
        "乙酸": ["C2H4O2", "CH3COOH"],
        "乙醛": ["C2H4O", "CH3CHO"],
        "甲醛": ["CH2O", "HCHO"],
        "甲酸": ["CH2O2", "HCOOH"],
        "苯酚": ["C6H6O", "C6H5OH"],
        "乙酸乙酯": ["C4H8O2", "CH3COOCH2CH3"],
        "甘油(丙三醇)": ["C3H8O3", "C3H5(OH)3"],
        "氨水(一水合氨)": ["NH3·H2O", "NH3H2O", "NH4OH"],
        "盐酸": ["HCl"],
        "氯化氢": ["HCl"],
        "乙二醇": ["C2H6O2", "HOCH2CH2OH"],
        "丙酮": ["C3H6O", "CH3COCH3"],
        "草酸(乙二酸)": ["C2H2O4", "HOOCCOOH"],
    ]

    static func aliases(for compound: Compound) -> [String] {
        var out: [String] = []
        for a in (table[compound.name] ?? []) + compound.aliases
        where !out.contains(a) && a != compound.name {
            out.append(a)
        }
        return out
    }

    /// 归一化后的化学式集合（含变体），供物种匹配
    static func formulaKeys(for compound: Compound) -> Set<String> {
        var keys: Set<String> = [EquationResolver.normalized(compound.formula)]
        for v in formulaVariants[compound.name] ?? [] {
            keys.insert(EquationResolver.normalized(v))
        }
        return keys
    }
}

struct SubstanceHit: Identifiable {
    var compound: Compound
    var score: Int
    var matchedBy: String
    var id: String { compound.id }
}

enum SubstanceSearch {
    static func key(_ s: String) -> String {
        EquationResolver.normalized(s)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "·", with: "")
    }
    private static func strippedKey(_ s: String) -> String {
        key(s).filter { !"()[]".contains($0) }
    }

    /// 排名搜索：化学式 / 中文名 / 俗名 / 英文名 / 关键词
    static func search(_ query: String, in compounds: [Compound],
                       limit: Int = 60) -> [SubstanceHit] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return [] }
        let qKey = key(q)
        let qStripped = strippedKey(q)
        var hits: [SubstanceHit] = []
        for compound in compounds {
            var best = 0
            var matchedBy = ""
            func consider(_ score: Int, _ label: String) {
                if score > best { best = score; matchedBy = label }
            }
            let formulaKey = key(compound.formula)
            if qKey == formulaKey || qStripped == strippedKey(compound.formula) {
                consider(100, "化学式")
            } else if formulaKey.hasPrefix(qKey), qKey.count >= 2 {
                consider(80, "化学式")
            } else if formulaKey.contains(qKey), qKey.count >= 3 {
                consider(62, "化学式")
            }
            if compound.name == q {
                consider(100, "中文名")
            } else if compound.name.hasPrefix(q) {
                consider(86, "中文名")
            } else if compound.name.contains(q) {
                consider(70, "中文名")
            }
            for alias in SubstanceAliases.aliases(for: compound) {
                if alias == q {
                    consider(100, "俗名")
                } else if alias.hasPrefix(q) {
                    consider(84, "俗名")
                } else if alias.contains(q) {
                    consider(68, "俗名")
                }
            }
            if !compound.english.isEmpty,
               compound.english.lowercased().contains(q.lowercased()) {
                consider(55, "英文名")
            }
            for alias in compound.searchAliases where alias == q {
                consider(95, "别名")
            }
            if !compound.subgroup.isEmpty, compound.subgroup.contains(q) {
                consider(45, "单质分组")
            }
            if compound.category.contains(q) { consider(30, "类别") }
            if compound.properties.contains(q) || compound.uses.contains(q)
                || compound.appearance.contains(q) {
                consider(15, "性质关键词")
            }
            if best > 0 {
                hits.append(SubstanceHit(compound: compound, score: best,
                                         matchedBy: matchedBy))
            }
        }
        hits.sort {
            $0.score != $1.score ? $0.score > $1.score
                : $0.compound.name < $1.compound.name
        }
        return Array(hits.prefix(limit))
    }

    /// 唯一精确命中时可直达物质中心（同分多命中则去结果列表分辨）
    static func exactHit(_ query: String, in compounds: [Compound]) -> Compound? {
        let hits = search(query, in: compounds, limit: 5)
        guard let first = hits.first, first.score >= 100 else { return nil }
        if hits.count > 1, hits[1].score >= 100 { return nil }
        return first.compound
    }
}

// MARK: - 配平系数与物质的量比

struct SpeciesAmount: Identifiable {
    var coefficient: String     // 配平系数文本（无系数为 1）
    var formula: String         // 物种化学式（不含状态）
    var state: String           // (s)/(l)/(g)/(aq) 等状态标注
    var isReactant: Bool
    var id: String { (isReactant ? "L" : "R") + coefficient + formula }
}

enum Stoichiometry {
    static func amounts(in reaction: Reaction) -> [SpeciesAmount] {
        let p = EquationParser.parse(equation: reaction.equation,
                                     condition: reaction.condition)
        return parseSide(p.left, isReactant: true)
            + parseSide(p.right, isReactant: false)
    }

    static func parseSide(_ side: String, isReactant: Bool) -> [SpeciesAmount] {
        let parts: [String]
        if side.contains(" + ") {
            parts = side.components(separatedBy: " + ")
        } else {
            parts = side.split(separator: "+").map(String.init)
        }
        return parts.compactMap { raw -> SpeciesAmount? in
            var t = raw.trimmingCharacters(in: .whitespaces)
            guard !t.isEmpty else { return nil }
            var state = ""
            for suffix in ["(s)", "(l)", "(g)", "(aq)", "（s）", "（l）", "（g）", "（aq）"]
            where t.hasSuffix(suffix) {
                state = suffix
                t = String(t.dropLast(suffix.count))
                    .trimmingCharacters(in: .whitespaces)
            }
            // 系数：整数 / 分数 / n、x 等字母系数
            var coefficient = ""
            var rest = t
            while let first = rest.first, first.isNumber || first == "/" {
                coefficient.append(first)
                rest.removeFirst()
            }
            if coefficient.isEmpty, let first = rest.first,
               "nx".contains(first), rest.count > 1,
               rest[rest.index(after: rest.startIndex)].isUppercase {
                coefficient = String(first)
                rest.removeFirst()
            }
            let formula = rest.trimmingCharacters(in: .whitespaces)
            guard !formula.isEmpty else { return nil }
            return SpeciesAmount(coefficient: coefficient.isEmpty ? "1" : coefficient,
                                 formula: formula, state: state,
                                 isReactant: isReactant)
        }
    }

    /// 物质的量比文本，如 2 : 1 : 2（与系数比相同）
    static func ratioText(_ amounts: [SpeciesAmount]) -> String {
        amounts.map(\.coefficient).joined(separator: " : ")
    }
}

// MARK: - 吸热 / 放热与 ΔH（数据字段优先 → 精选热化学数据 → 定性判断）

struct HeatInfo {
    var title: String        // 放热反应 / 吸热反应 / 热效应未标注
    var deltaH: String       // ΔH 文本（无数值时为空，绝不编造）
    var note: String
    var isNumeric: Bool { !deltaH.isEmpty }
}

enum ReactionHeat {
    /// 精选常见反应的 ΔH（课本热化学方程式数值，状态已注明）
    private static let curated: [(keys: [String], deltaH: String, note: String)] = [
        (["2h2+o2=2h2o"], "ΔH = −571.6 kJ·mol⁻¹（生成液态水时）",
         "氢气燃烧放热；若生成气态水，ΔH = −483.6 kJ·mol⁻¹。"),
        (["h2+cl2=2hcl"], "ΔH = −184.6 kJ·mol⁻¹", "氢气在氯气中燃烧放热，苍白色火焰。"),
        (["c+o2=co2"], "ΔH = −393.5 kJ·mol⁻¹", "碳的燃烧热数值即由此反应给出。"),
        (["ch4+2o2=co2+2h2o"], "ΔH = −890.3 kJ·mol⁻¹（生成液态水时）",
         "甲烷燃烧放热，是天然气作燃料的热效应依据。"),
        (["n2+3h2=2nh3"], "ΔH = −92.4 kJ·mol⁻¹",
         "合成氨正反应放热：升温平衡逆向移动，但升温可加快反应速率，工业上折中选择温度。"),
        (["2so2+o2=2so3"], "ΔH = −197.8 kJ·mol⁻¹", "接触法制硫酸中 SO₂ 催化氧化放热。"),
        (["c+co2=2co"], "ΔH = +172.5 kJ·mol⁻¹", "碳与二氧化碳反应吸热，高温下进行。"),
        (["caco3=cao+co2"], "ΔH = +178.2 kJ·mol⁻¹",
         "碳酸钙高温分解吸热，是煅烧石灰石需持续加热的原因。"),
        (["s+o2=so2"], "ΔH = −297.0 kJ·mol⁻¹", "硫在氧气中燃烧放热，蓝紫色火焰。"),
        (["2na+cl2=2nacl"], "ΔH = −822.2 kJ·mol⁻¹", "钠在氯气中燃烧放热，产生大量白烟。"),
        (["2co+o2=2co2"], "ΔH = −566.0 kJ·mol⁻¹", "一氧化碳燃烧放热。"),
        (["fe2o3+3co=2fe+3co2"], "ΔH = −24.8 kJ·mol⁻¹",
         "高炉炼铁主反应微放热，炉内热量主要来自焦炭燃烧。"),
        (["hcl+naoh=nacl+h2o", "h++oh-=h2o"],
         "ΔH = −57.3 kJ·mol⁻¹（强酸强碱稀溶液中和，生成 1 mol 水）",
         "中和反应放热；弱酸/弱碱参与时因电离吸热，ΔH 绝对值小于 57.3。"),
        (["2h2o2=2h2o+o2"], "ΔH ≈ −196 kJ·mol⁻¹（生成液态水时）",
         "过氧化氢分解放热，MnO₂ 作催化剂只改变速率不改变 ΔH。"),
        (["cao+h2o=ca(oh)2"], "ΔH = −65.2 kJ·mol⁻¹",
         "生石灰与水反应放热，可作干燥剂与自热食品热源。"),
    ]

    private static func canonical(_ equation: String) -> String {
        EquationResolver.normalized(equation)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "⇌", with: "=")
            .replacingOccurrences(of: "→", with: "=")
            .replacingOccurrences(of: "(s)", with: "")
            .replacingOccurrences(of: "(l)", with: "")
            .replacingOccurrences(of: "(g)", with: "")
            .replacingOccurrences(of: "(aq)", with: "")
            .replacingOccurrences(of: "↑", with: "")
            .replacingOccurrences(of: "↓", with: "")
    }

    static func info(for reaction: Reaction) -> HeatInfo {
        // 1) 数据文件字段优先
        if !reaction.deltaH.isEmpty || !reaction.heatType.isEmpty {
            let title = reaction.heatType.isEmpty
                ? (reaction.deltaH.contains("−") || reaction.deltaH.contains("-")
                    ? "放热反应" : "吸热反应")
                : (reaction.heatType.contains("吸") ? "吸热反应" : "放热反应")
            return HeatInfo(title: title,
                            deltaH: reaction.deltaH.isEmpty
                                ? "" : "ΔH = \(reaction.deltaH)",
                            note: "ΔH 数值来自数据文件；负号表示放热，正号表示吸热。")
        }
        // 2) 精选热化学数据
        let key = canonical(reaction.equation)
        for entry in curated where entry.keys.contains(key) {
            let exothermic = entry.deltaH.contains("−")
            return HeatInfo(title: exothermic ? "放热反应" : "吸热反应",
                            deltaH: entry.deltaH, note: entry.note)
        }
        // 3) 定性判断（不编造数值）
        let type = reaction.type
        let eq = reaction.equation
        func qualitative(_ title: String, _ note: String) -> HeatInfo {
            HeatInfo(title: title, deltaH: "",
                     note: note + "（定性判断，数据未给出 ΔH 数值）")
        }
        if type.contains("燃烧") {
            return qualitative("放热反应", "燃烧反应均为放热反应，ΔH < 0。")
        }
        if type.contains("中和") {
            return qualitative("放热反应", "酸碱中和为放热反应，ΔH < 0。")
        }
        if type.contains("电解") {
            return qualitative("吸热反应", "电解需通电供能，电能转化为化学能。")
        }
        if type.contains("水解") || type.contains("电离") {
            return qualitative("吸热反应", "水解与弱电解质电离一般吸热，升温促进水解/电离。")
        }
        if type.contains("酯化") {
            return qualitative("吸热反应", "酯化反应一般吸热且可逆，需浓硫酸催化并加热。")
        }
        if type.contains("分解") {
            if eq.contains("H₂O₂") || eq.contains("H2O2") {
                return qualitative("放热反应", "过氧化氢分解放热，是分解反应中的例外。")
            }
            return qualitative("吸热反应",
                               "多数分解反应吸热（如碳酸钙分解），但过氧化氢等分解放热，以 ΔH 数据为准。")
        }
        if type.contains("化合") {
            if eq.contains("CO₂") && eq.hasPrefix("C") {
                return qualitative("吸热反应", "碳与二氧化碳化合吸热，是化合反应中的例外。")
            }
            return qualitative("放热反应", "多数化合反应放热，ΔH < 0。")
        }
        if type.contains("置换") || type.contains("氧化") {
            return qualitative("放热反应", "金属与酸、金属置换等氧化还原反应一般放热。")
        }
        return HeatInfo(title: "热效应未标注", deltaH: "",
                        note: "数据未给出 ΔH；判断吸放热可看反应条件与类型：燃烧、中和多放热，分解、水解多吸热。")
    }
}

// MARK: - 物质中心入口（搜索化学式 / 中文名 / 俗名直达）

struct SubstanceSearchView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query: String
    init(initialQuery: String = "") { _query = State(initialValue: initialQuery) }

    private let hotAliases = ["纯碱", "小苏打", "烧碱", "生石灰", "熟石灰",
                              "胆矾", "酒精", "醋酸", "双氧水", "食盐",
                              "H2SO4", "Na2CO3", "FeCl3", "NH3"]
    private var hits: [SubstanceHit] {
        SubstanceSearch.search(query, in: store.data.compounds)
    }
    private var commonCompounds: [Compound] {
        Array(store.data.compounds.prefix(16))
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("物质中心").font(.title3.bold()).foregroundStyle(.white)
                    Text("搜化学式、中文名或俗名直达：以该物质为中心，制备 / 作反应物 / 作产物的全部反应分组呈现，下方附例题。")
                        .font(.footnote).foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient,
                            in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                CapsuleSearchField(placeholder: "搜化学式 / 中文名 / 俗名，如 H2SO4、硫酸、纯碱",
                                   text: $query)

                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    hotSection
                    SectionTitle(title: "常用物质", subtitle: "点开进入物质中心")
                    ForEach(commonCompounds) { item in
                        NavigationLink(value: item) {
                            CompoundRow(item: item)
                        }.buttonStyle(PressableStyle())
                    }
                    NavigationLink { CompoundsView() } label: {
                        Text("按类别浏览全部 \(store.data.compounds.count) 种化合物")
                            .font(.subheadline.weight(.bold)).foregroundStyle(Theme.teal)
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }.buttonStyle(PressableStyle(scale: 0.97))
                } else if hits.isEmpty {
                    EmptyStateView(icon: "magnifyingglass",
                                   title: "没有找到「\(query)」",
                                   message: "试试化学式普通写法（如 Na2CO3）、中文名或俗名（如 纯碱、小苏打、烧碱）。")
                } else {
                    Text("找到 \(hits.count) 种物质，点开直达物质中心")
                        .font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(Array(hits.enumerated()), id: \.element.id) { index, hit in
                        NavigationLink(value: hit.compound) {
                            VStack(alignment: .leading, spacing: 6) {
                                CompoundRow(item: hit.compound)
                                HStack(spacing: 6) {
                                    TagChip(text: "按\(hit.matchedBy)命中")
                                    ForEach(SubstanceAliases.aliases(for: hit.compound)
                                                .prefix(3), id: \.self) { alias in
                                        TagChip(text: alias, tint: Color.orange)
                                    }
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressableStyle())
                        .staggered(index)
                    }
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85),
                       value: hits.map(\.id))
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("物质中心")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var hotSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "俗名 / 化学式直达")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 8)],
                      alignment: .leading, spacing: 8) {
                ForEach(hotAliases, id: \.self) { word in
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            query = word
                        }
                    } label: {
                        Text(word).font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.teal)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Theme.card, in: Capsule())
                            .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: 1))
                    }.buttonStyle(PressableStyle(scale: 0.94))
                }
            }
        }
    }
}

// MARK: - 物质中心页（性质 + 全部反应分组 + 例题）

struct SubstanceCenterView: View {
    @EnvironmentObject private var store: DataStore
    var item: Compound
    @State private var expandedGroups: Set<String> = []

    private var aliases: [String] { SubstanceAliases.aliases(for: item) }
    private var propertySplit: (physical: String, chemical: String) {
        PropertySplitter.split(item)
    }
    private var ionic: [EquationItem] {
        var out = EquationResolver.compoundIonic(item, store: store)
        var seen = Set(out.map { EquationResolver.normalized($0.equation) })
        for detail in item.reactionDetails where !detail.ionic.isEmpty {
            let key = EquationResolver.normalized(detail.ionic)
            if !seen.contains(key) {
                seen.insert(key)
                out.append(EquationItem(equation: detail.ionic,
                                        note: detail.note, kind: "离子方程式"))
            }
        }
        return out
    }
    private var moleculeModel: MoleculeModel? {
        let keys = SubstanceAliases.formulaKeys(for: item)
        return MoleculeCatalog.all.first {
            keys.contains(EquationResolver.normalized($0.formula))
                || $0.name == item.name
        }
    }
    private var relatedExperiments: [Experiment] {
        Array(store.data.experiments.filter { exp in
            exp.name.contains(item.name) || exp.principle.contains(item.name)
                || aliases.contains(where: { alias in alias.count >= 2 && exp.name.contains(alias) })
        }.prefix(4))
    }
    private var testPoints: [String] {
        item.examPoints.filter {
            $0.contains("检验") || $0.contains("鉴别") || $0.contains("验")
                || $0.contains("试纸") || $0.contains("沉淀") || $0.contains("变色")
        }
    }
    private var elementsInFormula: String {
        var seen: [String] = []
        let chars = Array(FormulaParser.normalize(item.formula))
        var i = 0
        while i < chars.count {
            if chars[i].isUppercase {
                var sym = String(chars[i])
                if i + 1 < chars.count, chars[i + 1].isLowercase {
                    sym.append(chars[i + 1]); i += 1
                }
                if !seen.contains(sym) { seen.append(sym) }
            }
            i += 1
        }
        return seen.joined(separator: "、")
    }
    private var sameCategory: [Compound] {
        Array(store.data.compounds.filter {
            $0.category == item.category && $0.id != item.id
        }.prefix(8))
    }

    // MARK: 全部反应分组（制备 / 作反应物 / 作产物）

    private struct ReactionGroups {
        var preparation: [Reaction] = []
        var asReactant: [Reaction] = []
        var asProduct: [Reaction] = []
        var total: Int { preparation.count + asReactant.count + asProduct.count }
    }

    private var groups: ReactionGroups {
        let keys = SubstanceAliases.formulaKeys(for: item)
        var result = ReactionGroups()
        var seen = Set<String>()

        func classify(_ reaction: Reaction) {
            let dedupKey = EquationResolver.normalized(reaction.equation)
            guard !dedupKey.isEmpty, !seen.contains(dedupKey) else { return }
            let p = EquationParser.parse(equation: reaction.equation,
                                         condition: reaction.condition)
            let left = EquationResolver.species(in: p.left)
            let right = EquationResolver.species(in: p.right)
            let inLeft = !left.isDisjoint(with: keys)
            let inRight = !right.isDisjoint(with: keys)
            let isPreparation = reaction.type.contains("制备")
                || reaction.category.contains("制备")
                || reaction.description.contains("制备")
                || reaction.description.contains("制取")
                || reaction.description.contains("工业制")
            seen.insert(dedupKey)
            if inRight, isPreparation {
                result.preparation.append(reaction)
            } else if inLeft, inRight {
                result.asReactant.append(reaction)
            } else if inLeft {
                result.asReactant.append(reaction)
            } else if inRight {
                result.asProduct.append(reaction)
            } else if reaction.description.contains(item.name) {
                // 物种写法不同（如结构简式）时以描述提及兜底归组
                if isPreparation { result.preparation.append(reaction) }
                else { result.asReactant.append(reaction) }
            } else {
                seen.remove(dedupKey)
            }
        }

        for reaction in store.data.reactions { classify(reaction) }
        // 化合物自带的常见/相关方程式补入（不在反应库中的合成 Reaction 行）
        let detailItems = item.reactionDetails.map { detail in
            EquationItem(equation: detail.equation, condition: detail.condition,
                         note: [detail.note, detail.heat].filter { !$0.isEmpty }
                             .joined(separator: " · "),
                         kind: "化学方程式")
        }
        let extra = item.commonReactions + (detailItems.isEmpty
            ? item.relatedReactions.map { EquationItem(equation: $0) }
            : detailItems)
        for (index, eq) in extra.enumerated() {
            classify(Reaction(id: "syn-\(item.id)-\(index)",
                              category: item.category,
                              type: eq.kind, equation: eq.equation,
                              condition: eq.condition,
                              description: eq.note, examPoints: []))
        }
        return result
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                hero.staggered(0)
                quickFacts.staggered(1)
                if let model = moleculeModel { moleculeBanner(model).staggered(2) }
                DetailSection(title: "物理性质", icon: "eye",
                              text: propertySplit.physical).staggered(3)
                DetailSection(title: "化学性质", icon: "atom",
                              text: propertySplit.chemical).staggered(4)
                reactionPanorama.staggered(5)
                EquationListSection(title: "离子方程式", icon: "plusminus.circle",
                                    items: ionic).staggered(6)
                if !item.preparation.isEmpty {
                    DetailSection(title: "制备方法", icon: "flask",
                                  text: item.preparation).staggered(7)
                }
                DetailSection(title: "用途", icon: "wrench.and.screwdriver",
                              text: item.uses).staggered(8)
                testSection.staggered(9)
                DetailSection(title: "安全与防护", icon: "exclamationmark.triangle",
                              text: item.safety.isEmpty ? item.hazards : item.safety)
                    .staggered(10)
                if !item.storage.isEmpty {
                    DetailSection(title: "保存方法", icon: "archivebox",
                                  text: item.storage).staggered(11)
                }
                allotropeSection.staggered(12)
                BulletSection(title: "高考考点", icon: "target",
                              items: item.examPoints).staggered(13)
                relatedExperimentsSection.staggered(14)
                QuestionSectionView(
                    subtitle: "按物质「\(item.name)」\(aliases.first.map { "（\($0)）" } ?? "")匹配 · 选择题点选判对错，解答题分步展开",
                    questions: QuestionStore.shared.forSubstance(item, aliases: aliases),
                    generalFallback: QuestionStore.shared.general())
                    .staggered(15)
                sameCategorySection.staggered(16)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { ProgressStore.shared.markViewedCompound(item.id) }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                StarButton(isFavorite: store.isFavCompound(item.id)) {
                    store.toggleCompound(item.id)
                }
            }
        }
    }

    // MARK: 头部与速览

    private var hero: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Text(subscriptedFormula(item.formula))
                    .font(.system(.largeTitle, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(2).minimumScaleFactor(0.6)
                Spacer()
                Image(systemName: "flask.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(.white.opacity(0.35))
            }
            Text(item.name)
                .font(.title2.bold()).foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            if !item.english.isEmpty {
                Text(item.english).font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
            }
            HStack(spacing: 8) {
                if !item.category.isEmpty {
                    Text(item.category).font(.caption.weight(.bold))
                        .foregroundStyle(Theme.deepTeal)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(.white.opacity(0.92), in: Capsule())
                }
                ForEach(aliases.prefix(3), id: \.self) { alias in
                    Text("俗名 \(alias)").font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(.white.opacity(0.22), in: Capsule())
                }
                if item.molarMass > 0 {
                    Text("摩尔质量 \(formatMass(item.molarMass)) g/mol")
                        .font(.caption.weight(.bold)).foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(.white.opacity(0.22), in: Capsule())
                }
            }
            Text("物质中心 · 以\(item.name)为中心的全部反应见下方分组")
                .font(.footnote).foregroundStyle(.white.opacity(0.88))
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.heroGradient,
                    in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: Theme.teal.opacity(0.35), radius: 16, x: 0, y: 8)
    }

    private var quickFacts: some View {
        VStack(spacing: 0) {
            InfoRow(label: "化学式", value: subscriptedFormula(item.formula))
            if !aliases.isEmpty {
                Divider(); InfoRow(label: "俗名 / 别名",
                                   value: aliases.joined(separator: "、"))
            }
            if !item.category.isEmpty {
                Divider(); InfoRow(label: "类别", value: item.category)
            }
            if item.molarMass > 0 {
                Divider()
                InfoRow(label: "摩尔质量", value: "\(formatMass(item.molarMass)) g/mol")
            }
            if !elementsInFormula.isEmpty {
                Divider(); InfoRow(label: "组成元素", value: elementsInFormula)
            }
            if !item.english.isEmpty {
                Divider(); InfoRow(label: "英文名", value: item.english)
            }
            if !item.subgroup.isEmpty {
                Divider(); InfoRow(label: "单质分组", value: item.subgroup)
            }
            if let phys = item.physicalInfo, !phys.isEmpty {
                if !phys.state.isEmpty {
                    Divider(); InfoRow(label: "状态", value: phys.state)
                }
                if !phys.color.isEmpty {
                    Divider(); InfoRow(label: "颜色", value: phys.color)
                }
                if !phys.meltingPoint.isEmpty, phys.meltingPoint != "—" {
                    Divider()
                    InfoRow(label: "熔点",
                            value: phys.meltingPoint.last?.isNumber == true
                                ? phys.meltingPoint + " ℃" : phys.meltingPoint)
                }
                if !phys.boilingPoint.isEmpty, phys.boilingPoint != "—" {
                    Divider()
                    InfoRow(label: "沸点",
                            value: phys.boilingPoint.last?.isNumber == true
                                ? phys.boilingPoint + " ℃" : phys.boilingPoint)
                }
                if !phys.density.isEmpty {
                    Divider()
                    InfoRow(label: "密度",
                            value: phys.density.contains("g")
                                ? phys.density : phys.density + " g·cm⁻³")
                }
                if !phys.solubility.isEmpty {
                    Divider(); InfoRow(label: "溶解性", value: phys.solubility)
                }
            }
        }
        .chemCard()
    }

    private func moleculeBanner(_ model: MoleculeModel) -> some View {
        NavigationLink { MoleculeDetailView(model: model) } label: {
            HStack(spacing: 14) {
                Image(systemName: "atom").font(.title2).foregroundStyle(.white)
                    .frame(width: 54, height: 54)
                    .background(.white.opacity(0.22),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text("查看 3D 分子 / 晶体模型").font(.headline).foregroundStyle(.white)
                    Text("\(model.geometry) · 键角 \(model.angle) · 拖动旋转、点原子看电负性")
                        .font(.footnote).foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.white.opacity(0.9))
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.tileGradient(5),
                        in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .contentShape(Rectangle())
        }.buttonStyle(PressableStyle(scale: 0.97))
    }

    // MARK: 反应全景分组

    private var reactionPanorama: some View {
        let g = groups
        return VStack(alignment: .leading, spacing: 14) {
            SectionTitle(title: "反应全景（共 \(g.total) 条）",
                         subtitle: "以\(item.name)为中心分组 · 点任意一条进反应详情（系数比、吸放热、现象、3D 与例题）")
            if g.total == 0 {
                Text("反应库暂未收录以\(item.name)为中心的方程式，可在反应方程式页按化学式检索，或结合上方化学性质与高考考点复习。")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            reactionGroup(title: "制备该物质", icon: "flask",
                          reactions: g.preparation, key: "prep")
            reactionGroup(title: "作反应物", icon: "arrow.right.circle",
                          reactions: g.asReactant, key: "reactant")
            reactionGroup(title: "作产物", icon: "arrow.left.circle",
                          reactions: g.asProduct, key: "product")
        }
        .chemCard()
    }

    @ViewBuilder
    private func reactionGroup(title: String, icon: String,
                               reactions: [Reaction], key: String) -> some View {
        if !reactions.isEmpty {
            let expanded = expandedGroups.contains(key)
            let shown = expanded ? reactions : Array(reactions.prefix(6))
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Label(title, systemImage: icon)
                        .font(.headline).foregroundStyle(Theme.teal)
                    TagChip(text: "\(reactions.count) 条")
                    Spacer()
                }
                ForEach(shown) { reaction in
                    NavigationLink(value: reaction) {
                        VStack(alignment: .leading, spacing: 6) {
                            EquationText(item: EquationItem(
                                equation: reaction.equation,
                                condition: reaction.condition), fontSize: 17)
                            HStack(spacing: 6) {
                                if !reaction.type.isEmpty {
                                    TagChip(text: reaction.type,
                                            tint: Color(red: 0.55, green: 0.30, blue: 0.95))
                                }
                                if !reaction.category.isEmpty {
                                    TagChip(text: reaction.category)
                                }
                                Spacer(minLength: 0)
                                Text("详情").font(.caption.weight(.bold))
                                    .foregroundStyle(Theme.teal)
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.secondary)
                            }
                            if !reaction.description.isEmpty {
                                Text(reaction.phenomenon.isEmpty
                                     ? reaction.description : reaction.phenomenon)
                                    .font(.footnote).foregroundStyle(.secondary)
                                    .lineLimit(2)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            IonicInlineView(
                                result: IonicEquationResolver.resolve(reaction))
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.teal.opacity(0.07),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .contentShape(Rectangle())
                    }.buttonStyle(PressableStyle(scale: 0.98))
                }
                if reactions.count > 6 {
                    Button(expanded ? "收起" : "展开全部 \(reactions.count) 条") {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                            if expanded { expandedGroups.remove(key) }
                            else { expandedGroups.insert(key) }
                        }
                    }
                    .font(.footnote.weight(.bold)).foregroundStyle(Theme.teal)
                    .frame(minHeight: 44)
                }
            }
        }
    }

    // MARK: 其余小节

    @ViewBuilder
    private var testSection: some View {
        if !item.testMethod.isEmpty {
            DetailSection(title: "检验与鉴别", icon: "checkmark.seal",
                          text: item.testMethod)
        } else if !testPoints.isEmpty {
            BulletSection(title: "检验与鉴别要点", icon: "checkmark.seal",
                          items: testPoints)
        } else {
            DetailSection(title: "检验与鉴别", icon: "checkmark.seal",
                          text: "结合上方反应全景中的特征现象（气体、沉淀、颜色变化）进行检验，操作与现象对应关系见高考考点。")
        }
    }

    @ViewBuilder
    private var relatedExperimentsSection: some View {
        if !relatedExperiments.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label("相关实验（可进 3D 装置）", systemImage: "testtube.2")
                    .font(.headline).foregroundStyle(Theme.teal)
                ForEach(relatedExperiments) { exp in
                    NavigationLink(value: exp) {
                        HStack(spacing: 10) {
                            Text(exp.name).font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                            TagChip(text: exp.category)
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold)).foregroundStyle(.secondary)
                        }
                        .frame(minHeight: 48)
                        .contentShape(Rectangle())
                    }.buttonStyle(PressableStyle(scale: 0.98))
                }
            }
            .chemCard()
        }
    }

    @ViewBuilder
    private var allotropeSection: some View {
        let others = item.allotropeIds.compactMap { id in
            store.data.compounds.first { $0.id == id }
        }
        if !others.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label("同素异形体", systemImage: "arrow.triangle.2.circlepath")
                    .font(.headline).foregroundStyle(Theme.teal)
                Text("同种元素组成、结构与性质不同的单质，点按互看详情与反应圈。")
                    .font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)],
                          alignment: .leading, spacing: 8) {
                    ForEach(others) { other in
                        NavigationLink(value: other) {
                            VStack(spacing: 2) {
                                Text(subscriptedFormula(other.formula))
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Theme.teal).lineLimit(1)
                                Text(other.name).font(.caption)
                                    .foregroundStyle(.primary).lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Theme.background.opacity(0.6),
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .contentShape(Rectangle())
                        }.buttonStyle(PressableStyle(scale: 0.95))
                    }
                }
            }
            .chemCard()
        }
    }

    @ViewBuilder
    private var sameCategorySection: some View {
        if !sameCategory.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label("同类物质（\(item.category)）", systemImage: "square.grid.2x2")
                    .font(.headline).foregroundStyle(Theme.teal)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)],
                          alignment: .leading, spacing: 8) {
                    ForEach(sameCategory) { other in
                        NavigationLink(value: other) {
                            VStack(spacing: 2) {
                                Text(subscriptedFormula(other.formula))
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Theme.teal).lineLimit(1)
                                Text(other.name).font(.caption)
                                    .foregroundStyle(.primary).lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Theme.background.opacity(0.6),
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .contentShape(Rectangle())
                        }.buttonStyle(PressableStyle(scale: 0.95))
                    }
                }
            }
            .chemCard()
        }
    }
}

// MARK: - 反应详情（配平系数 / 物质的量比 / 吸放热 ΔH / 现象 / 条件 / 3D / 例题）

struct ReactionDetailView: View {
    @EnvironmentObject private var store: DataStore
    var item: Reaction

    private var amounts: [SpeciesAmount] { Stoichiometry.amounts(in: item) }
    private var heat: HeatInfo { ReactionHeat.info(for: item) }
    private var parsed: EquationParser.Parsed {
        EquationParser.parse(equation: item.equation, condition: item.condition)
    }
    private var conditionText: String {
        let raw = item.condition.trimmingCharacters(in: .whitespaces)
        if raw.isEmpty || raw == "常温" || raw == "室温" {
            return "常温常压下进行，课本方程式等号上方不标注条件。"
        }
        let display = EquationParser.displayCondition(raw)
            .replacingOccurrences(of: "\n", with: "、")
        return "条件「\(raw)」按课本规范写在等号上方\(display == raw ? "" : "（显示为 \(display)，加热统一用 △）")，不写在方程式末尾。"
    }
    private func compound(for formula: String) -> Compound? {
        let key = EquationResolver.normalized(formula)
        return store.data.compounds.first {
            SubstanceAliases.formulaKeys(for: $0).contains(key)
        }
    }
    private var moleculeModels: [MoleculeModel] {
        let species = EquationResolver.species(in: item.equation)
        return MoleculeCatalog.all.filter {
            species.contains(EquationResolver.normalized($0.formula))
        }
    }
    private var relatedExperiments: [Experiment] {
        let names = amounts.compactMap { compound(for: $0.formula)?.name }
            .filter { $0.count >= 2 }
        guard !names.isEmpty else { return [] }
        return Array(store.data.experiments.filter { exp in
            names.contains { exp.name.contains($0) || exp.principle.contains($0) }
        }.prefix(4))
    }
    private var relatedReactions: [Reaction] {
        let species = EquationResolver.species(in: item.equation)
        return Array(store.data.reactions.filter { other in
            other.id != item.id
                && !EquationResolver.species(in: other.equation)
                    .isDisjoint(with: species)
        }.prefix(5))
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                hero.staggered(0)
                stoichiometrySection.staggered(1)
                heatSection.staggered(2)
                DetailSection(title: "反应现象", icon: "eye",
                              text: item.phenomenon.isEmpty
                                ? item.description : item.phenomenon).staggered(3)
                DetailSection(title: "反应条件（等号上方）", icon: "thermometer.sun",
                              text: conditionText).staggered(4)
                IonicEquationSection(result: IonicEquationResolver.resolve(item))
                    .staggered(5)
                BulletSection(title: "高考考点", icon: "target",
                              items: item.examPoints).staggered(6)
                models3DSection.staggered(7)
                processAnalysisSection.staggered(8)
                relatedReactionsSection.staggered(9)
                QuestionSectionView(
                    subtitle: "按本反应及参与物质匹配 · 选择题点选判对错，解答题分步展开",
                    questions: QuestionStore.shared.forReaction(item),
                    generalFallback: QuestionStore.shared.general())
                    .staggered(10)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("反应详情")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { ProgressStore.shared.markViewedReaction(item.id) }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                StarButton(isFavorite: store.isFavReaction(item.id)) {
                    store.toggleReaction(item.id)
                }
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                if !item.category.isEmpty { TagChip(text: item.category) }
                if !item.type.isEmpty {
                    TagChip(text: item.type,
                            tint: Color(red: 0.55, green: 0.30, blue: 0.95))
                }
                TagChip(text: heat.title,
                        tint: heat.title.contains("放热") ? Color.orange : Color.blue)
                Spacer(minLength: 0)
            }
            EquationText(item: EquationItem(equation: item.equation,
                                            condition: item.condition),
                         fontSize: 22)
            if parsed.reversible {
                Text("可逆反应：正、逆反应同时进行，平衡时各组分浓度保持不变。")
                    .font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !item.description.isEmpty, item.description != item.phenomenon {
                Text(item.description).font(.subheadline)
                    .foregroundStyle(.secondary).lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .chemCard()
    }

    // MARK: 配平系数与物质的量比

    private var stoichiometrySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("配平系数与物质的量比", systemImage: "scalemass")
                .font(.headline).foregroundStyle(Theme.teal)
            HStack(spacing: 8) {
                Text("物质的量比").font(.subheadline.weight(.bold))
                Text(Stoichiometry.ratioText(amounts))
                    .font(.title3.bold()).foregroundStyle(Theme.teal)
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.teal.opacity(0.08),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            ForEach(amounts) { amount in
                amountRow(amount)
            }
            Text("系数之比 = 参加反应的物质的量之比 = 分子（或离子）数目之比；同温同压下气体的体积比也等于系数比。计算时先由已知量求物质的量，再按系数比换算。")
                .font(.footnote).foregroundStyle(.secondary).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .chemCard()
    }

    @ViewBuilder
    private func amountRow(_ amount: SpeciesAmount) -> some View {
        let matched = compound(for: amount.formula)
        HStack(spacing: 12) {
            Text(amount.coefficient)
                .font(.title3.bold()).foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(amount.isReactant ? Theme.teal : Color.orange,
                            in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(subscriptedFormula(amount.formula) + amount.state)
                    .font(.headline).foregroundStyle(.primary)
                Text(matched.map { "\($0.name) · 点开进物质中心" }
                     ?? (amount.isReactant ? "反应物" : "产物"))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            TagChip(text: amount.isReactant ? "反应物" : "产物",
                    tint: amount.isReactant ? Theme.teal : Color.orange)
            if matched != nil {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold)).foregroundStyle(.secondary)
            }
        }
        .frame(minHeight: 52)
        .contentShape(Rectangle())
        .modifier(CompoundLinkModifier(compound: matched))
    }

    // MARK: 吸热 / 放热

    private var heatSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: heat.title.contains("放热")
                      ? "flame.fill" : "snowflake")
                    .font(.title3)
                    .foregroundStyle(heat.title.contains("放热")
                                     ? Color.orange : Color.blue)
                Text(heat.title).font(.headline)
                Spacer(minLength: 0)
                if heat.isNumeric {
                    TagChip(text: "ΔH 数值", tint: Color.orange)
                } else {
                    TagChip(text: "定性判断", tint: Color.secondary)
                }
            }
            if heat.isNumeric {
                Text(heat.deltaH)
                    .font(.title3.bold())
                    .foregroundStyle(heat.title.contains("放热")
                                     ? Color.orange : Color.blue)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(heat.note).font(.subheadline).foregroundStyle(.secondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
            Text("记法：ΔH < 0 放热（体系能量降低），ΔH > 0 吸热；热化学方程式须注明物质状态与 ΔH 单位 kJ·mol⁻¹，系数加倍 ΔH 也加倍。")
                .font(.footnote).foregroundStyle(.secondary).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .chemCard()
    }

    // MARK: 全过程详情解析（与反应 3D 场景下方解析区同源）

    private var processAnalysisSection: some View {
        let scene = ReactionSceneFactory.make(for: item)
        let analysis = ProcessAnalysisFactory.forReaction(
            item, apparatus: scene.experiment.apparatus)
        return ProcessAnalysisSection(
            subtitle: "反应 3D 模型内仅简标，仪器作用、产物与考场视角在此逐条讲清",
            steps: analysis.steps, examAngles: analysis.angles)
    }

    // MARK: 关联 3D 模型（分子 / 实验装置）

    @ViewBuilder
    private var models3DSection: some View {
        // 每条课本反应必有 3D 场景入口（装置/粒子过程），另附分子与实验 3D
        let scene = ReactionSceneFactory.make(for: item)
        VStack(alignment: .leading, spacing: 12) {
            Label("关联 3D 模型", systemImage: "cube.transparent.fill")
                .font(.headline).foregroundStyle(Theme.teal)
            NavigationLink {
                Experiment3DView(item: scene.experiment,
                                 configOverride: scene.config)
            } label: {
                modelRow(icon: "cube.transparent.fill",
                         title: "本反应 3D 场景（装置 + 粒子过程）",
                         subtitle: "\(scene.experiment.apparatus.count) 件仪器建模 · \(scene.config.particleLabel) · 步骤动画与参数可调",
                         index: 0)
            }.buttonStyle(PressableStyle(scale: 0.98))
                ForEach(moleculeModels) { model in
                    NavigationLink { MoleculeDetailView(model: model) } label: {
                        modelRow(icon: "atom",
                                 title: "\(model.name) \(model.formula) 分子 / 晶体 3D",
                                 subtitle: "\(model.geometry) · 键角 \(model.angle) · 拖动旋转、点原子看电负性",
                                 index: 5)
                    }.buttonStyle(PressableStyle(scale: 0.98))
                }
            ForEach(relatedExperiments) { exp in
                NavigationLink { Experiment3DView(item: exp) } label: {
                    modelRow(icon: "testtube.2",
                             title: "\(exp.name) · 实验 3D 装置",
                             subtitle: "\(exp.apparatus.count) 件仪器逐件建模 · \(exp.steps.count) 步动画 · 参数可调",
                             index: 1)
                }.buttonStyle(PressableStyle(scale: 0.98))
            }
        }
        .chemCard()
    }

    private func modelRow(icon: String, title: String, subtitle: String,
                          index: Int) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title3).foregroundStyle(.white)
                .frame(width: 50, height: 50)
                .background(Theme.tileGradient(index),
                            in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle).font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            Image(systemName: "play.circle.fill")
                .font(.title3).foregroundStyle(Theme.teal)
        }
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var relatedReactionsSection: some View {
        if !relatedReactions.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label("相关反应（共享物质）", systemImage: "arrow.left.arrow.right")
                    .font(.headline).foregroundStyle(Theme.teal)
                ForEach(relatedReactions) { other in
                    NavigationLink(value: other) {
                        HStack(spacing: 10) {
                            EquationText(item: EquationItem(
                                equation: other.equation,
                                condition: other.condition), fontSize: 16)
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                        }
                        .frame(minHeight: 48)
                        .contentShape(Rectangle())
                    }.buttonStyle(PressableStyle(scale: 0.98))
                }
            }
            .chemCard()
        }
    }
}

/// 物种行有对应化合物时整行可点进物质中心，否则纯展示
private struct CompoundLinkModifier: ViewModifier {
    var compound: Compound?
    func body(content: Content) -> some View {
        if let compound {
            NavigationLink(value: compound) { content }
                .buttonStyle(PressableStyle(scale: 0.98))
        } else {
            content
        }
    }
}

// MARK: - 实验 3D 枢纽（首页宫格「实验3D」入口，聚合全部 3D 与实验方法）

struct Lab3DHubView: View {
    @EnvironmentObject private var store: DataStore

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("实验 3D").font(.title3.bold()).foregroundStyle(.white)
                    Text("虚拟模拟、课本实验全量 3D 装置、分子 / 晶体模型与实验方法，分类进入不杂乱。")
                        .font(.footnote).foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient,
                            in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                hubLink(index: 0, icon: "cube.transparent.fill",
                        title: "课本实验全量 3D 装置",
                        subtitle: "已覆盖 \(Experiment3DCatalog.coveredCount) / \(store.data.experiments.count) 条实验 · 逐件建模、步骤动画、参数可调") {
                    Experiment3DHubView()
                }
                hubLink(index: 1, icon: "slider.horizontal.3",
                        title: "虚拟实验模拟",
                        subtitle: "\(VirtualLabCatalog.all.count) 个交互模拟：滴定曲线、平衡移动、原电池、电解池、焰色、速率…") {
                    VirtualLabView()
                }
                hubLink(index: 5, icon: "atom",
                        title: "分子 / 晶体 3D 模型",
                        subtitle: "\(MoleculeCatalog.all.count) 个模型 · 旋转缩放 · 球棍 / 空间填充 · 点原子看电负性") {
                    MoleculeLabView()
                }
                hubLink(index: 2, icon: "testtube.2",
                        title: "实验方法",
                        subtitle: "\(store.data.experiments.count) 个课本实验：目的、原理、步骤、现象、误差与考点") {
                    ExperimentsView()
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("实验3D")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func hubLink<Destination: View>(
        index: Int, icon: String, title: String, subtitle: String,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        NavigationLink { destination() } label: {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.title2).foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(Theme.tileGradient(index),
                                in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(subtitle).font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
            .chemCard().contentShape(Rectangle())
        }.buttonStyle(PressableStyle(scale: 0.98))
    }
}

// MARK: - 每条课本反应关联 3D 场景（实验装置 / 分子 / 粒子过程）
//
// 353 条反应逐条生成专属 3D 场景入口：按反应类型/现象推断装置模板
// （气体制备、加热、滴定、电解、原电池、平衡、焰色、蒸馏、萃取、试管…），
// 复用实验真 3D 引擎（逐件建模 + 现象粒子 + 步骤动画 + 参数可调），
// 方程式与离子式同步展示；高考偏门反应同样有粒子过程场景，不落空。

enum ReactionSceneFactory {
    static func make(for reaction: Reaction)
        -> (experiment: Experiment, config: ExperimentSceneConfig) {
        let template = template(for: reaction)
        let phenomenon = phenomenon(for: reaction)
        let ionic = IonicEquationResolver.resolve(reaction)
        let config = ExperimentSceneConfig(
            template: template,
            phenomenon: phenomenon,
            colorStart: colorStart(for: reaction),
            colorEnd: colorEnd(for: reaction),
            particleLabel: particleLabel(for: reaction, phenomenon: phenomenon),
            paramName: paramName(for: template),
            paramUnit: paramUnit(for: template),
            paramMin: paramRange(for: template).0,
            paramMax: paramRange(for: template).1,
            paramDefault: paramRange(for: template).2)
        let experiment = Experiment(
            id: "rxn3d-\(reaction.id)",
            name: sceneTitle(for: reaction),
            category: reaction.category.isEmpty ? "反应 3D" : reaction.category,
            purpose: "观察该反应的装置、粒子过程与现象：\(reaction.equation)",
            principle: principle(for: reaction, ionic: ionic),
            apparatus: apparatus(for: template),
            steps: steps(for: reaction),
            phenomena: reaction.phenomenon.isEmpty
                ? reaction.description : reaction.phenomenon,
            conclusion: "产物与现象对应关系见反应详情；系数比即物质的量比。",
            safety: "3D 模拟观察即可；真实实验须按课本规范操作，注意气体、腐蚀性与加热安全。",
            examPoints: reaction.examPoints,
            equations: [EquationItem(equation: reaction.equation,
                                     condition: reaction.condition,
                                     note: reaction.description,
                                     kind: reaction.type.isEmpty
                                        ? "化学方程式" : reaction.type)],
            ionicEquations: ionic.ionic.map {
                [EquationItem(equation: $0, kind: "离子方程式")]
            } ?? [])
        return (experiment, config)
    }

    private static func sceneTitle(for reaction: Reaction) -> String {
        let type = reaction.type.isEmpty ? "反应" : reaction.type
        return "\(type)反应 3D · \(reaction.equation)"
    }

    private static func principle(for reaction: Reaction, ionic: IonicResult) -> String {
        var text = reaction.description
        if let ionicText = ionic.ionic {
            text += (text.isEmpty ? "" : "。") + "净离子反应：\(ionicText)"
        } else if !ionic.reason.isEmpty {
            text += (text.isEmpty ? "" : "。") + "无离子方程式：\(ionic.reason)"
        }
        return text
    }

    private static func steps(for reaction: Reaction) -> [String] {
        let condition = reaction.condition.isEmpty
            ? "常温常压" : "条件：\(reaction.condition)（等号上方）"
        let phenomenon = reaction.phenomenon.isEmpty
            ? reaction.description : reaction.phenomenon
        return [
            "准备装置与反应物，核对化学式与配平系数",
            "\(condition)，启动反应并观察粒子碰撞与转化",
            phenomenon.isEmpty ? "观察颜色、气体、沉淀等现象" : "观察现象：\(phenomenon)",
            "确认产物，写出化学方程式\(IonicEquationResolver.resolve(reaction).hasIonic ? "与离子方程式" : "")并核对守恒",
        ]
    }

    private static func template(for reaction: Reaction) -> String {
        let text = reaction.category + reaction.type + reaction.description
            + reaction.condition + reaction.equation
        if reaction.type.contains("电解") || text.contains("电解") {
            return "electrolysis"
        }
        if reaction.type.contains("电极") || text.contains("原电池")
            || text.contains("燃料电池") || reaction.category.contains("电化学") {
            return "galvanic"
        }
        if text.contains("滴定") || reaction.type.contains("中和") {
            return "titration"
        }
        if reaction.equation.contains("⇌") || text.contains("平衡")
            || reaction.type.contains("水解") || reaction.type.contains("电离") {
            return "equilibrium"
        }
        if text.contains("蒸馏") { return "distillation" }
        if text.contains("萃取") || text.contains("分液") { return "extraction" }
        if text.contains("焰色") { return "flame" }
        if reaction.type.contains("燃烧") || reaction.condition.contains("点燃") {
            return "flame"
        }
        if reaction.category.contains("气体制备") || reaction.type.contains("制备")
            || reaction.equation.contains("↑") {
            return "gasPrep"
        }
        if reaction.condition.contains("加热") || reaction.condition.contains("高温")
            || reaction.condition.contains("△") {
            return "heating"
        }
        if text.contains("速率") { return "rate" }
        if text.contains("量热") || text.contains("中和热") { return "calorimetry" }
        return "testTube"
    }

    private static func phenomenon(for reaction: Reaction) -> String {
        let text = reaction.description + reaction.phenomenon + reaction.equation
        if text.contains("银镜") || text.contains("镜面") { return "mirror" }
        if text.contains("分层") { return "layers" }
        if text.contains("晶体") || text.contains("结晶") { return "crystals" }
        if text.contains("沉淀") || reaction.equation.contains("↓") {
            return "precipitate"
        }
        if text.contains("气泡") || reaction.equation.contains("↑") {
            return "bubbles"
        }
        if text.contains("火花") || text.contains("剧烈") { return "sparks" }
        if text.contains("焰色") { return "flameColor" }
        return "colorChange"
    }

    private static func particleLabel(for reaction: Reaction,
                                      phenomenon: String) -> String {
        if IonicEquationResolver.resolve(reaction).hasIonic {
            return "离子碰撞、结合与转化（净离子反应）"
        }
        switch phenomenon {
        case "bubbles": return "气体分子聚集成气泡并逸出"
        case "precipitate": return "离子结合生成沉淀微粒"
        case "flameColor": return "金属离子焰色粒子"
        case "mirror": return "银粒子在器壁沉积成镜面"
        case "crystals": return "溶质粒子有序结晶"
        default: return "反应粒子碰撞与转化"
        }
    }

    private static func apparatus(for template: String) -> [String] {
        switch template {
        case "gasPrep":
            return ["圆底烧瓶", "分液漏斗", "导管", "集气瓶", "酒精灯", "铁架台"]
        case "heating":
            return ["试管", "酒精灯", "铁架台", "导管", "烧杯"]
        case "flame":
            return ["酒精灯", "坩埚", "铁架台", "烧杯"]
        case "titration":
            return ["酸式滴定管", "锥形瓶", "烧杯", "铁架台"]
        case "electrolysis":
            return ["电解槽", "电极", "电源", "导线", "烧杯"]
        case "galvanic":
            return ["烧杯", "锌片", "铜片", "盐桥", "电流表", "导线"]
        case "equilibrium":
            return ["烧杯", "试管", "温度计", "滴管"]
        case "distillation":
            return ["蒸馏烧瓶", "冷凝管", "锥形瓶", "酒精灯", "温度计", "铁架台"]
        case "extraction":
            return ["分液漏斗", "烧杯", "铁架台"]
        case "calorimetry":
            return ["烧杯", "温度计", "搅拌棒", "量筒"]
        case "rate":
            return ["锥形瓶", "分液漏斗", "导管", "量筒", "秒表"]
        default:
            return ["试管", "烧杯", "滴管", "酒精灯"]
        }
    }

    private static func paramName(for template: String) -> String {
        switch template {
        case "titration": return "滴加体积"
        case "galvanic", "electrolysis": return "电压 / 电极电势"
        case "equilibrium", "heating", "gasPrep", "flame", "rate": return "温度"
        default: return "试剂用量"
        }
    }
    private static func paramUnit(for template: String) -> String {
        switch template {
        case "titration": return "mL"
        case "galvanic", "electrolysis": return "V"
        case "equilibrium", "heating", "gasPrep", "flame", "rate": return "℃"
        default: return "mL"
        }
    }
    private static func paramRange(for template: String) -> (Double, Double, Double) {
        switch template {
        case "titration": return (0, 40, 20)
        case "galvanic", "electrolysis": return (0.2, 3.0, 1.5)
        case "equilibrium": return (0, 100, 25)
        case "heating", "gasPrep", "flame", "rate": return (20, 120, 60)
        default: return (0, 30, 12)
        }
    }

    private static func colorStart(for reaction: Reaction) -> UInt32 {
        let text = reaction.description + reaction.equation
        if text.contains("紫") || text.contains("KMnO") { return 0x9333EA }
        if text.contains("蓝") || text.contains("Cu") { return 0x2563EB }
        if text.contains("红") || text.contains("Fe") { return 0xDC2626 }
        if text.contains("黄") || text.contains("S") { return 0xEAB308 }
        if text.contains("绿") || text.contains("Cl") { return 0x16A34A }
        return 0x14B8A6
    }
    private static func colorEnd(for reaction: Reaction) -> UInt32 {
        let text = reaction.description + reaction.equation
        if text.contains("褪色") { return 0xF8FAFC }
        if text.contains("血红") { return 0xDC2626 }
        if text.contains("砖红") { return 0xEA580C }
        if text.contains("沉淀") || reaction.equation.contains("↓") {
            return 0xF8FAFC
        }
        return 0x0EA5E9
    }
}
