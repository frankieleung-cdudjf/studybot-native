// StudyBot v9.1 — 液态玻璃设计系统（反馈 3：v9 首版根本没有液态玻璃）
// 对标 v8.3 的 glass-v5（blur 24px + saturate 180% + 折射亮边 + 选中 pill +
// 弹簧动效），按 iOS 27 HIG / Liquid Glass 强制规范用原生材质重做：
//   - 底部 Tab：真正的悬浮玻璃胶囊（ultraThinMaterial + 模糊 + 边缘折射高光 +
//     选中玻璃 pill + 弹簧动效 + 滚动收起/展开），不许是扁平实底条
//   - 导航栏与重点控件（搜索框、拍照按钮、关键操作按钮）：液态玻璃材质
//   - 内容区卡片：标准材质（regularMaterial），禁止多层液态玻璃互相叠加
//   - 深色/浅色：系统材质自动适配；降低透明度时玻璃退化为不透明标准材质；
//     增强对比度时加深描边；减弱动效时去掉弹簧与图标回弹
//   - 背景：柔和渐变（与 v8.3 同款色值），玻璃下面有东西可透才看得出是玻璃；
//     扁平纯灰背景是 v9 首版看起来廉价的另一半原因
// 注意：工程用 Xcode 16.4 / iOS 18.5 SDK 编译，iOS 26 的 .glassEffect /
// .glass 按钮样式不可用；这里全部用 iOS 18 已有的 Material + 描边 + 阴影实现，
// 在 iOS 27 真机上由系统材质呈现为液态玻璃。

import SwiftUI
import UIKit

// MARK: - 滚动感知：Tab 栏收起 / 展开

/// 各 Tab 的滚动容器共用：向下滚动超过阈值收起胶囊 Tab，向上滚动或回到顶部展开。
/// List / ScrollView 均可挂 .tabBarAutoHide()；收不到滚动事件时默认保持展开（安全回退）。
///
/// v9.2：再管“二级详情页隐藏”。本 App 没有原生 TabView（ContentView 是 ZStack +
/// 悬浮胶囊，见 StudyBotApp.swift），所以 toolbar(.hidden, for: .tabBar) 不生效，
/// 必须用共享状态控制胶囊显隐：详情页挂 .hideFloatingTabBarOnDetail()，出现时登记、
/// 消失时注销；任一详情页在栈上胶囊即隐藏，回到一级 Tab 页即恢复。
/// 用 Set<UUID> 而不用计数器：同一修饰符重复触发 onAppear/onDisappear 时去重，
/// 不会把计数顶偏、也不会因一次多余的消失把胶囊提前放出来。
final class TabBarVisibility: ObservableObject {
    @Published var isHidden = false
    @Published private(set) var detailPresenters: Set<UUID> = []
    private var lastOffset: CGFloat = 0

    /// 任一二级详情页在栈上
    var isDetailPresented: Bool { !detailPresenters.isEmpty }

    /// 胶囊是否隐藏：滚动收起，或有详情页在栈上
    var isTabBarHidden: Bool { isHidden || isDetailPresented }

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

    func body(content: Content) -> some View {
        content.onScrollGeometryChange(for: CGFloat.self, of: { $0.contentOffset.y }) { _, newValue in
            visibility.update(offsetY: newValue)
        }
    }
}

/// 二级详情页隐藏胶囊：挂在详情页根视图上。出现登记、消失注销（Set 去重）；
/// 嵌套压栈（详情页里再进详情页）仍保持隐藏，逐级返回时逐个注销、回到一级页恢复。
/// 只做显隐登记，不改页面业务、不动页面布局；详情页底部不再留 Tab 栏空位，
/// 需把该页自己的 .floatingTabClearance() 一并去掉（见各详情页）。
struct HideFloatingTabBarOnDetailModifier: ViewModifier {
    @EnvironmentObject private var visibility: TabBarVisibility
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear { visibility.presentDetail(id) }
            .onDisappear { visibility.dismissDetail(id) }
    }
}

// MARK: - 背景与卡片

/// 全 App 背景：柔和渐变（与 v8.3 glass-v5 同款色值），铺满安全区（含灵动岛 / Home Indicator 区域）。
/// 玻璃的半透明只有在有层次的背景上才看得出来；v9 首版的平灰底是廉价感的来源之一。
struct GlassBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        LinearGradient(
            colors: colorScheme == .dark
                ? [Color(red: 0, green: 0, blue: 0),
                   Color(red: 0.04, green: 0.04, blue: 0.05),
                   Color(red: 0.11, green: 0.11, blue: 0.12)]
                : [Color(red: 0.91, green: 0.93, blue: 0.96),
                   Color(red: 0.95, green: 0.95, blue: 0.97),
                   Color(red: 0.91, green: 0.93, blue: 0.95)],
            startPoint: .top, endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

/// 内容区卡片：标准材质（regularMaterial），圆角 20，顶部折射亮边 + 柔和阴影。
/// 降低透明度时退化为不透明的次级系统背景（不许花）；增强对比度时描边加深。
struct GlassCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    var cornerRadius: CGFloat = 20

    func body(content: Content) -> some View {
        content
            .background(
                reduceTransparency
                    ? AnyShapeStyle(Color(.secondarySystemGroupedBackground))
                    : AnyShapeStyle(Material.regularMaterial),
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(colorScheme == .dark ? 0.22 : 0.55),
                                Color.white.opacity(0.06),
                            ],
                            startPoint: .top, endPoint: .bottom
                        ),
                        lineWidth: contrast == .increased ? 1.5 : 1
                    )
            )
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.35 : 0.08),
                    radius: 12, x: 0, y: 4)
    }
}

