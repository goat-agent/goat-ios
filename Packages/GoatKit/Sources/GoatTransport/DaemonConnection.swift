import Foundation
import GoatCrypto
import GoatKeychain
import GoatProtocol

public enum ConnectionError: Error, Equatable {
    case handshakeFailed
    case versionMismatch(daemonVersion: UInt32)
    case identity(String)
    case closed
}

public actor DaemonConnection {
    private let credential: DeviceCredential
    private var task: URLSessionWebSocketTask?
    private var session: URLSession?
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public private(set) var clientId: ClientId?

    public init(credential: DeviceCredential) {
        self.credential = credential
    }

    public func connect() async throws -> AsyncStream<ServerFrame> {
        let key = try DeviceKey.load(tag: credential.keyTag)
        let der = try ParsedCertificate(pem: credential.deviceCertificatePEM).der
        let identity = try key.makeIdentity(deviceCertificateDER: der)
        let config = PinnedTLSConfig(
            serverFingerprint: credential.identity.fingerprint,
            identity: identity
        )
        let delegate = PinningDelegate(config: config)
        let session = URLSession(configuration: .ephemeral, delegate: delegate, delegateQueue: nil)
        self.session = session

        let url = URL(string: "wss://\(credential.identity.host):\(credential.identity.port)/ws")!
        let task = session.webSocketTask(with: url)
        self.task = task
        task.resume()

        try await send(.hello(version: protocolVersion))
        let welcome = try await receiveFrame()
        switch welcome {
        case let .welcome(version, clientId):
            guard version == protocolVersion else { throw ConnectionError.versionMismatch(daemonVersion: version) }
            self.clientId = clientId
        case let .versionMismatch(daemonVersion):
            throw ConnectionError.versionMismatch(daemonVersion: daemonVersion)
        default:
            throw ConnectionError.handshakeFailed
        }

        return makeStream()
    }

    public func send(_ frame: ClientFrame) async throws {
        guard let task else { throw ConnectionError.closed }
        let data = try encoder.encode(frame)
        try await task.send(.string(String(decoding: data, as: UTF8.self)))
    }

    public func close() {
        task?.cancel(with: .normalClosure, reason: nil)
        session?.finishTasksAndInvalidate()
        task = nil
        session = nil
    }

    private func makeStream() -> AsyncStream<ServerFrame> {
        AsyncStream { continuation in
            let pump = Task {
                while !Task.isCancelled {
                    do {
                        let frame = try await self.receiveFrame()
                        continuation.yield(frame)
                    } catch {
                        continuation.finish()
                        break
                    }
                }
            }
            continuation.onTermination = { _ in pump.cancel() }
        }
    }

    private func receiveFrame() async throws -> ServerFrame {
        guard let task else { throw ConnectionError.closed }
        let message = try await task.receive()
        let data: Data
        switch message {
        case let .string(text): data = Data(text.utf8)
        case let .data(bytes): data = bytes
        @unknown default: throw ConnectionError.closed
        }
        return try decoder.decode(ServerFrame.self, from: data)
    }
}
