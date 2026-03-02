import SwiftUI

struct SidebarView: View {
    @Environment(AppState.self) private var appState
    @State private var showGetProject = false

    var body: some View {
        @Bindable var state = appState

        List(selection: $state.selectedRepository) {
            Section("Projects") {
                ForEach(appState.repositories) { repo in
                    SidebarRepoRow(repository: repo)
                        .tag(repo)
                        .contextMenu {
                            Button("Show in Finder") {
                                NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: repo.path)
                            }
                            Divider()
                            Button("Remove from Grove", role: .destructive) {
                                appState.removeRepository(repo)
                            }
                        }
                }
            }
        }
        .listStyle(.sidebar)
        .frame(minWidth: 200)
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    showGetProject = true
                } label: {
                    Label("Get Project", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showGetProject) {
            GetProjectView()
                .frame(minWidth: 500, minHeight: 450)
        }
        .overlay {
            if appState.repositories.isEmpty {
                ContentUnavailableView {
                    Label("No Projects", systemImage: "folder")
                } description: {
                    Text("Get a project from GitHub to start.")
                } actions: {
                    Button("Get Project") {
                        showGetProject = true
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
    }
}
