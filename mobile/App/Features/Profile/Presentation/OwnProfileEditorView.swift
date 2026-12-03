import PhotosUI
import SwiftUI
import UIKit

/// MOD-009 — Editar perfil, high fidelity (Figma 907:16264 standard variant: 907:16707 adult, 907:17168 Kids;
/// states 907:16831 uploading, 907:16875 photo error, 907:16931 invalid, 907:16998 offline, 907:17029 discard).
struct OwnProfileEditorView: View {
    @Bindable var viewModel: OwnProfileEditorViewModel
    @State private var pickerItem: PhotosPickerItem?
    @State private var isPhotoDialogPresented = false
    @State private var isPhotosPickerPresented = false
    @State private var isCameraPresented = false
    @FocusState private var focusedField: Field?

    private enum Field {
        case name
        case nickname
    }

    /// Figma adult text field radius (52 pt tall capsule-like field; no matching `AppRadius` token).
    private static let adultFieldCornerRadius: CGFloat = 26

    private var isKid: Bool { viewModel.isKid }
    private var controlSize: CGFloat { isKid ? 56 : 44 }
    private var isCameraAvailable: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }
    private var fieldForeground: Color { viewModel.isSaving ? Color.App.Text.secondary : Color.App.Text.primary }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollView {
                VStack(alignment: .leading, spacing: isKid ? AppSpacing.xxl : AppSpacing.xl) {
                    if let banner = viewModel.bannerError {
                        errorBanner(banner)
                    }
                    if !isKid {
                        Text("profile.edit.subtitle")
                            .font(.app(.subtitle))
                            .foregroundStyle(Color.App.Text.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                    }
                    photoBlock.frame(maxWidth: .infinity)
                    if !isKid { nameField }
                    nicknameField
                }
                .padding(.horizontal, AppSpacing.xxl)
                .padding(.top, AppSpacing.md)
                .padding(.bottom, AppSpacing.xxxl)
                .frame(maxWidth: 540)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color.App.Background.app.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationSizing(.form)
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(viewModel.hasUnsavedChanges || viewModel.isSaving)
        .confirmationDialog("profile.edit.photo_dialog_title", isPresented: $isPhotoDialogPresented, titleVisibility: .hidden) {
            if isCameraAvailable {
                Button("profile.edit.photo_take") { isCameraPresented = true }
            }
            Button("profile.edit.photo_pick") { isPhotosPickerPresented = true }
            if viewModel.currentMediaID != nil {
                Button("profile.edit.photo_remove", role: .destructive) { viewModel.removePhoto() }
            }
            Button("profile.edit.photo_dialog_cancel", role: .cancel) {}
        }
        .photosPicker(isPresented: $isPhotosPickerPresented, selection: $pickerItem, matching: .images)
        .fullScreenCover(isPresented: $isCameraPresented) {
            CameraPicker { data in
                isCameraPresented = false
                guard let data else { return }
                Task { await viewModel.selectPhoto(from: data) }
            }
            .ignoresSafeArea()
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    await viewModel.selectPhoto(from: data)
                } else {
                    viewModel.reportPhotoSelectionFailure()
                }
                pickerItem = nil
            }
        }
        .confirmationDialog(
            "profile.edit.discard_title",
            isPresented: $viewModel.isShowingDiscardConfirmation,
            titleVisibility: .visible
        ) {
            Button("profile.edit.discard_confirm", role: .destructive) { viewModel.confirmDiscard() }
                .accessibilityIdentifier("profile.edit.discard_confirm")
            Button("profile.edit.discard_cancel", role: .cancel) {}
                .accessibilityIdentifier("profile.edit.discard_cancel")
        } message: {
            Text("profile.edit.discard_message")
        }
    }

    // MARK: Top bar (907:16721 adult / 907:17171 Kids)

    private var topBar: some View {
        HStack(spacing: AppSpacing.md) {
            Button {
                viewModel.requestClose()
            } label: {
                circleLabel(systemImage: "xmark", fill: Color.App.Background.card, foreground: Color.App.Text.primary)
                    .opacity(viewModel.isSaving ? 0.45 : 1)
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isSaving)
            .accessibilityLabel("profile.edit.close")
            .accessibilityIdentifier("profile.edit.close")

            Text("profile.edit.title")
                .font(.app(isKid ? ProfileTypography.kidsBodyStrong : .bodyStrong))
                .foregroundStyle(Color.App.Text.primary)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)

            Button {
                Task { await viewModel.save() }
            } label: {
                saveLabel
            }
            .buttonStyle(.plain)
            .disabled(!viewModel.canSave)
            .accessibilityLabel(viewModel.isSaving ? "profile.edit.saving" : "profile.edit.save")
            .accessibilityHint("profile.edit.save_hint")
            .accessibilityIdentifier("profile.edit.save")
        }
        .padding(.top, AppSpacing.lg)
        .padding(.horizontal, AppSpacing.lg)
        .padding(.bottom, AppSpacing.sm)
    }

    @ViewBuilder
    private var saveLabel: some View {
        let isActive = viewModel.canSave || viewModel.isSaving
        let fill = isActive ? Color.App.Action.primary : Color.App.Background.card
        if viewModel.isSaving {
            ProgressView()
                .tint(Color.App.Text.onAction)
                .frame(width: controlSize, height: controlSize)
                .background(fill, in: Circle())
        } else {
            circleLabel(
                systemImage: "checkmark",
                fill: fill,
                foreground: isActive ? Color.App.Text.onAction : Color.App.Text.secondary
            )
        }
    }

    private func circleLabel(systemImage: String, fill: Color, foreground: Color) -> some View {
        Image(systemName: systemImage)
            .font(.system(size: isKid ? 22 : 18, weight: .semibold))
            .foregroundStyle(foreground)
            .frame(width: controlSize, height: controlSize)
            .background(fill, in: Circle())
            .contentShape(Circle())
    }

    // MARK: Banner (907:16998)

    private func errorBanner(_ banner: EditorBanner) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.system(size: 20))
                .foregroundStyle(Color.App.Text.primary)
                .accessibilityHidden(true)
            Text(banner == .network ? "profile.edit.error_network" : "profile.edit.error_unavailable")
                .font(.app(.subtitle))
                .foregroundStyle(Color.App.Text.primary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(AppSpacing.base)
        .appCard(cornerRadius: AppRadius.sheet)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("profile.edit.error_banner")
    }

    // MARK: Photo (907:16731 adult / 907:17180 Kids)

    private var hasPhoto: Bool { viewModel.currentAvatarData.flatMap(UIImage.init(data:)) != nil }

    private var photoBlock: some View {
        VStack(spacing: AppSpacing.sm) {
            ProfileAvatarView(imageData: viewModel.currentAvatarData, size: 96)
                .overlay {
                    if viewModel.isUploadingPhoto {
                        Circle().fill(Color.App.Background.app.opacity(0.55))
                        ProgressView().tint(Color.App.Text.primary)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isImage)
                .accessibilityLabel(hasPhoto ? "profile.avatar.photo" : "profile.avatar.default")

            photoButton

            Text(isKid ? "profile.edit.photo_caption_kids" : "profile.edit.photo_caption")
                .font(.app(isKid ? .subtitle : .note))
                .foregroundStyle(Color.App.Text.secondary)
                .multilineTextAlignment(.center)

            if viewModel.isUploadingPhoto {
                HStack(spacing: 6) {
                    ProgressView().tint(Color.App.Text.primary)
                    Text("profile.edit.photo_uploading")
                        .font(.app(.subtitle))
                        .foregroundStyle(Color.App.Text.secondary)
                        .accessibilityIdentifier("profile.edit.photo_uploading")
                }
                Button("profile.edit.photo_cancel_upload") { viewModel.cancelPhotoUpload() }
                    .font(.app(.subtitleStrong))
                    .foregroundStyle(Color.App.Text.primary)
                    .padding(.horizontal, AppSpacing.lg)
                    .frame(minHeight: controlSize)
                    .background(Color.App.Background.card, in: Capsule())
                    .contentShape(Capsule())
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("profile.edit.photo_cancel_upload")
            }

            if let error = viewModel.photoError {
                photoErrorCard(error)
            }
        }
    }

    private var photoButton: some View {
        let isBusy = viewModel.isUploadingPhoto || viewModel.isSaving
        return Button {
            isPhotoDialogPresented = true
        } label: {
            Text(viewModel.currentMediaID == nil ? "profile.edit.photo_add" : "profile.edit.photo_change")
                .font(.app(isKid ? ProfileTypography.kidsBodyStrong : .bodyStrong))
                .foregroundStyle(viewModel.isUploadingPhoto ? Color.App.Text.secondary : Color.App.Text.primary)
                .padding(.horizontal, isKid ? ProfileEditPillLabel.kidsHorizontalPadding : 0)
                .frame(minWidth: 44, minHeight: controlSize)
                .background(isKid ? Color.App.Background.card : Color.clear, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
        .accessibilityIdentifier("profile.edit.photo_button")
    }

    private func photoErrorCard(_ error: PhotoErrorState) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: AppSpacing.sm) {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.App.Text.primary)
                    .accessibilityHidden(true)
                Text(photoErrorMessage(error))
                    .font(.app(.subtitle))
                    .foregroundStyle(Color.App.Text.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("profile.edit.photo_error")
            }

            HStack(spacing: AppSpacing.sm) {
                switch error {
                case .uploadFailed:
                    Button("profile.edit.photo_retry") { Task { await viewModel.retryPhotoUpload() } }
                        .buttonStyle(primaryCompactStyle)
                        .accessibilityIdentifier("profile.edit.photo_retry")
                    Button("profile.edit.photo_keep") { viewModel.keepCurrentPhoto() }
                        .font(.app(.subtitleStrong))
                        .foregroundStyle(Color.App.Text.primary)
                        .padding(.horizontal, AppSpacing.lg)
                        .frame(minHeight: controlSize)
                        .background(Color.App.Background.app, in: Capsule())
                        .contentShape(Capsule())
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("profile.edit.photo_keep")
                case .formatUnsupported, .tooLarge:
                    Button("profile.edit.photo_choose_another") {
                        viewModel.keepCurrentPhoto()
                        isPhotoDialogPresented = true
                    }
                    .buttonStyle(primaryCompactStyle)
                    .accessibilityIdentifier("profile.edit.photo_choose_another")
                case .processingNotReady:
                    Button("profile.edit.photo_retry") { Task { await viewModel.save() } }
                        .buttonStyle(primaryCompactStyle)
                        .accessibilityIdentifier("profile.edit.photo_retry")
                }
            }
            .disabled(viewModel.isSaving)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppSpacing.base)
        .appCard(cornerRadius: AppRadius.sheet)
    }

    private var primaryCompactStyle: ProfileCompactPillButtonStyle {
        ProfileCompactPillButtonStyle(kind: .primary, minimumHeight: controlSize)
    }

    private func photoErrorMessage(_ error: PhotoErrorState) -> LocalizedStringKey {
        switch error {
        case .uploadFailed: "profile.edit.error_photo_upload"
        case .formatUnsupported: "profile.edit.error_photo_format"
        case .tooLarge: "profile.edit.error_photo_too_large"
        case .processingNotReady: "profile.edit.error_photo_processing"
        }
    }

    // MARK: Fields (907:16739 name, 907:16745 / 907:16931 label, 907:17188 Kids nickname)

    private var nameField: some View {
        let isInvalid = viewModel.nameError != nil
        return VStack(alignment: .leading, spacing: 6) {
            Text("profile.edit.name_label")
                .font(.app(.note))
                .foregroundStyle(Color.App.Text.secondary)

            fieldContainer(isInvalid: isInvalid) {
                TextField("profile.edit.name_label", text: $viewModel.name, prompt: prompt("profile.edit.name_label"))
                    .font(.app(.body))
                    .foregroundStyle(fieldForeground)
                    .textContentType(.name)
                    .focused($focusedField, equals: .name)
                    .disabled(viewModel.isSaving)
                    .accessibilityIdentifier("profile.edit.name")
            }

            if let error = viewModel.nameError {
                Text(error == .required ? "onboarding.profile.name.error_required" : "onboarding.profile.name.error_invalid")
                    .font(.app(.noteStrong))
                    .foregroundStyle(Color.App.Text.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("profile.edit.name_error")
            }

            HStack {
                Spacer()
                Text(verbatim: "\(viewModel.name.count)/60")
                    .font(.app(isInvalid ? .noteStrong : .note))
                    .foregroundStyle(isInvalid ? Color.App.Text.primary : Color.App.Text.secondary)
            }
        }
    }

    private var nicknameField: some View {
        let isInvalid = viewModel.nicknameError != nil
        return VStack(alignment: .leading, spacing: 6) {
            Text(isKid ? "profile.edit.nickname_label_kids" : "profile.edit.nickname_label")
                .font(.app(isKid ? .bodyStrong : .note))
                .foregroundStyle(isKid ? Color.App.Text.primary : Color.App.Text.secondary)

            fieldContainer(isInvalid: isInvalid) {
                TextField(
                    isKid ? "profile.edit.nickname_label_kids" : "profile.edit.nickname_placeholder",
                    text: $viewModel.nickname,
                    prompt: prompt(isKid ? "profile.edit.nickname_label_kids" : "profile.edit.nickname_placeholder")
                )
                .font(.app(isKid ? ProfileTypography.kidsBody : .body))
                .foregroundStyle(fieldForeground)
                .focused($focusedField, equals: .nickname)
                .disabled(viewModel.isSaving)
                .accessibilityIdentifier("profile.edit.nickname")
            }

            if isInvalid {
                Text(isKid ? "profile.edit.nickname_error_kids" : "profile.edit.nickname_error")
                    .font(.app(isKid ? .subtitleStrong : .noteStrong))
                    .foregroundStyle(Color.App.Text.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("profile.edit.nickname_error")
            }

            HStack(alignment: .firstTextBaseline) {
                Text(isKid ? "profile.edit.nickname_help_kids" : "profile.edit.nickname_help")
                    .font(.app(isKid ? .subtitle : .note))
                    .foregroundStyle(Color.App.Text.secondary)
                Spacer(minLength: AppSpacing.sm)
                Text(verbatim: "\(viewModel.nicknameNonWhitespaceCount)/20")
                    .font(.app(counterTypography(isInvalid: isInvalid)))
                    .foregroundStyle(isInvalid ? Color.App.Text.primary : Color.App.Text.secondary)
                    .accessibilityIdentifier("profile.edit.nickname_counter")
            }
        }
    }

    /// Placeholder in `Text.secondary`: the system placeholder gray is too faint on the white field.
    private func prompt(_ key: LocalizedStringKey) -> Text {
        Text(key).foregroundStyle(Color.App.Text.secondary)
    }

    private func counterTypography(isInvalid: Bool) -> AppTypography {
        switch (isKid, isInvalid) {
        case (true, true): .subtitleStrong
        case (true, false): .subtitle
        case (false, true): .noteStrong
        case (false, false): .note
        }
    }

    /// Adult: 52 pt field on the white card (chalk `Border.card`), 2 pt `Action.primary` chalk outline when invalid.
    /// Kids: 56 pt field with the 2 pt `Action.primary` chalk outline. Invalid adds the trailing alert symbol.
    private func fieldContainer(isInvalid: Bool, @ViewBuilder content: () -> some View) -> some View {
        let radius = isKid ? AppRadius.card : Self.adultFieldCornerRadius
        let shape = RoundedRectangle(cornerRadius: radius)
        return HStack(spacing: AppSpacing.sm) {
            content()
            if isInvalid {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.App.Text.primary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, isKid ? AppSpacing.lg : AppSpacing.base)
        .frame(height: isKid ? 56 : 52)
        .modifier(FieldSurface(shape: shape, radius: radius, isOutlined: isKid || isInvalid))
    }
}

/// Field background: the standard white card, plus the 2 pt `Action.primary` chalk outline when outlined.
/// One view structure for both states — branching would rebuild the TextField and drop keyboard focus the
/// moment the field turns invalid. Same shape, width and seed, so the outline grains cover the card border's.
private struct FieldSurface: ViewModifier {
    let shape: RoundedRectangle
    let radius: CGFloat
    let isOutlined: Bool

    func body(content: Content) -> some View {
        content
            .appCard(cornerRadius: radius)
            .chalkStrokeBorder(shape, color: isOutlined ? Color.App.Action.primary : .clear, lineWidth: 2)
    }
}

/// Camera capture for "Tirar foto"; returns the raw JPEG, which the normalizer then resizes and strips.
struct CameraPicker: UIViewControllerRepresentable {
    let onFinish: (Data?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onFinish: (Data?) -> Void

        init(onFinish: @escaping (Data?) -> Void) {
            self.onFinish = onFinish
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            let image = info[.originalImage] as? UIImage
            onFinish(image?.jpegData(compressionQuality: 0.9))
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onFinish(nil)
        }
    }
}
