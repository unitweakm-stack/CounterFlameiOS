import SwiftUI

struct FinderAndMatchesView: View {
    @ObservedObject var api: APIClient
    @Binding var lang: AppLang
    @Environment(\.openURL) private var openURL
    @State private var tab = 0
    @State private var query = ""
    @State private var results: [LeaderPlayer] = []
    @State private var selectedCfId: String?
    @State private var cmpIdA = ""
    @State private var cmpIdB = ""
    @State private var cmpA: PlayerDetailResponse?
    @State private var cmpB: PlayerDetailResponse?
    @State private var isComparing = false

    var body: some View {
        VStack(spacing: 10) {
            Picker("", selection: $tab) {
                Text(lang == .ru ? "🔎 Поиск" : lang == .en ? "🔎 Search" : "🔎 Qidiruv").tag(0)
                Text(lang == .ru ? "⚔️ Матчи" : lang == .en ? "⚔️ Matches" : "⚔️ Matchlar").tag(1)
                Text(lang == .ru ? "🏆 Турниры" : lang == .en ? "🏆 Cups" : "🏆 Turnir").tag(2)
                Text(lang == .ru ? "⚖️ Сравн." : lang == .en ? "⚖️ Compare" : "⚖️ Solishtir").tag(3)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            if tab == 0 {
                HStack {
                    TextField(lang == .ru ? "Ник или ID..." : lang == .en ? "Nickname or ID..." : "Nick yoki ID...", text: $query)
                        .cfInputStyle()
                    Button("🔍") {
                        Task { results = await api.searchPlayers(query: query) }
                    }
                    .buttonStyle(CFPrimaryButtonStyle())
                }
                .padding(.horizontal)

                List(results) { p in
                    Button { selectedCfId = p.cf_id } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.nickname).font(.headline).foregroundColor(.white)
                                Text("ID \(p.cf_id) • \(p.wins)W/\(p.losses)L").font(.caption).foregroundColor(CFTheme.muted)
                            }
                            Spacer()
                            CFPillBadge(text: "\(p.elo) ELO", color: CFTheme.accentWarm)
                        }
                    }
                    .listRowBackground(CFTheme.bgSurface.opacity(0.85))
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .task {
                    if results.isEmpty { results = await api.searchPlayers(query: "") }
                }
            } else if tab == 1 {
                List(api.feed?.matches ?? []) { m in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("#F\(m.id) • \(m.mode) • \(m.map_name ?? "Map Veto")")
                                .font(.caption.bold()).foregroundColor(CFTheme.ice)
                            Spacer()
                            CFPillBadge(text: m.status.uppercased(), color: m.status == "finished" ? CFTheme.win : CFTheme.accent)
                        }
                        HStack {
                            Text("🔵 \(m.cap_a)").font(.subheadline.bold()).foregroundColor(.white)
                            Spacer()
                            Text("\(m.score_a) : \(m.score_b)").font(.system(size: 16, weight: .bold, design: .monospaced)).foregroundColor(CFTheme.gold)
                            Spacer()
                            Text("\(m.cap_b) 🟠").font(.subheadline.bold()).foregroundColor(.white)
                        }
                    }
                    .listRowBackground(CFTheme.bgSurface.opacity(0.85))
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .refreshable { await api.loadFeed() }
            } else if tab == 2 {
                let tours = api.meState?.tournaments ?? api.feed?.tournaments ?? []
                List {
                    Section {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(lang.tr("⚙️ CounterFlame 1.5 — Turnir Qoidalari", "⚙️ CounterFlame 1.5 — Турнирные правила", "⚙️ CounterFlame 1.5 — Tournament Rules"))
                                .font(.subheadline.bold())
                                .foregroundColor(CFTheme.ice)
                            Text(lang.tr(
                                "🏟 Private Room → TOURNAMENT • 👁 Tournament Spectator • 🗺 Premier Draft & Overtime • 🛡 Anti-Cheat ELO Rollback",
                                "🏟 Private Room → TOURNAMENT • 👁 Режим Spectator • 🗺 Premier Draft & Overtime • 🛡 Anti-Cheat ELO Rollback",
                                "🏟 Private Room → TOURNAMENT • 👁 Tournament Spectator • 🗺 Premier Draft & Overtime • 🛡 Anti-Cheat ELO Rollback"
                            ))
                            .font(.caption)
                            .foregroundColor(CFTheme.muted)
                        }
                        .padding(.vertical, 4)
                        .listRowBackground(CFTheme.bgSurface.opacity(0.65))
                    }
                    ForEach(tours) { t in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("🏆 \(t.title)").font(.headline).foregroundColor(.white)
                            Spacer()
                            CFPillBadge(text: t.status.uppercased(), color: CFTheme.win)
                        }
                        Text("🎮 \(t.mode) • 🎁 \(t.prize)").font(.caption.bold()).foregroundColor(CFTheme.gold)
                        ProgressView(value: Double(t.reg_count ?? 0), total: Double(max(1, t.max_players))).tint(CFTheme.accent)
                        if let rc = t.room_code, !rc.isEmpty {
                            HStack {
                                Text("🔑 Room: \(rc)").font(.caption.bold()).foregroundColor(CFTheme.gold)
                                Spacer()
                                Button("🚀 CounterFlame’ga kirish") {
                                    UIPasteboard.general.string = rc
                                    api.showToast("🔑 Kod nusxalandi: \(rc)")
                                    if let u = URL(string: "counterflame://join?code=\(rc)") { openURL(u) }
                                }
                                .buttonStyle(.borderedProminent).tint(.green)
                            }
                        }
                        HStack {
                            Text("👥 \(t.reg_count ?? 0)/\(t.max_players) • 🕒 \(t.start_text)")
                                .font(.caption2).foregroundColor(CFTheme.muted)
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
                    .listRowBackground(CFTheme.bgSurface.opacity(0.85))
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .refreshable { await api.loadAll() }
            } else {
                compareTabView
            }
        }
        .sheet(item: Binding(
            get: { selectedCfId.map { IdentifiableFinderId(value: $0) } },
            set: { selectedCfId = $0?.value }
        )) { item in
            PlayerDetailSheet(api: api, cfId: item.value)
        }
    }

    private var compareTabView: some View {
        ScrollView {
            VStack(spacing: 12) {
                VStack(spacing: 10) {
                    Text(lang.tr("⚖️ O'YINCHILARNI SOLISHTIRISH", "⚖️ СРАВНЕНИЕ ИГРОКОВ", "⚖️ COMPARE PLAYERS"))
                        .font(.caption.bold())
                        .foregroundColor(CFTheme.accent)
                    HStack(spacing: 8) {
                        TextField(lang.tr("1-CF ID", "1-й CF ID", "1st CF ID"), text: $cmpIdA)
                            .textFieldStyle(.roundedBorder)
                            .keyboardType(.numberPad)
                        Text("VS")
                            .font(.caption.bold())
                            .foregroundColor(.orange)
                        TextField(lang.tr("2-CF ID", "2-й CF ID", "2nd CF ID"), text: $cmpIdB)
                            .textFieldStyle(.roundedBorder)
                            .keyboardType(.numberPad)
                    }
                    Button {
                        runCompare()
                    } label: {
                        if isComparing {
                            ProgressView().frame(maxWidth: .infinity)
                        } else {
                            Text(lang.tr("⚖️ Solishtirish", "⚖️ Сравнить", "⚖️ Compare")).frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(CFTheme.accent)
                    .disabled(isComparing || cmpIdA.trimmingCharacters(in: .whitespaces).isEmpty || cmpIdB.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .cfGlassCard(accent: CFTheme.accent)

                if let a = cmpA?.player, let b = cmpB?.player {
                    compareCard(a: a, b: b)
                } else if !isComparing && (!cmpIdA.isEmpty || !cmpIdB.isEmpty) && (cmpA == nil || cmpB == nil) {
                    Text(lang.tr("Ikkala o'yinchi CF ID sini kiriting va Solishtirish tugmasini bosing", "Введите оба CF ID и нажмите Сравнить", "Enter both CF IDs and tap Compare"))
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.top, 12)
                }
            }
            .padding()
        }
    }

    private func runCompare() {
        let aId = cmpIdA.trimmingCharacters(in: .whitespacesAndNewlines)
        let bId = cmpIdB.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !aId.isEmpty, !bId.isEmpty else { return }
        isComparing = true
        Task {
            async let resA = api.fetchPlayerDetail(cfId: aId)
            async let resB = api.fetchPlayerDetail(cfId: bId)
            let (pa, pb) = await (resA, resB)
            cmpA = pa
            cmpB = pb
            isComparing = false
        }
    }

    private func compareCard(a: PlayerDetail, b: PlayerDetail) -> some View {
        let totA = a.wins + a.losses
        let totB = b.wins + b.losses
        let wrA = totA > 0 ? Int(round(Double(a.wins) * 100.0 / Double(totA))) : 0
        let wrB = totB > 0 ? Int(round(Double(b.wins) * 100.0 / Double(totB))) : 0
        return VStack(spacing: 10) {
            HStack(alignment: .top) {
                VStack(spacing: 4) {
                    FACEITLevelBadge(level: faceitLevel(for: a.elo), size: 38)
                    Text(a.nickname).font(.subheadline.bold()).foregroundColor(.white).lineLimit(1)
                    Text("ID \(a.cf_id)").font(.caption2.monospaced()).foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                Text("VS").font(.headline.bold()).foregroundColor(.orange).padding(.top, 14)
                VStack(spacing: 4) {
                    FACEITLevelBadge(level: faceitLevel(for: b.elo), size: 38)
                    Text(b.nickname).font(.subheadline.bold()).foregroundColor(.white).lineLimit(1)
                    Text("ID \(b.cf_id)").font(.caption2.monospaced()).foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
            Divider()
            compareRow("ELO", valA: a.elo, valB: b.elo, suffix: "")
            compareRow(lang.tr("Winrate", "Винрейт", "Winrate"), valA: wrA, valB: wrB, suffix: "%")
            compareRow(lang.tr("G'alaba", "Победы", "Wins"), valA: a.wins, valB: b.wins, suffix: "W")
            compareRow(lang.tr("Streak", "Стрик", "Streak"), valA: a.streak, valB: b.streak, suffix: "🔥")
            compareRow("Trust", valA: a.trust_score ?? 100, valB: b.trust_score ?? 100, suffix: "%")
        }
        .cfGlassCard(accent: CFTheme.ice)
    }
}

private struct IdentifiableFinderId: Identifiable {
    let value: String
    var id: String { value }
}

private func compareRow(_ title: String, valA: Int, valB: Int, suffix: String) -> some View {
    HStack {
        Text("\(valA)\(suffix)")
            .font(.subheadline.bold().monospacedDigit())
            .foregroundColor(valA > valB ? CFTheme.win : (valA == valB ? .white : .secondary))
            .frame(maxWidth: .infinity, alignment: .leading)
        Text(title)
            .font(.caption.bold())
            .foregroundColor(.secondary)
        Text("\(valB)\(suffix)")
            .font(.subheadline.bold().monospacedDigit())
            .foregroundColor(valB > valA ? CFTheme.win : (valA == valB ? .white : .secondary))
            .frame(maxWidth: .infinity, alignment: .trailing)
    }
}
