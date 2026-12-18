// StudyBot v9 — 搜索：真题库搜索（本地模糊搜 papers-index，条数以该文件实测为准、界面动态计数）、
// 每行下载（进度 / 暂停 / 续传 / 删除）、试卷预览（有结构化数据本地整卷预览、
// 题目/答案分离切换；无结构化有直链走在线 PDFKit；两者皆无给来源页引导）、
// 真题演练入口（index.json 增量加载，倒计时 + 粉笔式作答 + 客观题自动判分 + 答案默认折叠）、
// 考点匹配（分词 + 子串 + 同义词 + 兜底，批量选、一键生成套题 PDF）。

import SwiftUI
import PDFKit
import Combine

// MARK: - 共用视觉层（线 B：搜索 / 习题 / 教材 / 浏览器 / 我的 / 演示）
//
// 复用线 A 的 LiquidGlass：GlassBackground（MeshGradient）、SBAnim 弹簧、
// PressableButtonStyle 按压反馈、SBColor 色板、glassCard 标准材质卡。
// 本层只补页面级组件：卡片 24 连续曲率、内层元素 16、分组白卡行、
// 双列玻璃统计卡（大数字滚动）、占比条、圆角柱状图（虚线均值 + 标注）、
// 深色详情头图、淡入上移入场。纯视觉，不含任何业务逻辑。

/// 玻璃胶囊按钮：替代 .bordered。材质底 + 顶部亮边 + 按压缩放；
/// filled 时为 tint 实底（次级主操作），destructive 传 tint: .red。
struct SBGlassCapsuleButtonStyle: ButtonStyle {
    var tint: Color = SBColor.brand
    var filled: Bool = false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(filled ? Color.white : tint)
            .padding(.horizontal, 14)
            .frame(minHeight: 40)
            .background {
                ZStack {
                    if filled {
                        Capsule().fill(LinearGradient(
                            colors: [tint.opacity(0.92), tint],
                            startPoint: .topLeading, endPoint: .bottomTrailing))
                    } else if reduceTransparency {
                        Capsule().fill(Color(.secondarySystemGroupedBackground))
                    } else {
                        Capsule().fill(Material.ultraThinMaterial)
                        Capsule().fill(tint.opacity(colorScheme == .dark ? 0.18 : 0.10))
                    }
                }
            }
            .overlay(
                Capsule().strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(colorScheme == .dark ? 0.30 : 0.60),
                                 Color.white.opacity(0.06)],
                        startPoint: .top, endPoint: .bottom),
                    lineWidth: 1)
            )
            .shadow(color: tint.opacity(filled ? 0.28 : 0.10), radius: 8, x: 0, y: 3)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
            .animation(SBAnim.press, value: configuration.isPressed)
    }
}

/// 彩色图标砖：渐变底 + 白图标，内层圆角 12（卡 24 / 内层 16 体系下的小件）。
struct SBIconTile: View {
    var systemImage: String
    var tint: Color = SBColor.brand
    var size: CGFloat = 36

    var body: some View {
        Image(systemName: sbSymbol(systemImage))
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                LinearGradient(colors: [tint.opacity(0.85), tint],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.35), lineWidth: 0.5)
            )
            .shadow(color: tint.opacity(0.30), radius: 6, x: 0, y: 3)
    }
}

/// insetGrouped 分组白卡行：图标砖 + 标题/副题 + 右侧详情。
struct SBGroupedRow: View {
    var icon: String
    var title: String
    var subtitle: String? = nil
    var detail: String? = nil
    var tint: Color = SBColor.brand

    var body: some View {
        HStack(spacing: 12) {
            SBIconTile(systemImage: icon, tint: tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body).foregroundStyle(.primary).lineLimit(1)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if let detail, !detail.isEmpty {
                Text(detail).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .frame(minHeight: 48)
        .contentShape(Rectangle())
    }
}

/// 分组标题：小字大写感 + 可选副题，贴合 iOS 设置 / 健康分组头。
struct SBSectionHeader: View {
    var title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle).font(.caption2).foregroundStyle(.secondary).textCase(nil)
            }
        }
    }
}

/// 胶囊标签：类型 / 时长 / 结构等元信息，选中态实底。
struct SBChip: View {
    var text: String
    var systemImage: String? = nil
    var tint: Color = SBColor.brand
    var selected: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: sbSymbol(systemImage)).font(.caption2.weight(.semibold))
            }
            Text(text).font(.caption.weight(.medium)).lineLimit(1)
        }
        .foregroundStyle(selected ? Color.white : tint)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(selected ? AnyShapeStyle(tint) : AnyShapeStyle(tint.opacity(0.12)),
                    in: Capsule())
        .overlay(Capsule().strokeBorder(tint.opacity(selected ? 0 : 0.18), lineWidth: 0.5))
    }
}

/// 双列玻璃统计卡：图标砖 + 大数字滚动（numericText）+ 单位/副题。
/// value 为真实计数；valueText 非空时直接显示文本（如得分、文件大小）。
struct SBStatCard: View {
    var title: String
    var value: Int
    var unit: String = ""
    var icon: String
    var tint: Color = SBColor.brand
    var subtitle: String? = nil
    var valueText: String? = nil
    @State private var shown: Int = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                SBIconTile(systemImage: icon, tint: tint, size: 30)
                Text(title).font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary).lineLimit(1)
                Spacer(minLength: 0)
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                if let valueText {
                    Text(valueText)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .lineLimit(1).minimumScaleFactor(0.6)
                } else {
                    Text(shown, format: .number)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .sbNumericTransition(value: Double(shown))
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                if !unit.isEmpty {
                    Text(unit).font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                }
            }
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(2)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 24)
        .onAppear {
            if reduceMotion { shown = value }
            else { withAnimation(SBAnim.count) { shown = value } }
        }
        .onChange(of: value) { newValue in
            if reduceMotion { shown = newValue }
            else { withAnimation(SBAnim.count) { shown = newValue } }
        }
    }
}

/// 双列统计网格容器（两列等宽，间距 12）。
struct SBStatGrid<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12),
                            GridItem(.flexible(), spacing: 12)],
                  spacing: 12) { content }
    }
}

/// 占比条：标签 + 数值/百分比 + 胶囊轨道填充（弹簧生长）。
struct SBProportionBar: View {
    var label: String
    var value: Int
    var total: Int
    var tint: Color = SBColor.brand
    var valueText: String? = nil
    @State private var grown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var fraction: Double {
        total > 0 ? min(1, max(0, Double(value) / Double(total))) : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Text(label).font(.subheadline).lineLimit(1)
                Spacer(minLength: 8)
                Text(valueText ?? "\(value)/\(total)")
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                Text("\(Int((fraction * 100).rounded()))%")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(tint)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(LinearGradient(colors: [tint.opacity(0.75), tint],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(6, geo.size.width * (grown ? fraction : 0)))
                }
            }
            .frame(height: 8)
        }
        .onAppear {
            if reduceMotion { grown = true }
            else { withAnimation(SBAnim.spring) { grown = true } }
        }
    }
}

/// 柱状图数据项。
struct SBBarItem: Identifiable {
    var id: String { label }
    var label: String
    var value: Int
    var tint: Color = SBColor.brand
}

