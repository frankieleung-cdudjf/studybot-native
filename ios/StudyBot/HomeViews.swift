// StudyBot v9 — 首页：五科卡片 → 册 → 章节 → 模块 → 考点五段式详情，
// 以及公式搜索、图形演示、浏览器入口、+ 菜单（拍照 / 相册）。

import SwiftUI
import UIKit
import PhotosUI
import AVFoundation
import WebKit

struct HomeView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var favorites: FavoritesStore
    @State private var query = ""
    @State private var showPhotoSolve = false
    @State private var photoSource: PhotoSource = .library

    var filteredModules: [ReviewModule] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty, let catalog = store.catalog else { return [] }
        return catalog.modules.filter {
            $0.name.contains(q) || ($0.keywords ?? "").contains(q) || $0.chapter.contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // 搜索栏：关键词即时筛选模块（液态玻璃输入框）
                    TextField("搜索考点 / 模块，例如：电场、椭圆", text: $query)
                        .glassField()
                        .padding(.horizontal)

                    if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                        if filteredModules.isEmpty {
                            EmptyStateView(text: "没有找到与“\(query)”相关的模块", systemImage: "magnifyingglass")
                        } else {
                            VStack(alignment: .leading, spacing: 8) {
                                SectionHeader(title: "搜索结果（\(filteredModules.count) 个模块）")
                                ForEach(filteredModules) { m in
                                    NavigationLink(destination: ModuleDetailView(module: m)) {
                                        ModuleRowView(module: m)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "五科复习")
                                .padding(.horizontal)
                            LazyVGrid(columns: DeviceAdapt.columnsForCurrentWidth(), spacing: 12) {
                                ForEach(store.subjectOrder, id: \.self) { key in
                                    NavigationLink(destination: SubjectBooksView(subjectKey: key)) {
                                        SubjectCardView(subjectKey: key)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal)
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "工具")
                                .padding(.horizontal)
                            VStack(spacing: 0) {
                                NavigationLink(destination: FormulaSearchView()) {
                                    ToolRowView(icon: "function", title: "公式搜索", subtitle: "\(store.formulas.count) 条基础公式，关键词速查")
                                }
                                Divider().padding(.leading, 52)
                                NavigationLink(destination: DemosView().hideFloatingTabBarOnDetail()) {
                                    ToolRowView(icon: "waveform.path.ecg", title: "图形演示", subtitle: "函数 / 物理 / 化学 / 生物 / 地理动态模型")
                                }
                                Divider().padding(.leading, 52)
                                NavigationLink(destination: BrowserHomeView()) {
                                    ToolRowView(icon: "globe", title: "内置浏览器", subtitle: "Bing / 百度可切换，App 内打开")
                                }
                            }
                            .glassCard()
                            .padding(.horizontal)

                            Menu {
                                Button { photoSource = .camera; showPhotoSolve = true } label: {
                                    Label("拍照", systemImage: "camera.fill")
                                }
                                Button { photoSource = .library; showPhotoSolve = true } label: {
                                    Label("相册", systemImage: "photo.fill")
                                }
                            } label: {
                                Label("拍照解题", systemImage: "plus.circle.fill")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(GlassProminentButtonStyle())
                            .padding(.horizontal)
                            Text("拍照解题需在“我的 → 设置”中填写 API Key（DeepSeek / 豆包），填好后点“开始解题”即可在线解出完整解析。")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal)
                        }
                    }
                }
                .padding(.vertical, 12)
            }
            .tabBarAutoHide()
            .floatingTabClearance()
            .background(GlassBackground())
            .navigationTitle("StudyBot")
            .glassNavBar()
            .sheet(isPresented: $showPhotoSolve) {
                PhotoSolveView(source: photoSource)
            }
        }
    }
}

struct SubjectCardView: View {
    var subjectKey: String
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var favorites: FavoritesStore

    var body: some View {
        let modules = store.modules(for: subjectKey)
        let studied = modules.filter { favorites.studiedModuleIds.contains($0.id) }.count
        let total = modules.count
        let progress = total > 0 ? Double(studied) / Double(total) : 0
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(store.subjectName(subjectKey))
                    .font(.title3.bold())
                Spacer()
                Image(systemName: subjectIcon(subjectKey))
                    .foregroundStyle(.blue)
            }
            Text("\(total) 个模块 · \(store.pointsCount(for: subjectKey)) 个考点")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ProgressView(value: progress)
                .tint(.blue)
            Text("已学 \(studied)/\(total)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 14)
    }

