import SwiftUI

struct ExperimentsView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query = ""
    @State private var category = "全部"

    private var categories: [String] {
        DataStore.categories(
            of: store.data.experiments,
            preferred: ["物质制备与提纯", "性质探究", "检验鉴别", "定量测定", "反应原理", "电化学", "有机实验"],
            key: { $0.category })
    }

    private var filtered: [Experiment] {
        store.data.experiments.filter { item in
            (category == "全部" || item.category == category)
                && DataStore.matches(query, in: [item.name, item.category, item.purpose, item.principle])
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                NavigationLink { Experiment3DHubView() } label: {
                    HStack(spacing: 14) {
                        Image(systemName: chemSymbol("cube.transparent.fill")).font(.title2).foregroundStyle(.white)
                            .frame(width: 54, height: 54)
                            .background(.white.opacity(0.22), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text("全部实验 3D 装置（\(Experiment3DCatalog.coveredCount)/\(store.data.experiments.count)）")
                                .font(.headline).foregroundStyle(.white)
                            Text("逐件仪器建模 · 自由视角 · 步骤动画 · 现象粒子 · 参数可调")
                                .font(.footnote).foregroundStyle(.white.opacity(0.88))
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.white.opacity(0.85))
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .contentShape(Rectangle())
                }.buttonStyle(PressableStyle(scale: 0.97))
                HStack(spacing: 12) {
                    NavigationLink { MoleculeLabView() } label: {
                        Label("分子晶体 3D", systemImage: "atom")
                            .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(Theme.tileGradient(5), in: Capsule())
                    }.buttonStyle(PressableStyle(scale: 0.95))
                    NavigationLink { VirtualLabView() } label: {
                        Label("虚拟实验模拟", systemImage: chemSymbol("flask.fill"))
                            .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(Theme.tileGradient(2), in: Capsule())
                    }.buttonStyle(PressableStyle(scale: 0.95))
                }
                CapsuleSearchField(placeholder: "搜实验名称，如 酸碱中和滴定", text: $query)
                ChipRow(options: categories, selection: $category)
                Text("共 \(filtered.count) 个实验")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if filtered.isEmpty {
                    EmptyStateView(
                        icon: "testtube.2",
                        title: store.data.experiments.isEmpty ? "实验数据待载入" : "没有找到匹配的实验",
                        message: store.data.experiments.isEmpty
                            ? "数据文件就绪后，这里会列出全部实验方法。"
                            : "换个关键词或分类试试。")
                } else {
                    LazyVGrid(columns: AdaptiveColumns.card, spacing: 14) {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { index, item in
                            NavigationLink(value: item) {
                                ExperimentRow(item: item)
                            }
                            .buttonStyle(PressableStyle())
                            .staggered(index)
                        }
                    }
                }
            }
            .readableContentWidth()
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: filtered.map(\.id))
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("实验方法")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ExperimentRow: View {
    @EnvironmentObject private var store: DataStore
    var item: Experiment

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "testtube.2")
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(Theme.tileGradient(1),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 5) {
                Text(item.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    if !item.category.isEmpty { TagChip(text: item.category) }
                    if item.level > 0 { LevelStars(level: min(max(item.level, 1), 5)) }
                }
            }
            Spacer(minLength: 4)
            StarButton(isFavorite: store.isFavExperiment(item.id)) {
                store.toggleExperiment(item.id)
            }
        }
        .chemCard()
        .frame(maxHeight: .infinity, alignment: .top)
        .contentShape(Rectangle())
    }
}

struct ExperimentDetailView: View {
    @EnvironmentObject private var store: DataStore
    var item: Experiment

    private var equations: ExperimentEquations {
        ExperimentEquationResolver.resolve(item, store: store)
    }

