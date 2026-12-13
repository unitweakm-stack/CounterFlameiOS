import SwiftUI

struct PlayAndVetoView: View {
    @ObservedObject var api: APIClient
    @Binding var lang: AppLang
    @State private var selectedMode = "5v5"
    @State private var bannedMaps: [String] = []

    private let pools: [String: [String]] = [
        "5v5": ["Dust2", "Mirage", "Inferno", "Vertigo"],
        "2v2": ["PoolDay", "AimMap", "AimRedline", "AwpLego2"],
        "1v1": ["AwpIndia", "AwpLego2", "AimMap", "AimRedline"]
    ]

    private var currentMaps: [String] { pools[selectedMode] ?? [] }
    private var pickedMap: String? {
        let rem = currentMaps.filter { !bannedMaps.contains($0) }
        return rem.count == 1 ? rem.first : nil
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                headerBanner

                HStack(spacing: 10) {
                    modeCard(mode: "5v5", title: "5v5 Competitive", need: 10, color: .orange)
                    modeCard(mode: "2v2", title: "2v2 Wingman", need: 4, color: .cyan)
                    modeCard(mode: "1v1", title: "1v1 Duel", need: 2, color: .purple)
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(lang == .ru ? "🗺 Интерактивный Map Veto (\(selectedMode))" : lang == .en ? "🗺 Interactive Map Veto (\(selectedMode))" : "🗺 Interaktiv Map Veto (\(selectedMode))")
                            .font(.headline)
                            .foregroundColor(.white)
                        Spacer()
                        Button(lang == .ru ? "Сброс" : lang == .en ? "Reset" : "Tozalash") {
                            bannedMaps.removeAll()
                        }
                        .font(.caption.bold())
                        .foregroundColor(.cyan)
                    }

                    if let pick = pickedMap {
                        Text("🎯 MAP PICKED: \(pick.uppercased())")
                            .font(.subheadline.bold())
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity)
                            .background(Color.green.opacity(0.22))
                            .cornerRadius(10)
                            .foregroundColor(.green)
                    }

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(currentMaps, id: \.self) { map in
                            let isBanned = bannedMaps.contains(map)
                            let isPicked = pickedMap == map
                            Button {
                                guard pickedMap == nil, !isBanned else { return }
                                bannedMaps.append(map)
                            } label: {
                                ZStack {
                                    AsyncImage(url: URL(string: "\(APIClient.baseURL)/maps/\(map).jpg")) { img in
                                        img.resizable().scaledToFill()
                                    } placeholder: {
                                        Color.blue.opacity(0.2)
                                    }
                                    .frame(height: 110)
                                    .clipped()
                                    .opacity(isBanned ? 0.25 : 0.85)

                                    LinearGradient(colors: [.clear, .black.opacity(0.85)], startPoint: .top, endPoint: .bottom)

                                    VStack {
                                        Spacer()
                                        HStack {
                                            Text(map)
                                                .font(.headline.bold())
                                                .foregroundColor(.white)
                                            Spacer()
                                            Text(isBanned ? "BANNED" : isPicked ? "PICKED" : "BAN")
                                                .font(.caption2.bold())
                                                .padding(.horizontal, 7)
                                                .padding(.vertical, 3)
                                                .background(isBanned ? Color.red : isPicked ? Color.green : Color.orange)
                                                .foregroundColor(.white)
                                                .cornerRadius(6)
                                        }
                                        .padding(8)
                                    }
                                }
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(isPicked ? Color.green : isBanned ? Color.red.opacity(0.5) : Color.cyan.opacity(0.35), lineWidth: 1.5)
                                )
                            }
                        }
                    }
                }
                .padding(14)
                .background(Color.white.opacity(0.05))
                .cornerRadius(16)

                Link(destination: APIClient.botPlayURL) {
                    HStack {
                        Image(systemName: "paperplane.fill")
                        Text(lang == .ru ? "⚡ Войти в очередь в Telegram" : lang == .en ? "⚡ Join Queue via Telegram Bot" : "⚡ Bot orqali navbatga kirish")
                            .fontWeight(.bold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing))
                    .foregroundColor(.white)
                    .cornerRadius(14)
                }
            }
            .padding()
        }
        .refreshable { await api.loadFeed() }
    }

    private var headerBanner: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("FACEIT COUNTERFLAME")
                    .font(.title3.bold())
                    .foregroundColor(.white)
                Spacer()
                Picker("", selection: $lang) {
                    ForEach(AppLang.allCases) { l in
                        Text(l.rawValue).tag(l)
                    }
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

    private func modeCard(mode: String, title: String, need: Int, color: Color) -> some View {
        let count = api.feed?.queues[mode] ?? 0
        let active = selectedMode == mode
        return Button {
            selectedMode = mode
            bannedMaps.removeAll()
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(mode)
                    .font(.headline.bold())
                    .foregroundColor(.white)
                Text(title)
                    .font(.caption2)
                    .foregroundColor(.gray)
                    .lineLimit(1)
                Text("\(count)/\(need)")
                    .font(.caption.bold())
                    .foregroundColor(color)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(active ? color.opacity(0.22) : Color.white.opacity(0.05))
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(active ? color : Color.white.opacity(0.1), lineWidth: 1.5))
        }
    }
}
