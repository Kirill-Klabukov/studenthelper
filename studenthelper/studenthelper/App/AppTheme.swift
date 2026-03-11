import SwiftUI

enum AppTheme {
    static let accent = Color(red: 0.07, green: 0.45, blue: 0.92)
    static let accentSecondary = Color(red: 0.07, green: 0.72, blue: 0.73)
    static let success = Color(red: 0.16, green: 0.67, blue: 0.45)
    static let warning = Color(red: 0.95, green: 0.57, blue: 0.13)
    static let danger = Color(red: 0.86, green: 0.24, blue: 0.28)
    static let ink = Color(red: 0.11, green: 0.13, blue: 0.19)
    static let muted = Color(red: 0.41, green: 0.46, blue: 0.56)
    static let surface = Color.white.opacity(0.86)
    static let surfaceStrong = Color.white.opacity(0.96)
    static let outline = Color.white.opacity(0.55)

    static let background = LinearGradient(
        colors: [
            Color(red: 0.95, green: 0.98, blue: 1.0),
            Color(red: 0.92, green: 0.96, blue: 0.99),
            Color(red: 0.97, green: 0.98, blue: 1.0)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let heroGradient = LinearGradient(
        colors: [accent, accentSecondary],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

struct AppBackgroundView: View {
    var body: some View {
        ZStack {
            AppTheme.background

            Circle()
                .fill(AppTheme.accent.opacity(0.12))
                .frame(width: 280, height: 280)
                .blur(radius: 20)
                .offset(x: 120, y: -220)

            Circle()
                .fill(AppTheme.accentSecondary.opacity(0.12))
                .frame(width: 240, height: 240)
                .blur(radius: 18)
                .offset(x: -130, y: 240)
        }
        .ignoresSafeArea()
    }
}

struct AppCardModifier: ViewModifier {
    var padding: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(AppTheme.outline, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.06), radius: 18, x: 0, y: 10)
    }
}

struct AppPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(AppTheme.heroGradient, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .shadow(color: AppTheme.accent.opacity(0.22), radius: 12, x: 0, y: 8)
    }
}

struct AppSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(AppTheme.ink)
            .padding(.vertical, 12)
            .padding(.horizontal, 14)
            .background(AppTheme.surfaceStrong, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.black.opacity(0.05), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct AppStatusBadge: View {
    let title: String
    let tint: Color

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(tint)
                .frame(width: 8, height: 8)

            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(tint.opacity(0.12), in: Capsule())
    }
}

extension View {
    func appCard(padding: CGFloat = 18) -> some View {
        modifier(AppCardModifier(padding: padding))
    }
}