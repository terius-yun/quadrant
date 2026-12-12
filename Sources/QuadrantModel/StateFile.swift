import Foundation

/// Reads and writes the single JSON file that holds the board and the settings.
public struct StateFile: Sendable {
    /// `QUADRANT_DATA_DIR` when set (used for verification), otherwise Application Support/Quadrant.
    public static var defaultDirectory: URL {
        if let override = ProcessInfo.processInfo.environment["QUADRANT_DATA_DIR"], !override.isEmpty {
            return URL(fileURLWithPath: override, isDirectory: true)
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("Quadrant", isDirectory: true)
    }

    public let directory: URL

    public init(directory: URL) { self.directory = directory }

    public var fileURL: URL { directory.appendingPathComponent("state.json") }

    public enum LoadOutcome: Equatable, Sendable {
        /// No file yet: a first run.
        case missing
        case loaded
        /// The file's contents made no sense. It was moved to this path and the state starts empty.
        case setAside(URL)
        /// The file is there but could not be read or moved. It must not be written over.
        case unreadable
    }

    public func load() -> PersistedState { loadWithOutcome().state }

    /// The board as it is on disk, for readers that must never touch the file (the widget).
    /// `nil` when there is no file or it cannot be understood; nothing is created or moved.
    public func readBoard() -> BoardState? { readState()?.board }

    /// The same, with the settings.
    public func readState() -> PersistedState? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(PersistedState.self, from: data)
    }

    /// A missing file is an empty state. A file whose contents cannot be understood is moved aside,
    /// never overwritten; one that cannot even be read or moved is left exactly where it is.
    public func loadWithOutcome() -> (state: PersistedState, outcome: LoadOutcome) {
        let fm = FileManager.default
        guard fm.fileExists(atPath: fileURL.path) else { return (PersistedState(), .missing) }
        guard let data = try? Data(contentsOf: fileURL) else { return (PersistedState(), .unreadable) }
        if let state = try? JSONDecoder().decode(PersistedState.self, from: data) { return (state, .loaded) }

        let stamp = Int(Date().timeIntervalSince1970)
        var aside = directory.appendingPathComponent("state.corrupt-\(stamp).json")
        var n = 2
        while fm.fileExists(atPath: aside.path) {
            aside = directory.appendingPathComponent("state.corrupt-\(stamp)-\(n).json")
            n += 1
        }
        do {
            try fm.moveItem(at: fileURL, to: aside)
            return (PersistedState(), .setAside(aside))
        } catch {
            return (PersistedState(), .unreadable)
        }
    }

    public func save(_ state: PersistedState) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(state).write(to: fileURL, options: .atomic)
    }
}
