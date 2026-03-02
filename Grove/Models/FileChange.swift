import Foundation

/// Represents a changed file in the working tree.
struct FileChange: Identifiable, Hashable {
    enum Status: String {
        case added = "A"
        case modified = "M"
        case deleted = "D"
        case renamed = "R"
        case untracked = "?"

        var label: String {
            switch self {
            case .added: return "Added"
            case .modified: return "Modified"
            case .deleted: return "Deleted"
            case .renamed: return "Renamed"
            case .untracked: return "New"
            }
        }

        var iconName: String {
            switch self {
            case .added: return "plus.circle.fill"
            case .modified: return "pencil.circle.fill"
            case .deleted: return "minus.circle.fill"
            case .renamed: return "arrow.right.circle.fill"
            case .untracked: return "questionmark.circle.fill"
            }
        }

        var color: String {
            switch self {
            case .added, .untracked: return "green"
            case .modified, .renamed: return "orange"
            case .deleted: return "red"
            }
        }
    }

    let path: String
    let status: Status

    var id: String { path }

    /// Just the filename without the directory path.
    var fileName: String {
        URL(fileURLWithPath: path).lastPathComponent
    }

    /// The directory portion of the path.
    var directory: String {
        let dir = URL(fileURLWithPath: path).deletingLastPathComponent().relativePath
        return dir == "." ? "" : dir
    }
}
