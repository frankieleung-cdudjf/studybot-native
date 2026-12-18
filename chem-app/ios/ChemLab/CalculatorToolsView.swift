import SwiftUI
import UIKit

/// 计算工具箱：摩尔质量 + 17 个专业计算工具的统一入口。
/// 每个工具带模式切换、例题一键填入、分步解答、单位与中文错误提示，结果可复制。

struct CalcFieldSpec: Identifiable {
    enum Kind { case decimal, signed, text }
    var id: String
    var label: String
    var unit: String = ""
    var placeholder: String = ""
    var kind: Kind = .decimal
    var optional: Bool = false
}

struct CalcExample {
    var label: String
    var values: [String: String]
}

struct CalcModeSpec {
    var name: String
    var fields: [CalcFieldSpec]
    var examples: [CalcExample]
}

struct CalcToolSpec: Identifiable {
    var id: String
    var title: String
    var subtitle: String
    var icon: String
    var group: String
    var modes: [CalcModeSpec]
    var compute: (Int, [String: String]) throws -> CalcOutcome
}

private func f(_ id: String, _ label: String, _ unit: String = "",
               _ placeholder: String = "", optional: Bool = false) -> CalcFieldSpec {
    CalcFieldSpec(id: id, label: label, unit: unit, placeholder: placeholder, optional: optional)
}

private func fs(_ id: String, _ label: String, _ unit: String = "",
                _ placeholder: String = "", optional: Bool = false) -> CalcFieldSpec {
    CalcFieldSpec(id: id, label: label, unit: unit, placeholder: placeholder,
                  kind: .signed, optional: optional)
}

private func ft(_ id: String, _ label: String, _ placeholder: String = "") -> CalcFieldSpec {
    CalcFieldSpec(id: id, label: label, placeholder: placeholder, kind: .text)
}

// MARK: - 枢纽页

struct CalculatorView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query = ""

    private var tools: [CalcToolSpec] { CalcToolCatalog.all(store: store) }
    private var groups: [String] {
        var seen: [String] = []
        for tool in tools where !seen.contains(tool.group) { seen.append(tool.group) }
        return seen
    }

    private func filtered(_ group: String) -> [CalcToolSpec] {
        tools.filter {
            $0.group == group && (query.isEmpty
                || $0.title.contains(query) || $0.subtitle.contains(query))
        }
    }

    private var showMolar: Bool {
        query.isEmpty || "摩尔质量".contains(query) || "相对分子质量".contains(query)
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                header.staggered(0)
                CapsuleSearchField(placeholder: "搜工具：配平、pH、滴定、晶胞…", text: $query)
                    .staggered(1)
                VStack(spacing: 12) {
                    NavigationLink { FormulasView() } label: {
                        toolRow(title: "计算公式速查",
                                subtitle: "物质的量、浓度、平衡、电化学公式",
                                icon: "function", index: 2)
                    }.buttonStyle(PressableStyle(scale: 0.98))
                    NavigationLink { CalcTopicsListView() } label: {
                        toolRow(title: "计算专题",
                                subtitle: "\(CalcTopicsStore.shared.topics.count) 个专题：晶胞、K 与 Ksp、守恒法…",
                                icon: chemSymbol("list.bullet.clipboard.fill"), index: 4)
                    }.buttonStyle(PressableStyle(scale: 0.98))
                }
                .staggered(1)
                if showMolar {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(title: "基础")
                        NavigationLink { MolarCalculatorView() } label: {
                            toolRow(title: "摩尔质量计算",
                                    subtitle: "化学式 → 摩尔质量与元素质量分数",
                                    icon: chemSymbol("scalemass.fill"), index: 3)
                        }
                        .buttonStyle(PressableStyle(scale: 0.98))
                    }
                    .staggered(2)
                }
                ForEach(Array(groups.enumerated()), id: \.element) { groupIndex, group in
                    let items = filtered(group)
                    if !items.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionTitle(title: group)
                            ForEach(Array(items.enumerated()), id: \.element.id) { index, tool in
                                NavigationLink { CalcToolScreen(spec: tool) } label: {
                                    toolRow(title: tool.title, subtitle: tool.subtitle,
                                            icon: tool.icon, index: index + groupIndex)
                                }
                                .buttonStyle(PressableStyle(scale: 0.98))
                            }
                        }
                        .staggered(groupIndex + 3)
                    }
                }
                if !showMolar && groups.allSatisfy({ filtered($0).isEmpty }) {
                    EmptyStateView(icon: "magnifyingglass", title: "没找到这个工具",
                                   message: "换个关键词试试，如「配平」「pH」「稀释」「滴定」。")
                }
                Text("每个工具都带分步解答：先看例题怎么填，再换成自己的数据。结果与步骤可一键复制，方便记笔记或发给老师检查。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .readableContentWidth()
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("计算工具箱")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("辅导老师与学生专业工具")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                    Text("18 个计算工具\n带步骤、带单位、带易错提醒")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                        .lineSpacing(4)
                }
                Spacer()
                Image(systemName: "function")
                    .font(.system(size: 42))
                    .foregroundStyle(.white.opacity(0.35))
            }
            HStack(spacing: 8) {
                headerChip("方程式配平")
                headerChip("pH · 滴定 · 平衡")
                headerChip("晶胞 · 电化学")
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.heroGradient,
                    in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: Theme.teal.opacity(0.35), radius: 18, x: 0, y: 9)
    }

    private func headerChip(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(.white.opacity(0.22), in: Capsule())
    }

    private func toolRow(title: String, subtitle: String, icon: String, index: Int) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 50, height: 50)
                .background(Theme.tileGradient(index),
                            in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                .shadow(color: .black.opacity(0.15), radius: 7, x: 0, y: 3)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline).foregroundStyle(.primary)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.tertiary)
        }
        .chemCard(padding: 14)
        .contentShape(Rectangle())
    }
}

