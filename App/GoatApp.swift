import CodeFeature
import FeatureKit
import GoatKeychain
import GoatSession
import SettingsFeature
import SwiftUI

@main
struct GoatApp: App {
    @State private var app = AppModel(store: KeychainCredentialStore())
    @State private var pairingMethod: PairingMethod?

    var body: some Scene {
        WindowGroup {
            RootTabView(features: [
                CodeFeature(app: app),
                SettingsFeature(app: app, onAddDaemon: { pairingMethod = $0 }),
            ])
            .sheet(item: $pairingMethod) { method in
                PairingView(method: method, service: app.pairingService) { identity in
                    pairingMethod = nil
                    Task { await app.onPaired(identity) }
                }
            }
        }
    }
}
