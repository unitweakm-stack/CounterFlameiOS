import SwiftUI

struct PlayAndVetoView: View {
    @ObservedObject var api: APIClient
    @Binding var lang: AppLang
    @Environment(\.openURL) private var openURL
    @State private var selectedMode = "5v5"
    @State private var demoBanned: [String] = []
    @State private var roomCodeInput = ""
    @State private var scoreAInput = ""
    @State private var scoreBInput = ""
    @State private var chatInput = ""
    @State private var lastAutoCopiedCode = ""

    private let pools: [String: [String]] = [
        "5v5": ["Dust2", "Mirage", "Inferno", "Vertigo"],
        "2v2": ["PoolDay", "AimMap", "AimRedline", "AwpLego2"],
        "1v1": ["AwpIndia", "AwpLego2", "AimMap", "AimRedline"]
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                headerBanner

                if let m = api.meState?.activeMatch {
                    liveMatchView(m)
                } else if let q = api.meState?.inQueue {
                    queueCard(q)
                } else {
                    matchmakingCards
                    demoVetoSection
                }
            }
            .padding()
        }
        .refreshable { await api.loadAll() }
    }

    private var headerBanner: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("FACEIT COUNTERFLAME")
                    .font(.title3.bold())
                    .foregroundColor(.white)
                Spacer()
                Picker("", selection: $lang) {
                    ForEach(AppLang.allCases) { l in Text(l.rawValue).tag(l) }
                }
                .pickerStyle(.segmented)
                .frame(width: 130)
            }
            Text("🟢 24/7 LIVE • \(api.feed?.totalPlayers ?? 0) PLAYERS • \(api.feed?.region ?? "RU")")
                .font(.caption)
                .foregroundColor(.cyan)
        }
        .padding(14)
        .background(Color.white.opacity(0.06))
        .cornerRadius(16)
    }

    private var matchmakingCards: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                modeCard(mode: "5v5", title: "5v5 Competitive", need: 10, color: .orange)
                modeCard(mode: "2v2", title: "2v2 Wingman", need: 4, color: .cyan)
                modeCard(mode: "1v1", title: "1v1 Duel", need: 2, color: .purple)
            }
            if api.isLoggedIn {
                Button {
                    Task {
                        let res = await api.callAction(["action": "queue_join", "mode": selectedMode])
                        if res?.ok == true { api.showToast("⚡ \(selectedMode) navbatga kirdingiz!") }
                    }
                } label: {
                    Text(lang == .ru ? "⚡ Начать поиск (\(selectedMode))" : lang == .en ? "⚡ Find Match (\(selectedMode))" : "⚡ O‘yin qidirish (\(selectedMode))")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing))
                        .foregroundColor(.white)
                        .cornerRadius(14)
                }
            } else {
                Link(destination: APIClient.botPlayURL) {
                    Text(lang == .ru ? "🔑 Войти через Kabinet или Telegram" : lang == .en ? "🔑 Sign in via Profile or Telegram" : "🔑 Kabinetdan kiring (/ios) yoki Bot")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing))
                        .foregroundColor(.white)
                        .cornerRadius(14)
                }
            }
        }
    }

    private func queueCard(_ q: QueueState) -> some View {
        VStack(spacing: 12) {
            Text("🔎 \(q.mode) MATCHMAKING")
                .font(.headline.bold())
                .foregroundColor(.cyan)
            Text("\(q.cur) / \(q.need) • ⏱ \(q.elapsed)s")
                .font(.title3.bold())
                .foregroundColor(.white)
            ProgressView().tint(.orange)
            Button(role: .destructive) {
                Task { await api.callAction(["action": "queue_leave"]) }
            } label: {
                Text("❌ Bekor qilish")
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity)
                    .padding(10)
                    .background(Color.red.opacity(0.25))
                    .cornerRadius(10)
            }
        }
        .padding()
        .background(Color.white.opacity(0.06))
        .cornerRadius(16)
    }

    private func liveMatchView(_ m: ActiveMatchState) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("⚔️ MATCH #F\(m.id) • \(m.mode)")
                    .font(.headline.bold())
                    .foregroundColor(.white)
                Spacer()
                Text(m.status.uppercased())
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.25))
                    .foregroundColor(.orange)
                    .cornerRadius(8)
            }

            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("🔵 TEAM A").font(.caption2.bold()).foregroundColor(.cyan)
                    ForEach(m.teamA) { p in
                        Text("\(p.nick) (\(p.elo))").font(.caption2).foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .trailing, spacing: 3) {
                    Text("🟠 TEAM B").font(.caption2.bold()).foregroundColor(.orange)
                    ForEach(m.teamB) { p in
                        Text("\(p.nick) (\(p.elo))").font(.caption2).foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(8).background(Color.white.opacity(0.04)).cornerRadius(10)

            if m.status == "ready_check" {
                Text("Ready: \(m.acceptedCount) / \(m.totalPlayers) • ⏱ \(m.secondsLeft)s")
                    .font(.subheadline)
                    .foregroundColor(.yellow)
                if !m.iAccepted {
                    Button {
                        Task { await api.callAction(["action": "match_accept", "matchId": m.id]) }
                    } label: {
                        Text("✅ TAYYORMAN (ACCEPT)")
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                } else {
                    Text("✅ Tasdiqladingiz, boshqalar kutilmoqda...").foregroundColor(.green)
                }
            }

            if m.status == "veto", let veto = m.veto {
                Text(veto.myTurn == true ? "🎯 SIZNING NAVBATINGIZ: Xarita ban qiling!" : "⏳ Raqib kapitan ban qilmoqda...")
                    .font(.subheadline.bold())
                    .foregroundColor(veto.myTurn == true ? .green : .gray)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(veto.pool, id: \.self) { map in
                        let isBanned = veto.banned.contains(map)
                        Button {
                            guard veto.myTurn == true, !isBanned else { return }
                            Task { await api.callAction(["action": "veto_ban", "matchId": m.id, "map": map]) }
                        } label: {
                            ZStack {
                                AsyncImage(url: URL(string: "\(APIClient.baseURL)/maps/\(map).jpg")) { img in
                                    img.resizable().scaledToFill()
                                } placeholder: { Color.blue.opacity(0.2) }
                                .frame(height: 95).clipped().opacity(isBanned ? 0.25 : 0.9)
                                Text(isBanned ? "❌ \(map)" : map)
                                    .font(.headline.bold())
                                    .foregroundColor(.white)
                                    .shadow(radius: 4)
                            }
                            .cornerRadius(10)
                        }
                    }
                }
            }

            if m.status == "lobby" {
                Text("🗺 Map: \(m.map_name ?? "—")").font(.headline).foregroundColor(.cyan)
                HStack {
                    Button("🏠 Men ochaman") {
                        Task { await api.callAction(["action": "claim_host", "matchId": m.id]) }
                    }.buttonStyle(.borderedProminent).tint(.cyan)
                    Button("🔄 Host almashtirish") {
                        Task { await api.callAction(["action": "pass_host", "matchId": m.id]) }
                    }.buttonStyle(.bordered)
                }
                if m.isHost || m.isCaptain {
                    HStack {
                        TextField("RoomCode (masalan: CF1234)", text: $roomCodeInput)
                            .textFieldStyle(.roundedBorder)
                        Button("🚀 Yuborish") {
                            Task {
                                await api.callAction(["action": "submit_roomcode", "matchId": m.id, "code": roomCodeInput])
                                roomCodeInput = ""
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }

            if m.status == "live" {
                HStack {
                    Text("🗺 \(m.map_name ?? "") • 🔑 \(m.room_code ?? "—")")
                        .font(.subheadline.bold())
                        .foregroundColor(.yellow)
                    Spacer()
                    if let rc = m.room_code, !rc.isEmpty {
                        Button("📋") { UIPasteboard.general.string = rc; api.showToast("📋 RoomCode nusxalandi!") }
                            .buttonStyle(.bordered)
                    }
                }
                if let rc = m.room_code, !rc.isEmpty {
                    Button("🚀 CounterFlame O‘yinni ochish") {
                        UIPasteboard.general.string = rc
                        api.showToast("🔑 RoomCode nusxalandi — CounterFlame ochilmoqda!")
                        if let u = URL(string: "counterflame://join?code=\(rc)") { openURL(u) }
                    }
                    .buttonStyle(.borderedProminent).tint(.green)
                    .onAppear {
                        if lastAutoCopiedCode != rc {
                            lastAutoCopiedCode = rc
                            UIPasteboard.general.string = rc
                            api.showToast("🔑 RoomCode nusxalandi: \(rc)")
                            if let u = URL(string: "counterflame://join?code=\(rc)") { openURL(u) }
                        }
                    }
                }
                if m.canSubmitResult {
                    HStack {
                        TextField("Team A", text: $scoreAInput).keyboardType(.numberPad).textFieldStyle(.roundedBorder)
                        Text(":").foregroundColor(.white)
                        TextField("Team B", text: $scoreBInput).keyboardType(.numberPad).textFieldStyle(.roundedBorder)
                        Button("✅ Yuborish") {
                            Task {
                                await api.callAction([
                                    "action": "submit_result",
                                    "matchId": m.id,
                                    "scoreA": Int(scoreAInput) ?? 0,
                                    "scoreB": Int(scoreBInput) ?? 0
                                ])
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                HStack {
                    if m.canDispute == true {
                        Button("⚖️ Dispute") {
                            Task { await api.callAction(["action": "open_dispute", "matchId": m.id]) }
                        }.buttonStyle(.borderedProminent).tint(.orange)
                    }
                    Button("🔄 Rehost") {
                        Task { await api.callAction(["action": "vote_rehost", "matchId": m.id]) }
                    }.buttonStyle(.bordered)
                }
            }

            if m.kickEligible == true {
                Text("👢 Vote-Kick (\(m.kickVotes ?? 0)/\(m.kickMin ?? 2))").font(.caption.bold()).foregroundColor(.red)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(m.teamA + m.teamB) { pl in
                            Button("Kick \(pl.nick)") {
                                Task { await api.callAction(["action": "kick_vote", "matchId": m.id, "targetCfId": pl.cfId]) }
                            }.font(.caption2).buttonStyle(.bordered).tint(.red)
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("💬 Lobby Chat").font(.caption.bold()).foregroundColor(.cyan)
                ForEach(m.chat ?? []) { c in
                    Text("\(c.sender_nick): \(c.message)").font(.caption2).foregroundColor(.white)
                }
                HStack {
                    TextField("Xabar yozing...", text: $chatInput).textFieldStyle(.roundedBorder)
                    Button("📨") {
                        let t = chatInput; chatInput = ""
                        Task { await api.callAction(["action": "send_chat", "matchId": m.id, "text": t]) }
                    }.buttonStyle(.borderedProminent)
                }
            }
            .padding(8).background(Color.white.opacity(0.04)).cornerRadius(10)
        }
        .padding(14)
        .background(Color.white.opacity(0.06))
        .cornerRadius(16)
    }

    private var demoVetoSection: some View {
        let maps = pools[selectedMode] ?? []
        let rem = maps.filter { !demoBanned.contains($0) }
        let pick = rem.count == 1 ? rem.first : nil
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("🗺 Map Veto (\(selectedMode))").font(.headline).foregroundColor(.white)
                Spacer()
                Button("🔄") { demoBanned.removeAll() }.foregroundColor(.cyan)
            }
            if let p = pick {
                Text("🎯 PICKED: \(p.uppercased())").font(.subheadline.bold()).foregroundColor(.green)
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(maps, id: \.self) { map in
                    let isB = demoBanned.contains(map)
                    Button {
                        if pick == nil, !isB { demoBanned.append(map) }
                    } label: {
                        ZStack {
                            AsyncImage(url: URL(string: "\(APIClient.baseURL)/maps/\(map).jpg")) { img in
                                img.resizable().scaledToFill()
                            } placeholder: { Color.blue.opacity(0.2) }
                            .frame(height: 95).clipped().opacity(isB ? 0.25 : 0.85)
                            Text(isB ? "BANNED" : map).font(.headline.bold()).foregroundColor(.white).shadow(radius: 4)
                        }
                        .cornerRadius(10)
                    }
                }
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.05))
        .cornerRadius(16)
    }

    private func modeCard(mode: String, title: String, need: Int, color: Color) -> some View {
        let count = api.feed?.queues[mode] ?? 0
        let active = selectedMode == mode
        return Button {
            selectedMode = mode
            demoBanned.removeAll()
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                Text(mode).font(.headline.bold()).foregroundColor(.white)
                Text(title).font(.caption2).foregroundColor(.gray).lineLimit(1)
                Text("\(count)/\(need)").font(.caption.bold()).foregroundColor(color)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(active ? color.opacity(0.22) : Color.white.opacity(0.05))
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(active ? color : Color.white.opacity(0.1), lineWidth: 1.5))
        }
    }
}
