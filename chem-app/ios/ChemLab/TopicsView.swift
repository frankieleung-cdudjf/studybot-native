import SwiftUI

// MARK: - 专题入口（价电子 / 晶体金刚石 / 化学平衡 / 有机物 / 复杂计算）
// lane1 新数据节（store.data.topics）存在时通用渲染其内容；
// 内置精选专题始终兜底，任何情况下不出现空页。
// 复杂计算专题渲染 lane4 的 calc-topics.json（12 个计算专题）。

struct BuiltinTopic: Identifiable {
    var id: String
    var title: String
    var subtitle: String
    var icon: String
    var gradientIndex: Int
    var summary: String
    var points: [String]
    var equations: [EquationItem]
}

enum BuiltinTopics {
    static let all: [BuiltinTopic] = [
        BuiltinTopic(
            id: "valence", title: "价电子分布", subtitle: "电子层排布 · 最外层电子 · 化合价与性质",
            icon: "atom", gradientIndex: 0,
            summary: "主族元素的最外层电子数（价电子数）决定其主要化合价与得失电子倾向：同主族价电子数相同、性质相似；同周期从左到右价电子数递增，金属性减弱、非金属性增强。原子结构示意图中，圆圈为原子核，弧线为电子层，弧线上的数字为该层电子数。",
            points: [
                "排布规律：每层最多容纳 2n² 个电子，最外层不超过 8 个（K 层不超过 2 个），次外层不超过 18 个",
                "主族序数 = 最外层电子数；最高正化合价 = 主族序数（O、F 除外），最低负化合价 = 主族序数 − 8",
                "最外层 8 电子（He 为 2 电子）为稳定结构；金属易失电子、非金属易得电子",
                "同周期：核电荷数增大、原子半径减小、失电子能力减弱、得电子能力增强",
                "同主族：电子层数增多、原子半径增大、金属性增强、非金属性减弱",
                "离子半径比较：电子层结构相同时，核电荷数越大半径越小，如 O²⁻ > F⁻ > Na⁺ > Mg²⁺ > Al³⁺",
            ],
            equations: [
                EquationItem(equation: "Na - e⁻ = Na⁺", note: "钠最外层 1 个电子，易失去", kind: "电子得失"),
                EquationItem(equation: "Cl + e⁻ = Cl⁻", note: "氯最外层 7 个电子，易得到 1 个", kind: "电子得失"),
            ]),
        BuiltinTopic(
            id: "crystal-diamond", title: "晶体与金刚石", subtitle: "四种晶体 · 金刚石结构 · 熔沸点与硬度",
            icon: "diamond.fill", gradientIndex: 1,
            summary: "金刚石中每个碳原子以 sp³ 杂化与另外 4 个碳原子形成共价键，构成空间网状结构（最小碳环为 6 元环），因此硬度极大、熔点极高、不导电。石墨层内为 sp² 杂化与大 π 键、层间为分子间作用力，故质软、能导电。比较熔沸点先分晶体类型：共价晶体 > 离子晶体 > 分子晶体（一般规律），同类型再比较键强或相对分子质量。",
            points: [
                "金刚石：共价晶体，C 原子 sp³ 杂化，键角 109°28′，每个 C 与 4 个 C 成键，原子个数比 1∶1",
                "石墨：混合晶体，层内共价键与大 π 键，层间分子间作用力；能导电、质软、熔点高",
                "SiO₂：共价晶体，每个 Si 连 4 个 O、每个 O 连 2 个 Si，化学式中 Si∶O = 1∶2",
                "NaCl：离子晶体，配位数 6∶6；CsCl 配位数 8∶8；CaF₂ 中 Ca²⁺ 配位 8、F⁻ 配位 4",
                "金属晶体：金属键越强（价电子越多、半径越小）熔沸点越高、硬度越大",
                "分子晶体：相对分子质量越大熔沸点越高；含氢键者异常升高（H₂O > H₂S）",
                "晶胞计算：均摊法数粒子（顶角 \\frac{1}{8}、棱上 \\frac{1}{4}、面上 \\frac{1}{2}、体内 1），再代入密度公式",
            ],
            equations: [
                EquationItem(equation: "C(金刚石) = C(石墨)", note: "石墨能量更低、更稳定，但转化需高温高压催化剂", kind: "同素异形体"),
            ]),
        BuiltinTopic(
            id: "equilibrium", title: "化学平衡", subtitle: "平衡常数 K · 勒夏特列原理 · 转化率",
            icon: "arrow.left.arrow.right", gradientIndex: 2,
            summary: "可逆反应达到平衡时 v(正) = v(逆)，各组分浓度不再变化。平衡常数 K 只与温度有关：用平衡浓度代入表达式（纯固体、纯液体不写入）。改变浓度、压强、温度使 Q ≠ K，平衡向减小这种改变的方向移动（勒夏特列原理）；催化剂同等程度加快正逆反应速率，不改变平衡位置与转化率。",
            points: [
                "K 表达式：生成物浓度幂之积除以反应物浓度幂之积，幂为化学计量数",
                "Q < K 平衡正向移动，Q > K 逆向移动，Q = K 已达平衡",
                "升温：平衡向吸热方向移动；放热反应的 K 随升温减小",
                "加压：平衡向气体体积减小的方向移动；恒容充入惰性气体平衡不移动",
                "增大某反应物浓度可提高另一反应物转化率，自身转化率降低",
                "三段式：起始量、变化量（之比 = 系数之比）、平衡量，单位统一",
                "等效平衡：恒温恒容下投料按计量数折算后相同即等效",
            ],
            equations: [
                EquationItem(equation: "N₂ + 3H₂ ⇌ 2NH₃", condition: "高温高压催化剂",
                             note: "正反应放热、气体体积减小", kind: "化学方程式"),
                EquationItem(equation: "Cr₂O₇²⁻ + H₂O ⇌ 2CrO₄²⁻ + 2H⁺",
                             note: "加酸变橙色，加碱变黄色", kind: "离子方程式"),
            ]),
        BuiltinTopic(
            id: "organic", title: "有机物专题", subtitle: "官能团 · 反应类型 · 同分异构与推断",
            icon: "leaf.fill", gradientIndex: 5,
            summary: "有机化学以官能团为纲：碳碳双键/三键能加成、加聚与氧化；羟基能与钠反应、催化氧化与酯化；羧基显酸性；酯基能水解；醛基能被银氨溶液与新制氢氧化铜氧化。推断题先由分子式算不饱和度，再结合特征反应确定官能团，最后用核磁共振氢谱峰数与面积比定结构。",
            points: [
                "不饱和度 Ω = (2C + 2 − H − X + N) / 2，氧原子不影响计算",
                "取代：烷烃卤代（光照）、苯的溴代/硝化、酯化、水解；加成：烯炔与 H₂、X₂、HX、H₂O",
                "消去：醇在浓硫酸加热下脱水成烯（相邻碳须有氢）；加聚：含碳碳双键的单体",
                "氧化：醇催化氧化（伯醇→醛→酸，仲醇→酮，叔醇不氧化）；醛的银镜与砖红色沉淀",
                "酸性强弱：乙酸 > 碳酸 > 苯酚；苯酚与浓溴水生成白色沉淀",
                "同分异构计数：等效氢法、定一移一法，注意对称性与官能团位置",
                "鉴别：溴水鉴别烯炔与苯酚，酸性 KMnO₄ 鉴别烯炔与甲苯，银氨溶液鉴别醛",
            ],
            equations: [
                EquationItem(equation: "CH₂=CH₂ + Br₂ = CH₂BrCH₂Br", note: "溴水褪色", kind: "加成反应"),
                EquationItem(equation: "CH₃COOH + CH₃CH₂OH ⇌ CH₃COOCH₂CH₃ + H₂O",
                             condition: "浓硫酸加热", note: "酯化反应，饱和碳酸钠溶液吸收", kind: "酯化反应"),
                EquationItem(equation: "2CH₃CH₂OH + O₂ = 2CH₃CHO + 2H₂O",
                             condition: "Cu催化加热", note: "铜丝黑红交替", kind: "催化氧化"),
            ]),
        BuiltinTopic(
            id: "complex-calc", title: "复杂计算专题", subtitle: "12 个计算专题 · 守恒法 / 差量法 / 晶胞 / K 与 Ksp",
            icon: "function", gradientIndex: 3,
            summary: "高考计算重在方法：守恒法（原子、电荷、电子守恒）避开中间过程，差量法用理论差量与实际差量成比例，三段式处理平衡，十字交叉处理二元混合。每个专题含原理、公式卡、解题步骤、完整例题、易错点与变式，并关联可直接套用的计算工具。",
            points: [
                "先判类型再选方法：混合物计算优先守恒法与差量法，平衡计算用三段式",
                "单位全程统一，气体体积先确认是否为标准状况（22.4 L·mol⁻¹）",
                "列式前写出配平的方程式，计量数之比 = 物质的量之比",
                "结果做数量级检查：密度、pH、转化率（0~100%）是否合理",
            ],
            equations: []),
    ]
}

