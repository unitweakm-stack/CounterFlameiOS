import Foundation

@MainActor
final class APIClient: ObservableObject {
    static let baseURL = "https://counterflame-faceit.ciroylicopildi.workers.dev"
    static let botPlayURL = URL(string: "https://t.me/faceitcounterflamebot?start=play")!

    @Published var feed: PublicFeedResponse?
    @Published var isLoading = false
    @Published var errorMessage: String?

    func loadFeed() async {
        isLoading = true
        defer { isLoading = false }
        guard let url = URL(string: "\(Self.baseURL)/api/faceit") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(PublicFeedResponse.self, from: data)
            self.feed = decoded
            self.errorMessage = nil
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func searchPlayers(query: String) async -> [LeaderPlayer] {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        guard let url = URL(string: "\(Self.baseURL)/api/player?q=\(encoded)") else { return [] }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let res = try JSONDecoder().decode(PlayerSearchResponse.self, from: data)
            return res.players ?? []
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
