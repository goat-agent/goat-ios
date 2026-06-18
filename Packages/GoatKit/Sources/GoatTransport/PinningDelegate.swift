import Foundation
import GoatCrypto

public struct PinnedTLSConfig {
    public let serverFingerprint: String
    public let identity: SecIdentity?

    public init(serverFingerprint: String, identity: SecIdentity? = nil) {
        self.serverFingerprint = serverFingerprint
        self.identity = identity
    }
}

final class PinningDelegate: NSObject, URLSessionDelegate {
    private let config: PinnedTLSConfig
    let mismatch = MismatchBox()

    init(config: PinnedTLSConfig) {
        self.config = config
    }

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        switch challenge.protectionSpace.authenticationMethod {
        case NSURLAuthenticationMethodServerTrust:
            guard let trust = challenge.protectionSpace.serverTrust, let leaf = leafCertificate(trust) else {
                completionHandler(.cancelAuthenticationChallenge, nil)
                return
            }
            let presented = Fingerprint.sha256Hex(ofDER: leaf)
            guard presented == config.serverFingerprint else {
                mismatch.presented = presented
                completionHandler(.cancelAuthenticationChallenge, nil)
                return
            }
            completionHandler(.useCredential, URLCredential(trust: trust))
        case NSURLAuthenticationMethodClientCertificate:
            guard let identity = config.identity else {
                // Pairing phase: no device certificate exists yet. The daemon
                // requests but does not mandate a client certificate, so proceed
                // with the handshake anonymously instead of cancelling it.
                completionHandler(.performDefaultHandling, nil)
                return
            }
            let credential = URLCredential(identity: identity, certificates: nil, persistence: .forSession)
            completionHandler(.useCredential, credential)
        default:
            completionHandler(.performDefaultHandling, nil)
        }
    }

    private func leafCertificate(_ trust: SecTrust) -> Data? {
        guard let chain = SecTrustCopyCertificateChain(trust) as? [SecCertificate],
              let leaf = chain.first
        else { return nil }
        return SecCertificateCopyData(leaf) as Data
    }
}

final class MismatchBox: @unchecked Sendable {
    private let lock = NSLock()
    private var value: String?
    var presented: String? {
        get { lock.lock(); defer { lock.unlock() }; return value }
        set { lock.lock(); value = newValue; lock.unlock() }
    }
}
