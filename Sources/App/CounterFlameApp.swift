import SwiftUI

@main
struct CounterFlameApp: App {
    @StateObject private var api = APIClient()
    @State private var lang: AppLang = .uz

    init() {
        let tabApp = UITabBarAppearance()
        tabApp.configureWithOpaqueBackground()
        tabApp.backgroundColor = UIColor(red: 0.035, green: 0.055, blue: 0.114, alpha: 0.96)
        tabApp.shadowColor = UIColor(red: 0.49, green: 0.83, blue: 0.99, alpha: 0.18)
        UITabBar.appearance().standardAppearance = tabApp
        UITabBar.appearance().scrollEdgeAppearance = tabApp
    }

    var body: some Scene {
        WindowGroup {
            ZStack(alignment: .top) {
                CFTheme.background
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
                .tint(CFTheme.accent)
                .preferredColorScheme(.dark)

                if let toast = api.toastMessage {
                    HStack(spacing: 6) {
                        Image(systemName: "bolt.fill")
                            .foregroundColor(CFTheme.gold)
                        Text(toast)
                            .font(.caption.bold())
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(
                        Capsule()
                            .fill(LinearGradient(colors: [CFTheme.bgSurface2, CFTheme.bgSurface], startPoint: .leading, endPoint: .trailing))
                            .overlay(Capsule().stroke(CFTheme.accent.opacity(0.6), lineWidth: 1))
                    )
                    .shadow(color: CFTheme.accent.opacity(0.35), radius: 12, x: 0, y: 4)
                    .padding(.top, 10)
                    .transition(.move(edge: .top).combined(with: .opacity))
                } else if let m = api.meState?.activeMatch {
                    Button {
                        if let rc = m.roomCode, !rc.isEmpty {
                            UIPasteboard.general.string = rc
                            CFHaptics.notify(.success)
                            api.showToast("📋 RoomCode nusxalandi: \(rc)")
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Circle().fill(CFTheme.win).frame(width: 8, height: 8)
                            Text("⚔️ \(m.mode.uppercased()) • \(m.status.uppercased())")
                                .font(.caption2.bold())
                                .foregroundColor(.white)
                            if let rc = m.roomCode, !rc.isEmpty {
                                Text(rc)
                                    .font(.caption2.monospaced().bold())
                                    .foregroundColor(CFTheme.gold)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.black.opacity(0.85)).overlay(Capsule().stroke(CFTheme.accent.opacity(0.5), lineWidth: 1)))
                    }
                    .padding(.top, 4)
                } else if let q = api.meState?.inQueue {
                    HStack(spacing: 8) {
                        ProgressView().scaleEffect(0.7).tint(CFTheme.accent)
                        Text("🔍 \(q.mode.uppercased()) • \(q.cur)/\(q.need) • \(q.elapsed)s")
                            .font(.caption2.bold().monospacedDigit())
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.black.opacity(0.85)).overlay(Capsule().stroke(CFTheme.ice.opacity(0.5), lineWidth: 1)))
                    .padding(.top, 4)
                }
            }
            .task {
                await api.loadAll()
                api.startAutoPolling()
            }
            .onOpenURL { url in
                guard url.scheme == "counterflame",
                      let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
                      let tok = comps.queryItems?.first(where: { $0.name == "token" })?.value,
                      !tok.isEmpty else { return }
                api.sessionToken = tok
                Task {
                    await api.loadAll()
                    api.showToast("✅ Google orqali kirildi!")
                }
            }
        }
    }
}
