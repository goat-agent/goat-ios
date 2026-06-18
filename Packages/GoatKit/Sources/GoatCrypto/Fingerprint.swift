import CryptoKit
import Foundation

public enum CryptoError: Error, Equatable {
    case keyGeneration(String)
    case signing(String)
    case csr(String)
    case certificateParse
    case pem
}

public enum Fingerprint {
    public static func sha256Hex(ofDER der: Data) -> String {
        let digest = SHA256.hash(data: der)
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}

public enum PEM {
    public static func encode(_ der: Data, label: String) -> String {
        let base64 = der.base64EncodedString(options: [.lineLength64Characters, .endLineWithLineFeed])
        return "-----BEGIN \(label)-----\n\(base64)\n-----END \(label)-----\n"
    }

    public static func decode(_ pem: String, label: String) throws -> Data {
        let begin = "-----BEGIN \(label)-----"
        let end = "-----END \(label)-----"
        guard let lower = pem.range(of: begin), let upper = pem.range(of: end) else {
            throw CryptoError.pem
        }
        let body = pem[lower.upperBound..<upper.lowerBound]
        let base64 = body.filter { !$0.isWhitespace }
        guard let data = Data(base64Encoded: String(base64)) else { throw CryptoError.pem }
        return data
    }
}
