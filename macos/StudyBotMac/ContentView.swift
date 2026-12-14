// StudyBot Mac — NavigationSplitView 侧边栏 + 六个页面
// 观感：系统 material（ultraThin/regularMaterial）+ 渐变底，macOS 14 可用；
// 不使用 macOS 26 的 glassEffect，也不冒称液态玻璃原生 API。

import SwiftUI
import WebKit

enum SidebarItem: String, CaseIterable, Identifiable {
    case home, exercises, review, formulas, demos, settings
    var id: String { rawValue }
    var title: String {
        switch self {
        case .home: return "首页"
        case .exercises: return "习题"
        case .review: return "复习考点"
        case .formulas: return "公式"
        case .demos: return "演示目录"
        case .settings: return "设置"
        }
    }
    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .exercises: return "pencil.and.list.clipboard"
        case .review: return "book.fill"
        case .formulas: return "function"
        case .demos: return "cube.transparent.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var store: DataStore
    @State private var selection: SidebarItem? = .home

    var body: some View {
        NavigationSplitView {
            List(SidebarItem.allCases, selection: $selection) { item in
                Label {
                    HStack {
                        Text(item.title)
                        Spacer()
                        if item == .exercises, !store.isLoading {
                            Text("\(store.totalQuestions)")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                } icon: {
                    Image(systemName: item.icon)
                }
                .tag(item)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 190, ideal: 220, max: 280)
            .safeAreaInset(edge: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("StudyBot Mac").font(.headline)
                    Text(store.isLoading ? "正在加载离线数据…"
                         : "习题 \(store.totalQuestions) 道 · 考点 \(store.pointCount) 条")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(.ultraThinMaterial)
            }
        } detail: {
            ZStack {
                LinearGradient(colors: [Color.blue.opacity(0.14), Color.purple.opacity(0.10),
                                        Color.clear],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()
                Group {
                    switch selection ?? .home {
                    case .home: HomeView(selection: $selection)
                    case .exercises: ExercisesView()
                    case .review: ReviewView()
                    case .formulas: FormulasView()
                    case .demos: DemosView()
                    case .settings: SettingsView()
                    }
                }
            }
        }
        .frame(minWidth: 980, minHeight: 640)
    }
}

// MARK: - 通用卡片（material 观感）

struct GlassCard<Content: View>: View {
    var content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
            .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
    }
}

struct StatCard: View {
    var title: String
    var value: String
    var subtitle: String
    var icon: String
    var tint: Color
    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 6) {
                Label(title, systemImage: icon).font(.subheadline).foregroundStyle(tint)
                Text(value).font(.system(size: 30, weight: .bold, design: .rounded))
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

struct Chip: View {
    var text: String
    var body: some View {
        Text(text)
            .font(.caption)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(.thinMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
    }
}

// MARK: - 首页

struct HomeView: View {
    @EnvironmentObject private var store: DataStore
    @Binding var selection: SidebarItem?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("StudyBot Mac").font(.system(size: 34, weight: .bold, design: .rounded))
                    Text("新疆新高考 · 物化生辅导系统桌面版，题库与考点全部随包离线。")
                        .foregroundStyle(.secondary)
                }
                if store.isLoading {
                    GlassCard {
                        HStack(spacing: 12) {
                            ProgressView().controlSize(.small)
                            Text("正在解析离线题库（15 包 + 向量库）…")
                        }
                    }
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 14)], spacing: 14) {
                        StatCard(title: "习题总量", value: "\(store.totalQuestions)",
                                 subtitle: "题库包 \(store.packQuestions) + 向量库 \(store.vectorQuestions)",
                                 icon: "pencil.and.list.clipboard", tint: .blue)
                        StatCard(title: "复习考点", value: "\(store.pointCount)",
                                 subtitle: "\(store.moduleCount) 个模块 · \(store.catalog?.subjects.count ?? 0) 科",
                                 icon: "book.fill", tint: .purple)
                        StatCard(title: "公式", value: "\(store.formulas.count)",
                                 subtitle: "可按关键词搜索", icon: "function", tint: .teal)
                        StatCard(title: "演示模型", value: "\(store.demos.count)",
                                 subtitle: "真 3D 标记 \(store.demos.filter { $0.isTrue3D }.count) 个（目录）",
                                 icon: "cube.transparent.fill", tint: .orange)
                        StatCard(title: "已看题目", value: "\(store.viewedIds.count)",
                                 subtitle: "收藏 \(store.favoriteIds.count) 道（本机记录）",
                                 icon: "checkmark.circle.fill", tint: .green)
                    }
                    GlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("习题学科分布").font(.headline)
                            ForEach(store.subjectBreakdown(), id: \.subject) { row in
                                HStack(spacing: 10) {
                                    Text(row.subject).frame(width: 44, alignment: .leading)
                                    GeometryReader { geo in
                                        RoundedRectangle(cornerRadius: 5)
                                            .fill(Color.blue.opacity(0.55))
                                            .frame(width: geo.size.width
                                                   * CGFloat(row.count)
                                                   / CGFloat(max(1, store.totalQuestions)))
                                    }
                                    .frame(height: 10)
                                    Text("\(row.count) 道").font(.caption).foregroundStyle(.secondary)
                                        .frame(width: 76, alignment: .trailing)
                                }
                            }
                            Divider()
                            Text("题型：" + store.typeBreakdown()
                                .map { "\($0.type) \($0.count)" }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    HStack(spacing: 12) {
                        Button("去做习题") { selection = .exercises }
                            .buttonStyle(.borderedProminent).controlSize(.large)
                        Button("查考点") { selection = .review }
                            .buttonStyle(.bordered).controlSize(.large)
                        Button("查公式") { selection = .formulas }
                            .buttonStyle(.bordered).controlSize(.large)
                    }
                    if !store.loadErrors.isEmpty {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 6) {
                                Label("数据加载提示", systemImage: "exclamationmark.triangle")
                                    .font(.headline).foregroundStyle(.orange)
                                ForEach(store.loadErrors, id: \.self) {
                                    Text($0).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
        .navigationTitle("首页")
    }
}

// MARK: - 习题

struct ExercisesView: View {
    @EnvironmentObject private var store: DataStore
    @State private var keyword = ""
    @State private var selectedPackId: String?
    @State private var selectedQuestion: PackQuestion?

    private var searchResults: [PackQuestion] { store.searchQuestions(keyword) }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                TextField("全局搜题：题干 / 章节 / 题号", text: $keyword)
                    .textFieldStyle(.roundedBorder)
                    .padding(12)
                if store.isLoading {
                    Spacer(); ProgressView("加载题库中…"); Spacer()
                } else if !keyword.trimmingCharacters(in: .whitespaces).isEmpty {
                    List(searchResults, selection: $selectedQuestion) { q in
                        QuestionRow(q: q).tag(q)
                    }
                    .overlay(alignment: .bottom) {
                        Text("命中 \(searchResults.count) 道（最多显示 200）")
                            .font(.caption).padding(6)
                            .background(.ultraThinMaterial, in: Capsule()).padding(8)
                    }
                } else {
                    List(store.packs, selection: $selectedPackId) { pack in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(pack.meta.title).font(.headline).lineLimit(2)
                            HStack(spacing: 6) {
                                if let s = pack.meta.subject { Chip(text: s) }
                                Chip(text: "\(pack.questions.count) 道")
                                if pack.id == "vector-bank" { Chip(text: "内置") }
                            }
                            if let ch = pack.meta.chapter {
                                Text(ch).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }
                        }
                        .padding(.vertical, 4)
                        .tag(pack.id)
                    }
                }
            }
            .frame(width: 360)
            .background(.ultraThinMaterial)

            Divider()

            Group {
                if let q = selectedQuestion,
                   !keyword.trimmingCharacters(in: .whitespaces).isEmpty {
                    QuestionDetailView(question: q)
                } else if let pack = store.packs.first(where: { $0.id == selectedPackId }) {
                    PackQuestionsView(pack: pack)
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "pencil.and.list.clipboard")
                            .font(.system(size: 44)).foregroundStyle(.secondary)
                        Text(store.isLoading ? "题库加载中…"
                             : "共 \(store.totalQuestions) 道（15 包 \(store.packQuestions) + 向量库 \(store.vectorQuestions)），选左侧题库包开始。")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle("习题")
    }
}

struct QuestionRow: View {
    @EnvironmentObject private var store: DataStore
    var q: PackQuestion
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Chip(text: q.type)
                if q.hasFigure { Chip(text: "含图") }
                if store.favoriteIds.contains(q.id) {
                    Image(systemName: "star.fill").foregroundStyle(.yellow).font(.caption)
                }
                if store.viewedIds.contains(q.id) {
                    Image(systemName: "checkmark.circle").foregroundStyle(.green).font(.caption)
                }
                Spacer()
                Text(q.id).font(.caption2).foregroundStyle(.secondary)
            }
            Text(cleanMath(q.stem)).lineLimit(2)
            Text(q.chapter).font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
        .padding(.vertical, 3)
    }
}

