import SyzygyCore
import SyzygyFoundation

/// Analytics for development: events go to the logger, which only prints in debug builds.
/// Register your vendor's `AnalyticsProvider` in `AppDependencies` to replace it.
nonisolated struct LoggerAnalytics: AnalyticsProvider {
    let logger: Logger

    func track(_ event: AnalyticsEvent) {
        logger.log(.debug, "analytics event \(event.name)", metadata: event.properties.mapValues { "\($0)" })
    }

    // The user ID and traits are personal data, so they are not written to the log.
    func identify(userId: String, traits: [String: AnalyticsValue]) {
        logger.log(.debug, "analytics identify")
    }

    func reset() {
        logger.log(.debug, "analytics reset")
    }
}
