import SwiftUI

struct ShareForReviewView: View {
    let repoState: RepoState
    @Environment(AppState.self) private var appState

    @State private var showPRForm = false
    @State private var prTitle = ""
    @State private var prBody = ""
    @State private var isCreatingPR = false
    @State private var prURL: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Share with Your Team")
                .font(.headline)

            Text("Push your saved changes so your team can see them on GitHub.")
                .font(.callout)
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                Button {
                    Task { await repoState.share() }
                } label: {
                    HStack {
                        if repoState.isSharing {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Text("Push to GitHub")
                    }
                    .frame(minWidth: 140)
                }
                .buttonStyle(.borderedProminent)
                .disabled(repoState.isSharing || !repoState.hasUnpushedCommits)

                Button {
                    prTitle = "Changes from \(appState.authState.user?.displayName ?? "designer")"
                    showPRForm = true
                } label: {
                    Label("Create Review Request", systemImage: "arrow.triangle.pull")
                }
                .disabled(repoState.isSharing || !repoState.hasUnpushedCommits)
            }

            if let prURL {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("Review request created!")
                    Button("Open on GitHub") {
                        if let url = URL(string: prURL) {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .buttonStyle(.link)
                }
            }
        }
        .padding(16)
        .background(.fill.quinary, in: RoundedRectangle(cornerRadius: 12))
        .sheet(isPresented: $showPRForm) {
            VStack(spacing: 16) {
                Text("Create Review Request")
                    .font(.title3.weight(.semibold))

                TextField("Title", text: $prTitle)
                    .textFieldStyle(.roundedBorder)

                TextEditor(text: $prBody)
                    .frame(minHeight: 80)
                    .border(.separator)
                    .overlay(alignment: .topLeading) {
                        if prBody.isEmpty {
                            Text("Describe your changes (optional)...")
                                .foregroundStyle(.tertiary)
                                .padding(4)
                                .allowsHitTesting(false)
                        }
                    }

                HStack {
                    Button("Cancel") {
                        showPRForm = false
                    }
                    .keyboardShortcut(.cancelAction)

                    Spacer()

                    Button {
                        Task { await createPR() }
                    } label: {
                        HStack {
                            if isCreatingPR {
                                ProgressView()
                                    .controlSize(.small)
                            }
                            Text("Create")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(prTitle.isEmpty || isCreatingPR)
                    .keyboardShortcut(.defaultAction)
                }
            }
            .padding(24)
            .frame(width: 420)
        }
    }

    private func createPR() async {
        guard let token = appState.authState.token else { return }

        isCreatingPR = true

        let gitService = GitService()
        guard let remote = try? await gitService.parseGitHubRemote(in: repoState.repository.path) else {
            repoState.error = "Could not determine the GitHub repository."
            isCreatingPR = false
            return
        }

        let baseBranch = (try? await gitService.defaultBranch(in: repoState.repository.path)) ?? "main"

        do {
            // Push first
            try await gitService.push(in: repoState.repository.path)

            let response = try await appState.apiService.createPullRequest(
                token: token,
                owner: remote.owner,
                repo: remote.repo,
                title: prTitle,
                head: repoState.currentBranch,
                base: baseBranch,
                body: prBody
            )

            prURL = response.htmlURL
            showPRForm = false
        } catch {
            repoState.error = DesignerErrorMapper.map(error.localizedDescription)
        }

        isCreatingPR = false
    }
}
