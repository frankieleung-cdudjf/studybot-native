// StudyBot — 苹果风 UI 设计系统（线 A 重做）
// 设计令牌 SBColor / SBAnim / SBLayout + MeshGradient 渐变网格背景 +
// 白半透玻璃卡片（折射亮边 + 双层阴影）+ 悬浮玻璃胶囊 Tab + 通用组件库
// （堆叠卡轮播、分组列表、Sheet 头图、统计小卡、迷你柱状图、占比条等）。
// 部署目标 iOS 16：MeshGradient 仅 iOS 18+，旧系统线性渐变回落；.glassEffect（iOS 26）不可用，
// 玻璃全部用 Material + 白半透 + 描边高光 + 阴影实现。
// 无障碍：降低透明度时玻璃/背景退化为不透明标准材质；减弱动效时去掉弹簧缩放；
// 增强对比度时加深描边。原公开 API 签名全部保留兼容。

import SwiftUI
import UIKit

// MARK: - 设计令牌

/// 颜色令牌：品牌色 + 五科色（每科一对渐变色）+ 背景网格色。
enum SBColor {
    /// 品牌蓝
    static let brand = Color(red: 0.16, green: 0.47, blue: 0.96)
    /// 品牌深蓝紫（渐变尾端）
    static let brandDeep = Color(red: 0.35, green: 0.30, blue: 0.92)
    /// 品牌渐变（主按钮 / 头像 / 强调元素）
    static var brandGradient: LinearGradient {
        LinearGradient(colors: [brand, brandDeep],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    // 背景网格四色（浅色）：薄荷绿 → 天蓝 → 奶黄 → 粉，中央近白
    static let mint = Color(red: 0.62, green: 0.93, blue: 0.78)
    static let sky = Color(red: 0.55, green: 0.80, blue: 0.99)
    static let cream = Color(red: 0.99, green: 0.91, blue: 0.68)
    static let pink = Color(red: 0.99, green: 0.76, blue: 0.84)
    static let nearWhite = Color(red: 0.985, green: 0.99, blue: 0.995)

    /// 学科渐变色对（图标方块 / 柱状图 / 进度条共用，保证全 App 同科同色）
    static func subjectGradient(_ key: String) -> [Color] {
        switch key {
        case "physics": return [Color(red: 0.55, green: 0.36, blue: 0.96),
                                Color(red: 0.30, green: 0.45, blue: 0.98)]   // 紫 → 蓝
        case "math":    return [Color(red: 0.16, green: 0.47, blue: 0.96),
                                Color(red: 0.20, green: 0.72, blue: 0.98)]   // 蓝 → 青
        case "chem":    return [Color(red: 0.10, green: 0.72, blue: 0.70),
                                Color(red: 0.25, green: 0.85, blue: 0.55)]   // 青绿
        case "bio":     return [Color(red: 0.30, green: 0.78, blue: 0.38),
                                Color(red: 0.62, green: 0.88, blue: 0.35)]   // 绿 → 黄绿
        case "geo":     return [Color(red: 0.98, green: 0.62, blue: 0.25),
                                Color(red: 0.99, green: 0.80, blue: 0.35)]   // 橙 → 金
        case "english": return [Color(red: 0.96, green: 0.40, blue: 0.55),
                                Color(red: 0.98, green: 0.62, blue: 0.45)]   // 粉 → 橙粉
        default:        return [brand, brandDeep]
        }
    }

    /// 学科主色（渐变首色）
    static func subjectTint(_ key: String) -> Color { subjectGradient(key)[0] }

    /// 学科 SF Symbol
    static func subjectIcon(_ key: String) -> String {
        ["physics": "bolt.fill", "math": "function", "chem": "flask.fill",
         "bio": "leaf.fill", "geo": "globe.asia.australia.fill",
         "english": "text.book.closed.fill"][key] ?? "book.fill"
    }
}

/// 动效令牌：全 App 统一弹簧参数，禁止各页面自创动画曲线。
enum SBAnim {
    /// 通用弹簧（卡片吸附、Tab pill、展开收起）
    static let spring = Animation.spring(response: 0.45, dampingFraction: 0.82)
    /// 页面级过渡（稍慢、更稳）
    static let page = Animation.spring(response: 0.55, dampingFraction: 0.88)
    /// 按压回弹（快、带一点过冲）
    static let press = Animation.spring(response: 0.28, dampingFraction: 0.68)
    /// 数字滚动（大数字计数）
    static let count = Animation.spring(response: 0.9, dampingFraction: 0.92)
    /// 入场上浮（配合 .fadeUp(delay:) 错峰）
    static func fadeUp(delay: Double = 0) -> Animation {
        Animation.spring(response: 0.55, dampingFraction: 0.86).delay(delay)
    }
}

/// 布局令牌：圆角 24 / 页面边距 20 / 图标方块 40，全 App 统一。
enum SBLayout {
    static let cardRadius: CGFloat = 24
    static let smallRadius: CGFloat = 16
    static let pageMargin: CGFloat = 20
    static let iconSize: CGFloat = 40
    static let iconRadius: CGFloat = 12
    static let sectionSpacing: CGFloat = 28
    static let cardPadding: CGFloat = 20
}

// MARK: - 滚动感知：Tab 栏收起 / 展开

/// 各 Tab 的滚动容器共用：向下滚动超过阈值收起胶囊 Tab，向上滚动或回到顶部展开。
/// v9.2：再管“二级详情页隐藏”——本 App 没有原生 TabView，详情页挂
/// .hideFloatingTabBarOnDetail() 登记/注销，任一详情页在栈上胶囊即隐藏。
/// 用 Set<UUID> 去重，重复 onAppear/onDisappear 不会把显隐顶偏。
final class TabBarVisibility: ObservableObject {
    @Published var isHidden = false
    @Published private(set) var detailPresenters: Set<UUID> = []
    private var lastOffset: CGFloat = 0

    var isDetailPresented: Bool { !detailPresenters.isEmpty }
    var isTabBarHidden: Bool { isHidden || isDetailPresented }

    /// v10：切 Tab 时重置滚动隐藏态，避免上一 Tab 的收起残留到新 Tab。
    func resetForTabChange() { isHidden = false; lastOffset = 0 }

    func presentDetail(_ id: UUID) { detailPresenters.insert(id) }
    func dismissDetail(_ id: UUID) { detailPresenters.remove(id) }

    func update(offsetY: CGFloat) {
        if offsetY <= 8 {
            if isHidden { isHidden = false }
        } else if offsetY > lastOffset + 12 {
            if !isHidden { isHidden = true }
        } else if offsetY < lastOffset - 12 {
            if isHidden { isHidden = false }
        }
        lastOffset = offsetY
    }
}

struct TabBarAutoHideModifier: ViewModifier {
    @EnvironmentObject private var visibility: TabBarVisibility

    @ViewBuilder
    func body(content: Content) -> some View {
        // onScrollGeometryChange 为 iOS 18 API；iOS 16/17 回落不随滚动收起
        // （详情页隐藏 Tab 仍生效，功能等价，仅少滚动收起动效）。
        if #available(iOS 18.0, macOS 15.0, *) {
            content.onScrollGeometryChange(for: CGFloat.self, of: { $0.contentOffset.y }) { _, newValue in
                visibility.update(offsetY: newValue)
            }
        } else {
            content
        }
    }
}

struct HideFloatingTabBarOnDetailModifier: ViewModifier {
    @EnvironmentObject private var visibility: TabBarVisibility
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear { visibility.presentDetail(id) }
            .onDisappear { visibility.dismissDetail(id) }
    }
}

