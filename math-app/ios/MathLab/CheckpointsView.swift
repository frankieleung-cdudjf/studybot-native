import SwiftUI

/// 考点 Tab（线D内容）：463 二级考点五段式逐个计数 / 公式库 / 考场解析 / 计算工具 / 全局搜索
/// 册到章到模块到子考点逐级聚合，默认收起；搜索即时筛选直达子考点。
struct CheckpointsView: View {
    @State private var segment = "考点地图"
    @State private var query = ""
    @State private var expandedBooks: Set<String> = []
    @EnvironmentObject private var store: DataStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ChipRow(options: ["考点地图", "公式库", "考场解析", "计算工具", "全局搜索"],
                        selection: $segment)
                if segment == "考点地图" {
                    CapsuleSearchField(placeholder: "搜考点：外接球 / 隐零点 / 二面角", text: $query)
                    checkpointList
                } else if segment == "公式库" {
                    CapsuleSearchField(placeholder: "搜公式：弦长 / 辅助角 / 裂项", text: $query)
                    formulaList
                } else if segment == "考场解析" {
                    NavigationLink { ExamAnalysisView() } label: {
                        entryRow(icon: "target", title: "考场解析",
                                 subtitle: "\(MathContentStore.examAnalysis.count) 条 · 问题到回答到原理到易错到变式")
                    }
                    .buttonStyle(PressableStyle())
                } else if segment == "计算工具" {
                    NavigationLink { CalculatorsView() } label: {
                        entryRow(icon: "function", title: "计算工具",
                                 subtitle: "\(MathContentStore.calculators.count) 个 · 公式与代入过程")
                    }
                    .buttonStyle(PressableStyle())
                } else {
                    NavigationLink { GlobalSearchView() } label: {
                        entryRow(icon: "magnifyingglass", title: "全局搜索",
                                 subtitle: "\(MathContentStore.searchIndex.count) 条索引 · 分组直达")
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("考点")
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: segment)
    }

    private func entryRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.title3).foregroundStyle(Theme.violet)
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.secondary)
        }
        .mathCard()
    }

    @ViewBuilder
    private var checkpointList: some View {
        let q = query.trimmingCharacters(in: .whitespaces)
        if !q.isEmpty {
            let results = MathContentStore.subPoints.filter {
                MathSearch.matches($0.name + " " + $0.keywords + " "
                                   + $0.moduleName, query: q)
            }
            if results.isEmpty {
                EmptyStateView(icon: "map", title: "没有找到考点", message: "换个关键词试试。")
            } else {
                Text("共 \(results.count) 个二级考点").font(.caption).foregroundStyle(.secondary)
                LazyVStack(spacing: 10) {
                    ForEach(results) { sp in
                        NavigationLink(value: sp) { subPointRow(sp) }
                            .buttonStyle(PressableStyle())
                    }
                }
            }
        } else {
            Text("五册 \(MathContentStore.modules.count) 个模块 · \(MathContentStore.subPoints.count) 个二级考点，五段式逐个齐全")
                .font(.caption).foregroundStyle(.secondary)
            ForEach(Array(Set(MathContentStore.modules.map { $0.book })).sorted(), id: \.self) { book in
                let mods = MathContentStore.modules.filter { $0.book == book }
                VStack(alignment: .leading, spacing: 10) {
                    Button {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                            if expandedBooks.contains(book) { expandedBooks.remove(book) }
                            else { expandedBooks.insert(book) }
                        }
                    } label: {
                        HStack {
                            Text(book).font(.headline)
                            TagChip(text: "\(mods.reduce(0) { $0 + $1.subPoints.count }) 个考点")
                            Spacer()
                            Image(systemName: expandedBooks.contains(book)
                                  ? "chevron.up" : "chevron.down")
                                .font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                        }
                        .frame(minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if expandedBooks.contains(book) {
                        ForEach(mods) { mod in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("\(mod.chapter) · \(mod.name)")
                                        .font(.subheadline.weight(.semibold))
                                    if !mod.frequency.isEmpty {
                                        TagChip(text: mod.frequency, tint: Theme.amber)
                                    }
                                }
                                ForEach(mod.subPoints) { sp in
                                    NavigationLink(value: sp) { subPointRow(sp) }
                                        .buttonStyle(PressableStyle())
                                }
                            }
                        }
                    }
                }
                .mathCard()
            }
        }
    }

    private func subPointRow(_ sp: ContentSubPoint) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(sp.name).font(.subheadline.weight(.semibold))
                Text("\(sp.book) · \(sp.chapter) · \(sp.moduleName)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if store.favoriteCheckpoints.contains(sp.id) {
                Image(systemName: "star.fill").font(.caption).foregroundStyle(Theme.amber)
            }
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.violet.opacity(0.07),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @ViewBuilder
    private var formulaList: some View {
        let q = query.trimmingCharacters(in: .whitespaces)
        let items = MathContentStore.formulas.filter {
            MathSearch.matches($0.name + " " + $0.category + " "
                               + $0.keywords, query: q)
        }
        if items.isEmpty {
            EmptyStateView(icon: "function", title: "没有找到公式", message: "换个关键词试试。")
        } else {
            Text("共 \(items.count) 条公式 · 横线分数排版，含适用条件")
                .font(.caption).foregroundStyle(.secondary)
            LazyVStack(spacing: 12) {
                ForEach(items) { item in
                    HStack(alignment: .top, spacing: 10) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Text(item.name).font(.headline)
                                TagChip(text: item.category)
                            }
                            MathText(text: MathDataStore.display(item.expression), size: 17)
                            if !item.condition.isEmpty {
                                MathText(text: "条件：" + MathDataStore.display(item.condition),
                                         size: 14, color: .secondary)
                            }
                            MathText(text: MathDataStore.display(item.note), size: 14, color: .secondary)
                        }
                        Spacer()
                        StarButton(isFavorite: store.favoriteFormulas.contains(item.id)) {
                            store.toggleFormulaFavorite(item.id)
                        }
                    }
                    .mathCard()
                }
            }
        }
    }
}

