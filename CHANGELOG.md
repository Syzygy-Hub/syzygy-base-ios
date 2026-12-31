# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [3.5.7] - 2027-01-01

### Added
- AI layer with the fake provider and in-memory memory, set up in the composition root
- Online/offline detector and debug-console analytics
- Navigation shell on Core's `Router`, and a blank start screen
- README guide to the structure and to adding a first feature
- The lifecycle tracker is created at start-up, and uncaught Objective-C exceptions reach the crash reporter

### Changed
- Libraries are at exactly 3.5.7
- **Breaking:** the template is now a skeleton. The full app is in `syzygy-example-ios`
- `setup.sh` accepts names containing "Syzygy" unless they contain `SyzygyBase` or name a Syzygy module, and refuses `syzygy` and `syzygyhub` identifier segments
- `setup.sh` allows names of up to 40 characters (was 30)
- Release builds accept only an `https` server address; debug builds also accept `http` to `localhost` or `127.0.0.1`
- Tokens are refreshed over `https` only, in debug builds too

### Removed
- **Breaking:** the sign-in, home and settings screens, their logic, the demo account and their tests

### Fixed
- Broken contributing link in the README
- The README no longer says releases are published automatically
- CI no longer skips a UI test target that does not exist

## [3.5.0] - 2026-12-26

### Added
- Real sign-in through Services: login, refresh and logout endpoints, Keychain storage, session restore
- Demo account for debug builds with no server configured
- Settings screen, crash-reporting hook, dev and prod configuration, placeholder app icons
- Unit tests for authentication and the DI container
- CI job that tests `setup.sh`

### Changed
- **Breaking:** Syzygy libraries at exactly 3.5.0
- **Breaking:** iOS 17.0 is the minimum (the project was set to 26.5)
- **Breaking:** `setup.sh` takes `--name` and `--id` (was a single name)
- **Breaking:** `AppDependencies.container` is replaced by the async `makeContainer()`
- **Breaking:** no default server; set `apiBaseURL` in `AppConfig`
- Screens use Syzygy UI components and follow the system light or dark appearance

### Removed
- **Breaking:** the AI layer dependency
- **Breaking:** the mock auth types, app colour and font tokens, string and view extensions, and setup stubs
- Template UI test target
- Personal signing team ID

## [3.0.0] - 2026-10-06

### Added
- All 5 Syzygy layers declared as dependencies at v3.0.0 (Foundation, Core, Services, AI, UI)
- Core DI Container wiring for Logger, NetworkClient, AuthProvider, StorageProvider, StateStore, EventBus, Router, Scheduler, FeatureFlagProvider, ConfigRegistry, AppLifecycleTracker
- SyzygyThemeProvider wrapping the app root
- Hub reusable CI workflow (ios-ci.yml@main)
- SwiftLint configuration
- syzygy.yml layer manifest

### Changed
- Bundle ID renamed from com.aks.Boilerplate to com.syzygyhub.base
- App name renamed from Boilerplate to SyzygyBase
- Version set to 3.0.0

### Removed
- Inline CI workflow (ios.yml) replaced by Hub reusable workflow
- Local shadow copies of NetworkClient, APIError, KeychainManager, AppColors, AppFonts
- Hand-rolled DI singleton replaced by Core DI Container

[3.5.7]: https://github.com/Syzygy-Hub/syzygy-base-ios/compare/3.5.0...3.5.7
[3.5.0]: https://github.com/Syzygy-Hub/syzygy-base-ios/compare/3.0.0...3.5.0
[3.0.0]: https://github.com/Syzygy-Hub/syzygy-base-ios/releases/tag/3.0.0
