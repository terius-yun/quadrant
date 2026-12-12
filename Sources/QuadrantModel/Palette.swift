import CoreGraphics

public struct RGB: Equatable, Sendable {
    public var r, g, b: CGFloat

    public init(hex: UInt32) {
        r = CGFloat((hex >> 16) & 0xFF) / 255
        g = CGFloat((hex >> 8) & 0xFF) / 255
        b = CGFloat(hex & 0xFF) / 255
    }

    public func cgColor(alpha: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: r, green: g, blue: b, alpha: alpha)
    }
}

/// One set of colours for both the app window and the wallpaper.
public enum Palette {
    public static let background = RGB(hex: 0xF8F3EC)
    public static let line = RGB(hex: 0x7F8FA3)
    public static let headerText = RGB(hex: 0x2B2B2B)
    public static let itemText = RGB(hex: 0x33333A)

    public static func fill(_ q: Quadrant) -> RGB {
        switch q {
        case .tackleFirst: RGB(hex: 0xFDE3DF)
        case .planAhead: RGB(hex: 0xE3F2E4)
        case .respondAsNeeded: RGB(hex: 0xE2E7FA)
        case .doLater: RGB(hex: 0xFCEEDB)
        }
    }

    public static func title(_ q: Quadrant) -> RGB {
        switch q {
        case .tackleFirst: RGB(hex: 0xA33A35)
        case .planAhead: RGB(hex: 0x2C6B45)
        case .respondAsNeeded: RGB(hex: 0x2F3C96)
        case .doLater: RGB(hex: 0x55504A)
        }
    }
}
