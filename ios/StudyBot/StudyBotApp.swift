// StudyBot v9 — App 入口、开屏、底部 Tab
// v9.1：原生 TabView 换成悬浮液态玻璃胶囊 Tab（FloatingTabBar，见 LiquidGlass.swift），
// 全 App 背景改为玻璃渐变（GlassBackground）；导航栏玻璃化见 GlassTheme.configureGlassAppearance()。
// 反馈 3 根因：v9 首版的 TabView + toolbarBackground 在平灰底上看起来就是扁平实底条，
// 工具区是纯白不透明大卡片；v9.1 按 iOS 27 HIG 用系统材质 + 折射亮边 + 选中 pill 重做。

import SwiftUI
import UIKit

/// 方向锁（3D 全屏横屏）：默认全方向（与 Info.plist 一致，浏览器/视频
/// 横屏不受影响）；进 3D 全屏锁横屏并主动转横，退出恢复并转回竖屏。
enum OrientationLock {
    static var mask: UIInterfaceOrientationMask = .allButUpsideDown

    static func enterLandscape() {
        #if targetEnvironment(macCatalyst)
        return // Mac 无旋转概念，3D 全屏走窗口尺寸
        #else
        mask = .landscape
        request(.landscapeRight)
        #endif
    }

    static func exitToPortrait() {
        #if targetEnvironment(macCatalyst)
        return
        #else
        mask = .allButUpsideDown
        request(.portrait)
        #endif
    }

    private static func request(_ orientations: UIInterfaceOrientationMask) {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene }).first else { return }
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: orientations)) { _ in }
        scene.keyWindow?.rootViewController?
            .setNeedsUpdateOfSupportedInterfaceOrientations()
    }
}

final class StudyBotAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?)
        -> UIInterfaceOrientationMask {
        OrientationLock.mask
    }
}

@main
struct StudyBotApp: App {
    @UIApplicationDelegateAdaptor(StudyBotAppDelegate.self)
    private var appDelegate
    @StateObject private var store = DataStore()
    @StateObject private var favorites = FavoritesStore()
    @StateObject private var downloads = DownloadManager()

    init() {
        GlassTheme.configureGlassAppearance()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(favorites)
                .environmentObject(downloads)
                .frame(minWidth: DeviceAdapt.isMac ? 900 : nil,
                       minHeight: DeviceAdapt.isMac ? 640 : nil)
        }
        .sbWindowDefaults()
    }
}

struct RootView: View {
    @State private var showSplash = true
    // v10 首帧对齐 LaunchScreen：初始 scale=1/opacity=1/同位置同背景，
    // 不再先缩小透明再放大（与启动图跳变）。
    @State private var logoScale: CGFloat = 1.0
    @State private var logoOpacity: Double = 1.0

    var body: some View {
        ZStack {
            if showSplash {
                SplashView(scale: logoScale, opacity: logoOpacity)
                    .transition(.opacity)
            } else {
                ContentView()
                    .transition(.opacity)
            }
        }
        .onAppear {
            // 首帧与 LaunchScreen 完全一致（静止对齐），短暂停留后淡入首页。
            logoScale = 1.0
            logoOpacity = 1.0
            Task {
                try? await Task.sleep(nanoseconds: 1_100_000_000)
                await MainActor.run {
                    withAnimation(.easeInOut(duration: 0.35)) { showSplash = false }
                }
            }
        }
    }
}

struct SplashView: View {
    var scale: CGFloat
    var opacity: Double

    var body: some View {
        ZStack {
            // 与 LaunchScreen.storyboard 的 systemBackground 一致
            Color(.systemBackground).ignoresSafeArea()
            VStack(spacing: 16) {
                // 与 LaunchScreen 共用同一 LaunchLogo 资产（透明圆角），
                // 启动图→开屏形状零变化，不再先方形后圆角。
                Image("LaunchLogo")
                    .resizable()
                    .frame(width: 96, height: 96)
                Text("StudyBot")
                    .font(.system(size: 34, weight: .bold))
                Text("新高考复习助手")
                    .font(.system(size: 17))
                    .foregroundStyle(.secondary)
            }
            .scaleEffect(scale)
            .opacity(opacity)
        }
    }
}

enum MainTab: String, Hashable, CaseIterable {
    case home, exercises, textbooks, search, profile

    var title: String {
        switch self {
        case .home: return "首页"
        case .exercises: return "习题"
        case .textbooks: return "教材"
        case .search: return "搜索"
        case .profile: return "我的"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .exercises: return "pencil.and.list.clipboard"
        case .textbooks: return "books.vertical.fill"
        case .search: return "magnifyingglass"
        case .profile: return "person.fill"
        }
    }
}

