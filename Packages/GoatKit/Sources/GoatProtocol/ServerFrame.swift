public enum SessionLiveState: Codable, Sendable, Equatable {
    case idle
    case active
    case waitingOnAsk

    public init(from decoder: any Decoder) throws {
        switch try TypeTagged.variantName(decoder) {
        case "Idle": self = .idle
        case "Active": self = .active
        case "WaitingOnAsk": self = .waitingOnAsk
        case let other:
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "unknown SessionLiveState \(other)"))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        switch self {
        case .idle: try encoder.encodeUnitVariant("Idle")
        case .active: try encoder.encodeUnitVariant("Active")
        case .waitingOnAsk: try encoder.encodeUnitVariant("WaitingOnAsk")
        }
    }
}

public struct SessionInfo: Hashable, Codable, Sendable, Identifiable {
    public let session: SessionId
    public let cwd: String
    public let state: SessionLiveState
    public let windows: Int
    public let ageMs: Int64
    public let tokens: UInt64

    public var id: SessionId { session }

    enum CodingKeys: String, CodingKey {
        case session, cwd, state, windows, tokens
        case ageMs = "age_ms"
    }
}

public enum DirEntryKind: Codable, Sendable, Equatable {
    case directory
    case file
    case symlink

    public init(from decoder: any Decoder) throws {
        switch try TypeTagged.variantName(decoder) {
        case "Directory": self = .directory
        case "File": self = .file
        case "Symlink": self = .symlink
        case let other:
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "unknown DirEntryKind \(other)"))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        switch self {
        case .directory: try encoder.encodeUnitVariant("Directory")
        case .file: try encoder.encodeUnitVariant("File")
        case .symlink: try encoder.encodeUnitVariant("Symlink")
        }
    }
}

public struct DirEntry: Hashable, Codable, Sendable, Identifiable {
    public let name: String
    public let kind: DirEntryKind
    public var id: String { name }
}

public let protocolVersion: UInt32 = 3

public enum ServerFrame: Sendable {
    case welcome(version: UInt32, clientId: ClientId)
    case sessionOpened(session: SessionId)
    case snapshot(Snapshot)
    case event(session: SessionId, seq: UInt64, event: SessionEvent)
    case sessions([SessionInfo])
    case directory(path: String, children: [DirEntry])
    case correlationAssigned(session: SessionId, correlation: UInt64, task: TaskId)
    case presence(session: SessionId, clients: [ClientId])
    case error(message: String)
    case versionMismatch(daemonVersion: UInt32)
    case unknown(String)
}

public struct Snapshot: Sendable {
    public let session: SessionId
    public let watermark: UInt64
    public let target: ModelTarget?
    public let transcript: [TranscriptEntry]
    public let contextTokens: UInt32?
    public let compactionThreshold: UInt32?
    public let mode: Mode

    public init(
        session: SessionId,
        watermark: UInt64,
        target: ModelTarget?,
        transcript: [TranscriptEntry],
        contextTokens: UInt32?,
        compactionThreshold: UInt32?,
        mode: Mode
    ) {
        self.session = session
        self.watermark = watermark
        self.target = target
        self.transcript = transcript
        self.contextTokens = contextTokens
        self.compactionThreshold = compactionThreshold
        self.mode = mode
    }
}

extension Snapshot: Decodable {
    enum CodingKeys: String, CodingKey {
        case session, watermark, target, transcript, mode
        case contextTokens = "context_tokens"
        case compactionThreshold = "compaction_threshold"
    }
}

extension ServerFrame: Decodable {
    public init(from decoder: any Decoder) throws {
        let name: String
        do {
            name = try TypeTagged.variantName(decoder)
        } catch {
            self = .unknown("")
            return
        }
        switch name {
        case "Welcome": let b = try WelcomeBody(from: decoder); self = .welcome(version: b.version, clientId: b.clientId)
        case "SessionOpened": let b = try SessionBody(from: decoder); self = .sessionOpened(session: b.session)
        case "Snapshot": self = .snapshot(try Snapshot(from: decoder))
        case "Event": let b = try EventBody(from: decoder); self = .event(session: b.session, seq: b.seq, event: b.event)
        case "Sessions": let b = try SessionsBody(from: decoder); self = .sessions(b.sessions)
        case "Directory": let b = try DirectoryBody(from: decoder); self = .directory(path: b.path, children: b.children)
        case "CorrelationAssigned": let b = try CorrelationBody(from: decoder); self = .correlationAssigned(session: b.session, correlation: b.correlation, task: b.task)
        case "Presence": let b = try PresenceBody(from: decoder); self = .presence(session: b.session, clients: b.clients)
        case "Error": let b = try ErrorBody(from: decoder); self = .error(message: b.message)
        case "VersionMismatch": let b = try VersionBody(from: decoder); self = .versionMismatch(daemonVersion: b.daemonVersion)
        default: self = .unknown(name)
        }
    }

    private struct WelcomeBody: Decodable {
        let version: UInt32; let clientId: ClientId
        enum CodingKeys: String, CodingKey { case version; case clientId = "client_id" }
    }
    private struct SessionBody: Decodable { let session: SessionId }
    private struct EventBody: Decodable { let session: SessionId; let seq: UInt64; let event: SessionEvent }
    private struct SessionsBody: Decodable { let sessions: [SessionInfo] }
    private struct DirectoryBody: Decodable { let path: String; let children: [DirEntry] }
    private struct CorrelationBody: Decodable {
        let session: SessionId; let correlation: UInt64; let task: TaskId
        enum CodingKeys: String, CodingKey { case session, correlation, task }
        init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            session = try c.decode(SessionId.self, forKey: .session)
            correlation = UInt64(try c.decode(String.self, forKey: .correlation)) ?? 0
            task = try c.decode(TaskId.self, forKey: .task)
        }
    }
    private struct PresenceBody: Decodable { let session: SessionId; let clients: [ClientId] }
    private struct ErrorBody: Decodable { let message: String }
    private struct VersionBody: Decodable {
        let daemonVersion: UInt32
        enum CodingKeys: String, CodingKey { case daemonVersion = "daemon_version" }
    }
}
