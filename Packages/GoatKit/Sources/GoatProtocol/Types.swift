public enum Effort: Codable, Sendable, Hashable {
    case off, low, medium, high, xhigh, max
    case unknown(String)

    public init(from decoder: any Decoder) throws {
        switch try decoder.singleValueContainer().decode(String.self) {
        case "off": self = .off
        case "low": self = .low
        case "medium": self = .medium
        case "high": self = .high
        case "xhigh": self = .xhigh
        case "max": self = .max
        case let other: self = .unknown(other)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .off: try container.encode("off")
        case .low: try container.encode("low")
        case .medium: try container.encode("medium")
        case .high: try container.encode("high")
        case .xhigh: try container.encode("xhigh")
        case .max: try container.encode("max")
        case let .unknown(raw): try container.encode(raw)
        }
    }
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

public struct AccountChoice: Hashable, Codable, Sendable {
    public let id: String
    public let display: String
    public let target: ModelTarget

    public init(id: String, display: String, target: ModelTarget) {
        self.id = id
        self.display = display
        self.target = target
    }
}

public struct ModelEntry: Hashable, Codable, Sendable {
    public let provider: String
    public let model: String
    public let accounts: [AccountChoice]
    public let contextWindow: UInt32?
    public let supportsImages: Bool
    public let efforts: [Effort]

    public init(provider: String, model: String, accounts: [AccountChoice], contextWindow: UInt32? = nil, supportsImages: Bool = false, efforts: [Effort] = []) {
        self.provider = provider
        self.model = model
        self.accounts = accounts
        self.contextWindow = contextWindow
        self.supportsImages = supportsImages
        self.efforts = efforts
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        provider = try c.decode(String.self, forKey: .provider)
        model = try c.decode(String.self, forKey: .model)
        accounts = try c.decode([AccountChoice].self, forKey: .accounts)
        contextWindow = try c.decodeIfPresent(UInt32.self, forKey: .contextWindow)
        supportsImages = try c.decodeIfPresent(Bool.self, forKey: .supportsImages) ?? false
        efforts = try c.decodeIfPresent([Effort].self, forKey: .efforts) ?? []
    }

    enum CodingKeys: String, CodingKey {
        case provider, model, accounts, efforts
        case contextWindow = "context_window"
        case supportsImages = "supports_images"
    }
}

public struct RateWindow: Hashable, Codable, Sendable {
    public let label: String
    public let usedPercent: Float
    public let resetsAt: Int64?

    public init(label: String, usedPercent: Float, resetsAt: Int64? = nil) {
        self.label = label
        self.usedPercent = usedPercent
        self.resetsAt = resetsAt
    }

    enum CodingKeys: String, CodingKey {
        case label
        case usedPercent = "used_percent"
        case resetsAt = "resets_at"
    }
}

public struct RateLimitSnapshot: Hashable, Codable, Sendable {
    public let windows: [RateWindow]
    public let representative: String?

    public init(windows: [RateWindow], representative: String? = nil) {
        self.windows = windows
        self.representative = representative
    }
}

public struct RateLimitEntry: Hashable, Codable, Sendable {
    public let provider: String
    public let account: String
    public let snapshot: RateLimitSnapshot
    public let cachedAt: Int64

    public init(provider: String, account: String, snapshot: RateLimitSnapshot, cachedAt: Int64) {
        self.provider = provider
        self.account = account
        self.snapshot = snapshot
        self.cachedAt = cachedAt
    }

    enum CodingKeys: String, CodingKey {
        case provider, account, snapshot
        case cachedAt = "cached_at"
    }
}

public enum ProcessState: Codable, Sendable, Equatable, Hashable {
    case running
    case exited
    case unknown(String)

    public init(from decoder: any Decoder) throws {
        switch try decoder.singleValueContainer().decode(String.self) {
        case "running": self = .running
        case "exited": self = .exited
        case let other: self = .unknown(other)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .running: try container.encode("running")
        case .exited: try container.encode("exited")
        case let .unknown(raw): try container.encode(raw)
        }
    }
}

public enum ProcessExitReason: Codable, Sendable, Equatable, Hashable {
    case natural
    case killed
    case timeout
    case shutdown
    case unknown(String)

    public init(from decoder: any Decoder) throws {
        switch try decoder.singleValueContainer().decode(String.self) {
        case "natural": self = .natural
        case "killed": self = .killed
        case "timeout": self = .timeout
        case "shutdown": self = .shutdown
        case let other: self = .unknown(other)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .natural: try container.encode("natural")
        case .killed: try container.encode("killed")
        case .timeout: try container.encode("timeout")
        case .shutdown: try container.encode("shutdown")
        case let .unknown(raw): try container.encode(raw)
        }
    }
}

public struct ProcessInfo: Hashable, Codable, Sendable, Identifiable {
    public let id: ProcessId
    public let command: String
    public let state: ProcessState
    public let watched: Bool
    public let exitCode: Int32?

    public init(id: ProcessId, command: String, state: ProcessState, watched: Bool, exitCode: Int32? = nil) {
        self.id = id
        self.command = command
        self.state = state
        self.watched = watched
        self.exitCode = exitCode
    }

    enum CodingKeys: String, CodingKey {
        case id, command, state, watched
        case exitCode = "exit_code"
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

public struct InputAttachment: Hashable, Codable, Sendable {
    public let mediaType: String
    public let data: String
    public let label: String

    public init(mediaType: String, data: String, label: String) {
        self.mediaType = mediaType
        self.data = data
        self.label = label
    }

    enum CodingKeys: String, CodingKey {
        case mediaType = "media_type"
        case data, label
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

    public init(inputTokens: UInt32, outputTokens: UInt32, cacheReadTokens: UInt32, cacheWriteTokens: UInt32) {
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.cacheReadTokens = cacheReadTokens
        self.cacheWriteTokens = cacheWriteTokens
    }

    enum CodingKeys: String, CodingKey {
        case inputTokens = "input_tokens"
        case outputTokens = "output_tokens"
        case cacheReadTokens = "cache_read_tokens"
        case cacheWriteTokens = "cache_write_tokens"
    }
}

public enum TranscriptEntry: Codable, Sendable, Equatable {
    case user(text: String, attachments: [InputAttachment])
    case assistant(String)
    case thinking(text: String)
    case tool(call: ToolCall, outcome: ToolOutcome)
    case compaction(tokensBefore: UInt32, tokensAfter: UInt32)
    case shell(command: String, output: String)
    case process(command: String, output: String)
    case unknown(String)

    public init(from decoder: any Decoder) throws {
        let name: String
        do {
            name = try TypeTagged.variantName(decoder)
        } catch {
            self = .unknown("")
            return
        }
        switch name {
        case "User":
            let body = try UserBody(from: decoder)
            self = .user(text: body.text, attachments: body.attachments)
        case "Assistant": self = .assistant(try TextOnly(from: decoder).text)
        case "Thinking": self = .thinking(text: try TextOnly(from: decoder).text)
        case "Tool":
            let body = try ToolBody(from: decoder)
            self = .tool(call: body.call, outcome: body.outcome)
        case "Compaction":
            let body = try CompactionBody(from: decoder)
            self = .compaction(tokensBefore: body.tokensBefore, tokensAfter: body.tokensAfter)
        case "Shell":
            let body = try ShellBody(from: decoder)
            self = .shell(command: body.command, output: body.output)
        case "Process":
            let body = try ShellBody(from: decoder)
            self = .process(command: body.command, output: body.output)
        default:
            self = .unknown(name)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        switch self {
        case let .user(text, attachments): try encoder.encodeTagged("User", UserBody(text: text, attachments: attachments))
        case let .assistant(text): try encoder.encodeTagged("Assistant", TextOnly(text: text))
        case let .thinking(text): try encoder.encodeTagged("Thinking", TextOnly(text: text))
        case let .tool(call, outcome): try encoder.encodeTagged("Tool", ToolBody(call: call, outcome: outcome))
        case let .compaction(before, after): try encoder.encodeTagged("Compaction", CompactionBody(tokensBefore: before, tokensAfter: after))
        case let .shell(command, output): try encoder.encodeTagged("Shell", ShellBody(command: command, output: output))
        case let .process(command, output): try encoder.encodeTagged("Process", ShellBody(command: command, output: output))
        case let .unknown(name): try encoder.encodeUnitVariant(name)
        }
    }

    private struct TextOnly: Codable { let text: String }
    private struct UserBody: Codable {
        let text: String
        let attachments: [InputAttachment]
        enum CodingKeys: String, CodingKey { case text, attachments }
        init(text: String, attachments: [InputAttachment]) {
            self.text = text
            self.attachments = attachments
        }
        init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            text = try c.decode(String.self, forKey: .text)
            attachments = try c.decodeIfPresent([InputAttachment].self, forKey: .attachments) ?? []
        }
        func encode(to encoder: any Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(text, forKey: .text)
            if !attachments.isEmpty { try c.encode(attachments, forKey: .attachments) }
        }
    }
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

public enum AuthMethod: Codable, Sendable, Hashable {
    case none
    case apiKey
    case oAuth
    case apiKeyOrOAuth
    case unknown(String)

    public init(from decoder: any Decoder) throws {
        switch try decoder.singleValueContainer().decode(String.self) {
        case "none": self = .none
        case "api_key": self = .apiKey
        case "oauth": self = .oAuth
        case "api_key_or_oauth": self = .apiKeyOrOAuth
        case let other: self = .unknown(other)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .none: try container.encode("none")
        case .apiKey: try container.encode("api_key")
        case .oAuth: try container.encode("oauth")
        case .apiKeyOrOAuth: try container.encode("api_key_or_oauth")
        case let .unknown(raw): try container.encode(raw)
        }
    }
}

public struct LoginProvider: Hashable, Codable, Sendable {
    public let id: String
    public let method: AuthMethod
}

public struct AccountInfo: Hashable, Codable, Sendable {
    public let name: String
    public let method: AuthMethod
}

public struct AccountEntry: Hashable, Codable, Sendable {
    public let provider: String
    public let displayName: String
    public let accounts: [AccountInfo]
    public let local: Bool
    public let login: AuthMethod

    enum CodingKeys: String, CodingKey {
        case provider, accounts, local, login
        case displayName = "display_name"
    }
}

public enum LoginCredential: Codable, Sendable, Equatable {
    case apiKey(key: String)
    case oAuth

    public init(from decoder: any Decoder) throws {
        let name = try TypeTagged.variantName(decoder)
        switch name {
        case "ApiKey": self = .apiKey(key: try ApiKeyBody(from: decoder).key)
        case "OAuth": self = .oAuth
        default:
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "unknown LoginCredential \(name)"))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        switch self {
        case let .apiKey(key): try encoder.encodeTagged("ApiKey", ApiKeyBody(key: key))
        case .oAuth: try encoder.encodeUnitVariant("OAuth")
        }
    }

    private struct ApiKeyBody: Codable { let key: String }
}

public struct SkillInfo: Hashable, Codable, Sendable {
    public let name: String
    public let description: String
    public let command: SkillCommandShape?
}

public enum SkillCommandShape: Codable, Sendable, Equatable, Hashable {
    case arguments(items: [SkillParameterInfo])
    case subcommands(items: [SkillBranchInfo])
    case unknown(String)

    public init(from decoder: any Decoder) throws {
        let name = try TypeTagged.variantName(decoder)
        switch name {
        case "arguments": self = .arguments(items: try ItemsBody<SkillParameterInfo>(from: decoder).items)
        case "subcommands": self = .subcommands(items: try ItemsBody<SkillBranchInfo>(from: decoder).items)
        default: self = .unknown(name)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        switch self {
        case let .arguments(items): try encoder.encodeTagged("arguments", ItemsBody(items: items))
        case let .subcommands(items): try encoder.encodeTagged("subcommands", ItemsBody(items: items))
        case let .unknown(name): try encoder.encodeUnitVariant(name)
        }
    }
}

private struct ItemsBody<T: Codable>: Codable { let items: [T] }

public struct SkillBranchInfo: Hashable, Codable, Sendable {
    public let name: String
    public let description: String
    public let arguments: [SkillParameterInfo]

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        description = try c.decode(String.self, forKey: .description)
        arguments = try c.decodeIfPresent([SkillParameterInfo].self, forKey: .arguments) ?? []
    }
}

public struct SkillParameterInfo: Hashable, Codable, Sendable {
    public let name: String
    public let description: String
    public let required: Bool
    public let value: SkillParameterValue

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        description = try c.decode(String.self, forKey: .description)
        required = try c.decodeIfPresent(Bool.self, forKey: .required) ?? false
        value = try c.decode(SkillParameterValue.self, forKey: .value)
    }
}

public enum SkillParameterValue: Codable, Sendable, Equatable, Hashable {
    case word
    case integer
    case choice(options: [SkillChoiceInfo])
    case textTail
    case unknown(String)

    public init(from decoder: any Decoder) throws {
        let name = try TypeTagged.variantName(decoder)
        switch name {
        case "word": self = .word
        case "integer": self = .integer
        case "choice": self = .choice(options: try ChoiceBody(from: decoder).options)
        case "text_tail": self = .textTail
        default: self = .unknown(name)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        switch self {
        case .word: try encoder.encodeUnitVariant("word")
        case .integer: try encoder.encodeUnitVariant("integer")
        case let .choice(options): try encoder.encodeTagged("choice", ChoiceBody(options: options))
        case .textTail: try encoder.encodeUnitVariant("text_tail")
        case let .unknown(name): try encoder.encodeUnitVariant(name)
        }
    }

    private struct ChoiceBody: Codable { let options: [SkillChoiceInfo] }
}

public struct SkillChoiceInfo: Hashable, Codable, Sendable {
    public let value: String
    public let description: String?
}

public struct ThreadSummary: Hashable, Codable, Sendable {
    public let id: Int64
    public let title: String
    public let model: String
    public let updatedAt: Int64
    public let live: Bool

    public init(id: Int64, title: String, model: String, updatedAt: Int64, live: Bool = false) {
        self.id = id
        self.title = title
        self.model = model
        self.updatedAt = updatedAt
        self.live = live
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int64.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        model = try c.decode(String.self, forKey: .model)
        updatedAt = try c.decode(Int64.self, forKey: .updatedAt)
        live = try c.decodeIfPresent(Bool.self, forKey: .live) ?? false
    }

    enum CodingKeys: String, CodingKey {
        case id, title, model, live
        case updatedAt = "updated_at"
    }
}
