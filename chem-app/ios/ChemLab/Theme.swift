import SwiftUI
import UIKit

/// 原创视觉语言：深色底 + 青绿渐变大卡片 + 彩色圆角宫格 + 胶囊搜索/筛选。
/// 液态玻璃（毛玻璃材质）只用于导航栏 / Tab 栏 / 重点控件，内容区用标准材质卡片。
/// 部署目标 iOS 18，无 iOS 26 的 glassEffect API，故以 ultraThinMaterial 实现同等层次。
enum Theme {
    static let teal = Color(red: 0.05, green: 0.78, blue: 0.66)
    static let mint = Color(red: 0.35, green: 0.92, blue: 0.72)
    static let deepTeal = Color(red: 0.02, green: 0.45, blue: 0.50)
    static let amber = Color(red: 1.00, green: 0.72, blue: 0.25)

    static var heroGradient: LinearGradient {
        LinearGradient(colors: [deepTeal, teal, mint],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// 深色为深海墨绿底，浅色为薄荷白底（深色模式适配）
    static var background: Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(red: 0.02, green: 0.07, blue: 0.09, alpha: 1)
                : UIColor(red: 0.94, green: 0.98, blue: 0.97, alpha: 1)
        })
    }

    static var card: Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(red: 0.06, green: 0.13, blue: 0.15, alpha: 1)
                : UIColor.white
        })
    }

    static var cardStroke: Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.09)
                : UIColor.black.withAlphaComponent(0.06)
        })
    }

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

// MARK: - 通用修饰

extension View {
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
        self.background(Theme.background.ignoresSafeArea())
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
            .offset(y: shown ? 0 : 18)
            .onAppear {
                withAnimation(.spring(response: 0.55, dampingFraction: 0.82)
                    .delay(Double(min(index, 14)) * 0.045)) {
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
        .scrollClipDisabled()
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
                .symbolEffect(.bounce, value: isFavorite)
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
                Text(text)
                    .font(.body)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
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
                        Text(subscriptFormulas ? subscriptedFormula(item) : item)
                            .font(.body)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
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
