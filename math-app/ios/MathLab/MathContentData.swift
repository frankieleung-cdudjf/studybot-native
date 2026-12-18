import Foundation
import SwiftUI
import WebKit

// MARK: - 线D内容数据层（math-data.json schemaVersion 2）
// 考点463五段式 / 公式127 / 例题336 / 考场解析386 / 计算工具28 / 搜索1245。
// 宽容解码：整组缺失或单条损坏只跳过，不白屏不崩溃；加载失败回退硬编码。

struct ContentFivePart: Decodable, Hashable {
    struct Diagram: Decodable, Hashable {
        var kind: String = ""
        var caption: String = ""
        var svg: String = ""
        var standard: String = ""
    }
    struct Example: Decodable, Hashable {
        var question: String = ""
        var solution: [String] = []
        var comment: String = ""
        var revealPolicy: String = ""
    }
    var core: [String] = []
    var derivation: [String] = []
    var diagram: Diagram = Diagram()
    var example: Example = Example()
    var pitfalls: [String] = []
}

struct ContentSubPoint: Decodable, Identifiable, Hashable {
    var id: String
    var moduleId: String = ""
    var name: String = ""
    var note: String = ""
    var book: String = ""
    var chapter: String = ""
    var moduleName: String = ""
    var keywords: String = ""
    var fivePart: ContentFivePart = ContentFivePart()
    /// 本考点练习题（真题优先、原创次之、模拟最后排序）
    var practiceExampleIds: [String] = []
    var practiceSourceSummary: String = ""

    enum CodingKeys: String, CodingKey {
        case id, moduleId, name, note, book, chapter, moduleName, keywords, fivePart
        case practiceExampleIds, practiceSourceSummary
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        moduleId = (try? c.decodeIfPresent(String.self, forKey: .moduleId)) ?? nil ?? ""
        name = (try? c.decodeIfPresent(String.self, forKey: .name)) ?? nil ?? ""
        note = (try? c.decodeIfPresent(String.self, forKey: .note)) ?? nil ?? ""
        book = (try? c.decodeIfPresent(String.self, forKey: .book)) ?? nil ?? ""
        chapter = (try? c.decodeIfPresent(String.self, forKey: .chapter)) ?? nil ?? ""
        moduleName = (try? c.decodeIfPresent(String.self, forKey: .moduleName)) ?? nil ?? ""
        keywords = (try? c.decodeIfPresent(String.self, forKey: .keywords)) ?? nil ?? ""
        fivePart = (try? c.decodeIfPresent(ContentFivePart.self, forKey: .fivePart)) ?? nil ?? ContentFivePart()
        practiceExampleIds = ((try? c.decodeIfPresent([String].self, forKey: .practiceExampleIds)) ?? nil) ?? []
        practiceSourceSummary = (try? c.decodeIfPresent(String.self, forKey: .practiceSourceSummary)) ?? nil ?? ""
    }
    static func == (lhs: ContentSubPoint, rhs: ContentSubPoint) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct ContentModule: Decodable, Identifiable {
    var id: String
    var name: String = ""
    var book: String = ""
    var chapter: String = ""
    var frequency: String = ""
    var keywords: String = ""
    /// 节（模块）公式清单（思维导图公式节点用，349 条）
    var formulas: [String] = []
    var subPoints: [ContentSubPoint] = []
    enum CodingKeys: String, CodingKey { case id, name, book, chapter, frequency, keywords, formulas, subPoints }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = (try? c.decodeIfPresent(String.self, forKey: .name)) ?? nil ?? ""
        book = (try? c.decodeIfPresent(String.self, forKey: .book)) ?? nil ?? ""
        chapter = (try? c.decodeIfPresent(String.self, forKey: .chapter)) ?? nil ?? ""
        frequency = (try? c.decodeIfPresent(String.self, forKey: .frequency)) ?? nil ?? ""
        keywords = (try? c.decodeIfPresent(String.self, forKey: .keywords)) ?? nil ?? ""
        formulas = ((try? c.decodeIfPresent([String].self, forKey: .formulas)) ?? nil) ?? []
        subPoints = ((try? c.decodeIfPresent(LossyArray<ContentSubPoint>.self, forKey: .subPoints)) ?? nil)?.elements ?? []
    }
}

struct ContentFormula: Decodable, Identifiable {
    var id: String
    var category: String = ""
    var name: String = ""
    var expression: String = ""
    var condition: String = ""
    var note: String = ""
    var keywords: String = ""
}

struct ContentExam: Decodable, Identifiable {
    var id: String
    var topicRef: String = ""
    var topicTitle: String = ""
    var question: String = ""
    var answerSteps: [String] = []
    var principle: String = ""
    var pitfalls: [String] = []
    var variant: String = ""
    var keywords: String = ""
}

struct ContentCalculator: Decodable, Identifiable {
    var id: String
    var title: String = ""
    var subtitle: String = ""
    var inputs: [String] = []
    var formula: String = ""
    var steps: [String] = []
    var example: String = ""
    var validation: String = ""
    var keywords: String = ""
}

