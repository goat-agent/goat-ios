public enum SessionEvent: Sendable, Equatable {
    case taskStarted(id: TaskId)
    case textDelta(id: TaskId, chunk: String)
    case textDone(id: TaskId, text: String)
    case thinkingDelta(id: TaskId, chunk: String)
    case toolStarted(id: TaskId, call: ToolCall)
    case toolDone(id: TaskId, call: ToolCallId, outcome: ToolOutcome)
    case shellDone(id: TaskId, output: String)
    case taskDone(id: TaskId, interrupted: Bool)
    case agentStarted(id: TaskId, parent: TaskId, agentType: String, label: String)
    case agentDone(id: TaskId, ok: Bool)
    case askStarted(id: TaskId, call: ToolCallId, questions: [AskQuestion])
    case askDismissed(id: TaskId, call: ToolCallId)
    case planProposed(id: TaskId, call: ToolCallId, plan: String, path: String)
    case planDismissed(id: TaskId, call: ToolCallId)
    case userMessage(id: TaskId, text: String)
    case messageDequeued(id: TaskId, text: String)
    case usage(id: TaskId, contextWindow: UInt32?, compactionThreshold: UInt32?, usage: Usage)
    case notify(kind: NotifyKind, message: String)
    case error(id: TaskId?, message: String)
    case modeChanged(mode: Mode, planPath: String?)
    case modelSelected(target: ModelTarget)
    case retrying(id: TaskId, attempt: UInt32, maxAttempts: UInt32, reason: String)
    case compactionStarted(id: TaskId)
    case compactionDone(id: TaskId, ok: Bool, tokensBefore: UInt32, tokensAfter: UInt32)
    case threadBound(threadId: Int64)
    case unknown(String)
}

extension SessionEvent: Decodable {
    public init(from decoder: any Decoder) throws {
        let name: String
        do {
            name = try TypeTagged.variantName(decoder)
        } catch {
            self = .unknown("")
            return
        }
        switch name {
        case "TaskStarted": self = .taskStarted(id: try Id(from: decoder).id)
        case "TextDelta": let b = try Chunk(from: decoder); self = .textDelta(id: b.id, chunk: b.chunk)
        case "TextDone": let b = try TextBody(from: decoder); self = .textDone(id: b.id, text: b.text)
        case "ThinkingDelta": let b = try Chunk(from: decoder); self = .thinkingDelta(id: b.id, chunk: b.chunk)
        case "ToolStarted": let b = try ToolStart(from: decoder); self = .toolStarted(id: b.id, call: b.call)
        case "ToolDone": let b = try ToolDoneBody(from: decoder); self = .toolDone(id: b.id, call: b.call, outcome: b.outcome)
        case "ShellDone": let b = try ShellDoneBody(from: decoder); self = .shellDone(id: b.id, output: b.output)
        case "TaskDone": let b = try TaskDoneBody(from: decoder); self = .taskDone(id: b.id, interrupted: b.interrupted)
        case "AgentStarted": let b = try AgentStart(from: decoder); self = .agentStarted(id: b.id, parent: b.parent, agentType: b.agentType, label: b.label)
        case "AgentDone": let b = try AgentDoneBody(from: decoder); self = .agentDone(id: b.id, ok: b.ok)
        case "AskStarted": let b = try AskStart(from: decoder); self = .askStarted(id: b.id, call: b.call, questions: b.questions)
        case "AskDismissed": let b = try CallRef(from: decoder); self = .askDismissed(id: b.id, call: b.call)
        case "PlanProposed": let b = try PlanBody(from: decoder); self = .planProposed(id: b.id, call: b.call, plan: b.plan, path: b.path)
        case "PlanDismissed": let b = try CallRef(from: decoder); self = .planDismissed(id: b.id, call: b.call)
        case "UserMessage": let b = try TextBody(from: decoder); self = .userMessage(id: b.id, text: b.text)
        case "MessageDequeued": let b = try TextBody(from: decoder); self = .messageDequeued(id: b.id, text: b.text)
        case "Usage": let b = try UsageBody(from: decoder); self = .usage(id: b.id, contextWindow: b.contextWindow, compactionThreshold: b.compactionThreshold, usage: b.usage)
        case "Notify": let b = try NotifyBody(from: decoder); self = .notify(kind: b.kind, message: b.message)
        case "Error": let b = try ErrorBody(from: decoder); self = .error(id: b.id, message: b.message)
        case "ModeChanged": let b = try ModeBody(from: decoder); self = .modeChanged(mode: b.mode, planPath: b.planPath)
        case "ModelSelected": let b = try ModelBody(from: decoder); self = .modelSelected(target: b.target)
        case "Retrying": let b = try RetryBody(from: decoder); self = .retrying(id: b.id, attempt: b.attempt, maxAttempts: b.maxAttempts, reason: b.reason)
        case "CompactionStarted": self = .compactionStarted(id: try Id(from: decoder).id)
        case "CompactionDone": let b = try CompactionDoneBody(from: decoder); self = .compactionDone(id: b.id, ok: b.ok, tokensBefore: b.tokensBefore, tokensAfter: b.tokensAfter)
        case "ThreadBound": let b = try ThreadBoundBody(from: decoder); self = .threadBound(threadId: b.threadId)
        default: self = .unknown(name)
        }
    }

