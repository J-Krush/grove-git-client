import Foundation

/// GitHub user profile from the API.
struct GitHubUser: Codable {
    let login: String
    let id: Int
    let avatarURL: String
    let name: String?
    let email: String?

    enum CodingKeys: String, CodingKey {
        case login, id, name, email
        case avatarURL = "avatar_url"
    }

    var displayName: String {
        name ?? login
    }
}
