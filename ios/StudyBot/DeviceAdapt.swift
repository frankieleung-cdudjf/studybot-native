// StudyBot v9.1 — 机型自适应（反馈 1：iPhone 17 Pro Max 尺寸）
// 根因：v9 首版没有任何机型分档——五科卡片用固定两列 LazyVGrid、内容区没有
// 为 Tab 栏留底边距；更严重的是工程里根本没有 LaunchScreen（见
// LaunchScreen.storyboard 注释），App 以兼容尺寸运行、上下出现黑边。
// 本文件是全 App 唯一的尺寸来源：各页面只引用这里的计算属性，不写死固定像素。

import SwiftUI
import UIKit

enum DeviceSizeClass: Equatable {
    /// iPhone SE / mini 等小屏
    case compact
    /// 标准机型（iPhone 14/15/16 等）
    case standard
    /// Plus / Pro 大屏
    case large
    /// Pro Max（重点：iPhone 17 Pro Max 6.9 英寸、1320×2868、逻辑 440×956pt）
    case proMax
}

enum DeviceAdapt {
    /// Mac Catalyst（与手机端同源全量复刻，仅窗口比例/操作逻辑适配）
    static var isMac: Bool {
        #if targetEnvironment(macCatalyst)
        return true
        #else
        return false
        #endif
    }

    /// 当前 keyWindow（多场景下取第一个 keyWindow；取不到时退回 UIScreen）
    static var keyWindow: UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
    }

    static var screenSize: CGSize {
        keyWindow?.bounds.size ?? UIScreen.main.bounds.size
    }

    /// 底部安全区（Home Indicator：Pro Max 约 34pt；无 Home Indicator 的旧机型为 0）
    static var bottomSafeInset: CGFloat {
        keyWindow?.safeAreaInsets.bottom ?? 0
    }

    /// 顶部安全区（灵动岛：Pro Max 约 59pt；刘海机型约 47pt；无刘海为 20pt）
    static var topSafeInset: CGFloat {
        keyWindow?.safeAreaInsets.top ?? 0
    }

    /// 按逻辑尺寸分档（短边 / 长边，pt）
    static var sizeClass: DeviceSizeClass {
        let size = screenSize
        let short = min(size.width, size.height)
        let long = max(size.width, size.height)
        if short >= 430 && long >= 932 { return .proMax }
        if long >= 852 { return .large }
        if long >= 800 { return .standard }
        return .compact
    }

    static var isProMax: Bool { sizeClass == .proMax }

    /// 悬浮胶囊 Tab 栏高度（不含安全区）
    static var tabBarHeight: CGFloat { 64 }

    /// 胶囊底部与安全区底边的间距：iOS 主流 8~12pt，取 10pt（与 v9.1 注释一致）。
    /// v9.2：间距只加这一次，不再与其他常量叠加。
    static var tabBarBottomGap: CGFloat { 10 }

    /// 胶囊底部距真屏底 = 底部安全区 + 间距。ContentView 的 FloatingTabBar 用
    /// .ignoresSafeArea(edges: .bottom) 以真屏底定位，此值就是最终的屏底距离——
    /// 容器（ZStack）本身的安全区不再叠加（v9.1 把容器安全区和这里的 bottomSafeInset
    /// 各算了一次，Pro Max 上胶囊底部离屏底 34 + 34 + 10 = 78pt，离 Home Indicator
    /// 44pt，看起来悬浮太高）。
    static var tabBarBottomOffset: CGFloat { bottomSafeInset + tabBarBottomGap }

    /// 内容区底部必须留出的高度 = 胶囊高 + 胶囊底部间距。
    /// .floatingTabClearance() 用 safeAreaInset 从安全区底边起算，底部安全区已由
    /// 安全区本身计入——不得再叠加 bottomSafeInset，也不得再加呼吸余量。
    /// v9.1 旧值 64 + 10 + 安全区 + 12 在 Pro Max 上等于 120pt（从安全区底边起算），
    /// 比胶囊顶边（64 + 10 = 74pt）多留 46pt 死空间：内容被顶得过高，视觉上胶囊
    /// 离内容很远。各页面通过 .floatingTabClearance() 引用，绝不写死固定像素。
    static var tabBarClearance: CGFloat {
        tabBarHeight + tabBarBottomGap
    }

    /// 五科卡片网格：小屏单列，其余自适应列宽（不写死两列、不用固定像素宽）。
    static func columns(for width: CGFloat) -> [GridItem] {
        if width < 360 {
            return [GridItem(.flexible(), spacing: 12)]
        }
        return [GridItem(.adaptive(minimum: 168, maximum: 220), spacing: 12)]
    }

    static func columnsForCurrentWidth() -> [GridItem] {
        columns(for: screenSize.width)
    }

    /// 断言用：当前机型描述（日志 / 预览断言）
    static var deviceLabel: String {
        let size = screenSize
        let label: String
        switch sizeClass {
        case .proMax: label = isMac ? "Mac 窗口" : "Pro Max 大屏"
        case .large: label = "大屏"
        case .standard: label = "标准屏"
        case .compact: label = "小屏"
        }
        return "\(label)（逻辑 \(Int(size.width))×\(Int(size.height))pt，顶部安全区 \(Int(topSafeInset))pt，底部安全区 \(Int(bottomSafeInset))pt）"
    }

    /// 全系列断言表（Xcode 预览 / 模拟器逐尺寸核对用，见 hidden_files/v9.1-checks.md）：
    /// SE(375×667) / 标准(390×844) / Plus(428×926) / Pro(402×874) / Pro Max(440×956)。
    /// 每档要求：内容不被 Tab 栏、导航栏遮挡，不溢出，不重叠。
    static let assertSizes: [(name: String, width: CGFloat, height: CGFloat)] = [
        ("iPhone SE", 375, 667),
        ("iPhone 标准", 390, 844),
        ("iPhone Plus", 428, 926),
        ("iPhone Pro", 402, 874),
        ("iPhone 17 Pro Max", 440, 956),
    ]
}