/// 考点详情：五段式（核心结论/推导带理解技巧/形象图示/对应例题/易错提醒）
/// 例题解答提交或点开后才揭晓，题面不夹带答案。
struct CheckpointDetailView: View {
    var checkpoint: ContentSubPoint
    @State private var showAnswer = false
    @EnvironmentObject private var store: DataStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    TagChip(text: checkpoint.book)
                    TagChip(text: checkpoint.chapter, tint: Theme.cyan)
                    TagChip(text: checkpoint.moduleName, tint: Theme.amber)
                }
                section(title: "详细讲解 · 核心结论", icon: "target",
                        lines: checkpoint.fivePart.core)
                section(title: "详细讲解 · 推导过程", icon: "list.number",
                        lines: checkpoint.fivePart.derivation)
                VStack(alignment: .leading, spacing: 10) {
                    Label("形象图示", systemImage: "photo.on.rectangle.angled")
                        .font(.headline).foregroundStyle(Theme.violet)
                    if !checkpoint.fivePart.diagram.svg.isEmpty {
                        FigureSVGView(svg: checkpoint.fivePart.diagram.svg)
                            .frame(height: 190)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    MathText(text: MathDataStore.display(checkpoint.fivePart.diagram.caption),
                             size: 15, color: .secondary)
                }
                .mathCard()
                VStack(alignment: .leading, spacing: 10) {
                    Label("例题主导 · 原创讲解例题",
                          systemImage: "pencil.and.list.clipboard")
                        .font(.headline).foregroundStyle(Theme.violet)
                    MathText(text: MathDataStore.display(checkpoint.fivePart.example.question), size: 17)
                    if showAnswer {
                        Divider()
                        Text("详细解答（按做题习惯分步）")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.violet)
                        ForEach(Array(checkpoint.fivePart.example.solution.enumerated()), id: \.offset) { idx, line in
                            MathText(text: "第\(idx + 1)步："
                                     + MathDataStore.display(line),
                                     size: 16, color: Theme.mint)
                        }
                        if !checkpoint.fivePart.example.comment.isEmpty {
                            MathText(text: MathDataStore.display(checkpoint.fivePart.example.comment),
                                     size: 15, color: .secondary)
                        }
                    } else {
                        Button {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                                showAnswer = true
                            }
                        } label: {
                            Text("看解答").font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(PressableStyle())
                        .background(Theme.violet.opacity(0.12), in: Capsule())
                        .foregroundStyle(Theme.violet)
                    }
                }
                .mathCard()
                section(title: "易错提醒", icon: "exclamationmark.triangle",
                        lines: checkpoint.fivePart.pitfalls)
                practiceSection
            }
            .padding(16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(checkpoint.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                StarButton(isFavorite: store.favoriteCheckpoints.contains(checkpoint.id)) {
                    store.toggleCheckpointFavorite(checkpoint.id)
                }
            }
        }
    }

    /// 练习题：真题优先、原创次之、模拟最后；逐题标注来源，
    /// 提交作答后展开答案与解析（QuestionCard 内置揭晓）。
    @ViewBuilder
    private var practiceSection: some View {
        let ids = checkpoint.practiceExampleIds
        let shown = ids.prefix(6).compactMap {
            MathDataStore.questionsById[$0]
        }
        if !shown.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label("练习题 · 提交后展开答案",
                      systemImage: "checkmark.seal")
                    .font(.headline).foregroundStyle(Theme.violet)
                if !checkpoint.practiceSourceSummary.isEmpty {
                    Text(checkpoint.practiceSourceSummary)
                        .font(.caption).foregroundStyle(.secondary)
                }
                ForEach(shown) { question in
                    QuestionCard(question: question)
                }
                if ids.count > shown.count {
                    Text("本考点共 \(ids.count) 道练习题，已按真题优先展示前 "
                         + "\(shown.count) 道；其余在题库 Tab 搜「"
                         + checkpoint.name + "」继续练。")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func section(title: String, icon: String, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon).font(.headline).foregroundStyle(Theme.violet)
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                MathText(text: MathDataStore.display(line), size: 16)
            }
        }
        .mathCard()
    }
}