// MARK: - 背景：MeshGradient 渐变网格 + 光晕

/// 全 App 背景：3×3 MeshGradient（薄荷绿 → 天蓝 → 奶黄 → 粉，中央近白）
/// 叠两团模糊光晕，铺满安全区。玻璃卡片的半透明只有在有层次的背景上才
/// 看得出是玻璃。深色为深邃版同色相；降低透明度时退化为不透明柔和渐变。
struct GlassBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var meshColors: [Color] {
        if colorScheme == .dark {
            // 深邃版：深青绿 / 深蓝 / 深琥珀 / 深玫红，中央深灰蓝
            return [
                Color(red: 0.03, green: 0.16, blue: 0.14),
                Color(red: 0.04, green: 0.13, blue: 0.24),
                Color(red: 0.05, green: 0.10, blue: 0.30),
                Color(red: 0.10, green: 0.14, blue: 0.10),
                Color(red: 0.07, green: 0.08, blue: 0.13),
                Color(red: 0.16, green: 0.07, blue: 0.16),
                Color(red: 0.14, green: 0.11, blue: 0.04),
                Color(red: 0.10, green: 0.06, blue: 0.10),
                Color(red: 0.18, green: 0.05, blue: 0.12),
            ]
        }
        // 浅色：左上薄荷、右上天蓝、左下奶黄、右下粉，中央近白
        return [
            SBColor.mint, Color(red: 0.72, green: 0.90, blue: 0.94), SBColor.sky,
            Color(red: 0.84, green: 0.95, blue: 0.80), SBColor.nearWhite,
            Color(red: 0.93, green: 0.86, blue: 0.96),
            SBColor.cream, Color(red: 0.99, green: 0.86, blue: 0.76), SBColor.pink,
        ]
    }

    var body: some View {
        ZStack {
            if reduceTransparency {
                LinearGradient(
                    colors: colorScheme == .dark
                        ? [Color(red: 0.05, green: 0.06, blue: 0.09),
                           Color(red: 0.09, green: 0.09, blue: 0.12)]
                        : [Color(red: 0.93, green: 0.96, blue: 0.97),
                           Color(red: 0.97, green: 0.95, blue: 0.94)],
                    startPoint: .topLeading, endPoint: .bottomTrailing)
            } else {
                // MeshGradient 为 iOS 18 API；iOS 16/17 回落同色系多段线性渐变，
                // 光晕层不变，玻璃层次保留（降档明说：网格融合改为斜向过渡）。
                if #available(iOS 18.0, macOS 15.0, *) {
                    MeshGradient(
                        width: 3, height: 3,
                        points: [
                            SIMD2<Float>(0, 0), SIMD2<Float>(0.5, 0), SIMD2<Float>(1, 0),
                            SIMD2<Float>(0, 0.5), SIMD2<Float>(0.5, 0.42), SIMD2<Float>(1, 0.5),
                            SIMD2<Float>(0, 1), SIMD2<Float>(0.5, 1), SIMD2<Float>(1, 1),
                        ],
                        colors: meshColors)
                } else {
                    LinearGradient(colors: meshColors,
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                }
                // 光晕：两团大模糊色斑，给玻璃提供可折射的明暗层次
                Circle()
                    .fill((colorScheme == .dark ? SBColor.sky : Color.white)
                        .opacity(colorScheme == .dark ? 0.16 : 0.55))
                    .frame(width: 340, height: 340)
                    .blur(radius: 70)
                    .offset(x: -120, y: -260)
                Circle()
                    .fill(SBColor.pink.opacity(colorScheme == .dark ? 0.14 : 0.40))
                    .frame(width: 300, height: 300)
                    .blur(radius: 80)
                    .offset(x: 140, y: 300)
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - 玻璃卡片 / 输入框 / 主按钮

/// 内容区卡片：白半透玻璃（Material + 白色罩）+ 顶部折射亮边 + 双层阴影
/// （近距锐影定形、远距柔影造浮起感）。降低透明度退化为不透明次级背景。
struct GlassCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    var cornerRadius: CGFloat = SBLayout.cardRadius

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return content
            .background {
                if reduceTransparency {
                    shape.fill(Color(.secondarySystemGroupedBackground))
                } else {
                    ZStack {
                        shape.fill(Material.regularMaterial)
                        shape.fill(Color.white.opacity(colorScheme == .dark ? 0.06 : 0.42))
                        // 顶部高光带：模拟玻璃上缘折射
                        shape.fill(LinearGradient(
                            colors: [Color.white.opacity(colorScheme == .dark ? 0.10 : 0.35),
                                     Color.white.opacity(0)],
                            startPoint: .top, endPoint: .center))
                    }
                }
            }
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(colorScheme == .dark ? 0.28 : 0.75),
                                 Color.white.opacity(0.08)],
                        startPoint: .top, endPoint: .bottom),
                    lineWidth: contrast == .increased ? 1.5 : 1)
            )
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.30 : 0.05),
                    radius: 4, x: 0, y: 2)
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.38 : 0.10),
                    radius: 20, x: 0, y: 10)
    }
}

