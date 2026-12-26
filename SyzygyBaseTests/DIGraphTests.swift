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
        _ = try await container.resolve((any StorageProvider).self)
        _ = try await container.resolve(UserDefaultsStorageProvider.self)
        _ = try await container.resolve((any NetworkClientProtocol).self)
        _ = try await container.resolve(SyzygyAuthProvider.self)
        _ = try await container.resolve(AuthenticatedNetworkClient.self)
        _ = try await container.resolve(AuthRepository.self)
        _ = try await container.resolve(SessionModel.self)
        _ = try await container.resolve(EventBus.self)
        _ = try await container.resolve(Router.self)
        _ = try await container.resolve(DefaultScheduler.self)
        _ = try await container.resolve(AppLifecycleTracker.self)
        _ = try await container.resolve(InMemoryFeatureFlagProvider.self)
    }

    @Test func configurationIsPublished() async throws {
        let container = await AppDependencies.makeContainer(config: liveConfig, storage: MemoryStorage())
        let registry = try await container.resolve(ConfigRegistry.self)

        #expect(try registry.get(AppConfig.apiBaseURLKey) == liveConfig.apiBaseURL)
    }
}
