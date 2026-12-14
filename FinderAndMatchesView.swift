import SwiftUI

struct FinderAndMatchesView: View {
    @ObservedObject var api: APIClient
    @Binding var lang: AppLang
    @State private var tab = 0
    @State private var query = ""
    @State private var results: [LeaderPlayer] = []
    @State private var selectedCfId: String?

    var body: some View {
        VStack(spacing: 10) {
            Picker("", selection: $tab) {
                Text(lang == .ru ? "🔎 Поиск" : lang == .en ? "🔎 Search" : "🔎 Qidiruv").tag(0)
                Text(lang == .ru ? "⚔️ Матчи" : lang == .en ? "⚔️ Matches" : "⚔️ Matchlar").tag(1)
                Text(lang == .ru ? "🏆 Турниры" : lang == .en ? "🏆 Cups" : "🏆 Turnir").tag(2)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            if tab == 0 {
                HStack {
                    TextField(lang == .ru ? "Ник или ID..." : lang == .en ? "Nickname or ID..." : "Nick yoki ID...", text: $query)
                        .textFieldStyle(.roundedBorder)
                    Button("🔍") {
                        Task { results = await api.searchPlayers(query: query) }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal)

                List(results) { p in
                    Button { selectedCfId = p.cf_id } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(p.nickname).font(.headline).foregroundColor(.white)
                                Text("ID \(p.cf_id) • \(p.wins)W/\(p.losses)L").font(.caption).foregroundColor(.gray)
                            }
                            Spacer()
                            Text("\(p.elo) ELO").font(.subheadline.bold()).foregroundColor(.orange)
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.04))
                }
                .listStyle(.plain)
                .task {
                    if results.isEmpty { results = await api.searchPlayers(query: "") }
                }
            } else if tab == 1 {
                List(api.feed?.matches ?? []) { m in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("#F\(m.id) • \(m.mode) • \(m.map_name ?? "Map Veto")")
                                .font(.caption.bold()).foregroundColor(.cyan)
                            Spacer()
                            Text(m.status.uppercased())
                                .font(.caption2.bold())
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(m.status == "finished" ? Color.green.opacity(0.25) : Color.orange.opacity(0.25))
                                .foregroundColor(m.status == "finished" ? .green : .orange)
                                .cornerRadius(6)
                        }
                        HStack {
                            Text("🔵 \(m.cap_a)").font(.subheadline.bold()).foregroundColor(.white)
                            Spacer()
                            Text("\(m.score_a) : \(m.score_b)").font(.headline.bold()).foregroundColor(.yellow)
                            Spacer()
                            Text("\(m.cap_b) 🟠").font(.subheadline.bold()).foregroundColor(.white)
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.04))
                }
                .listStyle(.plain)
                .refreshable { await api.loadFeed() }
            } else {
                let tours = api.meState?.tournaments ?? api.feed?.tournaments ?? []
                List(tours) { t in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("🏆 \(t.title)").font(.headline).foregroundColor(.white)
                            Spacer()
                            Text(t.status.uppercased()).font(.caption2.bold()).padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Color.green.opacity(0.25)).foregroundColor(.green).cornerRadius(6)
                        }
                        Text("🎮 \(t.mode) • 🎁 \(t.prize)").font(.caption.bold()).foregroundColor(.yellow)
                        ProgressView(value: Double(t.reg_count ?? 0), total: Double(max(1, t.max_players))).tint(.orange)
                        HStack {
                            Text("👥 \(t.reg_count ?? 0)/\(t.max_players) • 🕒 \(t.start_text)")
                                .font(.caption2).foregroundColor(.gray)
                            Spacer()
                            if api.isLoggedIn && t.status == "open" {
                                Button(t.joined == true ? "❌ Chiqish" : "⚡ Qatnashish") {
                                    Task {
                                        await api.callAction(["action": t.joined == true ? "tour_leave" : "tour_join", "tourId": t.id])
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(t.joined == true ? .red : .orange)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(Color.white.opacity(0.05))
                }
                .listStyle(.plain)
                .refreshable { await api.loadAll() }
            }
        }
        .sheet(item: Binding(
            get: { selectedCfId.map { IdentifiableFinderId(value: $0) } },
            set: { selectedCfId = $0?.value }
        )) { item in
            PlayerDetailSheet(api: api, cfId: item.value)
        }
    }
}

private struct IdentifiableFinderId: Identifiable {
    let value: String
    var id: String { value }
}
