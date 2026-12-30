import Foundation
import SyzygyAI
import SyzygyCore
import SyzygyFoundation
import SyzygyServices

/// The composition root: every layer is set up here, in one order.
/// Logging and configuration, storage and networking, auth, app machinery, AI, then your features.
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
        await registerInfrastructure(in: container, config: config, isDebugBuild: isDebugBuild)
        await registerData(in: container, storage: storage, transport: transport)
        await registerAuth(in: container, config: config, isDebugBuild: isDebugBuild)
        await registerAppServices(in: container)
        await registerAI(in: container)
        await registerFeatures(in: container)
        await start(container)
        return container
    }

    /// What has to exist from launch; everything else is created on first use.
    private static func start(_ container: Container) async {
        if let reporter = try? await container.resolve((any CrashReporter).self) {
            UncaughtExceptions.forward(to: reporter)
        }
        // Created now, so that no lifecycle change is missed.
        _ = try? await container.resolve(AppLifecycleTracker.self)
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
        await container.register((any AnalyticsProvider).self, lifetime: .singleton) { resolver in
            LoggerAnalytics(logger: try await resolver.resolve(Logger.self))
        }
    }

    private static func registerData(
        in container: Container,
        storage: (any StorageProvider)?,
        transport: (any NetworkClientProtocol)?
    ) async {
        // Secure storage, for tokens and secrets.
        await container.register((any StorageProvider).self, lifetime: .singleton) { _ in
            let bundleID = Bundle.main.bundleIdentifier ?? "app"
            return storage ?? KeychainStorageProvider(service: "\(bundleID).session")
        }
        // Plain storage, for preferences.
        await container.register(UserDefaultsStorageProvider.self, lifetime: .singleton) { _ in
            UserDefaultsStorageProvider()
        }
        await container.register((any NetworkClientProtocol).self, lifetime: .singleton) { resolver in
            if let transport { return transport }
            return URLSessionNetworkClient(logger: try await resolver.resolve(Logger.self))
        }
        await container.register((any ConnectivityProvider).self, lifetime: .singleton) { _ in
            NWPathConnectivityProvider()
        }
    }

    private static func registerAuth(in container: Container, config: AppConfig, isDebugBuild: Bool) async {
        let baseURL = config.baseURL(isDebugBuild: isDebugBuild)
        await container.register(SyzygyAuthProvider.self, lifetime: .singleton) { resolver in
            // Without an https base URL there is no endpoint, so tokens are never refreshed.
            let refresh = baseURL.flatMap {
                $0.isHTTPS
                    ? TokenRefreshConfig(endpoint: $0.appendingPathComponent("auth/refresh").absoluteString)
                    : nil
            }
            return SyzygyAuthProvider(
                storage: try await resolver.resolve((any StorageProvider).self),
                refreshConfig: refresh,
                networkClient: try await resolver.resolve((any NetworkClientProtocol).self),
                logger: try await resolver.resolve(Logger.self)
            )
        }
        // Use this client for your own API calls: it adds the access token and refreshes it.
        await container.register(AuthenticatedNetworkClient.self, lifetime: .singleton) { resolver in
            AuthenticatedNetworkClient(
                base: try await resolver.resolve((any NetworkClientProtocol).self),
                auth: try await resolver.resolve(SyzygyAuthProvider.self),
                allowedHosts: baseURL?.host.map { [$0] } ?? []
            )
        }
    }

    private static func registerAppServices(in container: Container) async {
        await container.register(EventBus.self, lifetime: .singleton) { _ in EventBus() }
        await container.register(Router.self, lifetime: .singleton) { _ in Router() }
        await container.register(Navigator.self, lifetime: .singleton) { resolver in
            await Navigator(router: try await resolver.resolve(Router.self))
        }
        await container.register(DefaultScheduler.self, lifetime: .singleton) { _ in DefaultScheduler() }
        await container.register(AppLifecycleTracker.self, lifetime: .singleton) { _ in
            await AppLifecycleTracker.fromNotificationCenter()
        }
        await container.register(InMemoryFeatureFlagProvider.self, lifetime: .singleton) { _ in
            InMemoryFeatureFlagProvider()
        }
    }

    private static func registerAI(in container: Container) async {
        // A stand-in that runs on the device. Nothing is sent anywhere.
        await container.register((any LLMProvider).self, lifetime: .singleton) { _ in
            FakeLLMProvider()
        }
        await container.register((any MemoryManager).self, lifetime: .singleton) { _ in
            InMemoryMemoryManager()
        }
    }

    /// Register your features' view models and repositories here.
    private static func registerFeatures(in container: Container) async {
    }
}
