import SwiftUI
import UIKit

/// iOS 16 兼容（2026-12-19，iPad 第 9 代 iPadOS 16.6.1）：
/// 新系统保留原效果，旧系统功能等价回落，不删功能。
/// SF Symbol 名在旧系统不存在时只会空白不崩；关键图标运行时
/// 探测，缺失时换 iOS 16 可用名（新系统仍用原名）。
func safeSymbolName(_ name: String, fallback: String) -> String {
    UIImage(systemName: name) != nil ? name : fallback
}

extension View {
    /// scrollClipDisabled 为 iOS 17+；iOS 16 回落为默认裁切
    /// （横向 chip 行已有 padding，功能等价，仅边缘阴影/缩放
    /// 可能被裁切，不影响点击与滚动）。
    @ViewBuilder
    func scrollClipDisabledCompat() -> some View {
        if #available(iOS 17, *) {
            self.scrollClipDisabled()
        } else {
            self
        }
    }

    /// symbolEffect(.bounce) 为 iOS 17+；iOS 16 靠调用方已有
    /// scaleEffect + spring 动画等价弹跳。
    @ViewBuilder
    func bounceSymbolEffectCompat(value: Bool) -> some View {
        if #available(iOS 17, *) {
            self.symbolEffect(.bounce, value: value)
        } else {
            self
        }
    }

    /// tabViewStyle(.sidebarAdaptable) 为 iOS 18+（iPad regular
    /// 侧边栏）；iOS 16/17 回落普通 TabView 底部 Tab，五 Tab
    /// 全部可见可达，功能等价。
    @ViewBuilder
    func adaptiveTabStyleCompat() -> some View {
        if #available(iOS 18, *) {
            self.tabViewStyle(.sidebarAdaptable)
        } else {
            self
        }
    }

    /// presentationSizing(.page) 为 iOS 18+；iOS 16/17 回落
    /// presentationDetents([.large]) 大页 sheet，内容一致。
    @ViewBuilder
    func pagePresentationCompat() -> some View {
        if #available(iOS 18, *) {
            self.presentationSizing(.page)
        } else {
            self.presentationDetents([.large])
        }
    }
}

/// 数境MathX 视觉语言：与化境ChemX 同系——深色底 + 渐变大卡片 +
/// 胶囊搜索/筛选 + spring 弹性动画；品牌色换为靛蓝→紫→青（数学感）。
/// 毛玻璃材质只用于导航栏 / Tab 栏 / 重点控件，内容区标准材质卡片。
enum Theme {
    static let indigo = Color(red: 0.30, green: 0.35, blue: 0.98)
    static let violet = Color(red: 0.58, green: 0.32, blue: 0.96)
    static let cyan = Color(red: 0.10, green: 0.78, blue: 0.95)
    static let amber = Color(red: 1.00, green: 0.72, blue: 0.25)
    static let mint = Color(red: 0.30, green: 0.90, blue: 0.65)

