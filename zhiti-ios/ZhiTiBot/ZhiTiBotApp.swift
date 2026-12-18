import SwiftUI

@main
struct ZhiTiBotApp: App {
    @StateObject var store = Store()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(store)
                .preferredColorScheme(store.appearance.scheme)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    let tabs = [("首页", "house.fill"), ("搜索", "magnifyingglass"), ("试卷库", "books.vertical.fill"), ("收藏", "star.fill"), ("我的", "person.fill")]
    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch store.tab {
                case 0: HomeView()
                case 1: SearchView()
                case 2: PapersView()
                case 3: FavoritesView()
                default: MineView()
                }
            }
            // 液态玻璃 Tab（数境同款 spring 动画）
            HStack(spacing: 4) {
                ForEach(tabs.indices, id: \.self) { i in
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { store.tab = i }
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: tabs[i].1).font(.system(size: 19))
                                .scaleEffect(store.tab == i ? 1.12 : 1)
                            Text(tabs[i].0).font(.caption2).fontWeight(store.tab == i ? .bold : .regular)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .background {
                            if store.tab == i {
                                Capsule().fill(Color.blue.opacity(0.16))
                                    .matchedGeometryEffect(id: "tabpill", in: ns)
                            }
                        }
                        .foregroundColor(store.tab == i ? .blue : .secondary)
                    }.buttonStyle(.plain)
                }
            }
            .padding(6)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Color.primary.opacity(0.08)))
            .shadow(color: .black.opacity(0.12), radius: 16, y: 6)
            .padding(.horizontal, 16).padding(.bottom, 10)
            if !store.toast.isEmpty {
                Text(store.toast).font(.subheadline).fontWeight(.semibold)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Capsule().fill(Color.black.opacity(0.82))).foregroundColor(.white)
                    .padding(.bottom, 86)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { withAnimation { store.toast = "" } } }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: store.toast)
    }
    @Namespace var ns
}