/// 圆角柱状图：柱顶数值标注、底部类目、虚线均值线 + 均值标注，入场弹簧生长。
struct SBBarChart: View {
    var items: [SBBarItem]
    var height: CGFloat = 150
    @State private var grown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var maxValue: Int { max(1, items.map(\.value).max() ?? 1) }
    private var mean: Double {
        items.isEmpty ? 0 : Double(items.reduce(0) { $0 + $1.value }) / Double(items.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Spacer()
                HStack(spacing: 5) {
                    HStack(spacing: 3) {
                        ForEach(0..<3, id: \.self) { _ in
                            Capsule().fill(Color.secondary).frame(width: 5, height: 1.5)
                        }
                    }
                    Text("均值 \(Int(mean.rounded()))")
                        .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            GeometryReader { geo in
                let plotH = geo.size.height - 34
                let meanY = plotH - plotH * CGFloat(mean / Double(maxValue))
                ZStack(alignment: .topLeading) {
                    // 虚线均值线
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: meanY + 16))
                        path.addLine(to: CGPoint(x: geo.size.width, y: meanY + 16))
                    }
                    .stroke(Color.secondary.opacity(0.55),
                            style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                    HStack(alignment: .bottom, spacing: 10) {
                        ForEach(items) { item in
                            VStack(spacing: 4) {
                                Text("\(item.value)")
                                    .font(.caption2.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(item.tint)
                                    .lineLimit(1).minimumScaleFactor(0.7)
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(LinearGradient(
                                        colors: [item.tint.opacity(0.65), item.tint],
                                        startPoint: .top, endPoint: .bottom))
                                    .frame(height: max(4, plotH * CGFloat(item.value)
                                                         / CGFloat(maxValue)
                                                         * (grown ? 1 : 0.02)))
                                Text(item.label)
                                    .font(.caption2).foregroundStyle(.secondary)
                                    .lineLimit(1).minimumScaleFactor(0.7)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(height: geo.size.height, alignment: .bottom)
                }
            }
            .frame(height: height)
        }
        .onAppear {
            if reduceMotion { grown = true }
            else { withAnimation(SBAnim.spring) { grown = true } }
        }
    }
}

/// 深色详情头图：深蓝渐变 + 装饰光晕 + 玻璃图标砖 + 白字标题/副题 + 可选徽标。
/// 用于整卷预览 / 交卷成绩 / 做题 / 生成成功等详情页头部。
struct SBDetailHeader: View {
    var title: String
    var subtitle: String? = nil
    var icon: String
    var tint: Color = SBColor.brand
    var badge: String? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: sbSymbol(icon))
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(Color.white.opacity(0.16),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.35), lineWidth: 0.5)
                )
            VStack(alignment: .leading, spacing: 4) {
                if let badge, !badge.isEmpty {
                    Text(badge)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.92))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.white.opacity(0.18), in: Capsule())
                }
                Text(title)
                    .font(.title3.weight(.bold)).foregroundStyle(.white)
                    .lineLimit(3)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.subheadline).foregroundStyle(.white.opacity(0.78))
                        .lineLimit(3)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.05, green: 0.09, blue: 0.22),
                             tint.opacity(0.82),
                             Color(red: 0.10, green: 0.16, blue: 0.38)],
                    startPoint: .topLeading, endPoint: .bottomTrailing)
                Circle().fill(Color.white.opacity(0.14))
                    .frame(width: 150, height: 150)
                    .offset(x: 130, y: -70)
                Circle().fill(tint.opacity(0.45))
                    .frame(width: 110, height: 110)
                    .offset(x: 170, y: 55)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
        )
        .shadow(color: tint.opacity(0.30), radius: 16, x: 0, y: 8)
    }
}

/// 入场动画：淡入 + 上移，SBAnim 弹簧；减弱动效时直接呈现。
struct SBAppearModifier: ViewModifier {
    var delay: Double = 0
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown || reduceMotion ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 14)
            .onAppear {
                guard !shown else { return }
                if reduceMotion { shown = true }
                else {
                    withAnimation(SBAnim.fadeUp(delay: delay)) { shown = true }
                }
            }
    }
}

extension View {
    /// 淡入上移入场（delay 做分组错峰）。
    func sbAppear(_ delay: Double = 0) -> some View {
        modifier(SBAppearModifier(delay: delay))
    }

    /// 24 圆角玻璃卡行：内边距 14 + glassCard(24)，列表行配 clear 背景/隐藏分隔线。
    func sbCardRow() -> some View {
        padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(cornerRadius: 24)
    }

    /// 详情 sheet：large detent + 拖拽条 + 28 圆角。
    func sbSheetStyle() -> some View {
        presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .sbPresentationCornerRadius(28)
    }
}


