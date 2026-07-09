public enum SessionEvent: Sendable, Equatable {
    case taskStarted(id: TaskId)
    case textDelta(id: TaskId, chunk: String)
    case textDone(id: TaskId, text: String)
    case toolStarted(id: TaskId, call: ToolCall)
    case toolDone(id: TaskId, call: ToolCallId, outcome: ToolOutcome)
    case shellDone(id: TaskId, output: String)
    case taskDone(id: TaskId, interrupted: Bool)
    case agentStarted(id: TaskId, parent: TaskId, agentType: String, label: String)
    case agentDone(id: TaskId, ok: Bool)
    case modelListChanged(entries: [ModelEntry])
    case modelSelected(target: ModelTarget)
    case threadsListed(threads: [ThreadSummary])
    case conversationRestored(target: ModelTarget, entries: [TranscriptEntry], contextTokens: UInt32?, compactionThreshold: UInt32?)
    case thinkingDelta(id: TaskId, chunk: String)
    case loginProviders(providers: [LoginProvider])
    case loginStatus(provider: String, message: String, done: Bool, ok: Bool)
    case accountsChanged(providers: [AccountEntry])
    case skillsChanged(skills: [SkillInfo])
    case error(id: TaskId?, message: String)
    case notify(kind: NotifyKind, message: String)
    case askStarted(id: TaskId, call: ToolCallId, questions: [AskQuestion])
    case askDismissed(id: TaskId, call: ToolCallId)
    case usage(id: TaskId, provider: String, account: String, usage: Usage, contextWindow: UInt32?, compactionThreshold: UInt32?)
    case rateLimits(provider: String, account: String, snapshot: RateLimitSnapshot, cachedAt: Int64)
    case retrying(id: TaskId, attempt: UInt32, maxAttempts: UInt32, delayMs: UInt64, reason: String)
    case userMessage(id: TaskId, text: String, attachments: [InputAttachment])
    case messageDequeued(id: TaskId, text: String, attachments: [InputAttachment])
    case compactionStarted(id: TaskId)
    case compactionDone(id: TaskId, ok: Bool, tokensBefore: UInt32, tokensAfter: UInt32, usage: Usage)
    case threadBound(threadId: Int64)
    case processStarted(process: ProcessId, command: String, watched: Bool)
    case processOutput(process: ProcessId, chunk: String)
    case processExited(process: ProcessId, code: Int32?, reason: ProcessExitReason)
    case processObserved(id: TaskId, process: ProcessId, command: String, output: String)
    case processListChanged(processes: [ProcessInfo])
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
        case "ToolStarted": let b = try ToolStart(from: decoder); self = .toolStarted(id: b.id, call: b.call)
        case "ToolDone": let b = try ToolDoneBody(from: decoder); self = .toolDone(id: b.id, call: b.call, outcome: b.outcome)
        case "ShellDone": let b = try ShellDoneBody(from: decoder); self = .shellDone(id: b.id, output: b.output)
        case "TaskDone": let b = try TaskDoneBody(from: decoder); self = .taskDone(id: b.id, interrupted: b.interrupted)
        case "AgentStarted": let b = try AgentStart(from: decoder); self = .agentStarted(id: b.id, parent: b.parent, agentType: b.agentType, label: b.label)
        case "AgentDone": let b = try AgentDoneBody(from: decoder); self = .agentDone(id: b.id, ok: b.ok)
        case "ModelListChanged": let b = try ModelListBody(from: decoder); self = .modelListChanged(entries: b.entries)
        case "ModelSelected": let b = try ModelBody(from: decoder); self = .modelSelected(target: b.target)
        case "ThreadsListed": let b = try ThreadsListedBody(from: decoder); self = .threadsListed(threads: b.threads)
        case "ConversationRestored": let b = try ConversationRestoredBody(from: decoder); self = .conversationRestored(target: b.target, entries: b.entries, contextTokens: b.contextTokens, compactionThreshold: b.compactionThreshold)
        case "ThinkingDelta": let b = try Chunk(from: decoder); self = .thinkingDelta(id: b.id, chunk: b.chunk)
        case "LoginProviders": let b = try LoginProvidersBody(from: decoder); self = .loginProviders(providers: b.providers)
        case "LoginStatus": let b = try LoginStatusBody(from: decoder); self = .loginStatus(provider: b.provider, message: b.message, done: b.done, ok: b.ok)
        case "AccountsChanged": let b = try AccountsChangedBody(from: decoder); self = .accountsChanged(providers: b.providers)
        case "SkillsChanged": let b = try SkillsChangedBody(from: decoder); self = .skillsChanged(skills: b.skills)
        case "Error": let b = try ErrorBody(from: decoder); self = .error(id: b.id, message: b.message)
        case "Notify": let b = try NotifyBody(from: decoder); self = .notify(kind: b.kind, message: b.message)
        case "AskStarted": let b = try AskStart(from: decoder); self = .askStarted(id: b.id, call: b.call, questions: b.questions)
        case "AskDismissed": let b = try CallRef(from: decoder); self = .askDismissed(id: b.id, call: b.call)
        case "Usage": let b = try UsageBody(from: decoder); self = .usage(id: b.id, provider: b.provider, account: b.account, usage: b.usage, contextWindow: b.contextWindow, compactionThreshold: b.compactionThreshold)
        case "RateLimits": let b = try RateLimitsBody(from: decoder); self = .rateLimits(provider: b.provider, account: b.account, snapshot: b.snapshot, cachedAt: b.cachedAt)
        case "Retrying": let b = try RetryBody(from: decoder); self = .retrying(id: b.id, attempt: b.attempt, maxAttempts: b.maxAttempts, delayMs: b.delayMs, reason: b.reason)
        case "UserMessage": let b = try UserMessageBody(from: decoder); self = .userMessage(id: b.id, text: b.text, attachments: b.attachments)
        case "MessageDequeued": let b = try UserMessageBody(from: decoder); self = .messageDequeued(id: b.id, text: b.text, attachments: b.attachments)
        case "CompactionStarted": self = .compactionStarted(id: try Id(from: decoder).id)
        case "CompactionDone": let b = try CompactionDoneBody(from: decoder); self = .compactionDone(id: b.id, ok: b.ok, tokensBefore: b.tokensBefore, tokensAfter: b.tokensAfter, usage: b.usage)
        case "ThreadBound": let b = try ThreadBoundBody(from: decoder); self = .threadBound(threadId: b.threadId)
        case "ProcessStarted": let b = try ProcessStartedBody(from: decoder); self = .processStarted(process: b.process, command: b.command, watched: b.watched)
        case "ProcessOutput": let b = try ProcessOutputBody(from: decoder); self = .processOutput(process: b.process, chunk: b.chunk)
        case "ProcessExited": let b = try ProcessExitedBody(from: decoder); self = .processExited(process: b.process, code: b.code, reason: b.reason)
        case "ProcessObserved": let b = try ProcessObservedBody(from: decoder); self = .processObserved(id: b.id, process: b.process, command: b.command, output: b.output)
        case "ProcessListChanged": let b = try ProcessListChangedBody(from: decoder); self = .processListChanged(processes: b.processes)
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
    private struct ModelListBody: Decodable { let entries: [ModelEntry] }
    private struct ModelBody: Decodable { let target: ModelTarget }
    private struct ThreadsListedBody: Decodable { let threads: [ThreadSummary] }
    private struct ConversationRestoredBody: Decodable {
        let target: ModelTarget; let entries: [TranscriptEntry]; let contextTokens: UInt32?; let compactionThreshold: UInt32?
        enum CodingKeys: String, CodingKey {
            case target, entries
            case contextTokens = "context_tokens"
            case compactionThreshold = "compaction_threshold"
        }
    }
    private struct LoginProvidersBody: Decodable { let providers: [LoginProvider] }
    private struct LoginStatusBody: Decodable { let provider: String; let message: String; let done: Bool; let ok: Bool }
    private struct AccountsChangedBody: Decodable { let providers: [AccountEntry] }
    private struct SkillsChangedBody: Decodable { let skills: [SkillInfo] }
    private struct AskStart: Decodable { let id: TaskId; let call: ToolCallId; let questions: [AskQuestion] }
    private struct CallRef: Decodable { let id: TaskId; let call: ToolCallId }
    private struct UsageBody: Decodable {
        let id: TaskId; let provider: String; let account: String; let usage: Usage; let contextWindow: UInt32?; let compactionThreshold: UInt32?
        enum CodingKeys: String, CodingKey {
            case id, provider, account, usage
            case contextWindow = "context_window"
            case compactionThreshold = "compaction_threshold"
        }
    }
    private struct RateLimitsBody: Decodable {
        let provider: String; let account: String; let snapshot: RateLimitSnapshot; let cachedAt: Int64
        enum CodingKeys: String, CodingKey { case provider, account, snapshot; case cachedAt = "cached_at" }
    }
    private struct NotifyBody: Decodable { let kind: NotifyKind; let message: String }
    private struct ErrorBody: Decodable { let id: TaskId?; let message: String }
    private struct RetryBody: Decodable {
        let id: TaskId; let attempt: UInt32; let maxAttempts: UInt32; let delayMs: UInt64; let reason: String
        enum CodingKeys: String, CodingKey { case id, attempt, reason; case maxAttempts = "max_attempts"; case delayMs = "delay_ms" }
    }
    private struct UserMessageBody: Decodable {
        let id: TaskId; let text: String; let attachments: [InputAttachment]
        enum CodingKeys: String, CodingKey { case id, text, attachments }
        init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            id = try c.decode(TaskId.self, forKey: .id)
            text = try c.decode(String.self, forKey: .text)
            attachments = try c.decodeIfPresent([InputAttachment].self, forKey: .attachments) ?? []
        }
    }
    private struct CompactionDoneBody: Decodable {
        let id: TaskId; let ok: Bool; let tokensBefore: UInt32; let tokensAfter: UInt32; let usage: Usage
        enum CodingKeys: String, CodingKey {
            case id, ok, usage
            case tokensBefore = "tokens_before"
            case tokensAfter = "tokens_after"
        }
    }
    private struct ThreadBoundBody: Decodable {
        let threadId: Int64
        enum CodingKeys: String, CodingKey { case threadId = "thread_id" }
    }
    private struct ProcessStartedBody: Decodable { let process: ProcessId; let command: String; let watched: Bool }
    private struct ProcessOutputBody: Decodable { let process: ProcessId; let chunk: String }
    private struct ProcessExitedBody: Decodable { let process: ProcessId; let code: Int32?; let reason: ProcessExitReason }
    private struct ProcessObservedBody: Decodable { let id: TaskId; let process: ProcessId; let command: String; let output: String }
    private struct ProcessListChangedBody: Decodable { let processes: [ProcessInfo] }
}
