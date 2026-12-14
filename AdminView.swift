import SwiftUI

struct AdminView: View {
    @ObservedObject var api: APIClient
    @State private var banTarget = ""
    @State private var banReason = ""
    @State private var eloTarget = ""
    @State private var eloOp = ""
    @State private var chPostText = ""
    @State private var tourTitle = ""
    @State private var tourMode = "5v5"
    @State private var tourPrize = "🪙 500 Coin + 10 ⭐ Bilet"
    @State private var tourStart = "Bugun 21:00"

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if !api.isAuthorizedAdminDevice {
                    VStack(spacing: 10) {
                        Text("🔒 Admin Panel Himoyalangan").font(.headline).foregroundColor(.red)
                        Text("Faqat bog‘langan qurilma: \(APIClient.boundAdminUDID)")
                            .font(.caption2).foregroundColor(.gray)
                    }
                    .padding().background(Color.white.opacity(0.05)).cornerRadius(14)
                } else {
                    headerCard
                    channelPostCard
                    tournamentCard
                    disputesCard
                    banAndEloCard
                }
            }
            .padding()
        }
        .task {
            api.bindAdminDevice()
            await api.loadAdminOverview()
        }
        .refreshable { await api.loadAdminOverview() }
    }

    private var headerCard: some View {
        let st = api.adminData?.stats
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("🛠 ADMIN PANEL").font(.title3.bold()).foregroundColor(.white)
                Spacer()
                Text("UDID: ...\(APIClient.boundAdminUDID.suffix(6))")
                    .font(.caption2.bold()).padding(5).background(Color.green.opacity(0.2)).foregroundColor(.green).cornerRadius(6)
            }
            HStack(spacing: 10) {
                statBox("O‘yinchilar", "\(st?.players ?? 0)")
                statBox("Banlar", "\(st?.bans ?? 0)")
                statBox("Region", st?.region ?? "RU")
                statBox("Stars", "\(st?.starsPrice ?? 0)⭐")
            }
            HStack {
                Button("🔄 Yangilash") { Task { await api.loadAdminOverview() } }.buttonStyle(.bordered)
                Button("🧹 Tozalash") {
                    Task {
                        let r = await api.callAction(["action": "admin_cleanup"])
                        if r?.ok == true { api.showToast("🧹 Tozalandi!"); await api.loadAdminOverview() }
                    }
                }.buttonStyle(.borderedProminent).tint(.orange)
            }
        }
        .padding().background(Color.white.opacity(0.06)).cornerRadius(14)
    }

    private var channelPostCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("📣 Kanalga Post (3 tilda UZ/RU/EN)").font(.headline).foregroundColor(.white)
            TextField("Post matni...", text: $chPostText, axis: .vertical).textFieldStyle(.roundedBorder)
            HStack {
                Button("🏆 Top-10") {
                    Task {
                        let r = await api.callAction(["action": "admin_channel_post", "template": "top10", "withBanner": true, "trilingual": true])
                        if r?.ok == true { api.showToast("📣 Top-10 yuborildi!") }
                    }
                }.buttonStyle(.bordered)
                Button("📣 Yuborish") {
                    let txt = chPostText
                    chPostText = ""
                    Task {
                        let r = await api.callAction(["action": "admin_channel_post", "text": txt, "withBanner": true, "trilingual": true])
                        if r?.ok == true { api.showToast("📣 Post yuborildi!") }
                    }
                }.buttonStyle(.borderedProminent)
            }
        }
        .padding().background(Color.white.opacity(0.05)).cornerRadius(14)
    }

    private var tournamentCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("🏆 Turnir yaratish").font(.headline).foregroundColor(.white)
            HStack {
                Button("⚡ 1v1") { tourTitle = "⚡ 1v1 Aim Cup"; tourMode = "1v1"; tourPrize = "🪙 300 Coin + ⭐ 100 Stars" }.buttonStyle(.bordered)
                Button("⚔️ 2v2") { tourTitle = "⚔️ 2v2 Wingman Cup"; tourMode = "2v2"; tourPrize = "👑 PRO VIP Sovg‘a" }.buttonStyle(.bordered)
                Button("🔥 5v5") { tourTitle = "🔥 5v5 PRO Cup"; tourMode = "5v5"; tourPrize = "⭐ 500 Telegram Stars" }.buttonStyle(.bordered)
            }
            TextField("Turnir nomi", text: $tourTitle).textFieldStyle(.roundedBorder)
            TextField("Sovrin", text: $tourPrize).textFieldStyle(.roundedBorder)
            TextField("Vaqti", text: $tourStart).textFieldStyle(.roundedBorder)
            Button("➕ Turnir yaratish") {
                Task {
                    let r = await api.callAction([
                        "action": "admin_tour_create",
                        "title": tourTitle,
                        "mode": tourMode,
                        "prize": tourPrize,
                        "maxPlayers": 16,
                        "startText": tourStart
                    ])
                    if r?.ok == true { api.showToast("🏆 Turnir yaratildi!"); tourTitle = "" }
                }
            }.buttonStyle(.borderedProminent).tint(.green)
        }
        .padding().background(Color.white.opacity(0.05)).cornerRadius(14)
    }

    @ViewBuilder
    private var disputesCard: some View {
        let disps = api.adminData?.disputes ?? []
        if !disps.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("⚖️ Dispute (\(disps.count))").font(.headline).foregroundColor(.yellow)
                ForEach(disps) { m in
                    HStack {
                        Text("#F\(m.id) • \(m.mode)").font(.subheadline.bold()).foregroundColor(.white)
                        Spacer()
                        Button("Win A") { Task { await api.callAction(["action": "admin_resolve", "matchId": m.id, "winner": "A"]); await api.loadAdminOverview() } }.buttonStyle(.borderedProminent).tint(.green)
                        Button("Win B") { Task { await api.callAction(["action": "admin_resolve", "matchId": m.id, "winner": "B"]); await api.loadAdminOverview() } }.buttonStyle(.borderedProminent).tint(.blue)
                        Button("✖") { Task { await api.callAction(["action": "admin_cancel", "matchId": m.id]); await api.loadAdminOverview() } }.buttonStyle(.borderedProminent).tint(.red)
                    }
                }
            }
            .padding().background(Color.white.opacity(0.05)).cornerRadius(14)
        }
    }

    private var banAndEloCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("🚫 Ban & 📈 ELO").font(.headline).foregroundColor(.white)
            HStack {
                TextField("CF ID", text: $banTarget).textFieldStyle(.roundedBorder)
                TextField("Sabab", text: $banReason).textFieldStyle(.roundedBorder)
                Button("Ban") {
                    Task {
                        let r = await api.callAction(["action": "admin_ban", "target": banTarget, "reason": banReason])
                        if r?.ok == true { api.showToast("🚫 Banlandi"); banTarget = ""; banReason = ""; await api.loadAdminOverview() }
                    }
                }.buttonStyle(.borderedProminent).tint(.red)
            }
            HStack {
                TextField("CF ID / Nick", text: $eloTarget).textFieldStyle(.roundedBorder)
                TextField("+50 / =1500", text: $eloOp).textFieldStyle(.roundedBorder)
                Button("ELO") {
                    Task {
                        let r = await api.callAction(["action": "admin_elo", "target": eloTarget, "op": eloOp])
                        if r?.ok == true { api.showToast("📈 Yangilandi"); eloTarget = ""; eloOp = "" }
                    }
                }.buttonStyle(.borderedProminent)
            }
        }
        .padding().background(Color.white.opacity(0.05)).cornerRadius(14)
    }

    private func statBox(_ t: String, _ v: String) -> some View {
        VStack(spacing: 2) {
            Text(t).font(.caption2).foregroundColor(.gray)
            Text(v).font(.caption.bold()).foregroundColor(.white)
        }
        .frame(maxWidth: .infinity).padding(6).background(Color.white.opacity(0.05)).cornerRadius(8)
    }
}
