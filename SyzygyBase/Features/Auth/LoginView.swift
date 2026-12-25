import SwiftUI
import syzygy_ui_ios

struct LoginView: View {
    @Environment(\.syzygyTheme) private var theme
    @State private var viewModel: LoginViewModel

    init(repository: AuthRepository) {
        _viewModel = State(initialValue: LoginViewModel(repository: repository))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: theme.spacing.md) {
                header
                modeNotice
                TextInput(label: "Email", text: $viewModel.email, placeholder: "you@example.com")
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureInput(label: "Password", text: $viewModel.password)
                    .textContentType(.password)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if let message = viewModel.error?.errorDescription {
                    InlineAlert(message: message, variant: .error)
                }
                PrimaryButton("Sign In", isLoading: viewModel.isLoading, action: submit)
                    .disabled(!viewModel.isFormValid)
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
        }
        .onSubmit(submit)
        .scrollDismissesKeyboard(.interactively)
    }

    private var header: some View {
        VStack(spacing: theme.spacing.sm) {
            Image(systemName: "lock.shield.fill")
                .font(theme.typography.largeTitle)
                .foregroundStyle(theme.colors.primary)
                .accessibilityHidden(true)
            Text("Welcome Back")
                .font(theme.typography.title)
                .foregroundStyle(theme.colors.textPrimary)
        }
        .padding(.vertical, theme.spacing.xl)
    }

    @ViewBuilder private var modeNotice: some View {
        switch viewModel.mode {
        case .demo:
            InlineAlert(message: "Demo mode", variant: .info)
        case .unconfigured:
            InlineAlert(message: AuthError.notConfigured.errorDescription ?? "", variant: .warning)
        case .live:
            EmptyView()
        }
    }

    private func submit() {
        Task { await viewModel.login() }
    }
}
