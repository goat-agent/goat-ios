import SwiftUI

public enum GoatSpacing {
    public static let xxs: CGFloat = 2
    public static let xs: CGFloat = 4
    public static let sm: CGFloat = 6
    public static let md: CGFloat = 8
    public static let lg: CGFloat = 12
    public static let xl: CGFloat = 16
    public static let xxl: CGFloat = 24
    public static let screenGutter: CGFloat = 14
}

public enum GoatRadius {
    public static let tight: CGFloat = 2
    public static let small: CGFloat = 6
    public static let card: CGFloat = 8
    public static let pill: CGFloat = 24
}

public enum GoatSurface {
    public static let tintWeak: Double = 0.10
    public static let tintMedium: Double = 0.18
    public static let fillSubtle: Double = 0.22
    public static let fillRegular: Double = 0.30
    public static let fillStrong: Double = 0.40
}

public enum GoatFont {
    public static let rowTitle: Font = .subheadline.weight(.medium)
    public static let messageBody: Font = .subheadline
    public static let metaLabel: Font = .caption2
    public static let caption: Font = .caption
    public static let code: Font = .caption.monospaced()
    public static let codeBlock: Font = .callout.monospaced()
    public static let shellCommand: Font = .subheadline.monospaced()
    public static let glyph: Font = .caption2.weight(.bold)
}

public extension View {
    @ViewBuilder
    func goatCardSurface(tint: Color? = nil, radius: CGFloat = GoatRadius.card) -> some View {
        if let tint {
            self
                .background(tint.opacity(GoatSurface.tintWeak), in: RoundedRectangle(cornerRadius: radius))
                .overlay(
                    RoundedRectangle(cornerRadius: radius)
                        .strokeBorder(tint.opacity(GoatSurface.tintMedium), lineWidth: 1)
                )
        } else {
            self.background(.quaternary.opacity(GoatSurface.fillSubtle), in: RoundedRectangle(cornerRadius: radius))
        }
    }

    func goatChip() -> some View {
        self
            .padding(.horizontal, GoatSpacing.md)
            .padding(.vertical, GoatSpacing.xs)
            .background(.quaternary.opacity(GoatSurface.fillRegular), in: Capsule())
    }

    func goatInlineCode(radius: CGFloat = GoatRadius.small) -> some View {
        self.background(.quaternary.opacity(GoatSurface.fillStrong), in: RoundedRectangle(cornerRadius: radius))
    }
}
