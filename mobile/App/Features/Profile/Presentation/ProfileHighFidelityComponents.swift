import SwiftUI
import UIKit

/// Figma "06 · Aba Perfil · Alta fidelidade" (907:16264) roles outside the 16-role `AppTypography` scale.
nonisolated enum ProfileTypography {
    /// "Alta · Número/34" — participation count on the TEL-030 total card.
    static let participationCount = AppTypography(
        size: 34, weight: .medium, design: .rounded, lineHeightMultiple: 1.15,
        fontName: AppTypography.sourGummyFontName
    )
    /// "Alta · Título/26" — Kids identity name.
    static let kidsName = AppTypography(size: 26, weight: .bold, design: .serif, lineHeightMultiple: 1.15)
    /// "Alta · Título/24" — Kids section titles.
    static let kidsSectionTitle = AppTypography(size: 24, weight: .bold, design: .serif, lineHeightMultiple: 1.15)
    /// "Alta · Texto/19 · Medium" — Kids nickname field (MOD-009 907:17191) and mission titles (TEL-054 907:17215).
    static let kidsBody = AppTypography(size: 19, weight: .medium, design: .default, lineHeightMultiple: 1.3)
    /// "Alta · Texto/19 · Bold" — Kids actions (Editar, Excluir conta).
    static let kidsBodyStrong = AppTypography(size: 19, weight: .bold, design: .default, lineHeightMultiple: 1.3)
}

// MARK: - Medal (svg/medal-conquered.svg, svg/medal-pending.svg — 40 × 40 viewBox)

/// Milestone medal: filled ribbons, disc and star when conquered; dashed outline when pending.
struct ProfileMedalView: View {
    let isConquered: Bool
    var size: CGFloat = 40

    private var scale: CGFloat { size / 40 }

    var body: some View {
        ZStack {
            if isConquered {
                MedalRibbons().fill(Color.App.Text.secondary)
                MedalDisc(radius: 12).fill(Color.App.Text.primary)
                MedalStar().fill(Color.App.Text.onAction)
            } else {
                MedalRibbons().stroke(Color.App.Border.separator, lineWidth: 1.5 * scale)
                // 16 dashes around r = 11 (circumference ≈ 69.1): ≈ 2.9 dash + 1.42 gap, one dash centered at 0°.
                MedalDisc(radius: 11).stroke(
                    Color.App.Border.separator,
                    style: StrokeStyle(lineWidth: 2 * scale, dash: [2.9 * scale, 1.42 * scale], dashPhase: 1.45 * scale)
                )
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Shapes drawn in the 40 × 40 SVG space and scaled to the frame.
private struct MedalRibbons: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addLines([CGPoint(x: 13, y: 3), CGPoint(x: 18, y: 3), CGPoint(x: 21, y: 11), CGPoint(x: 15, y: 11)])
        path.closeSubpath()
        path.addLines([CGPoint(x: 27, y: 3), CGPoint(x: 22, y: 3), CGPoint(x: 19, y: 11), CGPoint(x: 25, y: 11)])
        path.closeSubpath()
        return path.applying(svgTransform(viewBox: 40, in: rect))
    }
}

private struct MedalDisc: Shape {
    let radius: CGFloat

    func path(in rect: CGRect) -> Path {
        Path(ellipseIn: CGRect(x: 20 - radius, y: 24 - radius, width: radius * 2, height: radius * 2))
            .applying(svgTransform(viewBox: 40, in: rect))
    }
}

private struct MedalStar: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addLines([
            (20, 17), (22.1, 21.3), (26.8, 22), (23.4, 25.3), (24.2, 30),
            (20, 27.8), (15.8, 30), (16.6, 25.3), (13.2, 22), (17.9, 21.3),
        ].map { CGPoint(x: $0.0, y: $0.1) })
        path.closeSubpath()
        return path.applying(svgTransform(viewBox: 40, in: rect))
    }
}

private func svgTransform(viewBox: CGFloat, in rect: CGRect) -> CGAffineTransform {
    let scale = min(rect.width, rect.height) / viewBox
    return CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: scale, y: scale)
}

// MARK: - Avatar (svg/avatar-default.svg — 96 × 96 viewBox)

/// Profile photo, or the default head-and-shoulders silhouette on the highlight circle.
struct ProfileAvatarView: View {
    let imageData: Data?
    var size: CGFloat = 96

    var body: some View {
        if let imageData, let image = UIImage(data: imageData) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(Circle())
        } else {
            ZStack {
                Circle().fill(Color.App.Background.cardHighlight)
                AvatarSilhouette().fill(Color.App.Text.secondary)
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
        }
    }
}

private struct AvatarSilhouette: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(ellipseIn: CGRect(x: 33, y: 23, width: 30, height: 30))
        path.move(to: CGPoint(x: 20, y: 80))
        path.addCurve(to: CGPoint(x: 48, y: 58), control1: CGPoint(x: 24, y: 65), control2: CGPoint(x: 35, y: 58))
        path.addCurve(to: CGPoint(x: 76, y: 80), control1: CGPoint(x: 61, y: 58), control2: CGPoint(x: 72, y: 65))
        path.closeSubpath()
        return path.applying(svgTransform(viewBox: 96, in: rect))
    }
}

