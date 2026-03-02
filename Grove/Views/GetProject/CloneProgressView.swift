import SwiftUI

struct CloneProgressView: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            if !message.starts(with: "Failed") {
                ProgressView()
                    .controlSize(.small)
            } else {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
            }

            Text(message)
                .font(.callout)
                .foregroundStyle(message.starts(with: "Failed") ? .red : .secondary)
                .lineLimit(1)
        }
    }
}
