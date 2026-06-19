#if os(iOS)
import GoatDesign
import GoatProtocol
import GoatSession
import SwiftUI

struct SessionListView: View {
    let daemon: DaemonStore
    @Bindable var nav: CodeNavigation

    var body: some View {
        Group {
            if !daemon.didLoadSessions {
                ProgressView("세션 불러오는 중…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if daemon.sessions.isEmpty {
                ContentUnavailableView {
                    Label("실행 중인 세션 없음", systemImage: "terminal")
                } description: {
                    Text("새 세션을 시작하세요")
                } actions: {
                    Button("새 세션 시작") { nav.path.append(.newSession) }
                        .buttonStyle(.borderedProminent)
                }
            } else {
                List {
                    ForEach(daemon.sessions) { session in
                        Button { open(session) } label: { SessionCard(session: session) }
                            .buttonStyle(.plain)
                            .swipeActions {
                                Button("종료", role: .destructive) {
                                    Task { await daemon.killSession(session.session) }
                                }
                            }
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("Sessions")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { nav.path.append(.newSession) } label: { Image(systemName: "plus") }
            }
        }
        .refreshable { await daemon.listSessions() }
        .task { await daemon.listSessions() }
    }

    private func open(_ session: SessionInfo) {
        Task {
            _ = await daemon.attach(session.session)
            nav.openChat(session.session)
        }
    }
}

struct SessionCard: View {
    let session: SessionInfo

    var body: some View {
        HStack(spacing: GoatSpacing.md) {
            StateDot(state: session.state)
            VStack(alignment: .leading, spacing: GoatSpacing.xxs) {
                Text(lastComponent).font(.headline)
                Text(session.cwd).font(GoatFont.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                HStack(spacing: GoatSpacing.md) {
                    Text(tokensLabel)
                    Text("·")
                    Text(ageLabel)
                    if session.windows > 1 {
                        Text("·")
                        Text("\(session.windows) windows")
                    }
                }
                .font(GoatFont.metaLabel).foregroundStyle(.tertiary)
            }
            Spacer()
        }
        .padding(.vertical, GoatSpacing.xs)
    }

    private var lastComponent: String {
        sessionTitle(session.cwd)
    }

    private var tokensLabel: String {
        session.tokens >= 1000 ? String(format: "%.1fk", Double(session.tokens) / 1000) : "\(session.tokens)"
    }

    private var ageLabel: String {
        let seconds = Double(session.ageMs) / 1000
        if seconds < 60 { return "\(Int(seconds))초 전" }
        if seconds < 3600 { return "\(Int(seconds / 60))분 전" }
        return "\(Int(seconds / 3600))시간 전"
    }
}

#endif
