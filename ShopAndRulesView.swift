import SwiftUI

struct ShopAndRulesView: View {
    @Binding var lang: AppLang
    @State private var isRules = false

    private let items: [CosmeticPreviewItem] = [
        .init(id: "cava_kitsune", category: "Anime", name: "Neon Kitsune Anime", stars: 95, tier: "PRO"),
        .init(id: "cava_awp", category: "Anime", name: "Cyber Sniper Anime", stars: 150, tier: "LUXURY"),
        .init(id: "cava_shinobi", category: "Anime", name: "Thunder Shinobi Anime", stars: 190, tier: "LUXURY"),
        .init(id: "cava_karambit", category: "Anime", name: "Crimson Ronin Anime", stars: 220, tier: "LUXURY"),
        .init(id: "cava_flash", category: "Anime", name: "Inferno Warrior Anime", stars: 340, tier: "LUXURY"),
        .init(id: "cava_global", category: "Anime", name: "Astral Emperor Anime", stars: 450, tier: "LUXURY"),
        .init(id: "vip_pass", category: "VIP", name: "👑 PRO VIP PASS", stars: 120, tier: "LUXURY"),
        .init(id: "ring_immortal", category: "Ring", name: "Immortal Prism Ring", stars: 450, tier: "LUXURY")
    ]

    var body: some View {
        VStack(spacing: 10) {
            Picker("", selection: $isRules) {
                Text(lang == .ru ? "🛒 Магазин" : lang == .en ? "🛒 Shop" : "🛒 Do‘kon").tag(false)
                Text(lang == .ru ? "🛡 Правила" : lang == .en ? "🛡 Rules" : "🛡 Qoidalar").tag(true)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            if !isRules {
                List(items) { it in
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(it.name).font(.headline).foregroundColor(.white)
                            Text("\(it.tier) • \(it.category)").font(.caption2).foregroundColor(.cyan)
                        }
                        Spacer()
                        Link("⭐ \(it.stars)", destination: APIClient.botPlayURL)
                            .font(.subheadline.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.orange)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                    .listRowBackground(Color.white.opacity(0.04))
                }
                .listStyle(.plain)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("🏅 FACEIT ELO Levels (1–10)")
                            .font(.headline)
                            .foregroundColor(.yellow)
                        Text("• LVL 10: 2000+ ELO\n• LVL 7–9: 1500–1999 ELO\n• LVL 4–6: 1050–1499 ELO\n• LVL 1–3: 100–1049 ELO")
                            .font(.subheadline)
                            .foregroundColor(.white)

                        Divider().background(Color.gray)

                        Text("🛡 Anti-Cheat & 100+ Hours Rule")
                            .font(.headline)
                            .foregroundColor(.cyan)
                        Text(lang == .ru
                             ? "• Минимум 100+ часов игры\n• Только iOS и Android (без эмуляторов/читов)\n• Оплата ⭐ Stars и загрузка скриншотов — через Telegram-бота"
                             : lang == .en
                             ? "• 100+ hours played required\n• iOS & Android only (no emulators/cheats)\n• ⭐ Stars & match screenshots handled via Telegram Bot"
                             : "• Kamida 100+ soat o‘ynalgan bo‘lishi shart\n• Faqat iOS va Android (emulyator/chit taqiqlangan)\n• ⭐ Stars va skrinshotlar Telegram bot orqali yuboriladi")
                            .font(.subheadline)
                            .foregroundColor(.white)
                    }
                    .padding()
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(14)
                    .padding()
                }
            }
        }
    }
}