/// 输入框：白玻璃圆角 16 + 亮边 + 内侧柔影。
struct GlassFieldModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: SBLayout.smallRadius, style: .continuous)
        return content
            .textFieldStyle(.plain)
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .background {
                if reduceTransparency {
                    shape.fill(Color(.secondarySystemGroupedBackground))
                } else {
                    ZStack {
                        shape.fill(Material.ultraThinMaterial)
                        shape.fill(Color.white.opacity(colorScheme == .dark ? 0.08 : 0.55))
                    }
                }
            }
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(colorScheme == .dark ? 0.25 : 0.8),
                                 Color.primary.opacity(0.06)],
                        startPoint: .top, endPoint: .bottom),
                    lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.25 : 0.06),
                    radius: 10, x: 0, y: 4)
    }
}

/// 重点操作按钮：品牌渐变 + 顶部高光 + 彩色投影，按下 0.97 弹簧缩放。
struct GlassProminentButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            // 不在这里定 maxWidth：调用处自己定宽（行内小按钮不能被撑满整行）
            .padding(.horizontal, 18)
            .frame(minHeight: 50)
            .background {
                ZStack {
                    if !reduceTransparency {
                        Rectangle().fill(Material.ultraThinMaterial)
                    }
                    SBColor.brandGradient.opacity(reduceTransparency ? 1 : 0.92)
                    // 顶部高光
                    LinearGradient(colors: [Color.white.opacity(0.35), Color.white.opacity(0)],
                                   startPoint: .top, endPoint: .center)
                }
                .clipShape(RoundedRectangle(cornerRadius: SBLayout.smallRadius, style: .continuous))
            }
            .overlay(
                RoundedRectangle(cornerRadius: SBLayout.smallRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(colors: [Color.white.opacity(0.6), Color.white.opacity(0.08)],
                                       startPoint: .top, endPoint: .bottom),
                        lineWidth: 1)
            )
            .shadow(color: SBColor.brand.opacity(colorScheme == .dark ? 0.45 : 0.35),
                    radius: 14, x: 0, y: 7)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(SBAnim.press, value: configuration.isPressed)
    }
}

