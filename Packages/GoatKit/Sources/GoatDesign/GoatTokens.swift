import SwiftUI

// MARK: - Spacing

/// 4pt-based spacing scale. Collapses the ad-hoc {1,2,3,4,6,8,10,12,14,16,24} literals.
public enum GoatSpacing {
    /// 2 — icon↔text micro gaps, vertical row padding.
    public static let xxs: CGFloat = 2
    /// 4 — chip/meter internal gaps, tight stacks.
    public static let xs: CGFloat = 4
    /// 6 — intra-content stacks.
    public static let sm: CGFloat = 6
    /// 8 — standard HStack gap, vertical insets.
    public static let md: CGFloat = 8
    /// 12 — card padding.
    public static let lg: CGFloat = 12
    /// 16 — sheet/screen content padding.
    public static let xl: CGFloat = 16
    /// 24 — large section breaks.
    public static let xxl: CGFloat = 24
    /// 14 — shared horizontal gutter (transcript/header/composer). Off-grid on purpose to avoid text reflow.
    public static let screenGutter: CGFloat = 14
}

// MARK: - Radius

/// Corner-radius scale. Collapses {2,6,8,12,24}.
public enum GoatRadius {
    /// 2 — meter bars, progress fills.
    public static let tight: CGFloat = 2
    /// 6 — inline code blocks.
    public static let small: CGFloat = 6
    /// 8 — row/ask cards (canonical card radius).
    public static let card: CGFloat = 8
    /// 24 — composer surface / pills.
    public static let pill: CGFloat = 24
}

// MARK: - Surface opacities

/// Named fill/tint opacities so the {0.08,0.18,0.25,0.30,0.40} literals stop being free variables.
public enum GoatSurface {
    /// 0.08 — weak semantic tint.
    public static let tintWeak: Double = 0.10
    /// 0.18 — medium semantic tint (capsules/badges).
    public static let tintMedium: Double = 0.18
    /// 0.25 — subtle neutral fill.
    public static let fillSubtle: Double = 0.22
    /// 0.30 — regular neutral fill (input pill, chips).
    public static let fillRegular: Double = 0.30
    /// 0.40 — strong neutral fill (inline code).
    public static let fillStrong: Double = 0.40
}

// MARK: - Typography roles

/// Semantic font roles, replacing the ad-hoc font+weight+monospaced soup.
public enum GoatFont {
    /// Tool/agent/ask primary titles.
    public static let rowTitle: Font = .subheadline.weight(.medium)
    /// Assistant/user message body — compact, lighter than the system default.
    public static let messageBody: Font = .subheadline
    /// Counts, age, PLAN, presence.
    public static let metaLabel: Font = .caption2
    /// Secondary inline text.
    public static let caption: Font = .caption
    /// Tool summary, shell output, detail.
    public static let code: Font = .caption.monospaced()
    /// Markdown fenced code blocks.
    public static let codeBlock: Font = .callout.monospaced()
    /// Shell command line.
    public static let shellCommand: Font = .subheadline.monospaced()
    /// Marker glyphs.
    public static let glyph: Font = .caption2.weight(.bold)
}

// MARK: - Surface modifiers

public extension View {
    /// Filled card surface. `tint == nil` → neutral fill; otherwise a semantic tint plus a hairline
    /// border so the role reads even on dark backgrounds (where weak tints alone are near-invisible).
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

    /// Small pill used for queued messages and inline tags.
    func goatChip() -> some View {
        self
            .padding(.horizontal, GoatSpacing.md)
            .padding(.vertical, GoatSpacing.xs)
            .background(.quaternary.opacity(GoatSurface.fillRegular), in: Capsule())
    }

    /// Inline/fenced code block background.
    func goatInlineCode(radius: CGFloat = GoatRadius.small) -> some View {
        self.background(.quaternary.opacity(GoatSurface.fillStrong), in: RoundedRectangle(cornerRadius: radius))
    }
}
