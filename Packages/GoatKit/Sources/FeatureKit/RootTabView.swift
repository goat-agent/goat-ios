import SwiftUI

public struct RootTabView: View {
    private let features: [any AppFeature]
    @State private var selection: String

    public init(features: [any AppFeature]) {
        self.features = features
        _selection = State(initialValue: features.first?.id ?? "")
    }

    public var body: some View {
        TabView(selection: $selection) {
            ForEach(features, id: \.id) { feature in
                feature.makeRoot()
                    .tabItem { Label(feature.tab.title, systemImage: feature.tab.systemImage) }
                    .tag(feature.id)
            }
        }
    }
}