struct PackQuestionsView: View {
    var pack: LoadedPack
    @State private var keyword = ""
    @State private var selected: PackQuestion?

    private var filtered: [PackQuestion] {
        let k = keyword.trimmingCharacters(in: .whitespaces)
        guard !k.isEmpty else { return pack.questions }
        return pack.questions.filter {
            $0.stem.localizedCaseInsensitiveContains(k)
                || $0.chapter.localizedCaseInsensitiveContains(k)
                || $0.id.localizedCaseInsensitiveContains(k)
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(pack.meta.title).font(.headline).lineLimit(2)
                    Text("\(filtered.count) / \(pack.questions.count) 道")
                        .font(.caption).foregroundStyle(.secondary)
                    TextField("包内搜题", text: $keyword).textFieldStyle(.roundedBorder)
                }
                .padding(12)
                List(filtered, selection: $selected) { q in
                    QuestionRow(q: q).tag(q)
                }
            }
            .frame(width: 340)
            Divider()
            Group {
                if let selected {
                    QuestionDetailView(question: selected)
                } else {
                    Text("选一道题查看题干、选项、答案与解析。")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct QuestionDetailView: View {
    @EnvironmentObject private var store: DataStore
    var question: PackQuestion
    @State private var picked: Set<String> = []
    @State private var showAnswer = false
    @AppStorage("mac.showAnswerByDefault") private var showAnswerByDefault = false
    @AppStorage("mac.questionFontSize") private var fontSize = 15.0

    private var correctLetters: Set<String> {
        Set(question.answer.uppercased().filter { "ABCD".contains($0) }.map(String.init))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    Chip(text: question.subject)
                    Chip(text: question.type)
                    Text(question.id).font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        store.toggleFavorite(question.id)
                    } label: {
                        Image(systemName: store.favoriteIds.contains(question.id)
                              ? "star.fill" : "star")
                    }
                    .help("收藏")
                }
                Text(question.chapter).font(.subheadline).foregroundStyle(.secondary)
                if let setTitle = question.setTitle {
                    Text(setTitle).font(.caption).foregroundStyle(.secondary)
                }
                GlassCard {
                    Text(cleanMath(question.stem))
                        .font(.system(size: fontSize))
                        .textSelection(.enabled)
                        .lineSpacing(5)
                }
                if question.hasFigure, let figure = question.figure {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("题图").font(.headline)
                            FigureWebView(svg: figure).frame(height: 280)
                        }
                    }
                }
                if !question.options.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(question.options.enumerated()), id: \.offset) { idx, opt in
                            let letter = ["A", "B", "C", "D", "E", "F"][min(idx, 5)]
                            Button {
                                if question.type.contains("多选") {
                                    if picked.contains(letter) { picked.remove(letter) }
                                    else { picked.insert(letter) }
                                } else {
                                    picked = [letter]
                                }
                            } label: {
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: picked.contains(letter)
                                          ? "largecircle.fill.circle" : "circle")
                                        .foregroundStyle(picked.contains(letter) ? .blue : .secondary)
                                    Text(cleanMath(opt))
                                        .font(.system(size: fontSize))
                                        .multilineTextAlignment(.leading)
                                    Spacer()
                                    if showAnswer, correctLetters.contains(letter) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.green)
                                    }
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.regularMaterial,
                                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if !picked.isEmpty, !showAnswer {
                        Text(picked == correctLetters ? "选对了 ✓" : "再想想（点下方看答案解析）")
                            .font(.subheadline)
                            .foregroundStyle(picked == correctLetters ? .green : .orange)
                    }
                }
                Button(showAnswer ? "收起答案与解析" : "查看答案与解析") {
                    showAnswer.toggle()
                }
                .buttonStyle(.borderedProminent)
                if showAnswer {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("参考答案").font(.headline)
                            Text(cleanMath(question.answer))
                                .font(.system(size: fontSize)).textSelection(.enabled)
                            Divider()
                            Text("解析").font(.headline)
                            Text(cleanMath(question.analysis))
                                .font(.system(size: fontSize)).textSelection(.enabled).lineSpacing(5)
                            if let source = question.source {
                                Text("来源：\(source)").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .padding(22)
        }
        .onAppear {
            store.markViewed(question.id)
            showAnswer = showAnswerByDefault
        }
        .onChange(of: question.id) { _, _ in
            picked = []
            showAnswer = showAnswerByDefault
            store.markViewed(question.id)
        }
    }
}

