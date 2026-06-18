public enum Op: Sendable, Equatable {
    case submitMessage(id: TaskId, text: String)
    case submitShell(id: TaskId, command: String)
    case interrupt(id: TaskId)
    case answer(id: TaskId, call: ToolCallId, answers: [String])
    case resolvePlan(id: TaskId, call: ToolCallId, decision: PlanDecision)
    case dequeueMessage(id: TaskId)
    case compact(id: TaskId, instructions: String?)
    case selectModel(target: ModelTarget)
    case setMode(mode: Mode)
}

extension Op: Encodable {
    public func encode(to encoder: any Encoder) throws {
        switch self {
        case .submitMessage(let id, let text):
            try encoder.encodeTagged("SubmitMessage", IdText(id: id, text: text))
        case .submitShell(let id, let command):
            try encoder.encodeTagged("SubmitShell", IdCommand(id: id, command: command))
        case .interrupt(let id):
            try encoder.encodeTagged("Interrupt", IdOnly(id: id))
        case .answer(let id, let call, let answers):
            try encoder.encodeTagged("Answer", AnswerBody(id: id, call: call, answers: answers))
        case .resolvePlan(let id, let call, let decision):
            try encoder.encodeTagged("ResolvePlan", ResolvePlanBody(id: id, call: call, decision: decision))
        case .dequeueMessage(let id):
            try encoder.encodeTagged("DequeueMessage", IdOnly(id: id))
        case .compact(let id, let instructions):
            try encoder.encodeTagged("Compact", CompactBody(id: id, instructions: instructions))
        case .selectModel(let target):
            try encoder.encodeTagged("SelectModel", SelectModelBody(target: target))
        case .setMode(let mode):
            try encoder.encodeTagged("SetMode", SetModeBody(mode: mode))
        }
    }

    private struct IdOnly: Encodable { let id: TaskId }
    private struct IdText: Encodable { let id: TaskId; let text: String }
    private struct IdCommand: Encodable { let id: TaskId; let command: String }
    private struct AnswerBody: Encodable { let id: TaskId; let call: ToolCallId; let answers: [String] }
    private struct ResolvePlanBody: Encodable { let id: TaskId; let call: ToolCallId; let decision: PlanDecision }
    private struct CompactBody: Encodable { let id: TaskId; let instructions: String? }
    private struct SelectModelBody: Encodable { let target: ModelTarget }
    private struct SetModeBody: Encodable { let mode: Mode }
}
