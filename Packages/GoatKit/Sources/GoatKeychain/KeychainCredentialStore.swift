import Foundation
import GoatCrypto
import Security

public enum KeychainError: Error {
    case status(OSStatus)
    case decode
    case notFound
}

public protocol CredentialStore: Sendable {
    func save(_ credential: DeviceCredential) throws
    func loadAll() throws -> [DaemonIdentity]
    func credential(for id: String) throws -> DeviceCredential
    func remove(id: String) throws
}

public struct KeychainCredentialStore: CredentialStore {
    private let service = "fyi.goat.ios.device"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init() {}

    public func save(_ credential: DeviceCredential) throws {
        let record = StoredRecord(
            identity: credential.identity,
            keyTag: credential.keyTag,
            deviceCertificatePEM: credential.deviceCertificatePEM,
            caCertificatePEM: credential.caCertificatePEM
        )
        let data = try encoder.encode(record)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: credential.identity.id,
        ]
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var insert = query
            insert.merge(attributes) { _, new in new }
            let addStatus = SecItemAdd(insert as CFDictionary, nil)
            guard addStatus == errSecSuccess else { throw KeychainError.status(addStatus) }
        } else if status != errSecSuccess {
            throw KeychainError.status(status)
        }
    }

    public func loadAll() throws -> [DaemonIdentity] {
        try records().map(\.identity)
    }

    public func credential(for id: String) throws -> DeviceCredential {
        guard let record = try records().first(where: { $0.identity.id == id }) else {
            throw KeychainError.notFound
        }
        return DeviceCredential(
            identity: record.identity,
            keyTag: record.keyTag,
            deviceCertificatePEM: record.deviceCertificatePEM,
            caCertificatePEM: record.caCertificatePEM
        )
    }

    public func remove(id: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: id,
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.status(status)
        }
    }

    private func records() throws -> [StoredRecord] {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecMatchLimit as String: kSecMatchLimitAll,
            kSecReturnData as String: true,
        ]
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return [] }
        guard status == errSecSuccess, let items = result as? [Data] else {
            throw KeychainError.status(status)
        }
        return items.compactMap { try? decoder.decode(StoredRecord.self, from: $0) }
    }
}

private struct StoredRecord: Codable {
    let identity: DaemonIdentity
    let keyTag: Data
    let deviceCertificatePEM: String
    let caCertificatePEM: String
}