/// 通用按压样式：0.97 弹簧缩放（卡片 / 行 / 胶囊按钮共用），减弱动效时不缩放。
struct PressableButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var scale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? scale : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(SBAnim.press, value: configuration.isPressed)
    }
}

// MARK: - 玻璃圆钮 / 胶囊钮

/// 玻璃圆钮：白半透圆形玻璃 + 亮边 + 柔影，44pt 热区（首页顶栏左右按钮）。
struct GlassCircleButton: View {
    var systemImage: String
    var accessibilityLabel: String = ""
    var action: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Button(action: action) {
            Image(systemName: sbSymbol(systemImage))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 44, height: 44)
                .background {
                    if reduceTransparency {
                        Circle().fill(Color(.secondarySystemGroupedBackground))
                    } else {
                        ZStack {
                            Circle().fill(Material.ultraThinMaterial)
                            Circle().fill(Color.white.opacity(colorScheme == .dark ? 0.10 : 0.55))
                        }
                    }
                }
                .overlay(
                    Circle().strokeBorder(
                        LinearGradient(colors: [Color.white.opacity(colorScheme == .dark ? 0.3 : 0.85),
                                                Color.white.opacity(0.08)],
                                       startPoint: .top, endPoint: .bottom),
                        lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.3 : 0.10),
                        radius: 10, x: 0, y: 4)
        }
        .buttonStyle(PressableButtonStyle(scale: 0.92))
        .accessibilityLabel(accessibilityLabel.isEmpty ? systemImage : accessibilityLabel)
    }
}

/// 玻璃胶囊钮：蓝圆图标 + 文字 + 箭头，白玻璃胶囊底（堆叠卡 / 统计入口等）。
struct GlassCapsuleButton: View {
    var title: String
    var systemImage: String = "arrow.right"
    var action: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: sbSymbol(systemImage))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(SBColor.brandGradient, in: Circle())
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.leading, 6)
            .padding(.trailing, 12)
            .frame(minHeight: 38)
            .background {
                if reduceTransparency {
                    Capsule().fill(Color(.secondarySystemGroupedBackground))
                } else {
                    ZStack {
                        Capsule().fill(Material.ultraThinMaterial)
                        Capsule().fill(Color.white.opacity(colorScheme == .dark ? 0.10 : 0.6))
                    }
                }
            }
            .overlay(
                Capsule().strokeBorder(
                    LinearGradient(colors: [Color.white.opacity(colorScheme == .dark ? 0.3 : 0.85),
                                            Color.white.opacity(0.08)],
                                   startPoint: .top, endPoint: .bottom),
                    lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.3 : 0.08),
                    radius: 8, x: 0, y: 3)
        }
        .buttonStyle(PressableButtonStyle())
    }
}

