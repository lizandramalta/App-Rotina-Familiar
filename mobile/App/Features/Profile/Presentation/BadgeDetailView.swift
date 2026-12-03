import SwiftUI

/// TEL-054 — Detalhe do marco, high fidelity (Figma 907:16264 standard variant: 907:16562 adult,
/// 907:16659 skeleton, 907:17197 Kids).
struct BadgeDetailView: View {
    @State private var viewModel: BadgeDetailViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dismiss) private var dismiss

    init(viewModel: BadgeDetailViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    private var isKid: Bool { viewModel.isKid }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                Button { dismiss() } label: {
                    ProfileBackButtonLabel(size: isKid ? 56 : 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("family.tasks.back")
                .accessibilityIdentifier("profile.badge_detail.back")

                header

                switch viewModel.state {
                case .loading:
                    sectionTitle
                    skeleton
                case .error:
                    ProfileErrorCard(
                        messageKey: "profile.badge_detail.error",
                        messageIdentifier: "profile.badge_detail.error",
                        retryIdentifier: "profile.badge_detail.retry",
                        minimumTarget: isKid ? 56 : 44
                    ) {
                        Task { await viewModel.load() }
                    }
                case .loaded:
                    sectionTitle
                    missionList
                }
            }
            .padding(.horizontal, AppSpacing.xxl)
            .padding(.top, AppSpacing.sm)
            .padding(.bottom, AppSpacing.xxxl)
            .frame(maxWidth: horizontalSizeClass == .regular ? 600 : .infinity)
            .frame(maxWidth: .infinity)
        }
        .background(Color.App.Background.app.ignoresSafeArea())
        .navigationTitle("")
        .toolbar(.hidden, for: .navigationBar)
        .task { await viewModel.load() }
        .navigationDestination(item: $viewModel.selectedMission) { mission in
            missionPlaceholder(mission)
                .hidesAppTabBar()
        }
    }

    /// Medal and title straight on the app background — no card (907:16577 / 907:17203).
    private var header: some View {
        HStack(alignment: .center, spacing: AppSpacing.base) {
            ProfileMedalView(isConquered: true, size: 56)
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(viewModel.headerTitle)
                    .font(.app(.title1))
                    .foregroundStyle(Color.App.Text.primary)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("profile.badge_detail.title")
                Text(viewModel.awardedDateText)
                    .font(.app(isKid ? .body : .subtitle))
                    .foregroundStyle(Color.App.Text.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("profile.badge_detail.awarded_at")
            }
        }
    }

    private var sectionTitle: some View {
        Text(viewModel.sectionTitle)
            .font(.app(isKid ? .title2 : .title3))
            .foregroundStyle(Color.App.Text.primary)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("profile.badge_detail.section")
    }

    private var separator: some View {
        Rectangle()
            .fill(Color.App.Border.separator)
            .frame(height: 1)
    }

    // MARK: Missions (907:16586 / 907:17212)

    private var missionList: some View {
        VStack(spacing: 0) {
            ForEach(Array(viewModel.missions.enumerated()), id: \.element.id) { index, mission in
                if index > 0 { separator }
                Button {
                    viewModel.selectedMission = mission
                } label: {
                    HStack(spacing: AppSpacing.md) {
                        VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                            Text(mission.title)
                                .font(.app(isKid ? ProfileTypography.kidsBody : .body))
                                .foregroundStyle(Color.App.Text.primary)
                                .multilineTextAlignment(.leading)
                            Text(viewModel.completedDateText(for: mission))
                                .font(.app(isKid ? .subtitle : .note))
                                .foregroundStyle(Color.App.Text.secondary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.forward")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.App.Text.secondary.opacity(0.6))
                            .accessibilityHidden(true)
                    }
                    .padding(.horizontal, AppSpacing.lg)
                    .padding(.vertical, isKid ? AppSpacing.base : 10)
                    .frame(minHeight: isKid ? 56 : 52)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("profile.badge_detail.mission_row")
            }
        }
        .appCard(cornerRadius: AppRadius.pill)
    }

    // MARK: Loading (907:16659)

    private var skeleton: some View {
        let placeholder = Color.App.Background.cardHighlight
        return VStack(spacing: 0) {
            ForEach(0 ..< 6, id: \.self) { index in
                if index > 0 { separator }
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    RoundedRectangle(cornerRadius: 6).fill(placeholder).frame(width: 200, height: 14)
                    RoundedRectangle(cornerRadius: 6).fill(placeholder).frame(width: 120, height: 10)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, AppSpacing.lg)
                .padding(.vertical, AppSpacing.base)
            }
        }
        .appCard(cornerRadius: AppRadius.pill)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("profile.badge_detail.loading_date")
        .accessibilityIdentifier("profile.badge_detail.loading")
    }

    /// Typed stand-in for TEL-021 (Missão), owned by another spec. Keeps the native bar so "back" returns here.
    private func missionPlaceholder(_ mission: ContributingMission) -> some View {
        ContentUnavailableView {
            Label(mission.title, systemImage: "star")
        } description: {
            Text("destination.contentPending")
        }
        .background(Color.App.Background.app.ignoresSafeArea())
        .navigationTitle(mission.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .accessibilityIdentifier("profile.badge_detail.mission_placeholder")
    }
}
