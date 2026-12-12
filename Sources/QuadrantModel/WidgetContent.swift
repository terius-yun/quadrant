import Foundation

/// What one quadrant shows inside a widget.
public struct WidgetCell: Equatable, Sendable {
    public var quadrant: Quadrant
    /// The items to show, in the quadrant's own order.
    public var items: [TodoItem]
    /// How many active items did not fit. Zero means there is no "+N more" row.
    public var hiddenCount: Int

    public init(quadrant: Quadrant, items: [TodoItem], hiddenCount: Int) {
        self.quadrant = quadrant
        self.items = items
        self.hiddenCount = hiddenCount
    }
}

public enum WidgetContent {
    /// `maxRows` is how many rows the quadrant has room for, the "+N more" row included.
    /// A widget cannot scroll, so when the items do not all fit the last row is given to the count.
    public static func cell(_ q: Quadrant, board: BoardState, maxRows: Int) -> WidgetCell {
        let rows = max(1, maxRows)
        let active = board.active(in: q)
        guard active.count > rows else { return WidgetCell(quadrant: q, items: active, hiddenCount: 0) }
        let shown = Array(active.prefix(rows - 1))
        return WidgetCell(quadrant: q, items: shown, hiddenCount: active.count - shown.count)
    }
}
