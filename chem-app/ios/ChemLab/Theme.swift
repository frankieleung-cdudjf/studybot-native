import SwiftUI
import UIKit

/// 外观三档：跟随系统（默认）/ 浅色 / 深色。设置页选择、@AppStorage 持久化，
/// ChemLabApp 以 preferredColorScheme 应用（跟随系统 = nil）。
enum AppearanceMode: String, CaseIterable {
    case system, light, dark

    static let storageKey = "chem.appearance.mode"

    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }
    var icon: String {
        switch self {
        case .system: return chemSymbol("circle.lefthalf.filled")
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }
    var note: String {
        switch self {
        case .system: return "随系统外观自动切换（iPhone / Mac）"
        case .light: return "清爽浅底 · 深字 · 青绿强调"
        case .dark: return "深海墨绿 · 护眼沉浸"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// 原创视觉语言：青绿渐变大卡片 + 彩色圆角宫格 + 胶囊搜索/筛选。
/// 页面 chrome（背景/卡片/描边/强调色）随外观自适应：浅色为清爽浅底+白卡+深字，
/// 深色保持深海墨绿；3D 舞台本身恒为深色 CG 舞台（像游戏场景），不随外观洗白。
/// 液态玻璃（毛玻璃材质）只用于导航栏 / Tab 栏 / 重点控件，内容区用标准材质卡片。
/// 部署目标 iOS 16，无 iOS 26 的 glassEffect API，故以 ultraThinMaterial 实现同等层次。
enum Theme {
    /// 随 colorScheme 自适应的动态色（UIColor trait 解析，浅/深各一套）
    private static func adaptive(light: (CGFloat, CGFloat, CGFloat, CGFloat),
                                 dark: (CGFloat, CGFloat, CGFloat, CGFloat)) -> Color {
        Color(uiColor: UIColor { trait in
            let c = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: c.3)
        })
    }

    /// 主强调青绿：浅色下压深保证白底可读，深色下保持明亮
    static let teal = adaptive(light: (0.00, 0.52, 0.45, 1),
                               dark: (0.05, 0.78, 0.66, 1))
    /// 薄荷亮色：主要用于深色 3D 舞台叠层与渐变，恒定明亮
    static let mint = Color(red: 0.35, green: 0.92, blue: 0.72)
    static let deepTeal = Color(red: 0.02, green: 0.45, blue: 0.50)
    /// 琥珀：浅色下压深成焦糖色保证可读，深色下保持明亮
    static let amber = adaptive(light: (0.82, 0.50, 0.04, 1),
                                dark: (1.00, 0.72, 0.25, 1))

    static var heroGradient: LinearGradient {
        LinearGradient(colors: [deepTeal,
                                Color(red: 0.05, green: 0.78, blue: 0.66), mint],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// 页面底：浅色清爽浅灰绿，深色深海墨绿
    static let background = adaptive(light: (0.93, 0.97, 0.95, 1),
                                     dark: (0.02, 0.07, 0.09, 1))
    /// 卡片：浅色纯白（与浅底拉开层次、不洗白），深色墨绿卡
    static let card = adaptive(light: (1.00, 1.00, 1.00, 1),
                               dark: (0.06, 0.13, 0.15, 1))
    /// 次级填充（胶囊未选态等）：浅色浅灰绿，深色略亮于卡片
    static let cardMuted = adaptive(light: (0.90, 0.95, 0.93, 1),
                                    dark: (0.09, 0.18, 0.20, 1))
    /// 卡片描边：浅色下可见的青灰描边，深色下微光描边
    static let cardStroke = adaptive(light: (0.04, 0.30, 0.28, 0.16),
                                     dark: (1.00, 1.00, 1.00, 0.09))

    static let corner: CGFloat = 20

    static func tileGradient(_ index: Int) -> LinearGradient {
        let palettes: [[Color]] = [
            [Color(red: 0.02, green: 0.62, blue: 0.60), Color(red: 0.20, green: 0.88, blue: 0.66)],
            [Color(red: 0.10, green: 0.45, blue: 0.95), Color(red: 0.35, green: 0.75, blue: 1.00)],
            [Color(red: 0.55, green: 0.30, blue: 0.95), Color(red: 0.85, green: 0.45, blue: 0.95)],
            [Color(red: 0.98, green: 0.55, blue: 0.15), Color(red: 1.00, green: 0.78, blue: 0.30)],
            [Color(red: 0.95, green: 0.30, blue: 0.45), Color(red: 1.00, green: 0.55, blue: 0.45)],
            [Color(red: 0.15, green: 0.70, blue: 0.35), Color(red: 0.45, green: 0.90, blue: 0.45)],
        ]
        let colors = palettes[abs(index) % palettes.count]
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// 元素分类配色
    static func elementColor(category: String) -> Color {
        if category.contains("碱金属") { return Color(red: 0.95, green: 0.35, blue: 0.35) }
        if category.contains("碱土") { return Color(red: 0.98, green: 0.62, blue: 0.25) }
        if category.contains("过渡") { return Color(red: 0.98, green: 0.80, blue: 0.30) }
        if category.contains("镧") { return Color(red: 0.85, green: 0.45, blue: 0.85) }
        if category.contains("锕") { return Color(red: 0.65, green: 0.40, blue: 0.90) }
        if category.contains("卤") { return Color(red: 0.30, green: 0.85, blue: 0.55) }
        if category.contains("稀有") || category.contains("惰性") { return Color(red: 0.45, green: 0.65, blue: 1.00) }
        if category.contains("类金属") || category.contains("半金属") { return Color(red: 0.25, green: 0.75, blue: 0.70) }
        if category.contains("非金属") { return Color(red: 0.20, green: 0.80, blue: 0.45) }
        if category.contains("金属") { return Color(red: 0.55, green: 0.75, blue: 0.85) }
        return Color.gray
    }
}

// MARK: - iOS 16 兼容回落（部署目标 16.0，新系统保留原效果）

/// SF Symbol 名运行时回落：iOS 17/18 才有的符号名在 iPadOS 16.6 等
/// 旧系统上 UIImage(systemName:) 为 nil、图标会空白。先查当前系统
/// 是否真有该符号，有则原样用（新系统效果不变），没有才换 iOS 16
/// 可用的等价名。结果缓存，避免列表渲染反复查表。
func chemSymbol(_ name: String) -> String {
    ChemSymbolCompat.resolve(name)
}

enum ChemSymbolCompat {
    private static var cache: [String: String] = [:]
    private static let lock = NSLock()
    private static let fallback: [String: String] = [
        "flask": "testtube.2",
        "flask.fill": "testtube.2",
        "book.pages": "book.closed",
        "book.pages.fill": "book.closed.fill",
        "books.vertical": "book.closed.fill",
        "factory": "building.2",
        "factory.fill": "building.2.fill",
        "cube.transparent.fill": "cube.fill",
        "scalemass": "equal.circle",
        "scalemass.fill": "equal.circle.fill",
        "gauge.with.dots.needle.33percent": "gauge.with.needle.fill",
        "gauge.with.dots.needle.50percent": "gauge.with.needle.fill",
        "thermometer.medium": "thermometer",
        "thermometer.sun.fill": "thermometer.sun",
        "battery.100percent.bolt": "battery.100.bolt",
        "bubbles.and.sparkles.fill": "sparkles",
        "light.beacon.max.fill": "lightbulb.fill",
        "list.bullet.clipboard": "list.bullet",
        "list.bullet.clipboard.fill": "list.bullet",
        "list.clipboard.fill": "list.bullet",
        "list.bullet.rectangle.portrait.fill": "list.bullet",
        "square.grid.3x1.below.line.grid.1x2": "square.grid.3x3.fill",
        "circle.lefthalf.filled": "circle.lefthalf.fill",
        "shield.lefthalf.filled": "shield.lefthalf.fill",
        "exclamationmark.book.closed.fill": "exclamationmark.circle.fill",
        "text.book.closed": "book.closed",
        "chart.xyaxis.line": "chart.line.uptrend.xyaxis",
        "link.badge.plus": "link",
        "trash.slash.fill": "trash.fill",
        "scale.3d": "cube.fill",
    ]

    static func resolve(_ name: String) -> String {
        lock.lock()
        defer { lock.unlock() }
        if let hit = cache[name] { return hit }
        let resolved: String
        if UIImage(systemName: name) != nil {
            resolved = name
        } else {
            resolved = fallback[name] ?? "questionmark.circle"
        }
        cache[name] = resolved
        return resolved
    }
}

extension Scene {
    /// iOS 17 / macOS 13 defaultSize + windowResizability（Mac 窗口
    /// 默认 1280x860、内容最小尺寸）；iOS 16 回落系统默认窗口行为，
    /// Mac Catalyst（最低 macOS 15）仍生效，iPhone 行为不变。
    func chemWindowDefaults() -> some Scene {
        // SceneBuilder 不支持 #available 分支；该设置只对 Mac 窗口
        // 有意义（iPhone/iPad 上本就不生效），故按 Catalyst 编译分支。
        #if targetEnvironment(macCatalyst)
        self.defaultSize(width: 1280, height: 860)
            .windowResizability(.contentMinSize)
        #else
        self
        #endif
    }
}

// MARK: - 通用修饰

extension View {
    /// iOS 18 sidebarAdaptable（iPad regular 侧边栏 / compact 底部 Tab）；
    /// iOS 16/17 回落普通 TabView（底部 Tab，功能等价、无侧边栏形态）。
    /// Mac Catalyst 最低 macOS 15 不变，仍走 sidebarAdaptable。
    @ViewBuilder
    func chemSidebarAdaptableTabStyle() -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            self.tabViewStyle(.sidebarAdaptable)
        } else {
            self
        }
    }

    /// iOS 17 scrollClipDisabled（横滑行阴影/缩放不被裁切）；
    /// iOS 16 回落默认裁切，内容与交互不变，仅边缘阴影可能被切。
    @ViewBuilder
    func chemScrollClipDisabled() -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            self.scrollClipDisabled()
        } else {
            self
        }
    }

    /// iOS 18 presentationSizing(.page)（iPad sheet 页式尺寸）；
    /// iOS 16/17 回落默认 sheet 尺寸（presentationDetents 仍生效）。
    @ViewBuilder
    func chemPresentationPageSizing() -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            self.presentationSizing(.page)
        } else {
            self
        }
    }

    /// iOS 17 symbolEffect(.bounce)（收藏星标弹跳）；
    /// iOS 16 回落既有 scaleEffect + spring 动画（StarButton 内已有）。
    @ViewBuilder
    func chemSymbolBounce(value: Bool) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            self.symbolEffect(.bounce, value: value)
        } else {
            self
        }
    }

    func chemCard(padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .stroke(Theme.cardStroke, lineWidth: 1))
            .shadow(color: .black.opacity(0.08), radius: 10, x: 0, y: 4)
    }

    func pageBackground() -> some View {
        self
            .background(Theme.background.ignoresSafeArea())
            // 导航栏毛玻璃底衬：滚动内容不再与标题栏文字重叠
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
    }

    /// 底部 Tab 栏上方留白：最后一张卡片不被悬浮 Tab 栏遮挡
    func bottomTabClearance(_ height: CGFloat = 30) -> some View {
        self.safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: height)
        }
    }

    /// iPadOS 适配：正文/列表可读最大宽度居中，大屏不把卡片拉成全宽单列；
    /// compact（iPhone / 分屏窄窗）宽度小于上限，布局保持原样。
    func readableContentWidth(_ maxWidth: CGFloat = 1180) -> some View {
        self.frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
    }
}

