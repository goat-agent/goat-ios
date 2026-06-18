public struct AskOption: Hashable, Codable, Sendable {
    public let label: String
    public let description: String?
    public init(label: String, description: String? = nil) {
        self.label = label
        self.description = description
    }
}

public struct AskQuestion: Hashable, Codable, Sendable {
    public let question: String
    public let options: [AskOption]
    public let multiple: Bool

    public init(question: String, options: [AskOption] = [], multiple: Bool = false) {
        self.question = question
        self.options = options
        self.multiple = multiple
    }

    enum CodingKeys: String, CodingKey { case question, options, multiple }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        question = try c.decode(String.self, forKey: .question)
        options = try c.decodeIfPresent([AskOption].self, forKey: .options) ?? []
        multiple = try c.decodeIfPresent(Bool.self, forKey: .multiple) ?? false
    }
}

public enum NotifyKind: String, Codable, Sendable {
    case info, success, error
}
