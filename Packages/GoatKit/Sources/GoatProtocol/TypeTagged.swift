import Foundation

/// Coding key that lets us read/write the `type` discriminator alongside flat fields.
struct TypeKey: CodingKey {
    let stringValue: String
    let intValue: Int? = nil
    init(_ string: String) { stringValue = string }
    init?(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { nil }
}

/// Helpers for serde's internally-tagged representation:
/// every enum variant is a flat object `{"type":"VariantName", ...fields}`.
enum TypeTagged {
    /// Reads the `type` discriminator from a flat object.
    static func variantName(_ decoder: any Decoder) throws -> String {
        let container = try decoder.container(keyedBy: TypeKey.self)
        return try container.decode(String.self, forKey: TypeKey("type"))
    }

    /// Encodes a fieldless variant as `{"type":"VariantName"}`.
    static func encodeUnit(_ name: String, to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: TypeKey.self)
        try container.encode(name, forKey: TypeKey("type"))
    }
}

/// Encode a variant body flat with a leading `type` field.
/// The body's own `encode(to:)` writes its fields into the same keyed container,
/// producing `{"type":"VariantName", ...body fields}`.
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

/// String-encoded 64-bit ids (JS safe-integer correctness; serde sends them as strings).
enum IdCoding {
    static func encode(_ value: UInt64, to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(String(value))
    }

    static func decode(_ decoder: any Decoder) throws -> UInt64 {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let value = UInt64(text) else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: decoder.codingPath, debugDescription: "invalid u64 id string \"\(text)\"")
            )
        }
        return value
    }
}