struct ContentSearchHit: Decodable, Identifiable {
    var ref: String
    var type: String = ""
    var title: String = ""
    var keywords: String = ""
    var aliases: String = ""
    var id: String { type + "-" + ref }
}

private struct ContentRoot: Decodable {
    struct Checkpoints: Decodable {
        struct Book: Decodable {
            struct Chapter: Decodable { var chapter: String = ""; var modules: [ContentModule] = [] }
            var book: String = ""
            var chapters: [Chapter] = []
        }
        var tree: [Book] = []
    }
    var checkpoints: Checkpoints?
    var formulas: [ContentFormula] = []
    var examAnalysis: [ContentExam] = []
    var calculators: [ContentCalculator] = []
    var searchIndex: [ContentSearchHit] = []
    enum CodingKeys: String, CodingKey { case checkpoints, formulas, examAnalysis, calculators, searchIndex }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        checkpoints = (try? c.decodeIfPresent(Checkpoints.self, forKey: .checkpoints)) ?? nil
        formulas = ((try? c.decodeIfPresent(LossyArray<ContentFormula>.self, forKey: .formulas)) ?? nil)?.elements ?? []
        examAnalysis = ((try? c.decodeIfPresent(LossyArray<ContentExam>.self, forKey: .examAnalysis)) ?? nil)?.elements ?? []
        calculators = ((try? c.decodeIfPresent(LossyArray<ContentCalculator>.self, forKey: .calculators)) ?? nil)?.elements ?? []
        searchIndex = ((try? c.decodeIfPresent(LossyArray<ContentSearchHit>.self, forKey: .searchIndex)) ?? nil)?.elements ?? []
    }
}

/// 搜索同义词：导数体系互通（导数/导函数/切线/单调性/极值/隐零点），
/// 其余高频词同理。数据侧关键词已注入同义词，此处再做查询侧展开，
/// 双保险保证任一入口搜导数都有结果。
enum MathSearch {
    static let groups: [[String]] = [
        ["导数", "导函数", "求导", "切线", "单调性", "极值", "隐零点",
         "切线放缩", "极值点偏移"],
        ["圆锥曲线", "圆锥", "椭圆", "双曲线", "抛物线", "离心率"],
        ["外接球", "球心", "补形"],
        ["内切球", "等体积法"],
        ["二面角", "线面角", "异面直线", "法向量"],
        ["数列", "等差数列", "等比数列", "裂项", "错位相减", "通项"],
        ["概率", "条件概率", "贝叶斯", "二项分布", "正态分布"],
        ["向量", "数量积", "投影"],
        ["三角函数", "三角", "正弦", "余弦", "辅助角", "解三角形"],
        ["不等式", "基本不等式"],
        ["复数", "共轭复数"],
        ["集合", "充分条件", "必要条件", "充要条件"],
        ["统计", "回归方程", "独立性检验", "相关系数"],
        ["立体几何", "三棱锥", "外接球", "内切球", "二面角"],
        ["函数", "单调性", "奇偶性", "零点", "定义域", "值域"],
    ]

    static func expand(_ query: String) -> [String] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return [] }
        var terms = [q]
        for group in groups where group.contains(q) {
            for w in group where !terms.contains(w) { terms.append(w) }
        }
        return terms
    }

    static func matches(_ text: String, query: String) -> Bool {
        let terms = expand(query)
        if terms.isEmpty { return true }
        let hay = text.lowercased()
        return terms.contains { hay.contains($0) }
    }
}

enum MathContentStore {
    private static let root: ContentRoot? = load()
    private static func load() -> ContentRoot? {
        let url = Bundle.main.url(forResource: "math-data", withExtension: "json")
            ?? Bundle.main.url(forResource: "math-data", withExtension: "json", subdirectory: "Resources")
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(ContentRoot.self, from: data)
    }
    static var modules: [ContentModule] {
        root?.checkpoints?.tree.flatMap { $0.chapters.flatMap { $0.modules } } ?? []
    }
    static var subPoints: [ContentSubPoint] { modules.flatMap { $0.subPoints } }
    static var formulas: [ContentFormula] { root?.formulas ?? [] }
    static var examAnalysis: [ContentExam] { root?.examAnalysis ?? [] }
    static var calculators: [ContentCalculator] { root?.calculators ?? [] }
    static var searchIndex: [ContentSearchHit] { root?.searchIndex ?? [] }
    static func subPoint(id: String) -> ContentSubPoint? { subPoints.first { $0.id == id } }

    /// 全局搜索：标题/关键词/别名命中，按类型分组（调用方分组展示，不混排）
    static func search(_ query: String) -> [ContentSearchHit] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return [] }
        return searchIndex.filter {
            MathSearch.matches($0.title + " " + $0.keywords, query: q)
                || $0.aliases.split(separator: " ").contains { String($0) == q }
        }
    }
}

/// 教材级配图 SVG 渲染（考点图示与例题题图共用；题图随题）
struct FigureSVGView: UIViewRepresentable {
    var svg: String
    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView()
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.isScrollEnabled = false
        return view
    }
    func updateUIView(_ view: WKWebView, context: Context) {
        let html = "<meta name='viewport' content='width=device−width,initial−scale=1'>"
            + "<style>body{margin:0;background:transparent}svg{width:100%;height:auto}</style>" + svg
        view.loadHTMLString(html, baseURL: nil)
    }
}