    static var heroGradient: LinearGradient {
        LinearGradient(colors: [indigo, violet, cyan],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var background: Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(red: 0.03, green: 0.04, blue: 0.11, alpha: 1)
                : UIColor(red: 0.95, green: 0.96, blue: 1.00, alpha: 1)
        })
    }

    static var card: Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(red: 0.08, green: 0.09, blue: 0.20, alpha: 1)
                : UIColor.white
        })
    }

    static var cardStroke: Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.10)
                : UIColor.black.withAlphaComponent(0.06)
        })
    }

    static let corner: CGFloat = 20

    static func tileGradient(_ index: Int) -> LinearGradient {
        let palettes: [[Color]] = [
            [Color(red: 0.25, green: 0.32, blue: 0.98), Color(red: 0.45, green: 0.65, blue: 1.00)],
            [Color(red: 0.55, green: 0.30, blue: 0.95), Color(red: 0.85, green: 0.45, blue: 0.95)],
            [Color(red: 0.05, green: 0.65, blue: 0.85), Color(red: 0.25, green: 0.90, blue: 0.80)],
            [Color(red: 0.98, green: 0.55, blue: 0.15), Color(red: 1.00, green: 0.78, blue: 0.30)],
            [Color(red: 0.95, green: 0.30, blue: 0.45), Color(red: 1.00, green: 0.55, blue: 0.45)],
            [Color(red: 0.15, green: 0.70, blue: 0.35), Color(red: 0.45, green: 0.90, blue: 0.45)],
        ]
        let colors = palettes[abs(index) % palettes.count]
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

extension View {
    func mathCard(padding: CGFloat = 16) -> some View {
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
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
    }

    /// 底部 Tab 避让（线A整改 2026-12-18）：iOS 26+ 悬浮液态玻璃
    /// Tab 胶囊高约 56–64pt 且浮在内容之上，系统 safe area 不保证
    /// 给足内边距，旧值 30pt 时末卡/详情核心结论会被 Tab 盖住且
    /// 滚不到完全露出。92pt = 胶囊高 + 底部悬浮边距 + 16pt 呼吸，
    /// 作为 ScrollView 底部 content inset 后，任何页面最后一张卡
    /// 都能完整滚到 Tab 上方。全 App 21 处调用共用此默认值。
    /// iPad 适配（2026-12-18）：regular 宽度下 Tab 变侧边栏/顶栏，
    /// 底部不再有悬浮胶囊，避让收为 24pt 呼吸；compact（手机与
    /// iPad 分屏窄窗）保持 92pt 原样。
    func bottomTabClearance(_ height: CGFloat = 92) -> some View {
        modifier(BottomTabClearance(height: height))
    }

    /// iPad 适配：regular 宽度下正文限可读最大宽度并居中，左右
    /// 留白，不让卡片拉成整屏单列；compact 原样透传，手机布局
    /// 与动画不变。分屏/台前调度窄窗自动回落 compact。
    func readableWidth(_ maxWidth: CGFloat = 1100) -> some View {
        modifier(ReadableWidth(maxWidth: maxWidth))
    }
}

/// 底部避让（按 horizontalSizeClass 分流，见 bottomTabClearance）
struct BottomTabClearance: ViewModifier {
    var height: CGFloat = 92
    @Environment(\.horizontalSizeClass) private var hSizeClass

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: hSizeClass == .regular ? 24 : height)
        }
    }
}

/// 正文可读宽度（regular 限宽居中，compact 不动）
struct ReadableWidth: ViewModifier {
    var maxWidth: CGFloat = 1100
    @Environment(\.horizontalSizeClass) private var hSizeClass

    func body(content: Content) -> some View {
        if hSizeClass == .regular {
            content
                .frame(maxWidth: maxWidth)
                .frame(maxWidth: .infinity)
        } else {
            content
        }
    }
}

/// iPad 适配网格列：regular 用 adaptive 按可用宽度增列（分屏/
/// 台前调度 resize 自动重排），compact 保持调用方原列数。
func adaptiveColumns(regular: Bool, minimum: CGFloat,
                     compact: [GridItem] = [GridItem(.flexible())],
                     spacing: CGFloat = 12) -> [GridItem] {
    regular
        ? [GridItem(.adaptive(minimum: minimum), spacing: spacing,
                    alignment: .top)]
        : compact
}

/// 模型详情舞台尺寸（iPad 适配）：compact 与旧版逐值一致
/// （矮屏 220 / 常规 300）；regular 舞台随宽度显著放大，
/// 横屏宽窗参数 Dock 右侧并排（sideDock），竖屏 Dock 贴舞台下。
enum AdaptiveStage {
    static func sideDock(container: CGSize, regular: Bool) -> Bool {
        regular && container.width >= 920
    }

