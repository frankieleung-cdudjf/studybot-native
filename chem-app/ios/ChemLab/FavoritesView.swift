import SwiftUI

struct FavoritesView: View {
    @EnvironmentObject private var store: DataStore
    @State private var kind = "化合物"
    @State private var query = ""

    private let kinds = ["化合物", "实验", "方程式", "公式"]

    private var compounds: [Compound] {
        store.data.compounds.filter {
            store.favCompounds.contains($0.id)
                && DataStore.matches(query, in: [$0.name, $0.formula, $0.english, $0.category])
        }
    }
    private var experiments: [Experiment] {
        store.data.experiments.filter {
            store.favExperiments.contains($0.id)
                && DataStore.matches(query, in: [$0.name, $0.category, $0.purpose])
        }
    }
    private var reactions: [Reaction] {
        store.data.reactions.filter {
            store.favReactions.contains($0.id)
                && DataStore.matches(query, in: [$0.equation, $0.description, $0.type])
        }
    }
    private var formulas: [ChemFormula] {
        store.data.formulas.filter {
            store.favFormulas.contains($0.id)
                && DataStore.matches(query, in: [$0.name, $0.category, $0.expression])
        }
    }
    private var currentCount: Int {
        switch kind {
        case "实验": return experiments.count
        case "方程式": return reactions.count
        case "公式": return formulas.count
        default: return compounds.count
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                header.staggered(0)
                CapsuleSearchField(placeholder: "在收藏中搜索", text: $query)
                ChipRow(options: kinds, selection: $kind)
                Text(query.isEmpty ? "「\(kind)」共 \(currentCount) 条"
                                   : "「\(kind)」找到 \(currentCount) 条")
                    .font(.footnote).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                switch kind {
                case "实验": experimentList
                case "方程式": reactionList
                case "公式": formulaList
                default: compoundList
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: kind)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("我的收藏")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "star.fill")
                .font(.title2)
                .foregroundStyle(.white)
                .frame(width: 54, height: 54)
                .background(Theme.tileGradient(3),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text("共收藏 \(store.favoriteCount) 条")
                    .font(.headline)
                Text("点星标即可收藏或取消，重启 App 不会丢。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .chemCard()
    }

    @ViewBuilder
    private var compoundList: some View {
        if compounds.isEmpty {
            EmptyStateView(icon: "flask",
                           title: query.isEmpty ? "还没有收藏化合物" : "收藏中没有匹配的化合物",
                           message: "在化合物列表或详情页点右上角的星标，就会收藏到这里。")
        } else {
            ForEach(Array(compounds.enumerated()), id: \.element.id) { index, item in
                NavigationLink(value: item) { CompoundRow(item: item) }
                    .buttonStyle(PressableStyle())
                    .staggered(index)
            }
        }
    }

    @ViewBuilder
    private var experimentList: some View {
        if experiments.isEmpty {
            EmptyStateView(icon: "testtube.2",
                           title: query.isEmpty ? "还没有收藏实验" : "收藏中没有匹配的实验",
                           message: "在实验列表或详情页点星标，就会收藏到这里。")
        } else {
            ForEach(Array(experiments.enumerated()), id: \.element.id) { index, item in
                NavigationLink(value: item) { ExperimentRow(item: item) }
                    .buttonStyle(PressableStyle())
                    .staggered(index)
            }
        }
    }

    @ViewBuilder
    private var reactionList: some View {
        if reactions.isEmpty {
            EmptyStateView(icon: "arrow.left.arrow.right",
                           title: query.isEmpty ? "还没有收藏方程式" : "收藏中没有匹配的方程式",
                           message: "在方程式卡片上点星标，就会收藏到这里。")
        } else {
            ForEach(Array(reactions.enumerated()), id: \.element.id) { index, item in
                ReactionCard(item: item).staggered(index)
            }
        }
    }

    @ViewBuilder
    private var formulaList: some View {
        if formulas.isEmpty {
            EmptyStateView(icon: "function",
                           title: query.isEmpty ? "还没有收藏公式" : "收藏中没有匹配的公式",
                           message: "在公式卡片上点星标，就会收藏到这里。")
        } else {
            ForEach(Array(formulas.enumerated()), id: \.element.id) { index, item in
                FormulaCard(item: item).staggered(index)
            }
        }
    }
}