// MARK: 专题枢纽页

struct TopicsHubView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query = ""

    /// lane1 通用专题（与内置标题重复的合并展示内置版，避免两张同名卡）
    private var dataTopics: [ChemTopic] {
        store.data.topics.filter { topic in
            !BuiltinTopics.all.contains { topic.title.contains($0.title) || $0.title.contains(topic.title) }
        }
    }
    private var filteredBuiltin: [BuiltinTopic] {
        BuiltinTopics.all.filter {
            query.isEmpty || $0.title.contains(query) || $0.subtitle.contains(query)
        }
    }
    private var filteredData: [ChemTopic] {
        dataTopics.filter {
            query.isEmpty || $0.title.contains(query) || $0.subtitle.contains(query)
        }
    }
    private var filteredCalc: [CalcTopic] {
        CalcTopicsStore.shared.topics.filter {
            query.isEmpty || $0.title.contains(query) || $0.subtitle.contains(query)
                || $0.group.contains(query)
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("专题精讲").font(.title3.bold()).foregroundStyle(.white)
                    Text("价电子、晶体、平衡、有机与复杂计算——原理、方程式、例题与互动演示一站打通")
                        .font(.footnote).foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient,
                            in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                CapsuleSearchField(placeholder: "搜专题，如 晶胞 / 平衡 / 守恒", text: $query)

                if filteredBuiltin.isEmpty && filteredData.isEmpty && filteredCalc.isEmpty {
                    EmptyStateView(icon: "magnifyingglass", title: "没有找到专题",
                                   message: "换个关键词试试，如「晶体」「平衡」「计算」。")
                }
                ForEach(Array(filteredBuiltin.enumerated()), id: \.element.id) { index, topic in
                    NavigationLink { BuiltinTopicDetailView(topic: topic) } label: {
                        topicRow(title: topic.title, subtitle: topic.subtitle,
                                 icon: topic.icon, gradientIndex: topic.gradientIndex,
                                 badge: topic.id == "complex-calc"
                                    ? "\(CalcTopicsStore.shared.topics.count) 个计算专题" : nil)
                    }
                    .buttonStyle(PressableStyle(scale: 0.97))
                    .staggered(index)
                }
                ForEach(Array(filteredData.enumerated()), id: \.element.id) { index, topic in
                    NavigationLink { DataTopicDetailView(topic: topic) } label: {
                        topicRow(title: topic.title,
                                 subtitle: topic.subtitle.isEmpty ? topic.summary : topic.subtitle,
                                 icon: topic.icon.isEmpty ? chemSymbol("book.pages.fill") : topic.icon,
                                 gradientIndex: index + 2, badge: nil)
                    }
                    .buttonStyle(PressableStyle(scale: 0.97))
                }
                if !filteredCalc.isEmpty {
                    SectionTitle(title: "复杂计算专题（\(filteredCalc.count)）",
                                 subtitle: "原理 · 公式卡 · 步骤 · 例题 · 变式 · 关联工具")
                    ForEach(Array(filteredCalc.enumerated()), id: \.element.id) { index, topic in
                        NavigationLink { CalcTopicDetailView(topic: topic) } label: {
                            topicRow(title: topic.title, subtitle: topic.subtitle,
                                     icon: "function", gradientIndex: index % 6,
                                     badge: topic.difficulty)
                        }
                        .buttonStyle(PressableStyle(scale: 0.97))
                    }
                }
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("专题精讲")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func topicRow(title: String, subtitle: String, icon: String,
                          gradientIndex: Int, badge: String?) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title2).foregroundStyle(.white)
                .frame(width: 54, height: 54)
                .background(Theme.tileGradient(gradientIndex),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                if !subtitle.isEmpty {
                    Text(subtitle).font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let badge { TagChip(text: badge) }
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right").foregroundStyle(.secondary)
        }
        .chemCard()
        .contentShape(Rectangle())
    }
}

