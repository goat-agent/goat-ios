public enum Effort: String, Codable, Sendable, CaseIterable {
    case off, low, medium, high, xhigh, max
}

public enum Mode: String, Codable, Sendable {
    case normal, plan
    public var isPlan: Bool { self == .plan }
}

public struct ModelTarget: Hashable, Codable, Sendable {
    public let provider: String
    public let model: String
    public let account: String
    public let effort: Effort?

    public init(provider: String, model: String, account: String, effort: Effort? = nil) {
        self.provider = provider
        self.model = model
        self.account = account
        self.effort = effort
    }
}

public struct ToolDisplay: Hashable, Codable, Sendable {
    public let primary: String
    public let detail: String?
    public init(primary: String, detail: String? = nil) {
        self.primary = primary
        self.detail = detail
    }
}

public struct ToolCall: Hashable, Codable, Sendable {
    public let id: ToolCallId
    public let name: String
    public let display: ToolDisplay
    public init(id: ToolCallId, name: String, display: ToolDisplay) {
        self.id = id
        self.name = name
        self.display = display
    }
}

public struct ToolImageData: Hashable, Codable, Sendable {
    public let mediaType: String
    public let data: String
    public init(mediaType: String, data: String) {
        self.mediaType = mediaType
        self.data = data
    }

    enum CodingKeys: String, CodingKey {
        case mediaType = "media_type"
        case data
    }
}

public struct ToolOutcome: Hashable, Codable, Sendable {
    public let ok: Bool
    public let summary: String?
    public let image: ToolImageData?
    public init(ok: Bool, summary: String? = nil, image: ToolImageData? = nil) {
        self.ok = ok
        self.summary = summary
        self.image = image
    }
}

public struct Usage: Hashable, Codable, Sendable {
    public let inputTokens: UInt32
    public let outputTokens: UInt32
    public let cacheReadTokens: UInt32
    public let cacheWriteTokens: UInt32

    enum CodingKeys: String, CodingKey {
        case inputTokens = "input_tokens"
        case outputTokens = "output_tokens"
        case cacheReadTokens = "cache_read_tokens"
        case cacheWriteTokens = "cache_write_tokens"
    }
}

public enum PlanDecision: Codable, Sendable, Equatable {
    case approve
    case reject(feedback: String)

    public init(from decoder: any Decoder) throws {
        let name = try TypeTagged.variantName(decoder)
        switch name {
        case "Approve": self = .approve
        case "Reject":
            let body = try Reject(from: decoder)
            self = .reject(feedback: body.feedback)
        default:
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "unknown PlanDecision \(name)"))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        switch self {
        case .approve:
            try encoder.encodeUnitVariant("Approve")
        case .reject(let feedback):
            try encoder.encodeTagged("Reject", Reject(feedback: feedback))
        }
    }

    private struct Reject: Codable { let feedback: String }
}

public enum TranscriptEntry: Codable, Sendable, Equatable {
    case user(String)
    case assistant(String)
    case tool(call: ToolCall, outcome: ToolOutcome)
    case compaction(tokensBefore: UInt32, tokensAfter: UInt32)
    case shell(command: String, output: String)

    public init(from decoder: any Decoder) throws {
        let name = try TypeTagged.variantName(decoder)
        switch name {
        case "User": self = .user(try TextOnly(from: decoder).text)
        case "Assistant": self = .assistant(try TextOnly(from: decoder).text)
        case "Tool":
            let body = try ToolBody(from: decoder)
            self = .tool(call: body.call, outcome: body.outcome)
        case "Compaction":
            let body = try CompactionBody(from: decoder)
            self = .compaction(tokensBefore: body.tokensBefore, tokensAfter: body.tokensAfter)
        case "Shell":
            let body = try ShellBody(from: decoder)
            self = .shell(command: body.command, output: body.output)
        default:
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "unknown TranscriptEntry \(name)"))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        switch self {
        case .user(let text): try encoder.encodeTagged("User", TextOnly(text: text))
        case .assistant(let text): try encoder.encodeTagged("Assistant", TextOnly(text: text))
        case .tool(let call, let outcome): try encoder.encodeTagged("Tool", ToolBody(call: call, outcome: outcome))
        case .compaction(let before, let after): try encoder.encodeTagged("Compaction", CompactionBody(tokensBefore: before, tokensAfter: after))
        case .shell(let command, let output): try encoder.encodeTagged("Shell", ShellBody(command: command, output: output))
        }
    }

    private struct TextOnly: Codable { let text: String }
    private struct ToolBody: Codable { let call: ToolCall; let outcome: ToolOutcome }
    private struct CompactionBody: Codable {
        let tokensBefore: UInt32
        let tokensAfter: UInt32
        enum CodingKeys: String, CodingKey {
            case tokensBefore = "tokens_before"
            case tokensAfter = "tokens_after"
        }
    }
    private struct ShellBody: Codable { let command: String; let output: String }
}

public struct ThreadSummary: Hashable, Codable, Sendable {
    public let id: Int64
    public let title: String
    public let model: String
    public let updatedAt: Int64

    enum CodingKeys: String, CodingKey {
        case id, title, model
        case updatedAt = "updated_at"
    }
}
