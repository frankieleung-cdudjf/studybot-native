import SwiftUI

/// 知识点：册（必修一/二、选必一/二/三）→ 章 → 考点 三级展开，可搜索考点。
struct KnowledgeView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query = ""
    @State private var expandedBooks: Set<String> = []
    @State private var expandedChapters: Set<String> = []

    private let bookOrder = ["必修第一册", "必修第二册", "选择性必修第一册",
                             "选择性必修第二册", "选择性必修第三册",
                             "必修一", "必修二", "选必一", "选必二", "选必三"]

    private var books: [(book: String, chapters: [KnowledgeChapter])] {
        var grouped: [String: [KnowledgeChapter]] = [:]
        var order: [String] = []
        for chapter in store.data.knowledge {
            if grouped[chapter.book] == nil { order.append(chapter.book) }
            grouped[chapter.book, default: []].append(chapter)
        }
        let sorted = order.sorted { a, b in
            let ia = bookOrder.firstIndex(of: a) ?? Int.max
            let ib = bookOrder.firstIndex(of: b) ?? Int.max
            return ia == ib ? order.firstIndex(of: a)! < order.firstIndex(of: b)! : ia < ib
        }
        return sorted.map { ($0, grouped[$0] ?? []) }
    }

    private var searchResults: [(book: String, chapter: String, point: KnowledgePoint)] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return [] }
        var results: [(String, String, KnowledgePoint)] = []
        for chapter in store.data.knowledge {
            for point in chapter.points
            where DataStore.matches(query, in: [point.name, point.summary]
                                    + point.keyPoints + [chapter.chapter, chapter.book]) {
                results.append((chapter.book, chapter.chapter, point))
            }
        }
        return results
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                CapsuleSearchField(placeholder: "搜考点，如 氧化还原、化学平衡", text: $query)

                if store.data.knowledge.isEmpty {
                    EmptyStateView(
                        icon: chemSymbol("book.pages"),
                        title: "知识点数据待载入",
                        message: "数据文件就绪后，这里按必修、选必分册展开全部考点。")
                } else if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                    searchSection
                } else {
                    ForEach(Array(books.enumerated()), id: \.offset) { index, entry in
                        bookCard(entry.book, chapters: entry.chapters, index: index)
                            .staggered(index)
                    }
                }
            }
            .readableContentWidth()
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("知识点手册")
        .navigationDestination(for: KnowledgePoint.self) { point in
            KnowledgePointDetailView(point: point)
        }
    }

    // MARK: 搜索结果

    @ViewBuilder
    private var searchSection: some View {
        Text("找到 \(searchResults.count) 个考点")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
        if searchResults.isEmpty {
            EmptyStateView(icon: "magnifyingglass",
                           title: "没有找到匹配的考点",
                           message: "换个关键词试试，如「电离」「原电池」。")
        } else {
            ForEach(Array(searchResults.enumerated()), id: \.offset) { index, result in
                NavigationLink(value: result.point) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(result.point.name)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("\(result.book) · \(result.chapter)")
                            .font(.footnote)
                            .foregroundStyle(Theme.teal)
                        if !result.point.summary.isEmpty {
                            Text(result.point.summary)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }
                    .chemCard()
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle())
                .staggered(index)
            }
        }
    }

    // MARK: 三级展开

    private func bookCard(_ book: String, chapters: [KnowledgeChapter], index: Int) -> some View {
        let expanded = expandedBooks.contains(book)
        let pointCount = chapters.reduce(0) { $0 + $1.points.count }
        return VStack(spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                    if expanded { expandedBooks.remove(book) }
                    else { expandedBooks.insert(book) }
                }
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "book.fill")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(Theme.tileGradient(index),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(book).font(.headline).foregroundStyle(.primary)
                        Text("\(chapters.count) 章 · \(pointCount) 个考点")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.teal)
                        .rotationEffect(.degrees(expanded ? 180 : 0))
                        .frame(width: 44, height: 44)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.98))

            if expanded {
                VStack(spacing: 10) {
                    ForEach(chapters) { chapter in
                        chapterSection(chapter)
                    }
                }
                .padding(.top, 12)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .chemCard()
    }

    private func chapterSection(_ chapter: KnowledgeChapter) -> some View {
        let expanded = expandedChapters.contains(chapter.id)
        return VStack(spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                    if expanded { expandedChapters.remove(chapter.id) }
                    else { expandedChapters.insert(chapter.id) }
                }
            } label: {
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Theme.heroGradient)
                        .frame(width: 5, height: 24)
                    Text(chapter.chapter)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Text("\(chapter.points.count)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.teal)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Theme.teal.opacity(0.12), in: Capsule())
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(expanded ? 180 : 0))
                        .frame(width: 32, height: 44)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.98))

            if expanded {
                VStack(spacing: 8) {
                    ForEach(chapter.points) { point in
                        NavigationLink(value: point) {
                            HStack(spacing: 10) {
                                Image(systemName: "target")
                                    .font(.footnote)
                                    .foregroundStyle(Theme.teal)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(point.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.leading)
                                        .fixedSize(horizontal: false, vertical: true)
                                    if !point.summary.isEmpty {
                                        Text(point.summary)
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 12)
                            .frame(minHeight: 52)
                            .background(Theme.background,
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressableStyle(scale: 0.97))
                    }
                }
                .padding(.top, 8)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

struct KnowledgePointDetailView: View {
    var point: KnowledgePoint
    var book: String = ""
    var chapter: String = ""

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: "target")
                        .font(.system(size: 28))
                        .foregroundStyle(.white.opacity(0.9))
                    Text(point.name)
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    if !book.isEmpty || !chapter.isEmpty {
                        Text([book, chapter].filter { !$0.isEmpty }
                                .joined(separator: " · "))
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.88))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient,
                            in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .shadow(color: Theme.teal.opacity(0.35), radius: 16, x: 0, y: 8)
                .staggered(0)

                DetailSection(title: "考点概览", icon: chemSymbol("text.book.closed"),
                              text: point.summary).staggered(1)
                BulletSection(title: "核心要点", icon: "star",
                              items: point.keyPoints).staggered(2)

                if point.summary.isEmpty && point.keyPoints.isEmpty {
                    EmptyStateView(icon: "doc.text",
                                   title: "这个考点暂无概览",
                                   message: "可先通过下方匹配例题练习这个考点。")
                }

                QuestionSectionView(
                    subtitle: "按考点「\(point.name)」匹配 · 选择题点选后提交判分，解答题分步展开",
                    questions: QuestionStore.shared.forCheckpoint(
                        name: point.name, chapter: chapter),
                    generalFallback: QuestionStore.shared.general())
                    .staggered(3)
            }
            .readableContentWidth()
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("考点详情")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { ProgressStore.shared.markViewedCheckpoint(point.name) }
    }
}
