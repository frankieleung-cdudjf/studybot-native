import SwiftUI

/// 全局搜索：实验 / 模型 / 考点 / 公式 / 常数分组直达。
struct GlobalSearchView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }

    @State private var query = ""

    private let hotWords = ["单摆", "电动势", "复合场", "变轨", "圆周",
                            "洛伦兹力", "交流电", "干涉", "动量守恒", "折射率"]

    private var results: DataStore.SearchResults { store.search(query) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "热门搜索", subtitle: "点一个关键词直达相关内容")
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: isRegular ? 128 : 92,
                                                               maximum: isRegular ? 180 : 140),
                                                     spacing: 10)],
                                  alignment: .leading, spacing: 10) {
                            ForEach(hotWords, id: \.self) { word in
                                Button { query = word } label: {
                                    Text(word)
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.accent)
                                        .frame(maxWidth: .infinity, minHeight: 44)
                                        .background(Theme.accent.opacity(0.12), in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .physCard()
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "重点专区直达")
                        LazyVGrid(columns: PhysLayout.columns(regular: isRegular, minimum: 420),
                                  alignment: .leading, spacing: 12) {
                        ForEach(FocusZones.all) { zone in
                            NavigationLink { FocusZoneDetailView(zone: zone) } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: zone.icon)
                                        .foregroundStyle(.white)
                                        .frame(width: 42, height: 42)
                                        .background(Theme.tileGradient(zone.gradientIndex),
                                                    in: RoundedRectangle(cornerRadius: 12,
                                                                         style: .continuous))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(zone.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(Color.primary)
                                        Text(zone.subtitle)
                                            .font(.caption).foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        }
                    }
                    .physCard()
                } else if results.isEmpty {
                    EmptyStateView(icon: "magnifyingglass",
                                   title: "没有找到「\(query)」",
                                   message: "试试更短的关键词，如「单摆」「电动势」「变轨」。")
                } else {
                    Text("共找到 \(results.total) 项")
                        .font(.caption).foregroundStyle(.secondary)
                    if !results.experiments.isEmpty {
                        group(title: "实验", count: results.experiments.count) {
                            ForEach(results.experiments) { e in
                                NavigationLink(value: e) { ExperimentRow(experiment: e) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                    if !results.models.isEmpty {
                        group(title: "模型", count: results.models.count) {
                            ForEach(results.models) { m in
                                NavigationLink(value: m) { ModelRow(model: m) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                    if !results.checkpoints.isEmpty {
                        group(title: "考点", count: results.checkpoints.count) {
                            ForEach(results.checkpoints) { cp in
                                NavigationLink(value: cp) { CheckpointRow(checkpoint: cp) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                    if !results.formulas.isEmpty {
                        group(title: "公式", count: results.formulas.count) {
                            ForEach(results.formulas) { f in
                                NavigationLink(value: f) { FormulaRow(formula: f) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                    if !results.constants.isEmpty {
                        group(title: "常数", count: results.constants.count) {
                            ForEach(results.constants) { c in
                                HStack(spacing: 12) {
                                    Text(c.symbol)
                                        .font(.headline.monospaced())
                                        .foregroundStyle(Theme.accent)
                                        .frame(width: 64, alignment: .leading)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(c.name).font(.subheadline.weight(.semibold))
                                        Text("\(c.value) \(c.unit)")
                                            .font(.caption.monospaced())
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                }
                                .physCard(padding: 12)
                            }
                        }
                    }
                }
            }
            .adaptivePage(regularMax: 1100)
            .padding(.vertical, 16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("全局搜索")
        .searchable(text: $query, prompt: "实验 / 模型 / 考点 / 公式 / 常数")
    }

    private func group<Content: View>(title: String, count: Int,
                                      @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: title, subtitle: "\(count) 项")
            LazyVGrid(columns: PhysLayout.columns(regular: isRegular,
                                                  minimum: 360),
                      spacing: 12) {
                content()
            }
        }
    }
}
