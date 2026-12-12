import Testing
import Foundation
@testable import QuadrantCore

func boardWith(_ n: Int, in q: Quadrant) -> BoardState {
    var b = BoardState(); for i in 0..<n { _ = b.add("t\(i)", to: q) }; return b
}
@Test func everythingFitsShowsAllAndNoMore() {
    let c = WidgetContent.cell(.doLater, board: boardWith(3, in: .doLater), maxRows: 3)
    #expect(c.items.map(\.text) == ["t0", "t1", "t2"] && c.hiddenCount == 0)
}
@Test func overflowGivesUpOneRowToTheMoreLine() {
    let c = WidgetContent.cell(.doLater, board: boardWith(4, in: .doLater), maxRows: 3)
    #expect(c.items.map(\.text) == ["t0", "t1"] && c.hiddenCount == 2)
}
@Test(arguments: [1, 2, 5, 99]) func shownPlusHiddenIsAlwaysTheTotal(rows: Int) {
    let c = WidgetContent.cell(.planAhead, board: boardWith(100, in: .planAhead), maxRows: rows)
    #expect(c.items.count == rows - 1 && c.items.count + c.hiddenCount == 100)
}
@Test func completedAndOtherQuadrantsAreLeftOut() {
    var b = boardWith(2, in: .tackleFirst); _ = b.add("x", to: .doLater)
    b.complete(b.active(in: .tackleFirst)[0].id)
    let c = WidgetContent.cell(.tackleFirst, board: b, maxRows: 5)
    #expect(c.items.map(\.text) == ["t1"] && c.hiddenCount == 0)
}
@Test func emptyQuadrantIsEmpty() {
    #expect(WidgetContent.cell(.planAhead, board: BoardState(), maxRows: 4) == WidgetCell(quadrant: .planAhead, items: [], hiddenCount: 0))
}
@Test func aRowLimitBelowOneCountsAsOne() {
    let c = WidgetContent.cell(.doLater, board: boardWith(3, in: .doLater), maxRows: 0)
    #expect(c.items.isEmpty && c.hiddenCount == 3)
}
