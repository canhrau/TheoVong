import SwiftUI

enum AppTheme {
    // Pure AMOLED black background (Spotify / Instagram dark vibe)
    static let background = Color.black
    static let surface = Color(red: 0.086, green: 0.086, blue: 0.094)      // #161618
    static let surfaceElevated = Color(red: 0.125, green: 0.125, blue: 0.137) // #202023
    static let border = Color.white.opacity(0.08)

    // Spotify signature vibrant green
    static let accent = Color(red: 0.114, green: 0.725, blue: 0.329)       // #1DB954
    static let accentMuted = Color(red: 0.114, green: 0.725, blue: 0.329).opacity(0.16)

    static let textPrimary = Color.white
    static let textSecondary = Color(red: 0.63, green: 0.63, blue: 0.66)
    static let danger = Color(red: 0.95, green: 0.28, blue: 0.32)
    static let warning = Color(red: 0.98, green: 0.73, blue: 0.18)
}

struct DarkCardModifier: ViewModifier {
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(AppTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )
    }
}

struct GreenPrimaryButtonStyle: ButtonStyle {
    var fullWidth: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.black)
            .padding(.horizontal, 18)
            .padding(.vertical, 13)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background(AppTheme.accent.opacity(configuration.isPressed ? 0.8 : 1.0))
            .clipShape(Capsule())
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension View {
    func darkCard(padding: CGFloat = 16, cornerRadius: CGFloat = 16) -> some View {
        modifier(DarkCardModifier(padding: padding, cornerRadius: cornerRadius))
    }
}
