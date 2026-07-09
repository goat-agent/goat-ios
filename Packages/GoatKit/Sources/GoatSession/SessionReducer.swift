import Foundation
import GoatProtocol

public struct SessionState: Equatable, Sendable {
    public var rows: [ChatRow] = []
    public var ask: PendingAsk?
    public var queued: [QueuedMessage] = []
    public var target: ModelTarget?
    public var contextTokens: UInt32?
    public var compactionThreshold: UInt32?
    public var liveState: SessionLiveState = .idle
    public var presence: [ClientId] = []
    public var working: Bool = false
    public var activity: SessionActivity?

    public init() {}
}

public struct SessionReducer {
    private(set) var state = SessionState()
    private var watermark: UInt64 = 0
    private var lastSeq: UInt64?
    private var toolIndex: [ToolCallId: Int] = [:]
    private var agentIndex: [TaskId: Int] = [:]
    private var streamingId: TaskId?
    private var counter: UInt64 = 0

    public init() {}

    public mutating func applySnapshot(_ snapshot: Snapshot) {
        state = SessionState()
        toolIndex = [:]
        agentIndex = [:]
        streamingId = nil
        counter = 0
        watermark = snapshot.watermark
        lastSeq = nil
        state.target = snapshot.target
        state.contextTokens = snapshot.contextTokens
        state.compactionThreshold = snapshot.compactionThreshold
        for entry in snapshot.transcript {
            appendTranscript(entry)
        }
    }

    public enum ApplyResult: Equatable {
        case applied
        case ignored
        case needsResync
    }

    @discardableResult
    public mutating func apply(seq: UInt64, event: SessionEvent) -> ApplyResult {
        if seq < watermark { return .ignored }
        if let last = lastSeq, seq > last + 1 { return .needsResync }
        if let last = lastSeq, seq <= last { return .ignored }
        lastSeq = seq
        reduce(event)
        return .applied
    }

    public mutating func setPresence(_ clients: [ClientId]) {
        state.presence = clients
    }

    private mutating func reduce(_ event: SessionEvent) {
        switch event {
        case .taskStarted:
            state.working = true
        case let .textDelta(id, chunk):
            state.activity = nil
            appendAssistant(id: id, chunk: chunk)
        case let .textDone(id, text):
            finishAssistant(id: id, text: text)
        case let .thinkingDelta(id, chunk):
            appendThinking(id: id, chunk: chunk)
        case let .toolStarted(_, call):
            startTool(call)
        case let .toolDone(_, call, outcome):
            finishTool(call: call, outcome: outcome)
        case let .shellDone(id, output):
            finishShell(id: id, output: output)
        case .taskDone:
            state.working = false
            state.activity = nil
            streamingId = nil
        case let .agentStarted(id, _, agentType, label):
            startAgent(id: id, agentType: agentType, label: label)
        case let .agentDone(id, ok):
            finishAgent(id: id, ok: ok)
        case let .askStarted(id, call, questions):
            state.ask = PendingAsk(taskId: id, call: call, questions: questions)
            state.liveState = .waitingOnAsk
        case .askDismissed:
            state.ask = nil
            state.liveState = .active
        case let .userMessage(id, text, _):
            state.queued.append(QueuedMessage(id: id, text: text))
        case let .messageDequeued(id, _, _):
            state.queued.removeAll { $0.id == id }
        case let .usage(_, _, _, usage, contextWindow, compactionThreshold):
            state.contextTokens = usage.inputTokens + usage.outputTokens
            if let contextWindow { state.compactionThreshold = compactionThreshold ?? contextWindow }
        case let .notify(kind, message):
            state.rows.append(.notice(id: nextId("notice"), text: message, kind: kind))
        case let .error(_, message):
            state.rows.append(.error(id: nextId("error"), text: message))
        case let .modelSelected(target):
            state.target = target
        case let .conversationRestored(target, entries, contextTokens, compactionThreshold):
            restoreConversation(target: target, entries: entries, contextTokens: contextTokens, compactionThreshold: compactionThreshold)
        case let .retrying(_, attempt, maxAttempts, _, reason):
            state.working = true
            state.activity = .retrying(attempt: attempt, maxAttempts: maxAttempts, reason: reason)
        case .compactionStarted:
            state.working = true
            state.activity = .compacting
        case let .compactionDone(_, _, tokensBefore, tokensAfter, _):
            state.rows.append(.compaction(id: nextId("compaction"), tokensBefore: tokensBefore, tokensAfter: tokensAfter))
            state.working = false
            state.activity = nil
        case .modelListChanged, .threadsListed, .loginProviders, .loginStatus, .accountsChanged, .skillsChanged, .rateLimits, .threadBound, .processStarted, .processOutput, .processExited, .processObserved, .processListChanged, .unknown:
            break
        }
        if state.liveState != .waitingOnAsk {
            state.liveState = state.working ? .active : .idle
        }
    }

