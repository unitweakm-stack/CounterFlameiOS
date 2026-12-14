import SwiftUI

struct ShopAndRulesView: View {
    @ObservedObject var api: APIClient
    @Binding var lang: AppLang
    @Environment(\.openURL) private var openURL
    @State private var isRules = false
    @State private var selectedSlot = "all"
    @State private var giftTargetCfId = ""
    @State private var giftItemId: String?

    private let items: [CosmeticPreviewItem] = [
        .init(id: "cava_kitsune", slot: "cava", name: "Neon Kitsune Anime", stars: 95, tier: "PRO", imagePath: "/avatars/anime_kitsune.jpg"),
        .init(id: "cava_awp", slot: "cava", name: "Cyber Sniper Anime", stars: 150, tier: "LUXURY", imagePath: "/avatars/anime_awp.jpg"),
        .init(id: "cava_shinobi", slot: "cava", name: "Thunder Shinobi Anime", stars: 190, tier: "LUXURY", imagePath: "/avatars/anime_shinobi.jpg"),
        .init(id: "cava_karambit", slot: "cava", name: "Crimson Ronin Anime", stars: 220, tier: "LUXURY", imagePath: "/avatars/anime_ronin.jpg"),
        .init(id: "cava_flash", slot: "cava", name: "Inferno Warrior Anime", stars: 340, tier: "LUXURY", imagePath: "/avatars/anime_inferno.jpg"),
        .init(id: "cava_global", slot: "cava", name: "Astral Emperor Anime", stars: 450, tier: "LUXURY", imagePath: "/avatars/anime_emperor.jpg"),
        .init(id: "vip_pass", slot: "vip", name: "👑 PRO VIP PASS", stars: 120, tier: "LUXURY", imagePath: nil),
        .init(id: "nick_mint", slot: "nick", name: "🌿 Mint Fresh", stars: 3, tier: "BASIC", imagePath: nil),
        .init(id: "nick_neon", slot: "nick", name: "❄️ Ice Frost", stars: 5, tier: "BASIC", imagePath: nil),
        .init(id: "nick_gold", slot: "nick", name: "👑 Royal Gold", stars: 45, tier: "PRO", imagePath: nil),
        .init(id: "nick_mythic", slot: "nick", name: "🌟 Celestial Gold", stars: 200, tier: "LUXURY", imagePath: nil),
        .init(id: "frame_legend", slot: "frame", name: "👑 Golden Legend Aura", stars: 90, tier: "LUXURY", imagePath: nil),
        .init(id: "frame_mythic", slot: "frame", name: "🐉 Mythic Dragon Aura", stars: 300, tier: "LUXURY", imagePath: nil),
        .init(id: "ring_cyber", slot: "ring", name: "⭕ Cyber Pulse Ring", stars: 60, tier: "LUXURY", imagePath: nil),
        .init(id: "ring_immortal", slot: "ring", name: "⭕ Immortal Prism Ring", stars: 450, tier: "LUXURY", imagePath: nil),
        .init(id: "title_vip", slot: "title", name: "💎 VIP LEGEND", stars: 75, tier: "LUXURY", imagePath: nil),
        .init(id: "title_god", slot: "title", name: "🔱 IMMORTAL EMPEROR", stars: 500, tier: "LUXURY", imagePath: nil)
    ]

    private var filteredItems: [CosmeticPreviewItem] {
        selectedSlot == "all" ? items : items.filter { $0.slot == selectedSlot }
    }

