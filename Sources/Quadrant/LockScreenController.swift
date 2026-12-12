import AppKit
import Observation
import QuadrantCore

/// Shows the board over the lock screen, and only there.
///
/// The windows live in a window-server space above the lock screen (see `LockScreenSpace`), which
/// also puts them above everything on the desktop. So they stay fully transparent the whole time
/// and are made visible only while `LockPanelState` says the screen is locked.
@MainActor
@Observable
final class LockScreenController {
    /// False when this macOS no longer has what the feature needs.
    let isAvailable: Bool

    @ObservationIgnored private let store: AppStore
    @ObservationIgnored private let environment = SystemDisplayEnvironment()
    @ObservationIgnored private let space: LockScreenSpace?
    /// One per display the board goes on. Made ahead of time, while the screen is still unlocked,
    /// so that they are already in place when the lock notice arrives.
    @ObservationIgnored private var panels: [Panel] = []
    @ObservationIgnored private var state = LockPanelState()
    @ObservationIgnored private var relay: NoticeRelay?
    @ObservationIgnored private var screenObserver: NSObjectProtocol?
    @ObservationIgnored private var checkTimer: Timer?

    private struct Panel {
        let window: NSWindow
        let imageView: NSImageView
    }

    init(store: AppStore) {
        self.store = store
        space = LockScreenSpace()
        isAvailable = space != nil
    }

    func start() {
        guard isAvailable, relay == nil else { return }
        relay = NoticeRelay { [weak self] event in self?.handle(event) }
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.settingsChanged() }
            }
        settingsChanged()
    }

    /// Call when the settings or the displays may have changed.
    func settingsChanged() {
        guard isAvailable else { return }
        let wanted = store.settings.lockScreen.enabled ? targets().count : 0
        while panels.count < wanted { panels.append(makePanel()) }
        while panels.count > wanted { panels.removeLast().window.orderOut(nil) }
        render()
    }

    private func handle(_ event: LockPanelState.Event) {
        let wasVisible = state.visible
        state.handle(event)
        // The session is looked at straight away too, not only on the timer's next turn.
        if case .lockNotice = event { state.handle(.check(sessionLocked: Self.sessionIsLocked)) }
        if state.watching, checkTimer == nil {
            checkTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.handle(.check(sessionLocked: Self.sessionIsLocked)) }
            }
        } else if !state.watching {
            checkTimer?.invalidate()
            checkTimer = nil
        }
        // The timer's checks come every second: only draw when something actually changed.
        if state.visible != wasVisible || event == .lockNotice { render() }
    }

    /// What the login session itself says. The key is only present while the screen is locked.
    private static var sessionIsLocked: Bool {
        let session = CGSessionCopyCurrentDictionary() as? [String: Any]
        return session?["CGSSessionScreenIsLocked"] as? Bool ?? false
    }

    private func targets() -> [DisplayInfo] {
        LockScreenLayout.targets(store.settings.lockScreen, displays: environment.displays(), mainID: environment.mainDisplayID)
    }

    /// Puts each panel on its display with the board as it is now, visible only while locked.
    private func render() {
        let preference = store.settings.lockScreen
        let displays = state.visible && preference.enabled ? targets() : []
        for (index, panel) in panels.enumerated() {
            guard index < displays.count, let screen = environment.screen(for: displays[index].id) else {
                panel.window.alphaValue = 0
                continue
            }
            let frame = LockScreenLayout.panelFrame(in: screen.frame.size, size: preference.size)
                .offsetBy(dx: screen.frame.minX, dy: screen.frame.minY)
            let scale = screen.backingScaleFactor
            let image = WallpaperRenderer.renderPanel(
                board: store.board, pixelSize: CGSize(width: frame.width * scale, height: frame.height * scale), scale: scale)
            panel.imageView.image = NSImage(cgImage: image, size: frame.size)
            panel.imageView.layer?.cornerRadius = frame.height * 0.035
            panel.window.setFrame(frame, display: true)
            panel.window.alphaValue = 1
        }
    }

    private func makePanel() -> Panel {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 10, height: 10), styleMask: .borderless,
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window.alphaValue = 0

        let view = NSImageView()
        view.imageScaling = .scaleAxesIndependently
        view.wantsLayer = true
        view.layer?.masksToBounds = true
        window.contentView = view

        window.orderFrontRegardless()
        space?.adopt(window)
        return Panel(window: window, imageView: view)
    }
}

/// Receives the system's lock and unlock notices. They are asked for with immediate delivery, so
/// that they are not held back while this app is in the background, which it almost always is.
private final class NoticeRelay: NSObject {
    private let onEvent: @MainActor (LockPanelState.Event) -> Void

    init(onEvent: @escaping @MainActor (LockPanelState.Event) -> Void) {
        self.onEvent = onEvent
        super.init()
        let center = DistributedNotificationCenter.default()
        center.addObserver(self, selector: #selector(locked), name: Notification.Name("com.apple.screenIsLocked"),
                           object: nil, suspensionBehavior: .deliverImmediately)
        center.addObserver(self, selector: #selector(unlocked), name: Notification.Name("com.apple.screenIsUnlocked"),
                           object: nil, suspensionBehavior: .deliverImmediately)
    }

    deinit { DistributedNotificationCenter.default().removeObserver(self) }

    @objc private func locked() { deliver(.lockNotice) }
    @objc private func unlocked() { deliver(.unlockNotice) }

    private func deliver(_ event: LockPanelState.Event) {
        DispatchQueue.main.async { [onEvent] in MainActor.assumeIsolated { onEvent(event) } }
    }
}
