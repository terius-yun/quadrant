import Testing
import Foundation
@testable import QuadrantCore

@Test func linksRoundTrip() {
    let id = UUID()
    #expect(WidgetLink(url: WidgetLink.board.url) == .board)
    #expect(WidgetLink(url: WidgetLink.complete(id).url) == .complete(id))
    #expect(WidgetLink.complete(id).url.absoluteString == "quadrant://complete/\(id.uuidString)")
}
@Test(arguments: ["https://board", "quadrant://complete/not-a-uuid", "quadrant://complete", "quadrant://other"])
func strangeLinksAreRejected(text: String) { #expect(WidgetLink(url: URL(string: text)!) == nil) }
