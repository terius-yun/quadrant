import CoreText
import Foundation

/// What fits in one cell of the wallpaper.
public struct FittedCell: Equatable, Sendable {
    /// The wrapped lines of each visible item.
    public var entries: [[String]]
    /// Items left out. Zero means no "+N more" line.
    public var hiddenCount: Int

    public init(entries: [[String]], hiddenCount: Int) {
        self.entries = entries
        self.hiddenCount = hiddenCount
    }
}

public enum TextFitter {
    /// Wraps every item to `width`, then keeps as many items from the top as fit in `height`,
    /// leaving room for the summary line whenever something is left out.
    public static func fit(texts: [String], width: CGFloat, height: CGFloat, font: CTFont,
                           lineHeight: CGFloat, entryGap: CGFloat, maxLinesPerEntry: Int = 3) -> FittedCell {
        let wrapped = texts.map { wrap($0, width: width, font: font, maxLines: maxLinesPerEntry) }

        func used(_ count: Int) -> CGFloat {
            let lines = wrapped.prefix(count).reduce(0) { $0 + $1.count }
            var total = CGFloat(lines) * lineHeight + CGFloat(max(0, count - 1)) * entryGap
            if count < wrapped.count { total += (count > 0 ? entryGap : 0) + lineHeight }
            return total
        }

        var count = wrapped.count
        while count > 0, used(count) > height + 0.01 { count -= 1 }
        return FittedCell(entries: Array(wrapped.prefix(count)), hiddenCount: wrapped.count - count)
    }

    public static func width(of string: String, font: CTFont) -> CGFloat {
        CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(attributed(string, font)), nil, nil, nil))
    }

    /// Breaks only between words, so Korean words stay whole (CoreText alone would split them
    /// between syllables). A single word wider than the line is broken between characters.
    static func wrap(_ text: String, width: CGFloat, font: CTFont, maxLines: Int) -> [String] {
        let words = text.split(whereSeparator: \.isWhitespace).map(String.init)
        var lines: [String] = []
        var current = ""

        for word in words {
            let candidate = current.isEmpty ? word : current + " " + word
            if self.width(of: candidate, font: font) <= width + 0.01 {
                current = candidate
                continue
            }
            if !current.isEmpty { lines.append(current) }
            var rest = word
            while self.width(of: rest, font: font) > width + 0.01 {
                let head = clusterPrefix(of: rest, width: width, font: font)
                lines.append(head)
                rest = String(rest.dropFirst(head.count))
                if lines.count > maxLines { break }
            }
            current = rest
            if lines.count > maxLines { break }
        }
        if !current.isEmpty { lines.append(current) }

        guard lines.count > maxLines else { return lines }
        var last = lines[maxLines - 1]
        while !last.isEmpty, self.width(of: last + "…", font: font) > width + 0.01 {
            last = trimTrailing(String(last.dropLast()))
        }
        return Array(lines.prefix(maxLines - 1)) + [last + "…"]
    }

    /// The longest run of whole characters from the start of `word` that fits in `width` (at least one).
    private static func clusterPrefix(of word: String, width: CGFloat, font: CTFont) -> String {
        let ns = word as NSString
        let typesetter = CTTypesetterCreateWithAttributedString(attributed(word, font))
        let count = max(CTTypesetterSuggestClusterBreak(typesetter, 0, Double(width)),
                        ns.rangeOfComposedCharacterSequence(at: 0).length)
        var head = ns.substring(to: min(count, ns.length))
        while head.count > 1, self.width(of: head, font: font) > width + 0.01 { head = String(head.dropLast()) }
        return head
    }

    private static func trimTrailing(_ s: String) -> String {
        var end = s.endIndex
        while end > s.startIndex, s[s.index(before: end)].isWhitespace { end = s.index(before: end) }
        return String(s[..<end])
    }

    private static func attributed(_ string: String, _ font: CTFont) -> NSAttributedString {
        NSAttributedString(string: string, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font])
    }
}
