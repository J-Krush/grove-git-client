import Foundation

/// Communicates with the GitHub REST API.
actor GitHubAPIService {
    enum APIError: LocalizedError {
        case unauthorized
        case requestFailed(Int)
        case decodingFailed
        case noToken

        var errorDescription: String? {
            switch self {
            case .unauthorized:
                return "Your GitHub session has expired. Please sign in again."
            case .requestFailed(let code):
                return "GitHub request failed (status \(code))."
            case .decodingFailed:
                return "Could not understand the response from GitHub."
            case .noToken:
                return "Not signed in to GitHub."
            }
        }
    }

    private let session: URLSession
    private let decoder: JSONDecoder

    init(session: URLSession = .shared) {
        self.session = session
        self.decoder = JSONDecoder()
    }

    /// Fetch the authenticated user's profile.
    func fetchUser(token: String) async throws -> GitHubUser {
        let request = makeRequest(path: "/user", token: token)
        return try await perform(request)
    }

    /// Fetch the user's repositories (up to 100, sorted by recent push).
    func fetchRepos(token: String, page: Int = 1) async throws -> [GitHubRepo] {
        let request = makeRequest(
            path: "/user/repos?sort=pushed&per_page=100&page=\(page)&affiliation=owner,collaborator,organization_member",
            token: token
        )
        return try await perform(request)
    }

    /// Create a pull request.
    func createPullRequest(
        token: String,
        owner: String,
        repo: String,
        title: String,
        head: String,
        base: String,
        body: String = ""
    ) async throws -> PullRequestResponse {
        var request = makeRequest(path: "/repos/\(owner)/\(repo)/pulls", token: token)
        request.httpMethod = "POST"

        let payload: [String: String] = [
            "title": title,
            "head": head,
            "base": base,
            "body": body,
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        return try await perform(request)
    }

    // MARK: - Helpers

    private func makeRequest(path: String, token: String) -> URLRequest {
        let url = URL(string: path, relativeTo: Constants.gitHubAPIBase)!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return request
    }

    private func perform<T: Decodable>(_ request: URLRequest) async throws -> T {
        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.requestFailed(0)
        }

        switch httpResponse.statusCode {
        case 200...201:
            do {
                return try decoder.decode(T.self, from: data)
            } catch {
                throw APIError.decodingFailed
            }
        case 401:
            throw APIError.unauthorized
        default:
            throw APIError.requestFailed(httpResponse.statusCode)
        }
    }
}

/// Response from creating a pull request.
struct PullRequestResponse: Codable {
    let id: Int
    let number: Int
    let htmlURL: String
    let title: String

    enum CodingKeys: String, CodingKey {
        case id, number, title
        case htmlURL = "html_url"
    }
}