// MARK: - 通用工具页

struct CalcToolScreen: View {
    var spec: CalcToolSpec
    @State private var mode = 0
    @State private var values: [String: String] = [:]
    @State private var outcome: CalcOutcome?
    @State private var errorMessage: String?
    @State private var copied = false
    @FocusState private var focusedField: String?

    private var currentMode: CalcModeSpec { spec.modes[mode] }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                if spec.modes.count > 1 { modePicker.staggered(0) }
                if !currentMode.examples.isEmpty { examplesRow.staggered(1) }
                fieldsCard.staggered(2)
                computeButton.staggered(3)
                if let errorMessage {
                    errorCard(errorMessage).staggered(4)
                }
                if let outcome {
                    resultHero(outcome).staggered(4)
                    stepsCard(outcome).staggered(5)
                    if !outcome.warnings.isEmpty {
                        warningsCard(outcome.warnings).staggered(6)
                    }
                    copyButton(outcome).staggered(7)
                }
            }
            .readableContentWidth()
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(spec.title)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("完成") { focusedField = nil }
            }
        }
        .onAppear {
            if values.isEmpty { applyExample(currentMode.examples.first) }
        }
    }

    private var modePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(spec.modes.enumerated()), id: \.offset) { index, modeSpec in
                    let selected = index == mode
                    Button {
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) {
                            mode = index
                        }
                        applyExample(spec.modes[index].examples.first)
                    } label: {
                        Text(modeSpec.name)
                            .font(.subheadline.weight(selected ? .bold : .medium))
                            .foregroundStyle(selected ? Color.white : Color.primary)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                            .background {
                                if selected {
                                    Capsule().fill(Theme.heroGradient)
                                } else {
                                    Capsule().fill(Theme.card)
                                }
                            }
                            .overlay(Capsule().stroke(
                                selected ? Color.clear : Theme.cardStroke, lineWidth: 1))
                    }
                    .buttonStyle(PressableStyle(scale: 0.93))
                }
            }
            .padding(.vertical, 2)
        }
        .chemScrollClipDisabled()
    }

    private var examplesRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("例题一键填入").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(currentMode.examples.enumerated()), id: \.offset) { _, example in
                        Button {
                            applyExample(example)
                        } label: {
                            Text(example.label)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.teal)
                                .padding(.horizontal, 14)
                                .frame(minHeight: 44)
                                .background(Theme.teal.opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(PressableStyle(scale: 0.92))
                    }
                }
                .padding(.vertical, 2)
            }
            .chemScrollClipDisabled()
        }
    }

    private var fieldsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(currentMode.name, systemImage: spec.icon)
                .font(.headline)
                .foregroundStyle(Theme.teal)
            ForEach(currentMode.fields) { field in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(field.label).font(.subheadline.weight(.semibold))
                        if field.optional {
                            TagChip(text: "可空", tint: Theme.amber)
                        }
                        Spacer()
                        if !field.unit.isEmpty {
                            Text(field.unit).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    HStack(spacing: 8) {
                        TextField(field.placeholder, text: binding(for: field.id))
                            .font(field.kind == .text ? .body.weight(.semibold) : .title3.weight(.semibold))
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .keyboardType(keyboard(for: field.kind))
                            .submitLabel(.done)
                            .focused($focusedField, equals: field.id)
                            .onSubmit { calculate() }
                        if !(values[field.id] ?? "").isEmpty {
                            Button {
                                values[field.id] = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("清空\(field.label)")
                        }
                    }
                    .padding(.leading, 16)
                    .padding(.trailing, (values[field.id] ?? "").isEmpty ? 16 : 2)
                    .frame(minHeight: 54)
                    .background(Theme.background, in: Capsule())
                    .overlay(Capsule().stroke(
                        focusedField == field.id ? Theme.teal : Theme.cardStroke,
                        lineWidth: focusedField == field.id ? 2 : 1))
                    .animation(.spring(response: 0.35, dampingFraction: 0.75),
                               value: focusedField == field.id)
                }
            }
            Text("数字可用科学计数，如 1.8e-5 或 1.8×10^-5；留空的项按工具说明处理。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .chemCard()
    }

    private var computeButton: some View {
        Button {
            focusedField = nil
            calculate()
        } label: {
            Label("计算", systemImage: "equal.circle.fill")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(Theme.heroGradient, in: Capsule())
                .shadow(color: Theme.teal.opacity(0.35), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(PressableStyle(scale: 0.97))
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

    private func resultHero(_ outcome: CalcOutcome) -> some View {
        VStack(spacing: 8) {
            Text(subscriptedFormula(outcome.headline))
                .font(.title2.bold())
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text(subscriptedFormula(outcome.subheadline))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.88))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .padding(.horizontal, 16)
        .background(Theme.heroGradient,
                    in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: Theme.teal.opacity(0.35), radius: 16, x: 0, y: 8)
        .transition(.scale(scale: 0.94).combined(with: .opacity))
    }

    private func stepsCard(_ outcome: CalcOutcome) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("分步解答", systemImage: "list.number")
                .font(.headline)
                .foregroundStyle(Theme.teal)
            ForEach(Array(outcome.steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(Theme.heroGradient, in: Circle())
                        .padding(.top, 1)
                    Text(subscriptedFormula(step))
                        .font(.body)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .chemCard()
    }

    private func warningsCard(_ warnings: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("易错提醒", systemImage: "lightbulb.fill")
                .font(.headline)
                .foregroundStyle(Theme.amber)
            ForEach(Array(warnings.enumerated()), id: \.offset) { _, warning in
                Text("• \(subscriptedFormula(warning))")
                    .font(.subheadline)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .chemCard()
    }

    private func copyButton(_ outcome: CalcOutcome) -> some View {
        Button {
            let text = ([outcome.headline, outcome.subheadline, "分步解答："]
                        + outcome.steps.enumerated().map { "\($0.offset + 1). \($0.element)" }
                        + outcome.warnings.map { "提醒：\($0)" })
                .joined(separator: "\n")
            UIPasteboard.general.string = text
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { copied = true }
        } label: {
            Label(copied ? "已复制" : "复制结果与步骤",
                  systemImage: copied ? "checkmark.circle.fill" : "doc.on.doc")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.teal)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Theme.teal.opacity(0.12), in: Capsule())
        }
        .buttonStyle(PressableStyle(scale: 0.97))
    }

    private func binding(for id: String) -> Binding<String> {
        Binding(get: { values[id] ?? "" },
                set: { values[id] = $0; copied = false })
    }

    private func keyboard(for kind: CalcFieldSpec.Kind) -> UIKeyboardType {
        switch kind {
        case .decimal: return .numbersAndPunctuation
        case .signed: return .numbersAndPunctuation
        case .text: return .default
        }
    }

    private func applyExample(_ example: CalcExample?) {
        values = example?.values ?? [:]
        copied = false
        calculate()
    }

    private func calculate() {
        do {
            let result = try spec.compute(mode, values)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                outcome = result
                errorMessage = nil
            }
        } catch let failure as CalcFailure {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                outcome = nil
                errorMessage = failure.message
            }
        } catch {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                outcome = nil
                errorMessage = "这组数据算不下去，检查一下数值和单位再试。"
            }
        }
    }
}

