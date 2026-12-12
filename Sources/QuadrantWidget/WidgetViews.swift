import AppIntents
import QuadrantModel
import SwiftUI
import WidgetKit

enum WidgetCopy {
    static var openApp: String { L("Open Quadrant") }
}

/// How many rows a quadrant has room for at each size, the "+N more" row included.
enum WidgetRows {
    static func board(_ family: WidgetFamily) -> Int { 7 }
    static func cell(_ family: WidgetFamily) -> Int { 6 }
}

/// One quadrant: its title, then its items one per line.
struct CellView: View {
    let cell: WidgetCell
    var titleSize: CGFloat = 12
    var itemSize: CGFloat = 11

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(cell.quadrant.title)
                .font(.system(size: titleSize, weight: .semibold))
                .foregroundStyle(Palette.title(cell.quadrant).color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.bottom, 1)
            ForEach(cell.items) { item in
                ItemRow(item: item, size: itemSize)
            }
            if cell.hiddenCount > 0 {
                Text(Copy.more(cell.hiddenCount))
                    .font(.system(size: itemSize))
                    .foregroundStyle(Palette.itemText.color.opacity(0.6))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct ItemRow: View {
    let item: TodoItem
    let size: CGFloat

    var body: some View {
        HStack(alignment: .center, spacing: 5) {
            Button(intent: CompleteIntent(id: item.id)) {
                Image(systemName: "circle")
                    .font(.system(size: size))
                    .foregroundStyle(Palette.itemText.color.opacity(0.7))
            }
            .buttonStyle(.plain)
            Text(item.text)
                .font(.system(size: size))
                .foregroundStyle(Palette.itemText.color)
                .lineLimit(1)
                .truncationMode(.tail)
        }
    }
}

/// All four quadrants, 2 × 2, without the row and column headers.
struct BoardWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: BoardEntry

    var body: some View {
        ZStack {
            Grid(horizontalSpacing: 1, verticalSpacing: 1) {
                GridRow { cell(.tackleFirst); cell(.planAhead) }
                GridRow { cell(.respondAsNeeded); cell(.doLater) }
            }
            .background(Palette.line.color)
            if !entry.available { UnavailableNote().id(entry.language) }
        }
        .environment(\.locale, entry.language.locale)
        .widgetURL(WidgetLink.board.url)
        .containerBackground(Palette.background.color, for: .widget)
    }

    private func cell(_ q: Quadrant) -> some View {
        CellView(cell: WidgetContent.cell(q, board: entry.board, maxRows: WidgetRows.board(family)))
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(Palette.fill(q).color)
    }
}

/// A single quadrant.
struct CellWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: BoardEntry

    var body: some View {
        ZStack {
            CellView(cell: WidgetContent.cell(entry.quadrant, board: entry.board, maxRows: WidgetRows.cell(family)),
                     titleSize: 13, itemSize: 12)
                .padding(.horizontal, 13)
                .padding(.vertical, 12)
            if !entry.available { UnavailableNote().id(entry.language) }
        }
        .environment(\.locale, entry.language.locale)
        .widgetURL(WidgetLink.board.url)
        .containerBackground(Palette.fill(entry.quadrant).color, for: .widget)
    }
}

struct UnavailableNote: View {
    var body: some View {
        Text(WidgetCopy.openApp)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Palette.headerText.color)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Palette.background.color, in: Capsule())
    }
}