// MARK: 内置专题详情（含互动演示）

struct BuiltinTopicDetailView: View {
    @EnvironmentObject private var store: DataStore
    var topic: BuiltinTopic

    /// lane1 若有同名专题，其内容合并渲染在内置内容之后
    private var mergedDataTopic: ChemTopic? {
        store.data.topics.first {
            $0.title.contains(topic.title) || topic.title.contains($0.title)
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                hero
                DetailSection(title: "原理精讲", icon: "lightbulb", text: topic.summary)
                interactiveSection
                EquationListSection(title: "关键方程式", items: topic.equations)
                BulletSection(title: "考点清单", icon: "target", items: topic.points)
                if let data = mergedDataTopic {
                    DataTopicSections(topic: data)
                }
                relatedLinks
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(topic.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                StarButton(isFavorite: store.isFavTopic("builtin:" + topic.id)) {
                    store.toggleTopic("builtin:" + topic.id)
                }
            }
        }
    }

    private var hero: some View {
        HStack(spacing: 14) {
            Image(systemName: topic.icon).font(.title).foregroundStyle(.white)
                .frame(width: 60, height: 60)
                .background(.white.opacity(0.22),
                            in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(topic.title).font(.title2.bold()).foregroundStyle(.white)
                Text(topic.subtitle).font(.footnote).foregroundStyle(.white.opacity(0.9))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tileGradient(topic.gradientIndex),
                    in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @ViewBuilder
    private var interactiveSection: some View {
        switch topic.id {
        case "valence": ValenceExplorerView()
        case "crystal-diamond": CrystalCompareView()
        case "equilibrium": EquilibriumExplorerView()
        case "organic": OrganicGroupView()
        default: CalcTopicsPreviewView()
        }
    }

    @ViewBuilder
    private var relatedLinks: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("继续深入", systemImage: "link")
                .font(.headline).foregroundStyle(Theme.teal)
            switch topic.id {
            case "valence":
                linkRow("元素周期表（点元素看电子排布）", "square.grid.3x3.fill") {
                    PeriodicTableView()
                }
                linkRow("价电子与电负性计算专题", "function") {
                    CalcTopicDetailView(topic: CalcTopicsStore.shared.topic(id: "valence-electronegativity"))
                }
            case "crystal-diamond":
                if let diamond = MoleculeCatalog.all.first(where: { $0.id == "diamond" }) {
                    linkRow("金刚石 3D 模型", "diamond.fill") { MoleculeDetailView(model: diamond) }
                }
                linkRow("分子 / 晶体 3D 模型库", "atom") { MoleculeLabView() }
                linkRow("晶胞密度与配位数计算专题", "function") {
                    CalcTopicDetailView(topic: CalcTopicsStore.shared.topic(id: "crystal-density-coordination"))
                }
            case "equilibrium":
                linkRow("化学平衡移动虚拟实验", "arrow.left.arrow.right") {
                    VirtualSimDetailView(sim: VirtualLabCatalog.all[1])
                }
                linkRow("平衡 K、转化率与等效平衡计算专题", "function") {
                    CalcTopicDetailView(topic: CalcTopicsStore.shared.topic(id: "equilibrium-k-conversion"))
                }
            case "organic":
                linkRow("有机物化合物库", chemSymbol("flask.fill")) {
                    CompoundsView(initialCategory: "有机物")
                }
                linkRow("有机反应方程式", "arrow.left.arrow.right") { ReactionsView() }
                linkRow("有机分子式推断计算专题", "function") {
                    CalcTopicDetailView(topic: CalcTopicsStore.shared.topic(id: "organic-combustion-formula"))
                }
            default:
                linkRow("全部计算专题（\(CalcTopicsStore.shared.topics.count) 个）", "list.bullet") {
                    CalcTopicsListView()
                }
                linkRow("计算工具箱", "wrench.and.screwdriver") { CalculatorView() }
            }
        }
        .chemCard()
    }

    private func linkRow<Destination: View>(
        _ title: String, _ icon: String,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        NavigationLink { destination() } label: {
            HStack(spacing: 12) {
                Image(systemName: icon).foregroundStyle(Theme.teal)
                    .frame(width: 30)
                Text(title).font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold)).foregroundStyle(.secondary)
            }
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }
}

