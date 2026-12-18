import SwiftUI

// MARK: - 四大重点专区（Victoria 2026-12-17 指定，首页置顶）
//
// 专区按关键词/标签聚合实验、模型、考点、公式（数据线只需给条目
// 打上对应标签或在标题/摘要中含关键词即可自动入区，无需改代码）。
// 架构依据：~/workspace/proactivity/physx-detailed-architecture.md。

struct FocusZone: Identifiable, Hashable {
    var id: String
    var title: String
    var subtitle: String
    var icon: String
    var gradientIndex: Int
    var sceneKind: String
    var keywords: [String]
    var subtopics: [(title: String, detail: String)]

    static func == (lhs: FocusZone, rhs: FocusZone) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    func matches(_ fields: [String]) -> Bool {
        keywords.contains { kw in fields.contains { $0.contains(kw) } }
    }
}

enum FocusZones {
    static let all: [FocusZone] = [
        FocusZone(
            id: "electric", title: "电学双层",
            subtitle: "微观电场粒子 ↔ 宏观电路交直流电动势",
            icon: "bolt.fill", gradientIndex: 3, sceneKind: "electricField",
            keywords: ["电学双层", "电场", "电路", "电动势", "电流", "电阻",
                       "交流", "变压器", "电势", "伏安", "电容器"],
            subtopics: [
                ("微观层", "电场线/等势面 3D、试探电荷受力与电势能读数、导体中自由电子漂移 vs 电场传播、静电屏蔽与尖端放电。"),
                ("宏观层", "电路搭建台：电源、电阻、滑动变阻器、电表、电容器；串并联、闭合电路欧姆定律、路端电压、伏安法内外接误差。"),
                ("交直流电动势", "E=U+Ir 图像斜率截距；交流发电机线圈旋转同步生成正弦图像；变压器与远距离输电全链；电容器充放电微观电荷搬运。"),
                ("双视角", "同一电路一键切换宏观电路图/实物台与微观电子流/电场，电流方向与电子方向反向明示。"),
            ]),
        FocusZone(
            id: "composite", title: "复合场",
            subtitle: "磁场 · 洛伦兹力 · 电磁感应 · 三场叠加",
            icon: "atom", gradientIndex: 2, sceneKind: "compositeField",
            keywords: ["复合场", "磁场", "洛伦兹", "速度选择", "电磁感应",
                       "导体棒", "安培", "质谱", "回旋"],
            subtopics: [
                ("磁场基础", "磁感线 3D（条形磁铁、通电直导线、环形电流、螺线管），安培力与洛伦兹力矢量三维正交演示。"),
                ("带电粒子", "匀强磁场圆周/螺旋、速度选择器、质谱仪、回旋加速器、磁聚焦、霍尔效应。"),
                ("复合场", "重力+电场类平抛与等效重力、电场+磁场漂移、三场叠加（电磁流量计、磁流体发电机）。"),
                ("电磁感应", "磁通量变化、楞次定律、导体棒切割/双棒、线框进出磁场图像、涡流与电磁阻尼。"),
            ]),
        FocusZone(
            id: "orbit", title: "天体圆周",
            subtitle: "匀变速 · 圆周临界 · 万有引力与变轨",
            icon: "globe.asia.australia.fill", gradientIndex: 0, sceneKind: "orbit",
            keywords: ["天体圆周", "天体", "圆周", "万有引力", "卫星", "变轨",
                       "平抛", "斜面", "匀变速", "连接体", "传送带", "板块"],
            subtopics: [
                ("匀变速", "打点计时器纸带、v–t/x–t 图像与运动同步、追及相遇、平抛斜抛分运动、传送带与板块模型。"),
                ("圆周", "水平面/竖直面圆周绳杆临界、圆锥摆、火车转弯、汽车过桥、离心现象。"),
                ("天体", "开普勒三定律、万有引力=向心力、卫星椭圆转移变轨、同步卫星、双星、宇宙速度；轨道参数滑杆实时改周期半径速度。"),
            ]),
        FocusZone(
            id: "wave", title: "波动单摆",
            subtitle: "单摆等时性 · 机械波传播 · 光的干涉",
            icon: "waveform.path.ecg", gradientIndex: 1, sceneKind: "pendulum",
            keywords: ["波动单摆", "单摆", "波动", "机械波", "波长", "干涉",
                       "共振", "振动", "衍射", "折射"],
            subtopics: [
                ("单摆", "摆长/摆角/质量滑杆，周期公式、等时性、摆钟、等效摆长、共振曲线。"),
                ("机械波", "横波纵波质点振动与波传播分离（质点不随波迁移）、波长波速频率三量联动、波的图像与振动图像互译、干涉衍射多普勒驻波。"),
                ("光波", "双缝干涉条纹间距、单缝衍射、薄膜干涉、折射全反射、透镜成像、偏振与电磁波谱。"),
            ]),
    ]

