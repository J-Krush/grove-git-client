import Foundation

/// Maps raw git error messages to designer-friendly language.
enum DesignerErrorMapper {
    static func map(_ errorMessage: String) -> String {
        let lower = errorMessage.lowercased()

        // Merge conflicts
        if lower.contains("conflict") || lower.contains("merge") && lower.contains("fix") {
            return "Changes overlap with someone else's work. Ask your engineer for help resolving this."
        }

        // Authentication
        if lower.contains("authentication") || lower.contains("401") || lower.contains("403") {
            return "Your GitHub session may have expired. Try signing out and back in."
        }

        // Network
        if lower.contains("could not resolve host") || lower.contains("network") || lower.contains("unable to access") {
            return "Can't reach GitHub. Check your internet connection and try again."
        }

        // Not a git repo
        if lower.contains("not a git repository") {
            return "This folder isn't a project. Try opening a different folder."
        }

        // Branch already exists
        if lower.contains("already exists") && lower.contains("branch") {
            return "A branch with that name already exists. Try a different name."
        }

        // Nothing to commit
        if lower.contains("nothing to commit") || lower.contains("no changes") {
            return "No changes to save. Make some edits first!"
        }

        // Dirty working tree
        if lower.contains("local changes") || lower.contains("would be overwritten") {
            return "You have unsaved changes. Save your work first, then try again."
        }

        // Push rejected (needs pull)
        if lower.contains("rejected") || lower.contains("fetch first") || lower.contains("non-fast-forward") {
            return "Your team has made updates. Get the latest changes first, then share again."
        }

        // Permission denied
        if lower.contains("permission denied") || lower.contains("access denied") {
            return "You don't have permission to do this. Ask your team lead for access."
        }

        // Directory already exists (clone)
        if lower.contains("already exists and is not an empty directory") {
            return "This project is already on your computer. Try opening it instead."
        }

        // Detached HEAD
        if lower.contains("detached head") {
            return "You're not on a branch. Create a new branch to save your work."
        }

        // File not found (discard/diff)
        if lower.contains("pathspec") && lower.contains("did not match") {
            return "Couldn't find that file. It may have already been discarded. Try refreshing."
        }

        // File in use
        if lower.contains("operation not permitted") || lower.contains("resource busy") {
            return "That file is in use by another app. Close it and try again."
        }

        // Fallback — show original but truncated
        let truncated = String(errorMessage.prefix(120))
        return "Something went wrong: \(truncated)"
    }
}
