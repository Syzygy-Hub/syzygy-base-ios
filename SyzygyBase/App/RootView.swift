import SwiftUI
import SyzygyCore
import syzygy_ui_ios

/// Builds the dependencies, then lets the auth state choose the screen.
struct RootView: View {
    @Environment(\.syzygyTheme) private var theme
    @State private var session: SessionModel?
    @State private var startupFailed = false

    var body: some View {
        ZStack {
            theme.colors.background.ignoresSafeArea()
            content
        }
        .tint(theme.colors.primary)
        .task { await start() }
    }

    @ViewBuilder private var content: some View {
        if startupFailed {
            InlineAlert(message: "The app could not start.", variant: .error)
                .padding(theme.spacing.md)
        } else if let session {
            switch session.phase {
            case .restoring:
                LoadingView()
            case .signedOut:
                LoginView(repository: session.repository)
            case .signedIn:
                HomeView(session: session)
            }
        } else {
            LoadingView()
        }
    }

    private func start() async {
        guard session == nil else { return }
        do {
            let container = await AppDependencies.makeContainer()
            let model = try await container.resolve(SessionModel.self)
            session = model
            await model.start()
        } catch {
            startupFailed = true
        }
    }
}
