public enum Op: Sendable, Equatable {
    case submitMessage(id: TaskId, text: String, attachments: [InputAttachment] = [])
    case submitShell(id: TaskId, command: String)
    case interrupt(id: TaskId)
    case clear
    case selectModel(target: ModelTarget)
    case login(provider: String, credential: LoginCredential)
    case addAccount(provider: String, name: String, credential: LoginCredential)
    case removeAccount(provider: String, name: String)
    case listThreads
    case resume(threadId: Int64)
    case resumeLatest
    case renameThread(title: String)
    case answer(id: TaskId, call: ToolCallId, answers: [String])
    case compact(id: TaskId, instructions: String?)
    case dequeueMessage(id: TaskId)
    case processKill(process: ProcessId)
    case processWatch(process: ProcessId, on: Bool)
    case shutdown
}

extension Op: Encodable {
    public func encode(to encoder: any Encoder) throws {
        switch self {
        case let .submitMessage(id, text, attachments):
            try encoder.encodeTagged("SubmitMessage", SubmitMessageBody(id: id, text: text, attachments: attachments))
        case let .submitShell(id, command):
            try encoder.encodeTagged("SubmitShell", IdCommand(id: id, command: command))
        case let .interrupt(id):
            try encoder.encodeTagged("Interrupt", IdOnly(id: id))
        case .clear:
            try encoder.encodeUnitVariant("Clear")
        case let .selectModel(target):
            try encoder.encodeTagged("SelectModel", SelectModelBody(target: target))
        case let .login(provider, credential):
            try encoder.encodeTagged("Login", LoginBody(provider: provider, credential: credential))
        case let .addAccount(provider, name, credential):
            try encoder.encodeTagged("AddAccount", AddAccountBody(provider: provider, name: name, credential: credential))
        case let .removeAccount(provider, name):
            try encoder.encodeTagged("RemoveAccount", RemoveAccountBody(provider: provider, name: name))
        case .listThreads:
            try encoder.encodeUnitVariant("ListThreads")
        case let .resume(threadId):
            try encoder.encodeTagged("Resume", ThreadBody(threadId: threadId))
        case .resumeLatest:
            try encoder.encodeUnitVariant("ResumeLatest")
        case let .renameThread(title):
            try encoder.encodeTagged("RenameThread", RenameThreadBody(title: title))
        case let .answer(id, call, answers):
            try encoder.encodeTagged("Answer", AnswerBody(id: id, call: call, answers: answers))
        case let .compact(id, instructions):
            try encoder.encodeTagged("Compact", CompactBody(id: id, instructions: instructions))
        case let .dequeueMessage(id):
            try encoder.encodeTagged("DequeueMessage", IdOnly(id: id))
        case let .processKill(process):
            try encoder.encodeTagged("ProcessKill", ProcessRef(process: process))
        case let .processWatch(process, on):
            try encoder.encodeTagged("ProcessWatch", ProcessWatchBody(process: process, on: on))
        case .shutdown:
            try encoder.encodeUnitVariant("Shutdown")
        }
    }

    private struct IdOnly: Encodable { let id: TaskId }
    private struct IdCommand: Encodable { let id: TaskId; let command: String }
    private struct SubmitMessageBody: Encodable {
        let id: TaskId
        let text: String
        let attachments: [InputAttachment]
        enum CodingKeys: String, CodingKey { case id, text, attachments }
        func encode(to encoder: any Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(id, forKey: .id)
            try c.encode(text, forKey: .text)
            if !attachments.isEmpty { try c.encode(attachments, forKey: .attachments) }
        }
    }
    private struct SelectModelBody: Encodable { let target: ModelTarget }
    private struct LoginBody: Encodable { let provider: String; let credential: LoginCredential }
    private struct AddAccountBody: Encodable { let provider: String; let name: String; let credential: LoginCredential }
    private struct RemoveAccountBody: Encodable { let provider: String; let name: String }
    private struct ThreadBody: Encodable {
        let threadId: Int64
        enum CodingKeys: String, CodingKey { case threadId = "thread_id" }
    }
    private struct RenameThreadBody: Encodable { let title: String }
    private struct AnswerBody: Encodable { let id: TaskId; let call: ToolCallId; let answers: [String] }
    private struct CompactBody: Encodable { let id: TaskId; let instructions: String? }
    private struct ProcessRef: Encodable { let process: ProcessId }
    private struct ProcessWatchBody: Encodable { let process: ProcessId; let on: Bool }
}