// MARK: - 大数字统计

/// 大数字：46pt 圆角粗体 + numericText 滚动，出现时从 0 弹簧计数到目标值。
struct StatBigNumber: View {
    var value: Int
    var label: String = ""
    var tint: Color = .primary
    @State private var displayed = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(displayed)")
                .font(.system(size: 46, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
                .sbNumericTransition(value: Double(displayed))
                .monospacedDigit()
            if !label.isEmpty {
                Text(label)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .onAppear {
            if reduceMotion {
                displayed = value
            } else {
                withAnimation(SBAnim.count) { displayed = value }
            }
        }
        .onChange(of: value) { newValue in
            if reduceMotion {
                displayed = newValue
            } else {
                withAnimation(SBAnim.count) { displayed = newValue }
            }
        }
    }
}

// MARK: - 堆叠卡轮播

/// 堆叠卡轮播：下层卡露边层叠（缩小 + 下移），横滑弹簧吸附切换；
/// 底部白色胶囊分页器：左右箭头 + 圆点（当前拉长）+ n/total。
/// content 按下标构建每张卡；卡片自身负责内容与点击，轮播只管层叠与手势。
struct StackedCardCarousel<Card: View>: View {
    var count: Int
    var cardHeight: CGFloat = 216
    @ViewBuilder var content: (Int) -> Card

    @State private var current = 0
    @State private var dragX: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                // 从后往前画：越靠后的卡越小、越往下露边
                ForEach(Array((0..<count).reversed()), id: \.self) { index in
                    cardView(index: index)
                }
            }
            .frame(height: cardHeight + 28)
            .gesture(
                DragGesture(minimumDistance: 18)
                    .onChanged { dragX = $0.translation.width }
                    .onEnded { gesture in
                        let threshold: CGFloat = 56
                        var target = current
                        if gesture.translation.width < -threshold, current < count - 1 {
                            target = current + 1
                        } else if gesture.translation.width > threshold, current > 0 {
                            target = current - 1
                        }
                        withAnimation(reduceMotion ? nil : SBAnim.spring) {
                            current = target
                            dragX = 0
                        }
                    }
            )
            pager
        }
    }

    @ViewBuilder
    private func cardView(index: Int) -> some View {
        let depth = index - current
        if depth >= 0 && depth <= 2 {
            content(index)
                .frame(maxWidth: .infinity)
                .frame(height: cardHeight)
                .clipShape(RoundedRectangle(cornerRadius: SBLayout.cardRadius, style: .continuous))
                .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.35 : 0.12),
                        radius: depth == 0 ? 18 : 10, x: 0, y: depth == 0 ? 10 : 5)
                .scaleEffect(1 - CGFloat(depth) * 0.045)
                .offset(x: depth == 0 ? dragX : 0,
                        y: CGFloat(depth) * 13)
                .opacity(depth == 2 ? 0.75 : 1)
                .zIndex(Double(count - depth))
                .allowsHitTesting(depth == 0)
                .animation(reduceMotion ? nil : SBAnim.spring, value: current)
        }
    }

    private var pager: some View {
        HStack(spacing: 12) {
            pagerArrow(systemImage: "chevron.left", enabled: current > 0) {
                withAnimation(reduceMotion ? nil : SBAnim.spring) { current -= 1 }
            }
            HStack(spacing: 6) {
                ForEach(0..<count, id: \.self) { index in
                    Capsule()
                        .fill(index == current ? SBColor.brand : Color.primary.opacity(0.18))
                        .frame(width: index == current ? 20 : 7, height: 7)
                }
            }
            .animation(reduceMotion ? nil : SBAnim.spring, value: current)
            Text("\(current + 1)/\(count)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .monospacedDigit()
            pagerArrow(systemImage: "chevron.right", enabled: current < count - 1) {
                withAnimation(reduceMotion ? nil : SBAnim.spring) { current += 1 }
            }
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 40)
        .background {
            ZStack {
                Capsule().fill(Material.ultraThinMaterial)
                Capsule().fill(Color.white.opacity(colorScheme == .dark ? 0.10 : 0.65))
            }
        }
        .overlay(
            Capsule().strokeBorder(Color.white.opacity(colorScheme == .dark ? 0.22 : 0.8),
                                   lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.3 : 0.08),
                radius: 10, x: 0, y: 4)
    }

    private func pagerArrow(systemImage: String, enabled: Bool,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: sbSymbol(systemImage))
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(enabled ? Color.primary : Color.primary.opacity(0.25))
                .frame(width: 32, height: 32)
                .contentShape(Circle())
        }
        .buttonStyle(PressableButtonStyle(scale: 0.88))
        .disabled(!enabled)
        .accessibilityLabel(systemImage == "chevron.left" ? "上一张" : "下一张")
    }
}

