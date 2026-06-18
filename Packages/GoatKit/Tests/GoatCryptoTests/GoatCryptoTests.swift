import Foundation
import Testing
@testable import GoatCrypto

@Test func fingerprintIsLowercaseHexSHA256() {
    let data = Data("hello".utf8)
    let fp = Fingerprint.sha256Hex(ofDER: data)
    #expect(fp == "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824")
    #expect(fp.count == 64)
    #expect(fp == fp.lowercased())
}

@Test func pemRoundTrips() throws {
    let der = Data((0..<100).map { UInt8($0) })
    let pem = PEM.encode(der, label: "CERTIFICATE")
    #expect(pem.hasPrefix("-----BEGIN CERTIFICATE-----"))
    let decoded = try PEM.decode(pem, label: "CERTIFICATE")
    #expect(decoded == der)
}

@Test func pemDecodeRejectsWrongLabel() {
    let pem = PEM.encode(Data([1, 2, 3]), label: "CERTIFICATE")
    #expect(throws: CryptoError.self) {
        _ = try PEM.decode(pem, label: "CERTIFICATE REQUEST")
    }
}

@Test func keychainBackedKeyProducesValidCSR() throws {
    try withKnownIssue("Secure Enclave keychain insert needs entitlements unavailable on this host", isIntermittent: true) {
        let tag = Data("fyi.goat.ios.test.\(UUID().uuidString)".utf8)
        defer { DeviceKey.delete(tag: tag) }
        let key = try DeviceKey.generate(tag: tag)
        let pem = try CSRBuilder.makeCSRPEM(key: key, commonName: "goat-ios-device")
        #expect(pem.contains("-----BEGIN CERTIFICATE REQUEST-----"))
        #expect(pem.contains("-----END CERTIFICATE REQUEST-----"))
        let reloaded = try DeviceKey.load(tag: tag)
        #expect(reloaded.tag == tag)
    }
}