/// iPadOS 适配列定义：以可用宽度自适应（horizontalSizeClass regular 时
/// 2–3 列，compact/分屏窄窗自动回落 1 列），不只判 idiom。
enum AdaptiveColumns {
    /// 物质/实验/收藏等卡片行：compact 单列原样，regular 多列
    static let card = [GridItem(.adaptive(minimum: 340, maximum: 560),
                                spacing: 14)]
}

/// 卡片按压缩放回弹
struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.96
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.32, dampingFraction: 0.62),
                       value: configuration.isPressed)
    }
}

/// 列表错峰淡入上移
struct StaggeredAppear: ViewModifier {
    let index: Int
    @State private var shown = false
    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 8)
            .onAppear {
                // 短动画+小延迟：切 Tab 时不再与上一页叠成重影
                withAnimation(.spring(response: 0.34, dampingFraction: 0.86)
                    .delay(Double(min(index, 6)) * 0.02)) {
                    shown = true
                }
            }
    }
}

extension View {
    func staggered(_ index: Int) -> some View { modifier(StaggeredAppear(index: index)) }
}

// MARK: - 通用组件

struct SectionTitle: View {
    var title: String
    var subtitle: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.title3.bold())
            if let subtitle {
                Text(subtitle).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 圆角胶囊搜索框
struct CapsuleSearchField: View {
    var placeholder: String
    @Binding var text: String
    var onSubmit: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.teal)
                .font(.body.weight(.semibold))
            TextField(placeholder, text: $text)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .onSubmit { onSubmit?() }
            if !text.isEmpty {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { text = "" }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("清空搜索")
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, text.isEmpty ? 16 : 2)
        .frame(minHeight: 52)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Theme.teal.opacity(0.35), lineWidth: 1))
        .shadow(color: Theme.teal.opacity(0.15), radius: 12, x: 0, y: 4)
    }
}

