import Foundation

/// How sign-in works in this build.
nonisolated enum AuthMode: Equatable, Sendable {
    /// Talk to the server at this base URL.
    case live(baseURL: URL)
    /// Debug builds without a base URL: a fake server inside the app.
    case demo
    /// Release builds without a usable base URL: sign-in is refused.
    case unconfigured

    static func resolve(apiBaseURL: String, isDebugBuild: Bool) -> AuthMode {
        let text = apiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty {
            return isDebugBuild ? .demo : .unconfigured
        }
        guard let url = URL(string: text),
              let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme),
              url.host?.isEmpty == false else {
            return .unconfigured
        }
        return .live(baseURL: url)
    }

    var baseURL: URL? {
        switch self {
        case .live(let url): url
        // A reserved domain: the demo transport never sends anything.
        case .demo: URL(string: "https://demo.invalid")
        case .unconfigured: nil
        }
    }

    func url(for path: String) -> String? {
        baseURL?.appendingPathComponent(path).absoluteString
    }
}
