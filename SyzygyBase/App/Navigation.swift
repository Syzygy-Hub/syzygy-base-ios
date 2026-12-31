import Observation
import SyzygyCore

/// Every screen the app can show. Add a case for each new one.
nonisolated enum AppRoute: Route, Hashable {
    case start

    var path: String {
        switch self {
        case .start: "start"
        }
    }

    var parameters: [String: String] { [:] }
}

/// Drives the `NavigationStack` through Core's `Router`, so route guards apply to every screen.
@Observable
final class Navigator {
    /// The screens above the start screen.
    private(set) var path: [AppRoute] = []
    private let router: Router

    init(router: Router) {
        self.router = router
        router.push(AppRoute.start)
    }

    /// Shows a screen. Returns `false` when a route guard blocks it.
    @discardableResult
    func open(_ route: AppRoute) -> Bool {
        guard router.push(route) else { return false }
        path.append(route)
        return true
    }

    /// Goes back one screen. Does nothing on the start screen.
    func back() {
        guard !path.isEmpty else { return }
        router.pop()
        path.removeLast()
    }

    /// Applies a change made by the `NavigationStack`: the back button, a swipe or a link.
    func show(_ newPath: [AppRoute]) {
        let kept = zip(path, newPath).prefix { $0 == $1 }.count
        while path.count > kept {
            back()
        }
        for route in newPath.dropFirst(kept) where !open(route) {
            break
        }
    }
}
