import SwiftUI
import syzygy_ui_ios

struct SettingsView: View {
    @Environment(\.syzygyTheme) private var theme
    let session: SessionModel

    var body: some View {
        ScrollView {
            VStack(spacing: theme.spacing.sm) {
                SectionHeader("About")
                ListRow(title: "Server", subtitle: server, systemImage: "network")
                ListRow(title: "Version", subtitle: version, systemImage: "info.circle")
                DestructiveButton("Sign Out") {
                    Task { await session.logout() }
                }
                .padding(.top, theme.spacing.lg)
            }
            .padding(theme.spacing.md)
        }
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle("Settings")
    }

    private var server: String {
        switch session.repository.mode {
        case .live(let url): url.absoluteString
        case .demo: "Demo mode"
        case .unconfigured: "Not configured"
        }
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
}