// MARK: lane1 通用专题渲染

struct DataTopicDetailView: View {
    @EnvironmentObject private var store: DataStore
    var topic: ChemTopic
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(topic.title).font(.title2.bold()).foregroundStyle(.white)
                    if !topic.subtitle.isEmpty {
                        Text(topic.subtitle).font(.footnote)
                            .foregroundStyle(.white.opacity(0.9))
                    }
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient,
                            in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                DataTopicSections(topic: topic)
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(topic.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                StarButton(isFavorite: store.isFavTopic("data:" + topic.id)) {
                    store.toggleTopic("data:" + topic.id)
                }
            }
        }
    }
}

struct DataTopicSections: View {
    var topic: ChemTopic
    var body: some View {
        Group {
            DetailSection(title: "原理精讲", icon: "lightbulb", text: topic.summary)
            BulletSection(title: "要点清单", icon: "target", items: topic.points)
            EquationListSection(title: "关键方程式", items: topic.equations)
            ForEach(Array(topic.sections.enumerated()), id: \.offset) { _, section in
                VStack(alignment: .leading, spacing: 10) {
                    if !section.title.isEmpty {
                        Text(section.title).font(.headline).foregroundStyle(Theme.teal)
                    }
                    if !section.body.isEmpty {
                        ChemText(text: section.body, size: 17)
                    }
                    ForEach(Array(section.points.enumerated()), id: \.offset) { _, point in
                        HStack(alignment: .top, spacing: 10) {
                            Circle().fill(Theme.heroGradient)
                                .frame(width: 7, height: 7).padding(.top, 7)
                            ChemText(text: point, size: 17)
                        }
                    }
                    ForEach(Array(section.equations.enumerated()), id: \.offset) { _, item in
                        EquationText(item: item)
                    }
                }
                .chemCard()
            }
            if topic.summary.isEmpty && topic.points.isEmpty
                && topic.sections.isEmpty && topic.equations.isEmpty {
                EmptyStateView(icon: chemSymbol("book.pages"), title: "专题内容整理中",
                               message: "该专题的详细内容将在数据更新后呈现，可先查看其他专题。")
            }
        }
    }
}

// MARK: - 专题互动演示

/// 价电子探索：1~20 号元素电子层排布图（原子结构示意图）
struct ValenceExplorerView: View {
    @EnvironmentObject private var store: DataStore
    @State private var z = 11

    private var element: ElementItem? { store.elements.first { $0.z == z } }
    /// 1~20 号电子层排布（2、8、8… 填充，最外层不超 8）
    private var shells: [Int] {
        var remain = z
        var out: [Int] = []
        for cap in [2, 8, 8, 2] where remain > 0 {
            let take = min(cap, remain)
            out.append(take); remain -= take
        }
        return out
    }
    private var valence: Int { shells.last ?? 0 }
    private var tendency: String {
        if z == 2 || valence == 8 { return "最外层已达稳定结构，化学性质稳定" }
        if valence <= 3 { return "易失去 \(valence) 个电子形成阳离子，显金属性" }
        if valence >= 5 { return "易得到 \(8 - valence) 个电子形成阴离子，显非金属性" }
        return "最外层 4 个电子，得失电子均不易（碳、硅以共价键成键）"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("互动：原子结构示意图（1~20 号）", systemImage: "atom")
                .font(.headline).foregroundStyle(Theme.teal)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: 8)], spacing: 8) {
                ForEach(1...20, id: \.self) { n in
                    let el = store.elements.first { $0.z == n }
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { z = n }
                    } label: {
                        VStack(spacing: 1) {
                            Text(el?.symbol ?? "\(n)").font(.subheadline.weight(.bold))
                            Text(el?.name ?? "").font(.caption2)
                        }
                        .foregroundStyle(z == n ? Color.white : Color.primary)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(z == n ? AnyShapeStyle(Theme.heroGradient)
                                    : AnyShapeStyle(Theme.teal.opacity(0.10)),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .contentShape(Rectangle())
                    }.buttonStyle(PressableStyle(scale: 0.92))
                }
            }
            HStack(spacing: 18) {
                shellDiagram
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(element?.name ?? "")（\(element?.symbol ?? "")）· 原子序数 \(z)")
                        .font(.headline)
                    Text("电子层排布：\(shells.map(String.init).joined(separator: "、"))")
                        .font(.subheadline)
                    Text("价电子数（最外层）：\(valence)")
                        .font(.subheadline.weight(.bold)).foregroundStyle(Theme.teal)
                    Text(tendency).font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
        }
        .chemCard()
    }

    private var shellDiagram: some View {
        ZStack {
            ForEach(Array(shells.enumerated()), id: \.offset) { i, count in
                let radius = CGFloat(34 + i * 26)
                Circle()
                    .stroke(Theme.teal.opacity(0.55), lineWidth: 1.6)
                    .frame(width: radius * 2, height: radius * 2)
                ForEach(0..<count, id: \.self) { k in
                    let angle = Double(k) / Double(max(count, 1)) * 2 * Double.pi
                        - Double.pi / 2 + Double(i) * 0.4
                    Circle().fill(Theme.amber)
                        .frame(width: 9, height: 9)
                        .offset(x: radius * CGFloat(cos(angle)),
                                y: radius * CGFloat(sin(angle)))
                }
            }
            Circle().fill(Theme.heroGradient)
                .frame(width: 44, height: 44)
                .overlay(Text("+\(z)").font(.caption.weight(.bold)).foregroundStyle(.white))
        }
        .frame(width: 190, height: 190)
        .accessibilityLabel("原子结构示意图：\(shells.map(String.init).joined(separator: "、"))")
    }
}

