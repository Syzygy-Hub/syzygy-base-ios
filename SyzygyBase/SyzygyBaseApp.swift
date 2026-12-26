import SwiftUI
import syzygy_ui_ios

@main
struct SyzygyBaseApp: App {
    var body: some Scene {
        WindowGroup {
            // The default theme follows the system light/dark appearance.
            SyzygyThemeProvider { _ in
                RootView()
            }
        }
    }
}
