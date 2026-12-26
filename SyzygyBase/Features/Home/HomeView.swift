import SwiftUI
import syzygy_ui_ios

/// The first screen after signing in. Replace it with your own feature.
struct HomeView: View {
    @Environment(\.syzygyTheme) private var theme
    let session: SessionModel
    @State private var showsSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: theme.spacing.md) {
                    CardView {
                        Text("You are signed in.")
                            .font(theme.typography.headline)
                            .foregroundStyle(theme.colors.textPrimary)
                            .frame(maxWidth: .infinity)
                    }
                    ListRow(title: "Settings", systemImage: "gearshape") {
                        showsSettings = true
                    }
                }
                .padding(theme.spacing.md)
            }
            .background(theme.colors.background.ignoresSafeArea())
            .navigationTitle("Home")
            .navigationDestination(isPresented: $showsSettings) {
                SettingsView(session: session)
            }
        }
    }
}
