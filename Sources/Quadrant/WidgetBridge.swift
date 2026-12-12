import AppKit
import QuadrantCore
import WidgetKit

/// The app's side of the widgets: tells them when the board changed and acts on what they send.
@MainActor
enum WidgetBridge {
    private static let reload = Debouncer(delay: .milliseconds(300)) { WidgetCenter.shared.reloadAllTimelines() }

    /// Asks the system to redraw the widgets once things have been quiet for a moment.
    /// When they actually redraw is up to the system.
    static func boardChanged() { reload.schedule() }

    /// Sends a waiting redraw request now. Called as the app quits, so the last edit is not lost.
    static func flush() { reload.flush() }

    private static var observer: NSObjectProtocol?

    /// Listens for the widgets' ○: they name the item and the app, the only writer, completes it.
    static func startListening(store: AppStore) {
        guard observer == nil else { return }
        observer = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name(WidgetLink.completeNotification), object: nil, queue: .main) { note in
                guard let text = note.object as? String, let id = UUID(uuidString: text) else { return }
                MainActor.assumeIsolated { store.complete(id) }
            }
    }

    /// Acts on a `quadrant://` URL. Returns false for anything that is not one of ours.
    @discardableResult
    static func handle(_ url: URL, store: AppStore) -> Bool {
        guard let link = WidgetLink(url: url) else { return false }
        switch link {
        case .board:
            // The board window itself is opened by its scene, which answers this same URL.
            NSApp.activate(ignoringOtherApps: true)
        case .complete(let id):
            store.complete(id)
        }
        return true
    }
}
