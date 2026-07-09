public enum ResumeMode: Sendable, Equatable, Encodable {
    case new
    case latest
    case thread(threadId: Int64)

    public func encode(to encoder: any Encoder) throws {
        switch self {
        case .new:
            try encoder.encodeUnitVariant("New")
        case .latest:
            try encoder.encodeUnitVariant("Latest")
        case .thread(let id):
            try encoder.encodeTagged("Thread", ThreadBody(threadId: id))
        }
    }

    private struct ThreadBody: Encodable {
        let threadId: Int64
        enum CodingKeys: String, CodingKey { case threadId = "thread_id" }
    }
}

public enum ClientFrame: Sendable, Equatable, Encodable {
    case hello(version: UInt32)
    case openSession(cwd: String, resume: ResumeMode)
    case attach(session: SessionId)
    case submit(session: SessionId, correlation: UInt64, op: Op)
    case control(session: SessionId, op: Op)
    case listSessions
    case listThreads(cwd: String)
    case listDirectory(path: String)
    case killSession(session: SessionId)
    case pairDevice(label: String)
    case listDevices
    case revokeDevice(device: String)
    case stopDaemon
    case goodbye

    public func encode(to encoder: any Encoder) throws {
        switch self {
        case .hello(let version):
            try encoder.encodeTagged("Hello", HelloBody(version: version))
        case .openSession(let cwd, let resume):
            try encoder.encodeTagged("OpenSession", OpenSessionBody(cwd: cwd, resume: resume))
        case .attach(let session):
            try encoder.encodeTagged("Attach", SessionBody(session: session))
        case .submit(let session, let correlation, let op):
            try encoder.encodeTagged("Submit", SubmitBody(session: session, correlation: correlation, op: op))
        case .control(let session, let op):
            try encoder.encodeTagged("Control", ControlBody(session: session, op: op))
        case .listSessions:
            try encoder.encodeUnitVariant("ListSessions")
        case .listThreads(let cwd):
            try encoder.encodeTagged("ListThreads", CwdBody(cwd: cwd))
        case .listDirectory(let path):
            try encoder.encodeTagged("ListDirectory", PathBody(path: path))
        case .killSession(let session):
            try encoder.encodeTagged("KillSession", SessionBody(session: session))
        case .pairDevice(let label):
            try encoder.encodeTagged("PairDevice", LabelBody(label: label))
        case .listDevices:
            try encoder.encodeUnitVariant("ListDevices")
        case .revokeDevice(let device):
            try encoder.encodeTagged("RevokeDevice", DeviceBody(device: device))
        case .stopDaemon:
            try encoder.encodeUnitVariant("StopDaemon")
        case .goodbye:
            try encoder.encodeUnitVariant("Goodbye")
        }
    }

    private struct HelloBody: Encodable { let version: UInt32 }
    private struct OpenSessionBody: Encodable { let cwd: String; let resume: ResumeMode }
    private struct SessionBody: Encodable { let session: SessionId }
    private struct SubmitBody: Encodable {
        let session: SessionId
        let correlation: UInt64
        let op: Op
        enum CodingKeys: String, CodingKey { case session, correlation, op }
        func encode(to encoder: any Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(session, forKey: .session)
            try c.encode(String(correlation), forKey: .correlation)
            try c.encode(op, forKey: .op)
        }
    }
    private struct ControlBody: Encodable { let session: SessionId; let op: Op }
    private struct CwdBody: Encodable { let cwd: String }
    private struct PathBody: Encodable { let path: String }
    private struct LabelBody: Encodable { let label: String }
    private struct DeviceBody: Encodable { let device: String }
}
