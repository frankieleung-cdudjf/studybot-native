import SwiftUI

/// 考场视角全解析：每实验 ≥6 条「问题→具体回答→原理→易错点→变式」。
/// 数据契约：Resources/exam-analysis.json，{实验id: [条目]}；缺失不崩、整区隐藏。
struct ExamAnalysisItem: Decodable, Identifiable {
    var type: String
    var question: String
    var answer: String
    var principle: String
    var pitfall: String
    var variant: String
    var id: String { type + question }
}

enum ExamAnalysisStore {
    private static let table: [String: [ExamAnalysisItem]] = {
        guard let url = Bundle.main.url(forResource: "exam-analysis", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: [ExamAnalysisItem]].self, from: data)
        else { return [:] }
        return decoded
    }()

    static func items(for experimentId: String) -> [ExamAnalysisItem] {
        table[experimentId] ?? []
    }
}

struct ExamAnalysisSection: View {
    var experimentId: String
    @State private var expanded: Set<String> = []

    var body: some View {
        let items = ExamAnalysisStore.items(for: experimentId)
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label("考场视角全解析 · \(items.count) 问", systemImage: "graduationcap.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.teal)
                Text("先自己想，再点开看回答、原理与易错点。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                ForEach(items) { item in
                    itemCard(item)
                }
            }
            .chemCard()
        }
    }

    @ViewBuilder
    private func itemCard(_ item: ExamAnalysisItem) -> some View {
        let isOpen = expanded.contains(item.id)
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    if isOpen { expanded.remove(item.id) } else { expanded.insert(item.id) }
                }
            } label: {
                HStack(alignment: .top, spacing: 10) {
                    Text(item.type)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Theme.heroGradient, in: Capsule())
                    Text(item.question)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Image(systemName: isOpen ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.teal)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if isOpen {
                field("回答", item.answer)
                field("原理", item.principle)
                field("易错点", item.pitfall)
                field("变式", item.variant)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.teal.opacity(0.07),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func field(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.teal)
            ChemText(text: text, size: 15)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
