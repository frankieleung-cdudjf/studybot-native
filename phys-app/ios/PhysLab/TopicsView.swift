import SwiftUI

/// 考点 Tab：册（必修1/2/3 + 选必1/2/3）→ 章 → 考点逐级展开，
/// 避免长列表下拉太久太乱（与复习系统界面规范一致）。
/// 顶部附公式库/常数表/计算工具入口。
struct TopicsView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }

    @State private var expandedBooks: Set<String> = []
    @State private var expandedChapters: Set<String> = []
    @State private var query = ""

    private var searchHits: [Checkpoint] {
        guard !query.isEmpty else { return [] }
        return store.data.allCheckpoints.filter {
            $0.title.localizedCaseInsensitiveContains(query)
                || $0.core.localizedCaseInsensitiveContains(query)
                || $0.tags.contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                toolEntries
                if !query.isEmpty {
                    SectionHeader(title: "考点搜索结果", subtitle: "共 \(searchHits.count) 个考点")
                    if searchHits.isEmpty {
                        EmptyStateView(icon: "magnifyingglass",
                                       title: "没有找到考点",
                                       message: "换个关键词试试，或从下方册目录逐级查找。")
                    } else {
                        LazyVGrid(columns: PhysLayout.columns(regular: isRegular,
                                                              minimum: 360),
                                  spacing: 12) {
                        ForEach(searchHits) { cp in
                            NavigationLink(value: cp) { CheckpointRow(checkpoint: cp) }
                                .buttonStyle(PressableStyle())
                        }
                        }
                    }
                } else {
                    ForEach(Array(store.data.books.enumerated()), id: \.element.id) { i, book in
                        bookCard(book, index: i)
                    }
                }
            }
            .adaptivePage(regularMax: 1100)
            .padding(.vertical, 16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("考点")
        .searchable(text: $query, prompt: "搜索考点，如：单摆、变轨、电动势")
        .onAppear {
            if expandedBooks.isEmpty, let first = store.data.books.first {
                expandedBooks.insert(first.id)
                if let ch = first.chapters.first { expandedChapters.insert(ch.id) }
            }
        }
    }

    private var toolEntries: some View {
        LazyVGrid(columns: isRegular
                    ? [GridItem(.adaptive(minimum: 240, maximum: 380), spacing: 12)]
                    : Array(repeating: GridItem(.flexible(), spacing: 12), count: 3),
                  spacing: 12) {
            NavigationLink { FormulasView() } label: {
                toolTile(icon: "function", title: "公式库",
                         subtitle: "\(store.data.formulas.count) 条公式", index: 0)
            }
            NavigationLink { ConstantsView() } label: {
                toolTile(icon: "number.square.fill", title: "常数表",
                         subtitle: "\(store.data.constants.count) 个常数", index: 1)
            }
            NavigationLink { CalculatorToolsView() } label: {
                toolTile(icon: "calculator.fill", title: "计算工具",
                         subtitle: "纸带/卫星/有效值…", index: 3)
            }
        }
        .buttonStyle(PressableStyle())
    }

    private func toolTile(icon: String, title: String, subtitle: String,
                          index: Int) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).font(.title3.weight(.semibold))
            Text(title).font(.subheadline.weight(.semibold))
            Text(subtitle).font(.caption2).opacity(0.85)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, minHeight: 44)
        .padding(.vertical, 14)
        .background(Theme.tileGradient(index),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func bookCard(_ book: PhysBook, index: Int) -> some View {
        let expanded = expandedBooks.contains(book.id)
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                    if expanded { expandedBooks.remove(book.id) }
                    else { expandedBooks.insert(book.id) }
                }
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Theme.tileGradient(index))
                            .frame(width: 48, height: 48)
                        Image(systemName: "book.fill")
                            .foregroundStyle(.white)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(book.title)
                            .font(.headline).foregroundStyle(Color.primary)
                        Text(book.subtitle.isEmpty
                             ? "\(book.chapters.count) 章 · \(book.checkpointCount) 个考点"
                             : "\(book.subtitle) · \(book.chapters.count) 章 · \(book.checkpointCount) 个考点")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            if expanded {
                Divider().padding(.horizontal, 14)
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(book.chapters) { chapter in
                        chapterSection(chapter)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
        }
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner,
                                                     style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
            .stroke(Theme.cardStroke, lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 10, x: 0, y: 4)
        .staggered(index)
    }

    private func chapterSection(_ chapter: PhysChapter) -> some View {
        let expanded = expandedChapters.contains(chapter.id)
        return VStack(alignment: .leading, spacing: 4) {
            Button {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                    if expanded { expandedChapters.remove(chapter.id) }
                    else { expandedChapters.insert(chapter.id) }
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: expanded ? "folder.fill" : "folder")
                        .foregroundStyle(Theme.accent)
                    Text(chapter.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.primary)
                    Text("\(chapter.checkpoints.count) 个考点")
                        .font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 8)
                .frame(minHeight: 44)
                .background(Theme.cardMuted,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            if expanded {
                LazyVGrid(columns: PhysLayout.columns(regular: isRegular, minimum: 360),
                          alignment: .leading, spacing: 4) {
                ForEach(chapter.checkpoints) { cp in
                    NavigationLink(value: cp) {
                        HStack(spacing: 10) {
                            Circle().fill(Theme.accent).frame(width: 7, height: 7)
                            Text(cp.title)
                                .font(.subheadline)
                                .foregroundStyle(Color.primary)
                                .lineLimit(1)
                            Spacer()
                            if store.viewed.contains(cp.favoriteKey) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.caption).foregroundStyle(Color.green)
                            }
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                }
                }
            }
        }
    }
}

