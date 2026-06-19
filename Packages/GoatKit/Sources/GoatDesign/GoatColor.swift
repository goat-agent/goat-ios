import SwiftUI

public enum GoatColor {
    public static let user = dynamic(light: 0x2E5CC9, dark: 0x7D9BD4)
    public static let agent = dynamic(light: 0x2F7D32, dark: 0x6FB3A8)
    public static let tool = dynamic(light: 0xB56A00, dark: 0xCF9B6B)
    public static let shell = dynamic(light: 0xB03554, dark: 0xDB4B4B)
    public static let danger = dynamic(light: 0xC62828, dark: 0xC97A7A)
    public static let success = dynamic(light: 0x2F7D32, dark: 0x8FB98A)
    public static let accent = dynamic(light: 0x6A3DC9, dark: 0xA98FD0)
    public static let plan = dynamic(light: 0x267F99, dark: 0x569CD6)
    public static let muted = dynamic(light: 0x8A8F98, dark: 0x7A808C)

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        #if canImport(UIKit)
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(rgb: dark) : UIColor(rgb: light) })
        #else
        Color(rgb: dark)
        #endif
    }
}

public enum GoatMetrics {
    public static let cardRadius: CGFloat = GoatRadius.card
    public static let cardPadding: CGFloat = GoatSpacing.lg
    public static let meterWarn: Double = 70
    public static let meterHigh: Double = 90
    public static let meterWidth: CGFloat = 36
    public static let meterHeight: CGFloat = 4
    public static let composerControl: CGFloat = 36
    public static let glyphColumn: CGFloat = 16
    public static let stateDot: CGFloat = 8
    public static let quickAnimation: Double = 0.15
}

public extension Double {
    var meterColor: Color {
        if self >= GoatMetrics.meterHigh { return GoatColor.danger }
        if self >= GoatMetrics.meterWarn { return GoatColor.tool }
        return GoatColor.muted
    }
}

#if canImport(UIKit)
import UIKit
private extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: 1
        )
    }
}
#endif

private extension Color {
    init(rgb: UInt32) {
        self.init(
            red: Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >> 8) & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255
        )
    }
}