    private struct Id: Decodable { let id: TaskId }
    private struct Chunk: Decodable { let id: TaskId; let chunk: String }
    private struct TextBody: Decodable { let id: TaskId; let text: String }
    private struct ToolStart: Decodable { let id: TaskId; let call: ToolCall }
    private struct ToolDoneBody: Decodable { let id: TaskId; let call: ToolCallId; let outcome: ToolOutcome }
    private struct ShellDoneBody: Decodable { let id: TaskId; let output: String }
    private struct TaskDoneBody: Decodable { let id: TaskId; let interrupted: Bool }
    private struct AgentStart: Decodable {
        let id: TaskId; let parent: TaskId; let agentType: String; let label: String
        enum CodingKeys: String, CodingKey { case id, parent, label; case agentType = "agent_type" }
    }
    private struct AgentDoneBody: Decodable { let id: TaskId; let ok: Bool }
    private struct AskStart: Decodable { let id: TaskId; let call: ToolCallId; let questions: [AskQuestion] }
    private struct CallRef: Decodable { let id: TaskId; let call: ToolCallId }
    private struct PlanBody: Decodable { let id: TaskId; let call: ToolCallId; let plan: String; let path: String }
    private struct UsageBody: Decodable {
        let id: TaskId; let usage: Usage; let contextWindow: UInt32?; let compactionThreshold: UInt32?
        enum CodingKeys: String, CodingKey {
            case id, usage
            case contextWindow = "context_window"
            case compactionThreshold = "compaction_threshold"
        }
    }
    private struct NotifyBody: Decodable { let kind: NotifyKind; let message: String }
    private struct ErrorBody: Decodable { let id: TaskId?; let message: String }
    private struct ModeBody: Decodable {
        let mode: Mode; let planPath: String?
        enum CodingKeys: String, CodingKey { case mode; case planPath = "plan_path" }
    }
    private struct ModelBody: Decodable { let target: ModelTarget }
    private struct RetryBody: Decodable {
        let id: TaskId; let attempt: UInt32; let maxAttempts: UInt32; let reason: String
        enum CodingKeys: String, CodingKey { case id, attempt, reason; case maxAttempts = "max_attempts" }
    }
    private struct CompactionDoneBody: Decodable {
        let id: TaskId; let ok: Bool; let tokensBefore: UInt32; let tokensAfter: UInt32
        enum CodingKeys: String, CodingKey {
            case id, ok
            case tokensBefore = "tokens_before"
            case tokensAfter = "tokens_after"
        }
    }
    private struct ThreadBoundBody: Decodable {
        let threadId: Int64
        enum CodingKeys: String, CodingKey { case threadId = "thread_id" }
    }
}
