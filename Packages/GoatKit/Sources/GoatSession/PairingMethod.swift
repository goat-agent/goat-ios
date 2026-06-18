public enum PairingMethod: String, Sendable, Identifiable {
    case scan
    case manual
    public var id: String { rawValue }
}
