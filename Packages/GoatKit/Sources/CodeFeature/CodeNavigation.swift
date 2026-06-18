#if os(iOS)
import GoatProtocol
import SwiftUI

enum CodeRoute: Hashable {
    case newSession
    case directory(path: String)
    case chat(SessionId)
}

@MainActor
@Observable
final class CodeNavigation {
    var path: [CodeRoute] = []

    func openChat(_ session: SessionId) { path.append(.chat(session)) }
    func resetToRoot() { path.removeAll() }
}

#endif
