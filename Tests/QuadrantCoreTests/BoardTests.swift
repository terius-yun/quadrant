import Testing
import Foundation
@testable import QuadrantCore

@Test func titlesAreExactCopy() {
    #expect(Quadrant.allCases.map(\.title) == ["Tackle First", "Plan Ahead", "Respond as Needed", "Do Later"])
    #expect(Copy.more(3) == "+3 more")
    #expect([Copy.highUrgency, Copy.lowUrgency, Copy.highImportance, Copy.lowImportance]
            == ["High Urgency", "Low Urgency", "High Importance", "Low Importance"])
}
@Test func addAppendsToBottomAndTrims() {
    var b = BoardState()
    let a = b.add("  first ", to: .tackleFirst)!; let c = b.add("second", to: .tackleFirst)!
    #expect(b.active(in: .tackleFirst).map(\.id) == [a, c])
    #expect(b.active(in: .tackleFirst)[0].text == "first")
}
@Test func emptyInputIsIgnored() {
    var b = BoardState()
    #expect(b.add("   \n", to: .doLater) == nil && b.items.isEmpty)
    let id = b.add("keep", to: .doLater)!
    #expect(b.updateText(id, "  ") == false)
    #expect(b.items[0].text == "keep")
}
@Test func moveChangesQuadrantAndPosition() {
    var b = BoardState()
    let a = b.add("a", to: .tackleFirst)!; let x = b.add("x", to: .planAhead)!; let y = b.add("y", to: .planAhead)!
    b.move(a, to: .planAhead, at: 1)
    #expect(b.active(in: .planAhead).map(\.id) == [x, a, y])
    #expect(b.active(in: .tackleFirst).isEmpty)
    b.move(a, to: .planAhead, at: 99)                       // 범위를 넘으면 맨 아래
    #expect(b.active(in: .planAhead).map(\.id) == [x, y, a])
    b.move(a, to: .planAhead, at: 0)                        // 같은 칸 안 순서 변경
    #expect(b.active(in: .planAhead).map(\.id) == [a, x, y])
}
@Test func completeHidesAndRestoreReturnsToBottom() {
    var b = BoardState()
    let a = b.add("a", to: .doLater)!; let c = b.add("c", to: .doLater)!
    b.complete(a, now: Date(timeIntervalSince1970: 100))
    #expect(b.active(in: .doLater).map(\.id) == [c])
    #expect(b.completed.map(\.id) == [a])
    b.restore(a)
    #expect(b.active(in: .doLater).map(\.id) == [c, a])
    #expect(b.completed.isEmpty)
}
@Test func completedIsNewestFirstAndDeleteRemoves() {
    var b = BoardState()
    let a = b.add("a", to: .doLater)!; let c = b.add("c", to: .doLater)!
    b.complete(a, now: Date(timeIntervalSince1970: 100)); b.complete(c, now: Date(timeIntervalSince1970: 200))
    #expect(b.completed.map(\.id) == [c, a])
    b.delete(c); #expect(b.items.map(\.id) == [a])
}
@Test func unknownIDsAreNoOps() {
    var b = BoardState(); b.add("a", to: .doLater); let before = b
    b.move(UUID(), to: .planAhead, at: 0); b.complete(UUID()); b.restore(UUID()); b.delete(UUID())
    #expect(b == before)
}
@Test func moveBesideInsertsBeforeOrAfterTheTarget() {
    var b = BoardState()
    let a = b.add("a", to: .tackleFirst)!; let x = b.add("x", to: .planAhead)!; let y = b.add("y", to: .planAhead)!
    b.move(a, beside: y, after: false)                       // 다른 칸의 y 앞으로
    #expect(b.active(in: .planAhead).map(\.id) == [x, a, y])
    b.move(a, beside: y, after: true)                        // 같은 칸에서 아래로: y 뒤
    #expect(b.active(in: .planAhead).map(\.id) == [x, y, a])
    b.move(a, beside: x, after: false)                       // 같은 칸에서 위로: x 앞
    #expect(b.active(in: .planAhead).map(\.id) == [a, x, y])
    b.move(a, beside: x, after: true)
    #expect(b.active(in: .planAhead).map(\.id) == [x, a, y])
}
@Test func moveBesideIgnoresSelfAndUnknownTargets() {
    var b = BoardState(); let a = b.add("a", to: .doLater)!; b.add("c", to: .doLater); let before = b
    b.move(a, beside: a, after: true); b.move(a, beside: UUID(), after: false); b.move(UUID(), beside: a, after: false)
    #expect(b == before)
}
@Test func moveBesideSkipsCompletedNeighbours() {
    var b = BoardState()
    let a = b.add("a", to: .doLater)!; let done = b.add("done", to: .doLater)!; let c = b.add("c", to: .doLater)!
    b.complete(done); b.move(c, beside: a, after: true); b.restore(done)
    #expect(b.active(in: .doLater).map(\.id) == [a, c, done])
}

// A widget can show an older board: its ○ may name an item that is already done or gone.
@MainActor @Test func completingAnUnknownOrFinishedIdChangesNothing() {
    let store = AppStore(file: StateFile(directory: tempDir()))
    let id = store.add("a", to: .doLater)!
    store.complete(id); let after = store.board
    store.complete(id); store.complete(UUID())
    #expect(store.board == after)
}

// Tab in the quick-add field steps through the quadrants in reading order.
@Test func quadrantsCycleForwardInReadingOrder() {
    #expect(Quadrant.tackleFirst.next == .planAhead && Quadrant.planAhead.next == .respondAsNeeded)
    #expect(Quadrant.respondAsNeeded.next == .doLater && Quadrant.doLater.next == .tackleFirst)
}
@Test func quadrantsCycleBackwardToo() {
    #expect(Quadrant.tackleFirst.previous == .doLater && Quadrant.doLater.previous == .respondAsNeeded)
    for q in Quadrant.allCases { #expect(q.next.previous == q && q.previous.next == q) }
}
