import SwiftUI
import UIKit

/// 外观三档：跟随系统（默认）/ 浅色 / 深色。设置页选择、@AppStorage 持久化，
/// PhysLabApp 以 preferredColorScheme 应用（跟随系统 = nil）。
/// 与化境 ChemX 同规范：绝不全局锁暗色。
enum AppearanceMode: String, CaseIterable {
    case system, light, dark

    static let storageKey = "phys.appearance.mode"

    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }
    var note: String {
        switch self {
        case .system: return "随系统外观自动切换"
        case .light: return "清爽浅底 · 深字 · 电光蓝强调"
        case .dark: return "深空蓝 · 护眼沉浸"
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

/// 物境 PhysX 视觉语言（与化境同水准、蓝底调区分）：
/// 电光蓝渐变大卡片 + 彩色圆角宫格 + 胶囊搜索/筛选。
/// 页面 chrome（背景/卡片/描边/强调色）随外观自适应：浅色清爽浅蓝底+白卡+深字，
/// 深色深空蓝；3D 舞台本身恒为深色 CG 舞台（像游戏场景），不随外观洗白。
/// 液态玻璃（毛玻璃材质）只用于导航栏 / Tab 栏 / 重点控件，内容区用标准材质卡片。
/// 部署目标 iOS 18，无 iOS 26 的 glassEffect API，故以 ultraThinMaterial 实现同等层次。
enum Theme {
    /// 随 colorScheme 自适应的动态色（UIColor trait 解析，浅/深各一套）
    private static func adaptive(light: (CGFloat, CGFloat, CGFloat, CGFloat),
                                 dark: (CGFloat, CGFloat, CGFloat, CGFloat)) -> Color {
        Color(uiColor: UIColor { trait in
            let c = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: c.3)
        })
    }

    /// 主强调电光蓝：浅色下压深保证白底可读，深色下保持明亮
    static let accent = adaptive(light: (0.02, 0.36, 0.88, 1),
                                 dark: (0.25, 0.62, 1.00, 1))
    /// 天青亮色：主要用于深色 3D 舞台叠层与渐变，恒定明亮
    static let sky = Color(red: 0.30, green: 0.78, blue: 1.00)
    static let deepBlue = Color(red: 0.02, green: 0.20, blue: 0.62)
    /// 琥珀：摆球/能量等点缀；浅色下压深保证可读
    static let amber = adaptive(light: (0.82, 0.50, 0.04, 1),
                                dark: (1.00, 0.72, 0.25, 1))

    static var heroGradient: LinearGradient {
        LinearGradient(colors: [deepBlue,
                                Color(red: 0.05, green: 0.42, blue: 0.95), sky],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// 页面底：浅色清爽浅蓝灰，深色深空蓝
    static let background = adaptive(light: (0.93, 0.96, 1.00, 1),
                                     dark: (0.02, 0.05, 0.11, 1))
    /// 卡片：浅色纯白（与浅底拉开层次），深色深蓝卡
    static let card = adaptive(light: (1.00, 1.00, 1.00, 1),
                               dark: (0.05, 0.10, 0.19, 1))
    /// 次级填充（胶囊未选态等）
    static let cardMuted = adaptive(light: (0.89, 0.93, 0.99, 1),
                                    dark: (0.09, 0.16, 0.27, 1))
    /// 卡片描边
    static let cardStroke = adaptive(light: (0.04, 0.22, 0.55, 0.16),
                                     dark: (1.00, 1.00, 1.00, 0.10))

    static let corner: CGFloat = 20

    static func tileGradient(_ index: Int) -> LinearGradient {
        let palettes: [[Color]] = [
            [Color(red: 0.02, green: 0.38, blue: 0.95), Color(red: 0.30, green: 0.78, blue: 1.00)],
            [Color(red: 0.05, green: 0.62, blue: 0.75), Color(red: 0.25, green: 0.90, blue: 0.85)],
            [Color(red: 0.45, green: 0.28, blue: 0.95), Color(red: 0.75, green: 0.45, blue: 1.00)],
            [Color(red: 0.95, green: 0.52, blue: 0.12), Color(red: 1.00, green: 0.78, blue: 0.30)],
            [Color(red: 0.92, green: 0.28, blue: 0.45), Color(red: 1.00, green: 0.52, blue: 0.50)],
            [Color(red: 0.10, green: 0.68, blue: 0.35), Color(red: 0.40, green: 0.90, blue: 0.50)],
            [Color(red: 0.10, green: 0.30, blue: 0.80), Color(red: 0.35, green: 0.60, blue: 1.00)],
            [Color(red: 0.80, green: 0.35, blue: 0.85), Color(red: 1.00, green: 0.60, blue: 0.85)],
        ]
        let colors = palettes[abs(index) % palettes.count]
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// 物理大类配色（分类名含关键词即命中，未知分类回退灰蓝）
    static func categoryColor(_ category: String) -> Color {
        if category.contains("力学") || category.contains("运动") { return Color(red: 0.10, green: 0.45, blue: 0.98) }
        if category.contains("电磁") || category.contains("电路") { return Color(red: 0.95, green: 0.62, blue: 0.10) }
        if category.contains("光") { return Color(red: 0.85, green: 0.35, blue: 0.90) }
        if category.contains("热") { return Color(red: 0.95, green: 0.35, blue: 0.30) }
        if category.contains("振动") || category.contains("波") { return Color(red: 0.05, green: 0.70, blue: 0.70) }
        if category.contains("近代") || category.contains("原子") || category.contains("量子") { return Color(red: 0.50, green: 0.35, blue: 0.95) }
        if category.contains("天体") || category.contains("万有引力") { return Color(red: 0.15, green: 0.30, blue: 0.85) }
        if category.contains("能量") || category.contains("动量") { return Color(red: 0.15, green: 0.72, blue: 0.40) }
        return Color(red: 0.35, green: 0.50, blue: 0.75)
    }

    static func categoryIcon(_ category: String) -> String {
        if category.contains("力学") || category.contains("运动") { return "arrow.up.right.circle.fill" }
        if category.contains("电磁") || category.contains("电路") { return "bolt.fill" }
        if category.contains("光") { return "sun.max.fill" }
        if category.contains("热") { return "thermometer.medium" }
        if category.contains("振动") || category.contains("波") { return "waveform.path.ecg" }
        if category.contains("近代") || category.contains("原子") || category.contains("量子") { return "atom" }
        if category.contains("天体") || category.contains("万有引力") { return "globe.asia.australia.fill" }
        if category.contains("能量") || category.contains("动量") { return "gauge.with.dots.needle.67percent" }
        return "function"
    }
}

// MARK: - iPadOS 自适应布局（1.3.0）
//
// 以 horizontalSizeClass 为准（不用 idiom 判断）：
// iPad 全屏/大分屏为 regular 走大屏布局；分屏窄窗/台前调度小窗
// 自动回落 compact，与 iPhone 布局一致，不裁切不拉伸。
enum PhysLayout {
    /// regular 时按最小卡宽自适应列数；compact 单列（保持手机原样）
    static func columns(regular: Bool, minimum: CGFloat,
                        spacing: CGFloat = 12,
                        maximum: CGFloat? = nil) -> [GridItem] {
        if regular {
            return [GridItem(.adaptive(minimum: minimum,
                                       maximum: maximum ?? minimum * 1.7),
                             spacing: spacing)]
        }
        return [GridItem(.flexible(), spacing: spacing)]
    }
}

/// 页面容器：regular 限可读最大宽度居中 + 更大边距；compact 原边距全宽
struct AdaptivePageModifier: ViewModifier {
    @Environment(\.horizontalSizeClass) private var hSize
    var regularMax: CGFloat
    var compactHorizontal: CGFloat
    var regularHorizontal: CGFloat
    func body(content: Content) -> some View {
        let regular = hSize == .regular
        return content
            .padding(.horizontal, regular ? regularHorizontal
                                          : compactHorizontal)
            .frame(maxWidth: regular ? regularMax : .infinity,
                   alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
    }
}

extension View {
    func adaptivePage(regularMax: CGFloat = 1100,
                      compactHorizontal: CGFloat = 16,
                      regularHorizontal: CGFloat = 24) -> some View {
        modifier(AdaptivePageModifier(regularMax: regularMax,
                                      compactHorizontal: compactHorizontal,
                                      regularHorizontal: regularHorizontal))
    }
}

// MARK: - 通用修饰

extension View {
    func physCard(padding: CGFloat = 16) -> some View {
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
            .offset(y: shown ? 0 : 14)
            .onAppear {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)
                    .delay(min(Double(index) * 0.04, 0.4))) { shown = true }
            }
    }
}

extension View {
    func staggered(_ index: Int) -> some View { modifier(StaggeredAppear(index: index)) }
}

// MARK: - 通用小组件

/// 分区标题：左侧彩条 + 标题 + 可选副标题/右侧动作
struct SectionHeader: View {
    var title: String
    var subtitle: String? = nil
    var color: Color = Theme.accent

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(color)
                .frame(width: 5, height: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.headline)
                if let subtitle {
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
    }
}

/// 分类筛选胶囊（横向滚动，选中态电光蓝填充）
struct CategoryChips: View {
    var categories: [String]
    @Binding var selection: String   // "全部" 或具体分类

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("全部")
                ForEach(categories, id: \.self) { chip($0) }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 2)
        }
    }

    private func chip(_ name: String) -> some View {
        let selected = selection == name
        return Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { selection = name }
        } label: {
            Text(name)
                .font(.subheadline.weight(selected ? .semibold : .regular))
                .foregroundStyle(selected ? Color.white : Color.primary)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(selected ? Theme.accent : Theme.cardMuted,
                            in: Capsule())
                .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: selected ? 0 : 1))
        }
        .buttonStyle(.plain)
    }
}

/// 小标签胶囊（分类/难度/标签）
struct TagPill: View {
    var text: String
    var color: Color = Theme.accent
    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.13), in: Capsule())
    }
}

/// 空状态（搜索无结果/收藏为空等）：图标 + 说明，不出现内部话术
struct EmptyStateView: View {
    var icon: String
    var title: String
    var message: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundStyle(Theme.accent.opacity(0.6))
            Text(title).font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .padding(.horizontal, 24)
    }
}

/// 收藏星标按钮（详情页工具栏/卡片共用）
struct FavoriteButton: View {
    var isFavorite: Bool
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: isFavorite ? "star.fill" : "star")
                .foregroundStyle(isFavorite ? Theme.amber : Color.secondary)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(isFavorite ? "取消收藏" : "收藏")
    }
}
