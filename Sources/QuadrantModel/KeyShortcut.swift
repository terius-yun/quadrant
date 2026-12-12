import Foundation

/// A keyboard shortcut: one key plus modifiers. Kept as plain numbers so it can be saved; the
/// modifier values are the ones the system's hot key API takes.
public struct KeyShortcut: Codable, Equatable, Sendable {
    public static let command: UInt32 = 0x0100
    public static let shift: UInt32 = 0x0200
    public static let option: UInt32 = 0x0800
    public static let control: UInt32 = 0x1000

    /// The virtual key code (a position on the keyboard, not a character).
    public var keyCode: UInt32
    public var modifiers: UInt32
    /// What to call the key on screen, such as "Space" or "K".
    public var keyLabel: String

    public init(keyCode: UInt32, modifiers: UInt32, keyLabel: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.keyLabel = keyLabel
    }

    /// ⌥⇧Space: easy under the left hand and the thumbs, and not one macOS or the common
    /// launchers use by default.
    public static let quickAddDefault = KeyShortcut(keyCode: 49, modifiers: option | shift, keyLabel: "Space")

    /// The modifiers in the order macOS writes them, then the key.
    public var display: String {
        var text = ""
        if modifiers & Self.control != 0 { text += "⌃" }
        if modifiers & Self.option != 0 { text += "⌥" }
        if modifiers & Self.shift != 0 { text += "⇧" }
        if modifiers & Self.command != 0 { text += "⌘" }
        return text + keyLabel
    }

    /// A system-wide shortcut must include ⌘, ⌃ or ⌥: a bare key, or one with only Shift, would
    /// swallow ordinary typing in every app.
    public var isValid: Bool {
        !keyLabel.isEmpty && modifiers & (Self.command | Self.control | Self.option) != 0
    }
}