/// 胶囊筛选行
struct ChipRow: View {
    var options: [String]
    @Binding var selection: String

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options, id: \.self) { option in
                    let selected = option == selection
                    Button {
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) {
                            selection = option
                        }
                    } label: {
                        Text(option)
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
                            .scaleEffect(selected ? 1.04 : 1)
                    }
                    .buttonStyle(PressableStyle(scale: 0.93))
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 2)
        }
        .chemScrollClipDisabled()
    }
}

/// 收藏星标（弹跳动画，44pt 热区）
struct StarButton: View {
    var isFavorite: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isFavorite ? "star.fill" : "star")
                .font(.title3)
                .foregroundStyle(isFavorite ? Theme.amber : Color.secondary)
                .chemSymbolBounce(value: isFavorite)
                .scaleEffect(isFavorite ? 1.12 : 1)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.8))
        .accessibilityLabel(isFavorite ? "取消收藏" : "收藏")
        .animation(.spring(response: 0.35, dampingFraction: 0.5), value: isFavorite)
    }
}

struct EmptyStateView: View {
    var icon: String = "tray"
    var title: String
    var message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(Theme.teal)
                .padding(22)
                .background(Theme.teal.opacity(0.12), in: Circle())
            Text(title).font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
        .padding(.horizontal, 24)
    }
}

