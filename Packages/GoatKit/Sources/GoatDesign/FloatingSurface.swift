import SwiftUI

public extension View {
    @ViewBuilder
    func goatFloatingSurface(cornerRadius: CGFloat = GoatRadius.card) -> some View {
        #if os(iOS)
        if #available(iOS 26, *) {
            glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
        } else {
            background(.thinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius))
        }
        #else
        background(.thinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius))
        #endif
    }
}
