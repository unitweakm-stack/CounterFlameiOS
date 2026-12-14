import SwiftUI

enum CFTheme {
    static let bgDeep = Color(red: 0.024, green: 0.039, blue: 0.086)
    static let bgSurface = Color(red: 0.059, green: 0.086, blue: 0.165)
    static let bgSurface2 = Color(red: 0.090, green: 0.129, blue: 0.235)
    static let accent = Color(red: 1.0, green: 0.353, blue: 0.122)      // #FF5A1F
    static let accentWarm = Color(red: 1.0, green: 0.604, blue: 0.235)  // #FF9A3C
    static let ice = Color(red: 0.490, green: 0.827, blue: 0.988)       // #7DD3FC
    static let gold = Color(red: 1.0, green: 0.820, blue: 0.400)        // #FFD166
    static let win = Color(red: 0.063, green: 0.725, blue: 0.506)       // #10B981
    static let loss = Color(red: 0.937, green: 0.267, blue: 0.267)      // #EF4444
    static let muted = Color(red: 0.561, green: 0.639, blue: 0.757)     // #8FA3C1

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