    private func subjectIcon(_ key: String) -> String {
        ["physics": "bolt.fill", "math": "function", "chem": "flask.fill",
         "bio": "leaf.fill", "geo": "globe.asia.australia.fill"][key] ?? "book.fill"
    }
}

struct ModuleRowView: View {
    var module: ReviewModule
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(module.name).font(.headline)
            Text("\(module.chapter) · \(module.frequency ?? "") · \(module.points.count) 个考点")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ToolRowView: View {
    var icon: String
    var title: String
    var subtitle: String
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.blue)
                .frame(minWidth: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
        }
        .padding()
        .frame(minHeight: 44)
    }
}

// MARK: - 册 → 章节 → 模块

struct SubjectBooksView: View {
    var subjectKey: String
    @EnvironmentObject private var store: DataStore

    var body: some View {
        let books = groupModulesByBook(store.modules(for: subjectKey))
        List {
            if books.isEmpty {
                EmptyStateView(text: "该学科暂无模块数据", systemImage: "book.closed")
            }
            ForEach(books) { book in
                Section(header: Text(book.book)) {
                    ForEach(book.chapters) { chapter in
                        NavigationLink(destination: ChapterModulesView(subjectKey: subjectKey, chapter: chapter)) {
                            HStack {
                                Text(chapter.name)
                                Spacer()
                                Text("\(chapter.modules.count) 个模块")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(minHeight: 44)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(GlassBackground())
        .navigationTitle(store.subjectName(subjectKey))
        .hideFloatingTabBarOnDetail()
    }
}

struct ChapterModulesView: View {
    var subjectKey: String
    var chapter: ChapterGroup

    var body: some View {
        List {
            ForEach(chapter.modules) { m in
                NavigationLink(destination: ModuleDetailView(module: m)) {
                    ModuleRowView(module: m)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(GlassBackground())
        .navigationTitle(chapter.name)
        .hideFloatingTabBarOnDetail()
    }
}

// MARK: - 模块详情（五段式：核心结论 / 要点 / 公式 / 关键词 / 考频）

// MARK: - 模块详情：考点五段式
// 版式与网页版一致：标题“考点 <id>·<模块名>”；模块下每条二级考点点开即是五段式全文
//（网页版点开展开考点）；公式/关键词/考频保留在模块级；“标记为已学”不变。
struct ModuleDetailView: View {
    var module: ReviewModule
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var favorites: FavoritesStore
    @State private var showStudiedToast = false
    @State private var expandedPoints: Set<String> = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(module.name).font(.title2.bold())
                    Text("\(module.chapter) · \(module.chapterGroup)")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Group {
                    Text("考点（\(module.points.count)）").font(.headline)
                    ForEach(Array(module.points.enumerated()), id: \.offset) { idx, p in
                        let key = "\(module.id)-\(idx + 1)"
                        VStack(alignment: .leading, spacing: 0) {
                            Button {
                                if expandedPoints.contains(key) { expandedPoints.remove(key) }
                                else { expandedPoints.insert(key) }
                            } label: {
                                HStack(alignment: .top, spacing: 8) {
                                    Text(p.name)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Image(systemName: "chevron.down")
                                        .font(.footnote.bold())
                                        .foregroundStyle(.secondary)
                                        .rotationEffect(.degrees(expandedPoints.contains(key) ? 180 : 0))
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if let note = p.note, !note.isEmpty {
                                Text(note).font(.footnote).foregroundStyle(.secondary)
                                    .padding(.top, 2)
                            }
                            if expandedPoints.contains(key) {
                                if let lesson = store.lesson(moduleId: module.id, pointIndex: idx + 1) {
                                    LessonFivePartView(lesson: lesson)
                                        .padding(.top, 12)
                                } else if store.lessonsLoaded {
                                    Text("本考点五段式内容缺失（review-lessons.json 中无 \(key)）。")
                                        .font(.footnote).foregroundStyle(.red)
                                        .padding(.top, 12)
                                } else {
                                    ProgressView("五段式内容加载中…")
                                        .padding(.top, 12)
                                }
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(cornerRadius: 12)
                    }
                }
                Group {
                    Text("公式").font(.headline)
                    if module.formulas.isEmpty {
                        Text("本模块无公式。").foregroundStyle(.secondary)
                    } else {
                        // 模块公式多为散文式长句（含 _ ^ 记号时转 Unicode 上下标），用可换行文本
                        ForEach(module.formulas, id: \.self) { f in
                            Text(LatexRenderer.renderMixed(f))
                                .padding(8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .glassCard(cornerRadius: 8)
                        }
                    }
                }
                Group {
                    Text("关键词").font(.headline)
                    Text(module.keywords ?? "—").foregroundStyle(.secondary)
                    Text("考频").font(.headline)
                    Text(module.frequency ?? "—").foregroundStyle(.secondary)
                }
                Button {
                    favorites.markStudied(moduleId: module.id)
                    showStudiedToast = true
                } label: {
                    Label(favorites.studiedModuleIds.contains(module.id) ? "已标记为已学" : "标记为已学",
                          systemImage: favorites.studiedModuleIds.contains(module.id) ? "checkmark.circle.fill" : "checkmark.circle")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(GlassProminentButtonStyle())
                .disabled(favorites.studiedModuleIds.contains(module.id))
                if showStudiedToast {
                    Text("已记录，首页进度已更新。").font(.footnote).foregroundStyle(.secondary)
                }
            }
            .padding()
            .background(GlassBackground())
        }
        .navigationTitle("考点 \(module.id)·\(module.name)")
        .navigationBarTitleDisplayMode(.inline)
        .hideFloatingTabBarOnDetail()
        .task { store.ensureLessonsLoaded() }
    }
}

// MARK: - 考点五段式全文（版式与网页版 pointBodyHTML 一致）
// 核心结论 → 推导过程/原理阐释（+理解技巧蓝框）→ 形象图示（SVG 图卡+图注）
// → 对应例题（可折叠解答+点评）→ 本节方程式（仅 210 条有）→ 易错提醒。
// 正文一律走 v9.1 原生 LaTeX 解析器 LatexRenderer.renderMixed，不露 LaTeX 源码。
struct LessonFivePartView: View {
    var lesson: ReviewLesson
    @State private var showSolution = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            LessonSection(label: "核心结论") {
                Text(LatexRenderer.renderMixed(lesson.conclusion))
            }
            LessonSection(label: lesson.stepsTitle) {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(lesson.steps.enumerated()), id: \.offset) { _, s in
                        Text(LatexRenderer.renderMixed(s))
                    }
                    HStack(alignment: .top, spacing: 0) {
                        Text("理解技巧：").bold().foregroundStyle(.blue)
                        Text(LatexRenderer.renderMixed(lesson.tip))
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 11))
                }
            }
            LessonSection(label: "形象图示") {
                VStack(alignment: .leading, spacing: 0) {
                    FigureSVGView(svg: lesson.figureSvg)
                    Divider()
                    Text(lesson.figureCaption)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                        .padding(8)
                }
                .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.14), lineWidth: 1))
            }
            LessonSection(label: "对应例题") {
                VStack(alignment: .leading, spacing: 10) {
                    Text(LatexRenderer.renderMixed(lesson.example.q))
                    Button {
                        showSolution.toggle()
                    } label: {
                        HStack(spacing: 5) {
                            Text(showSolution ? "收起解答" : "查看解答")
                            Image(systemName: "chevron.down")
                                .rotationEffect(.degrees(showSolution ? 180 : 0))
                        }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.blue)
                    }
                    .buttonStyle(.plain)
                    .frame(minHeight: 40, alignment: .leading)
                    if showSolution {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(Array(lesson.example.sol.enumerated()), id: \.offset) { _, s in
                                Text(LatexRenderer.renderMixed(s))
                            }
                            HStack(alignment: .top, spacing: 0) {
                                Text("点评：").bold().foregroundStyle(.blue)
                                Text(LatexRenderer.renderMixed(lesson.example.comment))
                            }
                        }
                    }
                }
            }
            if let eqs = lesson.eqs, !eqs.isEmpty {
                LessonSection(label: "本节方程式") {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(eqs.enumerated()), id: \.offset) { _, e in
                            Text(LatexRenderer.renderMixed(e.eq) + (e.note.map { "（\($0)）" } ?? ""))
                        }
                    }
                }
            }
            HStack(alignment: .top, spacing: 0) {
                Text("易错提醒：").bold()
                Text(LatexRenderer.renderMixed(lesson.pitfall.removingPitfallPrefix()))
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.red.opacity(0.07), in: RoundedRectangle(cornerRadius: 11))
        }
        .font(.system(size: 15))
    }
}

