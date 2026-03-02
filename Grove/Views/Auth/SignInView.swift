import SwiftUI

struct SignInView: View {
    @Environment(AuthState.self) private var authState

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Logo / Branding
            VStack(spacing: 12) {
                Image(systemName: "tree.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.green.gradient)

                Text("Grove")
                    .font(.system(size: 36, weight: .bold, design: .rounded))

                Text("A designer-friendly way to\nwork with your team's projects")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            // Sign-in button
            if authState.isLoading && authState.deviceCode == nil {
                ProgressView()
                    .controlSize(.large)
            } else {
                Button {
                    Task { await authState.startSignIn() }
                } label: {
                    Label("Sign in with GitHub", systemImage: "person.crop.circle")
                        .font(.title3.weight(.medium))
                        .frame(minWidth: 220)
                }
                .buttonStyle(.borderedProminent)
                .tint(.accentColor)
                .controlSize(.large)
                .disabled(authState.isLoading)
            }

            // Error display
            if let error = authState.error {
                FriendlyErrorView(message: error) {
                    authState.error = nil
                }
                .frame(maxWidth: 360)
            }

            Spacer()

            Text("Grove connects to GitHub to access your team's projects.")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(48)
        .frame(minWidth: 480, minHeight: 500)
    }
}
