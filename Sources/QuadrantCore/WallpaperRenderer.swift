import AppKit
import CoreText
import ImageIO
import UniformTypeIdentifiers

/// Draws the matrix as a picture: the board shown on the lock screen.
/// All sizes below are in design units (see `WallpaperLayout`).
public enum WallpaperRenderer {
    enum Metrics {
        static let columnHeaderSize: CGFloat = 40
        static let rowHeaderSize: CGFloat = 32
        static let rowHeaderGap: CGFloat = 24
        static let titleSize: CGFloat = 42
        static let itemSize: CGFloat = 18
        /// Items never get smaller than this many points, whatever the display.
        static let minimumItemPoints: CGFloat = 13
        static let padding: CGFloat = 30
        static let bottomPadding: CGFloat = 24
        static let titleGap: CGFloat = 14
        static let lineHeightFactor: CGFloat = 1.3
        static let entryGapFactor: CGFloat = 0.45
        static let bulletIndentFactor: CGFloat = 1.0
        static let lineWidth: CGFloat = 1.5
    }

    /// Space left around the matrix, as a fraction of the panel's width.
    static let panelMarginFraction: CGFloat = 0.025

    /// Where the matrix sits in a panel of this size: centred, with a margin all round.
    static func panelLayout(pixelSize: CGSize) -> MatrixLayout {
        let margin = pixelSize.width * panelMarginFraction
        let design = WallpaperLayout.designSize
        let unit = max(0.01, min((pixelSize.width - 2 * margin) / design.width, (pixelSize.height - 2 * margin) / design.height))
        let size = CGSize(width: design.width * unit, height: design.height * unit)
        return WallpaperLayout.make(block: CGRect(x: (pixelSize.width - size.width) / 2, y: (pixelSize.height - size.height) / 2,
                                                  width: size.width, height: size.height))
    }

