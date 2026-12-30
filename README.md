[![iOS](https://img.shields.io/badge/iOS-Swift-7F77DD?style=flat)](https://developer.apple.com/ios/) [![Swift](https://img.shields.io/badge/Swift-6.0-1D9E75?logo=swift&logoColor=white&style=flat)](https://swift.org) [![CI](https://img.shields.io/github/actions/workflow/status/Syzygy-Hub/syzygy-base-ios/ci.yml?label=ci&style=flat)](https://github.com/Syzygy-Hub/syzygy-base-ios/actions/workflows/ci.yml) [![Version](https://img.shields.io/badge/version-3.5.7-D85A30?style=flat)](https://github.com/Syzygy-Hub/syzygy-base-ios/releases) [![License](https://img.shields.io/badge/License-MIT-green?style=flat)](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Syzygy-Hub/.github/main/brand/assets/banners/syzygy-banner-dark-1200.png">
  <img src="https://raw.githubusercontent.com/Syzygy-Hub/.github/main/brand/assets/banners/syzygy-banner-light-1200.png" alt="Syzygy" width="600">
</picture>

# syzygy-base-ios

A skeleton iOS app built on the Syzygy libraries, with every layer wired and no features of its own.

## About

Base holds the folders, the start-up, every layer (Foundation, Core, Services, UI and AI) set up in one place, and one blank start screen with the app's name. Copy it, rename it with `setup.sh` and add your first feature. [syzygy-example-ios](https://github.com/Syzygy-Hub/syzygy-example-ios) is the same skeleton grown into a full app.

## Platforms

| Platform | Min Version | Package Manager | Status |
|---|---|---|---|
| iOS | 17.0+ | SPM | ✅ Supported |

## Requirements

- iOS 17.0+
- Swift 6.0+
- Xcode 16.0+

## Installation

```sh
git clone https://github.com/Syzygy-Hub/syzygy-base-ios.git
cd syzygy-base-ios
```

Then open `SyzygyBase.xcodeproj` (or your renamed project) and run. Xcode fetches the packages.

### Before 3.5.7 is published

The project pins the libraries at 3.5.0, and this code needs 3.5.7. Until the 3.5.7 libraries are published, build through a workspace that adds local clones of them: they then replace the pinned versions. In Xcode, choose **File > New > Workspace**, save it as `SyzygyBaseLocal.xcworkspace` in this folder, and add `SyzygyBase.xcodeproj` and the folders of the five library clones (`syzygy-foundation-ios`, `syzygy-core-ios`, `syzygy-services-ios`, `syzygy-ui-ios`, `syzygy-ai-ios`). Git ignores `*Local.xcworkspace`.

## Architecture

```
Config/                  Info.plist additions
SyzygyBase/
├── SyzygyBaseApp.swift  Entry point and theme
├── App/                 Settings, composition root, navigation shell, crash-reporting and analytics hooks
├── Features/            One folder per feature; only the blank start screen for now
└── Assets.xcassets      Colours and app icons
SyzygyBaseTests/         Unit tests
```

Your screens use view models, which use Services and AI, which build on Core and Foundation. `AppDependencies` is the one place that creates the implementations; everything else asks the container for them.

**Start-up order:**

1. `SyzygyBaseApp` puts `RootView` inside `SyzygyThemeProvider`; the default theme follows light and dark.
2. `RootView` calls `AppDependencies.makeContainer()`, which registers in this order: logging and configuration, storage and networking, auth, app machinery, AI, your features.
3. `RootView` resolves the `Navigator`, which puts `AppRoute.start` on Core's `Router`.
4. A `NavigationStack` shows `StartView`. Nothing is requested and nothing is sent.

Registrations are lazy: each object is created the first time it is resolved, except the crash reporter and the lifecycle tracker, which are created at start-up. Uncaught Objective-C exceptions are passed to the crash reporter; Swift runtime traps are not caught.

## Contents

| Type | What it is for |
|---|---|
| `Logger` | Logging. Prints in debug builds only. |
| `ConfigRegistry` | Typed settings; holds `api_base_url`. |
| `any CrashReporter` | `NoOpCrashReporter`. Register your vendor's here; uncaught Objective-C exceptions reach it. Never pass it tokens or request bodies. |
| `any AnalyticsProvider` | `LoggerAnalytics`: events go to the debug console only. |
| `any StorageProvider` | Keychain, for tokens and secrets. |
| `UserDefaultsStorageProvider` | Preferences. |
| `any NetworkClientProtocol` | `URLSessionNetworkClient`. |
| `any ConnectivityProvider` | Online or offline, from `NWPathConnectivityProvider`. |
| `SyzygyAuthProvider` | Tokens and auth state. Refreshes at `POST {base}/auth/refresh`, only when an `https` base URL is set. |
| `AuthenticatedNetworkClient` | Use it for your API: adds the token, for your server's host only, and refreshes it. |
| `EventBus` | Events between features. |
| `Router`, `Navigator` | The screen stack and its guards. |
| `DefaultScheduler` | Delayed work. |
| `AppLifecycleTracker` | Foreground and background. Created at start-up. |
| `InMemoryFeatureFlagProvider` | Feature flags. |
| `any LLMProvider` | `FakeLLMProvider`: a stand-in on the device, with no key and no network. |
| `any MemoryManager` | `InMemoryMemoryManager`. |

Nothing signs in yet. A sign-in feature passes its tokens to `SyzygyAuthProvider.authenticate(token:)` and calls `restore()` at launch.

## Usage

### setup.sh

Run it once, on a clean checkout:

```sh
./setup.sh --name "My App" --id com.example.myapp
```

It sets the display name and bundle identifier and renames the project, targets and folders (`MyApp` here). The name takes letters, digits and spaces (40 at most); the identifier takes letters, digits and dots. A name containing `SyzygyBase` or matching a Syzygy package, and identifiers under `syzygy` or `syzygyhub`, are refused.

### Core pieces

Each is ready to resolve. `events`, `registry`, `flags`, `scheduler`, `tracker` and `router` below are the resolved objects.

```swift
// Event bus: keep the token for as long as you want the events.
struct NameChanged: Sendable { let name: String }
let token = events.subscribe(to: NameChanged.self) { event in print(event.name) }
events.publish(NameChanged(name: "Sam"))

// Configuration registry
let baseURL = try registry.get(AppConfig.apiBaseURLKey)

// Feature flags
let newHome = FeatureFlag(key: "new_home", defaultValue: false)
flags.setValue(true, for: newHome)
let isOn = try flags.value(for: newHome)

// Scheduler: cancel the handle to stop it.
let handle = scheduler.schedule(after: .seconds(2)) { print("later") }

// Lifecycle tracker: it has been following the app since start-up.
if tracker.currentState == .active { print("in the foreground") }

// Router: a guard can block any screen. `Navigator` pushes through it.
struct StartOnly: RouteGuard {
    func canNavigate(to route: any Route) -> Bool { route.path == "start" }
}
router.addGuard(StartOnly())
```

### Add your first feature

A greeting screen that asks the (fake) model for a line.

1. **State**: `SyzygyBase/Features/Greeting/GreetingModel.swift`.

   ```swift
   import Observation
   import SyzygyAI

   @Observable
   final class GreetingModel {
       private(set) var greeting = ""
       private let llm: any LLMProvider

       init(llm: any LLMProvider) {
           self.llm = llm
       }

       func load() async {
           let request = LLMRequest(messages: [LLMMessage(role: .user, content: "Say hello")], model: "fake")
           greeting = (try? await llm.complete(request).content) ?? "Something went wrong."
       }
   }
   ```

2. **Screen**: `SyzygyBase/Features/Greeting/GreetingView.swift`.

   ```swift
   import SwiftUI
   import SyzygyCore
   import syzygy_ui_ios

   struct GreetingView: View {
       @Environment(\.container) private var container
       @Environment(\.syzygyTheme) private var theme
       @State private var model: GreetingModel?

       var body: some View {
           Text(model?.greeting ?? "")
               .font(theme.typography.body)
               .foregroundStyle(theme.colors.textPrimary)
               .padding(theme.spacing.md)
               .task {
                   model = try? await container?.resolve(GreetingModel.self)
                   await model?.load()
               }
       }
   }
   ```

3. **Registration**: in `AppDependencies.registerFeatures(in:)`.

   ```swift
   await container.register(GreetingModel.self, lifetime: .transient) { resolver in
       await GreetingModel(llm: try await resolver.resolve((any LLMProvider).self))
   }
   ```

4. **Route**: in `App/Navigation.swift` add `case greeting` to `AppRoute` and `case .greeting: "greeting"` to `path`. In `RootView.screen(_:)` add `case .greeting: GreetingView()`. Then link to it from `StartView`, above the app name:

   ```swift
   NavigationLink("Say hello", value: AppRoute.greeting)
   ```

   In code, use `@Environment(Navigator.self) private var navigator` and `navigator.open(.greeting)`.

5. **Test**: `SyzygyBaseTests/GreetingTests.swift`. Add `GreetingModel` to `DIGraphTests` too.

   ```swift
   import SyzygyAI
   import Testing
   @testable import SyzygyBase

   @MainActor
   struct GreetingTests {
       @Test func loadsAGreeting() async {
           let model = GreetingModel(llm: FakeLLMProvider(delayMs: 0))
           await model.load()
           #expect(!model.greeting.isEmpty)
       }
   }
   ```

### Configuration

Set `apiBaseURL` in `SyzygyBase/App/AppConfig.swift`: `dev` is used by Debug builds, `prod` by Release builds. It is empty by default and the app runs without it. Release builds accept `https` only; Debug builds also accept `http` to `localhost` or `127.0.0.1`. Any other address counts as not set. The access token is only ever attached over `https`.

### Release builds

- Choose your team under **Signing & Capabilities**; the project ships without one.
- Release builds write no logs and need no configuration to launch.
- Replace the placeholder icons in `Assets.xcassets/AppIcon.appiconset`.

## Contributing

Follow the [Syzygy engineering standards](https://github.com/Syzygy-Hub/.github/blob/main/CONTRIBUTING.md). Open a branch, make your changes, and submit a pull request against `main`.

## Releases

1. Create a `release/X.X.X` branch.
2. Bump `version` in `syzygy.yml`, the project's `MARKETING_VERSION` and the Version badge.
3. Update `CHANGELOG.md`.
4. Open a pull request against `main` and merge it once CI passes.
5. Push the tag: `git tag X.X.X` and `git push origin X.X.X`.
6. Create the GitHub Release by hand: this repo has no release workflow.

See the [Syzygy release standard](https://github.com/Syzygy-Hub/.github/blob/main/engineering/standards/release-standard.md).

## License

MIT. Copyright (c) 2026 [Ayush Kumar Sethi](https://github.com/aks5686). See [LICENSE](LICENSE).
