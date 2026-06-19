#if os(iOS)
import FeatureKit
import GoatDesign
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
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack(path: $nav.path) {
            root
                .navigationDestination(for: CodeRoute.self) { route in
                    destination(route)
                        .toolbar(.hidden, for: .tabBar)
                }
        }
        .sheet(item: $pairingMethod) { method in
            PairingView(method: method, service: app.pairingService) { identity in
                pairingMethod = nil
                Task { await app.onPaired(identity) }
            }
        }
        .task(id: app.selectedID) { await app.connectSelected() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active, let daemon = app.activeDaemon else { return }
            if case .unreachable = daemon.connectionState {
                Task { await daemon.reconnect() }
            }
        }
    }

    @ViewBuilder private var root: some View {
        if !app.hasPairedDaemons {
            OnboardingView { pairingMethod = $0 }
        } else if let daemon = app.activeDaemon {
            VStack(spacing: 0) {
                ConnectionBanner(daemon: daemon)
                sessionList(daemon)
            }
        } else {
            ProgressView().task { await app.connectSelected() }
        }
    }

    @ViewBuilder private func sessionList(_ daemon: DaemonStore) -> some View {
        SessionListView(daemon: daemon, nav: nav)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    DaemonSwitcher(app: app, nav: nav)
                }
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

struct ConnectionBanner: View {
    let daemon: DaemonStore

    var body: some View {
        switch daemon.connectionState {
        case .connecting:
            banner(icon: "arrow.triangle.2.circlepath", tint: GoatColor.muted, text: "연결 중…", showSpinner: true)
        case .unreachable, .failed:
            banner(icon: "wifi.exclamationmark", tint: GoatColor.danger, text: "데몬에 연결할 수 없습니다") {
                Button("재연결") { Task { await daemon.reconnect() } }
                    .font(GoatFont.caption.weight(.semibold))
                    .buttonStyle(.borderless)
            }
        case let .versionMismatch(version):
            banner(icon: "exclamationmark.triangle", tint: GoatColor.tool,
                   text: "데몬 버전(v\(version))이 호환되지 않습니다")
        case .connected, .disconnected:
            EmptyView()
        }
    }

    @ViewBuilder
    private func banner(
        icon: String,
        tint: Color,
        text: String,
        showSpinner: Bool = false,
        @ViewBuilder trailing: () -> some View = { EmptyView() }
    ) -> some View {
        HStack(spacing: GoatSpacing.md) {
            if showSpinner {
                ProgressView().controlSize(.mini)
            } else {
                Image(systemName: icon).foregroundStyle(tint)
            }
            Text(text).font(GoatFont.caption).foregroundStyle(.secondary).lineLimit(1)
            Spacer(minLength: GoatSpacing.xs)
            trailing()
        }
        .padding(.horizontal, GoatSpacing.screenGutter)
        .padding(.vertical, GoatSpacing.sm)
        .frame(maxWidth: .infinity)
        .background(tint.opacity(GoatSurface.tintWeak))
    }
}

struct OnboardingView: View {
    let onPair: (PairingMethod) -> Void

    var body: some View {
        VStack(spacing: GoatSpacing.xl) {
            Image(systemName: "chevron.left.forwardslash.chevron.right")
                .font(.largeTitle).foregroundStyle(.tint)
            Text("goat-ios").font(.title2.weight(.bold))
            Text("호스트에서 다음을 실행해 페어링하세요").foregroundStyle(.secondary)
            Text("goat remote pair").font(GoatFont.codeBlock)
                .padding(GoatSpacing.md)
                .goatInlineCode()
            VStack(spacing: GoatSpacing.lg) {
                MethodButton(title: "QR 스캔", systemImage: "qrcode.viewfinder") { onPair(.scan) }
                MethodButton(title: "직접 입력", systemImage: "keyboard") { onPair(.manual) }
            }
            .padding(.top, GoatSpacing.md)
        }
        .padding(GoatSpacing.xxl)
    }
}

struct MethodButton: View {
    let title: LocalizedStringKey
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, GoatSpacing.sm)
        }
        .buttonStyle(.borderedProminent)
    }
}

#endif
