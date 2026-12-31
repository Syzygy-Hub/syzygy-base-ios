import Foundation
import SyzygyFoundation
import SyzygyServices
@testable import SyzygyBase

/// In-memory stand-in for the Keychain.
actor MemoryStorage: StorageProvider {
    private var values: [String: Data] = [:]

    func get<T: Codable & Sendable>(_ key: StorageKey<T>) async throws -> T? {
        try values[key.identifier].map { try JSONDecoder().decode(T.self, from: $0) } ?? key.defaultValue
    }

    func set<T: Codable & Sendable>(_ value: T, for key: StorageKey<T>) async throws {
        values[key.identifier] = try JSONEncoder().encode(value)
    }

    func remove<T: Codable & Sendable>(_ key: StorageKey<T>) async throws {
        values[key.identifier] = nil
    }

    func clear() async throws {
        values = [:]
    }
}

/// A server that records what it receives and answers every request with 500.
final class StubServer: NetworkClientProtocol, @unchecked Sendable {
    private let lock = NSLock()
    private var received: [NetworkRequest] = []

    var requests: [NetworkRequest] { lock.withLock { received } }

    func execute(_ request: NetworkRequest) async throws -> NetworkResponse {
        lock.withLock { received.append(request) }
        throw NetworkServiceError(code: .unknown, message: "HTTP 500", statusCode: 500)
    }

    func dispose() {}
}

let liveConfig = AppConfig(environment: .debug, apiBaseURL: "https://api.example.test")

var expiredToken: AuthToken {
    let now = SyzygyTimestamp.now().millisecondsSinceEpoch
    return AuthToken(
        accessToken: "access",
        refreshToken: "refresh",
        expiresAt: SyzygyTimestamp(millisecondsSinceEpoch: now - 60_000)
    )
}

nonisolated final class RecordingCrashReporter: CrashReporter, @unchecked Sendable {
    private let lock = NSLock()
    private var messages: [String] = []

    var crashes: [String] { lock.withLock { messages } }

    func recordError(_ error: any Error, metadata: [String: String]) {}
    func reportCrash(message: String, metadata: [String: String]) { lock.withLock { messages.append(message) } }
    func setUserContext(userId: String, email: String?) {}
    func setMetadata(key: String, value: String) {}
    func leaveBreadcrumb(message: String, metadata: [String: String]?) {}
    func clearBreadcrumbs() {}
}
