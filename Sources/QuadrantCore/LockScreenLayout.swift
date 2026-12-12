import CoreGraphics

/// Where the board goes on a locked screen.
public enum LockScreenLayout {
    /// How wide the panel is, as a fraction of the screen's longer side.
    static func fraction(_ size: LockPanelSize) -> CGFloat {
        switch size {
        case .small: 0.30
        case .medium: 0.42
        case .large: 0.55
        }
    }
    /// The panel never takes more than this much of the screen's width or height, so the clock
    /// above it and the login field below it stay clear.
    static let maxWidthFraction: CGFloat = 0.9
    static let maxHeightFraction: CGFloat = 0.45

    /// The panel's frame inside a screen of this size: centred, in the board's fixed proportions.
    public static func panelFrame(in screen: CGSize, size: LockPanelSize) -> CGRect {
        let design = WallpaperLayout.designSize
        let ratio = design.width / design.height
        // The cap comes from the largest setting, and smaller settings are scaled down from it,
        // so the three sizes stay different even on a screen where the cap applies.
        let cap = min(maxWidthFraction * screen.width, maxHeightFraction * screen.height * ratio)
        let largest = min(cap, fraction(.large) * max(screen.width, screen.height))
        let width = largest * fraction(size) / fraction(.large)
        let height = width / ratio
        return CGRect(x: (screen.width - width) / 2, y: (screen.height - height) / 2, width: width, height: height)
    }

    /// The display to show the panel on: the chosen one while it is connected, otherwise the
    /// main one, otherwise whichever is there. `nil` only when there is no display at all.
    public static func target(preferred: String?, displays: [DisplayInfo], mainID: String?) -> DisplayInfo? {
        if let preferred, let display = displays.first(where: { $0.id == preferred }) { return display }
        if let mainID, let display = displays.first(where: { $0.id == mainID }) { return display }
        return displays.first
    }

    /// Every display the panel goes on: all of them when asked, otherwise the one from `target`.
    public static func targets(_ preference: LockScreenPreference, displays: [DisplayInfo], mainID: String?) -> [DisplayInfo] {
        if preference.allDisplays { return displays }
        return target(preferred: preference.displayID, displays: displays, mainID: mainID).map { [$0] } ?? []
    }
}

/// Whether the lock screen panel may be seen right now.
///
/// The panel's window sits above everything, the desktop included, so being wrong here means a
/// board floating over the user's work. Two things have to agree before it is shown: the system's
/// lock notice, and the login session itself saying it is locked (on macOS 27 the session says so
/// a moment before the notice goes out). A notice the session does not back up, such as one faked
/// by another program, shows nothing. The unlock notice hides the panel, and because a single
/// notice can go missing, the session keeps being checked while the panel is up: when it stops
/// saying "locked", the panel is hidden without waiting for the notice.
public struct LockPanelState: Equatable, Sendable {
    public enum Event: Equatable, Sendable {
        case lockNotice
        case unlockNotice
        /// A look at the session: once straight after a lock notice, then on a timer while `watching`.
        case check(sessionLocked: Bool)
    }

    /// How many checks a lock notice waits for the session to agree before it is given up on.
    static let patience = 5

    public private(set) var visible = false
    /// True while the periodic check should keep running.
    public private(set) var watching = false
    /// Checks since the last lock notice in which the session did not say "locked".
    private var unconfirmedChecks = 0

    public init() {}

    public mutating func handle(_ event: Event) {
        switch event {
        case .lockNotice:
            watching = true
            unconfirmedChecks = 0
        case .unlockNotice:
            visible = false
            watching = false
        case .check(let sessionLocked):
            guard watching else { return }
            if sessionLocked {
                visible = true
            } else if visible {
                visible = false
                watching = false
            } else {
                unconfirmedChecks += 1
                if unconfirmedChecks >= Self.patience { watching = false }
            }
        }
    }
}
