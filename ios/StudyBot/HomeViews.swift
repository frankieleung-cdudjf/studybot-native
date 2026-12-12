// StudyBot — 首页（苹果风 UI 线 A 重构）：
// 顶栏玻璃圆钮 + 渐变头像（无传统导航栏）→ 问候大字 + 统计胶囊 → 玻璃搜索栏
// → 双大数字 → 堆叠卡轮播（今日任务 / 推荐考点 / 试卷入口）→ 学科分组列表
// → 工具分组列表 + 拍照主按钮。数据全部走既有 DataStore / FavoritesStore，
// 导航入口与旧版一一对应；册 → 章节 → 五段式 / 公式 / 拍照逻辑在文件尾部不变。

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
    @State private var showExamList = false
    @State private var showStats = false
    @FocusState private var searchFocused: Bool

    // MARK: 派生数据（既有 store，不新增数据源）

    private var allModules: [ReviewModule] { store.catalog?.modules ?? [] }
    private var totalPoints: Int { allModules.reduce(0) { $0 + $1.points.count } }
    private var studiedCount: Int {
        allModules.filter { favorites.studiedModuleIds.contains($0.id) }.count
    }

    /// 今日任务：按学科顺序的第一个未学模块；全部学完则回退到第一个模块复习
    private var todayModule: ReviewModule? {
        for key in store.subjectOrder {
            if let m = store.modules(for: key)
                .first(where: { !favorites.studiedModuleIds.contains($0.id) }) {
                return m
            }
        }
        return allModules.first
    }

    /// 推荐考点：按一年中的天数轮换一个未学模块（无未学则全库轮换），取其首个考点
    private var recommendedModule: ReviewModule? {
        let pool = allModules.filter { !favorites.studiedModuleIds.contains($0.id) }
        let source = pool.isEmpty ? allModules : pool
        guard !source.isEmpty else { return nil }
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        // 与今日任务错开，避免两张卡推同一模块
        var index = day % source.count
        if source.count > 1, source[index].id == todayModule?.id {
            index = (index + 1) % source.count
        }
        return source[index]
    }

    var filteredModules: [ReviewModule] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty, let catalog = store.catalog else { return [] }
        return catalog.modules.filter {
            $0.name.contains(q) || ($0.keywords ?? "").contains(q) || $0.chapter.contains(q)
        }
    }

    private var isSearching: Bool {
        !query.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var greeting: String {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<9: return "早上好"
        case 9..<12: return "上午好"
        case 12..<14: return "中午好"
        case 14..<18: return "下午好"
        case 18..<23: return "晚上好"
        default: return "夜深了"
        }
    }

    private var dateText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter.string(from: Date())
    }

    // MARK: 页面

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: SBLayout.sectionSpacing) {
                    topBar
                        .fadeUp(delay: 0)
                    greetingRow
                        .fadeUp(delay: 0.05)
                    searchBar
                        .fadeUp(delay: 0.10)

                    if isSearching {
                        searchResults
                    } else {
                        bigNumbers
                            .fadeUp(delay: 0.15)
                        stackedCards
                            .fadeUp(delay: 0.20)
                        subjectSection
                            .fadeUp(delay: 0.25)
                        toolSection
                            .fadeUp(delay: 0.30)
                    }
                }
                .padding(.horizontal, SBLayout.pageMargin)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .tabBarAutoHide()
            .floatingTabClearance()
            .background(GlassBackground())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showPhotoSolve) {
                PhotoSolveView(source: photoSource)
            }
            .sheet(isPresented: $showExamList) {
                ExamListView()
            }
            .sheet(isPresented: $showStats) {
                HomeStatsSheetView()
                    .presentationDetents([.large])
                    .presentationDragIndicator(.hidden)
                    .presentationCornerRadius(28)
            }
        }
    }

    // MARK: 顶栏：左搜索圆钮 + 中央渐变头像 + 右拍照/相册菜单

    private var topBar: some View {
        HStack {
            GlassCircleButton(systemImage: "magnifyingglass", accessibilityLabel: "搜索考点") {
                withAnimation(SBAnim.spring) { searchFocused = true }
            }
            Spacer()
            ZStack {
                Circle()
                    .fill(SBColor.brandGradient)
                    .frame(width: 54, height: 54)
                Circle()
                    .fill(LinearGradient(colors: [Color.white.opacity(0.35), Color.white.opacity(0)],
                                         startPoint: .top, endPoint: .center))
                    .frame(width: 54, height: 54)
                Image(systemName: "graduationcap.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .overlay(Circle().strokeBorder(Color.white.opacity(0.7), lineWidth: 1.5))
            .shadow(color: SBColor.brand.opacity(0.4), radius: 14, x: 0, y: 7)
            .accessibilityLabel("StudyBot")
            Spacer()
            Menu {
                Button { photoSource = .camera; showPhotoSolve = true } label: {
                    Label("拍照", systemImage: "camera.fill")
                }
                Button { photoSource = .library; showPhotoSolve = true } label: {
                    Label("相册", systemImage: "photo.fill")
                }
            } label: {
                Image(systemName: "camera.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 44, height: 44)
                    .background {
                        ZStack {
                            Circle().fill(Material.ultraThinMaterial)
                            Circle().fill(Color.white.opacity(0.55))
                        }
                    }
                    .overlay(
                        Circle().strokeBorder(
                            LinearGradient(colors: [Color.white.opacity(0.85),
                                                    Color.white.opacity(0.08)],
                                           startPoint: .top, endPoint: .bottom),
                            lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.10), radius: 10, x: 0, y: 4)
            }
            .buttonStyle(PressableButtonStyle(scale: 0.92))
            .accessibilityLabel("拍照解题")
        }
    }

    // MARK: 问候 + 统计胶囊

    private var greetingRow: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(greeting)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                Text(dateText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            GlassCapsuleButton(title: "学习统计", systemImage: "chart.bar.fill") {
                showStats = true
            }
        }
    }

    // MARK: 搜索栏（放大镜 + 清空）

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.secondary)
            TextField("搜索考点 / 模块，例如：电场、椭圆", text: $query)
                .focused($searchFocused)
                .submitLabel(.search)
            if !query.isEmpty {
                Button {
                    withAnimation(SBAnim.spring) { query = "" }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(.tertiary)
                        .frame(width: 32, height: 32)
                        .contentShape(Circle())
                }
                .buttonStyle(PressableButtonStyle(scale: 0.88))
                .accessibilityLabel("清空搜索")
            }
        }
        .glassField()
    }

    // MARK: 搜索结果（按学科分组列表）

    private var searchResults: some View {
        VStack(alignment: .leading, spacing: 20) {
            SectionHeader(title: "搜索结果",
                          subtitle: "共 \(filteredModules.count) 个模块")
            if filteredModules.isEmpty {
                EmptyStateView(text: "没有找到与“\(query)”相关的模块",
                               systemImage: "magnifyingglass")
                    .frame(maxWidth: .infinity)
                    .glassCard()
            } else {
                ForEach(store.subjectOrder, id: \.self) { key in
                    let modules = Array(filteredModules.filter { $0.subject == key }.prefix(20))
                    if !modules.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(store.subjectName(key))
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(SBColor.subjectTint(key))
                                .padding(.leading, 4)
                            GroupedListCard {
                                ForEach(Array(modules.enumerated()), id: \.element.id) { index, m in
                                    if index > 0 { GroupedDivider() }
                                    NavigationLink(destination: ModuleDetailView(module: m)) {
                                        GroupedListRow(
                                            icon: SBColor.subjectIcon(key),
                                            iconColors: SBColor.subjectGradient(key),
                                            title: m.name,
                                            subtitle: "\(m.chapter) · \(m.points.count) 个考点",
                                            value: m.frequency ?? "")
                                    }
                                    .buttonStyle(PressableButtonStyle(scale: 0.985))
                                }
                            }
                        }
                    }
                }
                if filteredModules.count > 20 {
                    Text("结果较多，每科先显示前 20 个，输入更具体的关键词可缩小范围。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: 双大数字：考点总数 | 已学模块

    private var bigNumbers: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 20) {
                StatBigNumber(value: totalPoints, label: "考点总数")
                Rectangle()
                    .fill(Color.primary.opacity(0.10))
                    .frame(width: 1, height: 64)
                StatBigNumber(value: studiedCount, label: "已学模块", tint: SBColor.brand)
                Spacer()
            }
            LabeledProgressRow(
                label: "模块完成率",
                valueText: allModules.isEmpty
                    ? "—"
                    : "\(studiedCount)/\(allModules.count) · \(Int((Double(studiedCount) / Double(allModules.count) * 100).rounded()))%",
                progress: allModules.isEmpty ? 0 : Double(studiedCount) / Double(allModules.count))
        }
        .padding(SBLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    // MARK: 堆叠卡：今日任务 / 推荐考点 / 试卷入口

    private var stackedCards: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "今日学习", subtitle: "横滑切换卡片")
            StackedCardCarousel(count: 3) { index in
                switch index {
                case 0: AnyView(todayCard)
                case 1: AnyView(recommendCard)
                default: AnyView(examCard)
                }
            }
        }
    }

    private var todayCard: some View {
        Group {
            if let m = todayModule {
                NavigationLink(destination: ModuleDetailView(module: m)) {
                    HomeStackCard(
                        colors: [SBColor.brand, SBColor.brandDeep],
                        icon: "checkmark.circle.fill",
                        eyebrow: "今日任务",
                        title: m.name,
                        subtitle: "\(store.subjectName(m.subject)) · \(m.chapter) · \(m.points.count) 个考点",
                        actionText: favorites.studiedModuleIds.contains(m.id) ? "复习一下" : "开始学习")
                }
                .buttonStyle(PressableButtonStyle(scale: 0.985))
            } else {
                HomeStackCard(colors: [SBColor.brand, SBColor.brandDeep],
                              icon: "checkmark.circle.fill",
                              eyebrow: "今日任务",
                              title: "题库加载中…",
                              subtitle: "稍等片刻，马上为你安排",
                              actionText: "请稍候")
            }
        }
    }

    private var recommendCard: some View {
        Group {
            if let m = recommendedModule {
                NavigationLink(destination: ModuleDetailView(module: m)) {
                    HomeStackCard(
                        colors: [Color(red: 0.62, green: 0.35, blue: 0.95),
                                 Color(red: 0.94, green: 0.40, blue: 0.62)],
                        icon: "sparkles",
                        eyebrow: "推荐考点",
                        title: m.points.first?.name ?? m.name,
                        subtitle: "\(store.subjectName(m.subject)) · \(m.name)",
                        actionText: "去看看")
                }
                .buttonStyle(PressableButtonStyle(scale: 0.985))
            } else {
                HomeStackCard(colors: [Color(red: 0.62, green: 0.35, blue: 0.95),
                                       Color(red: 0.94, green: 0.40, blue: 0.62)],
                              icon: "sparkles",
                              eyebrow: "推荐考点",
                              title: "题库加载中…",
                              subtitle: "稍等片刻，马上为你推荐",
                              actionText: "请稍候")
            }
        }
    }

    private var examCard: some View {
        Button { showExamList = true } label: {
            HomeStackCard(
                colors: [Color(red: 0.08, green: 0.66, blue: 0.62),
                         Color(red: 0.20, green: 0.78, blue: 0.45)],
                icon: "doc.text.fill",
                eyebrow: "试卷入口",
                title: "真题演练",
                subtitle: store.structuredPapers.isEmpty
                    ? "历年真题整卷演练，客观题自动判分"
                    : "\(store.structuredPapers.count) 套结构化真题 · \(store.structuredPapers.reduce(0) { $0 + $1.questions.count }) 题可演练",
                actionText: "开始演练")
        }
        .buttonStyle(PressableButtonStyle(scale: 0.985))
    }

    // MARK: 学科分组列表（五科 → SubjectBooksView）

    private var subjectSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "五科复习", subtitle: "册 → 章节 → 考点五段式")
            GroupedListCard {
                ForEach(Array(store.subjectOrder.enumerated()), id: \.element) { index, key in
                    if index > 0 { GroupedDivider() }
                    let modules = store.modules(for: key)
                    let studied = modules.filter { favorites.studiedModuleIds.contains($0.id) }.count
                    NavigationLink(destination: SubjectBooksView(subjectKey: key)) {
                        GroupedListRow(
                            icon: SBColor.subjectIcon(key),
                            iconColors: SBColor.subjectGradient(key),
                            title: store.subjectName(key),
                            subtitle: "\(modules.count) 个模块 · 已学 \(studied)/\(modules.count)",
                            value: "\(store.pointsCount(for: key)) 考点")
                    }
                    .buttonStyle(PressableButtonStyle(scale: 0.985))
                }
            }
        }
    }

    // MARK: 工具分组列表 + 拍照主按钮

    private var toolSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "工具", subtitle: "公式速查 · 动态演示 · 内置浏览器")
            GroupedListCard {
                NavigationLink(destination: FormulaSearchView()) {
                    GroupedListRow(icon: "function",
                                   iconColors: SBColor.subjectGradient("math"),
                                   title: "公式搜索",
                                   subtitle: "\(store.formulas.count) 条基础公式，关键词速查")
                }
                .buttonStyle(PressableButtonStyle(scale: 0.985))
                GroupedDivider()
                NavigationLink(destination: DemosView().hideFloatingTabBarOnDetail()) {
                    GroupedListRow(icon: "waveform.path.ecg",
                                   iconColors: SBColor.subjectGradient("physics"),
                                   title: "图形演示",
                                   subtitle: "函数 / 物理 / 化学 / 生物 / 地理动态模型")
                }
                .buttonStyle(PressableButtonStyle(scale: 0.985))
                GroupedDivider()
                NavigationLink(destination: BrowserHomeView()) {
                    GroupedListRow(icon: "globe",
                                   iconColors: SBColor.subjectGradient("chem"),
                                   title: "内置浏览器",
                                   subtitle: "Bing / 百度可切换，App 内打开")
                }
                .buttonStyle(PressableButtonStyle(scale: 0.985))
            }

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
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(GlassProminentButtonStyle())
            Text("拍照解题需在“我的 → 设置”中填写 API Key（DeepSeek / 豆包），填好后点“开始解题”即可在线解出完整解析。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

/// 堆叠卡卡面：渐变底 + 光晕 + 眉标 + 大标题 + 副标题 + 白色胶囊行动标。
/// 纯展示组件，点击由外层 NavigationLink / Button 承担。
struct HomeStackCard: View {
    var colors: [Color]
    var icon: String
    var eyebrow: String
    var title: String
    var subtitle: String
    var actionText: String

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle()
                .fill(Color.white.opacity(0.22))
                .frame(width: 200, height: 200)
                .blur(radius: 45)
                .offset(x: 150, y: -90)
            Image(systemName: icon)
                .font(.system(size: 92, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.16))
                .offset(x: 210, y: 46)
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .bold))
                    Text(eyebrow)
                        .font(.subheadline.weight(.bold))
                }
                .foregroundStyle(Color.white.opacity(0.9))
                Text(title)
                    .font(.system(size: 27, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Color.white.opacity(0.85))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                HStack(spacing: 6) {
                    Text(actionText)
                        .font(.subheadline.weight(.bold))
                    Image(systemName: "arrow.right")
                        .font(.caption.weight(.bold))
                }
                .foregroundStyle(colors.first ?? SBColor.brand)
                .padding(.horizontal, 16)
                .frame(minHeight: 38)
                .background(Color.white, in: Capsule())
                .shadow(color: Color.black.opacity(0.15), radius: 8, x: 0, y: 4)
                .padding(.top, 6)
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .contentShape(Rectangle())
    }
}