// MARK: - 分组列表

/// 分组列表卡：多行 GroupedListRow + GroupedDivider 组成的白玻璃大卡。
struct GroupedListCard<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 0) { content() }
            .padding(.vertical, 6)
            .glassCard(cornerRadius: SBLayout.cardRadius)
    }
}

/// 分组列表行：渐变图标方块（40pt）+ 粗标题 + 灰副标题 + 右值 + 浅箭头。
struct GroupedListRow: View {
    var icon: String
    var iconColors: [Color] = [SBColor.brand, SBColor.brandDeep]
    var title: String
    var subtitle: String = ""
    var value: String = ""
    var showChevron: Bool = true

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: sbSymbol(icon))
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: SBLayout.iconSize, height: SBLayout.iconSize)
                .background(
                    LinearGradient(colors: iconColors,
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: SBLayout.iconRadius, style: .continuous))
                .shadow(color: (iconColors.first ?? SBColor.brand).opacity(0.35),
                        radius: 8, x: 0, y: 4)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if !value.isEmpty {
                Text(value)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.primary.opacity(0.25))
            }
        }
        .padding(.horizontal, SBLayout.cardPadding)
        .frame(minHeight: 64)
        .contentShape(Rectangle())
    }
}

/// 分组分隔线：左缩进对齐标题文字（边距 20 + 图标 40 + 间距 14 = 74）。
struct GroupedDivider: View {
    var leadingInset: CGFloat = SBLayout.pageMargin + SBLayout.iconSize + 14

    var body: some View {
        Divider()
            .padding(.leading, leadingInset)
            .padding(.trailing, SBLayout.cardPadding)
            .opacity(0.6)
    }
}

// MARK: - Sheet 头图 / 小卡 / 图表

/// Sheet 深色头图：深色渐变 + 顶部抓手 + 右上关闭圆钮 + 图标与大标题。
struct SheetHeaderView: View {
    var title: String
    var subtitle: String = ""
    var systemImage: String = "chart.bar.fill"
    var onClose: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [Color(red: 0.08, green: 0.12, blue: 0.30),
                         Color(red: 0.16, green: 0.20, blue: 0.52),
                         Color(red: 0.35, green: 0.30, blue: 0.72)],
                startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle()
                .fill(SBColor.sky.opacity(0.35))
                .frame(width: 220, height: 220)
                .blur(radius: 50)
                .offset(x: 130, y: -70)
            Circle()
                .fill(SBColor.pink.opacity(0.28))
                .frame(width: 180, height: 180)
                .blur(radius: 55)
                .offset(x: -140, y: 80)
            VStack(spacing: 0) {
                Capsule()
                    .fill(Color.white.opacity(0.45))
                    .frame(width: 40, height: 5)
                    .padding(.top, 10)
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: sbSymbol(systemImage))
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 54, height: 54)
                        .background(Color.white.opacity(0.16),
                                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.35), lineWidth: 1))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                        if !subtitle.isEmpty {
                            Text(subtitle)
                                .font(.subheadline)
                                .foregroundStyle(Color.white.opacity(0.75))
                        }
                    }
                    Spacer()
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(Color.white.opacity(0.18), in: Circle())
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.3), lineWidth: 1))
                    }
                    .buttonStyle(PressableButtonStyle(scale: 0.9))
                    .accessibilityLabel("关闭")
                }
                .padding(.horizontal, SBLayout.pageMargin)
                .padding(.top, 22)
                .padding(.bottom, 26)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: SBLayout.cardRadius, style: .continuous))
    }
}

