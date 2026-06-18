import Foundation

public struct PairPayload: Equatable, Sendable {
    public let code: String
    public let fingerprint: String
    public let address: String?

    public init(code: String, fingerprint: String, address: String?) {
        self.code = code
        self.fingerprint = fingerprint
        self.address = address
    }

    public static func parse(_ raw: String) -> PairPayload? {
        let prefix = "goat-pair:"
        guard raw.hasPrefix(prefix) else { return nil }
        let query = String(raw.dropFirst(prefix.count))
        var fields: [String: String] = [:]
        for pair in query.split(separator: "&") {
            let parts = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            guard parts.count == 2 else { continue }
            fields[String(parts[0])] = String(parts[1])
        }
        guard let code = fields["code"], !code.isEmpty,
              let fingerprint = fields["fp"], !fingerprint.isEmpty
        else { return nil }
        let addr = fields["addr"]
        return PairPayload(code: code, fingerprint: fingerprint, address: addr?.isEmpty == true ? nil : addr)
    }
}

public struct HostAddress: Equatable, Sendable {
    public let host: String
    public let port: Int

    public init(host: String, port: Int) {
        self.host = host
        self.port = port
    }

    public init?(_ address: String) {
        guard let separator = address.lastIndex(of: ":") else { return nil }
        let host = String(address[..<separator])
        let portString = address[address.index(after: separator)...]
        guard !host.isEmpty, let port = Int(portString), (1...65535).contains(port) else { return nil }
        self.host = host
        self.port = port
    }

    public var description: String { "\(host):\(port)" }
}
