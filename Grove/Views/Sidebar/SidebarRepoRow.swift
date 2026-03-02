import SwiftUI

struct SidebarRepoRow: View {
    let repository: GitRepository
    @Environment(AppState.self) private var appState

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "folder.fill")
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 2) {
                Text(repository.displayName)
                    .font(.body.weight(.medium))
                    .lineLimit(1)

                if let state = appState.repoStates[repository.id] {
                    Text(state.currentBranch)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            // Status dot for unsaved changes
            if let state = appState.repoStates[repository.id], !state.changes.isEmpty {
                Circle()
                    .fill(.orange)
                    .frame(width: 8, height: 8)
                    .help("\(state.changes.count) unsaved change(s)")
            }
        }
        .padding(.vertical, 2)
    }
}
