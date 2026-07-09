import Foundation

struct TypeKey: CodingKey {
    let stringValue: String
    let intValue: Int? = nil
    init(_ string: String) { stringValue = string }
    init?(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { nil }
}

enum TypeTagged {
    static func variantName(_ decoder: any Decoder) throws -> String {
        let container = try decoder.container(keyedBy: TypeKey.self)
        return try container.decode(String.self, forKey: TypeKey("type"))
    }

    static func encodeUnit(_ name: String, to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: TypeKey.self)
        try container.encode(name, forKey: TypeKey("type"))
    }
}

extension Encoder {
    func encodeTagged(_ name: String, _ body: some Encodable) throws {
        var container = self.container(keyedBy: TypeKey.self)
        try container.encode(name, forKey: TypeKey("type"))
        try body.encode(to: self)
    }

    func encodeUnitVariant(_ name: String) throws {
        try TypeTagged.encodeUnit(name, to: self)
    }
}

enum IdCoding {
    static func encode(_ value: UInt64, to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(String(value))
    }

    static func decode(_ decoder: any Decoder) throws -> UInt64 {
        let container = try decoder.singleValueContainer()
        if let text = try? container.decode(String.self) {
            guard let value = UInt64(text) else {
                throw DecodingError.dataCorrupted(
                    .init(codingPath: decoder.codingPath, debugDescription: "invalid u64 id string \"\(text)\"")
                )
            }
            return value
        }
        return try container.decode(UInt64.self)
    }
}

extension KeyedDecodingContainer {
    func decodeId(forKey key: Key) throws -> UInt64 {
        if let text = try? decode(String.self, forKey: key) {
            guard let value = UInt64(text) else {
                throw DecodingError.dataCorruptedError(forKey: key, in: self, debugDescription: "invalid u64 id string \"\(text)\"")
            }
            return value
        }
        return try decode(UInt64.self, forKey: key)
    }
}
