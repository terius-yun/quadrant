import Foundation

/// Where the matrix sits on a portrait display.
public enum VerticalPosition: String, Codable, CaseIterable, Sendable { case top, middle, bottom }

public struct DisplayPreference: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var position: VerticalPosition

    public init(enabled: Bool, position: VerticalPosition) {
        self.enabled = enabled
        self.position = position
    }
}

/// How large the board is on the lock screen.
public enum LockPanelSize: String, Codable, CaseIterable, Sendable { case small, medium, large }

public struct LockScreenPreference: Codable, Equatable, Sendable {
    /// Off unless the user asks: a locked screen can be read by anyone walking past.
    public var enabled = false
    /// Show the board on every connected display. When set, `displayID` is not used.
    public var allDisplays = false
    /// `DisplayInfo.id` of the chosen display. `nil` means the main one.
    public var displayID: String?
    public var size = LockPanelSize.medium

    public init() {}

    // A missing or unknown value falls back to its default. Failing here would fail the whole
    // file, and a to-do list that will not load over a display setting is the wrong trade.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        enabled = (try? c.decodeIfPresent(Bool.self, forKey: .enabled)) ?? false
        allDisplays = (try? c.decodeIfPresent(Bool.self, forKey: .allDisplays)) ?? false
        displayID = (try? c.decodeIfPresent(String.self, forKey: .displayID)) ?? nil
        size = (try? c.decodeIfPresent(LockPanelSize.self, forKey: .size)) ?? .medium
    }
}

public struct AppSettings: Codable, Equatable, Sendable {
    public var autoApply = false
    public var didOnboard = false
    /// Keyed by `DisplayInfo.id`.
    public var displays: [String: DisplayPreference] = [:]
    /// Wallpaper file each display had before we first changed it. Keyed by `DisplayInfo.id`.
    public var originalWallpapers: [String: String] = [:]
    /// Displays that were put back to their original. A picture set through NSWorkspace only covers
    /// the Space that is showing, so other Spaces may still show our render: those are put back
    /// when they come into view. Cleared when the display is drawn on again.
    public var restoreOnSight: Set<String> = []
    /// Our own copy of each display's original, used when the user's file is gone.
    public var originalBackups: [String: String] = [:]
    /// Displays the user chose to draw on although there is nothing to go back to.
    public var applyWithoutOriginal: Set<String> = []
    public var lockScreen = LockScreenPreference()
    /// Opens quick add from anywhere.
    public var quickAddShortcut = KeyShortcut.quickAddDefault
    public var language = AppLanguage.system

    public init() {}

    // Missing keys fall back to defaults so files written by older versions keep loading.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        autoApply = try c.decodeIfPresent(Bool.self, forKey: .autoApply) ?? false
        didOnboard = try c.decodeIfPresent(Bool.self, forKey: .didOnboard) ?? false
        displays = try c.decodeIfPresent([String: DisplayPreference].self, forKey: .displays) ?? [:]
        originalWallpapers = try c.decodeIfPresent([String: String].self, forKey: .originalWallpapers) ?? [:]
        restoreOnSight = try c.decodeIfPresent(Set<String>.self, forKey: .restoreOnSight) ?? []
        originalBackups = try c.decodeIfPresent([String: String].self, forKey: .originalBackups) ?? [:]
        applyWithoutOriginal = try c.decodeIfPresent(Set<String>.self, forKey: .applyWithoutOriginal) ?? []
        lockScreen = (try? c.decodeIfPresent(LockScreenPreference.self, forKey: .lockScreen)) ?? LockScreenPreference()
        // A shortcut that is missing, unreadable or unusable falls back to the default.
        let shortcut = (try? c.decodeIfPresent(KeyShortcut.self, forKey: .quickAddShortcut)) ?? nil
        quickAddShortcut = shortcut.flatMap { $0.isValid ? $0 : nil } ?? .quickAddDefault
        language = (try? c.decodeIfPresent(AppLanguage.self, forKey: .language)) ?? .system
    }
}

public struct PersistedState: Codable, Equatable, Sendable {
    public var version = 1
    public var board = BoardState()
    public var settings = AppSettings()

    public init() {}

    public init(board: BoardState, settings: AppSettings) {
        self.board = board
        self.settings = settings
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        board = try c.decode(BoardState.self, forKey: .board)
        settings = try c.decodeIfPresent(AppSettings.self, forKey: .settings) ?? AppSettings()
    }
}
