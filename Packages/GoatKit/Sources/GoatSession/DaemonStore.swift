import Foundation
import GoatKeychain
import GoatProtocol
import GoatTransport

public enum ConnectionState: Equatable, Sendable {
    case disconnected
    case connecting
    case connected(ClientId)
    case unreachable
    case versionMismatch(daemonVersion: UInt32)
    case failed(String)
}

@MainActor
@Observable
public final class DaemonStore {
    public let identity: DaemonIdentity
    public private(set) var connectionState: ConnectionState = .disconnected
    public private(set) var sessions: [SessionInfo] = []
    public private(set) var didLoadSessions = false
    public private(set) var directory: DirectoryListing?
    public private(set) var lastOpenedSession: SessionId?

    private let credential: DeviceCredential
    private var connection: DaemonConnection?
    private var pump: Task<Void, Never>?
    private var sessionStores: [SessionId: SessionStore] = [:]

    public init(credential: DeviceCredential) {
        self.identity = credential.identity
        self.credential = credential
    }

    public func connect() async {
        connectionState = .connecting
        didLoadSessions = false
        let connection = DaemonConnection(credential: credential)
        self.connection = connection
        do {
            let stream = try await connection.connect()
            let clientId = await connection.clientId ?? 0
            connectionState = .connected(clientId)
            pump = Task { [weak self] in
                for await frame in stream {
                    guard let self else { break }
                    self.route(frame)
                }
                self?.markDisconnected()
            }
        } catch let ConnectionError.versionMismatch(version) {
            connectionState = .versionMismatch(daemonVersion: version)
        } catch {
            connectionState = .unreachable
        }
    }

    public func disconnect() {
        pump?.cancel()
        pump = nil
        let connection = connection
        Task { await connection?.close() }
        self.connection = nil
        connectionState = .disconnected
    }

    public func reconnect() async {
        pump?.cancel()
        pump = nil
        let stale = connection
        connection = nil
        await stale?.close()
        await connect()
        if case .connected = connectionState {
            await listSessions()
        }
    }

    public func listSessions() async {
        try? await connection?.send(.listSessions)
    }

    public func listDirectory(_ path: String) async {
        try? await connection?.send(.listDirectory(path: path))
    }

    public func killSession(_ id: SessionId) async {
        try? await connection?.send(.killSession(session: id))
        await listSessions()
    }

    public func openSession(cwd: String, resume: ResumeMode) async {
        try? await connection?.send(.openSession(cwd: cwd, resume: resume))
    }

    public func attach(_ id: SessionId) async -> SessionStore? {
        guard let connection else { return nil }
        let store = sessionStores[id] ?? SessionStore(session: id, connection: connection)
        sessionStores[id] = store
        try? await connection.send(.attach(session: id))
        return store
    }

    public func sessionStore(for id: SessionId) -> SessionStore? {
        sessionStores[id]
    }

    private func route(_ frame: ServerFrame) {
        switch frame {
        case let .sessions(list):
            sessions = list
            didLoadSessions = true
        case let .directory(path, children):
            directory = DirectoryListing(path: path, children: children)
        case let .sessionOpened(session):
            if let connection {
                let store = SessionStore(session: session, connection: connection)
                sessionStores[session] = store
            }
            lastOpenedSession = session
        case let .detached(session):
            sessionStores.removeValue(forKey: session)
        case let .versionMismatch(version):
            connectionState = .versionMismatch(daemonVersion: version)
        case let .snapshot(snapshot):
            sessionStores[snapshot.session]?.ingest(frame)
        case let .event(session, _, _):
            sessionStores[session]?.ingest(frame)
        case let .presence(session, _):
            sessionStores[session]?.ingest(frame)
        case let .correlationAssigned(session, _, _):
            sessionStores[session]?.ingest(frame)
        case .welcome, .threads, .pairingCode, .devices, .deviceRevoked, .error, .unknown:
            break
        }
    }

    private func markDisconnected() {
        if case .connected = connectionState {
            connectionState = .unreachable
        }
    }
}

public struct DirectoryListing: Equatable, Sendable {
    public let path: String
    public let children: [DirEntry]
}
