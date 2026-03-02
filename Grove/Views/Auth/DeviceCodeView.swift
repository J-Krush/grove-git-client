import SwiftUI

struct DeviceCodeView: View {
    let deviceCode: AuthService.DeviceCodeResponse
    @Environment(AuthState.self) private var authState

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "key.fill")
                .font(.system(size: 40))
                .foregroundStyle(.orange.gradient)

            Text("Enter this code on GitHub")
                .font(.title2.weight(.semibold))

            // The user code
            Text(deviceCode.userCode)
                .font(.system(size: 32, weight: .bold, design: .monospaced))
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 12))
                .textSelection(.enabled)

            Text("Code copied to clipboard")
                .font(.caption)
                .foregroundStyle(.secondary)

            // Open GitHub button
            Button {
                if let url = URL(string: deviceCode.verificationURI) {
                    NSWorkspace.shared.open(url)
                }
            } label: {
                Label("Open GitHub", systemImage: "safari")
                    .frame(minWidth: 180)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            if authState.isPolling {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Waiting for you to authorize...")
                        .foregroundStyle(.secondary)
                }
            }

            if let error = authState.error {
                FriendlyErrorView(message: error) {
                    authState.error = nil
                }
                .frame(maxWidth: 360)
            }

            Spacer()
        }
        .padding(48)
        .frame(minWidth: 480, minHeight: 500)
    }
}