/// 详情页小节（标题 + 正文），正文为空时不渲染
struct DetailSection: View {
    var title: String
    var icon: String
    var text: String

    var body: some View {
        if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Label(title, systemImage: icon)
                    .font(.headline)
                    .foregroundStyle(Theme.teal)
                ChemText(text: text, size: 17)
            }
            .chemCard()
        }
    }
}

/// 详情页要点列表（高考要点等）
struct BulletSection: View {
    var title: String
    var icon: String
    var items: [String]
    var subscriptFormulas: Bool = false

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label(title, systemImage: icon)
                    .font(.headline)
                    .foregroundStyle(Theme.teal)
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(Theme.heroGradient)
                            .frame(width: 7, height: 7)
                            .padding(.top, 7)
                        ChemText(text: subscriptFormulas ? subscriptedFormula(item) : item, size: 17)
                    }
                }
            }
            .chemCard()
        }
    }
}

/// 难度星级
struct LevelStars: View {
    var level: Int
    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: i <= level ? "star.fill" : "star")
                    .font(.caption2)
                    .foregroundStyle(i <= level ? Theme.amber : Color.secondary.opacity(0.5))
            }
        }
        .accessibilityLabel("难度 \(level) 星")
    }
}

/// 小标签胶囊
struct TagChip: View {
    var text: String
    var tint: Color = Theme.teal
    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(tint.opacity(0.14), in: Capsule())
    }
}

func formatMass(_ value: Double) -> String {
    if value <= 0 { return "—" }
    if value == value.rounded() { return String(format: "%.0f", value) }
    return String(format: "%.2f", value)
}

// MARK: - 横杠分数文本（解析 \frac{分子}{分母}，手写式上下排版，禁用斜杠）

/// 数据中分数统一写作 \frac{分子}{分母}。本组件递归解析并以横线分数排版：
/// 分子在上、分母在下、横线宽度只覆盖分子分母较宽者并居中紧凑。
/// 无分数标记时退化为普通 Text，保留原生换行。
struct ChemText: View {
    var text: String
    var size: CGFloat = 17
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1
    private var scaledSize: CGFloat { min(size * scale, size * 1.6) }
    var weight: Font.Weight = .regular
    var color: Color = .primary
    var alignment: HorizontalAlignment = .leading