// MARK: - 工具目录（17 个 + 摩尔质量 = 18）

enum CalcToolCatalog {
    @MainActor static func all(store: DataStore) -> [CalcToolSpec] {
        let known = Set(store.formulaParser.table.keys)
        var masses: [String: Double] = [:]
        for (symbol, info) in store.formulaParser.table { masses[symbol] = info.mass }
        return [
            CalcToolSpec(
                id: "balance", title: "方程式配平器",
                subtitle: "输入未配平方程式自动配平；离子方程式查原子与电荷守恒",
                icon: "arrow.left.arrow.right", group: "方程式与反应",
                modes: [
                    CalcModeSpec(name: "配平",
                                 fields: [ft("eq", "化学方程式", "如 Fe + O2 = Fe3O4")],
                                 examples: [
                                    CalcExample(label: "Fe + O2", values: ["eq": "Fe + O2 = Fe3O4"]),
                                    CalcExample(label: "KMnO4 + HCl", values: ["eq": "KMnO4 + HCl = KCl + MnCl2 + H2O + Cl2"]),
                                    CalcExample(label: "乙醇燃烧", values: ["eq": "C2H5OH + O2 = CO2 + H2O"]),
                                    CalcExample(label: "Cu + 浓HNO3", values: ["eq": "Cu + HNO3 = Cu(NO3)2 + NO2 + H2O"]),
                                 ]),
                    CalcModeSpec(name: "离子方程式检查",
                                 fields: [ft("eq", "离子方程式（+ 两边加空格）", "如 Ba2+ + SO4^2- = BaSO4")],
                                 examples: [
                                    CalcExample(label: "BaSO4 沉淀", values: ["eq": "Ba2+ + SO4^2- = BaSO4"]),
                                    CalcExample(label: "碳酸盐 + 酸", values: ["eq": "2H+ + CO3^2- = H2O + CO2"]),
                                    CalcExample(label: "故意写错看看", values: ["eq": "H+ + CO3^2- = H2O + CO2"]),
                                    CalcExample(label: "Fe 置换 Cu", values: ["eq": "Fe + Cu2+ = Fe2+ + Cu"]),
                                 ]),
                ],
                compute: { mode, v in
                    try ChemCalc.balance(input: v["eq"] ?? "", ionCheck: mode == 1, known: known)
                }),
            CalcToolSpec(
                id: "redox", title: "氧化还原电子转移",
                subtitle: "化合价升降、转移电子数、氧化剂/还原剂系数比",
                icon: "arrow.up.arrow.down", group: "方程式与反应",
                modes: [
                    CalcModeSpec(name: "化合价变化",
                                 fields: [fs("before", "反应前化合价", "", "+7"),
                                          fs("after", "反应后化合价", "", "+2"),
                                          f("count", "变价原子个数（按方程式）", "个", "2")],
                                 examples: [
                                    CalcExample(label: "KMnO4 中 Mn", values: ["before": "7", "after": "2", "count": "2"]),
                                    CalcExample(label: "Fe2+ → Fe3+", values: ["before": "2", "after": "3", "count": "1"]),
                                 ]),
                    CalcModeSpec(name: "电子总数",
                                 fields: [f("n", "物质的物质的量", "mol", "0.1"),
                                          f("per", "每摩尔物质转移电子数", "mol", "2")],
                                 examples: [
                                    CalcExample(label: "0.1 mol Cl2", values: ["n": "0.1", "per": "2"]),
                                    CalcExample(label: "1 mol Na", values: ["n": "1", "per": "1"]),
                                 ]),
                    CalcModeSpec(name: "系数比",
                                 fields: [f("gain", "氧化剂每分子得电子数", "个", "5"),
                                          f("lose", "还原剂每分子失电子数", "个", "2")],
                                 examples: [
                                    CalcExample(label: "KMnO4 与草酸", values: ["gain": "5", "lose": "2"]),
                                    CalcExample(label: "Cl2 与 Fe2+", values: ["gain": "2", "lose": "1"]),
                                 ]),
                ],
                compute: { mode, v in try ChemCalc.redox(mode: mode, v: v) }),
            CalcToolSpec(
                id: "amount", title: "物质的量综合换算",
                subtitle: "m、n、N、cV 互算与微粒个数，留空一项自动求",
                icon: chemSymbol("scalemass"), group: "方程式与反应",
                modes: [
                    CalcModeSpec(name: "m ↔ n",
                                 fields: [f("molar", "摩尔质量 M", "g/mol", "58.5"),
                                          f("m", "质量 m", "g", "5.85", optional: true),
                                          f("n", "物质的量 n", "mol", "", optional: true)],
                                 examples: [
                                    CalcExample(label: "5.85 g NaCl", values: ["molar": "58.5", "m": "5.85"]),
                                    CalcExample(label: "0.5 mol H2O", values: ["molar": "18", "n": "0.5"]),
                                 ]),
                    CalcModeSpec(name: "N ↔ n",
                                 fields: [f("count", "微粒个数 N", "个", "3.01e23", optional: true),
                                          f("n", "物质的量 n", "mol", "", optional: true)],
                                 examples: [
                                    CalcExample(label: "3.01×10²³ 个", values: ["count": "3.01e23"]),
                                    CalcExample(label: "2 mol", values: ["n": "2"]),
                                 ]),
                    CalcModeSpec(name: "c·V ↔ n",
                                 fields: [f("c", "浓度 c", "mol/L", "0.1", optional: true),
                                          f("vol", "溶液体积 V", "mL", "250", optional: true),
                                          f("n", "溶质的物质的量 n", "mol", "", optional: true)],
                                 examples: [
                                    CalcExample(label: "250 mL 0.1 mol/L", values: ["c": "0.1", "vol": "250"]),
                                 ]),
                    CalcModeSpec(name: "微粒个数",
                                 fields: [f("n", "物质的物质的量", "mol", "1"),
                                          f("per", "每分子所含微粒数", "个", "10")],
                                 examples: [
                                    CalcExample(label: "1 mol H2O 的电子", values: ["n": "1", "per": "10"]),
                                    CalcExample(label: "0.5 mol CH4 的 H", values: ["n": "0.5", "per": "4"]),
                                 ]),
                ],
                compute: { mode, v in try ChemCalc.amount(mode: mode, v: v) }),
            CalcToolSpec(
                id: "empirical", title: "最简式 / 分子式推断",
                subtitle: "由元素质量分数推最简式，给 Mr 再推分子式",
                icon: "text.magnifyingglass", group: "方程式与反应",
                modes: [
                    CalcModeSpec(name: "质量分数推断",
                                 fields: [ft("input", "元素质量分数", "C 40.0, H 6.7, O 53.3"),
                                          f("molar", "相对分子质量 Mr", "", "60", optional: true)],
                                 examples: [
                                    CalcExample(label: "醋酸", values: ["input": "C 40.0, H 6.7, O 53.3", "molar": "60"]),
                                    CalcExample(label: "葡萄糖", values: ["input": "C 40.0, H 6.7, O 53.3", "molar": "180"]),
                                    CalcExample(label: "只求最简式", values: ["input": "C 85.7, H 14.3"]),
                                 ]),
                ],
                compute: { _, v in
                    try ChemCalc.empirical(input: v["input"] ?? "",
                                           molarText: v["molar"] ?? "", masses: masses)
                }),
            CalcToolSpec(
                id: "yield", title: "产率与纯度",
                subtitle: "产率、由产物反推纯度、理论产量",
                icon: "percent", group: "方程式与反应",
                modes: [
                    CalcModeSpec(name: "产率",
                                 fields: [f("actual", "实际产量", "g", "8"),
                                          f("theoretical", "理论产量", "g", "10")],
                                 examples: [CalcExample(label: "8 g / 10 g",
                                                        values: ["actual": "8", "theoretical": "10"])]),
                    CalcModeSpec(name: "由产物求纯度",
                                 fields: [f("sample", "样品质量", "g", "10"),
                                          f("product", "产物质量", "g", "4.48"),
                                          f("mana", "待测物摩尔质量", "g/mol", "100"),
                                          f("mprod", "产物摩尔质量", "g/mol", "56"),
                                          f("nuana", "待测物计量数", "", "1"),
                                          f("nuprod", "产物计量数", "", "1")],
                                 examples: [CalcExample(label: "石灰石纯度",
                                                        values: ["sample": "10", "product": "4.48", "mana": "100",
                                                                 "mprod": "56", "nuana": "1", "nuprod": "1"])]),
                    CalcModeSpec(name: "理论产量",
                                 fields: [f("nreact", "限制反应物的物质的量", "mol", "0.1"),
                                          f("nureact", "反应物计量数", "", "1"),
                                          f("nuprod", "产物计量数", "", "1"),
                                          f("mprod", "产物摩尔质量", "g/mol", "56")],
                                 examples: [CalcExample(label: "CaCO3 → CaO",
                                                        values: ["nreact": "0.1", "nureact": "1",
                                                                 "nuprod": "1", "mprod": "56"])]),
                ],
                compute: { mode, v in try ChemCalc.yieldCalc(mode: mode, v: v) }),
            CalcToolSpec(
                id: "ph", title: "pH 计算器",
                subtitle: "强酸/强碱、弱酸/弱碱、已知 pH、酸碱混合",
                icon: "drop.fill", group: "溶液与平衡",
                modes: [
                    CalcModeSpec(name: "强酸",
                                 fields: [f("c", "酸的浓度", "mol/L", "0.01"),
                                          f("n", "每分子电离出的 H+ 个数", "个", "1")],
                                 examples: [
                                    CalcExample(label: "0.01 mol/L HCl", values: ["c": "0.01", "n": "1"]),
                                    CalcExample(label: "0.005 mol/L H2SO4", values: ["c": "0.005", "n": "2"]),
                                    CalcExample(label: "极稀盐酸", values: ["c": "1e-8", "n": "1"]),
                                 ]),
                    CalcModeSpec(name: "强碱",
                                 fields: [f("c", "碱的浓度", "mol/L", "0.01"),
                                          f("n", "每分子电离出的 OH- 个数", "个", "1")],
                                 examples: [
                                    CalcExample(label: "0.01 mol/L NaOH", values: ["c": "0.01", "n": "1"]),
                                    CalcExample(label: "0.005 mol/L Ca(OH)2", values: ["c": "0.005", "n": "2"]),
                                 ]),
                    CalcModeSpec(name: "弱酸",
                                 fields: [f("c", "弱酸浓度", "mol/L", "0.1"),
                                          f("k", "电离常数 Ka", "", "1.8e-5")],
                                 examples: [
                                    CalcExample(label: "0.1 mol/L 醋酸", values: ["c": "0.1", "k": "1.8e-5"]),
                                    CalcExample(label: "0.1 mol/L HF", values: ["c": "0.1", "k": "6.8e-4"]),
                                 ]),
                    CalcModeSpec(name: "弱碱",
                                 fields: [f("c", "弱碱浓度", "mol/L", "0.1"),
                                          f("k", "电离常数 Kb", "", "1.8e-5")],
                                 examples: [
                                    CalcExample(label: "0.1 mol/L 氨水", values: ["c": "0.1", "k": "1.8e-5"]),
                                 ]),
                    CalcModeSpec(name: "已知 pH",
                                 fields: [fs("ph", "pH", "", "3")],
                                 examples: [
                                    CalcExample(label: "pH = 3", values: ["ph": "3"]),
                                    CalcExample(label: "pH = 11", values: ["ph": "11"]),
                                 ]),
                    CalcModeSpec(name: "酸碱混合",
                                 fields: [f("ca", "强酸浓度", "mol/L", "0.1"),
                                          f("va", "强酸体积", "mL", "20"),
                                          f("cb", "强碱浓度", "mol/L", "0.1"),
                                          f("vb", "强碱体积", "mL", "10")],
                                 examples: [
                                    CalcExample(label: "酸过量", values: ["ca": "0.1", "va": "20", "cb": "0.1", "vb": "10"]),
                                    CalcExample(label: "恰好中和", values: ["ca": "0.1", "va": "20", "cb": "0.1", "vb": "20"]),
                                 ]),
                ],
                compute: { mode, v in try ChemCalc.ph(mode: mode, v: v) }),
            CalcToolSpec(
                id: "concentration", title: "浓度 / 稀释计算器",
                subtitle: "c=n/V、稀释定律、质量分数换算、配制称量",
                icon: chemSymbol("flask.fill"), group: "溶液与平衡",
                modes: [
                    CalcModeSpec(name: "c = n/V",
                                 fields: [f("n", "溶质的物质的量 n", "mol", "0.5"),
                                          f("vol", "溶液体积 V", "L", "0.25")],
                                 examples: [CalcExample(label: "0.5 mol / 0.25 L",
                                                        values: ["n": "0.5", "vol": "0.25"])]),
                    CalcModeSpec(name: "稀释（留一空）",
                                 fields: [f("c1", "稀释前浓度 c1", "mol/L", "18.4", optional: true),
                                          f("v1", "稀释前体积 V1", "mL", "10", optional: true),
                                          f("c2", "稀释后浓度 c2", "mol/L", "0.92", optional: true),
                                          f("v2", "稀释后体积 V2", "mL", "", optional: true)],
                                 examples: [
                                    CalcExample(label: "浓硫酸稀释", values: ["c1": "18.4", "v1": "10", "c2": "0.92"]),
                                    CalcExample(label: "求稀释后浓度", values: ["c1": "1", "v1": "10", "v2": "100"]),
                                 ]),
                    CalcModeSpec(name: "质量分数 → c",
                                 fields: [f("w", "溶质质量分数 w", "%", "98"),
                                          f("rho", "溶液密度 ρ", "g/mL", "1.84"),
                                          f("m", "溶质摩尔质量 M", "g/mol", "98")],
                                 examples: [CalcExample(label: "98% 浓硫酸",
                                                        values: ["w": "98", "rho": "1.84", "m": "98"])]),
                    CalcModeSpec(name: "配制称量",
                                 fields: [f("c", "目标浓度 c", "mol/L", "0.1"),
                                          f("vol", "溶液体积 V", "mL", "250"),
                                          f("m", "溶质摩尔质量 M", "g/mol", "58.5")],
                                 examples: [
                                    CalcExample(label: "250 mL NaCl", values: ["c": "0.1", "vol": "250", "m": "58.5"]),
                                    CalcExample(label: "胆矾配液", values: ["c": "0.1", "vol": "500", "m": "250"]),
                                 ]),
                ],
                compute: { mode, v in try ChemCalc.concentration(mode: mode, v: v) }),
            CalcToolSpec(
                id: "equilibrium", title: "平衡常数 / 转化率",
                subtitle: "由平衡浓度算 K、转化率、Q 与 K、三段式",
                icon: chemSymbol("scale.3d"), group: "溶液与平衡",
                modes: [
                    CalcModeSpec(name: "算 K",
                                 fields: [f("a", "A 的系数 a", "", "1"), f("b", "B 的系数 b", "", "3"),
                                          f("c", "C 的系数 c", "", "2"), f("d", "D 的系数 d", "", "0"),
                                          f("ca", "A 平衡浓度", "mol/L", "0.5"),
                                          f("cb", "B 平衡浓度", "mol/L", "1.5"),
                                          f("cc", "C 平衡浓度", "mol/L", "1"),
                                          f("cd", "D 平衡浓度", "mol/L", "", optional: true)],
                                 examples: [CalcExample(label: "合成氨",
                                                        values: ["a": "1", "b": "3", "c": "2", "d": "0",
                                                                 "ca": "0.5", "cb": "1.5", "cc": "1"])]),
                    CalcModeSpec(name: "转化率",
                                 fields: [f("n0", "起始量", "mol", "2"),
                                          f("neq", "平衡时剩余量", "mol", "0.5")],
                                 examples: [CalcExample(label: "2 mol → 0.5 mol",
                                                        values: ["n0": "2", "neq": "0.5"])]),
                    CalcModeSpec(name: "Q 与 K",
                                 fields: [f("q", "浓度商 Q", "", "0.1"),
                                          f("k", "平衡常数 K", "", "4")],
                                 examples: [
                                    CalcExample(label: "Q < K", values: ["q": "0.1", "k": "4"]),
                                    CalcExample(label: "Q > K", values: ["q": "10", "k": "4"]),
                                 ]),
                    CalcModeSpec(name: "三段式",
                                 fields: [f("a", "A 的系数 a", "", "1"), f("b", "B 的系数 b", "", "3"),
                                          f("c", "C 的系数 c", "", "2"), f("d", "D 的系数 d", "", "0"),
                                          f("ca0", "A 起始浓度", "mol/L", "1"),
                                          f("cb0", "B 起始浓度", "mol/L", "3"),
                                          f("cc0", "C 起始浓度", "mol/L", "0"),
                                          f("cd0", "D 起始浓度", "mol/L", "0"),
                                          f("x", "A 消耗的浓度 x", "mol/L", "0.4")],
                                 examples: [CalcExample(label: "合成氨三段式",
                                                        values: ["a": "1", "b": "3", "c": "2", "d": "0",
                                                                 "ca0": "1", "cb0": "3", "cc0": "0",
                                                                 "cd0": "0", "x": "0.4"])]),
                ],
                compute: { mode, v in try ChemCalc.equilibrium(mode: mode, v: v) }),
            CalcToolSpec(
                id: "solubility", title: "溶解度 / 沉淀计算",
                subtitle: "Ksp 与溶解度互算、Qc 判断沉淀生成",
                icon: "cloud.rain.fill", group: "溶液与平衡",
                modes: [
                    CalcModeSpec(name: "Ksp → s",
                                 fields: [f("ksp", "溶度积 Ksp", "", "1.8e-10"),
                                          f("m", "阳离子个数 m", "个", "1"),
                                          f("n", "阴离子个数 n", "个", "1"),
                                          f("molar", "摩尔质量 M", "g/mol", "143.5", optional: true)],
                                 examples: [
                                    CalcExample(label: "AgCl", values: ["ksp": "1.8e-10", "m": "1", "n": "1", "molar": "143.5"]),
                                    CalcExample(label: "Mg(OH)2", values: ["ksp": "5.6e-12", "m": "1", "n": "2", "molar": "58"]),
                                 ]),
                    CalcModeSpec(name: "s → Ksp",
                                 fields: [f("s", "溶解度 s", "mol/L", "1.3e-5"),
                                          f("m", "阳离子个数 m", "个", "1"),
                                          f("n", "阴离子个数 n", "个", "1")],
                                 examples: [CalcExample(label: "AgCl",
                                                        values: ["s": "1.3e-5", "m": "1", "n": "1"])]),
                    CalcModeSpec(name: "沉淀判断",
                                 fields: [f("ksp", "溶度积 Ksp", "", "1.8e-10"),
                                          f("m", "阳离子个数 m", "个", "1"),
                                          f("n", "阴离子个数 n", "个", "1"),
                                          f("ccat", "阳离子浓度", "mol/L", "0.001"),
                                          f("can", "阴离子浓度", "mol/L", "0.001")],
                                 examples: [
                                    CalcExample(label: "有沉淀", values: ["ksp": "1.8e-10", "m": "1", "n": "1",
                                                                        "ccat": "0.001", "can": "0.001"]),
                                    CalcExample(label: "无沉淀", values: ["ksp": "1.8e-10", "m": "1", "n": "1",
                                                                        "ccat": "1e-6", "can": "1e-6"]),
                                 ]),
                ],
                compute: { mode, v in try ChemCalc.solubility(mode: mode, v: v) }),
            CalcToolSpec(
                id: "titration", title: "滴定计算",
                subtitle: "求待测浓度、标准液体积、样品含量/纯度",
                icon: "testtube.2", group: "溶液与平衡",
                modes: [
                    CalcModeSpec(name: "求待测浓度",
                                 fields: [f("cstd", "标准液浓度", "mol/L", "0.1"),
                                          f("vstd", "标准液体积", "mL", "20"),
                                          f("vana", "待测液体积", "mL", "25"),
                                          f("nustd", "标准液的计量数", "", "1"),
                                          f("nuana", "待测物的计量数", "", "1")],
                                 examples: [
                                    CalcExample(label: "HCl 滴定 NaOH", values: ["cstd": "0.1", "vstd": "20",
                                                                               "vana": "25", "nustd": "1", "nuana": "1"]),
                                    CalcExample(label: "H2SO4 滴定 NaOH", values: ["cstd": "0.1", "vstd": "20",
                                                                                 "vana": "25", "nustd": "1", "nuana": "2"]),
                                 ]),
                    CalcModeSpec(name: "求标准液体积",
                                 fields: [f("cstd", "标准液浓度", "mol/L", "0.1"),
                                          f("cana", "待测液浓度", "mol/L", "0.08"),
                                          f("vana", "待测液体积", "mL", "25"),
                                          f("nustd", "标准液的计量数", "", "1"),
                                          f("nuana", "待测物的计量数", "", "1")],
                                 examples: [CalcExample(label: "预估终点",
                                                        values: ["cstd": "0.1", "cana": "0.08", "vana": "25",
                                                                 "nustd": "1", "nuana": "1"])]),
                    CalcModeSpec(name: "含量 / 纯度",
                                 fields: [f("cstd", "标准液浓度", "mol/L", "0.1"),
                                          f("vstd", "标准液体积", "mL", "20"),
                                          f("molar", "待测物摩尔质量 M", "g/mol", "106"),
                                          f("sample", "样品质量", "g", "0.15"),
                                          f("nustd", "标准液的计量数", "", "2"),
                                          f("nuana", "待测物的计量数", "", "1")],
                                 examples: [CalcExample(label: "纯碱含量",
                                                        values: ["cstd": "0.1", "vstd": "20", "molar": "106",
                                                                 "sample": "0.15", "nustd": "2", "nuana": "1"])]),
                ],
                compute: { mode, v in try ChemCalc.titration(mode: mode, v: v) }),
            CalcToolSpec(
                id: "buffer", title: "缓冲溶液 pH",
                subtitle: "Henderson-Hasselbalch 公式，弱酸与共轭碱体系",
                icon: "shield.fill", group: "溶液与平衡",
                modes: [
                    CalcModeSpec(name: "已知 pKa",
                                 fields: [f("pka", "pKa", "", "4.76"),
                                          f("csalt", "共轭碱（盐）浓度", "mol/L", "0.1"),
                                          f("cacid", "弱酸浓度", "mol/L", "0.1")],
                                 examples: [CalcExample(label: "醋酸-醋酸钠",
                                                        values: ["pka": "4.76", "csalt": "0.1", "cacid": "0.1"])]),
                    CalcModeSpec(name: "已知 Ka",
                                 fields: [f("ka", "电离常数 Ka", "", "1.8e-5"),
                                          f("csalt", "共轭碱（盐）浓度", "mol/L", "0.2"),
                                          f("cacid", "弱酸浓度", "mol/L", "0.1")],
                                 examples: [CalcExample(label: "盐多酸少",
                                                        values: ["ka": "1.8e-5", "csalt": "0.2", "cacid": "0.1"])]),
                ],
                compute: { mode, v in try ChemCalc.buffer(mode: mode, v: v) }),
            CalcToolSpec(
                id: "gas", title: "气体摩尔体积计算",
                subtitle: "标准状况 n↔V、理想气体方程、密度求摩尔质量",
                icon: "wind", group: "气体与能量",
                modes: [
                    CalcModeSpec(name: "标准状况",
                                 fields: [f("n", "物质的量 n", "mol", "0.5", optional: true),
                                          f("vol", "气体体积 V", "L", "", optional: true)],
                                 examples: [
                                    CalcExample(label: "0.5 mol 气体", values: ["n": "0.5"]),
                                    CalcExample(label: "11.2 L 气体", values: ["vol": "11.2"]),
                                 ]),
                    CalcModeSpec(name: "PV = nRT（留一空）",
                                 fields: [f("p", "压强 P", "kPa", "101", optional: true),
                                          fs("t", "温度 t", "℃", "25", optional: true),
                                          f("vol", "体积 V", "L", "24.5", optional: true),
                                          f("n", "物质的量 n", "mol", "", optional: true)],
                                 examples: [
                                    CalcExample(label: "常温常压求 n", values: ["p": "101", "t": "25", "vol": "24.5"]),
                                    CalcExample(label: "求体积", values: ["p": "202", "t": "0", "n": "1"]),
                                 ]),
                    CalcModeSpec(name: "密度求 M",
                                 fields: [f("rho", "气体密度 ρ", "g/L", "1.25"),
                                          f("vm", "气体摩尔体积 Vm", "L/mol", "22.4", optional: true)],
                                 examples: [CalcExample(label: "氮气", values: ["rho": "1.25", "vm": "22.4"])]),
                ],
                compute: { mode, v in try ChemCalc.gas(mode: mode, v: v) }),
            CalcToolSpec(
                id: "mixture", title: "混合气体 / 十字交叉",
                subtitle: "平均摩尔质量、十字交叉求比例、相对密度",
                icon: "chart.pie.fill", group: "气体与能量",
                modes: [
                    CalcModeSpec(name: "十字交叉",
                                 fields: [f("mavg", "平均摩尔质量", "g/mol", "20"),
                                          f("m1", "组分1摩尔质量 M1", "g/mol", "16"),
                                          f("m2", "组分2摩尔质量 M2", "g/mol", "28")],
                                 examples: [CalcExample(label: "CH4 与 C2H4",
                                                        values: ["mavg": "20", "m1": "16", "m2": "28"])]),
                    CalcModeSpec(name: "平均摩尔质量",
                                 fields: [f("n1", "组分1物质的量", "mol", "1"),
                                          f("m1", "组分1摩尔质量 M1", "g/mol", "16"),
                                          f("n2", "组分2物质的量", "mol", "1"),
                                          f("m2", "组分2摩尔质量 M2", "g/mol", "28")],
                                 examples: [CalcExample(label: "等物质的量混合",
                                                        values: ["n1": "1", "m1": "16", "n2": "1", "m2": "28"])]),
                    CalcModeSpec(name: "相对密度求 M",
                                 fields: [f("density", "相对密度 D", "", "14"),
                                          f("refm", "参照气体摩尔质量", "g/mol", "2")],
                                 examples: [CalcExample(label: "对氢气 D=14",
                                                        values: ["density": "14", "refm": "2"])]),
                ],
                compute: { mode, v in try ChemCalc.mixture(mode: mode, v: v) }),
            CalcToolSpec(
                id: "rate", title: "化学反应速率",
                subtitle: "v=Δc/Δt、速率之比等于计量数之比",
                icon: "timer", group: "气体与能量",
                modes: [
                    CalcModeSpec(name: "Δc/Δt 与速率比",
                                 fields: [f("dc", "浓度变化量 Δc", "mol/L", "0.4"),
                                          f("dt", "时间 Δt", "s", "20"),
                                          f("coefself", "该物质计量数", "", "1"),
                                          f("coefother", "另一物质计量数", "", "2")],
                                 examples: [CalcExample(label: "N2 + 3H2",
                                                        values: ["dc": "0.4", "dt": "20",
                                                                 "coefself": "1", "coefother": "3"])]),
                    CalcModeSpec(name: "由 Δn 求速率",
                                 fields: [f("dn", "物质的量变化量 Δn", "mol", "0.8"),
                                          f("vol", "容器体积 V", "L", "2"),
                                          f("dt", "时间 Δt", "s", "20")],
                                 examples: [CalcExample(label: "恒容容器",
                                                        values: ["dn": "0.8", "vol": "2", "dt": "20"])]),
                ],
                compute: { mode, v in try ChemCalc.rate(mode: mode, v: v) }),
            CalcToolSpec(
                id: "thermochem", title: "反应热 ΔH",
                subtitle: "量热法（中和热）与键能估算",
                icon: chemSymbol("thermometer.medium"), group: "气体与能量",
                modes: [
                    CalcModeSpec(name: "量热法",
                                 fields: [f("mass", "溶液质量", "g", "100"),
                                          fs("dt", "温度变化 Δt", "℃", "6.8"),
                                          f("n", "参加反应的物质的量", "mol", "0.05"),
                                          f("cheat", "比热容 c", "J/(g·℃)", "4.18", optional: true)],
                                 examples: [CalcExample(label: "中和热测定",
                                                        values: ["mass": "100", "dt": "6.8", "n": "0.05"])]),
                    CalcModeSpec(name: "键能估算",
                                 fields: [f("broken", "断键吸收总能量", "kJ/mol", "679"),
                                          f("formed", "成键放出总能量", "kJ/mol", "862")],
                                 examples: [CalcExample(label: "H2 + Cl2",
                                                        values: ["broken": "679", "formed": "862"])]),
                ],
                compute: { mode, v in try ChemCalc.thermochem(mode: mode, v: v) }),
            CalcToolSpec(
                id: "electrochem", title: "电化学 · 法拉第定律",
                subtitle: "电量、转移电子、析出质量/气体体积、通电时间",
                icon: "bolt.fill", group: "电化学与结构",
                modes: [
                    CalcModeSpec(name: "求析出质量",
                                 fields: [f("current", "电流 I", "A", "2"),
                                          f("time", "通电时间 t", "s", "965"),
                                          f("molar", "析出物摩尔质量 M", "g/mol", "64"),
                                          f("z", "每摩尔析出物得电子数 z", "mol", "2")],
                                 examples: [CalcExample(label: "电解硫酸铜析铜",
                                                        values: ["current": "2", "time": "965",
                                                                 "molar": "64", "z": "2"])]),
                    CalcModeSpec(name: "求通电时间",
                                 fields: [f("current", "电流 I", "A", "2"),
                                          f("mass", "目标析出质量 m", "g", "0.64"),
                                          f("molar", "析出物摩尔质量 M", "g/mol", "64"),
                                          f("z", "每摩尔析出物得电子数 z", "mol", "2")],
                                 examples: [CalcExample(label: "析铜 0.64 g",
                                                        values: ["current": "2", "mass": "0.64",
                                                                 "molar": "64", "z": "2"])]),
                    CalcModeSpec(name: "求气体体积",
                                 fields: [f("current", "电流 I", "A", "2"),
                                          f("time", "通电时间 t", "s", "965"),
                                          f("per", "每摩尔气体转移电子数", "mol", "2")],
                                 examples: [CalcExample(label: "阴极析氢",
                                                        values: ["current": "2", "time": "965", "per": "2"])]),
                ],
                compute: { mode, v in try ChemCalc.electrochem(mode: mode, v: v) }),
            CalcToolSpec(
                id: "crystal", title: "晶胞密度计算",
                subtitle: "由晶胞参数求密度，或由密度反求边长",
                icon: "cube.fill", group: "电化学与结构",
                modes: [
                    CalcModeSpec(name: "求密度",
                                 fields: [f("molar", "化学式量 M", "g/mol", "58.5"),
                                          f("z", "晶胞中化学式单元数 Z", "个", "4"),
                                          f("a", "晶胞边长 a", "pm", "564")],
                                 examples: [
                                    CalcExample(label: "NaCl 晶胞", values: ["molar": "58.5", "z": "4", "a": "564"]),
                                    CalcExample(label: "CsCl 晶胞", values: ["molar": "168.5", "z": "1", "a": "412"]),
                                 ]),
                    CalcModeSpec(name: "求边长",
                                 fields: [f("molar", "化学式量 M", "g/mol", "58.5"),
                                          f("z", "晶胞中化学式单元数 Z", "个", "4"),
                                          f("rho", "晶体密度 ρ", "g/cm³", "2.16")],
                                 examples: [CalcExample(label: "NaCl 反求",
                                                        values: ["molar": "58.5", "z": "4", "rho": "2.16"])]),
                ],
                compute: { mode, v in try ChemCalc.crystal(mode: mode, v: v) }),
        ]
    }
}