/// 晶体对比表
struct CrystalCompareView: View {
    private let rows: [(String, String, String, String)] = [
        ("金刚石 C", "共价晶体", "极高", "极大，不导电"),
        ("石墨 C", "混合晶体", "极高", "质软，能导电"),
        ("二氧化硅 SiO₂", "共价晶体", "高", "大，不导电"),
        ("氯化钠 NaCl", "离子晶体", "较高", "较硬而脆，熔融导电"),
        ("干冰 CO₂", "分子晶体", "低（升华）", "小，不导电"),
        ("铜 Cu", "金属晶体", "较高", "延展性好，导电导热"),
    ]
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("四种晶体对比", systemImage: "tablecells")
                .font(.headline).foregroundStyle(Theme.teal)
            HStack {
                Text("物质").frame(maxWidth: .infinity, alignment: .leading)
                Text("晶体类型").frame(width: 84, alignment: .leading)
                Text("熔沸点").frame(width: 76, alignment: .leading)
                Text("硬度/导电").frame(width: 104, alignment: .leading)
            }
            .font(.caption.weight(.bold)).foregroundStyle(.secondary)
            Divider()
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top) {
                    Text(row.0).font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(row.1).font(.subheadline).frame(width: 84, alignment: .leading)
                    Text(row.2).font(.subheadline).frame(width: 76, alignment: .leading)
                    Text(row.3).font(.subheadline).frame(width: 104, alignment: .leading)
                }
                .fixedSize(horizontal: false, vertical: true)
                Divider().opacity(0.5)
            }
            Text("比较熔沸点：先看晶体类型（共价 > 离子 > 分子为一般规律），同类型再比键的强弱或相对分子质量；石墨熔点高于金刚石是常考特例。")
                .font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .chemCard()
    }
}

/// 平衡互动：温度/压强对合成氨转化率的影响（示意估算）
struct EquilibriumExplorerView: View {
    @State private var temp = 450.0   // ℃
    @State private var pressure = 20.0 // MPa
    private var conversion: Double {
        // 示意模型：升温转化率降、加压转化率升（数值仅作趋势演示）
        let t = (temp - 300) / 400          // 0~1
        let p = log10(pressure) / log10(60) // 0~1
        return min(max(0.72 - 0.48 * t + 0.28 * p, 0.03), 0.92)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("互动：合成氨条件与转化率（趋势示意）", systemImage: "slider.horizontal.3")
                .font(.headline).foregroundStyle(Theme.teal)
            EquationText(item: EquationItem(equation: "N₂ + 3H₂ ⇌ 2NH₃",
                                            condition: "高温高压催化剂", kind: "化学方程式"))
            ParamSliderRow(title: "温度", value: $temp, range: 300...700,
                           valueText: String(format: "%.0f ℃", temp))
            ParamSliderRow(title: "压强", value: $pressure, range: 1...60,
                           valueText: String(format: "%.0f MPa", pressure))
            ReadoutGrid(items: [
                ("N₂ 转化率（示意）", "\(Int(conversion * 100))%"),
                ("升温影响", "平衡逆向移动"),
                ("加压影响", "平衡正向移动"),
            ])
            Text("工业合成氨选 400~500 ℃、10~30 MPa 并用铁催化剂：兼顾速率与转化率，催化剂不改变平衡位置。")
                .font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .chemCard()
    }
}

/// 有机官能团速查
struct OrganicGroupView: View {
    private let rows: [(String, String, String)] = [
        ("碳碳双键", "—CH=CH—", "加成、加聚、氧化（使溴水与酸性 KMnO₄ 褪色）"),
        ("碳碳三键", "—C≡C—", "加成（耗 Br₂ 为双键 2 倍）、氧化"),
        ("羟基（醇）", "—OH", "与 Na 反应、催化氧化、酯化、消去"),
        ("羟基（酚）", "—OH（连苯环）", "弱酸性、与浓溴水白色沉淀、显色反应"),
        ("醛基", "—CHO", "银镜反应、与新制 Cu(OH)₂ 砖红色沉淀"),
        ("羧基", "—COOH", "酸性、酯化；与 NaHCO₃ 产生 CO₂"),
        ("酯基", "—COO—", "酸性条件下可逆水解，碱性条件下完全水解"),
        ("氨基", "—NH₂", "碱性，与酸成盐；氨基酸两性"),
    ]
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("官能团与特征反应速查", systemImage: "leaf")
                .font(.headline).foregroundStyle(Theme.teal)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(row.0).font(.subheadline.weight(.bold))
                        Text(row.1).font(.caption).foregroundStyle(Theme.teal)
                    }
                    .frame(width: 104, alignment: .leading)
                    Text(row.2).font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .frame(minHeight: 44)
                Divider().opacity(0.5)
            }
        }
        .chemCard()
    }
}

