import Foundation
import SyzygyCore
import SyzygyFoundation
import SyzygyServices
@testable import SyzygyBase

/// In-memory stand-in for the Keychain.
actor MemoryStorage: StorageProvider {
    private var values: [String: Data] = [:]

    var isEmpty: Bool { values.isEmpty }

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

/// A scripted server that records what it receives.
final class StubServer: NetworkClientProtocol, @unchecked Sendable {
    enum Reply: Sendable {
        case tokens(expiresIn: Int = 3600)
        case status(Int)
        case offline
    }

    private let lock = NSLock()
    private var replies: [String: Reply]
    private var received: [NetworkRequest] = []

    init(_ replies: [String: Reply] = [:]) {
        self.replies = replies
    }

    var requests: [NetworkRequest] { lock.withLock { received } }

    func set(_ reply: Reply, for path: String) {
        lock.withLock { replies[path] = reply }
    }

    func execute(_ request: NetworkRequest) async throws -> NetworkResponse {
        let reply = lock.withLock { () -> Reply in
            received.append(request)
            return replies.first { request.url.hasSuffix($0.key) }?.value ?? .status(404)
        }
        switch reply {
        case .tokens(let expiresIn):
            let json = #"{"access_token":"a1","refresh_token":"r1","expires_in":\#(expiresIn)}"#
            return NetworkResponse(statusCode: 200, data: Data(json.utf8), headers: [:])
        case .status(let code):
            throw NetworkServiceError(code: .unknown, message: "HTTP \(code)", statusCode: code)
        case .offline:
            throw NetworkServiceError(code: .networkUnavailable, message: "offline")
        }
    }

    func dispose() {}
}

let liveConfig = AppConfig(environment: .debug, apiBaseURL: "https://api.example.test")

/// The parts of one app launch.
@MainActor
struct Launch {
    let container: Container
    let session: SessionModel
    let repository: AuthRepository

    init(
        config: AppConfig = liveConfig,
        isDebugBuild: Bool = true,
        storage: MemoryStorage,
        server: StubServer?
    ) async throws {
        container = await AppDependencies.makeContainer(
            config: config, isDebugBuild: isDebugBuild, storage: storage, transport: server
        )
        session = try await container.resolve(SessionModel.self)
        repository = session.repository
        await session.start()
    }

    /// Phase changes arrive on the main queue, so give them a moment.
    func reaches(_ phase: SessionModel.Phase) async -> Bool {
        for _ in 0..<200 {
            if session.phase == phase { return true }
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
        return false
    }
}
