import SwiftUI
import PhotosUI

struct KabinetView: View {
    @ObservedObject var api: APIClient
    @Binding var lang: AppLang
    @State private var codeInput = ""
    @State private var nickInput = ""
    @State private var teamName = ""
    @State private var teamTag = ""
    @State private var joinTag = ""
    @State private var cheatTarget = ""
    @State private var cheatReason = ""
    @State private var appealNote = ""
    @State private var pickedPhoto: PhotosPickerItem?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if !api.isLoggedIn {
                    loginCard
                } else if let p = api.meState?.player {
                    profileCard(p)
                    questCard
                    spinCard
                    duelsCard
                    battlePassCard
                    friendsCard
                    referralCard(p)
                    teamCard
                    privacyCard
                    cheatCard
                } else {
                    VStack(spacing: 12) {
                        Text("⚡ FACEIT profil yaratish").font(.headline).foregroundColor(.white)
                        Text("⚠️ O‘yinda kamida 100+ soat o‘ynagan bo‘lishingiz shart — adminlar tekshiradi.")
                            .font(.caption).foregroundColor(.yellow)
                        Button("🚀 1-bosishda Ro‘yxatdan o‘tish") {
                            Task {
                                let r = await api.callAction(["action": "register_start"])
                                if r?.ok == true { api.showToast("✅ Profil yaratildi!") }
                            }
                        }.buttonStyle(.borderedProminent).tint(.orange)
                    }
                    .padding().background(Color.white.opacity(0.06)).cornerRadius(16)
                }
            }
            .padding()
        }
        .refreshable { await api.loadMeState() }
        .onChange(of: pickedPhoto) { newItem in
            guard let item = newItem else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let uiImg = UIImage(data: data),
                   let jpg = uiImg.jpegData(compressionQuality: 0.55) {
                    let b64 = "data:image/jpeg;base64," + jpg.base64EncodedString()
                    let r = await api.callAction(["action": "save_avatar", "avatar": b64])
                    if r?.ok == true { api.showToast("✅ Avatar yangilandi!") }
                }
            }
        }
    }

    private var loginCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("🔐 Telegram orqali kirish").font(.headline.bold()).foregroundColor(.white)
            Text("Botda /ios buyrug‘ini yuboring va 6 xonali kodni shu yerga kiriting:")
                .font(.caption).foregroundColor(.gray)
            HStack {
                TextField("6 xonali kod (123456)", text: $codeInput)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                Button("🚀 Kirish") {
                    Task {
                        if await api.loginWithCode(codeInput) { codeInput = "" }
                    }
                }
                .buttonStyle(.borderedProminent).tint(.orange)
            }
            Link(destination: APIClient.botIosLoginURL) {
                HStack {
                    Image(systemName: "paperplane.fill")
                    Text("🔑 Botdan kodni olish (Telegram)")
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)
                .padding(10)
                .background(Color.blue.opacity(0.28))
                .foregroundColor(.cyan)
                .cornerRadius(10)
            }
        }
        .padding().background(Color.white.opacity(0.06)).cornerRadius(16)
    }

    private func profileCard(_ p: MyPlayerProfile) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(p.nickname).font(.title3.bold()).foregroundColor(.white)
                    Text("ID \(p.cf_id) • #\(p.rank) • LVL \(p.level)").font(.caption).foregroundColor(.cyan)
                }
                Spacer()
                Button("Chiqish") { api.logout() }.font(.caption.bold()).foregroundColor(.red)
            }
            HStack(spacing: 12) {
                statPill("ELO", "\(p.elo)")
                statPill("W/L", "\(p.wins)/\(p.losses)")
                statPill("🎟 Bilet", "\(p.match_tickets)")
                statPill("🛡 Trust", "\(p.trust_score)%")
            }
            HStack {
                TextField("Yangi Nick...", text: $nickInput).textFieldStyle(.roundedBorder)
                Button("✏️ Saqlash") {
                    let n = nickInput; nickInput = ""
                    Task {
                        let r = await api.callAction(["action": "edit_nick", "nick": n])
                        if r?.ok == true { api.showToast("✅ Nick yangilandi!") }
                    }
                }.buttonStyle(.borderedProminent)
            }
            HStack {
                PhotosPicker(selection: $pickedPhoto, matching: .images) {
                    Label("📷 Rasm qo‘yish", systemImage: "photo")
                }.buttonStyle(.bordered)
                Button("🗑 Rasm o‘chirish") {
                    Task { await api.callAction(["action": "save_avatar", "avatar": ""]) }
                }.buttonStyle(.bordered).tint(.red)
            }
        }
        .padding().background(Color.white.opacity(0.06)).cornerRadius(16)
    }

    private var questCard: some View {
        let q = api.meState?.dailyQuest
        let played = q?.matches_played ?? 0
        let target = q?.target ?? 3
        return VStack(alignment: .leading, spacing: 8) {
            Text("🗓 Kunlik Vazifa (\(played)/\(target))").font(.headline).foregroundColor(.white)
            ProgressView(value: Double(min(played, target)), total: Double(target)).tint(.cyan)
            if q?.claimed == true {
                Text("✅ Bugungi mukofot olindi").font(.caption).foregroundColor(.green)
            } else if played >= target {
                Button("🎁 Mukofotni olish (+1 ⭐ +5 ELO)") {
                    Task {
                        let r = await api.callAction(["action": "claim_quest"])
                        if r?.ok == true { api.showToast("🎁 Mukofot berildi!") }
                    }
                }.buttonStyle(.borderedProminent).tint(.green)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding().background(Color.white.opacity(0.05)).cornerRadius(14)
    }

    private var spinCard: some View {
        let sp = api.meState?.dailySpin
        let can = sp?.canSpin ?? true
        let hrs = Int(ceil(Double(sp?.secondsLeft ?? 0) / 3600.0))
        return VStack(alignment: .leading, spacing: 8) {
            Text("🎡 Kunlik Omad G‘ildiragi").font(.headline).foregroundColor(.white)
            Text("+1 ⭐ • +5/10 ELO • +25/50 XP").font(.caption2).foregroundColor(.gray)
            if can {
                Button("🎡 Aylantirish (Bepul)") {
                    Task {
                        let r = await api.callAction(["action": "spin_wheel"])
                        if r?.ok == true { api.showToast("🎡 Yutuq: \(r?.reward ?? "Bonus!")") }
                    }
                }.buttonStyle(.borderedProminent).tint(.orange)
            } else {
                Text("⏳ Keyingi spin: \(hrs) soat • 🏆 \(sp?.lastReward ?? "")").font(.caption).foregroundColor(.cyan)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding().background(Color.white.opacity(0.05)).cornerRadius(14)
    }

    @ViewBuilder
    private var duelsCard: some View {
        let duels = api.meState?.duels ?? []
        if !duels.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("⚔️ Duel Takliflari (\(duels.count))").font(.headline).foregroundColor(.white)
                ForEach(duels) { du in
                    HStack {
                        Text("\(du.opponent_nick) (\(du.mode)) • \(du.opponent_elo) ELO").font(.caption).foregroundColor(.white)
                        Spacer()
                        if du.incoming {
                            Button("✅") { Task { await api.callAction(["action": "respond_duel", "duelId": du.id, "accept": true]) } }.buttonStyle(.borderedProminent).tint(.green)
                            Button("✖") { Task { await api.callAction(["action": "respond_duel", "duelId": du.id, "accept": false]) } }.buttonStyle(.borderedProminent).tint(.red)
                        } else {
                            Text("⏳").font(.caption).foregroundColor(.gray)
                        }
                    }
                }
            }
            .padding().background(Color.white.opacity(0.05)).cornerRadius(14)
        }
    }

    private var battlePassCard: some View {
        let bp = api.meState?.battlePass
        let xp = bp?.xp ?? 0
        let claimed = bp?.claimed ?? []
        return VStack(alignment: .leading, spacing: 8) {
            Text("🎟 Season #\(bp?.season ?? 1) Battle Pass (\(xp)/1000 XP)").font(.headline).foregroundColor(.white)
            ProgressView(value: Double(min(xp, 1000)), total: 1000).tint(.orange)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(1...10, id: \.self) { tr in
                        let unlocked = xp >= tr * 100
                        let isClaimed = claimed.contains(tr)
                        if isClaimed {
                            Text("T\(tr) ✅").font(.caption.bold()).padding(8).background(Color.green.opacity(0.25)).cornerRadius(8)
                        } else if unlocked {
                            Button("🎁 T\(tr)") {
                                Task {
                                    let r = await api.callAction(["action": "claim_bp_tier", "tier": tr])
                                    if r?.ok == true { api.showToast("🎁 Tier \(tr) olindi!") }
                                }
                            }.buttonStyle(.borderedProminent).tint(.orange)
                        } else {
                            Text("🔒 T\(tr)").font(.caption).padding(8).background(Color.white.opacity(0.06)).cornerRadius(8).foregroundColor(.gray)
                        }
                    }
                }
            }
        }
        .padding().background(Color.white.opacity(0.05)).cornerRadius(14)
    }

    private var friendsCard: some View {
        let reqs = api.meState?.friendRequests ?? []
        let frs = api.meState?.friends ?? []
        return VStack(alignment: .leading, spacing: 8) {
            Text("🤝 Do‘stlar (\(frs.count))").font(.headline).foregroundColor(.white)
            ForEach(reqs) { r in
                HStack {
                    Text("\(r.nickname) (\(r.elo) ELO)").font(.caption).foregroundColor(.yellow)
                    Spacer()
                    Button("✅") { Task { await api.callAction(["action": "friend_action", "op": "accept", "targetCfId": r.cf_id]) } }.buttonStyle(.borderedProminent).tint(.green)
                    Button("✖") { Task { await api.callAction(["action": "friend_action", "op": "reject", "targetCfId": r.cf_id]) } }.buttonStyle(.borderedProminent).tint(.red)
                }
            }
            if frs.isEmpty {
                Text("Do‘stlar yo‘q. Top-100 dan qo‘shing.").font(.caption2).foregroundColor(.gray)
            } else {
                ForEach(frs) { f in
                    HStack {
                        Text("\(f.nickname) • \(f.elo) ELO").font(.caption).foregroundColor(.white)
                        Spacer()
                        Button("🎮") {
                            Task {
                                let r = await api.callAction(["action": "friend_invite_play", "targetCfId": f.cf_id, "mode": "2v2"])
                                if r?.ok == true { api.showToast("🎮 O‘yin taklifi yuborildi!") }
                            }
                        }.buttonStyle(.borderedProminent).tint(.blue)
                        Button("✖") { Task { await api.callAction(["action": "friend_action", "op": "remove", "targetCfId": f.cf_id]) } }.buttonStyle(.bordered)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding().background(Color.white.opacity(0.05)).cornerRadius(14)
    }

    private func referralCard(_ p: MyPlayerProfile) -> some View {
        let rf = api.meState?.referrals
        let link = "https://t.me/faceitcounterflamebot?start=ref_\(p.cf_id)"
        return VStack(alignment: .leading, spacing: 6) {
            Text("🎁 Referral (\(rf?.invited ?? 0) do‘st • \(rf?.rewarded ?? 0) bonus)").font(.headline).foregroundColor(.white)
            Text(link).font(.caption2).foregroundColor(.cyan).lineLimit(1)
            Button("📋 Havolani nusxalash") {
                UIPasteboard.general.string = link
                api.showToast("📋 Nusxalandi!")
            }.buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding().background(Color.white.opacity(0.05)).cornerRadius(14)
    }

    private var teamCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let tm = api.meState?.myTeam {
                Text("👥 Jamoa: [\(tm.tag)] \(tm.name) (\(tm.elo) ELO)").font(.headline).foregroundColor(.white)
                ForEach(tm.members) { mb in
                    Text("\(mb.role == "captain" ? "👑" : "•") \(mb.nickname) • \(mb.elo) ELO").font(.caption).foregroundColor(.gray)
                }
                Button("❌ Jamoadan chiqish") { Task { await api.callAction(["action": "team_leave"]) } }
                    .buttonStyle(.borderedProminent).tint(.red)
            } else {
                Text("👥 Jamoa / Klan").font(.headline).foregroundColor(.white)
                HStack {
                    TextField("Nomi", text: $teamName).textFieldStyle(.roundedBorder)
                    TextField("TAG", text: $teamTag).textFieldStyle(.roundedBorder).frame(width: 70)
                    Button("➕") { Task { await api.callAction(["action": "team_create", "name": teamName, "tag": teamTag]) } }
                        .buttonStyle(.borderedProminent)
                }
                HStack {
                    TextField("Tag orqali kirish", text: $joinTag).textFieldStyle(.roundedBorder)
                    Button("🔗 Kirish") { Task { await api.callAction(["action": "team_join", "tag": joinTag]) } }
                        .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding().background(Color.white.opacity(0.05)).cornerRadius(14)
    }

    private var privacyCard: some View {
        let pub = api.meState?.profileSettings?.public_profile ?? true
        let hist = api.meState?.profileSettings?.show_match_history ?? true
        return VStack(alignment: .leading, spacing: 6) {
            Text("🔒 Maxfiylik").font(.headline).foregroundColor(.white)
            Toggle("Leaderboardda ko‘rsatish", isOn: Binding(
                get: { pub },
                set: { val in Task { await api.callAction(["action": "player_settings", "publicProfile": val, "showHistory": hist]) } }
            )).font(.caption).foregroundColor(.white)
            Toggle("Match tarixini ko‘rsatish", isOn: Binding(
                get: { hist },
                set: { val in Task { await api.callAction(["action": "player_settings", "publicProfile": pub, "showHistory": val]) } }
            )).font(.caption).foregroundColor(.white)
        }
        .padding().background(Color.white.opacity(0.05)).cornerRadius(14)
    }

    private var cheatCard: some View {
        let cases = api.meState?.reportCases ?? []
        return VStack(alignment: .leading, spacing: 8) {
            Text("🚨 Anti-Cheat Shikoyat").font(.headline).foregroundColor(.white)
            TextField("Chiter CF ID", text: $cheatTarget).textFieldStyle(.roundedBorder)
            TextField("Sabab (wallhack, aimbot...)", text: $cheatReason).textFieldStyle(.roundedBorder)
            Button("📨 Yuborish") {
                let t = cheatTarget; let rsn = cheatReason
                cheatTarget = ""; cheatReason = ""
                Task {
                    let r = await api.callAction(["action": "report_cheat", "targetCfId": t, "reason": rsn])
                    if r?.ok == true { api.showToast("✅ Shikoyat yuborildi!") }
                }
            }.buttonStyle(.borderedProminent).tint(.red)

            ForEach(cases) { rc in
                VStack(alignment: .leading, spacing: 4) {
                    Text("#AC\(rc.id) • \(rc.status) • \(rc.target_cf_id)").font(.caption.bold()).foregroundColor(.yellow)
                    Text(rc.note).font(.caption2).foregroundColor(.white)
                    if ["confirmed", "dismissed"].contains(rc.status), rc.appeal_status == nil {
                        HStack {
                            TextField("Apellyatsiya...", text: $appealNote).textFieldStyle(.roundedBorder)
                            Button("⚖️") {
                                let n = appealNote; appealNote = ""
                                Task {
                                    let r = await api.callAction(["action": "appeal_report", "reportId": rc.id, "note": n])
                                    if r?.ok == true { api.showToast("⚖️ Apellyatsiya yuborildi!") }
                                }
                            }.buttonStyle(.bordered)
                        }
                    }
                }
                .padding(8).background(Color.white.opacity(0.04)).cornerRadius(8)
            }
        }
        .padding().background(Color.white.opacity(0.05)).cornerRadius(14)
    }

    private func statPill(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(title).font(.caption2).foregroundColor(.gray)
            Text(value).font(.caption.bold()).foregroundColor(.white)
        }
        .frame(maxWidth: .infinity).padding(8).background(Color.white.opacity(0.05)).cornerRadius(8)
    }
}
