import Foundation
import GoatKeychain
import GoatProtocol
import GoatTransport

@MainActor
@Observable
public final class AppModel {
    public private(set) var identities: [DaemonIdentity] = []
    public private(set) var selectedID: DaemonIdentity.ID?
    public private(set) var activeDaemon: DaemonStore?

    private let store: any CredentialStore

    public init(store: any CredentialStore) {
        self.store = store
        reload()
    }

    public var hasPairedDaemons: Bool { !identities.isEmpty }

    public var pairingService: PairingService { PairingService(store: store) }

    public func reload() {
        identities = (try? store.loadAll()) ?? []
        if selectedID == nil { selectedID = identities.first?.id }
    }

    public func select(_ id: DaemonIdentity.ID) async {
        guard id != selectedID || activeDaemon == nil else { return }
        activeDaemon?.disconnect()
        selectedID = id
        guard let credential = try? store.credential(for: id) else {
            activeDaemon = nil
            return
        }
        let daemon = DaemonStore(credential: credential)
        activeDaemon = daemon
        await daemon.connect()
        await daemon.listSessions()
    }

    public func connectSelected() async {
        guard let selectedID else { return }
        await select(selectedID)
    }

    public func onPaired(_ identity: DaemonIdentity) async {
        reload()
        await select(identity.id)
    }

    public func remove(_ id: DaemonIdentity.ID) {
        if id == selectedID {
            activeDaemon?.disconnect()
            activeDaemon = nil
            selectedID = nil
        }
        try? store.remove(id: id)
        reload()
    }
}
