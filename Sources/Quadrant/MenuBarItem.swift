import AppKit
import QuadrantCore
import SwiftUI

/// The menu bar icon and the quick-add popover under it.
///
/// This is AppKit rather than SwiftUI's `MenuBarExtra` because the global shortcut has to open the
/// very same popover a click on the icon does, and `MenuBarExtra` cannot be opened from code.
@MainActor
final class MenuBarItem: NSObject {
    private let model: AppModel
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let popover = NSPopover()
    private let actions = SceneActions()

    init(model: AppModel) {
        self.model = model
        super.init()
        popover.behavior = .transient   // closes on Esc and on a click anywhere else
        popover.animates = false
        if let button = item.button {
            button.image = NSImage(systemSymbolName: "square.grid.2x2", accessibilityDescription: "Quadrant")
            button.target = self
            button.action = #selector(clicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            // Invisible: only there to pick up SwiftUI's ways of opening the board and the settings.
            let capture = NSHostingView(rootView: SceneActionCapture(actions: actions))
            capture.frame = .zero
            button.addSubview(capture)
        }
    }

    /// A left click opens quick add; a right click (or Control-click) shows the menu.
    @objc private func clicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu()
        } else {
            toggle()
        }
    }

    private func showMenu() {
        if popover.isShown { popover.performClose(nil) }
        let menu = NSMenu()
        for (title, action, key) in [(L("Open Board"), #selector(openBoard), ""), (L("Settings…"), #selector(showSettings), ","),
                                     ("", nil, ""), (L("Quit"), #selector(quit), "q")] as [(String, Selector?, String)] {
            guard let action else { menu.addItem(.separator()); continue }
            let entry = NSMenuItem(title: title, action: action, keyEquivalent: key)
            entry.target = self
            menu.addItem(entry)
        }
        // The menu is attached only for this one click, so a left click keeps opening quick add.
        item.menu = menu
        item.button?.performClick(nil)
        item.menu = nil
    }

    @objc func openBoard() {
        actions.openBoard()
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func showSettings() {
        actions.openSettings()
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func quit() { NSApp.terminate(nil) }

    /// Opens quick add under the icon, or closes it if it is open.
    func toggle() {
        if popover.isShown {
            popover.performClose(nil)
            return
        }
        guard let button = item.button else { return }
        // A fresh view each time, so the field starts empty and focused.
        let view = QuickAddView(close: { [weak self] in self?.popover.performClose(nil) })
            .followingLanguage(of: model.store)
            .environment(model)
            .environment(model.store)
        popover.contentViewController = NSHostingController(rootView: view)
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }
}

/// SwiftUI's actions for opening the board window and the settings, for use from AppKit code.
@MainActor
final class SceneActions {
    var openBoard: () -> Void = {}
    var openSettings: () -> Void = {}
}

private struct SceneActionCapture: View {
    let actions: SceneActions
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Color.clear.onAppear {
            actions.openBoard = { openWindow(id: "board") }
            actions.openSettings = { openSettings() }
        }
    }
}
