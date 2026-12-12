import Foundation
import QuadrantModel
import WidgetKit

struct BoardEntry: TimelineEntry {
    let date: Date
    let board: BoardState
    /// False when the app's data file is missing or cannot be read.
    let available: Bool
    /// The quadrant a single-quadrant widget shows.
    var quadrant: Quadrant = .tackleFirst
    /// The language chosen in the app's settings.
    var language = AppLanguage.system
}

enum WidgetData {
    /// The widget is sandboxed, so its own home is a container: ask for the user's real one.
    static var directory: URL {
        let home = String(cString: getpwuid(getuid()).pointee.pw_dir)
        return URL(fileURLWithPath: home, isDirectory: true)
            .appendingPathComponent("Library/Application Support/Quadrant", isDirectory: true)
    }

    static var refreshPolicy: TimelineReloadPolicy { .after(Date().addingTimeInterval(15 * 60)) }

    /// Read only: the app is the single writer of this file.
    static func entry(quadrant: Quadrant = .tackleFirst) -> BoardEntry {
        if let state = StateFile(directory: directory).readState() {
            Localization.language = state.settings.language
            return BoardEntry(date: .now, board: state.board, available: true, quadrant: quadrant,
                              language: state.settings.language)
        }
        return BoardEntry(date: .now, board: BoardState(), available: false, quadrant: quadrant)
    }

    /// Shown in the widget gallery when there is nothing of the user's to show yet.
    static func sample(quadrant: Quadrant = .tackleFirst) -> BoardEntry {
        var board = BoardState()
        _ = board.add(L("Draft the report"), to: .tackleFirst)
        _ = board.add(L("Book the dentist"), to: .tackleFirst)
        _ = board.add(L("Plan the trip"), to: .planAhead)
        _ = board.add(L("Reply to email"), to: .respondAsNeeded)
        _ = board.add(L("Tidy the bookshelf"), to: .doLater)
        return BoardEntry(date: .now, board: board, available: true, quadrant: quadrant, language: Localization.language)
    }

    static func preview(_ entry: BoardEntry) -> BoardEntry {
        let empty = Quadrant.allCases.allSatisfy { entry.board.active(in: $0).isEmpty }
        return empty ? sample(quadrant: entry.quadrant) : entry
    }
}

/// The app asks for a reload after every change. The timeline also refreshes by itself now and
/// then, so a request that got lost does not leave an old board up until the next edit.
struct BoardProvider: TimelineProvider {
    func placeholder(in context: Context) -> BoardEntry { WidgetData.sample() }

    func getSnapshot(in context: Context, completion: @escaping (BoardEntry) -> Void) {
        let entry = WidgetData.entry()
        completion(context.isPreview ? WidgetData.preview(entry) : entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BoardEntry>) -> Void) {
        completion(Timeline(entries: [WidgetData.entry()], policy: WidgetData.refreshPolicy))
    }
}