// MARK: - 计算工具 / 考场解析 / 全局搜索视图

struct CalculatorsView: View {
    @State private var query = ""
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                CapsuleSearchField(placeholder: "搜工具：外接球、离心率、裂项", text: $query)
                let items = MathContentStore.calculators.filter {
                    MathSearch.matches($0.title + " " + $0.keywords, query: query)
                }
                Text("共 \(items.count) 个工具 · 公式、代入过程与结果一起看")
                    .font(.caption).foregroundStyle(.secondary)
                LazyVGrid(columns: adaptiveColumns(
                              regular: isRegular, minimum: 480,
                              spacing: 14),
                          spacing: 14) {
                ForEach(items) { calc in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(calc.title).font(.headline)
                        MathText(text: MathDataStore.display(calc.subtitle), size: 15,
                             color: .secondary)
                        MathText(text: MathDataStore.display(calc.formula), size: 17)
                        Text("输入：" + calc.inputs.joined(separator: "、"))
                            .font(.caption).foregroundStyle(.secondary)
                        ForEach(Array(calc.steps.enumerated()), id: \.offset) { i, step in
                            MathText(text: "\(i + 1). \(MathDataStore.display(step))", size: 15)
                        }
                        MathText(text: "例：" + MathDataStore.display(calc.example), size: 15, color: Theme.mint)
                        if !calc.validation.isEmpty {
                            MathText(text: MathDataStore.display(calc.validation), size: 13,
                             color: Theme.amber)
                        }
                    }
                    .mathCard()
                }
                }
            }
            .padding(isRegular ? 24 : 16)
            .readableWidth(1240)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("计算工具")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ExamAnalysisView: View {
    @State private var query = ""
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                CapsuleSearchField(placeholder: "搜考场问法：隐零点、定点、二面角", text: $query)
                let items = MathContentStore.examAnalysis.filter {
                    MathSearch.matches($0.question + " " + $0.topicTitle
                                       + " " + $0.keywords, query: query)
                }
                Text("共 \(items.count) 条考场解析 · 问法、回答、原理、易错、变式")
                    .font(.caption).foregroundStyle(.secondary)
                LazyVGrid(columns: adaptiveColumns(
                              regular: isRegular, minimum: 480),
                          spacing: 12) {
                    ForEach(items) { exam in
                        VStack(alignment: .leading, spacing: 8) {
                            TagChip(text: exam.topicTitle)
                            MathText(text: MathDataStore.display(exam.question), size: 17, weight: .medium)
                            ForEach(Array(exam.answerSteps.enumerated()), id: \.offset) { i, step in
                                MathText(text: "\(i + 1). \(MathDataStore.display(step))", size: 15)
                            }
                            MathText(text: "原理：" + MathDataStore.display(exam.principle), size: 15, color: Theme.cyan)
                            ForEach(exam.pitfalls, id: \.self) { pit in
                                MathText(text: "易错：" + MathDataStore.display(pit), size: 15, color: Theme.amber)
                            }
                            MathText(text: MathDataStore.display(exam.variant), size: 15, color: .secondary)
                        }
                        .mathCard()
                    }
                }
            }
            .padding(isRegular ? 24 : 16)
            .readableWidth(1240)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("考场解析")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct GlobalSearchView: View {
    @State private var query = ""
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                CapsuleSearchField(placeholder: "搜：外接球、离心率、隐零点、sin", text: $query)
                let hits = MathContentStore.search(query)
                if query.isEmpty {
                    EmptyStateView(icon: "magnifyingglass", title: "全局搜索",
                                   message: "考点、公式、模型专题、计算工具、考场解析分组直达。")
                } else if hits.isEmpty {
                    EmptyStateView(icon: "magnifyingglass", title: "没有找到",
                                   message: "换个关键词试试，如外接球、裂项、二面角。")
                } else {
                    // 分组按数据首次出现序（考点→模块→公式→专题→工具→考场解析），
                    // 不用中文字典序
                    ForEach(hits.reduce(into: [String]()) { order, hit in
                        if !order.contains(hit.type) { order.append(hit.type) }
                    }, id: \.self) { type in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(type).font(.headline).foregroundStyle(Theme.violet)
                            LazyVGrid(columns: adaptiveColumns(
                                          regular: isRegular,
                                          minimum: 360, spacing: 10),
                                      spacing: 10) {
                            ForEach(hits.filter { $0.type == type }.prefix(30)) { hit in
                                HStack {
                                    MathText(text: MathDataStore.display(hit.title), size: 16)
                                    Spacer()
                                    TagChip(text: type, tint: Theme.cyan)
                                }
                                .padding(12)
                                .background(Theme.violet.opacity(0.07),
                                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            }
                        }
                    }
                }
            }
            .padding(isRegular ? 24 : 16)
            .readableWidth(1100)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("搜索")
        .navigationBarTitleDisplayMode(.inline)
    }
}
