import SwiftUI

struct LeaderboardView: View {
    @ObservedObject var api: APIClient
    @Binding var lang: AppLang
    @State private var showTeams = false
    @State private var filterText = ""
    @State private var selectedCfId: String?

    private var filteredPlayers: [LeaderPlayer] {
        let list = api.feed?.leaderboard ?? []
        let q = filterText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return list }
        return list.filter { $0.nickname.lowercased().contains(q) || $0.cf_id.contains(q) }
    }

    var body: some View {
        VStack(spacing: 10) {
            Picker("", selection: $showTeams) {
                Text(lang == .ru ? "👤 Топ-100" : lang == .en ? "👤 Top-100" : "👤 O‘yinchilar").tag(false)
                Text(lang == .ru ? "👥 Кланы" : lang == .en ? "👥 Clans" : "👥 Jamoalar").tag(true)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            if !showTeams {
                TextField(lang == .ru ? "🔍 Поиск по нику или ID..." : lang == .en ? "🔍 Filter by nick or ID..." : "🔍 Nick yoki ID qidirish...", text: $filterText)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal)

                List(filteredPlayers) { p in
                    Button {
                        selectedCfId = p.cf_id
                    } label: {
                        HStack(spacing: 10) {
                            Text(p.rank <= 3 ? ["🥇", "🥈", "🥉"][p.rank - 1] : "#\(p.rank)")
                                .font(.subheadline.bold())
                                .frame(width: 34)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 4) {
                                    Text(p.nickname)
                                        .font(.subheadline.bold())
                                        .foregroundColor(.white)
                                    if p.is_vip == true {
                                        Text("👑 VIP").font(.caption2.bold()).foregroundColor(.yellow)
                                    }
                                }
                                Text("ID \(p.cf_id) • \(p.wins)W/\(p.losses)L (\(p.winRate)%)")
                                    .font(.caption2)
                                    .foregroundColor(.gray)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("LVL \(faceitLevel(for: p.elo))")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.cyan.opacity(0.2))
                                    .foregroundColor(.cyan)
                                    .cornerRadius(6)
                                Text("\(p.elo) ELO")
                                    .font(.caption.bold())
                                    .foregroundColor(.orange)
                            }
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.04))
                }
                .listStyle(.plain)
                .refreshable { await api.loadFeed() }
            } else {
                List(api.feed?.teams ?? []) { tm in
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("[\(tm.tag)] \(tm.name)")
                                .font(.headline)
                                .foregroundColor(.white)
                            Text("👥 \(tm.members_count)/7 • \(tm.wins)W/\(tm.losses)L")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        Spacer()
                        Text("\(tm.elo) ELO")
                            .font(.subheadline.bold())
                            .foregroundColor(.orange)
                    }
                    .listRowBackground(Color.white.opacity(0.04))
                }
                .listStyle(.plain)
                .refreshable { await api.loadFeed() }
            }
        }
        .sheet(item: Binding(
            get: { selectedCfId.map { IdentifiableString(value: $0) } },
            set: { selectedCfId = $0?.value }
        )) { item in
            PlayerDetailSheet(api: api, cfId: item.value)
        }
    }
}

private struct IdentifiableString: Identifiable {
    let value: String
    var id: String { value }
}

struct PlayerDetailSheet: View {
    @ObservedObject var api: APIClient
    let cfId: String
    @State private var detail: PlayerDetailResponse?

    var body: some View {
        NavigationStack {
            ScrollView {
                if let d = detail, let p = d.player {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(p.nickname)
                                .font(.title2.bold())
                                .foregroundColor(.white)
                            Text("CounterFlame ID: \(p.cf_id) • #\(p.rank) • LVL \(p.level)")
                                .font(.caption)
                                .foregroundColor(.cyan)
                            if let bio = p.bio, !bio.isEmpty {
                                Text("💬 “\(bio)”")
                                    .font(.caption.italic())
                                    .foregroundColor(.yellow)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color.white.opacity(0.06))
                        .cornerRadius(14)

                        HStack(spacing: 10) {
                            statBox("ELO", "\(p.elo)")
                            statBox("W / L", "\(p.wins)/\(p.losses)")
                            statBox("TRUST", "\(p.trust_score)%")
                        }

                        if let maps = d.mapStats, !maps.isEmpty {
                            Text("🗺 Map Stats").font(.headline).foregroundColor(.white)
                            ForEach(maps) { ms in
                                HStack {
                                    Text(ms.map).font(.subheadline.bold()).foregroundColor(.white)
                                    Spacer()
                                    Text("\(ms.wr)% (\(ms.wins)W/\(ms.losses)L)").font(.caption).foregroundColor(.cyan)
                                }
                                .padding(10)
                                .background(Color.white.opacity(0.04))
                                .cornerRadius(10)
                            }
                        }

                        if let rec = d.recent, !rec.isEmpty {
                            Text("🕓 Recent Matches").font(.headline).foregroundColor(.white)
                            ForEach(rec) { m in
                                HStack {
                                    Text(m.won ? "✅ WIN" : "❌ LOSS")
                                        .font(.caption.bold())
                                        .foregroundColor(m.won ? .green : .red)
                                    Text("#F\(m.id) • \(m.mode) • \(m.map_name ?? "Map")")
                                        .font(.caption)
                                        .foregroundColor(.white)
                                    Spacer()
                                    Text("\(m.score_a):\(m.score_b) (\(m.won ? "+" : "-")\(m.elo_delta))")
                                        .font(.caption.bold())
                                        .foregroundColor(m.won ? .green : .red)
                                }
                                .padding(10)
                                .background(Color.white.opacity(0.04))
                                .cornerRadius(10)
                            }
                        }
                    }
                    .padding()
                } else {
                    ProgressView().padding(40)
                }
            }
            .background(Color(red: 0.02, green: 0.03, blue: 0.07))
            .navigationTitle("Player Profile")
            .navigationBarTitleDisplayMode(.inline)
        }
        .task {
            detail = await api.fetchPlayerDetail(cfId: cfId)
        }
    }

    private func statBox(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.caption2).foregroundColor(.gray)
            Text(value).font(.headline.bold()).foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .background(Color.white.opacity(0.05))
        .cornerRadius(10)
    }
}