// MARK: - v9.2 预览验收：胶囊底部间距（五尺寸）
// 在 Xcode 打开本文件，用预览逐尺寸核对：胶囊底部距屏底 = 安全区 + 10pt，胶囊高 64pt 不变。
// iPhone 16 Pro Max 与 iPhone 17 Pro Max 逻辑尺寸同为 440×956pt，可用 16 Pro Max 代验。
// 预览只复现 ContentView 的胶囊定位修饰符（同一组 DeviceAdapt 常量），不改业务；
// 真机 / 模拟器截图仍需在 Mac 上跑 Xcode（本机无 Xcode，见 v92-checks）。
#if DEBUG
private struct TabBarSpacingPreview: View {
    @State private var selection: MainTab = .search

    var body: some View {
        ZStack(alignment: .bottom) {
            GlassBackground()
            VStack {
                Text("内容区（应完整露出，不被胶囊遮住）")
                    .foregroundStyle(.secondary)
                    .padding(.top, 40)
                Spacer()
            }
            // 与 StudyBotApp.ContentView 完全相同的胶囊定位修饰符
            FloatingTabBar(selection: $selection)
                .padding(.horizontal, 16)
                .padding(.bottom, DeviceAdapt.tabBarBottomOffset)
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

#Preview("胶囊间距 · SE 375×667", traits: .previewDevice(PreviewDevice(rawValue: "iPhone SE (3rd generation)"))) {
    TabBarSpacingPreview()
}

#Preview("胶囊间距 · 标准 390×844", traits: .previewDevice(PreviewDevice(rawValue: "iPhone 14"))) {
    TabBarSpacingPreview()
}

#Preview("胶囊间距 · Plus 428×926", traits: .previewDevice(PreviewDevice(rawValue: "iPhone 14 Plus"))) {
    TabBarSpacingPreview()
}

#Preview("胶囊间距 · Pro 402×874", traits: .previewDevice(PreviewDevice(rawValue: "iPhone 16 Pro"))) {
    TabBarSpacingPreview()
}

#Preview("胶囊间距 · Pro Max 440×956", traits: .previewDevice(PreviewDevice(rawValue: "iPhone 16 Pro Max"))) {
    TabBarSpacingPreview()
}
#endif

// MARK: - iOS 16 兼容回落（iPad 第9代 iPadOS 16.6.1；新系统保留原效果）

/// SF Symbol 运行时回落：iOS 17/18 才有的符号名在 iPadOS 16 上为空白。
/// 先查当前系统是否真有该符号，有则原样用，没有才换 iOS 16 等价名。
func sbSymbol(_ name: String) -> String { SBSymbolCompat.resolve(name) }

enum SBSymbolCompat {
    private static var cache: [String: String] = [:]
    private static let lock = NSLock()
    private static let fallback: [String: String] = [
        "pencil.and.list.clipboard": "list.bullet.rectangle",
        "books.vertical.fill": "book.fill",
        "books.vertical": "book.closed",
        "flask.fill": "testtube.2",
        "flask": "testtube.2",
        "cube.transparent.fill": "cube.fill",
        "text.book.closed.fill": "book.closed.fill",
        "text.book.closed": "book.closed",
        "rotate.3d.fill": "rotate.3d",
        "globe.asia.australia.fill": "globe",
        "list.bullet.rectangle.fill": "list.bullet.rectangle",
        "doc.text.magnifyingglass": "doc.text",
        "arrow.down.doc.fill": "arrow.down.doc",
        "checkmark.seal.fill": "checkmark.seal",
        "shippingbox.fill": "shippingbox",
    ]
    static func resolve(_ name: String) -> String {
        lock.lock(); defer { lock.unlock() }
        if let hit = cache[name] { return hit }
        let resolved = UIImage(systemName: name) != nil
            ? name : (fallback[name] ?? "questionmark.circle")
        cache[name] = resolved
        return resolved
    }
}

extension View {
    /// iOS 17 contentTransition(.numericText)；iOS 16 回落普通数字切换
    /// （既有弹簧计数动画仍在，仅少数字滚动过渡）。
    /// presentationCornerRadius 为 iOS 16.4 API；16.0–16.3 回落默认圆角
    /// （iPad 第9代 16.6.1 仍生效）。
    @ViewBuilder
    func sbPresentationCornerRadius(_ radius: CGFloat) -> some View {
        if #available(iOS 16.4, macOS 13.3, *) {
            self.presentationCornerRadius(radius)
        } else {
            self
        }
    }

    @ViewBuilder
    func sbNumericTransition(value: Double) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            self.contentTransition(.numericText(value: value))
        } else {
            self
        }
    }
}

extension Scene {
    /// Mac Catalyst 窗口默认尺寸（iOS 17/macOS 13 API）；
    /// iOS 16 回落系统默认，Mac（最低 macOS 15）仍生效。
    @SceneBuilder
    func sbWindowDefaults() -> some Scene {
        #if targetEnvironment(macCatalyst)
        if #available(macOS 13.0, *) {
            self.defaultSize(width: 1180, height: 820)
                .windowResizability(.contentMinSize)
        } else {
            self
        }
        #else
        self
        #endif
    }
}
