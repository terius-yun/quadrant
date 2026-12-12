import CoreGraphics

public struct PixelInsets: Equatable, Sendable {
    public var top, left, bottom, right: CGFloat

    public init(top: CGFloat, left: CGFloat, bottom: CGFloat, right: CGFloat) {
        self.top = top
        self.left = left
        self.bottom = bottom
        self.right = right
    }
}

/// What the renderer needs to know about one display. Everything is in real pixels.
public struct ScreenSpec: Equatable, Sendable {
    public var pixelSize: CGSize
    /// Backing scale factor (2 on Retina).
    public var scale: CGFloat
    /// Space taken by the menu bar, the notch and the Dock.
    public var insets: PixelInsets

    public init(pixelSize: CGSize, scale: CGFloat, insets: PixelInsets) {
        self.pixelSize = pixelSize
        self.scale = scale
        self.insets = insets
    }

    public var isPortrait: Bool { pixelSize.height > pixelSize.width }
}

/// Where everything goes in one rendered panel. Pixels, origin at the top-left.
public struct MatrixLayout: Equatable, Sendable {
    /// Pixels per design unit.
    public var unit: CGFloat
    /// The whole matrix including its headers.
    public var block: CGRect
    public var grid: CGRect
    public var cells: [Quadrant: CGRect]
    /// High Urgency, Low Urgency.
    public var columnHeaders: [CGRect]
    /// High Importance, Low Importance.
    public var rowHeaders: [CGRect]
}

public enum WallpaperLayout {
    /// The matrix is designed on a fixed 1400 × 680 canvas and scaled as a whole.
    public static let designSize = CGSize(width: 1400, height: 680)
    static let rowHeaderWidth: CGFloat = 300
    static let columnHeaderHeight: CGFloat = 80
    static let cellSize = CGSize(width: 550, height: 300)

    /// Lays the matrix out to fill `block`, which is expected to have the design's proportions.
    public static func make(block: CGRect) -> MatrixLayout {
        let unit = block.width / designSize.width
        func place(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
            CGRect(x: block.minX + x * unit, y: block.minY + y * unit, width: w * unit, height: h * unit)
        }
        let cw = cellSize.width, ch = cellSize.height
        let gx = rowHeaderWidth, gy = columnHeaderHeight
        return MatrixLayout(
            unit: unit,
            block: block,
            grid: place(gx, gy, 2 * cw, 2 * ch),
            cells: [
                .tackleFirst: place(gx, gy, cw, ch),
                .planAhead: place(gx + cw, gy, cw, ch),
                .respondAsNeeded: place(gx, gy + ch, cw, ch),
                .doLater: place(gx + cw, gy + ch, cw, ch),
            ],
            columnHeaders: [place(gx, 0, cw, gy), place(gx + cw, 0, cw, gy)],
            rowHeaders: [place(0, gy, gx, ch), place(0, gy + ch, gx, ch)])
    }
}
