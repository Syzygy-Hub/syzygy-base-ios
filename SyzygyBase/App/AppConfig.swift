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

    /// The key under which `apiBaseURL` is published in the `ConfigRegistry`.
    static let apiBaseURLKey = ConfigKey<String>(name: "api_base_url", defaultValue: "")
}
