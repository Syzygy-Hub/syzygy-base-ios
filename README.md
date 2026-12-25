[![iOS](https://img.shields.io/badge/iOS-Swift-7F77DD?style=flat)](https://developer.apple.com/ios/) [![Swift](https://img.shields.io/badge/Swift-6.0-1D9E75?logo=swift&logoColor=white&style=flat)](https://swift.org) [![CI](https://img.shields.io/github/actions/workflow/status/Syzygy-Hub/syzygy-base-ios/ci.yml?label=ci&style=flat)](https://github.com/Syzygy-Hub/syzygy-base-ios/actions/workflows/ci.yml) [![Version](https://img.shields.io/badge/version-3.5.0-D85A30?style=flat)](https://github.com/Syzygy-Hub/syzygy-base-ios/releases) [![License](https://img.shields.io/badge/License-MIT-green?style=flat)](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Syzygy-Hub/.github/main/brand/assets/banners/syzygy-banner-dark-1200.png">
  <img src="https://raw.githubusercontent.com/Syzygy-Hub/.github/main/brand/assets/banners/syzygy-banner-light-1200.png" alt="Syzygy" width="600">
</picture>

# syzygy-base-ios

A template iOS app with real sign-in, built on the Syzygy libraries (Foundation, Core, Services and UI, all at 3.5.0).

## Requirements

- iOS 17.0+
- Xcode 16.0+ (Swift 6)

## Getting started

1. Clone the repo:
   ```sh
   git clone https://github.com/Syzygy-Hub/syzygy-base-ios.git
   cd syzygy-base-ios
   ```
2. Optional: make it your app, once, on a clean checkout:
   ```sh
   ./setup.sh --name "My App" --id com.example.myapp
   ```
   This sets the display name and bundle identifier and renames the project, targets and folders (`MyApp` here). The name takes letters, digits and spaces; the identifier takes letters, digits and dots.
3. Open `SyzygyBase.xcodeproj` (or your renamed project) and run. Xcode fetches the packages.

### Demo login

A debug build with no server set runs in demo mode (the login screen says so):

- Email: `demo@syzygy.dev`
- Password: `demo1234`

The demo server is compiled into debug builds only. A release build with no server set refuses to sign in with "API base URL not configured."

## Use your own server

Set `apiBaseURL` in `SyzygyBase/App/AppConfig.swift`: `dev` is used by Debug builds, `prod` by Release builds. Use `https`; the access token is only sent over it.

| Request | Body | Response |
|---|---|---|
| `POST {base}/auth/login` | JSON `{"email", "password"}` | `{"access_token", "refresh_token", "expires_in"}` |
| `POST {base}/auth/refresh` | Form `grant_type=refresh_token&refresh_token=…` | `{"access_token", "refresh_token", "expires_in"}` |
| `POST {base}/auth/logout` | None; `Authorization: Bearer <access_token>` | Any; best effort |

`expires_in` is in seconds. Only a rejected refresh (400 or 401) signs the user out; being offline or a 5xx keeps the session. For your own requests, resolve `AuthenticatedNetworkClient`: it adds the token and refreshes it.

## Release builds

- Choose your team under **Signing & Capabilities**; the project ships without one.
- To report crashes, replace `NoOpCrashReporter` in `AppDependencies` with your vendor's `CrashReporter`.
- Release builds write no logs.
- Replace the placeholder icons in `Assets.xcassets/AppIcon.appiconset`.

## Folders

```
Config/              Info.plist additions
SyzygyBase/
├── App/             App settings, DI container, root view, crash-reporting hook
├── Features/        Auth (sign-in and session), Home, Settings
└── Assets.xcassets  Colours and app icons
SyzygyBaseTests/     Unit tests
```

## Contributing

Follow the [Syzygy engineering standards](https://github.com/Syzygy-Hub/.github/blob/main/docs/CONTRIBUTING.md). Open a branch, make your changes, and submit a pull request against `main`.

## Releases

1. Merge all changes to `main`.
2. Update `syzygy.yml` — bump `version`.
3. Update the Version badge in this file.
4. Create and push a tag: `git tag 3.x.x && git push origin 3.x.x`.
5. GitHub Actions publishes the release automatically.
6. Verify the release appears at https://github.com/Syzygy-Hub/syzygy-base-ios/releases.

## License

MIT. Copyright (c) 2026 [Ayush Kumar Sethi](https://github.com/aks5686). See [LICENSE](LICENSE).
