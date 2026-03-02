import Foundation

/// GitHub repository from the API.
struct GitHubRepo: Identifiable, Codable, Hashable {
    let id: Int
    let name: String
    let fullName: String
    let isPrivate: Bool
    let htmlURL: String
    let cloneURL: String
    let description: String?
    let updatedAt: String?
    let language: String?

    enum CodingKeys: String, CodingKey {
        case id, name, description, language
        case fullName = "full_name"
        case isPrivate = "private"
        case htmlURL = "html_url"
        case cloneURL = "clone_url"
        case updatedAt = "updated_at"
    }

    /// Owner/repo display name.
    var displayName: String { fullName }
}
