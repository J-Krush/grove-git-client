import SwiftUI

struct RepoDetailView: View {
    let repoState: RepoState
    @Environment(AppState.self) private var appState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Branch picker + Get Latest
                HStack {
                    BranchPickerView(repoState: repoState)

                    Spacer()

                    Button {
                        Task { await repoState.getLatest() }
                    } label: {
                        Label("Get Latest", systemImage: "arrow.down.circle")
                    }
                    .disabled(repoState.isPulling)
                }

                // Success / Error messages
                if let success = repoState.successMessage {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text(success)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Dismiss") {
                            repoState.clearMessages()
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .background(.green.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                }

                if let error = repoState.error {
                    FriendlyErrorView(message: error) {
                        repoState.clearMessages()
                    }
                }

                Divider()

                // Changes section
                ChangesView(repoState: repoState)

                // Save section
                if !repoState.changes.isEmpty {
                    SaveChangesView(repoState: repoState)
                }

                // Share section
                ShareForReviewView(repoState: repoState)
            }
            .padding(24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: repoState.repository.path)
                } label: {
                    Label("Show in Finder", systemImage: "folder")
                }
            }

            ToolbarItem(placement: .automatic) {
                Button {
                    Task { await repoState.refresh() }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
            }
        }
        .navigationTitle(repoState.repository.displayName)
        .task {
            await repoState.refresh()
        }
    }
}
