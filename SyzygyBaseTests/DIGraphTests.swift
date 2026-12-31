import SyzygyAI
import SyzygyCore
import SyzygyFoundation
import SyzygyServices
import Testing
@testable import SyzygyBase

@MainActor
struct DIGraphTests {

    @Test(arguments: [liveConfig, AppConfig.dev, AppConfig.prod])
    func everyRegisteredTypeResolves(config: AppConfig) async throws {
        let container = await AppDependencies.makeContainer(config: config, storage: MemoryStorage())

        _ = try await container.resolve(Logger.self)
        _ = try await container.resolve(ConfigRegistry.self)
        _ = try await container.resolve((any CrashReporter).self)
        _ = try await container.resolve((any AnalyticsProvider).self)
        _ = try await container.resolve((any StorageProvider).self)
        _ = try await container.resolve(UserDefaultsStorageProvider.self)
        _ = try await container.resolve((any NetworkClientProtocol).self)
        _ = try await container.resolve((any ConnectivityProvider).self)
        _ = try await container.resolve(SyzygyAuthProvider.self)
        _ = try await container.resolve(AuthenticatedNetworkClient.self)
        _ = try await container.resolve(EventBus.self)
        _ = try await container.resolve(Router.self)
        _ = try await container.resolve(Navigator.self)
        _ = try await container.resolve(DefaultScheduler.self)
        _ = try await container.resolve(AppLifecycleTracker.self)
        _ = try await container.resolve(InMemoryFeatureFlagProvider.self)
        _ = try await container.resolve((any LLMProvider).self)
        _ = try await container.resolve((any MemoryManager).self)
    }

    @Test func configurationIsPublished() async throws {
        let container = await AppDependencies.makeContainer(config: liveConfig, storage: MemoryStorage())
        let registry = try await container.resolve(ConfigRegistry.self)

        #expect(try registry.get(AppConfig.apiBaseURLKey) == liveConfig.apiBaseURL)
    }

    @Test func aiIsTheFakeAndSendsNothing() async throws {
        let server = StubServer()
        let container = await AppDependencies.makeContainer(
            config: liveConfig, storage: MemoryStorage(), transport: server
        )
        let llm = try await container.resolve((any LLMProvider).self)
        #expect(llm is FakeLLMProvider)

        let request = LLMRequest(messages: [LLMMessage(role: .user, content: "Hi")], model: "fake")
        let response = try await llm.complete(request)

        #expect(response.providerName == "fake")
        #expect(server.requests.isEmpty)
    }
}
