import SwiftUI
import Kingfisher
import ConfettiSwiftUI

struct ShopAndRulesView: View {
    @ObservedObject var api: APIClient
    @Binding var lang: AppLang
    @Environment(\.openURL) private var openURL
    @State private var isRules = false
    @State private var selectedSlot = "all"
    @State private var giftTargetCfId = ""
    @State private var giftItemId: String?
    @State private var confettiCount = 0

    private let items: [CosmeticPreviewItem] = [
        // Anime Avatars (6)
        .init(id: "cava_kitsune", slot: "cava", name: "Neon Kitsune Anime", stars: 95, tier: "PRO", imagePath: "/avatars/anime_kitsune.jpg"),
        .init(id: "cava_awp", slot: "cava", name: "Cyber Sniper Anime", stars: 150, tier: "LUXURY", imagePath: "/avatars/anime_awp.jpg"),
        .init(id: "cava_shinobi", slot: "cava", name: "Thunder Shinobi Anime", stars: 190, tier: "LUXURY", imagePath: "/avatars/anime_shinobi.jpg"),
        .init(id: "cava_karambit", slot: "cava", name: "Crimson Ronin Anime", stars: 220, tier: "LUXURY", imagePath: "/avatars/anime_ronin.jpg"),
        .init(id: "cava_flash", slot: "cava", name: "Inferno Warrior Anime", stars: 340, tier: "LUXURY", imagePath: "/avatars/anime_inferno.jpg"),
        .init(id: "cava_global", slot: "cava", name: "Astral Emperor Anime", stars: 450, tier: "LUXURY", imagePath: "/avatars/anime_emperor.jpg"),
        // VIP (1)
        .init(id: "vip_pass", slot: "vip", name: "👑 PRO VIP PASS", stars: 120, tier: "LUXURY", imagePath: nil),
        // Nick Styles (10)
        .init(id: "nick_mint", slot: "nick", name: "🌿 Mint Fresh", stars: 3, tier: "BASIC", imagePath: nil),
        .init(id: "nick_neon", slot: "nick", name: "❄️ Ice Frost", stars: 5, tier: "BASIC", imagePath: nil),
        .init(id: "nick_crimson", slot: "nick", name: "🍒 Cherry Pulse", stars: 10, tier: "BASIC", imagePath: nil),
        .init(id: "nick_cyber", slot: "nick", name: "⚡ Cyber Plasma", stars: 25, tier: "PRO", imagePath: nil),
        .init(id: "nick_sakura", slot: "nick", name: "🌸 Sakura Glow", stars: 35, tier: "PRO", imagePath: nil),
        .init(id: "nick_emerald", slot: "nick", name: "💚 Toxic Neon", stars: 40, tier: "PRO", imagePath: nil),
        .init(id: "nick_gold", slot: "nick", name: "👑 Royal Gold", stars: 45, tier: "PRO", imagePath: nil),
        .init(id: "nick_diamond", slot: "nick", name: "💎 Scarlet Diamond", stars: 100, tier: "LUXURY", imagePath: nil),
        .init(id: "nick_aurora", slot: "nick", name: "🌌 Aurora Prism", stars: 140, tier: "LUXURY", imagePath: nil),
        .init(id: "nick_mythic", slot: "nick", name: "🌟 Celestial Gold", stars: 200, tier: "LUXURY", imagePath: nil),
        // Frames (8)
        .init(id: "frame_bronze", slot: "frame", name: "🥉 Starter Border", stars: 4, tier: "BASIC", imagePath: nil),
        .init(id: "frame_frost", slot: "frame", name: "🧊 Frost Crystal", stars: 10, tier: "BASIC", imagePath: nil),
        .init(id: "frame_carbon", slot: "frame", name: "🖤 Carbon Pro", stars: 18, tier: "PRO", imagePath: nil),
        .init(id: "frame_rgb", slot: "frame", name: "🌈 RGB Esports", stars: 35, tier: "PRO", imagePath: nil),
        .init(id: "frame_fire", slot: "frame", name: "🔥 Crimson Flame", stars: 55, tier: "PRO", imagePath: nil),
        .init(id: "frame_legend", slot: "frame", name: "👑 Golden Legend Aura", stars: 90, tier: "LUXURY", imagePath: nil),
        .init(id: "frame_diamond", slot: "frame", name: "💎 Diamond Prism Frame", stars: 160, tier: "LUXURY", imagePath: nil),
        .init(id: "frame_mythic", slot: "frame", name: "🐉 Mythic Dragon Aura", stars: 300, tier: "LUXURY", imagePath: nil),
        // Backgrounds (7)
        .init(id: "bg_midnight", slot: "bg", name: "🌙 Midnight Blue", stars: 6, tier: "BASIC", imagePath: nil),
        .init(id: "bg_sunset", slot: "bg", name: "🌅 Cyber Sunset", stars: 20, tier: "PRO", imagePath: nil),
        .init(id: "bg_neon", slot: "bg", name: "⚡ Neon Grid", stars: 30, tier: "PRO", imagePath: nil),
        .init(id: "bg_aurora", slot: "bg", name: "❄️ Winter Aurora", stars: 45, tier: "PRO", imagePath: nil),
        .init(id: "bg_inferno", slot: "bg", name: "🔥 Dragon Inferno", stars: 85, tier: "LUXURY", imagePath: nil),
        .init(id: "bg_royal", slot: "bg", name: "👑 Royal Palace", stars: 130, tier: "LUXURY", imagePath: nil),
        .init(id: "bg_mythic", slot: "bg", name: "🌠 Mythic Galaxy", stars: 250, tier: "LUXURY", imagePath: nil),
        // Animations (5)
        .init(id: "anim_pulse", slot: "anim", name: "🎬 Radar Sweep", stars: 10, tier: "BASIC", imagePath: nil),
        .init(id: "anim_glitch", slot: "anim", name: "🎬 Tactical Crosshair", stars: 28, tier: "PRO", imagePath: nil),
        .init(id: "anim_sparks", slot: "anim", name: "🎬 Frost Shimmer", stars: 48, tier: "PRO", imagePath: nil),
        .init(id: "anim_snow", slot: "anim", name: "🎬 Prismatic Wave", stars: 75, tier: "LUXURY", imagePath: nil),
        .init(id: "anim_orbit", slot: "anim", name: "🎬 Quantum HUD", stars: 180, tier: "LUXURY", imagePath: nil),
        // Rings (5)
        .init(id: "ring_cyber", slot: "ring", name: "⭕ Cyber Pulse Ring", stars: 60, tier: "LUXURY", imagePath: nil),
        .init(id: "ring_inferno", slot: "ring", name: "⭕ Inferno Flame Ring", stars: 120, tier: "LUXURY", imagePath: nil),
        .init(id: "ring_frost", slot: "ring", name: "⭕ Arctic Cryo Ring", stars: 160, tier: "LUXURY", imagePath: nil),
        .init(id: "ring_dragon", slot: "ring", name: "⭕ Dragon Lore Ring", stars: 280, tier: "LUXURY", imagePath: nil),
        .init(id: "ring_immortal", slot: "ring", name: "⭕ Immortal Prism Ring", stars: 450, tier: "LUXURY", imagePath: nil),
        // Titles (10)
        .init(id: "title_rookie", slot: "title", name: "🎯 AIM PRO", stars: 5, tier: "BASIC", imagePath: nil),
        .init(id: "title_sniper", slot: "title", name: "🔫 AWP KING", stars: 12, tier: "BASIC", imagePath: nil),
        .init(id: "title_clutch", slot: "title", name: "🧠 CLUTCH MASTER", stars: 22, tier: "PRO", imagePath: nil),
        .init(id: "title_igl", slot: "title", name: "♟ GRAND IGL", stars: 32, tier: "PRO", imagePath: nil),
        .init(id: "title_mvp", slot: "title", name: "🏅 MVP MACHINE", stars: 45, tier: "PRO", imagePath: nil),
        .init(id: "title_cyber", slot: "title", name: "⚡ CYBER BEAST", stars: 55, tier: "PRO", imagePath: nil),
        .init(id: "title_vip", slot: "title", name: "💎 VIP LEGEND", stars: 75, tier: "LUXURY", imagePath: nil),
        .init(id: "title_sponsor", slot: "title", name: "👑 CF PATRON", stars: 150, tier: "LUXURY", imagePath: nil),
        .init(id: "title_mythic", slot: "title", name: "🐉 MYTHIC GOD", stars: 350, tier: "LUXURY", imagePath: nil),
        .init(id: "title_god", slot: "title", name: "🔱 IMMORTAL EMPEROR", stars: 500, tier: "LUXURY", imagePath: nil)
    ]

