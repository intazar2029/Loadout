import SwiftUI

enum LoadoutTheme {
    // Primary neon crimson palette
    static let crimson = Color(red: 1.0, green: 0.118, blue: 0.235)        // #FF1E3C
    static let pulseRed = Color(red: 1.0, green: 0.275, blue: 0.373)       // #FF465F
    static let laserRed = Color(red: 0.72, green: 0.04, blue: 0.16)        // #B80A29
    static let deepEmber = Color(red: 0.34, green: 0.02, blue: 0.07)

    // Secondary tactical telemetry accents
    static let cyberCyan = Color(red: 0.17, green: 0.90, blue: 1.0)        // #2CE6FF
    static let plasmaViolet = Color(red: 0.75, green: 0.35, blue: 1.0)
    static let neonRose = Color(red: 1.0, green: 0.38, blue: 0.50)
    static let signalGreen = Color(red: 0.18, green: 0.95, blue: 0.58)

    // Obsidian / carbon surfaces
    static let void = Color(red: 0.024, green: 0.024, blue: 0.035)         // #060609
    static let surface = Color(red: 0.068, green: 0.068, blue: 0.090)      // #111117
    static let elevated = Color(red: 0.105, green: 0.105, blue: 0.138)     // #1B1B23

    static let crimsonGradient = LinearGradient(
        colors: [pulseRed, crimson, laserRed],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let borderGradient = LinearGradient(
        colors: [crimson.opacity(0.55), Color.white.opacity(0.08), crimson.opacity(0.18)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let subtleBorderGradient = LinearGradient(
        colors: [crimson.opacity(0.28), Color.white.opacity(0.05), Color.clear],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let surfaceGradient = LinearGradient(
        colors: [elevated.opacity(0.95), surface.opacity(0.98)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

struct TacticalBackground: View {
    var body: some View {
        ZStack {
            LoadoutTheme.void
            RadialGradient(
                colors: [LoadoutTheme.crimson.opacity(0.20), LoadoutTheme.deepEmber.opacity(0.08), .clear],
                center: .topTrailing,
                startRadius: 20,
                endRadius: 380
            )
            RadialGradient(
                colors: [LoadoutTheme.laserRed.opacity(0.10), .clear],
                center: .bottomLeading,
                startRadius: 10,
                endRadius: 340
            )
        }
        .ignoresSafeArea()
    }
}

struct HUDCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 18
    var accent: Color = LoadoutTheme.crimson
    var glowing: Bool = false

    func body(content: Content) -> some View {
        content
            .background(
                LoadoutTheme.surfaceGradient,
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [accent.opacity(glowing ? 0.65 : 0.32), Color.white.opacity(0.06), accent.opacity(0.12)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: glowing ? 1.25 : 0.9
                    )
            )
            .shadow(color: glowing ? accent.opacity(0.25) : .black.opacity(0.35), radius: glowing ? 12 : 8, y: 4)
    }
}

struct HUDSectionHeader: View {
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 1.5)
                .fill(LoadoutTheme.crimson)
                .frame(width: 3, height: 13)
                .shadow(color: LoadoutTheme.crimson.opacity(0.8), radius: 4)
            Text(title.uppercased())
                .font(.caption.weight(.bold))
                .tracking(1.4)
                .foregroundStyle(.white.opacity(0.80))
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(LoadoutTheme.pulseRed)
            }
        }
    }
}

extension View {
    func hudCard(cornerRadius: CGFloat = 18, accent: Color = LoadoutTheme.crimson, glowing: Bool = false) -> some View {
        modifier(HUDCardModifier(cornerRadius: cornerRadius, accent: accent, glowing: glowing))
    }

    func tacticalListStyle() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(TacticalBackground())
    }
}