private struct LessonSection<Content: View>: View {
    var label: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).font(.system(size: 13, weight: .bold)).foregroundStyle(.blue)
            content()
        }
    }
}

private extension String {
    /// 网页版点评/易错渲染时去掉 pitfall 开头的“易错：”（正文里已由“易错提醒：”标题承担）
    func removingPitfallPrefix() -> String {
        hasPrefix("易错：") ? String(dropFirst(3)) : self
    }
}

// MARK: - 原始 SVG 图示渲染
// SwiftUI 无法原生渲染 SVG：每展开一个考点只建一个 WKWebView 承载该考点的一张图
//（公式仍走原生 LaTeX 解析器，不用 WebView；v9.1 不用 WKWebView+KaTeX 是针对几十条
// 公式列表的性能取舍，单张静态图不在此列）。图卡白底（与网页版 .figbox 一致，
// 深色模式也保持白底以保真），高度按 SVG viewBox 宽高比算出，不裁切、不拉伸。
struct FigureSVGView: View {
    var svg: String

    /// viewBox 宽高比（题图 360 宽、考点图 320 宽均可）；解析失败默认 320/180
    private var svgAspect: CGFloat {
        guard let start = svg.range(of: "viewBox=\"") else { return 320 / 180 }
        let rest = svg[start.upperBound...]
        guard let end = rest.firstIndex(of: "\"") else { return 320 / 180 }
        let parts = rest[..<end].split(separator: " ").compactMap { Double($0) }
        guard parts.count == 4, parts[2] > 0, parts[3] > 0 else { return 320 / 180 }
        return CGFloat(parts[2] / parts[3])
    }