    /// 图示（3D 入口）下方：完整方程式 + 离子方程式 + 现象对应
    @ViewBuilder
    private var equationSections: some View {
        EquationListSection(title: "反应方程式", items: equations.chemical,
                            emptyNote: equations.physicalNote)
        EquationListSection(title: "离子 / 电极方程式", icon: "plusminus.circle",
                            items: equations.ionic)
        if !equations.chemical.isEmpty || !equations.ionic.isEmpty {
            DetailSection(title: "现象对应", icon: "eye", text: item.phenomena)
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                hero.staggered(0)
                NavigationLink { Experiment3DView(item: item) } label: {
                    HStack(spacing: 14) {
                        Image(systemName: chemSymbol("cube.transparent.fill")).font(.title2).foregroundStyle(.white)
                            .frame(width: 54, height: 54)
                            .background(.white.opacity(0.22), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text("打开本实验 3D 装置").font(.headline).foregroundStyle(.white)
                            Text("\(item.apparatus.count) 件仪器逐件建模 · \(item.steps.count) 步动画 · 参数可调")
                                .font(.footnote).foregroundStyle(.white.opacity(0.88))
                        }
                        Spacer()
                        Image(systemName: "play.circle.fill").font(.title2).foregroundStyle(.white)
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .contentShape(Rectangle())
                }.buttonStyle(PressableStyle(scale: 0.97)).staggered(1)
                equationSections.staggered(2)
                DetailSection(title: "实验目的", icon: "scope", text: item.purpose).staggered(1)
                DetailSection(title: "实验原理", icon: "lightbulb", text: item.principle).staggered(2)
                apparatusSection.staggered(3)
                stepsSection.staggered(4)
                if equations.chemical.isEmpty && equations.ionic.isEmpty {
                    DetailSection(title: "实验现象", icon: "eye", text: item.phenomena).staggered(5)
                }
                DetailSection(title: "实验结论", icon: "checkmark.seal", text: item.conclusion).staggered(6)
                DetailSection(title: "误差分析", icon: "chart.line.uptrend.xyaxis", text: item.errors).staggered(7)
                DetailSection(title: "安全提示", icon: chemSymbol("shield.lefthalf.filled"), text: item.safety).staggered(8)
                BulletSection(title: "高考考点", icon: "target", items: item.examPoints).staggered(9)
                ExamAnalysisSection(experimentId: item.id).staggered(10)
            }
            .readableContentWidth()
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("实验详情")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { ProgressStore.shared.markViewedExperiment(item.id) }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                StarButton(isFavorite: store.isFavExperiment(item.id)) {
                    store.toggleExperiment(item.id)
                }
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Image(systemName: "testtube.2")
                    .font(.system(size: 30))
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
                if item.level > 0 {
                    HStack(spacing: 6) {
                        Text("难度").font(.caption.weight(.bold))
                        LevelStars(level: min(max(item.level, 1), 5))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(.white.opacity(0.22), in: Capsule())
                }
            }
            Text(item.name)
                .font(.title2.bold())
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            if !item.category.isEmpty {
                Text(item.category)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.deepTeal)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(.white.opacity(0.92), in: Capsule())
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tileGradient(1),
                    in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: Color.blue.opacity(0.30), radius: 16, x: 0, y: 8)
    }

    @ViewBuilder
    private var apparatusSection: some View {
        if !item.apparatus.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label("仪器与药品 · 作用标注", systemImage: "shippingbox")
                    .font(.headline)
                    .foregroundStyle(Theme.teal)
                // 仪器作用逐条标注（与 3D 下方解析区同源词典）
                ForEach(Array(item.apparatus.enumerated()), id: \.offset) { _, name in
                    HStack(alignment: .top, spacing: 12) {
                        Text(name)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.teal)
                            .frame(width: 104, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(ApparatusRoleCatalog.role(for: name))
                            .font(.subheadline).foregroundStyle(.secondary)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.teal.opacity(0.07),
                                in: RoundedRectangle(cornerRadius: 12,
                                                     style: .continuous))
                }
            }
            .chemCard()
        }
    }

    @ViewBuilder
    private var stepsSection: some View {
        if !item.steps.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Label("操作步骤", systemImage: "list.number")
                    .font(.headline)
                    .foregroundStyle(Theme.teal)
                ForEach(Array(item.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 12) {
                        Text("\(index + 1)")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(Theme.heroGradient, in: Circle())
                        Text(step)
                            .font(.body)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 3)
                    }
                }
            }
            .chemCard()
        }
    }
}