/// 复杂计算专题预览（前 4 个 + 全部入口）
struct CalcTopicsPreviewView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("计算专题一览", systemImage: "list.bullet")
                .font(.headline).foregroundStyle(Theme.teal)
            ForEach(Array(CalcTopicsStore.shared.topics.prefix(4).enumerated()),
                    id: \.element.id) { _, topic in
                NavigationLink { CalcTopicDetailView(topic: topic) } label: {
                    HStack(spacing: 10) {
                        Text(topic.title).font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                        TagChip(text: topic.group)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.bold)).foregroundStyle(.secondary)
                    }
                    .frame(minHeight: 48).contentShape(Rectangle())
                }.buttonStyle(PressableStyle(scale: 0.98))
            }
            NavigationLink { CalcTopicsListView() } label: {
                Text("查看全部 \(CalcTopicsStore.shared.topics.count) 个计算专题")
                    .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Theme.heroGradient, in: Capsule())
            }.buttonStyle(PressableStyle(scale: 0.97))
        }
        .chemCard()
    }
}

// MARK: - 复杂计算专题（calc-topics.json，lane4 数据）

struct CalcTopic: Identifiable, Hashable, Decodable {
    var id: String
    var title: String
    var subtitle: String = ""
    var group: String = ""
    var difficulty: String = ""
    var existingToolIds: [String] = []
    var principle: String = ""
    var formulas: [CalcTopicFormula] = []
    var steps: [String] = []
    var example: CalcTopicExample? = nil
    var pitfalls: [String] = []
    var variants: [CalcTopicVariant] = []
    var logicSpec: CalcLogicSpec? = nil

    enum CodingKeys: String, CodingKey {
        case id, title, subtitle, group, difficulty, existingToolIds
        case principle, formulas, steps, example, pitfalls, variants, logicSpec
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? nil ?? ""
        title = (try? c.decodeIfPresent(String.self, forKey: .title)) ?? nil ?? ""
        subtitle = (try? c.decodeIfPresent(String.self, forKey: .subtitle)) ?? nil ?? ""
        group = (try? c.decodeIfPresent(String.self, forKey: .group)) ?? nil ?? ""
        difficulty = (try? c.decodeIfPresent(String.self, forKey: .difficulty)) ?? nil ?? ""
        existingToolIds = (try? c.decodeIfPresent([String].self, forKey: .existingToolIds)) ?? nil ?? []
        principle = (try? c.decodeIfPresent(String.self, forKey: .principle)) ?? nil ?? ""
        formulas = (try? c.decodeIfPresent([CalcTopicFormula].self, forKey: .formulas)) ?? nil ?? []
        steps = (try? c.decodeIfPresent([String].self, forKey: .steps)) ?? nil ?? []
        example = (try? c.decodeIfPresent(CalcTopicExample.self, forKey: .example)) ?? nil
        pitfalls = (try? c.decodeIfPresent([String].self, forKey: .pitfalls)) ?? nil ?? []
        variants = (try? c.decodeIfPresent([CalcTopicVariant].self, forKey: .variants)) ?? nil ?? []
        logicSpec = (try? c.decodeIfPresent(CalcLogicSpec.self, forKey: .logicSpec)) ?? nil
    }
    init(id: String, title: String) { self.id = id; self.title = title }
}

struct CalcTopicFormula: Hashable, Decodable {
    var name: String = ""
    var expression: String = ""
    var note: String = ""
    enum CodingKeys: String, CodingKey { case name, expression, note }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = (try? c.decodeIfPresent(String.self, forKey: .name)) ?? nil ?? ""
        expression = (try? c.decodeIfPresent(String.self, forKey: .expression)) ?? nil ?? ""
        note = (try? c.decodeIfPresent(String.self, forKey: .note)) ?? nil ?? ""
    }
}

struct CalcTopicExample: Hashable, Decodable {
    var question: String = ""
    var solution: [String] = []
    var answer: String = ""
    enum CodingKeys: String, CodingKey { case question, solution, answer }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        question = (try? c.decodeIfPresent(String.self, forKey: .question)) ?? nil ?? ""
        solution = (try? c.decodeIfPresent([String].self, forKey: .solution)) ?? nil ?? []
        answer = (try? c.decodeIfPresent(String.self, forKey: .answer)) ?? nil ?? ""
    }
}

struct CalcTopicVariant: Hashable, Decodable {
    var question: String = ""
    var answer: String = ""
    var hint: String = ""
    enum CodingKeys: String, CodingKey { case question, answer, hint }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        question = (try? c.decodeIfPresent(String.self, forKey: .question)) ?? nil ?? ""
        answer = (try? c.decodeIfPresent(String.self, forKey: .answer)) ?? nil ?? ""
        hint = (try? c.decodeIfPresent(String.self, forKey: .hint)) ?? nil ?? ""
    }
}

