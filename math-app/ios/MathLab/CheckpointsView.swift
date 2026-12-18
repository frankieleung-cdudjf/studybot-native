import SwiftUI

/// 考点 Tab（线D内容）：463 二级考点五段式逐个计数 / 公式库 / 考场解析 / 计算工具 / 全局搜索
/// 册到章到模块到子考点逐级聚合，默认收起；搜索即时筛选直达子考点。
struct CheckpointsView: View {
    @State private var segment = "考点地图"
    @State private var query = ""
    @State private var expandedBooks: Set<String> = []
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }

    /// 册序规范（线A整改）：绝不能用中文字符串 sorted()——字典序会把
    /// 「选择性必修第三册」排到「第二册」前面（三 < 二）。按教材顺序
    /// 显式排：必修一、二册 → 选择性必修一、二、三册；数据里出现
    /// 规范外册名时按首次出现顺序排在规范册之后，不丢不乱。
    static let bookOrder = ["必修第一册", "必修第二册",
                            "选择性必修第一册", "选择性必修第二册",
                            "选择性必修第三册"]
    static func bookRank(_ book: String) -> Int {
        bookOrder.firstIndex(of: book) ?? bookOrder.count
    }
    /// 章序同理：「第十章」字典序会跑到「第二章」前面，显式排。
    static let chapterOrder = ["第一章", "第二章", "第三章", "第四章",
                               "第五章", "第六章", "第七章", "第八章",
                               "第九章", "第十章"]
    static func chapterRank(_ chapter: String) -> Int {
        chapterOrder.firstIndex(of: chapter) ?? chapterOrder.count
    }

    /// 实际出现的册，按规范册序（未知册按首次出现序殿后）
    private var orderedBooks: [String] {
        var seen: [String] = []
        for module in MathContentStore.modules where !seen.contains(module.book) {
            seen.append(module.book)
        }
        return seen.enumerated()
            .sorted { (Self.bookRank($0.element), $0.offset)
                    < (Self.bookRank($1.element), $1.offset) }
            .map { $0.element }
    }

    /// 某册模块：章序优先，同章保持数据原序（稳定排序）
    private func orderedModules(book: String) -> [ContentModule] {
        MathContentStore.modules.enumerated()
            .filter { $0.element.book == book }
            .sorted { (Self.chapterRank($0.element.chapter), $0.offset)
                    < (Self.chapterRank($1.element.chapter), $1.offset) }
            .map { $0.element }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ChipRow(options: ["考点地图", "思维导图", "公式库", "考场解析", "计算工具", "全局搜索"],
                        selection: $segment)
                if segment == "考点地图" {
                    CapsuleSearchField(placeholder: "搜考点：外接球、隐零点、二面角", text: $query)
                    checkpointList
                } else if segment == "思维导图" {
                    NavigationLink { MindMapHomeView() } label: {
                        entryRow(icon: "point.3.connected.trianglepath.dotted",
                                 title: "思维导图",
                                 subtitle: "册 → 章 → 节 → 考点多选 · 大括号式/树状式 · 导出 PDF/图片")
                    }
                    .buttonStyle(PressableStyle())
                } else if segment == "公式库" {
                    CapsuleSearchField(placeholder: "搜公式：弦长、辅助角、裂项", text: $query)
                    formulaList
                } else if segment == "考场解析" {
                    NavigationLink { ExamAnalysisView() } label: {
                        entryRow(icon: "target", title: "考场解析",
                                 subtitle: "\(MathContentStore.examAnalysis.count) 条 · 问法、回答、原理、易错、变式")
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
                                 subtitle: "共 \(MathContentStore.searchIndex.count) 条 · 输入关键词直达")
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(isRegular ? 24 : 16)
            .readableWidth(1240)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("考点")
        .navigationBarTitleDisplayMode(.inline)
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
            let results = MathContentStore.subPoints.enumerated()
                .filter {
                    MathSearch.matches($0.element.name + " "
                                       + $0.element.keywords + " "
                                       + $0.element.moduleName, query: q)
                }
                .sorted { (Self.bookRank($0.element.book),
                           Self.chapterRank($0.element.chapter), $0.offset)
                        < (Self.bookRank($1.element.book),
                           Self.chapterRank($1.element.chapter), $1.offset) }
                .map { $0.element }
            if results.isEmpty {
                EmptyStateView(icon: "map", title: "没有找到考点", message: "换个关键词试试。")
            } else {
                Text("共 \(results.count) 个二级考点").font(.caption).foregroundStyle(.secondary)
                LazyVGrid(columns: adaptiveColumns(
                              regular: isRegular, minimum: 360,
                              spacing: 10),
                          spacing: 10) {
                    ForEach(results) { sp in
                        NavigationLink(value: sp) { subPointRow(sp) }
                            .buttonStyle(PressableStyle())
                    }
                }
            }
        } else {
            Text("五册 \(MathContentStore.modules.count) 个模块 · \(MathContentStore.subPoints.count) 个二级考点，核心结论、推导、图示、例题、易错逐个齐全")
                .font(.caption).foregroundStyle(.secondary)
            ForEach(orderedBooks, id: \.self) { book in
                let mods = orderedModules(book: book)
                VStack(alignment: .leading, spacing: 10) {
                    Button {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                            if expandedBooks.contains(book) { expandedBooks.remove(book) }
                            else { expandedBooks.insert(book) }
                        }
                    } label: {
                        HStack {
                            Text(book).font(.headline)
                                .fixedSize(horizontal: false, vertical: true)
                            TagChip(text: "\(mods.reduce(0) { $0 + $1.subPoints.count }) 个考点")
                                .fixedSize()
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
                                LazyVGrid(columns: adaptiveColumns(
                                              regular: isRegular,
                                              minimum: 340, spacing: 10),
                                          spacing: 10) {
                                    ForEach(mod.subPoints) { sp in
                                        NavigationLink(value: sp) { subPointRow(sp) }
                                            .buttonStyle(PressableStyle())
                                    }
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
            Text("共 \(items.count) 条公式 · 含适用条件与易错提醒")
                .font(.caption).foregroundStyle(.secondary)
            LazyVGrid(columns: adaptiveColumns(
                          regular: isRegular, minimum: 420),
                      spacing: 12) {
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
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        TagChip(text: checkpoint.book)
                        TagChip(text: checkpoint.chapter, tint: Theme.cyan)
                        TagChip(text: checkpoint.moduleName, tint: Theme.amber)
                    }
                    .padding(.vertical, 2)
                }
                .scrollClipDisabledCompat()
                section(title: "详细讲解 · 核心结论", icon: "target",
                        lines: checkpoint.fivePart.core)
                section(title: "详细讲解 · 推导过程", icon: "list.number",
                        lines: checkpoint.fivePart.derivation)
                VStack(alignment: .leading, spacing: 10) {
                    Label("形象图示", systemImage: "photo.on.rectangle.angled")
                        .font(.headline).foregroundStyle(Theme.violet)
                    if !checkpoint.fivePart.diagram.svg.isEmpty {
                        FigureSVGView(svg: checkpoint.fivePart.diagram.svg)
                            .frame(height: isRegular ? 320 : 190)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    MathText(text: MathDataStore.display(checkpoint.fivePart.diagram.caption),
                             size: 15, color: .secondary)
                }
                .mathCard()
                VStack(alignment: .leading, spacing: 10) {
                    Label("例题主导 · 原创讲解例题",
                          systemImage: safeSymbolName("pencil.and.list.clipboard", fallback: "square.and.pencil"))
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
            .padding(isRegular ? 24 : 16)
            .readableWidth(920)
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
