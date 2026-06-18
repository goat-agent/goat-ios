import Foundation
import GoatCrypto

public struct DaemonIdentity: Identifiable, Sendable, Codable, Hashable {
    public let id: String
    public var label: String
    public var host: String
    public var port: Int
    public let fingerprint: String
    public let pairedAt: Int64

    public init(id: String, label: String, host: String, port: Int, fingerprint: String, pairedAt: Int64) {
        self.id = id
        self.label = label
        self.host = host
        self.port = port
        self.fingerprint = fingerprint
        self.pairedAt = pairedAt
    }
}

public struct DeviceCredential: Sendable {
    public let identity: DaemonIdentity
    public let keyTag: Data
    public let deviceCertificatePEM: String
    public let caCertificatePEM: String

    public init(identity: DaemonIdentity, keyTag: Data, deviceCertificatePEM: String, caCertificatePEM: String) {
        self.identity = identity
        self.keyTag = keyTag
        self.deviceCertificatePEM = deviceCertificatePEM
        self.caCertificatePEM = caCertificatePEM
    }
}
