import Foundation
import X509

public struct ParsedCertificate: Sendable {
    public let der: Data
    public let pem: String
    public var fingerprint: String { Fingerprint.sha256Hex(ofDER: der) }

    public init(pem: String) throws {
        let der = try PEM.decode(pem, label: "CERTIFICATE")
        _ = try? Certificate(derEncoded: Array(der))
        self.der = der
        self.pem = pem
    }
}