/// 双列小卡：图标 + 大数值 + 标签（统计 Sheet 四宫格）。
struct InfoTileView: View {
    var icon: String
    var iconColors: [Color] = [SBColor.brand, SBColor.brandDeep]
    var value: String
    var label: String
    var subtitle: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: sbSymbol(icon))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: SBLayout.iconSize, height: SBLayout.iconSize)
                .background(
                    LinearGradient(colors: iconColors,
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: SBLayout.iconRadius, style: .continuous))
                .shadow(color: (iconColors.first ?? SBColor.brand).opacity(0.35),
                        radius: 8, x: 0, y: 4)
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text(label)
                    .font(.subheadline.weight(.semibold))
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(SBLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: SBLayout.cardRadius)
    }
}

/// 图标信息行：小图标圆 + 标题 + 右值（统计详情 / 说明行）。
struct IconInfoRow: View {
    var icon: String
    var tint: Color = SBColor.brand
    var title: String
    var value: String = ""

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: sbSymbol(icon))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(tint.opacity(0.14), in: Circle())
            Text(title)
                .font(.body)
            Spacer(minLength: 8)
            if !value.isEmpty {
                Text(value)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}

/// 带标签进度行：左标签 + 右数值，下方胶囊进度条（渐变填充、弹簧动画）。
struct LabeledProgressRow: View {
    var label: String
    var valueText: String = ""
    var progress: Double
    var tint: Color = SBColor.brand
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(label)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                if !valueText.isEmpty {
                    Text(valueText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(LinearGradient(colors: [tint, tint.opacity(0.65)],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(6, geo.size.width * min(1, max(0, progress))))
                }
            }
            .frame(height: 8)
            .animation(reduceMotion ? nil : SBAnim.spring, value: progress)
        }
    }
}

/// 迷你柱状图数据项
struct MiniBarItem: Identifiable {
    var label: String
    var value: Int
    var color: Color
    var id: String { label }
}

