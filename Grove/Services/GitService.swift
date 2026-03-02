import Foundation

/// High-level Git operations backed by the git CLI.
actor GitService {
    private let shell = ShellExecutor()

    enum GitError: LocalizedError {
        case notARepository
        case commandFailed(String)
        case gitNotInstalled

        var errorDescription: String? {
            switch self {
            case .notARepository:
                return "This folder is not a project."
            case .commandFailed(let message):
                return message
            case .gitNotInstalled:
                return "Git is not installed. Please install Xcode Command Line Tools."
            }
        }
    }

    // MARK: - Setup

    /// Check if git is available on the system.
    func isGitInstalled() async -> Bool {
        let result = try? await shell.run("/usr/bin/which", arguments: ["git"])
        return result?.succeeded ?? false
    }

    // MARK: - Clone

    /// Clone a repository to a local path. Embeds token for private repo access.
    func clone(url: String, to destination: String, token: String? = nil) async throws {
        var cloneURL = url
        if let token, !token.isEmpty, url.hasPrefix("https://") {
            // Embed token for private repo access
            cloneURL = url.replacingOccurrences(
                of: "https://",
                with: "https://oauth2:\(token)@"
            )
        }

        let result = try await shell.git(["clone", "--progress", cloneURL, destination])
        if !result.succeeded {
            throw GitError.commandFailed(result.error)
        }
    }

    // MARK: - Branch Operations

    /// Get the current branch name.
    func currentBranch(in repoPath: String) async throws -> String {
        let result = try await shell.git(["rev-parse", "--abbrev-ref", "HEAD"], in: repoPath)
        guard result.succeeded else {
            throw GitError.commandFailed(result.error)
        }
        return result.output
    }

    /// List all local and remote branches.
    func listBranches(in repoPath: String) async throws -> [Branch] {
        let result = try await shell.git(["branch", "-a", "--no-color"], in: repoPath)
        guard result.succeeded else {
            throw GitError.commandFailed(result.error)
        }

        let current = try await currentBranch(in: repoPath)
        var branches: [Branch] = []

        for line in result.output.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }

            let name = trimmed
                .replacingOccurrences(of: "* ", with: "")
                .trimmingCharacters(in: .whitespaces)

            // Skip HEAD pointers
            if name.contains("->") { continue }

            let isRemote = name.hasPrefix("remotes/")
            let cleanName = name
                .replacingOccurrences(of: "remotes/", with: "")

            branches.append(Branch(
                name: cleanName,
                isCurrent: cleanName == current,
                isRemote: isRemote
            ))
        }

        return branches
    }

    /// Switch to an existing branch.
    func switchBranch(_ branchName: String, in repoPath: String) async throws {
        let result = try await shell.git(["checkout", branchName], in: repoPath)
        if !result.succeeded {
            throw GitError.commandFailed(result.error)
        }
    }

    /// Create and switch to a new branch.
    func createBranch(_ branchName: String, in repoPath: String) async throws {
        let result = try await shell.git(["checkout", "-b", branchName], in: repoPath)
        if !result.succeeded {
            throw GitError.commandFailed(result.error)
        }
    }

    // MARK: - Working Tree

    /// Get the list of changed files.
    func status(in repoPath: String) async throws -> [FileChange] {
        let result = try await shell.git(["status", "--porcelain"], in: repoPath)
        guard result.succeeded else {
            throw GitError.commandFailed(result.error)
        }

        guard !result.output.isEmpty else { return [] }

        return result.output
            .components(separatedBy: "\n")
            .compactMap { line -> FileChange? in
                guard line.count >= 3 else { return nil }
                let statusCode = String(line.prefix(2)).trimmingCharacters(in: .whitespaces)
                let path = String(line.dropFirst(3))

                let status: FileChange.Status
                switch statusCode {
                case "M", "MM": status = .modified
                case "A", "AM": status = .added
                case "D": status = .deleted
                case "R": status = .renamed
                case "??": status = .untracked
                default: status = .modified
                }

                // For renames, porcelain shows "old -> new" — use the new name
                let resolvedPath: String
                if status == .renamed, let arrow = path.range(of: " -> ") {
                    resolvedPath = String(path[arrow.upperBound...])
                } else {
                    resolvedPath = path
                }

                return FileChange(path: resolvedPath, status: status)
            }
    }

    // MARK: - Diff

    /// Get the diff for a single file, handling each status type appropriately.
    func diff(for fileChange: FileChange, in repoPath: String) async throws -> String {
        switch fileChange.status {
        case .untracked:
            // Git can't diff untracked files — read from disk and format as all-additions
            let filePath = (repoPath as NSString).appendingPathComponent(fileChange.path)
            let url = URL(fileURLWithPath: filePath)
            let contents = try String(contentsOf: url, encoding: .utf8)
            let lines = contents.components(separatedBy: "\n")
            var output = "--- /dev/null\n+++ b/\(fileChange.path)\n@@ -0,0 +1,\(lines.count) @@\n"
            for line in lines {
                output += "+\(line)\n"
            }
            return output

        case .added:
            // Staged new file — use --cached
            let result = try await shell.git(["diff", "--cached", "--", fileChange.path], in: repoPath)
            guard result.succeeded else {
                throw GitError.commandFailed(result.error)
            }
            return result.output.isEmpty ? "No differences found." : result.output

        default:
            // Modified, deleted, renamed — diff against HEAD covers staged + unstaged
            let result = try await shell.git(["diff", "HEAD", "--", fileChange.path], in: repoPath)
            guard result.succeeded else {
                throw GitError.commandFailed(result.error)
            }
            return result.output.isEmpty ? "No differences found." : result.output
        }
    }

    // MARK: - Discard Changes

    /// Discard changes for a single file, handling each status type safely.
    func discardChanges(for fileChange: FileChange, in repoPath: String) async throws {
        switch fileChange.status {
        case .untracked:
            // Send to Trash for safety (recoverable)
            let filePath = (repoPath as NSString).appendingPathComponent(fileChange.path)
            let url = URL(fileURLWithPath: filePath)
            try FileManager.default.trashItem(at: url, resultingItemURL: nil)

        case .added:
            // Unstage first, then delete
            let unstageResult = try await shell.git(["restore", "--staged", "--", fileChange.path], in: repoPath)
            if !unstageResult.succeeded {
                throw GitError.commandFailed(unstageResult.error)
            }
            let filePath = (repoPath as NSString).appendingPathComponent(fileChange.path)
            let url = URL(fileURLWithPath: filePath)
            try FileManager.default.trashItem(at: url, resultingItemURL: nil)

        case .modified, .deleted, .renamed:
            // Unstage then restore working tree
            let unstageResult = try await shell.git(["restore", "--staged", "--", fileChange.path], in: repoPath)
            if !unstageResult.succeeded {
                throw GitError.commandFailed(unstageResult.error)
            }
            let restoreResult = try await shell.git(["restore", "--", fileChange.path], in: repoPath)
            if !restoreResult.succeeded {
                throw GitError.commandFailed(restoreResult.error)
            }
        }
    }

    // MARK: - Commit (Save)

    /// Stage all changes and commit with a message.
    func commit(message: String, in repoPath: String) async throws {
        // Stage all
        let addResult = try await shell.git(["add", "-A"], in: repoPath)
        if !addResult.succeeded {
            throw GitError.commandFailed(addResult.error)
        }

        // Commit
        let commitResult = try await shell.git(["commit", "-m", message], in: repoPath)
        if !commitResult.succeeded {
            throw GitError.commandFailed(commitResult.error)
        }
    }

    // MARK: - Unpushed Commits

    /// Check whether the current branch has commits that haven't been pushed.
    func hasUnpushedCommits(in repoPath: String) async throws -> Bool {
        // Try comparing against upstream
        let result = try await shell.git(["log", "@{u}..HEAD", "--oneline"], in: repoPath)
        if result.succeeded {
            return !result.output.isEmpty
        }

        // No upstream (branch never pushed) — check if there are any local commits
        let logResult = try await shell.git(["log", "--oneline", "-1"], in: repoPath)
        return logResult.succeeded && !logResult.output.isEmpty
    }

    // MARK: - Push (Share)

    /// Push the current branch to origin.
    func push(in repoPath: String) async throws {
        let branch = try await currentBranch(in: repoPath)
        let result = try await shell.git(["push", "-u", "origin", branch], in: repoPath)
        if !result.succeeded {
            throw GitError.commandFailed(result.error)
        }
    }

    // MARK: - Pull (Get Latest)

    /// Pull the latest changes from the remote.
    func pull(in repoPath: String) async throws {
        let result = try await shell.git(["pull", "--ff-only"], in: repoPath)
        if !result.succeeded {
            throw GitError.commandFailed(result.error)
        }
    }

    // MARK: - Remote Info

    /// Get the remote origin URL.
    func remoteURL(in repoPath: String) async throws -> String? {
        let result = try await shell.git(["remote", "get-url", "origin"], in: repoPath)
        return result.succeeded ? result.output : nil
    }

    /// Extract owner and repo name from a GitHub remote URL.
    func parseGitHubRemote(in repoPath: String) async throws -> (owner: String, repo: String)? {
        guard let url = try await remoteURL(in: repoPath) else { return nil }

        // Handle both HTTPS and SSH URLs
        let pattern = #"github\.com[:/]([^/]+)/([^/.]+)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: url, range: NSRange(url.startIndex..., in: url)),
              let ownerRange = Range(match.range(at: 1), in: url),
              let repoRange = Range(match.range(at: 2), in: url) else {
            return nil
        }

        return (String(url[ownerRange]), String(url[repoRange]))
    }

    /// Get the default branch name (usually main or master).
    func defaultBranch(in repoPath: String) async throws -> String {
        // Try to detect from remote HEAD
        let result = try await shell.git(["symbolic-ref", "refs/remotes/origin/HEAD", "--short"], in: repoPath)
        if result.succeeded {
            return result.output.replacingOccurrences(of: "origin/", with: "")
        }
        // Fallback
        return "main"
    }
}
