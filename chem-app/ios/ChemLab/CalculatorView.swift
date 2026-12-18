import SwiftUI

struct MolarCalculatorView: View {
    @EnvironmentObject private var store: DataStore
    @State private var input = ""
    @State private var result: MolarResult?
    @State private var errorMessage: String?
    @FocusState private var focused: Bool

    private let examples = ["Ca(OH)2", "CuSO4·5H2O", "Fe2(SO4)3", "C6H12O6", "NH4NO3", "KAl(SO4)2·12H2O"]

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                inputCard.staggered(0)
                examplesRow.staggered(1)
                if let errorMessage {
                    errorCard(errorMessage).staggered(2)
                }
                if let result {
                    resultHero(result).staggered(2)
                    compositionCard(result).staggered(3)
                }
                tipsCard.staggered(4)
            }
            .readableContentWidth()
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("摩尔质量计算")
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("完成") { focused = false }
            }
        }
        .onChange(of: input) { _ in recalculate() }
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("输入化学式", systemImage: chemSymbol("scalemass"))
                .font(.headline)
                .foregroundStyle(Theme.teal)
            HStack(spacing: 10) {
                TextField("如 Ca(OH)2、CuSO4·5H2O", text: $input)
                    .font(.title3.weight(.semibold))
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.done)
                    .focused($focused)
                    .onSubmit { recalculate() }
                if !input.isEmpty {
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            input = ""
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("清空")
                }
            }
            .padding(.leading, 16)
            .padding(.trailing, input.isEmpty ? 16 : 2)
            .frame(minHeight: 58)
            .background(Theme.background, in: Capsule())
            .overlay(Capsule().stroke(
                focused ? Theme.teal : Theme.cardStroke,
                lineWidth: focused ? 2 : 1))
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: focused)

            if !input.isEmpty {
                Text("预览：\(subscriptedFormula(FormulaParser.normalize(input)))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .chemCard()
    }

    private var examplesRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("试试这些").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(examples, id: \.self) { example in
                        Button {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                input = example
                            }
                        } label: {
                            Text(subscriptedFormula(example))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(input == example ? Color.white : Theme.teal)
                                .padding(.horizontal, 16)
                                .frame(minHeight: 44)
                                .background {
                                    if input == example {
                                        Capsule().fill(Theme.heroGradient)
                                    } else {
                                        Capsule().fill(Theme.teal.opacity(0.12))
                                    }
                                }
                        }
                        .buttonStyle(PressableStyle(scale: 0.92))
                    }
                }
                .padding(.vertical, 2)
            }
            .chemScrollClipDisabled()
        }
    }

    private func errorCard(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Theme.amber)
                .font(.title3)
            Text(message)
                .font(.subheadline)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .chemCard()
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private func resultHero(_ result: MolarResult) -> some View {
        VStack(spacing: 8) {
            Text(subscriptedFormula(result.formula))
                .font(.title2.bold())
                .foregroundStyle(.white.opacity(0.92))
            Text(String(format: "%.2f", result.totalMass))
                .font(.system(size: 52, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .contentTransition(.numericText())
            Text("摩尔质量 g/mol")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.85))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(Theme.heroGradient,
                    in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: Theme.teal.opacity(0.35), radius: 16, x: 0, y: 8)
        .transition(.scale(scale: 0.94).combined(with: .opacity))
    }

    private func compositionCard(_ result: MolarResult) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("元素组成与质量分数", systemImage: "chart.pie")
                .font(.headline)
                .foregroundStyle(Theme.teal)
            ForEach(Array(result.parts.enumerated()), id: \.element.id) { index, part in
                VStack(spacing: 6) {
                    HStack(spacing: 10) {
                        Text(part.symbol)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Theme.tileGradient(index),
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(part.name) × \(part.count)")
                                .font(.subheadline.weight(.semibold))
                            Text("相对原子质量 \(formatMass(part.atomicMass)) · 贡献 \(String(format: "%.2f", part.contribution))")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(String(format: "%.1f%%", part.fraction * 100))
                            .font(.headline)
                            .foregroundStyle(Theme.teal)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.teal.opacity(0.12))
                            Capsule().fill(Theme.heroGradient)
                                .frame(width: max(10, geo.size.width * CGFloat(part.fraction)))
                        }
                    }
                    .frame(height: 8)
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: part.fraction)
                }
            }
        }
        .chemCard()
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("输入小贴士", systemImage: "lightbulb")
                .font(.headline)
                .foregroundStyle(Theme.teal)
            Text("• 括号直接写：Ca(OH)2、Fe2(SO4)3\n• 结晶水用圆点：CuSO4·5H2O\n• 元素符号首字母大写：Na、Cl、Fe\n• 下标写普通数字即可，预览会自动变下标")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineSpacing(4)
        }
        .chemCard()
    }

    private func recalculate() {
        let trimmed = input.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                result = nil
                errorMessage = nil
            }
            return
        }
        do {
            let parsed = try store.formulaParser.parse(trimmed)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                result = parsed
                errorMessage = nil
            }
        } catch {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                result = nil
                errorMessage = (error as? LocalizedError)?.errorDescription
                    ?? "这个化学式没看懂，检查一下再试。"
            }
        }
    }
}