    var body: some View {
        if text.contains("\\frac{") {
            ChemFlowLayout(alignment: alignment, spacing: 2, lineSpacing: 4) {
                ForEach(Array(ChemToken.flatten(text).enumerated()), id: \.offset) { _, token in
                    ChemTokenView(token: token, size: scaledSize, weight: weight, color: color)
                }
            }
        } else {
            Text(text)
                .font(.system(size: scaledSize, weight: weight))
                .foregroundStyle(color)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

indirect enum ChemToken {
    case text(String)
    case frac([ChemToken], [ChemToken])

    /// 解析并把纯文本切成短片段，便于流式换行（中文按标点/长度切分）。
    static func flatten(_ s: String) -> [ChemToken] {
        parse(Array(s)).flatMap { token -> [ChemToken] in
            if case .text(let t) = token { return chunk(t).map { .text($0) } }
            return [token]
        }
    }

    private static func chunk(_ t: String) -> [String] {
        var out: [String] = []
        var cur = ""
        for ch in t {
            cur.append(ch)
            if "，。；：、,. ;:".contains(ch) || cur.count >= 8 {
                out.append(cur); cur = ""
            }
        }
        if !cur.isEmpty { out.append(cur) }
        return out
    }

    private static func parse(_ chars: [Character]) -> [ChemToken] {
        var i = 0
        func parseUntilBrace() -> [ChemToken] {
            var tokens: [ChemToken] = []
            var buf = ""
            func flush() { if !buf.isEmpty { tokens.append(.text(buf)); buf = "" } }
            while i < chars.count {
                if chars[i] == "}" { i += 1; break }
                if i + 6 < chars.count, String(chars[i..<(i + 6)]) == "\\frac{" {
                    flush()
                    i += 6
                    let num = parseUntilBrace()
                    var den: [ChemToken] = []
                    if i < chars.count, chars[i] == "{" {
                        i += 1
                        den = parseUntilBrace()
                    }
                    tokens.append(.frac(num, den))
                } else {
                    buf.append(chars[i]); i += 1
                }
            }
            flush()
            return tokens
        }
        return parseUntilBrace()
    }
}

struct ChemTokenView: View {
    var token: ChemToken
    var size: CGFloat
    var weight: Font.Weight
    var color: Color
    @State private var barWidth: CGFloat = 0

    var body: some View {
        switch token {
        case .text(let t):
            Text(t)
                .font(.system(size: size, weight: weight))
                .foregroundStyle(color)
                .fixedSize()
        case .frac(let num, let den):
            VStack(alignment: .center, spacing: 2) {
                ChemInlineTokens(tokens: num, size: size * 0.82, weight: weight, color: color)
                    .background(GeometryReader { g in
                        Color.clear.preference(key: ChemWidthKey.self, value: g.size.width)
                    })
                Rectangle()
                    .fill(color)
                    .frame(width: max(barWidth, 8), height: max(1.2, size * 0.07))
                ChemInlineTokens(tokens: den, size: size * 0.82, weight: weight, color: color)
                    .background(GeometryReader { g in
                        Color.clear.preference(key: ChemWidthKey.self, value: g.size.width)
                    })
            }
            .padding(.horizontal, 2)
            .onPreferenceChange(ChemWidthKey.self) { barWidth = $0 }
        }
    }
}

private struct ChemWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

struct ChemInlineTokens: View {
    var tokens: [ChemToken]
    var size: CGFloat
    var weight: Font.Weight
    var color: Color

    var body: some View {
        HStack(alignment: .center, spacing: 1) {
            ForEach(Array(tokens.enumerated()), id: \.offset) { _, token in
                ChemTokenView(token: token, size: size, weight: weight, color: color)
            }
        }
        .fixedSize()
    }
}

/// 简单流式布局：按行排布、超宽换行，行内垂直居中（分数与文字基线协调）。
struct ChemFlowLayout: Layout {
    var alignment: HorizontalAlignment = .leading
    var spacing: CGFloat = 2
    var lineSpacing: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        let rows = arrange(subviews: subviews, maxWidth: maxWidth)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.reduce(0) { $0 + $1.height } + lineSpacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: min(width, maxWidth), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(subviews: subviews, maxWidth: bounds.width)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            if alignment == .center { x += (bounds.width - row.width) / 2 }
            for item in row.items {
                let size = item.size
                item.view.place(at: CGPoint(x: x, y: y + (row.height - size.height) / 2),
                                proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + lineSpacing
        }
    }

    private struct Row {
        var items: [(view: LayoutSubview, size: CGSize)] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(subviews: Subviews, maxWidth: CGFloat) -> [Row] {
        var rows: [Row] = []
        var row = Row()
        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            let extra = row.items.isEmpty ? size.width : spacing + size.width
            if !row.items.isEmpty, row.width + extra > maxWidth {
                rows.append(row)
                row = Row()
            }
            if !row.items.isEmpty { row.width += spacing }
            row.items.append((sub, size))
            row.width += size.width
            row.height = max(row.height, size.height)
        }
        if !row.items.isEmpty { rows.append(row) }
        return rows
    }
}

// MARK: - 清晰化通用控件（去挤压 / 去重 / 44pt / Dynamic Type）

/// 横屏全屏请求（全屏演示用；退出时恢复竖屏）
enum Orientation {
    static func request(_ mask: UIInterfaceOrientationMask) {
        #if targetEnvironment(macCatalyst)
        // Mac 窗口自由缩放、无设备方向：周期表默认竖屏/点按横屏是
        // iOS 规则，Mac 宽窗直接适宽全表，绝不强制改窗口比例。
        return
        #else
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene }).first else { return }
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask))
        scene.keyWindow?.rootViewController?
            .setNeedsUpdateOfSupportedInterfaceOrientations()
        #endif
    }
}

