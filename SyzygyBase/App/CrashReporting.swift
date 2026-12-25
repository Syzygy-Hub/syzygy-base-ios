import Foundation
import SyzygyServices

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
