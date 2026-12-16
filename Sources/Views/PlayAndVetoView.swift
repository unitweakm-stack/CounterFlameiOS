import SwiftUI
import Kingfisher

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
    @State private var showNotifSheet = false
    @State private var partyCodeInput = ""

    private let pools: [String: [String]] = [
        "5v5": ["Dust2", "Mirage", "Inferno", "Vertigo", "Anubis", "Cobble"],
        "2v2": ["PoolDay", "AimMap", "AimRedline", "AwpLego2", "CS2Aim"],
        "1v1": ["AwpIndia", "AwpLego2", "AimMap", "AimRedline", "CS2Aim"]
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
                    partyLobbyCard
                    demoVetoSection
                }
            }
            .padding()
        }
        .refreshable { await api.loadAll() }
        .sheet(isPresented: $showNotifSheet) {
            notificationCenterSheet
        }
        .overlay {
            if let m = api.meState?.activeMatch, m.status == "ready_check", !m.iAccepted {
                readyCheckOverlay(m)
            }
        }
    }

    private var headerBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                if let p = api.meState?.player {
                    FACEITLevelBadge(level: faceitLevel(for: p.elo), size: 38)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("COUNTERFLAME")
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                        .foregroundColor(CFTheme.accent)
                    Text("FACEIT ARENA")
                        .font(.title3.bold())
                        .foregroundColor(.white)
                }
                Spacer()
                notificationBellButton
                Picker("", selection: $lang) {
                    ForEach(AppLang.allCases) { l in Text(l.rawValue).tag(l) }
                }
                .pickerStyle(.segmented)
                .frame(width: 130)
            }
            if let p = api.meState?.player {
                FACEITEloProgressBar(elo: p.elo)
            }
            HStack(spacing: 6) {
                CFPillBadge(text: "● 24/7 LIVE", color: CFTheme.win)
                CFPillBadge(text: "\(api.feed?.totalPlayers ?? 0) PLAYERS", color: CFTheme.ice)
                CFPillBadge(text: api.feed?.region ?? "RU", color: CFTheme.gold)
            }
        }
        .cfGlassCard(accent: CFTheme.accent)
    }

    private var partyLobbyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(lang.tr("👥 PARTY LOBBY (DO‘STLAR BILAN)", "👥 ПАТИ-ЛОББИ (С ДРУЗЬЯМИ)", "👥 PARTY LOBBY (WITH FRIENDS)"))
                    .font(.caption.bold())
                    .foregroundColor(CFTheme.ice)
                Spacer()
                if let party = api.meState?.myParty {
                    CFPillBadge(text: "\(lang.tr("KOD", "КОД", "CODE")): \(party.code)", color: CFTheme.gold)
                }
            }
            if let party = api.meState?.myParty {
                ForEach(party.members) { mb in
                    HStack {
                        Text(mb.nick).font(.subheadline.bold()).foregroundColor(.white)
                        Text("ID \(mb.cfId)").font(.caption2.monospaced()).foregroundColor(.secondary)
                        Spacer()
                        Text("\(mb.elo) ELO").font(.caption.bold()).foregroundColor(CFTheme.accentWarm)
                    }
                }
                HStack(spacing: 8) {
                    Button(lang.tr("📋 Kodni nusxalash", "📋 Копировать код", "📋 Copy Code")) {
                        UIPasteboard.general.string = party.code
                        CFHaptics.notify(.success)
                        api.showToast("📋 \(party.code)")
                    }.buttonStyle(.bordered).tint(CFTheme.ice)
                    Spacer()
                    Button(lang.tr("🚪 Chiqish", "🚪 Выйти", "🚪 Leave")) {
                        Task { await api.callAction(["action": "party_leave"]) }
                    }.buttonStyle(.bordered).tint(.red)
                }
            } else if api.isLoggedIn {
                HStack(spacing: 8) {
                    Button(lang.tr("➕ Party yaratish", "➕ Создать пати", "➕ Create Party")) {
                        Task { await api.callAction(["action": "party_create"]) }
                    }.buttonStyle(.borderedProminent).tint(CFTheme.ice)
                    TextField(lang.tr("Party kodi", "Код пати", "Party code"), text: $partyCodeInput)
                        .textFieldStyle(.roundedBorder)
                    Button(lang.tr("Kirish", "Войти", "Join")) {
                        let c = partyCodeInput.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                        guard !c.isEmpty else { return }
                        Task {
                            await api.callAction(["action": "party_join", "code": c])
                            partyCodeInput = ""
                        }
                    }.buttonStyle(.bordered).tint(CFTheme.accent)
                }
            } else {
                Text(lang.tr("Party ochish uchun Kabinetdan hisobingizga kiring.", "Войдите в Кабинет, чтобы создать пати.", "Sign in from Profile to create a party."))
                    .font(.caption).foregroundColor(.secondary)
            }
        }
        .cfGlassCard(accent: CFTheme.ice)
    }

    private func readyCheckOverlay(_ m: ActiveMatchState) -> some View {
        ZStack {
            Color.black.opacity(0.88).ignoresSafeArea()
            VStack(spacing: 18) {
                Text("⚡ MATCH FOUND!")
                    .font(.largeTitle.weight(.black))
                    .foregroundColor(CFTheme.accent)
                Text("\(m.mode.uppercased()) • #F\(m.id)")
                    .font(.headline.monospaced())
                    .foregroundColor(.white)
                HStack(spacing: 6) {
                    ForEach(0..<max(1, m.totalPlayers), id: \.self) { idx in
                        Circle()
                            .fill(idx < m.acceptedCount ? CFTheme.win : Color.white.opacity(0.2))
                            .frame(width: 14, height: 14)
                    }
                }
                Text("\(m.acceptedCount) / \(m.totalPlayers) \(lang.tr("tayyor", "готовы", "ready"))")
                    .font(.subheadline.bold())
                    .foregroundColor(CFTheme.ice)
                Button {
                    CFHaptics.notify(.success)
                    Task { await api.callAction(["action": "match_accept", "matchId": m.id]) }
                } label: {
                    Text(lang.tr("✅ TAYYORMAN (ACCEPT)", "✅ ПРИНЯТЬ (ACCEPT)", "✅ ACCEPT MATCH"))
                        .font(.headline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                }
                .buttonStyle(.borderedProminent)
                .tint(CFTheme.win)
                .padding(.horizontal, 28)
            }
            .padding(24)
            .background(CFTheme.bgSurface)
            .cornerRadius(24)
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(CFTheme.accent, lineWidth: 2))
            .padding(20)
        }
    }

    private var unreadNotifCount: Int {
        let reqs = api.meState?.friendRequests?.count ?? 0
        let duels = api.meState?.duels?.filter { $0.incoming }.count ?? 0
        let tours = api.meState?.tournaments?.filter { ($0.joined == true) && !($0.room_code ?? "").isEmpty }.count ?? 0
        return reqs + duels + tours
    }

    private var notificationBellButton: some View {
        let count = unreadNotifCount
        return Button {
            showNotifSheet = true
        } label: {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "bell.fill")
                    .font(.subheadline)
                    .foregroundColor(count > 0 ? .orange : .secondary)
                    .padding(7)
                    .background(Color.white.opacity(0.08))
                    .clipShape(Circle())
                if count > 0 {
                    Text("\(count)")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                        .padding(3)
                        .background(Color.red)
                        .clipShape(Circle())
                        .offset(x: 3, y: -3)
                }
            }
        }
    }

    private var notificationCenterSheet: some View {
        NavigationStack {
            List {
                let reqs = api.meState?.friendRequests ?? []
                if !reqs.isEmpty {
                    Section("\(lang.tr("👥 Do'stlik so'rovlari", "👥 Запросы в друзья", "👥 Friend Requests")) (\(reqs.count))") {
                        ForEach(reqs) { r in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(r.nickname).font(.subheadline.bold())
                                    Text("ID \(r.cf_id) • \(r.elo) ELO").font(.caption).foregroundColor(.secondary)
                                }
                                Spacer()
                                Button("✅") {
                                    Task { await api.callAction(["action": "friend_accept", "cfId": r.cf_id]) }
                                }.buttonStyle(.borderedProminent).tint(.green)
                            }
                        }
                    }
                }

                let duels = api.meState?.duels?.filter { $0.incoming } ?? []
                if !duels.isEmpty {
                    Section("\(lang.tr("⚔️ Kiruvchi Duellar", "⚔️ Входящие дуэли", "⚔️ Incoming Duels")) (\(duels.count))") {
                        ForEach(duels) { d in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text("\(d.opponent_nick) (\(d.mode))").font(.subheadline.bold())
                                    Text("\(d.opponent_elo) ELO").font(.caption).foregroundColor(.secondary)
                                }
                                Spacer()
                                Button(lang.tr("Qabul", "Принять", "Accept")) {
                                    Task { await api.callAction(["action": "duel_accept", "duelId": d.id]) }
                                }.buttonStyle(.borderedProminent).tint(.orange)
                            }
                        }
                    }
                }

                let tours = api.meState?.tournaments?.filter { ($0.joined == true) && !($0.room_code ?? "").isEmpty } ?? []
                if !tours.isEmpty {
                    Section(lang.tr("🏆 Turnir Room Kodlari", "🏆 Коды комнат турниров", "🏆 Tournament Room Codes")) {
                        ForEach(tours) { t in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(t.title).font(.subheadline.bold())
                                Text("Room Code: \(t.room_code ?? "—")")
                                    .font(.caption.monospaced().bold())
                                    .foregroundColor(.green)
                            }
                        }
                    }
                }

                if reqs.isEmpty && duels.isEmpty && tours.isEmpty {
                    Text(lang.tr("🔔 Hozircha yangi bildirishnomalar yo'q", "🔔 Новых уведомлений пока нет", "🔔 No new notifications yet"))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle(lang.tr("🔔 Bildirishnomalar", "🔔 Уведомления", "🔔 Notifications"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(lang.tr("Yopish", "Закрыть", "Close")) { showNotifSheet = false }
                }
            }
        }
    }

    private var matchmakingCards: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                modeCard(mode: "5v5", title: "Competitive", need: 10, color: CFTheme.accent)
                modeCard(mode: "2v2", title: "Wingman", need: 4, color: CFTheme.ice)
                modeCard(mode: "1v1", title: "Duel", need: 2, color: CFTheme.gold)
            }
            if api.isLoggedIn {
                Button {
                    Task {
                        let res = await api.callAction(["action": "queue_join", "mode": selectedMode])
                        if res?.ok == true { api.showToast("⚡ \(selectedMode) navbatga kirdingiz!") }
                    }
                } label: {
                    Text(lang == .ru ? "⚡ Начать поиск (\(selectedMode))" : lang == .en ? "⚡ Find Match (\(selectedMode))" : "⚡ O‘yin qidirish (\(selectedMode))")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CFPrimaryButtonStyle())
            } else {
                Link(destination: APIClient.botPlayURL) {
                    Text(lang == .ru ? "🔑 Войти через Kabinet или Telegram" : lang == .en ? "🔑 Sign in via Profile or Telegram" : "🔑 Kabinetdan kiring (/ios) yoki Bot")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(LinearGradient(colors: [CFTheme.accent, CFTheme.accentWarm], startPoint: .leading, endPoint: .trailing))
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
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
        .cfGlassCard(accent: CFTheme.ice)
    }

    private func smartWinOddsBar(_ m: ActiveMatchState) -> some View {
        let sumA = m.teamA.reduce(0) { $0 + $1.elo }
        let sumB = m.teamB.reduce(0) { $0 + $1.elo }
        let avgA = Double(sumA) / Double(max(1, m.teamA.count))
        let avgB = Double(sumB) / Double(max(1, m.teamB.count))
        let probA = 1.0 / (1.0 + pow(10.0, (avgB - avgA) / 400.0))
        let pctA = Int(round(probA * 100.0))
        let pctB = 100 - pctA
        let winDelta = max(10, min(40, Int(round(50.0 * (1.0 - probA)))))
        let lossDelta = max(10, min(40, 50 - winDelta))
        return VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text("🧠 Smart Balans: 🔵 \(pctA)% vs 🟠 \(pctB)%")
                    .font(.caption2.bold())
                    .foregroundColor(CFTheme.ice)
                Spacer()
                Text("+\(winDelta) / -\(lossDelta) ELO")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(CFTheme.gold)
            }
            GeometryReader { g in
                HStack(spacing: 0) {
                    Rectangle().fill(CFTheme.ice).frame(width: g.size.width * probA)
                    Rectangle().fill(CFTheme.accent)
                }
                .clipShape(Capsule())
            }
            .frame(height: 5)
        }
        .padding(8)
        .background(Color.white.opacity(0.04))
        .cornerRadius(10)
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

            smartWinOddsBar(m)

            if m.status == "ready_check" {
                let frac = min(1.0, max(0.0, Double(m.secondsLeft) / 35.0))
                VStack(spacing: 10) {
                    ZStack {
                        Circle().stroke(Color.white.opacity(0.1), lineWidth: 7)
                        Circle()
                            .trim(from: 0, to: frac)
                            .stroke(CFTheme.accent, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 1) {
                            Text("\(m.secondsLeft)s").font(.title3.bold()).foregroundColor(.white)
                            Text("\(m.acceptedCount)/\(m.totalPlayers)").font(.caption2.bold()).foregroundColor(CFTheme.win)
                        }
                    }
                    .frame(width: 82, height: 82)
                    HStack(spacing: 5) {
                        ForEach(0..<max(2, m.totalPlayers), id: \.self) { idx in
                            Circle()
                                .fill(idx < m.acceptedCount ? CFTheme.win : Color.white.opacity(0.18))
                                .frame(width: 10, height: 10)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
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
                                KFImage(URL(string: "\(APIClient.baseURL)/maps/\(map).jpg"))
                                    .placeholder { Color.blue.opacity(0.2) }
                                    .fade(duration: 0.2)
                                    .resizable()
                                    .scaledToFill()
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
                Button("\(lang.tr("🏳️ Bekor qilish", "🏳️ Отмена", "🏳️ Cancel")) (\(m.cancelVotes ?? 0)/\(m.cancelMin ?? 2))") {
                    Task { await api.callAction(["action": "match_cancel_vote", "matchId": m.id]) }
                }.buttonStyle(.bordered).tint(.red)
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
                    let pureCode = rc.split(separator: " ").first.map(String.init) ?? rc
                    Button("🚀 CounterFlame O‘yinni ochish") {
                        UIPasteboard.general.string = pureCode
                        api.showToast("🔑 RoomCode nusxalandi: \(pureCode)")
                        if let u = URL(string: "counterflame://join?code=\(pureCode)") { openURL(u) }
                    }
                    .buttonStyle(.borderedProminent).tint(.green)
                    .onAppear {
                        if lastAutoCopiedCode != pureCode {
                            lastAutoCopiedCode = pureCode
                            UIPasteboard.general.string = pureCode
                            api.showToast("🔑 RoomCode nusxalandi: \(pureCode)")
                            if let u = URL(string: "counterflame://join?code=\(pureCode)") { openURL(u) }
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
                    Button("🏳️ Cancel (\(m.cancelVotes ?? 0)/\(m.cancelMin ?? 2))") {
                        Task { await api.callAction(["action": "match_cancel_vote", "matchId": m.id]) }
                    }.buttonStyle(.bordered).tint(.red)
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
                    TextField("Xabar yozing...", text: $chatInput).cfInputStyle()
                    Button("📨") {
                        let t = chatInput; chatInput = ""
                        Task { await api.callAction(["action": "send_chat", "matchId": m.id, "text": t]) }
                    }.buttonStyle(.borderedProminent)
                }
            }
            .padding(8).background(Color.white.opacity(0.04)).cornerRadius(10)

            smartWinOddsBar(m)
        }
        .cfGlassCard(accent: CFTheme.accent)
    }

    private var demoVetoSection: some View {
        let maps = pools[selectedMode] ?? []
        let rem = maps.filter { !demoBanned.contains($0) }
        let pick = rem.count == 1 ? rem.first : nil
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("🗺 Map Veto (\(selectedMode))").font(.headline.bold()).foregroundColor(.white)
                Spacer()
                Button {
                    demoBanned.removeAll()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.subheadline.bold())
                        .foregroundColor(CFTheme.ice)
                }
            }
            if let p = pick {
                CFPillBadge(text: "🎯 PICKED: \(p.uppercased())", color: CFTheme.win)
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(maps, id: \.self) { map in
                    let isB = demoBanned.contains(map)
                    Button {
                        if pick == nil, !isB { demoBanned.append(map) }
                    } label: {
                        ZStack(alignment: .bottomLeading) {
                            KFImage(URL(string: "\(APIClient.baseURL)/maps/\(map).jpg"))
                                .placeholder { CFTheme.bgSurface2 }
                                .fade(duration: 0.2)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 98).clipped().opacity(isB ? 0.22 : 0.92)
                            LinearGradient(colors: [.clear, Color.black.opacity(0.82)], startPoint: .top, endPoint: .bottom)
                            Text(isB ? "❌ BANNED" : map)
                                .font(.subheadline.bold())
                                .foregroundColor(isB ? CFTheme.loss : .white)
                                .padding(8)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(isB ? CFTheme.loss.opacity(0.4) : CFTheme.ice.opacity(0.28), lineWidth: 1)
                        )
                    }
                }
            }
        }
        .cfGlassCard(accent: CFTheme.ice)
    }

    private func modeCard(mode: String, title: String, need: Int, color: Color) -> some View {
        let count = api.feed?.queues[mode] ?? 0
        let active = selectedMode == mode
        return Button {
            selectedMode = mode
            demoBanned.removeAll()
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(mode).font(.headline.bold()).foregroundColor(.white)
                    Spacer()
                    Circle().fill(active ? color : Color.white.opacity(0.18)).frame(width: 7, height: 7)
                }
                Text(title).font(.caption2).foregroundColor(CFTheme.muted).lineLimit(1)
                ProgressView(value: Double(min(count, need)), total: Double(max(1, need)))
                    .tint(color)
                Text("\(count)/\(need)").font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundColor(color)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(11)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(active ? color.opacity(0.18) : CFTheme.bgSurface.opacity(0.85))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(active ? color : Color.white.opacity(0.09), lineWidth: active ? 1.6 : 1)
            )
        }
    }
}