/// 题图 SVG 渲染（WKWebView 离线加载原始 SVG 字符串）
struct FigureWebView: NSViewRepresentable {
    var svg: String
    func makeNSView(context: Context) -> WKWebView {
        let view = WKWebView()
        view.setValue(false, forKey: "drawsBackground")
        return view
    }
    func updateNSView(_ view: WKWebView, context: Context) {
        let html = """
        <html><head><meta charset="utf-8"><style>
        body{margin:0;display:flex;align-items:center;justify-content:center;background:transparent}
        svg{max-width:100%;height:auto}
        </style></head><body>\(svg)</body></html>
        """
        view.loadHTMLString(html, baseURL: nil)
    }
}

// MARK: - 复习考点

struct ReviewView: View {
    @EnvironmentObject private var store: DataStore
    @State private var keyword = ""
    @State private var subject = "all"
    @State private var selected: ReviewModule?

    private var filtered: [ReviewModule] {
        let k = keyword.trimmingCharacters(in: .whitespaces)
        return (store.catalog?.modules ?? []).filter { m in
            (subject == "all" || m.subject == subject)
                && (k.isEmpty
                    || m.name.localizedCaseInsensitiveContains(k)
                    || m.chapterGroup.localizedCaseInsensitiveContains(k)
                    || (m.keywords ?? "").localizedCaseInsensitiveContains(k)
                    || m.points.contains { $0.name.localizedCaseInsensitiveContains(k) })
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    TextField("搜考点 / 模块 / 关键词", text: $keyword)
                        .textFieldStyle(.roundedBorder)
                    Picker("学科", selection: $subject) {
                        Text("全部").tag("all")
                        ForEach((store.catalog?.subjects ?? [:]).sorted { $0.key < $1.key },
                                id: \.key) { entry in
                            Text(entry.value).tag(entry.key)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text("\(filtered.count) 个模块 · 共 \(store.pointCount) 条考点")
                        .font(.caption).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(12)
                List(filtered, selection: $selected) { m in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(m.name).font(.headline).lineLimit(1)
                        Text("\(store.catalog?.subjects[m.subject] ?? m.subject) · \(m.chapterGroup) · \(m.points.count) 条考点")
                            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    .padding(.vertical, 3)
                    .tag(m)
                }
            }
            .frame(width: 380)
            .background(.ultraThinMaterial)
            Divider()
            Group {
                if let m = selected {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            Text(m.name).font(.title2.bold())
                            HStack(spacing: 8) {
                                Chip(text: store.catalog?.subjects[m.subject] ?? m.subject)
                                Chip(text: m.chapterGroup)
                                if let f = m.frequency { Chip(text: f) }
                            }
                            if let kw = m.keywords, !kw.isEmpty {
                                Text(kw).foregroundStyle(.secondary)
                            }
                            GlassCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("二级考点（\(m.points.count)）").font(.headline)
                                    ForEach(Array(m.points.enumerated()), id: \.offset) { idx, p in
                                        HStack(alignment: .top, spacing: 8) {
                                            Text("\(idx + 1).").foregroundStyle(.secondary)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(p.name)
                                                if let note = p.note, !note.isEmpty {
                                                    Text(note).font(.caption)
                                                        .foregroundStyle(.secondary)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            if !m.formulas.isEmpty {
                                GlassCard {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("核心公式").font(.headline)
                                        ForEach(m.formulas, id: \.self) { f in
                                            Text(cleanMath(f))
                                                .font(.system(.body, design: .monospaced))
                                                .textSelection(.enabled)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(22)
                    }
                } else {
                    Text("选左侧模块查看考点与公式。")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle("复习考点")
    }
}

// MARK: - 公式

struct FormulasView: View {
    @EnvironmentObject private var store: DataStore
    @State private var keyword = ""
    @State private var subject = "all"

    private var filtered: [FormulaItem] {
        let k = keyword.trimmingCharacters(in: .whitespaces)
        return store.formulas.filter { f in
            (subject == "all" || f.subject == subject)
                && (k.isEmpty
                    || f.name.localizedCaseInsensitiveContains(k)
                    || f.topic.localizedCaseInsensitiveContains(k)
                    || f.latex.localizedCaseInsensitiveContains(k))
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                TextField("搜公式：如 等差数列 / 库仑", text: $keyword)
                    .textFieldStyle(.roundedBorder)
                Picker("学科", selection: $subject) {
                    Text("全部").tag("all")
                    Text("数学").tag("math")
                    Text("物理").tag("physics")
                    Text("化学").tag("chem")
                }
                .pickerStyle(.segmented)
                .frame(width: 340)
            }
            .padding(14)
            .background(.ultraThinMaterial)
            List(filtered) { f in
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text(f.name).font(.headline)
                        Chip(text: f.topic)
                        if let g = f.grade { Chip(text: g) }
                    }
                    Text(cleanMath(f.latex))
                        .font(.system(size: 17, design: .monospaced))
                        .textSelection(.enabled)
                    if let cond = f.cond, !cond.isEmpty {
                        Text("条件：\(cleanMath(cond))").font(.caption).foregroundStyle(.secondary)
                    }
                    if let note = f.note, !note.isEmpty {
                        Text(note).font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 5)
            }
            .overlay(alignment: .bottomTrailing) {
                Text("\(filtered.count) / \(store.formulas.count) 条")
                    .font(.caption).padding(6)
                    .background(.ultraThinMaterial, in: Capsule()).padding(10)
            }
        }
        .navigationTitle("公式")
    }
}

// MARK: - 演示目录

struct DemosView: View {
    @EnvironmentObject private var store: DataStore
    @State private var keyword = ""
    @State private var selected: DemoEntry?

    private var filtered: [DemoEntry] {
        let k = keyword.trimmingCharacters(in: .whitespaces)
        guard !k.isEmpty else { return store.demos }
        return store.demos.filter {
            $0.name.localizedCaseInsensitiveContains(k)
                || ($0.kw ?? "").localizedCaseInsensitiveContains(k)
                || ($0.point ?? "").localizedCaseInsensitiveContains(k)
                || ($0.aliases ?? []).contains { $0.localizedCaseInsensitiveContains(k) }
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    TextField("搜演示模型", text: $keyword).textFieldStyle(.roundedBorder)
                    Text("\(filtered.count) / \(store.demos.count) 个模型（真 3D 标记 \(store.demos.filter { $0.isTrue3D }.count)）")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(12)
                List(filtered, selection: $selected) { d in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(d.name).font(.headline).lineLimit(1)
                        HStack(spacing: 6) {
                            Chip(text: d.subject)
                            Chip(text: d.isTrue3D ? "真 3D" : "2D")
                            if let g = d.grade { Chip(text: g) }
                        }
                    }
                    .padding(.vertical, 3)
                    .tag(d)
                }
            }
            .frame(width: 360)
            .background(.ultraThinMaterial)
            Divider()
            Group {
                if let d = selected {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            Text(d.name).font(.title2.bold())
                            HStack(spacing: 8) {
                                Chip(text: d.subject)
                                Chip(text: d.kind)
                                Chip(text: d.isTrue3D ? "真 3D（SceneKit）" : "2D 图示")
                                if let g = d.grade { Chip(text: g) }
                            }
                            if let desc = d.desc, !desc.isEmpty {
                                GlassCard { Text(desc).lineSpacing(5).textSelection(.enabled) }
                            }
                            if let formula = d.formula, !formula.isEmpty {
                                GlassCard {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("公式").font(.headline)
                                        Text(cleanMath(formula))
                                            .font(.system(.body, design: .monospaced))
                                            .textSelection(.enabled)
                                    }
                                }
                            }
                            if let point = d.point, !point.isEmpty {
                                GlassCard {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("对应考点").font(.headline)
                                        Text(point)
                                    }
                                }
                            }
                            if let params = d.params, !params.isEmpty {
                                GlassCard {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("可调参数（\(params.count)）").font(.headline)
                                        ForEach(params, id: \.k) { p in
                                            Text("\(p.label)：\(p.min) ~ \(p.max)，默认 \(p.def)")
                                                .font(.callout)
                                        }
                                    }
                                }
                            }
                            Text("说明：Mac 版当前提供演示目录检索与参数说明；3D 场景渲染请在 iOS / Android 版打开同一模型。")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .padding(22)
                    }
                } else {
                    Text("选左侧模型查看说明。")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle("演示目录")
    }
}

// MARK: - 设置

struct SettingsView: View {
    @EnvironmentObject private var store: DataStore
    @AppStorage("mac.appearance") private var appearance = "system"
    @AppStorage("mac.showAnswerByDefault") private var showAnswerByDefault = false
    @AppStorage("mac.questionFontSize") private var fontSize = 15.0
    @State private var confirmReset = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("设置").font(.title2.bold())
                GlassCard {
                    VStack(alignment: .leading, spacing: 14) {
                        Picker("外观", selection: $appearance) {
                            Text("跟随系统").tag("system")
                            Text("浅色").tag("light")
                            Text("深色").tag("dark")
                        }
                        .pickerStyle(.segmented)
                        Toggle("打开题目时默认显示答案与解析", isOn: $showAnswerByDefault)
                        HStack {
                            Text("题目字号 \(Int(fontSize))")
                            Slider(value: $fontSize, in: 13...22, step: 1)
                        }
                    }
                }
                GlassCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("本机数据").font(.headline)
                        Text("已看 \(store.viewedIds.count) 道 · 收藏 \(store.favoriteIds.count) 道 · 题库 \(store.totalQuestions) 道（全部离线随包）")
                            .foregroundStyle(.secondary)
                        Button("清空已看与收藏记录", role: .destructive) { confirmReset = true }
                    }
                }
                GlassCard {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("关于").font(.headline)
                        Text("StudyBot Mac 11.0.0 · macOS 14+ 原生 SwiftUI（NavigationSplitView + 系统 material 观感）。")
                        Text("习题 9115 道 = 15 个题库包 8996 道 + 向量库 119 道，全部随包离线，不再依赖下载。")
                            .foregroundStyle(.secondary)
                        if !store.loadErrors.isEmpty {
                            Divider()
                            ForEach(store.loadErrors, id: \.self) {
                                Text($0).font(.caption).foregroundStyle(.orange)
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
        .navigationTitle("设置")
        .alert("清空本机记录？", isPresented: $confirmReset) {
            Button("取消", role: .cancel) {}
            Button("清空", role: .destructive) {
                store.viewedIds = []
                store.favoriteIds = []
                UserDefaults.standard.removeObject(forKey: "mac.viewedQuestionIds")
                UserDefaults.standard.removeObject(forKey: "mac.favoriteQuestionIds")
            }
        } message: {
            Text("只清已看与收藏标记，不影响题库数据。")
        }
    }
}