    /// The whole board, headers included, on the board's background colour.
    /// `scale` is the display's backing scale: item text is never drawn smaller than a readable point size.
    public static func renderPanel(board: BoardState, pixelSize: CGSize, scale: CGFloat) -> CGImage {
        let width = max(1, Int(pixelSize.width.rounded()))
        let height = max(1, Int(pixelSize.height.rounded()))
        let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        // Work with the origin at the top-left, like the layout.
        ctx.translateBy(x: 0, y: CGFloat(height))
        ctx.scaleBy(x: 1, y: -1)

        let layout = panelLayout(pixelSize: CGSize(width: width, height: height))
        let u = layout.unit

        ctx.setFillColor(Palette.background.cgColor())
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))

        for q in Quadrant.allCases {
            ctx.setFillColor(Palette.fill(q).cgColor())
            ctx.fill(layout.cells[q]!)
        }

        let stroke = max(1, (Metrics.lineWidth * u).rounded())
        ctx.setStrokeColor(Palette.line.cgColor())
        ctx.setLineWidth(stroke)
        ctx.stroke(layout.grid)
        ctx.move(to: CGPoint(x: layout.grid.midX, y: layout.grid.minY))
        ctx.addLine(to: CGPoint(x: layout.grid.midX, y: layout.grid.maxY))
        ctx.move(to: CGPoint(x: layout.grid.minX, y: layout.grid.midY))
        ctx.addLine(to: CGPoint(x: layout.grid.maxX, y: layout.grid.midY))
        ctx.strokePath()

        let headerColor = Palette.headerText.cgColor()
        for (rect, text) in zip(layout.columnHeaders, [Copy.highUrgency, Copy.lowUrgency]) {
            let font = fitted(text, size: Metrics.columnHeaderSize * u, weight: .semibold, maxWidth: rect.width)
            let w = TextFitter.width(of: text, font: font)
            draw(text, font: font, color: headerColor, in: ctx, x: rect.midX - w / 2, baseline: centeredBaseline(font, rect.midY))
        }
        for (rect, text) in zip(layout.rowHeaders, [Copy.highImportance, Copy.lowImportance]) {
            let gap = Metrics.rowHeaderGap * u
            let font = fitted(text, size: Metrics.rowHeaderSize * u, weight: .semibold, maxWidth: rect.width - gap)
            let w = TextFitter.width(of: text, font: font)
            draw(text, font: font, color: headerColor, in: ctx, x: rect.maxX - gap - w, baseline: centeredBaseline(font, rect.midY))
        }

        let itemSize = max(Metrics.itemSize * u, Metrics.minimumItemPoints * scale)
        let itemFont = systemFont(itemSize, .regular)
        let moreFont = systemFont(itemSize, .medium)
        for q in Quadrant.allCases {
            drawCell(q, items: board.active(in: q).map(\.text), cell: layout.cells[q]!, unit: u,
                     itemFont: itemFont, moreFont: moreFont, inset: stroke, in: ctx)
        }
        return ctx.makeImage()!
    }

    public static func writePNG(_ image: CGImage, to url: URL) throws {
        let directory = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let temp = directory.appendingPathComponent(".\(url.lastPathComponent).\(UUID().uuidString).tmp")
        guard let destination = CGImageDestinationCreateWithURL(temp as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else {
            try? FileManager.default.removeItem(at: temp)
            throw CocoaError(.fileWriteUnknown)
        }
        if FileManager.default.fileExists(atPath: url.path) {
            _ = try FileManager.default.replaceItemAt(url, withItemAt: temp)
        } else {
            try FileManager.default.moveItem(at: temp, to: url)
        }
    }

    // MARK: - Cells

    private static func drawCell(_ q: Quadrant, items: [String], cell: CGRect, unit u: CGFloat,
                                 itemFont: CTFont, moreFont: CTFont, inset: CGFloat, in ctx: CGContext) {
        ctx.saveGState()
        defer { ctx.restoreGState() }
        ctx.clip(to: cell.insetBy(dx: inset, dy: inset))

        let pad = Metrics.padding * u
        let titleFont = fitted(q.title, size: Metrics.titleSize * u, weight: .semibold, maxWidth: cell.width - 2 * pad)
        let titleHeight = CTFontGetAscent(titleFont) + CTFontGetDescent(titleFont)
        draw(q.title, font: titleFont, color: Palette.title(q).cgColor(), in: ctx,
             x: cell.minX + pad, baseline: cell.minY + pad + CTFontGetAscent(titleFont))

        let itemSize = CTFontGetSize(itemFont)
        let lineHeight = itemSize * Metrics.lineHeightFactor
        let entryGap = itemSize * Metrics.entryGapFactor
        let indent = itemSize * Metrics.bulletIndentFactor
        let top = cell.minY + pad + titleHeight + Metrics.titleGap * u
        let bottom = cell.maxY - Metrics.bottomPadding * u
        let left = cell.minX + pad
        let fitted = TextFitter.fit(texts: items, width: cell.width - 2 * pad - indent, height: bottom - top,
                                    font: itemFont, lineHeight: lineHeight, entryGap: entryGap)

        let textColor = Palette.itemText.cgColor()
        let baselineOffset = (lineHeight - CTFontGetAscent(itemFont) - CTFontGetDescent(itemFont)) / 2 + CTFontGetAscent(itemFont)
        var y = top
        for lines in fitted.entries {
            draw("•", font: itemFont, color: Palette.title(q).cgColor(), in: ctx, x: left, baseline: y + baselineOffset)
            for line in lines {
                draw(line, font: itemFont, color: textColor, in: ctx, x: left + indent, baseline: y + baselineOffset)
                y += lineHeight
            }
            y += entryGap
        }
        if fitted.hiddenCount > 0 {
            draw(Copy.more(fitted.hiddenCount), font: moreFont, color: Palette.title(q).cgColor(alpha: 0.7), in: ctx,
                 x: left + indent, baseline: y + baselineOffset)
        }
    }

    // MARK: - Text

    private static func systemFont(_ size: CGFloat, _ weight: NSFont.Weight) -> CTFont {
        NSFont.systemFont(ofSize: size, weight: weight) as CTFont
    }

    /// The font at `size`, shrunk if `text` would not fit in `maxWidth`.
    private static func fitted(_ text: String, size: CGFloat, weight: NSFont.Weight, maxWidth: CGFloat) -> CTFont {
        let font = systemFont(size, weight)
        let width = TextFitter.width(of: text, font: font)
        guard width > maxWidth, maxWidth > 0 else { return font }
        return systemFont(size * maxWidth / width * 0.98, weight)
    }

    private static func centeredBaseline(_ font: CTFont, _ midY: CGFloat) -> CGFloat {
        midY + (CTFontGetCapHeight(font)) / 2
    }

    private static func draw(_ text: String, font: CTFont, color: CGColor, in ctx: CGContext, x: CGFloat, baseline: CGFloat) {
        let attributes: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
        ]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
        // The context is flipped to a top-left origin, so flip glyphs back upright.
        ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        ctx.textPosition = CGPoint(x: x, y: baseline)
        CTLineDraw(line, ctx)
    }
}
