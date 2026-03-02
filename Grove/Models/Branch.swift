import Foundation

/// Represents a Git branch.
struct Branch: Identifiable, Hashable {
    let name: String
    let isCurrent: Bool
    let isRemote: Bool

    var id: String { (isRemote ? "remote/" : "") + name }

    /// Friendly display name, stripping remote prefix if present.
    var displayName: String {
        if isRemote, name.hasPrefix("origin/") {
            return String(name.dropFirst("origin/".count))
        }
        return name
    }
}
