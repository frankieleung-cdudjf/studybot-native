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

    /// 内容区底部必须留出的高度 = 胶囊高 + 与屏底间距 + 底部安全区 + 呼吸余量。
    /// 各页面通过 .floatingTabClearance() 引用，绝不写死固定像素。
    static var tabBarClearance: CGFloat {
        tabBarHeight + 10 + bottomSafeInset + 12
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
        case .proMax: label = "Pro Max 大屏"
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
