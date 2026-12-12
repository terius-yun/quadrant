import Foundation
import Observation

/// The single source of truth. Every change is saved immediately and announced through `onChange`.
@MainActor
@Observable
public final class AppStore {
    public private(set) var board: BoardState
    public private(set) var settings: AppSettings
    public private(set) var lastSaveError: String?
    /// What was found on disk at start. `.unreadable` means nothing is saved, so that file survives.
    public let loadOutcome: StateFile.LoadOutcome

    @ObservationIgnored public var onChange: (() -> Void)?
    @ObservationIgnored private let file: StateFile

    public init(file: StateFile) {
        self.file = file
        let (state, outcome) = file.loadWithOutcome()
        board = state.board
        settings = state.settings
        loadOutcome = outcome
    }

    @discardableResult
    public func add(_ text: String, to q: Quadrant) -> UUID? {
        var id: UUID?
        mutateBoard { id = $0.add(text, to: q) }
        return id
    }

    @discardableResult
    public func updateText(_ id: UUID, _ text: String) -> Bool {
        var ok = false
        mutateBoard { ok = $0.updateText(id, text) }
        return ok
    }

    public func move(_ id: UUID, to q: Quadrant, at index: Int) { mutateBoard { $0.move(id, to: q, at: index) } }
    public func move(_ id: UUID, beside target: UUID, after: Bool) { mutateBoard { $0.move(id, beside: target, after: after) } }
    public func complete(_ id: UUID) { mutateBoard { $0.complete(id) } }
    public func restore(_ id: UUID) { mutateBoard { $0.restore(id) } }
    public func delete(_ id: UUID) { mutateBoard { $0.delete(id) } }

    public func updateSettings(_ mutate: (inout AppSettings) -> Void) {
        var copy = settings
        mutate(&copy)
        guard copy != settings else { return }
        settings = copy
        persist()
    }

    /// Writes the current state when there is no file yet, so readers of the file (the widget)
    /// see an empty board instead of nothing. A file that is there is never touched.
    public func writeIfMissing() {
        guard loadOutcome != .unreadable, !FileManager.default.fileExists(atPath: file.fileURL.path) else { return }
        try? file.save(PersistedState(board: board, settings: settings))
    }

    private func mutateBoard(_ mutate: (inout BoardState) -> Void) {
        var copy = board
        mutate(&copy)
        guard copy != board else { return }
        board = copy
        persist()
    }

    private func persist() {
        guard loadOutcome != .unreadable else {
            lastSaveError = L("The existing data file could not be read, so saving has stopped to avoid overwriting it.")
            onChange?()
            return
        }
        do {
            try file.save(PersistedState(board: board, settings: settings))
            lastSaveError = nil
        } catch {
            lastSaveError = error.localizedDescription
        }
        onChange?()
    }
}
