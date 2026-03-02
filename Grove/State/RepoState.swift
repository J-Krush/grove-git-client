import Foundation

/// Per-repository working state.
@Observable
final class RepoState {
    let repository: GitRepository

    var currentBranch: String = "main"
    var branches: [Branch] = []
    var changes: [FileChange] = []
    var hasUnpushedCommits = false

    var isSaving = false
    var isSharing = false
    var isPulling = false
    var isLoadingBranches = false
    var isLoadingChanges = false
    var isCreatingBranch = false

    var isDiscarding = false
    var discardingFilePath: String?

    var isLoadingDiff = false
    var diffText: String?
    var diffFileChange: FileChange?
    var showingDiffSheet = false

    var error: String?
    var successMessage: String?

    var commitMessage = ""

    private let gitService = GitService()

    init(repository: GitRepository) {
        self.repository = repository
    }

    /// Refresh everything: branch, branches list, changes, and push status.
    @MainActor
    func refresh() async {
        await loadCurrentBranch()
        await loadBranches()
        await loadChanges()
        await loadUnpushedStatus()
    }

    @MainActor
    func loadCurrentBranch() async {
        do {
            currentBranch = try await gitService.currentBranch(in: repository.path)
        } catch {
            self.error = error.localizedDescription
        }
    }

    @MainActor
    func loadBranches() async {
        isLoadingBranches = true
        do {
            branches = try await gitService.listBranches(in: repository.path)
        } catch {
            self.error = error.localizedDescription
        }
        isLoadingBranches = false
    }

    @MainActor
    func loadChanges() async {
        isLoadingChanges = true
        do {
            changes = try await gitService.status(in: repository.path)
        } catch {
            self.error = error.localizedDescription
        }
        isLoadingChanges = false
    }

    @MainActor
    func loadUnpushedStatus() async {
        do {
            hasUnpushedCommits = try await gitService.hasUnpushedCommits(in: repository.path)
        } catch {
            // On error, default to enabled so the user can still attempt a push
            hasUnpushedCommits = true
        }
    }

    /// Switch to a different branch.
    @MainActor
    func switchBranch(_ branchName: String) async {
        do {
            try await gitService.switchBranch(branchName, in: repository.path)
            await refresh()
            successMessage = "Switched to \(branchName)"
        } catch {
            self.error = DesignerErrorMapper.map(error.localizedDescription)
        }
    }

    /// Create a new branch and switch to it.
    @MainActor
    func createBranch(_ branchName: String) async {
        isCreatingBranch = true
        do {
            try await gitService.createBranch(branchName, in: repository.path)
            await refresh()
            successMessage = "Created branch \(branchName)"
        } catch {
            self.error = DesignerErrorMapper.map(error.localizedDescription)
        }
        isCreatingBranch = false
    }

    /// Save (commit) all changes.
    @MainActor
    func save() async {
        guard !commitMessage.trimmingCharacters(in: .whitespaces).isEmpty else {
            error = "Please add a short description of your changes."
            return
        }

        isSaving = true
        error = nil

        do {
            try await gitService.commit(message: commitMessage, in: repository.path)
            commitMessage = ""
            await loadChanges()
            await loadUnpushedStatus()
            successMessage = "Changes saved!"
        } catch {
            self.error = DesignerErrorMapper.map(error.localizedDescription)
        }

        isSaving = false
    }

    /// Share for review (push).
    @MainActor
    func share() async {
        isSharing = true
        error = nil

        do {
            try await gitService.push(in: repository.path)
            await loadUnpushedStatus()
            successMessage = "Shared with your team!"
        } catch {
            self.error = DesignerErrorMapper.map(error.localizedDescription)
        }

        isSharing = false
    }

    /// Get latest (pull).
    @MainActor
    func getLatest() async {
        isPulling = true
        error = nil

        do {
            try await gitService.pull(in: repository.path)
            await refresh()
            successMessage = "You're up to date!"
        } catch {
            self.error = DesignerErrorMapper.map(error.localizedDescription)
        }

        isPulling = false
    }

    /// Discard changes for a single file.
    @MainActor
    func discardChanges(for fileChange: FileChange) async {
        isDiscarding = true
        discardingFilePath = fileChange.path
        error = nil

        do {
            try await gitService.discardChanges(for: fileChange, in: repository.path)
            await loadChanges()
            successMessage = "Discarded changes to \(fileChange.fileName)"
        } catch {
            self.error = DesignerErrorMapper.map(error.localizedDescription)
        }

        isDiscarding = false
        discardingFilePath = nil
    }

    /// Load the diff for a single file and present the sheet.
    @MainActor
    func loadDiff(for fileChange: FileChange) async {
        isLoadingDiff = true
        diffFileChange = fileChange
        error = nil

        do {
            diffText = try await gitService.diff(for: fileChange, in: repository.path)
            showingDiffSheet = true
        } catch {
            self.error = DesignerErrorMapper.map(error.localizedDescription)
        }

        isLoadingDiff = false
    }

    /// Dismiss the diff sheet and clear diff state.
    @MainActor
    func dismissDiff() {
        showingDiffSheet = false
        diffText = nil
        diffFileChange = nil
    }

    /// Clear temporary messages after display.
    @MainActor
    func clearMessages() {
        error = nil
        successMessage = nil
    }
}