    static func height(container: CGSize, regular: Bool) -> CGFloat {
        guard regular else {
            return container.height < 720 ? 220 : 300
        }
        if sideDock(container: container, regular: regular) {
            return min(max(container.height * 0.58, 420), 620)
        }
        return min(min(max(container.width * 0.52, 380), 560),
                   container.height * 0.52)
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
    @Environment(\.horizontalSizeClass) private var hSizeClass

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.violet)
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
        .overlay(Capsule().stroke(Theme.violet.opacity(0.35), lineWidth: 1))
        .shadow(color: Theme.violet.opacity(0.15), radius: 12, x: 0, y: 4)
        // iPad 大屏搜索框限宽左对齐，不拉成整行长条；compact 不变
        .frame(maxWidth: hSizeClass == .regular ? 720 : .infinity,
               alignment: .leading)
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
        .scrollClipDisabledCompat()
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
                .bounceSymbolEffectCompat(value: isFavorite)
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
                .foregroundStyle(Theme.violet)
                .padding(22)
                .background(Theme.violet.opacity(0.12), in: Circle())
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

/// 小标签胶囊
struct TagChip: View {
    var text: String
    var tint: Color = Theme.violet
    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(tint.opacity(0.14), in: Capsule())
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
                    .foregroundStyle(Theme.violet)
                MathText(text: text, size: 17)
            }
            .mathCard()
        }
    }
}

/// 详情页要点列表
struct BulletSection: View {
    var title: String
    var icon: String
    var items: [String]

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label(title, systemImage: icon)
                    .font(.headline)
                    .foregroundStyle(Theme.violet)
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(Theme.heroGradient)
                            .frame(width: 7, height: 7)
                            .padding(.top, 7)
                        MathText(text: item, size: 17)
                    }
                }
            }
            .mathCard()
        }
    }
}

/// 数值格式化：整数去尾零，其余两位小数
func fmt(_ value: Double) -> String {
    if !value.isFinite { return "—" }
    if abs(value - value.rounded()) < 0.005 { return String(format: "%.0f", value) }
    return String(format: "%.2f", value)
}

/// 弧度读数（教材规范）：用 π 的倍数表示，特殊角写横杠分数
/// （\frac{π}{6}、\frac{π}{4}、\frac{π}{3}、\frac{π}{2}、
/// \frac{3π}{4}…），并附角度；绝不写 44.98 rad 这类无意义小数弧度。
/// 返回 MathText 可排版的记号串。
func fmtAngleRad(_ radians: Double) -> String {
    if !radians.isFinite { return "—" }
    let (piPart, exactDegrees) = piMultiple(radians)
    let degrees = exactDegrees ?? radians * 180 / Double.pi
    return "\(piPart)（\(fmt(degrees))°）"
}

/// 角度读数（滑杆以度计）：度数 + π 横杠分数对照
func fmtAngleDeg(_ degrees: Double) -> String {
    if !degrees.isFinite { return "—" }
    let (piPart, _) = piMultiple(degrees * Double.pi / 180)
    return "\(fmt(degrees))°（\(piPart)）"
}

/// π 倍数部分：特殊角给最简横杠分数与精确度数，
/// 非特殊角给 π 的小数倍数（仍不用 rad 小数）
private func piMultiple(_ radians: Double) -> (String, Double?) {
    if abs(radians) < 0.005 { return ("0", 0) }
    let ratio = radians / Double.pi
    // 找分母 ≤ 12 的最简 π 分数（滑杆步长 0.01，容差取半步）
    for den in 1...12 {
        let num = (ratio * Double(den)).rounded()
        if num == 0 { continue }
        if abs(ratio - num / Double(den)) * Double.pi < 0.006 {
            let g = gcd(abs(Int(num)), den)
            let n = Int(num) / g
            let d = den / g
            let sign = n < 0 ? "-" : ""
            let mag = abs(n)
            let exact = Double(n) / Double(d) * 180
            if d == 1 {
                return (sign + (mag == 1 ? "π" : "\(mag)π"), exact)
            }
            if mag == 1 { return ("\(sign)\\frac{π}{\(d)}", exact) }
            return ("\(sign)\\frac{\(mag)π}{\(d)}", exact)
        }
    }
    return ("≈\(fmt(ratio))π", nil)
}

private func gcd(_ a: Int, _ b: Int) -> Int {
    b == 0 ? a : gcd(b, a % b)
}
