import SwiftUI

/// 首页：搜索直达物质中心 + 八宫格分类入口（物质中心 / 反应 / 实验3D /
/// 专题精讲 / 计算工具 / 题库例题 / 周期表 / 收藏），入口清晰不杂乱；
/// 其余功能（分子3D、公式速查、知识点手册、实验方法）收进对应宫格的枢纽页。
struct HomeView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var query = ""
    @State private var submittedQuery = ""
    @State private var showResults = false
    @State private var directCompound: Compound? = nil

    private var commonCompounds: [Compound] {
        Array(store.data.compounds.prefix(12))
    }
    private var commonExperiments: [Experiment] {
        Array(store.data.experiments.prefix(6))
    }
    private var checkpointTotal: Int {
        store.data.knowledge.reduce(0) { $0 + $1.points.count }
    }
    /// 输入时实时联想（化学式 / 中文名 / 俗名），点一条直达物质中心
    private var suggestions: [SubstanceHit] {
        guard query.trimmingCharacters(in: .whitespaces).count >= 1 else { return [] }
        return SubstanceSearch.search(query, in: store.data.compounds, limit: 5)
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 18) {
                header.staggered(0)
                searchSection.staggered(1)
                gridSection.staggered(2)
                industrialSection.staggered(3)
                if !commonCompounds.isEmpty { compoundsSection.staggered(4) }
                if !commonExperiments.isEmpty { experimentsSection.staggered(5) }
                if let loadError = store.loadError {
                    Text(loadError)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .readableContentWidth()
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("化境ChemX")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink {
                    AboutView()
                } label: {
                    Image(systemName: "info.circle")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("关于化境ChemX")
                NavigationLink {
                    SettingsView()
                } label: {
                    Image(systemName: "gearshape.fill")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("设置")
            }
        }
        .navigationDestination(isPresented: $showResults) {
            SubstanceSearchView(initialQuery: submittedQuery)
        }
        // navigationDestination(item:) 为 iOS 17 API；iOS 16 用
        // isPresented 等价回落（选中物质直达、返回清空选择）。
        .navigationDestination(isPresented: Binding(
            get: { directCompound != nil },
            set: { if !$0 { directCompound = nil } })) {
            if let compound = directCompound {
                SubstanceCenterView(item: compound)
            }
        }
        .navigationDestination(for: Compound.self) { CompoundDetailView(item: $0) }
        .navigationDestination(for: Experiment.self) { ExperimentDetailView(item: $0) }
        .navigationDestination(for: Reaction.self) { ReactionDetailView(item: $0) }
    }

    // MARK: 头部大卡片

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("化境ChemX · 高中化学")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                    Text("搜物质直达中心\n反应、实验、例题全打通")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                        .lineSpacing(4)
                }
                Spacer()
                Image(systemName: chemSymbol("flask.fill"))
                    .font(.system(size: 44))
                    .foregroundStyle(.white.opacity(0.35))
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)],
                      alignment: .leading, spacing: 8) {
                statChip("\(store.data.compounds.count) 种化合物")
                statChip("\(store.data.reactions.count) 条反应")
                statChip("\(store.data.experiments.count) 个实验")
                statChip("\(Experiment3DCatalog.coveredCount) 个实验 3D")
                statChip("\(checkpointTotal) 个考点")
                statChip("\(QuestionStore.shared.questions.count) 道例题")
                statChip("\(IndustrialStore.shared.themes.count) 个工业主题")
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
            .lineLimit(3).minimumScaleFactor(0.8)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 34)
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(.white.opacity(0.22), in: Capsule())
    }

    // MARK: 顶部搜索（联想直达物质中心；回车精确命中直达，否则结果列表）

    private var searchSection: some View {
        VStack(spacing: 10) {
            CapsuleSearchField(
                placeholder: "搜化学式 / 中文名 / 俗名，如 H2SO4、硫酸、纯碱",
                text: $query,
                onSubmit: submitSearch)
            if !suggestions.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(suggestions.enumerated()), id: \.element.id) { index, hit in
                        Button {
                            directCompound = hit.compound
                        } label: {
                            HStack(spacing: 12) {
                                Text(subscriptedFormula(hit.compound.formula))
                                    .font(.headline).foregroundStyle(Theme.teal)
                                    .frame(minWidth: 76, alignment: .leading)
                                    .lineLimit(1).minimumScaleFactor(0.7)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(hit.compound.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text(SubstanceAliases.aliases(for: hit.compound)
                                            .prefix(2).joined(separator: " · "))
                                        .font(.caption).foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 4)
                                TagChip(text: "按\(hit.matchedBy)")
                                Image(systemName: "arrow.up.left")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(minHeight: 52)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressableStyle(scale: 0.98))
                        if index < suggestions.count - 1 { Divider() }
                    }
                }
                .chemCard(padding: 12)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
            if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                Button(action: submitSearch) {
                    Label("查看「\(query)」的全部结果", systemImage: "magnifyingglass")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Theme.heroGradient, in: Capsule())
                }
                .buttonStyle(PressableStyle(scale: 0.97))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8),
                   value: suggestions.map(\.id))
    }

    private func submitSearch() {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        if let exact = SubstanceSearch.exactHit(trimmed, in: store.data.compounds) {
            directCompound = exact
        } else {
            submittedQuery = trimmed
            showResults = true
        }
    }

    // MARK: 八宫格（分类入口重组）

    private var gridSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "分类入口",
                         subtitle: "物质、反应、实验、专题、计算、例题、周期表、收藏，DIY 自己搭装置")
            // iPad regular：宫格随宽度增列（不拉宽单格）；compact 保持 4 列
            LazyVGrid(columns: sizeClass == .regular
                        ? [GridItem(.adaptive(minimum: 150, maximum: 220),
                                    spacing: 10)]
                        : Array(repeating: GridItem(.flexible(), spacing: 10),
                                count: 4),
                      spacing: 10) {
                gridTile(title: "物质中心", subtitle: "\(store.data.compounds.count) 种",
                         icon: chemSymbol("flask.fill"), index: 0) { SubstanceSearchView() }
                gridTile(title: "反应", subtitle: "\(store.data.reactions.count) 条",
                         icon: "arrow.left.arrow.right", index: 1) { ReactionsView() }
                gridTile(title: "实验3D", subtitle: "\(Experiment3DCatalog.coveredCount) 装置",
                         icon: chemSymbol("cube.transparent.fill"), index: 2) { Lab3DHubView() }
                gridTile(title: "专题精讲", subtitle: "原理+演示",
                         icon: chemSymbol("book.pages.fill"), index: 3) { TopicsHubView() }
                gridTile(title: "计算工具", subtitle: "工具+公式",
                         icon: "function", index: 4) { CalculatorView() }
                gridTile(title: "题库例题", subtitle: "\(checkpointTotal) 考点",
                         icon: chemSymbol("list.bullet.clipboard.fill"), index: 5) { QuestionsHubView() }
                gridTile(title: "周期表", subtitle: "118 元素",
                         icon: "square.grid.3x3.fill", index: 0) { PeriodicTableView() }
                gridTile(title: "收藏", subtitle: "\(store.favoriteCount) 条",
                         icon: "star.fill", index: 1) { FavoritesView() }
            }
            diyBanner
        }
    }

    private func gridTile<Destination: View>(
        title: String, subtitle: String, icon: String, index: Int,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        NavigationLink {
            destination()
        } label: {
            VStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(Theme.tileGradient(index),
                                in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1).minimumScaleFactor(0.8)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 108)
            .background(Theme.card,
                        in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .stroke(Theme.cardStroke, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.94))
    }

    /// DIY 实验台紧凑横幅（宫格下方整行，高度与宫格行协调，不占大片）
    private var diyBanner: some View {
        NavigationLink { DiyLabHubView() } label: {
            HStack(spacing: 12) {
                Image(systemName: "hammer.fill").font(.body.weight(.semibold))
                    .foregroundStyle(.white).frame(width: 40, height: 40)
                    .background(Theme.tileGradient(2), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("DIY 实验台").font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                    Text("七大类自己搭装置 · \(store.data.experiments.count) 个实验 · 宏观/微观切换")
                        .font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .frame(minHeight: 64)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
            .contentShape(Rectangle())
        }.buttonStyle(PressableStyle(scale: 0.98)).accessibilityLabel("打开 DIY 实验台")
    }

    // MARK: 工业反应专区入口（主题 3D 全过程 + 高考流程题库）

    private var industrialSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "工业反应专区",
                         subtitle: "制碱 · 合成氨 · 硫酸 · 氯碱 · 海水提镁等主题与流程题")
            NavigationLink {
                IndustrialHubView()
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: chemSymbol("factory.fill"))
                        .font(.title2).foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(.white.opacity(0.22),
                                    in: RoundedRectangle(cornerRadius: 17,
                                                         style: .continuous))
                    VStack(alignment: .leading, spacing: 5) {
                        Text("工业主题 3D 全过程 + 高考流程题库")
                            .font(.headline).foregroundStyle(.white)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("\(IndustrialStore.shared.themes.count) 个主题逐步生成装置 · \(IndustrialStore.shared.questions.count) 道流程题（真题 \(IndustrialStore.shared.realQuestionCount) · 模拟 \(IndustrialStore.shared.mockQuestionCount)）· 仪器作用与考场视角解析")
                            .font(.footnote).foregroundStyle(.white.opacity(0.9))
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "play.circle.fill")
                        .font(.title2).foregroundStyle(.white)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.tileGradient(3),
                            in: RoundedRectangle(cornerRadius: 24,
                                                 style: .continuous))
                .shadow(color: .orange.opacity(0.30), radius: 14, x: 0, y: 7)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.97))
            .accessibilityLabel("打开工业反应专区")
        }
    }

    // MARK: 常用物质横滑（点开直达物质中心）

    private var compoundsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionTitle(title: "常用物质")
                NavigationLink {
                    SubstanceSearchView()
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
                                Text(SubstanceAliases.aliases(for: item).first
                                     ?? (item.molarMass > 0
                                         ? "\(formatMass(item.molarMass)) g/mol"
                                         : item.category))
                                    .font(.footnote)
                                    .foregroundStyle(.white.opacity(0.85))
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                                Image(systemName: chemSymbol("flask"))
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
            .chemScrollClipDisabled()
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
            LazyVGrid(columns: AdaptiveColumns.card, spacing: 14) {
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
}
