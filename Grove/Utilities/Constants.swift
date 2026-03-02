import Foundation

enum Constants {
    // MARK: - GitHub OAuth (Device Flow)
    // Register at: https://github.com/settings/developers
    // Enable "Device Authorization Flow" in the app settings
    static let gitHubClientID = "Ov23li1S6Ar2Jm1vfofR"

    // MARK: - GitHub API
    static let gitHubAPIBase = URL(string: "https://api.github.com")!
    static let gitHubDeviceCodeURL = URL(string: "https://github.com/login/device/code")!
    static let gitHubTokenURL = URL(string: "https://github.com/login/oauth/access_token")!
    static let gitHubDeviceVerificationURL = URL(string: "https://github.com/login/device")!

    // MARK: - OAuth Scopes
    static let oauthScopes = "repo read:user"

    // MARK: - Keychain
    static let keychainService = "com.grove.github-token"
    static let keychainAccount = "github-oauth"

    // MARK: - UserDefaults Keys
    static let repoListKey = "grove.repoList"

    // MARK: - Git
    static let gitPath = "/usr/bin/git"
}
