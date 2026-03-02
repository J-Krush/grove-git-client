import SwiftUI

struct BranchPickerView: View {
    let repoState: RepoState
    @State private var showNewBranch = false
    @State private var newBranchName = ""

    private var localBranches: [Branch] {
        repoState.branches.filter { !$0.isRemote }
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "arrow.triangle.branch")
                .foregroundStyle(.secondary)

            Menu {
                ForEach(localBranches) { branch in
                    Button {
                        if !branch.isCurrent {
                            Task { await repoState.switchBranch(branch.name) }
                        }
                    } label: {
                        HStack {
                            Text(branch.name)
                            if branch.isCurrent {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }

                Divider()

                Button {
                    showNewBranch = true
                } label: {
                    Label("Create New Branch...", systemImage: "plus")
                }
            } label: {
                HStack(spacing: 4) {
                    Text(repoState.currentBranch)
                        .font(.body.weight(.medium))
                    Image(systemName: "chevron.down")
                        .font(.caption2)
                }
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            if repoState.isLoadingBranches {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .popover(isPresented: $showNewBranch) {
            VStack(spacing: 12) {
                Text("Create New Branch")
                    .font(.headline)

                TextField("Branch name", text: $newBranchName)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 240)
                    .onSubmit { createBranch() }

                HStack {
                    Button("Cancel") {
                        showNewBranch = false
                        newBranchName = ""
                    }
                    .keyboardShortcut(.cancelAction)

                    Button("Create") {
                        createBranch()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(newBranchName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .keyboardShortcut(.defaultAction)
                }
            }
            .padding()
        }
    }

    private func createBranch() {
        let name = newBranchName
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: " ", with: "-")
            .lowercased()
        guard !name.isEmpty else { return }

        Task {
            await repoState.createBranch(name)
            newBranchName = ""
            showNewBranch = false
        }
    }
}
