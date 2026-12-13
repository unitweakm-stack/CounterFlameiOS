import Foundation
import SwiftUI

@MainActor
final class APIClient: ObservableObject {
    static let baseURL = "https://counterflame-faceit.ciroylicopildi.workers.dev"
    static let botPlayURL = URL(string: "https://t.me/faceitcounterflamebot?start=play")!

    @AppStorage("cf_ios_token") var sessionToken: String = ""
    @Published var feed: PublicFeedResponse?
    @Published var meState: WebAppStateResponse?
    @Published var isLoading = false
    @Published var toastMessage: String?

    var isLoggedIn: Bool {
        !sessionToken.isEmpty && (meState?.authenticated ?? false)
    }

    func showToast(_ msg: String) {
        toastMessage = msg
        Task {
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            if toastMessage == msg { toastMessage = nil }
        }
    }

    func loadAll() async {
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.loadFeed() }
            if !sessionToken.isEmpty {
                group.addTask { await self.loadMeState() }
            }
        }
    }

    func loadFeed() async {
        isLoading = true
        defer { isLoading = false }
        guard let url = URL(string: "\(Self.baseURL)/api/faceit") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            self.feed = try JSONDecoder().decode(PublicFeedResponse.self, from: data)
        } catch {}
    }

    func loadMeState() async {
        guard !sessionToken.isEmpty, let url = URL(string: "\(Self.baseURL)/api/webapp/state") else { return }
        var req = URLRequest(url: url)
        req.setValue("Bearer \(sessionToken)", forHTTPHeaderField: "Authorization")
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let decoded = try JSONDecoder().decode(WebAppStateResponse.self, from: data)
            self.meState = decoded
            if !decoded.authenticated {
                self.sessionToken = ""
            }
        } catch {}
    }

    func loginWithCode(_ code: String) async -> Bool {
        guard let url = URL(string: "\(Self.baseURL)/api/ios/login") else { return false }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["code": code])
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(IosLoginResponse.self, from: data)
            if res.ok, let tok = res.token {
                self.sessionToken = tok
                await self.loadMeState()
                showToast("✅ Xush kelibsiz, \(res.nickname ?? "Player")!")
                return true
            } else {
                showToast(res.error ?? "Kod xato")
                return false
            }
        } catch {
            showToast("Tarmoq xatosi")
            return false
        }
    }

    func logout() {
        sessionToken = ""
        meState = nil
    }

    @discardableResult
    func callAction(_ payload: [String: Any]) async -> ActionResponse? {
        guard !sessionToken.isEmpty, let url = URL(string: "\(Self.baseURL)/api/webapp/action") else {
            showToast("Avval Kabinetdan kiring!")
            return nil
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(sessionToken)", forHTTPHeaderField: "Authorization")
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(ActionResponse.self, from: data)
            if !res.ok, let err = res.error {
                showToast(err)
            } else {
                await loadMeState()
            }
            return res
        } catch {
            showToast("Tarmoq xatosi")
            return nil
        }
    }

    func searchPlayers(query: String) async -> [LeaderPlayer] {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        guard let url = URL(string: "\(Self.baseURL)/api/player?q=\(encoded)") else { return [] }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            return (try JSONDecoder().decode(PlayerSearchResponse.self, from: data)).players ?? []
        } catch {
            return []
        }
    }

    func fetchPlayerDetail(cfId: String) async -> PlayerDetailResponse? {
        let encoded = cfId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? cfId
        guard let url = URL(string: "\(Self.baseURL)/api/player?cf_id=\(encoded)") else { return nil }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            return try JSONDecoder().decode(PlayerDetailResponse.self, from: data)
        } catch {
            return nil
        }
    }
}
