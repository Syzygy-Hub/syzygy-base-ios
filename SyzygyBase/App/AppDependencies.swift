import Foundation
import SyzygyCore
import SyzygyFoundation
import SyzygyServices

/// Builds the app's DI container. All registrations live here, in one order:
/// logging and configuration, storage and networking, auth, then app machinery.
nonisolated enum AppDependencies {

    /// Registers everything. Await it before resolving.
    ///
    /// - Parameters:
    ///   - storage: Replaces the Keychain, for tests.
    ///   - transport: Replaces the network, for tests.
    static func makeContainer(
        config: AppConfig = .current,
        isDebugBuild: Bool = AppConfig.isDebugBuild,
        storage: (any StorageProvider)? = nil,
        transport: (any NetworkClientProtocol)? = nil
    ) async -> Container {
        let container = Container()
        let mode = AuthMode.resolve(apiBaseURL: config.apiBaseURL, isDebugBuild: isDebugBuild)
        await registerInfrastructure(in: container, config: config, isDebugBuild: isDebugBuild)
        await registerData(in: container, mode: mode, storage: storage, transport: transport)
        await registerAuth(in: container, mode: mode)
        await registerAppServices(in: container)
        return container
    }

    private static func registerInfrastructure(
        in container: Container,
        config: AppConfig,
        isDebugBuild: Bool
    ) async {
        await container.register(Logger.self, lifetime: .singleton) { _ in
            let logger = Logger()
            // Release builds have no destination, so nothing is printed.
            if isDebugBuild {
                logger.addDestination(ConsoleLogDestination(), minLevel: .debug)
            }
            return logger
        }
        await container.register(ConfigRegistry.self, lifetime: .singleton) { _ in
            let registry = ConfigRegistry(environment: config.environment)
            registry.set(AppConfig.apiBaseURLKey, value: config.apiBaseURL)
            return registry
        }
        await container.register((any CrashReporter).self, lifetime: .singleton) { _ in
            NoOpCrashReporter()
        }
    }

    private static func registerData(
        in container: Container,
        mode: AuthMode,
        storage: (any StorageProvider)?,
        transport: (any NetworkClientProtocol)?
    ) async {
        await container.register((any StorageProvider).self, lifetime: .singleton) { _ in
            // Demo sessions are kept apart, so a release build can never restore one.
            let bundleID = Bundle.main.bundleIdentifier ?? "app"
            let suffix = mode == .demo ? "demo" : "session"
            return storage ?? KeychainStorageProvider(service: "\(bundleID).\(suffix)")
        }
        await container.register(UserDefaultsStorageProvider.self, lifetime: .singleton) { _ in
            UserDefaultsStorageProvider()
        }
        await container.register((any NetworkClientProtocol).self, lifetime: .singleton) { resolver in
            if let transport { return transport }
            #if DEBUG
            if mode == .demo { return DemoAuthTransport() }
            #endif
            let logger = try await resolver.resolve(Logger.self)
            return URLSessionNetworkClient(logger: logger)
        }
    }

    private static func registerAuth(in container: Container, mode: AuthMode) async {
        await container.register(SyzygyAuthProvider.self, lifetime: .singleton) { resolver in
            SyzygyAuthProvider(
                storage: try await resolver.resolve((any StorageProvider).self),
                refreshConfig: mode.url(for: "auth/refresh").map { TokenRefreshConfig(endpoint: $0) },
                networkClient: try await resolver.resolve((any NetworkClientProtocol).self),
                logger: try await resolver.resolve(Logger.self)
            )
        }
        // Use this client for your own API calls: it adds the access token and refreshes it.
        await container.register(AuthenticatedNetworkClient.self, lifetime: .singleton) { resolver in
            AuthenticatedNetworkClient(
                base: try await resolver.resolve((any NetworkClientProtocol).self),
                auth: try await resolver.resolve(SyzygyAuthProvider.self),
                allowedHosts: mode.baseURL?.host.map { [$0] } ?? []
            )
        }
        await container.register(AuthRepository.self, lifetime: .singleton) { resolver in
            AuthRepository(
                mode: mode,
                provider: try await resolver.resolve(SyzygyAuthProvider.self),
                network: try await resolver.resolve((any NetworkClientProtocol).self),
                crashReporter: try await resolver.resolve((any CrashReporter).self)
            )
        }
        await container.register(SessionModel.self, lifetime: .singleton) { resolver in
            await SessionModel(
                provider: try await resolver.resolve(SyzygyAuthProvider.self),
                repository: try await resolver.resolve(AuthRepository.self)
            )
        }
    }

    private static func registerAppServices(in container: Container) async {
        await container.register(EventBus.self, lifetime: .singleton) { _ in EventBus() }
        await container.register(Router.self, lifetime: .singleton) { _ in Router() }
        await container.register(DefaultScheduler.self, lifetime: .singleton) { _ in DefaultScheduler() }
        await container.register(AppLifecycleTracker.self, lifetime: .singleton) { _ in
            await AppLifecycleTracker.fromNotificationCenter()
        }
        await container.register(InMemoryFeatureFlagProvider.self, lifetime: .singleton) { _ in
            InMemoryFeatureFlagProvider()
        }
    }
}
