import Foundation
import SyzygyCore
import SyzygyFoundation
import SyzygyServices
import Testing
@testable import SyzygyBase

@MainActor
struct AuthTests {

    @Test func successSignsIn() async throws {
        let storage = MemoryStorage()
        let server = StubServer(["/auth/login": .tokens()])
        let app = try await Launch(storage: storage, server: server)
        #expect(app.session.phase == .signedOut)

        try await app.repository.login(email: "a@b.co", password: "secret")

        #expect(await app.reaches(.signedIn))
        #expect(await !storage.isEmpty)
        let request = try #require(server.requests.first)
        #expect(request.url == "https://api.example.test/auth/login")
        let body = try #require(request.body)
        let json = try JSONSerialization.jsonObject(with: body) as? [String: String]
        #expect(json == ["email": "a@b.co", "password": "secret"])
    }

    @Test(arguments: [
        (StubServer.Reply.status(401), AuthError.invalidCredentials),
        (.status(500), .server),
        (.offline, .offline)
    ])
    func failuresAreReported(reply: StubServer.Reply, expected: AuthError) async throws {
        let app = try await Launch(storage: MemoryStorage(), server: StubServer(["/auth/login": reply]))
        await #expect(throws: expected) {
            try await app.repository.login(email: "a@b.co", password: "nope")
        }
        #expect(app.session.phase == .signedOut)
    }

    @Test func sessionIsRestoredAtLaunch() async throws {
        let storage = MemoryStorage()
        let server = StubServer(["/auth/login": .tokens()])
        let first = try await Launch(storage: storage, server: server)
        try await first.repository.login(email: "a@b.co", password: "secret")

        let second = try await Launch(storage: storage, server: server)

        #expect(second.session.phase == .signedIn)
    }

    @Test func rejectedRefreshAtLaunchSignsOut() async throws {
        let storage = MemoryStorage()
        let server = StubServer(["/auth/login": .tokens(expiresIn: -60), "/auth/refresh": .status(401)])
        let first = try await Launch(storage: storage, server: server)
        try await first.repository.login(email: "a@b.co", password: "secret")

        let second = try await Launch(storage: storage, server: server)

        #expect(await second.reaches(.signedOut))
    }

    @Test func rejectedRefreshDuringARequestSignsOut() async throws {
        let server = StubServer([
            "/auth/login": .tokens(),
            "/auth/refresh": .status(401),
            "/me": .status(401)
        ])
        let app = try await Launch(storage: MemoryStorage(), server: server)
        try await app.repository.login(email: "a@b.co", password: "secret")
        #expect(await app.reaches(.signedIn))
        let client = try await app.container.resolve(AuthenticatedNetworkClient.self)

        await #expect(throws: NetworkServiceError.self) {
            try await client.execute(NetworkRequest(url: "https://api.example.test/me", method: .get))
        }

        #expect(await app.reaches(.signedOut))
        let sent = server.requests.first { $0.url.hasSuffix("/me") }
        #expect(sent?.headers["Authorization"] == "Bearer a1")
    }

    @Test(arguments: [StubServer.Reply.offline, .status(500), .status(503)])
    func unrejectedRefreshFailureKeepsTheSession(reply: StubServer.Reply) async throws {
        let server = StubServer(["/auth/login": .tokens(expiresIn: -60), "/auth/refresh": reply])
        let storage = MemoryStorage()
        let first = try await Launch(storage: storage, server: server)
        try await first.repository.login(email: "a@b.co", password: "secret")
        let second = try await Launch(storage: storage, server: server)
        let provider = try await second.container.resolve(SyzygyAuthProvider.self)

        await #expect(throws: NetworkServiceError.self) {
            try await provider.refresh()
        }

        #expect(await second.reaches(.signedIn))
        #expect(await !storage.isEmpty)
        #expect(server.requests.contains { $0.url.hasSuffix("/auth/refresh") })
    }

    @Test func logoutWorksOffline() async throws {
        let storage = MemoryStorage()
        let server = StubServer(["/auth/login": .tokens(), "/auth/logout": .offline])
        let app = try await Launch(storage: storage, server: server)
        try await app.repository.login(email: "a@b.co", password: "secret")
        #expect(await app.reaches(.signedIn))

        await app.session.logout()

        #expect(await app.reaches(.signedOut))
        #expect(await storage.isEmpty)
        #expect(server.requests.last?.headers["Authorization"] == "Bearer a1")
    }

    @Test func demoAcceptsOnlyTheDemoAccount() async throws {
        let app = try await Launch(config: .dev, storage: MemoryStorage(), server: nil)
        #expect(app.repository.mode == .demo)
        await #expect(throws: AuthError.invalidCredentials) {
            try await app.repository.login(email: "demo@syzygy.dev", password: "wrong")
        }

        try await app.repository.login(email: "demo@syzygy.dev", password: "demo1234")

        #expect(await app.reaches(.signedIn))
    }

    @Test func releaseRefusesDemo() async throws {
        let app = try await Launch(config: .prod, isDebugBuild: false, storage: MemoryStorage(), server: nil)
        #expect(app.repository.mode == .unconfigured)

        await #expect(throws: AuthError.notConfigured) {
            try await app.repository.login(email: "demo@syzygy.dev", password: "demo1234")
        }

        #expect(app.session.phase == .signedOut)
        #expect(AuthError.notConfigured.errorDescription == "API base URL not configured.")
    }

    @Test func modeResolution() throws {
        #expect(AuthMode.resolve(apiBaseURL: "", isDebugBuild: true) == .demo)
        #expect(AuthMode.resolve(apiBaseURL: "  ", isDebugBuild: false) == .unconfigured)
        #expect(AuthMode.resolve(apiBaseURL: "not a url", isDebugBuild: true) == .unconfigured)
        let url = try #require(URL(string: "https://api.example.test/v1"))
        let mode = AuthMode.resolve(apiBaseURL: url.absoluteString, isDebugBuild: false)
        #expect(mode == .live(baseURL: url))
        #expect(mode.url(for: "auth/login") == "https://api.example.test/v1/auth/login")
    }
}
