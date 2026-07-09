public struct SessionId: RawRepresentable, Hashable, Codable, Sendable, ExpressibleByIntegerLiteral {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    public init(_ value: UInt64) { self.rawValue = value }
    public init(integerLiteral value: UInt64) { self.rawValue = value }

    public init(from decoder: any Decoder) throws {
        rawValue = try IdCoding.decode(decoder)
    }
    public func encode(to encoder: any Encoder) throws {
        try IdCoding.encode(rawValue, to: encoder)
    }
}

public struct ClientId: RawRepresentable, Hashable, Codable, Sendable, ExpressibleByIntegerLiteral {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    public init(_ value: UInt64) { self.rawValue = value }
    public init(integerLiteral value: UInt64) { self.rawValue = value }

    public init(from decoder: any Decoder) throws {
        rawValue = try IdCoding.decode(decoder)
    }
    public func encode(to encoder: any Encoder) throws {
        try IdCoding.encode(rawValue, to: encoder)
    }
}

public struct TaskId: RawRepresentable, Hashable, Codable, Sendable, ExpressibleByIntegerLiteral {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    public init(_ value: UInt64) { self.rawValue = value }
    public init(integerLiteral value: UInt64) { self.rawValue = value }

    public init(from decoder: any Decoder) throws {
        rawValue = try IdCoding.decode(decoder)
    }
    public func encode(to encoder: any Encoder) throws {
        try IdCoding.encode(rawValue, to: encoder)
    }
}

public struct ToolCallId: RawRepresentable, Hashable, Codable, Sendable, ExpressibleByIntegerLiteral {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    public init(_ value: UInt64) { self.rawValue = value }
    public init(integerLiteral value: UInt64) { self.rawValue = value }

    public init(from decoder: any Decoder) throws {
        rawValue = try IdCoding.decode(decoder)
    }
    public func encode(to encoder: any Encoder) throws {
        try IdCoding.encode(rawValue, to: encoder)
    }
}

public struct ProcessId: RawRepresentable, Hashable, Codable, Sendable, ExpressibleByIntegerLiteral {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    public init(_ value: UInt64) { self.rawValue = value }
    public init(integerLiteral value: UInt64) { self.rawValue = value }

    public init(from decoder: any Decoder) throws {
        rawValue = try IdCoding.decode(decoder)
    }
    public func encode(to encoder: any Encoder) throws {
        try IdCoding.encode(rawValue, to: encoder)
    }
}
