import Foundation

/// The language the app and its widgets show their text in.
public enum AppLanguage: String, Codable, CaseIterable, Sendable {
    /// Whatever macOS is set to.
    case system
    case en
    case ko

    /// `nil` for `system`.
    public var localeIdentifier: String? { self == .system ? nil : rawValue }

    public var locale: Locale { localeIdentifier.map(Locale.init(identifier:)) ?? .current }

    /// Where this language's strings are looked up: its own folder inside the running bundle
    /// (the app or the widget), or the bundle as a whole when following the system.
    var bundle: Bundle {
        guard let identifier = localeIdentifier,
              let path = Bundle.main.path(forResource: identifier, ofType: "lproj"),
              let bundle = Bundle(path: path) else { return .main }
        return bundle
    }
}

/// The language in use right now, for text that is not inside a SwiftUI view (menus, messages).
/// The app sets it when the setting changes; the widget sets it each time it reads the board.
public enum Localization {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var current = AppLanguage.system

    public static var language: AppLanguage {
        get { lock.withLock { current } }
        set { lock.withLock { current = newValue } }
    }
}

/// The text for `key` in the chosen language. The keys are the English text itself.
public func L(_ key: String.LocalizationValue) -> String {
    String(localized: key, bundle: Localization.language.bundle)
}
