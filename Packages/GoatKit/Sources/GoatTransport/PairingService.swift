import Foundation
import GoatCrypto
import GoatKeychain

public enum PairingError: Error, Equatable {
    case fingerprintMismatch(expected: String, presented: String)
    case codeRejected
    case badCSR
    case enrollFailed
    case unreachable
    case malformedResponse
}

public struct PairingService: Sendable {
    private let store: any CredentialStore

    public init(store: any CredentialStore) {
        self.store = store
    }

    public func pair(payload: PairPayload, address: HostAddress, label: String) async throws -> DaemonIdentity {
        let keyTag = Data("fyi.goat.ios.key.\(UUID().uuidString)".utf8)
        let key: DeviceKey
        do {
            key = try DeviceKey.generate(tag: keyTag)
        } catch {
            throw PairingError.badCSR
        }

        let csrPEM: String
        do {
            csrPEM = try CSRBuilder.makeCSRPEM(key: key, commonName: "goat-ios-\(label)")
        } catch {
            DeviceKey.delete(tag: keyTag)
            throw PairingError.badCSR
        }

        let config = PinnedTLSConfig(serverFingerprint: payload.fingerprint)
        let delegate = PinningDelegate(config: config)
        let session = URLSession(configuration: .ephemeral, delegate: delegate, delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }

        var request = URLRequest(url: URL(string: "https://\(address.description)/pair")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.assumesHTTP3Capable = false
        request.httpBody = try JSONEncoder().encode(PairRequest(code: payload.code, csrPem: csrPEM))

        let response: PairResponse
        let identity: DaemonIdentity
        do {
            let (data, urlResponse) = try await session.data(for: request)
            guard let http = urlResponse as? HTTPURLResponse else { throw PairingError.unreachable }
            switch http.statusCode {
            case 200: break
            case 403: throw PairingError.codeRejected
            case 400: throw PairingError.badCSR
            default: throw PairingError.enrollFailed
            }
            guard let decoded = try? JSONDecoder().decode(PairResponse.self, from: data) else {
                throw PairingError.malformedResponse
            }
            response = decoded
        } catch let error as PairingError {
            DeviceKey.delete(tag: keyTag)
            throw error
        } catch {
            DeviceKey.delete(tag: keyTag)
            if let presented = delegate.mismatch.presented {
                throw PairingError.fingerprintMismatch(expected: payload.fingerprint, presented: presented)
            }
            throw PairingError.unreachable
        }

        do {
            let deviceCert = try ParsedCertificate(pem: response.deviceCertPem)
            identity = DaemonIdentity(
                id: String(deviceCert.fingerprint.prefix(12)),
                label: label,
                host: address.host,
                port: address.port,
                fingerprint: payload.fingerprint,
                pairedAt: Int64(Date().timeIntervalSince1970 * 1000)
            )
            let credential = DeviceCredential(
                identity: identity,
                keyTag: keyTag,
                deviceCertificatePEM: response.deviceCertPem,
                caCertificatePEM: response.caCertPem
            )
            try store.save(credential)
        } catch {
            DeviceKey.delete(tag: keyTag)
            throw PairingError.malformedResponse
        }
        return identity
    }
}

private struct PairRequest: Encodable {
    let code: String
    let csrPem: String
    enum CodingKeys: String, CodingKey {
        case code
        case csrPem = "csr_pem"
    }
}

private struct PairResponse: Decodable {
    let deviceCertPem: String
    let caCertPem: String
    enum CodingKeys: String, CodingKey {
        case deviceCertPem = "device_cert_pem"
        case caCertPem = "ca_cert_pem"
    }
}
