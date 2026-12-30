import Foundation
import SyzygyCore
import SyzygyFoundation

/// Per-environment settings. Debug builds use `dev`, release builds use `prod`.
nonisolated struct AppConfig: Equatable, Sendable {
    let environment: SyzygyEnvironment
    /// Your server, for example "https://api.example.com". Empty means not configured.
    let apiBaseURL: String

    static let dev = AppConfig(environment: .debug, apiBaseURL: "")
    static let prod = AppConfig(environment: .production, apiBaseURL: "")

    static var isDebugBuild: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }

    static var current: AppConfig { isDebugBuild ? dev : prod }

    /// `apiBaseURL` as a URL, or `nil` when it is empty or not usable. Release builds accept `https`
    /// only; debug builds also accept `http` to this device (`localhost` or `127.0.0.1`).
    func baseURL(isDebugBuild: Bool = AppConfig.isDebugBuild) -> URL? {
        let text = apiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: text),
              url.isHTTPS || (isDebugBuild && url.isLocalHTTP),
              url.host?.isEmpty == false else {
            return nil
        }
        return url
    }

    /// The key under which `apiBaseURL` is published in the `ConfigRegistry`.
    static let apiBaseURLKey = ConfigKey<String>(name: "api_base_url", defaultValue: "")
}

extension URL {
    /// Tokens are sent only to `https` addresses.
    nonisolated var isHTTPS: Bool { scheme?.lowercased() == "https" }

    /// `http` that never leaves this device.
    nonisolated var isLocalHTTP: Bool {
        scheme?.lowercased() == "http" && ["localhost", "127.0.0.1"].contains(host?.lowercased())
    }
}
