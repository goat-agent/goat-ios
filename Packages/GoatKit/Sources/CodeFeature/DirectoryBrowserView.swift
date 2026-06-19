#if os(iOS)
import GoatDesign
import GoatProtocol
import GoatSession
import SwiftUI

struct DirectoryBrowserView: View {
    let daemon: DaemonStore
    @Bindable var nav: CodeNavigation
    let path: String

    @State private var resume: ResumeMode = .new
    @State private var showResume = false

    var body: some View {
        List {
            if let listing = daemon.directory, listing.path == path {
                if sortedChildren(listing.children).isEmpty {
                    Text("빈 디렉터리")
                        .font(GoatFont.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .listRowSeparator(.hidden)
                } else {
                    ForEach(sortedChildren(listing.children)) { entry in
                        row(entry)
                    }
                }
            } else {
                HStack { ProgressView(); Text("불러오는 중…").foregroundStyle(.secondary) }
            }
        }
        .listStyle(.plain)
        .navigationTitle(displayName)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            Button { showResume = true } label: {
                Label("여기서 세션 열기", systemImage: "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, GoatSpacing.xs)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, GoatSpacing.xl)
            .padding(.vertical, GoatSpacing.md)
            .background(.bar)
        }
        .confirmationDialog("세션 시작", isPresented: $showResume, titleVisibility: .visible) {
            Button("새 대화") { open(.new) }
            Button("최근 스레드 이어가기") { open(.latest) }
        }
        .onChange(of: daemon.lastOpenedSession) { _, session in
            if let session { nav.path.append(.chat(session)) }
        }
        .task { await daemon.listDirectory(path) }
    }

    @ViewBuilder private func row(_ entry: DirEntry) -> some View {
        switch entry.kind {
        case .directory:
            Button { nav.path.append(.directory(path: child(entry.name))) } label: {
                Label(entry.name, systemImage: "folder.fill")
            }
            .buttonStyle(.plain)
        case .file:
            Label(entry.name, systemImage: "doc").foregroundStyle(.secondary)
        case .symlink:
            Label(entry.name, systemImage: "arrow.triangle.turn.up.right.diamond").foregroundStyle(.secondary)
        }
    }

    private func open(_ resume: ResumeMode) {
        Task {
            await daemon.openSession(cwd: path, resume: resume)
        }
    }

    private func child(_ name: String) -> String {
        path.hasSuffix("/") ? path + name : path + "/" + name
    }

    private var displayName: String {
        path.split(separator: "/").last.map(String.init) ?? path
    }

    private func sortedChildren(_ children: [DirEntry]) -> [DirEntry] {
        children.sorted {
            if ($0.kind == .directory) != ($1.kind == .directory) { return $0.kind == .directory }
            return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }
}

#endif
