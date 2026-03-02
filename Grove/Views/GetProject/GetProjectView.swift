import SwiftUI

struct GetProjectView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var repos: [GitHubRepo] = []
    @State private var searchText = ""
    @State private var isLoading = true
    @State private var error: String?
    @State private var selectedRepo: GitHubRepo?

    var filteredRepos: [GitHubRepo] {
        if searchText.isEmpty { return repos }
        return repos.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.fullName.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Get Project")
                    .font(.title2.weight(.semibold))
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding()

            Divider()

            // Search
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search projects...", text: $searchText)
                    .textFieldStyle(.plain)
            }
            .padding(8)
            .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 8))
            .padding(.horizontal)
            .padding(.vertical, 8)

            // Repo list
            if isLoading {
                Spacer()
                ProgressView("Loading your projects...")
                Spacer()
            } else if let error {
                Spacer()
                FriendlyErrorView(message: error) {
                    self.error = nil
                    Task { await loadRepos() }
                }
                .frame(maxWidth: 300)
                Spacer()
            } else {
                List(filteredRepos, selection: $selectedRepo) { repo in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(repo.displayName)
                                    .font(.body.weight(.medium))
                                if repo.isPrivate {
                                    Image(systemName: "lock.fill")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            if let description = repo.description {
                                Text(description)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        Spacer()
                        if let language = repo.language {
                            Text(language)
                                .font(.caption)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.fill.tertiary, in: Capsule())
                        }
                    }
                    .tag(repo)
                    .padding(.vertical, 2)
                }
                .listStyle(.inset(alternatesRowBackgrounds: true))
            }

            Divider()

            // Action bar
            HStack {
                if appState.isCloning, let progress = appState.cloneProgress {
                    CloneProgressView(message: progress)
                }

                Spacer()

                Button("Get Project") {
                    Task { await cloneSelected() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedRepo == nil || appState.isCloning)
                .keyboardShortcut(.defaultAction)
            }
            .padding()
        }
        .task { await loadRepos() }
    }

    private func loadRepos() async {
        guard let token = appState.authState.token else {
            error = "Not signed in."
            isLoading = false
            return
        }

        isLoading = true
        do {
            repos = try await appState.apiService.fetchRepos(token: token)
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    private func cloneSelected() async {
        guard let repo = selectedRepo else { return }

        // Show folder picker
        let panel = NSOpenPanel()
        panel.title = "Choose where to save \(repo.name)"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK, let url = panel.url else { return }

        await appState.cloneRepo(repo, to: url.path)

        if !appState.isCloning && appState.cloneProgress == nil {
            dismiss()
        }
    }
}
