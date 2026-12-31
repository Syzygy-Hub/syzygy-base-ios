import SwiftUI
import SyzygyCore
import syzygy_ui_ios

extension EnvironmentValues {
    /// The app's DI container, for screens that resolve their own view model.
    @Entry var container: Container?
}

/// The navigation shell: builds the dependencies, then shows the current route.
struct RootView: View {
    @Environment(\.syzygyTheme) private var theme
    @State private var container: Container?
    @State private var navigator: Navigator?
    @State private var startupFailed = false

    var body: some View {
        ZStack {
            theme.colors.background.ignoresSafeArea()
            if let navigator {
                NavigationStack(path: Binding(get: { navigator.path }, set: { navigator.show($0) })) {
                    screen(.start)
                        .navigationDestination(for: AppRoute.self) { screen($0) }
                }
                .environment(navigator)
                .environment(\.container, container)
            } else if startupFailed {
                InlineAlert(message: "The app could not start.", variant: .error)
                    .padding(theme.spacing.md)
            }
        }
        .tint(theme.colors.primary)
        .task { await start() }
    }

    private func screen(_ route: AppRoute) -> some View {
        ZStack {
            theme.colors.background.ignoresSafeArea()
            switch route {
            case .start: StartView()
            }
        }
    }

    private func start() async {
        guard navigator == nil else { return }
        do {
            let dependencies = await AppDependencies.makeContainer()
            navigator = try await dependencies.resolve(Navigator.self)
            container = dependencies
        } catch {
            startupFailed = true
        }
    }
}
