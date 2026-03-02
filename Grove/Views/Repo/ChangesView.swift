import SwiftUI

struct ChangesView: View {
    @Bindable var repoState: RepoState

    @State private var fileToDiscard: FileChange?
    @State private var showDiscardConfirmation = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Changes")
                    .font(.headline)

                Spacer()

                if repoState.isLoadingChanges {
                    ProgressView()
                        .controlSize(.small)
                }

                Text("\(repoState.changes.count) file(s)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if repoState.changes.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle")
                        .foregroundStyle(.green)
                    Text("Everything is saved. No changes to review.")
                        .foregroundStyle(.secondary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.fill.quinary, in: RoundedRectangle(cornerRadius: 8))
            } else {
                VStack(spacing: 0) {
                    ForEach(repoState.changes) { change in
                        HStack(spacing: 8) {
                            Image(systemName: change.status.iconName)
                                .foregroundStyle(colorForStatus(change.status))
                                .frame(width: 20)

                            VStack(alignment: .leading, spacing: 1) {
                                Text(change.fileName)
                                    .font(.body)
                                    .lineLimit(1)

                                if !change.directory.isEmpty {
                                    Text(change.directory)
                                        .font(.caption)
                                        .foregroundStyle(.tertiary)
                                        .lineLimit(1)
                                }
                            }
                            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)

                            Spacer()

                            // View Changes button
                            Button {
                                Task { await repoState.loadDiff(for: change) }
                            } label: {
                                if repoState.isLoadingDiff && repoState.diffFileChange == change {
                                    ProgressView()
                                        .controlSize(.small)
                                } else {
                                    Image(systemName: "eye")
                                }
                            }
                            .buttonStyle(.borderless)
                            .help("View Changes")

                            // Discard Changes button
                            Button {
                                fileToDiscard = change
                                showDiscardConfirmation = true
                            } label: {
                                if repoState.discardingFilePath == change.path {
                                    ProgressView()
                                        .controlSize(.small)
                                } else {
                                    Image(systemName: "arrow.uturn.backward")
                                }
                            }
                            .buttonStyle(.borderless)
                            .help("Discard Changes")
                            .disabled(repoState.isDiscarding)

                            Text(change.status.label)
                                .font(.caption)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(colorForStatus(change.status).opacity(0.12), in: Capsule())
                                .foregroundStyle(colorForStatus(change.status))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)

                        if change.id != repoState.changes.last?.id {
                            Divider()
                                .padding(.leading, 40)
                        }
                    }
                }
                .background(.fill.quinary, in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .confirmationDialog(
            "Discard Changes?",
            isPresented: $showDiscardConfirmation,
            presenting: fileToDiscard
        ) { file in
            Button("Discard", role: .destructive) {
                Task { await repoState.discardChanges(for: file) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { file in
            if file.status == .untracked {
                Text("\"\(file.fileName)\" will be moved to the Trash.")
            } else {
                Text("Your changes to \"\(file.fileName)\" will be lost. This can't be undone.")
            }
        }
        .sheet(isPresented: $repoState.showingDiffSheet, onDismiss: {
            repoState.dismissDiff()
        }) {
            if let fileChange = repoState.diffFileChange, let diffText = repoState.diffText {
                FileChangesDetailView(fileChange: fileChange, diffText: diffText)
            }
        }
    }

    private func colorForStatus(_ status: FileChange.Status) -> Color {
        switch status {
        case .added, .untracked: return .green
        case .modified, .renamed: return .orange
        case .deleted: return .red
        }
    }
}
