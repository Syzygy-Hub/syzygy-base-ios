import SwiftUI
import syzygy_ui_ios

/// The blank start screen. Replace it with your first screen.
struct StartView: View {
    @Environment(\.syzygyTheme) private var theme

    private var appName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? ""
    }

    var body: some View {
        Text(appName)
            .font(theme.typography.largeTitle)
            .foregroundStyle(theme.colors.textPrimary)
            .multilineTextAlignment(.center)
            .padding(theme.spacing.md)
    }
}
