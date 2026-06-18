import Foundation
import Security
import X509

public struct DeviceKey {
    public let tag: Data
    let secKey: SecKey

    init(secKey: SecKey, tag: Data) {
        self.secKey = secKey
        self.tag = tag
    }

    public static func generate(tag: Data) throws -> DeviceKey {
        let access = SecAccessControlCreateWithFlags(
            nil,
            kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            .privateKeyUsage,
            nil
        )
        guard let access else { throw CryptoError.keyGeneration("access control") }

        var attributes: [String: Any] = [
            kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
            kSecAttrKeySizeInBits as String: 256,
            kSecPrivateKeyAttrs as String: [
                kSecAttrIsPermanent as String: true,
                kSecAttrApplicationTag as String: tag,
                kSecAttrAccessControl as String: access,
            ],
        ]
        #if !targetEnvironment(simulator)
        attributes[kSecAttrTokenID as String] = kSecAttrTokenIDSecureEnclave
        #endif

        var error: Unmanaged<CFError>?
        guard let key = SecKeyCreateRandomKey(attributes as CFDictionary, &error) else {
            throw CryptoError.keyGeneration(describe(error))
        }
        return DeviceKey(secKey: key, tag: tag)
    }

    public static func load(tag: Data) throws -> DeviceKey {
        let query: [String: Any] = [
            kSecClass as String: kSecClassKey,
            kSecAttrApplicationTag as String: tag,
            kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
            kSecReturnRef as String: true,
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let item else {
            throw CryptoError.keyGeneration("load status \(status)")
        }
        return DeviceKey(secKey: item as! SecKey, tag: tag)
    }

    public static func delete(tag: Data) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassKey,
            kSecAttrApplicationTag as String: tag,
        ]
        SecItemDelete(query as CFDictionary)
    }

    var certificatePrivateKey: Certificate.PrivateKey {
        get throws {
            do {
                return try Certificate.PrivateKey(secKey)
            } catch {
                throw CryptoError.signing(String(describing: error))
            }
        }
    }

    public func makeIdentity(deviceCertificateDER: Data) throws -> SecIdentity {
        guard let certificate = SecCertificateCreateWithData(nil, deviceCertificateDER as CFData) else {
            throw CryptoError.certificateParse
        }
        let label = String(decoding: tag, as: UTF8.self)
        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassCertificate,
            kSecValueRef as String: certificate,
            kSecAttrLabel as String: label,
        ]
        let status = SecItemAdd(addQuery as CFDictionary, nil)
        guard status == errSecSuccess || status == errSecDuplicateItem else {
            throw CryptoError.signing("store cert \(status)")
        }
        let query: [String: Any] = [
            kSecClass as String: kSecClassIdentity,
            kSecReturnRef as String: true,
            kSecAttrLabel as String: label,
        ]
        var item: CFTypeRef?
        let identityStatus = SecItemCopyMatching(query as CFDictionary, &item)
        guard identityStatus == errSecSuccess, let item else {
            throw CryptoError.signing("identity \(identityStatus)")
        }
        return item as! SecIdentity
    }
}

private func describe(_ error: Unmanaged<CFError>?) -> String {
    guard let error else { return "unknown" }
    return String(describing: error.takeRetainedValue())
}

public enum CSRBuilder {
    public static func makeCSRPEM(key: DeviceKey, commonName: String) throws -> String {
        let privateKey = try key.certificatePrivateKey
        let name = try DistinguishedName {
            CommonName(commonName)
        }
        do {
            let csr = try CertificateSigningRequest(
                version: .v1,
                subject: name,
                privateKey: privateKey,
                attributes: CertificateSigningRequest.Attributes(),
                signatureAlgorithm: .ecdsaWithSHA256
            )
            return try csr.serializeAsPEM().pemString
        } catch {
            throw CryptoError.csr(String(describing: error))
        }
    }
}
