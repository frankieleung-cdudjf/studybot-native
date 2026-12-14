import SwiftUI

struct CompoundsView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query: String
    @State private var category: String

    init(initialQuery: String = "", initialCategory: String = "全部") {
        _query = State(initialValue: initialQuery)
        _category = State(initialValue: initialCategory)
    }

    private var categories: [String] {
        DataStore.categories(
            of: store.data.compounds,
            preferred: ["单质", "氧化物", "无机酸", "无机碱", "无机盐", "有机物",
                        "酸", "碱", "盐", "烃", "烃的衍生物"],
            key: { $0.category })
    }

    private var filtered: [Compound] {
        store.data.compounds.filter { item in
            (category == "全部" || item.category == category)
                && DataStore.matches(query, in: [item.name, item.formula, item.english, item.category, item.properties, item.uses])
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                CapsuleSearchField(placeholder: "搜名称 / 分子式 / 英文，如 硫酸、H2SO4", text: $query)
                ChipRow(options: categories, selection: $category)
                HStack {
                    Text(query.isEmpty && category == "全部"
                         ? "共 \(filtered.count) 种化合物"
                         : "找到 \(filtered.count) 种化合物")
                        .font(.footnote).foregroundStyle(.secondary)
                    Spacer()
                    if !query.isEmpty || category != "全部" {
                        Button("清除筛选") {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                query = ""; category = "全部"
                            }
                        }
                        .font(.footnote.weight(.bold)).foregroundStyle(Theme.teal)
                        .frame(minHeight: 44)
                    }
                }

                if filtered.isEmpty {
                    EmptyStateView(
                        icon: "flask",
                        title: store.data.compounds.isEmpty ? "化合物数据待载入" : "没有找到匹配的化合物",
                        message: store.data.compounds.isEmpty
                            ? "数据文件就绪后，这里会列出全部化合物。"
                            : "换个关键词或分类试试，分子式用普通写法即可，如 Na2CO3。")
                } else {
                    ForEach(Array(filtered.enumerated()), id: \.element.id) { index, item in
                        NavigationLink(value: item) {
                            CompoundRow(item: item)
                        }
                        .buttonStyle(PressableStyle())
                        .staggered(index)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: filtered.map(\.id))
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("化合物查询")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct CompoundRow: View {
    @EnvironmentObject private var store: DataStore
    var item: Compound

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(subscriptedFormula(item.formula))
                    .font(.title3.bold())
                    .foregroundStyle(Theme.teal)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(item.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                if !item.english.isEmpty {
                    Text(item.english)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 6) {
                if !item.category.isEmpty { TagChip(text: item.category) }
                if item.molarMass > 0 {
                    Text("\(formatMass(item.molarMass)) g/mol")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
            StarButton(isFavorite: store.isFavCompound(item.id)) {
                store.toggleCompound(item.id)
            }
        }
        .chemCard()
        .contentShape(Rectangle())
    }
}

struct CompoundDetailView: View {
    @EnvironmentObject private var store: DataStore
    var item: Compound

    private var reactions: [EquationItem] {
        EquationResolver.compoundReactions(item, store: store)
    }
    private var ionic: [EquationItem] {
        EquationResolver.compoundIonic(item, store: store)
    }
    private var preparationReactions: [EquationItem] {
        EquationResolver.preparationReactions(item, store: store)
    }
    private var propertySplit: (physical: String, chemical: String) {
        PropertySplitter.split(item)
    }
    private var moleculeModel: MoleculeModel? {
        MoleculeCatalog.all.first {
            EquationResolver.normalized($0.formula) == EquationResolver.normalized(item.formula)
        }
    }
    private var relatedExperiments: [Experiment] {
        Array(store.data.experiments.filter {
            $0.name.contains(item.name) || $0.principle.contains(item.name)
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

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                hero.staggered(0)
                quickFacts.staggered(1)
                if let model = moleculeModel {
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
                    }.buttonStyle(PressableStyle(scale: 0.97)).staggered(2)
                }
                DetailSection(title: "物理性质", icon: "eye", text: propertySplit.physical).staggered(3)
                DetailSection(title: "化学性质", icon: "atom", text: propertySplit.chemical).staggered(4)
                EquationListSection(title: "常见反应方程式", items: reactions).staggered(5)
                EquationListSection(title: "离子方程式", icon: "plusminus.circle",
                                    items: ionic).staggered(6)
                preparationSection.staggered(7)
                DetailSection(title: "用途", icon: "wrench.and.screwdriver", text: item.uses).staggered(8)
                testSection.staggered(9)
                DetailSection(title: "安全与防护", icon: "exclamationmark.triangle",
                              text: item.safety.isEmpty ? item.hazards : item.safety).staggered(10)
                BulletSection(title: "高考考点", icon: "target", items: item.examPoints).staggered(11)
                relatedExperimentsSection.staggered(12)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                StarButton(isFavorite: store.isFavCompound(item.id)) {
                    store.toggleCompound(item.id)
                }
            }
        }
    }

    private var quickFacts: some View {
        VStack(spacing: 0) {
            InfoRow(label: "化学式", value: subscriptedFormula(item.formula))
            if !item.category.isEmpty { Divider(); InfoRow(label: "类别", value: item.category) }
            if item.molarMass > 0 {
                Divider()
                InfoRow(label: "摩尔质量", value: "\(formatMass(item.molarMass)) g/mol")
            }
            if !elementsInFormula.isEmpty {
                Divider(); InfoRow(label: "组成元素", value: elementsInFormula)
            }
            if !item.english.isEmpty { Divider(); InfoRow(label: "英文名", value: item.english) }
        }
        .chemCard()
    }

    @ViewBuilder
    private var preparationSection: some View {
        if !item.preparation.isEmpty {
            DetailSection(title: "制备", icon: "flask", text: item.preparation)
        } else if !preparationReactions.isEmpty {
            EquationListSection(title: "制备（生成该物质的反应）", icon: "flask",
                                items: preparationReactions)
        }
    }

    @ViewBuilder
    private var testSection: some View {
        if !item.testMethod.isEmpty {
            DetailSection(title: "检验与鉴别", icon: "checkmark.seal", text: item.testMethod)
        } else if !testPoints.isEmpty {
            BulletSection(title: "检验与鉴别要点", icon: "checkmark.seal", items: testPoints)
        } else {
            DetailSection(title: "检验与鉴别", icon: "checkmark.seal",
                          text: "结合上方常见反应中的特征现象（气体、沉淀、颜色变化）进行检验，操作与现象对应关系见高考考点。")
        }
    }

    @ViewBuilder
    private var relatedExperimentsSection: some View {
        if !relatedExperiments.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label("相关实验", systemImage: "testtube.2")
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

    private var hero: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Text(subscriptedFormula(item.formula))
                    .font(.system(.largeTitle, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                Spacer()
                Image(systemName: "flask.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(.white.opacity(0.35))
            }
            Text(item.name)
                .font(.title2.bold())
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            if !item.english.isEmpty {
                Text(item.english)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
            }
            HStack(spacing: 8) {
                if !item.category.isEmpty {
                    Text(item.category)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.deepTeal)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(.white.opacity(0.92), in: Capsule())
                }
                if item.molarMass > 0 {
                    Text("摩尔质量 \(formatMass(item.molarMass)) g/mol")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(.white.opacity(0.22), in: Capsule())
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.heroGradient,
                    in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: Theme.teal.opacity(0.35), radius: 16, x: 0, y: 8)
    }
}