struct CalcLogicSpec: Hashable, Decodable {
    struct Input: Hashable, Decodable {
        var id: String = ""
        var label: String = ""
        var unit: String = ""
        enum CodingKeys: String, CodingKey { case id, label, unit }
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? nil ?? ""
            label = (try? c.decodeIfPresent(String.self, forKey: .label)) ?? nil ?? ""
            unit = (try? c.decodeIfPresent(String.self, forKey: .unit)) ?? nil ?? ""
        }
    }
    var inputs: [Input] = []
    var compute: String = ""
    var outputs: [String] = []
    var guards: [String] = []
    enum CodingKeys: String, CodingKey { case inputs, compute, outputs, guards }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        inputs = (try? c.decodeIfPresent([Input].self, forKey: .inputs)) ?? nil ?? []
        compute = (try? c.decodeIfPresent(String.self, forKey: .compute)) ?? nil ?? ""
        outputs = (try? c.decodeIfPresent([String].self, forKey: .outputs)) ?? nil ?? []
        guards = (try? c.decodeIfPresent([String].self, forKey: .guards)) ?? nil ?? []
    }
}

private struct CalcTopicsFile: Decodable {
    var calcTopics: [CalcTopic] = []
    enum CodingKeys: String, CodingKey { case calcTopics }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        calcTopics = (try? c.decodeIfPresent([CalcTopic].self, forKey: .calcTopics)) ?? nil ?? []
    }
}

/// calc-topics.json 加载（打包资源；缺失时为空，UI 显示兜底说明而非空页）
final class CalcTopicsStore {
    static let shared = CalcTopicsStore()
    let topics: [CalcTopic]
    private init() {
        if let url = Bundle.main.url(forResource: "calc-topics", withExtension: "json"),
           let raw = try? Data(contentsOf: url),
           let file = try? JSONDecoder().decode(CalcTopicsFile.self, from: raw) {
            topics = file.calcTopics
        } else {
            topics = []
        }
    }
    func topic(id: String) -> CalcTopic {
        topics.first { $0.id == id } ?? CalcTopic(id: id, title: "计算专题")
    }
}

