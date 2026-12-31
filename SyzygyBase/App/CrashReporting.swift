import Foundation
import SyzygyServices

/// Passes uncaught Objective-C exceptions to the crash reporter. Swift runtime traps (a failed
/// force unwrap, an index out of range, `fatalError`) are not exceptions and are not caught: your
/// vendor's SDK has to catch those.
nonisolated enum UncaughtExceptions {
    private static let lock = NSLock()
    // Guarded by `lock`.
    nonisolated(unsafe) private static var reporter: (any CrashReporter)?
    nonisolated(unsafe) private static var previous: (@convention(c) (NSException) -> Void)?
    nonisolated(unsafe) private static var isInstalled = false

    static func forward(to newReporter: any CrashReporter) {
        lock.withLock {
            reporter = newReporter
            guard !isInstalled else { return }
            isInstalled = true
            previous = NSGetUncaughtExceptionHandler()
            NSSetUncaughtExceptionHandler { exception in
                UncaughtExceptions.report(exception)
                UncaughtExceptions.lock.withLock { UncaughtExceptions.previous }?(exception)
            }
        }
    }

    static func report(_ exception: NSException) {
        lock.withLock { reporter }?.reportCrash(
            message: "\(exception.name.rawValue): \(exception.reason ?? "")",
            metadata: [:]
        )
    }
}

/// The crash-reporting hook. It does nothing: register your vendor's implementation of
/// `CrashReporter` in `AppDependencies`. Never pass it tokens, passwords or request bodies.
nonisolated struct NoOpCrashReporter: CrashReporter {
    func recordError(_ error: any Error, metadata: [String: String]) {}
    func reportCrash(message: String, metadata: [String: String]) {}
    func setUserContext(userId: String, email: String?) {}
    func setMetadata(key: String, value: String) {}
    func leaveBreadcrumb(message: String, metadata: [String: String]?) {}
    func clearBreadcrumbs() {}
}
