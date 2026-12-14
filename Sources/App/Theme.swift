import SwiftUI
import UIKit

enum CFHaptics {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
    static func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
}

enum CFTheme {
    static let bgDeep = Color(red: 0.043, green: 0.051, blue: 0.071)     // #0B0D12 (FACEIT Obsidian)
    static let bgSurface = Color(red: 0.071, green: 0.086, blue: 0.122)  // #12161F
    static let bgSurface2 = Color(red: 0.102, green: 0.125, blue: 0.180) // #1A202E
    static let accent = Color(red: 1.0, green: 0.333, blue: 0.0)         // #FF5500 (FACEIT Orange)
    static let accentWarm = Color(red: 1.0, green: 0.541, blue: 0.149)   // #FF8A26
    static let ice = Color(red: 0.490, green: 0.827, blue: 0.988)        // #7DD3FC
    static let gold = Color(red: 1.0, green: 0.820, blue: 0.400)         // #FFD166
    static let win = Color(red: 0.063, green: 0.725, blue: 0.506)        // #10B981
    static let loss = Color(red: 0.937, green: 0.267, blue: 0.267)       // #EF4444
    static let muted = Color(red: 0.561, green: 0.639, blue: 0.757)      // #8FA3C1

    static var background: some View {
        ZStack {
            bgDeep.ignoresSafeArea()
            RadialGradient(
                colors: [ice.opacity(0.14), .clear],
                center: .top,
                startRadius: 10,
                endRadius: 360
            )
            .ignoresSafeArea()
            RadialGradient(
                colors: [accent.opacity(0.11), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 300
            )
            .ignoresSafeArea()
        }
    }
}

struct CFGlassCardModifier: ViewModifier {
    var accent: Color = CFTheme.ice
    var radius: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [CFTheme.bgSurface.opacity(0.95), CFTheme.bgDeep.opacity(0.92)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [accent.opacity(0.42), Color.white.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.42), radius: 12, x: 0, y: 6)
    }
}

extension View {
    func cfGlassCard(accent: Color = CFTheme.ice, radius: CGFloat = 18) -> some View {
        modifier(CFGlassCardModifier(accent: accent, radius: radius))
    }

    func cfInputStyle() -> some View {
        self
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(CFTheme.bgSurface2.opacity(0.85))
            .foregroundColor(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(CFTheme.ice.opacity(0.24), lineWidth: 1)
            )
    }
}

struct CFPillBadge: View {
    let text: String
    var color: Color = CFTheme.ice

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(color.opacity(0.16))
            .foregroundColor(color)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(color.opacity(0.35), lineWidth: 1))
    }
}

struct CFPrimaryButtonStyle: ButtonStyle {
    var colors: [Color] = [CFTheme.accent, CFTheme.accentWarm]

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.bold())
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: (colors.first ?? CFTheme.accent).opacity(0.35), radius: 10, x: 0, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct FACEITLevelBadge: View {
    let level: Int
    var size: CGFloat = 30

    private var ringColor: Color {
        switch level {
        case 10: return Color(red: 0.96, green: 0.20, blue: 0.16)
        case 8...9: return CFTheme.accent
        case 4...7: return Color(red: 1.0, green: 0.78, blue: 0.16)
        case 2...3: return Color(red: 0.18, green: 0.82, blue: 0.44)
        default: return Color(red: 0.62, green: 0.66, blue: 0.73)
        }
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(red: 0.09, green: 0.10, blue: 0.13))
            Circle()
                .trim(from: 0.12, to: 0.88)
                .stroke(ringColor, style: StrokeStyle(lineWidth: max(2.4, size * 0.11), lineCap: .round))
                .rotationEffect(.degrees(90))
            Text("\(level)")
                .font(.system(size: size * 0.44, weight: .black, design: .rounded))
                .foregroundColor(ringColor)
        }
        .frame(width: size, height: size)
    }
}

struct FACEITEloProgressBar: View {
    let elo: Int

    private var thresholds: [(Int, Int)] {
        [(0, 500), (501, 750), (751, 900), (901, 1050), (1051, 1200), (1201, 1350), (1351, 1530), (1531, 1750), (1751, 2000), (2001, 2500)]
    }

    var body: some View {
        let lvl = min(10, max(1, faceitLevel(for: elo)))
        let bounds = thresholds[lvl - 1]
        let span = max(1, bounds.1 - bounds.0)
        let frac = min(1.0, max(0.05, Double(elo - bounds.0) / Double(span)))
        let need = max(0, bounds.1 - elo + 1)
        let winsNeeded = max(1, Int(ceil(Double(need) / 25.0)))
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("LVL \(lvl)")
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundColor(CFTheme.accentWarm)
                if lvl < 10 {
                    Text("• Keyingi LVL \(lvl + 1): +\(need) ELO (~\(winsNeeded) win)")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundColor(CFTheme.ice)
                }
                Spacer()
                Text("\(elo) / \(bounds.1) ELO")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(CFTheme.muted)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule()
                        .fill(LinearGradient(colors: [CFTheme.accent, CFTheme.accentWarm], startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * frac)
                }
            }
            .frame(height: 6)
        }
    }
}