    var body: some View {
        VStack(spacing: 10) {
            Picker("", selection: $isRules) {
                Text(lang == .ru ? "🛒 Магазин" : lang == .en ? "🛒 Shop" : "🛒 Do‘kon").tag(false)
                Text(lang == .ru ? "🛡 Правила" : lang == .en ? "🛡 Rules" : "🛡 Qoidalar").tag(true)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            if !isRules {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach([("all", "✨ All"), ("cava", "⛩ Anime"), ("nick", "🎨 Nick"), ("frame", "🖼 Frame"), ("ring", "⭕ Ring"), ("title", "🏅 Title"), ("vip", "👑 VIP")], id: \.0) { s in
                            Button(s.1) { selectedSlot = s.0 }
                                .font(.caption.bold())
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(selectedSlot == s.0 ? Color.orange : Color.white.opacity(0.08))
                                .foregroundColor(.white).cornerRadius(10)
                        }
                    }
                    .padding(.horizontal)
                }

                let owned = api.meState?.player?.owned_cosmetics ?? []
                let isVip = api.meState?.player?.is_vip == true

                List(filteredItems) { it in
                    let isOwned = owned.contains(it.id) || (it.slot == "vip" && isVip)
                    let isEq = isEquipped(it)
                    HStack(spacing: 10) {
                        if let imgPath = it.imagePath, let url = URL(string: APIClient.baseURL + imgPath) {
                            AsyncImage(url: url) { img in
                                img.resizable().scaledToFill()
                            } placeholder: { Color.gray.opacity(0.2) }
                            .frame(width: 42, height: 42).clipShape(Circle())
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(it.name).font(.subheadline.bold()).foregroundColor(.white)
                            Text("\(it.tier) • \(it.stars) ⭐").font(.caption2).foregroundColor(.cyan)
                        }
                        Spacer()
                        if isOwned {
                            if it.slot == "vip" {
                                Text("✅ VIP").font(.caption.bold()).foregroundColor(.green)
                            } else {
                                Button(isEq ? "✖ Yechish" : "✅ Taqish") {
                                    Task {
                                        let r = await api.callAction(["action": "equip_cosmetic", "slot": it.slot, "cosId": isEq ? "" : it.id])
                                        if r?.ok == true { api.showToast("✅ Bezak yangilandi!") }
                                    }
                                }
                                .buttonStyle(.borderedProminent).tint(isEq ? .red : .green)
                            }
                        } else {
                            HStack(spacing: 6) {
                                Button("🎁") { giftItemId = it.id }
                                    .buttonStyle(.bordered)
                                Button("⭐ \(it.stars)") {
                                    Task {
                                        let r = await api.callAction(["action": "buy_cosmetic", "cosId": it.id])
                                        if let uStr = r?.invoiceUrl, let url = URL(string: uStr) { openURL(url) }
                                    }
                                }
                                .buttonStyle(.borderedProminent).tint(.orange)
                            }
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.04))
                }
                .listStyle(.plain)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("🏅 FACEIT ELO Levels (1–10)").font(.headline).foregroundColor(.yellow)
                        Text("• LVL 10: 2000+ ELO\n• LVL 7–9: 1500–1999 ELO\n• LVL 4–6: 1050–1499 ELO\n• LVL 1–3: 100–1049 ELO")
                            .font(.subheadline).foregroundColor(.white)
                        Divider().background(Color.gray)
                        Text("🛡 Anti-Cheat & 100+ Hours Rule").font(.headline).foregroundColor(.cyan)
                        Text(lang == .ru
                             ? "• Минимум 100+ часов игры\n• Только iOS и Android (без эмуляторов/читов)"
                             : lang == .en
                             ? "• 100+ hours played required\n• iOS & Android only (no emulators/cheats)"
                             : "• Kamida 100+ soat o‘ynalgan bo‘lishi shart\n• Faqat iOS va Android (emulyator/chit taqiqlangan)")
                            .font(.subheadline).foregroundColor(.white)
                    }
                    .padding().background(Color.white.opacity(0.05)).cornerRadius(14).padding()
                }
            }
        }
        .alert("🎁 Do‘stga sovg‘a qilish", isPresented: Binding(get: { giftItemId != nil }, set: { if !$0 { giftItemId = nil } })) {
            TextField("Do‘st CounterFlame ID", text: $giftTargetCfId)
            Button("⭐ Yuborish") {
                let id = giftItemId ?? ""
                let cf = giftTargetCfId
                giftItemId = nil
                Task {
                    let r = await api.callAction(["action": "buy_cosmetic", "cosId": id, "giftToCfId": cf])
                    if let uStr = r?.invoiceUrl, let url = URL(string: uStr) { openURL(url) }
                }
            }
            Button("Bekor", role: .cancel) {}
        }
    }

    private func isEquipped(_ it: CosmeticPreviewItem) -> Bool {
        guard let p = api.meState?.player else { return false }
        switch it.slot {
        case "nick": return p.eq_nick == it.id
        case "frame": return p.eq_frame == it.id
        case "title": return p.eq_title == it.id
        case "ring": return p.eq_ring == it.id
        case "cava": return p.eq_cava == it.id
        default: return false
        }
    }
}
