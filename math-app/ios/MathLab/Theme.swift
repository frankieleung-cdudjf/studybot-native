import SwiftUI
import UIKit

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
    func bottomTabClearance(_ height: CGFloat = 92) -> some View {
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
