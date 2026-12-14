import SwiftUI

@main
struct CounterFlameApp: App {
    @StateObject private var api = APIClient()
    @State private var lang: AppLang = .uz

    var body: some Scene {
        WindowGroup {
            ZStack(alignment: .top) {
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

                    ShopAndRulesView(api: api, lang: $lang)
                        .tabItem {
                            Label(lang == .ru ? "Магазин" : lang == .en ? "Shop" : "Do‘kon", systemImage: "cart.fill")
                        }

                    KabinetView(api: api, lang: $lang)
                        .tabItem {
                            Label(lang == .ru ? "Кабинет" : lang == .en ? "Profile" : "Kabinet", systemImage: "person.fill")
                        }

                    if api.isAuthorizedAdminDevice {
                        AdminView(api: api)
                            .tabItem {
                                Label("Admin", systemImage: "wrench.and.screwdriver.fill")
                            }
                    }
                }
                .tint(.orange)
                .preferredColorScheme(.dark)

                if let toast = api.toastMessage {
                    Text(toast)
                        .font(.caption.bold())
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.orange)
                        .foregroundColor(.white)
                        .cornerRadius(20)
                        .padding(.top, 8)
                }
            }
            .task {
                await api.loadAll()
                api.startAutoPolling()
            }
        }
    }
}
