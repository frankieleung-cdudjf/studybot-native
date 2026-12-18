import SwiftUI

/// 题库 Tab：精选选择题演练，交卷前不显示答案，提交后判分+解析，
/// 答错自动进错题本（同 StudyBot 藏答案标准）。
struct QuestionsView: View {
    @State private var category = "全部"
    @State private var query = ""
    @EnvironmentObject private var store: DataStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }

    /// 题库数据源：math-data.json examples（扩充后 100+），
    /// 加载失败回退硬编码精选题（MathDataStore.questions 内部处理）
    private var allQuestions: [QuizQuestion] { MathDataStore.questions }

    private var categories: [String] {
        // 按数据首次出现序（即教材推进序），不用中文字典序乱排分类
        var seen: [String] = []
        for question in allQuestions where !seen.contains(question.category) {
            seen.append(question.category)
        }
        return ["全部"] + seen
    }

    private var filtered: [QuizQuestion] {
        let q = query.trimmingCharacters(in: .whitespaces)
        return allQuestions.filter {
            (category == "全部" || $0.category == category)
                && MathSearch.matches($0.searchText + " " + $0.stem + " "
                                      + $0.moduleTitle + " " + $0.category,
                                      query: q)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // AX 大字体三卡改纵向，防数字/标签横向挤压截断
                let statLayout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: 12))
                    : AnyLayout(HStackLayout(spacing: 12))
                statLayout {
                    statCard(title: "已答", value: "\(store.answeredCount)", gradient: 0)
                    statCard(title: "答对", value: "\(store.correctCount)", gradient: 5)
                    statCard(title: "错题本", value: "\(store.wrongQuestions.count)", gradient: 4)
                }
                CapsuleSearchField(placeholder: "搜题目：导数、隐零点、外接球",
                                   text: $query)
                ChipRow(options: categories, selection: $category)
                Text("共 \(filtered.count) 题 · 提交后才显示答案与解析")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if filtered.isEmpty {
                    EmptyStateView(icon: safeSymbolName("pencil.and.list.clipboard", fallback: "square.and.pencil"),
                                   title: "没有找到题目",
                                   message: "换个关键词或分类试试。")
                }
                LazyVGrid(columns: adaptiveColumns(
                              regular: isRegular, minimum: 480,
                              spacing: 14),
                          spacing: 14) {
                    ForEach(Array(filtered.enumerated()), id: \.element.id) { index, question in
                        QuestionCard(question: question)
                            .staggered(index)
                    }
                }
            }
            .padding(isRegular ? 24 : 16)
            .readableWidth(1240)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("题库")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: category)
    }

    private func statCard(title: String, value: String, gradient: Int) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.title2.bold()).foregroundStyle(.white)
            Text(title).font(.caption).foregroundStyle(.white.opacity(0.85))
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(Theme.tileGradient(gradient),
                    in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
    }
}

struct QuestionCard: View {
    var question: QuizQuestion
    @Environment(\.horizontalSizeClass) private var hSizeClass
    @State private var selected: Set<Int> = []
    private var isCorrect: Bool { selected == question.answerSet }
    @State private var submitted = false
    @EnvironmentObject private var store: DataStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                TagChip(text: question.category)
                if !question.moduleTitle.isEmpty {
                    TagChip(text: question.moduleTitle, tint: Theme.cyan)
                }
                if question.isMulti {
                    TagChip(text: "多选题 · 选全才得分", tint: Theme.violet)
                }
                if store.wrongQuestions.contains(question.id) {
                    TagChip(text: "错题本", tint: Theme.amber)
                }
            }
            MathText(text: question.stem, size: 17, weight: .medium)
            if !question.figureSvg.isEmpty {
                FigureSVGView(svg: question.figureSvg)
                    .frame(height: hSizeClass == .regular ? 260 : 190)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            if !question.sourceLabel.isEmpty {
                TagChip(text: question.sourceLabel, tint: Theme.mint)
            } else if !question.sourceKind.isEmpty {
                TagChip(text: question.sourceKind, tint: Theme.mint)
            }
            ForEach(Array(question.options.enumerated()), id: \.offset) { index, option in
                Button {
                    if !submitted {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.72)) {
                            if question.isMulti {
                                if selected.contains(index) {
                                    selected.remove(index)
                                } else {
                                    selected.insert(index)
                                }
                            } else {
                                selected = [index]
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 10) {
                        Text(optionLetter(index))
                            .font(.subheadline.weight(.bold))
                            .frame(width: 30, height: 30)
                            .background(optionBadgeColor(index), in: Circle())
                            .foregroundStyle(.white)
                        MathText(text: option, size: 16)
                        Spacer()
                        if submitted && question.answerSet.contains(index) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.mint)
                        } else if submitted && selected.contains(index) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(Color.red)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(optionBackground(index),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(selected.contains(index) ? Theme.violet : Theme.cardStroke,
                                lineWidth: selected.contains(index) ? 2 : 1))
                }
                .buttonStyle(PressableStyle(scale: 0.98))
                .disabled(submitted)
            }
            if submitted {
                VStack(alignment: .leading, spacing: 6) {
                    Text(isCorrect ? "答对了" : "答错了，已加入错题本")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(isCorrect ? Theme.mint : Color.red)
                    MathText(text: question.explanation, size: 15)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.violet.opacity(0.08),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        selected = []
                        submitted = false
                    }
                } label: {
                    Text("再练一次")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(PressableStyle())
                .background(Theme.violet.opacity(0.12), in: Capsule())
                .foregroundStyle(Theme.violet)
            } else {
                Button {
                    guard !selected.isEmpty else { return }
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                        submitted = true
                    }
                    store.recordAnswer(questionID: question.id,
                                       correct: isCorrect)
                } label: {
                    Text(question.isMulti ? "提交（多选选全才得分）" : "提交")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(selected.isEmpty
                                    ? AnyShapeStyle(Color.gray.opacity(0.5))
                                    : AnyShapeStyle(Theme.heroGradient),
                                    in: Capsule())
                }
                .buttonStyle(PressableStyle())
                .disabled(selected.isEmpty)
            }
        }
        .mathCard()
    }

    /// 选项字母（选项数超过 4 也不越界崩溃）
    private func optionLetter(_ index: Int) -> String {
        guard index >= 0, index < 26,
              let scalar = UnicodeScalar(65 + index) else {
            return "\(index + 1)"
        }
        return String(Character(scalar))
    }

    private func optionBadgeColor(_ index: Int) -> Color {
        if submitted && question.answerSet.contains(index) { return Theme.mint }
        if submitted && selected.contains(index) { return Color.red }
        return selected.contains(index) ? Theme.violet : Color.gray.opacity(0.55)
    }

    private func optionBackground(_ index: Int) -> Color {
        if submitted && question.answerSet.contains(index) { return Theme.mint.opacity(0.12) }
        if submitted && selected.contains(index) { return Color.red.opacity(0.10) }
        return selected.contains(index) ? Theme.violet.opacity(0.10) : Theme.card
    }
}
