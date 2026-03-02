import SwiftUI

struct SaveChangesView: View {
    @Bindable var repoState: RepoState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Save Changes")
                .font(.headline)

            Text("Describe what you changed so your team knows what happened.")
                .font(.callout)
                .foregroundStyle(.secondary)

            TextField("e.g. Updated the landing page hero section", text: $repoState.commitMessage)
                .textFieldStyle(.roundedBorder)

            Button {
                Task { await repoState.save() }
            } label: {
                HStack {
                    if repoState.isSaving {
                        ProgressView()
                            .controlSize(.small)
                    }
                    Text("Save Changes")
                }
                .frame(minWidth: 140)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .disabled(repoState.isSaving || repoState.changes.isEmpty)
            .keyboardShortcut("s", modifiers: .command)
        }
        .padding(16)
        .background(.fill.quinary, in: RoundedRectangle(cornerRadius: 12))
    }
}