// MARK: - Header controls

/// Liquid-glass circular back control (same look as `FamilyCircleIconLabel`): 44 pt adult, 56 pt Kids.
struct ProfileBackButtonLabel: View {
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: "chevron.backward")
            .font(.system(size: size * 17 / 44, weight: .semibold))
            .foregroundStyle(Color.App.Text.primary)
            .frame(width: size, height: size)
            .background {
                Circle()
                    .fill(.ultraThinMaterial)
                    .overlay(Circle().fill(Color.App.Background.card.opacity(0.6)))
                    .shadow(color: Color.App.Action.primary.opacity(0.12), radius: 6, y: 3)
            }
            .chalkStrokeBorder(Circle(), color: Color.App.Border.card, lineWidth: 1)
            .contentShape(Circle())
            .accessibilityHidden(true)
    }
}

/// White "Editar" pill of the TEL-030 header: 44 pt adult, 56 pt Kids.
struct ProfileEditPillLabel: View {
    let isKid: Bool

    /// Figma Kids "Editar" pill horizontal padding (no matching `AppSpacing` token).
    static let kidsHorizontalPadding: CGFloat = 22

    var body: some View {
        Text("profile.edit_button")
            .font(.app(isKid ? ProfileTypography.kidsBodyStrong : .body))
            .foregroundStyle(Color.App.Text.primary)
            .padding(.horizontal, isKid ? Self.kidsHorizontalPadding : AppSpacing.xl)
            .frame(minHeight: isKid ? 56 : 44)
            .background(Color.App.Background.card, in: Capsule())
            .chalkStrokeBorder(Capsule(), color: Color.App.Border.separator, lineWidth: 1.5)
            .contentShape(Capsule())
            .fixedSize()
    }
}

// MARK: - Progress

/// Capsule progress toward the next milestone (8 pt adult, 10 pt Kids).
struct ProfileProgressBar: View {
    let fraction: Double
    var height: CGFloat = 8

    /// Fill width for `fraction` of `totalWidth`: clamped to 0...1; any progress shows at least a `height` dot.
    nonisolated static func fillWidth(fraction: Double, totalWidth: CGFloat, height: CGFloat) -> CGFloat {
        guard fraction.isFinite, fraction > 0, totalWidth > 0 else { return 0 }
        let width = totalWidth * CGFloat(min(fraction, 1))
        return min(max(width, height), totalWidth)
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.App.Background.cardHighlight)
                Capsule()
                    .fill(Color.App.Action.primary)
                    .frame(width: Self.fillWidth(fraction: fraction, totalWidth: proxy.size.width, height: height))
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

// MARK: - Buttons and cards

/// Milestone cell: pending cells stay `.disabled` (not tappable, UX-04) but keep the Figma secondary text color,
/// so — unlike `.plain` — this style never dims the disabled label.
struct ProfileBadgeCellButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.8 : 1)
    }
}

/// Compact (content-sized) capsule button, e.g. "Tentar novamente" on the error card (Figma 907:16547).
struct ProfileCompactPillButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary }

    var kind: Kind = .primary
    var minimumHeight: CGFloat = 44

    func makeBody(configuration: Configuration) -> some View {
        PillBody(configuration: configuration, style: self)
    }

    private struct PillBody: View {
        @Environment(\.isEnabled) private var isEnabled
        let configuration: Configuration
        let style: ProfileCompactPillButtonStyle

        var body: some View {
            let label = configuration.label
                .font(.app(.subtitleStrong))
                .foregroundStyle(style.kind == .primary ? Color.App.Text.onAction : Color.App.Text.primary)
                .padding(.horizontal, AppSpacing.lg)
                .padding(.vertical, 9)
                .frame(minHeight: style.minimumHeight)
            Group {
                switch style.kind {
                case .primary:
                    label.appPrimaryPillSurface()
                case .secondary:
                    label
                        .background(Color.App.Background.card, in: Capsule())
                        .chalkStrokeBorder(Capsule(), color: Color.App.Border.separator, lineWidth: 1.5)
                }
            }
            .contentShape(Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.5)
        }
    }
}

/// TEL-030 error card (Figma 907:16547): alert symbol, message and a compact retry pill.
struct ProfileErrorCard: View {
    let messageKey: LocalizedStringKey
    let messageIdentifier: String
    let retryIdentifier: String
    var minimumTarget: CGFloat = 44
    let onRetry: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: AppSpacing.md) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.system(size: 22))
                .foregroundStyle(Color.App.Text.primary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                Text(messageKey)
                    .font(.app(.subtitle))
                    .foregroundStyle(Color.App.Text.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(messageIdentifier)
                Button("profile.common.retry", action: onRetry)
                    .buttonStyle(ProfileCompactPillButtonStyle(kind: .primary, minimumHeight: minimumTarget))
                    .accessibilityIdentifier(retryIdentifier)
            }
            Spacer(minLength: 0)
        }
        .padding(AppSpacing.lg)
        .appCard(cornerRadius: AppRadius.pill)
        .accessibilityElement(children: .contain)
    }
}