/// 迷你柱状图：圆角柱 + 柱顶数值 + 柱底标签，高度按最大值归一。
struct MiniBarChart: View {
    var items: [MiniBarItem]
    var height: CGFloat = 150
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let maxValue = max(1, items.map(\.value).max() ?? 1)
        HStack(alignment: .bottom, spacing: 14) {
            ForEach(items) { item in
                VStack(spacing: 6) {
                    Text("\(item.value)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(item.color)
                        .monospacedDigit()
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(LinearGradient(colors: [item.color, item.color.opacity(0.6)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(height: appeared
                               ? max(8, height * CGFloat(item.value) / CGFloat(maxValue))
                               : 8)
                    Text(item.label)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .animation(reduceMotion ? nil : SBAnim.spring, value: appeared)
        .onAppear { appeared = true }
    }
}

/// 占比条数据段
struct RatioSegment: Identifiable {
    var label: String
    var value: Double
    var color: Color
    var id: String { label }
}

/// 占比条：横向堆叠胶囊 + 下方图例（色点 + 标签 + 百分比）。
struct RatioBar: View {
    var segments: [RatioSegment]

    var body: some View {
        let total = max(0.0001, segments.reduce(0) { $0 + $1.value })
        VStack(alignment: .leading, spacing: 12) {
            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(segments) { segment in
                        Rectangle()
                            .fill(segment.color)
                            .frame(width: max(0, geo.size.width * segment.value / total - 2))
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: 14)
            VStack(alignment: .leading, spacing: 7) {
                ForEach(segments) { segment in
                    HStack(spacing: 8) {
                        Circle().fill(segment.color).frame(width: 9, height: 9)
                        Text(segment.label).font(.subheadline)
                        Spacer()
                        Text("\(Int((segment.value / total * 100).rounded()))%")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
            }
        }
    }
}

// MARK: - 入场上浮

/// 入场上浮修饰符：透明度 0→1 + 上移 18pt，弹簧错峰（delay 按区块递增）。
/// 减弱动效时直接呈现，不做位移。
struct FadeUpModifier: ViewModifier {
    var delay: Double = 0
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(appeared || reduceMotion ? 1 : 0)
            .offset(y: appeared || reduceMotion ? 0 : 18)
            .onAppear {
                guard !appeared else { return }
                withAnimation(SBAnim.fadeUp(delay: delay)) { appeared = true }
            }
    }
}

// MARK: - 悬浮玻璃胶囊 Tab 栏

/// 悬浮胶囊、白玻璃材质、选中玻璃 pill（matchedGeometryEffect 弹簧滑动）、
/// 图标点选回弹、滚动收起/展开（显隐由 ContentView + TabBarVisibility 控制）。
struct FloatingTabBar: View {
    @Binding var selection: MainTab
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Namespace private var pillNamespace

    var body: some View {
        HStack(spacing: 0) {
            ForEach(MainTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(reduceMotion ? nil : SBAnim.spring) {
                        selection = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: sbSymbol(tab.systemImage))
                            .font(.title3)
                            .fontWeight(selection == tab ? .semibold : .regular)
                        Text(tab.title)
                            .font(.caption2)
                            .fontWeight(selection == tab ? .semibold : .regular)
                    }
                    .foregroundStyle(selection == tab ? SBColor.brand : Color.secondary)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(
                        Group {
                            if selection == tab {
                                Capsule()
                                    .fill(SBColor.brand.opacity(colorScheme == .dark ? 0.22 : 0.14))
                                    .overlay(
                                        Capsule().strokeBorder(SBColor.brand.opacity(0.25), lineWidth: 1)
                                    )
                                    .matchedGeometryEffect(id: "glass-tab-pill", in: pillNamespace)
                                    .padding(.horizontal, 4)
                            }
                        }
                    )
                    .scaleEffect(selection == tab ? 1 : 0.96)
                }
                .buttonStyle(.plain)
                .frame(minWidth: 44, minHeight: 52)
            }
        }
        .padding(6)
        .background {
            if reduceTransparency {
                Capsule().fill(Color(.systemBackground))
            } else {
                ZStack {
                    Capsule().fill(Material.ultraThinMaterial)
                    Capsule().fill(Color.white.opacity(colorScheme == .dark ? 0.08 : 0.45))
                }
            }
        }
        .overlay(
            Capsule().strokeBorder(
                LinearGradient(
                    colors: [Color.white.opacity(colorScheme == .dark ? 0.28 : 0.7),
                             Color.white.opacity(0.06)],
                    startPoint: .top, endPoint: .bottom),
                lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.4 : 0.12),
                radius: 16, x: 0, y: 8)
    }
}

// MARK: - 导航栏玻璃化（UIKit 外观）

enum GlassTheme {
    /// 导航栏改用透明底 + ultraThinMaterial 模糊，滚动时仍是玻璃、不是实底条。
    static func configureGlassAppearance() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterial)
        appearance.shadowColor = .clear
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
        UINavigationBar.appearance().compactScrollEdgeAppearance = appearance
    }
}

// MARK: - 常用修饰符

extension View {
    /// 内容区卡片：白半透玻璃（默认圆角 24，旧调用传参兼容）
    func glassCard(cornerRadius: CGFloat = SBLayout.cardRadius) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius))
    }

    /// 输入框：白玻璃圆角 16
    func glassField() -> some View {
        modifier(GlassFieldModifier())
    }

    /// 入场上浮（错峰 delay）
    func fadeUp(delay: Double = 0) -> some View {
        modifier(FadeUpModifier(delay: delay))
    }

    /// 内容区底部为悬浮胶囊 Tab 栏留空（高度来自 DeviceAdapt）。
    /// 只用在一级 Tab 页；二级详情页挂 .hideFloatingTabBarOnDetail() 后不得再留空。
    func floatingTabClearance() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: DeviceAdapt.tabBarClearance)
        }
    }

    /// 挂在根部 ScrollView / List 上：向下滚动收起胶囊 Tab，向上滚动展开
    func tabBarAutoHide() -> some View {
        modifier(TabBarAutoHideModifier())
    }

    /// 挂在二级详情页根视图上：进入隐藏胶囊 Tab 栏，返回一级 Tab 页时恢复
    func hideFloatingTabBarOnDetail() -> some View {
        modifier(HideFloatingTabBarOnDetailModifier())
    }

    /// 导航栏玻璃化（与 GlassTheme.configureGlassAppearance() 的 UIKit 外观互补）
    func glassNavBar() -> some View {
        toolbarBackground(.visible, for: .navigationBar)
            .toolbarBackground(Material.ultraThinMaterial, for: .navigationBar)
    }
}
