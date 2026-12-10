// StudyBot v9 — App 入口、开屏、底部 Tab
// 规范：系统原生 TabView + toolbar 材质（Liquid Glass 风格，iOS 18 用 ultraThinMaterial；
// 降低透明度开启时改用 regularMaterial）；safeArea 全靠系统；动效只用 transform/opacity 弹簧动画。

import SwiftUI

@main
struct StudyBotApp: App {
    @StateObject private var store = DataStore()
    @StateObject private var favorites = FavoritesStore()
    @StateObject private var downloads = DownloadManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(favorites)
                .environmentObject(downloads)
        }
    }
}

struct RootView: View {
    @State private var showSplash = true
    @State private var logoScale: CGFloat = 0.7
    @State private var logoOpacity: Double = 0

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
            // Logo 缩放淡入约 1.0s，再平滑过渡进首页；冷启动首帧只许是开屏。
            withAnimation(.spring(response: 0.9, dampingFraction: 0.75)) {
                logoScale = 1.0
                logoOpacity = 1.0
            }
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
            Color.blue.opacity(0.12).ignoresSafeArea()
            VStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(Color.blue)
                        .frame(width: 96, height: 96)
                    Text("S")
                        .font(.system(size: 52, weight: .bold))
                        .foregroundStyle(.white)
                }
                Text("StudyBot")
                    .font(.system(size: 34, weight: .bold))
                Text("新高考复习助手")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .scaleEffect(scale)
            .opacity(opacity)
        }
    }
}

enum MainTab: Hashable {
    case home, exercises, textbooks, search, profile
}

struct ContentView: View {
    @State private var selection: MainTab = .home
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        TabView(selection: $selection) {
            HomeView()
                .tabItem { Label("首页", systemImage: "house.fill") }
                .tag(MainTab.home)
            ExercisesView()
                .tabItem { Label("习题", systemImage: "pencil.and.list.clipboard") }
                .tag(MainTab.exercises)
            TextbookView()
                .tabItem { Label("教材", systemImage: "books.vertical.fill") }
                .tag(MainTab.textbooks)
            SearchView()
                .tabItem { Label("搜索", systemImage: "magnifyingglass") }
                .tag(MainTab.search)
            ProfileView()
                .tabItem { Label("我的", systemImage: "person.fill") }
                .tag(MainTab.profile)
        }
        .tint(.blue)
        .toolbarBackground(reduceTransparency ? Material.regularMaterial : Material.ultraThinMaterial, for: .tabBar)
        .toolbarBackgroundVisibility(.visible, for: .tabBar)
    }
}

// MARK: - 通用小组件

struct SectionHeader: View {
    var title: String
    var body: some View {
        Text(title)
            .font(.headline)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 8)
    }
}

struct EmptyStateView: View {
    var text: String
    var systemImage: String = "tray"
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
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
        let text = String(rest[rest.index(after: gt)..<end.lowerBound])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty { out.append(text) }
        rest = String(rest[end.upperBound...])
    }
    return out
}
