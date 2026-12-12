import Testing
import CoreGraphics
@testable import QuadrantCore

let macbook = ScreenSpec(pixelSize: .init(width: 3456, height: 2234), scale: 2,
                         insets: .init(top: 66, left: 0, bottom: 0, right: 0))
let portrait = ScreenSpec(pixelSize: .init(width: 1080, height: 1920), scale: 1,
                          insets: .init(top: 0, left: 0, bottom: 0, right: 0))

@Test func layoutScalesWithItsBlock() {
    let block = CGRect(x: 40, y: 20, width: 2800, height: 1360)
    let l = WallpaperLayout.make(block: block)
    #expect(l.block == block && abs(l.unit - 2) < 0.001)
}
@Test func cellsTileTheGridInReferenceOrder() {
    let l = WallpaperLayout.make(block: CGRect(x: 100, y: 50, width: 1400, height: 680))
    let tf = l.cells[.tackleFirst]!, pa = l.cells[.planAhead]!, rn = l.cells[.respondAsNeeded]!, dl = l.cells[.doLater]!
    #expect(abs(tf.minX - l.grid.minX) < 0.5 && abs(tf.minY - l.grid.minY) < 0.5)
    #expect(abs(pa.minX - tf.maxX) < 0.5 && abs(pa.minY - tf.minY) < 0.5)
    #expect(abs(rn.minY - tf.maxY) < 0.5 && abs(rn.minX - tf.minX) < 0.5)
    #expect(abs(dl.maxX - l.grid.maxX) < 0.5 && abs(dl.maxY - l.grid.maxY) < 0.5)
    #expect(abs(dl.maxX - l.block.maxX) < 0.5 && abs(dl.maxY - l.block.maxY) < 0.5)
    #expect(abs(tf.width / tf.height - 550.0 / 300.0) < 0.001)
    #expect(l.columnHeaders.count == 2 && l.rowHeaders.count == 2)
    #expect(l.rowHeaders[0].maxX <= l.grid.minX + 0.5 && l.columnHeaders[0].maxY <= l.grid.minY + 0.5)
}