struct SearchView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var downloads: DownloadManager
    @EnvironmentObject private var favorites: FavoritesStore
    @State private var query = ""
    @State private var subjectFilter = "全部"
    @State private var kindFilter = "全部"
    @State private var yearFilter = "全部"
    @State private var previewEntry: PaperIndexEntry?
    @State private var showExamList = false
    @State private var showTopicMatch = false
    @State private var showCollectIngest = false

    var years: [String] {
        var y = ["全部"]
        y += Array(Set(store.papers.map { String($0.year) })).sorted(by: >)
        return y
    }

    var subjects: [String] {
        var s = ["全部"]
        s += Array(Set(store.papers.map { $0.subject })).sorted()
        return s
    }

    var filtered: [PaperIndexEntry] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return store.papers.filter { e in
            if subjectFilter != "全部" && e.subject != subjectFilter { return false }
            if kindFilter != "全部" && (kindFilter == "试卷" ? e.kind != "paper" : e.kind != "answer") { return false }
            if yearFilter != "全部" && String(e.year) != yearFilter { return false }
            guard !q.isEmpty else { return true }
            // v10 多词 AND + 大小写不敏感 + 字段覆盖 note/source/grade/examType
            let hay = [String(e.year), e.province, e.subject, e.filename, e.id,
                       e.note ?? "", e.source ?? "", e.grade ?? "", e.examType ?? "",
                       e.credibility ?? ""].joined(separator: " ").lowercased()
            return q.lowercased().split(whereSeparator: { $0.isWhitespace })
                .allSatisfy { hay.contains($0) }
        }
        .sorted { ($0.year, $0.id) > ($1.year, $1.id) }
    }

    private var realPaperCount: Int {
        store.papers.filter { $0.kind == "paper" && $0.examType != "mock" }.count
    }
    private var mockPaperCount: Int {
        store.papers.filter { $0.kind == "paper" && $0.examType == "mock" }.count
    }
    private var previewableCount: Int {
        store.papers.filter { store.previewPaperByEntryId[$0.id] != nil || $0.url != nil }.count
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(spacing: 12) {
                    TextField("搜索真题：年份 / 省份 / 科目 / 关键词", text: $query)
                        .glassField()
                    HStack(spacing: 8) {
                        Picker("科目", selection: $subjectFilter) {
                            ForEach(subjects, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        Picker("类型", selection: $kindFilter) {
                            ForEach(["全部", "试卷", "答案"], id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        Picker("年份", selection: $yearFilter) {
                            ForEach(years, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        Spacer()
                    }
                    .padding(.horizontal, 12).padding(.vertical, 4)
                    .glassCard(cornerRadius: 16)
                    HStack(spacing: 12) {
                        Button { showExamList = true } label: {
                            Label("真题演练", systemImage: "timer")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(GlassProminentButtonStyle())
                        Button { showTopicMatch = true } label: {
                            Label("考点匹配出题", systemImage: "list.bullet.rectangle")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(SBGlassCapsuleButtonStyle())
                    }
                    Button { showCollectIngest = true } label: {
                        Label("搜集入库", systemImage: "tray.and.arrow.down.fill")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(SBGlassCapsuleButtonStyle())
                }
                .padding()
                List {
                    if filtered.isEmpty {
                        EmptyStateView(text: "没有找到相关试卷，换个关键词试试", systemImage: "doc.text.magnifyingglass")
                    }
                    ForEach(filtered) { entry in
                        PaperRowView(entry: entry, onPreview: { previewEntry = entry })
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .tabBarAutoHide()
                .floatingTabClearance()
            }
            .background(GlassBackground())
            .navigationTitle("搜索")
            .glassNavBar()
            .sheet(item: $previewEntry) { entry in
                NavigationStack {
                    PaperPreviewView(entry: entry)
                        .navigationTitle(entry.filename)
                        .navigationBarTitleDisplayMode(.inline)
                }
                .sbSheetStyle()
            }
            .sheet(isPresented: $showExamList) { ExamListView().sbSheetStyle() }
            .sheet(isPresented: $showTopicMatch) { TopicMatchView().sbSheetStyle() }
            .sheet(isPresented: $showCollectIngest) {
                NavigationStack { CollectIngestView() }.sbSheetStyle()
            }
        }
    }
}

struct PaperRowView: View {
    var entry: PaperIndexEntry
    var onPreview: () -> Void
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var downloads: DownloadManager
    @EnvironmentObject private var favorites: FavoritesStore
    @State private var generatedItem: GeneratedPDFItem?
    @State private var showGenerateFailed = false

    /// 本地结构化套卷（有则可本地生成题目卷/答案卷 PDF，不依赖原卷直链）。
    private var structuredPaper: StructuredPaperFile? {
        store.previewStructuredPaper(for: entry)
    }

    /// 来源页地址（无结构化且无直链时给「打开来源页」，只认真实 http 地址，不编造）。
    private var sourceURL: URL? {
        guard let s = entry.sourceUrl, s.hasPrefix("http") else { return nil }
        return URL(string: s)
    }

    /// 预览按钮文案按数据如实区分：本地整卷 / 在线原卷 / 暂无预览（点开看引导）。
    private var previewLabel: String {
        if structuredPaper != nil { return "预览整卷" }
        if entry.url != nil { return "在线预览" }
        return "预览说明"
    }

    var body: some View {
        let downloaded = downloads.isDownloaded(id: entry.id)
        let state = downloads.states[entry.id]
        let progress = downloads.progress[entry.id] ?? 0
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                SBIconTile(systemImage: entry.kind == "paper" ? "doc.text.fill" : "checkmark.seal.fill",
                           tint: entry.kind == "paper" ? .blue : .teal, size: 40)
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(entry.year)年\(entry.province)\(entry.subject)\(entry.kind == "paper" ? "试卷" : "答案解析")")
                        .font(.headline)
                    Text(entry.filename)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        SBChip(text: entry.examType == "mock" ? "模拟卷" : "真题",
                               tint: entry.examType == "mock" ? .indigo : .blue)
                        if let size = entry.size {
                            SBChip(text: ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file),
                                   systemImage: "internaldrive", tint: .gray)
                        }
                        if let d = entry.duration {
                            SBChip(text: "\(d) 分钟", systemImage: "timer", tint: .orange)
                        }
                        if let s = entry.structure {
                            SBChip(text: "客观 \(s.objective ?? 0) · 主观 \(s.subjective ?? 0)",
                                   systemImage: "list.number", tint: .purple)
                        }
                    }
                }
                Spacer()
                Button {
                    favorites.toggleFavoritePaper(entry.id)
                } label: {
                    Image(systemName: favorites.favoritePaperIds.contains(entry.id) ? "star.fill" : "star")
                        .foregroundStyle(favorites.favoritePaperIds.contains(entry.id) ? .yellow : .secondary)
                }
                .frame(minWidth: 44, minHeight: 44)
                .buttonStyle(PressableButtonStyle())
            }
            HStack(spacing: 8) {
                Button(previewLabel) { onPreview() }
                    .buttonStyle(SBGlassCapsuleButtonStyle())
                    .frame(minHeight: 44)
                if downloaded {
                    if let record = downloads.record(id: entry.id) {
                        NavigationLink(destination: LocalPDFView(url: downloads.localURL(for: record), title: entry.filename)) {
                            Text("打开已下载")
                        }
                        .buttonStyle(SBGlassCapsuleButtonStyle())
                    }
                    Button(role: .destructive) { downloads.deleteDownload(id: entry.id) } label: {
                        Text("删除")
                    }
                    .buttonStyle(SBGlassCapsuleButtonStyle(tint: .red))
                    .frame(minHeight: 44)
                } else if state == .downloading {
                    ProgressView(value: progress).frame(width: 80)
                    Text("\(Int(progress * 100))%").font(.caption).foregroundStyle(.secondary)
                    Button("暂停") { downloads.pauseDownload(id: entry.id) }
                        .buttonStyle(SBGlassCapsuleButtonStyle())
                        .frame(minHeight: 44)
                } else if entry.url != nil {
                    // 有原卷直链保留原下载（与下方本地生成卷并存，互不替代）。
                    Button(state == .paused ? "继续下载" : "下载原卷") {
                        guard let url = entry.url else { return }
                        downloads.startDownload(id: entry.id, title: entry.filename, group: "真题",
                                                filename: entry.filename, urlString: url, size: entry.size)
                    }
                    .buttonStyle(GlassProminentButtonStyle())
                    .frame(minHeight: 44)
                }
            }
            if structuredPaper != nil {
                // 有结构化数据：本地生成题目卷 / 答案卷（题目答案彻底分开两个文件，
                // 答案条目同样两卷都给，做题用题目卷、对答案用答案卷）。
                HStack(spacing: 8) {
                    Button {
                        generatePaperPDF(mode: .questionsOnly)
                    } label: {
                        Label("下载题目卷", systemImage: "arrow.down.doc")
                    }
                    .buttonStyle(SBGlassCapsuleButtonStyle())
                    .frame(minHeight: 44)
                    Button {
                        generatePaperPDF(mode: .answersOnly)
                    } label: {
                        Label("下载答案卷", systemImage: "checkmark.seal")
                    }
                    .buttonStyle(SBGlassCapsuleButtonStyle())
                    .frame(minHeight: 44)
                }
            } else if entry.url == nil, let sourceURL {
                // 无结构化且无直链：不编造下载地址，给真实来源页入口。
                Link(destination: sourceURL) {
                    Label("打开来源页", systemImage: "safari")
                }
                .buttonStyle(SBGlassCapsuleButtonStyle())
                .frame(minHeight: 44)
            }
            if state == .failed {
                Text("下载失败，可重试。").font(.caption).foregroundStyle(.red)
            }
        }
        .sbCardRow()
        .sbAppear()
        .sheet(item: $generatedItem) { item in
            GeneratedPDFSheet(item: item).sbSheetStyle()
        }
        .alert("生成失败", isPresented: $showGenerateFailed) {
            Button("好的", role: .cancel) {}
        } message: {
            Text("PDF 生成失败，请重试。")
        }
    }

    /// 本地生成题目卷/答案卷 PDF：结构化题转 PracticeQuestion 后走 PDFBuilder 对应 mode，
    /// 成功后登记到「我的 → 合成套题」（与 GeneratedPDFSheet 文案一致）并弹出分享/保存面板。
    private func generatePaperPDF(mode: PDFBuilder.Mode) {
        guard let sp = structuredPaper else { return }
        let isMock = entry.examType == "mock"
        let questions = sp.questions.map {
            PracticeQuestion(bank: $0,
                             chapter: sp.paper.province + sp.paper.subject + (isMock ? "模拟" : ""),
                             paperSubject: sp.paper.subject,
                             year: sp.paper.year,
                             sourceKind: isMock ? "模拟" : "真题")
        }
        let name = "\(entry.year)年\(entry.province)\(entry.subject)"
            + (isMock ? "模拟卷" : "")
            + (mode == .questionsOnly ? "题目卷" : "答案卷")
        guard let url = PDFBuilder.makeQuestionsPDF(title: name, questions: questions, mode: mode) else {
            showGenerateFailed = true
            return
        }
        favorites.addGeneratedSet(GeneratedSet(
            id: UUID().uuidString, name: name,
            questionIds: questions.map { $0.id },
            createdAt: Date(), filename: url.lastPathComponent))
        generatedItem = GeneratedPDFItem(url: url, name: name, count: questions.count)
    }
}

// MARK: - PDF 预览（PDFKit）

struct PDFKitView: UIViewRepresentable {
    var document: PDFDocument?

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        if uiView.document !== document { uiView.document = document }
    }
}

struct LocalPDFView: View {
    var url: URL
    var title: String
    @State private var document: PDFDocument?
    @State private var failed = false

    var body: some View {
        Group {
            if let document {
                PDFKitView(document: document)
            } else if failed {
                // 异常防护：文件损坏 / 格式不支持时 PDFDocument(url:) 返回 nil，
                // 不能一直停在“正在打开 PDF…”——给友好提示，不崩溃。
                EmptyStateView(text: "该 PDF 文件损坏或格式不支持，无法打开。", systemImage: "exclamationmark.triangle")
            } else {
                LoadingView(text: "正在打开 PDF…")
            }
        }
        .background(GlassBackground())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            document = PDFDocument(url: url)
            if document == nil { failed = true }
        }
        .hideFloatingTabBarOnDetail()
    }
}

struct OnlinePDFView: View {
    var entry: PaperIndexEntry
    @State private var document: PDFDocument?
    @State private var errorText: String?
    @State private var isLoading = true

    var body: some View {
        Group {
            if isLoading {
                LoadingView(text: "正在加载在线预览…")
            } else if let document {
                PDFKitView(document: document)
            } else {
                EmptyStateView(text: errorText ?? "在线预览加载失败，可改用下载后打开。", systemImage: "exclamationmark.triangle")
            }
        }
        .background(GlassBackground())
        .task { await load() }
    }

    private func load() async {
        guard let urlString = entry.url, let url = URL(string: urlString) else {
            // 正常路径已由 PaperPreviewView 分流（本地整卷/来源页引导），此处仅防御。
            errorText = "这套试卷没有可直达的在线地址，也暂无本地结构化数据，暂时无法在 App 内预览。可返回列表查看来源说明，或换一套试卷。"
            isLoading = false
            return
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            await MainActor.run {
                document = PDFDocument(data: data)
                if document == nil { errorText = "PDF 数据无法解析，可改用下载后打开。" }
                isLoading = false
            }
        } catch {
            await MainActor.run {
                errorText = "在线预览加载失败：\(error.localizedDescription)，可改用下载后打开。"
                isLoading = false
            }
        }
    }
}

// MARK: - 试卷预览分流（本地整卷 / 在线原卷 / 来源页引导）

/// 预览入口分流：有结构化数据 -> 本地整卷（离线、题目答案分离）；
/// 无结构化有直链 -> 在线原卷 PDF；两者皆无 -> 明确说明 + 来源页引导，
/// 不再只弹一句「该试卷没有在线地址」。
struct PaperPreviewView: View {
    var entry: PaperIndexEntry
    @EnvironmentObject private var store: DataStore

    var body: some View {
        if let sp = store.previewStructuredPaper(for: entry) {
            StructuredPaperPreviewView(entry: entry, paperFile: sp)
        } else if entry.url != nil {
            OnlinePDFView(entry: entry)
        } else {
            NoPreviewGuideView(entry: entry)
        }
    }
}

/// 本地整卷预览：题目与答案解析分离、顶部切换（答案条目默认打开答案页，
/// 避免做题时误看答案）；有原卷直链时另有「原卷」页在线看 PDF。
/// 题图 figure 以 FigureSVGView 真渲染，与演练/匹配页一致。
struct StructuredPaperPreviewView: View {
    var entry: PaperIndexEntry
    var paperFile: StructuredPaperFile
    @State private var mode: Int

    init(entry: PaperIndexEntry, paperFile: StructuredPaperFile) {
        self.entry = entry
        self.paperFile = paperFile
        _mode = State(initialValue: entry.kind == "answer" ? 1 : 0)
    }

    private var hasOnline: Bool { entry.url != nil }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                SBDetailHeader(
                    title: "\(paperFile.paper.year)年\(paperFile.paper.province)\(paperFile.paper.subject)",
                    subtitle: "本地整卷预览 · 共 \(paperFile.questions.count) 题\(paperFile.paper.duration > 0 ? " · 时长 \(paperFile.paper.duration) 分钟" : "")\(paperFile.paper.totalScore > 0 ? " · 满分 \(formatNumber(paperFile.paper.totalScore)) 分" : "")",
                    icon: "doc.text.fill", tint: .blue, badge: "整卷预览")
                    .sbAppear()
                SBStatGrid {
                    SBStatCard(title: "题目总数", value: paperFile.questions.count, unit: "题",
                               icon: "list.number", tint: .blue)
                    SBStatCard(title: "满分", value: Int(paperFile.paper.totalScore), unit: "分",
                               icon: "target", tint: .orange,
                               subtitle: paperFile.paper.duration > 0 ? "时长 \(paperFile.paper.duration) 分钟" : nil,
                               valueText: paperFile.paper.totalScore > 0 ? formatNumber(paperFile.paper.totalScore) : nil)
                }
                .sbAppear(0.05)
                if let note = paperFile.answerNote, !note.isEmpty {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle.fill").foregroundStyle(.blue)
                        RichMathText(note, fontSize: 13, color: .secondary)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard(cornerRadius: 16)
                }
                Picker("预览内容", selection: $mode) {
                    Text("题目").tag(0)
                    Text("答案解析").tag(1)
                    if hasOnline { Text("原卷").tag(2) }
                }
                .pickerStyle(.segmented)
                .padding(6)
                .glassCard(cornerRadius: 16)
            }
            .padding()
            if mode == 2 && hasOnline {
                OnlinePDFView(entry: entry)
            } else {
                List {
                    ForEach(paperFile.questions) { q in
                        StructuredPreviewQuestionRow(question: q, showAnswer: mode == 1)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .background(GlassBackground())
    }
}

struct StructuredPreviewQuestionRow: View {
    var question: BankQuestion
    var showAnswer: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                SBChip(text: "第 \(question.no) 题", systemImage: "number", tint: .blue, selected: true)
                SBChip(text: question.type, tint: .indigo)
                SBChip(text: "\(formatNumber(question.score)) 分", systemImage: "target", tint: .orange)
                if question.elective == true {
                    SBChip(text: "选考（二选一，只计一道）", tint: .purple)
                }
                Spacer(minLength: 0)
            }
            if showAnswer {
                RichMathText("答案：\((question.answer ?? "").isEmpty ? "见解析" : (question.answer ?? ""))",
                             fontSize: 17)
                if let analysis = question.analysis, !analysis.isEmpty {
                    RichMathText(analysis, fontSize: 15, color: .secondary)
                } else if (question.answer ?? "").isEmpty {
                    Text("本题暂无参考答案与解析。")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                if let figure = question.figure, !figure.isEmpty {
                    FigureSVGView(svg: figure)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                if let note = question.figureNote, !note.isEmpty { RichMathText(note, fontSize: 13, color: .secondary) }
            } else {
                RichMathText(question.stem, fontSize: 17)
                if let figure = question.figure, !figure.isEmpty {
                    FigureSVGView(svg: figure)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                if let note = question.figureNote, !note.isEmpty { RichMathText(note, fontSize: 13, color: .secondary) }
                ForEach(question.options ?? [], id: \.self) { opt in
                    RichMathText(opt, fontSize: 17)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .sbCardRow()
        .sbAppear()
    }
}

/// 两者皆无（未结构化 + 无直链）：说清原因并给可走的路——来源页免费下载、
/// 或先用考点匹配/其他试卷，不假装能在 App 内预览。
struct NoPreviewGuideView: View {
    var entry: PaperIndexEntry

    private var sourceURL: URL? {
        guard let s = entry.sourceUrl, s.hasPrefix("http") else { return nil }
        return URL(string: s)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SBDetailHeader(title: "这套试卷暂时无法在 App 内预览",
                               subtitle: "\(entry.year)年\(entry.province)\(entry.subject) · \(entry.filename)",
                               icon: "doc.text.magnifyingglass", tint: .orange, badge: "预览说明")
                    .sbAppear()
                Text("原因：它还没有拆成题级结构化数据（无法本地整卷预览），也没有可直达的在线 PDF 地址（无法在线打开原卷）。这不是网络问题，换网络或重试都不会出现预览。")
                    .font(.subheadline).foregroundStyle(.secondary)
                if let source = entry.source, !source.isEmpty {
                    Text("来源：\(source)\(entry.credibility.map { "（\($0)）" } ?? "")")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                if let note = entry.note, !note.isEmpty {
                    RichMathText(note, fontSize: 13, color: .secondary)
                }
                if let url = sourceURL {
                    Link(destination: url) {
                        Label("打开来源页（免费下载原卷）", systemImage: "safari")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(GlassProminentButtonStyle())
                    Text("来源页在浏览器打开；下载到的文件可在「教材」或系统「文件」中查看。")
                        .font(.footnote).foregroundStyle(.secondary)
                } else if let s = entry.sourceUrl, !s.isEmpty {
                    Text("来源说明：\(s)").font(.footnote).foregroundStyle(.secondary)
                }
                Text("也可以先用同科目其他可预览的试卷，或在「考点匹配出题」里按考点练同类题；这套卷结构化入库后会自动变成可本地预览。")
                    .font(.footnote).foregroundStyle(.secondary)
                Spacer()
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(GlassBackground())
    }
}

// MARK: - 真题演练

struct ExamListView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.dismiss) private var dismiss

    /// 真题结构化目标套数（口径见 shared-data/papers-structured/PENDING.md：5 科数英物化生）。
    /// papers-index 中非模拟卷试卷条目比目标多 1 套（2024 浙江 1 月化学，目标内计 6 月卷），
    /// 故未结构化数按目标口径动态计算，不直接用索引条目数相减。
    private var unstructuredCount: Int { max(0, 211 - store.structuredPapers.count) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    SBStatGrid {
                        SBStatCard(title: "可演练套卷", value: store.structuredPapers.count, unit: "套",
                                   icon: "timer", tint: .blue,
                                   subtitle: "目标 211 套真题")
                        SBStatCard(title: "可演练题目", value: store.structuredPapers.reduce(0) { $0 + $1.questions.count },
                                   unit: "题", icon: "list.number", tint: .teal)
                    }
                    .sbAppear()
                    SBProportionBar(label: "结构化覆盖（目标口径）",
                                    value: store.structuredPapers.count, total: 211, tint: .blue)
                        .padding(14)
                        .glassCard(cornerRadius: 24)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                Section(header: SBSectionHeader(title: "已结构化 · 可演练",
                                                subtitle: "\(store.structuredPapers.count) 套 / \(store.structuredPapers.reduce(0) { $0 + $1.questions.count }) 题")) {
                    ForEach(store.structuredPapers, id: \.paper.id) { sp in
                        NavigationLink(destination: ExamView(paperFile: sp)) {
                            SBGroupedRow(icon: "timer",
                                         title: "\(sp.paper.year)年\(sp.paper.province)\(sp.paper.subject)",
                                         subtitle: "满分 \(Int(sp.paper.totalScore)) 分 · 时长 \(sp.paper.duration) 分钟",
                                         detail: "\(sp.questions.count) 题", tint: .blue)
                        }
                    }
                }
                Section(header: SBSectionHeader(title: "说明")) {
                    Text("其余 \(unstructuredCount) 套（目标 211 套中尚未结构化）仅有 PDF，暂不支持在线演练，可下载 PDF 或在线预览后自行作答。客观题交卷后自动判分，主观题交卷后自评得分。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(GlassBackground())
            .navigationTitle("真题演练")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}

struct ExamView: View {
    var paperFile: StructuredPaperFile
    @EnvironmentObject private var favorites: FavoritesStore
    @State private var answers: [String: String] = [:]
    @State private var multiAnswers: [String: Set<String>] = [:]
    @State private var submitted = false
    @State private var selfMarks: [String: Bool] = [:]
    @State private var remaining: Int
    @State private var timerCancellable: AnyCancellable?
    @State private var showSubmitConfirm = false
    @State private var timeUp = false

    init(paperFile: StructuredPaperFile) {
        self.paperFile = paperFile
        _remaining = State(initialValue: paperFile.paper.duration * 60)
    }

    var questions: [PracticeQuestion] {
        paperFile.questions.map { PracticeQuestion(bank: $0, chapter: "") }
    }

    var objectiveScore: Double {
        questions.filter { $0.isObjective && !$0.elective }.reduce(0) { total, q in
            total + earnedScore(for: q)
        } + (questions.filter { $0.isObjective && $0.elective }.map { earnedScore(for: $0) }.max() ?? 0)
    }

    var subjectiveScore: Double {
        questions.filter { !$0.isObjective && !$0.elective }.reduce(0) { total, q in
            total + earnedScore(for: q)
        } + (questions.filter { !$0.isObjective && $0.elective }.map { earnedScore(for: $0) }.max() ?? 0)
    }

    /// 单题得分（客观题自动判分，主观题按自评）。选考题由调用方只取最高一道。
    private func earnedScore(for q: PracticeQuestion) -> Double {
        if q.isObjective {
            let user = userAnswer(for: q)
            return q.grade(userAnswer: user) ? q.score : 0
        }
        return (selfMarks[q.id] == true) ? q.score : 0
    }

    /// 选考题说明（取首条 electiveNote，如“Q22 与 Q23 为两道 10 分选考题，考试只计其中一道”）。
    var electiveNote: String? {
        paperFile.questions.compactMap { $0.electiveNote }.first
    }

    var hasElective: Bool { questions.contains { $0.elective } }

    var totalScore: Double { objectiveScore + subjectiveScore }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    SBChip(text: "剩余 \(remaining / 60):\(String(format: "%02d", remaining % 60))",
                           systemImage: "timer",
                           tint: remaining <= 300 ? .red : .blue, selected: remaining <= 300)
                    Spacer()
                    SBChip(text: "已作答 \(questions.filter { !userAnswer(for: $0).isEmpty }.count)/\(questions.count) 题",
                           systemImage: "pencil.line", tint: .teal)
                    SBChip(text: "满分 \(Int(paperFile.paper.totalScore)) 分",
                           systemImage: "target", tint: .orange)
                }
                SBProportionBar(label: "作答进度",
                                value: questions.filter { !userAnswer(for: $0).isEmpty }.count,
                                total: max(1, questions.count), tint: .blue)
            }
            .padding(.horizontal).padding(.vertical, 10)
            .glassCard(cornerRadius: 24)
            .padding(.horizontal).padding(.top, 8)
            List {
                if submitted {
                    VStack(alignment: .leading, spacing: 12) {
                        SBDetailHeader(
                            title: "得分 \(formatNumber(totalScore)) / \(Int(paperFile.paper.totalScore))",
                            subtitle: "\(paperFile.paper.year)年\(paperFile.paper.province)\(paperFile.paper.subject) · 已交卷",
                            icon: "checkmark.seal.fill", tint: .teal, badge: "交卷成绩")
                        SBStatGrid {
                            SBStatCard(title: "客观题（自动判分）", value: Int(objectiveScore), unit: "分",
                                       icon: "checkmark.circle.fill", tint: .green,
                                       valueText: formatNumber(objectiveScore))
                            SBStatCard(title: "主观题（自评）", value: Int(subjectiveScore), unit: "分",
                                       icon: "pencil.and.list.clipboard", tint: .orange,
                                       valueText: formatNumber(subjectiveScore))
                        }
                        SBProportionBar(label: "得分率",
                                        value: Int(totalScore.rounded()),
                                        total: max(1, Int(paperFile.paper.totalScore.rounded())),
                                        tint: .teal,
                                        valueText: "\(formatNumber(totalScore))/\(Int(paperFile.paper.totalScore)) 分")
                            .padding(14)
                            .glassCard(cornerRadius: 24)
                        if hasElective, let note = electiveNote {
                            RichMathText(note, fontSize: 13, color: .secondary)
                        }
                        Text("主观题请逐题对照答案自评：点“得分”或“不得分”。")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    .sbAppear()
                }
                ForEach(questions) { q in
                    ExamQuestionRow(question: q, answers: $answers, multiAnswers: $multiAnswers,
                                    submitted: submitted, selfMark: Binding(
                                        get: { selfMarks[q.id] },
                                        set: { selfMarks[q.id] = $0 }
                                    ))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            if !submitted {
                Button("交卷") { showSubmitConfirm = true }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .buttonStyle(GlassProminentButtonStyle())
                    .padding()
            }
        }
        .background(GlassBackground())
        .navigationTitle("\(paperFile.paper.year)年\(paperFile.paper.province)\(paperFile.paper.subject)")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { startTimer() }
        .onDisappear { timerCancellable?.cancel() }
        .alert("确认交卷？", isPresented: $showSubmitConfirm) {
            Button("交卷", role: .destructive) { submit() }
            Button("继续做题", role: .cancel) {}
        } message: {
            let answered = questions.filter { !userAnswer(for: $0).isEmpty }.count
            Text("已作答 \(answered)/\(questions.count) 题，交卷后可查看得分与解析。")
        }
        .alert("时间到，已自动交卷", isPresented: $timeUp) {
            Button("查看得分", role: .cancel) {}
        }
        .hideFloatingTabBarOnDetail()
    }

    private func userAnswer(for q: PracticeQuestion) -> String {
        if q.type.contains("多选") { return (multiAnswers[q.id] ?? []).sorted().joined() }
        return answers[q.id] ?? ""
    }

    private func startTimer() {
        timerCancellable?.cancel()
        timerCancellable = Timer.publish(every: 1, on: .main, in: .common).autoconnect().sink { _ in
            if submitted { return }
            if remaining > 0 {
                remaining -= 1
            } else {
                submit()
                timeUp = true
            }
        }
    }

    private func submit() {
        if submitted { return }
        submitted = true
        // v10 交卷落盘演练记录（客观分；主观自评后不回写，如实为交卷时分）
        BackupStore.recordDrill(paperId: paperFile.paper.id,
                                score: Int(objectiveScore.rounded()),
                                totalScore: Int(paperFile.paper.totalScore.rounded()))
        timerCancellable?.cancel()
        // 答错的客观题自动进错题集
        for q in questions where q.isObjective {
            if !q.grade(userAnswer: userAnswer(for: q)) {
                favorites.addWrongQuestion(q.id)
            }
        }
    }
}

struct ExamQuestionRow: View {
    var question: PracticeQuestion
    @Binding var answers: [String: String]
    @Binding var multiAnswers: [String: Set<String>]
    var submitted: Bool
    @Binding var selfMark: Bool?
    @State private var showAnswer = false

    @ViewBuilder
    private func scoreButton(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        if selected {
            Button(title, action: action)
                .frame(maxWidth: .infinity, minHeight: 44)
                .buttonStyle(GlassProminentButtonStyle())
        } else {
            Button(title, action: action)
                .frame(maxWidth: .infinity, minHeight: 44)
                .buttonStyle(SBGlassCapsuleButtonStyle())
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                SBChip(text: "第 \(question.no ?? 0) 题", systemImage: "number", tint: .blue, selected: true)
                SBChip(text: question.type, tint: .indigo)
                SBChip(text: "\(formatNumber(question.score)) 分", systemImage: "target", tint: .orange)
                if question.elective {
                    SBChip(text: "选考（二选一，只计一道）", tint: .purple)
                }
                Spacer()
                if submitted && question.isObjective {
                    let ok = question.grade(userAnswer: userAnswer)
                    Image(systemName: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(ok ? .green : .red)
                }
            }
            // 题干散文与 $...$ 公式混排富排版（分数上下结构，不露 LaTeX 源码）
            RichMathText(question.stem, fontSize: 17)
            if let figure = question.figure, !figure.isEmpty {
                FigureSVGView(svg: figure)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            if let note = question.figureNote, !note.isEmpty { RichMathText(note, fontSize: 13, color: .secondary) }
            if question.isChoice {
                ForEach(question.options, id: \.self) { opt in
                    let letter = String(opt.prefix(1))
                    if question.type.contains("多选") {
                        let selected = multiAnswers[question.id]?.contains(letter) == true
                        Button {
                            var set = multiAnswers[question.id] ?? []
                            if selected { set.remove(letter) } else { set.insert(letter) }
                            multiAnswers[question.id] = set
                        } label: {
                            optionLabel(opt, selected: selected)
                        }
                        .buttonStyle(PressableButtonStyle())
                        .disabled(submitted)
                    } else {
                        let selected = answers[question.id] == letter
                        Button { answers[question.id] = letter } label: {
                            optionLabel(opt, selected: selected)
                        }
                        .buttonStyle(PressableButtonStyle())
                        .disabled(submitted)
                    }
                }
            } else if question.isFill {
                TextField("填空作答", text: Binding(
                    get: { answers[question.id] ?? "" },
                    set: { answers[question.id] = $0 }
                ))
                .glassField()
                .disabled(submitted)
            } else {
                TextEditor(text: Binding(
                    get: { answers[question.id] ?? "" },
                    set: { answers[question.id] = $0 }
                ))
                .frame(minHeight: 80)
                .padding(6)
                .background(Material.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .disabled(submitted)
                if submitted {
                    HStack(spacing: 12) {
                        scoreButton(title: "得分", selected: selfMark == true) { selfMark = true }
                        scoreButton(title: "不得分", selected: selfMark == false) { selfMark = false }
                    }
                }
            }
            // 演练模式交卷前严禁查看答案，交卷后才显示
            if submitted {
                // 自定义展开（不用 DisclosureGroup：它在 List 行内会把
                // RichMathText 流式布局压成一行省略号且点不开，真机截图）。
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { showAnswer.toggle() }
                } label: {
                    HStack {
                        Text(showAnswer ? "收起答案" : "查看答案")
                        Spacer()
                        Image(systemName: showAnswer ? "chevron.up" : "chevron.down")
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if showAnswer {
                    VStack(alignment: .leading, spacing: 6) {
                        RichMathText("答案：\(question.answer.isEmpty ? "见解析" : question.answer)",
                                     fontSize: 17)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                        if !question.analysis.isEmpty {
                            RichMathText(question.analysis, fontSize: 15, color: .secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 4)
                }
            }
        }
        .sbCardRow()
        .sbAppear()
    }

    private var userAnswer: String {
        if question.type.contains("多选") { return (multiAnswers[question.id] ?? []).sorted().joined() }
        return answers[question.id] ?? ""
    }

    private func optionLabel(_ opt: String, selected: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(selected ? .blue : .secondary)
            RichMathText(opt, fontSize: 17).frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .background(selected ? Color.blue.opacity(0.1) : Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .frame(minHeight: 44)
    }
}

// MARK: - 考点匹配出题

struct TopicMatchView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var favorites: FavoritesStore
    @Environment(\.dismiss) private var dismiss
    @State private var keyword = ""
    @State private var results: [(question: PracticeQuestion, score: Int)] = []
    @State private var hasSearched = false
    @State private var selectedIds: Set<String> = []
    @State private var setName = ""
    @State private var showSaveResult = false
    @State private var saveMessage = ""
    /// 刚生成的 PDF（单题或套卷）：弹出面板供打开预览 / 分享 / 保存到文件。
    @State private var generatedItem: GeneratedPDFItem?
    @AppStorage("topicMatchSubject") private var subjectFilter = "全部"
    @State private var typeFilter = "全部题型"
    @State private var sourceFilter = "全部来源"
    @State private var sortMode = "相关度"
    @State private var visibleCount = 100 // 分页加载：总数真实全量，列表逐页展开
    @AppStorage("topicMatchHistory") private var historyRaw = ""
    // v10：结果缓存 @State（此前 computed 每行重算过滤+排序，O(n²) 卡顿）
    @State private var displayResults: [(question: PracticeQuestion, score: Int)] = []
    private func refreshDisplay() {
        var r = results.filter { (typeFilter == "全部题型" || $0.question.type.contains(typeFilter)) && (sourceFilter == "全部来源" || $0.question.sourceKind == sourceFilter) }
        if sortMode == "年份新→旧" { r.sort { $0.question.year > $1.question.year } }
        if sortMode == "分值高→低" { r.sort { $0.question.score > $1.question.score } }
        displayResults = r
    }
    private func runSearch() {
        results = matchQuestions(keyword: keyword, pool: store.allPracticeQuestions, subject: subjectFilter)
        refreshDisplay()
        selectedIds.removeAll(); hasSearched = true; visibleCount = 100
        var h = historyRaw.split(separator: "|").map(String.init).filter { $0 != keyword }
        h.insert(keyword, at: 0); historyRaw = h.prefix(8).joined(separator: "|")
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(spacing: 10) {
                    TextField("输入考点关键词，例如：异面直线夹角、椭圆动点、弦长", text: $keyword)
                        .glassField()
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(["全部", "数学", "英语", "物理", "化学", "生物"], id: \.self) { subj in
                                Button(subj) { subjectFilter = subj; if hasSearched { runSearch() } }
                                    .buttonStyle(SBGlassCapsuleButtonStyle(filled: subjectFilter == subj))
                                    .frame(minHeight: 44)
                            }
                        }
                    }
                    HStack(spacing: 8) {
                        Picker("题型", selection: $typeFilter) { ForEach(["全部题型", "单选", "多选", "填空", "解答"], id: \.self) { Text($0).tag($0) } }.pickerStyle(.menu)
                        Picker("来源", selection: $sourceFilter) { ForEach(["全部来源", "真题", "模拟", "题库"], id: \.self) { Text($0).tag($0) } }.pickerStyle(.menu)
                        Picker("排序", selection: $sortMode) { ForEach(["相关度", "年份新→旧", "分值高→低"], id: \.self) { Text($0).tag($0) } }.pickerStyle(.menu)
                        Button("随机抽10题") { displayResults.shuffle(); selectedIds = Set(displayResults.prefix(10).map { $0.question.id }) }.frame(minHeight: 44)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(["外接球", "导数", "数列", "电磁感应", "原电池", "遗传"], id: \.self) { hot in
                                Button(hot) { keyword = hot; runSearch() }.buttonStyle(SBGlassCapsuleButtonStyle()).frame(minHeight: 44)
                            }
                            ForEach(historyRaw.split(separator: "|").map(String.init), id: \.self) { h in
                                Button(h) { keyword = h; runSearch() }.buttonStyle(SBGlassCapsuleButtonStyle()).frame(minHeight: 44)
                            }
                        }
                    }
                    Button("匹配题目") { runSearch() }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .buttonStyle(GlassProminentButtonStyle())
                    .disabled(keyword.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding()
                if hasSearched {
                    HStack {
                        Text("共匹配 \(displayResults.count) 题（已显示 \(min(visibleCount, displayResults.count)) 题），已选篮子 \(selectedIds.count) 题")
                            .font(.subheadline).foregroundStyle(.secondary)
                        Spacer()
                        Button(!displayResults.isEmpty && displayResults.allSatisfy { selectedIds.contains($0.question.id) } ? "取消全选" : "全选") {
                            if !displayResults.isEmpty && displayResults.allSatisfy({ selectedIds.contains($0.question.id) }) {
                                selectedIds.subtract(displayResults.map { $0.question.id })
                            } else {
                                selectedIds.formUnion(displayResults.map { $0.question.id })
                            }
                        }
                        .frame(minHeight: 44)
                    }
                    .padding(.horizontal)
                }
                List {
                    if hasSearched && results.isEmpty {
                        EmptyStateView(text: "没有匹配到题目，换个关键词试试", systemImage: "magnifyingglass")
                    }
ForEach(Array(displayResults.prefix(visibleCount)).indices, id: \.self) { rIdx in
let item = displayResults[rIdx]
let q = item.question
                        let selected = selectedIds.contains(q.id)
                        HStack(alignment: .top, spacing: 10) {
                            Button {
                                if selected { selectedIds.remove(q.id) } else { selectedIds.insert(q.id) }
                            } label: {
                                Image(systemName: selected ? "checkmark.square.fill" : "square")
                                    .foregroundStyle(selected ? .blue : .secondary)
                                    .font(.title3)
                            }
                            .buttonStyle(PressableButtonStyle())
                            .frame(minWidth: 44, minHeight: 44)
                            NavigationLink(destination: QuestionPracticeView(question: q)) {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        SBChip(text: q.type, tint: .indigo)
                                        if !q.subject.isEmpty { SBChip(text: q.subject, tint: .teal) }
                                        SBChip(text: q.year > 0 ? "\(q.year) \(q.sourceKind)" : q.sourceKind, tint: .orange)
                                        Text(q.id).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                    }
                                    // 列表截断行保留 Text（同 ExerciseViews 取舍）：
                                    // plain 分数已上标⁄下标式，无斜杠分数
                                    Text(LatexRenderer.renderMixed(q.stem)).font(.subheadline).lineLimit(3)
                                    if let figure = q.figure, !figure.isEmpty {
                                        // v10 行内题图缩略（小图，点开看大图）
                                        FigureSVGView(svg: figure)
                                            .frame(width: 120)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.primary.opacity(0.12)))
                                    }
                                    Text("点开预览：题干 / 选项 / 立即看解析")
                                        .font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                            .buttonStyle(PressableButtonStyle())
                            // 单题下载成 PDF（生成后可分享 / 保存到文件，并归入合成套题）
                            // 下方小字为引用次数（v9.52）：单题/套卷生成成功 +1，预览不计。
                            VStack(alignment: .trailing, spacing: 2) {
                                Button {
                                    generateSingle(q)
                                } label: {
                                    VStack(spacing: 2) {
                                        Image(systemName: "arrow.down.doc")
                                        Text("单题PDF").font(.caption2)
                                    }
                                }
                                .buttonStyle(PressableButtonStyle())
                                .frame(minWidth: 52, minHeight: 44)
                                .accessibilityLabel("把这道题下载成 PDF")
                                Text(favorites.refCountLabel(for: q.id))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                    .accessibilityLabel(favorites.refCountLabel(for: q.id))
                            }
                            .frame(width: 72, alignment: .trailing)
                        }
                        .sbCardRow()
                        .sbAppear()
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    }
                    if visibleCount < displayResults.count {
                        Button("加载更多（还剩 \(displayResults.count - visibleCount) 题）") { visibleCount += 100 }
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .listRowBackground(Color.clear).listRowSeparator(.hidden)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                if !selectedIds.isEmpty {
                    VStack(spacing: 8) {
                        TextField("套题名称（可重命名）", text: $setName)
                            .glassField()
                        Button("生成套卷 PDF（已选 \(selectedIds.count) 题）") {
                            generateSet()
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .buttonStyle(GlassProminentButtonStyle())
                    }
                    .padding(14)
                    .glassCard(cornerRadius: 24)
                    .padding(.horizontal).padding(.bottom, 10)
                    .sbAppear()
                } else if hasSearched && !results.isEmpty {
                    Text("勾选多道题后，这里会出现「生成套卷」按钮；单题可点右侧「单题PDF」直接下载。")
                        .font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal).padding(.vertical, 8)
                }
            }
            .background(GlassBackground())
            .navigationTitle("考点匹配出题")
            .onChange(of: typeFilter) { _ in refreshDisplay() }
            .onChange(of: sourceFilter) { _ in refreshDisplay() }
            .onChange(of: sortMode) { _ in refreshDisplay() }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .alert("合成套题", isPresented: $showSaveResult) {
                Button("好的", role: .cancel) {}
            } message: {
                Text(saveMessage)
            }
            .sheet(item: $generatedItem) { item in
                GeneratedPDFSheet(item: item).sbSheetStyle()
            }
            .onAppear {
                setName = "考点匹配套题"
            }
        }
    }

    private func generateSet() {
        let chosen = results.map { $0.question }.filter { selectedIds.contains($0.id) }
        guard !chosen.isEmpty else { return }
        let name = setName.trimmingCharacters(in: .whitespaces).isEmpty ? "考点匹配套题" : setName
        registerPDF(name: name, questions: chosen)
    }

    /// 单题 PDF：标题带题型与题目 id，生成后同样归入「我的 → 合成套题」便于找回。
    private func generateSingle(_ q: PracticeQuestion) {
        registerPDF(name: "单题-\(q.type)-\(q.id)", questions: [q])
    }

    private func registerPDF(name: String, questions: [PracticeQuestion]) {
        guard let url = PDFBuilder.makeQuestionsPDF(title: name, questions: questions) else {
            saveMessage = "PDF 生成失败，请重试。"
            showSaveResult = true
            return
        }
        let set = GeneratedSet(id: UUID().uuidString, name: name,
                               questionIds: questions.map { $0.id },
                               createdAt: Date(), filename: url.lastPathComponent)
        favorites.addGeneratedSet(set)
        // 引用计数（v9.52）：单题与套卷共用此成功入口，被引用每题 +1；失败走 guard 不到此。
        favorites.recordQuestionReferences(ids: questions.map { $0.id })
        // 生成成功直接弹出面板：打开预览 / 分享到其他应用 / 保存到「文件」。
        generatedItem = GeneratedPDFItem(url: url, name: name, count: questions.count)
    }
}

/// 刚生成的 PDF（单题或套卷），供分享面板使用。
struct GeneratedPDFItem: Identifiable {
    let id = UUID()
    var url: URL
    var name: String
    var count: Int
}

/// 生成成功面板：本地已存入「我的 → 合成套题」，这里可立即预览、分享或保存到文件。
struct GeneratedPDFSheet: View {
    var item: GeneratedPDFItem
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                SBDetailHeader(title: "PDF 已生成",
                               subtitle: "“\(item.name)”已存入「我的 → 合成套题」",
                               icon: "checkmark.circle.fill", tint: .green, badge: "生成成功")
                    .sbAppear()
                SBStatGrid {
                    SBStatCard(title: "题目数量", value: item.count, unit: "题",
                               icon: "list.number", tint: .blue)
                    SBStatCard(title: "本地文件", value: 0, icon: "doc.fill", tint: .teal,
                               subtitle: item.url.lastPathComponent, valueText: "已保存")
                }
                .sbAppear(0.05)
                Text("本地文件：\(item.url.lastPathComponent)")
                    .font(.footnote).foregroundStyle(.secondary)
                NavigationLink(destination: LocalPDFView(url: item.url, title: item.name)) {
                    Label("打开预览", systemImage: sbSymbol("doc.text.magnifyingglass"))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(SBGlassCapsuleButtonStyle())
                // ShareLink 系统分享面板含「存储到文件」与各 App 分享，一并覆盖保存与分享。
                ShareLink(item: item.url) {
                    Label("分享 / 保存到文件", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(GlassProminentButtonStyle())
                Spacer()
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(GlassBackground())
            .navigationTitle("合成套题")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
        .sbSheetStyle()
    }
}