    private var filteredItems: [CosmeticPreviewItem] {
        selectedSlot == "all" ? items : items.filter { $0.slot == selectedSlot }
    }

    var body: some View {
        VStack(spacing: 10) {
            Picker("", selection: $isRules) {
                Text(lang == .ru ? "🛒 Магазин (52)" : lang == .en ? "🛒 Shop (52)" : "🛒 Do‘kon (52)").tag(false)
                Text(lang == .ru ? "🛡 Правила" : lang == .en ? "🛡 Rules" : "🛡 Qoidalar").tag(true)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            if !isRules {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach([("all", "✨ All"), ("cava", "⛩ Anime"), ("nick", "🎨 Nick"), ("frame", "🖼 Frame"), ("bg", "🌌 Fon"), ("anim", "🎬 Anim"), ("ring", "⭕ Ring"), ("title", "🏅 Title"), ("vip", "👑 VIP")], id: \.0) { s in
                            Button(s.1) { selectedSlot = s.0 }
                                .font(.caption.bold())
                                .padding(.horizontal, 12).padding(.vertical, 7)
                                .background(selectedSlot == s.0 ? CFTheme.accent : CFTheme.bgSurface.opacity(0.9))
                                .foregroundColor(.white)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(selectedSlot == s.0 ? CFTheme.accentWarm : CFTheme.ice.opacity(0.22), lineWidth: 1))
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
                            KFImage(url)
                                .placeholder { Color.gray.opacity(0.2) }
                                .fade(duration: 0.2)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 42, height: 42)
                                .clipShape(Circle())
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(it.name).font(.subheadline.bold()).foregroundColor(.white)
                            HStack(spacing: 6) {
                                CFPillBadge(text: it.tier, color: it.tier == "LUXURY" ? CFTheme.gold : it.tier == "PRO" ? Color.purple : CFTheme.ice)
                                Text("\(it.stars) ⭐").font(.caption.bold()).foregroundColor(CFTheme.gold)
                            }
                        }
                        Spacer()
                        if isOwned {
                            if it.slot == "vip" {
                                CFPillBadge(text: "✅ VIP", color: CFTheme.win)
                            } else {
                                Button(isEq ? "✖ Yechish" : "✅ Taqish") {
                                    Task {
                                        let r = await api.callAction(["action": "equip_cosmetic", "slot": it.slot, "cosId": isEq ? "" : it.id])
                                        if r?.ok == true {
                                            CFHaptics.notify(.success)
                                            confettiCount += 1
                                            api.showToast("✅ Bezak yangilandi!")
                                        }
                                    }
                                }
                                .buttonStyle(.borderedProminent).tint(isEq ? CFTheme.loss : CFTheme.win)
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
                                .buttonStyle(.borderedProminent).tint(CFTheme.accent)
                            }
                        }
                    }
                    .listRowBackground(CFTheme.bgSurface.opacity(0.85))
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("🏅 FACEIT ELO Levels (1–10)").font(.headline.bold()).foregroundColor(CFTheme.gold)
                        Text("• LVL 10: 2000+ ELO\n• LVL 7–9: 1500–1999 ELO\n• LVL 4–6: 1050–1499 ELO\n• LVL 1–3: 100–1049 ELO")
                            .font(.subheadline).foregroundColor(.white)
                        Divider().background(CFTheme.ice.opacity(0.25))
                        Text("🗺 CounterFlame 1.5 — Maps & Modes").font(.headline.bold()).foregroundColor(CFTheme.accent)
                        Text(lang == .ru
                             ? "• 5v5 Premier: Anubis, Cobble, Dust2, Mirage, Inferno, Vertigo\n• 2v2 Wingman / 1v1 Duel: CS2Aim, PoolDay, AimMap, AimRedline, AwpIndia, AwpLego2\n• Выбор стороны CT/TR и Overtime"
                             : lang == .en
                             ? "• 5v5 Premier: Anubis, Cobble, Dust2, Mirage, Inferno, Vertigo\n• 2v2 Wingman / 1v1 Duel: CS2Aim, PoolDay, AimMap, AimRedline, AwpIndia, AwpLego2\n• CT/TR Side Pick & Overtime"
                             : "• 5v5 Premier: Anubis, Cobble, Dust2, Mirage, Inferno, Vertigo\n• 2v2 Wingman / 1v1 Duel: CS2Aim, PoolDay, AimMap, AimRedline, AwpIndia, AwpLego2\n• CT/TR tomon tanlash va Overtime")
                            .font(.subheadline).foregroundColor(.white)
                        Divider().background(CFTheme.ice.opacity(0.25))
                        Text("🏆 Tournament & Anti-Cheat (1.5)").font(.headline.bold()).foregroundColor(CFTheme.ice)
                        Text(lang == .ru
                             ? "• Private Room → TOURNAMENT (Hold until full: ON, Locked rosters: ON)\n• Режим Tournament Spectator (наблюдатель) для админов/кастеров\n• Минимум 100+ часов, только iOS/Android, Blacklist и возврат ELO (Rollback/Refund)"
                             : lang == .en
                             ? "• Private Room → TOURNAMENT (Hold until full: ON, Locked rosters: ON)\n• Tournament Spectator observer mode for admins & casters\n• 100+ hours, iOS/Android only, permanent Blacklist & ELO Rollback/Refund"
                             : "• Private Room → TOURNAMENT (Hold until full: ON, Locked rosters: ON)\n• Admin va kasterlar uchun Tournament Spectator kuzatuvchi rejimi\n• 100+ soat, faqat iOS/Android, umrbod Blacklist va ELO qaytarish (Rollback/Refund)")
                            .font(.subheadline).foregroundColor(.white)
                    }
                    .cfGlassCard(accent: CFTheme.gold)
                    .padding()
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
        .confettiCannon(trigger: $confettiCount, num: 25, radius: 300)
    }

    private func isEquipped(_ it: CosmeticPreviewItem) -> Bool {
        guard let p = api.meState?.player else { return false }
        switch it.slot {
        case "nick": return p.eq_nick == it.id
        case "frame": return p.eq_frame == it.id
        case "title": return p.eq_title == it.id
        case "bg": return p.eq_bg == it.id
        case "anim": return p.eq_anim == it.id
        case "ring": return p.eq_ring == it.id
        case "cava": return p.eq_cava == it.id
        default: return false
        }
    }
}