struct CalcTopicsListView: View {
    @State private var query = ""
    private var groups: [String] {
        var seen: [String] = []
        for t in CalcTopicsStore.shared.topics where !seen.contains(t.group) {
            seen.append(t.group)
        }
        return seen
    }
    private func filtered(_ group: String) -> [CalcTopic] {
        CalcTopicsStore.shared.topics.filter {
            $0.group == group && (query.isEmpty || $0.title.contains(query)
                || $0.subtitle.contains(query))
        }
    }
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                CapsuleSearchField(placeholder: "搜计算专题，如 晶胞 / 守恒 / 滴定", text: $query)
                if CalcTopicsStore.shared.topics.isEmpty {
                    EmptyStateView(icon: "function", title: "计算专题数据未打包",
                                   message: "计算专题数据未载入，可先使用计算工具箱。")
                    NavigationLink { CalculatorView() } label: {
                        Text("打开计算工具箱")
                            .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Theme.heroGradient, in: Capsule())
                    }.buttonStyle(PressableStyle(scale: 0.97))
                }
                ForEach(groups, id: \.self) { group in
                    let items = filtered(group)
                    if !items.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionTitle(title: group)
                            ForEach(Array(items.enumerated()), id: \.element.id) { index, topic in
                                NavigationLink { CalcTopicDetailView(topic: topic) } label: {
                                    HStack(spacing: 14) {
                                        Image(systemName: "function")
                                            .font(.title3).foregroundStyle(.white)
                                            .frame(width: 48, height: 48)
                                            .background(Theme.tileGradient(index % 6),
                                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(topic.title).font(.headline)
                                                .foregroundStyle(.primary)
                                                .fixedSize(horizontal: false, vertical: true)
                                            Text(topic.subtitle).font(.footnote)
                                                .foregroundStyle(.secondary)
                                                .fixedSize(horizontal: false, vertical: true)
                                            if !topic.difficulty.isEmpty {
                                                TagChip(text: topic.difficulty)
                                            }
                                        }
                                        Spacer(minLength: 4)
                                        Image(systemName: "chevron.right")
                                            .foregroundStyle(.secondary)
                                    }
                                    .chemCard().contentShape(Rectangle())
                                }.buttonStyle(PressableStyle(scale: 0.97))
                            }
                        }
                    }
                }
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("复杂计算专题")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct CalcTopicDetailView: View {
    @EnvironmentObject private var store: DataStore
    var topic: CalcTopic
    @State private var showSolution = false
    @State private var revealedVariants: Set<Int> = []

    private var relatedTools: [CalcToolSpec] {
        CalcToolCatalog.all(store: store).filter { topic.existingToolIds.contains($0.id) }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                hero
                if topic.principle.isEmpty && topic.formulas.isEmpty {
                    EmptyStateView(icon: "function", title: "专题内容整理中",
                                   message: "该专题数据尚未载入，可先打开计算工具箱练习。")
                }
                DetailSection(title: "原理", icon: "lightbulb", text: topic.principle)
                formulasSection
                stepsSection
                exampleSection
                BulletSection(title: "易错点", icon: "exclamationmark.triangle",
                              items: topic.pitfalls)
                variantsSection
                logicSection
                relatedToolsSection
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(topic.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                StarButton(isFavorite: store.isFavTopic("calc:" + topic.id)) {
                    store.toggleTopic("calc:" + topic.id)
                }
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(topic.title).font(.title2.bold()).foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            if !topic.subtitle.isEmpty {
                Text(topic.subtitle).font(.footnote).foregroundStyle(.white.opacity(0.9))
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                if !topic.group.isEmpty { TagChip(text: topic.group, tint: .white) }
                if !topic.difficulty.isEmpty { TagChip(text: topic.difficulty, tint: Theme.amber) }
            }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.heroGradient,
                    in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @ViewBuilder
    private var formulasSection: some View {
        if !topic.formulas.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label("公式卡", systemImage: "function")
                    .font(.headline).foregroundStyle(Theme.teal)
                ForEach(Array(topic.formulas.enumerated()), id: \.offset) { _, formula in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(formula.name).font(.subheadline.weight(.bold))
                        ChemText(text: formula.expression, size: 18, weight: .semibold,
                                 color: Theme.teal)
                        if !formula.note.isEmpty {
                            ChemText(text: formula.note, size: 14, color: .secondary)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.teal.opacity(0.07),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
            .chemCard()
        }
    }

    @ViewBuilder
    private var stepsSection: some View {
        if !topic.steps.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label("解题步骤", systemImage: "list.number")
                    .font(.headline).foregroundStyle(Theme.teal)
                ForEach(Array(topic.steps.enumerated()), id: \.offset) { i, step in
                    HStack(alignment: .top, spacing: 12) {
                        Text("\(i + 1)").font(.subheadline.bold()).foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                            .background(Theme.heroGradient, in: Circle())
                        ChemText(text: step, size: 17)
                    }
                }
            }
            .chemCard()
        }
    }

    @ViewBuilder
    private var exampleSection: some View {
        if let example = topic.example, !example.question.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label("例题", systemImage: "doc.text")
                    .font(.headline).foregroundStyle(Theme.teal)
                ChemText(text: example.question, size: 17)
                Button {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.8)) {
                        showSolution.toggle()
                    }
                } label: {
                    Label(showSolution ? "收起解答" : "展开完整解答",
                          systemImage: showSolution ? "chevron.up" : "chevron.down")
                        .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Theme.heroGradient, in: Capsule())
                }.buttonStyle(PressableStyle(scale: 0.97))
                if showSolution {
                    ForEach(Array(example.solution.enumerated()), id: \.offset) { i, line in
                        HStack(alignment: .top, spacing: 10) {
                            Text("\(i + 1)").font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(Theme.teal, in: Circle())
                            ChemText(text: line, size: 16)
                        }
                    }
                    if !example.answer.isEmpty {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(Theme.teal)
                            ChemText(text: "答案：\(example.answer)", size: 16, weight: .semibold)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.teal.opacity(0.10),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }
            .chemCard()
        }
    }

    @ViewBuilder
    private var variantsSection: some View {
        if !topic.variants.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label("变式训练", systemImage: "pencil.and.ruler")
                    .font(.headline).foregroundStyle(Theme.teal)
                ForEach(Array(topic.variants.enumerated()), id: \.offset) { i, variant in
                    VStack(alignment: .leading, spacing: 8) {
                        ChemText(text: variant.question, size: 17)
                        if !variant.hint.isEmpty {
                            ChemText(text: "提示：\(variant.hint)", size: 14, color: .secondary)
                        }
                        Button {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                if revealedVariants.contains(i) {
                                    revealedVariants.remove(i)
                                } else {
                                    revealedVariants.insert(i)
                                }
                            }
                        } label: {
                            Text(revealedVariants.contains(i) ? "收起答案" : "查看答案")
                                .font(.subheadline.weight(.bold)).foregroundStyle(Theme.teal)
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .background(Theme.teal.opacity(0.12), in: Capsule())
                        }.buttonStyle(PressableStyle(scale: 0.97))
                        if revealedVariants.contains(i) {
                            ChemText(text: variant.answer, size: 16, weight: .semibold)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.teal.opacity(0.06),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
            .chemCard()
        }
    }

    @ViewBuilder
    private var logicSection: some View {
        if let spec = topic.logicSpec,
           !spec.inputs.isEmpty || !spec.compute.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label("计算规格（输入 · 规则 · 校验）", systemImage: "slider.horizontal.3")
                    .font(.headline).foregroundStyle(Theme.teal)
                ForEach(Array(spec.inputs.enumerated()), id: \.offset) { _, input in
                    InfoRow(label: input.label,
                            value: input.unit.isEmpty ? "—" : input.unit)
                }
                if !spec.compute.isEmpty {
                    ChemText(text: "计算规则：\(spec.compute)", size: 15, color: .secondary)
                }
                if !spec.outputs.isEmpty {
                    Text("输出：\(spec.outputs.joined(separator: "、"))")
                        .font(.subheadline)
                }
                ForEach(Array(spec.guards.enumerated()), id: \.offset) { _, guardText in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: chemSymbol("shield.lefthalf.filled"))
                            .font(.caption).foregroundStyle(Theme.amber).padding(.top, 3)
                        Text(guardText).font(.footnote).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .chemCard()
        }
    }

    @ViewBuilder
    private var relatedToolsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("关联计算工具", systemImage: "wrench.and.screwdriver")
                .font(.headline).foregroundStyle(Theme.teal)
            if relatedTools.isEmpty {
                NavigationLink { CalculatorView() } label: {
                    toolLinkRow(title: "计算工具箱", subtitle: "全部计算工具入口")
                }.buttonStyle(PressableStyle(scale: 0.98))
            } else {
                ForEach(relatedTools) { tool in
                    NavigationLink { CalcToolScreen(spec: tool) } label: {
                        toolLinkRow(title: tool.title, subtitle: tool.subtitle)
                    }.buttonStyle(PressableStyle(scale: 0.98))
                }
            }
        }
        .chemCard()
    }

    private func toolLinkRow(title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "function").foregroundStyle(Theme.teal).frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                Text(subtitle).font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold)).foregroundStyle(.secondary)
        }
        .frame(minHeight: 52)
        .contentShape(Rectangle())
    }
}
