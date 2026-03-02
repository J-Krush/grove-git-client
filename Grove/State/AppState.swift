import Foundation
import SwiftUI

/// Root application state.
@Observable
final class AppState {
    var repositories: [GitRepository] = []
    var selectedRepository: GitRepository?
    var repoStates: [String: RepoState] = [:]

    var isCloning = false
    var cloneProgress: String?
    var gitInstalled = true

    let authState = AuthState()
    let gitService = GitService()
    let apiService = GitHubAPIService()

    init() {
        loadRepositories()
    }

    /// Get or create the RepoState for a given repository.
    func repoState(for repo: GitRepository) -> RepoState {
        if let existing = repoStates[repo.id] {
            return existing
        }
        let state = RepoState(repository: repo)
        repoStates[repo.id] = state
        return state
    }

    // MARK: - Repository Persistence

    func loadRepositories() {
        guard let data = UserDefaults.standard.data(forKey: Constants.repoListKey),
              let repos = try? JSONDecoder().decode([GitRepository].self, from: data) else {
            return
        }
        // Filter out repos whose directories no longer exist
        repositories = repos.filter { FileManager.default.fileExists(atPath: $0.path) }
        saveRepositories()
    }

    func saveRepositories() {
        if let data = try? JSONEncoder().encode(repositories) {
            UserDefaults.standard.set(data, forKey: Constants.repoListKey)
        }
    }

    func addRepository(_ repo: GitRepository) {
        guard !repositories.contains(where: { $0.path == repo.path }) else { return }
        repositories.append(repo)
        saveRepositories()
    }

    func removeRepository(_ repo: GitRepository) {
        repositories.removeAll { $0.id == repo.id }
        repoStates.removeValue(forKey: repo.id)
        if selectedRepository?.id == repo.id {
            selectedRepository = repositories.first
        }
        saveRepositories()
    }

    // MARK: - Clone

    @MainActor
    func cloneRepo(_ ghRepo: GitHubRepo, to parentDirectory: String) async {
        isCloning = true
        cloneProgress = "Getting project..."

        let destination = (parentDirectory as NSString).appendingPathComponent(ghRepo.name)

        do {
            try await gitService.clone(
                url: ghRepo.cloneURL,
                to: destination,
                token: authState.token
            )

            let repo = GitRepository(
                name: ghRepo.name,
                path: destination,
                remoteURL: ghRepo.cloneURL
            )
            addRepository(repo)
            selectedRepository = repo

            cloneProgress = nil
        } catch {
            cloneProgress = "Failed: \(DesignerErrorMapper.map(error.localizedDescription))"
        }

        isCloning = false
    }

    // MARK: - Git Check

    @MainActor
    func checkGitInstalled() async {
        gitInstalled = await gitService.isGitInstalled()
    }
}
