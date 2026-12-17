import SwiftUI

/// 考点 Tab：考点地图（册→章→考点三级聚合 + 搜索）/ 公式库 双段切换
struct CheckpointsView: View {
    @State private var segment = "考点地图"
    @State private var query = ""
    @State private var expandedBooks: Set<String> = ["必修一"]
    @EnvironmentObject private var store: DataStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ChipRow(options: ["考点地图", "公式库"], selection: $segment)
                CapsuleSearchField(
                    placeholder: segment == "考点地图" ? "搜考点：外接球 / 隐零点" : "搜公式：弦长 / 辅助角",
                    text: $query)
                if segment == "考点地图" {
                    checkpointList
                } else {
                    formulaList
                }
            }
            .padding(16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("考点")
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: segment)
    }

    @ViewBuilder
    private var checkpointList: some View {
        if !query.trimmingCharacters(in: .whitespaces).isEmpty {
            let results = ContentData.searchCheckpoints(query)
            if results.isEmpty {
                EmptyStateView(icon: "map", title: "没有找到考点",
                               message: "换个关键词试试。")
            } else {
                VStack(spacing: 10) {
                    ForEach(results) { cp in
                        NavigationLink(value: cp) { checkpointRow(cp) }
                            .buttonStyle(PressableStyle())
                    }
                }
            }
        } else {
            VStack(spacing: 12) {
                ForEach(ContentData.books, id: \.self) { book in
                    let items = ContentData.checkpoints(book: book)
                    VStack(alignment: .leading, spacing: 10) {
                        Button {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                                if expandedBooks.contains(book) {
                                    expandedBooks.remove(book)
                                } else {
                                    expandedBooks.insert(book)
                                }
                            }
                        } label: {
                            HStack {
                                Text(book).font(.headline)
                                TagChip(text: "\(items.count) 个考点")
                                Spacer()
                                Image(systemName: expandedBooks.contains(book)
                                      ? "chevron.up" : "chevron.down")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if expandedBooks.contains(book) {
                            ForEach(items) { cp in
                                NavigationLink(value: cp) { checkpointRow(cp) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                    .mathCard()
                }
            }
        }
    }

    private func checkpointRow(_ cp: Checkpoint) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(cp.title).font(.subheadline.weight(.semibold))
                Text("\(cp.book) · \(cp.chapter)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if store.favoriteCheckpoints.contains(cp.id) {
                Image(systemName: "star.fill").font(.caption).foregroundStyle(Theme.amber)
            }
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.violet.opacity(0.07),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @ViewBuilder
    private var formulaList: some View {
        let q = query.trimmingCharacters(in: .whitespaces)
        let items = ContentData.formulas.filter {
            q.isEmpty || $0.name.contains(q) || $0.category.contains(q)
        }
        if items.isEmpty {
            EmptyStateView(icon: "function", title: "没有找到公式",
                           message: "换个关键词试试。")
        } else {
            LazyVStack(spacing: 12) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    HStack(alignment: .top, spacing: 10) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Text(item.name).font(.headline)
                                TagChip(text: item.category)
                            }
                            MathText(text: item.formula, size: 17)
                            MathText(text: item.note, size: 14, color: .secondary)
                        }
                        Spacer()
                        StarButton(isFavorite: store.favoriteFormulas.contains(item.id)) {
                            store.toggleFormulaFavorite(item.id)
                        }
                    }
                    .mathCard()
                    .staggered(index)
                }
            }
        }
    }
}

/// 考点详情：五段式（核心结论/推导/图示模型/例题/易错提醒）
struct CheckpointDetailView: View {
    var checkpoint: Checkpoint
    @State private var showAnswer = false
    @EnvironmentObject private var store: DataStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    TagChip(text: checkpoint.book)
                    TagChip(text: checkpoint.chapter, tint: Theme.cyan)
                }
                DetailSection(title: "核心结论", icon: "target", text: checkpoint.core)
                DetailSection(title: "推导过程", icon: "list.number",
                              text: checkpoint.derivation)
                if let modelID = checkpoint.modelID,
                   let model = Catalog.model(id: modelID) {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("形象图示", systemImage: "cube.transparent")
                            .font(.headline)
                            .foregroundStyle(Theme.violet)
                        NavigationLink(value: model) {
                            ModelCard(model: model,
                                      isFavorite: store.favoriteModels.contains(model.id))
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Label("对应例题", systemImage: "pencil.and.list.clipboard")
                        .font(.headline)
                        .foregroundStyle(Theme.violet)
                    MathText(text: checkpoint.example, size: 17)
                    if showAnswer {
                        Divider()
                        MathText(text: checkpoint.exampleAnswer, size: 16,
                                 color: Theme.mint)
                    } else {
                        Button {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                                showAnswer = true
                            }
                        } label: {
                            Text("看解答")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(PressableStyle())
                        .background(Theme.violet.opacity(0.12), in: Capsule())
                        .foregroundStyle(Theme.violet)
                    }
                }
                .mathCard()
                DetailSection(title: "易错提醒", icon: "exclamationmark.triangle",
                              text: checkpoint.pitfall)
            }
            .padding(16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(checkpoint.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                StarButton(isFavorite: store.favoriteCheckpoints.contains(checkpoint.id)) {
                    store.toggleCheckpointFavorite(checkpoint.id)
                }
            }
        }
    }
}
