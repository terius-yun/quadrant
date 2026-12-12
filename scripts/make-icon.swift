// Draws the app icon and writes Resources/AppIcon.icns: `swift scripts/make-icon.swift`.
// Give a path as the argument to also get a 256-pixel PNG there, for a look at it.
// The same 2 × 2 grid as the menu bar icon, in the board's colours.
import AppKit

let background = 0xF8F3EC
let tiles: [(fill: Int, edge: Int)] = [   // reading order, as on the board
    (0xFDE3DF, 0xA33A35), (0xE3F2E4, 0x2C6B45),
    (0xE2E7FA, 0x2F3C96), (0xFCEEDB, 0x55504A),
]

func color(_ hex: Int) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

func png(size: Int) -> Data {
    let s = CGFloat(size)
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // The plate: macOS icons leave about a tenth of the canvas empty on every side.
    let plate = CGRect(x: 0, y: 0, width: s, height: s).insetBy(dx: s * 0.098, dy: s * 0.098)
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.01), blur: s * 0.025, color: CGColor(gray: 0, alpha: 0.3))
    ctx.addPath(CGPath(roundedRect: plate, cornerWidth: plate.width * 0.225, cornerHeight: plate.width * 0.225, transform: nil))
    ctx.setFillColor(color(background))
    ctx.fillPath()
    ctx.setShadow(offset: .zero, blur: 0, color: nil)

    let grid = plate.insetBy(dx: plate.width * 0.19, dy: plate.width * 0.19)
    let gap = grid.width * 0.11
    let side = (grid.width - gap) / 2
    let line = max(1, plate.width * 0.035)
    for (index, tile) in tiles.enumerated() {
        let column = CGFloat(index % 2), row = CGFloat(index / 2)
        // Core Graphics counts upward, so the first row is the top one.
        let rect = CGRect(x: grid.minX + column * (side + gap), y: grid.maxY - side - row * (side + gap), width: side, height: side)
            .insetBy(dx: line / 2, dy: line / 2)
        let path = CGPath(roundedRect: rect, cornerWidth: side * 0.2, cornerHeight: side * 0.2, transform: nil)
        ctx.addPath(path); ctx.setFillColor(color(tile.fill)); ctx.fillPath()
        ctx.addPath(path); ctx.setStrokeColor(color(tile.edge)); ctx.setLineWidth(line); ctx.strokePath()
    }
    return NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
}

let set = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("AppIcon-\(ProcessInfo.processInfo.processIdentifier).iconset")
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    try png(size: points).write(to: set.appendingPathComponent("icon_\(points)x\(points).png"))
    try png(size: points * 2).write(to: set.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}
let tool = Process()
tool.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
tool.arguments = ["-c", "icns", set.path, "-o", "Resources/AppIcon.icns"]
try tool.run(); tool.waitUntilExit()
if let preview = CommandLine.arguments.dropFirst().first {
    try FileManager.default.copyItem(at: set.appendingPathComponent("icon_256x256.png"), to: URL(fileURLWithPath: preview))
}
try FileManager.default.removeItem(at: set)
exit(tool.terminationStatus)
