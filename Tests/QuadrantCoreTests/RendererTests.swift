import Testing
import Foundation
import CoreGraphics
import ImageIO
@testable import QuadrantCore

/// RGBA bytes of `rect` (pixels, top-left origin) of an image.
func bytes(_ img: CGImage, _ rect: CGRect) -> [UInt8] {
    let r = rect.integral
    guard let crop = img.cropping(to: r) else { return [] }
    var data = [UInt8](repeating: 0, count: crop.width * crop.height * 4)
    let ctx = CGContext(data: &data, width: crop.width, height: crop.height, bitsPerComponent: 8,
                        bytesPerRow: crop.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(crop, in: CGRect(x: 0, y: 0, width: crop.width, height: crop.height))
    return data
}
func pixel(_ img: CGImage, _ x: Int, _ y: Int) -> (Int, Int, Int) {
    let b = bytes(img, CGRect(x: x, y: y, width: 1, height: 1))
    return (Int(b[0]), Int(b[1]), Int(b[2]))
}
func near(_ p: (Int, Int, Int), _ c: RGB, tol: Int = 3) -> Bool {
    abs(p.0 - Int((c.r * 255).rounded())) <= tol && abs(p.1 - Int((c.g * 255).rounded())) <= tol
        && abs(p.2 - Int((c.b * 255).rounded())) <= tol
}
func differs(_ a: CGImage, _ b: CGImage, in rect: CGRect) -> Bool {
    bytes(a, rect.insetBy(dx: 4, dy: 4)) != bytes(b, rect.insetBy(dx: 4, dy: 4))
}

let panelSize = CGSize(width: 1400, height: 680)
func panel(_ board: BoardState, scale: CGFloat = 1) -> CGImage {
    WallpaperRenderer.renderPanel(board: board, pixelSize: panelSize, scale: scale)
}
let panelLayout = WallpaperRenderer.panelLayout(pixelSize: panelSize)

@Test(arguments: [CGSize(width: 1400, height: 680), CGSize(width: 726, height: 353)])
func imageHasTheAskedSize(size: CGSize) {
    let img = WallpaperRenderer.renderPanel(board: BoardState(), pixelSize: size, scale: 2)
    #expect(img.width == Int(size.width) && img.height == Int(size.height))
}
@Test func panelBlockKeepsTheFixedRatioInsideTheImage() {
    let l = panelLayout
    #expect(abs(l.block.width / l.block.height - 1400.0 / 680.0) < 0.001)
    #expect(CGRect(origin: .zero, size: panelSize).contains(l.block))
    #expect(l.block.minX > 8 && l.block.minY > 8)                            // 가장자리에 여백이 있다
    #expect(abs(l.block.midX - 700) < 0.5 && abs(l.block.midY - 340) < 0.5)
}
@Test func backgroundAndCellFillsUsePalette() {
    let img = panel(BoardState()); let l = panelLayout
    #expect(near(pixel(img, 2, 2), Palette.background))
    for q in Quadrant.allCases {
        let c = l.cells[q]!                                                  // 칸 오른쪽 아래 구석: 글자가 없는 곳
        #expect(near(pixel(img, Int(c.maxX - 12 * l.unit), Int(c.maxY - 12 * l.unit)), Palette.fill(q)))
    }
}
@Test func nothingIsDrawnOutsideTheBlock() {
    var b = BoardState(); for q in Quadrant.allCases { for i in 0..<30 { b.add("항목 \(i) " + String(repeating: "긴 글 ", count: 20), to: q) } }
    let img = panel(b); let l = panelLayout
    let above = CGRect(x: 0, y: 0, width: 1400, height: l.block.minY - 2)
    let below = CGRect(x: 0, y: l.block.maxY + 2, width: 1400, height: 680 - l.block.maxY - 2)
    let bg = Palette.background
    for rect in [above, below] {
        let data = bytes(img, rect)
        #expect(!data.isEmpty)
        #expect(stride(from: 0, to: data.count, by: 4).allSatisfy { near((Int(data[$0]), Int(data[$0 + 1]), Int(data[$0 + 2])), bg, tol: 1) })
    }
}
@Test func itemsChangeOnlyTheirOwnCell() {
    var b = BoardState(); b.add("보고서 초안 쓰기", to: .tackleFirst)
    let empty = panel(BoardState()), full = panel(b), l = panelLayout
    #expect(differs(empty, full, in: l.cells[.tackleFirst]!))
    for q in [Quadrant.planAhead, .respondAsNeeded, .doLater] { #expect(!differs(empty, full, in: l.cells[q]!)) }
}
@Test func overflowingItemsStayInsideTheirCell() {
    var b = BoardState(); for i in 0..<30 { b.add("항목 \(i) " + String(repeating: "아주 긴 메모 ", count: 20), to: .tackleFirst) }
    let empty = panel(BoardState()), full = panel(b), l = panelLayout
    #expect(differs(empty, full, in: l.cells[.tackleFirst]!))
    for q in [Quadrant.planAhead, .respondAsNeeded, .doLater] { #expect(!differs(empty, full, in: l.cells[q]!)) }
}
@Test func completedItemsAreNotDrawn() {
    var b = BoardState(); let id = b.add("끝난 일", to: .doLater)!; b.complete(id)
    #expect(!differs(panel(BoardState()), panel(b), in: panelLayout.cells[.doLater]!))
}
@Test func textNeverGoesBelowTheMinimumPointSize() {
    var b = BoardState(); b.add("작은 판에서도 읽을 수 있어야 한다", to: .planAhead)
    // 같은 픽셀 크기라도 배율이 높으면(=실제 판이 작으면) 글자를 더 크게 그려 최소 크기를 지킨다.
    #expect(differs(panel(b, scale: 1), panel(b, scale: 3), in: panelLayout.cells[.planAhead]!))
}
@Test func writesAReadablePNG() throws {
    let url = tempDir().appendingPathComponent("w.png")
    try WallpaperRenderer.writePNG(panel(BoardState()), to: url)
    let src = CGImageSourceCreateWithURL(url as CFURL, nil)!
    #expect(CGImageSourceGetType(src) as String? == "public.png")
    #expect(try FileManager.default.contentsOfDirectory(atPath: url.deletingLastPathComponent().path) == ["w.png"])
}