/// 搜索框：液态玻璃输入框（ultraThinMaterial + 圆角 12 + 亮边）。
struct GlassFieldModifier: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(
                reduceTransparency
                    ? AnyShapeStyle(Color(.secondarySystemGroupedBackground))
                    : AnyShapeStyle(Material.ultraThinMaterial),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            )
    }
}

/// 重点操作按钮（拍照解题 / 交卷 / 下载等）：蓝色液态玻璃主按钮——
/// 材质之上的蓝色渐变 + 顶部高光 + 阴影，按下 0.97 缩放；减弱动效时不缩放。
struct GlassProminentButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            // 不在这里定 maxWidth：调用处自己定宽（行内小按钮不能被撑满整行）
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background {
                ZStack {
                    if !reduceTransparency {
                        Rectangle().fill(Material.ultraThinMaterial)
                    }
                    LinearGradient(
                        colors: [Color(red: 0.18, green: 0.44, blue: 0.93),
                                 Color(red: 0.11, green: 0.31, blue: 0.85)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                    .opacity(reduceTransparency ? 1 : 0.88)
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(
                        LinearGradient(colors: [Color.white.opacity(0.55), Color.white.opacity(0.08)],
                                       startPoint: .top, endPoint: .bottom),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.blue.opacity(colorScheme == .dark ? 0.35 : 0.25),
                    radius: 10, x: 0, y: 4)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.8),
                       value: configuration.isPressed)
    }
}

// MARK: - 悬浮玻璃胶囊 Tab 栏

/// 与 v8.3 #g-tabbar 同款：悬浮胶囊、blur 24 + saturate 180%（系统 ultraThinMaterial）、
/// 选中玻璃 pill（matchedGeometryEffect 弹簧滑动）、图标点选回弹、滚动收起/展开。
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
                    withAnimation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.7)) {
                        selection = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.systemImage)
                            .font(.title3)
                            .fontWeight(selection == tab ? .semibold : .regular)
                        Text(tab.title)
                            .font(.caption2)
                            .fontWeight(selection == tab ? .semibold : .regular)
                    }
                    .foregroundStyle(selection == tab ? Color.blue : Color.secondary)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(
                        Group {
                            if selection == tab {
                                Capsule()
                                    .fill(Color.blue.opacity(colorScheme == .dark ? 0.20 : 0.14))
                                    .overlay(
                                        Capsule().strokeBorder(Color.blue.opacity(0.22), lineWidth: 1)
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
        .background(
            reduceTransparency
                ? AnyShapeStyle(Color(.systemBackground))
                : AnyShapeStyle(Material.ultraThinMaterial),
            in: Capsule()
        )
        .overlay(
            Capsule().strokeBorder(
                LinearGradient(
                    colors: [Color.white.opacity(colorScheme == .dark ? 0.25 : 0.55),
                             Color.white.opacity(0.06)],
                    startPoint: .top, endPoint: .bottom
                ),
                lineWidth: 1
            )
        )
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.4 : 0.12),
                radius: 16, x: 0, y: 8)
    }
}

// MARK: - 导航栏玻璃化（UIKit 外观）

enum GlassTheme {
    /// 导航栏改用透明底 + ultraThinMaterial 模糊，滚动时仍是玻璃、不是实底条。
    /// 降低透明度由系统自动处理（材质在该设置下即不透明）。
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
    /// 内容区卡片：标准材质（禁止在卡片内再叠一层液态玻璃）
    func glassCard(cornerRadius: CGFloat = 20) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius))
    }

    /// 搜索框：液态玻璃输入框
    func glassField() -> some View {
        modifier(GlassFieldModifier())
    }

    /// 内容区底部为悬浮胶囊 Tab 栏留空（高度来自 DeviceAdapt，不写死像素）。
    /// 只用在一级 Tab 页；二级详情页挂 .hideFloatingTabBarOnDetail() 后胶囊已隐藏，
    /// 不得再留空（否则详情页底部多一段死空间）。
    func floatingTabClearance() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: DeviceAdapt.tabBarClearance)
        }
    }

    /// 挂在根部 ScrollView / List 上：向下滚动收起胶囊 Tab，向上滚动展开
    func tabBarAutoHide() -> some View {
        modifier(TabBarAutoHideModifier())
    }

    /// 挂在二级详情页根视图上：进入隐藏胶囊 Tab 栏，返回一级 Tab 页时恢复。
    /// 嵌套压栈时保持隐藏（Set 去重登记，见 TabBarVisibility）。
    func hideFloatingTabBarOnDetail() -> some View {
        modifier(HideFloatingTabBarOnDetailModifier())
    }

    /// 导航栏玻璃化（与 GlassTheme.configureGlassAppearance() 的 UIKit 外观互补）
    func glassNavBar() -> some View {
        toolbarBackground(.visible, for: .navigationBar)
            .toolbarBackground(Material.ultraThinMaterial, for: .navigationBar)
    }
}
