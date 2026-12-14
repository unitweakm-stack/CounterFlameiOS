import SwiftUI
import Kingfisher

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
                    .cfInputStyle()
                    .padding(.horizontal)

                List(filteredPlayers) { p in
                    Button { selectedCfId = p.cf_id } label: {
                        HStack(spacing: 10) {
                            Text(p.rank <= 3 ? ["🥇", "🥈", "🥉"][p.rank - 1] : "#\(p.rank)")
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(p.rank <= 3 ? CFTheme.gold : CFTheme.muted)
                                .frame(width: 34)
                            if let avaUrl = animeAvatarURL(cavaId: p.eq_cava, baseURL: APIClient.baseURL) {
                                KFImage(avaUrl)
                                    .placeholder { Color.gray.opacity(0.2) }
                                    .fade(duration: 0.2)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 34, height: 34)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(p.rank == 1 ? CFTheme.gold : CFTheme.ice.opacity(0.35), lineWidth: 1.5))
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 4) {
                                    Text(p.nickname).font(.subheadline.bold()).foregroundColor(.white)
                                    if p.is_vip == true { CFPillBadge(text: "👑 VIP", color: CFTheme.gold) }
                                }
                                Text("ID \(p.cf_id) • \(p.wins)W/\(p.losses)L (\(p.winRate)%)")
                                    .font(.caption2).foregroundColor(CFTheme.muted)
                            }
                            Spacer()
                            HStack(spacing: 8) {
                                FACEITLevelBadge(level: faceitLevel(for: p.elo), size: 28)
                                Text("\(p.elo)").font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundColor(CFTheme.accentWarm)
                            }
                        }
                    }
                    .listRowBackground(CFTheme.bgSurface.opacity(0.85))
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .refreshable { await api.loadFeed() }
            } else {
                List(api.feed?.teams ?? []) { tm in
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("[\(tm.tag)] \(tm.name)").font(.headline).foregroundColor(.white)
                            Text("👥 \(tm.members_count)/7 • \(tm.wins)W/\(tm.losses)L").font(.caption).foregroundColor(CFTheme.muted)
                        }
                        Spacer()
                        if api.isLoggedIn, let cap = tm.captain_cf_id, !cap.isEmpty, cap != api.meState?.player?.cf_id {
                            Button("⚔️ War") {
                                Task {
                                    let res = await api.callAction(["action": "send_duel", "targetCfId": cap, "mode": "5v5"])
                                    if res?.ok == true { api.showToast("⚔️ Clan War yuborildi!") }
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(CFTheme.accent)
                        }
                        Text("\(tm.elo) ELO").font(.subheadline.bold()).foregroundColor(CFTheme.accentWarm)
                    }
                    .listRowBackground(CFTheme.bgSurface.opacity(0.85))
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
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
    @State private var commentText = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                if let d = detail, let p = d.player {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(p.nickname).font(.title2.bold()).foregroundColor(.white)
                            Text("CounterFlame ID: \(p.cf_id) • #\(p.rank) • LVL \(p.level)")
                                .font(.caption).foregroundColor(.cyan)
                            if let bio = p.bio, !bio.isEmpty {
                                Text("💬 “\(bio)”").font(.caption.italic()).foregroundColor(.yellow)
                            }
                            if api.isLoggedIn {
                                HStack(spacing: 8) {
                                    Button("👍 \(d.social?.likes ?? 0)") {
                                        Task {
                                            await api.callAction(["action": "profile_vote", "targetCfId": p.cf_id, "vote": 1])
                                            detail = await api.fetchPlayerDetail(cfId: cfId)
                                        }
                                    }.buttonStyle(.borderedProminent).tint(.green)

                                    Button("👎 \(d.social?.dislikes ?? 0)") {
                                        Task {
                                            await api.callAction(["action": "profile_vote", "targetCfId": p.cf_id, "vote": -1])
                                            detail = await api.fetchPlayerDetail(cfId: cfId)
                                        }
                                    }.buttonStyle(.borderedProminent).tint(.red)

                                    if api.meState?.player?.cf_id != p.cf_id {
                                        Button("⚔️ Duel") {
                                            Task {
                                                let r = await api.callAction(["action": "send_duel", "targetCfId": p.cf_id, "mode": "1v1"])
                                                if r?.ok == true { api.showToast("⚔️ Duel yuborildi!") }
                                            }
                                        }.buttonStyle(.borderedProminent).tint(.orange)
                                    }
                                }
                                .padding(.top, 4)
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
                                .padding(10).background(Color.white.opacity(0.04)).cornerRadius(10)
                            }
                        }

                        if api.isLoggedIn {
                            HStack {
                                TextField("Komment yozing...", text: $commentText).textFieldStyle(.roundedBorder)
                                Button("📨") {
                                    let txt = commentText
                                    commentText = ""
                                    Task {
                                        await api.callAction(["action": "profile_comment", "targetCfId": p.cf_id, "text": txt])
                                        detail = await api.fetchPlayerDetail(cfId: cfId)
                                    }
                                }.buttonStyle(.borderedProminent)
                            }
                        }

                        if let cmts = d.social?.comments, !cmts.isEmpty {
                            ForEach(cmts) { c in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(c.author_nick).font(.caption.bold()).foregroundColor(.cyan)
                                    Text(c.body).font(.caption).foregroundColor(.white)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(8).background(Color.white.opacity(0.04)).cornerRadius(8)
                            }
                        }

                        if let rec = d.recent, !rec.isEmpty {
                            Text("🕓 Recent Matches").font(.headline).foregroundColor(.white)
                            ForEach(rec) { m in
                                HStack {
                                    Text(m.won ? "✅ WIN" : "❌ LOSS").font(.caption.bold()).foregroundColor(m.won ? .green : .red)
                                    Text("#F\(m.id) • \(m.mode) • \(m.map_name ?? "Map")").font(.caption).foregroundColor(.white)
                                    Spacer()
                                    Text("\(m.score_a):\(m.score_b) (\(m.won ? "+" : "-")\(m.elo_delta))")
                                        .font(.caption.bold()).foregroundColor(m.won ? .green : .red)
                                }
                                .padding(10).background(Color.white.opacity(0.04)).cornerRadius(10)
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
        .task { detail = await api.fetchPlayerDetail(cfId: cfId) }
    }

    private func statBox(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.caption2).foregroundColor(.gray)
            Text(value).font(.headline.bold()).foregroundColor(.white)
        }
        .frame(maxWidth: .infinity).padding(10).background(Color.white.opacity(0.05)).cornerRadius(10)
    }
}
