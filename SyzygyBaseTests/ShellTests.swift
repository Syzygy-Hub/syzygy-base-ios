import Foundation
import SyzygyCore
import SyzygyFoundation
import SyzygyServices
import Testing
import UIKit
@testable import SyzygyBase

@MainActor
struct ShellTests {

    @Test(arguments: ["", "  ", "not a url", "ftp://example.test"])
    func unusableBaseURLsAreIgnored(text: String) {
        #expect(AppConfig(environment: .debug, apiBaseURL: text).baseURL(isDebugBuild: true) == nil)
    }

    @Test(arguments: ["http://localhost:8080", "http://127.0.0.1:8080/v1", "HTTP://LOCALHOST"])
    func onlyDebugBuildsAcceptHTTPToThisDevice(text: String) {
        let config = AppConfig(environment: .debug, apiBaseURL: text)
        #expect(config.baseURL(isDebugBuild: true) != nil)
        #expect(config.baseURL(isDebugBuild: false) == nil)
    }

    @Test(arguments: [
        "http://api.example.test", "http://192.168.1.5:8080", "http://127.0.0.2", "http://localhost.example.test",
        "http://localhost@example.test"
    ])
    func otherHTTPServersAreRefusedInEveryBuild(text: String) {
        let config = AppConfig(environment: .debug, apiBaseURL: text)
        #expect(config.baseURL(isDebugBuild: true) == nil)
        #expect(config.baseURL(isDebugBuild: false) == nil)
    }

    @Test func httpsServersAreAcceptedInEveryBuild() {
        #expect(liveConfig.baseURL(isDebugBuild: true) != nil)
        #expect(liveConfig.baseURL(isDebugBuild: false) != nil)
    }

    @Test func refreshUsesTheBaseURL() async throws {
        let server = StubServer()
        let provider = try await signedIn(config: liveConfig, server: server)

        _ = try? await provider.refresh()

        #expect(server.requests.map(\.url) == ["https://api.example.test/auth/refresh"])
    }

    @Test func noBaseURLMeansNoRefresh() async throws {
        let server = StubServer()
        let provider = try await signedIn(config: .prod, server: server)

        _ = try? await provider.refresh()

        #expect(server.requests.isEmpty)
    }

    @Test(arguments: [true, false])
    func theRefreshTokenIsNotSentOverHTTP(isDebugBuild: Bool) async throws {
        let server = StubServer()
        let config = AppConfig(environment: .debug, apiBaseURL: "http://localhost:8080")
        let container = await AppDependencies.makeContainer(
            config: config, isDebugBuild: isDebugBuild, storage: MemoryStorage(), transport: server
        )
        let provider = try await container.resolve(SyzygyAuthProvider.self)
        provider.authenticate(token: expiredToken)
        await provider.waitForPendingWrites()

        _ = try? await provider.refresh()

        #expect(server.requests.isEmpty)
    }

    @Test func theLifecycleTrackerExistsFromStartUp() async throws {
        let container = await AppDependencies.makeContainer(config: liveConfig, storage: MemoryStorage())
        NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
        let tracker = try await container.resolve(AppLifecycleTracker.self)
        #expect(tracker.currentState == .background)
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    @Test func uncaughtExceptionsReachTheCrashReporter() async {
        _ = await AppDependencies.makeContainer(config: liveConfig, storage: MemoryStorage())
        #expect(NSGetUncaughtExceptionHandler() != nil)

        let reporter = RecordingCrashReporter()
        UncaughtExceptions.forward(to: reporter)
        UncaughtExceptions.report(NSException(name: .rangeException, reason: "too far"))

        #expect(reporter.crashes == ["NSRangeException: too far"])
    }

    @Test func navigatorKeepsTheRouterInStep() {
        let router = Router()
        let navigator = Navigator(router: router)
        #expect(router.stackDepth == 1)

        navigator.open(.start)
        #expect(router.stackDepth == 2)

        navigator.show([])
        #expect(navigator.path.isEmpty)
        #expect(router.stackDepth == 1)

        navigator.back()
        #expect(router.stackDepth == 1)
    }

    @Test func routeGuardsBlockScreens() {
        let router = Router()
        let navigator = Navigator(router: router)
        router.addGuard(BlockEverything())

        #expect(!navigator.open(.start))

        navigator.show([.start])
        #expect(navigator.path.isEmpty)
        #expect(router.stackDepth == 1)
    }

    private func signedIn(config: AppConfig, server: StubServer) async throws -> SyzygyAuthProvider {
        let container = await AppDependencies.makeContainer(
            config: config, storage: MemoryStorage(), transport: server
        )
        let provider = try await container.resolve(SyzygyAuthProvider.self)
        provider.authenticate(token: expiredToken)
        await provider.waitForPendingWrites()
        return provider
    }
}

nonisolated private struct BlockEverything: RouteGuard {
    func canNavigate(to route: any Route) -> Bool { false }
}
