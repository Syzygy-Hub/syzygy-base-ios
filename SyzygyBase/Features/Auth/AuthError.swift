import Foundation

/// Why signing in failed, in words fit for the login screen.
nonisolated enum AuthError: LocalizedError, Equatable, Sendable {
    case notConfigured
    case invalidCredentials
    case offline
    case server

    var errorDescription: String? {
        switch self {
        case .notConfigured: "API base URL not configured."
        case .invalidCredentials: "Wrong email or password."
        case .offline: "You appear to be offline. Check your connection and try again."
        case .server: "The server had a problem. Please try again later."
        }
    }
}
