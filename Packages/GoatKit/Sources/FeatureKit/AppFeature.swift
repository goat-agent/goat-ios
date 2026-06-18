import SwiftUI

public struct TabLabel {
    public let title: LocalizedStringKey
    public let systemImage: String

    public init(title: LocalizedStringKey, systemImage: String) {
        self.title = title
        self.systemImage = systemImage
    }
}

@MainActor
public protocol AppFeature: Identifiable where ID == String {
    var id: String { get }
    var tab: TabLabel { get }
    @ViewBuilder func makeRoot() -> AnyView
}
