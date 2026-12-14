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
                List(tours) { t in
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
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .refreshable { await api.loadAll() }
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        VStack(spacing: 10) {
                            Text("⚖️ O'YINCHILARNI SOLISHTIRISH")
                                .font(.caption.bold())
                                .foregroundColor(CFTheme.accent)
                            HStack(spacing: 8) {
                                TextField("1-CF ID", text: $cmpIdA)
                                    .textFieldStyle(.roundedBorder)
                                    .keyboardType(.numberPad)
                                Text("VS")
                                    .font(.caption.bold())
                                    .foregroundColor(.orange)
                                TextField("2-CF ID", text: $cmpIdB)
                                    .textFieldStyle(.roundedBorder)
                                    .keyboardType(.numberPad)
                            }
                            Button {
                                let aId = cmpIdA.trimmingCharacters(in: .whitespacesAndNewlines)
                                let bId = cmpIdB.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard !aId.isEmpty, !bId.isEmpty else { return }
                                isComparing = true
                                Task {
                                    async let resA = api.fetchPlayerDetail(cfId: aId)
                                    async let resB = api.fetchPlayerDetail(cfId: bId)
                                    let (pa, pb) = await (resA, resB)
                                    cmpA = pa?.player
                                    cmpB = pb?.player
                                    isComparing = false
                                }
                            } label: {
                                if isComparing {
                                    ProgressView().frame(maxWidth: .infinity)
                                } else {
                                    Text("⚖️ Solishtirish").frame(maxWidth: .infinity)
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(CFTheme.accent)
                            .disabled(isComparing || cmpIdA.trimmingCharacters(in: .whitespaces).isEmpty || cmpIdB.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                        .cfGlassCard(accent: CFTheme.accent)

                        if let a = cmpA, let b = cmpB {
                            VStack(spacing: 10) {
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
                                let wrA = (a.wins + a.losses) > 0 ? Int(round(Double(a.wins) * 100.0 / Double(a.wins + a.losses))) : 0
                                let wrB = (b.wins + b.losses) > 0 ? Int(round(Double(b.wins) * 100.0 / Double(b.wins + b.losses))) : 0
                                compareRow("Winrate", valA: wrA, valB: wrB, suffix: "%")
                                compareRow("G'alaba", valA: a.wins, valB: b.wins, suffix: "W")
                                compareRow("Streak", valA: a.streak ?? 0, valB: b.streak ?? 0, suffix: "🔥")
                                compareRow("Trust", valA: a.trust_score ?? 100, valB: b.trust_score ?? 100, suffix: "%")
                            }
                            .cfGlassCard(accent: CFTheme.ice)
                        } else if !isComparing && (!cmpIdA.isEmpty || !cmpIdB.isEmpty) && (cmpA == nil || cmpB == nil) {
                            Text("Ikkala o'yinchi CF ID sini kiriting va Solishtirish tugmasini bosing")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.top, 12)
                        }
                    }
                    .padding()
                }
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
