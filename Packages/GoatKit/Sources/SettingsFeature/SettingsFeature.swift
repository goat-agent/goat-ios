#if os(iOS)
import FeatureKit
import GoatKeychain
import GoatProtocol
import GoatSession
import SwiftUI

public struct SettingsFeature: AppFeature {
    public let id = "settings"
    public var tab: TabLabel { TabLabel(title: "Settings", systemImage: "gearshape") }

    private let app: AppModel
    private let onAddDaemon: (PairingMethod) -> Void

    public init(app: AppModel, onAddDaemon: @escaping (PairingMethod) -> Void) {
        self.app = app
        self.onAddDaemon = onAddDaemon
    }

    public func makeRoot() -> AnyView {
        AnyView(SettingsRootView(app: app, onAddDaemon: onAddDaemon))
    }
}

struct SettingsRootView: View {
    @Bindable var app: AppModel
    let onAddDaemon: (PairingMethod) -> Void
    @State private var showAddOptions = false

    var body: some View {
        NavigationStack {
            Form {
                Section("페어링된 데몬") {
                    ForEach(app.identities) { identity in
                        DaemonRow(identity: identity, connected: identity.id == app.selectedID)
                            .swipeActions {
                                Button("제거", role: .destructive) { app.remove(identity.id) }
                            }
                    }
                    Button { showAddOptions = true } label: {
                        Label("데몬 추가", systemImage: "plus")
                    }
                }
                Section("정보") {
                    LabeledContent("프로토콜", value: "v\(protocolVersion)")
                }
            }
            .navigationTitle("Settings")
            .confirmationDialog("데몬 추가", isPresented: $showAddOptions, titleVisibility: .visible) {
                Button("QR 스캔") { onAddDaemon(.scan) }
                Button("직접 입력") { onAddDaemon(.manual) }
            }
        }
    }
}

struct DaemonRow: View {
    let identity: DaemonIdentity
    let connected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(identity.label).font(.headline)
                if connected {
                    Circle().fill(.green).frame(width: 8, height: 8)
                }
            }
            Text("\(identity.host):\(identity.port)").font(.caption).foregroundStyle(.secondary)
            Text(String(identity.fingerprint.prefix(12))).font(.caption2.monospaced()).foregroundStyle(.tertiary)
        }
    }
}

#endif
