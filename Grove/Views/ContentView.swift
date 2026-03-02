import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        Group {
            if !appState.gitInstalled {
                GitNotInstalledView()
            } else if let deviceCode = appState.authState.deviceCode {
                DeviceCodeView(deviceCode: deviceCode)
                    .environment(appState.authState)
            } else if !appState.authState.isSignedIn {
                SignInView()
                    .environment(appState.authState)
            } else {
                MainView()
            }
        }
        .task {
            await appState.checkGitInstalled()
            if appState.authState.isSignedIn && appState.authState.user == nil {
                await appState.authState.loadUser()
            }
        }
    }
}

// MARK: - Main NavigationSplitView

private struct MainView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        NavigationSplitView {
            SidebarView()
        } detail: {
            if let repo = appState.selectedRepository {
                RepoDetailView(repoState: appState.repoState(for: repo))
            } else {
                ContentUnavailableView {
                    Label("Select a Project", systemImage: "sidebar.left")
                } description: {
                    Text("Choose a project from the sidebar, or get a new one from GitHub.")
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .automatic) {
                UserMenuView()
            }
        }
    }
}

// MARK: - User Menu

private struct UserMenuView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        Menu {
            if let user = appState.authState.user {
                Text("Signed in as \(user.displayName)")
                Divider()
            }

            Button("Sign Out") {
                appState.authState.signOut()
            }
        } label: {
            Label(
                appState.authState.user?.displayName ?? "Account",
                systemImage: "person.circle"
            )
        }
    }
}

// MARK: - Git Not Installed

private struct GitNotInstalledView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.orange)

            Text("Git is not installed")
                .font(.title2.weight(.semibold))

            Text("Grove needs Git to work with your projects.\nPlease install Xcode Command Line Tools.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            Button("Install Command Line Tools") {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/xcode-select")
                process.arguments = ["--install"]
                try? process.run()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(48)
        .frame(minWidth: 480, minHeight: 400)
    }
}
