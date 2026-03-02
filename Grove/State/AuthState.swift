import Foundation
import SwiftUI

/// Observable authentication state.
@Observable
final class AuthState {
    var isSignedIn = false
    var token: String?
    var user: GitHubUser?
    var isLoading = false
    var error: String?

    // Device Flow state
    var deviceCode: AuthService.DeviceCodeResponse?
    var isPolling = false

    private let authService = AuthService()
    private let apiService = GitHubAPIService()

    init() {
        // Try to restore token from Keychain on launch
        if let savedToken = KeychainService.load() {
            token = savedToken
            isSignedIn = true
        }
    }

    /// Start the Device Flow sign-in process.
    @MainActor
    func startSignIn() async {
        isLoading = true
        error = nil

        do {
            let code = try await authService.requestDeviceCode()
            deviceCode = code
            isLoading = false

            // Copy code to clipboard
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(code.userCode, forType: .string)

            // Start polling for token
            isPolling = true
            let tokenResponse = try await authService.pollForToken(
                deviceCode: code.deviceCode,
                interval: code.interval,
                expiresIn: code.expiresIn
            )

            // Save token
            token = tokenResponse.accessToken
            try KeychainService.save(token: tokenResponse.accessToken)

            // Fetch user info
            user = try await apiService.fetchUser(token: tokenResponse.accessToken)
            isSignedIn = true
            deviceCode = nil
            isPolling = false
        } catch {
            self.error = error.localizedDescription
            isLoading = false
            isPolling = false
        }
    }

    /// Load user profile (e.g. after restoring token from Keychain).
    @MainActor
    func loadUser() async {
        guard let token else { return }
        isLoading = true

        do {
            user = try await apiService.fetchUser(token: token)
            isSignedIn = true
        } catch {
            // Token might be expired
            self.error = error.localizedDescription
            isSignedIn = false
            self.token = nil
            try? KeychainService.delete()
        }

        isLoading = false
    }

    /// Sign out and clear stored credentials.
    @MainActor
    func signOut() {
        token = nil
        user = nil
        isSignedIn = false
        deviceCode = nil
        isPolling = false
        try? KeychainService.delete()
    }
}