    static func zone(_ id: String) -> FocusZone? { all.first { $0.id == id } }
}

/// 首页 Tab：搜索入口 + 四大重点专区置顶 + 分类宫格 + 精选实验/模型 +
/// 今日例题 + 公式/常数/工具入口。信息密度高但分区清晰不杂乱。
struct HomeView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }


    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                hero
                focusZones
                diyEntry
                categoryGrid
                featuredExperiments
                featuredModels
                PhysExampleSectionView(topic: dailyTopic)
                toolEntries
            }
            .adaptivePage(regularMax: 1180)
            .padding(.vertical, 16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("物境PhysX")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// 今日例题主题按日期轮换四大专区
    private var dailyTopic: String {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        return ["电动势与闭合电路", "洛伦兹力与复合场", "天体圆周与变轨", "单摆与机械波"][day % 4]
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("把抽象变可见")
                        .font(.title.weight(.bold))
                    Text("把模型变可调 · 实验/模型/考点/公式一站打通")
                        .font(.subheadline).opacity(0.9)
                }
                Spacer()
                Image(systemName: "atom")
                    .font(.system(size: 44))
                    .opacity(0.9)
            }
            NavigationLink { GlobalSearchView() } label: {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                    Text("搜索实验、模型、考点、公式…")
                        .font(.subheadline)
                    Spacer()
                }
                .foregroundStyle(Color.black.opacity(0.65))
                .padding(.horizontal, 14).padding(.vertical, 11)
                .background(Color.white.opacity(0.92), in: Capsule())
            }
            .buttonStyle(.plain)
            .frame(maxWidth: isRegular ? 560 : .infinity, alignment: .leading)
            HStack(spacing: 18) {
                stat("\(store.data.experiments.count)", "实验")
                stat("\(store.data.models.count)", "模型")
                stat("\(store.data.allCheckpoints.count)", "考点")
                stat("\(store.data.formulas.count)", "公式")
                Spacer()
                if store.usingSampleData {
                    Text("样本数据")
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.white.opacity(0.25), in: Capsule())
                }
            }
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(Theme.heroGradient,
                    in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Theme.deepBlue.opacity(0.35), radius: 14, x: 0, y: 6)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 1) {
            Text(value).font(.headline.monospacedDigit())
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.caption2).opacity(0.85)
                .lineLimit(1).minimumScaleFactor(0.6)
        }
    }

    // 四大重点专区置顶（2×2 大卡）
    private var focusZones: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "重点专区", subtitle: "电学双层 · 复合场 · 天体圆周 · 波动单摆",
                          color: Theme.amber)
            LazyVGrid(columns: isRegular
                        ? [GridItem(.adaptive(minimum: 250, maximum: 420), spacing: 14)]
                        : [GridItem(.flexible(), spacing: 12),
                           GridItem(.flexible(), spacing: 12)],
                      spacing: isRegular ? 14 : 12) {
                ForEach(Array(FocusZones.all.enumerated()), id: \.element.id) { i, zone in
                    NavigationLink { FocusZoneDetailView(zone: zone) } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: zone.icon)
                                .font(.title2.weight(.semibold))
                            Text(zone.title)
                                .font(.headline)
                            Text(zone.subtitle)
                                .font(.caption)
                                .opacity(0.92)
                                .multilineTextAlignment(.leading)
                                .lineLimit(3)
                            Spacer(minLength: 0)
                            Text("\(zoneCount(zone)) 项内容")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(Color.white.opacity(0.25), in: Capsule())
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity,
                               minHeight: isRegular ? 156 : 132,
                               alignment: .topLeading)
                        .padding(14)
                        .background(Theme.tileGradient(zone.gradientIndex),
                                    in: RoundedRectangle(cornerRadius: Theme.corner,
                                                         style: .continuous))
                    }
                    .buttonStyle(PressableStyle())
                    .staggered(i)
                }
            }
        }
    }

    private func zoneCount(_ zone: FocusZone) -> Int {
        store.data.experiments.filter { zone.matches([$0.title, $0.category, $0.summary] + $0.tags) }.count
            + store.data.models.filter { zone.matches([$0.title, $0.category, $0.summary] + $0.tags) }.count
            + store.data.allCheckpoints.filter { zone.matches([$0.title, $0.chapterTitle] + $0.tags) }.count
    }

    private var diyEntry: some View {
        NavigationLink { PhysDiyView() } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Theme.tileGradient(3))
                        .frame(width: 56, height: 56)
                    Image(systemName: "wrench.and.screwdriver.fill")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("DIY 实验台")
                        .font(.headline).foregroundStyle(Color.primary)
                    Text("69 实验亲手搭建 · 选错看真实后果 · 重点：交直流 / 复合场 / 单摆测 g / 波长测量")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .physCard(padding: 14)
        }
        .buttonStyle(PressableStyle())
    }

    private var categoryGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "按分类探索", subtitle: "实验与模型按物理大类归档")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: isRegular ? 108 : 76,
                                                   maximum: isRegular ? 150 : 110),
                                         spacing: 12)], spacing: 12) {
                ForEach(Array(allCategories.enumerated()), id: \.element) { i, category in
                    NavigationLink { CategoryDetailView(category: category) } label: {
                        VStack(spacing: 7) {
                            ZStack {
                                Circle()
                                    .fill(Theme.tileGradient(i))
                                    .frame(width: isRegular ? 62 : 52,
                                           height: isRegular ? 62 : 52)
                                Image(systemName: Theme.categoryIcon(category))
                                    .foregroundStyle(.white)
                            }
                            Text(category)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(Color.primary)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Theme.card,
                                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Theme.cardStroke, lineWidth: 1))
                    }
                    .buttonStyle(PressableStyle())
                }
            }
        }
    }

    private var allCategories: [String] {
        var seen: [String] = []
        for c in store.experimentCategories + store.modelCategories
        where !seen.contains(c) { seen.append(c) }
        return seen
    }

    private var featuredExperiments: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "精选实验", subtitle: "3D 场景可旋转、参数可调")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(store.data.experiments.prefix(8)) { e in
                        NavigationLink(value: e) {
                            VStack(alignment: .leading, spacing: 8) {
                                ZStack(alignment: .bottomLeading) {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(Theme.categoryColor(e.category).gradient)
                                        .frame(width: isRegular ? 264 : 210,
                                               height: isRegular ? 112 : 92)
                                    Image(systemName: Theme.categoryIcon(e.category))
                                        .font(.title)
                                        .foregroundStyle(.white.opacity(0.95))
                                        .padding(12)
                                }
                                Text(e.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Color.primary)
                                    .lineLimit(1)
                                PhysRichText(e.summary, fontSize: 12, color: .secondary, maxLines: 2)
                                    .multilineTextAlignment(.leading)
                                HStack(spacing: 6) {
                                    TagPill(text: e.category,
                                            color: Theme.categoryColor(e.category))
                                    if !e.difficulty.isEmpty {
                                        TagPill(text: e.difficulty, color: Theme.amber)
                                    }
                                }
                            }
                            .frame(width: isRegular ? 264 : 210, alignment: .leading)
                            .physCard(padding: 12)
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var featuredModels: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "精选模型", subtitle: "理想化模型与典型情景")
            LazyVGrid(columns: PhysLayout.columns(regular: isRegular, minimum: 360),
                      spacing: 12) {
                ForEach(store.data.models.prefix(4)) { m in
                    NavigationLink(value: m) { ModelRow(model: m) }
                        .buttonStyle(PressableStyle())
                }
            }
        }
    }

    private var toolEntries: some View {
        LazyVGrid(columns: isRegular
                    ? [GridItem(.adaptive(minimum: 220, maximum: 340), spacing: 12)]
                    : Array(repeating: GridItem(.flexible(), spacing: 12), count: 4),
                  spacing: 12) {
            NavigationLink { FormulasView() } label: {
                entryTile(icon: "function", title: "公式库", index: 0)
            }
            NavigationLink { ConstantsView() } label: {
                entryTile(icon: "number.square.fill", title: "常数表", index: 1)
            }
            NavigationLink { CalculatorToolsView() } label: {
                entryTile(icon: "calculator.fill", title: "计算工具", index: 3)
            }
            NavigationLink { GlobalSearchView() } label: {
                entryTile(icon: "magnifyingglass", title: "全局搜索", index: 6)
            }
        }
        .buttonStyle(PressableStyle())
    }

    private func entryTile(icon: String, title: String, index: Int) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).font(.title3.weight(.semibold))
            Text(title).font(.caption.weight(.semibold))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, minHeight: 44)
        .padding(.vertical, 14)
        .background(Theme.tileGradient(index),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - 专区详情

struct FocusZoneDetailView: View {
    var zone: FocusZone
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }


    private var experiments: [Experiment] {
        store.data.experiments.filter {
            zone.matches([$0.title, $0.category, $0.summary, $0.principle] + $0.tags)
        }
    }
    private var models: [PhysModel] {
        store.data.models.filter {
            zone.matches([$0.title, $0.category, $0.summary, $0.principle] + $0.tags)
        }
    }
    private var checkpoints: [Checkpoint] {
        store.data.allCheckpoints.filter {
            zone.matches([$0.title, $0.bookTitle, $0.chapterTitle, $0.core] + $0.tags)
        }
    }
    private var formulas: [FormulaItem] {
        store.data.formulas.filter {
            zone.matches([$0.title, $0.category, $0.expression] + $0.tags)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: zone.icon).font(.largeTitle.weight(.semibold))
                    Text(zone.title).font(.title.weight(.bold))
                    Text(zone.subtitle).font(.subheadline).opacity(0.92)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .background(Theme.tileGradient(zone.gradientIndex),
                            in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                PhysStageView(sceneKind: zone.sceneKind, title: zone.title)
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "专区攻坚路线", subtitle: "按这条线把抽象变可见")
                    ForEach(Array(zone.subtopics.enumerated()), id: \.offset) { i, topic in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(i + 1)")
                                .font(.caption.weight(.bold)).foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(Theme.accent, in: Circle())
                            VStack(alignment: .leading, spacing: 3) {
                                Text(topic.title).font(.subheadline.weight(.semibold))
                                PhysRichText(topic.detail, fontSize: 15, color: .secondary)
                            }
                            Spacer(minLength: 0)
                        }
                    }
                }
                .physCard()
                if !experiments.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "相关实验", subtitle: "\(experiments.count) 个")
                        LazyVGrid(columns: PhysLayout.columns(regular: isRegular, minimum: 360), spacing: 12) {
                            ForEach(experiments) { e in
                                NavigationLink(value: e) { ExperimentRow(experiment: e) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                }
                if !models.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "相关模型", subtitle: "\(models.count) 个")
                        LazyVGrid(columns: PhysLayout.columns(regular: isRegular, minimum: 360), spacing: 12) {
                            ForEach(models) { m in
                                NavigationLink(value: m) { ModelRow(model: m) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                }
                if !checkpoints.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "相关考点", subtitle: "\(checkpoints.count) 个")
                        LazyVGrid(columns: PhysLayout.columns(regular: isRegular, minimum: 360), spacing: 12) {
                            ForEach(checkpoints) { cp in
                                NavigationLink(value: cp) { CheckpointRow(checkpoint: cp) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                }
                if !formulas.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "相关公式", subtitle: "\(formulas.count) 条")
                        LazyVGrid(columns: PhysLayout.columns(regular: isRegular, minimum: 360), spacing: 12) {
                            ForEach(formulas) { f in
                                NavigationLink(value: f) { FormulaRow(formula: f) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                }
                if experiments.isEmpty && models.isEmpty && checkpoints.isEmpty {
                    EmptyStateView(icon: zone.icon, title: "专区内容建设中",
                                   message: "相关实验、模型与考点将陆续入区，先从上方攻坚路线预习。")
                }
                PhysExamAnalysisSectionView(title: zone.title)
                PhysExampleSectionView(topic: zone.title + zone.subtitle)
            }
            .adaptivePage(regularMax: 1180)
            .padding(.vertical, 16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(zone.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 分类详情（首页宫格直达）

struct CategoryDetailView: View {
    var category: String
    @EnvironmentObject private var store: DataStore
    @Environment(\.horizontalSizeClass) private var hSize
    private var isRegular: Bool { hSize == .regular }


    private var experiments: [Experiment] {
        store.data.experiments.filter { $0.category == category }
    }
    private var models: [PhysModel] {
        store.data.models.filter { $0.category == category }
    }
    private var formulas: [FormulaItem] {
        store.data.formulas.filter { $0.category == category }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Theme.categoryColor(category).gradient)
                            .frame(width: 64, height: 64)
                        Image(systemName: Theme.categoryIcon(category))
                            .font(.title).foregroundStyle(.white)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(category).font(.title2.weight(.bold))
                        Text("\(experiments.count) 个实验 · \(models.count) 个模型 · \(formulas.count) 条公式")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                if !experiments.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "实验")
                        LazyVGrid(columns: PhysLayout.columns(regular: isRegular, minimum: 360), spacing: 12) {
                            ForEach(experiments) { e in
                                NavigationLink(value: e) { ExperimentRow(experiment: e) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                }
                if !models.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "模型")
                        LazyVGrid(columns: PhysLayout.columns(regular: isRegular, minimum: 360), spacing: 12) {
                            ForEach(models) { m in
                                NavigationLink(value: m) { ModelRow(model: m) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                }
                if !formulas.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "公式")
                        LazyVGrid(columns: PhysLayout.columns(regular: isRegular, minimum: 360), spacing: 12) {
                            ForEach(formulas) { f in
                                NavigationLink(value: f) { FormulaRow(formula: f) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                }
                if experiments.isEmpty && models.isEmpty && formulas.isEmpty {
                    EmptyStateView(icon: Theme.categoryIcon(category),
                                   title: "该分类内容建设中",
                                   message: "实验、模型与公式将陆续补充。")
                }
            }
            .adaptivePage(regularMax: 1180)
            .padding(.vertical, 16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(category)
        .navigationBarTitleDisplayMode(.inline)
    }
}
