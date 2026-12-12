import Testing
import Foundation
import CoreText
@testable import QuadrantCore

let font = CTFontCreateUIFontForLanguage(.system, 20, nil)!
func fit(_ t: [String], w: CGFloat = 300, h: CGFloat) -> FittedCell {
    TextFitter.fit(texts: t, width: w, height: h, font: font, lineHeight: 26, entryGap: 9)
}
func lineWidth(_ s: String) -> CGFloat {
    let l = CTLineCreateWithAttributedString(
        NSAttributedString(string: s, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]))
    return CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil))
}
@Test func everythingFitsMeansNoSummary() {
    let r = fit(["a", "b"], h: 200)
    #expect(r.entries == [["a"], ["b"]] && r.hiddenCount == 0)
}
@Test func emptyCellIsEmpty() { #expect(fit([], h: 200) == FittedCell(entries: [], hiddenCount: 0)) }
@Test func overflowReservesALineForSummary() {
    // 한 줄 항목: 26 + 9 간격. 높이 100이면 3개가 들어가지만(26*3+9*2=96) 요약 줄이 필요하므로 2개 + 요약
    let r = fit((1...10).map { "item \($0)" }, h: 100)
    #expect(r.entries.count == 2 && r.hiddenCount == 8)
}
@Test func exactlyFittingItemsNeedNoSummary() {
    let r = fit(["1", "2", "3"], h: 100)
    #expect(r.entries.count == 3 && r.hiddenCount == 0)
}
@Test func cellTooSmallForAnythingShowsOnlySummary() {
    let r = fit(["a", "b", "c"], h: 30)
    #expect(r.entries.isEmpty && r.hiddenCount == 3)
}
@Test func shortTextIsNotTruncated() {
    let r = fit(["우유 사기"], h: 200)
    #expect(r.entries == [["우유 사기"]])
}
@Test func wrappedTextKeepsEveryWord() {
    let text = "분기 보고서 초안을 금요일 회의 전까지 팀장님께 보내기"
    let r = fit([text], w: 200, h: 1000)
    #expect(r.entries[0].count > 1 && r.entries[0].count <= 3)
    #expect(r.entries[0].joined(separator: " ") == text)
}
@Test func longTextWrapsAndIsCappedAtThreeLines() {
    let r = fit([String(repeating: "긴 메모 내용 ", count: 40)], h: 1000)
    #expect(r.entries[0].count == 3)
    #expect(r.entries[0][2].hasSuffix("…"))
    for line in r.entries[0] { #expect(lineWidth(line) <= 300.5) }
}
@Test(arguments: [String(repeating: "x", count: 300), "https://example.com/" + String(repeating: "a", count: 200),
                  String(repeating: "가", count: 200), String(repeating: "🙂", count: 120)])
func unbrokenStringsNeverExceedWidth(text: String) {
    let r = fit([text], w: 300, h: 1000)
    #expect(r.entries[0].count == 3)
    for line in r.entries[0] { #expect(lineWidth(line) <= 300.5) }
}
@Test func newlinesInsideAnItemAreTreatedAsSpaces() {
    let r = fit(["a\nb"], h: 200)
    #expect(r.entries == [["a b"]])
}
