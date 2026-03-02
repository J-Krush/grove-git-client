import Foundation

/// Handles GitHub Device Flow OAuth authentication.
actor AuthService {
    /// Response from the device code request.
    struct DeviceCodeResponse {
        let deviceCode: String
        let userCode: String
        let verificationURI: String
        let expiresIn: Int
        let interval: Int
    }

    /// Token response from polling.
    struct TokenResponse {
        let accessToken: String
        let tokenType: String
        let scope: String
    }

    enum AuthError: LocalizedError {
        case deviceCodeRequestFailed
        case tokenPollingExpired
        case tokenPollingFailed(String)
        case invalidResponse

        var errorDescription: String? {
            switch self {
            case .deviceCodeRequestFailed:
                return "Could not start sign-in. Check your internet connection."
            case .tokenPollingExpired:
                return "Sign-in timed out. Please try again."
            case .tokenPollingFailed(let reason):
                return "Sign-in failed: \(reason)"
            case .invalidResponse:
                return "Received an unexpected response from GitHub."
            }
        }
    }

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    /// Step 1: Request a device code from GitHub.
    func requestDeviceCode() async throws -> DeviceCodeResponse {
        var request = URLRequest(url: Constants.gitHubDeviceCodeURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let body = "client_id=\(Constants.gitHubClientID)&scope=\(Constants.oauthScopes)"
        request.httpBody = body.data(using: .utf8)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw AuthError.deviceCodeRequestFailed
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let deviceCode = json["device_code"] as? String,
              let userCode = json["user_code"] as? String,
              let verificationURI = json["verification_uri"] as? String,
              let expiresIn = json["expires_in"] as? Int,
              let interval = json["interval"] as? Int else {
            throw AuthError.invalidResponse
        }

        return DeviceCodeResponse(
            deviceCode: deviceCode,
            userCode: userCode,
            verificationURI: verificationURI,
            expiresIn: expiresIn,
            interval: interval
        )
    }

    /// Step 2: Poll GitHub for the access token after user authorizes.
    func pollForToken(deviceCode: String, interval: Int, expiresIn: Int) async throws -> TokenResponse {
        let deadline = Date().addingTimeInterval(TimeInterval(expiresIn))
        let pollInterval = UInt64(max(interval, 5)) * 1_000_000_000 // nanoseconds

        while Date() < deadline {
            try await Task.sleep(nanoseconds: pollInterval)

            var request = URLRequest(url: Constants.gitHubTokenURL)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

            let body = "client_id=\(Constants.gitHubClientID)&device_code=\(deviceCode)&grant_type=urn:ietf:params:oauth:grant-type:device_code"
            request.httpBody = body.data(using: .utf8)

            let (data, _) = try await session.data(for: request)

            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                continue
            }

            if let accessToken = json["access_token"] as? String {
                return TokenResponse(
                    accessToken: accessToken,
                    tokenType: json["token_type"] as? String ?? "bearer",
                    scope: json["scope"] as? String ?? ""
                )
            }

            if let error = json["error"] as? String {
                switch error {
                case "authorization_pending":
                    continue
                case "slow_down":
                    try await Task.sleep(nanoseconds: 5_000_000_000)
                    continue
                case "expired_token":
                    throw AuthError.tokenPollingExpired
                case "access_denied":
                    throw AuthError.tokenPollingFailed("Access was denied.")
                default:
                    throw AuthError.tokenPollingFailed(error)
                }
            }
        }

        throw AuthError.tokenPollingExpired
    }
}
