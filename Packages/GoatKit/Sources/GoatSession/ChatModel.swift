import Foundation
import GoatProtocol

public enum ToolStatus: Equatable, Sendable {
    case running
    case done(ok: Bool)
}

public struct ToolImage: Equatable, Sendable {
    public let mediaType: String
    public let base64: String
}

public enum ChatRow: Identifiable, Equatable, Sendable {
    case user(id: String, text: String)
    case assistant(id: String, text: String, thinking: String, streaming: Bool)
    case tool(ToolRowModel)
    case shell(id: String, command: String, output: String, running: Bool)
    case agent(AgentRowModel)
    case notice(id: String, text: String, kind: NotifyKind)
    case error(id: String, text: String)
    case compaction(id: String, tokensBefore: UInt32, tokensAfter: UInt32)

    public var id: String {
        switch self {
        case let .user(id, _): id
        case let .assistant(id, _, _, _): id
        case let .tool(model): model.id
        case let .shell(id, _, _, _): id
        case let .agent(model): model.id
        case let .notice(id, _, _): id
        case let .error(id, _): id
        case let .compaction(id, _, _): id
        }
    }
}

public enum SessionActivity: Equatable, Sendable {
    case retrying(attempt: UInt32, maxAttempts: UInt32, reason: String)
    case compacting
}

public struct ToolRowModel: Identifiable, Equatable, Sendable {
    public let id: String
    public let callId: ToolCallId
    public let name: String
    public var primary: String
    public var detail: String?
    public var status: ToolStatus
    public var summary: String?
    public var image: ToolImage?
    public var depth: Int
}

public struct AgentRowModel: Identifiable, Equatable, Sendable {
    public let id: String
    public let taskId: TaskId
    public var label: String
    public var agentType: String
    public var done: Bool
    public var ok: Bool
}

public struct PendingAsk: Equatable, Sendable {
    public let taskId: TaskId
    public let call: ToolCallId
    public let questions: [AskQuestion]
}

public struct PendingPlan: Equatable, Sendable {
    public let taskId: TaskId
    public let call: ToolCallId
    public let plan: String
    public let path: String
}

public struct QueuedMessage: Identifiable, Equatable, Sendable {
    public let id: TaskId
    public let text: String
}
