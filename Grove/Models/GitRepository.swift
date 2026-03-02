import Foundation

/// Represents a locally cloned Git repository.
struct GitRepository: Identifiable, Codable, Hashable {
    var id: String { path }
    let name: String
    let path: String
    let remoteURL: String?

    /// Display name — repo folder name.
    var displayName: String {
        name.isEmpty ? URL(fileURLWithPath: path).lastPathComponent : name
    }
}