struct ContentView: View {
    @State private var selection: MainTab = .home
    @StateObject private var tabVisibility = TabBarVisibility()

    var body: some View {
        ZStack(alignment: .bottom) {
            // 五个 Tab 常驻挂载（切换 Tab 不丢各栈的导航状态），只切换可见性
            Group {
                HomeView()
                    .opacity(selection == .home ? 1 : 0)
                    .disabled(selection != .home)
                    .accessibilityHidden(selection != .home)
                ExercisesView()
                    .opacity(selection == .exercises ? 1 : 0)
                    .disabled(selection != .exercises)
                    .accessibilityHidden(selection != .exercises)
                TextbookView()
                    .opacity(selection == .textbooks ? 1 : 0)
                    .disabled(selection != .textbooks)
                    .accessibilityHidden(selection != .textbooks)
                SearchView()
                    .opacity(selection == .search ? 1 : 0)
                    .disabled(selection != .search)
                    .accessibilityHidden(selection != .search)
                ProfileView()
                    .opacity(selection == .profile ? 1 : 0)
                    .disabled(selection != .profile)
                    .accessibilityHidden(selection != .profile)
            }
            .environmentObject(tabVisibility)
            // iPad regular 宽窗：内容限可读宽度居中不拉伸；分屏窄窗自动回落全宽
            .frame(maxWidth: 1180, maxHeight: .infinity)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // 悬浮液态玻璃胶囊 Tab：半透明材质 + 折射亮边 + 选中 pill + 弹簧动效，
            // 滚动收起 / 展开；二级详情页在栈上时隐藏（TabBarVisibility.isTabBarHidden）。
            // v9.2 底部间距根因：ZStack 子视图默认按安全区定位，v9.1 又在 padding 里
            // 加了一次 bottomSafeInset，Pro Max 上胶囊底部离屏底 34 + 34 + 10 = 78pt。
            // 现用 .ignoresSafeArea(edges: .bottom) 以真屏底定位，底部间距只取
            // DeviceAdapt.tabBarBottomOffset（= 安全区 + 10pt），不再叠加。
            FloatingTabBar(selection: $selection)
                .frame(maxWidth: 560)
                .padding(.horizontal, 16)
                .padding(.bottom, DeviceAdapt.tabBarBottomOffset)
                .ignoresSafeArea(edges: .bottom)
                .offset(y: tabVisibility.isTabBarHidden ? 140 : 0)
                .opacity(tabVisibility.isTabBarHidden ? 0 : 1)
                .animation(.spring(response: 0.45, dampingFraction: 0.8), value: tabVisibility.isTabBarHidden)
                .accessibilityHidden(tabVisibility.isTabBarHidden)
                .allowsHitTesting(!tabVisibility.isTabBarHidden)
        }
        .onChange(of: selection) { _ in tabVisibility.resetForTabChange() }
        .background(GlassBackground())
        .background {
            // Mac 操作逻辑：⌘1–⌘5 切 Tab（手机端无键盘，不生效）
            Group {
                Button("") { selection = .home }.keyboardShortcut("1", modifiers: .command)
                Button("") { selection = .exercises }.keyboardShortcut("2", modifiers: .command)
                Button("") { selection = .textbooks }.keyboardShortcut("3", modifiers: .command)
                Button("") { selection = .search }.keyboardShortcut("4", modifiers: .command)
                Button("") { selection = .profile }.keyboardShortcut("5", modifiers: .command)
            }
            .opacity(0)
            .accessibilityHidden(true)
        }
    }
}

// MARK: - 通用小组件

/// 区块标题：粗标题 + 可选灰副标题（旧调用 SectionHeader(title:) 兼容）。
struct SectionHeader: View {
    var title: String
    var subtitle: String = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.title3.weight(.bold))
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct EmptyStateView: View {
    var text: String
    var systemImage: String = "tray"
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: sbSymbol(systemImage))
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }
}

struct LoadingView: View {
    var text: String = "加载中…"
    var body: some View {
        HStack(spacing: 10) {
            ProgressView()
            Text(text).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }
}

/// SVG 题图文字提取：iOS 无法直接渲染 SVG，提取其中 <text> 内容以文字呈现，并如实标注。
func svgTextContent(_ svg: String) -> [String] {
    var out: [String] = []
    var rest = svg
    while let start = rest.range(of: "<text"),
          let gt = rest[start.upperBound...].firstIndex(of: ">"),
          let end = rest[gt...].range(of: "</text>") {
        let text = LatexRenderer.renderMixed(
            String(rest[rest.index(after: gt)..<end.lowerBound]))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty { out.append(text) }
        rest = String(rest[end.upperBound...])
    }
    return out
}
