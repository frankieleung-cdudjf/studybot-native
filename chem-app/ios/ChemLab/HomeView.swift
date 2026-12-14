import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query = ""
    @State private var submittedQuery = ""
    @State private var showResults = false

    private var commonCompounds: [Compound] {
        Array(store.data.compounds.prefix(12))
    }
    private var commonExperiments: [Experiment] {
        Array(store.data.experiments.prefix(6))
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 18) {
                header.staggered(0)
                searchSection.staggered(1)
                gridSection.staggered(2)
                topicsSection.staggered(3)
                lab3DBanner.staggered(4)
                formulaBanner.staggered(5)
                knowledgeBanner.staggered(6)
                if !commonCompounds.isEmpty { compoundsSection.staggered(7) }
                if !commonExperiments.isEmpty { experimentsSection.staggered(8) }
                if let loadError = store.loadError {
                    Text(loadError)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("化境ChemX")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    AboutView()
                } label: {
                    Image(systemName: "info.circle")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("关于化境ChemX")
            }
        }
        .navigationDestination(isPresented: $showResults) {
            CompoundsView(initialQuery: submittedQuery)
        }
        .navigationDestination(for: Compound.self) { CompoundDetailView(item: $0) }
        .navigationDestination(for: Experiment.self) { ExperimentDetailView(item: $0) }
    }

    // MARK: 头部大卡片

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("化境ChemX · 高中化学")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                    Text("化合物、实验、方程式\n一本手册全搞定")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                        .lineSpacing(4)
                }
                Spacer()
                Image(systemName: "flask.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(.white.opacity(0.35))
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)],
                      alignment: .leading, spacing: 8) {
                statChip("\(store.data.compounds.count) 种化合物")
                statChip("\(store.data.experiments.count) 个实验")
                statChip("\(store.data.reactions.count) 条方程式")
                statChip("\(Experiment3DCatalog.coveredCount) 个实验 3D")
                statChip("\(CalcTopicsStore.shared.topics.count) 个计算专题")
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.heroGradient,
                    in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: Theme.teal.opacity(0.35), radius: 18, x: 0, y: 9)
    }

    private func statChip(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .lineLimit(1).minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, minHeight: 34)
            .padding(.horizontal, 8)
            .background(.white.opacity(0.22), in: Capsule())
    }

    // MARK: 专题入口

    private var topicsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionTitle(title: "专题精讲",
                             subtitle: "价电子 · 晶体金刚石 · 平衡 · 有机 · 复杂计算")
                NavigationLink { TopicsHubView() } label: {
                    Text("全部专题")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.teal)
                        .frame(minWidth: 72, minHeight: 44)
                }.buttonStyle(PressableStyle(scale: 0.92))
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(Array(BuiltinTopics.all.enumerated()), id: \.element.id) { index, topic in
                    NavigationLink { BuiltinTopicDetailView(topic: topic) } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: topic.icon)
                                .font(.title3).foregroundStyle(.white)
                                .frame(width: 46, height: 46)
                                .background(Theme.tileGradient(topic.gradientIndex),
                                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            Text(topic.title).font(.headline).foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(topic.subtitle).font(.footnote).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
                        .chemCard(padding: 14)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle(scale: 0.95))
                    .staggered(index)
                }
                NavigationLink { CalcTopicsListView() } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "list.bullet.clipboard.fill")
                            .font(.title3).foregroundStyle(.white)
                            .frame(width: 46, height: 46)
                            .background(Theme.tileGradient(4),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        Text("计算专题目录").font(.headline).foregroundStyle(.primary)
                        Text("\(CalcTopicsStore.shared.topics.count) 个专题：晶胞、K 与 Ksp、守恒法、差量法…")
                            .font(.footnote).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
                    .chemCard(padding: 14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle(scale: 0.95))
            }
        }
    }

    // MARK: 顶部搜索（回车直达结果列表）

    private var searchSection: some View {
        VStack(spacing: 10) {
            CapsuleSearchField(
                placeholder: "搜化合物名称 / 分子式 / 英文，回车查看",
                text: $query,
                onSubmit: submitSearch)
            if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                Button(action: submitSearch) {
                    Label("查看「\(query)」的搜索结果", systemImage: "magnifyingglass")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Theme.heroGradient, in: Capsule())
                }
                .buttonStyle(PressableStyle(scale: 0.97))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: query.isEmpty)
    }

    private func submitSearch() {
        submittedQuery = query.trimmingCharacters(in: .whitespaces)
        showResults = true
    }

    // MARK: 六宫格

    private var gridSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "常用工具")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3),
                      spacing: 12) {
                gridTile(title: "化合物查询", icon: "flask.fill", index: 0) { CompoundsView() }
                gridTile(title: "实验方法", icon: "testtube.2", index: 1) { ExperimentsView() }
                gridTile(title: "反应方程式", icon: "arrow.left.arrow.right", index: 2) { ReactionsView() }
                gridTile(title: "计算工具箱", icon: "function", index: 3) { CalculatorView() }
                gridTile(title: "元素周期表", icon: "square.grid.3x3.fill", index: 4) { PeriodicTableView() }
                gridTile(title: "我的收藏", icon: "star.fill", index: 5) { FavoritesView() }
            }
        }
    }

    private func gridTile<Destination: View>(
        title: String, icon: String, index: Int,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        NavigationLink {
            destination()
        } label: {
            VStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(Theme.tileGradient(index),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 104)
            .background(Theme.card,
                        in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .stroke(Theme.cardStroke, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.94))
    }

    // MARK: 横幅

    private var lab3DBanner: some View {
        VStack(spacing: 12) {
            NavigationLink { MoleculeLabView() } label: {
                banner(title: "分子 / 晶体 3D 模型",
                       subtitle: "\(MoleculeCatalog.all.count) 个模型 · 旋转缩放 · 球棍/空间填充 · 点原子看电负性",
                       icon: "atom", gradient: Theme.tileGradient(0))
            }.buttonStyle(PressableStyle(scale: 0.97))
            NavigationLink { VirtualLabView() } label: {
                banner(title: "虚拟实验 · 全量 3D 装置",
                       subtitle: "8 个交互模拟 + 111 条课本实验逐条 3D 建模，步骤动画与粒子现象",
                       icon: "cube.transparent.fill", gradient: Theme.tileGradient(1))
            }.buttonStyle(PressableStyle(scale: 0.97))
        }
    }

    private var formulaBanner: some View {
        NavigationLink {
            FormulasView()
        } label: {
            banner(title: "计算公式速查",
                   subtitle: "物质的量、浓度、平衡、电化学……点开即查",
                   icon: "function", gradient: Theme.tileGradient(2))
        }
        .buttonStyle(PressableStyle(scale: 0.97))
    }

    private var knowledgeBanner: some View {
        NavigationLink {
            KnowledgeView()
        } label: {
            banner(title: "知识点手册",
                   subtitle: "必修一二、选必一二三，按册 → 章 → 考点展开",
                   icon: "book.pages.fill", gradient: Theme.tileGradient(5))
        }
        .buttonStyle(PressableStyle(scale: 0.97))
    }

    private func banner(title: String, subtitle: String, icon: String,
                        gradient: LinearGradient) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title)
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(.white.opacity(0.22),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundStyle(.white)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.88))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white.opacity(0.85))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(gradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 14, x: 0, y: 7)
        .contentShape(Rectangle())
    }

    // MARK: 常用化合物横滑

    private var compoundsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionTitle(title: "常用化合物")
                NavigationLink {
                    CompoundsView()
                } label: {
                    Text("全部")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.teal)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(PressableStyle(scale: 0.92))
            }
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 12) {
                    ForEach(Array(commonCompounds.enumerated()), id: \.element.id) { index, item in
                        NavigationLink(value: item) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(subscriptedFormula(item.formula))
                                    .font(.title3.bold())
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                                Text(item.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Text(item.molarMass > 0
                                     ? "\(formatMass(item.molarMass)) g/mol"
                                     : item.category)
                                    .font(.footnote)
                                    .foregroundStyle(.white.opacity(0.85))
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                                Image(systemName: "flask")
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                            .padding(16)
                            .frame(width: 148, height: 150, alignment: .leading)
                            .background(Theme.tileGradient(index),
                                        in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 5)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressableStyle(scale: 0.95))
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollClipDisabled()
        }
    }

    // MARK: 常用实验列表

    private var experimentsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionTitle(title: "常用实验")
                NavigationLink {
                    ExperimentsView()
                } label: {
                    Text("全部")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.teal)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(PressableStyle(scale: 0.92))
            }
            ForEach(Array(commonExperiments.enumerated()), id: \.element.id) { index, item in
                NavigationLink(value: item) {
                    ExperimentRow(item: item)
                }
                .buttonStyle(PressableStyle())
                .staggered(index)
            }
        }
    }
}
