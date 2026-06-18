#if os(iOS)
import FeatureKit
import GoatProtocol
import GoatSession
import SwiftUI

public struct CodeFeature: AppFeature {
    public let id = "code"
    public var tab: TabLabel { TabLabel(title: "Code", systemImage: "chevron.left.forwardslash.chevron.right") }

    private let app: AppModel

    public init(app: AppModel) {
        self.app = app
    }

    public func makeRoot() -> AnyView {
        AnyView(CodeRootView(app: app))
    }
}

struct CodeRootView: View {
    @Bindable var app: AppModel
    @State private var nav = CodeNavigation()
    @State private var pairingMethod: PairingMethod?

    var body: some View {
        NavigationStack(path: $nav.path) {
            root
                .navigationDestination(for: CodeRoute.self) { route in
                    destination(route)
                }
        }
        .sheet(item: $pairingMethod) { method in
            PairingView(method: method, service: app.pairingService) { identity in
                pairingMethod = nil
                Task { await app.onPaired(identity) }
            }
        }
        .task(id: app.selectedID) { await app.connectSelected() }
    }

    @ViewBuilder private var root: some View {
        if !app.hasPairedDaemons {
            OnboardingView { pairingMethod = $0 }
        } else if let daemon = app.activeDaemon {
            SessionListView(daemon: daemon, nav: nav)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        DaemonSwitcher(app: app, nav: nav)
                    }
                }
        } else {
            ProgressView().task { await app.connectSelected() }
        }
    }

    @ViewBuilder private func destination(_ route: CodeRoute) -> some View {
        if let daemon = app.activeDaemon {
            switch route {
            case .newSession:
                DirectoryBrowserView(daemon: daemon, nav: nav, path: "/")
            case let .directory(path):
                DirectoryBrowserView(daemon: daemon, nav: nav, path: path)
            case let .chat(session):
                let title = daemon.sessions.first { $0.session == session }
                    .map { sessionTitle($0.cwd) }
                if let store = daemon.sessionStore(for: session) {
                    ChatView(store: store, title: title)
                } else {
                    ProgressView().task {
                        _ = await daemon.attach(session)
                    }
                }
            }
        }
    }
}

func sessionTitle(_ cwd: String) -> String {
    cwd.split(separator: "/").last.map(String.init) ?? cwd
}

struct DaemonSwitcher: View {
    @Bindable var app: AppModel
    let nav: CodeNavigation

    var body: some View {
        if app.identities.count > 1 {
            Menu {
                ForEach(app.identities) { identity in
                    Button {
                        nav.resetToRoot()
                        Task { await app.select(identity.id) }
                    } label: {
                        Label(identity.label, systemImage: identity.id == app.selectedID ? "checkmark" : "server.rack")
                    }
                }
            } label: {
                Image(systemName: "server.rack")
            }
        }
    }
}

struct OnboardingView: View {
    let onPair: (PairingMethod) -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "chevron.left.forwardslash.chevron.right")
                .font(.largeTitle).foregroundStyle(.tint)
            Text("goat-ios").font(.title2.weight(.bold))
            Text("호스트에서 다음을 실행해 페어링하세요").foregroundStyle(.secondary)
            Text("goat remote pair").font(.callout.monospaced())
                .padding(8).background(.quaternary.opacity(0.3), in: RoundedRectangle(cornerRadius: 6))
            VStack(spacing: 12) {
                MethodButton(title: "QR 스캔", systemImage: "qrcode.viewfinder") { onPair(.scan) }
                MethodButton(title: "직접 입력", systemImage: "keyboard") { onPair(.manual) }
            }
            .padding(.top, 8)
        }
        .padding(24)
    }
}

#endif