/// 控制按钮胶囊：等宽网格排布，文字不挤压、不乱排，热区 ≥44pt
struct ControlChip: View {
    var title: String
    var icon: String? = nil
    var isOn: Bool = false
    var action: () -> Void
    var body: some View {
        Button {
            withAnimation(.spring(response: 0.38, dampingFraction: 0.7)) { action() }
        } label: {
            HStack(spacing: 6) {
                if let icon { Image(systemName: icon) }
                Text(title).lineLimit(1).minimumScaleFactor(0.85)
            }
            .font(.subheadline.weight(.bold))
            .foregroundStyle(isOn ? Color.white : Color.primary)
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, 8)
            .background(isOn ? AnyShapeStyle(Theme.heroGradient) : AnyShapeStyle(Theme.card),
                        in: Capsule())
            .overlay(Capsule().stroke(isOn ? Color.clear : Theme.cardStroke, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle(scale: 0.94))
        .accessibilityLabel(title)
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }
}

/// 控制按钮网格：每行两列（窄屏/大字体自动换行），杜绝横向挤压
struct ControlChipGrid<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                            GridItem(.flexible(), spacing: 10)], spacing: 10) {
            content()
        }
    }
}

/// 参数滑杆行：标题与数值在上一行、滑杆整行在下，标签永不重复挤压
struct ParamSliderRow: View {
    var title: String
    @Binding var value: Double
    var range: ClosedRange<Double>
    var valueText: String
    /// 可选步进（如浓度 0.1 mol/L 一档）；nil 为连续滑杆
    var step: Double? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Text(valueText)
                    .font(.subheadline.monospacedDigit().weight(.bold))
                    .foregroundStyle(Theme.teal)
                    .lineLimit(1)
            }
            Group {
                if let step, step > 0 {
                    Slider(value: $value, in: range, step: step)
                } else {
                    Slider(value: $value, in: range)
                }
            }
                .tint(Theme.teal)
                .frame(minHeight: 36)
                .accessibilityLabel(title)
                .accessibilityValue(valueText)
        }
    }
}

/// 实时读数网格：同名读数自动去重（只保留第一张），自适应列宽
struct ReadoutGrid: View {
    var items: [(String, String)]
    private var deduped: [(String, String)] {
        var seen = Set<String>(); var out: [(String, String)] = []
        for item in items where !seen.contains(item.0) {
            seen.insert(item.0); out.append(item)
        }
        return out
    }
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 10)], spacing: 10) {
            ForEach(Array(deduped.enumerated()), id: \.offset) { _, item in
                VStack(spacing: 3) {
                    Text(item.1)
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(Theme.teal)
                        .lineLimit(1).minimumScaleFactor(0.7)
                    Text(item.0)
                        .font(.caption).foregroundStyle(.secondary)
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, minHeight: 58)
                .padding(.horizontal, 6)
                .background(Theme.teal.opacity(0.10),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(item.0) \(item.1)")
            }
        }
    }
}

/// 键值信息行（详情页速览）
struct InfoRow: View {
    var label: String
    var value: String
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(label).font(.subheadline).foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Text(value).font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.trailing)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(minHeight: 36)
    }
}
