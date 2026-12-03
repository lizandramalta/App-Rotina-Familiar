import SwiftUI
import UIKit

/// TEL-030 — Meu perfil, high fidelity (Figma 907:16264 "06 · Aba Perfil · Alta fidelidade", standard variant:
/// 907:16267 adult, 907:17078 Kids, 907:16513 skeleton, 907:16547 error).
/// Opening MOD-009 and TEL-054 is wired through `viewModel.editor` / `selectedBadgeForDetail`.
struct ProfileView: View {
    @Bindable var viewModel: ProfileViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dismiss) private var dismiss

    /// Figma milestone card radius (no matching `AppRadius` token).
    private static let badgeCornerRadius: CGFloat = 18

    private var isRegular: Bool { horizontalSizeClass == .regular }
    private var isKid: Bool { viewModel.isKid }
    private var minimumTarget: CGFloat { isKid ? 56 : 44 }
    private var gridColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: AppSpacing.md), count: isRegular ? 4 : 2)
    }

    var body: some View {
        GeometryReader { proxy in
            let isLandscape = isRegular && proxy.size.width > proxy.size.height
            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.xl) {
                    header
                    content(isLandscape: isLandscape)
                }
                .frame(maxWidth: isRegular && !(isLandscape && viewModel.state == .loaded) ? 600 : .infinity)
                .padding(.horizontal, AppSpacing.xxl)
                .padding(.top, AppSpacing.sm)
                // The floating tab bar overlaps the scroll end: keep the last section (Conta,
                // SPEC-022) reachable above it.
                .padding(.bottom, AppSpacing.xxxl + AppTabBar.itemSize.height + AppSpacing.xxxl)
                .frame(maxWidth: .infinity)
            }
        }
        .background(Color.App.Background.app.ignoresSafeArea())
        .navigationTitle("")
        .toolbar(.hidden, for: .navigationBar)
        .task { await viewModel.load() }
        .navigationDestination(item: $viewModel.selectedBadgeForDetail) { item in
            if let detailViewModel = viewModel.makeBadgeDetailViewModel(for: item) {
                BadgeDetailView(viewModel: detailViewModel)
                    .hidesAppTabBar()
            }
        }
        .navigationDestination(item: $viewModel.accountDeletion) { deletion in
            AccountDeletionView(viewModel: deletion)
                .hidesAppTabBar()
        }
        .sheet(isPresented: $viewModel.isShowingLeaveAdminPlaceholder) { leaveAdministrationConfirmation }
        .sheet(
            item: Binding(get: { viewModel.editor }, set: { if $0 == nil { viewModel.dismissEditor() } })
        ) { editor in
            OwnProfileEditorView(viewModel: editor)
        }
    }

    // MARK: Header

    /// Back (Kids only, 56 pt) and "Editar" (loaded only) above the "Meu perfil" large title.
    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                if isKid {
                    Button { dismiss() } label: {
                        ProfileBackButtonLabel(size: 56)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("family.tasks.back")
                    .accessibilityIdentifier("profile.back.button")
                }
                Spacer()
                if viewModel.state == .loaded {
                    Button { viewModel.startEditing() } label: {
                        ProfileEditPillLabel(isKid: isKid)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("profile.edit.button")
                }
            }
            .frame(minHeight: minimumTarget)

            Text("profile.title")
                .font(.app(.titleLarge))
                .foregroundStyle(Color.App.Text.primary)
                .accessibilityAddTraits(.isHeader)
        }
    }

    // MARK: Content

    @ViewBuilder
    private func content(isLandscape: Bool) -> some View {
        switch viewModel.state {
        case .loading:
            skeleton
        case .error:
            ProfileErrorCard(
                messageKey: "profile.error_load",
                messageIdentifier: "profile.error.message",
                retryIdentifier: "profile.error.retry",
                minimumTarget: minimumTarget
            ) {
                Task { await viewModel.load() }
            }
        case .loaded:
            if isLandscape {
                HStack(alignment: .top, spacing: AppSpacing.xxxl) {
                    VStack(spacing: AppSpacing.xl) {
                        identityCard
                        if viewModel.showsRoleSection { roleSection }
                        accountSection
                    }
                    .frame(width: 420)
                    achievements.frame(maxWidth: .infinity)
                }
            } else {
                VStack(spacing: AppSpacing.xl) {
                    identityCard
                    achievements
                    if viewModel.showsRoleSection { roleSection }
                    accountSection
                }
            }
        }
    }

    // MARK: Identity

    private var hasPhoto: Bool { viewModel.avatarData.flatMap(UIImage.init(data:)) != nil }

    private var identityCard: some View {
        VStack(spacing: AppSpacing.xs) {
            ProfileAvatarView(imageData: viewModel.avatarData)
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isImage)
                .accessibilityLabel(hasPhoto ? "profile.avatar.photo" : "profile.avatar.default")
            Text(viewModel.displayTitle)
                .font(.app(isKid ? ProfileTypography.kidsName : .title2))
                .foregroundStyle(Color.App.Text.primary)
                .multilineTextAlignment(.center)
                .padding(.top, AppSpacing.sm)
                .accessibilityIdentifier("profile.identity.title")
            Text(viewModel.displaySubtitle)
                .font(.app(isKid ? .body : .subtitle))
                .foregroundStyle(Color.App.Text.secondary)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("profile.identity.subtitle")
        }
        .frame(maxWidth: .infinity)
        .padding(AppSpacing.xxl)
        .appCard(cornerRadius: AppRadius.pill)
    }

    // MARK: Achievements

    private var sectionTitleFont: Font { .app(isKid ? ProfileTypography.kidsSectionTitle : .title2) }

    private var achievements: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("profile.badges.section")
                .font(sectionTitleFont)
                .foregroundStyle(Color.App.Text.primary)
                .accessibilityAddTraits(.isHeader)

            totalCard

            LazyVGrid(columns: gridColumns, spacing: AppSpacing.md) {
                ForEach(viewModel.badgeItems) { item in
                    badgeCell(item)
                }
            }

            Text(viewModel.badgesFooter)
                .font(.app(isKid ? .subtitle : .note))
                .foregroundStyle(Color.App.Text.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("profile.badges.footer")
        }
    }

    /// The large number is decorative; VoiceOver/XCUITest read the full `totalText` on the unit line.
    private var totalCard: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(verbatim: "\(viewModel.totalParticipations)")
                .font(.app(ProfileTypography.participationCount))
                .foregroundStyle(Color.App.Text.primary)
                .accessibilityHidden(true)
            Text(viewModel.totalUnitText)
                .font(.app(isKid ? .body : .subtitle))
                .foregroundStyle(Color.App.Text.secondary)
                .accessibilityLabel(viewModel.totalText)
                .accessibilityIdentifier("profile.badges.total")
            Text(viewModel.nextTierText)
                .font(.app(isKid ? .bodyStrong : .subtitleStrong))
                .foregroundStyle(Color.App.Text.primary)
                .accessibilityIdentifier("profile.badges.next_tier")
            ProfileProgressBar(fraction: viewModel.progressFraction, height: isKid ? 10 : 8)
                .padding(.top, AppSpacing.xs)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppSpacing.xl)
        .appCard(cornerRadius: AppRadius.pill)
    }

    private func badgeCell(_ item: BadgeDisplayItem) -> some View {
        let name = ProfileViewModel.tierName(item.tier)
        let remaining = viewModel.missionsRemaining(for: item)
        let textColor = item.isConquered ? Color.App.Text.primary : Color.App.Text.secondary
        return Button {
            viewModel.selectBadge(item)
        } label: {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                HStack(alignment: .top) {
                    ProfileMedalView(isConquered: item.isConquered, size: isKid ? 48 : 40)
                    Spacer()
                    if item.isConquered {
                        Image(systemName: "chevron.forward")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.App.Text.secondary)
                    }
                }
                .padding(.bottom, AppSpacing.xs)
                Text(name)
                    .font(.app(isKid ? ProfileTypography.kidsBodyStrong : .bodyStrong))
                    .foregroundStyle(textColor)
                Text(String(format: String(localized: "profile.badge.missions"), item.requiredMissionCount))
                    .font(.app(isKid ? .subtitle : .note))
                    .foregroundStyle(Color.App.Text.secondary)
                if item.isConquered {
                    Label("profile.badge.conquered", systemImage: "checkmark")
                        .font(.app(isKid ? .subtitleStrong : .noteStrong))
                        .foregroundStyle(Color.App.Text.primary)
                } else {
                    Text(String(format: String(localized: "profile.badge.remaining"), remaining))
                        .font(.app(isKid ? .subtitle : .note))
                        .foregroundStyle(Color.App.Text.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppSpacing.lg)
            .background { badgeBackground(isConquered: item.isConquered) }
            .contentShape(RoundedRectangle(cornerRadius: Self.badgeCornerRadius))
        }
        .buttonStyle(ProfileBadgeCellButtonStyle())
        .disabled(!item.isConquered)
        .accessibilityIdentifier("profile.badge.\(item.tier.rawValue)")
        .accessibilityLabel(
            item.isConquered
                ? String(format: String(localized: "profile.badge.a11y_conquered"), name)
                : String(format: String(localized: "profile.badge.a11y_pending"), name, remaining)
        )
        .accessibilityHint(item.isConquered ? Text("profile.badge.a11y_hint") : Text(verbatim: ""))
    }

    /// Conquered: white card. Pending (and skeleton): app background with the dashed separator outline
    /// (Figma EL-defe05b0 — the only non-chalk border, as drawn in Figma).
    @ViewBuilder
    private func badgeBackground(isConquered: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: Self.badgeCornerRadius)
        if isConquered {
            shape.fill(Color.App.Background.card)
        } else {
            shape
                .fill(Color.App.Background.app)
                .overlay {
                    shape.strokeBorder(Color.App.Border.separator, style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                }
        }
    }

    // MARK: Role in the family (adults only)

    private var roleSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("profile.role.section")
                .font(.app(.note))
                .foregroundStyle(Color.App.Text.secondary)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("profile.role.section")

            VStack(spacing: 0) {
                HStack {
                    Text("profile.role.label")
                        .font(.app(.body))
                        .foregroundStyle(Color.App.Text.primary)
                    Spacer()
                    Text(viewModel.roleTitle)
                        .font(.app(.body))
                        .foregroundStyle(Color.App.Text.secondary)
                        .accessibilityIdentifier("profile.role.value")
                }
                .frame(minHeight: 50)
                .padding(.horizontal, AppSpacing.lg)

                if viewModel.canLeaveAdministration {
                    Rectangle()
                        .fill(Color.App.Border.separator)
                        .frame(height: 1)
                    Button {
                        viewModel.isShowingLeaveAdminPlaceholder = true
                    } label: {
                        Text("profile.role.leave_administration")
                            .font(.app(.bodyStrong))
                            .foregroundStyle(Color.App.Text.primary)
                            .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                            .padding(.horizontal, AppSpacing.lg)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("profile.role.leave_button")
                }
            }
            .appCard(cornerRadius: AppRadius.pill)

            Text(viewModel.roleFooter)
                .font(.app(.note))
                .foregroundStyle(Color.App.Text.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("profile.role.footer")
        }
    }

    // MARK: Account (SPEC-022, UX-022 §5.1)

    private var accountSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("account.section.title")
                .font(.app(isKid ? .subtitle : .note))
                .foregroundStyle(Color.App.Text.secondary)
                .accessibilityAddTraits(.isHeader)

            Button(role: .destructive) {
                viewModel.startAccountDeletion()
            } label: {
                Label("account.deletion.entry", systemImage: "trash")
                    .font(.app(isKid ? ProfileTypography.kidsBodyStrong : .bodyStrong))
                    .foregroundStyle(Color.App.System.destructive)
                    .frame(maxWidth: .infinity, minHeight: max(50, minimumTarget), alignment: .leading)
                    .padding(.horizontal, AppSpacing.lg)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .appCard(cornerRadius: AppRadius.pill)
            .accessibilityHint(Text("account.deletion.entry_hint"))
            .accessibilityIdentifier("profile.account.delete_button")
        }
    }

    // MARK: Loading (Figma 907:16513)

    private var skeleton: some View {
        let placeholder = Color.App.Background.cardHighlight
        return VStack(alignment: .leading, spacing: AppSpacing.xl) {
            VStack(spacing: AppSpacing.md) {
                Circle().fill(placeholder).frame(width: 96, height: 96)
                Capsule().fill(placeholder).frame(width: 140, height: 14)
                Capsule().fill(placeholder).frame(width: 200, height: 14)
            }
            .frame(maxWidth: .infinity)
            .padding(AppSpacing.xxl)
            .appCard(cornerRadius: AppRadius.pill)

            Text("profile.badges.section")
                .font(sectionTitleFont)
                .foregroundStyle(Color.App.Text.primary)

            VStack(alignment: .leading, spacing: AppSpacing.md) {
                RoundedRectangle(cornerRadius: AppRadius.banner).fill(placeholder).frame(width: 60, height: 30)
                Capsule().fill(placeholder).frame(width: 200, height: 12)
                Capsule().fill(placeholder).frame(maxWidth: .infinity).frame(height: 12)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppSpacing.xl)
            .appCard(cornerRadius: AppRadius.pill)

            LazyVGrid(columns: gridColumns, spacing: AppSpacing.md) {
                ForEach(0 ..< 4, id: \.self) { _ in
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        Circle().fill(placeholder).frame(width: 40, height: 40)
                        Capsule().fill(placeholder).frame(width: 80, height: 12)
                        Capsule().fill(placeholder).frame(width: 50, height: 12)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(AppSpacing.lg)
                    .background { badgeBackground(isConquered: false) }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("profile.loading")
        .accessibilityIdentifier("profile.loading")
    }

    // MARK: MOD-010 — confirmation for SPEC-003 CA-05

    private var leaveAdministrationConfirmation: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                Text("profile.role.leave_administration")
                    .font(.app(.title3))
                    .foregroundStyle(Color.App.Text.primary)
                    .accessibilityAddTraits(.isHeader)
                Text("profile.role.leave_confirmation.message")
                    .font(.app(.body))
                    .foregroundStyle(Color.App.Text.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(AppSpacing.lg)
                    .appCard(cornerRadius: AppRadius.pill)
                if viewModel.leaveAdministrationFailed {
                    FamilyNoticeCard("profile.role.leave_confirmation.error", tone: .error)
                }
                Button {
                    Task { await viewModel.leaveAdministration() }
                } label: {
                    if viewModel.isLeavingAdministration {
                        ProgressView().tint(Color.App.Text.onAction)
                    } else {
                        Text("profile.role.leave_administration")
                    }
                }
                .buttonStyle(AppPillButtonStyle(kind: .primary))
                .accessibilityLabel("profile.role.leave_administration")
                Button("family.settings.hub.cancel") { viewModel.isShowingLeaveAdminPlaceholder = false }
                    .buttonStyle(AppPillButtonStyle(kind: .secondary))
            }
            .disabled(viewModel.isLeavingAdministration)
            .padding(AppSpacing.xxl)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("profile.role.leave_confirmation")
        }
        .background(Color.App.Background.app.ignoresSafeArea())
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(viewModel.isLeavingAdministration)
    }
}