    private mutating func restoreConversation(target: ModelTarget, entries: [TranscriptEntry], contextTokens: UInt32?, compactionThreshold: UInt32?) {
        state.rows = []
        toolIndex = [:]
        agentIndex = [:]
        streamingId = nil
        state.target = target
        state.contextTokens = contextTokens
        state.compactionThreshold = compactionThreshold
        state.ask = nil
        state.queued = []
        state.activity = nil
        state.working = false
        for entry in entries {
            appendTranscript(entry)
        }
    }

    private mutating func appendTranscript(_ entry: TranscriptEntry) {
        switch entry {
        case let .user(text, _):
            state.rows.append(.user(id: nextId("user"), text: text))
        case let .assistant(text):
            state.rows.append(.assistant(id: nextId("assistant"), text: text, thinking: "", streaming: false))
        case let .thinking(text):
            state.rows.append(.thinking(id: nextId("thinking"), text: text))
        case let .tool(call, outcome):
            let model = ToolRowModel(
                id: nextId("tool"), callId: call.id, name: call.name,
                primary: call.display.primary, detail: call.display.detail,
                status: .done(ok: outcome.ok), summary: outcome.summary,
                image: outcome.image.map { ToolImage(mediaType: $0.mediaType, base64: $0.data) }, depth: 0
            )
            state.rows.append(.tool(model))
        case let .shell(command, output):
            state.rows.append(.shell(id: nextId("shell"), command: command, output: output, running: false))
        case let .process(command, output):
            state.rows.append(.shell(id: nextId("shell"), command: command, output: output, running: false))
        case let .compaction(before, after):
            state.rows.append(.compaction(id: nextId("compaction"), tokensBefore: before, tokensAfter: after))
        case .unknown:
            break
        }
    }

    private mutating func appendAssistant(id: TaskId, chunk: String) {
        if streamingId == id, case let .assistant(rid, text, thinking, _)? = lastAssistantRow() {
            replaceLastAssistant(.assistant(id: rid, text: text + chunk, thinking: thinking, streaming: true))
        } else {
            streamingId = id
            state.rows.append(.assistant(id: nextId("assistant"), text: chunk, thinking: "", streaming: true))
        }
        state.working = true
    }

    private mutating func appendThinking(id: TaskId, chunk: String) {
        if streamingId == id, case let .assistant(rid, text, thinking, _)? = lastAssistantRow() {
            replaceLastAssistant(.assistant(id: rid, text: text, thinking: thinking + chunk, streaming: true))
        } else {
            streamingId = id
            state.rows.append(.assistant(id: nextId("assistant"), text: "", thinking: chunk, streaming: true))
        }
        state.working = true
    }

    private mutating func finishAssistant(id: TaskId, text: String) {
        if streamingId == id, case let .assistant(rid, _, thinking, _)? = lastAssistantRow() {
            replaceLastAssistant(.assistant(id: rid, text: text, thinking: thinking, streaming: false))
        } else {
            state.rows.append(.assistant(id: nextId("assistant"), text: text, thinking: "", streaming: false))
        }
        streamingId = nil
    }

    private func lastAssistantRow() -> ChatRow? {
        if case .assistant = state.rows.last { return state.rows.last }
        return nil
    }

    private mutating func replaceLastAssistant(_ row: ChatRow) {
        guard !state.rows.isEmpty else { return }
        state.rows[state.rows.count - 1] = row
    }

    private mutating func startTool(_ call: ToolCall) {
        let model = ToolRowModel(
            id: nextId("tool"), callId: call.id, name: call.name,
            primary: call.display.primary, detail: call.display.detail,
            status: .running, summary: nil, image: nil, depth: 0
        )
        toolIndex[call.id] = state.rows.count
        state.rows.append(.tool(model))
        state.working = true
    }

    private mutating func finishTool(call: ToolCallId, outcome: ToolOutcome) {
        guard let index = toolIndex[call], index < state.rows.count,
              case var .tool(model) = state.rows[index] else { return }
        model.status = .done(ok: outcome.ok)
        model.summary = outcome.summary
        model.image = outcome.image.map { ToolImage(mediaType: $0.mediaType, base64: $0.data) }
        state.rows[index] = .tool(model)
    }

    private mutating func finishShell(id: TaskId, output: String) {
        state.rows.append(.shell(id: nextId("shell"), command: "", output: output, running: false))
    }

    private mutating func startAgent(id: TaskId, agentType: String, label: String) {
        let model = AgentRowModel(id: nextId("agent"), taskId: id, label: label, agentType: agentType, done: false, ok: false)
        agentIndex[id] = state.rows.count
        state.rows.append(.agent(model))
    }

    private mutating func finishAgent(id: TaskId, ok: Bool) {
        guard let index = agentIndex[id], index < state.rows.count,
              case var .agent(model) = state.rows[index] else { return }
        model.done = true
        model.ok = ok
        state.rows[index] = .agent(model)
    }

    private mutating func nextId(_ prefix: String) -> String {
        counter += 1
        return "\(prefix)-\(counter)"
    }
}