    private static func html(for svg: String) -> String {
        "<html><head><meta name=\"viewport\" content=\"width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no\"><style>html,body{margin:0;padding:0;background:#fff}svg{width:100%;height:auto;display:block}</style></head><body>\(svg)</body></html>"
    }

    var body: some View {
        SVGWebView(html: Self.html(for: svg))
            .frame(maxWidth: .infinity)
            .aspectRatio(svgAspect, contentMode: .fit)
            .background(Color.white)
            .accessibilityLabel("形象图示")
    }
}

private struct SVGWebView: UIViewRepresentable {
    var html: String

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.isOpaque = false
        webView.backgroundColor = .white
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.isUserInteractionEnabled = false
        webView.loadHTMLString(html, baseURL: nil)
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

// MARK: - 公式搜索（条数以 formulas.json 实测为准，表格展示）

struct FormulaSearchView: View {
    @EnvironmentObject private var store: DataStore
    @State private var query = ""
    @State private var subjectFilter = "全部"

    var subjects: [String] {
        var s = ["全部"]
        s += store.subjectOrder.map { store.subjectName($0) }
        return s
    }

    var filtered: [FormulaItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return store.formulas.filter { f in
            let subjectOK = subjectFilter == "全部" || store.subjectName(f.subject) == subjectFilter
            guard subjectOK else { return false }
            guard !q.isEmpty else { return true }
            return f.name.contains(q) || f.topic.contains(q) || f.latex.contains(q)
                || (f.note ?? "").contains(q) || store.subjectName(f.subject).contains(q)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            TextField("搜索公式，例如：等差数列、动能定理", text: $query)
                .glassField()
                .padding()
            Picker("学科", selection: $subjectFilter) {
                ForEach(subjects, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            List {
                if filtered.isEmpty {
                    EmptyStateView(text: "没有找到相关公式", systemImage: "function")
                }
                ForEach(filtered) { f in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(f.name).font(.headline)
                            Spacer()
                            Text(store.subjectName(f.subject))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        // v9.1：LaTeX 源码不再原文显示，统一走 MathFormulaView 真排版
                        MathFormulaView(latex: f.latex)
                            .padding(6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .glassCard(cornerRadius: 8)
                        Text(LatexRenderer.renderMixed("\(f.topic)\(f.cond.map { " · \($0)" } ?? "")\(f.note.map { " · \($0)" } ?? "")"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(Color.clear)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .background(GlassBackground())
        .navigationTitle("公式搜索")
        .glassNavBar()
        .hideFloatingTabBarOnDetail()
    }
}

// MARK: - 拍照解题（PHPicker + Camera；接通 DeepSeek / 豆包在线解题）
//
// v9.6 Lane 5 根因修复：
// R1 旧版有 Key 也不联网，只显示“在线解题接口尚未接入本版本”占位。
//    现由 PhotoSolveService 真正调接口（DeepSeek 文字 / 豆包图文）。
// R2 旧版 .onAppear 每次出现都弹选择器：取消选择器后视图再次出现会立刻
//    重新弹出，陷入循环。现用 didPresentPicker 只弹一次。
// R3 旧版无相机设备（模拟器）仍创建 UIImagePickerController(.camera)，
//    弹出即崩溃。现先查 isSourceTypeAvailable(.camera)。
// R4 旧版读图失败静默无反应。现把失败写进 statusMessage。
// R5 旧版无加载态、无重试、无结果页。现为完整状态机：未配 Key / 就绪 /
//    解题中（防重复点击）/ 报错可重试 / 结果按答题卡标准分段呈现。

enum PhotoSource { case camera, library }

struct PhotoSolveView: View {
    var source: PhotoSource
    @EnvironmentObject private var favorites: FavoritesStore
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var showPicker = false
    @State private var didPresentPicker = false
    @State private var cameraDenied = false
    @State private var cameraUnavailable = false
    @State private var statusMessage = ""
    @State private var isSolving = false
    @State private var solveError: String?
    @State private var result: PhotoSolveResult?

    private var hasKey: Bool {
        !favorites.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 320)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else {
                        EmptyStateView(text: "请选择或拍摄一道题目照片", systemImage: "photo")
                    }

                    if !hasKey {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("尚未配置 API Key", systemImage: "key.fill")
                                .font(.headline)
                            Text("拍照解题需要你自己的 DeepSeek / 豆包 API Key。请先到“我的 → 设置”中填写 Key（只保存在本机），填写后回到本页点“开始解题”。")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .glassCard(cornerRadius: 12)
                    } else if let result {
                        PhotoSolveResultView(result: result)
                    } else if isSolving {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                ProgressView()
                                Text("正在识别并解题…").font(.headline)
                            }
                            Text("先本机识别题干文字，再用\(favorites.apiProvider)在线解题，约需 10–60 秒，请勿退出本页。")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .glassCard(cornerRadius: 12)
                    } else if let solveError {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("解题失败", systemImage: "exclamationmark.triangle.fill")
                                .font(.headline)
                                .foregroundStyle(.red)
                            Text(solveError)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Button("重试") { Task { await solve() } }
                                .frame(minHeight: 44)
                                .disabled(image == nil)
                        }
                        .padding()
                        .glassCard(cornerRadius: 12)
                    } else if image != nil {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("已配置 \(favorites.apiProvider) Key", systemImage: "checkmark.circle.fill")
                                .font(.headline)
                            Text("点“开始解题”后，本机先识别题干，再用你的 Key 调\(favorites.apiProvider)在线解题，按高考答题卡标准给出完整解析。")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .glassCard(cornerRadius: 12)
                    }

                    if !statusMessage.isEmpty {
                        Text(statusMessage).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .background(GlassBackground())
            .navigationTitle("拍照解题")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("完成") { dismiss() }
                        .frame(minHeight: 44)
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 10) {
                    Button {
                        Task { await solve() }
                    } label: {
                        if isSolving {
                            ProgressView()
                        } else {
                            Text("开始解题")
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .buttonStyle(GlassProminentButtonStyle())
                    .disabled(image == nil || isSolving || !hasKey)
                    Button("重新选择照片") { showPicker = true }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .buttonStyle(.bordered)
                        .disabled(isSolving)
                }
                .padding()
                .background(.ultraThinMaterial)
            }
            .onAppear {
                // 只弹一次选择器：取消后视图再次出现不再重弹（修 R2）。
                guard !didPresentPicker else { return }
                didPresentPicker = true
                if source == .camera {
                    guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
                        cameraUnavailable = true
                        return
                    }
                    // 权限提前申请：无权限不弹相机，直接提示去设置
                    CameraPickerView.requestAccess { granted in
                        Task { @MainActor in
                            if granted { showPicker = true } else { cameraDenied = true }
                        }
                    }
                } else {
                    showPicker = true
                }
            }
            .sheet(isPresented: $showPicker) {
                if source == .library {
                    PhotoPickerView(image: $image, message: $statusMessage)
                } else {
                    CameraPickerView(image: $image, denied: $cameraDenied, message: $statusMessage)
                }
            }
            .alert("无法使用相机", isPresented: $cameraDenied) {
                Button("去设置开启") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("请在系统设置中允许 StudyBot 使用相机，或改用相册选择照片。")
            }
            .alert("此设备没有相机", isPresented: $cameraUnavailable) {
                Button("改用相册") {
                    showPicker = true
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("当前设备没有可用相机，请改用相册选择照片解题。")
            }
            .onChange(of: image) { _, _ in
                // 换图后清空旧结果与报错，避免旧解析配新图
                result = nil
                solveError = nil
            }
        }
    }

    @MainActor
    private func solve() async {
        guard let image, !isSolving, hasKey else { return }
        isSolving = true
        solveError = nil
        result = nil
        do {
            let solved = try await PhotoSolveService.solve(
                image: image,
                provider: favorites.apiProvider,
                apiKey: favorites.apiKey,
                model: favorites.apiModel)
            result = solved
        } catch {
            solveError = error.localizedDescription
        }
        isSolving = false
    }
}

// MARK: - 拍照解题结果（高考答题卡标准分段呈现）

struct PhotoSolveResultView: View {
    var result: PhotoSolveResult

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // v9.9 Lane C（B-V99-4）：部分 JSON 不抛错，渲染已有段并提示缺失段。
            if !result.isComplete {
                VStack(alignment: .leading, spacing: 8) {
                    Label("本次解析不完整", systemImage: "exclamationmark.triangle.fill")
                        .font(.headline)
                    Text("缺失：\(result.missingSegments.joined(separator: "、"))。可点“重试”重新解题，或换一张更清晰的照片。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .glassCard(cornerRadius: 12)
            }
            if !result.subject.isEmpty {
                Label(result.subject, systemImage: "book.fill")
                    .font(.headline)
            }
            if !result.question.isEmpty {
                resultSection(title: "识别题干", systemImage: "doc.text.fill") {
                    Text(result.question).font(.subheadline)
                }
            }
            if !result.analysis.isEmpty {
                resultSection(title: "思路分析", systemImage: "lightbulb.fill") {
                    Text(result.analysis).font(.subheadline)
                }
            }
            if !result.solutionSteps.isEmpty {
                resultSection(title: "完整解答", systemImage: "pencil.and.list.clipboard") {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(result.solutionSteps.enumerated()), id: \.offset) { _, step in
                            Text(step).font(.subheadline)
                        }
                    }
                }
            }
            if !result.conclusion.isEmpty {
                resultSection(title: "结论", systemImage: "checkmark.seal.fill") {
                    Text(result.conclusion).font(.subheadline).bold()
                }
            }
            if !result.scorePoints.isEmpty {
                resultSection(title: "得分点", systemImage: "star.fill") {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(result.scorePoints, id: \.self) { point in
                            Text("• \(point)").font(.subheadline)
                        }
                    }
                }
            }
            if !result.pitfalls.isEmpty {
                resultSection(title: "易错点", systemImage: "exclamationmark.circle.fill") {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(result.pitfalls, id: \.self) { pitfall in
                            Text("• \(pitfall)").font(.subheadline)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func resultSection<Content: View>(title: String, systemImage: String,
                                              @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: systemImage).font(.headline)
            content()
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 12)
    }
}

struct PhotoPickerView: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Binding var message: String

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: PhotoPickerView
        init(_ parent: PhotoPickerView) { self.parent = parent }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider,
                  provider.canLoadObject(ofClass: UIImage.self) else {
                // 用户取消不提示；有结果却读不出来才提示（修 R4）
                if !results.isEmpty {
                    Task { @MainActor in self.parent.message = "读取照片失败，请重新选择。" }
                }
                return
            }
            provider.loadObject(ofClass: UIImage.self) { obj, _ in
                guard let img = obj as? UIImage else {
                    Task { @MainActor in self.parent.message = "读取照片失败，请重新选择。" }
                    return
                }
                Task { @MainActor in self.parent.image = img }
            }
        }
    }
}

struct CameraPickerView: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Binding var denied: Bool
    @Binding var message: String

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPickerView
        init(_ parent: CameraPickerView) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            picker.dismiss(animated: true)
            if let img = info[.originalImage] as? UIImage {
                Task { @MainActor in self.parent.image = img }
            } else {
                Task { @MainActor in self.parent.message = "拍照失败，未获取到图片，请重试。" }
            }
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
            Task { @MainActor in self.parent.message = "已取消拍摄，可改用相册选择照片。" }
        }
    }

    // 相机权限提前申请：无权限时不直接弹相机，改为提示
    static func requestAccess(completion: @escaping (Bool) -> Void) {
        AVCaptureDevice.requestAccess(for: .video, completionHandler: completion)
    }
}