/// 考点行卡片（搜索结果/收藏共用）
struct CheckpointRow: View {
    var checkpoint: Checkpoint
    @EnvironmentObject private var store: DataStore

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.tileGradient(6))
                    .frame(width: 56, height: 56)
                Image(systemName: "target")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(checkpoint.title)
                        .font(.headline).foregroundStyle(Color.primary).lineLimit(1)
                    if store.isFavorite(checkpoint.favoriteKey) {
                        Image(systemName: "star.fill")
                            .font(.caption).foregroundStyle(Theme.amber)
                    }
                }
                PhysRichText(checkpoint.core, fontSize: 15, color: .secondary, maxLines: 2)
                HStack(spacing: 6) {
                    if !checkpoint.bookTitle.isEmpty {
                        TagPill(text: checkpoint.bookTitle, color: Theme.accent)
                    }
                    if !checkpoint.chapterTitle.isEmpty {
                        TagPill(text: checkpoint.chapterTitle, color: Color.secondary)
                    }
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .physCard(padding: 14)
    }
}

/// 考点详情五段式：核心结论 / 推导过程 / 公式 / 例题 / 易错提醒。
struct CheckpointDetailView: View {
    var checkpoint: Checkpoint
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }


    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        if !checkpoint.bookTitle.isEmpty {
                            TagPill(text: checkpoint.bookTitle, color: Theme.accent)
                        }
                        if !checkpoint.chapterTitle.isEmpty {
                            TagPill(text: checkpoint.chapterTitle, color: Color.secondary)
                        }
                        ForEach(checkpoint.tags.prefix(2), id: \.self) { tag in
                            TagPill(text: tag, color: Theme.amber)
                        }
                    }
                    }
                    Text(checkpoint.title).font(.title2.weight(.bold))
                }
                section(number: "一", title: "核心结论", color: Theme.accent) {
                    PhysRichText(checkpoint.core.isEmpty ? "本考点以概念辨析为主，结合下方公式理解。" : checkpoint.core, fontSize: 17)
                }
                section(number: "二", title: "推导过程",
                        color: Color(red: 0.05, green: 0.62, blue: 0.75)) {
                    PhysRichText(checkpoint.derivation.isEmpty
                         ? "推导见核心结论与下方公式。" : checkpoint.derivation,
                         fontSize: 17)
                }
                section(number: "三", title: "公式",
                        color: Color(red: 0.45, green: 0.28, blue: 0.95)) {
                    if checkpoint.formulas.isEmpty {
                        Text("本考点以概念辨析为主，无核心公式。")
                            .font(.subheadline).foregroundStyle(.secondary)
                    } else {
                        LazyVGrid(columns: PhysLayout.columns(regular: isRegular,
                                                              minimum: 320),
                                  spacing: 10) {
                            ForEach(checkpoint.formulas, id: \.self) { f in
                                PhysFormulaText(expression: f, fontSize: 19)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Theme.cardMuted,
                                                in: RoundedRectangle(cornerRadius: 12,
                                                                     style: .continuous))
                            }
                        }
                    }
                }
                section(number: "四", title: "例题",
                        color: Color(red: 0.15, green: 0.72, blue: 0.40)) {
                    VStack(alignment: .leading, spacing: 8) {
                        if !checkpoint.exampleNote.isEmpty {
                            PhysRichText(checkpoint.exampleNote, fontSize: 15)
                        }
                        Text("下方例题点选作答，提交后揭晓解析。")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                PhysExampleSectionView(
                    topic: checkpoint.title + checkpoint.chapterTitle,
                    exampleIds: checkpoint.exampleIds)
                section(number: "五", title: "易错提醒", color: Theme.amber) {
                    if checkpoint.pitfalls.isEmpty {
                        Text("暂无易错记录，做题后把错因记到错题本。")
                            .font(.subheadline).foregroundStyle(.secondary)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(Array(checkpoint.pitfalls.enumerated()),
                                    id: \.offset) { _, item in
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .font(.caption).foregroundStyle(Theme.amber)
                                        .padding(.top, 3)
                                    PhysRichText(item, fontSize: 15)
                                    Spacer(minLength: 0)
                                }
                            }
                        }
                    }
                }
            }
            .adaptivePage(regularMax: 980)
            .padding(.vertical, 16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(checkpoint.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                FavoriteButton(isFavorite: store.isFavorite(checkpoint.favoriteKey)) {
                    store.toggleFavorite(checkpoint.favoriteKey)
                }
            }
        }
        .onAppear { store.markViewed(checkpoint.favoriteKey) }
    }

    private func section<Content: View>(number: String, title: String,
                                        color: Color,
                                        @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(number)
                    .font(.caption.weight(.bold)).foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(color, in: Circle())
                Text(title).font(.headline)
            }
            content()
        }
        .physCard()
    }
}
