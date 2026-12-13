import SwiftUI

@main
struct CounterFlameApp: App {
    @StateObject private var api = APIClient()
    @State private var lang: AppLang = .uz

    var body: some Scene {
        WindowGroup {
            TabView {
                PlayAndVetoView(api: api, lang: $lang)
                    .tabItem {
                        Label(lang == .ru ? "Игра" : lang == .en ? "Play" : "O‘yin", systemImage: "gamecontroller.fill")
                    }

                LeaderboardView(api: api, lang: $lang)
                    .tabItem {
                        Label("Top-100", systemImage: "trophy.fill")
                    }

                FinderAndMatchesView(api: api, lang: $lang)
                    .tabItem {
                        Label(lang == .ru ? "Обзор" : lang == .en ? "Hub" : "Hub", systemImage: "magnifyingglass")
                    }

                ShopAndRulesView(lang: $lang)
                    .tabItem {
                        Label(lang == .ru ? "Магазин" : lang == .en ? "Shop" : "Do‘kon", systemImage: "cart.fill")
                    }
            }
            .tint(.orange)
            .preferredColorScheme(.dark)
            .task {
                await api.loadFeed()
            }
        }
    }
}