// MARK: - 学习统计 Sheet

/// 学习统计：深色头图 + 双列小卡（已学 / 错题 / 收藏题 / 收藏试卷）
/// + 各科柱状图 + 考点占比条 + 各科进度条 + 图标信息行。数据走既有 store。
struct HomeStatsSheetView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var favorites: FavoritesStore
    @Environment(\.dismiss) private var dismiss

    private var allModules: [ReviewModule] { store.catalog?.modules ?? [] }
    private var studiedCount: Int {
        allModules.filter { favorites.studiedModuleIds.contains($0.id) }.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SheetHeaderView(
                    title: "学习统计",
                    subtitle: "已学 \(studiedCount)/\(allModules.count) 个模块 · \(allModules.reduce(0) { $0 + $1.points.count }) 个考点",
                    systemImage: "chart.bar.fill") { dismiss() }
                    .fadeUp(delay: 0)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14),
                                    GridItem(.flexible(), spacing: 14)],
                          spacing: 14) {
                    InfoTileView(icon: "checkmark.circle.fill",
                                 iconColors: SBColor.subjectGradient("bio"),
                                 value: "\(studiedCount)",
                                 label: "已学模块",
                                 subtitle: "共 \(allModules.count) 个模块")
                    InfoTileView(icon: "exclamationmark.circle.fill",
                                 iconColors: [Color(red: 0.96, green: 0.42, blue: 0.36),
                                              Color(red: 0.98, green: 0.62, blue: 0.30)],
                                 value: "\(favorites.wrongQuestionIds.count)",
                                 label: "错题",
                                 subtitle: "错题集待复习")
                    InfoTileView(icon: "star.fill",
                                 iconColors: [Color(red: 0.98, green: 0.72, blue: 0.22),
                                              Color(red: 0.99, green: 0.85, blue: 0.35)],
                                 value: "\(favorites.favoriteQuestionIds.count)",
                                 label: "收藏题",
                                 subtitle: "收藏集题目")
                    InfoTileView(icon: "doc.text.fill",
                                 iconColors: SBColor.subjectGradient("math"),
                                 value: "\(favorites.favoritePaperIds.count)",
                                 label: "收藏试卷",
                                 subtitle: "试卷收藏套数")
                }
                .fadeUp(delay: 0.05)

                VStack(alignment: .leading, spacing: 16) {
                    SectionHeader(title: "各科已学模块", subtitle: "按学科统计已标记为已学的模块数")
                    MiniBarChart(items: store.subjectOrder.map { key in
                        MiniBarItem(
                            label: store.subjectName(key),
                            value: store.modules(for: key)
                                .filter { favorites.studiedModuleIds.contains($0.id) }.count,
                            color: SBColor.subjectTint(key))
                    })
                }
                .padding(SBLayout.cardPadding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()
                .fadeUp(delay: 0.10)

                VStack(alignment: .leading, spacing: 16) {
                    SectionHeader(title: "各科考点占比", subtitle: "五科考点数在总考点中的份额")
                    RatioBar(segments: store.subjectOrder.map { key in
                        RatioSegment(label: store.subjectName(key),
                                     value: Double(store.pointsCount(for: key)),
                                     color: SBColor.subjectTint(key))
                    })
                }
                .padding(SBLayout.cardPadding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()
                .fadeUp(delay: 0.15)

                VStack(alignment: .leading, spacing: 16) {
                    SectionHeader(title: "各科学习进度", subtitle: "已学模块 / 该科模块总数")
                    ForEach(store.subjectOrder, id: \.self) { key in
                        let modules = store.modules(for: key)
                        let studied = modules
                            .filter { favorites.studiedModuleIds.contains($0.id) }.count
                        LabeledProgressRow(
                            label: store.subjectName(key),
                            valueText: "\(studied)/\(modules.count)",
                            progress: modules.isEmpty ? 0 : Double(studied) / Double(modules.count),
                            tint: SBColor.subjectTint(key))
                    }
                }
                .padding(SBLayout.cardPadding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()
                .fadeUp(delay: 0.20)

                VStack(spacing: 0) {
                    IconInfoRow(icon: "function", tint: SBColor.subjectTint("math"),
                                title: "公式库", value: "\(store.formulas.count) 条")
                    GroupedDivider(leadingInset: 44)
                    IconInfoRow(icon: "doc.text.fill", tint: SBColor.subjectTint("chem"),
                                title: "结构化真题",
                                value: "\(store.structuredPapers.count) 套")
                    GroupedDivider(leadingInset: 44)
                    IconInfoRow(icon: "waveform.path.ecg", tint: SBColor.subjectTint("physics"),
                                title: "演示模型", value: "\(store.demos.count) 个")
                }
                .padding(.horizontal, SBLayout.cardPadding)
                .padding(.vertical, 8)
                .glassCard()
                .fadeUp(delay: 0.25)
            }
            .padding(.horizontal, SBLayout.pageMargin)
            .padding(.top, 16)
            .padding(.bottom, 32)
        }
        .background(GlassBackground())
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
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(store.subjectName(subjectKey))
                    .font(.title3.bold())
                Spacer()
                Image(systemName: SBColor.subjectIcon(subjectKey))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: SBLayout.iconSize, height: SBLayout.iconSize)
                    .background(
                        LinearGradient(colors: SBColor.subjectGradient(subjectKey),
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: SBLayout.iconRadius,
                                             style: .continuous))
            }
            Text("\(total) 个模块 · \(store.pointsCount(for: subjectKey)) 个考点")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ProgressView(value: progress)
                .tint(SBColor.subjectTint(subjectKey))
            Text("已学 \(studied)/\(total)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(SBLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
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
        GroupedListRow(icon: icon, title: title, subtitle: subtitle)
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
